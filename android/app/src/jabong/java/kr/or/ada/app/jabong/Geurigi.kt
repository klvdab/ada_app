// 안드로이드 자봉 — 점지도 그리기 엔진 (2.3.0, 빌드 261002-J1, 대표님 지시: 아이폰 자봉과 똑같이)
// 아이폰 자봉 JabongGeurigi.swift(2.2.0~2.3.0)와 같은 기록 모양(1초 줄 pts, 표시 marks, 걸음 줄 gs, 기기 정보 gigi)으로 그립니다.
// 웹 jeom_rec.js 를 걷어 내고 속까지 앱 — 화면이 꺼져도 알림 칸의 자봉(JabongService)이 붙들어 이어 그림.
// 1분마다, 표시를 남길 때마다, 앱이 뒤로 갈 때 저절로 저장. 앱이 꺼졌다 켜지면 그리던 길을 잠깐 멈춤으로 되살림.
// 261002-J1 아이폰과 맞춘 것: 자봉 번호를 길에 적음, 출발·도착 자리 주소를 저절로 적음(jeom.php a=jimyeong),
//   길을 접어들면 무슨 길인지 알려 드림(chatta.php a=gil, 15초마다·40미터 넘게 옮겼을 때), 말로 표시(받아쓰기), 폰이 여쭌 뒤 네·아니오를 말로도 들음,
//   문은 두 걸음 사이 두 번 찍어야 확실한 문, 계단 칸수 고치기, 탈것 거리를 킬로미터로, 그린 길 목록(다섯 개씩 보기)을 폰에 담음,
//   꺾임 여쭙기는 자이로가 없으면 나침반으로, 1초 줄에 걸음 빠르기(cad — 폰 걸음 센서로 최근 4초 셈), 지금 상태에 위성 형편.
// 2.11.0 봉사자 요청(이사장님 승인, 아이폰 자봉 2.11.0과 같음) — 계단 여쭙기 없앰, 꺾임 여쭙기 기본 끔, 단추에 없는 말도 말로 표시,
//   그린 길 올리기(jeom_olligi.php — 서버 점검 뒤 점지도 창고)와 지우기, 출발지·도착지 이름 직접 넣기, 안내 말소리 끄기를 그리기 화면에.
package kr.or.ada.app.jabong

import android.content.Context
import android.os.Handler
import android.os.Looper
import kr.or.ada.app.gilnun.EumJong
import kr.or.ada.app.gilnun.Eum
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.GeoreumGijun
import kr.or.ada.app.gilnun.Jindong
import kr.or.ada.app.gilnun.MalDeutgi
import kr.or.ada.app.gilnun.MalGeup
import kr.or.ada.app.gilnun.MalSajeon
import kr.or.ada.app.gilnun.NnGilButak
import kr.or.ada.app.gilnun.NnButak
import kr.or.ada.app.gilnun.MomSensor
import kr.or.ada.app.gilnun.Seoljeong
import kr.or.ada.app.gilnun.Sori
import kr.or.ada.app.gilnun.Wichi
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

object Geurigi {
    enum class Sangtae { SWIM, GEOREUM, MEOMCHUM }

    /** 표시 스물두 가지 — 아이폰·웹과 같음 */
    val MARKS = listOf("올라가는 계단 시작", "내려가는 계단 시작", "계단 끝", "오름턱", "내림턱", "횡단보도 건너기 시작", "횡단보도 건너기 끝",
        "9시 방향으로 꺾임", "3시 방향으로 꺾임", "점자블록 끊김", "문", "엘리베이터", "버스 정류장", "지하철 개찰구", "조심할 곳",
        "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림", "지하철 탐", "지하철 내림", "버스 탐", "버스 내림",
        // 2.20.0 (261010-A16, 이사장님 승인 2026-10-10 — 청계천 첫 따라 걷기 뒤) 낙상 주의 구간(어느 쪽인지 시계 방향으로)·길 폭·되돌아가는 곳
        "낙상 주의 시작 3시 쪽", "낙상 주의 시작 9시 쪽", "낙상 주의 시작 양쪽", "낙상 주의 끝", "길 폭 좁음", "길 폭 보통", "길 폭 넓음", "되돌아가는 곳",
        // 2.34.0 (261025-A30, 이사장님 승인 2026-10-25 — 박재욱 현장영상해설사 물음) 꺾임 하나(각도는 폰이 잼)·굽은 길
        "꺾임", "굽은 길 시작", "굽은 길 끝",
        // 2.34.0 점자블록 — 길은 가까운 길로 그리고, 점자블록은 있는지 없는지만 남김(이사장님 승인 2026-10-25)
        "점자블록 있음", "점자블록 다시 이어짐",
        // 2.40.0 (261126 이사장님 지시) 지점어 오르막·내리막 — 비탈이 시작되는 자리에서 누름
        "오르막", "내리막")
    /** 자주 쓰는 표시 — 겉에 크게 */
    /** 2.34.0 꺾임은 하나로 — 몇 시 방향인지는 폰의 회전 센서가 몸이 돈 만큼 재서 정함 */
    val JAJU = listOf("꺾임", "굽은 길 시작", "굽은 길 끝", "올라가는 계단 시작", "내려가는 계단 시작", "계단 끝", "횡단보도 건너기 시작", "횡단보도 건너기 끝", "문")
    class Jjak(val end: String, val kind: String, val up: String, val ride: Boolean)
    val PAIR = mapOf(
        "올라가는 계단 시작" to Jjak("계단 끝", "계단", "오르막", false),
        "내려가는 계단 시작" to Jjak("계단 끝", "계단", "내리막", false),
        "횡단보도 건너기 시작" to Jjak("횡단보도 건너기 끝", "횡단보도", "", false),
        "에스컬레이터 올라감" to Jjak("에스컬레이터 내림", "에스컬레이터", "오르막", true),
        "에스컬레이터 내려감" to Jjak("에스컬레이터 내림", "에스컬레이터", "내리막", true),
        "엘리베이터 탐" to Jjak("엘리베이터 내림", "엘리베이터", "", true),   // 2.45.0 (자봉 6단계) 역 안 — 높이로 몇 미터 오르내렸는지 잼
        "지하철 탐" to Jjak("지하철 내림", "지하철", "", true),
        "버스 탐" to Jjak("버스 내림", "버스", "", true)
    )
    /** 말로 남길 때 알아듣는 다른 말 — 아이폰 BYEOLCHING(웹 BYEOLCHING)과 같음 */
    val BYEOLCHING = mapOf(
        "꺾임" to "꺾임", "꺾어" to "꺾임", "꺾음" to "꺾임", "모퉁이" to "꺾임", "코너" to "꺾임",   // 2.34.0
        "굽은길" to "굽은 길 시작", "굽은길시작" to "굽은 길 시작", "곡선" to "굽은 길 시작", "굽은길끝" to "굽은 길 끝", "굽은길끝남" to "굽은 길 끝",
        "우회전" to "3시 방향으로 꺾임", "오른쪽" to "3시 방향으로 꺾임", "오른편" to "3시 방향으로 꺾임", "오른쪽으로" to "3시 방향으로 꺾임",
        "좌회전" to "9시 방향으로 꺾임", "왼쪽" to "9시 방향으로 꺾임", "왼편" to "9시 방향으로 꺾임", "왼쪽으로" to "9시 방향으로 꺾임",
        // 2.10.1 방향은 시계 방향으로(이사장님 지시) — 「3시」, 「3시 방향」, 「3시 방향으로」 모두 알아들음
        "1시" to "1시 방향으로 꺾임", "2시" to "2시 방향으로 꺾임", "3시" to "3시 방향으로 꺾임", "4시" to "4시 방향으로 꺾임", "5시" to "5시 방향으로 꺾임",
        "7시" to "7시 방향으로 꺾임", "8시" to "8시 방향으로 꺾임", "9시" to "9시 방향으로 꺾임", "10시" to "10시 방향으로 꺾임", "11시" to "11시 방향으로 꺾임",
        "1시방향" to "1시 방향으로 꺾임", "2시방향" to "2시 방향으로 꺾임", "3시방향" to "3시 방향으로 꺾임", "4시방향" to "4시 방향으로 꺾임", "5시방향" to "5시 방향으로 꺾임",
        "7시방향" to "7시 방향으로 꺾임", "8시방향" to "8시 방향으로 꺾임", "9시방향" to "9시 방향으로 꺾임", "10시방향" to "10시 방향으로 꺾임", "11시방향" to "11시 방향으로 꺾임",
        "1시방향으로" to "1시 방향으로 꺾임", "2시방향으로" to "2시 방향으로 꺾임", "3시방향으로" to "3시 방향으로 꺾임", "4시방향으로" to "4시 방향으로 꺾임", "5시방향으로" to "5시 방향으로 꺾임",
        "7시방향으로" to "7시 방향으로 꺾임", "8시방향으로" to "8시 방향으로 꺾임", "9시방향으로" to "9시 방향으로 꺾임", "10시방향으로" to "10시 방향으로 꺾임", "11시방향으로" to "11시 방향으로 꺾임",
        "올라가는계단" to "올라가는 계단 시작", "오르막계단" to "올라가는 계단 시작", "계단올라감" to "올라가는 계단 시작", "계단시작" to "올라가는 계단 시작",
        "내려가는계단" to "내려가는 계단 시작", "내리막계단" to "내려가는 계단 시작", "계단내려감" to "내려가는 계단 시작",
        "계단끝" to "계단 끝", "계단끝남" to "계단 끝", "계단다" to "계단 끝",
        "턱" to "오름턱", "오르막턱" to "오름턱", "올라가는턱" to "오름턱", "내리막턱" to "내림턱", "내려가는턱" to "내림턱",
        "횡단보도" to "횡단보도 건너기 시작", "건널목" to "횡단보도 건너기 시작", "횡단보도시작" to "횡단보도 건너기 시작", "건너기시작" to "횡단보도 건너기 시작",
        "횡단보도끝" to "횡단보도 건너기 끝", "건널목끝" to "횡단보도 건너기 끝", "다건넜어" to "횡단보도 건너기 끝", "건너기끝" to "횡단보도 건너기 끝",
        "점자블록" to "점자블록 끊김", "블록끊김" to "점자블록 끊김", "점자블록끊김" to "점자블록 끊김", "점자블록끊어짐" to "점자블록 끊김", "점자블록없음" to "점자블록 끊김",
        "점자블록있음" to "점자블록 있음", "점자블록시작" to "점자블록 있음", "점자블록이어짐" to "점자블록 다시 이어짐", "점자블록다시" to "점자블록 다시 이어짐", "점자블록다시이어짐" to "점자블록 다시 이어짐",
        "문" to "문", "출입문" to "문", "입구" to "문",
        "엘리베이터" to "엘리베이터", "승강기" to "엘리베이터",
        "정류장" to "버스 정류장", "버스정류장" to "버스 정류장",
        "개찰구" to "지하철 개찰구", "조심" to "조심할 곳", "위험" to "조심할 곳", "조심할곳" to "조심할 곳",
        "에스컬레이터올라감" to "에스컬레이터 올라감", "에스컬레이터내려감" to "에스컬레이터 내려감", "에스컬레이터내림" to "에스컬레이터 내림",
        "지하철탐" to "지하철 탐", "지하철탔어" to "지하철 탐", "지하철내림" to "지하철 내림", "지하철내렸어" to "지하철 내림",
        "버스탐" to "버스 탐", "버스탔어" to "버스 탐", "버스내림" to "버스 내림", "버스내렸어" to "버스 내림",
        // 2.20.0 낙상 주의·길 폭·되돌아가는 곳
        "낙상주의3시쪽" to "낙상 주의 시작 3시 쪽", "3시쪽낙상" to "낙상 주의 시작 3시 쪽", "낙상3시쪽" to "낙상 주의 시작 3시 쪽",
        "낙상주의9시쪽" to "낙상 주의 시작 9시 쪽", "9시쪽낙상" to "낙상 주의 시작 9시 쪽", "낙상9시쪽" to "낙상 주의 시작 9시 쪽",
        "낙상주의양쪽" to "낙상 주의 시작 양쪽", "양쪽낙상" to "낙상 주의 시작 양쪽", "낙상주의" to "낙상 주의 시작 양쪽", "낙상" to "낙상 주의 시작 양쪽",
        "낙상주의끝" to "낙상 주의 끝", "낙상끝" to "낙상 주의 끝", "낙상구간끝" to "낙상 주의 끝",
        "길폭좁음" to "길 폭 좁음", "좁은길" to "길 폭 좁음", "길이좁아" to "길 폭 좁음", "길좁음" to "길 폭 좁음",
        "길폭보통" to "길 폭 보통", "보통길" to "길 폭 보통", "길폭넓음" to "길 폭 넓음", "넓은길" to "길 폭 넓음", "길이넓어" to "길 폭 넓음", "길넓음" to "길 폭 넓음",
        "되돌아가는곳" to "되돌아가는 곳", "유턴" to "되돌아가는 곳", "돌아서는곳" to "되돌아가는 곳", "되돌아감" to "되돌아가는 곳",
        // 2.40.0 오르막·내리막
        "오르막" to "오르막", "오르막길" to "오르막", "오르막시작" to "오르막", "올라가는길" to "오르막", "비탈오름" to "오르막",
        "내리막" to "내리막", "내리막길" to "내리막", "내리막시작" to "내리막", "내려가는길" to "내리막", "비탈내림" to "내리막",
        // 2.42.0 말하며 걷기 — 평소 말투(「계단 올라가요」 「건널목 건너요」 「3시로 꺾어요」)도 알아들음
        "계단올라가" to "올라가는 계단 시작", "계단을올라가" to "올라가는 계단 시작", "계단내려가" to "내려가는 계단 시작", "계단을내려가" to "내려가는 계단 시작",
        "계단다올라" to "계단 끝", "계단다내려" to "계단 끝", "계단끝이" to "계단 끝",
        "횡단보도건너" to "횡단보도 건너기 시작", "건널목건너" to "횡단보도 건너기 시작", "다건넜" to "횡단보도 건너기 끝",
        "1시로" to "1시 방향으로 꺾임", "2시로" to "2시 방향으로 꺾임", "3시로" to "3시 방향으로 꺾임", "4시로" to "4시 방향으로 꺾임", "5시로" to "5시 방향으로 꺾임",
        "7시로" to "7시 방향으로 꺾임", "8시로" to "8시 방향으로 꺾임", "9시로" to "9시 방향으로 꺾임", "10시로" to "10시 방향으로 꺾임", "11시로" to "11시 방향으로 꺾임",
        "문앞" to "문", "턱올라" to "오름턱", "턱내려" to "내림턱", "점자블록이끊" to "점자블록 끊김", "굽은길이끝" to "굽은 길 끝"
    )

    /** 2.10.0 jari·malo — 말로 찍은 표시를 되물을 때 말한 순간의 자리 */
    class Mureum(val mal: String, val ne: String, val jariI: Int, val ttae: Long, val jari: JSONObject? = null, val malo: Boolean = false) {
        val danchu: String get() = "네 — $ne"
    }

