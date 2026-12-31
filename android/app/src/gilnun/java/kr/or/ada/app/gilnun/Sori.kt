// 안드로이드 길눈 — 말소리(2.0.0, 빌드 261001-A1)
// 길눈이 하는 모든 말은 여기를 거칩니다. 경고는 줄 맨 앞에서 하던 말을 끊고, 같은 말은 3초 안에 되풀이하지 않습니다.
// 말소리를 꺼 두시면 길눈 말은 내지 않고 톡백(화면 낭독)으로 한 번만 알립니다 — 대표님 원칙: 프로그램 말소리는 켜고 끌 수 있게.
// 2.4.0(빌드 261002-A7, 대표님 지시) 말로 하기 — 마이크가 열려 있는 동안(deutneunJung) 길눈 말이 마이크로 들어가지 않게
//   경고가 아닌 말은 잠시 맡아 두었다가 마이크가 닫히면 이어서 냄(15초 넘게 묵은 말은 버림). 경고는 듣기를 그만두게 하고 곧바로 말함
// 2.5.0(빌드 261002-A8, 대표님 지시) 길눈이 한 말을 갤럭시 워치에도 넘김(WatchLink.malBonae — 아이폰 SoriEngine 과 같이 세 글자 이상인 말만)
// 2.6.0(빌드 261002-A9, 대표님 지시) 긴급통화 중(tonghwaJung)에는 길눈 말소리를 내지 않음 — 말은 마지막 말로만 간직하고, 경고는 길게 진동(아이폰 SoriEngine 2.12.0과 같음)
// 2.7.0(빌드 261002-B1, 대표님 지시) 묶음 b5 — 길눈이 말하면 방송 소리를 줄이고(경고는 멈춤, 기사 읽기는 쉼) 말이 끝나면 되돌림(BangsongDuck),
//   말로 하기가 듣는 동안은 방송 멈춤. 묶음 b6 — 길눈 목소리(선희, NasMoksori)와 목소리 고르기. 경고는 늘 폰 목소리로 곧바로.
//   말하는 중(malhaneunJung)은 폰 목소리와 선희 목소리를 함께 봄(확신음·신호기 소리가 선희 목소리와 겹치지 않게)
package kr.or.ada.app.gilnun

import android.content.Context
import android.media.AudioAttributes
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale

enum class MalGeup { JEONGBO, ANNAE, GYEONGGO }

object Sori {
    private var tts: TextToSpeech? = null
    private var junbi = false
    private val main = Handler(Looper.getMainLooper())
    private val dunmal = HashMap<String, Long>()
    private var beon = 0
    private val kkeutJul = HashMap<String, () -> Unit>()
    @Volatile private var ttsMalhaneun = false
    /** 2.27.0 길눈이 말한 횟수(기초 시험이 셈) */
    @Volatile var malHaneunSu = 0
    /** 2.27.0 마지막으로 경고를 낸 때(말 자르고 새로 말하기가 경고는 끊지 않게) */
    private var gyeonggoTtae = 0L
    /** 길눈이 말하는 중 — 폰 목소리 또는 선희 목소리(2.7.0 b6) */
    val malhaneunJung: Boolean get() = ttsMalhaneun || NasMoksori.malhaneunJung || System.currentTimeMillis() < tokbaekKkaji
    /** 2.514.0 톡백에 건넨 말을 다 읽을 즈음 — 카메라 눈의 다음 말과 마이크 열기가 겹치지 않게 */
    @Volatile private var tokbaekKkaji = 0L
    var majimak = ""
        private set
    /** 말소리를 꺼 두셨을 때 톡백으로 알리는 자리(화면이 채움) */
    var tokbaek: ((String) -> Unit)? = null

