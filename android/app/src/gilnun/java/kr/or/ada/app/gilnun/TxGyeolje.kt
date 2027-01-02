// 2.516.25 (이사장님 2027-01-02 22시 35분 할일장 304 — 비행기와 같게, 아이폰 TxGyeolje.swift 와 같음) 시외버스 결제 — 시외버스 카드 화면에서만 움직임.
//   카드 회사를 고름 → 본인 인증 창(휴대폰·카카오뱅크·토스, 승인은 이용자가 하심) → 차편·시각·금액·카드를 읽어 드리고 「결제해」 → 얼굴·지문이나 폰 암호 → 칸을 채우고 「예매하기」를 한 번만 누름.
package kr.or.ada.app.gilnun

import android.app.KeyguardManager
import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.webkit.JsResult
import android.webkit.WebView
import org.json.JSONArray
import org.json.JSONObject

internal object TxGyeolje {
    private enum class Dan { EOPSEUM, SUDAN, INJEUNG, INJEUNGJUNG, HWAGIN, BONIN, GIDARIM, SILPAE, IMI }
    private var dan = Dan.EOPSEUM
    private var web: WebView? = null
    private var mok: List<Pair<String, GyeoljeKadeu>> = emptyList()
    private var gorn = 0
    private var won = 0
    private var ilneunJung = false
    private var nulleotta = false          // 결제 단추를 누름 — 다시 누르지 않음
    private var beon = 0
    private val main = Handler(Looper.getMainLooper())
    private val yd get() = YemaeDoumi
    /** 지금 열려 있는 예매 창이 이 결제의 창인지 */
    private val naChang: Boolean get() = web != null && yd.web === web && yd.chapyeon?.jong == "siwoe"
    val gidarimJung: Boolean get() = dan == Dan.GIDARIM && naChang

    private fun ibeonHwamyeon(w: WebView?): Boolean {
        val u = try { Uri.parse(w?.url ?: return false) } catch (e: Exception) { return false }
        return u.scheme == "https" && u.host == "txbus.t-money.co.kr" && (u.path ?: "").contains("readPcpySats")
    }
    private fun girok(e: String, o: Map<String, Any> = emptyMap()) = Girok.namgi("yemae_tx_gyeolje", o + mapOf("il" to e))
    private fun puli(r: String?): JSONObject = try { JSONObject(JSONArray("[" + r + "]").getString(0)) } catch (e: Exception) { JSONObject() }

    private fun mutgi(d: Dan, m: String, gari: List<String>) { dan = d; yd.ybPan(gari, m)
        if (!boim) { Sori.mal("시외버스 결제 알림입니다. " + m.replace(Regex(" ?1번 .*$"), "") + " 이어서 하시려면 예매 계속하자라고 말씀해 주십시오."); return }   // 다른 화면에 가 계시면 알리기만
        MalHagi.nujeunDap(m, true)
    }
    private fun allida(m: String) { yd.ybPan(emptyList(), m); Sori.mal(m) }
    private fun bogi(gari: List<String>) = gari.mapIndexed { i, x -> "${i + 1}번 $x" }.joinToString(", ") + ". 번호로 말씀해 주십시오."

