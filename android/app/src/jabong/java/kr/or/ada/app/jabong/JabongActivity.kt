// 안드로이드 자봉 — 화면 (2.3.0, 빌드 261002-J1, 대표님 지시: 아이폰 자봉 JabongRoot.swift 와 똑같이)
// 261002-J1 웹 자봉으로 넘기던 등록·첫 화면을 걷어 내고 아이폰과 같은 틀로 다시 짬:
//   처음 등록(자원봉사 등록) → 탭 넷(봉사, 나눔, 내 기록, 알림·설정). 탭 바는 모든 속 화면에 늘, 뒤로 단추는 위에 하나,
//   폰의 뒤로 동작도 앞 화면으로(앱 밖으로 튀지 않음), 화면이 바뀌면 커서를 첫 줄로, 목록은 다섯 개씩, 자주 쓰는 것만 겉에 두고 나머지는 펼치기 안에.
//   긴급통화가 울리면 받기·거절 화면이, 받으면 통화 화면이 탭 위를 덮음(아이폰 CallKit·fullScreenCover 자리). 잠긴 화면 위에도 뜸.
// 새 기능마다 도움말(아이폰 JabongDoumalView 와 같은 항목).
package kr.or.ada.app.jabong

import android.Manifest
import android.app.AlertDialog
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.text.InputType
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.activity.OnBackPressedCallback
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.widget.doAfterTextChanged
import kr.or.ada.app.MainActivity
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.Jindong
import kr.or.ada.app.gilnun.NanumNas
import kr.or.ada.app.gilnun.Ollim
import kr.or.ada.app.gilnun.NnButak
import kr.or.ada.app.gilnun.NnGeoreumNanum
import kr.or.ada.app.gilnun.NnGilButak
import kr.or.ada.app.gilnun.NnNanumGeul
import org.json.JSONObject
import kr.or.ada.app.gilnun.MalGeup
import kr.or.ada.app.gilnun.MomSensor
import kr.or.ada.app.gilnun.Seoljeong
import kr.or.ada.app.gilnun.Sori
import kr.or.ada.app.gilnun.Wichi
import org.webrtc.SurfaceViewRenderer
import kotlin.math.roundToInt

/** 화면 하나 — 제목과 줄들 */
abstract class JbHwamyeon(val jemok: String) {
    abstract fun chaeugi(t: JabongActivity)
}

class JabongActivity : AppCompatActivity() {
    private lateinit var bburi: FrameLayout
    private lateinit var bon: LinearLayout
    private lateinit var nae: LinearLayout
    private lateinit var seuk: ScrollView
    private lateinit var tabJul: LinearLayout
    private lateinit var deopgae: LinearLayout          // 울림·통화 화면(탭 위를 덮음)
    private val tabIreum = listOf("그리기", "나눔", "내 기록", "알림·설정")
    private val gil = List(4) { ArrayList<JbHwamyeon>() }
    private var tab = 0
    private val deungrok = DeungrokHwamyeon()
    private var cheotJul: View? = null
    private var chojeomJul: View? = null                 // 다시 그린 뒤 커서를 둘 줄(물음·새 알림)
    private var gibonJul: View? = null                   // 누른 단추가 사라졌을 때 커서를 둘 줄(바뀐 알림)
    private var nureunGeul: String? = null               // 방금 누른 단추 글 — 다시 그려도 그 단추에 커서를 둠
    private var deopgaeJong = ""                          // "", "ulim", "tonghwa"
    private var tonghwaGeul: TextView? = null
    private var jariGeulView: TextView? = null   // 자봉 2.26.0
    private var jidoDanchu: View? = null
    private var jidoWeb: android.webkit.WebView? = null   // 2.516.10 통화 화면 아래 작은 지도
    private var jidoTeul: View? = null
    private var tonghwaDwi: (() -> Unit)? = null
    private var maikDwi: ((Boolean) -> Unit)? = null

    companion object {
        val NAM: Int = Color.rgb(18, 52, 110)
        val NOKSAEK: Int = Color.rgb(255, 204, 0)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        JabongBonche.sijak(this)
        JbMadang.sijak(this); JbMadang.mokrokBatgi(); JbMadang.cheotGilSalpigi()   // 2.23.0 교육 마당
        Wichi.sijak(this)
        kr.or.ada.app.gilnun.SinhogiEngine.sijak(this)   // 2.41.0 (261126 이사장님 지시 「두 앱 모두 항상 음향신호기를 울리는 것을 기본으로」) 음향신호기 자동 울리기 — 처음부터 켜짐(길눈과 같음)
        kr.or.ada.app.gilnun.JeonhwaGamsi.sijak(this)   // 2.15.0 전화가 오거나 걸면 자봉 안내 말도 멈춤(길눈과 같음, 이사장님 지시)

        bburi = FrameLayout(this).apply { setBackgroundColor(Color.WHITE) }
        bon = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(Color.WHITE) }
        seuk = ScrollView(this)
        nae = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(16), dp(16), dp(16), dp(24)) }
        seuk.addView(nae, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        bon.addView(seuk, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        tabJul = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; setBackgroundColor(NAM) }
        tabIreum.forEachIndexed { i, ir ->
            val b = Button(this).apply {
                text = ir; isAllCaps = false
                setTextColor(Color.WHITE); setBackgroundColor(NAM)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
                minHeight = dp(60); setPadding(dp(2), 0, dp(2), 0)
                setOnClickListener { tabGo(i) }
            }
            tabJul.addView(b, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        }
        bon.addView(tabJul, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        deopgae = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; setBackgroundColor(Color.WHITE)
            setPadding(dp(16), dp(16), dp(16), dp(16)); visibility = View.GONE
            isClickable = true   // 아래 탭 화면이 눌리지 않게
        }
        bburi.addView(bon, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        bburi.addView(deopgae, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        setContentView(bburi)
        // 2.39.0 (261126, 이사장님 지시 「자봉 음성 안내도 길눈에서와 같이 화면을 터치하면 멈출 수 있도록 반드시」)
        //   화면을 만지시면(톡백 커서가 옮겨 가면) 자봉이 하던 말을 곧바로 멈춤 — 앱이 스스로 커서를 옮긴 1초 안은 빼고, 경고는 끊지 않음(길눈 2.101.0과 같음)
        bburi.accessibilityDelegate = object : View.AccessibilityDelegate() {
            override fun onRequestSendAccessibilityEvent(host: ViewGroup, child: View, event: AccessibilityEvent): Boolean {
                if (event.eventType == AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUSED &&
                    System.currentTimeMillis() - jaChojeomTtae > 1000) {
                    kr.or.ada.app.gilnun.Sori.teochiMeomchum()
                }
                return super.onRequestSendAccessibilityEvent(host, child, event)
            }
        }
        // 2.22.0 아래 탭 네 개가 폰 아래 조작 막대(내비게이션 바)에 가리지 않게 그 높이만큼 위로(직원 시험 뒤 이사장님 지시 2026-10-14)
        //   안드로이드 15부터 앱 화면이 막대 밑까지 깔려(목표 SDK 35) 맨 아래 탭 줄이 가려졌음. 위 상태 막대·글자판도 같은 방법으로 비킴
        androidx.core.view.ViewCompat.setOnApplyWindowInsetsListener(bburi) { v, ins ->
            val b = ins.getInsets(androidx.core.view.WindowInsetsCompat.Type.systemBars() or androidx.core.view.WindowInsetsCompat.Type.displayCutout())
            val geulpan = ins.getInsets(androidx.core.view.WindowInsetsCompat.Type.ime()).bottom
            v.setPadding(b.left, b.top, b.right, maxOf(b.bottom, geulpan))
            androidx.core.view.WindowInsetsCompat.CONSUMED
        }

        Sori.tokbaek = { t -> bburi.announceForAccessibility(t) }
        gil[0].add(BongsaTab())
        gil[1].add(NanumTab())
        gil[2].add(NaeGirokTab())
        gil[3].add(AllimTab())
        if (Geurigi.sangtae != Geurigi.Sangtae.SWIM && JabongNae.deungrokham) gil[0].add(GeurigiHwamyeon())   // 그리던 길이 있으면 곧바로 그리기 화면

        // 알림 글만 바뀌었으면 그 줄만 고쳐 씀(커서가 누르신 단추에 그대로 머묾), 단추가 바뀌면 다시 그림
        Geurigi.bakkwim = {
            runOnUiThread {
                val h = wiHwamyeon
                if (h is GeurigiHwamyeon && deopgaeJong.isEmpty()) { if (h.geulMan()) nureunGeul = null else boyeojugi(false) }
                else if (h is GrinGilHwamyeon && deopgaeJong.isEmpty()) boyeojugi(false)   // 2.11.0 그린 길 화면도 올리기 결과를 바로
            }
        }
        JabongNae.byeonhwa = { runOnUiThread { boyeojugi() } }
        // 2.45.0 (자봉 6단계) 승강장 문 번호 저절로 읽기 — 읽은 번호는 그 걸음 자리에, 역 안에서 승강장을 남기면 저절로 켬
        JbMunBeonho.badeum = { b, sajin, bang -> Geurigi.munBeonhoBadeum(b, sajin, bang) }
        Geurigi.seungGangjang = { runOnUiThread { munBeonhoKyeogi(false) } }
        JabongDaegi.byeonhwa = { runOnUiThread { deopgaeMatchugi() } }
        JabongDaegi.ulimHwamyeon = { runOnUiThread { deopgaeMatchugi() } }
        JabongTonghwa.byeonhwa = { runOnUiThread { deopgaeMatchugi() } }
        JabongTonghwa.geulByeonhwa = { runOnUiThread { tonghwaGeul?.text = JabongTonghwa.geul } }
        JabongTonghwa.jariByeonhwa = { runOnUiThread {   // 자봉 2.26.0 (261017-A22, 이사장님 승인 2026-10-17)
            jariGeulView?.text = JabongTonghwa.jariGeul
            jidoDanchu?.visibility = if (JabongTonghwa.jariIsseum) View.VISIBLE else View.GONE
            jidoTeul?.visibility = if (JabongTonghwa.jariIsseum) View.VISIBLE else View.GONE   // 2.516.10
            if (JabongTonghwa.jariIsseum) jidoWeb?.evaluateJavascript("jari(" + JabongTonghwa.jariLa + "," + JabongTonghwa.jariLo + ",-1)", null)
        } }

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                // 통화 중 폰의 뒤로 동작 — 길눈 앱과 같이 묻지 않고 통화를 끊음
                if (JabongTonghwa.tonghwaJung) { JabongTonghwa.kkeutnaegi(); return }
                if (JabongDaegi.ulim != null) { Sori.tokbaek?.invoke("받기나 거절을 눌러 주십시오."); return }
                dwiro()
            }
        })

        boyeojugi()
        deopgaeMatchugi()
        val ac = intent?.action
        if (ac != JabongUlim.BATGI && ac != JabongUlim.ULIM) heorakCheong()   // 울림·받기로 열렸으면 허락 창을 띄우지 않음(받기·통화 화면을 가리지 않게)
        jeonhwaGyeolgwa(intent)
        // 2.12.0 새 판 알림과 업데이트(이사장님 승인) — 길눈 부품 Ollim 을 함께 씀
        Ollim.byeonhwa = {
            runOnUiThread {
                val h = wiHwamyeon
                if ((h is BongsaTab || h is AllimTab) && deopgaeJong.isEmpty()) boyeojugi(false)
            }
        }
        Ollim.makgi = { if (Geurigi.sangtae != Geurigi.Sangtae.SWIM) "점지도를 그리는 중에는 업데이트하지 않습니다. 다 걸었습니다를 누르신 뒤 업데이트해 주십시오." else null }   // 2.12.1 설치하면 앱이 꺼지므로
        Ollim.sijak(this)
        kr.or.ada.app.Allimjang.sijak(this, "jabong", "길눈 점지도", Ollim.JULI) { Ollim.seoljeongNureum(it) }   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        JbBowan.bulleo(this, true) { dasiGeurigi() }   // 2.13.0 켤 때 보완 부탁도 살핌
        Ollim.intentBoda(this, intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        jeonhwaGyeolgwa(intent)
        Ollim.intentBoda(this, intent)   // 2.12.0 새 판 알림을 두드렸을 때
    }

    /** 울림 알림의 받기·화면 열기 */
    private fun jeonhwaGyeolgwa(i: Intent?) {
        // 2.504.0 (이사장님 지시 2026-12-09 21시 손쉬운 사용) 빠른 실행 셋 — 그리는 길 상태 듣기·잠깐 멈추기·다시 걷기, 하고 나면 상태를 말로
        val ppareun = setOf("kr.or.ada.app.jabong.SANGTAE", "kr.or.ada.app.jabong.JAMKKAN", "kr.or.ada.app.jabong.DASI")
        val a = i?.action
        if (a != null && a in ppareun) {
            i.action = null
            Girok.namgi("barogagi", mapOf("a" to a.substringAfterLast('.')))
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                when (a) {
                    "kr.or.ada.app.jabong.JAMKKAN" -> if (Geurigi.sangtae == Geurigi.Sangtae.GEOREUM) Geurigi.jamkkan()
                    "kr.or.ada.app.jabong.DASI" -> if (Geurigi.sangtae == Geurigi.Sangtae.MEOMCHUM) Geurigi.dasiGeotgi()
                }
                Geurigi.sangtaeAllim()
            }, 800)
            return
        }
        when (i?.action) {
            JabongUlim.BATGI -> JabongDaegi.batgi()   // 카메라·마이크 허락은 함께하겠습니다 때 받아 둠(아이폰과 같이 받는 순간에는 묻지 않음)
            JabongUlim.ULIM -> deopgaeMatchugi()
        }
    }

    override fun onResume() {
        super.onResume()
        kr.or.ada.app.gilnun.SeoljeongDanyeo.dorawatda(this, { dasiGeurigi() }) { v ->   // 2.507.0 (이사장님 12-18) 폰 설정에 다녀오시면 하시던 자리로
            jaChojeomTtae = System.currentTimeMillis()
            v.requestFocus(); v.performAccessibilityAction(android.view.accessibility.AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
        }
        kr.or.ada.app.gilnun.Seongneung.apE = true; Wichi.wiseongDolligi(); deopgaeMatchugi(); Ollim.dorawatda(this)
        JbYeongsang.olligi(this)   // 다음 판 — 못 올린 동영상(와이파이에서만)
        window.decorView.postDelayed({ if (!isFinishing) Geurigi.motOllinOlligi() }, 4000)
        window.decorView.postDelayed({ if (!isFinishing) Geurigi.dasiOlligiSalpigi() }, 10000)   // 2.504.0 (261217-A49) 새 협회 서버에 없는 길 다시 올리기   // 다음 판 — 못 올린 길 저절로
        kr.or.ada.app.gilnun.SinhogiEngine.dwiKyeogi(false); kr.or.ada.app.gilnun.SinhogiEngine.saerogochim()   // 2.41.0 음향신호기 앞 살피기
        baeteoriHaruHanbeon()
        if (JbMadang.bakkwim) { JbMadang.bakkwim = false; dasiGeurigi() }   // 2.23.0 동영상을 다 보고 돌아오면 다 보심 표시
        // 2.36.0 (261029-A32, 이사장님 승인 2026-10-29 「1」) 홈페이지 파일로 깔린 분께 구글 시험 참가(테스터 되기)를 한 번 여쭘 — 그리는 중에는 묻지 않음
        window.decorView.postDelayed({ if (!isFinishing) kr.or.ada.app.gilnun.TesteoDoegi.salpigi(this, "자봉") { Geurigi.sangtae != Geurigi.Sangtae.SWIM } }, 9000)
    }   // 2.12.0 돌아오면 새 판 살피기
    /** 2.45.0 문 번호 저절로 읽기 켜기 — 카메라 허락이 없으면 여쭙고, 끝내 없으면 설정 열기로 바로 고치러 가게 */
    fun munBeonhoKyeogi(sonEuro: Boolean) {
        if (JbMunBeonho.kyeojim) return
        if (!sonEuro && !JbMunBeonho.sseunda(this)) return
        kameraHeorak("승강장 문 번호를 저절로 읽으려면") { ok ->
            if (!ok) {
                kr.or.ada.app.gilnun.SeoljeongDanyeo.mureum(this, kr.or.ada.app.gilnun.SeoljeongDanyeo.Jong.KAMERA, "카메라 허락이 없어 문 번호를 읽지 못합니다.")   // 2.507.0
                return@kameraHeorak
            }
            // 다음 판 — 역 안은 걷기 시작부터 켜 둠(장면 띄우기·문 번호 읽기·동영상). 말하며 걷기로 마이크를 쓰면 동영상은 소리 없이
            val gid = Geurigi.gilId?.takeIf { Geurigi.yeokMode }
            JbMunBeonho.sijak(this, gid, soriDo = !JbMalgeotgi.sseunda(this) && !Tomak.kyeojim(this)) { oryu ->
                if (oryu != null) Sori.mal(oryu)
                else { window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    if (sonEuro) Sori.mal("카메라를 켰습니다. 화면에 카메라가 비추는 장면이 나옵니다. 승강장에서는 폰 뒤 카메라를 3시나 9시 방향의 스크린도어 쪽으로 돌려 들고 지나가시면 문 옆 표지의 문 번호를 저절로 읽습니다.") }
                boyeojugi(false)
            }
        }
    }

    override fun onPause() { super.onPause(); kr.or.ada.app.gilnun.Seongneung.apE = false; JabongBonche.jeojang(); kr.or.ada.app.gilnun.SinhogiEngine.dwiKyeogi(true) }   // 2.41.0 화면이 꺼지면 음향신호기 뒤 살피기로

    override fun onDestroy() {
        Geurigi.bakkwim = null
        Geurigi.seungGangjang = null; JbMunBeonho.badeum = null; JbMunBeonho.kkeugi()   // 2.45.0
        Ollim.byeonhwa = null
        JabongNae.byeonhwa = null
        JabongDaegi.byeonhwa = null
        JabongDaegi.ulimHwamyeon = null
        JabongTonghwa.byeonhwa = null
        JabongTonghwa.geulByeonhwa = null
        JabongTonghwa.jariByeonhwa = null
        // 자봉 화면이 닫히면 통화를 끊고 카메라·마이크를 치움(길눈 앱과 같음)
        if (JabongTonghwa.tonghwaJung) JabongTonghwa.kkeunki(true)
        JabongTonghwa.hwamyeonTteoki()
        super.onDestroy()
    }

    // MARK: 허락

    private fun heorakItda(p: String) = ContextCompat.checkSelfPermission(this, p) == PackageManager.PERMISSION_GRANTED

    private fun heorakCheong() {
        val p = arrayListOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        if (Build.VERSION.SDK_INT >= 29) p.add(Manifest.permission.ACTIVITY_RECOGNITION)
        if (Build.VERSION.SDK_INT >= 33) p.add(Manifest.permission.POST_NOTIFICATIONS)
        // 2.41.0 음향신호기 자동 울리기 — 근처 기기(블루투스) 허락도 함께
        if (Seoljeong.sinhogiJadong) for (b in kr.or.ada.app.gilnun.SinhogiEngine.pilyoHeorak()) if (b !in p) p.add(b)
        val an = p.filter { !heorakItda(it) }
        if (an.isNotEmpty()) ActivityCompat.requestPermissions(this, an.toTypedArray(), 7)
    }

    /** 긴급통화 — 카메라·마이크(·알림) 허락. 있으면 곧바로 f, 없으면 여쭙고 답이 오면 f(허락하지 않으셔도 이어 감) */
    fun tonghwaHeorak(f: () -> Unit) {
        val p = arrayListOf(Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO)
        if (Build.VERSION.SDK_INT >= 33) p.add(Manifest.permission.POST_NOTIFICATIONS)
        val an = p.filter { !heorakItda(it) }
        if (an.isEmpty()) { f(); return }
        val ap = tonghwaDwi
        if (ap != null) { tonghwaDwi = { ap(); f() }; return }
        tonghwaDwi = f
        ActivityCompat.requestPermissions(this, an.toTypedArray(), 10)
    }

    // MARK: 2.41.0 음향신호기(261126 이사장님 지시, 길눈 GilnunActivity.sinhogiHagi 와 같음)
    private var sinhogiDwi: (() -> Unit)? = null

    /** 음향신호기를 손으로 쓰기 전에 — 허락이 없으면 여쭙고, 블루투스가 꺼져 있으면 켜기 창을 엶. 다 되면 il */
    fun sinhogiHagi(il: () -> Unit) {
        val se = kr.or.ada.app.gilnun.SinhogiEngine
        if (!se.giginItda) { Sori.mal("이 폰은 블루투스를 쓸 수 없습니다."); return }
        if (!se.heorakItda) {
            val an = se.pilyoHeorak().filter { !heorakItda(it) }
            if (an.isNotEmpty()) {
                sinhogiDwi = il
                Sori.mal("음향신호기를 찾으려면 " + (if (Build.VERSION.SDK_INT >= 31) "근처 기기" else "위치") + " 허락이 필요합니다. 허용을 눌러 주십시오.")
                ActivityCompat.requestPermissions(this, an.toTypedArray(), 8)
                return
            }
        }
        if (!se.kyeojim) {
            Sori.mal("폰의 블루투스가 꺼져 있습니다. 블루투스 켜기 창을 엽니다. 허용을 누르시면 이어서 울려 드립니다.")
            se.kyeojimyeonHagi(il)
            try { startActivity(Intent(android.bluetooth.BluetoothAdapter.ACTION_REQUEST_ENABLE)) } catch (e: Exception) {
                try { startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS)) } catch (e2: Exception) {
                    Sori.mal("블루투스 설정을 열지 못했습니다. 화면 위에서 아래로 쓸어내려 빠른 설정에서 블루투스를 켜 주십시오.")
                }
            }
            return
        }
        il()
    }

    /** 말로 표시 — 마이크 허락 */
    // 261019 이사장님 승인 「1」 — 쓰임마다 마이크가 왜 필요한지 맞게 알림
    /** 2.43.0 카메라로 걸은 거리 재기 — 카메라 허락을 여쭘 */
    private var kameraDwi: ((Boolean) -> Unit)? = null
    fun kameraHeorak(wae: String, f: (Boolean) -> Unit) {
        if (heorakItda(Manifest.permission.CAMERA)) { f(true); return }
        kameraDwi = f
        Sori.mal("${wae} 카메라 허락이 필요합니다. 허용을 눌러 주십시오.")
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), 11)
    }

    fun maikHeorak(wae: String = "말로 표시하려면", f: (Boolean) -> Unit) {
        if (heorakItda(Manifest.permission.RECORD_AUDIO)) { f(true); return }
        maikDwi = f
        Sori.mal("${wae} 마이크 허락이 필요합니다. 허용을 눌러 주십시오.")
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), 9)
    }

    /** 2.32.0 (261024-A28, 이사장님 승인 「4」) 긴급통화 받기를 켜 두셨는데 폰이 자봉을 배터리 제한에 두고 있으면,
     *  앱을 열 때 하루 한 번 까닭을 말씀드리고 「제한 없음」 허용 창을 띄움 — 폰이 뒤에서 자봉을 꺼 부름을 놓치는 일을 막음 */
    private fun baeteoriHaruHanbeon() {
        if (!JabongDaegi.kyeojim || JabongDaegiService.baeteoriPulrim(this)) return
        val d = getSharedPreferences("jabong", MODE_PRIVATE)
        val oneul = java.text.SimpleDateFormat("yyyyMMdd", java.util.Locale.KOREA).format(java.util.Date())
        if (d.getString("jb.baeteoriNal", "") == oneul) return
        d.edit().putString("jb.baeteoriNal", oneul).apply()
        Girok.namgi("jb_baeteori_yeojjum", mapOf("haru" to true))
        Sori.mal("보아드림 서비스를 놓치지 않으려면 자봉을 배터리 사용 제한 없음으로 두셔야 합니다. 곧 뜨는 창에서 허용을 눌러 주십시오.")
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ baeteoriYeojjum() }, 6000)
    }

    /** 배터리 아끼기에서 자봉을 빼 달라고 한 번 여쭘 — 화면이 꺼져도 긴급통화가 늦지 않게 울리도록 */
    fun baeteoriYeojjum() {
        try {
            val pm = getSystemService(POWER_SERVICE) as PowerManager
            if (pm.isIgnoringBatteryOptimizations(packageName)) return
            startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")))
        } catch (e: Exception) {
            Girok.namgi("jb_baeteori", mapOf("e" to (e.message ?: "")))
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val gyeolgwa = permissions.indices.associate { permissions[it].substringAfterLast('.') to (grantResults.getOrNull(it) == PackageManager.PERMISSION_GRANTED) }
        Girok.namgi("jb_heorak", gyeolgwa)
        if (requestCode == 10) { val f = tonghwaDwi; tonghwaDwi = null; f?.invoke(); return }
        if (requestCode == 9) { val f = maikDwi; maikDwi = null; f?.invoke(heorakItda(Manifest.permission.RECORD_AUDIO)); return }
        if (requestCode == 11) { val f = kameraDwi; kameraDwi = null; f?.invoke(heorakItda(Manifest.permission.CAMERA)); return }
        if (requestCode == 8) {
            // 2.41.0 음향신호기를 손으로 울리려다 여쭌 허락
            val f = sinhogiDwi; sinhogiDwi = null
            kr.or.ada.app.gilnun.SinhogiEngine.saerogochim()
            if (kr.or.ada.app.gilnun.SinhogiEngine.heorakItda) { if (f != null) sinhogiHagi(f) } else Sori.mal(kr.or.ada.app.gilnun.SinhogiEngine.heorakMal)
            return
        }
        kr.or.ada.app.gilnun.SinhogiEngine.saerogochim()   // 2.41.0 처음 허락을 받으면 음향신호기 살피기를 다시
        Wichi.wiseongDolligi()
        if (!Wichi.heorakItda) Sori.mal("점지도를 그리려면 위치 허락이 필요합니다. 폰 설정의 앱, 자봉, 권한에서 위치를 허용해 주십시오.")
        if (!Wichi.georeumHeorak) Sori.mal("걸음을 세려면 신체 활동 허락이 필요합니다. 폰 설정의 앱, 자봉, 권한에서 신체 활동을 허용해 주십시오.")
    }

    // MARK: 화면 옮기기

    fun tabGo(i: Int) {
        JbMannam.geuman(false)   // 2.516.18 (할일장 대클 212번) 만남점 확인 중 화면을 나가시면 마이크와 센서를 끔(아이폰과 같음)
        if (i == tab && gil[i].size > 1) while (gil[i].size > 1) gil[i].removeAt(gil[i].size - 1)   // 같은 탭을 다시 누르면 그 탭의 첫 화면으로
        tab = i
        boyeojugi()
    }

    fun yeolgi(h: JbHwamyeon) { gil[tab].add(h); boyeojugi() }

    fun dwiro() {
        if (deungrokJung) { deungrok.dwiro(this); return }
        if (heorakJung) { JabongDaegi.heorakHam = true; tabGo(0); return }   // 뒤로 가기는 나중에 정하기와 같음
        if (gil[tab].size > 1) { JbMannam.geuman(false); gil[tab].removeAt(gil[tab].size - 1); boyeojugi() }
        else Sori.mal("여기가 첫 화면입니다.", MalGeup.JEONGBO)
    }

    /** 지금 화면을 다시 그림(커서는 방금 누른 단추나 새 알림 줄에) */
    fun dasiGeurigi() { boyeojugi(false) }

    /** 등록·환영 중인가 — 2.23.0 교육을 안 마쳤다고 막지 않음(교육은 내 기록 탭 교육 마당에서 하고 싶을 때) */
    val deungrokJung: Boolean get() = !JabongNae.deungrokham || deungrok.hwanyeongJung
    /** 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 처음 한 번 허락 창 — 그리는 중에는 띄우지 않음 */
    private val heorakChang = HamkkeHwamyeon(true)
    private val heorakJung: Boolean get() = !deungrokJung && !JabongDaegi.heorakHam && Geurigi.sangtae == Geurigi.Sangtae.SWIM
    val wiHwamyeon: JbHwamyeon get() = if (deungrokJung) deungrok else if (heorakJung) heorakChang else gil[tab].last()   // 2.7.0 막 등록을 마치면 환영 화면부터

    /** 다시 그린 뒤 커서를 이 줄에 */
    fun chojeom(v: View) { chojeomJul = v }

    /** 방금 누른 단추가 다시 그린 화면에 없으면 커서를 이 줄에(바뀐 알림 줄) */
    fun gibon(v: View) { gibonJul = v }

    // 2.39.0 앱이 스스로 커서를 옮긴 때 — 이 1초 안의 커서 옮김은 「만지심」으로 치지 않음
    private var jaChojeomTtae = 0L
    // 2.39.0 톡백을 쓰지 않는 봉사자도 화면을 누르면 하던 말이 곧바로 멈춤
    override fun dispatchTouchEvent(ev: android.view.MotionEvent): Boolean {
        if (ev.actionMasked == android.view.MotionEvent.ACTION_DOWN) kr.or.ada.app.gilnun.Sori.teochiMeomchum()
        return super.dispatchTouchEvent(ev)
    }

    private fun omgigi(v: View) {
        v.post {
            if (!v.isAttachedToWindow) return@post
            jaChojeomTtae = System.currentTimeMillis()
            v.requestFocus()
            v.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
            v.sendAccessibilityEvent(AccessibilityEvent.TYPE_VIEW_FOCUSED)
        }
    }

    private fun boyeojugi(chojeomCheot: Boolean = true) {
        nae.removeAllViews()
        cheotJul = null
        chojeomJul = null
        gibonJul = null
        val deung = !deungrokJung && !heorakJung
        tabJul.visibility = if (deung) View.VISIBLE else View.GONE
        val h = wiHwamyeon
        title = h.jemok
        Wichi.geurigiHwamyeon = h is GeurigiHwamyeon   // 2.504.0 그리기 화면에 들어오면 미리 정밀 위치
        if (deung && gil[tab].size > 1) {
            val ap = gil[tab][gil[tab].size - 2].jemok
            danchu("뒤로 — $ap") { dwiro() }
        }
        jemok(h.jemok)
        val nureun = nureunGeul
        nureunGeul = null
        h.chaeugi(this)
        if (deung) {
            for (i in 0 until tabJul.childCount) {
                val b = tabJul.getChildAt(i) as Button
                val seon = i == tab
                b.setBackgroundColor(if (seon) Color.rgb(8, 30, 70) else NAM)
                b.setTextColor(if (seon) NOKSAEK else Color.WHITE)
                b.contentDescription = tabIreum[i] + if (seon) ", 선택됨" else ""
            }
        }
        if (chojeomCheot) seuk.scrollTo(0, 0)
        if (deopgaeJong.isNotEmpty()) return   // 울림·통화 화면이 덮고 있으면 그쪽에 커서
        val c: View? = when {
            chojeomJul != null -> chojeomJul
            chojeomCheot -> cheotJul
            nureun != null -> danchuChatgi(nureun) ?: gibonJul ?: cheotJul
            else -> gibonJul
        }
        c?.let { omgigi(it) }
    }

    /** 방금 누른 단추 찾기 — 글이 같으면 그 단추, 없으면 " — " 앞이 같은 단추(말로 표시 — 듣는 중처럼 형편만 바뀐 단추) */
    private fun danchuChatgi(t: String): View? {
        val ap = t.substringBefore(" — ")
        var bit: View? = null
        for (i in 0 until nae.childCount) {
            val v = nae.getChildAt(i)
            if (v !is Button) continue
            val g = v.text.toString()
            if (g == t) return v
            if (bit == null && g.substringBefore(" — ") == ap) bit = v
        }
        return bit
    }

    // MARK: 울림·통화 화면(탭 위를 덮음)

    private fun jamgeumWi(kyeom: Boolean) {
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(kyeom)
            setTurnScreenOn(kyeom)
        } else {
            @Suppress("DEPRECATION")
            val f = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (kyeom) window.addFlags(f) else window.clearFlags(f)
        }
        // 다음 판(12-01 약수역 시험) 문 번호 읽기 중에는 화면 켜 두기를 풀지 않음 — 화면이 꺼지면 카메라가 멈춤
        if (kyeom || JbMunBeonho.kyeojim) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON) else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private var dasiGeurim = false
    override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {
        super.onConfigurationChanged(newConfig)
        if (deopgaeJong == "tonghwa") { dasiGeurim = true; deopgaeMatchugi() }   // 2.516.14 가로·세로를 돌리면 통화 화면을 다시 그림
    }

    fun deopgaeMatchugi() {
        val jong = when {
            JabongTonghwa.tonghwaJung -> "tonghwa"
            JabongDaegi.ulim != null -> "ulim"
            else -> ""
        }
        if (jong == deopgaeJong && jong != "ulim" && !dasiGeurim) return
        dasiGeurim = false
        // 2.516.14 할일장 49 통화 중에만 가로로 돌려 볼 수 있게
        requestedOrientation = if (jong == "tonghwa") android.content.pm.ActivityInfo.SCREEN_ORIENTATION_FULL_USER else android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        if (deopgaeJong == "tonghwa" && jong != "tonghwa") JabongTonghwa.hwamyeonTteoki()
        val ap = deopgaeJong
        deopgaeJong = jong
        deopgae.removeAllViews()
        tonghwaGeul = null
        jariGeulView = null; jidoDanchu = null; jidoWeb?.destroy(); jidoWeb = null; jidoTeul = null
        if (jong.isEmpty()) {
            deopgae.visibility = View.GONE
            bon.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_AUTO
            jamgeumWi(false)
            if (ap.isNotEmpty()) boyeojugi()
            return
        }
        deopgae.visibility = View.VISIBLE
        bon.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        jamgeumWi(true)
        var cheot: View? = null
        fun deoh(v: View, lp: LinearLayout.LayoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)) {
            lp.topMargin = dp(10)
            deopgae.addView(v, lp)
            if (cheot == null) cheot = v
        }
        if (jong == "ulim") {
            val u = JabongDaegi.ulim ?: return
            deoh(jemokView(JabongUlim.jemok(u.gal, u.who)))
            if (u.mok.isNotEmpty()) deoh(geulView("길손님의 목적지 — ${u.mok}", false))
            deoh(danchuView("받기 — 곧바로 길손님 카메라 화면과 말소리가 이어집니다") { JabongDaegi.batgi() }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(110)))
            deoh(danchuView("거절 — 이번 부름은 받지 않기") { JabongDaegi.geojeol() })
        } else {
            // 2.516.14 할일장 49 (이사장님 12-28 15시 53분·55분, 아이폰과 같음) 길손 영상은 가로(16:9) — 세로로 들면 폭 가득 위에 크게, 지도는 아래 작게.
            //   폰을 가로로 돌리면 영상이 화면 대부분을 채우고 지도·글·단추는 9시 쪽 좁은 줄에 — 영상이 늘 지도보다 훨씬 큼
            val garo = resources.configuration.orientation == android.content.res.Configuration.ORIENTATION_LANDSCAPE
            val dm = resources.displayMetrics
            val g = geulView(JabongTonghwa.geul, true)
            tonghwaGeul = g
            // 자봉 2.30.0 (261024-A26, 이사장님 지시 2026-10-24) SurfaceView 에 배경색을 걸면 그 색이 영상 위를 덮어 영상이 와도 검게만 보임 — 배경색을 걸지 않음
            val v = SurfaceViewRenderer(this).apply {
                contentDescription = "길손님 카메라 화면"
            }
            //   지도는 자봉 안에 그림(카카오맵 앱으로 나가면 자봉이 뒤로 가 받는 분 목소리가 끊기던 일)
            val jw = android.webkit.WebView(this)
            jw.settings.javaScriptEnabled = true
            jw.isVerticalScrollBarEnabled = false
            jw.loadUrl("https://lvd.ada.or.kr/jabong/jari_jido.html?la=" + JabongTonghwa.jariLa + "&lo=" + JabongTonghwa.jariLo)
            val jt = FrameLayout(this)
            jt.addView(jw, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            val dop = View(this).apply { contentDescription = "길손이 자리 지도 — 누르면 지도를 크게"; isClickable = true }
            jt.addView(dop, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            val jLp = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, (dm.heightPixels * (if (garo) 0.40 else 0.18)).toInt())
            fun keugi(jidoKeuge: Boolean) {
                jLp.height = (dm.heightPixels * (if (garo) (if (jidoKeuge) 0.60 else 0.40) else (if (jidoKeuge) 0.42 else 0.18))).toInt(); jt.layoutParams = jLp
                dop.contentDescription = if (jidoKeuge) "길손이 자리 지도 — 크게 보는 중" else "길손이 자리 지도 — 누르면 지도를 크게"
                jw.evaluateJavascript("keugi()", null)
            }
            dop.setOnClickListener { keugi(true) }
            v.setOnClickListener { keugi(false) }
            jt.visibility = if (JabongTonghwa.jariIsseum) View.VISIBLE else View.GONE
            jidoWeb = jw; jidoTeul = jt
            // 자봉 2.26.0 (261017-A22, 이사장님 승인 2026-10-17) 길손님 자리 — 주소·국가지점번호·바라보는 쪽·빠르기
            val jg = geulView(JabongTonghwa.jariGeul, false)
            jariGeulView = jg
            val jd = danchuView("카카오맵 앱으로 크게 보기 — 지도 앱이 열려도 통화는 이어집니다") {
                try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(JabongTonghwa.jidoJuso()))) } catch (x: Exception) {}
            }
            jd.visibility = if (JabongTonghwa.jariIsseum) View.VISIBLE else View.GONE
            jidoDanchu = jd
            val kkeut = danchuView("통화 마치기") { JabongTonghwa.kkeutnaegi() }
            if (!garo) {
                deoh(g)
                if (JabongTonghwa.mok.isNotEmpty()) deoh(geulView("길손님의 목적지 — ${JabongTonghwa.mok}", false))
                val pok = dm.widthPixels - deopgae.paddingLeft - deopgae.paddingRight
                deoh(v, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, pok * 9 / 16))
                JabongTonghwa.hwamyeonBuchigi(v)
                deoh(geulView("폰을 가로로 돌리시면 길손님 영상이 더 크게 보입니다.", false))   // 2.516.14 (이사장님 12-28 15시 58분)
                deoh(jt, jLp)
                deoh(jg); deoh(jd); deoh(kkeut)
            } else {
                val jul = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
                val yeop = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(0, 0, dp(8), 0) }
                val yeopSeuk = ScrollView(this).apply { addView(yeop) }
                fun yeopDeoh(x: View, lp: LinearLayout.LayoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)) { lp.topMargin = dp(6); yeop.addView(x, lp) }
                yeopDeoh(g)
                if (JabongTonghwa.mok.isNotEmpty()) yeopDeoh(geulView("길손님의 목적지 — ${JabongTonghwa.mok}", false))
                yeopDeoh(jt, jLp); yeopDeoh(jg); yeopDeoh(jd); yeopDeoh(kkeut)
                jul.addView(yeopSeuk, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1.2f))
                jul.addView(v, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 3f))
                JabongTonghwa.hwamyeonBuchigi(v)
                deoh(jul, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
                if (cheot == null) cheot = g
            }
        }
        cheot?.let { omgigi(it) }
    }

    // MARK: 줄 만들기

    fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    /** 다음 판 — 카메라가 비추는 장면을 화면에(높이 240) */
    fun kameraBogi(v: View) {
        (v.parent as? ViewGroup)?.removeView(v)
        val lp = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(240))
        lp.topMargin = dp(10)
        nae.addView(v, lp)
    }

    private fun deohagi(v: View) {
        val lp = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        lp.topMargin = dp(10)
        nae.addView(v, lp)
        if (cheotJul == null) cheotJul = v
    }

    /** 2.42.0 (261129-A39, 이사장님 지시) 걷는 화면 큰 단추판 — 두 칸씩, 나이 드신 분도 찾아 누르시게 크게. 말로 알아들은 단추는 노랗게 불이 들어옴 */
    fun keunDanchuPan(names: List<String>, bul: String?, f: (String) -> Unit) {
        var i = 0
        while (i < names.size) {
            val jul = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            for (k in 0 until 2) {
                val n = names.getOrNull(i + k)
                val b = Button(this)
                if (n != null) {
                    val kyeojin = n == bul
                    b.text = n; b.isAllCaps = false; b.gravity = Gravity.CENTER
                    b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f); b.setTypeface(b.typeface, Typeface.BOLD)
                    b.setTextColor(if (kyeojin) NAM else Color.WHITE)
                    b.background = GradientDrawable().apply {
                        setColor(if (kyeojin) Color.rgb(255, 204, 0) else NAM); cornerRadius = dp(14).toFloat()
                        if (kyeojin) setStroke(dp(4), Color.rgb(200, 30, 30))
                    }
                    b.minHeight = dp(96); b.setPadding(dp(8), dp(10), dp(8), dp(10))
                    if (kyeojin) b.contentDescription = "$n, 알아들음"
                    b.setOnClickListener { nureunGeul = n; f(n) }
                } else b.visibility = View.INVISIBLE
                val lp = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                lp.marginStart = if (k == 1) dp(8) else 0
                jul.addView(b, lp)
            }
            deohagi(jul)
            i += 2
        }
    }

    private fun jemokView(t: String) = TextView(this).apply {
        text = t; setTextColor(Color.BLACK); setTextSize(TypedValue.COMPLEX_UNIT_SP, 26f); setTypeface(typeface, Typeface.BOLD)
        if (Build.VERSION.SDK_INT >= 28) isAccessibilityHeading = true
        isFocusable = true
    }

    private fun geulView(t: String, keuge: Boolean) = TextView(this).apply {
        text = t; setTextColor(Color.BLACK); setTextSize(TypedValue.COMPLEX_UNIT_SP, if (keuge) 21f else 18f)
        setLineSpacing(0f, 1.15f); isFocusable = true
    }

    private fun danchuView(t: String, f: () -> Unit) = Button(this).apply {
        text = t; isAllCaps = false; gravity = Gravity.START or Gravity.CENTER_VERTICAL
        setTextColor(Color.WHITE); setBackgroundColor(NAM); setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
        minHeight = dp(64); setPadding(dp(18), dp(8), dp(18), dp(8))
        setOnClickListener { nureunGeul = t; f() }
    }

    fun jemok(t: String) { deohagi(jemokView(t)) }

    /** 2.7.0 노란 바탕 카드 — 요령·문제·부탁처럼 눈에 또렷해야 할 글 */
    fun kadeu(t: String): TextView {
        val v = TextView(this).apply {
            text = t; setTextColor(NAM); setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f); setLineSpacing(0f, 1.15f)
            setPadding(dp(16), dp(14), dp(16), dp(14)); isFocusable = true
            background = GradientDrawable().apply { setColor(Color.argb(46, 255, 204, 0)); setStroke(dp(2), NAM); cornerRadius = dp(16).toFloat() }
        }
        deohagi(v)
        return v
    }

    /** 2.7.0 큰 글씨 한 줄(환영 인사 등) */
    fun keunGeul(t: String, sp: Float, saek: Int = NAM): TextView {
        val v = TextView(this).apply {
            text = t; setTextColor(saek); setTextSize(TypedValue.COMPLEX_UNIT_SP, sp); setTypeface(typeface, Typeface.BOLD); isFocusable = true
        }
        deohagi(v)
        return v
    }
    /** 2.11.0 꾸민 뷰(협회 로고 머리 등)를 그대로 더함 */
    fun bogi(v: View) { deohagi(v) }
    fun geul(t: String, keuge: Boolean = false): TextView { val v = geulView(t, keuge); deohagi(v); return v }
    fun danchu(t: String, f: () -> Unit): Button { val b = danchuView(t, f); deohagi(b); return b }

    /** 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 체크 단추 — 톡백이 체크됨·체크 안 됨을 읽음 */
    fun chek(t: String, kyeom: Boolean, f: (Boolean) -> Unit) {
        val c = android.widget.CheckBox(this).apply {
            text = t; isChecked = kyeom; setTextColor(Color.BLACK); setTextSize(TypedValue.COMPLEX_UNIT_SP, 21f); minHeight = dp(60)
            setOnClickListener { v -> nureunGeul = t; f((v as android.widget.CheckBox).isChecked) }
        }
        deohagi(c)
    }

    /** 시각 고르기 창 — 자정부터 분 */
    fun sigakGoreugi(b: Int, f: (Int) -> Unit) {
        android.app.TimePickerDialog(this, { _, h, m -> f(h * 60 + m) }, b / 60, b % 60, false).show()
    }

    /** 적는 칸 — 이름은 힌트로(톡백이 빈 칸에서 읽음), 적은 글은 바뀔 때마다 dameum 에 */
    fun ipryeok(t: String, gap: String, jong: Int, dameum: (String) -> Unit): EditText {
        val e = EditText(this).apply {
            hint = t
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)   // 2.7.0 크고 선명하게 — 굵은 테두리
            setTextColor(Color.BLACK)
            inputType = jong
            minHeight = dp(64)
            setPadding(dp(14), dp(10), dp(14), dp(10))
            background = GradientDrawable().apply { setColor(Color.WHITE); setStroke(dp(2), NAM); cornerRadius = dp(12).toFloat() }
            setText(gap)
            doAfterTextChanged { dameum(it?.toString() ?: "") }
        }
        deohagi(e)
        return e
    }

    /** 펼치기 — 누르면 안의 줄들이 보이고 다시 누르면 접힘 */
    fun pyeolchigi(t: String, pyeolchim: Boolean, toggle: () -> Unit) {
        danchu(if (pyeolchim) "$t 접기" else "$t 펼치기") { toggle(); dasiGeurigi() }
    }

    fun webJabong() { startActivity(Intent(this, MainActivity::class.java)) }

    /** 2.33.0 프로그램 끝내기 — 받기를 켜 두셨으면 계속 켜 둘지 여쭘 */
    fun kkeutMureum() {
        if (JabongDaegi.kyeojim) {
            AlertDialog.Builder(this).setMessage("자봉을 끝냅니다. 보아드림 받기는 계속 켜 둘까요? 켜 두시면 앱을 끝내도 길손님이 부르실 때 폰이 울립니다.")
                .setPositiveButton("네, 받기는 켜 두고 끝내기") { _, _ -> kkeutnaegi(true) }
                .setNegativeButton("아니요, 받기까지 끄고 끝내기") { _, _ -> kkeutnaegi(false) }
                .setNeutralButton("그만두기", null).show()
        } else {
            hwagin("자봉을 끝낼까요? 그리던 길은 저장됩니다.", "끝내기") { kkeutnaegi(false) }
        }
    }

    /** 저장하고 위치·걸음·소리를 모두 멈춘 뒤 앱을 닫음. badgiYuji 면 알림 칸의 긴급통화 기다림은 그대로 둠 */
    private fun kkeutnaegi(badgiYuji: Boolean) {
        Girok.namgi("jabong_kkeutnaegi", mapOf("badgi_yuji" to badgiYuji, "badgi_kyeojim" to JabongDaegi.kyeojim))
        Geurigi.jamkkan()   // 그리는 중이면 잠깐 멈춤으로 저장 — 다시 여시면 이어 그리기
        JabongBonche.jeojang()
        val dwi = {
            Sori.meomchugi()
            Wichi.meomchugi()
            MomSensor.kkeugi()
            JabongService.kkeugi(this)
            Girok.jeojang()
            finishAndRemoveTask()
        }
        if (!badgiYuji && JabongDaegi.kyeojim) JabongDaegi.swigi(true) { dwi() } else dwi()
    }

    fun hwagin(mal: String, ye: String, f: () -> Unit) {
        AlertDialog.Builder(this).setMessage(mal).setPositiveButton(ye) { _, _ -> f() }.setNegativeButton("그만두기", null).show()
    }
}

