// 안드로이드 길눈 — 말로 하기(2.4.0, 빌드 261002-A7, 대표님 지시: 아이폰 길눈의 말로 하기를 안드로이드에도)
// 아이폰 MalHagi.swift(2.5.0~2.31.0)·MalDeutgi.swift·MalSajeon.swift 의 바탕을 같은 차례, 같은 말로 옮겼습니다.
//   부르기: 길 찾기 탭 첫 화면의 말로 하기 단추(지금 내 자리 듣기 다음, 긴급통화서비스 위 — 2.43.0부터 아이폰과 같은 자리).
//     하이 길눈(HaiGilnun.kt, 설정에서 켬), 앱 아이콘 바로가기, 이어폰 재생 단추를 길게(0.6초 넘게) 눌러도 엶
//     (걸으실 때 한 손에 지팡이 — 손을 덜 쓰게. 짧게 누르면 음악 앱에 그대로 돌려줌)
//   알아듣기: 안드로이드 자체 받아쓰기(SpeechRecognizer, ko-KR) + 웹·아이폰과 같은 나스 알아듣기 사전(jeom/malsajeon.json)
//   마이크가 열려 있는 동안은 길눈 말을 맡아 두어 마이크로 들어가지 않게(Sori.deutneunJung). 경고는 듣기를 그만두게 하고 곧바로
//   말소리를 켜 두셨으면 또렷한 「네」 뒤에 듣고, 끄셨으면 딩동 뒤에. 대답이 1초 넘게 걸리면 「잠깐만 기다려 주세요」
//   못 들으면 「다시 한번 말씀해 주세요」 한 번만, 그래도 못 들으면 조용히 물러남. 묻는 말에는 마이크를 한 번만 저절로 엶
//   명령 먼저: 묻는 중이라도 네·아니오가 아니면 새 명령을 따름. 모르는 말은 사과하고 기록해 두었다가 사전을 키움
//   가실 곳: 가까운 점지도의 출발지·도착지·이름에서 찾고, 없으면 나스(jeom.php a=jangso)에서 그곳을 찾아
//     끝이 그곳 80미터 안에 닿는 점지도를 찾음(아이폰 Jeomjido.matneunGil 과 같은 잣대). 찾으면 「○○까지 점지도를 따라 걸을까요?」
// 아이폰과 다른 점:
//   아이폰 2.29.0 말뜻 풀이는 폰 안의 애플 인공지능이라 안드로이드에 없음 — 사전으로 못 알아들은 말은 나스의 곳 찾기(a=jangso)로 풀어 봄
//   하이 길눈은 2.26.0부터 HaiGilnun.kt(폰 안 받아쓰기, 안드로이드 12 이상). 시리 자리는 앱 아이콘 바로가기(2.27.0).
//     화면이 꺼진 채 이어폰 단추로 열기는 2.7.0부터 안내 중에만(RemoteDanchu)
// 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 머리말을 지금 모습으로 바로잡음
//   2.27.0 호칭 바꾸기(아이폰과 같음 — 처음 길손님, 「호칭 바꿔」 하고 대답, 말하기 설정에서도). 교통편 부르기는 2.8.0에 넣음
// 2.6.0(빌드 261002-A9, 대표님 지시) 긴급통화 — 아이폰 MalHagi 긴급통화(gingeupJikjeop·gingeup)와 같은 말, 같은 차례.
//   도와줘·긴급통화·화상통화·영상통화(사전 doum) → 해설사·봉사자·명단의 이름이 들리면 곧장 요청, 아니면 누구에게 요청할지 여쭘(3분 동안 기억)
//   요청하면 긴급통화서비스 화면을 열어 끊기 단추가 바로 보이게. 긴급통화 중에는 말로 하기를 열지 않음(마이크를 통화에 내어 줌)
//   전에 드리던 「112나 119에 전화해 주십시오」 안내 말은 걷어냄
// 2.7.0(빌드 261002-B1, 대표님 지시 「안드로이드에서도 이 원칙 지켜서 동일하게」) 아이폰에서 옮겨 온 기능을 말로도 — 아직 없다던 말(aJik)을 걷어냄
//   여정(YeojeongMal — 걸어서·차로·지하철로·버스로 가자, 탔어, 내렸어, 얼마나 걸려, 즐겨찾기, 여정 끝·도착, 점지도로·위성으로),
//   점지도(여기 문제 있어, 여기 걸렸어, 길목, 정류장, 다른 문, 길 기억해 줘, 되짚어 나가자, 말로 그린 길, 음성유도기),
//   카메라 눈(빛·사람·글자·문·QR), 둘러보기(DulreoMal — 지폐·색깔·바코드·이게 뭐야·가리키는 거·둘레·축제·고장 이야기·마실·사진·안면인식),
//   음악·방송(BangsongMal — 곡·라디오·TV·뉴스·기분 음악), 목소리 바꿔, 현장영상해설 받고 싶어
//   하던 일 멈춰 → 안내 엔진이 여정·따라 걷기·지하철·되짚어 나가기·말로 그린 길·신호기 찾기·카메라 눈·묻던 말을 모두 멈춤(음악·방송은 그대로)
//   그만 → 길눈 말, 신호기 찾기, 카메라 눈, 말로 그린 길, 음악·방송
package kr.or.ada.app.gilnun

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.lang.ref.WeakReference
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

enum class MalSangtae { SWIM, DEUTNEUN, ARABONEUN }

/** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 네·아니오(아이폰 MalHagi.HwaginDap) */
enum class HwaginDap { YE, ANI }

object MalHagi {
    private val main = Handler(Looper.getMainLooper())
    // 2.504.0 (261213-A110, 이사장님 승인) 카카오 T 열기 — 한 번만, 화면이 꺼져 있으면 켜실 때(GilnunActivity.onResume)
    private var kakaotTtae = 0L
    @Volatile var kakaotDaegi = false
    fun kakaotIeogi() {
        if (!kakaotDaegi) return
        kakaotDaegi = false
        kakaotTtae = System.currentTimeMillis()
        main.postDelayed({ kakaotJikjeop() }, 1500)
    }
    private fun kakaotJikjeop() {
        val cc = ctx ?: return
        var ok = true
        try {
            cc.startActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER).setPackage("com.kakao.taxi").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (e: Exception) {
            ok = false
            try { cc.startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse("market://details?id=com.kakao.taxi")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } catch (e2: Exception) {}
        }
        Girok.namgi("kakaot_yeolgi", mapOf("ok" to ok))
    }
    /** 2.504.0 (261213-A110) 다른 도우미나 길눈을 부르는 말뿐인가(시리야·빅스비·오케이 구글·길눈아) */
    fun bureumMalMan(z: String): Boolean {
        val l = z.lowercase()
        return listOf("siri", "시리야", "시리", "헤이시리", "빅스비", "오케이구글", "헤이구글", "길눈아", "하이길눈", "길눈", "헤이길눈").any { l == it || l == it + "야" || (l.startsWith(it) && l.length <= it.length + 2) }
    }
    /** 2.504.0(261213) 「07:50」 → 「오전 7시 50분」 */
    fun ojeonOhuMal(s: String): String {
        val p = s.split(":"); if (p.size != 2) return s
        val h = p[0].toIntOrNull() ?: return s; val mi = p[1].toIntOrNull() ?: return s
        val h12 = if (h == 0) 12 else if (h > 12) h - 12 else h
        return (if (h < 12) "오전 " else "오후 ") + "${h12}시" + (if (mi > 0) " ${mi}분" else "")
    }
    /** 2.504.0(261213) 말이 시각뿐이면(「오전 10시」, 「6시 차」, 「여섯 시 반 거로 해 줘」) 「…예매」 말로 바꿈 */
    fun yemaeSiganMal(z: String): String? {
        if (z.length > 18 || z.contains("에서")) return null
        var t = z
        for ((k, v) in listOf("열두시" to "12시", "열한시" to "11시", "열시" to "10시", "아홉시" to "9시", "여덟시" to "8시", "일곱시" to "7시", "여섯시" to "6시", "다섯시" to "5시", "네시" to "4시", "세시" to "3시", "두시" to "2시", "한시" to "1시")) t = t.replace(k, v)
        t = t.replace("시반", "시30분")
        if (!Regex("^(오전|오후|새벽|아침|낮|저녁|밤)?[0-9]{1,2}시([0-9]{1,2}분)?(쯤|경)?(에|에있는|출발)?(차|거|것|꺼|표|편|배|비행기|버스)?(로|으로|를|을)?(예매|예약)?(해|하자|할래|해줘|해주세요|부탁해|줘|요|주세요)?$").matches(t)) return null
        return if (t.contains("예매")) t else t + "예매"
    }
    private var ctx: Context? = null
    private var sijakham = false

    /** 지금 길눈 화면(허락 여쭙기·화면 열기에 씀) */
    var hwalseong: WeakReference<GilnunActivity>? = null
    /** 상태가 바뀌면 화면의 단추 글자를 바꿈(화면이 채움) — 화면을 다시 그리지 않아 톡백 커서가 흔들리지 않음 */
    var byeonhwa: (() -> Unit)? = null

    var sangtae = MalSangtae.SWIM
        private set
    var deureunMal = ""
        private set
    var dapMal = ""
        private set

    /** 새 명령마다 하나씩 — 늦게 온 대답은 버림 */
    private var sedae = 0
    /** 2.504.0 (12-12, 아이폰과 같음) 떠나는 곳을 여쭌 표 찾기 — 가실 곳, 탈것 말, 날짜·시각 말, 여쭌 때 */
    /** 2.504.0 (이사장님 12-12 17시 5분 「길눈 표예매 과정 스토리」, 아이폰과 같음) 표 예매 묻고 답하기 — 언제 → 어디로(고르기) → 어디서(가까운 순 고르기) → 좌석 확인 */
    private class PyoJul(var tal: String, var jong: String) {
        var nal = ""; var nalMal = ""; var dochak = ""; var dochakIreum = ""; var dan = 0; var chulK = ""
        var chulDosi = ""; var chulIreum = ""; var jjak: List<List<String>> = emptyList(); var ttan: List<String> = emptyList()   // 2.509.0 노선부터 확인
        var hubo: List<Pair<String, String>> = emptyList(); var mureum = ""; var ttae = System.currentTimeMillis()
    }
    private var pyoJul: PyoJul? = null
    /** 2.504.0 (261213-A114, 이사장님 16시 9분 「1」, 아이폰과 같음) 탈것 말 없이 「제주 가는 거 예매해 줘」 — 무엇으로 가실지 여쭌 처음 말과 때 */
    private var talMureum: Pair<String, Long>? = null
    @Volatile private var pyoSijakTtae = 0L
    /** 2.504.0 (261213-A119, 아이폰 I118과 같음) 떠나는 곳 후보 가운데 고르지 않은 터미널 — 고른 곳에 노선이 없으면 차례로 더 찾음 */
    private var chulDaean: List<String> = emptyList()
    private var chulDaeanTtae = 0L
    /** 2.504.0 (261213-A119) 마지막 표 찾기 묻고 답하기와 찾지 못한 때 — 「1시 차 예매해 줘」에 처음부터 다시 묻지 않음 */
    private var pyoMajimak: PyoJul? = null
    @Volatile private var pyoSilpaeTtae = 0L
    /** 2.504.0 (261213-A120, 아이폰 I119와 같음) 길찾기로 찾아 알려 드린 곳 — 아직 정하지 않았어도 표 예매의 가실 곳으로 씀 */
    private var pyoChajeun: Pair<Jangso, Long>? = null
    private var jadongYeolim = 0
    // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21, 아이폰 2.103.0과 같음) 소리 관리 — 마이크에 소리가 하나도 들어오지 않은 일이 두 번 잇달면 까닭을 한 번(10분에 한 번) 말씀드리고 저절로 듣기를 쉼
    private var makhimYeonsok = 0
    private var makhimMalTtae = 0L
    private var jadongSwim = false
    // 2.17.0 대화 이어 가기(이사장님 승인 2026-10-06, 아이폰 2.49.0과 같음)
    private var ieoSu = 0
    private var ieoGeumman = false
    private val choegeunMal = ArrayList<String>()
    private var choegeunT = 0L
    private val daehwaGirok = ArrayList<Pair<String, String>>()
    private var dasiHanbeon = false
    private var ijeonMal = ""
    private var motBeon = 0
    private var motTtae = 0L

    /** 점지도를 따라 걸을지 여쭌 길들(아이폰 hubo) */
    private class Hubo(val mok: JeomMok, val dw: Boolean)
    private var hubo: List<Hubo> = emptyList()
    private var huboI = 0
    private var mutneunJung = false
    // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 새로 여쭐 때마다 차 부르기의 묵은 물음(다음 수단에 걸까요·복지카드 메일)을 거둠(아래 …Ttae 모두, 아이폰과 같음)
    //   — 10분 전 「다음 수단에 걸까요」가 뒤에 여쭌 「목적지를 변경하실 건가요?」의 「네」를 가로채 다른 콜에 걸던 일
    private var mureumTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }   // 2.32.0 (261009-A20) 새로 여쭐 때 차 부르기의 묵은 물음을 거둠
    /** 2.6.0 긴급통화 — 누구에게 요청할지 여쭌 뒤(아이폰 mureum = .galrae) */
    private var gingeupMutneun = false
    private var gingeupTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }   // 2.32.0 (261009-A20) 새로 여쭐 때 차 부르기의 묵은 물음을 거둠
    /** 2.27.0 가까운 다른 출구를 권한 뒤(아이폰 mureum = .hubo, huboHwagin) */
    private var chulguDaean: Jangso? = null
    private var chulguDaeanTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }   // 2.32.0 (261009-A20) 새로 여쭐 때 차 부르기의 묵은 물음을 거둠
    private var chulguDaeanTg: Talgeot? = null
    /** 2.27.0 호칭을 여쭌 뒤(아이폰 mureum = .hoching) */
    private var hochingMutneun = false
    private var hochingTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }   // 2.32.0 (261009-A20) 새로 여쭐 때 차 부르기의 묵은 물음을 거둠
    // 2.31.0 (261009-A19, 이사장님 승인 2026-10-09 남산, 아이폰 2.60.0과 같음)
    /** 「여기로 안내할까요?」「목적지를 ○○로 변경하실 건가요?」라고 여쭌 곳(곳, 탈것) */
    private var mokjeokDaegi: Pair<Jangso, Talgeot?>? = null
    /** 2.504.0 (261210-A108, 이사장님 승인 「1」, 아이폰과 같음) 두 단계 대답 — 「더 자세한 위치를 말씀드릴까요?」를 여쭌 곳·미리 받아 둔 자세한 말·이어 갈 일 */
    private class JasehiDaegi(val j: Jangso, val jik: Double, val ieoseo: (String) -> Unit, var ttae: Long, var deohal: ChatgeunMal.Deohal? = null)
    private var jasehiDaegi: JasehiDaegi? = null
    private var mokjeokDaegiTtae = 0L
    /** 2.39.0 「어디까지 가십니까」를 여쭌 때 — 전화로 끊기면 다시 여쭘 */
    private var mokjeokMutneunTtae = 0L
    /** 2.39.0 (261013-A27, 이사장님 승인 2026-10-13, 아이폰 2.67.0과 같음) 전화로 끊긴 물음 — 통화가 끝나면 다시 여쭘 */
    private var kkeunkinMokjeok: Pair<Jangso, Talgeot?>? = null
    private var kkeunkinJong = ""
    private var kkeunkinTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }   // 2.32.0 (261009-A20) 새로 여쭐 때 차 부르기의 묵은 물음을 거둠
    /** 「○○에 전화할까요?」라고 여쭌 콜 */
    private var kolDaegi: NnKol.Kol? = null
    private var kolDaegiTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }   // 2.32.0 (261009-A20) 새로 여쭐 때 차 부르기의 묵은 물음을 거둠
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 긴급통화 「자원봉사자와 현장영상해설사에게 요청할까요?」를 여쭌 때(0이면 없음, 아이폰 mureum = .neomgilkka) */
    private var neomgilDaegiTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }   // 2.32.0 (261009-A20) 새로 여쭐 때 차 부르기의 묵은 물음을 거둠
    /** 말벗 대답을 기다리는 차례 번호(0이면 기다리지 않음) */
    private var malbeotBeon = 0
    private var malbeotGidarim = 0
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 한 마디(맞장구)에 마지막으로 대답한 때 — 20초 안에 또 오면 조용히 물러남(아이폰과 같음) */
    private var geunyangTtae = 0L
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「알아보는 중입니다」를 기다리는 명령 차례(대답이 나오면 0) */
    private var araboGidarim = 0
    /** 2.105.0 (261125, 이사장님 승인 2026-11-25 「1」, 아이폰 2.140.0과 같음) 말씀을 다 들은 때 — 말벗 대답은 이때부터 6초까지만 기다림 */
    private var deureunTtae = 0L
    /** 2.105.0 말벗 대답이 6초를 넘겨 그만둔 것인가(「지금은 대답이 늦습니다」로 말씀드림) */
    private var malbeotNeujeum = false
    private var malbeotSwim = false
    /** 2.504.0 (261217-A122, 이사장님 말씀 12-17 「한 마디 답하고 끊어졌다」, 아이폰 I121과 같음) 말벗 대답 뒤에는 단추나 부름말 없이 이어 들음 — 길 안내·걷기·찾기 중에는 예전대로 */
    private var malbeotIeo = false
    /** 2.516.18 이번 말이 이어 듣기(부름말 없이)로 들어왔나, 말벗이 마지막으로 대답한 때 */
    private var ieoMal = false
    private var malbeotTtae = 0L
    private val malbeotDaehwaJung: Boolean get() = System.currentTimeMillis() - malbeotTtae < 60_000
    /** 2.105.0 대답을 기다리는 중인가(말씀을 마치신 뒤 0.6초부터) — 이때도 하이 길눈이 들음 */
    val gidarimJung: Boolean get() = sangtae == MalSangtae.ARABONEUN && System.currentTimeMillis() - deureunTtae > 600
    private val ho: String get() = Seoljeong.ho
    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 타신 역을 여쭌 때(0이면 없음, 아이폰 mureum = .tanYeok) */
    private var tanYeokTtae = 0L
        set(v) { field = v; if (v > 0L) ChaBureugi.mureumBiugi() }
    /** 2.73.0 타신 역을 여쭌 지 2분 안인가 */
    val tanYeokMutneunJung: Boolean
        get() = tanYeokTtae > 0L && System.currentTimeMillis() - tanYeokTtae < 120_000L

    private fun bakkum(s: MalSangtae) {
        sangtae = s
        byeonhwa?.invoke()
    }

    /** 단추 글자 — 아이폰 MalHagiDanchu 와 같음 */
    val danchuGeul: String
        get() = when (sangtae) {
            MalSangtae.SWIM -> "말로 하기 — 누르고 말씀하십시오"
            MalSangtae.DEUTNEUN -> "듣고 있습니다 — 누르면 그만"
            MalSangtae.ARABONEUN -> "알아보는 중입니다"
        }

    // MARK: 세우기

    fun sijak(c: Context) {
        ctx = c.applicationContext
        GeonuiEngine.junbi(c)   // 2.106.0 (261126) 건의와 소감 말하기
        GilGyehoek.junbi(c)   // 2.107.0 (261126) 여정 계획
        if (sijakham) return
        sijakham = true
        AnnaeEngine.meomchumHooks.add { GilGyehoek.geuman("haneunil_meomchum") }   // 2.107.0 하던 일 멈춤은 여정 계획도 멈춤
        AnnaeEngine.meomchumHooks.add { mureumChoGihwa() }   // 2.7.0 묶음 b1 — 하던 일 멈추기 때 묻던 말도 비움
        AnnaeEngine.meomchumHooks.add { MalgilEngine.geuman(false) }   // 2.7.0 묶음 b2 — 하던 일 멈추기 때 말로 그린 길 안내도 말없이 멈춤
        MalgilEngine.mokJunbi(c)   // 2.64.0 (261017-A52) 「집에 가자」·「사무실 가자」
        MalSajeon.bureogi()
        Sori.gyeonggoHook = { gyeonggoOm() }
        JeonhwaGamsi.deullim.add { j -> if (j) main.post { jeonhwaOm() } else main.postDelayed({ if (!JeonhwaGamsi.jeonhwaJung) kkeunkinDasiMutgi() }, 2000) }   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 전화가 오면 묻던 말·알아보던 명령을 거둠
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 전화가 옴 — 마이크를 닫고, 알아보던 명령과 묻던 말(목적지 바꾸기·콜 걸기)을 모두 거둠(아이폰 jeonhwaOm 과 같음) */
    private fun jeonhwaOm() {
        if (sangtae == MalSangtae.DEUTNEUN) { MalDeutgi.meomchugi(); Sori.deutgiKkeut() }
        sedae += 1   // 늦게 온 대답은 버림
        jadongYeolim = 0
        ieoSu = 0
        dasiHanbeon = false
        malbeotGidarim = 0
        araboGidarim = 0
        // 2.39.0 묻던 말을 거두기 전에 담아 둠 — 통화가 끝나면 다시 여쭘(10월 13일 「아현 전철역 가자」를 여쭙는 사이 전화로 끊긴 일, 아이폰 2.67.0과 같음)
        val now0 = System.currentTimeMillis()
        val md = mokjeokDaegi
        kkeunkinJong = when {
            md != null && now0 - mokjeokDaegiTtae < 120_000L -> { kkeunkinMokjeok = md; "hubo" }
            YeojeongMal.bangsikMutneunJung() -> "bangsik"
            mokjeokMutneunTtae > 0 && now0 - mokjeokMutneunTtae < 120_000L -> "mokjeok"
            else -> ""
        }
        kkeunkinTtae = now0
        hwaginBiugi()
        if (sangtae != MalSangtae.SWIM) bakkum(MalSangtae.SWIM)
        Girok.namgi("malhagi_jeonhwa", mapOf("dan" to "om"))
    }

    private fun kkeunkinDasiMutgi() {
        val jong = kkeunkinJong
        kkeunkinJong = ""
        val md = kkeunkinMokjeok
        kkeunkinMokjeok = null
        if (jong.isEmpty() || System.currentTimeMillis() - kkeunkinTtae > 15 * 60_000L || GinGeup.sangtae != GinGeupSangtae.EOPSEUM) return
        Girok.namgi("kkeunkin_mureum", mapOf("mureum" to jong))
        val sd = sedae
        val dap: (String, Boolean) -> Unit = { t, m -> dapHagi(sd, t, m) }
        val ap = "통화 전에 여쭙던 것을 다시 여쭙니다. "
        when (jong) {
            "hubo" -> if (md != null) mokjeokMutgi(md.first, md.second, ap, dap)
            "bangsik" -> { YeojeongMal.bangsikDasiYeojjum(); dap(ap + "${ho}, 걸어서, 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true) }
            "mokjeok" -> { mokjeokMutneunTtae = System.currentTimeMillis(); dap(ap + "${ho}, 어디로 가실까요?", true) }
        }
    }

    /** 2.39.0 (261013-A27, 이사장님 승인 2026-10-13, 아이폰 2.67.0과 같음) 길눈이 먼저 가실 곳을 여쭙고 마이크를 한 번 엶 — 걷는 안내 중 열차를 타신 것 같을 때 등 */
    fun eodikkajiMutgi(q: String, talgeot: Talgeot?, yeolcha: Boolean = false) {
        main.post {
            hwaginBiugi()
            YeojeongMal.talgeotDaegiNoki(talgeot)
            YeojeongMal.yeolchaAnTtae = if (yeolcha) System.currentTimeMillis() else 0L
            mokjeokMutneunTtae = System.currentTimeMillis()
            Girok.namgi("malhagi_eodikkaji", mapOf("yeolcha" to yeolcha))
            val beon = mokjeokMutneunTtae
            malHuHagi(q) {
                val c = ctx
                val a = hwalseong?.get()
                if (c != null && mokjeokMutneunTtae == beon && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
        }
    }

    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 타신 역을 여쭙고 마이크를 한 번 엶 */
    /** 2.502.0 (261206, 이사장님 승인 「그래」, 아이폰과 같음) 버스 정류장에서 「몇 번 버스를 타십니까?」 — 대답(번호)을 받으려고 마이크를 한 번 엶 */
    private var beoseuMureumTtae = 0L
    /** 2.502.0 「○○역 고객안내센터에 전화할까요?」라고 여쭌 번호와 때 */
    fun beoseuBeonhoMutgi(q: String) {
        main.post {
            hwaginBiugi()
            beoseuMureumTtae = System.currentTimeMillis()
            val beon = beoseuMureumTtae
            malHuHagi(q) {
                val c = ctx
                if (c != null && beoseuMureumTtae == beon && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
        }
    }

    fun tanYeokMutgi(q: String) {
        main.post {
            hwaginBiugi()
            tanYeokTtae = System.currentTimeMillis()
            val beon = tanYeokTtae
            malHuHagi(q) {
                val c = ctx
                val a = hwalseong?.get()
                if (c != null && tanYeokTtae == beon && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
        }
    }

    /** 2.504.0 (261217-A123) 단추로 「여기야」를 누르셨을 때 — 표시가 여럿이면 여쭙고 마이크를 한 번 엶 */
    fun jeomJariMutgi(q: String) {   // 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 「계신 곳 이름을 말씀해 주십시오」를 말하고 마이크를 한 번 엶
        main.post {
            hwaginBiugi()
            malHuHagi(q) {
                val c = ctx
                val a = hwalseong?.get()
                if (c != null && JeomEngine.jariMutneunJung && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
        }
    }

    fun yeogiDanchu() {
        val d = JeomEngine.yeogiMatchugi(YeogiYa.Mal("", null))
        if (d.first.isEmpty()) return
        if (!d.second) { Sori.mal(d.first); return }
        main.post {
            hwaginBiugi()
            malHuHagi(d.first) {
                val c = ctx
                val a = hwalseong?.get()
                if (c != null && JeomEngine.yeogiMutneunJung && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
        }
    }

    /** 2.501.0 (261205, 이사장님 건의·승인 「1」, 아이폰과 같음) 말로 그린 길 — 「지금 어디 계십니까?」를 여쭙고 마이크를 한 번 엶(q가 비면 하던 말이 끝날 즈음 엶) */
    fun malgilJariMutgi(q: String) {
        main.post {
            hwaginBiugi()
            val yeol: () -> Unit = {
                val c = ctx
                val a = hwalseong?.get()
                if (c != null && MalgilEngine.mutneunJung && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
            if (q.isNotEmpty()) malHuHagi(q) { yeol() } else main.postDelayed({ yeol() }, 4500)
        }
    }

    /** 2.73.0 말로 하기 대답(dap)으로 타신 역을 여쭌 때 — 여쭘만 걸어 둠(마이크는 대답이 엶) */
    fun tanYeokNoki() {
        hwaginBiugi()
        tanYeokTtae = System.currentTimeMillis()
    }

    // MARK: 2.73.0 (261024-A61) 역 말 알아듣기 — z 는 띄어쓰기를 뺀 말(아이폰 2.105.0과 같은 잣대)
    private const val HOSEON_PAT = "(?:[0-9]{1,2}|일|이|삼|사|오|육|륙|칠|팔|구)호선"
    /** 이름에 들어 있으면 역 이름으로 보지 않는 말(묻는 말·가자는 말 등) */
    private val AN_DEUN = listOf("어디", "어딘", "어떤", "뭐", "무슨", "가까운", "탔", "가자", "가줘", "끝", "도착", "정거장", "남았", "몇")
    private val AN_IREUM = setOf("출구", "입구", "정류장", "터미널", "공항", "역", "여기", "거기", "저기", "지하철", "전철", "버스", "차", "택시", "열차", "기차", "집", "사무실", "어디", "뭐", "무슨역", "어느역", "어느", "무슨", "다음", "이번", "몇", "몇시", "지금")
    private val HOSEON_RE = Regex("([0-9]{1,2}|일|이|삼|사|오|육|륙|칠|팔|구)호선")
    private val JEULGYEO_MAL_RE = Regex("^(지금여기|지금자리|여기|이곳|이자리)(를|을|는)?(.{1,12}?)(으로|로|이라고|라고)(즐겨찾기에)?(담아|저장|기억)")   // 2.501.0
    private val ANNAE_MAN_RE = Regex("^(네|예|응|어|내)?(다시|좀|길)?안내(를|좀)*(해|하)?(주세요|주십시오|주실래요|줘|줄래|부탁[가-힣]*|세요|해주세요|시작해?|해)?요?$")   // 2.501.0
    private val TAN_YEOK_RE = Regex("^(?:$HOSEON_PAT)?(.+?)(?:역)?에서(?:$HOSEON_PAT)?(?:탔|탈거|탈게|탈께|탈래|탑니다|타요|타고|타)")
    private const val YEOGI_KKEUT = "(?:이야|야|이라고|라고|이라니까|라니까|입니다|이에요|예요|에요|이다|다|이거든|거든)?$"
    private val YEOGI_YEOK_RE = Regex("^(?:지금여기는|지금여기가|여기는|여기가|여긴|여기|지금역은|지금역이|지금은|지금이(?!대역|촌역|매역|수역|천역|태원역|문역)|지금|이번역은|이번역이|이번역)(?:$HOSEON_PAT)?(.+?)역$YEOGI_KKEUT")
    private val YEOGI_HOSEON_RE = Regex("^$HOSEON_PAT(.+?)역(?:이야|야|이라고|라고|이라니까|라니까|입니다|이에요|예요|에요)$")
    private val IBEON_YEOK_RE = Regex("^(?:이번역은|이번역이|이번역)(?:$HOSEON_PAT)?(.+?)(?:역)?$YEOGI_KKEUT")
    private val YEOGI_RE = Regex("^(?:지금여기는|지금여기가|여기는|여기가)(?:$HOSEON_PAT)?(.+?)$YEOGI_KKEUT")
    private val YEOK_BON_RE = Regex("^(?:$HOSEON_PAT)?(.+?)(?:역)?(?:이야|야|이요|요|입니다|이에요|예요|에요|에서탔어|에서탔다|에서탔습니다)?$")

    private fun gureum(z: String, re: Regex): String? {
        val m = re.find(z) ?: return null
        val n = m.groups[1]?.value ?: return null
        if (n.isEmpty() || n.length > 10 || AN_IREUM.contains(n) || AN_DEUN.any { n.contains(it) }) return null
        return n
    }

    /** 「6호선」「육 호선」 → "6호선" */
    fun hoseonMal(z: String): String? {
        val m = HOSEON_RE.find(z) ?: return null
        val w = m.groupValues[1]
        val su = mapOf("일" to "1", "이" to "2", "삼" to "3", "사" to "4", "오" to "5", "육" to "6", "륙" to "6", "칠" to "7", "팔" to "8", "구" to "9")
        return (su[w] ?: w) + "호선"
    }

    /** 「약수역에서 탔어」「6호선 약수에서 탔어」「약수역에서 탈 거야」 → "약수" */
    fun tanYeokMal(z: String): String? = gureum(z, TAN_YEOK_RE)

    /** 「여기는 삼각지역이야」「지금 약수역」「여기 6호선 용산역이라고」 → "삼각지". 역이나 호선이 없으면 「여기는/여기가」로 시작할 때만 */
    /** 2.516.9 (할일장 대클 7번, 아이폰과 같음) 「여기는 고속버스 터미널 역이야 약수역까지 가자」 → ("고속터미널", "약수역까지 가자") */
    fun yeogiGaja(z: String, won: String = ""): Pair<String, String>? {
        if (!z.contains("역")) return null
        val m = YEOGI_GAJA_RE.find(z) ?: return null
        val ap = m.value
        var dwi = z.substring(m.range.last + 1)
        if (won.isNotEmpty()) {
            var n = ap.length; var k = 0
            while (n > 0 && k < won.length) { if (!TTUK_BBAEGI.contains(won[k])) n--; k++ }
            val d2 = won.substring(k).trim(' ', ',', '.')
            if (d2.isNotEmpty()) dwi = d2
        }
        val dz = MalSajeon.ttuk(dwi)
        if (dz.length < 3 || listOf("가자", "가줘", "갈래", "갈게", "가려", "가야", "가고싶", "까지", "으로", "로가").none { dz.contains(it) }) return null
        val yeok = YEOGI_GAJA_YEOK_RE.find(ap)?.groupValues?.get(1) ?: return null
        return Pair(yeokByeolching(yeok), dwi)
    }
    private const val TTUK_BBAEGI = " \t\n.,!?~·'\""
    private val YEOGI_GAJA_RE = Regex("^(?:지금여기는|지금여기가|여기는|여기가|여긴|지금역은|지금은|이번역은)(.+?)역(?:이야|야|이고|인데|이라고|이니까|이거든|입니다|이에요|예요)")
    private val YEOGI_GAJA_YEOK_RE = Regex("^(?:지금여기는|지금여기가|여기는|여기가|여긴|지금역은|지금은|이번역은)(?:$HOSEON_PAT)?(.+?)역")
    /** 2.516.9 사람들이 부르는 역 이름 → 노선도 이름(아이폰과 같음) */
    fun yeokByeolching(y0: String): String {
        val y = y0.replace(" ", "")
        return mapOf("고속버스터미널" to "고속터미널", "강남고속터미널" to "고속터미널", "강남고속버스터미널" to "고속터미널", "서울고속버스터미널" to "고속터미널", "센트럴시티" to "고속터미널",
            "동서울터미널" to "강변", "동서울" to "강변", "서울역사" to "서울", "남부버스터미널" to "남부터미널", "김포공항역" to "김포공항", "인천공항" to "인천공항1터미널")[y] ?: y
    }

    fun yeogiMal(z: String, jihaAn: Boolean = false): String? {
        if (z.contains("역") || hoseonMal(z) != null) {
            gureum(z, YEOGI_YEOK_RE)?.let { return it }
            // 「6호선 용산역이라고」처럼 호선으로 시작해 알려 주시는 말(가자·가줘 같은 말은 받지 않음)
            gureum(z, YEOGI_HOSEON_RE)?.let { return it }
            // 2.502.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 「이번 역은 충무로」처럼 끝에 역을 붙이지 않으신 말
            return gureum(z, IBEON_YEOK_RE)
        }
        if (!jihaAn) return null
        return gureum(z, YEOGI_RE)
    }

    /** 타신 역을 여쭌 뒤의 대답 — 「약수역」「약수」「6호선 약수역이요」 */
    fun yeokMalBon(z: String): String? {
        if (listOf("아니", "아니요", "아니오", "아냐", "몰라", "모르겠어", "모르겠다", "모르겠습니다", "그만", "취소", "멈춰", "됐어").any { z.startsWith(it) }) return null
        return gureum(z, YEOK_BON_RE)
    }

    /** 2.48.0 (261015-A36, 이사장님 승인 2026-10-15 「1」) 차 부르기 단추 — 바로 걸지 않고 「○○에 전화할까요?」를 여쭙고 마이크를 엶. 네면 길눈이 겁니다.
     *  마이크를 쓸 수 없으면(허락 없음·통화 중·긴급통화 중) 예전처럼 곧장 겁니다(아이폰 2.77.0 kolMutgi 와 같음) */
    /** 2.502.0 (261206, 이사장님 승인 2026-12-06) 「역무원에게 전화」 단추 — 가까운 역(이름을 주면 그 역)을 찾아 「○○역 역무실에 전화할까요?」를 여쭙고 마이크를 엶 */
    internal fun yeokMutgi(yeokIreum: String? = null) {
        val w = Wichi.jigeum
        val mal = yeokIreum?.let { if (it.contains("역")) it else it + "역" } ?: ""
        when (val r = YeokJeonhwa.chatgi(mal, w?.let { it.lat to it.lon })) {
            is YeokJeonhwa.Gyeolgwa.Geolgi -> {
                Girok.namgi("yeok_jeonhwa_danchu", mapOf("ireum" to r.k.ireum))
                kolMutgi(r.k, r.mal)
            }
            is YeokJeonhwa.Gyeolgwa.Malman -> Sori.mal(r.mal, MalGeup.ANNAE)
        }
    }

    internal fun kolMutgi(k: NnKol.Kol, q: String? = null) {
        main.post {
            val c = ctx
            if (c == null || !MalDeutgi.heorakItda(c) || JeonhwaGamsi.jeonhwaJung || GinGeup.sangtae != GinGeupSangtae.EOPSEUM) {
                ChaBureugi.geolgi(k)
                return@post
            }
            hwaginBiugi()
            kolDaegi = k
            kolDaegiTtae = System.currentTimeMillis()
            val beon = kolDaegiTtae
            Girok.namgi("kol_mureum", mapOf("ireum" to k.ireum))
            malHuHagi((q ?: "${k.ireum}에 전화할까요?") + " 네 하시면 길눈이 겁니다.") {
                val a = hwalseong?.get()
                if (kolDaegi != null && kolDaegiTtae == beon && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
        }
    }

    /** 2.39.0 역 이름 없이 역만 찾는 말인가(아이폰 yeokMalMan 과 같음) — 「지하철로 가자」처럼 탈것을 고르는 말은 아님 */
    fun yeokMalMan(t: String): Boolean {
        var z = t.replace(" ", "")
        for (w in listOf("여기서", "이근처", "가까운", "가장", "제일", "근처", "주변", "좀")) z = z.replace(w, "")
        var roPutim = false
        for (sf in listOf("으로가자", "로가자", "에가자", "까지가자", "으로가줘", "로가줘", "가자", "가줘", "가고싶어", "찾아줘", "알려줘", "어디있어", "어디야", "어디", "으로", "로", "에", "까지", "은", "는")) {
            if (z.endsWith(sf) && z.length > sf.length) {
                if (sf.startsWith("로") || sf.startsWith("으로")) roPutim = true
                z = z.dropLast(sf.length)
                break
            }
        }
        if (z in listOf("역", "전철역", "지하철역", "지하철타는곳", "전철타는곳")) return true
        return !roPutim && z in listOf("전철", "지하철")
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 네·아니오를 기다리던 물음(목적지 바꾸기·콜 걸기·점지도·후보·비슷한 곡)을 비움(아이폰 hwaginBiugi 와 같음) */
    /** 2.516.18 열한째 과제 가실 곳 하나로 연결하기(이사장님 12-31 16:20 「1」, 두 폰 같음) — 찾은 곳을 여쭙던 말만 거둠 */
    fun chajeunMureumBiugi() { mokjeokDaegi = null; jasehiDaegi = null; chatgeunSedae += 1 }

    private fun hwaginBiugi() {
        mureumChoGihwa()
        YeojeongMal.mureumBiugi()
        Bangsong.biseutQ = null
        ChaBureugi.mureumBiugi()   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 차 부르기의 물음(다음 수단·복지카드 메일)도 거둠(아이폰과 같음)
        Iljeong.mureumBiugi()      // 2.81.0 일정의 물음도 거둠
    }

    /** 2.81.0 (261027-A69, 이사장님 승인 2026-10-27) 일정이 여쭙고(떠날 시각 — 길 안내를 시작할까요) 마이크를 한 번 엶. 일정의 물음은 남겨 두고 다른 물음만 비움 */
    fun iljeongMutgi(q: String) {
        main.post {
            mureumChoGihwa()
            YeojeongMal.mureumBiugi()
            ChaBureugi.mureumBiugi()
            val beon = Iljeong.mureumBeon
            malHuHagi(q) {
                val c = ctx
                val a = hwalseong?.get()
                if (c != null && Iljeong.mureumBeon == beon && Iljeong.mureumItda && sangtae == MalSangtae.SWIM && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1
                    yeolgi(true)
                }
            }
        }
    }

    // MARK: 부르기

    /** 말로 하기 단추·이어폰 단추 길게 */
    fun dudeurim() {
        main.post {
            if (ctx == null) return@post
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 전화 중이면 단추를 누르셔도 아무 말 없이 마이크를 열지 않음(아이폰과 같음)
            if (JeonhwaGamsi.jeonhwaJung) {
                Girok.namgi("malhagi_jeonhwa", mapOf("dan" to "dudeurim"))
                return@post
            }
            if (sangtae == MalSangtae.DEUTNEUN) {
                chwiso()
                Eum.naegi(EumJong.TTAENG)
                return@post
            }
            gidarimBeorigi("bureum")   // 2.105.0 (아이폰 2.140.0과 같음) 대답을 기다리는 중에 부르시거나 단추를 누르시면 기다리던 대답은 버리고 새 말씀을 따름
            jadongYeolim = 0
            dasiHanbeon = false
            makhimYeonsok = 0; jadongSwim = false   // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21, 아이폰 2.103.0과 같음) 단추를 직접 누르시면 쉬던 저절로 듣기를 풂
            ijeonMal = Sori.majimak
            gakkaunYeokGaengsin()   // 2.27.0 아이폰 2.12.5 — 가까운 역 이름을 받아쓰기에 미리 알려 줌
            yeolgi(true)
        }
    }

    // 2.31.0 (261009-A19, 이사장님 승인 2026-10-09 남산, 아이폰 2.60.0과 같음) 길 찾기 편집창에 글자를 넣으시는 중 — 마이크 듣기를 쉼
    //   (말을 잘못 알아들어 목적지가 정해졌다 풀렸다 하며 편집창이 사라졌다 나타나 커서가 옆으로 밀리던 일). 5분이 지나면 저절로 풂
    private var pyeonjipTtae = 0L
    val pyeonjipJung: Boolean get() = pyeonjipTtae > 0 && System.currentTimeMillis() - pyeonjipTtae < 300_000

    fun pyeonjipSijak() {
        if (pyeonjipJung) return
        pyeonjipTtae = System.currentTimeMillis()
        if (sangtae == MalSangtae.DEUTNEUN) chwiso()
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 알아보던 명령의 대답이 편집을 시작한 뒤에 오면 조용히 버림(아이폰과 같음)
        if (sangtae == MalSangtae.ARABONEUN) { sedae += 1; araboGidarim = 0; bakkum(MalSangtae.SWIM) }
        Girok.namgi("pyeonjip", mapOf("on" to true))
    }

    fun pyeonjipKkeut() {
        if (pyeonjipTtae == 0L) return
        pyeonjipTtae = 0L
        Girok.namgi("pyeonjip", mapOf("on" to false))
    }

    /** 화면이 가려지면 마이크를 닫음(안드로이드는 뒤에서 마이크를 못 씀) */
    fun meomchum() {
        if (sangtae == MalSangtae.DEUTNEUN) chwiso()
    }

    private fun yeolgi(sori: Boolean) {
        val c = ctx ?: return
        if (GinGeup.sangtae != GinGeupSangtae.EOPSEUM) return   // 2.6.0 긴급통화 중에는 마이크를 통화에 내어 줌(아이폰과 같음)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 전화 중이면 어떤 길로도 마이크를 열지 않음(이어 듣기·하이 길눈·단추 모두, 아이폰과 같음)
        if (JeonhwaGamsi.jeonhwaJung) {
            if (sangtae == MalSangtae.DEUTNEUN) chwiso()
            jadongYeolim = 0
            Girok.namgi("malhagi_jeonhwa", mapOf("dan" to "yeolgi"))
            return
        }
        if (!MalDeutgi.heorakItda(c)) {
            val a = hwalseong?.get()
            if (a == null || a.isFinishing) {
                malHam("말로 하기에는 마이크 허락이 필요합니다. 폰 설정의 앱, 길눈, 권한에서 마이크를 허용해 주십시오.")
                return
            }
            a.maikHeorak { ok ->
                if (ok) yeolgi(sori)
                else SeoljeongDanyeo.mureum(a, SeoljeongDanyeo.Jong.MAIK, "말로 하기에는 마이크 허락이 필요합니다.")   // 2.507.0
            }
            return
        }
        // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21, 아이폰 2.103.0과 같음) 마이크가 잇달아 막혀 쉬는 중이면 저절로는 열지 않음(말로 하기 단추를 누르시면 풀림)
        if (jadongYeolim > 0 && jadongSwim) {
            jadongYeolim = 0
            Girok.namgi("maik_gidarim", mapOf("iyu" to "makhim_swim"))
            return
        }
        if (!MalDeutgi.sseulSuItda(c)) {
            Girok.namgi("myeong_yeolgi", mapOf("ok" to false, "why" to "eopseum"))
            malHam("이 폰에서는 받아쓰기를 쓸 수 없습니다. 구글 음성 인식이 켜져 있는지 확인해 주십시오.")
            return
        }
        Sori.meomchugi()   // 명령 먼저 — 하던 말을 멈춤
        sedae += 1
        val sd = sedae
        bakkum(MalSangtae.DEUTNEUN)
        val yeol: () -> Unit = { if (sd == sedae && sangtae == MalSangtae.DEUTNEUN) maikYeolgi(sd) }
        // 2.33.0 (261010-A21, 이사장님 승인 2026-10-10) 대답 뒤 이어 들을 때도 딩동 대신 「네」(10월 1일 결정 — 말소리를 끈 분만 딩동, 아이폰과 같음)
        if (sori && neMal) {   // 2.513.0 (아이폰과 같음) 말소리를 켜든 끄든 모두 같은 소리
            malHuHagi("네", yeol)   // 아이폰 2.30.0 딩동 대신 또렷한 「네」 — 다 말한 뒤 곧바로 엶
        } else if (sori) {
            Eum.naegi(EumJong.DINGDONG)   // 이제 말씀하십시오(말소리를 끈 분, 되물은 뒤)
            main.postDelayed({ yeol() }, 550)
        } else {
            main.postDelayed({ yeol() }, 150)
        }
    }

    /** 「네」·「잠깐만 기다려 주세요」를 목소리로 하는가 — 2.513.0부터 모두 소리(두 음·한 음)로 */
    private val neMal = false
    private fun maikYeolgi(sd: Int) {
        val c = ctx ?: return
        if (JeonhwaGamsi.jeonhwaJung) { chwiso(); return }   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「네」를 말하는 사이에 전화가 왔으면 열지 않음
        Sori.deutgiSijak()
        val gidarim = if (jadongYeolim > 0) 10 else 6   // 되물은 뒤에는 10초 기다림
        MalDeutgi.doumMal = doumMal()   // 2.27.0 가까운 역·즐겨찾기(안드로이드 13 이상에서 받아쓰기에 미리 알려 줌)
        val ok = MalDeutgi.deutgi(c, gidarim) { alts, why -> deureum(sd, alts, why) }
        Girok.namgi("myeong_yeolgi", mapOf("ok" to ok))
        if (!ok) {
            Sori.deutgiKkeut()
            bakkum(MalSangtae.SWIM)
            malHam(maikMotMal())
        }
    }

    // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 마이크를 열지 못했을 때의 말 — 화면이 꺼졌거나 길눈이 뒤에 있으면(이어폰 단추 길게 누르기 등) 화면을 켜시라고
    private fun maikMotMal(): String {
        val a = hwalseong?.get()
        val ap = a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.RESUMED)
        return if (ap) "지금은 마이크를 열지 못했습니다. 잠시 뒤 다시 해 주십시오."
            else "지금은 마이크를 열지 못했습니다. 화면을 켜신 뒤 다시 눌러 주십시오."
    }

    private fun chwiso() {
        MalDeutgi.meomchugi()
        Sori.deutgiKkeut()
        sedae += 1
        jadongYeolim = 0
        bakkum(MalSangtae.SWIM)
    }

    /** 듣는 중 경고가 옴 — 경고부터(아이폰과 같음) */
    private fun gyeonggoOm() {
        if (sangtae != MalSangtae.DEUTNEUN) return
        Girok.namgi("myeong_gyeonggo")
        chwiso()
    }

    /** 명령을 다 들었음 */
    private fun deureum(sd: Int, alts0: List<String>, why: String?) {
        Sori.deutgiKkeut()
        Girok.namgi("myeong_deureum", mapOf("su" to alts0.size, "why" to why))
        if (sd != sedae || sangtae != MalSangtae.DEUTNEUN) return
        val alts = alts0.map { beonhoSutja(it.trim()) }.filter { it.isNotEmpty() }
        if (why != null) {
            bakkum(MalSangtae.SWIM)
            jadongYeolim = 0
            malHam(when (why) {
                "heorak" -> "말로 하기에는 마이크 허락이 필요합니다. 폰 설정의 앱, 길눈, 권한에서 마이크를 허용해 주십시오."
                "tongsin" -> "받아쓰기 서비스에 연결하지 못했습니다. 통신을 확인하시고 다시 해 주십시오."
                else -> maikMotMal()   // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 화면이 꺼져 있으면 화면을 켜시라고
            })
            return
        }
        // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21, 아이폰 2.103.0과 같음) 소리가 하나도 들어오지 않음(받아쓰기가 소리 크기를 한 번도 알려 주지 않았거나 바닥값)
        if (alts.isEmpty() && MalDeutgi.majimakKeugi <= -2f) {
            makhimYeonsok += 1
            if (makhimYeonsok >= 2) {
                jadongSwim = true
                Girok.namgi("maik_makhim_yeonsok", mapOf("su" to makhimYeonsok))
                if (System.currentTimeMillis() - makhimMalTtae > 600_000L) {
                    makhimMalTtae = System.currentTimeMillis()
                    Girok.namgi("maik_makhim", mapOf("dan" to "yeonsok_allim"))
                    bakkum(MalSangtae.SWIM)
                    jadongYeolim = 0
                    dasiHanbeon = false
                    // 2.77.0 (261025-A65, 아이폰 2.110.0과 같음) 막힌 까닭을 실제대로 — 다른 앱이 소리를 쓰는 중이면 그렇다고
                    val dareun = (hwalseong?.get()?.getSystemService(android.content.Context.AUDIO_SERVICE) as? android.media.AudioManager)?.isMusicActive == true && (Bangsong.jong == BangsongJong.EOPSEUM || Bangsong.meomchum)
                    malHam(if (dareun) "다른 앱이 소리를 쓰고 있어 마이크에 소리가 들어오지 않습니다. 다른 앱의 소리를 멈추신 뒤 말씀해 주십시오. 그때까지 저절로 듣지 않습니다. 다시 하시려면 말로 하기 단추를 누르십시오."
                           else "마이크에 소리가 들어오지 않습니다. 이어폰이나 블루투스 연결을 살펴 주십시오. 그때까지 저절로 듣지 않습니다. 다시 하시려면 말로 하기 단추를 누르십시오.")
                    return
                }
            }
        } else if (alts.isNotEmpty()) {
            makhimYeonsok = 0; jadongSwim = false
        }
        if (alts.isEmpty() && GeonuiEngine.jinhaengJung) {
            // 2.106.0 (261126, 아이폰 2.141.0과 같음) 건의를 받아 적는 중에 말씀이 끊기면 — 받아 적은 것을 읽어 드리고 보낼지 여쭘
            bakkum(MalSangtae.SWIM)
            val (m, ieo) = GeonuiEngine.chimmuk()
            dapHagi(sd, m, ieo)
            return
        }
        if (alts.isEmpty()) {
            // 2.38.0 소리 크기·말소리 길이·막힘으로 끝냈는지도 남김(아이폰 2.66.0과 같음)
            Girok.namgi("maik_makhim", mapOf("dan" to "myeongryeong", "dasi" to dasiHanbeon,
                "keugi" to Math.round(MalDeutgi.majimakKeugi * 10) / 10.0, "malcho" to Math.round(MalDeutgi.majimakMalCho * 10) / 10.0,
                "makhim" to MalDeutgi.majimakMakhim))
            bakkum(MalSangtae.SWIM)
            if (jadongYeolim > 0) {
                // 저절로 연 마이크에 말씀이 없으면 조용히 닫음
                jadongYeolim = 0
                if (!neMal) Eum.naegi(EumJong.TTAENG)
                return
            }
            if (!dasiHanbeon) {
                // 아이폰 2.30.0 한 번만 「다시 한번 말씀해 주세요」 하고 한 번 더 들음
                dasiHanbeon = true
                if (neMal) {
                    bakkum(MalSangtae.DEUTNEUN)
                    malHuHagi("다시 한번 말씀해 주세요") { if (sd == sedae && sangtae == MalSangtae.DEUTNEUN) maikYeolgi(sd) }
                } else {
                    yeolgi(true)   // 말소리를 끄셨으면 딩동으로 다시 말씀하실 차례를 알림
                }
                return
            }
            // 그래도 못 들으면 조용히 물러남
            dasiHanbeon = false
            if (!neMal) Eum.naegi(EumJong.TTAENG)
            Girok.namgi("dap_kkeut", mapOf("mureoNam" to true))
            return
        }
        dasiHanbeon = false
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 「하이 길눈」만 들렸으면(대답을 못 들어 한 번 더 부르심) 명령으로 치지 않고 「네」 하고 다시 들음(아이폰 2.12.3과 같음)
        if (alts.any { HaiGilnun.bureumMal(it) && MalSajeon.ttuk(it).length <= 6 }) {
            Girok.namgi("hai_dasi")
            bakkum(MalSangtae.SWIM)
            yeolgi(true)
            return
        }
        // 2.106.0 (261126, 아이폰 2.141.0과 같음) 건의와 소감 말하기 — 받아 적는 중이면 명령으로 풀지 않고 그대로 받아 적음
        if (GeonuiEngine.jinhaengJung) {
            bakkum(MalSangtae.SWIM)
            val r = GeonuiEngine.deureum(alts)
            if (r == null) { jadongYeolim += 1; yeolgi(true) }   // 소리 없이(딩동만) 다시 들어 이어 받아 적음
            else dapHagi(sd, r.first, r.second)
            return
        }
        // 2.17.0 말씀이 있으면 이어 듣기를 새로 셈, 「됐어」면 그침, 같은 말 세 번이면 부드럽게 끊음
        val zz = MalSajeon.ttuk(alts[0])
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 한 마디(맞장구·잡소리)는 새 대화로 치지 않아 이어 듣기 셈을 새로 하지 않음(아이폰과 같음)
        if (!geunyangMal(zz)) ieoSu = 0
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「배차됐어」「배차 됐어」「배차되었어」는 대화 끝이 아니라 배차 대답으로(차 부르기가 먼저 받음, 아이폰과 같음)
        if (!baechaDapMal(alts) && zz in setOf("됐어", "됐어요", "됐습니다", "고마워", "고마워요", "고맙습니다", "알았어", "알겠어", "이제됐어", "충분해")) {
            ieoGeumman = true
            hwaginBiugi()   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 대화를 마치면 묻던 목적지·콜 확인도 비움
            dapHagi(sd, if (Seoljeong.hiGilnun) "네, 필요하시면 하이 길눈이라고 불러 주십시오." else "네, 필요하시면 말로 하기 단추를 눌러 주십시오.", false)
            return
        }
        // 2.514.0 (아이폰과 같음) 카메라 눈에 거듭 물으시는 것과 2분이 지난 말은 세지 않음
        if (System.currentTimeMillis() - choegeunT > 120000 || KameraNunIl.jagiMal(zz)) choegeunMal.clear()
        choegeunT = System.currentTimeMillis()
        choegeunMal.add(zz)
        if (choegeunMal.size > 3) choegeunMal.removeAt(0)
        if (choegeunMal.size == 3 && choegeunMal.toSet().size == 1 && zz.length > 1) {
            choegeunMal.clear()
            ieoGeumman = true
            // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 부르실 → 요청하실
            dapHagi(sd, "제가 원하시는 답을 드리지 못한 것 같습니다. 죄송합니다. 다르게 말씀해 주시거나, 보아드림 서비스로 현장영상해설사에게 물어보실 수 있습니다.", false)
            return
        }
        deureunMal = alts[0]
        bakkum(MalSangtae.ARABONEUN)
        deureunTtae = System.currentTimeMillis()
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「알아보는 중입니다」는 말씀을 마치신 때부터 3초 — 그 사이 어떤 대답이든 나오면 하지 않음(아이폰과 같음)
        araboGidarim = sd
        main.postDelayed({
            if (sd == sedae && araboGidarim == sd && sangtae == MalSangtae.ARABONEUN) {
                araboGidarim = 0
                // 2.105.0 (아이폰 2.140.0과 같음) 말소리를 켜 두셨으면 1초에 「잠깐만 기다려 주세요」를 이미 했으므로 하지 않음(말이 겹치지 않게)
                if (!neMal) Sori.mal("알아보는 중입니다.", MalGeup.JEONGBO)
            }
        }, 3000)
        // 2.516.18 (이사장님 12-29 20시 20분 「그래」, 아이폰과 같음) 부름말 없이 저절로 연 마이크로 들어온 말인가
        ieoMal = jadongYeolim > 0 && !alts.joinToString("").contains("길눈")
        if (neMal) {
            // 아이폰 2.31.0 결과가 1초 안에 나오면 곧바로, 1초 넘게 걸릴 때만 「잠깐만 기다려 주세요」
            var malSijak = false
            var malKkeut = false
            var dap: Pair<String, Boolean>? = null
            main.postDelayed({
                if (sd == sedae && dap == null) {
                    malSijak = true
                    malHuHagi("잠깐만 기다려 주세요") {
                        malKkeut = true
                        dap?.let { dapHagi(sd, it.first, it.second) }
                    }
                }
            }, 1000)
            cheori(alts) { t, mutneun ->
                if (sd == sedae && dap == null) {
                    dap = t to mutneun
                    if (araboGidarim == sd) araboGidarim = 0   // 2.32.0 대답이 나왔으니 「알아보는 중입니다」는 하지 않음
                    if (!malSijak || malKkeut) dapHagi(sd, t, mutneun)
                }
            }
            return
        }
        // 말소리를 끄신 분 — 다 들으면 땡, 그 뒤에 톡백으로 결과
        Eum.naegi(EumJong.TTAENG)
        var han = false
        cheori(alts) { t, mutneun ->
            if (!han) {
                han = true
                if (araboGidarim == sd) araboGidarim = 0   // 2.32.0 대답이 나왔으니 「알아보는 중입니다」는 하지 않음
                main.postDelayed({ dapHagi(sd, t, mutneun) }, 350)
            }
        }
    }

    /** 대답하고, 묻는 말이면 마이크를 한 번만 저절로 엶 */
    /** 2.94.0 (261120-A82, 이사장님 승인 2026-11-20 「1」) 길눈이 일하는 중인가 — 길 안내(도착 전)·점지도 걷기·되짚어 나가기·말로 그린 길·신호기 찾기·카메라 눈(문 찾기·글자 읽기 등) */
    val ilhaneunJung: Boolean get() {
        val y = YeojeongEngine.jigeum
        if (y != null && y.danggye != Danggye.DOCHAK) return true
        if (JeomEngine.georeoJung || JeomEngine.tagoGaneunJung) return true
        if (DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE || MalgilEngine.geotneun || SinhogiEngine.chatneunJung) return true
        if (Kamera.juin != null) return true
        return false
    }

    /** 2.94.0 「지금 ○○로 가는 중입니다. △△로 바꿀까요?」를 여쭌 곳과 때 — 같은 곳은 5분 안에 다시 여쭙지 않음 */
    private val bakkumMureum = HashMap<String, Long>()
    /** 2.94.0 「목적지 바꿔」라고 하신 때 — 이때 말씀하신 곳은 5분 안이라도 여쭘 */
    private var bakkumCheongTtae = 0L

    /** 2.504.0 (이사장님 12-12 14시 40분 「항공사 이름만 나오고 30초에서 1분 걸린다는 말 이후로는 아무 변화가 없다」, 아이폰과 같음)
     *  늦게 오는 대답(비행기표 한꺼번에 찾기 결과) — 첫 대답 뒤라 버려지던 것을 따로 말씀드림. 말씀하시는 중이면 끝날 때까지(최대 40초) 기다림 */
    fun nujeunDap(t: String, mutneun: Boolean = true, beon: Int = 0) {
        main.post {
            if ((sangtae == MalSangtae.DEUTNEUN || sangtae == MalSangtae.ARABONEUN) && beon < 20) {
                main.postDelayed({ nujeunDap(t, mutneun, beon + 1) }, 2000)
            } else {
                Girok.namgi("nujeun_dap", mapOf("gil" to t.length, "gidarim" to beon))
                sedae += 1
                // 표 예매 묻고 답하기 뒤의 첫 결과 — 「예매 가능성을 확인하고 예매를 시작하겠습니다」(이사장님 스토리 11)
                var m = t
                if (pyoSijakTtae > 0 && System.currentTimeMillis() - pyoSijakTtae < 200000L) { pyoSijakTtae = 0L; m = "예매 가능성을 확인하고 예매를 시작하겠습니다. $t" }
                dapHagi(sedae, m, mutneun)
            }
        }
    }
    /** 오래 걸리는 일의 중간 알림 — 말씀하시는 중이면 건너뜀 */
    fun jungganMal(t: String) {
        main.post { if (sangtae == MalSangtae.SWIM) { Girok.namgi("junggan_mal"); Sori.mal(t, MalGeup.JEONGBO) } }
    }

    /** 2.504.0 (261213-A111, 이사장님 2026-12-13 15시 18분 「1」, 아이폰 chajeunGoreugi 와 같음) 찾은 결과에서 고르기
     *  ①번호만(「1번」), 내용만(「대한항공 10시」, 「10시 거」), 둘 다(번호를 따름) — 「1번」이 곳 찾기로 빠지던 일
     *  ②찾은 뒤 「예매해 줘」만 하시면 새 표 묻기를 시작하지 않고 찾은 결과를 지킨 채 무엇을 고를지 여쭘 — 찾은 결과가 지워지던 일 */
    private fun chajeunGoreugi(z: String, dap: (String, Boolean) -> Unit): Boolean {
        // 2.504.0 (261213-A114, 이사장님 16시 9분 「1」, 아이폰과 같음) 예매 창이 열려 있으면 — 끝내는 말은 창 닫기, 번호·회원·비회원은 창 안의 고르기로만
        val yd = YemaeDoumi
        // 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 하나씩 고르는 화면의 말(아이폰과 같음) — 번호, 이름, 다시, 앞으로, 그만
        if (yd.pan == null && TxGyeolje.hanjung) return TxGyeolje.mal(z, dap)   // 2.516.25 시외버스 결제
        if (yd.pan == null && YbGyeolje.hanjung) return YbGyeolje.mal(z, dap)   // 2.516.25 비행기 결제를 여쭙는 동안 — 상관없는 말씀은 전처럼 그 기능으로
        if (yd.gandan && (yd.pan != null || yd.gari.isNotEmpty())) {
            val p = yd.pan
            if (z.contains("다시") && !z.contains("전체")) { dap("", false); yd.dasiDeutgi(); return true }
            if (z.contains("돌아가") || z.contains("이전") || z.contains("뒤로")) {
                if (if (p != null) p.dwiro != null else yd.dwiIt) { dap("", false); yd.dwiroGagi() } else dap("여기가 처음입니다. 번호로 골라 주십시오.", true)
                return true
            }
            if (z.length <= 10 && (z.contains("그만") || z.contains("예매끝") || z.contains("취소") || z.contains("닫"))) { dap("", false); yd.geumanDugi(); return true }
            // 2.516.4 과제 15 탈것 판 — 차로 가신다는 말은 바로 차 안 안내, 보기에 없는 말은 판을 닫고 보통 말로 받음(갇히지 않게)
            val tm = talgotMok
            if (p != null && p.jemok == "탈것" && tm != null) {
                if (charoMal(z)) { dap("", false); talgotCha(tm, z.contains("택시")); return true }
                var t0 = z
                for ((h, n) in listOf("일번" to "1번", "이번" to "2번", "삼번" to "3번", "사번" to "4번", "오번" to "5번")) if (t0.startsWith(h)) { t0 = n + t0.drop(2); break }
                val beonho = Regex("^([0-9]{1,2})(번|$)").containsMatchIn(t0)
                val ireumMat = p.gari.any { g -> val w = g.substringBefore(",").replace(" ", ""); w.length >= 2 && t0.contains(w) }
                if (!beonho && !ireumMat && !z.contains("예매") && !motDeureumMal(z)) {
                    Girok.namgi("talgot_pan_dakgi", mapOf("mal" to z.take(20)))
                    YemaeDoumi.pan = null; talgotMok = null
                    hwalseong?.get()?.cheotHwamyeonEuro(null)
                    return false
                }
            }
            if (p != null && !p.mokrok) {
                var t = z
                for ((h, n) in listOf("일번" to "1번", "이번" to "2번", "삼번" to "3번", "사번" to "4번", "오번" to "5번")) if (t.startsWith(h)) { t = n + t.drop(2); break }
                // 2.516.20 (이사장님 2027-01-01 12시 33분 승인, 아이폰과 같음) 떠나는 시각 판에서 「1번」이 「일본」으로 들린 말, 「이어서 하자」
                val siganPanIda = p.jemok == "떠나는 시각"
                if (siganPanIda && (t == "일본" || t.startsWith("일본예매") || t.startsWith("일본으로"))) t = "1번" + t.drop(2)
                if (siganPanIda && z.length <= 8 && (z.startsWith("이어서") || z.startsWith("계속"))) { siganIlgeun = minOf(5, p.gari.size); dap(yd.panMal(p), true); return true }
                // 2.516.21 「다음」·「더 들려줘」 — 다음 번호들
                if (siganPanIda && z.length <= 8 && (z == "다음" || listOf("다음거", "다음번", "더들", "더알려", "더읽", "더말").any { z.startsWith(it) })) { siganDaeum(p, dap); return true }
                var n: Int? = Regex("^([0-9]{1,2})(번|$)").find(t)?.groupValues?.get(1)?.toIntOrNull()
                if (n == null) { val i = p.gari.indexOfFirst { g -> val w = g.substringBefore(",").replace(" ", ""); w.length >= 2 && t.contains(w) }; if (i >= 0) n = i + 1 }
                if (n != null && n >= 1 && n <= p.gari.size) { dap(if (siganPanIda) "" else "${n}번을 골랐습니다.", false); yd.panGol(n - 1); return true }
                if (motDeureumMal(z)) { dap("", false); yd.dasiDeutgi(); return true }
                // 2.516.18 (이사장님 12-29 18시 47분, 아이폰과 같음) 예약할 곳 고르는 중 「다음」·「태백산맥 찾아 줘」 — 목록에 붙잡아 두지 않음
                if ((p.jemok == "예약할 곳" || p.jemok == "예약 없음") && YeyakDoumi.goreugiMal(z, dap)) return true
                if (z.length <= 12 && !z.contains("예매") && !z.contains("시") && !z.contains("가자")) { dap("알아듣지 못했습니다. " + yd.panMal(p), true); return true }
            }
        }
        // 2.504.0 (261213-A115, 이사장님 16시 17분 「1」, 아이폰과 같음) 「예약센터에 전화해 줘」 — 고르신 편의 항공사 예약센터로, 말할 내용을 먼저 들려 드리고 여쭘
        val mg = HanggongJosa.majimakGoreun
        if (mg != null && System.currentTimeMillis() - mg.second < 1800000L && z.contains("전화") && listOf("예약센터", "예매", "항공사", "고객센터", "전화로").any { z.contains(it) }) {
            val beon = HanggongJosa.yeyakJeonhwa[mg.first.hoesa]
            if (beon != null) {
                val hj0 = HanggongJosa
                val n = hj0.nal
                val nalMal = if (n.length == 8) "${n.substring(4, 6).toInt()}월 ${n.substring(6, 8).toInt()}일" else "그날"
                val beonMal = if (beon.length == 8) beon.substring(0, 4) + " " + beon.substring(4) else beon
                Girok.namgi("josa_jeonhwa", mapOf("hoesa" to mg.first.hoesa))
                kolMutgi(NnKol.Kol("${mg.first.hoesa} 예약센터", beon, "비행기 예매"),
                    "${mg.first.hoesa} 예약센터 ${beonMal}로 예매하실 수 있습니다. 연결되면 시각장애인이라고 먼저 말씀하시고, $nalMal ${hj0.chul}에서 ${hj0.dochak} 가는 ${hj0.siganMal(mg.first.sigan)} 편, 어른 1명, 장애인 할인으로 해 달라고 말씀하십시오. 공항에서 도움이 필요하시면 그것도 함께 청하십시오. ${mg.first.hoesa} 예약센터에 전화할까요?")
                return true
            }
        }
        if (yd.chapyeon != null && yd.web?.isAttachedToWindow == true) {
            val kkeunMal = listOf("예매끝", "예매그만", "예매취소", "예매닫", "창닫", "닫아", "닫기", "그만").any { z.contains(it) } && z.length <= 10
            if (kkeunMal) {
                Girok.namgi("yemae_mal_dakgi", emptyMap())
                yd.dakgi()
                dap(if (yd.chapyeon == null) "예매 창을 닫았습니다." else "", false)
                return true
            }
            // 2.504.0 (261213-A120, 아이폰 I119와 같음) 탑승객 칸 — 「채워 줘」·「직접 할게」를 말로
            if (yd.seungaekMureum) {
                if (z.contains("채워") || z.contains("내정보") || z.contains("채우기")) { Girok.namgi("yemae_mal_seungaek", mapOf("chaeum" to true)); dap("", false); yd.seungaekChaeugi(); return true }
                if (z.contains("직접")) { Girok.namgi("yemae_mal_seungaek", mapOf("chaeum" to false)); dap("", false); yd.seungaekJikjeop(); return true }
            }
            // 2.504.0 (261214-A120, 아이폰 I119와 같음) 버스 자리를 말로 — 「5번」이 「지금은 예매 창이 열려 있습니다」로 막히던 일
            if (yd.jariDangye && yd.binjari.isNotEmpty()) {
                val n: Int? = Regex("^[0-9]{1,2}").find(z)?.value?.toIntOrNull() ?: if (z.contains("앞") || z.contains("아무") || (yd.chapyeon?.jong == "siwoe" && z.contains("옆"))) yd.binjari.first() else null
                if (n != null) {
                    if (n in yd.binjari) {
                        Girok.namgi("yemae_mal_jari", mapOf("n" to n))
                        dap("${n}번 자리를 잡습니다.", false)
                        yd.jariGoreugi(n)
                    } else {
                        dap("${n}번은 빈 자리가 아닙니다. 빈 자리는 " + yd.binjari.take(8).joinToString(", ") { "${it}번" } + (if (yd.binjari.size > 8) " 들입니다." else "입니다.") + " 몇 번 자리에 앉으시겠습니까?", true)
                    }
                    return true
                }
            }
            if (yd.gari.isNotEmpty()) {
                val gol: String? = when {
                    z.contains("비회원") -> yd.gari.firstOrNull { it.contains("비회원") }
                    z.contains("회원") -> yd.gari.firstOrNull { it.contains("회원") && !it.contains("비회원") }
                    // 2.504.0 (261213-A118) 여객선 배 고르기 — 「7시 50분」, 「13시 40분 배」
                    yd.gari.firstOrNull()?.endsWith(" 배") == true && Regex("[0-9]{1,2}시").containsMatchIn(z) -> {
                        val m = Regex("([0-9]{1,2})시(([0-9]{1,2})분)?").find(z); val h = m?.groupValues?.get(1)?.toIntOrNull() ?: -1; val mi = m?.groupValues?.get(3)?.toIntOrNull() ?: 0
                        val pm = z.contains("오후") || z.contains("저녁") || z.contains("밤")
                        listOf(String.format("%02d:%02d 배", if (pm && h < 12) h + 12 else h, mi), String.format("%02d:%02d 배", h + 12, mi)).firstNotNullOfOrNull { hb -> yd.gari.firstOrNull { it == hb } }
                    }
                    Regex("^([0-9]{1,2})").containsMatchIn(z) -> Regex("^([0-9]{1,2})").find(z)?.groupValues?.get(1)?.toIntOrNull()?.let { n -> if (n >= 1 && n <= yd.gari.size) yd.gari[n - 1] else null }
                    // 2.504.0 (261213-A117) 노랑풍선 할인·결제 — 「중증」·「동반자」·「경증」·「할인 없이」·「결제하기」를 말로
                    z.contains("결제") -> yd.gari.firstOrNull { it == "결제하기" }
                    // 2.504.0 (261213-A119, 아이폰 I118과 같음) 노랑풍선 화면 글자는 「1-3급 장애인」·「동반보호자」 — 본인 할인은 동반·보호자 말이 없는 줄에서만
                    // 2.504.0 (261213-A120, 아이폰 I119와 같음, 8개 항공사 할인 칸을 모아 맞춤)
                    z.contains("동반") || z.contains("보호자") -> yd.gari.firstOrNull { g -> (g.contains("동반") || g.contains("보호자")) && g.contains("장애") && !g.contains("국가유공") && !g.contains("상이") && !g.contains("소아") }
                    z.contains("경증") || z.contains("심하지않") -> yd.gari.firstOrNull { g -> halinBonin(g) && Regex("경증|심하지|[45]\\s*[-~]\\s*6\\s*급").containsMatchIn(g) } ?: yd.gari.firstOrNull { Regex("장애인\\s*본인").containsMatchIn(it) }
                    z.contains("중증") || z.contains("심한") || z.contains("장애인") || z.contains("본인") -> yd.gari.firstOrNull { g -> halinBonin(g) && Regex("중증|심한|1\\s*[-~]\\s*[34]\\s*급").containsMatchIn(g) && !Regex("경증|심하지|[45]\\s*[-~]\\s*6\\s*급").containsMatchIn(g) } ?: yd.gari.firstOrNull { Regex("장애인\\s*본인").containsMatchIn(it) }
                    z.contains("할인없") || z.contains("일반") || z == "성인" -> yd.gari.firstOrNull { it.endsWith(")성인") }
                    else -> null
                }
                if (gol != null) {
                    Girok.namgi("yemae_mal_goreum", mapOf("gol" to gol))
                    dap("${gol}을 고릅니다.", false)
                    yd.gilGoreugi(gol)
                    return true
                }
            }
            // 2.504.0 (261213-A117) 약관 동의를 말로 — 「동의」, 「동의해」
            if (yd.dongui && z.contains("동의") && !z.contains("안") && !z.contains("않")) {
                Girok.namgi("yemae_mal_dongui", emptyMap())
                dap("동의합니다.", false)
                yd.donguiHagi()
                return true
            }
            if (Regex("^[0-9]{1,2}번?").containsMatchIn(z) || Regex("[0-9]{1,2}시").containsMatchIn(z)) {
                dap("지금은 ${yd.chapyeon?.ireum ?: ""} 예매 창이 열려 있습니다." + (if (yd.gari.isEmpty()) "" else " 화면 위 고르기는 ${yd.gari.joinToString(", ")} 가운데 말씀해 주십시오.") + " 다른 편을 고르시려면 먼저 예매 끝이라고 말씀하십시오.", true)
                return true
            }
            // 2.509.0 (261219, 아이폰과 같음) 고르실 차례에 못 알아들은 말 — 마이크를 닫고 끝내지 않고 보기를 다시 불러 드림(12-17 「그것은 제가 조금」 뒤 그대로 끝난 일)
            val chaM = yd.gari.isNotEmpty() || yd.dongui || yd.jariDangye
            if (chaM && z.length <= 14 && listOf("어디", "날씨", "전화", "음악", "라디오", "소리", "빠르", "천천", "크게", "작게", "몇시", "도와", "112", "119").none { z.contains(it) }) {
                val g = yd.gari.firstOrNull()
                if (yd.gari.size == 1 && g != null && g != "결제하기" && !z.startsWith("예매") && listOf("네", "예", "응", "그래", "좋아", "해줘").any { z.startsWith(it) }) {
                    dap("${g}을 고릅니다.", false); yd.gilGoreugi(g); return true
                }
                Girok.namgi("yemae_mal_mot", mapOf("mal" to z.take(20)))
                val bogi = if (yd.gari.isEmpty()) (if (yd.dongui) "동의하시면 동의라고 말씀해 주십시오." else "몇 번 자리에 앉으실지 번호로 말씀해 주십시오.")
                    else yd.gari.take(5).mapIndexed { n, x -> "${n + 1}번 $x" }.joinToString(", ") + " 가운데 번호로 말씀해 주십시오."
                dap("알아듣지 못했습니다. $bogi 그만두시려면 예매 끝이라고 하십시오.", true)
                return true
            }
            return false
        }
        if (z.contains("에서")) return false
        val hj = HanggongJosa
        // 2.504.0 (261213-A114) 가장 나중에 찾은 결과만 — 비행기를 한꺼번에 찾은 뒤 버스를 새로 찾았으면 비행기 목록은 쓰지 않음
        val josa = hj.gyeolgwa.isNotEmpty() && System.currentTimeMillis() - hj.gyeolgwaTtae < 1800000L && hj.gyeolgwaTtae >= YemaeDoumi.majimakTtae
        val ttanJul = listOf("출구", "버스", "호선", "게이트", "번지", "번길", "번째", "번호", "방", "칸", "문")
        val sutja = Regex("[0-9]")
        if (josa) {
            // 2.509.0 (261219, 아이폰과 같음) 「2번」이 「이번」으로 들려 가게 이름을 찾던 일 — 목록을 읽어 드린 뒤에는 번호로
            var z = z
            for ((h, n) in listOf("일번" to "1번", "이번" to "2번", "삼번" to "3번", "사번" to "4번", "오번" to "5번")) if (z == h || z.startsWith(h + "으로") || z.startsWith(h + "예매") || z.startsWith(h + "이요")) { z = n + z.drop(2); break }
            if (hj.boyeojun.isEmpty()) hj.boyeojun = hj.pyeonMan(hj.gyeolgwa)
            fun yeolgi(n: Int, x: JosaPyeon) {
                Girok.namgi("josa_goreum", mapOf("n" to n, "hoesa" to x.hoesa, "sigan" to x.sigan))
                hj.majimakGoreun = x to System.currentTimeMillis()
                // 2.504.0 (261213-A115) 회원만 되는 곳은 먼저 알리고, 전화로 하는 길을 일러 드림
                if (x.hoesa in HanggongJosa.hoewonMan) dap("${n}번, ${x.hoesa} ${hj.siganMal(x.sigan)} 비행기는 회원만 예매할 수 있습니다. 예매 화면을 엽니다. 회원이 아니시면 예약센터에 전화해 줘라고 말씀하십시오.", false)
                else dap("${n}번, ${x.hoesa} ${hj.siganMal(x.sigan)} 비행기입니다.", false)
                YemaeDoumi.pyeonYeolgi(x)
            }
            // ①-1 번호(번호가 있으면 번호를 따름)
            val bm = Regex("^([0-9]{1,2})(번)?").find(z)
            if (bm != null && ttanJul.none { z.contains(it) }) {
                val dwi = z.substring(bm.range.last + 1)
                val beonIt = bm.groupValues[2].isNotEmpty()
                val n = bm.groupValues[1].toInt()
                if ((beonIt || dwi.isEmpty()) && !dwi.startsWith("시") && !dwi.startsWith("분")) {
                    if (n < 1 || n > hj.boyeojun.size) { dap("${n}번은 목록에 없습니다. 1번부터 ${hj.boyeojun.size}번 가운데 말씀해 주십시오.", true); return true }
                    yeolgi(n, hj.boyeojun[n - 1]); return true
                }
            }
            // ①-2 내용(항공사·시각)
            val sm = Regex("([0-9]{1,2})시(([0-9]{1,2})분)?").find(z)
            if (sm != null && !z.contains("만원") && !z.endsWith("만")) {
                val h0 = sm.groupValues[1].toInt()
                val mi = sm.groupValues[3].toIntOrNull() ?: -1
                val ohu = z.contains("오후") || z.contains("저녁") || z.contains("밤")
                val ojeon = z.contains("오전") || z.contains("아침") || z.contains("새벽")
                val hoesaJul = listOf("대한항공" to "대한항공", "아시아나" to "대한항공", "대한" to "대한항공", "제주항공" to "제주항공", "진에어" to "진에어", "트리니티" to "트리니티항공", "티웨이" to "트리니티항공", "에어부산" to "에어부산", "에어서울" to "에어서울", "이스타" to "이스타항공", "파라타" to "파라타항공")
                val gol = hoesaJul.firstOrNull { z.contains(it.first) }?.second
                // 시각이 든 다른 말(「10시에 깨워 줘」)을 예매로 받지 않게
                val naeyongMal = gol != null || listOf("예매", "거", "것", "편", "비행기", "걸로", "로해").any { z.contains(it) } || z.length <= 7
                if (!naeyongMal) return false
                fun majna(x: JosaPyeon): Boolean {
                    val p = x.sigan.split(":"); if (p.size != 2) return false
                    val xh = p[0].toIntOrNull() ?: return false; val xm = p[1].toIntOrNull() ?: return false
                    val hm = if (ohu) listOf(if (h0 < 12) h0 + 12 else h0) else if (ojeon) listOf(if (h0 == 12) 0 else h0) else if (h0 < 12) listOf(h0, h0 + 12) else listOf(h0)
                    return hm.contains(xh) && (mi < 0 || xm == mi) && (gol == null || x.hoesa == gol)
                }
                var jul = hj.boyeojun
                var cha = jul.indices.filter { majna(jul[it]) }
                if (cha.isEmpty()) { jul = hj.pyeonMan(hj.gyeolgwa); cha = jul.indices.filter { majna(jul[it]) }; if (cha.isNotEmpty()) hj.boyeojun = jul }
                if (cha.size == 1) { val i = cha[0]; yeolgi(i + 1, jul[i]); return true }
                if (cha.size > 1) {
                    val mal = cha.take(5).joinToString(", ") { i -> "${i + 1}번 ${jul[i].hoesa} ${hj.siganMal(jul[i].sigan)} ${hj.wonMal(jul[i].won)}" }
                    dap("그 시각 편이 ${cha.size}개입니다. ${mal}. 번호로 말씀해 주십시오.", true); return true
                }
                if (z.contains("예매") || gol != null) { dap("찾은 편 가운데 그 시각 편이 없습니다. 번호나 항공사와 시각으로 다시 말씀해 주십시오.", true); return true }
            }
            // ② 「예매해 줘」만 — 찾은 결과를 지키고 여쭘
            if (z.contains("예매") && z.length <= 10 && !sutja.containsMatchIn(z) && listOf("끝", "그만", "취소", "닫", "버스", "기차", "ktx", "열차", "여객선", "배편", "배표", "비행기", "항공").none { z.lowercase().contains(it) }) {
                Girok.namgi("josa_goreum_yeojjum", emptyMap())
                dap("어느 편을 예매할까요? 번호나 항공사와 시각으로 말씀해 주십시오. 1번, 또는 대한항공 10시처럼 말씀하시면 됩니다.", true); return true
            }
            return false
        }
        // ② 버스·배·비행기 시각 찾기 뒤 20분 안에 「예매해 줘」만 — 찾은 결과를 지키고 몇 시를 고를지 여쭘
        val mc = YemaeDoumi.majimakChatgi
        if (mc != null && System.currentTimeMillis() - YemaeDoumi.majimakTtae < 1_200_000L && z.contains("예매") && z.length <= 10 && !sutja.containsMatchIn(z) && listOf("끝", "그만", "취소", "닫", "버스", "기차", "ktx", "열차", "여객선", "배편", "배표", "비행기", "항공").none { z.lowercase().contains(it) }
            && listOf("기차", "케이티엑스", "ktx", "열차").none { z.lowercase().contains(it) }) {
            @Suppress("UNCHECKED_CAST") val sg = mc[5] as List<String>
            if (sg.isEmpty()) {
                // 2.504.0 (261213-A118, 이사장님 20시 48분, 아이폰과 같음) 운항 정보에 배가 없던 날 — 예매 누리집에서 그날 배를 직접 찾아 읽어 드림
                if (mc[6] != "bae") return false
                Girok.namgi("chajeun_bae_nurijip", emptyMap())
                dap("예매 누리집에서 ${mc[1]}에서 ${mc[3]} 가는 배를 직접 찾습니다.", false)
                YemaeDoumi.sijak(YemaeChapyeon("", mc[1] as String, "", mc[3] as String, mc[4] as String, "", 1, "bae"))
                return true
            }
            val tal = when (mc[6]) { "bae" -> "배"; "hanggong" -> "비행기"; else -> "차" }
            Girok.namgi("chajeun_yeojjum", mapOf("jong" to mc[6]))
            // 2.516.21 버스·배는 시각을 외우지 않으시게 번호로 고르는 판을 다시 엶(아이폰과 같음)
            if (mc[6] != "hanggong" && YemaeDoumi.chapyeon == null) {
                siganPan(mc[1] as String, mc[3] as String, sg, mc[6] as String)
                YemaeDoumi.pan?.let { p -> siganIlgeun = minOf(5, p.gari.size); dap(YemaeDoumi.panMal(p), true); return true }
            }
            dap("방금 찾은 ${mc[1]}에서 ${mc[3]} 가는 $tal 가운데 몇 시 ${tal}를 예매할까요? ${sg.take(12).joinToString(", ") { ojeonOhuMal(it) }}${if (sg.size > 12) " 등" else ""}이 있습니다. 몇 시 ${tal}라고 말씀해 주십시오.", true)
            return true
        }
        return false
    }

    /** 2.504.0 (12-12, 아이폰과 같음) 표 찾기에서 떠나는 곳이 빠진 말 — 가실 곳·탈것·날짜를 뽑아 두고 떠나는 곳만 여쭘 */
    private fun pyoMureumHagi(t: String, z: String, dap: (String, Boolean) -> Unit) {
        // 2.504.0 (261213-A119, 아이폰 I118과 같음) 방금 버스 차편을 찾지 못했는데 「1시 차 예매해 줘」 — 처음부터 다시 묻지 않고 까닭을 말씀드린 뒤 떠나는 곳만 다시 여쭘
        val pm = pyoMajimak
        if (YemaeDoumi.majimakChatgi == null && pm != null && System.currentTimeMillis() - pyoSilpaeTtae < 1200000L && z.contains("예매") && Regex("[0-9]{1,2}시").containsMatchIn(z)
            && listOf("비행기", "항공", "여객선", "배편", "기차", "ktx", "열차").none { z.lowercase().contains(it) }) {
            pyoSilpaeTtae = 0L
            val ap = pm.chulK
            pm.hubo = emptyList()
            pyoJul = pm
            Girok.namgi("pyo_silpae_dasi", mapOf("chul" to ap, "dochak" to pm.dochak))
            pyoMutgi(4, "방금 ${ap}에서 ${malEuro(pm.dochakIreum.ifEmpty { pm.dochak })} 가는 차편을 찾지 못해서 예매할 차가 없습니다. 다른 곳에서 떠나시려면 출발할 곳을 말씀해 주십시오. 서울, 수원처럼 말씀하시면 가까운 터미널을 찾아 드립니다.", dap)
            return
        }
        // 2.504.0 (261213-A114, 아이폰과 같음) 탈것 말이 없으면 고속버스로 정하지 않음 — 공항이면 비행기, 섬이면 비행기·여객선 가운데, 모르면 넷 가운데 여쭘
        val talMal = listOf("비행기", "항공", "기차", "ktx", "srt", "열차", "케이티엑스", "무궁화", "새마을", "itx", "여객선", "배편", "가는배", "뱃표", "배표", "시외버스", "고속버스", "버스")
        if (talMal.none { z.lowercase().contains(it) }) {
            if (z.contains("공항")) { pyoMureumHagi("$t 비행기표", z + "비행기표", dap); return }
            val c0 = pyoChajeun
            if (z.length <= 10 && c0 != null && System.currentTimeMillis() - c0.second < 1800000L && meonGotInga(c0.first)) { talgotBaro(c0.first, "", "${c0.first.ireum} 가는 표입니다. ", dap); return }
            val seom = listOf("제주", "울릉", "백령", "흑산", "홍도", "거문도", "연평", "덕적", "추자", "우도", "독도").any { z.contains(it) }
            talMureum = t to System.currentTimeMillis()
            Girok.namgi("pyo_tal_mureum", mapOf("seom" to seom))
            dap(if (seom) "비행기와 여객선 가운데 무엇으로 가십니까?" else "비행기, 고속버스, 시외버스, 여객선 가운데 무엇으로 가십니까?", true)
            return
        }
        val tal = when {
            z.contains("비행기") || z.contains("항공") -> "비행기표"
            listOf("기차", "ktx", "srt", "열차", "케이티엑스", "무궁화", "새마을", "itx").any { z.contains(it) } -> "기차"
            z.contains("여객선") || z.contains("배편") || z.contains("가는배") || z.contains("뱃표") -> "배편"
            z.contains("시외버스") -> "시외버스표"
            else -> "고속버스표"
        }
        val nal = ArrayList<String>()
        val wolil = Regex("[0-9]{1,2}월\\s*[0-9]{1,2}일").find(t)
        if (wolil != null) nal.add(wolil.value.replace(" ", "")) else listOf("오늘", "내일", "모레").firstOrNull { t.contains(it) }?.let { nal.add(it) }
        listOf("새벽", "아침", "오전", "오후", "저녁", "밤").firstOrNull { t.contains(it) }?.let { nal.add(it) }
        Regex("[0-9]{1,2}시(\\s*[0-9]{1,2}분)?").find(t)?.let { nal.add(it.value.replace(" ", "")) }
        val ttui = t.replace(Regex("([가-힣]{2,})행(\\s|$)"), "$1 가는$2").split(" ").filter { it.isNotEmpty() }
        var dochak = ""
        val gaMal = listOf("갈", "가는", "가자", "가려고", "가려", "가고", "갈려고", "갈라고", "가요", "갈건데", "갈거야", "가려는데", "가는데")
        val i = ttui.indexOfFirst { w -> gaMal.any { w.startsWith(it) } }
        if (i > 0) {
            var k = i - 1
            val sigan = Regex("^(오늘|내일|모레|새벽|아침|오전|오후|저녁|밤|[0-9]{1,2}시|[0-9]{1,2}분)(에)?$")
            while (k > 0 && sigan.matches(ttui[k])) k -= 1
            dochak = ttui[k].replace(Regex("(으로|에는|에|를|을|로)$"), "")
            if (dochak == "제주도") dochak = "제주"
            if (dochak in listOf("오늘", "내일", "모레", "새벽", "아침", "오전", "오후", "저녁", "밤", "어디", "거기", "여기")) dochak = ""
        }
        Girok.namgi("pyo_mureum", mapOf("dochak" to dochak, "tal" to tal, "mal" to t.take(50)))
        if (tal == "기차") {
            val gm = (if (dochak.isEmpty()) "" else "$dochak ") + "기차 예매해 줘"
            if (myeongryeong(listOf(gm), MalSajeon.ttuk(gm), dap)) return
            cheoriSok(listOf(gm), dap); return
        }
        val jong = when (tal) { "비행기표" -> "hanggong"; "배편" -> "bae"; "시외버스표" -> "siwoe"; else -> "gosok" }
        val pj = PyoJul(tal, jong)
        pyoNalPuri(t)?.let { pj.nal = it.first; pj.nalMal = it.second }
        pj.dochak = if (dochak.length >= 2) dochak else ""
        // 2.504.0 (261213-A119, 이사장님 12-13 23시 23분 「1」, 아이폰 I118과 같음) 가실 곳을 말씀하지 않으셨으면 길찾기에서 정해 두신 곳의 도시로
        var mokMal = ""
        val c1 = pyoChajeun
        if (pj.dochak.isEmpty() && pj.nal.isEmpty() && c1 != null && System.currentTimeMillis() - c1.second < 1800000L && meonGotInga(c1.first)) {
            val jeju = GilGyehoek.jejuInga(c1.first.lat, c1.first.lon); val beoseu = jong == "gosok" || jong == "siwoe"
            if (jeju != beoseu) { talgotBaro(c1.first, jong, "${c1.first.ireum} 가는 표입니다. ", dap); return }
        }
        val gm = gilMokjeok()
        if (pj.dochak.isEmpty() && gm != null && gm.second != jigeumDosi()) {   // 2.516.23 찾아 둔 곳이 지금 계신 도시면 가실 곳으로 쓰지 않음(아이폰과 같음)
            pj.dochak = gm.second
            mokMal = "길찾기에서 찾으신 ${gm.first} 쪽, ${gm.second}의 ${malEuro(when (jong) { "hanggong" -> "공항"; "bae" -> "항구"; else -> "터미널" })} 찾겠습니다. 다른 곳이면 그 도시 이름을 말씀해 주십시오. "
            Girok.namgi("pyo_gil_mokjeok", mapOf("dosi" to gm.second))
        }
        pyoJul = pj
        val cheot = yemaeCheotAllim()
        // 2.509.0 (261219, 이사장님 22시 6분 「노선이 없는 곳의 대화는 아예 안 되게 하는 게 맞아」, 아이폰과 같음) 날짜보다 노선을 먼저 — 없으면 거기서 끝냄
        Regex("([가-힣]{2,10})에서").find(t)?.groupValues?.get(1)?.let { if (it !in listOf("여기", "거기", "지금", "집")) pj.chulDosi = it }
        if (pj.dochak.isEmpty()) pyoMutgi(2, cheot + "${pj.tal.replace("표", "")} 예매입니다. 어디로 가시나요? 제주, 부산처럼 말씀해 주십시오.", dap)
        else pyoHuboChatgi(pj.dochak, false, cheot + mokMal, dap)
    }

    /** 「제주국제공항으로」·「센트럴시티로」 — 받침 따라 으로/로(ㄹ 받침은 로), 괄호는 뺌 */
    private fun malEuro(w0: String): String {
        val w = w0.replace(Regex("\\s*\\(.*\\)"), "")
        val c = w.lastOrNull() ?: return w
        if (c !in '\uAC00'..'\uD7A3') return w + "로"
        val bat = (c - '\uAC00') % 28
        return w + if (bat == 0 || bat == 8) "로" else "으로"
    }

    /** 2.504.0 (261213-A119, 아이폰 I118과 같음) 주소에서 도시 이름 — 「부산광역시 해운대구」→부산, 「경기도 수원시」→수원 */
    private fun dosiIreum(juso: String): String? {
        val w = juso.trim().split(Regex("\\s+"))
        val a = w.firstOrNull() ?: return null
        if (a.isEmpty()) return null
        fun ttem(x: String) = if (x.length > 2 && (x.endsWith("시") || x.endsWith("군"))) x.dropLast(1) else x
        for (suf in listOf("특별시", "광역시", "특별자치시")) if (a.endsWith(suf)) return a.dropLast(suf.length)
        // 2.509.0 (261220, 이사장님 1시 12분 시험 — 「버스 가는 고속버스는 없습니다」, 「박물관 가는 비행기는 없습니다」) 서버가 주소 자리에 종류를 주어 그 첫 낱말을 도시로 안 일 — 진짜 시·도·군 이름일 때만
        if (!(a in listOf("서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종", "경기", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주") || a.endsWith("도") || (a.length >= 3 && (a.endsWith("시") || a.endsWith("군"))))) return null
        val doMal = listOf("경기", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주")
        if ((a.endsWith("도") || a in doMal) && w.size > 1) return ttem(w[1])
        return ttem(a)
    }

    /** 2.504.0 (261213-A119) 길찾기에서 정해 두신 가실 곳(가는 중인 여정) — 이름과 도시 */
    private fun gilMokjeok(): Pair<String, String>? {
        pyoChajeun?.let { c0 ->   // 방금 찾으신 곳이 먼저 — 제주 안이면 제주
            if (System.currentTimeMillis() - c0.second < 1800000L) {
                if (GilGyehoek.jejuInga(c0.first.lat, c0.first.lon)) return c0.first.ireum to "제주"
                val d0 = dosiIreum(c0.first.juso); if (d0 != null && d0.length >= 2) return c0.first.ireum to d0
            }
        }
        val y = YeojeongEngine.jigeum
        if (y != null && y.danggye != Danggye.DOCHAK) { val d = dosiIreum(y.mokjeok.juso); if (d != null && d.length >= 2) return y.mokjeok.ireum to d }
        // 2.504.0 (261213-A120) 길찾기로 찾아 알려 드린 곳(30분 안)
        val c = pyoChajeun ?: return null
        if (System.currentTimeMillis() - c.second > 1800000L) return null
        val d = dosiIreum(c.first.juso) ?: return null
        return if (d.length >= 2) c.first.ireum to d else null
    }

    /** 2.504.0 (261213-A119) 지금 계신 도시 */
    private fun jigeumDosi(): String? {
        val j = KolJiyeok.majimak ?: return null
        val d = dosiIreum(j.sido + " " + j.sigungu.joinToString(" ")) ?: return null
        return if (d.length >= 2) d else null
    }

    /** 2.504.0 (261213-A119, 이사장님 12-13 23시 19분 「딱 한 번쯤은」) 예매를 처음 시작하실 때 한 번만 */
    private fun yemaeCheotAllim(): String {
        val c = ctx ?: return ""
        val sp = c.getSharedPreferences("gilnun_yemae", Context.MODE_PRIVATE)
        if (sp.getBoolean("jeokgi_allim_1", false)) return ""
        sp.edit().putBoolean("jeokgi_allim_1", true).apply()
        Girok.namgi("yemae_cheot_allim")
        return "처음 한 번만 말씀드립니다. 예매할 때 넣어야 하는 이름, 생년월일, 성별, 연락처, 이메일, 장애 정도를 설정 탭의 내 서류 보관함, 적어 두기에 미리 등록해 두시면 길눈이 예매 화면에 자동으로 입력해 드립니다. "
    }

    /** 2.504.0 (261213-A120) 할인 줄이 장애인 본인 할인인가 */
    private fun halinBonin(g: String) = g.contains("장애") && !Regex("동반|보호자|제주도민|소아|국가유공|상이|만\\s*65").containsMatchIn(g)

    /** 코레일 전화 앞에 — 적어 둔 회원번호를 읽어 드리거나 적는 법을 알려 드림 */
    private fun korailHoewon(): String {
        val c = ctx ?: return ""
        val v = NnSeoryuham.hoewonEun(c, "korail")
        return if (v.isEmpty()) "회원번호를 길눈에 적어 두시면 통화 전에 읽어 드립니다. 코레일 회원번호 1234 5678 적어 줘처럼 말씀하십시오. "
        else "적어 두신 코레일 회원번호는 ${NnSeoryuham.hoewonIlkgi(v)}입니다. 상담원이 물으면 불러 주십시오. "
    }

    /** 회원번호 말 — 읽기·적기. 회원번호 말이 아니면 null */
    private fun hoewonMal(t: String, z0: String): String? {
        val c = ctx ?: return null
        val z = z0.lowercase()
        val hoe = z.contains("회원번호") || z.contains("스카이패스") || z.contains("멤버십번호") || (z.contains("아이디") && NnSeoryuham.hoewon.any { h -> h.third.any { z.contains(it) } })
        if (!hoe || z.length > 40) return null
        val k = NnSeoryuham.hoewon.firstOrNull { h -> h.third.any { z.contains(it) } }
        val jeok = listOf("적어", "저장", "등록", "기억", "넣어", "담아").any { z.contains(it) }
        val sutja = t.filter { it.isDigit() }
        if (jeok) {
            if (k == null) return "어느 회원번호인지 함께 말씀해 주십시오. 코레일 회원번호 1234 5678 적어 줘처럼요."
            if (sutja.length < 4) return "${k.second}를 숫자로 말씀해 주십시오. 영문이 섞인 아이디는 설정의 내 서류 보관함, 회원번호 적어 두기에 적어 주십시오."
            NnSeoryuham.hoewonJeokgi(c, k.first, sutja)
            return "${k.second}를 ${NnSeoryuham.hoewonIlkgi(sutja)}로 적어 두었습니다. 이 폰 안에만 있습니다. 회원번호 알려 줘라고 하시면 읽어 드립니다."
        }
        if (k != null) {
            val v = NnSeoryuham.hoewonEun(c, k.first)
            if (v.isEmpty()) return "${k.second}가 적혀 있지 않습니다. ${k.third[0]} 회원번호 1234 5678 적어 줘처럼 말씀하시거나, 설정의 내 서류 보관함, 회원번호 적어 두기에 적어 주십시오."
            return "${k.second}는 ${NnSeoryuham.hoewonIlkgi(v)}입니다. 글자로는 ${v}입니다."
        }
        val da = NnSeoryuham.hoewon.mapNotNull { h -> val v = NnSeoryuham.hoewonEun(c, h.first); if (v.isEmpty()) null else "${h.second}는 ${NnSeoryuham.hoewonIlkgi(v)}" }
        if (da.isEmpty()) return "적어 두신 회원번호가 없습니다. 코레일 회원번호 1234 5678 적어 줘처럼 말씀하시거나, 설정의 내 서류 보관함, 회원번호 적어 두기에 적어 주십시오."
        return da.joinToString(". ") + "입니다."
    }

    /** 표 예매 물음 — 단계와 물은 말을 남겨 「다시」에 되풀이 */
    private fun pyoMutgi(dan: Int, m: String, dap: (String, Boolean) -> Unit) {
        val m1 = if (m.startsWith("처음 한 번만") && m.contains("입력해 드립니다. ")) m.substringAfter("입력해 드립니다. ") else m   // 2.510.0 (261220 말 시험에서 찾음)
        pyoJul?.let { it.dan = dan; it.mureum = m1; it.ttae = System.currentTimeMillis() }
        Girok.namgi("pyo_dan", mapOf("dan" to dan, "tal" to (pyoJul?.tal ?: "")))
        dap(m, true)
    }

    /** 「27년 4월 13일 오후 3시」·「내일 아침 9시」 → 찾기 말(4월13일 오후 3시)과 읽는 말(2027년 4월 13일 오후 3시) */
    private fun pyoNalPuri(t0: String): Pair<String, String>? {
        val t = t0.replace(" ", "")
        val onul = java.util.Calendar.getInstance().apply { set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0); set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0) }
        val c = onul.clone() as java.util.Calendar
        val wi = Regex("([0-9]{1,2})월([0-9]{1,2})일").find(t)
        when {
            wi != null -> {
                val mo = wi.groupValues[1].toInt(); val da = wi.groupValues[2].toInt()
                if (mo !in 1..12 || da !in 1..31) return null
                c.set(java.util.Calendar.MONTH, mo - 1); c.set(java.util.Calendar.DAY_OF_MONTH, da)
                val yr = Regex("([0-9]{2,4})년").find(t)
                if (yr != null) { var y = yr.groupValues[1].toInt(); if (y < 100) y += 2000; c.set(java.util.Calendar.YEAR, y) }
                else if (c.before(onul)) c.add(java.util.Calendar.YEAR, 1)
            }
            t.contains("모레") -> c.add(java.util.Calendar.DAY_OF_MONTH, 2)
            t.contains("내일") -> c.add(java.util.Calendar.DAY_OF_MONTH, 1)
            t.contains("오늘") -> {}
            else -> return null
        }
        if (c.before(onul)) return null
        val ttae = listOf("새벽", "아침", "오전", "오후", "저녁", "밤").firstOrNull { t.contains(it) } ?: ""
        val si = Regex("[0-9]{1,2}시([0-9]{1,2}분|반)?").find(t)?.value ?: ""
        val y = c.get(java.util.Calendar.YEAR); val mo = c.get(java.util.Calendar.MONTH) + 1; val da = c.get(java.util.Calendar.DAY_OF_MONTH)
        // 2.504.0 (261213-A120, 아이폰 I119와 같음) 올해가 아니면 해를 붙여 찾음(「2027년 12월 19일」을 올해로 찾던 일)
        val mal = (if (y != onul.get(java.util.Calendar.YEAR)) "${y}년" else "") + "${mo}월${da}일" + (if (ttae.isEmpty()) "" else " $ttae") + (if (si.isEmpty()) "" else " $si")
        val ilk = "${y}년 ${mo}월 ${da}일" + (if (ttae.isEmpty()) "" else " $ttae") + (if (si.isEmpty()) "" else " " + si.replace("시", "시 ").trim())
        return Pair(mal, ilk)
    }

    /** 고른 말 — 「1번」·「첫 번째」·「둘째」 또는 이름의 일부 */
    private fun pyoGorim(t: String, hubo: List<Pair<String, String>>): Int? {
        val z = t.replace(" ", "")
        Regex("[0-9]{1,2}").find(z)?.value?.toInt()?.let { if (it in 1..hubo.size) return it - 1 }
        val su = listOf("첫" to 1, "하나" to 1, "일번" to 1, "일반" to 1, "두번" to 2, "둘" to 2, "이번" to 2, "세번" to 3, "셋" to 3, "삼번" to 3, "네번" to 4, "넷" to 4, "사번" to 4, "다섯" to 5, "오번" to 5, "여섯" to 6, "육번" to 6)
        su.firstOrNull { z.contains(it.first) && it.second <= hubo.size }?.let { return it.second - 1 }
        val zz = z.replace(Regex("(으로|로|에서|요|할게|해줘|해|이요)$"), "")
        if (zz.length < 2) return null
        val i = hubo.indexOfFirst { it.first.replace(" ", "").contains(zz) || zz.contains(it.second.replace(Regex("\\(.*\\)"), "")) }
        return if (i >= 0) i else null
    }

    private val PYO_IREUM = mapOf("hanggong" to "비행기", "gosok" to "고속버스", "siwoe" to "시외버스", "bae" to "배")

    /** 2.509.0 (261219, 아이폰과 같음) 가실 곳(chul=false)·떠나는 곳(chul=true)의 도시를 받아, 둘 다 알면 노선이 있는지부터 봄(서버 yemae_noseon.php).
     *  실제로 이어지는 공항·터미널·항구만 여쭘. 옛 방식은 이름이 비슷한 터미널을 모두 불러 드려, 갈 수 없는 광주운암을 고르시게 했음(12-18) */
    private fun pyoHuboChatgi(mal: String, chul: Boolean, dwiMal: String, dap: (String, Boolean) -> Unit) {
        val pj = pyoJul ?: return
        if (chul) pj.chulDosi = mal else pj.dochak = mal
        pj.chulK = ""; pj.hubo = emptyList(); pj.jjak = emptyList()
        if (pj.dochak.isEmpty()) { pyoMutgi(2, dwiMal + "어디로 가시나요? 제주, 부산처럼 말씀해 주십시오.", dap); return }
        var ap = dwiMal
        if (pj.chulDosi.isEmpty()) {
            val jd = jigeumDosi()
            if (jd == null) { pyoMutgi(4, dwiMal + "어디서 출발하시나요? 서울, 수원, 부산처럼 말씀해 주십시오.", dap); return }
            pj.chulDosi = jd; ap += "지금 계신 ${jd}에서 찾습니다. "
        }
        val im = PYO_IREUM[pj.jong] ?: "차"
        Tongsin.json("yemae_noseon.php", mapOf("jong" to pj.jong, "chul" to pj.chulDosi, "dochak" to pj.dochak), 20000) { o ->
            if (pyoJul !== pj) return@json
            if (o == null || !o.optBoolean("ok")) {
                Girok.namgi("pyo_noseon", mapOf("jong" to pj.jong, "chul" to pj.chulDosi, "dochak" to pj.dochak, "su" to -1))
                pyoJul = null
                dap(ap + "$im 노선을 지금 확인하지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return@json
            }
            val jj = ArrayList<List<String>>()
            val a = o.optJSONArray("jjak")
            if (a != null) for (i in 0 until a.length()) { val x = a.optJSONObject(i) ?: continue; val c = x.optString("chul"); val e = x.optString("dochak"); if (c.isNotEmpty() && e.isNotEmpty()) jj.add(listOf(c, x.optString("chulI").ifEmpty { c }, e, x.optString("dochakI").ifEmpty { e })) }
            val ta = o.optJSONArray("ttan"); val ttan = ArrayList<String>()
            if (ta != null) for (i in 0 until ta.length()) { val v = ta.optString(i); if (PYO_IREUM.containsKey(v)) ttan.add(v) }
            Girok.namgi("pyo_noseon", mapOf("jong" to pj.jong, "chul" to pj.chulDosi, "dochak" to pj.dochak, "su" to jj.size, "ttan" to ttan.joinToString(",")))
            if (jj.isEmpty()) {
                var m = ap + "${pj.chulDosi}에서 ${pj.dochak} 가는 ${im}는 " + (if (o.optBoolean("hwaksil")) "없습니다." else "자료에 없습니다.")
                fun eopda() {
                    if (ttan.isEmpty()) { pyoJul = null; dap(m, false); return }
                    pj.ttan = ttan
                    val l = ttan.mapNotNull { PYO_IREUM[it] }
                    m += " ${l.joinToString(", ")}는 있습니다. ${if (l.size > 1) "무엇으로 가시겠습니까?" else "${l[0]}로 예매할까요?"}"
                    pyoMutgi(6, m, dap)
                }
                // 2.512.0 (261220, 아이폰과 같음) 도시가 아니라 장소면 그곳을 찾아 가까운 터미널로
                if (dosiIreum(pj.dochak) != null) { eopda(); return@json }
                Chatgi.jangso(pj.dochak) { jl ->
                    val h = jl?.firstOrNull()
                    if (h == null || pyoJul == null || !meonGotInga(h) || !h.ireum.replace(" ", "").contains(pj.dochak.replace(" ", ""))) { eopda(); return@jangso }
                    Chatgi.juso(h.lat, h.lon) { ju -> main.post {
                        pyoJul = null; hwaginBiugi()
                        chajeunJeokgi(h)
                        Girok.namgi("pyo_jangso", mapOf("mok" to h.ireum.take(20)))
                        talgotBaro(h, pj.jong, (if (ju.isNullOrEmpty()) "${h.ireum}에서 " else "${h.ireum}${eun(h.ireum)} ${ju}에 있습니다. ") + "가까운 곳까지 가는 차를 찾습니다. ", dap)
                    } }
                }
                return@json
            }
            pj.jjak = jj.take(6)
            pj.hubo = pj.jjak.map { Pair("${it[1]}에서 ${it[3]}", it[0]) }
            if (jj.size == 1) { pyoGoreun(0, false, ap, dap); return@json }
            pyoPan("노선", "${im} 노선을 골라 주십시오.", pj.hubo.map { it.first }, pj) { i, d -> pyoGoreun(i, false, "", d) }
            pyoMutgi(3, ap + "${im}는 " + pj.hubo.mapIndexed { i, h -> "${i + 1}번 ${h.first}" }.joinToString(", ") + "이 있습니다. 몇 번으로 가시겠습니까?", dap)
        }
    }

    /** 고른 구간을 정하고, 날짜를 모르면 그때 여쭘. 날짜까지 알면 찾기로 */
    private fun pyoGoreun(i: Int, chul: Boolean, ap: String, dap: (String, Boolean) -> Unit) {
        val pj = pyoJul ?: return
        val j = pj.jjak.getOrNull(i) ?: return
        pj.chulK = j[0]; pj.chulIreum = j[1]; pj.dochak = j[2]; pj.dochakIreum = j[3]
        if (YemaeDoumi.pan != null) { YemaeDoumi.pan = null; hwalseong?.get()?.cheotHwamyeonEuro(null) }
        if (pj.nal.isEmpty()) {
            pyoMutgi(1, ap + "${j[1]}에서 ${j[3]} 가는 ${PYO_IREUM[pj.jong] ?: "차"}가 있습니다. 언제 가십니까? 27년 4월 13일 오후 3시처럼 년, 월, 일, 시로 말씀해 주십시오.", dap)
            return
        }
        pyoMachim(ap, dap)
    }

    /** 2.509.0 (261220, 이사장님 승인 「그래」) 여쭌 말을 못 들으셨다는 뜻의 말 — 「말을 해」를 가실 곳 이름으로 받던 일 */
    private fun motDeureumMal(z: String): Boolean =
        listOf("말을해", "말해봐", "말좀해", "왜말이", "안들", "못들", "어디로갈까", "어디로가냐", "뭐라", "대답해", "대답을").any { z.contains(it) } || z == "말해" || z == "뭐" || z == "응"
    private fun ojeonOhuMoreum(nal: String): Boolean {
        val h = Regex("([0-9]{1,2})시").find(nal)?.groupValues?.get(1)?.toIntOrNull() ?: return false
        return h in 1..11 && listOf("새벽", "아침", "오전", "오후", "저녁", "밤").none { nal.contains(it) }
    }
    private fun ojeonOhuNeoki(w: String, dap: (String, Boolean) -> Unit) {
        val pj = pyoJul ?: return
        pj.nal = pj.nal.replace(Regex("([0-9]{1,2}시)"), "$w $1"); pj.nalMal = pj.nalMal.replace(Regex("([0-9]{1,2}시)"), "$w $1")
        pyoMachim("", dap)
    }
    /** 2.509.0 (261220, 이사장님 승인 「그래」) 여쭙는 것을 고르는 화면에도 — 말을 못 알아들어도 화면은 그대로 남음 */
    private fun pyoPan(jemok: String, mureum: String, gari: List<String>, pj: PyoJul, goreum: (Int, (String, Boolean) -> Unit) -> Unit) {
        YemaeDoumi.panYeolgi(YemaeDoumi.GoreugiPan(jemok, mureum, gari, false, { i ->
            hwalseong?.get()?.cheotHwamyeonEuro(null)
            pyoJul = pj
            goreum(i) { t, m -> nujeunDap(t, m) }
        }, null))
    }
    /** 2.516.21 (이사장님 2027-01-01 14시 34분 「시간으로 말하게하지말고 번호로 하는게 좋겠어」, 아이폰과 같음) 들려 드린 차례와 번호가 같은 떠나는 시각들, 들려 드린 수 */
    private var siganSunseo: List<String> = emptyList()
    private var siganIlgeun = 0
    /** 서버가 읽어 준 편들 앞에 번호를 붙임. 차례는 말씀하신 때부터 차례로, 그 뒤에 더 이른 편을 가까운 것부터. 어긋나면 null */
    fun beonhoMal(mal: String, sigan: List<String>, si: Int): Triple<String, List<String>, Int>? {
        val g = Regex("(?:편 있습니다\\. (?:먼저 [세네] 편은 )?|그 앞 [차배]는 )((?:오전|오후) .+?)입니다\\.").find(mal)?.groups?.get(1) ?: return null
        val jul = g.value.split(", ")
        fun h(s: String) = s.take(2).toIntOrNull() ?: 0
        val dwi = sigan.filter { h(it) >= si }
        val ap = if (dwi.isEmpty()) sigan.takeLast(jul.size) else dwi
        val l = ap + (if (dwi.isEmpty()) sigan.dropLast(jul.size) else sigan.filter { h(it) < si }).reversed()
        if (jul.size > l.size || !jul.indices.all { jul[it] == ojeonOhuMal(l[it]) || jul[it].startsWith(ojeonOhuMal(l[it]) + " ") }) return null
        return Triple(mal.replaceRange(g.range, jul.mapIndexed { i, x -> "${i + 1}번 $x" }.joinToString(", ")), l, jul.size)
    }
    /** 떠나는 시각을 고르는 중 「다음」 — 번호를 이어서 다섯씩 */
    private fun siganDaeum(p: YemaeDoumi.GoreugiPan, dap: (String, Boolean) -> Unit) {
        if (siganIlgeun >= p.gari.size) { siganIlgeun = 0; dap("다 읽어 드렸습니다. 번호로 골라 주십시오. 처음부터 다시 들으시려면 다음이라고 말씀해 주십시오.", true); return }
        val a = siganIlgeun; val b = minOf(a + 5, p.gari.size)
        siganIlgeun = b
        dap((a until b).joinToString(". ") { "${it + 1}번 ${p.gari[it]}" } + ". 번호로 골라 주십시오." + (if (b < p.gari.size) " 더 들으시려면 다음이라고 말씀해 주십시오." else ""), true)
    }
    /** 2.509.0 (261220, 이사장님 승인 「그래」) 찾은 고속버스·시외버스·배의 떠나는 시각을 고르는 화면 */
    private fun siganPan(chul: String, dochak: String, sigan: List<String>, jong: String) {
        // 2.510.0 (261220 말 시험에서 찾음) 말씀하신 시각에서 가까운 것부터
        val b = HanggongJosa.siganBun(pyoMajimak?.nal ?: "")
        fun bun(s: String): Int { val p = s.split(":").mapNotNull { it.toIntOrNull() }; return if (p.size == 2) p[0] * 60 + p[1] else 0 }
        val l = (if (siganSunseo.size == sigan.size) siganSunseo else if (b == null) sigan else sigan.sortedBy { kotlin.math.abs(bun(it) - b) }).take(40)   // 2.516.21 들려 드린 번호와 같은 차례
        YemaeDoumi.panYeolgi(YemaeDoumi.GoreugiPan("떠나는 시각", "${chul}에서 $dochak 가는 ${PYO_IREUM[jong] ?: "차"}의 시각을 번호로 골라 주십시오.", l.map { ojeonOhuMal(it) }, false, { i ->
            hwalseong?.get()?.cheotHwamyeonEuro(null)
            val p = l[i].split(":").mapNotNull { it.toIntOrNull() }
            if (p.size == 2) cheoriSok(listOf("${p[0]}시" + (if (p[1] > 0) " ${p[1]}분" else "") + " ${if (jong == "bae") "배" else "차"} 예매해 줘")) { t, m -> nujeunDap(t, m) }
        }, null))
    }

    /** 구간과 날짜가 다 정해짐 — 시간표와 자리를 찾음 */
    private fun pyoMachim(ap: String, dap: (String, Boolean) -> Unit) {
        val pj = pyoJul ?: return
        if (pj.chulK.isEmpty() || pj.nal.isEmpty()) return
        // 2.509.0 (261220, 이사장님 승인 「그래」) 1시에서 11시는 오전인지 오후인지 여쭘(아이폰과 같음)
        if (ojeonOhuMoreum(pj.nal)) {
            pyoPan("오전 오후", "${pj.nalMal}, 오전입니까, 오후입니까?", listOf("오전", "오후"), pj) { i, d -> ojeonOhuNeoki(if (i == 0) "오전" else "오후", d) }
            pyoMutgi(7, ap + "${pj.nalMal}, 오전입니까, 오후입니까? 1번 오전, 2번 오후.", dap)
            return
        }
        val ck = pj.chulK
        pyoJul = null
        pyoMajimak = pj
        chulDaean = emptyList()   // 2.509.0 노선이 있는 구간만 고르므로 다른 터미널로 더 찾지 않음
        val s2 = "${pj.nal} ${ck}에서 ${pj.dochak} 가는 ${if (pj.tal == "배편") "여객선 표" else pj.tal} 알아봐 줘"
        YemaeDoumi.saeroDakgi()
        if (YemaeDoumi.pan != null) { YemaeDoumi.pan = null; hwalseong?.get()?.cheotHwamyeonEuro(null) }
        HanggongJosa.baram = if (pj.tal == "비행기표") HanggongJosa.siganBun(pj.nal) else null
        Girok.namgi("pyo_chul", mapOf("chul" to ck, "dochak" to pj.dochak, "tal" to pj.tal))
        val apMal = ap + "${pj.chulIreum}에서 ${malEuro(pj.dochakIreum)}, ${pj.nalMal}입니다. 이제 좌석이 있는지 확인하겠습니다. "
        pyoSijakTtae = System.currentTimeMillis()
        var cheot = true
        val dap2: (String, Boolean) -> Unit = { m, ieo ->
            if (cheot) {
                cheot = false
                val gidarim = m.contains("걸립니다") || m.contains("살피는")
                if (!gidarim) pyoSijakTtae = 0L
                dap(apMal + (if (gidarim) "" else "예매 가능성을 확인하고 예매를 시작하겠습니다. ") + m, ieo)
            } else dap(m, ieo)
        }
        if (myeongryeong(listOf(s2), MalSajeon.ttuk(s2), dap2)) return
        cheoriSok(listOf(s2), dap2)
    }

    private fun dapHagi(sd: Int, t: String, mutneun0: Boolean) {
        if (sd != sedae) { malbeotIeo = false; return }
        val mutneun = mutneun0 || malbeotIeo
        malbeotIeo = false
        bakkum(MalSangtae.SWIM)
        if (t.isNotEmpty()) { dapMal = t; byeonhwa?.invoke() }
        if (t.isEmpty()) { jadongYeolim = 0; Girok.namgi("dap_kkeut"); return }
        // 2.17.0 묻는 말이든 아니든 대답 뒤에는 하이 길눈 없이 10초 이어 들음(딩동). 말씀이 없으면 조용히 닫음
        // 2.94.0 (261120-A82, 이사장님 승인 2026-11-20 「1」, 아이폰 2.129.0과 같음) 길눈이 일하는 중(안내·걷기·찾기)이면 길눈이 여쭌 때만 한 번 이어 듣고,
        //   묻지 않은 대답 뒤에는 이어 듣지 않고 바로 부름말 기다림으로 — 옆에서 하는 말을 알아듣고 「바꿀까요?」를 거듭 여쭈다 하던 일을 잊던 일
        // 2.95.0 (261121-A83, 이사장님 승인 2026-11-21 「1」, 아이폰 2.130.0과 같음) 새 말은 언제나 부름말(길눈아·하이 길눈)로 시작 — 길눈이 여쭌 대화 안에서만 부름말 없이 이어 들음(첫 화면도 같음)
        if (!mutneun) Girok.namgi("ieo_an", mapOf("kkadak" to (if (ilhaneunJung) "iljung" else "bureum_pilyo")))
        if (!ieoGeumman && ieoSu < 20 && GinGeup.sangtae == GinGeupSangtae.EOPSEUM && mutneun) {
            malHuHagi(t) {
                if (sd == sedae && sangtae == MalSangtae.SWIM && !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung) {   // 2.31.0 편집 중에는 저절로 이어 듣지 않음, 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 전화 중에도
                    ieoSu += 1
                    jadongYeolim += 1
                    yeolgi(true)
                }
            }
        } else {
            ieoGeumman = false
            ieoSu = 0
            jadongYeolim = 0
            Sori.mal(t)
            Girok.namgi("dap_kkeut")
        }
    }

    /** 길눈이 말하기(말소리를 끄셨으면 Sori 가 톡백으로) */
    private fun malHam(t: String) { Sori.mal(t) }

    /** 말하고 다 말한 뒤 f — 말이 끝났다는 신호가 안 와도 말 길이만큼만 기다림(아이폰 2.31.0 daehwaMal) */
    private fun malHuHagi(t: String, f: () -> Unit) {
        var han = false
        val g: () -> Unit = { if (!han) { han = true; f() } }
        Sori.mal(t, MalGeup.ANNAE, g)   // 말을 마치면 Sori 가 g 를 부름(Sori 안에도 끝남 지킴이가 있음)
        val bae = listOf(1.6, 1.3, 1.0, 0.85, 0.75)[Seoljeong.bbareugiDan.coerceIn(0, 4)]
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 시간으로 여는 것은 넉넉한 예비로만 — 말이 줄에 밀려 늦게 나올 때 대답 도중 마이크를 먼저 열던 일
        val eosim = 500 + t.length * 170 * bae + 900
        main.postDelayed({ g() }, max(eosim * 1.6, eosim + 3000).toLong())
    }

    // MARK: 알아듣고 하기

    /** 알아들은 말들로 할 일을 하고, 대답(dap)을 꼭 한 번 부름 — (할 말, 묻는 말인가) */
    /** 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 카메라 눈은 그 일 하나에만 — 카메라 눈이 켜져 있을 때 다른 일을 시키시면(알아들은 말일 때만) 카메라 눈을 끄고
     *  대답 앞에 「지폐와 색깔 알아보기를 껐습니다」 한 마디만 붙임. 카메라 눈을 여는 말·다시 말해·말 빠르게 같은 말, 못 알아들은 말, 말벗과 나눈 이야기로는 끄지 않음 */
    private var motAlHam = false
    fun cheori(alts0: List<String>, dap: (String, Boolean) -> Unit) {
        motAlHam = false
        val t0 = MalSajeon.ttuk(alts0.firstOrNull() ?: "")
        if (KameraNunIl.kyeojinIreum() == null || t0.isEmpty() || KameraNunIl.jagiMal(t0)) { cheoriSok(alts0, dap); return }
        var hanBeon = false
        cheoriSok(alts0) { m, b ->
            if (!hanBeon) {
                hanBeon = true
                val k = if (!motAlHam) KameraNunIl.kkeugi() else null
                if (k != null) { dap(if (m.isEmpty()) k else "$k $m", b); return@cheoriSok }
            }
            dap(m, b)
        }
    }

    /** 2.100.0 (261125, 아이폰 2.135.0과 같음) 「제기동 LED 센터」처럼 LVD를 LED로 들은 말을 바로잡음 */
    private val ledLvdRe = Regex("(?i)(LED|엘이디|엘디|엘브디|엘비디)\\s*센터")
    fun ledLvd(t: String): String = ledLvdRe.replace(t, "LVD 센터")

    private val ESEO_KKAJI_RE = Regex("^(.+?)에서\\s*(.+?)까지(\\s*(가자|가 줘|가줘|가는 길.*|안내.*|알려.*|어떻게.*))?$")

    private fun cheoriSok(alts0: List<String>, dap: (String, Boolean) -> Unit) {
        AnnaeEngine.dochakNoki()   // 열두째 과제 — 도착해 끝난 가실 곳은 새 말씀 앞에 놓음
        var alts = alts0.map { gilMalDadeum(ledLvd(beonhoSutja(it.trim()))) }.filter { it.isNotEmpty() }   // 빌드 12 「목적지 ○○」「○○ 출발」
        // 2.502.0 (261206, 이사장님 승인 「그래」, 아이폰과 같음) 「불광역에서 이호철 북콘서트장까지」 — △△로 가자는 말로 받음(얼마나 걸려는 그대로)
        alts.firstOrNull()?.let { a0 ->
            if (!a0.contains("걸려") && !a0.contains("얼마") && !a0.contains("몇 분") && !a0.contains("몇분")) {
                ESEO_KKAJI_RE.find(a0)?.let { m ->
                    val mokMal = m.groupValues[2].trim()
                    if (mokMal.length >= 2) { Girok.namgi("eseo_kkaji", mapOf("mal" to a0.take(40), "mok" to mokMal)); alts = listOf("$mokMal 가자") }
                }
            }
        }
        val t = alts.firstOrNull()
        if (t == null) { dap("말씀이 들리지 않았습니다.", false); return }
        // 2.516.11 (이사장님 12-28 0시 7분 「기능을 사용하고 있는데 다른 기능이 튀어 드는거」) 통역 중에는 통역을 마치는 말만 받고 다른 말은 버림(아이폰과 같음)
        if (Tongyeok.dolda) {
            if (alts.any { Tongyeok.kkeutMal(MalSajeon.ttuk(it)) }) { hwaginBiugi(); Tongyeok.kkeut("말씀"); dap("통역을 마칩니다.", false); return }
            // 2.516.17 (할일장 대클 29번, 이사장님 12-28 22시 41분 「그래」, 아이폰과 같음) 버리지 않고 통역으로 넘겨 상대의 말로 옮김
            Girok.namgi("malhagi_tongyeok_mageum", mapOf("mal" to t.take(30), "omgim" to true))
            hwaginBiugi(); dap("", false); Tongyeok.malroOmgigi(t); return
        }
        // 2.516.18 (261230, 이사장님 12-30 20시 36분 「1」, 아이폰과 같음) 119를 부르시는 말은 다른 물음(버스 번호·일정·탈것)에 걸려 있어도 가장 먼저 받음
        run {
            val zb = MalSajeon.ttuk(t)
            if (System.currentTimeMillis() - bisangDaegi < 120000 && zb.isNotEmpty()) {
                bisangDaegi = 0L   // 다른 일을 말씀하시면 거둠 — 나중의 「네」가 119로 가지 않게
                when (bisangDap(zb)) {
                    true -> { hwaginBiugi(); dap("119 전화 화면을 엽니다. 화면 아래쪽 통화 단추를 두 번 누르십시오.", false); ChaBureugi.bisangGeolgi(); return }
                    false -> { hwaginBiugi(); dap("알겠습니다. 걸지 않겠습니다.", false); return }
                    null -> {}
                }
            }
            if (geupMal(zb)) { bisangMutgi(t, dap); return }
        }
        // 2.505.0 (261218, 이사장님 12-18) 나만의 길 — 시작·표시·도착·이름·따라 걷기
        NaeGeurigi.malDap(alts0.firstOrNull() ?: t, hwalseong?.get(), ctx)?.let { (m, ieo) -> hwaginBiugi(); dap(m, ieo); return }
        val s = MalSajeon
        val z = MalSajeon.ttuk(t)
        // 2.504.0 (261213-A111, 이사장님 12-13 15시 4분 「1」, 아이폰과 같음) 비행기 빈자리를 찾는 동안(진행 음향이 나는 동안)에는 「그만」만 알아들음
        if (HanggongJosa.dolgo) {
            if (z.contains("그만") || geumanMan(z) || kkeutMal(z)) { HanggongJosa.geuman(); dap("빈자리 찾기를 그만두겠습니다.", false) }
            else { Girok.namgi("josa_jung_geonneom", mapOf("mal" to t.take(30))); dap("", false) }
            return
        }
        // 2.504.0 (261213-A111, 이사장님 15시 18분 「1」, 아이폰과 같음) 찾은 결과에서 고르기 — 번호만·내용만·둘 다, 「예매해 줘」만 하시면 찾은 결과를 지키고 여쭘
        // 2.504.0 (261213-A114) 무엇으로 가실지 여쭌 대답
        talMureum?.let { tm ->
            talMureum = null
            if (System.currentTimeMillis() - tm.second < 120000L) {
                if (z.contains("그만") || z.contains("취소") || geumanMan(z) || kkeutMal(z)) { dap("표 예매를 그만두겠습니다.", false); return }
                val d2 = when { z.contains("비행기") || z.contains("항공") -> "비행기표"; z.contains("시외") -> "시외버스표"; z.contains("고속") || z.contains("버스") -> "고속버스표"; z.contains("배") || z.contains("여객선") -> "여객선"; else -> null }
                if (d2 != null) { val t2 = "${tm.first} $d2"; pyoMureumHagi(t2, MalSajeon.ttuk(t2), dap); return }
                talMureum = tm.first to System.currentTimeMillis()
                dap("비행기, 고속버스, 시외버스, 여객선 가운데 하나로 말씀해 주십시오.", true)
                return
            }
        }
        if (pyoJul == null && chajeunGoreugi(z, dap)) return
        // 2.504.0 (이사장님 12-12 17시 5분 「길눈 표예매 과정 스토리」, 아이폰과 같음) 표 예매 묻고 답하기의 대답
        pyoJul?.let { pj ->
            if (System.currentTimeMillis() - pj.ttae > 180000L) { pyoJul = null; return@let }
            if ((z.length <= 10 && listOf("그만", "취소", "됐어", "안해", "필요없").any { z.startsWith(it) || z.endsWith(it) }) || geumanMan(z) || kkeutMal(z)) {
                pyoJul = null; dap("표 예매를 그만두겠습니다.", false); return
            }
            // 2.504.0 (261217-A122, 이사장님 시험 12-17 12시 51분, 아이폰 I121과 같음) 묻는 중에 「비행기 아니」면 그만두고, 「고속버스 예매하자」면 그 예매로 새로 시작
            if (listOf("비행기", "항공", "고속버스", "시외버스", "여객선", "배편", "기차", "열차").any { z.contains(it) } && !z.contains("예매") && listOf("아니", "말고", "안타", "싫").any { z.contains(it) }) {
                pyoJul = null; Girok.namgi("pyo_tal_aniya", mapOf("mal" to z.take(20)))
                dap("${pj.tal} 예매를 그만두었습니다. 다른 것으로 가시려면 고속버스 예매하자, 여객선 예매하자처럼 말씀해 주십시오.", false); return
            }
            if (z.contains("예매") && listOf("비행기", "항공", "고속버스", "시외버스", "여객선", "배편", "기차", "열차").any { z.contains(it) }) {
                pyoJul = null; Girok.namgi("pyo_tal_bakkum", mapOf("mal" to z.take(20)))
                pyoMureumHagi(t, z, dap); return
            }
            // 2.504.0 (261213-A110, 이사장님 승인, 아이폰과 같음) 묻는 중에 들린 「시리야」·「길눈아」 같은 부르는 말은 대답으로 받지 않고 다시 여쭘
            if (z.length <= 10 && bureumMalMan(z)) {
                Girok.namgi("pyo_bureum_geonneom", mapOf("dan" to pj.dan)); pyoMutgi(pj.dan, pj.mureum, dap); return
            }
            if (z.length <= 12 && (z.startsWith("다시") || z.contains("다시말") || z.contains("다시읽") || z.contains("뭐라고") || motDeureumMal(z))) {
                Girok.namgi("pyo_dasi", mapOf("dan" to pj.dan)); pyoMutgi(pj.dan, pj.mureum, dap); return
            }
            when (pj.dan) {
                1 -> {
                    val n = pyoNalPuri(t)
                    if (n != null) {
                        pj.nal = n.first; pj.nalMal = n.second
                        if (pj.chulK.isNotEmpty()) pyoMachim("", dap)   // 2.509.0 구간을 먼저 정해 두었으면 곧바로 찾기
                        else if (pj.dochak.isEmpty()) pyoMutgi(2, "${n.second}에 떠나십니다. 어디로 가시나요? 제주, 부산처럼 말씀해 주십시오.", dap)
                        else pyoHuboChatgi(pj.dochak, false, "${n.second}에 떠나십니다. ", dap)
                    } else pyoMutgi(1, "날짜를 알아듣지 못했습니다. 27년 4월 13일 오후 3시처럼 년, 월, 일로 말씀해 주십시오. 지난 날짜는 예매할 수 없습니다.", dap)
                    return
                }
                2, 4 -> {
                    // 2.504.0 (261213-A120, 아이폰 I119와 같음) 앞서 정한 곳을 가리키는 말(「조금 전에 정했잖아」) — 길찾기에서 찾은 곳을 쓰고, 없으면 까닭을 말씀드림
                    if (listOf("정했", "했잖", "말했", "아까", "방금", "조금전", "알잖", "찾았잖").any { z.contains(it) }) {
                        Girok.namgi("pyo_apmal", mapOf("dan" to pj.dan))
                        val gm = gilMokjeok(); val jd = jigeumDosi()
                        if (pj.dan == 2 && gm != null) { pj.dochak = gm.second; pyoHuboChatgi(gm.second, false, "네, 길찾기에서 찾으신 ${gm.first} 쪽, ${malEuro(gm.second)} 찾겠습니다. ", dap) }
                        else if (pj.dan == 4 && jd != null) pyoHuboChatgi(jd, true, "네, 지금 계신 ${jd}에서 떠나시는 것으로 찾겠습니다. ", dap)
                        else pyoMutgi(pj.dan, "죄송합니다. 길눈이 앞서 정하신 곳을 찾지 못했습니다. " + (if (pj.dan == 2) "가실 도시 이름을 한 번만 더 말씀해 주십시오. 부산, 제주처럼요." else "떠나실 도시 이름을 한 번만 더 말씀해 주십시오. 서울, 수원처럼요."), dap)
                        return
                    }
                    val mal = t.replace(Regex("(에서|으로|로|에)?\\s*(출발|떠나|가)?\\s*(요|해요|해|할게요|할게|합니다|입니다|이요|예요|야)?\\s*$"), "").replace(Regex("\\s"), "").let { if (it.length < 2) t.replace(Regex("\\s"), "") else it }   // 「동해」처럼 끝이 「해」인 곳
                    if (mal.length in 2..14) pyoHuboChatgi(mal, pj.dan == 4, "", dap)
                    else pyoMutgi(pj.dan, if (pj.dan == 2) "어디로 가시는지 도시 이름으로 말씀해 주십시오. 제주, 부산처럼요." else "어디서 출발하시는지 도시 이름으로 말씀해 주십시오. 서울, 수원처럼요.", dap)
                    return
                }
                3, 5 -> {
                    val i = pyoGorim(t, pj.hubo)
                    // 2.504.0 (261213-A119) 고르기 대신 다른 도시 이름 — 그 도시의 공항·터미널로 다시 찾음
                    val dd = t.replace(Regex("(에서|으로|로|에)?\\s*(출발|떠나|가)?\\s*(요|해요|해|할게요|할게|합니다|입니다|이요|예요|야)?\\s*$"), "").replace(Regex("\\s"), "")
                    if (i != null) pyoGoreun(i, pj.dan == 5, "", dap)
                    else if (dd.length in 2..8 && Regex("^[가-힣]+$").matches(dd) && listOf("몇번", "다시", "그거", "이거").none { dd.contains(it) }) pyoHuboChatgi(dd, pj.dan == 5, "", dap)
                    else pyoMutgi(pj.dan, "고르신 곳을 알아듣지 못했습니다. " + pj.mureum, dap)
                    return
                }
                7 -> {   // 2.509.0 (261220) 오전·오후
                    val w = if (listOf("오후", "저녁", "낮", "밤").any { z.contains(it) } || z.startsWith("2번") || z.startsWith("이번")) "오후"
                        else if (listOf("오전", "아침", "새벽").any { z.contains(it) } || z.startsWith("1번") || z.startsWith("일번")) "오전" else ""
                    if (w.isEmpty()) pyoMutgi(7, "알아듣지 못했습니다. " + pj.mureum, dap) else ojeonOhuNeoki(w, dap)
                    return
                }
                6 -> {   // 2.509.0 그 구간에 있는 다른 교통수단 가운데
                    val nm = listOf("비행기" to "hanggong", "항공" to "hanggong", "고속" to "gosok", "시외" to "siwoe", "배" to "bae", "여객선" to "bae")
                    var j = nm.firstOrNull { z.contains(it.first) && pj.ttan.contains(it.second) }?.second
                    if (j == null && pj.ttan.size == 1 && !z.startsWith("아니") && listOf("네", "예", "응", "어", "그래", "좋아", "해줘").any { z.startsWith(it) }) j = pj.ttan[0]
                    if (j == null) pyoGorim(t, pj.ttan.map { Pair(PYO_IREUM[it] ?: "", it) })?.let { j = pj.ttan[it] }
                    val jj = j
                    if (jj != null) {
                        pj.jong = jj; pj.tal = mapOf("hanggong" to "비행기표", "gosok" to "고속버스표", "siwoe" to "시외버스표", "bae" to "배편")[jj] ?: pj.tal; pj.ttan = emptyList()
                        pyoHuboChatgi(pj.dochak, false, "", dap)
                    } else if (z.startsWith("아니") || z.contains("안가")) { pyoJul = null; dap("표 예매를 그만두겠습니다.", false) }
                    else pyoMutgi(6, "알아듣지 못했습니다. " + pj.mureum, dap)
                    return
                }
                else -> pyoJul = null
            }
        }
        // 2.504.0 (이사장님 12-12 17시 5분, 아이폰과 같음) 「코레일 회원번호 알려 줘」·「코레일 회원번호 1234 적어 줘」 — 적어 둔 회원번호를 말과 글로
        // 2.515.0 (261222-A141, 이사장님 승인, 아이폰과 같음) 「복지카드 보여 줘」 크게 띄우기, 「주민등록번호 알려 줘」·「카드 번호 알려 줘」 확인 뒤 읽기
        ctx?.let { if (seoryuChuri(it, z, dap)) return }
        hoewonMal(t, z)?.let { Girok.namgi("hoewon_mal"); dap(it, false); return }
        // 2.502.0 (261206, 아이폰과 같음) 「변경된 사항 알려줘」 — 이번 판에서 달라진 점을 읽음
        if (z.length <= 16 && listOf("변경된사항", "변경사항", "바뀐거", "바뀐것", "바뀐점", "달라진", "새기능", "새로운기능", "업데이트내용", "업그레이드내용", "새판").any { z.contains(it) }) {
            val g = Pan.girok.firstOrNull()
            if (g != null) {
                hwaginBiugi()
                Girok.namgi("bakkwin_mal", mapOf("pan" to g.pan))
                val nae = g.naeyong.filter { !it.startsWith("도움말") }.take(6).mapIndexed { i, x ->
                    "${i + 1}. " + x.substringBefore(" — ").replace("★", "").replace(Regex("\\([^)]*\\)"), "").trim()
                }
                dap("길눈 ${g.pan}에서 달라진 점입니다. " + nae.joinToString(". ") + ".", false)
                return
            }
        }
        val ydNow = System.currentTimeMillis()
        // 0-G. 2.516.18 둘째 과제 「그만」(아이폰과 같음) — 무엇을 여쭙는 중이면 그 물음만 거둠. 「아니요」로 받아 안내를 시작하거나 번호로 듣지 않게 가장 앞에서
        if ((geumanMan(z) || kkeutMal(z)) && GinGeup.sangtae == GinGeupSangtae.EOPSEUM && !Gangjwa.teulneunJung) {
            TomakDeutgi.meomchugi()   // 2.516.18 여섯째 과제 — 「그만」이면 자원봉사자 목소리도 그침
            val jean = GilGyehoek.jeanJung != null && GilGyehoek.jigeum == null
            val jariMul = MalgilEngine.jariMutneun && MalgilEngine.geotneun
            val mutdeon = ydNow - beoseuMureumTtae < 90000 || (majimakMureum(ydNow) ?: "jeom") != "jeom" || YeojeongMal.bangsikMutneunJung || jean || jariMul || YeojeongMiri.hwalseong
            if (jean) GilGyehoek.geuman("geuman")
            YeojeongMiri.geuman()
            // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 점지도는 여쭙는 것이 아니라 알리는 것. 「그만」이면 말만 멈추고 곧 시작, 「안내 끝」이면 거둠(아래 여정 끝내기가 마침)
            if (JeomEngine.muleum != null) {
                YeojeongMal.mureumBiugi()
                if (kkeutMal(z)) JeomEngine.muleumJiugi()
            }
            if (mutdeon) {
                Girok.namgi("geuman_mureum", mapOf("mal" to z.take(12)))
                beoseuMureumTtae = 0L
                hwaginBiugi()
                if (jariMul) MalgilEngine.geuman(false)
                // 어떻게 가실지 여쭙기만 하고 아직 떠나지 않은 가실 곳도 거둠
                if (YeojeongEngine.jigeum?.danggye == Danggye.EOTTEOKE && JeomEngine.muleum == null && !JeomEngine.bulleoneun) YeojeongEngine.kkeut()
                YeojeongMal.chajeunJiugi(); YeojeongMal.talgeotDaegiNoki(null)   // 열한째 과제 — 여쭙던 곳도 거둠
                if (geumanMan(z) || !gilAnnaeJung) {
                    Sori.meomchugi()
                    dap(("알겠습니다. 그만두었습니다. " + gyesokMal()).trim(), false)
                    return
                }
            }
        }
        // 0-BS. 2.502.0 (261206, 아이폰과 같음) 버스 타기 — 「몇 번 버스를 타십니까?」의 대답, 「7212번 탈 거야」, 「오는 버스 다」, 「버스 안내 그만」
        val bsMureum = ydNow - beoseuMureumTtae < 90000
        // 열여섯째 과제 — 「143번 버스 탔어」가 버스 번호를 버리고 정류장 안내를 켜지 않던 것(12-31 14시 6분)
        if (z.contains("번") && z.contains("탔") && !z.contains("출구") && !z.contains("호선") && !z.contains("지하철")) BeoseuTagi.beonhoChatgi(z)?.let { n ->
            beoseuMureumTtae = 0L; hwaginBiugi(); dap("", false); BeoseuTagi.tatda(n); return
        }
        // 2.516.19 버스 안에서 「몇 정거장 남았어」·「지금 어디쯤이야」 — 지금 자리에서 찾은 점으로(아이폰과 같음)
        if (listOf("몇정거장", "몇정류장", "어디쯤", "얼마나남", "다음정류장", "이번정류장").any { z.contains(it) }) BeoseuTagi.jigeumMal()?.let { dap(it, false); return }
        // 2.516.19 (할일장 대클 114번, 아이폰과 같음) 버스로 가시는 중의 「몇 번 버스 타」·「어디서 내려」
        if (YeojeongEngine.jigeum?.beoseu != null) {
            val nr = BeoseuTagi.naerilNm; val gm0 = BeoseuTagi.gilMal
            if (nr != null && listOf("어디서내려", "어디서내리", "어디에서내려", "내릴정류장").any { z.contains(it) }) { dap("$nr 정류장에서 내리십니다.", false); return }
            if (gm0 != null && BeoseuTagi.sangtae != BeoseuTagi.Sangtae.TAGO && (z.contains("몇정거장") || z.contains("몇정류장"))) { dap("아직 버스에 타지 않으셨습니다. $gm0", false); return }
        }
        BeoseuTagi.gilMal?.let { m ->
            if (YeojeongEngine.jigeum?.beoseu != null && listOf("몇번버스", "무슨버스", "버스몇번", "어디서내려", "어디서내리", "어디에서내려", "내릴정류장", "어디서타").any { z.contains(it) }) { dap(m, false); return }
        }
        if (bsMureum || BeoseuTagi.sangtae != BeoseuTagi.Sangtae.EOPSEUM || listOf("번탈", "번기다", "번지켜", "번버스탈").any { z.contains(it) }) {
            if (z.contains("오는버스") && (z.contains("다") || z.contains("모두") || z.contains("전부"))) {
                beoseuMureumTtae = 0L; hwaginBiugi(); dap("", false); BeoseuTagi.moduIlgi(); return
            }
            if (BeoseuTagi.sangtae != BeoseuTagi.Sangtae.EOPSEUM && listOf("버스안내그만", "버스안내끝", "버스그만").any { z.startsWith(it) }) {
                beoseuMureumTtae = 0L; hwaginBiugi(); BeoseuTagi.kkeut(); dap("버스 안내를 멈췄습니다.", false); return
            }
            val n = BeoseuTagi.beonhoChatgi(z)
            if (n != null && (bsMureum || (z.contains("번") && !z.contains("출구") && listOf("탈", "기다", "지켜", "버스").any { z.contains(it) }))) {
                beoseuMureumTtae = 0L; hwaginBiugi(); dap("", false); BeoseuTagi.beonhoJeong(n); return
            }
            if (bsMureum && z.length <= 12 && !GeonuiEngine.aniyo(z)) {
                beoseuMureumTtae = System.currentTimeMillis()
                dap("번호를 알아듣지 못했습니다. 칠 이 일 이 번처럼 숫자로 한 번 더 말씀해 주십시오.", true)
                return
            }
            if (bsMureum) beoseuMureumTtae = 0L
        }
        // 2.106.0 (261126, 이사장님 승인 「이번 판에 꼭 넣어서」, 아이폰 2.141.0과 같음) 「길눈아, 건의할게」·「소감 말할게」
        if (GeonuiEngine.sijakMal(z)) {
            val (m, ieo) = GeonuiEngine.sijak()
            dap(m, ieo)
            return
        }
        GeonuiEngine.jeonhalMal(t)?.let { jm ->   // 2.516.17 「대클에게 고맙다고 전해」(아이폰과 같음)
            val (m, ieo) = GeonuiEngine.jeonhagi(jm)
            dap(m, ieo)
            return
        }
        val jm = JeomEngine
        val now = System.currentTimeMillis()
        if (now - mureumTtae > 60000) mutneunJung = false   // 여쭌 지 1분이 지나면 잊음(아니라고 듣고 걷기 시작하지 않게)
        Girok.namgi("malhagi", mapOf("gil" to z.length))

        // 0-SG. 2.502.0 (261205, 이사장님 발안·승인 「1」, 아이폰과 같음) 사용법 동영상을 트는 동안 「그만」·「다음 편」·「다시」
        if (Gangjwa.teulneunJung && z.length <= 10) {
            val m = when {
                listOf("그만", "닫아", "닫기", "꺼", "멈춰", "끝", "나가").any { z.startsWith(it) } -> "geuman"
                z.startsWith("다음") -> "daeum"
                z.startsWith("다시") || z.startsWith("처음부터") -> "dasi"
                else -> null
            }
            if (m != null) {
                hwaginBiugi()
                Girok.namgi("sayong_mal_son", mapOf("m" to m))
                Gangjwa.malMyeong(m)
                dap("", false)
                return
            }
        }
        // 0. 하던 일 멈추기 — 따라 걷기·신호기 찾기·묻던 말을 모두 멈춤
        if (s.itda(alts, "hadeon_meomchum") && z.length <= 10) {
            dap("", false)
            AnnaeEngine.haneunIlMeomchum()   // 2.7.0 묶음 b1 — 여정·따라 걷기·지하철·되짚어 나가기·말로 그린 길·묻던 말·신호기 찾기·카메라 눈·길눈 말을 모두 멈추고 첫 화면으로(말은 한 번)
            return
        }
        // 0-T. 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 「틀렸어」 — 무엇을 하고 있든 「알겠습니다」라고 하고 바로 앞 단계로 되돌림
        if (z.contains("틀렸") && z.length <= 14) {
            hwaginBiugi()
            dap("", false)
            AnnaeEngine.doedolligi()
            return
        }
        // 0-MG. 2.501.0 (261205, 이사장님 건의·승인 「1」, 아이폰과 같음) 말로 그린 길 — 「지금 어디 계십니까」의 대답, 걷는 중 「다음」·「이전 단계」·「지금 ○○이야」
        if ((MalgilEngine.jariMutneun || MalgilEngine.geotneun) && MalgilEngine.malBatgi(t)) {
            dap("", false)
            return
        }
        // 0-YG. 2.504.0 (261217-A123, 이사장님 승인 2026-12-17, 아이폰과 같음) 점지도를 따라 걷는 중 「여기야」·「여기 계단이야」 — 만져서 아는 표시로 자리를 맞춤
        // 2.516.18 여섯째 과제 경고 말 짧게(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 「말 짧게 해」·「경고 자세히 해 줘」
        JeomMalGilyi.mal(z, JeomEngine.georeoJung)?.let { g ->
            hwaginBiugi()
            // 2.516.18 점지도나 경고라고 콕 집지 않으셨으면 말 길이 모두(아이폰과 같음)
            if (!z.contains("점지도") && !z.contains("경고")) { malGiliJeong(g + 1); Girok.namgi("mal_gili", mapOf("v" to g + 1)); dap(malGiliMal(g + 1), false); return }
            JeomSeol.malGilyi = g
            Girok.namgi("jeom_mal_gilyi", mapOf("gap" to g))
            dap(JeomMalGilyi.MAL[g], false)
            return
        }
        JeomEngine.yeogiBatda(z)?.let { d ->
            hwaginBiugi()
            dap(d.first, d.second)
            return
        }
        // 0-JD. 2.501.0 (261205, 이사장님 승인 「순서대로하자」, 아이폰과 같음) 「여기를 쓰레기장으로 담아 줘」 — 지도에 없는 나만의 곳을 말로 즐겨찾기에 담음
        JEULGYEO_MAL_RE.find(z)?.let { mr ->
            val nm = mr.value.replace(Regex("^(지금여기|지금자리|여기|이곳|이자리)(를|을|는)?"), "")
                .replace(Regex("(으로|로|이라고|라고)(즐겨찾기에)?(담아|저장|기억)$"), "").trim()
            if (nm.isNotEmpty() && nm != "길") {
                hwaginBiugi()
                Girok.namgi("jeulgyeo_mal", mapOf("ireum" to nm.take(12)))
                val w = Wichi.jigeum
                if (w == null) { dap("아직 지금 자리를 잡는 중입니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
                if (w.ochae > 30) { dap("지금은 위성이 흐려 자리가 ${w.ochae.toInt()}미터쯤 어긋날 수 있습니다. 밖으로 나가 다시 말씀해 주십시오.", false); return }
                Chatgi.juso(w.lat, w.lon) { juso ->
                    // 2.516.9 (할일장 대클 6번, 아이폰과 같음) 둘레에 이름이 한두 글자만 다른 정식 장소가 있으면 정식 이름으로
                    Chatgi.bareunIreum(nm, w.lat, w.lon) { b ->
                        main.post {
                            val nm2 = b?.ireum ?: nm
                            val deureun = if (b == null) "" else " 들은 말은 ${nm}이었는데, 바로 곁의 $nm2${euro(nm2)} 바로잡았습니다."
                            if (b != null) Girok.namgi("jeulgyeo_mal_barojapgi", mapOf("jeon" to nm.take(12), "hu" to nm2.take(12)))
                            if (Jeulgyeo.damgi(Jangso(nm2, juso ?: "", w.lat, w.lon)))
                                dap("지금 자리를 $nm2${eul(nm2)} 즐겨찾기에 담았습니다.$deureun 다음부터 $nm2${euro(nm2)} 가자라고 말씀하시면 됩니다.", false)
                            else dap("같은 이름이나 같은 자리가 이미 즐겨찾기에 담겨 있습니다.", false)
                        }
                    }
                }
                return
            }
        }
        // 0-AN. 2.501.0 (261205, 이사장님 승인 「순서대로하자」, 아이폰과 같음) 「안내해 주세요」·「다시 안내해 주세요」 — 가실 곳 없이 안내만 청하신 말
        //   (12-05 처음 쓰신 안드로이드 한 분이 네 번 말씀하셨는데 길눈이 알아듣지 못한 일) 안내 중이면 마지막 안내를 다시, 아니면 가실 곳을 여쭘
        if (ANNAE_MAN_RE.containsMatchIn(z)) {
            hwaginBiugi()
            Girok.namgi("annae_man", mapOf("mal" to z.take(20)))
            if (DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE || YeojeongEngine.jigeum != null) {
                dap(if (ijeonMal.isEmpty()) "지금 들려 드릴 안내가 없습니다. 가실 곳을 말씀해 주십시오." else ijeonMal, false)
            } else {
                mureumChoGihwa()
                dap("네, $ho, 어디로 안내해 드릴까요? 가실 곳을 말씀해 주십시오. 보기를 들면 약수역으로 가자처럼 말씀하시면 됩니다.", true)
            }
            return
        }
        // 0-SY. 2.502.0 (261205, 이사장님 발안·승인 「1」, 아이폰과 같음) 사용법 동영상 — 「음향신호기 사용법 알려 줘」·「동영상 보기」·「어떻게 하는 거야」
        //   기능 이름이 있으면 그 편을 찾아 「틀어 드릴까요?」, 없으면 어느 기능인지 여쭘. 길 안내 중에는 「사용법·동영상·강의」가 든 말만
        if (now - sayongTtae > 120000) { sayongDaegi = null; sayongGoreum = false }
        val sd = sayongDaegi
        if (sd != null) {
            if (GeonuiEngine.ne(z)) { sayongDaegi = null; hwaginBiugi(); sayongTeulgi(sd, dap); return }
            if (GeonuiEngine.aniyo(z)) { sayongDaegi = null; hwaginBiugi(); dap("알겠습니다.", false); return }
        }
        if (sayongGoreum) {
            val p0 = if (z.startsWith("처음")) Gangjwa.pyeon.firstOrNull() else Gangjwa.malChatgi(Gangjwa.gineungMal(z))
            if (p0 != null) { sayongGoreum = false; hwaginBiugi(); sayongTeulgi(p0, dap); return }
            if (z.length <= 12 && !GeonuiEngine.aniyo(z)) {
                sayongTtae = now
                Girok.namgi("sayong_mot", mapOf("mal" to z.take(20)))
                dap("그 기능의 동영상을 찾지 못했습니다. 다른 이름으로 말씀해 주시거나, 처음부터 보시려면 처음이라고 하십시오.", true)
                return
            }
            sayongGoreum = false
        }
        val annaeJung0 = DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE || YeojeongEngine.jigeum != null
        if (Gangjwa.mutneunMal(z, annaeJung0) && (!annaeJung0 || Regex("(사용법|동영상|강의)").containsMatchIn(z))) {
            hwaginBiugi()
            Girok.namgi("sayong_mal", mapOf("mal" to z.take(30)))
            val c = ctx
            if (Gangjwa.pyeon.isEmpty() && c != null) Gangjwa.damunGeot(c)
            if (Gangjwa.pyeon.isEmpty()) {
                if (c != null) Gangjwa.batgi(c) {}
                dap("사용법 동영상 차례를 받는 중입니다. 잠시 뒤 다시 말씀해 주십시오.", false)
                return
            }
            val p = Gangjwa.malChatgi(Gangjwa.gineungMal(z))
            if (p != null) {
                mureumChoGihwa()
                sayongDaegi = p
                sayongTtae = now
                mureumTtae = now
                dap("${p.title}, 이 사용법 동영상을 틀어 드릴까요?", true)
                return
            }
            mureumChoGihwa()
            sayongGoreum = true
            sayongTtae = now
            mureumTtae = now
            dap("어느 기능의 사용법이 궁금하십니까? 길 찾기, 음향신호기, 말로 적은 나만의 길처럼 말씀해 주십시오. 처음부터 보시려면 처음이라고 하십시오.", true)
            return
        }
        // 0-Y. 2.73.0 (261024-A61, 이사장님 지시 2026-10-24) 타신 역과 지금 역 — 「약수역에서 탔어」, 「여기는 삼각지역이야」, 타신 역을 여쭌 뒤의 대답.
        //   길눈이 짐작한 자리보다 이용자의 말씀을 앞에 둠
        val yj0 = YeojeongEngine.jigeum
        val tanYeok0 = if (yj0 != null) tanYeokMal(z) else null
        if (tanYeok0 != null) {
            hwaginBiugi()
            hoseonMal(z)?.let { JihacheolEngine.hoseonHint = it }
            AnnaeEngine.tanYeokDap(tanYeok0, dap)
            return
        }
        // 「여기는 ○○이야」처럼 역 없이 하시는 말은 지하철을 타고 가시거나 타신 역을 여쭌 때만 받음(아이폰과 같음)
        val jihaAn = tanYeokMutneunJung || (yj0?.danggye == Danggye.TANEUN_JUNG && YeojeongEngine.talgeot == Talgeot.JIHACHEOL)
        // 2.516.9 (할일장 대클 7번, 아이폰과 같음) 「여기는 고속버스 터미널 역이야 약수역까지 가자」 — 지금 역과 가실 곳을 한 말에
        val yg = yeogiGaja(z, t)
        if (yg != null) {
            hwaginBiugi()
            val hm = hoseonMal(z)
            hm?.let { JihacheolEngine.hoseonHint = it }
            Girok.namgi("yeogi_gaja", mapOf("yeok" to yg.first))
            AnnaeEngine.jariBarojapgi(yg.first, hm) { m, _ -> if (m.isNotEmpty()) Sori.mal(m) }
            main.postDelayed({ cheoriSok(listOf(yg.second), dap) }, 400)
            return
        }
        // 2.516.9 (할일장 대클 7번) 지하철 안에서 「실시간」「왜 안내 안 해」「어디쯤이야」 — 지금 형편으로
        if (JihacheolEngine.dolgo && z.length <= 20 &&
            listOf("실시간", "왜안내", "안내안해", "안내를안", "안내안하", "어디쯤", "몇정거장", "얼마나남", "언제내려", "어디서내려", "어디에서내려").any { z.contains(it) }) {
            hwaginBiugi(); Girok.namgi("jiha_hyeonhwang_mal", emptyMap())
            val mk = YeojeongEngine.jigeum?.mokjeok?.ireum ?: ""
            dap((if (mk.isEmpty()) "" else "지금 $mk${roTo(mk)} 지하철로 가는 중입니다. ") + JihacheolEngine.hyeonhwang(), false); return
        }
        val yeogi0 = yeogiMal(z, jihaAn)
        if (yeogi0 != null) {
            hwaginBiugi()
            val hoMal = hoseonMal(z)
            hoMal?.let { JihacheolEngine.hoseonHint = it }
            AnnaeEngine.jariBarojapgi(yeogi0, hoMal, dap)
            return
        }
        // 0-M. 2.64.0 (261017-A52, 이사장님 승인 2026-10-17) 「집에 가자」·「사무실 가자」 — 말로 그린 길이 있으면 손 없이 바로 안내 시작(웹 길눈 malbuteugi.js 1.9에서 옮김, 아이폰과 같음)
        MalgilEngine.malroChatgi(z)?.let { (mg, ogi, ireum) ->
            dap("$ireum 말로 적은 나만의 길 안내를 시작합니다.", false)
            val cc = ctx
            if (cc != null) main.postDelayed({ MalgilEngine.sijak(cc, mg, ogi) }, 1800)
            return
        }
        // 0-0. 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 콜 취소 — "콜 취소", "콜 취소했어", "택시 취소"(아래 「그만」의 취소보다 먼저, 아이폰과 같음)
        if (kolChwisoMal(z)) {
            hwaginBiugi()
            ChaBureugi.kolPulgi("malro")
            dap("알겠습니다. 콜을 취소하신 것으로 남겼습니다.", false)
            return
        }
        // 2.29.0 차 부르기 — 배차되었습니까의 대답, 다음 수단에 걸까요, 복지카드 메일, 콜 성적표, 이용 조건, 정기 호출(아이폰 2.58.0과 같은 자리)
        // 2.80.0 (261027-A68, 이사장님 승인 2026-10-27) 듣기 예약 — 「매일 7시에 MBC 표준FM 틀어 줘」, 「30분 뒤에 라디오 꺼 줘」, 「듣기 예약 알려 줘」
        // 2.81.0 (261027-A69, 이사장님 승인 2026-10-27) 일정 — 「오늘 일정 알려 줘」, 「내일 오후 2시 국립극장 회의 넣어 줘」, 「내일 회의 3시로 바꿔 줘」, 「아침 브리핑 7시로 해 줘」
        // 2.82.0 (261027-A70, 이사장님 승인 2026-10-27 「순서대로 모두 고쳐」, 아이폰 2.117.0과 같음) 「횡단보도 어디야」, 「왜 횡단보도 말 안 해」, 「계단 있어」 — 걷는 길 자료로 바로 답함
        guganMuneun(z)?.let { gal -> hwaginBiugi(); dap(AnnaeEngine.guganDap(gal), false); return }
        // 2.516.17 (할일장 대클 67, 아이폰과 같음) 「식당 예약해 줘」를 일정으로 넣던 일 — 예약할 곳 말은 일정보다 먼저
        // 2.516.18 (할일장 대클 68, 아이폰과 같음) 「짧게 말해」, 「말 짧게」, 「보통으로 말해」, 「자세히 말하기」 — 말 길이
        // 2.516.19 (할일장 대클 136번, 아이폰과 같음) 「몇 시 방향이야」에 지금 시각을 대답하던 일 — 다음에 가실 쪽을 말함
        if (siBanghyangMal(z)) { dap(AnnaeEngine.gaSilJjokMal(), false); return }
        malGiliMalEseo(z)?.let { v -> malGiliJeong(v); Girok.namgi("mal_gili", mapOf("v" to v)); dap(malGiliMal(v), false); return }
        // 2.516.18 (이사장님 12-29 20시 14분, 아이폰과 같음) 「가까운 버스 정류장 찾아 줘·알려 줘·어디야」 — 지금 자리에서 가까운 정류장 세 곳을 거리·번호와 함께, 첫 곳은 가실 곳으로
        if (jeongryuMalMan(z)) {
            val w = Wichi.jigeum
            if (w == null) { dap("아직 위치를 잡는 중입니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
            Beoseu.gakkaun(w.lat, w.lon) { l ->
                main.post {
                    if (l.isNullOrEmpty()) { dap("가까운 버스 정류장을 찾지 못했습니다. 통신을 확인해 주십시오.", false); return@post }
                    val jul = l.take(3).mapIndexed { i, r -> "${i + 1}번 ${r.ireum}, ${Wichi.geori(w.lat, w.lon, r.lat, r.lon).toInt()}미터" + (if (r.no.isEmpty()) "" else ", 정류장 번호 ${r.no}") }
                    Girok.namgi("jeongryu_gakkaun", mapOf("su" to l.size, "jr" to l[0].ireum))
                    Sori.mal("가까운 버스 정류장은 " + jul.joinToString(". ") + "입니다. 가장 가까운 곳부터 말씀드립니다.")
                    mokjeokChatgi(t, "버스 정류장", null, false, dap)
                }
            }
            return
        }
        YeyakDoumi.malEseo(z)?.let { g -> dap("", false); YeyakDoumi.sijak(g); return }
        YeyakDoumi.jongMal(z)?.let { jy -> YeyakDoumi.jongYeyak(jy, dap); return }
        // 2.516.21 표를 찾은 뒤 20분 안의 「오후 3시 차 예매해 줘」는 일정이 아니라 예매가 받음(아이폰과 같음) — 일정의 다른 말은 그대로
        val yemaeSigan = z.contains("예매") && YemaeDoumi.majimakChatgi != null && System.currentTimeMillis() - YemaeDoumi.majimakTtae < 1_200_000L && yemaeSiganMal(z) != null
        if (yemaeSigan) Iljeong.mureumBiugi()
        if (!yemaeSigan && Iljeong.malCheori(alts, z, t, dap)) return
        if (DeutgiYeyak.malCheori(z, dap)) return
        if (ChaBureugi.malCheori(alts, z, dap)) return
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 네·아니오는 말 전체가 대답일 때만(응급실·예술의전당을 네로 듣지 않게), 그리고
        //   여러 물음이 남아 있으면 마지막에 여쭌 물음 하나에만 씀(옛 「점지도로 걸을까요」가 새 목적지·콜 확인을 가로채고 지우던 일)
        val hd = hwaginDap(alts)
        val ye = hd == HwaginDap.YE
        val ani = hd == HwaginDap.ANI
        val majimak = majimakMureum(now)
        // 2.503.0 (261208, 이사장님 승인 「1」, 아이폰과 같음) 여정 미리 듣기 — 다음·이전·다시·출발·그만
        val miMal: (String) -> Unit = { m -> dap(m, true) }
        if (z.length <= 14 && (z.contains("미리듣기") || z.contains("미리들어") || z.contains("미리들려") || z.contains("여정미리")) && !z.contains("그만")) {
            if (YeojeongMiri.sijak(miMal)) return
            dap("미리 들을 여정 계획이 없습니다. 먼저 부산 시청 가는 길 알려 줘처럼 길을 물어 주십시오.", false)
            return
        }
        if (YeojeongMiri.hwalseong && z.length <= 12) {
            val mi = YeojeongMiri
            if (listOf("다음", "다음차례", "다음거", "넘겨", "다음으로", "다음단계").any { z.startsWith(it) }) { mi.daeum(miMal); return }
            if (listOf("이전", "앞에", "앞차례", "전차례", "이전차례", "뒤로", "이전단계").any { z.startsWith(it) }) { mi.ijeon(miMal); return }
            if (listOf("다시", "한번더", "다시들려", "다시말해").any { z.startsWith(it) }) { mi.dasi(miMal); return }
            if (!ani && (z.contains("출발") || listOf("가자", "이길로", "그길로", "안내해", "시작", "네", "응", "좋아").any { z.startsWith(it) })) { dap("", false); mi.chulbal(miMal); return }
            if (ani || listOf("그만", "끝", "취소", "멈춰", "됐어", "미리듣기그만").any { z.startsWith(it) }) {
                val jean = GilGyehoek.jeanJung != null && GilGyehoek.jigeum == null
                if (jean) GilGyehoek.jeanGaengsin()
                mi.geuman()
                dap("미리 듣기를 마칩니다." + (if (jean) " 이 길로 안내할까요? 네 또는 출발이라고 말씀해 주십시오." else ""), jean)
                return
            }
        }
        // 2.107.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」, 아이폰 2.142.0과 같음) 「이 길로 안내할까요?」의 대답
        if (GilGyehoek.jeanJung != null && gyehoekDap(t, z, ye, ani, dap)) return
        // 2.7.0 묶음 b1 — 여정이 있을 때의 여정 끝·도착, "점지도로 걸을까요"의 대답(아이폰 1번·1-2번·muleum)
        if (YeojeongMal.meonjeo(alts, z, dap, majimak == "jeom", majimak == "cha")) { mureumChoGihwa(); return }
        // 1. 여정 끝·도착 — "도착", "다 왔어"를 가실 곳 이름으로 찾지 않고 따라 걷기를 마침(아이폰 2.12.7)
        val dochakMal = setOf("도착", "도착했어", "도착했다", "도착했어요", "도착했습니다", "도착이야", "도착했네", "다왔어", "다왔다", "다왔어요", "다왔습니다", "다왔네", "도착완료", "여기도착")
        val dochak = dochakMal.contains(z) || (z.startsWith("도착") && z.length <= 6 && !z.contains("까지") && !z.contains("시간"))
        // 2.516.18 「안내 종료」·「종료해 줘」·「끝내 줘」도 받음. 「안내 끝나면 알려 줘」는 마치는 말이 아님
        if (kkeutMal(z) || (s.itda(alts, "yeojeong_kkeut") && !z.contains("끝나")) || dochak) {
            mureumChoGihwa()
            if (!dochak && jm.gil == null && !jm.bulleoneun) {
                val hadeon = MunIkkeulgi.ikkeuneunJung || MalgilEngine.geotneun || DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE
                MunIkkeulgi.meomchugi()
                if (MalgilEngine.geotneun) MalgilEngine.geuman(false)
                if (DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE) DoeEngine.annaeGeuman()
                if (hadeon) { dap("안내를 마쳤습니다.", false); return }
                if (!z.contains("안내") && !z.contains("여정") && !z.contains("가") && Bangsong.naneunJung) { dap("", false); Bangsong.meomchumTogeul(); return }
            }
            if (jm.gil != null || jm.bulleoneun) {
                dap("", false)
                jm.geuman()
            } else {
                dap(if (dochak) "지금 가시는 길이 없습니다. 가실 곳을 말씀하시려면 어디로 가자라고 해 주십시오." else "지금 따라 걷는 길이 없습니다.", false)
            }
            return
        }
        // 1-1-2. 2.31.0 (261009-A19, 이사장님 승인 2026-10-09, 아이폰 2.44.0 1-3과 같음) 탈것 바로잡는 말 — "택시야", "택시 탔어", "기차야", "케이티엑스", "고속버스야"
        //      어떤 상태(지하철로 잘못 알고 있을 때 포함)에서도 받음. 곳 찾기와 섞이지 않게 가자·가줘·까지·으로가 든 말은 뺌
        if (YeojeongEngine.jigeum != null && z.length <= 14 && !z.contains("가자") && !z.contains("가줘") && !z.contains("까지") && !z.contains("으로") && !z.contains("예매")) {   // 2.504.0 「6시 KTX 예매해 줘」는 기차 예매로
            val lz = z.lowercase()
            val tk = when {
                lz.contains("ktx") || z.contains("케이티엑스") || lz.contains("srt") || z.contains("에스알티") ||
                    listOf("기차탔", "기차야", "기차예요", "기차에요", "기차입니다", "기차타고").any { z.contains(it) } -> Talgeot.GICHA
                listOf("고속버스탔", "고속버스야", "고속버스예요", "고속버스에요", "고속버스입니다", "고속버스타고").any { z.contains(it) } -> Talgeot.GOSOKBEOSEU
                // 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 배 — 아이폰과 같음
                listOf("배탔", "배야", "배예요", "배에요", "배입니다", "배타고", "여객선", "페리", "선박").any { z.contains(it) } -> Talgeot.SEONBAK
                listOf("택시탔", "택시야", "택시예요", "택시에요", "택시입니다", "택시타고").any { z.contains(it) } -> Talgeot.CHA
                else -> null
            }
            if (tk != null) {
                mureumChoGihwa()
                dap("", false)
                // 2.504.0 (261212) 「택시 탔어」 — 드라이빙 모드면 택시 요금을 세기 시작(아이폰과 같음)
                if (tk == Talgeot.CHA && z.contains("택시") && AnnaeSeoljeong.deuraibingDoem) TaxiMiteo.sijak()
                AnnaeEngine.talgeotBarojapgi(tk)
                return
            }
        }
        // 1-2. 2.6.0 긴급통화 중 그만·끊어(아이폰 2번과 같음)
        if (GinGeup.sangtae != GinGeupSangtae.EOPSEUM && (s.itda(alts, "geuman") || z.contains("끊어"))) {
            dap("", false)
            GinGeup.geumanhagi()
            return
        }
        // 1-2-2. 2.27.0 「약수역 5번 출구」를 못 찾아 가까운 다른 출구를 권한 말의 대답(아이폰 2.26.0과 같음)
        val dn = chulguDaean
        if (dn != null) {
            chulguDaean = null
            if (now - chulguDaeanTtae < 120000 && majimak == "chulgu") {   // 2.32.0 목적지 확인은 2분(아이폰과 같음)
                if (ye) { YeojeongMal.gagi(dn, chulguDaeanTg, dap, "네, "); return }
                if (ani) { dap("알겠습니다. ${ho}, 어디로 가실까요?", true); return }
            }
        }
        // 1-2-2b. 2.504.0 (261210-A108, 아이폰 case .jasehi 와 같음) 「더 자세한 위치를 말씀드릴까요?」 — 예·자세히는 자세한 말, 아니요·됐어는 건너뜀, 다른 곳은 다시 여쭘
        val jsd = jasehiDaegi
        if (jsd != null) {
            if (now - jsd.ttae >= 120000) jasehiDaegi = null
            else if (majimak == "jasehi" && !z.startsWith("예매")) {   // 2.516.23 「예매하자」의 「예」를 예라는 대답으로 받지 않음(아이폰과 같음)
                if (z.contains("다른곳") || z.contains("다른데") || z in DAEUM_MAL) { jasehiDaegi = null; YeojeongMal.chajeunJiugi(); if (daeumGot(jsd.j.ireum, dap)) return; dap(if (z in DAEUM_MAL) "더 찾은 곳이 없습니다. 다른 곳 이름을 말씀해 주십시오." else "알겠습니다. 다른 곳을 말씀해 주십시오.", true); return }
                // 빌드 12 (이사장님 12-24 15시 34분, 부산 신고) 「출발」「가자」「안내해 줘」— 그곳으로 바로 길 안내
                if (gajaMal(z) && !saeIreumItda(z, jsd.j.ireum)) { jasehiDaegi = null; Girok.namgi("chatgeun_gaja", mapOf("mok" to jsd.j.ireum.take(20))); YeojeongMal.gagi(jsd.j, null, dap, "${jsd.j.ireum}${roTo(jsd.j.ireum)} 안내합니다. "); return }
                if ((z.length <= 10 && (z.contains("자세히") || (ye && !ani))) || yeSijak(z)) { jasehiDap(true); return }
                if (z.length <= 10 && (ani || z.contains("됐어") || z.contains("괜찮아"))) { jasehiDap(false); return }
            }
        }
        // 1-2-3. 2.31.0 「여기로 안내할까요?」「목적지를 변경하실 건가요?」의 대답 — 네일 때만 그곳으로(아이폰 case .hubo 와 같음)
        val md = mokjeokDaegi
        if (md != null) {
            mokjeokDaegi = null
            if (now - mokjeokDaegiTtae < 120000 && majimak == "mokjeok") {
                if ((ye || yeSijak(z) || gajaMal(z)) && !z.startsWith("예매")) { YeojeongMal.gagi(md.first, md.second, dap, "${md.first.ireum}${roTo(md.first.ireum)} 안내합니다. "); return }   // 빌드 12 「예 알려 주세요」「출발」도
                // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 가시는 중에 「목적지를 ○○로 변경하실 건가요?」에 아니라고 하시면 지금 목적지로 계속 안내(아이폰과 같음)
                val yy = YeojeongEngine.jigeum
                if (ani && yy != null) {
                    hwaginBiugi()
                    dap("알겠습니다. ${yy.mokjeok.ireum}${roTo(yy.mokjeok.ireum)} 계속 안내합니다.", false)
                    return
                }
                if (ani || z.contains("다른곳") || z.contains("다른데") || z in DAEUM_MAL) { YeojeongMal.chajeunJiugi(); if (!ani && daeumGot(md.first.ireum, dap)) return; dap(if (z in DAEUM_MAL) "더 찾은 곳이 없습니다. 다른 곳 이름을 말씀해 주십시오." else "알겠습니다. 다른 곳을 말씀해 주십시오.", true); return }
            }
        }
        // 1-2-3b. 2.516.4 과제 11 「119에 전화할까요?」의 대답 — 네면 바로 겁니다(2분 동안)
        if (now - bisangDaegi < 120000 && z.length <= 12) {
            if (ye && !ani) { bisangDaegi = 0L; dap("119 전화 화면을 엽니다. 화면 아래쪽 통화 단추를 두 번 누르십시오.", false); ChaBureugi.bisangGeolgi(); return }
            if (ani) { bisangDaegi = 0L; dap("알겠습니다. 걸지 않겠습니다.", false); return }
        }
        // 1-2-4. 2.31.0 「○○에 전화할까요?」의 대답 — 네일 때만 겁니다
        val kd = kolDaegi
        if (kd != null) {
            // 2.53.0 (261016-A41, 이사장님 승인 2026-10-16 「2」) 딴말을 하셔도 물음을 곧바로 지우지 않고 2분 동안 기다림(아이폰과 같음)
            if (now - kolDaegiTtae >= 120000) kolDaegi = null
            else if (majimak == "kol" && hd == null && kolHwaginNe(alts)) {
                // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21 「그래」, 아이폰 2.103.0과 같음) 「오케이 알았어 네」처럼 말끝의 네, 「복지콜에 전화해 줘」「통화」도 거는 것으로 받음(같은 물음이 되풀이되던 일)
                kolDaegi = null
                Girok.namgi("malhagi_kol_georeum", mapOf("ireum" to kd.ireum))
                ChaBureugi.geolgi(kd, false, dap)
                return
            }
            else if (majimak == "kol" && z.length <= 10) {
                if (ye) {
                    kolDaegi = null
                    Girok.namgi("malhagi_kol_georeum", mapOf("ireum" to kd.ireum))
                    ChaBureugi.geolgi(kd, false, dap)
                    return
                }
                if (ani) { kolDaegi = null; dap("알겠습니다. 걸지 않겠습니다.", false); return }
            }
        }
        // 1-2-5. 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 긴급통화 「자원봉사자와 현장영상해설사에게 요청할까요?」의 대답 —
        //   네면 예 단추와 같이 두 갈래 함께 호출, 아니요면 그만(아이폰 case .neomgilkka 와 같음). 단추로 이미 고르셨으면 보통 말로 받음
        GinGeup.neomgilkkaSalpigi()   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 2분 지난 물음은 거둠
        val nt = neomgilDaegiTtae
        if (nt > 0L) {
            neomgilDaegiTtae = 0L
            if (now - nt < 120000 && majimak == "neomgil" && GinGeup.neomgilkka && GinGeup.sangtae == GinGeupSangtae.EOPSEUM && z.length <= 10) {
                if (ye) {
                    dap("", false)
                    GinGeup.hwamyeonYeolgi()
                    GinGeup.yocheong(GinGeupGalrae.DOWUM)
                    return
                }
                if (ani) {
                    GinGeup.neomgilkka = false
                    GinGeup.byeonhwa?.invoke()
                    dap("알겠습니다.", false)
                    return
                }
            }
        }
        // 1-2-6. 2.73.0 (261024-A61, 아이폰 2.105.0 case .tanYeok 과 같음) 타신 역을 여쭌 뒤의 대답 — 여정 끝·도착·탈것 바로잡기(「택시야」) 같은 말은 위에서 먼저 받음
        if (tanYeokMutneunJung && majimak == "tanyeok") {
            val talgeotMal = listOf("택시", "버스", "차", "걸어", "기차", "배").any { z.contains(it) }
            if (z.length <= 6 && !talgeotMal && listOf("아니", "몰라", "모르겠").any { z.startsWith(it) }) {
                tanYeokTtae = 0L
                dap("알겠습니다. 타신 역이 생각나시면 약수역에서 탔어처럼 말씀해 주십시오.", false)
                return
            }
            val yeokBon0 = if (YeojeongEngine.jigeum != null && !talgeotMal) yeokMalBon(z) else null
            if (yeokBon0 != null) {
                tanYeokTtae = 0L
                hoseonMal(z)?.let { JihacheolEngine.hoseonHint = it }
                AnnaeEngine.tanYeokDap(yeokBon0, dap, true)
                return
            }
        }
        // 1-3. 2.27.0 호칭을 여쭌 말의 대답(아이폰 case .hoching 과 같음)
        if (hochingMutneun && now - hochingTtae < 60000) {
            hochingMutneun = false
            var h: String = t ?: ""
            for (k in listOf("이라고 불러 줘", "라고 불러 줘", "이라고 불러줘", "라고 불러줘", "이라고 불러", "라고 불러",
                "이라고 해 줘", "라고 해 줘", "이라고", "라고", "으로 불러 줘", "로 불러 줘", "으로 불러", "로 불러")) {
                if (h.endsWith(k)) { h = h.dropLast(k.length); break }
            }
            h = h.trim()
            if (h.isEmpty() || ani) { dap("알겠습니다. 호칭은 그대로 ${ho}입니다.", false); return }   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 아니오는 말 전체로만(아이폰과 같음)
            Seoljeong.hoching = h
            Girok.namgi("hoching_bakkum")
            dap("알겠습니다. 이제 $h${irago(h)} 부르겠습니다.", false)
            return
        }
        hochingMutneun = false
        // 2. 점지도를 따라 걸을지 여쭌 말의 대답
        if (mutneunJung && huboI < hubo.size) {
            if (ye && majimak == "hubo") {   // 2.32.0 마지막에 여쭌 물음일 때만
                val h = hubo[huboI]
                mureumChoGihwa()
                dap("", false)
                geotgiSijak(h)
                return
            }
            // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 「다른」이 든 말이면 무엇이든(다른 목소리 등) 다음 길로 넘기던 것을 다른 곳·다른 데·다른 길로 좁힘(z 는 띄어쓰기를 뺀 말)
            if ((ani && majimak == "hubo") || z.contains("다른곳") || z.contains("다른데") || z.contains("다른길") || z in setOf("다음", "다음거", "다음것", "다음길")) {
                daeumHubo(dap)
                return
            }
        }
        // 2-2. 2.14.0 비슷한 곡을 여쭌 말의 대답 — "비슷한 제목으로 옛사랑이 있습니다. 틀까요?"(아이폰 2.46.0과 같음)
        val bq = Bangsong.biseutQ
        if (bq != null) {
            Bangsong.biseutQ = null
            if (now - Bangsong.biseutTtae < 120000 && majimak == "eumak") {
                if (ye) { Bangsong.malChatgi(bq) { m -> nujeunDap(m) }; return }
                if (ani) { dap("알겠습니다.", false); return }
            }
        }
        // 2.508.0 (이사장님 승인 2026-12-18 16시 34분) 갈림길 설명 방법을 말로 — 「랜드마크로 설명해 줘」「길 이름으로 설명해 줘」「둘 다 설명해 줘」
        galBangsik(z)?.let { b ->
            JeomSeol.galSeolmyeong = b
            Girok.namgi("gal_seolmyeong", mapOf("bangsik" to b, "mal" to 1))
            dap(JeomSeol.GAL_MAL[b] + (jm.gallimMal()?.let { " $it" } ?: ""), false)
            return
        }
        // 3. 점지도를 따라 걷는 중의 명령("그만 걷기"는 아래 "그만"보다 먼저)
        if (jm.gil != null) {
            siMureum(z)?.let { s -> jm.gallimMal(s)?.let { dap(it, false); return } }   // 2.508.0 길목에 서서 「3시 방향은 어디야」
            if (z.contains("갈림길") && (z.contains("설명") || z.contains("다시") || z.contains("여기") || z.contains("어디") || z.contains("방향"))) jm.gallimMal()?.let { dap(it, false); return }
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 점지도의 탈것 구간을 지나는 중 「내렸어」 — 내림 자리부터 다시 걸음 안내(아이폰과 같음)
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「밖으로 나왔어」「나왔어」도 내림으로(아이폰과 같음)
            //   2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「나왔어」는 말 전체이거나 짧은 말의 끝일 때만, 「안 나왔어」는 받지 않음(아이폰과 같음)
            if (jm.tagoGaneunJung && !mureumMal(z) && (z.contains("내렸") || z.contains("하차") || MalSajeon.naoatdaMal(alts))) {
                dap("", false)
                jm.naeryeotda()
                return
            }
            if (z.contains("그만걷") || z.contains("따라걷기그만") || z.contains("따라걷기끝") || z.contains("걷기그만")) {
                dap("", false)
                jm.geuman()
                return
            }
            if (z.contains("다음에무엇") || z.contains("다음에뭐") || z.contains("다음은뭐") || z.contains("다음표시") || z.contains("앞에뭐") ||
                z.contains("갈림길") || z.contains("다음꺾") || z.contains("다음에꺾") || z.contains("꺾는곳")) {
                dap(jm.daeumMuotMal(), false)
                return
            }
            if (jm.dochakHam && z.contains("되돌아")) {
                dap("", false)
                jm.doedoragagi()
                return
            }
            if (s.itda(alts, "eodi") || z.contains("어디쯤") || s.itda(alts, "sigan") || s.itda(alts, "jigeum_gil") || s.itda(alts, "charye")) {
                dap("", false)
                jm.jigeumEodiDeutgi()
                return
            }
            // 2.7.0 묶음 b2 — 아이폰 MalHagi 2.11.0과 같은 말
            if (z.contains("문제있") || z.contains("여기문제")) {
                dap("무슨 문제인지 고르시는 화면을 엽니다.", false)
                hwalseong?.get()?.cheotHwamyeonEuro(MunjeHwamyeon())
                return
            }
            if (z.contains("길목")) { dap("", false); jm.gilmok(); return }
            if (z.contains("정류장") && !z.contains("까지")) { dap("", false); jm.beoseuJeongryujang(); return }
            if (z.contains("다른문")) { dap("", false); jm.dareunMun(); return }
            if (z.contains("여기걸렸")) { dap("", false); jm.geollimNamgigi(); return }
        }
        // 2.502.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 「점지도 따라 가자」·「점지도로 가자」(잠지도로 잘못 받아 적힌 말도) —
        //   가시는 곳이 있으면 그곳까지의 점지도를 찾아 여쭙고, 없으면 가까운 점지도 목록
        val jeomByeon = listOf("점지도", "잠지도", "좀지도", "짐지도", "젬지도", "점찌도")
        if (JeomEngine.muleum == null && jeomByeon.any { z.contains(it) } &&
            listOf("따라", "로가자", "로가줘", "로걸", "로안내").any { z.contains(it) }) {
            var nm = z
            for (w in jeomByeon + listOf("따라", "가자", "가줘", "걸어", "걷자", "걷기", "안내", "해줘", "으로", "로", "해")) nm = nm.replace(w, "")
            if (nm.length <= 2) {
                val yy = YeojeongEngine.jigeum
                if (yy != null) {
                    Girok.namgi("jeom_ttara_mal", mapOf("mok" to yy.mokjeok.ireum.take(20)))
                    AnnaeEngine.georeoGagiBoda(yy.mokjeok.jangso) { q ->
                        if (q != null) { YeojeongMal.jeomMureumNoki(); dap(q, (JeomEngine.muleum?.hubo?.size ?: 0) > 1) }
                        else dap("", false)   // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 점지도가 있는지 없는지는 엔진이 말함
                    }
                } else {
                    dap("가까운 점지도를 엽니다. 골라서 누르시면 따라 걷습니다.", false)
                    hwalseong?.get()?.cheotHwamyeonEuro(JeomMokrokHwamyeon())
                }
                return
            }
        }
        if (((z.contains("점지도") || listOf("잠지도", "좀지도", "짐지도", "젬지도", "점찌도").any { z.contains(it) }) && (z.contains("가까운") || z.contains("근처") || z.contains("목록") || z.contains("찾아"))) ||
            z.contains("가까운길") || z.contains("근처길")) {
            dap("가까운 점지도를 엽니다. 골라서 누르시면 따라 걷습니다.", false)
            hwalseong?.get()?.cheotHwamyeonEuro(JeomMokrokHwamyeon())
            return
        }
        // 4-0. 2.95.0 (261121-A83, 이사장님 승인 2026-11-21 「1」, 아이폰 2.130.0과 같음) 「길눈아 꺼」 — 방송·음악이 나오는 중에 꺼·꺼 줘·끄기 한 마디면 되묻지 않고 끔
        if (Bangsong.itda && z in listOf("꺼", "꺼줘", "꺼요", "끄기", "끄자", "꺼주세요", "소리꺼")) {
            Girok.namgi("kkeo_hanmadi")
            // 2.100.0 (261125, 아이폰 2.135.0과 같음) 조용히 끄면 꺼진 줄 모르심 — 짧게 알려 드림
            val mueot = when (Bangsong.jong) { BangsongJong.RADIO -> "라디오를"; BangsongJong.TV -> "텔레비전을"; else -> "방송을" }
            Bangsong.geuman()
            dap("$mueot 껐습니다.", false)
            return
        }
        // 4-0b. 2.100.0 (261125, 이사장님 승인 「라디오 소리도 조절이 안 되고」, 아이폰 2.135.0과 같음) 라디오 크기만 따로
        if (Bangsong.itda && listOf("말소리", "목소리", "길눈소리", "안내소리").none { z.contains(it) }) {
            val julim = listOf("줄여", "작게", "낮춰", "줄이", "작아", "낮게").any { z.contains(it) }
            val kium = listOf("키워", "크게", "높여", "키우", "높게", "올려").any { z.contains(it) }
            if (julim != kium && listOf("라디오", "방송", "음악", "티비", "소리", "볼륨").any { z.contains(it) } && z.length <= 14) {
                val p = Bangsong.keugiBakkugi(kium)
                dap(if (p >= 100) "라디오 소리를 가장 크게 했습니다." else if (p <= 20) "라디오 소리를 가장 작게 했습니다." else "라디오 소리를 ${if (kium) "키웠" else "줄였"}습니다. 지금 ${p}퍼센트입니다.", false)
                return
            }
        }
        // 4. 그만 — 어디서나(따라 걷기는 "그만 걷기"로)
        if ((s.itda(alts, "geuman") && z.length <= 8) || geumanMan(z)) {
            TomakDeutgi.meomchugi()   // 2.516.18 여섯째 과제 — 「그만」이면 자원봉사자 목소리도 그침
            // 2.516.18 걷는 중 「그만」만 하시면 말만 멈추고 안내·이끌기·계단 알림은 그대로(「문 찾기 그만」처럼 콕 집으시면 예전대로)
            val gyesok = geumanMan(z) && gilAnnaeJung
            hwaginBiugi()   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 묻던 목적지·콜 확인·점지도 물음도 비움(아이폰과 같음)
            Sori.meomchugi()
            Kamera.modukkeugi(true, anjeonNamgim = gyesok)   // 2.7.0 묶음 b3·b4 켜 둔 카메라 눈도 그만(아이폰과 같이 「…을 멈췄습니다」 한 번)
            if (SinhogiEngine.chatneunJung) SinhogiEngine.chatgiKkeugi()
            if (!gyesok) MalgilEngine.geuman()   // 2.7.0 묶음 b2 말로 그린 길 안내도 그만
            if (!gyesok) MunIkkeulgi.meomchugi()  // 2.38.0 문까지 이끌기도 그만
            if (Bangsong.naneunJung) Bangsong.meomchumTogeul()   // 2.7.0 묶음 b5 방송도 멈춤(이어서 틀어로 다시)
            dap(if (gyesok) gyesokMal() else "", false)
            return
        }
        // 4-2. 2.6.0 누구에게 요청할지 여쭌 말의 대답(아이폰 case .galrae) — 3분이 지나면 잊음
        if (gingeupMutneun && now - gingeupTtae < 120000) {   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 묻던 말은 2분(아이폰과 같음)
            if (gingeupJikjeop(z, t, dap)) return
            if (z.contains("가족") || z.contains("지인")) {
                gingeup(t, dap)
                return
            }
        }
        // 4-8. 2.516.4 과제 21·22(이사장님 12-25 23시 19분, 아이폰과 같음) 번역·통역
        // 2.516.9 (할일장 대클 6번, 아이폰과 같음) 「담아 두신 이름 ○○을 ○○으로 고칠까요?」의 대답(1분 안)
        ireumGochimDaegi?.let { g ->
            if (System.currentTimeMillis() - g.third < 60000) {
                ireumGochimDaegi = null
                if (yeSijak(z) || z.startsWith("고쳐") || z.startsWith("바꿔")) {
                    Jeulgyeo.ireumBakkugi(g.first, g.second)
                    if (YeojeongEngine.jigeum?.mokjeok?.ireum == g.first) YeojeongEngine.ireumBarojapgi(g.second)
                    dap("즐겨찾기 이름을 ${g.second}${Annae.ro(g.second)} 고쳤습니다.", false); return
                }
                if (z.startsWith("아니") || z.startsWith("그냥") || z.startsWith("놔둬") || z.startsWith("됐어")) { dap("네, ${g.first} 이름 그대로 둡니다.", false); return }
            }
        }
        // 2.516.9 (할일장 대클 3번, 아이폰과 같음) 말벗 대답의 나머지 — 「더 말해 줘」「더 알려 줘」「계속해」(3분 안)
        malbeotNameun?.let { n ->
            if (System.currentTimeMillis() - n.second < 180000 && z.length <= 10 && listOf("더말해", "더알려", "계속해", "계속말해", "더들려", "나머지", "더얘기해").any { z.contains(it) }) {
                malbeotNameun = null; malbeotIeo = !ilhaneunJung; Girok.namgi("malbeot_deo"); dap(n.first, false); return
            }
        }
        if ((z.contains("다시말해줘") || z.contains("다시들려줘")) && z.length <= 8 && Tongyeok.dasiOeguk()) { dap("", false); return }
        if (Tongyeok.malBatgi(z, t, BogiNun.majimak.ifEmpty { GeulIlgi.majimak }, dap)) return
        // 2.516.4 과제 27 큰 눈 — 「자세히 봐 줘」, 「보행모드」·「드라이빙모드」·「상세모드」·「저절로 모드」(아이폰과 같음)
        if (KeunNun.kyeojim && z.length <= 12 && (z.contains("자세히봐") || z.contains("자세히말해") || z.contains("자세히알려") || z.contains("자세히설명"))) { KeunNun.jasehi(); dap("자세히 봅니다.", false); return }
        if (KeunNun.keunNunMureum(z)) { dap(KeunNun.keunNunDap(), false); return }   // 2.516.17 「지금은 큰 눈이 보는 거니」(아이폰과 같음)
        if (!KeunNun.kyeojim && (z.contains("무슨모드") || z.contains("지금모드") || z.contains("어떤모드")) && z.length <= 12) { Sori.mal("카메라 눈이 감겨 있어 지금은 모드가 없습니다. 눈 떠 줘라고 하시면 자동모드로 봅니다."); dap("", false); return }   // 2.516.9
        if (KeunNun.kyeojim && KeunNun.modeuMal(z)) { dap("", false); return }
        // 4-9. 2.516.4 과제 11(이사장님 12-25 「비상 상황」에 아무것도 하지 않던 일, 아이폰과 같음) 비상·위급·응급·위험해·살려 줘 — 119 걸지 여쭘
        if (bisangMal(z)) {
            bisangMutgi(t, dap)
            return
        }
        // 5. 2.6.0 긴급통화 — 가장 급한 일(아이폰과 같은 말)
        if (s.itda(alts, "doum") || z.contains("화상통화") || z.contains("영상통화") || z.contains("긴급통화") || z.contains("보아드림") || z.contains("봐드림")) {
            if (gingeupJikjeop(z, t, dap)) return
            gingeup(t, dap)
            return
        }

        // 5-0. 2.39.0 (261013-A27, 이사장님 승인 2026-10-13, 아이폰 2.67.0과 같음) 역 이름 없이 「전철역」「가까운 전철역」만 — 어디까지 가시는지 여쭙고 지하철 길로
        if (yeokMalMan(t)) {
            hwaginBiugi()
            YeojeongMal.talgeotDaegiNoki(Talgeot.JIHACHEOL)
            mokjeokMutneunTtae = now
            Girok.namgi("yeok_mureum")
            val ga = gakkaunYeok.firstOrNull()?.let { "가까운 역은 ${it}입니다. " } ?: ""
            dap(ga + "${ho}, 어디까지 가십니까? 가실 곳을 말씀하시면 지하철로 가는 길을 갈아타는 곳까지 안내해 드립니다. 역까지만 가시려면 역 이름을 말씀해 주십시오.", true)
            return
        }

        // 5-1. 2.31.0 (이사장님 승인 2026-10-09 남산, 아이폰 2.60.0과 같음) 한 마디 대답("그럼", "그래", "응" 등)은 곳 이름으로 찾지 않음
        if (geunyangMal(z)) {
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 잡소리가 되풀이되어 헛돌지 않게 — 한 번만 대답하고, 20초 안에 또 오면 조용히 듣기를 그침(아이폰과 같음)
            if (now - geunyangTtae < 20000) {
                Girok.namgi("geunyang_dasi")
                dap("", false)   // 빈 대답은 이어 듣지 않음
                return
            }
            geunyangTtae = now
            dap("네, 말씀하십시오. 가실 곳이나 하실 일을 말씀해 주십시오.", true)
            return
        }
        // 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 「공지 점지도 따라 가자」 — 모임·행사 공지에 붙은 점지도로 따라 걷기
        if ((z.contains("공지") || z.contains("알림") || z.contains("모임") || z.contains("행사")) && z.contains("점지도")) {
            val g = GongjiEngine.jeomGongji
            val c = ctx
            if (g != null && c != null) {
                dap("${g.jemok} 공지에 붙은 점지도로 안내합니다.", false)
                main.postDelayed({ GongjiEngine.jeomGeotgi(c, g) }, 1500)
            } else dap("점지도가 붙은 공지가 아직 없습니다.", false)
            return
        }
        // 5-2. 2.31.0 "변경", "목적지 변경", "목적지 바꿔" — 곳 이름이 아니라 목적지를 바꾸자는 명령
        if (byeongyeongMal(z)) {
            bakkumCheongTtae = System.currentTimeMillis()   // 2.94.0
            val yy = YeojeongEngine.jigeum
            dap(if (yy != null) "지금 ${yy.mokjeok.ireum}${roTo(yy.mokjeok.ireum)} 가시는 중입니다. 어디로 바꿀까요?" else "$ho, 어디로 가실까요?", true)
            return
        }

        if (meonjeoMyeongryeong(z, t, dap)) return
        // 2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」, 아이폰 2.118.0과 같음) 뉴스·라디오를 청하시는 말은 「찾아 줘」가 붙어도 곳 찾기로 새지 않게 먼저 봄
        //   (「SBS 방송국 가자」, 「YTN 가 줘」처럼 가자는 말은 길 안내로 — 앞에서 보지 않음)
        if (!NyuseuMal.gajaMal(z) && (NyuseuMal.mutneunInga(z) || NyuseuMal.radioMal(z)) && BangsongMal.myeongryeong(alts, alts.firstOrNull() ?: t, z, dap)) return
        // 2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」, 아이폰 2.118.0과 같음) 「택시 불러 줘」, 「공항 가는 택시 예약해 줘」 —
        //   곳 찾기나 탈것 고르기로 새지 않게, 일반 택시는 아직 없다고 말씀드리고 이 지역에서 전화로 부를 수 있는 콜을 알려 드림
        if (doeMal(z, dap)) return   // 2.83.0 「되짚어 나가자」가 곳 찾기로 새지 않게
        if (EopneunGineung.taeksiBureum(z)) {
            val o = NnKol.jaryo
            if (o == null) NnKol.batgi {}
            val l = KolJiyeok.mok(o)
            Girok.namgi("malhagi_taeksi", mapOf("mal" to (alts.firstOrNull() ?: "").take(60)))
            // 2.504.0 (261212, 이사장님 승인 「카카오택시 부르기부터」 「동시에」, 아이폰과 같음) 카카오 T 앱을 열고 가실 곳 이름을 복사해 둠 —
            //   호출·결제는 카카오 T에서 본인이. 장애인 콜도 함께. 카카오 T가 없으면 플레이 스토어의 카카오 T를 엶
            val mok = YeojeongEngine.jigeum?.mokjeok?.ireum ?: ""
            val c = ctx
            if (mok.isNotEmpty() && c != null) try {
                (c.getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager).setPrimaryClip(android.content.ClipData.newPlainText("가실 곳", mok))
            } catch (e: Exception) {}
            val kolMal = if (l.isEmpty()) KolJiyeok.mal(o) else "장애인 콜은 " + l.take(3).joinToString(", ") { it.ireum } + "입니다. ${l.first().ireum}에 전화해 줘처럼 말씀하시면 전화를 겁니다."
            // 2.504.0 (261213-A110, 이사장님 승인, 아이폰과 같음) 30초 안에 다시 부르시면 한 번만, 화면이 꺼져 길눈이 뒤에 있으면 켜실 때 엶
            if (System.currentTimeMillis() - kakaotTtae < 30_000) { dap("카카오 T를 여는 중입니다. 잠시만 기다려 주십시오.", false); return }
            kakaotTtae = System.currentTimeMillis()
            val jamgim = !Seongneung.apE
            dap((if (jamgim) "화면이 꺼져 있어 지금은 카카오 T를 열 수 없습니다. 화면을 켜시면 바로 카카오 T가 열립니다. " else "카카오 T 앱을 엽니다. ") + (if (mok.isEmpty()) "" else "가실 곳 $mok 이름을 복사해 두었으니 도착지 칸에 붙여 넣으십시오. ") +
                "호출과 결제는 카카오 T에서 하시고, 타시면 길눈에서 택시 탔어라고 말씀해 주십시오. " + kolMal, false)
            if (jamgim) { kakaotDaegi = true; Girok.namgi("kakaot_daegi") } else main.postDelayed({ kakaotJikjeop() }, 4000)
            return
        }

        // 2.504.0 (261213-A110, 이사장님 승인, 아이폰과 같음) 「AI 점자도서관 실행」, 「LVD 방송 열어」, 「카카오톡 켜 줘」 — 말로 다른 앱 열기(ApYeolgi)
        ApYeolgi.chatgi(z)?.let { ap ->
            val c = ctx ?: return@let
            val jamgim = !Seongneung.apE
            dap(if (jamgim) "화면이 꺼져 있어 지금은 ${ap.eul} 열 수 없습니다. 화면을 켜시면 바로 열립니다." else "${ap.eul} 엽니다. 이 폰에 없으면 플레이 스토어의 ${ap.ireum} 쪽이 열립니다.", false)
            ApYeolgi.yeolgi(c, ap, jamgim)
            return
        }
        // 2.504.0 (261213-A110, 이사장님 승인, 아이폰과 같음) 가실 곳 없이 「시외버스 타자」, 「고속버스 타고 갈래」 — 곳 찾기로 새지 않고 표 찾기로
        if ((z.contains("고속버스") || z.contains("시외버스")) &&
            z.replace(Regex("(고속버스|시외버스|타자|탈래|타고|타야|탈까|갈래|가자|갈까|로|으로|싶어|하자|할래|해|줘|요|좀|나)"), "").isEmpty()) {
            pyoMureumHagi(t, z, dap)
            return
        }
        // 5-6. 2.106.0 (261126, 이사장님 「우선 길눈을 손보자」, 아이폰 2.141.0과 같음) 「버전」, 「몇 판이야」 — 지금 쓰시는 판을 말씀드림
        if (panMal(z)) {
            Girok.namgi("malhagi_pan")
            dap("지금 쓰시는 길눈은 ${Pan.pan}판입니다.", false)
            return
        }
        // 5-6-1. 2.107.0 (261126, 이사장님 승인 「네」, 아이폰 2.142.0과 같음) 「언제 나왔어」 — 판을 여쭌 뒤이거나 판·버전이 든 말이면 이번 판이 나온 날
        if (panNalMal(z, dapMal)) {
            Girok.namgi("malhagi_pannal")
            dap("지금 쓰시는 길눈 ${Pan.pan}판은 ${bildNal(Pan.bild)}에 나왔습니다.", false)
            return
        }
        // 5-6-2. 2.107.0 (261126, 아이폰 2.142.0과 같음) 「안내 잘했어」, 「어때 잘 안내한 것 같아」 — 바로 고맙다고 하고 건의하는 길을 알려 드림
        if (sogamMal(z)) {
            Girok.namgi("malhagi_sogam", mapOf("mal" to (alts.firstOrNull() ?: "").take(40)))
            dap("고맙습니다. 도움이 되었다니 기쁩니다. 소감이나 고칠 점이 있으시면 길눈아, 건의할게라고 말씀해 주십시오. 협회로 보내 드립니다.", false)
            return
        }
        // 5-7. 2.106.0 (261126, 아이폰 2.141.0과 같음) 「이따가 가자」, 「조금 후에 갈게」 — 곳 이름으로 찾지 않음, 막 시작한 말로 그린 길은 멈춤
        if (najungMal(z)) {
            Girok.namgi("malhagi_najung", mapOf("mal" to (alts.firstOrNull() ?: "").take(40)))
            if (MalgilEngine.geotneun) {
                MalgilEngine.geuman(false)
                dap("네, 말로 적은 나만의 길 안내를 멈춥니다. 가실 때 다시 불러 주십시오.", false)
                return
            }
            dap("네, 가실 때 다시 불러 주십시오.", false)
            return
        }

        // 5-8. 2.107.0 (261126, 아이폰 2.142.0과 같음) 여정 계획을 따라가는 중의 말 — 다음 차례·남은 차례·계획 그만
        if (GilGyehoek.jigeum != null && z.length <= 16) {
            if (z in setOf("다음차례", "다음차례로", "다음차례로가자", "다음차례로넘겨", "다음차례야", "다음으로넘겨")) {
                val n = GilGyehoek.daeum("malhagi")
                if (n != null) { dap("", false); gyehoekGuganSijak(n, "다음 차례로 넘어갑니다. 지금 계신 곳에서 이 차례가 시작되는 곳까지 가는 길부터 안내합니다. ") } else dap("마지막 차례였습니다. 여정 계획을 마칩니다.", false)
                return
            }
            if (z.contains("남은차례") || (z.contains("여정계획") && !z.contains("그만") && !z.contains("취소")) || z.contains("계획다시") || z.contains("계획알려")) {
                dap(GilGyehoek.namEunMal(), false)
                return
            }
            if (z.contains("계획그만") || z.contains("계획취소") || z.contains("계획멈춰") || z.contains("계획끝")) {
                GilGyehoek.geuman("malhagi")
                dap("여정 계획을 그만둡니다. 지금 하던 안내는 그대로 이어 갑니다.", false)
                return
            }
        }
        // 5-9. 2.107.0 길을 묻는 말 — 「우도 가는 길 알려 줘」, 「우도 어떻게 가」, 「우도 가려면 뭐 타야 돼」. 가실 곳 말 없이 「교통편 알려 줘」면 지금 가시는 곳으로
        // 2.503.0 (261207, 이사장님 승인, 아이폰과 같음) 「충무로역에서 갈아탈 때 몇 번 문이 가까워」 — 문 방향과 빠른 하차
        munMureum(t, z)?.let { m ->
            Girok.namgi("mun_mureum", mapOf("mal" to t.take(40)))
            dap(m, false)
            return
        }
        // 2.503.0 여정 계획을 따라가는 중 「어떻게 가」 — 남은 차례를, 걷기·탈것 안내 중이면 지금 형편을
        GilGyehoek.gilMureum(t)?.let { g0 ->
            if (MalSajeon.ttuk(g0).length < 2 && !z.contains("교통편") && !z.contains("뭐타")) {
                if (GilGyehoek.jigeum != null) { dap(GilGyehoek.namEunMal() + "다음 차례로 넘기시려면 다음 차례라고 말씀해 주십시오.", false); return }
                if (YeojeongEngine.jigeum != null) { dap("", false); AnnaeEngine.hyeonhwang(); return }
            }
        }
        var tMok: String = t
        // 2.503.0 「수원역으로 바꿔」 — 그곳으로 가자는 말로
        Regex("\\s*(으로|로)\\s*바꿔(\\s*줘|\\s*주세요)?\\s*$").find(t)?.let { rr ->
            val p = t.substring(0, rr.range.first).trim()
            if (MalSajeon.ttuk(p).length >= 2 && listOf("목적지", "탈것", "목소리", "호칭", "말소리", "목소").none { p.contains(it) }) {
                tMok = "$p 가자"
                Girok.namgi("bakkwo_mal", mapOf("mok" to p.take(30)))
            }
        }
        // 2.503.0 (261208, 이사장님 승인 「1」, 아이폰과 같음) 떠나는 곳을 말씀하시면 그곳부터 길을 짬(미리 알아보기)
        buteoTteokgi(GilGyehoek.gilMureum(t) ?: t, GilGyehoek.gilMureum(t) != null)?.let { (bu, mo) ->
            Girok.namgi("buteo_mureum", mapOf("buteo" to bu.take(30), "mok" to mo.take(30)))
            Chatgi.jangso(sichungMal(bu)) { la ->
                val o = la?.firstOrNull()
                if (o == null) { dap("${bu}을 찾지 못했습니다. 떠나실 곳 이름을 다시 말씀해 주십시오.", false); return@jangso }
                Chatgi.jangso(sichungMal(mo)) { lb ->
                    val d = lb?.firstOrNull()
                    if (d == null) { dap("${mo}을 찾지 못했습니다. 가실 곳 이름을 다시 말씀해 주십시오.", false); return@jangso }
                    gyehoekMiriJean(o, d, bu, dap)
                }
            }
            return
        }
        val gq = GilGyehoek.gilMureum(t)
        if (gq != null) {
            val gz = MalSajeon.ttuk(gq)
            val yy = YeojeongEngine.jigeum
            val jigeumGot = yy != null && gz.isNotEmpty() && MalSajeon.ttuk(yy.mokjeok.ireum).let { mz -> mz.contains(gz) || gz.contains(mz) }
            val gyotongMal = listOf("교통편", "뭐타", "뭘타", "무엇을타", "차편", "코스", "여정짜").any { z.contains(it) }
            val w = Wichi.jigeum
            val meon = yy != null && w != null && Wichi.geori(w.lat, w.lon, yy.mokjeok.lat, yy.mokjeok.lon) > 200   // 2.504.0 (12-12 이사장님, 아이폰과 같음) 가까워도 차를 타실 수 있음
            if (jigeumGot || (gz.length < 2 && gyotongMal)) {
                if (gyotongMal && meon && yy != null) {
                    Girok.namgi("gil_mureum", mapOf("mok" to "", "yeojeong" to yy.mokjeok.ireum.take(30)))
                    if (gyehoekJean(Jangso(yy.mokjeok.ireum, yy.mokjeok.juso, yy.mokjeok.lat, yy.mokjeok.lon), dap, "")) return
                }
            } else if (gz.length >= 2 && !geunyangMal(gz)) {
                GilGyehoek.gilMureumTtae = System.currentTimeMillis()
                tMok = "$gq 가자"
                Girok.namgi("gil_mureum", mapOf("mok" to gq.take(30)))
            }
        }

        // 6. 가실 곳 말을 떼어 보고, 가자는 말이 없으면 명령부터 살핌
        val (q0, gagiMal, roTtem) = s.mokjeokMal(tMok)
        var q = talgeotTteokgi(q0)
        // 2.516.4 과제 13·14(아이폰과 같음) 「고속도로로」「○○ 거쳐서」「다니던 길로」는 곳 이름이 아니라 길 고르기 — 떼어 차 길에 넘김
        val (q3, gy) = gilGoreumTteokgi(q)
        if (gy != null) { q = q3; ChaMat.gilGoreum = gy; ChaMat.gilGoreumTtae = System.currentTimeMillis(); Girok.namgi("gil_goreum", mapOf("mal" to gy.mal, "q" to q.take(20))) }
        val (q2, g2, _) = s.mokjeokMal(q)
        if (g2 && MalSajeon.ttuk(q2).length >= 2) q = q2
        // 2.504.0 (261212) 「드라이빙 모드로 가자」는 가는 곳이 아니라 명령(아이폰과 같음)
        if ((!gagiMal || MalSajeon.ttuk(q).length <= 2 || z.contains("드라이빙") || z.contains("드라이브모드")) && myeongryeong(alts, z, dap)) return
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) "그럼 가자", "어 가자" — 가자를 떼고 남은 것이 한 마디(맞장구)이거나 없으면 찾지 않고 이름을 여쭘(아이폰과 같음)
        val qz0 = MalSajeon.ttuk(q)
        if (gagiMal && YeojeongMal.talgeotChatgi(z) == null && (qz0.isEmpty() || geunyangMal(qz0))) {
            dap("가실 곳의 이름을 말씀해 주십시오.", true)
            return
        }
        // 6-1. 2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」, 아이폰 2.118.0과 같음) 길눈에 없는 기능(메일·전등·목록·요리법·주식 등)은
        //   곳 이름으로 찾지 않고 정직하게 말씀드림 — 되는 기능을 모두 살핀 뒤 맨 끝에서만 봄
        // 2.504.0 (이사장님 12-12 13시 25분, 아이폰과 같음) 표 찾기·예매는 이제 됨 — 「없는 기능」 대신 떠나는 곳을 여쭙고 이어서 찾음
        if (!gagiMal && (EopneunGineung.galrae(z) == "표 예매" || ((z.contains("예매") || z.contains("예약")) && listOf("표", "기차", "비행기", "버스", "배편", "여객선", "항공").any { z.contains(it) }))) {
            pyoMureumHagi(t, z, dap)
            return
        }
        if (!gagiMal) {
            ilsangMal(z)?.let { m -> Girok.namgi("ilsang_mal", mapOf("mal" to z)); dap(m, false); return }   // 2.516.19
            val ep = EopneunGineung.dap(z)
            if (ep != null) {
                Girok.namgi("malhagi_eopneun", mapOf("k" to (EopneunGineung.galrae(z) ?: ""), "mal" to (alts.firstOrNull() ?: "").take(60)))
                dap(ep, false)
                return
            }
        }

        // 7. 가실 곳 — 이름 끝의 로(종로·을지로)는 되살려 한 번 더 찾아봄
        var qB: String? = if (roTtem) q + "로" else null
        for (p in listOf("으로", "까지", "에게", "한테", "로", "에")) {
            if (q.endsWith(p) && q.length > p.length + 1) {
                if (p == "로") qB = q
                q = q.dropLast(p.length).trim()
                break
            }
        }
        if (q.isEmpty()) {
            dap("$ho, 어디로 가실까요?", true)
            return
        }
        mokjeokChatgi(t, q, qB, gagiMal, dap)
    }

    /** 가실 곳보다 먼저 볼 명령 — "신호기 찾아 줘"가 가실 곳(신호기)으로 새지 않게. 하면 참 */
    private fun meonjeoMyeongryeong(z: String, t: String, dap: (String, Boolean) -> Unit): Boolean {
        // 2.502.0 (261206, 이사장님 승인 2026-12-06 「1」, 아이폰과 같음) 역무원·공항·여객선터미널에 전화 — 「역무원에게 전화해 줘」「약수역에 전화해 줘」
        //   「김포공항에 전화해 줘」「목포 여객선터미널에 전화해 줘」. 묻고 답하기 4번(12-06 역무원에게 전화 걸기가 안 됩니다)
        if (YeokJeonhwa.malInga(z)) {
            if (!GineungPan.kyeojim("yeokmuwon")) { dap(GineungPan.kkeojinMal("yeokmuwon"), false); return true }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면
            val w = Wichi.jigeum
            when (val r = YeokJeonhwa.chatgi(z, w?.let { it.lat to it.lon })) {
                is YeokJeonhwa.Gyeolgwa.Geolgi -> {
                    Girok.namgi("yeok_jeonhwa_mureum", mapOf("ireum" to r.k.ireum))
                    kolDaegi = r.k
                    kolDaegiTtae = System.currentTimeMillis()
                    dap(r.mal, true)
                }
                is YeokJeonhwa.Gyeolgwa.Malman -> dap(r.mal, false)
            }
            return true
        }
        // 음향신호기 — "신호기 울려 줘", "신호 알려 줘", "신호기 어디", "신호기 찾아 줘"(아이폰 2.6.0)
        if (z.contains("신호기") || z.contains("신호알려") || z.contains("신호안내") || z.contains("신호등")) {
            val a = hwalseong?.get()
            // 2.13.0 "주변에 신호기 있어?", "신호기 살펴 줘", "블루투스 신호기 있나" — 있는지와 블루투스로 울릴 수 있는지(이사장님 승인)
            if (!(z.contains("어디") || z.contains("위치")) && (z.contains("있") || z.contains("주변") || z.contains("살펴") || z.contains("둘레") || z.contains("블루투스"))) {
                dap("", false)
                val il = { SinhogiEngine.juByeonSalpigi() }
                if (a != null) a.sinhogiHagi(il) else il()
                return true
            }
            if (z.contains("찾")) {
                dap("음향신호기 찾기를 켭니다. 가까워질수록 소리가 빨라집니다. 그만이라고 하시면 멈춥니다.", false)
                val il = { SinhogiEngine.chatgiKyeogi() }
                if (a != null) a.sinhogiHagi(il) else il()
            } else {
                val cmd = if (z.contains("어디") || z.contains("위치")) 1 else 2
                dap("", false)
                val il = { SinhogiEngine.ulligi(cmd) }
                if (a != null) a.sinhogiHagi(il) else il()
            }
            return true
        }
        // 2.7.0 묶음 b5 기분과 날씨에 맞춰 음악 — "기분이 꿀꿀해", "잔잔한 음악 틀어 줘", "날씨에 맞게 틀어 줘"(날씨보다 먼저)
        if (BangsongMal.gibun(z, dap)) return true
        // 2.7.0 묶음 b6 현장영상해설 받기(아이폰 MalHagi 2.14.0 — 가실 곳으로 새지 않게 먼저)
        // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 잘못 걸리는 화상통화가 더 나쁨 — 「지금 현장영상해설을 받고 싶다」는 말만 요청, 코스·파견 말은 여기서 빼고 다른 처리로 넘김(아이폰과 같게)
        if ((z.contains("현장영상해설") || z.contains("현장해설") || z.contains("해설받")) && !z.contains("코스") && !z.contains("파견")) {
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 현장영상해설 받기 화면은 둘러보기에서 감춤 —
            //   「해설사 요청해 줘」와 똑같이 긴급통화서비스로 현장영상해설사에게 요청하고 긴급통화서비스 화면을 엶(아이폰과 같게)
            return gingeupJikjeop("해설", "", dap)
        }
        // 날씨 — "날씨 어때", "오늘 날씨"(아이폰 2.13.0, 웹 길눈과 같은 자료)
        // 2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」, 아이폰 2.118.0과 같음) 웹 길눈의 날씨 묻기를 앱으로 — 내일·요일·이번 주·주말, 도시,
        //   비·우산·눈·기온·옷·바람·자외선·습도·미세먼지를 물으신 것부터(10-27 공개 자료 시험: 날씨 855문장 가운데 371개만 알아들음)
        if (z.contains("날씨") || z.contains("미세먼지") || NalssiMal.mutneunInga(t)) {
            Nalssi.mureum(t) { n -> dap(n.ifEmpty { "날씨를 받아 오지 못했습니다. 통신과 위치를 확인해 주십시오." }, false) }
            return true
        }
        return false
    }

    /** 2.7.0 묶음 b2 되짚어 나가기 — "길 기억해 줘"(들어갈 때), "되짚어 나가자"(나올 때). 하면 참
     *  2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」, 아이폰 2.118.0과 같음) 따로 떼어 앞에서도 봄 —
     *  「되짚어 나가자」가 가자는 말로 곳 찾기에, 「길 기억해 줘」가 즐겨찾기 담기(기억해 줘)로 새던 일 */
    private fun doeMal(z: String, dap: (String, Boolean) -> Unit): Boolean {
        if (z.contains("되짚") || z.contains("왔던길로나가") || z.contains("들어온길로나가")) {
            val d = DoeEngine
            val c = ctx
            if (d.sangtae == DoeEngine.Sangtae.ANNAE) { dap("", false); d.jigeumMal() }
            else if ((d.gieokItda || d.sangtae == DoeEngine.Sangtae.GIEOK) && c != null) { dap("", false); d.doejipgi(c) }
            else dap("기억해 둔 길이 없습니다. 들어가실 때 길 기억해 줘라고 말씀해 주십시오.", false)
            return true
        }
        if (z.contains("길기억") || z.contains("길을기억") || z.contains("길좀기억")) {
            if (z.contains("그만") || z.contains("멈춰") || z.contains("꺼")) { dap("", false); DoeEngine.gieokGeuman(); return true }
            dap("", false)
            ctx?.let { DoeEngine.gieokSijak(it) }
            return true
        }
        return false
    }

    /** 명령 — 하면 참 */
    private fun myeongryeong(alts: List<String>, z: String, dap: (String, Boolean) -> Unit): Boolean {
        val s = MalSajeon
        if (z.length <= 16 && (z.contains("경고") || z.contains("부저") || z.contains("무슨소리")) && listOf("무슨", "뭐", "무엇", "알려", "다시").any { z.contains(it) }) { dap(Sori.gyeonggoMal(), false); return true }   // 2.513.0
        // 2.516.14 할일장 54 (아이폰과 같음) 둘러보기·말로 찾은 곳 예약 — 「2번 예약해 줘」, 「약수식당 예약해 줘」
        YeyakDoumi.malEseo(z)?.let { g -> dap("", false); YeyakDoumi.sijak(g); return true }
        YeonghwaDoumi.mal(z)?.let { ym -> dap("", false); YeonghwaDoumi.sijak(ym.first, ym.second); return true }   // 2.516.14 할일장 57
        YeyakDoumi.yeohaengMal(z)?.let { jy -> dap("", false); YeyakDoumi.yeohaeng(jy); return true }   // 2.516.14 할일장 56
        if (BogiNun.malMyeong(hwalseong?.get(), z, dap)) return true   // 2.511.0 카메라 눈 — 함께 보기
        if (doeMal(z, dap)) return true   // 2.83.0 즐겨찾기 담기(「기억해 줘」)보다 먼저
        // 2.92.0 (261109-A80, 이사장님 승인 2026-11-09 「1」) 찾는 글자로 길잡기 — 「105호 찾아 줘」「화장실 표지 찾아 줘」(아이폰 2.128.0과 같음)
        GeulIlgi.chatneunMal(z)?.let { c ->
            val a = hwalseong?.get()
            if (a == null) { dap("지금은 카메라를 쓸 수 없습니다.", false); return true }
            dap("", false)
            GeulIlgi.chatgiSijak(a, c.first, c.second, kyeogiDo = false)   // 화면이 열리며 카메라를 켬
            KameraNun.dulreoYeolgi(a, GeulIlgiHwamyeon())
            return true
        }
        // 2.97.0 (261121-A85, 이사장님 승인 2026-11-21 「1,2,3」, 아이폰 2.132.0과 같음) 드라이빙 모드 — 「길 미리 들려 줘」, 「다른 길 알려 줘」(가시는 곳이 정해져 있을 때)
        // 2.99.0 (261123) 「드라이빙 모드 켜 줘」, 「드라이빙 모드 꺼 줘」(아이폰 2.134.0과 같음)
        // 2.504.0 (261212, 이사장님 승인 「1」, 아이폰과 같음) 「켜」·「꺼」가 없어도 드라이빙 모드 말이면 켬, 「켜져 있어?」면 지금 상태를 말씀드림
        if ((z.contains("드라이빙") || z.contains("드라이브모드")) && z.length <= 16) {
            if (!GineungPan.kyeojim("deuraibing")) { dap(GineungPan.kkeojinMal("deuraibing"), false); return true }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면
            if (listOf("켜져", "꺼져", "켜졌", "꺼졌", "상태").any { z.contains(it) }) {
                val jigeum = AnnaeSeoljeong.deuraibing
                Girok.namgi("deuraibing_mureum", mapOf("on" to jigeum))
                dap(if (jigeum) "드라이빙 모드는 지금 켜져 있습니다. 끄시려면 드라이빙 모드 꺼 줘라고 말씀하십시오."
                    else "드라이빙 모드는 지금 꺼져 있습니다. 켜시려면 드라이빙 모드 켜 줘라고 말씀하십시오.", false)
                return true
            }
            val on = !listOf("꺼", "끄", "그만", "해제").any { z.contains(it) }
            AnnaeSeoljeong.deuraibing = on
            Girok.namgi("deuraibing_kyeogi", mapOf("on" to on))
            dap(if (on) "드라이빙 모드를 켭니다. 차로 가는 길 안내가 시작되면 지나는 큰길과 다리, 걸리는 시간을 미리 들려 드리고, 더 빠르거나 짧은 길이 있으면 함께 알려 드립니다."
                else "드라이빙 모드를 끕니다. 길 미리 들려 줘, 다른 길 알려 줘라고 말씀하시면 언제든 들려 드립니다.", false)
            return true
        }
        // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」, 아이폰과 같음) 드라이빙 모드 더하기 — 속도, 다음 휴게소·졸음쉼터, 택시 요금
        if (Deuraibing.sokdoMal(z)) { dap(DeuraibingAllim.sokdoMal(), false); return true }
        if (Deuraibing.hyugeMal(z)) {
            malHam("찾는 중입니다.")
            DeuraibingAllim.hyugeMal(z.contains("졸음쉼터") && !z.contains("휴게소")) { t -> main.post { dap(t, false) } }
            return true
        }
        if (Deuraibing.taxiSijakMal(z)) {
            if (!GineungPan.kyeojim("deuraibing")) { dap(GineungPan.kkeojinMal("deuraibing"), false); return true }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면
            TaxiMiteo.sijak()
            dap("택시 요금을 세기 시작합니다. 택시비 얼마야라고 물으시면 지금까지 요금을, 택시 내렸어라고 하시면 다 센 요금을 말씀드립니다.", false)
            return true
        }
        if (Deuraibing.taxiKkeutMal(z)) { dap(TaxiMiteo.kkeut(), false); return true }
        if (Deuraibing.yogeumMal(z)) {
            val yy = YeojeongEngine.jigeum
            if (TaxiMiteo.doljung || yy == null) { dap(TaxiMiteo.jigeumMal(), false); return true }
            malHam("요금을 알아보는 중입니다.")
            Deuraibing.yogeum(yy.mokjeok.lat, yy.mokjeok.lon, yy.mokjeok.ireum) { t -> main.post { dap(t, false) } }
            return true
        }
        if (Deuraibing.miriMal(z) || Deuraibing.gyeonMal(z)) {
            val yy = YeojeongEngine.jigeum?.mokjeok?.jangso ?: YeojeongMal.mokSaengsaeng   // 열한째 과제 — 방금 찾은 곳도
            if (yy == null) { dap("먼저 가실 곳을 정해 주십시오. 집으로 가자처럼 말씀하시면 그곳까지 차로 가는 길을 들려 드립니다.", false); return true }
            val gyeon = Deuraibing.gyeonMal(z) && !Deuraibing.miriMal(z)
            malHam("길을 알아보는 중입니다.")
            Deuraibing.mal(yy.lat, yy.lon, yy.ireum, gyeon) { t -> main.post { dap(t, false) } }
            return true
        }
        if (YeojeongMal.myeongryeong(alts, z, dap)) return true   // 2.7.0 묶음 b1 — 내렸어·탔어·얼마나 걸려·지금 가는 길·즐겨찾기·탈것만 말씀하심·어떻게 가실지의 대답
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 배리어프리방송국은 따로 앱으로 키우기로 함(이사장님 결정) — 모르는 척하지 않고 그렇다고 말씀드림(아이폰 MalHagi 2.13.0과 같은 말)
        if (z.contains("배프") || z.contains("배리어프리")) {
            dap("죄송합니다. 배리어프리방송국은 앞으로 따로 앱으로 만들 예정이라 길눈에는 들어 있지 않습니다.", false)
            return true
        }
        if (s.itda(alts, "doumal")) {
            dap(DOUMAL_MAL, false)
            return true
        }
        if (s.itda(alts, "dasi") && z.length <= 10 && MalgilEngine.geotneun) {   // 2.7.0 묶음 b2 말로 그린 길을 걷는 중이면 그 안내를
            dap("", false)
            MalgilEngine.dasiDeutgi()
            return true
        }
        // 2.504.0 (이사장님 12-12 「다시 해줘」·「다시 설명해줘」·「하던거 마저 해야지」를 못 알아들은 일, 아이폰과 같음)
        if ((s.itda(alts, "dasi") && z.length <= 10) || (z.length <= 18 && listOf("다시해", "다시설명", "다시말", "다시알려", "다시들려", "다시읽", "마저해", "마저말", "마저설명", "하던거마저", "하던말").any { z.contains(it) } && !z.contains("찾아") && !z.contains("틀어"))) {
            dap(if (ijeonMal.isEmpty()) "다시 들려 드릴 말이 없습니다." else ijeonMal, false)
            return true
        }
        if (s.itda(alts, "cheoeum") && z.length <= 8) {
            mureumChoGihwa()
            dap("처음부터 하겠습니다. $ho, 어디로 가실까요?", true)
            return true
        }
        if (s.itda(alts, "sigan") || siganMal(z) || s.itda(alts, "jigeum_gil") || s.itda(alts, "charye")) {
            dap("지금 가시는 길이 없습니다. $ho, 어디로 가실까요?", true)
            return true
        }
        // 2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」) 「화장실 어디야」는 내 자리가 아니라 둘레 찾기로
        if (s.itda(alts, "eodi") && DrDulleJong.malEseo(z) == null) {
            dap("", false)
            AnnaeEngine.jigeumJari()   // 2.7.0 묶음 b1 — 아이폰과 같은 지금 내 자리 듣기
            return true
        }
        if (s.itda(alts, "sigan_now")) {
            dap("지금은 " + SimpleDateFormat("M월 d일 EEEE a h시 m분", Locale.KOREAN).format(Date()) + "입니다.", false)
            return true
        }
        // 2.27.0 차 안 안내 정도(웹 길눈 0.84.0과 같은 말 「자세히·간단히·보통으로 안내해」)
        if (s.itda(alts, "cha_jasehi") || s.itda(alts, "cha_gandan") || s.itda(alts, "cha_botong")) {
            val v = if (s.itda(alts, "cha_jasehi")) 3 else if (s.itda(alts, "cha_gandan")) 1 else 2
            ChaMat.jeongdo = v
            dap(when (v) {
                1 -> "차 안 안내를 간단히 합니다. 남은 거리, 길에서 벗어났을 때, 내리는 곳만 말씀드립니다."
                2 -> "차 안 안내를 보통으로 합니다."
                else -> "차 안 안내를 자세히 합니다. 꺾는 곳마다 미리 말씀드립니다."
            }, false)
            return true
        }
        if (s.itda(alts, "bareuge") && !NyuseuMal.mutneunInga(z)) {   // 2.83.0 「선거 소식 업데이트」, 「소식 빠르게 전해 줘」는 뉴스로
            val d = min(Seoljeong.bbareugiIreum.size - 1, Seoljeong.bbareugiDan + 1)
            Seoljeong.bbareugiDan = d
            dap("${Seoljeong.bbareugiIreum[d]} 말씀드립니다.", false)
            return true
        }
        if (s.itda(alts, "neurige")) {
            val d = max(0, Seoljeong.bbareugiDan - 1)
            Seoljeong.bbareugiDan = d
            dap("${Seoljeong.bbareugiIreum[d]} 말씀드립니다.", false)
            return true
        }
        if (s.itda(alts, "annae_kkeum")) {
            Seoljeong.malKyeojim = false
            dap("길눈 말소리를 껐습니다. 경고는 부저 소리와 진동으로 알리고, 말로 하기와 카메라 눈, 예매의 대답은 톡백으로 드립니다.", false)
            return true
        }
        if (s.itda(alts, "annae_kyeom")) {
            Seoljeong.malKyeojim = true
            dap("길눈 말소리를 켰습니다.", false)
            return true
        }
        if (s.itda(alts, "saerogochim") && !NyuseuMal.mutneunInga(z)) {   // 2.83.0 「선거 소식 업데이트」, 「소식 빠르게 전해 줘」는 뉴스로
            MalSajeon.bureogi()
            SinhogiEngine.saerogochim()
            Wichi.wiseongDolligi()
            dap("새로고침을 마쳤습니다. 나스에서 새 자료를 받습니다.", false)
            return true
        }
        if (doeMal(z, dap)) return true
        // 2.7.0 묶음 b2 말로 그린 길, 음성유도기와 승강기
        if (z.contains("말로그린") || z.contains("말로하는지도") || z.contains("말로하는길")) {   // 2.99.0 (261123) 「말로 하는 지도 찾아」도
            // 2.106.0 (261126, 아이폰 2.141.0과 같음) 끝까지 걸은 길이 있으면 그 되돌아가는 길을 바로 시작
            val dg = if (!MalgilEngine.geotneun) MalgilEngine.doraganeunGil() else null
            val cc = ctx
            if (dg != null && cc != null) {
                dap("${MalgilEngine.eodiseo(dg.first, dg.second)}, 되돌아가는 말로 적은 나만의 길 안내를 시작합니다.", false)
                main.postDelayed({ MalgilEngine.sijak(cc, dg.first, dg.second) }, 1800)
                return true
            }
            dap("말로 적은 나만의 길을 엽니다.", false)
            hwalseong?.get()?.cheotHwamyeonEuro(MalgilHwamyeon())
            return true
        }
        // 2.504.0 (261211 대클, 이사장님 12-11 14시 1분, 아이폰과 같음) 기차 예매 — 코레일이 자동 입력을 막아 왜 안 되는지 말씀드리고 코레일 대표전화 1588-7788로 겁니다
        if (z.contains("예매") && listOf("기차", "케이티엑스", "ktx", "KTX", "열차", "무궁화", "새마을", "itx", "ITX").any { z.contains(it) }) {
            Girok.namgi("gicha_yemae_jeonhwa")
            kolMutgi(NnKol.Kol("코레일 대표전화", "15887788", "기차 예매"), "코레일 누리집이 길눈 같은 도우미의 자동 입력을 막고 있어, 기차는 길눈이 예매 화면을 대신 채워 드릴 수 없습니다. 대신 코레일 대표전화 1588 7788로 예매하실 수 있습니다. 전화 예매는 코레일 회원만 됩니다. " + korailHoewon() + "연결되면 시각장애인이라고 먼저 말씀하시고, 날짜와 시각, 출발역과 도착역, 몇 명인지, 장애인 할인으로 해 달라고 말씀하십시오. 역에서 도움이 필요하시면 그것도 함께 청하십시오. 코레일 대표전화에 전화할까요?")
            return true
        }
        // 2.504.0 (이사장님 2026-12-11 15시 44분 「그래」, 아이폰과 같음) 비행기표 한꺼번에 찾기 — 「자리 있는 거 찾아 줘」, 결과 좁히기·더 듣기·「1번 예매해 줘」
        val hj = HanggongJosa
        val mcJ = YemaeDoumi.majimakChatgi
        if (!z.contains("에서") && listOf("자리", "좌석", "표", "값", "가격", "싼", "비교").any { z.contains(it) } && listOf("찾", "비교", "알려", "있", "뒤져").any { z.contains(it) } && !z.contains("예매") && mcJ != null && mcJ[6] == "hanggong") {
            val hs = YemaeDoumi.hanggongHoesa.values.flatten().distinct()
            dap("빈자리를 찾습니다.", false)   // 2.504.0 (261213-A111) 시작은 한마디만, 나머지는 진행 음향
            hj.sijak(mcJ[1] as String, mcJ[3] as String, mcJ[4] as String, hs) { m -> nujeunDap(m) }
            return true
        }
        if (hj.gyeolgwa.isNotEmpty() && !z.contains("에서") && System.currentTimeMillis() - hj.gyeolgwaTtae < 1800000L) {
            val bm = if (z.contains("예매") && !z.contains("시")) Regex("([0-9]{1,2})번").find(z) else null
            if (bm != null) {
                val n = bm.groupValues[1].toInt()
                if (n < 1 || n > hj.boyeojun.size) { dap("${n}번은 목록에 없습니다. 1번부터 ${hj.boyeojun.size}번 가운데 말씀해 주십시오.", false); return true }
                val x = hj.boyeojun[n - 1]
                dap("${n}번, ${x.hoesa} ${hj.siganMal(x.sigan)} 비행기입니다.", false)
                YemaeDoumi.pyeonYeolgi(x)
                return true
            }
            if (listOf("더알려", "더읽어", "다음거", "더들려").any { z.contains(it) }) {
                dap(if (hj.ilgeunSu >= hj.boyeojun.size) "다 읽어 드렸습니다. 전체 다시라고 하시면 처음부터 읽어 드립니다." else hj.ilgeum(""), false); return true
            }
            if (listOf("전체다시", "처음부터", "다시읽").any { z.contains(it) }) {
                hj.boyeojun = hj.pyeonMan(hj.gyeolgwa); hj.ilgeunSu = 0; dap(hj.ilgeum(""), false); return true
            }
            val hoesaJul = listOf("대한항공" to "대한항공", "아시아나" to "대한항공", "대한" to "대한항공", "제주항공" to "제주항공", "진에어" to "진에어", "트리니티" to "트리니티항공", "티웨이" to "트리니티항공", "에어부산" to "에어부산", "에어서울" to "에어서울", "이스타" to "이스타항공", "파라타" to "파라타항공")
            val gol = hoesaJul.firstOrNull { z.contains(it.first) }?.second
            val ojeon = z.contains("오전") || z.contains("아침")
            val ohu = z.contains("오후") || z.contains("저녁")
            val hm = Regex("([0-9]+)만원?(아래|이하|밑|안쪽|까지|안)").find(z)
            val hando = hm?.groupValues?.get(1)?.toIntOrNull()?.let { it * 10000 }
            val pyeonMal = listOf("만", "편", "거", "것", "비행기").any { z.contains(it) }
            if (!z.contains("예매") && ((gol != null && z.contains("만")) || ((ojeon || ohu) && pyeonMal) || hando != null)) {
                hj.boyeojun = hj.pyeonMan(hj.gyeolgwa.filter { x ->
                    val h = x.sigan.take(2).toIntOrNull() ?: 0
                    (gol == null || x.hoesa == gol) && (!ojeon || h < 12) && (!ohu || h >= 12) && (hando == null || x.won <= hando)
                })
                hj.ilgeunSu = 0
                dap(hj.ilgeum(""), false); return true
            }
        }
        // 2.504.0 (261210-A109, 이사장님 12-11 「예매하고 이용할 수 있게」, 아이폰과 같음) 「17시 차 예매해 줘」 — 방금 찾은 고속버스에서 그 시각 차편으로 예매 도우미를 엶
        val mc = YemaeDoumi.majimakChatgi
        // 2.504.0 (261213-A110, 이사장님 승인, 아이폰과 같음) 찾은 뒤 20분 안 「몇 시에 있어」는 찾은 시각을 읽어 드리고, 시각만 말씀하셔도(「오전 10시」, 「6시 차」) 예매로
        val gakkai = mc != null && System.currentTimeMillis() - YemaeDoumi.majimakTtae < 1_200_000L && !z.contains("에서")
        if (gakkai && z.length <= 14 && (z.contains("몇시") || z.contains("시간")) && listOf("있", "알려", "뭐", "언제", "읽어", "말해").any { z.contains(it) }) {
            @Suppress("UNCHECKED_CAST") val sg0 = mc!![5] as List<String>
            val tal0 = when (mc[6]) { "bae" -> "배"; "hanggong" -> "비행기"; else -> "차" }
            if (sg0.isEmpty()) { dap("방금 찾은 $tal0 가운데 빈자리가 있는 것이 없습니다. 다른 날짜로 다시 찾아 주십시오.", false); return true }
            dap("${mc[1]}에서 ${mc[3]} 가는 빈자리 있는 ${tal0}는 ${sg0.size}대입니다. ${sg0.take(12).joinToString(", ") { ojeonOhuMal(it) }}${if (sg0.size > 12) " 등" else ""}입니다. 예매하시려면 몇 시 ${tal0}라고 말씀하십시오.", false)
            return true
        }
        val zy = (if (gakkai) yemaeSiganMal(z) else null) ?: z
        val yr = if (zy.contains("예매") && !zy.contains("에서") && mc != null) Regex("([0-9]{1,2})시(([0-9]{1,2})분)?").find(zy) else null
        if (yr != null && mc != null) {
            var h = yr.groupValues[1].toInt(); val mi = yr.groupValues[3].toIntOrNull() ?: -1
            if ((zy.contains("오후") || zy.contains("저녁") || zy.contains("밤")) && h < 12) h += 12
            if ((zy.contains("오전") || zy.contains("새벽")) && h == 12) h = 0
            @Suppress("UNCHECKED_CAST") val sigan = mc[5] as List<String>
            val sg1 = sigan.firstOrNull { it.take(2).toIntOrNull() == h && (mi < 0 || it.takeLast(2).toIntOrNull() == mi) }
            // 2.504.0(261213) 오전·오후 없이 「6시 차」면 그 시각이 없을 때 오후로
            val ohuDo = sg1 == null && h < 12 && listOf("오전", "새벽", "아침").none { zy.contains(it) }
            val sg = sg1 ?: if (ohuDo) sigan.firstOrNull { it.take(2).toIntOrNull() == h + 12 && (mi < 0 || it.takeLast(2).toIntOrNull() == mi) } else null
            val tal = when (mc[6]) { "bae" -> "배"; "hanggong" -> "비행기"; else -> "차편" }
            // 비행기는 항공사마다 누리집이 달라 그 시각 편의 항공사로 대본을 고름 — 대한항공·아시아나항공(이관)은 대한항공 누리집, 제주항공은 제주항공 누리집
            var jongG = mc[6] as String
            var hoesaG = ""
            if (mc[6] == "hanggong" && sg != null) {
                val hh = YemaeDoumi.hanggongHoesa[sg] ?: emptyList()
                val doum = listOf("대한항공", "아시아나항공", "제주항공", "진에어", "티웨이항공", "트리니티항공", "에어부산", "에어서울", "이스타항공", "파라타항공", "플라이강원")
                val g = doum.firstOrNull { hh.contains(it) && (z.contains(it) || (it == "아시아나항공" && z.contains("아시아나")) || (it == "이스타항공" && z.contains("이스타")) || (it == "파라타항공" && z.contains("파라타")) || ((it.startsWith("티웨이") || it.startsWith("트리니티")) && (z.contains("티웨이") || z.contains("트리니티")))) } ?: doum.firstOrNull { hh.contains(it) }
                if (g == null) { dap("$sg 비행기는 ${hh.joinToString(", ")} 편입니다. 길눈 예매 도우미는 지금 대한항공, 아시아나항공, 제주항공, 진에어, 트리니티항공(옛 티웨이항공), 에어부산, 에어서울, 이스타항공, 파라타항공 편만 됩니다. 그 항공사 누리집이나 전화로 예매하시고, 도와 드리는 항공사 편 시각을 말씀하시면 길눈이 도와 드립니다.", false); return true }
                // 2.504.0 (261213-A117, 이사장님 12-13 18시 57분 「1」) 항공사별 누리집 대신 노랑풍선에서 그 항공사·시각 편을 찾아 비회원으로 예매
                jongG = "hanggong_yb"; hoesaG = if (g == "티웨이항공") "트리니티항공" else g
            }
            if (sg == null) { dap("방금 찾은 ${tal}에 ${yr.value} " + (when (mc[6]) { "bae" -> "배가"; "hanggong" -> "비행기가"; else -> "빈자리 차편이" }) + " 없습니다. 다른 시각을 말씀해 주십시오.", false); return true }
            dap(if (jongG.startsWith("hanggong")) "${mc[1]}에서 ${mc[3]} 가는 $sg $tal 예매 화면을 엽니다." else "", false)   // 2.516.20 버스·배는 예매 창이 같은 말을 하므로 겹쳐 말하지 않음
            YemaeDoumi.sijak(YemaeChapyeon(mc[0] as String, mc[1] as String, mc[2] as String, mc[3] as String, mc[4] as String, sg, 1, jongG, hoesaG))
            return true
        }
        // 2.516.17 (할일장 대클 65·66, 이사장님 12-29 15시 30분 「그래」, 아이폰과 같음) 「신도림에서 서울역까지 지하철 몇 분 걸려」, 「서면에서 해운대까지 몇 정거장이야」
        //   서울은 서울교통공사 최단경로, 부산은 부산교통공사 역간 시간표로 서버 jihagil.php 가 셈(열쇠는 서버에만)
        jihagilMul(z)?.let { (c, d) ->
            dap("지하철 길을 알아보는 중입니다.", false)
            Girok.namgi("jihagil_mureum", mapOf("chul" to c, "dochak" to d))
            Tongsin.json("jihagil.php", mapOf("a" to "seoul", "chul" to c, "dochak" to d), 12000) { o1 ->
                val m1 = if (o1?.optBoolean("ok") == true) o1.optString("mal", "") else ""
                if (m1.isNotEmpty()) { main.post { dap(m1, false) }; return@json }
                Tongsin.json("jihagil.php", mapOf("a" to "busan", "chul" to c, "dochak" to d), 12000) { o2 ->
                    val m2 = if (o2?.optBoolean("ok") == true) o2.optString("mal", "") else ""
                    main.post { dap(if (m2.isNotEmpty()) m2 else "${c}에서 ${d}까지 지하철 길을 지금 받지 못했습니다.", false) }
                }
            }
            return true
        }
        // 2.504.0 (261210-A109, 이사장님 12-11 1시 47분 「1」 — 예매 1단계 조회, 아이폰과 같음) 「내일 오후 2시 동서울에서 강릉 가는 고속버스 찾아 줘」
        val gosokMat = if ((z.contains("고속버스") || z.contains("시외버스") || z.contains("비행기") || z.contains("항공편") || z.contains("항공권") || z.contains("여객선") || z.contains("배편") || z.contains("가는배")) && (z.contains("찾") || z.contains("예매") || z.contains("표") || z.contains("자리") || z.contains("알려") || z.contains("있")))
            Regex("([가-힣]+?)에서([가-힣]+?)(가는|까지|행|으로|로)").find(z.replace(Regex("([0-9]{1,2}월[0-9]{1,2}일(에|날)?|오늘|내일|모레|오전|오후|저녁|아침|밤|[0-9]+시([0-9]+분)?(쯤|경)?(에)?)"), "|")) else null
        if (gosokMat != null) {
            val chul0 = gosokMat.groupValues[1]; val dochak = gosokMat.groupValues[2]
            // 2.504.0 (261213-A119, 아이폰 I118과 같음) 같은 도시의 다른 터미널 — 묻고 답하기로 고른 곳이면 그 후보들, 아니면 서울경부·센트럴시티(같은 고속터미널 건물)
            val daean = ArrayList(if (System.currentTimeMillis() - chulDaeanTtae < 60000L) chulDaean else emptyList())
            chulDaean = emptyList()
            for ((a, b) in listOf("서울경부" to "센트럴시티", "센트럴시티" to "서울경부", "서울" to "센트럴시티")) if (chul0 == a && !daean.contains(b)) daean.add(b)
            var il = if (z.contains("모레")) 2 else if (z.contains("내일")) 1 else 0
            // 2.504.0 (이사장님 12-12 15시 19분, 아이폰과 같음) 「○월 ○일」 — 지난 날짜면 다음 해로
            Regex("([0-9]{1,2})월([0-9]{1,2})일").find(z)?.let { dm ->
                val mo = dm.groupValues[1].toInt(); val da = dm.groupValues[2].toInt()
                if (mo in 1..12 && da in 1..31) {
                    val onul = java.util.Calendar.getInstance().apply { set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0); set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0) }
                    val d = (onul.clone() as java.util.Calendar).apply { set(java.util.Calendar.MONTH, mo - 1); set(java.util.Calendar.DAY_OF_MONTH, da) }
                    // 2.504.0 (261213-A120) 「2027년 12월 19일」처럼 해를 말씀하셨으면 그 해로
                    val hae = Regex("(20[0-9]{2})년").find(z)?.groupValues?.get(1)?.toIntOrNull()
                    if (hae != null) d.set(java.util.Calendar.YEAR, hae)
                    else if (d.before(onul)) d.add(java.util.Calendar.YEAR, 1)
                    il = ((d.timeInMillis - onul.timeInMillis + 43200000L) / 86400000L).toInt()
                }
            }
            val cal = java.util.Calendar.getInstance().apply { add(java.util.Calendar.DAY_OF_MONTH, il) }
            val nal = java.text.SimpleDateFormat("yyyyMMdd", java.util.Locale.KOREA).format(cal.time)
            var si = ""
            val sm = Regex("([0-9]{1,2})시").find(z)
            if (sm != null) { var h = sm.groupValues[1].toInt(); if ((z.contains("오후") || z.contains("저녁") || z.contains("밤")) && h < 12) h += 12; si = h.toString() }
            else if (il == 0) si = java.util.Calendar.getInstance().get(java.util.Calendar.HOUR_OF_DAY).toString()
            // 시외버스라고 하시면 시외버스만, 고속버스인데 바로 잇는 노선이 없으면 시외버스로 한 번 더(12-11 2시 15분)
            // 2.504.0 (261213-A118, 아이폰과 같음) 새로 찾을 때 앞 결과를 지움(12-13 16시 4분 — 시외버스 찾기 실패 뒤 앞서 찾은 비행기 창이 열린 일)
            YemaeDoumi.majimakChatgi = null
            YemaeDoumi.hanggongHoesa = emptyMap()
            fun mutgi(jong: String, dasi: Boolean, bakkwo: String = "", chul: String = chul0) {
                Tongsin.json("yemae.php", mapOf("a" to jong, "chul" to chul, "dochak" to dochak, "nal" to nal, "si" to si), 15000) { o0 ->
                    val o = o0
                    val mm0 = o?.optString("mal", "") ?: ""
                    // 2.504.0 (261213-A119) 고른 터미널에 그 노선이 없으면 같은 도시의 다른 터미널로 먼저 더 찾음 — 서울경부→광주(호남선은 센트럴시티), 서울남부→부산
                    if ((jong == "gosok" || jong == "siwoe") && (o == null || !o.has("chul_k")) && (mm0.contains("노선이 없습니다") || mm0.contains("출발 터미널을 찾지 못했습니다")) && daean.isNotEmpty()) {
                        val w = daean.removeAt(0)
                        mutgi(jong, dasi, "${chul0}에는 $dochak 가는 ${if (jong == "gosok") "고속버스" else "시외버스"}가 없어 ${w}에서 찾았습니다. ", w); return@json
                    }
                    if (jong == "gosok" && dasi && mm0.contains("바로 잇는 고속버스 노선이 없습니다")) { mutgi("siwoe", false, chul = chul0); return@json }
                    // 2.504.0 (261213-A118) 시외버스로 터미널·차편을 찾지 못하면 고속버스로 한 번 더(수원→센트럴시티)
                    if (jong == "siwoe" && dasi && (o == null || !o.has("chul_k")) && mm0.contains("찾지 못했습니다")) { mutgi("gosok", false, "시외버스로는 찾지 못해 고속버스로 찾았습니다. ", chul0); return@json }
                    val mm = if (bakkwo.isNotEmpty() && o != null && o.has("chul_k")) bakkwo + mm0 else mm0
                    Girok.namgi("yemae_$jong", mapOf("chul" to chul, "dochak" to dochak, "il" to il.toString()))
                    // 예매 도우미가 쓸 수 있게 고속버스 결과를 기억(「17시 차 예매해 줘」)
                    if ((jong == "gosok" || jong == "siwoe") && o != null && o.has("chul_k")) {
                        val sg = ArrayList<String>(); val a = o.optJSONArray("chapyeon")
                        if (a != null) for (i in 0 until a.length()) { val x = a.optJSONObject(i) ?: continue; if (!x.optBoolean("maejin") && x.optInt("jansuk", 1) > 0) sg.add(x.optString("sigan")) }
                        YemaeDoumi.majimakChatgi = arrayOf(o.optString("chul_k"), o.optString("chul", chul), o.optString("dochak_k"), o.optString("dochak", dochak), o.optString("nal", nal), sg, jong)
                    }
                    // 비행기도 예매 도우미로(대한항공 편, 12-11 9시)
                    if (jong == "hanggong" && o != null) {
                        val hs = LinkedHashMap<String, MutableList<String>>(); val a = o.optJSONArray("pyeon")
                        if (a != null) for (i in 0 until a.length()) { val x = a.optJSONObject(i) ?: continue; val t = x.optString("chul"); if (t.length == 5) hs.getOrPut(t) { ArrayList() }.add(x.optString("hoesa")) }
                        YemaeDoumi.hanggongHoesa = hs
                        YemaeDoumi.majimakChatgi = arrayOf("", o.optString("chul", chul), "", o.optString("dochak", dochak), o.optString("nal", nal), ArrayList(hs.keys), "hanggong")
                    }
                    // 여객선도 예매 도우미로(12-11 9시 「항공기와 여객선은 언제할래」) — 「7시 50분 배 예매해 줘」
                    if (jong == "bae" && o != null) {
                        val sg = ArrayList<String>(); val a = o.optJSONArray("pyeon")
                        if (a != null) for (i in 0 until a.length()) { val t = a.optJSONObject(i)?.optString("ttae", "") ?: ""; if (t.length == 4) sg.add(t.take(2) + ":" + t.takeLast(2)) }
                        YemaeDoumi.majimakChatgi = arrayOf("", o.optString("chul", chul), "", o.optString("dochak", dochak), nal, sg, "bae")
                    }
                    val hubo = o?.has("hubo") == true
                    val chaeum = o?.optBoolean("chaeum", false) == true   // 2.504.0 (261217-A122) 서버가 예매 화면 채우기까지 된다고 할 때만 「예매해 줘」를 권함
                    if ((jong == "gosok" || jong == "siwoe") && YemaeDoumi.majimakChatgi == null && !hubo) pyoSilpaeTtae = System.currentTimeMillis()
                    // 2.504.0 (이사장님 12-11 15시 44분) 「비행기표 있는지」·「자리」·「값」을 물으시면 항공사마다 남은 자리와 값을 한꺼번에 알아봄
                    val mcA = YemaeDoumi.majimakChatgi
                    if (jong == "hanggong" && !hubo && YemaeDoumi.hanggongHoesa.isNotEmpty() && mcA != null && listOf("표", "자리", "좌석", "값", "가격", "싼", "비교", "항공권").any { z.contains(it) }) {
                        val hs = YemaeDoumi.hanggongHoesa.values.flatten().distinct()
                        main.post {
                            // 2.504.0 (261213-A111, 이사장님 12-13, 아이폰과 같음) 시작은 「빈자리를 찾습니다」 한마디만 — 항공사 이름·걸리는 시간은 말하지 않고 진행 음향으로
                            dap("빈자리를 찾습니다.", false)
                            HanggongJosa.sijak(mcA[1] as String, mcA[3] as String, mcA[4] as String, hs) { m -> nujeunDap(m) }
                        }
                        return@json
                    }
                    val kkori = if (!hubo && !chaeum) "" else if (hubo) " 터미널 이름을 넣어 다시 말씀해 주십시오." else when (jong) { "gosok" -> " 예매하시려면 몇 시 차 예매해 줘라고 말씀하십시오. 길눈이 예매 화면을 열어 자리까지 채워 드립니다."; "siwoe" -> " 예매하시려면 몇 시 차 예매해 줘라고 말씀하십시오. 길눈이 예매 화면을 열어 자리까지 채워 드립니다."; "hanggong" -> " 몇 시 비행기 예매해 줘라고 말씀하시면 길눈이 여행사 노랑풍선 예매 화면을 열어 그 편을 골라 비회원 예약으로 넘어갑니다. 같은 시각에 여러 항공사가 있으면 6시 25분 제주항공 예매해 줘처럼 항공사 이름을 넣으십시오. 항공사마다 남은 자리와 값을 한꺼번에 비교하시려면 자리 있는 거 찾아 줘라고 말씀하십시오."; else -> if (il < 1) " 여객선 인터넷 예매는 출항 1일 전까지라, 오늘 배는 터미널 창구나 선사 전화로 하십시오. 내일 배부터는 날짜를 넣어 다시 찾으시면 길눈이 예매까지 도와 드립니다." else if (((YemaeDoumi.majimakChatgi?.get(5) as? List<*>)?.isEmpty()) != false) " 배 운항 정보는 4~5일 뒤까지만 나와서, 그보다 먼 날이거나 운항 정보에 없는 노선일 수 있습니다. 예매 누리집에서 그날 배를 직접 찾아보시려면 배 예매해 줘라고 말씀하십시오." else " 예매하시려면 몇 시 배 예매해 줘라고 말씀하십시오. 길눈이 가보고싶은섬 예매 화면을 열어 배편과 객실까지 채워 드립니다." }
                    @Suppress("UNCHECKED_CAST") val sgP = mcA?.get(5) as? List<String>
                    // 2.516.21 번호로 고르시게(아이폰과 같음)
                    val beonho = chaeum && !hubo && jong != "hanggong" && mcA != null && !sgP.isNullOrEmpty()
                    val bm = if (beonho) beonhoMal(mm, sgP!!, si.toIntOrNull() ?: 0) else null
                    val mmB = bm?.first ?: mm
                    val kkoriB = if (!beonho || (jong == "bae" && il < 1)) kkori else " 예매하시려면 번호로 말씀해 주십시오." + (if ((bm?.third ?: 0) < minOf(40, sgP!!.size)) " 더 들으시려면 다음이라고 말씀해 주십시오." else "") + (if (jong == "bae") " 길눈이 가보고싶은섬 예매 화면을 열어 배편과 객실까지 채워 드립니다." else " 길눈이 예매 화면을 열어 자리까지 채워 드립니다.")
                    if (beonho) main.post { siganSunseo = bm?.second ?: emptyList(); siganIlgeun = bm?.third ?: 0; siganPan(mcA!![1] as String, mcA[3] as String, sgP!!, jong) }
                    // 2.516.17 (할일장 대클 64, 아이폰과 같음) 예매 누리집 운항표에 없는 배는 국토교통부 국내선박운항정보(서버 bae.php)로 다시 찾음
                    if (jong == "bae" && !hubo && ((YemaeDoumi.majimakChatgi?.get(5) as? List<*>)?.isEmpty() != false)) {
                        Tongsin.json("bae.php", mapOf("a" to "unhang", "chul" to chul, "dochak" to dochak, "nal" to nal), 12000) { ob ->
                            val bm = ob?.optString("mal", "") ?: ""
                            val ok = (ob?.optJSONArray("bae")?.length() ?: 0) > 0 && bm.isNotEmpty()
                            main.post { if (ok) dap(bm + " 국토교통부 운항 정보로 찾았습니다. 이 배들은 길눈 예매 도우미가 채워 드릴 수 없을 수 있어, 예매는 선사나 터미널에 확인하십시오.", false) else dap((if (mm.isEmpty()) "차편을 지금 받지 못했습니다." else mm) + kkori, YemaeDoumi.majimakChatgi != null && !hubo) }
                        }
                        return@json
                    }
                    main.post { dap((if (mm.isEmpty()) "차편을 지금 받지 못했습니다." else mmB) + kkoriB, YemaeDoumi.majimakChatgi != null && !hubo) }   // 2.504.0 (261213-A120) 찾은 것이 있으면 이어 들음
                }
            }
            mutgi(if (z.contains("비행기") || z.contains("항공편") || z.contains("항공권")) "hanggong" else if (z.contains("여객선") || z.contains("배편") || z.contains("가는배")) "bae" else if (z.contains("시외버스")) "siwoe" else "gosok", true)
            return true
        }
        // 2.504.0 (261210-A109, 이사장님 12-11 0시 52분 「기능 넣기 계속하자」, 아이폰과 같음) 「서면역 편의시설」 — 부산 도시철도 역의 엘리베이터·에스컬레이터·유도로·장애인 화장실(나스 yeokpyeonui.php)
        val yeokMat = if (z.contains("편의시설")) Regex("[가-힣]{1,8}역").find(z) else null
        if (yeokMat != null) {
            var yeok = yeokMat.value.dropLast(1)
            if (yeok.startsWith("부산") && yeok.length > 3) yeok = yeok.drop(2)
            Tongsin.json("yeokpyeonui.php", mapOf("yeok" to yeok), 8000) { o ->
                val mal = if (o != null && o.optBoolean("ok")) {
                    if (o.optBoolean("chatum")) o.optString("mal", "")
                    else "${yeok}역 편의시설 자료를 찾지 못했습니다. 지금은 부산 도시철도와 서울교통공사 1호선부터 8호선 역이 있습니다."
                } else ""
                Girok.namgi("yeokpyeonui", mapOf("yeok" to yeok, "chatum" to (if (mal.startsWith("부산") || mal.startsWith("서울")) "1" else "0")))
                main.post { dap(if (mal.isEmpty()) "역 편의시설 자료를 지금 받지 못했습니다." else mal, false) }
            }
            return true
        }
        if (z.contains("음성유도기") || z.contains("유도기") || z.contains("승강기") || (z.contains("엘리베이터") && (z.contains("역") || z.contains("어디")))) {
            dap("가까운 역의 음성유도기와 승강기를 찾습니다.", false)
            hwalseong?.get()?.cheotHwamyeonEuro(YudoHwamyeon())
            return true
        }
        // 2.7.0 묶음 b6 목소리 바꿔(아이폰과 같은 말)
        if (s.itda(alts, "mok_bakkum")) {
            val a = hwalseong?.get()
            if (a == null) { dap("지금은 목소리를 바꿀 수 없습니다.", false); return true }
            SeoljeongDeo.moksoriBakkugi(a) { m -> nujeunDap(m) }
            return true
        }
        // 2.7.0 카메라 눈(묶음 b3) — 아이폰 MalHagi 2.22.0·2.18.0·2.16.0·2.15.0·2.13.0 과 같은 말
        val ha = hwalseong?.get()
        if (z.contains("불켜") || z.contains("불꺼") || z.contains("빛알") || z.contains("빛찾") || z.contains("밝은쪽") || z.contains("창문어느")) {
            // 2.83.0 (261027-A71, 이사장님 승인 2026-10-27 「1」) 「불 꺼 줘」처럼 시키는 말은 집안 전등 다루기(아직 없음)로 정직하게,
            //   「불 켜져 있어」처럼 묻는 말만 카메라 빛 알아보기로
            val ep = if (EopneunGineung.galrae(z) == "집안 전등 켜고 끄기") EopneunGineung.dap(z) else null
            if (ep != null) {
                Girok.namgi("malhagi_eopneun", mapOf("k" to "jeondeung", "mal" to (alts.firstOrNull() ?: "").take(60)))
                dap(ep, false)
                return true
            }
            dap("빛 알아보기를 엽니다.", false)
            ha?.let { KameraNun.dulreoYeolgi(it, BitAlgiHwamyeon()) }
            return true
        }
        // 2.515.0 (261224-A145, 이사장님 승인 2026-12-24, 아이폰과 같음) 앞 거리 재기 — "앞에 얼마나 남았어", "앞 거리 재 줘"
        if (z.contains("앞에얼마나") || z.contains("앞거리") || z.contains("앞에거리") || (z.contains("거리재") && !z.contains("남은"))) {
            dap("앞 거리 재기를 엽니다.", false)
            ha?.let { KameraNun.dulreoYeolgi(it, ApGeoriHwamyeon()) }
            return true
        }
        if (z.contains("사람있") || z.contains("사람감지") || z.contains("앞에사람") || z.contains("사람찾")) {
            dap("사람 감지를 엽니다.", false)
            ha?.let { KameraNun.dulreoYeolgi(it, SaramGamjiHwamyeon()) }
            return true
        }
        if (z.contains("글자읽") || z.contains("글읽어") || z.contains("글씨읽")) {
            dap("즉석 글자 읽기를 엽니다.", false)
            ha?.let { KameraNun.dulreoYeolgi(it, GeulIlgiHwamyeon()) }
            return true
        }
        if (z.contains("문찾") || z.contains("문어디")) {
            if (ha == null || !KameraGwanli.boim(ha)) {
                dap("죄송합니다. 문 찾기는 안드로이드 길눈에서 아직 관리자 시험 중입니다.", false)
                return true
            }
            dap("카메라로 문을 찾습니다.", false)
            val mh = MunChatgiHwamyeon()
            ha.cheotHwamyeonEuro(mh)
            main.postDelayed({ MunChatgi.kyeogi("malhagi", ha) }, 1500)
            return true
        }
        if (z.lowercase().contains("qr") || z.contains("큐알") || z.contains("큐아르")) {
            dap("QR 찾기를 엽니다.", false)
            ha?.cheotHwamyeonEuro(QrChatgiHwamyeon())
            return true
        }
        // 2.7.0 둘러보기(묶음 b4) — 지폐와 색깔, 바코드, 이게 뭐야, 가리키는 거 읽어 줘, 고장 이야기, 마실 가자, 사진 읽어 줘, 안면인식, 축제, 근처 약국·화장실 들
        //   (아이폰 MalHagi 2.21.0·2.20.0·2.23.0·2.17.0·2.7.0 과 같은 말·같은 차례 — 빛·사람·글자·문·QR 다음)
        // 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 「길눈이 찍어서 알려 줘」, 「내 앞에 있는 거 사진 찍어 줘」도 사진 읽어 주기로(띄어쓰기가 달라도)
        if (DulreoMal.myeongryeong(z, s.itda(alts, "gojang"), s.itda(alts, "masil"), s.itda(alts, "sajin") || sajinMal(z), dap)) return true
        // 2.7.0 음악·방송(묶음 b5) — 다음 곡, 이전 곡, 무슨 곡, 이어서 틀어, 고장 노래, 라디오·TV(방송사 이름만으로도), 뉴스, 음악 꺼
        if (BangsongMal.myeongryeong(alts, alts.firstOrNull() ?: "", z, dap)) return true
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 아직 앱에 넣지 못한 기능 — 모르는 척하지 않고, 기록해 두었다가 그 기능을 넣을 때 말로도 되게(아이폰 aJik 과 같은 사전 키, 같은 말)
        for ((k, nm) in listOf("mun_namgigi" to "문 남기기", "hwaksin_kkeum" to "확신음 켜고 끄기", "hwaksin_kyeom" to "확신음 켜고 끄기",
                "nopge" to "목소리 높낮이", "natge" to "목소리 높낮이")) {
            if (!s.itda(alts, k)) continue
            Girok.namgi("malhagi_eopneun", mapOf("k" to k, "mal" to (alts.firstOrNull() ?: "").take(60)))
            dap("죄송합니다. $nm${eun(nm)} 아직 앱에 넣지 못했습니다. 그 기능을 넣을 때 말로도 되게 하겠습니다. 이 말씀은 기록해 두었습니다.", false)
            return true
        }
        // 2.8.0 교통편 부르기(아이폰 MalHagi 콜과 같음) — 지금 계신 지역의 복지콜·교통약자 콜. 지역 콜 이름(두리발·나드리콜…)은 콜·전화·불러가 함께 있을 때만
        run {
            val beonho = s.itda(alts, "kol_beonho")
            val jong = when { s.itda(alts, "kol_jangaein") -> "jangaein"; s.itda(alts, "kol_nabi") -> "nabi"; s.itda(alts, "kol_bokji") -> "bokji"; else -> null }
            val kolMal = alts.any { it.contains("콜") || it.contains("전화") || it.contains("불러") }
            if (!beonho && jong == null && !kolMal && !z.contains("콜택시")) return@run
            val o = NnKol.jaryo
            if (beonho) {
                val l = KolJiyeok.mok(o)
                if (l.isEmpty()) dap(KolJiyeok.mal(o), false)
                else dap(KolJiyeok.mal(o) + " 콜 번호입니다. " + l.joinToString(". ") { "${it.ireum} ${beonhoMal(it.jeonhwa)}" } + ".", false)
                if (o == null) NnKol.batgi {}
                return true
            }
            val k = (if (jong != null) KolJiyeok.chatgi(o, jong) else null)
                ?: KolJiyeok.ireumChatgi(o, alts)
                ?: (if (z.contains("콜택시")) KolJiyeok.chatgi(o, "jangaein") else null)
            if (k == null) {
                if (o == null) NnKol.batgi {}
                if (jong == null && !z.contains("콜택시")) return@run   // 콜 이름이 아니면 다른 명령으로 넘김
                dap(if (KolJiyeok.mok(o).isEmpty()) KolJiyeok.mal(o) else "그 콜은 이 지역 목록에 없습니다. 콜 번호 알려 줘라고 말씀하시면 이 지역 번호를 읽어 드립니다.", false)
                return true
            }
            // 2.31.0 (이사장님 승인 2026-10-09 남산) "복지 콜 기다리는 중"을 부르라는 말로 알아듣고 한 번 더 걸던 일 —
            //   부르는 말(전화·불러·걸어·연결·호출)이 있을 때만 여쭙고, 없으면 형편만 알려 드림. 걸기 전에는 늘 한 번 여쭘(아이폰과 같음)
            kolHwaginMutgi(k, kolBureumMal(alts), dap)
            return true
        }
        // 2.27.0 호칭 바꾸기(아이폰과 같음) — 아직 없다던 말을 걷어냄
        if (s.itda(alts, "hoching")) {
            hochingMutneun = true
            hochingTtae = System.currentTimeMillis()
            dap("지금은 $ho${irago(ho)} 부릅니다. 뭐라고 불러 드릴까요?", true)
            return true
        }
        // 네·아니오만 — 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 말 전체가 대답일 때만(아이폰과 같음)
        val hdM = hwaginDap(alts)
        if (hdM == HwaginDap.YE) {
            dap("네, $ho. 어디로 가실까요?", true)
            return true
        }
        if (hdM == HwaginDap.ANI) {
            dap("알겠습니다.", false)
            return true
        }
        return false
    }

    // MARK: 가실 곳 — 점지도 찾기

    private var biseutanQ = ""
    private var biseutanT = 0L
    private fun mokjeokChatgi(t: String, q: String, qB: String?, gagiMal: Boolean, dap: (String, Boolean) -> Unit) {
        // 2.7.0 묶음 b1 — 즐겨찾기 이름이 들리면 그곳으로, 탈것을 말씀하셨으면 그 탈것으로(아이폰 gagi)
        val tg = YeojeongMal.talgeotChatgi(MalSajeon.ttuk(t))
        // 2.502.0 (261206, 이사장님 승인 「그래」, 아이폰과 같음) 「약수역 3번 출구 버스 정거장」이 가게 「간식 정거장」으로 가던 일 —
        //   정류장·정거장을 말씀하시면 앞의 곳을 찾아 그 둘레의 가장 가까운 버스 정류장으로 모심
        val qzB = MalSajeon.ttuk(q)
        if ((qzB.endsWith("정류장") || qzB.endsWith("정거장") || qzB.contains("버스정류") || qzB.contains("버스정거")) && !qzB.contains("고속") && !qzB.contains("터미널")) {
            var ap = q
            for (w in listOf("버스 정거장", "버스 정류장", "버스정거장", "버스정류장", "정거장", "정류장", "버스", " 앞", "제일 가까운", "가장 가까운", "가까운", "근처", "주변", "둘레")) ap = ap.replace(w, "")   // 2.516.18 「가까운」을 곳 이름으로 찾던 일
            ap = ap.trim()
            val gijunDwi: (Double, Double) -> Unit = { la, lo ->
                Beoseu.gakkaun(la, lo) { l ->
                    main.post {
                        val j = l?.firstOrNull()
                        if (j == null) { dap("그 둘레의 버스 정류장을 찾지 못했습니다. 다른 이름으로 말씀해 주십시오.", true); return@post }
                        Girok.namgi("jeongryujang_chatgi", mapOf("mal" to q, "jr" to j.ireum))
                        val jg = Jangso(j.ireum + " 버스 정류장", if (ap.isEmpty()) "" else "$ap 둘레", j.lat, j.lon)
                        jariMalBatgi(jg, "", dap) { jm -> mokjeokMutgi(jg, tg, jm, dap) }
                    }
                }
            }
            if (ap.isEmpty()) { val w = Wichi.jigeum; if (w != null) gijunDwi(w.lat, w.lon) else dap("아직 위치를 잡는 중입니다.", false) }
            else Chatgi.jangso(ap) { r ->
                val f = r?.firstOrNull()
                val w = Wichi.jigeum
                when {
                    f != null -> gijunDwi(f.lat, f.lon)
                    w != null -> gijunDwi(w.lat, w.lon)
                    else -> main.post { dap("그 곳을 찾지 못했습니다.", true) }
                }
            }
            return
        }
        YeojeongMal.jeulgyeoChatgi(MalSajeon.ttuk(q))?.let { j ->
            // 2.31.0 가시는 곳이 있으면(또는 가자는 말이 없으면) 바꿀지 먼저 여쭘
            if (!(gagiMal || tg != null) || YeojeongEngine.jigeum != null) jariMalBatgi(j, "", dap) { jm -> mokjeokMutgi(j, tg, jm, dap) }
            else YeojeongMal.gagi(j, tg, dap, "네, ")
            return
        }
        // 2.516.4 과제 12(아이폰과 같음) 조금 다르게 말씀하셔도 즐겨찾기·다녀온 곳에서 찾아 맞는지 여쭘 — 같은 말을 2분 안에 다시 하시면 이름 그대로 새로 찾음
        val qzBs = MalSajeon.ttuk(q)
        if (qzBs.length >= 2 && !(qzBs == biseutanQ && System.currentTimeMillis() - biseutanT < 120000)) {
            val bs = Jeulgyeo.biseutan(q)
            if (bs != null) {
                biseutanQ = qzBs; biseutanT = System.currentTimeMillis()
                Girok.namgi("biseutan_got", mapOf("mal" to q.take(16), "got" to bs.first.ireum.take(16), "jeulgyeo" to bs.second))
                jariMalBatgi(bs.first, "", dap) { jm -> mokjeokMutgi(bs.first, tg, jm, dap) }
                return
            }
        }
        // 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 한 글자 말(「너」, 「넵」)은 곳 이름으로 찾지 않고 다시 여쭘 — 즐겨찾기(「집」)는 위에서 이미 봄
        //   (12-09 진주에서 「너」를 찾아 「너랑한컷」으로 여정을 시작한 일)
        if (MalSajeon.ttuk(q).length <= 1 || MalSajeon.ttuk(q) in setOf("여기", "여기는", "여기가", "지금", "지금은")) {   // 열셋째 과제 — 「여기는」만 들렸을 때 가게를 찾지 않음
            Girok.namgi("hangeulja_an_chatgi", mapOf("mal" to q.take(4)))
            val yy = YeojeongEngine.jigeum
            if (yy != null) dap("지금 ${yy.mokjeok.ireum}${roTo(yy.mokjeok.ireum)} 가는 중입니다. 다른 곳으로 바꾸시려면 그곳 이름을 말씀해 주십시오.", true)
            else dap("가실 곳의 이름을 말씀해 주십시오.", true)
            return
        }
        // 2.516.9 (할일장 대클 3번, 이사장님 12-27 14시 31분 「1」, 아이폰과 같음) 곳 찾기와 말벗 묻기를 함께 — 곳이 아니면 이미 와 있는 말벗 대답을 바로
        if (!gagiMal && GineungPan.kyeojim("malbeot") && !jangsoGateunMal(t) && t.trim().split(Regex("\\s+")).size >= 2 && !(ieoMal && !malbeotDaehwaJung)) malbeotMiri(t)   // 2.516.18 옆 사람 말은 미리 보내지 않음
        val w = Wichi.jigeum
        if (w == null) {
            dap("아직 위치를 잡는 중이라 가까운 점지도를 찾지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false)
            return
        }
        Jeomjido.gakkaun(w.lat, w.lon) { r ->
            if (r == null) {
                dap("찾는 중에 연결이 끊겼습니다. 통신을 확인하시고 다시 말씀해 주십시오.", false)
                return@gakkaun
            }
            // 이름으로 — 되살린 이름(qB)이 맞으면 그것을 먼저
            val ireumMat = (if (qB != null) ireumMatchugi(r, qB, w) else emptyList()).ifEmpty { ireumMatchugi(r, q, w) }
            if (ireumMat.isNotEmpty() && (tg == null || tg == Talgeot.GEOREUM)) {
                hubo = ireumMat
                huboI = 0
                Girok.namgi("malhagi_jeom", mapOf("dan" to "ireum", "su" to ireumMat.size))
                val yy0 = YeojeongEngine.jigeum   // 2.31.0 가시는 곳이 있으면 바꾸는 것임을 분명히
                huboMutgi(dap, "네, " + (if (yy0 != null) "지금은 ${yy0.mokjeok.ireum}${roTo(yy0.mokjeok.ireum)} 가시는 중입니다. 목적지를 바꿔 " else ""))
                return@gakkaun
            }
            // 2.27.0 (아이폰 2.12.5) "제기역 2번 출구", "제기 전철역" → 지하철역 목록의 바른 이름(제기동역)으로 바로잡고 찾음
            yeokBarojapgi(q) { yk ->
                naseuChatgi(t, yk ?: q, yk, gagiMal, dap, w, r, tg)
            }
        }
    }

    /** 나스에서 그곳을 찾아 끝이 그곳 가까이 닿는 점지도(아이폰 Chatgi.jangso + Jeomjido.matneunGil).
     *  2.27.0 역 출구를 말씀하셨으면(yk) 같은 번호 출구를 앞으로, 없으면 그 역의 가까운 다른 출구를 권함(아이폰 2.26.0) */
    private fun naseuChatgi(t: String, q: String, yk: String?, gagiMal: Boolean, dap: (String, Boolean) -> Unit,
                            w: Jari, r: List<JeomMok>, tg: Talgeot?, namu: List<Pair<String, String>> = Chatgi.dasiMal(q) + (if (q.contains("현충사")) listOf(q.replace("현충사", "현충원") to "") else emptyList()), pilyo: String = "") {
        Chatgi.SEOM_IREUM[q.replace(" ", "")]?.let { s -> main.post { naseuGyeolgwa(t, q, gagiMal, dap, w, r, tg, listOf(Pair(Triple(s.ireum, s.lat, s.lon), s.juso))) }; return }
        Chatgi.got(q.replace("국립묘지", "현충원"), w.lat, w.lon) { l0 ->   // 열셋째 과제 — 이름이 같은 곳은 가까운 곳부터
            if (l0 == null) {
                dap("찾는 중에 연결이 끊겼습니다. 통신을 확인하시고 다시 말씀해 주십시오.", false)
                return@got
            }
            val l = ArrayList<Pair<Triple<String, Double, Double>, String>>()
            for (x in l0) l.add(Pair(Triple(x.ireum.ifEmpty { q }, x.lat, x.lon), x.juso))
            // 2.512.0 (아이폰과 같음) 낱말이 끼거나 차례가 달라 못 찾았으면 다른 말로 다시
            if (pilyo.isNotEmpty()) l.removeAll { !(it.first.first + it.second).contains(pilyo) }
            if (l.isEmpty() && yk == null && namu.isNotEmpty()) {
                naseuChatgi(t, namu[0].first, yk, gagiMal, dap, w, r, tg, namu.drop(1), namu[0].second)
                return@got
            }
            val bn = if (yk != null) chulguBeon(yk) else null
            if (yk != null && bn != null) {
                val i = l.take(5).indexOfFirst { chulguBeon(it.first.first) == bn }
                if (i > 0) { val a = l.removeAt(i); l.add(0, a) }   // 맞는 출구를 맨 앞으로
                if (i < 0) {
                    // 그 번호 출구가 없음 — 그 역의 가까운 다른 출구를 권함
                    val yeok = yk.split(" ").firstOrNull() ?: yk
                    Chatgi.jangso("$yeok 출구") { rs ->
                        val w2 = Wichi.jigeum ?: w
                        val dn = (rs ?: emptyList()).filter { chulguBeon(it.ireum).let { b -> b != null && b != bn } }
                            .minByOrNull { Wichi.geori(w2.lat, w2.lon, it.lat, it.lon) }
                        val dbn = dn?.let { chulguBeon(it.ireum) }
                        if (dn != null && dbn != null) {
                            chulguDaean = dn
                            chulguDaeanTtae = System.currentTimeMillis()
                            chulguDaeanTg = tg
                            Girok.namgi("chulgu_daean", mapOf("mal" to yk.take(30), "daean" to dbn))
                            dap("네, $yk${eul(yk)} 찾지 못했습니다. 가까운 ${dbn}번 출구로 안내해 드릴까요?", true)
                        } else naseuGyeolgwa(t, q, gagiMal, dap, w, r, tg, l)
                    }
                    return@got
                }
            }
            naseuGyeolgwa(t, q, gagiMal, dap, w, r, tg, l)
        }
    }

    private fun naseuGyeolgwa(t: String, q: String, gagiMal: Boolean, dap: (String, Boolean) -> Unit, w: Jari, r: List<JeomMok>,
                              tg: Talgeot?, l: List<Pair<Triple<String, Double, Double>, String>>) {
        var j = l.firstOrNull()?.first
        val jusoB = l.firstOrNull()?.second ?: ""   // 2.7.0 묶음 b1 — 찾은 곳의 주소(여정 목적지로)
        if (j == null) {
            motChatgiDap(t, q, gagiMal, dap)
            return
        }
        // 2.27.0 (아이폰 2.12.7) 주소로 말씀하시면(동호로 7길 14) 그 건물 안 가게 이름 대신 주소를 이름으로
        if (jusoMalinga(q)) {
            val jj = jusoB.ifEmpty { q }
            Girok.namgi("juso_mokjeok", mapOf("mal" to q.take(30), "ireum" to j.first.take(20)))
            j = Triple(jusoIreum(jj), j.second, j.third)
        }
        // 2.502.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 지하철로 가는 중에 같은 곳을 다시 말씀하시면 길을 새로 시작하지 않고 지금 가는 형편을 알려 드림
        val yg = YeojeongEngine.jigeum
        if (yg != null && yg.jiha != null && (yg.danggye == Danggye.TANEUN_GOT_KKAJI || yg.danggye == Danggye.TANEUN_JUNG) &&
            Wichi.geori(j.second, j.third, yg.mokjeok.lat, yg.mokjeok.lon) < 150) {
            Girok.namgi("gateun_mokjeok", mapOf("mok" to yg.mokjeok.ireum.take(20)))
            dap("지금 ${yg.mokjeok.ireum}${Annae.ro(yg.mokjeok.ireum)} 지하철로 가는 중입니다. " + JihacheolEngine.hyeonhwang() +
                " 열차를 타셨으면 이번 역 이름을 말씀해 주십시오.", false)
            return
        }
        // 2.516.9 (할일장 대클 6번, 아이폰과 같음) 가는 중에 「국립 외교원이야」처럼 바로잡으시면 — 가는 곳에서 300미터 안이면 이름만 바로잡고 그대로 감
        if (yg != null) {
            val az = MalSajeon.ttuk(j.first); val mz = MalSajeon.ttuk(yg.mokjeok.ireum)
            if (az != mz && Wichi.geori(j.second, j.third, yg.mokjeok.lat, yg.mokjeok.lon) < 300 && Jeulgyeo.geori(az, mz) <= maxOf(2, az.length / 3)) {
                val jeon = yg.mokjeok.ireum
                YeojeongEngine.ireumBarojapgi(j.first)
                val jeul = Jeulgyeo.mokrok.any { it.ireum == jeon }
                if (jeul) ireumGochimDaegi = Triple(jeon, j.first, System.currentTimeMillis())
                dap("네, 가시는 곳 이름을 ${j.first}${Annae.ro(j.first)} 바로잡았습니다. 같은 곳이라 길은 그대로 갑니다." + (if (jeul) " 즐겨찾기에 담긴 ${jeon}도 ${j.first}${Annae.ro(j.first)} 고칠까요?" else ""), jeul)
                return
            }
        }
        val w2 = Wichi.jigeum ?: w
        val jf = j
        val jb = Jangso(j.first, jusoB, j.second, j.third)
        chajeunJeokgi(jb)
        // 열셋째 과제 — 나머지 곳을 기억해 「다음」·「다른 곳」에 이어 말함
        namEunGot = l.drop(1).map { Jangso(it.first.first, it.second, it.first.second, it.first.third) }.filter { !GotGoreugi.kkori(it.ireum, q) && Wichi.geori(it.lat, it.lon, jb.lat, jb.lon) > 50 }.take(5)
        namEunIreum = jb.ireum
        namEunHagi = { x, d2 -> jariMalBatgi(x, "", d2) { jm -> naseuGyeolgwaIeoseo(q, false, d2, r, tg, Triple(x.ireum, x.lat, x.lon), x.juso, Wichi.jigeum ?: w2, jm) } }
        // 가까이에 꼭 같은 이름이 없으면 먼 곳으로 바로 안내하지 않고 알린 뒤 여쭘
        if (!jusoMalinga(q) && chulguBeon(q) == null && Wichi.geori(w2.lat, w2.lon, jb.lat, jb.lon) > GotGoreugi.MEOLDA && GotGoreugi.meonBiseut(jb.ireum, Wichi.geori(w2.lat, w2.lon, jb.lat, jb.lon).toDouble(), GotGoreugi.dadeum(q))) {
            Girok.namgi("got_meon_biseut", mapOf("mal" to q.take(20), "got" to jb.ireum.take(20)))
            jariMalBatgi(jb, "", dap, "가까이에서는 ${q}${eul(q)} 찾지 못했습니다. 비슷한 이름으로 ") { jm -> naseuGyeolgwaIeoseo(q, false, dap, r, null, jf, jusoB, w2, jm) }
            return
        }
        // 2.509.0 (261220, 이사장님 1시 12분 시험 — 「버스 가는 고속버스는 없습니다」, 「박물관 가는 비행기는 없습니다」) 먼 곳을 「가자」 하시면 무엇으로 가실지 바로 여쭘(아이폰과 같음)
        if (gagiMal && tg == null && meonGotInga(jb)) {
            Girok.namgi("meon_gaja", mapOf("mok" to jb.ireum.take(20)))
            main.post { talgotBaro(jb, "", "네, ${jb.ireum}${eun(jb.ireum)} 여기서 약 ${Jeomjido.geoMal(Wichi.geori(w2.lat, w2.lon, jb.lat, jb.lon))}입니다. ", dap) }
            return
        }
        jariMalBatgi(jb, q, dap) { jariMal -> naseuGyeolgwaIeoseo(q, gagiMal, dap, r, tg, jf, jusoB, w2, jariMal) }
    }

    private var namEunGot: List<Jangso> = emptyList()
    private var namEunIreum = ""
    private var namEunHagi: ((Jangso, (String, Boolean) -> Unit) -> Unit)? = null
    /** 열셋째 과제 「다음」·「다른 곳」 — 방금 여쭌 곳(jigeum) 다음으로 찾은 곳. 없으면 거짓 */
    private fun daeumGot(jigeum: String, dap: (String, Boolean) -> Unit): Boolean {
        val h = namEunHagi ?: return false
        if (jigeum != namEunIreum || namEunGot.isEmpty()) return false
        val x = namEunGot.first()
        namEunGot = namEunGot.drop(1); namEunIreum = x.ireum
        Girok.namgi("got_daeum", mapOf("got" to x.ireum.take(20)))
        chajeunJeokgi(x)
        h(x, dap)
        return true
    }
    private val DAEUM_MAL = setOf("다음", "다음거", "다음것", "다음곳", "그다음", "다음은")

    private fun naseuGyeolgwaIeoseo(q: String, gagiMal: Boolean, dap: (String, Boolean) -> Unit, r: List<JeomMok>, tg: Talgeot?,
                                    j: Triple<String, Double, Double>, jusoB: String, w2: Jari, jariMal: String) {
        val jm = jariMatchugi(r, j.second, j.third, w2)
        Girok.namgi("malhagi_jeom", mapOf("dan" to "jangso", "su" to jm.size))
        val yy = YeojeongEngine.jigeum
        if (jm.isNotEmpty() && (tg == null || tg == Talgeot.GEOREUM)) {
            hubo = jm
            huboI = 0
            // 2.31.0 이미 가시는 곳이 있으면 바꾸는 것임을 분명히 말씀드림
            huboMutgi(dap, jariMal + (if (yy != null) "지금은 ${yy.mokjeok.ireum}${roTo(yy.mokjeok.ireum)} 가시는 중입니다. 목적지를 바꿔 " else ""))
        } else {
            // 2.7.0 묶음 b1 — 점지도가 없으면 위성 걷는 안내·차·지하철·버스로(아이폰 gagi — 2킬로미터가 넘으면 어떻게 가실지 여쭘)
            // 2.31.0 (이사장님 승인 2026-10-09) 목적지가 정해진 뒤에는 어떤 말이 들려도 "목적지를 변경하실 건가요?"라고 먼저 여쭘.
            //   목적지가 없을 때도 "가자"라는 말 없이 이름만 들렸으면 한 번 여쭘(아이폰과 같음)
            val jj = Jangso(j.first, jusoB, j.second, j.third)
            if (!(gagiMal || tg != null) || yy != null) mokjeokMutgi(jj, tg, jariMal, dap)
            else YeojeongMal.gagi(jj, tg, dap, jariMal)
        }
    }

    // MARK: 2.27.0 역 이름과 번호(아이폰 2.12.5·2.26.0과 같음)

    private val SU = mapOf("일" to "1", "이" to "2", "삼" to "3", "사" to "4", "오" to "5", "육" to "6", "륙" to "6", "칠" to "7", "팔" to "8", "구" to "9",
        "십" to "10", "십일" to "11", "십이" to "12", "십삼" to "13", "십사" to "14", "십오" to "15", "십육" to "16",
        "십칠" to "17", "십팔" to "18", "십구" to "19", "이십" to "20")
    private val BEON_RE = Regex("(?<![가-힣0-9])(이십|십[일이삼사오육륙칠팔구]?|[일이삼사오육륙칠팔구])\\s*번\\s*(?=출)")
    private val YEOK_RE = Regex("^(.+?)\\s*(지하철역|전철역|지하철|전철|역)\\s*(?:(\\d{1,2})\\s*번\\s*(?:출구|출입구)?)?$")
    private val CHULGU_RE = Regex("([0-9]{1,2})\\s*번\\s*(출구|출입구)")

    /** 한글로 적힌 번호를 숫자로 — "약수역 오 번출구" → "약수역 5번 출구"(번 뒤에 출구·출입구가 올 때만) */
    private val HOSU_RE = Regex("(?<![가-힣])([일이삼사오육칠팔구])\\s*호선")
    fun beonhoSutja(t: String): String = HOSU_RE.replace(BEON_RE.replace(t) { m -> SU[m.groupValues[1]]?.let { "${it}번 " } ?: m.value }) { m -> SU[m.groupValues[1]]?.let { "${it}호선" } ?: m.value }   // 열셋째 과제 「삼호선」은 3호선

    /** 2.27.0 도로명 주소나 지번 주소로 말씀하셨는가 — 동호로 7길 14, 동호로7길 14번지, 신당동 432-1(아이폰 jusoMalinga) */
    fun jusoMalinga(q: String): Boolean {
        val t = q.trim()
        return (Regex("[가-힣0-9]+(로|길)\\s*[0-9]+(\\s*(번?길|가길))?\\s*[0-9-]*\\s*(번지|호)?\\s*$").containsMatchIn(t) && Regex("[0-9]").containsMatchIn(t)) ||
            Regex("[가-힣]+(동|리|가)\\s*[0-9]+(-[0-9]+)?\\s*(번지)?\\s*$").containsMatchIn(t)
    }

    /** 주소를 부를 이름으로 — "서울 중구 동호로7길 14" → "동호로7길 14" */
    fun jusoIreum(juso: String): String {
        val t = juso.trim()
        return Regex("[가-힣0-9]+(로|길)[0-9가-힣]*\\s*[0-9-]+.*$").find(t)?.value ?: t
    }

    /** "약수역 5번 출구", "약수역 5번출구" → 5 */
    fun chulguBeon(t: String): Int? = CHULGU_RE.find(t)?.groupValues?.get(1)?.toIntOrNull()

    /** 역 이름을 바로잡음 — 역을 찾는 말이 아니면 null. "제기역 2번 출구" → "제기동역 2번 출구", "제기 전철역" → "제기동역" */
    private fun yeokBarojapgi(q: String, kkeut: (String?) -> Unit) {
        val tx = q.trim()
        val m = YEOK_RE.find(tx)
        if (m == null) { kkeut(null); return }
        val bon = m.groupValues[1].trim()
        val beon = m.groupValues[3]
        if (bon.isEmpty() || bon.length > 10) { kkeut(null); return }
        val ireum0 = bon.replace(" ", "")
        Tongsin.json("yeok.php", mapOf("a" to "chatgi", "q" to ireum0)) { o ->
            var ireum = ireum0
            val rows = o?.optJSONArray("rows")
            if (rows != null) {
                val nms = (0 until rows.length()).mapNotNull { rows.optJSONObject(it)?.optString("nm", "")?.takeIf { s -> s.isNotEmpty() } }
                (nms.firstOrNull { it == ireum0 } ?: nms.firstOrNull { it.startsWith(ireum0) })?.let { ireum = it }
            }
            val bakkum = ireum + "역" + (if (beon.isEmpty()) "" else " ${beon}번 출구")
            Girok.namgi("yeok_barojapgi", mapOf("jeon" to tx.take(30), "hu" to bakkum))
            kkeut(bakkum)
        }
    }

    /** 가까운 역 이름(받아쓰기에 미리 알려 줄 것) — 자리가 300미터 넘게 바뀌면 새로 받음 */
    private var gakkaunYeok: List<String> = emptyList()
    private var gakkaunYeokJari: Pair<Double, Double>? = null
    private fun gakkaunYeokGaengsin() {
        val w = Wichi.jigeum ?: return
        val j = gakkaunYeokJari
        if (j != null && Wichi.geori(j.first, j.second, w.lat, w.lon) < 300) return
        gakkaunYeokJari = Pair(w.lat, w.lon)
        val q = mapOf("a" to "gakkaun", "lat" to String.format(Locale.US, "%.6f", w.lat), "lon" to String.format(Locale.US, "%.6f", w.lon))
        Tongsin.json("yeok.php", q) { o ->
            val rows = o?.optJSONArray("rows") ?: return@json
            val l = ArrayList<String>()
            for (i in 0 until rows.length()) {
                val y = rows.optJSONObject(i)?.optString("yeok", "") ?: ""
                if (y.isNotEmpty() && !l.contains(y + "역")) l.add(y + "역")
            }
            gakkaunYeok = l.take(12)
        }
    }

    /** 명령을 들을 때 받아쓰기에 미리 알려 줄 말 */
    private fun doumMal(): List<String> {
        val l = ArrayList(gakkaunYeok)
        l.addAll(Jeulgyeo.mokrok.take(30).map { it.ireum })
        l.addAll(listOf("출구", "번 출구", "여기가 어디야", "길 위의 음악", "라디오 틀어 줘", "뉴스 들려줘", "집으로 가자"))
        // 2.502.0 (261207, 아이폰과 같음) 잘못 받아 적힌 말 — 「잠지도」, 「약속 삼 호선」
        l.addAll(listOf("점지도 따라 가자", "점지도로 가자", "음성 안내해", "이번 역은", "역에서 탔어", "1호선", "2호선", "3호선", "4호선", "5호선", "6호선", "7호선", "8호선", "9호선"))
        return l.take(80)
    }

    /** 점지도의 도착지·이름이 맞으면 따라 걷기, 출발지가 맞으면 거꾸로 걷기 — 맞는 정도와 가까운 차례로 셋까지 */
    private fun ireumMatchugi(r: List<JeomMok>, q: String, w: Jari): List<Hubo> {
        val qz = MalSajeon.ttuk(q)
        if (qz.length < 2) return emptyList()
        fun jeomsu(nm: String): Int {
            val nz = MalSajeon.ttuk(nm)
            if (nz.isEmpty()) return 0
            if (nz == qz) return 3
            if (nz.length >= 2 && (nz.contains(qz) || qz.contains(nz))) return 2
            return 0
        }
        val l = ArrayList<Triple<Hubo, Int, Double>>()
        for (m in r) {
            val eo = if (m.near >= 0) m.near else Wichi.geori(w.lat, w.lon, m.slat, m.slon)
            if (eo > 1000) continue
            val ap = max(jeomsu(m.to), if (MalSajeon.ttuk(m.title).contains(qz)) 2 else 0)
            val dw = jeomsu(m.from)
            if (ap >= 2 && ap >= dw) l.add(Triple(Hubo(m, false), ap, eo))
            else if (dw >= 2) l.add(Triple(Hubo(m, true), dw, eo))
        }
        return l.sortedWith(compareBy<Triple<Hubo, Int, Double>>({ -it.second }, { it.third })).take(3).map { it.first }
    }

    /** 끝이 그곳 80미터 안에 닿고 시작이 여기서 50미터 안인 점지도(아이폰 Jeomjido.matneunGil 과 같은 잣대) */
    private fun jariMatchugi(r: List<JeomMok>, la: Double, lo: Double, w: Jari): List<Hubo> {
        val l = ArrayList<Pair<Hubo, Double>>()
        for (m in r) {
            val eo = if (m.near >= 0) m.near else Wichi.geori(w.lat, w.lon, m.slat, m.slon)
            if (eo > 50) continue
            val ap = Wichi.geori(la, lo, m.elat, m.elon)
            val dw = Wichi.geori(la, lo, m.slat, m.slon)
            if (ap <= 80 && ap <= dw) l.add(Hubo(m, false) to ap)
            else if (dw <= 80) l.add(Hubo(m, true) to dw)
        }
        return l.sortedBy { it.second }.take(3).map { it.first }
    }

    /** "○○까지 점지도를 따라 걸을까요? 네 또는 아니오로 말씀해 주십시오." */
    private fun huboMutgi(dap: (String, Boolean) -> Unit, apMal: String) {
        val h = hubo.getOrNull(huboI) ?: return
        val m = h.mok
        val kkaji = (if (h.dw) m.from else m.to).ifEmpty { m.ireum }
        var mal = apMal + "$kkaji${kkajiTo(kkaji)} " + (if (h.dw) "되돌아가는 " else "") + "점지도를 따라 걸을까요?"
        val w = Wichi.jigeum
        if (w != null) {
            val sla = if (h.dw) m.elat else m.slat
            val slo = if (h.dw) m.elon else m.slon
            val d = if (sla != 0.0) Wichi.geori(w.lat, w.lon, sla, slo) else -1.0
            if (d >= 30) mal += " 시작점은 ${bangMal(w, sla, slo)}${Jeomjido.geoMal(d)}에 있습니다."
        }
        mal += " 네 또는 아니오로 말씀해 주십시오."
        if (huboI + 1 < hubo.size) mal += " 아니오라고 하시면 다음 길을 말씀드립니다."
        mutneunJung = true
        mureumTtae = System.currentTimeMillis()
        dap(mal, true)
    }

    /** 2.107.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」, 아이폰 2.142.0과 같음) 여정 계획을 짜서 여쭘 — 짜지 못하면 false */
    /** 2.503.0 (261208) 떠나는 곳을 말씀하신 길 — 그곳에서부터 여정을 짜 들려 드림. 바로 안내하지 않고 미리 듣기를 권함 */
    private fun gyehoekMiriJean(o: Jangso, d: Jangso, buMal: String, dap: (String, Boolean) -> Unit) {
        val l = GilGyehoek.jjagi(o.lat, o.lon, d)
        val cheot = l.firstOrNull()
        if (cheot == null) { dap("${o.ireum}에서 ${d.ireum}까지 가는 길을 짜지 못했습니다.", false); return }
        GilGyehoek.jeanHagi(l, Triple(o.ireum, o.lat, o.lon))
        GilGyehoek.junbiHagi(cheot) { c2 ->
            GilGyehoek.huboGochigi(c2)
            dap("${buMal}에서 떠나시는 길로 알아보았습니다. 떠나는 곳은 ${o.ireum}입니다. " + GilGyehoek.jeanMal(c2, true) +
                "지금 계신 곳에서 떠나는 길이 아니어서 바로 안내하지는 않습니다. 차례마다 자세히 들으시려면 미리 듣기라고 말씀해 주십시오." +
                (if (l.size > 1) " 다른 길을 원하시면 다른 길이라고 말씀해 주십시오." else "") +
                " ${o.ireum}에 닿으셔서 ${d.ireum} 가자고 하시면 그때부터 안내해 드립니다.", true)
        }
    }

    /** 2.503.0 「거제도에서 서울까지」 — (떠나는 곳, 가는 곳). 「여기서」는 null */
    /** 2.503.0 도시 이름만 말씀하시면 그 도시의 시청으로 찾음(아이폰과 같음) */
    fun sichungMal(s: String): String {
        val z = MalSajeon.ttuk(s)
        val si = setOf("서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종", "제주", "수원", "성남", "고양", "용인", "창원", "청주", "전주", "천안", "포항", "김해", "상주", "거제", "춘천", "원주", "강릉", "목포", "여수", "순천", "안동", "구미", "경주", "진주", "통영", "군산", "익산", "평택", "의정부", "파주", "김포", "안산", "안양", "부천", "화성", "남양주", "시흥", "광명", "충주", "제천", "공주", "아산", "서산", "논산", "정읍", "남원", "김천", "영주", "문경", "경산", "밀양", "양산", "사천", "속초", "삼척", "동해", "태백", "서귀포", "오산", "하남", "이천", "안성", "여주", "구리", "포천", "동두천", "양주", "의왕", "군포", "과천", "당진", "보령", "계룡", "나주", "광양", "김제", "영천")
        if (z in si) return z + "시청"
        if (z.endsWith("시") && z.dropLast(1) in si) return z + "청"
        return s
    }

    fun buteoTteokgi(s0: String, gilMureum: Boolean = true): Pair<String, String>? {
        var s = s0.trim()
        for (a in listOf("길눈아 ", "길눈 ", "하이 길눈 ")) if (s.startsWith(a)) s = s.removePrefix(a)
        for (b in listOf("가는 길 알려 줘", "가는 길 알려줘", "가는 길", "가자고", "가자", "가고 싶어", "갈래", "가려고 해", "가려면", "갈려면", "갈라면")) if (s.endsWith(b)) { s = s.removeSuffix(b).trim(); break }
        if (!gilMureum && !s.endsWith("까지")) return null   // 「집에서 가까운 약국」은 아님
        val k = s.indexOf("에서 ")
        if (k < 0) return null
        val bu = s.substring(0, k).trim()
        var mo = s.substring(k + 3).trim()
        for (p in listOf("까지는", "까지", "으로", "로")) if (mo.endsWith(p) && mo.length > p.length + 1) { mo = mo.removeSuffix(p).trim(); break }
        val bz = MalSajeon.ttuk(bu); val mz = MalSajeon.ttuk(mo)
        if (bz.length < 2 || mz.length < 2 || bz.length > 20 || mz.length > 20) return null
        if (bz in setOf("여기", "이곳", "지금", "지금자리", "현재위치", "내자리", "여기서")) return null
        if (listOf("어떻게", "뭐", "무엇", "어디").any { mz.startsWith(it) }) return null
        return Pair(bu, mo)
    }

    /** 2.504.0 (261212, 이사장님 말씀, 아이폰과 같음) 걷기 관문에서 3킬로미터가 넘는데 걸어서 가자고 하지 않으셨으면 지하철·버스 길을 짜서 여쭘 */
    fun meonGilGyehoek(j: Jangso, apMal: String): Boolean {
        return gyehoekJean(j, { t, m -> main.post { sedae += 1; dapHagi(sedae, t, m) } }, apMal)
    }

    /** 2.509.0 (261220, 이사장님 0시 38분 「대전 국립묘지 가자 이렇게 말해도 그 장소에 맞는 기차로, 고속버스로 … 내가 있는 곳에서 대전 현충원이 가까운 터미널로」) 아이폰과 같음 */
    private class TalgotJul(val jong: String, val chul: String, val chulI: String, val dochak: String, val dochakI: String, val km: Double)
    private fun talgotMutgi(j: Jangso, l: List<TalgotJul>, apMal: String, dap: (String, Boolean) -> Unit) {
        val im = mapOf("gicha" to "기차", "gosok" to "고속버스", "siwoe" to "시외버스", "hanggong" to "비행기")
        Girok.namgi("talgot_mutgi", mapOf("mok" to j.ireum, "su" to l.size))
        // 2.516.4 과제 15·16(이사장님 12-25, 아이폰과 같음) 새 목적지면 하던 여정(옛 목적지)은 끝내고, 보기에 자가용·택시를 넣음
        YeojeongEngine.jigeum?.let { yy -> if (Wichi.geori(yy.mokjeok.lat, yy.mokjeok.lon, j.lat, j.lon) > 300) { Girok.namgi("mok_bakkwim", mapOf("yet" to yy.mokjeok.ireum.take(20), "sae" to j.ireum.take(20))); YeojeongEngine.kkeut() } }
        talgotMok = j
        val gari = l.map { x -> "${im[x.jong] ?: ""}, ${x.chulI}에서 ${x.dochakI}까지. 내리신 뒤 " + (if (x.km < 1) "1킬로미터 안" else "약 ${Math.round(x.km)}킬로미터") } +
            listOf("자가용으로, ${j.ireum}까지 차 안 안내", "택시로, ${j.ireum}까지 차 안 안내")
        val p = YemaeDoumi.GoreugiPan("탈것", "${j.ireum}까지 무엇으로 가시겠습니까?",
            gari,
            false, { i ->
                hwalseong?.get()?.cheotHwamyeonEuro(null)
                if (i < l.size) talgotGoreum(j, l[i], { t, m -> nujeunDap(t, m) }, "") else talgotCha(j, i == l.size + 1)
            }, null)
        hwaginBiugi()
        YemaeDoumi.panYeolgi(p)
        dap(apMal + YemaeDoumi.panMal(p), true)
    }
    /** 2.516.4 과제 15 — 탈것 판에서 자가용·택시를 고르시거나 「차로」「차 탔어」「자가용으로」「운전해서」라고 하신 때: 그곳까지 바로 차 안 안내 */
    private var talgotMok: Jangso? = null
    private fun talgotCha(j: Jangso, taxi: Boolean) {
        YemaeDoumi.pan = null; talgotMok = null
        hwaginBiugi()
        Girok.namgi("talgot_cha", mapOf("mok" to j.ireum.take(20), "taxi" to taxi))
        if (taxi && AnnaeSeoljeong.deuraibingDoem) TaxiMiteo.sijak()
        nujeunDap("네, ${j.ireum}까지 ${if (taxi) "택시" else "자가용"} 안내를 합니다.", false)
        AnnaeEngine.chaTagi(j)
    }
    /** 2.516.4 과제 16(아이폰과 같음) — 가자는 말에 앞서 찾은 곳과 다른 이름이 들었는가(「대전 현충원까지 가자」) */
    fun saeIreumItda(z: String, got: String): Boolean {
        var n = z
        for (w in listOf("출발해", "출발", "가자", "가요", "갈게", "갈래", "안내해줘", "안내해", "안내하", "데려가줘", "데려가", "데려다줘", "데려다", "길알려줘", "길알려", "길좀알려줘", "길안내", "가줘", "가주세요",
                "그대로", "그리로", "거기로", "거기", "그곳으로", "그곳", "여기로", "이곳으로", "지금", "바로", "얼른", "빨리", "네", "예", "응", "그래", "좋아", "까지", "으로", "로")) n = n.replace(w, "")
        if (n.length < 2) return false
        val g = MalSajeon.ttuk(got)
        return !g.contains(n) && !n.contains(g)
    }
    fun charoMal(z: String): Boolean {
        if (listOf("기차", "열차", "고속버스", "시외버스", "버스", "지하철", "전철", "비행기", "배로", "여객선", "ktx", "케이티엑스", "srt").any { z.lowercase().contains(it) }) return false
        return listOf("차로", "차타", "차에타", "차에탔", "차탔", "자가용", "승용차", "내차", "운전", "드라이브", "차가지고", "차몰고", "택시").any { z.contains(it) }
    }
    private fun talgotGoreum(j: Jangso, x: TalgotJul, dap: (String, Boolean) -> Unit, ap: String) {
        Girok.namgi("talgot_gol", mapOf("jong" to x.jong, "chul" to x.chul, "dochak" to x.dochak))
        if (x.jong == "gicha") { gyehoekJean(j, dap, ap, false, "gicha"); return }
        val pj = PyoJul(when (x.jong) { "hanggong" -> "비행기표"; "siwoe" -> "시외버스표"; else -> "고속버스표" }, x.jong)
        pj.jjak = listOf(listOf(x.chul, x.chulI, x.dochak, x.dochakI))
        hwaginBiugi()
        pyoJul = pj
        pyoGoreun(0, false, ap, dap)
    }
    /** 45킬로미터 넘게 멀고 지금 타고 가는 중이 아닌가(제주는 바다 건너일 때) */
    private fun meonGotInga(h: Jangso): Boolean {
        val w = Wichi.jigeum ?: return false
        if (YeojeongEngine.sokdoChujeong != Talgeot.GEOREUM) return false
        if (GilGyehoek.jejuInga(h.lat, h.lon)) return !GilGyehoek.jejuInga(w.lat, w.lon)
        return Seom.chatgi(h) == null && !GilGyehoek.jejuInga(w.lat, w.lon) && Wichi.geori(w.lat, w.lon, h.lat, h.lon) > 45000
    }
    /** 찾은 곳을 적어 둠 — 주소가 없으면 자리로 주소를 받아 채움 */
    private fun chajeunJeokgi(h: Jangso) {
        pyoChajeun = h to System.currentTimeMillis()
        if (dosiIreum(h.juso) != null) return
        Chatgi.juso(h.lat, h.lon) { a -> if (a != null) main.post { val c = pyoChajeun; if (c != null && c.first.ireum == h.ireum) pyoChajeun = h.copy(juso = a) to c.second } }
    }
    /** 그곳에서 가까운 역·터미널로 — jong 이 비면 무엇으로 가실지, 탈것을 말씀하셨으면 그 탈것으로 바로(아이폰과 같음) */
    private fun talgotBaro(j: Jangso, jong: String, apMal: String, dap: (String, Boolean) -> Unit) {
        if (GilGyehoek.jejuInga(j.lat, j.lon)) {
            val l = listOf(Triple("hanggong", "비행기표", "비행기, 제주공항까지"), Triple("bae", "배편", "배, 제주항까지"))
            fun gara(i: Int, d: (String, Boolean) -> Unit) { hwaginBiugi(); pyoJul = PyoJul(l[i].second, l[i].first); pyoHuboChatgi("제주", false, "", d) }
            val i0 = l.indexOfFirst { it.first == jong }
            if (i0 >= 0) { gara(i0, dap); return }
            val p = YemaeDoumi.GoreugiPan("탈것", "${j.ireum}까지 무엇으로 가시겠습니까?", l.map { it.third }, false, { i ->
                hwalseong?.get()?.cheotHwamyeonEuro(null)
                gara(i) { t, m -> nujeunDap(t, m) }
            }, null)
            hwaginBiugi()
            YemaeDoumi.panYeolgi(p)
            dap(apMal + YemaeDoumi.panMal(p), true)
            return
        }
        val w = Wichi.jigeum ?: return
        Tongsin.json("talgot_gil.php", mapOf("la" to w.lat.toString(), "lo" to w.lon.toString(), "mla" to j.lat.toString(), "mlo" to j.lon.toString()), 18000) { o ->
            val l = ArrayList<TalgotJul>(); val a = o?.optJSONArray("rows")
            if (a != null) for (i in 0 until a.length()) { val x = a.optJSONObject(i) ?: continue; l.add(TalgotJul(x.optString("jong"), x.optString("chul"), x.optString("chulI"), x.optString("dochak"), x.optString("dochakI"), x.optDouble("km", 0.0))) }
            main.post {
                val x = l.firstOrNull { it.jong == jong }
                if (l.isEmpty()) { if (!gyehoekJean(j, dap, apMal, false)) dap("${j.ireum} 가는 길을 짜지 못했습니다.", false) }
                else if (x != null) talgotGoreum(j, x, dap, apMal)
                else talgotMutgi(j, l, apMal + (if (jong.isEmpty()) "" else "${j.ireum} 가까이 가는 ${PYO_IREUM[jong] ?: "그 차"}는 찾지 못했습니다. "), dap)
            }
        }
    }

    fun gyehoekJean(j: Jangso, dap: (String, Boolean) -> Unit, apMal: String, talBoda: Boolean = true, tal: String = ""): Boolean {
        val w = Wichi.jigeum ?: return false
        if (talBoda && Wichi.geori(w.lat, w.lon, j.lat, j.lon) > 45000 && Seom.chatgi(j) == null && !GilGyehoek.jejuInga(j.lat, j.lon) && !GilGyehoek.jejuInga(w.lat, w.lon)) {
            talgotBaro(j, "", apMal, dap)
            return true
        }
        val l0 = GilGyehoek.jjagi(w.lat, w.lon, j)
        val l = if (tal.isEmpty()) l0 else l0.sortedBy { g -> if (g.gugan.any { it.tal == tal }) 0 else 1 }
        val cheot = l.firstOrNull() ?: return false
        GilGyehoek.jeanHagi(l)
        hwaginBiugi()
        YeojeongMal.mureumBiugi()
        YeojeongEngine.jeonghagi(Mokjeok(j.ireum, j.lat, j.lon, j.juso))
        hwalseong?.get()?.cheotHwamyeonEuro(null)
        // 2차(261126 「1 진행하고」): 기차·배·비행기 차례는 협회 서버에서 오늘 실제 시각을 받아 채운 뒤 말함(6초 안)
        // 3차: 안전(날씨 예보·특보·재난문자)도 함께. 배가 모두 통제된 길이면 통제 없는 다른 길을 먼저 말씀드림
        val malhagi = { c2: Gyehoek, ap2: String ->
            GilGyehoek.huboGochigi(c2)
            Girok.namgi("gyehoek_sigak", mapOf("chaeum" to c2.gugan.count { it.sigak.isNotEmpty() }, "dochak" to (c2.dochakTtae != null), "anjeon" to c2.anjeon.isNotEmpty()))
            dap(ap2 + GilGyehoek.jeanMal(c2, true) + "이 길로 안내할까요?" + (if (l.size > 1) " 다른 길을 원하시면 다른 길이라고 말씀해 주십시오." else ""), true)
        }
        GilGyehoek.junbiHagi(cheot) { c2 ->
            GilGyehoek.huboGochigi(c2)
            val n = if (GilGyehoek.tongjeIna(c2)) GilGyehoek.tongjeDwiro() else null
            if (n != null) GilGyehoek.junbiHagi(n) { c3 -> malhagi(c3, apMal + "오늘 남은 배가 모두 운항이 통제되어, 배를 타지 않는 길을 먼저 말씀드립니다. ") }
            else malhagi(c2, apMal)
        }
        return true
    }

    /** 2.107.0 「이 길로 안내할까요?」의 대답 — 네·다른 길·배로·아니요. 받았으면 true */
    private fun gyehoekDap(t: String, z: String, ye: Boolean, ani: Boolean, dap: (String, Boolean) -> Unit): Boolean {
        val jjalbeun = z.length <= 10
        // 2.503.0 (261207 대전역, 아이폰과 같음) 「출발」, 「가자」, 「안내해」, 「그 길로」도 「네」로 받음
        val chulbal = !z.contains("다른") && !ani && z.length <= 10 && (z.contains("출발") || z in setOf("가자", "가자고", "가자니까", "그래가자", "그럼가자", "시작", "시작해", "가", "가요", "갑시다")
            || z.startsWith("안내해") || z.startsWith("그길로") || z.startsWith("이길로"))
        GilGyehoek.miriButeo?.let { mb ->
            if ((ye && !ani && jjalbeun) || chulbal) { dap("이 길은 ${mb.first}에서 떠나는 길이라 지금 자리에서는 안내를 시작하지 않습니다. 차례마다 들으시려면 미리 듣기라고 말씀해 주십시오.", true); return true }
        }
        if ((ye && !ani && jjalbeun) || chulbal) {
            val gu = GilGyehoek.hwakjeong() ?: return false
            dap("", false)
            gyehoekGuganSijak(gu, "네, 이 길로 안내합니다. ")
            return true
        }
        // 2.503.0 「어떻게 가」, 「가는 방법 알려 줘」 — 짜 둔 길을 다시 말씀드리고 그대로 여쭘
        val gq0 = GilGyehoek.gilMureum(t)
        val jj = GilGyehoek.jeanJung
        if (gq0 != null && MalSajeon.ttuk(gq0).length < 2 && jj != null) {
            dap(GilGyehoek.jeanMal(jj, false).replace("다른 길입니다. ", "") + "이 길로 안내할까요? 네 또는 출발이라고 말씀해 주십시오.", true)
            return true
        }
        if (z.contains("다른길") || z.contains("다른방법") || z.contains("다른거") || z.contains("다른코스")) {
            val g2 = GilGyehoek.dareunGil()
            if (g2 != null) GilGyehoek.junbiHagi(g2) { c2 -> GilGyehoek.huboGochigi(c2); dap(GilGyehoek.jeanMal(c2, false) + "이 길로 안내할까요?", true) }
            else {
                GilGyehoek.geuman("hubo_eopseum")
                YeojeongMal.bangsikDasiYeojjum()
                dap("더 짤 수 있는 길이 없습니다. ${Seoljeong.ho}, 걸어서, 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true)
            }
            return true
        }
        val talMal = listOf("비행기" to "bihaenggi", "배로" to "bae", "배타고" to "bae", "기차" to "gicha", "케이티엑스" to "gicha", "ktx" to "gicha")
        val tm = if (z.length <= 14) talMal.firstOrNull { z.lowercase().contains(it.first) } else null
        if (tm != null) {
            val g2 = GilGyehoek.talgeotGil(tm.second)
            if (g2 != null) GilGyehoek.junbiHagi(g2) { c2 -> GilGyehoek.huboGochigi(c2); dap(GilGyehoek.jeanMal(c2, false) + "이 길로 안내할까요?", true) }
            else dap("${GilGyehoek.talMal(tm.second)} 가는 길은 짜지 못했습니다. 이 길로 안내할까요? 다른 길을 원하시면 다른 길이라고 말씀해 주십시오.", true)
            return true
        }
        if (ani && jjalbeun) {
            GilGyehoek.geuman("ani")
            YeojeongMal.bangsikDasiYeojjum()
            dap("알겠습니다. ${Seoljeong.ho}, 걸어서, 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true)
            return true
        }
        return false
    }

    /** 2.107.0 여정 계획의 한 차례를 시작 — 그 차례의 탈것 안내를 그대로 씀. 비행기는 알리기만 함 */
    fun gyehoekGuganSijak(gu: Gugan, ap: String, sigakBadeum: Boolean = false) {
        // 2차: 기차·배·비행기 차례를 시작할 때는 지금부터 탈 수 있는 실제 편을 먼저 받아 덧붙임
        if (!sigakBadeum && gu.tal in setOf("gicha", "bae", "bihaenggi")) {
            GilGyehoek.sigakChatgi(gu, System.currentTimeMillis()) { r ->
                main.post { gyehoekGuganSijak(if (r != null) gu.copy(sigak = r.first) else gu, ap, true) }
            }
            return
        }
        main.post {
            val g = GilGyehoek.jigeum ?: return@post
            val mal = ap + GilGyehoek.guganMal(gu, g.i, g.gugan.size) + (if (gu.sigak.isNotEmpty()) gu.sigak + " " else "")
            val dap: (String, Boolean) -> Unit = { m, b -> main.post { sedae += 1; dapHagi(sedae, m, b) } }
            if (gu.tal == "bihaenggi") {
                AnnaeEngine.gyehoekSwim()
                dap(mal, false)
                return@post
            }
            val tg = when (gu.tal) {
                "georeum" -> Talgeot.GEOREUM; "jihacheol" -> Talgeot.JIHACHEOL; "beoseu" -> Talgeot.BEOSEU
                "gicha" -> Talgeot.GICHA; "bae" -> Talgeot.SEONBAK; else -> Talgeot.CHA
            }
            val sijak = { j: Jangso ->
                main.post {
                    if (tg == Talgeot.GICHA || tg == Talgeot.SEONBAK) {
                        AnnaeEngine.talgeotRoGagi(j, tg)
                        dap(mal + "${tg.ireum}에 타시면 안내를 이어 갑니다.", false)
                    } else {
                        if (tg == Talgeot.GEOREUM) AnnaeEngine.georeoMalTtae = System.currentTimeMillis()   // 2.504.0 여정 계획의 걷는 차례는 이미 정한 길 — 3킬로미터 관문에서 다시 여쭙지 않음
                        YeojeongMal.gagi(j, tg, dap, mal)
                    }
                }
                Unit
            }
            val jari = Jangso(gu.mok, "", gu.lat, gu.lon)
            if (gu.majimak) { sijak(jari); return@post }
            // 갈아타는 곳(역·공항·항구)은 이름으로 다시 찾아 바른 자리로 — 표에 적은 자리에서 3킬로미터 안의 것만
            Chatgi.jangso(gu.mok) { r ->
                val h = r?.firstOrNull { Wichi.geori(it.lat, it.lon, gu.lat, gu.lon) < 3000 }
                sijak(if (h != null) Jangso(gu.mok, h.juso, h.lat, h.lon) else jari)
            }
        }
    }

    private fun daeumHubo(dap: (String, Boolean) -> Unit) {
        huboI += 1
        if (huboI < hubo.size) {
            huboMutgi(dap, "다음은 ")
        } else {
            mureumChoGihwa()
            dap("알겠습니다.", false)
        }
    }

    /** 고른 점지도를 따라 걷기 시작하고 걷는 화면을 엶(JeomGilGoreugi 와 같음) */
    private fun geotgiSijak(h: Hubo) {
        val c = ctx ?: return
        Girok.namgi("malhagi_jeom", mapOf("dan" to "sijak", "dwit" to h.dw))
        JeomEngine.bulleoGeotgi(c, h.mok.id, h.dw)
        hwalseong?.get()?.cheotHwamyeonEuro(null)
    }

    /** 2.502.0 (261205, 이사장님 발안·승인 「1」, 아이폰과 같음) 사용법 동영상 — 「틀어 드릴까요?」라고 여쭌 편, 어느 기능인지 여쭌 때 */
    private var sayongDaegi: Gangjwa.Pyeon? = null
    private var sayongGoreum = false
    private var sayongTtae = 0L

    private fun sayongTeulgi(p: Gangjwa.Pyeon, dap: (String, Boolean) -> Unit) {
        Girok.namgi("sayong_teulgi", mapOf("v" to p.id))
        dap("${p.title} 동영상을 틀어 드립니다. 다 보시면 다음 편, 그만이라고 말씀하실 수 있습니다.", false)
        val c = ctx ?: return
        main.postDelayed({ Gangjwa.teulgi(c, p) }, 4000)
    }

    private fun mureumChoGihwa() {
        chulguDaean = null
        sayongDaegi = null   // 2.502.0
        sayongGoreum = false
        mokjeokDaegi = null
        jasehiDaegi = null   // 2.504.0
        kolDaegi = null
        mutneunJung = false
        hochingMutneun = false
        hubo = emptyList()
        huboI = 0
        gingeupMutneun = false
        neomgilDaegiTtae = 0L   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09)
        tanYeokTtae = 0L   // 2.73.0 (261024-A61)
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 긴급통화가 가족·지인께 닿지 않아 「자원봉사자와 현장영상해설사에게 요청할까요?」를 여쭘 —
     *  그 말을 여기서 하고(GinGeup 은 말하지 않음), 네·아니오 물음으로 걸어 둔 뒤(마지막 물음 하나, 2분) 다 말하면 마이크를 한 번 엶.
     *  전화 중·편집 중·화면이 가려졌거나 마이크 허락이 없으면 열지 않음(단추는 그대로, 아이폰 neomgilkkaMutgi 와 같음) */
    fun neomgilkkaMutgi(q: String) {
        main.post {
            hwaginBiugi()
            neomgilDaegiTtae = System.currentTimeMillis()
            Girok.namgi("malhagi_neomgilkka")
            val beon = neomgilDaegiTtae
            malHuHagi(q) {
                val c = ctx
                val a = hwalseong?.get()
                if (c != null && neomgilDaegiTtae == beon && sangtae == MalSangtae.SWIM &&
                    GinGeup.neomgilkka && GinGeup.sangtae == GinGeupSangtae.EOPSEUM &&
                    !pyeonjipJung && !JeonhwaGamsi.jeonhwaJung && MalDeutgi.heorakItda(c) &&
                    a != null && !a.isFinishing && a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                    dasiHanbeon = false
                    jadongYeolim = 1   // 저절로 연 마이크 — 딩동, 10초 기다리고 말씀이 없으면 조용히 닫음
                    yeolgi(true)
                }
            }
        }
    }

    // MARK: 긴급통화(2.6.0, 아이폰 gingeupJikjeop·gingeup 과 같음)

    /** 해설사·봉사자·명단의 이름이 바로 들리면 곧장 요청 — 하면 참.
     *  2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 이름과 별명으로 찾음(뒤에 붙은 님·씨·에게·한테·께·이·을·를은 떼고, 없으면 자모가 비슷한 이름),
     *  여러 분이 똑같이 맞으면 한 번 여쭘(아이폰과 같음) */
    private fun gingeupJikjeop(z: String, t: String, dap: (String, Boolean) -> Unit): Boolean {
        if (z.contains("해설")) {
            mureumChoGihwa()
            dap("", false)
            GinGeup.hwamyeonYeolgi()
            GinGeup.yocheong(GinGeupGalrae.HAESEOLSA)
            return true
        }
        if (z.contains("봉사")) {
            mureumChoGihwa()
            dap("", false)
            GinGeup.hwamyeonYeolgi()
            GinGeup.yocheong(GinGeupGalrae.HAEBONG)
            return true
        }
        val mat = Jiin.malChatgi(t)
        if (mat.size == 1) {
            val m = mat[0]
            mureumChoGihwa()
            dap("", false)
            GinGeup.hwamyeonYeolgi()
            GinGeup.yocheong(GinGeupGalrae.JIIN, m.saram, m.byeol)
            return true
        }
        if (mat.size > 1) {
            val m = mat[0]
            mureumChoGihwa()
            gingeupMutneun = true
            gingeupTtae = System.currentTimeMillis()
            val su = when (mat.size) { 2 -> "두"; 3 -> "세"; 4 -> "네"; else -> mat.size.toString() }
            val ireumdeul = mat.joinToString(", ") { "${it.saram.name} 님" }
            dap("${m.mal}${iGa(m.mal)} $su 분입니다. $ireumdeul 가운데 누구에게 요청할까요?", true)
            return true
        }
        return false
    }

    /** 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 받침 있으면 「이」, 없으면 「가」 */
    private fun iGa(w: String): String {
        val c = (w.lastOrNull()?.code ?: 0) - 0xAC00
        return if (c in 0 until 11172 && c % 28 != 0) "이" else "가"
    }

    /** 누구에게 요청할지 여쭘(명단을 먼저 받아 봄) */
    private fun gingeup(t: String, dap: (String, Boolean) -> Unit) {
        val z = MalSajeon.ttuk(t)
        val ieo: () -> Unit = {
            if (!gingeupJikjeop(z, t, dap)) {
                val l = Jiin.mokrok
                gingeupMutneun = true
                gingeupTtae = System.currentTimeMillis()
                if (z.contains("가족") || z.contains("지인")) {
                    if (l.isEmpty()) {
                        dap("가족·지인 명단이 비어 있습니다. 설정 탭의 가족·지인 명단에서 먼저 등록해 주십시오. 자원봉사자나 현장영상해설사에게 요청하시려면 말씀해 주십시오.", true)
                    } else {
                        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 열 분까지, 별명이 있으면 첫 별명을 함께(「홍길동 님, 큰딸」)
                        val mok = l.take(Jiin.HANDO_SU).joinToString(". ") { sa ->
                            val b = Jiin.byeol(sa.id).firstOrNull()
                            if (b != null) "${sa.name} 님, $b" else "${sa.name} 님"
                        }
                        dap("가족·지인 가운데 누구에게 요청할까요? $mok.", true)
                    }
                } else {
                    dap("$ho, 누구에게 요청할까요? 가족·지인이면 이름을, 아니면 자원봉사자나 현장영상해설사라고 말씀해 주십시오.", true)
                }
            }
        }
        if (Jiin.mokrok.isEmpty()) Jiin.bureogi { ieo() } else ieo()
    }

    /** 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 사진 읽어 주기로 받을 말 — 「찍어서 알려」, 「찍어 줘」, 「사진 찍어」, 「찍어서 읽어」(띄어쓰기를 뺀 말로 봄) */
    fun sajinMal(z: String): Boolean {
        if (z.contains("사진찍")) return true
        if (!z.contains("찍어")) return false
        return z.contains("찍어서알려") || z.contains("찍어서읽어") || z.contains("찍어서설명") || z.endsWith("찍어줘") || z.endsWith("찍어줄래") || z.contains("앞에있는거찍")
    }

    /** 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 걸리는 시간 물음 — 「얼마나 걸릴까」, 「얼마나 걸립니까」, 「시간이 얼마나」, 「몇 분 걸려」 */
    /** 2.516.18 곳 이름 없이 가까운 버스 정류장만 찾는 말인가(아이폰과 같음) */
    fun jeongryuMalMan(t: String): Boolean {
        var z = t.replace(" ", "")
        if (!(z.contains("정류장") || z.contains("정거장")) || listOf("고속", "터미널", "기차", "시외").any { z.contains(it) }) return false
        for (w in listOf("길눈아", "여기서", "이근처", "제일가까운", "가장가까운", "가까운", "가까이", "가장", "제일", "근처", "주변", "둘레", "내", "좀", "여기")) z = z.replace(w, "")
        for (sf in listOf("어디에있어", "어디있어", "어디야", "어디", "찾아줘", "찾아봐", "찾아", "알려줘", "알려", "있어", "은", "는", "이", "가")) if (z.endsWith(sf) && z.length > sf.length) { z = z.dropLast(sf.length); break }
        return z in listOf("버스정류장", "정류장", "버스정거장", "정거장", "버스타는곳")
    }

    /** 2.516.19 (할일장 대클 136번) 가실 쪽을 시계 방향으로 묻는 말 — 지하철 문·출구를 묻는 말은 뺌(아이폰과 같음) */
    fun siBanghyangMal(z: String): Boolean =
        z.length <= 14 && (z.contains("몇시방향") || z.contains("몇시쪽")) && listOf("문", "내려", "내리", "출구", "지하철", "열차").none { z.contains(it) }
    /** 2.516.19 (할일장 대클 81·164·269번) 곳 이름으로 찾던 짧은 일상말 — 말 전체가 이것뿐일 때만(아이폰과 같음) */
    fun ilsangMal(z: String): String? = when (z) {
        "고마워", "고마워요", "고맙습니다", "감사합니다", "감사해요", "고맙다", "길눈아고마워" -> "네, 언제든 불러 주십시오."
        "안녕", "안녕하세요", "안녕하십니까", "길눈아안녕" -> "네, 안녕하십니까. 가실 곳이나 궁금하신 것을 말씀해 주십시오."
        "사랑해", "사랑해요", "사랑합니다" -> "고맙습니다. 더 잘 도와드리겠습니다."
        "여기야", "나여기야" -> "지금 계신 곳을 알고 싶으시면 지금 어디야라고 말씀해 주십시오."
        "읽어", "읽어줘", "읽어봐", "읽어주세요", "보면", "봐", "봐줘", "봐봐", "보자" -> "카메라로 앞을 보시려면 눈 떠라고 말씀해 주십시오. 글을 읽으시려면 눈을 뜬 뒤 읽어 줘라고 하시면 됩니다."
        else -> null
    }

    /** 2.516.18 (할일장 대클 68) 말 길이 바꾸는 말 — 1 짧게 · 2 보통 · 3 자세히 */
    fun malGiliMalEseo(z: String): Int? {
        if (z.length > 16) return null
        if (listOf("짧게말해", "짧게말하기", "말짧게", "말을짧게", "짧게말씀", "간단명료하게말해", "짧게읽어").any { z.contains(it) }) return 1
        if (listOf("보통으로말해", "보통으로말하기", "말보통", "말길이보통", "보통으로읽어").any { z.contains(it) }) return 2
        if (listOf("자세히말하기", "길게말해", "말길게", "말길이자세히", "말을길게").any { z.contains(it) }) return 3
        return null
    }
    fun malGiliMal(v: Int): String = when (v) {
        1 -> "짧게 말합니다. 방향은 3시로처럼 방향만, 큰 눈은 3시 컵처럼 말합니다. 위험 경고는 그대로입니다."
        3 -> "자세히 말합니다. 큰 눈은 크기, 색, 재질, 사람의 옷차림과 표정까지 풍부하게 말합니다."
        else -> "보통으로 말합니다."
    }
    /** 말 길이를 바꾸면 점지도 경고 말 길이도 함께(아이폰과 같음). 점지도 경고만 따로 바꾸시려면 「점지도 경고 짧게」 */
    fun malGiliJeong(v: Int) {
        AnnaeSeoljeong.malGili = v
        JeomSeol.malGilyi = v - 1
    }

    /** 2.516.17 (할일장 대클 65·66, 아이폰과 같음) 두 역 사이 지하철 물음. 가자·안내해는 길 안내로 둠 */
    fun jihagilMul(z: String): Pair<String, String>? {
        val jiha = z.contains("지하철") || z.contains("전철")
        val mut = listOf("몇분", "얼마나걸", "시간이얼마", "몇정거장", "정거장몇", "갈아타", "환승", "몇역", "걸려", "걸리").any { z.contains(it) }
        if (!mut || !(jiha || z.contains("정거장") || z.contains("갈아타") || z.contains("환승"))) return null
        if (listOf("가자", "가줘", "안내해", "데려다", "고속버스", "시외버스", "기차", "ktx", "비행기", "여객선", "배편", "버스로", "택시", "차로", "걸어서").any { z.contains(it) }) return null
        val m = Regex("([가-힣0-9]+?)(역)?에서([가-힣0-9]+?)(역)?(까지|가려면|가는|으로|로)").find(z) ?: return null
        val ss = m.value
        var c = ss.substringBefore("에서")
        var d = ss.substringAfter("에서")
        for (x in listOf("까지", "가려면", "가는", "으로", "로")) if (d.endsWith(x)) { d = d.dropLast(x.length); break }
        for (w in listOf("지하철로", "지하철", "전철로", "전철", "길눈아", "길눈", "여기", "지금")) { c = c.replace(w, ""); d = d.replace(w, "") }
        if (c.isEmpty() || c == "역" || d.isEmpty() || c == d) return null
        return c to d
    }

    fun siganMal(z: String): Boolean =
        z.contains("얼마나걸") || z.contains("시간이얼마") || z.contains("시간얼마") || z.contains("몇분걸") || z.contains("몇시간걸")

    /** 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 「여기서 서울역까지 시간이 얼마나 걸릴까」 → 서울역. 떠나는 곳(여기서·지금·○○에서)은 뺌 */
    fun kkajiGot(t: String): String? {
        val i = t.indexOf("까지")
        if (i < 0) return null
        val ap = t.substring(0, i).split(',', '.').lastOrNull() ?: ""
        val bbae = setOf("여기서", "여기에서", "지금", "현재", "이곳에서", "내", "자리에서", "지금은", "길눈아", "길눈", "헤이", "하이", "어디", "언제", "몇", "시")
        val ws = ap.split(" ").filter { it.isNotBlank() && it !in bbae && !it.endsWith("에서") && !it.endsWith("서부터") }
        val q = ws.joinToString(" ").trim()
        return if (MalSajeon.ttuk(q).length >= 2) q else null
    }

    /** 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 그곳을 찾아 차로 걸리는 시간과 걸어서 걸리는 시간을 알리고, 안내할지 여쭘(묻기만 하셨을 때는 시작하지 않음) */
    fun kkajiSiganDap(q: String, t: String, dap: (String, Boolean) -> Unit) {
        val w = Wichi.jigeum
        Chatgi.jangso(q) { r ->
            val h = r?.firstOrNull()
            if (h == null) { main.post { motChatgiDap(t, q, true, dap) }; return@jangso }
            // 2.107.0 (261126, 아이폰 2.142.0과 같음) 30킬로미터 넘게 멀거나 바다 건너 섬이면 차·걸음 시간 대신 여정 계획(차례마다 걸리는 시간)으로
            if (w != null) {
                val dd = Wichi.geori(w.lat, w.lon, h.lat, h.lon)
                val sm = Seom.chatgi(h)
                val seomGa = sm != null && !Seom.anIn(sm, w)
                val jageun = GilGyehoek.jejuInga(h.lat, h.lon) && !GilGyehoek.jejuInga(w.lat, w.lon)
                if (dd > 30_000 || seomGa || jageun) {
                    main.post { if (!gyehoekJean(h, dap, "")) mokjeokMutgi(h, null, "", dap) }
                    return@jangso
                }
            }
            val mutgi = { ap: String -> main.post { mokjeokMutgi(h, null, ap, dap) }; Unit }
            if (w == null) { mutgi("아직 위치를 잡는 중이라 ${h.ireum}까지 걸리는 시간을 셈하지 못했습니다. "); return@jangso }
            val f = { v: Double -> String.format(java.util.Locale.US, "%.6f", v) }
            Tongsin.json("sigan.php", mapOf("la1" to f(w.lat), "lo1" to f(w.lon), "la2" to f(h.lat), "lo2" to f(h.lon))) { o ->
                if (o != null && o.optBoolean("ok", false) && o.has("sec") && o.has("meter")) {
                    val mt = o.optDouble("meter")
                    mutgi("여기서 ${h.ireum}까지 차로 ${Annae.geoMal(mt)}, 지금 길 상황으로 약 ${bunMal(o.optDouble("sec") / 60)} 걸립니다. 걸으시면 약 ${bunMal(mt / 67)}입니다. ")
                } else {
                    val d = Wichi.geori(w.lat, w.lon, h.lat, h.lon)
                    mutgi("여기서 ${h.ireum}까지 곧은 거리로 ${Annae.geoMal(d)}입니다. 걸으시면 약 ${bunMal(d * 1.3 / 67)} 걸립니다. 차로 걸리는 시간은 지금 받지 못했습니다. ")
                }
            }
        }
    }

    /** 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 분을 우리말로 — 12분, 1시간 5분 */
    fun bunMal(b0: Double): String {
        val bun = Math.max(1, Math.round(b0).toInt())
        return if (bun < 60) "${bun}분" else if (bun % 60 == 0) "${bun / 60}시간" else "${bun / 60}시간 ${bun % 60}분"
    }

    /** 찾는 곳을 못 찾았을 때의 대답 */
    private fun motChatgiDap(t: String, q: String, gagiMal: Boolean, dap: (String, Boolean) -> Unit) {
        Girok.namgi("mal_motaradeureum", mapOf("mal" to t.take(60)))   // 모르는 말은 기록해 두었다가 사전을 키움(아이폰과 같음)
        motAlHam = true   // 2.84.0 못 알아들은 말로는 카메라 눈을 끄지 않음
        // 2.31.0 (이사장님 승인) 곳 이름 같은 말("남산 산책로 B코스")을 못 찾으면 말벗으로 넘기지 않고 앞 낱말(남산)로 다시 찾아 여쭘(아이폰과 같음)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 가자고 하셨어도 늘 다시 찾음(말벗으로 넘기는 것만 가자는 말이 없을 때).
        //   다만 묻는 말(어때·알려 줘·어떻게·얼마·가격·예약·몇 시)이면 다시 찾지 않음(아이폰과 같음)
        // 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 앞에 붙은 동·읍·면·시·군 이름을 떼고 지금 계신 둘레에서 한 번 더 찾음
        //   (12-09 진주에서 「신안동」이 「신암동」으로 들려 「신암동 남부 경로당」을 못 찾고, 둘레의 「남부경로당」으로 모시지 못한 일)
        val dwi = haengjeongTteokgi(q)
        if (dwi != null) {
            Girok.namgi("haengjeong_tteim", mapOf("jeon" to q.take(30), "hu" to dwi.take(30)))
            Chatgi.jangso(dwi) { rs ->
                main.post {
                    val h = rs?.firstOrNull()
                    if (h != null) jariMalBatgi(h, "", dap, "$q${eul(q)} 찾지 못했습니다. 계신 둘레에서 찾은 ") { jm -> mokjeokMutgi(h, null, jm, dap) }
                    else motChatgiMal(q, dap)
                }
            }
            return
        }
        val nat = t.split(" ").filter { it.isNotBlank() }
        val ap = nat.firstOrNull() ?: ""
        if (jangsoGateunMal(t) && !mutneunMal(t) && nat.size >= 2 && ap.length >= 2) {
            Chatgi.jangso(ap) { rs ->
                val h = rs?.firstOrNull()
                if (h != null) main.post { jariMalBatgi(h, "", dap, "$q${eul(q)} 찾지 못했습니다. 비슷한 곳으로 ") { jm -> mokjeokMutgi(h, null, jm, dap) } }
                else dap("죄송합니다. $q${eul(q)} 찾지 못했습니다. 다른 이름으로 말씀해 주십시오. 지도에 없는 곳이면, 그곳에 서 계실 때 여기를 ○○으로 담아 줘라고 말씀하시면 그 이름으로 즐겨찾기에 담아 두고, 다음부터 그 이름으로 찾아 갑니다.", true)
            }
            return
        }
        if (gagiMal) {
            motChatgiMal(q, dap)   // 2.503.0 가시는 중이면 그곳으로 그대로 간다는 것과 바꾸는 법을 함께
        } else {
            // 2.17.0 명령도 곳 이름도 아니면 말벗(서버 인공지능)에게 물어 끝까지 대답함
            if (!GineungPan.kyeojim("malbeot")) { dap(GineungPan.kkeojinMal("malbeot"), false); return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면
            // 2.516.18 (이사장님 12-29 20시 20분 「그래」, 아이폰과 같음) 이어 듣는 동안 들린 말이 명령도 곳 이름도 아니면, 말벗과 이야기하던 중이 아닌 한 조용히 부름말 기다림으로
            if (ieoMal && !malbeotDaehwaJung) { Girok.namgi("yeop_mal_georeum", mapOf("geulja" to t.length)); dap("", false); return }
            malbeotMutgi(t) { d ->
                if (d != null) { malbeotTtae = System.currentTimeMillis(); malbeotIeo = !ilhaneunJung; dap(d, false) }   // 말벗과는 주고받기(261217)
                else if (malbeotSwim) { malbeotSwim = false; dap("지금은 말벗 서버가 쉬고 있어 그 물음에는 대답하지 못합니다. 길 안내와 다른 명령은 그대로 됩니다.", false) }
                else if (malbeotNeujeum) dap("지금은 대답이 늦습니다. 다시 물어 주십시오.", true)   // 2.105.0 6초가 지나면 기다리기를 끝냄
                else {
                    val now = System.currentTimeMillis()
                    motBeon = if (now - motTtae < 120000) motBeon + 1 else 1
                    motTtae = now
                    dap(if (motBeon < 2) "죄송합니다. 제가 잘 알아듣지 못했습니다. 다시 말씀해 주십시오."
                        else "죄송합니다. 이 말씀은 아직 배우지 못했습니다. 기록해 두었으니 다음 업그레이드에 넣겠습니다. 다시 말씀해 주십시오.", true)
                }
            }
        }
    }

    /** 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 못 찾았다는 말 — 가시는 곳이 있으면 그곳으로 그대로 간다는 것과 바꾸는 법을 함께
     *  (12-09 진주에서 다른 곳을 세 번 말씀하셨는데 「너랑한컷까지 가는 중입니다」만 되풀이한 일) */
    private fun motChatgiMal(q: String, dap: (String, Boolean) -> Unit) {
        val yy = YeojeongEngine.jigeum
        if (yy != null) dap("죄송합니다. $q${eul(q)} 찾지 못했습니다. 지금은 ${yy.mokjeok.ireum}${roTo(yy.mokjeok.ireum)} 가는 중입니다. 목적지를 바꾸시려면 가실 곳 이름을 다르게 말씀해 주십시오.", true)
        else dap("죄송합니다. $q${eul(q)} 찾지 못했습니다. 다른 이름으로 말씀해 주십시오. 지도에 없는 곳이면, 그곳에 서 계실 때 여기를 ○○으로 담아 줘라고 말씀하시면 그 이름으로 즐겨찾기에 담아 두고, 다음부터 그 이름으로 찾아 갑니다.", true)
    }

    /** 2.503.0 「신암동 남부 경로당」 → "남부 경로당" — 앞의 행정 이름(○○시·군·구·동·읍·면·리·도)을 뗌. 뗄 것이 없거나 남는 말이 두 자보다 짧으면 null(아이폰과 같음) */
    fun haengjeongTteokgi(q: String): String? {
        val nat = q.split(" ").filter { it.isNotBlank() }.toMutableList()
        var tteim = false
        val kkeut = setOf('시', '군', '구', '동', '읍', '면', '리', '도')
        while (nat.size >= 2) {
            val a = nat[0]
            if (a.length < 2 || a.length > 6 || a.last() !in kkeut || a.endsWith("역") || a[0].isDigit()) break   // 「10시」는 동네 이름이 아님
            nat.removeAt(0)
            tteim = true
        }
        val dwi = nat.joinToString(" ")
        return if (tteim && MalSajeon.ttuk(dwi).length >= 2) dwi else null
    }

    /** 2.17.0 말벗 — 명령이 아닌 질문은 협회 리눅스 서버의 인공지능(엑사원)에게. 지금 자리·가는 곳·앞의 대화 넉 마디를 함께 넘김 */
    /** 2.516.9 말벗에게 미리 묻기 — 곳 찾기와 함께 시작해 두고, 말벗으로 넘어오면 그 대답을 씀(15초 안, 같은 말일 때만) */
    private class MiriMalbeot(val t: String, val ttae: Long) { var doem = false; var o: org.json.JSONObject? = null; var gidarim: ((org.json.JSONObject?) -> Unit)? = null }
    private var miriMalbeot: MiriMalbeot? = null
    private fun malbeotMiri(t: String) {
        val m = MiriMalbeot(t, System.currentTimeMillis())
        miriMalbeot = m
        Girok.namgi("malbeot_miri")
        Tongsin.json("malbeot.php", malbeotQ(t), 7000) { o -> main.post { m.o = o; m.doem = true; m.gidarim?.invoke(o); m.gidarim = null } }
    }
    private fun malbeotQ(t: String): HashMap<String, String> {
        val q = HashMap<String, String>()
        q["mal"] = t
        if (AnnaeEngine.majimakGil.isNotEmpty()) q["juso"] = AnnaeEngine.majimakGil
        YeojeongEngine.jigeum?.let { q["mok"] = it.mokjeok.ireum }
        val ij = org.json.JSONArray()
        for (p in daehwaGirok.takeLast(4)) ij.put(org.json.JSONArray().put(p.first).put(p.second))
        q["ijeon"] = ij.toString()
        q["dev"] = Seoljeong.dev   // 2.503.0 (261209, 이사장님 승인 「1」) 말벗 제미나이 시험 — 시험 폰만 가르려고 폰 구별 번호(8자리)를 함께
        return q
    }
    private fun malbeotMutgi(t: String, kkeut: (String?) -> Unit) {
        val miri = miriMalbeot?.takeIf { it.t == t && System.currentTimeMillis() - it.ttae < 15000 }
        miriMalbeot = null
        if (miri != null) Girok.namgi("malbeot_miri_sseum")
        // 2.31.0 (이사장님 승인 2026-10-09 남산) 대답이 20초 넘게 걸리는 동안 아무 말이 없던 일 —
        //   3초가 지나도 대답이 없으면 "알아보는 중입니다"를 한 번, 10초가 넘으면 그만두고 다시 여쭘(아이폰과 같음)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「알아보는 중입니다」는 말씀을 마치신 때부터 셈(deureum 에서). 통신 기다림과 따로,
        //   부른 때부터 10초가 넘으면 꼭 그만두는 마감을 둠(아이폰과 같음)
        // 2.105.0 (261125, 이사장님 승인 「1」 「10초 이상은 나도 못기다려」, 아이폰 2.140.0과 같음) 마감을 10초에서 6초로 — 말씀을 마치신 때부터 셈
        val nameun = maxOf(1500L, 6000L - (System.currentTimeMillis() - deureunTtae))
        malbeotBeon += 1
        val beon = malbeotBeon
        malbeotGidarim = beon
        malbeotNeujeum = false
        main.postDelayed({
            if (malbeotGidarim == beon) {
                malbeotGidarim = 0
                malbeotNeujeum = true
                Girok.namgi("malbeot_mot", mapOf("magam" to true))
                kkeut(null)
            }
        }, nameun)
        val batgi: (org.json.JSONObject?) -> Unit = batgi@{ o ->
            if (malbeotGidarim != beon) return@batgi   // 마감이 이미 대답했거나, 전화로 거둔 물음
            malbeotGidarim = 0
            val d = malbeotSsitgi(o?.optString("dap", "") ?: "")
            if (o != null && o.optBoolean("ok", false) && d.isNotEmpty()) {
                daehwaGirok.add(Pair(t, d))
                if (daehwaGirok.size > 6) daehwaGirok.removeAt(0)
                Girok.namgi("malbeot", mapOf("cho" to o.optDouble("cho", 0.0), "miri" to (miri != null), "geulja" to d.length))
                // 2.516.9 (할일장 대클 3번) 긴 대답은 두 문장만 먼저 — 나머지는 「더 말해 줘」
                val (ap, dwi) = malbeotNanugi(d)
                malbeotNameun = if (dwi.isEmpty()) null else dwi to System.currentTimeMillis()
                kkeut(if (dwi.isEmpty()) d else "$ap 더 들으시려면 더 말해 줘라고 하십시오.")
            } else {
                // 2.503.0 (261207, 아이폰과 같음) 나스가 「말벗 서버가 쉼」을 바로 알려 주면 그대로 말씀드림
                malbeotSwim = o != null && !o.optBoolean("ok", false) && o.has("msg")
                Girok.namgi("malbeot_mot", mapOf("swim" to malbeotSwim))
                kkeut(null)
            }
        }
        if (miri != null) { if (miri.doem) batgi(miri.o) else miri.gidarim = batgi }
        else Tongsin.json("malbeot.php", malbeotQ(t), (nameun + 1000).toInt()) { o -> batgi(o) }
    }
    /** 2.516.9 (할일장 대클 6번) 즐겨찾기 이름 고칠지 여쭌 것 — (지금 이름, 바른 이름, 때) */
    private var ireumGochimDaegi: Triple<String, String, Long>? = null
    fun ireumGochimYeojjugi(jeon: String, sae: String) {
        ireumGochimDaegi = Triple(jeon, sae, System.currentTimeMillis())
        Girok.namgi("jeulgyeo_ireum_yeojjum", mapOf("jeon" to jeon.take(12), "hu" to sae.take(12)))
        main.postDelayed({
            val g = ireumGochimDaegi ?: return@postDelayed
            if (g.first != jeon) return@postDelayed
            ireumGochimDaegi = Triple(jeon, sae, System.currentTimeMillis())
            sedae += 1; dapHagi(sedae, "담아 두신 이름이 ${jeon}입니다. 바로 곁에 $sae${iGa(sae)} 있습니다. 이름을 $sae${Annae.ro(sae)} 고칠까요? 네 또는 아니요로 말씀해 주십시오.", true)
        }, 6000)
    }
    /** 2.516.9 말벗 대답 나머지(「더 말해 줘」 때) */
    private var malbeotNameun: Pair<String, Long>? = null
    /** 2.516.9 긴 대답(세 문장 넘고 90자 넘음)을 앞 두 문장과 나머지로 */
    fun malbeotNanugi(d: String): Pair<String, String> {
        val mun = d.replace(Regex("([.!?。])\\s+"), "$1\n").split("\n").map { it.trim() }.filter { it.isNotEmpty() }
        if (mun.size <= 2 || d.length <= 90) return d to ""
        return mun.take(2).joinToString(" ") to mun.drop(2).joinToString(" ")
    }

    /** 2.105.0 (아이폰 2.140.0과 같음) 말벗 대답의 ** # 같은 기호를 걷어 냄(소리로 「별표」를 읽지 않게) */
    private fun malbeotSsitgi(d: String): String =
        d.replace(Regex("[*#`_>|~\\[\\]]+"), "")
            .replace(Regex("(?m)^\\s*([-•]|\\d+\\.)\\s+"), "")
            .replace(Regex("\\s+"), " ").trim()

    /** 2.105.0 (261125, 이사장님 승인 「1」, 아이폰 2.140.0과 같음) 기다리던 대답을 버림 — 화면을 만지셨거나 새로 부르심. 늦게 온 대답은 다른 말을 끊지 않고 조용히 버려짐 */
    private fun gidarimBeorigi(iyu: String) {
        if (sangtae != MalSangtae.ARABONEUN) return
        sedae += 1
        araboGidarim = 0
        malbeotGidarim = 0
        bakkum(MalSangtae.SWIM)
        Girok.namgi("gidarim_beorim", mapOf("iyu" to iyu, "cho" to (System.currentTimeMillis() - deureunTtae) / 100 / 10.0))
    }

    /** 2.105.0 화면을 만지심(톡백 커서가 옮겨 감) — 말씀을 마치신 뒤 1.5초가 지나 만지셨으면 기다리던 대답을 버림 */
    fun manjimGeodugi() {
        main.post {
            if (sangtae == MalSangtae.ARABONEUN && System.currentTimeMillis() - deureunTtae > 1500) gidarimBeorigi("teochi")
        }
    }

    /** 몇 시 방향 — 방향을 모르면 빈 말 */
    private fun bangMal(w: Jari, la: Double, lo: Double): String {
        val b = Wichi.hapBang
        if (b < 0) return ""
        return "${Jeomjido.sigyeBanghyang(b, Jeomjido.bangwi(w.lat, w.lon, la, lo))}시 방향, "
    }

    // MARK: 탈것 말(아이폰 talgeotTteokgi) — "약수역 걸어서 가자" → "약수역 가자"

    private val TALGEOT_MAL = setOf("걸어서", "걸어", "도보로", "도보", "차로", "차", "택시로", "택시", "콜택시로",
        "지하철로", "지하철", "전철로", "전철", "버스로", "버스", "타고", "차타고", "대중교통으로")

    /** 2.516.4 과제 13·14 말 속의 길 고르기를 떼어 냄(아이폰 gilGoreumTteokgi 와 같음) */
    fun gilGoreumTteokgi(q: String): Pair<String, ChaMat.GilGoreum?> {
        var n = q
        var g: ChaMat.GilGoreum? = null
        Regex("((늘|항상|맨날|자주)\\s*(다니던|가던|다니는|가는)|다니던|늘\\s*가던|다니는)\\s*길(로|으로)").find(n)?.let { m ->
            n = n.removeRange(m.range); g = ChaMat.GilGoreum("다니던 길", null, true)
        }
        val gyw = "(거쳐서|거쳐|지나서|지나|경유해서|경유하여|경유|들러서|들렀다가)"
        Regex("([가-힣0-9A-Za-z ]{2,20}?)\\s*(을|를)?\\s*$gyw\\s*").find(n)?.let { m ->
            val jm = m.value.replace(Regex("\\s*(을|를)?\\s*$gyw\\s*$"), "").trim()
            if (jm.length >= 2) { n = n.removeRange(m.range); g = ChaMat.GilGoreum("$jm 거쳐서", jm, false) }
        }
        Regex("([가-힣]{0,8}(고속도로|대로|국도|순환로|강변북로|고가도로|자동차전용도로|간선도로))\\s*(로|으로|를\\s*타고|을\\s*타고|타고)\\s*").find(n)?.let { m ->
            val dr = m.value.replace(Regex("\\s*(로|으로|를\\s*타고|을\\s*타고|타고)\\s*$"), "")
            n = n.removeRange(m.range)
            if (g == null) g = ChaMat.GilGoreum(dr + "로", if (dr.endsWith("국도") || dr == "고속도로") null else dr, false, dr)
        }
        n = n.replace("  ", " ").trim()
        if (MalSajeon.ttuk(n).length < 2) return Pair(q, null)   // 남는 곳 이름이 없으면 길 이름이 곧 가실 곳
        return Pair(if (g == null) q else n, g)
    }
    private fun talgeotTteokgi(q: String): String =
        q.split(" ").filter { it.isNotEmpty() && !TALGEOT_MAL.contains(MalSajeon.ttuk(it)) }.joinToString(" ").trim()

    // MARK: 토씨

    private fun batchim(w: String): Pair<Boolean, Boolean> {
        val ch = w.lastOrNull() ?: return false to false
        val c = ch.code - 0xAC00
        if (c < 0 || c >= 11172) return false to false
        val j = c % 28
        return (j != 0) to (j == 8)
    }
    /** 으로·로 */
    fun roTo(w: String): String { val b = batchim(w); return if (b.first && !b.second) "으로" else "로" }

    /** 2.31.0 곳 이름으로 찾지 않을 한 마디(맞장구·망설임·대답) — 아이폰 MalHagi.geunyangMalDeul 과 같음 */
    private val GEUNYANG = setOf("그럼", "그럼요", "그래", "그래요", "그래그래", "그래서", "그러면", "그러니까", "그렇지", "그렇죠", "그렇구나",
        "응", "응응", "어", "어어", "음", "음음", "으음", "글쎄", "글쎄요",
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「됐어」「됐어요」는 뺌 — 맞장구가 아니라 아니오·그만으로 받음(「네, 말씀하십시오」라 하던 일, 아이폰과 같음)
        "좋아", "좋아요", "알았어", "알았어요", "알겠어", "알겠어요", "알겠습니다", "맞아", "맞아요", "오케이", "잠깐", "잠깐만",
        "뭐", "뭐야", "왜", "저기", "저기요", "있잖아", "여보세요", "나는그래", "아", "아아", "에", "야", "자", "참", "글쎄다", "그래서요",
        // 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 대답 말 — 곳 이름으로 찾지 않음(12-09 진주 「넵」, 「너」)
        "넵", "넹", "녜", "넵넵", "넹넹", "네엡", "예압", "웅", "웅웅", "엉", "너", "니", "넌")
    fun geunyangMal(z: String) = GEUNYANG.contains(z)

    // MARK: 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 네·아니오는 말 전체로만 — 아이폰 MalHagi.hwaginDap 과 같은 낱말, 같은 잣대

    /** 네로 받는 말(띄어쓰기를 뺀 꼴) */
    val YE_MAL = listOf("네", "예", "응", "그래", "그래요", "좋아", "좋아요", "맞아", "맞아요", "그렇게해", "그렇게해줘",
        "가자", "안내해", "안내해줘", "걸어줘", "전화해", "전화해줘", "부탁해", "오케이", "네네", "응응", "예예", "그럼요",
        // 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 「넵」을 네로 알아듣지 못하던 일(12-09 진주)
        "넵", "넹", "녜", "넵넵", "넹넹", "네엡", "예압", "웅", "웅웅", "엉")
    /** 아니오로 받는 말(띄어쓰기를 뺀 꼴) */
    val ANI_MAL = listOf("아니", "아니요", "아니오", "아뇨", "됐어", "안해", "싫어", "그만", "하지마")
    /** 대답 낱말 뒤에 붙어도 되는 끝 글자(두 자까지) — 「네요」「아니야」는 받고 「응급실」「예술」「네거리」는 받지 않음 */
    private val KKORI_GEULJA = setOf('요', '네', '예', '응', '죠', '지', '야', '어', '에', '해', '줘', '다', '니', '세', '용', '여')

    /** 한 마디가 네인가 아니오인가 — 말 전체가 대답 낱말이거나, 대답 낱말 뒤에 끝 글자 두 자까지, 또는 대답 낱말 둘(네 좋아요) */
    /** 빌드 12 (이사장님 12-24 15시 34분 승인, 부산 E06D 신고, 아이폰과 같음) 「목적지 ○○」「○○ 출발(한다)」「○○로 출발」→「○○로 가자」 */
    fun gilMalDadeum(t: String): String {
        var m = t.trim(' ', '.', '?', '!')
        if (m.startsWith("목적지")) {
            val n = m.drop(3).trim(' ', '는', '은', ':')
            val mak = listOf("바꿔", "변경", "어디", "취소", "지워", "알려", "뭐", "말해")
            return if (n.length >= 2 && mak.none { n.contains(it) }) n + "로 가자" else t
        }
        for (k in listOf("으로 출발합니다", "로 출발합니다", "으로 출발한다", "로 출발한다", "으로 출발해", "로 출발해", "으로 출발", "로 출발", " 출발합니다", " 출발한다", " 출발해", " 출발")) {
            if (m.endsWith(k)) {
                m = m.dropLast(k.length).trim()
                return if (m.length >= 2 && m !in listOf("지금", "이제", "그럼", "다시", "빨리")) m + "로 가자" else t
            }
        }
        return t
    }
    /** 빌드 12 곳을 찾은 바로 뒤 「출발」「가자」「안내해」「데려가」「길 알려 줘」 */
    fun gajaMal(z: String): Boolean = z.length <= 12 && listOf("출발", "가자", "가요", "갈게", "갈래", "안내해", "안내하", "데려가", "데려다", "길알려", "길좀알려", "길안내", "가줘", "가주세요").any { z.contains(it) }
    /** 빌드 12 「예 알려 주세요」처럼 예로 시작하는 대답 */
    fun yeSijak(z: String): Boolean = z.length <= 14 && listOf("예", "네", "응", "그래", "좋아").any { z.startsWith(it) } && listOf("아니", "싫", "됐어", "괜찮").none { z.contains(it) }

    fun hwaginDap1(z0: String): HwaginDap? {
        val z = MalSajeon.ttuk(z0)
        if (z.isEmpty()) return null
        if (z in ANI_MAL) return HwaginDap.ANI
        if (z in YE_MAL) return HwaginDap.YE
        for ((l, d) in listOf(ANI_MAL to HwaginDap.ANI, YE_MAL to HwaginDap.YE)) {
            for (w in l.sortedByDescending { it.length }) {
                if (!z.startsWith(w)) continue
                val kkori = z.substring(w.length)
                if (kkori.length <= 2 && kkori.all { it in KKORI_GEULJA }) return d
                if (kkori in l || (d == HwaginDap.YE && kkori in setOf("알겠어", "알겠어요", "알겠습니다", "알았어", "알았어요"))) return d
            }
        }
        return null
    }

    /** 알아들은 말(맨 앞의 것)이 네인가 아니오인가 — 다른 후보 말로는 셈하지 않음 */
    fun hwaginDap(alts: List<String>): HwaginDap? = alts.firstOrNull()?.let { hwaginDap1(it) }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 배차되었다는 대답인가 — 「배차됐어」「배차 됐어」「배차되었어」(알아들은 말 가운데 하나라도, 아이폰과 같음) */
    fun baechaDapMal(alts: List<String>) = alts.any { a ->
        val z = MalSajeon.ttuk(a)
        z.length <= 12 && (z.contains("배차됐") || z.contains("배차되었") || z.contains("배차돼"))
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 콜을 취소했다는 말 — "콜 취소", "콜 취소했어", "택시 취소", "복지콜 취소했어" */
    /** 2.82.0 건널목·계단을 묻는 말이면 그 갈래("건널목"·"계단") */
    fun guganMuneun(z: String): String? {
        // 일정을 묻는 중이거나 일정·길 고르기 말이면 받지 않음(「내일 계단 청소 일정 있어」, 「계단 없는 길로 안내해 줘」)
        if (Iljeong.mureumItda || listOf("일정", "약속", "스케줄", "캘린더", "달력", "가자", "안내", "길로").any { z.contains(it) }) return null
        val gal = when { z.contains("횡단보도") || z.contains("건널목") -> "건널목"; z.contains("계단") -> "계단"; else -> return null }
        val mut = listOf("어디", "있", "몇", "말", "얘기", "애기", "알려", "왜", "안해", "언제", "나와", "남았", "멀어", "가까", "없").any { z.contains(it) }
        return if ((mut || z.length <= 6) && z.length <= 30) gal else null
    }

    fun kolChwisoMal(z: String) = (z.contains("콜") || z.contains("택시")) && z.contains("취소") && z.length <= 12

    /** 2.106.0 (261126, 아이폰 2.141.0과 같음) 판 번호를 묻는 말 */
    /** 2.107.0 (261126) 이번 판이 언제 나왔느냐는 말 — 판·버전이 들었거나 바로 앞에 판을 말씀드렸을 때만 */
    fun panNalMal(z: String, apDap: String): Boolean {
        if (z.length > 16) return false
        val eonje = listOf("언제나왔", "언제나온", "언제만들", "언제새로", "언제바뀌").any { z.contains(it) }
        if (!eonje) return false
        return z.contains("버전") || z.contains("판") || z.contains("길눈") || apDap.startsWith("지금 쓰시는 길눈은")
    }

    /** 2.107.0 짓기 번호(261126-A97)에서 나온 날(2026년 11월 26일) */
    fun bildNal(b: String): String {
        val d = b.take(6)
        if (d.length != 6 || !d.all { it.isDigit() }) return "최근"
        return "20${d.substring(0, 2)}년 ${d.substring(2, 4).toInt()}월 ${d.substring(4, 6).toInt()}일"
    }

    /** 2.107.0 (261126) 길눈 안내에 대한 소감·칭찬 — 고마워·됐어는 그만하자는 말로 따로 다룸 */
    fun sogamMal(z: String): Boolean {
        if (z.length > 20 || z.contains("건의")) return false
        if (listOf("잘안내", "안내잘", "안내를잘", "길잘찾", "잘데려").any { z.contains(it) }) return true
        val k = listOf("잘했어", "잘했다", "잘했네", "잘했어요", "수고했어", "수고했다", "수고했어요", "수고많았어", "잘하네", "잘한다", "최고야", "훌륭해", "멋지다", "멋져")
        return k.any { z == it || z == "길눈아$it" || z == "길눈$it" }
    }

    fun panMal(z: String): Boolean = z.length <= 16 && (z.contains("버전") || z.contains("몇판") || z.contains("판번호") || z.contains("몇번째판"))

    /** 2.106.0 (261126, 아이폰 2.141.0과 같음) 지금 떠나지 않으신다는 말(이따가·조금 후에·나중에 + 가자·갈게) */
    fun najungMal(z: String): Boolean {
        if (z.length > 16) return false
        val ttae = listOf("이따가", "이따", "조금후에", "조금후", "조금있다가", "조금있다", "좀있다가", "좀있다", "좀이따", "나중에", "잠시후에", "잠시후", "있다가", "이따가요")
        val ga = setOf("가자", "갈게", "갈께", "갈래", "가요", "갈거야", "갈께요", "갈게요", "가께", "가")
        for (a in ttae) if (z.startsWith(a)) { val r = z.removePrefix(a); if (r.isEmpty() || r in ga) return true }
        return false
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 묻는 말인가 — 곳 이름으로 다시 찾지 않음 */
    fun mutneunMal(t: String): Boolean {
        val z = MalSajeon.ttuk(t)
        return listOf("어때", "알려줘", "어떻게", "얼마", "가격", "예약", "몇시").any { z.contains(it) }
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 아직 살아 있는 네·아니오 물음 가운데 마지막에 여쭌 것 —
     *  jeom 점지도로 걸을까요(1분), hubo 점지도 따라 걸을까요(1분), chulgu 가까운 다른 출구(2분), mokjeok 목적지 확인(2분), kol 콜 걸기(2분), eumak 비슷한 곡(2분) */
    private fun majimakMureum(now: Long): String? = mureumMokrok(now).maxByOrNull { it.second }?.first

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 아직 살아 있는 물음들과 여쭌 때 */
    private fun mureumMokrok(now: Long): List<Pair<String, Long>> {
        val l = ArrayList<Pair<String, Long>>()
        val jt = YeojeongMal.jeomMureumTtae()
        if (jt > 0 && now - jt < 60000) l.add("jeom" to jt)
        val ct = YeojeongMal.chaMureumTtae()   // 2.53.0 (261016-A41, 이사장님 승인 2026-10-16 「2」) 「차를 요청할까요」·「어디에 전화할까요」
        if (ct > 0 && now - ct < 120000) l.add("cha" to ct)
        if (mutneunJung && huboI < hubo.size && now - mureumTtae < 60000) l.add("hubo" to mureumTtae)
        if (chulguDaean != null && now - chulguDaeanTtae < 120000) l.add("chulgu" to chulguDaeanTtae)
        if (mokjeokDaegi != null && now - mokjeokDaegiTtae < 120000) l.add("mokjeok" to mokjeokDaegiTtae)
        jasehiDaegi?.let { if (now - it.ttae < 120000) l.add("jasehi" to it.ttae) }   // 2.504.0
        if (kolDaegi != null && now - kolDaegiTtae < 120000) l.add("kol" to kolDaegiTtae)
        if (neomgilDaegiTtae > 0L && now - neomgilDaegiTtae < 120000) l.add("neomgil" to neomgilDaegiTtae)   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09)
        if (tanYeokTtae > 0L && now - tanYeokTtae < 120000) l.add("tanyeok" to tanYeokTtae)   // 2.73.0 (261024-A61) 타신 역을 여쭌 뒤에는 묵은 네·아니오 물음에 대답이 가지 않게
        if (Bangsong.biseutQ != null && now - Bangsong.biseutTtae < 120000) l.add("eumak" to Bangsong.biseutTtae)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 차 부르기의 물음도 함께 견줌 — kol_daeum 다음 수단에 걸까요(10분), kol_meil 복지카드 메일(5분)
        val cd = ChaBureugi.daeumMureumSigak(now)
        if (cd > 0L) l.add("kol_daeum" to cd)
        val cm = ChaBureugi.meilMureumSigak(now)
        if (cm > 0L) l.add("kol_meil" to cm)
        return l
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 살아 있는 물음 가운데 마지막에 여쭌 때(없으면 0) — 차 부르기의 배차되었습니까가
     *  이보다 뒤에 여쭌 것일 때만 대답으로 씀(아이폰 majimakMureumTtae 와 같은 뜻) */
    fun majimakMureumSigakBoda(): Long = mureumMokrok(System.currentTimeMillis()).maxOfOrNull { it.second } ?: 0L

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 차 부르기가 자기 물음이 마지막에 여쭌 것인지 볼 때 씀 */
    fun majimakMureumBoda(): String? = majimakMureum(System.currentTimeMillis())

    /** 2.31.0 목적지를 바꾸자는 말("변경", "목적지 변경", "목적지 바꿔") */
    fun byeongyeongMal(z: String): Boolean {
        if (z in setOf("변경", "변경해", "변경해줘", "바꿔", "바꿔줘", "바꾸자", "목적지", "목적지변경", "목적지바꿔", "목적지바꿔줘", "목적지바꾸자", "목적지변경해줘",
                "목적지를변경", "목적지를바꿔", "목적지를바꿔줘", "목적지를변경해줘", "가는곳바꿔", "가는곳변경", "다른곳으로바꿔", "다른데로바꿔")) return true
        return z.length <= 10 && (z.startsWith("목적지") || z.startsWith("가는곳")) && (z.contains("변경") || z.contains("바꿔") || z.contains("바꾸"))
    }

    /** 2.31.0 곳 이름 같은 말인가 */
    fun jangsoGateunMal(t: String) = listOf("코스", "입구", "산책로", "공원", "출구", "정류장", "광장", "시장", "병원", "센터", "둘레길", "주차장", "매표소").any { t.contains(it) }

    /** 2.31.0 부르는 말인가 — 전화·불러·걸어·연결·호출·콜 해 */
    /** 2.71.0 (261021-A59, 이사장님 승인 2026-10-21 「그래」, 아이폰 2.103.0과 같음) 「○○에 전화할까요?」를 여쭌 때만 — 말끝이 네·예·응(아니가 없을 때), 다시 거는 말, 「통화」면 네로 받음 */
    /** 2.516.4 과제 11 — 비상을 알리는 말인가(비상구·비상계단처럼 곳 이름은 뺌) */
    fun bisangMal(z0: String): Boolean {
        // 2.516.18 (이사장님 12-30 20시 36분) 119·구급차를 부르는 말, 「119」만 하신 말도 비상. 비상벨·응급실은 곳을 찾는 말이라 빼고 봄
        val b = ilIlGu(z0)
        if (geupMal(z0) || b.trimEnd('요', '야') == "119") return true
        if (GEUP_MALA.containsMatchIn(b) || Regex("영어|일본어|중국어|번역|통역").containsMatchIn(b)) return false
        if (listOf("비상구", "비상계단", "비상등", "비상문", "비상깜빡이", "비상금", "비상약", "응급처치").any { z0.contains(it) }) return false
        val z = z0.replace("안전비상벨", "").replace("비상벨", "").replace("응급실", "")
        return listOf("비상", "위급", "응급", "위험해", "살려줘", "살려주세요", "사람살려", "다쳤어", "쓰러졌").any { z.contains(it) }
    }
    // 2.516.18 둘째 과제 「그만」 (이사장님 12-30 22시 31분 「1번으로해야지」·23시 21분 「1」, 아이폰과 같음)
    //   「그만」은 하던 말과 여쭙던 것만 거두고 길 안내는 계속, 안내를 마치는 말은 「안내 끝」. 앞에 다른 말이 붙은 「라디오 그만」·「콜 취소」는 그 기능이 받음
    private val GEUMAN_GYU = Regex("^(아|야|이제|좀|잠깐|됐어|제발)?(그만|그만해|그만해줘|그만하자|그만말해|그만둬|취소|취소해|취소해줘|멈춰|멈춰줘|멈춰봐|조용히해|조용히|조용히좀해|조용히해줘|말그만|말그만해|말멈춰)(요|주세요)?\$")
    private val KKEUT_GYU = Regex("^(길|차안|지금|이제|결론)?(안내|길안내|여정|목적지)(를|을|좀|은)?(끝|끝내|끝내줘|끝내자|종료|종료해|종료해줘|종료할게요|그만|그만해|그만해줘|취소|취소해|취소해줘|멈춰|멈춰줘|마쳐|마쳐줘|꺼|꺼줘)(요|주세요)?\$|^(종료|종료해|종료해줘|종료할게요|끝내|끝내줘|끝낼게)(요|주세요)?\$|^(이제)?(그만가자|그만가|그만갈래|안갈래|가지말자)\$")
    fun geumanMan(z: String) = GEUMAN_GYU.containsMatchIn(z)
    fun kkeutMal(z: String) = KKEUT_GYU.containsMatchIn(z)
    /** 지금 길을 안내하는 중인가(어떻게 가실지 여쭙기만 한 것은 아님) */
    val gilAnnaeJung: Boolean get() {
        val y = YeojeongEngine.jigeum
        if (y != null && y.danggye != Danggye.DOCHAK && y.danggye != Danggye.EOTTEOKE) return true
        return JeomEngine.muleum != null || JeomEngine.bulleoneun || JeomEngine.georeoJung || JeomEngine.tagoGaneunJung || DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE || MalgilEngine.geotneun || MunIkkeulgi.ikkeuneunJung
    }
    private var gyesokTtae = 0L
    /** 안내하는 중이면 「길 안내는 계속합니다」 — 마치는 법은 10분에 한 번만 */
    private fun gyesokMal(): String {
        if (!gilAnnaeJung) return ""
        val gin = System.currentTimeMillis() - gyesokTtae > 600000L
        if (gin) gyesokTtae = System.currentTimeMillis()
        return "길 안내는 계속합니다." + (if (gin) " 마치시려면 안내 끝이라고 말씀하십시오." else "")
    }

    private var bisangDaegi = 0L
    private fun bisangMutgi(t: String, dap: (String, Boolean) -> Unit) {
        hwaginBiugi()
        bisangDaegi = System.currentTimeMillis()
        Girok.namgi("bisang_mureum", mapOf("mal" to t.take(20)))
        dap("119에 전화할까요? 네라고 하시면 119 전화 화면을 바로 엽니다. 가족이나 해설사를 부르시려면 도와줘라고 말씀해 주십시오.", true)
    }
    private fun ilIlGu(z: String) = z.replace("일일구", "119").replace("백십구", "119")
    /** 2.516.18 다른 물음에 걸려 있어도 받을 급한 말 — 119·구급차를 부르는 말과 살려 줘. 버스 119번처럼 번호로 쓰신 말은 뺌(아이폰과 같음) */
    private val GEUP_MALA = Regex("(부르|불러주|전화하|전화걸|걸|신고하|연결하|호출하|보내)지(마|말|않)|안(불러|걸어|보내)|(119|구급차|앰뷸런스|소방차)(는|은|가|이|에|도)?(전화는|전화)?필요(는|가)?없|(전화|신고|연결|호출)안(해|하)")
    private val GEUP_DARUN = Regex("119(번지|번|동|호|층|길|버스|노선|정류|미터|킬로|안전|센터|소방|구조대)|전화번호|영어|일본어|중국어|러시아|스페인|프랑스|독일|베트남|번역|통역|뭐라고|노래|동요|불렀|해줬|불러줬")
    private val GEUP_YOCHEONG = Regex("119(에|에다|로|를|을|좀|한테|에게|구급차|구급대|정말로|빨리|얼른|당장|제발|지금|바로)*(불러|부르|전화(해|좀|걸|부탁)|걸어|걸자|연결(해|좀)|호출(해|좀)|신고(해|좀)|도와)")
    private val GEUP_CHA = Regex("(구급차|앰뷸런스|앰블런스|엠뷸런스|응급차|소방차)(를|을|좀|빨리|얼른|당장|제발|지금|바로)*(불러|부르|호출(해|좀)|보내|와줘|필요(해|합|하))")
    fun geupMal(z0: String): Boolean {
        val z = ilIlGu(z0)
        if (z.length > 40 || GEUP_MALA.containsMatchIn(z) || GEUP_DARUN.containsMatchIn(z)) return false
        if (z.length <= 20 && listOf("살려줘", "살려주세요", "사람살려").any { z.contains(it) }) return true
        return GEUP_YOCHEONG.containsMatchIn(z) || GEUP_CHA.containsMatchIn(z)
    }
    /** 「119에 전화할까요?」의 대답 — 네면 참, 아니오면 거짓, 다른 말이면 null */
    fun bisangDap(z0: String): Boolean? {
        val z = ilIlGu(z0)
        if (GEUP_MALA.containsMatchIn(z)) return false
        if (geupMal(z)) return true
        when (hwaginDap1(z)) { HwaginDap.YE -> return true; HwaginDap.ANI -> return false; else -> {} }
        if (listOf("아니", "취소", "그만", "지마", "됐어", "괜찮").any { z.contains(it) }) return false
        if (z.length <= 8 && !z.contains("모르") && listOf("네", "예", "응", "넵").any { z.endsWith(it) }) return true
        return if (z in setOf("불러", "불러줘", "불러주세요", "전화해", "전화해줘", "전화해주세요", "걸어", "걸어줘", "걸어주세요", "빨리", "얼른", "빨리불러줘", "빨리걸어줘", "빨리전화해줘", "통화")) true else null
    }

    fun kolHwaginNe(alts: List<String>): Boolean {
        val a = alts.firstOrNull() ?: return false
        val z = MalSajeon.ttuk(a)
        if (z.isEmpty() || z.length > 20 || z.contains("아니") || z.contains("취소") || z.contains("하지마") || z.contains("말고")) return false
        if (listOf("네", "예", "응", "네네", "예예", "네요", "예요", "넵", "넹").any { z.endsWith(it) }) return true   // 2.503.0 넵·넹
        if (z.contains("통화")) return true
        return kolBureumMal(listOf(a))
    }

    fun kolBureumMal(alts: List<String>) = alts.any { a ->
        val z = MalSajeon.ttuk(a)
        listOf("전화", "불러", "부르", "걸어", "걸자", "걸까", "연결", "호출", "콜해", "콜좀", "콜불", "잡아", "요청").any { z.contains(it) }
    }

    /** 2.505.0 (261210, 이사장님 승인 「1」, 아이폰 huboAnnae 와 같음)
     *  「네, ○○는 9시 방향, 직선 1.2킬로미터. 차로 약 1.8킬로미터, ○○로를 거쳐 약 6분. 근처에 ○○주민센터가 있습니다. 」
     *  말씀하신 구·군(q)이 실제 주소와 다르면 먼저 바로잡음. 차 길·랜드마크는 4초 안에 받은 것만(못 받으면 방향·거리만). kkeut 는 메인에서 */
    private var chatgeunSedae = 0
    /** 2.504.0 (261210-A108, 이사장님 승인 「1」, 아이폰 huboAnnae 와 같음) 두 단계 대답 — 음성으로 길게 말하면 듣기 힘듦.
     *  첫 대답: 「네, 서울맹학교는 9시 방향 약 4킬로미터에 있습니다. (점지도가 있습니다.) 더 자세한 위치를 말씀드릴까요?」
     *  예: 직선 거리·차로 가는 거리와 지나는 큰길·걸리는 시간·근처 랜드마크를 kkeut 에 넘김. 아니요: 「알겠습니다.」만 넘김.
     *  말씀하신 구·군(q)이 실제 주소와 다르면 먼저 바로잡음. ap 는 첫 대답 앞에 붙는 말(있으면 「네, 」를 뺌). kkeut 는 메인에서 */
    private fun jariMalBatgi(j: Jangso, q: String, dap: (String, Boolean) -> Unit, ap: String = "", kkeut: (String) -> Unit) {
        val jy = ChatgeunMal.jiyeokBaro(q, j.juso)
        val ne = if (ap.isEmpty()) "네, " else ap
        val w = Wichi.jigeum
        if (w == null) { kkeut("$ne${j.ireum}.$jy "); return }
        val d = Wichi.geori(w.lat, w.lon, j.lat, j.lon)
        if (d < 30) { kkeut("$ne${j.ireum}${eun(j.ireum)} 지금 계신 곳에서 ${Annae.geotgiMal(d.toDouble())} 안에 있습니다. 방향은 확실하지 않습니다.$jy "); return }
        val bang = bangMal(w, j.lat, j.lon).removeSuffix(", ")
        val m0 = "$ne${j.ireum}${eun(j.ireum)}$jy ${if (bang.isEmpty()) "" else "$bang "}약 ${Jeomjido.geoMal(d)}에 있습니다."
        chatgeunSedae += 1
        val sd = chatgeunSedae
        val jd = JasehiDaegi(j, d, kkeut, 0L)
        // 자세한 말은 지금부터 미리 받아 둠(「예」 하시면 바로 말씀드리게)
        ChatgeunMal.batgi(j.ireum, j.lat, j.lon, w.lat, w.lon, d, j.juso) { dh -> jd.deohal = dh }
        // 점지도는 불변의 원칙 — 첫 대답에서 점지도가 어디서부터 있는지 알림(4초 안에 확인한 것만).
        //   점지도가 있으면 점지도로 안내, 시작점이 멀면 시작점까지만 위성, 정말 없을 때만 위성
        var hanbeon = false
        val malHagi: (String) -> Unit = { jeomMal ->
            if (!hanbeon && sd == chatgeunSedae) {
                hanbeon = true
                Girok.namgi("chatgeun_cheot", mapOf("jeom" to (if (jeomMal.contains("점지도로 안내")) "1" else "0"), "mok" to j.ireum.take(20)))
                chajeunJeokgi(j)   // 2.504.0 (261213-A120)
                jd.ttae = System.currentTimeMillis()
                jasehiDaegi = jd
                YeojeongMal.chajeunNoki(j)   // 열한째 과제
                dap(m0 + jeomMal + " 더 자세한 위치를 말씀드릴까요?", true)
            }
        }
        main.postDelayed({ malHagi("") }, 4000)
        val jmok = JeomMokjeok(j.ireum, j.juso, j.lat, j.lon)
        Jeomjido.matneunGilDeul(w.lat, w.lon, jmok) { hb ->
            val c = hb?.firstOrNull()
            if (c != null) {
                val ga = if (Annae.batchim(c.mal) == 0) "가" else "이"
                main.post { malHagi(" ${c.mal}$ga 있습니다. 점지도로 안내합니다.") }
            } else Jeomjido.mokjeokJeomGil(w.lat, w.lon, jmok) { x ->
                main.post {
                    if (x != null && !Jeomjido.deulreolManhan(w.lat, w.lon, jmok, x.sijak) && Wichi.geori(w.lat, w.lon, x.sijak.lat, x.sijak.lon) > 80) {
                        malHagi(" " + Jeomjido.andeulleumMal(w.lat, w.lon, jmok, x.sijak))   // 2.515.0 (261223-A143)
                    } else malHagi(if (x != null) " 점지도는 ${x.sijak.ireum}에서 시작합니다. 그곳까지는 위성으로, 그곳부터는 점지도로 안내합니다."
                            else " 이곳까지 가는 점지도가 없어 위성으로 안내해 드립니다.")
                }
            }
        }
    }

    /** 2.504.0 (261210-A108) 「더 자세한 위치를 말씀드릴까요?」의 대답 */
    private fun jasehiDap(ye: Boolean) {
        val jd = jasehiDaegi ?: return
        jasehiDaegi = null
        Girok.namgi("chatgeun_jasehi", mapOf("ye" to (if (ye) "1" else "0")))
        if (!ye) { jd.ieoseo("알겠습니다. "); return }
        val sd = chatgeunSedae
        val malHagi: (ChatgeunMal.Deohal?) -> Unit = { dh ->
            if (sd == chatgeunSedae) {
                var t = "직선 ${Jeomjido.geoMal(jd.jik)}." + (dh?.cha ?: "") + (dh?.geunche ?: "")
                if ((dh?.cha ?: "").isEmpty() && (dh?.geunche ?: "").isEmpty()) t += " 차 길과 근처 자료는 지금 받지 못했습니다."
                val py = ChatgeunMal.pyeonuiMal(jd.j.lat, jd.j.lon)   // 2.504.0 (261210-A109) 장애인 편의시설
                t += py
                Girok.namgi("chatgeun_mal", mapOf("cha" to (if ((dh?.cha ?: "").isEmpty()) "0" else "1"), "geunche" to (dh?.geuncheIreum ?: "").take(20), "pyeonui" to (if (py.isEmpty()) "0" else "1")))
                jd.ieoseo("$t ")
            }
        }
        val dh0 = jd.deohal
        val w = Wichi.jigeum
        if (dh0 != null || w == null) malHagi(dh0)
        else ChatgeunMal.batgi(jd.j.ireum, jd.j.lat, jd.j.lon, w.lat, w.lon, jd.jik, jd.j.juso) { dh -> malHagi(dh) }
    }

    /** 2.31.0 "네, ○○는 3시 방향 1.2킬로미터에 있습니다. " */
    private fun jariMalMandeulgi(j: Jangso): String {
        val w = Wichi.jigeum ?: return "네, ${j.ireum}. "
        val d = Wichi.geori(w.lat, w.lon, j.lat, j.lon)
        return if (d < 30) "네, ${j.ireum}${eun(j.ireum)} 지금 계신 곳에서 ${Annae.geotgiMal(d.toDouble())} 안에 있습니다. 방향은 확실하지 않습니다. "
            else "네, ${j.ireum}${eun(j.ireum)} ${bangMal(w, j.lat, j.lon)}${Jeomjido.geoMal(d)}에 있습니다. "
    }

    /** 2.31.0 찾은 곳으로 가기 전 한 번 여쭘 — 가시는 곳이 있으면 "목적지를 ○○로 변경하실 건가요?" */
    private fun mokjeokMutgi(j: Jangso, tg: Talgeot?, apMal: String, dap: (String, Boolean) -> Unit) {
        mokjeokDaegi = Pair(j, tg)
        YeojeongMal.chajeunNoki(j)   // 열한째 과제
        mokjeokDaegiTtae = System.currentTimeMillis()
        chajeunJeokgi(j)   // 2.504.0 (261213-A120)
        val yy = YeojeongEngine.jigeum
        if (yy != null && MalSajeon.ttuk(yy.mokjeok.ireum) != MalSajeon.ttuk(j.ireum)) {
            // 2.94.0 (261120-A82, 이사장님 승인 2026-11-20 「1」) 한 번만 여쭘 — 같은 곳을 5분 안에 또 들으면 여쭙지 않고 지금 길을 그대로(「목적지 바꿔」 뒤에는 여쭘)
            val ki = MalSajeon.ttuk(j.ireum)
            val jigeumT = System.currentTimeMillis()
            val t0 = bakkumMureum[ki]
            if (t0 != null && jigeumT - t0 < 300_000L && jigeumT - bakkumCheongTtae > 60_000L) {
                Girok.namgi("bakkum_an_mureum", mapOf("mok" to j.ireum.take(20)))
                mokjeokDaegi = null
                dap("${yy.mokjeok.ireum}${roTo(yy.mokjeok.ireum)} 그대로 안내합니다. 바꾸시려면 목적지 바꿔라고 말씀해 주십시오.", false)
                return
            }
            bakkumMureum[ki] = jigeumT
            dap(apMal + "지금 ${yy.mokjeok.ireum}${roTo(yy.mokjeok.ireum)} 가는 중입니다. ${j.ireum}${roTo(j.ireum)} 바꿀까요?", true)
        } else {
            dap(apMal + "여기로 안내할까요?", true)
        }
    }

    /** 2.31.0 콜에 걸기 전 — 3시간 안에 이미 부르셨으면 형편을 알려 드리고, 걸 때는 늘 한 번 여쭘(아이폰 kolHwaginMutgi 와 같음) */
    private fun kolHwaginMutgi(k: NnKol.Kol, bureum: Boolean, dap: (String, Boolean) -> Unit) {
        var hp = ""
        val h = ChaBureugi.choegeun
        if (h != null) {
            val c = java.util.Calendar.getInstance().apply { timeInMillis = h.ttae }
            hp = "${JeonggiHochul.sigakMal(c.get(java.util.Calendar.HOUR_OF_DAY), c.get(java.util.Calendar.MINUTE))}에 ${h.ireum}에 전화하셨습니다. "
            hp += when {
                h.tan != 0L -> "지금 차에 타고 계신 것으로 압니다. "
                h.gyeolgwa == "baecha" -> "배차되어 차를 기다리시는 중입니다. "
                h.gyeolgwa == "gidarim" -> "기다리라고 해서 기다리시는 중입니다. "
                else -> ""
            }
        }
        if (!bureum && hp.isNotEmpty()) {
            dap(hp + "다시 거시려면 ${k.ireum}에 전화해 줘라고 말씀해 주십시오.", false)
            return
        }
        kolDaegi = k
        kolDaegiTtae = System.currentTimeMillis()
        dap(hp + (if (hp.isEmpty()) "" else "그래도 다시 ") + "${k.ireum}에 전화할까요?", true)
    }

    fun eul(w: String) = if (batchim(w).first) "을" else "를"
    /** 2.501.0 「쓰레기장으로」·「집으로」·「사무실로」 */
    fun euro(w: String): String { val b = batchim(w); return if (b.first && !b.second) "으로" else "로" }
    fun eun(w: String) = if (batchim(w).first) "은" else "는"
    /** 2.27.0 호칭 뒤 「이라고·라고」(아이폰 MalHagi.irago) */
    fun irago(w: String) = if (batchim(w).first) "이라고" else "라고"
    /** 2.8.0 전화번호를 한 자씩 — 공 이 구 이 … (아이폰 MalSajeon.beonhoMal) */
    fun beonhoMal(n: String): String = n.map { c -> if (c.isDigit()) "공일이삼사오육칠팔구"[c - '0'].toString() else c.toString() }.joinToString(" ")
    /** 까지 앞 — 토씨 없이 */
    private fun kkajiTo(w: String) = if (w.endsWith("까지")) "" else "까지"

    /** 말로 하는 도움말 — 안드로이드 길눈에서 되는 말만. 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 복지콜에 전화해 줘, 콜 번호 알려 줘, 택시야, 콜 취소를 더함 */
    const val DOUMAL_MAL = "이렇게 말씀하시면 됩니다. 지금 어디야. 약수역 가자. 가까운 점지도 찾아 줘. 점지도를 따라 걸을 때는 다음에 무엇, 다음 갈림길, 어디쯤이야, 그만 걷기, 도착하면 되돌아가자. 신호기 울려 줘. 신호 알려 줘. 신호기 찾아 줘. 도와줘, 또는 가족 이름과 화상통화. 날씨 어때. 몇 시야. 말 빠르게, 말 느리게. 말소리 꺼. 다시 말해. 그만. 하던 일 멈춰. 걸어서 가자, 차로 가자, 지하철로 가자, 버스로 가자. 버스 정류장에서는 7212번 탈 거야, 오는 버스 다, 버스 안내 그만. 시청에서 광화문까지. 변경된 사항. 차에 탔어, 내렸어. 복지콜에 전화해 줘, 콜 번호 알려 줘, 택시야, 콜 취소. 역무원에게 전화해 줘, 약수역에 전화해 줘, 김포공항에 전화해 줘, 목포 여객선터미널에 전화해 줘. 자세히 안내해, 간단히 안내해, 보통으로 안내해. 얼마나 걸려, 서울역까지 얼마나 걸려, 지금 가는 길. 여정 끝, 도착했어. 목적지 바꿔. 즐겨찾기 목록, 즐겨찾기에 담아 줘. 점지도로, 위성으로. 점지도를 따라 걸을 때는 여기 문제 있어, 여기 걸렸어, 길목, 정류장, 다른 문. 길 기억해 줘. 되짚어 나가자. 말로 적은 나만의 길. 음성유도기 어디 있어. QR 찾아 줘. 글자 읽어 줘. 사람 있어. 빛 알려 줘. 바코드 읽어 줘. 무슨 색이야. 얼마짜리야. 이게 뭐야. 가리키는 거 읽어 줘. 근처 약국. 축제 알려 줘. 고장 이야기. 마실 가자. 사진 읽어 줘, 사진 찍어 줘. 안면인식. 음악 틀어 줘. 트롯 틀어 줘, 또는 가수나 곡 이름. 다음 곡, 이전 곡. 무슨 곡이야. 이어서 틀어. 고장 노래 틀어 줘. 라디오 틀어 줘. KBS 1라디오 틀어 줘. TV 틀어 줘. 뉴스 들려줘. 장애 소식, 속보, 경제 뉴스. 기분이 꿀꿀해. 음악 꺼, 라디오 꺼. 목소리 바꿔. 호칭 바꿔. 현장영상해설 받고 싶어. 지도에 없는 곳은 그 자리에서 여기를 쓰레기장으로 담아 줘. 말로 적은 나만의 길을 걸을 때는 지금 엘리베이터 앞이야, 다음, 이전 단계. 사용법이 궁금하면 음향신호기 사용법 알려 줘, 동영상 보기. 새로고침."

    // 2.503.0 (261207, 이사장님 승인, 아이폰과 같음) 묻는 말 가리기·지하철 문 물음
    /** 2.508.0 갈림길 설명 방법을 바꾸는 말인가 — 0 랜드마크, 1 길 이름, 2 둘 다(z 는 띄어쓰기를 뺀 말, 아이폰과 같음) */
    fun galBangsik(z: String): Int? {
        val ra = z.contains("랜드마크"); val gi = z.contains("길이름") || z.contains("도로이름") || z.contains("주소로설명")
        if (!listOf("설명", "바꿔", "바꾸", "로알려", "로말해", "로안내").any { z.contains(it) }) return null
        if ((ra && gi) || (z.contains("둘다") && (ra || gi || z.contains("갈림길")))) return 2
        if (ra) return 0
        return if (gi) 1 else null
    }
    /** 「3시 방향은 어디야」 → 3 */
    fun siMureum(z: String): Int? {
        val m = Regex("(1[0-2]|[1-9])시(방향|쪽)").find(z) ?: return null
        return if (listOf("어디", "뭐", "무엇", "무슨", "어떤", "뭔").any { z.contains(it) }) m.groupValues[1].toInt() else null
    }
    fun mureumMal(z: String): Boolean = listOf("어느", "몇번", "몇", "방향", "알려", "어디로", "어떻게", "할때", "릴때", "탈때", "하차시", "환승시", "갈아탈", "나가야", "나가는", "가까운문", "가까워").any { z.contains(it) }

    fun munMureum(t: String, z: String): String? {
        val ttae = listOf("내릴때", "갈아탈때", "환승할때", "하차할때", "하차시", "환승시", "내리는문", "갈아타는문", "내릴문", "내리면").any { z.contains(it) }
        val mun = listOf("몇번문", "어느문", "어느쪽", "어느방향", "무슨문", "문이가까", "가까운문", "나가", "방향", "문번호", "몇번째").any { z.contains(it) }
        if (!ttae || !mun) return null
        val m = Regex("([가-힣0-9]{1,10})\\s*역").find(t) ?: return "어느 역인지 함께 말씀해 주십시오. 예를 들어 충무로역에서 갈아탈 때 몇 번 문이 가까워라고 말씀하시면 됩니다."
        var yeok = m.groupValues[1]
        JihacheolEngine.gil?.let { g ->
            var apYeok = g.from   // jina 에는 타는 역이 빠져 있음 — 첫 역의 앞 역은 탄 역
            for (gu in g.gugan) {
                val names = gu.jina.map { JihacheolEngine.ireum(it) }
                val k = names.indexOfFirst { it == yeok || it.startsWith(yeok) }
                val jeon0 = if (k > 0) names[k - 1] else apYeok
                apYeok = names.lastOrNull() ?: apYeok
                if (k >= 0) {
                    yeok = names[k]
                    var mal = "${yeok}역에서 ${gu.hoseon} 열차를 내리실 때, " + (MunBanghyang.si(gu.hoseon, yeok)?.let { "열차가 가는 쪽을 12시로 보면 ${it}시 쪽 문이 열립니다." } ?: "내리는 문이 어느 쪽인지는 자료가 없습니다.")
                    if (MunBanghyang.hoBeonho(gu.hoseon) != null) { mal += " 빠른 하차 정보를 이어서 알려 드리겠습니다."; Ppareun.malhagi(gu.hoseon, yeok, jeon0) }
                    return mal
                }
            }
        }
        val l = (1..8).mapNotNull { h -> MunBanghyang.si("${h}호선", yeok)?.let { "${h}호선은 ${it}시 쪽" } }
        if (l.isEmpty()) return "${yeok}역은 내리는 문 방향 자료가 없습니다. 서울교통공사 1호선부터 8호선 역만 알려 드릴 수 있습니다."
        return "${yeok}역에서 내리실 때 열차가 가는 쪽을 12시로 보면, " + l.joinToString(", ") + " 문이 열립니다. 빠른 하차 문 번호는 그 역으로 가는 길을 시작하시면 한 정거장 전에 가시는 방향에 맞추어 알려 드립니다."
    }

}

// MARK: 받아쓰기 — 안드로이드 자체 SpeechRecognizer(아이폰 MalDeutgi)

object MalDeutgi {
    private val main = Handler(Looper.getMainLooper())
    /** 2.27.0 받아쓰기에 미리 알려 줄 말(가까운 역·즐겨찾기, 아이폰 doumMal) — 안드로이드 13 이상에서만 받아 줌 */
    @Volatile var doumMal: List<String> = emptyList()
    private var sr: SpeechRecognizer? = null
    private var beon = 0
    private var jigeumBeon = 0
    private var jikimi: Runnable? = null

    val dolgoItda: Boolean get() = jigeumBeon != 0

    // 2.38.0 (261013-A26, 이사장님 승인 2026-10-13 「그래」, 아이폰 2.66.0과 같음) 말을 못 알아듣는 일 —
    //   ① 전화가 끝나면 다음 듣기 때 소리 자리를 보통으로 되돌리고 받아쓰기를 새로 세움
    //   ② 말소리가 1.5초 넘게 들어왔는데 3초가 지나도 글자가 하나도 없으면 막힌 것으로 보고 곧바로 끝내 「다시 한번 말씀해 주세요」로 한 번 더 들음
    //   ③ 기록에 소리 크기(keugi)와 말소리 길이(malcho)를 남김
    @Volatile var saeroSeuel = false
        private set
    var majimakKeugi = -99f
        private set
    var majimakMalCho = 0.0
        private set
    var majimakMakhim = false
        private set
    /** 말소리로 치는 크기(받아쓰기가 알려 주는 rmsdB 기준) */
    private const val MAL_KEUGI = 4f

    fun jeonhwaKkeut() {
        saeroSeuel = true
        Girok.namgi("maldeutgi_saero", mapOf("kkadak" to "jeonhwa"))
    }

    fun heorakItda(c: Context): Boolean =
        ContextCompat.checkSelfPermission(c, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    fun sseulSuItda(c: Context): Boolean = try { SpeechRecognizer.isRecognitionAvailable(c) } catch (e: Exception) { false }

    /** 명령 하나 듣기 — 다 들으면 kkeut(알아들은 말들, 잘못 까닭). 말이 없으면 빈 목록. 열지 못하면 거짓. 화면 줄(main)에서 부를 것 */
    fun deutgi(c: Context, gidarimCho: Int, kkeut: (List<String>, String?) -> Unit): Boolean {
        meomchugi()
        if (saeroSeuel) {
            saeroSeuel = false
            // 통화가 남긴 소리 자리(통화 모드)를 보통으로 되돌림 — 전화 중이 아닐 때만
            val am = c.getSystemService(Context.AUDIO_SERVICE) as? android.media.AudioManager
            var ok = true
            try {
                if (am != null && !JeonhwaGamsi.jeonhwaJung && am.mode != android.media.AudioManager.MODE_NORMAL) am.mode = android.media.AudioManager.MODE_NORMAL
            } catch (e: Exception) { ok = false }
            Girok.namgi("maldeutgi_saero", mapOf("kkadak" to (if (majimakMakhim) "makhim" else "jeonhwa_dwi"), "ok" to ok))
        }
        majimakKeugi = -99f
        majimakMalCho = 0.0
        majimakMakhim = false
        val r = try { SpeechRecognizer.createSpeechRecognizer(c.applicationContext) } catch (e: Exception) { null } ?: return false
        sr = r
        beon += 1
        val b = beon
        jigeumBeon = b
        var han = false
        var malSijak = false
        var geulja = false
        var rmsT = 0L
        val sijakT = android.os.SystemClock.elapsedRealtime()
        var makhimSalpim: Runnable? = null
        fun machim(alts: List<String>, why: String?) {
            if (han || b != jigeumBeon) return
            han = true
            jigeumBeon = 0
            makhimSalpim?.let { main.removeCallbacks(it) }
            // 2.39.0 소리는 들어왔는데 글자가 끝내 없으면 막힌 것 — 다음 듣기 때 새로 세움
            if (alts.isEmpty() && why == null && majimakMalCho >= 1.5) {
                majimakMakhim = true
                saeroSeuel = true
                Girok.namgi("maldeutgi_makhim", mapOf("malcho" to Math.round(majimakMalCho * 10) / 10.0, "dwi" to true))
            }
            jikimi?.let { main.removeCallbacks(it) }
            jikimi = null
            val rr = sr
            sr = null
            main.post { try { rr?.destroy() } catch (e: Exception) {} }
            kkeut(alts, why)
        }
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {}
            override fun onBeginningOfSpeech() { malSijak = true }
            override fun onRmsChanged(rmsdB: Float) {
                val now = android.os.SystemClock.elapsedRealtime()
                if (rmsdB > majimakKeugi) majimakKeugi = rmsdB
                if (rmsdB > MAL_KEUGI && rmsT > 0) majimakMalCho += minOf(0.3, (now - rmsT) / 1000.0)
                rmsT = now
            }
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onPartialResults(partialResults: Bundle?) {
                val ls = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                if (ls != null && ls.any { it.isNotBlank() }) geulja = true
            }
            override fun onEvent(eventType: Int, params: Bundle?) {}
            override fun onResults(results: Bundle?) {
                val alts = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.filter { it.isNotBlank() }?.take(5) ?: emptyList()
                machim(alts, null)
            }
            override fun onError(error: Int) {
                val why: String? = when (error) {
                    SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT, SpeechRecognizer.ERROR_CLIENT -> null
                    SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "heorak"
                    SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT, SpeechRecognizer.ERROR_SERVER -> "tongsin"
                    SpeechRecognizer.ERROR_AUDIO -> "maik"
                    SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "bappeum"
                    else -> "e$error"
                }
                Girok.namgi("maldeutgi_oryu", mapOf("e" to error))
                machim(emptyList(), why)
            }
        })
        val sik = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ko-KR")
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, "ko-KR")
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, c.packageName)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)   // 2.38.0 글자가 나오는지 살피려고
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 900L)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 900L)
            if (android.os.Build.VERSION.SDK_INT >= 33 && doumMal.isNotEmpty()) putStringArrayListExtra(RecognizerIntent.EXTRA_BIASING_STRINGS, ArrayList(doumMal))
        }
        try {
            r.startListening(sik)
        } catch (e: Exception) {
            jigeumBeon = 0
            sr = null
            try { r.destroy() } catch (e2: Exception) {}
            return false
        }
        // 지킴이 — 말씀이 시작되지 않으면 기다린 시간 뒤에, 시작되었으면 12초 뒤에 닫음(받아쓰기가 끝을 못 잡아 멈추지 않게)
        val jk = object : Runnable {
            var dan = 0
            override fun run() {
                if (b != jigeumBeon) return
                if (dan == 0 && malSijak) {
                    dan = 1
                    main.postDelayed(this, 12000)
                    return
                }
                if (dan <= 1 && malSijak) {
                    dan = 2
                    try { sr?.stopListening() } catch (e: Exception) {}
                    main.postDelayed(this, 4000)
                    return
                }
                try { sr?.cancel() } catch (e: Exception) {}
                machim(emptyList(), null)
            }
        }
        jikimi = jk
        main.postDelayed(jk, gidarimCho * 1000L + 1500)
        // 2.38.0 막힘 살피기 — 0.5초마다
        val ms = object : Runnable {
            override fun run() {
                if (b != jigeumBeon || han || geulja) return
                if (android.os.SystemClock.elapsedRealtime() - sijakT >= 3000 && majimakMalCho >= 1.5) {
                    majimakMakhim = true
                    saeroSeuel = true
                    Girok.namgi("maldeutgi_makhim", mapOf("malcho" to Math.round(majimakMalCho * 10) / 10.0))
                    try { sr?.cancel() } catch (e: Exception) {}
                    machim(emptyList(), null)
                    return
                }
                main.postDelayed(this, 500)
            }
        }
        makhimSalpim = ms
        // 2.39.0 (261013-A27, 이사장님 승인 2026-10-13) 3초 막힘 판단은 쓰지 않음 — 시끄러운 길·지하철역에서 말씀 전에 듣기를 끊던 일(아이폰 2.67.0과 같음).
        //   듣는 시간은 다 기다리고, 끝내 글자가 없을 때만(machim) 다음 듣기 때 새로 세움
        return true
    }

    /** 듣기를 그만둠 — 대답(kkeut)은 부르지 않음 */
    fun meomchugi() {
        jigeumBeon = 0
        jikimi?.let { main.removeCallbacks(it) }
        jikimi = null
        val r = sr ?: return
        sr = null
        try { r.cancel() } catch (e: Exception) {}
        try { r.destroy() } catch (e: Exception) {}
    }
}

// MARK: 알아듣기 사전 — 웹·아이폰 길눈과 같은 나스 사전(jeom/malsajeon.json)(아이폰 MalSajeon)

enum class TteutGyeol { GATDA, BITSEUT }

object MalSajeon {
    // MARK: 앱 안 기본 말투(나스 사전을 한 번도 못 받았을 때) — 아이폰과 같음

    private val GIBON_PPAEGI = listOf("오늘은", "지금", "길눈아", "길눈", "헤이", "하이", "좀", "우리", "저기", "음", "어")

    private val GIBON_KKEUNMAL = listOf("으로 가자", "로 가자", "에 가자", "까지 가자", "으로 가 줘", "로 가 줘", "가자", "가 줘", "갈래",
        "가고 싶어", "데려다 줘", "안내해 줘", "가는 길 알려 줘", "가는 길", "찾아 줘", "까지", "으로", "로", "에")

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 내림으로 알아들을 「나왔어」 갈래 — 들어 있음 찾기로 받지 않고 naoatdaMal 로만 받음(아이폰과 같음) */
    val naerimDeoMal = listOf("밖으로 나왔어", "나왔어", "밖으로 나왔습니다", "나왔습니다")

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「나왔어」를 내림으로 받는 때 — 말 전체(띄어쓰기 뺌)가 그 말이거나,
     *  8자 이하의 짧은 말이 그 말로 끝날 때만. 「안 나왔」「못 나왔」이 들어 있으면 받지 않음(「라디오 소리가 안 나왔어」 등, 아이폰과 같음) */
    fun naoatdaMal(alts: List<String>): Boolean {
        val ms = naerimDeoMal.map { ttuk(it) }
        val ls = alts.map { ttuk(it) }.filter { it.isNotEmpty() }
        if (ls.any { it.contains("안나왔") || it.contains("못나왔") }) return false
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 짧은 말 끝 맞춤은 「차에서·역에서·밖에·이제·다」처럼 내림을 뜻하는 앞말일 때만(「소리 나왔어」를 내림으로 받지 않게, 아이폰과 같음)
        val ap = listOf("차에서", "역에서", "지하철에서", "버스에서", "밖에", "밖으로", "이제", "다", "방금", "지금")
        return ls.any { t -> t in ms || (t.length <= 8 && ms.any { m -> t.endsWith(m) && t.removeSuffix(m).let { a -> a.isEmpty() || a in ap } }) }
    }

    private val GIBON_TTEUT: Map<String, List<String>> = mapOf(
        "ye" to listOf("네", "예", "응", "그래", "좋아", "맞아", "맞습니다", "그렇게 해", "부탁해", "오케이", "해 줘"),
        "ani" to listOf("아니", "아니요", "아니오", "아뇨", "아냐", "싫어", "됐어", "괜찮아", "말고", "다른 곳", "다른 데", "틀렸어"),
        "geotgi" to listOf("걸어", "걷자", "걸어가자", "걸어서", "도보"),
        "cha" to listOf("차로", "차 타고", "택시", "콜택시", "타고 가자", "차로 가자"),
        "daejung" to listOf("지하철", "전철", "버스", "대중교통", "기차", "열차"),
        "kol_bokji" to listOf("복지콜", "복지 콜"),
        "kol_jangaein" to listOf("장애인콜", "장애인 콜택시", "장애인택시", "교통약자", "이동지원센터", "특별교통수단"),
        "kol_nabi" to listOf("나비콜", "나비 콜", "바우처택시", "바우처 택시"),
        "tatda" to listOf("탔어", "탔습니다", "차에 탔어", "승차", "타고 있어"),
        "naerim" to listOf("내렸어", "내렸습니다", "하차", "차에서 내렸"),   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 밖으로 나왔어·나왔어는 들어 있음 찾기가 아니라 naoatdaMal 로 받음(아이폰과 같음)
        "jigeum_gil" to listOf("지금 가는 길", "경로 알려", "남은 길", "어떻게 가야", "음성 안내", "음성으로 안내", "소리로 안내"),   // 2.502.0 (261207) 「음성 안내해」
        "sigan" to listOf("얼마나 걸려", "얼마나 걸리", "얼마나 남았", "언제 도착", "몇 분"),
        "eodi" to listOf("여기가 어디", "지금 어디", "내 위치", "어디쯤", "내 자리"),   // 2.54.0 (261016-A42, 이사장님 승인 2026-10-16 「1」) 내 자리
        "cheoeum" to listOf("처음으로", "처음부터", "다시 시작"),
        "dasi" to listOf("다시 말해", "뭐라고", "한 번 더", "못 들었어"),
        "geuman" to listOf("그만", "취소", "멈춰", "조용히 해"),
        "doum" to listOf("도와줘", "도와주세요", "도움 요청", "긴급통화", "영상통화", "보아드림", "보아 드림", "봐 드림", "봐드림", "사람 불러", "해설사 요청", "호출해 줘", "살려 줘"),
        "doumal" to listOf("도움말", "무슨 말 할 수", "할 수 있는 말"),
        "kol_beonho" to listOf("전화번호", "번호 알려", "연락처"),
        "sigan_now" to listOf("몇 시", "지금 시간", "오늘 며칠", "무슨 요일", "날짜"),
        "charye" to listOf("할 차례", "이제 뭐 해", "다음 할 일"),
        "hadeon_meomchum" to listOf("하던 일 멈춰", "하던 일 멈추", "하던 거 멈춰", "하던 것 멈춰", "다 멈춰", "모두 멈춰", "전부 멈춰", "하던 일 그만"),
        "yeojeong_kkeut" to listOf("여정 끝", "안내 끝", "길 안내 그만", "목적지 취소", "여정 취소", "그만 가자", "그만 가", "그만 갈래", "안 갈래", "가지 말자", "안내 그만", "차 안 안내 그만", "여정 그만", "여정 멈춰", "안내 멈춰"),
        "cha_jasehi" to listOf("자세히 안내", "자세하게 안내"),
        "cha_gandan" to listOf("간단히 안내", "간단하게 안내", "짧게 안내"),
        "cha_botong" to listOf("보통으로 안내"),
        "bareuge" to listOf("빠르게", "빨리 말해"),
        "neurige" to listOf("느리게", "천천히 말해"),
        "annae_kkeum" to listOf("말소리 꺼", "안내 음성 꺼"),
        "annae_kyeom" to listOf("말소리 켜", "안내 음성 켜"),
        "mok_bakkum" to listOf("목소리 바꿔", "다른 목소리"),
        "hoching" to listOf("호칭 바꿔", "부르는 이름", "나를 뭐라고"),
        "saerogochim" to listOf("새로고침", "새로 고침"),
        "jeulgyeo_dam" to listOf("즐겨찾기에 넣어", "즐겨찾기 담아", "담아 줘", "저장해 줘"),
        "jeulgyeo_mok" to listOf("즐겨찾기 목록", "즐겨찾기 알려", "담아 둔 곳"),
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 나스 사전에만 있던 갈래를 앱 안에도 —
        //   사전을 한 번도 못 받은 폰에서도 다음 곡·무슨 곡·이어서 틀어·고장 이야기·마실·사진 읽어 줘를 알아듣게(나스 사전이 오면 그것이 먼저, 아이폰과 같음)
        "gok_daeum" to listOf("다음 곡", "다음 노래", "다음 거 틀어"),
        "gok_ijeon" to listOf("이전 곡", "이전 노래", "앞 곡"),
        "musun_gok" to listOf("무슨 곡", "무슨 노래", "이 노래 뭐", "곡 이름", "지금 나오는 노래"),
        "dasiteul" to listOf("이어서 틀어", "다시 틀어", "계속 틀어", "이어 틀어"),
        "gojang" to listOf("고장 이야기", "고장 소개"),
        "masil" to listOf("마실 가자", "마실 가", "마실 열어"),
        "sajin" to listOf("사진 읽어", "사진 설명", "사진 찍어 읽어", "사진 찍어", "찍어서 알려", "찍어서 읽어"),   // 2.84.0 (261027-A72)
        "jangae" to listOf("장애 소식", "복지 소식")
    )

    // 기본 말투가 먼저 서야 함(오브젝트는 적힌 차례로 채워짐)
    var mokrok: Map<String, List<String>> = GIBON_TTEUT
        private set
    var kkeunmal: List<String> = GIBON_KKEUNMAL
        private set
    var ppaegi: List<String> = GIBON_PPAEGI
        private set
    var pan = "앱 안 기본"
        private set

    /** 나스에서 사전을 받음 — 못 받으면 받아 둔 것이나 앱 안 기본 말투로 */
    fun bureogi() {
        Tongsin.json("malsajeon.json", emptyMap()) { o -> if (o != null) batda(o) }
    }

    private fun batda(o: JSONObject) {
        o.optJSONObject("tteut")?.let { t ->
            val m = HashMap(GIBON_TTEUT)
            val ks = t.keys()
            while (ks.hasNext()) {
                val k = ks.next()
                val a = t.optJSONArray(k) ?: continue
                val l = (0 until a.length()).mapNotNull { a.optString(it, "").takeIf { s -> s.isNotEmpty() } }
                if (l.isNotEmpty()) m[k] = l
            }
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「나왔어」 갈래는 사전의 들어 있음 찾기로 받지 않고 naoatdaMal 로만 받음 —
            //   나스 사전에 들어 있어도 빼서 「라디오 소리가 안 나왔어」가 내림이 되지 않게(아이폰과 같음)
            m["naerim"] = (m["naerim"] ?: emptyList()).filter { it !in naerimDeoMal && !ttuk(it).endsWith("나왔어") && !ttuk(it).endsWith("나왔습니다") }
            mokrok = m
        }
        o.optJSONArray("kkeunmal")?.let { a ->
            val l = (0 until a.length()).mapNotNull { a.optString(it, "").takeIf { s -> s.isNotEmpty() } }
            if (l.isNotEmpty()) kkeunmal = l
        }
        o.optJSONArray("ppaegi")?.let { a ->
            val l = (0 until a.length()).mapNotNull { a.optString(it, "").takeIf { s -> s.isNotEmpty() } }
            if (l.isNotEmpty()) ppaegi = l
        }
        pan = o.optString("pan", pan)
        Girok.namgi("malsajeon", mapOf("pan" to pan))
    }

    /** 띄어쓰기와 문장부호를 뺀 말 */
    fun ttuk(t: String): String = t.filter { " \t\n.,!?~·'\"".indexOf(it) < 0 }

    private val CHO = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ".toList()
    private val JUNG = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ".toList()
    private val JONG = " ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ".toList()

    /** 한글을 자모로 풀기 — 발음이 비슷한 말을 알아듣는 데 씀 */
    fun jamo(t: String): List<Char> {
        val o = ArrayList<Char>()
        for (ch in t) {
            val c = ch.code - 0xAC00
            if (c in 0 until 11172) {
                o.add(CHO[c / 588])
                o.add(JUNG[(c % 588) / 28])
                if (c % 28 != 0) o.add(JONG[c % 28])
            } else {
                o.add(ch)
            }
        }
        return o
    }

    /** 두 자모 줄 사이의 거리(몇 자를 고치면 같아지는가) */
    fun geori(a: List<Char>, b: List<Char>): Int {
        if (a.isEmpty()) return b.size
        if (b.isEmpty()) return a.size
        var ap = IntArray(b.size + 1) { it }
        for (i in 1..a.size) {
            val jg = IntArray(b.size + 1)
            jg[0] = i
            for (j in 1..b.size) {
                val bakkum = ap[j - 1] + (if (a[i - 1] == b[j - 1]) 0 else 1)
                jg[j] = minOf(ap[j] + 1, jg[j - 1] + 1, bakkum)
            }
            ap = jg
        }
        return ap[b.size]
    }

    /** 알아들은 말들(alts) 가운데 뜻 k 의 말투가 있으면 그대로(GATDA) 또는 발음이 비슷(BITSEUT) */
    /** 2.503.0 (261209, 이사장님 승인 「1」, 아이폰과 같음) 명령 말투를 품은 곳 이름 — 뜻을 살필 때는 빼고 봄
     *  (12-09 아침 진주에서 「남부 경로당」의 「경로」를 「지금 가는 경로」 명령으로 알아들어 길을 찾지 않았던 일) */
    val MYEONGRYEONG_PUMEUN_GOT = listOf("경로당")
    fun gotIreumBbaegi(tx: String): String { var t = tx; for (g in MYEONGRYEONG_PUMEUN_GOT) t = t.replace(g, ""); return t }

    fun tteut(alts: List<String>, k: String): TteutGyeol? {
        val l = mokrok[k] ?: emptyList()
        for (a in alts) {
            val tx = gotIreumBbaegi(ttuk(a))
            if (tx.isEmpty()) continue
            for (p in l) {
                val pp = ttuk(p)
                if (pp.isNotEmpty() && tx.contains(pp)) return TteutGyeol.GATDA
            }
        }
        for (a in alts) {
            val jt = jamo(gotIreumBbaegi(ttuk(a)))
            if (jt.isEmpty()) continue
            for (p in l) {
                val jp = jamo(ttuk(p))
                if (jp.size < 6) continue
                val heo = jp.size / 6
                var s = 0
                while (s < jt.size && s + jp.size - 1 <= jt.size + 1) {
                    val e = min(jt.size, s + jp.size)
                    if (geori(jt.subList(s, e), jp) <= heo) return TteutGyeol.BITSEUT
                    s += 1
                }
            }
        }
        return null
    }

    /** 그대로 들어 있을 때만 */
    fun itda(alts: List<String>, k: String): Boolean = tteut(alts, k) == TteutGyeol.GATDA

    /** "오늘은 집으로 가자" → ("집", 가자는 말이 붙어 있었는가, 뗀 말이 "로"로 시작했는가) */
    fun mokjeokMal(t: String): Triple<String, Boolean, Boolean> {
        val pp = ppaegi.map { ttuk(it) }.toSet()
        val ws = t.split(" ").map { it.trim('.', ',', '!', '?', '~') }.filter { it.isNotEmpty() && !pp.contains(ttuk(it)) }
        var q = ws.joinToString(" ")
        var gagi = false
        var ro = false
        val kl = kkeunmal.sortedByDescending { ttuk(it).length }
        for (km in kl) {
            val kz = ttuk(km)
            val qz = ttuk(q)
            if (kz.isEmpty() || qz.length <= kz.length || !qz.endsWith(kz)) continue
            var n = kz.length
            val qq = StringBuilder(q)
            while (n > 0 && qq.isNotEmpty()) {
                if (qq[qq.length - 1] != ' ') n -= 1
                qq.deleteCharAt(qq.length - 1)
            }
            q = qq.toString().trim()
            gagi = kz.length >= 2
            ro = kz.startsWith("로")
            break
        }
        return Triple(q, gagi, ro)
    }

}

// MARK: 날씨 — 아이폰 Nalssi.swift(2.13.0)와 같은 자료(오픈메테오, 열쇠 없음), 같은 말

object Nalssi {
    private val il = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var jangdok = ""
    private var ttae = 0L
    private var ttaeJari: Pair<Double, Double>? = null

    private var cheotMalHaet = false

    /** 2.27.0 앱을 켠 뒤 한 번 — 자리가 잡히면 「날씨는 …」 하고 알려 드림(아이폰 Nalssi.cheotMal, 알려 드리는 말이라 안내가 바쁘면 먼저 버림) */
    fun cheotMal() {
        if (cheotMalHaet || !GineungPan.kyeojim("nalssi")) return   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 첫 날씨도 말하지 않음
        cheotMalHaet = true
        fun gidari(beon: Int) {
            if (Wichi.jigeum == null && beon < 20) { main.postDelayed({ gidari(beon + 1) }, 3000); return }
            mal { t -> if (t.isNotEmpty()) Sori.mal("날씨는 $t.", MalGeup.JEONGBO) }
        }
        gidari(0)
    }

    /** 2.83.0 날씨를 말로 묻기 — 물으신 날·곳·것에 맞춰 대답(NalssiMal). 자리를 못 잡으면 서울로 알려 드림 */
    fun mureum(t: String, kkeut: (String) -> Unit) {
        if (!GineungPan.kyeojim("nalssi")) { kkeut(GineungPan.kkeojinMal("nalssi")); return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면
        val g = NalssiMal.got(t)
        val w = Wichi.jigeum
        val la = g?.second ?: w?.lat ?: 37.5665
        val lo = g?.third ?: w?.lon ?: 126.978
        val seoul = g == null && w == null
        il.execute {
            val f = batgi(NalssiMal.juso(la, lo))
            val m = if (NalssiMal.nalDwi(t, System.currentTimeMillis()) == 0) batgi(NalssiMal.meonjiJuso(la, lo)) else null
            val d = if (f == null) "" else try { NalssiMal.dap(t, f, m, System.currentTimeMillis(), g?.first ?: "") } catch (e: Exception) { "" }
            main.post {
                Girok.namgi("nalssi_mureum", mapOf("got" to (g != null), "ok" to d.isNotEmpty()))
                kkeut(if (d.isNotEmpty() && seoul) "지금 자리를 잡지 못해 서울 날씨로 알려 드립니다. $d" else d)
            }
        }
    }

    /** 날씨 한 줄 — 받지 못하면 빈 글(결과는 화면 줄에서) */
    fun mal(kkeut: (String) -> Unit) {
        if (!GineungPan.kyeojim("nalssi")) { kkeut(GineungPan.kkeojinMal("nalssi")); return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면
        val w = Wichi.jigeum
        if (w == null) { kkeut(jangdok); return }
        val j = ttaeJari
        if (jangdok.isNotEmpty() && System.currentTimeMillis() - ttae < 600000 && j != null && Wichi.geori(j.first, j.second, w.lat, w.lon) < 3000) {
            kkeut(jangdok); return
        }
        val la = String.format(Locale.US, "%.3f", w.lat)
        val lo = String.format(Locale.US, "%.3f", w.lon)
        val a = "https://api.open-meteo.com/v1/forecast?latitude=$la&longitude=$lo&current=temperature_2m,weather_code,wind_speed_10m&wind_speed_unit=ms&timezone=Asia%2FSeoul"
        val b = "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=$la&longitude=$lo&current=pm10,pm2_5&timezone=Asia%2FSeoul"
        il.execute {
            // 2.504.0 (이사장님 승인 2026-12-09 「1」) 지금 날씨는 기상청 자료(협회 서버 nalssi.php)를 먼저, 안 되면 오픈메테오
            val n = batgi("https://lvd.ada.or.kr/jeom/nalssi.php?lat=$la&lon=$lo")?.optJSONObject("current")?.takeIf { !it.isNull("temperature_2m") }
                ?: batgi(a)?.optJSONObject("current")
            val m = batgi(b)?.optJSONObject("current")
            val t = if (n == null) "" else joripda(su(n, "temperature_2m"), su(n, "weather_code")?.toInt(), su(n, "wind_speed_10m"), su(m, "pm10"), su(m, "pm2_5"))
            main.post {
                if (t.isNotEmpty()) {
                    jangdok = t
                    ttae = System.currentTimeMillis()
                    ttaeJari = w.lat to w.lon
                    Girok.namgi("nalssi")
                }
                kkeut(jangdok)
            }
        }
    }

    private fun su(o: JSONObject?, k: String): Double? = if (o == null) null else Jeomjido.su(o, k)

    private fun batgi(s: String): JSONObject? = try {
        val c = URL(s).openConnection() as HttpURLConnection
        c.connectTimeout = 12000
        c.readTimeout = 12000
        val r = if (c.responseCode == 200) JSONObject(c.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }) else null
        c.disconnect()
        r
    } catch (e: Exception) { null }

    private fun haneulMal(c: Int?): String {
        if (c == null) return ""
        return when {
            c == 0 -> "맑음"
            c <= 2 -> "구름 조금"
            c == 3 -> "흐림"
            c == 45 || c == 48 -> "안개"
            c in 51..57 -> "이슬비"
            c in 61..65 -> "비"
            c in 66..67 -> "얼어붙는 비"
            c in 71..77 -> "눈"
            c in 80..82 -> "소나기"
            c in 85..86 -> "눈 소나기"
            c >= 95 -> "천둥 번개"
            else -> ""
        }
    }

    private fun meonjiMal(pm10: Double?, pm25: Double?): Pair<String, Boolean> {
        if (pm10 == null && pm25 == null) return "" to false
        fun deung(v: Double?, a: Double, b: Double, c: Double): Int = when {
            v == null -> -1
            v <= a -> 0
            v <= b -> 1
            v <= c -> 2
            else -> 3
        }
        val d = max(deung(pm10, 30.0, 80.0, 150.0), deung(pm25, 15.0, 35.0, 75.0))
        if (d < 0) return "" to false
        var s = "미세먼지 " + listOf("좋음", "보통", "나쁨", "매우 나쁨")[d]
        if (pm10 != null) s += ", 농도 ${pm10.roundToInt()}, 초미세먼지 " + (pm25?.roundToInt()?.toString() ?: "모름")
        if (d >= 2) s += ". 마스크를 쓰시는 것이 좋습니다"
        return s to (d >= 2)
    }

    /** 걸음에 영향을 주는 것을 앞에 둡니다 */
    private fun joripda(on: Double?, code: Int?, baram: Double?, pm10: Double?, pm25: Double?): String {
        val ap = ArrayList<String>()
        val dwi = ArrayList<String>()
        val h = haneulMal(code)
        val jeojeun = listOf("비", "눈", "소나기", "천둥", "안개").any { h.contains(it) }
        if (jeojeun) ap.add(h + "입니다. 바닥이 미끄러울 수 있습니다")
        if (baram != null && baram >= 7) ap.add("바람이 셉니다, 초속 ${baram.roundToInt()}미터")
        if (on != null && on <= 0) ap.add("영하 ${abs(on).roundToInt()}도, 얼어붙은 곳을 조심하십시오")
        val (m, nappeum) = meonjiMal(pm10, pm25)
        if (m.isNotEmpty()) { if (nappeum) ap.add(m) else dwi.add(m) }
        if (on != null) dwi.add("기온 ${on.roundToInt()}도")
        if (h.isNotEmpty() && !jeojeun) dwi.add(h)
        return (ap + dwi).joinToString(". ")
    }
}
