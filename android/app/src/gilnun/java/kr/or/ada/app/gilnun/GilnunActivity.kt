// 안드로이드 길눈 — 첫 틀과 화면(2.0.0, 빌드 261001-A1, 대표님 승인: 껍데기 앱이 아니라 속까지 앱)
// 아이폰 길눈과 같은 화면 원칙:
//   탭 다섯(길 찾기, 둘러보기, 음악·방송, 나눔, 설정)은 속 화면에도 늘 보임. 탭마다 따로 길을 쌓음
//   속 화면의 뒤로 단추는 위에 하나(탭 바가 아래에 있으므로). 폰의 뒤로 동작도 앞 화면으로 — 앱 밖으로 튀어 나가지 않음
//   화면이 바뀌면 커서를 첫 줄로. 자주 쓰는 것만 겉에 두고 나머지는 펼치기 안에. 새로고침은 설정에 하나
// 2.2.0(빌드 261002-A4, 대표님 지시) 길 찾기 탭에 점지도 따라 걷기(JeomHwamyeon.kt). 결과 목록은 첫 결과 줄로 커서를 옮김(chojeomOmgigi)
// 2.3.0(빌드 261002-A6, 대표님 지시) 음향신호기(SinhogiEngine.kt) — 길 찾기 탭에 음향신호기 펼치기(위치 안내·신호 안내 울리기, 찾기),
//   설정에 음향신호기 자동으로 잡기(처음부터 켜짐). 근처 기기 허락은 처음 켤 때 함께 여쭙고, 손으로 울릴 때 없으면 그 자리에서 다시 여쭘
// 2.4.0(빌드 261002-A7, 대표님 지시) 말로 하기(MalHagi.kt) — 길 찾기 탭 맨 위 첫 줄에 큰 말로 하기 단추. 마이크 허락은 처음 누를 때 여쭘.
//   걸으실 때 한 손에 지팡이 — 길눈 화면이 켜져 있으면 이어폰 재생 단추를 길게(0.6초 넘게) 눌러도 열림. 짧게 누르면 음악 앱에 그대로 돌려줌.
//   단추 글자는 화면을 다시 그리지 않고 그 자리에서만 바꿈(톡백 커서가 흔들리지 않게)
// 2.5.0(빌드 261002-A8, 대표님 지시) 갤럭시 워치와 잇기(WatchLink.sijak). 지금 내 자리 한 줄을 워치와 함께 씀(jariMunjang). 도움말에 갤럭시 워치 길눈
// 2.6.0(빌드 261002-A9, 대표님 지시) 긴급통화서비스(GinGeup.kt·GinGeupHwamyeon.kt) — 길 찾기 탭 말로 하기 바로 아래에 긴급통화서비스 단추(급한 일이라 겉에).
//   설정 탭에 가족·지인 명단과 받는 분 화면에 뜰 내 이름. 카메라·마이크 허락은 요청을 누를 때 여쭘(tonghwaHeorak).
//   통화 중 폰의 뒤로 동작은 묻지 않고 통화를 끊고 알려 드림(앱 밖으로 말없이 나가지 않음). 길눈 화면이 닫히면 통화를 끊고 치움
// 2.7.0(빌드 261002-B1, 대표님 지시 「안드로이드에서도 이 원칙 지켜서 동일하게」) 아이폰 길눈의 나머지 기능을 한꺼번에 옮김(묶음 b1~b6)
//   길 찾기 탭 첫 화면을 GilChatgiSae(GilChatgiHwamyeon.kt)로 — 목적지·여정·안내·지하철·버스(YeojeongEngine.sijak). 말로 하기는 2.4.0에 승인된 대로 맨 위 첫 줄
//     (읽지 않은 긴급 공지가 있을 때만 그 한 줄이 위에). 점지도 마저(JeomEngine.appSijak — 이어 걷기, 흔들면, 이어폰·리모컨 단추)
//   둘러보기 탭 DulreoCheot(카메라 눈·둘레 찾기·사진 읽어 주기 — 현장영상해설 받기 줄은 2.58.0부터 감춤), 음악·방송 탭 BangsongCheot, 나눔 탭 NanumCheotHwamyeon
//   설정 탭에 알림, 말하기 설정, 점지도와 걸음, 여기서 점검, 내 서류 보관함, 폰 펼치기(흔들면 자리 번호·현 위치정보 말할 내용), 관리자 시험 — 카메라 눈
//   허락 번호: 7 처음, 8 음향신호기, 9 마이크, 10 화상통화, 11 카메라 눈, 21 폰 알림(GongjiEngine.HEORAK_BEON)
package kr.or.ada.app.gilnun

import android.Manifest
import android.bluetooth.BluetoothAdapter
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.text.InputType
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.activity.OnBackPressedCallback
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.widget.doAfterTextChanged
import java.lang.ref.WeakReference

/** 화면 하나 — 제목과 줄들 */
abstract class Hwamyeon(val jemok: String) {
    abstract fun chaeugi(t: GilnunActivity)
    open fun boilttae(t: GilnunActivity) {}
}

class GilnunActivity : AppCompatActivity() {

    private lateinit var nae: LinearLayout
    private lateinit var seuk: ScrollView
    private lateinit var tabJul: LinearLayout
    private val tabIreum = listOf("길 찾기", "둘러보기", "음악·방송", "나눔", "설정")
    private val gil = List(5) { ArrayList<Hwamyeon>() }
    private var tab = 0
    private var cheotJul: View? = null
    private var heorakDwi: (() -> Unit)? = null   // 2.3.0 근처 기기 허락을 받으면 이어 할 일
    private var maikDwi: ((Boolean) -> Unit)? = null   // 2.4.0 마이크 허락을 받으면 이어 할 일
    private var tonghwaDwi: (() -> Unit)? = null      // 2.6.0 카메라·마이크 허락을 여쭌 뒤 이어 할 일(허락하지 않으셔도 이어 감)

    companion object {
        val NAM = Color.rgb(18, 52, 110)
        val NOKSAEK = Color.rgb(255, 204, 0)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        System.setProperty("http.agent", Bangsong.UA)   // 2.25.0 모든 통신에 같은 이름표(서버 문지기, 이사장님 지적 뒤 전체 점검)
        Seoljeong.sijak(this)
        HaiGilnun.sijak(this)   // 2.26.0 하이 길눈 부르기(설정에서 켜야 들음)
        Girok.sijak(this)
        Seongneung.sijak(this)   // 2.504.0 (이사장님 승인 2026-12-09) 성능 재기 — 폰 버벅거림 숫자로
        // 2.68.0 선로 맞추기 — 앱 안의 철길 자료(assets/cheolgil.bin)를 기차 안내가 처음 쓸 때 읽음
        val ac = applicationContext
        Cheolgil.ilgeum = { try { ac.assets.open("cheolgil.bin").use { it.readBytes() } } catch (e: Exception) { null } }
        Gyeonggye.ilgeum = { try { ac.assets.open("sigungu.bin").use { it.readBytes() } } catch (e: Exception) { null } }   // 2.514.0 전국 시·군·구 경계
        // 2.502.0 (261206) 역무원·공항·터미널 전화번호(assets/yeok_jeonhwa.json) — 처음 쓸 때 읽음
        YeokJeonhwa.ilgeum = { try { ac.assets.open("yeok_jeonhwa.json").use { it.readBytes().toString(Charsets.UTF_8) } } catch (e: Exception) { null } }
        Sori.sijak(this)
        Tongyeok.sijakCtx(this)   // 2.516.4 과제 21·22 번역·통역 목소리
        SijakBalgi.sijak(this)   // 2.516.14 할일장 50 켤 때 밝기와 시각만 알리고 눈은 감아 둠
        Wichi.sijak(this)
        TalgeotGamji.sijak(this)   // 2.9.0 탈것 저절로 알아채기(걸음 센서·가속도·기압계, 땅속에서도)
        KolJiyeok.sijak(this)   // 2.8.0 콜 번호 지역 알아보기
        NnKol.batgi {}          // 2.8.0 콜 번호표(나스 call.json)를 미리 받아 둠 — 말로 부를 때 바로 쓰게
        ChaBureugi.sijak(this)  // 2.29.0 차 부르기 — 지역 이용 안내·이용 기록·차에 탄 것 알아채기·정기 호출(이사장님 승인)
        SinhogiEngine.sijak(this)   // 2.3.0 음향신호기 자동으로 잡기(설정에서 끔)
        MalHagi.sijak(this)         // 2.4.0 말로 하기 — 나스 알아듣기 사전을 받아 둠
        MalHagi.hwalseong = WeakReference(this)
        WatchLink.sijak(this)       // 2.5.0 갤럭시 워치와 잇기
        Dongyeong.watchBonae = { u, pail -> WatchLink.dongyeongBonae(u, pail) }   // 2.27.0 받은 동영상을 갤럭시 워치에서 틀기(워치 길눈 2.7.0)
        GinGeup.sijak(this)         // 2.6.0 긴급통화서비스
        Jiin.cheongSalpigi()        // 2.506.0 (261218, 이사장님 승인 12-18 11시 37분, 아이폰과 같음) 영상통화 등록 청을 알림
        GinGeup.hwalseong = WeakReference(this)
        // 2.7.0 통합(묶음 b1~b6) — 엔진 세우기. 설정·열쇠를 먼저, 여정 엔진은 점지도 이어 걷기보다 앞에(여정 잇는 자리를 채운 뒤 견줌)
        Yeolsoe.sijak(this)         // 나스 음악 열쇠 한 자리
        SeoljeongDeo.sijak(this)    // b6 설정에 더한 값(현 위치정보 말할 내용, 목소리, 선희 목소리)
        BangsongDuck.sijak(this)    // 2.27.0 다른 앱 음악을 길눈 말 동안만 작게
        JeonhwaGamsi.sijak(this)    // 2.30.0 전화가 오거나 걸면 길눈의 모든 소리를 멈춤(이사장님 지시)
        Bangsong.sijak(this)        // b5 음악·방송 — 멈춤 지킴이, 말로 하기·긴급통화 중 멈춤(재생기는 처음 틀 때 세움)
        SoriGirok.sijak(this)       // 2.91.0 (261109-A79, 이사장님 지시 2026-11-09) 볼륨 단추·소리 나가는 곳·방송 이어짐·앱 앞뒤·지난 종료 까닭 기록(아이폰 2.126.0과 같음)
        DeutgiYeyak.sijak(this)     // 2.80.0 듣기 예약 — 정한 시각에 라디오 틀기·끄기(이사장님 승인 2026-10-27)
        Iljeong.sijak(this)         // 2.81.0 일정 — 아침 브리핑·떠날 시각 알람을 다시 걺(이사장님 승인 2026-10-27)
        NasMoksori.sijak(this)      // b6 길눈 목소리(선희) — 나스 소리 창고를 미리 깨움
        YeojeongEngine.sijak(this)  // b1 즐겨찾기·안내·지하철 엔진을 세우고 지난 여정을 되살림, 점지도 엔진의 여정 잇는 자리를 채움
        val jeomIeum = JeomEngine.appSijak(this)   // b2 흔들면·이어폰 단추·말로 그린 길을 켜고, 되짚어 나가기를 이어 기억하고, 3시간 안에 걷던 점지도를 이어 걸음
        KameraNun.sijak(this)       // b3 카메라 눈 말소리 설정
        Kamera.hwalseong = WeakReference(this)
        KameraIeum.dalgi()          // b3 카메라 문 찾기를 점지도 문까지(JeomMunKamera)·걸어서 도착(AnnaeEngine.dochakHook)·내 문(NaeMun)에 이음
        DulreoSeol.sijak(this)      // b4 둘러보기 설정(차 안에서 고장이 바뀌면 들려 주기 — 처음엔 켜짐)
        GojangEngine.sijak(this)    // b4 차 안 고장 이야기 — 1분마다, 여정이 타고 가는 중일 때만(지하철 제외), 같은 고장 15분에 한 번
        AnmyeonEngine.sijak(this)   // b4 안면인식 — 등록한 분 목록을 폰 안에서 읽어 둠
        NnButakSangseHwamyeon.wiseongAnnae = { a, ireum, lat, lon -> gotEuroGagi(a, Jangso(ireum, "", lat, lon)) }   // b6 길 부탁하기의 그곳까지 안내 — 둘러보기와 같은 길
        GongjiEngine.sijak(this)    // b6 알림 — 15분마다·앱으로 돌아올 때, 닫혀 있어도 뒤 일꾼이 긴급 공지를 살핌
        GongjiEngine.byeonhwa = {
            val h = wiHwamyeon
            if (h is GilChatgiSae || h is SeoljeongCheot) dasiGeurigi()   // 긴급 공지 한 줄·알림 단추 글자 바꿈
        }
        // 2.38.0 (261013-A26, 이사장님 승인 2026-10-13, 아이폰 2.66.0과 같음) 누가 어떤 판을 쓰는지 — 설정의 내 이름(긴급통화 때 보이는 이름)과 호칭을 함께 남김
        Pan.panIlgi(this)   // 2.100.0 판 번호를 설치된 앱에서 읽음
        Girok.namgi("app_sijak", mapOf("pan" to Pan.pan, "bild" to Pan.bild, "android" to Build.VERSION.SDK_INT,
            "ireum" to Seoljeong.naIrum, "hoching" to Seoljeong.hoching))
        JeomPan.jariMalHagi = { AnnaeEngine.jigeumJari() }   // 2.27.0 이어폰 다음 단추·따라 걷는 화면의 지금 내 자리 듣기도 길 찾기 첫 화면과 같은 말(가까운 출구·건물·날씨, 현 위치정보 말할 내용 설정)
        Nalssi.cheotMal()           // 2.27.0 앱을 켠 뒤 날씨 한 번(아이폰 2.13.0·웹 길눈과 같이)

        val bburi = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.WHITE)
        }
        seuk = ScrollView(this)
        nae = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(16), dp(16), dp(24))
        }
        seuk.addView(nae, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        bburi.addView(seuk, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        tabJul = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setBackgroundColor(NAM)
        }
        tabIreum.forEachIndexed { i, ir ->
            val b = Button(this).apply {
                text = ir
                isAllCaps = false
                setTextColor(Color.WHITE)
                setBackgroundColor(NAM)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
                minHeight = dp(60)
                setPadding(dp(2), 0, dp(2), 0)
                setOnClickListener { tabGo(i) }
            }
            tabJul.addView(b, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        }
        bburi.addView(tabJul, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        setContentView(bburi)
        // 2.101.0 (261125, 이사장님 말씀 「화면을 터치하면 그 신호를 반드시 지키도록」, 아이폰 2.136.0과 같음)
        //   화면을 만지시면(톡백 커서가 옮겨 가면) 길눈이 하던 말을 곧바로 멈춤 — 앱이 스스로 커서를 옮긴 1초 안은 빼고, 경고는 끊지 않음
        bburi.accessibilityDelegate = object : View.AccessibilityDelegate() {
            override fun onRequestSendAccessibilityEvent(host: ViewGroup, child: View, event: AccessibilityEvent): Boolean {
                if (event.eventType == AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUSED &&
                    System.currentTimeMillis() - jaChojeomTtae > 1000) {
                    val gil0 = (child.contentDescription ?: (child as? android.widget.TextView)?.text ?: "").length
                    val tokbaek = (getSystemService(ACCESSIBILITY_SERVICE) as? android.view.accessibility.AccessibilityManager)?.isTouchExplorationEnabled == true
                    Sori.teochiMeomchum(if (tokbaek) minOf(7.0, 0.8 + gil0 * 0.075) else 0.0)   // 2.516.18 톡백이 읽을 시간(아이폰과 같은 셈)
                    MalHagi.manjimGeodugi()   // 2.105.0 (아이폰 2.140.0과 같음) 말벗 같은 대답을 기다리는 중이면 기다리던 대답을 버림
                    // 2.103.0 (261125, 이사장님 말씀) 라디오·음악을 정한 크기의 10퍼센트로 줄여 톡백이 또렷이 들리게 — 읽을 글 길이만큼 + 2초 뒤 되돌림
                    val gil = (child.contentDescription ?: (child as? android.widget.TextView)?.text ?: "").length
                    Bangsong.jamkkanJurim(minOf(7.0, 0.8 + gil * 0.075) + 2.0, "manjim")
                }
                return super.onRequestSendAccessibilityEvent(host, child, event)
            }
        }

        Sori.tokbaek = { t -> bburi.announceForAccessibility(t) }

        gil[0].add(GilChatgiSae())          // 2.7.0 b1 — 아이폰 GilChatgiView 와 같은 차례(긴급성 순), 말로 하기는 맨 위 첫 줄
        gil[1].add(DulreoCheot())           // 2.7.0 b3·b4 둘러보기 — 아이폰과 같은 차례(급한 것부터), 곁가지는 가는 김에 펼치기 안
        gil[2].add(BangsongCheot())         // 2.7.0 b5 음악·방송 — 길 위의 음악, 라디오 듣기, TV 보기, 지금 세상 이야기, 동영상 틀기
        gil[3].add(NanumCheotHwamyeon())    // 2.7.0 b6 나눔 마당, 걸음 나눔과 게시판, 길 부탁하기
        gil[4].add(SeoljeongCheot())

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                // 2.6.0 긴급통화 중 폰의 뒤로 동작 — 묻지 않고 통화를 끊고 알려 드림. 통화 화면이면 앞 화면으로도
                if (GinGeup.sangtae != GinGeupSangtae.EOPSEUM) {
                    GinGeup.geumanhagi()
                    if (wiHwamyeon is GinGeupHwamyeon && gil[tab].size > 1) {
                        gil[tab].removeAt(gil[tab].size - 1)
                        boyeojugi()
                    }
                    return
                }
                dwiro()
            }
        })

        boyeojugi()
        if (jeomIeum) cheotHwamyeonEuro(null)   // 2.7.0 b2 이어 걷기 — 2.49.0 걷는 동안의 단추는 길 찾기 첫 화면에
        // 2.20.0 처음 안내는 첫 화면을 바꾸지 않고 길 찾기 첫 화면 안 한 줄로(이사장님 승인)
        Heundeul.ginGeupYeolgi = { cheotHwamyeonEuro(GinGeupHwamyeon()) }   // 2.7.0 b2 흔들면 긴급통화 열기
        heorakCheong()
        // 2.22.0 새 판 알림과 업데이트(이사장님 승인) — 켤 때 살피고, 알림을 두드려 열렸으면 곧바로 업데이트
        Ollim.byeonhwa = {
            val h = wiHwamyeon
            if (h is GilChatgiSae || h is SeoljeongCheot) dasiGeurigi()
        }
        Ollim.sijak(this)
        kr.or.ada.app.Allimjang.sijak(this, "gilnun", "길눈", Ollim.JULI) { Ollim.seoljeongNureum(it) }   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        Ollim.intentBoda(this, intent)
        barogagi(intent)
    }

    /** 2.27.0 앱 아이콘 바로가기(말로 하기·지금 내 자리 듣기) — 화면이 다 선 뒤 1.2초에 */
    private fun barogagi(i: Intent?) {
        val a = i?.action ?: return
        // 2.504.0 (이사장님 승인 2026-12-09 21시 「1」 손쉬운 사용) 빠른 실행 넷 — 말로 하기에 그 말을 넣은 것처럼
        val ppareun = mapOf("kr.or.ada.app.gilnun.SINHOGI" to "신호기 울려 줘", "kr.or.ada.app.gilnun.JIP" to "집으로 가자",
            "kr.or.ada.app.gilnun.NALSSI" to "날씨 어때", "kr.or.ada.app.gilnun.JEOM" to "가까운 점지도 찾아 줘")
        if (a in ppareun) {
            i.action = null
            Girok.namgi("barogagi", mapOf("a" to a.substringAfterLast('.')))
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                MalHagi.cheori(listOf(ppareun[a]!!)) { d, _ -> if (d.isNotEmpty()) Sori.mal(d) }
            }, 1200)
            return
        }
        if (a != "kr.or.ada.app.gilnun.MALHAGI" && a != "kr.or.ada.app.gilnun.JARI" && a != JeonggiHochul.YEOLGI &&
            a != Iljeong.YEOLGI_ACHIM && a != Iljeong.YEOLGI_ANNAE) return
        val iljeongJangso = i.getStringExtra("jangso") ?: ""
        i.action = null   // 화면을 돌려도 다시 하지 않게
        Girok.namgi("barogagi", mapOf("a" to a.substringAfterLast('.')))
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
            when {
                a == JeonggiHochul.YEOLGI -> JeonggiHochul.geolgi()   // 2.29.0 정기 호출 알림을 두드리셨을 때 — 바로 그 콜에
                a == Iljeong.YEOLGI_ACHIM -> Iljeong.beuriping(this)   // 2.81.0 아침 브리핑 알림을 두드리셨을 때 — 다시 읽어 드림
                a == Iljeong.YEOLGI_ANNAE -> { if (iljeongJangso.isNotBlank()) Iljeong.annaeMutgi(iljeongJangso) }   // 2.81.0 떠날 시각 알림 — 길 안내를 여쭘
                a.endsWith("MALHAGI") -> MalHagi.dudeurim()
                else -> AnnaeEngine.jigeumJari()
            }
        }, 1200)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        Ollim.intentBoda(this, intent)   // 2.22.0 새 판 알림을 두드렸을 때
        barogagi(intent)
    }

    override fun onResume() {
        super.onResume()
        // 2.507.0 (이사장님 12-18) 폰 설정에 다녀오시면 하시던 자리로 — 폰이 길눈을 껐다 켰으면 설정 탭부터
        SeoljeongDanyeo.dorawatda(this, { jari ->
            if ((jari.startsWith("위치") || jari.startsWith("마이크")) && wiHwamyeon !is SeoljeongCheot) tabGo(4) else dasiGeurigi()
        }) { v -> chojeomOmgigi(v) }
        Ollim.hwakinIeogi(this)   // 2.25.0 화면이 꺼진 동안 못 연 설치 확인 화면을 이어 엶
        Seongneung.apE = true   // 2.504.0
        GineungPan.sijak(this); GineungPan.salpigi()   // 2.515.0 빌드 8 (이사장님 12-23) 길눈 관리 화면의 설정 받기
        Pyochang.sijak(this); Pyochang.salpigi()   // 2.514.0 (이사장님 12-21) 우수 이용자 허락 살피기
        MalHagi.kakaotIeogi()   // 2.504.0(261213) 화면이 꺼져 있을 때 부르신 카카오 T를 이제 엶
        ApYeolgi.ieogi(this)   // 2.504.0(261213) 화면이 꺼져 있을 때 말씀하신 앱을 이제 엶
        HaiGilnun.apDanggye(true)   // 2.26.0 하이 길눈 — 길눈이 앞에 있을 때만 들음
        Girok.gwanrija = try { KameraGwanli.boim(this) } catch (e: Exception) { false }   // 2.97.0 관리자 폰에서만 자리 기록
        if (Seoljeong.hiGilnun && Seoljeong.hiJamgeum) WichiService.kyeogi(this)   // 2.27.0 화면이 꺼져도 듣기 — 앞에 있을 때 마이크 쓰임을 알림 칸에 다시 올림
        Wichi.wiseongDolligi()
        Ollim.dorawatda(this)   // 2.22.0 앱으로 돌아오면 새 판 살피기(1시간에 한 번까지), 설치 허용을 켜고 오셨으면 업데이트 이어 하기
        ChaBureugi.dorawatda(this)   // 2.29.0 콜에 전화하고 돌아오시면 배차되었습니까 한 번
        Iljeong.ddeonaGyesan(this, false)   // 2.81.0 일정 — 떠날 시각을 지금 자리로(10분 안이고 500미터 안이면 그대로)
        // 2.77.0 (261025-A65, 이사장님 승인 2026-10-25) 위치 허락이 모자라면 처음과 나빠졌을 때 한 번 알리고 설정을 바로 여는 단추
        window.decorView.postDelayed({ if (!isFinishing) HeorakAllim.salpigi(this) }, 2500)
        // 2.87.0 (261029-A75, 이사장님 승인 2026-10-29 「1」) 홈페이지 파일로 깔린 분께 구글 시험 참가(테스터 되기)를 한 번 여쭘
        window.decorView.postDelayed({ if (!isFinishing) TesteoDoegi.salpigi(this, "길눈") }, 9000)
    }

    override fun onPause() {
        super.onPause()
        Seongneung.apE = false   // 2.504.0
        HaiGilnun.apDanggye(false)
        ChaBureugi.naganda()
        Girok.jeojang()
    }

    // 2.3.0 화면이 꺼지면 음향신호기는 공용 번호·정해진 이름으로만 살핌(안드로이드가 거르개 없는 훑기를 막음)
    override fun onStart() {
        super.onStart()
        SinhogiEngine.dwiKyeogi(false)
    }

    override fun onStop() {
        super.onStop()
        SinhogiEngine.dwiKyeogi(true)
        MalHagi.meomchum()   // 2.4.0 화면이 가려지면 마이크를 닫음
    }

    override fun onDestroy() {
        if (MalHagi.hwalseong?.get() === this) {
            MalHagi.hwalseong = null
            MalHagi.byeonhwa = null
        }
        // 2.6.0 길눈 화면이 닫히면 통화를 끊고 카메라·마이크를 치움
        if (GinGeup.hwalseong?.get() === this) {
            GinGeup.byeonhwa = null
            GinGeup.dateum()
            GinGeup.hwalseong = null
        }
        // 2.7.0 b3 길눈 화면이 닫히면 카메라 눈을 모두 끔
        if (Kamera.hwalseong?.get() === this) {
            Kamera.modukkeugi(false)
            Kamera.hwalseong = null
        }
        Bangsong.byeonhwa = null          // 2.7.0 b5 — 닫힌 화면을 잡고 있지 않게(소리는 알림 칸의 길눈 방송이 이어 감)
        Bangsong.gisaHwamyeonBoim = null
        super.onDestroy()
    }

    // MARK: 이어폰 단추(2.4.0) — 길게 누르면 말로 하기, 짧게 누르면 음악 앱에 그대로

    private fun iyeopon(keyCode: Int) = keyCode == KeyEvent.KEYCODE_HEADSETHOOK || keyCode == KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE

    override fun onKeyDown(keyCode: Int, event: KeyEvent): Boolean {
        if (JeomRimo.keyBatgi(this, keyCode, event)) return true   // 2.7.0 b2 리모컨 — 익힌 단추는 점지도 걷는 화면에서, 익히기·눌러 보기는 리모컨 배우기 화면에서
        if (iyeopon(keyCode)) return true   // 뗄 때 길이를 보고 정함
        return super.onKeyDown(keyCode, event)
    }

    override fun onKeyUp(keyCode: Int, event: KeyEvent): Boolean {
        if (!iyeopon(keyCode)) return super.onKeyUp(keyCode, event)
        if (event.isCanceled) return true
        if (event.eventTime - event.downTime >= 600) {
            Girok.namgi("malhagi_iyeopon")
            MalHagi.dudeurim()
        } else {
            // 짧게 누름 — 받은 단추를 소리 관리자에게 돌려주어 음악 앱이 평소대로 멈추고 다시 틀게
            try {
                val am = getSystemService(AUDIO_SERVICE) as AudioManager
                am.dispatchMediaKeyEvent(KeyEvent(event.downTime, event.downTime, KeyEvent.ACTION_DOWN, keyCode, 0))
                am.dispatchMediaKeyEvent(KeyEvent(event.downTime, event.eventTime, KeyEvent.ACTION_UP, keyCode, 0))
            } catch (e: Exception) {
                Girok.namgi("iyeopon_oryu", mapOf("e" to (e.message ?: "")))
            }
        }
        return true
    }

    // MARK: 허락

    /** 2.27.0 기초 시험 화면의 위치 허락 단추 */
    fun wichiHeorakCheong() = heorakCheong()

    private fun heorakCheong() {
        val p = ArrayList<String>()
        p.add(Manifest.permission.ACCESS_FINE_LOCATION)
        p.add(Manifest.permission.ACCESS_COARSE_LOCATION)
        if (Build.VERSION.SDK_INT >= 29) p.add(Manifest.permission.ACTIVITY_RECOGNITION)
        if (Build.VERSION.SDK_INT >= 33) p.add(Manifest.permission.POST_NOTIFICATIONS)
        if (Seoljeong.sinhogiJadong) for (b in SinhogiEngine.pilyoHeorak()) if (b !in p) p.add(b)   // 2.3.0 음향신호기(근처 기기)
        val an = p.filter { ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED }
        if (an.isEmpty()) { WichiService.kyeogi(this); return }
        getSharedPreferences("gilnun", MODE_PRIVATE).edit().putBoolean("gn.wichiHeorakCheongHam", true).apply()   // 2.77.0 한 번 여쭘 — 그 뒤 없으면 「거절됨」
        ActivityCompat.requestPermissions(this, an.toTypedArray(), 7)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val gyeolgwa = permissions.indices.associate { permissions[it] to (grantResults.getOrNull(it) == PackageManager.PERMISSION_GRANTED) }
        Girok.namgi("heorak", gyeolgwa.mapKeys { it.key.substringAfterLast('.') })
        SinhogiEngine.saerogochim()
        if (requestCode == GongjiEngine.HEORAK_BEON) {   // 2.7.0 b6 폰 알림 허락(알림 화면의 단추)
            GongjiEngine.heorakGyeolgwa(this)
            return
        }
        if (requestCode == Iljeong.HEORAK_BEON) {   // 2.81.0 일정 — 달력 읽기·쓰기 허락
            Iljeong.heorakGyeolgwa(this)
            return
        }
        if (requestCode == JeonggiHochul.HEORAK_BEON) {   // 2.29.0 정기 호출 — 전화 걸기·알림 허락
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.CALL_PHONE) == PackageManager.PERMISSION_GRANTED &&
                permissions.contains(Manifest.permission.CALL_PHONE)) Sori.mal("전화 걸기를 허락하셨습니다. 이제 콜을 부를 때 네 하시면 바로 걸립니다.")
            dasiGeurigi()
            return
        }
        if (requestCode == 11) {
            // 2.7.0 b3 카메라 눈에 여쭌 카메라 허락(허락하시면 하시던 카메라 눈을 이어 켬)
            Kamera.heorakDap(this)
            return
        }
        if (requestCode == 10) {
            // 2.6.0 긴급통화에 여쭌 카메라·마이크 허락 — 허락하지 않으셔도 통화는 이어 감(카메라가 없으면 목소리만)
            val f = tonghwaDwi
            tonghwaDwi = null
            f?.invoke()
            return
        }
        if (requestCode == 9) {
            // 2.4.0 말로 하기에 여쭌 마이크 허락
            val f = maikDwi
            maikDwi = null
            f?.invoke(ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED)
            return
        }
        if (requestCode == 8) {
            // 2.3.0 음향신호기를 손으로 울리려다 여쭌 허락
            val f = heorakDwi
            heorakDwi = null
            Wichi.wiseongDolligi()
            WichiService.kyeogi(this)
            if (SinhogiEngine.heorakItda) { if (f != null) sinhogiHagi(f) } else Sori.mal(SinhogiEngine.heorakMal)   // 블루투스가 꺼져 있으면 켜기 창까지
            return
        }
        Wichi.wiseongDolligi()
        WichiService.kyeogi(this)
        if (!Wichi.heorakItda) Sori.mal("길눈이 길을 안내하려면 위치 허락이 필요합니다. 폰 설정의 앱, 길눈, 권한에서 위치를 허용해 주십시오.")
    }

    // MARK: 말로 하기(2.4.0)

    /** 마이크 허락 — 있으면 곧바로 f(참), 없으면 여쭙고 답에 따라 f */
    fun maikHeorak(f: (Boolean) -> Unit) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) { f(true); return }
        maikDwi = f
        Sori.mal("말로 하기에는 마이크 허락이 필요합니다. 허용을 눌러 주십시오.")
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), 9)
    }

    /** 2.6.0 긴급통화 카메라·마이크 허락 — 있으면 곧바로 f, 없으면 여쭙고 답이 오면 f(여쭙는 중이면 이어 붙임) */
    fun tonghwaHeorak(f: () -> Unit) {
        val an = listOf(Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO)
            .filter { ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED }
        if (an.isEmpty()) { f(); return }
        val ap = tonghwaDwi
        if (ap != null) { tonghwaDwi = { ap(); f() }; return }
        tonghwaDwi = f
        Sori.mal("화상통화에는 카메라와 마이크 허락이 필요합니다. 허용을 눌러 주십시오.")
        ActivityCompat.requestPermissions(this, an.toTypedArray(), 10)
    }

    /** 2.7.0 b6 i 탭의 첫 화면으로 돌린 뒤 h 를 엶(말로 하기가 다른 탭의 화면을 열 때) */
    fun tabCheotEuro(i: Int, h: Hwamyeon?) {
        tab = i
        while (gil[i].size > 1) gil[i].removeAt(gil[i].size - 1)
        if (h != null) gil[i].add(h)
        boyeojugi()
    }

    /** 길 찾기 탭 첫 화면으로 돌린 뒤 h 를 엶(h 가 없으면 첫 화면만) — 말로 하기가 화면을 열 때(아이폰 GilGil.cheotHwamyeon) */
    fun cheotHwamyeonEuro(h: Hwamyeon?) {
        tab = 0
        while (gil[0].size > 1) gil[0].removeAt(gil[0].size - 1)
        if (h != null) gil[0].add(h)
        boyeojugi()
    }

    // MARK: 음향신호기(2.3.0)

    /** 음향신호기를 손으로 쓰기 전에 — 허락이 없으면 여쭙고, 블루투스가 꺼져 있으면 켜기 창을 엶. 다 되면 il */
    fun sinhogiHagi(il: () -> Unit) {
        if (!SinhogiEngine.giginItda) { Sori.mal("이 폰은 블루투스를 쓸 수 없습니다."); return }
        if (!SinhogiEngine.heorakItda) {
            val an = SinhogiEngine.pilyoHeorak().filter { ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED }
            if (an.isNotEmpty()) {
                heorakDwi = il
                Sori.mal("음향신호기를 찾으려면 " + (if (Build.VERSION.SDK_INT >= 31) "근처 기기" else "위치") + " 허락이 필요합니다. 허용을 눌러 주십시오.")
                ActivityCompat.requestPermissions(this, an.toTypedArray(), 8)
                return
            }
        }
        if (!SinhogiEngine.kyeojim) {
            Sori.mal("폰의 블루투스가 꺼져 있습니다. 블루투스 켜기 창을 엽니다. 허용을 누르시면 이어서 보내 드립니다.")
            SinhogiEngine.kyeojimyeonHagi(il)
            bluetoothKyeogi()
            return
        }
        il()
    }

    /** 블루투스 켜기 창 — 안 되면 블루투스 설정 화면 */
    @android.annotation.SuppressLint("MissingPermission")
    private fun bluetoothKyeogi() {
        try {
            startActivity(Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE))
        } catch (e: Exception) {
            try { startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS)) } catch (e2: Exception) {
                Sori.mal("블루투스 설정을 열지 못했습니다. 화면 위에서 아래로 쓸어내려 빠른 설정에서 블루투스를 켜 주십시오.")
            }
        }
    }

    // MARK: 화면 옮기기

    fun tabGo(i: Int) {
        if (i != 1) NunGwanri.gamgi("tab")   // 2.516.14 할일장 50 둘러보기를 떠나시면 감음(걷는 중이면 그대로)
        if (i == tab && gil[i].size > 1) {
            // 같은 탭을 다시 누르면 그 탭의 첫 화면으로
            while (gil[i].size > 1) gil[i].removeAt(gil[i].size - 1)
        }
        tab = i
        boyeojugi()
    }

    fun yeolgi(h: Hwamyeon) {
        gil[tab].add(h)
        boyeojugi()
    }

    fun dwiro() {
        if (gil[tab].size > 1) {
            gil[tab].removeAt(gil[tab].size - 1)
            boyeojugi()
        } else {
            Sori.mal("여기가 첫 화면입니다.")
        }
    }

    /** 지금 화면을 다시 그림(새로고침·상태가 바뀌었을 때) */
    fun dasiGeurigi() { boyeojugi(false) }

    /** 지금 보이는 화면(2.2.0 — 늦게 온 결과로 다시 그릴 때, 그 화면이 아직 보이는지 가림) */
    val wiHwamyeon: Hwamyeon get() = gil[tab].last()

    /** 2.6.0 화면을 그린 뒤 커서가 갈 첫 줄을 이 줄로(뒤로 단추 대신 — 통화 끊기 단추 등) */
    fun chojeomJul(v: View) { cheotJul = v }

    /** 2.101.0 앱이 스스로 커서를 옮긴 때 — 화면 만짐으로 치지 않으려고 */
    private var jaChojeomTtae = 0L
    private var omgimSu = 0   // 2.516.19 화면이 스스로 커서를 옮긴 수

    /** 2.516.19 톡백 커서가 있는 줄의 차례(없으면 -1) */
    private fun keoseoJul(): Int {
        fun itna(v: View): Boolean = v.isAccessibilityFocused || (v is ViewGroup && (0 until v.childCount).any { itna(v.getChildAt(it)) })
        return (0 until nae.childCount).firstOrNull { itna(nae.getChildAt(it)) } ?: -1
    }

    /** 이 줄로 커서를 옮김(2.2.0 — 결과 목록이 나오면 첫 결과 줄로) */
    fun chojeomOmgigi(v: View) {
        omgimSu += 1
        v.post {
            if (!v.isAttachedToWindow) return@post
            jaChojeomTtae = System.currentTimeMillis()
            v.requestFocus()
            v.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
            v.sendAccessibilityEvent(AccessibilityEvent.TYPE_VIEW_FOCUSED)
        }
    }

    private fun boyeojugi(chojeom: Boolean = true) {
        MalHagi.pyeonjipKkeut()   // 2.31.0 화면을 새로 채우면 편집창도 새로 생기므로 편집 중 상태를 풂(하이 길눈이 다시 들음)
        // 2.516.19 「더 보기」를 펼치면 맨 위로 가던 일 — 같은 화면을 다시 그릴 때는 보던 자리와 톡백 커서를 그대로 둠
        val apKeoseo = if (chojeom) -1 else keoseoJul()
        val apY = if (chojeom) 0 else seuk.scrollY
        val apOmgim = omgimSu
        nae.removeAllViews()
        cheotJul = null
        val st = gil[tab]
        val h = st.last()
        title = h.jemok
        if (st.size > 1) {
            val ap = st[st.size - 2].jemok
            danchu("뒤로 — $ap") { dwiro() }
        }
        // 2.44.0 (이사장님 승인 2026-10-14) 아이폰과 같게 — 길 찾기·둘러보기·음악·방송·나눔 탭 첫 화면에는 제목 줄을 두지 않음(설정은 아이폰처럼 둠)
        if (!(st.size == 1 && tab in 0..3)) jemok(h.jemok)
        cheotJul = null   // 2.46.0 (이사장님 승인 2026-10-15) 아이폰과 같게 — 속 화면이 열리면 커서를 뒤로 단추가 아니라 내용 첫 줄로
        h.chaeugi(this)
        for (i in 0 until tabJul.childCount) {
            val b = tabJul.getChildAt(i) as Button
            val seon = i == tab
            b.setBackgroundColor(if (seon) Color.rgb(8, 30, 70) else NAM)
            b.setTextColor(if (seon) NOKSAEK else Color.WHITE)
            b.contentDescription = tabIreum[i] + if (seon) ", 선택됨" else ""
        }
        if (chojeom) seuk.scrollTo(0, 0)
        else seuk.post {
            if (omgimSu != apOmgim) return@post
            seuk.scrollTo(0, apY)
            val v = if (apKeoseo in 0 until nae.childCount) nae.getChildAt(apKeoseo) else null
            if (v != null) {
                jaChojeomTtae = System.currentTimeMillis()
                v.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
            }
        }
        h.boilttae(this)
        if (chojeom) {
            val c = cheotJul
            c?.post {
                jaChojeomTtae = System.currentTimeMillis()
                c.requestFocus()
                c.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
                c.sendAccessibilityEvent(AccessibilityEvent.TYPE_VIEW_FOCUSED)
            }
        }
    }

    // MARK: 줄 만들기

    fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    /** 2.504.0 (261210-A109) 예매 도우미처럼 누리집 화면 같은 보기를 줄로 붙일 때 */
    fun buchigi(v: View) = deohagi(v)

    private fun deohagi(v: View, wi: Int = 0) {
        val lp = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        lp.topMargin = dp(if (wi == 0) 10 else wi)
        nae.addView(v, lp)
        if (cheotJul == null) cheotJul = v
    }

    fun jemok(t: String) {
        val v = TextView(this).apply {
            text = t
            setTextColor(Color.BLACK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 26f)
            setTypeface(typeface, Typeface.BOLD)
            if (Build.VERSION.SDK_INT >= 28) isAccessibilityHeading = true
            isFocusable = true
        }
        deohagi(v, 4)
    }

    fun geul(t: String, keuge: Boolean = false): TextView {
        val v = TextView(this).apply {
            text = t
            setTextColor(Color.BLACK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, if (keuge) 21f else 18f)
            setLineSpacing(0f, 1.15f)
            isFocusable = true
        }
        deohagi(v)
        return v
    }

    fun danchu(t: String, f: () -> Unit): Button {
        val b = Button(this).apply {
            text = t
            isAllCaps = false
            gravity = Gravity.START or Gravity.CENTER_VERTICAL
            setTextColor(Color.WHITE)
            setBackgroundColor(NAM)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            minHeight = dp(64)
            setPadding(dp(18), dp(8), dp(18), dp(8))
            setOnClickListener { f() }
        }
        deohagi(b)
        return b
    }

    fun ipryeok(t: String, sutja: Boolean): EditText {
        val e = EditText(this).apply {
            hint = t   // 2.26.0 설명(contentDescription)은 달지 않음 — 톡백이 적어 둔 글 대신 설명을 읽던 일
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            inputType = if (sutja) InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL else InputType.TYPE_CLASS_TEXT
            minHeight = dp(60)
        }
        deohagi(e)
        return e
    }

    /** 펼치기 — 누르면 안의 줄들이 보이고 다시 누르면 접힘 */
    fun pyeolchigi(t: String, pyeolchim: Boolean, toggle: () -> Unit) {
        danchu(if (pyeolchim) "$t 접기" else "$t 펼치기") { toggle(); dasiGeurigi() }
    }
}

// MARK: 길 찾기 탭

/** 2.4.0~2.6.0 의 길 찾기 첫 화면 — 2.7.0부터 첫 화면은 GilChatgiSae(GilChatgiHwamyeon.kt). companion 의 jariMal·jariMunjang 은 워치가 씀 */
class GilChatgiCheot : Hwamyeon("길 찾기") {
    private var sinhogiPyeol = false   // 2.3.0 음향신호기 펼치기 — 자동으로 잡기는 접혀 있어도 늘 돎
    override fun chaeugi(t: GilnunActivity) {
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 옛 첫 화면의 말로 하기 단추를 걷어 냄 —
        //   이 화면은 2.7.0부터 열리지 않고(첫 화면은 GilChatgiSae), 말로 하기 단추는 GilChatgiHwamyeon.kt 한 곳에만 둠
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 옛 첫 화면의 긴급통화 단추(옛 글자 「긴급통화서비스 — 화상통화 요청」)를 걷어 냄 —
        //   이 화면은 2.7.0부터 열리지 않고, 긴급통화서비스 단추는 GilChatgiHwamyeon.kt 한 곳에만 둠
        // 2.2.0 따라 걷는 중이면 걷는 화면으로 가는 단추를 맨 위에
        if (JeomEngine.gil != null || JeomEngine.bulleoneun) {
            t.danchu(if (JeomEngine.dochakHam) "목적지에 닿았습니다 — 길 찾기 첫 화면으로" else "점지도 따라 걷는 중 — 길 찾기 첫 화면으로") { t.cheotHwamyeonEuro(null) }
        }
        t.danchu("지금 내 자리 다시 듣기") { jariMal() }
        t.danchu("점지도 따라 걷기") { t.yeolgi(JeomMokrokHwamyeon()) }
        t.pyeolchigi("음향신호기", sinhogiPyeol) { sinhogiPyeol = !sinhogiPyeol }
        if (sinhogiPyeol) {
            t.danchu("주변 신호기 살피기 — 있는지, 블루투스로 울릴 수 있는지") { t.sinhogiHagi { SinhogiEngine.juByeonSalpigi() } }   // 2.13.0
            t.danchu("음향신호기 위치 안내 울리기") { t.sinhogiHagi { SinhogiEngine.ulligi(1) } }
            t.danchu("음향신호기 신호 안내 울리기") { t.sinhogiHagi { SinhogiEngine.ulligi(2) } }
            val chatgiDanchu = t.danchu(SinhogiEngine.chatgiGeul) {
                if (SinhogiEngine.chatneunJung) {
                    SinhogiEngine.chatgiKkeugi("음향신호기 찾기를 멈췄습니다.")
                    t.dasiGeurigi()
                } else {
                    t.sinhogiHagi {
                        SinhogiEngine.chatgiKyeogi()
                        Sori.mal("음향신호기 찾기를 켭니다. 가까워질수록 소리가 빨라집니다. 다시 누르시면 멈춥니다.")
                        if (t.wiHwamyeon === this) t.dasiGeurigi()
                    }
                }
            }
            // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 찾기가 저절로 끝나면 글자만 그 자리에서 되돌림(길 찾기 첫 화면과 같은 방식, 자리마다 따로 받음)
            SinhogiEngine.byeonhwaDalgi("gilChatgiCheot") {
                if (t.wiHwamyeon === this) {
                    val n = SinhogiEngine.chatgiGeul
                    if (chatgiDanchu.text.toString() != n) chatgiDanchu.text = n
                }
            }
        }
        t.geul("목적지 찾기, 걸어갈까요, 차로갈까요, 지하철이 아이폰 길눈에서 묶음별로 옮겨 옵니다.")
    }


    companion object {
        fun jariMal() {
            jariMunjang({ Sori.mal("자리를 찾는 중입니다.", MalGeup.JEONGBO) }) { m -> Sori.mal(m) }
        }

        /** 2.5.0 지금 내 자리 한 줄을 만듦 — 폰이 말할 때와 갤럭시 워치가 물을 때 같은 말(찾기 시작할 때 할 일은 sijakMal) */
        fun jariMunjang(sijakMal: (() -> Unit)? = null, kkeut: (String) -> Unit) {
            val j = Wichi.jigeum
            if (!Wichi.heorakItda) { kkeut("위치 허락이 없어 자리를 알 수 없습니다. 폰 설정의 앱, 길눈, 권한에서 위치를 허용해 주십시오."); return }
            if (j == null) { kkeut("아직 위치를 받지 못했습니다. 하늘이 트인 곳에서 잠시 기다려 주십시오."); return }
            sijakMal?.invoke()
            Tongsin.json("jeom.php", mapOf("a" to "jimyeong", "lat" to String.format(java.util.Locale.US, "%.6f", j.lat), "lon" to String.format(java.util.Locale.US, "%.6f", j.lon))) { o ->
                val juso = o?.optString("juso", "") ?: ""
                var m = if (juso.isNotEmpty()) "지금 $juso 근처입니다." else "주소를 받지 못했습니다."
                m += if (j.georeumChu) " 위성이 흐려 걸음으로 이어 셉니다." else if (j.ochae <= 15) " 위성이 잘 잡혀 있습니다." else " 위성 오차가 ${j.ochae.toInt()}미터입니다."
                if (Wichi.georeumHeorak) m += " 오늘 ${Wichi.oneulGeoreum}걸음 걸으셨습니다."
                Girok.namgi("jari_mal", mapOf("juso" to juso.isNotEmpty(), "ochae" to j.ochae.toInt()))
                kkeut(m)
            }
        }
    }
}

/** 아직 옮겨 오는 중인 탭 — 한 줄 안내 */
class JunbiTab(jemok: String, private val mal: String) : Hwamyeon(jemok) {
    override fun chaeugi(t: GilnunActivity) { t.geul(mal, true) }
}

// MARK: 설정 탭

class SeoljeongCheot : Hwamyeon("설정") {
    private var deo = false
    private var pon = false   // 2.7.0 b6 폰 펼치기
    override fun chaeugi(t: GilnunActivity) {
        // 2.7.0 b6 알림 — 맨 위(아이폰과 같음)
        t.danchu("알림" + (if (GongjiEngine.gingeupSae != null) " — 읽지 않은 긴급 공지가 있습니다" else "")) { t.yeolgi(GongjiHwamyeon()) }
        // 2.77.0 (261025-A65, 이사장님 승인 2026-10-25, 아이폰 2.110.0과 같음) 위치·마이크 허락 — 지금 상태를 이름에 담고, 누르면 폰 설정의 길눈 화면이 바로 열림
        t.danchu("위치 허락 — ${HeorakAllim.wichiMal(t)}. 누르면 폰 설정의 길눈 화면을 엽니다. 권한, 위치에서 허용해 주십시오") { HeorakAllim.wichiSeoljeongYeolgi(t) }
        t.danchu("마이크 허락 — ${HeorakAllim.maikMal(t)}. 누르면 폰 설정의 길눈 화면을 엽니다") { HeorakAllim.maikSeoljeongYeolgi(t) }
        // 2.81.0 (261027-A69, 이사장님 승인 2026-10-27 「위치를 음악방송이 아니라 설정탭에」, 아이폰 2.116.0과 같음) 일정 — 폰 달력을 말로 듣고 넣고 고치기
        t.danchu("일정 — 일정 듣기와 넣기, 아침 브리핑, 떠날 시각 알림") { t.yeolgi(IljeongHwamyeon()) }
        // 2.42.0 (261014-A30, 이사장님 승인 2026-10-14 「1」) 설정 순서를 한 잣대로 — 자주 손대는 것부터, 시험용은 맨 뒤 더 보기 안에. 아이폰과 같은 순서·같은 이름
        //   말소리·말 빠르기는 말하기 설정 맨 위로, 보폭 재기는 점지도와 걸음 맨 위로, 내 이름 칸은 가족·지인 명단 안으로, 판 기록은 겉으로(길눈 정보)
        t.danchu("말하기 설정 — 켜기와 끄기, 빠르기, 목소리, 얼마나 자세히, 무엇을 말할지") { t.yeolgi(MalSeolHwamyeon()) }
        t.danchu("말로 하기 설정 — 하이 길눈, 호칭") { t.yeolgi(MalHagiSeolHwamyeon()) }
        t.danchu("부름말 녹음 — 하이 길눈을 더 빨리 알아듣게") { t.yeolgi(BureumNokeumHwamyeon()) }   // 2.515.0 (261223-A142, 아이폰과 같은 자리)
        t.danchu("나만의 길 — 혼자 걸어서 그려 두는 길, 본인만 봄") { t.yeolgi(NaeGilHwamyeon()) }   // 2.505.0 (이사장님 12-18) 기본 단추는 설정 탭에
        t.danchu("점지도와 걸음 — 보폭 재기, 걸음 오차 재기, 내 문, 점지도 안내 설정") { t.yeolgi(JeomSeoljeongHwamyeon()) }
        t.danchu("기기 설정 — 음향신호기, 이어폰 단추, 워치, 리모컨") { t.yeolgi(GigiSeoljeongHwamyeon()) }
        t.danchu("가족·지인 명단 — 전화번호로 등록, 받는 분 화면에 뜰 내 이름") { t.yeolgi(JiinMyeongdanHwamyeon()) }
        t.danchu("내 서류 보관함 — 복지카드와 신분증 담아 두기, 복지콜 등록") { t.yeolgi(SeoryuhamHwamyeon()) }
        if (Pyochang.yeolrim) t.danchu("이용자 등록 — 이름과 휴대전화 번호, 우수 이용자") { t.yeolgi(PyochangHwamyeon()) }   // 2.514.0 (이사장님 12-21) 협회가 적용을 켠 뒤에만 보임
        t.pyeolchigi("폰 — 흔들면 자리 번호, 현 위치정보 말할 내용", pon) { pon = !pon }   // 아이폰 "폰 펼치기 — 흔들면 자리 번호, 현 위치정보 말할 내용"
        if (pon) {
            t.danchu("흔들면 자리 번호 — 보아드림 서비스 열기 또는 국가지점번호") { t.yeolgi(HeundeulHwamyeon()) }
            t.danchu("현 위치정보 말할 내용") { t.yeolgi(JariMalSeoljeongHwamyeon()) }
        }
        t.danchu("도움말") { t.yeolgi(DoumalHwamyeon()) }
        t.danchu("여기서 점검 — 지금 이 자리에서 무엇이 막혔는지 알아보기") { t.yeolgi(YeogiJeomgeomHwamyeon()) }
        t.danchu("새로고침 — 받아 둔 자료를 다시 받습니다. 내 설정과 여정은 그대로입니다") {
            SinhogiEngine.saerogochim()
            Wichi.wiseongDolligi()
            WichiService.kyeogi(t)
            Girok.bonaegi()
            GongjiEngine.batgi(t)          // 2.7.0 b6 공지를 다시 받음
            Kamera.modukkeugi(false)       // 2.7.0 b3 켜 둔 카메라 눈을 끔
            MalSajeon.bureogi()            // 2.7.0 나스 알아듣기 사전도 새로
            t.dasiGeurigi()
            Sori.mal("새로고침했습니다. 안드로이드 길눈 ${Pan.pan}판입니다.")
        }
        t.danchu(Ollim.seoljeongMal(t)) { Ollim.seoljeongNureum(t) }   // 2.22.0 업데이트 — 새로고침 바로 아래 한 곳
        t.danchu("알림장 다시 보기 — 이번 판 인사와 바뀐 것 듣기") { kr.or.ada.app.Allimjang.dasiBogi(t) }   // 261216-AJ1 알림장 다시 보기(새방클)
        t.danchu("길눈 정보 — 판과 빌드, 고친 기록") { t.yeolgi(PanHwamyeon()) }
        t.pyeolchigi("더 보기 — 기초 시험, 아침 기록, 관리자 시험", deo) { deo = !deo }
        if (deo) {
            t.danchu("기초 시험 — 위치, 방향, 걸음, 말소리가 도는지 듣기") { t.yeolgi(GichoSiheom()) }
            t.danchu("아침 기록 — 관리자만, 지난 24시간 길눈과 자봉 쓰임, 오류") { t.yeolgi(AchimGirokHwamyeon()) }   // 2.30.0 관리자(이사장님 승인)
            t.danchu("관리자 시험 — 카메라 눈(문 찾기, 발 앞 계단·턱 알림)") { t.yeolgi(KameraGwanliHwamyeon()) }   // 2.7.0 b3 — 열쇠가 없으면 열쇠 넣기
            t.danchu("관리자 시험 — 말벗 견주기, 서버 대답 빠르기") { t.yeolgi(MalbeotGyeonjugiHwamyeon()) }   // 2.19.0
        }
    }
}

/** 2.27.0 기기 설정 — 음향신호기, 이어폰 단추, 워치, 리모컨을 한곳에(아이폰 GigiSeoljeongView 와 같은 차례, 같은 말) */
class GigiSeoljeongHwamyeon : Hwamyeon("기기 설정") {
    override fun chaeugi(t: GilnunActivity) {
        t.danchu("음향신호기 자동 울리기 — " + (if (Seoljeong.sinhogiJadong) "켜져 있음 (누르면 끕니다)" else "꺼져 있음 (누르면 켭니다)")) {
            val on = !Seoljeong.sinhogiJadong
            Seoljeong.sinhogiJadong = on
            SinhogiEngine.jadongKyeogi(on)
            Sori.mal(if (on) "음향신호기 자동으로 잡기를 켰습니다. 신호기가 가까이 잡히면 길눈이 스스로 울립니다."
                else "음향신호기 자동으로 잡기를 껐습니다. 길 찾기 탭의 그 밖에 펼치기에서 손으로 울리실 수 있습니다.")
            t.dasiGeurigi()
            if (on) t.sinhogiHagi { }   // 허락이 없거나 블루투스가 꺼져 있으면 그 자리에서
        }
        t.danchu("안내 중 이어폰 단추 받기 — " + (if (JeomSeol.ieoponDanchu) "켜져 있음 (누르면 끕니다)" else "꺼져 있음 (누르면 켭니다)")) {
            JeomSeol.ieoponDanchu = !JeomSeol.ieoponDanchu
            RemoteDanchu.matchugi()   // 2.42.0 점지도 안내 설정에 있던 것과 같게
            Sori.mal(if (JeomSeol.ieoponDanchu) "안내 중에는 이어폰 단추를 길눈이 받습니다. 재생은 다시 듣기, 다음은 다음 갈림길, 이전은 앞 안내입니다."
                else "이어폰 단추를 음악 앱이 받습니다.")
            t.dasiGeurigi()
        }
        t.danchu("주변 신호기 살피기 — 있는지, 블루투스로 울릴 수 있는지") { t.sinhogiHagi { SinhogiEngine.juByeonSalpigi() } }
        val chatgiDanchu = t.danchu(SinhogiEngine.chatgiGeul) {
            if (SinhogiEngine.chatneunJung) {
                SinhogiEngine.chatgiKkeugi("음향신호기 찾기를 멈췄습니다.")
                t.dasiGeurigi()
            } else {
                t.sinhogiHagi {
                    SinhogiEngine.chatgiKyeogi()
                    Sori.mal("음향신호기 찾기를 켭니다. 가까워질수록 소리가 빨라집니다. 다시 누르시면 멈춥니다.")
                    if (t.wiHwamyeon === this) t.dasiGeurigi()
                }
            }
        }
        // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 찾기가 저절로 끝나면 글자만 그 자리에서 되돌림(길 찾기 첫 화면과 같은 방식, 자리마다 따로 받음)
        SinhogiEngine.byeonhwaDalgi("gigiSeoljeong") {
            if (t.wiHwamyeon === this) {
                val n = SinhogiEngine.chatgiGeul
                if (chatgiDanchu.text.toString() != n) chatgiDanchu.text = n
            }
        }
        t.geul("음향신호기 자동 울리기를 켜 두시면 블루투스 음향신호기가 가까이 잡힐 때 위치 안내를, 그 앞에 머무르시면 신호 안내를 스스로 울립니다. 이어폰 단추는 안내 중에만 길눈이 받습니다. 재생은 다시 듣기(신호기 앞이면 신호 안내), 다음은 다음 갈림길, 이전은 앞 안내입니다.")
        t.danchu("리모컨 배우기 — 블루투스 리모컨 단추를 익혀 두기") { t.yeolgi(RimoHwamyeon()) }
        val wb = Seoljeong.watchBeonho.toList().joinToString(" ")
        t.geul("갤럭시 워치는 폰과 저절로 연결됩니다. 워치 번호 $wb")
    }
}

/** 2.18.0 처음 안내 — 흰지팡이와 보폭 재기(이사장님 승인 2026-10-06, 아이폰 2.50.0과 같음). 보폭을 재 두신 분께는 띄우지 않음 */
class CheotAnnaeHwamyeon : Hwamyeon("길눈에 오신 것을 환영합니다") {
    private var malHam = false
    override fun chaeugi(t: GilnunActivity) {
        if (Seoljeong.bopokJaem) {
            // 보폭 재기에서 돌아오심 — 다 됐다고 알리고 길 찾기 첫 화면으로
            Seoljeong.cheotAnnae = true
            Girok.namgi("cheot_bopok")
            Sori.mal("보폭을 쟀습니다. 이제 걸음 수로 안내합니다. 길을 나서실 때는 꼭 흰지팡이를 짚어 주십시오.")
            t.cheotHwamyeonEuro(null)
            return
        }
        if (!malHam) {
            malHam = true
            Sori.mal("길눈에 오신 것을 환영합니다. 단독보행을 하실 때는 반드시 흰지팡이를 짚어 주십시오. 처음 한 번 보폭을 재 주십시오.")
        }
        t.geul("길눈은 혼자 걷기를 돕는 도구입니다. 단독보행을 하실 때는 반드시 흰지팡이를 짚어 주십시오. 길눈의 안내보다 흰지팡이와 주변 소리를 먼저 믿으십시오.")
        t.geul("길눈은 걸음 수로 길을 안내합니다. 걸음 수가 정확하려면 처음 한 번 내 보폭을 재야 합니다. 거리를 미리 아는 곳에서 10미터쯤 평소대로 걸으시면 됩니다.")
        t.danchu("보폭 재기 — 처음 한 번, 10미터쯤 걸어 재기") { t.yeolgi(BopokHwamyeon()) }
        t.danchu("나중에 재기 — 그때까지는 미터로 안내") {
            Seoljeong.cheotAnnae = true
            Girok.namgi("cheot_najunge")
            Sori.mal("알겠습니다. 보폭을 재시기 전까지는 걸음 수 대신 미터로 안내합니다. 보폭은 설정에서 언제든 재실 수 있습니다.")
            t.cheotHwamyeonEuro(null)
        }
    }
}

/** 2.19.0 말벗 견주기 — 관리자 시험(이사장님 승인 2026-10-06, 아이폰 2.51.0과 같음). 안드로이드는 서버 대답만 잼 */
class MalbeotGyeonjugiHwamyeon : Hwamyeon("관리자 시험 — 말벗 견주기") {
    private val MUREUM = listOf("현장영상해설이 뭐야", "길눈은 누가 만들었어", "비 오는 날 걸을 때 조심할 게 뭐야", "오늘 기분이 좀 우울해", "흰지팡이는 왜 짚어야 해")
    private val jul = ArrayList<String>()
    private var doneun = false
    override fun chaeugi(t: GilnunActivity) {
        t.danchu(if (doneun) "견주는 중 — 질문 다섯 가지를 차례로 묻습니다" else "견주기 시작 — 같은 질문 다섯 가지를 서버에 묻기") { if (!doneun) sijak(t) }
        if (jul.isNotEmpty()) {
            val v = t.geul("결과")
            if (!doneun) t.chojeomJul(v)
            for (s in jul) t.geul(s)
        }
    }

    private fun sijak(t: GilnunActivity) {
        doneun = true
        jul.clear()
        jul.add("안드로이드에서는 폰 안 인공지능 견주기를 할 수 없어 서버 대답만 잽니다.")
        Sori.mal("견주기를 시작합니다. 질문 다섯 가지를 차례로 묻습니다. 한 질문에 반 분쯤 걸릴 수 있습니다.")
        t.dasiGeurigi()
        mutgi(t, 0)
    }

    private fun mutgi(t: GilnunActivity, i: Int) {
        if (i >= MUREUM.size) {
            doneun = false
            Sori.mal("견주기를 마쳤습니다. 결과를 아래에 적었습니다.")
            Girok.namgi("malbeot_gyeonju", mapOf("pon" to false))
            t.dasiGeurigi()
            return
        }
        val q = MUREUM[i]
        val t0 = System.currentTimeMillis()
        Tongsin.json("malbeot.php", mapOf("mal" to q), 60000) { o ->
            val cho = String.format(java.util.Locale.US, "%.1f", (System.currentTimeMillis() - t0) / 1000.0)
            val d = o?.optString("dap", "")?.takeIf { it.isNotEmpty() } ?: o?.optString("msg", "") ?: ""
            jul.add("${i + 1}. $q\n서버 ${cho}초: " + (if (d.isEmpty()) "대답 없음" else d))
            t.dasiGeurigi()
            mutgi(t, i + 1)
        }
    }
}

class BopokHwamyeon : Hwamyeon("내 보폭 재기") {
    private var sijakSu = -1
    private var jaelGeori = 20.0
    private var gijunGeomsa: GeoreumGijun? = null   // 2.34.0 (261010-A22, 이사장님 승인 2026-10-10) 시작 직후 몰려 들어오는 헛걸음 빼기
    override fun chaeugi(t: GilnunActivity) {
        // 2.27.0 혼자 걸을 때와 동반자와 걸을 때를 따로 재 둠(아이폰 BopokView 와 같음)
        val mi = Seoljeong.bopokModeIreum()
        t.geul(if (Seoljeong.bopokJaem) "$mi 보폭은 ${(Seoljeong.bopok * 100).toInt()}센티미터입니다. 백 걸음이면 ${(Seoljeong.bopok * 100).toInt()}미터입니다."
            else "$mi 보폭은 아직 재지 않았습니다. 지금은 65센티미터로 셉니다.")
        t.danchu("재는 쪽 — 지금 $mi (누르면 바뀝니다)") {
            Seoljeong.bopokMode = if (Seoljeong.bopokMode == "honja") "dongban" else "honja"
            Sori.mal("${Seoljeong.bopokModeIreum()} 보폭으로 바꾸었습니다." + (if (Seoljeong.bopokJaem) "" else " 이쪽은 아직 재지 않으셨습니다."))
            t.dasiGeurigi()
        }
        if (sijakSu < 0) {
            val e = t.ipryeok("잴 거리(미터) — 스무 걸음 넘게 걸을 만한 거리", true)
            e.setText(jaelGeori.toInt().toString())
            t.danchu("지하철 승강장에서 재기 — 같은 번호 문에서 두 칸, 40미터") { jaelGeori = 40.0; Sori.mal("서울 지하철 1호선부터 8호선은 한 칸이 이어지는 자리까지 20미터입니다. 안전문이 있는 승강장에서, 보기를 들어 4 다시 2번 문 앞에 서서 시작하고 6 다시 2번 문 앞에서 마치시면 두 칸, 40미터입니다. 시작과 끝의 뒷번호가 같아야 합니다. 안전문에 바짝 붙지 마시고, 열차가 드나들지 않을 때 걸으십시오."); t.dasiGeurigi() }   // 2.505.0 줄자 없이
            t.danchu("보폭 재기 시작") {
                val m = e.text.toString().trim().toDoubleOrNull()
                if (m == null || m < 3) { Sori.mal("잴 거리를 미터로 적어 주십시오. 스무 걸음 넘게 걸을 만한 거리가 좋습니다."); return@danchu }
                if (!Wichi.georeumHeorak) { Sori.mal("걸음을 세려면 신체 활동 허락이 필요합니다. 폰 설정의 앱, 길눈, 권한에서 신체 활동을 허용해 주십시오."); return@danchu }
                jaelGeori = m
                sijakSu = Wichi.georeumSu
                gijunGeomsa?.meomchum(); gijunGeomsa = GeoreumGijun().seuseuro()
                Sori.mal("${m.toInt()}미터를 평소대로 걸으신 뒤 다 걸었습니다를 눌러 주십시오. 지금부터 셉니다.")
                t.dasiGeurigi()
            }
        } else {
            t.danchu("다 걸었습니다") {
                val n = gijunGeomsa?.georeum() ?: (Wichi.georeumSu - sijakSu)
                gijunGeomsa = null
                sijakSu = -1
                if (n < 5) { Sori.mal("걸음이 ${n}밖에 잡히지 않았습니다. 폰을 손에 들거나 주머니에 넣고 다시 해 주십시오."); t.dasiGeurigi(); return@danchu }
                val b = jaelGeori / n
                if (b < 0.2 || b > 1.5) { Sori.mal("보폭이 " + "%.2f".format(b) + "미터로 나와 이상합니다. 거리를 다시 확인하고 한 번 더 해 주십시오."); t.dasiGeurigi(); return@danchu }
                Seoljeong.bopok = b
                Girok.namgi("bopok", mapOf("m" to jaelGeori, "n" to n, "mo" to Seoljeong.bopokMode))
                Jeomjido.bopokNamgigi(jaelGeori, n, b, Seoljeong.bopokMode)   // 2.27.0 아이폰처럼 협회 서버에도 남김
                Sori.mal("${jaelGeori.toInt()}미터를 ${n}걸음에 걸으셨습니다. 보폭은 ${(b * 100).toInt()}센티미터입니다. 이 폰이 기억합니다." + (if (b < 0.45) " 다만 보폭이 짧게 나왔습니다. 걸으신 거리가 적어 두신 것보다 짧았거나, 걸음이 두 번씩 세어졌을 수 있습니다. 한 번 더 해 보시면 좋겠습니다." else if (b > 0.95) " 다만 보폭이 길게 나왔습니다. 걸으신 거리가 적어 두신 것보다 길었을 수 있습니다." else ""))
                t.dasiGeurigi()
            }
        }
        t.geul("한 번만 재 두면 이 폰이 기억합니다. 혼자 걸을 때와 동반자와 걸을 때를 따로 재 둘 수 있습니다. 점지도를 따라 걸을 때 걸음 수를 이 보폭으로 셉니다.")
    }
}

class GichoSiheom : Hwamyeon("기초 시험") {
    private var bangbeop = false
    private var hanbeon = false
    override fun chaeugi(t: GilnunActivity) {
        // 2.27.0 아이폰 기초 시험과 같이 — 30분 동안 1분마다 말하고 나스에 남김(긴급한 것부터 맨 위에)
        val g = GichoSiheomEngine
        g.byeonhwa = { if (t.wiHwamyeon === this) t.dasiGeurigi() }
        if (!Wichi.heorakItda) t.danchu("위치 허락이 없습니다 — 허락하기") { t.wichiHeorakCheong() }
        if (g.doneunJung) {
            t.danchu("기초 시험 중 — 그만하기") { g.machim(true) }   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 1분마다 바뀌던 「N분째」를 뺌(아이폰과 같게)
        } else {
            t.danchu("기초 시험 시작 — 30분 동안 1분마다 말씀드립니다") { g.sijak(t) }
            if (g.majimakGyeolgwa.isNotEmpty()) t.geul("지난 결과 — " + g.majimakGyeolgwa)
        }
        t.pyeolchigi("시험하는 법", bangbeop) { bangbeop = !bangbeop }
        if (bangbeop) {
            t.geul("시작을 누르신 뒤 아래 다섯 가지를 차례로 해 보십시오. 1분마다 길눈이 말하면 이어지고 있는 것입니다.")
            t.geul("화면을 끄고 잠그십시오.")
            t.geul("폰을 주머니에 넣으십시오.")
            t.geul("음악이나 라디오를 트십시오. 길눈이 말할 때만 음악 소리가 잠시 작아집니다.")
            t.geul("비행기 모드를 켜서 통신을 끊어 보십시오. 위치는 계속 받고, 기록은 폰에 쌓였다가 통신이 연결되면 나스로 갑니다.")
            t.geul("톡백을 켠 채로 해 보십시오.")
        }
        t.pyeolchigi("하나씩 듣기", hanbeon) { hanbeon = !hanbeon }
        if (!hanbeon) return
        t.danchu("허락 상태 듣기") {
            Sori.mal("위치 허락 " + (if (Wichi.heorakItda) "있음" else "없음") + ", 신체 활동 허락 " + (if (Wichi.georeumHeorak) "있음" else "없음") + ".")
        }
        t.danchu("위성 듣기") {
            val j = Wichi.jigeum
            Sori.mal(if (j == null) "아직 위치를 받지 못했습니다. 받은 횟수 ${Wichi.batunSu}번." else "오차 ${j.ochae.toInt()}미터, " + (if (j.georeumChu) "걸음으로 이어 센 자리" else "위성 자리") + ", 받은 횟수 ${Wichi.batunSu}번.")
        }
        t.danchu("방향 듣기") { Sori.mal(if (Wichi.nachimban >= 0) "폰 방향은 ${Wichi.nachimban.toInt()}도입니다." else "방향을 아직 모릅니다.") }
        t.danchu("몸 센서 듣기") {
            if (!MomSensor.dollyeo) { Sori.mal("몸 센서가 꺼져 있습니다."); return@danchu }
            val h = MomSensor.hapseong
            Sori.mal("몸 센서로 센 걸음 ${MomSensor.georeumSu}걸음, 안드로이드 걸음 감지 ${MomSensor.gamjiSu}걸음, 몸이 돈 각도 누계 ${MomSensor.nujeokDol.toInt()}도" + (if (h != null) ", 합성 방향 ${h.toInt()}도입니다." else "입니다."))
        }
        t.danchu("걸음 듣기") { Sori.mal("앱을 켠 뒤 ${Wichi.georeumSu}걸음, 오늘 ${Wichi.oneulGeoreum}걸음입니다.") }
        t.danchu("말소리 시험") { Sori.mal("길눈 말소리 시험입니다. 이 말이 들리면 말소리가 잘 됩니다.") }
        t.danchu("기록 보내기") { Girok.bonaegi(); Sori.mal("기록을 나스로 보냅니다.") }
    }
}

class PanHwamyeon : Hwamyeon("판 기록") {
    override fun chaeugi(t: GilnunActivity) {
        t.geul("안드로이드 길눈 ${Pan.pan}판, 빌드 ${Pan.bild}", true)
        for (g in Pan.girok) {
            t.geul("${g.pan}판, ${g.nal}", true)
            for (n in g.naeyong) t.geul(n)
        }
    }
}

class DoumalHwamyeon : Hwamyeon("도움말") {
    // 2.26.0(261007-A14, 이사장님 승인 「그래」) 아이폰 도움말처럼 찾기 칸(낱말을 넣고 엔터)과 다섯 개씩 보기·더 보기·이전 보기.
    // 찾으면 결과 첫 줄로 커서를 옮김. 항목을 누르면 바로 아래에 내용이 펼쳐지고 다시 누르면 접힘
    private var yeollin = -1
    private var mal = ""
    private var chajeun = ""
    private var sijak = 0
    private var cheotJulRo = false
    private var gangjwaBureum = false   // 2.69.0 동영상 강의 차례를 한 번 받음

    private fun ttuk(s: String) = s.replace(" ", "").lowercase()

    override fun chaeugi(t: GilnunActivity) {
        val e = t.ipryeok("도움말 찾기 — 낱말을 넣고 엔터", false)
        e.setText(mal)
        e.imeOptions = android.view.inputmethod.EditorInfo.IME_ACTION_SEARCH
        e.doAfterTextChanged { mal = it?.toString() ?: "" }
        e.setOnEditorActionListener { _, id, ev ->
            val enter = id == android.view.inputmethod.EditorInfo.IME_ACTION_SEARCH || id == android.view.inputmethod.EditorInfo.IME_ACTION_DONE ||
                id == android.view.inputmethod.EditorInfo.IME_ACTION_GO ||
                (ev != null && ev.keyCode == android.view.KeyEvent.KEYCODE_ENTER && ev.action == android.view.KeyEvent.ACTION_DOWN)
            if (enter) { chajeun = mal.trim(); sijak = 0; yeollin = -1; cheotJulRo = true; t.dasiGeurigi() }
            enter
        }
        // 2.69.0 (261018-A57, 이사장님 승인 2026-10-18 「1」) 동영상 강의 — 길눈 사용법 26편, 항목마다 그 기능의 강의
        t.danchu("동영상 강의 — 길눈 사용법 26편") { t.yeolgi(GangjwaHwamyeon()) }
        Gangjwa.damunGeot(t)
        if (!gangjwaBureum) {
            gangjwaBureum = true
            val bieoitda = Gangjwa.pyeon.isEmpty()
            Gangjwa.batgi(t) { if (bieoitda && Gangjwa.pyeon.isNotEmpty() && yeollin >= 0 && t.wiHwamyeon === this) t.dasiGeurigi() }
        }
        val q = ttuk(chajeun)
        val l = DOUMAL.withIndex().filter { q.isEmpty() || ttuk(it.value.first).contains(q) || ttuk(it.value.second).contains(q) }
        if (q.isNotEmpty()) {
            if (l.isEmpty()) { val g = t.geul("「$chajeun」이 든 도움말이 없습니다. 다른 낱말로 찾아 주십시오."); if (cheotJulRo) { cheotJulRo = false; t.chojeomOmgigi(g) }; return }
            t.danchu("찾기 지우기 — 도움말 전체 보기") { mal = ""; chajeun = ""; sijak = 0; yeollin = -1; t.dasiGeurigi() }
        }
        if (sijak >= l.size) sijak = 0
        val kkeut = minOf(sijak + 5, l.size)
        var cheot: android.view.View? = null
        for (n in sijak until kkeut) {
            val (i, jn) = l[n]
            val (jemok, naeyong) = jn
            val b = t.danchu(if (yeollin == i) "$jemok 접기" else jemok) {
                yeollin = if (yeollin == i) -1 else i
                t.dasiGeurigi()
            }
            if (cheot == null) cheot = b
            if (yeollin == i) {
                t.geul(naeyong)
                Gangjwa.matneun(jemok)?.let { p -> t.danchu("이 기능 동영상 강의 보기 — ${p.title}") { Gangjwa.teulgi(t, p) } }   // 2.69.0
            }
        }
        if (kkeut < l.size) t.danchu("더 보기") { sijak += 5; yeollin = -1; cheotJulRo = true; t.dasiGeurigi() }
        if (sijak > 0) t.danchu("이전 보기") { sijak = maxOf(0, sijak - 5); yeollin = -1; cheotJulRo = true; t.dasiGeurigi() }
        if (cheotJulRo && cheot != null) { cheotJulRo = false; t.chojeomOmgigi(cheot) }
    }

    companion object {
        val DOUMAL = listOf(
            // 2.109.0 (261126 이사장님 지시, 아이폰 2.144.0과 같음) 점지도 먼저·따라 걷는 중 위성과 이별·곧은 방향 안내 없앰
            "점지도 먼저 — 점지도가 있으면 점지도로만 안내합니다" to "어디로 가실지 정하시고 걸어서 가실 때, 길눈은 어느 화면이나 말로 시작하셨든 먼저 목적지까지 가는 점지도가 있는지, 있다면 어디서부터 어디까지인지 찾습니다. 점지도가 있으면 묻지 않고 점지도로만 안내합니다. 맞는 점지도가 여럿이면 가장 높은 등급으로 안내하며, 말이 끝나기 전에 둘째, 셋째라고 하시거나 길 찾기 탭 맨 위의 이 점지도로 바꾸기를 누르시면 그 점지도로 걷습니다. 점지도 시작점이 멀리 있으면 시작점까지만 위성으로 안내하고, 시작점에 닿거나 50미터 안에 드시면 저절로 점지도로 바꿉니다. 점지도가 정말 없을 때만 이곳까지 가는 점지도가 없어 위성으로 안내해 드립니다라고 말씀드리고 위성을 씁니다. 통신이 막혀 점지도를 확인하지 못했을 때는 그렇다고 말씀드리고, 위성으로 걷는 동안에도 1분마다 다시 찾아 점지도가 잡히면 여쭙지 않고 바로 점지도로 바꿉니다.",
            "점지도는 걸음과 몸 방향으로 따라 걷습니다" to "점지도는 그린 분의 걸음 수와 보폭, 그린 분 몸이 돈 각도로 그린 길입니다. 따라 걸으실 때도 길눈님의 걸음 수와 몸이 돈 각도로만 점지도 위를 나아가므로 건물 사이나 지하, 역 안에서도 똑같이 좌우 한 걸음 안팎으로 이끕니다. 따라 걷기를 누르시면 지금 점지도 출발 자리에 서 계신 것으로 시작하고, 처음 세 걸음을 걸으신 방향을 길의 처음 방향으로 맞춥니다. 그러니 출발 자리에서 길이 시작하는 쪽으로 걸어 나가십시오. 그린 분의 보폭이 잘못 재어진 길은 그린 분이 세 번 잰 보폭으로, 그것도 없으면 그린 분 걸음 수를 그대로 말씀드립니다. 그린 분의 몸 방향 기록이 모자라는 옛 점지도는 따라 걷지 않고 그렇다고 알려 드리며, 그 길을 다시 그려 달라는 부탁을 길 부탁하기에 올립니다. 같은 길의 부탁이 이미 올라가 있으면 다시 올리지 않습니다. 나만의 길도 걸음과 몸 방향으로 그립니다. 점지도 안에서 지하철이나 버스를 타는 구간만은 내리실 곳을 알려고 폰 위치를 씁니다. 걸음 수가 조금 어긋나 굽은 길에서 몸이 향한 쪽과 점지도가 맞지 않으면, 앞뒤 스무 미터 안에서 몸이 향한 쪽과 맞는 자리를 찾아 저절로 맞춥니다. 폰이 향한 쪽이 자꾸 바뀌면 좌우 벗어남은 쉬고 걸음 수로만 나아가니, 폰을 가슴 앞에 세워 들어 주십시오. 점지도 끝이 곧 도착입니다. 서 계실 때 제자리에 계십니다는 15초에 한 번만 말합니다.",   // 2.504.0 (261210-A108, 이사장님 「점지도는 불변의 원칙」)
            // 2.69.0 (261018-A57, 이사장님 승인 2026-10-18 「1」, 아이폰 2.100.0과 같음) 동영상 강의
            "동영상 강의 — 길눈 사용법 26편" to "설정 탭의 도움말을 여시면 맨 위 찾기 칸 바로 아래에 동영상 강의가 있습니다. 누르시면 길눈 안드로이드 사용법 26편의 차례가 다섯 편씩 나오고, 편 이름을 누르시면 앱 안에서 바로 틀어 드립니다. 로그인이나 가입은 필요 없습니다. 틀면 뒤로, 재생과 멈춤, 10초 뒤로, 10초 앞으로, 다음 편 단추가 있습니다. 한 편을 다 보시면 다음 편 이름을 알려 드립니다. 도움말 한 항목을 펼치시면 내용 아래에 그 기능의 동영상 강의 보기 단추가 있는 것도 있습니다. 전화가 오거나 걸면 강의는 멈추고, 재생 단추로 다시 트십시오. 같은 강의는 협회 홈페이지 온라인강좌에서도 누구나 보실 수 있습니다. 어느 편을 몇 번 틀었는지는 이름 없이 협회로 보내 강의를 고치는 데 씁니다.",
            "길 찾기 첫 화면 차례" to "길 찾기 탭 첫 화면은 아이폰과 안드로이드가 같은 차례입니다. 하나, 하던 일 멈추기. 둘, 어디로 가실까요 — 글로 적어 찾기(누르시면 그때 이름이나 주소를 적는 칸과 자판이 열림, 2.516.0부터). 셋, 즐겨찾기. 넷, 차 부르기. 다섯, 지금 내 자리 듣기. 여섯, 말로 하기. 일곱, 보아드림 서비스. 여덟, 그 밖에 펼치기. 읽지 않은 긴급 공지, 새 판 알림, 통화로 멈춘 방송 이어 듣기가 있으면 그 줄이 맨 위에 생기고, 보폭을 아직 재지 않으셨으면 하던 일 멈추기 아래에 처음 안내가 생깁니다. 걷거나 차를 타고 가시는 중에는 어디로 가실까요 칸부터 지금 내 자리 듣기까지 대신 지금 여정의 차례와 단추가 나옵니다.",   // 2.43.0 (이사장님 승인 2026-10-14)
            "설정 탭 차례 — 어디에 무엇이 있는지" to "설정 탭은 아이폰과 안드로이드가 같은 차례, 같은 이름입니다. 자주 손대는 것이 위에, 시험용은 맨 아래 펼치기 안에 있습니다. 하나, 알림(읽지 않은 긴급 공지가 있으면 이 줄에 함께 나옵니다). 둘, 위치 허락과 마이크 허락 — 지금 상태를 듣고 폰 설정을 엽니다. 셋, 일정 — 일정 듣기와 넣기, 아침 브리핑, 떠날 시각 알림. 넷, 말하기 설정 — 맨 위에 길눈 말소리 켜기와 끄기, 빠르기, 그 아래 목소리, 얼마나 자세히, 무엇을 말할지. 다섯, 말로 하기 설정 — 하이 길눈, 길눈이 부르는 내 호칭. 여섯, 나만의 길, 그리고 점지도와 걸음 — 맨 위에 보폭 재기, 그 아래 걸음 오차 재기, 내 문. 일곱, 기기 설정 — 음향신호기, 이어폰 단추, 워치, 리모컨 배우기. 여덟, 가족·지인 명단 — 전화번호로 등록하기와 받는 분 화면에 뜰 내 이름. 아홉, 내 서류 보관함. 열, 폰 펼치기 — 흔들면 자리 번호, 현 위치정보 말할 내용. 열하나, 도움말. 열둘, 여기서 점검. 열셋, 새로고침. 열넷, 업데이트. 열다섯, 길눈 정보 — 판과 빌드, 고친 기록. 열여섯, 더 보기 펼치기 — 기초 시험, 그리고 관리자 폰에서만 보이는 아침 기록과 관리자 시험.",   // 2.42.0 설정 탭 차례(이사장님 승인 2026-10-14)
            // 2.29.0 차 부르기(이사장님 승인 2026-10-09, 아이폰 2.58.0과 같음)
            "차 부르기 — 복지콜, 교통약자 콜, 지역 이용 조건" to "길 찾기 탭의 즐겨찾기 바로 아래에 차 부르기가 있습니다. 열면 지금 계신 지역을 알려 드립니다. 지역은 앱 안에 담은 전국 시·군·구 경계로 알아내므로 인터넷이 끊겨도 자리만 잡히면 곧바로 압니다. 다른 지역으로 옮기시면 열려 있는 화면도 바로 바뀌고 말로 알려 드립니다. 맨 위의 부르기 단추를 누르시면 「○○에 전화할까요?」라고 여쭙고 마이크를 엽니다. 네 하시면 길눈이 그 지역 첫째 수단에 전화를 겁니다. 서울에서는 복지콜이 맨 앞입니다. 다른 수단 펼치기에는 나비콜, 장애인콜택시 같은 나머지 번호가 있습니다. 전화를 걸 때 그 시·군 교통약자 이동지원센터(따로 없으면 시·도 광역센터)의 지금 상황을 공공데이터로 받아 한 줄 먼저 말씀드립니다. 예를 들면 지금 경기도 수원센터, 지금 탈 수 있는 차 15대, 또는 기다리는 분 3명입니다. 센터가 알려 주는 숫자 그대로이고, 3초 안에 받지 못하면 말하지 않고 그대로 겁니다. 서울 복지콜은 다른 수단이라 이 말을 하지 않습니다. 걸기 전에 상담원께 말할 것, 곧 출발 주소, 타는 곳(가까운 지하철 출구와 버스정류장 이름·정류장 번호), 도착지, 보조견과 함께 타시는지를 들려 드리고, 통화 중에도 알림 칸에서 다시 보실 수 있게 남겨 둡니다. 차 부르기를 처음 여실 때 전화 걸기 허락을 한 번 여쭙니다. 허락하시면 네 한마디로 말이 끝난 뒤 바로 걸리고, 허락하지 않으시면 전화 화면에서 통화 단추를 한 번 누르시면 됩니다. 그 밖에 펼치기에는 이 지역 이용 조건이 있습니다. 시각장애인도 탈 수 있는지, 미리 등록해야 하는지, 서류를 보내는 팩스와 메일을 알려 드립니다. 공식 누리집으로 확인한 곳만 조건을 말씀드리고, 확인하지 못한 곳은 전화로 먼저 물어보시라고 말씀드립니다. 메일로 등록받는 곳이면 복지카드를 이 메일로 보내기를 누르십시오. 보내는 창에서 지메일 같은 메일 앱을 고르시면 받는 곳과 내 서류 보관함의 복지카드가 채워져 있고, 확인하신 뒤 보내기를 누르시면 됩니다. 말로 하기에서 복지콜 불러 줘, 콜 이용 조건 알려 줘라고 하셔도 됩니다. 전화할까요에는 네뿐 아니라 오케이 알았어 네처럼 말끝에 네를 붙이셔도, 복지콜에 전화해 줘나 통화라고 하셔도 거는 것으로 받습니다. 말로 하기에서 마이크에 소리가 하나도 들어오지 않는 일이 두 번 잇달면 까닭을 한 번 말씀드리고 저절로 듣기를 쉽니다. 이어폰이나 블루투스를 살피신 뒤 말로 하기 단추를 누르시면 다시 듣습니다.",   // 2.71.0 (261021-A59)
            // 2.503.0 (261207, 이사장님 승인, 아이폰과 같음) 여정 계획 말·지하철 문 물음
            "떠나는 곳을 말씀하신 길 — 미리 알아보기" to "거제도에서 서울 가는 길 알려 줘, 서울에서 대전 시청까지, 충무로역에서 서울역으로 갈려면 어떻게 가야 돼처럼 떠나는 곳을 함께 말씀하시면 지금 계신 곳이 아니라 그곳에서 떠나는 여정을 짜서 들려 드립니다. 지금 자리에서 떠나는 길이 아니므로 바로 안내를 시작하지는 않습니다. 미리 듣기라고 하시면 차례마다 자세히 들려 드리고, 다른 길이라고 하시면 다른 길을 말씀드립니다. 그곳에 닿으셔서 가실 곳을 말씀하시면 그때부터 안내합니다.",
            "지하철 길 찾기 — 서울 밖 도시철도" to "서울·수도권 지하철과 함께 부산 1호선부터 4호선, 대구 1호선부터 3호선, 대전 1호선, 광주 1호선도 길을 찾아 갈아타는 역과 정거장 수, 걸리는 시간을 알려 드립니다. 부산 동해선(부전~태화강)과 부산김해경전철도 들어 있습니다. 내리는 문 방향은 서울교통공사 1호선부터 8호선과 부산 1~4호선, 대구 1~3호선, 광주 1호선, 대전 1호선에서 알려 드리고, 빠른 하차 문 번호는 서울교통공사 1호선부터 8호선만 알려 드립니다.",
            "여정 미리 듣기 — 움직이지 않고 차례마다 들어 보기" to "먼 곳 가는 길을 짜 드린 뒤나 여정 계획을 따라가시는 중에 미리 듣기라고 말씀하시거나 길 찾기 화면의 여정 미리 듣기 단추를 누르시면, 실제 안내를 시작하지 않고 차례마다 미리 들려 드립니다. 걷는 차례는 길 이름, 꺾는 방향, 걸음 수, 건널목을 조각마다 말씀드립니다. 지하철 차례는 타는 역, 호선과 방면, 몇 정거장, 갈아타는 역, 내리는 문이 몇 시 쪽인지, 빠른 하차 문 번호, 나갈 출구를 말씀드립니다. 기차, 비행기, 배는 오늘 시각과 챙길 것을 말씀드립니다. 다음, 이전, 다시라고 말씀하시면 차례를 옮겨 듣고, 출발이라고 하시면 그 길로 첫 차례 안내를 시작하며, 그만이라고 하시면 미리 듣기를 마칩니다.",
            "여정 계획 — 출발하는 말과 다음 차례" to "먼 곳 가는 길을 물으시면 기차·지하철·버스·걷기를 차례로 나눈 여정 계획을 말씀드리고 이 길로 안내할까요라고 여쭙니다. 네, 출발, 가자, 안내해, 그 길로 가운데 아무 말씀이나 하시면 첫 차례부터 안내합니다. 여정 계획을 따라가시는 중에 어떻게 가, 또는 남은 차례라고 하시면 남은 차례를 말씀드립니다. 다음 차례라고 하시거나 다음 차례로 넘기기 단추를 누르시면 지금 계신 곳에서 그 차례가 시작되는 곳까지 가는 길부터 안내합니다. 예를 들어 지하철 차례로 넘기시면 먼저 타실 역까지 걷는 길을 안내하므로 1단계와 비슷하게 들릴 수 있습니다. 가시는 곳을 바꾸시려면 수원역으로 바꿔처럼 말씀하십시오.",
            "지하철 문 물음 — 몇 번 문, 어느 쪽 문" to "충무로역에서 갈아탈 때 몇 번 문이 가까워, 서울역 내릴 때 어느 쪽 문이야처럼 물으시면 열차가 가는 쪽을 12시로 보고 내리는 문이 몇 시 쪽에서 열리는지 알려 드립니다. 지금 가시는 지하철 길에 있는 역이면 빠른 하차 문 번호도 이어서 알려 드립니다. 서울역 하차 시 어느 방향으로 나가처럼 묻는 말은 내렸다는 말로 듣지 않습니다.",
            // 2.504.0 (261217, 이사장님 발안·승인 「이번」, 아이폰과 같음) 내리기 한 정거장 전 알람
            "내리기 한 정거장 전 알람 — 지하철, 버스, 기차" to "어디서부터 어디까지 가겠다고 정하고 지하철, 버스, 기차를 타시면, 내리실 역이나 정류장 한 정거장 전에 알람 소리를 울립니다. 소리는 오르는 두 음을 두 번 내고, 폰은 길게, 짧게, 길게 세 번 떨리며 워치를 차셨으면 워치도 함께 떨립니다. 이어서 다음 역에서 내리십니다, 또는 다음 정류장에서 내리십니다라고 말씀드립니다. 지하철은 갈아타려고 내리시는 역 한 정거장 전에도 울립니다. 버스는 앞쪽 정류장 자료가 없는 곳, 예를 들어 서울 밖에서는 내리실 정류장 400미터 안에 들면 울립니다. 기차는 서지 않는 역을 빼고 내리실 역 바로 앞 역을 떠날 때나 지날 때 울립니다. 알람은 한 정거장마다 한 번만 울리고, 전화 중에는 소리 없이 진동만 합니다.",
            // 2.515.0 (261222, 이사장님 승인 「그래」, 아이폰과 같음) 위치 허락이 이미 잘 되어 있을 때
            "위치 허락 — 이미 잘 되어 있을 때" to "설정 탭의 위치 허락 단추는 지금 상태를 이름에 담고 있습니다. 이미 허락됨으로 잘 되어 있을 때 누르시면, 바꾸지 않으셔도 된다고 먼저 말씀드립니다. 그래도 폰 설정을 여시려면 10초 안에 한 번 더 누르십시오. 설정에 다녀오신 뒤 위치를 쓸 수 없게 되었으면, 무엇이 안 되는지와 다시 켜는 차례(위치 허락 단추, 권한, 위치, 앱 사용 중에만 허용)를 말씀드립니다.",
            // 2.503.0 (261207, 이사장님 지시, 아이폰과 같음) 걷는 중 시 방향·건널목 알림
            "걷는 중 시 방향 — 방향이 반대로 들릴 때" to "걸어가시는 동안 시 방향은 폰이 향한 쪽이 아니라 실제로 걸어가시는 쪽을 12시로 보고 셉니다. 그래서 폰을 주머니에 넣으시거나 옆으로 쥐셔도 걷는 동안에는 방향이 맞습니다. 서 계실 때는 걸어가는 쪽을 알 수 없어 폰 나침반을 씁니다. 이때는 폰을 몸 앞에 똑바로 들어 주십시오. 폰을 돌리거나 흔들어 방향이 흔들리면 엉뚱한 방향을 말하지 않고, 폰 방향이 흔들려 시 방향을 잡지 못하고 있습니다라고 알려 드립니다. 서 계신 동안에는 이 말을 한 번만 하고 조용히 기다립니다(정류장 등에서 기다리실 때 되풀이하지 않습니다). 길을 따라 몇 걸음 걸으시면 다시 시 방향을 알려 드립니다. 건널목과 계단은 길을 따라 남은 거리로 미리 알려 드리고, 이미 지나간 건널목은 말하지 않습니다. 위성 안내의 길이 곧은 거리보다 많이 돌아가면 그것도 한 번 알려 드립니다. 이럴 때는 점지도가 있는지 먼저 찾아보십시오. 건널목 자료는 지도 회사 자료에 서울시 횡단보도 자료와 전국 횡단보도 자료를 더해 씁니다. 전국 자료에 음향신호기, 보행자 신호등, 녹색 신호 시간, 가운데 교통섬, 점자블록이 적혀 있으면 건널목을 미리 알릴 때 함께 말씀드립니다. 자료에 없는 작은 건널목은 알리지 못할 수 있으니 차 소리를 직접 살펴 주십시오. 서울에서는 위성 자리를 사람이 다니는 걷는 길 위로 옮겨 쓰고, 서 계실 때는 자리가 떠돌지 않게 가만히 둡니다. 건물 입구처럼 걷는 길 자료에 없는 곳으로 가시면 옮기지 않고 위성 자리를 그대로 씁니다.",
            // 2.516.7 (261226, 아이폰과 같음) 역 바로잡기
            "지하철 역 알림이 틀릴 때 — 역 바로잡기, 역쯤입니다" to "지하철을 타고 가시는 동안 길눈은 폰이 잡은 위치를 가는 길의 역들과 계속 맞대어 봅니다. 센 역이 틀렸으면 역을 바로잡습니다라고 하고 앞으로든 뒤로든 맞는 역으로 고칩니다. 위치로 확인한 역은 교대역입니다, 흔들림과 시간으로 짐작한 역은 교대역쯤입니다라고 구분해 말씀드립니다. 내리실 역을 위치로 확인하지 못했을 때는 내리십시오라고 하지 않고 거의 오신 것 같으니 차 안 방송을 듣고 내려 달라고 말씀드립니다. 역이 다르면 지금이 교대역이야, 여기는 교대역이야처럼 말씀해 주십시오. 내리실 역이라고 알린 뒤에도 바로잡을 수 있습니다. 열차 실시간 정보를 받지 못하면 한 번 알려 드립니다. 빠르게 움직이고 계실 때는 역까지 걷는 안내를 하지 않습니다. 이미 타셨으면 지하철 탔어라고 말씀해 주십시오. 땅속에서는 폰이 위치를 잡지 못하는 곳도 있으니 내리실 때는 차 안 방송을 꼭 함께 들어 주십시오.",
            // 2.502.0 (261207, 아이폰과 같음) 지하철 탄 것 알아채기·점지도 따라 가자
            "지하철 탄 것 알아채기 — 역 알림이 시작되지 않을 때" to "지하철로 가자고 하신 뒤 타는 역에 들어가시면, 열차가 움직일 때 저절로 역 알림을 시작합니다. 폰이 흔들리고 걸음이 없는 때가 45초 안에 30초를 넘으면 열차에 타신 것으로 봅니다. 에스컬레이터처럼 높이가 바뀌는 때는 열차로 보지 않습니다. 지하철로 가는 중에는 위성이 다시 잡히고 15초 넘게 걸으실 때만 땅 위로 나오신 것으로 봅니다. 열차가 한강 다리나 지상을 달릴 때는 지하철 안내를 그대로 이어 갑니다. 가실 곳이 내리신 역이면 밖으로 나오실 때 안내를 마칩니다. 역 알림이 시작되지 않으면 이번 역은 충무로처럼 지금 역을 말씀하시거나 지하철 탔어라고 말씀해 주십시오. 여기는 고속터미널역이야라고 역을 알려 주신 뒤에는 탔어라고만 하셔도 지하철로 알아듣습니다. 같은 목적지를 다시 말씀하시면 길을 새로 찾지 않고 지금 가는 형편을 알려 드립니다. 점지도 따라 가자, 점지도로 가자라고 하시면 가시는 곳까지의 점지도를 찾아 점지도로 걸을지 여쭙니다. 음성 안내해라고 하시면 지금 가는 길을 말씀드립니다.",
            // 2.502.0 (261207, 아이폰과 같음) 빠른 하차
            "지하철 빠른 하차 — 계단·엘리베이터·에스컬레이터 가까운 문 번호" to "지하철 역 알림 중에 내리실 역과 갈아타실 역 한 정거장 전, 내리는 문 방향을 말씀드린 뒤 조금 있다가 그 역의 빠른 하차 정보를 알려 드립니다. 예를 들어 약수역 빠른 하차입니다. 엘리베이터는 8-4번 문, 계단은 2-4, 4-3, 7-1번 문 가까이 있습니다라고 말씀드립니다. 8-4번 문은 8번째 칸의 4번째 문이라는 뜻입니다. 가시는 방향에 맞는 문 번호만 골라 드립니다. 자료는 서울교통공사가 공개한 빠른하차정보로, 서울 지하철 1호선부터 8호선의 서울교통공사 역에서 쓸 수 있습니다. 에스컬레이터가 올라가는 것인지 내려가는 것인지는 자료에 없어 말씀드리지 못합니다.",
            // 2.502.0 (261206, 아이폰과 같음) 에스컬레이터 알림
            "에스컬레이터 알림" to "걷는 안내 중에 걸음 없이 높이가 고르게 바뀌면 에스컬레이터로 알고 에스컬레이터로 올라가고 계십니다, 또는 내려가고 계십니다라고 한 번 말씀드립니다. 이때는 지하철이나 차를 타신 것으로 보지 않아, 역에서 내려 에스컬레이터로 올라가실 때 열차를 다시 타신 것으로 잘못 안내하지 않습니다. 높이는 폰의 기압계로 잽니다.",
            // 2.502.0 (261206, 이사장님 발안·승인 「1」, 아이폰과 같음) 지하철에서 내리는 문 방향
            "지하철에서 내리는 문 방향 — 3시 쪽, 9시 쪽, 타신 쪽과 같은지" to "지하철 역 알림 중에 내리실 역과 갈아타실 역 한 정거장 전에 내리는 문이 어느 쪽인지 말씀드립니다. 예를 들어 약수역은 열차가 가는 쪽을 12시로 보면 9시 쪽 문이 열립니다, 타신 쪽 반대쪽입니다라고 말씀드립니다. 열차가 가는 쪽은 열차가 설 때 몸이 쏠리는 쪽입니다. 그쪽을 12시로 잡으시면 됩니다. 타신 쪽과 같은 쪽인지 반대쪽인지는 타실 때 들어오신 문을 기준으로 합니다. 어느 쪽을 보고 서 계시든 맞습니다. 갈아타셨으면 갈아타신 역에서 들어오신 문이 기준입니다. 역에 닿으면 내리십시오와 함께 몇 시 쪽 문인지 한 번 더 말씀드립니다. 자료는 서울교통공사가 공개한 역사심도정보의 승강장 형식(섬식, 상대식)과 서울시가 밝힌 통행 방향(1호선 서울역에서 청량리까지는 좌측통행, 그 밖의 서울교통공사 구간은 우측통행)으로 셈합니다. 지금은 서울 지하철 1호선부터 8호선의 서울교통공사 역 256곳을 압니다. 부산, 대구, 광주, 대전 도시철도도 내리는 문 쪽을 알려 드립니다. 코레일 구간, 동해선, 부산김해경전철, 9호선, 신분당선, 종착역, 승강장 형식이 섞인 역, 6호선 응암 순환 구간은 내리는 문이 어느 쪽인지 모릅니다라고 말씀드립니다. 짐작으로 말씀드리지 않습니다. 내리실 때 폰 움직임을 기록해 실제로 열린 문과 맞는지 살피고, 틀린 역이 있으면 바로잡습니다.",
            // 2.502.0 (261206, 이사장님 승인 2026-12-06, 아이폰과 같음) 역무원·공항·여객선터미널에 전화
            "역무원에게 전화하기 — 지하철역, 기차역, 공항, 여객선터미널" to "말로 하기에서 역무원에게 전화해 줘라고 하시면 지금 계신 자리에서 600미터 안의 가장 가까운 역을 찾아 약수역 3호선 역무실에 전화할까요라고 여쭙습니다. 네 하시면 길눈이 겁니다. 역 이름을 함께 말씀하셔도 됩니다. 약수역에 전화해 줘, 약수역 6호선 역무실에 전화해 줘처럼 말씀하십시오. 지하철로 가기 화면의 가까운 역 역무원에게 전화 단추, 음성유도기 화면에서 역을 고른 뒤 나오는 역무원에게 전화 단추로도 됩니다. 걸기 전에 연결되면 이렇게 말씀하시면 됩니다, 시각장애인입니다, 지금 약수역 3호선에 있는데 도움이 필요합니다라고 할 말을 들려 드립니다. 전국 도시철도와 기차역 1,099곳의 번호가 길눈 안에 들어 있어 땅속에서 통신이 약해도 찾을 수 있습니다. 서울, 부산, 대구, 인천, 대전, 광주 지하철과 9호선, 신분당선, 용인 에버라인, 김포골드라인, 부산김해경전철은 역 사무실로 바로 겁니다. 대구 일부 역처럼 이웃 역과 함께 쓰는 번호이면 그렇다고 말씀드립니다. 코레일 역은 역마다 전화번호를 공개하지 않아 코레일 고객센터로 걸고, 고객센터에 지금 계신 역을 말씀하시면 역으로 이어 줍니다. 공항철도, 의정부경전철, 신림선도 대표번호로 겁니다. 우이신설선은 공개된 번호가 없어, 개찰구 옆 호출 단추나 승강장 비상전화로 역 직원을 부르시라고 말씀드립니다. 공항은 김포공항에 전화해 줘처럼 말씀하십시오. 김포, 김해, 제주, 청주, 대구, 광주, 무안, 양양, 여수, 울산, 포항경주, 사천, 원주, 군산 공항은 한국공항공사 고객센터 1661-2626이 함께 받고, 인천공항은 1577-2600입니다. 인천공항 안심여행센터에 전화해 줘라고 하시면 장애인 안심여행센터 032-741-2082로 겁니다. 복지카드가 있으시면 출발 3시간 전까지 예약해 체크인부터 출국까지 도움을 받으실 수 있고, 지금은 제1여객터미널 출국만 됩니다. 여객선은 목포 여객선터미널에 전화해 줘처럼 말씀하십시오. 인천, 목포, 여수, 여수엑스포, 완도, 녹동, 거문도, 통영, 포항, 부산, 제주, 성산포, 동해, 속초, 묵호, 강릉, 군산의 번호가 있고, 번호가 없는 터미널은 전국 여객선 예매를 맡은 가보고싶은섬으로 겁니다. 받는 시간이 정해진 곳은 그 시간이 지났으면 걸기 전에 먼저 말씀드립니다. 번호는 국가철도공단 철도데이터포털 역사정보, 인천국제공항과 한국공항공사 누리집, 지방해양수산청과 항만공사 누리집에서 2026년 12월 6일에 모았습니다.",
            "정기 호출 — 출퇴근처럼 정한 시각에 콜 요청" to "차 부르기의 정기 호출에서 켜기, 부를 시각, 도착할 곳, 도착 희망 시각을 정하고 정하기를 누르십시오. 시각은 7시 30분, 또는 0730처럼 넣으시면 됩니다. 처음에는 월요일부터 금요일까지입니다. 정한 시각이 되면 알림과 소리로 깨워 드리고, 알림을 한 번 두드리시면 그 콜에 전화가 걸립니다. 전화 걸기 허락하기를 누르고 허락하시면 통화 단추를 다시 누르지 않아도 바로 걸립니다. 폰이 정확한 시각에 알리게 허락하기 단추가 보이면 눌러서 알람 및 리마인더를 허용해 주십시오. 허용하지 않으시면 몇 분 늦게 알릴 수 있습니다. 공휴일은 저절로 건너뜁니다. 그날만 바꾸실 때는 말로 하기에서 내일은 쉬어, 내일은 8시로 바꿔, 금요일은 병원으로라고 말씀하십시오. 병원처럼 도착을 바꾸실 곳은 즐겨찾기에 담아 두셔야 합니다. 처음 정하실 때도 말로 됩니다. 평일마다 아침 7시 30분에 복지콜 불러 줘, 사무실까지 9시. 정기 호출 꺼 줘, 정기 호출 켜 줘, 정기 호출 알려 줘도 됩니다. 요일, 출발, 수단, 보조견, 내일 하루 쉬기는 자세히 펼치기에 있습니다.",   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 제목 부르기 → 요청
            "나의 이용 성적표 — 콜이 얼마나 잡히는지" to "길눈으로 콜을 부르시면 몇 시에 어디로 걸었는지 저절로 남깁니다. 통화를 마치고 길눈으로 돌아오시면 배차되었습니까 하고 한 번만 여쭙니다. 되었다, 기다리라고 했다, 안 된다고 했다 가운데 말씀하시거나 화면 단추를 누르십시오. 안 된다고 하면 나비콜처럼 다음 수단에 걸지 여쭙니다. 차에 타시면 길눈이 저절로 알아채 몇 분 기다리셨는지 남깁니다. 차 부르기의 그 밖에 펼치기에서 나의 이용 성적표를 보시거나, 말로 하기에서 콜 성적표 알려 줘라고 하시면 이번 달 부른 횟수, 탄 횟수, 평균 기다린 시간, 가장 안 잡힌 시간대를 알려 드립니다. 기록은 이 폰 안에만 있습니다. 이름 없이 협회로 보내기를 켜신 분의 기록만, 받는 곳이 준비되는 대로 이름과 번호 없이 협회로 모아 지역마다 얼마나 잡히는지 알리는 근거로 씁니다.",
            // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 자리는 말로 하기 설정, 안드로이드 12 이상
            "켤 때 밝기 알림 — 이 자리가 밝은지 어두운지, 지금 몇 시인지" to "설정 탭의 말하기 설정에 있습니다. 처음에는 켜져 있습니다. 길눈을 켜면 3초쯤 뒤에 폰 뒤쪽 카메라로 이 자리가 밝은지 재어 지금 시각과 함께 한 번 알려 드립니다. 예를 들어 어둡습니다. 오후 9시 10분입니다처럼 말씀드립니다. 상태는 캄캄합니다, 어둡습니다, 밝습니다, 아주 밝습니다 네 가지입니다. 카메라가 가려져 있거나 카메라 허락이 꺼져 있으면 시각만 알립니다. 끄시면 길눈을 켤 때 밝기와 시각을 말하지 않고 카메라도 열지 않습니다. 사진은 담지도 보내지도 않습니다.",
            "카메라 눈을 뜰 때 밝기와 시각(2.516.4)" to "카메라 눈을 뜨시면 처음 몇 장으로 밝기를 재어 캄캄합니다, 어둡습니다, 밝습니다, 아주 밝습니다 가운데 하나와 지금 시각을 한 번 알려 드립니다. 예를 들어 어둡습니다. 오후 9시 10분입니다. 폰이 가려져 15초 안에 재지 못하면 말하지 않습니다. 사진은 담지도 보내지도 않습니다.",
            "화각 재 줘 — 이 폰 카메라가 얼마나 넓게 보는지 A4 종이로 재기(2.516.17)" to "길눈에 화각 재 줘라고 하시면 이 폰 카메라가 30센티미터 앞에서 실제로 가로, 세로 몇 센티미터를 보는지 잽니다. 먼저 A4 종이 한 장을 벽에 붙이거나 상자에 기대어 세워 두십시오. 30센티미터 자의 한쪽 끝을 종이에, 다른 끝을 폰 아래쪽에 대어 사이를 맞추신 뒤 폰을 종이 가운데로 똑바로 향하고 화각 재 줘라고 하십시오. 종이가 보이지 않거나 화면 끝에 걸리거나 비뚤면 그렇다고 알려 드리고, 종이가 한쪽에 치우치면 종이가 3시 쪽에 있습니다처럼 시계 방향으로 알려 드립니다. 처음 종이를 찾으면 띵 소리가 나고, 다섯 번 재어 가운데 값을 말씀드립니다. 카메라 규격으로 셈한 값도 함께 말씀드리고 협회 서버 기록에 남깁니다. 사진은 남기지 않습니다. 재는 동안 넓이는 잠시 보통으로 두었다가 마치면 되돌립니다. 그만이라고 하시면 멈추고, 40초 안에 종이를 찾지 못하면 저절로 그만둡니다. 모은 값은 앞으로 글 읽기와 커서 따라 읽기에서 조금 떼세요, 가까이 대세요처럼 거리를 알려 드리는 데 씁니다.",
            "지하철 몇 분, 몇 정거장, 어디서 갈아타는지 — 서울·부산 두 역 사이(2.516.17)" to "두 역 사이 지하철 길을 말로 물으시면 걸리는 시간과 정거장 수, 갈아타는 역을 알려 드립니다. 예를 들어 신도림에서 서울역까지 지하철 몇 분 걸려, 약수에서 강남 가려면 어디서 갈아타, 서면에서 해운대까지 몇 정거장이야처럼 말씀하십시오. 서울은 서울교통공사 최단경로 자료로, 부산은 부산교통공사 역 사이 거리와 시간 자료로 협회 서버가 셉니다. 가자, 안내해 줘라고 하시면 이 물음이 아니라 길 안내를 시작합니다. 역 이름을 못 찾으면 역 이름을 바꾸어, 예를 들어 서울역처럼 역을 붙여 다시 말씀해 주십시오.",
            "여객선 시간 — 국토교통부 운항 정보로 더 넓게(2.516.17)" to "목포에서 제주 가는 여객선 찾아 줘, 내일 완도에서 제주 가는 배편 알려 줘처럼 말씀하시면 먼저 예매 누리집 운항표에서 찾고, 거기에 없으면 국토교통부 국내선박운항정보로 다시 찾아 떠나는 시각, 배 이름, 가는 곳, 요금을 알려 드립니다. 이렇게 찾은 배는 길눈 예매 도우미가 채워 드리지 못할 수 있어 예매는 선사나 터미널에 확인하십시오. 닿는 시각은 운항 자료가 고르지 않아 말씀드리지 않습니다. 교통 화면의 표·시간표 찾기에서 여객선을 고르셔도 같은 자료로 출항지, 도착지, 그날 배를 찾으실 수 있습니다.",
            "말로 더 알아듣는 것 — 동요, 큰 눈이 보는지, 자세히 봐 줘, 그 나라 말로 하기, 대클에게 전하기(2.516.17)" to "2.516.17부터 길눈이 바로 알아듣는 말이 늘었습니다. 동요 해줘, 동요 틀어 줘라고 하시면 음악에서 동요를 찾아 틀어 드립니다. 지금은 큰 눈이 보는 거니, 큰 눈 켜져 있니처럼 물으시면 카메라 눈이 떠 있는지, 큰 눈이 보고 있는지, 지금 무슨 모드인지를 대답합니다. 묻기만 하고 눈을 새로 뜨거나 감지 않습니다. 러시아 말로 안녕하세요라고 해처럼 말 이름을 먼저 하고 옮길 말을 뒤에 하셔도 그 나라 말로 옮겨 원어민 목소리로 읽어 드립니다. 안녕하세요를 러시아 말로 해 줘처럼 하셔도 됩니다. 대클에게 고맙다고 전해, 협회에 이렇게 전해 줘처럼 말씀하시면 건의로 받아 적어 이렇게 받아 적었습니다, 보낼까요라고 여쭙니다. 네라고 하셔야 보냅니다. 받아쓰기가 대클을 댓글로 적어도 대클로 알아듣습니다. 카메라 눈이 감겨 있을 때 자세히 봐 줘라고 하셔도 눈을 뜨고 첫 장면을 큰 눈이 자세히 해설합니다. 말벗 서버도 고쳐, 대답이 대부분 2초 안팎에 옵니다. 그래도 늦으면 6초를 기다리게 하지 않고 곧바로 다시 물어 달라고 말씀드립니다.",
            "큰 눈 — 장면을 자세히 해설, 보행·드라이빙·상세·자동모드(2.516.9 덜 바뀜)" to "카메라 눈을 뜨시면 큰 눈도 함께 봅니다. 큰 눈은 장면이 바뀔 때 사진 한 장을 협회 서버를 거쳐 재민에게 보내 협회의 16대 원칙대로 해설을 받아 읽어 드립니다. 다칠 수 있는 것을 먼저, 그다음 한가운데, 그다음 12시 방향부터 시계 방향으로 말합니다. 모드는 셋입니다. 걸으시면 보행모드로 3초마다 걸어가시는 쪽만 짧게 걸음 수를 붙여 말합니다. 차가 달리면 드라이빙모드로 6초마다 이정표, 휴게소, 터널처럼 새로 나타난 것만 말합니다. 10초 넘게 멈추시면 상세모드로 장면이 바뀔 때 자세히 말합니다. 보행모드, 드라이빙모드, 상세모드라고 말씀하시면 그 모드로 붙들어 두고, 자동모드라고 하시면 다시 저절로 바꿉니다. 자세히 봐 줘라고 하시면 곧바로 지금 장면을 자세히 해설합니다. 20초 안에 거의 같은 해설은 다시 읽지 않습니다. 사진은 서버에 남기지 않습니다. 하루 한도가 차면 알려 드리고 폰 눈은 그대로 봅니다. 밤이나 어두운 곳에서는 가로등, 간판, 차 불빛, 신호등 색처럼 불빛과 그 방향, 밝은 길과 어두운 곳을 먼저 말하고, 어두워 알 수 없는 것은 지어내지 않습니다. 2.516.9부터 모드가 덜 바뀌고 덜 말합니다. 차에 타시면 드라이빙모드를 붙들어, 신호나 막힘으로 서도 바꾸지 않습니다. 차에서 내려 20초쯤 걸으시거나, 차 여정이 도착으로 끝나거나, 차 안에서 2분 넘게 서 있을 때만 바꿉니다. 걷다가 멈추시거나 다시 걸으실 때도 그 상태가 8초쯤, 상세모드는 10초쯤 이어져야 바꿉니다. 모드가 저절로 바뀔 때는 어떤 때도 이름을 말씀드리지 않고 높은 띵 소리 하나만 냅니다. 건물 안이나 땅속에서 위치가 튀어도 차로 잘못 보지 않도록, 위치가 정확할 때 빠르기가 4초 넘게 이어져야 드라이빙모드로 바꿉니다. 지금 어느 모드인지 궁금하시면 무슨 모드라고 물으십시오. 자동모드라고 하시면 다시 저절로 바꿉니다.",
            "보아드림 서비스란 — 영상통화의 새 이름(2.516.4)" to "길 찾기 탭의 영상통화가 보아드림 서비스로 이름이 바뀌었습니다. 보아드림은 협회가 앞을 보지 못하는 분의 눈이 되어 드리는 영상 해설 서비스의 이름입니다. 폰 카메라로 지금 앞을 비추시면 화면 너머의 사람이 보고 말로 알려 드립니다. 부르실 수 있는 분은 세 갈래입니다. 가족·지인은 언제든 부르실 수 있습니다. 보아드림 자원봉사자는 협회 교육을 마친 분들로, 받을 수 있다고 해 두신 때에만 받습니다. 보아드림 통역사는 협회가 길러 낸 현장영상해설사로, 화면을 보며 안전하게 해설하도록 훈련받은 분들입니다. 말로 하기에서 보아드림 불러 줘, 도와줘, 해설사 요청해 줘라고 하셔도 되고, 예전처럼 영상통화라고 하셔도 됩니다. 보아드림 자원봉사자와 통역사는 길을 건너도 되는지, 차가 오는지 같은 안전 판단은 대신하지 않고 보이는 것을 그대로 알려 드립니다. 건널지는 신호 소리와 둘레 소리를 함께 들으시고 직접 정하셔야 합니다.",
            "번역과 통역 — 외국말로 옮기기, 외국 사람과 이야기하기(2.516.9 85개 나라 말)" to "번역은 이렇게 말씀하십시오. 화장실이 어디예요를 영어로 번역해 줘, 감사합니다 일본어로 뭐라고 해. 길눈은 다른 안내 말 없이 옮긴 말만 그 나라 목소리로 크게 말합니다. 다시 말해 줘라고 하시면 5분 안에는 다시 들려 드립니다. 카메라 눈이 외국 글을 읽어 드린 뒤 방금 읽은 거 번역해 줘라고 하시면 우리말로 옮깁니다. 쓸 수 있는 말은 영어, 일본어, 중국어, 스페인어, 프랑스어, 독일어, 러시아어, 베트남어, 태국어, 인도네시아어, 아랍어, 이탈리아어, 포르투갈어, 몽골어, 필리핀어, 힌디어, 터키어입니다. 그 나라 목소리가 폰에 없으면 폰 설정의 텍스트 음성 변환에서 그 언어를 내려받으셔야 바르게 읽힙니다. 통역은 통역해 줘, 또는 영어 통역 시작이라고 말씀하십시오. 폰을 상대와 사이에 두시면, 상대가 말할 때마다 한 마디씩 우리말로 옮겨 길눈 목소리로 말씀드리고, 우리말로 말씀하시면 상대의 말로 옮겨 그 나라 목소리로 크게 말합니다. 길눈이 말하는 동안 들린 소리는 옮기지 않습니다. 한 분이 한 마디 하시면 길눈이 알아듣고 보낼 때 통역에만 쓰는 낮고 부드러운 한 음이 한 번 납니다. 통역 중에는 말로 하기 명령이 끼어들지 않고, 띵이나 딩동 같은 다른 소리도 나지 않습니다. 위험, 길 벗어남, 도착, 내리기 알림 소리만 그대로 납니다. 통역 중에는 하이 길눈 부르기가 쉬고, 마치시려면 우리말로 통역 끝이라고 말씀하십시오. 통역 그만, 통역 멈춰, 그만, 끝내라고 하셔도 마칩니다. 그래도 끝나지 않으면 길 찾기 탭의 하던 일 멈추기를 누르십시오. 3분 동안 말이 없어도 마칩니다. 말소리는 협회 서버를 거쳐 재민에게 한 번 보내 옮기고, 남기지 않습니다. 2.516.9부터 번역이라는 말 없이도 됩니다. 내가 누구야를 영어로 해 봐, 나는 고기를 먹고 싶어요 프랑스 말로 해 봐, 감사합니다 불어로 뭐라고 해처럼 말씀하십시오. 해 봐, 해 줘, 말해 줘, 바꿔 줘, 옮겨 줘, 알려 줘 모두 알아듣습니다. 나라 말 이름은 프랑스어, 프랑스 말, 불어처럼 어로 끝나는 이름, 말로 끝나는 이름, 줄임말 모두 알아듣고 띄어 말씀하셔도 됩니다. 옮긴 뒤 2분 안에 프랑스 말로처럼 말 이름만 하시면 방금 옮기려던 말을 그 말로 다시 옮깁니다. 이 말 중국어로 바꿔 줘라고 하셔도 방금 옮긴 말을 옮깁니다. 옮길 말 없이 말 이름만 하시면 무엇을 옮길지 여쭙고, 30초 안에 하시는 말을 옮깁니다. 영어로 된 간판 읽어 줘처럼 읽기나 길 찾기 말씀은 번역으로 받지 않습니다. 옮길 수 있는 말은 우리말 밖 85개 나라 말입니다. 영어, 일본어, 중국어, 대만어, 광둥어, 스페인어, 프랑스어, 독일어, 러시아어, 베트남어, 태국어, 인도네시아어, 아랍어, 이탈리아어, 포르투갈어, 브라질어, 몽골어, 필리핀어, 힌디어, 터키어, 우즈베크어, 캄보디아어, 네팔어, 미얀마어, 카자흐어, 말레이어, 우르두어, 라오스어, 벵골어, 싱할라어, 타밀어, 텔루구어, 마라티어, 구자라트어, 펀자브어, 칸나다어, 말라얄람어, 페르시아어, 파슈토어, 히브리어, 그리스어, 네덜란드어, 스웨덴어, 노르웨이어, 덴마크어, 핀란드어, 아이슬란드어, 폴란드어, 체코어, 슬로바키아어, 헝가리어, 루마니아어, 불가리아어, 우크라이나어, 벨라루스어, 크로아티아어, 세르비아어, 보스니아어, 슬로베니아어, 마케도니아어, 알바니아어, 리투아니아어, 라트비아어, 에스토니아어, 카탈루냐어, 바스크어, 갈리시아어, 아일랜드어, 웨일스어, 조지아어, 아르메니아어, 아제르바이잔어, 키르기스어, 타지크어, 투르크멘어, 암하라어, 스와힐리어, 소말리어, 하우사어, 요루바어, 줄루어, 아프리칸스어, 자바어, 라틴어, 에스페란토어. 그 나라 목소리가 폰에 있으면 그 목소리로 읽어 드립니다. 목소리가 없는 말은 폰에 목소리가 없어 소리로 읽어 드리지 못한다고 말씀드리고, 옮긴 글을 화면에 크게 띄워 상대분께 보여 드릴 수 있게 합니다. 안드로이드는 설정의 텍스트 음성 변환(TTS)에서 그 나라 목소리를 내려받으시면 읽어 드릴 수 있게 됩니다. 영어, 중국어, 일본어, 스페인어, 프랑스어, 러시아어, 아랍어, 베트남어, 태국어처럼 57개 나라 말은 협회 서버의 원어민 목소리로 읽어 드리므로, 폰에 그 나라 목소리가 없어도 소리로 들으실 수 있습니다. 인터넷이 안 될 때는 폰 목소리로 읽습니다. 몽골어, 미얀마어, 캄보디아어처럼 서버 목소리가 없는 말은 폰 목소리가 있어야 읽어 드립니다. 길눈이 낸 외국말 소리를 마이크가 다시 들어도 상대 말로 잘못 알지 않도록, 길눈이 방금 낸 말과 같거나 비슷한 소리와 소리를 낸 직후의 아주 짧은 소리는 읽지 않습니다(2.516.12). 2.516.17부터는 통역 중에 길눈아 하고 부르신 뒤 말씀하셔도 그 말을 상대의 말로 옮겨 크게 말합니다. 부르지 않고 그냥 말씀하셔도 됩니다. 통역 중에는 곳 찾기나 말벗으로는 넘어가지 않습니다.",
            "가실 곳을 조금 다르게 말씀하셔도 — 즐겨찾기·다녀온 곳에서 찾기(2.516.4)" to "가자고 하실 때 즐겨찾기에 담은 곳과 길눈으로 다녀오신 곳 30곳을 먼저 살핍니다. 이름을 한두 글자 다르게 말씀하시거나, 즐겨찾기 이름의 일부만 말씀하셔도 그곳을 찾아 그곳이 맞는지 여쭙니다. 아니라고 하시고 같은 이름을 다시 말씀하시면 말씀하신 이름 그대로 새로 찾습니다. 교차로, 사거리, 정류장, 입구 같은 이름은 말씀에 그 말이 있을 때만 고릅니다.",
            "길을 말로 고르기 — 거쳐서, 다니던 길로, 고속도로로(2.516.4)" to "차로 가실 때 지날 곳을 말로 고르실 수 있습니다. 양재 거쳐서 수원역 가자처럼 거쳐서, 지나서, 경유해서, 들러서라고 하시면 그곳을 지나는 길로 안내하고, 그곳 가까이 지나면 다음부터는 목적지로 바로 가는 길을 잡습니다. 올림픽대로 타고 잠실역 가자처럼 길 이름을 말씀하셔도 그 길을 지나도록 잡습니다. 다니던 길로 집 가자라고 하시면 지난번 그곳으로 차를 타고 2킬로미터 넘게 가셨던 길의 한가운데를 거쳐 가도록 잡습니다. 아직 다니신 길이 없으면 그렇다고 알려 드리고, 이번에 가신 길을 담아 둡니다. 고속도로로라고만 하시면 가장 빠른 길로 안내합니다. 이런 말은 곳 이름으로 찾지 않으므로, 고속도로로 대전 현충원 가자라고 하셔도 대전 현충원을 찾습니다.",
            "무엇으로 가실지 — 자가용·택시도 바로(2.516.4)" to "먼 곳을 가자고 하시면 길눈이 무엇으로 가실지 여쭙고 기차, 고속버스, 시외버스, 비행기 같은 보기를 들려 드립니다. 2.516.4부터는 보기에 자가용과 택시도 있습니다. 차로, 차로 가자, 자가용으로, 차 탔어, 운전해서라고 하시면 번호를 고르지 않으셔도 그곳까지 바로 차 안 안내를 시작합니다. 보기에 없는 말을 하시면 고르기를 닫고 보통 말로 알아듣습니다. 예매는 예매하자고 말씀하실 때만 합니다. 새 목적지를 정하시면 하던 안내의 옛 목적지는 끝내므로, 차 탔어라고 하셔도 옛 곳으로 가지 않습니다.",
            "목적지 바꾸기(2.516.4)" to "곳을 찾은 뒤 다른 이름을 넣어 가자고 하시면(대전을 찾은 뒤 대전 현충원까지 가자처럼) 앞에 찾은 곳으로 가지 않고 새로 찾습니다.",
            "비상 — 119에 바로 전화하기(2.516.4)" to "위급할 때 119 불러 줘, 구급차 불러 줘, 비상, 비상 상황, 위급해, 응급, 위험해, 살려 줘, 다쳤어라고 말씀하시면 길눈이 곧바로 119에 전화할까요라고 여쭙니다. 네라고 하시면 119가 적힌 전화 화면이 열리니, 화면 아래쪽 통화 단추를 두 번 누르십시오. 안드로이드는 앱이 긴급 번호를 대신 걸지 못하게 되어 있습니다. 가족이나 현장영상해설사를 부르시려면 도와줘라고 말씀하십시오. 119 불러 줘, 구급차 불러 줘, 살려 줘는 길눈이 다른 것을 여쭙는 중에도 바로 받습니다. 119 부르지 마, 구급차 필요 없어라고 하시면 걸지 않습니다. 응급실 어디야라고 하시면 전화를 여쭙지 않고 5킬로미터 안의 진짜 응급실을 가까운 차례로 찾아 드립니다. 비상구, 비상계단, 응급실, 안전비상벨처럼 곳을 찾는 말은 비상으로 받지 않고 길을 찾습니다.",
            "말하는 중에 부르셔도 — 하던 말을 멈추고 귀를 비움(2.516.4)" to "길눈이 말하는 중에 하이, 헤이, 길눈 같은 부름 앞소리가 들리면 하던 말을 바로 멈춰 길눈 목소리에 부름이 묻히지 않게 합니다. 1.5초 안에 부름이 맞으면 딩동 소리를 내고 명령을 듣습니다. 부름이 아니었으면 멈춘 말을 처음부터 다시 말씀드립니다. 길눈이 제 입으로 길눈이나 하이를 말할 때는 멈추지 않습니다. 같은 일은 3초에 한 번까지만 합니다.",
            "하이 길눈 대답을 빠르게 — 앞소리만 들려도 바로(2.516.3)" to "하이 길눈을 부르셨는데 받아쓰기가 끝까지 알아듣지 못하고 하이기, 하이길처럼 앞소리만 들릴 때가 많았습니다. 2.516.3부터는 말머리에 이런 앞소리가 들리고 0.5초 동안 말이 더 이어지지 않으면, 말이 끝나기를 기다리지 않고 바로 딩동 소리를 내고 명령을 듣습니다. 그래서 대답이 빨라지고 놓치는 일이 줄어듭니다. 길눈은 부르신 때부터 알아들은 때까지 걸린 시간을 매번 기록해, 협회가 반응 속도를 숫자로 살핍니다. 더 빠르게 하려고 길눈 전용 부름말 감지기를 기르고 있습니다. 설정 탭의 부름말 녹음에서 하이 길눈과 길눈아를 녹음해 주시면 감지기를 기르는 데 쓰입니다. 부름말 녹음의 보내기를 누르시면 이제 메일 창을 거치지 않고 협회 서버로 곧바로 보냅니다. 다 보내면 보냈다고 말씀드립니다. 인터넷이 안 되어 못 보내면 그때만 메일 창을 엽니다. 2.516.9부터는 받아쓰기가 말을 끝맺은 뒤에 하이길, 아이길, 하이길로, 아이길로, 아이클, 아이기처럼 앞소리만 남아도 부르신 것으로 받습니다. 들린 말 전체가 그 말 그대로일 때만 받으므로 아이들, 아이스박스, 아이 길로 가자 같은 둘레의 말에는 깨어나지 않습니다.",
            "하이 길눈 부르기 — 설정에서 켜기" to "설정 탭의 말로 하기 설정에 있는 「하이 길눈 부르기」를 켜시면, 길눈 화면이 켜져 있는 동안 하이 길눈이라고 부르시면 말로 하기 단추를 누른 것처럼 딩동 소리를 내고 명령을 듣습니다. 처음에는 꺼져 있습니다. 폰 안 받아쓰기로 들어 통신이 없어도 되고, 안드로이드 12 이상이면서 폰 안 받아쓰기가 있는 폰에서만 됩니다. 길눈이 말하는 동안, 말로 하기 중, 보아드림 통화 중에는 듣지 않습니다. 처음에는 길눈 화면이 켜져 있을 때만 듣고, 바로 아래 화면이 꺼져도 하이 길눈 듣기를 켜시면 화면이 꺼지거나 다른 앱을 쓰실 때도 알림 칸에 길눈이 떠 있는 동안 듣습니다. 안드로이드 12 이상에서 되고, 배터리를 조금 더 씁니다. 폰에 따라 듣기를 다시 열 때 작은 소리가 날 수 있습니다. 거슬리시면 끄시고 말로 하기 단추나 이어폰 단추 길게 누르기를 쓰십시오.",
            "도움말 찾기 — 낱말을 넣고 엔터" to "도움말 맨 위 찾기 칸에 찾고 싶은 낱말(예: 방송, 지하철, 문)을 넣고 엔터를 치시면 그 낱말이 든 도움말만 다섯 개씩 나오고 커서가 첫 결과로 갑니다. 아래의 더 보기와 이전 보기로 넘기시고, 찾기 지우기를 누르시면 도움말 전체로 돌아갑니다. 항목을 누르면 바로 아래에 내용이 펼쳐지고 다시 누르면 접힙니다.",
            "걷는 중 안내 — 하던 일 멈추기, 걸음 수, 건널목, 문 찾기" to "길 찾기 첫 화면 맨 위에는 하던 일 멈추기가 늘 있습니다. 무엇을 하고 있든 누르시면 길 안내, 문 찾기, 신호기 찾기 같은 모든 일을 멈추고 목적지 적는 칸으로 갑니다. 걸어서 가실 때 보폭을 재 두셨으면 걷는 동안 말씀드리는 모든 거리를 걸음 수로 말씀드리고, 300미터가 넘으면 미터도 함께 말씀드립니다. 협회 서버가 아는 건널목, 계단, 다리, 지하도는 열다섯 미터쯤 앞에서 몇 걸음 앞에 건널목이 있다고 미리 알리고, 닿으면 건널목 앞입니다, 신호와 차 소리를 확인하신 뒤 건너십시오라고 한 번 더 말씀드립니다. 건널목이 가까워지면 음향신호기를 저절로 8초 살펴 울릴 수 있는 신호기가 있는지 알려 드립니다. 도착한 뒤 카메라 문 찾기는 안드로이드 길눈에서 아직 관리자 시험 중이라 나스 음악 열쇠를 넣은 폰에서만 켜집니다. 그 폰에서는 8초마다 지금 문을 찾고 있다고 알리고, 30초 안에 문을 찾지 못하면 바로 말씀드린 뒤 사진 읽어 주기나 보아드림 서비스를 권합니다. 다른 폰에서는 도착을 알린 뒤 문은 사진 읽어 주기나 보아드림 서비스로 찾아 주십시오. 사거리는 아직 서버 자료에 없어 따로 알리지 못합니다.",   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 문 찾기가 보이는 폰 바로잡음
            "안전 수칙 — 흰지팡이와 보폭" to "길눈은 혼자 걷기를 돕는 도구입니다. 단독보행을 하실 때는 반드시 흰지팡이를 짚어 주십시오. 길눈의 안내보다 흰지팡이와 주변 소리를 먼저 믿으십시오. 길눈을 처음 여시면 이 당부와 함께 보폭 재기 화면이 먼저 나옵니다. 걸음 수가 정확하려면 처음 한 번 보폭을 재셔야 하며, 급하실 때는 나중에 재기를 누르실 수 있습니다. 보폭을 재시기 전까지는 걸음 수 대신 미터로 안내합니다. 걷는 안내와 점지도 따라 걷기를 시작할 때마다 흰지팡이를 꼭 짚어 주십시오라고 한 번 말씀드립니다. 업데이트를 해도 재 두신 보폭은 그대로 남지만, 앱을 지웠다가 새로 까시면 다시 재셔야 합니다.",
            "탭 다섯" to "화면 아래에 길 찾기, 둘러보기, 음악·방송, 나눔, 설정 탭이 있고, 속 화면에서도 늘 보입니다. 속 화면이 열리면 커서가 그 화면 내용의 첫 줄로 갑니다. 속 화면에서는 맨 위의 뒤로 단추나 폰의 뒤로 동작으로 앞 화면에 갑니다. 뒤로 단추는 내용 첫 줄에서 9시 방향으로 쓸어 올라가면 제목 다음에 닿습니다. 첫 화면에서 뒤로 하시면 여기가 첫 화면이라고 알려 드리고 앱 밖으로 나가지 않습니다. 같은 탭을 한 번 더 누르시면 그 탭의 첫 화면으로 갑니다.",
            "지금 내 자리 듣기" to "길 찾기 탭에서 아무 여정이 없을 때 차 부르기 아래에 있고, 여정 중에는 여정 다른 할 일 펼치기 안에 있습니다. 지금 계신 곳의 도로명 주소와 가까운 지하철 출구나 건물을 거리와 시계 방향과 함께, 위성 오차, 국가지점번호, 날씨를 말씀드립니다. 출구는 호선 없이 「오금역 1번 출구」처럼 번호만 말씀드리고, 가까운 두 출구가 위성 오차 안에 있으면 「1번 출구와 2번 출구 사이, 1번 출구 쪽」처럼 둘 다 말씀드립니다. 150미터 안에 버스정류장이 있으면 정류장 이름과 정류장 번호(한 자씩), 시계 방향과 거리도 말씀드립니다. 콜을 부르실 때 기사님께 알려 드리기 좋습니다. 12초 안에 다 받지 못하면 받은 것만 말씀드립니다. 말로 하기에서 여기가 어디야, 지금 어디야, 내 자리라고 하셔도 됩니다. 점지도를 따라 걷는 중에 지금 어디야라고 하시면 점지도에서 남은 거리를 말씀드립니다. 무엇을 말할지는 설정 탭의 폰 펼치기 안, 현 위치정보 말할 내용에서 고르십니다.",
            "콜 부를 때 타는 곳 알려 드리기" to "차 부르기로 콜에 거실 때 상담원께 말씀하실 것에 타는 곳을 넣어 드립니다. 가까운 지하철 출구(두 출구 사이면 둘 다)와 버스정류장 이름, 정류장 번호입니다. 배차되었다고 답하시면 기사님이 전화하실 때 알려 드릴 타는 곳을 한 번 더 읽어 드립니다. 정류장 번호가 있으면 기사님이 지도에서 바로 찾으실 수 있습니다.",
            "화면이 꺼져도" to "길눈을 켜면 알림 칸에 길눈이 떠 있습니다. 화면이 꺼지거나 다른 앱을 쓰셔도 길눈이 위치를 이어 봅니다. 위성이 6초 넘게 끊기거나 흐리면 걸음 수와 보폭, 방향으로 자리를 이어 셉니다. 폰을 껐다 켜신 뒤에는 길눈을 한 번 열어 주십시오. 그때부터 알림 칸에 길눈이 떠서 화면이 꺼져도 안내가 이어집니다. 아이폰 길눈과 같은 방식입니다. 듣기 예약·일정·정기 호출 알람은 폰을 켤 때 길눈이 스스로 다시 걸어 두므로 따로 열지 않으셔도 울립니다.",
            "바로가기 — 앱 아이콘을 길게 눌러 말로 하기" to "폰 첫 화면에서 길눈 아이콘을 길게 누르시면 말로 하기와 지금 내 자리 듣기 바로가기가 나옵니다. 말로 하기를 고르시면 길눈이 열리자마자 딩동 소리를 내고 명령을 듣고, 지금 내 자리 듣기를 고르시면 곧바로 자리를 말씀드립니다. 바로가기를 길게 눌러 첫 화면에 따로 놓아 두실 수도 있습니다.",
            "기기 설정 — 음향신호기, 이어폰 단추, 워치, 리모컨" to "설정 탭의 기기 설정에 기기에 관한 것을 한곳에 모았습니다. 음향신호기 자동 울리기, 안내 중 이어폰 단추 받기, 주변 신호기 살피기, 음향신호기 찾기, 리모컨 배우기가 있고, 맨 아래에서 갤럭시 워치 번호를 들으실 수 있습니다.",
            "말 자르고 새로 말하기" to "설정 탭의 말하기 설정에 있습니다. 처음에는 꺼져 있습니다. 켜시면 길눈이 말하는 중에 새 안내가 생겼을 때 하던 말을 끊고 새 안내부터 말씀드립니다. 끄시면 하던 말을 다 마친 뒤에 새 안내가 나옵니다. 경고는 끊지 않습니다.",
            "날씨 듣기" to "지금 내 자리 듣기를 누르시면 자리 말 끝에 날씨와 미세먼지를 한 마디 붙여 드립니다. 앱을 켜시면 자리가 잡힌 뒤 날씨를 한 번 알려 드립니다. 말로 하기에서 날씨 어때, 미세먼지 어때라고 하셔도 됩니다. 지금 날씨는 기상청 자료(초단기 실황)로 알려 드리고, 기상청이 잠시 답하지 않으면 오픈메테오로 대신합니다. 미세먼지와 며칠 뒤 예보는 오픈메테오에서 받습니다. 10분 안에는 다시 묻지 않습니다.",
            "주소로 목적지 말하기" to "동호로 7길 14처럼 도로명 주소로 말씀하시면 그 주소로 안내하고, 목적지 이름도 주소로 불러 드립니다. 그 건물 안에 있는 가게 이름으로 바꿔 부르지 않습니다. 신당동 432처럼 지번으로 말씀하셔도 됩니다.",
            "말로 역 찾기 — 줄인 이름과 출구 번호" to "말로 하기에서 역으로 가실 때는 약수역 5번 출구로 가자처럼 말씀하시면 됩니다. 제기역처럼 줄여 부르시거나 제기 전철역, 제기 지하철역이라고 하셔도 지하철역 목록에서 바른 이름인 제기동역을 찾아 드립니다. 받아쓰기가 번호를 오 번, 이번처럼 글자로 적어도 5번, 2번으로 알아듣습니다. 말씀하신 번호의 출구가 없으면 그 역의 가까운 다른 출구를 몇 번 출구로 안내해 드릴까요 하고 여쭙니다. 안드로이드 13 이상 폰에서는 명령을 들을 때 지금 계신 곳 가까운 역 이름과 즐겨찾기 이름을 받아쓰기에 미리 알려 두어 잘못 적는 일을 줄입니다.",
            "화면 안 꺼지게는 왜 없습니까" to "웹 길눈에는 걷는 동안 화면 안 꺼지게가 있었습니다. 웹은 화면이 꺼지면 안내가 멈추었기 때문입니다. 앱 길눈은 화면이 꺼지고 잠겨도, 주머니에 넣어도 알림 칸의 길눈이 안내를 이어 가므로 이 단추가 필요 없습니다. 길 안내나 따라 걷기 중에는 화면이 꺼져도 폰이 잠들지 않게 붙듭니다. 화면을 켜 두면 배터리만 닳습니다.",
            "음악을 들으며 쓰기" to "다른 앱에서 음악이나 라디오를 틀어 두셔도 됩니다. 길눈이 말할 때만 그 소리가 잠시 작아졌다가, 말이 끝나면 되돌아옵니다. 길눈에서 튼 음악과 방송은 방송 들으며 길눈 쓰기 도움말을 보십시오.",
            "통신이 끊겼을 때" to "통신이 끊겨도 위치와 말소리는 그대로 돕니다. 협회 서버에 물을 때 끊기면 잠깐 쉬었다가 두 번 더 해 봅니다. 기록은 폰에 쌓아 두었다가 통신이 연결되면 보냅니다.",
            "저절로 저장" to "길눈은 여정이 바뀔 때마다 여정을 폰에 저장하고, 기록은 1분마다와 앱이 뒤로 갈 때 폰에 저장합니다. 갑자기 전원이 꺼져도 다시 켜면 이어집니다.",
            "말소리" to "설정 탭의 말하기 설정 맨 위에서 길눈 말소리를 켜고 끌 수 있습니다. 끄시면 길눈 말 대신 톡백으로 한 번만 알려 드리고, 경고는 부저 소리와 진동으로 알려 드립니다. 카메라 눈이 본 것과 예매에서 여쭙는 말도 톡백으로 들립니다. 말 빠르기는 다섯 칸에서 고르십니다.",
            "내 보폭 재기" to "설정 탭에서 엽니다. 혼자 걸을 때와 동반자와 걸을 때를 따로 재 두실 수 있고, 재는 쪽 단추를 누를 때마다 바뀌며 그 보폭을 씁니다. 잴 거리를 미터로 적고 보폭 재기 시작을 누른 뒤 평소대로 걸으시고, 다 걸었습니다를 누르시면 보폭을 셈해 폰이 기억하고 협회 서버에도 남깁니다. 시작을 누르신 뒤 처음 15초 동안 폰이 그 전에 걸은 걸음을 한꺼번에 보내 걸음이 갑자기 크게 늘면 그만큼은 저절로 뺍니다. 점지도를 따라 걸을 때 걸음 수와 위성이 끊겼을 때의 이어 셈에 쓰입니다. 줄자가 없으시면 서울 지하철 1호선부터 8호선의 안전문이 있는 승강장에서 재실 수 있습니다. 지하철 승강장에서 재기를 누르시고, 4 다시 2번 문에서 6 다시 2번 문까지처럼 같은 뒷번호 문에서 두 칸을 걸으시면 40미터입니다. 안전문에 바짝 붙지 마시고 열차가 드나들지 않을 때 걸으십시오. 보폭이 45센티미터보다 짧게 나오면 거리를 다시 확인하시도록 알려 드립니다. 전에 재 두신 보폭은 혼자 걸을 때 보폭으로 옮겨 둡니다.",
            "새로고침" to "설정 탭에 하나 있습니다. 위치와 걸음을 다시 열고, 쌓인 기록을 나스로 보내고, 지금 판번호를 말씀드립니다.",
            "알림장 — 새 판 인사와 바뀐 것" to "길눈을 껐다가 켜시면 새 판 소식이 있을 때 첫 화면이 알림장으로 열립니다. 알림장은 제목, 인사, 바뀐 것을 한 줄에 하나씩 차례로 읽어 드립니다. 새 판이 나왔는데 아직 업데이트하지 않으셨으면 제목이 「길눈 새 판 ○○이 나왔습니다」이고, 아래에 업데이트 단추와 「나중에 — 앱으로 들어가기」 단추가 있습니다. 업데이트를 누르면 새 판을 받아 설치 화면을 엽니다. 나중에나 뒤로 단추를 누르시면 다음에 켜실 때 다시 알려 드립니다. 업데이트하고 처음 켜시면 「이번 판에서 바뀐 것」을 한 번 보여 드리고, 시작하기를 누르시면 앱으로 들어갑니다. 앱을 쓰고 계시거나 닫혀 있을 때 새 판이 나오면 지금처럼 폰 맨 윗줄 알림으로 알려 드립니다. 설정 업데이트 단추 아래의 「알림장 다시 보기」를 누르시면 언제든 다시 들으실 수 있습니다.",   // 261216-AJ1 새방클
            "오래된 판을 쓰고 계실 때" to "새 판보다 열 판 넘게 뒤처진 판을 쓰고 계시면, 길눈을 켜실 때 하루 한 번 오래된 판이라고 말로 알려 드립니다. 업데이트하시면 그동안 고친 것이 들어갑니다. 설정의 업데이트 단추나 길 찾기 첫 화면 맨 위의 새 판 줄을 누르시면 새 판을 받습니다. 플레이 스토어에서 받으신 길눈은 플레이 스토어가 업데이트하므로 이 알림이 나오지 않습니다.",
            "업데이트 — 새 판 받기" to "길눈은 켤 때와 하루 두 번쯤 협회 서버에 새 판이 나왔는지 스스로 물어봅니다. 새 판이 있으면 폰 알림으로 길눈 새 판이 나왔습니다, 두드리면 업데이트합니다라고 알려 드리고, 길 찾기 첫 화면 맨 위에도 같은 말과 단추를 한 줄로 띄웁니다. 알림이나 그 줄을 두드리시면 길눈이 새 판을 스스로 받아 설치 화면을 엽니다. 설치를 한 번 눌러 주시면 됩니다. 처음 한 번은 이 출처 허용을 켜는 화면이 열리니 켜신 뒤 폰의 뒤로 동작으로 돌아오시면 이어서 업데이트합니다. 한 번 스스로 업데이트한 뒤로는 폰에 따라 설치를 누르지 않아도 깔립니다. 새 판으로 바뀌면 길눈이 새 판으로 바뀌었다고 알림을 드립니다. 설정 탭의 새로고침 바로 아래 업데이트 단추로 언제든 새 판이 있는지 살피실 수 있습니다. 쓰시던 설정, 보폭, 즐겨찾기는 그대로 남습니다.",
            "구글 시험 참가(테스터 되기)" to "길눈은 지금 구글 플레이 정식 출시 전 시험 중입니다. 구글은 시험 참가 화면에서 테스터 되기를 누른 분만 시험 참가자로 세어, 열두 분 넘게 14일을 채워야 정식 출시를 허락합니다. 협회 홈페이지의 앱 파일로 길눈을 까신 분은 테스터 되기를 거치지 않아 셈에 들지 않습니다. 그래서 홈페이지 파일로 깔린 길눈을 켜시면 길눈이 한 번 시험 참가에 동의하시는지 여쭙습니다. 네를 누르시면 구글의 시험 참가 화면이 열리니, 거기서 테스터 되기를 한 번 눌러 주십시오. 앱은 이미 깔려 있어 다시 깔지 않으셔도 됩니다. 폰의 플레이 스토어가 신청하신 구글 메일로 로그인되어 있어야 테스터 되기가 보입니다. 나중에를 누르시면 사흘 뒤에 한 번 더 여쭙고, 그 뒤로는 묻지 않습니다. 구글 플레이에서 길눈을 까신 분은 이미 테스터이시라 묻지 않습니다.",
            "기초 시험" to "설정 탭의 더 보기 안에 있습니다. 기초 시험 시작을 누르시면 30분 동안 1분마다 길눈이 위성 오차, 오늘 걸음, 통신 상태를 말씀드리고 나스에 남깁니다. 그동안 화면을 끄고 잠그고, 주머니에 넣고, 음악을 틀고, 비행기 모드로 통신을 끊고, 톡백을 켠 채로 해 보십시오. 1분마다 말하면 이어지고 있는 것입니다. 위치가 1분 넘게 들어오지 않으면 경고로 알려 드리고, 통신이 끊기거나 연결되면 알려 드립니다. 마치면 위치 받은 횟수, 길눈이 말한 횟수, 걸음, 통신 끊김 횟수를 말씀드립니다. 하나씩 듣기 펼치기에서는 허락 상태, 위성, 방향, 몸 센서, 걸음, 말소리를 하나씩 들어 보실 수 있고, 기록 보내기로 쌓인 기록을 바로 나스로 보내실 수 있습니다. 중간에 그만두시려면 기초 시험 중 — 그만하기를 누르십시오.",   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 기초 시험은 설정 탭 더 보기에만, 기록 보내기
            "판 기록" to "설정 탭의 더 보기 안에 있습니다. 판마다 무엇을 고쳤는지 적어 둡니다.",
            "말벗 견주기(관리자 시험)" to "관리자 시험입니다. 설정의 더 보기 안 관리자 시험 — 말벗 견주기에서 견주기 시작을 누르시면, 같은 질문 다섯 가지(현장영상해설이 뭐야, 길눈은 누가 만들었어, 비 오는 날 걸을 때 조심할 게 뭐야, 오늘 기분이 좀 우울해, 흰지팡이는 왜 짚어야 해)를 협회 서버 말벗에 차례로 묻고, 걸린 초와 대답을 적어 드립니다. 폰 안 인공지능 견주기는 아이폰 15 프로 이후 폰에서만 되어, 안드로이드에서는 서버 대답만 잽니다. 한 질문에 반 분쯤 걸릴 수 있습니다.",
            "말로 하기 — 부름말로 시작하기" to "말로 하기를 새로 꺼내실 때는 언제나 길눈아, 또는 하이 길눈으로 시작해 주십시오. 말을 시작할 때 길눈이라고만 하고 잠깐 쉬시거나, 길눈 지금 어디야처럼 곧바로 명령을 말씀하셔도 됩니다. 부름말 없이 들린 말은 명령으로 받지 않고 조용히 흘려보냅니다. 옆 사람과 나누는 말을 명령으로 알아듣고 하던 일을 바꿀지 거듭 여쭈는 일을 막으려는 것입니다. 길눈아 꺼, 하이 길눈 지금 어디야처럼 부름말과 명령을 한 번에 말씀하셔도 됩니다. 라디오나 음악이 나오는 중에 길눈아 꺼라고 하시면 되묻지 않고 끕니다. 길눈이 여쭌 것(차를 부를까요, 여기로 안내할까요, 어디로 바꿀까요 같은 물음)에는 그 대화가 끝날 때까지 부름말 없이 대답하시면 됩니다. 길눈이 묻지 않고 대답만 하고 마치거나, 여쭌 뒤 10초 동안 말씀이 없거나, 됐어, 고마워라고 하시면 대화가 끝납니다. 말로 하기 단추를 누르신 때는 단추가 곧 부름이므로 부름말 없이 바로 말씀하십시오. 부름말로 부르시려면 설정의 하이 길눈 부르기를 켜 두셔야 합니다. 길눈아는 말 가운데에서 부르셔도 됩니다. 음, 길눈아 지금 어디야처럼 앞에 다른 말이 붙어도 알아듣고, 길룬아, 기루나처럼 조금 다르게 들려도 받습니다. 다만 길눈이, 길눈은, 길눈을, 길눈에서처럼 토씨가 붙으면 부름이 아닙니다. 가시는 중에 다른 곳 이름을 말씀하시면 지금 어디로 가는 중인지 말씀드리고 바꿀까요를 한 번만 여쭙니다. 대답이 없으면 지금 길을 그대로 안내합니다. 같은 곳을 5분 안에 다시 말씀하시면 여쭙지 않고 지금 길을 그대로 안내하니, 정말 바꾸시려면 목적지 바꿔라고 말씀하십시오. 가시는 중에 말씀하신 곳을 찾지 못하면 찾지 못했다고 말씀드리고, 지금 가는 곳과 바꾸는 법을 함께 알려 드립니다. 신암동 남부 경로당처럼 동이나 시 이름이 붙은 곳을 찾지 못하면, 동이나 시 이름을 떼고 지금 계신 둘레에서 한 번 더 찾아 여쭙니다. 넵, 넹도 네로 알아듣고, 너처럼 한 글자 말은 곳 이름으로 찾지 않고 다시 여쭙니다.",   // 2.94.0 (261120-A82, 이사장님 승인 2026-11-20 「1」, 아이폰 2.129.0과 같음)
            "말로 하기 — 이어서 묻고 답하기" to "말로 하기에서 길눈이 여쭌 뒤와 말벗이 대답한 뒤에는 단추를 다시 누르지 않으셔도 딩동 소리 뒤 10초 동안 이어서 듣습니다. 다만 길 안내를 받으시거나 걷는 중, 카메라로 찾는 중에는 옆 사람 말을 잘못 듣지 않도록 말벗도 이어 듣지 않습니다. 날씨나 시각처럼 명령에 대답만 한 뒤에도 이어 듣지 않으니, 새 말은 길눈아로 시작해 주십시오. 듣는 동안 말씀하시면 계속 주고받고, 말씀이 없으면 조용히 닫힙니다. 다시 말씀하시려면 말로 하기 단추나 이어폰 단추를 길게 눌러 주십시오. 됐어, 고마워라고 하시면 그칩니다. 길 안내나 음악처럼 길눈이 아는 명령이 아니고 곳 이름도 아닌 질문(현장영상해설이 뭐야, 오늘 기분이 좀 그래 같은 말)은 협회 리눅스 서버의 인공지능이 지금 계신 곳과 가시는 곳, 앞에 주고받은 말을 헤아려 대답합니다. 날씨, 버스 도착, 영업 여부처럼 실시간으로 알 수 없는 것은 지어내지 않고 모른다고 말씀드린 뒤 다른 기능을 권하며, 길을 건너도 되는지 같은 안전 판단은 대신하지 않습니다. 같은 말씀을 세 번 잇달아 하시면 다른 말로 여쭤 보시거나 보아드림 서비스를 권해 드립니다. 말씀을 다 들으면 땡 소리를 내고 대답을 찾습니다.",
            "마지막 스무 걸음과 볼거리" to "목적지 스무 미터 앞부터는 거리 대신 걸음 수로 좁혀, 곧 도착합니다, 다섯 걸음, 1시 방향처럼 말씀드리고 폰과 워치가 그쪽으로 떨립니다. 걸음 수가 두 걸음 넘게 줄거나 방향이 바뀔 때만, 4초에 한 번 넘지 않게 말합니다. 목적지 가까이에 자원봉사자가 남긴 볼거리(팽나무, 동상, 안내판 같은 것) 기록이 있으면 그 정확한 자리로 이끌고, 닿으면 팽나무 앞입니다, 오른손을 뻗으시면 줄기가 닿습니다처럼 남겨 둔 말을 들려 드립니다. 볼거리 기록이 있을 때는 더 가까이 가서 도착을 알립니다.",
            "걸을 수 있는 길로 이끌기" to "점지도가 없는 곳을 위성으로 걸어가실 때, 길눈은 목적지까지 곧은 방향을 말하지 않습니다. 사람은 미사일처럼 곧게 날아갈 수 없으니, 협회 서버의 걷기 길찾기로 사람이 다닐 수 있는 길을 받아 그 길의 다음 꺾는 곳으로 이끕니다. 길은 몇 시 방향입니다라는 말도 목적지 쪽이 아니라 지금 서 계신 길을 따라 15미터 앞 자리의 방향입니다. 길을 받기 전이나 통신이 막혀 받지 못할 때는 곧은 방향 대신 길을 찾고 있다고만 1분에 한 번 말씀드립니다. 길찾기 지도에 없는 산책로를 걸으시면 다시 길을 찾았다는 말을 되풀이하지 않고 조용히 다시 찾습니다. 목적지 20미터 안에서만 시 방향으로 좁혀 알려 드립니다.",
            "비슷한 곡 권하기" to "말로 하기에서 가수와 곡 이름으로 찾으셨는데 꼭 맞는 곡이 없으면, 나스 음악 가운데 이름이 비슷한 곡을 찾아 여쭙니다. 보기를 들면 이문세 첫사랑을 찾으시면, 이문세 노래 가운데 첫사랑은 없습니다, 비슷한 제목으로 옛사랑이 있습니다, 틀까요라고 여쭙고, 네라고 하시면 바로 틉니다. 아니라고 하시면 그만둡니다. 가수 이름을 조금 틀리게 말씀하셔도 비슷한 이름의 가수를 찾아 여쭙니다.",
            "음향신호기가 바로 울리지 않을 때" to "길눈은 음향신호기와 연결이 끊기면 몇 초 동안 스스로 여러 번 다시 연결합니다. 그래도 울리지 않으면 신호기 쪽으로 조금 더 다가가 신호기 울려 줘라고 말씀하십시오. 요청이 신호기에 간 것을 확인하면 받았습니다 또는 보냈습니다라고 하고, 확인하지 못하면 다시 해 보시라고 말합니다. 그래도 안 되면 리모컨을 쓰시거나, 신호와 차 소리를 확인하신 뒤 건너십시오.",
            "주변 신호기 살피기" to "길 찾기 탭의 그 밖에 펼치기와 설정 탭의 기기 설정에 주변 신호기 살피기가 있습니다. 말로 하기에서 주변에 신호기 있어, 신호기 살펴 줘, 블루투스 신호기 있나라고 하셔도 됩니다. 8초 동안 둘레를 살펴, 블루투스로 울릴 수 있는 음향신호기가 몇 대 있는지, 가장 가까운 것이 바로 앞인지 가까이인지 조금 떨어진 곳인지 알려 드리고, 보행신호 음성안내 장치가 있으면 그것도 알려 드립니다. 블루투스 신호기가 잡히지 않으면, 그 근처 신호기가 리모컨 전용이거나 신호기가 없을 수 있다고 알려 드립니다. 리모컨 전용 신호기는 폰이 스스로 알아낼 수 없어, 지자체 설치 자료와 자원봉사자 표시를 붙여 차례로 알려 드릴 예정입니다. 블루투스가 꺼져 있으면 켜 달라고 알려 드립니다.",
            "점지도 따라 걷기" to "길 찾기 탭의 점지도에 있습니다. 목적지를 정하고 걸어가기를 누르셨을 때 맞는 점지도가 있으면 점지도로 걸을지 먼저 여쭙니다. 누르시면 가까운 점지도를 다섯씩 보여 드립니다. 줄마다 길 이름, 길이, 여기서 얼마나 떨어졌는지, 표시 수, 그린 분을 말씀드립니다. 다섯 줄 아래의 더 보기로 다음 다섯을, 이전 보기로 앞의 다섯을 봅니다. 길을 누르시면 이 길 따라 걷기와 거꾸로 걷기(되돌아가기) 두 단추가 나옵니다. 지금 자리에서 가까운 끝에서 떠나는 쪽이 위에 있고 커서도 그 단추에 섭니다. 고르시면 길 찾기 첫 화면으로 돌아가고, 걷는 동안의 단추는 그 맨 위에 나옵니다.",
            "거꾸로 걷기(되돌아가기)" to "같은 점지도를 끝에서 처음으로 걷습니다. 9시 방향 꺾임은 3시 방향 꺾임으로, 오름턱은 내림턱으로, 계단과 건널목은 시작과 끝을 바꾸어 알려 드립니다. 목적지에 닿은 뒤에도 길 찾기 탭 맨 위의 되돌아가기 단추로 온 길을 그대로 되돌아가실 수 있습니다.",
            "점지도 따라 걷기 — 여기야로 자리 맞추기" to "점지도는 걸음 수와 몸 방향으로 셈하므로 걸을수록 조금씩 어긋날 수 있습니다. 계단, 점자블록 갈림, 횡단보도, 엘리베이터, 개찰구, 문처럼 지팡이나 손발로 만져서 아는 표시에 닿으시면 길눈아, 여기야라고 말씀해 주십시오. 여기 계단이야처럼 이름을 함께 말씀하시면 더 정확합니다. 길 찾기 탭의 여기야, 만진 표시로 자리 맞추기 단추를 누르셔도 같습니다. 길눈이 어느 표시로 맞췄는지 되말씀드리니, 만지신 것과 다르면 이름을 넣어 다시 말씀해 주십시오. 가까이에 표시가 여럿이면 번호로 여쭙니다. 1번처럼 대답하시면 됩니다. 맞춘 뒤에는 몇 걸음 곧게 걸어 주시면 몸 방향도 새로 잡습니다. 말씀이 없으면 길눈이 짐작으로 맞추지 않으며, 너무 먼 표시로는 맞추지 않고 그렇다고 알려 드립니다. 점지도에 그 표시가 그려져 있어야 쓸 수 있습니다. 찾을 때 쓸 수 있는 말은 여기야, 자리 맞추기, 어긋남입니다.",
            "점지도 따라 걷기 — 단추와 말" to "따라 걷는 동안 길 찾기 탭 맨 위에 지금 어디입니까가 있습니다. 누르시면 남은 거리, 위치 오차, 다음에 있는 꺾이는 곳이나 표시를 말씀드립니다. 문까지 안내 중에 문이 여럿이면 바로 아래에 다른 문으로가 나옵니다. 이어서 다음에 무엇이 있습니까, 여기 문제 있어요, 도움 청하기가 있고, 따라 걷기 다른 할 일 펼치기에 여기 걸렸어요, 탈것에서 내렸습니다, 지금 내 자리 듣기, 방금 한 말 다시 듣기, 이 길목은 어떻게 생겼습니까, 가까운 버스 정류장, 함께 시험, 그만 걷기가 차례로 있습니다. 점지도를 불러오는 동안에는 그만두기 단추가 나옵니다. 뒤로 가셔도 안내는 이어집니다.",
            "점지도 따라 걷기 — 걸음 바탕, 보폭 맞추기, 돌아섬" to "점지도 거리는 그린 분의 걸음 수에 그린 분의 보폭을 곱해 셉니다. 걷기를 시작할 때 그린 분 보폭과 내 보폭을 센티로 알려 드리고, 남은 걸음과 표시까지의 걸음은 내 보폭으로 맞춰 셉니다. 걸음 감지와 방향이 되는 동안에는 한 걸음마다 내 보폭만큼 점지도 위를 나아가고, 좌우 한 걸음(약 1미터) 벗어남도 걸음과 방향으로 잽니다. 위성은 몇 미터씩 흔들리므로, 걸음 셈과 10미터 넘게 어긋나는 일이 네 번 거듭될 때만 위성 자리로 바로잡습니다. 지상 갈림길 알림은 그대로 드립니다. 뒤로 돌아서서 걸으시면 돌아서셨습니다, 목적지는 6시라고 알려 드리고, 걸을수록 목적지까지 남은 걸음이 늘어납니다. 돌아서 걷는 동안에는 15초마다 한 번 더 알려 드립니다. 돌아서 걸으시는 동안에는 이미 지나온 표시를 다시 알려 드리지 않으니 지팡이로 살펴 주십시오. 다시 목적지 쪽으로 돌아서시면 알려 드리고, 앞으로 올 표시는 다시 알려 드립니다. 폰이 흔들려 한 걸음 안내를 할 수 없을 때는 그렇다고 알려 드리고, 위성으로 크게 벗어날 때만 15초마다 말씀드립니다. 폰을 가슴 앞에 세워 드시면 다시 한 걸음 안내로 돌아갔다고 알려 드립니다. 따라 걷는 동안 10초마다 자리와 들려 드린 말을 앱 기록에 남겨, 다음 시험 때 함께 살핍니다.",   // 2.35.0 (261010-A23, 이사장님 승인 2026-10-10)
            "점지도 따라 걷기 — 유턴, 막다른 길, 갈림길, 계단" to "자원봉사자가 자봉으로 남긴 새 표시를 이렇게 알려 드립니다. 유턴은 서른 걸음쯤 앞에서 직진 몇 걸음 뒤 3시 방향으로 유턴합니다라고 미리 말씀드리고, 그 자리에서는 지금 3시 방향으로 유턴하십시오, 약 스무 걸음 가시면 승강장 문 4-2입니다처럼 다음 표시까지의 걸음과 그곳 이름을 함께 말씀드립니다. 유턴하는 자리와 막다른 길 둘레에서 돌아서시는 것은 길대로 가시는 것이라 돌아섰다는 경고를 하지 않습니다. 막다른 길은 그 자리에서 여기는 막다른 길입니다, 앞으로 길이 없습니다, 멈추십시오라는 경고를 낮고 긴 부저 소리와 진동으로 알리고(처음 세 번은 말도 함께) 이어서 가실 쪽을 알려 드립니다. 점자블록이 갈라지는 곳은 갈림길입니다, 12시 방향, 3번 출구 쪽으로 직진하세요처럼 가실 쪽부터 짧게 말씀드립니다. 나머지 갈래는 갈림길 설명해 줘라고 물으시면 모두 읽어 드립니다. 계단은 오르는지 내리는지와 칸 수를 함께 말씀드립니다. 쉼터를 사이에 두고 이어진 계단은 내려가는 계단이 세 번 이어집니다, 16칸, 쉼터, 16칸, 쉼터, 13칸처럼, 짧은 계단은 3칸 내려가는 계단입니다처럼 말씀드립니다. 오르는지 내리는지 모르는 계단은 모른다고 솔직히 말씀드리니 지팡이로 확인하십시오. 자원봉사자가 확인이 필요하다고 남긴 표시에서는 이 표시는 아직 확인이 필요합니다, 지팡이로 먼저 확인하십시오를 덧붙입니다. 거꾸로 걸으실 때는 갈래 방향, 유턴 방향, 계단의 오르내림과 차례를 모두 거꾸로 바꿔 말씀드립니다.",   // 다음 판(261201, 이사장님 승인 2026-12-01 「1」)
            "지하철역 안 점지도 따라 걷기 — 문 번호, 엘리베이터, 에스컬레이터" to "자원봉사자가 지하철역 안을 그린 점지도는 출발 자리 이름으로 3호선 약수역 5번 출구에서 시작합니다라고 알려 드리고, 끝에서는 자원봉사자가 여기가 끝이라고 찍은 자리 이름으로 닿았다고 말씀드립니다. 역 안에서는 위성이 수십 미터씩 흔들려 위성은 쓰지 않고 걸음으로만 안내하며, 높이 센서도 열차 바람에 크게 흔들려 층을 가리는 데 쓰지 않습니다. 승강장을 걸으실 때는 지나는 승강장 문 번호를 승강장 문 4-1, 한 문 더 가시면 4-2입니다처럼 타실 문까지 남은 문 수와 함께 알려 드리고, 처음 한 번은 방면도 말씀드립니다. 타실 문에서는 여기가 타실 승강장 문 4-2입니다라고 말씀드립니다. 계단이나 에스컬레이터 끝 바로 뒤에 타실 문이 있으면 계단 끝입니다, 3시 방향으로 꺾어 다섯 걸음 가시면 승강장 문 4-2에서 승차합니다처럼 이어서 말씀드립니다. 에스컬레이터와 엘리베이터는 타는 곳에서 알려 드리고, 타고 가시는 동안은 걸음이 멈추므로 내리셔서 다시 걸으실 때 내리는 곳을 알려 드립니다. 엘리베이터는 내리실 층을 함께 말씀드립니다. 길눈은 역 안을 걷는 동안 둘레의 비콘 번호와 세기를 조용히 기록합니다. 이 기록은 협회가 역마다 기준점을 모으는 데만 쓰며, 실제 역에서 맞는지 시험하기 전에는 안내에 쓰지 않습니다.",
            "점지도 따라 걷기 — 낙상 주의, 길 폭, 되돌아가는 곳" to "자원봉사자가 점지도에 낙상 주의 구간을 남긴 길에서는, 구간 열 걸음쯤 앞에서 몇 걸음 앞부터 몇 걸음 동안 몇 시 쪽에 낙상 위험이 있다고 미리 알려 드립니다. 구간에 들어서면 한 번 더 알리고, 구간을 벗어나면 알려 드립니다. 구간 안에서 옆으로 벗어나시는 것은 길눈이 알 수 없으니 위험한 쪽을 지팡이로 살피며 천천히 걸으십시오. 길 폭이 바뀌는 곳은 몇 걸음 앞에서 길 폭이 좁아집니다, 넓어집니다처럼 알려 드립니다. 길이 뒤로 되돌아가는 곳은 미리 알리고, 그 자리에서 지금 뒤로 돌아서십시오라고 말씀드립니다. 이 자리에서 돌아서시는 것은 길대로 가시는 것이라 돌아섰다는 알림은 하지 않습니다.",   // 2.35.0 (261010-A23, 이사장님 승인 2026-10-10)
            "점지도 경고 말 길이 — 짧게, 보통, 자세히(2.516.18)" to "점지도에서 벗어나실 때의 말을 짧게 바꾸었습니다. 말이 길면 다 듣는 사이에 이미 몇 걸음을 더 가시기 때문입니다. 9시 두 걸음은 몸을 돌리지 말고 9시 쪽으로 두 걸음 옮기시라는 뜻입니다. 벗어난 쪽이 아니라 옮겨 가실 쪽을 말합니다. 길이는 세 가지입니다. 짧게는 늘 9시 두 걸음처럼 말합니다. 보통은 처음에 9시 방향 두 걸음이라고 하고 10미터쯤 걸으신 뒤부터 9시 두 걸음으로 줄입니다. 자세히는 어떻게 옮기실지 풀어서 말합니다. 처음에는 보통입니다. 꺾는 곳을 지나치시면 6시 8걸음, 그다음 3시처럼 말합니다. 뒤로 돌아 여덟 걸음 오신 뒤 3시 쪽이라는 뜻입니다. 길이 곧지 않은 곳에서는 옆으로 몇 걸음인지 셈할 수 없어 지어내지 않고 말하지 않습니다. 같은 말은 30초 안에 되풀이하지 않습니다. 걸음 수는 걸음과 몸의 방향으로 어림한 것이라 한두 걸음 다를 수 있으니 지팡이로 확인하십시오. 낙상 주의, 건널목, 막다른 길 같은 위험한 말은 줄이지 않습니다. 바꾸시려면 말 짧게 해, 말 보통으로 해, 경고 자세히 해라고 말씀하시거나, 설정 탭의 점지도와 걸음에서 점지도 경고 말 길이를 누르십시오. 자원봉사자가 남긴 목소리가 나오는 중에 벗어나시면 목소리를 잠깐 멈추고 짧은 말을 한 뒤 이어서 들려 드립니다. 위험한 말이 나올 때는 목소리를 그칩니다.",
            "점지도 가운데부터 걷기 — 계신 곳 이름 말하기(2.516.18)" to "점지도를 따라 걷기 시작하면 길눈이 모두 몇 미터 점지도인지 말씀드리고 계신 곳을 한 번 여쭙니다. 시작점에 계시면 그대로 걸으시면 됩니다. 길 가운데에 계시면 고산자로38길 갈림길이야처럼 계신 갈림길이나 곳 이름을 말씀하십시오. 모두 668미터 점지도입니다. 350미터 자리로 들어오셨습니다. 센터까지 318미터입니다처럼 알려 드리고 그 자리부터 안내합니다. 시작점까지 찾아가지 않으셔도 됩니다. 걷는 중에도 여기 고산자로38길이야라고 하시면 그 자리로 맞춥니다. 걸음으로 셈한 자리와 50미터 넘게 다르면 옮길지 먼저 여쭙니다. 같은 이름이 여러 곳이면 몇 미터 자리인지 번호로 들려 드립니다. 끝에 계시면 거꾸로라고 말씀하시면 반대쪽으로 갑니다. 이름을 모르시면 모르겠어라고 하시고 걸으시다가, 아는 갈림길이 나오면 말씀해 주십시오. 지금 어디쯤이야라고 물으시면 모두 몇 미터 가운데 몇 미터 자리인지 말씀드립니다. 자리는 위성이 아니라 말씀하신 이름과 걸음, 몸의 방향으로 셈합니다. 갈림길 이름이 아직 없는 점지도에서는 여쭙지 않고 시작점부터 안내합니다.",
            "점지도를 따라 걸을 때 자리 맞추기" to "점지도를 따라 걸으실 때 길눈은 위성이 아니라 걸음과 몸이 돈 모양으로 자리를 압니다. 출발 자리에서 서성이시는 걸음은 세지 않고, 걷기 시작하시면 세기 시작합니다. 꺾이는 곳을 도시면 그 자리로 저절로 맞추고 그분의 보폭도 다시 맞춥니다. 첫 꺾이는 곳까지는 자리가 많이 어긋날 수 있으니, 설정의 점지도와 걸음에서 보폭 재기를 먼저 해 두시면 더 잘 맞습니다. 자리에 자신이 없을 때는 딱 여기라고 하지 않고 이 둘레입니다라고 말씀드리니 지팡이로 찾아 주십시오. 계단이나 점자블록 갈림처럼 만져서 아는 곳에 닿으셨을 때 여기 계단이야처럼 말씀하시면 그 자리로 맞춥니다. 걷는 동안 3초에 한 번 고른 비프음이 납니다. 걷던 방향보다 9시 쪽으로 비켜나시면 띵띵, 3시 쪽으로 비켜나시면 땡땡 소리로 바뀌고, 두세 걸음쯤 비켜나시면 3시 방향 세 걸음처럼 몸을 돌리지 않고 옆으로 옮겨 돌아오는 길을 말씀드립니다. 길눈은 폰이 향한 쪽이 아니라 걷기 시작해 스물네 걸음 동안 걸으신 방향을 기준으로 봅니다. 폰이 주머니에서 뒤집히거나 꺼내 드셔도 방향이 바뀐 것으로 보지 않고, 폰이 움직였습니다, 길은 그대로 앞입니다, 하던 대로 곧게 걸으십시오라고 말씀드립니다. 꺾지 않을 곳에서 몸이 크게 돌면 꺾는 곳이 아닙니다, 도셨으면 9시 방향으로라고 말씀드립니다. 돌지 않으셨으면 그대로 곧게 걸으십시오. 꺾는 곳을 지나쳐 곧게 걸으시면 꺾는 곳을 지나치셨습니다, 6시 방향으로 돌아 열네 걸음 오신 뒤 9시 방향입니다처럼 돌아올 걸음과 방향을 말씀드립니다. 자리를 확신하지 못하면 자리를 다시 맞추고 있습니다를 한 번만 말씀드리고, 다시 맞으면 다시 점지도 위입니다라고 알려 드립니다. 걸음 수는 어림이라 몇 걸음쯤 다를 수 있으니 지팡이와 점자블록으로 함께 살펴 주십시오. 고른 비프음과 띵띵, 땡땡 소리는 설정의 걸을 때 확신음을 끄면 나지 않습니다. 정한 거리마다 제대로 가고 있다고 말씀드리며, 거리는 5미터, 10미터, 20미터 가운데 고르십니다. 폰은 가슴 주머니처럼 흔들리지 않는 곳에 넣어 주십시오. 걷는 중에 폰을 꺼내거나 주머니에서 넘어져도 다시 맞추지만, 그대로 두시면 훨씬 정확합니다. 10분 넘게 걷지 않으시면 안내를 스스로 마칩니다. 설정에서 말소리를 끄시면 경고 말까지 모두 꺼지고 진동만 남습니다.",
            "꺾이는 곳과 표시" to "꺾이는 곳은 서른 걸음 앞, 열한 걸음 앞, 그 자리에서 몇 시 방향으로 꺾는지 알려 드립니다. 계단, 건널목, 턱 같은 표시는 서른 걸음 앞, 일곱 미터 앞, 세 미터 앞에서 알려 드립니다. 건널목에서는 멈추시라고 경고하고, 다 건너시면 알려 드립니다. 길눈은 신호 색을 알지 못합니다. 걷기를 시작하면 첫 방향이 맞는지 확인해 드리고, 도셔야 할 쪽과 반대로 크게 도시면 곧바로 알려 드립니다.",
            "위성이 끊길 때 — 걸음으로 이어 셈" to "점지도의 바탕은 걸음입니다. 위성이 6초 넘게 끊기거나 흐리면 걸으신 걸음 수에 보폭을 곱해 점지도 위를 그만큼 나아가신 것으로 셉니다. 설정 탭에서 보폭을 재 두시면 걸음 수가 더 정확해집니다.",
            "화면을 만지시면 — 하던 말 멈추기와 이어서 하는 길 안내" to "길눈이 말하는 중에 화면을 만지시면 하던 말을 바로 멈춥니다. 그래도 기다리던 길 안내와 경고는 사라지지 않습니다. 길 안내는 톡백가 만지신 곳을 다 읽은 뒤에 이어서 말하고, 경고는 기다리지 않고 바로 말합니다. 이미 지나온 곳을 말하지 않도록, 조금 지난 안내나 길이 바뀌기 전의 안내는 말하지 않습니다. 같은 안내가 새로 오면 새것만 말합니다. 말벗 대답이나 소식처럼 길 안내가 아닌 말은 멈추면 다시 하지 않습니다. 기다리던 말까지 모두 거두시려면 그만이라고 하십시오. 그만은 말만 멈추고 길 안내는 계속합니다. 놓치신 말은 다시 말해 줘라고 하시면 됩니다. 걸으시는 동안 카메라 눈을 함께 켜 두셨으면 길 안내가 먼저입니다. 카메라가 앞 모습을 설명하는 중에 도십시오 같은 길 안내가 오면 설명을 끊고 길 안내부터 말합니다. 카메라가 본 위험은 끊지 않습니다.",
            "경고 부저 소리 — 무슨 경고야" to "걸으시는 중 위험한 일은 말 대신 부저 소리와 긴 진동으로 알려 드립니다. 낮은 소리 세 번은 낙상 주의, 높고 낮은 소리가 번갈아 나면 건널목, 낮은 소리가 길게 한 번 나면 막다른 길, 짧은 소리 두 번은 점지도에서 고칠 곳, 중간 소리 한 번은 길에서 벗어났거나 안내가 끊긴 것입니다. 소리마다 처음 세 번은 무슨 뜻인지 말을 붙여 드리고, 그 뒤로는 소리와 진동만 냅니다. 다만 어느 쪽으로 몇 걸음 옮기실지, 어느 쪽이 낙상 위험인지, 신호등이 있는 건널목인지처럼 움직이시는 데 꼭 필요한 것은 소리 뒤에 짧게 말로 드립니다. 무슨 일인지 들으시려면 길눈아, 무슨 경고야라고 하십시오. 길눈을 부르시거나 화면을 만지시면 부저도 바로 멈춥니다. 말소리를 꺼 두셔도 부저와 진동은 그대로 납니다. 버스가 들어온다, 여기서 내리십시오처럼 하실 일을 알리는 말은 부저로 바꾸지 않고 말로 드립니다.",
            "끌 수 없는 안전 안내" to "따라 걷기를 시작할 때 길눈은 보조 안내이니 지팡이와 주변 소리를 먼저 확인하시라고 말씀드립니다. 아직 확인 중인 점지도면 조심해서 걸으시라고 덧붙입니다. 폰이 멈췄다 깨어나 안내가 10초 넘게 끊기면 중간 소리 부저 한 번과 긴 진동으로 알려 드립니다. 말소리를 꺼 두셔도 톡백과 부저로 들립니다.",
            "도착" to "목적지 30미터쯤과 20미터 안에서 남은 거리를 알려 드리고, 닿으면 도착 소리와 함께 알려 드립니다. 길 찾기 탭 맨 위 첫 줄이 목적지에 닿았습니다, 되돌아가기 단추로 바뀝니다.",
            "몸 센서 — 걸음과 방향을 더 정확하게" to "길눈을 켜 두시는 동안 폰의 가속도계와 자이로를 1초에 50번 읽어 걸음과 방향을 잽니다. 자봉 앱이 점지도를 그릴 때와 같은 센서, 같은 셈법이라 그린 분의 걸음과 걸으시는 분의 걸음이 같은 자로 맞습니다. 안드로이드 폰의 걸음 센서는 걸음을 몇 초씩 몰아서 알려 주는 일이 많은데, 몸 센서가 발이 땅에 닿을 때마다 곧바로 세어 그 늦음을 메웁니다. 방향은 몸이 몇 도 돌았는지 자이로로 재고 나침반 쪽으로 천천히 맞추므로 쇠붙이나 건물 옆에서도 틀어지지 않습니다. 위성이 끊겨 걸음으로 자리를 이어 셀 때도 이 방향을 씁니다. 설정 탭 더 보기 안의 기초 시험에서 몸 센서 듣기로 몸 센서가 센 걸음과 방향을 들어 보실 수 있습니다. 따로 켜실 것은 없습니다.",
            "음향신호기 — 자동으로 잡기" to "건널목 앞에서 폰을 꺼내실 필요가 없습니다. 길눈이 켜져 있으면 화면이 꺼져 있어도 둘레의 블루투스 음향신호기를 늘 살핍니다. 신호기가 가까이 잡히면 위치 안내를 스스로 한 번 울리고, 그 앞에 4초 넘게 머무르시면 신호 안내를 한 번 울립니다. 같은 신호기에는 3분에 한 번만 보내며, 이때 길눈은 말하지 않고 짧게 진동만 합니다. 신호기가 요청을 거절하면 그 신호기에는 10분 동안 저절로 다시 보내지 않습니다. 손으로 울리기는 그대로 됩니다. 멀리서 신호기에 붙지 못했으면 3분을 기다리지 않고, 더 가까이 가셨을 때 다시 울립니다(한 신호기에 3분 안에 세 번까지). 신호기가 소리를 냅니다. 차나 버스로 시속 15킬로미터 넘게 지나실 때는 저절로 울리지 않습니다. 손으로 울리기는 언제나 됩니다. 보행신호 음성안내 장치가 있는 횡단보도 앞이면 5분에 한 번 알려 드립니다. 처음부터 켜져 있고, 설정 탭의 기기 설정에 있는 음향신호기 자동 울리기에서 끄실 수 있습니다. 폰의 블루투스와 근처 기기 허락이 있어야 합니다. 화면이 꺼져 있을 때는 공용 번호나 정해진 이름을 내보내는 신호기만 잡힙니다. 같은 신호기에 저절로 울리기가 세 번 거듭 붙지 못하면 그 신호기는 1시간 쉬고, 걸어서 50미터 넘게 옮기시면 바로 다시 살핍니다. 신호기에 가까워진 뒤에 붙어 실패를 줄였고, 자동차 디지털 키는 신호기로 잡지 않습니다. 손으로 울리기는 언제든 됩니다.",
            "음향신호기 — 손으로 울리기" to "길 찾기 탭의 그 밖에 펼치기 안에 음향신호기 울리기 — 신호 안내와 음향신호기 울리기 — 위치 안내가 있습니다. 누르시면 둘레를 2.5초 살펴 가장 가까운 신호기에 요청을 보내고, 신호기가 받았는지 말씀드립니다. 받으면 세 번, 안 되면 길게 진동합니다. 가까이에 블루투스 음향신호기가 없으면 그렇게 알려 드립니다. 리모컨으로만 울리는 신호기도 있습니다. 블루투스가 꺼져 있으면 블루투스 켜기 창을 열어 드리고, 허용을 누르시면 하시던 요청을 이어서 보냅니다. 근처 기기 허락이 없으면 그 자리에서 여쭙니다.",
            "말로 하기" to "길 찾기 탭 첫 화면의 지금 내 자리 듣기 바로 아래가 말로 하기 단추이고, 그 아래가 보아드림 서비스입니다(아이폰과 같은 차례). 누르시면 길눈이 딩동 소리를 내고 말씀을 기다립니다. 딩동 소리 뒤에 말씀하시면 되고, 다 들으면 땡 소리가 납니다. 이 소리는 말소리를 켜셨든 끄셨든 같습니다. 듣는 중에 다시 누르시면 그만둡니다. 듣는 동안에는 길눈이 하던 말을 멈추고 안내를 잠시 맡아 두었다가 말씀이 끝나면 이어서 드립니다. 위험 경고는 기다리지 않고 곧바로 부저 소리와 진동으로 알립니다. 못 들으면 땡 소리를 내고 한 번 더 듣습니다. 묻는 말에는 마이크를 한 번 저절로 엽니다. 처음 쓰실 때 마이크 허락을 여쭙니다. 받아쓰기는 폰의 구글 음성 인식을 씁니다.",
            // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 해설사 불러 줘 → 해설사 요청해 줘
            "말로 하기 — 할 수 있는 말" to "지금 어디야. 약수역 가자처럼 가실 곳. 나만의 길 시작, 여기 계단, 도착. 나만의 길에서 약국 가자. 가까운 점지도 찾아 줘. 점지도를 따라 걸을 때는 다음에 무엇, 다음 갈림길, 어디쯤이야, 그만 걷기, 도착하면 되돌아가자. 신호기 울려 줘, 신호 알려 줘, 신호기 찾아 줘. 도와줘, 보아드림 서비스, 해설사 요청해 줘, 또는 가족 이름과 화상통화. 날씨 어때. 몇 시야. 말 빠르게, 말 느리게. 말소리 꺼, 말소리 켜. 다시 말해. 그만. 하던 일 멈춰. 여정 끝. 새로고침. 걸어서 가자, 차로 가자, 지하철로 가자, 버스로 가자. 차에 탔어, 내렸어. 자세히 안내해, 간단히 안내해, 보통으로 안내해. 얼마나 걸려, 지금 가는 길. 도착했어. 즐겨찾기 목록, 즐겨찾기에 담아 줘. 점지도로, 위성으로. 점지도를 따라 걸을 때는 여기 문제 있어, 여기 걸렸어, 길목, 정류장, 다른 문. 길 기억해 줘. 되짚어 나가자. 말로 적은 나만의 길. 음성유도기 어디 있어. QR 찾아 줘. 글자 읽어 줘. 사람 있어. 빛 알려 줘. 바코드 읽어 줘. 무슨 색이야. 얼마짜리야. 이게 뭐야. 가리키는 거 읽어 줘. 근처 약국. 축제 알려 줘. 고장 이야기. 마실 가자. 사진 읽어 줘. 안면인식. 음악 틀어 줘, 트롯 틀어 줘, 또는 가수나 곡 이름. 다음 곡, 이전 곡. 무슨 곡이야. 이어서 틀어. 고장 노래 틀어 줘. 라디오 틀어 줘. KBS 1라디오 틀어 줘. TV 틀어 줘. 뉴스 들려줘. 장애 소식, 속보, 경제 뉴스. 기분이 꿀꿀해. 음악 꺼, 라디오 꺼. 목소리 바꿔. 호칭 바꿔. 현장영상해설 받고 싶어. 도움말이라고 하시면 이 말들을 읽어 드립니다. 모르는 말씀은 그렇다고 알려 드리고 기록해 두었다가 알아듣는 말을 키웁니다.",
            "호칭 — 길눈이 부르는 내 이름" to "길눈은 처음에 길손님이라고 부릅니다. 말로 하기에서 호칭 바꿔라고 하시고 불리고 싶은 이름을 말씀하시면 바뀝니다. 설정 탭의 말로 하기 설정에 있는 길눈이 부르는 내 호칭 칸에 적고 엔터나 호칭 저장을 누르셔도 됩니다. 칸을 비우고 저장하시면 다시 길손님으로 부릅니다.",
            "말로 하기 — 찾은 곳 알림(두 단계, 방향, 거리, 차 길, 근처 랜드마크, 장애인 편의시설)" to "서울맹학교 가자, 서대문구 북아현로 26-10처럼 주소나 이름으로 가실 곳을 찾으시면, 길눈이 두 번에 나누어 짧게 말씀드립니다. 먼저 네, 서울맹학교는 9시 방향 약 4킬로미터에 있습니다. 더 자세한 위치를 말씀드릴까요?라고 여쭙니다. 그곳까지 가는 점지도가 있으면 점지도가 있습니다를 함께 말씀드립니다. 예나 자세히라고 하시면 직선 거리, 차로 가는 거리와 지나는 큰길, 걸리는 시간, 근처 랜드마크를 말씀드립니다. 예를 들면 직선 5.1킬로미터. 차로 약 7.3킬로미터, 동호로, 소공로, 서소문로를 거쳐 약 26분. 바로 옆에 북아현동주민센터가 있습니다. 자주 가시는 곳이라 자세한 말이 필요 없으면 아니요라고 하십시오. 가자라고 하셨으면 곧바로 안내하고, 이름만 말씀하셨으면 여기로 안내할까요라고만 여쭙니다. 다른 곳이라고 하시면 다른 곳을 찾습니다. 시 방향은 지금 몸이 향한 쪽을 12시로 봅니다. 차 길은 곧은 거리가 500미터 넘을 때만 카카오 길찾기로 셈합니다. 근처 랜드마크는 찾은 곳 300미터 안에서 공공기관과 지하철역, 관광명소와 문화시설, 병원, 마트와 은행, 약국, 편의점 차례로 하나를 고르며, 식당과 카페, 같은 건물 안 가게는 고르지 않습니다. 찾은 곳이 한국사회보장정보원 장애인편의시설 자료에 있는 곳이면, 자세한 위치 끝에 이곳 장애인 편의시설로 유도·안내 설비, 승강기, 장애인 화장실, 출입구 경사로 등이 있습니다처럼 갖춰진 것을 말씀드립니다. 시각장애인께 쓸모 있는 것을 먼저 말씀드리고, 장애인 주차구역처럼 걷는 분께 덜 닿는 것은 뺍니다. 자료에 없는 곳이면 아무 말도 하지 않습니다. 이 자료는 받는 데 몇 초 걸려, 아주 빨리 예라고 하시면 이번에는 빠질 수 있고 도착 알림에서 말씀드립니다. 걸어서 도착하시면 도착 알림 끝에 이 랜드마크와 장애인 편의시설을 한 번 더 말씀드립니다. 그 건물이 공중화장실 공공자료에 있으면 장애인 칸이 남녀 모두 있는지와 여는 시간도 함께 말씀드립니다. 말씀하신 구나 군과 찾은 곳의 주소가 다르면 먼저 바로잡아 드립니다. 30미터 안이면 지금 계신 곳 바로 가까이에 있다고만 말씀드립니다. 길 찾기 화면의 검색 목록에도 시 방향과 거리가 함께 나옵니다.",   // 2.504.0 (261210-A108, 이사장님 승인 2026-12-10 「1」)
            "말로 하기 — 가실 곳 말하기" to "약수역 가자처럼 가실 곳을 말씀하시면 가까운 점지도 가운데 그곳으로 가는 길을 찾습니다. 점지도의 도착지나 이름이 맞으면 약수역까지 점지도를 따라 걸을까요라고 여쭙고, 출발지가 맞으면 거꾸로 걷는 되돌아가는 점지도로 여쭙니다. 시작점이 떨어져 있으면 몇 시 방향, 얼마나 떨어졌는지 함께 알려 드립니다. 네라고 하시면 곧바로 따라 걷기를 시작하고 길 찾기 첫 화면으로 돌아갑니다. 아니오라고 하시면 다음 길을 말씀드립니다. 이름으로 맞는 점지도가 없으면 나스에서 그곳을 찾아 몇 시 방향, 얼마나 떨어졌는지 알려 드리고, 끝이 그곳 가까이 닿는 점지도가 있으면 여쭙니다.",
            "말로 하기 — 이어폰 단추" to "걸으실 때는 한 손에 지팡이를 드시므로, 길눈 화면이 켜져 있으면 이어폰의 재생 단추를 길게, 0.6초 넘게 누르셔도 말로 하기가 열립니다. 짧게 누르시면 평소처럼 음악이 멈추고 다시 나옵니다. 점지도를 따라 걷거나 되짚어 나가거나 말로 적은 나만의 길을 걷는 동안에는 화면이 꺼져 있어도 재생 단추를 길게 누르시면 말로 하기가 열립니다.",
            "보아드림 서비스" to "길 찾기 탭 첫 화면의 말로 하기 바로 아래에 보아드림 서비스 단추가 있습니다. 세 갈래로 화상통화를 청하실 수 있습니다. 가족·지인은 고르신 한 분께만, 자원봉사자와 현장영상해설사는 지금 받으실 수 있는 모든 분께 신호가 갑니다. 먼저 한마디를 적어 두시면 받는 분 화면에 뜹니다. 가족·지인 명단과 내 이름은 설정 탭에서 다룹니다. 지금 계신 곳과, 점지도를 따라 걷는 중이면 그 길의 도착지도 함께 갑니다. 받으시면 누르지 않으셔도 뒤 카메라와 마이크가 켜지고 통화가 연결되며, 이어폰이 없으면 스피커로 들립니다. 가족·지인은 40초, 자원봉사자와 현장영상해설사는 1분 30초 동안 기다리며, 자원봉사자와 현장영상해설사는 30초쯤에 몇 분께 계속 요청 중인지 한 번 알려 드리고, 받을 분이 없거나 받지 않으시면 알려 드립니다. 가족·지인은 언제든 부르실 수 있습니다. 자원봉사자와 현장영상해설사는 스스로 정하신 요일과 시간에만 받으십니다. 요청하시기 전에 단추가 지금 받을 수 있는 분이 몇 분인지 알려 드리고, 받을 분이 없으면 그렇다고 말씀드립니다. 가족·지인이 받지 않으시면 자원봉사자와 현장영상해설사에게 요청할까요 하고 여쭙고, 바로 그 자리의 예, 요청합니다 단추 한 번이면 두 갈래에 함께 호출합니다. 이 물음은 2분이 지나면 거둡니다. 받는 분은 모두 자봉 앱으로 받으시며, 자원봉사자와 현장영상해설사는 기회가 고르게 가도록 처음 15초는 최근에 덜 받으신 다섯 분께 먼저, 그다음 모든 분께 울립니다. 통화료는 들지 않고 데이터만 씁니다. 곧바로 연결하지 못할 때 거치는 영상 다리 주소는 나스에서 받아 쓰므로, 다리를 옮겨도 앱을 새로 받으실 필요가 없습니다. 통화 중에는 길눈이 말하지 않고 화면이 꺼지지 않습니다. 끊으실 때는 맨 위의 통화 끊기 단추를 누르시거나 폰의 뒤로 동작을 하십시오. 처음 쓰실 때 카메라와 마이크 허락을 여쭙니다. 요청을 시작하거나 통화가 열리면 하던 길눈 말과 방송을 멈춥니다. 말로 하기에서 도와줘, 해설사 요청해 줘, 또는 가족 이름이나 별명과 화상통화라고 하시면 곧바로 요청하고 이 화면을 엽니다. 이름이 조금 다르게 들려도 비슷하면 알아듣고, 같은 이름이나 별명이 두 분 넘게 맞으면 누구에게 요청할지 한 번 여쭙니다. 별명으로 부르시면 큰딸, 홍길동 님께 화상통화를 요청합니다처럼 별명을 먼저 말씀드립니다. 가족 가운데 누구냐고 여쭐 때는 열 분까지 이름과 첫 별명을 읽어 드립니다.",   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16)
            "가족·지인 명단 — 전화번호로 등록" to "설정 탭의 가족·지인 명단을 여시고, 더하실 분의 이름과 휴대전화 번호를 적은 뒤 가족·지인 더하기를 누르십시오. 번호를 받아서 불러 주실 일이 없습니다. 그분은 폰에 길눈 점지도 앱을 깔고 그리기 탭, 보아드림 받기(앱에 따라 영상통화 받기), 가족·지인으로 받기에서 본인 휴대전화 번호 뒷자리 4개와 길손님이 부르실 이름을 넣으시면 됩니다. 그러면 길눈이 등록을 청하신 분이 있다고 한 번 알려 드립니다. 명단 맨 위에 예와 아니요 단추가 나오니, 맞는 분이면 예를 누르십시오. 그때 연결되고, 그 뒤로는 번호가 필요 없습니다. 뒷자리가 같은 다른 사람이 있을 수 있어 한 번 여쭙는 것이니, 모르는 이름이면 아니요를 누르십시오. 그분은 더하신 때부터 사흘 안에 넣으셔야 하고, 사흘이 지났으면 이 명단을 한 번 여시면 다시 사흘이 열립니다. 전화번호는 이 폰에만 담기고, 뒷자리 4개만 협회 서버에 두었다가 연결되면 지웁니다. 그분이 폰을 바꾸셨으면 그분 이름을 누르고 전화번호 뒷자리로 다시 연결하기를 누르십시오. 등록된 분 몇 분, 열 분까지라고 명단 위에 나옵니다. 등록된 분의 이름을 누르시면 부르는 이름, 곧 별명을 적는 칸과 명단에서 빼기가 있습니다. 별명은 큰딸, 우리 딸처럼 쉼표로 나누어 여럿 적으실 수 있고, 별명 저장을 누르시면 말로 하기에서 그 별명으로 부르셔도 그분께 요청합니다. 별명은 이 폰에만 담기고 나스에는 보내지 않습니다. 받는 분 화면에 뜰 내 이름은 설정 탭의 가족·지인 명단 바로 아래 칸에 적으십시오. 웹 길눈, 아이폰 길눈과 같은 명부를 씁니다. 명단과 명단 열쇠는 이 폰에 담깁니다. 길눈을 지웠다가 다시 까셔도, 폰 설정의 구글 백업이 켜져 있으면 같은 구글 계정에서 되살아날 수 있습니다. 되살아나지 않으면 다시 전화번호로 등록해 주셔야 합니다. 가족·지인은 열 분까지 등록하실 수 있습니다. 열 분이 차면 한 분을 빼셔야 새로 더하실 수 있습니다.",   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16)
            "보아드림 서비스가 연결되지 않을 때" to "도움 요청이 통신이 약해 나스의 답을 받지 못해도 가족·지인은 50초, 자원봉사자와 현장영상해설사는 100초가 지나면 요청을 마치고 알려 드립니다. 상대가 받으신 뒤 40초 안에 통화가 연결되지 않아도 마치고 다시 요청하시라고 알려 드립니다. 연결이 막히면 한 번 더 연결해 보고, 그래도 안 되면 알려 드립니다. 통화 중에는 길눈 말소리를 내지 않는 대신 경고가 생기면 길게 진동합니다. 길눈 화면을 닫으시면 통화도 끊깁니다.",   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16)
            "갤럭시 워치 길눈 — 보아드림 서비스" to "워치 첫 화면의 보아드림 서비스를 두드리시면 한 번 더 누르시면 보아드림 서비스를 요청합니다라고 알려 드립니다. 5초 안에 한 번 더 두드리셔야 폰 길눈이 요청합니다. 걷다가 잘못 눌리지 않게 하려는 것이며, 워치 단추 횟수에는 넣지 않았습니다. 마지막으로 요청하신 가족·지인 한 분께 갑니다. 그런 분이 없을 때 받겠다고 하신 분이 한 분뿐이면 그분께, 아니면 자원봉사자에게 갑니다. 폰 길눈의 보아드림 서비스 화면이 함께 열리며, 끊으실 때는 폰에서 끊으십시오.",
            "음향신호기 찾기" to "길 찾기 탭의 그 밖에 펼치기 안에 있습니다. 켜시면 신호기에 가까워질수록 확신음이 빨라지고, 바로 앞이면 음향신호기 바로 앞입니다라고 알려 드린 뒤 위치 안내를 울립니다. 6초 넘게 잡히지 않으면 천천히 둘러보시라고 한 번 알려 드리고, 1분이 지나면 저절로 마칩니다. 다시 누르시면 멈춥니다.",
            "갤럭시 워치 길눈 — 연결과 첫 화면" to "갤럭시 워치에 워치 길눈을 깔면 폰 길눈과 저절로 연결됩니다. 폰 길눈이 켜져 있어야 합니다. 처음 여실 때 한 번만 지팡이를 어느 손으로 쥐시는지, 워치를 어느 손목에 차셨는지 여쭙니다. 워치 화면에는 다음 갈림길, 내 자리, 마지막 안내, 말로 하기, 보아드림 서비스, 음향신호기 위치, 음향신호기 신호, 걷는 동안 깨어 있기가 한 줄에 하나씩 있고, 맨 아래에 도움말과 손 바꾸기가 있습니다.",
            "갤럭시 워치 길눈 — 안내와 진동" to "폰 길눈이 한 말은 워치의 마지막 안내로 넘어갑니다. 다음 갈림길은 점지도를 따라 걷는 중 다음에 무엇이 있는지 읽어 드립니다. 꺾어야 할 때 워치가 2시에서 5시 방향은 길게 한 번, 7시에서 10시 방향은 짧게 두 번 떨고, 도착하면 세 번 떱니다. 워치에서 톡백을 쓰시면 톡백이 읽고, 아니면 워치 목소리로 읽습니다. 폰이 곁에 없으면 나스에 남은 마지막 안내를 받아 읽고, 내 자리는 워치의 위성으로 찾습니다.",
            "갤럭시 워치 길눈 — 걷는 동안 깨어 있기" to "폰 길눈으로 점지도 따라 걷기를 시작하면 워치도 저절로 깨어 있기를 켭니다. 워치 화면 위에 길눈이 떠 있고, 손목을 내려도 꺼지지 않으며, 팔 흔들림으로 걸음을 세어 폰에 보냅니다. 폰이 가방 속에 있어 4초 넘게 걸음을 못 세면 폰 길눈이 워치 걸음으로 이어 셉니다. 워치 화면의 걷는 동안 깨어 있기 단추로 손수 켜고 끌 수도 있습니다.",
            "갤럭시 워치 길눈 — 손목 가리키기" to "지팡이를 쥐지 않은 손에 워치를 차셨을 때 씁니다. 점지도를 따라 걷는 중 워치 찬 팔을 손등이 위로 오게 앞으로 뻗으시면, 가야 할 쪽을 가리킬 때 1초마다 굵게 떨고, 어긋나면 팔을 옮길 쪽을 3시 쪽은 길게 한 번, 9시 쪽은 짧게 두 번으로 알려 드립니다. 팔을 뻗는 순간 한 번 맞습니다, 3시 쪽으로, 9시 쪽으로라고 말씀드립니다. 어긋나게 느껴지시면 따라 걷는 중에 서서 가리키기 방향 맞추기를 누르고 팔을 몸 정면으로 곧게 뻗어 기다리십시오.",
            "갤럭시 워치 길눈 — 지팡이 떨림 기록" to "지팡이를 쥔 손에 워치를 차셨을 때 씁니다. 연구 1단계로, 바닥 종류를 고르면 손목 떨림을 1초에 100번 담습니다. 평소처럼 지팡이를 쓰며 걸으시고 그만을 누르시면 폰 길눈으로 보내고, 폰 길눈이 협회 나스로 올립니다. 5분이 되면 저절로 멈추고, 5초보다 짧으면 버립니다. 나중에 점자블록을 알려 드리는 데 씁니다.",
            "갤럭시 워치 길눈 — 워치 단추" to "워치 옆에 앱이 쓸 수 있는 단추가 있는 워치는 그 단추를 1.5초 안에 한 번 누르시면 다음 갈림길, 두 번이면 내 자리, 세 번이면 말로 하기입니다. 누를 때마다 한 번씩 짧게 떱니다. 갤럭시 워치의 홈 단추와 뒤로 단추는 워치가 쓰므로 길눈이 쓰지 못합니다. 그런 워치에서는 화면의 단추를 쓰십시오. 애플워치의 두 번 집기 같은 손가락 동작은 웨어 OS가 앱에 내어 주지 않아 아직 없습니다.",
            // 2.7.0 통합(묶음 b1~b6) — 아이폰 길눈 도움말과 같은 말(안드로이드에 맞게 손본 곳만 다름)
            "목적지 찾기" to "길 찾기 탭의 어디로 가실까요 칸(말로 하기와 보아드림 서비스 단추 아래)에 가실 곳의 이름이나 주소를 적고 엔터(키보드의 검색)를 누르십시오. 가까운 곳부터 다섯 곳씩 나오고 커서가 첫 줄로 갑니다. 더 보시려면 더 보기를 누르십시오. 고르시면 걸어가기, 차로 가기, 기차로 가기, 배로 가기, 지하철로 가기, 버스로 가기, 즐겨찾기에 담기 단추가 나옵니다. 글자를 치는 동안 요즘 찾으신 곳과 즐겨찾기에서 맞는 곳이 칸 아래에 세 줄까지 나옵니다. 목적지가 먼 기차역이면 기차로 가기가, 항구나 여객터미널이면 배로 가기가 맨 위에 옵니다. 받아쓰기(키보드의 마이크)로 말씀하셔도 됩니다.",
            "하던 일 멈추기" to "길 찾기 탭 첫 화면 맨 위에는 하던 일 멈추기 단추가 늘 있습니다. 누르시면 걷는 안내와 차 안 안내, 점지도 따라 걷기, 지하철 안내, 되짚어 나가기의 나가는 길 안내, 말로 적은 나만의 길 따라 걷기, 묻던 말, 음향신호기 찾기, 차 안 간판 알림, 문 찾기와 문까지 이끌기, 카메라로 하는 기능, 길눈의 말을 모두 멈추고, 콜 차를 탄 것으로 정해 둔 것과 지금 탄 것에 대한 판단도 처음부터 다시 살핍니다. 되짚어 나가기에 기억해 둔 길은 지우지 않습니다. 그리고 하던 일을 멈췄습니다, 어디로 가실까요 하고 한 번 말씀드린 뒤 커서를 어디로 가실까요 칸으로 옮깁니다. 2.516.11부터는 통역, 나오던 외국말 소리, 라디오와 TV와 음악 방송, 걸으며 듣는 음악도 모두 끝냅니다. 통역 끝이나 그만을 몇 번 말해도 끝나지 않을 때는 이 단추를 누르시면 확실히 끝납니다. 보아드림 영상통화는 이 단추로 끊지 않습니다. 영상통화는 통화 중 화면의 끊기 단추로 끊습니다. 말로 하기에서는 하던 일 멈춰, 다 멈춰, 모두 멈춰라고 말씀하십시오. 새 목적지를 고르시거나 말씀하시면 하던 안내는 저절로 멈추고 새 목적지로 바뀝니다.",
            "즐겨찾기 — 담기와 지우기" to "목적지를 고른 화면에서 즐겨찾기에 담기를 누르시면 담깁니다. 지금 계신 자리를 담으시려면 즐겨찾기 화면의 펼치기에서 이름을 적고 담기를 누르십시오. 주소와 함께 담기고, 폰 안에만 있습니다. 지우실 때는 그 줄에서 톡백 동작 메뉴(위로 쓸었다 오른쪽, 또는 세 손가락 두드리기)를 열어 즐겨찾기에서 지우기를 고르시거나, 그 줄을 길게 누르십시오. 요즘 가신 곳이 맨 위로 옵니다. 2.516.9부터 여기를 ○○으로 담아 줘라고 말씀하실 때 받아쓰기가 한두 글자 잘못 들어도, 바로 곁 400미터 안에 이름이 거의 같은 정식 장소가 있으면 정식 이름으로 담고, 들은 말과 바로잡은 이름을 알려 드립니다. 이미 담아 두신 곳으로 가실 때 곁에 이름이 거의 같은 정식 장소가 있으면, 이름을 고칠지 한 번 여쭙고 네라고 하셔야만 고칩니다. 가시는 중에 국립 외교원이야처럼 이름을 바로잡아 주시면, 같은 곳(300미터 안)이면 길은 그대로 두고 가시는 곳 이름만 바로잡습니다.",
            "걷는 안내" to "걸어가기를 누르시면 목적지까지 남은 거리와 시계 방향을 말씀드립니다. 가까워질수록 더 자주 말하고, 방향이 틀어지면 바로 알려 드리며 폰과 워치가 돌 쪽으로 떨립니다. 제대로 가고 계시면 25초마다 짧은 확신음이 납니다. 사거리와 갈림길에 닿으면 어느 길과 어느 길이 만나는 곳인지 알려 드립니다. 40미터 안에 들면 곧 도착을, 닿으면 도착 소리와 함께 도착했습니다를 말씀드립니다. 맞는 점지도가 있으면 묻지 않고 점지도로만 안내합니다.",
            // 2.101.0 (261125, 이사장님 말씀 퇴근길, 아이폰 2.136.0과 같음)
            "그만과 안내 끝 — 말만 멈추기와 안내 마치기(2.516.18)" to "길눈에게 그만, 멈춰, 취소, 조용히 해라고만 하시면 길눈이 하던 말과 여쭙던 것만 거둡니다. 길을 안내하는 중이면 안내는 멈추지 않고, 길 안내는 계속합니다라고 알려 드립니다. 문까지 이끌기, 말로 적은 길 안내, 발 앞 계단 알림도 그대로 이어집니다. 어떻게 가실까요, 몇 번 버스를 타십니까처럼 길눈이 여쭐 때 그만이라고 하시면 그 물음만 거둡니다. 점지도로 안내합니다라고 알려 드릴 때는 여쭙는 것이 아니므로, 그만이라고 하시면 말만 멈추고 점지도 안내는 시작합니다. 떠나시기 전에 아니요라고 하시면 시작하지 않습니다. 안내를 마치시려면 안내 끝, 안내 종료, 종료해 줘, 끝내 줘라고 말씀하십시오. 라디오나 음악이 나오는 중이면 그만이라고 하실 때 함께 멈춥니다. 라디오 그만, 콜 취소, 예매 취소처럼 무엇인지 붙여 말씀하시면 그것만 멈추거나 취소합니다. 모든 것을 한꺼번에 멈추시려면 하던 일 멈춰라고 말씀하십시오.",
            "길눈이 말하는 중에 멈추게 하기" to "길눈이 안내를 말하는 중이어도 하이 길눈, 또는 길눈아라고 부르시면 하던 말을 곧바로 끊고 딩동 소리를 낸 뒤 말씀을 기다립니다. 라디오나 음악이 나오는 중이어도 같습니다. 화면을 만지셔도(톡백 커서가 다른 줄로 옮겨 가면) 길눈이 하던 말을 곧바로 멈추고, 톡백이 읽는 것을 먼저 들으시게 합니다. 경고 부저도 함께 멈춥니다. 길눈이 제 입으로 길눈이나 하이라는 말을 할 때는 그 소리를 부름으로 듣지 않습니다. 방금 끊긴 말을 다시 들으시려면 길눈아 다시 말해라고 말씀하십시오. 라디오나 음악이 나오는 중에 화면을 만지시면 그 소리를 정한 크기의 10퍼센트로 줄여 낭독기가 또렷이 들리게 하고, 낭독기가 다 읽고 2초가 지나면 원래 크기로 되돌립니다. 라디오가 나오는 중에 하이 길눈이라고 부르기 시작하시면 하이라는 말이 들리자마자 라디오를 10퍼센트로 줄여, 뒤따르는 길눈이라는 말이 라디오에 묻히지 않게 합니다. 라디오가 나오는 동안에는 소리에 덮여 하이 길눈이 아이클, 하이클론, 아이론처럼 들려도 말을 시작할 때 들린 것이면 부르신 것으로 받습니다. 아이고처럼 흔히 하는 말은 부름으로 받지 않습니다. 하이 길눈은 길눈 화면이 앞에 있을 때 듣습니다.",
            // 2.106.0 (261126, 이사장님 승인 「이번 판에 꼭 넣어서」, 아이폰 2.141.0과 같음)
            // 2.107.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」, 아이폰 2.142.0과 같음)
            "여정 계획 — 우도 가는 길 알려 줘" to "길눈아 하고 부르신 뒤 제주도 우도에 가는 길 알려 줘, 우도 어떻게 가, 우도 가려면 뭐 타야 돼처럼 물으시면, 길눈이 지금 계신 곳에서 그곳까지 가장 알맞은 길을 짜서 말씀드립니다. 예를 들어 사무실에서 우도라면 첫째, 지하철로 김포공항까지, 둘째, 비행기로 제주국제공항까지, 셋째, 버스로 성산포항 종합여객터미널까지, 넷째, 배로 우도 천진항까지처럼 차례와 대략 걸리는 시간을 말씀드리고 이 길로 안내할까요라고 여쭙니다. 네라고 하시면 첫째 차례의 안내를 시작하고, 한 차례가 끝나 그곳에 닿으시면 다음 탈것을 그때그때 알려 드리며 그 차례의 안내를 이어서 시작합니다. 다른 길이라고 하시면 배로 가는 길처럼 다음 길을 말씀드리고, 배로, 기차로, 비행기로라고 하시면 그 탈것이 든 길을 말씀드립니다. 아니요라고 하시면 걸어서, 차로, 지하철로, 버스로 가운데 어떻게 가실지 여쭙습니다. 30킬로미터 넘게 먼 곳이나 바다 건너 섬은 가자라고만 하셔도, 얼마나 걸려라고 물으셔도 길을 짜서 여쭙니다. 가시는 중에 교통편 알려 줘라고 하시면 지금 가시는 곳으로 길을 짭니다. 따라가시는 중에 남은 차례라고 하시면 남은 차례를, 다음 차례라고 하시면 다음 차례로 넘기고, 계획 그만이라고 하시면 여정 계획만 그만둡니다. 길 찾기 탭의 지금 차례 맨 위에도 여정 계획 칸이 있습니다. 비행기 차례에서는 공항 안내를 항공사에서 받으시고, 내리는 공항 둘레에 오시면 다음 차례를 알려 드립니다. 기차와 여객선은 오늘 실제 운행표에서 지금 타실 수 있는 가장 빠른 편의 시각을 함께 말씀드리고, 지금 떠나시면 몇 시쯤 닿으시는지도 알려 드립니다. 국내선 비행기도 오늘 운항 정보에서 공항에 한 시간 앞서 닿으실 수 있는 가장 빠른 편을 함께 말씀드립니다. 그 밖의 걸리는 시간은 보통 때의 어림이니, 표를 끊으실 때 꼭 확인하십시오. 길을 짤 때는 안전도 함께 살핍니다. 차례마다 그곳에 닿으실 시각의 날씨 예보를 보고, 천둥 번개, 많은 비나 눈, 센 바람, 몹시 춥거나 더운 날씨가 있으면 먼저 안전 알림으로 말씀드립니다. 오늘 남은 여객선이 모두 통제되었으면 배를 타지 않는 다른 길을 먼저 말씀드립니다. 따라가시는 중에도 10분마다 남은 차례의 안전을 살펴 새로 궂어지면 한 번 알려 드립니다. 기상특보와 긴급재난문자는 협회 서버 준비가 끝나는 대로 함께 알려 드립니다. 배를 타실 때는 신분증이 꼭 있어야 합니다.",
            // 2.107.0 (261126, 이사장님 승인 「네」, 아이폰 2.142.0과 같음)
            "판이 나온 날, 안내 소감 — 언제 나왔어, 안내 잘했어" to "버전이 어떻게 돼라고 물으신 다음 언제 나왔어라고 하시거나, 이번 판 언제 나왔어처럼 물으시면 지금 쓰시는 길눈이 나온 날을 말씀드립니다. 안내 잘했어, 수고했어, 어때 잘 안내한 것 같아처럼 길눈 안내에 대한 소감을 말씀하시면 길눈이 바로 고맙습니다라고 대답하고, 소감이나 고칠 점은 길눈아, 건의할게라고 하시면 협회로 보내 드린다고 알려 드립니다. 고마워, 됐어는 지금처럼 하던 대화를 마치는 말로 알아듣습니다.",
            "건의와 소감 말하기 — 길눈아, 건의할게" to "길눈아, 건의할게, 또는 소감 말할게라고 하시면 길눈을 써 보신 소감이나 고쳐 주었으면 하는 것을 말로 그냥 말씀하실 수 있습니다. 길눈이 네, 말씀하십시오. 다 하시면 끝이라고 해 주십시오라고 하면 말씀하십시오. 말씀 도중 잠깐 쉬셔도 딩동 소리와 함께 이어서 받아 적고, 2분까지 받습니다. 다 하시면 끝이라고 하시거나 10초쯤 말씀을 멈추시면, 이렇게 받아 적었습니다 하고 읽어 드린 뒤 보낼까요라고 여쭙니다. 네라고 하시면 협회로 보내고, 다시라고 하시면 처음부터 다시 받아 적고, 아니요라고 하시면 보내지 않고 지웁니다. 덧붙이시려면 더라고 하십시오. 처음 한 번만 설정에 적어 두신 내 이름과 사시는 구, 폰 기종을 함께 보내도 되는지 여쭙고, 아니요라고 하시면 이름과 구 없이 보냅니다. 정확한 자리는 보내지 않습니다. 보낸 건의에는 쓰시는 폰과 길눈 판, 건의하실 때 하시던 일이 함께 남아, 협회가 무엇이 왜 안 되었는지 찾아 길눈을 고치는 데 씁니다. 통신이 끊겨 있으면 폰에 두었다가 연결되면 보냅니다.",
            // 2.106.0 (261126, 이사장님 「우선 길눈을 손보자」, 아이폰 2.141.0과 같음)
            "이따가 가자, 버전, 먼 곳 걸어서" to "이따가 가자, 조금 후에 갈게, 나중에 가자처럼 지금 떠나지 않으신다고 말씀하시면 곳 이름으로 찾지 않고 네, 가실 때 다시 불러 주십시오라고 대답합니다. 집에 가자로 막 시작한 말로 적은 나만의 길이 돌고 있으면 그 안내도 멈춥니다. 버전, 몇 판이야라고 물으시면 지금 쓰시는 길눈의 판 번호를 말씀드립니다. 길눈은 3킬로미터를 걷기 기준으로 삼습니다. 3킬로미터가 넘는 곳은 걷기 안내를 바로 시작하지 않고, 몇 킬로미터인지 알려 드린 뒤 지하철이나 버스로 가는 길을 짜서 이 길로 안내할까요라고 여쭙니다. 그래도 걸어서 가시려면 걸어서 가자라고 말씀하시면 곧바로 걷기 안내를 시작합니다. 가까운 곳이라도 다리가 불편하시거나 차를 타고 싶으시면 버스로 가자, 택시 타고 가자, 교통편 알려 줘처럼 말씀하시면 거리와 상관없이 바로 그대로 해 드립니다.",
            // 2.105.0 (261125, 이사장님 승인 2026-11-25 「1」, 아이폰 2.140.0과 같음)
            "말벗 — 명령이 아닌 질문에 대답하기" to "길눈아, 또는 하이 길눈으로 부르신 뒤 명령도 곳 이름도 아닌 것을 물으시면 협회 서버의 인공지능 말벗이 한두 문장으로 짧게 대답합니다. 너는 누구야, 뭘 할 수 있어, 점지도가 뭐야, 현장영상해설이 뭐야처럼 자주 물으시는 말은 미리 지어 둔 대답으로 곧바로 말씀드립니다. 1초가 넘게 걸리면 잠깐만 기다려 주세요라고 말씀드리고, 말씀을 마치신 때부터 6초가 지나도 대답이 오지 않으면 지금은 대답이 늦습니다. 다시 물어 주십시오라고 말씀드린 뒤 기다리기를 끝냅니다. 기다리는 동안 화면을 만지시거나 길눈아, 하이 길눈으로 다시 부르시면 기다리던 대답은 버리고 새 말씀을 따릅니다. 늦게 온 대답이 다른 안내를 끊고 끼어드는 일은 없습니다. 말벗은 주변을 볼 수 없어 날씨나 길을 건너도 되는지 같은 지금 상황은 대신 판단하지 않습니다. 2.516.9부터 대답이 빨라졌습니다. 길눈이 곳 이름을 찾는 동안 말벗에게도 함께 물어 두어, 곳이 아니면 기다리지 않고 바로 대답합니다. 대답이 길면 앞의 두 문장만 먼저 말씀드리고, 더 들으시려면 더 말해 줘라고 하라고 알려 드립니다. 3분 안에 더 말해 줘, 더 알려 줘, 계속해라고 하시면 나머지를 이어서 말씀드립니다.",
            // 2.100.0 (261125, 이사장님 승인 2026-11-25, 아이폰 2.135.0과 같음)
            "차를 기다리는 동안과 차 안 멈춤 안내" to "콜이나 택시를 부르신 뒤 차를 기다리시는 동안에는 차 안 안내를 하지 않습니다. 차가 실제로 달리기 시작한 것을 길눈이 확인하면(시속 15킬로미터 넘게 15초쯤, 또는 300미터 넘게 옮김) 그때부터 차 안 안내를 시작합니다. 기다리시는 중이면 하이 길눈을 부르신 뒤 차 기다리는 중, 기다리라고 했어처럼 말씀하셔도 됩니다. 차가 막혀 서면 2분 넘게 섰을 때만 어디에 멈춰 있는지 알려 드리고, 그렇게 알려 드린 뒤에만 다시 움직입니다라고 말씀드립니다. 방향을 틀면 방금 몇 시 방향으로 돌았는지와 지금 자리, 남은 거리를 한 마디로 알려 드립니다. 지나는 간판 알림은 그대로입니다.",
            "라디오 소리 크기만 따로 조절하기" to "라디오나 TV가 나오는 동안 하이 길눈을 부르신 뒤 라디오 소리 줄여, 라디오 소리 키워라고 말씀하시면 길눈 말소리는 그대로 두고 라디오 크기만 20퍼센트씩 바뀝니다. 정한 크기는 기억했다가 다음에 틀 때도 씁니다. 길눈이 안내하는 동안에는 라디오를 조금 줄였다가, 안내가 끝나고 1.5초 조용하면 정한 크기로 되돌립니다. 안내가 잇달아 나오면 그동안은 줄인 채로 두어 라디오가 자꾸 커졌다 작아지지 않습니다. 길눈아 꺼라고 하시면 라디오를 끄고 라디오를 껐습니다라고 알려 드립니다. 폰 옆의 음량 단추는 길눈 말소리와 라디오를 함께 바꿉니다.",
            "차 안 안내 — 바른 길로 가는지, 내리는 곳" to "택시나 남의 차로 가실 때 차가 제대로 가는지 알려 드립니다. 협회 서버가 목적지까지 차 길을 받아, 차가 그 길에서 100미터 넘게 15초 벗어나면 길에서 벗어났습니다, 목적지는 지금 몇 시 방향 몇 미터입니다라고 알려 드리고 길을 새로 받습니다. 길을 따라 600미터쯤 남으면 지금 달리는 길, 목적지가 어느 길로 들어가 몇 미터 가면 있는지, 몇 시 방향인지, 마지막으로 꺾는 곳, 건물 이름과 문이 있는 길을 한 번에 말씀드려 기사님께 그대로 전하실 수 있게 합니다. 100미터 안에 들면 곧 몇 시 방향에 목적지입니다, 내리실 준비를 하십시오라고, 30미터 안에 들면 목적지 앞입니다, 내리셔도 좋습니다, 내리시면 점지도가 있는지 확인해 드리겠습니다라고 알려 드립니다. 방향은 늘 차가 가는 쪽을 12시로 삼습니다. 버스, 기차, 고속버스에서는 쓰지 않습니다. 2.516.9부터 차가 시속 20킬로미터가 넘게 달리는 중에 화면의 내렸습니다, 남은 길 걸어서 안내 단추를 누르시면 바로 바꾸지 않고, 지금 달리는 빠르기를 말씀드린 뒤 정말 내리셨으면 5초 안에 한 번 더 누르시라고 여쭙니다. 보이스오버 초점이 그 단추에 머물러 있다가 잘못 눌려 차 안내가 끊기는 일을 막기 위해서입니다. 멈춰 있거나 천천히 갈 때는 한 번에 바뀝니다. 2.516.17부터는 말로 내렸어, 걸어갈게처럼 말씀하실 때도 달리는 중이면 똑같이 빠르기를 말씀드리고, 정말 내리셨으면 5초 안에 한 번 더 내렸어라고 말씀하시라고 여쭙니다. 이때는 택시 요금 세기도 그대로 이어 갑니다.",
            "차 안 안내 정도 — 간단, 보통, 자세히" to "설정 탭의 말하기 설정에 있는 차 안 안내 정도를 누를 때마다 간단, 보통, 자세히로 바뀝니다. 처음은 보통입니다. 간단은 남은 거리, 길에서 벗어났을 때, 내리는 곳만 말씀드립니다. 보통은 여기에 마지막 꺾는 곳 미리 알림과, 30초 넘게 목적지에서 200미터 넘게 멀어질 때를 더합니다. 자세히는 꺾는 곳마다 미리 알리고, 꺾은 뒤 길대로 가고 있다고 말씀드리며, 신호 대기가 아닌데 1분 넘게 서 있으면 알려 드립니다. 길에서 벗어났을 때와 내리는 곳 안내는 어느 정도에서나 나옵니다. 말로 하기에서 자세히 안내해, 간단히 안내해, 보통으로 안내해라고 하셔도 바뀝니다.",
            "차 안 안내" to "차로 가기나 차에 탔습니다를 누르시면 차 안 안내가 시작됩니다. 목적지까지 5킬로미터, 3킬로미터, 2킬로미터, 1킬로미터, 500미터에서 남은 거리를 말씀드리고, 승용차·택시·콜은 100미터에서 내리실 준비를, 30미터에서 내리셔도 좋다고 알려 드립니다. 버스·기차·고속버스는 아무 데서나 세울 수 없어 300미터에서 내리실 준비를, 150미터에서 목적지 부근임을 알려 드립니다. 차 부르기로 부른 콜에 타셨으면 차 대신 복지콜, 나비콜처럼 그 콜 이름으로 말씀드립니다. 지나는 길 이름과 동네가 바뀌면 알려 드리고, 3분 넘게 조용하면 남은 거리를 한 번 말씀드립니다.",
            "저절로 바뀌는 안내 — 차에 타고 내릴 때" to "걸어가는 중에 빠르게 움직이기 시작하면 묻지 않고 곧장 차 안 안내로 바꿉니다. 목적지 800미터 안에서 차가 멈추고 걸으시기 시작하면 저절로 걷는 안내로 연결해 드립니다. 내리시면 먼저 목적지까지 가는 점지도가 있는지 살펴, 있으면 점지도가 있습니다, 바로 문까지 안내하겠습니다라고 하고 곧장 점지도로 걷고, 없으면 점지도가 아직 없어 위성으로 방향을 안내해 드리겠습니다, 위성은 몇 미터씩 틀릴 수 있습니다라고 하고 위성으로 방향을 안내합니다. 점지도가 없는 길을 위성으로 걸을 때는 언제나 시작할 때 위성은 몇 미터씩 틀릴 수 있다고 알려 드립니다. 단추를 누르지 않으셔도 됩니다. 직접 바꾸시려면, 걷는 중에는 첫 화면 맨 위 단추 바로 아래 탈것 바꾸기를 누르신 뒤 차를 타고 있습니다를, 차 안에서는 맨 위 단추 내렸습니다를 누르십시오.",
            "지하철로 가기" to "목적지를 고른 화면에서 지하철로 가기를 누르시면, 지금 자리에서 가까운 역과 목적지에서 가까운 역, 갈아타는 곳, 걸리는 시간, 들어갈 출구를 한 번에 말씀드립니다. 이 길로 가기를 누르시면 타는 역 출구까지 걷는 안내가 시작됩니다. 출구에 닿으면 어느 호선 어느 방면을 타실지 알려 드립니다. 이미 열차 안이시면 이미 열차에 탔습니다를 누르십시오.",
            "지하철에서 지나는 역 듣기와 갈아타기" to "출구에 닿은 뒤 열차가 움직이는데 걸음이 없으면 열차에 타신 것으로 알고 저절로 역 알림을 시작합니다. 누르지 않으셔도 됩니다. 지나는 역마다 역 이름을 말씀드리고, 갈아탈 역은 한 역 전에 미리, 그 역에서는 어느 호선 어느 방면으로 갈아타실지 알려 드립니다. 내리실 역은 두 역 전과 한 역 전에 알려 드리고, 닿으면 목적지에 가장 가까운 출구를 말씀드립니다. 갈아타려고 내리신 뒤에는 다음 열차에 타신 것을 알 때까지 역을 세지 않습니다. 열차가 30초쯤 달리면 저절로 알고, 4분이 지나도 모르면 한 번 여쭙니다. 그때나 타신 뒤 언제든 지하철 탔어라고 말씀하시면 그 역부터 이어서 셉니다. 갈아타실 역과 내리실 역에 닿기 앞서 곧 내리실 약수역입니다처럼 한 번 더 알려 드립니다. 시간으로 어림한 때에는 어림한 것이라고 말씀드리니 차 안 방송으로 확인해 주십시오. 서울 1호선부터 9호선처럼 실시간 열차 위치가 나오는 노선은 타신 열차가 지금 어느 역에 있는지를 찾아 말씀드립니다. 한 역을 놓치거나 통신이 끊겼다 살아나도 그다음 역에서 바로 지금 역으로 맞추고, 앞서 센 것이 틀렸으면 역을 바로잡습니다라고 말씀드립니다. 갈아타실 역이나 내리실 역에서 못 내리시고 열차가 다시 떠나면 알려 드리고, 다음 역에 닿으면 지금 역 이름과 되돌아가는 길을 말씀드립니다. 밖으로 나오셔서 걸으시면 저절로 남은 길 걷는 안내로 이어집니다. 지하에서는 위성이 없으므로 서울 실시간 열차 위치와 폰 흔들림, 역 사이 시간으로 헤아립니다.",
            "버스로 가기" to "목적지를 고른 화면에서 버스로 가기를 누르시면 가까운 정류장이 시계 방향과 거리, 정류장 번호와 함께 다섯씩 나옵니다. 정류장을 고르시면 그 정류장에 오는 버스가 몇 분 뒤에 오는지, 저상버스인지 말씀드립니다. 경기도 정류장도 경기도 버스정보로 알려 드립니다. 정류장까지 걸어가기를 누르시면 정류장까지 걷는 안내가 시작되고, 닿으면 오는 버스를 다시 알려 드립니다. 버스에 타셔서 버스가 움직이면 저절로 버스 안 안내로 바뀝니다. 버스 안에서는 목적지 500미터 앞에서 내리실 준비를, 300미터 앞에서 다음 정류장에서 내리시라고 알려 드립니다. 버스 안 정류장 알림은 서울뿐 아니라 부산, 대구, 광주, 대전, 제주, 상주처럼 전국 어디서나 그 버스 노선의 정류장 차례대로 알려 드리므로, 길 건너 반대 방향 정류장을 잘못 알려 드리지 않습니다. 오는 버스가 몇 분 뒤에 오는지는 지역에 따라 나오지 않는 곳이 있습니다. 정류장에서 기다린다고 말씀하지 않으셨어도, 버스 안에서 143번 버스 탔어처럼 번호를 말씀하시면 지금 자리에서 다음 정류장을 찾아 그때부터 정류장마다 알려 드립니다. 터널에서 위치가 끊겨 한 정류장을 말씀드리지 못했으면 지났다고 알려 드리고 다음 정류장을 말씀드립니다. 내리실 정류장을 지나치시면 하차 벨을 누르고 다음 정류장에서 내리시라고 알려 드립니다.",
            // 2.65.0 (261017-A53, 이사장님 승인 2026-10-17) 웹 길눈에서 옮긴 것 4단계
            "미리 걸어 보기" to "점지도를 나서기 전에 한 마디씩 들어 보는 가상체험입니다. 가까운 점지도에서 길을 고르시면 이 길 따라 걷기와 거꾸로 걷기 아래에 미리 걸어 보기가 있습니다. 누르시면 모두 몇 걸음인지, 길에서 만나실 것이 몇 가지인지 먼저 말씀드립니다. 미리 걸어 보기 시작을 누르시면 곧게 몇 걸음 갑니다, 3시 방향으로 꺾습니다, 건널목을 건넙니다처럼 한 마디씩 들려 드리고, 다음 단추로 넘기십니다. 한 마디 뒤로, 방금 마디 다시 듣기가 있고, 그 밖에 펼치기에서 5초마다 저절로 넘기기와 처음부터 다시를 고르실 수 있습니다. 요약만 듣기는 꺾임, 계단, 건널목, 턱, 승강기, 문만 몇 걸음 뒤에 무엇이 나오는지 한 번에 들려 드립니다. 돌아오는 길로 미리 걸어 보기를 누르시면 꺾는 방향과 계단 오르내림까지 거꾸로 바꾸어 들려 드립니다. 걸음 수는 재 두신 보폭으로 셈하고, 보폭을 재지 않으셨으면 미터로 말씀드립니다. 실제로 나서실 때는 공사나 세워 둔 물건으로 달라진 곳이 있을 수 있습니다.",
            // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 틀렸어·타신 역·여기는 ○○역
            "틀렸어 — 앞 단계로 되돌리기" to "길눈이 잘못 알아들었거나 잘못 바꾸었을 때 말로 하기에서 틀렸어라고 말씀하시면, 무엇을 하고 있든 알겠습니다라고 대답하고 바로 앞 단계로 되돌립니다. 목적지를 잘못 정했으면 앞의 목적지로, 탈것을 잘못 바꾸었으면 앞의 탈것으로, 여정을 잘못 끝냈으면 그 여정으로 돌아갑니다. 길눈이 저절로 바꾼 것도 되돌립니다. 한 번 더 틀렸어라고 하시면 그 앞 단계로 갑니다. 되돌린 탈것은 길눈이 다시 저절로 바꾸지 않습니다.",
            "지하철 — 타신 역 알려 주기" to "지하철 역 안은 위성이 닿지 않아, 폰이 짐작한 자리가 크게 틀릴 수 있습니다. 그래서 길눈은 땅속에서 짐작한 자리로는 타신 역을 정하지 않고 어느 역에서 타셨는지 여쭙니다. 약수역처럼 대답하시거나, 언제든 약수역에서 탔어라고 말씀하시면 그 역에서 목적지까지 지나는 역을 하나하나 알려 드립니다. 6호선 탔어처럼 호선을 말씀하시면 그 호선 역으로 찾습니다. 역 안내를 시작하지 못하는 동안에는 차 안 안내를 하지 않고, 3분마다 타신 역을 여쭙니다.",
            "여기는 ○○역이야 — 지금 자리 바로잡기" to "길눈이 말하는 자리가 틀렸으면 여기는 삼각지역이야처럼 말씀해 주십시오. 지하철을 타고 가시는 중이면 그 역으로 맞추어 남은 정거장을 다시 셉니다. 가시는 길에 없는 역이면 그 역에서 다시 길을 찾습니다. 걷는 중이면 그 역의 자리를 지금 자리로 삼고, 위성이 다시 확실히 잡히면 위성 자리로 이어 갑니다. 지하철 안에서 여기가 어디야라고 물으시면 위성 대신 지나온 역으로 대답합니다. 위성이 닿지 않아 짐작한 자리일 때는 그렇다고 먼저 말씀드립니다. 지하철로 가시는데 길눈이 열차에 탄 것을 아직 알아채지 못했으면 이번 역은 충무로, 여기는 충무로역이야처럼 말씀해 주십시오. 그 역이 가는 길에 있으면 열차에 타신 것으로 보고 그 역부터 역 알림을 시작합니다. 3호선 ○○역처럼 호선을 함께 말씀하시면 그 호선에 있는 역만 찾고, 그 호선에 없는 역이거나 지금 계신 곳에서 30킬로미터 넘게 떨어진 같은 이름 역이면 자리를 옮기지 않고 다시 여쭙니다.",
            // 2.64.0 (261017-A52, 이사장님 승인 2026-10-17) 웹 길눈에서 옮긴 것 3단계
            "보아드림 서비스 — 거는 동안 나는 음악" to "보아드림 서비스를 거시면 받으실 때까지 음악이 납니다. 누구에게 거시는지 첫 소리로 아실 수 있게 세 가지로 다릅니다. 가족·지인께 거실 때는 피아노로 즐거운 나의 집, 자원봉사자를 부르실 때는 잉글리시 호른으로 드보르자크의 신세계 교향곡 라르고, 현장영상해설사를 부르실 때는 트럼펫으로 무소륵스키의 전람회의 그림 가운데 프롬나드입니다. 자원봉사자와 현장영상해설사를 함께 부르실 때는 자원봉사자 음악이 납니다. 길눈이나 화면낭독기가 말하는 동안에는 음악이 작아지고, 받으시거나 요청이 끝나면 바로 멈춥니다. 음악이 나는 동안은 계속 거는 중이니 화면을 만져 확인하지 않으셔도 됩니다. 길눈 말소리를 꺼 두셔도 납니다.",
            "보아드림 서비스 — 카메라 영상" to "보아드림 서비스가 연결되면 길눈이 뒤쪽 카메라를 켜서 받는 분께 지금 앞에 보이는 모습을 보내 드립니다. 카메라가 실제로 켜져 영상이 나가기 시작하면 연결 알림과 함께 「카메라가 켜졌습니다. 뒤쪽 카메라로 비추고 있습니다.」라고 알려 드리고, 통화 화면에도 「뒤쪽 카메라 영상이 가고 있습니다.」가 보입니다. 카메라가 켜지지 않거나 4초 동안 영상이 한 장도 찍히지 않으면 화질을 낮춰 다시 켜 보고, 그래도 안 되면 앞쪽 카메라로 켭니다. 끝내 켜지지 않으면 「카메라를 켜지 못해 영상이 가지 않습니다. 말소리만 이어집니다.」라고 한 번 알려 드립니다. 길눈의 카메라 허락이 꺼져 있으면 요청을 시작할 때 미리 말씀드리고, 통화 화면 글과 톡백으로 알려 드립니다. 폰 설정의 애플리케이션, 길눈, 권한에서 카메라를 허용해 주십시오. 카메라를 한 번도 허락하지 않으셨으면 요청할 때 허락 창이 뜹니다. 받는 자봉 앱도 영상이 실제로 오는지 살피고, 오지 않으면 받는 분 화면에 「길손님 카메라 영상은 아직 오지 않았습니다. 말소리는 연결되어 있습니다.」라고 알려 드립니다. 영상은 가로로 긴 모양(16 대 9)으로 보냅니다. 폰을 세로로 드셔도 해설사에게는 사람 눈처럼 옆으로 넓은 화면이 가고, 넓은 각 카메라(0.5배)가 있는 폰은 그 카메라로 찍어 옆으로 더 넓게 보여 드립니다(2.516.14). 2.516.17부터는 보내는 영상이 또렷하도록, 통신이 느릴 때는 그림 크기를 줄이지 않고 1초에 보내는 장 수를 줄입니다.",   // 2.72.0 (261024-A60, 이사장님 지시 2026-10-24)
            "보아드림 서비스 — 내 자리 보내기" to "보아드림 서비스를 요청하시는 동안과 통화하시는 동안 지금 내 자리를 8초마다 받는 분께 보내 드립니다. 받는 분 화면에는 주소, 국가지점번호, 지도 위쪽을 12시로 둔 바라보시는 쪽, 움직이시는 빠르기나 멈춰 계신지, 위성 오차, 몇 초 전에 받은 자리인지가 나오고, 지도로 열기를 누르면 카카오맵에 길손이로 표시됩니다. 요청 그만두기나 통화 끊기 단추 바로 아래 내 자리 보내는 중 — 그만 보내기를 누르시면 보내지 않고, 내 자리 보내기 — 다시 보내기를 누르시면 다시 보냅니다. 요청이나 통화를 마치시면 저절로 그칩니다.",
            "말로 적은 나만의 길 — 집에 가자, 사무실 가자" to "말로 적은 나만의 길이 있는 폰에서는 말로 하기에서 집에 가자, 사무실 가자처럼 그 길의 도착지 이름과 가자를 말씀하시면 단추를 누르지 않으셔도 곧바로 말로 적은 나만의 길 안내를 시작합니다. 사무실에서 집으로 말로 적은 나만의 길 안내를 시작합니다라고 말씀드린 뒤 첫 안내가 나옵니다. 집으로 가 줘, 사무실까지 안내해처럼 말씀하셔도 됩니다. 길 목록은 폰에 남겨 두므로 그 밖에 펼치기를 열지 않으셔도 됩니다. 나스 음악 열쇠를 넣은 폰에서만 됩니다.",
            // 2.63.0 (261017-A51, 이사장님 승인 2026-10-17) 웹 길눈에서 옮긴 것 2단계
            "요즘 찾으신 곳" to "목적지를 정하실 때마다 길눈이 그 이름을 적어 둡니다. 길 찾기 첫 화면의 요즘 찾으신 곳을 누르시면 최근 것부터 다섯씩 나오고, 이름을 누르시면 그곳으로 바로 가십니다. 같은 곳을 여러 번 찾으셨으면 몇 번째인지도 함께 알려 드립니다. 서른 곳까지 이 폰 안에만 담기고 밖으로 나가지 않습니다. 이 목록 지우기로 언제든 비우실 수 있습니다.",
            "찾기 칸 자동 입력" to "어디로 가실까요 칸에 글자를 치시면 요즘 찾으신 곳과 즐겨찾기에서 맞는 곳을 칸 바로 아래에 세 줄까지 내놓습니다. 지 한 글자만 치셔도, ㅈㄹㅅ처럼 초성만 치셔도 잡힙니다. 즐겨찾기는 주소로도 찾습니다. 소리는 맨 위 후보 하나만 한 번 읽어 드립니다. 후보 줄을 누르시거나, 칸에서 그냥 엔터를 치시면 맨 위 후보로 곧바로 갑니다. 적으신 이름과 딱 맞는 곳이 있으면 그곳으로 가고, 역이나 정류장, 터미널로 끝나게 적으시면 후보로 끌려가지 않고 적으신 그대로 찾습니다.",
            "교통편 — 기차, 고속버스, 시외버스, 여객선" to "길 찾기 첫 화면의 교통편을 누르시면 기차, 고속버스, 시외버스, 여객선 가운데 고르십니다. 출발지 이름을 적고 엔터를 치시면 맞는 역이나 터미널이 다섯씩 나오고, 이름을 누르시면 출발지로 정해집니다. 도착지도 같은 방식으로 정합니다. 여객선은 그 출항지에서 가는 곳만 목록으로 나옵니다. 오늘, 내일, 모레 가운데 고르시면 그날 편이 출발 시각 차례로 다섯씩 나옵니다. 기차는 출발 시각, 열차 종류, 도착 시각, 어른 요금을, 고속버스와 시외버스는 출발과 도착 시각, 등급, 요금을 읽어 드립니다. 편을 누르시면 다시 읽어 드립니다. 편 목록 아래 예매하기를 누르시면 기차는 코레일 누리집이 출발역과 도착역이 채워진 채 열리고, 고속버스는 코버스, 시외버스는 버스타고, 여객선은 가보고싶은섬이 열립니다. 결제는 직접 하시며 길눈은 카드 정보를 다루지 않습니다. 목적지가 25킬로미터 넘게 멀면 목적지 화면에도 교통편 단추가 나옵니다. 자료는 국토교통부와 한국해양교통안전공단의 공공데이터입니다.",
            "섬으로 가기와 타기 전에 챙길 것" to "목적지가 제주도, 울릉도, 독도, 백령도처럼 육지 길로 이어지지 않는 섬이면 걸어가기와 차로 가기를 내놓지 않고, 비행기로 가실 공항과 배로 가실 항구를 가까운 차례로 알려 드립니다. 독도는 울릉도까지 배로 가신 뒤 다시 배를 타셔야 하며, 울릉도에 계시면 도동항을 알려 드립니다. 목적지가 공항이나 항구이면 목적지 화면 아래에 타기 전에 챙길 것이 생깁니다. 펼치시면 미리 신청하실 것과 챙기실 것을 알려 드리고, 항구는 그곳 바람 알아보기로 지금 바람이 얼마나 센지 알려 드립니다.",
            "지금 시각과 지하철이 없는 고장" to "목적지 화면에서 지금 몇 시인지를 함께 봅니다. 이미 끊겼을 만한 것은 이름 뒤에 지금은 끊겼을 수 있습니다가, 막차가 한 시간 안에 끊기는 것은 막차가 곧 끊깁니다가 붙습니다. 어림잡은 다니는 때는 지하철 다섯 시 반부터 자정까지, 버스 다섯 시부터 밤 열한 시 반까지입니다. 시간표는 노선마다 다르니 알려 드리고 고르시는 것은 직접 하십니다. 지하철이 다니는 고장은 수도권, 천안과 아산, 춘천, 부산과 김해와 양산, 대구와 경산, 광주, 대전입니다. 지금 자리와 목적지가 모두 그 밖이면 지하철로 가기를 내놓지 않습니다.",
            // 2.62.0 (261017-A50, 이사장님 승인 2026-10-17) 웹 길눈에서 옮긴 것
            "차 안 터널 미리 알림" to "차나 버스로 가시는 동안 터널에 들어가기 전에 곧 무슨 터널입니다, 길이는 약 몇 킬로미터입니다라고 미리 알려 드립니다. 터널 안에서는 위성이 끊겨 그때 가서는 알 수 없기 때문입니다. 지금 빠르기로 15초 뒤에 닿을 자리의 터널을 알리고, 300미터가 안 되는 터널은 짧습니다라고만 합니다. 이름이 없는 터널은 어느 고장인지를 붙여 드리고, 터널이 잇따라 붙어 있으면 몇 개 이어진다고 한 번에 말씀드립니다. 터널 입구로 들어가 위성이 실제로 끊기거나 흐려졌을 때만 터널 안이라 위성이 잠시 끊깁니다라고 한 번 알리고, 빠져나오면 터널을 지났습니다라고 합니다. 지하차도 옆이나 위의 땅 위 찻길을 달릴 때는 이 두 말을 하지 않습니다. 같은 이름의 터널과 지하차도는 3분 안에 다시 알리지 않습니다. 기차의 터널은 기차 타고 가기에 있습니다. 찻길 터널만 알려 드립니다. 지하상가, 지하보도, 건물 밑 통로는 터널로 치지 않고, 이름 없는 350미터 아래 터널도 알리지 않습니다. 차가 그 터널 길 위를 터널 쪽으로 달릴 때만 알리고, 옆길이나 위를 지날 때는 알리지 않습니다.",
            "드라이빙 모드 — 갈 길 미리 듣기와 다른 길 견주기" to "차를 모는 분을 위한 내비게이션이 아니라, 택시나 남의 차를 타고 가시는 분이 갈 길을 미리 알고 확인하시도록 돕는 기능입니다. 가실 곳을 정한 뒤 길 미리 들려 줘, 또는 어느 길로 가라고 말씀하시면 차로 약 몇 분, 몇 킬로미터인지와 지나는 큰길, 다리, 터널을 차례로 들려 드립니다. 다른 길 알려 줘, 길 견줘 줘라고 하시면 가장 빠른 길과 가장 짧은 길이 지금 길과 다르고 2분 넘게 빠르거나 1킬로미터 넘게 짧을 때 그 차이와 지나는 길을 알려 드립니다. 기사님께 올림픽대로로 가 주세요처럼 미리 말씀하실 수 있습니다. 드라이빙 모드는 처음부터 켜져 있어, 차로 가는 길 안내가 시작될 때 한 번 저절로 들려 드립니다. 드라이빙 모드 꺼 줘, 드라이빙 모드 켜 줘라고 말씀하시거나 설정 탭 말하기 설정의 드라이빙 모드 단추로 끄고 켜실 수 있습니다. 드라이빙 모드, 드라이빙 모드로 가자처럼 켜라는 말이 없어도 켭니다. 드라이빙 모드 켜져 있어라고 물으시면 지금 켜져 있는지 꺼져 있는지 말씀드립니다. 운전을 시키는 말은 하지 않습니다. 길과 걸리는 시간은 카카오 길찾기로 그때 길 사정에 맞춰 받습니다. 드라이빙 모드를 켜 두시면 타고 가시는 동안에도 두 가지를 더 알려 드립니다. 하나, 다음 큰길. 지금 달리는 길과 다른 이름의 큰길이 앞에 다가오면 곧 올림픽대로로 들어섭니다, 약 400미터 앞입니다처럼 한 번 알려 드립니다. 300미터가 안 되는 짧은 길은 알리지 않고, 다리와 터널은 지도 알림과 터널 알림이 따로 말씀드립니다. 둘, 돌아가는 길. 차가 미리 알아본 길에서 벗어나면 길에서 벗어났습니다라고 한 뒤 지금 자리에서 길을 다시 받아, 새 길로 남은 거리와 처음 길보다 얼마나 더 돌아가는지 또는 짧은지, 지나는 큰길을 한 번 알려 드립니다. 1킬로미터 안의 차이는 거리가 비슷하다고 합니다. 드라이빙 모드를 켜 두시면 차로 가는 길 안내 중에 더 알려 드립니다. 앞쪽 단속카메라는 300미터 앞에서 과속 단속, 신호 단속, 구간 단속 시작과 끝을 제한 속도와 지금 속도와 함께, 과속방지턱은 바로 앞에서 곧 과속방지턱입니다로, 휴게소와 졸음쉼터는 2킬로미터 앞에서 알려 드립니다. 꺾는 곳은 안내 정도와 상관없이 꺾는 곳마다 9시 방향, 3시 방향처럼 미리 알려 드립니다. 지금 몇 킬로야라고 물으시면 지금 달리는 속도와 앞쪽 단속카메라의 제한 속도를, 다음 휴게소 어디야, 졸음쉼터 어디야라고 물으시면 앞쪽 가장 가까운 곳과 거리를 말씀드립니다. 길 미리 들려 줘에는 도착 예정 시각, 카카오 어림 택시 요금, 통행료, 막히는 곳도 함께 들려 드리고, 다른 길 알려 줘에는 유료도로를 피하는 길이 몇 분 더 걸리는지도 들려 드립니다. 택시 요금 세기: 택시에 타시면서 택시 탔어라고 하시면 폰 위치로 시간거리병산제(서울은 1.6킬로미터까지 4,800원, 131미터마다 100원, 시속 15.72킬로미터보다 느리면 30초마다 100원)와 심야 할증, 서울 밖으로 나가는 구간의 시계외 할증까지 셉니다. 택시비 얼마야라고 물으시면 지금까지 요금을, 택시 내렸어라고 하시면 다 센 요금을 말씀드리고, 내리실 곳 100미터 앞에서도 함께 말씀드립니다. 타기 전에 택시비 얼마 나와라고 물으시면 가실 곳까지 어림 요금을 들려 드립니다. 미터 시작, 미터 끝이라고 하셔도 됩니다. 요금표는 서울, 부산, 인천, 대구, 광주, 대전, 울산, 경기, 제주가 있고 다른 지역은 어림입니다. 폰 위치로 센 것이라 몇백 원 다를 수 있으니, 미터기 요금이 훨씬 많을 때 기사님께 여쭤 보시는 데 쓰십시오. 단속카메라와 과속방지턱, 휴게소, 졸음쉼터는 공공데이터포털 전국 표준데이터를 씁니다. 이동식 단속은 들어 있지 않습니다. 차 안 안내를 그만두시려면 그만 가자, 안 갈래, 안내 그만, 여정 그만처럼 말씀하십시오. 그만이라고만 하시면 지금 하던 말만 멈추고 안내는 이어 갑니다. 차 안 안내를 시작할 때 남은 거리는 실제 갈 길의 거리를 받은 뒤에 말씀드립니다.",   // 2.97.0 (261121-A85, 이사장님 승인 2026-11-21 「1,2,3」), 2.98.0 다음 큰길·돌아가는 길
            "지도 알림 — 다리, 건너는 강, 휴게소, 나들목, 고장 경계" to "차, 버스, 고속버스, 기차, 지하철을 타고 가시는 동안 오픈스트리트맵 지도에 적힌 것을 미리 알려 드립니다. 하나, 다리. 다리에 들어가기 전에 곧 한강대교입니다, 한강을 건넙니다, 길이는 약 1.1킬로미터입니다처럼 다리 이름과 밑을 흐르는 강이나 내의 이름, 길이를 알려 드리고, 다 건너면 한강을 건넜습니다라고 합니다. 찻길로 가실 때는 찻길 다리만, 기차나 지하철로 가실 때는 기찻길 다리만 알려 드립니다. 이름도 없고 물길도 건너지 않는 다리, 곧 강변북로나 올림픽대로 같은 길 자체의 고가 구간과 나들목 고가는 알리지 않습니다. 물길을 건너는 이름 없는 다리 토막은 맞닿은 다리의 이름으로 부르고, 이름을 끝내 못 찾으면 곧 반포천을 건너는 다리입니다처럼 말씀드립니다. 차가 그 다리 길 위를 같은 쪽으로 갈 때만 알리고, 다리 밑이나 옆길을 지날 때는 알리지 않습니다. 건넜습니다는 다리 끝에서 들어서 반대쪽 끝까지 실제로 건넜을 때만 말씀드려, 나란한 옆 다리나 나들목 다리를 지날 때 잘못 말하지 않습니다. 띄어쓰기만 다른 같은 이름의 나들목과 휴게소는 한 번만 알려 드립니다. 둘, 고속도로 곁. 시속 50킬로미터 넘게 달릴 때 앞에 휴게소나 졸음쉼터가 있으면 1에서 2킬로미터 앞에서 몇 킬로미터 앞에 무슨 휴게소가 있습니다라고, 나들목, 분기점, 요금소는 곧 무슨 나들목입니다라고 한 번 알려 드립니다. 셋, 고장 경계. 시, 군, 구가 바뀌면 경기도 여주시에 들어섰습니다처럼 한 번 알려 드립니다. 끄고 켜기는 설정 탭 말하기 설정의 지도 알림에서 합니다. 처음에는 켜져 있습니다. 지도 알림을 꺼도 터널 알림은 그대로 나옵니다. 오픈스트리트맵은 누구나 고쳐 그리는 지도라 곳에 따라 빠진 다리나 이름이 있을 수 있습니다. 2.516.9부터 시와 군이 바뀌는 고장 경계는 한 번만 말씀드립니다. 지도 알림이 들어섰다고 말씀드렸으면 2분 안에 지나는 고장 알림이 같은 말을 되풀이하지 않습니다.",   // 2.88.0 (261101-A76, 이사장님 지시 2026-11-01)
            "걸을 때 지도 알림(시험 중) — 계단, 횡단보도, 출입구" to "걸으실 때 오픈스트리트맵 지도에 적힌 것을 미리 알려 드립니다. 시험 중이라 처음에는 꺼져 있고, 설정 탭 말하기 설정의 걸을 때 지도 알림(시험 중)을 누르면 켜집니다. 하나, 길. 20미터 앞의 계단은 오르는지 내려가는지, 계단 수, 손잡이가 몇 시 방향에 있는지를 알려 드리고, 육교, 지하도, 오르막과 내리막 경사로도 알려 드립니다. 보도가 없는 길에 들어서면 보도가 없는 길입니다, 차를 조심하십시오라고 합니다. 둘, 건너기. 15미터 앞의 횡단보도는 신호등, 음향신호기, 점자블록이 있는지, 턱이 낮은지 높은지, 가운데 쉬어 가는 섬이 있는지를 알려 드립니다. 횡단보도 40미터 안에 공식 교차로가 있으면 그 이름을 붙여 서울역앞교차로 횡단보도입니다처럼 말합니다. 셋, 시설. 25미터 안의 엘리베이터, 지하철 출입구 번호와 엘리베이터 출구, 화장실과 장애인 화장실, 버스 정류장의 지붕과 의자, 건물 출입구와 문의 생김새를 알려 드립니다. 얼마나 자세히가 자세히이면 음수대와 의자도 알려 드립니다. 지하철 출구에 역 이름이 빠져 있으면 400미터 안의 가장 가까운 역 이름을 붙여 서울역 15번 출구입니다처럼 말합니다. 방향은 시계 방향으로 말하고, 뒤에 있는 것은 말하지 않으며, 한 번 알린 것은 다시 말하지 않습니다. 점지도를 따라 걸을 때와 위성으로 걸을 때 모두 돕니다. 오픈스트리트맵은 누구나 고쳐 그리는 지도라 빠지거나 틀린 곳이 있을 수 있으니, 늘 흰지팡이와 귀로 함께 살피십시오.",   // 2.88.0 (261101-A76, 이사장님 지시 2026-11-01)
            "지나는 교차로 알림 — 교차로 이름과 다음 교차로" to "차나 버스로 가시다가 이름 있는 교차로를 지나면 서울역앞교차로를 지났습니다. 다음은 숭례문앞교차로입니다처럼 한 번 알려 드립니다. 교차로 이름은 국토교통부가 관리하는 표준노드링크(국가교통정보센터에서 공개)의 공식 이름을 쓰고, 공식 이름이 사거리, 교차로, 네거리, 나들목, IC처럼 교차로 이름일 때만 말합니다. 다음 교차로는 가시는 쪽 20도 안, 700미터 안에 있는 것만 알려 드리고, 찾지 못하면 지났습니다만 말합니다. 말과 말 사이는 15초 넘게 띄우고, 같은 교차로는 10분 안에 다시 말하지 않습니다. 멈췄다가 지나는 교차로는 차가 멈췄을 때 안내가 알려 드립니다. 설정 탭 말하기 설정의 지나는 교차로 알림으로 켜고 끌 수 있고, 처음에는 켜져 있습니다. 지도 알림이 켜져 있어야 돕니다.",   // 2.88.0 (261102, 이사장님 승인 「1」)
            "차가 멈췄을 때 — 교차로 이름과 멈춘 까닭" to "차나 버스로 가시다가 10초 넘게 멈추면 왜 섰는지 짐작해 알려 드립니다. 버스 정류장이면 무슨 정류장에 멈춰 있습니다라고 합니다. 교차로 앞이면 국토교통부 표준노드링크의 공식 교차로 이름(50미터 안에 있을 때만, 없으면 오픈스트리트맵 이름)과, 몇 갈래 길이 만나는지를 셈한 삼거리, 사거리, 오거리를 붙여 한남대교남단 사거리 앞에 멈춰 있습니다처럼 말하고, 이름이 없으면 이름 없는 사거리라고 합니다. 그 교차로에 신호등이 있으면 신호를 기다리는 것 같습니다라고 하고, 3분 넘게 서 있으면 신호보다 오래 서 있습니다, 차가 밀리는 것 같습니다라고 합니다. 교차로도 정류장도 아닌 곳에서 서면 차가 밀려 멈춘 것 같습니다라고 하고, 5분 동안 세 번 넘게 서며 800미터도 못 가면 길이 막히고 있습니다라고 한 번 알려 드립니다. 다시 움직여 그 교차로를 지나면 무슨 사거리를 지났습니다라고 합니다. 서울에서는 서울시 실시간 도로 소통 정보로 그 길의 지금 속도를 함께 알려 드립니다. 보기를 들면 올림픽대로 잠실 쪽은 지금 시속 12킬로미터로 막히고 있습니다처럼 말하고, 시속 15킬로미터 아래는 막히고 있습니다, 25킬로미터 아래는 천천히 가고 있습니다, 그 위는 잘 빠지고 있습니다라고 합니다. 이것은 폰이 아는 것으로 짐작한 것이라 틀릴 수 있습니다. 교차로 이름과 신호등은 지도 알림을 켜 두셨을 때 쓰고, 꺼 두시면 예전처럼 사거리 앞에 멈춰 있습니다만 말합니다.",   // 2.88.0 (261102, 이사장님 지시 2026-11-02)
            "듣기 예약 — 정한 시각에 라디오 틀기" to "음악·방송 첫 화면의 듣기 예약에서 정한 시각에 라디오를 틀게 하실 수 있습니다. 새 듣기 예약 만들기 펼치기를 누르시고 틀 시각(7시, 6시 반, 0730처럼), 되풀이(날마다, 평일만, 주말만, 한 번만), 방송, 끌 때(그대로, 30분 뒤, 1시간 뒤, 2시간 뒤)를 고른 뒤 이대로 예약하기를 누르십시오. 그 시각이 되면 길눈이 꺼져 있어도, 최근 앱에서 밀어 닫으셨어도 폰이 길눈을 깨워 손대지 않아도 그 방송이 나오고, 알림 칸에 길눈 방송이 떠 화면이 꺼져도 이어집니다. 듣기 예약 화면 맨 위에 길눈이 꺼져 있어도 튼다는 말이 나오면 준비가 된 것입니다. 알람 및 리마인더 허락이 꺼져 있다는 말과 정확한 시각에 틀게 허락하기 단추가 나오면 눌러 허용을 켜 주십시오. 허락 전에는 몇 분 늦을 수 있습니다. 설정의 앱 정보에서 강제 중지를 누르시면 다음에 길눈을 열 때까지 예약이 울리지 않습니다. 예약 줄을 누르면 잠시 끄거나 다시 켜고, 지금 틀어 보기로 그 방송을 바로 들어 보시고, 이 예약 지우기로 지웁니다. 끄기 예약은 지금 나오는 방송을 15분, 30분, 1시간, 1시간 반 뒤에 끕니다. 말로 하기에서 매일 7시에 MBC 표준FM 틀어 줘, 평일 아침 6시 반 KBS 1라디오 예약, 내일 6시에 라디오 틀어 줘, 30분 뒤에 라디오 꺼 줘, 듣기 예약 알려 줘, 듣기 예약 지워 줘라고 하셔도 됩니다. 통화 중이면 틀지 않습니다.",   // 2.80.0 (261027-A68, 이사장님 승인 2026-10-27) · 2.99.0 꺼져 있어도(261123-A89)
            "일정 — 듣기와 넣기, 고치기, 아침 브리핑, 떠날 시각" to "설정 탭의 일정에서 폰 달력의 일정을 듣고 넣으실 수 있습니다. 일정은 길눈이 따로 담지 않고 폰 달력(구글 캘린더)에 담기므로 폰을 바꾸셔도 남고, 폰 달력에 들어 있는 다른 일정도 함께 들으실 수 있습니다. 처음 한 번 달력 허락하기를 누르고 허용을 눌러 주십시오. 일정 내용은 폰 밖으로 보내지 않습니다. 오늘 일정 듣기, 내일 일정 듣기, 이번 주 일정 듣기 단추가 있고, 일정 넣기 펼치기에서 제목, 장소, 날짜, 시각(또는 하루 종일), 길이, 되풀이를 넣고 이대로 넣기를 누르시면 됩니다. 길눈이 넣은 일정은 한 시간 전과 30분 전에 폰 달력이 알려 드립니다. 다가오는 일정 목록에서 일정을 누르시면 그곳으로 가는 길 고르기 화면을 열거나, 시각과 날짜를 바꾸거나, 지우실 수 있습니다. 고치기와 지우기는 길눈에서 넣은 일정만 되고, 다른 곳에서 넣은 일정은 읽기만 합니다. 지운 일정은 하루 안에 방금 지운 일정 되살리기로 되살립니다. 말로 하기에서 오늘 일정 알려 줘, 내일 뭐 있어, 이번 주 일정, 다음 주 일정, 다음 일정, 내일 오후 2시 국립극장 회의 넣어 줘, 매주 화요일 오전 10시 회의 넣어 줘, 내일 회의 3시로 바꿔 줘, 금요일 회의 월요일로 옮겨 줘, 금요일 점심 약속 지워 줘, 방금 지운 일정 되살려 줘라고 하셔도 됩니다. 넣기, 바꾸기, 지우기는 반드시 한 번 읽어 드리고 네를 들은 뒤에 합니다. 오전과 오후를 말하지 않으시면 1시부터 6시는 오후로 알아듣고, 읽어 드릴 때 바로잡으실 수 있습니다. 맞는 일정이 여럿이면 번호를 붙여 읽고 몇 번인지 여쭙니다. 아침 브리핑을 켜 두시면 정한 시각(날마다, 평일만, 주말만)에 폰이 길눈을 깨워 오늘 날짜, 날씨, 오늘 일정, 첫 일정 떠날 시각을 읽어 드리고, 그 무렵에 듣기 예약으로 라디오를 걸어 두셨으면 이어서 틉니다. 아침 브리핑 7시로 해 줘, 아침 브리핑 꺼 줘, 아침 브리핑 들려 줘라고 하셔도 됩니다. 떠날 시각 알림을 켜 두시면 앞으로 24시간 안의 장소가 있는 일정마다 지금 자리에서 그곳까지 걸리는 시간을 어림해, 떠나실 시각 15분 전과 떠나실 시각에 알려 드리고, 떠나실 시각에는 길 안내를 시작할지 여쭙니다. 네 하시면 그곳으로 가는 안내를 시작합니다. 어림은 곧은 거리로 셈하므로 실제 길과 차편에 따라 다를 수 있고, 여유는 10분, 20분, 30분 가운데 고르십니다. 장소 이름을 길 찾기에서 찾지 못하면 그렇다고 말씀드리고 일정 알림만 드립니다. 정확한 시각에 알리게 허락하기 단추가 보이면 눌러 알람 및 리마인더를 허용해 주십시오. 일정이라는 말이 붙은 말과 날짜·시각이 붙은 넣기·바꾸기·지우기 말을 일정으로 알아듣습니다. 라디오, 방송, 정기 호출, 콜이 들어간 말은 일정으로 알아듣지 않지만, 오늘 오후 2시 복지콜처럼 날짜나 오전·오후, 시각과 이름만 말씀하시면 일정으로 넣을지 여쭙니다. 말로 고치는 법은 도움말의 일정 말로 고치기를 보십시오.",   // 2.81.0 (261027-A69, 이사장님 승인 2026-10-27)
            "일정 말로 고치기 — 번호로 고르기, 제목, 장소, 내용" to "일정을 말로 듣고 고치실 때의 말입니다. 오늘 일정 알려 줘, 오늘 일정 검색, 내일 일정 확인처럼 말씀하시면 읽어 드리고, 일정이 둘 넘으면 첫째, 둘째 번호를 붙입니다. 그 번호로 고르실 수 있습니다. 둘째 일정 알려 줘라고 하시면 그 일정을 적어 둔 내용까지 자세히 읽어 드립니다. 제목은 첫째 일정 제목 복지콜로 바꿔 줘, 장소는 둘째 일정 장소 국립극장으로 바꿔 줘, 내용은 그 일정 내용 추가해 줘, 휠체어 탑승처럼 말씀하십니다. 그 일정 내용 읽어 줘, 그 일정 내용 지워 줘도 됩니다. 그 일정, 방금 넣은 거라고 하시면 바로 앞에 말한 일정을 가리킵니다. 오늘 2시 일정 수정해 줘처럼 무엇을 바꿀지 말하지 않으시면 시각, 날짜, 제목, 장소, 내용 가운데 무엇을 바꿀지 여쭙니다. 새 제목이나 내용을 말하지 않으시면 먼저 여쭙고, 바꾸기 전에 한 번 읽어 드리고 네를 들은 뒤에 바꿉니다. 되풀이 일정의 제목, 장소, 내용은 모든 회가 바뀝니다. 일정을 넣으실 때 제목을 말하지 않으시면 무슨 일정인가요 하고 여쭙고, 이름 없는 일정은 넣지 않습니다. 두시, 열한 시 반, 두 시 삼십 분처럼 우리말로 시각을 말씀하셔도 알아듣습니다. 길눈이 무엇을 여쭙는 중이라도 오늘 일정 알려 줘처럼 새로 시키시면 새 말씀부터 따릅니다. 묻는 것을 그만두시려면 그만이라고 말씀하십시오. 일정 말을 다 알아듣지 못하면 일정에서 하실 수 있는 말을 알려 드리고, 일정 도움말이라고 하셔도 들려 드립니다. 적어 둔 내용은 일정 화면의 다가오는 일정에서 그 일정을 누르셔도 보입니다.",   // 2.82.0 (261027-A70, 이사장님 승인 2026-10-27 「순서대로 모두 고쳐」)
            // 2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」, 아이폰 2.118.0과 같음)
            "말로 하기 — 날씨 묻기" to "말로 하기에서 날씨를 여러 가지로 물으실 수 있습니다. 날씨 어때, 내일 날씨, 모레 비 와, 토요일 날씨, 이번 주 날씨, 주말에 눈 와처럼 날을 말씀하시고, 부산 날씨처럼 도시 이름을 붙이시면 그 도시 날씨를 알려 드립니다. 우산 챙겨야 해, 오늘 추워, 뭐 입을까, 바람 많이 불어, 자외선 어때, 습도 어때, 미세먼지 어때처럼 물으시면 물으신 것부터 답합니다. 도시를 찾지 못하면 서울 날씨를 알려 드리고 그렇다고 말씀드립니다.",
            "말로 하기 — 다른 앱 열기" to "길눈을 부른 뒤 AI 점자도서관 실행, LVD 방송 열어, 자봉 켜, 투어스튜디오 열어, 카카오톡 켜 줘, 카카오맵 열어, 네이버 지도 열어, 유튜브 열어처럼 말씀하시면 그 앱을 엽니다. 실행, 열어, 켜, 들어가 같은 말을 붙이시거나 도서관 앱처럼 앱을 붙여 말씀하십시오. 이 폰에 그 앱이 없으면 플레이 스토어의 그 앱 쪽을 열어 드립니다. 화면이 꺼져 있으면 다른 앱을 열 수 없어, 그 사실을 말씀드리고 화면을 켜시는 즉시 엽니다.",   // 2.504.0 (261213-A110, 이사장님 승인)
            "말로 하기 — 길눈에 없는 기능" to "메일, 알람, 연락처, 집안 전등과 기기, 목록 만들기, 요리법, 환율과 주식, 계산, 게임, 팟캐스트와 오디오북, SNS 글 올리기, 음식 주문, 영화 상영, 도로 교통 상황, 폰 소리 크기는 아직 길눈에 없는 기능입니다. 이런 말씀을 하시면 곳 이름으로 찾지 않고 아직 없다고 바로 말씀드리고, 쓸 수 있는 다른 길이 있으면 함께 알려 드립니다. 알람 대신 내일 아침 7시 기상 일정 넣어 줘, 불이 켜졌는지는 불 켜져 있어, 소리 크기는 폰 옆의 음량 단추입니다. 택시 불러 줘라고 하시면 카카오 T 앱을 열어 드립니다. 가실 곳이 정해져 있으면 그 이름을 복사해 두니 카카오 T 도착지 칸에 붙여 넣으시면 되고, 호출과 결제는 카카오 T에서 직접 하십니다. 카카오 T가 없으면 앱 장터의 카카오 T를 열어 드립니다. 30초 안에 다시 부르셔도 한 번만 엽니다. 화면이 꺼져 있으면 다른 앱을 열 수 없어 그 사실을 말씀드리고, 화면을 켜시는 즉시 카카오 T가 열립니다. 가실 곳 없이 택시 타자, 택시 탈래라고 하셔도 택시 부르기로 받습니다. 이 지역에서 전화로 부를 수 있는 장애인 콜도 함께 알려 드립니다. 타시면 택시 탔어라고 말씀하시면 드라이빙 모드가 택시 요금을 셉니다. 하신 말씀은 기록해 두었다가 다음에 기능을 넣을 때 참고합니다.",
            // 2.86.0 (261029-A74, 이사장님 승인 2026-10-29 「1」, 아이폰 2.122.0과 같음)
            "방송 — 문자 알림 뒤 저절로 이어 듣기" to "라디오, TV, 음악을 듣는 동안 문자 알림처럼 짧게 소리가 끊기면 알림이 끝난 뒤 저절로 이어 틉니다. 화면을 끈 채로 들으셔도 됩니다. 이어폰이 빠졌을 때와 다른 앱이 소리를 오래 가져갔을 때는 남에게 소리가 새지 않게 멈춘 채로 두니, 다시 틀기를 눌러 주십시오. 통화 중에 이어폰 단추를 누르면 폰이 전화를 끊을 수 있습니다. 이것은 폰의 기능이니 통화 중에는 이어폰 단추를 누르지 않도록 조심해 주십시오.",
            "방송의 권리" to "길눈의 라디오와 TV는 각 방송사가 인터넷으로 공개한 공식 방송을 연결해 드리는 것입니다. 방송과 그 안의 프로그램, 음악의 권리는 모두 각 방송사와 권리자에게 있습니다. 길눈은 방송을 녹음하거나 저장하지 않습니다. 방송사가 연결을 원하지 않으시면 알려 주시는 대로 바로 내립니다. 문의는 사단법인 한국시각장애인현장영상해설협회 02-363-4455, ada015@naver.com 으로 해 주십시오.",
            // 2.85.0 (261028-A73, 방클 쪽지 2026-10-28·이사장님 지시, 아이폰 2.120.0과 같음)
            "TV와 라디오 — 분류로 고르기" to "음악·방송 탭의 TV 보기와 라디오 듣기는 채널을 분류로 나눠 보여 드립니다. TV는 지상파, 지역 SBS와 MBC, 교육, 공공과 문화, 홈쇼핑, 종교 여섯 가지, 라디오는 KBS, MBC, SBS, EBS, CBS, 뉴스와 교통, 국악과 종교, 그 밖에 여덟 가지입니다. 화면을 여시면 지금 트시는 채널이나 지난번 채널의 분류가 먼저 열리고, 맨 위에 분류 이름과 채널 수, 그 아래 다른 분류 고르기 단추, 그 아래 채널 다섯씩이 있습니다. 다른 분류 고르기를 누르시면 분류 단추들이 나오고, 하나를 고르시면 그 분류의 채널이 나옵니다. 방송을 트는 동안 앞 채널, 다음 채널은 같은 분류 안에서만 넘어갑니다. 홈쇼핑을 보시다 다음을 누르시면 다음 홈쇼핑으로 넘어갑니다.",
            "말로 하기 — 새 TV 채널과 분류 이름" to "하이 길눈을 부르신 뒤 채널 이름을 말씀하시면 TV를 틉니다. 케이엔엔, 케이비씨, 유비씨, 광주 엠비씨, 대전 엠비씨, 방송대, 오유엔, 케이티비, 국민방송, 엔비에스, 국악방송 티비, 씨제이 온스타일, 지에스샵, 현대홈쇼핑, 롯데홈쇼핑, 엔에스 홈쇼핑, 공영쇼핑, 홈앤쇼핑, 신세계쇼핑, 더블유 쇼핑, 쇼핑엔티, 불교 티비, 비티엔, 순복음, 아가페 방송처럼 말씀하시면 됩니다. 홈쇼핑 틀어 줘, 종교 방송 틀어 줘, 지상파 틀어 줘, 교육 티비처럼 분류 이름을 말씀하시면 그 분류의 채널 이름을 모두 알려 드리고 어느 것을 트실지 여쭙니다. 서울 SBS는 아직 없어 SBS를 말씀하시면 지역 SBS 채널을 알려 드립니다. 뉴스 채널은 아직 TV 목록에 없습니다.",
            // 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음)
            "말로 하기 — 사용법 동영상 보기" to "말로 하기에서 사용법을 물으시면 사용법 동영상을 틀어 드립니다. 음향신호기 사용법 알려 줘, 말로 적은 나만의 길 어떻게 써, 즐겨찾기 사용법처럼 기능 이름과 함께 물으시면 그 편을 찾아 틀어 드릴까요라고 여쭙고, 네라고 하시면 바로 틉니다. 사용법이 뭐야, 동영상 보기, 어떻게 하는 거야처럼 기능 이름 없이 물으시면 어느 기능이 궁금한지 여쭙습니다. 기능 이름을 말씀하시거나, 처음부터 보시려면 처음이라고 하십시오. 동영상을 보시는 동안 말로 하기로 그만이라고 하시면 닫고, 다음 편이라고 하시면 다음 편을, 다시라고 하시면 처음부터 틉니다. 길 안내 중에는 어떻게 가야 돼처럼 길을 묻는 말과 섞이지 않게, 사용법, 동영상, 강의라는 말이 든 때만 동영상으로 연결합니다.",   // 2.502.0 (261205, 이사장님 발안·승인 「1」)
            "말로 하기 — 사진 찍어 줘" to "말로 하기에서 사진 찍어 줘, 찍어서 알려 줘, 길눈이 찍어서 알려 줘, 내 앞에 있는 거 사진 찍어 줘, 이거 찍어서 읽어 줘라고 하시면 사진 읽어 주기를 엽니다. 사진 찍어 읽어 주기 단추를 두드려 찍으시면 우리 형식으로 설명해 드립니다. 띄어 말씀하셔도 붙여 말씀하셔도 같게 알아듣습니다.",
            "말로 하기 — ○○까지 얼마나 걸려" to "가실 곳을 정하지 않으셨어도 여기서 서울역까지 시간이 얼마나 걸릴까, 국립극장까지 얼마나 걸려처럼 ○○까지를 붙여 물으시면 그곳을 찾아, 지금 자리에서 차로 몇 킬로미터에 지금 길 상황으로 몇 분, 걸으시면 몇 분인지 알려 드리고 여기로 안내할까요라고 여쭙니다. 네라고 하실 때만 길 안내를 시작하고, 묻기만 하셨을 때는 시작하지 않습니다. 걸어서 걸리는 시간은 차 길 거리로 어림한 것이라 실제와 다를 수 있습니다. 가시는 중에 얼마나 걸려, 얼마나 걸릴까, 시간이 얼마나라고 물으시면 지금 가시는 곳까지 걸리는 시간을 알려 드립니다.",
            "카메라 눈은 다른 일을 시키면 꺼집니다" to "지폐와 색깔 알아보기, 즉석 글자 읽기, 가리키고 말하기, 사람 감지, 상품 바코드 읽기, 빛 알아보기, 한마디 설명, 문 찾기, QR 찾기 같은 카메라 눈은 지금 하시는 그 일 하나에만 씁니다. 카메라 눈이 켜져 있을 때 말로 하기로 길 안내, 역 찾기, 날씨, 일정, 시간 같은 다른 일을 시키시거나, 화면에서 길 안내를 시작하시면 카메라 눈을 끄고 지폐와 색깔 알아보기를 껐습니다처럼 한 마디만 알려 드립니다. 다시 말해, 말 빠르게, 말 느리게, 말소리 꺼처럼 지금 쓰시는 기능을 다루는 말과, 다른 카메라 눈을 여는 말로는 끄지 않습니다. 길눈이 못 알아들은 말로도 끄지 않습니다. 음악, 라디오, TV, 방송은 그대로 틀어 둡니다. 발 앞 계단·턱 알림은 걷는 동안 지키는 안전 경고라 끄지 않습니다.",
            "점지도 등급 — A급, B급, C급" to "협회는 자원봉사자가 그린 점지도를 점검해 A급, B급, C급으로 매깁니다. A급은 점검을 통과해 안심하고 따라가셔도 되는 길입니다. B급은 고칠 곳이 몇 곳 있는 길로, 그 자리 15미터 앞에서 곧 이 점지도의 고칠 곳입니다라고 미리 알려 드리니 그 자리에서는 더 조심하십시오. C급은 아직 그리는 중인 길이라 참고만 하시고 주변을 더 살피며 걸으십시오. 점지도를 고를 때 목록 줄 끝에 몇 급인지 붙고, 따라 걷기를 시작할 때 끌 수 없는 말로 한 번 알려 드립니다. B급과 C급은 그린 분이나 다른 봉사자 누구든 보완할 수 있고, 보완해서 기준을 넘으면 등급이 저절로 오릅니다.",   // 2.79.0 (261026-A67)
            "대답 뒤 옆 사람 말은 넘깁니다(2.516.18)" to "길눈이 대답한 뒤에는 길눈아 하고 부르지 않으셔도 잠깐 이어 듣습니다. 이때 들린 말이 길눈 명령도 곳 이름도 아니면, 옆 사람과 나누신 말로 보고 말벗에게 보내지 않고 조용히 넘깁니다. 그런 말은 서버로도 보내지 않습니다. 말벗과 이야기를 나누시던 중이면 1분 동안은 전처럼 주고받습니다. 말벗에게 새로 물으실 때는 길눈아 하고 부른 뒤 말씀하십시오.",
            "가까운 버스 정류장 — 이름 없이 말씀하셔도(2.516.18)" to "가까운 버스 정류장 찾아 줘, 주변 정류장 어디야, 버스 정거장 알려 줘처럼 곳 이름 없이 말씀하시면 지금 계신 자리에서 가까운 버스 정류장 세 곳을 거리와 정류장 번호와 함께 불러 드리고, 가장 가까운 곳부터 방향과 거리를 말씀드린 뒤 안내할지 여쭙니다. 약수역 3번 출구 버스 정류장처럼 곳 이름을 붙이시면 그곳 둘레의 정류장을 찾습니다. 둘러보기 탭 둘레 찾기의 버스정류장도 이름, 정류장 번호, 거리 순으로 나옵니다. 정류장 번호는 자료에 있는 곳만 말씀드립니다.",
            "빠른 부름 — 하이 길눈을 더 빨리(2.516.19)" to "설정의 말하기 설정에 있는 빠른 부름을 켜시면 새 부름말 감지기로 듣습니다. 처음은 꺼져 있습니다. 하이 길눈과 길눈아만 가려 듣는 작은 감지기입니다. 말을 글자로 바꾸지 않고 소리 모양만 보고 가리므로 받아쓰기보다 먼저 알아들을 수 있습니다. 감지기가 못 알아들은 부름은 지금까지처럼 받아쓰기가 알아듣습니다. 소리는 폰 안에서만 셈하고 밖으로 보내지 않습니다. 길눈은 처음 켤 때 감지기가 이 폰에서 바르게 셈하는지 스스로 확인하고, 어긋나면 쓰지 않습니다. 감지기는 사람 목소리마다 알아듣는 정도가 다릅니다. 부르지 않으셨는데 자꾸 대답하거나 불러도 대답이 늦으면 건의 올리기로 알려 주십시오. 켜신 뒤 마이크에서 소리가 오지 않는 폰이면 길눈이 스스로 예전 방식으로 돌아갑니다. 2.516.19부터 녹음 화면이 달라졌습니다. 라디오나 음악이 나오는 동안에는 담지 않습니다. 삐 소리가 완전히 끝난 뒤에 말씀해 주십시오. 소리가 안 들어왔거나 다른 소리가 섞였으면 그 자리에서 알려 드리고 다시 담습니다. ",
            "버스로 가기 — 몇 번을 타고 어디서 내리는지(2.516.19)" to "버스로 가자라고 하시거나 가실 곳을 정하실 때 버스로라고 하시면, 한 번에 가는 버스를 찾아 몇 번 버스를 어느 정류장에서 타고 몇 정거장 뒤 어느 정류장에서 내리시는지 말씀드립니다. 그리고 그 정류장까지 걷는 안내를 시작합니다. 정류장에 닿으시면 번호를 여쭙지 않고 그 버스를 지켜보다가 오면 알려 드립니다. 타시면 정류장마다 이름을 알리고, 내리실 정류장 앞에서 하차 벨을 누르시라고 말씀드립니다. 잊으셨으면 몇 번 버스 타, 어디서 내려라고 다시 물어보십시오. 다른 버스를 타시려면 143번 탈 거야처럼 번호를 말씀하시면 바뀝니다. 버스 안에서는 정류장을 세어 나가지 않습니다. 정류장마다 따로 자리를 갖고 있어서, 지금 계신 자리에서 다음 정류장이 어디인지 그때그때 새로 찾습니다. 그래서 위성이 잠깐 끊기거나 정류장을 하나 놓쳐도 다음 정류장에서 저절로 맞고, 도중에 타셔도 그 자리부터 이어집니다. 몇 정거장 남았어, 지금 어디쯤이야라고 물으시면 다음 정류장과 남은 정거장을 알려 드립니다. 갈아타야 하는 길은 아직 찾지 못합니다. 그때는 한 번에 가는 버스를 찾지 못했다고 말씀드리고 가까운 정류장을 알려 드립니다. 밤 11시부터 새벽 6시까지는 심야버스를 먼저 찾습니다.",
            "커서 따라 읽기가 달라졌습니다(2.516.19)" to "모니터의 커서나 마우스가 가는 줄만 읽어 드리는 기능입니다. 커서 따라 읽어 줘라고 말씀하시면 켜지고, 커서 그만이라고 하시면 꺼집니다. 2.516.19부터 달라진 것입니다. 첫째, 커서가 같은 줄에 가만히 있으면 되풀이해서 읽지 않습니다. 그 줄의 글을 새로 치셔서 바뀌었을 때만 다시 읽습니다. 둘째, 켜시면 카메라가 보통 넓이로 바뀌어 모니터 글자가 더 크게 찍힙니다. 끄시면 쓰시던 넓이로 돌아갑니다. 셋째, 폰이나 안경이 흔들려 커서를 놓치면 커서를 놓쳤습니다라고 알려 드립니다. 그때 글자를 치시거나 마우스를 움직여 주시면 다시 찾습니다. 넷째, 커서 찾아 줘라고 하시면 켜 둔 채로 커서를 다시 찾습니다. 폰은 모니터 앞에 세워 두시는 것이 가장 잘 됩니다.",
            "짧은 인사말과 몇 시 방향(2.516.19)" to "고마워, 안녕, 사랑해처럼 짧은 인사말은 가게 이름으로 찾지 않고 인사로 받습니다. 읽어, 봐 줘라고만 하시면 카메라를 켜는 말을 알려 드립니다. 몇 시 방향이야라고 물으시면 지금 시각이 아니라 다음에 가실 쪽을 시계 방향으로 말씀드립니다. 안내 중이 아니면 안내 중이 아니라고 말씀드립니다. 시각은 지금 몇 시야라고 물어 주십시오. 짧게 읽어 줘라고 하시면 말 길이가 짧게로, 보통으로 읽어 줘라고 하시면 보통으로 바뀝니다. 길눈이 화면에 없을 때는 폰이 카메라를 열어 주지 않으므로, 폰 잠금을 풀고 길눈을 여신 뒤 눈 떠라고 말씀해 주십시오.",
            "말 길이 — 짧게, 보통, 자세히(짧게면 3시로처럼 방향 먼저)(2.516.18)" to "설정 탭의 말하기 설정에 있는 말 길이를 누를 때마다 짧게, 보통, 자세히로 바뀝니다. 처음은 보통입니다. 말로 짧게 말해, 말 짧게라고 하시면 짧게로, 보통으로 말해라고 하시면 보통으로, 자세히 말하기, 길게 말해라고 하시면 자세히로 바뀝니다. 짧게로 하시면 방향을 맨 앞에 두고 꾸밈말을 뺍니다. 예를 들어 3시 방향으로 벗어났습니다, 3시 방향으로 이동해 주세요는 3시로, 12시 방향에 출입문이 있습니다는 12시 출입문으로 말합니다. 걸음 수나 거리가 붙은 말은 걸음 수를 남깁니다. 큰 눈 해설도 3시 컵, 9시 문, 12시 사람 둘처럼 방향과 이름만 말합니다. 계단, 차, 장애물 같은 위험 경고는 어느 길이에서나 그대로 짧고 분명하게 말씀드립니다. 손이 이미 그 방향에 있는데 뒷말을 기다리지 않으시도록 만든 설정입니다. 자세히로 하시면 큰 눈이 물건의 크기, 모양, 재질, 색, 상태와 사람의 얼굴, 옷차림, 표정, 하는 일, 둘레 분위기까지 온전한 문장으로 풍부하게 말합니다. 보통은 지금까지처럼 말합니다. 사람마다 듣고 이해하는 방식이 다르니 편하신 길이를 고르십시오. 말 길이를 바꾸시면 점지도에서 벗어나실 때의 말 길이도 함께 바뀝니다. 점지도 말만 따로 바꾸시려면 점지도 경고 짧게라고 말씀하십시오.",
            "예약 — 먼저 네이버 예약이 있는지 보고, 식당 예약해 줘로도, 전화 연결 고침(2.516.17)" to "둘러보기에서 예약하기를 고르시면 길눈이 날짜를 여쭙기 전에 먼저 그곳에 네이버 예약이 있는지 알아봅니다. 알아보는 동안 가운데 음이 1초마다 납니다. 네이버 예약이 있으면 전처럼 날짜, 때, 시각, 인원을 여쭙니다. 네이버 예약을 받지 않는 곳이면 바로 그렇게 알려 드리고 1번 전화로 예약하기, 2번 다른 곳 찾기, 3번 그만두기 가운데 고르시게 합니다. 전화번호가 없는 곳이면 다른 곳 찾기와 그만두기만 있습니다. 식당 예약해 줘, 근처 맛집 예약하고 싶어, 호텔 예약해 줘처럼 곳 이름 없이 말씀하셔도 됩니다. 그러면 길눈이 가까운 그런 곳을 다섯 곳까지 찾아 번호로 불러 드리고, 고르신 곳으로 예약을 시작합니다. 이 말은 달력 일정으로 넣지 않습니다. 찾은 곳은 다섯 곳씩 불러 드립니다. 고르시는 중에 다음이라고 하시면 다음 다섯 곳을 불러 드리고, 태백산맥 찾아 줘처럼 가게 이름을 말씀하시면 3킬로미터 안에서 그 가게를 새로 찾습니다. 한 곳만 찾으면 바로 그곳으로 예약을 시작합니다. 일정에 넣으시려면 내일 오후 6시 식당 예약 일정 넣어 줘처럼 일정이나 넣어를 붙여 말씀하십시오. 전화로 예약하기를 고르시면 길눈이 먼저 연결되면 할 말을 들려 드립니다. 예를 들어 시각장애인입니다. 12월 29일 오후 6시에 2명 예약하고 싶습니다. 그 말이 끝나면 전화를 겁니다. 아이폰은 통화 확인 창이 뜨면 통화를 두 번 두드려 주십시오. 안드로이드는 전화 걸기를 허락해 두셨으면 바로 걸리고, 아니면 전화 화면이 열리니 아래쪽 가운데 통화 단추를 누르십시오.",
            "둘러보기에서 예약하기 — 식당, 카페, 병원, 숙박 등 찾은 곳에서 바로(2.516.14)" to "둘러보기 탭의 둘레 찾기에서 식당, 카페, 병원, 숙박 같은 곳을 찾으면 목록 이름마다 예약하기가 있습니다. 아이폰은 이름에서 위아래로 쓸어, 안드로이드는 이름을 길게 누르시거나 톡백 동작 메뉴에서 예약하기를 고르십시오. 목록을 찾은 뒤 30분 안에는 2번 예약해 줘, 약수식당 예약해 줘처럼 말로 하셔도 됩니다. 예약하기를 고르시면 길눈이 차례로 여쭙니다. 먼저 가실 날을 오늘부터 두 주 안에서 고르시고, 아침, 점심, 오후, 저녁 가운데 때를 고르신 뒤 30분 단위 시각을 고르십니다. 숙박이면 시각 대신 몇 박인지 여쭙니다. 마지막으로 함께 가시는 안내자나 활동지원사까지 모두 몇 분인지 고르십니다. 모두 번호로 말씀하시거나 단추를 누르시면 됩니다. 그러면 길눈이 그곳 이름과 동네로 네이버에서 그곳의 네이버 예약을 찾아 열고, 날짜와 시각, 인원을 말씀하신 대로 고릅니다. 말씀하신 시각에 자리가 없으면 고를 수 있는 시각을 읽어 드리고, 이름과 전화번호는 내 서류 보관함에 적어 두신 것으로 채우며, 꼭 필요한 동의만 합니다. 마지막에 그곳 이름과 날짜, 시각, 인원을 다시 말씀드리고 아직 예약되지 않았다고 알려 드리니, 이대로 예약하시려면 1번이라고 말씀하시거나 예약하기를 누르십시오. 길눈은 이 단추를 마음대로 누르지 않습니다. 네이버 로그인 화면이 나오면 아이디와 비밀번호는 직접 넣으십시오. 길눈은 보지도 저장하지도 않습니다. 결제가 필요한 곳은 결제 수단을 여쭙니다. 네이버 예약을 받지 않는 곳이면 그렇다고 알려 드리고, 전화로 예약하시겠는지 여쭈어 그곳에 전화를 걸어 드립니다. 처음 얼마 동안은 길눈이 예약 화면의 단추와 칸 이름만 기록해 더 잘 되도록 다듬습니다. 넣으신 이름이나 전화번호 같은 값은 기록하지 않습니다. 영화관과 공연장은 둘레 찾기의 그 밖에 펼치기 안에 따로 있습니다. CGV, 롯데시네마, 메가박스 영화관에서 예약하기를 고르시면 날짜를 따로 여쭙지 않고 그 회사 예매 화면을 열어, 고를 수 있는 영화와 시간, 자리 같은 것을 읽어 드리고 번호로 고르시게 합니다. 예매하기나 결제 단추는 한 번 더 여쭙고 누릅니다. 축제는 둘러보기 탭 가는 김에의 축제 목록에서도 예약하기를 고르실 수 있습니다.",   // 2.516.14 할일장 54 (아이폰과 같음)
            "여행 상품 찾기와 예약 — 당일 여행, 버스 투어, 시티투어, 테마 여행(2.516.14)" to "임실 당일 여행 찾아 줘, 강릉 버스투어 찾아 줘, 시티투어 예약해 줘, 테마 여행 찾아 줘처럼 말씀하십시오. 길눈이 먼저 함께 가시는 안내자나 활동지원사까지 모두 몇 분인지 여쭙고, 네이버에서 그 지역 당일 버스여행 상품을 찾아 여행사와 여행 상품을 파는 곳을 열 곳까지 읽어 드립니다. 번호로 고르시면 그 누리집을 열고, 화면에서 고를 수 있는 날짜, 상품, 탑승지 같은 것을 읽어 드리니 번호로 말씀하시거나 눌러 고르시면 됩니다. 고르실 때마다 다음 화면의 고를 것을 다시 읽어 드립니다. 예약하기, 결제하기 같은 마지막 단추는 한 번 더 여쭙고 누르며, 결제 화면이 나오면 등록하신 카드나 페이를 여쭙니다. 결제 단추는 직접 누르십시오. 여행사마다 화면이 달라 처음에는 읽는 것이 많을 수 있습니다. 길눈이 화면의 단추와 칸 이름만 기록해 자주 쓰시는 여행사부터 더 빠르게 다듬겠습니다. 넣으신 값은 기록하지 않습니다.",   // 2.516.14 할일장 56 (아이폰과 같음)
            "영화 상영표와 예매 — 롯데시네마(2.516.14)" to "근처 영화 뭐 해, 내일 영화 시간 알려 줘, 롯데시네마 건대입구 영화 뭐 해처럼 말씀하시거나, 둘레 찾기의 영화관 목록에서 롯데시네마의 예약하기를 고르십시오. 날짜를 말씀하지 않으셨으면 언제 보실지 먼저 여쭙습니다. 길눈이 가까운 롯데시네마 세 곳까지의 상영표를 받아, 상영 영화마다 몇 회 하는지와 가장 빠른 때, 관람 나이를 읽어 드립니다. 영화를 고르시면 상영 시각마다 영화관과 상영관, 남은 자리를 읽어 드리고, 시각을 고르시면 모두 몇 분이 보시는지, 자리는 가운데, 앞쪽, 뒤쪽, 통로 쪽 가운데 어디가 좋으신지 여쭙습니다. 그러면 롯데시네마 예매 화면을 열어 영화관, 날짜, 영화, 시각을 길눈이 차례로 고르고, 인원은 내 서류 보관함에 장애 정도를 적어 두셨으면 장애인 요금으로, 심한 장애면 동반 한 분까지 장애인 요금으로 넣습니다. 자리는 나란히 붙은 빈자리 가운데 말씀하신 쪽에서 골라 H열 7번, 8번처럼 알려 드립니다. 결제 화면으로 넘어가기 전에 영화와 시각, 인원, 자리를 다시 말씀드리고 여쭙니다. 결제는 등록하신 카드나 페이를 여쭙고, 결제 단추는 직접 누르십시오. 롯데시네마 로그인 화면이 나오면 회원은 아이디와 비밀번호를 직접 넣으시고, 아니면 비회원 예매라고 말씀하십시오. 길눈이 찾지 못한 차례가 있으면 그 화면에서 고를 수 있는 것을 읽어 드립니다. CGV와 메가박스는 아직 상영표 읽기 없이 예매 화면을 말로 누르기로 엽니다.",   // 2.516.14 할일장 57 (아이폰과 같음)
            "카드 찍어서 넣기 — 카드 번호를 외우지 못해도(2.516.14)" to "설정 탭의 내 서류 보관함, 중요 번호 적어 두기를 펼쳐 지문이나 화면 잠금으로 연 뒤 카드 찍어서 넣기를 누르십시오. 먼저 카드 앞면을 찍습니다. 카드를 앞면이 위로 오게 밝은 곳 탁자 위에 놓고, 폰을 카드 위 20센티쯤에서 화면이 위로 오게 나란히 드십시오. 서류 찍기처럼 조금 더 가까이, 3시 쪽으로 조금 같은 말과 띵 소리로 이끌고, 맞으면 저절로 찍습니다. 이어서 카드를 뒤집어 뒷면을 똑같이 찍습니다. 앞뒤 면에서 카드 번호, 유효기간, 뒷면 세 자리를 읽고, 카드사 이름이 보이면 카드 이름도 넣습니다. 카드 번호는 끝자리 셈이 맞는 번호만 받으니 잘못 읽은 번호는 담지 않습니다. 다 읽으면 끝 네 자리와 유효기간만 소리로 알려 드리고, 전체 번호는 읽지 않습니다. 사진은 만들지도 남기지도 않고 숫자만 이 폰 안 잠금 보관함에 담습니다. 비밀번호 앞 두 자리는 아시는 대로 그 카드 칸의 비밀번호 칸에 넣으시고 중요 번호 담기를 눌러 주십시오. 읽지 못한 칸이 있으면 무엇을 못 읽었는지 알려 드리니 다시 찍거나 직접 넣으시면 됩니다. 같은 카드를 다시 찍으면 그 카드 칸을 새로 고칩니다. 페이는 길눈에 적을 정보가 없습니다. 예매 결제 수단 펼치기에서 쓰시는 페이만 씀으로 바꾸시면 등록이 끝나고, 결제할 때는 늘 하시던 대로 그 페이 앱에서 얼굴로 승인하시면 됩니다.",   // 2.516.14 할일장 53 (아이폰과 같음)
            "예매 결제 수단 — 카드와 페이, 말로 고르기(2.516.14)" to "비행기 예매는 결제까지 길눈이 해 드립니다. 결제 화면에 닿으면 항공사, 날짜, 시각, 금액, 카드를 읽어 드리고 결제할까요 하고 여쭙니다. 1번 결제하기를 고르시거나 결제해라고 말씀하시고 얼굴이나 폰 암호로 확인하시면, 길눈이 칸을 채우고 결제 단추를 한 번만 누릅니다. 2번 결제하지 않기를 고르시거나 결제 안 해라고 하시면 돈이 나가지 않고, 예약은 시간이 지나면 저절로 풀립니다. 금액이 바뀌었거나 빈 칸이 있거나 확인이 되지 않으면 누르지 않습니다. 결제가 끝나면 예약 번호를 읽어 드립니다. 이렇게 하시려면 설정의 내 서류 보관함에 카드 이름, 번호, 유효기간, 비밀번호와, 적어 두기에 이름, 생년월일, 이메일을 적어 두셔야 합니다. 시외버스도 같은 방법으로 결제까지 해 드립니다. 혼자 가시는지 동행인과 가시는지 먼저 여쭙고, 두 분이면 자리를 하나씩 두 번 여쭙니다. 카드 화면에 닿으면 길눈이 카드 회사를 고르고, 카드 주인 본인 인증을 무엇으로 하실지 1번 휴대폰, 2번 카카오뱅크, 3번 토스로 여쭙니다. 열린 창에서 인증을 끝내시면 길눈이 차편과 금액, 카드를 읽어 드리고 결제할까요 하고 여쭙니다. 인증을 그만두시려면 인증 그만이라고 하십시오. 시외버스 예매 누리집에는 장애인 할인이 없습니다. 비행기와 시외버스가 아닌 예매는 다음과 같습니다. 예매하다 결제 화면에 닿으면 길눈이 등록하신 결제 수단을 여쭙니다. 예를 들어 1번 신한카드 끝 네 자리 1 2 3 4, 2번 카카오페이, 3번 직접 하기처럼 말씀드리고, 1번, 신한카드로, 카카오페이로라고 말씀하시거나 단추를 누르시면 됩니다. 등록하신 것이 하나뿐이면 묻지 않고 그것으로 합니다. 등록은 설정 탭의 내 서류 보관함에서 합니다. 카드는 중요 번호 적어 두기의 결제 카드에 카드 이름, 번호, 유효기간, 비밀번호 앞 두 자리를 적어 두시면 그 가운데 세 장까지 씁니다. 카드 번호를 외우지 못하시면 카드 찍어서 넣기로 앞뒤 면을 찍어 담으시면 됩니다. 페이는 길눈에 적을 정보가 없고, 예매 결제 수단 펼치기에서 쓰시는 것만 씀으로 바꾸시면 등록이 끝납니다. 카드를 고르시면 얼굴이나 지문, 화면 잠금으로 본인 확인을 한 뒤, 정해 둔 진짜 결제 화면에서만 카드사를 고르고 카드 칸을 채웁니다. 주소가 다른 화면이면 넣지 않고 알려 드립니다. 폰에 화면 잠금이 없으면 카드를 채우지 않습니다. 다 채우면 금액을 확인하시고 결제 단추를 직접 누르십시오. 길눈은 결제 단추를 누르지 않습니다. 페이를 고르시면 그 페이를 골라 드리고, 결제하기를 누르시면 그 페이 앱이 열려 승인만 하시면 됩니다. 카드 번호는 이 폰 안의 잠금 보관함에만 있고, 서버나 기록에 보내지 않으며 소리로 읽지도 않습니다. 결제 화면은 누리집마다 달라 칸을 다 채우지 못할 수 있습니다. 그때는 채우지 못했다고 알려 드리니 직접 넣어 주십시오.",   // 2.516.14 할일장 52 (아이폰과 같음)
            "고속버스·시외버스·여객선·비행기 예매 도우미 — 길눈이 자리까지 채워 드립니다" to "버스와 배는 떠나는 시각마다 번호를 붙여 읽어 드립니다. 1번처럼 번호만 말씀하시면 됩니다. 다음이라고 하시면 다음 번호들을 읽어 드리고, 도중에 멈추셨으면 이어서 하자라고 말씀하시면 고르던 것을 다시 여쭙니다(2.516.21). 말로 고속버스나 시외버스를 찾은 뒤 17시 차 예매해 줘처럼 시각을 말씀하시면(찾은 뒤 20분 안에는 오전 10시, 10시 차, 여섯 시 반 거로 해 줘처럼 시각만 말씀하셔도 됩니다. 오전·오후 없이 6시 차라고 하시면 그 시각 차가 없을 때 오후 6시로 봅니다. 몇 시에 있어라고 하시면 빈자리 있는 시각을 오전·오후로 읽어 드립니다. 시외버스 타자, 고속버스 타고 갈래라고 하셔도 표 찾기를 시작하고, 표를 묻는 중에 시리야, 길눈아 같은 부르는 말이 들리면 대답으로 받지 않고 다시 여쭙니다), 길눈 안에 그 버스의 예매 화면이 열리고 길눈이 출발지, 도착지, 날짜, 그 시각 차편, 어른 1명을 대신 채웁니다. 누리집이 출발일이 맞는지 물으면 길눈이 대신 예라고 답합니다. 좌석 화면이 나오면 빈 자리가 모두 몇 석이고 앞쪽부터 몇 번이 비었는지 말씀드리고, 화면 위에 빈 자리 번호 단추가 나옵니다. 5번처럼 자리 번호를 말씀하시거나 번호 단추를 누르시면 그 자리를 잡고 다음 화면으로 넘어갑니다. 앞자리, 아무 자리라고 하시면 맨 앞 빈 자리를 잡고, 빈 자리가 아닌 번호를 말씀하시면 빈 자리를 다시 알려 드립니다. 고속버스는 요금을 듣고 선택완료를 고르시면 비회원으로 예매할지, 회원으로 로그인할지 여쭙니다. 비회원으로 예매를 고르시면 설정의 내 서류 보관함, 적어 두기에 적어 두신 휴대폰 번호와 생년월일을 길눈이 채웁니다. 약관을 읽어 드리면 동의라고 말씀하시고, 문자로 온 인증번호 여섯 자리를 칸에 넣으십시오. 확인은 길눈이 누릅니다. 이어서 금액을 읽어 드리고 네이버페이로 결제, 토스페이로 결제, 결제하지 않기 가운데 여쭙니다. 고르시면 결제 창이 열리니, 그 창에서 본인 승인을 하십시오. 이 누리집은 비회원의 카드 번호 결제를 받지 않아, 네이버페이나 토스페이에 카드를 먼저 등록해 두셔야 합니다. 결제 창을 그만두시려면 새 창 닫기를 누르십시오. 시외버스는 생년월일과 휴대폰 번호까지 길눈이 채우고, 카드 번호와 유효기간, 카드 비밀번호 앞 두 자리는 직접 넣으십시오. 여객선은 비상연락처와 결제를 직접 하시고, 목포와 제주를 다니는 큰 배는 예매 화면이 달라 길눈이 아직 채우지 못합니다. 시외버스는 자리를 고르면 곧바로 카드 정보 화면이 나오고, 시외버스 좌석은 좌측 운전석쪽인지 우측 출입문쪽인지도 함께 말씀드립니다. 이 화면은 버스 누리집 그대로라 톡백로 읽을 수 있습니다. 고속버스와 시외버스 인터넷 예매에는 장애인 할인이 없습니다. 고속버스는 일반, 초등생, 보훈 표만, 시외버스는 어른, 아동, 중고생, 보훈 표만 있어서, 길눈이 자리를 여쭐 때 이것을 함께 알려 드립니다. 직접 하실 차례에 누리집이 무엇을 물으면 화면 위에 예와 아니요 단추로 띄워 드립니다. 여객선은 목포에서 홍도 가는 여객선 모레 찾아 줘처럼 찾은 뒤 7시 50분 배 예매해 줘라고 말씀하시면, 길눈 안에 가보고싶은섬 예매 화면이 열리고 길눈이 출발지, 도착지, 날짜(편도), 그 시각 배, 남은 자리가 있는 객실까지 대신 고르고 객실 이름, 1인 요금, 남은 자리를 말씀드립니다. 그 배가 인터넷으로 매진이면 자리가 있는 다른 배 시각과 선사 전화번호를 알려 드립니다. 말씀하신 시각의 배가 예매 목록에 없으면 결항이거나 인터넷으로 팔지 않는 배일 수 있다고 말씀드리고, 예매할 수 있는 배를 번호와 함께 읽어 드립니다. 번호나 시각으로 말씀하시면 그 배로 채웁니다. 다음에 여정 안내를 읽어 드리면, 듣고 동의라고 말씀하시거나 화면 위 동의하고 다음 단추를 누르십시오. 회원으로 진행할지 물으면 회원 또는 비회원이라고 말씀하십시오. 비회원이 더 간단합니다. 내 서류 보관함에 장애 정도와 생년월일을 적어 두셨으면 길눈이 승객 칸을 채우고 그 장애 정도에 맞는 본인 할인을 저절로 고릅니다. 적어 두지 않으셨으면 승객 정보 화면에서 대표자 생년월일 여덟 자리를 먼저 넣으신 뒤, 화면 위 중증 장애인 본인, 중증 장애인 동반자, 경증 장애인 본인, 할인 없음 단추 가운데 고르시면 길눈이 할인종류 칸에 대신 넣고, 그 선사의 할인 안내(예: 중증 50퍼센트, 경증 20퍼센트, 출발 당일 복지카드 확인)를 읽어 드립니다. 할인율은 선사마다 다릅니다. 이름, 성별, 연락처는 직접 넣으시고 등록과 다음을 누른 뒤 결제하십시오. 여객선 인터넷 예매는 출항 90일 전부터 1일 전까지이고, 오늘 배는 터미널 창구나 선사 전화로 하셔야 합니다. 배 운항 정보는 4~5일 뒤까지만 나와서, 그보다 먼 날이나 운항 정보에 없는 노선은 배가 없다고 끝내지 않고 그 까닭을 말씀드린 뒤 배 예매해 줘라고 하시면 예매 누리집에서 그날 배를 직접 찾아 시각, 배 이름, 남은 자리를 번호와 함께 읽어 드립니다. 1번, 또는 13시 40분처럼 말씀하시면 그 배로 객실까지 채웁니다. 그 항구에서 가려는 곳으로 가는 배가 인터넷 예매에 없으면, 그 항구에서 인터넷으로 예매할 수 있는 곳들을 알려 드립니다. 그날 배가 쉬거나 예매할 수 없는 날이면 그 까닭을 말씀드립니다. 고속버스, 시외버스, 여객선 예매 창에서도 길눈이 채우는 동안에는 화면을 만지지 마시고 기다려 주세요라는 말과 함께 1초마다 기다림 소리가 나고, 그동안 화면을 만져도 받지 않습니다. 찾기와 기다림 소리는 다른 안내 소리의 절반 크기입니다. 고른 터미널에 그 노선이 없으면 같은 도시의 다른 터미널로 차례로 더 찾아 드립니다. 예를 들어 서울경부에서 광주 가는 고속버스는 없으니 같은 고속터미널 건물의 센트럴시티(호남선)에서 찾고, 서울경부에는 광주 가는 고속버스가 없어 센트럴시티에서 찾았습니다라고 알려 드립니다. 끝내 차편을 찾지 못한 뒤 몇 시 차 예매해 줘라고 하시면 처음부터 다시 묻지 않고, 찾지 못한 까닭을 말씀드린 뒤 떠나실 곳만 다시 여쭙니다. 표 예매해 줘, 비행기 예매하자처럼 가실 곳 없이 말씀하시면, 길찾기에서 갈 곳을 정해 두셨거나 30분 안에 찾아 들으셨을 때는(예: 부산시청 가자 하신 뒤 비행기 예매하자) 그곳의 도시를 가실 곳으로 삼아 그곳의 공항, 터미널, 항구를 찾아 드리고, 떠나실 곳은 지금 계신 도시에서 가까운 곳부터 찾아 드립니다. 다른 곳이면 고르실 때 그 도시 이름을 말씀하시면 그 도시로 다시 찾습니다. 날짜는 2027년 12월 19일처럼 해를 넣어 말씀하시면 그 해로 찾습니다. 공항, 터미널을 고르실 때 1번을 일반으로 잘못 알아들어도 1번으로 받습니다. 예매를 처음 시작하실 때 한 번만, 설정 탭의 내 서류 보관함, 적어 두기에 이름, 생년월일, 성별, 연락처, 이메일, 장애 정도를 등록해 두시면 예매 화면에 자동으로 입력해 드린다고 알려 드립니다. 좌석 결과처럼 긴 대답은 끝까지 다 읽은 뒤에 마이크를 엽니다. 시외버스로 찾은 터미널이 없으면 고속버스로 한 번 더 찾아 드리고, 새로 찾은 것이 없을 때 앞서 찾은 다른 탈것의 결과로 예매 창을 열지 않습니다. 승선 날에는 신분증을 꼭 가지고 출항 30분 전까지 매표소에서 승선권으로 바꾸십시오. 비행기는 김포에서 제주 가는 비행기 찾아 줘처럼 찾은 뒤 6시 30분 비행기 예매해 줘라고 말씀하시면, 여행사 노랑풍선의 국내선 예매 화면이 길눈 안에 열리고 길눈이 그 시각 그 항공사 편 가운데 가장 싼 좌석을 골라 비회원 예약으로 넘어갑니다. 대한항공, 제주항공, 진에어, 에어부산, 에어서울, 트리니티항공(옛 티웨이항공), 이스타항공, 파라타항공 편이 모두 됩니다. 같은 시각에 여러 항공사가 있으면 6시 25분 제주항공 예매해 줘처럼 항공사 이름을 넣으십시오. 여러 항공사의 남은 자리와 값을 한꺼번에 비교하시려면 18일 김포에서 제주 가는 비행기표 있는지 찾아 줘처럼 표, 자리, 값이라는 말을 넣어 말씀하시거나, 비행기를 찾은 뒤 자리 있는 거 찾아 줘라고 하십시오. 길눈이 빈자리를 찾습니다 하고 한마디만 한 뒤, 길눈이 여행사 노랑풍선의 국내선 화면을 폰 안에서 컴퓨터 화면으로 열어 대한항공, 제주항공, 진에어, 에어부산, 에어서울, 트리니티항공, 이스타항공, 파라타항공 편을 한 번에 알아봅니다. 결과를 읽을 때 할인석, 특가석, 일반석 같은 좌석 종류도 함께 읽어 드립니다. 찾는 동안에는 말 대신 소리로 알려 드립니다. 항공사 한 곳이 끝날 때마다 한 단계씩 높은 음이 나고, 늦는 곳을 기다리는 동안에는 같은 음이 1초마다 납니다. 다 찾으면 오르는 세 음이 난 뒤, 자리가 남은 편을 싼 순서로 다섯 개씩 항공사, 시각, 운임, 값, 남은 자리로 읽어 드립니다. 더 알려 줘라고 하시면 다음 다섯 개를, 오전만, 오후만, 대한항공만, 10만 원 아래처럼 말씀하시면 그 편만 골라 읽어 드리고, 전체 다시라고 하시면 처음부터 읽어 드립니다. 예매 화면이 열리면 길눈이 창을 열었습니다, 화면을 만지지 마시고 기다려 주세요라고 말하고, 칸을 채우는 동안 가운데 음을 1초마다 냅니다. 그동안에는 화면에 손이 닿아도 받지 않으니 기다리시면 되고, 회원으로 진행이나 비회원으로 진행처럼 직접 하실 차례가 되면 음이 멈춥니다. 예매 창이 열려 있을 때 회원으로 진행, 비회원으로 진행은 회원, 비회원이라고 말로 고르셔도 되고, 예매 끝, 그만, 닫아라고 하시면 창을 닫습니다. 창이 열려 있는 동안에는 번호를 말씀하셔도 앞서 찾은 다른 편을 열지 않으니, 다른 편은 예매 끝이라고 하신 뒤 고르십시오. 비행기와 버스를 차례로 찾으셨으면 가장 나중에 찾은 것에서 고릅니다. 고르신 뒤 길눈이 다시 일을 할 때마다 화면을 만지지 마시고 기다려 주세요라는 말과 같은 음이 다시 납니다. 노랑풍선에서는 항공사 회원 가입 없이 모든 항공사를 비회원으로 예매할 수 있습니다. 편을 고르시면 길눈이 그 편을 누르고 비회원 예약을 누릅니다. 예약자와 탑승객 칸 화면에서는 설정의 내 서류 보관함, 적어 두기에 적어 두신 이름, 생년월일, 성별, 연락처, 이메일이 있으면 묻지 않고 곧바로 채웁니다. 적어 두지 않으셨으면 내 정보로 채우기 단추를 드리고, 채워 줘 또는 직접 할게라고 말로 하셔도 됩니다. 장애 정도(심한 장애 또는 심하지 않은 장애)를 적어 두셨으면, 항공사마다 다른 할인 칸 글자 가운데 장애인 본인 할인을 길눈이 찾아 저절로 고르고 무엇을 골랐는지 말씀드립니다(대한항공, 진에어, 제주항공, 에어부산, 에어서울, 트리니티항공, 이스타항공, 파라타항공 할인 칸을 모두 맞춰 두었습니다). 할인석이나 특가 운임은 장애인 할인이 공항세에만 되는 일이 많아, 그럴 때는 그 사실도 함께 알려 드립니다. 장애 정도를 심한 장애로 적어 두셨고 같은 시각 같은 항공사에 일반석이 있으면, 길눈이 먼저 일반석 예약 칸에서 중증 장애인 값을 읽어 할인석 값과 견주고 더 싼 쪽으로 예약합니다. 대한항공은 예약 칸에 할인된 값을 미리 보여 주지 않아 견주지 못하고, 일반석 값과 반값 할인이 된다는 것만 알려 드립니다. 할인 고르기, 약관 동의, 결제하기 차례에는 길눈이 말한 뒤 바로 듣기 때문에 길눈아라고 부르지 않고 말로 고르실 수 있습니다. 결과 목록을 읽은 뒤에도 마이크가 열려 있어 몇 번이라고 바로 말씀하시면 됩니다. 누리집이 안내 창(예: 지금은 인터넷 예매 시간이 아닙니다)을 띄우면 길눈이 누리집 안내입니다 하고 읽어 드립니다. 가실 곳을 물을 때 아까 정했잖아처럼 말씀하시면 길찾기에서 찾으신 곳으로 찾습니다. 부산시청, 서울시청처럼 특별시·광역시 시청을 찾으시면 정식 이름(부산광역시청)으로 찾아 우체국이나 가게가 먼저 나오지 않게 했습니다. 다음에 할인을 고르시라고 노랑풍선 화면 그대로 1-3급 장애인, 1-3급 장애인 동반보호자, 경증 장애인, 할인 없는 성인과 그 값을 번호와 함께 읽어 드리면 번호로 말씀하시거나 중증(또는 장애인, 본인), 동반자(또는 보호자), 경증, 할인 없이라고 말씀하십시오. 중증이라고 하시면 본인 할인만 고르고 보호자 할인은 고르지 않습니다. 할인을 받으시면 공항에서 장애인등록증이나 복지카드를 보여 주셔야 합니다. 이어서 필수 약관을 알려 드리면 동의라고 말씀하시거나 동의하고 다음 단추를 누르십시오. 광고 수신 같은 선택 동의는 하지 않습니다. 마지막으로 총 금액을 읽어 드리면 결제하기라고 말씀하시거나 결제하기 단추를 누르십시오. 그때 예약이 만들어지고 결제 화면으로 넘어갑니다. 길눈은 결제하기를 스스로 누르지 않고 카드 칸에도 손대지 않습니다. 편을 고르신 뒤 예약센터에 전화해 줘라고 하시면 그 항공사 예약센터로 연결하고, 상담원에게 말할 내용(시각장애인이라는 것, 날짜, 출발과 도착, 시각, 어른 1명, 장애인 할인)을 먼저 들려 드립니다. 마음에 드는 편은 1번처럼 번호만, 대한항공 10시처럼 항공사와 시각만, 또는 둘 다 말씀하시면 그 항공사 예매 도우미가 바로 열립니다. 같은 시각 편이 여럿이면 번호를 붙여 불러 드리니 번호로 고르십시오. 찾은 뒤 예매해 줘라고만 하시면 찾은 결과를 그대로 두고 어느 편을 예매할지 여쭙니다. 고속버스, 시외버스, 여객선도 찾은 뒤 예매해 줘라고만 하시면 찾은 시각을 불러 드리고 몇 시 것을 예매할지 여쭙니다. 찾는 동안에는 그만이라는 말만 알아듣고, 그만이라고 하시면 찾기를 멈춥니다. 찾는 동안에는 화면이 꺼지지 않게 해 두며, 길눈이 뒤로 가거나 화면이 잠기면 폰이 누리집을 멈출 수 있어 길눈으로 돌아오시면 남은 항공사를 다시 열고 화면을 켜 두셔야 찾을 수 있습니다라고 한 번 알려 드립니다. 길눈은 조사만 하고 고르거나 결제하지 않으며, 1분 50초 안에 답이 없는 항공사는 이번에 보지 못했다고 알려 드립니다. 대한항공은 길눈이 편도, 출발 공항, 도착 공항, 출발일을 넣어 항공편을 찾은 뒤 그 시각 편의 남은 운임 가운데 가장 싼 일반석을 골라 편명, 운임, 총액을 말씀드립니다. 그 시각 편이 다 찼으면 자리가 있는 다른 시각을 알려 드립니다. 그다음 화면 위에 회원으로 진행과 비회원으로 진행 단추가 나오니 고르십시오. 그 편이 진에어 등 다른 항공사가 운항하는 공동운항편이면 길눈이 그 안내를 읽어 드리고 확인을 눌러 넘어갑니다. 비회원으로 진행하시면 개인정보 수집 이용 동의를 읽어 드리고, 동의하고 다음 단추를 누르시면 길눈이 약관 창을 끝까지 내려 확인한 뒤 넘어갑니다. 승객 정보 화면에서는 길눈이 장애인 할인을 여쭙니다. 중증 장애인 본인, 중증 장애인 동반자, 경증 장애인 본인, 할인 없음 가운데 고르시면 개인 할인 선택 칸에 대신 넣어 드리고, 공항에서 장애인 등록증이나 복지카드를 보여 주셔야 한다고 알려 드립니다. 스카이패스 회원번호가 있으시면 같은 화면의 회원번호 칸에 넣으시면 마일리지가 쌓입니다. 회원은 로그인을 직접 하십시오. 제주항공은 가장 싼 스탠다드 운임을 수하물 묶음 없이 골라 총 결제 금액을 말씀드리고 탑승객 입력으로 넘어갑니다. 로그인 화면에서 회원은 직접 로그인하시고, 회원이 아니시면 화면 위 카카오, 네이버, 휴대폰 간편 로그인 단추 가운데 하나를 누르십시오. 제주항공 비회원 로그인은 그림으로 된 자동입력 방지 숫자가 있어 화면낭독기로 할 수 없습니다. 진에어는 가장 싼 남은 일반석 운임을 골라 탑승객 정보 입력으로 넘어가고, 로그인 화면에서 회원은 직접 로그인하시고, 회원이 아니시면 화면 위 비회원 단추를 누른 뒤 이메일 주소와 휴대폰 번호를 넣고 문자로 온 인증번호로 로그인하십시오. 그 뒤 탑승객 정보와 결제는 직접 하십니다. 트리니티항공(옛 티웨이항공)도 가장 싼 남은 운임을 골라 회원으로 진행, 비회원으로 진행 단추를 드립니다. 비회원이면 비회원 예약 창에 이메일 주소를 넣고 개인정보 동의에 표시한 뒤 비회원 예약 단추를 누르십시오. 그러면 이메일로 인증번호가 오는데, 번호가 일그러진 그림으로 와서 화면낭독기로 읽을 수 없습니다. 보이는 분의 도움을 받아 10분 안에 넣으시거나, 회원으로 로그인하시거나, 트리니티항공 예약센터 1688-8686으로 전화해 예약하십시오. 에어부산은 가장 싼 남은 운임과 지불 예상 총액을 알려 드리고 다음단계 단추를 드립니다. 다음 화면은 회원 로그인이라, 아이디와 비밀번호를 직접 넣으시고 회원이 아니시면 회원가입을 하시거나 전화로 예약하십시오. 에어서울도 같습니다. 국내선 신분증 안내를 읽어 드리고, 가장 싼 남은 운임과 총 결제 예정 금액을 알려 드린 뒤 확인 단추를 드리며, 다음은 회원 로그인 창입니다. 이스타항공은 가장 싼 남은 운임과 결제 예정 금액을 알려 드리고 회원으로 진행, 비회원으로 진행 단추를 드립니다. 비회원이면 바로 탑승객 정보 화면이 열리고 그림 보안문자가 없습니다. 이 화면에서 길눈이 장애인 할인을 여쭙니다. 화면 위 중증 장애인 본인, 중증 장애인 동반자, 경증 장애인 본인, 할인 없음 단추 가운데 고르시면 길눈이 신분 할인 칸에 대신 넣어 드립니다. 공항에서 장애인 등록증을 보여 주셔야 하니 꼭 챙기십시오. 그 뒤 연락처 문자 인증과 탑승객 이름, 생년월일은 직접 넣으시고, 부가서비스(좌석·수하물·보험)는 필요 없으면 고르지 않고 넘어가시면 됩니다. 파라타항공은 가장 싼 남은 운임과 총 결제 금액을 알려 드리고 회원으로 진행, 비회원으로 진행 단추를 드립니다. 비회원이면 이메일 인증 창이 열리니 이메일 주소를 넣고 인증번호 요청을 누른 뒤 메일로 온 여섯 자리 번호를 넣으십시오. 번호는 글자로 와서 화면낭독기로 읽힙니다. 다음 비회원 예약 안내 창에서 두 동의에 표시하고 확인을 누르시면 탑승자 정보 화면이 열리고, 길눈이 장애인 할인을 여쭙니다. 중증 장애인 본인, 중증 장애인 동반자, 경증 장애인 본인, 할인 없음 가운데 고르시면 탑승자 정보 입력 창의 신분할인 칸에 대신 넣어 드립니다. 파라타항공 안내로는 중증 장애인 본인과 동반보호자 1명은 운임 40퍼센트와 공항시설 사용료 50퍼센트, 경증 장애인은 공항시설 사용료 50퍼센트를 깎아 주고, 공항에서 복지카드를 보여 주셔야 합니다. 파라타항공 회원번호가 있으시면 같은 창의 회원번호 칸에 넣고 회원확인을 누르십시오. 마일리지나 포인트는 회원으로 진행하셔야 바로 쌓입니다. 대한항공은 스카이패스 회원이시면 비회원으로 예매하셔도 탑승 뒤 365일 안에 대한항공 누리집이나 앱의 적립 신청하기로 쌓을 수 있고, 파라타항공은 비회원으로 예매해도 탑승자 정보 창에 회원번호를 넣을 수 있습니다. 회원·비회원을 고르는 때에 길눈이 이것을 함께 알려 드립니다. 다른 항공사 편이면 어느 항공사 편인지 알려 드리니 그 항공사 누리집이나 전화로 예매하십시오. 아이디, 비밀번호, 카드 번호는 길눈이 예매 화면에서 보지도 저장하지도 않습니다. 회원 로그인은 한 번 하시면 이 폰의 길눈 안에 기억되어 다음 예매 때 다시 하지 않으셔도 되고, 폰의 비밀번호 자동 채우기에 저장해 두시면 치지 않고 넣으실 수 있습니다. 처음 로그인 화면에서 이것을 한 번 알려 드립니다. 끝나면 예매 도우미 닫기를 누르십시오. 운임이나 자리를 고른 뒤 닫기를 누르시면 일정에 넣을지 여쭙니다. 예매를 마치셨으면 일정에 넣기를 누르십시오. 길눈 달력에 넣어, 전날 저녁 7시와 출발 두 시간 전에 알려 드립니다. 그리고 지금 자리에서 탈 곳까지 걸리는 시간을 어림해, 탈 곳에 버스는 20분, 여객선은 40분, 비행기는 1시간 먼저 닿게 떠나실 시각을 알려 드리고, 그때 탈 곳까지 길 안내를 시작할지 여쭙니다. 떠나기 15분 전 알림에서는 닿아서 도움을 청할 전화번호도 알려 드립니다. 공항은 인천공항이면 대표번호 1577-2600, 그 밖의 공항은 한국공항공사 공항 종합안내 1661-2626이고, 버스터미널과 여객선터미널은 그 터미널의 안내 전화입니다. 떠날 시각 알림은 설정 탭 일정에서 켜고 끌 수 있습니다. 2.516.14부터 비행기 예매는 일사천리입니다. 처음에 혼자 가시는지 한 번 여쭙고, 동행인(안내자·활동지원사)과 함께 가시면 그분 표와 장애인 동반 보호자 할인까지 함께 고릅니다. 할인은 적어 두신 장애 정도로, 꼭 필요한 약관은 동의로, 광고·알림은 적어 두신 대로(처음 값 받지 않음) 저절로 하고, 마지막 확인 창의 이름·생년월일·전화번호가 적어 두신 것과 맞으면 예약을 만들어 결제 화면에서만 멈춥니다. 결제만 직접 하십시오. 동행인 이름·생년월일·성별, 광고·알림 받기, 예매 방식(일사천리 또는 하나씩 고르기)은 설정의 내 서류 보관함, 적어 두기에서 정합니다.",   // 2.504.0 (261210-A109, 이사장님 12-11 「예매하고 이용할 수 있게」)
            "고속버스·시외버스·비행기·여객선 찾기 — 말로" to "말로 하기에서 내일 오후 2시 동서울에서 강릉 가는 고속버스 찾아 줘처럼 말씀하시면, 길눈이 고속버스통합예매 누리집에서 그 시각 뒤로 빈자리가 있는 차편 세 개를 찾아 출발 시각, 등급, 빈자리 수, 요금(할인이 있으면 몇 퍼센트 할인인지)을 말씀드립니다. 걸리는 시간도 함께 말씀드립니다. 오늘, 내일, 모레와 몇 시, 오후·저녁을 알아듣고, 시각을 말씀하지 않으시면 오늘은 지금부터, 다른 날은 첫차부터 찾습니다. 서울처럼 터미널이 여럿이면 그 노선이 있는 터미널만 골라 어디서 타실지 여쭙니다. 그때는 동서울에서처럼 터미널 이름을 넣어 다시 말씀해 주십시오. 바로 잇는 노선이 없으면 그렇다고 말씀드립니다. 동서울에서 춘천 가는 시외버스 찾아 줘처럼 시외버스라고 말씀하시면 시외버스 통합예매 누리집에서 같은 방식으로 찾아 걸리는 시간까지 말씀드립니다. 고속버스로 찾았는데 두 곳을 바로 잇는 고속버스 노선이 없으면 시외버스로 한 번 더 찾습니다. 김포에서 제주 가는 비행기 찾아 줘처럼 말씀하시면 국토교통부 국내 항공 운항 자료로 그 시각 뒤 편 세 개의 출발 시각, 항공사, 도착 시각, 일반석 요금을 말씀드립니다. 서울은 김포, 부산은 김해, 강릉과 속초는 양양 공항으로 찾습니다. 비행기 빈자리는 항공사 예매 때 확인됩니다. 목포에서 홍도 가는 여객선 찾아 줘처럼 말씀하시면 출항 시각과 배 이름, 결항 여부를 말씀드리고, 그날 그곳 가는 배가 없으면 그 항구에서 갈 수 있는 곳을 알려 드립니다. 고속버스, 시외버스, 여객선은 찾은 뒤 몇 시 차 예매해 줘, 몇 시 배 예매해 줘, 몇 시 비행기 예매해 줘(대한항공·아시아나항공·제주항공·진에어·트리니티항공·에어부산·에어서울·이스타항공·파라타항공 편)라고 하시면 예매 도우미가 자리까지 채워 드리고, 결제는 직접 하십니다(도움말 예매 도우미 항목). 전화 예매는 고속버스 고객센터 1644-9030, 시외버스 고객센터 1644-3070으로 하실 수 있습니다. 기차는 코레일이 자동 접속을 막고 있어 교통편의 기차 시간표로 알려 드립니다. 몇 시 기차 예매해 줘, KTX 예매해 줘처럼 기차 예매를 말씀하시면, 코레일 누리집이 자동 입력을 막고 있어 길눈이 대신 채워 드릴 수 없다고 말씀드리고, 전화로 말할 내용(시각장애인이라는 것, 날짜와 시각, 출발역과 도착역, 몇 명인지, 장애인 할인, 역에서 필요한 도움)을 들려 드린 뒤 코레일 대표전화 1588-7788에 전화할지 여쭙습니다. 네 하시면 길눈이 겁니다.",   // 2.504.0 (261210-A109, 이사장님 12-11 「1」 예매 1단계)
            "표 예매 묻고 답하기 — 언제, 어디로, 어디서, 회원번호" to "비행기표 예매해 줘, 고속버스표 예매하자, 시외버스표 예매해 줘, 여객선 예매해 줘처럼 말씀하시면 길눈이 차례로 여쭙니다. 첫째, 언제 이동하실 건가요 하고 여쭈면 27년 4월 13일 오후 3시처럼 년, 월, 일로 답하십시오. 오늘, 내일, 모레도 됩니다. 둘째, 어디로 가시나요 하고 여쭈면 제주, 부산처럼 도시 이름을 말씀하십시오. 비행기면 공항, 고속버스와 시외버스면 터미널, 여객선이면 항구를 번호를 붙여 불러 드립니다. 1번, 2번이나 이름으로 고르시면 고른 곳을 한 번 되풀이해 드립니다. 셋째, 어디서 출발하시나요 하고 여쭈면 서울, 수원처럼 말씀하십시오. 타시는 곳의 공항, 터미널, 항구를 가까운 순서로 불러 드리니 번호나 이름으로 고르십시오. 그러면 좌석이 있는지 확인하겠습니다 하고 찾기 시작하며, 걸리는 시간을 알려 드립니다. 비행기는 빈자리를 찾습니다 하고 한마디만 한 뒤, 항공사 한 곳이 끝날 때마다 한 단계씩 높은 음으로, 기다리는 동안에는 같은 음을 1초마다 내어 알려 드리고, 다 찾으면 오르는 세 음이 납니다. 소리가 나는 동안에는 그만이라는 말만 알아듣습니다. 찾은 뒤 예매 가능성을 확인하고 예매를 시작하겠습니다 하고, 자리와 값을 말과 글로 알려 드립니다. 2번으로 예매해 줘, 더 알려 줘, 오전만처럼 이어 말씀하십시오. 비행기는 하나씩 고르는 화면이 나옵니다. 어느 비행기로 갈지, 좌석 종류, 할인, 약관 동의, 광고를 받을지, 이 표로 예약할지를 차례로 고르십니다. 한 화면에 물음 하나와 고를 것만 있습니다. 화면낭독기를 켠 채 고를 것에 커서를 두고 아래로 쓸면 다음 것, 위로 쓸면 앞의 것을 읽고, 두 번 두드리면 정해집니다. 번호로 말씀하셔도 됩니다. 다시 듣기, 앞으로 돌아가기, 예매 그만두기는 고를 것 아래에 있고 말로도 됩니다. 재촉하지 않고 기다립니다. 비행기는 말씀하신 시각에서 가까운 편부터 나옵니다. 예매가 시작되면 길눈이 지금 무엇을 했고 다음에 무엇을 할지 말하면서 갑니다. 예약하기 바로 앞에서 날짜, 시간, 가는 곳, 이름, 금액을 읽어 드리고 한 번 여쭙니다. 1번이라고 하셔야 예약하고, 말씀이 없으면 예약하지 않습니다. 예약한 뒤에도 결제하시기 전에는 돈이 나가지 않습니다. 새 표를 찾으시면 앞서 열어 둔 예매 창은 닫습니다. 묻는 중에 다시, 다시 말해 줘 하시면 방금 물은 것을 되풀이하고, 그만이나 취소 하시면 멈춥니다. 3분 동안 대답이 없으면 처음부터 다시 하시면 됩니다. 처음부터 김포에서 제주 가는 내일 비행기표 찾아 줘처럼 다 말씀하시면 묻지 않고 바로 찾습니다. 비행기, 버스 같은 탈것 말 없이 제주 가는 거 예매해 줘처럼 말씀하시면, 공항이 들어 있으면 비행기로, 제주 같은 섬이면 비행기와 여객선 가운데, 그 밖에는 비행기, 고속버스, 시외버스, 여객선 가운데 무엇으로 가실지 먼저 여쭙니다. 가실 곳을 이름으로 말씀하셔도 됩니다. 대전 국립묘지 가자처럼 45킬로미터 넘게 먼 곳을 말씀하시면, 길눈이 그곳에서 가까운 기차역과 터미널, 지금 계신 곳에서 가까운 역과 터미널 가운데 차편이 있는 것을 골라 무엇으로 가실지 여쭙고, 고르시면 예매로 이어집니다. 시각을 4시처럼 말씀하시면 오전인지 오후인지 여쭙습니다. 여쭌 말을 못 들으셨으면 말을 해, 또는 다시라고 하십시오. 기차는 코레일 누리집이 자동 입력을 막아 코레일 대표전화로 이어 드립니다. 회원번호: 기차 전화 예매처럼 회원만 되는 곳이 있습니다. 한 번 가입하신 뒤 코레일 회원번호 1234 5678 적어 줘처럼 말씀하시거나, 설정의 내 서류 보관함에서 회원번호 적어 두기를 펼쳐 적어 두십시오. 코레일, 대한항공 스카이패스, 아시아나, 제주항공, 진에어, 트리니티항공, 에어부산, 고속·시외버스 아이디, 여객선 아이디를 적을 수 있습니다. 코레일 회원번호 알려 줘, 회원번호 알려 줘 하시면 말과 글로 알려 드려, 상담원에게 불러 주시거나 입력하실 때 쓰실 수 있습니다. 코레일에 전화하기 전에도 적어 둔 번호를 읽어 드립니다. 회원번호는 이 폰 안에만 있고 서버로 올라가지 않습니다. 예매 누리집이 위치를 묻는 일은 길눈이 먼저 거절하니, 혹시 그런 창이 뜨면 허용하지 않음을 누르셔도 됩니다.",
            "지하철역 편의시설 묻기 — 부산 도시철도, 서울 1~8호선" to "말로 하기에서 서면역 편의시설, 하단역 편의시설처럼 역 이름에 편의시설을 붙여 말씀하시면, 부산교통공사 공공데이터로 그 역의 엘리베이터 수(역 안과 바깥), 에스컬레이터 수, 시각장애인 유도로, 장애인 화장실(남녀 따로인지), 휠체어리프트, 승차 보조대를 말씀드립니다. 서면역이나 연산역처럼 두 호선이 지나는 역은 호선마다 나누어 말씀드립니다. 서울교통공사 1호선부터 8호선 역은 서울역 편의시설처럼 말씀하시면 장애인 화장실이 어느 호선, 개찰구 안인지 밖인지, 몇 층, 몇 번 출입구 가까이에 있는지와 수어 영상전화기, 교통약자 도우미 전화번호가 있으면 그 번호를 말씀드립니다. 서울 지하철 엘리베이터는 가까운 역의 음성유도기와 승강기라고 말씀하시거나 둘레 찾기의 지하철 엘리베이터에서 찾으십시오.",   // 2.504.0 (261210-A109, 이사장님 12-11 「기능 넣기 계속하자」)
            "가까운 자동심장충격기, 안전비상벨, 지하철 엘리베이터" to "둘러보기 탭의 둘레 찾기에 자동심장충격기가 겉에 있고, 안전비상벨과 지하철 엘리베이터·출입구 리프트는 그 밖에 펼치기 안에 있습니다. 자동심장충격기와 안전비상벨은 공공데이터포털 자료로, 지하철 엘리베이터와 출입구 리프트는 서울 열린데이터광장 자료로 1킬로미터 안에서 가까운 차례로 알려 드립니다. 엘리베이터와 리프트는 서울 자료만 있습니다. 말로 하기에서 근처 심장충격기, 근처 비상벨, 근처 엘리베이터라고 말씀하셔도 됩니다. 점지도를 따라 걸으실 때 지나는 곳 안내가 켜져 있으면 25미터 안 앞쪽의 지하철 엘리베이터와 리프트도 지나는 곳으로 알려 드립니다. 또 점지도 없이 걸을 수 있는 길로 안내받으실 때, 서울에서는 서울시 대로변 횡단보도 자료로 길이 큰길을 건너는 자리를 더 찾아 15미터 앞에서 건널목이 있다고 미리 알려 드리고 음향신호기를 살핍니다.",   // 2.79.0 (261026-A67, 이사장님 승인 2026-10-26 「1」 공공데이터 적용)
            "차가 크게 돌 때" to "차를 타고 가시다 차가 크게 돌면 방금 3시 방향으로 돌았습니다, 목적지까지 얼마 남았습니다라고 알려 드리고, 조금 뒤 여기는 어디입니다라고 그 자리 이름을 붙여 드립니다. 몸으로 느끼신 그 순간에 여기가 어디인지 아시도록 하려는 것입니다. 120도 넘게 돌면 크게 돌아라고 덧붙입니다. 도는 방향은 폰이 재 주는 차의 진행 방향으로 셈하고, 돈 뒤 방향이 3초쯤 한결같을 때만 돌기 전 방향과 견주어 말씀드립니다. 건물 사이에서 위성이 흔들려 방향이 오락가락하면 말하지 않습니다.",
            "차가 멈춰 있을 때" to "차가 멈춰 있는 동안에는 위성이 조금씩 흔들려도 움직이는 것으로 치지 않아 헛되이 말하지 않습니다. 멈춘 까닭을 확실히 알 때만 한 번 말씀드립니다. 버스를 타고 계시고 30미터 안에 정류장이 있으면 무슨 정류장에 멈춰 있습니다, 30미터 안에 사거리가 있으면 사거리 앞에 멈춰 있습니다라고 합니다. 신호 때문인지 막혀서인지는 짐작하지 않습니다. 까닭을 모르면 1분, 2분, 3분, 5분, 10분째에 몇 분째 멈춰 있습니다라고만 하고, 20초 넘게 섰다가 다시 움직이면 다시 움직입니다라고 합니다.",
            "지하철 다음 열차" to "지하철로 가기에서 길을 찾으면 타실 호선과 방면의 다음 열차가 몇 분 뒤에 오는지 알아 두고, 다음 열차 다시 알아보기 단추에 적어 둡니다. 단추를 누르시면 새로 알아보고 말씀드립니다. 타는 역 출구에 닿아 열차를 타시라고 할 때도 다음 열차가 몇 분 뒤에 오는지 이어서 말씀드립니다. 서울 지하철은 서울 열린데이터광장의 실시간 도착 정보로 말씀드립니다. 부산, 대구, 대전, 인천 지하철은 실시간 정보가 나오지 않아 교통공사 열차 시간표로 「시간표로는 몇 분 뒤」라고 말씀드리며, 실제 열차와 조금 다를 수 있습니다. 광주는 아직 시간표를 받지 못했습니다.",
            "지난 여정과 도착 여쭙기" to "목적지를 정할 때 거리로 도착 시간을 어림해 둡니다. 걸으시면 시속 4킬로미터, 타고 가시면 시속 25킬로미터로 셈하고 길이 굽은 만큼 더합니다. 그 시간에서 30분이 지나도 여정이 남아 있으면 여쭙고, 맨 위에 지난 여정 끝내기와 이어서 가기 단추를 드립니다. 어림하지 못한 여정은 1시간 뒤에 여쭙니다. 목적지 50미터 안에서 2분 넘게 머무시면 도착하셨습니까라고 여쭙고, 맨 위에 도착했습니다 단추를 드립니다. 걸어서 가는 차례에는 걷는 안내가 도착을 알려 드리므로 여쭙지 않습니다.",
            "얼마나 걸리는지 묻기" to "말로 하기에서 얼마나 걸려, 언제 도착해라고 물으시면 남은 시간을 말씀드립니다. 차나 버스로 가시는 중이면 지금 길 상황을 넣어 차로 가는 길의 거리와 걸리는 시간을 말씀드립니다. 버스는 정류장마다 서므로 이보다 더 걸린다고 덧붙입니다. 기차는 타신 열차를 맞췄으면 내리실 역 도착 예정 시각을 말씀드립니다. 길 상황을 받지 못하면 거리로 어림해 말씀드립니다.",
            "탈것 바로잡기" to "길눈이 탈것을 잘못 알고 있거나, 타고 있는 것이 바뀌었는데 길눈이 알아채지 못하면, 첫 화면 맨 위 큰 단추 바로 아래의 탈것 바꾸기를 누르십시오. 지금은 무엇으로 알고 있습니다라는 말이 함께 나옵니다. 누르시면 그 자리에 목록이 펼쳐집니다. 차를 타고 있습니다, 걷고 있습니다, 기차를 타고 있습니다, 버스를 타고 있습니다, 지하철을 타고 있습니다, 배를 타고 있습니다 가운데 지금 알고 있는 것을 뺀 것이 나옵니다. 하나를 고르시면 목록은 다시 접히고 한 줄로 돌아옵니다. 말로 하기에서 탈것 바꿔라고 하셔도 목록이 펼쳐집니다. 길눈이 스스로 탈것을 바꾸었을 때, 내리셨는지 여쭐 때, 목적지에서 멀어진다고 알릴 때는 목록을 저절로 펼쳐 두고, 3분이 지나면 접습니다. 이 한 줄은 타고 가는 중에도, 남은 길을 걷는 차례에도 늘 있습니다. 차가 막혀 서 있어 길눈이 걷는다고 잘못 알면 차를 타고 있습니다를, 내려서 걷는데 아직 차로 알면 걷고 있습니다를 누르십시오. 고속버스는 여정 다른 할 일 펼치기의 그 밖의 탈것 바로잡기에 있습니다. 바로잡으신 것이 가장 앞서며, 길눈이 빠르기로 다르게 짐작해도 바꾸지 않습니다. 차, 기차, 고속버스로 바로잡으시면 돌던 지하철이나 버스 안내를 멈추고 곧바로 그 탈것 안 안내로 넘어갑니다. 기차나 고속버스를 타고 가는 동안에는 터널에서 위성과 통신이 끊겨도 지하철로 보지 않습니다. 말로 하기에서 기차 탔어, 기차야, 케이티엑스, 고속버스야, 택시 탔어, 배 탔어, 여객선이라고 말씀하셔도 똑같이 바로잡습니다. 기차와 배는 한 번 알면 바꾸실 때까지 지킵니다. 기차나 배 안에서 걸어 다니셔도 풀지 않고, 다른 탈것으로 바로잡으시거나 내렸습니다, 도착, 여정 끝내기 때만 풉니다. 역이나 항구 가까이에서 2분 넘게 걸으며 멀어지시면 내리셨습니까라고 한 번 여쭙고, 아직 타고 있습니다 단추를 그 자리에 둡니다. 차로 가기를 고르셨는데 기차역 근처에서 먼 기차역으로 가시면, 기차를 타셨습니까라고 한 번 여쭙고 목록을 펼쳐 둡니다. 차 부르기로 부른 콜에 타고 계시면 차 대신 복지콜을 타고 있습니다처럼 그 콜 이름으로 보입니다.",
            "기차 타고 가기 — 기차를 알아보는 법" to "부산역, 서울역 같은 기차역 근처에서 타시고 목적지가 멀리 있는 기차역이면 처음부터 기차로 압니다. 시속 150킬로미터를 넘게 달려도 기차로 압니다. 기차로 알면 기차를 타신 것으로 압니다, 기차가 아니면 바로 아래 탈것 목록에서 바로잡으십시오라고 알려 드리고, 그 자리 맨 위 큰 단추 아래에 탈것 목록을 3분 펼쳐 둡니다. 처음부터 기차를 타실 때는 목적지 화면에서 기차로 가기를 누르십시오. 기차로 안 뒤에는 바꾸실 때까지 기차로 지킵니다. 기차 안에서는 간판 알림, 길 벗어남, 세워 달라는 말을 하지 않고, 터널을 땅속으로 보지 않습니다. 기차 안에서는 역에 다가가면 곧 무슨 역에 도착합니다, 역에 서면 무슨 역에 도착했습니다, 내리실 역이 아니니 그대로 계십시오, 떠나면 무슨 역을 떠났습니다, 가는 쪽으로 다음 역은 무슨 역입니다, 서지 않고 지나치면 지금 무슨 역을 지나고 있습니다라고 알려 드립니다. 내리실 역에 다가가면 여기서 내리십니다, 내릴 준비를 하십시오라고 합니다. 터널에 들어가기 전에는 곧 무슨 터널입니다, 길이와 터널 안에 있는 시간을 미리 알려 드립니다. 터널 안에서는 위성이 끊기기 때문입니다. 역을 떠나면 열차 시간표로 타신 열차를 맞춰, 타신 열차는 KTX 몇 호로 보입니다, 내리실 역 도착 예정은 몇 시 몇 분입니다라고 알려 드리고, 다음 역 도착 예정 시각과 서지 않는 역도 알려 드립니다. 기차 안에서는 찻길 이름은 말하지 않고 동네 이름만 말합니다. 터널과 다음 역은 앱 안에 담은 우리나라 철길 자료로, 타신 선로 위에서만 찾습니다. 그래서 바로 옆에 나란히 놓인 다른 노선의 터널이나 역은 말하지 않고, 다음 역까지의 거리도 철길을 따라 잰 거리입니다. 철길 자료는 앱 안에 있어 인터넷이 끊겨도 됩니다. 역에 서려고 속도를 줄이는 동안에는 터널을 말하지 않고, 역을 떠나며 알려 드립니다. 타신 열차를 맞추면 내리실 역까지 그 열차가 서는 큰 역을 시간표로 모두 찾아, 타신 열차는 내리실 역까지 가는 동안 어느 역, 어느 역에 섭니다라고 한 번에 알려 드립니다.",
            "배 타고 가기 — 바다 위 지금 자리" to "여객선 터미널이나 항구에서 떠나 물 위를 가면 배로 압니다. 배입니다 단추나 말로 하기의 배 탔어, 여객선으로 알려 주셔도 됩니다. 배 안에서는 지금 어느 바다인지, 떠난 항구에서 몇 킬로미터 나왔는지, 목적지까지 몇 킬로미터와 몇 분 남았는지, 배가 가는 쪽을 12시로 삼아 가까운 섬이나 등대가 몇 시 방향 몇 킬로미터에 있는지를 한 번에 말씀드립니다. 섬이나 등대를 2킬로미터 안으로 지날 때 한 번, 설정의 배 안에서 지금 자리 말하는 간격(처음 10분, 5분, 20분, 30분, 끔)마다, 지금 어떻게 가고 있습니까나 지금 내 자리를 누르실 때 말씀드립니다. 목적지 1킬로미터 앞에서는 곧 닿는다고 알려 드립니다. 배 안에서는 간판 알림, 사거리, 길 벗어남을 말하지 않습니다.",
            "지금 어떻게 가고 있습니까" to "여정 중에는 길 찾기 탭의 지금 차례 첫 단추를 누르시면 지금 어디로 무엇을 타고 가는 중인지, 남은 거리와 방향, 차 안이면 지금 달리는 길 이름, 지하철이면 몇 정거장 남았는지 말씀드립니다.",
            "여정 끝내기와 목적지 바꾸기" to "도착하면 첫 화면의 지금 차례가 도착했습니다, 여정 끝내기로 바뀝니다. 가는 중에 목적지를 바꾸시려면 여정 다른 할 일 펼치기에서 여정 끝내기를 누른 뒤 새로 찾으시면 됩니다. 여정은 폰 안에 담겨 길눈을 껐다 켜도 이어지고, 열두 시간 넘게 손대지 않으면 저절로 끝납니다. 안내 끝이라고 하시면 가실 곳과 미리 짜 둔 길도 함께 지웁니다. 그만은 하던 말만 멈추고 안내는 계속합니다. 도착하신 뒤 10분이 지났거나 200미터 넘게 떠나시면 그 가실 곳은 저절로 끝납니다. 차를 타고 가시는데 가실 곳에서 거듭 멀어지면, 가실 곳이 바뀌셨는지 한 번 여쭙고 같은 말을 되풀이하지 않습니다. 안내는 화면을 떠나도, 음악을 틀어도, 폰을 잠가도 이어집니다.",
            "도착했을 때 말로 마치기" to "가시던 곳에 닿으시면 말로 하기를 누르신 뒤 도착, 도착했어, 다 왔어라고 말씀하십시오. 도착하셨습니다 하고 여정을 마칩니다. 여정 끝이라고 하셔도 같습니다.",
            // 2.76.0 (261025-A64, 이사장님 승인 2026-10-25, 아이폰 2.109.0과 같음)
            "위치·마이크 허락 켜기" to "길눈은 폰의 허락을 스스로 켜거나 바꿀 수 없습니다. 폰이 허락은 사람만 바꾸게 막아 두었기 때문입니다. 그래서 길눈이 먼저 알려 드리고 설정 화면을 바로 열어 드립니다. 처음 여실 때 위치 허락이 모자라면 한 번, 그 뒤로는 허락이 나빠졌을 때 한 번 알려 드립니다. 알림 창의 설정 열기를 누르시면 폰 설정의 길눈 화면이 바로 열립니다. 안드로이드에서는 권한, 위치에서 앱 사용 중에만 허용을 고르시고 정확한 위치 사용을 켜 주십시오. 폰 위치 자체가 꺼져 있으면 위치 설정 화면이 열리니 위치를 켜 주십시오. 언제든 설정 탭 맨 위의 위치 허락 단추와 마이크 허락 단추로 지금 상태를 들으시고 설정을 여실 수 있습니다. 위치가 꺼져 있으면 길 안내를 시작하지 않습니다. 폰 설정에 다녀오시면 하시던 자리로 돌아옵니다. 허락 창을 띄울 수 있을 때는 길눈 안에서 바로 고르시고, 꼭 나가셔야 할 때만 폰 설정을 엽니다. 켜시면 길눈이 저절로 앞으로 나옵니다. 폰에 따라 저절로 나오지 못하면 돌아가기 알림이 뜨니 그것을 누르시거나, 뒤로 가기를 하십시오. 돌아오시면 무엇이 바뀌었는지 한 번 말씀드리고 하시던 단추에 커서를 놓습니다. 카메라, 캘린더, 알림, 알람 허락도 같습니다.",
            "점자블록 — 있는지 없는지 알려 드립니다" to "점자블록은 이어졌다 끊어졌다 하는 곳이 많아, 점지도는 점자블록을 따라 돌아가는 길이 아니라 가깝고 안전한 길로 그립니다. 그 대신 길 위에 점자블록이 있는지 없는지를 알려 드립니다. 점자블록이 시작되는 곳에서는 여기서부터 점자블록이 있습니다, 끊기는 곳에서는 여기서 점자블록이 끊깁니다, 지팡이로 길을 확인하며 가십시오, 다시 나오는 곳에서는 점자블록이 다시 이어집니다라고 말씀드립니다. 서른 걸음쯤 앞에서 미리 한 번, 닿으시면 한 번 더 알려 드립니다. 자원봉사자가 끊긴 뒤 따라갈 것을 목소리로 남겼으면 그 목소리도 들려 드립니다. 거꾸로 걸으실 때는 끊김과 이어짐을 바꿔 말씀드립니다.",
            "굽은 길 — 둥글게 돌아가는 길" to "공원 산책로나 건물을 끼고 도는 길처럼 몇 걸음에 걸쳐 둥글게 돌아가는 곳은, 자원봉사자가 점지도를 그릴 때 굽은 길로 남깁니다. 따라 걸으실 때 서른 걸음쯤 앞에서 3시 방향으로 천천히 굽은 길입니다, 약 15걸음 이어집니다처럼 미리 알려 드리고, 닿으시면 여기서부터 3시 방향으로 천천히 굽습니다, 길을 따라 조금씩 도십시오라고 말씀드립니다. 한 번에 크게 꺾는 꺾임과 달리 길을 따라 조금씩 도시면 됩니다. 굽은 길이 끝나면 굽은 길이 끝납니다라고 알려 드립니다. 거꾸로 걸으실 때는 방향을 거울처럼 바꿔 말씀드립니다.",
            "목소리 따라 걷기 — 자봉 목소리 토막" to "점지도를 그린 자원봉사자가 계단, 건널목, 턱 같은 표시를 남길 때 그 자리에서 짧게 말해 둔 목소리가 있으면, 따라 걸으실 때 그 표시 일곱 미터 앞에서 길눈 안내 말 바로 뒤에 그 목소리를 그대로 들려 드립니다. 목소리는 걸음 자리에 묶여 있어 걸으시는 빠르기에 맞고, 이미 지나친 자리의 목소리는 건너뜁니다. 협회 서버가 받아쓰기로 말과 표시가 맞는지 살핀 토막만 들려 드립니다. 설정 탭 점지도와 걸음의 점지도 안내 설정 펼치기에서 그린 분이 남긴 말 듣기를 둘 다, 길눈 목소리만, 그린 분 목소리만 가운데 고르실 수 있습니다.",
            "방향은 시계 방향으로" to "길눈은 모든 방향을 시계 방향으로 말씀드립니다. 지금 얼굴과 몸이 향한 쪽이 12시, 바로 옆 오른손 쪽이 3시, 뒤가 6시, 왼손 쪽이 9시입니다. 꺾을 때는 지금 3시 방향으로 꺾으십시오, 지나는 곳은 2시 방향에 편의점입니다처럼 알려 드립니다. 자원봉사자가 예전에 오른쪽, 왼쪽으로 남긴 점지도도 길눈이 시계 방향으로 바꿔 읽어 드립니다. 카메라로 QR이나 글자를 찾을 때는 카메라 화면의 가운데에서 본 쪽을 위가 12시인 시계로 알려 드립니다.",   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 큐알을 QR로 한 이름
            "차 안 간판 알림 — 지나는 가게와 건물을 시계 방향으로" to "차 안 안내를 받으실 때 저절로 돕니다. 차가 초속 4미터 넘게 달리면, 지나는 자리 둘레의 가게와 건물을 카카오 지도 자료에서 찾아 달리는 방향을 열두 시로 놓고 시계 방향으로 가려 2시 방향에 GS25, 편의점처럼 알려 드립니다. 곧 옆을 지날 곳 하나만 고르며, 지하철역, 공공기관, 관광명소, 문화시설, 마트, 은행, 약국, 병원을 식당이나 카페보다 먼저 알려 드립니다. 한 번 알린 곳은 30분 안에 다시 말하지 않고, 지나는 곳 말하는 간격의 3분의 1, 적어도 15초에 한 번까지만 말씀드립니다. 서 있을 때 창밖 간판 읽기를 켜 두시면, 차가 서 있거나 천천히 갈 때 카메라가 창밖 간판을 읽어 보탭니다. 이때는 폰 뒤쪽 카메라를 창밖으로 향해 주십시오. 다시 달리면 카메라는 저절로 꺼집니다. 두 가지 모두 설정 탭의 말하기 설정에서 켜고 끄실 수 있습니다. 가게 이름을 찾을 때 지금 자리만 협회 나스를 거쳐 카카오에 묻고, 사진은 보내지 않습니다.",
            "여러 점지도 이어 걷기" to "한 점지도로 닿지 않는 곳이라도 협회가 이어 둔 길로 닿으면, 걸어가기를 누르셨을 때 이어진 점지도로 걸을지 여쭙니다. 점지도 화면의 이어서 갈 수 있는 곳 펼치기에서 직접 고르실 수도 있습니다. 한 구간을 마치면 남은 구간 수를 알리고 곧장 다음 구간으로 이어 안내하므로 단추를 누르지 않으셔도 됩니다. 문까지 안내는 마지막 구간에서만 합니다. 이어진 길의 다음 구간을 불러오지 못하면 멈추지 않고 위성 안내로 이어 갑니다. 이어진 길을 다 걸은 뒤 되돌아가기를 누르시면 이어진 길 전체를 거꾸로 걷습니다.",
            "걸어서 도착한 뒤 문까지 — 시계 방향과 걸음 수" to "점지도를 따라 걷기 시작한 뒤 여섯 걸음 넘게 걸으셔야 도착으로 칩니다(걸음 센서를 쓸 수 없으면 20초가 지난 뒤). 차에서 내리자마자 위성 오차 때문에 도착했다고 하지 않게 하려는 것입니다. 위성으로 문 가까이에 들었어도 문까지 3미터 넘게 남았으면 문 앞이 아니라 문 가까이 왔습니다라고 알립니다. 문까지 이어 안내를 시작할 때 담아 둔 문 생김새가 있으면 미리 말씀드립니다. 걸어서 목적지에 닿으면 길눈이 내가 담아 둔 문이나 협회 문 창고의 문 자리를 찾아, 문은 1시 방향 약 15걸음입니다처럼 시계 방향과 걸음 수로 문까지 이끕니다. 거리나 방향이 바뀌면 다시 알려 드리고, 문 앞 5미터 안에 들면 문 앞 가까이에 닿았다고 알린 뒤 카메라 문 찾기가 마지막 몇 걸음을 거듭니다. 위성 오차가 크면 몇 걸음 어긋날 수 있다고 한 번 알려 드립니다. 담아 둔 문이 없는 곳에서는 예전처럼 카메라 문 찾기가 켜집니다. 3분 안에 닿지 못하면 안내를 마치며, 그만이나 하던 일 멈추기로 언제든 멈추실 수 있습니다. 자주 가시는 곳의 문은 설정 탭 점지도와 걸음의 내 문 담기로 한 번 담아 두시면 다음부터 그 문으로 이끕니다.",   // 2.38.0 (261013-A26)
            "말로 하기를 못 알아들을 때" to "말씀은 들어왔는데 듣는 시간이 다 지나도록 글자가 하나도 나오지 않으면, 길눈이 받아쓰기가 막힌 것으로 보고 받아쓰기를 새로 세운 뒤 다시 한번 말씀해 주세요라고 하고 한 번 더 듣습니다. 시끄러운 길이나 역에서 말씀하시기도 전에 끊지 않도록, 듣는 시간은 끝까지 기다립니다. 전화를 끊은 뒤 처음 말로 하기를 쓰실 때도 받아쓰기를 새로 세워, 통화가 남긴 마이크 막힘을 풉니다.",   // 2.38.0 (261013-A26)
            "전철역만 말씀하실 때 — 어디까지 가십니까" to "말로 하기에서 역 이름 없이 전철역, 가까운 전철역, 지하철역 가자처럼만 말씀하시면, 길눈이 가까운 역을 알려 드리고 어디까지 가십니까라고 여쭙니다. 가실 곳을 이름이나 북아현로 26-10 같은 주소로 말씀하시면, 타실 역과 방면, 갈아타실 역, 내리실 역까지 지하철 길로 안내합니다. 역까지만 가시려면 역 이름을 말씀하시면 그 역까지 걸어서 이끕니다.",   // 2.39.0 (261013-A27)
            "걷는 중 목적지에서 멀어질 때" to "걷는 안내 중에 목적지에서 가장 가까웠던 때보다 1킬로미터씩 멀어질 때마다 한 번 알려 드립니다. 걸음은 거의 늘지 않았는데 멀어졌으면 탈것을 타신 것으로 봅니다. 목적지가 역이면 열차를 타신 것 같습니다, 어디까지 가십니까라고 여쭙고 마이크를 엽니다. 가실 곳을 말씀하시면 열차 안에서 곧장 지나는 역과 내리실 역을 알려 드립니다.",   // 2.39.0 (261013-A27)
            "통화 뒤 묻던 말 다시 여쭙기" to "목적지를 바꿀지, 어디로 가실지, 어떻게 가실지를 여쭙던 중에 전화가 오면, 통화가 끝난 뒤 통화 전에 여쭙던 것을 다시 여쭙니다라고 하고 그 물음을 다시 여쭙습니다. 통화가 15분 넘게 이어졌으면 다시 여쭙지 않습니다.",   // 2.39.0 (261013-A27)
            "문까지 이어 안내" to "점지도 끝 30미터 앞에서 협회가 모아 둔 문을 찾아 문까지 이어 안내합니다. 여기서부터는 위성 안내라 몇 미터 오차가 있을 수 있습니다. 문까지 몇 시 방향, 몇 걸음인지 자주 말씀드리고, 문 5미터 안에서 문 앞이라고 알리며 들어가는 쪽이 몇 시 방향인지 알려 드립니다. 위성이 흐리면 문 앞을 10미터까지 넓게 보고, 문을 90초 넘게 찾으면 문 쪽과 거리를 알려 드린 뒤 마칩니다. 문이 여럿이면 길 찾기 탭 맨 위에 다른 문으로 단추가 나옵니다. 말로 하기에서 다른 문이라고 하셔도 됩니다. 문까지 몇 시 방향, 몇 걸음인지는 세 걸음 넘게 걸으실 때마다 말씀드리고, 서 계시는 동안에는 같은 말을 되풀이하지 않습니다. 위성 오차가 15미터를 넘으면 문 방향이 틀릴 수 있으므로 방향을 말하지 않고, 위치 오차가 커서 문 방향을 정확히 알려 드릴 수 없다고 한 번만 알려 드립니다. 문을 찾는 동안에는 제자리에 계십니다라는 말도 하지 않습니다.",
            "내 문 담기" to "설정 탭의 점지도와 걸음에서 내 문을 여십시오. 문 두 걸음 앞에서 문 쪽을 보고 문 앞에서 한 번 찍기를 누르시고, 문을 지나 두 걸음 들어가서 한 번 더 찍기를 누르십시오. 두 자리 사이가 문으로, 들어가신 쪽이 들어가는 쪽으로 이 폰에 담깁니다. 문 찾기를 쓸 수 있는 폰은 첫 번째 찍을 때 카메라가 문 둘레 글자(호수, 출입구 같은 것)를 함께 읽어 담습니다. 사진은 담지 않습니다. 문까지 안내에서 내 문을 가장 먼저 씁니다. 이름을 적어 두시면 그 이름으로 말씀드립니다. 지우시려면 그 줄을 길게 누르시거나 톡백 동작에서 이 문 지우기를 고르십시오.",
            "함께 시험하기" to "점지도를 따라 걷는 중에 따라 걷기 다른 할 일 펼치기에서 함께 시험 번호 받기를 누르시면 네 자리 번호를 말씀드립니다. 곁의 자봉께 번호를 알려 주시면 자봉이 지금 자리와 다음 표시를 함께 따라 보며 점지도를 확인합니다. 마치실 때는 같은 자리의 함께 시험 끝내기를 누르십시오. 그만 걷기를 하셔도 함께 끝납니다.",
            "따라 걷는 동안 길목과 버스 정류장" to "점지도를 따라 걷는 중에 따라 걷기 다른 할 일 펼치기에서 이 길목은 어떻게 생겼습니까를 누르시면 지금 선 곳이 어떤 길목인지, 몇 시 방향으로 어느 길이 있는지 말씀드립니다. 지도에 그려진 얼개일 뿐이니 발밑은 지팡이로 살펴 주십시오. 가까운 버스 정류장을 누르시면 가까운 정류장 세 곳을 시 방향과 거리로 알려 드립니다. 말로 하기에서 길목, 정류장이라고 하셔도 됩니다.",
            "따라 걷는 동안 지나는 곳" to "점지도를 따라 걸으실 때 25미터 둘레의 가게와 조심할 곳을 3시 방향, 9시 방향, 앞으로 나누어 알려 드립니다. 뒤에 있는 것은 말하지 않습니다. 목적지 20미터 안에서는 문을 찾는 데 집중하도록 쉽니다. 끄고 켜기는 설정 탭 점지도와 걸음의 점지도 안내 설정 펼치기에서 지나는 곳 안내로 합니다.",
            "앱이 꺼졌다 켜져도 점지도로 이어 걷기" to "점지도를 따라 걷다가 앱이 꺼지거나 폰을 다시 켜셔도, 3시간 안이면 앱이 켜질 때 하던 점지도 따라 걷기를 이어 가고 길 찾기 첫 화면을 엽니다. 이어진 길을 걷던 중이었으면 걷던 구간부터 계속합니다. 그만 걷기나 여정 끝내기를 하시면 이어 가지 않습니다.",
            "여기 문제 있어요, 여기 걸렸어요" to "따라 걷다가 점자블록이 없어졌거나 공사 중이거나 무엇이 길을 막고 있으면 길 찾기 탭 맨 위의 여기 문제 있어요를 누르고 여섯 가지 가운데 고르십시오. 한마디를 적으셔도 되고 안 적으셔도 됩니다. 지금 자리와 함께 협회에 남습니다. 여기 걸렸어요는 이 자리가 걸리는 곳이라고 남겨 다음에 오시는 분께 60미터 앞에서 미리 알려 드리게 합니다.",
            "나만의 길 — 혼자 걸어서 그려 두기" to "설정 탭의 나만의 길, 또는 길 찾기 탭의 점지도를 누르면 나오는 나만의 길에서 엽니다. 누가 그려 주기를 기다리지 않고, 혼자 다니시는 길을 스스로 걸어서 그려 두는 기능입니다. 예전의 길손이 그린 길과 나만의 점지도가 이 이름으로 모였고, 이미 그려 두신 길은 그대로 있습니다. 말로 하기에서 나만의 길 시작 또는 나의 길 시작이라고 하시거나 나만의 길 시작 단추를 누르시면 걸음과 몸이 도는 방향으로 그리기 시작합니다. 위성은 쓰지 않습니다. 걸으시다가 남길 것이 있으면 말로 하기에서 여기 계단, 여기 오름턱, 여기 빵집처럼 말씀하십시오. 그 자리에 표시가 남습니다. 화면의 단추로 남기셔도 되고, 틀렸으면 바로 위의 빼기를 누르십시오. 다 오시면 도착이라고 말씀하십시오. 곧바로 이 폰에 담고 이름을 여쭙니다. 우리 집에서 약국까지처럼 말씀하시면 그 이름이 됩니다. 다음부터는 나만의 길에서 약국 가자라고 말씀하시면 따라 걸으실 수 있고, 시작한 곳의 이름을 말씀하시면 거꾸로 안내합니다. 그린 길은 이 폰에만 담기고 본인만 보십니다. 다른 분과 나누고 싶으실 때만 그 길을 골라 나누기를 누르십시오. 시작하는 곳과 끝나는 곳에 누구나 아는 이름을 적으시면, 양 끝을 20미터씩 자르고 길손님 이름과 그리신 날짜와 보폭을 뺀 공개본을 따로 만들어 먼저 읽어 드립니다. 예를 누르셔야 나누어집니다. 한번 나누시면 거둘 수 없고, 잘못된 곳을 고치는 것만 됩니다. 폰을 바꾸시거나 길눈을 지우시면 이 폰에만 담아 둔 길은 없어집니다. 전에 잠금말로 맡겨 두신 길은 맡겨 둔 길 찾아오기로 찾아오실 수 있습니다.",
            "거리와 방향을 말씀드리는 법" to "걸어가실 때 길눈은 아흔아홉 걸음까지는 걸음 수로, 그보다 멀면 미터로, 1킬로미터부터는 킬로미터로 말씀드립니다. 걸음 수는 재 두신 보폭으로 셈하며, 보폭을 재지 않으셨으면 미터로 말씀드립니다. 가깝다, 조금 더처럼 사람마다 뜻이 다른 말은 거리를 알리는 데 쓰지 않습니다. 방향을 모를 때는 몇 걸음 안에 있습니다, 방향은 확실하지 않습니다라고 말씀드립니다. 방향은 지금 몸이 향하신 쪽이 12시입니다. 길의 실제 방향은 바뀌지 않지만, 몸을 돌리시면 부르는 시계 방향도 함께 바뀝니다. 갈림길에서도 그린 분이 걷던 쪽이 아니라 지금 길손님이 향하신 쪽에 맞춰 몇 시 방향에 무엇이 있는지 말씀드립니다.",
            "손쉬운 사용과 함께 쓰기 — 바로가기, 톡백, 큰 글자, 음성 접근" to "안드로이드 접근성 기능과 길눈을 함께 쓰시면 단추를 찾지 않고도 길눈을 쓰실 수 있습니다. 첫째, 바로가기입니다. 홈 화면의 길눈 아이콘을 길게 누르시면 말로 하기, 지금 내 자리 듣기, 신호기 울려 줘, 집으로 가자, 날씨 어때, 가까운 점지도 찾아 줘가 나옵니다. 자주 쓰시는 것을 길게 눌러 홈 화면으로 끌어다 두시면 한 번 두드려 바로 쓰실 수 있습니다. 둘째, 톡백을 쓰시면 제목 단위로 건너뛰어 화면을 빨리 살피실 수 있습니다. 셋째, 큰 글자입니다. 설정, 디스플레이, 글자 크기와 스타일에서 글자를 키우시면 길눈 글자도 함께 커집니다. 넷째, 음성 접근(보이스 액세스)을 쓰시면 단추에 적힌 이름을 말해 누르실 수 있습니다.",   // 2.504.0 (이사장님 승인 2026-12-09 21시 「1」)
            "점지도에 담긴 길 표시 — 음향신호기, 차 드나드는 곳, 볼라드" to "점지도를 따라 걸으시면 그린 분이 남긴 표시를 미리 한 번, 그 자리에서 한 번 알려 드립니다. 새로 음향신호기가 있는 곳, 차가 드나드는 곳(주차장이나 건물의 차 출입구), 차 막는 기둥인 볼라드, 지하철 출입구, 화장실, 쉴 곳도 알려 드립니다. 음향신호기가 있는 곳에서는 신호기 울려 줘라고 말씀하시면 울립니다. 차가 드나드는 곳에서는 멈추고 차 소리를 들으신 뒤 건너십시오. 볼라드는 지팡이로 확인하며 지나가십시오. 이런 표시는 자봉 앱으로 점지도를 그리는 분들이 걸으며 남깁니다.",   // 2.504.0 (이사장님 승인 2026-12-09 「1」)
            "공지에 붙은 점지도 — 모임·행사 길 따라 걷기" to "모임이나 행사를 여는 곳이 그 자리로 가는 점지도를 그려 길눈 알림에 붙여 두면, 알림을 열었을 때 이 길 따라 걷기 단추가 나옵니다. 누르시면 그 점지도로 따라 걷기를 시작합니다. 말로 하기에서 공지 점지도 따라 가자, 모임 점지도 따라 가자라고 하셔도 가장 최근 공지에 붙은 점지도로 안내합니다. 모임을 여시는 분은 길눈 점지도 앱으로 역 출구에서 모임 장소 입구까지 그려, 공지에 길눈 점지도 줄을 함께 넣어 주십시오.",   // 2.503.0 (261209, 이사장님 승인 「1」)
            "걸음 오차 재기" to "설정 탭의 점지도와 걸음에서 걸음 오차 재기를 여십시오. 미리 재 둔 실제 거리와 내 보폭, 걷는 빠르기, 흰지팡이를 쓰시는지 고르고 재기 시작을 누르십시오. 끝까지 걸으신 뒤 다 걸었습니다를 누르시면 걸음으로 잰 거리와 위성으로 잰 거리가 실제 거리와 몇 퍼센트 다른지 알려 드립니다. 이 결과 담기를 누르시면 협회에 남아 점지도를 바로잡는 데 쓰입니다.",
            "통합 점지도와 그려 주신 분" to "같은 길을 여러 분이 그려 주시면 협회가 모두 종합해 가장 정확한 점지도 하나로 만들어 보여 드립니다. 그래서 같은 길이 목록에 여러 개 나오지 않습니다. 누가 그렸는지 알고 싶으시면 점지도에서 길을 고르신 뒤 그려 주신 분 듣기를 누르십시오. 통합 점지도는 그려 주신 분의 이름을 모두 들려 드리고, 이름을 밝히지 않으신 분은 이름 없이 그려 주신 분이라고 말씀드립니다.",
            "갈림길 설명 방법 — 랜드마크로, 길 이름으로" to "점지도를 따라 걸으시다 갈림길에 닿으면, 가실 쪽부터 짧게 알려 드립니다. 갈림길입니다, 12시 방향, 제기사거리 쪽으로 직진하세요, 또는 직진 여덟 걸음 뒤 9시 방향, 제기사거리 쪽으로 꺾습니다처럼 말씀드립니다. 나머지 방향은 저절로 읽지 않습니다. 길눈아 하고 부르신 뒤 갈림길 설명해 줘, 3시 방향은 어디야라고 물으시면 지금 몸이 향한 쪽에 맞춘 시계 방향으로 어느 쪽에 무엇이 있는지 알려 드립니다. 갈림길에서 스무 미터 안에 계실 때 답해 드립니다. 설명하는 방법은 세 가지입니다. 랜드마크로는 12시 방향 경동시장 쪽처럼 누구나 아는 곳으로, 길 이름으로는 12시 방향 고산자로처럼, 둘 다는 12시 방향 고산자로, 경동시장 쪽처럼 말씀드립니다. 처음에는 랜드마크로 되어 있고, 알려진 곳이 없는 쪽은 길 이름으로 말씀드립니다. 바꾸시려면 설정 탭의 점지도와 걸음에서 갈림길 설명 방법을 누르시거나, 말로 하기에서 랜드마크로 설명해 줘, 길 이름으로 설명해 줘, 랜드마크와 길 이름으로 설명해 줘라고 하십시오. 갈림길에 서서 몸을 돌리신 뒤 3시 방향은 어디야, 갈림길 다시 설명해 줘라고 물으시면 새로 향하신 쪽에 맞춰 다시 말씀드립니다. 길 이름과 랜드마크는 자원봉사자가 아니라 협회가 지도에서 찾아 붙인 것이라 실제와 다를 수 있습니다. 걷는 거리와 방향 안내는 그대로 걸음과 몸 방향으로 합니다.",
            "점지도 안내 설정" to "설정 탭의 점지도와 걸음에서 점지도 안내 설정 펼치기를 여십시오. 걸을 때 확신음을 끄고 켜실 수 있고, 끄셔도 방향이 틀어졌을 때의 말은 그대로 나옵니다. 제대로 가고 있다는 말은 5미터, 10미터, 20미터 가운데 고르십니다. 그린 분이 남긴 말 듣기는 길눈 목소리와 그린 분 목소리 둘 다, 길눈 목소리만, 그린 분 목소리만 가운데 고르십니다. 지나는 곳 안내도 여기서 끄고 켭니다. 말하기 설정에서 바꾸셔도 같은 값이 바뀝니다.",
            "꺾는 곳 진동" to "점지도를 따라 걷다가 지금 도십시오라고 말씀드릴 때 폰과 갤럭시 워치가 함께 떱니다. 2시에서 5시 방향으로 도실 때는 길게 한 번, 7시에서 10시 방향은 짧게 두 번, 뒤로 도실 때는 아주 길게 한 번입니다. 곧게 가시는 곳에서는 떨지 않습니다. 도착하면 세 번 떱니다.",
            "리모컨 배우기" to "설정 탭의 기기 설정에서 리모컨 배우기를 여십시오. 블루투스 리모컨을 폰과 먼저 연결한 뒤, 1번 자리 익히기를 누르고 리모컨 단추를 한 번 누르시면 그 단추가 지금 어디입니까에 담깁니다. 2번은 다음에 무엇이 있습니까, 3번은 다시 말해 주기입니다. 익힌 단추는 점지도를 따라 걷는 동안 길 찾기 첫 화면이 켜져 있을 때 쓰입니다. 폰이 잠겨 있을 때는 이어폰 단추를 쓰십시오. 소리 크기 단추만 보내는 리모컨은 쓸 수 없고, 전자책 페이지 넘김 리모컨이 잘 맞습니다.",
            "이어폰·리모컨 단추" to "점지도를 따라 걷거나 되짚어 나가거나 말로 적은 나만의 길을 걷는 동안에는 이어폰이나 리모컨의 단추를 길눈이 받습니다. 재생 단추는 마지막 안내를 다시 들려 드리고, 음향신호기 앞이면 신호 안내를 울립니다. 재생 단추를 0.6초 넘게 길게 누르시면 화면이 꺼져 있어도 말로 하기가 열립니다. 다음 단추는 걷는 중이면 다음에 무엇이 있는지, 되짚어 나가는 중이면 지금 할 일을, 아니면 지금 내 자리를 알려 드립니다. 이전 단추는 앞 안내를 다시 들려 드립니다. 안드로이드는 마지막으로 소리를 낸 앱에 단추를 넘겨주므로 안내 중에는 길눈이 소리 없는 소리를 틀어 단추를 받습니다. 안내가 끝나면 음악 앱이 다시 단추를 받습니다. 설정 탭의 기기 설정에서 안내 중 이어폰 단추 받기를 끄시면 음악 앱이 단추를 받습니다.",
            "이어폰 앞 안내 거듭 듣기" to "이어폰의 이전 단추를 누르시면 방금 한 말의 앞 말을 다시 들려 드리고, 거듭 누르시면 한 말씩 더 앞으로 갑니다. 새 안내가 나오면 처음부터 다시 셉니다.",
            "되짚어 나가기 — 들어온 길로 혼자 나오기" to "길 찾기 탭의 그 밖에 펼치기 안에 있습니다. 병원 진료실처럼 건물 안에 들어가실 때 들어갑니다 — 지금부터 길을 기억하기를 누르시고 평소처럼 걸어 들어가십시오. 걸음 수와 방향으로 길을 기억합니다. 기억하는 동안에는 나갑니다 — 왔던 길 되짚어 나가기, 지금 상태 듣기, 길 기억 멈추기 — 기억한 길은 남깁니다가 있습니다. 나오실 때 나갑니다 — 왔던 길 되짚어 나가기를 누르시거나, 기억을 멈추신 뒤라면 첫 줄의 되짚어 나가기 — 기억한 몇 걸음, 몇 번 꺾은 길로 나가기를 누르시면, 먼저 몇 시 방향으로 돌아 서실지 알려 드리고, 몇 걸음 걸으신 뒤 몇 시 방향으로 꺾으실지 차례로 말씀드립니다. 꺾는 곳 다섯 걸음 앞에서 미리, 열 걸음마다 남은 걸음을, 방향이 크게 어긋나면 돌아 서실 쪽을 알려 드립니다. 안내하는 동안에는 지금 할 일 다시 듣기와 되짚어 나가기 멈추기가 있습니다. 기억한 길이 있을 때 새로 들어갑니다 — 다시 기억하기를 누르시면 기억한 길을 지우고 새로 기억할지 한 번 여쭙고, 10초 안에 한 번 더 누르셔야 새로 기억합니다. 그 전에는 아무것도 지우지 않습니다. 기억한 길 지우기를 누르시면 바로 지웁니다. 기억하거나 안내하는 동안에는 길 찾기 탭 위쪽, 보아드림 서비스 단추 아래에 되짚어 나가기 한 줄이 나옵니다. 말로 하기에서 길 기억해 줘, 되짚어 나가자라고 하셔도 됩니다. 기억한 길은 이 폰에만 남고 지우실 때까지 남습니다. 어긋날 수 있으니 벽과 손잡이를 함께 짚어 가십시오.",   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 되짚어 나가기 단추를 두 앱 같게
            "말로 적은 나만의 길 — 실내 길 따라 걷기" to "건물 안처럼 위성이 닿지 않는 곳에서, 몸으로 익힌 길을 말로 적어 따라 걷는 실내용 기능입니다. 바깥의 처음 가는 길은 점지도를 쓰십시오. 길 찾기 탭의 그 밖에 펼치기 안에 있습니다. 몸으로 익혀 말로 적어 둔 실내 길을 손대지 않고 따라 걷게 해 드립니다. 끝까지 걸으신 길은 폰이 기억해, 다음에 말로 적은 나만의 길을 여시면 되돌아가는 길(사무실에서 집으로 걸으셨으면 집에서 사무실로)이 맨 위에 나오고 커서도 거기 섭니다. 말로 하기에서 말로 적은 나만의 길이라고만 하셔도 되돌아가는 길을 바로 시작합니다. 사무실에서 집으로 걷기처럼 어디서 어디로인지 적힌 단추를 한 번 누르시면, 그 뒤로는 폰이 걸음을 세고 방향을 보며 정해진 걸음에 닿으면 다음 안내를 스스로 말씀드립니다. 세 걸음 앞에서 다음 할 일을 미리 알려 드리고, 방향이 크게 틀어지면 멈추시라고 하며 몇 시 방향으로 돌아 서실지를, 예상보다 많이 걸으시면 확인하시라고 알려 드립니다. 엘리베이터는 기압계로 층이 바뀐 것을 알고, 멈춘 뒤 두 걸음을 걸으시면 내리신 것으로 봅니다(기압계가 없는 폰은 멈췄다가 다시 걸으시면). 걸음은 폰의 흔들림과 만보기로 함께 셉니다. 45초 넘게 안내가 나아가지 않으면 길눈이 먼저 지금 어디쯤이신지 여쭙습니다. 다음, 계신 곳, 또는 계속이라고 대답해 주십시오. 걷는 중에는 엘리베이터처럼 단계 이름만 말씀하셔도 그 단계로 맞춥니다. 걷는 동안 길 찾기 탭 위쪽, 보아드림 서비스 단추 아래에 한 줄이 나옵니다. 말로 하기에서 다시라고 하시면 지금 안내를 다시 말씀드리고, 안내 끝이라고 하시면 마칩니다. 그만이라고만 하시면 하던 말만 멈춥니다. 길을 시작하면 길눈이 지금 어디 계신지 여쭙습니다. 사무실 문 앞, 엘리베이터 앞처럼 말씀하시면 그곳이 든 단계부터 안내하고, 처음이라고 하시면 처음부터 안내합니다. 걷다가 안내가 실제 자리와 어긋나면 지금 엘리베이터 앞이야처럼 말씀하십시오. 그 단계로 바로 맞춥니다. 다음이라고 하시면 다음 단계로, 이전 단계라고 하시면 앞 단계로 갑니다. 문처럼 걸음 수가 없는 대목은 방향을 바꾸시거나 여덟 걸음을 걸으시면 다음으로 넘어갑니다. 중간에 그만두신 길은 다음에 시작할 때 이어서 갈지 여쭙습니다. 나스 음악 열쇠를 넣은 폰에서만 쓰실 수 있습니다.",   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 말로 그린 길 방향 안내
            "음성유도기와 승강기" to "길 찾기 탭의 그 밖에 펼치기 안에 있습니다. 여시면 지금 자리에서 가까운 지하철역 다섯 곳을 찾습니다. 역을 누르시면 음성유도기가 몇 곳, 엘리베이터와 에스컬레이터가 몇 대인지 알려 드리고, 펼치기를 여시면 어디에 있는지와 몇 층에서 몇 층까지 다니는지를 다섯 곳씩 읽어 드립니다. 서울교통공사 자료로 서울 1호선부터 8호선까지만 있고, 실제와 다를 수 있습니다. 말로 하기에서 음성유도기 어디 있어, 역 엘리베이터 어디 있어라고 하셔도 됩니다.",
            "흔들면 자리 번호 — 보아드림 서비스 열기 또는 국가지점번호" to "설정 탭의 폰 펼치기 안의 흔들면 자리 번호에서 폰 흔들기를 켜십시오. 처음에는 꺼져 있습니다. 켜 두시면 폰을 세게 두 번 흔드실 때 보아드림 서비스가 곧바로 열립니다. 흔들면 하는 일을 누르시면 지금 자리의 국가지점번호 말하기로 바뀝니다. 국가지점번호는 산과 강과 바닷가처럼 도로명주소가 없는 곳에서 119가 쓰는 위치 번호이며, 폰이 스스로 셈하므로 통신이 끊겨도 됩니다. 숫자는 119에 불러 드리기 좋게 한 자씩 끊어 읽습니다. 걷다가 한 번 튀는 것은 흔들기로 치지 않습니다.",
            "QR 찾기" to "길 찾기 탭의 그 밖에 펼치기 안에 있습니다. 여시면 카메라가 켜지고 둘레의 QR을 저절로 찾습니다. 폰을 가슴 높이로 세워 들고 천천히 움직이십시오. 잡히면 삐 소리와 진동이 나고, 무엇이 담긴 QR인지와 카메라의 어느 쪽에 있는지를 알려 드립니다. 주소면 이 주소 열기, 전화번호면 이 번호로 전화 걸기가 나오고, 글 복사하기와 다른 QR 찾기 — 계속이 있습니다. 1분 동안 잡히지 않으면 찾는 중이라고 알려 드립니다. 어두우면 알아 두실 것 펼치기 안의 손전등을 켜십시오. 카메라 사진은 어디로도 보내지 않고 폰 안에서만 읽으며, 화면을 떠나면 카메라는 저절로 꺼집니다. 말로 하기에서 QR 찾아 줘라고 하셔도 됩니다.",
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 겉 단추를 실제대로(두 단추만이 아님), 펼치면 수를 한 번 알림
            // 2.92.0 (261109-A80, 이사장님 승인 2026-11-09 「1」) 찾는 글자로 길잡기
            "카메라 눈 — 카메라를 대면 보는 대로 알려 주기" to "카메라 눈이 떠 있는 동안 화면 맨 위에는 길눈이 지금 보고 있는 장면이 나오고, 그 아래에 마지막으로 알려 드린 말이 노란 바탕의 큰 글자로 나옵니다. 곁에 있는 분께 화면을 보여 주시면 길눈이 무엇을 보고 있는지 함께 아실 수 있습니다. 메타 안경을 눈으로 쓰실 때는 안경이 보는 장면이 나옵니다. 보아드림 서비스나 전화를 하시느라 저절로 감긴 카메라 눈은 통화가 끝나면 다시 뜹니다. 눈 떠 줘, 눈 감아라고 하셔도 됩니다. 둘러보기 탭의 카메라 눈을 누르시거나, 말로 하기에서 보는 대로 알려 줘, 앞에 보자, 뭐가 보이니, 보이는 거 말해 줘, 보이는 거 읽어 줘, 있는 대로 얘기해 줘라고 하셔도 열리고 카메라가 바로 켜집니다. 폰 뒤쪽 카메라가 향하는 곳의 글자, 사람, 지폐와 카드, 상품 바코드, 물건을 따로 고르지 않으셔도 보는 대로 알려 드립니다. 켜신 뒤 3초쯤 지나면 앞에 있는 것부터 말합니다. 물건은 컵, 책상처럼 이름만 말하고, 다른 곳을 보셨다가 다시 보시면 또 말합니다. 그대로 보고 계시면 15초쯤마다 다시 말합니다. 보고 있어라고 물으셔도 대답합니다. 여러 가지가 함께 보이면 다가오는 사람, 사람, 지폐, 상품, 글자, 물건 차례로 하나씩 말합니다. 지금 앞에 무엇이 있는지 모두 듣기를 누르시거나 뭐가 보여라고 하시면 물건과 색, 글자를 한 번에 모아 알려 드립니다. 보고 싶은 것에서 모두, 글자만, 사람만, 물건만을 고르십니다. 글자만 읽어 줘, 사람만 알려 줘, 물건만 봐 줘, 모두 봐 줘라고 말씀하셔도 됩니다. 글을 읽다가 폰을 다른 곳으로 돌리시면 읽던 글을 멈추고 새로 보이는 것을 알려 드립니다. 그만이라고 하시거나 화면을 떠나시면 카메라를 끕니다. 사진은 담지도 보내지도 않습니다. 상품 이름을 찾을 때만 바코드 번호를 인터넷으로 보냅니다.",
            // 2.515.0 (261223-A143, 이사장님 12-23 14시 44분, 아이폰과 같음)
            "걸을 때 저절로 눈 뜨기 — 카메라 눈은 필요할 때만(2.516.14)" to "카메라 눈은 늘 떠 있지 않고 필요할 때만 뜹니다. 배터리를 아끼고 쓸데없는 말이 끼어들지 않게 하려는 것입니다. 길눈을 켜시면 카메라를 몇 초만 열어 밝은 곳인지 어두운 곳인지와 지금 시각을 한 번 알려 드리고 바로 눈을 감습니다. 눈이 뜨는 때는 이렇습니다. 둘러보기 탭의 카메라 눈을 누르실 때, 말로 보는 대로 알려 줘, 앞에 봐 줘라고 하실 때, 그리고 걷는 안내나 점지도 따라 걷기를 시작하시거나 차에서 내려 걸으실 때입니다. 걸으실 때 저절로 뜨는 것은 설정 탭 말하기 설정의 걸을 때 저절로 눈 뜨기로 켜고 끕니다. 처음에는 켜져 있습니다. 눈이 감기는 때는 이렇습니다. 방송, 라디오, TV, 음악을 트실 때, 통역을 시작하실 때, 도착하셨거나 여정을 끝내셨을 때, 하던 일 멈추기를 누르실 때, 둘러보기에서 다른 탭으로 옮기실 때, 폰을 주머니나 가방에 넣어 30초 넘게 캄캄할 때입니다. 다만 걸으시는 중에는 방송이나 음악을 트시거나 탭을 옮기셔도 발 앞을 보려고 눈을 감지 않습니다. 눈을 뜨고 감을 때마다 짧은 소리와 함께 한 번만 알려 드립니다. 메타 안경도 같아서 걸으실 때만 저절로 안경 카메라로 봅니다. 폰 전지가 20퍼센트 아래이고 충전 중이 아니면 걸으실 때도 저절로 뜨지 않습니다. 사진은 담지도 보내지도 않습니다.",   // 2.516.14 할일장 50 (아이폰과 같음)
            "커서 따라 읽기 — 모니터에서 커서와 마우스가 가는 줄만 읽기(2.516.12)" to "모니터 앞에서 화면 전체를 읽지 않고, 지금 일하시는 곳만 따라가며 읽어 드립니다. 말로 하기에서 커서 따라 읽어 줘, 마우스 따라 읽어 줘라고 하시거나, 카메라 눈 화면의 커서 따라 읽기를 누르십시오. 폰 뒤쪽 카메라를 모니터 쪽으로 향해 세워 두시거나 메타 안경을 쓰고 가만히 보아 주십시오. 그러면 길눈이 앞 장면과 지금 장면을 견주어 조금만 바뀐 곳, 곧 깜박이는 글자 커서나 움직인 마우스, 옮겨 간 선택 칸을 찾고, 그 자리에 걸치거나 가장 가까운 한 줄만 읽어 드립니다. 글자를 치시거나 화살표로 옮기시거나 마우스를 움직이시면 새 자리의 줄을 읽고, 커서가 옮겨 가면 읽던 줄을 끊고 새 줄을 읽습니다. 커서가 그대로면 같은 줄을 되풀이하지 않습니다. 같은 줄을 다시 들으시려면 읽어라고 하십시오. 폰이나 고개가 움직이거나 화면이 넘어가면 멈출 때까지 기다렸다가 다시 찾습니다. 커서를 찾지 못하면 15초에 한 번 커서를 찾는 중이라고 알려 드립니다. 이때는 글자를 하나 치시거나 마우스를 조금 움직여 주십시오. 이 동안에는 장면 해설, 사람, 물건 말이 끼어들지 않습니다. 끄시려면 커서 그만, 또는 모두 봐 줘라고 하십시오. 모니터를 카메라로 보는 것이라 작은 글자는 틀리게 읽힐 수 있고, 마우스 화살표는 작아서 멀리서는 놓칠 수 있습니다. 화면을 크게 하시거나 폰을 조금 가까이 두시면 더 잘 됩니다. 사진과 글은 폰 안에서만 쓰고 담지 않습니다. 2.516.17부터는 받아쓰기가 커서를 고속이나 고서처럼 비슷한 소리로 적어도 커서 따라 읽기로 알아듣습니다. 깜박이는 커서 자리에서 카메라로 읽은 글이 조금씩 달라도 10초 안에는 같은 줄로 보아 되읽지 않고, 한두 자로 짧게 잘못 읽힌 것도 읽지 않습니다.",   // 2.516.12 (아이폰과 같음)
            "전체 읽기 — 책자 한 쪽을 훑으면 모아서 처음부터 끝까지" to "책자나 안내문이 한눈에 다 들어오지 않을 때, 천천히 훑으시면 길눈이 보인 글을 모아 한 번에 읽어 드립니다. 카메라 눈 화면의 전체 읽기를 누르시거나 전체 읽어 줘, 책자 읽어 줘라고 하십시오. 글에서 두 뼘쯤 떼고 12시 쪽에서 6시 쪽으로 천천히 훑으시면, 새 글을 볼 때마다 짧은 소리가 납니다. 글이 화면 끝에 걸리면 3시 쪽에 글이 더 있습니다처럼 알려 드립니다. 새 글이 6초쯤 없으면 모은 글을 차례로 읽습니다. 기다리지 않고 들으시려면 다 봤어라고 하시거나 단추를 한 번 더 누르십시오. 두 단으로 나뉜 쪽은 9시 쪽 단부터 읽습니다. 글이 길면 2천 글자쯤에서 쉬고, 나머지 읽어 줘라고 하시면 이어서 읽습니다. 모으고 읽는 동안에는 사람과 물건 말이 끼어들지 않습니다. 한 번에 2분까지 모으며, 다음 쪽은 다시 전체 읽어 줘라고 하십시오. 기계가 읽는 것이라 작은 글자나 꾸민 글자는 빠지거나 틀릴 수 있습니다. 글과 사진은 폰 안에서만 쓰고 담지 않습니다.",
            "공간 보기 — 한 바퀴 돌며 어느 쪽에 무엇이 있는지 듣기" to "방이나 가게에 들어가셨을 때, 둘레에 무엇이 어느 쪽에 있는지 한 번에 듣는 기능입니다. 카메라 눈 화면의 공간 보기를 누르시거나 여기 어떤 곳이야, 공간 설명해 줘, 방 안에 뭐가 있어라고 하십시오. 지금 보시는 쪽이 12시가 됩니다. 제자리에서 3시 쪽으로 천천히 한 바퀴 도십시오. 3시, 6시, 9시 쪽을 지날 때마다 알려 드리고, 다 도시면 12시 방향에 책상, 모니터, 3시 방향에 책장처럼 차례로 말씀드립니다. 9시 쪽으로 도셔도 됩니다. 다 돌지 않고 들으시려면 다 돌았어라고 하시거나 단추를 한 번 더 누르십시오. 보지 못한 쪽이 있으면 그것도 말씀드립니다. 한 바퀴에 20초쯤이 알맞고, 너무 빨리 도시면 놓칩니다. 도시는 동안에는 폰을 몸에 지니고 계십시오. 폰의 센서로 몸이 돈 각도를 잽니다. 방의 크기는 아직 말하지 못합니다. 기계가 알아본 것이라 빠지거나 틀릴 수 있습니다. 폰 안에서만 하고 사진은 담지도 보내지도 않습니다.",
            "카메라 눈이 색깔만 말할 때 — 모두 봐 줘" to "카메라 눈은 켤 때마다 모두 보기로 시작합니다. 켠 동안 물건만, 사람만, 글자만으로 바꾸시면 장면 해설 같은 다른 것은 쉽니다. 다시 다 보시려면 모두 봐 줘라고 하십시오. 카메라 눈을 껐다 켜셔도 모두로 돌아옵니다. 함께 볼 때 앞사람은 한 번만 말씀드리고 벨 소리도 한 번만 냅니다. 빠르게 다가오는 사람은 따로 알려 드립니다.",
            "멀리 보기와 가까이 보기 — 멀리 봐 줘, 가까이 봐 줘, 넓게 봐 줘, 좁게 봐 줘" to "멀리 봐 줘라고 하시면 세 배로 당겨 멀리 있는 사람과 글자를 봅니다. 사람은 40미터쯤까지 알려 드립니다. 가까이 봐 줘라고 하시면 보통으로 돌아옵니다. 넓게 봐 줘는 더 넓은 곳을, 좁게 봐 줘는 두 배로 당겨 봅니다. 카메라 눈이 꺼져 있어도 이렇게 말씀하시면 켜지면서 그렇게 봅니다. 카메라 눈 화면의 보는 넓이에서 고르셔도 됩니다. 멀리 보기는 가운데만 크게 보는 것이라 바로 앞과 옆 사람을 놓칠 수 있습니다. 서서 둘러보실 때만 쓰시고, 걸으실 때는 가까이 봐 줘라고 하십시오. 찻길을 건너도 되는지는 이 기능으로 판단하지 마십시오. 사람이 있다는 것은 알려 드리지만, 멀리 있는 분이 누구인지는 가려내지 못합니다. 카메라 눈을 끄시면 멀리 보기도 풀립니다.",
            "책 읽기와 보는 넓이" to "카메라 눈 화면과 즉석 글자 읽기 화면에 있습니다. 책 읽기를 켜시면 읽던 글을 끊지 않고 차례로 끝까지 읽고, 다 읽으면 다음 쪽으로 넘기시라고 알려 드립니다. 책 읽기 켜 줘, 책 읽기 꺼 줘라고 말씀하셔도 됩니다. 보는 넓이는 누르실 때마다 보통, 좁게, 멀리, 넓게로 바뀝니다. 넓게는 한 번에 더 넓은 곳을 보고, 좁게는 두 배로, 멀리는 세 배로 크게 봅니다. 넓게 보는 카메라가 없는 폰에서는 보통으로 둡니다. 카메라 눈이 켜져 있을 때 넓게 봐 줘, 좁게 봐 줘, 멀리 봐 줘, 가까이 봐 줘라고 하셔도 됩니다.",
            "찾는 글자로 길잡기 — 105호, 화장실 표지, 출구 번호 찾기" to "즉석 글자 읽기 화면의 찾을 글자 칸에 105호나 약국처럼 적고 이 글자 찾기를 누르시거나, 화장실 표지 찾기, 엘리베이터 표지 찾기 단추를 누르십시오. 말로 하기에서 105호 찾아 줘, B105호 어디야, 화장실 표지 찾아 줘, 7번 출구 표지 찾아 줘, 카메라로 엘리베이터 찾아 줘, 약국 글자 찾아 줘라고 하셔도 됩니다. 그러면 보이는 글을 모두 읽지 않고 그 글자만 찾습니다. 폰을 가슴 앞에 세워 들고 천천히 9시에서 3시 쪽으로 비추시면, 보일 때 찾았습니다, 1시 방향에 B105처럼 시계 방향으로 알립니다. 화면 가운데를 12시, 왼쪽 끝을 10시, 오른쪽 끝을 2시로 셉니다. 가운데에 오면 떨림과 확신음과 함께 정면이라고 알리고, 글자가 크게 보일수록 가까이, 아주 가까이라고 덧붙입니다. 8초 넘게 안 보이면 벗어났다고 한 번 알리고, 아직 못 찾았으면 15초마다 한 번 찾는 중이라고 알립니다. 3분 동안 못 찾거나 화면을 떠나시면 카메라를 끕니다. 찾기 그만 단추를 누르시면 보이는 글자를 모두 읽는 처음 방식으로 돌아갑니다. 문 찾기가 30초 동안 문을 못 찾으면, 찍어 두신 문 글자가 있을 때 그 글자로 이어 찾습니다. 문패 글자로 문 앞에 닿으신 뒤 두 걸음 지나시면 그 자리를 내 문에 담습니다. 사진과 글은 어디로도 보내지 않고 인터넷 없이 폰 안에서만 찾습니다.",
            "즉석 글자 읽기 — 카메라를 대면 곧바로" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 글자 읽어 줘라고 하셔도 열립니다. 화면을 여시면 바로 읽기 시작합니다. 사진을 찍지 않아도 폰을 글자 쪽으로 세워 들고 천천히 움직이시면, 보이는 글자를 위에서 아래 차례로 곧바로 읽어 드립니다. 한 번 읽은 줄은 30초 안에 되풀이하지 않고 새로 보인 글만 읽습니다. 글자가 화면 끝에 걸려 잘리면 폰을 어느 쪽으로 옮기실지 3초에 한 번까지 알려 드립니다. 겉에는 멈추기와 이어 읽기, 방금 읽은 것 다시 듣기, 읽은 글 펼치기, 카메라 눈 말소리 켜기와 끄기, 알아 두실 것 펼치기가 차례로 있습니다. 읽은 글은 읽은 글 펼치기에 다섯 줄씩 남고, 펼치시면 모두 몇 줄인지 한 번 알려 드립니다. 어두우면 알아 두실 것 펼치기 안의 손전등을 켜십시오. 카메라 눈 말소리를 끄시면 말 없이 화면 글자로만 남습니다. 3분 동안 새 글이 없거나 화면을 떠나시면 카메라를 끕니다. 그만이라고 하셔도 멈춥니다. 사진과 글은 어디로도 보내지 않고 인터넷 없이 폰 안에서만 읽습니다.",
            "사람 감지 — 앞의 사람을 방향과 걸음 수로" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 사람 있어라고 하셔도 열립니다. 화면을 여시면 바로 시작합니다. 폰을 가슴 앞에 세워 들거나 목걸이로 걸고 걸으시면, 앞에 사람이 있을 때 1시 방향 사람, 3걸음처럼 알려 드립니다. 안드로이드에서는 한 번에 가장 뚜렷한 한 사람을 알려 드립니다. 3미터 안으로 가까워지면 확신음이 1초마다, 1.5미터 안이면 0.5초마다 울립니다. 말은 3초에 한 번쯤 바뀔 때만 하고, 사람이 사라지면 앞에 사람이 없습니다라고 한 번 알립니다. 지금 앞 다시 듣기를 누르시면 지금 상태를 다시 들려 드립니다. 거리는 사람 몸통 길이를 기준으로 어림한 것이라 앉은 사람이나 아이는 실제보다 멀게 들릴 수 있습니다. 카메라 눈 말소리를 끄시면 말 없이 확신음으로만 알립니다. 10분 동안 사람이 보이지 않거나 화면을 떠나시면 카메라를 끕니다. 그만이라고 하셔도 멈춥니다. 얼굴을 알아보거나 사진을 담지 않으며, 인터넷 없이 폰 안에서만 돕니다.",
            "빛 알아보기 — 불이 켜졌는지, 창이 어느 쪽인지" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 불 켜져 있어, 빛 알려 줘, 밝은 쪽 찾아 줘라고 하셔도 열립니다. 화면을 여시면 바로 시작합니다. 폰 뒤쪽 카메라가 보는 쪽이 밝을수록 높은 소리가 납니다. 폰을 천천히 돌리시면 가장 밝은 쪽에서 이쪽이 가장 밝습니다라고 알려 드려, 창이나 켜진 불이 어느 쪽인지 찾으실 수 있습니다. 불이 켜지거나 꺼지면 불이 켜진 듯합니다, 불이 꺼진 듯합니다라고 알려 드립니다. 밝기가 바뀌면 캄캄합니다, 어둡습니다, 실내 불빛 밝기입니다, 밝습니다, 햇빛처럼 아주 밝습니다 가운데 하나로 3초에 한 번까지 알려 드립니다. 지금 밝기 듣기를 누르시면 지금 밝기를 다시 들려 드립니다. 높낮이 소리를 끄시면 말로만, 카메라 눈 말소리를 끄시면 높낮이 소리로만 알려 드립니다. 10분 동안 밝기가 바뀌지 않거나 화면을 떠나시면 카메라를 끕니다. 그만이라고 하셔도 멈춥니다. 폰 안에서만 살피며 사진은 담지도 보내지도 않습니다.",
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 카메라 눈 화면을 모두 적고, 단추가 없는 화면을 밝힘
            "카메라 눈 말소리" to "설정 탭의 말하기 설정과 카메라 눈 화면마다 있습니다. 카메라 눈 화면은 즉석 글자 읽기, 가리키고 말하기, 사람 감지, 상품 바코드 읽기, 지폐와 색깔 알아보기, 빛 알아보기, 한마디 설명, 문 찾기입니다. 처음에는 켜져 있습니다. 끄시면 카메라 눈이 말 없이 확신음이나 높낮이 소리, 화면 글자로만 알립니다. 다만 상품 이름은 꺼 두셔도 읽어 드립니다. 켜고 끈 것과 끌 수 없는 안전 경고(발 앞 계단·턱 알림)는 그대로 말씀드립니다. 사진 읽어 주기와 안면인식에는 이 단추가 없고 늘 말씀드립니다.",
            "문 찾기 — 관리자 시험 중" to "안드로이드에서는 관리자 시험 중이라 나스 음악 열쇠를 넣은 폰의 설정 탭 더 보기, 관리자 시험 안과 길 찾기 탭 그 밖에 펼치기에만 보입니다. 안드로이드에는 문 자체를 알아보는 기능이 없어, 문 위나 옆의 호수, 출입구, 화장실, 당기세요 같은 짧은 글자를 카메라로 찾아 몇 시 방향 문, 약 몇 걸음인지 알려 드립니다. 걸음은 글자 크기로 어림한 것입니다. 문 찾기 켜기를 누르시고 폰을 가슴 앞에 세워 들고 천천히 걸으십시오. 문 글자가 보이면 확신음과 함께 알려 드리고, 3초에 한 번쯤 바뀔 때만 말씀드립니다. 문 바로 앞에 이르면 도착 소리와 함께 알리고 카메라를 끕니다. 문이 보이지 않는 동안에는 8초마다 문을 찾고 있다고 알려 드리고, 30초가 지나도록 문이 한 번도 보이지 않으면 카메라를 끈 뒤 사진 읽어 주기로 문 앞을 찍어 보시거나 보아드림 서비스로 현장영상해설사에게 요청하시기를 권해 드립니다. 점지도 문까지 안내에서는 90초까지 찾고, 문이 보인 뒤 3분 넘게 닿지 못하면 끕니다. 나스 음악 열쇠를 넣은 폰에서는 점지도 문까지 안내에서 문 10미터 안에 드시거나 걸어서 목적지에 닿으시면 저절로 켜지고, 내 문 두 번 찍기 때 문 둘레 글자를 함께 담습니다. 내 문에 글자를 담아 두신 문을 찾아가실 때는 찍어 두신 문인지, 옆 문인지도 알려 드리고, 문 바로 앞을 알린 뒤 문을 지나 두 걸음 들어가시면 손대지 않아도 두 번 찍은 것으로 그 문을 내 문에 담습니다. 글자가 없는 문은 찾지 못하니 지팡이로 꼭 함께 확인하십시오. 그만이라고 하시면 멈춥니다.",   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 문 찾기 30초 규칙을 실제대로
            "발 앞 계단·턱 알림 — 관리자 시험 중" to "관리자 시험 중인 기능이라 관리자 열쇠가 있는 폰의 설정 탭 더 보기, 관리자 시험 안에만 보입니다. 구글 AR 깊이 재기를 지원하는 폰에서만 되며, 구글 플레이 AR 서비스가 없으면 설치 화면을 엽니다. 화면을 여시면 바로 시작합니다. 폰을 가슴 앞에 들고 카메라가 앞쪽 바닥을 보도록 조금 숙여 걸으시면, 발 앞 바닥이 갑자기 꺼지거나 솟는 곳을 두 걸음 앞, 내려가는 턱, 약 15센티미터처럼 경고음과 함께 알려 드립니다. 40센티미터가 넘으면 크게 꺼진 곳, 앞을 막는 높은 것으로 알려 드립니다. 같은 턱은 한 걸음 넘게 가까워질 때만 다시 알립니다. 안전 경고라 말소리를 꺼도 늘 알립니다. 계단이 몇 단인지는 세지 않습니다. 앞쪽 바닥이 15초 넘게 안 보이면 폰을 더 숙여 달라고 말씀드립니다. 20분이 지나거나 화면을 떠나시면 끕니다. 그만이라고 하셔도 멈춥니다. 지팡이를 대신하지 않으며 지팡이와 함께 쓰십시오. 폰 안에서만 살피며 사진이나 깊이 자료를 담지도 보내지도 않습니다.",
            "한마디 설명 — 인터넷 없이 카메라 앞을 한마디로" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 한마디 설명이라고 하셔도 열립니다. 이게 뭐야, 뭐가 보여라고 하시면 카메라 눈을 떠서 앞에 있는 것과 보이는 글을 곧 말씀드립니다. 카메라 눈이 켜져 있을 때 읽어, 또는 읽어 줘라고만 하셔도 앞에 있는 글을 모두 읽어 드립니다. 몇 번을 거듭 물으셔도 그때 보이는 것을 새로 말씀드립니다. 화면을 여시면 바로 시작합니다. 폰 뒤쪽 카메라를 궁금한 쪽으로 향하시면 보이는 것을 컵, 책상처럼 대강 한마디로 알려 드립니다. 얼굴이 보이는 사람이 있으면 몇 명인지, 글자가 있으면 글자라고 덧붙입니다. 새로 보이거나 다시 보인 것이 있으면 4초에 한 번까지, 그대로면 15초쯤마다 말씀드립니다. 인터넷 없이 폰 안에서만 짐작하는 것이라 틀릴 수 있으니 참고로만 들으십시오. 자세한 설명은 사진 읽어 주기를, 글자를 읽으시려면 즉석 글자 읽기를 쓰십시오. 카메라 눈 말소리를 끄시면 말 없이 화면 글자로만 남습니다. 방금 한마디 다시 듣기를 누르시면 마지막 한마디를 다시 들려 드립니다. 5분 동안 새로 알릴 것이 없거나 화면을 떠나시면 카메라를 끕니다. 그만이라고 하셔도 멈춥니다. 사진은 담지도 보내지도 않습니다.",
            "지폐와 색깔 알아보기 — 옷과 물건의 색, 지폐" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 무슨 색이야, 색깔 알려 줘, 지폐 알려 줘, 얼마짜리야라고 하셔도 열립니다. 화면을 여시면 바로 시작합니다. 폰 뒤쪽 카메라를 옷이나 물건에 한 뼘쯤 떨어뜨려 대시면 가운데 색을 진한 남색, 연한 하늘색, 밝은 빨강처럼 늘 쓰는 색 이름으로 알려 드립니다. 무늬가 있으면 흰색 바탕에 검정 무늬처럼 바탕색과 무늬 색을 나누어 알려 드립니다. 색은 바뀔 때만, 3초에 한 번까지 말씀드립니다. 지폐는 숫자가 보이는 쪽을 카메라로 향해 주시면 천 원, 오천 원, 만 원, 오만 원을 확신음 한 번과 함께 알려 드리고, 같은 지폐는 10초 안에 되풀이하지 않습니다. 카드를 대시면 복지카드, 주민등록증, 운전면허증, 여권, 신한 카드, 국민 체크카드처럼 무슨 카드인지만 알려 드립니다. 카드 번호와 날짜는 읽지도 말씀드리지도 않습니다. 앞면 글자가 보이게 대 주십시오. 말로 하기에서 무슨 카드야라고 하셔도 열립니다. 너무 어두우면 조금 더 밝은 곳에서 대 주십시오라고 먼저 알려 드립니다. 색은 불빛에 따라 달라 보여 노란 전등 아래에서는 조금 다르게 들릴 수 있습니다. 옷 맞춰 입기, 양말 짝 맞추기, 과일 익은 정도 보기에 쓰실 수 있습니다. 카메라 눈 말소리를 끄시면 색과 지폐는 말 없이 화면 글자로만 남고(지폐는 확신음이 울립니다), 너무 어둡다는 알림만 말씀드립니다. 방금 것 다시 듣기를 누르시면 마지막으로 알린 것을 다시 들려 드립니다. 5분 동안 새로 알릴 것이 없거나 화면을 떠나시면 카메라를 끕니다. 그만이라고 하셔도 멈춥니다. 폰 안에서만 살피며 사진은 담지도 보내지도 않습니다.",
            "상품 바코드 읽기 — 상품 이름을 읽어 드림" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 바코드 읽어 줘, 이 상품 뭐야라고 하셔도 열립니다. 화면을 여시면 바로 시작합니다. 폰을 한 손에 들고 상품을 폰 뒤쪽 카메라에서 한 뼘쯤 떨어뜨려 천천히 돌려 주십시오. 바코드를 찾으면 확신음이 한 번 울리고 상품 이름을 읽어 드립니다. 이름을 찾지 못하면 우리나라 상품입니다처럼 어느 나라 상품인지와 바코드 번호를 한 자씩 읽어 드립니다. 같은 상품은 10초 안에 되풀이해 읽지 않습니다. 바코드는 보통 뒷면이나 옆면 아래쪽에 있으며, 20초 동안 찾지 못하면 찾는 법을 한 번 알려 드립니다. 방금 상품 다시 듣기를 누르시면 마지막 상품을 다시 들려 드리고, 이번에 읽은 상품 펼치기에서 앞서 읽은 것들을 다섯 개씩 보실 수 있습니다. 카메라 눈 말소리를 끄시면 찾는 법 알림은 하지 않고 상품 이름만 읽어 드립니다. 10분 동안 바코드를 찾지 못하거나 화면을 떠나시면 카메라를 끕니다. 그만이라고 하셔도 멈춥니다. 바코드 알아보기는 폰 안에서 하고 사진은 담지도 보내지도 않습니다. 상품 이름을 찾을 때만 바코드 번호를 무료 공개 상품 자료에 물어봅니다. 공개 자료에 없는 우리나라 상품은 이름이 나오지 않을 수 있습니다.",
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 겉 단추를 실제대로(두 단추만이 아님), 펼치면 수를 한 번 알림
            "가리키고 말하기 — 손가락으로 가리킨 단추 읽기" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 가리키는 거 읽어 줘라고 하셔도 열립니다. 전자레인지, 세탁기, 엘리베이터, 키오스크처럼 단추가 많은 곳에서 쓰십시오. 화면을 여시면 바로 시작합니다. 한 손으로 폰을 단추판 쪽으로 들고, 다른 손 검지로 단추를 가리키시면 손끝이 가리키는 쪽 가장 가까운 낱말을 읽어 드립니다. 손끝을 처음 찾으면 확신음과 함께 손가락이 보입니다라고 알립니다. 손가락을 옮기시면 새 글에 닿을 때마다 읽고, 같은 글에 머무시면 되풀이하지 않습니다. 손가락이 화면 밖으로 나가면 폰을 조금 뒤로 빼시라고 세 번까지 알려 드립니다. 겉에는 멈추기와 이어 읽기, 방금 읽은 것 다시 듣기, 읽은 글 펼치기, 카메라 눈 말소리 켜기와 끄기, 알아 두실 것 펼치기가 차례로 있습니다. 읽은 글은 읽은 글 펼치기에 다섯 개씩 남고, 펼치시면 모두 몇 개인지 한 번 알려 드립니다. 카메라 눈 말소리를 끄시면 화면 글자로만 남습니다. 3분 동안 새로 읽은 글이 없거나 화면을 떠나시면 카메라를 끕니다. 그만이라고 하셔도 멈춥니다. 안드로이드에서는 처음 한 번 손가락 찾기 자료(약 8메가바이트)를 인터넷으로 받아야 합니다. 그 뒤로는 사진과 글을 어디로도 보내지 않고 인터넷 없이 폰 안에서만 읽습니다.",
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 둘러보기 첫 화면 차례
            "둘러보기 첫 화면 차례" to "둘러보기 탭 첫 화면은 아이폰과 안드로이드가 같은 차례입니다. 하나, 둘레 찾기. 둘, 사진 읽어 주기. 셋, 카메라 눈. 넷, 가는 김에 펼치기. 카메라 눈 안의 한 가지만 자세히 보기에는 즉석 글자 읽기, 가리키고 말하기, 사람 감지, 상품 바코드 읽기, 지폐와 색깔 알아보기, 빛 알아보기, 한마디 설명, 안면인식이 차례로 있습니다. 가는 김에 펼치기 안에는 가 볼 곳, 축제, 무장애 여행 정보, 고장 이야기, 어디서 어디로, 마실이 차례로 있습니다. 탭을 고르실 때마다 커서가 첫 줄 둘레 찾기로 갑니다. 찾은 곳 같은 목록은 다섯 개씩 나오고, 다섯 줄 아래의 더 보기로 다음 다섯을, 이전 보기로 앞의 다섯을 봅니다.",
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 대피소 3킬로미터를 적음
            "둘레 찾기 — 식당, 약국, 화장실, 응급실" to "둘러보기 탭 맨 위의 둘레 찾기를 누르십시오. 식당, 카페, 맛집처럼 카카오맵에 있는 곳은 이름에서 위아래로 쓸어(안드로이드는 이름을 길게 누르거나 톡백 동작 메뉴) 메뉴·가격·영업시간 보기를 고르시면 카카오맵의 그 가게 쪽이 길눈 안에서 열려 메뉴와 가격, 영업시간, 후기를 읽으실 수 있고, 카카오톡 주문이 되는 가게는 거기서 주문하실 수 있습니다. 닫으시면 목록으로 돌아오고, 같은 자리의 전화 걸기로 바로 주문 전화를 하실 수 있습니다. 결제는 늘 본인이 하십니다. 식당, 카페, 병원, 약국, 편의점, 화장실, 버스정류장, 응급실, 대피소가 겉에 있고, 은행, 대형마트, 주차장, 주유소, 관광명소, 문화시설, 영화관, 공연장, 공공기관, 숙박은 그 밖에 펼치기 안에 있습니다. 고르시면 1킬로미터 안에서, 대피소는 3킬로미터 안에서 가까운 차례로 다섯 곳씩 나오고, 약국과 병원은 지금 문을 연 곳을 먼저 보여 드리며 몇 시까지 여는지, 닫혔으면 오늘 몇 시부터 몇 시까지인지 함께 말씀드립니다. 화장실은 행정안전부 공중화장실 공공자료로 찾아, 장애인 칸이 남녀 모두 있는지, 한쪽만 있는지, 없는지와 여는 시간, 비상벨이 있는지를 목록 줄에 함께 말씀드립니다. 처음 가신 고장에서는 자리를 찾느라 몇 초 걸릴 수 있습니다. 공공자료에 없는 곳이면 예전처럼 지도에서 찾은 화장실을 보여 드립니다. 목록이 나오면 첫 줄로 초점이 갑니다. 다섯 줄 아래의 더 보기로 다음 다섯을, 이전 보기로 앞의 다섯을 봅니다. 이름을 두드리시면 그곳까지 안내합니다. 3킬로미터 안이면 곧장 걷는 안내를, 멀면 길 찾기 탭에서 어떻게 가실지 고르시는 화면을 엽니다. 전화 걸기와 주소 듣기는 이름을 길게 누르시거나 톡백 동작 메뉴에서 고르십시오. 식당은 밥집 갈래를 먼저 고르시고, 대피소는 지진, 민방위, 무더위, 한파 가운데 고르십시오. 말로 하기에서 근처 약국처럼 말씀하시면 가까운 세 곳을 들려 드리고 둘러보기 탭에 목록을 열어 드립니다.",
            "가는 김에 — 가 볼 곳, 축제, 무장애 여행 정보" to "둘러보기 탭의 가는 김에 펼치기 안에 있습니다. 가 볼 곳, 축제, 무장애 여행 정보를 지금 계신 곳에서 10킬로미터 안으로 가까운 차례로 다섯 곳씩 알려 드립니다. 축제는 여는 날과 닫는 날도 말씀드립니다. 이름을 두드리시면 그곳으로 안내하고, 전화와 주소는 이름을 길게 누르시거나 톡백 동작 메뉴에서 고르십시오. 말로 하기에서 축제 알려 줘라고 하셔도 가까운 세 곳을 말씀드립니다. 부산에 계실 때는 무장애 여행 정보에 부산장애인여가활동지원협회가 조사한 장애인 편의 업소(식당 등 1,160곳)도 가까운 차례로 함께 나옵니다. 줄마다 가까운 지하철 출구에서 몇 미터인지와 입식 테이블, 경사로, 엘리베이터 같은 편의시설을 말씀드리고, 이름을 두드리시면 그곳까지 안내합니다.",
            "고장 이야기 — 지나는 고장의 먹을 곳·볼 곳" to "둘러보기 탭 가는 김에 펼치기의 고장 이야기에서 지금 이 고장 이야기 듣기를 누르시면, 지금 계신 고장의 먹을 곳, 볼 곳, 축제를 짧게 들려 드립니다. 같은 화면의 차 안에서 고장이 바뀌면 들려 주기를 켜 두시면, 차나 버스, 기차로 가시는 동안 고장이 바뀔 때 한 번씩 저절로 들려 드립니다. 지하철 안에서는 들려 드리지 않습니다. 같은 고장은 15분에 한 번만 말씀드립니다. 처음에는 켜져 있습니다. 말로 하기에서 고장 이야기라고 하셔도 됩니다.",
            "사진 읽어 주기" to "둘러보기 탭의 사진 읽어 주기를 여시면 폰 뒤쪽 카메라가 켜집니다. 읽을 것을 비추고 사진 찍어 읽어 주기를 누르시면 그 자리에서 한 장을 찍어 무엇이 보이는지 짧게 읽어 드리고, 글이 화면에 나오며 초점이 그리로 갑니다. 사진기 앱의 셔터 단추를 찾지 않으셔도 됩니다. 더 자세히 읽어 주기를 누르시면 길게 풀어 말씀드립니다. 이 두 가지는 사진을 협회 나스로 보내 읽습니다. 글씨만 읽어 주기는 사진을 어디로도 보내지 않고 폰 안에서 글씨만 읽습니다. 잘 모르겠으면 사람에게 물어보기를 누르시면 보아드림 서비스 화면이 열립니다. 5분 동안 찍지 않거나 화면을 떠나시면 카메라를 끕니다. 말로 하기에서 사진 읽어 줘라고 하셔도 이 화면이 열립니다.",
            "안면인식 — 카메라 앞의 사람" to "둘러보기 탭의 안면인식에서 안면인식 켜기를 누르시고, 폰을 세워 든 채 뒤쪽 카메라를 앞으로 향하십시오. 몇 명이 있는지, 몇 시 방향인지, 대략 몇 미터인지, 이쪽을 보는지를 말씀드립니다. 웃는 듯하면 웃는 듯합니다라고 조심스럽게 짐작해 드립니다. 거리와 웃음은 짐작이니 참고로만 들으십시오. 보이는 것이 바뀔 때만, 3초에 한 번까지 말씀드립니다. 사진은 어디로도 보내지 않고 폰 안에서만 봅니다. 아는 사람 등록 펼치기에서 이름을 적고 그분 얼굴이 카메라에 정면으로 보일 때 지금 앞의 얼굴로 등록을 누르시면, 다음부터 그분인 듯하면 이름을 말씀드립니다. 안드로이드에서는 얼굴 생김새와 얼굴 밝기 무늬로 어림하는 것이라 아이폰보다 훨씬 자주 틀리거나 못 알아봅니다. 등록한 얼굴 값은 폰 안에만 보관하고 폰 백업에도 넣지 않습니다. 지우실 때는 이름을 길게 누르시거나 톡백 동작 메뉴에서 지우기를 고르십시오. 화면을 떠나면 카메라는 저절로 꺼집니다. 말로 하기에서 안면인식이라고 하셔도 켜집니다.",
            "어디서 어디로 — 미리 들어 보기" to "둘러보기 탭 가는 김에 펼치기의 어디서 어디로에서 가실 곳을 적고 엔터를 치신 뒤 고르시면, 지금 자리에서 그곳까지 차로 가면 몇 킬로미터에 몇 분, 지금 떠나면 몇 시쯤 닿는지, 지나는 길 이름과 거치는 자리를 한 덩이로 들려 드립니다. 3킬로미터 안이면 걸어서 몇 분, 몇 걸음쯤인지도 말씀드립니다. 출발지 바꾸기 펼치기에서 출발지를 다른 곳으로 바꾸실 수도 있습니다. 다시 듣기로 한 번 더 들으시고, 이 길로 가기를 누르시면 곧바로 안내가 시작됩니다.",
            "마실 — 앉은자리에서 떠나는 여행" to "둘러보기 탭 가는 김에 펼치기의 마실에서 떠나실 고장을 고르십시오. 가는 길과 그 고장의 것을 한 마디씩 들려 드리고, 다음으로를 누르시면 다음 마디로 넘어갑니다. 가끔 길에서 겪는 일도 만나시고, 여쭈어 보는 마디에서는 답을 고르시면 맞았는지 말씀드립니다. 마지막 마디를 들으시면 다녀왔습니다로 마무리합니다. 같은 곳을 다시 떠나셔도 겪는 일이 달라집니다. 웹 길눈의 마실과 같은 이야기입니다. 말로 하기에서 마실 가자라고 하셔도 이 화면이 열립니다.",
            "길 위의 음악" to "음악·방송 탭의 길 위의 음악을 여십시오. 지나는 고장 노래(저절로 틀기, 차에 타면 저절로, 고장 이름으로 찾기)는 모든 시각장애인에게 드리는 협회의 선물이라 열쇠 없이 누구나 들으십니다. 갈래와 테마 틀기, 가수나 곡 이름으로 찾기 같은 나스 음악 전체는 웹 길눈과 같은 열쇠로 들어가며, 나스 음악 열쇠는 협회에서 받으십시오. 한 번 넣으시면 폰에 담아 두어 다시 묻지 않습니다. 갈래 단추와 테마 단추를 누르면 다섯 개씩 나오는 목록에서 고르시고, 이어서 틀기를 누르시면 이어서 틀어 드립니다. 그 아래 가수나 곡 이름으로 찾기 칸에 이름을 적고 찾기를 누르시면 찾은 곡을 곧바로 틉니다. 지나는 고장 노래 저절로 틀기를 켜시면 1분마다 지나는 고장을 보아, 고장이 바뀌면 그 고장 노래로 갈아 틀어 드립니다. 그 아래 차에 타면 지나는 고장 노래 저절로 틀기를 켜 두시면(처음에는 꺼져 있습니다. 원하시면 켜십시오) 차, 버스, 기차에 타실 때 저절로 켜지고 내리시면 고장 따라 바꾸기만 멈춥니다. 라디오, TV, 기사를 듣고 계실 때는 건드리지 않습니다. 말로 하기에서 고장 노래 틀어 줘, 고장 노래 꺼라고 하셔도 됩니다. 고장 이름으로 찾기도 있습니다. 곡이 나오는 동안에는 화면 맨 위에 지금 곡과 다음 곡, 이전 곡, 멈춤, 그만 듣기가 있습니다. 지금 목록 보기 펼치기에서 곡을 골라 트실 수도 있습니다. 다음 곡은 미리 폰에 받아 두어 굴속에서도 이어지고, 끊기면 멈춘 자리부터 다시 이어 받습니다. 열쇠가 없으셔도 누구나 음악 펼치기에서 잔잔한 음악, 밝은 음악, 모두 섞어 틀기를 쓰실 수 있습니다. 누구나 음악은 한 바퀴 다 들으시면 멈추고 알려 드립니다. 누구나 음악은 공유마당의 자유이용 곡이라 곡마다 저작자 표시가 화면에 나옵니다. 기분과 날씨로 틀기 펼치기에서는 기분이나 지금 날씨에 맞는 곡을 골라 틉니다. 곡이나 방송을 불러오지 못해 여섯 번 잇달아 다시 이어도 안 되면, 헛돌지 않게 멈추고 한 번만 알려 드립니다. 잠시 뒤 다시 틀어 주십시오. 곡을 받지 못하면 곧바로 그만두지 않고 2초 뒤 세 번, 30초 뒤, 그 뒤로 1분 뒤에 다시 이어 봅니다. 그래도 안 되면 멈추고 한 번 알려 드립니다.",
            "기분과 날씨에 맞춰 음악 틀기" to "음악·방송 탭 길 위의 음악의 기분과 날씨로 틀기 펼치기 안에 기분 전환, 흥겹게, 차분하게, 잠들기 전에, 마음을 달래, 분위기 있게, 지금 날씨에 맞게가 있습니다. 누르시면 그 기분에 맞는 곡을 골라 섞어 틉니다. 지금 날씨에 맞게는 비 오는 날, 눈 오는 날, 안개 낀 날, 흐린 날, 맑은 날, 밤 가운데 지금에 맞는 곡을 틉니다. 말로 하기에서 기분이 꿀꿀해, 신나는 노래 틀어 줘, 잔잔한 음악 틀어 줘, 잠이 안 와 음악 틀어 줘, 날씨에 맞게 틀어 줘라고 하셔도 됩니다. 나스 음악 열쇠를 넣지 않으셨으면 누구나 음악의 밝은 곡이나 잔잔한 곡으로 틉니다.",
            "라디오 듣기" to "음악·방송 탭의 라디오 듣기에서 채널 이름을 누르시면 곧바로 나옵니다. 다섯 채널씩 보여 드리고 더 보기로 넘기십니다. 라디오는 스물일곱 채널입니다. KBS 여섯, MBC 둘, SBS 파워FM·러브FM·고릴라디오, EBS FM과 반디, CBS 표준FM·음악FM·조이포유, YTN 라디오, TBS FM과 영어방송, TBN 경인교통방송, 국악방송, 불교방송, 극동방송, 국방FM, OBS 라디오, 경인방송 iFM, 아리랑 라디오가 있습니다. 폰이 방송사의 공식 주소를 직접 받아 틀며, 협회가 중계하지 않습니다. 말로 하기에서 MBC 라디오, KBS 클래식FM, SBS 러브FM, 국악방송, 교통방송처럼 말씀하셔도 됩니다. 채널 목록을 받지 못하면 다시 받기 단추가 나오니 누르십시오. 끊기거나 16초 넘게 소리가 나지 않으면 저절로 새 주소를 받아 다시 연결합니다. 듣는 동안 화면 맨 위에 멈춤과 라디오 그만 듣기가 있습니다.",
            "TV 보기" to "음악·방송 탭의 TV 보기에서 채널을 고르십시오. MBC 듣는방송24는 화면해설이 들어간 채널이며, 지금 나가는 자리부터 틉니다. 영상은 화면에 나오고, 폰을 잠그거나 다른 화면으로 가시면 소리만 이어집니다. TV 화면 바로 아래 전체화면으로 보기를 누르시면 영상이 옆으로 돌아 폰 화면 긴 쪽 가득 크게 나오니 폰을 눕혀서 보십시오. 맨 아래에는 전체화면 닫기 단추 하나만 있습니다. 뒤로 가기를 누르셔도 닫힙니다. 전체화면을 열고 닫아도 소리와 방송은 끊기지 않습니다. 영상 끄기를 켜시면 영상을 화면에서 빼고 가장 낮은 화질로 받아 데이터를 아낍니다. 끄시면 영상이 다시 나옵니다. 소리와 영상이 한 줄기인 채널은 그렇다고 알려 드립니다. 끊기면 저절로 다시 연결합니다. 채널 목록을 받지 못하면 다시 받기 단추가 나오니 누르십시오.",
            "라디오와 TV를 말로 틀기" to "말로 하기 단추를 누르신 뒤 MBC 라디오, 엠비씨 표준FM, KBS 클래식FM, 라디오 MBC처럼 말씀하십시오. 방송사 이름은 영문으로 들어오든 한글로 들어오든, 말 순서가 바뀌어도 알아듣습니다. 방송사만 말씀하시면 그 방송사의 으뜸 채널을 틉니다. MBC는 표준FM, KBS는 1라디오, EBS는 EBS FM입니다. 라디오 틀어 줘처럼 이름 없이 말씀하시면 지난번에 들으신 방송을 틉니다. 알아듣지 못한 이름이면 아무것도 틀지 않고 어느 방송을 들으실지 여쭙니다. TV는 KBS1 TV, MBC 듣는방송처럼 말씀하십시오.",   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 제목 부르기 → 틀기
            "지금 세상 이야기" to "음악·방송 탭의 지금 세상 이야기에서 갈래를 고르시면 최신 순으로 다섯 건씩 나옵니다. 갈래는 속보·특보, 두루 소식, 장애·복지, 정치, 경제, 국제, 사회, 스포츠·연예입니다. 기사를 고르시면 원문 전체를 읽어 드립니다. 읽는 동안 읽기 멈춤, 다음 기사, 처음부터 다시 읽기, 기사 목록으로가 제목 바로 아래에 있고, 본문은 그 아래에 글로도 나옵니다. 읽기를 멈췄다 이어 읽으시면 읽던 문단의 처음부터 이어 읽습니다. 기사 찾기에 낱말을 넣으시면 모든 갈래에서 찾습니다. 갈래 아래의 소식 새로 받아 오기를 누르시면 두루 소식을 새로 받아 옵니다. 기사를 읽는 동안에는 이 화면 맨 위에 읽고 있는 기사로가 나와, 누르시면 읽던 기사 화면으로 돌아갑니다. 목소리 고르기 펼치기에서 기사를 읽어 줄 목소리와 빠르기를 길 안내 목소리와 따로 정하실 수 있습니다. 길눈 말소리를 꺼 두셨으면 읽어 드리지 않고 글로만 띄워 톡백으로 들으시게 합니다. 말로 하기에서 뉴스 들려줘, 장애 소식, 속보라고 하셔도 됩니다.",
            "아침 기록 — 관리자" to "설정 탭 맨 아래 더 보기를 펼치시면 아침 기록 단추가 있습니다. 누르시면 지난 24시간 동안 길눈과 자봉 앱이 어떻게 쓰였는지를 한 줄씩 들려 드립니다. 맨 첫 줄은 요약으로, 아무 일 없었으면 밤새 별일 없었습니다, 살펴볼 일이 있으면 몇 가지인지 말씀드리고 그 아래에 먼저 적습니다. 살펴볼 일에는 옛 판을 쓰는 기기, 한 기기에서 같은 일이 백 번 넘게 되풀이된 것, 다섯 번 넘게 난 오류가 들어갑니다. 그 아래로 쓴 기기 수, 많이 쓴 기능, 길눈에 실린 점지도와 보완을 기다리는 길, 오류가 이어집니다. 자리나 말씀하신 내용처럼 사람을 알아볼 수 있는 것은 넣지 않고, 기기는 번호 앞 네 글자로만 적습니다. 같은 글이 매일 아침 이사장님 메일로도 갑니다.",
            // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 콜 부르기 → 콜 요청
            "말로 목적지 바꾸기와 콜 요청 — 바꾸기 전에 꼭 여쭘" to "목적지를 정해 가시는 중에는 어떤 곳 이름이 들려도 곧바로 바꾸지 않고, 지금은 어디로 가시는 중인데 목적지를 새 곳으로 변경하실 건가요라고 먼저 여쭙니다. 네라고 하셔야 바뀝니다. 목적지를 바꾸시려면 목적지 바꿔, 또는 변경이라고 하시면 어디로 바꿀지 여쭙니다. 가자라는 말 없이 곳 이름만 말씀하시면 찾은 곳의 방향과 거리를 알려 드리고 여기로 안내할까요라고 한 번 여쭙니다. 이때 걸어서, 지하철로, 택시로, 다른 길 알려 줘라고만 하셔도 방금 찾은 그곳으로 알아듣습니다. 찾은 곳은 3분 동안 기억합니다. 같은 이름이 여럿이면 가장 가까운 곳부터 말씀드리고, 다음 또는 다른 곳이라고 하시면 그다음으로 찾은 곳을 알려 드립니다. 가까이에서 찾지 못하면 그렇게 말씀드린 뒤 비슷한 곳을 여쭙니다. 그럼, 그래, 응 같은 한 마디는 곳 이름으로 찾지 않습니다. 복지콜 같은 교통편은 복지콜에 전화해 줘처럼 부르는 말이 있을 때만, 복지콜에 전화할까요라고 여쭌 뒤 네라고 하시면 겁니다. 복지콜 기다리는 중처럼 말씀하시면 다시 걸지 않고, 언제 전화하셨고 배차되었는지만 알려 드립니다. 차 불렀어, 차 기다리는 중, 차 타면 알려 줄게처럼 말씀하시면 차를 기다리시는 것으로 알고, 타시면 저절로 알아채 차 안 안내를 시작합니다. 앱으로 부른 콜이 배차되면, 차에 타셨다가 걸어서 내리실 때까지 지하철로 잘못 알아채지 않습니다. 새 목적지를 정하실 때는 앞서 알아챈 탈것을 지우고 지금 상태로 새로 봅니다. 남산 산책로 A코스(국립극장 쪽 세거리, 화장실 앞)와 B코스(남산케이블카 쪽 소파로 횡단보도 입구)는 이름으로 찾으실 수 있습니다. 곳 이름 같은 말을 찾지 못하면 앞 낱말로 다시 찾아 비슷한 곳을 여쭙니다. 말씀을 마치신 뒤 3초가 지나도 대답이 없으면 알아보는 중입니다라고 한 번 알려 드리고, 말벗에게 물은 대답이 10초가 넘으면 그만두고 다시 말씀해 주십사 여쭙니다. 길 찾기 첫 화면의 목적지 적는 칸에 글자를 넣으시는 동안에는 하이 길눈과 말로 하기 듣기를 쉬고, 화면의 줄이 생기거나 사라지지 않게 굳혀 둡니다. 5분이 지나면 저절로 다시 듣습니다. 긴 이름은 옆으로 밀리지 않고 아래로 줄을 바꾸며, 엔터를 누르시면 찾습니다. 차를 타고 가실 때 지하철이나 버스로 잘못 알아챘으면 택시야라고 말씀해 주십시오. 곧바로 차 안 안내로 바꿉니다. 짐작으로 시작한 지하철 안내 중에 땅 위를 차 빠르기로 30초 넘게 달리면 저절로 차 안 안내로 바꿉니다. 차 안의 남은 거리와 곧 부근입니다는 실제 갈 길의 거리로 셈합니다. 네와 아니오는 말 전체가 대답일 때만 받습니다. 네, 예, 응, 그래, 좋아요, 맞아요, 그렇게 해 줘, 가자, 안내해 줘, 걸어 줘, 전화해 줘, 부탁해, 오케이가 네이고, 아니, 아니요, 아뇨, 됐어, 안 해, 싫어, 그만, 하지 마가 아니오입니다. 응급실, 예술의전당, 길 안내해 줘처럼 앞 글자만 같은 말은 네로 듣지 않습니다. 여쭌 물음이 여럿이면 마지막에 여쭌 물음에만 대답으로 씁니다. 여쭌 지 2분이 지나면 잊습니다. 점지도로 안내합니다라고 알려 드린 뒤의 아니요는 걷기를 시작하기 전까지만 받습니다. 됐어, 그만이라고 하시면 여쭈던 목적지 바꾸기와 콜 걸기도 거둡니다. 가시는 중에 목적지를 바꾸실 건가요에 아니라고 하시면 지금 목적지로 계속 안내하고, 다른 곳이라고 하시면 다음 후보를 말씀드립니다. 그럼 가자, 어 가자처럼 가자 앞에 곳 이름이 없으면 찾지 않고 가실 곳의 이름을 여쭙니다. 그럼, 응 같은 한 마디에는 한 번만 대답하고, 20초 안에 또 들리면 조용히 듣기를 그칩니다. 차에 탔어, 택시 탔어는 지하철 길이 있어도 늘 차 안 안내로 받고, 지하철 역 알림은 지하철 탔어, 열차 탔어, 전철 탔어라고 하실 때만 시작합니다. 땅속 승강장에 서서 지하철로 가자고 하시면 곧장 역 알림을 시작하지 않고, 열차가 움직이면 저절로 시작합니다. 여정이 끝난 뒤에 택시 탔어, 걸어가자라고 하시면 옛 목적지로 가지 않고 어디로 가실지 여쭙니다. 콜 취소, 콜 취소했어, 택시 취소라고 하시면 콜을 취소하신 것으로 남깁니다. 전화가 오거나 통화하시는 동안에는 말로 하기 단추를 누르셔도, 하이 길눈이라고 부르셔도 마이크를 열지 않고, 묻던 말과 알아보던 명령도 거둡니다. 타고 가는 중이나 지하철 안내 중에는 여정 다른 할 일을 펼치면 택시·차입니다, 버스입니다, 지하철입니다, 기차입니다 단추로 탈것을 바로잡을 수 있습니다. 지하철 안내 중이면 밖으로 나왔습니다 단추도 있습니다. 지하철로 바로잡으시면 지하철 길을 찾아 지나는 역을 알려 드리고, 버스로 바로잡으시면 버스 안 안내로 바뀝니다. 승강기로 빠르게 내려간 것은 땅속으로 보지 않고, 계단이나 에스컬레이터로 내려가실 때 땅속으로 봅니다. 콜 차로 알고 있던 것은 땅속에서 열차가 실제로 움직이거나, 지하철·버스·기차로 바로잡으시거나, 내렸습니다·여정 끝내기·하던 일 멈추기·콜 취소를 하실 때 풉니다. 지하철로 바로잡으신 안내는 땅 위 다리 구간에서도 차로 바뀌지 않습니다. 밖으로 나왔어, 나왔어처럼 말 전체로 하시면 내리신 것으로 받고(소리가 안 나왔어처럼 안이나 못이 붙으면 받지 않음), 됐어는 아니오로 받으며, 차 부르기의 묵은 물음은 마지막에 여쭌 물음이 아니면 대답으로 쓰지 않습니다. 점지도의 탈것 구간을 지나는 중에는 점지도 안내를 끊지 않고, 점지도를 걷다 차를 타시면 확실할 때 차 안 안내로 바꾸고 아니면 택시야라고 말씀해 주십사 한 번 여쭙니다. 배차됐어는 대화 끝이 아니라 배차 대답으로 받습니다. 기차나 고속버스에서는 길에서 벗어났다는 말과 세워 달라는 말을 하지 않습니다. 기차로 빠르게 달린 뒤 10분 동안은 터널에서도 지하철로 잘못 알지 않습니다. 시속 120킬로미터가 넘거나 기차·고속버스로 알고 있을 때는 길에서 벗어났다는 말을 하지 않습니다.",   // 2.31.0 (261009-A19, 이사장님 승인), 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 엄격한 네·아니오, 그럼 가자, 차에 탔어·지하철 탔어, 콜 취소, 전화 중 마이크, 탈것 바로잡기 단추를 더함
            "전화가 오거나 걸 때 — 모든 소리 멈춤, 방송 이어 듣기" to "전화 벨이 울리거나, 전화를 거시거나, 통화하시는 동안, 그리고 카카오톡 보이스톡 같은 다른 앱의 인터넷 통화 동안에는 길눈이 내는 모든 소리를 멈춥니다. 음악, 라디오, TV, 기사 읽기, 동영상, 길눈 안내 말, 알림 소리, 자원봉사자 목소리 토막이 모두 멈추고, 하이 길눈도 듣지 않습니다. 길 안내는 멈추지 않고 조용히 이어지며, 걷는 중 위험 경고만은 말 대신 길게 진동으로 알려 드립니다. 통화가 끝나면 방송은 저절로 다시 틀지 않습니다. 길 찾기 첫 화면과 음악·방송 첫 화면 맨 위에 방송 이어 듣기 단추가 나오니 한 번 누르시면 통화 전에 듣던 것이 이어집니다. 통화가 끝나면 저절로 이어 듣고 싶으시면 음악·방송 첫 화면 맨 아래의 통화 뒤 방송 저절로 이어 듣기를 켜 주십시오. 처음에는 꺼져 있습니다.",
            "방송 들으며 길눈 쓰기" to "길눈에서 튼 음악, 라디오, TV는 화면을 옮겨도, 폰을 잠가도, 길 찾기 탭에서 안내를 받으셔도 끊기지 않습니다. 틀고 있는 동안 알림 칸에 길눈 방송이 떠 있고, 거기서도 멈춤과 다음, 이전을 쓰실 수 있습니다. 기사 읽기는 기사 화면을 떠나시면 멈춥니다. 기사 목록으로, 뒤로, 다른 탭으로 가시면 떠나시는 것이고, 폰을 잠그시는 것은 떠나시는 것이 아니어서 계속 읽습니다. 길눈 안내 말이 나올 때는 방송 소리를 작게 줄였다가 말이 끝나면 되돌립니다. 경고만은 방송을 멈추고 바로 말한 뒤 다시 틉니다. 기사 읽기는 안내 말 동안 쉬었다가 이어 읽습니다. 말로 하기가 명령을 듣는 동안과 보아드림 서비스 동안에는 방송을 잠시 멈춥니다. 이어폰 단추는 길눈 방송이 나오는 동안 방송을 다룹니다. 재생 단추를 짧게 누르시면 멈춤과 다시 틀기, 다음 단추는 다음 곡이나 다음 채널, 이전 단추는 이전 곡이나 앞 채널입니다. 기사 읽기는 알림 칸과 이어폰 단추로 다루지 않고 기사 화면의 읽기 멈춤, 다음 기사, 처음부터 다시 읽기로 다룹니다. 재생 단추를 길게 누르시면 지금처럼 말로 하기가 열립니다. 이어폰을 빼시면 소리가 새지 않게 멈추고, 다른 앱이 소리를 가져가도 멈춥니다. 다시 틀기를 누르시면 이어집니다. 어느 탭에서나 음악·방송 탭 첫 화면 맨 위의 그만 듣기로 끄실 수 있습니다.",
            "동영상 틀기 — 카톡이나 문자로 받은 동영상을 폰에서" to "카톡, 문자, 갤러리에서 동영상을 열고 공유 단추를 누른 뒤 앱 목록에서 길눈을 고르십시오. 목록에 길눈이 없으면 목록 끝의 더 보기에서 찾으실 수 있습니다. 길눈이 꺼져 있어도 저절로 켜져 받습니다. 받은 동영상은 온 화면으로 틉니다. 맨 위에 뒤로 — 동영상 닫기, 아래에 재생과 멈춤, 10초 뒤로, 10초 앞으로가 있습니다. 폰을 잠그시면 소리는 이어지고, 홈이나 다른 앱으로 가시면 멈춥니다. 동영상 주소가 왔을 때는 주소를 길게 눌러 복사한 뒤 음악·방송 탭의 동영상 틀기에서 복사한 동영상 주소 틀기를 누르십시오. 마지막으로 받은 동영상은 같은 화면의 받은 동영상 다시 틀기로 다시 트실 수 있습니다. 유튜브 주소는 유튜브 약관에 따라 유튜브 앱으로 열어 드립니다. 갤럭시 워치가 연결되어 있으면 동영상 틀기 화면의 갤럭시 워치가 있으면 워치에서 틀기를 켜 두셨을 때(처음부터 켜짐) 워치로 보내 워치에서 틉니다. 워치 길눈 2.7.0판 이상이 있어야 하고, 폰 길눈을 켠 뒤 워치 길눈을 한 번 여셔야 워치를 알아봅니다. 큰 동영상은 몇십 초 걸립니다. 워치로 보내지 못하면 폰에서 틉니다. 폰에서 트시려면 그 단추를 끄십시오. 길눈을 고르지 않으시면 폰이 원래대로 처리합니다.",
            "나눔 마당 — 쓰지 않는 물건 주고받기" to "나눔 탭의 나눔 마당에서 드립니다와 찾습니다를 다섯 건씩 보실 수 있습니다. 이름을 두드리시면 자세히 읽어 드리고, 전화 걸기, 다 나눴습니다 — 이 글 내리기, 불쾌한 글 신고하기 — 바로 내림은 이름을 길게 누르시거나 톡백 동작 메뉴에서 고르십니다. 글 올리기에서 드립니다나 찾습니다를 고르고 무엇인지, 한마디, 어느 지역, 이름 또는 별명, 연락 받으실 방법을 적어 올리십시오. 연락 방법은 마당에 그대로 드러나니 남에게 알려도 괜찮은 번호만 적으십시오. 글은 여든 날이 지나면 저절로 내려가고, 물건값을 주고받는 곳이 아닙니다.",
            "걸음 나눔과 게시판, 함께하기" to "나눔 탭의 걸음 나눔과 게시판에서 걸음 나눔을 여시면 적힌 글이 다섯 개씩 나옵니다. 더 보기와 이전 보기로 넘기십니다. 글을 두드리시면 글과 댓글을 읽고, 댓글을 달거나 네 자리 숫자로 그 글을 가리실 수 있습니다. 불쾌한 글은 신고하기·보지 않기 펼치기에서 이 글 신고하기를 누르시면 바로 가려지고 협회가 살펴봅니다. 그 분 글 보지 않기를 누르시면 이 폰에서는 그 별명의 글과 댓글을 더 보여 드리지 않습니다. 욕설, 비방, 불쾌한 글은 올릴 수 없습니다. 한마디 적기 펼치기에서 별명, 하실 말씀, 지울 때 쓸 네 자리 숫자를 적어 올리십시오. 별명은 폰이 기억해 다음에 다시 적지 않으셔도 됩니다. 함께하기에는 자원봉사 요령, 시각장애인에게 말하는 법, 봉사시간, 관련 제도와 법, 후원과 광고 원칙이 마당별로 담겨 있습니다. 마당 제목을 두드리시면 펼쳐집니다.",
            "길 부탁하기" to "나눔 탭의 길 부탁하기에서 새로 부탁하기를 누르십시오. 어디서에 이름을 적고 엔터를 치시면 비슷한 곳이 다섯 곳씩 나오고, 고르시면 출발지가 됩니다. 내 곁 건물·가게 이름 찾기를 누르시면 지금 자리 곁의 이름 있는 곳이 나오니 골라 출발지로 삼으셔도 됩니다. 출발지와 도착지는 찾아서 고른 건물이나 가게라야 올라갑니다. 자봉이 정확히 어디서 어디까지 걸을지 알아야 하기 때문입니다. 어디까지도 같은 방법으로 고르시고, 언제쯤, 한마디, 별명을 적어 부탁 올리기를 누르십시오. 부탁하신 길은 자원봉사자의 오늘 걸을 길 맨 앞에 놓입니다. 부탁해 둔 길 보기에서 길을 두드리시면 자세히 듣고, 댓글을 달거나, 다 그렸습니다 표시를 하거나, 부탁을 내리실 수 있습니다. 댓글을 지우실 때는 댓글을 길게 누르십시오. 다 그려진 길은 그려졌습니다 — 이 길로 걷기를 누르시면 점지도 따라 걷기가 시작됩니다.",
            "알림 — 길눈을 만드는 곳에서 드리는 공지" to "설정 탭 맨 위의 알림에서 공지 목록을 다섯 건씩 보실 수 있습니다. 새 알림에는 새 알림이라고 붙습니다. 긴급 공지가 오면 길 찾기 첫 화면 맨 위에 긴급 공지 한 줄이 뜨고 읽어 드리며, 두드리시면 전문을 읽어 드리고 내립니다. 길눈은 켜져 있는 동안 15분마다, 그리고 길눈으로 돌아오실 때마다 새 공지를 살핍니다. 알림 화면의 긴급 공지를 폰 알림으로 받기를 누르고 허락하시면 폰 알림으로도 알려 드립니다.",
            "말소리를 꺼 두었을 때 긴급 공지" to "길눈 말소리를 꺼 두셨어도 긴급 공지는 톡백으로 읽어 드립니다. 읽은 공지는 다시 뜨지 않습니다.",
            "앱을 닫아 두어도 긴급 공지 받기" to "길눈이 켜져 있지 않을 때도 안드로이드가 틈틈이 길눈을 깨워 새 긴급 공지가 있는지 살피고, 있으면 폰 알림으로 알려 드립니다. 언제 깨울지는 안드로이드가 정하므로 15분에서 몇 시간 늦을 수 있습니다. 설정 탭의 알림 화면에서 폰 알림을 허락해 두셔야 하며, 폰 설정에서 길눈을 강제 중지하시거나 배터리 절약으로 막아 두시면 깨우지 못합니다.",
            "현 위치정보 말할 내용" to "설정 탭의 폰 펼치기 안에 있습니다. 지금 내 자리 듣기에서 도로명주소, 가까운 곳 이름, 지번주소, 국가지점번호, 위성 오차 가운데 무엇을 말할지 켜고 끄십니다. 처음에는 지번주소만 꺼져 있습니다. 지금 설정으로 내 자리 듣기로 곧바로 들어 보실 수 있습니다.",
            "여기서 점검" to "설정 탭의 여기서 점검에서 점검 시작을 누르시면 지금 이 자리에서 인터넷, 위치, 지금 자리 이름, 목적지 찾기, 가까운 점지도, 지하철 역 찾기, 둘레 찾기, 가 볼 곳, 말로 하기 허락, 말소리, 폰 알림을 하나씩 살펴 읽어 드립니다. 끝나면 걸린 곳만 모아 말씀드립니다. 점검 결과 클에게 보내기를 누르시면 결과가 나스에 남아 클이 그대로 읽습니다.",
            "탈것 저절로 알아채기와 지하철 역 알림" to "길눈은 폰의 걸음 센서와 흔들림, 기압계로 걷는지, 차를 탔는지, 버스인지, 지하철인지를 저절로 알아챕니다. 땅속에서도 됩니다. 걸음이 15초 이어지면 걷는 것으로, 걸음 없이 20초 넘게 움직이면 탈것으로 봅니다. 탈것이 땅속이거나 역 근처에서 탔으면 지하철, 정류장마다 서면 버스, 아니면 차입니다. 지하철로 가실 때는 먼저 가까운 역 출구까지 걷는 안내를 하고, 계단이나 에스컬레이터로 내려가시면 역에 들어오신 것을 알아채 타실 열차를 알려 드립니다. 열차가 움직이면 손대지 않으셔도 역 알림이 시작되고, 지나는 역마다 이름과 남은 정거장을 알려 드립니다. 이미 열차를 타고 계실 때는 지하철로 가자, 또는 전철로 가고 있어라고 말씀하시면 땅속으로 내려가시기 전 자리에서 가까운 역을 타신 역으로 잡아 곧장 역 알림을 시작합니다. 내리신 뒤 땅 위로 나와 걸으시면 지하철 안내를 마치고 남은 길을 걸어서 안내합니다. 몇 정거장 남았어라고 물으시면 지금 자리를 알려 드립니다.",
            "지하철 안에서 목적지 바꾸기와 실시간 형편 묻기" to "지하철을 타고 가시다가 목적지를 바꾸시면, 예를 들어 열차 안에서 「약수역까지 가자」 또는 「국립외교원으로 가자」라고 말씀하시면, 지금 타신 열차와 지금까지 센 역은 그대로 두고 지금 역에서 새 목적지까지 길을 다시 짭니다. 같은 노선이면 「지금 타신 열차 그대로 가시면 됩니다」라고, 갈아타야 하면 어느 역에서 몇 호선으로 갈아타는지, 반대쪽으로 가야 하면 다음 역에서 내려 건너편 열차를 타시라고 알려 드립니다. 그 뒤 「몇 정거장 남았어」는 새 목적지로 답합니다. 지금 역을 바로잡으시면서 가실 곳도 함께 말씀하셔도 됩니다. 예를 들어 「여기는 고속버스 터미널 역이야, 약수역까지 가자」라고 하시면 지금 역을 고속터미널역으로 바로잡고 약수역까지 길을 짭니다. 고속버스터미널, 동서울터미널처럼 흔히 부르는 이름도 알아듣습니다. 열차 안에서 「실시간」, 「왜 안내 안 해」, 「어디쯤이야」, 「언제 내려」라고 하시면 지금 어느 역을 지났고 몇 정거장 남았는지 바로 말씀드립니다. 한강 다리처럼 역 사이가 먼 구간에서는 첫 역을 서둘러 짐작하지 않도록 고쳤습니다.",   // 2.516.9 (할일장 대클 7번)
            "지역에 맞는 복지콜·교통약자 콜 요청" to "길눈은 지금 계신 곳의 시·도와 시·군을 알아내 그 지역 교통약자 이동지원센터 번호를 먼저 알려 드립니다. 시·군 센터가 따로 없으면 도 광역센터 번호가 나옵니다. 말로 하실 때는 복지콜에 전화해 줘, 또는 장애인콜택시 불러 줘라고 하시면 어느 지역에서든 그 지역 센터로 전화 화면을 엽니다. 두리발, 나드리콜, 새빛콜, 반디콜처럼 그 지역 콜 이름에 콜이나 전화를 붙여 말씀하셔도 됩니다. 콜 번호 알려 줘라고 하시면 지금 계신 지역 이름과 번호를 읽어 드립니다. 화면에서는 설정의 내 서류 보관함, 복지콜·교통약자 콜 번호 펼치기에서 맨 위에 지금 계신 지역이 나오고 그 아래 번호마다 전화 걸기 단추가 있습니다. 처음 쓰시는 지역이면 이용 등록을 먼저 하라고 할 수 있으니, 그때는 같은 화면에 담아 둔 서류를 보내십시오. 위치를 아직 잡지 못했으면 그렇다고 알려 드리니 잠시 뒤 다시 해 주십시오.",   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 제목 부르기 → 요청
            "이용자 등록과 우수 이용자" to "협회가 이 기능을 여는 날부터 설정 탭에 이용자 등록이 보입니다. 이름과 휴대전화 번호를 적고 동의를 켜신 뒤 등록하기를 누르시면 확인 번호 네 자리를 알려 드립니다. 협회에서 전화로 본인을 확인할 때 그 번호를 말씀해 주십시오. 협회가 우수 이용자로 뽑아 드리면 다음에 길눈을 여실 때 축하 말씀이 나오고, 음악·방송 탭의 길 위의 음악에서 음악을 모두 들으실 수 있습니다. 열쇠를 따로 넣지 않으십니다. 허락은 이 폰에서만 쓰이며, 기간이 정해졌으면 그날까지입니다. 이름이나 번호를 고치시면 협회가 다시 확인할 때까지 허락이 멈춥니다. 협회가 받는 것은 이름, 휴대전화 번호, 폰 종류, 길눈 판 번호, 길눈을 쓰신 날 수이고, 내 등록 지우기를 누르시면 모두 지워집니다. 등록하지 않으셔도 길눈의 다른 기능은 그대로 쓰십니다.",
            "내 서류 보관함과 복지콜 등록" to "설정 탭의 내 서류 보관함에서 복지카드 앞면과 뒷면, 신분증, 장애정도 결정 통지서, 그 밖의 서류를 사진으로 담아 두십니다. 서류 담기 펼치기에는 복지카드 앞면 찍기, 복지카드 뒷면 찍기, 주민등록증 앞면 찍기처럼 서류마다 찍기 단추가 있고, 단추마다 담김인지 아직 없음인지 함께 읽어 드립니다(2.516.14). 누르시면 길눈이 서류가 화면에 맞는지 소리로 이끕니다. 서류가 잡히지 않는다, 3시 쪽으로 치우쳤다, 너무 가깝다, 조금 더 가까이, 비스듬히 돌아가 있다고 알려 드리고, 맞아 갈수록 띵 소리가 빨라집니다. 다 맞으면 맞았습니다, 그대로 계십시오 하고 저절로 찍은 뒤 글자를 읽어 복지카드로 보입니다처럼 확인해 드립니다. 글자가 흐리면 조금 더 기다렸다 다시 찍습니다. 맞추지 않고 바로 찍으시려면 맞추지 않고 그냥 찍기를 누르십시오. 앞면을 담으시면 이제 뒷면을 찍으시겠습니까라고 여쭙고 바로 뒷면 찍기로 이어 갑니다. 이미 담긴 서류를 다시 누르시면 새로 찍어 바꿀지 먼저 여쭙니다. 이미 찍어 둔 사진에서 고르시려면 서류 이름을 길게 누르시거나 톡백 동작 메뉴에서 사진에서 고르기를 고르십시오. 그 밖의 서류 1~3의 이름은 그 밖의 서류 이름 붙이기 펼치기에서 붙이십시오. 안드로이드는 서류의 글자 자리로 맞추므로, 글자가 거의 없는 면은 그냥 찍기를 써 주십시오. 적어 두기 펼치기에는 이름, 생년월일, 연락처, 주소를 적어 둡니다. 모두 이 폰 안에만 있고 서버로 가지 않으며 폰 백업에도 넣지 않습니다. 콜에 가입할 때 담아 둔 서류의 보내기를 누르시면 문자나 메일로 보내는 창이 열리고, 받는 곳은 직접 고르십니다. 서류를 빼실 때는 서류 이름을 길게 누르시거나 톡백 동작 메뉴에서 이 서류 빼기를 고르십시오. 지금 계신 지역의 복지콜과 교통약자 콜 번호도 이 화면의 펼치기 안에서 바로 거실 수 있습니다. 적어 두기에는 성별, 이메일, 장애 정도도 적어 두실 수 있습니다. 비행기나 배를 예매하실 때 탑승객 정보 화면이 나오면 길눈이 적어 두신 정보로 채울지 여쭙고, 내 정보로 채우기를 누르셔야만 채웁니다. 결제는 카카오페이, 네이버페이, 토스페이, 삼성페이 같은 간편결제를 고르시면 그 앱에서 지문이나 얼굴로 본인 승인만 하시면 되어 카드 번호를 외우실 필요가 없습니다. 길눈은 예매 화면의 카드 칸을 채우지 않고, 결제 단추도 누르지 않습니다. 카드 번호를 적어 두시려면 같은 화면의 중요 번호 적어 두기를 쓰십시오. 확인을 거친 뒤 말로 읽어 드립니다. 비행기와 배를 일정에 넣으시면 알림 제목에 신분증·복지카드 챙기기가 붙습니다.",
            // 2.515.0 (261223-A142, 이사장님 12-22 「메타보다 더 빠르게 0.1초로」·12-23 「그래. 애써보자」, 아이폰과 같음) 부름말 녹음·길눈 전용 부름말 감지기
            // 2.515.0 (261223-A143, 이사장님 12-23 승인, 아이폰과 같음)
            "점지도 시작점이 멀거나 돌아가는 길일 때 — 목적지로 바로 안내합니다" to "점지도가 목적지 바로 옆이 아니라 떨어진 곳에서 시작할 때가 있습니다. 시작점이 가는 길에 있으면 그곳까지 위성으로, 그곳부터 점지도로 안내합니다. 시작점이 1킬로미터 넘게 멀거나, 가시는 곳이 더 가깝거나, 많이 돌아가야 하면 시작점으로 보내지 않고 가시는 곳으로 바로 안내하며, 그 까닭을 한 번 말씀드립니다. 차나 버스를 타시거나 내리셔도 가시는 곳은 바뀌지 않고, 내리신 자리에서 어느 쪽이 나은지 다시 살핍니다.",
            "차에서 내려 걸으실 때, 엘리베이터 탔어라고 하실 때" to "차나 버스에서 내려 걸으시면 길눈이 스스로 알아차려 걷는 안내로 바꿉니다. 가시는 곳에서 3킬로미터 안이고, 1분쯤 50걸음 넘게 걸으시며, 자리가 실제로 옮겨 가야 바꾸므로 막힌 차 안에서 폰이 흔들린 것으로는 바꾸지 않습니다. 바로 바꾸고 싶으시면 내렸어라고 말씀하십시오. 엘리베이터 탔어, 엘베 탔어, 승강기 탔어, 에스컬레이터 탔어는 차에 타신 것으로 보지 않고 하던 걷는 안내를 그대로 계속합니다. 차 안 안내 중에 그렇게 말씀하시면 이미 내리신 것으로 알고 걷는 안내로 바꿉니다.",
            "앞 거리 재기 — 앞에 얼마나 남았어, 몇 걸음" to "둘러보기 탭의 카메라 눈 안, 한 가지만 자세히 보기에 있습니다. 말로 하기에서 앞에 얼마나 남았어, 앞 거리 재 줘라고 하셔도 열립니다. 폰이 향한 정면 가운데에서 가장 가까운 것까지의 거리를 잽니다. 아이폰은 사람의 두 눈처럼 뒤쪽 렌즈 두 개로 재고, 안드로이드는 구글 AR 깊이로 잽니다. 구글 AR 깊이 재기를 지원하는 폰에서 되며, 구글 플레이 AR 서비스가 없으면 설치 화면을 엽니다. 폰을 가슴 앞에 세워 들고 가실 쪽을 향하시면 거리를 설정의 보폭으로 바꿔 앞 세 걸음처럼 말씀드립니다. 3미터 안에 들어오면 확신음이 울리고 가까울수록 빨라지며, 1미터 안이면 경고로 말씀드립니다. 걸음 수가 바뀔 때만 말씀드리고, 4미터 밖은 막힌 것이 없다고만 말씀드립니다. 너무 어둡거나 무늬 없는 벽처럼 맞추기 어려운 곳에서는 짐작하지 않고 지금은 거리를 잴 수 없습니다라고 말씀드립니다. 처음 몇 초는 폰이 조금 움직여야 자리를 잡습니다. 사람인지 알려 드리기는 아직 아이폰에만 있습니다. 흰지팡이를 대신하지 않고 거드는 기능입니다. 20분이 지나거나 화면을 떠나시면 끕니다. 폰 안에서만 재며, 정확도를 확인하려고 잰 거리 숫자만 기록에 남깁니다.",
            "협회가 정하는 기능 — 잠시 쉬는 기능, 협회 소식과 새로 연 것" to "협회는 길눈 관리 화면에서 길눈의 기능을 잠시 쉬게 하거나 다시 열 수 있습니다. 쉬게 한 기능을 부르시면 길눈이 그 기능은 지금 협회에서 잠시 쉬게 해 두었다고 알려 드립니다. 다시 열리면 앱을 새로 받지 않아도 바로 쓰실 수 있습니다. 협회가 정할 수 있는 기능은 드라이빙 모드, 역무원 불러 줘, 차 부르기, 교통 예매 도우미, 날씨, 카메라 눈, 음향신호기 찾기, 간판 알림, 라디오와 TV, 길 위의 음악, 보아드림 서비스, 건의 올리기, 말벗, 점지도 따라 걷기, 앞 거리 재기입니다. 길 찾기와 걷는 길 안내, 발 앞 계단과 턱 알림처럼 안전에 꼭 필요한 기능은 협회도 끄지 못하게 해 두었습니다. 협회가 새로 연 것은 나눔 탭 맨 위의 협회 소식과 새로 연 것에 보입니다. 누르시면 소식을 읽어 드리거나, 웹 페이지를 열거나, 전화 거는 화면을 엽니다. 길눈은 길눈 화면을 여실 때와 30분마다 협회의 설정을 받아 오고, 통신이 안 될 때는 마지막에 받은 설정대로 움직입니다.",
            "부름말 녹음 — 하이 길눈을 더 빨리 알아듣게" to "길눈은 하이 길눈과 길눈아를 지금보다 훨씬 빨리 알아듣는 길눈 전용 감지기를 만들고 있습니다. 감지기는 실제 목소리로 길러야 하므로 목소리를 담아 주시면 됩니다. 설정 탭의 「말로 하기 설정」 바로 아래 「부름말 녹음」을 여십시오. 단추가 넷 있습니다. 하이 길눈 담기 30번, 길눈아 담기 30번, 비슷한 다른 말 담기 25번, 둘레 소리 담기 10번입니다. 단추를 누르시면 길눈이 무엇을 할지 안내하고, 삐 소리가 날 때마다 2초씩 담습니다. 비슷한 다른 말은 삐 소리 앞에 길눈이 들려 드리는 말을 따라 하시면 됩니다. 둘레 소리는 아무 말씀 하지 않고 기다리시면 됩니다. 10번마다 몇 번 담았는지 알려 드리고, 중간에 그만두시려면 멈추기 단추를 누르십시오. 녹음하는 동안에는 하이 길눈 듣기를 잠시 쉬므로 하이 길눈이라고 하셔도 대답하지 않습니다. 여러 곳(조용한 방, 길, 지하철)에서 나누어 담으시면 감지기가 더 잘 듣습니다. 담은 것은 이 폰에만 있다가, 「녹음한 것 보내기」를 누르시면 묶음 하나로 협회 메일 창에 붙습니다. 보내기를 누르셔야 보내집니다. 보내기 창에서 지메일 같은 메일 앱을 고르시면 받는 곳이 협회 메일로 채워져 있고, 카카오톡 등으로 보내셔도 됩니다. 「녹음한 것 모두 지우기」는 한 번 더 여쭌 뒤 지웁니다. 길눈은 하이 길눈을 알아들을 때마다 말씀을 마치신 뒤 몇 밀리초 만에 알아들었는지 기록해, 새 감지기가 실제로 빨라졌는지 숫자로 견줍니다.",
            "길눈 전용 부름말 감지기 — 시험 중" to "길눈 안에 하이 길눈과 길눈아만 가려 듣는 작은 감지기가 들어 있습니다. 받아쓰기처럼 말을 글자로 바꾸지 않고 소리 모양만 보고 0.03초마다 가리므로, 말씀을 마치시는 순간 알아듣는 것을 목표로 합니다. 지금은 시험 중입니다. 안드로이드에서는 하이 길눈 받아쓰기가 마이크를 쓰는 동안 감지기가 함께 들을 수 없어, 이 판에서는 길눈을 켤 때 감지기가 폰에서 바르게 셈하는지만 스스로 시험합니다. 감지기는 「부름말 녹음」으로 담아 주신 목소리로 기릅니다. 기른 감지기가 숫자로 믿을 만해지면, 부름을 기다리는 동안 받아쓰기 대신 감지기가 듣고 알아들은 뒤에만 받아쓰기를 열게 됩니다. 그러면 대답이 훨씬 빨라지고, 받아쓰기를 다시 열 때마다 나던 소리도 없어집니다. 길눈은 하이 길눈을 알아들을 때마다 말씀을 마치신 뒤 몇 밀리초 만에 알아들었는지 기록해 지금 빠르기를 잽니다.",
            // 2.515.0 (261222-A141, 이사장님 12-22 승인, 아이폰과 같음) 서류 크게 보여 주기·중요 번호
            "서류 크게 보여 주기 — 복지카드 보여 줘, 주민등록증 보여 줘" to "버스 기사, 매표소, 병원 창구처럼 남에게 서류를 보여 주셔야 할 때, 길눈에게 복지카드 보여 줘, 주민등록증 보여 줘, 운전면허증 보여 줘, 신분증 보여 줘, 자격증 보여 줘, 증명서 보여 줘, 장애정도 통지서 보여 줘라고 말씀하십시오. 내 서류 보관함에 담아 두신 사진을 화면 가득, 가장 밝게 띄우고, 보여 주는 동안 화면이 꺼지지 않습니다. 카드처럼 가로로 긴 서류는 화면에 맞춰 옆으로 돌려 띄우니, 폰을 옆으로 눕혀 상대분께 보여 주십시오. 앞면과 뒷면을 담아 두셨으면 화면을 두드리시거나 뒷면, 앞면이라고 말씀하시면 바뀝니다. 다 보여 주셨으면 맨 위 닫기를 누르시거나, 뒤로 가기, 또는 닫아라고 말씀하십시오. 닫으면 화면 밝기가 원래대로 돌아갑니다. 신분증 보여 줘라고 하셨는데 신분증 칸이 비었으면 주민등록증, 운전면허증, 복지카드 차례로 담아 둔 것을 띄웁니다. 서류 보여 줘라고 하시면 담아 두신 서류 이름을 읽어 드립니다. 서류 담기 펼치기에서 고르는 서류는 복지카드 앞면과 뒷면, 주민등록증 앞면과 뒷면, 운전면허증 앞면과 뒷면, 신분증, 장애정도 결정 통지서, 자격증, 증명서, 그 밖의 서류 1, 2, 3입니다. 그 밖의 서류에는 국가유공자증, 요양보호사 자격증처럼 이름을 붙이실 수 있고, 붙인 이름으로 국가유공자증 보여 줘라고 부르시면 그 서류를 띄웁니다. 화면으로는 내 서류 보관함, 담아 둔 서류에서 복지카드 크게 보여 주기처럼 크게 보여 주기 단추를 누르십시오. 복지콜 가입 메일에는 복지카드, 주민등록증, 신분증, 장애정도 결정 통지서만 붙고 자격증, 면허증 같은 다른 서류는 붙지 않습니다. 보내실 때는 복지카드 문자로 보내 줘, 복지카드 카톡으로 보내 줘, 복지카드 메일로 보내 줘처럼 말씀하십시오. 서류가 붙은 보내기 창을 열어 드리고, 마지막 보내기는 직접 누르십시오. 문자로 보내실 때 딸에게 문자로 보내 줘처럼 가족·지인 명단에 있는 이름을 말씀하시면 받는 분 번호를 채워 드립니다. 어디로인지 말씀하지 않으시면 카카오톡, 메시지, 메일이 모두 있는 공유 창을 엽니다. 팩스는 따로 요금을 내는 팩스 업체를 거쳐야 해서 길눈에서는 보내지 않습니다.",
            "중요 번호 적어 두기 — 주민등록번호, 복지카드 번호, 결제 카드" to "설정 탭의 내 서류 보관함, 중요 번호 적어 두기 펼치기에서 주민등록번호, 복지카드 번호(장애인 등록번호), 결제 카드를 적어 두십니다. 결제 카드는 카드마다 카드 이름(예: 신한카드), 카드 번호, 유효기간을 적고, 처음에 세 칸이 있으며 카드 칸 하나 더로 여섯 장까지 늘릴 수 있습니다. 카드마다 뒷면 세 자리(CVC), 카드 비밀번호, 메모 칸도 있습니다. 이 칸들은 찾아 들으실 때만 쓰고, 예매 화면 채우기, 보내기, 사용 기록 같은 자동 진행에는 절대 들어가지 않습니다. 비밀번호를 적어 두셨다가 남이 쓰게 되면 카드사가 카드 주인 책임으로 볼 수 있으니 폰 잠금을 꼭 걸어 두십시오. 그 밖에 적어 둘 것 칸에는 회원증 번호나 비밀 메모를 자유롭게 적으십시오. 이 칸을 열 때는 지문, 얼굴, 화면 잠금 가운데 하나를 거칩니다. 다 적으면 중요 번호 담기를 누르시고, 끝나면 잠그기를 누르십시오. 화면을 떠나면 저절로 잠깁니다. 모두 이 폰 안 금고에만 담기고, 서버로 올라가지 않으며 백업에도 들어가지 않습니다. 폰을 바꾸시면 다시 적으셔야 합니다. 말로는 주민등록번호 알려 줘라고 하시면 확인을 거친 뒤 뒤 네 자리를 읽어 드리고, 주민등록번호 전부 읽어 줘라고 하시면 앞 여섯 자리와 뒤 일곱 자리를 모두 읽어 드립니다. 복지카드 번호 알려 줘도 같습니다. 카드 번호 알려 줘라고 하시면 적어 두신 카드마다 뒤 네 자리를 읽어 드리고, 신한카드 번호 전부 읽어 줘처럼 카드 이름을 넣어 말씀하시면 그 카드 번호를 네 자리씩 끊어 유효기간과 함께 읽어 드립니다. 신한카드 뒷면 세 자리 알려 줘, 신한카드 비밀번호 알려 줘, 신한카드 메모 알려 줘라고 하시면 읽을 때마다 확인을 거쳐 읽어 드립니다. 카드가 여러 장이면 카드 이름을 함께 말씀하십시오. 메모 알려 줘라고 하시면 그 밖에 적어 둘 것을 읽어 드립니다. 번호를 눈으로 보거나 톡백로 한 글자씩 확인하시려면 신한카드 번호 화면에 띄워 줘, 코레일 회원번호 화면에 띄워 줘, 주민등록번호 화면에 띄워 줘처럼 말씀하십시오. 화면 가득 큰 글자로 네 자리씩 한 줄에 띄우고, 한 줄씩 넘기시면 네 자리씩, 글자 단위로 넘기시면 한 글자씩 읽습니다. 화면으로는 중요 번호 적어 두기와 회원번호 적어 두기 안의 크게 띄우기 단추를 누르십시오. 회원번호와 카드 번호는 말로 읽어 드릴 때도 네 자리씩 끊어 읽습니다. 주변에 사람이 있을 때는 이어폰을 끼고 들으십시오.",
            "말하기 설정 — 목소리" to "설정 탭의 말하기 설정에서 목소리를 누르실 때마다 폰에 있는 다음 한국어 목소리로 넘어갑니다. 더 좋은 목소리는 폰 설정의 텍스트 음성 변환 출력에서 한국어 음성 데이터를 내려받으시면 나타납니다. 말로 하기에서 목소리 바꿔라고 하셔도 됩니다. 경고는 안전을 위해 말소리를 꺼도 늘 말씀드립니다.",
            "말하기 설정 — 얼마나 자세히, 무엇을 말할지" to "설정 탭의 말하기 설정에서 고르십니다. 얼마나 자세히는 자세히, 보통, 짧게가 있고, 보통과 짧게에서는 남은 거리를 덜 자주 말씀드립니다. 꺾이는 곳 알리기를 켜 두시면 사거리와 갈림길을 알려 드리고, 몇 초 앞에서 알릴지는 5초, 8초, 12초 가운데 고르십니다. 되풀이 사이 시간은 한 번 말한 뒤 다시 말하기까지 쉬는 시간입니다. 지나는 곳 안내를 켜 두시면 차 안에서 지금 달리는 길을 알려 드리고, 말하는 간격은 30초, 60초, 120초 가운데 고르십니다. 걸을 때 확신음을 끄시면 짧은 맑은 소리가 나지 않고, 방향이 틀어졌을 때의 말은 그대로 나옵니다. 지금 설정으로 들어 보기로 들어 보실 수 있습니다. 경고는 어떤 설정에서도 말씀드립니다.",
            "길눈 목소리 — 마이크로소프트 선희" to "길눈은 마이크로소프트의 선희 목소리로 말합니다. 설정 탭의 말하기 설정에서 길눈 목소리를 끄시면 폰 목소리로 돌아갑니다. 빠르기는 설정 탭 말하기 설정의 빠르기로 함께 조절됩니다. 한 번 들은 말은 폰에 모아 두어 다음부터는 곧바로 나옵니다. 처음 듣는 말은 협회 서버에서 받아 오느라 1초 남짓 걸리고, 2초 넘게 받지 못하거나 통신이 끊기면 같은 말을 폰 목소리로 곧바로 대신합니다. 경고처럼 한순간이 급한 말은 기다리지 않고 늘 폰 목소리로 곧바로 말합니다. 한 달과 1분에 만들 수 있는 말의 양이 정해져 있어, 여러 분이 한꺼번에 쓰시면 같은 말이 폰 목소리로 나올 수 있습니다. 길눈이 하는 말은 협회 서버를 거쳐 마이크로소프트 음성 서비스로 보내 소리로 바꿉니다. 그 말에 주소나 목적지가 들어갈 수 있으니, 원치 않으시면 이 목소리를 끄십시오. 길눈이 자주 하는 말은 앱을 켤 때 미리 받아 폰에 담아 두어, 기다리지 않고 협회 목소리로 나갑니다. 처음 하는 말을 제때 받지 못하면 그 자리는 폰 목소리로 말하되, 뒤에서 이어 받아 담아 두어 다음부터는 협회 목소리로 나갑니다.",
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 현장영상해설 받기 화면은 둘러보기에서 감춤 — 말로 하면 긴급통화서비스로 요청
            "현장영상해설 받고 싶을 때" to "말로 하기에서 현장영상해설 받고 싶어라고 하시면, 해설사 요청해 줘라고 하실 때와 똑같이 보아드림 서비스로 협회 현장영상해설사에게 화상통화를 요청하고 길 찾기 탭의 보아드림 서비스 화면을 엽니다. 현장영상해설사가 폰 카메라로 보며 현장영상해설해 드립니다.",
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09)
            "보아드림 서비스 — 거절과 같은 폰" to "가족이나 지인 한 분께 화상통화를 요청했는데 그분이 거절하시면 기다리지 않고 곧바로 끝내며, 그분 이름과 함께 지금 받기 어렵다고 하셨다고 알려 드리고, 자원봉사자와 현장영상해설사에게 요청할까요라고 여쭙니다. 네라고 하시면 이어서 요청합니다. 여러 분께 함께 요청했으면 모두 거절하셨을 때 알려 드립니다. 길눈과 자봉을 한 폰에 함께 깔아 두셨으면, 내가 보낸 보아드림 서비스 요청이 그 폰의 자봉으로는 울리지 않습니다. 가족·지인이 받지 않으시거나 지금 닿지 않으면 자원봉사자와 현장영상해설사에게 요청할까요라고 여쭙니다. 단추를 누르셔도 되고 네나 아니요로 말씀하셔도 됩니다. 가족·지인 폰은 40초까지 울립니다. 받는 분이 자봉 앱으로 받기를 켜 두지 않으셨거나 같은 폰의 자봉 앱이면 40초를 기다리지 않고 10초 뒤에 여쭙니다. 통화를 마치시면 받은 분 화면도 곧바로 닫힙니다.",
            "점지도 — 탈것 구간과 에스컬레이터" to "점지도 안에 지하철이나 버스를 타는 구간이 있으면, 타는 곳에서 한 번 알려 드리고 타고 가시는 동안에는 걸음 안내를 쉽니다. 내리실 곳 30미터 안에 닿거나, 내렸어라고 말씀하시거나, 따라 걷기 다른 할 일 펼치기의 탈것에서 내렸습니다를 누르시면 그 자리부터 다시 걸음으로 안내합니다. 되돌아가기로 거꾸로 걸으실 때는 올라가는 에스컬레이터를 내려가는 에스컬레이터로, 내려가는 것을 올라가는 것으로 바꿔 알려 드립니다."
        )
    }
}