    /** 결제 화면이 떴을 때 — 맡으면 true */
    fun sijak(w: WebView?): Boolean {
        if (yd.chapyeon?.jong != "siwoe" || w == null || !ibeonHwamyeon(w)) return false
        val a = MalHagi.hwalseong?.get() ?: return false
        if ((dan != Dan.EOPSEUM || ilneunJung) && web === w) return true   // 화면이 같은 말을 두 번 보내도 한 번만 여쭘
        biugi()
        web = w; jikin = w; ilneunJung = true
        w.evaluateJavascript(ILGI) { r ->
            if (web !== w) return@evaluateJavascript
            ilneunJung = false
            val j = puli(r)
            won = j.optInt("won", 0); tteo = j.optString("si", "")
            if (won <= 0) { biugi(); yd.ybJikjeop("결제 화면의 금액을 읽지 못해 결제하지 않았습니다. 돈은 나가지 않았습니다. 화면에서 직접 확인해 주십시오."); return@evaluateJavascript }
            mok = GyeoljeSudan.kadeu(a).map { GyeoljeSudan.kadeuIreum(it) to it }
            girok("sijak", mapOf("su" to mok.size))
            if (mok.isEmpty()) { val n = won; biugi(); yd.ybJikjeop("모두 ${HanggongJosa.wonMal(n)}입니다. 등록해 두신 카드가 없어 길눈이 결제하지 못합니다. 설정의 내 서류 보관함에 카드를 등록해 두시면 다음부터 길눈이 결제해 드립니다. 지금은 화면에서 직접 하셔야 합니다. 돈은 아직 나가지 않았습니다."); return@evaluateJavascript }
            if (mok.size == 1) hoesaGoreugi("") else sudanMutgi("")
        }
        return true
    }
    private fun sudanMutgi(ap: String) {
        val g = mok.map { it.first } + "결제하지 않기"
        mutgi(Dan.SUDAN, ap + "모두 ${HanggongJosa.wonMal(won)}입니다. 무엇으로 결제할까요? " + bogi(g), g)
    }
    private fun hwaginMutgi(ap: String) {
        val c = yd.chapyeon ?: return
        val n = c.nal.filter { it.isDigit() }
        val nal = if (n.length == 8) "${n.substring(4, 6).toInt()}월 ${n.substring(6).toInt()}일 " else ""
        val pyo = nal + (if (tteo.isEmpty() && c.sigan.isEmpty()) "" else HanggongJosa.siganMal(tteo.ifEmpty { c.sigan }) + " ") + "${c.chul}에서 ${c.dochak} 가는 시외버스" + (if (c.maesu > 1) " ${c.maesu}사람" else "")
        val k = mok[gorn]
        val g = listOf("결제하기", "결제하지 않기")
        mutgi(Dan.HWAGIN, ap + "$pyo, 모두 ${HanggongJosa.wonMal(won)}입니다. ${k.first} 카드로 결제할까요? 아직 돈은 나가지 않았습니다. " + bogi(g), g)
    }

