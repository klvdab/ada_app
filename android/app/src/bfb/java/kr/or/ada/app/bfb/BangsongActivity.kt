// 2.8.0(빌드 261028-L12): 도움 요청 아래 「내 입장 번호」(넣기·지우기). 번호 카드 큐알·태그의 n·g 도 받음.
// LVD 방송(듣는 앱) — 첫 화면 (2.2.0판, 빌드 261018-L3, 방클, 이사장님 승인 「1」 — LVD 방송 정리안)
// 이사장님 뜻: 듣는 분께는 들을 것만. 방송 방식·공유기 같은 말은 어디에도 보이지 않게.
// 첫 화면 차례(2.2.0): 협회 로고와 이름 → 「지금 현장영상해설 듣기」(큰 단추, 커서, 행사장이면 현장 방송·아니면 인터넷 방송) → 상태 한 줄(바뀔 때만 알림)
//   → (인터넷 방송이 여럿이면 고르기) → TV해설방송 듣기 → 다시 듣기 → 「현장영상해설사 도움 요청」(행사장에서) → 새 판 → (처음 한 번) 저절로 들리게 하기 → 더 보기
// 더 보기 안: 방송 알림 받기, 인터넷 방송 목록(누리집), 그 밖에 들을 거리(TV방송·라디오방송), 저절로 듣기 켜고 끄기, 와이파이 저절로 붙기 다시 하기,
//   프로그램 말소리, 도움말, 새로고침, 업데이트, 판 정보.
// 행사장에 들어서면(행사장 와이파이에 붙으면) 앱을 열기만 해도 곧바로 들려줍니다. 뒤로 가기로 앱 밖에 나가지 않습니다.
// 2.5.0(빌드 261024-L7): 듣고 있는 인터넷 방송에 영상이 실려 있으면 상태 한 줄 아래에 「영상으로 보기」(BogiHwamyeon). 고르기 목록에도 영상이 있는 방송은 영상으로 보기 단추를 함께.
package kr.or.ada.app.bfb

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.text.InputType
import android.util.TypedValue
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityNodeInfo
import android.view.inputmethod.EditorInfo
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.util.Locale

class BangsongActivity : Activity() {

    companion object {
        const val PAN = "2.20.0"   // 2.20.0(261231-L31) 영상으로 보다가 송출 폰이 화질을 바꾸거나 소리만 보내 방을 새로 열면 「끝났습니다」 하지 않고 같은 방송의 새 방으로 따라감(영상이면 이어 보기, 소리만이면 소리로), 30초 넘게 끊긴 방은 아이폰처럼 끝난 것으로 보고 새 방을 찾음(새방클, 이사장님 승인 261231 23:40 「1」). 2.19.0(261217-L30) 소리 10% 줄이기(만지면 모든 소리 10%, 남은 말도 10%로 이어 말함)·첫 화면 TV 해설 방송 알림. 2.18.0(261216-L29) 알림장(새방클, 이사장님 승인 261216 「1」). 2.17.0(261216-L28) 영화해설(폰이 영화 소리를 듣고 해설을 맞춤, 마이크는 영화해설 화면에서만) 첫 화면에 더함. 방송 알림을 문자 대신 폰 알림으로 — 더 보기 「방송 알림 받기」를 켜 두면 앱을 닫아도 새로 열린 현장영상해설·TV해설방송을 알림(새방클, 이사장님 승인 261215 「1」). 2.16.0(261203-L27) 행사장 근처 저절로 연결 — LVD 송출 앱이 남긴 행사장 자리 150미터 안이면 「현장영상해설 방송 연결」을 누른 것처럼 붙음, 위치는 폰 안에서만(새방클, 이사장님 승인 261203 「지금 넣자」). 2.15.1(261203-L26) 261203 이사장님 시험 뒤 — 현장영상해설 방송 연결 단추 한 번으로 행사장 와이파이와 방송 연결(설정 앱으로 보내지 않음), TV방송으로도 돌아가기, 바뀌기·돌아가기 30초 안, 만지면 라디오·TV 소리 10퍼센트, 입장 번호는 그날만, 라디오 기록. 이전 2.15.0(261202-L25) 261202 앱을 켤 때 조용히(저절로 들은 것이면 대기 음악·되풀이 안내 없이 한 번만), 화면을 만지면 대기 소리 작게(새방클, 이사장님 승인 「1」). 2.14.1(261129-L24) 영상 화면 「연결이 약합니다」를 사실대로, 「잇다」를 「연결」로, 카메라를 못 쓸 때 「지금은 소리만」(새방클, 이사장님 승인 261129 「1」). 2.14.0(261128-L23) 첫 화면에 「TV방송 보기」 — 아이폰·웹과 같게(새방클, 이사장님 승인 261128 「1」). 2.13.1(261128-L22) 영상 묶음이 없으면 소리부터, 준비되면 저절로 영상 화면. 2.13.0(261126-L21) 첫 화면에 「라디오와 화면해설방송 듣기」·「아까 듣던 ○○ 다시 듣기」, 라디오를 듣다가 현장영상해설 방송이 열리면 앱 듣기로 돌아와 곧바로 들려 드림(새방클, 이사장님 지시 261126 「웹과 앱을 동일하게」). 2.12.1(261126-L20) 도움말에 짧은 주소 항목(새방클, 이사장님 승인 261126). 2.12.0(261123-L19) 해설 소리 따로 줄기를 들음 — 영상이 밀려도 해설은 안 끊김, 첫 화면에 지금 나가는 인터넷 방송 목록을 늘 두고 누르면 곧바로(영상은 영상 화면으로), 더 보기 인터넷 방송 목록도 첫 화면 목록으로(새방클, 이사장님 승인 261123 「1」). 2.11.3(261116-L18) 영상이 준비되면 영상 화면을 저절로 엶(새방클, 대표님 지시 261116). 2.11.2(261116-L17) 인터넷 방송이 짧은 끊김으로 8초 넘게 늦어지면 같은 방송에 다시 붙어 앞으로 당김(새방클, 대표님 지시 261116 「모든 기능 점검」). 2.11.1(261115-L16) 플 와이파이에 붙어 있어도 플에 송출이 10초 넘게 없고 인터넷 방송이 나가고 있으면 인터넷 방송을 들려 드리고, 행사장 해설이 시작되면 현장 방송으로 돌아감(새방클, 이사장님 승인 261115 「1」). 2.11.0(261105-L15) 대기 안내와 대기 음악. 2.10.0(261104-L14) 알림 소리에 끊기지 않게, 점검 듣기, 방해 금지 단추 / 2.9.0: 2.9.0(261104-L13) 플이 바쁠 때도 현장 방송을 놓치지 않게 3초까지 기다림 / 2.8.0: 2.8.0(261028-L12) 입장 번호와 행운권 추첨 — 첫 화면 「내 입장 번호」, 행사장에서 듣는 동안 번호를 알리고 당첨되면 진동·알림·말로(새방클, 이사장님 승인 2026-10-28 「1」). 2.7.0(261026-L11) 오푸스(시험) — 송출이 오푸스도 내보내면 저절로 오푸스로 듣고, 없으면 지금 방식(새방클, 이사장님 승인 2026-10-26). 2.6.1(261026-L10) 현장영상해설 소리 더 크게(보통·두 배·네 배, 새방클, 이사장님 지시 2026-10-26). 2.6.0(261025-L9) 한 번에 듣기 — 송출 앱이 만든 엔에프시 태그·큐알로 앱이 열리고 행사장 와이파이에 붙어 곧바로 들림(새방클, 이사장님 승인 2026-10-25). 2.5.1(261025-L8) 인터넷 없는 행사장 와이파이 붙잡기 — 모바일 데이터를 끄지 않아도 BYOD 방송이 연결됨(새방클, 이사장님 승인 2026-10-25). 2.5.0(261024-L7) 대조표 미진한 부분 고치기(새방송클, 이사장님 지시 2026-10-24) — 인터넷 방송 영상으로 보기(늦게 들어와도). 2.4.1(261023-L6) 이용 기록 — 듣기 상태가 바뀔 때마다 협회 서버에 남김(새방클, 이사장님 지시 2026-10-22). 2.4.0(261023-L5) 아이피타임 방식 BYOD 방송도 저절로 찾아 들음(와이파이 안에서 8080번 문을 연 LVD 송출 폰 찾기, 찾은 자리 기억), 도움말 두 항목(새방클, 이사장님 지시 2026-10-23). 2.3.0(261019-L4) 다시 듣기 내려받기를 앱 안에서(소리 mp3 두 가지·받아쓰기 글, 와이파이가 아니면 데이터 크기를 먼저 여쭘), 다시 듣기도 화면 잠가도 이어지고 전화 오면 멈춤, BYOD 방송 이름, 도움말 네 항목 더함(방클, 이사장님 결정 2026-10-19). 2.2.0(261018-L3) LVD 방송 정리 — 지금 현장영상해설 듣기 하나로(행사장이면 현장 방송, 아니면 인터넷 방송을 앱 안에서), TV해설방송 듣기·다시 듣기 첫 화면, 방송 알림 받기, 그 밖에 들을 거리(방클, 이사장님 승인 「1」). 2.1.0(261016-L2) 더 보기에 TV해설방송 듣기·TV방송·라디오방송, 「인터넷 생방송 듣기」로 이름 줄임, 앱 안 누리집 화면의 겹친 뒤로 감춤(방클, 이사장님 승인 「1」). 2.0.0(261015-L1) LVD 방송 첫 판(배프 웹 껍데기 1.2.1의 뒤를 이음) — 배프 웹 껍데기를 속까지 앱으로: 행사장 와이파이 저절로 붙기와 저절로 듣기, 도움 요청, 화면 잠가도 듣기, 통화 때 멈춤, 벗어나면 알림, 같은 폰 LVD 송출과 부딪치지 않기, 인터넷 생방송·다시 듣기, 도움말, 새 판 알림(방송클, 이사장님 승인 「1」)
        const val BILD = "261231-L31"
        const val BAEP = "https://lvd.ada.or.kr/bfblive/"
    }

