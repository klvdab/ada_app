// 안드로이드 길눈 2.26.0(빌드 261007-A14, 대장클, 이사장님 승인 1 「설정에서 켜는 방식, 처음은 끔」) — 하이 길눈 부르기
// 아이폰 MalDeutgi 의 부름 듣기를 안드로이드로 옮김. 안드로이드 12 이상의 「폰 안 받아쓰기」만 씀(통신 없이, 돈 들지 않음).
//   설정의 말하기 설정에서 켜고 끔(처음은 꺼짐) — 갤럭시는 받아쓰기를 다시 열 때 소리가 날 수 있어 이사장님이 들어 보신 뒤 정하기로 함.
//   길눈 화면이 앞에 있을 때만 들음(안드로이드가 뒤에서 마이크 열기를 막음). 말로 하기·긴급통화 중에는 쉼(2.101.0 길눈이 말하는 동안에도 들음).
//   "하이 길눈"(하이 길, 길눈아도)을 알아들으면 말로 하기 단추를 누른 것처럼 명령을 들음.
package kr.or.ada.app.gilnun

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.content.ContextCompat

object HaiGilnun {
    /** 2.516.3·2.516.9 「하이 길눈」의 앞소리로 들린 말(아이폰 MalDeutgi.haiApSori 와 같음) */
    val HAI_AP_SORI = listOf("하이기", "헤이기", "하이길", "헤이길", "하이기누", "하이기루", "아이기누", "아이길", "아이킬", "하이킬",
        "아이기", "하이길로", "아이길로", "하이클", "아이클", "하이길누", "아이길누", "아이너", "아이자")   // 2.516.10 아이폰과 같음

    private val main = Handler(Looper.getMainLooper())
    private var ctx: Context? = null
    private var sr: SpeechRecognizer? = null
    private var apE = false
    private var dolgo = false
    private var dasiTtae = 0L          // 다시 열어도 되는 때(잦은 다시 열기 막기)
    private var silpae = 0
    /** 2.515.0 (261223-A142) 부름말 녹음 중 — 하이 길눈 받아쓰기를 쉼(마이크를 녹음에 내줌) */
    @Volatile var nokeumJung = false
    /** 2.515.0 부름 빠르기 재기 — 받아쓰기가 알려 주는 소리 크기(rmsdB)가 말소리로 보인 마지막 때와 그때까지의 가장 큰 값 */
    private var malKkeutT = 0L
    private var rmsChoedae = -100f

    /** 이 폰에서 쓸 수 있는가 — 안드로이드 12 이상, 폰 안 받아쓰기가 있어야 함 */
    fun sseulSuItda(c: Context): Boolean =
        Build.VERSION.SDK_INT >= 31 && try { SpeechRecognizer.isOnDeviceRecognitionAvailable(c) } catch (e: Exception) { false }

    fun sijak(c: Context) {
        ctx = c.applicationContext
        BureumGamji.junbiHagi(c)   // 2.515.0 길눈 전용 부름말 감지기 — 처음 한 번 읽고 스스로 대조
        BureumGwiDeutgi.junbiHagi(c)   // 2.516.19 새 부름말 감지기
        if (dolgo) return
        dolgo = true
        main.postDelayed(salpim, 1500)
    }

    /** 길눈 화면이 앞에 왔는가(onResume 참, onPause 거짓).
     *  2.27.0 「화면이 꺼져도 듣기」를 켜셨고 알림 칸 길눈이 마이크 쓰임을 받았으면 뒤에서도 계속 들음 */
    fun apDanggye(on: Boolean) {
        apE = on || (Seoljeong.hiJamgeum && WichiService.maikJabeum)
        if (!apE) datgi()
    }