    // MARK: 카드 회사와 본인 인증
    private val INJEUNG = listOf("휴대폰", "카카오뱅크", "토스")
    private var tteo = ""
    private var injeungBun = 0
    private var chang = false
    /** 카드 회사를 고름 — 카드 번호는 아직 넣지 않음 */
    private fun hoesaGoreugi(ap: String) {
        val w = web ?: return
        val b = beon
        w.evaluateJavascript(hoesaJS(mok[gorn].second.ireum)) { r ->
            if (beon != b || web !== w) return@evaluateJavascript
            val j = puli(r)
            if (j.optString("hs").isEmpty()) {
                girok("hoesa_mot")
                val m = "결제 화면에서 ${mok[gorn].first} 카드의 회사를 고르지 못했습니다. 돈은 나가지 않았습니다. "
                if (mok.size > 1) sudanMutgi(m) else { biugi(); yd.ybJikjeop(m + "화면에서 직접 골라 주십시오.") }
                return@evaluateJavascript
            }
            val gita = j.optBoolean("gita")
            girok("hoesa", mapOf("gita" to gita))
            if (j.optBoolean("in")) hwaginMutgi(ap) else injeungMutgi(ap + if (gita) "이 카드의 회사가 목록에 없어 기타국내카드로 골랐습니다. " else "")
        }
    }
    private fun injeungMutgi(ap: String) {
        val g = INJEUNG + "결제하지 않기"
        mutgi(Dan.INJEUNG, ap + "카드 주인 본인 인증을 하셔야 합니다. 무엇으로 인증할까요? 아직 돈은 나가지 않았습니다. " + bogi(g), g)
    }
    private fun injeungYeolgi(i: Int) {
        val w = web ?: return
        if (dan != Dan.INJEUNG) return
        dan = Dan.INJEUNGJUNG; chang = false; injeungBun++
        val my = injeungBun; val nm = INJEUNG[i]
        girok("injeung", mapOf("jong" to nm))
        allida("$nm 본인 인증 창을 엽니다. 열린 창에서 안내대로 인증을 끝내 주십시오. 끝나면 길눈이 이어서 결제를 여쭙니다. 그만두시려면 인증 그만이라고 말씀하십시오.")
        w.evaluateJavascript(injeungJS(nm)) { r -> if (injeungBun == my && dan == Dan.INJEUNGJUNG && r?.contains("dwem") != true) injeungAn("본인 인증 단추를 찾지 못했습니다. ") }
        main.postDelayed({ if (injeungBun == my && dan == Dan.INJEUNGJUNG && !chang) injeungAn("본인 인증 창이 열리지 않았습니다. ") }, 12000)
        injeungSalpim(my, 0)
    }
    /** 카드 주인 칸이 채워지면 인증이 끝난 것 — 10분까지 살핌 */
    private fun injeungSalpim(my: Int, n: Int) {
        main.postDelayed({
            val w = web
            if (injeungBun != my || dan != Dan.INJEUNGJUNG || w == null) return@postDelayed
            if (n >= 300) { yd.gyeoljeBiugi(); injeungAn("10분 동안 본인 인증이 끝나지 않았습니다. "); return@postDelayed }
            w.evaluateJavascript(INJEUNGBOM) { r ->
                if (injeungBun != my || dan != Dan.INJEUNGJUNG) return@evaluateJavascript
                if (r == "true") { injeungBun++; yd.gyeoljeBiugi(); girok("injeung_dwem"); hwaginMutgi("본인 인증이 되었습니다. ") } else injeungSalpim(my, n + 1)
            }
        }, 2000)
    }
    private fun injeungAn(m: String) { girok("injeung_an"); injeungBun++; injeungMutgi(m + "결제되지 않았습니다. ") }
    /** 본인 인증 창이 뜸·닫힘 — 맡으면 true */
    fun changYeolrim(): Boolean { if (dan != Dan.INJEUNGJUNG || !naChang) return false; chang = true; return true }
    fun changDathim(): Boolean {
        if (!naChang || dan == Dan.EOPSEUM) return false
        if (dan != Dan.INJEUNGJUNG) return true
        val my = injeungBun
        main.postDelayed({ if (injeungBun == my && dan == Dan.INJEUNGJUNG) injeungAn("본인 인증 창이 닫혔는데 인증이 되지 않았습니다. ") }, 4000)
        return true
    }

    /** 번호나 단추 — i는 1부터 */
    private fun gol(i: Int) {
        when (dan) {
            Dan.SUDAN -> if (i in 1..mok.size) { gorn = i - 1; hoesaGoreugi("") } else if (i == mok.size + 1) anham()
            Dan.INJEUNG -> if (i in 1..3) injeungYeolgi(i - 1) else if (i == 4) anham()
            Dan.HWAGIN -> if (i == 1) hagi() else if (i == 2) anham()
            Dan.SILPAE -> if (i == 1) { pulgi(); sudanMutgi("") } else if (i == 2) anham()
            Dan.IMI -> if (i == 1) { biugi(); yd.geumanDugi("예매 창을 닫았습니다. 카드사 앱이나 문자에서 결제되었는지 꼭 확인해 주십시오.") }
            else -> {}
        }
    }
    fun golIreum(t: String): Boolean {
        if (dan == Dan.EOPSEUM || !naChang) return false
        val i = yd.gari.indexOf(t)
        if (i < 0) return false
        gol(i + 1); return true
    }
    private fun pulgi() { nulleotta = false; web?.evaluateJavascript("window.__gnGyeolje=0", null) }
    private fun anham() { girok("anham"); biugi(); yd.geumanDugi("결제하지 않았습니다. 돈은 나가지 않았고, 잡아 둔 자리는 시간이 지나면 풀립니다.") }
    fun biugi() { dan = Dan.EOPSEUM; injeungBun++; chang = false; ilneunJung = false; web = null; mok = emptyList(); gorn = 0; nulleotta = false; won = 0; beon++ }