// MARK: 그리기 탭

class BongsaTab : JbHwamyeon("그리기") {
    override fun chaeugi(t: JabongActivity) {
        t.bogi(kr.or.ada.app.gilnun.HyeophoeLogo.meori(t, "길눈 자봉 — 점지도 그리기"))   // 2.11.0 협회 로고(이사장님 지시)
        if (!JbMadang.cheotGil && Geurigi.geurinGil.length() == 0 && Geurigi.sangtae == Geurigi.Sangtae.SWIM)   // 2.23.0 처음 오신 분께 한 줄
            t.keunGeul("처음이시면 내 보폭 재기를 한 번 하시고, 점지도 그리기를 누르세요. 세 가지만 알려 드립니다.", 20f)
        Ollim.julMal(t)?.let { m -> t.danchu(m) { Ollim.olligi(t) } }   // 2.12.0 새 판이 있을 때만 — 안내와 단추를 한 자리에
        t.danchu(if (JabongDaegi.geobu) "보아드림 받기 — 받지 않기로 하심" else if (JabongDaegi.kyeojim) (if (JabongDaegi.seobeoSwim) "보아드림 받기 — 지금은 협회 서버가 쉬어 울리지 않습니다" else "보아드림 받기 — 받고 있음") else "보아드림 받기 — 길손님이 도움을 청하면 전화처럼 울립니다") { t.yeolgi(HamkkeHwamyeon()) }
        t.danchu(when (Geurigi.sangtae) {
            Geurigi.Sangtae.GEOREUM -> "점지도 그리기 — 그리는 중"
            Geurigi.Sangtae.MEOMCHUM -> "점지도 그리기 — 잠깐 멈춤, 이어 그리기"
            else -> Geurigi.bowan?.takeIf { Geurigi.butak == null }?.let { "점지도 그리기 — 보완 길 ${it.second}에서 ${it.third}까지" } ?: "점지도 그리기"   // 2.22.0 보완하기
        }) { t.yeolgi(GeurigiHwamyeon()) }
        t.danchu("지금 상태 듣기") { Sori.mal(jigeumSangtae()) }
        // 2.41.0 (261126 이사장님 지시 「두 앱 모두 항상 음향신호기를 울리는 것을 기본으로」) — 둘레 음향신호기는 저절로 울리고, 손으로도
        t.danchu("음향신호기 울리기 — 신호 안내") { t.sinhogiHagi { kr.or.ada.app.gilnun.SinhogiEngine.ulligi(2) } }
        t.danchu("음향신호기 울리기 — 위치 안내") { t.sinhogiHagi { kr.or.ada.app.gilnun.SinhogiEngine.ulligi(1) } }
        t.danchu(if (Seoljeong.bopokJaem && Seoljeong.bopok > 0.2) "내 보폭 다시 재기 — 지금 ${(Seoljeong.bopok * 100).roundToInt()}센티미터" else "내 보폭 재기 — 점지도를 그리기 전에 한 번") { t.yeolgi(BopokHwamyeon()) }
        t.danchu("만남점 확인하기 — 두 점지도가 만나는 자리를 걸어서 확인") { t.yeolgi(MannamHwamyeon()) }   // 2.509.0
        if (JbBowan.mok.isNotEmpty()) t.danchu("보완 부탁 ${JbBowan.mok.size}건 — ${JbBowan.BUTAK}") { t.tabGo(3) }   // 2.13.0 보완 부탁이 있으면 한 줄
        if (JbMadang.cheotGil && 2 !in JbMadang.bon) t.danchu("더 잘 그리고 싶으시면 — 2편 점지도 그리기 동영상 보기") { JbMadang.teulgi(t, 2) }   // 2.23.0 첫 길을 올리신 뒤
    }

    companion object {
        fun jigeumSangtae(): String {
            var m = "자봉 번호 ${JabongNae.beonho}, ${JabongNae.ireum}님."
            m += if (JabongDaegi.geobu) " 보아드림 서비스는 받지 않기로 하셨습니다." else if (JabongDaegi.kyeojim) (if (JabongDaegi.seobeoSwim) " 보아드림 서비스는 지금 협회 서버가 쉬어 울리지 않습니다." else " 보아드림 서비스를 받고 있습니다.") else " 보아드림 서비스는 받지 않는 중입니다."
            if (Geurigi.sangtae != Geurigi.Sangtae.SWIM) m += " " + Geurigi.sangtaeMal()
            m += if (Seoljeong.bopokJaem && Seoljeong.bopok > 0.2) " 보폭은 ${(Seoljeong.bopok * 100).roundToInt()}센티미터입니다." else " 아직 보폭을 재지 않으셨습니다. 점지도를 그리기 전에 한 번 재 주십시오."
            val w = Wichi.jigeum
            m += if (w != null) { if (w.ochae <= 15) " 위성이 잘 잡혀 있습니다." else " 위성이 아직 흐립니다. 하늘이 트인 곳에서 잠시 기다려 주십시오." } else " 아직 위치를 받지 못했습니다."
            return m
        }
    }
}

