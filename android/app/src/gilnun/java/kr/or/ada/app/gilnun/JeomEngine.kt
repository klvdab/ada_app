// 안드로이드 길눈 — 점지도 따라 걷기 엔진(2.2.0, 빌드 261002-A4, 대표님 지시: 점지도 따라 걷기를 안드로이드에도)
// 아이폰 길눈 JeomEngine.swift(2.10.0~2.37.1)의 바탕을 같은 잣대·같은 시간·같은 말로 옮겼습니다.
// ★이사장님 말씀 — 점지도는 직방이어야 한다. 한 걸음만 떨어져도 바로 알려야 점지도다. 따라 걸을 때 입을 다물면 안 된다.
//   ① 점지도 위를 제대로 디디면 걸음마다 맑은 확신음
//   ② 반 걸음 비켜나면 가운데 소리와 "왼쪽으로 조금 비켜나십니다" 한 번
//   ③ 한 걸음 벗어나면 곧바로 경고음과 "왼쪽으로 한 걸음 벗어났습니다. 1시 방향으로 한 걸음 옮기십시오" — 경고음 2.5초, 말 5초마다
//   ④ 돌아오시면 돌아옴 소리와 "점지도 위로 돌아오셨습니다"
//   ⑤ 10미터마다 "제대로 가고 있습니다"
//   ⑥ 제자리·위성 기다림은 5초에 한 번 알림
//   꺾이는 곳은 서른 걸음 앞·열한 걸음 앞·코앞에서, 표시는 서른 걸음 앞·일곱 미터 앞·세 미터 앞에서
//   위성이 6초 넘게 끊기거나 흐리면 걸음 수 × 보폭만큼 점지도 위를 나아간 것으로 셈(점지도의 바탕은 걸음)
//   안전 경고는 끌 수 없음 — 걷기 시작 한마디, 확인 중인 길, 안내 끊김(10초)
// 한 걸음 어긋남 재기 — 위성은 몇 미터씩 흔들리므로, 몸 센서로 발 디딤을 잡고(아이폰 2.32.0과 같음)
// 자이로 합성 방향으로 디딘 방향을 읽어 점지도 구간 방향과 견주어 옆으로 비켜난 거리를 걸음마다 쌓아 셉니다.
// 2.7.0(묶음 b2 점지도 마저, 대표님 지시) 아이폰 2.11.0~2.38.0과 같이
//   여러 점지도 이어 걷기(ieumGeotgi — 한 구간을 마치면 손대지 않고 다음 구간), 문까지 이어 안내(mun.php, 내 문 먼저),
//   지나는 곳 안내(juwi2.php, 25미터 둘레, 뒤쪽은 말하지 않음), 함께 시험하기(hamkke.php), 길목(ppyeodae.php)·가까운 정류장(beoseu.php),
//   여기 걸렸어요, 앱이 꺼졌다 켜져도 이어 걷기(3시간 안), 걸어가기에서 점지도로 걸을지 여쭘(georeoGagiBoda — 20초 뒤 점지도로),
//   꺾는 곳에서 폰·워치 방향 진동과 도착 진동(Jindong), 확신음 끄기·"제대로 가고 있습니다" 간격(JeomSeol)
//   여정·위성 걷기·사거리 알림은 다른 묶음(b1)의 몫 — 아래 "다른 묶음과 잇는 자리"로 이어 붙임
//   카메라 문 찾기는 묶음 3의 몫 — JeomMunKamera 로 이어 붙임
// 2.5.0(빌드 261002-A8, 대표님 지시) 갤럭시 워치 — 아이폰 2.35.0·2.36.0과 같이
//   따라 걷기 시작·그만을 워치에 알림(워치가 깨어 있기와 팔 흔들림 걸음 세기를 켜고 끔), 워치가 센 걸음으로 폰 걸음이 끊긴 때를 메움(watchGeoreum),
//   손목 가리키기에 가야 할 쪽을 보냄(garikiAllim, 5도·10초), 가리키기 방향 맞추기에 몸 방향(momBang),
//   지금 도십시오에 맞춰 워치 방향 진동(오른쪽 길게 한 번, 왼쪽 짧게 두 번), 도착하면 워치 도착 진동
package kr.or.ada.app.gilnun

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

object JeomEngine {
    private val main = Handler(Looper.getMainLooper())
    var ctx: Context? = null
        private set
    private var deutgiDoem = false

    /** 따라 걷는 길(되돌아가기면 거꾸로 된 길). 없으면 null */
    var gil: JeomGil? = null
        private set
    /** 되돌아가는 중 */
    var dwit = false
        private set
    /** 목적지에 닿음 */
    var dochakHam = false
        private set
    /** 지금 상태 한 줄(화면에 늘 띄우지는 않음 — 낭독기가 쉬지 않고 떠들지 않게) */
    var sangMal = ""
        private set
    /** 길을 불러오는 중 */
    var bulleoneun = false
        private set
    /** 점지도를 따라 걷는 중(도착 전) */
    val georeoJung: Boolean get() = gil != null && !dochakHam
    /** 시작·도착·그만·불러오기 실패처럼 화면이 바뀌어야 할 때 한 번 부름(화면이 채움) */
    var byeonhwa: (() -> Unit)? = null

    // 2.7.0 다른 묶음과 잇는 자리(채우지 않으면 하지 않음)
    /** 여정 — 이 길의 끝(또는 걸어가실 곳)을 목적지로, 걸어서 가는 중으로(아이폰 YeojeongEngine.jeonghagi·talgeotJeonghagi·danggyeBakkugi) */
    var yeojeongJeonghagi: ((JeomMokjeok) -> Unit)? = null
    /** 여정 — 도착(아이폰 danggyeBakkugi(.dochak)) */
    var yeojeongDochak: (() -> Unit)? = null
    /** 여정 — 그만 걷기로 여정을 끝냄(아이폰 YeojeongEngine.kkeut) */
    var yeojeongKkeut: (() -> Unit)? = null
    /** 지금 여정의 목적지(앱이 다시 켜질 때 옛 길이 새 목적지를 덮어쓰지 않게 견줌) */
    var yeojeongMok: (() -> JeomMokjeok?)? = null
    /** 위성으로 걷기(아이폰 AnnaeEngine.georeoGagi) — 점지도가 없거나 위성을 고르셨을 때 */
    var wiseongGeotgi: ((JeomMokjeok?) -> Unit)? = null
    /** 사거리·갈림길 알림(아이폰 AnnaeEngine.neagoriBakkeseo) — 문까지 가는 동안은 쉼 */
    var neagoriBakkeseo: ((Jari) -> Unit)? = null

    // 2.7.0 여쭘(걸어가기에서 점지도로 걸을까요)
    var muleum: JeomYeojjum? = null
        private set
    private val muleumJakeop = Runnable {
        if (muleum != null) muleumDap(true)   // 2.504.0 묻지 않고 곧바로 점지도로
    }
    // 2.7.0 여러 점지도 이어 걷기
    var ieum: List<JeomGugan> = emptyList()
        private set
    var ieumIdx = 0
        private set
    private var ieumMok: JeomMokjeok? = null
    /** 이어진 길의 가운데 구간을 걷는 중(끝이 목적지가 아님) */
    val jungganGugan: Boolean get() = ieum.isNotEmpty() && ieumIdx < ieum.size - 1
    // 2.7.0 문까지 이어 안내(내 문 먼저)
    private class JeomMun(val lat: Double, val lon: Double, val ireum: String, val saengMal: String, val bang: Double?,
                          val jarye: Int, val d: Double, val geul: List<String> = emptyList())
    var munOn = false
        private set
    var munSu = 0
        private set
    private var munKamera = false
    private var mun: JeomMun? = null
    private var munList: List<JeomMun> = emptyList()
    private var munIdx = 0
    private var munDasi = false
    private var munT = 0L
    /** 2.102.0 문 방향을 마지막으로 말씀드린 때의 걸음 수, 위치 오차가 커서 문 방향을 쉰다고 알렸는가 */
    private var munMalGeoreum = -100
    private var munOchaMal = false
    private var munGakkaum: Double? = null
    private var munBeon = 0
    private var munSijakT = 0L
    // 2.7.0 지나는 곳 안내(웹 juwi.js)
    private class JuwiJul(val ireum: String, val jong: String, val lat: Double, val lon: Double, val wi: Boolean)
    private var juwiRows: List<JuwiJul> = emptyList()
    private val juwiHan = HashSet<String>()
    private var juwiEonje = 0L
    private var juwiJari: Pair<Double, Double>? = null
    private var juwiCenter: Pair<Double, Double>? = null
    private var juwiBan = 0.0
    private var juwiBadneun = false
    private var juwiBatT = 0L
    // 2.7.0 함께 시험하기
    var hamkkeBunho: String? = null
        private set
    private var hamkkeT = 0L

    // 길
    private var pts: List<JeomJeom> = emptyList()
    private val nu = ArrayList<Double>()
    private class Pyo(val p: JeomPyo, val i: Int) { var said30 = false; var said = false; var near = false }
    private var pyo: List<Pyo> = emptyList()
    private class Kkeok(val i: Int, val d: Double, val lat: Double, val lon: Double)
    private var kkeoks: List<Kkeok> = emptyList()
    private val kkeokHan = HashSet<String>()
    /** 2.79.0 (261026-A67) B·C급 점지도의 고칠 곳(점 번호) — 다가가면 한 번 조심하시라 알림 */
    private var gochilI: List<Int> = emptyList()
    private val gochilHan = HashSet<Int>()
    private var gilRaw = ""
    private var wonGil: JeomGil? = null      // 되돌아가기 때 다시 받지 않고 쓰는 원래 길(통신이 끊긴 곳에서도 되돌아가게)
    private var sijakT = 0L
    /** 2.100.0 (261125, 이사장님 승인, 아이폰 2.135.0과 같음) 시작 안내를 마쳤나 — 그 전(길게는 6초)에는 걷는 안내를 쉼(11-25 시작 때 열 마디가 쏟아지던 일) */
    private var sijakMalHam = true
    /** 2.71.0 (261021-A59, 이사장님 승인 2026-10-21 「그래」, 아이폰 2.103.0과 같음) 걸어 보신 뒤에야 도착 — 여섯 걸음을 걸으셨거나(걸음 센서), 걸음 센서가 없으면 20초가 지난 뒤(차에서 내리자마자 위성 오차로 도착하던 일) */
    private val georeoBoatda: Boolean get() = S.stepSu >= 6 || System.currentTimeMillis() - sijakT >= 20_000L

    // 자리
    private var idx = 0
    private var firstFix = true
    private var me: Pair<Double, Double>? = null
    private var acc = 0.0
    private var spd = 0.0
    private var lastLa = 0.0
    private var lastLo = 0.0
    private var lastT = 0L                    // 0 이면 아직 없음
    private var jariTtae = 0L                 // 마지막으로 자리를 받은 때(위성이든 걸음이든)
    private var wiseongTtae = 0L              // 마지막으로 또렷한 위성을 받은 때
    private var geoMode = false               // 걸음으로 이어 가는 중
    private var geoS = 0.0
    private var geoSu = 0
    private var jeop30 = false
    private var jeop20 = false
    private var jeopT = 0L
    private var cheotBang = false
    private class DolgiMok(val k: Int?, var bang: Double?, val t: Long)
    private var dolgiMok: DolgiMok? = null
    private var geonneolOn = false
    private var geonneolI = -1                // 건널목 끝 표시가 없는 점지도 — 건널목 시작 점(-1 이면 없음)
    private var geonneolLen = 0.0
    private var offSu = 0
    private var beoseoSu = 0
    private var makhimT = 0L
    private var geollimJari: Pair<Double, Double>? = null
    private val geollimHan = HashSet<String>()
    private var geollimT = 0L
    private var malT = 0L
    private var sigyeDolgo = false
    private var tikT = 0L
    private var kkeunMalT = 0L
    private var sedae = 0                     // 그만두면 늦게 돌아온 일(불러오기 등)을 버리려는 세대 번호
    private var geoAcc0 = 5.0
    private var geoS0 = 0.0
    private var dwiNeolge = false
    // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것 구간 — 점지도 안의 「지하철 탐 … 지하철 내림」, 「버스 탐 … 버스 내림」(또는 탈것 점)을
    //   걸음으로 안내하지 않음("직진 3킬로미터" 같은 헛말을 막음). 타는 곳에서 한 번 알리고, 내리실 곳 30미터 안이나 「내렸습니다」에서 다시 걸음 안내(아이폰과 같음)
    private class Tagi(val i0: Int, val i1: Int, val kind: String, val naerimMal: String, val lat: Double, val lon: Double)
    private var tagiGugan: List<Tagi> = emptyList()
    private val tagiHan = HashSet<Int>()
    private var tagiJung: Tagi? = null
    /** 탈것 구간을 지나는 중(걸음 안내를 쉬는 중) */
    val tagoGaneunJung: Boolean get() = tagiJung != null
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 이번 점지도 걷기에서 "차를 타셨으면 택시야라고 말씀해 주십시오."를 했는가(걷기마다 한 번, 아이폰과 같음) */
    var chaMalHam = false
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 걷는 빠르기보다 빠르게(시속 15킬로미터 넘게) 움직이기 시작한 때와 마지막으로 그렇게 잡힌 때(아이폰과 같음) */
    private var bareunSijak = 0L
    private var bareunMajimak = 0L
    /** 시속 15킬로미터 넘게 10초 넘게 움직이는 중 — 점지도 벗어남 경고를 쉼(차 안에서 5초마다 되풀이하지 않게) */
    private val chaBareum: Boolean
        get() {
            val now = System.currentTimeMillis()
            return bareunSijak != 0L && now - bareunMajimak < 10_000 && now - bareunSijak >= 10_000
        }
    private var ponGeoreumT = 0L              // 2.5.0 폰이 마지막으로 걸음을 센 때(워치 걸음으로 메울지 가림)
    private var watchN0: Int? = null          // 2.5.0 워치가 보낸 걸음 누계(지난번)
    private var garikiBonaen: Double? = null  // 2.5.0 손목 가리키기에 마지막으로 보낸 쪽
    private var garikiT = 0L

    // 확신음(웹 hwaksin.js 의 S)
    private class HS {
        var gidarim = false
        var gidarimSu = 0
        var dolgiKkaji = 0L
        var gyeol = ""                 // "", baro, heundeul, beoseo
        var yeop = 0.0                 // 오른쪽이 +
        var segBang: Double? = null
        var segKijun: Double? = null
        var jin: Double? = null
        var jinSijak: Double? = null
        var rest: Double? = null
        var stepT = 0L
        var stepSu = 0
        var offSu = 0
        var offT = 0L
        var offMalT = 0L
        var sinho = System.currentTimeMillis()
        var wdMal = 0L
        var hwakMalT = 0L
        var gamyeon = false
        var kijun: Double? = null
        var malKijun: Double? = null
        var jumeoni = false
        var jumeoniMal = false
        var dallaSu = 0
        var majaSu = 0
        var heundeulSu = 0
        var dolrim = 0.0
        val gyeolgwa = ArrayList<Pair<Double, Double?>>()   // (나아갈 쪽과 디딘 쪽의 차이, 그때 나아간 거리)
        var gpsNeomSu = 0
        var pokgiMal = false
        var sijakT = System.currentTimeMillis()
    }
    private var S = HS()

    // 아이폰 2.32.0과 같이 걸음 감지는 몸 센서(자봉이 점지도를 그릴 때와 같은 센서·같은 셈법). 자이로가 없는 폰만 옛 잣대로
    // 옛 잣대(웹과 같음 — 중력을 뺀 흔들림이 1.3을 넘으면 한 걸음, 0.3초 안에는 다시 세지 않음)
    private var momNaega = false        // 몸 센서를 따라 걷기가 켰는가(그만둘 때 끄려고)
    private var momSseum = false        // 걸음과 방향을 몸 센서로 받는 중
    private var apGeoreum: (() -> Unit)? = null   // 따라 걷기 전에 몸 센서 걸음을 받던 곳(위치 엔진) — 함께 부르고, 그만두면 되돌림
    private val naeGeoreum: () -> Unit = {
        apGeoreum?.invoke()
        ponGeoreumT = System.currentTimeMillis()
        if (S.gidarim) { S.gidarimSu += 1; if (S.gidarimSu >= 3) S.gidarim = false }
        georeum()
    }
    private var dolgiDg0: Double? = null       // 도시라고 말씀드린 때 몸이 돈 각도의 누계
    private var dolgiWant: Double? = null      // 돌아야 할 쪽과 크기(오른쪽 +)
    private var bandaeMal = false
    private var gasokSm: SensorManager? = null
    private var moG = 9.8
    private var moWi = false
    private var moT = 0L

    // 2.35.0 (261010-A23, 이사장님 승인 2026-10-10 — 청계천 첫 따라 걷기 뒤 「1」) 점지도의 바탕은 걸음(아이폰 2.63.0과 같음)
    //   ① 점지도 거리는 그린 이 걸음 × 그린 이 보폭 ② 걸음 감지가 되면 내 걸음 × 내 보폭으로 나아가고 위성은 크게 어긋날 때만 바로잡음
    //   ③ 좌우 한 걸음은 걸음과 방향으로 잼(위성 몇 미터 흔들림으로 경고하지 않음) ④ 돌아서면 알리고 남은 걸음이 늘어남 ⑤ 10초마다 자리 기록·들려 드린 말 기록
    private var georeumGil = false
    private var gilBopok = 0.0
    private var dwiro = false
    private var dwiroMalT = 0L
    private val hdJul = ArrayList<Double>()
    private var gpsTeulSu = 0
    private var jariGirokT = 0L
    /** 2.35.0 낙상 주의 구간(점지도 처음부터 s0~s1미터, 위험한 쪽은 그린 이가 걸은 쪽 기준 시계 방향) — 자봉 낙상 주의 시작·끝 표시로 만듦 */
    private class Naksang(val s0: Double, val s1: Double, val jjok: String) { var yego = false; var an = false; var gyeongT = 0L }
    private var naksang: List<Naksang> = emptyList()
    /** 2.35.0 되돌아가는 곳(점지도 처음부터 몇 미터) — 이 둘레에서 돌아서는 것은 길대로 가는 것 */
    private var dolgot: List<Double> = emptyList()
    /** 다음 판(261201) 따라 걷는 길이 지하철역 안 길이면 역 정보 */
    private var yeokGil: JeomYeok? = null
    /** 다음 판(261201) 역 안 비콘 기록 — 마지막으로 남긴 때 */
    private var biconT = 0L
    /** 다음 판(261201) 승강장 문 방면을 한 번 말했는가 */
    private var bangMalHam = false
    /** 다음 판(261201) 엘리베이터·에스컬레이터를 탄 때, 서 계셨는가, 그 뒤 다시 걸은 걸음 */
    private var rideTaT = 0L
    private var rideMeom = false
    private var rideBalSu = 0
    private val georeumUseon: Boolean
        get() = georeumSalanna && S.jin != null && !firstFix && System.currentTimeMillis() - S.stepT < 4000 && !munOn && tagiJung == null

    private const val RAD = PI / 180
    /** "제대로 가고 있습니다" 간격(미터) — 2.7.0 설정(JeomSeol.hwaksinGan 5·10·20, 처음 10) */
    private val HWAKSIN_GAN: Double get() = JeomSeol.hwaksinGan.toDouble()
    private val bocok: Double get() { ttara?.let { if (it.geonneun) return it.bopok }; return seolBocok }   // 2.509.0 걸으시는 동안 맞춰진 보폭
    private val seolBocok: Double get() { val b = Seoljeong.bopok; return if (b > 0.3 && b < 1.2) b else 0.7 }

    private fun junbi(c: Context) {
        ctx = c.applicationContext
        JeomSeol.sijak(c)
        NaeGil.sijak(c)
        Jindong.sijak(c)
        if (deutgiDoem) return
        deutgiDoem = true
        Wichi.deutgi { w -> wichiBatda(w) }
    }

    private val sigye = object : Runnable {
        override fun run() {
            if (!sigyeDolgo) return
            jikim()
            main.postDelayed(this, 1000)
        }
    }

    // MARK: 시작과 끝

    /** 2.7.0 앱이 켜질 때 한 번(GilnunActivity.onCreate, 여정 엔진을 세운 뒤) — 점지도 묶음의 부품을 켜고,
     *  되짚어 나가기를 이어 기억하고, 3시간 안에 걷던 점지도가 있으면 이어 걸음. 이어 걸으면 참(걷는 화면을 열도록) */
    fun appSijak(c: Context): Boolean {
        junbi(c)
        MalgilEngine.sijak(c)
        Heundeul.sijak(c)
        RemoteDanchu.sijak(c)
        DoeEngine.ieoGagi(c)
        return ieoGagi(c)
    }

    // MARK: 2.7.0 걸어가기 — 점지도가 있으면 한 번 여쭘(이사장님 결정 나2, 점지도를 먼저 권함)

    /** 걸어가실 곳에 맞는 점지도가 있으면 여쭙고(mutgi 에 여쭐 말), 없으면 곧장 위성으로 걷는 안내(mutgi 에 null)
     *  2.109.0 (261126 이사장님 지시, 아이폰 2.144.0과 같음) 맞는 점지도를 모두(A·B·C급) 소개하고 고르게 함.
     *  통신이 막혀 확인하지 못했으면 「없다」로 여기지 않고 알린 뒤 위성으로 걷는 동안 1분마다 다시 찾음 */
    private var geotdeonJung = false
    fun georeoGagiBoda(c: Context, j: JeomMokjeok, mutgi: (String?) -> Unit) {
        junbi(c)
        // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) 가시던 길 위에서 다시 살피는 것인가
        val yg = YeojeongEngine.jigeum
        geotdeonJung = GilGyehoek.jigeum != null || (yg != null && (
            if (yg.danggye == Danggye.DOCHAK) AnnaeEngine.jeomSijakMok?.ireum == yg.mokjeok.ireum
            else yg.danggye != Danggye.EOTTEOKE && yg.mokjeok.ireum == j.ireum))
        // 새 목적지면 걷던 점지도를 먼저 끔 — 옛 길이 계속 말하고 새 목적지를 덮어쓰던 것(아이폰 2.12.6)
        yeojeongKkeutJeom()
        val sd = sedae
        val w = Wichi.jigeum
        if (w == null) { mutgi(null); wiseongGeotgi?.invoke(j); return }
        Girok.namgi("jeom_meonjeo", mapOf("mok" to j.ireum))
        AnnaeEngine.jeomGeojeolMok = null
        AnnaeEngine.jeomKkeutMok = null
        Jeomjido.matneunGilDeul(w.lat, w.lon, j) { hb ->
            main.post {
                if (sd != sedae) return@post
                if (hb != null && hb.isNotEmpty()) {
                    yeojeongJeonghagi?.invoke(j)
                    mutgi(huboMuleum(j, hb))
                    return@post
                }
                // 2.504.0 (261210-A108, 이사장님 승인 「1」 — 점지도는 불변의 원칙, 아이폰과 같음) 지금 자리에서 바로 걸을 점지도가 없으면 목적지까지 닿는 점지도의 시작점을 찾음
                Jeomjido.mokjeokJeomGil(w.lat, w.lon, j) { x ->
                    main.post {
                        if (sd != sedae) return@post
                        if (x != null) {
                            val eo = Wichi.geori(w.lat, w.lon, x.sijak.lat, x.sijak.lon)
                            Girok.namgi("jeom_sijak_kkaji", mapOf("m" to eo.toInt(), "id" to x.id))
                            if (eo <= 80) {
                                yeojeongJeonghagi?.invoke(j)
                                mal("${x.mal}가 있습니다. 점지도로 안내합니다.")
                                mutgi(null)
                                ieumGeotgi(c, listOf(JeomGugan(x.id, x.dwit)), j)
                                byeonhwa?.invoke()
                                return@post
                            }
                            // 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 시작점이 멀거나 돌아가는 길이면 목적지를 바꾸지 않음
                            if (!Jeomjido.deulreolManhan(w.lat, w.lon, j, x.sijak)) {
                                Girok.namgi("jeom_an_deulleum", mapOf("m" to eo.toInt(), "id" to x.id))
                                mal(Jeomjido.andeulleumMal(w.lat, w.lon, j, x.sijak))
                                mutgi(null)
                                wiseongGeotgi?.invoke(j)
                                return@post
                            }
                            // 시작점까지만 위성, 시작점부터는 점지도 — 걷는 중 시작점 50미터 안에 드시면 저절로 점지도로 바꿈
                            mutgi(null)
                            sijakKkaji(x.sijak, j)
                            return@post
                        }
                        if (hb == null) {
                            mutgi("통신이 원활하지 않아 점지도가 있는지 아직 확인하지 못했습니다. 우선 걸을 수 있는 길로 안내하고, 점지도를 계속 찾다가 찾으면 바로 점지도로 바꾸겠습니다.")
                            wiseongGeotgi?.invoke(j); return@post
                        }
                        mal("이곳까지 가는 점지도가 없어 위성으로 안내해 드립니다.")
                        mutgi(null); wiseongGeotgi?.invoke(j)
                    }
                }
            }
        }
    }

    /** 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 점지도 시작점까지 위성으로, 그곳부터 점지도로(차에서 내리신 뒤에도 씀) */
    fun sijakKkaji(sijak: JeomMokjeok, j: JeomMokjeok) {
        mal("점지도는 ${sijak.ireum}에서 시작합니다. 그곳까지는 점지도가 없어 위성으로 안내하고, ${sijak.ireum}부터는 점지도로 안내합니다.")
        wiseongGeotgi?.invoke(sijak)
        AnnaeEngine.jeomKkeutMok = j
        AnnaeEngine.jeomSijakMok = sijak
    }

    /** 2.109.0 위성으로 걷는 중에 점지도를 찾았을 때 — 여정은 그대로 두고 여쭘 */
    fun wiseongJungMutgi(j: JeomMokjeok, hb: List<JeomHubo>) {
        if (gil != null || muleum != null || bulleoneun || hb.isEmpty()) return
        geotdeonJung = true
        Girok.namgi("jeom_jungan_chajeum", mapOf("su" to hb.size, "cheot" to hb[0].deunggeup))
        YeojeongMal.jeomMureumAllim("점지도를 찾았습니다. 여기서부터 점지도로 안내합니다. " + huboMuleum(j, hb))
    }

