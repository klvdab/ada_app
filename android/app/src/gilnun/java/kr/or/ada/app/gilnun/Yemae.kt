// 2.504.0 (261210-A109, 이사장님 2026-12-11 「시각장애인들이 어렵지 않게 예매하고 이용할 수 있게」·「1」, 아이폰 YemaeDoumi.swift와 같음) 예매 도우미 — 고속버스
//   이용자 폰 안 길눈 화면에 고속버스통합예매 누리집을 띄우고, 나스 yemae_kobus.js 대본으로 노선·날짜·차편·매수를 길눈이 대신 채움.
//   빈 자리를 말로 알려 드리고 고르시면 그 자리를 잡아 다음 화면으로. 로그인·비회원 예매·카드 결제·본인인증은 이용자가 직접.
//   아이디·비밀번호·카드 번호는 길눈이 읽지도 저장하지도 않음. 대본은 나스에 있어 누리집이 바뀌면 나스만 고치면 됨.
package kr.or.ada.app.gilnun

import android.annotation.SuppressLint
import android.os.Handler
import android.os.Looper
import android.view.ViewGroup
import android.webkit.CookieManager
import android.webkit.JavascriptInterface
import android.webkit.JsResult
import android.webkit.WebChromeClient
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.LinearLayout
import org.json.JSONObject

// jong: gosok 고속버스(kobus), siwoe 시외버스(txbus), bae 여객선(가보고싶은섬, 12-11 9시 「항공기와 여객선은 언제할래」)
// 2.504.0 (261213-A117, 이사장님 12-13 18시 52분·57분 「1」, 아이폰과 같음) hanggong_yb 노랑풍선 국내선 — 판매 사이트 한 곳에서 찾고 비회원으로 예매. hoesa·pm(편명)·unim(좌석 종류)·won으로 그 줄을 찾음
data class YemaeChapyeon(val chulK: String, val chul: String, val dochakK: String, val dochak: String, val nal: String, val sigan: String, val maesu: Int = 1, val jong: String = "gosok",
                         val hoesa: String = "", val pm: String = "", val unim: String = "", val won: Int = 0) {
    // hanggong 비행기(대한항공 누리집 — 아시아나 국내선도 이관, 12-11 9시), hanggong_7c 제주항공(12-11 10시 31분)
    val daebon get() = when (jong) { "bae" -> "yemae_bae.js"; "siwoe" -> "yemae_txbus.js"; "hanggong" -> "yemae_ke.js"; "hanggong_7c" -> "yemae_7c.js"; "hanggong_lj" -> "yemae_lj.js"; "hanggong_tw" -> "yemae_tw.js"; "hanggong_bx" -> "yemae_bx.js"; "hanggong_rs" -> "yemae_rs.js"; "hanggong_ze" -> "yemae_ze.js"; "hanggong_we" -> "yemae_we.js"; "hanggong_yb" -> "yemae_yb.js"; "yeyak", "yeohaeng" -> "yemae_naver.js"; else -> "yemae_kobus.js" }
    val juso get() = if (jong == "hanggong_yb") ybJuso(chul, dochak, nal, maesu) else if (jong == "yeyak") yeyakJuso(chul, dochak) else if (jong == "yeohaeng") "https://m.search.naver.com/search.naver?query=" + java.net.URLEncoder.encode((if (chul.isEmpty()) "" else "$chul ") + "당일 버스여행 예약", "UTF-8") else when (jong) { "bae" -> "https://island.theksa.co.kr/page/booking"; "siwoe" -> "https://txbus.t-money.co.kr/main.do"; "hanggong" -> "https://www.koreanair.com/booking/search"; "hanggong_7c" -> "https://www.jejuair.net/ko/ibe/booking/Availability.do"; "hanggong_lj" -> "https://www.jinair.com/booking/index"; "hanggong_tw" -> "https://www.trinityairways.com/app/main"; "hanggong_bx" -> "https://www.airbusan.com/content/individual/"; "hanggong_rs" -> "https://flyairseoul.com/CW/ko/main.do"; "hanggong_ze" -> "https://main.eastarjet.com/"; "hanggong_we" -> "https://www.parataair.com/ko"; else -> "https://www.kobus.co.kr/mrs/rotinf.do" }
    val ireum get() = if (jong.startsWith("hanggong")) "비행기" else when (jong) { "bae" -> "여객선"; "siwoe" -> "시외버스"; "yeyak" -> "예약"; "yeohaeng" -> "여행"; else -> "고속버스" }
    companion object {
        /** 2.516.14 할일장 54 (아이폰과 같음) 둘러보기에서 고르신 곳 — 이름과 동네로 네이버 검색 화면을 열어 그곳의 네이버 예약을 찾음 */
        /** 2.516.14 할일장 55 영화관 회사와 예매 화면 */
        fun yeonghwagwan(ireum: String): Pair<String, String>? {
            val n = ireum.uppercase().replace(" ", "")
            return when { n.contains("CGV") -> "CGV" to "https://m.cgv.co.kr/"; n.contains("롯데시네마") -> "롯데시네마" to "https://www.lottecinema.co.kr/NLCMW/Ticketing"; n.contains("메가박스") -> "메가박스" to "https://m.megabox.co.kr/"; else -> null }
        }
        fun yeyakJuso(ireum: String, juso: String): String {
            yeonghwagwan(ireum)?.let { return it.second }   // 2.516.14 할일장 55 영화관은 그 회사 예매 화면을 말로 누르기로
            val t = juso.split(" ").filter { it.isNotEmpty() }
            val dongne = if (t.size >= 3) t.subList(1, 3).joinToString(" ") else juso
            return "https://m.search.naver.com/search.naver?query=" + java.net.URLEncoder.encode("$ireum $dongne".trim(), "UTF-8")
        }
        /** 2.504.0 (261213-A117) 공항 이름 → 노랑풍선 공항 부호·이름 */
        val gonghang = mapOf("김포" to ("GMP" to "김포"), "서울" to ("GMP" to "김포"), "인천" to ("ICN" to "인천"), "제주" to ("CJU" to "제주"), "김해" to ("PUS" to "부산"), "부산" to ("PUS" to "부산"),
            "청주" to ("CJJ" to "청주"), "대구" to ("TAE" to "대구"), "광주" to ("KWJ" to "광주"), "여수" to ("RSU" to "여수"), "울산" to ("USN" to "울산"), "포항" to ("KPO" to "포항"), "포항경주" to ("KPO" to "포항"),
            "사천" to ("HIN" to "사천"), "진주" to ("HIN" to "사천"), "양양" to ("YNY" to "양양"), "무안" to ("MWX" to "무안"), "원주" to ("WJU" to "원주"), "군산" to ("KUV" to "군산"))
        fun gonghangBuho(n: String): Pair<String, String>? {
            val k = n.replace(" ", "").replace("국제공항", "").replace("공항", "")
            return gonghang[k] ?: gonghang.entries.firstOrNull { k.startsWith(it.key) }?.value
        }
        fun ybJuso(chul: String, dochak: String, nal: String, maesu: Int = 1): String {
            val c = gonghangBuho(chul) ?: return "https://domfly.ybtour.co.kr/"
            val d = gonghangBuho(dochak) ?: return "https://domfly.ybtour.co.kr/"
            val e = { v: String -> java.net.URLEncoder.encode(v, "UTF-8") }
            return "https://domfly.ybtour.co.kr/subIndexNew.lts?depdate0=$nal&dep0=${c.first}&arr0=${d.first}&depDesc0=${e(c.second)}&arrDesc0=${e(d.second)}&trip=OW&adt=${maesu.coerceIn(1, 2)}&chd=0&inf=0"
        }
    }
}

object YemaeDoumi {
    /** 가장 최근에 말로 찾은 고속버스 결과(「17시 차 예매해 줘」에 씀) — chul_k, chul, dochak_k, dochak, nal, 빈자리 있는 시각들 */
    var majimakChatgi: Array<Any>? = null
        set(v) { field = v; majimakTtae = System.currentTimeMillis() }
    /** 2.504.0(261213) 마지막으로 차편을 찾은 때(20분 안이면 시각만 말씀하셔도 예매로) */
    var majimakTtae = 0L