    private object Saek {
        val bada = Color.parseColor("#12346E")
        val geul = Color.WHITE
        val norang = Color.parseColor("#FFCC00")
        val geom = Color.parseColor("#111111")
        val yeonhan = Color.parseColor("#DCE6F5")
    }

    private val h = Handler(Looper.getMainLooper())
    private lateinit var ttung: ScrollView
    private lateinit var mom: LinearLayout
    private lateinit var deutDanchu: Button
    private lateinit var sangtae: TextView
    private lateinit var yocheongAn: LinearLayout
    private lateinit var deoDanchu: Button
    private lateinit var deoAn: LinearLayout
    private lateinit var keugiDanchu: Button   // 2.6.1
    // 2.11.0 (261105-L15) 웹 듣기 화면과 맞춤 — 해설 고르기, 만족도
    private lateinit var galAn: LinearLayout
    private lateinit var mjAn: LinearLayout
    private lateinit var mjQGeul: TextView
    private lateinit var mjAl: TextView
    private lateinit var mjKan: EditText
    private val mjDanchu = ArrayList<Button>()
    private var boyeojunGal = ""
    private var mjBon = -2
    private var mjGol = 0
    private lateinit var gorgiAn: LinearLayout   // 2.2.0 인터넷 방송 고르기
    private lateinit var gitaAn: LinearLayout    // 2.2.0 그 밖에 들을 거리
    private var boyeojunGorgi = ""
    // 2.19.0 지금 나가는 TV 해설 방송(제목은 「채널 — 방송 제목」)과 그 묶음 자리
    @Volatile private var tvMok: List<Deut.InteonetBang> = emptyList()
    private lateinit var tvAn: LinearLayout
    @Volatile private var jigeumMok: List<Deut.InteonetBang> = emptyList()   // 2.13.0 (261123 새방클, 이사장님 승인 「1」) 듣기를 켜지 않아도 늘 보이는 지금 나가는 인터넷 방송
    private var mokBatneunJung = false
    private var mokCheot = true
    private lateinit var bogiDanchu: Button      // 2.5.0 영상으로 보기
    private var boyeojunBogi = ""
    private var jeoljeoloBon = ""   // 2.11.3 영상 화면을 저절로 연 방송(같은 방송에서는 한 번만)
    private var apeul = false       // 2.11.3 이 화면이 앞에 있는가
    private var malsoriDanchu: Button? = null
    private var jeoljeoloDanchu: Button? = null
    private var radioMeomDanchu: Button? = null   // 2.15.0
    private var radioDoraDanchu: Button? = null   // 2.15.0
    private lateinit var beonhoDanchu: Button      // 2.8.0 내 입장 번호
    private lateinit var beonhoAn: LinearLayout

    private var tts: TextToSpeech? = null
    private var ttsDoem = false
    private var doumalYeollim = false
    private var boyeojunGeul = ""
    private var salpimJung = false

    private val pref by lazy { getSharedPreferences("lvd_bangsong", Context.MODE_PRIVATE) }
    private val malsoriOn get() = pref.getBoolean("malsori", true)
    private val jeoljeoloOn get() = pref.getBoolean("jeoljeolo_deutgi", true)

    private val gwan: () -> Unit = { h.post { sangtaeGochigi() } }
    private val tik = object : Runnable {
        override fun run() {
            // 앱이 열려 있는 동안 3초마다 — 행사장에 들어섰는데 듣기가 꺼져 있으면 저절로 켬
            if (!Deut.kyeojim && jeoljeoloOn && !salpimJung && !doumalYeollim) hyeonjangSalpigi(false)
            if (apeul && !doumalYeollim) mokBatgi()   // 2.13.0 지금 나가는 인터넷 방송 목록을 늘 새로
            if (apeul && !doumalYeollim && jeoljeoloOn && !Deut.sonMeomchum) Geuncheo.salpigi(this@BangsongActivity, false) { geuncheoButgi() }   // 2.16.0 행사장 근처면 저절로 연결(30초에 한 번)
            h.postDelayed(this, 3000)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Girok.sijak(applicationContext)   // 2.4.1 이용 기록
        BangsongAllim.sijak(applicationContext)   // 2.17.0 방송 알림(켜져 있으면 일꾼을 다시 맡김)
        title = "LVD 방송"
        window.statusBarColor = Saek.bada
        window.navigationBarColor = Saek.bada
        ttung = ScrollView(this).apply { setBackgroundColor(Saek.bada); isFillViewport = true }
        ttung.accessibilityDelegate = object : android.view.View.AccessibilityDelegate() {   // 2.16.0 톡백으로 화면을 만지면 대기 음악·안내를 6초 동안 아주 작게
            override fun onRequestSendAccessibilityEvent(host: android.view.ViewGroup, child: android.view.View, event: android.view.accessibility.AccessibilityEvent): Boolean {
                if (event.eventType == android.view.accessibility.AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUSED) { Deut.manjimTtae = System.currentTimeMillis(); kr.or.ada.app.SoriJurim.manjim(minOf(7.0, 0.8 + (event.text.joinToString("").length + (event.contentDescription?.length ?: 0)) * 0.075) + 2) }   // 2.19.0 (261217) 모든 앱 같은 10% 잣대
                return super.onRequestSendAccessibilityEvent(host, child, event)
            }
        }
        mom = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(20), dp(24), dp(20), dp(28)) }
        ttung.addView(mom, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        setContentView(ttung)
        tts = TextToSpeech(this) { st -> if (st == TextToSpeech.SUCCESS) { tts?.language = Locale.KOREAN; ttsDoem = true } }
        Deut.mal = { m -> h.post { allim(m) } }
        cheotHwamyeon()
        Ollim.malhagi = { m -> allim(m) }
        Ollim.makgi = null
        Ollim.byeonhwa = { if (!doumalYeollim) cheotHwamyeon() }
        Ollim.sijak(this)
        kr.or.ada.app.Allimjang.sijak(this, "bfb", "LVD 방송", Ollim.JULI) { Ollim.seoljeongNureum(it) }   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        Ollim.intentBoda(this, intent)
        if (intent?.getBooleanExtra("baro_deutgi", false) == true) DeutService.kyeogi(this)
        hanbeonBoda(intent)   // 2.6.0
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        Ollim.intentBoda(this, intent)
        if (intent.getBooleanExtra("baro_deutgi", false)) DeutService.kyeogi(this)
        hanbeonBoda(intent)   // 2.6.0
    }