// MARK: 긴급통화 받기 — 아이폰 JbHamkkeView 와 같음 (2.4.0 역할 셋과 긴급통화 받지 않기)

/** 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 처음 여실 때의 허락 창(cheoeum)과 같은 화면. 전체 허락과 역할 셋, 요일을 체크로 */
class HamkkeHwamyeon(private val cheoeum: Boolean = false) : JbHwamyeon(if (cheoeum) "보아드림 서비스 허락" else "보아드림 받기") {
    private var gajok = false
    private var haebong = false
    private var haeseolsa = false
    private var byeol = ""
    private var surye = ""
    private var tel = ""
    private var yoil = "0000000"
    private var si = 540
    private var kkeut = 1080
    private var beonho = ""
    private var gajokIreum = ""
    private var allim = ""
    private var allimBeon = 0
    private var boinBeon = 0
    private var hal = false
    private var bulreotda = false

    private fun bulreogi() {
        val g = JabongDaegi
        gajok = g.yGajok; haebong = g.yHaebong; haeseolsa = g.yHaeseolsa; byeol = g.byeol; yoil = g.yoil; si = g.si; kkeut = g.kkeutBun
        if (gajokIreum.isEmpty()) gajokIreum = g.gajokIreum
        bulreotda = true
    }

    private fun jigeumMal(): String {
        val g = JabongDaegi
        if (g.geobu || !(g.yGajok || g.yHaebong || g.yHaeseolsa)) return "지금은 아무 요청도 받지 않습니다. 점지도 그리기는 그대로 쓰실 수 있습니다."
        if (!g.kyeojim) return "지금은 모두 쉬는 중입니다. 어떤 요청도 울리지 않습니다."
        if (g.seobeoSwim) return "받기를 켜 두셨지만 지금은 협회 서버가 쉬어 울리지 않습니다."
        val l = ArrayList<String>()
        if (g.yGajok) l.add("가족·지인은 언제든 울립니다." + if (g.gajok.isEmpty()) " 아직 연결된 길손님이 없습니다. 아래에서 내 전화번호 뒷자리로 등록해 주십시오." else " 연결된 길손님은 " + g.gajok.joinToString(", ") { "$it 님" } + "입니다.")
        if (g.yHaebong || g.yHaeseolsa) {
            val ir = listOfNotNull(if (g.yHaebong) "자원봉사자" else null, if (g.yHaeseolsa) "현장영상해설사" else null).joinToString("와 ")
            val now = System.currentTimeMillis() / 1000
            l.add("${ir}로는 " + if (now < g.swimKkaji) "오늘은 쉽니다." else if (now < g.jigeumKkaji) "지금부터 받기를 켜 두셨습니다." else g.ttaeMal() + if ('1' in g.yoil) " 울립니다." else ".")
        }
        return l.joinToString(" ")
    }

    override fun chaeugi(t: JabongActivity) {
        if (!bulreotda) bulreogi()
        if (allim.isNotEmpty()) {
            val v = t.geul(allim, true)
            if (allimBeon != boinBeon) t.chojeom(v)   // 새 알림일 때만 커서를 그 줄로
        }
        boinBeon = allimBeon
        val g = JabongDaegi
        if (g.gajokDoem.isNotEmpty()) t.geul(g.gajokDoem, true)
        else if (g.gajokGidarim) t.geul("길손님의 확인을 기다리고 있습니다. 길손님이 길눈에서 예를 누르시면 연결됩니다.", true)
        if (cheoeum) {
            t.geul("시각장애인 길손님의 보아드림 서비스를 받으시겠습니까? 받으실 것을 체크해 주십시오. 나중에 그리기 탭의 보아드림 받기에서 언제든 바꾸실 수 있습니다.", true)
        } else {
            t.geul(jigeumMal(), true)
            val bo = g.yHaebong || g.yHaeseolsa
            if (!g.kyeojim && !g.geobu && (g.yGajok || bo)) t.danchu("다시 받기 — 쉬기를 마칩니다") { il(t, "다시 받습니다.") { f -> g.swigi(false, f) } }
            if (g.kyeojim && bo) {
                val now = System.currentTimeMillis() / 1000
                if (now < g.jigeumKkaji || now < g.swimKkaji) t.danchu("정한 시간대로 돌아가기") { il(t, "정하신 요일과 시간대로 받습니다.") { f -> g.jeonghanDaero(f) } }
                if (now >= g.jigeumKkaji) t.danchu("지금부터 받기 — 정한 시간이 아니어도 2시간 동안") { il(t, "지금부터 2시간 동안 받습니다.") { f -> g.jigeumBatgi(f) } }
                if (now >= g.swimKkaji) t.danchu("오늘은 쉬기 — 자원봉사와 해설 요청만 쉬고 가족·지인은 울립니다") { il(t, "오늘 자정까지 쉽니다. 가족·지인의 요청은 그대로 울립니다.") { f -> g.oneulSwigi(f) } }
            }
        }
        if (!cheoeum && (g.yHaebong || g.yHaeseolsa)) t.danchu("내 보아드림 서비스 봉사 실적 듣기") {
            if (!hal) { hal = true; g.naeSiljeok { m -> hal = false; allyeo(t, m) } }
        }
        t.geul("받으실 역할", true)
        t.chek("전체 허락 — 아래 세 가지 모두", gajok && haebong && haeseolsa) { gajok = it; haebong = it; haeseolsa = it; t.dasiGeurigi() }
        t.chek("가족·지인 — 언제든 울립니다", gajok) { gajok = it; t.dasiGeurigi() }
        t.chek("자원봉사자 — 교육을 마치신 분, 정한 시간에만 울립니다", haebong) { haebong = it; t.dasiGeurigi() }
        t.chek("현장영상해설사 — 협회 해설사, 정한 시간에만 울립니다", haeseolsa) { haeseolsa = it; t.dasiGeurigi() }
        if (haebong || haeseolsa) {
            t.ipryeok("길손님이 들으실 별명 — 실명은 나오지 않습니다", byeol, InputType.TYPE_CLASS_TEXT) { byeol = it }
            if (haebong && !g.yHaebong) t.ipryeok("자원봉사자 수료 번호 — 협회에서 받으신 번호", surye, InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS) { surye = it }
            if (haeseolsa && !g.yHaeseolsa) t.ipryeok("해설사 전화번호 — 협회에 등록하신 번호, 확인에만 씁니다", tel, InputType.TYPE_CLASS_PHONE) { tel = it }
            t.geul("받으실 요일", true)
            t.chek("매일", '0' !in yoil) { yoil = (if (it) "1" else "0").repeat(7); t.dasiGeurigi() }
            for (n in 0..6) t.chek(g.yoilIreum[n], yoil[n] == '1') { v -> yoil = yoil.substring(0, n) + (if (v) "1" else "0") + yoil.substring(n + 1); t.dasiGeurigi() }
            t.geul("받으실 시간", true)
            t.chek("하루 내내", si == kkeut) { if (it) { si = 0; kkeut = 0 } else { si = 540; kkeut = 1080 }; t.dasiGeurigi() }
            if (si != kkeut) {
                t.danchu("시작 시각 — ${g.sigakMal(si)}. 누르면 바꿉니다") { t.sigakGoreugi(si) { si = it; t.dasiGeurigi() } }
                t.danchu("끝 시각 — ${g.sigakMal(kkeut)}. 누르면 바꿉니다") { t.sigakGoreugi(kkeut) { kkeut = it; t.dasiGeurigi() } }
                if (si > kkeut) t.geul("밤을 넘겨 다음 날 ${g.sigakMal(kkeut)}까지 받습니다.")
            }
        }
        t.danchu(if (cheoeum) "이대로 허락하기" else "이대로 저장하기") { jeojang(t) }
        if (cheoeum) t.danchu("나중에 정하기 — 지금은 바꾸지 않습니다") { machim(t) }
        else {
            if (gajok) {
                t.geul("가족·지인으로 등록 — 내 전화번호 뒷자리로. 길손님이 길눈의 가족·지인 명단에 내 이름과 전화번호를 먼저 적어 두셔야 합니다.", true)
                t.ipryeok("내 휴대전화 번호 뒷자리 4개", beonho, InputType.TYPE_CLASS_NUMBER) { beonho = it }
                t.ipryeok("길손님이 부르실 내 이름 — 보기: 큰딸, 김철수", gajokIreum, InputType.TYPE_CLASS_TEXT) { gajokIreum = it }
                t.danchu("가족·지인으로 등록하기") { gajokDeungrok(t) }
            }
            if (g.kyeojim) t.danchu("배터리 아끼기에서 자봉 빼기 — 화면이 꺼져도 늦지 않게 울리도록") { t.baeteoriYeojjum() }
        }
    }

    private fun machim(t: JabongActivity) { JabongDaegi.heorakHam = true; t.tabGo(0) }

    private fun allyeo(t: JabongActivity, m: String) { allim = m; allimBeon += 1; if (t.wiHwamyeon === this) t.dasiGeurigi() }

    private fun il(t: JabongActivity, m: String, f: (() -> Unit) -> Unit) {
        if (hal) return
        hal = true
        f { hal = false; allyeo(t, if (JabongDaegi.seobeoSwim) "협회 서버가 쉬고 있어 아직 전하지 못했습니다. 앱을 다시 여시면 새로 전합니다." else m) }
    }

    private fun jeojang(t: JabongActivity) {
        if (hal) return
        if ((haebong || haeseolsa) && '1' !in yoil) { allyeo(t, "받으실 요일을 하나 이상 체크해 주십시오."); return }
        hal = true
        allyeo(t, "잠시만요, 저장하고 있습니다.")
        val il = {
            JabongDaegi.jeojang(gajok, haebong, haeseolsa, byeol, surye, tel, yoil, si, kkeut) { m ->
                hal = false
                if (m.isEmpty()) {
                    bulreogi()
                    val geul = "저장했습니다. " + jigeumMal()
                    if (cheoeum) { Sori.mal(geul); machim(t) } else allyeo(t, geul)
                    if (JabongDaegi.kyeojim) t.baeteoriYeojjum()
                } else allyeo(t, m.joinToString(" ") + if (JabongDaegi.yGajok && gajok) " 가족·지인 받기는 저장했습니다." else "")
            }
        }
        // 카메라·마이크·알림 허락을 지금 받아 둠 — 통화 때 허용 창을 찾는 일이 없게
        if (gajok || haebong || haeseolsa) t.tonghwaHeorak { il() } else il()
    }

    private fun gajokDeungrok(t: JabongActivity) {
        if (hal) return
        hal = true
        allyeo(t, "잠시만요, 등록하고 있습니다.")
        t.tonghwaHeorak {
            JabongDaegi.gajokDeungrok(beonho, gajokIreum) { why ->
                hal = false
                if (why != null) allyeo(t, why)
                else {
                    gajok = true
                    if (beonho.filter { it.isDigit() }.length == 4) allyeo(t, "길손님께 청했습니다. 길손님이 길눈에서 예를 누르시면 연결되고, 알려 드리겠습니다.")
                    else allyeo(t, "등록되었습니다. ${JabongDaegi.gajok.lastOrNull() ?: "길눈"} 님이 화상통화를 요청하시면 이 폰이 전화처럼 울립니다.")
                    t.baeteoriYeojjum()
                }
            }
        }
    }
}

// MARK: 점지도 그리기 — 아이폰 GeurigiView 와 같음

class GeurigiHwamyeon : JbHwamyeon("점지도 그리기") {
    private var pyeolchim = false
    private val bk = BolgeoriKan()   // 2.9.0 볼거리 표시
    private var gilPyeol = false
    private var gilJjok = 0
    private var gyedanSu = ""
    private var apMureum: Geurigi.Mureum? = null
    private var apAllim = ""
    private var allimJul: TextView? = null
    private var teul = ""
    private var chulbal = ""   // 2.11.0 출발지·도착지 이름 직접 넣기
    private var dochak = ""

    /** 지금 화면의 틀(단추가 달라지는지 가리는 열쇠) */
    private fun teulNow(): String = "${Geurigi.sangtae}|${System.identityHashCode(Geurigi.mureum)}|${Geurigi.malDeutneun}|${Geurigi.majimakGyedan != null}|${Geurigi.geurinGil.length()}|${Geurigi.allim.isEmpty()}|${Geurigi.olliJung}|${Geurigi.majimakId}|${Seoljeong.malKyeojim}|${JbMunBeonho.kyeojim}|${Geurigi.deureunMal}|${Geurigi.deureunGyeol}|${Geurigi.banggeumIreum}|${Geurigi.deureunMotalm}|${Geurigi.yeolinJjak()}|${Geurigi.garaeIdx}"   // 다음 판 — 확인 칸·지금 상황 단추가 바뀌면 화면을 다시 그림

    /** 틀이 그대로이고 알림 글만 바뀌었으면 그 줄만 고쳐 쓰고 참 */
    fun geulMan(): Boolean {
        val v = allimJul ?: return false
        if (teulNow() != teul || !v.isAttachedToWindow) return false
        v.text = Geurigi.allim
        apAllim = Geurigi.allim
        return true
    }