    var chapyeon: YemaeChapyeon? = null
    var allim = ""
    var binjari: List<Int> = emptyList()
    var jariDangye = false
    var jikjeop = false
    var dongui = false          // 여객선 여정 안내·비행기 비회원 동의 — 이용자가 듣고 「동의하고 다음」
    /** 2.504.0 (이사장님 2026-12-12 「1」, 아이폰과 같음) 탑승객 칸 화면에서 「내 정보로 채울까요?」를 여쭌 때 */
    var seungaekMureum = false
    var gari: List<String> = emptyList()   // 누리집 갈림길(비행기 회원으로 진행·비회원으로 진행)
    /** 말로 찾은 비행기 시각마다 항공사(「6시 30분 비행기 예매해 줘」 때 대한항공 편인지 봄) */
    var hanggongHoesa: Map<String, List<String>> = emptyMap()
    var jadong = true
    var hwagin: String? = null
    /** 2.504.0 (이사장님 2026-12-11 13시 39분 「1」) 운임·자리를 고른 뒤 닫으면 일정에 넣을지 여쭘 */
    var iljeongMureum = false
    private var doDal = false
    /** 2.504.0 (이사장님 2026-12-11 14시 4분 「1」 보완 1 로그인 유지) 로그인 화면 첫 안내 때 한 번만 덧붙임 */
    private var loginTip = false
    const val LOGIN_TIP = "회원 로그인은 한 번 하시면 이 폰의 길눈 안에 기억되어 다음 예매 때 다시 하지 않으셔도 됩니다. 폰의 비밀번호 자동 채우기에 저장해 두시면 아이디와 비밀번호를 치지 않고 넣으실 수 있습니다. 길눈은 아이디와 비밀번호를 보지도 저장하지도 않습니다."
    var hwaginKkeut: JsResult? = null
    var daebon = ""
    /** 2.504.0 (이사장님 12-12 「1」) 누리집 공통 탑승객 칸 채우기(yemae_chaeum.js) — 대본 앞에 붙여 넣음 */
    private var chaeumDaebon = ""
    var web: WebView? = null
    /** 2.504.0 (261217-A122, 이사장님 12-17 14시 19분 「예매를 해주는거지」, 아이폰과 같음) 누리집이 결제용으로 띄우는 새 창 — 대본도 길눈 다리도 넣지 않음 */
    val gyeoljeJul = ArrayList<WebView>()
    fun gyeoljeBiugi() { gyeoljeJul.forEach { (it.parent as? ViewGroup)?.removeView(it); it.destroy() }; gyeoljeJul.clear() }
    fun gyeoljeDakgi(w: WebView?) {
        val i = if (w == null) gyeoljeJul.size - 1 else gyeoljeJul.indexOf(w)
        if (i < 0) return
        while (gyeoljeJul.size > i) { val p = gyeoljeJul.removeAt(gyeoljeJul.size - 1); (p.parent as? ViewGroup)?.removeView(p); main.post { p.destroy() } }
        if (chapyeon?.jong == "siwoe" && TxGyeolje.changDathim()) { MalHagi.hwalseong?.get()?.dasiGeurigi(); return }   // 2.516.25
        allim = "새 창이 닫혔습니다."; Sori.mal(allim); MalHagi.hwalseong?.get()?.dasiGeurigi()
    }