    /** 2.6.1 (261026-L10, 새방클, 이사장님 지시 2026-10-26 「소리가 너무 작아 현장에서 사용이 불가」) 현장영상해설 소리 더 크게 — 보통·두 배·네 배를 차례로, 기억함 */
    private fun keugiIreum(k: Int) = when (k) { 2 -> "두 배"; 4 -> "네 배"; else -> "보통" }
    private lateinit var jeomgeomDanchu: Button   // 2.10.0
    private fun keugiMal() = "현장영상해설 소리 더 크게: 지금 " + keugiIreum(pref.getInt("deo_keuge", 1)) + ". 누르면 바꿉니다"
    private fun keugiBakkugi() {
        val sae = when (pref.getInt("deo_keuge", 1)) { 1 -> 2; 2 -> 4; else -> 1 }
        pref.edit().putInt("deo_keuge", sae).apply()
        Deut.keugi = sae
        keugiDanchu.text = keugiMal()
        val t = "현장영상해설 소리를 " + keugiIreum(sae) + (if (sae == 1) "로 들려 드립니다." else "로 키워 들려 드립니다. 너무 크면 다시 누르십시오.")
        keugiDanchu.announceForAccessibility(t); allim(t)
    }

    /** 2.6.0 (261025-L9) 한 번에 듣기 — 엔에프시 태그나 큐알(lvdbangsong://deut?w=…&p=…)로 열리면 그 와이파이에 붙고 곧바로 듣기 */
    private var hanbeonBon = ""
    private fun hanbeonBoda(i: Intent?) {
        val u = i?.data ?: return
        if (u.scheme != "lvdbangsong") return
        val k = u.toString()
        if (k == hanbeonBon && Deut.kyeojim) return   // 화면이 다시 그려질 때 같은 것을 되풀이하지 않음
        hanbeonBon = k
        val w = (u.getQueryParameter("w") ?: "").trim()
        val p = u.getQueryParameter("p") ?: ""
        // 2.8.0 번호 카드 큐알·태그에 입장 번호(n)와 구역(g)이 실려 오면 그 번호로 정함
        Chucheom.dadeum(u.getQueryParameter("n") ?: "")?.let { bn -> if (bn.isNotEmpty()) { Chucheom.dugi(this, bn, u.getQueryParameter("g") ?: ""); if (::beonhoDanchu.isInitialized) beonhoDanchu.text = Chucheom.danchuMal(this) } }
        val m = Hyeonjang.hanbeonBuchigi(this, w, p)
        try { Girok.namgi("hanbeon", mapOf("w" to w)) } catch (_: Exception) { }
        allim(if (m.isNotEmpty()) m else "현장영상해설을 찾아 들려 드립니다.")
        Deut.sonMeomchum = false
        if (!Deut.kyeojim) DeutService.kyeogi(this)
    }

    override fun onResume() {
        super.onResume()
        apeul = true
        // 2.13.0 라디오 화면에서 「현장영상해설 방송이 열렸다」고 돌아오면 곧바로 해설 듣기
        if (WebHwamyeon.haeseolYeollim) {
            WebHwamyeon.haeseolYeollim = false
            if (WebHwamyeon.akkaId.isNotEmpty()) {
                pref.edit().putString("akka_id", WebHwamyeon.akkaId).putString("akka_nm", WebHwamyeon.akkaNm).putString("akka_jong", WebHwamyeon.akkaJong).apply()
                AppRadio.haeseolRoBakkwim(this, WebHwamyeon.akkaId, WebHwamyeon.akkaNm, WebHwamyeon.akkaJong)   // 2.15.1 해설이 끝나면 보던 TV·라디오로 돌아가게
            }
            if (!Deut.kyeojim) { Deut.sonMeomchum = false; DeutService.kyeogi(this); allim("현장영상해설 방송이 열렸습니다. 해설 방송을 들려 드립니다.") }
        }
        // 2.15.1 해설이 끝나 TV로 돌아갈 때 — 첫 화면이 앞에 있으면 곧바로 그 채널 화면, 뒤에 있는 동안 끝났으면 지금 엶
        AppRadio.tvDoragal = { id, _ -> h.post { tvYeolgi(id) } }
        if (AppRadio.tvDoragalId.isNotEmpty()) { val id = AppRadio.tvDoragalId; AppRadio.tvDoragalId = ""; h.postDelayed({ tvYeolgi(id) }, 800L) }
        akkaGochigi()
        Deut.gwanchal.add(gwan)
        AppRadio.gwanchal.add(gwan)   // 2.15.0
        sangtaeGochigi()
        if (jeoljeoloOn && !Deut.sonMeomchum) Geuncheo.salpigi(this, true) { geuncheoButgi() }   // 2.16.0 앱을 열면 곧바로 행사장 근처인지 봄
        h.post(tik)
        Ollim.dorawatda(this)
    }

    override fun onPause() {
        apeul = false
        AppRadio.tvDoragal = null   // 2.15.1
        Deut.gwanchal.remove(gwan)
        AppRadio.gwanchal.remove(gwan)   // 2.15.0
        h.removeCallbacks(tik)
        super.onPause()
    }

    override fun onDestroy() {
        try { tts?.shutdown() } catch (_: Exception) { }
        Deut.mal = null
        Ollim.byeonhwa = null; Ollim.malhagi = null
        super.onDestroy()
    }

    // ───── 꾸밈 ─────
    private fun dp(v: Int): Int = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    private fun danchu(geul: String, keun: Boolean = false, norang: Boolean = false, f: () -> Unit): Button {
        val b = Button(this)
        b.text = geul
        b.isAllCaps = false
        b.setTextSize(TypedValue.COMPLEX_UNIT_SP, if (keun) 28f else 20f)
        b.typeface = Typeface.DEFAULT_BOLD
        b.setTextColor(if (norang) Saek.geom else Saek.bada)
        b.background = GradientDrawable().apply {
            cornerRadius = dp(16).toFloat()
            setColor(if (norang) Saek.norang else Saek.geul)
            setStroke(dp(3), if (norang) Saek.geom else Saek.norang)
        }
        val p = if (keun) dp(34) else dp(18)
        b.setPadding(dp(16), p, dp(16), p)
        b.minHeight = dp(if (keun) 140 else 64)
        b.setOnClickListener { f() }
        val lp = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        lp.topMargin = dp(12); lp.bottomMargin = dp(6)
        b.layoutParams = lp
        return b
    }

    private fun geul(t: String, keugi: Float = 20f, gulgeum: Boolean = false): TextView {
        val v = TextView(this)
        v.text = t
        v.setTextColor(Saek.geul)
        v.setTextSize(TypedValue.COMPLEX_UNIT_SP, keugi)
        v.setLineSpacing(0f, 1.35f)
        if (gulgeum) v.typeface = Typeface.DEFAULT_BOLD
        val lp = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        lp.topMargin = dp(10)
        v.layoutParams = lp
        return v
    }

    private fun gyeorugi(v: View) {
        h.postDelayed({
            v.requestFocus()
            v.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
            v.requestRectangleOnScreen(android.graphics.Rect(0, 0, v.width, v.height))
        }, 250)
    }

    /** 한 번 알릴 말 — 프로그램 말소리가 켜져 있으면 말로, 아니면 낭독기에 */
    private fun allim(t: String) {
        if (malsoriOn && ttsDoem) { try { kr.or.ada.app.SoriJurim.malhagi(tts, t, "lvd") } catch (_: Exception) { } }   // 2.19.0 만지면 남은 말을 10%로
        else if (::mom.isInitialized) mom.announceForAccessibility(t)
    }

