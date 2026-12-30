// LVD투어스튜디오 안드로이드 — 화면 (1.1.0판, 빌드 261017-T3, 2026-10-17 방클, 이사장님 승인 「첫단계부터 시작해」 — 아이폰 1.1.0 과 같은 판)
// 1.1.0: 웹에 있던 것 열네 가지 — 사진 크게 보기·지우기·다시 찍기, 지점 지우기, 현장 메모(말·글)와 듣기, 읽으며 녹음과 되돌아보기(mp3),
//        못 올린 것 다시 올리기, 봐 달라고 알리기, 판 되돌리기, 코스 지우기·휴지통, 더 적을 것. 맞대기 표: 저장소 matdae/tour_web_app.txt
// 1.0.1: 사진 안내를 시계 방향으로, 네 개씩 목록의 더 보기·이전 보기를 「넷」으로. 1.0.0(261012-T1, 2026-10-12): 첫 판
// 웹 투어스튜디오 1.12판을 속까지 앱으로. 같은 서버(lvdts_api.php)·같은 코스 — 웹과 앱 어느 쪽에서 고쳐도 같습니다.
// 아래 탭 다섯: 코스·답사·지점·현장영상해설·설정. 탭 바는 모든 속 화면에서 늘 보이고 뒤로 단추는 위에만.
// 규칙: 목록은 다섯 줄씩(더 보기·이전 보기), 넘기면 커서는 첫 줄, 고치면 2초 뒤 저절로 저장(못 하면 폰에 남김),
//       새로고침은 설정에 하나, 앱 안내 말소리 켜고 끄기, 뒤로 가기로 앱 밖에 나가지 않음, 앱 안의 말은 모두 「현장영상해설」.
package kr.or.ada.app.tour

import android.Manifest
import android.app.Activity
import android.app.AlertDialog
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.location.Location
import android.location.LocationManager
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.speech.tts.TextToSpeech
import android.text.Editable
import android.text.InputType
import android.text.TextWatcher
import android.util.Base64
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Button
import android.widget.EditText
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.content.FileProvider
import androidx.core.view.ViewCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.Executors

sealed class Hw {
    object Kos : Hw(); object KosJeongbo : Hw(); object Jeomgeom : Hw()
    object Dapsa : Hw()
    object Jijeom : Hw(); data class Spot(val id: String) : Hw()
    object Haeseol : Hw()
    object Seoljeong : Hw(); data class Doum(val i: Int) : Hw(); object Bakkwin : Hw()
    data class Sajin(val spotId: String, val idx: Int) : Hw(); data class Memos(val spotId: String) : Hw()
    object PanDoerigi : Hw(); object Hyujitong : Hw()
    object PanGirok : Hw()   // 1.3.0
    // 1.2.0
    object Naebo : Hw(); object Jisik : Hw(); object Urijaryo : Hw(); object Dict : Hw(); object SurveyMap : Hw()
    data class Finals(val hj: Boolean) : Hw(); data class Hyeonjang(val entry: String) : Hw()
    data class Compare(val owner: String, val cid: String, val a: Int, val b: Int) : Hw()
    object Diag : Hw(); object Gineung : Hw(); object Pw : Hw(); object AsPick : Hw()
    object Signups : Hw(); object Users : Hw(); object Reviews : Hw(); object Classes : Hw(); data class ClassOne(val id: String) : Hw()
    object Board : Hw(); object Grade : Hw(); object Claude : Hw(); object Jeoljeoro : Hw()
    object Ijeum : Hw()   // 1.5.1 최고관리자 — 비밀번호 잊은 분
}

class TourActivity : Activity() {
    companion object {
        const val PAN = "1.8.0"; const val BILDEU = "261231-T17"   // 261231-T17 가입·들어오기·비밀번호는 홈페이지 하나로, 내 자료 받기·탈퇴(새방클, 이사장님 지시 261231) / 261215-T13 가입 칸 셋(이름·전화번호·비밀번호)과 「비밀번호를 잊었어요」(뒤 네 자리로 되돌림, 새 비밀번호 한 칸), 서버를 새로 지음(새방클, 이사장님 지시 「좀 단순하게」·승인 「1」). 261204-T12 투어 글쓰기 덜기, 토큰 없이 규칙으로 — 말로 지점 채우기(저절로 나누기)·메모 정리하기·규칙으로 고치기(새방클, 이사장님 승인 261204 「1」)
        const val WEB_JUSO = "https://lvd.ada.or.kr/lvdts/lvdts.html"
        const val PAN_IREUM = "LVD투어스튜디오 ${PAN}판 (빌드 ${BILDEU})"
        const val SAJIN = 71; const val HEORAK_KAMERA = 72; const val HEORAK_JARI = 73; const val HEORAK_MIC = 74; const val SAJIN_GAJYEO = 75; const val HEORAK_GEOLEUM = 76
        val BUNYA = listOf("", "문화유산 분야", "박물관·전시 분야", "자연·경관 분야", "공연·행사 분야", "스포츠 관람 분야", "교육·체험 분야", "실시간 퍼포먼스 분야", "테마투어 분야")
        val JIYEOK = listOf("", "서울", "경기", "인천", "부산", "대구", "광주", "대전", "강원", "충청", "전라", "경상", "제주")
        val NE = listOf("12시 방향", "3시 방향", "6시 방향", "9시 방향")
        val BANGHYANG = listOf("12시 방향") + (1..11).map { "${it}시 방향" }
    }
    internal val main = Handler(Looper.getMainLooper())
    internal val pool = Executors.newFixedThreadPool(3)
    internal val stacks = arrayOf(mutableListOf<Hw>(Hw.Kos), mutableListOf<Hw>(Hw.Dapsa), mutableListOf<Hw>(Hw.Jijeom), mutableListOf<Hw>(Hw.Haeseol), mutableListOf<Hw>(Hw.Seoljeong))
    internal var tab = 0
    internal lateinit var scroll: ScrollView
    internal lateinit var body: LinearLayout
    internal lateinit var tabbar: LinearLayout