    /** 2.109.0 후보를 담고 여쭐 말을 만듦 — 20초 안에 고르지 않으시면 첫째(가장 높은 등급)로 */
    private fun huboMuleum(j: JeomMokjeok, hb: List<JeomHubo>): String {
        val cheot = hb[0]
        muleum = JeomYeojjum(j, cheot.deungMal, cheot.gugan, hb, geotdeonJung)
        Girok.namgi("jeom_hubo", mapOf("su" to hb.size, "deung" to hb.joinToString(",") { if (it.deunggeup.isEmpty()) "-" else it.deunggeup }))
        byeonhwa?.invoke()
        // 2.504.0 (261210-A108, 이사장님 승인 「1」 — 점지도는 불변의 원칙, 아이폰과 같음) 묻지 않고 점지도로만 — 여럿이면 가장 높은 등급, 말을 마칠 즈음 저절로 시작
        val ga = if (Annae.batchim(cheot.deungMal) == 0) "가" else "이"
        val q = if (hb.size == 1) "이 길에는 ${cheot.deungMal}$ga 있습니다. 점지도로 안내합니다."
                else "이 길에는 점지도가 ${hb.size}개 있어 가장 좋은 ${cheot.deungMal}${Annae.ro(cheot.deungMal)} 안내합니다."
        main.removeCallbacks(muleumJakeop)
        main.postDelayed(muleumJakeop, (maxOf(3.0, q.length / 6.0) * 1000).toLong())
        return q
    }

    /** 2.109.0 여러 점지도 가운데 하나를 고름(0부터) */
    fun muleumGoreugi(i: Int) {
        val m = muleum ?: return
        val hb = if (m.hubo.isEmpty()) listOf(JeomHubo(m.julMal, m.gugan, "", 0.0)) else m.hubo
        val k = i.coerceIn(0, hb.size - 1)
        muleumJiugi()
        Girok.namgi("jeom_hubo_goreum", mapOf("i" to k, "deung" to hb[k].deunggeup))
        val c = ctx
        if (c != null) ieumGeotgi(c, hb[k].gugan, m.mok)
        byeonhwa?.invoke()
    }

    /** 2.48.0 (261015-A36, 이사장님 승인 2026-10-15 「1」) 차에서 내린 뒤 맞는 점지도가 있으면 여쭙지 않고 곧장 따라 걷기(문까지, 아이폰 2.77.0과 같음) */
    fun naerinDwiGeotgi(c: Context, j: JeomMokjeok, g: List<JeomGugan>) {
        junbi(c)
        yeojeongKkeutJeom()
        yeojeongJeonghagi?.invoke(j)
        ieumGeotgi(c, g, j)
        byeonhwa?.invoke()
    }

    /** 여쭌 말의 대답 — 참이면 점지도, 거짓이면 위성 */
    fun muleumDap(jeom: Boolean) {
        val m = muleum ?: return
        muleumJiugi()
        val c = ctx
        // 2.504.0 (261210-A108, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 점지도가 있으면 위성으로 걷는 길은 고르지 않음
        if (!jeom) { Girok.namgi("jeom_wiseong_an"); mal("점지도가 있는 길은 점지도로 안내합니다.") }
        if (c != null) ieumGeotgi(c, m.gugan, m.mok)
        byeonhwa?.invoke()
    }

    fun muleumJiugi() {
        sedae += 1
        main.removeCallbacks(muleumJakeop)
        muleum = null
    }

    // MARK: 시작과 끝

    /** 2.7.0 여러 점지도를 차례로 이어 걷기 — 구간이 하나면 그냥 따라 걷기 */
    fun ieumGeotgi(c: Context, g: List<JeomGugan>, mok: JeomMokjeok?) {
        val cheot = g.firstOrNull() ?: return
        ieum = if (g.size > 1) g else emptyList()
        ieumIdx = 0
        ieumMok = mok
        bulleoGeotgi(c, cheot.id, cheot.dwit, mok, true)
    }

    /** 점지도를 불러 따라 걷기 시작(dw 참이면 되돌아가기 — 끝에서 처음으로) */
    fun bulleoGeotgi(c: Context, id: String, dw: Boolean, mok: JeomMokjeok? = null, ieumYuji: Boolean = false) {
        if (!GineungPan.doena("jeomjido")) return   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면
        junbi(c)
        muleumJiugi()
        val sd = sedae
        bulleoneun = true
        byeonhwa?.invoke()
        mal(if (dw) "되돌아가는 길을 불러오는 중입니다." else "길을 불러오는 중입니다.", MalGeup.JEONGBO)
        Jeomjido.bulleoogi(id) { g ->
            if (sd != sedae) return@bulleoogi   // 그사이 그만두셨으면 버림
            bulleoneun = false
            if (g == null) {
                // 아이폰 2.12.0 이어 걷던 길을 못 불러오면 멈추지 않고 위성 안내로 이어 감
                val ws = wiseongGeotgi
                if (ieumYuji && ws != null) {
                    val mk = ieumMok ?: mok
                    ieum = emptyList(); ieumIdx = 0; ieumMok = null
                    ieogaJiugi()
                    mal("길을 불러오지 못했습니다. 걸을 수 있는 길로 이어 안내하고, 점지도를 계속 찾겠습니다.")
                    ws(mk)
                } else {
                    mal("길을 불러오지 못했습니다. 통신을 확인해 주십시오.")
                }
                byeonhwa?.invoke()
                return@bulleoogi
            }
            sijak(c, g, dw, mok, ieumYuji)
        }
    }

    fun sijak(c: Context, g0: JeomGil, dw: Boolean, mok: JeomMokjeok? = null, ieumYuji: Boolean = false) {
        main.postDelayed({ NunGwanri.georeumTteugi("jeomjido") }, 500)   // 2.516.14 할일장 50 점지도 따라 걷기를 시작하면 카메라 눈을 뜸
        if (!GineungPan.doena("jeomjido")) return   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 걷지 않음
        junbi(c)
        muleumJiugi()
        chaMalHam = false; bareunSijak = 0L   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 걷기마다 새로(아이폰과 같음)
        val sd = sedae
        bulleoneun = false
        geumanSok(false)
        if (!ieumYuji) { ieum = emptyList(); ieumIdx = 0; ieumMok = null }
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 걷는 동안 위성을 쓰지 않음 — 점지도를 그린 분 걸음 × 보폭과 몸이 돈 각도로만 다시 그려서 따라 걸음.
        //   위성은 건물 사이·지하에서 수십 미터씩 튀어 꺾이는 곳·거리·표시 자리를 틀리게 만듦. 걸음과 각도 기록이 없는 길은 걷지 않고 솔직히 알림
        val gj = g0.georeumJwapyo()
        if (gj == null) {
            ieogaJiugi()
            // 2.504.0 (261210-A108, 이사장님 승인 「1」, 아이폰과 같음) 점지도를 말할 때 위성으로 견주지 않음 — 다시 그려 달라는 부탁을 올림
            mal("이 점지도에는 그린 분의 걸음과 몸 방향 기록이 모자라 따라 걸을 수 없습니다. 이 길을 다시 그려 달라는 부탁을 길 부탁하기에 올리겠습니다. 다른 점지도를 골라 주십시오.", MalGeup.GYEONGGO)
            Girok.namgi("jeom_georeum_eopsseum", mapOf("id" to g0.id))
            NnGilButak.dasiGeurimButak(g0)
            byeonhwa?.invoke(); return
        }
        val g = if (dw) gj.dwit() else gj
        val p = g.pts.filter { it.lat != 0.0 && it.lon != 0.0 }
        if (p.size < 3) { ieogaJiugi(); mal("이 길에는 점이 너무 적습니다."); byeonhwa?.invoke(); return }
        pts = p
        nu.clear()
        nu.add(0.0)
        for (i in 1 until p.size) nu.add(nu[i - 1] + Wichi.geori(p[i - 1].lat, p[i - 1].lon, p[i].lat, p[i].lon))
        // 2.35.0 점지도 거리를 그린 이 걸음 × 그린 이 보폭으로(탈것 구간은 위성 거리). 걸음 자리가 거의 다 있고 위성 거리와 크게 다르지 않을 때만
        georeumGil = false; gilBopok = 0.0
        val sb = g.stride
        if (sb != null && sb > 0.3 && sb < 1.2 && p.count { it.st != null } >= p.size * 8 / 10) {
            val nu2 = ArrayList<Double>(); nu2.add(0.0)
            for (i in 1 until p.size) {
                var d = Wichi.geori(p[i - 1].lat, p[i - 1].lon, p[i].lat, p[i].lon)
                val a = p[i - 1].st; val b = p[i].st
                if (p[i].m == null && p[i - 1].m == null && a != null && b != null) {
                    // 다음 판(자봉 5단계) 그린 이가 보폭을 세 번 쟀으면 그 구간의 걸음 빠르기에 맞는 보폭으로
                    val bj = g.bopokJeom; val c = p[i].cad ?: p[i - 1].cad
                    d = abs(b - a) * (if (bj != null && c != null) bopokBbareugi(bj, c, sb) else sb)
                }
                nu2.add(nu2[i - 1] + d)
            }
            val wi = nu.lastOrNull() ?: 0.0; val ge = nu2.lastOrNull() ?: 0.0
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 지하철역 안 길은 위성이 수십 미터 흔들려(12-01 약수역 기록 가운데값 48미터) 위성 거리와 견주지 않고 늘 걸음으로
            if ((wi > 0 && ge > wi * 0.6 && ge < wi * 1.6) || (g.yeok != null && ge > 0)) { nu.clear(); nu.addAll(nu2); georeumGil = true; gilBopok = sb }
        }
        // 다음 판(261201) 걸음 좌표 길은 점 사이가 곧 그린 분 걸음 × 보폭 — 늘 걸음 바탕
        if (g.georeumJwa && sb != null) { georeumGil = true; gilBopok = sb }
        pyo = g.marks.mapNotNull { m ->
            val la = m.lat
            val lo = m.lon
            if (la == null || lo == null || la == 0.0) null else {
                // 2.35.0 표시 자리도 그린 이의 걸음 자리로(위성 자리보다 정확)
                var bi = -1; var bd = 1e9
                val mst = m.st
                if (georeumGil && mst != null) for (k in p.indices) { val s = p[k].st ?: continue; if (abs(s - mst) < bd) { bd = abs(s - mst); bi = k } }
                if (bi >= 0 && bd <= 3) Pyo(m, bi) else Pyo(m, gakkaunJeom(la, lo))
            }
        }
        // 2.35.0 낙상 주의 구간 만들기 — 시작(쪽)과 끝 표시를 짝지음. 거꾸로 걸을 때는 끝 표시가 먼저 옴. 끝이 없으면 그린 이 걸음 수(없으면 열 걸음)
        run {
            val ns = ArrayList<Naksang>()
            val sseun = HashSet<Pyo>()
            val srt = pyo.sortedBy { it.i }
            val last = nu.lastOrNull() ?: 0.0
            for (q in srt) {
                val nm = q.p.ireum
                if (!nm.startsWith("낙상 주의 시작")) continue
                val jj = if (nm.contains("3시")) "3시" else if (nm.contains("9시")) "9시" else "양쪽"
                val s = nu[min(q.i, nu.size - 1)]
                val e = if (!dw) srt.firstOrNull { it.p.ireum == "낙상 주의 끝" && it.i >= q.i && it !in sseun }
                        else srt.lastOrNull { it.p.ireum == "낙상 주의 끝" && it.i <= q.i && it !in sseun }
                var s0: Double; var s1: Double
                if (e != null) {
                    sseun.add(e)
                    val se = nu[min(e.i, nu.size - 1)]
                    s0 = min(s, se); s1 = max(s, se)
                } else {
                    val cn = q.p.cnt
                    val L = if (cn != null && cn > 0) cn * (if (gilBopok > 0) gilBopok else 0.7) else (q.p.dist ?: (10 * (if (gilBopok > 0) gilBopok else 0.7)))
                    if (!dw) { s0 = s; s1 = s + L } else { s0 = s - L; s1 = s }
                }
                s0 = max(0.0, s0); s1 = min(last, max(s1, s0 + 1))
                ns.add(Naksang(s0, s1, jj))
            }
            naksang = ns
            pyo = pyo.filter { !it.p.ireum.startsWith("낙상 주의") }   // 낙상 주의는 아래 naksangBoda가 따로 겹으로 살핌
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 유턴·막다른 길 둘레에서 돌아서는 것도 길대로 가는 것 — 「출발 쪽으로 가고 계십니다」 잘못된 경고를 막음
            dolgot = pyo.filter { val n = it.p.ireum; n == "되돌아가는 곳" || n.endsWith("유턴") || n == "막다른 길" }.map { nu[min(it.i, nu.size - 1)] }
        }
        // 다음 판(261201) 꺾이는 곳은 걸음 좌표(그린 분 몸이 돈 각도)에서 찾음 — 위성 자국이 아님
        kkeoks = kkeokChatgi(p)
        yeokGil = g.yeok
        bangGijun = null; bangMoeum.clear(); yeogiChogihwa()
        biconT = 0L; bangMalHam = false; rideTaT = 0L; rideMeom = false; rideBalSu = 0
        kkeokHan.clear()
        // 2.79.0 고칠 곳 — 그린 이 걸음 자리(st)에 가장 가까운 점
        gochilHan.clear()
        gochilI = g0.gochilSt.mapNotNull { st -> p.indices.filter { p[it].st != null }.minByOrNull { Math.abs(p[it].st!! - st) } }
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것 구간을 찾고, 그 안의 꺾임은 걸음 안내에서 뺌
        tagiGugan = tagiChatgi()
        tagiHan.clear()
        tagiJung = null
        if (tagiGugan.isNotEmpty()) kkeoks = kkeoks.filter { k -> tagiGugan.none { k.i > it.i0 && k.i < it.i1 } }
        // 2.76.0 (261025-A64) 굽은 길 구간 안에서는 위성 자국으로 꺾임을 따로 말하지 않음 — 굽은 길 안내가 맡음
        val gubeunGugan = pyo.filter { it.p.ireum.contains("굽은 길 시작") }.mapNotNull { s ->
            pyo.filter { it.p.ireum == "굽은 길 끝" && it.i >= s.i }.minByOrNull { it.i }?.let { s.i to it.i }
        }
        if (gubeunGugan.isNotEmpty()) kkeoks = kkeoks.filter { k -> gubeunGugan.none { k.i >= it.first - 2 && k.i <= it.second + 2 } }
        gilRaw = g0.id + (if (dw) "|r" else "")
        wonGil = g0
        dwit = dw
        dochakHam = false
        idx = 0; firstFix = true; me = null; spd = 0.0; lastT = 0L; offSu = 0; beoseoSu = 0
        dwiro = false; hdJul.clear(); gpsTeulSu = 0; jariGirokT = 0L
        jeop30 = false; jeop20 = false; cheotBang = false; dolgiMok = null; geonneolOn = false; geonneolI = -1
        geoMode = false; dwiNeolge = false; geollimJari = null; geollimHan.clear()
        munOn = false; mun = null; munList = emptyList(); munSu = 0; munIdx = 0; munDasi = false; munGakkaum = null; munKamera = false
        juwiRows = emptyList(); juwiHan.clear(); juwiEonje = 0L; juwiJari = null; juwiCenter = null; juwiBatT = 0L
        val now = System.currentTimeMillis()
        sijakT = now
        sijakMalHam = false
        jariTtae = now; wiseongTtae = now
        S = HS()
        gil = g
        // 여정 — 이 길의 끝을 목적지로(차를 타셔도 목적지가 이어지게, 웹 260910-9와 같음)
        // 다음 판(261201) 여정 목적지 이름표에는 길 끝의 원래 자리(걸음 좌표는 실제 자리가 아님)
        val ek = g.wonKkeut ?: (p[p.size - 1].let { it.wonLat to it.wonLon })
        val doIreum = if (mok == null || mok.ireum.isEmpty()) (if (g.to.isEmpty()) g.title else g.to) else mok.ireum
        if (mok != null || (ek.first != 0.0 && ek.second != 0.0)) yeojeongJeonghagi?.invoke(JeomMokjeok(doIreum, mok?.juso ?: "", mok?.lat ?: ek.first, mok?.lon ?: ek.second))
        if (!g0.id.startsWith("nae_")) Tongsin.json("ttara.php", mapOf("a" to "put", "id" to g0.id)) { }
        Girok.namgi("jeom_sijak", mapOf("id" to g0.id, "dwit" to dw, "m" to (nu.lastOrNull() ?: 0.0).toInt(), "georeum" to georeumGil, "gbo" to gilBopok, "bo" to bocok))
        // 안전 경고 — 끌 수 없음
        hwakinDoen(g0.id) { hwakin ->
            if (sd != sedae || gil == null) return@hwakinDoen
            var t = if (ieumIdx > 0) "" else "길눈은 보조 안내입니다. 단독보행을 하실 때는 반드시 흰지팡이를 짚고, 주변 소리를 먼저 확인하십시오."   // 2.18.0 흰지팡이 강조
            // 2.79.0 (261026-A67, 이사장님 승인 2026-10-26 「1」, 아이폰 2.114.0과 같음) 점지도 등급을 끌 수 없는 말로 알림
            when (g0.deunggeup) {
                "A" -> t += " 이 점지도는 A급입니다. 협회 점검을 통과한 길입니다."
                "B" -> t += " 이 점지도는 B급입니다. 고칠 곳이 ${gochilI.size}곳 있어, 그 자리에 다가가면 미리 알려 드립니다. 그 자리에서는 더 조심하십시오."
                "C" -> t += " 이 점지도는 C급입니다. 아직 그리는 중인 길이라 참고만 하시고, 주변을 더 살피며 걸으십시오."
                else -> if (!hwakin) t += " 이 점지도는 아직 확인 중인 길입니다. 조심해서 걸으십시오."
            }
            // 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 길손이 그린 길 — 이용자가 그려 모두와 나눈 길임을 알리고 보완을 청함
            if (g0.who == "길손") t += " 시각장애인 길손님이 나눈 길입니다. 걸으시며 고칠 곳이 있으면 여기 문제 있어라고 말씀해 주십시오."
            if (t.isNotEmpty()) mal(t.trim(), MalGeup.GYEONGGO)
            var m = if (ieum.isEmpty()) "" else "이어진 길 ${ieum.size}구간 가운데 ${ieumIdx + 1}번째 구간입니다. "
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 지하철역 안 길은 출발 자리 이름으로 — 「3호선 약수역 5번 출구에서 시작합니다」
            val yg = g.yeok
            if (yg != null && g.from.isNotEmpty()) m += "${yeokApMal(yg, g.from)}에서 시작합니다. "
            m += (if (dw) "되돌아가기를 시작합니다. " else "따라 걷기를 시작합니다. ") + "모두 ${Jeomjido.bannol(nu.lastOrNull() ?: 0.0).toInt()}미터입니다."
            if (yg != null && !georeumGil) m += " 이 역 안 길은 걸음 기록이 모자라 거리가 정확하지 않을 수 있습니다. 더 조심해서 걸으십시오."
            m += if (Seoljeong.bopokJaem) " 걸음 수는 ${Seoljeong.bopokModeIreum()} 보폭으로 알려 드립니다." else " 보폭을 아직 재지 않으셔서 걸음 수 대신 미터로 알려 드립니다. 첫 꺾이는 곳까지는 자리가 많이 어긋날 수 있습니다. 설정의 점지도와 걸음에서 보폭 재기를 먼저 하시면 더 잘 맞습니다."   // 2.18.0
            if (Seoljeong.bopokJaem && georeumGil) m += " 그린 분 보폭 ${Jeomjido.bannol(gilBopok * 100).toInt()}센티, 내 보폭 ${Jeomjido.bannol(seolBocok * 100).toInt()}센티로 맞춰 셉니다."   // 2.35.0 보폭 상대 비교
            if (kkeoks.isNotEmpty()) m += " 이 길에 꺾이는 자리가 ${kkeoks.size}곳 있습니다. 미리 알려 드리겠습니다."
            sijakMalHam = true
            // 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) — 시작점이 아니어도 계신 곳 이름을 말씀하시면 그 자리부터
            if (ieumIdx == 0 && jogakGot().any { it.i >= 0 }) {
                val q = m + " 시작점 ${if (g.from.isEmpty()) "" else g.from + " "}에 계시면 그대로 걸으십시오. 다른 곳이시면 계신 갈림길이나 곳 이름을 말씀해 주십시오."
                jariMutT = System.currentTimeMillis()
                Girok.namgi("jeom_mal", mapOf("m" to q.take(60), "su" to S.stepSu, "jin" to 0))
                MalHagi.jeomJariMutgi(q)
            } else mal(m)
        }
        ieogaJeojang(g0.id, dw, mok)
        munJunbi()
        umjikSijak()
        if (g.yeok != null) GnBicon.sijak(c)   // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 역 안 비콘 기록(안내에는 쓰지 않음)
        tikT = now
        sigyeDolgo = true
        main.removeCallbacks(sigye)
        main.postDelayed(sigye, 1000)
        byeonhwa?.invoke()
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 첫 자리도 위성으로 잡지 않음 — 출발 자리에 서 계신 것으로 시작(점지도 처음)
        onMove(p[0].lat, p[0].lon, 0.0)
        ttaraSeda(0.0, if (Seoljeong.bopokJaem) seolBocok else null)
        momGak()?.let { gk -> bangGijun = (gilBang(0, 6.0) ?: 0.0) - gk }   // 길 처음 방향을 보고 계신 것으로(처음 세 걸음에서 다시 맞춤)
    }

    /** 그만 걷기 */
    fun geuman() {
        val bulleo = bulleoneun
        sedae += 1
        bulleoneun = false
        if (gil == null) {
            if (bulleo) { ieum = emptyList(); ieumIdx = 0; ieumMok = null; ieogaJiugi(); mal("따라 걷기를 그만두었습니다.") }
            byeonhwa?.invoke()
            return
        }
        ieum = emptyList(); ieumIdx = 0; ieumMok = null
        ieogaJiugi()
        hamkkeBunho?.let { hamkkeKkeut(it); hamkkeBunho = null }
        val dochak = dochakHam
        geumanSok(!dochak)
        yeojeongKkeut?.invoke()
        if (dochak) mal(if (yeojeongKkeut != null) "여정을 끝냈습니다." else "따라 걷기를 마쳤습니다.")
        byeonhwa?.invoke()
    }

    /** 2.7.0 여정을 끝낼 때 — 다른 묶음(여정·안내)이 부름. 말없이 점지도만 닫음 */
    fun yeojeongKkeutJeom() {
        muleumJiugi()
        bulleoneun = false
        ieum = emptyList(); ieumIdx = 0; ieumMok = null
        ieogaJiugi()
        hamkkeBunho?.let { hamkkeKkeut(it); hamkkeBunho = null }
        if (gil != null) geumanSok(false)
        byeonhwa?.invoke()
    }