    /** 2.6.0 긴급통화 중 — 길눈 말소리를 내지 않음(GinGeup 이 켜고 끔) */
    @Volatile var tonghwaJung = false
    /** 2.30.0 폰 전화 중(벨·걸기·통화) — JeonhwaGamsi 가 켜고 끔. 긴급통화 때와 같이 말하지 않고 경고는 진동 */
    @Volatile var jeonhwaJung = false
    /** 지금 길눈이 소리를 내면 안 됨(긴급통화 중이거나 전화 중) */
    val malAnham: Boolean get() = tonghwaJung || jeonhwaJung

    /** 2.4.0 말로 하기가 마이크를 열어 둔 동안 */
    @Volatile var deutneunJung = false
        private set
    /** 2.4.0 듣는 중에 경고가 오면 — 듣기를 그만두게(MalHagi 가 채움) */
    var gyeonggoHook: (() -> Unit)? = null
    private class Matgim(val t: String, val geup: MalGeup, val f: (() -> Unit)?, val ttae: Long, val gal: String)

    // ── 2.516.18 여덟째 과제 화면을 만질 때(이사장님 12-31 12시 50분 「그래」, 아이폰과 같음) ──
    /** 줄에 선 말 하나 — 어느 갈래의 말인가(말을 시킨 자리 이름), 들어온 때, 만지신 뒤 남긴 말인가, 그때의 안내 표시 */
    class Jul(val t: String, val geup: MalGeup, val gal: String, val f: (() -> Unit)?, val ttae: Long, var manjim: Boolean = false, var pyo: String = "") {
        val gyeonggo get() = geup == MalGeup.GYEONGGO
        val cho get() = (System.currentTimeMillis() - ttae) / 1000.0
    }
    /** 톡백이 만지신 곳을 읽는 동안 기다리는 말 */
    private val daegi = ArrayList<Jul>()
    /** 폰 목소리 줄에 세워 두고 아직 시작하지 않은 말 */
    private val ttsJul = java.util.Collections.synchronizedMap(LinkedHashMap<String, Jul>())
    /** 톡백이 만지신 곳을 다 읽을 즈음 */
    private var ilgiKkaji = 0L
    /** 폰 목소리가 지금 하는 말 — 아홉째 과제 */
    @Volatile private var ttsJigeum: Jul? = null
    /** 폰 목소리로 말하는 동안 기다리는 카메라 말 — 길 안내가 먼저 나가게 조용해진 뒤에 말함 */
    private val nunJul = ArrayList<Jul>()
    private fun nunBiugi() { val l = ArrayList(nunJul); nunJul.clear(); l.forEach { beorigi(it) } }
    private var daegiYeyak = false
    /** 지금 안내의 표시 — 가실 곳·단계·탈것·점지도·받은 길이 하나라도 바뀌면 달라짐 */
    private fun annaePyo(): String {
        val y = YeojeongEngine.jigeum
        return "${y?.sijak}|${y?.mokjeok?.ireum}|${y?.danggye}|${y?.talgeot}|${JeomEngine.gil?.id}|${JeomEngine.georeoJung}|${MalgilEngine.geotneun}|${DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE}|${AnnaeEngine.gilPyo}"
    }
    /** 말을 시킨 자리 이름 — 이 파일을 뺀 첫 자리 */
    private fun galChatgi(): String {
        for (e in Throwable().stackTrace) {
            val n = e.className
            if (n == "kr.or.ada.app.gilnun.Sori" || n.startsWith("kr.or.ada.app.gilnun.Sori$")) continue
            return n.substringAfterLast('.').substringBefore('$')
        }
        return ""
    }
    private fun beorigi(m: Jul) { m.f?.let { main.post(it) } }
    private fun daegiBiugi() { val l = ArrayList(daegi); daegi.clear(); l.forEach { beorigi(it) } }
    /** 톡백이 다 읽었으면 기다리던 말을 차례로 내보냄 — 만지신 뒤 남긴 말은 지났거나 안내가 바뀌었으면 버림 */
    private fun daegiBoda() {
        if (daegi.isEmpty()) return
        val nam = ilgiKkaji - System.currentTimeMillis()
        if (nam > 0) {
            if (!daegiYeyak) { daegiYeyak = true; main.postDelayed({ daegiYeyak = false; daegiBoda() }, nam + 150) }
            return
        }
        val l = ArrayList(daegi); daegi.clear()
        val pyo = annaePyo()
        var beorim = 0
        for (m in l) {
            if (m.manjim && (!NamginMal.yuhyo(m.gal, m.gyeonggo, m.cho, m.t) || (!NamginMal.geuphan(m.gal, m.gyeonggo) && m.pyo != pyo))) { beorim += 1; beorigi(m); continue }
            dunmal.remove(m.t)
            malHana(m)
        }
        if (beorim > 0) Girok.namgi("teochi_beorim", mapOf("n" to beorim))
    }
    private val matgim = ArrayList<Matgim>()