    // ───── 첫 화면 ─────
    private fun cheotHwamyeon() {
        doumalYeollim = false
        mom.removeAllViews()
        mom.addView(HyeophoeLogo.meori(this, "LVD 방송"))
        deutDanchu = danchu("지금 현장영상해설 듣기", keun = true, norang = true) { deutDanchuNullim() }
        mom.addView(deutDanchu)
        sangtae = geul("", 22f, true)
        sangtae.accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_NONE   // 바뀔 때 한 번은 allim 이 맡음
        mom.addView(sangtae)
        // 2.15.1 (261203-L26, 이사장님 지시 261203 「한 번 누르면 와이파이 잡고 방송 연결해 주고」) 행사장 와이파이와 방송을 한 번에 — 설정 앱으로 보내지 않음
        mom.addView(danchu("현장영상해설 방송 연결 (행사장 와이파이)") { hyeonjangYeongyeol() })
        galAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; visibility = View.GONE }   // 2.11.0
        mom.addView(galAn)
        boyeojunGal = ""
        mjAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; visibility = View.GONE }
        mjQGeul = geul("", 22f, true)
        mjAn.addView(mjQGeul)
        mjDanchu.clear()
        for ((p, nm) in listOf(5 to "매우 좋음 5", 4 to "좋음 4", 3 to "보통 3", 2 to "아쉬움 2", 1 to "매우 아쉬움 1")) {
            val b = danchu(nm) { mjGoreum(p, nm) }
            mjDanchu.add(b); mjAn.addView(b)
        }
        mjKan = EditText(this).apply {
            hint = "한마디 (적지 않으셔도 됩니다)"
            setHintTextColor(Saek.yeonhan); setTextColor(Saek.geul)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            filters = arrayOf(android.text.InputFilter.LengthFilter(100))
            contentDescription = "한마디. 적지 않으셔도 됩니다"
        }
        mjAn.addView(mjKan)
        mjAn.addView(danchu("보내기") { mjBonaegi() })
        mjAl = geul("", 20f)
        mjAl.accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        mjAn.addView(mjAl)
        mjBon = -2
        mom.addView(mjAn)
        bogiDanchu = danchu("영상으로 보기") { Deut.bogiBang?.let { bogiYeolgi(it) } }   // 2.5.0 — 듣는 방송에 영상이 있을 때만 보임
        bogiDanchu.visibility = View.GONE
        boyeojunBogi = ""
        mom.addView(bogiDanchu)
        gorgiAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }   // 2.2.0
        mom.addView(gorgiAn)
        boyeojunGorgi = ""
        // 2.19.0 (261217 새방클, 이사장님 승인 「네. 모두 승인」) 지금 TV 해설 방송이 있으면 첫 화면에 알리고, 누르면 고르는 단계 없이 곧바로 해설
        tvAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        mom.addView(tvAn)
        mom.addView(danchu("TV해설방송 듣기") { webYeolgi("TV해설방송 듣기", "https://lvd.ada.or.kr/lvds/haeseol_deutgi.html") })
        // 2.13.0 (261126 새방클, 이사장님 지시 「웹과 앱을 동일하게」) 라디오와 화면해설방송 — 웹과 같은 화면. 앱 듣기와 소리가 겹치지 않게 먼저 멈춤
        mom.addView(danchu("라디오와 화면해설방송 듣기") { radioYeolgi("") })
        radioMeomDanchu = danchu("") { AppRadio.meomchum(this); allim("라디오를 멈추었습니다.") }   // 2.15.0 앱이 트는 라디오 멈추기
        radioMeomDanchu?.visibility = View.GONE
        mom.addView(radioMeomDanchu)
        mom.addView(danchu("TV방송 보기") { tvYeolgi("") })   // 2.14.0 (261128 새방클, 이사장님 승인 「1」) 첫 화면에도 TV방송 — 아이폰·웹과 같게
        val ak = danchu("아까 듣던 방송 다시 듣기") { val id = pref.getString("akka_id", "") ?: ""; if (pref.getString("akka_jong", "radio") == "tv") tvYeolgi(id) else radioYeolgi(id) }
        ak.visibility = View.GONE
        akkaDanchu = ak
        mom.addView(ak)   // 2.2.0 첫 화면으로
        mom.addView(danchu("다시 듣기") { webYeolgi("다시 듣기", BAEP + "dasi.html") })   // 2.2.0 첫 화면으로
        mom.addView(danchu("영화해설 (영화 소리에 맞춰 해설 듣기)") { webYeolgi("영화해설", "https://lvd.ada.or.kr/jeom/yeonghwa/index.html") })   // 2.17.0 (261216 새방클, 이사장님 지시) 영화해설

        mom.addView(danchu("현장영상해설사 도움 요청 (행사장에서)") { yocheongPyeolchigi() })
        yocheongAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; visibility = View.GONE }
        yocheongAn.addView(danchu("도와주세요 (현장영상해설사가 찾아갑니다)") { yocheongBonaegi("dowum") })
        yocheongAn.addView(danchu("소리가 끊겨요") { yocheongBonaegi("kkeunkim") })
        yocheongAn.addView(danchu("궁금한 것이 있어요") { yocheongBonaegi("gungeum") })
        mom.addView(yocheongAn)

        // 2.8.0 (261028-L12, 새방클, 이사장님 승인 2026-10-28 「1」) 입장 번호와 행운권 추첨 — 행사장에서 듣는 동안 번호를 알리고, 당첨되면 진동·알림·말로
        beonhoDanchu = danchu(Chucheom.danchuMal(this)) { beonhoPyeolchigi() }
        mom.addView(beonhoDanchu)
        beonhoAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; visibility = View.GONE }
        val beonhoCan = EditText(this).apply {
            hint = "입장 번호 (숫자만, 넣고 엔터)"
            setHintTextColor(Saek.yeonhan)
            setTextColor(Saek.geul)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
            inputType = InputType.TYPE_CLASS_NUMBER
            imeOptions = EditorInfo.IME_ACTION_DONE
            filters = arrayOf(android.text.InputFilter.LengthFilter(4))
            contentDescription = "입장 번호. 번호 카드나 안내받은 번호를 숫자로 넣고 엔터"
            tag = "beonhoCan"
        }
        beonhoCan.setOnEditorActionListener { v, _, _ -> beonhoDugi(v.text.toString()); true }
        beonhoAn.addView(beonhoCan)
        beonhoAn.addView(danchu("이 번호로 정하기") { beonhoDugi(beonhoCan.text.toString()) })
        beonhoAn.addView(danchu("입장 번호 지우기") { beonhoDugi("") })
        mom.addView(beonhoAn)

        Ollim.julMal(this)?.let { m -> mom.addView(danchu(m) { Ollim.olligi(this) }) }   // 새 판이 있을 때만

        if (!Hyeonjang.deungrokDoem(this)) {   // 처음 한 번 — 안내와 단추를 한 자리에
            mom.addView(danchu("행사장에 들어서면 저절로 들리게 하기 (처음 한 번 허락)") { cheoeumHeorak() })
        }

        deoDanchu = danchu("더 보기") { deoBogi(deoAn.visibility != View.VISIBLE) }
        mom.addView(deoDanchu)
        deoAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; visibility = View.GONE }
        allimDanchu = danchu(allimMal()) { allimBakkugi() }   // 2.17.0 방송 알림 — 문자 대신 폰 알림(이사장님 승인 261215 「1」)
        deoAn.addView(allimDanchu)
        deoAn.addView(danchu("인터넷 방송 목록") { mokBatgi { n ->   // 2.13.0 누리집 화면을 띄우지 않고 첫 화면 목록으로(두 소리가 부딪혀 멈추던 것 고침)
            if (deoAn.visibility == View.VISIBLE) deoBogi(false)
            allim(if (n == 0) "지금 나가는 인터넷 방송이 없습니다. 방송이 열리면 첫 화면 목록에 저절로 나옵니다." else "지금 나가는 인터넷 방송이 " + n + "개 있습니다. 첫 화면 목록에서 누르시면 곧바로 나옵니다.")
            if (n > 0) h.postDelayed({ gyeorugi(gorgiAn.getChildAt(0)) }, 500)
        } })
        gitaAn = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; visibility = View.GONE }   // 2.2.0 그 밖에 들을 거리
        var gitaDanchu: Button? = null
        gitaDanchu = danchu("그 밖에 들을 거리 — TV방송과 라디오방송") {
            val yeol = gitaAn.visibility != View.VISIBLE
            gitaAn.visibility = if (yeol) View.VISIBLE else View.GONE
            gitaDanchu?.text = if (yeol) "그 밖에 들을 거리 접기" else "그 밖에 들을 거리 — TV방송과 라디오방송"
            if (yeol) gyeorugi(gitaAn.getChildAt(0))
        }
        deoAn.addView(gitaDanchu)
        gitaAn.addView(danchu("TV방송") { webYeolgi("TV방송", BAEP + "chae.html?kind=tv") })
        gitaAn.addView(danchu("라디오방송") { webYeolgi("라디오방송", BAEP + "chae.html?kind=radio") })
        deoAn.addView(gitaAn)
        radioDoraDanchu = danchu(radioDoraMal()) {   // 2.15.0 해설이 끝나면 듣던 라디오로 돌아가기
            AppRadio.doragagiBakkugi(this, !AppRadio.doragagi(this))
            radioDoraDanchu?.text = radioDoraMal()
            allim(if (AppRadio.doragagi(this)) "해설 방송이 끝나면 듣던 라디오로 돌아갑니다." else "해설 방송이 끝나도 라디오로 돌아가지 않습니다.")
        }
        deoAn.addView(radioDoraDanchu)
        jeoljeoloDanchu = danchu(jeoljeoloMal()) { jeoljeoloBakkugi() }
        deoAn.addView(jeoljeoloDanchu)
        keugiDanchu = danchu(keugiMal()) { keugiBakkugi() }   // 2.6.1 소리 더 크게
        deoAn.addView(keugiDanchu)
        deoAn.addView(danchu("해설 소리 크게") { kgBakkugi(true, 1) })   // 2.11.0 소리 크기 나누어 조절
        deoAn.addView(danchu("해설 소리 작게") { kgBakkugi(true, -1) })
        deoAn.addView(danchu("대기 음악과 안내 크게") { kgBakkugi(false, 1) })
        deoAn.addView(danchu("대기 음악과 안내 작게") { kgBakkugi(false, -1) })
        // 2.10.0 (261104-L14) 점검 듣기(직원용), 방해 금지
        jeomgeomDanchu = danchu("점검 듣기(직원용): 꺼짐. 누르면 켭니다") {
            Deut.jeomgeom = !Deut.jeomgeom
            jeomgeomDanchu.text = if (Deut.jeomgeom) "점검 듣기(직원용): 켜짐. 누르면 끕니다" else "점검 듣기(직원용): 꺼짐. 누르면 켭니다"
            if (Deut.kyeojim) { DeutService.kkeugi(this); h.postDelayed({ Deut.sonMeomchum = false; DeutService.kyeogi(this) }, 700) }
            allim(if (Deut.jeomgeom) "점검 듣기를 켰습니다. 송출 시작 전 해설 소리가 들립니다." else "점검 듣기를 껐습니다.")
        }
        deoAn.addView(jeomgeomDanchu)
        deoAn.addView(danchu("방해 금지 켜고 끄기(알림 소리 없애기)") {
            val nm = getSystemService(android.app.NotificationManager::class.java)
            if (!nm.isNotificationPolicyAccessGranted) {
                allim("이 앱에 방해 금지 허락을 주셔야 합니다. 설정 화면에서 LVD 방송을 켜 주십시오.")
                try { startActivity(Intent(android.provider.Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)) } catch (_: Exception) { }
            } else {
                val kyeojim = nm.currentInterruptionFilter != android.app.NotificationManager.INTERRUPTION_FILTER_ALL
                nm.setInterruptionFilter(if (kyeojim) android.app.NotificationManager.INTERRUPTION_FILTER_ALL else android.app.NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                allim(if (kyeojim) "방해 금지를 껐습니다." else "방해 금지를 켰습니다. 듣기가 끝나면 다시 눌러 꺼 주십시오.")
            }
        })
        deoAn.addView(danchu("행사장 와이파이 저절로 붙기 다시 하기") { cheoeumHeorak() })
        malsoriDanchu = danchu(if (malsoriOn) "프로그램 말소리 끄기" else "프로그램 말소리 켜기") { malsoriBakkugi() }
        deoAn.addView(malsoriDanchu)
        deoAn.addView(danchu("도움말") { doumalHwamyeon() })
        deoAn.addView(danchu("새로고침") { saerogochim() })
        deoAn.addView(danchu(Ollim.seoljeongMal(this)) { Ollim.seoljeongNureum(this) })
        deoAn.addView(danchu("알림장 다시 보기 — 이번 판 인사와 바뀐 것 듣기") { kr.or.ada.app.Allimjang.dasiBogi(this) })   // 261216-AJ1 알림장 다시 보기(새방클)
        deoAn.addView(geul("LVD 방송 " + PAN + "판, 빌드 " + BILD + ". 사단법인 한국시각장애인현장영상해설협회", 16f).apply { setTextColor(Saek.yeonhan) })
        mom.addView(deoAn)

        boyeojunGeul = ""
        sangtaeGochigi()
        gyeorugi(deutDanchu)
    }

    private fun deoBogi(yeolgi: Boolean) {
        deoAn.visibility = if (yeolgi) View.VISIBLE else View.GONE
        deoDanchu.text = if (yeolgi) "더 보기 접기" else "더 보기"
        if (yeolgi) gyeorugi(deoAn.getChildAt(0))
    }

    // ───── 2.11.0 (261105-L15, 새방클, 이사장님 승인 2026-11-05) 웹 듣기 화면과 맞춤 ─────
    private fun kgBakkugi(hae: Boolean, d: Int) {
        val t: String
        if (hae) {
            val n = (Deut.kgH + d).coerceIn(1, 10)
            t = if (n == Deut.kgH) "해설 소리는 이미 가장 " + (if (d > 0) "큰 " else "작은 ") + n + "단계입니다." else "해설 소리 크기 " + n + "단계입니다. (10단계까지, 처음은 8단계)"
            Deut.kgH = n; pref.edit().putInt("kg_h", n).apply()
        } else {
            val n = (Deut.kgM + d).coerceIn(0, 10)
            t = if (n == Deut.kgM) (if (n == 0) "대기 음악과 안내는 이미 꺼져 있습니다." else "대기 음악과 안내는 이미 가장 큰 " + n + "단계입니다.")
                else if (n == 0) "대기 음악과 안내를 껐습니다. 0단계입니다." else "대기 음악과 안내 크기 " + n + "단계입니다. (10단계까지, 처음은 8단계)"
            Deut.kgM = n; pref.edit().putInt("kg_m", n).apply()
        }
        allim(t)
    }

    private fun galGochigi() {
        val on = Deut.galMok.filter { it.on }
        val ki = if (on.size >= 2) on.joinToString("|") { it.n.toString() + it.nm } + "/" + Deut.gal else ""
        if (ki == boyeojunGal) return
        boyeojunGal = ki
        galAn.removeAllViews()
        galAn.visibility = if (ki.isEmpty()) View.GONE else View.VISIBLE
        for (g in on) galAn.addView(danchu(g.nm + (if (g.n == Deut.gal) " — 듣는 중" else "")) {
            if (g.n != Deut.gal) {
                Deut.gal = g.n; pref.edit().putInt("gal", g.n).apply()
                Thread { try { Deut.kkeunki?.invoke() } catch (_: Exception) { } }.start()
                galGochigi(); allim(g.nm + "을 듣습니다.")
            }
        })
    }

    private fun mjGochigi() {
        val q = Deut.mjQ; val sq = Deut.mjSeq
        if (q.isEmpty() || pref.getString("mj_dap", "") == sq.toString() + "|" + q) { mjAn.visibility = View.GONE; return }
        if (sq == mjBon) return
        mjBon = sq; mjGol = 0
        mjKan.setText(""); mjAl.text = ""
        mjQGeul.text = "만족도 물음: " + q
        mjAn.visibility = View.VISIBLE
        allim("만족도를 여쭙니다. 점수를 고르고 보내기를 누르십시오. 물음: " + q)
        gyeorugi(mjQGeul)
    }

    private fun mjGoreum(p: Int, nm: String) { mjGol = p; mjAl.text = nm + "점을 골랐습니다. 한마디를 적으시거나 바로 보내기를 누르십시오." }

    private fun mjBonaegi() {
        if (mjGol == 0) { mjAl.text = "점수를 먼저 골라 주십시오."; return }
        val kiy = Deut.mjSeq.toString() + "|" + Deut.mjQ
        val p = mjGol
        val t = java.net.URLEncoder.encode(mjKan.text.toString().trim().take(100), "UTF-8")
        mjAl.text = "보내고 있습니다."
        val app = applicationContext
        Thread {
            val d = Hyeonjang.mutgi(app, "/manjok?i=" + Chucheom.jid(app) + "&n=" + Chucheom.beonho(app) + "&p=" + p + "&t=" + t + "&z=" + System.currentTimeMillis(), 3000)
            val ok = d != null && d.contains("\"ok\":true")
            runOnUiThread {
                if (ok) { pref.edit().putString("mj_dap", kiy).apply(); mjAl.text = "보냈습니다. 고맙습니다."; h.postDelayed({ mjGochigi() }, 3000) }
                else mjAl.text = "보내지 못했습니다. 다시 눌러 주십시오."
            }
        }.start()
    }

    private fun sangtaeGochigi() {
        radioMeomDanchu?.let { b ->   // 2.15.0 앱 라디오 듣는 중이면 첫 화면에 멈춤 단추
            if (AppRadio.jigeumId.isNotEmpty()) { b.text = "지금 " + AppRadio.jigeumIreum + " 듣는 중 — 누르면 라디오 멈춤"; b.visibility = View.VISIBLE } else b.visibility = View.GONE
        }
        if (doumalYeollim || !::sangtae.isInitialized) return
        galGochigi(); mjGochigi()   // 2.11.0
        akkaGochigi()   // 2.13.0
        deutDanchu.text = if (Deut.kyeojim) "듣기 멈추기" else "지금 현장영상해설 듣기"
        val t = Deut.sangtae
        if (t != boyeojunGeul) { sangtae.text = t; boyeojunGeul = t }
        if (::beonhoDanchu.isInitialized) { val bm = Chucheom.danchuMal(this); if (beonhoDanchu.text.toString() != bm) beonhoDanchu.text = bm }   // 자동 입장 번호가 매겨지면 단추 글도
        // 2.5.0 영상으로 보기 — 듣는 인터넷 방송이 바뀔 때만 고침
        val bb = Deut.bogiBang
        val bk = bb?.sid ?: ""
        if (::bogiDanchu.isInitialized && bk != boyeojunBogi) {
            boyeojunBogi = bk
            if (bb == null) bogiDanchu.visibility = View.GONE
            else {
                bogiDanchu.text = "영상으로 보기" + (if (bb.jemok.isEmpty()) "" else " — " + bb.jemok)
                bogiDanchu.visibility = View.VISIBLE
                // 2.11.3 (261116-L18, 새방클, 대표님 지시 261116 「이용자는 다 기억하지 못하니 손이 덜 가게」) 영상이 함께 나가는 방송이면
                // 「영상으로 보기」를 누르지 않아도 영상 화면을 엶. 같은 방송에서는 한 번만(닫고 나오시면 다시 열지 않음). 열기 1.5초 전에 먼저 알림
                if (bk != jeoljeoloBon && apeul && !doumalYeollim && !Deut.bogiJung) {
                    jeoljeoloBon = bk
                    allim("영상 화면을 엽니다.")
                    h.postDelayed({
                        val b2 = Deut.bogiBang
                        if (apeul && !doumalYeollim && !Deut.bogiJung && b2 != null && b2.sid == bk) bogiYeolgi(b2)
                    }, 1500)
                }
            }
        }
        // 2.13.0 (261123 새방클, 이사장님 승인 「1」) 지금 나가는 인터넷 방송 — 듣기를 켜지 않아도 늘 보이고, 누르면 곧바로(영상이 있으면 영상 화면으로)
        //   목록·듣는 방송이 바뀔 때만 다시 그림(낭독기 방해 막기)
        val g = if (jigeumMok.isNotEmpty()) jigeumMok else Deut.gorgi
        val ds = if (Deut.kyeojim) Deut.deunneunSid else ""
        val gk = g.joinToString(",") { it.sid + (if (it.yeongsang) "v" else "") } + "|" + ds
        if (::gorgiAn.isInitialized && gk != boyeojunGorgi) {
            boyeojunGorgi = gk
            gorgiAn.removeAllViews()
            if (g.isNotEmpty()) gorgiAn.addView(geul("지금 나가는 인터넷 방송 " + g.size + "개 — 누르시면 곧바로 나옵니다", 20f, true))
            for (b in g) {
                val ireum = (if (b.jemok.isEmpty()) "제목 없는 방송" else b.jemok) + (if (b.who.isEmpty()) "" else ", 현장영상해설사 " + b.who) + ", " + maxOf(1, b.cho / 60) + "분째"
                val dwi = if (b.sid == ds) " — 듣는 중" + (if (b.yeongsang) ". 누르면 영상 화면" else "") else if (b.yeongsang) " — 누르면 영상과 함께" else " — 누르면 듣기"
                gorgiAn.addView(danchu(ireum + dwi) { mokGoreum(b) })
            }
        }
    }

    /** 2.13.0 지금 나가는 인터넷 방송 목록 받기 — 새 방송이 생기면 한 번만 알림(듣는 중이 아닐 때) */
    private fun mokBatgi(kkeut: ((Int) -> Unit)? = null) {
        if (mokBatneunJung && kkeut == null) return
        mokBatneunJung = true
        Thread {
            var l: List<Deut.InteonetBang>? = null
            var tl: List<Deut.InteonetBang>? = null
            try {
                val k = java.net.URL(Deut.JUNGYE + "/moklok").openConnection() as java.net.HttpURLConnection
                k.connectTimeout = 6000; k.readTimeout = 8000; k.useCaches = false
                k.setRequestProperty("User-Agent", "Mozilla/5.0 (Android) LVDbangsong")
                val t = if (k.responseCode == 200) k.inputStream.bufferedReader().readText() else null
                k.disconnect()
                val a = t?.let { org.json.JSONObject(it).optJSONArray("rows") }
                if (a != null) {
                    val m = mutableListOf<Deut.InteonetBang>(); val sb = Deut.soriBang.toMutableSet(); val tm = mutableListOf<Deut.InteonetBang>()
                    for (i in 0 until a.length()) {
                        val o = a.optJSONObject(i) ?: continue
                        if (o.optString("jong") == "tv" && o.optString("sid").isNotEmpty() && o.optInt("maji", 0) <= 30) {   // 2.19.0
                            val ch = o.optString("chan"); val tt = o.optString("title")
                            tm.add(Deut.InteonetBang(o.optString("sid"), if (ch.isEmpty()) tt else if (tt.isEmpty()) ch else "$ch — $tt", o.optString("who"), o.optInt("cho"), false))
                            continue
                        }
                        if (o.optString("jong") != "live" && o.optString("jong") != "bangsong") continue
                        if (o.optString("sid").isEmpty() || o.optInt("maji", 0) > 30) continue
                        if (o.optBoolean("sori", false)) sb.add(o.optString("sid"))
                        m.add(Deut.InteonetBang(o.optString("sid"), o.optString("title"), o.optString("who"), o.optInt("cho"), o.optBoolean("hls", false)))   // 2.13.1 영상 묶음(hls)이 실제로 있을 때만 영상 방송으로 — 없으면 소리부터, 준비되면 저절로 영상 화면
                    }
                    Deut.soriBang = sb; l = m; tl = tm
                }
            } catch (_: Exception) { }
            h.post {
                mokBatneunJung = false
                val sae = l
                if (sae != null) {
                    val yet = jigeumMok.map { it.sid }.toSet()
                    jigeumMok = sae
                    sangtaeGochigi()
                    val saero = sae.filter { it.sid !in yet }
                    if (saero.isNotEmpty() && !Deut.kyeojim && apeul && kkeut == null)
                        allim("지금 나가는 인터넷 방송이 있습니다. " + (if (saero[0].jemok.isEmpty()) "" else saero[0].jemok + ". ") + "화면 목록에서 누르시면 곧바로 나옵니다.")
                    mokCheot = false
                }
                val tsae = tl
                if (tsae != null) {   // 2.19.0 TV 해설 방송 — 바뀔 때만 다시 그림, 새로 열리면 한 번 알림
                    val tyet = tvMok.map { it.sid }.toSet()
                    if (tsae.map { it.sid } != tvMok.map { it.sid }) {
                        tvMok = tsae
                        tvAn.removeAllViews()
                        if (tsae.isNotEmpty()) {
                            tvAn.addView(geul("지금 TV 해설 방송 ${tsae.size}개 — 누르시면 곧바로 나옵니다", 20f, true))
                            for (b in tsae) tvAn.addView(danchu(b.jemok + (if (b.who.isEmpty()) "" else " — " + b.who + " 해설사") + " — 누르면 듣기") { tvHaeseolYeolgi(b.sid) })
                        }
                    }
                    val tsaero = tsae.filter { it.sid !in tyet }
                    if (tsaero.isNotEmpty() && !Deut.kyeojim && apeul && kkeut == null)
                        allim("지금 TV 해설 방송이 열렸습니다. " + tsaero[0].jemok + (if (tsaero[0].who.isEmpty()) "" else ", " + tsaero[0].who + " 해설사") + ". 첫 화면 목록에서 누르시면 곧바로 나옵니다.")
                }
                kkeut?.invoke(jigeumMok.size)
            }
        }.start()
    }

    /** 2.13.0 목록에서 고른 방송 — 영상이 있으면 영상 화면을 곧바로, 소리만이면 곧바로 듣기 */
    private fun mokGoreum(b: Deut.InteonetBang) {
        if (b.yeongsang) {
            jeoljeoloBon = b.sid   // 저절로 한 번 더 열지 않게
            if (Deut.kyeojim && Deut.deunneunSid != b.sid) Deut.goreun = b.sid   // 영상을 닫으면 이 방송을 소리로 이어 듣게
            bogiYeolgi(b)
            return
        }
        if (Deut.kyeojim && Deut.deunneunSid == b.sid) { allim("이 방송을 듣고 있습니다."); return }
        Deut.goreun = b.sid
        if (!Deut.kyeojim) {
            Deut.sonMeomchum = false
            if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 3)
            DeutService.kyeogi(this)
        }
        allim("고르셨습니다. 곧 들려 드립니다.")
    }

    // ───── 듣기 ─────
    private fun deutDanchuNullim() {
        if (Deut.kyeojim) { Deut.sonMeomchum = true; DeutService.kkeugi(this); allim("듣기를 멈추었습니다. 다시 들으시려면 같은 단추를 누르십시오."); return }
        Deut.sonMeomchum = false
        Deut.jeoljeoloSijak = false   // 2.16.0 직접 누르면 대기 음악과 안내가 나감
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 3)
        DeutService.kyeogi(this)
        allim("현장영상해설을 찾고 있습니다. 행사장이면 BYOD 방송을, 아니면 인터넷 방송을 들려 드립니다.")
    }

    /** 행사장인지 살펴, 행사장이면 듣기를 켬(손으로 누를 때와 같은 일) */
    private fun hyeonjangSalpigi(baro: Boolean) {
        salpimJung = true
        Thread {
            val jm = Hyeonjang.salpigi(applicationContext)
            h.post {
                salpimJung = false
                if (jm == null) Deut.sonMeomchum = false   // 행사장을 벗어나면 「손으로 멈춤」을 잊음
                else if (baro) Deut.sonMeomchum = false
                if (jm != null && !Deut.kyeojim && !Deut.sonMeomchum && (jeoljeoloOn || baro)) { Deut.jeoljeoloSijak = !baro; DeutService.kyeogi(this) }   // 2.16.0 저절로 들은 것이면 조용히
            }
        }.start()
    }

    // ───── 도움 요청 ─────
    private fun yocheongPyeolchigi() {
        val yeolgi = yocheongAn.visibility != View.VISIBLE
        yocheongAn.visibility = if (yeolgi) View.VISIBLE else View.GONE
        if (yeolgi) gyeorugi(yocheongAn.getChildAt(0))
    }

    private fun yocheongBonaegi(k: String) {
        Thread {
            val ok = Hyeonjang.yocheong(applicationContext, k)
            h.post {
                allim(if (ok) "알렸습니다. 현장영상해설사가 곧 찾아갑니다." else "현장영상해설사에게 알리지 못했습니다. 도움 요청은 행사장 안에서만 됩니다. 잠시 뒤 다시 눌러 주십시오.")
            }
        }.start()
    }

    // ───── 2.8.0 입장 번호 ─────
    private fun beonhoPyeolchigi() {
        val yeolgi = beonhoAn.visibility != View.VISIBLE
        beonhoAn.visibility = if (yeolgi) View.VISIBLE else View.GONE
        if (yeolgi) {
            val can = beonhoAn.findViewWithTag<EditText>("beonhoCan")
            can?.setText(Chucheom.beonho(this))
            can?.let { gyeorugi(it) }
        }
    }

    private fun beonhoDugi(t: String) {
        val n = Chucheom.dadeum(t)
        if (n == null) { allim("입장 번호는 숫자 네 자리 안으로 넣어 주십시오."); return }
        Chucheom.dugi(this, n)
        beonhoDanchu.text = Chucheom.danchuMal(this)
        beonhoAn.visibility = View.GONE
        allim(if (n.isEmpty()) "입장 번호를 지웠습니다." else "입장 번호를 " + n + "번으로 정했습니다. 행사장에서 듣는 동안 추첨에 당첨되시면 진동과 함께 알려 드립니다.")
        gyeorugi(beonhoDanchu)
        if (Build.VERSION.SDK_INT >= 33 && n.isNotEmpty() && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 3)
    }

    // ───── 처음 한 번 허락 — 알림·위치(도착 알아채기)·와이파이 저절로 붙기 ─────
    private fun cheoeumHeorak() {
        val l = arrayListOf<String>()
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) l.add(Manifest.permission.POST_NOTIFICATIONS)
        if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) { l.add(Manifest.permission.ACCESS_FINE_LOCATION); l.add(Manifest.permission.ACCESS_COARSE_LOCATION) }   // 2.16.0 안드로이드 12부터는 둘을 함께 물어야 함
        if (l.isNotEmpty()) {
            allim("허락을 묻는 창이 뜹니다. 위치는 행사장에 들어선 것을 알아채는 데에만 씁니다. 허용을 눌러 주십시오.")
            requestPermissions(l.toTypedArray(), 5)
        } else deungrokMachim()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 5) deungrokMachim()
        if (requestCode == 21 && grantResults.any { it == PackageManager.PERMISSION_GRANTED }) Geuncheo.salpigi(this, true) { geuncheoButgi() }   // 2.16.0 위치를 허락하시면 곧바로 근처인지 봄
    }

    private fun deungrokMachim() {
        val m = Hyeonjang.deungrok(this)
        allim(m)
        if (!doumalYeollim) cheotHwamyeon()
        sangtae.text = m; boyeojunGeul = m
    }

    // ───── 더 보기 ─────
    private fun jeoljeoloMal() = if (jeoljeoloOn) "행사장에 들어서면 저절로 듣기: 켜짐. 누르면 끕니다" else "행사장에 들어서면 저절로 듣기: 꺼짐. 누르면 켭니다"

    private fun radioDoraMal() = if (AppRadio.doragagi(this)) "해설이 끝나면 듣던 라디오로 돌아가기: 켜짐. 누르면 끕니다" else "해설이 끝나면 듣던 라디오로 돌아가기: 꺼짐. 누르면 켭니다"

    private fun jeoljeoloBakkugi() {
        pref.edit().putBoolean("jeoljeolo_deutgi", !jeoljeoloOn).apply()
        jeoljeoloDanchu?.text = jeoljeoloMal()
        allim(if (jeoljeoloOn) "행사장에 들어서면 저절로 들려 드립니다." else "저절로 듣기를 껐습니다. 행사장에서는 듣기 단추를 눌러 주십시오.")
    }

    private fun malsoriBakkugi() {
        val on = !malsoriOn
        pref.edit().putBoolean("malsori", on).apply()
        malsoriDanchu?.text = if (on) "프로그램 말소리 끄기" else "프로그램 말소리 켜기"
        allim(if (on) "프로그램 말소리를 켰습니다." else "프로그램 말소리를 껐습니다.")
    }

    private fun saerogochim() {
        allim("새로고침합니다. 행사장인지 다시 살피고, 새 판이 있는지 살핍니다.")
        Ollim.sijak(this)
        hyeonjangSalpigi(true)
    }

    /** 2.5.0 영상으로 보기 화면을 엶 — 보는 동안 듣기 일꾼은 소리를 쉼 */
    private fun bogiYeolgi(b: Deut.InteonetBang) {
        Deut.bogiJung = true
        startActivity(Intent(this, BogiHwamyeon::class.java).putExtra("sid", b.sid).putExtra("jemok", b.jemok))
    }

    private var akkaDanchu: Button? = null
    /// 2.13.0 「아까 듣던 ○○ 다시 듣기」 — 듣던 방송이 있고 해설을 듣고 있지 않을 때만 보임
    private fun akkaGochigi() {
        val b = akkaDanchu ?: return
        val id = pref.getString("akka_id", "") ?: ""
        val nm = pref.getString("akka_nm", "") ?: ""
        val boim = id.isNotEmpty() && !Deut.kyeojim
        val tv = pref.getString("akka_jong", "radio") == "tv"   // 2.15.1
        b.text = "아까 " + (if (tv) "보던 " else "듣던 ") + (if (nm.isEmpty()) "방송" else nm) + (if (tv) " 다시 보기" else " 다시 듣기")
        b.visibility = if (boim) View.VISIBLE else View.GONE
    }
    /// 2.13.0 라디오와 화면해설방송 화면 열기 — 앱 듣기(대기 음악 포함)를 먼저 멈춤. id 가 있으면 그 방송에 커서
    /** 2.19.0 TV 해설 방송 곧바로 듣기 — 앱 듣기와 소리가 겹치지 않게 먼저 멈추고, 듣는 화면에 방송 번호를 넘겨 바로 틂 */
    private fun tvHaeseolYeolgi(sid: String) {
        if (Deut.kyeojim) DeutService.kkeugi(this)
        webYeolgi("TV해설방송 듣기", "https://lvd.ada.or.kr/lvds/haeseol_deutgi.html?sid=" + java.net.URLEncoder.encode(sid, "UTF-8"))
    }

    private fun radioYeolgi(id: String) {
        if (Deut.kyeojim) DeutService.kkeugi(this)
        val q = if (id.isEmpty()) "" else "&id=" + java.net.URLEncoder.encode(id, "UTF-8")
        webYeolgi("라디오와 화면해설방송 듣기", BAEP + "chae.html?kind=radio" + q)
    }

    /** 2.15.1 TV방송 화면 — 채널을 주면 그 채널로 곧바로. 앱 듣기와 소리가 겹치지 않게 먼저 멈춤 */
    private fun tvYeolgi(id: String) {
        if (Deut.kyeojim) DeutService.kkeugi(this)
        webYeolgi("TV방송 보기", BAEP + "chae.html?kind=tv" + (if (id.isEmpty()) "" else "&auto=1&id=" + java.net.URLEncoder.encode(id, "UTF-8")))   // auto=1 그 채널을 곧바로 틂(chae.html 3.10)
    }

    /** 2.15.1 「현장영상해설 방송 연결」 — 이미 행사장 와이파이면 곧바로 듣기, 아니면 폰이 「연결할까요」를 한 번 묻고 붙은 뒤 듣기. 설정 앱으로 보내지 않음 */
    /** 2.16.0 행사장 근처 — 첫 화면이 앞에 있을 때만, 연결 단추를 누른 것처럼 */
    private fun geuncheoButgi() {
        if (!apeul || doumalYeollim) return
        hyeonjangYeongyeol("현장영상해설 행사장 근처입니다. ")
    }

    private fun hyeonjangYeongyeol(apmal: String = "") {
        Deut.sonMeomchum = false
        Deut.jeoljeoloSijak = false
        Thread {
            val itda = try { Hyeonjang.mang(this) != null && Hyeonjang.salpigi(this) != null } catch (_: Exception) { false }
            h.post {
                if (itda) {
                    allim(apmal + "행사장 와이파이에 붙어 있습니다. 현장영상해설 방송을 연결합니다.")
                } else {
                    val m = Hyeonjang.hanbeonBuchigi(this, Hyeonjang.SSID, "")
                    try { Girok.namgi("wifi_yeongyeol", mapOf("mal" to m)) } catch (_: Exception) { }
                    allim(apmal + "행사장 와이파이에 붙습니다. 폰이 연결할지 물으면 연결을 눌러 주십시오. 붙지 못하면 인터넷으로 들을 수 있는 방송을 찾습니다.")
                }
                if (!Deut.kyeojim) DeutService.kyeogi(this)   // 붙는 동안에도 듣기를 켜 둠 — 붙으면 듣기가 저절로 행사장 방송으로
            }
        }.start()
    }

    private fun webYeolgi(jemok: String, juso: String) {
        startActivity(Intent(this, WebHwamyeon::class.java).putExtra("jemok", jemok).putExtra("juso", juso))
    }

    // ───── 2.17.0 방송 알림 받기 — 켜고 끄기, 폰 알림이 꺼져 있으면 그 자리에서 설정을 여는 단추 ─────
    private lateinit var allimDanchu: Button
    private fun allimMal() = if (BangsongAllim.kyeojim(this)) "방송 알림 받는 중 (누르면 끕니다)" else "방송 알림 받기 (방송이 열리면 폰 알림)"
    private fun allimBakkugi() {
        val on = !BangsongAllim.kyeojim(this)
        val m = BangsongAllim.bakkugi(this, on)
        allimDanchu.text = allimMal()
        allim(m)
        if (on && Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 3)
        else if (on && !androidx.core.app.NotificationManagerCompat.from(this).areNotificationsEnabled()) {
            allim("이 폰에서 LVD 방송 알림이 꺼져 있어 알려 드릴 수 없습니다. 바로 아래 알림 설정 열기를 눌러 알림을 켜 주십시오.")
            deoAn.addView(danchu("알림 설정 열기") {
                startActivity(Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, packageName))
            }, deoAn.indexOfChild(allimDanchu) + 1)
        }
    }

    // ───── 도움말 — 찾기 칸, 다섯 개씩, 위아래 뒤로 ─────
    private var doumalChatgiMal = ""
    private var doumalJjok = 0

    private fun doumalHwamyeon() {
        doumalYeollim = true
        mom.removeAllViews()
        val wiDwiro = danchu("뒤로") { cheotHwamyeon() }
        mom.addView(wiDwiro)
        val chatgiCan = EditText(this).apply {
            hint = "도움말 찾기 (낱말을 넣고 엔터)"
            setHintTextColor(Saek.yeonhan)
            setTextColor(Saek.geul)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            inputType = InputType.TYPE_CLASS_TEXT
            imeOptions = EditorInfo.IME_ACTION_SEARCH
            setText(doumalChatgiMal)
            contentDescription = "도움말 찾기"
        }
        chatgiCan.setOnEditorActionListener { v, _, _ -> doumalChatgiMal = v.text.toString(); doumalJjok = 0; doumalMokrok(true); true }
        mom.addView(chatgiCan)
        mom.addView(LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; tag = "mok" })
        mom.addView(danchu("뒤로") { cheotHwamyeon() })
        doumalMokrok(false)
        gyeorugi(wiDwiro)
    }

    private fun doumalMokrok(gyeolgwa: Boolean) {
        val mok = mom.findViewWithTag<LinearLayout>("mok") ?: return
        mok.removeAllViews()
        val l = Doumal.chatgi(doumalChatgiMal)
        if (l.isEmpty()) {
            val t = geul("찾는 낱말이 든 도움말이 없습니다. 다른 낱말로 찾아보십시오.", 20f)
            mok.addView(t); if (gyeolgwa) gyeorugi(t); return
        }
        val sijak = doumalJjok * 5
        var cheot: View? = null
        for (hang in l.subList(sijak, minOf(sijak + 5, l.size))) {
            val naeyong = geul(hang.naeyong, 19f).apply { visibility = View.GONE }
            val b = danchu(hang.jemok) {
                val yeolgi = naeyong.visibility != View.VISIBLE
                naeyong.visibility = if (yeolgi) View.VISIBLE else View.GONE
                if (yeolgi) gyeorugi(naeyong)
            }
            if (cheot == null) cheot = b
            mok.addView(b); mok.addView(naeyong)
        }
        if (sijak + 5 < l.size) mok.addView(danchu("더 보기") { doumalJjok++; doumalMokrok(true) })
        if (doumalJjok > 0) mok.addView(danchu("이전 보기") { doumalJjok--; doumalMokrok(true) })
        if (gyeolgwa && cheot != null) gyeorugi(cheot)
    }

    // ───── 뒤로 가기 — 앱 밖으로 나가지 않음 ─────
    @Deprecated("옛 뒤로 가기 받기")
    override fun onBackPressed() { dwiro() }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_BACK) { dwiro(); return true }
        return super.onKeyDown(keyCode, event)
    }

    private fun dwiro() {
        when {
            doumalYeollim -> cheotHwamyeon()
            ::deoAn.isInitialized && deoAn.visibility == View.VISIBLE -> { deoBogi(false); gyeorugi(deoDanchu) }
            ::yocheongAn.isInitialized && yocheongAn.visibility == View.VISIBLE -> { yocheongAn.visibility = View.GONE; gyeorugi(deutDanchu) }
            ::beonhoAn.isInitialized && beonhoAn.visibility == View.VISIBLE -> { beonhoAn.visibility = View.GONE; gyeorugi(beonhoDanchu) }   // 2.8.0
            else -> mom.announceForAccessibility("첫 화면입니다. 앱을 닫아도 듣기는 계속됩니다.")
        }
    }
}
