// 안드로이드 자봉 2.42.0 (261129-A39, 이사장님 지시 2026-11-29 「자봉앱을 획기적으로 쉽게」) — 말하며 걷기
// 걷기 시작부터 다 걸었습니다까지 마이크를 켜 두고, 말소리가 날 때만 받아써서 표시로 바꿉니다(아이폰 JabongMalgeotgi.swift 와 같음).
//   · 말을 시작한 순간의 걸음 자리에 표시를 남김(onBeginningOfSpeech 때 자리를 잡아 둠)
//   · 알아들은 표시는 화면의 같은 이름 단추에 3초 동안 불을 켜고, 짧은 소리와 진동을 한 번 — 안내 말은 하지 않음(제 말소리가 다시 들어오지 않게)
//   · 「아니야」·「취소」는 30초 안에 말로 남긴 마지막 표시를 뺌
//   · 단추에 없는 말은 표시로 만들지 않고 그 걸음 자리의 말 기록(malgirok)으로만 남김 — 서버가 나중에 들려 드릴 말을 고름
//   · 자봉이 말하는 동안 시작된 말은 버림(제 안내가 받아쓰기에 섞이지 않게)
//   · 폰 안 받아쓰기(안드로이드 12 이상)가 있으면 그것을, 없으면 폰의 구글 받아쓰기를 씀
package kr.or.ada.app.jabong

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.MalDeutgi
import kr.or.ada.app.gilnun.Sori
import org.json.JSONObject

object JbMalgeotgi {
    private val main = Handler(Looper.getMainLooper())
    private var ctx: Context? = null
    private var sr: SpeechRecognizer? = null
    /** 듣고 있는가(걷는 동안) */
    var kyeojim = false; private set
    /** 불이 들어온 단추 이름과 그때 */
    var bul: String? = null; private set
    var bulTtae = 0L; private set
    private var malJari: JSONObject? = null
    /** 2.509.0 만남점 확인 중 — 들은 말을 그리기 대신 여기로(말, 말을 시작한 때) */
    var gadoero: ((List<String>, Long) -> Unit)? = null
    private var malTtae = 0L
    private var malJungSori = false
    private var silpae = 0
    private var dasiR: Runnable? = null
    /** 2.502.0 (261207, 이사장님 승인 「1」) 못 알아들은 때를 셈 — 소리는 났는데 못 알아들음(nomatch)·말이 없어 시간 넘김(sigan)·자봉이 말하는 중이라 버림(beorim).
     *  12-07 자봉 「음성도 제대로 알아듣지 못할 때가 많다」 — 이 셈이 기록에 없어 몇 번을 놓쳤는지 알 수 없었음 */
    private var semNomatch = 0
    private var semSigan = 0
    private var semBeorim = 0
    private var semJal = 0
    private var semGijeok = 0L
    private val beorimMal = ArrayList<String>()

    private fun semNamgi(dan: String) {
        if (semNomatch + semBeorim + semJal == 0) return
        Girok.namgi("jb_malgeotgi_sem", mapOf("dan" to dan, "jal" to semJal, "nomatch" to semNomatch, "sigan" to semSigan,
            "beorim" to semBeorim, "beorim_mal" to beorimMal.joinToString(" / ").take(200)))
        semNomatch = 0; semSigan = 0; semBeorim = 0; semJal = 0; beorimMal.clear()
        semGijeok = System.currentTimeMillis()
    }