    // ── 앱 살림 ──
    internal var me: JSONObject? = null
    internal var sijakham = false
    internal var courses = listOf<JSONObject>()
    internal var kos: Kos? = null
    internal var curId = "sOpen"
    internal var base = ""
    internal var lastSaved = ""
    internal var saving = false; internal var saveAgain = false
    internal var saveMark = ""
    internal var allim = ""
    internal val jang = HashMap<String, Int>()   // 목록마다 지금 쪽
    internal var tts: TextToSpeech? = null; internal var ttsOk = false
    internal var sajinBang = "12시 방향"; internal var sajinFile: File? = null
    internal val saveRun = Runnable { save(true) }
    // 1.1.0
    internal var lastShot: Pair<String, Int>? = null      // 방금 찍은 사진(지점 번호, 몇째)
    internal var memoKan: String   // 1.3.0 — 담는 칸을 기억(이어폰 단추 메모도 이 칸)
        get() = sp.getString("memoKan", "access") ?: "access"
        set(v) { sp.edit().putString("memoKan", v).apply() }
    internal var memoGeul = ""
    internal var micGidarim: (() -> Unit)? = null
    internal var playerJid: Long? = null   // 1.6.0 소리 10% 줄이기
    internal var player: MediaPlayer? = null; internal var deunneun = ""
    internal var panMok: List<JSONObject>? = null; internal var hyujiMok: List<JSONObject>? = null
    internal val sp get() = getSharedPreferences("tour", MODE_PRIVATE)
    internal val malsori get() = sp.getBoolean("malsori", true)
    internal val s12 = S120()
    internal val s13 = S130()
    internal val s14 = S140()

    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        kr.or.ada.app.SoriJurim.buchigi(this)   // 1.6.0 (261217) 화면을 만지면 앱 소리 10%
        if (playerJid == null) playerJid = kr.or.ada.app.SoriJurim.butigi { g -> try { player?.setVolume(g, g) } catch (_: Exception) { } }
        Api.ctx = applicationContext
        Api.naga = { m -> main.post { naga(m) } }
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(Saek.bada(this@TourActivity)) }
        scroll = ScrollView(this).apply { isFillViewport = true }
        body = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(14), dp(12), dp(14), dp(24)) }
        scroll.addView(body)
        root.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1f))
        tabbar = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; setBackgroundColor(Saek.namsaek) }
        root.addView(tabbar, LinearLayout.LayoutParams(-1, ViewGroup.LayoutParams.WRAP_CONTENT))
        setContentView(root)
        // 1.4.3 (261123 새방클, 이사장님 승인 「1」) 아래 탭이 폰 내비게이션 바에 가리지 않게, 글 칸이 자판에 가리지 않게.
        //   안드로이드 15부터 앱 화면이 내비게이션 바·상태 표시줄 밑까지 깔려(목표 SDK 35) 그만큼 비켜 줌 — 자봉 2.22.0과 같은 방법.
        //   자판이 떠 있는 동안은 탭 바를 잠시 숨겨 쓸 자리를 넓히고, 누른 글 칸을 자판 위로 끌어올림.
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, ins ->
            val b = ins.getInsets(androidx.core.view.WindowInsetsCompat.Type.systemBars() or androidx.core.view.WindowInsetsCompat.Type.displayCutout())
            val geulpan = ins.getInsets(androidx.core.view.WindowInsetsCompat.Type.ime()).bottom
            val jaPan = ins.isVisible(androidx.core.view.WindowInsetsCompat.Type.ime()) && geulpan > b.bottom
            v.setPadding(b.left, b.top, b.right, if (jaPan) geulpan else b.bottom)
            tabbar.visibility = if (jaPan) View.GONE else View.VISIBLE
            if (jaPan) geulKanBoigi()
            androidx.core.view.WindowInsetsCompat.CONSUMED
        }
        draw()
        Ollim.malhagi = { m -> main.post { scroll.announceForAccessibility(m) } }
        Ollim.byeonhwa = { main.post { if (cur() is Hw.Kos || cur() is Hw.Seoljeong) draw() } }
        Ollim.sijak(this)
        kr.or.ada.app.Allimjang.sijak(this, "tour", "투어스튜디오", Ollim.JULI) { Ollim.seoljeongNureum(it) }   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        Ollim.intentBoda(this, intent)
        tts = TextToSpeech(this) { st -> ttsOk = st == TextToSpeech.SUCCESS; if (ttsOk) tts?.language = Locale.KOREAN }
        if (Api.token.isEmpty()) { sijakham = true; draw() }
        else pool.execute {
            val j = Api.call("me")
            main.post {
                when {
                    Api.ok(j) -> { me = j.optJSONObject("me") ?: JSONObject(); loadCourses(); allimSalpigi(true); panAlrigi(); danchuBuchigi() }
                    j.optBoolean("offline", false) -> me = JSONObject().put("name", sp.getString("meName", "") ?: "")
                    else -> Api.token = ""
                }
                sijakham = true; draw()
            }
        }
        pingSijak()
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 44)
    }
    /** 1.4.3 (261123 새방클, 이사장님 승인 「1」) 앱에서 하던 코스·지점을 웹 투어스튜디오에서 바로 이어 열기 — 많은 글은 컴퓨터로 */
    internal fun webIeoseo(k: Kos, spotId: String?) {
        save(true)
        val ju = WEB_JUSO + "?open=" + Uri.encode(k.id) + (if (spotId.isNullOrEmpty()) "" else "&spot=" + Uri.encode(spotId))
        AlertDialog.Builder(this)
            .setTitle(if (spotId == null) "웹에서 이 코스 이어서 고치기" else "웹에서 이 지점 이어서 고치기")
            .setMessage("아래 주소를 열면 웹 투어스튜디오에서 " + (if (spotId == null) "이 코스가" else "이 코스의 이 지점이") + " 바로 열립니다. 같은 아이디로 들어오십시오. 컴퓨터에서 여시려면 주소 복사를 눌러 문자나 메일로 보내십시오.\n\n주소: $ju")
            .setPositiveButton("열기") { _, _ -> startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(ju))) }
            .setNeutralButton("주소 복사") { _, _ ->
                (getSystemService(android.content.Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager).setPrimaryClip(android.content.ClipData.newPlainText("웹 투어스튜디오 주소", ju))
                malhagi("주소를 복사했습니다. 문자나 메일에 붙여 컴퓨터로 보내십시오.")
            }
            .setNegativeButton("닫기", null)
            .show()
    }
    /** 1.4.3 지금 누른 글 칸이 자판 위에 보이게 끌어올림 */
    internal fun geulKanBoigi() {
        scroll.postDelayed({
            val f = currentFocus as? EditText ?: return@postDelayed
            val r = android.graphics.Rect(0, 0, f.width, minOf(f.height, dp(160)))
            f.requestRectangleOnScreen(r, false)
        }, 150)
    }
    override fun onResume() { super.onResume(); Ollim.dorawatda(this); saeroBatgi() }
    /** 1.4.3 (261123 새방클, 이사장님 승인 「1」) 앱에 돌아오면 — 폰에 안 올린 것이 없을 때만 서버 최신 코스를 받아 옴(웹에서 고친 것을 바로 보게) */
    internal fun saeroBatgi() {
        val k = kos ?: return
        if (k.isGyobon || saving || Nokeumgi.jung) return
        if (k.json().toString() != lastSaved || draft(k.id) != null) return
        val id = k.id; val b0 = base
        pool.execute {
            val j = Api.call("get_course", JSONObject().put("id", id))
            val c = j.optJSONObject("course") ?: return@execute
            if (!Api.ok(j) || c.geul("updated").isEmpty() || c.geul("updated") == b0) return@execute
            main.post {
                val n = kos ?: return@post
                if (n.id != id || saving || n.json().toString() != lastSaved) return@post
                kos = Kos(c); base = c.geul("updated"); lastSaved = kos!!.json().toString()
                malhagi("다른 곳(웹이나 다른 폰)에서 고친 것을 받아 왔습니다.")
                draw()
            }
        }
    }
    override fun onPause() { super.onPause(); if (kos != null) { main.removeCallbacks(saveRun); save(true) } }
    override fun onNewIntent(i: Intent) { super.onNewIntent(i); setIntent(i); Ollim.intentBoda(this, i) }
    override fun onDestroy() { try { s14.sr?.destroy() } catch (e: Exception) { }; s14.namgiRun?.let { main.removeCallbacks(it) }; danchuTteigi(); s13.jaegiSensor?.let { (getSystemService(SENSOR_SERVICE) as android.hardware.SensorManager).unregisterListener(it) }; Ollim.byeonhwa = null; Ollim.malhagi = null; Api.naga = null; tts?.shutdown(); deutgiMeomchum(); super.onDestroy() }

    @Deprecated("뒤로 가기 — 앱 밖으로 나가지 않음")
    override fun onBackPressed() {
        val st = stacks[tab]
        when {
            st.size > 1 -> { st.removeAt(st.size - 1); draw() }
            tab != 0 -> { tab = 0; draw() }
            else -> malhagi("첫 화면입니다.")
        }
    }

    internal fun cur() = stacks[tab].last()
    internal fun go(h: Hw) { stacks[tab].add(h); draw() }
    internal fun dp(v: Int) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()
    internal fun malhagi(s: String) { allim = s; if (malsori) scroll.announceForAccessibility(s) }
    internal fun spot(): Spot? = kos?.spot(curId)

    // ── 그리기 부품 ──
    internal fun kadeuBg(): GradientDrawable = GradientDrawable().apply { cornerRadius = dp(14).toFloat(); setColor(Saek.kadeu(this@TourActivity)) }
    internal fun danchu(ireum: String, keun: Boolean = false, onClick: () -> Unit): Button {
        val b = Button(this).apply {
            text = ireum; isAllCaps = false; gravity = Gravity.START or Gravity.CENTER_VERTICAL
            setTextSize(TypedValue.COMPLEX_UNIT_SP, if (keun) 18f else 16f)
            setTextColor(if (keun) Color.WHITE else Saek.geulja(this@TourActivity))
            background = if (keun) GradientDrawable().apply { cornerRadius = dp(14).toFloat(); setColor(Saek.namsaek) } else kadeuBg()
            setPadding(dp(16), dp(12), dp(16), dp(12)); minHeight = dp(52)
            setOnClickListener { onClick() }
        }
        body.addView(b, lp(6)); return b
    }
    internal fun geul(t: String, jemok: Boolean = false, jakge: Boolean = false): TextView {
        val v = TextView(this).apply {
            text = t; setTextColor(if (jemok) Saek.ganjo(this@TourActivity) else if (jakge) Saek.buGeulja(this@TourActivity) else Saek.geulja(this@TourActivity))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, if (jemok) 20f else if (jakge) 14f else 16f)
            if (jemok) { setTypeface(typeface, Typeface.BOLD); ViewCompat.setAccessibilityHeading(this, true) }
        }
        body.addView(v, lp(8)); return v
    }
    internal fun lp(top: Int) = LinearLayout.LayoutParams(-1, ViewGroup.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(top) }
    internal fun cheotJul(v: View?) { v ?: return; v.postDelayed({ v.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null) }, 400) }
    /** 이름표가 붙은 글 칸 — 고치면 바로 자료에 넣고 2초 뒤 저장 */
    internal fun kan(ireum: String, gap: String, yeoreo: Boolean = true, susja: Boolean = false, neoki: (String) -> Unit): EditText {
        geul(ireum, jakge = true).importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        val e = EditText(this).apply {
            setText(gap); contentDescription = null; hint = ireum
            inputType = when { susja -> InputType.TYPE_CLASS_NUMBER; yeoreo -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE; else -> InputType.TYPE_CLASS_TEXT }
            if (yeoreo && !susja) { minLines = 2; isSingleLine = false }
            background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)); setTextColor(Saek.geulja(this@TourActivity))
            ViewCompat.setAccessibilityDelegate(this, object : androidx.core.view.AccessibilityDelegateCompat() {
                override fun onInitializeAccessibilityNodeInfo(host: View, info: androidx.core.view.accessibility.AccessibilityNodeInfoCompat) {
                    super.onInitializeAccessibilityNodeInfo(host, info); info.hintText = ireum
                }
            })
            addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun afterTextChanged(s: Editable?) { neoki(s?.toString() ?: ""); this@TourActivity.bakkwim() }
            })
        }
        body.addView(e, lp(4)); return e
    }
    /** 다섯 줄씩 — 더 보기·이전 보기, 넘기면 커서는 첫 줄 */
    internal fun <T> jangMok(key: String, items: List<T>, per: Int = 5, row: (T) -> View) {
        val n = maxOf(1, (items.size + per - 1) / per)
        val p = minOf(jang[key] ?: 0, n - 1)
        var cheot: View? = null
        items.drop(p * per).take(per).forEach { val v = row(it); if (cheot == null) cheot = v }
        if (p + 1 < n) danchu("더 보기 (다음 ${seum(per)}, ${p + 2}/$n)") { jang[key] = p + 1; draw(); cheotJul(jangCheotJari[key]) }
        if (p > 0) danchu("이전 보기 (앞의 ${seum(per)})") { jang[key] = p - 1; draw(); cheotJul(jangCheotJari[key]) }
        jangCheotJari[key] = cheot
    }
    internal val jangCheotJari = HashMap<String, View?>()
    internal fun seum(k: Int) = when (k) { 4 -> "넷"; 5 -> "다섯"; else -> "${k}개" }

    internal fun tabs() {
        tabbar.removeAllViews()
        listOf("코스", "답사", "지점", "현장영상해설", "설정").forEachIndexed { k, n ->
            val b = Button(this).apply {
                text = n; isAllCaps = false; setTextColor(if (k == tab) Saek.geum else Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f); setBackgroundColor(Color.TRANSPARENT); setPadding(dp(2), 0, dp(2), 0)
                contentDescription = if (k == tab) "$n 탭, 선택됨" else "$n 탭"
                setOnClickListener { if (tab == k) { while (stacks[k].size > 1) stacks[k].removeAt(stacks[k].size - 1) }; tab = k; draw(); cheotJul(body.getChildAt(0)) }
            }
            tabbar.addView(b, LinearLayout.LayoutParams(0, dp(56), 1f))
        }
    }

    // ── 화면 ──
    internal fun draw() {
        if (cur() !is Hw.Haeseol && cur() !is Hw.Hyeonjang && cur() !is Hw.Naebo) tts?.stop()
        if (cur() !is Hw.Jeoljeoro && s12.cam != null) kameraDatgi()
        if (cur() !is Hw.Hyeonjang && s12.hjKey.isNotEmpty()) { hjDatgi(); s12.hjKey = "" }
        if (cur() !is Hw.Dapsa && cur() !is Hw.Jeoljeoro && s12.offLm != null) offMeom()
        body.removeAllViews(); tabs(); jangCheotJari.clear()
        if (me == null || Api.token.isEmpty()) {
            tabbar.visibility = View.GONE
            if (!sijakham) geul("들어오는 중입니다.") else if (s12.sinCheong) sinCheongHwamyeon() else if (s12.ijeum) ijeumHwamyeon() else login()
            return
        }
        if (me?.optBoolean("mustChange") == true && isMaster()) { tabbar.visibility = View.GONE; meori(); pwHwamyeon(true); return }
        tabbar.visibility = View.VISIBLE
        if (stacks[tab].size > 1) danchu("뒤로") { onBackPressed() }
        when (val h = cur()) {
            Hw.Kos -> kosHwamyeon()
            Hw.KosJeongbo -> kosJeongbo()
            Hw.Jeomgeom -> wonchik16()
            Hw.Dapsa -> dapsa()
            Hw.Jijeom -> jijeom()
            is Hw.Spot -> spotHwamyeon(h.id)
            Hw.Haeseol -> haeseol()
            Hw.Seoljeong -> seoljeong()
            is Hw.Doum -> doum(h.i)
            Hw.Bakkwin -> bakkwin()
            is Hw.Sajin -> sajinHwamyeon(h.spotId, h.idx)
            is Hw.Memos -> memoHwamyeon(h.spotId)
            Hw.PanDoerigi -> panDoerigi()
            Hw.Hyujitong -> hyujitong()
            else -> sae120(h)
        }
    }

    internal fun meori() {
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(14), dp(14), dp(14), dp(14))
            background = GradientDrawable().apply { cornerRadius = dp(18).toFloat(); setColor(Saek.namsaek) }
            contentDescription = "LVD투어스튜디오, 현장 투어 코스 만들기, 사단법인 한국시각장애인현장영상해설협회"
            ViewCompat.setAccessibilityHeading(this, true)
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
        }
        val logo = LogoView(this).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS }
        box.addView(logo, LinearLayout.LayoutParams(dp(92), ViewGroup.LayoutParams.WRAP_CONTENT))
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(14), 0, 0, 0); importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS }
        col.addView(TextView(this).apply { text = "LVD투어스튜디오"; setTextColor(Color.WHITE); setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f); setTypeface(typeface, Typeface.BOLD) })
        col.addView(TextView(this).apply { text = "현장 투어 코스 만들기 · 사단법인 한국시각장애인현장영상해설협회"; setTextColor(Saek.geum); setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f) })
        box.addView(col, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        body.addView(box, lp(0))
    }
    /** 1.4.4 (261124, 대클, 이사장님 지시 「그래」) 시험판으로 받은 앱 — 플레이 스토어 정식 앱으로 옮기는 안내.
     *  시험판과 플레이 앱은 서명이 달라 덮어 설치가 안 되므로, 못 올린 것을 먼저 올리고 이 앱을 지운 뒤 플레이에서 받게 함.
     *  코스·시나리오는 서버에 있어 같은 아이디로 로그인하면 그대로 나옴. 말소리는 앱을 켤 때 한 번만. */
    private var peulleiMalHam = false
    internal fun peulleiOmgigi() {
        if (kr.or.ada.app.BuildConfig.PLAY) return
        geul("플레이 스토어에 정식 앱이 나왔습니다", jemok = true)
        geul("코스와 시나리오는 서버에 있어, 플레이 스토어 앱에서 같은 아이디로 로그인하면 그대로 나옵니다. 이 앱과 플레이 스토어 앱은 서로 덮어 설치되지 않으니 순서대로 해 주십시오. 첫째, 못 올린 것을 올립니다. 둘째, 이 앱을 지웁니다. 셋째, 플레이 스토어에서 투어스튜디오를 받아 로그인합니다.")
        val ds = Daegi.su(this)
        danchu(if (ds > 0) "첫째 — 못 올린 것 ${ds}개 지금 올리기" else "첫째 — 못 올린 것이 없습니다. 바로 다음으로 가셔도 됩니다") { daegiOllim(false) }
        danchu("둘째 — 이 앱 지우기 화면 열기") {
            try { startActivity(android.content.Intent(android.content.Intent.ACTION_DELETE, android.net.Uri.parse("package:$packageName"))) }
            catch (e: Exception) { try { startActivity(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:$packageName"))) } catch (e2: Exception) { } }
        }
        danchu("셋째 — 플레이 스토어에서 투어스튜디오 열기") { Ollim.peulleiYeolgi(this) }
        if (!peulleiMalHam) {
            peulleiMalHam = true
            val ds2 = ds
            main.postDelayed({ malhagi("플레이 스토어에 정식 앱이 나왔습니다. " + (if (ds2 > 0) "먼저 못 올린 것 ${ds2}개를 올려 주십시오. " else "") + "첫 화면 맨 위의 순서대로 옮겨 주십시오.") }, 1500)
        }
    }

    internal fun allimJul() { if (allim.isNotEmpty()) geul(allim, jakge = true) }
    internal fun gyeonggye() { geul(RULE_TXT).apply { setTypeface(typeface, Typeface.BOLD); setTextColor(Saek.ganjo(this@TourActivity)) } }
    internal fun kosEopseum() {
        geul("아직 연 코스가 없습니다. 코스 탭에서 코스를 열어 주십시오.")
        danchu("코스 탭으로 가기") { tab = 0; draw() }
    }

    // ── 들어오기 ──
    internal fun login() {
        meori()
        geul("협회 홈페이지(ada.or.kr) 회원 아이디나 휴대전화 번호와 홈페이지 비밀번호로 들어오십시오. 웹 투어스튜디오와 시지각도 같은 아이디입니다. 아직 회원이 아니시면 아래 홈페이지 회원가입을 눌러 홈페이지에서 가입해 주십시오.")   // 1.8.0 261231-T17 가입·들어오기는 홈페이지 하나로(새방클, 이사장님 지시 261231)
        val id = EditText(this).apply { hint = "홈페이지 아이디 또는 휴대전화 번호"; inputType = InputType.TYPE_CLASS_TEXT; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
        val pw = EditText(this).apply { hint = "홈페이지 비밀번호"; inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
        body.addView(id, lp(8)); body.addView(pw, lp(6))
        val mal = TextView(this).apply { setTextColor(Saek.geulja(this@TourActivity)) }
        danchu("들어가기", keun = true) {
            val i0 = id.text.toString().trim(); val i = if (Regex("^[0-9\\-\\s().+]+$").matches(i0)) i0.replace(Regex("[^0-9]"), "") else i0; val p = pw.text.toString()   // 261201 하이픈·띄어쓰기 빼기(웹과 같게)
            if (i.isEmpty() || p.isEmpty()) { mal.text = "아이디와 비밀번호를 적어 주십시오."; cheotJul(mal); return@danchu }
            mal.text = "들어가는 중입니다."
            pool.execute {
                val j = Api.call("login", JSONObject().put("id", i).put("pw", p))
                main.post {
                    pw.setText("")
                    if (Api.ok(j) && j.geul("token").isNotEmpty()) {
                        Api.token = j.geul("token")
                        me = j.optJSONObject("me") ?: JSONObject().put("id", i).put("name", j.geul("name")).put("role", j.geul("role"))
                        sp.edit().putString("meName", me?.geul("name") ?: "").apply()
                        draw(); loadCourses(); allimSalpigi(true); panAlrigi(); danchuBuchigi()
                    } else { mal.text = Api.err(j); cheotJul(mal) }
                }
            }
        }
        body.addView(mal, lp(8))
        // 1.8.0 261231-T17 회원가입·아이디 찾기·비밀번호 찾기는 홈페이지에서 — 인터넷 창으로 엶(새방클, 이사장님 지시 261231)
        danchu("홈페이지 회원가입") { hpYeolgi("https://ada.or.kr/lvd_login/join.php") }
        danchu("아이디 찾기") { hpYeolgi("https://ada.or.kr/lvd_login/idchatgi.php") }
        danchu("비밀번호 찾기") { hpYeolgi("https://ada.or.kr/lvd_login/pwchatgi.php") }
        geul(PAN_IREUM, jakge = true)
    }
    internal fun hpYeolgi(ju: String) { try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(ju))) } catch (_: Exception) { malhagi("인터넷 창을 열지 못했습니다. 인터넷 창에서 ada.or.kr 에 들어가 주십시오."); draw() } }   // 1.8.0
    internal fun naga(m: String) {
        val tk = Api.token
        if (tk.isNotEmpty()) pool.execute { Api.call("logout", tk = tk) }
        Api.token = ""; Api.asWho = ""; s12.asWhoName = ""; me = null; kos = null; courses = listOf()
        for (st in stacks) while (st.size > 1) st.removeAt(st.size - 1)
        tab = 0; malhagi(m); draw()
    }

    // ── 코스 ──
    internal fun loadCourses(kkeut: (() -> Unit)? = null) {
        pool.execute {
            val j = Api.call("list_courses")
            main.post {
                if (Api.ok(j)) { val a = j.optJSONArray("courses") ?: JSONArray(); courses = (0 until a.length()).mapNotNull { a.optJSONObject(it) } }
                else malhagi(Api.err(j))
                kkeut?.invoke(); if (cur() is Hw.Kos) draw()
            }
        }
    }
    internal fun openKos(id: String, kkeut: ((Boolean) -> Unit)? = null) {
        pool.execute {
            val j = Api.call("get_course", JSONObject().put("id", id))
            main.post {
                val c = j.optJSONObject("course")
                if (!Api.ok(j) || c == null) {
                    val dr = draft(id)
                    if (dr != null) { setKos(Kos(dr)); malhagi("인터넷이 없어 폰에 남겨 둔 코스를 열었습니다. 인터넷이 되면 지금 저장을 눌러 주십시오."); draw(); kkeut?.invoke(true) }
                    else { malhagi(Api.err(j)); kkeut?.invoke(false) }
                    return@post
                }
                base = c.geul("updated")
                setKos(Kos(c))
                lastSaved = kos!!.json().toString()
                draft(id)?.let { dr -> dr.remove("savedAt"); if (Kos(dr).json().toString() != lastSaved) malhagi("폰에 아직 올리지 못한 고친 것이 있습니다. 설정의 폰에 남은 것 올리기로 올리실 수 있습니다.") else draftDrop(id) }
                sp.edit().putString("lastCourse", id).apply()
                draw(); kkeut?.invoke(true)
                if (Daegi.mokrok(this).any { it.geul("c") == id }) daegiOllim(true)
            }
        }
    }
    private fun setKos(k: Kos) { kos = k; curId = "sOpen"; jang.clear(); lastShot = null }

    internal fun kosHwamyeon() {
        meori()
        Ollim.julMal(this)?.let { m -> danchu(m, keun = true) { Ollim.olligi(this) } }
        peulleiOmgigi()
        allimJul()
        val k = kos
        if (k != null) {
            geul("지금 연 코스", jemok = true)
            geul(k.name + " — 지점 ${k.spots.size}곳과 오프닝·클로징 지점, 모두 " + fmtMin(k.courseMin()))
            if (saveMark.isNotEmpty()) geul(saveMark, jakge = true)
            if (k.isGyobon) {
                geul("교본은 읽기만 됩니다.")
                danchu("교본을 내 코스로 복사") {
                    pool.execute { val j = Api.call("copy_gyobon"); main.post { if (Api.ok(j)) { malhagi("교본을 내 코스로 복사했습니다."); loadCourses(); openKos(j.geul("id")) } else malhagi(Api.err(j)) } }
                }
            }
            danchu("코스 정보 (이름·장소·집합 장소·비 올 때)") { go(Hw.KosJeongbo) }
            danchu("지점 탭으로 가기") { tab = 2; draw() }
            kosTab120(k)
            if (!k.isGyobon) kosGwanri(k)
        }
        geul("코스 목록 (${courses.size}개)", jemok = true)
        if (courses.isEmpty()) geul("코스가 없거나 불러오는 중입니다. 아래에서 새 코스를 만드실 수 있습니다.")
        jangMok("kos", courses) { c ->
            val id = c.geul("id"); val gy = c.optBoolean("gyobon", false) || id == "GYOBON"
            var t = (if (gy) "교본 — " else "") + c.geul("name")
            c.geul("place").let { if (it.isNotEmpty()) t += ", $it" }
            c.su("spots")?.let { t += ", 지점 ${it.toInt()}곳" }
            c.su("total")?.let { if (it > 0) t += ", " + fmtMin(it) }
            Wonchik.finalBadge(c.optJSONObject("final")).let { if (it.isNotEmpty()) t += ", $it" }
            if (kos?.id == id) t += " (열려 있음)"
            danchu(t) { openKos(id) { ok -> if (ok) malhagi(c.geul("name") + " 코스를 열었습니다. 지점 ${kos?.spots?.size ?: 0}곳입니다.") } }
        }
        geul("새 코스 만들기", jemok = true)
        val ir = EditText(this).apply { hint = "코스 이름"; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
        val jg = EditText(this).apply { hint = "장소 (예: 부산 용두산공원)"; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
        body.addView(ir, lp(4)); body.addView(jg, lp(4))
        danchu("새 코스 만들기") {
            val n = ir.text.toString().trim(); val p = jg.text.toString().trim()
            if (n.isEmpty()) { malhagi("코스 이름을 적어 주십시오."); return@danchu }
            pool.execute {
                val j = Api.call("new_course", JSONObject().put("name", n).put("place", p))
                main.post {
                    if (!Api.ok(j)) { malhagi(Api.err(j)); return@post }
                    val id = j.optJSONObject("course")?.geul("id")?.ifEmpty { null } ?: j.geul("id")
                    loadCourses(); openKos(id) { ok -> if (ok) malhagi("$n 코스를 만들고 열었습니다. 오프닝 지점과 클로징 지점이 들어 있습니다.") }
                }
            }
        }
        ssiatSection()
        geul("휴지통", jemok = true)
        danchu("휴지통 — 지운 코스 되살리기") { hyujiMok = null; jang.remove("hj"); go(Hw.Hyujitong) }
        gwanriSection()
    }

    internal fun kosJeongbo() {
        val k = kos ?: return kosEopseum()
        geul("코스 정보", jemok = true)
        danchu("웹에서 이 코스 이어서 고치기 (컴퓨터로)") { webIeoseo(k, null) }
        val ro = k.isGyobon
        fun kk(key: String, nm: String) { kan(nm, k.s(key)) { k.d.put(key, it) }.isEnabled = !ro }
        kk("name", "코스 이름"); kk("place", "장소"); kk("meet", "집합 장소 (첫 만남 자리 — 오프닝 지점이 여기서 시작)"); kk("rain", "비 올 때"); kk("note", "메모")
        geul("더 적을 것 (분야·지역·인원)", jemok = true)
        danchu("분야 — " + k.s("field").ifEmpty { "고르지 않음" } + ". 누르면 고릅니다") {
            if (!ro) goreugi("분야", BUNYA) { v -> k.d.put("field", v); bakkwim(); malhagi("분야를 " + v.ifEmpty { "고르지 않음" } + "으로 했습니다."); draw() }
        }
        danchu("지역 — " + k.s("region").ifEmpty { "고르지 않음" } + ". 누르면 고릅니다") {
            if (!ro) goreugi("지역", JIYEOK) { v -> k.d.put("region", v); bakkwim(); malhagi("지역을 " + v.ifEmpty { "고르지 않음" } + "으로 했습니다."); draw() }
        }
        kan("참가 인원 (명)", (k.d.su("people") ?: 0.0).toInt().toString(), susja = true) { k.d.put("people", maxOf(0, it.toIntOrNull() ?: 0)) }.isEnabled = !ro
        kan("현장영상해설사 수 (명)", maxOf(1, (k.d.su("guides") ?: 1.0).toInt()).toString(), susja = true) { k.d.put("guides", maxOf(1, it.toIntOrNull() ?: 1)) }.isEnabled = !ro
        geul("앞머리 (작성원칙 통합본 1·3·5·6·16번)", jemok = true)
        kk("first", "1번 · 첫 만남 인사말"); kk("history", "3번 · 장소 소개 — 역사"); kk("access", "3번 · 장소 소개 — 위치와 찾아오는 길")
        kk("scale", "3번 · 장소 소개 — 규모와 형태"); kk("points", "3번 · 장소 소개 — 전체 포인트")
        kk("tactile", "5번 · 촉각지도·손바닥 지도 안내"); kk("safety", "6번 · 출발 전 안전 고지"); kk("refs", "16번 · 참고문헌")
        pyeongmyeon(k)
    }

    internal fun jeomgeom() {
        val k = kos ?: return kosEopseum()
        val L = Jeomgeom.lines(k)
        geul("원칙 16개 점검", jemok = true)
        geul(if (L.isEmpty()) "앱이 살필 수 있는 것은 모두 갖추었습니다. 나머지 원칙은 웹 투어스튜디오의 원칙 16개 점검표에서 확인하십시오." else "고칠 곳 ${L.size}가지입니다.")
        jangMok("jg", L) { geul(it) }
    }

    // ── 지점 ──
    internal fun jijeom() {
        gyeonggye(); allimJul()
        val k = kos ?: return kosEopseum()
        geul("지점 목록 — " + k.name + ", 모두 " + fmtMin(k.courseMin()), jemok = true)
        jangMok("jj", k.allSpots) { s ->
            danchu(k.spotFull(s) + (if (s.id == curId) " (지금 지점)" else "") + "\n" + k.spotMinTxt(s) + ", 사진 ${s.shots.length()}장" + (if (k.spotText(s).isEmpty()) ", 대본 없음" else "")) {
                curId = s.id; go(Hw.Spot(s.id))
            }
        }
        if (!k.isGyobon) {
            geul("지점 넣기", jemok = true)
            geul("지금 지점(" + k.spotLab(spot()) + ") 바로 뒤에 넣습니다. 현장에서 경계 자리까지 적으시려면 답사 탭의 「여기서부터 새 지점 시작」을 쓰십시오.", jakge = true)
            val ir = EditText(this).apply { hint = "새 지점 이름"; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
            body.addView(ir, lp(4))
            danchu("지점 넣기 (지금 지점 바로 뒤에)") {
                val s = k.addSpot(spot(), ir.text.toString().trim()); k.syncMove(); curId = s.id
                malhagi(k.spotFull(s) + "을 넣었습니다. 지점은 모두 ${k.spots.size}곳입니다."); bakkwim(); draw()
            }
        }
        walkSection(k)
    }

    internal var jijeomGochiPyeol = false   // 261201 지점 한 화면의 순서·지우기는 펼쳐야 나옴
    internal fun spotHwamyeon(id: String) {
        val k = kos ?: return kosEopseum()
        val s = k.spot(id) ?: return kosEopseum()
        curId = s.id
        val ro = k.isGyobon
        val t0 = geul(k.spotFull(s), jemok = true)
        geul("어디서부터: " + k.spotFrom(s))
        geul("어디까지: " + s.s("to").trim().ifEmpty { "아직 적지 않음 (아래 어디까지 칸에 적으십시오)" })
        val sigan = geul("시간: " + k.spotMinTxt(s))
        allimJul()
        k.spotPrev(s)?.let { p -> danchu("앞 지점 — " + k.spotFull(p)) { olgim(p.id) } }   // 261201 단추 자리: 옮기기를 맨 앞으로
        k.spotNext(s)?.let { n -> danchu("다음 지점 — " + k.spotFull(n)) { olgim(n.id) } }
        geul("경계와 시간", jemok = true)
        if (s.kind.isEmpty()) kan("지점 이름", s.name, yeoreo = false) { s.name = it }.isEnabled = !ro
        kan(k.spotToName(s), s.s("to")) { s.d.put("to", it) }.isEnabled = !ro
        kan("이동 시간(분) — " + (if (s.kind == "open") "첫 만남 자리에서 오프닝 자리까지" else "앞 지점을 떠나 여기까지"), (s.n("walkIn") ?: 0.0).toInt().toString(), susja = true) {
            s.d.put("walkIn", maxOf(0, it.toIntOrNull() ?: 0)); k.syncMove(); sigan.text = "시간: " + k.spotMinTxt(s)
        }.isEnabled = !ro
        kan("정지 현장영상해설 시간(분)" + (if (s.kind.isEmpty()) "" else " — 0이면 대본 읽는 시간으로 셉니다"), (s.n("stay") ?: 0.0).toInt().toString(), susja = true) {
            s.d.put("stay", maxOf(0, it.toIntOrNull() ?: 0)); sigan.text = "시간: " + k.spotMinTxt(s)
        }.isEnabled = !ro
        geul("현장 자료", jemok = true)
        kan("이동 구간 안내 (계단·경사·점자블록·엘리베이터)", s.s("access")) { s.d.put("access", it) }.isEnabled = !ro
        kan("만져 볼 수 있는 것", s.s("touch")) { s.d.put("touch", it) }.isEnabled = !ro
        kan("조심할 것 · 화장실 · 쉼터", s.s("safe")) { s.d.put("safe", it) }.isEnabled = !ro
        kan("현장영상해설사 위치·현장영상해설 순서 (8번)", s.s("gpos")) { s.d.put("gpos", it) }.isEnabled = !ro
        if (!ro) goreugiSection(s)
        geul(if (s.kind == "open") "오프닝 지점 대본" else if (s.kind == "close") "클로징 지점 대본" else "이 지점 현장영상해설 글 (대본)", jemok = true)
        var fb: TextView? = null
        fun fbMal(t: String) = Wonchik.textFb(k, t, if (s.kind.isEmpty()) (s.n("stay") ?: 0.0) else 0.0, s.kind.isEmpty())
        val daebon = kan("대본", k.spotText(s)) { k.setSpotText(s, it); fb?.text = fbMal(it) }
        daebon.minLines = 6; daebon.isEnabled = !ro
        fb = geul(fbMal(k.spotText(s)), jakge = true)
        if (!ro) {
            malDaebon140(k, s)
            gyuchik150(k, s)   // 1.5.0 말로 지점 채우기·메모 정리·규칙으로 고치기
            dirSection(k, s, daebon)
        }
        if (s.kind.isEmpty() && (Wonchik.isTheme(k) || s.d.optJSONObject("tt") != null)) ttSection(s, ro)
        geul("사진 ${s.shots.length()}장", jemok = true)
        if (s.shots.length() == 0) geul("아직 사진이 없습니다. 답사 탭에서 찍으십시오.")
        val shots = (0 until s.shots.length()).mapNotNull { s.shots.optJSONObject(it) }
        jangMok("sj", shots.withIndex().toList()) { (i, o) -> sajinJul(k.id, i + 1, o).apply { setOnClickListener { go(Hw.Sajin(s.id, i)) } } }
        geul("현장 메모", jemok = true)
        danchu("담긴 메모 ${s.d.optJSONArray("memos")?.length() ?: 0}개 보기와 듣기") { jang.remove("mm"); go(Hw.Memos(s.id)) }
        danchu("지금 저장") { save(false) }
        danchu("웹에서 이 지점 이어서 고치기 (컴퓨터로)") { webIeoseo(k, s.id) }
        if (s.kind.isEmpty() && !ro) danchu("이 지점 고치기 (순서·지우기) — " + if (jijeomGochiPyeol) "접기" else "펼치기") { jijeomGochiPyeol = !jijeomGochiPyeol; draw() }
        if (s.kind.isEmpty() && !ro && jijeomGochiPyeol) {
            danchu("이 지점을 한 칸 앞으로") { if (k.moveSpot(s, -1)) { bakkwim(); malhagi(k.spotFull(s) + "이 되었습니다."); draw() } }
            danchu("이 지점을 한 칸 뒤로") { if (k.moveSpot(s, 1)) { bakkwim(); malhagi(k.spotFull(s) + "이 되었습니다."); draw() } }
        }
        if (s.kind.isEmpty() && !ro && jijeomGochiPyeol) {
            danchu("이 지점 지우기") {
                mutgi(s.name + "을(를) 지울까요? 담은 사진 기록도 함께 지워집니다.", "지우기") {
                    val pv = k.spotPrev(s); deleteSpot(s)
                    val st = stacks[tab]; if (pv != null) st[st.size - 1] = Hw.Spot(pv.id) else st.removeAt(st.size - 1)
                    draw()
                }
            }
        }
        t0.tag = "meori"
    }
    internal fun olgim(id: String) {
        save(true)
        val st = stacks[tab]; st[st.size - 1] = Hw.Spot(id); curId = id; jang.remove("sj"); jang.remove("bh")
        kos?.let { k -> k.spot(id)?.let { malhagi(k.spotFull(it) + "입니다.") } }
        draw(); scroll.scrollTo(0, 0); cheotJul(body.findViewWithTag<View>("meori"))
    }
    internal fun sajinJul(kosId: String, beon: Int, o: JSONObject): View {
        val f = o.geul("f"); val dir = o.geul("dir")
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL; setPadding(dp(12), dp(8), dp(12), dp(8)); background = kadeuBg()
            isFocusable = true; isClickable = true; contentDescription = "${beon}번째 사진" + (if (dir.isEmpty()) "" else ", $dir") + (if (f.isEmpty()) " (아직 못 올림)" else "") + ". 두드리면 크게 보기·지우기·다시 찍기"
        }
        val iv = ImageView(this).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO; scaleType = ImageView.ScaleType.CENTER_CROP }
        row.addView(iv, LinearLayout.LayoutParams(dp(88), dp(66)))
        row.addView(TextView(this).apply { text = row.contentDescription; setPadding(dp(12), 0, 0, 0); setTextColor(Saek.geulja(this@TourActivity)); importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO })
        body.addView(row, lp(6))
        if (f.isNotEmpty()) pool.execute {
            try {
                val u = Api.fileUrl("photo", kosId, f, Api.needTicket())
                val bm = URL(u).openStream().use { BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = 4 }) }
                main.post { iv.setImageBitmap(bm) }
            } catch (e: Exception) { }
        }
        return row
    }

    // ── 답사 ──
    /** 261201 새방클(이사장님 지시) 단추 자리: 지금 할 일이 맨 앞 — 지점 이름 → 앞·다음 지점 → 사진 찍기 → 경계 적기 → 현장 메모 → 담긴 사진 → (펼치기) 새 지점 넣기 */
    internal var saeJijeomPyeol = false
    internal fun dapsa() {
        gyeonggye(); allimJul()
        val k = kos ?: return kosEopseum()
        val s = spot() ?: return kosEopseum()
        val t0 = geul(k.spotFull(s), jemok = true); t0.tag = "meori"
        geul("어디서부터: " + k.spotFrom(s))
        geul("사진 ${s.shots.length()}장" + if (s.lat != null) ", 자리 적힘" else ", 자리 아직 없음")
        k.spotPrev(s)?.let { p -> danchu("앞 지점 — " + k.spotFull(p)) { curId = p.id; draw(); cheotJul(body.findViewWithTag<View>("meori")) } }
        k.spotNext(s)?.let { n -> danchu("다음 지점 보기 — " + k.spotFull(n) + " (경계는 적지 않음)") { curId = n.id; draw(); cheotJul(body.findViewWithTag<View>("meori")) } }
        if (!k.isGyobon) {
            geul("사진 찍기 — 시계 방향으로 네 쪽", jemok = true)
            geul("정지 현장영상해설 자리에 서서 참여자가 바라볼 쪽을 12시로 두고 찍으십시오. 첫 사진을 찍을 때 이 지점의 자리가 적히고, 앞 지점에서 걸어온 거리로 이동 시간을 잡습니다.", jakge = true)
            val jjigeun = (0 until s.shots.length()).map { s.shots.optJSONObject(it)?.geul("dir") ?: "" }.toSet()
            NE.forEach { b -> danchu(b + " 사진 찍기" + if (jjigeun.contains(b)) " (찍음)" else "", keun = b == sajinBang) { kamera(b) } }
            val nameun = NE.filter { !jjigeun.contains(it) }
            geul(if (nameun.isEmpty()) "네 방향을 다 담았습니다. 다음 지점으로 옮기셔도 됩니다." else "아직 담지 않은 방향: " + nameun.joinToString(", "))
            bangeumSajin(k)
            kamera120(k)
            danchu130(k)
            geul("경계 적기", jemok = true)
            val nx = k.spotNext(s)
            if (nx != null) danchu("여기서부터 " + k.spotFull(nx) + " 시작", keun = true) { boundGo(); jaegiGyeonggye() }
            else geul("클로징 지점이 마지막입니다. 해산하는 자리를 아래 어디까지 칸에 적으십시오.")
            kan(k.spotLab(s) + " " + k.spotToName(s), s.s("to")) { s.d.put("to", it) }
            memoSection(k, s)
            geul("담긴 사진 보기 — ${s.shots.length()}장 (두드리면 크게 보기·지우기·다시 찍기)", jemok = true)
            val shots = (0 until s.shots.length()).mapNotNull { s.shots.optJSONObject(it) }
            jangMok("dsj", shots.withIndex().toList()) { (i, o) -> sajinJul(k.id, i + 1, o).apply { setOnClickListener { go(Hw.Sajin(s.id, i)) } } }
            danchu("새 지점 넣기 — " + if (saeJijeomPyeol) "접기" else "펼치기") { saeJijeomPyeol = !saeJijeomPyeol; draw() }
            if (saeJijeomPyeol) {
                val ir = EditText(this).apply { hint = "새 지점 이름 (없어도 됩니다)"; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
                body.addView(ir, lp(4))
                danchu("여기서부터 새 지점 시작 (" + (if (s.kind == "close") "클로징 지점 바로 앞에" else k.spotLab(s) + " 바로 뒤에") + " 넣기)") { addHere(ir.text.toString().trim()); saeJijeomPyeol = false; jaegiGyeonggye() }
            }
        }
    }
    internal fun nowIso(): String = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date())
    internal fun r6(x: Double) = Math.round(x * 1e6) / 1e6
    internal fun boundGo() {
        val k = kos ?: return; val c = spot() ?: return
        val nx = k.spotNext(c) ?: run { malhagi("클로징 지점이 마지막입니다. 클로징 지점의 어디까지 칸에 해산하는 자리를 적어 주십시오."); return }
        markBound(c, nx); curId = nx.id
        malhagi("여기서부터 " + k.spotFull(nx) + "입니다. " + k.spotFull(c) + "은 여기까지입니다." +
            (if (c.s("to").isBlank()) " " + k.spotLab(c) + "의 어디까지 칸에 이 자리를 적어 두십시오." else "") +
            (if (nx.kind == "close") " 해산하는 자리에서 클로징을 마치십시오." else " 정지 현장영상해설 자리에 서시면 사진 찍기를 누르십시오."))
        bakkwim(); draw(); cheotJul(body.findViewWithTag<View>("meori"))
    }
    internal fun addHere(name: String) {
        val k = kos ?: return
        val s = k.addSpot(spot(), name); val pv = k.spotPrev(s)
        markBound(pv, s); k.syncMove(); curId = s.id
        malhagi("여기서부터 " + k.spotFull(s) + "입니다. " + (if (pv != null) k.spotLab(pv) + "은 여기까지입니다. " else "") + "지점은 모두 ${k.spots.size}곳입니다." +
            (if (name.isEmpty()) " 이름은 지점 탭에서 적으십시오." else ""))
        bakkwim(); draw(); cheotJul(body.findViewWithTag<View>("meori"))
    }
    internal fun markBound(p: Spot?, q: Spot?) {
        val at = nowIso()
        p?.d?.put("endAt", at); q?.d?.put("startAt", at)
        jari { l -> if (l != null) { val pos = JSONObject().put("lat", r6(l.latitude)).put("lng", r6(l.longitude)).put("at", at); p?.d?.put("endPos", pos); q?.d?.put("startPos", JSONObject(pos.toString())); bakkwim() } }
    }

    // ── 자리(위치) ──
    internal var jariGidarim: ((Location?) -> Unit)? = null
    @Suppress("DEPRECATION")
    internal fun jari(kkeut: (Location?) -> Unit) {
        if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
            jariGidarim = kkeut; requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), HEORAK_JARI); return
        }
        val lm = getSystemService(LOCATION_SERVICE) as LocationManager
        val pr = if (lm.isProviderEnabled(LocationManager.GPS_PROVIDER)) LocationManager.GPS_PROVIDER else LocationManager.NETWORK_PROVIDER
        var kkeutnam = false
        val han: (Location?) -> Unit = { l -> if (!kkeutnam) { kkeutnam = true; main.post { kkeut(l) } } }
        try {
            if (Build.VERSION.SDK_INT >= 30) lm.getCurrentLocation(pr, null, mainExecutor) { han(it) }
            else lm.requestSingleUpdate(pr, { l: Location -> han(l) }, Looper.getMainLooper())
            main.postDelayed({ han(try { lm.getLastKnownLocation(pr) } catch (e: SecurityException) { null }) }, 12000)
        } catch (e: SecurityException) { han(null) } catch (e: Exception) { han(null) }
    }
    internal fun spotPosHere(s: Spot, l: Location?) {
        val k = kos ?: return
        if (l == null || s.lat != null) return
        s.d.put("lat", r6(l.latitude)).put("lng", r6(l.longitude))
        val p = k.spotPrev(s)
        metersBetween(k.posOf(p), k.posOf(s))?.let { m ->
            val w = k.walkMinutes(m); s.d.put("distIn", m).put("walkIn", w); k.syncMove()
            malhagi(k.spotLab(p) + "에서 ${m.toInt()}미터 걸어오셨습니다. " + k.spotLab(s) + "의 이동 시간을 ${w}분으로 잡았습니다.")
        }
        bakkwim()
    }

    // ── 사진 ──
    internal fun kamera(b: String) {
        sajinBang = b
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) { requestPermissions(arrayOf(Manifest.permission.CAMERA), HEORAK_KAMERA); return }
        try {
            val dir = File(cacheDir, "sajin").apply { mkdirs() }
            val f = File(dir, "jjikgi.jpg"); if (f.exists()) f.delete()
            sajinFile = f
            val u = FileProvider.getUriForFile(this, "$packageName.sajin", f)
            val i = Intent(MediaStore.ACTION_IMAGE_CAPTURE).putExtra(MediaStore.EXTRA_OUTPUT, u).addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            startActivityForResult(i, SAJIN)
        } catch (e: Exception) { malhagi("카메라를 열지 못했습니다.") }
    }
    /** 1.3.0 — 음량 단추·이어폰 단추로 답사 */
    override fun onKeyDown(code: Int, ev: android.view.KeyEvent): Boolean {
        if (ev.repeatCount == 0 && danchuKey(code)) return true
        if (ev.repeatCount > 0 && danchuOn && tab == 1 && (code == android.view.KeyEvent.KEYCODE_VOLUME_UP || code == android.view.KeyEvent.KEYCODE_VOLUME_DOWN)) return true
        return super.onKeyDown(code, ev)
    }
    override fun onRequestPermissionsResult(rq: Int, p: Array<out String>, g: IntArray) {
        super.onRequestPermissionsResult(rq, p, g)
        val ok = g.isNotEmpty() && g[0] == PackageManager.PERMISSION_GRANTED
        when (rq) {
            HEORAK_KAMERA -> if (ok) kamera(sajinBang) else malhagi("카메라를 허락하지 않으셔서 사진을 찍을 수 없습니다.")
            HEORAK_JARI -> { val k = jariGidarim; jariGidarim = null; if (ok && k != null) jari(k) else k?.invoke(null) }
            HEORAK_GEOLEUM -> if (ok) spot()?.let { jaegiSijak(it) } else malhagi("신체 활동을 허락하지 않으셔서 걸음을 셀 수 없습니다.")
            HEORAK_MIC -> { val k = micGidarim; micGidarim = null; if (ok) k?.invoke() else malhagi("마이크를 허락하지 않으셔서 녹음할 수 없습니다. 폰 설정의 투어스튜디오에서 마이크를 켜 주십시오.") }
        }
    }
    @Deprecated("사진 받기")
    override fun onActivityResult(rq: Int, rs: Int, data: Intent?) {
        super.onActivityResult(rq, rs, data)
        if (rq == SAJIN_GAJYEO) { if (rs == RESULT_OK) sajinGajyeoBatgi(data) else malhagi("사진을 고르지 않았습니다."); return }
        if (rq != SAJIN) return
        val f = sajinFile
        if (rs != RESULT_OK || f == null || !f.exists() || f.length() < 1000) { malhagi("사진을 찍지 않았습니다."); return }
        if (kos == null || spot() == null) return
        val dir = sajinBang
        pool.execute {
            val bm = bitmapBaro(f)
            main.post { if (bm == null) malhagi("사진을 읽지 못했습니다.") else sajinOllim(bm, dir, JSONObject()) }
        }
    }
    /** 긴 쪽을 1600점으로 줄이고 바로 세움 — (jpg, 가로, 세로) */
    internal fun jureugi(f: File): Triple<ByteArray, Int, Int>? = try {
        val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(f.path, o)
        var smp = 1; while (maxOf(o.outWidth, o.outHeight) / (smp * 2) >= 1600) smp *= 2
        var bm: Bitmap = BitmapFactory.decodeFile(f.path, BitmapFactory.Options().apply { inSampleSize = smp })
        val rot = when (ExifInterface(f.path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
            ExifInterface.ORIENTATION_ROTATE_90 -> 90f; ExifInterface.ORIENTATION_ROTATE_180 -> 180f; ExifInterface.ORIENTATION_ROTATE_270 -> 270f; else -> 0f
        }
        val m = maxOf(bm.width, bm.height)
        val r = if (m > 1600) 1600f / m else 1f
        if (rot != 0f || r < 1f) {
            val mx = Matrix().apply { postScale(r, r); postRotate(rot) }
            bm = Bitmap.createBitmap(bm, 0, 0, bm.width, bm.height, mx, true)
        }
        val out = ByteArrayOutputStream(); bm.compress(Bitmap.CompressFormat.JPEG, 82, out)
        Triple(out.toByteArray(), bm.width, bm.height)
    } catch (e: Exception) { null }

    // ── 현장영상해설 ──
    internal fun haeseol() {
        allimJul()
        danchu("협회 승인본 현장영상해설 화면") { s12.finals = null; go(Hw.Finals(true)) }
        val k = kos ?: return kosEopseum()
        val s = spot() ?: return kosEopseum()
        val t0 = geul(k.spotFull(s), jemok = true); t0.tag = "meori"
        geul("어디서부터: " + k.spotFrom(s))
        geul("어디까지: " + s.s("to").ifEmpty { "적지 않음" })
        geul("시간: " + k.spotMinTxt(s))
        if (s.s("gpos").isNotEmpty()) geul("현장영상해설사 위치: " + s.s("gpos"))
        if (s.s("access").isNotEmpty()) geul("이동 구간 안내: " + s.s("access"))
        if (s.s("safe").isNotEmpty()) geul("조심할 것: " + s.s("safe"))
        geul("대본", jemok = true)
        val t = k.spotText(s)
        geul(t.ifEmpty { "대본이 아직 없습니다." }).apply { setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f); setTextIsSelectable(true) }
        if (t.isNotEmpty()) {
            danchu("폰 목소리로 듣기 (연습용)") { if (ttsOk) kr.or.ada.app.SoriJurim.malhagi(tts, t, "daebon") else malhagi("폰 목소리를 쓸 수 없습니다.") }
            danchu("멈추기") { tts?.stop() }
        }
        yeonseupSection(k, s)
        k.spotNext(s)?.let { n -> danchu("다음 지점 — " + k.spotFull(n), keun = true) { tts?.stop(); curId = n.id; draw(); cheotJul(body.findViewWithTag<View>("meori")) } }
        k.spotPrev(s)?.let { p -> danchu("앞 지점 — " + k.spotFull(p)) { tts?.stop(); curId = p.id; draw(); cheotJul(body.findViewWithTag<View>("meori")) } }
        geul("지점 차례", jemok = true)
        jangMok("hs", k.allSpots) { x ->
            danchu(k.spotFull(x) + ", " + k.spotMinTxt(x) + if (x.id == s.id) " (지금)" else "") { tts?.stop(); curId = x.id; draw(); cheotJul(body.findViewWithTag<View>("meori")) }
        }
    }

    // ── 설정 ──
    internal fun seoljeong() {
        geul("설정", jemok = true)
        danchu("새로고침") {
            loadCourses { kos?.id?.let { openKos(it) }; malhagi("새로 받았습니다. 코스 ${courses.size}개입니다.") }
        }
        danchu(Ollim.seoljeongMal(this)) { Ollim.seoljeongNureum(this) }
        danchu("알림장 다시 보기 — 이번 판 인사와 바뀐 것 듣기") { kr.or.ada.app.Allimjang.dasiBogi(this) }   // 261216-AJ1 알림장 다시 보기(새방클)
        if (Ollim.allim.isNotEmpty()) geul(Ollim.allim, jakge = true)
        danchu(if (malsori) "앱 안내 말소리 — 켜짐. 누르면 끕니다" else "앱 안내 말소리 — 꺼짐. 누르면 켭니다") {
            sp.edit().putBoolean("malsori", !malsori).apply(); draw(); scroll.announceForAccessibility(if (malsori) "앱 안내 말소리를 켰습니다." else "앱 안내 말소리를 껐습니다.")
        }
        if (kos != null) danchu("폰에 남은 것 올리기") { draftOllim() }
        danchu("폰에 남은 시나리오 모두 올리기") { modeuOllim() }   // 261216-T15 폰에 남은 시나리오 모두 올리기(새방클, 이사장님 승인 「1」)
        val ds = Daegi.su(this)
        danchu(if (ds > 0) "못 올린 것 ${ds}개 — 지금 올리기" else "못 올린 것이 없습니다 — 살펴보기") { daegiOllim(false) }
        allimJul()
        danchu("기능 찾기") { go(Hw.Gineung) }
        danchu("점검 (카메라·위치·마이크·나스)") { s12.diag = null; go(Hw.Diag) }
        geul("도움말 찾기", jemok = true)
        val q = EditText(this).apply { hint = "찾을 낱말 (예: 경계, 사진, 저장)"; setText(doumQ); background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
        body.addView(q, lp(4))
        danchu("찾기") { doumQ = q.text.toString().trim(); jang.remove("dm"); draw(); cheotJul(jangCheotJari["dm"]) }
        val L = DOUM.withIndex().filter { doumQ.isEmpty() || (it.value.first + it.value.second).contains(doumQ) }
        if (L.isEmpty()) geul("찾지 못했습니다. 다른 낱말로 찾아 보십시오.")
        jangMok("dm", L) { x -> danchu(x.value.first) { go(Hw.Doum(x.index)) } }
        geul("이 앱", jemok = true)
        val nm = me?.geul("name") ?: ""
        geul(if (nm.isEmpty()) "들어온 사람 없음" else "$nm 님이 들어와 있습니다" + if (me?.geul("role") == "master") " (최고관리자)" else "")
        // 1.4.3 (261123 새방클, 이사장님 승인 「1」) 웹 주소를 글로 보이고 복사할 수 있게
        geul("웹 투어스튜디오 주소: $WEB_JUSO").setTextIsSelectable(true)
        danchu("웹 투어스튜디오 열기") { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(WEB_JUSO))) }
        danchu("웹 주소 복사") {
            (getSystemService(android.content.Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager).setPrimaryClip(android.content.ClipData.newPlainText("웹 투어스튜디오 주소", WEB_JUSO))
            malhagi("웹 투어스튜디오 주소를 복사했습니다. 컴퓨터로 보내 여실 수 있습니다.")
        }
        danchu("무엇이 바뀌었나") { go(Hw.Bakkwin) }
        geul(PAN_IREUM, jakge = true)
        danchu("나가기") { naga("나갔습니다.") }
        // 261230-T16 내 자료 받기와 탈퇴(앱 안 계정 지우기 — 애플·구글 요구, 서버 talt·nae_jaryo)(새방클, 이사장님 지시 261229 「계획한 대로 모두 수정해」)
        if (nm.isNotEmpty() && me?.geul("role") != "master") {
            geul("내 자료 받기와 탈퇴", jemok = true)
            val tmal = TextView(this).apply { setTextColor(Saek.geulja(this@TourActivity)) }
            danchu("내 자료 받기 (코스·사진·소리를 한 묶음으로)") {
                tmal.text = "내 자료를 묶고 있습니다. 코스가 많으면 조금 걸립니다."; malhagi(tmal.text.toString())
                pool.execute {
                    val j = Api.call("nae_jaryo", JSONObject(), 120000)
                    main.post {
                        if (!Api.ok(j)) { tmal.text = Api.err(j); malhagi(tmal.text.toString()); return@post }
                        tmal.text = (if (j.geul("mal").isEmpty()) "묶었습니다." else j.geul("mal")) + " 받기 화면을 엽니다."
                        malhagi(tmal.text.toString())
                        try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://lvd.ada.or.kr/lvdts/" + j.geul("url")))) } catch (_: Exception) { }
                    }
                }
            }
            val tpw = EditText(this).apply { hint = "탈퇴하려면 비밀번호"; inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
            val thw = EditText(this).apply { hint = "확인 칸에 「지웁니다」라고 넣기"; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
            body.addView(tpw, lp(6)); body.addView(thw, lp(6))
            danchu("탈퇴하기 — 계정과 자료를 모두 지웁니다") {
                val pw = tpw.text.toString()
                if (pw.isEmpty()) { tmal.text = "비밀번호를 넣어 주십시오."; malhagi(tmal.text.toString()); return@danchu }
                if (thw.text.toString().trim() != "지웁니다") { tmal.text = "확인 칸에 「지웁니다」라고 넣어 주십시오."; malhagi(tmal.text.toString()); return@danchu }
                pool.execute {
                    val j = Api.call("talt", JSONObject().put("pw", pw).put("hwagin", "지웁니다"))
                    main.post {
                        tpw.setText("")
                        if (Api.ok(j)) naga(if (j.geul("mal").isEmpty()) "계정과 자료를 모두 지웠습니다." else j.geul("mal"))
                        else { tmal.text = Api.err(j); malhagi(tmal.text.toString()) }
                    }
                }
            }
            body.addView(tmal, lp(8))
        }
        body.addView(LogoView(this), LinearLayout.LayoutParams(dp(120), ViewGroup.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(16); gravity = Gravity.CENTER_HORIZONTAL })
    }
    internal var doumQ = ""
    internal fun doum(i: Int) { val d = DOUM.getOrNull(i) ?: return; geul(d.first, jemok = true); geul(d.second) }
    internal fun bakkwin() {
        geul("무엇이 바뀌었나", jemok = true)
        geul("1.8.0판 (빌드 261231-T17, 2026-12-31)", jemok = true)
        listOf(
            "가입과 들어오기를 협회 홈페이지 하나로 합쳤습니다(이사장님 지시). 홈페이지 회원 아이디나 휴대전화 번호와 홈페이지 비밀번호로 들어옵니다.",
            "들어오기 화면에 홈페이지 회원가입, 아이디 찾기, 비밀번호 찾기를 두었습니다. 누르면 인터넷 창에 홈페이지 화면이 열립니다.",
            "비밀번호 바꾸기는 홈페이지 내 정보에서 합니다.",
            "설정 탭에 내 자료 받기와 탈퇴를 더했습니다.",
        ).forEach { geul(it) }
        geul("1.5.0판 (빌드 261204-T12, 2026-12-04)", jemok = true)
        listOf(
            "말로 지점 채우기: 말로 대본 쓰기의 넣을 칸 「저절로 나누기」로 말하면 문장마다 알맞은 칸으로 나누어 먼저 알리고, 붙이기로 붙임. 칸 이름을 말하면 그 칸으로.",
            "메모 정리하기: 받아쓴 현장 메모의 군말을 빼고 문장을 나눈 뒤 칸 나누기로.",
            "규칙으로 고치기: 왼쪽·오른쪽을 9시·3시 방향으로, 더듬어를 만져로, 말로 적은 시계 숫자를 숫자로. 이쪽·저쪽·분면은 알림만.",
            "모두 토큰(유료 AI) 없이 폰 안에서 합니다. 도움말 세 가지를 더했습니다."
        ).forEach { geul(it) }
        geul("1.4.3판 (빌드 261123-T9, 2026-11-23)", jemok = true)
        listOf(
            "아래 탭이 폰 맨 아래 내비게이션 바에 가려 눌리지 않던 것을 고쳤습니다. 화면 맨 위도 상태 표시줄에 가리지 않습니다.",
            "글 칸을 누르면 자판이 올라와도 그 칸이 자판 위로 올라와 보입니다. 자판이 떠 있는 동안은 아래 탭이 잠시 숨고, 자판이 내려가면 다시 나옵니다.",
            "담긴 메모마다 이 메모 고치기와 이 메모 복사가 생겼습니다. 메모 글을 길게 눌러 골라 복사할 수도 있습니다. 고친 메모는 웹에도 그대로 보입니다.",
            "설정에 웹 투어스튜디오 주소가 글로 보이고, 웹 주소 복사 단추가 생겼습니다.",
            "코스 정보와 지점 한 화면에 웹에서 이어서 고치기가 생겼습니다. 누르면 웹 투어스튜디오에서 그 코스, 그 지점이 바로 열립니다. 주소를 복사해 컴퓨터로 보낼 수도 있습니다.",
            "웹과 앱에서 같은 코스를 함께 고치다 저장이 겹쳐도, 이제는 통째로 덮지 않고 합칩니다. 다른 곳에서 고친 칸은 그대로 살리고, 같은 칸을 양쪽에서 고쳤을 때만 지금 것으로 맞춥니다.",
            "앱으로 돌아오면, 폰에 아직 올리지 않은 것이 없을 때 웹에서 고친 최신 코스를 저절로 받아 옵니다."
        ).forEach { geul(it) }
        geul("1.4.2판 (빌드 261120-T8, 2026-11-20)", jemok = true)
        listOf(
            "장소 지식 들이기: 오시는 길(가까운 지하철역·버스터미널·주차장을 기준 자리에서 시계 방향과 거리로)을 지도로 어림해 채웁니다. 장소 이름으로 관람 안내를 못 찾으면 띄어 쓴 이름으로 한 번 더 찾습니다(예: 명성황후생가 → 명성황후 생가).",
            "고르기로 채우기: 지점 한 화면의 현장 자료 아래에서 방향·계단 칸 수·경사·손잡이·바닥·턱·점자블록을 고르면 문장을 만들어 이동 구간 안내나 조심할 것 칸에 붙입니다. 손으로 치는 글을 줄이려는 기능입니다."
        ).forEach { geul(it) }
        geul("1.4.1판 (빌드 261119-T7, 2026-11-19)", jemok = true)
        listOf(
            "장소 자리 찾기: 장소 칸에 주소와 이름이 함께 적혀 있으면 지도에서 자리를 찾지 못하던 것을 고쳤습니다. 낱말을 덜어 가며 몇 번 더 찾고, 그래도 없으면 코스 이름으로 찾습니다.",
            "아이폰과 안드로이드의 판 번호를 1.4.1로 맞췄습니다."
        ).forEach { geul(it) }
        geul("1.4.0판 (빌드 261018-T6, 2026-10-18)", jemok = true)
        listOf(
            "말로 대본 쓰기: 지점 한 화면에서 말하는 대로 글이 되어 고른 칸 끝에 붙음. 마침표·쉼표·물음표·느낌표·줄 바꿔는 말로, 열두 시 방향은 12시 방향으로 적음. 아이폰 1.4.0판과 같습니다.",
            "이어폰 단추 한 번 누름을 현장 메모 녹음과 대본 받아쓰기 가운데에서 고름.",
            "받아쓰는 글은 30초마다 폰에 남겨, 앱이 꺼져도 끊긴 글을 넣을 수 있음.",
            "도움말 한 가지를 더했습니다."
        ).forEach { geul(it) }
        geul("1.3.0판 (빌드 261018-T5, 2026-10-18)", jemok = true)
        listOf(
            "웹과 같게 맞춘 1.2.0판 위에, 앱만 할 수 있는 것을 더하기 시작했습니다(이사장님 승인). 아이폰 1.3.0판과 같습니다.",
            "화면 안 보고 답사하기: 이어폰 단추 한 번은 현장 메모 녹음, 두 번은 사진, 세 번은 이동 구간 재기. 답사 탭에서는 음량 단추로도.",
            "걸으며 저절로 재기: 걸음 수, 꺾은 방향(시계 방향), 계단 칸 수, 오르막과 내리막을 재어 이동 구간 안내 초안을 씀.",
            "판 기록: 들어오면 이 폰의 판과 지난 오류를 협회에 알리고, 최고관리자는 누가 어떤 판을 쓰는지 봄.",
            "도움말 세 가지를 더했습니다."
        ).forEach { geul(it) }
        geul("1.2.0판 (빌드 261017-T4, 2026-10-17)", jemok = true)
        listOf(
            "웹 투어스튜디오에 있는 기능을 앱에도 모두 넣었습니다(이사장님 지시). 아이폰 1.2.0판과 같습니다.",
            "들어오기: 가입 신청, 비밀번호 바꾸기(처음 들어오면 먼저).",
            "코스: 다음 할 일, 씨앗 코스, 장소 지식 들이기, 우리가 확인한 것, 장소 평면도, 코스 목록의 승인 상태.",
            "대본: 대본 살펴보기·원칙 16개 점검표(웹 4단계와 같은 잣대), 칠 때마다 알려 주는 한 줄, 방향 도우미 스무 낱말과 붙일 칸 고르기, 테마투어 느낌 칸.",
            "지점: 걷는 시간 어림, 답사 지도, 용어 뜻 찾기와 우리 용어 사전.",
            "내보내기: 대본집·점자 대본·참가자 안내문·운영표·지도 자료를 폰에 받아 보내기, 통째로 내려받기, 참가자 안내문 소리 판, 지도 앱에 올리기, 협회 최종 승인 요청과 전송 완료 알림.",
            "현장: 협회 승인본 현장영상해설 화면(시간 재기, 화면 안 꺼지게, 읽어 주기, 따라가기, 통신 끊겨도 열림).",
            "답사: 몸을 돌리면 저절로 찍기, 담는 모양, 사진 밝기·또렷함 알림, 담을 때 소리, 폰 사진 넣기, 코스 벗어남 알림, 사진 방향 고치기·폰에 저장·다른 지점으로 옮기기.",
            "최고관리자: 알림, 누구의 자리, 가입 신청 함, 명부, 반, 수업 진행판, 수업 채점표, 협회 승인 보관소, 봐 달라는 코스, 클에게 대본 맡기기.",
            "점검과 기능 찾기, 도움말 스물여섯 가지를 더했습니다."
        ).forEach { geul(it) }
        geul("1.1.0판 (빌드 261017-T3, 2026-10-17)", jemok = true)
        listOf(
            "웹 투어스튜디오에 있는데 앱에 없던 것 가운데 현장에 꼭 필요한 열네 가지를 넣었습니다(이사장님 승인). 아이폰 1.1.0판과 같습니다.",
            "사진: 방금 찍은 사진과 담긴 사진을 크게 보기, 지우기, 같은 방향 다시 찍기.",
            "지점: 이 지점 지우기.",
            "현장 메모: 말로 적기(녹음과 받아쓰기), 글로 적기, 담긴 메모 보기와 듣기.",
            "연습: 지점별 읽으며 녹음, 걸린 시간·빠르기·시각 전제 표현 되돌아보기, 연습 녹음 듣기. 녹음은 mp3로 올립니다.",
            "못 올린 사진과 소리를 폰에 남겨 두었다가 다시 올리기.",
            "코스: 관리자에게 봐 달라고 알리기, 판 되돌리기, 이 코스 지우기, 휴지통에서 되살리기, 분야·지역·참가 인원·현장영상해설사 수.",
            "도움말 열세 가지를 더했습니다."
        ).forEach { geul(it) }
        geul("1.0.1판 (빌드 261014-T2, 2026-10-14)", jemok = true)
        listOf(
            "사진을 올린 뒤 안내를 시계 방향으로 바로잡았습니다. 몸을 시계 방향으로 돌리신 뒤 찍으십시오(이사장님 승인).",
            "방향 도우미처럼 네 개씩 보이는 목록의 더 보기와 이전 보기를 「넷」으로 바로잡았습니다.",
            "원칙 16개 점검의 마침 안내를 「점검표에서 확인하십시오」로 바로잡았습니다(이사장님 승인)."
        ).forEach { geul(it) }
        geul("1.0.0판 (빌드 261012-T1, 2026-10-12)", jemok = true)
        listOf(
            "웹 투어스튜디오 1.12판을 안드로이드 앱으로 처음 지었습니다(이사장님 승인). 아이폰 1.0.0판과 같습니다.",
            "탭 다섯: 코스, 답사, 지점, 현장영상해설, 설정.",
            "지점은 어디서부터 어디까지로 정합니다. 오프닝 지점과 클로징 지점도 지점이고, 지점 사이의 이동은 다음 지점의 몫입니다.",
            "답사: 여기서부터 다음 지점 시작, 여기서부터 새 지점 시작, 시계 방향 네 쪽 사진.",
            "지점 한 화면, 방향 도우미, 원칙 16개 점검(작성원칙 통합본), 협회 승인 요청, 저절로 저장과 폰에 남겨 두기.",
            "앱 안의 말은 모두 현장영상해설과 현장영상해설사로 맞췄습니다."
        ).forEach { geul(it) }
    }

    // ================= 1.1.0판 (261017-T3) — 웹에 있던 것을 앱에도 (아이폰 Sae110Views·TourStore 와 같음) =================
    /** 하나 고르기 — 번호 목록 대화창 */
    internal fun goreugi(jemok: String, mok: List<String>, kkeut: (String) -> Unit) {
        AlertDialog.Builder(this).setTitle(jemok + " 고르기")
            .setItems(mok.map { it.ifEmpty { "고르지 않음" } }.toTypedArray()) { _, i -> kkeut(mok[i]) }
            .setNegativeButton("그만두기", null).show()
    }
    /** 한 번 묻기 — 지우기·되돌리기처럼 되돌리기 어려운 일 */
    internal fun mutgi(mal: String, ye: String, kkeut: () -> Unit) {
        AlertDialog.Builder(this).setMessage(mal).setPositiveButton(ye) { _, _ -> kkeut() }.setNegativeButton("그만두기", null).show()
    }
    internal fun shotsOf(s: Spot) = (0 until s.shots.length()).mapNotNull { s.shots.optJSONObject(it) }
    internal fun memosOf(s: Spot): List<JSONObject> { val a = s.d.optJSONArray("memos") ?: return listOf(); return (0 until a.length()).mapNotNull { a.optJSONObject(it) } }

    /** 사진 지우기 — 웹 deleteShot 과 같음(되돌릴 수 없음) */
    internal fun deletePhoto(s: Spot, i: Int) {
        val k = kos ?: return
        if (k.isGyobon) { malhagi("교본의 사진은 지울 수 없습니다."); return }
        val a = shotsOf(s); if (i < 0 || i >= a.size) return
        val shot = a[i]
        s.d.put("shots", JSONArray().apply { a.forEachIndexed { j, o -> if (j != i) put(o) } })
        val f = shot.geul("f"); val q = shot.geul("qref"); val dir = shot.geul("dir")
        if (f.isNotEmpty()) pool.execute { Api.call("delete_photo", JSONObject().put("c", k.id).put("f", f)) }
        if (q.isNotEmpty()) Daegi.ppaegi(this, q)
        lastShot?.let { if (it.first == s.id && it.second == i) lastShot = null }
        malhagi((if (dir.isEmpty()) "" else "$dir ") + "사진을 지웠습니다. " + s.name + " 지점에 ${a.size - 1}장 남았습니다.")
        bakkwim()
    }
    /** 이 지점 지우기 — 웹 spotDel 과 같음(오프닝·클로징 지점은 지우지 않음) */
    internal fun deleteSpot(s: Spot) {
        val k = kos ?: return
        if (k.isGyobon || s.kind.isNotEmpty()) return
        val pv = k.spotPrev(s); val nm = s.name
        k.spots.remove(s); k.syncMove()
        if (curId == s.id && pv != null) curId = pv.id
        lastShot?.let { if (it.first == s.id) lastShot = null }
        jang.remove("jj")
        malhagi(nm + "을(를) 지웠습니다. 지점은 모두 ${k.spots.size}곳입니다.")
        bakkwim()
    }

    // ---- 사진 크게 보기 ----
    internal fun sajinHwamyeon(spotId: String, idx: Int) {
        val k = kos ?: return kosEopseum()
        val s = k.spot(spotId)
        val a = s?.let { shotsOf(it) } ?: listOf()
        if (s == null || idx >= a.size) { geul("이 사진은 지워졌습니다. 뒤로 가십시오."); return }
        val p = a[idx]; val dir = p.geul("dir"); val f = p.geul("f")
        val t0 = geul(k.spotFull(s) + ", ${a.size}장 가운데 ${idx + 1}번째, " + dir.ifEmpty { "방위 모름" } + if (f.isEmpty()) ", 아직 나스에 올리지 못함" else "", jemok = true)
        allimJul()
        if (f.isNotEmpty()) {
            val iv = ImageView(this).apply { adjustViewBounds = true; scaleType = ImageView.ScaleType.FIT_CENTER; contentDescription = k.spotLab(s) + " " + dir + " 사진, 함께 가는 분이 보실 수 있습니다" }
            body.addView(iv, lp(8))
            pool.execute {
                try {
                    val u = Api.fileUrl("photo", k.id, f, Api.needTicket())
                    val bm = URL(u).openStream().use { BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = 2 }) }
                    main.post { iv.setImageBitmap(bm) }
                } catch (e: Exception) { main.post { malhagi("사진을 불러오지 못했습니다.") } }
            }
        } else geul("이 사진은 폰에 남아 있고 아직 나스에 올라가지 않았습니다. 설정의 못 올린 것 지금 올리기로 올리십시오.")
        if (!k.isGyobon) {
            danchu("이 사진 지우기") {
                mutgi("사진을 지웁니다. 되돌릴 수 없습니다. 지울까요?", "지우기") { deletePhoto(s, idx); onBackPressed() }
            }
            if (dir.isNotEmpty()) danchu("이 방향 다시 찍기 ($dir)") { dasiJjikgi(s, idx, dir) }
        }
        sajin120(k, s, idx)
        t0.tag = "meori"; cheotJul(t0)
    }
    /** 같은 방향 다시 찍기 — 이 사진을 지우고 같은 방향으로 카메라를 엶(웹 redoShot 과 같음) */
    internal fun dasiJjikgi(s: Spot, idx: Int, dir: String) {
        deletePhoto(s, idx); curId = s.id
        val st = stacks[tab]; if (st.size > 1 && st.last() is Hw.Sajin) st.removeAt(st.size - 1)
        draw()
        malhagi("같은 방향으로 다시 찍습니다. ${dir}을 바라보고 찍으십시오.")
        main.postDelayed({ kamera(dir) }, 800)
    }
    /** 방금 찍은 사진 (답사 탭) */
    internal fun bangeumSajin(k: Kos) {
        val l = lastShot ?: return
        val s = k.spot(l.first) ?: return
        val a = shotsOf(s); if (l.second >= a.size) return
        val dir = a[l.second].geul("dir")
        geul("방금 찍은 사진 — " + k.spotLab(s) + " " + dir, jemok = true)
        danchu("방금 찍은 사진 크게 보기") { go(Hw.Sajin(s.id, l.second)) }
        danchu("이 사진 지우기") { mutgi("사진을 지웁니다. 되돌릴 수 없습니다. 지울까요?", "지우기") { deletePhoto(s, l.second); draw() } }
        if (dir.isNotEmpty()) danchu("이 방향 다시 찍기 ($dir)") { dasiJjikgi(s, l.second, dir) }
    }

    // ---- 녹음 (현장 메모·연습) ----
    internal fun micHeorak(kkeut: () -> Unit) {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) { kkeut(); return }
        micGidarim = kkeut; requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), HEORAK_MIC)
    }
    internal fun nokeumSijak(galle: String, s: Spot, where_: String, mal: String) {
        micHeorak {
            tts?.stop()
            val e = Nokeumgi.start(this, galle, s.id, where_)
            if (e != null) malhagi(e) else malhagi(mal)
            draw()
        }
    }
    /** 녹음 끝 — 담은 소리를 mp3 로 바꾸고 올림. 못 올리면 폰에 남김 */
    internal fun nokeumKkeut() {
        val galle = Nokeumgi.galle; val sid = Nokeumgi.spotId; val w = Nokeumgi.where_
        malhagi("녹음을 끝냈습니다. 담은 소리를 mp3로 바꾸고 있습니다.")
        pool.execute {
            val r = Nokeumgi.stop()
            main.post { draw() }
            if (r == null) return@execute
            val (wav, sec, heard) = r
            val k = kos; val s = k?.spot(sid)
            if (k == null || s == null || k.isGyobon) { wav.delete(); return@execute }
            if (sec < 1) { wav.delete(); main.post { malhagi("담긴 소리가 없습니다.") }; return@execute }
            val mp3 = Mp3Gi.bakkugi(this, wav)
            val data = mp3 ?: wav.readBytes(); val ext = if (mp3 != null) "mp3" else "wav"
            wav.delete()
            val kind = if (galle == "prac") "prac" else "memo"
            val j = Api.call("save_audio", JSONObject().put("c", k.id).put("s", s.id).put("kind", kind).put("ext", ext).put("data", Base64.encodeToString(data, Base64.NO_WRAP)), timeoutMs = 120000)
            var f = ""; var q = ""
            if (Api.ok(j)) f = j.geul("file")
            else { q = Daegi.saeRef("audio"); Daegi.neoki(this, JSONObject().put("ref", q).put("jong", "audio").put("c", k.id).put("s", s.id).put("ext", ext).put("kind", kind).put("at", nowIso()), data) }
            main.post {
                if (kind == "memo") memoMal(k, s, w, f, q, sec, heard) else yeonseupDam(k, s, f, q, sec, heard)
                draw()
            }
        }
    }
    internal fun kanBuchigi(k: Kos, s: Spot, where_: String, t: String) {
        if (where_ == "text") { val o = k.spotText(s); k.setSpotText(s, if (o.isEmpty()) t else "$o $t") }
        else { val o = s.s(where_); s.d.put(where_, if (o.isEmpty()) t else "$o $t") }
    }
    /** 현장 메모 말로 적기 — 웹 afterAudio memo 와 같음 */
    internal fun memoMal(k: Kos, s: Spot, where_: String, f: String, q: String, sec: Int, heard: String) {
        val a = s.d.optJSONArray("memos") ?: JSONArray().also { s.d.put("memos", it) }
        a.put(JSONObject().put("f", f).put("qref", q).put("sec", sec).put("text", heard).put("where", where_).put("at", nowIso()))
        if (heard.isNotEmpty()) kanBuchigi(k, s, where_, heard)
        var m = if (heard.isEmpty()) "${sec}초 담았습니다. 받아쓰기가 되지 않아 소리로만 남겼습니다. 나중에 들어 보실 수 있습니다."
                else "${sec}초 말씀하셨습니다. 글로 옮겨 " + MemoKan.ireum(where_) + " 칸에 넣었습니다. " + heard
        if (q.isNotEmpty()) m += " 소리는 아직 올리지 못해 폰에 남겨 두었습니다."
        malhagi(m); bakkwim()
    }
    /** 현장 메모 글로 적기 — 웹 memoTextPut 과 같음 */
    internal fun memoGeulDam(k: Kos, s: Spot, where_: String, text: String) {
        val tx = text.trim()
        if (tx.isEmpty()) { malhagi("적으신 글이 없습니다. 글 칸에 적고 다시 누르십시오."); return }
        val a = s.d.optJSONArray("memos") ?: JSONArray().also { s.d.put("memos", it) }
        a.put(JSONObject().put("f", "").put("qref", "").put("sec", 0).put("text", tx).put("where", where_).put("at", nowIso()).put("typed", 1))
        kanBuchigi(k, s, where_, tx)
        memoGeul = ""
        malhagi("글로 담았습니다. " + MemoKan.ireum(where_) + " 칸에 넣었습니다."); bakkwim()
    }
    /** 지점별 읽으며 녹음 — 웹 pracReview 와 같음 */
    internal fun yeonseupDam(k: Kos, s: Spot, f: String, q: String, sec: Int, heard: String) {
        s.d.put("real", sec).put("pracFile", f)
        if (q.isNotEmpty()) s.d.put("pracQref", q) else s.d.remove("pracQref")
        k.d.put("practiced", true)
        s.d.put("prac", Yeonseup.review(k, s, sec, heard, nowIso()))
        malhagi(Yeonseup.mal(k, s) + if (q.isEmpty()) "" else " 소리는 아직 올리지 못해 폰에 남겨 두었습니다.")
        bakkwim()
    }
    /** 현장 메모 칸 (답사 탭) */
    internal fun memoSection(k: Kos, s: Spot) {
        if (k.isGyobon) return
        geul("현장 메모 — " + k.spotLab(s) + " (말로 적기 · 글로 적기)", jemok = true)
        danchu("어디에 담을지 — " + MemoKan.ireum(memoKan) + ". 누르면 고릅니다") {
            AlertDialog.Builder(this).setTitle("어디에 담을지 고르기")
                .setItems(MemoKan.mok.map { it.second }.toTypedArray()) { _, i -> memoKan = MemoKan.mok[i].first; malhagi(MemoKan.mok[i].second + " 칸에 담습니다."); draw() }
                .setNegativeButton("그만두기", null).show()
        }
        if (Nokeumgi.jung && Nokeumgi.galle == "memo") danchu("다 말했습니다 (녹음 끝)", keun = true) { nokeumKkeut() }
        else danchu("말로 적기 시작") {
            if (Nokeumgi.jung) malhagi("이미 녹음 중입니다. 먼저 끝내 주십시오.")
            else nokeumSijak("memo", s, memoKan, "녹음을 시작했습니다. 말씀하신 뒤 다 말했습니다를 누르십시오.")
        }
        val e = EditText(this).apply {
            hint = "글로 적기 (" + MemoKan.ireum(memoKan) + " 칸에 붙습니다)"; setText(memoGeul)
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE; minLines = 2; isSingleLine = false
            background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)); setTextColor(Saek.geulja(this@TourActivity))
            addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(x: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun onTextChanged(x: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun afterTextChanged(x: Editable?) { memoGeul = x?.toString() ?: "" }
            })
        }
        body.addView(e, lp(4))
        danchu("글로 담기") { memoGeulDam(k, s, memoKan, memoGeul); draw() }
        danchu("담긴 메모 ${memosOf(s).size}개 보기와 듣기") { jang.remove("mm"); go(Hw.Memos(s.id)) }
    }
    /** 담긴 메모 — 새것부터 다섯 개씩 */
    internal fun memoHwamyeon(spotId: String) {
        val k = kos ?: return kosEopseum()
        val s = k.spot(spotId) ?: return kosEopseum()
        val m = memosOf(s)
        val t0 = geul(k.spotFull(s) + " — 담긴 메모 ${m.size}개", jemok = true)
        allimJul()
        if (m.isEmpty()) geul("아직 담긴 메모가 없습니다.")
        jangMok("mm", m.reversed()) { one ->
            val f = one.geul("f"); val sec = (one.su("sec") ?: 0.0).toInt(); val tx = one.geul("text")
            val at = one.geul("at").replace("T", " ").drop(5).take(11)
            val v = geul(MemoKan.ireum(one.geul("where")) + ", " + at + (if (sec > 0) ", ${sec}초 녹음" else ", 글로 담음") + (if (one.geul("fixed").isNotEmpty()) ", 고침" else "") + "\n" + tx.ifEmpty { "(받아쓰지 못함 — 소리로만 남음)" })
            v.setTextIsSelectable(true)   // 1.4.3 길게 눌러 골라 복사
            if (f.isNotEmpty()) danchu(if (deunneun == f) "듣기 멈춤" else "이 메모 듣기") { deutgi(k.id, f) }
            else if (sec > 0) geul("소리는 아직 나스에 올리지 못해 폰에 남아 있습니다.", jakge = true)
            memoGochimDanchu(k, s, one)
            v
        }
        t0.tag = "meori"
    }
    /** 1.4.3 (261123 새방클, 이사장님 승인 「1」) 현장 메모 고치기·복사 — 웹 투어스튜디오와 같은 자료(memos[].text)를 고침 */
    internal var memoGochim: JSONObject? = null
    internal fun memoGochimDanchu(k: Kos, s: Spot, one: JSONObject) {
        val tx = one.geul("text")
        if (tx.isNotEmpty()) danchu("이 메모 복사") {
            (getSystemService(android.content.Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager).setPrimaryClip(android.content.ClipData.newPlainText("현장 메모", tx))
            malhagi("복사했습니다. 붙여 넣을 곳에서 붙여 넣기를 하십시오.")
        }
        if (k.isGyobon) return
        if (memoGochim !== one) { danchu("이 메모 고치기") { memoGochim = one; draw(); geulKanBoigi() }; return }
        val e = EditText(this).apply {
            setText(tx); hint = "고칠 메모"; contentDescription = null
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE; minLines = 3; isSingleLine = false
            background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)); setTextColor(Saek.geulja(this@TourActivity))
        }
        body.addView(e, lp(4))
        danchu("고친 메모 담기", keun = true) {
            val sae = e.text.toString().trim()
            if (sae.isEmpty()) { malhagi("메모 글이 비었습니다. 글을 적고 다시 누르십시오."); return@danchu }
            val where_ = one.geul("where")
            // 그 메모가 처음 들어간 칸에 같은 글이 그대로 있으면 그 칸의 글도 함께 고침
            var kanDo = false
            if (tx.isNotEmpty() && where_.isNotEmpty()) {
                val o = if (where_ == "text") k.spotText(s) else s.s(where_)
                if (o.contains(tx)) {
                    val n = o.replaceFirst(tx, sae)
                    if (where_ == "text") k.setSpotText(s, n) else s.d.put(where_, n)
                    kanDo = true
                }
            }
            one.put("text", sae).put("fixed", nowIso())
            memoGochim = null; bakkwim(); draw()
            malhagi("메모를 고쳐 담았습니다." + if (kanDo) " " + MemoKan.ireum(where_) + " 칸의 같은 글도 함께 고쳤습니다." else "")
        }
        danchu("고치기 그만") { memoGochim = null; draw() }
        e.post { e.requestFocus(); e.setSelection(e.text.length); (getSystemService(INPUT_METHOD_SERVICE) as android.view.inputmethod.InputMethodManager).showSoftInput(e, 0) }
    }
    /** 연습 — 읽으며 녹음 (현장영상해설 탭) */
    internal fun yeonseupSection(k: Kos, s: Spot) {
        geul("연습 — 읽으며 녹음", jemok = true)
        val real = (s.n("real") ?: 0.0).toInt()
        geul("어림 ${k.readSec(k.spotText(s))}초" + if (real > 0) " / 실제 ${real}초" else " / 아직 재지 않았습니다")
        val m = Yeonseup.mal(k, s)
        if (m.isNotEmpty()) geul("되돌아보기: $m")
        s.d.optJSONObject("prac")?.geul("heard")?.let { h -> if (h.isNotEmpty()) geul("받아쓴 말 (참고): $h", jakge = true) }
        if (!k.isGyobon) {
            if (Nokeumgi.jung && Nokeumgi.galle == "prac") danchu("다 읽었습니다 (녹음 끝)", keun = true) { nokeumKkeut() }
            else danchu("읽으며 녹음 시작") {
                if (Nokeumgi.jung) malhagi("이미 녹음 중입니다. 먼저 끝내 주십시오.")
                else nokeumSijak("prac", s, "", "녹음을 시작했습니다. 대본을 실제처럼 읽으신 뒤 다 읽었습니다를 누르십시오.")
            }
        }
        val pf = s.s("pracFile")
        if (pf.isNotEmpty()) danchu(if (deunneun == pf) "듣기 멈춤" else "연습 녹음 듣기") { deutgi(k.id, pf) }
        else if (s.s("pracQref").isNotEmpty()) geul("연습 녹음은 아직 나스에 올리지 못해 폰에 남아 있습니다.", jakge = true)
    }
    /** 나스의 소리 듣기 — 같은 것을 다시 누르면 멈춤 */
    internal fun deutgi(kosId: String, f: String) {
        if (deunneun == f) { deutgiMeomchum(); malhagi("듣기를 멈췄습니다."); draw(); return }
        deutgiMeomchum(); tts?.stop()
        deunneun = f; draw()
        pool.execute {
            val u = Api.fileUrl("audio", kosId, f, Api.needTicket())
            main.post {
                if (deunneun != f) return@post
                try {
                    val p = MediaPlayer()
                    p.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                    p.setDataSource(u)
                    p.setOnPreparedListener { it.setVolume(kr.or.ada.app.SoriJurim.gyesu, kr.or.ada.app.SoriJurim.gyesu); it.start() }   // 1.6.0
                    p.setOnCompletionListener { deutgiMeomchum(); malhagi("다 들었습니다."); draw() }
                    p.setOnErrorListener { _, _, _ -> deutgiMeomchum(); malhagi("소리를 틀지 못했습니다."); draw(); true }
                    player = p; p.prepareAsync()
                } catch (e: Exception) { deutgiMeomchum(); malhagi("소리를 틀지 못했습니다."); draw() }
            }
        }
    }
    internal fun deutgiMeomchum() { try { player?.stop() } catch (e: Exception) { }; try { player?.release() } catch (e: Exception) { }; player = null; deunneun = "" }

    // ---- 코스 관리 (봐 달라고 알리기·판 되돌리기·코스 지우기) ----
    internal fun kosGwanri(k: Kos) {
        if (k.isGyobon) return
        geul("관리자에게 봐 달라고 알리기", jemok = true)
        val msg = EditText(this).apply { hint = "함께 전할 말 (없어도 됩니다)"; background = kadeuBg(); setPadding(dp(14), dp(12), dp(14), dp(12)) }
        body.addView(msg, lp(4))
        danchu("관리자에게 봐 달라고 알리기") {
            save(true)
            val m = msg.text.toString().trim()
            pool.execute {
                val j = Api.call("ask_review", JSONObject().put("c", k.id).put("msg", m))
                main.post { if (Api.ok(j)) { msg.setText(""); malhagi("관리자에게 봐 달라고 알렸습니다.") } else malhagi(Api.err(j)); draw() }
            }
        }
        geul("이 코스", jemok = true)
        danchu("판 되돌리기 (예전에 저장된 판으로)") { panMok = null; jang.remove("pd"); go(Hw.PanDoerigi) }
        danchu("이 코스 지우기 (휴지통으로)") {
            mutgi(k.name + " 코스를 지울까요? 휴지통으로 가므로 필요하면 되살릴 수 있습니다.", "지우기") {
                val id = k.id; val nm = k.name
                pool.execute {
                    val j = Api.call("delete_course", JSONObject().put("id", id))
                    main.post {
                        if (!Api.ok(j)) { malhagi(Api.err(j)); return@post }
                        if (kos?.id == id) { main.removeCallbacks(saveRun); kos = null; draftDrop(id) }
                        loadCourses { malhagi("$nm 코스를 지웠습니다. 휴지통으로 갔습니다.") }
                        draw()
                    }
                }
            }
        }
    }
    internal fun panDoerigi() {
        val k = kos ?: return kosEopseum()
        val t0 = geul("판 되돌리기", jemok = true)
        allimJul()
        geul("저장할 때마다 앞의 것이 판으로 남습니다. 되돌려도 지금 것이 다시 판으로 남으므로 잃지 않습니다.", jakge = true)
        danchu("다시 훑기") { panMok = null; draw() }
        val L = panMok
        if (L == null) {
            geul("훑는 중입니다.")
            pool.execute {
                val j = Api.call("list_versions", JSONObject().put("c", k.id))
                main.post {
                    if (Api.ok(j)) { val a = j.optJSONArray("list") ?: JSONArray(); panMok = (0 until a.length()).mapNotNull { a.optJSONObject(it) } }
                    else { panMok = listOf(); malhagi(Api.err(j)) }
                    if (cur() is Hw.PanDoerigi) draw()
                }
            }
        } else {
            geul(if (L.isEmpty()) "아직 남은 판이 없습니다." else "남은 판 ${L.size}개 — 새것부터", jemok = true)
            jangMok("pd", L) { v ->
                danchu(v.geul("at").replace("T", " ").drop(5).take(11) + ", 지점 ${(v.su("spots") ?: 0.0).toInt()}곳, 대본 ${(v.su("texts") ?: 0.0).toInt()}곳, ${(v.su("chars") ?: 0.0).toInt()}자 — 이 판으로 되돌리기") {
                    mutgi("이 판으로 되돌립니다. 지금 것도 판으로 남습니다. 되돌릴까요?", "되돌리기") {
                        val ver = v.geul("v")
                        main.removeCallbacks(saveRun)
                        pool.execute {
                            val j = Api.call("restore_version", JSONObject().put("c", k.id).put("v", ver))
                            main.post {
                                val c = j.optJSONObject("course")
                                if (!Api.ok(j) || c == null) { malhagi(Api.err(j)); return@post }
                                base = j.geul("updated"); setKos(Kos(c)); lastSaved = kos!!.json().toString(); draftDrop(k.id)
                                malhagi("되돌렸습니다. 지점 ${kos?.spots?.size ?: 0}곳입니다.")
                                onBackPressed()
                            }
                        }
                    }
                }
            }
        }
        t0.tag = "meori"
    }
    internal fun hyujitong() {
        val t0 = geul("휴지통", jemok = true)
        allimJul()
        val L = hyujiMok
        if (L == null) {
            geul("불러오는 중입니다.")
            pool.execute {
                val j = Api.call("list_trash")
                main.post {
                    if (Api.ok(j)) { val a = j.optJSONArray("list") ?: JSONArray(); hyujiMok = (0 until a.length()).mapNotNull { a.optJSONObject(it) } }
                    else { hyujiMok = listOf(); malhagi(Api.err(j)) }
                    if (cur() is Hw.Hyujitong) draw()
                }
            }
        } else {
            geul(if (L.isEmpty()) "휴지통이 비어 있습니다." else "휴지통에 지운 코스 ${L.size}개", jemok = true)
            jangMok("hj", L) { v ->
                val nm = v.geul("name"); val pl = v.geul("place")
                danchu("되살리기 — " + nm + (if (pl.isEmpty()) "" else ", $pl") + ", 지점 ${(v.su("spots") ?: 0.0).toInt()}곳, 지운 때 " + v.geul("at")) {
                    mutgi("$nm 코스를 되살릴까요? 코스 목록에 다시 들어갑니다.", "되살리기") {
                        pool.execute {
                            val j = Api.call("restore_trash", JSONObject().put("f", v.geul("f")))
                            main.post {
                                if (!Api.ok(j)) { malhagi(Api.err(j)); return@post }
                                hyujiMok = null
                                loadCourses()
                                malhagi("$nm 코스를 되살렸습니다." + (if ((j.su("renum") ?: 0.0) > 0) " 같은 번호의 코스가 그새 생겨 새 번호로 되살렸습니다." else "") + " 코스 목록에 들어갔습니다.")
                                draw()
                            }
                        }
                    }
                }
            }
        }
        t0.tag = "meori"
    }

    /** 못 올린 것 올리기 — 지금 연 코스의 것부터. 다른 코스의 것은 그 코스를 열 때 올림 */
    internal fun daegiOllim(quiet: Boolean) {
        val L = Daegi.mokrok(this)
        if (L.isEmpty()) { if (!quiet) { malhagi("못 올린 것이 없습니다."); draw() }; return }
        val k = kos ?: run { if (!quiet) { malhagi("못 올린 것 ${L.size}개가 있습니다. 그 코스를 열면 올립니다."); draw() }; return }
        if (!quiet) malhagi("못 올린 것을 올리고 있습니다.")
        pool.execute {
            val dun = mutableListOf<Pair<String, String>>(); var mot = 0
            for (g in L) {
                if (g.geul("c") != k.id) continue
                val ref = g.geul("ref")
                val data = Daegi.data(this, ref) ?: run { Daegi.ppaegi(this, ref); null } ?: continue
                val b64 = Base64.encodeToString(data, Base64.NO_WRAP)
                val j = if (g.geul("jong") == "photo") Api.call("save_photo", JSONObject().put("c", g.geul("c")).put("s", g.geul("s")).put("ext", g.geul("ext")).put("data", b64), timeoutMs = 90000)
                        else Api.call("save_audio", JSONObject().put("c", g.geul("c")).put("s", g.geul("s")).put("kind", g.geul("kind")).put("ext", g.geul("ext")).put("data", b64), timeoutMs = 120000)
                if (!Api.ok(j)) { mot++; continue }
                dun.add(ref to j.geul("file"))
            }
            main.post {
                val kk = kos
                if (kk != null && kk.id == k.id) for ((ref, f) in dun) {
                    for (s in kk.allSpots) {
                        val a = s.shots
                        for (i in 0 until a.length()) a.optJSONObject(i)?.let { o -> if (o.geul("qref") == ref) { o.put("f", f); o.remove("qref") } }
                        s.d.optJSONArray("memos")?.let { m -> for (i in 0 until m.length()) m.optJSONObject(i)?.let { o -> if (o.geul("qref") == ref) o.put("f", f).put("qref", "") } }
                        if (s.s("pracQref") == ref) { s.d.put("pracFile", f); s.d.remove("pracQref") }
                    }
                    Daegi.ppaegi(this, ref)
                }
                val ollin = dun.size
                if (ollin > 0) bakkwim()
                val namun = Daegi.su(this)
                if (!quiet || ollin > 0) {
                    var m = if (ollin > 0) "못 올린 것 ${ollin}개를 올렸습니다." else ""
                    if (mot > 0) m += " ${mot}개는 아직 못 올렸습니다. 인터넷을 확인해 주십시오."
                    if (namun - mot > 0) m += " 다른 코스의 것 ${namun - mot}개는 그 코스를 열면 올립니다."
                    if (m.isEmpty()) m = "이 코스에는 못 올린 것이 없습니다."
                    malhagi(m.trim())
                }
                draw()
            }
        }
    }

    // ── 저장 ──
    internal fun bakkwim() { main.removeCallbacks(saveRun); main.postDelayed(saveRun, 2000) }
    internal fun save(quiet: Boolean) {
        val k = kos ?: return
        if (k.isGyobon) { if (!quiet) malhagi("교본은 읽기만 됩니다. 코스 탭에서 내 코스로 복사한 뒤 쓰십시오."); return }
        val snap = k.json().toString()
        draftKeep(k.id, snap)
        if (quiet && snap == lastSaved) return
        if (saving) { saveAgain = true; return }
        saving = true
        val b0 = base
        val gijun = lastSaved   // 1.4.3 마지막으로 서버와 맞춘 것 — 겹치면 이것과 비교해 고친 칸만 얹음
        pool.execute {
            var j = Api.call("save_course", JSONObject().put("course", JSONObject(snap)).put("base", b0))
            var b = b0
            var hapchin: String? = null; var gyeop = 0
            if (j.optBoolean("conflict", false)) {
                b = j.geul("updated").ifEmpty { b0 }
                // 1.4.3 (261123 새방클, 이사장님 승인 「1」) 통째로 덮지 않고 합침 — 웹·아이폰과 같은 규칙(Hapchigi.kt)
                var olli = JSONObject(snap)
                val sv = Api.call("get_course", JSONObject().put("id", k.id))
                val svc = sv.optJSONObject("course")
                if (Api.ok(sv) && svc != null && gijun.isNotEmpty()) {
                    b = svc.geul("updated").ifEmpty { b }
                    olli = Hapchigi.kos(gijun, JSONObject(snap), svc); gyeop = Hapchigi.gyeopchim
                    hapchin = olli.toString()
                }
                j = Api.call("save_course", JSONObject().put("course", olli).put("base", b).put("force", true))
            }
            main.post {
                saving = false
                if (Api.ok(j) && hapchin != null && kos?.id == k.id) {
                    // 저장하는 동안 더 고친 것이 있으면 그것도 살려 얹음
                    val jigeum = kos!!.json().toString()
                    var sae = JSONObject(hapchin)
                    if (jigeum != snap) sae = Hapchigi.kos(snap, JSONObject(jigeum), sae)
                    kos = Kos(sae)
                    base = j.geul("updated"); lastSaved = hapchin; draftDrop(k.id)
                    saveMark = "저장함 " + base.replace("T", " ").drop(11).take(5)
                    malhagi("다른 곳에서 먼저 저장한 것이 있어 합쳤습니다. 다른 곳에서 고친 것은 그대로 살렸습니다." + if (gyeop > 0) " 같은 칸을 양쪽에서 고친 ${gyeop}곳은 지금 것으로 맞췄고, 앞 것은 판 되돌리기에 남아 있습니다." else "")
                    draw()
                    if (saveAgain || jigeum != snap) { saveAgain = false; save(true) }
                    return@post
                }
                if (Api.ok(j)) {
                    base = j.geul("updated"); lastSaved = snap; draftDrop(k.id)
                    saveMark = "저장함 " + base.replace("T", " ").drop(11).take(5)
                    if (!quiet) malhagi("저장했습니다.")
                } else {
                    saveMark = "저장 못 함 — 폰에 남겨 두었습니다"
                    malhagi("저장하지 못했습니다. 고친 것은 폰에 남겨 두었습니다. " + Api.err(j))
                }
                if (saveAgain) { saveAgain = false; save(true) }
            }
        }
    }
    internal fun draftFile(id: String) = File(File(filesDir, "draft").apply { mkdirs() }, id.replace("/", "_") + ".json")
    internal fun draftKeep(id: String, snap: String) { try { draftFile(id).writeText(JSONObject(snap).put("savedAt", nowIso()).toString()) } catch (e: Exception) { } }
    internal fun draftDrop(id: String) { draftFile(id).delete() }
    internal fun draft(id: String): JSONObject? = try { val f = draftFile(id); if (f.exists()) JSONObject(f.readText()) else null } catch (e: Exception) { null }
    /** 261216-T15 서버 장애 뒤 — 폰에 남은 시나리오(못 올린 고친 것)를 모두 찾아 서버에 다시 올림.
     *  서버에 이미 있는 코스는 건드리지 않음(그 코스를 열고 「폰에 남은 것 올리기」로). 끝나면 못 올린 녹음·사진도 올림. */
    internal fun modeuOllim() {
        val fs = File(filesDir, "draft").listFiles { f -> f.name.endsWith(".json") }?.toList() ?: emptyList()
        if (fs.isEmpty()) { malhagi("폰에 남은 시나리오가 없습니다. 시나리오를 한글 파일이나 메모로 갖고 계시면 협회로 보내 주십시오."); return }
        malhagi("폰에서 시나리오 ${fs.size}개를 찾았습니다. 올리는 중입니다.")
        pool.execute {
            var olim = 0; var itda = 0; var mot = 0
            for (f in fs) {
                val dr = try { JSONObject(f.readText()) } catch (e: Exception) { null }
                val id = dr?.optString("id", "") ?: ""
                if (dr == null || id.isEmpty() || id == "GYOBON") { mot++; continue }
                dr.remove("savedAt")
                val g = Api.call("get_course", JSONObject().put("id", id))
                if (Api.ok(g) && g.optJSONObject("course") != null) { itda++; continue }
                val j = Api.call("save_course", JSONObject().put("course", dr).put("base", "").put("force", true))
                if (Api.ok(j)) olim++ else mot++
            }
            main.post {
                val m = StringBuilder("시나리오 ${olim}개를 서버에 다시 올렸습니다.")
                if (itda > 0) m.append(" ${itda}개는 서버에 이미 있어 그대로 두었습니다. 그 코스를 열고 「폰에 남은 것 올리기」를 누르시면 폰 것으로 올립니다.")
                if (mot > 0) m.append(" ${mot}개는 올리지 못했습니다. 인터넷을 확인하시고 다시 눌러 주십시오.")
                malhagi(m.toString())
                loadCourses()
                daegiOllim(true)
            }
        }
    }
    internal fun draftOllim() {
        val k = kos ?: return
        val dr = draft(k.id) ?: run { malhagi("폰에 남은 것이 없습니다."); return }
        dr.remove("savedAt"); setKos(Kos(dr)); lastSaved = ""
        save(false); draw()
    }
}