    private fun geumanSok(malHam: Boolean) {
        TomakDeutgi.meomchugi()   // 2.516.18 여섯째 과제 — 「그만」이면 자원봉사자 목소리도 그침
        val itdeon = gil != null
        if (itdeon && !dochakHam) sseumNamgigi(false)
        sigyeDolgo = false
        main.removeCallbacks(sigye)
        gasokKkeugi()
        if (MomSensor.gilnunGeoreum === naeGeoreum) MomSensor.gilnunGeoreum = apGeoreum
        apGeoreum = null
        WatchLink.geotgiAllim(false)   // 2.5.0
        watchN0 = null
        if (garikiBonaen != null) { WatchLink.garikiBonae(null); garikiBonaen = null }
        if (momNaega) { MomSensor.kkeugi(); momNaega = false }
        momSseum = false
        ttara = null; ttaraGak.setLength(0)   // 2.509.0
        munOn = false; mun = null; munList = emptyList(); munSu = 0; munKamera = false
        tagiJung = null; tagiGugan = emptyList(); tagiHan.clear()   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09)
        GnBicon.kkeugi(ctx); yeokGil = null   // 다음 판(261201)
        gil = null
        dochakHam = false
        sangMal = ""
        if (itdeon && malHam) mal("따라 걷기를 그만두었습니다.")
    }

    /** 도착한 뒤 — 되돌아가기(같은 길을 거꾸로) */
    fun doedoragagi() {
        if (gil == null) return
        val c = ctx ?: return
        val id = gilRaw.replace("|r", "")
        val dw = !dwit
        // 아이폰 2.12.0 이어진 길을 다 걸은 뒤에는 이어진 길 전체를 거꾸로
        if (ieum.size > 1) {
            val r = ieum.reversed().map { JeomGugan(it.id, !it.dwit) }
            ieumGeotgi(c, r, null)
            return
        }
        ieum = emptyList(); ieumIdx = 0; ieumMok = null
        if (id.startsWith("nae_")) { val n = NaeGil.chatgi(id); if (n != null) { sijak(c, n, dw); return } }
        val w = wonGil
        if (w != null && w.id == id) { sijak(c, w, dw); return }
        bulleoGeotgi(c, id, dw)
    }

    // MARK: 단추 — 지금 어디쯤

    /** 지금 어디쯤인지 — 남은 거리, 오차, 다음에 있는 것 */
    fun jigeumEodiDeutgi() {
        if (gil == null) return
        if (me == null) { mal("지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오."); return }
        mal(jigeumEodiMal() + " " + daeumMuotMal())
    }

    private fun jigeumEodiMal(): String =
        // 다음 판(261201) 걸음 좌표 길은 위성을 쓰지 않으므로 위치 오차 말을 하지 않음
        if (gil?.georeumJwa == true) jogakJariMal() + "남은 거리는 ${georiMal(namEun)}입니다. 걸음과 몸 방향으로 셈하고 있습니다."
        else "남은 거리는 ${georiMal(namEun)}입니다. 위치 오차는 약 ${max(1, Jeomjido.bannol(acc).toInt())}미터입니다." +
            (if (geoMode) " 지금은 걸음으로 이어 셈하고 있습니다." else "")

    /** 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 모두 몇 미터 가운데 몇 미터 자리인지 */
    private fun jogakJariMal(): String {
        val last = nu.lastOrNull() ?: return ""
        val j = S.jin ?: return ""
        return "모두 ${Jeomjido.bannol(last).toInt()}미터 가운데 ${Jeomjido.bannol(j).toInt()}미터${if (jariHeurim) "쯤" else ""} 자리입니다. "
    }

    /** 다음에 무엇이 있습니까(말로) */
    fun daeumMuot() { mal(daeumMuotMal()) }

    /** 다음에 무엇이 있습니까 */
    fun daeumMuotMal(): String {
        if (gil == null) return ""
        if (me == null) return "지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오."
        var near: Pyo? = null
        var nd = 1e9
        for (p in pyo) {
            if (p.i < idx) continue
            val d = ap(idx, p.i)
            if (d < nd) { nd = d; near = p }
        }
        var kkD = 1e9
        var kk: Kkeok? = null
        for (k in kkeoks) {
            if (k.i <= idx) continue
            val d = ap(idx, k.i)
            if (kk == null || d < kkD) { kkD = d; kk = k }
        }
        if (kk != null && kkD < nd) {
            return "다음은 꺾이는 곳이고, ${georeum(kkD)} 앞에서 ${sigyeGak(kk.d)}으로 꺾습니다."
        }
        val n = near ?: run {
            if (pyo.isEmpty() && kkeoks.isEmpty()) return "이 길에는 표시가 없습니다. 목적지까지 남은 거리 ${georiMal(namEun)}입니다."
            return "앞에는 더 표시가 없습니다. 목적지까지 곧장 가시면 됩니다. 남은 거리 ${georiMal(namEun)}입니다."
        }
        val nm = n.p.ireum
        val cnt = n.p.cnt ?: 0
        val extra = if (cnt > 0 && nm.contains("계단")) " ${cnt}칸입니다." else ""
        return "다음은 ${nm}이고, " + (if (nd < 3) "바로 앞입니다." else "${georeum(nd)} 앞입니다.") + extra
    }

    /** 남은 거리(미터) */
    val namEun: Double
        get() = if (nu.isEmpty()) 0.0 else nu[nu.size - 1] - nu[min(idx, nu.size - 1)]

    // MARK: 자리 받기

    /** 2.109.0 점지도 끝 30미터 안에서 위성 문 안내로 넘어갈까 — 이사장님 지시로 넘어가지 않음 */
    private val MUN_WISEONG = false

    private fun wichiBatda(w: Jari) {
        if (gil == null || dochakHam) return
        if (w.georeumChu) return   // 위치 엔진이 곧게 이어 셈한 자리는 쓰지 않고, 점지도 위로 걸음을 셈(아래 jikim)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 걷는 빠르기보다 빠른가(시속 15킬로미터 넘게, 위성 오차 30미터 안, 아이폰과 같음)
        if (w.ochae <= 30 && w.sokdo * 3.6 > 15) {
            val nw = System.currentTimeMillis()
            if (bareunSijak == 0L) bareunSijak = nw
            bareunMajimak = nw
        } else {
            bareunSijak = 0L
        }
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」 「걷는 데 위성이 관계되는 순간 휴지통」) 걸음 좌표 길에서는 위성을 걷는 안내에 한 번도 쓰지 않음.
        //   첫 자리도 위성으로 잡지 않고(출발 자리에서 시작), 지상 갈림길 알림도 하지 않음. 점지도 안의 탈것(지하철·버스)을 타고 가는 동안만 내릴 곳을 알려고 씀
        if (gil?.georeumJwa == true) {
            val tj = tagiJung ?: return
            val d = Wichi.geori(w.lat, w.lon, tj.lat, tj.lon)
            if (d <= 30 && w.ochae <= 30) tagiKkeut()
            else sangMal = "${tj.kind} 타고 가는 중. 내리실 곳까지 약 ${tagiGeori(d)}."
            return
        }
        if (geoMode && w.ochae > 25) return   // 걸음으로 가는 동안 흐린 위성은 받지 않음
        // 2.109.0 (261126 이사장님 지시 「점지도를 한 번 따라가기 시작하면 그때부터는 위성과는 이별」, 아이폰 2.144.0과 같음)
        //   첫 자리를 잡은 뒤에는 위성을 쓰지 않음 — 위성 바로잡기·위성 사거리 알림·흔들릴 때 위성으로 넘어가기를 모두 하지 않음.
        //   점지도 안의 탈것 구간을 타고 가는 동안만 내릴 곳을 알려고 위성을 씀
        if (!firstFix && tagiJung == null) return
        // 2.35.0 걸음으로 나아가는 동안 위성은 바로잡기만 — 앞뒤 10미터(오차 1.5배)나 옆 10미터(오차 2배) 넘는 어긋남이 네 번 거듭될 때만
        val jj = S.jin
        if (georeumUseon && jj != null) {
            if (w.ochae <= 25) wiseongTtae = System.currentTimeMillis()
            val an = anchigi(w.lat, w.lon)
            val s = an.s
            if (w.ochae <= 12 && s != null && (abs(s - jj) > max(10.0, w.ochae * 1.5) || an.d > max(10.0, w.ochae * 2))) gpsTeulSu += 1 else gpsTeulSu = 0
            if (gpsTeulSu < 4) {
                if (!munOn && tagiJung == null) neagoriBakkeseo?.invoke(w)   // 지상 갈림길 알림은 그대로
                return
            }
            gpsTeulSu = 0
            Girok.namgi("jeom_wiseong_barojapgi", mapOf("jin" to jj.toInt(), "s" to (s ?: -1.0).toInt(), "d" to an.d.toInt(), "acc" to w.ochae.toInt()))
            dwiNeolge = true
        }
        if (w.ochae <= 25) wiseongTtae = System.currentTimeMillis()
        if (geoMode) dwiNeolge = true   // 걸음으로 가다 위성이 돌아온 첫 자리 — 뒤로도 넓게 찾음
        geoMode = false
        onMove(w.lat, w.lon, w.ochae)
        // 사거리·갈림길 알림 — 문까지 가는 동안은 쉼(다른 묶음이 채움)
        if (gil != null && !dochakHam && !munOn && tagiJung == null) neagoriBakkeseo?.invoke(w)   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것 구간에서는 쉼
    }

    private fun onMove(la: Double, lo: Double, ac: Double) {
        if (gil == null) return
        val now = System.currentTimeMillis()
        me = Pair(la, lo)
        acc = ac
        jariTtae = now
        if (lastT > 0) {
            val dt = (now - lastT) / 1000.0
            if (dt > 0.7) {
                val v = Wichi.geori(lastLa, lastLo, la, lo) / dt
                if (v >= 0.2 && v <= 2.5) spd = if (spd > 0) spd * 0.7 + v * 0.3 else v
                lastLa = la; lastLo = lo; lastT = now
            }
        } else {
            lastLa = la; lastLo = lo; lastT = now
        }
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것을 타고 가는 동안 — 내리실 곳 30미터 안에 오시면 다시 걸음 안내, 그 전에는 아무 걸음 안내도 하지 않음
        val tj = tagiJung
        if (tj != null && gil?.georeumJwa == true) return   // 다음 판(261201) 걸음 좌표 길 — 타고 가는 동안은 걸음 안내 쉼(내릴 곳은 wichiBatda 가 위성으로)
        if (tj != null) {
            val d = Wichi.geori(la, lo, tj.lat, tj.lon)
            if (d <= 30 && ac <= 30) {
                tagiKkeut()
            } else {
                sangMal = "${tj.kind} 타고 가는 중. 내리실 곳까지 약 ${tagiGeori(d)}."
                return
            }
        }
        // 길 위에서 가장 가까운 점(처음에는 길 전체에서, 그 뒤로는 앞쪽만)
        var best = idx
        var bestD = 1e9
        val jeon = idx
        val k0 = if (firstFix) 0 else max(0, idx - (if (dwiNeolge || dwiro) 40 else 3))
        val k1 = if (firstFix) pts.size else min(pts.size, idx + 40)
        for (k in k0 until k1) {
            val d = Wichi.geori(la, lo, pts[k].lat, pts[k].lon)
            if (d < bestD) { bestD = d; best = k }
        }
        dwiNeolge = false
        if (firstFix) {
            // 되돌아오는 길(시작과 끝이 붙은 길)에서 처음 자리를 끝으로 잡지 않게 — 비슷하게 가까우면 앞쪽 점
            for (k in pts.indices) {
                if (Wichi.geori(la, lo, pts[k].lat, pts[k].lon) <= bestD + 5) { best = k; break }
            }
        } else if (ac > 15 && best > jeon + 15) {
            best = jeon + 15   // 흐린 위성이 크게 뛰면 한 번에 멀리 건너뛰지 않음(건널목·꺾임 알림을 놓치지 않게)
        }
        idx = best
        if (firstFix) {
            firstFix = false
            for (q in pyo) if (q.i < idx) { q.said = true; q.near = true; q.said30 = true }
            // 2.89.0 (261102 이사장님 「1」 1번) 끝 10미터 안에서 시작하면 길 위 표시는 말하지 않고 문까지 안내로 넘김.
            //   그 밖에도 첫 자리에서 바로 닿는 표시(7.7미터 안)가 여럿이면 가장 가까운 하나만 남김
            if (namEun <= 10) {
                for (q in pyo) { q.said = true; q.near = true; q.said30 = true }
                Girok.namgi("jeom_kkeut_sijak", mapOf("m" to Math.round(namEun).toInt()))
            } else {
                val gakkaun = pyo.filter { it.i >= idx && ap(idx, it.i) <= 7.7 }.sortedBy { it.i }
                for (q in gakkaun.drop(1)) { q.said = true; q.near = true; q.said30 = true }
            }
        }
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 타는 곳에 닿으면(3미터 안이거나 지나쳤으면) 탈것 구간으로
        val tt = tagiGugan.firstOrNull { !tagiHan.contains(it.i0) && idx < it.i1 && (idx >= it.i0 || ap(idx, it.i0) <= 3) }
        if (tt != null) { tagiSijak(tt); return }
        hamkkeBonaegi()
        val rest = namEun
        sangMal = if (gil?.georeumJwa == true) "남은 거리 ${Jeomjido.bannol(rest).toInt()}미터." else "남은 거리 ${Jeomjido.bannol(rest).toInt()}미터, 위치 오차 약 ${Jeomjido.bannol(ac).toInt()}미터."
        hwaksinGil(bestD, ac, rest)
        bangHwagin()
        // 도착 접근 안내 — 30미터쯤 한 번, 20미터 안에서 한 번, 그 뒤 2.5초마다 남은 거리와 시 방향
        val e = pts[pts.size - 1]
        val kkeutMal = if (jungganGugan) "이 구간 끝" else "목적지"
        if (rest >= 5 && rest < 32 && mun == null) {
            if (rest > 20) {
                if (!jeop30) { jeop30 = true; mal("${kkeutMal}까지 ${Jeomjido.bannol(rest).toInt()}미터입니다.") }
            } else if (!jeop20) {
                jeop20 = true; jeopT = now
                mal("$kkeutMal ${Jeomjido.bannol(rest).toInt()}미터 앞${siMal(e.lat, e.lon)}입니다.")
            } else if (now - jeopT > (if (ttara == null) 2500 else 10000) && now - S.stepT < 4000) {   // 2.509.0 되풀이를 줄임
                jeopT = now
                mal("남은 거리 ${georiMal(rest)}${siMal(e.lat, e.lon)}입니다.")
            }
        }
        // 2.7.0 문까지 — 길 끝 50미터 안에서 문을 다시 찾고, 30미터 안에서 문으로 이끌고, 문 5미터 안에서 도착
        if (rest < 50 && !munDasi && !munOn) { munDasi = true; munJunbi() }
        val MU = mun
        if (MU != null) {
            val dm = Wichi.geori(la, lo, MU.lat, MU.lon)
            // 2.109.0 점지도를 따라 걷는 동안에는 끝에서 위성 문 안내로 넘어가지 않음(위성과 이별) — 점지도 끝이 곧 도착
            if (MUN_WISEONG && !munOn && rest < 30) {
                munOn = true; munT = now; munSijakT = now; munGakkaum = dm
                munMalGeoreum = S.stepSu; munOchaMal = false   // 2.102.0
                S.gyeol = ""; S.yeop = 0.0
                // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21, 아이폰 2.103.0과 같음) 문 생김새를 문에 닿기 전에 미리 말씀드림(찾을 것을 알고 가시게)
                mal("문까지 이어 안내합니다. 여기서부터 위성 안내입니다. " + munMal(MU)
                    + (if (MU.saengMal.isNotEmpty()) " 찾으실 문은 ${MU.saengMal}입니다." else "")
                    + (if (munList.size > 1) " 문이 ${munList.size}곳 있습니다." else ""))
                byeonhwa?.invoke()
                return
            }
            if (munOn) {
                // 문 10미터 안 — 카메라 문 찾기를 저절로(묶음 3이 이어 붙임). 위성 안내는 그대로 이어 감
                if (dm < 10 && !munKamera) {
                    munKamera = true
                    if (JeomMunKamera.gigiGaneung()) JeomMunKamera.kyeogi?.invoke("munkkaji", if (MU.geul.isEmpty()) null else Pair(MU.ireum, MU.geul))
                }
                val g = munGakkaum
                if (g != null) {
                    if (g - dm >= 1.5) { munGakkaum = dm; eum(EumJong.HWAKSIN) } else if (dm > g + 3) munGakkaum = dm
                }
                if (dm < max(5.0, min(acc, 10.0)) && georeoBoatda) {
                    // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21 「그래」, 아이폰 2.103.0과 같음) 문이 3미터 넘게 남았으면 「문 가까이 왔습니다」
                    var t = (if (dm >= 3.0) "문까지 ${georeum(dm)} 남았습니다. " else "문 앞입니다. ") + munMal(MU)
                    if (MU.saengMal.isNotEmpty()) t += " 문은 ${MU.saengMal}입니다."
                    dochak(t)
                    return
                }
                // 2.102.0 (261125, 아이폰 2.137.0과 같음) 위성 오차가 15미터를 넘으면 문 방향을 말하지 않고 한 번만 알림. 서 계시는 동안(새 걸음 3걸음 미만)은 되풀이하지 않음
                if (acc > 15.0) {
                    if (!munOchaMal) { munOchaMal = true; mal("위치 오차가 커서 문 방향을 정확히 알려 드릴 수 없습니다. 흰지팡이로 주변을 확인하십시오.") }
                } else if (now - munT > 2500 && !JeomMunKamera.munBoim() && S.stepSu - munMalGeoreum >= 3) {   // 카메라가 문을 보고 있으면 카메라 말에 맡김
                    munT = now; munMalGeoreum = S.stepSu; munOchaMal = false
                    mal(munMal(MU))
                }
                return
            }
        }
        // 2.7.0 지나는 곳 안내 — 목적지 20미터 안에서는 문 찾기에 집중하도록 쉼
        // 다음 판(261201) 걸음 좌표 길에서는 위성 자리로 찾는 둘레 알림(지나는 곳·지도 알림·막힌 곳)을 하지 않음 — 걸음 좌표는 실제 땅 위 자리가 아님
        val jwa = gil?.georeumJwa == true
        if (!jwa) {
            if (rest >= 20) juwiMalhagi(la, lo)
            JidoGeot.wichi(la, lo, jigeumHead)   // 2.88.0 걸을 때 지도 알림(시험 중)
            geollimSalpigi(la, lo)
        }
        kkeokBoda(la, lo)
        gochilBoda()   // 2.79.0
        // 길에서 크게 벗어남 — 말은 확신음 쪽이 맡고, 여기서는 걸린 자리로 남김
        if (bestD > max(12.0, ac * 1.5)) {
            offSu += 1
            if (offSu >= 2 && !jwa) makhimNamgigi(la, lo, bestD)
            return
        }
        offSu = 0
        if (rest < (if (ttara == null) 5.0 else 10.0) && georeoBoatda && (ttara?.dochak ?: true)) { dochak(); return }   // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21 「그래」, 아이폰 2.103.0과 같음)
        pyoBoda()
        // 건널목 끝 표시가 없는 점지도 — 건널목 길이만큼 지나면 다 건넜다고
        if (geonneolI >= 0 && ap(geonneolI, idx) >= geonneolLen + 2) {
            geonneolI = -1; geonneolOn = false; S.gidarim = false
            mal("다 건넜습니다. " + daeumMalGil())
        }
    }

    // MARK: 1초마다 지킴

    private fun jikim() {
        if (gil == null || dochakHam) return
        val now = System.currentTimeMillis()
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것을 타고 가는 동안은 끊김·제자리·벗어남 말을 하지 않음
        if (tagiJung != null) { tikT = now; return }
        // 폰이 멈췄다 깨어나 시계가 10초 넘게 건너뛰면 — 안내가 끊겼던 것(끌 수 없음)
        if (now - tikT > 10000 && now - kkeunMalT >= 10000) {
            kkeunMalT = now
            mal("안내가 끊겼습니다. 멈추고 주변을 확인하십시오.", MalGeup.GYEONGGO)
            Girok.namgi("jeom_kkeunkim")
        }
        tikT = now
        garikiAllim(now)   // 2.5.0
        // 2.515.0 (이사장님 12-22 14시 20분) 점지도를 따라 걷는 동안 3초에 한 번 — 바르게 가면 고른 비프, 9시 쪽으로 비켜나면 띵띵, 3시 쪽이면 땡땡
        val bj = baro
        if (bj != null && ttara?.geonneun == true && now - S.stepT < 2500 && !munOn && tagiJung == null && now - baroSoriT >= 3000) {
            baroSoriT = now
            eum(when (bj.jjok) { -1 -> EumJong.TTINGTTING; 1 -> EumJong.TTAENGTTAENG; else -> EumJong.JEOMOK })
        }
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 시속 15킬로미터 넘게 10초 넘게 움직이는 중(차를 타신 듯)에는 벗어남·확인 어려움 경고를 되풀이하지 않음(아이폰과 같음)
        if (chaBareum) return
        jariGirok(now)
        // 2.509.0 (261219) 도착하셨는데 안내가 저녁까지 이어지던 일 — 10분 넘게 걷지 않으시면 스스로 마침
        if (now - max(S.stepT, sijakT) > 600_000L) {
            mal("10분 넘게 걷지 않으셔서 따라 걷기를 마칩니다.")
            Girok.namgi("jeom_swim_machim", mapOf("jin" to (S.jin ?: -1.0).toInt()))
            geumanSok(false); yeojeongKkeut?.invoke(); byeonhwa?.invoke()
            return
        }
        naksangBoda(now)
        if (dwiro && now - dwiroMalT >= 15000 && now - malT >= 4000) {   // 2.35.0 돌아서 걷는 동안 15초마다
            dwiroMalT = now
            mal(if (JeomSeol.malGilyi < 2) "목적지는 6시." else "출발 쪽으로 가고 계십니다. 목적지까지 ${georeum(max(0.0, (nu.lastOrNull() ?: 0.0) - (S.jin ?: 0.0)))}입니다.", MalGeup.GYEONGGO, true)
        }
        // 위성이 6초 넘게 끊기면 걸음으로 점지도 위를 나아감(georeum_iego.js) — 2.35.0 걸음으로 나아가는 중이면 여기서 또 셈하지 않음
        //   다음 판(261201) 걸음 좌표 길은 위성이 늘 없으므로, 몸 방향을 쓸 수 없을 때(자이로 없음)만 이 셈으로 나아감(두 번 셈하지 않게)
        if (now - wiseongTtae > 6000 && S.stepSu > 0 && !georeumUseon && (gil?.georeumJwa != true || nachimban == null)) {
            if (!geoMode) {
                geoMode = true
                geoSu = S.stepSu
                geoS = S.jin ?: (if (nu.isEmpty()) 0.0 else nu[min(idx, nu.size - 1)])
                geoS0 = geoS
                geoAcc0 = max(3.0, acc)
            } else if (S.stepSu > geoSu) {
                geoS += (S.stepSu - geoSu) * bocok
                geoSu = S.stepSu
                val q = jeomAt(geoS)
                onMove(q.first, q.second, geoAcc0 + (geoS - geoS0) * 0.1)   // 걸을수록 오차가 커짐
                if (gil == null || dochakHam) return
            }
        }
        // 2.7.0 문을 90초 넘게 찾으면 — 끝없이 말하지 않고 마침(아이폰 2.12.0)
        val MU = mun
        if (munOn && MU != null && now - munSijakT > 90000) {
            dochak("문을 찾는 시간이 길어져 안내를 마칩니다. " + munMal(MU))
            return
        }
        // 점지도를 확신할 수 없는 동안(폰 방향이 들쭉날쭉) 5초마다
        if (S.jumeoni && !munOn && !S.pokgiMal && now - S.hwakMalT >= 5000) {
            S.hwakMalT = now
            mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오.", MalGeup.GYEONGGO)
        }
        // 2.109.0 위성을 쓰지 않으므로 자리는 걸음으로만 옴 — 서 계실 때는 이 말을 하지 않고, 걸으시는데 자리가 오지 않을 때만
        if (now - jariTtae > 5000 && !georeumSalanna && now - S.stepT < 5000) {
            if (now - S.wdMal >= 5000) {
                S.wdMal = now; S.sinho = now
                mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오.", MalGeup.GYEONGGO)
            }
            return
        }
        if (S.gyeol == "beoseo") {
            if (now - S.offT >= 2500) { S.offT = now; eum(EumJong.BEOSEO); S.sinho = now }
            if (now - S.offMalT >= (if (georeumSalanna) 5000 else 15000)) { S.offMalT = now; beoseoMal(false) }   // 2.35.0 위성으로만 잴 때는 15초마다
            return
        }
        if (S.gidarim) return
        if (now < S.dolgiKkaji) return
        if (now - malT < 5000) { S.sinho = max(S.sinho, malT); return }
        // 2.102.0 문을 찾는 동안에는 「제자리에 계십니다」를 5초마다 되풀이하지 않음(문 안내가 맡음)
        if (munOn) return
        // 2.109.0 (261126 「쉼 없이 떠들어」) 서 계실 때 「제자리에 계십니다」는 15초에 한 번, 걸으실 때 「안내 중입니다」는 그대로 5초
        val swimGan = if (S.gamyeon) 5000 else 15000
        if (now - S.sinho >= swimGan && now - S.wdMal >= swimGan) {
            S.wdMal = now; S.sinho = now
            val r = S.rest
            val t = if (r != null) "남은 거리 ${georiMal(r)}." else sangMal
            mal((if (S.gamyeon) "안내 중입니다. " else "제자리에 계십니다. ") + t, MalGeup.JEONGBO)
            S.gamyeon = false
        }
    }

    // MARK: 걸음

    private fun umjikSijak() {
        WatchLink.geotgiAllim(true)   // 2.5.0 워치도 깨어 걸음을 셈
        val c = ctx ?: return
        val sm = c.getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        // 아이폰 2.32.0 몸 센서 — 1초에 50번, 발이 땅에 닿을 때마다 한 걸음, 자이로로 돈 각도
        if (sm.getDefaultSensor(Sensor.TYPE_GYROSCOPE) != null && sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null) {
            if (Wichi.nachimban >= 0) MomSensor.nachimbanNeogi(Wichi.nachimban)
            if (!MomSensor.dollyeo) { MomSensor.kyeogi(c); momNaega = true }
            momSseum = true
            if (MomSensor.gilnunGeoreum !== naeGeoreum) {
                apGeoreum = MomSensor.gilnunGeoreum   // 위치 엔진의 걸음 받기는 그대로 함께 부름
                MomSensor.gilnunGeoreum = naeGeoreum
            }
            Girok.namgi("jeom_momsensor", mapOf("on" to true))
            return
        }
        val a = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
        moG = 9.8; moWi = false
        gasokSm = sm
        sm.registerListener(gasok, a, 1_000_000 / 50, main)
        Girok.namgi("jeom_momsensor", mapOf("on" to false))
    }

    private fun gasokKkeugi() {
        gasokSm?.unregisterListener(gasok)
        gasokSm = null
    }

    private val gasok = object : SensorEventListener {
        override fun onSensorChanged(e: SensorEvent) {
            val x = e.values[0].toDouble()
            val y = e.values[1].toDouble()
            val z = e.values[2].toDouble()
            val m = sqrt(x * x + y * y + z * z)   // 안드로이드 값은 이미 초제곱 미터
            moG = moG * 0.95 + m * 0.05
            val df = m - moG
            val now = System.currentTimeMillis()
            if (!moWi && df > 1.3 && now - moT > 300) {
                moWi = true
                moT = now
                ponGeoreumT = now
                if (S.gidarim) { S.gidarimSu += 1; if (S.gidarimSu >= 3) S.gidarim = false }
                georeum()
            } else if (moWi && df < 0.3) {
                moWi = false
            }
        }
        override fun onAccuracyChanged(s: Sensor?, a: Int) {}
    }

    /** 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 걸음 좌표 길에서 걷는 분 몸 각도(자이로 누계)를 걸음 좌표 방향으로 바꾸는 값.
     *  출발 자리에서 길 처음 방향을 보고 계신 것으로 먼저 잡고, 처음 세 걸음을 걸으신 방향으로 다시 맞춤 */
    private var bangGijun: Double? = null
    private val bangMoeum = ArrayList<Double>()
    private fun momGak(): Double? = if (momSseum && MomSensor.dollyeo) MomSensor.nujeokDol else null

    private val nachimban: Double?
        get() {
            // 다음 판(261201) 걸음 좌표 길 — 땅 위 방위(나침반)가 아니라 몸이 돈 각도만 씀. 자이로가 없으면 방향을 모른다고 봄
            if (gil?.georeumJwa == true) {
                val gk = momGak() ?: return null
                val b = bangGijun ?: return null
                return ((gk + b) % 360 + 360) % 360
            }
            // 아이폰 2.32.0 몸 센서를 쓰는 동안은 자이로 합성 방향 — 쇠붙이·건물 옆에서 나침반이 흔들려도 틀어지지 않음
            if (momSseum && MomSensor.dollyeo) { val h = MomSensor.hapseong; if (h != null) return h }
            val n = Wichi.nachimban
            return if (n >= 0) n else null
        }

    private val georeumSalanna: Boolean
        get() = System.currentTimeMillis() - S.stepT < 120_000 && nachimban != null && !S.jumeoni

    // MARK: 2.509.0 점지도 따라가기 새 셈 (261219, 12-19 제기동 첫 점검 뒤 이사장님 승인 21시 23분) — 아이폰과 똑같이 고칠 것
    private var ttara: JeomTtara? = null
    private var baro: JeomBarojapgi? = null   // 2.515.0 (261222 이사장님) 점지도 바로잡기 — 걷던 방향 기준으로 되돌아올 길을 짧게
    private var baroSoriT = 0L
    private val ttaraGak = StringBuilder()   // 걸음마다의 몸 각도(다음 점검 때 그대로 다시 돌려 볼 수 있게 기록에 남김)

    /** 걸음 좌표 길에서 s 미터 자리부터 새 셈을 세움 */
    private fun ttaraSeda(s: Double, bo: Double?) {
        ttara = null; baro = null; ttaraGak.setLength(0)
        if (gil?.georeumJwa != true || pts.size < 3 || nu.size != pts.size || momGak() == null) return
        val la0 = pts[0].lat; val lo0 = pts[0].lon; val c = cos(la0 * RAD)
        val bp = JeomTtara.bangPyo(nu.toList(), pts.map { (it.lon - lo0) * 111320.0 * c }, pts.map { (it.lat - la0) * 111320.0 })
        if (bp.size < 10) return
        ttara = JeomTtara(bp, bo, s)
        baro = JeomBarojapgi(bp)
    }

    private fun ttaraGeorum(t: JeomTtara, gk: Double, now: Long) {
        val jase = MomSensor.jaseT > 0 && android.os.SystemClock.elapsedRealtime() - MomSensor.jaseT < 2500
        t.georeum(gk, jase)
        // 2.515.0 점지도 바로잡기 — 틀린 경고를 막아 두었던 것을 되돌려, 확실한 것만 짧게(이사장님 12-22 14시 13분)
        baro?.gilyi = JeomSeol.malGilyi
        baro?.georeum(gk, jase, t.jari, t.pok, t.dwiro, t.bopok, t.geonneun, now)?.let { bm ->
            mal(bm, MalGeup.GYEONGGO, true)
            Girok.namgi("jeom_barojapgi", mapOf("m" to bm.take(40), "jin" to t.jari.toInt(), "pok" to t.pok.toInt()))
        }
        if (ttaraGak.length < 600) ttaraGak.append(gk.toInt()).append(if (jase) "! " else " ")
        bangGijun = -t.eogeut
        S.yeop = 0.0; S.jumeoni = false; S.dolrim = 0.0; S.gyeol = "baro"; S.gamyeon = true; S.sinho = now
        if (!t.geonneun) return   // 출발 자리에서 서성이시는 동안
        val jeon = S.jin ?: 0.0; val jeonI = idx
        if (t.dwiro != dwiro) {
            dwiro = t.dwiro; dwiroMalT = now
            if (now < (baro?.dwiroSwimKkaji ?: 0L)) { Girok.namgi("jeom_dwiro", mapOf("on" to dwiro, "jin" to t.jari.toInt(), "swim" to true)) } else {
            val rest = max(0.0, (nu.lastOrNull() ?: 0.0) - t.jari)
            if (dwiro) mal(if (JeomSeol.malGilyi < 2) "돌아서셨습니다. 목적지는 6시." else "돌아서셨습니다. 지금은 출발 쪽으로 가고 계십니다. 목적지까지 ${georeum(rest)}입니다.")
            else mal(if (JeomSeol.malGilyi < 2) "다시 목적지 쪽입니다." else "다시 목적지 쪽으로 걸으십니다. 목적지까지 ${georeum(rest)}입니다.")
            Girok.namgi("jeom_dwiro", mapOf("on" to dwiro, "jin" to t.jari.toInt()))
            }   // 지나친 꺾는 곳으로 돌아가시는 동안은 「돌아서셨습니다」를 하지 않음
        }
        var nj = t.jari
        if (!dwiro && nj < jeon && jeon - nj < 8) nj = jeon   // 조금 뒤로 고쳐지는 것은 그 자리에서 기다림(앞뒤로 오가며 말하지 않게)
        if (dwiro && nj > jeon && nj - jeon < 8) nj = jeon
        var k = 0; while (k < nu.size - 1 && nu[k + 1] <= nj) k += 1
        val dwiro10 = !dwiro && jeon - nj >= 8
        if (dwiro10) for (q in pyo) if (q.i > k && q.i <= jeonI + 8) { q.said = false; q.near = false; q.said30 = false }   // 뒤로 옮겼으면 앞의 표시를 다시 알림
        for (q in kkeoks) for (c in listOf("a", "b", "c")) {   // 몸이 이미 돌아 지나오신 꺾임에서 「지금 도십시오」를 하지 않음
            if (q.i < k) kkeokHan.add("k${q.i}$c") else if (dwiro10 && q.i > k) kkeokHan.remove("k${q.i}$c")
        }
        if (abs(nj - jeon) >= 8) { S.kijun = null; S.malKijun = null; Girok.namgi("jeom_ttara_olmgim", mapOf("jeon" to jeon.toInt(), "s" to nj.toInt(), "pok" to t.pok.toInt())) }
        idx = k; S.jin = nj; dwiNeolge = true
        val q = jeomAt(nj)
        onMove(q.first, q.second, 0.0)
    }

    /** 자리에 자신이 없을 때(짐작이 10미터 넘게 흩어져 있을 때) */
    private val jariHeurim: Boolean get() = (ttara?.pok ?: 0.0) > 10

    /** 발을 한 번 디딜 때마다 */
    private fun georeum() {
        if (gil == null || dochakHam || tagiJung != null) return   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것 구간에서는 걸음으로 셈하지 않음
        val now = System.currentTimeMillis()
        if (now - S.stepT > 10000) {
            S.yeop = 0.0
            if (S.gyeol == "beoseo" || S.gyeol == "heundeul") S.gyeol = ""
            S.offSu = 0; S.gpsNeomSu = 0
        }
        // 다음 판(261201) 엘리베이터·에스컬레이터 — 타신 뒤 3초 넘게 서 계시다가(타고 가는 동안) 다시 걸으시는 걸음만 셈
        if (rideTaT != 0L) {
            if (!rideMeom && now - rideTaT > 3000 && now - S.stepT >= 3000) rideMeom = true
            if (rideMeom) rideBalSu += 1
        }
        S.stepT = now
        S.stepSu += 1
        val tt = ttara; val gkT = momGak()
        if (tt != null && gkT != null) { if (!munOn) ttaraGeorum(tt, gkT, now); return }   // 2.509.0 새 셈. 아래 옛 셈은 자이로가 없는 폰에서만
        // 다음 판(261201) 걸음 좌표 길 — 처음 세 걸음을 걸으신 방향을 길 처음 방향으로 맞춤(나침반·위성 없이)
        if (gil?.georeumJwa == true && bangMoeum.size < 3 && tagiJung == null) {
            momGak()?.let { gk ->
                bangMoeum.add(gk)
                if (bangMoeum.size == 3) {
                    var sx = 0.0; var sy = 0.0
                    for (a in bangMoeum) { sx += sin(a * RAD); sy += cos(a * RAD) }
                    val pyeong = atan2(sx, sy) / RAD
                    val gb = gilBang(0, 6.0) ?: 0.0
                    bangGijun = gb - pyeong
                    S.yeop = 0.0; S.gyeolgwa.clear(); hdJul.clear(); S.dallaSu = 0; S.majaSu = 0
                    Girok.namgi("jeom_bang_majchum", mapOf("gb" to gb.toInt(), "pyeong" to pyeong.toInt()))
                }
            }
        }
        bangDasiGeorum()   // 「여기야」로 맞춘 뒤 방향 새로 잡기
        val seg = S.segBang ?: return
        if (now < S.dolgiKkaji) { S.gyeolgwa.clear(); S.dallaSu = 0; S.majaSu = 0; georeumNaagagi(); return }   // 2.35.0 도는 동안에도 걸음은 나아감
        val h = nachimban ?: return
        val nal = chai(h, seg)
        S.gyeolgwa.add(Pair(nal, S.jin))
        if (S.gyeolgwa.size > 8) S.gyeolgwa.removeAt(0)
        val df = chai(h - S.dolrim, seg)
        // 2.35.0 돌아섬 — 앞 두 걸음은 진행 방향(60도 안), 뒤 세 걸음은 거꾸로(135도 넘게)면 돌아선 것. 다시 돌아서면 끝
        hdJul.add(df); if (hdJul.size > 6) hdJul.removeAt(0)
        val jn = S.jin
        if (S.stepSu > 12 && hdJul.size >= 6 && (jn == null || dolgot.none { abs(it - jn) < 8 })) {   // 되돌아가는 곳 둘레에서 돌아서는 것은 길대로 가는 것
            fun pyeong(a: List<Double>): Double { var sx = 0.0; var sy = 0.0; for (x in a) { sx += sin(x * RAD); sy += cos(x * RAD) }; return atan2(sx, sy) / RAD }
            val jeonB = pyeong(hdJul.subList(0, 2)); val jigeumB = pyeong(hdJul.subList(3, 6))
            if (!dwiro && abs(jigeumB) > 135 && abs(jeonB) < 60) {
                dwiro = true; hdJul.clear(); dwiroMalT = now
                S.dallaSu = 0; S.majaSu = 0; S.jumeoni = false; S.yeop = 0.0; S.gyeolgwa.clear()
                if (S.gyeol == "beoseo" || S.gyeol == "heundeul") S.gyeol = ""
                val rest = max(0.0, (nu.lastOrNull() ?: 0.0) - (S.jin ?: 0.0))
                mal(if (JeomSeol.malGilyi < 2) "돌아서셨습니다. 목적지는 6시." else "돌아서셨습니다. 지금은 출발 쪽으로 가고 계십니다. 걸을수록 목적지까지 남은 걸음이 늘어납니다. 지금 목적지까지 ${georeum(rest)}입니다.", MalGeup.GYEONGGO, true)
                Girok.namgi("jeom_dwiro", mapOf("on" to true, "jin" to (S.jin ?: -1.0).toInt()))
                return
            }
            if (dwiro && abs(jigeumB) < 45 && abs(jeonB) > 120) {
                dwiro = false; hdJul.clear()
                S.dallaSu = 0; S.majaSu = 0; S.yeop = 0.0; S.gyeolgwa.clear()
                for (q in pyo) if (q.i >= idx) { q.said = false; q.near = false; q.said30 = false }   // 다시 오는 길의 표시는 다시 알림
                val jj2 = S.jin ?: 0.0
                for (z in naksang) if (z.s1 > jj2) { z.yego = false }
                val rest = max(0.0, (nu.lastOrNull() ?: 0.0) - (S.jin ?: 0.0))
                mal("다시 목적지 쪽으로 걸으십니다. 목적지까지 ${georeum(rest)}입니다.")
                Girok.namgi("jeom_dwiro", mapOf("on" to false, "jin" to (S.jin ?: -1.0).toInt()))
                return
            }
        }
        if (dwiro) {   // 거꾸로 걷는 동안은 옆 거리만 쌓고 앞으로 나아감은 뒤로
            S.yeop += bocok * sin(df * RAD)
            pandan()
            georeumNaagagi()
            return
        }
        if (abs(df) > 70) {
            S.dallaSu += 1; S.majaSu = 0
            if (S.dallaSu >= 6) {
                // 폰을 거꾸로(옆으로) 넣으셨는지 — 늘 같은 쪽으로 어긋나며 앞으로 나아가면 그만큼 돌려 읽음
                val g = S.gyeolgwa.takeLast(6)
                var sx = 0.0
                var sy = 0.0
                for (x in g) { sx += sin(x.first * RAD); sy += cos(x.first * RAD) }
                val goreum = sqrt(sx * sx + sy * sy) / g.size
                val pyeong = atan2(sx, sy) / RAD
                var nagam = 0.0
                val a = g.lastOrNull()?.second
                val b = g.firstOrNull()?.second
                if (a != null && b != null) nagam = a - b
                if (goreum > 0.8 && nagam >= 2) {
                    val dol = (Jeomjido.bannol(pyeong / 90) * 90 + 360) % 360
                    if (dol != 0.0) {
                        S.dolrim = dol; S.dallaSu = 0; S.majaSu = 0; S.jumeoni = false; S.yeop = 0.0; S.gyeolgwa.clear()
                        if (S.gyeol == "beoseo" || S.gyeol == "heundeul") S.gyeol = ""
                        mal(if (dol == 180.0) "폰이 거꾸로 들어 있어 맞춰 읽겠습니다." else "폰이 옆으로 들어 있어 맞춰 읽겠습니다.")
                        return
                    }
                }
                if (!S.jumeoni) {
                    S.jumeoni = true
                    if (!S.jumeoniMal) {
                        S.jumeoniMal = true; S.hwakMalT = System.currentTimeMillis()
                        mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오. 폰이 향한 쪽이 자꾸 바뀝니다. 가슴 주머니에 세워 넣거나 가슴 앞에 들어 주십시오.", MalGeup.GYEONGGO)
                    }
                }
            }
            return
        }
        if (abs(df) < 30) { S.majaSu += 1; if (S.majaSu >= 3) { S.dallaSu = 0; if (S.jumeoni) { S.jumeoni = false; S.yeop = 0.0 } } }
        if (S.pokgiMal && georeumSalanna && S.majaSu >= 3) {   // 2.35.0 위성 안내에서 한 걸음 안내로 돌아옴을 알림
            S.pokgiMal = false
            mal("다시 한 걸음 안내입니다. 좌우 한 걸음 벗어남을 알려 드립니다.")
            Girok.namgi("jeom_georeum_dorawa")
        }
        if (S.jumeoni) return
        // 폰이 흔들려 방향이 들쭉날쭉한 걸음은 셈에 넣지 않음(헛경고를 막음)
        val gg = S.gyeolgwa
        val n3 = gg.size
        if (n3 >= 3) {
            val p1 = gg[n3 - 1].first
            val p2 = gg[n3 - 2].first
            val p3 = gg[n3 - 3].first
            val d12 = chai(p1, p2)
            val d23 = chai(p2, p3)
            if ((abs(d12) > 35 && abs(d23) > 35 && d12 * d23 < 0 && abs(chai(p1, p3)) > 20) || abs(chai(p1, p3)) > 100 || abs(d12) > 100) {
                S.heundeulSu += 1
                if (S.heundeulSu >= 6 && !S.jumeoniMal) {
                    S.jumeoniMal = true; S.hwakMalT = System.currentTimeMillis()
                    mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오. 폰이 향한 쪽이 자꾸 바뀝니다. 가슴 주머니에 세워 넣거나 가슴 앞에 들어 주십시오.", MalGeup.GYEONGGO)
                }
                georeumNaagagi()   // 2.35.0 폰이 흔들려도 걸음은 나아감(옆 거리만 쌓지 않음)
                return
            }
        }
        S.heundeulSu = 0
        // 2.109.0 방향 맞춤(아이폰 2.144.0과 같음) — 굽은 길에서 걸음 셈이 어긋나 「3시 방향으로 17걸음 벗어났습니다」가 쌓이던 일(11-26 남산).
        //   네 걸음 잇달아 25도 넘게 어긋나면 앞뒤 15~20미터 안에서 몸이 향한 쪽과 맞는 점지도 구간을 찾아 그 자리로 맞춤(위성 없이)
        if (abs(df) >= 25) {
            majchumSu += 1
            val j0 = S.jin
            val s2 = if (majchumSu >= 4 && j0 != null) majchumChatgi(j0, h - S.dolrim) else null
            if (s2 != null && j0 != null) {
                majchumSu = 0
                Girok.namgi("jeom_banghyang_majchum", mapOf("jin" to j0.toInt(), "s" to s2.toInt(), "yeop" to Math.round(S.yeop * 10) / 10.0))
                S.jin = s2
                S.yeop = 0.0; S.gyeolgwa.clear(); hdJul.clear()
                if (S.gyeol == "beoseo" || S.gyeol == "heundeul") { S.gyeol = "baro"; eum(EumJong.DORAOM) }
                dwiNeolge = true
                val q = jeomAt(s2)
                onMove(q.first, q.second, 0.0)
                return
            }
        } else {
            majchumSu = 0
        }
        S.yeop += bocok * sin(df * RAD)
        pandan()
        georeumNaagagi()
    }

    /** 2.109.0 방향 맞춤 — 걸어 나간 거리 j 둘레(뒤 15미터·앞 20미터)에서 몸이 향한 쪽(h)과 20도 안으로 맞는 점지도 구간, 가장 가까운 자리 */
    private var majchumSu = 0

    // MARK: 「여기야」 맞춤 (2.504.0, 261217-A123, 이사장님 승인 2026-12-17 16시 1분) — 아이폰과 똑같이 고칠 것
    //   만져서 아는 표시에 닿아 말씀하실 때만 그 표시로 자리를 맞추고, 방향은 그 뒤 고르게 걸으신 세 걸음으로 새로 잡음
    private var yeogiSu = 0
    private var yeogiMutT = 0L
    private var yeogiMut: List<Int> = emptyList()
    private var bangDasi = 0
    private val bangDasiH = ArrayList<Pair<Double, Int>>()
    val yeogiMutneunJung: Boolean get() = georeoJung && yeogiMut.isNotEmpty() && System.currentTimeMillis() - yeogiMutT < 30_000

    /** 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 계신 곳을 여쭌 때, 멀리 옮길지 여쭌 곳 */
    private var jariMutT = 0L
    private var jogakHwagin: Pair<Long, JogakJeom.Got>? = null
    val jariMutneunJung: Boolean get() = georeoJung && System.currentTimeMillis() - jariMutT < 90_000
    private fun yeogiChogihwa() { jariMutT = 0L; jogakHwagin = null; yeogiSu = 0; yeogiMut = emptyList(); bangDasi = 0; bangDasiH.clear() }

    /** z 띄어쓰기를 뺀 말. 이 기능의 말이 아니면 null, 맞으면 (들려 드릴 말, 되물음인가) */
    fun yeogiBatda(z: String): Pair<String, Boolean>? {
        if (!georeoJung) return null
        if (yeogiMutneunJung) {
            val m = yeogiMut
            YeogiYa.beonho(z, m.size)?.let { return yeogiOlmgim(m[it]) }
            if (listOf("아니", "취소", "됐어", "모르").any { z.startsWith(it) }) { yeogiMut = emptyList(); return Pair("맞추지 않았습니다. 자리는 그대로입니다.", false) }
            val im = YeogiYa.mal(z) ?: (if (z.length <= 10) YeogiYa.ireumMal(z) else null)
            if (im != null && im.gal.isNotEmpty()) {
                val l = YeogiYa.hubo(yeogiPyosi().filter { m.contains(it.i) }, yeogiJin(), 1000.0, im)
                if (l.size == 1) return yeogiOlmgim(l[0].i)
            }
        } else yeogiMut = emptyList()
        jogakBatda(z)?.let { return it }
        val im = YeogiYa.mal(z) ?: return null
        return yeogiMatchugi(im)
    }

    // MARK: 조각 점지도 — 계신 곳 이름으로 점지도 가운데부터 (2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음))
    private fun jogakGot(): List<JogakJeom.Got> {
        val g = gil ?: return emptyList()
        if (!g.georeumJwa || nu.isEmpty()) return emptyList()
        val p = pyo.mapIndexed { i, q ->
            JogakJeom.Pyo(i, q.p.ireum, nu[min(q.i, nu.size - 1)], (q.p.garae ?: emptyList()).map { JogakJeom.Garae(it.si, it.gil ?: it.gal) })
        }
        return JogakJeom.gotDeul(p, g.from, g.to, nu[nu.size - 1])
    }

    private fun jogakBatda(z: String): Pair<String, Boolean>? {
        jogakHwagin?.let { h ->
            jogakHwagin = null
            if (System.currentTimeMillis() - h.first < 30_000) MalHagi.hwaginDap(listOf(z))?.let { d ->
                return if (d == HwaginDap.YE) jogakOlmgim(h.second) else Pair("옮기지 않았습니다. 자리는 그대로입니다.", false)
            }
        }
        if (tagiJung != null) return null
        val mut = jariMutneunJung
        val d = JogakJeom.dap(z, jogakGot(), mut) ?: return null
        jariMutT = 0L
        when (d.gal) {
            JogakJeom.Gal.MOREUM -> {
                Girok.namgi("jeom_jogak", mapOf("dap" to "moreum"))
                return Pair("알겠습니다. 지금은 시작점에 계신 것으로 셈하니, 자리 안내가 맞지 않을 수 있습니다. 지팡이로 확인하며 걸으시다가 아는 갈림길이 나오면 그 이름을 말씀해 주십시오.", false)
            }
            JogakJeom.Gal.GEOKKURO -> {
                val g = gil ?: return null
                val c = ctx ?: return null
                Girok.namgi("jeom_jogak", mapOf("dap" to "geokkuro"))
                bulleoGeotgi(c, if (gilRaw.isEmpty()) g.id else gilRaw.replace("|r", ""), !dwit)
                return Pair("거꾸로 걷는 길로 바꿉니다.", false)
            }
            JogakJeom.Gal.EOPSEUM -> {
                val im = jogakGot().filter { it.i >= 0 && it.ireum.endsWith("갈림길") }.take(4).map { it.ireum }
                jariMutT = System.currentTimeMillis()
                return Pair("그 이름은 이 점지도에 없습니다. 이 점지도에 있는 곳은 ${im.joinToString(", ")}입니다. 계신 곳 이름을 말씀해 주십시오.", true)
            }
            JogakJeom.Gal.GOT -> {
                val l = d.got
                if (l.size > 1) {
                    val l3 = l.filter { it.i >= 0 }.take(3)
                    if (l3.size <= 1) return l3.firstOrNull()?.let { jogakOlmgim(it) }
                    yeogiMut = l3.map { it.i }; yeogiMutT = System.currentTimeMillis()
                    return Pair("이 점지도에 ${l3[0].ireum}이 ${l3.size}곳 있습니다. " + l3.mapIndexed { i, x -> "${i + 1}번 ${Jeomjido.bannol(x.s).toInt()}미터 자리." }.joinToString(" ") + " 몇 번입니까?", true)
                }
                val t = l[0]
                // 한참 걸으신 뒤에 멀리 떨어진 이름이 들리면 잘못 들은 말일 수 있어 한 번 여쭘
                if (!mut && S.stepSu >= 30 && abs(t.s - yeogiJin()) > 50) {
                    jogakHwagin = Pair(System.currentTimeMillis(), t)
                    return Pair("지금까지 걸음으로는 ${Jeomjido.bannol(yeogiJin()).toInt()}미터 자리입니다. ${Jeomjido.bannol(t.s).toInt()}미터 자리 ${t.ireum}${Annae.ro(t.ireum)} 옮길까요?", true)
                }
                return jogakOlmgim(t)
            }
        }
    }

    private fun jogakOlmgim(t: JogakJeom.Got): Pair<String, Boolean> {
        val g = gil ?: return Pair("", false)
        val last = nu.lastOrNull() ?: return Pair("", false)
        Girok.namgi("jeom_jogak", mapOf("s" to t.s.toInt(), "jeon" to yeogiJin().toInt(), "su" to S.stepSu, "ireum" to t.ireum.take(16)))
        val modu = "모두 ${Jeomjido.bannol(last).toInt()}미터 점지도입니다. "
        if (t.i == JogakJeom.KKEUT) {
            jariMutT = System.currentTimeMillis()
            return Pair("$modu${t.ireum}${if (Annae.batchim(t.ireum) == 0) "는" else "은"} 이 점지도의 끝입니다. ${g.from.ifEmpty { "시작점" }} 쪽으로 가시려면 거꾸로라고 말씀해 주십시오.", true)
        }
        if (t.i == JogakJeom.SIJAK) {
            if (S.stepSu >= 15) jariDugi(0, 0.0, null)
            return Pair("$modu${t.ireum}에서 시작합니다. ${banghyangMal(0)}그대로 걸으십시오.", false)
        }
        val q = pyo.getOrNull(t.i) ?: return Pair("맞추지 못했습니다.", false)
        val dwi = yeogiOlmgim(t.i).first.removePrefix("${q.p.ireum} 자리로 맞췄습니다. ")
        return Pair("$modu${t.ireum}, ${Jeomjido.bannol(t.s).toInt()}미터 자리로 들어오셨습니다. ${g.to.ifEmpty { "목적지" }}까지 ${Jeomjido.bannol(last - t.s).toInt()}미터입니다. ${banghyangMal(min(q.i, pts.size - 1))}$dwi", false)
    }

    /** 가실 쪽과 거의 반대로 서 계신 듯하면 돌아서시라고(폰 나침반과 그린 분이 향했던 쪽을 견줌 — 위성이 아님) */
    private fun banghyangMal(k: Int): String {
        val n = Wichi.nachimban
        if (n < 0 || pts.isEmpty()) return ""
        val hs = pts.subList(max(0, k - 4), min(pts.size - 1, k + 8) + 1).mapNotNull { p ->
            val h = p.h
            if (h == null || h < 0 || p.m != null) null else if (dwit) h + 180 else h
        }
        return if (JogakJeom.bandae(n, hs)) "지금은 반대쪽을 향하고 계신 것 같습니다. 6시 방향으로 돌아서신 뒤 걸으십시오. " else ""
    }

    private fun yeogiJin(): Double = S.jin ?: (if (idx < nu.size) nu[idx] else 0.0)
    private fun yeogiPyosi(): List<YeogiYa.Pyosi> = pyo.mapIndexed { i, q -> YeogiYa.Pyosi(i, q.p.ireum, nu[min(q.i, nu.size - 1)]) }
    private fun yeogiApdwi(s: Double): String {
        val d = s - yeogiJin()
        return if (abs(d) < bocok) "바로 여기" else "점지도로 ${georeum(abs(d))} ${if (d > 0) "앞" else "뒤"}"
    }

    fun yeogiMatchugi(im: YeogiYa.Mal): Pair<String, Boolean> {
        if (!georeoJung || nu.isEmpty()) return Pair("지금은 점지도를 따라 걷는 중이 아닙니다.", false)
        if (tagiJung != null) return Pair("탈것을 타고 가시는 동안에는 맞추지 않습니다. 내리신 뒤에 말씀해 주십시오.", false)
        val jin = yeogiJin(); val p = yeogiPyosi()
        val l = YeogiYa.hubo(p, jin, max(0, S.stepSu - yeogiSu) * bocok, im)
        Girok.namgi("jeom_yeogi", mapOf("gal" to im.gal, "su" to l.size, "jin" to jin.toInt()))
        if (l.isEmpty()) {
            yeogiMut = emptyList()
            val g = if (im.gal.isEmpty()) null else p.filter { YeogiYa.gallae(it.ireum) == im.gal }.minByOrNull { abs(it.s - jin) }
            if (g != null) return Pair("맞추지 않았습니다. 가장 가까운 ${g.ireum} 표시가 ${yeogiApdwi(g.s)}에 있어 너무 멉니다. 멈추고 주변을 확인하십시오.", false)
            return Pair("둘레에 맞출 표시가 없습니다. 자리는 그대로 두었습니다.", false)
        }
        if (l.size == 1) return yeogiOlmgim(l[0].i)
        val l3 = l.take(3)
        yeogiMutT = System.currentTimeMillis(); yeogiMut = l3.map { it.i }
        return Pair("둘레에 표시가 ${l.size}개 있습니다. " + l3.mapIndexed { i, q -> "${i + 1}번 ${q.ireum}, ${yeogiApdwi(q.s)}." }.joinToString(" ") + " 몇 번입니까?", true)
    }

    private fun yeogiOlmgim(n: Int): Pair<String, Boolean> {
        yeogiMut = emptyList()
        val t = pyo.getOrNull(n) ?: return Pair("맞추지 못했습니다.", false)
        val k = min(t.i, pts.size - 1); val s = nu[min(k, nu.size - 1)]; val jeon = yeogiJin()
        val nm = t.p.ireum
        Girok.namgi("jeom_yeogi_matchum", mapOf("ireum" to nm.take(16), "jeon" to Jeomjido.bannol(jeon * 10) / 10.0, "s" to Jeomjido.bannol(s * 10) / 10.0, "yeop" to Jeomjido.bannol(S.yeop * 10) / 10.0, "su" to S.stepSu - yeogiSu))
        jariDugi(k, s, t)
        if (gil == null || dochakHam) return Pair("", false)
        var m = jigeumPyoMal(t)
        if (t.p.hwaginPilyo && m.isNotEmpty()) m += " 이 표시는 아직 확인이 필요합니다. 지팡이로 먼저 확인하십시오."
        return Pair("$nm 자리로 맞췄습니다. " + (if (m.isEmpty()) daeumMalGil() else m), false)
    }

    /** 자리를 길 위 s 미터(점 k)로 옮김 — t 는 그 자리의 표시(없으면 null) */
    private fun jariDugi(k: Int, s: Double, t: Pyo?) {
        val jeonI = idx
        val nm = t?.p?.ireum ?: ""
        if (!dwiro) {
            for (q in pyo) {
                if (q === t) continue
                if (q.i > k) { if (q.i <= jeonI + 8) { q.said = false; q.near = false; q.said30 = false } }   // 뒤로 옮겼으면 앞의 표시를 다시 알림
                else if (q.i < k || q.i <= jeonI) {
                    if (!q.near && q.p.ireum.contains("건너기 끝")) { geonneolOn = false; geonneolI = -1; S.gidarim = false }
                    q.said = true; q.near = true; q.said30 = true
                }
            }
            for (q in kkeoks) for (c in listOf("a", "b", "c")) {   // 몸으로 이미 지나오신 꺾임은 말하지 않고, 다시 앞이 된 꺾임은 다시 알림
                if (q.i < k) kkeokHan.add("k${q.i}$c") else if (q.i > k) kkeokHan.remove("k${q.i}$c")
            }
            for (z in naksang) if (z.s1 > s) { z.yego = false }
        }
        if (t != null) { t.said = true; t.near = true; t.said30 = true }
        if (nm == "엘리베이터 내림" || nm == "에스컬레이터 내림") { rideTaT = 0L; rideBalSu = 0; rideMeom = false }
        val tt = ttara
        if (tt != null && tt.geonneun) tt.yeogi(s)   // 2.509.0
        else if (tt != null) {   // 아직 걷기 전이면 그 자리에서 새로 세움(그 자리 길 방향을 보고 계신 것으로)
            ttaraSeda(s, if (Seoljeong.bopokJaem) seolBocok else null)
            momGak()?.let { gk -> bangGijun = (gilBang(k, 6.0) ?: 0.0) - gk }
        }
        if ((nu.lastOrNull() ?: 0.0) - s > 32) jeop30 = false
        if ((nu.lastOrNull() ?: 0.0) - s > 20) jeop20 = false
        baro?.saero()
        idx = k; S.jin = s; S.yeop = 0.0; S.gyeolgwa.clear(); hdJul.clear(); majchumSu = 0; S.dallaSu = 0; S.majaSu = 0
        S.kijun = null; S.malKijun = null; dolgiMok = null
        if (S.gyeol == "beoseo" || S.gyeol == "heundeul") S.gyeol = ""
        yeogiSu = S.stepSu
        bangDasiH.clear(); bangDasi = if (dwiro) 0 else 10
        onMove(pts[k].lat, pts[k].lon, 0.0)
    }

    /** 맞춘 뒤 고르게 걸으신 세 걸음으로 방향을 새로 잡음(길과 35도 안일 때만 — 엉뚱한 쪽으로 걸으시면 그대로 두어 벗어남 경고가 나게) */
    private fun bangDasiGeorum() {
        if (bangDasi <= 0) return
        if (gil?.georeumJwa != true || dwiro || bangMoeum.size < 3) { bangDasi = 0; return }
        if (System.currentTimeMillis() < S.dolgiKkaji) { bangDasiH.clear(); return }
        val h = nachimban ?: return
        bangDasi -= 1
        bangDasiH.add(Pair(h - S.dolrim, idx)); if (bangDasiH.size > 3) bangDasiH.removeAt(0)
        if (bangDasiH.size != 3) return
        val gb = gilBang(bangDasiH[0].second, 3.0) ?: return
        val go = YeogiYa.bangGochim(bangDasiH.map { it.first }, gb) ?: return
        val b = bangGijun ?: return
        bangGijun = b + go
        bangDasi = 0; bangDasiH.clear(); S.yeop = 0.0; S.gyeolgwa.clear(); hdJul.clear(); majchumSu = 0
        Girok.namgi("jeom_yeogi_bang", mapOf("go" to Jeomjido.bannol(go * 10) / 10.0))
    }
    private fun majchumChatgi(j: Double, h: Double): Double? {
        val last = nu.lastOrNull() ?: return null
        if (last <= 10) return null
        var best: Double? = null
        var bd = 1e9
        var s = max(2.0, j - 15)
        while (s <= min(last - 3, j + 20)) {
            val a = jeomAt(s - 2); val b = jeomAt(s + 3)
            val bg = Jeomjido.bangwi(a.first, a.second, b.first, b.second)
            if (abs(chai(h, bg)) < 20) {
                val d = abs(s - j) - (if (s > j) 0.5 else 0.0)
                if (d < bd) { bd = d; best = s }
            }
            s += 1.0
        }
        val b = best ?: return null
        return if (abs(b - j) >= 2) b else null
    }

    /** 2.35.0 한 걸음 — 점지도 위를 내 보폭만큼 앞으로(돌아서 걸으면 뒤로). 점지도 거리가 그린 이 걸음으로 셈한 것이므로
     *  남은 걸음은 「그린 이 걸음 × 그린 이 보폭 ÷ 내 보폭」이 됨 */
    private fun georeumNaagagi() {
        val j = S.jin ?: return
        if (!georeumUseon || nu.isEmpty()) return
        val last = nu[nu.size - 1]
        val nj = max(0.0, min(last, j + (if (dwiro) -bocok else bocok)))
        S.jin = nj
        val q = jeomAt(nj)
        val jeon = idx
        onMove(q.first, q.second, 0.0)
        if (dwiro && idx > jeon) idx = jeon
    }

    /** 2.35.0 (261010-A23, 이사장님 승인 2026-10-10) 낙상 주의 겹 감시 — 자봉이 남긴 구간 앞에서 미리, 구간 안에서는 위험한 쪽으로
     *  반 걸음(보폭의 반)만 비켜나도 3초마다 끌 수 없는 경고, 구간을 벗어나면 알림. 한 걸음 안내가 안 될 때는 그렇다고 솔직히 */
    private fun naksangBoda(now: Long) {
        val j = S.jin ?: return
        if (naksang.isEmpty() || munOn || tagiJung != null) return
        for (z in naksang) {
            val momJjok = if (z.jjok == "양쪽") "양쪽" else if (dwiro) (if (z.jjok == "3시") "9시" else "3시") else z.jjok
            val mom = if (momJjok == "양쪽") "양쪽에" else "$momJjok 쪽에"
            if (!dwiro && !z.yego && !z.an && j < z.s0 && z.s0 - j <= max(8.0, bocok * 10)) {
                z.yego = true
                mal("낙상 주의. ${georeum(z.s0 - j)} 앞부터 ${georeum(z.s1 - z.s0)} 동안 $mom 낙상 위험이 있습니다. 천천히 걸으십시오.", MalGeup.GYEONGGO)
                Girok.namgi("jeom_naksang", mapOf("e" to "yego", "s0" to z.s0.toInt(), "s1" to z.s1.toInt(), "jjok" to z.jjok, "jin" to j.toInt()))
            }
            val anIn = j >= z.s0 && j <= z.s1
            if (anIn && !z.an) {
                z.an = true; z.yego = true; z.gyeongT = 0L
                var m = "낙상 주의 구간입니다. $mom 낙상 위험이 있습니다."
                m += if (!georeumSalanna) " 지금은 한 걸음 안내가 되지 않아 정확히 살필 수 없습니다. 지팡이로 살피며 천천히 걸으십시오."
                     else (if (momJjok == "양쪽") " 좌우를" else " $momJjok 쪽을") + " 지팡이로 살피며 걸으십시오. 옆으로 벗어나시는 것은 길눈이 알려 드리지 못합니다."
                mal(m, MalGeup.GYEONGGO)
                Girok.namgi("jeom_naksang", mapOf("e" to "an", "s0" to z.s0.toInt(), "s1" to z.s1.toInt(), "jjok" to z.jjok, "jin" to j.toInt(), "georeum" to georeumSalanna))
            } else if (!anIn && z.an) {
                z.an = false
                mal("낙상 주의 구간을 벗어났습니다.")
                Girok.namgi("jeom_naksang", mapOf("e" to "kkeut", "jin" to j.toInt()))
            }
            if (anIn && georeumSalanna && now - z.gyeongT >= 3000 && now - S.offMalT >= 2000) {
                val y = S.yeop
                val half = bocok * 0.5
                val wiheom = when (z.jjok) { "3시" -> y > half; "9시" -> y < -half; else -> abs(y) > half }
                if (wiheom) {
                    z.gyeongT = now
                    val momOreun = if (dwiro) y < 0 else y > 0
                    val bi = if (momOreun) "3시" else "9시"
                    val dol = if (momOreun) "9시" else "3시"
                    eum(EumJong.BEOSEO); S.sinho = now
                    mal("낙상 주의. $bi 쪽으로 비켜나셨습니다. $dol 방향으로 반 걸음 옮기십시오.", MalGeup.GYEONGGO)
                    Girok.namgi("jeom_naksang", mapOf("e" to "gyeonggo", "yeop" to Jeomjido.bannol(y * 10) / 10.0, "jin" to j.toInt()))
                }
            }
        }
    }

    /** 2.35.0 따라 걷는 동안 10초마다 자리 기록 */
    private fun jariGirok(now: Long) {
        if (now - jariGirokT < 10000) return
        jariGirokT = now
        val mo = if (georeumUseon) "georeum" else if (geoMode) "iego" else if (georeumSalanna) "wiseong+georeum" else "wiseong"
        Girok.namgi("jeom_jari", mapOf("su" to S.stepSu, "jin" to (S.jin ?: -1.0).toInt(), "rest" to max(0.0, (nu.lastOrNull() ?: 0.0) - (S.jin ?: 0.0)).toInt(),
            "yeop" to Jeomjido.bannol(S.yeop * 10) / 10.0, "gyeol" to S.gyeol, "dwi" to dwiro, "mo" to mo, "acc" to acc.toInt(), "idx" to idx) + (ttara?.let { mapOf("pok" to it.pok.toInt(), "bo" to Math.round(it.bopok * 100) / 100.0, "gak" to ttaraGak.toString().trim()) } ?: emptyMap()))
        ttaraGak.setLength(0)
    }

    private fun pandan() {
        val b = bocok
        val a = abs(S.yeop)
        val now = System.currentTimeMillis()
        if (a >= b) {
            if (S.gyeol != "beoseo") {
                S.gyeol = "beoseo"; S.offT = now; S.offMalT = now; beoseoSu += 1
                eum(EumJong.BEOSEO); beoseoMal(true)
                if (gil?.georeumJwa != true) me?.let { makhimNamgigi(it.first, it.second, a) }   // 다음 판(261201) 걸음 좌표는 실제 자리가 아니라 남기지 않음
            }
            S.sinho = now
            return
        }
        if (S.gyeol == "beoseo") {
            if (a > b * 0.45) { S.sinho = now; return }
            S.gyeol = "baro"; eum(EumJong.DORAOM); mal("점지도 위로 돌아오셨습니다."); S.sinho = now
            return
        }
        if (a >= b * 0.5 || (S.gyeol == "heundeul" && a > b * 0.3)) {
            eum(EumJong.BIKYEO)
            if (S.gyeol != "heundeul") { S.gyeol = "heundeul"; mal((if (S.yeop > 0) "3시" else "9시") + " 방향으로 조금 비켜나십니다.") }
            S.sinho = now
            return
        }
        S.gyeol = "baro"; eum(EumJong.JEOMOK); S.sinho = now; S.gamyeon = true
    }

    private fun beoseoMal(cheot: Boolean) {
        if (chaBareum) return   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 차 빠르기로 움직이는 중에는 벗어남 말을 하지 않음(아이폰과 같음)
        val apm = if (cheot) "점지도에서 벗어났습니다. 멈추고 방향을 다시 잡으십시오. " else ""
        val oreun = if (dwiro) S.yeop < 0 else S.yeop > 0   // 2.35.0 돌아서 걸을 때는 몸 기준 좌우가 뒤바뀜
        // 아이폰 2.12.0 돌아갈 방향은 몸이 향한 쪽 기준 — 점지도 방향과 벗어난 거리로 셈(모르면 11시·1시)
        var bangM = if (oreun) "11시 방향" else "1시 방향"
        val seg = S.segBang
        val h = jigeumHead
        if (seg != null && h != null) {
            val mok = if (dwiro) seg + 180 + atan2(S.yeop, 3.0) / RAD else seg + atan2(-S.yeop, 3.0) / RAD
            bangM = sigyeGak(chai(mok, h))
        }
        if (!georeumSalanna) {
            mal(apm + (if (oreun) "3시 방향으로 " else "9시 방향으로 ") + "약 ${max(1, Jeomjido.bannol(abs(S.yeop)).toInt())}미터 벗어났습니다. " + bangM + "으로 돌아가십시오.", MalGeup.GYEONGGO)
            return
        }
        val n = max(1, Jeomjido.bannol(abs(S.yeop) / bocok).toInt())
        // 2.109.0 다섯 걸음 넘게 벗어난 것으로 셈하면 걸음 수를 늘어놓지 않음(걸음 셈이 어긋난 것일 수 있음)
        if (n > 5) {
            mal(apm + (if (oreun) "3시 방향으로 " else "9시 방향으로 ") + "다섯 걸음 넘게 벗어났습니다. 멈추고 " + bangM + "으로 천천히 옮기며 지팡이로 길을 찾으십시오.", MalGeup.GYEONGGO)
            return
        }
        val gm = georeumSu(n)
        mal(apm + (if (oreun) "3시 방향으로 " else "9시 방향으로 ") + gm + " 벗어났습니다. " + bangM + "으로 " + gm + " 옮기십시오.", MalGeup.GYEONGGO)
    }

    /** 자리가 올 때마다(위성이든 걸음이든) — 점지도 선 위에 앉혀 옆 거리와 나아간 거리를 봄 */
    private fun hwaksinGil(g0: Double, ac: Double, rest: Double) {
        val m = me ?: return
        val now = System.currentTimeMillis()
        var g = g0
        var jin = -rest
        var gy: Double? = null
        S.rest = rest
        val an = anchigi(m.first, m.second)
        val s = an.s
        if (s != null) {
            jin = s; g = min(g, an.d); gy = an.y; S.jin = s
            if (S.jinSijak == null) S.jinSijak = s
            // 아이폰 2.12.0 구간 방향은 앞쪽 8미터로(꺾이는 곳에서 끊음), 꺾이는 곳이 2미터 안이면 뒤쪽 8미터로
            var s0 = s
            var s1 = s + 8
            val nk = kkeoks.firstOrNull { it.i < nu.size && nu[it.i] > s }
            if (nk != null) s1 = min(s1, nu[nk.i])
            if (s1 - s < 2) {
                s0 = s - 8; s1 = s
                val pk = kkeoks.lastOrNull { it.i < nu.size && nu[it.i] <= s }
                if (pk != null) s0 = max(s0, nu[pk.i])
                if (s1 - s0 < 1) s0 = s - 2
            }
            val a = jeomAt(s0)
            val b = jeomAt(s1)
            val bg = Jeomjido.bangwi(a.first, a.second, b.first, b.second)
            S.segBang = bg
            val k = S.segKijun
            if (k != null) {
                if (abs(chai(bg, k)) > 30) { S.segKijun = bg; hdJul.clear(); if (S.gyeol != "beoseo") S.yeop = 0.0 }   // 2.35.0 구간이 꺾이면 돌아섬 셈도 새로
            } else {
                S.segKijun = bg
            }
        }
        if (georeumSalanna) {
            if (gy != null && ac > 0 && ac <= 6 && now - S.stepT < 2000) S.yeop = S.yeop * 0.97 + gy * 0.03
            if (!S.gidarim && gy != null && abs(gy) > max(5.0, ac * 1.2)) {
                S.gpsNeomSu += 1
                if (S.gpsNeomSu >= 3) { S.yeop = gy; pandan() }
            } else {
                S.gpsNeomSu = 0
            }
        } else {
            // 걸음 감지·나침반을 못 쓸 때 — 되는 척하지 않고 분명히 알린 뒤, 위성 오차에 맞춘 잣대로
            val j = S.jin
            val j0 = S.jinSijak
            if (!S.pokgiMal && now - S.sijakT > 15000 && j != null && j0 != null && abs(j - j0) >= 8) {
                S.pokgiMal = true
                val kkadak = if (S.jumeoni) "폰이 향한 쪽이 자꾸 바뀌어" else (if (S.stepSu == 0) "걸음 감지를 쓸 수 없어" else (if (nachimban == null) "나침반을 쓸 수 없어" else "걸음 감지가 끊겨"))
                mal("$kkadak 지금은 좌우 한 걸음 벗어남을 알려 드릴 수 없습니다. 걸음 수로만 점지도 위를 나아갑니다. 폰을 가슴 앞에 세워 들어 주시면 한 걸음 안내로 돌아갑니다.", MalGeup.GYEONGGO)   // 2.35.0 솔직하게
                Girok.namgi("jeom_wiseongsem", mapOf("k" to kkadak))
            }
            val beoseo = g > max(8.0, ac * 1.2)
            val heundeul = !beoseo && g > max(5.0, ac * 0.8)
            if (gy != null) S.yeop = (if (gy >= 0) 1.0 else -1.0) * max(g, 0.0)
            if (beoseo && !S.gidarim) {
                S.offSu += 1
                if (S.offSu >= 2) {
                    if (S.gyeol != "beoseo") {
                        S.gyeol = "beoseo"; S.offT = now; S.offMalT = now; beoseoSu += 1
                        eum(EumJong.BEOSEO); beoseoMal(true)
                        makhimNamgigi(m.first, m.second, g)
                    }
                    S.sinho = now
                }
            } else {
                S.offSu = 0
                if (S.gyeol == "beoseo") { S.gyeol = "baro"; eum(EumJong.DORAOM); mal("점지도 위로 돌아오셨습니다."); S.sinho = now; S.kijun = jin }
                if (S.kijun == null) S.kijun = jin
                val k = S.kijun
                if (k != null) {
                    if (jin - k >= 0.8) {
                        S.kijun = jin; S.gamyeon = true; S.sinho = now
                        if (heundeul) {
                            eum(EumJong.BIKYEO)
                            if (S.gyeol != "heundeul") { S.gyeol = "heundeul"; mal((if (S.yeop > 0) "3시" else "9시") + " 방향으로 조금 비켜나십니다.") }
                        } else {
                            eum(EumJong.JEOMOK); S.gyeol = "baro"
                        }
                    } else if (jin < k - 3) {
                        S.kijun = jin
                    }
                }
            }
        }
        // 정한 거리마다 "제대로 가고 있습니다"
        if (S.malKijun == null) S.malKijun = jin
        val mk = S.malKijun
        if (mk != null) {
            if (jin - mk >= HWAKSIN_GAN) {
                S.malKijun = jin
                if (S.gyeol != "beoseo" && rest >= 32 && now - malT >= 4000) {
                    val jm = daeumMal()
                    if (jm != null) {
                        mal("제대로 가고 있습니다. " + (if (jm.isEmpty()) "남은 거리 ${georiMal(rest)}." else jm))
                        S.sinho = now
                    }
                }
            } else if (jin < mk - 5) {
                S.malKijun = jin
            }
        }
    }

    private class Anchim(val s: Double?, val d: Double, val y: Double)

    /** 점지도 선 위에 지금 자리를 앉힘 — s: 처음부터 몇 미터, d: 떨어진 거리, y: 오른쪽이 + 인 옆 거리 */
    private fun anchigi(la: Double, lo: Double): Anchim {
        val r = 6371000.0
        val cs = cos(la * RAD)
        val k0 = max(0, idx - 8)
        val k1 = min(pts.size - 2, idx + 15)
        var best = 1e9
        var s: Double? = null
        var y = 0.0
        if (k0 > k1) return Anchim(null, best, 0.0)
        for (k in k0..k1) {
            val ax = (pts[k].lon - lo) * RAD * cs * r
            val ay = (pts[k].lat - la) * RAD * r
            val bx = (pts[k + 1].lon - lo) * RAD * cs * r
            val by = (pts[k + 1].lat - la) * RAD * r
            val dx = bx - ax
            val dy = by - ay
            val l2 = dx * dx + dy * dy
            var t = if (l2 > 0) -(ax * dx + ay * dy) / l2 else 0.0
            t = max(0.0, min(1.0, t))
            val px = ax + t * dx
            val py = ay + t * dy
            val d = sqrt(px * px + py * py)
            if (d < best) {
                best = d
                s = nu[k] + t * (nu[k + 1] - nu[k])
                val l = if (sqrt(l2) > 0) sqrt(l2) else 1.0
                y = (dx * py - dy * px) / l
            }
        }
        return Anchim(s, best, y)
    }

    /** 처음부터 s미터 되는 점지도 위의 자리 */
    private fun jeomAt(s: Double): Pair<Double, Double> {
        if (nu.isEmpty() || pts.isEmpty()) return Pair(0.0, 0.0)
        val last = nu[nu.size - 1]
        if (s <= 0) return Pair(pts[0].lat, pts[0].lon)
        if (s >= last) return Pair(pts[pts.size - 1].lat, pts[pts.size - 1].lon)
        var lo = 0
        var hi = nu.size - 1
        while (hi - lo > 1) { val mid = (lo + hi) / 2; if (nu[mid] <= s) lo = mid else hi = mid }
        val f = if (nu[hi] - nu[lo] > 0) (s - nu[lo]) / (nu[hi] - nu[lo]) else 0.0
        return Pair(pts[lo].lat + (pts[hi].lat - pts[lo].lat) * f, pts[lo].lon + (pts[hi].lon - pts[lo].lon) * f)
    }

    private fun dolgi(cho: Double) {
        S.dolgiKkaji = System.currentTimeMillis() + (cho * 1000).toLong(); S.yeop = 0.0
        if (S.gyeol == "heundeul") S.gyeol = ""
    }

    private fun dolgiKkeut() { S.dolgiKkaji = 0L; S.yeop = 0.0; S.gyeolgwa.clear() }

    // MARK: 꺾이는 곳(kkeokim.js)

    private fun kkeokChatgi(p: List<JeomJeom>): List<Kkeok> {
        val out = ArrayList<Kkeok>()
        if (p.size < 5) return out
        fun g(a: Int, b: Int): Double = Wichi.geori(p[a].lat, p[a].lon, p[b].lat, p[b].lon)
        fun meol(i: Int, dir: Int): Int {
            var j = i
            var m = 0.0
            while (true) {
                val k = j + dir
                if (k < 0 || k >= p.size) break
                m += g(j, k)
                j = k
                if (m >= 10) break
            }
            return j
        }
        for (i in 2 until p.size - 2) {
            val a = meol(i, -1)
            val b = meol(i, 1)
            if (a == i || b == i) continue
            if (g(a, i) < 6 || g(i, b) < 6) continue
            val b1 = Jeomjido.bangwi(p[a].lat, p[a].lon, p[i].lat, p[i].lon)
            val b2 = Jeomjido.bangwi(p[i].lat, p[i].lon, p[b].lat, p[b].lon)
            val d = (b2 - b1 + 540) % 360 - 180
            if (!d.isFinite() || abs(d) < 35) continue
            val jeon = out.lastOrNull()
            if (jeon != null && g(jeon.i, i) < 12 && jeon.d * d > 0) {
                if (abs(d) > abs(jeon.d)) out[out.size - 1] = Kkeok(i, d, p[i].lat, p[i].lon)
                continue
            }
            out.add(Kkeok(i, d, p[i].lat, p[i].lon))
        }
        // 위성이 흔들린 자국을 모퉁이로 잘못 읽지 않게 — 서른 미터 안에 붙은 꺾임은 한 덩이로, 틀어진 만큼(합)만
        if (out.size < 2) return out
        val res = ArrayList<Kkeok>()
        var mung = arrayListOf(out[0])
        fun mudda(gg: List<Kkeok>) {
            if (gg.size == 1) { res.add(gg[0]); return }
            val hap = gg.sumOf { it.d }
            if (abs(hap) < 35) return
            val j = gg[gg.size / 2]
            res.add(Kkeok(j.i, hap, j.lat, j.lon))
        }
        for (n in 1 until out.size) {
            val jeon = mung[mung.size - 1]
            val now = out[n]
            // 아이폰 2.12.0 같은 쪽으로 꺾인 것끼리만 한 덩이로(왼쪽 뒤 오른쪽처럼 반대로 꺾인 두 모퉁이가 지워지지 않게)
            if (Wichi.geori(jeon.lat, jeon.lon, now.lat, now.lon) < 30 && jeon.d * now.d > 0) mung.add(now) else { mudda(mung); mung = arrayListOf(now) }
        }
        mudda(mung)
        // 15미터 안에서 반대로 살짝 꺾였다 돌아오는 것은 위성이 흔들린 자국으로 보아 뺌
        var n2 = 0
        val gyeol = ArrayList<Kkeok>()
        while (n2 < res.size) {
            if (n2 + 1 < res.size) {
                val a = res[n2]
                val b = res[n2 + 1]
                if (a.d * b.d < 0 && abs(a.d) < 60 && abs(b.d) < 60 && Wichi.geori(a.lat, a.lon, b.lat, b.lon) < 15) { n2 += 2; continue }
            }
            gyeol.add(res[n2]); n2 += 1
        }
        return gyeol
    }

    /** 2.79.0 고칠 곳 15미터 앞에서 한 번 — 끌 수 없는 말 */
    private fun gochilBoda() {
        if (gochilI.isEmpty() || idx >= nu.size) return
        for (i in gochilI) {
            if (i >= nu.size || gochilHan.contains(i) || i < idx - 1) continue
            if (nu[i] - nu[idx] <= 15) {
                gochilHan.add(i)
                mal("곧 이 점지도의 고칠 곳입니다. 아직 확인이 덜 된 자리이니 더 조심하십시오.", MalGeup.GYEONGGO)
                break
            }
        }
    }

    private fun kkeokBoda(la: Double, lo: Double) {
        // 아이폰 2.12.0 위성이 뛰어 모퉁이를 지나쳐도 가까이(오차만큼) 있으면 놓치지 않고 알림
        val yeoyu = max(8.0, acc)
        val dk = kkeoks.firstOrNull { k -> !kkeokHan.contains("k${k.i}b") && (k.i >= idx - 1 || ap(k.i, idx) <= yeoyu) } ?: return
        val mi = Wichi.geori(la, lo, dk.lat, dk.lon)
        val key = "k${dk.i}"
        if (dk.i < idx - 1) {
            kkeokHan.add(key + "a"); kkeokHan.add(key + "c"); kkeokHan.add(key + "b")
            mal("지금 ${sigyeGak(dk.d)}으로 도십시오.")
            watchBang(dk.d)
            dolgi(8.0)
            dolgiMok = DolgiMok(dk.i, null, System.currentTimeMillis()); dolgiGijun()
            return
        }
        val su = bocokSu(mi)
        if (su <= 30 && su > 13 && !kkeokHan.contains(key + "a")) {
            kkeokHan.add(key + "a")
            if (System.currentTimeMillis() - malT >= 3000) mal("직진 ${georeum(mi)} 뒤 ${sigyeGak(dk.d)}으로 꺾습니다.")
        } else if (su <= 11 && mi > 5 && !kkeokHan.contains(key + "c")) {
            kkeokHan.add(key + "c"); kkeokHan.add(key + "a")
            mal("${georeum(mi)} 앞에서 ${sigyeGak(dk.d)}으로 꺾습니다.")
        } else if (mi <= 5 && !kkeokHan.contains(key + "b")) {
            kkeokHan.add(key + "b")
            if (jariHeurim) {   // 2.509.0 (261219) 자리에 자신이 없을 때 「지금 도십시오」는 차도로 이끌 수 있음 — 모퉁이를 손수 찾으시게
                mal("이 둘레에서 ${sigyeGak(dk.d)}으로 꺾습니다. 지팡이로 꺾이는 곳을 찾으신 뒤에 도십시오.")
                return
            }
            mal("지금 ${sigyeGak(dk.d)}으로 도십시오.")
            watchBang(dk.d)
            dolgi(8.0)
            dolgiMok = DolgiMok(dk.i, null, System.currentTimeMillis()); dolgiGijun()
        }
    }

    /** 2.5.0 워치 방향 진동 — 2.7.0 아이폰 2.38.0과 같이 폰과 워치에 같은 무늬(Jindong.banghyang: 2~5시 오른쪽, 7~10시 왼쪽, 6시 길게) */
    private fun watchBang(d: Double) {
        Jindong.banghyang(sigyeSu(d))
    }

    /** 2.5.0 (아이폰 2.36.0, 대표님 승인) 손목 가리키기 — 가야 할 쪽(돌아야 할 때는 돌 쪽, 아니면 앞 6미터)을 워치에
     *  5도 넘게 바뀌거나 10초가 지나면 다시 보냄 */
    private fun garikiAllim(now: Long) {
        val b = dolgiMok?.bang ?: gilBang(idx, 6.0) ?: return
        val o = garikiBonaen
        if (o != null && abs(chai(b, o)) < 5 && now - garikiT < 10000) return
        garikiBonaen = b; garikiT = now
        WatchLink.garikiBonae(b)
    }

    /** 2.5.0 가리키기 방향 맞추기 — 지금 몸이 향한 방향(따라 걷는 중일 때만) */
    val momBang: Double? get() = if (gil != null) jigeumHead else null

    /** 2.5.0 (아이폰 2.35.0, 대표님 승인) 워치가 팔 흔들림으로 센 걸음 누계 — 폰이 4초 넘게 걸음을 못 셀 때만, 한 번에 열 걸음까지 */
    fun watchGeoreum(n: Int) {
        if (gil == null) { watchN0 = null; return }
        val n0 = watchN0
        watchN0 = n
        if (n0 == null || n <= n0) return
        if (System.currentTimeMillis() - ponGeoreumT <= 4000) return
        repeat(min(n - n0, 10)) {
            if (S.gidarim) { S.gidarimSu += 1; if (S.gidarimSu >= 3) S.gidarim = false }
            georeum()
        }
        Girok.namgi("jeom_watch_georeum", mapOf("n" to n - n0))
    }

    private fun kkeokGakkai(mi: Int): Boolean = kkeoks.any { abs(ap(min(it.i, mi), max(it.i, mi))) <= 15 }

    // MARK: 출발 방향·돈 뒤 방향 확인(현장영상해설 말법)

    private fun gilBang(from: Int, m: Double): Double? {
        var s = 0.0
        var k = from
        while (k < pts.size - 1 && s < m) {
            s += Wichi.geori(pts[k].lat, pts[k].lon, pts[k + 1].lat, pts[k + 1].lon)
            k += 1
        }
        return if (k > from) Jeomjido.bangwi(pts[from].lat, pts[from].lon, pts[k].lat, pts[k].lon) else null
    }

    private val jigeumHead: Double?
        get() {
            val n = nachimban
            if (n != null) return (n - S.dolrim + 720) % 360   // 폰을 돌려 넣으신 만큼 바로잡음
            if (gil != null) return null   // 2.109.0 점지도를 따라 걷는 동안에는 위성이 잰 걷는 쪽을 쓰지 않음
            val w = Wichi.jigeum
            if (w != null && w.banghyang >= 0 && w.sokdo > 0.3) return w.banghyang
            return null
        }

    /** 아이폰 2.32.0 도시라고 말씀드린 순간의 몸 돈 각도를 기준으로 잡음 */
    private fun dolgiGijun() {
        dolgiDg0 = if (momSseum && MomSensor.dollyeo) MomSensor.nujeokDol else null
        dolgiWant = null
        bandaeMal = false
    }

    private fun bangHwagin() {
        val hh = jigeumHead
        val now = System.currentTimeMillis()
        if (!cheotBang) {
            if (now - sijakT < 5000) return   // 첫 안전 경고가 끝난 뒤에
            cheotBang = true
            val gb = gilBang(idx, 6.0) ?: return
            if (hh == null) { mal(daeumMalGil()); return }
            val df = chai(gb, hh)
            if (abs(df) > 25) {
                mal("지금 몸을 ${sigyeGak(df)}으로 돌리십시오.")
                dolgi(8.0)
                dolgiMok = DolgiMok(null, gb, now); dolgiGijun()
            } else {
                mal("12시 방향 맞습니다. " + daeumMalGil())
            }
            return
        }
        val dm = dolgiMok ?: return
        if (now - dm.t > 20000) { dolgiMok = null; return }
        val dk = dm.k
        if (dm.bang == null && dk != null) {
            val b = gilBang(dk, 6.0)
            if (b == null) { dolgiMok = null; return }
            dm.bang = b
        }
        val mok = dm.bang ?: return
        // 아이폰 2.32.0 몸 센서 — 도셔야 할 쪽과 반대로 크게 도시면 곧바로 알려 드림(자이로로 잰 돈 각도)
        val d0 = dolgiDg0
        if (hh != null && momSseum && MomSensor.dollyeo && d0 != null && !bandaeMal) {
            if (dolgiWant == null) dolgiWant = chai(mok, hh)
            val w = dolgiWant
            if (w != null && abs(w) >= 45) {
                val dd = MomSensor.nujeokDol - d0
                if (dd * w < 0 && abs(dd) >= 45) {
                    bandaeMal = true
                    mal("반대쪽으로 도셨습니다. 몸을 ${sigyeGak(chai(mok, hh))}으로 돌리십시오.")
                    Girok.namgi("jeom_bandae", mapOf("dd" to dd.toInt(), "w" to w.toInt()))
                }
            }
        }
        if (hh != null) {
            if (now - dm.t > 1500 && abs(chai(mok, hh)) <= 25) {
                dolgiMok = null
                dolgiKkeut()
                mal("12시 방향 맞습니다. " + daeumMalGil())
            }
        } else if (dk != null && idx > dk && ap(dk, idx) >= 4) {
            dolgiMok = null
            mal("직진입니다. " + daeumMalGil())
        }
    }

    /** 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 역 안 표시 자리마다 그때 들리는 비콘(번호·세기)을 기록 — 협회 비콘 기준점 지도 자료(안내에는 쓰지 않음) */
    private fun biconNamgi(ireum: String) {
        val now = System.currentTimeMillis()
        if (now - biconT < 2000) return
        biconT = now
        val b = GnBicon.jigeum() ?: return
        Girok.namgi("jeom_bicon", mapOf("gil" to gilRaw.take(40), "pyo" to ireum.take(30), "jin" to (S.jin ?: 0.0).toInt(), "b" to b.toString().take(600)))
    }

    /** 다음 판(261201) 역 안 자리 이름 — 자봉 이름에 호선이 빠졌으면 붙임(「약수역 5번 출구」 → 「3호선 약수역 5번 출구」) */
    private fun yeokApMal(y: JeomYeok, ir: String): String {
        val n = ir.trim()
        if (y.hoseon.isEmpty() || n.contains(y.hoseon) || !n.startsWith(y.ireum)) return n
        return "${y.hoseon} $n"
    }

    // MARK: 표시

    private fun ilMal(nm: String): String {
        // 2.76.0 (261025-A64, 이사장님 승인 2026-10-25, 아이폰 2.109.0과 같음) 자봉의 새 표시 굽은 길
        if (nm.contains("굽은 길 시작")) return gubeunSi(nm) + "천천히 굽은 길입니다"
        if (nm.contains("꺾임") || nm.contains("끝")) return ""
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉 2.500.0 새 표시
        if (nm == "막다른 길") return "막다른 길입니다"
        if (nm.endsWith("방향으로 유턴")) return "${jjok(nm)} 방향으로 유턴합니다"
        if (nm == "유턴") return "유턴합니다"
        if (nm == "점자블록 갈림") return "갈림길입니다"
        if (nm.startsWith("승강장 문 ")) return ""          // 문 번호는 그 자리에 와서만(스무 걸음마다 미리 말하면 시끄러움)
        if (nm == "엘리베이터 탐") return "엘리베이터 타는 곳입니다"
        if (nm == "엘리베이터 내림" || nm == "에스컬레이터 내림") return ""   // 내리는 곳은 타신 뒤 그 자리에서
        if (nm == "에스컬레이터 올라감") return "올라가는 에스컬레이터입니다"
        if (nm == "에스컬레이터 내려감") return "내려가는 에스컬레이터입니다"
        if (CHEUNG.matches(nm)) return ""                       // 지하 1층 등은 그 자리에서
        if (nm == "지하철 개찰구") return "개찰구입니다"
        if (nm == "기둥") return "기둥이 있습니다"
        if (nm.contains("신호등 없는 횡단보도")) return "신호등 없는 건널목입니다"
        if (nm.contains("횡단보도") || nm.contains("건널목")) return "건널목입니다"
        if (nm.contains("계단")) return "계단입니다"
        if (nm.contains("오름턱")) return "올라서는 턱입니다"
        if (nm.contains("내림턱")) return "내려서는 턱입니다"
        if (nm == "오르막") return "오르막입니다"
        if (nm == "내리막") return "내리막입니다"
        if (nm.contains("점자블록 끊김")) return "점자블록이 끊깁니다"
        if (nm.contains("점자블록 있음")) return "점자블록이 있습니다"
        if (nm.contains("점자블록 다시 이어짐")) return "점자블록이 다시 이어집니다"
        if (nm.contains("조심할 곳")) return "조심할 곳입니다"
        // 2.504.0 (이사장님 승인 2026-12-09 「1」) 자봉 새 표시 읽기
        if (nm == "음향신호기 있는 곳") return "음향신호기가 있는 곳입니다"
        if (nm == "차 드나드는 곳") return "차가 드나드는 곳입니다"
        if (nm == "볼라드") return "차 막는 기둥, 볼라드가 있습니다"
        if (nm == "지하철 출입구") return "지하철 출입구입니다"
        if (nm == "쉴 곳") return "쉴 곳이 있습니다"
        // 2.35.0 자봉 새 표시 — 길 폭과 되돌아가는 곳
        if (nm == "길 폭 좁음") return "길 폭이 좁아집니다"
        if (nm == "길 폭 보통") return "길 폭이 보통이 됩니다"
        if (nm == "길 폭 넓음") return "길 폭이 넓어집니다"
        if (nm == "되돌아가는 곳") return "뒤로 돌아서는 곳입니다"   // 2.95.0 (261121-A83, 이사장님 승인 2026-11-21 「1」, 아이폰 2.130.0과 같음)
        return nm + "입니다"
    }

    /** 2.21.0 꺾임 표시 이름 → 시계 방향(새 이름 「3시 방향으로 꺾임」과 옛 이름 「오른쪽으로 꺾임」 모두 읽음) */
    private fun jjok(nm: String): String = Regex("(1[0-2]|[1-9])시").find(nm)?.value
        ?: if (nm.contains("오른") || nm.contains("우회전")) "3시" else "9시"

    private fun gyedanKan(p: Pyo): String {
        val c = p.p.cnt ?: 0
        if (c > 0 && p.p.ireum.contains("굽은 길 시작")) return " ${georeum(c * (gil?.stride ?: bocok))} 이어집니다."   // 2.505.0 그린 이 걸음이 아니라 걷는 분 걸음으로
        return if (c > 0 && p.p.ireum.contains("계단")) " ${c}칸입니다." else ""
    }

    /** 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 계단 하나를 말로 — 오르내림·칸 수·이어진 계단 묶음·짧은 계단.
     *  오르내림을 모르면 모른다고 솔직히 말하고 지팡이로 확인하시게 함 */
    private fun gyedanSeol(p: Pyo): String {
        val nm = p.p.ireum
        val up = when {
            nm.contains("올라가는") || p.p.up == "오르막" -> "올라가는 "
            nm.contains("내려가는") || p.p.up == "내리막" -> "내려가는 "
            else -> ""
        }
        val moreum = if (up.isEmpty()) " 오르는지 내리는지 모릅니다. 지팡이로 확인하십시오." else ""
        val c = p.p.cnt ?: 0
        val mk = p.p.mukeum
        return when {
            p.p.jjalbeun && c > 0 -> "${c}칸 ${up}계단입니다.$moreum"
            mk != null && mk.size >= 2 -> "${up}계단이 ${goyu(mk.size) ?: mk.size} 번 이어집니다. " + mk.joinToString(", 쉼터, ") { "${it}칸" } + ".$moreum"
            c > 0 -> "${up}계단입니다. ${c}칸입니다.$moreum"
            else -> "${up}계단입니다.$moreum"
        }
    }

    /** 다음 판(261201) 자봉 역 안 층 표시(지하 1층·지상 2층) */
    private val CHEUNG = Regex("^(지하|지상) [0-9]+층$")

    /** 다음 판(261201) 표시 이름이 계단(끝이 아닌 것)인가 */
    private fun gyedanIn(nm: String): Boolean = nm.contains("계단") && !nm.contains("끝")

    /** 다음 판(261201) 역 안 길에서 타실 문 — 도착 이름(to)에 문 번호가 든 마지막 승강장 문 표시(되돌아가기면 없음) */
    private fun tasilMun(): Pyo? {
        val to = gil?.to ?: return null
        val l = pyo.filter { it.p.ireum.startsWith("승강장 문 ") }.maxByOrNull { it.i } ?: return null
        val b = l.p.ireum.removePrefix("승강장 문 ").trim()
        return if (b.isNotEmpty() && to.contains(b)) l else null
    }

    /** 다음 판(261201) 계단·에스컬레이터·엘리베이터 끝에서 타실 문이 서른 미터 안이면 — 「3시 방향으로 꺾어 다섯 걸음 가시면 승강장 문 4-2에서 승차합니다」 */
    private fun munIeumMal(p: Pyo): String? {
        val t = tasilMun() ?: return null
        if (t.i <= p.i) return null
        val a = ap(p.i, t.i)
        if (a > 30) return null
        val kk = pyo.firstOrNull { it.i > p.i && it.i < t.i && it.p.ireum.contains("꺾임") }
        val b = t.p.ireum.removePrefix("승강장 문 ").trim()
        return (if (kk != null) "${jjok(kk.p.ireum)} 방향으로 꺾어 " else "") + "${georeum(a)} 가시면 승강장 문 ${b}에서 승차합니다."
    }

    /** 다음 판(261201) 유턴 뒤 — 다음 표시까지 걸음과 그곳 이름(예순 미터 안) */
    private fun daeumGotMal(p: Pyo): String? {
        for (q in pyo.sortedBy { it.i }) {
            if (q.i <= p.i || q === p) continue
            val nm = q.p.ireum
            val a = ap(p.i, q.i)
            if (a > 60) return null
            val ir = when {
                nm.startsWith("승강장 문 ") -> "${nm}입니다"
                nm.contains("꺾임") -> "${jjok(nm)} 방향으로 꺾습니다"
                gyedanIn(nm) -> gyedanSeol(q).substringBefore(".")
                else -> ilMal(nm)
            }
            if (ir.isEmpty()) continue
            val g = georeum(a)
            return (if (g.startsWith("약")) g else "약 $g") + " 가시면 ${ir}."
        }
        return null
    }

    /** 2.76.0 굽은 길 표시 이름의 방향 — 「3시 방향으로 굽은 길 시작」 → 「3시 방향으로 」, 방향이 없으면 빈 말 */
    private fun gubeunSi(nm: String): String = Regex("(1[0-2]|[1-9])시").find(nm)?.value?.let { "$it 방향으로 " } ?: ""

    /** 다음 판(자봉 5단계) 빠르기(1초에 걸음) → 보폭, 세 번 잰 점 사이를 이음(협회 서버 jeom_olligi 0.6.0 과 같은 셈) */
    private fun bopokBbareugi(d: List<DoubleArray>, cad: Double, gibon: Double): Double {
        val s = d.filter { it.size == 2 }.sortedBy { it[0] }
        if (s.size < 2 || cad <= 0) return gibon
        if (cad <= s[0][0]) return s[0][1]
        if (cad >= s[s.size - 1][0]) return s[s.size - 1][1]
        for (i in 0 until s.size - 1) if (cad >= s[i][0] && cad <= s[i + 1][0]) {
            val p = s[i + 1][0] - s[i][0]
            return s[i][1] + (if (p > 0) (cad - s[i][0]) / p else 0.0) * (s[i + 1][1] - s[i][1])
        }
        return gibon
    }

    private fun yego(p: Pyo, ahead: Double, seoreun: Boolean): String {
        if (p.p.kind == "malgil") return ""   // 다음 판(자봉 5단계) 그린 이의 말은 그 자리에 와서만
        val nm = p.p.ireum
        val apm = if (seoreun) "직진 ${georeum(ahead)} 뒤 " else (if (ahead < 3) "바로 앞 " else "${georeum(ahead)} 앞 ")
        if (nm.contains("꺾임")) {
            if (kkeokGakkai(p.i)) return ""
            return if (seoreun) "직진 ${georeum(ahead)} 뒤 ${jjok(nm)} 방향으로 꺾습니다." else "${georeum(ahead)} 앞에서 ${jjok(nm)} 방향으로 꺾습니다."
        }
        if (nm.contains("끝")) return ""
        val m = ilMal(nm)
        if (m.isEmpty()) return ""
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 계단은 오르내림·칸 수·묶음까지(바로 앞일 때만 길게, 서른 걸음 앞은 짧게)
        var t = if (gyedanIn(nm)) apm + (if (seoreun) gyedanSeol(p).substringBefore(".") + "." else gyedanSeol(p)) else apm + m + "." + gyedanKan(p)
        val h = p.p.mal
        if (!h.isNullOrEmpty() && !seoreun && mokSoriBangsik(p) != 2) t += " " + h   // 다음 판(261201) 그린 분 목소리만 고르셨으면 글 말은 뺌
        return t
    }

    /** 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 그린 분이 남긴 말 듣는 법 — 0 둘 다(처음값), 1 길눈 목소리만, 2 그린 분 목소리만(목소리가 없는 표시는 글로) */
    private fun mokSoriBangsik(p: Pyo): Int {
        val c = ctx
        if (c != null && !TomakDeutgi.kyeojim(c)) return 1   // 목소리 토막 듣기를 끄셨으면 길눈 목소리만
        val b = JeomSeol.mokSoriBangsik
        return if (b == 2 && p.p.sori == null) 0 else b
    }

    private fun jigeumPyoMal(p: Pyo): String {
        if (p.p.kind == "malgil") return "그린 분이 남긴 말입니다. " + (p.p.mal ?: "")   // 다음 판(자봉 5단계)
        val nm = p.p.ireum
        if (nm.contains("꺾임")) {
            if (kkeokGakkai(p.i)) return ""
            dolgi(8.0)
            return "지금 ${jjok(nm)} 방향으로 도십시오."
        }
        // 2.76.0 굽은 길 — 꺾지 않고 길을 따라 조금씩 돎
        if (nm.contains("굽은 길 시작")) {
            val c = p.p.cnt ?: 0
            return "여기서부터 ${gubeunSi(nm)}천천히 굽습니다." + (if (c > 0) " ${georeum(c * (gil?.stride ?: bocok))}입니다." else "") + " 길을 따라 조금씩 도십시오."
        }
        if (nm == "굽은 길 끝") return "굽은 길이 끝납니다. " + daeumMalGil()
        if (nm.contains("건너기 끝") || nm.contains("횡단보도 끝") || nm.contains("건널목 끝")) {
            if (!geonneolOn) return ""
            geonneolOn = false; geonneolI = -1; S.gidarim = false
            return "다 건넜습니다. " + daeumMalGil()
        }
        if (nm.contains("계단 끝")) return "계단 끝입니다. " + (munIeumMal(p) ?: daeumMalGil())   // 다음 판(261201) 끝 바로 뒤 타실 문
        if (nm == "되돌아가는 곳") { dolgi(8.0); return "지금 뒤로 돌아서십시오. " + daeumMalGil() }   // 2.35.0
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉 2.500.0 새 표시 — 그 자리에서
        if (nm == "막다른 길") {
            dolgi(8.0)
            mal("여기는 막다른 길입니다. 앞으로 길이 없습니다. 멈추십시오. " + daeumMalGil(), MalGeup.GYEONGGO)   // 끌 수 없는 경고
            return ""
        }
        if (nm.endsWith("유턴")) {
            dolgi(8.0)
            val ap0 = if (nm == "유턴") "지금 뒤로 돌아 유턴하십시오." else "지금 ${jjok(nm)} 방향으로 유턴하십시오."
            return ap0 + " " + (daeumGotMal(p) ?: daeumMalGil())
        }
        if (nm == "점자블록 갈림") {
            val ga = p.p.garae
            // 2.516.18 넷째 과제 갈래길 가(이사장님 12-31 00시 09분 「1」, 두 폰 같음) — 가실 쪽부터 짧게, 나머지 갈래는 「갈림길 설명해 줘」라고 물으실 때만
            return if (ga.isNullOrEmpty()) "점자블록 갈림길입니다. " + daeumMalGil() else "${Jeomjido.bannol(nu[min(p.i, nu.size - 1)]).toInt()}미터 자리 갈림길입니다. " + gasilJjokMal(ga, p.i)
        }
        if (nm.startsWith("승강장 문 ")) {
            val b = nm.removePrefix("승강장 문 ").trim()
            val t = tasilMun()
            var m = when {
                t == null -> "승강장 문 ${b}입니다."
                t === p -> "여기가 타실 승강장 문 ${b}입니다."
                t.i > p.i -> {
                    val n = pyo.count { it.i > p.i && it.i <= t.i && it.p.ireum.startsWith("승강장 문 ") }
                    "승강장 문 ${b}. ${goyu(n) ?: n} 문 더 가시면 ${t.p.ireum.removePrefix("승강장 문 ").trim()}입니다."
                }
                else -> "승강장 문 ${b}입니다."
            }
            val bang = p.p.bangmyeon
            if (!bang.isNullOrEmpty() && !bangMalHam) { bangMalHam = true; m += " $bang." }
            return m
        }
        if (nm == "엘리베이터 탐") {
            rideTaT = System.currentTimeMillis(); rideBalSu = 0; rideMeom = false
            val cheung = pyo.sortedBy { it.i }.filter { it.i >= p.i }.take(4).firstOrNull { CHEUNG.matches(it.p.ireum) }?.p?.ireum
            return "엘리베이터 타는 곳입니다." + (if (cheung != null) " 타신 뒤 ${cheung}에서 내리십시오." else "") + " 내리셔서 걸으시면 다시 안내합니다."
        }
        if (nm == "엘리베이터 내림") return "엘리베이터에서 내리셨습니다. " + (munIeumMal(p) ?: daeumMalGil())
        if (nm == "에스컬레이터 올라감" || nm == "에스컬레이터 내려감") {
            rideTaT = System.currentTimeMillis(); rideBalSu = 0; rideMeom = false
            return "지금 ${if (nm.endsWith("올라감")) "올라가는" else "내려가는"} 에스컬레이터입니다. 손잡이를 잡으십시오. 내리셔서 걸으시면 다시 안내합니다."
        }
        if (nm == "에스컬레이터 내림") return "에스컬레이터 끝입니다. " + (munIeumMal(p) ?: daeumMalGil())
        if (nm == "지하철 개찰구") return "지금 개찰구입니다."
        if (nm == "기둥") return "지금 기둥이 있습니다. 지팡이로 확인하십시오."
        if (nm == "길 폭 좁음") return "여기부터 길 폭이 좁습니다."
        if (nm == "길 폭 보통") return "여기부터 길 폭이 보통입니다."
        if (nm == "길 폭 넓음") return "여기부터 길 폭이 넓습니다."
        if (nm.contains("횡단보도") || nm.contains("건널목")) {
            var kkeut: Pyo? = null
            for (q in pyo) {
                val n2 = q.p.ireum
                if (!(n2.contains("건너기 끝") || n2.contains("횡단보도 끝") || n2.contains("건널목 끝"))) continue
                val kk = kkeut
                if (q.i > p.i && ap(p.i, q.i) <= 60 && (kk == null || q.i < kk.i)) kkeut = q
            }
            val kt = kkeut
            val gil2 = if (kt != null) ap(p.i, kt.i) else (p.p.dist ?: 0.0)
            var bangM = ""
            val h = jigeumHead
            val la = p.p.lat
            val lo = p.p.lon
            if (kt != null && h != null && la != null && lo != null) {
                val kla = kt.p.lat
                val klo = kt.p.lon
                if (kla != null && klo != null) bangM = sigyeGak(chai(Jeomjido.bangwi(la, lo, kla, klo), h)) + "으로 "
            }
            S.gidarim = true; S.gidarimSu = 0
            geonneolOn = true
            if (kt == null) { geonneolI = p.i; geonneolLen = if (gil2 > 0) gil2 else 12.0 }
            val jeol = if (nm.contains("신호등 없는")) "신호등 없는 건널목입니다. 멈추십시오. 차 소리를 잘 들으십시오. "
                else "건널목입니다. 멈추십시오. 신호등 상황을 확인하십시오. 길눈은 신호 색을 알지 못합니다. "
            val dwi = if (gil2 > 0) "건널목은 $bangM${georeum(gil2)}입니다." else "다 건너시면 알려 드립니다."
            mal(jeol + dwi, MalGeup.GYEONGGO)   // 건널목은 끌 수 없는 경고로
            return ""
        }
        if (nm.contains("계단")) return "지금 " + gyedanSeol(p)   // 다음 판(261201) 오르내림·칸 수·묶음·짧은 계단
        if (nm.contains("오름턱")) return "지금 올라서는 턱입니다."
        if (nm.contains("내림턱")) return "지금 내려서는 턱입니다."
        if (nm == "오르막") return "여기서부터 오르막입니다."
        if (nm == "내리막") return "여기서부터 내리막입니다. 천천히 가십시오."
        if (nm.contains("점자블록 끊김")) return "여기서 점자블록이 끊깁니다. 지팡이로 길을 확인하며 가십시오."
        if (nm.contains("점자블록 있음")) return "여기서부터 점자블록이 있습니다. 발밑으로 따라가셔도 됩니다."
        if (nm.contains("점자블록 다시 이어짐")) return "여기서 점자블록이 다시 이어집니다."
        if (nm.contains("조심할 곳")) return "지금 조심할 곳입니다. 천천히 가십시오."
        // 2.504.0 (이사장님 승인 2026-12-09 「1」) 자봉 새 표시 읽기
        if (nm == "음향신호기 있는 곳") return "지금 음향신호기가 있는 곳입니다. 신호기 울려 줘라고 말씀하시면 울립니다."
        if (nm == "차 드나드는 곳") return "지금 차가 드나드는 곳입니다. 멈추고 차 소리를 들으신 뒤 건너십시오."
        if (nm == "볼라드") return "지금 차 막는 기둥, 볼라드가 있습니다. 지팡이로 확인하며 지나가십시오."
        if (nm == "지하철 출입구") return "지금 지하철 출입구입니다."
        if (nm == "화장실") return "지금 화장실이 있는 곳입니다."
        if (nm == "쉴 곳") return "지금 쉴 곳이 있는 곳입니다."
        if (nm.contains("꺾임")) return "지금 ${jjok(nm)} 방향으로 꺾으십시오."
        val h = p.p.mal ?: ""
        return "지금 ${nm}입니다." + (if (h.isEmpty()) "" else " $h")
    }

    // MARK: 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것 구간

    /** 표시 짝(탐·내림)으로, 없으면 자봉이 탈것 이름(m)을 단 점이 이어진 곳으로 구간을 찾음 */
    private fun tagiChatgi(): List<Tagi> {
        val out = ArrayList<Tagi>()
        for (kind in listOf("지하철", "버스")) {
            val sseun = HashSet<Int>()
            for ((a, t) in pyo.withIndex()) {
                if (!t.p.ireum.contains("$kind 탐")) continue
                var e: Int? = null
                for ((b, q) in pyo.withIndex()) {
                    if (b == a || sseun.contains(b) || q.i < t.i || !q.p.ireum.contains("$kind 내림")) continue
                    val ee = e
                    if (ee == null || q.i < pyo[ee].i) e = b
                }
                val eb = e ?: continue
                sseun.add(eb)
                val n = pyo[eb]
                // 다음 판(261201) 걸음 좌표 길은 내릴 곳을 원래 위성 자리로(차를 탈 때만 위성을 씀)
                val jw = gil?.georeumJwa == true || pts.firstOrNull()?.let { it.wonLat != 0.0 } == true
                val nla = if (jw) (n.p.wonLat ?: pts[n.i].wonLat) else (n.p.lat ?: pts[n.i].lat)
                val nlo = if (jw) (n.p.wonLon ?: pts[n.i].wonLon) else (n.p.lon ?: pts[n.i].lon)
                out.add(Tagi(t.i, n.i, kind, (n.p.mal ?: "").trim(), nla, nlo))
            }
        }
        // 표시 짝이 없는 탈것 점 — 이어진 동안을 한 구간으로(에스컬레이터는 짧아 그대로 걸음 안내)
        var k = 0
        while (k < pts.size) {
            val m = pts[k].m ?: ""
            if (m != "지하철" && m != "버스") { k += 1; continue }
            var e = k
            while (e + 1 < pts.size && (pts[e + 1].m ?: "") == m) e += 1
            val i0 = max(0, k - 1)
            val i1 = min(pts.size - 1, e + 1)
            val jw = pts[i1].wonLat != 0.0   // 다음 판(261201) 걸음 좌표 길은 원래 위성 자리로
            if (i1 > i0 && out.none { i0 <= it.i1 && i1 >= it.i0 }) out.add(Tagi(i0, i1, m, "", if (jw) pts[i1].wonLat else pts[i1].lat, if (jw) pts[i1].wonLon else pts[i1].lon))
            k = e + 1
        }
        return out.sortedBy { it.i0 }
    }

    private fun tagiGeori(m: Double): String =
        if (m >= 1000) String.format(Locale.US, "%.1f킬로미터", m / 1000) else "${max(1, Jeomjido.bannol(m).toInt())}미터"

    private fun tagiSijak(t: Tagi) {
        tagiHan.add(t.i0)
        tagiJung = t
        // 구간 안의 표시는 걸음 안내로 말하지 않음(내림 표시까지)
        val a0 = min(t.i0, idx)
        for (q in pyo) if (q.i <= t.i1 && q.i >= a0) { q.said = true; q.near = true; q.said30 = true }
        S.gyeol = ""; S.yeop = 0.0; S.gidarim = false; S.offSu = 0; S.gpsNeomSu = 0
        geonneolOn = false; geonneolI = -1; geoMode = false; offSu = 0
        dolgiKkeut()
        // 다음 판(261201) 걸음 좌표 길은 타고 가는 구간 걸음이 없으므로 거리를 원래 위성 자리로 어림
        val q0 = pts[min(t.i0, pts.size - 1)]
        val tg = if (q0.wonLat != 0.0 && t.lat != 0.0) Wichi.geori(q0.wonLat, q0.wonLon, t.lat, t.lon) else ap(t.i0, t.i1)
        val naerim = if (t.naerimMal.isEmpty()) "여기서 약 ${tagiGeori(tg)} 떨어진 ${t.kind} 내림 자리" else t.naerimMal
        sangMal = "${t.kind} 타고 가는 중."
        mal("${t.kind} 타는 곳입니다. 타신 뒤 내리실 곳은 ${naerim}입니다. 타고 가시는 동안은 걸음 안내를 쉽니다. 내리실 곳에 다가가시면 다시 안내합니다.")
        Girok.namgi("jeom_tagi_sijak", mapOf("kind" to t.kind, "m" to ap(t.i0, t.i1).toInt()))
        byeonhwa?.invoke()
    }

    /** 내리실 곳에 닿았거나 「내렸습니다」 — 내림 자리부터 다시 걸음 안내 */
    private fun tagiKkeut() {
        val t = tagiJung ?: return
        tagiJung = null
        idx = t.i1
        firstFix = false
        dwiNeolge = true
        lastT = 0L; spd = 0.0; offSu = 0
        geoMode = false
        val now = System.currentTimeMillis()
        wiseongTtae = now; jariTtae = now; tikT = now
        S.gyeol = ""; S.yeop = 0.0; S.jin = null; S.jinSijak = null; S.kijun = null; S.malKijun = null
        S.segKijun = null; S.offSu = 0; S.gpsNeomSu = 0; S.sinho = now; S.wdMal = now
        for (q in pyo) if (q.i <= t.i1) { q.said = true; q.near = true; q.said30 = true }
        mal("${t.kind}에서 내리실 곳입니다. 여기서부터 다시 걸음으로 안내합니다. " + daeumMalGil())
        Girok.namgi("jeom_tagi_kkeut", mapOf("kind" to t.kind))
        // 다음 판(261201) 걸음 좌표 길 — 내림 자리에서 다시 걸음으로(위성 자리로 잡지 않음)
        if (ttara != null) ttaraSeda(nu[min(t.i1, nu.size - 1)], ttara?.bopok)
        if (gil?.georeumJwa == true && t.i1 < pts.size) { val q = pts[t.i1]; onMove(q.lat, q.lon, 0.0) }
        byeonhwa?.invoke()
    }

    /** 「내렸습니다」 — 탈것 구간을 지나는 중이면 내림 자리부터 다시 걸음 안내. 탈것 구간이 아니면 false */
    fun naeryeotda(): Boolean {
        if (tagiJung == null) return false
        tagiKkeut()
        return true
    }

    /** 다음 판(261201) 타고 내리는 곳(엘리베이터 내림·에스컬레이터 내림) — 타는 동안은 걸음이 멈춰 타는 곳과 같은 자리이므로,
     *  타신 뒤 4초가 지나 다시 두 걸음을 걸으셨을 때만 내리는 곳을 말함(타자마자 「내리셨습니다」가 나오지 않게) */
    private fun naerimGidarim(p: Pyo): Boolean {
        val nm = p.p.ireum
        if (nm != "엘리베이터 내림" && nm != "에스컬레이터 내림") return false
        if (rideTaT == 0L) return false
        if (System.currentTimeMillis() - rideTaT > 90_000) return false   // 멈추지 않고 걸어 오르셨어도 1분 반 뒤에는 말함
        return rideBalSu < 2
    }

    private fun pyoBoda() {
        for (p in pyo) {
            if (!p.near && naerimGidarim(p)) continue   // 다음 판(261201)
            val naerim = p.p.ireum == "엘리베이터 내림" || p.p.ireum == "에스컬레이터 내림"
            // 지나온 것은 말하지 않음 — 위성이 앞질러 표시를 지나쳐도 8미터 안이면 지금 말함
            if (p.i < idx - 1 && !(naerim && !p.near && rideTaT != 0L)) {
                if (!p.near && ap(p.i, idx) <= max(8.0, acc)) { p.said = true } else { p.said = true; p.near = true; continue }
            }
            val ahead = ap(idx, p.i)
            if (!p.said30 && !p.said && ahead > 0.7 * 13 && bocokSu(ahead) <= 30) {
                p.said30 = true
                val y = yego(p, ahead, true)
                if (y.isNotEmpty() && System.currentTimeMillis() - malT >= 3000) mal(y)
            }
            if (!p.said && ahead <= 7.7) {
                p.said = true
                val y = yego(p, ahead, false)
                // 2.23.0 목소리 따라 걷기 — 닿기 몇 걸음 앞, 길눈 안내 말 바로 뒤에 자봉 목소리 토막 한 번
                //   다음 판(261201) 「길눈 목소리만」을 고르셨으면 그린 분 목소리는 틀지 않음
                val so = if (mokSoriBangsik(p) == 1) null else p.p.sori
                if (y.isNotEmpty()) {
                    if (so != null) { malT = System.currentTimeMillis(); Sori.mal(y, MalGeup.ANNAE) { TomakDeutgi.deutgi(ctx, so) } } else mal(y)
                } else if (so != null) TomakDeutgi.deutgi(ctx, so)
            }
            if (!p.near && ahead <= 3) {
                p.near = true
                if (naerim) { rideTaT = 0L; rideBalSu = 0; rideMeom = false }
                var j = jigeumPyoMal(p)
                // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉이 확인 필요로 남긴 표시는 조심 말을 붙임
                if (j.isNotEmpty() && p.p.hwaginPilyo) j += " 이 표시는 아직 확인이 필요합니다. 지팡이로 먼저 확인하십시오."
                if (j.isNotEmpty()) mal(if (jariHeurim) "이 둘레입니다. $j" else j)   // 2.509.0 자신이 없을 때는 딱 여기라고 하지 않음
                if (yeokGil != null) biconNamgi(p.p.ireum)   // 다음 판(261201) 역 안 표시 자리마다 둘레 비콘 기록(안내에는 쓰지 않음)
            }
        }
    }

    // MARK: 다음 일

    private fun daeumIl(): Pair<Double, String>? {
        var bestA = 1e9
        var bestM: String? = null
        for (k in kkeoks) {
            if (k.i <= idx || k.i == dolgiMok?.k) continue
            val a = ap(idx, k.i)
            if (a < 2) continue
            if (bestM == null || a < bestA) { bestA = a; bestM = "${sigyeGak(k.d)}으로 꺾습니다" }
        }
        for (p in pyo) {
            if (p.i <= idx) continue
            val a = ap(idx, p.i)
            if (a < 2) continue
            val nm = p.p.ireum
            var m = ilMal(nm)
            if (m.isEmpty() && nm.contains("꺾임") && !kkeokGakkai(p.i)) m = "${jjok(nm)} 방향으로 꺾습니다"
            if (m.isEmpty()) continue
            if (bestM == null || a < bestA) { bestA = a; bestM = m }
        }
        val bm = bestM ?: return null
        return Pair(bestA, bm)
    }

    /** "제대로 가고 있습니다" 뒤에 붙는 말 — 서른 걸음 안에 할 일이 있으면 null(그때는 예고가 걸음 수로 말함) */
    private fun daeumMal(): String? {
        val b = daeumIl() ?: return if (bocokSu(namEun) > 30) "계속 직진하세요." else null
        if (bocokSu(b.first) <= 30) return null
        return "계속 직진하세요."
    }

    private fun daeumMalGil(): String {
        val b = daeumIl() ?: return if (bocokSu(namEun) > 30) "계속 직진하세요." else "직진 ${georeum(namEun)} 가시면 목적지입니다."
        if (b.first < 4) return "이어서 ${b.second}."
        if (bocokSu(b.first) > 30) return "계속 직진하세요."
        return "직진 ${georeum(b.first)} 뒤 ${b.second}."
    }

    // MARK: 도착

    private fun dochak(munAp: String? = null) {
        if (dochakHam) return
        // 2.7.0 이어진 길의 가운데 구간 끝 — 알리고 곧장 다음 구간으로(손을 쓰지 않게)
        val c = ctx
        if (jungganGugan && c != null) {
            sseumNamgigi(true)
            gilRaw = ""   // 다음 구간을 부르며 이 구간의 쓰임을 두 번 남기지 않게
            val nam = ieum.size - ieumIdx - 1
            ieumIdx += 1
            val da = ieum[ieumIdx]
            geumanSok(false)   // 이 구간을 닫아 다음 구간을 부르는 동안 헛도착·건너뜀이 없게
            Eum.naegi(EumJong.DORAOM)
            mal("한 구간을 마쳤습니다. 남은 구간 ${nam}개, 이어서 안내합니다.")
            Girok.namgi("jeom_ieum", mapOf("id" to da.id, "idx" to ieumIdx))
            bulleoGeotgi(c, da.id, da.dwit, ieumMok, true)
            return
        }
        dochakHam = true
        NunGwanri.gamgi("jeom_dochak", georeumDo = true)   // 2.516.14
        if (garikiBonaen != null) { WatchLink.garikiBonae(null); garikiBonaen = null }   // 2.5.0 도착하면 손목 가리키기 쉼
        munOn = false
        ieogaJiugi()
        sseumNamgigi(true)
        sigyeDolgo = false
        main.removeCallbacks(sigye)
        gasokKkeugi()
        GnBicon.kkeugi(ctx)   // 다음 판(261201)
        Eum.naegi(EumJong.DOCHAK)
        Jindong.dochak()   // 2.7.0 폰과 워치 도착 진동(세 번)
        yeojeongDochak?.invoke()
        sangMal = if (munAp == null) "목적지에 닿았습니다." else "문 앞에 닿았습니다."
        val ap = if (ieum.isNotEmpty()) "이어진 길을 모두 걸었습니다. " else ""
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 지하철역 안 길은 자봉이 「여기가 끝」으로 찍은 자리 이름으로
        val yg = yeokGil; val to = gil?.to ?: ""
        val mokMal = if (yg != null && to.isNotEmpty()) "${yeokApMal(yg, to)}에 닿았습니다. " else "목적지에 닿았습니다. "
        if (munAp != null) mal(ap + munAp + " 따라 걷기를 마칩니다. 되돌아가시려면 되돌아가기 단추를 누르십시오.")
        else mal(ap + mokMal + "따라 걷기를 마칩니다. 되돌아가시려면 되돌아가기 단추를 누르십시오.")
        Girok.namgi("jeom_dochak", mapOf("id" to gilRaw, "mun" to (munAp != null)))
        byeonhwa?.invoke()
    }

    // MARK: 2.7.0 문까지(웹 munJunbi — 내 문 → 여러 번 확인된 문 → 한 번 찍힌 문)

    private fun munJunbi() {
        munList = emptyList(); munSu = 0
        if (!munOn) { mun = null; munIdx = 0 }
        if (pts.size < 2 || jungganGugan) return
        if (gil?.georeumJwa == true) return   // 다음 판(261201) 걸음 좌표 길 — 위성 문 안내를 하지 않으므로 문을 찾지 않음(점지도 끝이 곧 도착)
        val kk = pts[pts.size - 1]
        val hubo = NaeMun.mokrok.mapNotNull { m ->
            val d = Wichi.geori(kk.lat, kk.lon, m.lat, m.lon)
            if (d > 60) null else JeomMun(m.lat, m.lon, if (m.ireum.isEmpty()) "내 문" else m.ireum, "", m.bang, 0, d, m.geul ?: emptyList())
        }
        munSeugi(hubo)
        munBeon += 1
        val beon = munBeon
        Tongsin.json("mun.php", mapOf("a" to "near") + Jeomjido.jari(kk.lat, kk.lon) + mapOf("r" to "60"), 20000) { o ->
            if (o == null || beon != munBeon || gil == null) return@json
            val rows = o.optJSONArray("list") ?: o.optJSONArray("rows") ?: return@json
            val h = ArrayList(hubo)
            for (i in 0 until rows.length()) {
                val x = rows.optJSONObject(i) ?: continue
                val la = Jeomjido.su(x, "lat") ?: continue
                val lo = Jeomjido.su(x, "lon") ?: continue
                if (la == 0.0) continue
                if (h.any { Wichi.geori(it.lat, it.lon, la, lo) < 3 }) continue
                val nm = Jeomjido.gul(x, "ireum").trim()
                h.add(JeomMun(la, lo, if (nm.isEmpty()) "문" else nm, Jeomjido.gul(x, "saengMal"), Jeomjido.su(x, "bang"),
                    if ((Jeomjido.su(x, "doo") ?: 0.0) > 0) 1 else 2, Wichi.geori(kk.lat, kk.lon, la, lo)))
            }
            munSeugi(h)
        }
    }

    private fun munSeugi(h: List<JeomMun>) {
        val s = h.sortedBy { it.jarye * 1000.0 + it.d }
        munList = s
        munSu = s.size
        if (!munOn) { munIdx = 0; mun = s.firstOrNull() }
    }

    /** 문은 몇 시 방향, 몇 걸음 — 방향을 모르면 걸어 보시라고 */
    private fun munMal(MU: JeomMun): String {
        val m = me ?: return ""
        val nm = MU.ireum
        val d = Wichi.geori(m.first, m.second, MU.lat, MU.lon)
        val h = jigeumHead ?: return "${nm}까지 ${georeum(d)}입니다. 폰을 앞으로 든 채 한두 걸음 걸으시면 방향을 알려 드립니다."
        var t = "$nm${MalHagi.eun(nm)} ${sigyeGak(chai(Jeomjido.bangwi(m.first, m.second, MU.lat, MU.lon), h))}, ${georeum(d)}입니다."
        val b = MU.bang
        if (b != null) t += " 들어가는 쪽은 ${sigyeGak(chai(b, h))}입니다."
        return t
    }

    /** 다른 문으로 */
    fun dareunMun() {
        if (!munOn || munList.size <= 1) { mal("다른 문이 없습니다."); return }
        munIdx = (munIdx + 1) % munList.size
        val MU = munList[munIdx]
        mun = MU
        munGakkaum = null
        mal("다른 문으로 바꿉니다. " + munMal(MU))
    }

    // MARK: 2.7.0 이 길목은 어떻게 생겼습니까, 가까운 버스 정류장, 지나는 곳

    fun gilmok() {
        gallimMal()?.let { mal(it); return }   // 2.508.0 점지도에 갈래가 있는 길목이면 그것으로
        val jj = jigeumJari() ?: run { mal("지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오."); return }
        mal("길목을 살펴보는 중입니다.", MalGeup.JEONGBO)
        val h = Jeomjido.bannol((if (gil?.georeumJwa == true) Wichi.nachimban.takeIf { it >= 0 } else jigeumHead) ?: 0.0).toInt()   // 다음 판(261201) 걸음 좌표 방향은 땅 위 방위가 아님
        Tongsin.json("ppyeodae.php", mapOf("a" to "gakkaun") + Jeomjido.jari(jj.first, jj.second) + mapOf("head" to h.toString()), 20000) { o ->
            if (o == null || !o.optBoolean("ok", false)) { mal("길목을 살펴보지 못했습니다."); return@json }
            mal(Jeomjido.gul(o, "mal") + " " + Jeomjido.gul(o, "aljjik"))
        }
    }

    fun beoseuJeongryujang() {
        val jj = jigeumJari() ?: run { mal("지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오."); return }
        mal("가까운 버스 정류장을 찾는 중입니다.", MalGeup.JEONGBO)
        val h = Jeomjido.bannol((if (gil?.georeumJwa == true) Wichi.nachimban.takeIf { it >= 0 } else jigeumHead) ?: 0.0).toInt()   // 다음 판(261201) 걸음 좌표 방향은 땅 위 방위가 아님
        Tongsin.json("beoseu.php", mapOf("a" to "gakkaun") + Jeomjido.jari(jj.first, jj.second) + mapOf("head" to h.toString(), "myeot" to "3"), 20000) { o ->
            if (o == null || !o.optBoolean("ok", false)) { mal("정류장을 찾지 못했습니다."); return@json }
            mal(Jeomjido.gul(o, "mal") + " " + Jeomjido.gul(o, "aljjik"))
        }
    }

    private fun jigeumJari(): Pair<Double, Double>? {
        // 다음 판(261201) 걸음 좌표 길을 걷는 중이면 me 는 실제 자리가 아님 — 길목·정류장 물음에는 폰이 아는 지금 자리를 씀(안내에는 쓰지 않음)
        if (gil?.georeumJwa != true) me?.let { return it }
        val w = Wichi.jigeum ?: return null
        return Pair(w.lat, w.lon)
    }

    private fun juwiMalhagi(la: Double, lo: Double) {
        if (!JeomSeol.gilOn) return
        val now = System.currentTimeMillis()
        val cc = juwiCenter
        val pilyo = if (cc == null) true else Wichi.geori(cc.first, cc.second, la, lo) > juwiBan * 0.6
        if ((pilyo || juwiRows.isEmpty()) && !juwiBadneun && now - juwiBatT > 15000) {
            juwiBadneun = true
            juwiBatT = now
            var c = Pair(la, lo)
            var r = 300.0
            val e = pts.lastOrNull()
            if (e != null) {
                c = Pair((la + e.lat) / 2, (lo + e.lon) / 2)
                r = min(900.0, max(150.0, Jeomjido.bannol(Wichi.geori(la, lo, e.lat, e.lon) / 2) + 150))
            }
            juwiCenter = c
            juwiBan = r
            val sd = sedae
            Tongsin.json("juwi2.php", Jeomjido.jari(c.first, c.second) + mapOf("ban" to r.toInt().toString()), 20000) { o ->
                juwiBadneun = false
                if (sd != sedae) return@json
                val rows = o?.optJSONArray("rows") ?: return@json
                val l = ArrayList<JuwiJul>()
                for (i in 0 until rows.length()) {
                    val x = rows.optJSONObject(i) ?: continue
                    val a = Jeomjido.su(x, "lat") ?: continue
                    val b = Jeomjido.su(x, "lon") ?: continue
                    val wv = x.opt("wi")
                    val wi = if (wv is Boolean) wv else ((Jeomjido.su(x, "wi") ?: 0.0) > 0)
                    l.add(JuwiJul(Jeomjido.gul(x, "ireum"), Jeomjido.gul(x, "jong"), a, b, wi))
                }
                juwiRows = l
            }
        }
        if (juwiRows.isEmpty() || now - juwiEonje < 8000 || now - malT < 3000) return
        val jj = juwiJari
        if (jj != null && Wichi.geori(jj.first, jj.second, la, lo) < 15) return
        val head = jigeumHead
        val wi = ArrayList<Pair<String, String>>()
        val ap = ArrayList<Pair<String, String>>()
        val oreun = ArrayList<Pair<String, String>>()
        val oen = ArrayList<Pair<String, String>>()
        val gakkai = ArrayList<Pair<String, String>>()
        for (r in juwiRows) {
            val key = "${r.ireum}|${r.lat}|${r.lon}"
            if (juwiHan.contains(key)) continue
            if (Wichi.geori(la, lo, r.lat, r.lon) > 25) continue
            var rel: Double? = null
            if (head != null) {
                val x = chai(Jeomjido.bangwi(la, lo, r.lat, r.lon), head)
                if (abs(x) > 150) continue   // 뒤에 있는 것은 말하지 않음
                rel = x
            }
            juwiHan.add(key)
            val nm = juwiIreum(r.ireum)
            val rx = rel
            if (r.wi) wi.add(Pair(nm, r.jong))
            else if (rx != null) { if (abs(rx) <= 30) ap.add(Pair(nm, r.jong)) else if (rx > 0) oreun.add(Pair(nm, r.jong)) else oen.add(Pair(nm, r.jong)) }
            else gakkai.add(Pair(nm, r.jong))
        }
        val jul = ArrayList<String>()
        if (wi.isNotEmpty()) jul.add("조심하십시오. " + juwiMukkgi(wi) + "입니다.")
        if (oreun.isNotEmpty()) jul.add("3시 방향에 " + juwiMukkgi(oreun) + "입니다.")
        if (oen.isNotEmpty()) jul.add("9시 방향에 " + juwiMukkgi(oen) + "입니다.")
        if (ap.isNotEmpty()) jul.add("앞에 " + juwiMukkgi(ap) + "입니다.")
        if (gakkai.isNotEmpty()) jul.add("${georeum(25.0)} 안에 " + juwiMukkgi(gakkai) + "입니다. 방향은 확실하지 않습니다.")
        if (jul.isEmpty()) return
        juwiEonje = now
        juwiJari = Pair(la, lo)
        mal(jul.joinToString(" "), MalGeup.JEONGBO)
    }

    /** 한글 이름 뒤에 붙은 영문 이름은 뗌 */
    fun juwiIreum(nm: String): String {
        val t = nm.trim()
        if (!Regex("[가-힣]").containsMatchIn(t)) return t
        val x = t.replace(Regex("\\s+[A-Za-z][A-Za-z0-9 .,'&\\-]*$"), "")
        return if (x.isEmpty()) t else x
    }

    /** 같은 갈래끼리 묶어 — "식당 3곳입니다. 가, 나, 다" */
    fun juwiMukkgi(l: List<Pair<String, String>>): String {
        val cha = ArrayList<String>()
        val moum = HashMap<String, ArrayList<String>>()
        for ((nm, jong) in l) {
            if (!moum.containsKey(jong)) { cha.add(jong); moum[jong] = ArrayList() }
            moum[jong]?.add(nm)
        }
        return cha.joinToString(". ") { k ->
            val nn = moum[k] ?: arrayListOf()
            if (nn.size == 1) (if (k.isEmpty()) nn[0] else k + " " + nn[0])
            else (if (k.isEmpty()) "" else "$k ") + "${nn.size}곳입니다. " + nn.joinToString(", ")
        }
    }

    // MARK: 2.7.0 앱이 꺼졌다 켜져도 이어 걷기 — 걷던 길을 폰에 적어 둠(3시간 안이면 이어 감)

    private fun ieogaJeojang(id: String, dw: Boolean, mok: JeomMokjeok?) {
        val o = JSONObject().put("id", id).put("dwit", dw).put("ieumIdx", ieumIdx).put("ttae", System.currentTimeMillis())
        (mok ?: ieumMok)?.let { o.put("mok", it.json()) }
        val a = JSONArray()
        for (g in ieum) a.put(g.json())
        o.put("ieum", a)
        JeomSeol.geulSseugi("jeomIeoga", o.toString())
    }

    private fun ieogaJiugi() { JeomSeol.geulSseugi("jeomIeoga", null) }

    /** 앱이 켜질 때 — 3시간 안에 걷던 점지도가 있으면 그 길로 이어 감. 이어 가면 참(화면이 걷는 화면을 열도록) */
    fun ieoGagi(c: Context): Boolean {
        junbi(c)
        val s = JeomSeol.geul("jeomIeoga") ?: return false
        val o = try { JSONObject(s) } catch (e: Exception) { ieogaJiugi(); return false }
        val id = Jeomjido.gul(o, "id")
        if (id.isEmpty() || System.currentTimeMillis() - o.optLong("ttae", 0L) >= 3 * 3600 * 1000L) { ieogaJiugi(); return false }
        val mok = JeomMokjeok.batgi(o.optJSONObject("mok"))
        // 아이폰 2.12.6 걷던 점지도의 목적지가 지금 여정의 목적지와 다르면 잇지 않음(옛 길이 새 목적지를 덮어쓰던 것)
        val y = yeojeongMok?.invoke()
        if (mok != null && y != null && Wichi.geori(mok.lat, mok.lon, y.lat, y.lon) > 50) {
            ieogaJiugi()
            Girok.namgi("jeom_ieoga_an", mapOf("id" to id))
            return false
        }
        val l = ArrayList<JeomGugan>()
        val a = o.optJSONArray("ieum")
        if (a != null) for (i in 0 until a.length()) JeomGugan.batgi(a.optJSONObject(i))?.let { l.add(it) }
        ieum = l
        ieumIdx = min(o.optInt("ieumIdx", 0), max(0, l.size - 1))
        ieumMok = mok
        Girok.namgi("jeom_ieoga", mapOf("id" to id))
        Sori.mal("하던 점지도 따라 걷기를 이어 갑니다.")
        bulleoGeotgi(c, id, o.optBoolean("dwit", false), mok, true)
        return true
    }

    // MARK: 2.7.0 함께 시험하기(곁의 자봉이 번호로 따라 봄)

    fun hamkkeNureum() {
        val b0 = hamkkeBunho
        if (b0 != null) {
            hamkkeKkeut(b0)
            hamkkeBunho = null
            mal("함께 시험을 마쳤습니다.")
            byeonhwa?.invoke()
            return
        }
        val g = gil ?: run { mal("먼저 걸으실 길을 골라 따라 걷기를 시작해 주십시오. 그 뒤에 번호를 받으실 수 있습니다."); return }
        val id = gilRaw.replace("|r", "")
        val mok = yeojeongMok?.invoke()?.ireum ?: g.to
        val body = JSONObject().put("gil", id).put("dwit", if (dwit) 1 else 0).put("mok", mok)
        val sd = sedae
        Jeomjido.postJson("hamkke.php", mapOf("a" to "yeol"), body) { o ->
            if (sd != sedae || gil == null) {   // 그사이 그만두셨으면 받은 번호를 닫음
                if (o != null && o.optBoolean("ok", false)) hamkkeKkeut(Jeomjido.gul(o, "bunho"))
                return@postJson
            }
            if (o == null || !o.optBoolean("ok", false)) { mal("번호를 받지 못했습니다. 잠시 뒤에 다시 눌러 주십시오."); return@postJson }
            val b = Jeomjido.gul(o, "bunho")
            hamkkeBunho = b
            hamkkeT = 0L
            mal("함께 시험 번호는 ${b.toList().joinToString(" ")}입니다. 곁의 자봉께 알려 주십시오.")
            byeonhwa?.invoke()
        }
    }

    private fun hamkkeKkeut(b: String) {
        Jeomjido.postJson("hamkke.php", mapOf("a" to "kkeut"), JSONObject().put("bunho", b)) { }
    }

    private fun hamkkeBonaegi() {
        val b = hamkkeBunho ?: return
        val now = System.currentTimeMillis()
        if (now - hamkkeT < 2000 || pts.isEmpty()) return
        hamkkeT = now
        var mi = -1
        var mn = ""
        for (p in pyo) if (p.i >= idx && (mi < 0 || p.i < mi)) { mi = p.i; mn = p.p.ireum }
        if (mi < 0) { mi = pts.size - 1; mn = "도착" }
        val body = JSONObject().put("bunho", b).put("tc", now).put("idx", idx).put("mi", mi).put("mn", mn)
            .put("ws", ap(idx, mi)).put("su", S.stepSu).put("bo", bocok).put("acc", acc)
            .put("mal", Sori.majimak.take(100))
        Jeomjido.postJson("hamkke.php", mapOf("a" to "sang"), body) { }
    }

    // MARK: 걸린 자리(geollim.js) — 다른 분이 벗어났던 자리를 미리 알림

    private fun geollimSalpigi(la: Double, lo: Double) {
        val j = geollimJari
        if (j != null && Wichi.geori(j.first, j.second, la, lo) < 30) return
        geollimJari = Pair(la, lo)
        val sd = sedae
        Tongsin.json("makhim.php", Jeomjido.jari(la, lo) + mapOf("ban" to "120")) { o ->
            val x = o?.optJSONArray("rows")?.optJSONObject(0) ?: return@json
            val m = (Jeomjido.su(x, "meter") ?: 999.0).toInt()
            if (m > 60) return@json
            val key = String.format(Locale.US, "%.4f_%.4f", Jeomjido.su(x, "lat") ?: 0.0, Jeomjido.su(x, "lon") ?: 0.0)
            if (sd != sedae || gil == null || dochakHam || geollimHan.contains(key) || System.currentTimeMillis() - geollimT < 15000) return@json
            geollimHan.add(key)
            geollimT = System.currentTimeMillis()
            mal("${m}미터 앞. " + Jeomjido.gul(x, "mal"))
        }
    }

    /** 2.7.0 여기 걸렸어요 — 다음 분께 알려 주기 */
    fun geollimNamgigi() {
        val w = Wichi.jigeum ?: run { mal("지금 자리를 잡는 중입니다. 잠시 뒤에 다시 눌러 주십시오."); return }
        Tongsin.json("jeom_db.php", mapOf("a" to "makhim", "kind" to "beoseonam") + Jeomjido.jari(w.lat, w.lon), 20000) { o ->
            if (o != null && o.optBoolean("ok", false)) mal("여기가 걸리는 자리라고 남겼습니다. 다음에 오시는 분께 미리 알려 드리겠습니다. 고맙습니다.")
            else mal("남기지 못했습니다. 잠시 뒤에 다시 해 주십시오.")
        }
    }

    private fun makhimNamgigi(la: Double, lo: Double, d: Double) {
        val now = System.currentTimeMillis()
        if (now - makhimT < 30000) return
        makhimT = now
        Tongsin.json("jeom_db.php", mapOf("a" to "makhim", "kind" to "beoseonam") + Jeomjido.jari(la, lo) + mapOf("dist" to Jeomjido.bannol(d).toInt().toString())) { }
    }

    private fun sseumNamgigi(kkeut: Boolean) {
        if (gilRaw.isEmpty() || gilRaw.startsWith("nae_")) return
        val secs = ((System.currentTimeMillis() - sijakT) / 1000).toInt()
        var q = mapOf("a" to "sseum", "gil" to gilRaw, "kind" to "sigak", "secs" to secs.toString(),
            "off" to beoseoSu.toString(), "kkeut" to (if (kkeut) "1" else "0"))
        if (gil?.georeumJwa != true) me?.let { q = q + Jeomjido.jari(it.first, it.second) }   // 다음 판(261201) 걸음 좌표는 실제 자리가 아님
        Tongsin.json("jeom_db.php", q) { }
    }

    /** 함께 시험을 마쳐 확인된 점지도인가(hwakin_gil.json) — 못 받으면 확인 중인 길로 봄 */
    private fun hwakinDoen(id: String, kkeut: (Boolean) -> Unit) {
        Tongsin.json("hwakin_gil.json", emptyMap(), 4000) { o ->
            val a = o?.optJSONArray("gil")
            var doem = false
            if (a != null) for (i in 0 until a.length()) {
                val s = when (val v = a.opt(i)) { is String -> v; is Number -> v.toString(); else -> "" }
                if (s == id) { doem = true; break }
            }
            kkeut(doem)
        }
    }

    // MARK: 셈과 말

    /** 2.509.0 (261219 제기동 점검, 이사장님 지시) 옆으로 벗어남은 폰 나침반과 걸음으로 맞힐 수 없어 틀린 말이 폰마다 수백 번 나옴 — 말하지 않고 기록만 남김 */
    private val geudumal = listOf("점지도 확인이 어렵습니다", "벗어났습니다", "비켜나십니다", "비켜나셨습니다", "점지도 위로 돌아오셨습니다")
    private val doepuri = listOf("목적지는 6시", "출발 쪽으로 가고 계십니다", "제자리에 계십니다", "안내 중입니다")
    private val doepuriTtae = HashMap<String, Long>()
    private fun malgeoreugi(t: String): Boolean {
        if (geudumal.any { t.contains(it) } && !t.startsWith("낙상 주의 구간")) return true
        val d = doepuri.firstOrNull { t.startsWith(it) } ?: return false
        val now = System.currentTimeMillis()
        if (now - (doepuriTtae[d] ?: 0L) < 60000) return true
        doepuriTtae[d] = now
        return false
    }

    /** jjalbeun 벗어남처럼 짧게 하고 마는 말 — 자원봉사자 목소리를 끊지 않고 잠깐 멈췄다 이어 들려 드림. 위험한 말이면 목소리를 그침(2.516.18 여섯째 과제 경고 말 짧게(이사장님 12-31 01시 34분 「1」, 두 폰 같음)) */
    private fun mal(t: String, g: MalGeup = MalGeup.ANNAE, jjalbeun: Boolean = false) {
        if (malgeoreugi(t)) return
        if (gil != null && !sijakMalHam && g != MalGeup.GYEONGGO) {
            if (System.currentTimeMillis() - sijakT < 6000) { Girok.namgi("jeom_mal_swim", mapOf("m" to t.take(40))); return }
            sijakMalHam = true
        }
        val mokSori = TomakDeutgi.naneunJung
        val wiheom = g == MalGeup.GYEONGGO && !jjalbeun
        if (mokSori) { if (wiheom) TomakDeutgi.meomchugi() else TomakDeutgi.jamsi() }
        Sori.mal(t, g)
        if (mokSori && !wiheom) TomakDeutgi.ieoseo()
        malT = System.currentTimeMillis()
        if (gil != null) Girok.namgi("jeom_mal", mapOf("m" to t.take(60), "su" to S.stepSu, "jin" to (S.jin ?: -1.0).toInt()))   // 2.35.0 들려 드린 말
    }

    /** 확신음 — 말하는 동안에는 쉬어 말과 겹치지 않게(벗어남 경고음은 늘). 2.7.0 아이폰과 같이 확신음 끄기(JeomSeol.hwaksinEum) */
    private fun eum(j: EumJong) {
        if (!JeomSeol.hwaksinEum) return
        if (j == EumJong.BEOSEO || j == EumJong.BIKYEO || j == EumJong.DORAOM) return   // 2.509.0 옆으로 벗어남은 알리지 않음
        if (Sori.malhaneunJung) return
        Eum.naegi(j)
    }

    private fun chai(a: Double, b: Double): Double = (a - b + 540) % 360 - 180

    private fun gakkaunJeom(la: Double, lo: Double): Int {
        var b = 0
        var bd = 1e9
        for ((k, p) in pts.withIndex()) {
            val d = Wichi.geori(la, lo, p.lat, p.lon)
            if (d < bd) { bd = d; b = k }
        }
        return b
    }

    /** 점지도를 따라 앞으로 몇 미터(from 점에서 to 점까지) */
    private fun ap(from: Int, to: Int): Double {
        if (to <= from || from < 0 || to >= nu.size) return 0.0
        return nu[to] - nu[from]
    }

    private fun bocokSu(m: Double): Int = max(1, Jeomjido.bannol(m / bocok).toInt())

    /** 2.82.0 (261027-A70) 「횡단보도 어디야」 — 앞으로 남은 점지도 표시 가운데 그 갈래(건널목·계단)의 첫 것까지 */
    fun apPyoMal(gal: String): String {
        if (!georeoJung || nu.isEmpty()) return ""
        val jin = nu[minOf(idx, nu.size - 1)]
        val ki = if (gal == "건널목") listOf("횡단보도", "건널목") else listOf("계단")
        for (q in pyo) {
            if (q.i < idx || q.near) continue
            val nm = q.p.ireum
            if (ki.none { nm.contains(it) } || nm.contains("끝")) continue
            val d = maxOf(0.0, nu[minOf(q.i, nu.size - 1)] - jin)
            Girok.namgi("gugan_mureum", mapOf("gal" to gal, "itda" to true, "jeom" to true))
            return "이 점지도에서 다음 ${gal}은 ${georeum(d)} 앞입니다. 닿기 전에 미리 알려 드립니다."
        }
        Girok.namgi("gugan_mureum", mapOf("gal" to gal, "itda" to false, "jeom" to true))
        return "이 점지도에는 앞으로 남은 $gal 표시가 없습니다."
    }

    /** 미터 → "스무 걸음", 아흔아홉 걸음이 넘으면 "약 80미터" */
    private fun georeum(m: Double): String {
        // 2.18.0 보폭을 재기 전에는 걸음 수 대신 미터로(틀린 걸음 수보다 안전, 이사장님 승인)
        if (!Seoljeong.bopokJaem) return "약 ${max(1, Math.round(m).toInt())}미터"
        val n = bocokSu(m)
        val g = goyu(n)
        if (g != null) return "$g 걸음"
        return if (m >= 995) "약 " + Annae.geoMal(m) else "약 ${Jeomjido.bannol(m).toInt()}미터"   // 2.505.0 1킬로미터부터 킬로미터
    }

    fun goyu(n0: Int): String? {
        val n = max(1, n0)
        if (n > 99) return null
        val il = listOf("", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉")
        val sip = listOf("", "열", "스물", "서른", "마흔", "쉰", "예순", "일흔", "여든", "아흔")
        val s = n / 10
        val i = n % 10
        if (s == 2 && i == 0) return "스무"
        return sip[s] + il[i]
    }

    fun georeumSu(n: Int): String = if (n <= 10) (goyu(n) ?: "$n") + " 걸음" else "${n}걸음"

    private fun georiMal(m: Double): String {
        if (m < 3) return "바로 앞"
        return georeum(m)   // 2.505.0 미터와 걸음을 함께 말하지 않음(이사장님 원칙 12-18)
    }

    /** 2.7.0 돌 쪽 각도를 시계 숫자로(진동 무늬 고르기, 아이폰 2.38.0 sigyeSu) */
    private fun sigyeSu(d: Double): Int {
        var h = Jeomjido.bannol(d / 30).toInt()
        if (h <= 0) h += 12
        if (h > 12) h -= 12
        if (abs(d) > 150) h = 6
        return h
    }

    /** 2.505.0 (이사장님 근본 원칙 2026-12-18) 갈림길 — 길의 실제 방향은 그대로 두고, 부르는 시계 방향만 지금 몸이 향한 쪽에 맞춰 바꿈.
     *  갈래의 시(si)는 그린 이가 걷던 쪽(길의 방향)이 12시. 지금 향한 쪽을 모르면 걷던 쪽 기준 그대로(아이폰 garaeMal 과 같음) */
    /** 2.516.18 넷째 과제 갈래길 가(이사장님 12-31 00시 09분 「1」, 두 폰 같음) 갈림길에서 가실 쪽 — 열 미터 안에서 꺾으면 꺾는 쪽, 아니면 곧은 쪽의 갈래 이름을 붙임 */
    private fun gasilJjokMal(ga: List<JeomGarae>, i: Int): String {
        var dolA = 1e9
        var dolSi: Int? = null
        for (k in kkeoks) {
            if (k.i < i) continue
            val a = if (k.i > idx) ap(idx, k.i) else 0.0
            if (a <= 10 && a < dolA) { dolA = a; dolSi = sigyeSu(k.d) }
        }
        for (q in pyo) {
            if (q.i < i || !q.p.ireum.contains("꺾임") || kkeokGakkai(q.i)) continue
            val a = if (q.i > idx) ap(idx, q.i) else 0.0
            if (a <= 10 && a < dolA) { dolA = a; dolSi = jjok(q.p.ireum).dropLast(1).toIntOrNull() ?: 9 }
        }
        val bs = JeomSeol.galSeolmyeong
        val g = gasilJjok(ga.map { it.si to it.malGal(bs) }, dolSi, garaeCha(i))
        val doraseom = abs(garaeCha(i)) > 45   // 몸이 길에서 많이 돌아서 계시면 「꺾습니다·직진」 대신 「가십시오」
        val kkori = if (JeomSeol.galMutgi()) " 다른 방향은 갈림길 설명해 줘라고 물으십시오." else ""
        val b = daeumIl()
        if (dolSi != null) {
            if (b != null && b.first + 1 < dolA) return daeumMalGil() + " 그다음 ${g}으로 " + (if (doraseom) "가십시오." else "꺾습니다.") + kkori
            return (if (dolA < 4) "이어서 " else "직진 ${georeum(dolA)} 뒤 ") + "${g}으로 " + (if (doraseom) "가십시오." else "꺾습니다.") + kkori
        }
        val meolda = if (b == null) bocokSu(namEun) > 30 else bocokSu(b.first) > 30
        return if (meolda) "${g}으로 " + (if (doraseom) "가십시오." else "직진하세요.") + kkori else "${g}입니다. " + daeumMalGil() + kkori
    }
    /** 가실 쪽을 「9시 방향, 제기사거리 쪽」으로 — 몸이 길에서 조금(45도 안) 틀어진 것은 길 방향 그대로, 많이 돌아서 계시면 지금 향한 쪽에 맞춤 */
    fun gasilJjok(ga: List<Pair<Int, String>>, dolSi: Int?, cha: Double): String {
        val si = dolSi ?: 12
        fun cha12(a: Int): Int { val c = kotlin.math.abs(a % 12 - si % 12); return minOf(c, 12 - c) }
        val nm = ga.filter { cha12(it.first) <= 1 && (si == 12 || it.first != 12) }.minByOrNull { cha12(it.first) }?.second
        val s = if (kotlin.math.abs(cha) <= 45) si else garaeDolligi(listOf(si to ""), cha)[0].first
        val jj = garaeJjok(s)
        if (nm.isNullOrEmpty()) return jj
        return jj + ", " + (if (nm.endsWith("쪽")) nm else "$nm 쪽")
    }
    /** 2.508.0 (이사장님 승인 2026-12-18) 길목에 서서 물으실 때 — 지금 향한 쪽에 맞춰 그 길목의 갈래를 다시 말함. si 를 주면 그쪽만. 스무 미터 안에 길목이 없으면 null */
    fun gallimMal(si: Int? = null): String? {
        if (gil == null || me == null) return null
        val x = pyo.filter { !it.p.garae.isNullOrEmpty() }.map { ap(minOf(idx, it.i), maxOf(idx, it.i)) to it }.filter { it.first <= 20 }.minByOrNull { it.first } ?: return null
        val l = garaeJigeum(x.second.p.garae ?: return null, x.second.i)
        val modu = "지금 향하신 쪽에서 " + l.joinToString(", ") { garaeJjok(it.first) + " " + it.second } + "입니다."
        val s = si ?: return modu
        val h = l.firstOrNull { it.first % 12 == s % 12 } ?: l.firstOrNull { val c = Math.abs(it.first % 12 - s % 12); minOf(c, 12 - c) == 1 }
        return if (h != null) garaeJjok(h.first) + "은 ${h.second}입니다." else "${s}시 방향에는 이 길목에서 이어지는 길이 없습니다. $modu"
    }
    private fun garaeJigeum(ga: List<JeomGarae>, i: Int): List<Pair<Int, String>> {
        val bs = JeomSeol.galSeolmyeong
        return garaeDolligi(ga.map { it.si to it.malGal(bs) }, garaeCha(i))
    }
    /** 갈림길에 닿은 길의 방향과 지금 향한 쪽의 차이(도). 모르면 0 */
    private fun garaeCha(i: Int): Double {
        var gil0: Double? = null
        if (i > 0 && i < pts.size) {   // 갈림길에 닿을 때까지의 길 방향(4미터쯤 앞에서)
            var k = i - 1
            while (k > 0 && Wichi.geori(pts[k].lat, pts[k].lon, pts[i].lat, pts[i].lon) < 4) k -= 1
            if (Wichi.geori(pts[k].lat, pts[k].lon, pts[i].lat, pts[i].lon) >= 1) gil0 = Jeomjido.bangwi(pts[k].lat, pts[k].lon, pts[i].lat, pts[i].lon)
        }
        val h = jigeumHead
        return if (gil0 != null && h != null) chai(gil0, h) else 0.0
    }
    /** 갈래의 시를 cha 도(길 방향 − 지금 향한 쪽) 만큼 돌려 시계 차례로 — 두 앱 공통 시험 문제(sihum/banghyang.json)로 검사 */
    fun garaeDolligi(ga: List<Pair<Int, String>>, cha: Double): List<Pair<Int, String>> = ga.map { x ->
        val d = ((x.first % 12) * 30 + cha + 720) % 360
        val h = Jeomjido.bannol(d / 30).toInt() % 12
        (if (h == 0) 12 else h) to x.second
    }.sortedBy { it.first % 12 }
    fun garaeJjok(si: Int): String = if (si == 6) "뒤쪽" else "${si}시 방향"

    /** 꺾는 각도(오른쪽이 +) → "3시 방향" */
    private fun sigyeGak(d: Double): String {
        var h = Jeomjido.bannol(d / 30).toInt()
        if (h <= 0) h += 12
        if (h > 12) h -= 12
        // 2.109.0 (261126 이사장님 「6시 방향 같은 맞지 않는 말은 쓰지 않는다」) 뒤는 「뒤쪽」으로
        if (abs(d) > 150 || h == 6) return "뒤쪽"
        return "${h}시 방향"
    }

    private fun siMal(la: Double, lo: Double): String {
        val h = jigeumHead ?: return ""
        val m = me ?: return ""
        return ", ${Jeomjido.sigyeBanghyang(h, Jeomjido.bangwi(m.first, m.second, la, lo))}시 방향"
    }
}