    override fun chaeugi(t: JabongActivity) {
        if (!JbMunBeonho.kyeojim) t.window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)   // 2.45.0 문 번호 읽기를 마치면 화면 켜 두기도 풂
        teul = teulNow()
        allimJul = null
        // 폰이 여쭙는 말과 답하는 단추는 한 자리에
        val m = Geurigi.mureum
        if (m != null) {
            val v = t.geul(m.mal, true)
            if (m !== apMureum) t.chojeom(v)
            t.danchu(m.danchu) { Geurigi.dap(true) }
            t.danchu("아니오 — 남기지 않기") { Geurigi.dap(false) }
        }
        apMureum = m
        if (Geurigi.allim.isNotEmpty()) {
            val v = t.geul(Geurigi.allim, true)
            allimJul = v
            if (Geurigi.allim != apAllim) t.gibon(v)   // 누른 단추가 사라졌거나 저절로 바뀐 알림이면 커서를 이 줄로
        }
        apAllim = Geurigi.allim
        // 2.11.0 방금 마친 길 — 안내 바로 아래에 올리기 단추
        val mid = Geurigi.majimakId
        if (Geurigi.sangtae == Geurigi.Sangtae.SWIM && mid != null && Geurigi.gilChatgi(mid)?.optBoolean("olim", false) == false) {
            t.danchu(if (Geurigi.olliJung) "올리는 중입니다" else "아직 못 올린 길 올리기 — 협회 점검을 거쳐 길눈에 실림") { if (!Geurigi.olliJung) Geurigi.olligi(mid) }   // 다음 판 — 저절로 올리지 못했을 때만 보임
        }
        // 2.44.0 (자봉 4단계) 다 걸은 뒤 읽기 — 남긴 표시를 차례로 다시 듣기
        if (Geurigi.sangtae == Geurigi.Sangtae.SWIM && mid != null && Geurigi.majimakGil() != null) {
            t.danchu("방금 그린 길 차례로 다시 듣기") { Sori.mal(Geurigi.gilIlgiMal(Geurigi.majimakGil())) }
        }
        when (Geurigi.sangtae) {
            Geurigi.Sangtae.SWIM -> sijakJeon(t)
            Geurigi.Sangtae.GEOREUM -> georeumJung(t)
            Geurigi.Sangtae.MEOMCHUM -> {
                t.danchu("다시 걷기") { Geurigi.dasiGeotgi() }
                t.danchu("다 걸었습니다 — 여기까지로 마치기") { Geurigi.kkeut() }
                t.danchu("지금 상태 듣기") { Geurigi.sangtaeAllim() }
            }
        }
    }

    private fun sijakJeon(t: JabongActivity) {
        if (!JbMadang.cheotGil && Geurigi.geurinGil.length() == 0) JbMadang.cheotGilKan(t)   // 2.23.0 처음 걷는 분께 세 가지만(문제 없이)
        Geurigi.butak?.let { b ->   // 2.14.0 길손님 부탁 길 — 안내와 그만두기 단추를 한 자리에
            t.geul("길손님 부탁 길: ${if (NnButak.wiseongJari(b.second)) "출발지 이름 확인 필요" else b.second} → ${b.third}. 걷기 시작을 누르시면 이 이름이 들어갑니다.", true)
            t.danchu("부탁 길 그만두기 — 그냥 그리기") { Geurigi.butakGeumanduggi(); t.dasiGeurigi() }
            if (Geurigi.butakMok != null) t.geul("출발 자리에서 걷기 시작을 누르시면 AI 밑그림을 받아 들려 드립니다. " + JbMit.gyoyuk)   // 2.21.0
        }
        if (Geurigi.butak == null) Geurigi.bowan?.let { w ->   // 2.22.0 보완하기 — 안내와 그만두기 단추를 한 자리에
            t.geul("보완 길: ${w.second} → ${w.third}. 걷기 시작을 누르시면 이 이름이 들어갑니다. 같은 출발지와 도착지로 올려 협회 점검을 통과하면 보완 완료가 됩니다.", true)
            t.danchu("보완 그만두기 — 그냥 그리기") { Geurigi.bowanGeumanduggi(); t.dasiGeurigi() }
        }
        if (Geurigi.butak == null && Geurigi.bowan == null) JbGadeuk.kan(t)   // 2.509.0 열 번 넘게 그린 길이면 다른 길을 부탁드림
        if (Seoljeong.bopokJaem && Seoljeong.bopok > 0.2 && JbBopok.isanghanga(Seoljeong.bopok)) {   // 2.505.0 이상한 보폭으로 그리지 않게 바로 위에서 알림
            t.geul("지금 보폭이 ${JbBopok.cm(Seoljeong.bopok)}센티미터로 보통 어른 걸음과 많이 다릅니다. 이대로 그리시면 점지도의 거리가 틀어질 수 있습니다.", true)
            t.danchu("보폭 다시 재기 — 먼저 하시기를 권합니다") { t.yeolgi(BopokHwamyeon()) }
        }
        if (Seoljeong.bopokJaem && Seoljeong.bopok > 0.2) t.danchu("걷기 시작 — 출발 자리 주소는 저절로 적습니다") {
            // 2.10.0 표시마다 짧게 말 남기기가 켜져 있으면 마이크 허락을 먼저 여쭘(허락이 없어도 그리기는 됨)
            val cb = chulbal; chulbal = ""
            if (JbMalgeotgi.sseunda(t)) t.maikHeorak("걸으며 말로 표시하려면") { Geurigi.sijak(cb) }   // 2.42.0 말하며 걷기(허락이 없어도 단추로 그림)
            else if (Tomak.kyeojim(t)) t.maikHeorak("걸으며 하시는 말을 녹음하려면") { Geurigi.sijak(cb) } else Geurigi.sijak(cb)   // 261019 이사장님 승인 「1」 — 목소리 토막 까닭
        }
        else t.danchu("먼저 내 보폭 재기 — 보폭이 있어야 그릴 수 있습니다") { t.yeolgi(BopokHwamyeon()) }
        if (Seoljeong.bopokJaem && Seoljeong.bopok > 0.2) t.ipryeok("출발지 이름 — 넣지 않으면 위성 주소", chulbal, InputType.TYPE_CLASS_TEXT) { chulbal = it }   // 2.11.0
        if (Seoljeong.bopokJaem && Seoljeong.bopok > 0.2 && Geurigi.butak == null && Geurigi.bowan == null) yeokKan(t)   // 2.45.0 (자봉 6단계)
        t.danchu("지금 상태 듣기") { Geurigi.sangtaeAllim() }
        val mok = Geurigi.geurinGil
        if (mok.length() > 0) {
            t.danchu(if (gilPyeol) "그린 길 ${mok.length()}개 접기" else "그린 길 ${mok.length()}개 펼치기 — 눌러서 올리기·지우기") { gilPyeol = !gilPyeol; gilJjok = 0; t.dasiGeurigi() }
            if (gilPyeol) {
                // 다섯 개씩 — 아래에 더 보기, 그 아래에 이전 보기. 펼치면 커서를 첫 줄로
                val sijak = gilJjok * 5
                for (i in sijak until minOf(sijak + 5, mok.length())) {
                    val o = mok.optJSONObject(i) ?: continue
                    val id = o.optString("id")
                    val v = t.danchu(Geurigi.gilJul(o)) { t.yeolgi(GrinGilHwamyeon(id)) }   // 2.11.0 줄을 누르면 그 길의 올리기·지우기·이름 고치기
                    if (i == sijak) t.chojeom(v)
                }
                if (sijak + 5 < mok.length()) t.danchu("더 보기") { gilJjok += 1; t.dasiGeurigi() }
                if (gilJjok > 0) t.danchu("이전 보기") { gilJjok -= 1; t.dasiGeurigi() }
            }
        }
        t.geul("걷기를 시작하면 마이크가 켜집니다. 걸으시면서 단추에 적힌 말로 말씀하시면 그 자리에 표시가 남고, 화면의 같은 단추에 불이 들어옵니다. 말 대신 단추를 누르셔도 됩니다. 꺾이는 곳, 계단, 건널목, 문에 닿는 순간 표시를 남기시면 됩니다. 단추에 없는 것도 말로 표시를 누르고 말씀하시면 그 말 그대로 남길 수 있습니다. 걸으시면서 하시는 말은 모두 녹음됩니다. 표시를 남긴 뒤 10초 안에 하신 첫마디는 시각장애인이 그 자리에서 들으시고, 나머지는 협회가 점지도를 다듬을 때만 씁니다. 사사로운 이야기를 하실 때는 잠깐 멈춤을 누르십시오. 그리는 동안 폰은 방향을 말하거나 되묻지 않습니다. 말씀하시거나 누르신 것은 그대로 남고 짧게 진동합니다. 틀렸으면 아니야라고 하시거나 방금 표시 빼기를 누르십시오.")
        bk.geurigi(t)
    }

    // MARK: 2.45.0 (261130-A42, 이사장님 지시 자봉 6단계) 지하철역 안 그리기 — 정해진 자리에서 정해진 자리까지 한 토막

    private var yeokPyeol = false

    private fun yeokKan(t: JabongActivity) {
        t.pyeolchigi("지하철역 안 그리기 — 출구, 개찰구, 승강장 사이를 한 토막씩", yeokPyeol) { yeokPyeol = !yeokPyeol }
        if (!yeokPyeol) return
        // 다음 판(이사장님 결정 2026-12-01 「1」) 자봉은 이미 출구 앞에 선 봉사자 — 둘레 출구 목록을 늘어놓지 않고 지금 선 출구 하나를 정해 출발 도장.
        //   도착은 미리 고르지 않음 — 봉사자가 「여기가 끝」을 찍는 자리가 도착
        // 다음 판(이사장님 결정 2026-12-01 「1」 걷는 데 위성 금지) 위성으로 출구를 짐작하지 않음 — 봉사자가 역 이름과 출구 번호를 넣고, 역 이름은 이름으로만 확인
        t.geul("지금 서 계신 출구 앞에서 시작합니다. 역 이름과 출구 번호를 넣어 주십시오. 출구 번호는 출구 기둥이나 안내판에 있습니다. 위성은 쓰지 않습니다. 도착은 미리 고르지 않습니다. 다 걸으신 자리에서 여기가 끝을 누르시면 그 자리가 도착이 됩니다.")
        if (JbYeok.chulJong.isEmpty()) JbYeok.chulJong = "출구"
        t.ipryeok("역 이름 — 예: 약수", JbYeok.yeok, InputType.TYPE_CLASS_TEXT) { JbYeok.yeok = it.trim() }
        t.danchu(if (JbYeok.chatneunJung) "역 이름 확인하는 중입니다" else "역 이름 확인") {
            JbYeok.hwagin { mal -> Sori.mal(mal); t.dasiGeurigi() }
        }
        if (JbYeok.yeokHoseon.size > 1) for (h in JbYeok.yeokHoseon) t.danchu("호선: $h" + if (JbYeok.hoseon == h) " — 골랐음" else "") {
            JbYeok.hoseon = h; Sori.mal("${h}로 골랐습니다."); t.dasiGeurigi()
        }
        t.ipryeok("호선 — 예: 3호선(모르면 비움)", JbYeok.hoseon, InputType.TYPE_CLASS_TEXT) { JbYeok.hoseon = it.trim() }
        t.geul("지금 선 자리 — " + JbYeok.jariIreum(JbYeok.yeok, JbYeok.chulJong, JbYeok.chulBeon))
        t.ipryeok(JbYeok.beonMal(JbYeok.chulJong), JbYeok.chulBeon, InputType.TYPE_CLASS_TEXT) { JbYeok.chulBeon = it.trim() }
        val chul = JbYeok.jariIreum(JbYeok.yeok, JbYeok.chulJong, JbYeok.chulBeon)
        t.danchu(if (JbYeok.junbiDoem()) "맞습니다 — ${chul} 앞에서 시작" else "시작 — 아직 넣을 것이 남았습니다") {
            if (!JbYeok.junbiDoem()) { Sori.mal(JbYeok.bijin()); return@danchu }
            val ci = JbYeok.jariIreum(JbYeok.yeok, JbYeok.chulJong, JbYeok.chulBeon)
            val y = JbYeok.gilJeongbo()
            JbYeok.chulBeon = ""   // 다음 토막은 그 자리에서 새로 넣게(옛 번호가 남아 있지 않게)
            if (JbMalgeotgi.sseunda(t)) t.maikHeorak("걸으며 말로 표시하려면") { Geurigi.sijak(ci, y, "") } else Geurigi.sijak(ci, y, "")
        }
        // 역 안에서 이어 그릴 때 — 출구가 아닌 자리(개찰구·승강장 등)에서 시작
        t.pyeolchigi("출구가 아닌 자리에서 시작하기 — 개찰구, 승강장 타는 곳 등", yeokJikjeop) { yeokJikjeop = !yeokJikjeop }
        if (!yeokJikjeop) return
        for (j in JbYeok.JARI) t.danchu("지금 선 자리: $j" + if (JbYeok.chulJong == j) " — 골랐음" else "") { JbYeok.chulJong = j; JbYeok.chulBeon = ""; Sori.mal("${j}로 골랐습니다. " + JbYeok.beonMal(j)); t.dasiGeurigi() }
    }
    private var yeokJikjeop = false

    private var garaeBeon = ""
    /** 다음 판 갈래 넣기 화면 */
    private fun garaeNeokiHwamyeon(t: JabongActivity) {
        val jigeum = Geurigi.garaeMal()
        t.geul("갈래 넣기 — " + (if (jigeum.isEmpty()) "아직 넣은 갈래가 없습니다." else "지금까지 $jigeum.") +
            (if (Geurigi.garaeSi > 0) " ${Geurigi.garaeSi}시 쪽에 무엇이 있는지 골라 주십시오." else " 먼저 시계 방향을 고르십시오. 말로 2시 엘리베이터, 9시 내려가는 계단처럼 하셔도 됩니다."), true)
        if (Geurigi.garaeSi == 0) {
            t.keunDanchuPan((1..12).map { "${it}시" }, JbMalgeotgi.bulIreum()) { n ->
                Geurigi.garaeSi = n.removeSuffix("시").toIntOrNull() ?: 0
                Geurigi.hwamyeonMal("${Geurigi.garaeSi}시 쪽입니다. 무엇이 있는지 골라 주십시오."); t.dasiGeurigi()
            }
        } else {
            val si = Geurigi.garaeSi
            val mok = Geurigi.yeokGarae + (if (Geurigi.yeokMode) Geurigi.GARAE_JONG else Geurigi.GARAE_BAKKAT)
            if (garaeBeon.isNotEmpty()) {   // 출구 번호·승강장 방면 넣기
                var b = ""
                val e = t.ipryeok(if (garaeBeon == "출구") "몇 번 출구입니까 — 예: 5" else "어느 방면 승강장입니까 — 예: 금호 방면(모르면 비움)", "", InputType.TYPE_CLASS_TEXT) { b = it }
                t.chojeom(e)
                t.danchu("넣기") {
                    val v = b.trim()
                    Geurigi.garaeNeoki(si, if (garaeBeon == "출구") (if (v.isEmpty()) "출구" else "${v.removeSuffix("번 출구").removeSuffix("번")}번 출구") else (if (v.isEmpty()) "승강장" else "$v 승강장"))
                    garaeBeon = ""; t.dasiGeurigi()
                }
                t.danchu("그만 — 갈래 고르기로") { garaeBeon = ""; t.dasiGeurigi() }
                return
            }
            t.keunDanchuPan(mok, null) { gal ->
                if (gal == "출구" || gal == "승강장") { garaeBeon = gal; t.dasiGeurigi() }
                else { Geurigi.garaeNeoki(si, gal); t.dasiGeurigi() }
            }
            t.danchu("말로 넣기 — ${si}시 쪽에 있는 것을 말씀하십시오") {
                t.maikHeorak { ok -> if (ok) Geurigi.malloGarae() else Geurigi.hwamyeonMal("말로 넣으려면 마이크와 음성 인식 허락이 필요합니다.") }
            }
            t.danchu("시계 방향 다시 고르기") { Geurigi.garaeSi = 0; t.dasiGeurigi() }
        }
        if (jigeum.isNotEmpty()) t.danchu("방금 넣은 갈래 빼기") { Geurigi.garaeBbaegi(); t.dasiGeurigi() }
        t.danchu("갈래 다 넣었습니다 — 이어 걷기") { Geurigi.garaeKkeut(); t.dasiGeurigi() }
    }

    private fun georeumJung(t: JabongActivity) {
        // 다음 판 갈림길 갈래 넣기 — 시계 방향 큰 단추 열두 개, 고르면 갈래 단추, 몇 개든, 시간 제한 없이
        if (Geurigi.garaeIdx >= 0) { garaeNeokiHwamyeon(t); return }
        // 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) — 지금 필요한 것부터 가까이, 관계있는 것끼리 묶어서
        // ⓪ 2.505.0 (261218-A50, 이사장님 지시 12-17) 녹음 중 — 간단한 표시 한 줄. 마이크가 막혀 있으면 그 자리에서 바로 켜러 감
        if (JbNokeum.dolda) t.geul("● 녹음 중" + if (JbNokeum.baro || !JbMalgeotgi.sseunda(t)) "" else " — 이 폰에서는 표시를 단추로 남겨 주십시오", true)
        else if (Tomak.kyeojim(t)) {
            if (!JbNokeum.heorakItda(t)) {
                t.geul("녹음되지 않고 있습니다. 마이크 허락이 꺼져 있습니다.", true)
                t.danchu("마이크 켜기 — 설정 열기") {
                    if (androidx.core.app.ActivityCompat.shouldShowRequestPermissionRationale(t, android.Manifest.permission.RECORD_AUDIO)) t.maikHeorak("걸으며 하시는 말을 녹음하려면") { ok -> if (ok) Geurigi.maikSaero() }
                    else kr.or.ada.app.gilnun.SeoljeongDanyeo.yeolgi(t, kr.or.ada.app.gilnun.SeoljeongDanyeo.Jong.MAIK, "마이크 켜기")   // 2.507.0
                }
            } else {
                t.geul("녹음되지 않고 있습니다. 다른 앱이 마이크를 쓰고 있을 수 있습니다.", true)
                t.danchu("녹음 다시 시작") { Geurigi.maikSaero() }
            }
        }
        // ① 방금 들은 말·방금 남긴 것 — 맨 위에서 보고 바로 밑 단추로 빼거나 고침
        if (Geurigi.deureunMal.isNotEmpty() || Geurigi.deureunGyeol.isNotEmpty()) {
            t.jemok("방금 들은 말")
            t.geul(if (Geurigi.deureunMal.isNotEmpty()) "「${Geurigi.deureunMal}」" else "단추로 남김", true)
            if (Geurigi.deureunGyeol.isNotEmpty()) t.geul(Geurigi.deureunGyeol, true)
            // 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 단추로 남긴 것은 누른 단추 묶음 바로 밑에서 고침 — 여기는 말로 남긴 것만
            if (gochimMukkeum() == null) Geurigi.banggeumIreum?.let { nm ->
                t.danchu("방금 것 빼기 — $nm") { Geurigi.banggeumBbaegi() }
                t.danchu("말로 다시 고치기 — $nm 자리에서") {
                    t.maikHeorak { ok -> if (ok) Geurigi.malloPyosi(1) else Geurigi.hwamyeonMal("말로 고치려면 마이크와 음성 인식 허락이 필요합니다.") }
                }
            }
            if (Geurigi.deureunMotalm) {
                t.danchu("들은 말 그대로 표시로 남기기") { Geurigi.motalmNamgigi() }
                t.danchu("말로 다시 하기 — 그 말을 한 자리에") {
                    t.maikHeorak { ok -> if (ok) Geurigi.malloPyosi(1) else Geurigi.hwamyeonMal("말로 하려면 마이크와 음성 인식 허락이 필요합니다.") }
                }
            }
        }
        // 2.35.0 저절로 남긴 뒤 30초 동안 — 틀렸으면 바로 뺌
        if (Geurigi.jadongMa > 0L && System.currentTimeMillis() - Geurigi.jadongMa < 30_000) t.danchu("방금 저절로 남긴 표시 빼기") { Geurigi.jadongBbaegi() }
        // ② 지금 상황 — 계단·에스컬레이터·엘리베이터·횡단보도 안이면 그 끝을 맨 앞에
        Geurigi.yeolinJjak()?.let { (kkeut, jong) ->
            t.jemok("지금 $jong 중")
            t.keunDanchuPan(listOf(kkeut), JbMalgeotgi.bulIreum()) { Geurigi.danchuPyosi(it) }
            if (jong == "계단") t.danchu("계단 칸 수 말하기 — 예: 16, 16, 13") {
                t.maikHeorak { ok -> if (ok) Geurigi.malloPyosi(2) else Geurigi.hwamyeonMal("말로 하려면 마이크와 음성 인식 허락이 필요합니다.") }
            }
            if (jong == "엘리베이터") t.keunDanchuPan(JbYeok.CHEUNG, null) { Geurigi.danchuPyosi(it) }
        }
        // ③ 역 안 — 카메라(장면·문 번호 읽기·동영상)는 확인 칸 바로 밑
        if (Geurigi.yeokMode) {
            JbMunBeonho.hwamyeon?.let { v -> if (JbMunBeonho.kyeojim) t.kameraBogi(v) }   // 카메라가 비추는 장면
            if (JbMunBeonho.kyeojim) t.danchu("카메라 — 켜짐(장면·문 번호 읽기·동영상), 누르면 끔") {
                JbMunBeonho.kkeugi(); t.window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                Geurigi.hwamyeonMal("카메라를 껐습니다."); t.dasiGeurigi()
            } else t.danchu("카메라 — 꺼짐, 누르면 켬(장면·문 번호 읽기·동영상)") { t.munBeonhoKyeogi(true) }
        }
        // ④ 큰 단추 — 걸으며 만나는 차례로 묶고 묶음마다 제목(톡백 제목 이동으로 건너뜀). 단추 글자가 곧 말로 할 말
        val bul = JbMalgeotgi.bulIreum()
        val gochimI = gochimMukkeum()
        for ((mi, mk) in (if (Geurigi.yeokMode) JbYeok.MUKKEUM else Geurigi.MUKKEUM).withIndex()) {
            val (jemok, mok) = mk
            t.jemok(jemok)
            t.keunDanchuPan(mok, bul) { Geurigi.danchuPyosi(it) }
            // 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 방금 누른 단추의 묶음 바로 밑에 고치기 칸 — 맨 위나 맨 아래 펼치기까지 찾아가지 않게
            if (gochimI == mi) Geurigi.banggeumIreum?.let { gochimKan(t, it) }
            // 바깥 길 — 음향신호기는 횡단보도 묶음 바로 밑
            if (!Geurigi.yeokMode && jemok == "횡단보도") t.danchu("음향신호기 울리기 — 신호 안내") { t.sinhogiHagi { kr.or.ada.app.gilnun.SinhogiEngine.ulligi(2) } }   // 2.41.0
        }
        // ⑤ 마치기 — 늘 같은 자리. 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 출발지·도착지 이름 적기를 펼치기 맨 아래에서 마치기 바로 위로(도착지가 주소로 남지 않게)
        t.jemok("출발지·도착지 이름")
        t.ipryeok("출발지 이름 — 지금 " + Geurigi.gilFrom.ifEmpty { "없음" }, chulbal, InputType.TYPE_CLASS_TEXT) { chulbal = it }
        t.ipryeok("도착지 이름 — 예: 서울특별시의회 본관 입구", dochak, InputType.TYPE_CLASS_TEXT) { dochak = it }
        t.danchu("이름 적기") {
            if (chulbal.isBlank() && dochak.isBlank()) Geurigi.hwamyeonMal("적을 이름을 먼저 넣어 주십시오.")
            else { Geurigi.ireumGochigi(null, chulbal, dochak); chulbal = ""; dochak = "" }
        }
        t.danchu(if (Geurigi.yeokMode) "여기가 끝 — 다 걸었습니다" else "다 걸었습니다") { Geurigi.kkeut() }   // 다음 판 — 역 안은 찍는 자리가 도착
        // 말하며 걷기로 마이크가 켜져 있으면 「말로 표시」 단추는 필요 없음
        if (!JbMalgeotgi.bada) t.danchu(if (Geurigi.malDeutneun) "말로 표시 — 듣는 중" else "말로 표시 — 누르고 계단 시작처럼 말씀하십시오") {
            t.maikHeorak { ok -> if (ok) Geurigi.malloPyosi() else Geurigi.hwamyeonMal("말로 표시하려면 마이크와 음성 인식 허락이 필요합니다.") }
        }
        // ⑥ 바깥 길에서만 — 지도(눈으로 보시는 분께, 톡백에는 가림)·볼거리. 역 안은 위성이 닿지 않아 뺌
        if (!Geurigi.yeokMode) {
            JbJido.bogi(t) { Geurigi.jidoJigeum() }   // 2.21.0
            bk.geurigi(t)   // 2.9.0
        }
        // ⑦ 맨 아래 — 켜고 끄는 설정과 그 밖의 표시
        t.pyeolchigi("다른 표시와 도구", pyeolchim) { pyeolchim = !pyeolchim }
        if (pyeolchim) {
            if (Geurigi.yeokMode) for (n in (JbYeok.CHEUNG + Geurigi.MARKS).filter { it !in JbYeok.KEUN_DANCHU && JbYeok.danchuIreum(it) !in JbYeok.KEUN_DANCHU }.distinct()) t.danchu(n) { Geurigi.danchuPyosi(n) }   // 2.45.0 층 표시가 먼저
            else for (n in Geurigi.MARKS.filter { it !in Geurigi.KEUN_DANCHU }) t.danchu(n) { Geurigi.danchuPyosi(n) }
            t.danchu("지금 상태 듣기") { Geurigi.sangtaeAllim() }
            t.danchu("잠깐 멈춤") { Geurigi.jamkkan() }
            // 2.42.0 말하며 걷기 켜고 끄기(처음 켬)
            t.danchu("말하며 걷기 — " + if (JbMalgeotgi.sseunda(t)) "켜짐, 누르면 끔" else "꺼짐, 누르면 켬") {
                val v = !JbMalgeotgi.sseunda(t)
                JbMalgeotgi.sseugi(t, v)
                if (v) t.maikHeorak("걸으며 말로 표시하려면") { Geurigi.maikSaero() } else Geurigi.maikSaero()
                Geurigi.hwamyeonMal(if (v) "말하며 걷기를 켰습니다." else "말하며 걷기를 껐습니다. 단추로 표시해 주십시오.")
                t.dasiGeurigi()
            }
            // 2.11.0 안내 말소리 끄기 — 끄면 톡백이 화면 글자를 읽음(설정의 말소리와 같은 스위치)
            t.danchu("안내 말소리 — " + if (Seoljeong.malKyeojim) "켜짐, 누르면 끔" else "꺼짐, 누르면 켬") {
                Seoljeong.malKyeojim = !Seoljeong.malKyeojim
                if (Seoljeong.malKyeojim) Geurigi.hwamyeonMal("안내 말소리를 켰습니다.") else Sori.tokbaek?.invoke("안내 말소리를 껐습니다. 화면 글자로 알려 드립니다.")
                t.dasiGeurigi()
            }
            t.danchu("꺾임·굽은 길 저절로 남기기 — " + if (Geurigi.kkeokJadong(t)) "켜짐, 누르면 끔" else "꺼짐, 누르면 켬") {   // 2.35.0
                val v = !Geurigi.kkeokJadong(t); Geurigi.kkeokJadongKyeogi(t, v)
                Geurigi.hwamyeonMal(if (v) "꺾임과 굽은 길 저절로 남기기를 켰습니다. 몸이 돈 것을 폰이 알아채 남깁니다." else "꺾임과 굽은 길 저절로 남기기를 껐습니다.")
                t.dasiGeurigi()
            }
            t.danchu("꺾임 여쭙기 — " + if (Geurigi.kkeokMutgi(t)) "켜짐, 누르면 끔" else "꺼짐, 누르면 켬") {
                val v = !Geurigi.kkeokMutgi(t); Geurigi.kkeokMutgiKyeogi(t, v)
                Geurigi.hwamyeonMal(if (v) "꺾임 여쭙기를 켰습니다. 방향이 크게 바뀌면 먼저 여쭙니다." else "꺾임 여쭙기를 껐습니다.")
                t.dasiGeurigi()
            }
            t.danchu("AI 밑그림 꺾는 곳 미리 알림 — " + if (JbMit.allimKyeojim(t)) "켜짐, 누르면 끔" else "꺼짐, 누르면 켬") {   // 2.21.0
                val v = !JbMit.allimKyeojim(t); JbMit.allimKyeogi(t, v)
                Geurigi.hwamyeonMal(if (v) "AI 밑그림 꺾는 곳 15미터 앞에서 한 번씩 미리 알려 드립니다." else "AI 밑그림 미리 알림을 껐습니다.")
                t.dasiGeurigi()
            }
            t.danchu("지도 보이기 — " + if (JbMit.jidoKyeojim(t)) "켜짐, 누르면 끔" else "꺼짐, 누르면 켬") {
                val v = !JbMit.jidoKyeojim(t); JbMit.jidoKyeogi(t, v)
                Geurigi.hwamyeonMal(if (v) "지도를 보입니다. 톡백을 쓰실 때는 가립니다." else "지도를 감췄습니다.")
                t.dasiGeurigi()
            }
            t.danchu("걸으며 하는 말 모두 녹음 — " + if (Tomak.kyeojim(t)) "켜짐, 누르면 끔" else "꺼짐, 누르면 켬") {   // 2.505.0
                val v = !Tomak.kyeojim(t); Tomak.kyeogi(t, v)
                if (v) t.maikHeorak("걸으며 하시는 말을 녹음하려면") { Geurigi.maikSaero() } else Geurigi.maikSaero()
                t.dasiGeurigi()
            }
        }
    }

    /** 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 단추로 방금 남긴 표시가 든 큰 단추 묶음 차례 — 말로 남긴 것(맨 위에서 고침)이나 묶음에 없는 것은 null */
    private fun gochimMukkeum(): Int? {
        if (Geurigi.deureunMal.isNotEmpty()) return null
        val nm = Geurigi.banggeumIreum ?: return null
        val mok = if (Geurigi.yeokMode) JbYeok.MUKKEUM else Geurigi.MUKKEUM
        val b = Geurigi.bulDanchu(nm)
        return mok.indexOfFirst { b in it.second || nm in it.second }.takeIf { it >= 0 }
    }

    /** 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 방금 누른 단추 바로 밑 고치기 칸 — 빼기·말로 고치기, 계단이면 칸수 고치기까지 그 자리에서 */
    private fun gochimKan(t: JabongActivity, nm: String) {
        t.geul("방금 남긴 것 — $nm. 틀렸으면 여기서 고치십시오.", true)
        t.danchu("빼기 — $nm") { Geurigi.banggeumBbaegi() }
        t.danchu("말로 다시 고치기 — $nm 자리에서") {
            t.maikHeorak { ok -> if (ok) Geurigi.malloPyosi(1) else Geurigi.hwamyeonMal("말로 고치려면 마이크와 음성 인식 허락이 필요합니다.") }
        }
        val n = Geurigi.majimakGyedan
        if (nm.contains("계단") && n != null) {
            t.ipryeok("계단 칸수 — 지금 ${n}칸", gyedanSu, InputType.TYPE_CLASS_NUMBER) { gyedanSu = it }
            t.danchu("계단 칸수 고치기") {
                val k = gyedanSu.trim().toIntOrNull()
                if (k != null && k > 0) { gyedanSu = ""; Geurigi.gyedanGochigi(k) }
                else Geurigi.hwamyeonMal("계단 칸수를 숫자로 적어 주십시오.")
            }
        }
    }
}

// MARK: 2.11.0 그린 길 하나 — 올리기, 출발지·도착지 이름 고치기, 지우기(한 번 되물음). 아이폰 GrinGilView 와 같음

class GrinGilHwamyeon(private val id: String) : JbHwamyeon("그린 길") {
    private var chulbal = ""
    private var dochak = ""
    private var jiulkka = false
    private var heumPyeol = false
    private var ireumPyeol = false
    private var apAllim = ""

    override fun chaeugi(t: JabongActivity) {
        val g = Geurigi.gilChatgi(id)
        if (g == null) { t.geul("이 길은 지워졌습니다.", true); return }
        if (Geurigi.allim.isNotEmpty()) {
            val v = t.geul(Geurigi.allim, true)
            if (Geurigi.allim != apAllim) t.gibon(v)
        }
        apAllim = Geurigi.allim
        t.geul(Geurigi.gilJul(g), true)
        if (!g.optBoolean("olim", false)) {
            t.danchu(if (Geurigi.olliJung) "올리는 중입니다" else "이 길 올리기 — 협회 점검을 거쳐 길눈에 실림") { if (!Geurigi.olliJung) Geurigi.olligi(id) }
        }
        val h = g.optJSONArray("heum")
        if (h != null && h.length() > 0) {
            // 2.13.0 고칠 곳을 빛깔과 함께, 빨강은 깜박임 — 펼치지 않아도 바로 보이게
            val sk = g.optJSONArray("heumSaek")
            t.geul("협회 점검에서 나온 고칠 곳 ${h.length()}가지", true)
            for (i in 0 until h.length()) JbBowan.heumJul(t, sk?.optString(i, "빨강") ?: "빨강", h.optString(i))
            t.danchu("고칠 곳 말로 듣기") {
                Sori.meomchugi()
                for (i in 0 until h.length()) Sori.mal("${i + 1}. ${sk?.optString(i, "빨강") ?: "빨강"}. ${h.optString(i)}")
            }
        }
        // 2.21.0 AI 밑그림과 견준 것 — 막지 않음, 까닭을 남기시도록
        val ea = g.optJSONArray("mitEotgan")
        if (ea != null && ea.length() > 0) {
            t.geul("AI 밑그림과 15미터 넘게 어긋난 구간 ${ea.length()}곳 — 실제 길이 정답입니다", true)
            for (k in 0 until ea.length()) {
                val e = ea.optJSONObject(k) ?: continue
                t.geul(JbMit.eotganMal(e), true)
                t.danchu("까닭 말로 남기기 — 구간 ${k + 1}") { t.maikHeorak("까닭을 말로 남기려면") { ok -> if (ok) Geurigi.kkadakMallo(id, k) else Sori.mal("말로 남기려면 마이크 허락이 필요합니다.") } }   // 261019 이사장님 승인 「1」 — 까닭에 맞는 허락 말
            }
        }
        val pa = g.optJSONArray("mitPajim")
        if (pa != null && pa.length() > 0) {
            t.geul("꺾임 표시가 빠졌을 수 있는 곳 ${pa.length()}곳", true)
            for (k in 0 until pa.length()) pa.optJSONObject(k)?.let { JbBowan.heumJul(t, "주황", JbMit.pajimMal(it)) }
        }
        if (g.has("mit")) JbJido.bogi(t) { Geurigi.jidoGeurinGil(id) }
        t.pyeolchigi("출발지·도착지 이름 고치기", ireumPyeol) { ireumPyeol = !ireumPyeol }
        if (ireumPyeol) {
            t.ipryeok("출발지 — 지금 " + g.optString("from", "").ifEmpty { "없음" }, chulbal, InputType.TYPE_CLASS_TEXT) { chulbal = it }
            t.ipryeok("도착지 — 지금 " + g.optString("to", "").ifEmpty { "없음" }, dochak, InputType.TYPE_CLASS_TEXT) { dochak = it }
            t.danchu("이름 적기") { Geurigi.ireumGochigi(id, chulbal, dochak); chulbal = ""; dochak = "" }
        }
        if (jiulkka) {
            val v = t.geul("이 길을 지울까요? 폰 안의 길과 목소리 토막이 지워집니다." + if (g.optBoolean("olim", false)) (if (g.optBoolean("saeSeobeo", false)) " 협회에 올린 길은 그대로 남습니다." else " 이 길은 협회 서버에 아직 없을 수 있어, 지우시면 되찾지 못할 수 있습니다.") else "", true)
            t.chojeom(v)
            t.danchu("네 — 이 길 지우기") { jiulkka = false; Geurigi.jiugi(id); t.dwiro() }
            t.danchu("아니오 — 지우지 않기") { jiulkka = false; t.dasiGeurigi() }
        } else {
            t.danchu("이 길 지우기 — 잘못 그렸을 때") { jiulkka = true; t.dasiGeurigi() }
        }
    }
}

// MARK: 내 보폭 재기 — 2.43.0 (261129-A40, 이사장님 지시) 보통·빠르게·아주 천천히 세 번, 이유 설명, 키로 어림(JbBopok)