    /** 2.26.0 부름말인가(아이폰 bureumMal 과 같은 뜻) — 받아 적은 말 하나를 통째로 볼 때
     *  2.94.0 (261120-A82, 이사장님 승인 2026-11-20 「1」, 아이폰 2.129.0과 같음) 「하이 길눈」은 어디서든, 「길눈아」는 말머리에서만, 「길눈」 한 마디는 말머리에서 토씨 없이 */
    /** 2.104.0 라디오 중 말머리 부름 — 하이·아이·헤이 + 첫소리 ㄱ·ㅋ·ㄴ·ㄹ 글자(3~5자), 흔한 말(아이고·아이구·아이가) 뺌 */
    fun radioBureum(u: String): Boolean {
        if (u.length < 3 || u.length > 5) return false
        if (u.substring(0, 2) !in listOf("하이", "아이", "헤이")) return false
        val c = u[2]
        if (c in listOf('고', '구', '가', '거')) return false
        if (c.code < 0xAC00 || c.code > 0xD7A3) return false
        return (c.code - 0xAC00) / 588 in listOf(0, 2, 5, 15)
    }

    fun bureumMal(t0: String): Boolean = haiMal(t0) || meoriMal(t0) != null || gilnunHanmadi(t0) || gilnunaKkori(t0)   // 2.504.0 「길눈아」는 어디서든

    /** 2.504.0 (261212, 이사장님 승인 「1」, 아이폰과 같음) 「길눈아」로 들린 말 */
    val gilnunaPyogi = listOf("길눈아", "길는아", "기루나", "길누나", "길룬아", "기룬아", "길루나", "길문아", "길운아", "길론아", "기론아",
        "길눈야", "길는야", "기눈아", "기누나", "질눈아", "귀눈아", "길륜아", "기른아", "길른아")
    /** 「길눈아」와 자모 하나 차이지만 부름이 아닌 말(토씨) */
    private val gilnunaAnim = listOf("길눈이", "길눈은", "길눈을", "길눈에", "길눈의", "길눈도", "길눈앱", "길눈과", "길눈만", "길눈앞", "길눈안")
    /** 2.504.0 말 어디서든 「길눈아」 — 막 들린 끝 여덟 글자 안에 있으면 부름(자모 하나 차이 포함, 토씨는 뺌) */
    fun gilnunaKkori(t: String): Boolean {
        val k = MalSajeon.ttuk(t).takeLast(8)
        if (k.length < 3) return false
        val bon = MalSajeon.jamo("길눈아")
        for (s in 0..(k.length - 3)) {
            val w = k.substring(s, s + 3)
            if (w in gilnunaPyogi) return true
            if (w in gilnunaAnim) continue
            if (MalSajeon.geori(MalSajeon.jamo(w), bon) <= 1) return true
        }
        return false
    }
    /** 2.504.0 「길눈아」에 가깝게 들린 말(자모 둘 차이, 첫소리 ㄱ·ㄲ·ㅋ·ㅈ) — 그 자리부터 끝까지 */
    fun gilnunaGeunjeop(t: String): String? {
        val k = MalSajeon.ttuk(t).takeLast(8)
        if (k.length < 3) return null
        val bon = MalSajeon.jamo("길눈아")
        for (s in 0..(k.length - 3)) {
            val w = k.substring(s, s + 3)
            if (w in gilnunaAnim) continue
            val c = k[s].code
            if (c < 0xAC00 || c > 0xD7A3 || (c - 0xAC00) / 588 !in listOf(0, 1, 12, 15)) continue
            val d = MalSajeon.geori(MalSajeon.jamo(w), bon)
            if (d == 2) return k.substring(s)
        }
        return null
    }
    private var geunjeopT = 0L
    private var geunjeopMal = ""
    /** 2.504.0 놓친 부름을 숫자로 보려고 — 같은 말은 한 번, 5초 간격, 라디오 중엔 남기지 않음 */
    private fun geunjeopGirok(t: String) {
        if (Bangsong.itda || System.currentTimeMillis() - geunjeopT < 5000) return
        val m = gilnunaGeunjeop(t) ?: return
        if (m == geunjeopMal) return
        geunjeopT = System.currentTimeMillis(); geunjeopMal = m
        beorimT = geunjeopT; beorimMal = m
        Girok.namgi("bureum_geunjeop", mapOf("mal" to m))
    }