    /** 토스·네이버·카드사 앱 열기 — 누리집 주소(http)가 아닌 앱 주소는 폰에 넘김. 앱이 없으면 앱 장터로 */
    fun aepYeolgi(v: WebView, u: String): Boolean {
        val sc = u.substringBefore(":").lowercase()
        if (sc in setOf("http", "https", "about", "blob", "data", "javascript", "file", "content")) return sc == "file" || sc == "content"
        var kkureomi: String? = null
        try {
            val i = if (sc == "intent") android.content.Intent.parseUri(u, android.content.Intent.URI_INTENT_SCHEME) else android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(u))
            kkureomi = i.`package`
            i.addCategory(android.content.Intent.CATEGORY_BROWSABLE); i.component = null; i.selector = null
            i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
            v.context.startActivity(i)
        } catch (e: Exception) {
            val k = kkureomi
            val yeolrim = k != null && try {
                v.context.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse("market://details?id=$k")).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)); true
            } catch (e2: Exception) { false }
            Sori.mal(if (yeolrim) "결제에 쓸 앱이 이 폰에 없어 앱 장터를 엽니다." else "결제에 쓸 앱이 이 폰에 없습니다. 앱을 먼저 설치하시거나 다른 결제 방법을 고르십시오.")
        }
        return true
    }

    @SuppressLint("SetJavaScriptEnabled")
    fun saeChang(v: WebView, msg: android.os.Message): Boolean {
        if (chapyeon == null) return false
        val p = WebView(v.context)
        p.settings.javaScriptEnabled = true
        p.settings.domStorageEnabled = true
        p.settings.userAgentString = v.settings.userAgentString
        p.settings.useWideViewPort = true; p.settings.loadWithOverviewMode = true
        p.settings.setSupportMultipleWindows(true); p.settings.javaScriptCanOpenWindowsAutomatically = true
        CookieManager.getInstance().setAcceptThirdPartyCookies(p, true)
        p.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(w: WebView, q: android.webkit.WebResourceRequest): Boolean = aepYeolgi(w, q.url.toString())
            override fun onPageFinished(w: WebView, url: String) { GyeoljeIeum.changBoim(w) }   // 2.516.14 할일장 52 결제 창이 뜨면 고르신 카드를 채움(정해 둔 결제 누리집만)
        }
        p.webChromeClient = object : WebChromeClient() {
            override fun onCreateWindow(w: WebView, dialog: Boolean, gesture: Boolean, m: android.os.Message): Boolean = saeChang(w, m)
            override fun onCloseWindow(w: WebView) { gyeoljeDakgi(w) }
        }
        (msg.obj as WebView.WebViewTransport).webView = p
        msg.sendToTarget()
        gyeoljeJul.add(p)
        gidarimKkeut(); isyongjaCharye = true
        Girok.namgi("yemae_gyeolje_chang", mapOf("jong" to (chapyeon?.jong ?: "")))
        if (chapyeon?.jong == "siwoe" && TxGyeolje.changYeolrim()) { main.post { MalHagi.hwalseong?.get()?.dasiGeurigi() }; return true }   // 2.516.25 본인 인증 창
        allim = "새 창이 열렸습니다. 그만두시려면 새 창 닫기를 누르십시오."
        Sori.mal(allim)
        main.post { MalHagi.hwalseong?.get()?.dasiGeurigi() }
        return true
    }
    private val main = Handler(Looper.getMainLooper())

    /** 2.516.14 할일장 52 (이사장님 12-28 16시 33분, 아이폰과 같음) 결제 화면 — 등록해 둔 카드·페이 가운데 말이나 단추로 고르기. 하나뿐이면 묻지 않음 */
    fun gyeoljeSudanMutgi() {
        val a = MalHagi.hwalseong?.get() ?: return
        val kd = GyeoljeSudan.kadeu(a); val py = GyeoljeSudan.pay(a)
        val gari = (kd.map { GyeoljeSudan.kadeuIreum(it) } + py).toMutableList()
        if (gari.isEmpty()) return
        val hana = gari.size == 1
        gari.add("직접 하기")
        val gol: (Int) -> Unit = { i ->
            if (i >= kd.size + py.size) Sori.mal("결제를 직접 해 주십시오.")
            else {
                val k = if (i < kd.size) kd[i] else null
                val w = gyeoljeJul.lastOrNull() ?: web
                GyeoljeIeum.goreum(a, if (k == null) py[i - kd.size] else "카드", k, w) { m -> allim = m; Sori.mal(m); main.post { MalHagi.hwalseong?.get()?.dasiGeurigi() } }
            }
        }
        if (hana) { gol(0); return }
        val mal = "등록하신 결제 수단은 " + gari.dropLast(1).mapIndexed { i, x -> "${i + 1}번 $x" }.joinToString(", ") + "입니다. 무엇으로 하시겠습니까? 직접 하시려면 ${gari.size}번입니다."
        panYeolgi(GoreugiPan("결제 수단", mal, gari, false, gol, null), mal)
    }
    /** 2.504.0 (261213-A111, 이사장님 15시 53분·56분 「1」, 아이폰과 같음) 항공사 창을 연 뒤 길눈이 채우는 동안 — 「만지지 마시고 기다려 주세요」, 가운데 음 1초마다, 손이 닿아도 받지 않음 */
    var gidarim = false
    private var gidarimBun = 0
    /** 이용자 차례가 된 단계 — 여기서 기다림을 끝냄 */
    private val isyongjaDangye = setOf("goreugi", "dongui", "jikjeop", "jari", "jari_an", "seungaek_yocheong", "gyeolje", "eopseum", "allim")   // 2.504.0 (261213-A120) allim: 누리집 안내 창

    /** 이용자 차례인 화면(로그인 등) — 이 화면에서는 대본이 「진행」을 보내도 다시 막지 않음(새 화면이 열려야 풂) */
    var isyongjaCharye = false

    /** 2.504.0 (261213-A113, 이사장님 16시 「매 순간 기다려야 하는 때에는 같은 방법으로」, 아이폰과 같음) 처음 창을 열 때뿐 아니라 길눈이 다시 일을 할 때마다 같은 말·음·손 막기 */
    fun gidarimSijak(mal: String = "화면을 만지지 마시고 기다려 주세요.") {
        if (chapyeon == null || gidarim) return   // 2.504.0 (261213-A118, 이사장님 20시 48분) 버스·배도 비행기처럼 기다림 말·음·손 막기
        isyongjaCharye = false
        gidarim = true; gidarimBun++
        val my = gidarimBun
        Sori.mal(mal)
        fun dolgi() { main.postDelayed({ if (gidarim && my == gidarimBun) { Eum.josaDan(4); dolgi() } }, 1000) }
        main.postDelayed({ if (gidarim && my == gidarimBun) { Eum.josaDan(4); dolgi() } }, if (mal.length > 20) 4000L else 2500L)
        main.postDelayed({
            if (gidarim && my == gidarimBun) {
                Girok.namgi("yemae_gidarim_sigan", mapOf("jong" to (chapyeon?.jong ?: "")))
                gidarimKkeut()
                Sori.mal("길눈이 더 진행하지 못했습니다. 이제 화면을 직접 쓰셔도 됩니다.")
            }
        }, 120000)
    }

    // 2.516.25 비행기 결제(YbGyeolje)가 쓰는 화면
    fun ybPan(g: List<String>, m: String) { gidarimKkeut(); isyongjaCharye = true; jemok = if (g.isEmpty()) "" else "결제"; dwiIt = false; dongui = false; gari = g; allim = m; nurijipBoim = false; MalHagi.hwalseong?.get()?.dasiGeurigi() }
    fun ybJikjeop(m: String) { gidarimKkeut(); isyongjaCharye = true; gari = emptyList(); jemok = ""; allim = m; nurijipBoim = true; Sori.mal(m); MalHagi.hwalseong?.get()?.dasiGeurigi() }
    fun ybKkeut(m: String, boim: Boolean) { gidarimKkeut(); isyongjaCharye = true; gari = emptyList(); doDal = true; iljeongMureum = true; allim = m + "일정에 넣으시려면 일정에 넣기를, 아니면 넣지 않고 닫기를 누르십시오."; Sori.mal(if (boim) allim else "비행기 결제 알림입니다. ${m}일정에 넣으시려면 예매 계속하자라고 말씀해 주십시오."); MalHagi.hwalseong?.get()?.dasiGeurigi() }

    fun gidarimKkeut() { if (gidarim) { gidarim = false; gidarimBun++ } }

    // MARK: 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 하나씩 고르는 화면(아이폰과 같음)
    /** 물음 하나와 고를 것만 한 줄에 하나씩. mokrok = 비행기 목록(번호·항공사·시각 말은 찾은 결과 고르기가 받음) */
    class GoreugiPan(val jemok: String, val mureum: String, val gari: List<String>, val mokrok: Boolean, val goreum: (Int) -> Unit, val dwiro: (() -> Unit)?)
    var pan: GoreugiPan? = null
    var jemok = ""
    var dwiIt = false
    /** 판매처 화면을 보일지 — 직접 하셔야 할 때와 결제 때만 */
    var nurijipBoim = true
    val gandan: Boolean get() = pan != null || (chapyeon?.jong == "hanggong_yb" && !nurijipBoim && hwagin == null && gyeoljeJul.isEmpty() && !iljeongMureum && !seungaekMureum)

    fun panYeolgi(p: GoreugiPan, mal: String? = null) {
        val saero = pan == null
        pan = p
        Girok.namgi("yemae_pan", mapOf("jemok" to p.jemok, "su" to p.gari.size))
        val t = MalHagi.hwalseong?.get()
        if (saero) t?.cheotHwamyeonEuro(YemaeHwamyeon()) else t?.dasiGeurigi()
        if (mal != null) MalHagi.nujeunDap(mal, true)
    }
    fun panGol(i: Int) {
        val p = pan ?: return
        if (i < 0 || i >= p.gari.size) return
        pan = null
        Girok.namgi("yemae_pan_gol", mapOf("jemok" to p.jemok, "n" to i + 1))
        p.goreum(i)
    }
    fun dasiDeutgi() { val p = pan; if (p != null) MalHagi.nujeunDap(panMal(p), true) else if (allim.isNotEmpty()) MalHagi.nujeunDap(allim, true) }
    fun panMal(p: GoreugiPan): String = p.mureum + " " + p.gari.take(5).mapIndexed { i, g -> "${i + 1}번 $g" }.joinToString(". ") + "." + (if (p.gari.size > 5) " 모두 ${p.gari.size}개입니다. 나머지는 화면에서 들으실 수 있습니다." else "")
    fun dwiroGagi() {
        val p = pan
        if (p != null) { val f = p.dwiro ?: return; pan = null; f(); return }
        if (!dwiIt) return
        gari = emptyList(); dwiIt = false
        Girok.namgi("yemae_dwiro", mapOf("jemok" to jemok))
        gidarimSijak("앞으로 돌아갑니다.")
        web?.evaluateJavascript("window.gilnunDwiro && window.gilnunDwiro()", null)
        MalHagi.hwalseong?.get()?.dasiGeurigi()
    }
    fun geumanDugi(mal: String? = null) {
        if (YbGyeolje.gidarimJung || TxGyeolje.gidarimJung) { Sori.mal("결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return }   // 2.516.25
        Girok.namgi("yemae_geuman", mapOf("jemok" to (pan?.jemok ?: jemok)))
        val yeyak = chapyeon?.jong == "yeyak" || chapyeon?.jong == "yeohaeng"
        pan = null; doDal = false
        if (chapyeon != null) saeroDakgi() else MalHagi.hwalseong?.get()?.cheotHwamyeonEuro(null)
        Sori.mal(mal ?: if (yeyak) "예약을 그만두었습니다." else "예매를 그만두었습니다.")
    }

    /** 고르신 비행기 — 좌석 종류가 둘 넘으면 좌석 종류를 고르신 뒤에 예매를 엶 */
    fun pyeonYeolgi(x: JosaPyeon) {
        val hj = HanggongJosa
        val l = hj.seokJong(x)
        fun yeolgi(y: JosaPyeon) { sijak(YemaeChapyeon("", hj.chul, "", hj.dochak, hj.nal, y.sigan, 1, y.jong, y.hoesa, y.pm, y.unim, y.won)) }
        if (l.size < 2) { pan = null; yeolgi(x); return }
        val p = GoreugiPan("좌석 종류", "${x.hoesa} ${hj.siganMal(x.sigan)} 비행기를 골랐습니다. 좌석 종류를 골라 주십시오.",
            l.map { (if (it.unim.isEmpty()) "일반" else it.unim) + ", " + hj.wonMal(it.won) + (if (it.seok != null) ", ${it.seok}석 남음" else "") },
            false, { n -> yeolgi(l[n]) }, { hj.pyeonPan(); dasiDeutgi() })
        panYeolgi(p, panMal(p))
    }

    /** 2.516.14 할일장 51 (이사장님 12-28 16시 16분, 아이폰과 같음) 비행기는 처음에 한 번 혼자 가시는지 여쭘 */
    private var dongbanMureun = false
    fun sijak(c: YemaeChapyeon) {
        if (!GineungPan.doena("yemae")) return   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 열지 않음
        if (c.jong == "siwoe" && !dongbanMureun) {   // 2.516.25 할일장 304 시외버스도 동행인 표까지(아이폰과 같음)
            val mal = "혼자 가십니까? 안내자나 활동지원사가 함께 가시면 두 분 표를 함께 예매합니다. 1번 혼자 갑니다. 2번 동행인과 함께 갑니다."
            panYeolgi(GoreugiPan("동행인", mal, listOf("혼자 갑니다", "동행인과 함께 갑니다"), false, { i ->
                val su = if (i == 1) 2 else 1
                Girok.namgi("yemae_dongban", mapOf("maesu" to su))
                dongbanMureun = true
                sijak(c.copy(maesu = su))
            }, null), mal)
            return
        }
        if (c.jong == "hanggong_yb" && !dongbanMureun) {
            val a = MalHagi.hwalseong?.get()
            val dn = a?.let { NnSeoryuham.jeokeun(it, "dongban_ireum").trim() } ?: ""
            val db = a?.let { NnSeoryuham.jeokeun(it, "dongban_saengil").filter { ch -> ch.isDigit() } } ?: ""
            val mal = "혼자 가십니까? 안내자나 활동지원사가 함께 가시면 그분 표도 함께 예매합니다." + (if (dn.isEmpty()) "" else " 적어 두신 동행인은 ${dn}님입니다.") + " 1번 혼자 갑니다. 2번 동행인과 함께 갑니다."
            panYeolgi(GoreugiPan("동행인", mal, listOf("혼자 갑니다", "동행인과 함께 갑니다"), false, { i ->
                var su = 1
                if (i == 1) { if (dn.isEmpty() || db.length != 8) Sori.mal("동행인의 이름과 생년월일이 적혀 있지 않아 이번에는 한 분 표로 예매합니다. 설정의 내 서류 보관함, 적어 두기에 동행인 이름, 생년월일, 성별을 적어 두시면 다음부터 함께 예매합니다.") else su = 2 }
                Girok.namgi("yemae_dongban", mapOf("maesu" to su))
                dongbanMureun = true
                sijak(c.copy(maesu = su))
            }, null), mal)
            return
        }
        dongbanMureun = false
        pan = null; jemok = ""; dwiIt = false; nurijipBoim = c.jong != "hanggong_yb"
        gyeoljeBiugi()
        chapyeon = c; allim = "${c.ireum} 예매 화면을 엽니다."; binjari = emptyList(); jariDangye = false; jikjeop = false; dongui = false; gari = emptyList(); jadong = true; hwagin = null; iljeongMureum = false; doDal = false; loginTip = false; seungaekMureum = false
        Girok.namgi("yemae_doumi_sijak", mapOf("chul" to c.chul, "dochak" to c.dochak, "sigan" to c.sigan, "jong" to c.jong))   // 2.504.0 (261213-A111) 항공사별 단계표를 위해 종류도
        gidarimKkeut()
        if (c.jong == "yeohaeng") { allim = "여행 상품을 찾습니다."; gidarimSijak((if (c.chul.isEmpty()) "" else "${c.chul} ") + "여행 상품을 찾는 동안 화면을 만지지 마시고 기다려 주세요.") }
        else if (c.jong == "yeyak") { allim = "${c.chul} 예약 화면을 엽니다."; gidarimSijak("${c.chul} 예약 창을 열었습니다. 길눈이 " + (if (YemaeChapyeon.yeonghwagwan(c.chul) != null) "예매 화면을 여는" else "네이버 예약을 찾는") + " 동안 화면을 만지지 마시고 기다려 주세요.") }
        else if (c.jong.startsWith("hanggong")) gidarimSijak("창을 열었습니다. 화면을 만지지 마시고 기다려 주세요.")
        else gidarimSijak("${c.chul}에서 ${c.dochak} 가는 " + (if (c.sigan.isEmpty()) "" else "${c.sigan} ") + "${c.ireum} 예매 창을 엽니다. 길눈이 " + (if (c.jong == "bae") "배편과 객실까지" else "차편과 자리까지") + " 채우는 동안 화면을 만지지 마시고 기다려 주세요.")   // 2.504.0 (261213-A118)
        Tongsin.geul(c.daebon, mapOf("t" to (System.currentTimeMillis() / 600000).toString())) { s -> main.post { if (!s.isNullOrEmpty()) { daebon = s; web?.let { neoki(it) } } } }
        if (chaeumDaebon.isEmpty()) Tongsin.geul("yemae_chaeum.js", mapOf("t" to (System.currentTimeMillis() / 600000).toString())) { s -> main.post { if (!s.isNullOrEmpty()) { chaeumDaebon = s; web?.let { neoki(it) } } } }
        MalHagi.hwalseong?.get()?.cheotHwamyeonEuro(YemaeHwamyeon())
    }

    fun neoki(w: WebView) {
        val c = chapyeon ?: return
        if (daebon.isEmpty()) return
        val p = JSONObject().put("chul_k", c.chulK).put("chul", c.chul).put("dochak_k", c.dochakK).put("dochak", c.dochak).put("nal", c.nal).put("sigan", c.sigan).put("maesu", c.maesu.toString())
            .put("hoesa", c.hoesa).put("pm", c.pm).put("unim", c.unim).put("won", c.won).put("jangae", MalHagi.hwalseong?.get()?.let { NnSeoryuham.jeokeun(it, "jangae") } ?: "")
            .put("goreugi", if (MalHagi.hwalseong?.get()?.let { NnSeoryuham.hanaSsik(it) } == true) 1 else 0)   // 2.516.14 할일장 51 처음 값은 일사천리(결제 화면에서만 멈춤)
            .put("gwanggo", if (MalHagi.hwalseong?.get()?.let { NnSeoryuham.gwanggoBatgi(it) } == true) "1" else "0").put("txg", if (c.jong == "siwoe") "1" else "")   // 2.504.0 (261213-A117) 노랑풍선 — 고르신 편·장애 정도
        // 2.512.0 (아이폰과 같음) 누리집이 열린 뒤에만
        w.evaluateJavascript("if (/^http/.test(location.protocol)) {\nwindow.GILNUN_P = $p;\n$chaeumDaebon\n$daebon\n}", null)
    }

    fun jariGoreugi(n: Int) { gidarimSijak(); web?.evaluateJavascript("window.gilnunJari && window.gilnunJari([$n])", null) }

    fun hwaginDap(ye: Boolean) { hwaginKkeut?.let { if (ye) it.confirm() else it.cancel() }; hwaginKkeut = null; hwagin = null; MalHagi.hwalseong?.get()?.dasiGeurigi() }

    fun gilGoreugi(t: String) {
        if (YbGyeolje.golIreum(t) || TxGyeolje.golIreum(t)) return   // 2.516.25
        gari = emptyList()
        Girok.namgi("yemae_goreum", mapOf("gol" to t, "jong" to (chapyeon?.jong ?: "")))   // 2.504.0 (261213-A116) 고르신 단추를 기록에
        // 2.504.0 (261213-A116, 이사장님 16시 51분 「1」, 아이폰과 같음) 제주항공 비회원은 그림 보안문자 — 기다리게 하지 않고 알림
        if (chapyeon?.jong == "hanggong_7c" && t.contains("비회원")) Sori.mal("제주항공 비회원 로그인은 그림으로 된 보안문자가 있어 화면낭독기로 하실 수 없습니다. 카카오나 네이버 간편 로그인으로 하십시오.")
        else if (t == "결제하기") isyongjaCharye = true   // 2.504.0 (261213-A117) 이용자가 고르신 결제하기 — 다음은 결제 화면이라 화면을 막지 않음
        else gidarimSijak()
        web?.evaluateJavascript("window.gilnunGoreugi && window.gilnunGoreugi('${t.replace("'", "")}')", null); MalHagi.hwalseong?.get()?.dasiGeurigi() }

    /** 2.504.0 내 서류 보관함 「적어 두기」에 적어 둔 것(이 폰 안) — 이름·생년월일이 있어야 채움 */
    fun naJeongbo(): Map<String, String> {
        val c = MalHagi.hwalseong?.get() ?: return emptyMap()
        return NnSeoryuham.jeokgi.mapNotNull { (k, _) -> val v = NnSeoryuham.jeokeun(c, k).trim(); if (v.isEmpty()) null else k to v }.toMap()
    }

    fun seungaekMal(): String {
        val o = naJeongbo()
        val ir = o["ireum"]
        if (ir == null || o["saengil"] == null) return "탑승객 칸을 길눈이 채우려면 설정의 내 서류 보관함, 적어 두기에 이름, 생년월일, 성별, 연락처, 이메일을 한 번 적어 두십시오. 지금은 직접 넣으십시오."
        val hang = listOf("saengil" to "생년월일", "seongbyeol" to "성별", "yeonrak" to "연락처", "imeil" to "이메일").filter { o[it.first] != null }.joinToString(", ") { it.second }
        return "내 서류 보관함에 적어 두신 ${ir}님의 ${hang}로 탑승객 칸을 채울까요? 채우시려면 내 정보로 채우기, 아니면 직접 넣기를 누르십시오."
    }

    /** 2.504.0 이용자가 「내 정보로 채우기」를 누르신 때만 누리집에 넘김(넘긴 값은 기록에 남기지 않음) */
    fun seungaekChaeugi() {
        seungaekMureum = false
        val o = naJeongbo()
        if (o["ireum"] == null) { Sori.mal(seungaekMal()); MalHagi.hwalseong?.get()?.dasiGeurigi(); return }
        Girok.namgi("yemae_seungaek", mapOf("kan" to o.size))
        gidarimSijak()
        web?.evaluateJavascript("window.gilnunSeungaek && window.gilnunSeungaek(${JSONObject(o)})", null)
        MalHagi.hwalseong?.get()?.dasiGeurigi()
    }

    fun seungaekJikjeop() { seungaekMureum = false; Sori.mal("탑승객 정보를 직접 넣으십시오."); web?.evaluateJavascript("window.gilnunSeungaek && window.gilnunSeungaek(null)", null); MalHagi.hwalseong?.get()?.dasiGeurigi() }

    /** 2.504.0 결제 화면 안내 — 카드 번호를 외우지 않아도 되게 간편결제로 */
    const val GYEOLJE_TIP = "결제는 카카오페이, 네이버페이, 토스페이, 삼성페이 같은 간편결제를 고르시면 그 앱이 열려 지문이나 얼굴, 비밀번호 여섯 자리로 본인 승인만 하시면 됩니다. 카드 번호를 외우실 필요가 없습니다. 길눈은 카드 번호를 보지 않습니다."

    fun donguiHagi() { dongui = false; gidarimSijak(); web?.evaluateJavascript("window.gilnunDongui && window.gilnunDongui()", null); MalHagi.hwalseong?.get()?.dasiGeurigi() }

    fun dakgi() {
        if (YbGyeolje.gidarimJung || TxGyeolje.gidarimJung) { Sori.mal("결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return }   // 2.516.25
        if (doDal && !iljeongMureum && chapyeon != null) {
            iljeongMureum = true
            Sori.mal("예매를 마치셨으면 일정에 넣기를 누르십시오. 전날 저녁과 출발 두 시간 전에 알려 드리고, 떠나실 시각에 탈 곳까지 길 안내를 여쭙니다. 넣지 않으시려면 넣지 않고 닫기를 누르십시오.")
            MalHagi.hwalseong?.get()?.dasiGeurigi()
            return
        }
        gidarimKkeut()
        try { CookieManager.getInstance().flush() } catch (_: Exception) {}   // 로그인이 폰 안에 남게
        YbGyeolje.dakhim(); TxGyeolje.dakhim()   // 2.516.25
        chapyeon = null; gyeoljeBiugi(); web?.destroy(); web = null; iljeongMureum = false; doDal = false
        MalHagi.hwalseong?.get()?.cheotHwamyeonEuro(null)
    }

    /** 2.509.0 (261219, 이사장님 22시 51분 시험) 새 표를 찾기 시작하면 앞서 열어 둔 예매 창을 닫음 — 부산 편을 고르신 「2번」을 열려 있던 제주 예매가 받은 일 */
    fun saeroDakgi() {
        if (chapyeon == null) return
        Girok.namgi("yemae_saero_dakgi", emptyMap())
        YbGyeolje.dakhim(); TxGyeolje.dakhim()   // 2.516.25
        gidarimKkeut()
        chapyeon = null; gyeoljeBiugi(); web?.destroy(); web = null; iljeongMureum = false; doDal = false; gari = emptyList(); dongui = false; jariDangye = false; seungaekMureum = false
        MalHagi.hwalseong?.get()?.cheotHwamyeonEuro(null)
    }

    /** 탈 곳 이름 — 길 찾기가 알아듣게(공항·터미널·여객선터미널) */
    fun talGot(c: YemaeChapyeon): String {
        val n = c.chul.trim()
        if (c.jong.startsWith("hanggong")) return if (n.endsWith("공항")) n else n + "공항"
        if (c.jong == "bae") return if (n.contains("터미널")) n else "$n 여객선터미널"
        return if (n.contains("터미널")) n else "$n 터미널"
    }

    /** 예매한 편을 일정에 넣고 닫음 */
    fun iljeongNeoki() {
        val c = chapyeon ?: run { dakgi(); return }
        val a = MalHagi.hwalseong?.get() ?: return
        if (!Iljeong.heorak(a)) {
            Sori.mal("일정에 넣으려면 달력 허락이 있어야 합니다. 허락하신 뒤 일정에 넣기를 다시 누르십시오.")
            Iljeong.heorakCheong(a)
            return
        }
        val fm = java.text.SimpleDateFormat("yyyyMMddHH:mm", java.util.Locale.KOREA)
        val t = try { fm.parse(c.nal + c.sigan)?.time } catch (e: Exception) { null }
        if (t == null) { Sori.mal("출발 날짜와 시각을 알 수 없어 일정에 넣지 못했습니다."); return }
        val got0 = talGot(c)
        val yb = if (c.jong == "bae") 40 else if (c.jong.startsWith("hanggong")) 60 else 20
        Sori.mal("$got0 자리와 안내 전화를 찾아 일정에 넣습니다.")
        talGotChatgi(c, got0) { got, dowum ->
            main.post {
                val aa = MalHagi.hwalseong?.get() ?: a
                if (Iljeong.yemaeNeoki(aa, "${c.sigan} ${c.ireum} ${c.chul}에서 ${c.dochak}" + (if (c.jong.startsWith("hanggong") || c.jong == "bae") " — 신분증·복지카드 챙기기" else ""), got, t, yb, dowum))   // 2.504.0 (이사장님 12-12 「1」, 아이폰과 같음)
                    Sori.mal("일정에 넣었습니다. 전날 저녁 7시와 출발 두 시간 전에 알려 드리고, ${got}에 ${yb}분 먼저 닿게 떠나실 시각에 길 안내를 여쭙니다.")
                else Sori.mal("일정에 넣지 못했습니다. 폰 설정에서 길눈의 달력 허락을 확인해 주십시오.")
                iljeongMureum = true
                dakgi()
            }
        }
    }

    /** 탈 곳을 길 찾기로 찾아 정확한 이름으로 바꾸고, 도착해 도움을 청할 전화를 붙임(아이폰과 같음) —
     *  공항은 공식 안내(인천공항 대표번호 1577-2600, 그 밖은 한국공항공사 공항 종합안내 1661-2626), 터미널은 둘레 찾기에 나오는 그 터미널 전화 */
    private fun talGotChatgi(c: YemaeChapyeon, got0: String, kkeut: (String, String) -> Unit) {
        if (c.jong.startsWith("hanggong")) {
            kkeut(got0, if (got0.contains("인천")) "인천공항 대표번호 1577-2600" else "한국공항공사 공항 종합안내 1661-2626"); return
        }
        Chatgi.jangso(got0) { l ->
            if (l.isNullOrEmpty()) { kkeut(got0, ""); return@jangso }
            val j = l.firstOrNull { it.ireum.contains("터미널") && !it.ireum.contains("화장실") } ?: l[0]
            Chatgi.anaeJeonhwa(j.ireum, j.lat, j.lon) { p ->
                if (p != null) kkeut(p.first, "${p.first} ${p.second}") else kkeut(j.ireum, "")
            }
        }
    }

    class Dari {
        @JavascriptInterface
        fun bonae(s: String) {
            val o = try { JSONObject(s) } catch (e: Exception) { return }
            val dangye = o.optString("dangye", ""); val mal = o.optString("mal", "")
            // 2.516.14 할일장 54 네이버 예약 — 화면 짜임(단추·칸 이름만, 값은 대본이 뺌)은 기록으로만, 전화로 잇기·그만두기
            if (dangye == "jjaim") {
                val j = o.optJSONObject("jjaim"); val d = HashMap<String, Any>(); d["jong"] = chapyeon?.jong ?: ""
                if (j != null) for (k in j.keys()) d[k] = j.optString(k).take(3500)
                Girok.namgi("yeyak_jjaim", d); return
            }
            if (dangye == "jeonhwa" || dangye == "geuman") {
                Handler(Looper.getMainLooper()).post {
                    val b = (chapyeon?.pm ?: "").filter { it.isDigit() }
                    // 2.516.17 (할일장 대클 67, 이사장님 12-29 16시 10분, 아이폰과 같음) 전화 화면만 열고 아무것도 안 되던 것 — 할 말을 들려 드리고 허락이 있으면 바로 걺
                    val c = chapyeon
                    if (dangye == "jeonhwa" && c != null) YeyakDoumi.jeonhwaGeolgi(c.chul, b, YeyakDoumi.halMal(c)) else geumanDugi(null)
                }
                return
            }
            Handler(Looper.getMainLooper()).post {
                // 2.516.25 시외버스 결제(아이폰과 같음)
                if (chapyeon?.jong == "siwoe" && (TxGyeolje.batgi() || TxGyeolje.nagam() || (dangye == "gyeolje" && TxGyeolje.sijak(web)))) { if (dangye == "gyeolje") doDal = false; return@post }
                // 2.516.25 비행기 결제(아이폰과 같음)
                if (chapyeon?.jong == "hanggong_yb" && (YbGyeolje.batgi() || YbGyeolje.nagam() || (dangye == "gyeolje" && YbGyeolje.sijak(web)))) { if (dangye == "gyeolje") doDal = true; return@post }
                jadong = o.optBoolean("jadong", false)
                allim = mal
                if (dangye in isyongjaDangye) { isyongjaCharye = true; gidarimKkeut() }   // 2.504.0 (261213-A111) 이용자 차례 — 음 멈춤, 화면 받음
                else if (!gidarim && !isyongjaCharye && dangye == "jinhaeng") gidarimSijak()   // 2.504.0 (261213-A113) 다음 화면에서 길눈이 다시 일을 시작함 — 다시 기다림
                if (dangye == "jari") {
                    val a = o.optJSONArray("binjari"); val l = ArrayList<Int>()
                    if (a != null) for (i in 0 until a.length()) l.add(a.optInt(i))
                    binjari = l; jariDangye = true
                } else if (dangye == "jari_dwe" || dangye == "jikjeop") jariDangye = false
                if (dangye == "jikjeop") jikjeop = true
                if (dangye == "goreugi" || dangye == "dongui" || dangye == "jari_dwe") doDal = true
                dongui = dangye == "dongui"
                // 2.504.0 탑승객 칸 화면 — 내 정보로 채울지 여쭘 / 결제 화면 — 간편결제 안내(아이폰과 같음)
                var deo = ""
                // 2.504.0 (261213-A120, 아이폰 I119와 같음, 이사장님 「손이 가지 않게」) 적어 두신 정보가 있으면 묻지 않고 곧바로 채움
                var jadongChaeum = false
                if (dangye == "seungaek_yocheong") {
                    doDal = true
                    val o0 = naJeongbo(); val ir = o0["ireum"]
                    if (ir != null && o0["saengil"] != null) { jadongChaeum = true; deo = "내 서류 보관함에 적어 두신 ${ir}님 정보로 탑승객 칸을 채웁니다." }
                    else { seungaekMureum = true; deo = seungaekMal() }
                }
                if (dangye == "gyeolje") { doDal = true; deo = GYEOLJE_TIP; main.postDelayed({ gyeoljeSudanMutgi() }, 500) }   // 2.516.14 할일장 52
                gari = if (dangye == "goreugi") { val a = o.optJSONArray("gari"); (0 until (a?.length() ?: 0)).map { a!!.optString(it) } } else emptyList()
                jemok = if (dangye == "goreugi") o.optString("jemok", "고르기") else ""
                dwiIt = dangye == "goreugi" && o.optBoolean("dwi", false)
                if (dangye == "goreugi" || dangye == "jinhaeng" || dangye == "seungaek_yocheong") nurijipBoim = chapyeon?.jong != "hanggong_yb"
                else if (!(dangye == "jikjeop" && mal.isEmpty())) nurijipBoim = true
                Girok.namgi("yemae_doumi", mapOf("dangye" to dangye))
                var m = if (deo.isEmpty()) mal else if (mal.isEmpty()) deo else "$mal $deo"
                if (deo.isNotEmpty()) allim = m
                if (dangye == "jikjeop" && !loginTip && mal.contains("로그인")) { loginTip = true; m = "$mal $LOGIN_TIP"; allim = m }
                // 2.504.0 (261213-A120) 고르기·동의 차례는 말한 뒤 듣기(말로 고를 수 있게 해 놓고 마이크를 열지 않던 일)
                if (m.isNotEmpty()) { if (dangye in setOf("goreugi", "dongui", "seungaek_yocheong", "jari", "jari_an") && !jadongChaeum) MalHagi.nujeunDap(m, true) else Sori.mal(m) }
                if (jadongChaeum) seungaekChaeugi()
                MalHagi.hwalseong?.get()?.dasiGeurigi()
            }
        }
    }
}

class YemaeHwamyeon : Hwamyeon(if (YemaeDoumi.pan?.jemok == "탈것") "무엇으로 가실지 고르기" else (YemaeDoumi.chapyeon?.ireum ?: "버스") + " 예매 도우미") {   // 2.516.4 과제 15 탈것 고르기는 예매가 아님
    @SuppressLint("SetJavaScriptEnabled")
    override fun chaeugi(t: GilnunActivity) {
        val d = YemaeDoumi
        // 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 물음 하나, 고를 것 한 줄에 하나씩
        if (d.gandan) {
            val p = d.pan
            val gari = p?.gari ?: d.gari
            val je = if (p != null) p.jemok else if (gari.isEmpty()) "예매하는 중" else d.jemok
            val mr = t.geul(je, true); if (android.os.Build.VERSION.SDK_INT >= 28) mr.isAccessibilityHeading = true
            t.geul(p?.mureum ?: d.allim)
            val jul = ArrayList<android.widget.Button>()
            gari.forEachIndexed { i, g -> jul.add(t.danchu("${i + 1}번, $g") { if (p != null) d.panGol(i) else d.gilGoreugi(g) }) }
            jul.forEachIndexed { i, b -> goreugiJul(b, jul, i) }
            if (gari.isNotEmpty()) t.danchu("다시 듣기") { d.dasiDeutgi() }
            if (if (p != null) p.dwiro != null else d.dwiIt) t.danchu("앞으로 돌아가기") { d.dwiroGagi() }
            t.danchu("예매 그만두기") { d.geumanDugi() }
            if (d.chapyeon != null) nurijip(t, true)
            return
        }
        t.geul(d.allim, true)
        d.hwagin?.let { h ->
            t.geul("누리집이 묻습니다. $h")
            t.danchu("예") { d.hwaginDap(true) }
            t.danchu("아니요") { d.hwaginDap(false) }
        }
        if (d.jariDangye && d.binjari.isNotEmpty()) {
            t.geul("빈 자리 ${d.binjari.size}석 — 번호를 누르시면 그 자리를 잡습니다")
            for (n in d.binjari.take(28)) t.danchu("${n}번") { d.jariGoreugi(n) }
        }
        for (g in d.gari) t.danchu(g) { d.gilGoreugi(g) }
        if (d.dongui) t.danchu("동의하고 다음") { d.donguiHagi() }
        if (d.seungaekMureum) { t.danchu("내 정보로 채우기") { d.seungaekChaeugi() }; t.danchu("직접 넣기") { d.seungaekJikjeop() } }
        if (d.iljeongMureum) {
            t.danchu("일정에 넣기") { d.iljeongNeoki() }
            t.danchu("넣지 않고 닫기") { d.dakgi() }
        }
        nurijip(t, false)
    }

    /** 톡백: 아래로 쓸면 다음, 위로 쓸면 앞, 두 번 두드리면 고름(왼쪽·오른쪽으로 쓸어도 됨) */
    private fun goreugiJul(b: android.widget.Button, jul: List<android.widget.Button>, i: Int) {
        b.accessibilityDelegate = object : android.view.View.AccessibilityDelegate() {
            override fun onInitializeAccessibilityNodeInfo(h: android.view.View, n: android.view.accessibility.AccessibilityNodeInfo) {
                super.onInitializeAccessibilityNodeInfo(h, n)
                n.className = "android.widget.SeekBar"
                n.extras.putCharSequence("AccessibilityNodeInfo.roleDescription", "고르기")
                if (i + 1 < jul.size) n.addAction(android.view.accessibility.AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_BACKWARD)
                if (i > 0) n.addAction(android.view.accessibility.AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_FORWARD)
            }
            override fun performAccessibilityAction(h: android.view.View, a: Int, g: android.os.Bundle?): Boolean {
                val ga = when (a) {
                    android.view.accessibility.AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD -> i + 1
                    android.view.accessibility.AccessibilityNodeInfo.ACTION_SCROLL_FORWARD -> i - 1
                    else -> return super.performAccessibilityAction(h, a, g)
                }
                val v = jul.getOrNull(ga) ?: return false
                v.requestRectangleOnScreen(android.graphics.Rect(0, 0, v.width, v.height), true)
                return v.performAccessibilityAction(android.view.accessibility.AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun nurijip(t: GilnunActivity, sumgim: Boolean) {
        val d = YemaeDoumi
        var w = d.web
        if (w == null) {
            w = WebView(t)
            w.settings.javaScriptEnabled = true
            w.settings.domStorageEnabled = true
            // 2.504.0 보완 1 — 로그인 쿠키를 받아 두고(제3자 쿠키 포함), 폰의 자동 채우기가 로그인 칸에 붙게 함
            CookieManager.getInstance().setAcceptCookie(true)
            CookieManager.getInstance().setAcceptThirdPartyCookies(w, true)
            if (android.os.Build.VERSION.SDK_INT >= 26) w.importantForAutofill = android.view.View.IMPORTANT_FOR_AUTOFILL_YES
            // 2.504.0 (261213-A111, 이사장님 15시 56분 「1」) 항공사 예매 화면도 컴퓨터 화면으로 — 휴대폰이면 휴대폰 전용 누리집으로 넘겨 대본이 시작도 못 함
            // 2.504.0 (261213-A118, 서버 크롬 진단 12-13 19시 46분) 고속버스·시외버스도 휴대폰이면 휴대폰 전용 화면(mblIdx·m_intro)으로 넘어가 대본이 멈춤 — 컴퓨터 화면으로. 여객선은 휴대폰 화면에서만 되므로 그대로
            if (d.chapyeon?.jong?.let { it.startsWith("hanggong") || it == "gosok" || it == "siwoe" } == true) {
                w.settings.userAgentString = HanggongJosa.KEOM_UA
                w.settings.useWideViewPort = true
                w.settings.loadWithOverviewMode = true
            }
            // 2.504.0 (261213-A111) 길눈이 채우는 동안에는 손이 닿아도 받지 않음
            w.setOnTouchListener { _, _ -> d.gidarim || d.gandan }
            w.addJavascriptInterface(YemaeDoumi.Dari(), "GilnunAndroid")
            w.webViewClient = object : WebViewClient() {
                override fun onPageFinished(v: WebView, url: String) { d.isyongjaCharye = false; d.neoki(v) }
                override fun shouldOverrideUrlLoading(v: WebView, q: android.webkit.WebResourceRequest): Boolean = d.aepYeolgi(v, q.url.toString())
            }
            // 2.504.0 (261217-A122) 결제용 새 창을 쓰는 누리집(고속버스·시외버스·노랑풍선)만 새 창을 받음
            if (d.chapyeon?.jong in setOf("gosok", "siwoe", "hanggong_yb")) { w.settings.setSupportMultipleWindows(true); w.settings.javaScriptCanOpenWindowsAutomatically = true }
            w.webChromeClient = object : WebChromeClient() {
                override fun onCreateWindow(v: WebView, dialog: Boolean, gesture: Boolean, m: android.os.Message): Boolean = d.saeChang(v, m)
                override fun onJsConfirm(v: WebView, url: String, message: String, result: JsResult): Boolean {
                    if (YbGyeolje.hwaginchang(v, message, result) || TxGyeolje.hwaginchang(v, message, result)) return true   // 2.516.25
                    if (d.jadong && !d.jikjeop) { result.confirm(); return true }
                    d.gidarimKkeut(); d.isyongjaCharye = true
                    d.hwaginKkeut = result; d.hwagin = message
                    Sori.mal("누리집이 묻습니다. $message 예 또는 아니요를 누르십시오.")
                    MalHagi.hwalseong?.get()?.dasiGeurigi()
                    return true
                }
                override fun onJsAlert(v: WebView, url: String, message: String, result: JsResult): Boolean {
                    Girok.namgi("yemae_allimchang", mapOf("mal" to message.take(60)))   // 2.504.0 (261213-A120)
                    if (YbGyeolje.allimchang(v, message) || TxGyeolje.allimchang(v, message)) { result.confirm(); return true }   // 2.516.25
                    Sori.mal("누리집 알림. $message"); d.allim = message; result.confirm(); return true
                }
            }
            w.loadUrl(d.chapyeon?.juso ?: "https://www.kobus.co.kr/mrs/rotinf.do")
            d.web = w
        }
        (w.parent as? ViewGroup)?.removeView(w)
        val boil = d.gyeoljeJul.lastOrNull() ?: w   // 새 창이 있으면 그 창을 보임
        (boil.parent as? ViewGroup)?.removeView(boil)
        boil.layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, t.dp(900))
        boil.importantForAccessibility = if (sumgim) android.view.View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS else android.view.View.IMPORTANT_FOR_ACCESSIBILITY_AUTO
        boil.alpha = if (sumgim) 0.01f else 1f
        t.buchigi(boil)
        if (sumgim) return
        if (boil !== w) t.danchu("새 창 닫기") { d.gyeoljeDakgi(null) }
        t.danchu("예매 도우미 닫기") { d.dakgi() }
    }
}

// 2.504.0 (이사장님 2026-12-11 15시 44분 「그래」, 아이폰 YemaeDoumi.swift HanggongJosa와 같음) 비행기표 한꺼번에 찾기
//   그 노선 항공사 누리집을 폰 안에서 화면 뒤에 보이지 않게 한꺼번에 열어 조사만 하고(GILNUN_P.josa), 자리 있는 편과 값을 싼 순서로 읽어 드림.
//   고르기·로그인·결제는 하지 않음. 좁히기(오전만·대한항공만·10만 원 아래)와 「1번 예매해 줘」는 말로 하기에서.
data class JosaPyeon(val hoesa: String, val jong: String, val sigan: String, val pm: String, val unim: String, val won: Int, val seok: Int?, val unhang: String)

object HanggongJosa {
    val jongMap = mapOf("대한항공" to "hanggong", "아시아나항공" to "hanggong", "제주항공" to "hanggong_7c", "진에어" to "hanggong_lj", "티웨이항공" to "hanggong_tw", "트리니티항공" to "hanggong_tw", "에어부산" to "hanggong_bx", "에어서울" to "hanggong_rs", "이스타항공" to "hanggong_ze", "파라타항공" to "hanggong_we", "플라이강원" to "hanggong_we")
    val ireumMap = mapOf("hanggong" to "대한항공", "hanggong_7c" to "제주항공", "hanggong_lj" to "진에어", "hanggong_tw" to "트리니티항공", "hanggong_bx" to "에어부산", "hanggong_rs" to "에어서울", "hanggong_ze" to "이스타항공", "hanggong_we" to "파라타항공", "hanggong_yb" to "노랑풍선")
    /** 2.504.0 (261213-A111, 이사장님 12-13 14시 57분 「1」, 아이폰과 같음) 서버가 찾는 곳 — 나머지는 항공사가 서버를 막아 폰이 찾음 */
    private val seobeoJong = setOf("hanggong", "hanggong_rs")
    /** 2.504.0 (261213-A111) 폰은 컴퓨터 화면으로 엶(크롬 「데스크톱 사이트」와 같음) — 휴대폰 전용 누리집으로 넘어가 대본이 길을 잃던 일 */
    const val KEOM_UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    private const val GIDARIM = 110000L
    /** 2.504.0 (261213-A115, 이사장님 16시 17분 「1」, 아이폰과 같음) 회원만 예매되는 곳 — 읽을 때 「회원만 예매 가능」을 붙임 */
    // 2.504.0 (261213-A117) 노랑풍선은 비회원으로 모든 항공사가 되므로 비워 둠(항공사별 누리집으로 돌아가면 다시: 에어부산·에어서울·트리니티항공)
    val hoewonMan = emptySet<String>()
    /** 2.504.0 (261213-A115) 항공사 예약센터(두 곳 이상에서 맞대어 확인, 2026-12-13) */
    val yeyakJeonhwa = mapOf("대한항공" to "15882001", "제주항공" to "15991500", "진에어" to "16006200", "트리니티항공" to "16888686", "에어부산" to "16663060", "에어서울" to "18008100", "이스타항공" to "15440080", "파라타항공" to "18008877")
    /** 마지막으로 고르신 편과 때(전화 예매에 씀) */
    var majimakGoreun: Pair<JosaPyeon, Long>? = null
    private val main = Handler(Looper.getMainLooper())
    private val webs = ArrayList<Pair<String, WebView>>()
    private val daebon = HashMap<String, String>()
    private val jusoOf = HashMap<String, String>()
    private var namun = HashSet<String>()
    private var moduSu = 0
    private val mok = ArrayList<JosaPyeon>()
    private val mot = ArrayList<String>()
    private var pJson = "{}"
    private var kkeut: ((String) -> Unit)? = null
    private var bun = 0
    private var sigyeBun = 0
    private var seobeoGidarim = false
    private val seobeoBon = HashSet<String>()
    private var dwiroGam = false
    private var saengae: android.app.Application.ActivityLifecycleCallbacks? = null
    private var hwaMyeonJikim: android.app.Activity? = null
    var dolgo = false
    var gyeolgwa: List<JosaPyeon> = emptyList()
    var boyeojun: List<JosaPyeon> = emptyList()
    var ilgeunSu = 0
    var gyeolgwaTtae = 0L
    var chul = ""; var dochak = ""; var nal = ""

    fun sijak(chul: String, dochak: String, nal: String, hoesa: List<String>, kkeut: (String) -> Unit) {
        if (dolgo) { kkeut("지금 빈자리를 찾고 있습니다. 조금만 기다려 주십시오."); return }
        // 2.504.0 (261213-A117, 이사장님 12-13 18시 57분 「1」) 항공사 8곳을 하나씩 열지 않고 노랑풍선 한 곳에서 모든 항공사를 찾음(항공사별 찾기는 꺼 둠)
        val jongs = arrayListOf("hanggong_yb")
        this.chul = chul; this.dochak = dochak; this.nal = nal
        this.kkeut = kkeut; mok.clear(); mot.clear(); namun = HashSet(jongs); moduSu = jongs.size; dolgo = true; bun++; dwiroGam = false; jusoOf.clear()
        pJson = JSONObject().put("chul", chul).put("dochak", dochak).put("nal", nal).put("sigan", "").put("maesu", "1").put("josa", true).toString()
        Girok.namgi("josa_sijak", mapOf("chul" to chul, "dochak" to dochak, "su" to jongs.size.toString()))
        hwaMyeonJikigi()
        eumSijak()
        val myBun = bun
        for (j in jongs.filter { it !in seobeoJong }) ponYeolgi(j, myBun)
        val seobeo = jongs.filter { it in seobeoJong }
        if (seobeo.isNotEmpty()) seobeoChatgi(seobeo, myBun)
        sigyeGeolgi(myBun)
    }

    /** 2.504.0 (261213-A111) 「그만」 — 찾기를 멈추고 아무것도 읽지 않음 */
    fun geuman() {
        if (!dolgo) return
        bun++
        dolgo = false; seobeoGidarim = false
        for (p in webs) dateum(p.second)
        webs.clear(); namun.clear()
        eumKkeum(); hwaMyeonPulgi()
        kkeut = null
        Girok.namgi("josa_geuman", emptyMap())
    }

    private fun ponYeolgi(j: String, myBun: Int) {
        val c = YemaeChapyeon("", chul, "", dochak, nal, "", 1, j)
        jusoOf[j] = c.juso
        if (daebon[j] != null) main.post { if (bun == myBun && namun.contains(j)) yeolgi(j, c.juso) }
        else Tongsin.geul(c.daebon, mapOf("t" to (System.currentTimeMillis() / 600000).toString())) { s -> main.post { if (!s.isNullOrEmpty()) daebon[j] = s; if (bun == myBun && namun.contains(j)) yeolgi(j, c.juso) } }
    }

    /** 기다리는 시간(1분 50초) — 길눈으로 돌아오면 다시 셈 */
    private fun sigyeGeolgi(myBun: Int) {
        sigyeBun++
        val mySigye = sigyeBun
        main.postDelayed({
            if (bun == myBun && sigyeBun == mySigye && dolgo) { for (j in namun) mot.add(ireumMap[j] ?: j); namun.clear(); seobeoGidarim = false; majim() }
        }, GIDARIM)
    }

    // 2.504.0 (261213-A111) 서버에 묻기(대한항공·에어서울) — 안 되면 폰이 직접 엶
    private fun seobeoChatgi(seobeo: List<String>, myBun: Int) {
        seobeoGidarim = true
        seobeoBon.clear()
        Tongsin.json("/hanggong/sijak", mapOf("chul" to chul, "dochak" to dochak, "nal" to nal)) { o ->
            val id = o?.optString("id", "") ?: ""
            if (id.isEmpty()) { seobeoMot(seobeo, myBun, "sijak"); return@json }
            Girok.namgi("josa_seobeo_sijak", mapOf("su" to seobeo.size.toString()))
            seobeoBogi(id, seobeo, myBun, System.currentTimeMillis())
        }
    }

    private fun seobeoBogi(id: String, seobeo: List<String>, myBun: Int, sijakTtae: Long) {
        main.postDelayed({
            if (bun != myBun || !dolgo) return@postDelayed
            if (System.currentTimeMillis() - sijakTtae > GIDARIM - 5000) { seobeoMot(seobeo.filter { it !in seobeoBon }, myBun, "sigan"); return@postDelayed }
            Tongsin.json("/hanggong/bogi", mapOf("id" to id)) { o ->
                if (bun != myBun || !dolgo) return@json
                if (o == null) { seobeoBogi(id, seobeo, myBun, sijakTtae); return@json }
                val kk = o.optJSONArray("kkeut")
                if (kk != null) for (i in 0 until kk.length()) {
                    val k = kk.optJSONObject(i) ?: continue
                    val j = k.optString("jong", "")
                    if (j.isEmpty() || seobeoBon.contains(j)) continue
                    seobeoBon.add(j)
                    if (k.optString("sangtae") == "mot") ponYeolgi(j, myBun)   // 서버가 못 본 곳은 폰이 다시
                    else { namun.remove(j); danOllim() }
                }
                if (o.optBoolean("da", false)) {
                    val a = o.optJSONArray("mok")
                    if (a != null) for (i in 0 until a.length()) {
                        val x = a.optJSONObject(i) ?: continue
                        mok.add(JosaPyeon(x.optString("hoesa"), x.optString("jong"), x.optString("sigan"), x.optString("pm"), x.optString("unim"), x.optInt("won", 0), if (x.isNull("seok")) null else x.optInt("seok"), x.optString("unhang", "")))
                    }
                    seobeoGidarim = false
                    Girok.namgi("josa_seobeo_kkeut", mapOf("su" to (a?.length() ?: 0).toString()))
                    if (namun.isEmpty()) majim()
                } else seobeoBogi(id, seobeo, myBun, sijakTtae)
            }
        }, 2000)
    }

    private fun seobeoMot(js: List<String>, myBun: Int, wae: String) {
        if (bun != myBun || !dolgo) return
        Girok.namgi("josa_seobeo_mot", mapOf("wae" to wae))
        seobeoGidarim = false
        for (j in js) if (namun.contains(j)) ponYeolgi(j, myBun)
        if (namun.isEmpty()) majim()
    }

    // 2.504.0 (261213-A111) 앞화면 지키기 — 찾는 동안 화면을 켜 두고, 뒤로 갔다 돌아오면 남은 곳을 다시 엶
    private fun hwaMyeonJikigi() {
        val a = MalHagi.hwalseong?.get() ?: return
        a.window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        hwaMyeonJikim = a
        if (saengae == null) {
            val cb = object : android.app.Application.ActivityLifecycleCallbacks {
                override fun onActivityStopped(x: android.app.Activity) { if (dolgo && x === hwaMyeonJikim) { dwiroGam = true; Girok.namgi("josa_dwiro", mapOf("namun" to namun.size.toString())) } }
                override fun onActivityStarted(x: android.app.Activity) { if (x === hwaMyeonJikim) apeuroOm() }
                override fun onActivityCreated(x: android.app.Activity, b: android.os.Bundle?) {}
                override fun onActivityResumed(x: android.app.Activity) {}
                override fun onActivityPaused(x: android.app.Activity) {}
                override fun onActivitySaveInstanceState(x: android.app.Activity, b: android.os.Bundle) {}
                override fun onActivityDestroyed(x: android.app.Activity) {}
            }
            a.application.registerActivityLifecycleCallbacks(cb)
            saengae = cb
        }
    }

    private fun hwaMyeonPulgi() {
        try { hwaMyeonJikim?.window?.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON) } catch (_: Exception) {}
        hwaMyeonJikim = null
    }

    private fun apeuroOm() {
        if (!dolgo || !dwiroGam) return
        dwiroGam = false
        val myBun = bun
        val dasi = webs.map { it.first }
        for (p in webs) dateum(p.second)
        webs.clear()
        for (j in dasi) if (namun.contains(j)) jusoOf[j]?.let { yeolgi(j, it) }
        sigyeGeolgi(myBun)
        Girok.namgi("josa_dasi", mapOf("su" to dasi.size.toString()))
        MalHagi.jungganMal("화면을 켜 두셔야 찾을 수 있습니다.")
    }

    // 2.504.0 (261213-A111) 진행 음향 — 한 곳 끝날 때마다 한 단계 높게, 그사이 같은 음을 1초마다
    private var eumBun = 0
    private fun eumDan(): Int = if (moduSu <= 1) 0 else minOf(7, (moduSu - namun.size).coerceAtLeast(0) * 7 / maxOf(1, moduSu - 1))
    private fun eumSijak() {
        eumBun++
        val my = eumBun
        Eum.josaDan(0)
        fun dolgi() { main.postDelayed({ if (my == eumBun && dolgo) { Eum.josaDan(eumDan()); dolgi() } }, 1000) }
        dolgi()
    }
    private fun danOllim() {
        if (!dolgo || namun.isEmpty()) return
        eumBun++
        val my = eumBun
        Eum.josaDan(eumDan())
        fun dolgi() { main.postDelayed({ if (my == eumBun && dolgo) { Eum.josaDan(eumDan()); dolgi() } }, 1000) }
        dolgi()
    }
    private fun eumKkeum() { eumBun++ }

    /** 화면 뒤(맨 아래)에 보이지 않게 붙여 염 — 2.504.0 (261213-A111) 컴퓨터 화면 크기·데스크톱 누리집으로 */
    @SuppressLint("SetJavaScriptEnabled")
    private fun yeolgi(j: String, juso: String) {
        val a = MalHagi.hwalseong?.get()
        val d = daebon[j]
        if (d == null || a == null) { wanryo(j, null); return }
        val w = WebView(a)
        w.settings.javaScriptEnabled = true
        w.settings.domStorageEnabled = true
        w.settings.userAgentString = KEOM_UA
        w.settings.useWideViewPort = true
        w.settings.loadWithOverviewMode = true
        w.alpha = 0.01f; w.isClickable = false; w.isFocusable = false
        w.importantForAccessibility = android.view.View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        w.addJavascriptInterface(Dari(j), "GilnunAndroid")
        w.webViewClient = object : WebViewClient() { override fun onPageFinished(v: WebView, url: String) { v.evaluateJavascript("window.GILNUN_P = $pJson;\n$d", null) } }
        w.webChromeClient = object : WebChromeClient() {
            override fun onJsConfirm(v: WebView, url: String, message: String, result: JsResult): Boolean { result.confirm(); return true }
            override fun onJsAlert(v: WebView, url: String, message: String, result: JsResult): Boolean { result.confirm(); return true }
        }
        val dm = a.resources.displayMetrics
        (a.window.decorView as ViewGroup).addView(w, 0, ViewGroup.LayoutParams(maxOf(dm.widthPixels, (1280 * dm.density).toInt()), maxOf(dm.heightPixels, (900 * dm.density).toInt())))
        webs.add(j to w)
        w.loadUrl(juso)
    }

    class Dari(private val j: String) {
        @JavascriptInterface
        fun bonae(s: String) {
            val o = try { JSONObject(s) } catch (e: Exception) { return }
            val dangye = o.optString("dangye", "")
            Handler(Looper.getMainLooper()).post {
                if (dangye == "josa") {
                    val hoesa = o.optString("hoesa", HanggongJosa.ireumMap[j] ?: "")
                    val a = o.optJSONArray("mok"); val l = ArrayList<JosaPyeon>()
                    if (a != null) for (i in 0 until a.length()) {
                        val x = a.optJSONObject(i) ?: continue
                        l.add(JosaPyeon(x.optString("hoesa").ifEmpty { hoesa }, j, x.optString("sigan"), x.optString("pm"), x.optString("unim"), x.optInt("won", 0), if (x.isNull("seok")) null else x.optInt("seok"), x.optString("unhang", "")))
                    }
                    HanggongJosa.wanryo(j, l)
                } else if (dangye == "jikjeop" || dangye == "eopseum") HanggongJosa.wanryo(j, emptyList())   // 그 항공사엔 이 노선·날짜가 없음
            }
        }
    }

    /** 한 항공사 끝 — l이 null이면 보지 못함 */
    fun wanryo(j: String, l: List<JosaPyeon>?) {
        if (!namun.contains(j)) return
        namun.remove(j)
        if (l != null) mok.addAll(l) else mot.add(ireumMap[j] ?: j)
        val i = webs.indexOfFirst { it.first == j }
        if (i >= 0) dateum(webs.removeAt(i).second)
        danOllim()
        if (namun.isEmpty() && !seobeoGidarim) majim()
    }

    private fun dateum(w: WebView) {
        try { w.stopLoading(); (w.parent as? ViewGroup)?.removeView(w); w.destroy() } catch (_: Exception) {}
    }

    private fun majim() {
        if (!dolgo) return
        dolgo = false
        for (p in webs) dateum(p.second)
        webs.clear()
        eumKkeum(); hwaMyeonPulgi()
        gyeolgwa = mok.sortedWith(compareBy({ it.won }, { it.sigan }))
        boyeojun = pyeonMan(gyeolgwa); ilgeunSu = 0; gyeolgwaTtae = System.currentTimeMillis()
        Girok.namgi("josa_kkeut", mapOf("su" to gyeolgwa.size.toString(), "mot" to mot.joinToString(",")))
        var m = if (gyeolgwa.isEmpty()) "그날 ${chul}에서 ${dochak} 가는 비행기 가운데 인터넷으로 자리가 남은 편을 찾지 못했습니다." else ilgeum("${chul}에서 ${dochak}, ")
        if (mot.isNotEmpty()) m += " ${mot.joinToString(", ")}은 이번에 보지 못했습니다."
        // 2.504.0 (261213-A111) 마침 음을 내고 결과를 읽음
        Eum.josaKkeut()
        val k = kkeut; kkeut = null
        main.postDelayed({ k?.invoke(m) }, 700)
    }

    fun wonMal(n: Int) = java.text.NumberFormat.getNumberInstance(java.util.Locale.KOREA).format(n) + "원"
    fun siganMal(s: String): String {
        val p = s.split(":"); if (p.size != 2) return s
        val h = p[0].toIntOrNull() ?: return s; val mi = p[1].toIntOrNull() ?: return s
        return "${h}시" + (if (mi > 0) " ${mi}분" else "")
    }

    /** 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 바라시는 시각(분) — 말씀하신 시각에서 가까운 편부터 */
    var baram: Int? = null
    fun siganBun(t: String): Int? {
        val z = t.replace(" ", "")
        val m = Regex("([0-9]{1,2})시(([0-9]{1,2})분)?").find(z) ?: return null
        var h = m.groupValues[1].toInt(); val mi = m.groupValues[3].toIntOrNull() ?: 0
        if (listOf("오후", "저녁", "밤").any { z.contains(it) } && h < 12) h += 12
        if (listOf("오전", "새벽", "아침").any { z.contains(it) } && h == 12) h = 0
        return h * 60 + mi
    }
    private fun bun(s: String): Int { val p = s.split(":"); return if (p.size == 2) (p[0].toIntOrNull() ?: 0) * 60 + (p[1].toIntOrNull() ?: 0) else 0 }
    /** 같은 비행기를 한 줄로(가장 싼 값) — 좌석 종류는 그 다음에 고르심 */
    fun pyeonMan(l: List<JosaPyeon>): List<JosaPyeon> {
        val o = l.sortedBy { it.won }.distinctBy { "${it.sigan} ${it.hoesa} ${it.pm}" }
        val b = baram ?: return o
        return o.sortedWith(compareBy<JosaPyeon> { kotlin.math.abs(bun(it.sigan) - b) }.thenBy { it.won })
    }
    fun seokJong(x: JosaPyeon): List<JosaPyeon> = gyeolgwa.filter { it.sigan == x.sigan && it.hoesa == x.hoesa && it.pm == x.pm }.sortedBy { it.won }.distinctBy { it.unim }
    /** 찾은 비행기를 고르는 화면으로 */
    fun pyeonPan() {
        if (boyeojun.isEmpty()) return
        val l = boyeojun
        YemaeDoumi.panYeolgi(YemaeDoumi.GoreugiPan("비행기", "${chul}에서 $dochak 가는 비행기를 골라 주십시오.",
            l.map { it.hoesa + (if (it.unhang.isEmpty()) "" else "(${it.unhang} 운항)") + " ${siganMal(it.sigan)}, ${wonMal(it.won)}부터" },
            true, { n -> majimakGoreun = l[n] to System.currentTimeMillis(); YemaeDoumi.pyeonYeolgi(l[n]) }, null))
    }

    /** 지금 좁힌 목록에서 다음 다섯을 읽음 */
    fun ilgeum(meori: String): String {
        if (boyeojun.isEmpty()) return meori + "그 조건에 맞는 편이 없습니다. 전체 다시라고 하시면 모두 다시 읽어 드립니다."
        val si = ilgeunSu
        if (si == 0) pyeonPan()
        val ggeut = minOf(si + 5, boyeojun.size)
        val hang = (si until ggeut).map { i ->
            val x = boyeojun[i]
            "${i + 1}번, ${x.hoesa}" + (if (x.unhang.isEmpty()) "" else "(${x.unhang} 운항)") + " ${siganMal(x.sigan)}, " + wonMal(x.won) + "부터" + (if (x.seok != null) ", ${x.seok}석" else "") + (if (x.hoesa in hoewonMan) ", 회원만 예매 가능" else "")
        }
        ilgeunSu = ggeut
        var m = meori + (if (si == 0) "자리가 남은 편이 ${boyeojun.size}개입니다. ${if (baram == null) "싼 순서로" else "말씀하신 시각에서 가까운 순서로"} " else "") + hang.joinToString(". ") + "."
        if (ggeut < boyeojun.size) m += " 더 들으시려면 더 알려 줘라고 하십시오."
        if (si == 0) m += " 오전만, 오후만, 대한항공만, 10만 원 아래처럼 좁히실 수 있고, 예매하실 편은 2번으로 예매해 줘, 또는 대한항공 10시 예매해 줘처럼 말씀해 주십시오."
        return m
    }
}