    var sangtae = Sangtae.SWIM; private set
    /** 2.45.0 (자봉 6단계) 지금 그리는 길이 지하철역 안 길인가 — 그린 길에 yeok 이 있으면 */
    val yeokMode: Boolean get() = gil?.has("yeok") == true
    var mureum: Mureum? = null; private set
    var allim = ""; private set
    var malDeutneun = false; private set
    /** 2.11.0 올리는 중 */
    var olliJung = false; private set
    /** 2.11.0 방금 마친 길(올리기 단추를 안내 바로 아래에) */
    var majimakId: String? = null; private set
    /** 2.11.0 꺾임 여쭙기 — 봉사자 요청으로 기본 끔 */
    /** 2.35.0 (261026-A31, 이사장님 승인 2026-10-26 「1」) 꺾임·굽은 길 저절로 남기기 — 처음값 켬 */
    fun kkeokJadong(c: Context): Boolean = c.getSharedPreferences("jabong", Context.MODE_PRIVATE).getBoolean("jb.kkeokJadong", true)
    fun kkeokJadongKyeogi(c: Context, v: Boolean) { c.getSharedPreferences("jabong", Context.MODE_PRIVATE).edit().putBoolean("jb.kkeokJadong", v).apply() }
    /** 2.35.0 저절로 남긴 마지막 때 — 30초 동안 「방금 저절로 남긴 표시 빼기」 단추를 보임 */
    var jadongMa = 0L; private set
    private var jadongMaSt: List<Int> = emptyList()
    /** 2.35.0 몸이 돌기 시작한 구간 — 점 번호, 그때 돈 각도 누계, 걸음 */
    private var dolGugan: Triple<Int, Double, Int>? = null
    private var gojeongSu = 0
    fun kkeokMutgi(c: Context): Boolean = c.getSharedPreferences("jabong", Context.MODE_PRIVATE).getBoolean("jb.kkeokMutgi", false)
    fun kkeokMutgiKyeogi(c: Context, v: Boolean) { c.getSharedPreferences("jabong", Context.MODE_PRIVATE).edit().putBoolean("jb.kkeokMutgi", v).apply() }
    /** 화면을 다시 그릴 곳 */
    var bakkwim: (() -> Unit)? = null

    private var ctx: Context? = null
    private var gil: JSONObject? = null
    private var pts = JSONArray()
    private var marks = JSONArray()
    private var gs = JSONArray()
    /** 그린 길(새것이 앞) — 폰에 담아 둠 */
    var geurinGil = JSONArray(); private set
    private var sijakMs = 0L
    private var stGijun = 0
    /** 자봉 2.18.0 (261010-A14, 이사장님 승인 2026-10-10 — 이다현 님 신고) 걷기를 시작한 뒤 15초 동안 폰 걸음 센서 걸음을 몸 센서 걸음과 견줌.
     *  폰 걸음 센서가 시작 전에 쌓아 둔 걸음을 한꺼번에 보내 출발하자마자 수십 걸음이 얹히던 일 — 그 헛걸음은 기준에 더해 뺌 */
    private var gijunBoneun = 0L
    private var st2Gijun = -1
    private var gijunGeomsa: GeoreumGijun? = null
    private var meomchumSt0 = 0
    private var openPair: JSONObject? = null   // name, st, lat, lon, idx, t, pi
    /** 2.20.0 열려 있는 낙상 주의 구간(name, st, lat, lon, idx) — 계단·건널목 짝과 따로 셈(구간 안에 계단이 있어도 됨) */
    private var nakOpen: JSONObject? = null
    private var rideMode = ""
    private var majimakMureum = 0L
    private var majimakKkeokim = 0L
    /** 2.34.0 (261025-A30) 「꺾임」을 누른 뒤 몸이 돈 각도를 재는 중 — idx, dg0, h0, t0, dgMa, hMa, tMa */
    private var kkeokJaegi: JSONObject? = null
    /** 2.34.0 폰이 잰 마지막 꺾임(idx, t) — 30초 안에 말로 「2시」처럼 말씀하시면 새로 남기지 않고 이것을 고침 */
    private var jaenKkeok: Pair<Int, Long>? = null
    /** 2.34.0 열려 있는 굽은 길 — idx, dg0, h0, st, lat, lon */
    private var gubeunOpen: JSONObject? = null
    private var gilJari: Pair<Double, Double>? = null
    private var gilIreum = ""
    private var gilMutneunJung = false
    private val main = Handler(Looper.getMainLooper())
    private var tickR: Runnable? = null
    private var jeojangR: Runnable? = null

    private fun jigeumPail(): File? = ctx?.let { File(it.filesDir, "jabong_geurigi_jigeum.json") }
    private fun mokPail(): File? = ctx?.let { File(it.filesDir, "jabong_geurin_gil.json") }