/** 도움말 — 아이폰 Tour/SeoljeongViews.swift 의 DoumMok 과 같은 글 */
val DOUM: List<Pair<String, String>> = listOf(
    "짧은 주소 — lvdtour.ada.or.kr" to "투어스튜디오 웹은 짧은 주소 lvdtour.ada.or.kr 로 들어올 수 있습니다. 컴퓨터 인터넷 창 주소 칸에 lvdtour.ada.or.kr 만 치고 들어가면 투어스튜디오 첫 화면이 열립니다. 긴 글은 웹에서 고치시면 편합니다. 이 앱을 받으려면 안드로이드는 lvdtour.ada.or.kr/a, 아이폰은 lvdtour.ada.or.kr/i 로 들어가십시오. 예전 주소 lvd.ada.or.kr/lvdts/ 도 그대로 열립니다.",   // 1.4.5 (261126-T10, 새방클)
    "지점 경계 규칙" to "$RULE_TXT 지점 사이를 걷는 이동 시간은 다음 지점의 몫입니다. 작성원칙 통합본 7번입니다.",
    "탭 다섯" to "아래 탭은 코스, 답사, 지점, 현장영상해설, 설정 다섯입니다. 지금 탭을 한 번 더 누르면 그 탭 첫 화면 맨 위로 갑니다. 뒤로 단추는 화면 맨 위에 있고, 폰의 뒤로 동작으로도 뒤로 갑니다.",
    "코스 열기와 새 코스" to "코스 탭의 코스 목록에서 코스 이름을 두드리면 열립니다. 목록은 다섯 줄씩 보이고 더 보기와 이전 보기로 넘깁니다. 새 코스는 맨 아래 새 코스 만들기에서 이름과 장소를 적고 만듭니다. 새 코스에는 오프닝 지점과 클로징 지점이 들어 있습니다.",
    "교본" to "교본은 읽기만 됩니다. 코스 탭의 교본을 내 코스로 복사를 누르면 내 코스가 되어 고칠 수 있습니다.",
    "답사 — 여기서부터 다음 지점 시작" to "현장에서 앞 지점의 현장영상해설을 마치고 출발하는 자리에 서면 답사 탭의 여기서부터 다음 지점 시작을 누르십시오. 앞 지점의 끝과 다음 지점의 시작이 이 자리와 이 시각으로 적힙니다. 앞 지점의 어디까지 칸에 그 자리를 말로 적어 두십시오.",
    "답사 화면 차례 (단추 자리)" to "답사 탭은 지금 할 일 차례로 나옵니다. 지금 지점 이름, 앞 지점·다음 지점, 사진 찍기(네 방향과 카메라 묶음), 경계 적기(여기서부터 다음 지점 시작과 어디까지 칸), 현장 메모, 담긴 사진 보기, 맨 아래에 새 지점 넣기(펼치기)입니다. 지점 이름을 듣고 바로 사진을 찍고, 떠날 자리에서 경계를 적는 현장 순서와 같습니다. 지점 탭의 지점 한 화면도 맨 앞에 앞 지점·다음 지점이 있고, 지금 저장과 웹에서 이어서 고치기는 아래에, 이 지점 순서 바꾸기와 지우기는 맨 아래 「이 지점 고치기」를 펼치면 나옵니다.",
    "답사 — 여기서부터 새 지점 시작" to "새 지점 넣기는 답사 탭 맨 아래 「새 지점 넣기 — 펼치기」를 열면 나옵니다. 아직 없는 지점을 현장에서 만들 때 씁니다. 지금 지점 바로 뒤에 새 지점이 들어가고, 이 자리가 앞 지점의 끝이자 새 지점의 시작이 됩니다.",
    "답사 — 사진 찍기" to "정지 현장영상해설 자리에서 참여자가 바라볼 쪽을 12시로 두고, 12시, 3시, 6시, 9시 방향 차례로 찍습니다. 한 장을 올리면 다음 방향을 알려 드립니다. 첫 사진 때 지점 자리가 적히고, 앞 지점에서 걸어온 거리로 이동 시간을 잡습니다.",
    "지점 한 화면" to "지점 탭에서 지점을 두드리면 그 지점의 어디서부터, 어디까지, 시간, 이동 구간 안내, 만져 볼 수 있는 것, 조심할 것, 현장영상해설사 위치, 대본을 한 화면에서 고칩니다. 대본 칸 아래 한 줄이 글자 수, 읽는 시간, 방향을 짚었는지, 상대 방향 표현, 금지어, 머무는 시간 안에 드는지를 바로 알려 줍니다. 맨 아래에 앞 지점, 다음 지점, 한 칸 앞으로, 한 칸 뒤로, 지금 저장이 있습니다.",
    "오프닝 지점과 클로징 지점의 대본" to "오프닝 지점의 대본은 웹 4단계의 오프닝 칸과 같은 글이고, 클로징 지점의 대본은 클로징 칸과 같은 글입니다. 정지 현장영상해설 시간을 0으로 두면 대본 읽는 시간으로 셉니다.",
    "방향 도우미" to "지점 한 화면의 방향 도우미에서 붙일 칸(대본, 어디까지, 이동 구간 안내, 만져 볼 것, 조심할 것, 현장영상해설사 위치)을 고르고, 시계 방향과 바로 앞·발밑·머리 위 같은 스무 낱말 가운데 하나를 골라 그 칸 끝에 붙입니다. 방향은 늘 시계 방향으로 말합니다. 웹의 방향 도우미와 같은 낱말입니다.",
    "저장" to "고친 뒤 2초가 지나면 저절로 저장합니다. 인터넷이 끊겨 저장하지 못하면 폰에 남겨 두고, 설정의 폰에 남은 것 올리기로 올립니다. 다른 기기에서 먼저 저장된 경우에는 지금 고친 것으로 맞추고, 앞 것은 웹의 판 되돌리기에 남습니다.",
    "대본 살펴보기·원칙 16개 점검표" to "코스 탭의 대본 살펴보기·원칙 16개 점검표를 누르면 웹 4단계와 같은 잣대로 다음 할 일, 살펴볼 것(빈 대본, 금지어, 상대 방향, 더듬다, 분면, 시계 방향 차례, 머무는 시간 넘침, 오프닝·클로징 빠진 것), 원칙 16개를 차례로 됨·손볼 것·사람이 판단으로 나눈 표, 사람이 읽어야 아는 것이 나옵니다. 번호는 작성원칙 통합본 16개의 번호입니다.",
    "현장영상해설 탭" to "현장에서 지금 지점의 대본을 크게 보여 줍니다. 다음 지점 단추로 차례대로 넘기고, 연습할 때는 폰 목소리로 듣기를 씁니다.",
    "협회 최종 승인 요청" to "코스 탭의 내보내기·협회 최종 승인 요청에서 협회에 최종 승인 요청하기를 누릅니다. 대본이 한 곳도 없으면 요청할 수 없고, 대본 없는 지점이나 살펴볼 것이 남아 있으면 그 수를 먼저 알려 드리고 한 번 묻습니다. 보내기를 누르면 시나리오 전체와 답사 사진·소리가 협회 DB에 원본으로 저장되고, 협회 DB에 전송 완료라는 알림과 판 번호·사진 수·소리 수가 나옵니다. 코스 목록에는 승인 기다리는 중, 승인 완료와 승인번호, 돌려보냄과 까닭이 표시됩니다.",
    "화면을 만지면 앱 소리 10%" to "보이스오버(안드로이드는 톡백)로 화면을 만지시면 투어스튜디오에서 나는 모든 소리(녹음 듣기·폰 목소리 읽기·안내 말)가 곧바로 10%로 작아집니다. 보이스오버가 만지신 줄을 다 읽고 2초 뒤 원래 크기로 돌아옵니다. 앱이 하던 안내 말도 끊기지 않고 작은 소리로 이어서 나옵니다. 보이스오버·톡백 소리를 또렷이 들으시게 하려는 협회 원칙입니다(261217). 아이폰의 웹 화면(TV 화면 등)은 아이폰이 소리 크기를 바꾸지 못하게 막아 두어, 그동안 잠시 소리를 끄고 되돌립니다.",
    "알림장 — 새 판 인사와 바뀐 것" to "투어스튜디오를 껐다가 켜시면 새 판 소식이 있을 때 첫 화면이 알림장으로 열립니다. 알림장은 제목, 인사, 바뀐 것을 한 줄에 하나씩 차례로 읽어 드립니다. 새 판이 나왔는데 아직 업데이트하지 않으셨으면 제목이 「투어스튜디오 새 판 ○○이 나왔습니다」이고, 아래에 업데이트 단추와 「나중에 — 앱으로 들어가기」 단추가 있습니다. 업데이트를 누르면 새 판을 받아 설치 화면을 엽니다. 나중에나 뒤로 단추를 누르시면 다음에 켜실 때 다시 알려 드립니다. 업데이트하고 처음 켜시면 「이번 판에서 바뀐 것」을 한 번 보여 드리고, 시작하기를 누르시면 앱으로 들어갑니다. 앱을 쓰고 계시거나 닫혀 있을 때 새 판이 나오면 지금처럼 폰 맨 윗줄 알림으로 알려 드립니다. 설정 업데이트 단추 아래의 「알림장 다시 보기」를 누르시면 언제든 다시 들으실 수 있습니다.",   // 261216-AJ1 새방클
    "폰에 남은 시나리오 모두 올리기" to "설정의 「폰에 남은 시나리오 모두 올리기」를 누르시면, 폰에 남아 있는 시나리오(서버에 아직 못 올린 고친 것)를 모두 찾아 서버에 다시 올립니다. 서버에 이미 있는 코스는 그대로 두고, 그 코스는 열어서 「폰에 남은 것 올리기」로 올리실 수 있습니다. 다 올린 뒤 못 올린 녹음과 사진도 이어서 올립니다. 폰에는 서버에 저장되기 전의 고친 것만 남으므로, 남은 것이 없을 수 있습니다. 그때는 시나리오를 한글 파일이나 메모로 갖고 계시면 협회로 보내 주십시오.",   // 261216-T15 폰에 남은 시나리오 모두 올리기(새방클, 이사장님 승인 「1」)
    "새로고침과 업데이트" to "설정 맨 위의 새로고침은 코스 목록과 지금 코스를 서버에서 다시 받습니다. 그 아래 업데이트는 새 판이 있는지 살피고, 있으면 받아서 설치 화면을 엽니다.",
    "말소리" to "설정의 앱 안내 말소리를 끄면 앱이 스스로 말하는 안내가 꺼지고, 안내는 화면에 글로 남습니다.",
    "내 자료 받기와 탈퇴" to "설정 탭의 「내 자료 받기와 탈퇴」에 있습니다. 「내 자료 받기」를 누르면 내 코스·사진·소리·제출본을 한 묶음(zip)으로 만들어 받기 화면을 엽니다. 받는 주소는 2시간 동안만 열립니다. 탈퇴는 비밀번호를 넣고 확인 칸에 「지웁니다」라고 넣은 뒤 「탈퇴하기」를 누르면 계정과 자료를 모두 지웁니다. 지운 것은 되살릴 수 없으니 먼저 내 자료를 받아 두십시오. 최고관리자 계정은 앱에서 지울 수 없습니다.",   // 261230 새방클 — 아이폰 도움말과 맞춤(이사장님 지시 261229)
    "아이디나 비밀번호를 잊었을 때" to "들어오기 화면의 아이디 찾기나 비밀번호 찾기를 누르면 인터넷 창에 홈페이지의 찾기 화면이 열립니다. 홈페이지에서 찾으신 뒤 앱으로 돌아와 들어오십시오.",
    "최고관리자 — 비밀번호 잊은 분" to "비밀번호를 잊은 분이 알리면 코스 탭 알림에 「비밀번호 잊은 분」이 뜹니다. 눌러서 그분 줄의 「뒤 네 자리로 되돌리기」를 누르면 비밀번호가 그분 휴대폰 번호 뒤 네 자리로 바뀝니다. 그분께 「뒤 네 자리로 들어오시라」고만 알려 드리면 됩니다. 잘못 온 알림은 「내리기」로 지웁니다.",   // 261230 새방클 — 아이폰 도움말과 맞춤(이사장님 지시 261229)
    "웹 투어스튜디오와 함께 쓰기" to "앱과 웹은 같은 서버의 같은 코스를 씁니다. 1.2.0판부터 웹에 있는 기능은 앱에도 모두 있습니다. 어느 쪽에서 고쳐도 같습니다. 설정에 웹 투어스튜디오 주소가 글로 보이고, 웹 투어스튜디오 열기와 웹 주소 복사가 있습니다. 주소는 lvd.ada.or.kr/lvdts/lvdts.html 입니다. 많은 글을 고치실 때는 주소를 복사해 컴퓨터로 보내 웹에서 하시면 편합니다.",
    "사진 크게 보기" to "답사 탭의 방금 찍은 사진 크게 보기, 또는 답사 탭과 지점 한 화면의 담긴 사진 목록에서 사진을 두드리면 크게 봅니다. 사진 위에 지점, 몇째 사진인지, 방향, 밝기와 또렷함이 글로 적혀 있습니다. 앞 사진과 다음 사진으로 넘겨 봅니다.",
    "사진 지우기" to "사진 크게 보기 화면의 이 사진 지우기, 또는 답사 탭의 방금 찍은 사진 아래 이 사진 지우기를 누릅니다. 사진을 지웁니다, 되돌릴 수 없습니다, 지울까요 하고 한 번 묻습니다. 지우기를 누르면 지워집니다. 교본의 사진은 지울 수 없습니다.",
    "같은 방향 다시 찍기" to "사진 크게 보기 화면이나 답사 탭의 방금 찍은 사진 아래 이 방향 다시 찍기를 누르면 그 사진을 지우고 같은 방향으로 카메라가 열립니다. 같은 방향을 바라보고 다시 찍으십시오.",
    "이 지점 지우기" to "지점 탭에서 지점을 두드려 지점 한 화면을 열고, 맨 아래의 이 지점 지우기를 누릅니다. 지점 이름을 지울까요, 담은 사진 기록도 함께 지워집니다 하고 묻습니다. 지우기를 누르면 지워지고 저절로 저장됩니다. 오프닝 지점과 클로징 지점은 지울 수 없습니다. 차례는 같은 화면의 한 칸 앞으로, 한 칸 뒤로로 바꿉니다.",
    "현장 메모 말로 적기" to "답사 탭의 현장 메모에서 어디에 담을지(이동 구간 안내, 만져 볼 것, 조심할 것, 현장영상해설 밑글)를 고르고 말로 적기 시작을 누릅니다. 말씀하신 뒤 다 말했습니다를 누르면 소리를 mp3로 바꿔 올리고, 받아쓴 말을 고른 칸에 붙입니다. 받아쓰기는 안드로이드 13 이상에서 되며, 안 되면 소리로만 남깁니다. 처음 한 번 마이크를 허락해 주십시오.",
    "현장 메모 글로 적기" to "답사 탭의 현장 메모에서 어디에 담을지를 고르고, 글로 적기 칸에 적은 뒤 글로 담기를 누릅니다. 고른 칸에 붙고 메모 기록에도 남습니다.",
    "담긴 메모 보기와 듣기" to "답사 탭이나 지점 한 화면의 담긴 메모 보기와 듣기를 누르면 새것부터 다섯 개씩 나옵니다. 말로 담은 메모는 이 메모 듣기로 들을 수 있습니다.",
    "메모 고치기와 복사" to "담긴 메모 보기와 듣기에서 메모마다 이 메모 고치기와 이 메모 복사가 있습니다. 이 메모 고치기를 누르면 글 칸이 열립니다. 고친 뒤 고친 메모 담기를 누르면 저장됩니다. 그 메모가 처음 들어간 칸에 같은 글이 그대로 남아 있으면 그 칸의 글도 함께 고칩니다. 그만두려면 고치기 그만을 누르십시오. 이 메모 복사는 메모 글을 복사합니다. 메모 글을 길게 눌러 골라 복사할 수도 있습니다. 고친 메모는 웹 투어스튜디오에도 그대로 보입니다.",
    "플레이 스토어로 옮기기" to "시험판 받기 화면에서 받은 투어스튜디오는 첫 화면 맨 위에 플레이 스토어로 옮기는 순서가 나옵니다. 시험판 앱과 플레이 스토어 앱은 서로 덮어 설치되지 않으므로 세 단계로 옮깁니다. 첫째, 못 올린 것 지금 올리기로 폰에만 남은 사진과 소리를 올립니다. 이 앱을 지우면 폰에만 남은 것도 함께 사라지기 때문입니다. 둘째, 이 앱 지우기 화면 열기를 눌러 이 앱을 지웁니다. 셋째, 플레이 스토어에서 투어스튜디오를 받아 같은 아이디로 로그인합니다. 코스와 시나리오, 올린 사진과 녹음은 서버에 있어 그대로 나오고, 웹 투어스튜디오에서도 똑같이 보입니다. 앞으로 새 판은 플레이 스토어가 알아서 업데이트합니다.",
    "웹에서 이어서 고치기" to "많은 글을 고치실 때는 컴퓨터의 웹 투어스튜디오가 편합니다. 코스 정보 화면 맨 위의 웹에서 이 코스 이어서 고치기, 또는 지점 한 화면의 웹에서 이 지점 이어서 고치기를 누르십시오. 창이 뜨면 열기를 누르면 폰 브라우저로 열리고, 주소 복사를 누르면 주소가 복사됩니다. 복사한 주소를 문자나 메일로 컴퓨터에 보내 여시면, 같은 아이디로 들어온 뒤 그 코스와 그 지점이 바로 열립니다. 웹에는 대본 통째로 고치기와 현장 메모 모아 정리도 있습니다.",
    "웹과 앱을 함께 쓸 때 저장" to "웹과 앱은 같은 코스를 씁니다. 양쪽에서 고치다 저장이 겹치면 통째로 덮지 않고 합칩니다. 다른 곳에서 고친 칸은 그대로 살리고, 같은 칸을 양쪽에서 고쳤을 때만 지금 고친 것으로 맞춥니다. 그때 앞 것은 설정의 판 되돌리기에 남아 있습니다. 앱으로 돌아오면, 폰에 아직 올리지 않은 것이 없을 때 웹에서 고친 최신 코스를 저절로 받아 옵니다.",
    "자판이 올라올 때" to "글 칸을 누르면 자판이 올라오고, 누른 칸은 저절로 자판 위로 올라와 적는 글을 보실 수 있습니다. 자판이 떠 있는 동안 아래 탭 다섯은 잠시 숨습니다. 자판을 내리면 탭이 다시 나옵니다. 폰의 뒤로 동작을 한 번 하면 자판이 내려갑니다.",
    "읽으며 녹음 (연습)" to "현장영상해설 탭의 연습에서 읽으며 녹음 시작을 누르고 대본을 실제처럼 읽은 뒤 다 읽었습니다를 누릅니다. 걸린 시간, 머무는 시간보다 긴지, 1분에 몇 자 빠르기인지, 말씀 가운데 시각 전제 표현이 있었는지를 되돌아보기로 알려 드립니다. 연습 녹음 듣기로 다시 들을 수 있습니다. 녹음은 mp3로 올라갑니다.",
    "못 올린 사진과 소리" to "인터넷이 끊겨 사진이나 소리를 올리지 못하면 폰에 남겨 두고, 코스에는 아직 못 올림으로 적어 둡니다. 설정의 못 올린 것 지금 올리기를 누르거나 그 코스를 다시 열면 저절로 올립니다.",
    "판 되돌리기" to "코스 탭의 판 되돌리기에서 예전에 저장된 판이 새것부터 나옵니다. 고르면 이 판으로 되돌립니다, 지금 것도 판으로 남습니다 하고 묻습니다. 되돌려도 지금 것이 판으로 남으므로 잃지 않습니다.",
    "코스 지우기와 휴지통" to "코스 탭의 이 코스 지우기를 누르면 한 번 묻고 휴지통으로 보냅니다. 코스 탭 맨 아래 휴지통에서 지운 코스를 골라 되살리면 코스 목록에 다시 들어갑니다. 교본은 지울 수 없습니다.",
    "관리자에게 봐 달라고 알리기" to "코스 탭의 관리자에게 봐 달라고 알리기에 함께 전할 말을 적고(없어도 됩니다) 누르면, 지금 코스를 저장하고 관리자에게 봐 달라고 알립니다.",
    "분야·지역·참가 인원·현장영상해설사 수" to "코스 탭의 코스 정보에서 더 적을 것의 분야와 지역 단추를 눌러 고르고, 참가 인원과 현장영상해설사 수를 숫자로 적습니다. 웹 1단계의 더 적을 것과 같은 칸입니다.",
    "홈페이지 아이디로 들어오기" to "투어스튜디오는 협회 홈페이지(ada.or.kr) 회원 아이디로 씁니다. 들어오기 화면의 첫 칸에 홈페이지 아이디나 휴대전화 번호를 넣고, 둘째 칸에 홈페이지 비밀번호를 넣은 뒤 들어가기를 누르십시오. 휴대전화 번호는 01012345678처럼 넣어도 되고 하이픈을 넣어도 됩니다. 웹 투어스튜디오와 시지각도 같은 아이디입니다. 홈페이지 회원이면 누구나 가입 신청 없이 바로 씁니다. 해설사 교육 과정에 등록된 분은 과정 이름이 함께 남습니다.",
    "회원가입" to "가입은 협회 홈페이지 한 곳에서만 받습니다. 들어오기 화면의 홈페이지 회원가입을 누르면 인터넷 창에 홈페이지 회원가입 화면이 열립니다. 가입을 마치신 뒤 앱으로 돌아와 그 아이디와 비밀번호로 들어오십시오. 도움이 필요하시면 협회(02-363-4455)로 전화해 주십시오.",
    "비밀번호 바꾸기" to "비밀번호는 협회 홈페이지 내 정보에서 바꿉니다. 코스 탭 도구의 비밀번호 바꾸기를 누르고 홈페이지 내 정보 열기를 누르면 인터넷 창이 열립니다. 홈페이지에서 바꾼 비밀번호로 앱과 웹 모두 들어오십니다. 최고관리자 아이디만 앱 안에서 바꿉니다.",
    "다음 할 일" to "코스를 열면 코스 탭에 다음 할 일이 한 줄 나옵니다. 장소 정하기, 답사, 대본 쓰기, 원칙 점검, 협회 승인까지 이 코스에서 지금 해야 할 것을 알려 드립니다.",
    "씨앗 코스" to "코스 탭의 이 코스로 시작하기에서 씨앗 코스 고르기를 누르고 씨앗 코스를 고르면, 분야·집합 장소와 지점 이름이 미리 들어간 새 코스가 만들어져 열립니다.",
    "고르기로 채우기" to "지점 한 화면의 현장 자료 아래 「고르기로 채우기」에서 붙일 칸(이동 구간 안내 또는 조심할 것), 방향(시계 방향), 계단 칸 수와 오르내림(계단이 없으면 경사), 손잡이, 바닥, 턱, 점자블록을 차례로 고르면 「만들 문장」이 나옵니다. 예: 3시 방향으로 계단 4칸을 올라갑니다. 손잡이는 3시 쪽(오른쪽)에 있습니다. 바닥은 돌입니다. 「이 문장을 … 칸 끝에 붙이기」를 누르면 그 칸 끝에 새 줄로 붙고, 고른 것은 처음으로 돌아갑니다. 손으로 치는 글을 줄이려는 기능입니다. 교본에서는 보이지 않으니 내 코스로 복사한 뒤 쓰십시오.",
    "장소 지식 들이기" to "코스 탭 도구의 장소 지식 들이기에서 장소 이름과 갈래(국가유산·관광지 또는 테마투어), 목표 시간을 고르고 코스 뼈대 짜기를 누릅니다. 들를 만한 곳이 나오면 가실 차례대로 누르십시오. 누르는 차례가 곧 지점 번호입니다. 지도와 시계 방향 글, 되돌아가는 길 알림, 관람 안내와 무장애 정보, 오시는 길(가까운 지하철역·버스터미널·주차장을 기준 자리에서 시계 방향과 거리로, 지도로 어림한 것), 현장영상해설 밑글이 함께 나옵니다. 장소 이름으로 관람 안내를 못 찾으면 띄어 쓴 이름(예: 명성황후생가 → 명성황후 생가)으로 한 번 더 찾습니다. 이 뼈대로 코스 만들기를 누르면 지금 코스에 채우거나 새 코스를 만듭니다.",
    "우리가 확인한 것 채워 넣기" to "나라 자료에 비어 있는 여는 시간, 쉬는 날, 계단과 턱, 점자블록, 음성 안내, 만져 볼 것 같은 칸을 협회가 채워 쌓습니다. 협회 현장영상해설사 명단에 있는 전화번호를 넣고 장소를 열어 채운 뒤 저장합니다. 채운 것은 장소 지식 들이기에 먼저 나옵니다.",
    "장소 평면도" to "코스 정보의 장소 평면도에서 장소 자리 찾기(장소 이름으로) 또는 지금 자리로 잡기를 누르면 기준 자리가 정해지고(장소 칸에 주소와 이름이 함께 적혀 있어도 끝 낱말을 덜어 가며 몇 번 더 찾고, 그래도 없으면 코스 이름으로 찾습니다), 지점마다 기준 자리에서 몇 시 방향 몇 미터인지 글과 지도로 나옵니다. 지점 차례가 왔던 길로 되돌아가면 알려 드립니다.",
    "걷는 시간 어림과 답사 지도" to "지점 탭의 걷는 시간 어림에서 1분에 걷는 거리를 정하고 위치로 걷는 시간 다시 어림을 누르면, 위치가 적힌 지점 사이의 거리로 이동 시간을 다시 잡습니다. 답사 지도 보기를 누르면 지점 번호와 지점을 연결하는 점선, 사진 찍은 방향 붉은 선이 지도에 나오고, 지점마다 위치와 사진 방향이 글로도 나옵니다.",
    "테마투어 느낌 칸" to "코스 정보의 분야가 테마투어 분야이면 지점 한 화면에 소리, 냄새, 발밑, 손, 볕과 바람, 사람과 기척, 기억 칸이 나옵니다. 자료가 없는 곳은 현장의 느낌과 현장영상해설사의 기억으로 짓습니다. 비어 있는 칸은 두셔도 됩니다.",
    "용어 뜻 찾기와 우리 용어 사전" to "지점 탭의 용어 뜻 찾기·우리 용어 사전에서 낱말을 넣고 찾기를 누르면 한국어기초사전과 표준국어대사전의 뜻이 나옵니다. 찾은 뜻 우리 사전에 담아 두기를 누르면 아래 칸에 올라오고, 우리 말로 고쳐 우리 사전에 담기를 누르면 모든 현장영상해설사가 함께 씁니다. 담아 둔 말은 지우기 단추로 지웁니다.",
    "내보내기" to "코스 탭의 내보내기·협회 최종 승인 요청에서 대본집, 점자 대본, 참가자 안내문, 파견 운영표, 지도 앱에 넣을 자료를 만듭니다. 만들면 이 폰에 받아지고, 받은 파일 보내기·저장하기로 파일 앱에 저장하거나 문자·카톡으로 보냅니다. 글 파일은 점자정보단말기에서 바로 읽히는 한글 글자판으로 저장됩니다. 이 코스 통째로 내려받기는 코스 기록, 답사 사진, 소리, 내보낸 것을 한 묶음으로 받습니다.",
    "참가자 안내문 소리 판" to "내보내기 화면의 참가자 안내문 소리 판에서 안내문을 폰 음성으로 미리 듣거나, 현장영상해설사 목소리로 읽어 녹음합니다. 다 읽었습니다를 누르면 mp3로 올라가고, 녹음 들어보기와 소리 파일 내려받기가 생깁니다.",
    "지도 앱에 올리기" to "최고관리자만 씁니다. 협회 승인을 받은 코스를 지도 앱에 올리거나 내립니다. 지점별 대본과 답사 사진은 올라가지 않습니다.",
    "협회 승인본 현장영상해설 화면" to "현장영상해설 탭 맨 위나 코스 탭 도구의 현장영상해설 화면에서 승인된 시나리오를 고르면 엽니다. 앞머리, 지점마다 어디서부터 어디까지·머무는 시간·대본·사진·현장 소리, 클로징이 차례로 나오고 앞 지점·다음 지점 단추가 위아래에 있습니다. 머무는 시간 재기(1분 남으면 알림, 다 되면 떨림과 소리), 화면 안 꺼지게 하기, 대본 읽어 주기, 지금 자리로 따라가기(다음 지점까지 거리와 시계 방향, 5미터 안에 들면 저절로 다음 지점), 코스 벗어남 알림을 켤 수 있습니다. 한 번 연 승인본은 이 폰에 담겨 통신이 끊겨도 열립니다.",
    "저절로 찍기" to "답사 탭의 카메라 묶음에서 찍는 방식을 몸을 돌리면 저절로 찍기로 고르고 카메라를 엽니다. 앞을 향하고 잠시 서 계시면 12시를 담고, 시계 방향으로 천천히 도시면 3시·6시·9시가 나침반으로 차례대로 담깁니다. 폰이 너무 올라가거나 내려가면 알려 드립니다. 나침반이 잡히지 않으면 한 장 찍기를 누를 때마다 12시·3시·6시·9시 차례로 담습니다. 한 장씩 찍기를 고르면 지금 잡힌 방향으로 한 장씩 담습니다.",
    "담는 모양·담을 때 소리·사진 품질" to "답사 탭의 카메라 묶음에서 담는 모양(원본 그대로, 가로 16대9, 세로 9대16, 정사각)을 고르면 가운데를 그 비율로 잘라 담습니다. 담으면 가로인지 세로인지와 크기를 알려 드리고, 너무 어둡거나 너무 밝거나 흐릿하면 바로 알려 드립니다. 담을 때 삐 소리는 끌 수 있습니다.",
    "폰에 담긴 사진 넣기" to "답사 탭의 카메라 묶음에서 폰에 담긴 사진 넣기를 누르고 사진을 고르면 지금 지점에 방위 모름으로 담깁니다. 사진 크게 보기의 방향 고치기로 방향을 적으십시오.",
    "사진 방향 고치기·폰에 저장·다른 지점으로 옮기기" to "사진 크게 보기 화면에서 방향 고치기로 12시·3시·6시·9시를 다시 적고, 이 사진 폰에 저장하기로 사진 앱에 저장하며, 다른 지점으로 옮기기에서 지점을 골라 옮깁니다. 옮길 때 한 번 묻습니다.",
    "코스 벗어남 알림" to "답사 탭의 코스 벗어남 알림을 켜 두면, 지점을 연결하는 길에서 정한 거리(처음 40미터)보다 정한 시간(처음 20초) 넘게 벗어날 때 떨림과 소리로 알리고, 가장 가까운 지점이 몇 시 방향 몇 미터인지 말씀드립니다. 위치 오차가 60미터 넘는 값은 버립니다. 돌아오면 코스로 돌아왔습니다라고 알립니다.",
    "점검" to "코스 탭 도구의 점검을 누르면 카메라, 위치, 나침반, 마이크, 받아쓰기 허락과 못 올린 사진·소리 수, 나스 연결과 저장, 코스 통째로 묶기가 되는지 한 번에 살핍니다. 현장에 나가시기 전에 한 번 누르십시오.",
    "기능 찾기" to "코스 탭의 기능 찾기나 설정의 기능 찾기에서 낱말(예: 사진, 대본, 승인, 지도)을 넣으면 그 기능이 있는 화면이 나오고, 누르면 바로 그 화면으로 갑니다.",
    "최고관리자 — 알림과 누구의 자리" to "최고관리자로 들어오면 코스 탭에 기다리는 가입 신청, 봐 달라는 코스, 승인 기다리는 시나리오 수가 나옵니다. 누구의 자리를 볼지에서 다른 현장영상해설사를 고르면 그분의 코스 목록과 코스를 그대로 보고 고칩니다. 내 자리로를 누르면 돌아옵니다.",
    "최고관리자 — 가입 신청 함과 명부" to "가입 신청 함에서 신청을 받아들이거나 거절하고, 넣을 반을 고르거나 모두 받아들입니다. 받아들이면 알려 드릴 글이 나오고 복사하거나 보낼 수 있습니다. 명부 관리에서 사람 넣기, 비밀번호 다시 주기, 막기와 다시 열기를 합니다.",
    "최고관리자 — 반·수업 진행판·채점표" to "반 관리에서 반을 만들고 사람을 넣고 빼며 지금 수업 반을 정합니다. 수업 진행판은 반 사람마다 지금 어느 단계, 어느 코스에서 무엇을 하는지, 막힌 곳과 도움 요청을 보여 주고, 30초마다 저절로 살피게 할 수 있습니다. 수업 채점표는 사람마다 코스를 훑어 걸린 것을 보여 주고 글로 복사합니다.",
    "최고관리자 — 협회 승인 보관소" to "협회 승인 보관소에서 올라온 시나리오를 보고 최종 승인(승인번호가 매겨짐), 돌려보내기(살펴볼 것이 미리 채워진 까닭 칸), 공개하기와 거두기, 워드와 소리 묶음 내려받기, 판 비교를 합니다. 제출된 최종본 모두 내려받기는 한 묶음으로 받습니다.",
    "최고관리자 — 봐 달라는 코스와 클에게 대본 맡기기" to "봐 달라는 코스에서 코스를 열면 그분 자리로 가서 그 코스를 엽니다. 다 보면 확인함으로 내립니다. 클에게 대본 맡기기는 코스를 연 뒤 몇 번부터 몇 번까지 나스로 맡기고, 초안이 오면 클 초안 넣기로 대본에 넣습니다.",
    "화면 안 보고 답사하기 (이어폰 단추·음량 단추)" to "답사 탭의 이어폰 단추로 답사하기를 켜면, 폰을 주머니에 넣고도 답사합니다. 이어폰 단추를 한 번 누르면 삐 소리 뒤에 현장 메모 녹음이 시작되고, 다시 한 번 누르면 끝나 고른 칸에 담깁니다(담는 칸은 현장 메모에서 고른 칸). 두 번 누르면 나침반 카메라가 열리고, 열린 뒤 두 번 누르면 한 장 찍습니다. 세 번 누르면 이동 구간 재기를 시작하거나 끝냅니다. 답사 탭과 나침반 카메라에서는 음량 크게 단추로 사진을 찍고, 작게 단추로 메모 녹음을 시작하고 끝냅니다. 앱이 알리는 말은 폰이 소리 내어 읽어 줍니다. 켜 두는 동안 다른 앱의 음악은 멈출 수 있습니다.",
    "걸으며 저절로 재기 (이동 구간 안내 초안)" to "답사 탭에서 여기서부터 다음 지점 시작을 누르면, 그 지점까지 걸어가는 이동 구간을 저절로 재기 시작합니다(경계를 적으면 저절로 재기 시작을 끄면 직접 시작). 처음 한 번 신체 활동을 허락해 주십시오. 폰을 손에 들고 걸으면 걸음 수, 꺾은 방향(출발할 때 바라본 쪽을 12시로 한 시계 방향), 계단 칸 수, 오르막과 내리막을 잽니다. 도착해서 도착 — 잰 것을 이동 구간 안내에 넣기를 누르면 「12시 방향으로 약 42걸음. 3시 방향으로 꺾어 약 20걸음, 그 사이 계단 약 12칸 오름」 같은 초안이 그 지점의 이동 구간 안내 칸 끝에 붙고, 이동 시간이 비어 있으면 걸린 분도 채웁니다. 다음 경계를 적어도 저절로 넣습니다. 계단과 오르막은 기압 센서가 있는 폰에서만 잽니다. 걸음과 계단은 어림이니 현장에서 확인해 고치십시오.",
    "판 기록 (최고관리자)" to "1.3.0판부터 앱에 들어오면 이 폰의 판, 빌드, 기기, 지난번에 난 오류 한 줄을 협회에 알립니다. 최고관리자는 코스 탭 최고관리자 도구의 판 기록에서 누가 아이폰·안드로이드의 어느 판을 쓰는지, 옛 판을 쓰는 분이 누구인지, 최근 오류가 무엇이었는지 봅니다.",
    "말로 대본 쓰기 (받아쓰기를 바로 대본으로)" to "지점 한 화면의 말로 대본 쓰기에서 넣을 칸(대본, 이동 구간 안내, 만져 볼 것, 조심할 것, 현장영상해설사 위치)을 고르고 말로 쓰기 시작을 누른 뒤 말하면, 말하는 대로 글이 됩니다. 처음 한 번 마이크를 허락해 주십시오. 끝 단추를 누르면 고른 칸 끝에 붙고 저절로 저장합니다. 「마침표」, 「쉼표」, 「물음표」, 「느낌표」라고 말하면 부호가, 「줄 바꿔」라고 말하면 새 줄이 들어갑니다. 「열두 시 방향」이라고 말하면 「12시 방향」으로 적고, 왼쪽이나 오른쪽이라는 말이 들어 있으면 시계 방향으로 고치시라고 알립니다. 오래 말해도 이어서 받아쓰며, 30초마다 폰에 남겨 두어 앱이 꺼져도 다음에 그 화면에서 끊긴 글 넣기로 넣을 수 있습니다. 답사 탭 이어폰 단추의 한 번 누름을 대본 받아쓰기로 고르면, 이어폰 단추(또는 답사 탭의 음량 작게 단추)를 한 번 눌러 지금 지점의 고른 칸에 말로 쓰고, 다시 한 번 눌러 넣습니다.",
    "말로 지점 채우기 (칸 저절로 나누기)" to "지점 한 화면의 「말로 대본 쓰기」에서 넣을 칸을 「저절로 나누기」로 고르고 「말로 쓰기 시작」을 누른 뒤 말하고 「끝」 단추를 누르면, 바로 붙이지 않고 아래 「말로 지점 채우기 · 메모 정리 · 규칙으로 고치기」에서 문장마다 알맞은 칸으로 나누어 「칸마다 이렇게 나뉩니다」를 먼저 알려 드립니다. 계단·턱·미끄럽·조심 같은 말은 조심할 것, 걸음·미터·걸어·돌아 같은 말은 이동 구간 안내, 만져·손으로·결이 같은 말은 만져 볼 것, 「저는 … 서 있겠습니다」는 현장영상해설사 위치, 나머지는 대본으로 갑니다. 말하는 중에 「조심할 것」, 「이동 구간」, 「만져 볼 것」, 「대본」처럼 칸 이름을 말하면 그다음 말은 그 칸으로 갑니다. 문장마다 칸을 바꿀 수 있고, 「붙이기」를 눌러야 붙습니다. 나눌 글 칸에 직접 쳐도 됩니다. 토큰(유료 AI)을 쓰지 않고 폰 안에서 나눕니다.",
    "메모 정리하기" to "지점 한 화면의 「말로 지점 채우기 · 메모 정리 · 규칙으로 고치기」에 받아쓴 현장 메모마다 「N번 메모 정리하기」 단추가 있습니다. 누르면 「어」, 「음」 같은 군말을 빼고, 잇달아 나온 같은 낱말을 하나로 줄이고, 「열두 시 방향」을 「12시 방향」으로 바꾸고 문장을 나누어 나눌 글에 넣은 뒤 칸 나누기를 먼저 알려 드립니다. 원래 메모와 녹음은 그대로 남습니다. 받아쓰기가 안 된 녹음은 아직 정리하지 못합니다.",
    "규칙으로 고치기" to "지점 한 화면의 「이 지점 규칙으로 고치기」 또는 「모든 지점 규칙으로 고치기」를 누르면, 확실한 것만 바꿀 곳을 먼저 하나씩 알려 드립니다. 왼쪽·왼편·좌측은 9시 방향으로, 오른쪽·오른편·우측은 3시 방향으로, 더듬어는 만져로, 말로 적은 시계 숫자는 숫자로 바꿉니다(좌측 상단·우측 하단과 「3시 쪽(오른쪽)」의 괄호 속은 그대로 둡니다). 「고치기」를 눌러야 바뀌고, 앞 글은 판 되돌리기에 남습니다. 「이쪽」, 「저쪽」, 「분면」처럼 뜻을 알아야 하는 것은 바꾸지 않고 손으로 고칠 곳으로 알려 드립니다. 금지어와 긴 문장은 지금처럼 글을 치는 동안 알림으로 알려 드립니다."
)