class BopokHwamyeon : JbHwamyeon("내 보폭 재기") {
    private var beon = 0                       // 지금 재는 차례 — 0 보통, 1 빠르게, 2 아주 천천히
    private var sijakSu = -1
    private var sijakMs = 0L
    private var geori = "10"
    private var kamera = false                 // 2.43.0 거리를 카메라(구글 AR)로 잼 — 이 폰이 되면만 보임
    private val han = ArrayList<JSONObject>()
    private var gap = ""
    private var ki = ""
    private var mutgi: JSONObject? = null      // 2.505.0 보통 걸음 보폭이 이상해 거리를 여쭙는 중
    private fun georiGap(): Double = geori.trim().toDoubleOrNull() ?: 0.0
    override fun chaeugi(t: JabongActivity) {
        mutgi?.let { q ->   // 2.505.0 여쭙는 동안은 이것만 보임
            val m = q.optDouble("geori")
            val v = t.geul("${m.roundToInt()}미터를 ${q.optInt("n")}걸음에 걸으셨습니다. 보폭이 ${JbBopok.cm(q.optDouble("bopok"))}센티미터로 나와, 보통 어른 걸음과 많이 다릅니다. 실제로 걸으신 거리가 ${m.roundToInt()}미터가 맞습니까? 거리가 틀리면 점지도의 모든 거리가 틀어집니다.", true)
            t.chojeom(v)
            t.danchu("거리가 틀렸습니다 — 거리를 고치고 다시 재기") { mutgi = null; t.dasiGeurigi() }
            t.danchu("거리가 맞습니다 — 이대로 담기") { mutgi = null; batda(t, q) }
            return
        }
        t.geul(JbBopok.jigeumMal(t))
        if (sijakSu < 0) {
            // 2.43.0 (자봉 3단계) 미리 재 둔 곳이 없어도 카메라로 걸은 거리를 잼 — 구글 AR 이 되는 폰에서만 보임
            if (beon == 0 && JbKameraGeori.doenda(t)) t.danchu(if (kamera) "거리 재는 법 — 카메라로, 누르면 미리 재 둔 곳으로" else "거리 재는 법 — 미리 재 둔 곳, 누르면 카메라로") {
                kamera = !kamera
                Sori.mal(if (kamera) "카메라로 걸은 거리를 잽니다. 폰을 가슴 앞에 세워 들고 카메라가 앞을 보게 해 주십시오. 밝은 곳에서 10미터 넘게 곧게 걸어 주십시오." else "미리 재 둔 거리로 잽니다.")
                t.dasiGeurigi()
            }
            if (!kamera) t.ipryeok("잴 거리를 미터로 — 줄자나 바닥 표시로 미리 재 둔 거리, 처음값 10", geori, InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL) { geori = it }
            // 2.505.0 줄자 없이 — 지하철 승강장 두 칸(40미터)
            if (!kamera && beon == 0) t.danchu("지하철 승강장에서 재기 — 같은 번호 문에서 두 칸, 40미터") { geori = "40"; Sori.mal(JbBopok.SEUNGGANGJANG); t.dasiGeurigi() }
            t.danchu("${beon + 1}번째 — ${JbBopok.BBAREUGI[beon]} 걸음으로 걷기 시작, 출발점에 서서 누르기") {
                val m = georiGap()
                if (!kamera && (m < 5 || m > 100)) { Sori.mal("잴 거리를 5미터에서 100미터 사이로 넣어 주십시오. 10미터가 좋습니다."); return@danchu }
                val georeumSijak = {
                    if (!MomSensor.dollyeo) MomSensor.kyeogi(t)
                    sijakSu = MomSensor.georeumSu
                    sijakMs = System.currentTimeMillis()
                    Sori.mal(if (kamera) "${JbBopok.BBAREUGI[beon]} 걸음으로 10미터 넘게 곧게 걸으시고, 멈추신 자리에서 다 걸었습니다를 눌러 주십시오."
                             else "${m.roundToInt()}미터를 ${JbBopok.BBAREUGI[beon]} 걸음으로 곧게 걸으시고, 도착점에 닿으시면 다 걸었습니다를 눌러 주십시오.")
                    t.dasiGeurigi()
                }
                if (!kamera) { georeumSijak(); return@danchu }
                t.kameraHeorak("카메라로 거리를 재려면") { ok ->
                    if (!ok) { Sori.mal("카메라 허락이 없어 미리 재 둔 곳으로 잽니다."); kamera = false; t.dasiGeurigi(); return@kameraHeorak }
                    if (!JbKameraGeori.junbi(t)) { Sori.mal("구글 플레이 AR 서비스가 있어야 카메라로 잴 수 있습니다. 설치를 마치신 뒤 다시 눌러 주십시오."); return@kameraHeorak }
                    JbKameraGeori.sijak(t) { oryu -> if (oryu != null) { Sori.mal(oryu); kamera = false; t.dasiGeurigi() } else georeumSijak() }
                }
            }
            if (beon > 0) t.danchu("처음부터 다시 재기 — 보통 걸음부터") { beon = 0; han.clear(); Sori.mal("처음부터 다시 잽니다. 1번째, 보통 걸음입니다."); t.dasiGeurigi() }
        } else {
            t.danchu("다 걸었습니다 — ${beon + 1}번째, ${JbBopok.BBAREUGI[beon]} 걸음") {
                val n = MomSensor.georeumSu - sijakSu
                val cho = (System.currentTimeMillis() - sijakMs) / 1000.0
                sijakSu = -1
                if (Geurigi.sangtae == Geurigi.Sangtae.SWIM) MomSensor.kkeugi()
                var m = georiGap()
                if (kamera) {
                    val kg = JbKameraGeori.kkeut()
                    if (kg == null || !kg.second) { Sori.mal("카메라가 자리를 자주 놓쳐 거리를 믿을 수 없습니다. 밝은 곳에서 폰을 가슴 앞에 세워 들고 다시 걸어 주십시오."); t.dasiGeurigi(); return@danchu }
                    if (kg.first < 5) { Sori.mal("걸은 거리가 ${String.format("%.1f", kg.first)}미터로 짧습니다. 10미터 넘게 곧게 걸어 주십시오."); t.dasiGeurigi(); return@danchu }
                    m = kg.first
                }
                val b = if (n > 0) m / n else 0.0
                if (n < 5 || b < 0.25 || b > 1.2) { Sori.mal("${n}걸음으로 셌습니다. ${m.roundToInt()}미터 걸음으로 보기 어렵습니다. 출발점으로 돌아가 같은 빠르기로 다시 걸어 주십시오."); t.dasiGeurigi(); return@danchu }
                JbBopok.bbareugiHwagin(beon, cho, han.firstOrNull()?.optDouble("cho"))?.let { Sori.mal(it); t.dasiGeurigi(); return@danchu }
                val o = JSONObject().put("n", n).put("cho", (cho * 10).roundToInt() / 10.0).put("bopok", b).put("geori", (m * 100).roundToInt() / 100.0)
                if (beon == 0 && JbBopok.isanghanga(b)) { mutgi = o; Girok.namgi("jb_bopok_mutgi", mapOf("bopok" to b, "geori" to m)); Sori.mal("걸으신 거리를 확인해 주십시오."); t.dasiGeurigi(); return@danchu }
                batda(t, o)
            }
            t.danchu("그만두기") { sijakSu = -1; JbKameraGeori.kkeutnaegi(); if (Geurigi.sangtae == Geurigi.Sangtae.SWIM) MomSensor.kkeugi(); t.dasiGeurigi() }
        }
        t.geul(JbBopok.WAE)
        t.ipryeok("키를 센티미터로 — 걸어 잴 곳이 없을 때만(예: 165)", ki, InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL) { ki = it }
        t.danchu("키로 보폭 어림하기") {
            val v = ki.trim().toDoubleOrNull()
            if (v == null || v < 100 || v > 220) { Sori.mal("키를 100에서 220 사이의 센티미터로 넣어 주십시오."); return@danchu }
            val b = JbBopok.kiEorim(v)
            JbBopok.damgi(t, b, "ki")
            Girok.namgi("jb_bopok", mapOf("ki" to v, "bopok" to b, "geunwon" to "ki"))
            ki = ""
            Sori.mal("키 ${v.roundToInt()}센티미터로 보폭을 ${JbBopok.cm(b)}센티미터로 어림했습니다. 어림이라 정확하지 않습니다. 걸어 잴 곳이 생기면 꼭 세 번 재 주십시오.")
            t.dasiGeurigi()
        }
        t.ipryeok("보폭을 센티미터로 넣기 — 아시는 값이 있을 때(예: 65)", gap, InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL) { gap = it }
        t.danchu("넣은 값으로 담기") {
            val v = gap.trim().toDoubleOrNull()
            if (v == null || v < 30 || v > 110) { Sori.mal("30에서 110 사이의 센티미터로 넣어 주십시오."); return@danchu }
            JbBopok.damgi(t, v / 100.0, "ipryeok")
            gap = ""
            Sori.mal("보폭을 ${v.roundToInt()}센티미터로 담았습니다.")
            t.dasiGeurigi()
        }
    }

    /** 잰 것 하나를 받아 다음 차례로 — 셋을 채우면 담음 */
    private fun batda(t: JabongActivity, o: JSONObject) {
        val n = o.optInt("n"); val cho = o.optDouble("cho"); val b = o.optDouble("bopok"); val m = o.optDouble("geori")
        han.add(o)
        Girok.namgi("jb_bopok3", mapOf("beon" to beon, "georeum" to n, "cho" to cho, "bopok" to b, "geori" to m))
        if (beon < 2) {
            beon += 1
            Sori.mal("${n}걸음, ${cho.roundToInt()}초였습니다. 보폭 ${JbBopok.cm(b)}센티미터입니다. " + JbBopok.daeumMal(beon))
        } else {
            val s = JbBopok.mukgi(m, han, if (kamera) "kamera" else "jaengot")
            JbBopok.damgi(t, han[0].optDouble("bopok"), "jaem3", s)
            Girok.namgi("jb_bopok", mapOf("georeum" to han[0].optInt("n"), "bopok" to Seoljeong.bopok, "geunwon" to "jaem3"))
            beon = 0; han.clear()
            Sori.mal(JbBopok.majimMal(s))
        }
        t.dasiGeurigi()
    }
}

// MARK: 나눔·내 기록 탭

// 2.7.0 (261006-A1, 이사장님 승인) — 아이폰 자봉 2.7.0 과 같음: 그려 주세요, 걸음 나눔, 더 보기 안에 나눔 마당. 길눈과 같은 나스 창고
class NanumTab : JbHwamyeon("나눔") {
    private var deoBogi = false
    override fun chaeugi(t: JabongActivity) {
        t.danchu("그려 주세요 — 길손님이 부탁한 길") { t.yeolgi(GeuryeojuseyoHwamyeon()) }
        t.danchu("걸음 나눔 — 봉사 이야기와 응원 박수") { t.yeolgi(GeoreumNanumHwamyeon()) }
        t.danchu("함께한 기록판 — 이번 주 우리가 그린 길") { t.yeolgi(GirokpanHwamyeon()) }   // 2.8.0
        t.pyeolchigi("더 보기", deoBogi) { deoBogi = !deoBogi }
        if (deoBogi) {
            t.danchu("나눔 마당 — 쓰지 않는 물건 주고받기") { t.yeolgi(JbMulnanumHwamyeon()) }   // 2.8.1 웹 대신 앱 화면
            t.danchu("함께하기 — 자원봉사 요령과 제도") { t.yeolgi(JbHamkkeHwamyeon()) }
        }
    }
}

/** 그려 주세요 — 아직 안 그려진 부탁이 먼저, 다섯 개씩 */
class GeuryeojuseyoHwamyeon : JbHwamyeon("그려 주세요") {
    private var mok: List<NnButak>? = null
    private var mot = false
    private var bureuneun = false
    private var sijak = 0

    companion object { var dasiBulreo = false }

    override fun chaeugi(t: JabongActivity) {
        if (dasiBulreo) { dasiBulreo = false; mok = null; sijak = 0 }
        val l = mok
        if (l == null) {
            if (mot) t.danchu("불러오지 못했습니다 — 다시 불러오기") { mot = false; bulreogi(t) }
            else { t.geul("부탁된 길을 불러오고 있습니다.", true); if (!bureuneun) bulreogi(t) }
            return
        }
        if (l.isEmpty()) { t.geul("지금은 부탁된 길이 없습니다. 길손님이 부탁하시면 이곳에 바로 나타납니다.", true); return }
        val kkeut = minOf(sijak + 5, l.size)
        for (b in l.subList(sijak, kkeut)) t.danchu(b.julMal) { t.yeolgi(ButakHanGeonHwamyeon(b)) }   // 261019 이사장님 승인 「1」 — 「그려짐」 앞말을 뺌(줄 끝에 다 그려졌다는 말이 이미 있음)
        if (kkeut < l.size) t.danchu("더 보기") { sijak = kkeut; t.dasiGeurigi() }
        if (sijak > 0) t.danchu("이전 보기") { sijak = maxOf(0, sijak - 5); t.dasiGeurigi() }
    }

    private fun bulreogi(t: JabongActivity) {
        bureuneun = true
        NnGilButak.mok { r ->
            t.runOnUiThread {
                bureuneun = false
                if (r == null) { mot = true; Sori.mal("불러오지 못했습니다.") }
                else mok = r.filter { !it.doen } + r.filter { it.doen }
                t.dasiGeurigi()
            }
        }
    }
}

/** 그려 주세요 한 건 — 이 길 그리러 가기, 응원 한마디, 다 그렸습니다(박수) */
class ButakHanGeonHwamyeon(private val b: NnButak) : JbHwamyeon("그려 주세요") {
    private var datMal = ""
    private var pyeol = false
    private var doen = b.doen
    private var mitBatneun = false
    override fun chaeugi(t: JabongActivity) {
        t.kadeu(b.jaseMal)
        // 2.21.0 AI 밑그림 듣기 — 출발지 이름으로 자리를 찾고, 못 찾으면 지금 자리에서
        if (b.mlat != 0.0 || b.mlon != 0.0) t.danchu(if (mitBatneun) "AI 밑그림 받는 중입니다" else "AI 밑그림 듣기 — 실제 길과 다를 수 있습니다") {
            if (mitBatneun) return@danchu
            mitBatneun = true
            Sori.mal("AI 밑그림을 받습니다. 잠시만 기다려 주십시오.")
            t.dasiGeurigi()
            JbMit.deutgi(if (NnButak.wiseongJari(b.sin)) "" else b.sin, b.mlat, b.mlon) { mal ->   // 2.22.0 위성 위치로 남긴 출발지는 찾지 않음
                mitBatneun = false
                Girok.namgi("jb_mit_deutgi", mapOf("ok" to !mal.startsWith("AI 밑그림을 받지")))
                Sori.mal(mal)
                t.dasiGeurigi()
            }
        }
        if (!doen) t.danchu("이 길 그리러 가기 — 그리기 탭으로") {
            Geurigi.butakJeonghagi(b.id, b.sin, b.min, b.mlat, b.mlon)   // 2.14.0 다음 걷기에 이름이 들어감
            Sori.mal("고맙습니다. 그리기 탭의 점지도 그리기에서 ${b.sinMal}부터 ${b.min}까지 걸어 주십시오. 걷기 시작을 누르시면 출발지와 도착지 이름이 부탁대로 들어갑니다. 다 그려 올리시면 협회 점검을 통과할 때 저절로 다 그렸습니다로 알려 드립니다.")
            t.tabGo(0)
        }
        for (d in b.daetgeul) t.geul("한마디 : ${d.mal}" + (if (d.nugu.isEmpty()) "" else " — ${d.nugu}"), true)
        t.pyeolchigi("응원 한마디 남기기", pyeol) { pyeol = !pyeol }
        if (pyeol) {
            t.ipryeok("한마디", datMal, InputType.TYPE_CLASS_TEXT) { datMal = it }
            t.danchu("한마디 올리기") {
                val m = datMal.trim()
                if (m.isEmpty()) { Sori.mal("한마디를 적어 주십시오."); return@danchu }
                NnGilButak.hagi("daet", b.id, listOf("mal" to m, "nugu" to "자봉 ${JabongNae.beonho}")) { ok ->
                    t.runOnUiThread {
                        Sori.mal(if (ok) "한마디를 남겼습니다." else "하지 못했습니다. 통신을 확인해 주십시오.")
                        if (ok) { GeuryeojuseyoHwamyeon.dasiBulreo = true; t.dwiro() }
                    }
                }
            }
        }
        // 2.14.0 손으로 표시하지 않음 — 점검을 통과한 길만 길손님께 가도록(이사장님 원칙)
        if (!doen) t.geul("다 그려 올리시면 협회 점검을 통과할 때 저절로 다 그렸습니다로 알려 드립니다.")
    }
}

/** 걸음 나눔 — 봉사 이야기와 응원 한마디, 다섯 개씩. 자봉이 쓴 글은 자원봉사자로 적힘 */
class GeoreumNanumHwamyeon : JbHwamyeon("걸음 나눔") {
    private var mok: List<NnNanumGeul>? = null
    private var modu = 0
    private var bu = 0
    private var mot = false
    private var bureuneun = false
    private var pyeol = false
    private var sseulGeul = ""
    private val baksu = HashMap<String, Int>()   // 2.8.0 글마다 응원 박수 수
    private var singoPyeol = ""   // 2.516.18 신고하기·보지 않기를 펼친 글

    override fun chaeugi(t: JabongActivity) {
        t.pyeolchigi("한마디 적기", pyeol) { pyeol = !pyeol }
        if (pyeol) {
            t.geul("욕설, 비방, 불쾌한 글은 올릴 수 없으며, 신고되면 바로 가려집니다.")   // 2.516.18 아이폰 2.28.0과 같게
            t.ipryeok("봉사 이야기나 응원 한마디", sseulGeul, InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE) { sseulGeul = it }
            t.danchu("올리기") {
                val g = sseulGeul.trim()
                if (g.isEmpty()) { Sori.mal("한마디를 적어 주십시오."); return@danchu }
                val bon = JSONObject().put("byeol", "자봉 ${JabongNae.beonho}").put("geul", g).put("jam", JabongNae.jamGap).put("mun", "jabong")
                NanumNas.postJson("nanum.php", listOf("a" to "sseugi"), bon) { j ->
                    if (NanumNas.cham(j, "ok")) {
                        Baksu.chigi()
                        Sori.mal("올렸습니다. 고맙습니다!")
                        sseulGeul = ""; pyeol = false; mok = null; bu = 0
                    } else Sori.mal(NanumNas.gul(j, "msg").ifEmpty { "올리지 못했습니다." })
                    t.dasiGeurigi()
                }
            }
        }
        val l = mok
        if (l == null) {
            if (mot) t.danchu("불러오지 못했습니다 — 다시 불러오기") { mot = false; bulreogi(t) }
            else { t.geul("이야기를 불러오고 있습니다.", true); if (!bureuneun) bulreogi(t) }
            return
        }
        if (l.isEmpty()) t.geul(if (modu == 0) "아직 이야기가 없습니다. 첫 한마디를 남겨 주십시오." else "이 쪽에는 보여 드릴 이야기가 없습니다.", true)   // 2.516.18 가린 글만 있는 쪽에서도 더 보기가 나오게
        for (g in l) {
            var m = "${g.meori}. ${g.geul}"
            if (g.dat.isNotEmpty()) m += " 댓글 ${g.dat.size}개: " + g.dat.joinToString(" ") { "${it.byeol}, ${it.geul}." }
            t.kadeu(m)
            t.danchu("응원 박수 — 지금 ${baksu["nn:" + g.id] ?: 0}번") {
                Hamkke.baksuChigi("nn:" + g.id) { r ->
                    if (r == null) { Sori.mal("박수를 보내지 못했습니다. 잠시 뒤 다시 눌러 주십시오."); return@baksuChigi }
                    baksu["nn:" + g.id] = r.first
                    if (r.second) Sori.mal("이미 박수를 보내셨습니다. 지금 ${r.first}번입니다.")
                    else { Baksu.chigi(); Sori.mal("응원 박수를 보냈습니다. 지금 ${r.first}번입니다.") }
                    t.dasiGeurigi()
                }
            }
            singoKan(t, g)
        }
        if ((bu + 1) * 5 < modu) t.danchu("더 보기") { bu += 1; mok = null; bulreogi(t) }
        if (bu > 0) t.danchu("이전 보기") { bu -= 1; mok = null; bulreogi(t) }
    }

    /** 2.516.18 (261230, 이사장님 12-30 14시 41분 「기능 복구 시작하자」) 신고하기·보지 않기 — 아이폰 2.28.0과 같은 자리·같은 말.
     *  글마다 이름이 같은 단추라, 펼치고 접은 뒤 커서를 누르신 그 글의 단추에 둠 */
    private fun singoKan(t: JabongActivity, g: NnNanumGeul) {
        val yeol = singoPyeol == g.id
        val b = t.danchu(if (yeol) "신고하기·보지 않기 접기" else "신고하기·보지 않기 펼치기") {
            singoPyeol = if (yeol) "" else g.id
            singoKeoseo = g.id
            t.dasiGeurigi()
        }
        if (singoKeoseo == g.id) { singoKeoseo = ""; t.chojeom(b) }
        if (!yeol) return
        t.danchu("이 글 신고하기 — 바로 가려지고 협회가 살핍니다") {
            t.hwagin("이 글을 신고할까요? 바로 가려지고 협회가 살펴봅니다.", "신고하기") {
                NnGeoreumNanum.singo(t, g.id) { ok, m ->
                    t.runOnUiThread {
                        Sori.mal(m.ifEmpty { if (ok) "신고를 받았습니다." else "신고하지 못했습니다." })
                        if (ok) { singoPyeol = ""; mok = null; bulreogi(t); t.dasiGeurigi() }
                    }
                }
            }
        }
        t.danchu("${g.byeol} 님 글 보지 않기") {
            NnGeoreumNanum.bojiAnkiDeohagi(t, g.byeol)
            Sori.mal("이제 이 폰에서는 ${g.byeol} 님의 글과 댓글을 보여 드리지 않습니다.")
            singoPyeol = ""; mok = null; bulreogi(t); t.dasiGeurigi()
        }
    }
    private var singoKeoseo = ""

    private fun bulreogi(t: JabongActivity) {
        bureuneun = true
        NnGeoreumNanum.mok(bu) { r ->
            t.runOnUiThread {
                bureuneun = false
                if (r == null) { mot = true; Sori.mal("불러오지 못했습니다.") } else {
                    mok = NnGeoreumNanum.georeugi(t, r.first); modu = r.second   // 2.516.18 신고한 글·보지 않기로 한 분의 글은 뺌
                    Hamkke.baksuSu(r.first.map { "nn:" + it.id }) { m -> baksu.putAll(m); t.dasiGeurigi() }   // 2.8.0
                }
                t.dasiGeurigi()
            }
        }
    }
}

class NaeGirokTab : JbHwamyeon("내 기록") {
    private var yeolim = false       // 2.22.0 1365 아이디 넣기·고치기 칸
    private var idIp = ""
    private var jamIp = ""
    private var neonneun = false
    override fun chaeugi(t: JabongActivity) {
        t.geul("자봉 번호 ${JabongNae.beonho}", true)
        t.geul("이름 ${JabongNae.ireum}")
        if (JabongNae.jiyeok.isNotEmpty()) t.geul("활동 지역 ${JabongNae.jiyeok}")
        t.geul(if (JabongNae.id1365.isEmpty()) "1365 아이디는 아직 넣지 않으셨습니다." else "1365 아이디 ${JabongNae.id1365}")
        // 2.22.0 1365 아이디를 내 기록 탭에서 넣거나 고침(직원 시험 뒤 이사장님 지시 2026-10-14) — 안내와 단추를 한 자리에
        if (!yeolim) {
            t.danchu(if (JabongNae.id1365.isEmpty()) "1365 아이디 넣기" else "1365 아이디 고치기") {
                idIp = JabongNae.id1365; jamIp = ""; yeolim = true; t.dasiGeurigi()
            }
        } else {
            val e = t.ipryeok("1365 아이디 — 비우고 넣으면 지웁니다", idIp, InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD) { idIp = it }
            if (!JabongNae.jamIssum) t.ipryeok("등록 때 정하신 네 자리 숫자", jamIp, InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD) { jamIp = it }
            t.danchu(if (neonneun) "넣는 중입니다" else "1365 아이디 넣기 — 협회 등록에도") {
                if (neonneun) return@danchu
                neonneun = true
                JabongNae.id1365Gochigi(idIp, jamIp) { er ->
                    t.runOnUiThread {
                        neonneun = false
                        if (er != null) { Sori.mal(er); return@runOnUiThread }
                        yeolim = false
                        t.dasiGeurigi()
                        Sori.mal(if (JabongNae.id1365.isEmpty()) "1365 아이디를 지웠습니다." else "1365 아이디를 넣었습니다. 지난 봉사 기록도 이 아이디에 이어 붙습니다.")
                    }
                }
            }
            t.danchu("그만두기") { yeolim = false; t.dasiGeurigi(); Sori.mal("그만두었습니다.") }
            e.requestFocus()
        }
        t.geul("그려 주신 길 ${JabongNae.geurinSu}개")
        JbMadang.kan(t)   // 2.23.0 교육 마당 — 동영상 넷, 약속, 실력 다지기, 배지
    }
}

// MARK: 알림·설정 탭

class AllimTab : JbHwamyeon("알림·설정") {
    private var deo = false
    private var taltoeJam = ""   // 2.516.18 회원 탈퇴에 쓸 네 자리 숫자(폰에 없을 때만)
    private var taltoeJung = false
    override fun chaeugi(t: JabongActivity) {
        JbBowan.kan(t)   // 2.13.0 보완 부탁 — 있을 때만 맨 위에
        t.danchu("말소리 — 지금 " + (if (Seoljeong.malKyeojim) "켜짐, 누르면 꺼짐" else "꺼짐, 누르면 켜짐")) {
            Seoljeong.malKyeojim = !Seoljeong.malKyeojim
            t.dasiGeurigi()
            if (Seoljeong.malKyeojim) Sori.mal("말소리를 켰습니다.") else Sori.tokbaek?.invoke("말소리를 껐습니다.")
        }
        t.danchu("빠르기 — 지금 ${Seoljeong.bbareugiIreum[Seoljeong.bbareugiDan.coerceIn(0, 4)]}") {
            Seoljeong.bbareugiDan = (Seoljeong.bbareugiDan + 1) % 5
            t.dasiGeurigi()
            Sori.mal("이 빠르기로 말씀드립니다.")
        }
        t.danchu("새로고침 — 등록 정보를 나스에서 다시 받기") {
            JabongNae.dasiBatgi { ok ->
                Girok.bonaegi()
                Sori.mal(if (ok) "새로 받았습니다. 그려 주신 길은 ${JabongNae.geurinSu}개입니다." else "새로 받지 못했습니다. 통신을 확인하시고 다시 눌러 주십시오.")
            }
        }
        t.danchu(Ollim.seoljeongMal(t)) { Ollim.seoljeongNureum(t) }   // 2.12.0 업데이트 — 새로고침 바로 아래 한 곳
        t.danchu("알림장 다시 보기 — 이번 판 인사와 바뀐 것 듣기") { kr.or.ada.app.Allimjang.dasiBogi(t) }   // 261216-AJ1 알림장 다시 보기(새방클)
        t.danchu("도움말") { t.yeolgi(DoumalHwamyeon()) }
        // 2.33.0 (261025-A29, 이사장님 승인 2026-10-25 「그래」) 프로그램 끝내기 — 긴급통화 받기를 켜 두셨으면 계속 켜 둘지 한 번 여쭘
        t.danchu("프로그램 끝내기") { t.kkeutMureum() }
        t.pyeolchigi("더 보기", deo) { deo = !deo }
        if (deo) {
            t.danchu("판 기록 — 자봉 앱 ${JabongPan.pan}") { t.yeolgi(PanHwamyeon()) }
            t.danchu("이 폰에서 등록 지우기 — 나스 기록은 그대로") {
                t.hwagin("이 폰에서 등록을 지울까요? 자봉 번호와 네 자리 숫자로 언제든 다시 이어 쓰실 수 있습니다.", "지우기") { JabongNae.ijeugi() }
            }
            // 2.516.18 (261230, 이사장님 12-30 14시 41분, 아이폰 2.28.0과 같은 자리·같은 말) 회원 탈퇴 — 협회 등록에서 이름·연락처까지 지움
            if (JabongNae.deungrokham) {
                t.danchu("회원 탈퇴 — 협회 등록에서 내 이름과 연락처 지우기") {
                    if (taltoeJung) return@danchu
                    t.hwagin("회원 탈퇴를 할까요? 협회 등록에서 이름, 연락처, 1365 아이디, 네 자리 숫자가 지워지고 이 폰의 등록도 지워집니다. 그려 주신 길은 시각장애인을 위해 이름 없이 그대로 남습니다. 되돌릴 수 없으며, 다시 쓰시려면 새로 등록하셔야 합니다.", "탈퇴하기") {
                        taltoeJung = true
                        JabongNae.taltoe(taltoeJam) { er ->
                            t.runOnUiThread {
                                taltoeJung = false; taltoeJam = ""
                                // 2.516.19 (할일장 대클 205번) 탈퇴하신 분 폰이 계속 울리지 않게 보아드림 받기도 끔
                                if (er == null) JabongDaegi.jeojang(false, false, false, "", "", "", "", 0, 0) { }
                                Sori.mal(er ?: "회원 탈퇴를 마쳤습니다. 그동안 함께해 주셔서 고맙습니다.")
                            }
                        }
                    }
                }
                if (!JabongNae.jamIssum) t.ipryeok("등록 때 정하신 네 자리 숫자", taltoeJam, InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD) { taltoeJam = it }
            }
        }
    }
}