    /** 「하이 길눈」 — 말 어디에 있어도 부름(전과 같음) */
    fun haiMal(t0: String): Boolean {
        val t = t0.replace(" ", "").lowercase()
        return t.contains("하이길눈") || t.contains("하이길") || t.contains("hi길눈") ||
            t.contains("하이기른") || t.contains("아이길눈") || t.contains("하이글눈") ||
            // 2.100.0 (261125, 아이폰 2.135.0과 같음) 이사장님 11-25 출근길 「아이결론」·「아이결」로 들려 놓친 말과 아이폰 목록의 비슷한 말
            listOf("하이기룬", "하이길론", "하이론", "하이기론", "하이기눈", "하이길룬", "하이길문", "하이길운", "하이킬눈", "헤이길눈", "헤이기룬",
                "아이결론", "하이결론", "아이걸론", "하이걸론", "아이결눈", "하이결눈", "아이기룬", "아이길론", "아이길룬", "아이기른").any { t.contains(it) } ||
            t.endsWith("아이결") || t.endsWith("하이결")
    }

    /** 2.94.0 「길눈」 뒤에 붙으면 부름이 아닌 토씨(길눈이·길눈은·길눈을·길눈에서 …) */
    private val gilnunTossi = listOf("이", "은", "을", "에", "의", "도", "과", "으로", "하고", "한테", "보다", "만", "처럼", "앱", "어플")
    /** 2.94.0 「길눈」 한 마디 바로 뒤에 이어지면 부름으로 받는 명령 머리말(아이폰과 같음) */
    private val gilnunDwiMal = listOf("어디", "지금", "다음", "다시", "소리", "말소리", "멈춰", "그만", "가자", "안내", "여기", "날씨", "몇시",
        "전화", "도와", "도움", "목적지", "바꿔", "변경", "뉴스", "라디오", "음악", "찾아", "읽어", "얼마", "됐어",
        "하던일", "긴급", "신호", "집으로", "길기억", "되짚어", "문찾아", "글자")
    private val gilnunPyogi = listOf("길눈", "길는", "기룬")

    /** 2.94.0 말머리 부름 — 「길눈아」(비슷하게 들린 말 포함, 길눈이·길눈은 등은 아님) 또는 「길눈」 바로 뒤 명령. 무엇으로 불렀는지(gilnuna·gilnun) */
    fun meoriMal(u: String): String? {
        val z = MalSajeon.ttuk(u)
        if (z.length < 3) return null
        val ap3 = z.take(3)
        if (ap3 in gilnunaPyogi) return "gilnuna"   // 2.504.0 비슷하게 들린 말 더
        val p = gilnunPyogi.firstOrNull { z.startsWith(it) }
        if (p != null) {
            val dwi = z.drop(p.length)
            if (gilnunDwiMal.any { dwi.startsWith(it) }) return "gilnun"
            return null
        }
        if (ap3 in gilnunaAnim) return null
        if (MalSajeon.geori(MalSajeon.jamo(ap3), MalSajeon.jamo("길눈아")) <= 1) return "gilnuna"
        return null
    }

    /** 2.94.0 말머리의 「길눈」 한 마디뿐인가 — 뒤에 토씨가 붙는지 쉬는지 보아야 함 */
    fun gilnunHanmadi(u: String): Boolean = MalSajeon.ttuk(u) in gilnunPyogi

    // 2.94.0 말머리 — 0.7초 넘게 쉰 뒤 새로 시작한 말(아이폰 malMeori 와 같음)
    private var meoriJeon = ""
    private var meoriJigeum = ""
    private var meoriT = 0L
    private var beorimJari = -1
    private var beorimT = 0L
    private var beorimMal = ""
    private var swimR: Runnable? = null

    private fun malMeori(f: String): String {
        if (f != meoriJigeum) {
            if (System.currentTimeMillis() - meoriT >= 700) meoriJeon = meoriJigeum
            meoriJigeum = f
            meoriT = System.currentTimeMillis()
        }
        if (f.startsWith(meoriJeon)) return f.drop(meoriJeon.length)
        return if (f.length > meoriJeon.length) f.drop(meoriJeon.length) else ""
    }

    private fun meoriChoGihwa() {
        meoriJeon = ""; meoriJigeum = ""; meoriT = 0L; beorimJari = -1
        swimR?.let { main.removeCallbacks(it) }; swimR = null
    }