    /** 앱이 켜질 때 — 그린 길 목록을 읽고, 그리다 꺼졌으면 멈춤으로 되살림 */
    fun junbi(c: Context) {
        if (ctx != null) return
        ctx = c.applicationContext
        try { mokPail()?.takeIf { it.exists() }?.let { geurinGil = JSONArray(it.readText()) } } catch (e: Exception) {}
        try {
            val f = jigeumPail()
            if (f != null && f.exists()) {
                val g = JSONObject(f.readText())
                if (!g.has("kkeut")) {
                    gil = g; pts = g.optJSONArray("pts") ?: JSONArray(); marks = g.optJSONArray("marks") ?: JSONArray(); gs = g.optJSONArray("gs") ?: JSONArray()
                    malgirok = g.optJSONArray("malgirok") ?: JSONArray()   // 2.42.0
                    sijakMs = (g.optDouble("sijak_unix", System.currentTimeMillis() / 1000.0) * 1000).toLong()
                    sangtae = Sangtae.MEOMCHUM
                    allim = "그리던 길이 남아 있습니다. 다시 걷기를 누르시면 이어 그리고, 다 걸었습니다를 누르시면 여기까지로 마칩니다."
                    // 2.39.0 (261126, 이사장님이 전화 뒤 그리던 길이 사라진 줄 아셨음) 남은 길을 글로만 두지 않고 말로도 알림
                    val m = allim
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ Sori.mal(m, MalGeup.ANNAE) }, 3000)
                    Girok.namgi("jb_iieo_namum", mapOf("jari" to pts.length()))
                }
            }
        } catch (e: Exception) {}
    }

    // MARK: 셈

    private val georeum: Int get() = maxOf(0, Wichi.georeumSu - stGijun)
    private val chobun: Int get() = ((System.currentTimeMillis() - sijakMs) / 1000).toInt()
    private fun r1(v: Double) = Math.round(v * 10) / 10.0

    private fun heotgeoreumBaegi() {
        if (gijunBoneun == 0L) return
        if (System.currentTimeMillis() > gijunBoneun) { gijunBoneun = 0L; gijunGeomsa = null; return }
        // 1) 사람이 걸을 수 없는 빠르기로 늘어난 걸음(1초에 2.5걸음 넘게)
        gijunGeomsa?.let { val n = it.geomsa(); if (n > 0) stGijun += n }
        if (!MomSensor.dollyeo) return
        // 2) 몸 센서 걸음보다 훨씬 많이 늘어난 걸음
        if (st2Gijun < 0) { st2Gijun = MomSensor.georeumSu; return }
        val manbo = Wichi.georeumSu - stGijun
        val mom = MomSensor.georeumSu - st2Gijun
        val neom = manbo - mom
        // 몸 센서는 처음 몇 걸음을 늦게 알아채므로 넉넉히 — 몸 센서 걸음의 두 배보다 10걸음 넘게 많고, 차이가 15걸음 넘을 때만
        if (neom > 15 && manbo > mom * 2 + 10) {
            stGijun += neom
            gijunBoneun = 0L; gijunGeomsa = null
            Girok.namgi("jb_heotgeoreum", mapOf("neom" to neom, "manbo" to manbo))
        }
    }

    private fun gijunBogiSijak() {
        gijunBoneun = System.currentTimeMillis() + 15000
        gijunGeomsa = GeoreumGijun()
        st2Gijun = if (MomSensor.dollyeo) MomSensor.georeumSu else -1
    }

    private fun jigeumJari(): JSONObject {
        heotgeoreumBaegi()
        val p = JSONObject()
        p.put("t", chobun); p.put("st", georeum)
        if (Wichi.nachimban >= 0 && !yeokMode) p.put("h", r1(Wichi.nachimban))   // 2.45.0 역 안은 쇠붙이로 나침반이 틀려 회전 센서만 씀
        Wichi.jigeum?.let { w ->
            if (System.currentTimeMillis() - w.ttae < 15000) { p.put("lat", w.lat); p.put("lon", w.lon); p.put("acc", r1(w.ochae)) }
        }
        MomSensor.nopi?.let { p.put("ralt", r1(it)) }
        if (rideMode.isNotEmpty()) p.put("m", rideMode)
        if (MomSensor.dollyeo) {
            MomSensor.hapseong?.let { p.put("hy", r1(it)) }
            p.put("st2", MomSensor.georeumSu)
            p.put("st3", MomSensor.gamjiSu)
            p.put("dg", r1(MomSensor.nujeokDol))
            MomSensor.sangtae?.let { p.put("sa", it) }
        }
        // 걸음 빠르기(1초에 몇 걸음) — 아이폰은 만보기가 알려 주고, 안드로이드는 폰 걸음 센서로 최근 4초를 셈
        val n = pts.length()
        if (n >= 4) {
            val ap = pts.optJSONObject(n - 4)
            if (ap != null && !ap.has("cut")) {
                val sai = chobun - ap.optInt("t")
                if (sai > 0) p.put("cad", Math.round((georeum - ap.optInt("st")).toDouble() / sai * 100) / 100.0)
            }
        }
        return p
    }

    // MARK: 2.42.0 (261129-A39) 말하며 걷기 — 마이크는 켜 두고 말소리가 날 때만 받아써서 표시로(JbMalgeotgi)

    /** 걸으며 한 말 기록(단추에 없는 말) — t, st, mal */
    private var malgirok = JSONArray()
    /** 말로 남긴 표시의 짧은 알림 — 말하지 않고 소리·진동만 */
    private var jjalge = false
    /** 2.45.0 (자봉 6단계) 점자블록 갈림 뒤 12초 동안 들은 말은 갈래 설명(9시 쪽 화장실 등)으로 그 표시에 붙임 */
    private var garaeDaegi: Pair<Int, Long>? = null
    /** 2.45.0 역 안에서 승강장 표시를 남기면 — 화면 쪽이 문 번호 저절로 읽기를 켬 */
    var seungGangjang: (() -> Unit)? = null

    /** 말을 시작한 순간의 자리(걷는 중일 때만) */
    fun jariJapgi(): JSONObject? = if (sangtae == Sangtae.GEOREUM && gil != null) jigeumJari() else null

    private fun malgeotgiKyeogi() { val c = ctx ?: return; if (JbMalgeotgi.sseunda(c)) JbMalgeotgi.sijak(c) }

    /** 받아쓴 말 하나 — 표시 이름이면 그 자리에 남기고 단추에 불, 「아니야」면 방금 말로 남긴 표시 빼기, 그 밖은 말 기록 */
    fun malgeotgiBadeum(alts: List<String>, jari: JSONObject?) {
        if (sangtae != Sangtae.GEOREUM || gil == null) return
        val z = MalSajeon.ttuk(alts.firstOrNull() ?: "")
        if (z.isEmpty()) return
        val p = jari ?: jigeumJari()
        // 2.45.0 갈래 설명 — 점자블록 갈림을 남긴 뒤 12초 안에 하신 말
        garaeDaegi?.let { (gi, gt) ->
            if (System.currentTimeMillis() - gt < 12000 && !(z.length <= 6 && (z.startsWith("아니") || z.startsWith("취소")))) {
                garaeDaegi = null
                val gm = marks.optJSONObject(gi)
                if (gm != null && gm.optString("name") == "점자블록 갈림") {
                    val mal = (alts.firstOrNull() ?: "").trim().take(80)
                    gm.put("garae", if (gm.has("garae")) gm.optString("garae") + ", " + mal else mal)
                    jeojang()
                    Eum.naegi(EumJong.HWAKSIN); Jindong.hagi("short")
                    Girok.namgi("jb_garae", mapOf("mal" to mal))
                    allim = "갈래를 적었습니다. $mal"; bakkwim?.invoke()
                    return
                }
            } else if (System.currentTimeMillis() - gt >= 12000) garaeDaegi = null
        }
        if (z.length <= 6 && (z.startsWith("아니") || z.startsWith("취소") || z.startsWith("지워") || z.startsWith("잘못"))) {
            // 2.44.0 폰이 30초 안에 저절로 찾은 꺾임·계단 끝이 말로 남긴 것보다 나중이면 그것을 뺌
            val maMalo = (0 until marks.length()).mapNotNull { marks.optJSONObject(it) }.filter { it.optBoolean("malo") }.maxOfOrNull { it.optInt("t") } ?: -1
            if (jadongMa > 0L && System.currentTimeMillis() - jadongMa < 30000 && (maMalo < 0 || chobun - maMalo > (System.currentTimeMillis() - jadongMa) / 1000)) {
                Eum.naegi(EumJong.TTAENG); Jindong.hagi("long")
                jadongBbaegi()
                return
            }
            for (i in marks.length() - 1 downTo 0) {
                val m = marks.optJSONObject(i) ?: continue
                if (m.optBoolean("malo") && chobun - m.optInt("t") <= 30) {
                    val nm = m.optString("name")
                    pyosiBbaegi(i); jeojang()
                    Eum.naegi(EumJong.TTAENG); Jindong.hagi("long")
                    Girok.namgi("jb_malgeotgi_bbaegi", mapOf("name" to nm))
                    allim = "${nm} 표시를 뺐습니다."; bakkwim?.invoke()
                    return
                }
            }
            return
        }
        val ireum = malChatgi(alts)
        if (ireum == null) {
            malgirok.put(JSONObject().apply { put("t", p.optInt("t")); put("st", p.optInt("st")); put("mal", (alts.firstOrNull() ?: "").trim().take(80)) })
            gil?.put("malgirok", malgirok)
            jeojang()
            return
        }
        JbMalgeotgi.bulKyeogi(bulDanchu(ireum))
        Eum.naegi(EumJong.HWAKSIN); Jindong.hagi("short")
        Girok.namgi("jb_malgeotgi_pyosi", mapOf("name" to ireum))
        val n0 = marks.length()
        jjalge = true
        try { pyosi(ireum, p, malo = true) } finally { jjalge = false }
        // 표시가 남지 않은 까닭(짝이 없음 등)은 말로 알림
        if (marks.length() == n0 && allim.isNotEmpty()) Sori.mal(allim, MalGeup.ANNAE)
    }

    /** 큰 단추판에 있는 단추 가운데 불을 켤 것 — 몇 시 방향 꺾임은 꺾임 단추로 */
    fun bulDanchu(ireum: String): String {
        if (yeokMode) { val d = JbYeok.danchuIreum(ireum); if (d in JbYeok.KEUN_DANCHU) return d }   // 2.45.0 역 안 단추판
        return if (ireum in KEUN_DANCHU) ireum else if (ireum.endsWith("방향으로 꺾임")) "꺾임" else ireum
    }

    /** 걷는 화면의 큰 단추 — 단추 글자가 곧 말로 할 말 */
    val KEUN_DANCHU = listOf("꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임", "되돌아가는 곳",
        "올라가는 계단 시작", "내려가는 계단 시작", "계단 끝", "횡단보도 건너기 시작", "횡단보도 건너기 끝",
        "굽은 길 시작", "굽은 길 끝", "오르막", "내리막", "오름턱", "내림턱", "점자블록 끊김", "문", "조심할 곳")

    private fun momKyeogi() {
        val c = ctx ?: return
        MomSensor.georeumNal = { g -> if (sangtae == Sangtae.GEOREUM) gs.put(g.json()) }
        MomSensor.nachimbanNeogi(Wichi.nachimban)
        val n0 = if (gs.length() > 0) gs.getJSONObject(gs.length() - 1).optInt("n", 0) else 0
        var dol0 = 0.0
        for (i in pts.length() - 1 downTo 0) { val o = pts.getJSONObject(i); if (o.has("dg")) { dol0 = o.getDouble("dg"); break } }
        MomSensor.kyeogi(c, n0, dol0, (System.currentTimeMillis() - sijakMs) / 1000.0)
        JabongService.kyeogi(c)
    }

    // MARK: 시작·멈춤·끝

    /** 그리기 시작 — 보폭이 있어야 함 */
    /** 2.14.0 그리러 가기로 정한 길손님 부탁(번호, 출발지, 도착지) — 다음 걷기에 이름이 들어가고, 점검을 통과해 올리면 저절로 다 그렸습니다 */
    val butak: Triple<String, String, String>?
        get() {
            val d = ctx?.getSharedPreferences("jabong", Context.MODE_PRIVATE) ?: return null
            val i = d.getString("jb.butak.id", "") ?: ""
            return if (i.isEmpty()) null else Triple(i, d.getString("jb.butak.sin", "") ?: "", d.getString("jb.butak.min", "") ?: "")
        }
    fun butakJeonghagi(id: String, sin: String, min: String, mlat: Double = 0.0, mlon: Double = 0.0) {
        ctx?.getSharedPreferences("jabong", Context.MODE_PRIVATE)?.edit()?.putString("jb.butak.id", id)?.putString("jb.butak.sin", sin)?.putString("jb.butak.min", min)
            ?.putString("jb.butak.mlat_s", if (mlat != 0.0 || mlon != 0.0) "$mlat" else "")?.putString("jb.butak.mlon_s", "$mlon")?.apply()   // 2.21.0 AI 밑그림
    }
    fun butakGeumanduggi() { ctx?.getSharedPreferences("jabong", Context.MODE_PRIVATE)?.edit()?.remove("jb.butak.id")?.remove("jb.butak.mlat_s")?.apply() }
    /** 2.22.0 보완하기로 정한 보완 부탁(번호, 출발지, 도착지) — 다음 걷기에 출발지·도착지 이름이 보완 부탁과 같게(같은 이름으로 올려 점검을 통과하면 보완 완료). 아이폰 2.21.0과 같음 */
    val bowan: Triple<String, String, String>?
        get() {
            val d = ctx?.getSharedPreferences("jabong", Context.MODE_PRIVATE) ?: return null
            val i = d.getString("jb.bowan.id", "") ?: ""
            return if (i.isEmpty()) null else Triple(i, d.getString("jb.bowan.from", "") ?: "", d.getString("jb.bowan.to", "") ?: "")
        }
    fun bowanJeonghagi(id: String, from: String, to: String) {
        butakGeumanduggi()   // 부탁 길과 겹치지 않게
        ctx?.getSharedPreferences("jabong", Context.MODE_PRIVATE)?.edit()?.putString("jb.bowan.id", id)?.putString("jb.bowan.from", from)?.putString("jb.bowan.to", to)?.apply()
        Girok.namgi("jb_bowanhagi", mapOf("id" to id))
    }
    fun bowanGeumanduggi() { ctx?.getSharedPreferences("jabong", Context.MODE_PRIVATE)?.edit()?.remove("jb.bowan.id")?.apply() }
    /** 2.21.0 부탁 길 도착 좌표 — AI 밑그림 */
    val butakMok: Pair<Double, Double>?
        get() {
            val d = ctx?.getSharedPreferences("jabong", Context.MODE_PRIVATE) ?: return null
            if ((d.getString("jb.butak.id", "") ?: "").isEmpty()) return null
            val a = (d.getString("jb.butak.mlat_s", "") ?: "").toDoubleOrNull() ?: return null
            val o = (d.getString("jb.butak.mlon_s", "") ?: "").toDoubleOrNull() ?: return null
            return Pair(a, o)
        }
    private val mitAllimDoen = HashSet<Int>()

    fun sijak(chulbal: String = "", yeok: JSONObject? = null, dochak: String = "") {
        val c = ctx ?: return
        if (!Seoljeong.bopokJaem || Seoljeong.bopok <= 0.2) {
            alrigi("먼저 보폭을 재 주십시오. 점지도의 걸음 수가 정확하려면 그리시는 분의 보폭이 꼭 있어야 합니다."); return
        }
        sijakMs = System.currentTimeMillis()
        pts = JSONArray(); marks = JSONArray(); gs = JSONArray()
        gil = JSONObject().apply {
            put("id", "JA" + sijakMs / 1000)
            put("sijak", sijakMs / 1000.0 - 978307200.0)      // 아이폰 기록과 같은 기준(2001년 1월 1일부터 초)
            put("sijak_unix", sijakMs / 1000.0)
            put("from", ""); put("to", "")
            put("bopok", Seoljeong.bopok); put("bopokMode", Seoljeong.bopokMode)   // 2.15.0 (점검) 아이폰처럼 혼자(honja)·동반자(dongban) — 예전엔 늘 "jaem" 으로 박혀 있었음
            put("beonho", JabongNae.beonho); put("georeum", 0); put("olim", false); put("meomchum", false)
            put("gigi", MomSensor.gigiJeongbo(c))
            // 2.43.0 보폭을 어떻게 얻었나(세 번 잼·키 어림·직접 넣음)와 세 번 잰 기록 — 협회가 길손님 빠르기에 맞춰 거리를 고칠 때 씀
            put("bopokGeunwon", JbBopok.geunwon(c)); JbBopok.sebeon(c)?.let { put("bopok3", it) }
            put("neungryeok", JbNeungryeok.salpigi(c))   // 2.43.0 폰 기능 조용히 남김(화면에는 말하지 않음)
            if (yeok != null) { put("yeok", yeok); if (dochak.isNotEmpty()) put("to", dochak.take(40)) }   // 2.45.0 (자봉 6단계) 지하철역 안 — 정해진 자리에서 정해진 자리까지
        }
        stGijun = Wichi.georeumSu
        openPair = null; nakOpen = null; rideMode = ""; mureum = null
        kkeokJaegi = null; jaenKkeok = null; gubeunOpen = null   // 2.34.0
        gilJari = null; gilIreum = ""
        majimakId = null
        var cb = chulbal.trim().take(40)
        val bt = butak
        if (bt != null) {   // 2.14.0 길손님 부탁 길 — 출발지·도착지 이름을 부탁대로
            gil?.put("butakId", bt.first)
            if (cb.isEmpty() && !NnButak.wiseongJari(bt.second)) cb = bt.second.take(40)   // 2.22.0 위성 위치로 남긴 출발지는 이름으로 쓰지 않음(출발 자리 주소를 저절로)
            if (bt.third.isNotEmpty()) gil?.put("to", bt.third.take(40))
        }
        val bw = if (bt == null) bowan else null
        if (bw != null) {   // 2.22.0 보완하기 — 출발지·도착지 이름을 보완 부탁과 같게
            if (cb.isEmpty()) cb = bw.second.take(40)
            if (bw.third.isNotEmpty()) gil?.put("to", bw.third.take(40))
        }
        if (cb.isNotEmpty()) gil?.put("from", cb)   // 2.11.0 봉사자가 넣은 출발지 이름이 먼저
        sangtae = Sangtae.GEOREUM
        malgirok = JSONArray(); gil?.put("malgirok", malgirok)
        dolligi()
        momKyeogi()
        gijunBogiSijak()
        malgeotgiKyeogi()
        Girok.namgi("jb_geurigi_sijak", mapOf("id" to gil?.optString("id")))
        if (yeok != null) {   // 2.45.0 역 안 — 시작 안내를 역 안 것으로
            Girok.namgi("jb_yeok_sijak", mapOf("yeok" to yeok.optString("ireum"), "tomak" to yeok.optString("toMak")))
            alrigi("지하철역 안, ${cb}에서 ${dochak}까지 그립니다. 걷기 시작했습니다. 역 안은 위성이 닿지 않아 걸음과 회전 센서, 높이로만 그립니다. 폰을 가슴 앞에 바로 들고 평소 걸음으로 걸으십시오. 개찰구, 계단, 에스컬레이터, 엘리베이터에 닿는 순간 표시를 남겨 주십시오. 승강장에서는 가장자리 쪽으로 걷지 마시고 점자블록 안쪽으로 걸어 주십시오." + (if (ctx?.let { JbMalgeotgi.sseunda(it) } == true) " 마이크가 켜졌습니다. 단추에 적힌 말로 말씀하셔도 표시가 남습니다." else ""))
        } else
        alrigi((if (bt != null) "길손님 부탁 길, ${if (NnButak.wiseongJari(bt.second)) "출발 자리" else bt.second}에서 ${bt.third}까지 그립니다. " else if (bw != null) "보완 길, ${bw.second}에서 ${bw.third}까지 다시 그립니다. " else "") + "걷기 시작했습니다. 평소 걸음으로 걸으시고, 꺾이는 곳과 계단, 건널목, 문에 닿는 순간 표시를 남겨 주십시오." + (if (ctx?.let { JbMalgeotgi.sseunda(it) } == true) " 마이크가 켜졌습니다. 단추에 적힌 말로 말씀하셔도 표시가 남습니다." else ""))
        // 출발한 자리 주소를 저절로 적음 — 2.11.0 봉사자가 이름을 넣었으면 그대로 둠
        val w = Wichi.jigeum
        if (w != null && cb.isEmpty()) {
            val id = gil?.optString("id") ?: ""
            JbTongsin.juso(w.lat, w.lon) { j ->
                if (j == null || gil?.optString("id") != id || (gil?.optString("from", "") ?: "").isNotEmpty()) return@juso
                gil?.put("from", j)
                jeojang()
                Sori.mal("출발한 자리는 ${j}입니다.", MalGeup.JEONGBO)
            }
        }
        jeojang()
        mitAllimDoen.clear()
        mitBatgiSijak()   // 2.21.0 부탁 길이면 AI 밑그림을 받아 꺾는 곳을 미리 알림
    }

    /** 2.21.0 AI 밑그림 받기 — 부탁 길(도착 좌표가 있을 때)만, 지금 자리에서 */
    private fun mitBatgiSijak() {
        val mok = butakMok ?: return
        val w = Wichi.jigeum ?: return
        val id = gil?.optString("id") ?: return
        JbMit.batgi(w.lat, w.lon, mok.first, mok.second) { m ->
            if (m == null || gil?.optString("id") != id) return@batgi
            gil?.put("mit", m)
            jeojang()
            Girok.namgi("jb_mit_batgi", mapOf("geori" to m.optInt("geori"), "kkeok" to (m.optJSONArray("kkeok")?.length() ?: 0)))
            val kyeojim = ctx?.let { JbMit.allimKyeojim(it) } ?: true
            Sori.mal(JbMit.mal(m, Wichi.nachimban) + (if (kyeojim) " 꺾는 곳 15미터 앞에서 한 번씩 미리 알려 드립니다." else ""), MalGeup.JEONGBO)
        }
    }

    /** 2.21.0 걷는 동안 밑그림 꺾는 곳 15미터 앞 한 번 알림 */
    private fun mitBoda() {
        val c = ctx ?: return
        if (!JbMit.allimKyeojim(c) || rideMode.isNotEmpty() || mureum != null) return
        val kk = gil?.optJSONObject("mit")?.optJSONArray("kkeok") ?: return
        val w = Wichi.jigeum ?: return
        if (System.currentTimeMillis() - w.ttae > 5000 || w.ochae > 25) return
        for (i in 0 until kk.length()) {
            if (i in mitAllimDoen) continue
            val k = kk.getJSONObject(i)
            val d = Wichi.geori(w.lat, w.lon, k.optDouble("lat"), k.optDouble("lon"))
            if (d > 15) continue
            for (j in 0..i) mitAllimDoen.add(j)   // 앞 꺾는 곳을 건너뛰었으면 함께 알린 것으로
            Girok.namgi("jb_mit_allim", mapOf("i" to i, "m" to d.roundToInt()))
            Sori.mal("밑그림으로는 약 ${maxOf(5, d.roundToInt())}미터 앞에서 ${k.optInt("sigye")}시 방향으로 꺾습니다. 실제 길을 보고 꺾이는 그 자리에서 표시해 주십시오.", MalGeup.JEONGBO)
            return
        }
    }

    /** 2.21.0 다 걸은 뒤 밑그림과 견주기 — 부탁 길이 아니면 출발과 도착 자리로 밑그림을 받아 견줌(막지 않음) */
    private fun mitGyeonjugi(id: String) {
        val g = gilChatgi(id) ?: return
        val ps = g.optJSONArray("pts") ?: return
        val mk = g.optJSONArray("marks") ?: JSONArray()
        val jj = (0 until ps.length()).mapNotNull { ps.optJSONObject(it) }.filter { it.has("lat") && it.optDouble("acc", 99.0) <= 30 }
        val majo: (JSONObject) -> Unit = { m ->
            val (e, p) = JbMit.gyeonjugi(ps, mk, m)
            gilChatgi(id)?.let { o -> o.put("mit", m); o.put("mitEotgan", e); o.put("mitPajim", p) }
            mokJeojang()
            Girok.namgi("jb_mit_gyeonjum", mapOf("id" to id, "eotgan" to e.length(), "pajim" to p.length()))
            Sori.mal(JbMit.gyeolgwaMal(e, p), MalGeup.JEONGBO)
            bakkwim?.invoke()
        }
        val m0 = g.optJSONObject("mit")
        if (m0 != null) { majo(m0); return }
        if (jj.size < 2) return
        val a = jj.first(); val b = jj.last()
        if (Wichi.geori(a.optDouble("lat"), a.optDouble("lon"), b.optDouble("lat"), b.optDouble("lon")) < 30) return
        JbMit.batgi(a.optDouble("lat"), a.optDouble("lon"), b.optDouble("lat"), b.optDouble("lon")) { m -> if (m != null) majo(m) }
    }

    /** 2.21.0 어긋난 구간의 까닭 적기 */
    fun kkadakJeokgi(id: String, k: Int, t: String) {
        val e = gilChatgi(id)?.optJSONArray("mitEotgan")?.optJSONObject(k) ?: return
        e.put("kkadak", t)
        mokJeojang()
        Girok.namgi("jb_mit_kkadak", mapOf("id" to id, "k" to k))
        alrigi("까닭을 남겼습니다. $t. 올리실 때 협회 점검에 함께 갑니다.")
    }

    /** 2.21.0 어긋난 까닭을 말로 */
    fun kkadakMallo(id: String, k: Int) {
        val c = ctx ?: return
        Sori.mal("어긋난 까닭을 한두 마디로 말씀해 주십시오. 예를 들어 공사 중이라 돌아갔습니다.", MalGeup.ANNAE) {
            Sori.deutgiSijak()
            Eum.naegi(EumJong.DINGDONG)
            main.postDelayed({
                val ok = MalDeutgi.deutgi(c, 8) { alts, _ ->
                    Sori.deutgiKkeut()
                    val t = (alts.firstOrNull() ?: "").trim().take(60)
                    if (t.isEmpty()) Sori.mal("말씀이 들리지 않았습니다. 다시 눌러 주십시오.") else kkadakJeokgi(id, k, t)
                }
                if (!ok) { Sori.deutgiKkeut(); Sori.mal("지금은 마이크를 열지 못했습니다. 잠시 뒤 다시 눌러 주십시오.") }   // 261019 이사장님 승인 「1」 — 다음에 하실 일을 함께
            }, 350)
        }
    }

    /** 2.21.0 지도에 보낼 것 — 지금 그리는 길 */
    fun jidoJigeum(): JSONObject = JbMit.jidoGeurim(gil, pts, marks, Wichi.nachimban)
    /** 2.21.0 지도에 보낼 것 — 그린 길 하나 */
    fun jidoGeurinGil(id: String): JSONObject {
        val g = gilChatgi(id) ?: return JSONObject()
        return JbMit.jidoGeurim(g, g.optJSONArray("pts") ?: JSONArray(), g.optJSONArray("marks") ?: JSONArray(), null)
    }

    fun jamkkan() {
        if (sangtae != Sangtae.GEOREUM) return
        jaegiMatgi()   // 2.34.0 멈추면 회전 센서 누계가 새로 시작되므로 재던 것을 먼저 마무리
        Tomak.dakgi(); tomakDaegi = null
        sangtae = Sangtae.MEOMCHUM
        meomchumSt0 = Wichi.georeumSu
        mureum = null
        JbMalgeotgi.datgi()   // 2.42.0 멈춘 동안은 마이크를 닫음
        meomchugi()
        MomSensor.kkeugi()
        gil?.put("meomchum", true)
        jeojang()
        alrigi("잠깐 멈췄습니다. 이어 걸으실 때 다시 걷기를 눌러 주십시오. 멈춘 동안의 걸음은 세지 않습니다.")
    }

    fun dasiGeotgi() {
        if (sangtae != Sangtae.MEOMCHUM || gil == null) return
        // 멈춘 동안 센 걸음은 빼고, 앱이 다시 켜졌으면 저장해 둔 걸음에서 이어 셈
        stGijun = if (meomchumSt0 > 0) stGijun + maxOf(0, Wichi.georeumSu - meomchumSt0) else Wichi.georeumSu - (gil?.optInt("georeum", 0) ?: 0)
        meomchumSt0 = 0
        sangtae = Sangtae.GEOREUM
        gil?.put("meomchum", false)
        momKyeogi()
        gijunBogiSijak()
        val p = jigeumJari(); p.put("cut", 1)   // 멈췄다 이은 자리 — 이 사이는 이어 그리지 않음(웹과 같음)
        pts.put(p)
        dolligi()
        malgeotgiKyeogi()   // 2.42.0
        alrigi("다시 걷습니다. 지금까지 ${georeum}걸음입니다.")
    }

    /** 다 걸었습니다 */
    fun kkeut() {
        JbMalgeotgi.datgi()   // 2.42.0
        JbMunBeonho.kkeugi(); garaeDaegi = null   // 2.45.0
        Tomak.dakgi(); tomakDaegi = null
        jaegiMatgi()   // 2.34.0 재던 꺾임·열린 굽은 길을 먼저 마무리
        tomakDaegi = null
        val g = gil ?: return
        meomchugi()
        if (sangtae == Sangtae.GEOREUM) { pts.put(jigeumJari()); g.put("georeum", georeum) }
        // 2.44.0 짝 표시 없애기 — 끝을 남기지 않은 계단·횡단보도는 다 걸은 자리에 끝을 저절로 남김
        var jjakMal = ""
        openPair?.let { o -> if (PAIR[o.optString("name")]?.ride != true && pts.length() > 0) { val e = PAIR[o.optString("name")]?.end ?: "끝"; jjakDatgi(pts.getJSONObject(pts.length() - 1), "kkeut"); jjakMal = " ${o.optString("name")}의 끝을 다 걸으신 자리로 저절로 남겼습니다. 올리기 전 점검에서 살펴보겠습니다." } }
        MomSensor.kkeugi()
        JabongService.kkeugi(ctx)
        g.put("kkeut", System.currentTimeMillis() / 1000.0 - 978307200.0)
        g.put("meomchum", false)
        g.put("pts", pts); g.put("marks", marks); g.put("gs", gs); g.put("malgirok", malgirok)
        sangtae = Sangtae.SWIM
        jgHist.clear()
        mureum = null
        val gr = g.optInt("georeum", 0)
        val geori = (gr * g.optDouble("bopok", Seoljeong.bopok)).toInt()
        var mal = "걷기를 마쳤습니다. ${gr}걸음, 약 ${geori}미터, 표시 ${marks.length()}개입니다."
        // 두 걸음 견주기 — 폰 걸음 센서 걸음과 몸 센서(가속도) 걸음이 많이 다르면 알림(1미터 원칙)
        val n2 = if (gs.length() > 0) gs.getJSONObject(gs.length() - 1).optInt("n", 0) else 0
        if (n2 > 0 && gr > 20) {
            val cha = abs(n2 - gr).toDouble() / gr
            mal += if (cha <= 0.1) " 몸 센서로 센 걸음도 ${n2}걸음으로 잘 맞습니다." else " 몸 센서로 센 걸음은 ${n2}걸음이라 차이가 큽니다. 올리기 전 점검에서 살펴보겠습니다."
        }
        mal += jjakMal
        openPair?.let { o -> mal += " ${o.optString("name")}의 짝인 ${PAIR[o.optString("name")]?.end ?: "끝"} 표시가 없습니다. 올리기 전 점검에서 다시 여쭙겠습니다." }
        if (nakOpen != null) mal += " 낙상 주의 시작 뒤에 낙상 주의 끝 표시가 없습니다. 길눈은 그 표시부터 열 걸음을 낙상 주의 구간으로 봅니다."   // 2.20.0
        nakOpen = null
        kkeokJaegi = null; jaenKkeok = null; gubeunOpen = null   // 2.34.0
        mal += " 그린 길은 폰에 담아 두었습니다. 바로 아래 방금 그린 길 올리기를 누르시면 협회 점검을 거쳐 길눈에 실립니다."
        openPair = null; rideMode = ""
        val sae = JSONArray(); sae.put(g); for (i in 0 until geurinGil.length()) sae.put(geurinGil.get(i))
        geurinGil = sae
        mokJeojang()
        majimakId = g.optString("id")   // 2.11.0 함께한 기록판은 올린 길만 셈 — 올리기가 되면 그때 알림
        try { jigeumPail()?.delete() } catch (e: Exception) {}
        Girok.namgi("jb_geurigi_kkeut", mapOf("id" to g.optString("id"), "georeum" to gr, "georeum2" to n2, "pyosi" to marks.length(), "jari" to pts.length()))
        gil = null
        alrigi(mal + " " + gilIlgiMal(g))   // 2.44.0 다 걸은 뒤 남긴 표시를 차례로 읽어 드림
        mitGyeonjugi(g.optString("id"))   // 2.21.0
        // 도착한 자리 주소를 저절로 적음
        // 261019 이사장님 승인 「1」 — 도착지 이름을 넣으셨으면 그 이름을 알리고 주소는 적지도 말하지도 않음
        val dochak = g.optString("to", "")
        val w = Wichi.jigeum
        if (dochak.isNotEmpty()) {
            Sori.mal("도착지는 ${dochak}입니다.", MalGeup.JEONGBO)
        } else if (w != null) {
            val id = g.optString("id")
            JbTongsin.juso(w.lat, w.lon) { j ->
                if (j == null) return@juso
                var neoeum = false
                for (i in 0 until geurinGil.length()) {
                    val o = geurinGil.optJSONObject(i) ?: continue
                    if (o.optString("id") == id) { if (o.optString("to", "").isEmpty()) { o.put("to", j); neoeum = true }; break }
                }
                if (!neoeum) return@juso
                mokJeojang()
                Sori.mal("도착한 자리는 ${j}입니다.", MalGeup.JEONGBO)
                bakkwim?.invoke()
            }
        }
    }

    fun geurinGilSu(): Int = geurinGil.length()

    // MARK: 돌리기

    private fun dolligi() {
        meomchugi()
        val t = object : Runnable { override fun run() { tick(); main.postDelayed(this, 1000) } }
        tickR = t; main.postDelayed(t, 1000)
        val j = object : Runnable { override fun run() { jeojang(); main.postDelayed(this, 60000) } }
        jeojangR = j; main.postDelayed(j, 60000)
    }

    private fun meomchugi() {
        tickR?.let { main.removeCallbacks(it) }; tickR = null
        jeojangR?.let { main.removeCallbacks(it) }; jeojangR = null
    }

    /** 1초마다 한 자리 */
    private fun tick() {
        if (sangtae != Sangtae.GEOREUM || gil == null) return
        MomSensor.nachimbanNeogi(Wichi.nachimban)
        MomSensor.sangtaeBoda()
        val p = jigeumJari()
        pts.put(p)
        gil?.put("georeum", p.optInt("st"))
        // 물음은 20초 지나면 거둠
        mureum?.let { if (System.currentTimeMillis() - it.ttae > 20000) { mureum = null; bakkwim?.invoke() } }
        // 2.11.0 계단 여쭙기 없앰, 꺾임 여쭙기는 켰을 때만
        kkeokJaegiBoda(p)   // 2.34.0 꺾임을 누른 뒤 몸이 돈 각도 재기
        gyedanBoda()        // 2.44.0 계단이 끝나면 높이로 알아보고 끝을 저절로
        jariJeomgeom(p)     // 2.44.0 걷는 자리에서 바로 살핌(걸음이 세어지는지)
        // 2.35.0 꺾임·굽은 길 저절로 남기기(처음값 켬). 끄면 예전처럼 꺾임 여쭙기를 켰을 때만 여쭘
        if (rideMode.isEmpty() && kkeokJaegi == null && gubeunOpen == null) {
            if (ctx?.let { kkeokJadong(it) } != false) jadongBoda()
            else if (ctx?.let { kkeokMutgi(it) } == true) kkeokimBoda()
        } else { dolGugan = null; gojeongSu = 0 }
        // 2.40.0 (261126 이사장님 지시) 그리는 동안 위성으로 하던 말을 모두 뺌 — 위성은 출발과 도착 주소를 넣을 때만
        //   (걷는 중 「~에 접어드셨습니다」 길 이름 알림, 밑그림 꺾는 곳 15미터 앞 알림을 하지 않음)
    }

    // MARK: 폰이 먼저 여쭘 — 아이폰과 같음(꺾임은 자이로 각도로, 자이로가 없으면 나침반으로)

    /** 방향이 크게 바뀌면 — 꺾이셨습니까 */
    private fun kkeokimBoda() {
        val n = pts.length()
        val now = System.currentTimeMillis()
        if (n < 10 || mureum != null || now - majimakMureum < 15000 || now - majimakKkeokim < 10000) return
        val a = pts.getJSONObject(n - 10); val b = pts.getJSONObject(n - 1)
        if (b.optInt("st") - a.optInt("st") < 5) return
        val p0 = pts.getJSONObject(n - 8); val pm = pts.getJSONObject(n - 4)
        val d: Double
        if (p0.has("dg") && b.has("dg") && pm.has("dg")) {
            d = b.getDouble("dg") - p0.getDouble("dg")
            // 이미 돌고 난 뒤 4초 동안 또 돌고 있으면 아직 도는 중 — 다 돈 뒤에 여쭘
            if (abs(b.getDouble("dg") - pm.getDouble("dg")) >= abs(d) * 0.7) return
        } else {
            val ap = (n - 10 until n - 6).mapNotNull { i -> pts.getJSONObject(i).let { if (it.has("h")) it.getDouble("h") else null } }
            val dwi = (n - 3 until n).mapNotNull { i -> pts.getJSONObject(i).let { if (it.has("h")) it.getDouble("h") else null } }
            if (ap.size < 3 || dwi.size < 2) return
            d = gakCha(pyeonggyun(ap), pyeonggyun(dwi))
        }
        if (abs(d) < 55) return
        yeojjum("${sigye(d)}시 방향으로 꺾이셨습니까?", "${sigye(d)}시 방향으로 꺾임", n - 6)
    }

    /** 여쭙고, 말소리가 끝나면 네·아니오를 한 번 들음 — 단추로도 답할 수 있음 */
    private fun yeojjum(mal: String, ne: String, jariI: Int, jari: JSONObject? = null, malo: Boolean = false) {
        majimakMureum = System.currentTimeMillis()
        Tomak.dakgi()   // 2.10.0 토막을 듣던 귀는 닫고 여쭘
        tomakDaegi = null
        mureum = Mureum(mal, ne, maxOf(0, jariI), majimakMureum, jari, malo)
        Girok.namgi("jb_mureum", mapOf("ne" to ne))
        bakkwim?.invoke()
        Sori.mal(mal, MalGeup.ANNAE) { neDeutgi() }
    }

    private fun neDeutgi() {
        val c = ctx ?: return
        if (mureum == null || sangtae != Sangtae.GEOREUM || malDeutneun || Tomak.nokeumJung) return
        if (!MalDeutgi.heorakItda(c) || !MalDeutgi.sseulSuItda(c)) return
        malDeutneun = true
        Sori.deutgiSijak()
        val ok = MalDeutgi.deutgi(c, 5) { alts, _ ->
            malDeutneun = false
            Sori.deutgiKkeut()
            if (mureum == null) return@deutgi
            val z = alts.map { MalSajeon.ttuk(it) }
            if (z.any { it.startsWith("아니") || it.startsWith("아뇨") || it == "no" }) { dap(false); return@deutgi }
            if (z.any { it.startsWith("네") || it.startsWith("예") || it.startsWith("응") || it.startsWith("맞") || it.startsWith("그래") }) { dap(true); return@deutgi }
            bakkwim?.invoke()
        }
        if (!ok) { malDeutneun = false; Sori.deutgiKkeut() }
    }

    /** 물음에 답함 */
    fun dap(ne: Boolean) {
        val m = mureum ?: return
        mureum = null
        if (malDeutneun) { MalDeutgi.meomchugi(); malDeutneun = false; Sori.deutgiKkeut() }
        if (ne) {
            val jari = m.jari ?: if (m.jariI < pts.length()) pts.getJSONObject(m.jariI) else null
            pyosi(m.ne, jari, malo = m.malo, mu = !m.malo)
        } else {
            Girok.namgi("jb_mureum_ani", mapOf("ne" to m.ne))
            alrigi("알겠습니다. 남기지 않았습니다.")
        }
    }

    // MARK: 표시

    /** 표시 남기기 — jari 가 있으면 그 자리(물음·말로 표시), 없으면 지금 자리 */
    fun pyosi(name0: String, jari: JSONObject? = null, malo: Boolean = false, mu: Boolean = false) {
        val name = JbYeok.pyosiIreum(name0)   // 2.45.0 역 안 단추 「개찰구」는 길눈이 알던 「지하철 개찰구」로
        if (gil == null) { alrigi("걷기를 시작한 뒤에 눌러 주십시오."); return }
        if (sangtae != Sangtae.GEOREUM) { alrigi("지금은 잠깐 멈춤입니다. 다시 걷기를 먼저 눌러 주십시오."); return }
        val p = jari ?: jigeumJari()
        val m = JSONObject()
        m.put("t", p.optInt("t")); m.put("st", p.optInt("st")); m.put("name", name)
        for (k in listOf("h", "lat", "lon", "acc", "hy", "st2", "dg", "ralt")) if (p.has(k)) m.put(k, p.get(k))
        if (malo) m.put("malo", true)
        if (mu) m.put("mureum", true)
        if (name.endsWith("꺾임")) majimakKkeokim = System.currentTimeMillis()
        mureum = null
        val st = m.optInt("st")
        Tomak.dakgi()                 // 2.10.0 앞 표시의 토막을 듣는 중이면 닫음
        tomakDaegi = name to st       // 안내 말이 끝나면 짧게 귀를 엶(alrigi 가 이어 받음)
        if (JbMalgeotgi.kyeojim) tomakDaegi = null   // 2.42.0 말하며 걷기 중에는 마이크를 토막 녹음에 넘기지 않음

        // 2.44.0 (자봉 4단계) 짝 표시 없애기 — 계단·횡단보도 끝을 잊고 다른 표시를 남기면 그 자리에 끝을 저절로 남김
        openPair?.let { o -> if (name != PAIR[o.optString("name")]?.end) jjakDatgi(p, "daeum") }
        // 2.44.0 꺾임 먼저 찾기 — 폰이 방금(20초 안) 저절로 찾은 꺾임이 있으면, 꺾임을 누르거나 말하신 것은 그 꺾임이 맞다는 확인으로 받음
        if ((name == "꺾임" || name.endsWith("방향으로 꺾임")) && jadongMa > 0L && System.currentTimeMillis() - jadongMa < 20000 && jadongMaSt.size == 1) {
            val i = (0 until marks.length()).firstOrNull { k -> marks.optJSONObject(k)?.let { x -> x.optBoolean("jadong") && x.optInt("st") == jadongMaSt[0] } == true }
            if (i != null) {
                val x = marks.getJSONObject(i)
                val ap = x.optString("name")
                if (name != "꺾임") x.put("name", name)
                x.put("hwagin", true); if (malo) x.put("malo", true)
                jadongMa = 0L; jadongMaSt = emptyList(); tomakDaegi = null; jeojang()
                Girok.namgi("jb_jadong_hwagin", mapOf("ap" to ap, "name" to x.optString("name")))
                alrigi(if (name == "꺾임" || name == ap) "폰이 찾은 ${ap}이 맞다고 담았습니다." else "폰이 찾은 꺾임을 ${name}으로 고쳤습니다.")
                return
            }
        }

        // 2.34.0 (261025-A30, 이사장님 승인 2026-10-25 — 박재욱 현장영상해설사 물음) 꺾임은 단추 하나 —
        //   누르는 순간 자리만 찍고, 몇 시 방향인지는 몸이 다 돈 뒤 폰의 회전 센서(없으면 나침반)로 재서 정함. 위성은 쓰지 않음
        if (name == "꺾임") {
            tomakDaegi = null
            kkeokJaegi?.let { kkeokJaegiKkeut(it, p, gangje = true) }
            val ap = if (pts.length() >= 3) pts.getJSONObject(pts.length() - 3) else p   // 누르기 2초쯤 앞 — 이미 돌기 시작했어도 처음부터 잼
            m.put("kind", "꺾임")
            marks.put(m); jeojang()
            kkeokJaegi = JSONObject().apply {
                put("idx", marks.length() - 1); put("t0", System.currentTimeMillis()); put("tMa", System.currentTimeMillis())
                (if (ap.has("dg")) ap else p).let { if (it.has("dg")) put("dg0", it.getDouble("dg")) }
                (if (ap.has("h")) ap else p).let { if (it.has("h")) put("h0", it.getDouble("h")) }
                if (p.has("dg")) put("dgMa", p.getDouble("dg"))
                if (p.has("h")) put("hMa", p.getDouble("h"))
            }
            alrigi("꺾임. 그대로 돌아서 걸어 주십시오. 몸이 돈 만큼 재서 몇 시 방향인지 알려 드립니다.")
            return
        }
        // 2.34.0 폰이 잰 꺾임을 곧바로 말로 고치심(「2시」 등) — 새로 남기지 않고 고침
        val jk = jaenKkeok
        if (malo && name.endsWith("방향으로 꺾임") && jk != null && System.currentTimeMillis() - jk.second < 30000 && jk.first < marks.length()) {
            tomakDaegi = null
            marks.optJSONObject(jk.first)?.apply { put("name", name); put("malo", true) }
            jaenKkeok = null; jeojang()
            Girok.namgi("jb_kkeok_gochim", mapOf("name" to name))
            alrigi("${name}으로 고쳤습니다.")
            return
        }
        // 2.34.0 굽은 길 — 몇 걸음에 걸쳐 둥글게 돌아가는 길. 시작과 끝 사이에 몸이 돈 각도와 걸음을 폰이 잼
        if (name == "굽은 길 시작") {
            if (gubeunOpen != null) {
                tomakDaegi = null
                alrigi("이미 굽은 길 안입니다. 굽은 길이 끝나 곧장 가게 되는 곳에서 굽은 길 끝을 눌러 주십시오."); return
            }
            m.put("kind", "굽은 길")
            marks.put(m); jeojang()
            gubeunOpen = JSONObject().apply {
                put("idx", marks.length() - 1); put("st", st)
                if (p.has("dg")) put("dg0", p.getDouble("dg"))
                if (p.has("h")) put("h0", p.getDouble("h"))
                if (m.has("lat")) { put("lat", m.get("lat")); put("lon", m.get("lon")) }
            }
            alrigi("굽은 길 시작을 남겼습니다. 길을 따라 걸으시다가 굽은 길이 끝나 곧장 가게 되는 곳에서 굽은 길 끝을 눌러 주십시오."
                + (if (ctx?.let { Tomak.kyeojim(it) } == true) " 딩동 소리가 나면 굽은 길의 모습이나 손과 지팡이로 알 수 있는 것을 한마디로 말씀해 주십시오." else ""))
            return
        }
        if (name == "굽은 길 끝") {
            tomakDaegi = null
            val go = gubeunOpen
            if (go == null) { alrigi("굽은 길 시작 표시가 없습니다. 굽은 길이 시작되는 곳에서 먼저 굽은 길 시작을 눌러 주십시오."); return }
            gubeunMatgi(go, p, m)
            return
        }

        // 2.20.0 (261010-A16, 이사장님 승인 2026-10-10) 낙상 주의 구간 — 시작(어느 쪽인지)과 끝을 짝지어 그 사이 걸음과 거리를 시작 표시에 적음.
        //   길눈은 이 구간 앞에서 미리 알리고, 구간 안에서는 위험한 쪽으로 반 걸음만 비켜나도 끌 수 없는 경고로 겹으로 살핌
        if (name.startsWith("낙상 주의 시작")) {
            val no = nakOpen
            if (no != null) {
                tomakDaegi = null
                alrigi("이미 ${no.optString("name")} 구간 안입니다. 위험이 끝나는 곳에서 먼저 낙상 주의 끝을 눌러 주십시오."); return
            }
            m.put("kind", "낙상 주의")
            nakOpen = JSONObject().apply {
                put("name", name); put("st", st); put("idx", marks.length())
                if (m.has("lat")) { put("lat", m.get("lat")); put("lon", m.get("lon")) }
            }
            marks.put(m); jeojang()
            alrigi(name + "을 남겼습니다. 위험이 끝나는 곳에서 낙상 주의 끝을 눌러 주십시오.")
            return
        }
        if (name == "낙상 주의 끝") {
            val no = nakOpen
            if (no != null) {
                val n = st - no.optInt("st")
                val d = geori(no, m)
                marks.optJSONObject(no.optInt("idx"))?.apply { put("cnt", n); put("dist", d) }
                m.put("pairOf", no.optString("name")); m.put("kind", "낙상 주의")
                marks.put(m); nakOpen = null; jeojang()
                alrigi("낙상 주의 구간을 ${n}걸음, 약 ${d}미터로 적었습니다. 길눈이 이 구간을 겹으로 살핍니다.")
                return
            }
            marks.put(m); jeojang()
            alrigi("낙상 주의 끝을 눌렀으나 시작 표시가 없습니다. 그냥 표시로만 남깁니다."); return
        }
        if (name == "되돌아가는 곳") {
            marks.put(m); jeojang()
            alrigi("되돌아가는 곳을 남겼습니다. 그 자리에서 돌아서서 이어 걸어 주십시오. 길눈이 이 자리 앞에서 돌아서실 곳을 알려 드립니다.")
            return
        }
        // 시작 표시면 짝을 열어 둠
        val jj = PAIR[name]
        if (jj != null) {
            openPair = JSONObject().apply {
                put("name", name); put("st", st); put("t", m.optInt("t")); put("idx", marks.length()); put("pi", pts.length())
                if (m.has("lat")) { put("lat", m.get("lat")); put("lon", m.get("lon")) }
            }
            m.put("kind", jj.kind); if (jj.up.isNotEmpty()) m.put("up", jj.up)
            if (jj.ride) { m.put("ride", true); rideMode = jj.kind }
            marks.put(m); jeojang()
            alrigi(name + "을 남겼습니다. " + when {
                jj.ride -> "내리실 때 ${jj.end}을 눌러 주십시오. 타고 가시는 동안은 걸음으로 재지 않습니다."
                jj.kind == "계단" -> "계단이 끝나 평지를 걸으시면 폰이 높이로 알아보고 계단 끝을 저절로 남깁니다. 끝에서 계단 끝이라고 하셔도 됩니다."   // 2.44.0
                else -> "건너편 인도에 올라서시면 ${jj.end}을 눌러 주십시오. 잊으셔도 다음 표시를 남길 때 저절로 끝을 남깁니다."   // 2.44.0
            })
            return
        }
        val o = openPair
        // 탈것에서 내림
        if (name == "에스컬레이터 내림" || name == "엘리베이터 내림" || name == "지하철 내림" || name == "버스 내림") {
            if (o != null && PAIR[o.optString("name")]?.ride == true) {
                val kk = PAIR[o.optString("name")]?.kind ?: ""
                val secs = m.optInt("t") - o.optInt("t")
                val dd = geori(o, m)
                marks.optJSONObject(o.optInt("idx"))?.apply { put("secs", secs); put("dist", dd); put("ride", true) }
                m.put("pairOf", o.optString("name")); m.put("ride", true)
                val nopi = nopiCha(o.optInt("idx"), m)   // 2.45.0 탄 자리와 내린 자리의 높이 차
                if (nopi != null) marks.optJSONObject(o.optInt("idx"))?.put("nopi", nopi)
                marks.put(m); rideMode = ""; openPair = null; jeojang()
                if (kk == "엘리베이터" || (yeokMode && kk == "에스컬레이터")) {
                    alrigi(kk + "에서 내리셨습니다. " + (if (nopi != null) JbYeok.nopiMal(nopi) else "높이는 재지 못했습니다.") +
                        if (kk == "엘리베이터") " 몇 층에서 내리셨는지 지하 2층처럼 말씀하시거나 다른 표시에서 층을 눌러 주십시오." else "")
                    return
                }
                var mal = kk + "에서 내리셨습니다. "
                mal += if (secs >= 60) "${secs / 60}분 ${secs % 60}초" else "${secs}초"
                mal += " 타셨고, " + (if (dd >= 1000) String.format(Locale.US, "%.1f킬로미터", dd / 1000.0) else "${dd}미터")
                mal += " 오셨습니다. 이 구간은 걸음으로 재지 않고 그대로 적었습니다."
                alrigi(mal)
                return
            }
            rideMode = ""; marks.put(m); jeojang()
            alrigi(name + "을 눌렀으나 탄 자리가 없습니다. 그냥 표시로만 남깁니다."); return
        }
        // 끝 표시면 그 사이 걸음과 거리를 셈해 시작 표시에 적음
        if (name == "계단 끝" || name == "횡단보도 건너기 끝") {
            if (o != null && PAIR[o.optString("name")]?.ride != true) {
                val n = st - o.optInt("st")
                val d = geori(o, m)
                marks.optJSONObject(o.optInt("idx"))?.apply { put("cnt", n); put("dist", d) }
                m.put("pairOf", o.optString("name"))
                val nopi = if (PAIR[o.optString("name")]?.kind == "계단") nopiCha(o.optInt("idx"), m) else null   // 2.45.0
                if (nopi != null) marks.optJSONObject(o.optInt("idx"))?.put("nopi", nopi)
                marks.put(m); openPair = null; jeojang()
                alrigi(if (PAIR[o.optString("name")]?.kind == "계단") "${PAIR[o.optString("name")]?.up ?: ""} 계단이 ${n}칸입니다. " + (if (yeokMode && nopi != null) JbYeok.nopiMal(nopi) + " " else "") + "이대로 적습니다. 틀리면 계단 칸수 고치기를 눌러 주십시오."
                       else "횡단보도를 ${n}걸음, 약 ${d}미터 건너셨습니다. 그대로 적었습니다.")
                return
            }
            marks.put(m); jeojang()
            alrigi(name + "을 눌렀으나 시작 표시가 없습니다. 그냥 표시로만 남깁니다."); return
        }
        marks.put(m); jeojang()
        // 문은 딱 찍고 두 걸음 앞에서 한 번 더 — 걸음과 거리로 가림(웹과 같음)
        if (name == "문") {
            var jjak: JSONObject? = null
            for (i in marks.length() - 2 downTo 0) { val x = marks.optJSONObject(i) ?: continue; if (x.optString("name") == "문") { jjak = x; break } }
            var doem = false
            val jk = jjak
            if (jk != null && m.has("lat") && jk.has("lat")) {
                val dd2 = Wichi.geori(m.getDouble("lat"), m.getDouble("lon"), jk.getDouble("lat"), jk.getDouble("lon"))
                if (dd2 >= 0.3 && dd2 <= 3.5 && (st - jk.optInt("st")) <= 5 && (m.optInt("t") - jk.optInt("t")) <= 20) doem = true
            } else if (jk != null && (st - jk.optInt("st")) >= 1 && (st - jk.optInt("st")) <= 5 && (m.optInt("t") - jk.optInt("t")) <= 20) {
                doem = true   // 위성이 없는 안쪽 — 걸음으로만 가림
            }
            if (doem) {
                alrigi(if ((jk?.optInt("st") ?: 0) <= 10) "나오시는 문을 두 번 찍으셨습니다. 되돌아오실 때 이 문 앞으로 안내됩니다."
                       else "도착하시는 문을 두 번 찍으셨습니다. 이 문은 확실한 문으로 남고, 들어가는 방향까지 함께 남습니다.")
            } else {
                tomakDaegi = null   // 문은 두 번째로 찍었을 때만 귀를 엶
                alrigi("문을 남겼습니다. 곧바로 두 걸음 앞으로 가서 문을 한 번 더 눌러 주십시오. 딱 찍고 두 걸음 뒤에 또 찍으셔야 문이 됩니다.")
            }
            return
        }
        // 2.45.0 (자봉 6단계) 역 안 — 갈림길은 갈래와 방향을 여쭘, 승강장에서는 문 번호 저절로 읽기를 켬
        if (yeokMode && name == "점자블록 갈림") {
            garaeDaegi = Pair(marks.length() - 1, System.currentTimeMillis())
            if (!jjalge) alrigi("점자블록 갈림을 남겼습니다. 몇 시 쪽이 어디로 가는지 말씀해 주십시오. 예를 들어 9시 쪽 화장실, 12시 쪽 개찰구입니다." + if (JbMalgeotgi.kyeojim) "" else " 말하며 걷기를 켜시면 그대로 적습니다.")
            return
        }
        if (yeokMode && name == "승강장") seungGangjang?.invoke()
        alrigi("${name}을 남겼습니다. 지금까지 ${st}걸음, 표시 ${marks.length()}개입니다.")
    }

    /** 마지막 계단의 칸수(없으면 null) */
    val majimakGyedan: Int?
        get() {
            for (i in marks.length() - 1 downTo 0) {
                val x = marks.optJSONObject(i) ?: continue
                if (x.optString("kind") == "계단" && x.has("cnt")) return x.optInt("cnt")
            }
            return null
        }

    /** 계단 칸수 고치기 — 마지막 계단의 칸수를 바꿈 */
    fun gyedanGochigi(n: Int) {
        for (i in marks.length() - 1 downTo 0) {
            val x = marks.optJSONObject(i) ?: continue
            if (x.optString("kind") == "계단" && x.has("cnt")) {
                x.put("cnt", n)
                jeojang()
                alrigi("계단을 ${n}칸으로 고쳤습니다.")
                return
            }
        }
        alrigi("고칠 계단이 없습니다.")
    }

    /** 말로 표시 — 누른 순간의 자리를 잡고, 말씀이 끝나면 이름을 붙임(마이크 허락은 화면이 먼저 여쭘) */
    fun malloPyosi() {
        val c = ctx ?: return
        if (sangtae != Sangtae.GEOREUM) { alrigi("걷기를 시작한 뒤에 말씀해 주십시오."); return }
        if (!MalDeutgi.heorakItda(c)) { alrigi("말로 표시하려면 마이크와 음성 인식 허락이 필요합니다."); return }
        if (malDeutneun) return
        Tomak.dakgi(); tomakDaegi = null
        val jari = jigeumJari()
        malDeutneun = true
        bakkwim?.invoke()
        Sori.deutgiSijak()
        Eum.naegi(EumJong.DINGDONG)
        main.postDelayed({
            val ok = MalDeutgi.deutgi(c, 6) { alts, _ ->
                malDeutneun = false
                Sori.deutgiKkeut()
                val ireum = malChatgi(alts)
                if (ireum != null) {
                    // 2.10.0 말로 찍은 표시는 되물어 네라고 하셔야 찍힘(받아쓰기가 틀릴 수 있어서)
                    yeojjum("$ireum, 이대로 남길까요?", ireum, 0, jari, malo = true)
                } else {
                    // 2.11.0 단추에 없는 말도 말한 그대로 표시로 — 되물어 네라고 하셔야 남음
                    val t = (alts.firstOrNull() ?: "").trim().take(20)
                    Girok.namgi("jb_malpyosi_jayu", mapOf("mal" to t))
                    if (t.isEmpty()) alrigi("말씀이 들리지 않았습니다. 다시 말로 표시를 눌러 주십시오.")
                    else yeojjum("$t, 이대로 남길까요?", t, 0, jari, malo = true)
                }
            }
            if (!ok) { malDeutneun = false; Sori.deutgiKkeut(); alrigi("지금은 마이크를 열지 못했습니다. 단추로 남겨 주십시오.") }
        }, 350)
    }

    /** 2.45.0 (자봉 6단계) 카메라가 승강장 문 번호를 읽었을 때 — 그 걸음 자리에 「승강장 문 4-2」, 말없이 소리·진동(말하며 걷기 중이면)으로 */
    fun munBeonhoBadeum(b: String) {
        if (sangtae != Sangtae.GEOREUM || gil == null || !yeokMode) return
        val ireum = "승강장 문 $b"
        for (i in marks.length() - 1 downTo maxOf(0, marks.length() - 3)) if (marks.optJSONObject(i)?.optString("name") == ireum) return
        Girok.namgi("jb_munbeonho", mapOf("b" to b))
        Eum.naegi(EumJong.HWAKSIN); Jindong.hagi("short")
        jjalge = JbMalgeotgi.kyeojim
        try { pyosi(ireum) } finally { jjalge = false }
        marks.optJSONObject(marks.length() - 1)?.takeIf { it.optString("name") == ireum }?.apply { put("kamera", true); put("kind", "munbeonho") }
        jeojang()
    }

    /** 2.45.0 (자봉 6단계) 시작 표시(idx)와 끝 표시 m 의 높이 차(미터, 오르면 +). 기압이 없으면 null */
    private fun nopiCha(idx: Int, m: JSONObject): Double? {
        val a = marks.optJSONObject(idx) ?: return null
        if (!a.has("ralt") || !m.has("ralt")) return null
        return Math.round((m.getDouble("ralt") - a.getDouble("ralt")) * 10) / 10.0
    }

    fun malChatgi(alts: List<String>): String? {
        for (a in alts) {
            val z = MalSajeon.ttuk(a)
            if (z.isEmpty()) continue
            if (yeokMode) {   // 2.45.0 역 안 말 먼저(출구·승강장·층)
                JbYeok.MARKS.firstOrNull { MalSajeon.ttuk(it) == z }?.let { return it }
                JbYeok.BYEOLCHING[z]?.let { return it }
                for (k in JbYeok.BYEOLCHING.keys.sortedByDescending { it.length }) if (k.length >= 3 && z.contains(k)) return JbYeok.BYEOLCHING[k]
            }
            MARKS.firstOrNull { MalSajeon.ttuk(it) == z }?.let { return it }
            BYEOLCHING[z]?.let { return it }
            // 긴 말 안에 든 것 — 긴 이름부터
            for (k in BYEOLCHING.keys.sortedByDescending { it.length }) if (k.length >= 2 && z.contains(k)) return BYEOLCHING[k]
        }
        return null
    }

    // MARK: 지금 어디쯤 — 길을 접어들 때

    private fun gilBoda() {
        val w = Wichi.jigeum ?: return
        if (gilMutneunJung || w.ochae > 30) return
        val j = gilJari
        if (j != null && Wichi.geori(j.first, j.second, w.lat, w.lon) < 40) return
        gilJari = Pair(w.lat, w.lon)
        gilMutneunJung = true
        JbTongsin.gil(w.lat, w.lon) { r ->
            gilMutneunJung = false
            if (sangtae != Sangtae.GEOREUM || r == null || r.first.isEmpty() || r.first == gilIreum) return@gil
            val cheot = gilIreum.isEmpty()
            gilIreum = r.first
            Sori.mal(if (cheot) "지금 ${r.second} ${r.first}입니다." else "${r.first}에 접어드셨습니다.", MalGeup.JEONGBO)
        }
    }

    // MARK: 지금 상태 듣기

    /** 2.11.0 말소리를 꺼 두셔도 화면 글자로(톡백이 읽음) */
    fun sangtaeAllim() { alrigi(sangtaeMal()) }

    fun sangtaeMal(): String = when (sangtae) {
        Sangtae.SWIM -> if (geurinGil.length() == 0) "아직 그린 길이 없습니다." else "그린 길이 ${geurinGil.length()}개 폰에 담겨 있습니다."
        Sangtae.MEOMCHUM -> "잠깐 멈춤입니다. 지금까지 ${gil?.optInt("georeum", 0) ?: 0}걸음, 표시 ${marks.length()}개입니다."
        Sangtae.GEOREUM -> {
            var m = "그리는 중입니다. ${chobun / 60}분 ${chobun % 60}초 동안 ${georeum}걸음, 약 ${(georeum * Seoljeong.bopok).toInt()}미터, 표시 ${marks.length()}개입니다."
            openPair?.let { m += " ${it.optString("name")} 뒤에 ${PAIR[it.optString("name")]?.end ?: "끝"}을 아직 남기지 않으셨습니다." }
            nakOpen?.let { m += " ${it.optString("name")} 구간 안입니다. 위험이 끝나는 곳에서 낙상 주의 끝을 눌러 주십시오." }   // 2.20.0
            if (MomSensor.dollyeo) m += " 몸 센서로 센 걸음은 ${MomSensor.georeumSu}걸음입니다."
            m
        }
    }

    /** 그린 길 한 줄 — 아이폰 gilJul 과 같은 말 */
    fun gilJul(g: JSONObject): String {
        val sijakMs = if (g.has("sijak_unix")) (g.optDouble("sijak_unix") * 1000).toLong() else ((g.optDouble("sijak") + 978307200.0) * 1000).toLong()
        val f = SimpleDateFormat("M월 d일 H시 m분", Locale.KOREA)
        val gr = g.optInt("georeum", 0)
        val geori = (gr * g.optDouble("bopok", Seoljeong.bopok)).toInt()
        val from = g.optString("from", ""); val to = g.optString("to", "")
        val eodi = if (from.isEmpty()) "" else " ${from}에서" + (if (to.isEmpty()) "" else " ${to}까지")
        val ms = g.optJSONArray("marks")?.length() ?: 0
        val sang = if (g.optBoolean("olim", false)) ", 올림" else if ((g.optJSONArray("heum")?.length() ?: 0) > 0) ", 고칠 곳 있음" else ", 올리기 전"
        return "${f.format(Date(sijakMs))}$eodi, ${gr}걸음 약 ${geori}미터, 표시 ${ms}개" + sang
    }

    // MARK: 2.11.0 올리기·지우기·이름 고치기

    fun gilChatgi(id: String): JSONObject? {
        for (i in 0 until geurinGil.length()) { val o = geurinGil.optJSONObject(i) ?: continue; if (o.optString("id") == id) return o }
        return null
    }

    /** 출발지·도착지 이름 고치기 — id 가 없으면 그리는 중인 길 */
    fun ireumGochigi(id: String?, chulbal: String, dochak: String) {
        val c = chulbal.trim().take(40); val d = dochak.trim().take(40)
        if (id != null) {
            val o = gilChatgi(id) ?: return
            if (c.isNotEmpty()) o.put("from", c)
            if (d.isNotEmpty()) o.put("to", d)
            mokJeojang()
        } else {
            val g = gil ?: return
            if (c.isNotEmpty()) g.put("from", c)
            if (d.isNotEmpty()) g.put("to", d)
            jeojang()
        }
        alrigi("이름을 적었습니다." + (if (c.isEmpty()) "" else " 출발지 ${c}.") + (if (d.isEmpty()) "" else " 도착지 ${d}."))
    }

    /** 그리는 중인 길의 출발지 이름 */
    val gilFrom: String get() = gil?.optString("from", "") ?: ""

    /** 그린 길 지우기 — 폰 안의 길과 그 길의 목소리 토막만(올린 길은 협회 창고에 남음) */
    fun jiugi(id: String) {
        val c = ctx ?: return
        val sae = JSONArray(); var jium: JSONObject? = null
        for (i in 0 until geurinGil.length()) { val o = geurinGil.optJSONObject(i) ?: continue; if (o.optString("id") == id) jium = o else sae.put(o) }
        val j = jium ?: return
        geurinGil = sae
        Tomak.gilJiugi(c, id)
        if (majimakId == id) majimakId = null
        mokJeojang()
        Girok.namgi("jb_gil_jium", mapOf("id" to id, "olim" to j.optBoolean("olim", false)))
        alrigi("그린 길을 지웠습니다." + if (j.optBoolean("olim", false)) " 협회에 올린 길은 협회 창고에 그대로 남습니다." else "")
    }

    /** 그린 길 올리기 — 협회 서버가 걸음 잣대로 점검해 통과한 길만 점지도 창고에 넣음 */
    fun olligi(id: String) {
        val c = ctx ?: return
        if (olliJung) return
        val g = gilChatgi(id) ?: return
        if (g.optBoolean("olim", false)) { alrigi("이미 올린 길입니다. 길눈에 실려 있습니다."); return }
        olliJung = true
        alrigi("길을 협회로 올립니다. 협회 점검까지 잠시 걸립니다.")
        val bon = bonmun(c, g)
        Thread {
            val t = JbTongsin.postText("jeom_olligi.php", emptyMap(), bon, 90000)
            val r = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post { olligiDap(id, g, r) }
        }.start()
    }

    private fun olligiDap(id: String, g: JSONObject, r: JSONObject?) {
        olliJung = false
        val o = gilChatgi(id) ?: run { bakkwim?.invoke(); return }
        if (r == null) { alrigi("올리지 못했습니다. 통신을 확인하시고 잠시 뒤 다시 올려 주십시오. 그린 길은 폰에 그대로 있습니다."); return }
        if (!r.optBoolean("ok", false)) { alrigi(r.optString("msg", "올리지 못했습니다.") + " 그린 길은 폰에 그대로 있습니다."); return }
        val heum = r.optJSONArray("heum") ?: JSONArray()
        val mals = JSONArray(); val saeks = JSONArray(); var ppal = 0
        for (i in 0 until heum.length()) { val h = heum.optJSONObject(i) ?: continue; val m = h.optString("mal"); if (m.isNotEmpty()) { mals.put(m); saeks.put(h.optString("saek", "빨강")) }; if (h.optString("saek") == "빨강") ppal++ }
        val malMok = JbBowan.jjalgeMal((0 until mals.length()).map { mals.optString(it) })   // 2.39.0 (261126, 이사장님 지시) 고칠 곳을 끝없이 읽지 않음 — 가짓수와 앞의 두 가지만
        if (r.optBoolean("olim", false)) {
            o.put("olim", true); o.put("seobeoId", r.optString("id")); if (mals.length() > 0) { o.put("heum", mals); o.put("heumSaek", saeks) } else { o.remove("heum"); o.remove("heumSaek") }
            mokJeojang()
            if (majimakId == id) majimakId = null
            Hamkke.geurimAllim(g.optString("id"), (g.optInt("georeum", 0) * g.optDouble("bopok", Seoljeong.bopok)).toInt())   // 함께한 기록판은 올린 길만 셈
            Girok.namgi("jb_olim", mapOf("id" to id, "seobeo" to r.optString("id")))
            // 2.19.0 (261010-A15, 이사장님 승인 2026-10-10) 흠이 있어도 받은 길(보완 필요)은 부탁 다 그렸습니다로 잇지 않음
            val bowanPilyo = r.optBoolean("bowanPilyo", false)
            val bid = g.optString("butakId")   // 2.14.0 점검을 통과한 길만 길손님 부탁에 다 그렸습니다로
            if (bid.isNotEmpty() && !bowanPilyo) {
                NnGilButak.hagi("doen", bid, listOf("gil" to r.optString("id"), "nugu" to "자봉 ${JabongNae.beonho}")) { ok ->
                    main.post {
                        if (ok) {
                            if (butak?.first == bid) butakGeumanduggi()
                            Baksu.chigi(true)
                            Sori.mal("길손님이 부탁하신 길에도 다 그렸다고 알렸습니다. 고맙습니다!", MalGeup.ANNAE)
                        }
                    }
                }
            }
            // 2.23.0 (이사장님 승인 2026-10-14) 첫 점지도를 올리시면 큰 박수 — 그리기 탭에 「더 잘 그리고 싶으시면 2편」이 뜸
            val cheot = JbMadang.cheotGilMachim()
            if (cheot) { Baksu.chigi(true); kr.or.ada.app.gilnun.Jindong.hagi("arrive") }
            val cheotMal = if (cheot) "첫 점지도를 그리셨습니다! 축하드립니다. " else ""
            // 2.35.0 (261026-A31, 이사장님 승인 2026-10-26 「1」) 협회가 매긴 점지도 등급(A·B·C)을 알려 드림
            val dg = r.optString("deunggeup", "")
            val dgMal = if (dg.isEmpty()) "" else "${dg}급 점지도로 실렸습니다. " + when (dg) { "B" -> "고칠 곳만 보완하면 A급이 됩니다. "; "C" -> "아직 그리는 중인 길로 길손님께 알려 드립니다. 보완하면 등급이 오릅니다. "; else -> "" }
            val bm = r.optInt("bowanMachim", 0)   // 2.13.0 같은 출발지·도착지 보완 부탁이 있었으면 보완 완료
            if (bm > 0) { bowanGeumanduggi(); ctx?.let { c -> JbBowan.bulleo(c, true) { bakkwim?.invoke() } } }   // 2.22.0 보완 완료면 보완하기도 마침
            if (bowanPilyo) {   // 2.19.0 받기는 했지만 손볼 곳이 있음 — 보완 목록에도 올라가 누구든 이어서 보완
                ctx?.let { c -> JbBowan.bulleo(c, true) { bakkwim?.invoke() } }
                Girok.namgi("jb_olim_bowan", mapOf("id" to id, "seobeo" to r.optString("id")))
                alrigi(cheotMal + dgMal + "올렸습니다. 고맙습니다. 다만 협회 점검에서 손볼 곳이 나와 보완 목록에도 올렸습니다. 그린 분이나 다른 봉사자 누구든 이어서 보완할 수 있습니다. $malMok")
                return
            }
            alrigi(cheotMal + dgMal + "올렸습니다. 협회 점검을 통과해 길눈에 실렸습니다. 고맙습니다." + (if (bm > 0) " 보완 부탁 ${bm}건이 보완 완료되었습니다." else "") + if (mals.length() > 0) " 다음에 손보시면 좋을 곳도 알려 드립니다. $malMok" else "")
        } else {
            o.put("heum", mals); o.put("heumSaek", saeks); mokJeojang()
            ctx?.let { c -> JbBowan.bulleo(c, true) { bakkwim?.invoke() } }   // 2.13.0 보완 부탁 목록을 새로
            Girok.namgi("jb_olim_heum", mapOf("id" to id, "su" to ppal))
            alrigi("${JbBowan.BUTAK} 협회 점검에서 고칠 곳이 ${maxOf(ppal, 1)}가지 나와 아직 올리지 않았습니다. $malMok 이름이 빠진 것은 이 화면에서 바로 넣고 다시 올리시면 되고, 걸음이나 표시가 빠진 구간은 다시 걸어 새로 그려 주십시오. 처음엔 누구나 그렇습니다. 요령은 내 기록 탭 교육 마당의 ${JbMadang.doumPyeon((0 until mals.length()).map { mals.optString(it) })}편 동영상에 짧게 담겨 있습니다.")   // 2.23.0
        }
    }

    /** 올리기 본문 — 웹 길 보관소(jeom.php save)와 같은 모양에 목소리 토막(소리 b64)·몸 센서 기록을 붙임 */
    private fun bonmun(c: Context, g: JSONObject): String {
        val sori = JSONArray()
        val sr = g.optJSONArray("sori") ?: JSONArray()
        for (i in 0 until sr.length()) {
            val tm = sr.optJSONObject(i) ?: continue
            val o = JSONObject().put("st", tm.optInt("st")).put("cho", tm.optDouble("cho")).put("pyosi", tm.optString("pyosi")).put("t", tm.optInt("t")).put("pail", tm.optString("pail"))
            try {
                val f = File(Tomak.pyeolDae(c), tm.optString("pail"))
                if (f.exists()) o.put("b64", android.util.Base64.encodeToString(f.readBytes(), android.util.Base64.NO_WRAP))
            } catch (e: Exception) {}
            sori.put(o)
        }
        val sijak = if (g.has("sijak_unix")) g.optDouble("sijak_unix") else g.optDouble("sijak") + 978307200.0
        val kkeut = if (g.has("kkeut")) g.optDouble("kkeut") + 978307200.0 else sijak
        val from = g.optString("from", ""); val to = g.optString("to", "")
        val b = JSONObject()
        b.put("app_id", g.optString("id"))
        b.put("title", if (from.isEmpty() || to.isEmpty()) "" else "$from → $to")
        b.put("from", from); b.put("to", to)
        b.put("who", JabongNae.ireum); b.put("who_kind", "jabong"); b.put("jabong", g.optString("beonho"))
        b.put("secs", (kkeut - sijak).toInt()); b.put("steps", g.optInt("georeum", 0)); b.put("stride", g.optDouble("bopok", Seoljeong.bopok))
        b.put("bopokMode", g.optString("bopokMode", Seoljeong.bopokMode).let { if (it == "jaem") Seoljeong.bopokMode else it })   // 2.15.0 옛 길의 "jaem" 도 바로잡아 보냄
        b.put("pts", g.optJSONArray("pts") ?: JSONArray()); b.put("marks", g.optJSONArray("marks") ?: JSONArray())
        b.put("gs", g.optJSONArray("gs") ?: JSONArray()); b.put("sori", sori)
        // 2.43.0 보폭 세 번 기록·보폭 근원, 2.42.0 말하며 걷기의 말 기록 — 협회 원본에 함께 남김
        g.optString("bopokGeunwon", "").takeIf { it.isNotEmpty() }?.let { b.put("bopokGeunwon", it) }
        g.optJSONObject("bopok3")?.let { b.put("bopok3", it) }
        g.optJSONObject("neungryeok")?.let { b.put("neungryeok", it) }
        g.optJSONArray("malgirok")?.takeIf { it.length() > 0 }?.let { b.put("malgirok", it) }
        g.optJSONObject("yeok")?.let { b.put("yeok", it) }   // 2.45.0 (자봉 6단계) 지하철역 안 토막 — 협회가 역 단위로 모음
        b.put("app", "android-jabong-" + JabongPan.pan)
        // 2.21.0 AI 밑그림과 견준 것 — 협회 점검에 참고로만(점지도에는 싣지 않음)
        g.optJSONObject("mit")?.let { m ->
            val mo = JSONObject().put("geori", m.optInt("geori")).put("kkeok", m.optJSONArray("kkeok")?.length() ?: 0)
            g.optJSONArray("mitEotgan")?.let { mo.put("eotgan", it) }
            g.optJSONArray("mitPajim")?.let { mo.put("pajim", it) }
            b.put("mit", mo)
        }
        return b.toString()
    }

    // MARK: 저장

    fun jeojang() {
        val g = gil ?: return
        try {
            g.put("pts", pts); g.put("marks", marks); g.put("gs", gs)
            jigeumPail()?.writeText(g.toString())
        } catch (e: Exception) {}
    }

    private fun mokJeojang() {
        try { mokPail()?.writeText(geurinGil.toString()) } catch (e: Exception) {}
    }

    private fun alrigi(t: String) {
        allim = t
        if (jjalge) { tomakDaegi = null; bakkwim?.invoke(); return }   // 2.42.0 말로 남긴 표시 — 소리·진동만(제 말소리가 받아쓰기에 섞이지 않게)
        val td = tomakDaegi
        tomakDaegi = null
        if (td != null) Sori.mal(t, MalGeup.ANNAE) { tomakYeolgi(td.first, td.second) } else Sori.mal(t, MalGeup.ANNAE)
        bakkwim?.invoke()
    }

    // MARK: 2.34.0 꺾임 재기·굽은 길 (261025-A30, 아이폰 2.34.0과 같음)

    private fun dolGak(a: JSONObject, p: JSONObject): Double? = when {
        a.has("dg0") && p.has("dg") -> p.getDouble("dg") - a.getDouble("dg0")
        a.has("h0") && p.has("h") -> gakCha(a.getDouble("h0"), p.getDouble("h"))
        else -> null
    }

    /** 1초마다 — 꺾임을 누른 뒤 몸이 다 돌았는지 살펴, 다 돌았으면 몇 시 방향인지 정함 */
    private fun kkeokJaegiBoda(p: JSONObject) {
        val kj = kkeokJaegi ?: return
        val now = System.currentTimeMillis()
        val dol = when {   // 마지막으로 크게 돈 때보다 10도 넘게 더 돌았으면 아직 도는 중
            p.has("dg") && kj.has("dgMa") -> abs(p.getDouble("dg") - kj.getDouble("dgMa")) > 10
            p.has("h") && kj.has("hMa") -> abs(gakCha(kj.getDouble("hMa"), p.getDouble("h"))) > 10
            else -> false
        }
        if (dol) { if (p.has("dg")) kj.put("dgMa", p.getDouble("dg")); if (p.has("h")) kj.put("hMa", p.getDouble("h")); kj.put("tMa", now) }
        val jinan = now - kj.optLong("t0")
        val gaman = now - kj.optLong("tMa")
        if (!((jinan >= 4000 && gaman >= 2500) || jinan >= 12000)) return
        kkeokJaegiKkeut(kj, p)
    }

    /** 꺾임 재기를 마침 — 25도보다 적게 돌았으면 꺾임이 아니므로 지움. gangje 면 말 없이 조용히 마침 */
    private fun kkeokJaegiKkeut(kj: JSONObject, p: JSONObject, gangje: Boolean = false) {
        kkeokJaegi = null
        val i = kj.optInt("idx", -1)
        if (i < 0 || i >= marks.length() || marks.optJSONObject(i)?.optString("name") != "꺾임") return
        val d = dolGak(kj, p)
        if (d == null || abs(d) < 25) {
            pyosiBbaegi(i); jeojang()
            Girok.namgi("jb_kkeok_jaem", mapOf("gak" to (d?.roundToInt() ?: -999), "jium" to true))
            if (!gangje) alrigi("몸이 돈 각도가 작아 꺾임으로 남기지 않았습니다. 길이 꺾였으면 꺾는 자리에서 다시 눌러 주십시오. 천천히 굽은 길이면 굽은 길 시작과 끝을 써 주십시오.")
            return
        }
        val s = sigye(d)
        val ireum = "${s}시 방향으로 꺾임"
        marks.optJSONObject(i)?.apply { put("name", ireum); remove("kind") }
        jaenKkeok = i to System.currentTimeMillis()
        majimakKkeokim = System.currentTimeMillis()
        jeojang()
        Girok.namgi("jb_kkeok_jaem", mapOf("gak" to d.roundToInt(), "si" to s, "jairo" to (kj.has("dg0") && p.has("dg"))))
        if (gangje) return
        var mal = "${ireum}으로 남겼습니다. 틀렸으면 말로 표시를 누르고 몇 시 방향인지 말씀해 주십시오."
        if (ctx?.let { Tomak.kyeojim(it) } == true) mal += " 딩동 소리가 나면, 꺾는 곳에서 손이나 지팡이로 알 수 있는 것을 한마디로 말씀해 주십시오. 예를 들면 벽이 끝나는 모서리입니다."
        if (i == marks.length() - 1) tomakDaegi = ireum to (marks.optJSONObject(i)?.optInt("st") ?: 0)
        alrigi(mal)
    }

    /** 굽은 길을 닫음 — 시작과 끝 사이에 몸이 돈 각도·걸음·거리를 시작 표시에 적음. 20도보다 적게 돌았으면 곧은 길로 보고 지움 */
    private fun gubeunMatgi(go: JSONObject, p: JSONObject, m0: JSONObject?, gangje: Boolean = false) {
        gubeunOpen = null
        val i = go.optInt("idx", -1)
        if (i < 0 || i >= marks.length()) return
        val d = dolGak(go, p)
        val n = maxOf(0, p.optInt("st") - go.optInt("st"))
        if (d == null || abs(d) < 20) {
            pyosiBbaegi(i); jeojang()
            Girok.namgi("jb_gubeun", mapOf("gak" to (d?.roundToInt() ?: -999), "jium" to true))
            if (!gangje) alrigi("굽은 정도가 작아 곧은 길로 보고 굽은 길 표시를 지웠습니다.")
            return
        }
        val s = sigye(d)
        val e = m0 ?: JSONObject().apply {
            put("t", p.optInt("t")); put("st", p.optInt("st"))
            for (k in listOf("h", "lat", "lon", "acc", "hy", "st2", "dg")) if (p.has(k)) put(k, p.get(k))
        }
        val dist = geori(go, e)
        val sijakIreum = "${s}시 방향으로 굽은 길 시작"
        marks.optJSONObject(i)?.apply { put("name", sijakIreum); put("cnt", n); put("dist", dist) }
        e.put("name", "굽은 길 끝"); e.put("kind", "굽은 길"); e.put("pairOf", sijakIreum)
        marks.put(e); jeojang()
        Girok.namgi("jb_gubeun", mapOf("gak" to d.roundToInt(), "si" to s, "georeum" to n, "jairo" to (go.has("dg0") && p.has("dg"))))
        if (!gangje) alrigi("${n}걸음, 약 ${dist}미터 동안 ${s}시 방향으로 천천히 굽은 길로 적었습니다. 길눈이 굽은 길 앞에서 미리 알려 드립니다.")
    }

    /** 멈춤·마침 전에 — 재던 꺾임과 열린 굽은 길을 지금 자리로 마무리 */
    private fun jaegiMatgi() {
        dolGugan = null; gojeongSu = 0   // 2.35.0 멈추면 돌던 구간도 새로
        if (sangtae != Sangtae.GEOREUM || (kkeokJaegi == null && gubeunOpen == null)) return
        val p = jigeumJari()
        kkeokJaegi?.let { kkeokJaegiKkeut(it, p, gangje = true) }
        gubeunOpen?.let { gubeunMatgi(it, p, null, gangje = true) }
    }

    // MARK: 2.35.0 꺾임·굽은 길 저절로 남기기 (261026-A31, 이사장님 승인 2026-10-26 「1」, 아이폰 자봉 2.35.0과 같음)
    //   몸이 3초에 9도 넘게 돌기 시작하면 구간을 열고, 3초 넘게 곧게 가면 닫음. 모두 35도 넘게 돌았으면
    //   12걸음 안에 다 돌았으면 꺾임, 더 길게 돌았으면 굽은 길(시작·끝)로 남김. 손으로 남긴 꺾임·굽은 길이 그 구간에 있으면 남기지 않음. 위성은 쓰지 않음

    private fun ptDg(i: Int): Double? = pts.optJSONObject(i)?.let { if (it.has("dg")) it.getDouble("dg") else null }

    private fun jadongBoda() {
        val n = pts.length()
        if (n < 6) return
        val dNow = ptDg(n - 1) ?: return
        val d4 = ptDg(n - 4) ?: return
        val ppareum = abs(dNow - d4)
        val dg = dolGugan
        if (dg == null) {
            if (ppareum >= 9) { dolGugan = Triple(n - 4, d4, pts.getJSONObject(n - 4).optInt("st")); gojeongSu = 0 }
            return
        }
        if (ppareum < 6) gojeongSu++ else gojeongSu = 0
        if (gojeongSu < 3 && n - 1 - dg.first < 120) return
        dolGugan = null; gojeongSu = 0
        val iKkeut = maxOf(dg.first + 1, n - 4)
        if (iKkeut >= n) return
        val dEnd = ptDg(iKkeut) ?: return
        val total = dEnd - dg.second
        if (abs(total) < 35) return
        val st0 = dg.third
        val pk = pts.getJSONObject(iKkeut)
        val st1 = pk.optInt("st")
        if (openPair != null || rideMode.isNotEmpty()) return
        for (i in 0 until marks.length()) {
            val m = marks.optJSONObject(i) ?: continue
            val st = m.optInt("st"); val nm = m.optString("name"); val kd = m.optString("kind")
            if (st >= st0 - 5 && st <= st1 + 5 && (nm.contains("꺾임") || nm.contains("굽은 길") || kd == "꺾임" || kd == "굽은 길")) return
        }
        val s = sigye(total)
        val georeumSu = maxOf(0, st1 - st0)
        fun pyo(p: JSONObject, name: String) = JSONObject().apply {
            put("t", p.optInt("t")); put("st", p.optInt("st")); put("name", name)
            for (k in listOf("h", "lat", "lon", "acc", "hy", "st2", "dg")) if (p.has(k)) put(k, p.get(k))
            put("jadong", true)
        }
        val mal: String
        if (georeumSu <= 12) {
            val m = pyo(pts.getJSONObject((dg.first + iKkeut) / 2), "${s}시 방향으로 꺾임")
            pyosiNeoki(m)
            jadongMaSt = listOf(m.optInt("st"))
            majimakKkeokim = System.currentTimeMillis()
            mal = "${s}시 방향 꺾임을 저절로 남겼습니다."
        } else {
            val a = pts.getJSONObject(dg.first)
            val sijakIreum = "${s}시 방향으로 굽은 길 시작"
            val m0 = pyo(a, sijakIreum).apply { put("kind", "굽은 길"); put("cnt", georeumSu) }
            val m1 = pyo(pk, "굽은 길 끝").apply { put("kind", "굽은 길"); put("pairOf", sijakIreum) }
            m0.put("dist", geori(m0, m1))
            pyosiNeoki(m0); pyosiNeoki(m1)
            jadongMaSt = listOf(m0.optInt("st"), m1.optInt("st"))
            mal = "${georeumSu}걸음 동안 ${s}시 방향으로 굽은 길을 저절로 남겼습니다."
        }
        jadongMa = System.currentTimeMillis()
        jeojang()
        Jindong.hagi(if (total > 0) "right" else "left")
        Girok.namgi("jb_jadong", mapOf("gak" to total.roundToInt(), "si" to s, "georeum" to georeumSu, "jong" to if (georeumSu <= 12) "kkeok" else "gubeun"))
        // 2.44.0 꺾임 먼저 찾기 — 말하며 걷기 중이면 말 대신 그 단추에 불·소리·진동(제 말소리가 받아쓰기에 섞이지 않게)
        if (JbMalgeotgi.kyeojim) {
            JbMalgeotgi.bulKyeogi(if (georeumSu <= 12) bulDanchu("${s}시 방향으로 꺾임") else "굽은 길 시작")
            Eum.naegi(EumJong.HWAKSIN)
            jjalge = true
            try { alrigi("$mal 맞으면 꺾임이라고 하시고, 틀렸으면 아니야라고 하십시오.") } finally { jjalge = false }
        } else alrigi("$mal 맞으면 꺾임을 누르시고, 틀렸으면 방금 저절로 남긴 표시 빼기를 누르십시오.")
        bakkwim?.invoke()
    }

    // MARK: 2.44.0 (261129-A41, 이사장님 승인 자봉 4단계) 짝 표시 없애기·걷는 자리 점검·다 걸은 뒤 읽기

    /** 열린 계단·횡단보도 짝을 p 자리에서 닫음(저절로) — 사이 걸음과 거리를 시작 표시에 적고, 끝 표시에 jadong 을 붙임 */
    private fun jjakDatgi(p: JSONObject, iyu: String) {
        val o = openPair ?: return
        val jj = PAIR[o.optString("name")] ?: return
        if (jj.ride) return
        val m = JSONObject()
        m.put("t", p.optInt("t")); m.put("st", maxOf(p.optInt("st"), o.optInt("st"))); m.put("name", jj.end)
        for (k in listOf("h", "lat", "lon", "acc", "hy", "st2", "dg", "ralt")) if (p.has(k)) m.put(k, p.get(k))
        val n = m.optInt("st") - o.optInt("st")
        val d = geori(o, m)
        marks.optJSONObject(o.optInt("idx"))?.apply { put("cnt", n); put("dist", d) }
        if (jj.kind == "계단") nopiCha(o.optInt("idx"), m)?.let { marks.optJSONObject(o.optInt("idx"))?.put("nopi", it) }   // 2.45.0
        m.put("pairOf", o.optString("name")); m.put("kind", jj.kind); m.put("jadong", true); m.put("jadongIyu", iyu)
        openPair = null
        pyosiNeoki(m)
        jeojang()
        Girok.namgi("jb_jjak_jadong", mapOf("name" to jj.end, "iyu" to iyu, "cnt" to n))
    }

    /** 계단 안에서 높이(기압)가 1미터 넘게 바뀐 뒤, 4초 동안 3걸음 넘게 걸었는데 높이가 그대로면 계단이 끝난 것 */
    private fun gyedanBoda() {
        val o = openPair ?: return
        if (PAIR[o.optString("name")]?.kind != "계단") return
        val n = pts.length()
        val pi = o.optInt("pi", n)
        if (n < 6 || n - pi < 6) return
        fun nopi(i: Int): Double? = pts.optJSONObject(i)?.let { if (it.has("ralt")) it.getDouble("ralt") else null }
        val a0 = nopi(pi) ?: return
        val now = nopi(n - 1) ?: return
        val ap4 = nopi(n - 5) ?: return
        val gr = (pts.optJSONObject(n - 1)?.optInt("st") ?: 0) - (pts.optJSONObject(n - 5)?.optInt("st") ?: 0)
        if (abs(now - a0) >= 1.0 && abs(now - ap4) < 0.15 && gr >= 3) {
            jjakDatgi(pts.getJSONObject(n - 5), "nopi")
            Eum.naegi(EumJong.HWAKSIN); Jindong.hagi("short")
            if (JbMalgeotgi.kyeojim) {
                JbMalgeotgi.bulKyeogi("계단 끝")
                jjalge = true
                try { alrigi("계단 끝을 저절로 남겼습니다.") } finally { jjalge = false }
            } else alrigi("계단이 끝난 것을 높이로 알아보고 계단 끝을 저절로 남겼습니다.")
        }
    }

    /** 걷는 자리 점검 — 30초 동안 몸 센서는 걸음을 세는데 폰 걸음 센서가 거의 세지 못하거나, 둘이 크게 다르면 바로 알림(90초에 한 번까지) */
    private val jgHist = ArrayDeque<Triple<Long, Int, Int>>()
    private var jgMa = 0L
    private fun jariJeomgeom(p: JSONObject) {
        if (rideMode.isNotEmpty() || !p.has("st2")) { jgHist.clear(); return }
        val now = System.currentTimeMillis()
        val st = p.optInt("st"); val st2 = p.optInt("st2")
        jgHist.addLast(Triple(now, st, st2))
        while (jgHist.isNotEmpty() && now - jgHist.first().first > 30000) jgHist.removeFirst()
        if (now - jgMa < 90000 || jgHist.size < 20) return
        val a = jgHist.first()
        val d1 = st - a.second; val d2 = st2 - a.third
        val mal = when {
            d2 >= 20 && d1 <= 2 -> "걸음이 세어지지 않고 있습니다. 폰을 가슴 앞에 바로 들고 걸어 주십시오."
            d1 >= 20 && d2 >= 10 && abs(d1 - d2).toDouble() / d1 > 0.35 -> "걸음이 고르게 세어지지 않습니다. 폰을 가슴 앞에 바로 들고 일정하게 걸어 주십시오."
            else -> return
        }
        jgMa = now
        Girok.namgi("jb_jari_jeomgeom", mapOf("d1" to d1, "d2" to d2))
        alrigi(mal)
    }

    /** 방금 마친 길 */
    fun majimakGil(): JSONObject? = majimakId?.let { gilChatgi(it) }

    /** 다 걸은 뒤 읽기 — 남긴 표시를 걸음 차례로, 앞 표시에서 몇 걸음 가서 무엇인지 */
    fun gilIlgiMal(g: JSONObject?): String {
        val ms = g?.optJSONArray("marks") ?: return "읽어 드릴 길이 없습니다."
        val list = (0 until ms.length()).mapNotNull { ms.optJSONObject(it) }.sortedBy { it.optInt("st") }
        if (list.isEmpty()) return "남기신 표시가 없습니다."
        val sb = StringBuilder("남기신 표시를 차례로 읽어 드립니다.")
        var ap = 0
        list.forEachIndexed { i, m ->
            val st = m.optInt("st"); val gap = st - ap; ap = maxOf(ap, st)
            sb.append(" ${i + 1}, ").append(if (gap <= 0) "같은 자리에서 " else "${gap}걸음 가서 ").append(m.optString("name"))
            val kd = m.optString("kind")
            if (m.has("cnt") && kd == "계단") sb.append(", ${m.optInt("cnt")}칸")
            else if (m.has("cnt") && (kd == "횡단보도" || kd == "굽은 길" || kd == "낙상 주의") && !m.has("pairOf")) sb.append(", ${m.optInt("cnt")}걸음")
            if (m.optBoolean("jadong")) sb.append(if (m.optBoolean("hwagin")) ", 폰이 찾고 확인하심" else ", 폰이 찾음")
            sb.append(".")
        }
        val gr = g.optInt("georeum", 0)
        if (gr > ap) sb.append(" 마지막 표시에서 ${gr - ap}걸음 가서 도착.")
        sb.append(" 틀린 곳이 있으면 이 길을 지우고 다시 그려 주십시오.")
        return sb.toString()
    }

    /** 2.35.0 표시를 걸음 차례에 맞는 자리에 끼워 넣고, 뒤에 열려 있는 짝들의 번호를 하나씩 밂 */
    private fun pyosiNeoki(m: JSONObject) {
        val st = m.optInt("st")
        var i = marks.length()
        for (k in 0 until marks.length()) { if ((marks.optJSONObject(k)?.optInt("st") ?: 0) > st) { i = k; break } }
        val sae = JSONArray()
        for (k in 0 until marks.length()) { if (k == i) sae.put(m); sae.put(marks.get(k)) }
        if (i == marks.length()) sae.put(m)
        marks = sae
        gil?.put("marks", marks)
        for (o in listOfNotNull(openPair, nakOpen, gubeunOpen, kkeokJaegi)) { val k = o.optInt("idx", -1); if (k >= i) o.put("idx", k + 1) }
        jaenKkeok?.let { if (it.first >= i) jaenKkeok = (it.first + 1) to it.second }
    }

    /** 2.35.0 방금 저절로 남긴 표시 빼기 */
    fun jadongBbaegi() {
        if (jadongMa == 0L || jadongMaSt.isEmpty()) { alrigi("뺄 표시가 없습니다."); return }
        var ppaen = 0
        for (st in jadongMaSt) {
            for (i in marks.length() - 1 downTo 0) {
                val m = marks.optJSONObject(i) ?: continue
                if (m.optBoolean("jadong") && m.optInt("st") == st) { pyosiBbaegi(i); ppaen++; break }
            }
        }
        jadongMa = 0L; jadongMaSt = emptyList()
        jeojang()
        Girok.namgi("jb_jadong_bbaegi", mapOf("su" to ppaen))
        alrigi(if (ppaen > 0) "방금 저절로 남긴 표시를 뺐습니다." else "뺄 표시가 없습니다.")
        bakkwim?.invoke()
    }

    /** 표시 하나를 빼고, 뒤에 열려 있는 짝들의 번호를 하나씩 당김 */
    private fun pyosiBbaegi(i: Int) {
        if (i < 0 || i >= marks.length()) return
        marks.remove(i)
        for (o in listOfNotNull(openPair, nakOpen, gubeunOpen, kkeokJaegi)) { val k = o.optInt("idx", -1); if (k > i) o.put("idx", k - 1) }
        jaenKkeok?.let { jaenKkeok = if (it.first > i) (it.first - 1) to it.second else if (it.first == i) null else it }
    }

    /** 2.10.0 표시를 남긴 뒤 짧게 담을 차례(표시 이름, 걸음 자리) */
    private var tomakDaegi: Pair<String, Int>? = null

    /** 2.10.0 표시 안내 말이 끝나면 짧게 귀를 열어 그 자리 모습을 담음(약속 일곱) */
    private fun tomakYeolgi(name: String, st: Int) {
        val c = ctx ?: return
        val id = gil?.optString("id") ?: return
        if (!Tomak.kyeojim(c) || sangtae != Sangtae.GEOREUM || mureum != null || malDeutneun) return
        val majimak = if (marks.length() > 0) marks.optJSONObject(marks.length() - 1) else null
        if (majimak?.optInt("st") != st) return
        val t = chobun
        Eum.naegi(EumJong.DINGDONG)
        main.postDelayed({
            Tomak.yeolgi(c, st, name, id, t) { tm ->
                if (tm == null || gil?.optString("id") != id) return@yeolgi
                val g = gil ?: return@yeolgi
                val arr = g.optJSONArray("sori") ?: org.json.JSONArray().also { g.put("sori", it) }
                arr.put(tm)
                jeojang()
                Jindong.hagi("arrive")
                Girok.namgi("jb_tomak", mapOf("st" to st, "cho" to tm.optDouble("cho")))
            }
        }, 450)
    }

    // MARK: 작은 셈

    private fun geori(a: JSONObject, b: JSONObject): Int {
        if (!a.has("lat") || !b.has("lat")) return 0
        return Wichi.geori(a.getDouble("lat"), a.getDouble("lon"), b.getDouble("lat"), b.getDouble("lon")).roundToInt()
    }

    /** 각도들의 평균(0~360, 북쪽 근처에서 섞여도 바르게) */
    private fun pyeonggyun(gs: List<Double>): Double {
        val p = Math.PI / 180
        val x = gs.sumOf { cos(it * p) }
        val y = gs.sumOf { sin(it * p) }
        var d = atan2(y, x) / p
        if (d < 0) d += 360.0
        return d
    }

    /** a 에서 b 로 돈 각도(-180~180, 오른쪽이 +) */
    /** 2.10.1 돈 각도(오른쪽 +) → 시계 방향 시(1~11, 12와 6은 피함 — 꺾임이므로) */
    private fun sigye(d: Double): Int {
        var s = Math.round(d / 30).toInt()
        if (s == 0) s = if (d > 0) 1 else -1
        if (s >= 6) s = 5 else if (s <= -6) s = -5
        return if (s > 0) s else 12 + s
    }

    private fun gakCha(a: Double, b: Double): Double {
        var d = (b - a) % 360
        if (d > 180) d -= 360
        if (d < -180) d += 360
        return d
    }
}
