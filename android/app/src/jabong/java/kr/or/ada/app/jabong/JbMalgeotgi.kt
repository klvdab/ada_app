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
    private var malJungSori = false
    private var silpae = 0
    private var dasiR: Runnable? = null

    /** 설정 — 처음값 켬 */
    fun sseunda(c: Context): Boolean = c.getSharedPreferences("jabong", Context.MODE_PRIVATE).getBoolean("jb.malgeotgi", true)
    fun sseugi(c: Context, v: Boolean) { c.getSharedPreferences("jabong", Context.MODE_PRIVATE).edit().putBoolean("jb.malgeotgi", v).apply() }

    fun sijak(c: Context) {
        ctx = c.applicationContext
        if (kyeojim) return
        if (!MalDeutgi.heorakItda(c) || !MalDeutgi.sseulSuItda(c)) { Girok.namgi("jb_malgeotgi", mapOf("ok" to false)); return }
        kyeojim = true; silpae = 0
        Girok.namgi("jb_malgeotgi", mapOf("ok" to true, "gigi" to gigiAn(c)))
        dasiYeolgi(600)
    }

    fun datgi() {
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
        val r = try {
            if (gigiAn(c)) SpeechRecognizer.createOnDeviceSpeechRecognizer(c) else SpeechRecognizer.createSpeechRecognizer(c)
        } catch (e: Exception) { null }
        if (r == null) { silpae += 1; dasiYeolgi(minOf(30000L, 2000L * silpae)); return }
        sr = r
        malJari = null; malJungSori = false
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) { silpae = 0 }
            override fun onBeginningOfSpeech() {
                // 말을 시작한 순간의 걸음 자리 — 표시는 이 자리에 남음
                malJari = Geurigi.jariJapgi()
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
                if (!beorim && ls.isNotEmpty()) {
                    try { Geurigi.malgeotgiBadeum(ls, jari) } catch (e: Exception) { Girok.namgi("jb_malgeotgi_oryu", mapOf("e" to (e.message ?: "").take(80))) }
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
                if (error != SpeechRecognizer.ERROR_NO_MATCH && error != SpeechRecognizer.ERROR_SPEECH_TIMEOUT) Girok.namgi("jb_malgeotgi_e", mapOf("e" to error))
                dasiYeolgi(swim)
            }
        })
        val sik = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ko-KR")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 900L)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 700L)
        }
        try { r.startListening(sik) } catch (e: Exception) { jamgeum(); silpae += 1; dasiYeolgi(3000) }
    }
}