    /** 「길눈」이 들렸는데 부름으로 받지 않은 말 — 말머리가 아니거나 토씨가 붙음(같은 자리는 한 번만 남김) */
    private fun beorimGirok() {
        val f = meoriJigeum
        val jari = f.lastIndexOf("길눈")
        if (jari < 0) return
        val dwi = f.length - jari - 2
        if (dwi < 2 || f.length - jari > 12 || jari == beorimJari) return
        beorimJari = jari
        beorimT = System.currentTimeMillis()
        beorimMal = f.substring(jari).take(5)
        Girok.namgi("bureum_beorim", mapOf("mal" to beorimMal, "kkadak" to (if (jari == meoriJeon.length) "tossi" else "meori_ani")))
    }

    /** 부름을 알아들음 — 무엇으로 불렀는지(hai·gilnuna·gilnun) 남김. 버린 부름 뒤 8초 안이면 「다시 부름」(놓친 부름)으로도 남김 */
    private fun bureumBadeum(kind: String) {
        Sori.sumKkeut()   // 2.516.4 과제 19 부름이 맞으면 하던 말을 다시 하지 않음
        swimR?.let { main.removeCallbacks(it) }; swimR = null
        val g = HashMap<String, Any>()
        g["mal"] = kind
        // 2.515.0 (261223-A142, 아이폰과 같음) 말소리가 그친 뒤 몇 밀리초 만에 알아들었는지 — 길눈 전용 감지기와 견주려고
        val ms = System.currentTimeMillis() - malKkeutT
        if (malKkeutT > 0 && ms in 0..2999) g["ppareugi_ms"] = ms
        g["rms_choedae"] = rmsChoedae.toDouble(); rmsChoedae = -100f
        if (System.currentTimeMillis() - beorimT < 8000) { g["dasi"] = true; Girok.namgi("bureum_nochim", mapOf("mal" to beorimMal)) }
        beorimT = 0L
        datgi()
        dasiTtae = System.currentTimeMillis() + 3000
        Girok.namgi("hai_deureum", g)
        MalHagi.dudeurim()   // 말로 하기 단추를 누른 것처럼 — 「네」 하고 명령을 들음
    }

    private val salpim = object : Runnable {
        override fun run() {
            salpigi()
            main.postDelayed(this, 700)
        }
    }

