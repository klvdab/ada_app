// 2.516.25 (이사장님 2027-01-02 16시 3분 「1」 — 길눈이 누르기, 아이폰 YbGyeolje.swift 와 같음) 비행기(노랑풍선) 결제 — 이 화면에서만 움직임.
//   항공사·날짜·시각·금액·카드를 읽어 드리고 「결제해」 하신 뒤, 얼굴·지문이나 폰 암호로 확인되면 칸을 채우고 결제 단추를 한 번만 누름.
//   누르지 않는 때: 금액이 들려 드린 것과 다름, 빈 칸이 있음, 본인 확인이 안 됨, 이미 한 번 누름. 카드 번호는 폰 안 잠긴 자리에서 바로 칸으로만 가고 기록·말에 남기지 않음.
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

internal object YbGyeolje {
    private enum class Dan { EOPSEUM, SUDAN, HWAGIN, BONIN, GIDARIM, SILPAE, IMI }
    private var dan = Dan.EOPSEUM
    private var web: WebView? = null
    private var mok: List<Pair<String, GyeoljeKadeu?>> = emptyList()
    private var gorn = 0
    private var won = 0
    private var ilneunJung = false
    private var nulleotta = false          // 결제 단추를 누름 — 다시 누르지 않음
    private var beon = 0
    private val main = Handler(Looper.getMainLooper())
    private val yd get() = YemaeDoumi
    /** 지금 열려 있는 예매 창이 이 결제의 창인지 */
    private val naChang: Boolean get() = web != null && yd.web === web && yd.chapyeon?.jong == "hanggong_yb"
    val gidarimJung: Boolean get() = dan == Dan.GIDARIM && naChang

    private fun ibeonHwamyeon(w: WebView?): Boolean {
        val u = try { Uri.parse(w?.url ?: return false) } catch (e: Exception) { return false }
        return u.scheme == "https" && u.host == "domfly.ybtour.co.kr" && (u.path ?: "").contains("domairCreate")
    }
    private fun girok(e: String, o: Map<String, Any> = emptyMap()) = Girok.namgi("yemae_yb_gyeolje", o + mapOf("il" to e))
    private fun puli(r: String?): JSONObject = try { JSONObject(JSONArray("[" + r + "]").getString(0)) } catch (e: Exception) { JSONObject() }

    private fun mutgi(d: Dan, m: String, gari: List<String>) { dan = d; yd.ybPan(gari, m)
        if (!boim) { Sori.mal("비행기 결제 알림입니다. " + m.replace(Regex(" ?1번 .*$"), "") + " 이어서 하시려면 예매 계속하자라고 말씀해 주십시오."); return }   // 다른 화면에 가 계시면 알리기만
        MalHagi.nujeunDap(m, true)
    }
    private fun allida(m: String) { yd.ybPan(emptyList(), m); Sori.mal(m) }
    private fun bogi(gari: List<String>) = gari.mapIndexed { i, x -> "${i + 1}번 $x" }.joinToString(", ") + ". 번호로 말씀해 주십시오."