    private var ctxJeojang: Context? = null

    fun sijak(ctx: Context) {
        ctxJeojang = ctx.applicationContext
        if (tts != null) return
        tts = TextToSpeech(ctx.applicationContext) { st ->
            if (st == TextToSpeech.SUCCESS) {
                // 2.25.0 한국어 목소리 자료가 없으면 알고 기록(그래도 말은 시도함)
                val ra = tts?.setLanguage(Locale.KOREAN) ?: TextToSpeech.LANG_NOT_SUPPORTED
                if (ra < 0) Girok.namgi("sori_eoneo", mapOf("r" to ra))
                tts?.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                junbi = true
                Girok.namgi("sori_junbi", mapOf("ok" to true))
            } else {
                Girok.namgi("sori_junbi", mapOf("ok" to false, "st" to st))
            }
        }
        tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String?) { ttsMalhaneun = true; if (id != null) ttsJigeum = ttsJul.remove(id) }
            override fun onDone(id: String?) { kkeut(id) }
            @Deprecated("옛 안드로이드")
            override fun onError(id: String?) { kkeut(id) }
            override fun onStop(id: String?, interrupted: Boolean) { kkeut(id) }
        })
    }

    private fun kkeut(id: String?) {
        main.post {
            ttsMalhaneun = tts?.isSpeaking == true
            if (!malhaneunJung) malKkeutTtae = System.currentTimeMillis()   // 2.101.0
            if (!malhaneunJung) BangsongDuck.malKkeut()   // 2.7.0 b5 0.35초 뒤에도 조용하면 방송을 되돌림
            val f = id?.let { ttsJul.remove(it); kkeutJul.remove(it) }
            f?.invoke()
            if (nunJul.isNotEmpty() && !malhaneunJung && daegi.isEmpty()) { val n = nunJul.removeAt(0); dunmal.remove(n.t); malHana(n) }   // 2.516.18 조용해졌으면 기다리던 카메라 말
        }
    }

    private val ppareugi: Float get() = listOf(0.6f, 0.8f, 1.0f, 1.25f, 1.5f)[Seoljeong.bbareugiDan.coerceIn(0, 4)]

    private var majimakGyeonggo: Pair<String, Long>? = null
    /** 어떤 부저인가 — 위험을 알리는 말만(아이폰과 같음) */
    fun bujeoGalla(t: String): Int? = when {
        t.contains("낙상") -> 0
        t.contains("건널목입니다. 멈추십시오") -> 1
        t.contains("막다른 길입니다") -> 2
        t.contains("고칠 곳입니다") -> 3
        t.contains("벗어났습니다") || t.contains("확인이 어렵습니다") || t.contains("안내가 끊겼습니다") -> 4
        else -> null
    }
    private var bujeoBeon = 0
    private fun jabong() = ctxJeojang?.packageName == "kr.or.ada.jabong"   // 자봉은 말소리를 꺼 두면 그대로 조용히
    private val KKOK = Regex("[0-9]+시|걸음|미터|신호등|차 소리|주머니")
    /** 부저 뒤에도 말로 남기는 문장 — 움직이시는 데 꼭 필요한 것만(아이폰과 같음) */
    fun bujeoKkori(t: String): String = t.split(". ").filter { !it.contains("벗어났습니다") && !it.contains("비켜나") && KKOK.containsMatchIn(it) }
        .joinToString(" ") { if (it.endsWith(".")) it else "$it." }
    /** 「무슨 경고야」 */
    fun gyeonggoMal(): String {
        val g = majimakGyeonggo
        val cho = if (g == null) 9999L else (System.currentTimeMillis() - g.second) / 1000
        if (g == null || cho >= 600) return "조금 전에 울린 경고가 없습니다. 낮은 소리 세 번은 낙상 주의. 높고 낮은 소리가 번갈아 나면 건널목. 낮은 소리가 길게 한 번 나면 막다른 길. 짧은 소리 두 번은 점지도에서 고칠 곳. 중간 소리 한 번은 길에서 벗어났거나 안내가 끊긴 것입니다."
        return (if (cho < 60) "방금" else "${cho / 60}분 전") + " 울린 경고는 이것입니다. " + g.first
    }

    /** 길눈이 말하기. 다 말한 뒤 할 일이 있으면 kkeutnamyeon 에 */
    fun mal(t0: String, geup: MalGeup = MalGeup.ANNAE, kkeutnamyeon: (() -> Unit)? = null) {
        val t = Jjalge.juri(t0.trim(), geup)   // 2.516.18 할일장 68 짧게 말하기
        if (t.isEmpty()) { kkeutnamyeon?.let { main.post(it) }; return }
        val gal = galChatgi()
        main.post { malHana(Jul(t, geup, gal, kkeutnamyeon, System.currentTimeMillis())) }
    }

    private fun malHana(m: Jul) {
        val t = m.t; val geup = m.geup; val gal = m.gal; val kkeutnamyeon = m.f
        run {
            // 2.513.0 (261220, 이사장님 승인 16시 41분, 아이폰과 같음) 위험 경고는 말 대신 부저와 진동으로. 처음 세 번은 말을 다 붙이고, 그 뒤로는 어느 쪽으로 몇 걸음처럼 꼭 필요한 것만 짧게, 그 뒤로는 「무슨 경고야」로 들으심
            val bn = if (geup == MalGeup.GYEONGGO && !malAnham && !(jabong() && !Seoljeong.malKyeojim)) bujeoGalla(t) else null
            if (bn != null) {
                val nw = System.currentTimeMillis()
                val ap0 = dunmal["부저$bn"]
                if (ap0 != null && nw - ap0 < 3000) { kkeutnamyeon?.let { main.post(it) }; return }
                dunmal["부저$bn"] = nw
                majimakGyeonggo = t to nw
                GinGeup.jindongGilge(false)
                Eum.naegi(EumJong.values()[EumJong.BUJEO0.ordinal + bn])
                val p = ctxJeojang?.getSharedPreferences("gilnun", Context.MODE_PRIVATE)
                val su = p?.getInt("bujeo$bn", 0) ?: 0
                Girok.namgi("bujeo", mapOf("n" to bn, "su" to su))
                majimak = t
                val hal = if (su >= 3) bujeoKkori(t) else t
                if (su < 3) p?.edit()?.putInt("bujeo$bn", su + 1)?.apply()
                if (hal.isEmpty()) { kkeutnamyeon?.let { main.postDelayed(it, 900) }; return }
                val bb = bujeoBeon
                main.postDelayed({ if (bb == bujeoBeon) malHana(Jul(hal, MalGeup.ANNAE, NamginMal.GYEONGGO_MAL, kkeutnamyeon, System.currentTimeMillis())) else kkeutnamyeon?.invoke() }, 1000)   // 부저가 끝난 뒤에 말을 붙임
                return
            }
            malDeureonTtae = System.currentTimeMillis()   // 2.101.0
            // 2.6.0 긴급통화 중 — 말하지 않고, 경고는 길게 진동
            if (malAnham) {   // 2.30.0 전화 중에도
                majimak = t
                if (geup == MalGeup.GYEONGGO) GinGeup.jindongGilge(true)
                kkeutnamyeon?.let { main.post(it) }
                return
            }
            // 2.4.0 마이크가 열려 있으면 — 경고는 듣기를 그만두게 하고 곧바로, 다른 말은 맡아 둠
            if (deutneunJung) {
                if (geup == MalGeup.GYEONGGO) {
                    deutneunJung = false
                    gyeonggoHook?.invoke()
                } else {
                    matgim.add(Matgim(t, geup, kkeutnamyeon, System.currentTimeMillis(), gal))
                    while (matgim.size > 4) matgim.removeAt(0).f?.let { main.post(it) }
                    return
                }
            }
            // 2.516.18 톡백이 만지신 곳을 읽는 동안은 기다렸다가 말함(경고는 곧바로, 아이폰 2.103.0과 같음)
            if (!NamginMal.geuphan(gal, m.gyeonggo) && Seoljeong.malKyeojim && !jabong() && (daegi.isNotEmpty() || System.currentTimeMillis() < ilgiKkaji)) {
                // 만지신 뒤 남겨 둔 같은 갈래의 길 안내는 새 안내가 오면 버림(열 걸음 앞 → 지금 도십시오)
                if (gal in NamginMal.ANNAE) { val yet = daegi.filter { it.manjim && it.gal == gal && it !== m }; daegi.removeAll(yet.toSet()); yet.forEach { beorigi(it) } }
                daegi.add(m); daegiBoda()
                return
            }
            majimak = t
            if (t.length > 2) WatchLink.malBonae(t)   // 2.5.0 워치에 마지막 안내로
            if (geup == MalGeup.GYEONGGO) GinGeup.jindongGilge(false)   // 2.509.0 경고는 먼저 짧게 진동
            if (!Seoljeong.malKyeojim) {   // 2.509.0 (261219) 끄면 경고 말도 꺼짐
                tokbaek?.invoke(t)
                // 2.514.0 8초에서 끊지 않고 글 길이만큼(길게 여쭈면 톡백이 읽는 중에 마이크가 열리던 일)
                val gil = (800 + t.length * 120L).coerceAtMost(45000)
                if (!jabong()) tokbaekKkaji = System.currentTimeMillis() + gil
                kkeutnamyeon?.let { main.postDelayed(it, gil) }
                return
            }
            val now = System.currentTimeMillis()
            val ap = dunmal[t]
            if (ap != null && now - ap < 3000 && kkeutnamyeon == null) return
            dunmal[t] = now
            if (dunmal.size > 60) dunmal.entries.removeAll { now - it.value > 10000 }
            val tt = tts
            if (tt == null || !junbi) {
                tokbaek?.invoke(t)
                kkeutnamyeon?.let { main.postDelayed(it, 1500) }
                return
            }
            // 2.516.18 아홉째 과제 길 안내가 카메라 설명보다 먼저(이사장님 12-31 13시 6분, 아이폰과 같음) — 카메라 설명을 하던 중이면 끊고 길 안내부터
            if (geup != MalGeup.GYEONGGO) {
                if (NasMoksori.kyeojim) {
                    if (NasMoksori.nunKkeunki(gal)) { tt.stop(); ttsMalhaneun = false; Girok.namgi("nun_kkeunki", mapOf("annae" to t.take(20))); main.post { main.post { NasMoksori.ieo() } } }
                } else {
                    val j = ttsJigeum
                    if (ttsMalhaneun && gal in NamginMal.NUN) { nunJul.add(m); while (nunJul.size > 2) beorigi(nunJul.removeAt(0)); return }
                    if (ttsMalhaneun && j != null && NamginMal.kkeunki(j.gal, j.gyeonggo, gal)) {
                        // 뒤에 선 말은 떼어 두었다가 차례대로 다시 세움
                        val dwi = synchronized(ttsJul) { LinkedHashMap(ttsJul) }; ttsJul.clear()
                        dwi.keys.forEach { kkeutJul.remove(it) }
                        ttsJigeum = null; tt.stop(); ttsMalhaneun = false
                        Girok.namgi("nun_kkeunki", mapOf("annae" to t.take(20)))
                        dwi.values.forEach { dunmal.remove(it.t); malHana(it) }
                        majimak = t
                    }
                }
            }
            // 2.27.0 말 자르고 새로 말하기(설정에서 켬, 아이폰 2.9.0 malJaru) — 하던 안내를 끊고 새 안내부터(경고는 끊지 않음)
            malHaneunSu += 1
            if (geup == MalGeup.GYEONGGO) gyeonggoTtae = now
            else if (geup == MalGeup.ANNAE && Seoljeong.malJaru && malhaneunJung && now - gyeonggoTtae > 6000) {
                tt.stop()
                ttsMalhaneun = false
                NasMoksori.meomchugiBaro()
                Girok.namgi("mal_jaru")
            }
            NasMoksori.moksoriJeogyong(tt)   // 2.7.0 b6 목소리 고르기(설정 — 말하기 설정)
            BangsongDuck.malSijak(geup)      // 2.7.0 b5 방송 소리를 작게(경고는 멈춤, 기사 읽기는 쉼)
            // 2.7.0 b6 길눈 목소리(선희, 나스 sori/mal.php) — 경고가 아니면 NasMoksori 줄로. 선희 소리와(못 받으면) 폰 목소리 대신 말하기가 한 줄로 차례대로
            if (geup == MalGeup.GYEONGGO) { tt.stop(); NasMoksori.meomchugiBaro() }   // 2.509.0 경고도 설정한 목소리 하나로 — 하던 말만 끊고 앞세움
            if (NasMoksori.kyeojim) {
                NasMoksori.julSeugi(t, geup, kkeutnamyeon, m) { daesinKkeut ->
                    beon += 1
                    val id2 = "m$beon"
                    kkeutJul[id2] = daesinKkeut
                    tt.setSpeechRate(ppareugi)
                    if (tt.speak(t, TextToSpeech.QUEUE_ADD, Bundle(), id2) != TextToSpeech.SUCCESS) malMotham(id2, t) else jikimi(id2, t, 0)
                }
                return
            }
            if (geup == MalGeup.GYEONGGO) NasMoksori.meomchugi()   // 경고는 기다리지 않고 폰 목소리로 곧바로
            beon += 1
            val id = "m$beon"
            if (kkeutnamyeon != null) kkeutJul[id] = kkeutnamyeon
            ttsJul[id] = m
            tt.setSpeechRate(ppareugi)
            val q = if (geup == MalGeup.GYEONGGO) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
            val b = Bundle()
            if (tt.speak(t, q, b, id) != TextToSpeech.SUCCESS) malMotham(id, t) else jikimi(id, t, 0)
        }
    }

    /** 2.25.0 (전체 점검) 폰 목소리 엔진이 말을 받지 못함 — 기다리는 일을 풀고 엔진을 새로 세움(그대로 두면 「말하는 중」이 남아 안내·방송이 모두 멈춤) */
    private fun malMotham(id: String, t: String) {
        ttsJul.remove(id)
        Girok.namgi("sori_motham", mapOf("t" to t.take(20)))
        ttsMalhaneun = false
        kkeutJul.remove(id)?.let { main.post(it) }
        BangsongDuck.malKkeut()
        tokbaek?.invoke(t)
        val c = ctxJeojang
        try { tts?.shutdown() } catch (e: Exception) {}
        tts = null
        junbi = false
        if (c != null) main.postDelayed({ sijak(c) }, 500)
    }

    /** 2.25.0 끝남 알림이 오지 않아도 말 줄이 멈추지 않게 — 넉넉히 기다린 뒤에도 조용하면 끝난 것으로 봄 */
    private fun jikimi(id: String, t: String, beonjjae: Int) {
        main.postDelayed({
            if (!kkeutJul.containsKey(id) && !ttsMalhaneun) return@postDelayed
            if (tts?.isSpeaking == true && beonjjae < 4) { jikimi(id, t, beonjjae + 1); return@postDelayed }
            Girok.namgi("sori_jikimi", mapOf("beon" to beonjjae))
            kkeut(id)
        }, 4000L + t.length * 250L)
    }

    /** 방금 한 말 다시 */
    // 2.516.4 과제 19(아이폰 2.516.3 「숨 죽이기」와 같음, 이사장님 12-25 11시 39분) 말하는 중에 「하이」·「헤이」·「길눈」 앞소리가 들리면 하던 말을 바로 멈춰 귀를 비움.
    //   1.5초 안에 부름이 맞으면 그대로 듣고(sumKkeut), 아니면 하던 말을 처음부터 다시 함. 안드로이드 폰 목소리는 잠깐 멈췄다 이어 말할 수 없어 다시 말함
    private var sumT = 0L
    fun sumJugigi(): Boolean {
        if (!malhaneunJung || jegaBureumMal || System.currentTimeMillis() - sumT < 3000) return false
        val m = majimak
        sumT = System.currentTimeMillis()
        main.post { tts?.stop(); ttsMalhaneun = false; NasMoksori.meomchugiBaro(); tokbaekKkaji = 0L }
        Girok.namgi("sum_jugigi", mapOf("mal" to m.take(20)))
        val t0 = sumT
        main.postDelayed({ if (sumT == t0) { sumT = 0L; if (m.isNotEmpty()) { dunmal.remove(m); mal(m) }; Girok.namgi("sum_pulgi") } }, 1500)
        return true
    }
    fun sumKkeut() { sumT = 0L }
    fun dasiDeutgi() { if (majimak.isNotEmpty()) { dunmal.remove(majimak); mal(majimak) } }

    /** 2.101.0 (261125, 아이폰 2.136.0과 같음) 말을 마친 때 — 받아쓰기가 조금 늦게 적는 길눈 제 말소리를 부름으로 듣지 않게 1.5초 더 봄 */
    @Volatile var malKkeutTtae = 0L
        private set
    /** 2.101.0 길눈이 제 입으로 「길눈」·「하이」를 말하는 중이거나 막 마쳤는가 */
    val jegaBureumMal: Boolean get() =
        (malhaneunJung || System.currentTimeMillis() - malKkeutTtae < 1500) && (majimak.contains("길눈") || majimak.contains("하이"))

    /** 2.101.0 (261125, 이사장님 말씀 「화면을 터치하면 그 신호를 반드시 지키도록」) 화면을 만지시면 하던 말을 곧바로 멈춤 — 경고는 끊지 않음 */
    private var malDeureonTtae = 0L
    /** ilgi — 톡백이 만지신 곳을 읽을 초(2.516.18) */
    fun teochiMeomchum(ilgi: Double = 0.0) {
        main.post {
            if (!jabong()) { manjimNamgigi(ilgi); return@post }   // 2.516.18 길눈은 기다리던 길 안내와 경고를 남김
            if (Eum.bujeoMeomchugi()) bujeoBeon += 1
            tokbaekKkaji = 0L; GeoneunEumak.manjim()
            if (!malhaneunJung) return@post
            // 앱이 새 화면·결과를 보이며 커서를 옮긴 것(말이 막 들어온 1.5초 안)은 만짐으로 치지 않음
            if (System.currentTimeMillis() - malDeureonTtae < 1500) return@post
            Girok.namgi("teochi_meomchum", mapOf("mal" to majimak.take(20)))
            tts?.stop(); ttsMalhaneun = false; NasMoksori.meomchugiBaro(); BangsongDuck.malKkeut()
            malKkeutTtae = System.currentTimeMillis()
        }
    }

    /** 2.516.18 여덟째 과제 — 화면을 만지시면 하던 말은 바로 멈추고, 기다리던 길 안내와 경고만 남겨 톡백이 다 읽은 뒤 이어서 말함(경고는 곧바로).
     *  그만·하던 일 멈추기·부르심은 meomchugi 그대로(기다리던 말까지 거둠) */
    private fun manjimNamgigi(ilgi: Double) {
        val now = System.currentTimeMillis()
        if (ilgi > 0) ilgiKkaji = now + (ilgi * 1000).toLong()
        Eum.bujeoMeomchugi()   // 부저 소리는 멈추되 뒤에 붙을 경고의 짧은 말은 그대로 둠
        tokbaekKkaji = 0L; GeoneunEumak.manjim()
        if (!malhaneunJung && daegi.isEmpty()) return
        // 앱이 새 화면·결과를 보이며 커서를 옮긴 것(말이 막 들어온 1.5초 안)은 만짐으로 치지 않음
        if (now - malDeureonTtae < 1500) return
        val malhadeon = malhaneunJung
        if (malhadeon) Girok.namgi("teochi_meomchum", mapOf("mal" to majimak.take(20)))
        // 아직 시작하지 않은 말을 모음 — 남길 말의 「다 말한 뒤 할 일」은 멈출 때 부르지 않게 떼어 둠
        val seon = ArrayList<Jul>()
        val ttsId = synchronized(ttsJul) { LinkedHashMap(ttsJul) }
        ttsJul.clear(); nunBiugi()
        ttsId.forEach { (id, m) -> kkeutJul.remove(id); seon.add(m) }
        if (malhadeon) { tts?.stop(); ttsMalhaneun = false }
        NasMoksori.meomchugiBaro { seon.add(it); true }
        seon.addAll(daegi); daegi.clear()
        val pyo = annaePyo()
        val l = seon.filter { !it.manjim || NamginMal.geuphan(it.gal, it.gyeonggo) || it.pyo == pyo }
        val nam = NamginMal.goreugi(l.map { NamginMal.Han(it.gal, it.gyeonggo, it.cho, it.t) }).map { l[it] }
        seon.forEach { if (it !in nam) beorigi(it) }
        nam.forEach { it.manjim = true; it.pyo = pyo }
        if (malhadeon) { BangsongDuck.malKkeut(); malKkeutTtae = now }
        if (nam.isEmpty()) return
        Girok.namgi("teochi_namgim", mapOf("n" to nam.size, "mal" to nam[0].t.take(20)))
        for (m in nam) if (NamginMal.geuphan(m.gal, m.gyeonggo)) { dunmal.remove(m.t); malHana(m) } else daegi.add(m)
        daegiBoda()
    }

    /** 하던 말을 멈춤 */
    fun meomchugi() { main.post { daegiBiugi(); nunBiugi(); bujeoBeon += 1; tokbaekKkaji = 0L; Eum.bujeoMeomchugi(); tts?.stop(); ttsMalhaneun = false; NasMoksori.meomchugi(); BangsongDuck.malKkeut() } }   // 2.7.0 b5·b6

    /** 2.4.0 말로 하기가 마이크를 엶 — 하던 말을 멈추고, 닫힐 때까지 경고가 아닌 말은 맡아 둠 */
    fun deutgiSijak() {
        main.post {
            BangsongDuck.deutgi(true)    // 2.7.0 b5 말로 하기가 듣는 동안 방송 멈춤
            daegiBiugi(); nunBiugi()     // 2.516.18 줄에 선 말과 같이 거둠
            tts?.stop()
            NasMoksori.meomchugi()       // 2.7.0 b6 마이크가 열리면 선희 목소리도 멈춤
            ttsMalhaneun = false
            deutneunJung = true
        }
    }

    /** 2.4.0 마이크가 닫힘 — 맡아 둔 말을 이어서 냄(15초 넘게 묵은 말은 버림) */
    fun deutgiKkeut() {
        main.post {
            BangsongDuck.deutgi(false)   // 2.7.0 b5 다시 틂
            deutneunJung = false
            if (matgim.isEmpty()) return@post
            val l = ArrayList(matgim)
            matgim.clear()
            val now = System.currentTimeMillis()
            for (m in l) {
                if (now - m.ttae > 15000) { m.f?.let { main.post(it) }; continue }
                malHana(Jul(m.t, m.geup, m.gal, m.f, m.ttae))
            }
        }
    }
}