    private fun salpigi() {
        val c = ctx ?: return
        val dwi = Seoljeong.hiJamgeum && WichiService.maikJabeum
        val deureoya = Seoljeong.hiGilnun && (apE || dwi) &&
            ContextCompat.checkSelfPermission(c, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED &&
            // 2.101.0 (261125, 이사장님 말씀, 아이폰 2.136.0과 같음) 길눈이 말하는 중에도 들음 — 부르시면 곧바로 말을 끊고 명령을 들음
            !Sori.deutneunJung && (MalHagi.sangtae == MalSangtae.SWIM || MalHagi.gidarimJung) &&   // 2.105.0 대답을 기다리는 중에도 들음(아이폰 2.140.0과 같음)
            GinGeup.sangtae == GinGeupSangtae.EOPSEUM && !MalDeutgi.dolgoItda &&
            !JeonhwaGamsi.jeonhwaJung &&   // 2.30.0 전화 중에는 듣지 않음(통화 말을 명령으로 알아듣지 않게)
            !MalHagi.pyeonjipJung &&       // 2.31.0 길 찾기 편집창에 글자를 넣으시는 중에는 듣지 않음
            !nokeumJung                     // 2.515.0 부름말 녹음 중에는 쉼
        if (!deureoya) { datgi(); return }
        // 2.516.19 (할일장 대클 272번) 「빠른 부름」을 켜셨으면 받아쓰기 대신 새 감지기가 들음 — 못 듣는 폰은 전처럼 받아쓰기로
        if (Seoljeong.ppareunBureum && BureumGwiDeutgi.junbi && !BureumGwiDeutgi.mulleonam) {
            if (sr == null && System.currentTimeMillis() >= dasiTtae) BureumGwiDeutgi.yeolgi { mal, gab ->
                val jega = Sori.jegaBureumMal
                Girok.namgi("gwi_gamji", mapOf("mal" to mal, "gab" to gab.toDouble(), "badeum" to !jega, "kkadak" to (if (jega) "jega_mal" else "")))
                if (!jega) bureumBadeum("gamji_$mal")
            }
            return
        }
        if (sr == null && System.currentTimeMillis() >= dasiTtae) yeolgi(c)
    }

    private fun yeolgi(c: Context) {
        if (Build.VERSION.SDK_INT < 31) return
        if (!sseulSuItda(c)) return
        val r = try { SpeechRecognizer.createOnDeviceSpeechRecognizer(c) } catch (e: Exception) { null } ?: return
        sr = r
        meoriChoGihwa()   // 2.94.0 새로 열 때마다 말머리를 처음부터
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) { silpae = 0 }
            override fun onBeginningOfSpeech() {}
            // 2.515.0 (261223-A142, 아이폰 ppareugi_ms 와 같은 뜻) 말소리가 마지막으로 들린 때 — 소리 크기 잣대(3dB)는 실제 기록으로 맞출 것
            override fun onRmsChanged(rmsdB: Float) { if (rmsdB > rmsChoedae) rmsChoedae = rmsdB; if (rmsdB > 3f) malKkeutT = System.currentTimeMillis() }
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onEvent(eventType: Int, params: Bundle?) {}
            override fun onPartialResults(b: Bundle?) { salpyeo(r, b, false) }
            override fun onResults(b: Bundle?) { salpyeo(r, b, true) }
            override fun onError(error: Int) {
                if (sr !== r) return
                // 말이 없어 끝난 것은 곧 다시 엶, 바쁘거나 다른 잘못이면 조금 쉬었다가
                val swim = when (error) {
                    SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> 300L
                    SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> 60000L
                    else -> { silpae += 1; minOf(30000L, 2000L * silpae) }
                }
                if (error != SpeechRecognizer.ERROR_NO_MATCH && error != SpeechRecognizer.ERROR_SPEECH_TIMEOUT) Girok.namgi("hai_oryu", mapOf("e" to error))
                datgi()
                dasiTtae = System.currentTimeMillis() + swim
            }
        })
        val sik = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ko-KR")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 2000L)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS, 10000L)
        }
        try {
            r.startListening(sik)
        } catch (e: Exception) {
            datgi()
            dasiTtae = System.currentTimeMillis() + 5000
        }
    }

    private fun salpyeo(r: SpeechRecognizer, b: Bundle?, kkeut: Boolean) {
        if (sr !== r) return
        val ls = b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION) ?: arrayListOf()
        // 2.94.0 (261120-A82, 이사장님 승인 2026-11-20 「1」) 「하이 길눈」은 어디서든, 「길눈아」·「길눈」은 말머리에서만
        val u = malMeori(MalSajeon.ttuk(ls.firstOrNull() ?: ""))
        // 2.103.0 (261125, 아이폰 2.138.0과 같음) 방송이 나오는 중에 말머리가 「하이」·「헤이」·「아이」·「길눈」으로 들리기 시작하면 곧바로 방송을 10퍼센트로 줄여 뒤따르는 부름말이 묻히지 않게
        if (!Sori.jegaBureumMal && Bangsong.itda) {
            val m = if (u.isEmpty()) MalSajeon.ttuk(ls.firstOrNull() ?: "") else u
            if (m.length <= 4 && listOf("하이", "헤이", "아이", "길눈", "기룬", "길누").any { m.startsWith(it) }) Bangsong.jamkkanJurim(4.0, "hai_meori")
        }
        // 2.516.4 과제 19(아이폰과 같음) 길눈이 말하는 중 앞소리가 들리면 하던 말을 멈춰 귀를 비움
        if (!Sori.jegaBureumMal && Sori.malhaneunJung) {
            val m = if (u.isEmpty()) MalSajeon.ttuk(ls.firstOrNull() ?: "") else u
            if (m.length in 2..4 && listOf("하이", "헤이", "길눈", "길누", "기룬").any { m.startsWith(it) }) Sori.sumJugigi()
        }
        var kind: String? = if (ls.any { haiMal(it) }) "hai" else meoriMal(u)
        // 2.504.0 (261212, 이사장님 승인 「1」, 아이폰과 같음) 「길눈아」를 말 맨 앞이 아니어도 받음
        if (kind == null && ls.any { gilnunaKkori(it) }) kind = "gilnuna_jung"
        // 2.103.0 라디오에 묻혀 「하이에나」·「하이힐」·「하이에」로 들린 부름 — 말머리에서만
        if (kind == null && !Sori.jegaBureumMal && u.length <= 5 && listOf("하이에나", "하이힐", "하이에", "헤이에").any { u.startsWith(it) }) kind = "hai"
        // 2.104.0 (261125 20시 48분 시험, 아이폰 2.139.0과 같음) 라디오가 나오는 동안에만 말머리 「하이」·「아이」·「헤이」 + ㄱ·ㅋ·ㄴ·ㄹ 첫소리 글자면 부름
        if (kind == null && !Sori.jegaBureumMal && Bangsong.itda && radioBureum(u)) kind = "hai"
        // 2.502.0 (261206, 이사장님 승인 「그래」, 아이폰과 같음) 버스 안처럼 시끄러운 곳에서 「하이 길눈」이 「하이치입」처럼 「하이」만 들리던 일 —
        //   다 들은 말의 말머리가 「하이」·「헤이」(3~8자)면 부르신 것으로 받고 「네」로 되물음. 「아이」는 아이고·아이디가 흔해 뺌
        if (kind == null && kkeut && !Sori.jegaBureumMal && u.length in 3..8 && (u.startsWith("하이") || u.startsWith("헤이")) &&
            listOf("하이라이트", "하이브리드", "하이패스", "하이마트", "하이닉스", "하이킹").none { u.startsWith(it) }) kind = "hai_bisut"
        // 2.516.3 (261225, 이사장님 11시 16분 「하이 길눈 대답이 몹시 늦다」·11시 29분 「그래」, 아이폰과 같음)
        //   「하이기」·「하이길」 같은 부름 앞소리가 말머리에 들리고 0.5초 동안 말이 더 붙지 않으면 말끝을 기다리지 않고 바로 부름으로 받음
        // 2.516.9 (할일장 대클 4번, 이사장님 12-27 14시 43분 「1」, 아이폰과 같음) 말을 끝맺은 뒤에 「아이길」「하이길로」만 남아도 부름 — 들린 말 전체가 그대로일 때만
        if (kind == null && kkeut && !Sori.jegaBureumMal) {
            val m = if (u.isEmpty()) MalSajeon.ttuk(ls.firstOrNull() ?: "") else u
            if (m.length <= 6 && m in HAI_AP_SORI) kind = "hai_apsori_kkeut"
        }
        if (kind == null && !kkeut && !Sori.jegaBureumMal) {
            val m = if (u.isEmpty()) MalSajeon.ttuk(ls.firstOrNull() ?: "") else u
            if (m.length <= 6 && HAI_AP_SORI.any { m.endsWith(it) }) {
                swimR?.let { main.removeCallbacks(it) }
                val f0 = meoriJigeum
                val rr = Runnable { if (sr === r && meoriJigeum == f0 && !Sori.jegaBureumMal) bureumBadeum("hai_apsori") }
                swimR = rr
                main.postDelayed(rr, 500)
            }
        }
        if (kind == null && gilnunHanmadi(u)) {
            if (kkeut) {
                kind = "gilnun"
            } else {
                // 「길눈」 한 마디 — 0.7초 동안 뒤에 말(토씨)이 붙지 않으면 부름
                swimR?.let { main.removeCallbacks(it) }
                val f0 = meoriJigeum
                val rr = Runnable { if (sr === r && meoriJigeum == f0 && !Sori.jegaBureumMal) bureumBadeum("gilnun") }
                swimR = rr
                main.postDelayed(rr, 700)
            }
        }
        // 2.101.0 길눈이 제 입으로 「길눈」·「하이」를 말한 소리는 부름으로 듣지 않음
        if (kind != null && Sori.jegaBureumMal) kind = null
        if (kind != null) { bureumBadeum(kind); return }
        beorimGirok()
        if (!Sori.jegaBureumMal) geunjeopGirok(ls.firstOrNull() ?: "")   // 2.504.0
        if (kkeut) { datgi(); dasiTtae = System.currentTimeMillis() + 300 }
    }

    fun datgi() {
        BureumGwiDeutgi.datgi()   // 2.516.19
        val r = sr ?: return
        sr = null
        try { r.cancel() } catch (e: Exception) {}
        try { r.destroy() } catch (e: Exception) {}
    }
}