    /** 2.502.0 인터넷이 되는가 — 되면 폰의 구글 받아쓰기(더 잘 알아들음), 안 되면 폰 안 받아쓰기 */
    private fun inteonet(c: Context): Boolean = try {
        val cm = c.getSystemService(Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
        val nc = cm.getNetworkCapabilities(cm.activeNetwork)
        nc != null && nc.hasCapability(android.net.NetworkCapabilities.NET_CAPABILITY_INTERNET) && nc.hasCapability(android.net.NetworkCapabilities.NET_CAPABILITY_VALIDATED)
    } catch (e: Exception) { false }

    /** 설정 — 처음값 켬 */
    fun sseunda(c: Context): Boolean = c.getSharedPreferences("jabong", Context.MODE_PRIVATE).getBoolean("jb.malgeotgi", true)
    fun sseugi(c: Context, v: Boolean) { c.getSharedPreferences("jabong", Context.MODE_PRIVATE).edit().putBoolean("jb.malgeotgi", v).apply() }

    /** 2.505.0 (261218) 모두 녹음(JbNokeum)이 마이크를 쥐고 있을 때 — 글자는 거기서 받으므로 이쪽 귀는 열지 않고 켜짐 표시만 */
    val bada: Boolean get() = if (JbNokeum.dolda) JbNokeum.baro else kyeojim

    fun sijak(c: Context) {
        ctx = c.applicationContext
        if (kyeojim || JbNokeum.dolda) return
        if (!MalDeutgi.heorakItda(c) || !MalDeutgi.sseulSuItda(c)) { Girok.namgi("jb_malgeotgi", mapOf("ok" to false)); return }
        kyeojim = true; silpae = 0
        semNomatch = 0; semSigan = 0; semBeorim = 0; semJal = 0; beorimMal.clear(); semGijeok = System.currentTimeMillis()
        Girok.namgi("jb_malgeotgi", mapOf("ok" to true, "gigi" to gigiAn(c), "inteonet" to inteonet(c)))
        dasiYeolgi(600)
    }

    fun datgi() {
        if (kyeojim) semNamgi("kkeut")
        kyeojim = false
        dasiR?.let { main.removeCallbacks(it) }; dasiR = null
        jamgeum()
    }

    /** 단추에 불 켜기 — 3초 뒤 저절로 꺼짐 */
    fun bulKyeogi(ireum: String) {
        bul = ireum; bulTtae = System.currentTimeMillis()
        main.postDelayed({ if (System.currentTimeMillis() - bulTtae >= 2900) { bul = null; Geurigi.bakkwim?.invoke() } }, 3000)
    }

    fun bulIreum(): String? = if (bul != null && System.currentTimeMillis() - bulTtae < 3000) bul else null

    private fun gigiAn(c: Context): Boolean = Build.VERSION.SDK_INT >= 31 && try { SpeechRecognizer.isOnDeviceRecognitionAvailable(c) } catch (e: Exception) { false }

    private fun jamgeum() {
        val r = sr ?: return
        sr = null
        try { r.cancel() } catch (e: Exception) {}
        try { r.destroy() } catch (e: Exception) {}
    }

    private fun dasiYeolgi(ms: Long) {
        dasiR?.let { main.removeCallbacks(it) }
        val rr = Runnable { yeolgi() }
        dasiR = rr
        main.postDelayed(rr, ms)
    }

    private fun yeolgi() {
        val c = ctx ?: return
        if (!kyeojim) return
        // 자봉이 말하는 동안은 열지 않음 — 끝나면 곧 다시
        if (Sori.malhaneunJung) { dasiYeolgi(400); return }
        jamgeum()
        // 2.502.0 (261207, 이사장님 승인 「1」) 인터넷이 되면 폰의 구글 받아쓰기를 먼저 — 폰 안 받아쓰기는 지하철처럼 시끄러운 곳에서 잘 놓침
        val ont = inteonet(c)
        val r = try {
            if (!ont && gigiAn(c)) SpeechRecognizer.createOnDeviceSpeechRecognizer(c) else SpeechRecognizer.createSpeechRecognizer(c)
        } catch (e: Exception) { null }
        if (System.currentTimeMillis() - semGijeok > 300000L) semNamgi("5bun")
        if (r == null) { silpae += 1; dasiYeolgi(minOf(30000L, 2000L * silpae)); return }
        sr = r
        malJari = null; malJungSori = false
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) { silpae = 0 }
            override fun onBeginningOfSpeech() {
                // 말을 시작한 순간의 걸음 자리 — 표시는 이 자리에 남음
                malTtae = System.currentTimeMillis()
                malJari = if (gadoero == null) Geurigi.jariJapgi() else null
                malJungSori = Sori.malhaneunJung
            }
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onEvent(eventType: Int, params: Bundle?) {}
            override fun onPartialResults(b: Bundle?) {}
            override fun onResults(b: Bundle?) {
                if (sr !== r) return
                val ls = b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION) ?: arrayListOf()
                val jari = malJari
                val beorim = malJungSori || Sori.malhaneunJung
                jamgeum()
                if (beorim && ls.isNotEmpty()) { semBeorim += 1; if (beorimMal.size < 10) beorimMal.add(ls[0].take(30)) }
                if (!beorim && ls.isNotEmpty()) {
                    semJal += 1
                    try { val g = gadoero; if (g != null) g(ls, malTtae) else Geurigi.malgeotgiBadeum(ls, jari) } catch (e: Exception) { Girok.namgi("jb_malgeotgi_oryu", mapOf("e" to (e.message ?: "").take(80))) }
                }
                dasiYeolgi(250)
            }
            override fun onError(error: Int) {
                if (sr !== r) return
                jamgeum()
                val swim = when (error) {
                    SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> 250L
                    SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> { kyeojim = false; return }
                    else -> { silpae += 1; minOf(20000L, 1500L * silpae) }
                }
                if (error == SpeechRecognizer.ERROR_NO_MATCH) semNomatch += 1
                if (error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT) semSigan += 1
                if (error != SpeechRecognizer.ERROR_NO_MATCH && error != SpeechRecognizer.ERROR_SPEECH_TIMEOUT) Girok.namgi("jb_malgeotgi_e", mapOf("e" to error))
                dasiYeolgi(swim)
            }
        })
        val sik = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ko-KR")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, !ont)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 900L)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 700L)
        }
        try { r.startListening(sik) } catch (e: Exception) { jamgeum(); silpae += 1; dasiYeolgi(3000) }
    }
}