class PanHwamyeon : JbHwamyeon("판 기록") {
    override fun chaeugi(t: JabongActivity) {
        t.geul("자봉 앱 ${JabongPan.pan} (빌드 ${JabongPan.bild}, 앱 짓기 번호 ${apBild(t)})", true)
        for (g in JabongPan.girok) {
            t.geul("${g.pan}판, 빌드 ${g.bild}, ${g.nal}", true)
            for (n in g.naeyong) t.geul(n)
        }
    }

    /** 앱 짓기 번호(아이폰 CFBundleVersion 자리) */
    @Suppress("DEPRECATION")
    private fun apBild(t: JabongActivity): String = try {
        val pi = t.packageManager.getPackageInfo(t.packageName, 0)
        if (Build.VERSION.SDK_INT >= 28) pi.longVersionCode.toString() else pi.versionCode.toString()
    } catch (e: Exception) { "" }
}

class DoumalHwamyeon : JbHwamyeon("도움말") {
    private var yeollin = -1
    private var gangjwaBureum = false   // 2.27.0 동영상 강의 차례를 한 번 받음
    override fun chaeugi(t: JabongActivity) {
        // 2.27.0 (261018-A23, 이사장님 승인 2026-10-18 「3」) 동영상 강의 — 자봉 사용법 21편, 항목마다 그 기능의 강의
        t.danchu("동영상 강의 — 자봉 사용법 21편") { t.yeolgi(JbGangjwaHwamyeon()) }
        kr.or.ada.app.gilnun.Gangjwa.damunGeot(t)
        if (!gangjwaBureum) {
            gangjwaBureum = true
            val bieoitda = kr.or.ada.app.gilnun.Gangjwa.pyeon.isEmpty()
            kr.or.ada.app.gilnun.Gangjwa.batgi(t) { if (bieoitda && kr.or.ada.app.gilnun.Gangjwa.pyeon.isNotEmpty() && yeollin >= 0 && t.wiHwamyeon === this) t.dasiGeurigi() }
        }
        DOUMAL.forEachIndexed { i, (jemok, naeyong) ->
            t.danchu(if (yeollin == i) "$jemok 접기" else jemok) { yeollin = if (yeollin == i) -1 else i; t.dasiGeurigi() }
            if (yeollin == i) {
                t.geul(naeyong)
                kr.or.ada.app.gilnun.Gangjwa.matneun(jemok)?.let { p -> t.danchu("이 기능 동영상 강의 보기 — ${p.title}") { kr.or.ada.app.gilnun.Gangjwa.teulgi(t, p) } }
            }
        }
    }

