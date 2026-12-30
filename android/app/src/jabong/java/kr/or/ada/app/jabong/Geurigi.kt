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
    val MARKS = listOf("계단 시작", "올라가는 계단 시작", "내려가는 계단 시작", "계단 끝", "오름턱", "내림턱", "횡단보도 건너기 시작", "횡단보도 건너기 끝",
        "9시 방향으로 꺾임", "3시 방향으로 꺾임", "점자블록 끊김", "문", "엘리베이터", "버스 정류장", "지하철 개찰구", "조심할 곳",
        "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림", "지하철 탐", "지하철 내림", "버스 탐", "버스 내림",
        // 2.20.0 (261010-A16, 이사장님 승인 2026-10-10 — 청계천 첫 따라 걷기 뒤) 낙상 주의 구간(어느 쪽인지 시계 방향으로)·길 폭·되돌아가는 곳
        "낙상 주의 시작 3시 쪽", "낙상 주의 시작 9시 쪽", "낙상 주의 시작 양쪽", "낙상 주의 끝", "길 폭 좁음", "길 폭 보통", "길 폭 넓음", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴", "되돌아가는 곳",
        // 2.34.0 (261025-A30, 이사장님 승인 2026-10-25 — 박재욱 현장영상해설사 물음) 꺾임 하나(각도는 폰이 잼)·굽은 길
        "꺾임", "굽은 길 시작", "굽은 길 끝",
        // 2.34.0 점자블록 — 길은 가까운 길로 그리고, 점자블록은 있는지 없는지만 남김(이사장님 승인 2026-10-25)
        "점자블록 있음", "점자블록 다시 이어짐",
        // 2.40.0 (261126 이사장님 지시) 지점어 오르막·내리막 — 비탈이 시작되는 자리에서 누름
        "오르막", "내리막",
        // 2.503.0 (이사장님 승인 2026-12-09 「1」) 걷는 화면 행동 단추 채우기 — 바깥 길 갈림길·음향신호기·차 드나드는 곳·볼라드·지하철 출입구·화장실·쉴 곳
        "점자블록 갈림", "음향신호기 있는 곳", "차 드나드는 곳", "볼라드", "지하철 출입구", "화장실", "쉴 곳")
    /** 자주 쓰는 표시 — 겉에 크게 */
    /** 2.34.0 꺾임은 하나로 — 몇 시 방향인지는 폰의 회전 센서가 몸이 돈 만큼 재서 정함 */
    val JAJU = listOf("꺾임", "굽은 길 시작", "굽은 길 끝", "올라가는 계단 시작", "내려가는 계단 시작", "계단 끝", "횡단보도 건너기 시작", "횡단보도 건너기 끝", "문")
    class Jjak(val end: String, val kind: String, val up: String, val ride: Boolean)
    val PAIR = mapOf(
        "계단 시작" to Jjak("계단 끝", "계단", "", false),   // 다음 판 — 오르내림은 폰이 높이로 바로잡음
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
        "올라가는계단" to "올라가는 계단 시작", "오르막계단" to "올라가는 계단 시작", "계단올라감" to "올라가는 계단 시작", "계단시작" to "계단 시작", "계단" to "계단 시작",   // 다음 판 — 「계단」만 들으면 「계단 시작」(전에는 늘 올라가는 계단으로 바꿈)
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
        // 다음 판(이사장님 결정 2026-12-01 「1」) 되돌아가는 곳을 막다른 길과 3시·9시 방향 유턴으로 나눔. 도는 쪽을 말하지 않으면 폰이 몸이 돈 쪽으로 정함
        "막다른길" to "막다른 길", "막다른곳" to "막다른 길", "막힌길" to "막다른 길", "길없음" to "막다른 길", "길이없어" to "막다른 길", "길이없음" to "막다른 길",
        "우측으로유턴" to "3시 방향으로 유턴", "오른쪽으로유턴" to "3시 방향으로 유턴", "오른쪽유턴" to "3시 방향으로 유턴", "우측유턴" to "3시 방향으로 유턴",
        "3시유턴" to "3시 방향으로 유턴", "3시방향유턴" to "3시 방향으로 유턴", "3시방향으로유턴" to "3시 방향으로 유턴", "우측으로되돌아" to "3시 방향으로 유턴", "오른쪽으로돌아" to "3시 방향으로 유턴",
        "좌측으로유턴" to "9시 방향으로 유턴", "왼쪽으로유턴" to "9시 방향으로 유턴", "왼쪽유턴" to "9시 방향으로 유턴", "좌측유턴" to "9시 방향으로 유턴",
        "9시유턴" to "9시 방향으로 유턴", "9시방향유턴" to "9시 방향으로 유턴", "9시방향으로유턴" to "9시 방향으로 유턴", "좌측으로되돌아" to "9시 방향으로 유턴", "왼쪽으로돌아" to "9시 방향으로 유턴",
        "유턴" to "유턴", "되돌아" to "유턴", "되돌아가는곳" to "유턴", "돌아서는곳" to "유턴", "되돌아감" to "유턴",
        // 2.40.0 오르막·내리막
        "오르막" to "오르막", "오르막길" to "오르막", "오르막시작" to "오르막", "올라가는길" to "오르막", "비탈오름" to "오르막",
        "내리막" to "내리막", "내리막길" to "내리막", "내리막시작" to "내리막", "내려가는길" to "내리막", "비탈내림" to "내리막",
        // 2.42.0 말하며 걷기 — 평소 말투(「계단 올라가요」 「건널목 건너요」 「3시로 꺾어요」)도 알아들음
        // 2.503.0 (이사장님 승인 2026-12-09 「1」) 새 표시 다른 말
        "음향신호기있는곳" to "음향신호기 있는 곳", "음향신호기있음" to "음향신호기 있는 곳", "신호기있음" to "음향신호기 있는 곳", "신호기있는곳" to "음향신호기 있는 곳",
        "차드나드는곳" to "차 드나드는 곳", "차나오는곳" to "차 드나드는 곳", "차출입구" to "차 드나드는 곳", "차량출입구" to "차 드나드는 곳", "주차장입구" to "차 드나드는 곳", "주차장출입구" to "차 드나드는 곳",
        "볼라드" to "볼라드", "차막는기둥" to "볼라드", "차단봉" to "볼라드", "말뚝" to "볼라드",
        "지하철출입구" to "지하철 출입구", "지하철입구" to "지하철 출입구", "역입구" to "지하철 출입구", "역출입구" to "지하철 출입구", "지하철역입구" to "지하철 출입구",
        "화장실" to "화장실", "쉴곳" to "쉴 곳", "쉼터" to "쉴 곳", "벤치" to "쉴 곳", "의자" to "쉴 곳",
        "갈림길" to "점자블록 갈림", "점자블록갈림" to "점자블록 갈림", "갈래길" to "점자블록 갈림",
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
        set(v) { field = v; Wichi.geurigiGil = v != null }   // 2.504.0 그리는 동안만 정밀 위치
    /** 다음 판 — 지금 그리는 길 번호(동영상 파일 이름) */
    val gilId: String? get() = gil?.optString("id")?.takeIf { it.isNotEmpty() }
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
    private var manboGijun = 0   // 2.516.18 다시 걷기 때까지 이미 걸은 걸음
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
        // 2.504.0 (261217-A49, 아이폰 I50과 같음) 올린 길의 폰 속 원본은 줄이지 않음 — 협회 나스가 랜섬웨어로 잠긴 뒤에는 폰에 남은 것이 하나뿐인 원본일 수 있음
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
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ malgi(m, MalGeup.ANNAE) }, 3000)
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
        // 2.516.18 (할일장 대클 211번, 이사장님 12-30) 다시 걷기 뒤에 늘어난 걸음끼리만 견줌 — 앞서 걸은 걸음까지 헛걸음으로 빼 사라지던 일
        val manbo = Wichi.georeumSu - stGijun - manboGijun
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
        manboGijun = maxOf(0, Wichi.georeumSu - stGijun)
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
    // MARK: 다음 판(이사장님 결정 2026-12-01 「1」) 갈림길 갈래 넣기 — 시계 방향마다 갈래를 몇 개든, 시간 제한 없이

    /** 갈래를 넣는 중인 갈림길 표시 — 자리 번호가 아니라 그 표시 자체를 붙들어(저절로 남긴 표시가 앞에 끼어도 어긋나지 않게) */
    private var garaeMark: JSONObject? = null
    /** 갈래를 넣는 중인 갈림길 표시의 marks 자리, 없으면 -1 */
    val garaeIdx: Int get() = garaeMark?.let { gm -> (0 until marks.length()).firstOrNull { marks.optJSONObject(it) === gm } } ?: -1
    /** 고른 시계 방향(1~12), 고르지 않았으면 0 */
    var garaeSi = 0
    /** 이 역의 승강기 이름(서울교통공사 자료, yudo.php seunggangi) — 갈래 단추로 먼저 내밈 */
    var yeokGarae: List<String> = emptyList(); private set
    var yeokSeungMun: Set<String> = emptySet(); private set
    val GARAE_JONG = listOf("화장실", "출구", "올라가는 에스컬레이터", "내려가는 에스컬레이터", "올라가는 계단", "내려가는 계단",
        "엘리베이터", "개찰구", "승강장", "환승 통로", "고객안내센터")
    /** 2.503.0 (이사장님 승인 2026-12-09 「1」) 바깥 길 갈림길의 갈래 */
    val GARAE_BAKKAT = listOf("횡단보도", "버스 정류장", "지하철 출입구", "건물 입구", "올라가는 계단", "내려가는 계단", "엘리베이터", "화장실", "쉴 곳", "막다른 길")

    /** 지금 넣은 갈래들 — 「2시 쪽 엘리베이터, 9시 쪽 내려가는 계단」 */
    fun garaeMal(): String {
        val m = marks.optJSONObject(garaeIdx) ?: return ""
        val a = m.optJSONArray("garaeMok") ?: return ""
        return (0 until a.length()).mapNotNull { a.optJSONObject(it) }.joinToString(", ") { "${it.optInt("si")}시 쪽 ${it.optString("gal")}" }
    }

    /** 갈래 하나 넣기 — mal 은 봉사자가 한 말 그대로(있으면), sori 는 그 말의 목소리 토막 번호(있으면) */
    fun garaeNeoki(si: Int, gal: String, mal: String? = null) {
        val m = marks.optJSONObject(garaeIdx) ?: return
        if (si !in 1..12 || gal.isBlank()) return
        val a = m.optJSONArray("garaeMok") ?: JSONArray().also { m.put("garaeMok", it) }
        a.put(JSONObject().apply { put("si", si); put("gal", gal.trim().take(40)); if (!mal.isNullOrBlank()) put("mal", mal.trim().take(80)) })
        m.put("garae", garaeMal())   // 협회 창고·역 점검 화면은 글 한 줄로 봄
        jeojang()
        garaeSi = 0
        eum(EumJong.HWAKSIN); Jindong.hagi("short")
        Girok.namgi("jb_garae", mapOf("si" to si, "gal" to gal))
        allim = "${si}시 쪽 ${gal}을 넣었습니다."
        // 봉사자가 단추로 넣을 때만 짧게 말함(말로 넣을 때는 제 말소리가 받아쓰기에 섞이지 않게 소리·진동만)
        if (mal == null) malgi(allim, MalGeup.ANNAE)
        bakkwim?.invoke()
    }

    /** 방금 넣은 갈래 빼기 */
    fun garaeBbaegi() {
        val m = marks.optJSONObject(garaeIdx) ?: return
        val a = m.optJSONArray("garaeMok") ?: return
        if (a.length() == 0) return
        a.remove(a.length() - 1); m.put("garae", garaeMal()); jeojang()
        eum(EumJong.TTAENG); Jindong.hagi("long")
        allim = "방금 넣은 갈래를 뺐습니다."; bakkwim?.invoke()
    }

    /** 갈래 다 넣었습니다 — 걷기 화면으로 */
    fun garaeKkeut() {
        if (garaeIdx < 0) return
        val n = marks.optJSONObject(garaeIdx)?.optJSONArray("garaeMok")?.length() ?: 0
        garaeMark = null; garaeSi = 0
        eum(EumJong.HWAKSIN); Jindong.hagi("short")
        allim = "갈래 ${n}개를 넣었습니다. 이어 걸어 주십시오."
        malgi(allim, MalGeup.ANNAE)
        bakkwim?.invoke()
    }

    /** 말로 넣기 — 「2시 엘리베이터, 9시 쪽 내려가는 계단」 「12시 방향 화장실」 여러 갈래를 한 번에. 넣은 수를 돌려줌 */
    private fun garaeMalBadeum(t: String): Int {
        val r = Regex("(1[0-2]|[1-9]|열두|열한|열|아홉|여덟|일곱|여섯|다섯|네|세|두|한)\\s*시\\s*(?:방향|쪽|방면)?\\s*(?:(?:으로|에|은|는)\\s+)?([^,]*?)(?=\\s*(?:1[0-2]|[1-9]|열두|열한|열|아홉|여덟|일곱|여섯|다섯|네|세|두|한)\\s*시|,|$)")
        val su = mapOf("한" to 1, "두" to 2, "세" to 3, "네" to 4, "다섯" to 5, "여섯" to 6, "일곱" to 7, "여덟" to 8, "아홉" to 9, "열" to 10, "열한" to 11, "열두" to 12)
        var n = 0
        for (g in r.findAll(t)) {
            val si = g.groupValues[1].toIntOrNull() ?: su[g.groupValues[1]] ?: continue
            val gal = g.groupValues[2].trim().trimEnd('.', ' ')
            if (gal.isEmpty()) { garaeSi = si; continue }
            garaeNeoki(si, gal, t); n++
        }
        return n
    }

    /** 갈래 「말로 넣기」 단추 — 한 번 듣고 그 말을 고른 시계 방향의 갈래로(여러 갈래를 말하면 모두) */
    fun malloGarae() {
        val c = ctx ?: return
        if (garaeIdx < 0 || malDeutneun) return
        if (JbMalgeotgi.bada) { allim = (if (garaeSi > 0) "${garaeSi}시 쪽에 있는 것을 말씀하십시오." else "몇 시 쪽에 무엇이 있는지 말씀하십시오."); Jindong.hagi("short"); bakkwim?.invoke(); return }   // 2.505.0 이미 듣고 있음
        if (!MalDeutgi.heorakItda(c)) { malgi("말로 넣으려면 마이크와 음성 인식 허락이 필요합니다."); return }
        malDeutneun = true
        bakkwim?.invoke()
        Sori.deutgiSijak()
        eum(EumJong.DINGDONG)
        main.postDelayed({
            JbNokeum.swigi(true)
            val ok = MalDeutgi.deutgi(c, 8) { alts, _ ->
                JbNokeum.swigi(false)
                malDeutneun = false
                Sori.deutgiKkeut()
                val raw = (alts.firstOrNull() ?: "").trim()
                if (raw.isEmpty()) { malgi("말씀이 들리지 않았습니다. 다시 눌러 주십시오."); bakkwim?.invoke(); return@deutgi }
                if (garaeMalBadeum(raw) == 0) { if (garaeSi > 0) garaeNeoki(garaeSi, raw, raw) else { malgi("몇 시 쪽인지 함께 말씀해 주십시오."); bakkwim?.invoke() } }
            }
            if (!ok) { JbNokeum.swigi(false); malDeutneun = false; Sori.deutgiKkeut(); malgi("지금은 마이크를 열지 못했습니다. 단추로 넣어 주십시오.") }
        }, 350)
    }

    /** 이 역의 승강기 이름 받기 — 갈래 단추용 */
    fun yeokGaraeBatgi(yeok: String) {
        val y = yeok.removeSuffix("역")
        if (y.isEmpty()) { yeokGarae = emptyList(); return }
        JbTongsin.getJson("/jeom/yudo.php", mapOf("a" to "seunggangi", "yeok" to y)) { o ->
            val l = ArrayList<String>()
            for (k in listOf("elevator" to "엘리베이터", "escalator" to "에스컬레이터")) {
                val a = o?.optJSONArray(k.first) ?: continue
                for (i in 0 until a.length()) {
                    val s0 = a.optString(i)
                    // "승강기)엘리베이터-약수 3번 출구측 외부#1 (B1-1F)" → "3번 출구측 엘리베이터"
                    val bon = s0.substringAfter("-").substringBefore(" (").substringBefore("#").replace(Regex("^${Regex.escape(y)}(\\([0-9]+\\))?\\s*"), "").trim()
                    if (bon.isNotEmpty()) l.add("$bon ${k.second}".replace("  ", " "))
                }
            }
            yeokGarae = l.distinct().take(12)
            // 승강기 자료에 적힌 문 번호(「섬식(상) 8-4 내부」) — 카메라가 읽은 번호를 맞대 봄
            val mun = HashSet<String>()
            for (k in listOf("elevator", "escalator")) { val a = o?.optJSONArray(k) ?: continue; for (i in 0 until a.length()) Regex("(?<![0-9])(10|[1-9])-([1-4])(?![0-9])").findAll(a.optString(i)).forEach { mun.add(it.value) } }
            yeokSeungMun = mun
        }
    }

    /** 2.45.0 역 안에서 승강장 표시를 남기면 — 화면 쪽이 문 번호 저절로 읽기를 켬 */
    var seungGangjang: (() -> Unit)? = null

    /** 말을 시작한 순간의 자리(걷는 중일 때만) */
    fun jariJapgi(): JSONObject? = if (sangtae == Sangtae.GEOREUM && gil != null) jigeumJari() else null

    private fun malgeotgiKyeogi() {
        val c = ctx ?: return
        // 2.505.0 (261218-A50, 이사장님 지시 12-17) 모두 녹음이 먼저 — 마이크를 열면 글자도 거기서 받음. 끄셨거나 못 열면 예전처럼 말하며 걷기만
        if (Tomak.kyeojim(c) && JbNokeum.sijak(c, gil?.optString("id") ?: "", JbMalgeotgi.sseunda(c))) return
        if (JbMalgeotgi.sseunda(c)) JbMalgeotgi.sijak(c)
    }
    private fun malgeotgiKkeugi() { JbNokeum.datgi(); JbMalgeotgi.datgi() }
    /** 걷는 중에 켜고 끄기를 바꿨을 때 */
    fun maikSaero() { malgeotgiKkeugi(); if (sangtae == Sangtae.GEOREUM) malgeotgiKyeogi(); bakkwim?.invoke() }

    // MARK: 2.505.0 (261218-A50) 걸으며 하는 말 모두 녹음 — 마디마다 말을 시작한 걸음 자리(st)와 때(t)에 묶음

    /** 그리는 동안 폰은 소리를 내지 않음(녹음에 섞이지 않게) — 화면 글과 진동만 */
    private fun eum(j: EumJong) { if (sangtae != Sangtae.GEOREUM) Eum.naegi(j) }
    private fun malgi(t: String, g: MalGeup = MalGeup.ANNAE, f: (() -> Unit)? = null) {
        if (sangtae != Sangtae.GEOREUM) { if (f != null) Sori.mal(t, g) { f() } else Sori.mal(t, g); return }
        allim = t; bakkwim?.invoke(); f?.invoke()
    }

    /** 그리는 화면의 짧은 안내 — 소리 없이 화면 글로 */
    fun hwamyeonMal(t: String) { malgi(t) }

    /** 마디가 열림 — 길 기록에 먼저 적어 둠(앱이 꺼져도 남게) */
    fun nokeumYeolrim(m: JbNokeum.Madi, ttae: Long, id: String): Boolean {
        val g = gil ?: return false
        if (g.optString("id") != id) return false
        val p = jigeumJari()
        m.jari = p
        synchronized(m.o) { m.o.put("t", maxOf(0, ((ttae - sijakMs) / 1000).toInt())); m.o.put("st", p.optInt("st")) }
        val a = g.optJSONArray("nokeum") ?: JSONArray().also { g.put("nokeum", it) }
        a.put(m.o)
        return true
    }
    fun nokeumDam() { jeojang() }
    /** 마이크가 뜻밖에 멎음(전화 등) — 3초 뒤 다시 엶 */
    fun nokeumKkeunkim() {
        bakkwim?.invoke()
        main.postDelayed({ if (sangtae == Sangtae.GEOREUM && !JbNokeum.dolda) { malgeotgiKyeogi(); bakkwim?.invoke() } }, 3000)
    }
    /** 녹음한 마디의 글자 — 표시 말이면 그 마디에 표시 이름을 적어, 들려 드릴 말과 가름 */
    fun nokeumGeulja(alts: List<String>, m: JbNokeum.Madi) {
        val ap = marksMok()
        val z = MalSajeon.ttuk(alts.firstOrNull() ?: "")
        malgeotgiBadeum(alts, m.jari)
        val sae = marksMok().lastOrNull { n -> ap.none { it === n } }
        val myeong = sae?.optString("name") ?: if (z.length <= 10 && (z.startsWith("아니") || z.startsWith("취소") || z.startsWith("지워") || z.startsWith("잘못") || z.startsWith("여기가끝") || z.startsWith("다걸었") || z.startsWith("다넣었"))) "명령" else null
        if (myeong != null) synchronized(m.o) { m.o.put("pyosi", myeong) }
        jeojang()
    }
    /** 지금까지 담은 마디 수 — 화면용 */
    val nokeumSu: Int get() = gil?.optJSONArray("nokeum")?.let { a -> (0 until a.length()).count { a.optJSONObject(it)?.has("pail") == true } } ?: 0

    /** 받아쓴 말 하나 — 표시 이름이면 그 자리에 남기고 단추에 불, 「아니야」면 방금 말로 남긴 표시 빼기, 그 밖은 말 기록 */
    fun malgeotgiBadeum(alts: List<String>, jari: JSONObject?) {
        if (sangtae != Sangtae.GEOREUM || gil == null) return
        val z = MalSajeon.ttuk(alts.firstOrNull() ?: "")
        if (z.isEmpty()) return
        val p = jari ?: jigeumJari()
        // 다음 판 — 확인 칸 「말로 다시 고치기」·「계단 칸 수 말하기」를 누른 뒤 들린 말
        if (malMode != 0) { val md = malMode; malMode = 0; malModeCheori(md, alts, if (md == 1) (banggeumJari ?: deureunJari ?: p) else p); return }
        // 2.505.0 화면으로 여쭌 것(꺾임 여쭙기)에 말로 답함
        if (mureum != null && z.length <= 6) {
            if (z.startsWith("아니") || z.startsWith("아뇨")) { dap(false); return }
            if (z.startsWith("네") || z.startsWith("예") || z.startsWith("응") || z.startsWith("맞") || z.startsWith("그래")) { dap(true); return }
        }
        // 다음 판 — 「여기가 끝」·「다 걸었습니다」 말로도 마침
        if (z.length <= 10 && (z.startsWith("여기가끝") || z.startsWith("다걸었"))) { kkeut(); return }
        // 다음 판 갈래 넣기 중 — 「2시 엘리베이터, 9시 내려가는 계단」 「다 넣었습니다」 「아니야」(방금 갈래 빼기)
        if (garaeIdx >= 0) {
            if (z.startsWith("다넣었") || z.startsWith("갈래다") || z.startsWith("끝")) { garaeKkeut(); return }
            if (z.length <= 6 && (z.startsWith("아니") || z.startsWith("취소") || z.startsWith("빼"))) { garaeBbaegi(); return }
            val raw = (alts.firstOrNull() ?: "").trim()
            if (garaeMalBadeum(raw) > 0) return
            if (garaeSi > 0 && raw.isNotEmpty()) { garaeNeoki(garaeSi, raw, raw); return }
        }
        if (z.length <= 6 && (z.startsWith("아니") || z.startsWith("취소") || z.startsWith("지워") || z.startsWith("잘못"))) {
            // 2.44.0 폰이 30초 안에 저절로 찾은 꺾임·계단 끝이 말로 남긴 것보다 나중이면 그것을 뺌
            val maMalo = (0 until marks.length()).mapNotNull { marks.optJSONObject(it) }.filter { it.optBoolean("malo") }.maxOfOrNull { it.optInt("t") } ?: -1
            if (jadongMa > 0L && System.currentTimeMillis() - jadongMa < 30000 && (maMalo < 0 || chobun - maMalo > (System.currentTimeMillis() - jadongMa) / 1000)) {
                eum(EumJong.TTAENG); Jindong.hagi("long")
                jadongBbaegi()
                return
            }
            for (i in marks.length() - 1 downTo 0) {
                val m = marks.optJSONObject(i) ?: continue
                if (m.optBoolean("malo") && chobun - m.optInt("t") <= 30) {
                    val nm = m.optString("name")
                    pyosiBbaegi(i); jeojang()
                    eum(EumJong.TTAENG); Jindong.hagi("long")
                    Girok.namgi("jb_malgeotgi_bbaegi", mapOf("name" to nm))
                    allim = "${nm} 표시를 뺐습니다."
                    deureunMal = (alts.firstOrNull() ?: "").trim(); deureunGyeol = allim; deureunMotalm = false   // 다음 판 확인 칸
                    bakkwim?.invoke()
                    return
                }
            }
            return
        }
        // 다음 판 — 「16, 16, 13 계단」 「계단 세 칸」
        val raw0 = (alts.firstOrNull() ?: "").trim()
        val ap0 = marksMok()
        if (gyedanMalBadeum(raw0, p)) {
            saeBanggeum(ap0, raw0, p)
            if (banggeumIdx() < 0 || marksMok().none { n -> ap0.none { it === n } }) { deureunMal = raw0; deureunGyeol = allim; deureunMotalm = false }
            bakkwim?.invoke()
            return
        }
        val ireum = malChatgi(alts)
        if (ireum == null) {
            malgirok.put(JSONObject().apply { put("t", p.optInt("t")); put("st", p.optInt("st")); put("mal", raw0.take(80)) })
            gil?.put("malgirok", malgirok)
            jeojang()
            // 다음 판 확인 칸 — 알아듣지 못한 말도 화면 맨 위에 그대로 보임(말 기록에만 적음, 고르면 표시로)
            deureunMal = raw0; deureunGyeol = "표시로 알아듣지 못해 말 기록에만 적었습니다."; deureunMotalm = true; deureunJari = p
            bakkwim?.invoke()
            return
        }
        JbMalgeotgi.bulKyeogi(bulDanchu(ireum))
        eum(EumJong.HWAKSIN); Jindong.hagi("short")
        Girok.namgi("jb_malgeotgi_pyosi", mapOf("name" to ireum))
        val n0 = marks.length()
        jjalge = true
        try { pyosi(ireum, p, malo = true) } finally { jjalge = false }
        saeBanggeum(ap0, raw0, p); bakkwim?.invoke()   // 다음 판 확인 칸
        // 표시가 남지 않은 까닭(짝이 없음 등)은 말로 알림
        if (marks.length() == n0 && allim.isNotEmpty()) malgi(allim, MalGeup.ANNAE)
    }

    // MARK: 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) — 그리는 화면 맨 위 「방금 들은 말」 확인 칸
    //   봉사자가 말하거나 누른 것을 그 자리에서 보고(들은 말 그대로·무엇으로 남겼는지), 바로 밑 단추로 빼거나 고침

    /** 방금 받아쓴 말 그대로(단추로 남겼으면 빈칸) */
    var deureunMal = ""; private set
    /** 그 말을 무엇으로 했는지 — 「「계단 시작」 표시로 남겼습니다」 등 */
    var deureunGyeol = ""; private set
    /** 표시로 알아듣지 못해 말 기록에만 적은 말인가 */
    var deureunMotalm = false; private set
    private var deureunJari: JSONObject? = null
    /** 방금 남긴 표시 — 자리 번호가 아니라 그 표시 자체를 붙듦(저절로 남긴 표시가 앞에 끼어도 어긋나지 않게) */
    private var banggeumMark: JSONObject? = null
    private var banggeumJari: JSONObject? = null
    private fun marksMok(): List<JSONObject> = (0 until marks.length()).mapNotNull { marks.optJSONObject(it) }
    private fun banggeumIdx(): Int { val b = banggeumMark ?: return -1; return (0 until marks.length()).firstOrNull { marks.optJSONObject(it) === b } ?: -1 }
    /** 방금 남긴 표시 이름(아직 남아 있을 때만) */
    val banggeumIreum: String? get() = if (banggeumIdx() >= 0) banggeumMark?.optString("name") else null
    private fun saeBanggeum(ap: List<JSONObject>, mal: String, jari: JSONObject?, gochim: Boolean = false) {
        val sae = marksMok().lastOrNull { n -> ap.none { it === n } } ?: return
        banggeumMark = sae; banggeumJari = jari; deureunMal = mal; deureunMotalm = false; deureunJari = null
        deureunGyeol = (if (gochim) "고쳤습니다 — " else "") + "「${sae.optString("name")}」 표시로 남겼습니다."
    }
    private fun deureunBiugi() { malMode = 0; deureunMal = ""; deureunGyeol = ""; deureunMotalm = false; deureunJari = null; banggeumMark = null; banggeumJari = null }

    /** 지금 열려 있는 짝의 끝 단추 이름과 종류(계단·에스컬레이터·엘리베이터·횡단보도 등) — 화면에 지금 상황 단추로 먼저 내밈 */
    fun yeolinJjak(): Pair<String, String>? = openPair?.let { o -> PAIR[o.optString("name")]?.let { it.end to it.kind } }

    /** 큰 단추·펼치기 단추로 남길 때 — 확인 칸에 「방금 남긴 것」으로 보임 */
    fun danchuPyosi(name: String) {
        val ap = marksMok()
        val p = if (sangtae == Sangtae.GEOREUM && gil != null) jigeumJari() else null
        pyosi(name, p)
        saeBanggeum(ap, "", p)
        bakkwim?.invoke()
    }

    /** 방금 남긴 표시를 조용히 뺌 — 뺀 이름(없으면 null) */
    private fun banggeumBbae(): String? {
        val i = banggeumIdx()
        if (i < 0) return null
        val nm = marks.optJSONObject(i)?.optString("name") ?: ""
        if (openPair?.optInt("idx", -1) == i) openPair = null   // 연 짝의 시작을 뺐으면 짝도 닫음
        if (nakOpen?.optInt("idx", -1) == i) nakOpen = null
        if (gubeunOpen?.optInt("idx", -1) == i) gubeunOpen = null
        pyosiBbaegi(i); jeojang()
        banggeumMark = null
        Girok.namgi("jb_banggeum_bbaegi", mapOf("name" to nm))
        return nm
    }

    /** 확인 칸 「방금 것 빼기」 */
    fun banggeumBbaegi() {
        val nm = banggeumBbae()
        if (nm == null) { alrigi("뺄 표시가 없습니다."); return }
        eum(EumJong.TTAENG); Jindong.hagi("long")
        deureunGyeol = "「$nm」 표시를 뺐습니다."; allim = deureunGyeol
        bakkwim?.invoke()
    }

    /** 확인 칸 「들은 말 그대로 표시로 남기기」 — 표시로 알아듣지 못한 말을 말한 그 자리에 그대로 */
    fun motalmNamgigi() {
        if (!deureunMotalm || deureunMal.isBlank() || sangtae != Sangtae.GEOREUM) return
        val ap = marksMok(); val p = deureunJari; val mal = deureunMal
        jjalge = true
        try { pyosi(mal.take(20), p, malo = true) } finally { jjalge = false }
        eum(EumJong.HWAKSIN); Jindong.hagi("short")
        saeBanggeum(ap, mal, p)
        bakkwim?.invoke()
    }

    /** 큰 단추판에 있는 단추 가운데 불을 켤 것 — 몇 시 방향 꺾임은 꺾임 단추로 */
    fun bulDanchu(ireum: String): String {
        if (yeokMode) { val d = JbYeok.danchuIreum(ireum); if (d in JbYeok.KEUN_DANCHU) return d }   // 2.45.0 역 안 단추판
        return if (ireum in KEUN_DANCHU) ireum else if (ireum.endsWith("방향으로 꺾임")) "꺾임" else ireum
    }

    /** 걷는 화면의 큰 단추 — 단추 글자가 곧 말로 할 말 */
    /** 2.503.0 (이사장님 승인 2026-12-09 「1」) 큰 단추는 묶음(MUKKEUM)에 든 것 모두 — 묶음과 따로 놀지 않게 */
    val KEUN_DANCHU: List<String> by lazy { MUKKEUM.flatMap { it.second } }
    /** 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) 바깥 길 큰 단추 묶음 — 걸으며 만나는 차례로, 관계있는 것끼리(KEUN_DANCHU 와 같은 단추) */
    /** 2.503.0 (이사장님 승인 2026-12-09 「1」) 행동 단추 채우기 — 펼치기 안에 숨어 있던 표시와 새 표시를 걷는 화면 큰 단추로(아이폰과 같음) */
    val MUKKEUM = listOf(
        "방향" to listOf("꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임", "굽은 길 시작", "굽은 길 끝", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴"),
        "오르내림" to listOf("계단 시작", "계단 끝", "올라가는 계단 시작", "내려가는 계단 시작", "오르막", "내리막"),
        "횡단보도" to listOf("횡단보도 건너기 시작", "횡단보도 건너기 끝", "음향신호기 있는 곳"),
        "바닥 턱과 점자블록" to listOf("오름턱", "내림턱", "점자블록 끊김", "점자블록 있음", "점자블록 다시 이어짐", "점자블록 갈림"),
        "길 조심" to listOf("조심할 곳", "차 드나드는 곳", "볼라드", "낙상 주의 시작 3시 쪽", "낙상 주의 시작 9시 쪽", "낙상 주의 시작 양쪽", "낙상 주의 끝", "길 폭 좁음", "길 폭 넓음"),
        "탈것과 승강기" to listOf("버스 정류장", "지하철 출입구", "엘리베이터", "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림"),
        "문과 쉴 곳" to listOf("문", "화장실", "쉴 곳"))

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
        deureunBiugi()   // 다음 판 확인 칸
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
            yeokGaraeBatgi(yeok.optString("ireum"))   // 다음 판 — 갈래 단추에 이 역 승강기 이름
            JbBicon.sijak(c)   // 다음 판 — 기준점마다 둘레 비콘 남기기
            seungGangjang?.invoke()   // 다음 판 — 역 안은 걷기 시작부터 카메라(장면·문 번호·동영상)
            alrigi(malhagi = true, t = "${cb}에서 시작합니다. 다 걸으신 자리에서 여기가 끝을 누르시면 그 자리가 도착이 됩니다. 걷기 시작했습니다. 역 안은 위성이 닿지 않아 걸음과 회전 센서, 높이로만 그립니다. 폰을 가슴 앞에 바로 들고 평소 걸음으로 걸으십시오. 개찰구, 계단, 에스컬레이터, 엘리베이터에 닿는 순간 표시를 남겨 주십시오. 승강장에서는 가장자리 쪽으로 걷지 마시고 점자블록 안쪽으로 걸어 주십시오." + (if (ctx?.let { JbMalgeotgi.sseunda(it) } == true) " 마이크가 켜졌습니다. 단추에 적힌 말로 말씀하셔도 표시가 남습니다." else ""))
        } else
        alrigi(malhagi = true, t = (if (bt != null) "길손님 부탁 길, ${if (NnButak.wiseongJari(bt.second)) "출발 자리" else bt.second}에서 ${bt.third}까지 그립니다. " else if (bw != null) "보완 길, ${bw.second}에서 ${bw.third}까지 다시 그립니다. " else "") + "걷기 시작했습니다. 평소 걸음으로 걸으시고, 꺾이는 곳과 계단, 건널목, 문에 닿는 순간 표시를 남겨 주십시오." + (if (ctx?.let { JbMalgeotgi.sseunda(it) } == true) " 마이크가 켜졌습니다. 단추에 적힌 말로 말씀하셔도 표시가 남습니다." else ""))
        // 출발한 자리 주소를 저절로 적음 — 2.11.0 봉사자가 이름을 넣었으면 그대로 둠
        val w = Wichi.jigeum
        if (w != null && cb.isEmpty()) {
            val id = gil?.optString("id") ?: ""
            JbTongsin.juso(w.lat, w.lon) { j ->
                if (j == null || gil?.optString("id") != id || (gil?.optString("from", "") ?: "").isNotEmpty()) return@juso
                gil?.put("from", j)
                jeojang()
                malgi("출발한 자리는 ${j}입니다.", MalGeup.JEONGBO)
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
            malgi(JbMit.mal(m, Wichi.nachimban) + (if (kyeojim) " 꺾는 곳 15미터 앞에서 한 번씩 미리 알려 드립니다." else ""), MalGeup.JEONGBO)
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
            malgi("밑그림으로는 약 ${maxOf(5, d.roundToInt())}미터 앞에서 ${k.optInt("sigye")}시 방향으로 꺾습니다. 실제 길을 보고 꺾이는 그 자리에서 표시해 주십시오.", MalGeup.JEONGBO)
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
            malgi(JbMit.gyeolgwaMal(e, p), MalGeup.JEONGBO)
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
        malgi("어긋난 까닭을 한두 마디로 말씀해 주십시오. 예를 들어 공사 중이라 돌아갔습니다.", MalGeup.ANNAE) {
            Sori.deutgiSijak()
            eum(EumJong.DINGDONG)
            main.postDelayed({
                val ok = MalDeutgi.deutgi(c, 8) { alts, _ ->
                    Sori.deutgiKkeut()
                    val t = (alts.firstOrNull() ?: "").trim().take(60)
                    if (t.isEmpty()) malgi("말씀이 들리지 않았습니다. 다시 눌러 주십시오.") else kkadakJeokgi(id, k, t)
                }
                if (!ok) { Sori.deutgiKkeut(); malgi("지금은 마이크를 열지 못했습니다. 잠시 뒤 다시 눌러 주십시오.") }   // 261019 이사장님 승인 「1」 — 다음에 하실 일을 함께
            }, 350)
        }
    }

    private var dasiSalpim = false
    /** 2.504.0 (261217-A49, 아이폰 I50과 같음) 전에 올린 길이 새 협회 서버에 있는지 살펴, 없으면 폰에 남은 원본을 조용히 다시 올림(앱을 켤 때 한 번).
     *  서버가 「찾지 못했습니다」라고 분명히 답한 것만 — 통신이 안 되거나 서버가 쉬면 아무것도 바꾸지 않음 */
    fun dasiOlligiSalpigi() {
        if (dasiSalpim || sangtae != Sangtae.SWIM) return
        dasiSalpim = true
        val mok = ArrayList<Pair<String, String>>()
        for (i in 0 until geurinGil.length()) {
            val o = geurinGil.optJSONObject(i) ?: continue
            if (o.optBoolean("olim", false) && !o.optBoolean("saeSeobeo", false) && (o.optInt("georeum", 0) >= 10 || o.has("yeok"))) mok.add(o.optString("id") to o.optString("seobeoId"))
        }
        if (mok.isEmpty()) return
        Thread {
            val eop = HashSet<String>(); val it0 = HashSet<String>()
            for ((id, sid) in mok) {
                val t = JbTongsin.getText("jeom.php", mapOf("a" to "get", "id" to sid.ifEmpty { "eopseum" })) ?: break
                val j = try { JSONObject(t) } catch (e: Exception) { break }
                if (!j.has("ok")) break
                if (j.optBoolean("ok", false)) it0.add(id) else if (j.optString("msg").contains("찾지 못했습니다")) eop.add(id)
            }
            main.post {
                for (i in 0 until geurinGil.length()) {
                    val o = geurinGil.optJSONObject(i) ?: continue
                    val id = o.optString("id")
                    if (id in it0) o.put("saeSeobeo", true)
                    if (id in eop) { o.put("olim", false); o.put("dasi", true); o.remove("seobeoId"); o.remove("heum"); o.remove("heumSaek") }
                }
                mokJeojang()
                Girok.namgi("jb_dasi_olligi", mapOf("itda" to it0.size, "eopda" to eop.size))
                if (eop.isNotEmpty()) {
                    allim = "협회 서버를 새로 세워, 전에 올려 주신 길 ${eop.size}개를 폰에서 다시 올립니다. 그대로 두시면 됩니다."
                    bakkwim?.invoke()
                    motOllinOlligi()
                }
            }
        }.start()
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
        malgeotgiKkeugi()   // 2.42.0 멈춘 동안은 마이크를 닫음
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
        malgeotgiKkeugi()   // 2.42.0
        JbMunBeonho.kkeugi(); garaeMark = null; garaeSi = 0   // 2.45.0
        deureunBiugi()   // 다음 판 확인 칸
        ctx?.let { JbYeongsang.olligi(it) }   // 다음 판 — 담은 동영상은 와이파이에서 올림
        JbBicon.kkeugi(ctx)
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
        // 다음 판 — 역 안은 「여기가 끝」을 찍은 자리가 도착: 마지막 자리 표시로 이름을 붙임(봉사자가 그린 길 화면에서 고칠 수 있음)
        g.optJSONObject("yeok")?.let { y ->
            val kn = JbYeok.kkeutIreum(marks, (if (y.optString("hoseon").isNotEmpty()) y.optString("hoseon") + " " else "") + y.optString("ireum"))
            y.put("dochak", JSONObject().put("jong", "여기가 끝").put("beon", kn.take(30)))   // 협회 창고는 jong·beon 만 받음
            y.put("toMak", y.optJSONObject("chulbal")?.optString("jong", "") + "→" + kn)
            g.put("to", kn)
        }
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
        mal += " 그린 길을 협회로 올립니다. 인터넷이 안 되면 폰에 두었다가 이어지는 대로 저절로 올립니다."   // 다음 판 — 저절로 올리기
        openPair = null; rideMode = ""
        val sae = JSONArray(); sae.put(g); for (i in 0 until geurinGil.length()) sae.put(geurinGil.get(i))
        geurinGil = sae
        mokJeojang()
        majimakId = g.optString("id")   // 2.11.0 함께한 기록판은 올린 길만 셈 — 올리기가 되면 그때 알림
        try { jigeumPail()?.delete() } catch (e: Exception) {}
        Girok.namgi("jb_geurigi_kkeut", mapOf("id" to g.optString("id"), "georeum" to gr, "georeum2" to n2, "pyosi" to marks.length(), "jari" to pts.length()))
        gil = null
        alrigi(mal + " " + gilIlgiMal(g), malhagi = true)   // 2.44.0 다 걸은 뒤 남긴 표시를 차례로 읽어 드림
        mitGyeonjugi(g.optString("id"))   // 2.21.0
        // 2.502.0 (261207, 이사장님 승인 「1」) 도착지 이름이 없으면 바로 올리지 않고 1분 기다림 — 그사이 「이름 적기」로 적으시면 그 이름으로 올라감
        //   (12-07 도착지가 주소로 올라가 봉사자가 당황). 늦게 적으셔도 올린 뒤 협회 점지도 이름이 함께 바뀜
        val dochak = g.optString("to", "")
        val oid = g.optString("id"); main.postDelayed({ olligi(oid, jadong = true) }, if (dochak.isEmpty()) 60000L else 1500L)   // 다음 판 — 「다 걸었습니다」를 누르면 저절로 올림
        if (dochak.isEmpty()) main.postDelayed({ malgi("도착지 이름이 없습니다. 1분 안에 그린 길 화면의 이름 적기로 도착지 이름을 적으시면 그 이름으로 올립니다. 늦게 적으셔도 협회 점지도 이름이 함께 바뀝니다.", MalGeup.JEONGBO) }, 4000L)
        // 도착한 자리 주소를 저절로 적음
        // 261019 이사장님 승인 「1」 — 도착지 이름을 넣으셨으면 그 이름을 알리고 주소는 적지도 말하지도 않음
        val w = Wichi.jigeum
        if (dochak.isNotEmpty()) {
            malgi("도착지는 ${dochak}입니다.", MalGeup.JEONGBO)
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
                malgi("도착한 자리는 ${j}입니다.", MalGeup.JEONGBO)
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
        utunBoda(p)         // 다음 판 — 도는 쪽을 말하지 않은 유턴
        gyedanBoda()        // 2.44.0 계단이 끝나면 높이로 알아보고 끝을 저절로
        jariJeomgeom(p)     // 2.44.0 걷는 자리에서 바로 살핌(걸음이 세어지는지)
        // 2.35.0 꺾임·굽은 길 저절로 남기기(처음값 켬). 끄면 예전처럼 꺾임 여쭙기를 켰을 때만 여쭘
        if (rideMode.isEmpty() && kkeokJaegi == null && gubeunOpen == null) {
            if (ctx?.let { kkeokJadong(it) } != false) jadongBoda()
            // 다음 판 — 꺾이셨습니까 되묻기 없앰(봉사자는 제 길을 앎)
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
        if (sangtae == Sangtae.GEOREUM) { allim = mal; bakkwim?.invoke(); neDeutgi() } else Sori.mal(mal, MalGeup.ANNAE)
    }

    private fun neDeutgi() {
        val c = ctx ?: return
        if (mureum == null || sangtae != Sangtae.GEOREUM || malDeutneun || Tomak.nokeumJung || JbNokeum.dolda) return   // 2.505.0 모두 녹음 중에는 다음에 들리는 네·아니오로 받음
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
        if (yeokMode) JbBicon.jigeum()?.let { m.put("bicon", it) }   // 다음 판 — 기준점마다 둘레 비콘(번호·세기)
        if (name.endsWith("꺾임")) majimakKkeokim = System.currentTimeMillis()
        mureum = null
        val st = m.optInt("st")
        Tomak.dakgi()                 // 2.10.0 앞 표시의 토막을 듣는 중이면 닫음
        tomakDaegi = name to st       // 안내 말이 끝나면 짧게 귀를 엶(alrigi 가 이어 받음)
        if (JbMalgeotgi.bada) tomakDaegi = null   // 2.42.0 말하며 걷기 중에는 마이크를 토막 녹음에 넘기지 않음

        // 2.44.0 (자봉 4단계) 짝 표시 없애기 — 계단·횡단보도 끝을 잊고 다른 표시를 남기면 그 자리에 끝을 저절로 남김
        //   다음 판 — 계단은 높이(기압)를 잴 수 있으면 다른 표시(쉼터의 꺾임·유턴 등)로 닫지 않음, 높이로 끝을 찾음
        openPair?.let { o -> if (name != PAIR[o.optString("name")]?.end && !(PAIR[o.optString("name")]?.kind == "계단" && nopiItda())) jjakDatgi(p, "daeum") }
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
                + (if (ctx?.let { Tomak.kyeojim(it) } == true) " 굽은 길의 모습이나 손과 지팡이로 알 수 있는 것을 한마디로 말씀해 주십시오." else ""))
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
        // 다음 판 — 막다른 길·유턴
        if (name == "막다른 길" || name.endsWith("유턴")) {
            m.put("kind", if (name == "막다른 길") "막다른 길" else "유턴")
            if (name == "유턴") {   // 도는 쪽을 말하지 않음 — 몸이 돈 쪽으로 3시·9시를 정함(15초 안에 120도 넘게)
                p.optDouble("dg").takeIf { p.has("dg") }?.let { utunJae = Triple(marks.length(), it, System.currentTimeMillis()) }
            }
            marks.put(m); jeojang()
            alrigi(if (name == "막다른 길") "막다른 길을 남겼습니다." else "${name}을 남겼습니다.")
            return
        }
        if (name == "되돌아가는 곳") {
            marks.put(m); jeojang()
            alrigi("되돌아가는 곳을 남겼습니다. 그 자리에서 돌아서서 이어 걸어 주십시오. 길눈이 이 자리 앞에서 돌아서실 곳을 알려 드립니다.")
            return
        }
        // 시작 표시면 짝을 열어 둠
        val jj = PAIR[name]
        // 다음 판 — 계단 안에서 「계단」을 또 들으면 새 계단으로 열지 않음(쉼터 뒤 이어지는 계단은 한 묶음). 방향만 말씀하셨으면 그 방향을 담음
        val oc = openPair
        if (jj != null && jj.kind == "계단" && oc != null && PAIR[oc.optString("name")]?.kind == "계단") {
            if (jj.up.isNotEmpty()) marks.optJSONObject(oc.optInt("idx"))?.let { sm -> gyedanBanghyang(sm, oc, jj.up, malhan = true) }
            Jindong.hagi("short")
            return
        }
        if (jj != null) {
            openPair = JSONObject().apply {
                put("name", name); put("st", st); put("t", m.optInt("t")); put("idx", marks.length()); put("pi", pts.length())
                if (m.has("lat")) { put("lat", m.get("lat")); put("lon", m.get("lon")) }
            }
            m.put("kind", jj.kind); if (jj.up.isNotEmpty()) m.put("up", jj.up)
            if (jj.kind == "계단" && jj.up.isNotEmpty()) m.put("upMal", jj.up)   // 다음 판 — 봉사자가 고른 오르내림(센서와 어긋나면 확인 필요)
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
                if (PAIR[o.optString("name")]?.kind == "계단") mukeumDamgi(o, m)   // 다음 판 — 계단 묶음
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
        if (name == "점자블록 갈림") {   // 2.503.0 (이사장님 승인 2026-12-09 「1」) 바깥 길도 갈래를 넣음   // 다음 판 — 갈래 넣기 화면으로(시간 제한 없음, 묻지 않음)
            garaeMark = marks.optJSONObject(marks.length() - 1); garaeSi = 0
            eum(EumJong.HWAKSIN); Jindong.hagi("short")
            allim = "갈림길을 남겼습니다. 시계 방향을 고르고 갈래를 넣어 주십시오. 말로 2시 엘리베이터, 9시 내려가는 계단처럼 하셔도 됩니다."
            bakkwim?.invoke()
            return
        }
        if (yeokMode && name == "승강장") seungGangjang?.invoke()
        if (!jjalge && !malo) { eum(EumJong.HWAKSIN); Jindong.hagi("short") }   // 다음 판 — 단추로 남기면 말 대신 소리·진동 한 번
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
    /** 다음 판 — 말하며 걷기로 귀가 이미 열려 있을 때 고치기·계단 칸 수는 귀를 하나 더 열지 않고 다음에 들리는 말로(두 귀가 부딪치지 않게) */
    private var malMode = 0

    /** mode 0 = 말로 표시, 1 = 확인 칸 「말로 다시 고치기」(방금 것을 그 자리에서 바꿈), 2 = 계단 칸 수 말하기 */
    fun malloPyosi(mode: Int = 0) {
        val c = ctx ?: return
        if (sangtae != Sangtae.GEOREUM) { alrigi("걷기를 시작한 뒤에 말씀해 주십시오."); return }
        if (!MalDeutgi.heorakItda(c)) { alrigi("말로 표시하려면 마이크와 음성 인식 허락이 필요합니다."); return }
        if (malDeutneun) return
        if (mode != 0 && JbMalgeotgi.bada) {
            malMode = mode
            eum(EumJong.DINGDONG); Jindong.hagi("short")
            allim = if (mode == 2) "계단 칸 수를 말씀하십시오. 예를 들어 16, 16, 13입니다." else "맞는 이름을 말씀하십시오."
            bakkwim?.invoke()
            return
        }
        Tomak.dakgi(); tomakDaegi = null
        val jari = if (mode == 1) (banggeumJari ?: deureunJari ?: jigeumJari()) else jigeumJari()
        malDeutneun = true
        bakkwim?.invoke()
        Sori.deutgiSijak()
        eum(EumJong.DINGDONG)
        main.postDelayed({
            JbNokeum.swigi(true)
            val ok = MalDeutgi.deutgi(c, 6) { alts, _ ->
                JbNokeum.swigi(false)
                malDeutneun = false
                Sori.deutgiKkeut()
                malModeCheori(mode, alts, jari)
            }
            if (!ok) { JbNokeum.swigi(false); malDeutneun = false; Sori.deutgiKkeut(); alrigi("지금은 마이크를 열지 못했습니다. 단추로 남겨 주십시오.") }
        }, 350)
    }

    /** 들은 말을 mode 대로 — 말로 표시·고치기·계단 칸 수 */
    private fun malModeCheori(mode: Int, alts: List<String>, jari: JSONObject) {
        val raw = (alts.firstOrNull() ?: "").trim()
        // 다음 판 — 계단 칸 수 말하기: 「16, 16, 13」만 말해도 계단 칸 수로
        if (mode == 2) {
            if (raw.isEmpty()) alrigi("말씀이 들리지 않았습니다. 다시 눌러 주십시오.")
            else if (gyedanMalBadeum(if (raw.contains("계단")) raw else "계단 $raw", jari)) { deureunMal = raw; deureunGyeol = allim; deureunMotalm = false }
            else alrigi("칸 수를 숫자로 말씀해 주십시오. 예를 들어 16, 16, 13입니다.")
            bakkwim?.invoke()
            return
        }
        // 다음 판 — 고치기: 방금 것을 빼고 그 자리에 새로 남김
        if (mode == 1 && raw.isNotEmpty()) banggeumBbae()
        val ap = marksMok()
        val ireum = malChatgi(alts)
        if (ireum != null) {
            // 다음 판 — 되묻지 않고 그대로 남김(틀렸으면 확인 칸 「방금 것 빼기」·「말로 다시 고치기」)
            JbMalgeotgi.bulKyeogi(bulDanchu(ireum)); eum(EumJong.HWAKSIN); Jindong.hagi("short")
            jjalge = true
            try { pyosi(ireum, jari, malo = true) } finally { jjalge = false }
            saeBanggeum(ap, raw, jari, gochim = mode == 1); bakkwim?.invoke()
        } else {
            // 2.11.0 단추에 없는 말도 말한 그대로 표시로
            val t = raw.take(20)
            Girok.namgi("jb_malpyosi_jayu", mapOf("mal" to t))
            if (t.isEmpty()) alrigi("말씀이 들리지 않았습니다. 다시 눌러 주십시오.")
            else {   // 다음 판 — 단추에 없는 말도 되묻지 않고 그대로
                eum(EumJong.HWAKSIN); Jindong.hagi("short")
                jjalge = true
                try { pyosi(t, jari, malo = true) } finally { jjalge = false }
                saeBanggeum(ap, raw, jari, gochim = mode == 1); bakkwim?.invoke()
            }
        }
    }

    /** 2.45.0 (자봉 6단계) 카메라가 승강장 문 번호를 읽었을 때 — 그 걸음 자리에 「승강장 문 4-2」, 말없이 소리·진동(말하며 걷기 중이면)으로 */
    fun munBeonhoBadeum(b: String, sajin: String? = null, bang: String = "") {
        if (sangtae != Sangtae.GEOREUM || gil == null || !yeokMode) return
        val ireum = "승강장 문 $b"
        for (i in marks.length() - 1 downTo maxOf(0, marks.length() - 3)) if (marks.optJSONObject(i)?.optString("name") == ireum) return
        Girok.namgi("jb_munbeonho", mapOf("b" to b, "bang" to bang, "sajin" to (sajin != null)))
        eum(EumJong.HWAKSIN); Jindong.hagi("left")   // 다음 판 — 저절로 찾은 것: 말없이 다른 느낌 진동
        jjalge = true
        try { pyosi(ireum) } finally { jjalge = false }
        marks.optJSONObject(marks.length() - 1)?.takeIf { it.optString("name") == ireum }?.apply {
            put("kamera", true); put("kind", "munbeonho")
            if (sajin != null) put("sajin", sajin)            // 표지 둘레 사진(JPEG base64) — 협회 점검 때 번호가 맞는지 봄
            if (bang.isNotEmpty()) put("bangmyeon", bang)
            if (b in yeokSeungMun) put("seunggangiMun", true)   // 승강기 자료에 있는 문 번호와 같음
        }
        allim = "승강장 문 ${b}을 남겼습니다." + if (bang.isNotEmpty()) " $bang." else ""
        jeojang()
        bakkwim?.invoke()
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
            malgi(if (cheot) "지금 ${r.second} ${r.first}입니다." else "${r.first}에 접어드셨습니다.", MalGeup.JEONGBO)
        }
    }

    // MARK: 지금 상태 듣기

    /** 2.11.0 말소리를 꺼 두셔도 화면 글자로(톡백이 읽음) */
    fun sangtaeAllim() { alrigi(sangtaeMal(), malhagi = true) }   // 봉사자가 물을 때는 말함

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
            // 2.502.0 (261207, 이사장님 승인 「1」) 이미 협회에 올린 길이면 협회 점지도 이름도 함께 고침
            //   (12-07 이다현 선생님: 올린 뒤 이름을 적어도 협회 점지도는 주소 그대로라 당황)
            if (o.optBoolean("olim", false) && o.optString("seobeoId").isNotEmpty()) {
                o.put("ireumDaegi", true); mokJeojang()
                alrigi("이름을 적었습니다." + (if (c.isEmpty()) "" else " 출발지 ${c}.") + (if (d.isEmpty()) "" else " 도착지 ${d}.") + " 협회 점지도 이름도 고칩니다.")
                ireumOllim(o, malhagi = true)
                return
            }
        } else {
            val g = gil ?: return
            if (c.isNotEmpty()) g.put("from", c)
            if (d.isNotEmpty()) g.put("to", d)
            jeojang()
        }
        alrigi("이름을 적었습니다." + (if (c.isEmpty()) "" else " 출발지 ${c}.") + (if (d.isEmpty()) "" else " 도착지 ${d}."))
    }

    /** 2.502.0 (261207) 협회 점지도 이름 고치기 — 못 고치면 ireumDaegi 를 남겨 앱을 다시 열 때 또 해 봄 */
    private fun ireumOllim(o: JSONObject, malhagi: Boolean) {
        val sid = o.optString("seobeoId"); if (sid.isEmpty()) return
        val q = mapOf("a" to "ireum", "id" to sid, "jabong" to JabongNae.beonho, "from" to o.optString("from", ""), "to" to o.optString("to", ""))
        JbTongsin.getJson("jeom.php", q) { r ->
            val ok = r?.optBoolean("ok", false) == true
            Girok.namgi("jb_ireum_ollim", mapOf("seobeo" to sid, "ok" to ok, "msg" to (r?.optString("msg") ?: "tongsin")))
            if (ok || (r != null && r.optString("msg").contains("올린 봉사자만"))) { o.remove("ireumDaegi"); mokJeojang() }
            if (malhagi) alrigi(if (ok) "협회 점지도 이름도 고쳤습니다." else if (r == null) "인터넷이 안 되어 협회 점지도 이름은 나중에 저절로 고칩니다." else "협회 점지도 이름은 고치지 못했습니다. ${r.optString("msg")}")
            bakkwim?.invoke()
        }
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
        alrigi("그린 길을 지웠습니다." + if (j.optBoolean("olim", false) && j.optBoolean("saeSeobeo", false)) " 협회에 올린 길은 협회 창고에 그대로 남습니다." else "")
    }

    /** 그린 길 올리기 — 협회 서버가 걸음 잣대로 점검해 통과한 길만 점지도 창고에 넣음 */
    /** 다음 판(이사장님 결정 2026-12-01 「1」) jadong = 「다 걸었습니다」·앱을 다시 열 때 저절로 — 미리 말하지 않고, 못 올리면 조용히 다음에 다시 */
    private var jadongOlli = false
    fun olligi(id: String, jadong: Boolean = false) {
        val c = ctx ?: return
        if (olliJung) return
        val g = gilChatgi(id) ?: return
        if (g.optBoolean("olim", false)) { if (!jadong) alrigi("이미 올린 길입니다. 길눈에 실려 있습니다."); return }
        // 2.502.0 (261207, 이사장님 승인 「1」) 걸음이 10걸음도 안 되는 빈 길은 올리지 않음(12-07 「TEST」 0걸음·「종로3가역 8-4」 4초 0걸음이 올라감)
        if (g.optInt("georeum", 0) < 10 && !g.has("yeok")) {
            g.put("bin", true); mokJeojang()
            Girok.namgi("jb_bin_gil", mapOf("id" to id, "georeum" to g.optInt("georeum", 0)))
            alrigi("걸음이 거의 없는 빈 길이라 협회로 올리지 않았습니다. 폰에는 남겨 두었습니다.")
            return
        }
        olliJung = true
        jadongOlli = jadong
        if (!jadong) alrigi("길을 협회로 올립니다. 협회 점검까지 잠시 걸립니다.")
        val bon = bonmun(c, g)
        Thread {
            val t = JbTongsin.postText("jeom_olligi.php", emptyMap(), bon, 90000)
            val r = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post { olligiDap(id, g, r) }
        }.start()
    }

    /** 다음 판 — 아직 못 올린 길(다 걸은 것만)을 하나씩 조용히 올림 — 앱을 다시 열 때 부름 */
    fun motOllinOlligi() {
        if (olliJung || sangtae != Sangtae.SWIM) return
        for (i in 0 until geurinGil.length()) {
            val o = geurinGil.optJSONObject(i) ?: continue
            if (!o.optBoolean("olim", false) && !o.optBoolean("meomchum", false) && !o.optBoolean("bin", false) && o.has("kkeut") && !o.has("heum")) { olligi(o.optString("id"), jadong = true); return }
        }
        // 2.502.0 못 고친 협회 점지도 이름을 다시 고침
        for (i in 0 until geurinGil.length()) {
            val o = geurinGil.optJSONObject(i) ?: continue
            if (o.optBoolean("ireumDaegi", false)) { ireumOllim(o, malhagi = false); return }
        }
    }
    fun motOllinSu(): Int = (0 until geurinGil.length()).count { i -> geurinGil.optJSONObject(i)?.let { !it.optBoolean("olim", false) && !it.optBoolean("meomchum", false) && it.has("kkeut") } == true }

    private fun olligiDap(id: String, g: JSONObject, r: JSONObject?) {
        olliJung = false
        val o = gilChatgi(id) ?: run { bakkwim?.invoke(); return }
        if (r == null) {
            if (jadongOlli) { allim = "인터넷이 이어지지 않아 아직 올리지 못했습니다. 인터넷이 이어지면 저절로 올립니다."; bakkwim?.invoke(); return }
            alrigi("올리지 못했습니다. 통신을 확인하시고 잠시 뒤 다시 올려 주십시오. 그린 길은 폰에 그대로 있습니다."); return
        }
        if (!r.optBoolean("ok", false)) { alrigi(r.optString("msg", "올리지 못했습니다.") + " 그린 길은 폰에 그대로 있습니다."); return }
        val heum = r.optJSONArray("heum") ?: JSONArray()
        val mals = JSONArray(); val saeks = JSONArray(); var ppal = 0
        for (i in 0 until heum.length()) { val h = heum.optJSONObject(i) ?: continue; val m = h.optString("mal"); if (m.isNotEmpty()) { mals.put(m); saeks.put(h.optString("saek", "빨강")) }; if (h.optString("saek") == "빨강") ppal++ }
        val malMok = JbBowan.jjalgeMal((0 until mals.length()).map { mals.optString(it) })   // 2.39.0 (261126, 이사장님 지시) 고칠 곳을 끝없이 읽지 않음 — 가짓수와 앞의 두 가지만
        if (r.optBoolean("olim", false)) {
            o.put("olim", true); o.put("saeSeobeo", true); o.put("seobeoId", r.optString("id")); if (mals.length() > 0) { o.put("heum", mals); o.put("heumSaek", saeks) } else { o.remove("heum"); o.remove("heumSaek") }
            mokJeojang()
            if (majimakId == id) majimakId = null
            if (g.optBoolean("dasi", false)) {   // 2.504.0 (261217-A49) 다시 올린 길 — 축하·기록판 셈 없이 조용히 다음 길로
                Girok.namgi("jb_dasi_olim", mapOf("id" to id, "seobeo" to r.optString("id")))
                allim = "전에 올려 주신 길을 협회에 다시 올렸습니다. 고맙습니다."
                bakkwim?.invoke()
                main.postDelayed({ motOllinOlligi() }, 1000)
                return
            }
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
                            malgi("길손님이 부탁하신 길에도 다 그렸다고 알렸습니다. 고맙습니다!", MalGeup.ANNAE)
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
        // 2.505.0 (261218-A50) 걸으며 한 말 모두 — 협회 원본에만(길손님께는 실리지 않음). 표시를 남긴 뒤 10초 안에 하신 첫마디만 그 표시의 말로(sori)
        val nokeum = JSONArray(); val nk = g.optJSONArray("nokeum") ?: JSONArray(); val mks = g.optJSONArray("marks") ?: JSONArray()
        val goreun = HashSet<String>(); var keugi = 0L
        for (i in 0 until nk.length()) {
            val x = nk.optJSONObject(i) ?: continue
            val pail = x.optString("pail"); if (pail.isEmpty()) continue
            val o = JSONObject(x.toString())
            val mk = if (x.has("pyosi")) null else (0 until mks.length()).mapNotNull { mks.optJSONObject(it) }.lastOrNull { m ->
                val cha = x.optInt("t") - m.optInt("t"); cha in 0..10 && abs(x.optInt("st") - m.optInt("st")) <= 12 && !(m.optBoolean("jadong") && !m.optBoolean("hwagin")) && !m.optString("name").startsWith("승강장 문") }
            val b64 = try { val f = File(Tomak.pyeolDae(c), pail); if (f.exists() && keugi + f.length() < 16_000_000L) { keugi += f.length(); android.util.Base64.encodeToString(f.readBytes(), android.util.Base64.NO_WRAP) } else "" } catch (e: Exception) { "" }
            if (b64.isEmpty()) o.put("motSil", true)
            val ki = mk?.let { "${it.optInt("st")}|${it.optString("name")}" }
            if (mk != null && b64.isNotEmpty() && x.optDouble("cho", 0.0) >= 0.8 && goreun.add(ki!!)) {
                sori.put(JSONObject().put("st", mk.optInt("st")).put("cho", x.optDouble("cho")).put("pyosi", mk.optString("name")).put("t", x.optInt("t")).put("pail", pail).put("b64", b64))
                o.put("soriRo", true)
            } else if (b64.isNotEmpty()) o.put("b64", b64)
            nokeum.put(o)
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
        if (nokeum.length() > 0) b.put("nokeum", nokeum)   // 2.505.0
        // 2.43.0 보폭 세 번 기록·보폭 근원, 2.42.0 말하며 걷기의 말 기록 — 협회 원본에 함께 남김
        g.optString("bopokGeunwon", "").takeIf { it.isNotEmpty() }?.let { b.put("bopokGeunwon", it) }
        g.optJSONObject("bopok3")?.let { b.put("bopok3", it) }
        g.optJSONObject("neungryeok")?.let { b.put("neungryeok", it) }
        g.optJSONArray("malgirok")?.takeIf { it.length() > 0 }?.let { b.put("malgirok", it) }
        g.optJSONObject("yeok")?.let { b.put("yeok", it) }   // 2.45.0 (자봉 6단계) 지하철역 안 토막 — 협회가 역 단위로 모음
        b.put("app", "android-jabong-" + JabongPan.pan)
        if (g.optBoolean("dasi", false)) b.put("dasi", true)
        if (g.optBoolean("jul", false)) b.put("jul", true)   // 폰에서 자리를 줄였던 길 — 협회가 걸음 기록(gs)으로 되살릴 수 있게 알림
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

    /** 다음 판(이사장님 결정 2026-12-01 「1」 그리는 동안 조용히) — 자봉은 그리는 앱, 걷는 동안 폰은 말하지 않음.
     *  말하는 때는 셋뿐: 시작할 때·「여기가 끝」을 찍을 때·봉사자가 물을 때(malhagi = true). 나머지는 화면 글(톡백)과 진동만 */
    private fun alrigi(t: String, malhagi: Boolean = false) {
        allim = t
        if (sangtae == Sangtae.GEOREUM && !malhagi && !jjalge) { tomakDaegi = null; bakkwim?.invoke(); return }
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
        if (ctx?.let { Tomak.kyeojim(it) } == true) mal += " 꺾는 곳에서 손이나 지팡이로 알 수 있는 것을 한마디로 말씀해 주십시오. 예를 들면 벽이 끝나는 모서리입니다."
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
        if (JbMalgeotgi.bada) {
            JbMalgeotgi.bulKyeogi(if (georeumSu <= 12) bulDanchu("${s}시 방향으로 꺾임") else "굽은 길 시작")
            eum(EumJong.HWAKSIN)
            jjalge = true
            try { alrigi(mal) } finally { jjalge = false }
        } else alrigi(mal)   // 다음 판 — 저절로 찾은 것은 말없이(화면 글·두 번 진동), 맞다 틀리다 묻지 않음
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
        if (jj.kind == "계단") mukeumDamgi(o, p)   // 다음 판 — 계단 묶음
        m.put("pairOf", o.optString("name")); m.put("kind", jj.kind); m.put("jadong", true); m.put("jadongIyu", iyu)
        openPair = null
        pyosiNeoki(m)
        jeojang()
        Girok.namgi("jb_jjak_jadong", mapOf("name" to jj.end, "iyu" to iyu, "cnt" to n))
    }

    /** 다음 판 — 도는 쪽을 말하지 않은 유턴(표시 자리, 그때 돈 각도, 때) */
    private var utunJae: Triple<Int, Double, Long>? = null
    private fun utunBoda(p: JSONObject) {
        val u = utunJae ?: return
        val m = marks.optJSONObject(u.first)
        if (m == null || m.optString("name") != "유턴") { utunJae = null; return }
        if (p.has("dg")) {
            val d = p.getDouble("dg") - u.second
            if (abs(d) >= 120) {
                m.put("name", if (d > 0) "3시 방향으로 유턴" else "9시 방향으로 유턴"); m.put("jadongSi", true)
                utunJae = null; jeojang(); Jindong.hagi(if (d > 0) "right" else "left")
                Girok.namgi("jb_utun_jae", mapOf("gak" to d.roundToInt()))
                return
            }
        }
        if (System.currentTimeMillis() - u.third > 15000) { m.put("hwaginPilyo", true); utunJae = null; jeojang() }
    }

    /** 다음 판 — 이 폰이 높이(기압)를 재고 있는가(최근 자리 열 개 가운데 높이가 있는 것이 반 넘게) */
    private fun nopiItda(): Boolean {
        val n = pts.length(); if (n < 3) return false
        var k = 0; for (i in maxOf(0, n - 10) until n) if (pts.optJSONObject(i)?.has("ralt") == true) k++
        return k * 2 > minOf(n, 10) && nopiMideum(maxOf(0, n - 30), n - 1)
    }

    /** 다음 판 — 12-01 약수역 기록에서 역 안 높이(기압)가 1초에 수십~수백 미터씩 튀었음(열차 바람·환기). 이웃한 두 자리 차이가
     *  0.8미터를 넘으면 그 토막 높이는 믿지 않음 — 그때는 봉사자가 남긴 표시를 따르고 센서로 바로잡지 않음 */
    private fun nopiMideum(a: Int, b: Int): Boolean {
        var ap: Double? = null
        for (i in maxOf(0, a)..minOf(b, pts.length() - 1)) {
            val h = pts.optJSONObject(i)?.let { if (it.has("ralt")) it.getDouble("ralt") else null } ?: continue
            if (ap != null && abs(h - ap) > 0.8) return false
            ap = h
        }
        return true
    }

    /** 다음 판 — 계단 오르내림을 정함: 폰이 높이로 찾았거나(malhan=false) 봉사자가 말함(malhan=true). 둘이 어긋나면 「확인 필요」 */
    private fun gyedanBanghyang(sm: JSONObject, o: JSONObject, up: String, malhan: Boolean) {
        val ap = sm.optString("up", "")
        if (malhan) {
            sm.put("upMal", up)
            if (sm.optBoolean("nopiBaro") && ap.isNotEmpty() && ap != up) sm.put("hwaginPilyo", true)
            else { sm.put("up", up); sm.put("name", if (up == "오르막") "올라가는 계단 시작" else "내려가는 계단 시작") }
        } else {
            sm.put("nopiBaro", true); sm.put("upNopi", up)
            val mal = sm.optString("upMal", "")
            if (mal.isNotEmpty() && mal != up) { sm.put("hwaginPilyo", true); return }   // 사람 말을 먼저 믿고 협회가 봄
            sm.put("up", up); sm.put("name", if (up == "오르막") "올라가는 계단 시작" else "내려가는 계단 시작")
        }
        o.put("name", sm.optString("name"))   // 열린 짝 이름도 함께(PAIR 를 찾을 수 있게)
        jeojang()
    }

    /** 다음 판(이사장님 결정 2026-12-01 「1」) 계단 — 높이(기압)로
     *  ① 몇 칸 지나 1미터 넘게 꾸준히 바뀌면 오르내림을 바로잡음(열차 바람에 흔들리지 않게 잇달아 세 번 같은 쪽일 때만)
     *  ② 높이가 멈춘 채 열 걸음 넘게 평지를 걸으면, 처음 멈춘 자리로 거슬러 「계단 끝」 — 쉼터(두세 걸음 멈췄다 다시 바뀜)는 끝으로 보지 않음 */
    private fun gyedanBoda() {
        val o = openPair ?: return
        if (PAIR[o.optString("name")]?.kind != "계단") return
        val n = pts.length()
        val pi = o.optInt("pi", n)
        if (n < 4 || n - pi < 3) return
        fun nopi(i: Int): Double? = pts.optJSONObject(i)?.let { if (it.has("ralt")) it.getDouble("ralt") else null }
        val a0 = nopi(pi) ?: return
        val now = nopi(n - 1) ?: return
        // 다음 판 — 높이가 튀었거나, 걸음에 견주어 너무 빨리 바뀌면(한 걸음에 35센티미터 넘게) 믿지 않음
        val dSt = (pts.optJSONObject(n - 1)?.optInt("st") ?: 0) - (pts.optJSONObject(pi)?.optInt("st") ?: 0)
        if (!nopiMideum(pi, n - 1) || abs(now - a0) > 0.35 * maxOf(dSt, 3)) return
        // ① 오르내림
        if (!o.optBoolean("baro")) {
            val h1 = nopi(n - 3); val h2 = nopi(n - 2)
            if (h1 != null && h2 != null && abs(now - a0) >= 1.0) {
                val ol = now > a0
                if ((if (ol) h1 <= h2 && h2 <= now else h1 >= h2 && h2 >= now)) {
                    o.put("baro", true)
                    marks.optJSONObject(o.optInt("idx"))?.let { sm -> gyedanBanghyang(sm, o, if (ol) "오르막" else "내리막", malhan = false) }
                    Jindong.hagi("left")   // 저절로 찾은 것 — 다른 느낌 진동, 말 없음
                    Girok.namgi("jb_gyedan_baro", mapOf("up" to (if (ol) "오르막" else "내리막"), "nopi" to Math.round((now - a0) * 10) / 10.0))
                }
            }
        }
        // ② 끝 — 끝에서부터 거슬러 높이가 그대로인 자리
        if (abs(now - a0) < 1.0) return
        var fi = n - 1
        while (fi - 1 > pi) { val h = nopi(fi - 1) ?: break; if (abs(h - now) > 0.25) break; fi-- }
        val pyeongji = (pts.optJSONObject(n - 1)?.optInt("st") ?: 0) - (pts.optJSONObject(fi)?.optInt("st") ?: 0)
        if (pyeongji >= 10) {
            jjakDatgi(pts.getJSONObject(fi), "nopi")
            eum(EumJong.HWAKSIN); Jindong.hagi("left")
            if (JbMalgeotgi.bada) JbMalgeotgi.bulKyeogi("계단 끝")
            allim = "계단 끝을 저절로 남겼습니다."; bakkwim?.invoke()
        }
    }

    /** 다음 판 — 계단 묶음: 시작~끝 사이 높이로 「16칸, 쉼터, 16칸, 쉼터, 13칸」을 가림(높이가 바뀌는 토막 = 계단, 두 걸음 넘게 멈춘 토막 = 쉼터) */
    private fun mukeumSem(piA: Int, piB: Int): List<Int> {
        val l = ArrayList<Pair<Int, Double>>()
        for (i in piA..minOf(piB, pts.length() - 1)) pts.optJSONObject(i)?.let { if (it.has("ralt")) l.add(it.optInt("st") to it.getDouble("ralt")) }
        if (l.size < 4) return emptyList()
        val mok = ArrayList<Int>()
        var gyeSi = -1; var pyeongSi = -1; var maH = l[0].second; var maSt = l[0].first
        for (k in 1 until l.size) {
            val (st, h) = l[k]
            val umjik = abs(h - maH) >= 0.12 * maxOf(1, st - maSt)   // 한 걸음에 12센티미터 넘게 바뀌면 계단 위
            if (umjik) {
                if (gyeSi < 0) gyeSi = maSt
                pyeongSi = -1
            } else if (gyeSi >= 0) {
                if (pyeongSi < 0) pyeongSi = maSt
                if (st - pyeongSi >= 2) { if (pyeongSi - gyeSi >= 2) mok.add(pyeongSi - gyeSi); gyeSi = -1; pyeongSi = -1 }
            }
            maH = h; maSt = st
        }
        if (gyeSi >= 0) { val e = if (pyeongSi >= 0) pyeongSi else maSt; if (e - gyeSi >= 2) mok.add(e - gyeSi) }
        return mok
    }

    /** 다음 판 — 계단을 닫을 때 묶음을 시작 표시에 담음. 그린 분이 말한 칸 수(mukeumMal)가 있으면 그것이 먼저, 높이로 가린 것은 mukeumNopi */
    private fun mukeumDamgi(o: JSONObject, kkeutJari: JSONObject) {
        val sm = marks.optJSONObject(o.optInt("idx")) ?: return
        val piB = (0 until pts.length()).lastOrNull { (pts.optJSONObject(it)?.optInt("st", -1) ?: -1) <= kkeutJari.optInt("st") } ?: (pts.length() - 1)
        val mn = if (nopiMideum(o.optInt("pi"), piB)) mukeumSem(o.optInt("pi"), piB) else emptyList()   // 높이가 튀었으면 그린 분 말만
        if (mn.size >= 2) sm.put("mukeumNopi", JSONArray(mn))
        val mm = sm.optJSONArray("mukeumMal")
        val mok = if (mm != null && mm.length() > 0) (0 until mm.length()).map { mm.optInt(it) } else mn
        if (mok.size >= 2) sm.put("mukeum", JSONArray(mok))
        if (mm != null && mm.length() > 0) sm.put("cnt", mok.sum())   // 그린 분이 센 칸 수가 먼저
    }

    /** 다음 판 — 말로 계단 칸 수: 「16, 16, 13 계단」 「계단 세 칸」 「3칸 내려가는 계단」. 알아들었으면 true */
    private fun gyedanMalBadeum(raw: String, p: JSONObject): Boolean {
        if (!raw.contains("계단")) return false
        val su = mapOf("한" to 1, "두" to 2, "세" to 3, "네" to 4, "다섯" to 5, "여섯" to 6, "일곱" to 7, "여덟" to 8, "아홉" to 9, "열" to 10)
        val nums = Regex("([0-9]{1,2})(?![0-9]|\\s*(?:시|번|호|층|미터|분|-))|(다섯|여섯|일곱|여덟|아홉|열|한|두|세|네)\\s*칸").findAll(raw).mapNotNull { g -> g.groupValues[1].toIntOrNull() ?: su[g.groupValues[2]] }.filter { it in 1..60 }.toList()
        if (nums.isEmpty()) return false
        val up = if (raw.contains("내려") || raw.contains("내리")) "내리막" else if (raw.contains("올라") || raw.contains("오르")) "오르막" else ""
        val o = openPair
        if (nums.size == 1 && nums[0] <= 5 && (o == null || PAIR[o.optString("name")]?.kind != "계단")) {
            // 짧은 계단 — 센서로는 못 가림, 칸 수와 그린 분 말을 그 자리에
            val m = JSONObject()
            m.put("t", p.optInt("t")); m.put("st", p.optInt("st")); m.put("name", "계단 ${nums[0]}칸")
            for (k in listOf("h", "lat", "lon", "acc", "hy", "st2", "dg", "ralt")) if (p.has(k)) m.put(k, p.get(k))
            m.put("kind", "계단"); m.put("cnt", nums[0]); m.put("jjalbeun", true); m.put("malo", true); m.put("mal", raw.take(80))
            if (up.isNotEmpty()) m.put("up", up)
            pyosiNeoki(m); jeojang()
            eum(EumJong.HWAKSIN); Jindong.hagi("short")
            Girok.namgi("jb_gyedan_jjalbeun", mapOf("cnt" to nums[0], "up" to up))
            allim = "${if (up == "내리막") "내려가는 " else if (up == "오르막") "올라가는 " else ""}계단 ${nums[0]}칸을 남겼습니다."; bakkwim?.invoke()
            return true
        }
        // 이어진 계단 — 칸 수 묶음을 담고 계단 짝을 엶(이미 계단 안이면 그 계단에 담음)
        val mk = JSONArray(); nums.forEach { mk.put(it) }
        if (o != null && PAIR[o.optString("name")]?.kind == "계단") {
            marks.optJSONObject(o.optInt("idx"))?.let { sm -> sm.put("mukeumMal", mk); sm.put("mal", raw.take(80)); if (up.isNotEmpty()) gyedanBanghyang(sm, o, up, malhan = true) }
            jeojang()
        } else {
            jjalge = true
            try { pyosi(if (up == "오르막") "올라가는 계단 시작" else if (up == "내리막") "내려가는 계단 시작" else "계단 시작", p, malo = true) } finally { jjalge = false }
            openPair?.let { o2 -> marks.optJSONObject(o2.optInt("idx"))?.apply { put("mukeumMal", mk); put("mal", raw.take(80)); if (up.isNotEmpty()) put("upMal", up) } }
            jeojang()
        }
        eum(EumJong.HWAKSIN); Jindong.hagi("short")
        Girok.namgi("jb_gyedan_mukeum", mapOf("mal" to nums.joinToString(",")))
        allim = "계단 ${nums.joinToString(", ")}칸을 담았습니다."; bakkwim?.invoke()
        return true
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
        // 다음 판 — 봉사자에게 말하지 않고 기록에만 「걸음 점검 필요」(협회 점검 때 봄)
        gil?.let { g -> g.put("georeumJeomgeom", g.optInt("georeumJeomgeom") + 1); g.put("georeumJeomgeomMal", mal) }
        allim = mal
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
        if (yeokMode && !m.has("bicon")) JbBicon.jigeum()?.let { m.put("bicon", it) }   // 다음 판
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
        eum(EumJong.DINGDONG)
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