    /** 결제를 여쭙는 동안의 말 — 모르는 말은 결코 「네」로 받지 않음 */
    fun mal(z0: String, dap: (String, Boolean) -> Unit): Boolean {
        if (!hanjung) return false
        val z = z0.filter { it !in " .,!?~" }
        if (z.isEmpty() || z.contains("119") || z.contains("112") || z.contains("도와줘") || z.contains("살려")) return false
        fun bat(e: String) { girok("mal", mapOf("gol" to e)); dap("", false) }
        val gyeolMal = z.contains("결제") || z.contains("예매")
        // 예매 화면을 나가 계시면 번호나 「네」를 결제로 받지 않음 — 「예매 계속하자」나 결제 말씀에만 화면으로 돌아가 다시 여쭘
        if (!boim) {
            if (z.length > 14 || !(listOf("예매계속", "예매이어", "하던예매", "예매화면", "예매로돌아", "이어서예매", "결제계속", "결제화면", "하던결제").any { z.contains(it) } || (gyeolMal && !YbGyeolje.ttanMal(z)))) return false
            bat("dola"); MalHagi.hwalseong?.get()?.cheotHwamyeonEuro(YemaeHwamyeon())
            if (dan == Dan.EOPSEUM || dan == Dan.INJEUNGJUNG || dan == Dan.BONIN || dan == Dan.GIDARIM) Sori.mal(yd.allim) else MalHagi.nujeunDap(yd.allim, true)
            return true
        }
        if (dan == Dan.EOPSEUM) return false
        if (!gyeolMal && (dan != Dan.INJEUNG || !z.contains("전화")) && YbGyeolje.ttanMal(z)) { girok("mal", mapOf("gol" to "ttan")); return false }   // 날씨, 길 안내처럼 결제와 상관없는 말씀은 그 기능으로
        if (dan == Dan.INJEUNGJUNG) {
            if (z.contains("결제안") || z.contains("결제하지") || z.contains("예매그만") || z.contains("예매끝")) { bat("ani"); yd.gyeoljeBiugi(); anham(); return true }
            if (YbGyeolje.aniMal(z)) { bat("injeung_geuman"); yd.gyeoljeBiugi(); injeungAn("본인 인증을 그만두었습니다. "); return true }
            bat("injeungJung"); Sori.mal("본인 인증을 기다리고 있습니다. 열린 창에서 인증을 끝내 주십시오. 그만두시려면 인증 그만이라고 말씀하십시오."); return true
        }
        if (dan == Dan.BONIN || dan == Dan.GIDARIM) {
            bat("gidarim"); allida(if (dan == Dan.BONIN) "본인 확인을 기다리고 있습니다. 얼굴이나 지문, 폰 암호로 확인해 주십시오." else "결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return true
        }
        if (z == "다시" || (z.length <= 14 && listOf("다시말", "다시읽", "다시들", "뭐라고", "얼마", "못들었").any { z.contains(it) })) { bat("dasi"); MalHagi.nujeunDap(yd.allim, true); return true }
        val n = YbGyeolje.beonho(z)
        if (n != null && n in 1..yd.gari.size) { bat("$n"); gol(n); return true }
        if (z.length <= 8 && listOf("잠깐", "잠시", "기다려", "기다리").any { z.contains(it) }) { bat("mulleo"); Sori.mal("결제하지 않고 기다립니다. 준비되시면 길눈을 부르시고 번호로 말씀해 주십시오."); return true }
        if (YbGyeolje.aniMal(z)) { bat("ani"); if (dan == Dan.IMI) gol(1) else anham(); return true }
        if (dan == Dan.SUDAN) {
            val i = mok.indexOfFirst { k -> val m = k.second.ireum.replace(" ", "").replace("카드", ""); m.length >= 2 && z.contains(m) }
            if (i >= 0) { bat("ireum"); gol(i + 1); return true }
        }
        if (dan == Dan.INJEUNG) {
            val i = INJEUNG.indexOfFirst { z.contains(it) }.let { if (it >= 0) it else if (z.contains("핸드폰") || z.contains("전화")) 0 else if (z.contains("카카오")) 1 else -1 }
            if (i >= 0) { bat("injeung_ireum"); gol(i + 1); return true }
        }
        if (dan == Dan.HWAGIN && mok.size > 1 && (z.contains("다른카드") || z.contains("다른걸로"))) { bat("dareun"); sudanMutgi(""); return true }
        if (dan == Dan.HWAGIN && YbGyeolje.yeMal(z)) { bat("ye"); gol(1); return true }
        if (dan == Dan.SILPAE && z.contains("다시결제")) { bat("dasi_gyeolje"); gol(1); return true }
        bat("mot"); MalHagi.nujeunDap("알아듣지 못했습니다. 결제하지 않고 기다립니다. " + bogi(yd.gari), true); return true
    }
    /** 이 결제의 창이 열려 있는지(끝난 뒤 일정에 넣으실 때까지) */
    val hanjung: Boolean get() = if (dan != Dan.EOPSEUM) naChang else (jikin != null && yd.web === jikin && !boim)
    private var jikin: WebView? = null
    private var jinamTtae = 0L
    private val boim: Boolean get() = MalHagi.hwalseong?.get()?.wiHwamyeon is YemaeHwamyeon

    // MARK: 채우고 누르기
    private fun hagi() {
        val w = web; val a = MalHagi.hwalseong?.get()
        if (dan != Dan.HWAGIN || nulleotta || w == null || a == null) return
        val km = a.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (km == null || !km.isDeviceSecure) { hwaginMutgi("폰에 화면 잠금이 없어 결제하지 않았습니다. 폰 설정에서 화면 잠금을 정하셔야 길눈이 결제해 드립니다. "); return }
        dan = Dan.BONIN
        val my = beon
        yd.ybPan(emptyList(), "얼굴이나 지문, 폰 암호로 본인인지 확인합니다.")
        val k = mok[gorn].second
        NnJungyo.hwagin(a, "결제하려고 본인인지 확인합니다.") { ok ->
            if (beon != my || dan != Dan.BONIN) return@hwagin
            if (!ok) { girok("bonin_an"); hwaginMutgi("본인 확인이 되지 않았습니다. 결제하지 않았습니다. "); return@hwagin }
            if (!ibeonHwamyeon(w)) { girok("hwamyeon_dareum"); biugi(); yd.ybJikjeop("결제 화면이 바뀌어 결제하지 않았습니다. 시간이 지나 자리가 풀렸을 수 있습니다. 시외버스 예매하자라고 다시 말씀해 주십시오."); return@hwagin }
            val s = yd.naJeongbo()
            w.evaluateJavascript(chaeugiJS(k, s["saengil"] ?: "", s["yeonrak"] ?: "")) { r ->
                if (beon != my || dan != Dan.BONIN) return@evaluateJavascript
                val j = puli(r); val w2 = j.optInt("won", 0)
                val l = j.optJSONArray("mot"); val mot = if (l == null) listOf("결제 화면") else (0 until l.length()).map { l.optString(it) }
                if (w2 != won) {
                    girok("geumaek_dareum")
                    if (w2 <= 0) { biugi(); yd.ybJikjeop("금액을 다시 읽지 못해 결제하지 않았습니다. 돈은 나가지 않았습니다.") }
                    else { won = w2; hwaginMutgi("금액이 바뀌어 결제하지 않았습니다. 다시 여쭙니다. ") }
                    return@evaluateJavascript
                }
                if (mot.isNotEmpty()) {
                    girok("bin", mapOf("su" to mot.size))
                    val m = "결제하지 않았습니다. 돈은 나가지 않았습니다. 넣지 못한 칸은 " + mot.joinToString(", ") + "입니다. 설정의 내 서류 보관함에서 카드와 적어 두기를 확인해 주십시오. "
                    if (mok.size > 1) sudanMutgi(m) else { biugi(); yd.ybJikjeop(m + "지금은 화면에서 직접 하실 수 있습니다.") }
                    return@evaluateJavascript
                }
                nureugi(w)
            }
        }
    }
    private fun nureugi(w: WebView) {
        if (nulleotta) return
        nulleotta = true; dan = Dan.GIDARIM; beon++
        girok("nureum", mapOf("jong" to "kadeu"))
        allida("결제를 요청했습니다. 2분쯤 걸릴 수 있습니다. 끝났다고 말씀드릴 때까지 창을 닫지 마시고 기다려 주십시오.")
        val my = beon
        w.evaluateJavascript(nureugiJS(won)) { r ->
            if (beon == my && r?.contains("nureum") != true) { nulleotta = false; beon++; girok("mot_nureum"); hwaginMutgi("결제 단추를 누르지 못했습니다. 결제되지 않았습니다. ") }
        }
        jikigi(my, 0)
    }
    /** 누른 뒤 살핌 — 끝난 글이 보이면 알리고, 3분이 지나도 모르면 두 번 결제하시지 않게 함 */
    private fun jikigi(b: Int, n: Int) {
        main.postDelayed({
            val w = web
            if (beon != b || dan != Dan.GIDARIM || w == null) return@postDelayed
            if (n >= 60) { moreum("결제 결과를 확인하지 못했습니다. "); return@postDelayed }
            w.evaluateJavascript(KKEUT) { r ->
                if (beon != b || dan != Dan.GIDARIM) return@evaluateJavascript
                val j = puli(r)
                if (j.optBoolean("k")) kkeut(j.optString("b"))
                else if (j.optBoolean("f")) moreum("누리집이 잠시 뒤 다시 하라고 하거나 다른 화면으로 넘어가 결제 결과를 확인하지 못했습니다. ")
            }
            jikigi(b, n + 1)
        }, 3000)
    }
    private fun kkeut(b: String) {
        girok("kkeut", mapOf("beonho" to b.isNotEmpty()))
        biugi()
        yd.ybKkeut("결제와 예매가 끝났습니다. " + (if (b.isEmpty()) "" else "예매 번호는 ${b.toList().joinToString(" ")}입니다. ") + "표는 터미널 창구에서 예매하신 카드를 보이고 받으십시오. ", boim)
    }
    private fun moreum(ap: String) {
        girok("moreum")
        mutgi(Dan.IMI, ap + "돈이 나갔을 수 있으니 다시 결제하지 마시고, 카드사 앱이나 문자에서 결제되었는지 먼저 확인해 주십시오. 1번 예매 창 닫기.", listOf("예매 창 닫기"))
    }

    // MARK: 누리집이 띄우는 창
    fun allimchang(w: WebView, m0: String): Boolean {
        if (dan != Dan.GIDARIM || w !== web) return false
        val m = m0.replace(Regex("\\s+"), " ").trim(); val ij = if (m.endsWith(".")) m else "$m."
        if (Regex("완료|되었습니다|성공").containsMatchIn(m) && !Regex("취소|실패|오류|거절|중단").containsMatchIn(m)) return true   // 곧 끝난 화면이 뜸
        if (Regex("통신|이중|중복|시간|확인되지").containsMatchIn(m)) { moreum("누리집 알림입니다. $ij "); return true }
        girok("silpae")
        val g = listOf("결제 다시 하기", "결제하지 않기")
        mutgi(Dan.SILPAE, "누리집이 결제를 받지 않았습니다. $ij 아직 예매되지 않았습니다. " + bogi(g), g)
        return true
    }
    /** 확인 창 — 이미 승인하신 결제를 다시 묻는 것이면 예. 금액이 다르면 아니요 */
    fun hwaginchang(w: WebView, m: String, f: JsResult): Boolean {
        if (dan != Dan.GIDARIM || w !== web || m.contains("취소") || !(m.contains("결제") || m.contains("예매") || m.contains("발권") || m.contains("진행"))) return false
        val s = Regex("[0-9][0-9,]*").findAll(m).mapNotNull { it.value.replace(",", "").toIntOrNull() }.firstOrNull { it >= 1000 }
        if (s != null && s != won) { girok("hwagin_geumaek"); f.cancel(); beon++; pulgi(); hwaginMutgi("누리집이 다른 금액을 물어 결제하지 않았습니다. "); return true }
        girok("hwagin_ye"); f.confirm(); return true
    }
    /** 누른 뒤에 온 대본의 말은 버림 — 결과는 길눈이 직접 읽음 */
    fun batgi(): Boolean = nulleotta && naChang
    /** 결제를 여쭙는 동안 시간이 지나 다른 화면으로 나간 때 — 맡으면 true */
    fun nagam(): Boolean {
        if (jikin != null && yd.web === jikin && System.currentTimeMillis() - jinamTtae < 6000 && !ibeonHwamyeon(jikin)) return true   // 같은 일을 두 번 알리지 않게
        if (dan == Dan.EOPSEUM || nulleotta || !naChang || ibeonHwamyeon(web)) return false
        girok("sigan_jinam"); biugi(); jinamTtae = System.currentTimeMillis()
        yd.ybJikjeop("시외버스 카드 화면이 닫혀 결제하지 못했습니다. 시간이 지나 자리가 풀렸을 수 있습니다. 돈은 나가지 않았습니다. 다시 하시려면 시외버스 예매하자라고 말씀해 주십시오.")
        return true
    }
    /** 예매 창이 닫힐 때 — 누른 뒤였으면 카드 내역을 먼저 보시게 */
    fun dakhim() {
        val n = nulleotta && dan == Dan.GIDARIM
        biugi(); jikin = null
        if (n) main.postDelayed({ Sori.mal("시외버스 결제를 요청하신 뒤 창이 닫혀 결과를 모릅니다. 돈이 나갔을 수 있으니 카드사 앱이나 문자에서 먼저 확인해 주십시오.") }, 1500)
    }

    // MARK: 누리집에서 읽고 쓰는 글(아이폰과 같은 글)
    private const val GIBON = """
var D=document;function S(o){var t=Array.prototype.toJSON,s;if(t)delete Array.prototype.toJSON;try{s=JSON.stringify(o)}finally{if(t)Array.prototype.toJSON=t}return s}
function L(q){return [].slice.call(D.querySelectorAll(q))}function I(i){return D.getElementById(i)}function G(e){return e?(e.textContent||'').replace(/\s+/g,' ').trim():''}
function Y(r){return L('a,button').filter(function(e){return r.test(e.getAttribute('onclick')||'')})[0]}
function W(){var t=(D.body?D.body.innerText:'').replace(/\s+/g,' '),R=/결제\s*금액\s*([\d,]+)\s*원/g,m,l=[];while((m=R.exec(t)))l.push(+m[1].replace(/,/g,''));return l.length&&l.every(function(x){return x===l[0]})?l[0]:0}
function T(){try{return sessionStorage.getItem('gnSi')||''}catch(e){return ''}}
"""
    private const val ILGI = "(function(){" + GIBON + "return S({won:W(),si:T()})})()"
    private const val INJEUNGBOM = """(function(){var e=document.getElementById('brdt');return !!(e&&e.value.replace(/\D/g,'').length>=6)})()"""
    private const val KKEUT = "(function(){" + GIBON + """
var t=(D.title+' '+(D.body?D.body.innerText:'')).replace(/\s+/g,' '),h=/readPcpySats/.test(location.pathname),x=/잠시 후 다시 시도|오류|실패|거절|취소되/.test(t),b=/예매\s*번호\s*[:：]?\s*([0-9][0-9 -]{4,30}[0-9])/.exec(t);
var k=!h&&!x&&(/(예매|결제|발권)(이|가)?\s*(정상적으로\s*|정상\s*)?(완료\s*되었습니다|완료\s*됐습니다|완료하였습니다|되었습니다)/.test(t)||(!!b&&/(예매|결제)\s*완료/.test(t)));
return S({k:k,f:!h&&!k&&D.readyState==='complete'&&(x||/main\.do/.test(location.pathname)),b:k&&b?b[1].replace(/\D/g,''):''});
""" + "})()"
    private fun hoesaJS(sa: String) = "(function(P){" + GIBON + """
var R=[['신한',/신한/],['국민',/국민|KB/i],['비씨',/비씨|BC/i],['농협',/농협|NH/i],['삼성',/삼성/],['현대',/현대/],['롯데',/롯데/],['하나',/하나|외환/],['씨티',/씨티|시티|citi/i],['우리',/우리/]],r=null,l=L('a').filter(function(e){return /setPaymentCard\s*\(\s*'DOMESTIC'/.test(e.getAttribute('onclick')||'')});
R.forEach(function(x){if(!r&&x[1].test(P.sa))r=x[1]});var a=r?l.filter(function(e){return r.test(G(e))})[0]:null,gi=false;if(!a){a=l.filter(function(e){return /기타\s*국내/.test(G(e))})[0];gi=true}
var c=I('card1');if(c&&!c.checked)c.click();if(!a)return S({hs:''});a.click();var n=I('card_No1');if(!n||!n.offsetParent)return S({hs:''});var b=I('brdt');return S({hs:G(a),gita:gi,'in':!!(b&&b.value.replace(/\D/g,'').length>=6)});
""" + "})(" + JSONObject().put("sa", sa) + ")"
    private fun injeungJS(nm: String) = "(function(P){" + GIBON + """
var a=L('a,button').filter(function(e){return G(e).replace(/\s/g,'')===P.nm+'본인인증'&&e.offsetParent})[0];if(!a)return 'eopseum';a.click();return 'dwem';
""" + "})(" + JSONObject().put("nm", nm) + ")"
    private fun nureugiJS(won: Int) = "(function(){" + GIBON + """var b=Y(/tisuMrsInfo\s*\(/);if(!/readPcpySats/.test(location.pathname)||!b||W()!==$won||window.__gnGyeolje)return 'mot';window.__gnGyeolje=1;setTimeout(function(){b.click()},50);return 'nureum'})()"""
    private fun chaeugiJS(k: GyeoljeKadeu, saengil: String, yeonrak: String): String {
        val yu = k.yuhyo.filter { it.isDigit() }; val sg = saengil.filter { it.isDigit() }
        val o = JSONObject().put("n", k.beonho.filter { it.isDigit() }).put("m", if (yu.length >= 4) yu.take(2) else "").put("y", if (yu.length >= 4) yu.takeLast(2) else "")
            .put("p", k.bimil.filter { it.isDigit() }.take(2)).put("b", if (sg.length == 8) sg.takeLast(6) else if (sg.length == 6) sg else "").put("h", yeonrak.filter { it.isDigit() })
        return "(function(P){" + GIBON + CHAE + "})(" + o + ")"
    }
    private const val CHAE = """
var mot=[];function neo(e,v,t){if(!e||!v){mot.push(t);return}try{e.focus()}catch(x){}Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(e,v);['input','keyup','change','blur'].forEach(function(k){e.dispatchEvent(new Event(k,{bubbles:true}))});if(e.value!==v)mot.push(t)}
['Tk_card_No2_checkbox','Tk_card_No3_checkbox','Tk_card_Pwd_checkbox'].forEach(function(i){var e=I(i);if(e&&e.checked)e.click()});
if(!['agreement_1','agreement_0','agreement_2'].every(function(i){return I(i)&&I(i).checked}))mot.push('약관 동의');
var n1=I('card_No1');if(!n1||!n1.offsetParent)mot.push('카드 회사');var b=I('brdt');if(!b||b.value.replace(/\D/g,'').length<6)mot.push('본인 인증');
var h=D.querySelector('[name=mrsp_Tel_No2]'),g=I('mrsp_Brdt');neo(g,P.b||(g&&g.value)||'','생년월일');neo(h,/^01\d{8,9}$/.test(P.h)?P.h:((h&&h.value)||''),'휴대폰 번호');
if(P.n.length===16)for(var j=0;j<4;j++)neo(I('card_No'+(j+1)),P.n.slice(j*4,j*4+4),'카드 번호');else mot.push('카드 번호 열여섯 자리');
neo(I('month'),P.m,'유효기간');neo(I('year'),P.y,'유효기간');neo(I('card_Pwd'),P.p,'카드 비밀번호 앞 두 자리');
return S({mot:mot.filter(function(x,i){return mot.indexOf(x)===i}),won:W()});
"""
}