    companion object {
        /** 아이폰 JabongDoumalView 와 같은 항목 — 안드로이드에서 다른 대목(뒤로 동작, 알림 칸, 배터리)만 고쳐 씀 */
        val DOUMAL = listOf(
            // 2.39.0 (261126, 이사장님 지시 「철저히 지켜서」, 아이폰 자봉 2.38.0과 같음) 맨 위에
            "음향신호기 울리기 — 늘 켜져 있습니다" to "자봉도 길눈처럼 둘레의 음향신호기를 늘 살피고, 가까이 오면 저절로 울립니다. 처음부터 켜져 있습니다. 건널목 앞에서 바로 울리시려면 첫 화면이나 점지도 그리기 화면의 음향신호기 울리기 — 신호 안내를 누르십시오. 신호기가 있는 곳을 소리로 찾으시려면 첫 화면의 음향신호기 울리기 — 위치 안내를 누르십시오. 처음 한 번 근처 기기 허락을 여쭙고, 블루투스가 꺼져 있으면 켜기 창을 띄웁니다. 역 안을 그리는 중에 신호기를 울리면 신호기에 연결하는 몇 초 동안은 역 비콘을 담지 않고, 끝나면 저절로 다시 담습니다.",
            "안내 말 멈추기" to "자봉이 말하는 중에 화면을 만지시면 하던 말이 곧바로 멈춥니다. 화면낭독기를 쓰시면 손가락으로 다른 줄을 만지실 때 멈추고, 화면낭독기 없이 쓰시면 화면 아무 곳이나 누르실 때 멈춥니다. 위험을 알리는 경고는 멈추지 않습니다. 협회 점검에서 고칠 곳이 나와도 앱이 처음부터 끝까지 줄줄이 읽지 않고, 가짓수와 앞의 몇 가지만 말씀드립니다. 나머지는 그린 길 목록에서 하나씩 보실 수 있습니다.",
            "그리던 길 이어 그리기" to "그리는 중에 전화가 오거나 앱이 꺼져도 그리던 길은 폰에 남아 있습니다. 앱을 다시 여시면 「그리던 길이 남아 있습니다」라고 말로 알려 드립니다. 그리기 화면에서 다시 걷기를 누르시면 이어 그리고, 다 걸었습니다를 누르시면 여기까지로 마칩니다.",
            // 2.27.0 (261018-A23, 이사장님 승인 2026-10-18 「3」) 동영상 강의
            "통합 점지도 — 같은 길을 여러 번 그리면" to "같은 길을 여러 분이 그려 주시면 협회 서버가 모두 종합해 가장 정확한 점지도 하나로 만듭니다. 이것을 통합 점지도라고 합니다. 두 번 그린 길은 더 정확한 하나를 보여 드리고, 세 번부터 종합합니다. 그려 주신 원본은 지우지 않고 보관하며, 그려 주신 분의 이름은 통합 점지도에 모두 적습니다. 같은 분이 다시 그리셔도 됩니다. 잘못해서 다시 하시는 것은 횟수 제한이 없고, 가장 새로 그리신 세 번을 셈에 넣습니다. 열 번 넘게 그려진 길에서 그리기를 여시면, 아직 점지도가 없는 다른 길을 부탁드린다고 알려 드립니다. 길이 바뀌었으면 그대로 그리셔도 됩니다.",
            "만남점 확인하기" to "그리기 탭의 만남점 확인하기를 누르시면 두 점지도가 만나 갈라지는 자리 가운데 아직 확인하지 않은 곳이 가까운 차례로 나옵니다. 하나를 고르시면 어디에 서서 시작해 몇 걸음쯤 뒤 몇 시 방향으로 갈라지는지 알려 드립니다. 표시 자리에 서서 확인 시작을 누르고 걷다가, 길이 갈라지는 바로 그 자리에서 여기서 갈라짐을 누르거나 갈라짐이라고 말씀하십시오. 갈라진 길로 걸어 다음 표시에 닿으면 표시에 닿았습니다를 누르고, 찻길을 건넜는지 답하시면 협회로 보냅니다. 확인 중에 뒤로 가기를 누르거나 다른 탭으로 가시면 확인을 그만두고 마이크도 꺼집니다. 자리는 걸음과 몸이 돈 각도로만 정하고 위성은 쓰지 않으니, 보폭을 먼저 재 두셔야 합니다. 같은 자리를 거듭 확인하셔도 됩니다. 횟수에 제한이 없고, 가장 새로 걸으신 세 번을 함께 셈해 더 정확하게 합니다. 서로 다른 두 분의 걸음이 맞으면 확인된 만남점이 됩니다. 찻길을 건너는 자리는 건널목 표시가 있는 점지도가 있어야 인정합니다.",
            "동영상 강의 — 자봉 사용법 21편" to "도움말 맨 위의 동영상 강의를 누르시면 자봉 안드로이드 사용법 21편의 차례가 다섯 편씩 나오고, 편 이름을 누르시면 앱 안에서 바로 틀어 드립니다. 로그인이나 가입은 필요 없습니다. 틀면 뒤로, 재생과 멈춤, 10초 뒤로, 10초 앞으로, 다음 편 단추가 있고, 한 편을 다 보시면 다음 편 이름을 알려 드립니다. 도움말 한 항목을 펼치시면 내용 아래에 그 기능의 동영상 강의 보기 단추가 있는 것도 있습니다. 교육 마당의 짧은 동영상 네 편과 달리 기능마다 자세히 다룹니다. 같은 강의는 협회 홈페이지 온라인강좌에서도 누구나 보실 수 있습니다. 어느 편을 몇 번 틀었는지는 이름 없이 협회로 보내 강의를 고치는 데 씁니다.",
            "처음 등록" to "자봉 앱을 처음 여시면 한 번만 등록합니다. 이름, 연락처, 네 자리 숫자만 적고 등록 마치기를 누르시면 1분이면 끝납니다. 1365 아이디는 나중에 내 기록 탭에서 넣으시면 됩니다. 칸이 비었거나 맞지 않으면 무엇이 모자란지 말로 알려 드립니다. 등록을 마치면 큰 박수와 함께 환영 화면에서 자봉 번호를 알려 드리고, 첫 길 그려 보기를 누르시면 그리기 탭으로 갑니다. 처음 그리실 때는 그리기 화면에 세 가지만 알려 드립니다. 보폭부터 재기, 문 앞에서 시작하기, 꺾이는 그 자리에서 꺾임 누르기입니다. 첫 점지도를 올리시면 큰 박수로 축하드리고, 그리기 탭에 더 잘 그리고 싶으시면 2편 동영상 보기 단추가 나옵니다. 웹 자봉에서 이미 등록하셨으면 자봉 번호와 네 자리 숫자로 이어서 쓰십시오.",   // 2.23.0
            "교육 마당·사용법 동영상" to "내 기록 탭 아래쪽에 있습니다. 사용법 동영상 네 편(1편 설치와 처음 등록, 2편 점지도 그리기, 3편 부탁 길과 AI 밑그림, 4편 점검과 보완)을 앱 안에서 바로 보실 수 있고, 한 편이 2분 안팎입니다. 끝까지 보신 편에는 다 보심이 붙습니다. 동영상 화면에는 닫기, 멈춤과 재생, 10초 뒤로, 10초 앞으로, 처음부터 다시 보기, 다음 편 단추가 있습니다. 협회 점검에서 고칠 곳이 나오면 보완 부탁 화면의 도움 되는 동영상으로 맞는 편을 바로 여실 수 있습니다. 점지도 일곱 가지 약속도 이 교육 마당에서 보고 들으십니다. 첫 점지도, 약속 일곱 익힘, 동영상 다 보심, 길 열 개처럼 해 보신 만큼 배지가 늘어납니다.",   // 2.23.0
            "실력 다지기" to "교육 마당에 있는 아홉 문제입니다. 꼭 푸셔야 하는 것은 아니고, 더 잘하고 싶으실 때 편하게 풀어 보시면 됩니다. 문제와 고를 말 넷(가, 나, 다, 라)을 읽어 드리고, 맞히면 박수 소리와 진동으로, 틀리면 아쉽네요와 함께 풀이를 들려 드리니 한 번 더 고르시면 됩니다. 아홉 문제를 모두 맞히시면 약속 일곱 익힘 배지를 드리고, 교육을 마친 날짜가 협회 등록 창고에 남습니다.",   // 2.23.0
            "새 표시 — 낙상 주의, 길 폭, 막다른 길과 유턴" to "다른 표시와 도구 펼치기 안에 있습니다. 옆으로 떨어질 수 있는 곳(물가, 낭떠러지, 턱 없는 가장자리 같은 곳)이 시작되는 자리에서 낙상 주의 시작을 위험한 쪽에 맞춰 3시 쪽, 9시 쪽, 양쪽 가운데 하나로 누르시고, 위험이 끝나는 자리에서 낙상 주의 끝을 누르십시오. 그 사이 걸음과 거리를 적어 두면 길눈이 이 구간 앞에서 미리 알리고, 구간 안에서는 위험한 쪽으로 반 걸음만 비켜나도 끌 수 없는 경고로 겹으로 살핍니다. 끝을 빠뜨리시면 길눈은 시작 표시부터 열 걸음을 구간으로 봅니다. 길 폭이 바뀌는 곳에서는 길 폭 좁음, 보통, 넓음을 남겨 주십시오. 길이 없어 더 갈 수 없는 곳은 막다른 길을, 찾는 곳이 돌아선 쪽에 있어 방향을 틀어 가는 곳은 3시 방향으로 유턴이나 9시 방향으로 유턴을 누르십시오. 길눈은 막다른 길에서 막다른 길이니 되돌아가시라고, 유턴에서는 몇 걸음 가면 무엇이 있는지까지 알려 드립니다. 말로 3시 쪽 낙상, 낙상 끝, 좁은 길, 막다른 길, 오른쪽으로 유턴처럼 말씀하셔도 됩니다. 유턴이라고만 하시면 폰이 몸이 돈 쪽으로 3시, 9시를 정합니다.",   // 2.20.0 (261010-A16, 이사장님 승인 2026-10-10)
            "AI 밑그림과 지도" to "AI 밑그림은 협회 걷기 길찾기가 짐작한 길입니다. 밑그림은 짐작일 뿐, 실제로 걷는 길이 정답입니다. 그려 주세요 부탁을 열면 맨 위 AI 밑그림 듣기로 몇 미터 가서 몇 시 방향으로 꺾는지 미리 들으실 수 있습니다. 부탁 길을 출발 자리에서 걷기 시작하시면 밑그림을 받아 들려 드리고, 걷는 동안 밑그림의 꺾는 곳 15미터 앞에서 한 번씩 미리 알려 드립니다(다른 표시와 도구 펼치기 안에서 끄고 켬). 다 걸으시면 밑그림과 견주어 15미터 넘게 어긋난 구간과 꺾임 표시가 빠졌을 수 있는 곳을 알려 드립니다. 막지는 않으며, 그린 길 화면에서 까닭 말로 남기기를 눌러 공사 중이라 돌아갔습니다처럼 남겨 주시면 올릴 때 협회 점검에 함께 갑니다. 밑그림은 봉사자께만 쓰이고 길눈 이용자께 점지도로 가지 않습니다. 눈으로 보시는 분께는 걷는 화면 위쪽에 지도가 나옵니다. 회색 점선이 밑그림, 파란 선이 걸은 자취, 점이 표시, 주황이 어긋난 구간, 빨강 반짝임이 표시가 빠졌을 수 있는 곳이고, 걷는 쪽이 위로 오게 돌아갑니다. 톡백을 쓰실 때는 지도를 가립니다.",   // 2.21.0 (261012-A17, 이사장님 승인 2026-10-12)
            "점지도 일곱 가지 약속" to "시작과 끝은 문 앞에서, 걸음을 끊지 않기, 폰은 가슴 앞에 걷는 쪽으로, 꺾이는 그 자리에서 바로 표시, 짝 표시는 시작과 끝을 함께, 보폭은 걷기 전에, 표시마다 짧게 말로 남기기입니다. 서버의 점지도 점검과 같은 잣대라, 약속대로 걸으시면 점검을 통과합니다. 내 기록 탭 교육 마당의 점지도 일곱 가지 약속 보기에서 언제든 보고 들으실 수 있습니다. 약속 한 장을 누르시면 그 약속만 다시 들으실 수 있습니다.",
            "탭 넷" to "화면 아래에 그리기, 나눔, 내 기록, 알림·설정 탭이 있고, 속 화면에서도 늘 보입니다. 속 화면의 뒤로 단추는 위에 하나 있고, 폰의 뒤로 동작을 하셔도 앞 화면으로 갑니다. 첫 화면에서는 앱 밖으로 나가지 않고 여기가 첫 화면이라고 알려 드립니다. 같은 탭을 한 번 더 누르시면 그 탭의 첫 화면으로 갑니다.",
            "프로그램 끝내기" to "알림·설정 탭의 도움말 바로 아래에 프로그램 끝내기 단추가 있습니다. 누르시면 그리던 길을 저장하고 위치, 걸음 세기, 안내 말소리를 모두 멈춘 뒤 자봉 앱을 닫습니다. 보아드림 받기를 켜 두셨으면 계속 켜 둘지 한 번 여쭙니다. 네를 고르시면 앱을 닫아도 알림 칸의 자봉이 남아 길손님이 부르실 때 폰이 울리고, 아니요를 고르시면 받기까지 꺼져 다시 함께하기를 누르실 때까지 울리지 않습니다. 그리던 중이셨으면 잠깐 멈춤으로 저장되어, 다시 여시면 이어 그리실 수 있습니다.",
            "보아드림 받기" to "그리기 탭 맨 위에 있습니다. 가족·지인, 자원봉사자, 현장영상해설사 가운데 받으실 역할을 체크하시면 됩니다. 여럿을 함께 체크하셔도 되고, 전체 허락을 체크하시면 셋이 한꺼번에 켜집니다. 앱을 처음 여시면 같은 화면이 허락 창으로 한 번 뜨며, 그 뒤로는 여기서 언제든 바꾸실 수 있습니다. 가족·지인은 밤낮없이 언제든 울립니다. 자원봉사자와 현장영상해설사는 받으실 요일을 체크하고 시작 시각과 끝 시각을 정하셔야 하며, 그 시간에만 울립니다. 하루 내내를 체크하실 수도 있고, 끝 시각을 시작보다 이르게 정하시면 밤을 넘겨 다음 날까지 받습니다. 자원봉사자는 수료 번호로, 해설사는 협회에 등록한 전화번호로 처음 한 번 확인합니다. 다 고르신 뒤 이대로 저장하기를 누르십시오. 누르지 않고 화면을 나가시면 저절로 저장됩니다. 정한 시간이 아닌데 받고 싶으시면 지금부터 받기를 누르십시오. 2시간 동안 받습니다. 정한 시간인데 쉬고 싶으시면 오늘은 쉬기를 누르십시오. 자원봉사와 해설 요청만 오늘 자정까지 쉬고, 가족·지인의 요청은 그대로 울립니다. 되돌리시려면 정한 시간대로 돌아가기를 누르십시오. 자원봉사자와 해설사로 받으신 보아드림 서비스는 연결된 때부터 끊긴 때까지의 시간이 협회 서버의 실적 장부에 저절로 쌓입니다. 내 보아드림 서비스 봉사 실적 듣기를 누르시면 이번 달과 모두의 건수와 시간을 들으실 수 있습니다. 통화 내용과 길손님 이름은 남기지 않습니다. 이때 카메라와 마이크, 알림 허락도 한 번에 받아 두고, 배터리 아끼기에서 자봉을 빼 달라고 한 번 여쭙니다. 그 뒤로는 길손님이 도움을 청하면 폰이 잠겨 있어도 벨소리와 진동이 울리고 받기와 거절이 뜹니다. 받기를 누르시면 곧바로 길손님 카메라 화면과 말소리가 이어집니다. 다른 길눈님이 먼저 받으시면 벨이 멈추고 다른 분께 연결되었다고 알려 드립니다. 실명과 전화번호는 화면에 나오지 않고 별명만 씁니다. 보아드림 서비스는 이 자봉 앱으로만 받습니다. 자원봉사자와 현장영상해설사는 누구를 고를 수 없게 되어 있고, 받을 수 있는 분 가운데 먼저 받는 분이 연결됩니다. 기회가 고르게 가도록 처음 15초는 최근에 덜 받으신 다섯 분께 먼저 울리고, 그래도 아무도 안 받으면 모든 분께 울립니다. 통화료는 들지 않고 데이터만 씁니다(와이파이에서는 따로 드는 돈이 없음). 곧바로 연결하지 못할 때 거치는 영상 다리 주소는 협회 서버에서 받아 쓰므로, 다리를 옮겨도 앱을 새로 받으실 필요가 없습니다.",
            "보아드림 서비스 — 길손님 카메라 영상 크기와 가로 화면" to "길손님 카메라 영상은 가로로 긴 모양(16 대 9)으로 옵니다. 폰을 세로로 드시면 영상이 화면 폭 가득 위에 크게 나오고 길손이 자리 지도는 그 아래 작게 나옵니다. 지도를 누르면 지도가 커지고 영상을 누르면 다시 영상이 커집니다. 통화 화면의 영상 아래에도 폰을 가로로 돌리시면 길손님 영상이 더 크게 보인다고 적혀 있습니다. 폰을 가로로 돌리시면 영상이 화면 대부분을 채우고, 안내 글과 지도, 통화 마치기 단추는 9시 쪽 좁은 줄에 나옵니다. 가로로 돌아가는 것은 이 통화 화면뿐이고 다른 화면은 늘 세로입니다(2.516.14). 2.516.17부터는 길손님 영상이 또렷하게 오도록, 통신이 느릴 때는 그림 크기를 줄이지 않고 1초에 보내는 장 수를 줄입니다. 영상이 가로로 왔는지, 받는 폰을 가로로 드셨는지, 가로로 돌리시라는 문구가 나왔는지는 숫자로만 기록에 남아 협회가 확인합니다. 영상 자체는 남기지 않습니다.",
            "보아드림 서비스 — 길손님 자리 보기" to "길손님 길눈이 보내는 자리를 통화 화면의 카메라 화면 아래에 5초마다 새로 보여 드립니다. 주소, 국가지점번호, 지도 위쪽을 12시로 둔 길손님이 바라보시는 쪽, 움직이시는 빠르기나 멈춰 계신지, 위성 오차, 몇 초 전에 받은 자리인지가 나옵니다. 통화 화면은 위에 길손님 카메라를 크게, 아래에 길손이 자리 지도를 작게 함께 보여 드립니다. 지도를 누르시면 지도가 화면 반쯤으로 커지고, 카메라 영상을 누르시면 다시 영상이 커집니다. 지도는 자봉 안에서 그리므로 통화 소리가 끊기지 않습니다. 더 큰 지도가 필요하시면 카카오맵 앱으로 크게 보기를 누르십시오. 지도 앱이 열려도 내 목소리는 길손님께 계속 갑니다. 길손님이 내 자리 보내기를 멈추시면 마지막으로 받은 자리와 몇 초 전인지가 남습니다.",   // 자봉 2.26.0 (261017-A22, 이사장님 승인 2026-10-17)
            // 261019 이사장님 승인 「1」 — 실제 시간(100초·30초·45초)에 맞춤, 겹친 100초 말을 하나로
            "보아드림 서비스 — 거절과 끊김" to "울리는 보아드림 서비스를 거절하시면 길손님께 곧바로 알려 드려 다른 분께 넘어가게 합니다. 100초 안에 받지 않으시면 울림이 저절로 멈추고 닫힙니다. 받으신 뒤 30초 안에 길손님 쪽 연결이 오지 않거나 45초 안에 연결되지 않으면 연결되지 않았습니다라고 알려 드리고 닫습니다. 길눈과 자봉을 한 폰에 함께 깔아 두셨으면, 그 폰에서 보낸 보아드림 서비스 요청은 그 폰의 자봉으로 울리지 않습니다. 받으시면 길손님께 별명, 없으면 등록한 이름으로 알려 드립니다. 여러 분이 함께 받으시면 먼저 받으신 한 분만 이어지고, 다른 분은 다른 분이 먼저 받으셨습니다를 듣고 전화 화면이 닫힙니다. 길손님이 통화를 마치시면 곧바로 닫힙니다. 통화 중에 새 요청이 오면 자봉이 대신 지금 받기 어렵다고 알려 길손님이 곧바로 다른 분께 넘어가시며, 받기를 누른 뒤 8초 안에 연결이 확인되지 않거나 그사이 끊으시면 받기가 풀려 길손님이 오래 기다리지 않으십니다.",   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09)
            "마이크·카메라 켜기 — 설정에 다녀오기" to "점지도를 그리며 하시는 말을 녹음하려면 마이크가, 승강장 문 번호를 읽거나 카메라로 보폭을 재려면 카메라가 켜져 있어야 합니다. 꺼져 있으면 앱이 알려 드리고 켜는 곳을 바로 엽니다. 켜시면 앱이 저절로 앞으로 나옵니다. 폰에 따라 저절로 나오지 못하면 돌아가기 알림을 누르시거나 뒤로 가기를 하십시오. 돌아오시면 무엇이 바뀌었는지 한 번 말씀드립니다.",
            "가족·지인으로 받기 — 내 전화번호 뒷자리로 등록" to "길눈을 쓰시는 가족이나 지인이 나를 콕 집어 화상통화를 요청하실 수 있게 등록합니다. 먼저 길손님이 길눈 설정 탭의 가족·지인 명단에 내 이름과 휴대전화 번호를 적어 두셔야 합니다. 그다음 길눈 점지도 앱 그리기 탭, 보아드림 받기에서 가족·지인을 체크하고, 아래의 가족·지인으로 등록 칸에 내 휴대전화 번호 뒷자리 4개와 길손님이 부르실 내 이름(보기: 큰딸)을 넣고 가족·지인으로 등록하기를 누르십시오. 길손님이 길눈에서 예를 누르시면 연결되고, 이 앱이 연결되었다고 알려 드립니다. 번호를 불러 드리거나 받으실 일은 없습니다. 길손님이 적어 두신 때부터 사흘 안에 넣으시면 됩니다. 그 뒤로 그 길손님이 나를 고르시면 이 폰만 벨소리와 진동이 울리고 화면에 그분 이름이 뜹니다. 자원봉사자로도 함께하시는 분은 두 가지가 다 됩니다.",
            "보아드림 서비스 받지 않기" to "점지도만 그려 주시고 통화는 원치 않으시면, 보아드림 받기 화면에서 역할의 체크를 모두 풀고 이대로 저장하기를 누르십시오. 어떤 요청도 울리지 않습니다. 점지도 그리기는 그대로 쓰십니다. 마음이 바뀌시면 같은 화면에서 다시 체크하시면 됩니다.",
            "보아드림 받기 — 알림 칸의 자봉" to "안드로이드에서는 보아드림 서비스를 받는 동안 알림 칸에 자봉 — 보아드림 서비스를 받고 있습니다가 떠 있습니다. 이것이 5초마다 나스에 길손님의 부름이 왔는지 살핍니다. 알림 칸의 자봉을 지우거나 배터리 아끼기가 자봉을 재우면 늦게 울리거나 울리지 않을 수 있으니, 함께하겠습니다 때 여쭙는 배터리 창에서 허용을 눌러 주십시오. 다시 여시려면 보아드림 받기 화면의 더 보기 안에 배터리 아끼기에서 자봉 빼기가 있습니다. 폰을 껐다 켜셔도 저절로 다시 기다립니다. 2.32.0부터는 15분마다 자봉이 스스로 기다림을 살펴 꺼져 있으면 다시 켜고, 최근 앱 목록에서 자봉을 밀어 닫으셔도 기다림은 이어 갑니다. 받기를 켜 두셨는데 배터리 사용 제한에 걸려 있으면 앱을 열 때 하루 한 번 허용 창을 띄워 드립니다. 갤럭시에서는 설정, 애플리케이션, 자봉, 배터리에서 「제한 없음」을 고르셔도 됩니다.",
            "통화 화면" to "받으시면 탭 위에 통화 화면이 덮입니다. 맨 위에 지금 형편, 그 아래 길손님의 목적지, 길손님 카메라 화면, 맨 아래에 통화 마치기 단추가 있습니다. 연결되면 톡백으로 한 번 알려 드리고, 통화 중에는 자봉 말소리를 내지 않습니다. 이어폰이 없으면 스피커로 들립니다. 폰의 뒤로 동작을 하셔도 통화를 마칩니다. 15초 넘게 도와주시면 마칠 때 고맙다는 말씀을 드립니다.",
            "지금 상태 듣기" to "그리기 탭에서 누르시면 자봉 번호, 보아드림 서비스를 받는지, 보폭, 위성이 잘 잡혔는지를 말씀드립니다.",
            "내 보폭 재기 — 세 번" to "그리기 탭에서 엽니다. 줄자나 바닥 표시로 10미터를 미리 재 둔 곳에서 합니다. 줄자가 없으시면 서울 지하철 1호선부터 8호선의 안전문이 있는 승강장에서, 4 다시 2번 문에서 6 다시 2번 문까지처럼 같은 뒷번호 문으로 두 칸을 걸으시면 40미터입니다. 안전문에 바짝 붙지 마시고, 열차가 드나들지 않고 사람이 적을 때 하십시오. 같은 거리를 보통, 빠르게, 아주 천천히 세 번 걷습니다. 출발점에 서서 걷기 시작을 누르고, 곧게 걸어 도착점에 닿으시면 다 걸었습니다를 누르십시오. 차례마다 걸음 수, 걸린 초, 보폭을 말씀드리고 다음 빠르기를 알려 드립니다. 빠르게가 보통보다 빠르지 않거나, 아주 천천히가 보통보다 느리지 않으면 그 차례를 다시 걷게 합니다. 세 번을 마치면 점지도는 보통 걸음 보폭으로 셈하고, 세 값은 그리신 길과 함께 협회로 보내져 길손님 걸음 빠르기에 맞춰 거리를 고치는 데 쓰입니다. 세 번 재는 까닭은 길손님이 혼자 걸으실 때 봉사자님보다 천천히 걷는 일이 많고, 천천히 걸으면 한 걸음이 짧아지기 때문입니다. 미리 재 둔 곳이 없으면 카메라로 잴 수도 있습니다. 카메라로 걸은 거리를 잴 수 있는 폰에서는 첫 차례 전에 거리 재는 법 단추가 보입니다. 카메라로를 고르시면 폰을 가슴 앞에 세워 들고 카메라가 앞을 보게 한 채, 밝은 곳에서 10미터 넘게 곧게 걸으십시오. 폰이 걸은 거리를 재어 보폭을 셈합니다. 카메라 화면은 띄우지 않고 사진도 남기지 않습니다. 걸어 잴 곳이 없을 때만 키를 넣어 보폭을 어림할 수 있습니다. 어림은 정확하지 않으니 나중에 꼭 세 번 재 주십시오. 아시는 보폭을 센티미터로 넣으셔도 됩니다.",
            "새로고침" to "알림·설정 탭에서 누르시면 등록 정보와 그려 주신 길 수를 나스에서 다시 받습니다.",
            "알림장 — 새 판 인사와 바뀐 것" to "길눈 점지도를 껐다가 켜시면 새 판 소식이 있을 때 첫 화면이 알림장으로 열립니다. 알림장은 제목, 인사, 바뀐 것을 한 줄에 하나씩 차례로 읽어 드립니다. 새 판이 나왔는데 아직 업데이트하지 않으셨으면 제목이 「길눈 점지도 새 판 ○○이 나왔습니다」이고, 아래에 업데이트 단추와 「나중에 — 앱으로 들어가기」 단추가 있습니다. 업데이트를 누르면 새 판을 받아 설치 화면을 엽니다. 나중에나 뒤로 단추를 누르시면 다음에 켜실 때 다시 알려 드립니다. 업데이트하고 처음 켜시면 「이번 판에서 바뀐 것」을 한 번 보여 드리고, 시작하기를 누르시면 앱으로 들어갑니다. 앱을 쓰고 계시거나 닫혀 있을 때 새 판이 나오면 지금처럼 폰 맨 윗줄 알림으로 알려 드립니다. 알림·설정 업데이트 단추 아래의 「알림장 다시 보기」를 누르시면 언제든 다시 들으실 수 있습니다.",   // 261216-AJ1 새방클
            "업데이트 — 새 판 받기" to "자봉 앱은 켤 때와 하루 두 번쯤 협회 서버에 새 판이 나왔는지 스스로 물어봅니다. 새 판이 있으면 폰 알림으로 자봉 새 판이 나왔습니다, 두드리면 업데이트합니다라고 알려 드리고, 그리기 탭 맨 위에도 같은 말과 단추를 한 줄로 띄웁니다. 알림이나 그 줄을 두드리시면 자봉 앱이 새 판을 스스로 받아 설치 화면을 엽니다. 설치를 한 번 눌러 주시면 됩니다. 처음 한 번은 이 출처 허용을 켜는 화면이 열리니 켜신 뒤 폰의 뒤로 동작으로 돌아오시면 이어서 업데이트합니다. 한 번 스스로 업데이트한 뒤로는 폰에 따라 설치를 누르지 않아도 깔립니다. 새 판으로 바뀌면 바뀌었다고 알림을 드립니다. 알림·설정 탭의 새로고침 바로 아래 업데이트 단추로 언제든 새 판이 있는지 살피실 수 있습니다. 그리던 길, 그린 길, 등록 정보, 보폭은 그대로 남습니다. 점지도를 그리는 중이면 다 그리고 올리신 뒤에 업데이트하시기를 권합니다.",
            "구글 시험 참가(테스터 되기)" to "자봉 앱은 지금 구글 플레이 정식 출시 전 시험 중입니다. 구글은 시험 참가 화면에서 테스터 되기를 누른 분만 시험 참가자로 세어, 열두 분 넘게 14일을 채워야 정식 출시를 허락합니다. 협회 홈페이지의 앱 파일로 자봉 앱을 까신 분은 테스터 되기를 거치지 않아 셈에 들지 않습니다. 그래서 홈페이지 파일로 깔린 자봉 앱을 켜시면 자봉 앱이 한 번 시험 참가에 동의하시는지 여쭙습니다. 네를 누르시면 구글의 시험 참가 화면이 열리니, 거기서 테스터 되기를 한 번 눌러 주십시오. 앱은 이미 깔려 있어 다시 깔지 않으셔도 됩니다. 폰의 플레이 스토어가 신청하신 구글 메일로 로그인되어 있어야 테스터 되기가 보입니다. 나중에를 누르시면 사흘 뒤에 한 번 더 여쭙고, 그 뒤로는 묻지 않습니다. 점지도를 그리는 중에는 묻지 않습니다. 구글 플레이에서 자봉 앱을 까신 분은 이미 테스터이시라 묻지 않습니다.",
            "저절로 저장" to "현장에서는 늘 의외의 일이 생기므로 1분마다 저절로 저장합니다. 점지도를 그리는 중에는 1분마다, 표시를 남길 때마다, 앱이 뒤로 갈 때 그리던 길을 저장하고, 앱이 꺼졌다 켜지면 그리던 길을 잠깐 멈춤으로 되살려 이어 그리실 수 있습니다.",
            "몸 센서 — 걸음과 방향을 더 정확하게" to "점지도를 그리시는 동안 폰의 가속도계, 자이로, 나침반을 1초에 50번 읽습니다. 발이 땅에 닿을 때마다 한 걸음을 바로 세고, 몸이 몇 도 돌았는지 자이로로 재어 쇠붙이나 건물 옆에서도 방향이 틀어지지 않게 합니다. 걸음마다 시각, 방향, 돈 각도, 위아래 충격, 높이, 멈춤과 걷기 상태를 한 줄씩 남깁니다. 꺾이셨습니까 물음도 이 각도로 가려 다 도신 뒤에 여쭙니다. 다 걸었습니다를 누르시면 폰 걸음 센서로 센 걸음과 몸 센서로 센 걸음을 견주어, 차이가 크면 알려 드립니다. 폰을 손에 드셔도 주머니에 넣으셔도 됩니다. 기록 모양은 아이폰 자봉 앱과 똑같아 어느 폰으로 그린 점지도든 함께 쓰입니다.",
            "볼거리 표시" to "점지도 그리기 화면에 볼거리 표시 펼치기가 있습니다. 팽나무, 동상, 안내판, 분수처럼 길손님이 찾아가실 만한 것 바로 앞에 서서, 이름과 만져지는 것과 다가가는 법(예를 들어 오른손을 뻗으면 줄기가 닿습니다, 둘레에 낮은 나무 울타리가 있습니다)을 적고 볼거리 남기기를 누르시면 지금 자리와 함께 협회 서버에 남습니다. 걷기 전에도, 그리는 중에도 남길 수 있습니다. 길손님이 그곳을 목적지로 걸어오시면 마지막 스무 걸음을 이 자리로 이끌고, 닿으면 남겨 주신 말을 들려 드립니다. 남기면 박수로 고마움을 전합니다.",
            "점지도 그리기" to "그리기 탭에서 엽니다. 보폭을 먼저 재 두셔야 시작할 수 있습니다. 걷기 시작을 누르시면 출발한 자리 주소를 저절로 적고, 걸음 수와 방향, 위성 자리, 높이를 1초마다 폰 안에 기록합니다. 걷기 시작을 누르신 뒤 처음 15초 동안 폰이 그 전에 걸은 걸음을 한꺼번에 보내 걸음이 갑자기 크게 늘면 그만큼은 저절로 뺍니다. 화면이 꺼지거나 다른 앱을 쓰셔도 알림 칸의 자봉이 붙들어 이어 갑니다. 길을 접어드시면 무슨 길에 접어드셨는지 알려 드립니다. 다 걸었습니다를 누르시면 걸음과 거리, 표시 수를 말씀드리고 도착한 자리 주소를 적어 그린 길로 폰에 담아 둡니다. 그린 길은 같은 화면의 그린 길 펼치기에서 다섯 개씩 보시고, 다섯 줄 아래의 더 보기로 다음 다섯을, 이전 보기로 앞의 다섯을 봅니다. 다 걸으신 뒤 안내 바로 아래 방금 그린 길 올리기를 누르시면 협회로 올라가고, 그린 길 줄을 누르시면 그 길의 올리기, 이름 고치기, 지우기 화면이 열립니다. 2.504.0부터 위성을 1초마다 가장 정확히 받는 것은 점지도 그리기 화면에 들어와 있거나 길을 그리는 동안뿐이고, 자봉을 켜 두기만 하실 때는 위성을 덜 자주 받아 배터리와 열을 아낍니다. 협회로 올린 길도 폰에 원본을 그대로 남겨 둡니다. 협회 서버를 새로 세워 전에 올리신 길이 서버에 없으면, 앱을 켜실 때 폰에 남은 길을 저절로 다시 올립니다. 그대로 두시면 됩니다.",
            "손쉬운 사용과 함께 쓰기 — 바로가기, 큰 글자, 음성 접근" to "안드로이드 접근성 기능과 자봉을 함께 쓰시면 걷는 동안 화면에서 단추를 찾지 않아도 됩니다. 첫째, 바로가기입니다. 홈 화면의 길눈 점지도 아이콘을 길게 누르시면 그리는 길 상태 듣기, 잠깐 멈추기, 다시 걷기가 나옵니다. 자주 쓰시는 것을 길게 눌러 홈 화면으로 끌어다 두시면 한 번 두드려 바로 쓰실 수 있고, 하고 나면 지금 걸음 수와 표시 수를 말로 알려 드립니다. 다 걸었습니다는 잘못 눌러 길이 끝나 버리지 않게 일부러 넣지 않았으니 화면 단추로 눌러 주십시오. 둘째, 큰 글자입니다. 설정, 디스플레이, 글자 크기와 스타일에서 글자를 키우시면 자봉 글자도 함께 커집니다. 셋째, 음성 접근(보이스 액세스)을 쓰시면 단추에 적힌 이름을 말해 누르실 수 있습니다.",   // 2.504.0 (이사장님 지시 2026-12-09 21시)
            "방향은 시계 방향으로" to "점지도의 모든 방향은 시계 방향으로 남깁니다. 걷는 쪽이 12시, 오른손 쪽이 3시, 뒤가 6시, 왼손 쪽이 9시입니다. 꺾임 단추를 누르시면 몸이 돈 만큼 폰이 재서 2시 방향으로 꺾임처럼 남기고, 폰이 먼저 여쭐 때는 실제로 도신 만큼 2시 방향으로 꺾이셨습니까처럼 여쭙니다. 말로 표시에서는 3시, 3시 방향이라고 말씀하셔도 되고, 오른쪽이라고 하셔도 3시 방향으로 꺾임으로 남깁니다. 걸으며 말씀하실 때도 3시 방향에 화단 턱이 있습니다처럼 시계 방향으로 말씀해 주십시오.",
            "그린 길 올리기" to "다 걸었습니다(역 안은 여기가 끝)를 누르시면 저절로 협회로 올라갑니다. 인터넷이 안 되면 폰에 두었다가 이어지는 대로, 앱을 다시 여실 때 저절로 올립니다. 그래도 못 올린 길은 안내 바로 아래 아직 못 올린 길 올리기를 누르시거나, 그린 길 펼치기에서 길을 골라 이 길 올리기를 누르십시오. 협회 서버가 점지도 일곱 가지 약속의 잣대로 점검해, 통과한 길만 점지도 창고에 넣어 길손님이 쓰시게 합니다. 고칠 곳이 있으면 40걸음째에서 길이 크게 꺾였는데 꺾임 표시가 없습니다처럼 걸음 자리로 알려 드리고 올리지 않습니다. 출발지나 도착지 이름이 빠진 것은 그 화면에서 바로 넣고 다시 올리시면 되고, 걸음이나 표시가 빠진 구간은 다시 걸어 새로 그려 주십시오. 함께한 기록판에는 올린 길만 셈합니다. 그린 길 줄에서 올림, 올리기 전, 고칠 곳 있음으로 들립니다. 2.502.0판부터는 도착지 이름이 없으면 다 걸었습니다 뒤 1분을 기다렸다가 올립니다. 그사이 그린 길 화면의 이름 적기로 도착지 이름을 적으시면 그 이름으로 올라갑니다. 걸음이 10걸음도 안 되는 빈 길은 올리지 않고 폰에만 남깁니다.",
            "그린 길 지우기" to "잘못 그린 길은 그린 길 펼치기에서 길을 골라 이 길 지우기를 누르십시오. 이 길을 지울까요 하고 한 번 여쭙고, 네 — 이 길 지우기를 누르시면 폰 안의 길과 그 길의 목소리 토막이 지워집니다. 이미 협회에 올린 길은 협회 창고에 그대로 남습니다.",
            "출발지와 도착지 이름" to "출발지와 도착지는 위성이 잡은 주소가 저절로 들어갑니다. 직접 넣고 싶으시면 걷기 시작 아래의 출발지 이름 칸에 적고 걷기 시작을 누르십시오. 그리는 중에는 다른 표시와 도구 펼치기 안에서, 다 그린 뒤에는 그린 길 화면의 출발지·도착지 이름 고치기에서 적으실 수 있습니다. 직접 넣으신 이름이 있으면 위성 주소로 덮어쓰지 않습니다. GS25 마로니에점 문 앞처럼 문 앞 자리까지 적어 주시면 길손님이 찾아가시기 좋습니다. 이미 협회에 올린 길도 그린 길 화면의 출발지·도착지 이름 고치기에서 이름을 적으시면 협회 점지도 이름이 함께 바뀝니다. 인터넷이 안 되면 앱을 다시 여실 때 저절로 고칩니다. 길을 올린 봉사자 번호로만 고칠 수 있습니다.",
            // 261019 이사장님 승인 「1」 — 실제로 없는 「진동」 말을 뺌
            "안내 말소리 끄기" to "그리는 중 다른 표시와 도구 펼치기 안의 안내 말소리를 끄시면 앱이 하는 안내 말소리가 멈추고, 같은 안내가 화면 글자로만 나옵니다. 톡백을 쓰시면 톡백이 그 안내를 읽습니다. 지금 상태 듣기도 화면 글자로 보여 드립니다. 설정의 말소리와 같은 스위치입니다. 처음 설치하시면 안내 말소리는 꺼져 있습니다. 소리로 들으시려면 설정의 말소리나 그리는 중 펼치기 안의 안내 말소리를 켜 주십시오.",
            "표시 남기기" to "그리는 중 화면 겉에 큰 단추가 일곱 묶음으로 두 칸씩 크게 있습니다. 방향(꺾임, 3시 방향으로 꺾임, 9시 방향으로 꺾임, 굽은 길 시작과 끝, 막다른 길, 3시 방향으로 유턴, 9시 방향으로 유턴), 오르내림(계단 시작, 계단 끝, 올라가는 계단 시작, 내려가는 계단 시작, 오르막, 내리막), 횡단보도(횡단보도 건너기 시작과 끝, 음향신호기 있는 곳), 바닥 턱과 점자블록(오름턱, 내림턱, 점자블록 끊김, 점자블록 있음, 점자블록 다시 이어짐, 점자블록 갈림), 길 조심(조심할 곳, 차 드나드는 곳, 볼라드, 낙상 주의 시작 3시 쪽·9시 쪽·양쪽, 낙상 주의 끝, 길 폭 좁음, 길 폭 넓음), 탈것과 승강기(버스 정류장, 지하철 출입구, 엘리베이터, 에스컬레이터 올라감·내려감·내림), 문과 쉴 곳(문, 화장실, 쉴 곳)입니다. 음향신호기 있는 곳은 신호기 기둥 바로 앞에서, 차 드나드는 곳은 주차장이나 건물의 차 출입구를 가로지르기 직전에, 볼라드는 차 막는 기둥 바로 앞에서 누르십시오. 점자블록 갈림을 누르시면 바깥 길에서도 시계 방향마다 무엇으로 가는 갈래인지(횡단보도, 버스 정류장, 지하철 출입구, 건물 입구 등) 넣는 화면이 나옵니다. 말로 2시 버스 정류장처럼 하셔도 됩니다. 다른 표시와 도구 펼치기 안에는 나머지 표시들과 잠깐 멈춤, 계단 칸수 고치기가 있습니다. 계단은 계단 시작만 찍으셔도 됩니다. 폰이 높이로 올라가는지 내려가는지 바로잡고, 평지를 열 걸음쯤 걸으시면 계단 끝을 처음 평지가 된 자리에 저절로 남깁니다. 쉼터를 사이에 두고 이어지는 계단은 한 묶음으로 남기고, 16, 16, 13 계단처럼 칸 수를 말씀하시면 그대로 담습니다. 한두 칸짜리 짧은 계단은 폰이 가리지 못하니 계단 세 칸처럼 말씀해 주십시오. 역 안처럼 높이가 흔들리는 곳에서는 폰이 바로잡지 않으니 계단 끝도 찍어 주십시오. 횡단보도는 시작을 찍으면 끝도 꼭 찍으셔야 하며, 그 사이 걸음을 셈합니다. 에스컬레이터, 지하철, 버스는 탈 때와 내릴 때를 찍으시면 그 사이는 걸음으로 재지 않습니다. 문은 딱 찍고 두 걸음 앞에서 한 번 더 찍으셔야 확실한 문이 됩니다.",
            // 2.34.0 (261025-A30, 이사장님 승인 2026-10-25 — 박재욱 현장영상해설사 물음, 아이폰 2.34.0과 같음)
            "점자블록 — 가까운 길로 그리고 있는지 없는지만" to "점자블록은 이어졌다 끊어졌다 하는 곳이 많습니다. 그래서 점지도는 점자블록을 따라 돌아가는 길이 아니라 가깝고 안전한 길로 그려 주십시오. 그리고 그 길 위에서 점자블록이 있는지 없는지만 남겨 주십시오. 점자블록이 시작되는 곳에서 점자블록 있음을, 끊어지는 곳에서 점자블록 끊김을, 끊겼다가 다시 나오는 곳에서 점자블록 다시 이어짐을 누르십시오. 말로 표시에서 점자블록 있음, 점자블록 끊김, 점자블록 다시 이어짐이라고 말씀하셔도 됩니다. 길손님께는 그 자리 앞에서 미리, 닿으시면 한 번 더 알려 드립니다. 끊기는 곳이 길손님이 가장 헷갈리시는 곳이니, 목소리 토막에 끊긴 뒤 무엇을 따라가면 되는지, 예를 들어 9시 방향 화단 턱을 따라가시면 됩니다처럼 한마디 남겨 주시면 더 좋습니다. 가까운 길이라도 차가 다니는 길이거나 위험한 곳이 있으면 안전한 길을 먼저 고르시고 조심할 곳을 남겨 주십시오.",
            "꺾임과 굽은 길" to "길이 꺾이는 곳에서는 꺾임 단추 하나만 누르시고 그대로 돌아서 걸으시면 됩니다. 몇 시 방향인지는 고르지 않으셔도 됩니다. 폰의 회전 센서가 몸이 돈 만큼 재서, 다 도신 뒤 2시 방향으로 꺾임처럼 남기고 화면 글로 알려 드립니다. 위성은 쓰지 않으므로 건물 옆에서도 맞습니다. 25도보다 적게 도셨으면 꺾임이 아니므로 남기지 않습니다. 방향이 틀렸으면 곧바로 말로 표시를 누르고 몇 시 방향인지 말씀하시면, 새로 남기지 않고 방금 것을 고칩니다. 공원 산책로나 건물을 끼고 도는 길처럼 몇 걸음에 걸쳐 둥글게 돌아가는 곳은 굽은 길이 시작되는 곳에서 굽은 길 시작을, 다 돌아 곧장 가게 되는 곳에서 굽은 길 끝을 누르십시오. 그 사이 걸음과 돈 방향을 폰이 재서 15걸음 동안 3시 방향으로 천천히 굽은 길처럼 남기고, 길손님께는 굽은 길 앞에서 미리 알려 드립니다. 모두 녹음을 켜 두셨으면 표시를 남긴 뒤 곧바로 꺾는 곳에서 손이나 지팡이로 알 수 있는 것, 예를 들어 벽이 끝나는 모서리처럼 한마디 남겨 주십시오. 길손님이 걸으실 때 그 목소리를 들려 드립니다. 꺾임과 굽은 길은 폰이 저절로 남기기도 합니다. 걷다가 몸이 35도 넘게 돌고 다시 곧게 걸으시면, 12걸음 안에 다 돈 것은 꺾임으로, 더 길게 천천히 돈 것은 굽은 길로 폰이 알아채 남기고 짧게 진동합니다. 틀렸으면 30초 안에 화면 맨 위의 방금 저절로 남긴 표시 빼기를 누르십시오. 손으로 꺾임이나 굽은 길을 누르신 자리에서는 저절로 남기지 않습니다. 다른 표시와 도구 펼치기 안의 꺾임·굽은 길 저절로 남기기로 끄고 켤 수 있으며, 처음에는 켜져 있습니다. 올린 점지도는 협회가 A급, B급, C급으로 매깁니다. A급은 점검에서 고칠 곳이 없고 출발과 도착 이름이 있으며 걸음 거리와 위성 거리가 거의 맞는 길입니다. B급은 고칠 곳이 3곳 이하인 길, C급은 걸음이 빈 구간이 있거나 고칠 곳이 많은 길입니다. B급과 C급은 보완 목록에 올라 그린 분이나 다른 봉사자 누구든 이어서 보완할 수 있고, 보완해서 기준을 넘으면 등급이 저절로 오릅니다.",
            "승강장 문 번호 저절로 읽기와 갈래길" to "역 안을 그리시면 걷기 시작부터 폰 뒤 카메라가 켜지고, 화면에 카메라가 비추는 장면이 나옵니다. 승강장에서는 폰 뒤 카메라를 3시나 9시 방향의 스크린도어 쪽으로 돌려 들고 지나가기만 하시면, 문 옆 묵자 표지의 4-2 같은 칸과 문 번호, 어느 방면인지를 폰이 저절로 읽어 그 걸음 자리에 승강장 문 4-2 표시를 남기고 진동합니다. 멈추거나 점자를 만지지 않으셔도 됩니다. 읽은 표지 둘레만 잘라 사진으로 붙여, 협회가 번호가 맞는지 살핍니다. 역 안을 걷는 동안은 걷는 길을 동영상으로도 담아 두었다가 와이파이에 이어졌을 때 협회로 올립니다. 말하며 걷기로 마이크를 쓰시는 동안은 동영상에 소리가 담기지 않습니다. 카메라 단추로 끄고 켤 수 있습니다. 갈림길에서는 갈림길, 갈래길, 점자블록 갈림 가운데 어느 말이든 하시거나 단추를 누르시면 갈래 넣기 화면이 됩니다. 1시부터 12시까지 시계 방향을 고르고 그 쪽에 있는 것(화장실, 출구, 에스컬레이터, 계단, 엘리베이터, 개찰구, 승강장, 그 역의 승강기 이름 등)을 고르십시오. 갈래는 몇 개든 넣을 수 있고 시간 제한은 없습니다. 말로 2시 엘리베이터, 9시 내려가는 계단처럼 이어서 말씀하셔도 됩니다. 다 넣으시면 갈래 다 넣었습니다를 누르십시오. 길눈은 갈림길에서 갈래를 모두 알려 드립니다.",
            "지하철역 안 점지도 그리기" to "그리기 탭의 지하철역 안 그리기 펼치기에서 합니다. 위성은 쓰지 않습니다. 역 이름을 넣고 역 이름 확인을 누르시면 서울 지하철 역 목록에서 이름을 바로잡고 호선을 알려 드립니다. 호선이 여럿인 역은 서 계신 출구 쪽 호선을 고르시고, 모르시면 비워 두셔도 됩니다. 다음에 출구 기둥이나 안내판에 있는 출구 번호를 넣으시면 맞습니다, 3호선 약수역 5번 출구 앞에서 시작 단추가 나옵니다. 누르시면 그 자리를 출발 도장으로 찍고 걷기를 시작합니다. 역 안에서 이어 그리실 때는 출구가 아닌 자리에서 시작하기를 펼쳐 개찰구, 승강장 타는 곳 같은 지금 선 자리를 고르십시오. 도착은 미리 고르지 않습니다. 다 걸으신 자리에서 여기가 끝을 누르시거나 말씀하시면 그 자리가 도착이 되고, 마지막에 남긴 표시(문 번호, 개찰구 등)로 이름을 붙입니다. 그리는 동안 폰은 방향을 말하거나 되묻지 않고 진동만 합니다. 계단, 에스컬레이터, 엘리베이터는 폰이 높이를 재지만 역 안은 열차 바람으로 높이가 흔들리기 쉬워, 흔들릴 때는 폰이 바로잡지 않습니다. 계단 칸 수는 16, 16, 13 계단처럼 말씀해 주시면 가장 정확합니다. 승강장에서는 가장자리 쪽으로 걷지 마시고 점자블록 안쪽으로 걸어 주십시오. 다 마치면 저절로 협회로 올라갑니다. 안드로이드 폰은 역 안에서 표시를 남길 때마다 둘레의 지하철 비콘 번호와 세기를 함께 남깁니다. 비콘은 소리를 내지 않고 번호만 내보내는 블루투스 장치로, 모이면 길눈이 위성 없이 지금 어느 기준점 근처인지 알아챕니다. 사람의 폰이나 이어폰 같은 기기는 남기지 않습니다.",
            "폰이 먼저 찾는 꺾임" to "걸으시다 몸이 돌면 폰이 회전 센서로 알아보고 꺾임을 먼저 남깁니다. 맞으면 꺾임 단추를 누르시거나 꺾임이라고 말씀하십시오. 폰이 찾은 꺾임이 맞다고 담깁니다. 몇 시 방향이 다르면 3시 방향으로 꺾임처럼 말씀하시면 그대로 고칩니다. 틀렸으면 아니야라고 하시거나 방금 저절로 남긴 표시 빼기를 누르십시오. 말하며 걷기 중에는 폰이 말하지 않고 꺾임 단추에 불을 켜고 소리를 냅니다.",
            "계단과 횡단보도 끝은 저절로" to "계단 시작을 남기시면, 계단이 끝나 평지를 걸으실 때 폰이 높이로 알아보고 계단 끝을 저절로 남깁니다. 횡단보도는 건너편 인도에 올라서시면 끝을 눌러 주십시오. 끝을 잊으시고 다른 표시를 남기시면 그 자리에 끝을 저절로 남기고, 다 걸었습니다를 누르시면 다 걸은 자리에 남깁니다. 저절로 남긴 끝은 협회 점검에서 한 번 더 살핍니다.",
            "걷는 자리 점검과 다 걸은 뒤 읽기" to "걸으시는 동안 걸음이 세어지지 않거나 고르게 세어지지 않으면 그 자리에서 바로 알려 드립니다. 그때는 폰을 가슴 앞에 바로 들고 일정하게 걸어 주십시오. 다 걸었습니다를 누르시면 남기신 표시를 차례로, 앞 표시에서 몇 걸음 가서 무엇인지 읽어 드립니다. 다시 들으시려면 방금 그린 길 차례로 다시 듣기를 누르십시오. 틀린 곳이 있으면 그 길을 지우고 다시 그려 주십시오.",
            "말하며 걷기 — 걸으며 말로 표시" to "걷기 시작을 누르면 다 걸었습니다를 누를 때까지 마이크가 켜져 있습니다. 걸으시면서 단추에 적힌 말, 예를 들어 3시 방향으로 꺾임, 올라가는 계단 시작, 계단 끝, 횡단보도 건너기 시작, 문처럼 말씀하시면 말을 시작한 그 걸음 자리에 표시가 남습니다. 알아들으면 화면의 같은 이름 단추에 3초 동안 노랗게 불이 들어오고 짧은 소리와 진동이 한 번 납니다. 자봉은 이때 말로 대답하지 않습니다. 틀렸으면 30초 안에 아니야 또는 취소라고 하시면 방금 말로 남긴 표시를 뺍니다. 단추에 없는 말, 예를 들어 바닥이 미끄러워요는 표시로 만들지 않고 그 자리의 말 기록으로 남겨 협회가 길 안내에 쓸 말을 고릅니다. 자봉이 안내 말을 하는 동안 들어온 말은 받지 않습니다. 말 대신 큰 단추를 누르셔도 똑같이 남습니다. 끄시려면 걷는 화면의 다른 표시와 도구에서 말하며 걷기를 누르십시오. 처음 쓰실 때 마이크 허락을 여쭙니다.",
            "큰 단추 — 걷는 화면 차례" to "걷는 화면은 지금 필요한 것부터 위에 놓입니다. 맨 위는 방금 들은 말 칸입니다. 말씀하신 것을 받아쓴 그대로와, 무엇으로 남겼는지가 나옵니다. 말로 남기셨으면 그 바로 밑에 방금 것 빼기와 말로 다시 고치기 단추가 있습니다. 큰 단추를 눌러 남기셨으면 고치기 칸이 누르신 단추 묶음 바로 밑에 노란 테두리로 나옵니다. 거기서 빼기, 말로 다시 고치기를 하시고, 계단이면 계단 칸수도 그 자리에서 고치십시오. 말로 다시 고치기를 누르고 맞는 이름을 말씀하시면 방금 것을 빼고 그 자리에 새로 남깁니다. 표시로 알아듣지 못한 말도 그대로 나오고, 들은 말 그대로 표시로 남기기를 누르시면 말한 그 자리에 표시가 됩니다. 그다음은 지금 상황 단추입니다. 계단을 오르내리는 중이면 계단 끝과 계단 칸 수 말하기가, 에스컬레이터나 엘리베이터를 타고 있으면 내림 단추가, 엘리베이터 안이면 층 단추가 먼저 나옵니다. 역 안에서는 그 아래에 카메라 장면과 카메라 단추가 있습니다. 큰 단추는 묶음마다 제목이 있어 화면낭독기의 제목 이동으로 건너뛰실 수 있습니다. 바깥 길은 방향, 오르내림, 횡단보도(바로 밑에 음향신호기 울리기), 바닥 턱과 점자블록, 길 조심, 탈것과 승강기, 문과 쉴 곳 차례입니다. 역 안은 방향, 오르내림, 역 시설, 바닥과 장애물, 편의 시설 차례입니다. 묶음 다음에 출발지·도착지 이름 칸과 이름 적기가 있고, 그 바로 밑에 다 걸었습니다(역 안은 여기가 끝)가 늘 같은 자리에 있습니다. 도착지 이름을 적어 두셔야 길눈 이용자가 그 이름으로 찾을 수 있습니다. 말하며 걷기가 꺼져 있을 때만 말로 표시 단추가 나옵니다. 지도와 볼거리 표시는 바깥 길에서만 나옵니다. 켜고 끄는 설정과 그 밖의 표시는 맨 아래 다른 표시와 도구 펼치기 안에 있습니다. 단추 글자가 곧 말로 하실 말입니다.",
            "말로 표시" to "손이 바쁘실 때 말로 표시 단추를 누르고 계단 시작, 3시 방향, 횡단보도 끝, 문처럼 말씀하시면 단추를 누른 그 자리에 표시를 남깁니다. 꺾임, 모퉁이, 굽은 길, 굽은 길 끝도 알아듣습니다. 좌회전, 우회전, 건널목, 승강기 같은 말도 알아듣습니다. 단추에 없는 것은 벤치, 공사 가림막처럼 말씀하신 그대로 표시로 남깁니다. 되묻지 않고 그대로 남깁니다. 틀렸으면 아니야라고 하시거나 방금 표시 빼기를 누르십시오. 화면에 듣는 중이라고 나오면 말씀하십시오. 처음 쓰실 때 마이크 허락을 여쭙니다. 받아쓰기는 폰의 구글 음성 인식을 씁니다.",
            // 261019 이사장님 승인 「1」 — 보완 부탁 목록을 다섯 건씩(더 보기)
            "보완 부탁" to "올린 길은 협회 점검에서 고칠 곳이 나와도 모두 받아 점지도 창고에 넣고, 보완 필요 표를 붙여 보완 목록에도 올립니다. 그린 분이나 다른 봉사자 누구든 이어서 보완할 수 있습니다. 「조금만 더 보완해 주세요. 시각장애인이 기다립니다」로 보완을 부탁드립니다. 그리기 탭에 보완 부탁 몇 건이 한 줄로 뜨고, 알림·설정 탭 맨 위에 길마다 단계와 기한이 나옵니다. 다섯 건씩 보여 드리며, 더 있으면 아래의 더 보기를 누르시면 됩니다. 길을 누르시면 고칠 곳을 몇 걸음째인지와 빛깔(빨강은 따라 걸을 수 없게 하는 것, 주황은 방향 빠짐, 노랑은 목소리 토막 손볼 것)로 보여 드리고, 빨강은 깜박입니다. 고칠 곳 말로 듣기를 누르시면 차례로 읽어 드립니다. 3일째에는 앱을 여실 때 한 번 다시 알려 드리고, 7일이 지나도 보완이 없으면 협회 보완팀이 맡습니다. 그린 분의 이름은 그대로 남습니다. 같은 출발지와 도착지로 다시 걸어 점검을 통과하면 저절로 보완 완료가 됩니다. 보완 부탁 한 건 화면 맨 위의 보완하기를 누르시면 출발지와 도착지가 그 길과 같게 들어간 채 그리기 탭으로 옮겨 가고, 점지도 그리기 단추에 보완 길이라고 나옵니다. 걷기 시작을 누르시면 그 이름으로 그려지고, 올려서 협회 점검을 통과하면 보완 완료가 됩니다. 그리기 화면의 보완 그만두기를 누르시면 보통 그리기로 돌아갑니다. 보완 부탁 목록 줄마다 협회가 매긴 등급이 A급, B급, C급으로 붙고, 한 건 화면 맨 위에 지금 몇 급인지와 보완하면 어떻게 되는지 알려 드립니다.",
            "1365 아이디 넣기·고치기" to "내 기록 탭에서 1365 아이디 넣기(넣은 분은 1365 아이디 고치기)를 누르시면 칸이 열립니다. 아이디를 적고 1365 아이디 넣기 — 협회 등록에도를 누르시면 협회 등록 창고에도 함께 들어가고, 지난 봉사 기록도 이 아이디에 이어 붙습니다. 칸을 비우고 누르시면 지웁니다. 폰에 네 자리 숫자가 없으면 등록 때 정하신 네 자리 숫자를 한 번 여쭙니다.",
            "걸으며 하는 말 모두 녹음" to "점지도 일곱 가지 약속의 일곱째입니다. 걷기를 시작하시면 다 걸었습니다를 누르실 때까지, 걸으시면서 하시는 말을 폰이 모두 녹음합니다. 말소리가 날 때만 담고, 말을 시작하신 걸음 자리에 묶습니다. 녹음하는 동안 폰은 딩동 소리도 안내 말도 내지 않고, 화면 맨 위에 녹음 중이라고만 보입니다. 시작 안내를 말하는 동안에는 담지 않으니, 안내가 끝난 뒤 말씀해 주십시오. 계단 시작, 3시 방향으로 꺾임처럼 단추에 적힌 말을 하시면 그 자리에 표시가 남고, 화면의 방금 들은 말 칸에 글자로 나타나며 같은 단추에 불이 들어옵니다. 틀렸으면 바로 아래 단추에서 빼거나 고치십시오. 표시를 남긴 뒤 10초 안에 하신 첫마디는 시각장애인이 그 자리에 닿기 전에 들으실 수 있게 점지도에 실립니다. 손이나 지팡이로 알 수 있는 것을 말씀해 주시면 가장 좋습니다. 그 밖의 말은 협회가 점지도를 다듬을 때만 쓰고 길손님께는 들려 드리지 않습니다. 곁에 계신 분의 말도 함께 담길 수 있으니, 사사로운 이야기를 하실 때는 잠깐 멈춤을 누르십시오. 멈춘 동안에는 녹음하지 않습니다. 다른 표시와 도구 펼치기 안의 걸으며 하는 말 모두 녹음에서 끄고 켤 수 있습니다. 안드로이드 13보다 낮은 폰이나 받아쓰기에 소리를 건넬 수 없는 폰에서는 녹음만 되고, 글자로 옮기는 일은 협회가 합니다. 그때는 표시를 단추로 남기거나 말로 표시 단추를 눌러 말씀하십시오. 녹음을 끄시면 예전처럼 걸으며 하는 말이 바로 표시가 됩니다.",
            "폰이 먼저 여쭘" to "봉사자분들의 말씀에 따라 계단은 폰이 먼저 여쭙지 않습니다. 계단 시작과 계단 끝은 단추나 말로 표시로 남겨 주십시오. 꺾임 여쭙기는 처음에는 꺼져 있고, 그리는 중 다른 표시와 도구 펼치기 안의 꺾임 여쭙기를 켜시면 방향이 크게 바뀔 때 2시 방향으로 꺾이셨습니까처럼 실제로 도신 만큼 시계 방향으로 여쭙니다. 네라고 말씀하시거나 화면 맨 위에 나오는 네 단추를 누르셔야 표시가 되며, 바뀐 것을 알아챈 그 자리에 남깁니다. 아니오면 남기지 않습니다. 20초 동안 답이 없으면 물음을 거둡니다. 말로 답하시려면 마이크 허락이 있어야 합니다.",
            "나눔 탭 — 그려 주세요" to "나눔 탭 맨 위에 있습니다. 길손님이 그려 주었으면 하고 부탁한 길이 다섯 개씩 나오며, 아직 안 그려진 부탁이 먼저 나옵니다. 줄을 누르시면 출발지와 도착지, 남긴 말이 나오고, 이 길 그리러 가기를 누르시면 그리기 탭으로 옮겨 가 어디부터 어디까지 걸으면 되는지 말씀드립니다. 걷기 시작을 누르시면 출발지와 도착지 이름이 부탁대로 들어가고, 다 그려 올리셔서 협회 점검을 통과하면 저절로 큰 박수와 함께 길손님께 다 그렸다고 알려집니다. 점검을 거치지 않은 길이 길손님께 가지 않도록 손으로 다 그렸습니다를 누르는 단추는 없앴습니다. 그리기 화면에서 부탁 길 그만두기를 누르시면 보통 그리기로 돌아갑니다. 응원 한마디 남기기로 짧은 말을 남기실 수 있고, 이름 대신 자봉 번호로 적힙니다. 길손님이 출발지를 이름 없이 위성 위치로 남긴 부탁은 출발지 이름 확인 필요로 나오고, 걷기 시작을 누르면 출발 자리 주소를 저절로 적습니다. 새 부탁은 건물이나 가게 이름으로만 올라옵니다.",
            // 261019 이사장님 승인 「1」 — 기록판은 올려서 점검을 통과한 길만 셈함
            "함께한 기록판" to "나눔 탭 셋째 줄에 있습니다. 모두 그린 길 수, 이번 주 함께 그린 길과 거리, 이번 주 가장 많이 그려 주신 분(자봉 번호, 1등부터 3등), 모두 보낸 응원 박수를 크게 보여 드리고 소리로도 읽어 드립니다. 그린 길을 올려 협회 점검에서 받아들여지면 그 길이 기록판에 저절로 셈해집니다. 이번 주 모든 자봉님께 응원 박수 보내기는 한 주에 한 번 보낼 수 있습니다. 기록판은 협회 리눅스 서버가 맡으며, 서버가 잠시 쉬면 쉬고 있다고 알려 드립니다.",
            "나눔 탭 — 걸음 나눔과 나눔 마당" to "걸음 나눔은 시각장애인과 자원봉사자가 함께 쓰는 이야기 마당입니다. 불쾌한 글은 글마다 있는 신고하기·보지 않기 펼치기에서 신고하시면 바로 가려지고 협회가 살펴보며, 그 분 글 보지 않기로 이 폰에서 그 별명의 글을 감출 수 있습니다. 욕설, 비방, 불쾌한 글은 올릴 수 없습니다. 다섯 개씩 나오고, 글마다 응원 박수 단추가 있어 한 글에 한 번 박수를 보낼 수 있습니다. 한마디 적기를 펼쳐 봉사 이야기나 응원 한마디를 올리시면 박수로 고마움을 전합니다. 이름 대신 자봉 번호로 적힙니다. 더 보기 펼치기 안에 나눔 마당(드립니다, 찾습니다, 글 올리기, 다 나눴습니다)과 함께하기(자원봉사 교육과 제도 안내, 다 읽었습니다 남기기)가 있습니다.",
            "회원 탈퇴" to "알림·설정 탭의 더 보기 펼치기 안에 회원 탈퇴 단추가 있습니다. 누르시면 한 번 더 여쭙고, 탈퇴하기를 누르시면 협회 등록 창고에서 이름, 연락처, 1365 아이디, 네 자리 숫자를 지우고 이 폰의 등록도 지웁니다. 그려 주신 길은 시각장애인을 위해 이름 없이 그대로 남습니다. 되돌릴 수 없으며, 다시 쓰시려면 새로 등록하셔야 합니다. 폰에 네 자리 숫자가 없으면 단추 아래 칸에 등록 때 정하신 네 자리 숫자를 먼저 적어 주십시오. 이 폰에서만 등록을 지우고 나중에 이어 쓰시려면 이 폰에서 등록 지우기를 누르십시오.",
            "판 기록" to "알림·설정 탭의 더 보기 안에 있습니다. 판마다 무엇을 고쳤는지 적어 둡니다."
        )
    }
}