    /** 결제 화면이 떴을 때 — 맡으면 true */
    fun sijak(w: WebView?): Boolean {
        if (yd.chapyeon?.jong != "hanggong_yb" || w == null || !ibeonHwamyeon(w)) return false
        val a = MalHagi.hwalseong?.get() ?: return false
        if ((dan != Dan.EOPSEUM || ilneunJung) && web === w) return true   // 화면이 같은 말을 두 번 보내도 한 번만 여쭘
        biugi()
        web = w; jikin = w; ilneunJung = true
        w.evaluateJavascript(ILGI) { r ->
            if (web !== w) return@evaluateJavascript
            ilneunJung = false
            val j = puli(r)
            won = j.optInt("won", 0)
            if (won <= 0) { biugi(); yd.ybJikjeop("결제 화면의 금액을 읽지 못해 결제하지 않았습니다. 돈은 나가지 않았습니다. 화면에서 직접 확인해 주십시오."); return@evaluateJavascript }
            mok = GyeoljeSudan.kadeu(a).map { GyeoljeSudan.kadeuIreum(it) to it } + (if (j.optBoolean("naver") && "네이버페이" in GyeoljeSudan.pay(a)) listOf("네이버페이" to null) else emptyList())
            girok("sijak", mapOf("su" to mok.size))
            if (mok.isEmpty()) { val n = won; biugi(); yd.ybJikjeop("모두 ${HanggongJosa.wonMal(n)}입니다. 등록해 두신 카드가 없어 길눈이 결제하지 못합니다. 설정의 내 서류 보관함에 카드를 등록해 두시면 다음부터 길눈이 결제해 드립니다. 지금은 화면에서 직접 하셔야 합니다. 돈은 아직 나가지 않았습니다."); return@evaluateJavascript }
            if (mok.size == 1) hwaginMutgi("") else sudanMutgi("")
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
        val pyo = nal + (if (c.sigan.isEmpty()) "" else HanggongJosa.siganMal(c.sigan) + " ") + "${c.chul}에서 ${c.dochak} 가는 " + c.hoesa.ifEmpty { "비행기" } + (if (c.maesu > 1) " ${c.maesu}사람" else "")
        val k = mok[gorn]
        val g = listOf("결제하기", "결제하지 않기")
        mutgi(Dan.HWAGIN, ap + "$pyo, 모두 ${HanggongJosa.wonMal(won)}입니다. ${k.first}" + (if (k.second == null) "로" else " 카드, 일시불로") + " 결제할까요? 아직 돈은 나가지 않았습니다. " + bogi(g), g)
    }

    /** 번호나 단추 — i는 1부터 */
    private fun gol(i: Int) {
        when (dan) {
            Dan.SUDAN -> if (i in 1..mok.size) { gorn = i - 1; hwaginMutgi("") } else if (i == mok.size + 1) anham()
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
    private fun anham() { girok("anham"); biugi(); yd.geumanDugi("결제하지 않았습니다. 돈은 나가지 않았고, 예약은 시간이 지나면 저절로 풀립니다.") }
    fun biugi() { dan = Dan.EOPSEUM; ilneunJung = false; web = null; mok = emptyList(); gorn = 0; nulleotta = false; won = 0; beon++ }

    private val ANI = listOf("안해", "안할", "안합", "안하", "하지않", "하지마", "하지말", "않", "싫", "아니", "취소", "그만", "끝", "닫", "말아", "나중")
    fun aniMal(z: String) = ANI.any { z.contains(it) } || MalHagi.hwaginDap1(z) == HwaginDap.ANI
    private val YE = Regex("^(네|예|응|그래|어|좋아|그럼|이제|바로|그카드로|이카드로|그걸로|카드로)?결제(를)?(해|해요|해라|해줘|해줘요|해주세요|해주십시오|해주라|하자|합시다|할게|할게요|할래|할래요|하기|하십시오|하세요|부탁해|부탁해요|부탁합니다|진행해|진행해줘|진행하자)\$")
    private val BEON = Regex("^([0-9]{1,2}번?|[일이삼사오]번)(이요|이야|요|으로|으로요|으로할게|으로할게요|으로해|으로해줘|으로해주세요|으로결제해|으로결제해줘|할게|할게요|선택)?\$")
    /** 「결제해도 돼?」「결제해야 하나」 같은 물음은 승낙으로 받지 않게 말 전체가 맞을 때만 */
    fun yeMal(z: String) = MalHagi.hwaginDap1(z) == HwaginDap.YE || YE.matches(z)
    fun beonho(z: String): Int? {
        if (!BEON.matches(z)) return null
        val n = z.takeWhile { it.isDigit() }
        return if (n.isNotEmpty()) n.toIntOrNull() else "일이삼사오".indexOf(z[0]) + 1
    }
    /** 결제를 여쭙는 동안의 말 — 모르는 말은 결코 「네」로 받지 않음 */
    fun mal(z0: String, dap: (String, Boolean) -> Unit): Boolean {
        if (!hanjung) return false
        val z = z0.filter { it !in " .,!?~" }
        if (z.isEmpty() || z.contains("119") || z.contains("112") || z.contains("도와줘") || z.contains("살려")) return false
        fun bat(e: String) { girok("mal", mapOf("gol" to e)); dap("", false) }
        val gyeolMal = z.contains("결제") || z.contains("예매")
        // 예매 화면을 나가 계시면 번호나 「네」를 결제로 받지 않음 — 「예매 계속하자」나 결제 말씀에만 화면으로 돌아가 다시 여쭘
        if (!boim) {
            if (z.length > 14 || !(listOf("예매계속", "예매이어", "하던예매", "예매화면", "예매로돌아", "이어서예매", "결제계속", "결제화면", "하던결제").any { z.contains(it) } || (gyeolMal && !ttanMal(z)))) return false
            bat("dola"); MalHagi.hwalseong?.get()?.cheotHwamyeonEuro(YemaeHwamyeon())
            if (dan == Dan.EOPSEUM || dan == Dan.BONIN || dan == Dan.GIDARIM) Sori.mal(yd.allim) else MalHagi.nujeunDap(yd.allim, true)
            return true
        }
        if (dan == Dan.EOPSEUM) return false
        if (!gyeolMal && ttanMal(z)) { girok("mal", mapOf("gol" to "ttan")); return false }   // 날씨, 길 안내처럼 결제와 상관없는 말씀은 그 기능으로
        if (dan == Dan.BONIN || dan == Dan.GIDARIM) {
            bat("gidarim"); allida(if (dan == Dan.BONIN) "본인 확인을 기다리고 있습니다. 얼굴이나 지문, 폰 암호로 확인해 주십시오." else "결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return true
        }
        if (z == "다시" || (z.length <= 14 && listOf("다시말", "다시읽", "다시들", "뭐라고", "얼마", "못들었").any { z.contains(it) })) { bat("dasi"); MalHagi.nujeunDap(yd.allim, true); return true }
        val n = beonho(z)
        if (n != null && n in 1..yd.gari.size) { bat("$n"); gol(n); return true }
        if (z.length <= 8 && listOf("잠깐", "잠시", "기다려", "기다리").any { z.contains(it) }) { bat("mulleo"); Sori.mal("결제하지 않고 기다립니다. 준비되시면 길눈을 부르시고 번호로 말씀해 주십시오."); return true }
        if (aniMal(z)) { bat("ani"); if (dan == Dan.IMI) gol(1) else anham(); return true }
        if (dan == Dan.SUDAN) {
            val i = mok.indexOfFirst { k -> val m = (k.second?.ireum ?: k.first).replace(" ", "").replace("카드", ""); m.length >= 2 && z.contains(m) }
            if (i >= 0) { bat("ireum"); gol(i + 1); return true }
        }
        if (dan == Dan.HWAGIN && mok.size > 1 && (z.contains("다른카드") || z.contains("다른걸로"))) { bat("dareun"); sudanMutgi(""); return true }
        if (dan == Dan.HWAGIN && yeMal(z)) { bat("ye"); gol(1); return true }
        if (dan == Dan.SILPAE && z.contains("다시결제")) { bat("dasi_gyeolje"); gol(1); return true }
        bat("mot"); MalHagi.nujeunDap("알아듣지 못했습니다. 결제하지 않고 기다립니다. " + bogi(yd.gari), true); return true
    }
    private val TTAN = listOf("날씨", "기온", "몇시", "전화", "음악", "라디오", "방송", "노래", "소리", "크게", "작게", "빠르", "천천", "찾아", "가자", "가는길", "길안내", "안내", "어디야", "여기어디", "일정", "뉴스", "꺼줘", "켜줘", "읽어", "알람", "깨워", "알려", "시외버스", "고속버스", "버스", "지하철", "택시", "비행기", "여객선", "기차", "도움말", "멈추", "멈춰", "배터리", "점지도", "번역", "통역")
    private fun ttanMal(z: String) = z.length > 14 || TTAN.any { z.contains(it) }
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
            if (!ibeonHwamyeon(w)) { girok("hwamyeon_dareum"); biugi(); yd.ybJikjeop("결제 화면이 바뀌어 결제하지 않았습니다. 시간이 지나 예약이 풀렸을 수 있습니다. 비행기 예매하자라고 다시 말씀해 주십시오."); return@hwagin }
            val s = yd.naJeongbo()
            w.evaluateJavascript(chaeugiJS(k, s["ireum"] ?: "", s["saengil"] ?: "", s["imeil"] ?: "")) { r ->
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
        girok("nureum", mapOf("jong" to if (mok[gorn].second == null) "pay" else "kadeu"))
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
                else if (j.optBoolean("f")) moreum("노랑풍선이 찾기 화면으로 돌아가 결제 결과를 확인하지 못했습니다. ")
            }
            jikigi(b, n + 1)
        }, 3000)
    }
    private fun kkeut(b: String) {
        girok("kkeut", mapOf("beonho" to b.isNotEmpty()))
        biugi()
        yd.ybKkeut("결제와 예매가 끝났습니다. " + (if (b.isEmpty()) "" else "예약 번호는 ${b.toList().joinToString(" ")}입니다. ") + "공항에서는 신분증과 복지카드를 보여 주십시오. ", boim)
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
        if (dan != Dan.GIDARIM || w !== web || m.contains("취소") || !(m.contains("결제") || m.contains("예약") || m.contains("진행"))) return false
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
        yd.ybJikjeop("결제할 수 있는 시간이 지나 예약이 풀렸습니다. 돈은 나가지 않았습니다. 다시 하시려면 비행기 예매하자라고 말씀해 주십시오.")
        return true
    }
    /** 예매 창이 닫힐 때 — 누른 뒤였으면 카드 내역을 먼저 보시게 */
    fun dakhim() {
        val n = nulleotta && dan == Dan.GIDARIM
        biugi(); jikin = null
        if (n) main.postDelayed({ Sori.mal("비행기 결제를 요청하신 뒤 창이 닫혀 결과를 모릅니다. 돈이 나갔을 수 있으니 카드사 앱이나 문자에서 먼저 확인해 주십시오.") }, 1500)
    }

    // MARK: 누리집에서 읽고 쓰는 글(아이폰과 같은 글)
    private const val WON = """function W(){var t=(document.body?document.body.innerText:'').replace(/\s+/g,' '),R=/총\s*결제\s*금액\s*(?:\([^)]*\))?\s*([\d,]+)\s*원/g,m,l=[];while((m=R.exec(t)))l.push(+m[1].replace(/,/g,''));return l.length&&l.every(function(x){return x===l[0]})?l[0]:0}"""
    private const val ILGI = """(function(){$WON var n=[].some.call(document.querySelectorAll('label,button,a,li,span'),function(e){return (e.textContent||'').replace(/\s/g,'')==='네이버페이'&&e.offsetParent});return JSON.stringify({won:W(),naver:n})})()"""
    private const val KKEUT = """(function(){var t=(document.title+' '+(document.body?document.body.innerText:'')).replace(/\s+/g,' ');var k=/(예약|예매|결제|발권)(이|가)?\s*(정상적으로\s*|정상\s*)?(완료\s*되었습니다|완료\s*됐습니다|완료하였습니다|되었습니다)/.test(t)&&!document.getElementById('paymentBtn');var b=/(예약|예매)\s*번호\s*[:：]?\s*([A-Z0-9][A-Z0-9-]{4,14})/.exec(t);if(!k&&b&&!/domairCreate/.test(location.pathname)&&/(결제|발권)\s*완료/.test(t))k=true;return JSON.stringify({k:k,f:/findAirSearch/i.test(location.pathname),b:b?b[2].replace(/-/g,''):''})})()"""
    private fun nureugiJS(won: Int) = """(function(){$WON var b=document.getElementById('paymentBtn');if(!/domairCreate/.test(location.pathname)||!b||W()!==$won||window.__gnGyeolje)return 'mot';window.__gnGyeolje=1;setTimeout(function(){b.click()},50);return 'nureum'})()"""
    private fun chaeugiJS(k: GyeoljeKadeu?, ireum: String, saengil: String, imeil: String): String {
        val yu = (k?.yuhyo ?: "").filter { it.isDigit() }; val sg = saengil.filter { it.isDigit() }
        val o = JSONObject().put("naver", k == null).put("sa", k?.ireum ?: "").put("n", (k?.beonho ?: "").filter { it.isDigit() })
            .put("m", if (yu.length >= 4) yu.take(2) else "").put("y", if (yu.length >= 4) yu.takeLast(2) else "")
            .put("p", (k?.bimil ?: "").filter { it.isDigit() }.take(2)).put("i", ireum.replace(" ", ""))
            .put("b", if (sg.length == 8) sg.takeLast(6) else if (sg.length == 6) sg else "").put("e", imeil.trim())
        return "(function(P){" + WON + BON + "})(" + o + ")"
    }
    private const val BON = """
    var D=document,mot=[];function I(i){return D.getElementById(i)}function bi(e,k){e.dispatchEvent(new Event(k,{bubbles:true}))}
    function neo(i,v,t){var e=I(i);if(!e||!v){mot.push(t);return}try{e.focus()}catch(x){}Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(e,v);['input','keyup','change','blur'].forEach(function(k){bi(e,k)});if(e.value!==v)mot.push(t)}
    function gol(i,f,t){var e=I(i);if(!e){mot.push(t);return}for(var j=0;j<e.options.length;j++)if(f(e.options[j])){e.selectedIndex=j;bi(e,'input');bi(e,'change');return}mot.push(t)}
    if(P.naver){var l=[].filter.call(D.querySelectorAll('label,button,a,li,span'),function(e){return (e.textContent||'').replace(/\s/g,'')==='네이버페이'&&e.offsetParent});if(!l.length)mot.push('네이버페이');else l[l.length-1].click();return JSON.stringify({mot:mot,won:W()})}
    var c=[].filter.call(D.querySelectorAll('label,button,a,li'),function(e){return (e.textContent||'').replace(/\s/g,'')==='신용카드'&&e.offsetParent});if(c.length)c[0].click();
    var g=I('personalCard');if(g&&!g.checked)g.click();
    var S=[['신한',/신한/],['국민',/국민|KB/i],['비씨',/비씨|BC|페이북/i],['농협',/농협|NH/i],['삼성',/삼성/],['현대',/현대/],['롯데',/롯데/],['하나',/하나|외환/],['씨티',/씨티|시티|citi/i],['토스',/토스/],['카카오',/카카오/],['우리',/우리/],['수협',/수협/],['광주',/광주/],['전북',/전북/],['제주',/제주/],['케이뱅크',/케이뱅크|K뱅크/i],['기업',/기업|IBK/i]],sa=null;S.forEach(function(x){if(!sa&&x[1].test(P.sa))sa=x[1]});
    gol('cardCode',function(o){return sa&&o.index>0&&sa.test(o.textContent)},P.sa?'카드 종류 '+P.sa:'카드 종류');
    if(I('installment'))gol('installment',function(o){return /일시불/.test(o.textContent)},'일시불');
    if(P.n.length===16)for(var j=0;j<4;j++)neo('cardNo'+(j+1),P.n.slice(j*4,j*4+4),'카드 번호');else mot.push('카드 번호 열여섯 자리');
    if(I('cardOwnerName'))neo('cardOwnerName',P.i,'카드 주인 이름');
    gol('expYYYY',function(o){return P.y&&(o.value==='20'+P.y||o.value===P.y)},'유효기간');gol('expMM',function(o){return P.m&&(o.value===P.m||o.value===String(+P.m))},'유효기간');
    if(I('krID'))neo('krID',P.b,'생년월일');if(I('cardPassword'))neo('cardPassword',P.p,'카드 비밀번호 앞 두 자리');if(I('tasfCardOwnerEmail'))neo('tasfCardOwnerEmail',P.e,'이메일');
    return JSON.stringify({mot:mot.filter(function(x,i){return mot.indexOf(x)===i}),won:W()});
    """
}