// MARK: 처음 등록 — 아이폰 DeungrokView 와 같음
// 2.23.0 (261014-A19, 이사장님 승인 2026-10-14) — 처음엔 가볍게: 이름, 연락처, 네 자리 숫자만. 약속과 문제는 내 기록 탭 교육 마당으로

class DeungrokHwamyeon : JbHwamyeon("자원봉사 등록") {
    private var dangye = 0          // 0 첫 화면, 1 적기, 4 이어 쓰기, 5 환영
    private var ireum = ""
    private var yeonrak = ""
    private var jam = ""
    private var beonhoIeo = ""
    private var allim = ""
    private var boneunJung = false
    var hwanyeongJung = false
        private set

    /** 알리기 — 화면 맨 위에 글로 두고 길눈 목소리로 말함(말소리를 꺼 두셨으면 Sori 가 톡백으로 알림) */
    private fun allyeo(t: JabongActivity, m: String) { allim = m; t.dasiGeurigi(); Sori.meomchugi(); Sori.mal(m) }

    private fun hwanyeongKkeut(t: JabongActivity) {
        hwanyeongJung = false; dangye = 0; allim = ""; Sori.meomchugi(); t.tabGo(0)
    }

    /** 폰의 뒤로 동작 — 등록 단계 안에서 앞 단계로 */
    fun dwiro(t: JabongActivity) {
        when (dangye) {
            0 -> Sori.mal("여기가 첫 화면입니다.", MalGeup.JEONGBO)
            5 -> hwanyeongKkeut(t)
            else -> { dangye = 0; allim = ""; jam = ""; beonhoIeo = ""; t.dasiGeurigi() }   // 261019 이사장님 승인 「1」 — 이름·연락처는 두고 네 자리 숫자와 자봉 번호는 비움
        }
    }

    override fun chaeugi(t: JabongActivity) {
        if (dangye == 5) { hwanyeong(t); return }
        if (allim.isNotEmpty()) t.gibon(t.keunGeul(allim, 22f))
        when (dangye) {
            0 -> {
                t.keunGeul("길눈 자봉에 오신 것을 환영합니다", 28f)
                t.geul("여러분이 걸으며 그리는 점지도가 시각장애인이 혼자 걷는 길이 됩니다. 등록은 이름, 연락처, 네 자리 숫자만 적으시면 1분이면 끝납니다.", true)
                t.danchu("등록 시작하기") { dangye = 1; allyeo(t, "이름부터 적어 주십시오.") }
                t.danchu("웹 자봉에서 이미 등록했습니다 — 자봉 번호로 이어 쓰기") { dangye = 4; allyeo(t, "자봉 번호와 네 자리 숫자를 적어 주십시오.") }
            }
            1 -> {
                t.ipryeok("이름", ireum, InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PERSON_NAME) { ireum = it }
                t.ipryeok("연락처 — 보완 요청과 회신을 드릴 때 씁니다", yeonrak, InputType.TYPE_CLASS_PHONE) { yeonrak = it }
                t.ipryeok("네 자리 숫자 — 나중에 등록 정보를 고치실 때 씁니다", jam, InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD) { jam = it }
                t.geul("1365 아이디는 나중에 내 기록 탭에서 넣으시면 됩니다.", true)
                t.danchu(if (boneunJung) "등록하는 중입니다" else "등록 마치기") {
                    if (boneunJung) return@danchu
                    if (ireum.trim().isEmpty()) { allyeo(t, "이름 칸이 비어 있습니다. 이름을 적어 주십시오."); return@danchu }
                    if (yeonrak.count { it.isDigit() } < 9) { allyeo(t, "연락처가 짧습니다. 전화번호를 끝까지 적어 주십시오."); return@danchu }
                    if (jam.count { it.isDigit() } != 4) { allyeo(t, "네 자리 숫자 칸에 숫자 네 개를 정해 적어 주십시오."); return@danchu }
                    deungrokHagi(t)
                }
                t.danchu("뒤로 — 등록 첫 화면으로") { dangye = 0; allim = ""; jam = ""; beonhoIeo = ""; t.dasiGeurigi() }   // 261019 이사장님 승인 「1」 — 이름·연락처는 두고 네 자리 숫자와 자봉 번호는 비움
            }
            else -> {
                t.ipryeok("자봉 번호 — 예를 들어 J0001", beonhoIeo, InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS) { beonhoIeo = it }
                t.ipryeok("네 자리 숫자", jam, InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD) { jam = it }
                t.danchu("이어 쓰기") {
                    if (boneunJung) return@danchu
                    boneunJung = true
                    allyeo(t, "찾는 중입니다.")
                    JabongNae.ieoSseugi(beonhoIeo, jam) { why ->
                        boneunJung = false
                        if (why != null) allyeo(t, why)
                        else { allim = ""; Sori.mal("${JabongNae.ireum}님, 이어서 쓰십니다. 자봉 번호는 ${JabongNae.beonho}입니다.") }
                    }
                }
                t.danchu("뒤로 — 등록 첫 화면으로") { dangye = 0; allim = ""; jam = ""; beonhoIeo = ""; t.dasiGeurigi() }   // 261019 이사장님 승인 「1」 — 이름·연락처는 두고 네 자리 숫자와 자봉 번호는 비움
            }
        }
    }

    /** 등록을 마친 환영 화면 — 봉사의 보람을 느끼게. 2.23.0 단추 하나 「첫 길 그려 보기」 */
    private fun hwanyeong(t: JabongActivity) {
        t.chojeom(t.keunGeul("환영합니다, ${JabongNae.ireum}님!", 30f))
        t.kadeu("자봉 번호 ${JabongNae.beonho}")
        t.geul("오늘부터 걸으시는 한 걸음 한 걸음이 시각장애인이 혼자 걷는 길이 됩니다. 함께해 주셔서 고맙습니다.", true)
        t.geul("어렵지 않습니다. 집 앞 가까운 길 하나부터 그려 보세요.", true)
        t.danchu("첫 길 그려 보기") { hwanyeongKkeut(t) }
    }

    private fun deungrokHagi(t: JabongActivity) {
        boneunJung = true
        hwanyeongJung = true   // 등록이 되는 순간 탭으로 넘어가지 않고 환영 화면부터
        allyeo(t, "등록하는 중입니다.")
        JabongNae.deungrok(ireum.trim(), yeonrak, "", "", jam) { why ->
            boneunJung = false
            if (why != null) { hwanyeongJung = false; allyeo(t, why) }
            else {
                allim = ""; dangye = 5
                t.dasiGeurigi()
                Baksu.chigi(true)
                Jindong.hagi("arrive")
                Sori.meomchugi()
                Sori.mal("등록을 마쳤습니다. 환영합니다, ${JabongNae.ireum}님. 자봉 번호는 ${JabongNae.beonho}입니다. 오늘부터 걸으시는 한 걸음 한 걸음이 시각장애인이 혼자 걷는 길이 됩니다. 어렵지 않습니다. 첫 길 그려 보기를 눌러 집 앞 가까운 길 하나부터 그려 보세요.")
            }
        }
    }
}
