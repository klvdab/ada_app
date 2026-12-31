// 안드로이드 길눈 — 안내 엔진(묶음 b1, 아이폰 AnnaeEngine.swift 를 같은 잣대·같은 시간·같은 말로 옮김)
// 여정에 맞춰 길눈이 스스로 말합니다. 화면이 무엇이든, 폰이 잠겨도(알림 칸의 길눈이 위치를 붙듦), 음악이 나와도 이 엔진이 돕니다.
// 안내는 화면이 아니라 이 엔진이 맡습니다(2026-09-28 아침 길에서 드러난 일을 뿌리부터 막은 아이폰 설계 그대로).
//   걷기: 남은 거리와 시계 방향, 가까워질수록 자주, 방향이 틀어지면 바로, 제대로 가면 확신음, 사거리 알림, 곧 도착, 도착
//   차 안: 남은 거리 눈금(5·3·2·1킬로미터, 500·300·150미터), 지나는 길과 동네, 3분 넘게 말이 없으면 남은 거리
//   저절로 바꾸기: 빠르게 움직이면 곧장 차 안 안내로(묻지 않음), 목적지 가까이서 멈추고 걷기 시작하면 걷는 안내로
// 손을 쓰지 않아도 되게 하는 것이 원칙입니다(한 손에 지팡이, 한 손에 짐).
// 아이폰과 다른 점:
//   - 걸어가기에서 맞는 점지도를 여쭙는 일(아이폰 JeomEngine.georeoGagiBoda·muleum)은 묶음 b2 의 JeomEngine 이 맡고,
//     여정·위성 걷기·사거리 알림은 JeomEngine 의 잇는 자리(yeojeongJeonghagi 등)를 YeojeongEngine.sijak 이 채움
//   - 말하기 설정(얼마나 자세히·되풀이 사이·확신음·꺾이는 곳·지나는 곳·현 위치정보 말할 내용)은 AnnaeSeoljeong 에 아이폰과 같은 이름·처음값으로 둠
//     (설정 화면 SeoljeongDeo 가 같은 열쇠를 씀). 국가지점번호는 Jijeom(Heundeul.kt)
//   - 진동은 Jindong(묶음 b2)
//   - 걸음은 Wichi.georeumSu(앱을 켠 뒤 센 걸음, 몸 센서로 늦음을 메운 값)를 씀(아이폰 oneulGeoreum 자리)
//   - 도착 뒤 카메라 문 찾기·하던 일 멈추기 때 카메라 눈 끄기는 다른 묶음이 dochakHook·meomchumHooks 로 붙임
package kr.or.ada.app.gilnun

import android.content.Context
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import org.json.JSONObject
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/** 거리·시계 방향 말(아이폰 Annae) */
object Annae {
    fun geoMal(d: Double): String = Jeomjido.geoMal(d)
    /** 2.505.0 (이사장님 원칙 2026-12-18 「꼭 지키라」) 걷는 거리 말 하나로 — 아흔아홉 걸음까지는 걸음, 그보다 멀면 미터, 1킬로미터부터 킬로미터.
     *  둘을 함께 말하지 않음. 보폭을 재지 않으셨으면 미터(아이폰 Annae.geotgiMal 과 같음) */
    fun geotgiMal(d: Double, bopok: Double? = null): String {
        val b = bopok ?: if (Seoljeong.bopokJaem) Seoljeong.bopok else 0.0
        if (b > 0.3) { val n = max(1, Jeomjido.bannol(d / b).toInt()); if (n <= 99) return "약 ${n}걸음" }
        return "약 " + geoMal(d)
    }
    /** 걸음 수로 아는 거리(되짚어 나가기 등) — 아흔아홉이 넘으면 내 보폭으로 미터 */
    fun georeumGeori(n: Int): String =
        if (n <= 99 || !Seoljeong.bopokJaem || Seoljeong.bopok <= 0.3) "${n}걸음" else "약 " + geoMal(n * Seoljeong.bopok)

    fun sigyeMal(s: Int): String = if (s == 0) "" else ", ${s}시 방향"
    fun sigyeCha(a: Int, b: Int): Int {
        val c = abs(a - b) % 12
        return min(c, 12 - c)
    }

    // 2.48.0 (261015-A36, 이사장님 승인 2026-10-15 「1」) 부른 콜 이름으로 탈것 말하기(아이폰 2.77.0과 같음)
    /** 「서울 나비콜(바우처택시)」 → 「나비콜」 */
    fun kolJjalbeun(n: String): String {
        val a = n.replace(Regex("\\(.*?\\)"), "").trim()
        return a.split(" ").lastOrNull { it.isNotEmpty() } ?: a
    }
    /** 탈것 이름 — 차인데 3시간 안에 차 부르기로 부른 콜이 있으면 그 콜 이름(복지콜·나비콜·장애인콜택시) */
    fun talgeotIreum(t: Talgeot): String {
        if (t == Talgeot.CHA) {
            val h = ChaBureugi.choegeun
            if (h != null) { val k = kolJjalbeun(h.ireum); if (k.isNotEmpty()) return k }
        }
        return t.ireum
    }
    /** 받침(없으면 0, 있으면 종성 번호) */
    fun batchim(w: String): Int {
        val c = w.lastOrNull() ?: return 0
        if (c < '\uAC00' || c > '\uD7A3') return 0
        return (c - '\uAC00') % 28
    }
    fun eulReul(w: String) = if (batchim(w) == 0) "를" else "을"
    /** 로·으로 — ㄹ 받침은 「로」 */
    fun ro(w: String): String { val b = batchim(w); return if (b == 0 || b == 8) "로" else "으로" }
    /** 30미터 앞 — 내리셔도 좋다고 */
    fun naerimMal(mok: String) = "$mok 앞입니다. 내리셔도 좋습니다. 내리시면 점지도가 있는지 확인해 드리겠습니다."
}

/** 말하기 설정 — 아이폰 Seoljeong 의 같은 이름, 같은 처음값(설정 화면이 생기면 거기서 바꿈). 길눈 설정 파일(gilnun)에 함께 담음 */
object AnnaeSeoljeong {
    private var d: SharedPreferences? = null
    fun sijak(c: Context) { if (d == null) d = c.applicationContext.getSharedPreferences("gilnun", Context.MODE_PRIVATE) }
    private fun i(k: String, m: Int) = d?.getInt(k, m) ?: m
    private fun b(k: String, m: Boolean) = d?.getBoolean(k, m) ?: m
    private fun si(k: String, v: Int) { d?.edit()?.putInt(k, v)?.apply() }
    private fun sb(k: String, v: Boolean) { d?.edit()?.putBoolean(k, v)?.apply() }
    /** 2.516.4 과제 14 다니던 길(목적지마다 한가운데 자리 "위도,경도") */
    fun danidunGet(k: String): String? = d?.getString("danidun.$k", null)
    fun danidunSet(k: String, v: String) { d?.edit()?.putString("danidun.$k", v)?.apply() }

    /** 얼마나 자세히 0 짧게 · 1 보통 · 2 자세히 */
    var malSang: Int get() = i("malSang", 2); set(v) = si("malSang", v)
    /** 꺾이는 곳(사거리·갈림길) 알리기 */
    var kkeokOn: Boolean get() = b("kkeokOn", true); set(v) = sb("kkeokOn", v)
    /** 꺾이는 곳을 몇 초 앞에서 */
    var kkeokCho: Int get() = i("kkeokCho", 8); set(v) = si("kkeokCho", v)
    /** 되풀이 사이 시간(초) */
    var doepul: Int get() = i("doepul", 6); set(v) = si("doepul", v)
    /** 차 안 지나는 곳 안내 */
    var gilOn: Boolean get() = b("gilOn", true); set(v) = sb("gilOn", v)
    /** 지나는 곳 말하는 간격(초) */
    var gilGap: Int get() = i("gilGap", 60); set(v) = si("gilGap", v)
    /** 2.88.0 (261101-A76, 이사장님 지시 2026-11-01) 지도 알림 — 다리·건너는 강·휴게소·나들목·요금소·고장 경계(오픈스트리트맵) */
    var jidoOn: Boolean get() = b("jidoOn", true); set(v) = sb("jidoOn", v)
    /** 2.97.0 (261121-A85, 이사장님 승인 2026-11-21 「1,2,3」, 아이폰 2.132.0과 같음) 드라이빙 모드 — 차로 가는 길 안내가 시작될 때 갈 길과 다른 길을 한 번(처음은 꺼짐) */
    var deuraibing: Boolean get() = b("deuraibing", true)   /* 2.99.0 (261123) 처음부터 켜짐 */ ; set(v) = sb("deuraibing", v)
    /** 2.515.0 빌드 8 이용자가 켰고 길눈 관리에서도 쉬게 하지 않았을 때만 */
    val deuraibingDoem: Boolean get() = deuraibing && GineungPan.kyeojim("deuraibing")
    /** 2.88.0 걸을 때 지도 알림(시험 중, 처음 꺼짐) */
    var jidoGeotOn: Boolean get() = b("jidoGeotOn", false); set(v) = sb("jidoGeotOn", v)
    /** 2.88.0 (261102, 이사장님 승인 「1」) 차 안에서 지나는 교차로 이름 — 국토교통부 표준노드링크 공식 이름 */
    var gyoJinaOn: Boolean get() = b("gyoJinaOn", true); set(v) = sb("gyoJinaOn", v)
    /** 2.27.0 차 안 안내 정도 1 간단 · 2 보통 · 3 자세히(웹 길눈 gilnunChaJeongdo 와 같은 처음 값 보통) */
    var chaJeongdo: Int get() = i("chaJeongdo", 2); set(v) = si("chaJeongdo", v)
    /** 2.516.18 (할일장 대클 68, 이사장님 12-29 18시 4분 「짧게 말하기 승인」, 아이폰과 같음) 말 길이 1 짧게 · 2 보통(처음 값) · 3 자세히 */
    var malGili: Int get() = i("malGili", 2); set(v) = si("malGili", v)
    /** 차 안 간판 알림 */
    var ganpanOn: Boolean get() = b("ganpanOn", true); set(v) = sb("ganpanOn", v)
    /** 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 배 안에서 지금 자리 말하는 간격(분) — 0이면 끔, 처음 10분(아이폰과 같음) */
    var baeGap: Int get() = i("baeGap", 10); set(v) = si("baeGap", v)
    /** 서 있을 때 창밖 간판 읽기(카메라) */
    var ganpanKamera: Boolean get() = b("ganpanKamera", false); set(v) = sb("ganpanKamera", v)
    /** 걷는 안내 확신음 */
    var hwaksinEum: Boolean get() = b("hwaksinEum", true); set(v) = sb("hwaksinEum", v)
    // 현 위치정보 말할 내용
    var jariJuso: Boolean get() = b("jariJuso", true); set(v) = sb("jariJuso", v)
    var jariGot: Boolean get() = b("jariGot", true); set(v) = sb("jariGot", v)
    var jariJibeon: Boolean get() = b("jariJibeon", false); set(v) = sb("jariJibeon", v)
    var jariJijeom: Boolean get() = b("jariJijeom", true); set(v) = sb("jariJijeom", v)
    var jariOcha: Boolean get() = b("jariOcha", true); set(v) = sb("jariOcha", v)
}

object AnnaeEngine {
    private val main = Handler(Looper.getMainLooper())
    private var ctx: Context? = null
    private var sijakham = false

    var namEunGeori: Double? = null
        private set

    private var majimakMal = 0L
    private var majimakGeoriMal: Double? = null
    private var majimakSigye = 0
    private var gotMal = false
    private val chaGeori = HashSet<Int>()
    var majimakGil = ""
        private set
    private var majimakDong = ""
    private var gilMuleun = 0L
    private var gilMutneunJung = false
    private var neagori: List<Neagori> = emptyList()
    private var neagoriJari: Pair<Double, Double>? = null
    private var neagoriBatneunJung = false
    private val malHanNeagori = HashMap<String, Long>()
    private var neurinSijak = 0L
    private var neurinGeoreum = 0
    private val naerimPandan = NaerimPandan()
    private var hwaksinTtae = 0L
    private var naonGijun: Int? = null
    private var gilMalTtae = 0L

    /** 걸어서 닿은 뒤 4초 — 카메라 문 찾기 묶음이 채움(아이폰 MunChatgi.kyeogi("dochak")) */
    var dochakHook: ((String) -> Unit)? = null
    /** 하던 일 멈추기 때 함께 멈출 것(말로 하기의 묻던 말, 카메라 눈 등 — 다른 묶음이 더함) */
    val meomchumHooks = ArrayList<() -> Unit>()

    private val yj get() = YeojeongEngine

    fun sijak(c: Context) {
        if (sijakham) return
        sijakham = true
        ctx = c.applicationContext
        AnnaeSeoljeong.sijak(c)
        Jindong.sijak(c)
        Wichi.deutgi { w -> wichiBatda(w) }
        TalgeotJikimi.sijak()   // 2.36.0 배 알아보기·내리셨는지 여쭙기
    }

    /** 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 기차·배로 알았음 — 지하철·차 안내를 멈추고 그 탈것 안 안내로, 바로잡는 단추를 그 자리에(아이폰과 같음) */
    fun jikimRo(t: Talgeot, kkadak: String) {
        val y = yj.jigeum ?: return
        if (y.barojabeum && y.talgeot != t) return
        if (JeomEngine.tagoGaneunJung) return
        val iMi = y.danggye == Danggye.TANEUN_JUNG && y.jiha == null && y.beoseu == null && y.talgeot == t && !kkadak.contains("목적지")
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.jihaNoki(null)
        yj.beoseuNoki(null)
        yj.talgeotJeonghagi(t, y.barojabeum && y.talgeot == t)
        if (y.danggye != Danggye.TANEUN_JUNG) yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
        dasiSijak()
        if (!iMi) {
            yj.talgeotMokrokPyeolgi(true)   // 2.60.0 길눈이 스스로 안 것이니 탈것 목록을 3분 펼쳐 둠
            malHagi("${t.ireum}를 타신 것으로 압니다. ${y.mokjeok.ireum}까지 ${t.ireum} 안 안내를 합니다. ${t.ireum}가 아니면 바로 아래 탈것 목록에서 바로잡으십시오.")
        }
        else if (kkadak.contains("목적지")) malHagi("${t.ireum}로 가시는 중이니 ${y.mokjeok.ireum}까지 ${t.ireum} 안 안내를 합니다.")
        Girok.namgi("jadong_jikim", mapOf("tal" to t.raw, "kkadak" to kkadak))
        jigeumBoda()
    }

    // MARK: 이용자가 누르는 일

    /** 새 목적지를 정하기 전에 하던 안내를 조용히 모두 끔 — 걷던 점지도, 지하철 안내(이사장님 승인 1) */
    fun saeMokjeokJunbi() {
        KameraNunIl.kkeugi()?.let { Sori.mal(it, MalGeup.JEONGBO) }   // 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 길 안내를 시작하면 카메라 눈은 끔(화면 단추로 시작하실 때도)
        MunIkkeulgi.meomchugi()   // 2.38.0 문까지 이끌기도 멈춤
        jeomKkeut()
        JihacheolEngine.meomchugi()
        namEunGeori = null
    }

    /** 하던 일 멈추기 — 안내, 따라 걷기, 묻던 말, 신호기 찾기, 길눈의 말을 모두 멈추고 첫 화면으로(음악·방송은 그대로) */
    fun haneunIlMeomchum() {
        // 2.516.11 (이사장님 12-28 0시 20분 「확실한 끝내기 버튼」) 통역·외국말 소리·라디오·TV·음악 방송·걸으며 듣는 음악도 모두 끝냄(아이폰과 같음)
        if (Tongyeok.dolda) Tongyeok.kkeut("danchu")
        Tongyeok.oegukGeuman()
        Bangsong.geuman(false)
        GeoneunEumak.meomchugi()
        BeoseuTagi.kkeut()   // 2.502.0 버스 지켜보기·버스 안 안내도 멈춤
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.kkeut()
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 콜 차 못 박기를 풀고, 묵은 탈것 판단을 처음부터
        ChaBureugi.kolPulgi("meomchum")
        TalgeotGamji.saeroSijak()
        yj.talgeotChoGihwa()
        namEunGeori = null
        dasiSijak()
        YeojeongMal.mureumChoGihwa()
        if (DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE) DoeEngine.annaeGeuman()   // 되짚어 나가기 안내도 멈춤(기억한 길은 그대로)
        if (SinhogiEngine.chatneunJung) SinhogiEngine.chatgiKkeugi()
        GanpanAllim.kkeut()
        Kamera.modukkeugi(false)   // 문 찾기·글자 읽기·사람 감지 같은 카메라 눈도 멈춤
        MunIkkeulgi.meomchugi()    // 2.38.0 문까지 이끌기도 멈춤
        for (f in ArrayList(meomchumHooks)) try { f() } catch (e: Exception) {}
        Sori.meomchugi()
        // 2.516.11 (이사장님 12-28 0시 21분) 멈춘 뒤 커서를 편집 칸으로 옮기지 않고 편집창·자판을 닫음(아이폰과 같음)
        GilChatgiSae.kanEuro = false; GilChatgiSae.pyeonjipDatgi = true; GilChatgiSae.meomchumKkeutTtae = System.currentTimeMillis()
        MalHagi.hwalseong?.get()?.cheotHwamyeonEuro(null)
        Girok.namgi("haneunil_meomchum")
        Sori.mal("하던 일을 멈췄습니다. 어디로 가실까요?")
    }

    /** 목적지를 정하고 걸어가기(위성 안내)
     *  2.109.0 jeomHwakin: 점지도가 있는지 이미 살폈는가(점지도 엔진이 살핀 뒤 부를 때만 참) — 거짓이면 먼저 점지도를 살핌(아이폰 2.144.0과 같음) */
    fun georeoGagi(j: Jangso, jeomHwakin: Boolean = false) {
        if (HeorakAllim.annaeMakgi()) return   // 2.77.0 위치 없이는 시작하지 않음
        if (!jeomHwakin) {
            georeoGagiBoda(j) { q -> if (q != null) YeojeongMal.jeomMureumAllim(q) }
            return
        }
        saeMokjeokJunbi()
        yj.jeonghagi(Mokjeok(j.ireum, j.lat, j.lon, j.juso))
        georeoGagi(true)
    }

    /** 목적지를 정하고 차에 탐 */
    fun chaTagi(j: Jangso) {
        if (HeorakAllim.annaeMakgi()) return   // 2.77.0 위치 없이는 시작하지 않음
        saeMokjeokJunbi()
        yj.jeonghagi(Mokjeok(j.ireum, j.lat, j.lon, j.juso))
        chaTatda()
    }

    /** 2.60.0 (261017-A48, 이사장님 승인 2026-10-17) 목적지를 정하고 기차·배로 — 목적지 화면의 「기차로 가기」·「배로 가기」
     *  (부산역을 목적지로 정하고 기차가 없어 차로 가기를 누르셔야 했던 일) */
    fun talgeotRoGagi(j: Jangso, t: Talgeot) {
        if (HeorakAllim.annaeMakgi()) return   // 2.77.0 위치 없이는 시작하지 않음
        saeMokjeokJunbi()
        yj.jeonghagi(Mokjeok(j.ireum, j.lat, j.lon, j.juso))
        talgeotBarojapgi(t)
    }

    /** 2.60.0 (261017-A48, 이사장님 승인 2026-10-17) 차로 정하셨는데 기차역 근처에서 먼 기차역으로 가시면 기차인지 한 번 여쭙고 탈것 목록을 펼쳐 둠 */
    private var gichaMuleunYeojeong = 0L
    private fun gichaYeokMutgi() {
        val y = yj.jigeum ?: return
        if (y.talgeot != Talgeot.CHA || gichaMuleunYeojeong == y.sijak) return
        val w = Wichi.jigeum ?: return
        val yeok = GichaYeok.gichaInga(w.lat, w.lon, y.mokjeok.ireum, y.mokjeok.lat, y.mokjeok.lon) ?: return
        gichaMuleunYeojeong = y.sijak
        yj.talgeotMokrokPyeolgi(true)
        Girok.namgi("gicha_mureum", mapOf("yeok" to yeok))
        main.postDelayed({
            if (yj.jigeum?.talgeot == Talgeot.CHA)
                malHagi("${yeok}역 근처에서 먼 기차역으로 가십니다. 기차를 타셨습니까? 기차이시면 바로 아래 탈것 목록에서 기차를 타고 있습니다를 누르시거나 기차 탔어라고 말씀해 주십시오.")
        }, 4000)
    }

    /** 목적지를 정하고 지하철로 — 먼저 타는 역 출구까지 걷는 안내 */
    fun jihacheolGagi(j: Jangso, g: JihaGil, malEopsi: Boolean = false) {
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.jeonghagi(Mokjeok(j.ireum, j.lat, j.lon, j.juso))
        yj.jihaNoki(g)
        yj.talgeotJeonghagi(Talgeot.JIHACHEOL, true)
        yj.danggyeBakkugi(Danggye.TANEUN_GOT_KKAJI)
        dasiSijak()
        if (malEopsi) return
        // 2.516.7 (12-26 열차 안에서 옥수역까지 1.3킬로미터를 걸으라 한 일, 아이폰과 같음)
        if (Wichi.tagoGaneunJung) {
            Girok.namgi("jiha_tagoitda")
            malHagi("빠르게 움직이고 계셔서 걷는 안내는 하지 않습니다. 이미 열차를 타셨으면 지하철 탔어라고 말씀해 주십시오. 역으로 가시는 중이면 내리신 뒤에 역까지 안내합니다.")
            return
        }
        malHagi("${g.ipgu.ireum}까지 위성으로 걷는 안내를 시작합니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오.")   // 261201 이사장님 결정 「2」 위성 걷기는 시작할 때 꼭 알림
        NunGwanri.georeumTteugi("geotgi")   // 2.516.14 할일장 50 걸을 때는 카메라 눈을 뜸
        jigeumBoda()
    }

    /** 목적지를 정하고 버스로 — 먼저 정류장까지 걷는 안내 */
    fun beoseuGagi(j: Jangso, jr: Jeongryujang) {
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.jeonghagi(Mokjeok(j.ireum, j.lat, j.lon, j.juso))
        yj.beoseuNoki(BeoseuGil(jr, false))
        yj.talgeotJeonghagi(Talgeot.BEOSEU, true)
        yj.danggyeBakkugi(Danggye.TANEUN_GOT_KKAJI)
        dasiSijak()
        malHagi("${jr.ireum} 정류장까지 위성으로 걷는 안내를 시작합니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오.")
        NunGwanri.georeumTteugi("geotgi")   // 2.516.14 할일장 50 걸을 때는 카메라 눈을 뜸
        jigeumBoda()
    }

    /** 버스에 탔습니다 */
    fun beoseuTatda() {
        mokBaro()
        if (yj.jigeum == null) return
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 지하철 안내·열차 탐 살피기를 멈춤(버스 흔들림을 "열차가 움직이는 것 같습니다"로 보지 않게)
        JihacheolEngine.meomchugi()
        yj.talgeotJeonghagi(Talgeot.BEOSEU, true)
        yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
        dasiSijak()
        malHagi("버스 안 안내를 시작합니다.")
        BeoseuTagi.tanHu()
        jigeumBoda()
    }

    /** 탈것 바로잡기 — 바로잡은 것이 가장 앞섬 */
    fun talgeotBarojapgi(t: Talgeot) {
        if (t != Talgeot.GEOREUM) mokBaro()
        val y0 = yj.jigeum ?: return
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 찾던 지하철 길이 늦게 돌아와 바로잡으신 것을 덮지 않게 세대 번호를 올림
        JihacheolEngine.sedaeOllim()
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 지하철·버스·기차·고속버스·걸음으로 바로잡으시면 콜 차 못 박기를 풂(아이폰과 같음)
        //   (지하철로 바로잡아도 콜 차로 남아 "차에 타셨습니다"라 하고 탈것 판단이 다시 차로 기울던 일)
        if (t != Talgeot.CHA) ChaBureugi.kolPulgi("barojapgi")
        // 2.32.0 지하철로 바로잡으시면 — 지하철 길을 찾아 타고 가는 중의 역 알림으로(아이폰과 같음)
        if (t == Talgeot.JIHACHEOL) {
            jihacheolBarojapgi(y0)
            TalgeotGamji.barojapgi(t)
            return
        }
        // 2.31.0 (261009-A19, 이사장님 승인 2026-10-09, 아이폰 2.44.0과 같게) 전에는 이름표만 바꾸고 돌던 지하철 안내를 그대로 두었음 —
        //   차·기차·고속버스로 바로잡으시면 지하철·버스 안내를 멈추고 곧바로 탄 안내로 넘어감
        // 2.32.0 버스로 바로잡으셔도 같게(지하철 안내 중 버스로 바로잡으면 이름표만 바뀌고 역 알림이 이어지던 일)
        if (t != Talgeot.CHA && t != Talgeot.GICHA && t != Talgeot.GOSOKBEOSEU && t != Talgeot.BEOSEU && t != Talgeot.SEONBAK) {
            yj.talgeotBarojapgi(t)
            TalgeotGamji.barojapgi(t)
            malHagi("${t.ireum}로 알겠습니다.")
            return
        }
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.jihaNoki(null)
        yj.beoseuNoki(null)
        yj.talgeotBarojapgi(t)
        yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
        dasiSijak()
        malHagi("${t.ireum}로 알겠습니다. ${t.ireum} 안 안내를 시작합니다.")
        Girok.namgi("barojapgi_tal", mapOf("tal" to t.raw))
        TalgeotGamji.barojapgi(t)   // 2.32.0 탈것 알아채기에도 알림(안내는 다시 바꾸지 않음)
        jigeumBoda()
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 지하철로 바로잡으심 — 지하철 길이 있으면 역 알림을, 없으면 타고 가는 중으로 길을 찾아 역 알림 */
    private fun jihacheolBarojapgi(y: Yeojeong) {
        Girok.namgi("barojapgi_tal", mapOf("tal" to Talgeot.JIHACHEOL.raw))
        val g = y.jiha
        if (g != null && !g.kkeutnam && (y.danggye == Danggye.TANEUN_GOT_KKAJI || y.danggye == Danggye.TANEUN_JUNG)) {
            yj.talgeotBarojapgi(Talgeot.JIHACHEOL)
            JihacheolEngine.jadongPulgi()   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 바로잡으신 지하철은 땅 위 구간에서 차로 되돌리지 않음(아이폰과 같음)
            if (y.danggye == Danggye.TANEUN_JUNG && JihacheolEngine.dolgo) malHagi("지하철로 알겠습니다.")
            else JihacheolEngine.tatda(false)
            return
        }
        jeomKkeut()
        GanpanAllim.kkeut()
        yj.jihaNoki(null)
        yj.beoseuNoki(null)
        yj.talgeotBarojapgi(Talgeot.JIHACHEOL)
        yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
        dasiSijak()
        malHagi("지하철로 알겠습니다. 지하철 길을 찾습니다.")
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 이용자가 바로잡으신 지하철 — 짐작 안내가 아니므로 jadong = false(아이폰과 같음)
        JihacheolEngine.jungganSijak(y.mokjeok.jangso, false) { ok, mal ->
            if (ok) Girok.namgi("barojapgi_jihacheol")
            // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 역 안내를 못 시작하면 차 안내로 넘어가지 않고 타신 역을 여쭘
            else tanYeokMutgi(if (mal == JihacheolEngine.TAN_YEOK_MUREUM) "" else mal)
        }
    }

    /** 2.106.0 (261126, 아이폰 2.141.0과 같음) 걸어서 가기에 너무 먼 곳(10킬로미터 넘게)은 한 번 여쭙고, 1분 안에 다시 걸어서 가자고 하셔야 시작함 */
    private var meonGilMureun = 0L
    /** 2.504.0 (261212) 이용자가 「걸어서」, 「걷자」, 「도보」라고 말씀하신 때 — 2분 안이면 멀어도 곧바로 걷기 안내(점지도를 먼저 살피는 동안도 넉넉하게, 아이폰과 같음) */
    var georeoMalTtae = 0L
    /** 2.109.0 (261126 이사장님 지시 「앞으로 어디서든 안내가 시작되면 점지도가 있는지를 먼저 확인하고 없을 때만 위성을 연결」, 아이폰 2.144.0과 같음)
     *  걷는 안내는 어느 길로 시작하든 이 관문을 지남 — 점지도를 살피지 않고 왔으면 먼저 점지도 엔진에 넘김 */
    fun georeoGagi(jeomHwakin: Boolean = false) {
        val yy = yj.jigeum ?: return
        if (!jeomHwakin && !JeomEngine.georeoJung && JeomEngine.muleum == null && !JeomEngine.bulleoneun) {
            val j = Jangso(yy.mokjeok.ireum, yy.mokjeok.juso, yy.mokjeok.lat, yy.mokjeok.lon)
            Girok.namgi("jeom_gwanmun", mapOf("mok" to j.ireum))
            georeoGagiBoda(j) { q -> if (q != null) YeojeongMal.jeomMureumAllim(q) }
            return
        }
        var meon = yy.yegeori ?: 0.0
        Wichi.jigeum?.let { w -> meon = Wichi.geori(w.lat, w.lon, yy.mokjeok.lat, yy.mokjeok.lon) }
        // 2.504.0 (261212, 이사장님 말씀 「길눈의 기준은 3킬로로 해 놓고 항상 다르게 요청해도 즉시 받아들일 수 있도록」, 아이폰과 같음)
        //   3킬로미터가 넘으면 걷기 대신 지하철·버스 길을 여쭘. 「걸어서 가자」라고 또렷이 말씀하신 때(2분 안)만 멀어도 곧바로 걷기
        //   (12-12 08:51 16킬로미터 식당을 다시 고르시자 20킬로미터 걷는 길을 시작했던 일)
        if (meon > 3_000) {
            val km = Math.round(meon / 100) / 10.0
            val kmMal = if (km >= 10) "${Math.round(km)}" else String.format(java.util.Locale.KOREA, "%.1f", km)
            if (System.currentTimeMillis() - georeoMalTtae < 120_000) {
                georeoMalTtae = 0
                Girok.namgi("meon_georeum", mapOf("km" to (meon / 1000).toInt(), "ne" to true))
            } else {
                Girok.namgi("meon_georeum", mapOf("km" to (meon / 1000).toInt(), "ne" to false))
                val j = Jangso(yy.mokjeok.ireum, yy.mokjeok.juso, yy.mokjeok.lat, yy.mokjeok.lon)
                val ap = "${yy.mokjeok.ireum}까지는 ${kmMal}킬로미터라 걷기에는 멉니다. 탈것으로 가는 길을 말씀드립니다. 걸어서 가시려면 걸어서 가자라고 말씀해 주십시오. "
                if (MalHagi.meonGilGyehoek(j, ap)) return
                malHagi("${yy.mokjeok.ireum}까지는 ${kmMal}킬로미터라 걷기에는 멉니다. 지하철이나 버스로 가시려면 교통편 알려 줘, 걸어서 가시려면 걸어서 가자라고 말씀해 주십시오.")
                return
            }
        }
        if (JeomEngine.dochakHam) jeomKkeut()   // 점지도로 닿은 뒤 다시 걸으시면 위성 안내로
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 걸어서 가시면 지하철 안내·열차 탐 살피기를 멈춤(뒤에 버스·차 흔들림을 "열차가 움직이는 것 같습니다"로 보지 않게)
        JihacheolEngine.meomchugi()
        yj.talgeotJeonghagi(Talgeot.GEOREUM, false)
        yj.danggyeBakkugi(Danggye.NAM_EUN_GIL)
        dasiSijak()
        // 2.18.0 흰지팡이 당부, 보폭을 재기 전이면 미터로 안내한다고 알림(이사장님 승인)
        malHagi("위성으로 걷는 안내를 시작합니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오." + (if (Seoljeong.bopokJaem) "" else " 보폭을 아직 재지 않으셔서 걸음 수 대신 미터로 알려 드립니다."))
        NunGwanri.georeumTteugi("geotgi")   // 2.516.14 할일장 50 걸을 때는 카메라 눈을 뜸
        jigeumBoda()
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) barojabeum: 이용자가 차라고 하셨는가 — 지하철 짐작이 빗나가 차 안 안내로 넘어갈 때는 false(아이폰과 같음) */
    private var chaSijakT = 0L   // 2.514.0
    fun chaTatda(mal: String? = null, barojabeum: Boolean = true) {
        mokBaro()
        if (yj.jigeum == null) return
        // 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 기차·배 안에서 목적지를 바꾸시면 차로 덮지 않음(아이폰과 같음)
        val jt = yj.jikimTalgeot
        if (jt != null && mal == null) { jikimRo(jt, "목적지를 바꾸심"); return }
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.jihaNoki(null)
        yj.beoseuNoki(null)
        yj.talgeotJeonghagi(Talgeot.CHA, barojabeum)
        yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
        dasiSijak()
        val m = mal ?: "${Annae.talgeotIreum(Talgeot.CHA)} 안 안내를 시작합니다."   // 2.48.0 부른 콜이면 「복지콜 안 안내」
        if (m.isNotEmpty()) malHagi(m)
        jigeumBoda()
        if (barojabeum) gichaYeokMutgi()   // 2.60.0
    }

    /** 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 점지도 시작점으로 가던 중이면 여정을 마지막 목적지로 되돌림 */
    private fun mokBaro(): Boolean {
        val k = jeomKkeutMok ?: return false
        val s = jeomSijakMok
        jeomKkeutMok = null; jeomSijakMok = null
        // 그사이 다른 곳으로 새로 정하셨으면 묵은 목적지로 되돌리지 않음
        val y = yj.jigeum
        if (y == null || s == null || Wichi.geori(y.mokjeok.lat, y.mokjeok.lon, s.lat, s.lon) >= 1.0) return false
        yj.jeonghagi(Mokjeok(ireum = k.ireum, lat = k.lat, lon = k.lon, juso = k.juso))
        Girok.namgi("jeom_mok_baro", mapOf("mok" to k.ireum.take(20)))
        return true
    }

    /** 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 시작점으로 걷는 중인데 마지막 목적지 100미터 안에 드셨고 시작점보다 가까우면 목적지로 바로 */
    private fun sijakBodaMok(w: Jari, y: Yeojeong): Boolean {
        val k = jeomKkeutMok ?: return false
        if (y.danggye != Danggye.NAM_EUN_GIL || w.georeumChu || w.ochae > 30) return false
        val kd = Wichi.geori(w.lat, w.lon, k.lat, k.lon)
        if (kd > 100 || kd >= Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon) || !mokBaro()) return false
        yj.talgeotJeonghagi(Talgeot.GEOREUM, false)
        yj.danggyeBakkugi(Danggye.NAM_EUN_GIL)
        dasiSijak()
        malHagi("${k.ireum}에 더 가까이 오셨습니다. 점지도 시작점으로 가지 않고 ${k.ireum} 쪽으로 바로 안내합니다.")
        return true
    }

    /** 2.516.9 (할일장 대클 15번, 아이폰과 같음) 화면의 「내렸습니다」 단추 — 시속 20킬로미터가 넘게 달리는 중이면 5초 안에 한 번 더 누르셔야 바꿈 */
    private var naerimDanchuT = 0L
    fun naeryeotdaDanchu() {
        if (naerimHwaginPillyo(false)) return
        naeryeotda()
    }
    /** 2.516.17 (할일장 대클 15번, 이사장님 12-28 21시 19분 「그래」, 아이폰과 같음) 말로 「내렸어」 하셔도 달리는 중이면 한 번 더 여쭘 — 참이면 내리지 말 것 */
    fun naerimHwaginPillyo(malRo: Boolean): Boolean {
        val sok = Wichi.jigeum?.sokdo ?: 0.0
        val now = System.currentTimeMillis()
        if (sok > 5.6 && now - naerimDanchuT > 5000) {
            naerimDanchuT = now
            Girok.namgi("naerim_danchu_hwagin", mapOf("sisok" to (sok * 3.6).toInt(), "mal" to malRo))
            Sori.mal("지금 차가 시속 ${Math.round(sok * 3.6)}킬로미터로 달리는 중입니다. 정말 내리셨으면 5초 안에 " + (if (malRo) "한 번 더 내렸어라고 말씀해 주십시오." else "한 번 더 누르십시오."))
            return true
        }
        naerimDanchuT = 0L
        return false
    }
    fun naeryeotda(jadong: Boolean = false, mal: String? = null) {
        mokBaro()
        if (yj.jigeum == null) return
        JihacheolEngine.meomchugi()
        GanpanAllim.kkeut()   // 창밖 간판 읽기 카메라 끔
        yj.talgeotJeonghagi(Talgeot.GEOREUM, false)
        yj.danggyeBakkugi(Danggye.NAM_EUN_GIL)
        if (!jadong) yj.talgeotMokrokJeopgi()   // 2.60.0 손수 내렸다고 하셨으면 탈것 목록을 접음
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 내리셨으니 콜 차 못 박기를 풀고, 탈것 알아채기도 걸음으로
        ChaBureugi.kolPulgi(if (jadong) "naerim_jadong" else "naerim")
        TalgeotGamji.barojapgi(Talgeot.GEOREUM)
        dasiSijak()
        // 2.48.0 (261015-A36, 이사장님 승인 2026-10-15 「1」) 내리시면 점지도가 있는지 먼저 살핌 — 있으면 바로 문까지, 없으면 방향으로(아이폰 2.77.0과 같음)
        malHagi(mal ?: (if (jadong) "차에서 내리신 것 같습니다. 점지도가 있는지 확인해 드리겠습니다." else "내리셨습니다. 점지도가 있는지 확인해 드리겠습니다."))
        NunGwanri.georeumTteugi("naerim")   // 2.516.14
        Girok.namgi("naerim", mapOf("jadong" to jadong))
        naerimJeomBoda()
    }

    // MARK: 2.48.0 내린 뒤 점지도 살피기
    private var jeomBoneun = false
    private var jeomBoSedae = 0

    private fun naerimJeomBoda() {
        Wichi.wiseongDolligi()
        val y = yj.jigeum
        val w = Wichi.jigeum
        val c = ctx
        if (y == null || w == null || c == null) { jigeumBoda(); return }
        jeomBoSedae += 1
        val sd = jeomBoSedae
        jeomBoneun = true
        val mok = JeomMokjeok(y.mokjeok.ireum, y.mokjeok.juso, y.mokjeok.lat, y.mokjeok.lon)
        Jeomjido.matneunGil(w.lat, w.lon, mok) { m ->
            if (m != null) { main.post { jeomBoKkeut(sd, c, mok, m.second) }; return@matneunGil }
            // 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 바로 걸을 점지도가 없어도, 들를 만한 시작점이 있으면 그곳부터 점지도로
            Jeomjido.mokjeokJeomGil(w.lat, w.lon, mok) { x ->
                main.post {
                    if (x != null && Jeomjido.deulreolManhan(w.lat, w.lon, mok, x.sijak)) {
                        if (sd == jeomBoSedae && jeomBoneun) {
                            jeomBoneun = false
                            Girok.namgi("naerim_jeom", mapOf("iss" to true, "sijak" to true))
                            JeomEngine.sijakKkaji(x.sijak, mok)
                        }
                    } else jeomBoKkeut(sd, c, mok, null)
                }
            }
        }
        main.postDelayed({ jeomBoKkeut(sd, c, mok, null) }, 10000)   // 10초 안에 답이 없으면 방향으로
    }

    private fun jeomBoKkeut(sd: Int, c: android.content.Context, mok: JeomMokjeok, g: List<JeomGugan>?) {
        if (sd != jeomBoSedae || !jeomBoneun) return
        jeomBoneun = false
        if (g != null && g.isNotEmpty()) {
            Girok.namgi("naerim_jeom", mapOf("iss" to true))
            malHagi("점지도가 있습니다. 바로 문까지 안내하겠습니다.")
            JeomEngine.naerinDwiGeotgi(c, mok, g)
        } else {
            Girok.namgi("naerim_jeom", mapOf("iss" to false))
            malHagi("점지도가 아직 없어 위성으로 방향을 안내해 드리겠습니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오.")
            jigeumBoda()
        }
    }

    fun kkeut() {
        jeomKkeut()   // 점지도 따라 걷기도 함께 마침
        JihacheolEngine.meomchugi()
        yj.kkeut()
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 콜 차 못 박기를 풀고, 묵은 탈것 판단을 처음부터
        ChaBureugi.kolPulgi("kkeut")
        TalgeotGamji.saeroSijak()
        yj.talgeotChoGihwa()
        namEunGeori = null
        dasiSijak()
        malHagi("여정을 끝냈습니다.")
        NunGwanri.gamgi("kkeut", georeumDo = true)   // 2.516.14
    }

    /** 2.107.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」, 아이폰 2.142.0과 같음) 여정 계획의 비행기 차례 — 공항까지의 안내를 말없이 끝내고 쉼 */
    fun gyehoekSwim() {
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.kkeut()
        TalgeotGamji.saeroSijak()
        yj.talgeotChoGihwa()
        namEunGeori = null
        dasiSijak()
    }

    // MARK: 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 타신 역 여쭙기·「여기는 ○○역이야」·「틀렸어」

    private var jihaGilEopseumTtae = 0L
    /** 여정마다 타신 역을 여쭌 수(세 번까지) — 여정이 바뀌면(시작 때가 바뀌면) 처음부터 */
    private var jihaMutSu = 0
    private var jihaMutYeojeong = 0L

    /** 타신 역을 여쭙고 마이크를 엶 — 대답은 말로 하기가 tanYeokDap 으로 넘김 */
    fun tanYeokMutgi(apMal: String, chaDo: Boolean = false) {
        jihaGilEopseumTtae = System.currentTimeMillis()
        Girok.namgi("tanyeok_mureum", mapOf("ap" to apMal.take(40)))
        val q = (if (apMal.isEmpty()) "" else "$apMal ") + "지하철 역 안내를 시작하지 못했습니다. 어느 역에서 타셨습니까? 약수역처럼 말씀해 주십시오." + (if (chaDo) " 지하철이 아니면 택시야라고 말씀해 주십시오." else "")
        MalHagi.tanYeokMutgi(q)
    }

    /** 타신 역 대답 — 먼저 지하철 역 이름이 맞는지 보고(맞지 않으면 탈것·차례를 바꾸지 않음), 그 역에서 목적지까지 지하철 길을 찾아
     *  타고 가시는 중이면 곧장 역 알림, 역 가까이(땅속)면 그 역에서 열차를 기다림, 멀면 그 역까지 걷는 안내(아이폰 2.105.0과 같음) */
    fun tanYeokDap(ireum: String, dap: (String, Boolean) -> Unit, mureumDap: Boolean = false) {
        val y0 = yj.jigeum ?: run { dap("가시는 곳을 먼저 말씀해 주십시오. 어디로 가실까요?", true); return }
        val mok = y0.mokjeok.jangso
        val yn = if (ireum.endsWith("역")) ireum else ireum + "역"
        val ho = JihacheolEngine.hoseonHint
        val ieo: (String?) -> Unit = ieo@{ nn ->
            if (nn == null) {
                Girok.namgi("tanyeok_dap", mapOf("yeok" to ireum, "ok" to false, "kkadak" to "역 없음"))
                if (mureumDap) {
                    dap("", false)
                    MalHagi.tanYeokMutgi("${yn}을 지하철 역 자료에서 찾지 못했습니다. 역 이름만 다시 말씀해 주십시오.")
                } else {
                    dap("${yn}을 지하철 역 자료에서 찾지 못했습니다.", false)
                }
                return@ieo
            }
            val n: String = nn
            dap("${n}역에서 가는 지하철 길을 찾습니다.", false)
            val y = yj.jigeum ?: return@ieo
            val tagoIt = y.danggye == Danggye.TANEUN_JUNG || (TalgeotGamji.majimakTalgeot > 0 && System.currentTimeMillis() - TalgeotGamji.majimakTalgeot < 60_000)
            if (tagoIt) {
                // 차례를 먼저 타고 가는 중으로 — TalgeotGamji.barojapgi 가 탈것 바뀜(talgeotBakkwim)을 곧바로 부르므로 그 전에 차례·탈것을 맞춰 둠
                if (y.danggye != Danggye.TANEUN_JUNG) yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
                if (y.talgeot != Talgeot.JIHACHEOL || !y.barojabeum) yj.talgeotBarojapgi(Talgeot.JIHACHEOL)
                TalgeotGamji.barojapgi(Talgeot.JIHACHEOL)
                JihacheolEngine.jungganSijak(mok, false, n) { ok, mal ->
                    if (ok) { jihaMutSu = 0; Girok.namgi("tanyeok_dap", mapOf("yeok" to n, "ok" to true)) }
                    else tanYeokMutgi(if (mal == JihacheolEngine.TAN_YEOK_MUREUM) "" else "$mal 역 이름을 다시 말씀해 주십시오.")
                }
                return@ieo
            }
            JihacheolEngine.gilChatgi(mok, null, n, ho) { gg, k ->
                if (gg == null) { tanYeokMutgi("$k 역 이름을 다시 말씀해 주십시오."); return@gilChatgi }
                val g = gg.copy(ipgu = Jangso(gg.from + "역", "", gg.ipgu.lat, gg.ipgu.lon))
                // 역 가까이(300미터 안)이거나 땅속이면 그 역에서 열차를 기다리고, 멀면 그 역까지 걷는 안내
                val w = Wichi.jigeum
                val gakkai = TalgeotGamji.jiha || g.ipgu.lat == 0.0 || w == null || w.jjimjak ||
                    Wichi.geori(w.lat, w.lon, g.ipgu.lat, g.ipgu.lon) < 300
                Girok.namgi("tanyeok_dap", mapOf("yeok" to n, "ok" to true, "gidarim" to gakkai))
                jihaMutSu = 0
                if (gakkai) {
                    jihacheolGagi(mok, g, malEopsi = true)
                    JihacheolEngine.ipguDochak()
                } else {
                    jihacheolGagi(mok, g)
                }
            }
        }
        JihacheolEngine.yeokIreum(ireum, ho) { n0 ->
            if (n0 == null && ho != null) JihacheolEngine.yeokIreum(ireum) { n -> ieo(n) } else ieo(n0)
        }
    }

    /** 「여기는 ○○역이야」 — 지하철 안이면 그 역으로 맞추고, 아니면 그 역 자리를 지금 자리로 */
    fun jariBarojapgi(ireum0: String, hoseon: String? = null, dap: (String, Boolean) -> Unit) {
        val ireum = MalHagi.yeokByeolching(ireum0)   // 2.516.9 「고속버스 터미널」→「고속터미널」(아이폰과 같음)
        val m = JihacheolEngine.yeokMatchugi(ireum)
        if (m != null) { dap("알겠습니다. $m", false); return }
        // 2.502.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 지하철 길로 가는 중인데 열차에 탄 것을 아직 알아채지 못했을 때 —
        //   말씀하신 역이 가는 길에 지나는 역이면 열차에 타신 것으로 보고 그 역부터 역 알림, 가는 길에 없는 역이면 그 역에서 다시 길을 찾음
        val yt = yj.jigeum
        val gt = yt?.jiha
        if (yt != null && gt != null && yt.danggye == Danggye.TANEUN_GOT_KKAJI && !JihacheolEngine.dolgo) {
            val n = JihacheolEngine.ireum(ireum)
            if (gt.jina.any { JihacheolEngine.ireum(it) == n }) {
                Girok.namgi("jari_tam", mapOf("yeok" to n))
                JihacheolEngine.tatda(false)
                val m2 = JihacheolEngine.yeokMatchugi(ireum)
                if (m2 != null) { dap("알겠습니다. 열차에 타신 것으로 봅니다. $m2", false); return }
            } else if (JihacheolEngine.ireum(gt.from) != n) {
                Girok.namgi("jari_tam", mapOf("yeok" to n, "gil_bakk" to true))
                tanYeokDap(ireum, dap)
                return
            }
        }
        val y = yj.jigeum
        if (y != null && y.danggye == Danggye.TANEUN_JUNG && yj.talgeot == Talgeot.JIHACHEOL) {
            // 타고 계신 호선(가는 길의 호선, 말씀하신 호선)에 없는 역이면 길을 버리지 않고 다시 여쭘 — 「6호선 용산역」처럼 없는 역으로 길을 바꾸지 않게
            val hoDeul = HashSet<String>()
            y.jiha?.gugan?.forEach { if (it.hoseon.isNotEmpty()) hoDeul.add(it.hoseon) }
            JihacheolEngine.hoseonHint?.let { hoDeul.add(it) }
            val hoList = hoDeul.sorted()
            val kkeut: (Boolean) -> Unit = { itda ->
                val yn = if (ireum.endsWith("역")) ireum else ireum + "역"
                if (!itda) {
                    Girok.namgi("jari_barojapgi", mapOf("mal" to ireum, "eopseum" to hoList.joinToString(",")))
                    dap("", false)
                    MalHagi.tanYeokMutgi("${yn}은 지금 타신 ${hoList.joinToString(", ")}에 없습니다. 지나신 역이나 다음 역 이름을 말씀해 주십시오.")
                } else {
                    // 가는 길에 없는 역 — 그 역에서 다시 길을 찾음(새 길을 찾은 뒤에 바꿈, 못 찾으면 지금 길을 그대로 둠)
                    tanYeokDap(ireum, dap)
                }
            }
            if (hoList.isEmpty()) { kkeut(true); return }
            fun bogi(k: Int) {
                if (k >= hoList.size) { kkeut(false); return }
                JihacheolEngine.yeokIreum(ireum, hoList[k]) { n -> if (n != null) kkeut(true) else bogi(k + 1) }
            }
            bogi(0)
            return
        }
        // 역 이름만 받음(엉뚱한 곳으로 자리를 옮기지 않게)
        val motChatgi = { dap("${ireum}역을 지하철 역 자료에서 찾지 못했습니다. 역 이름을 다시 말씀해 주십시오.", false) }
        val ieo: (String?) -> Unit = { n ->
            if (n == null) motChatgi()
            else Chatgi.jangso(n + "역") { l ->
                val j = l?.firstOrNull { it.ireum.contains(n) }
                val w = Wichi.jigeum
                // 2.502.0 (261207, 아이폰과 같음) 지금 짐작하는 자리에서 30킬로미터 넘게 떨어진 같은 이름 역이면 옮기지 않고 다시 여쭘
                val d = if (j != null && w != null) Wichi.geori(w.lat, w.lon, j.lat, j.lon) else 0.0
                if (j == null) motChatgi()
                else if (d > 30000) {
                    Girok.namgi("jari_barojapgi", mapOf("mal" to ireum, "ireum" to j.ireum, "meolm" to d.toInt()))
                    dap("${JidoAllim.eun(j.ireum)} 지금 계신 곳에서 ${(d / 1000).toInt()}킬로미터 떨어진 역이라 자리를 옮기지 않았습니다. 호선과 역 이름을 함께 말씀해 주십시오.", false)
                }
                else {
                    Wichi.sonJariNoki(j.lat, j.lon)
                    Girok.namgi("jari_barojapgi", mapOf("mal" to ireum, "ireum" to j.ireum, "la" to j.lat, "lo" to j.lon))
                    dap("알겠습니다. 지금 자리를 ${j.ireum}${Annae.ro(j.ireum)} 맞췄습니다. 위성이 다시 잡히면 위성 자리로 이어 갑니다.", false)
                }
            }
        }
        JihacheolEngine.yeokIreum(ireum, hoseon ?: JihacheolEngine.hoseonHint) { n0 ->
            // 2.502.0 (261207, 아이폰과 같음) 호선을 말씀하셨는데 그 호선에 없는 역이면 다른 호선의 같은 이름 역으로 옮기지 않고 다시 여쭘
            if (n0 == null && hoseon != null) {
                Girok.namgi("jari_barojapgi", mapOf("mal" to ireum, "eopseum" to hoseon))
                dap("${hoseon}에는 ${ireum}역이 없습니다. 역 이름을 다시 말씀해 주십시오.", false)
            } else if (n0 == null) JihacheolEngine.yeokIreum(ireum) { n -> ieo(n) } else ieo(n0)
        }
    }

    /** 「틀렸어」 — 무엇을 하고 있든 「알겠습니다」라고 하고 바로 앞 단계로 되돌림 */
    fun doedolligi() {
        val d = yj.doedolimKkeonaegi()
        if (d == null) {
            Girok.namgi("doedolim", mapOf("eopseum" to true))
            malHagi("알겠습니다. 되돌릴 앞 단계가 없습니다. 무엇이 틀렸는지 말씀해 주십시오.")
            return
        }
        jeomKkeut()
        JihacheolEngine.meomchugi()
        GanpanAllim.kkeut()
        ChaGeodeul.kkeut()
        JidoAllim.kkeut()   // 2.88.0
        JidoGeot.kkeut()
        yj.doedolligi(d)
        dasiSijak()
        val y = yj.jigeum
        if (y == null) {
            TalgeotGamji.saeroSijak()
            malHagi("알겠습니다. 앞 단계로 되돌렸습니다. 지금은 가시는 여정이 없습니다. 어디로 가실까요?")
            return
        }
        // 타고 가는 중으로 되돌린 때만 탈것 알아채기에 알림 — 다른 차례에서 알리면 저절로 「열차가 움직이는 것 같습니다」 같은 안내가 나감(아이폰과 같음)
        if (y.danggye == Danggye.TANEUN_JUNG) TalgeotGamji.barojapgi(y.talgeot) else TalgeotGamji.saeroSijak()
        // 지하철 길이 있으면 역 알림을 이어 감
        if (y.jiha != null) JihacheolEngine.ieoGagi()
        val tn = Annae.talgeotIreum(y.talgeot)
        var m = "알겠습니다. 앞 단계로 되돌렸습니다. ${y.mokjeok.ireum}까지 "
        m += when (y.danggye) {
            Danggye.TANEUN_JUNG -> "$tn${Annae.eulReul(tn)} 타고 가시는 중입니다."
            Danggye.TANEUN_GOT_KKAJI -> "$tn${Annae.eulReul(tn)} 타는 곳으로 가시는 중입니다."
            Danggye.NAM_EUN_GIL -> "걸어서 가시는 중입니다."
            Danggye.EOTTEOKE -> "어떻게 가실지 정할 차례입니다."
            Danggye.DOCHAK -> "도착하셨습니다."
        }
        val g = y.jiha
        if (y.danggye == Danggye.TANEUN_JUNG && g != null && !g.kkeutnam) m += " " + JihacheolEngine.hyeonhwang()
        malHagi(m)
        jigeumBoda()
    }

    /** 지금 어떻게 가고 있습니까 */
    fun hyeonhwang() {
        // 점지도를 따라 걷는 중이면 점지도의 남은 거리
        if (JeomEngine.georeoJung) { JeomEngine.jigeumEodiDeutgi(); return }
        val y = yj.jigeum ?: run { jigeumJari(); return }
        val mok = y.mokjeok.ireum
        if (y.danggye == Danggye.TANEUN_JUNG && yj.talgeot == Talgeot.SEONBAK) { TalgeotJikimi.jigeumBaeJari(); return }   // 2.36.0
        if (y.danggye == Danggye.DOCHAK) {
            malHagi("${mok}에 도착했습니다. 여정을 끝내시려면 여정 끝내기를 누르십시오.")
            return
        }
        val b = y.beoseu
        if (b != null && y.danggye == Danggye.TANEUN_GOT_KKAJI) {
            malHagi(if (b.dochak) "${b.jeongryujang.ireum} 정류장에 닿았습니다. 버스에 타시면 저절로 버스 안 안내로 바뀝니다."
                else "${b.jeongryujang.ireum} 정류장까지 걸어가는 중입니다.")
            return
        }
        if (y.jiha != null && (y.danggye == Danggye.TANEUN_GOT_KKAJI || y.danggye == Danggye.TANEUN_JUNG)) {
            malHagi(JihacheolEngine.hyeonhwang())
            return
        }
        val geotna = y.danggye != Danggye.TANEUN_JUNG
        val tn = Annae.talgeotIreum(yj.talgeot)   // 2.48.0 부른 콜이면 그 이름으로
        var m = "${mok}까지 " + (if (geotna) "걸어서" else tn + Annae.ro(tn)) + " 가는 중입니다."
        val w = Wichi.jigeum
        if (w != null) {
            val d = Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
            m += " 남은 거리 ${gm(d)}"
            if (geotna) {
                m += Annae.sigyeMal(sigye(w, y.mokjeok.lat, y.mokjeok.lon)) + "."
            } else {
                m += "."
                if (majimakGil.isNotEmpty()) m += " 지금 달리는 길은 ${majimakGil}입니다."
            }
        } else {
            m += " 아직 위치를 잡는 중입니다."
        }
        malHagi(m)
    }

    /** 지금 내 자리 듣기 — 도로명 주소와 가까운 출구·건물, 위성 오차, 날씨 한 마디(아이폰 jigeumJari) */
    fun jigeumJari() {
        if (yj.jigeum?.danggye == Danggye.TANEUN_JUNG && yj.talgeot == Talgeot.SEONBAK) { TalgeotJikimi.jigeumBaeJari(); return }   // 2.36.0 배 안이면 바다 위 자리
        // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 지하철 안에서는 위성 대신 지나온 역으로 지금 자리를 말씀드림
        val yy = yj.jigeum
        val yg = yy?.jiha
        if (yy != null && yy.danggye == Danggye.TANEUN_JUNG && yg != null && !yg.kkeutnam) {
            malHagi(JihacheolEngine.hyeonhwang() + " 역이 다르면 여기는 삼각지역이야처럼 말씀해 주십시오.")
            Girok.namgi("jari_mal", mapOf("mal" to "지하철 역", "jiha" to true))
            return
        }
        if (yy != null && yy.danggye == Danggye.TANEUN_JUNG && yy.jiha == null && yj.talgeot == Talgeot.JIHACHEOL) {
            malHagi("지하철 안이라 위성이 닿지 않아 지금 자리를 알 수 없습니다. 타신 역이나 지금 역을 말씀해 주시면 그 역에서부터 알려 드립니다.")
            Girok.namgi("jari_mal", mapOf("mal" to "지하철 길 없음", "jiha" to true))
            return
        }
        // 2.73.0 (261024-A61) 와이파이로 짐작한 자리는 지금 자리로 단정하지 않음 — 신내차량기지를 「오차 16미터」로 말씀드린 일
        val wj = Wichi.jigeum
        if (wj != null && wj.jjimjak) {
            val gi = Wichi.majimakMideum
            var m = "위성이 닿지 않는 곳이라 지금 자리를 확실히 알 수 없습니다."
            val now = System.currentTimeMillis()
            if (gi != null && now - gi.ttae < 3 * 3600 * 1000L) {
                val bun = ((now - gi.ttae) / 60_000L).toInt()
                m += " 위성으로 마지막 확인한 것은 ${if (bun < 1) "방금" else "${bun}분 전"}입니다."
            }
            m += " 여기는 약수역이야처럼 말씀해 주시면 그 자리로 맞추겠습니다."
            Girok.namgi("jari_mal", mapOf("mal" to "짐작 자리", "oc" to wj.ochae.toInt(), "la" to wj.lat, "lo" to wj.lon, "jjimjak" to true))
            malHagi(m)
            return
        }
        val w = Wichi.jigeum
        if (w == null) {
            malHagi(if (!Wichi.heorakItda) "위치 허락이 없어 자리를 알 수 없습니다. 폰 설정의 앱, 길눈, 권한에서 위치를 허용해 주십시오."
                else "아직 위치를 잡는 중입니다. 잡히면 다시 눌러 주십시오.")
            return
        }
        malHagi("지금 자리를 알아보는 중입니다.", MalGeup.JEONGBO)
        // 2.40.0 (261014-A28, 이사장님 승인 2026-10-14) 가까운 버스정류장(이름·번호)도 함께 받음
        var o0: JSONObject? = null
        var jr0: List<Jeongryujang>? = null
        var nal = ""
        var nam = 3
        var han = false
        val majimak: () -> Unit = {
            if (!han && nam <= 0) {
                han = true
                // 2.73.0 (261024-A61, 아이폰 2.105.0과 같음) 1분 넘게 새로 잡히지 않은 자리면 언제 확인한 자리인지 먼저 밝힘
                val nai = System.currentTimeMillis() - w.ttae
                val m = (if (nai > 60_000L && !w.sonJari) "${maxOf(1L, nai / 60_000L)}분 전에 확인한 자리입니다. " else "") + jariMalMandeulgi(o0, w, jr0)
                // 2.40.0 무엇을 말씀드렸는지 그대로 남김(10/13 오금역 — 들으신 말을 기록으로 확인할 수 없었음)
                Girok.namgi("jari_mal", mapOf("mal" to m, "oc" to w.ochae.toInt(), "la" to w.lat, "lo" to w.lon))
                malHagi(m + (if (nal.isEmpty()) "" else " 날씨는 $nal."))
            }
        }
        Chatgi.jarimalJson(w.lat, w.lon) { o -> o0 = o; nam--; majimak() }
        Beoseu.gakkaun(w.lat, w.lon) { l -> jr0 = l; nam--; majimak() }
        Nalssi.mal { n -> nal = n; nam--; majimak() }
        main.postDelayed({ nam = 0; majimak() }, 12000)
    }

    // MARK: 2.40.0 출구·정류장 한마디 (빌드 261014-A28, 이사장님 승인 2026-10-14 「그래 수정하고 또 수정하자」, 아이폰 2.68.0과 같음)
    // 10/13 오금역 — 「오금역 3호선 1번출구」가 3번 출구로 들렸고, 1번·2번 출구가 15미터 사이인데 위성 오차 14미터에도 한 출구만 말했으며,
    // 바로 옆 버스정류장 이름과 번호를 말하지 않아 나비콜 기사님이 몇 바퀴를 도셨음.

    /** 「오금역 1번 출구」 → ("오금역", "1번 출구") */
    fun chulguNanum(n: String): Pair<String, String> {
        val m = Regex("""\s*(\d+)번\s*출구$""").find(n) ?: return Pair(n, "")
        return Pair(n.substring(0, m.range.first).trim(), "${m.groupValues[1]}번 출구")
    }

    /** 출구 말 — gisa: 기사님·상담원께 드릴 말(시계 방향 없이) */
    fun chulguMal(o: JSONObject?, w: Jari, gisa: Boolean = false): String? {
        if (o == null) return null
        val c = o.optJSONObject("chulgu") ?: return null
        val raw = Jeomjido.gul(c, "ireum")
        if (raw.isEmpty()) return null
        // 옛 서버 답에도 호선이 섞이지 않게 한 번 더 걸러 냄
        val n1 = raw.replace(Regex("""\s+(\d+호선|[가-힣A-Za-z]+선)\s*(?=\d+번)"""), " ").replace("번출구", "번 출구")
        var d1 = Jeomjido.su(c, "meter") ?: 0.0
        var s1 = 0
        val la = Jeomjido.su(c, "lat")
        val lo = Jeomjido.su(c, "lon")
        if (la != null && lo != null && la != 0.0) { d1 = Wichi.geori(w.lat, w.lon, la, lo); s1 = sigye(w, la, lo) }
        val c2 = o.optJSONObject("chulgu2")
        if (c2 != null) {
            val n2 = Jeomjido.gul(c2, "ireum")
            val la2 = Jeomjido.su(c2, "lat")
            val lo2 = Jeomjido.su(c2, "lon")
            if (n2.isNotEmpty() && la2 != null && lo2 != null && la2 != 0.0) {
                val d2 = Wichi.geori(w.lat, w.lon, la2, lo2)
                if (d2 <= 60 && d2 - d1 <= max(15.0, w.ochae * 1.5)) {   // 10/13 오금역 — 오차 14미터, 1번 12미터·2번 27미터에서 둘 다 말하도록
                    val (y1, b1) = chulguNanum(n1)
                    val (y2, b2) = chulguNanum(n2)
                    val gat = y1 == y2 && b1.isNotEmpty() && b2.isNotEmpty()
                    val sai = if (gat) "$y1 ${b1}와 $b2 사이" else "${n1}와 $n2 사이"
                    val jjok = if (gat) b1 else n1
                    if (gisa) return "$sai, $jjok 쪽"
                    return "$sai, $jjok 쪽으로 ${Annae.geoMal(d1)}${Annae.sigyeMal(s1)}. 위성 오차가 약 ${max(1, w.ochae.toInt())}미터라 ${if (gat) b2 else n2}일 수도 있습니다"
                }
            }
        }
        if (gisa) return if (d1 <= 15) "$n1 앞" else "${n1}에서 ${Annae.geoMal(d1)} 떨어진 곳"
        return "${n1}에서 ${Annae.geoMal(d1)}${Annae.sigyeMal(s1)}"
    }

    /** 가까운 버스정류장 말 — 150미터 안에서 가장 가까운 한 곳(이름, 정류장 번호 한 자씩, 시계 방향과 거리) */
    fun jeongryuMal(jr: List<Jeongryujang>?, w: Jari, gisa: Boolean = false): String? {
        if (jr.isNullOrEmpty()) return null
        val g = jr.map { it to Wichi.geori(w.lat, w.lon, it.lat, it.lon) }.minByOrNull { it.second } ?: return null
        val j = g.first
        val d = g.second
        if (d > 150 || j.ireum.isEmpty()) return null
        val nm = j.ireum.replace(".", " ")
        val bh = if (j.no.isEmpty()) "" else "정류장 번호 " + j.no.toCharArray().joinToString(" ")
        if (gisa) return "버스정류장 $nm" + (if (bh.isEmpty()) "" else ", $bh") + " 근처"
        val s = sigye(w, j.lat, j.lon)
        return "가까운 버스정류장은 $nm" + (if (bh.isEmpty()) "" else ", $bh") + ", " + (if (s == 0) "" else "${s}시 방향 ") + Annae.geoMal(d)
    }

    /** 콜 상담원·기사님께 드릴 타는 곳 — 출구와 버스정류장(못 받으면 빈 말, 5초 안) */
    fun taneunGotMal(kkeut: (String) -> Unit) {
        val w = Wichi.jigeum ?: run { kkeut(""); return }
        var o0: JSONObject? = null
        var jr0: List<Jeongryujang>? = null
        var nam = 2
        var han = false
        val majimak: () -> Unit = {
            if (!han && nam <= 0) {
                han = true
                kkeut(listOfNotNull(chulguMal(o0, w, true), jeongryuMal(jr0, w, true)).joinToString(", "))
            }
        }
        Chatgi.jarimalJson(w.lat, w.lon) { o -> o0 = o; nam--; majimak() }
        Beoseu.gakkaun(w.lat, w.lon) { l -> jr0 = l; nam--; majimak() }
        main.postDelayed({ nam = 0; majimak() }, 5000)
    }

    /** 현 위치정보 말할 내용 — 설정에서 고른 것만(주소, 가까운 곳, 지번, 위성 오차) */
    fun jariMalMandeulgi(o: JSONObject?, w: Jari, jr: List<Jeongryujang>? = null): String {
        val s = AnnaeSeoljeong
        val t = ArrayList<String>()
        if (o != null) {
            val juso = Jeomjido.gul(o, "juso")
            if (s.jariJuso && juso.isNotEmpty()) t.add(juso)
            val jb = Jeomjido.gul(o, "jibeon")
            if (s.jariJibeon && jb.isNotEmpty()) t.add("지번 $jb")
            if (s.jariGot) {
                val c = o.optJSONObject("chulgu")
                val g = o.optJSONObject("gakkaun")
                val cn = c?.let { Jeomjido.gul(it, "ireum") } ?: ""
                val gn = g?.let { Jeomjido.gul(it, "ireum") } ?: ""
                val cm = if (c != null && cn.isNotEmpty()) chulguMal(o, w) else null
                if (cm != null) t.add(cm)   // 2.40.0 호선 뺀 출구, 두 출구가 오차 안이면 둘 다, 시계 방향
                else if (g != null && gn.isNotEmpty()) t.add("${gn}에서 ${(Jeomjido.su(g, "meter") ?: 0.0).toInt()}미터")
                jeongryuMal(jr, w)?.let { t.add(it) }   // 2.40.0 가까운 버스정류장 이름·번호
            }
            val m = Jeomjido.gul(o, "mal")
            if (t.isEmpty() && !s.jariJijeom && !s.jariOcha && m.isNotEmpty()) t.add(m)
        } else if (!s.jariJijeom) {
            t.add("지금 자리 이름을 받지 못했습니다. 통신이 끊겼을 수 있습니다")
        }
        if (s.jariJijeom) Jijeom.mal(w.lat, w.lon)?.let { t.add(it) }
        if (s.jariOcha) t.add("위성 오차 약 ${max(1, w.ochae.toInt())}미터")
        if (t.isEmpty()) t.add("말할 내용이 모두 꺼져 있습니다. 설정 탭의 현 위치정보 말할 내용에서 켜 주십시오")
        return t.joinToString(". ") + "."
    }

    // MARK: 걸어가기에서 점지도 여쭘(묶음 b2 JeomEngine.georeoGagiBoda·muleum 을 부름)

    /** 맞는 점지도가 있으면 "점지도로 걸을까요, 위성으로 걸을까요" 한 번 여쭘(점지도를 먼저 권함). 없으면 곧장 위성 걷는 안내 */
    fun georeoGagiBoda(j: Jangso, mutgi: (String?) -> Unit) {
        JihacheolEngine.meomchugi()
        val c = ctx
        if (c == null) { mutgi(null); georeoGagi(j, true); return }
        JeomEngine.georeoGagiBoda(c, JeomMokjeok(j.ireum, j.juso, j.lat, j.lon), mutgi)
    }

    /** 걷던 점지도·불러오기·여쭘을 말없이 끔(아이폰 JeomEngine.yeojeongKkeut) */
    private fun jeomKkeut() {
        JeomEngine.yeojeongKkeutJeom()
    }

    // MARK: 워치·이어폰

    /** 걸어서 가는 중인가 — 목적지까지 걷거나, 타는 곳까지 걷는 차례 */
    val geonneunJung: Boolean
        get() {
            val y = yj.jigeum ?: return false
            return y.danggye == Danggye.NAM_EUN_GIL || y.danggye == Danggye.TANEUN_GOT_KKAJI
        }

    /** 다음 갈림길 — 가는 쪽(앞쪽 10시~2시) 200미터 안에서 가장 가까운 사거리·갈림길 */
    /** 2.10.0 (261003-W1) 워치 두 번 집기 한 번 — 지금 형편에 맞는 한마디(아이폰 2.41.0 watchJigeumMal 과 같음) */
    fun watchJigeumMal(): String {
        if (JeomEngine.georeoJung) return JeomEngine.daeumMuotMal()
        val y = yj.jigeum
        if (y == null) {
            val jy = KolJiyeok.majimak?.let { "지금 계신 곳은 ${it.sido} ${it.sigungu.firstOrNull() ?: ""} 쪽입니다." } ?: ""
            val t = TalgeotGamji.chujeong
            val ta = if (t == Talgeot.GEOREUM) "" else " " + (if (t == Talgeot.JIHACHEOL) "지하철을" else "${t.ireum}를") + " 타고 계신 것으로 보입니다."
            return ("가시는 곳이 아직 없습니다. $jy$ta").trim()
        }
        val g = y.jiha
        if (g != null) {
            if (y.danggye == Danggye.TANEUN_JUNG && (JihacheolEngine.dolgo || g.kkeutnam)) return JihacheolEngine.hyeonhwang()
            if (y.danggye == Danggye.TANEUN_GOT_KKAJI) {
                val w = Wichi.jigeum
                if (w != null && !g.ipguDochak) {
                    val d = Wichi.geori(w.lat, w.lon, g.ipgu.lat, g.ipgu.lon)
                    return "${g.ipgu.ireum}까지 ${gm(d)}${Annae.sigyeMal(sigye(w, g.ipgu.lat, g.ipgu.lon))}."
                }
                return JihacheolEngine.hyeonhwang()
            }
        }
        if (y.danggye == Danggye.TANEUN_JUNG) {
            val w = Wichi.jigeum ?: return "${y.mokjeok.ireum}으로 가는 중입니다. 위치를 다시 잡는 중입니다."
            val d = Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
            val gojang = KolJiyeok.majimak?.let { " 지금 ${it.sido} ${it.sigungu.firstOrNull() ?: ""} 쪽을 지나고 있습니다." } ?: ""
            return "${y.mokjeok.ireum}까지 ${gm(d)} 남았습니다.$gojang"
        }
        return daeumGalrimMal()
    }

    /** 2.516.19 (할일장 대클 136번, 아이폰과 같음) 「몇 시 방향이야」 — 지금 가실 쪽을 시계 방향으로 */
    fun gaSilJjokMal(): String {
        if (JeomEngine.georeoJung) return JeomEngine.daeumMuotMal()
        val w = Wichi.jigeum ?: return "아직 위치를 잡는 중입니다."
        val y = yj.jigeum ?: return "지금은 길 안내 중이 아닙니다. 가실 곳을 말씀하시면 어느 쪽인지 알려 드립니다."
        fun jjok(s: Int) = if (s == 12) "12시 방향, 곧바로 가십시오." else "${s}시 방향으로 가십시오."
        if (ttAn.isNotEmpty()) {
            val q = ttApJeom(w)
            val s = sigye(w, q.first, q.second)
            if (s != 0) return jjok(s) + (if (ttI < ttAn.size) " ${gm(Wichi.geori(w.lat, w.lon, ttAn[ttI].lat, ttAn[ttI].lon))} 앞에서 ${dolgiMal(ttAn[ttI].sign, false)}." else "")
        }
        val s = sigye(w, y.mokjeok.lat, y.mokjeok.lon)
        if (s == 0) return "방향을 아직 잡지 못했습니다. 폰을 몸 앞에 똑바로 드시고 몇 걸음 걸으신 뒤 다시 물어 주십시오."
        return jjok(s) + " ${y.mokjeok.ireum} 쪽입니다."
    }

    fun daeumGalrimMal(): String {
        if (JeomEngine.georeoJung) return JeomEngine.daeumMuotMal()
        val w = Wichi.jigeum ?: return "아직 위치를 잡는 중입니다."
        neagoriBoda(w, false)   // 자료만 받고 따로 말하지 않음(대답과 겹치지 않게)
        var gakka: Pair<Double, Neagori>? = null
        for (n in neagori) {
            if (n.mal.isEmpty()) continue
            val d = Wichi.geori(w.lat, w.lon, n.lat, n.lon)
            if (d <= 8 || d >= 200) continue
            if (w.banghyang >= 0) {
                val s = Jeomjido.sigyeBanghyang(w.banghyang, Jeomjido.bangwi(w.lat, w.lon, n.lat, n.lon))
                if (!(s == 12 || s == 11 || s == 1 || s == 10 || s == 2)) continue
            }
            val gk = gakka
            if (gk == null || d < gk.first) gakka = d to n
        }
        val g = gakka
        if (g != null) return "다음 갈림길. ${gm(g.first)} 앞, ${g.second.mal}입니다."
        val y = yj.jigeum
        if (y != null) {
            val d = Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
            return "앞쪽에는 갈림길 자료가 없습니다. ${y.mokjeok.ireum}까지 ${gm(d)}${Annae.sigyeMal(sigye(w, y.mokjeok.lat, y.mokjeok.lon))}."
        }
        return "앞쪽에는 갈림길 자료가 없습니다."
    }

    /** 점지도를 따라 걷는 동안에도 사거리·갈림길을 알림(JeomEngine 이 부르면 됨 — 아이폰 neagoriBakkeseo) */
    fun neagoriBakkeseo(w: Jari) { neagoriBoda(w, true) }

    // MARK: 속

    /** 2.509.0 (261219, 이사장님 22시 49분 시험) 서 계신 채 표를 예매하시는 동안에는 길 방향 말을 쉼 — 할인을 여쭙는 말이 「길은 9시 방향입니다」에 묻힌 일. 경고는 그대로, 다섯 걸음 넘게 걸으시면 다시 말함 */
    private var malGeoreum = 0
    private fun malHagi(t: String, g: MalGeup = MalGeup.ANNAE) {
        val su = Wichi.georeumSu
        if (g != MalGeup.GYEONGGO && kotlin.math.abs(su - malGeoreum) < 5 && YemaeDoumi.chapyeon != null) { Girok.namgi("annae_swim_yemae", emptyMap()); return }
        malGeoreum = su
        Sori.mal(t, g)
        majimakMal = System.currentTimeMillis()
        // 2.503.0 (261207) 앱이 실제로 한 말을 남김(관리자 폰만)
        if (Yeolsoe.eumakTk().isNotEmpty()) Girok.namgi("annae_mal", mapOf("m" to t.take(120)))
    }

    // MARK: 2.39.0 (261013-A27, 이사장님 승인 2026-10-13, 아이폰 2.67.0과 같음) 걷는 안내 중 목적지에서 멀어짐 —
    //   약수역까지 걷는 안내가 남은 채 3호선을 오금역까지 50분 타고 가시는 동안 아무 말이 없던 일
    private var gakkaunD: Double? = null
    private var gakkaunGeoreum = 0
    private var meolDan = 0

    private fun meoreojimBoda(w: Jari, d: Double, mok: String) {
        val georeum = Wichi.oneulGeoreum
        val g0 = gakkaunD
        if (g0 == null || d < g0) {
            gakkaunD = d
            gakkaunGeoreum = georeum
            meolDan = 0
            return
        }
        if (w.ochae > 150 || d - g0 < (meolDan + 1) * 1000.0) return
        meolDan = ((d - g0) / 1000).toInt()
        val geoleum = georeum - gakkaunGeoreum
        val tan = geoleum.toDouble() < (d - g0) / 3   // 1킬로미터에 걸음이 330걸음도 안 늘었으면 탈것
        val yeok = mok.contains("역")
        Girok.namgi("meoreojim", mapOf("km" to meolDan, "georeum" to geoleum, "yeok" to yeok, "tan" to tan))
        yj.talgeotMokrokPyeolgi(true)   // 2.60.0 탈것을 스스로 알아채지 못했으니 탈것 목록을 3분 펼쳐 둠
        val meon = Annae.geoMal(d - g0)
        if (tan && meolDan == 1) {
            if (yeok) MalHagi.eodikkajiMutgi("열차를 타신 것 같습니다. ${mok}에서 $meon 멀어졌습니다. 어디까지 가십니까? 가실 곳을 말씀하시면 내리실 역과 갈아타실 곳을 알려 드립니다.", Talgeot.JIHACHEOL, true)
            else MalHagi.eodikkajiMutgi("탈것을 타신 것 같습니다. ${mok}에서 $meon 멀어졌습니다. 가실 곳이 바뀌었으면 가실 곳을 말씀해 주십시오. 첫 화면 맨 위 단추 아래 탈것 목록에서 탈것을 알려 주셔도 됩니다.", null)
        } else {
            malHagi("${mok}에서 $meon 멀어지고 있습니다. 가시는 쪽이 맞는지 살펴 주십시오. 탈것을 타고 계시면 첫 화면 맨 위 단추 아래 탈것 목록에서 알려 주십시오.")
        }
    }

    private fun dasiSijak() {
        jeomBoSedae += 1   // 2.48.0 살피던 점지도 답은 버림
        jeomBoneun = false
        gakkaunD = null   // 2.39.0
        meolDan = 0
        ChaMat.kkeut()   // 2.27.0 차 안 길 맞춤도 처음부터
        ttJiugi()   // 2.15.0
        bgJiugi()   // 2.16.0
        majimakGeoriMal = null
        majimakSigye = 0
        gotMal = false
        chaGeori.clear()
        neurinSijak = 0L
        naerimPandan.biugi()
        naonGijun = null
        majimakMal = 0L
        hwaksinTtae = System.currentTimeMillis()
    }

    private fun jigeumBoda() {
        Wichi.wiseongDolligi()
        val w = Wichi.jigeum
        if (w != null) wichiBatda(w)
        else malHagi("위치를 잡는 중입니다. 잡히면 바로 안내합니다.", MalGeup.JEONGBO)
    }

    private fun sigye(w: Jari, lat: Double, lon: Double): Int {
        val bang = Jeomjido.bangwi(w.lat, w.lon, lat, lon)
        val apjjok = Wichi.apjjok(w)   // 2.503.0 걷는 중이면 움직인 방향
        return if (apjjok >= 0) Jeomjido.sigyeBanghyang(apjjok, bang) else 0
    }

    /** 빠르기로 알아챈 탈것이 바뀜(YeojeongEngine 이 부름) */
    fun talgeotBakkwim(t: Talgeot, jeomHeoyong: Boolean = false) {
        val y = yj.jigeum ?: return
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 점지도를 따라 걷는 중(탈것 구간을 타고 가는 중 포함)에는 저절로 알아챈 탈것으로
        //   점지도 걷기를 끝내지 않음 — 탈것 구간은 점지도가 「내렸어」로 잇고, 이용자가 바로잡으시는 것(talgeotBarojapgi)은 그대로 됨(아이폰과 같음)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 늘 막는 것은 점지도의 탈것 구간을 타고 가는 중일 때뿐. 탈것 구간이 없는 점지도를 걷다
        //   실제로 차를 타시면 증거가 뚜렷할 때(jeomChaBoda) 차 안 안내로 바꿈 — 차 안에서 "점지도에서 벗어났습니다"를 5초마다 하던 일(아이폰과 같음)
        if (JeomEngine.tagoGaneunJung || (JeomEngine.georeoJung && !jeomHeoyong)) {
            Girok.namgi("talgeot_bakkwim_jeom", mapOf("t" to t.raw))
            if (t == Talgeot.CHA && !JeomEngine.tagoGaneunJung) jeomChaBoda(null)
            return
        }
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 바로잡으신 탈것과 같은 것을 알아챘으면 그대로(바로잡음을 알아채기에 알릴 때 안내가 겹치지 않게)
        if (y.barojabeum && y.talgeot == t && y.danggye == Danggye.TANEUN_JUNG) return
        // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 바로잡아 주신 탈것으로 타고 가시는 동안에는 길눈이 짐작한 다른 탈것으로 안내를 바꾸지 않음
        if (y.barojabeum && y.danggye == Danggye.TANEUN_JUNG && y.talgeot != Talgeot.GEOREUM && y.talgeot != t) {
            Girok.namgi("barojapgi_jikim", mapOf("jjimjak" to t.raw, "tal" to y.talgeot.raw))
            return
        }
        // 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 기차·배 지킴 중에는 짐작으로 안내를 바꾸지 않음(아이폰과 같음)
        if (yj.jikimJung) return
        // 2.9.0 탈것 알아채기가 알아챈 지하철·버스도 이어 받음(아이폰 2.40.0과 같음)
        if (t == Talgeot.JIHACHEOL) {
            // 2.25.0 아이폰 2.44.0과 같게 — 기차·고속버스를 타고 가는 중 터널에서 「지하철을 타신 것 같습니다」로 덮지 않음, 차로 바로잡으신 때도 그대로
            if (y.danggye == Danggye.TANEUN_JUNG && (y.talgeot == Talgeot.GICHA || y.talgeot == Talgeot.GOSOKBEOSEU || yj.sokdoChujeong == Talgeot.GICHA)) return
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 위 막음이 듣지 않던 것 — 지하철 판단이 빠르기 판단(기차)을 먼저 덮어써 버렸음.
            //   10분 안에 시속 150킬로미터 넘게 달렸으면(기차) 지하철 길이 없는 한 "지하철을 타신 것 같습니다"를 하지 않음
            if (yj.choegeunGicha && y.jiha == null) {
                Girok.namgi("jiha_mageum_gicha")
                return
            }
            if (y.barojabeum && y.talgeot == Talgeot.CHA && y.danggye == Danggye.TANEUN_JUNG) return
            if (y.barojabeum && y.talgeot == Talgeot.BEOSEU && !TalgeotGamji.jiha) return
            val g = y.jiha
            if (g != null) {
                if (y.danggye == Danggye.TANEUN_GOT_KKAJI && !JihacheolEngine.dolgo) {
                    if (!g.ipguDochak) JihacheolEngine.ipguDochak()
                    JihacheolEngine.tatda(true)
                }
                return
            }
            if (!(y.danggye == Danggye.NAM_EUN_GIL || y.danggye == Danggye.EOTTEOKE || (y.danggye == Danggye.TANEUN_JUNG && y.talgeot != Talgeot.BEOSEU))) return
            // 2.31.0 (이사장님 승인 2026-10-09 남산, 아이폰과 같음) 짐작은 단정하지 않고 바로잡는 말을 함께,
            //   지하철 길을 못 찾으면 말만 하지 않고 실제로 차 안 안내로 넘어감
            mokBaro()   // 2.515.0 (261223-A143) 점지도 시작점으로 가던 중이면 마지막 목적지까지로
            yj.talgeotMokrokPyeolgi(true)   // 2.60.0
            malHagi("지하철을 타신 것 같습니다. 지하철 길을 찾습니다. 지하철이 아니면 바로 아래 탈것 목록에서 바로잡으십시오.")
            JihacheolEngine.jungganSijak((yj.jigeum ?: y).mokjeok.jangso) { ok, mal ->
                if (ok) Girok.namgi("jadong_jihacheol")
                else if (mal == JihacheolEngine.TAN_YEOK_MUREUM) tanYeokMutgi("", chaDo = true)   // 2.73.0 (261024-A61) 땅속이라 타신 역을 짐작할 수 없으면 차로 넘기지 않고 여쭘
                else { malHagi("$mal 차 안 안내로 연결합니다."); chaTatda("", false) }   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 짐작이 빗나간 것이니 이용자가 바로잡은 차로 남기지 않음(아이폰과 같음)
            }
            return
        }
        if (t == Talgeot.BEOSEU) {
            if (y.beoseu != null || y.jiha != null || (y.barojabeum && y.talgeot != Talgeot.CHA)) return
            if (!(y.danggye == Danggye.NAM_EUN_GIL || y.danggye == Danggye.EOTTEOKE || y.danggye == Danggye.TANEUN_JUNG)) return
            mokBaro()   // 2.515.0 (261223-A143)
            yj.talgeotJeonghagi(Talgeot.BEOSEU, false)
            yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
            dasiSijak()
            yj.talgeotMokrokPyeolgi(true)   // 2.60.0
            malHagi("정류장마다 서는 것을 보니 버스를 타신 것 같습니다. 버스 안 안내로 연결합니다. 버스가 아니면 바로 아래 탈것 목록에서 바로잡으십시오.")
            Girok.namgi("jadong_beoseu", mapOf("gil" to "umjigim"))
            jigeumBoda()
            return
        }
        if (t == Talgeot.GEOREUM) {
            // 2.25.0 아이폰과 같게 — 걸음 15초만으로는 내리신 것으로 보지 않음(KTX·버스 안에서 잠깐 걸어도 차 안 안내가 끝나던 일).
            // 내리심은 목적지 가까이에서 멈췄다 걷는 것을 보는 쪽과 「내렸습니다」 단추가 맡음
            return
        }
        if (t != Talgeot.CHA && t != Talgeot.GICHA) return
        // 버스 정류장에서 기다리다 빠르게 움직이면 버스에 타신 것
        if (y.beoseu != null && y.danggye == Danggye.TANEUN_GOT_KKAJI) {
            yj.talgeotJeonghagi(Talgeot.BEOSEU, true)
            yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
            dasiSijak()
            malHagi("버스가 움직이는 것 같습니다. 버스 안 안내를 시작합니다.")
            Girok.namgi("jadong_beoseu")
            BeoseuTagi.tanHu()
            jigeumBoda()
            return
        }
        if (y.danggye != Danggye.NAM_EUN_GIL && y.danggye != Danggye.EOTTEOKE) return
        jeomKkeut()
        JihacheolEngine.meomchugi()
        yj.jihaNoki(null)
        yj.beoseuNoki(null)
        mokBaro()   // 2.515.0 (261223-A143)
        yj.talgeotJeonghagi(t, false)
        yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
        dasiSijak()
        // 2.31.0 (이사장님 승인) 앱으로 부른 콜이면 그 이름으로 — "복지콜에 타신 것으로 보고 ○○까지 차 안 안내를 합니다"
        val kh = ChaBureugi.choegeun
        if (t == Talgeot.CHA && kh != null) malHagi("${kh.ireum}에 타신 것으로 보고 ${(yj.jigeum ?: y).mokjeok.ireum}까지 차 안 안내를 합니다.")
        else { yj.talgeotMokrokPyeolgi(true); malHagi("빠르게 움직이고 계십니다. ${if (t == Talgeot.GICHA) "기차" else "차"} 안 안내로 바꿉니다. 아니면 바로 아래 탈것 목록에서 바로잡으십시오.") }   // 2.60.0
        Girok.namgi("jadong_cha", mapOf("t" to t.raw))
        jigeumBoda()
    }

    /** 2.31.0 (261009-A19, 이사장님 승인 2026-10-09 남산, 아이폰과 같음) 짐작으로 시작한 지하철 안내 중인데 땅 위에서 위성이 좋고
     *  시속 20킬로미터 넘게 30초 넘게 달리면 차로 보고 차 안 안내로 바꿈(역 입구로 들어가 탄 것은 지상 구간이어도 그대로) */
    private var jihaChaTtae = 0L
    private fun jihaChaBoda(w: Jari) {
        if (!JihacheolEngine.jungganJadong) { jihaChaTtae = 0L; return }
        if (TalgeotGamji.jiha || !TalgeotGamji.wiseongJoeum || w.ochae > 30 || w.sokdo * 3.6 <= 20) {
            if (w.sokdo * 3.6 < 5 || TalgeotGamji.jiha) jihaChaTtae = 0L   // 신호 대기는 그대로 둠
            return
        }
        val now = System.currentTimeMillis()
        if (jihaChaTtae == 0L) jihaChaTtae = now
        if (now - jihaChaTtae < 30_000) return
        jihaChaTtae = 0L
        Girok.namgi("jiha_cha_barojapgi", mapOf("kmh" to (w.sokdo * 3.6).toInt()))
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 저절로 판단해 차로 되돌린 것이니 이용자가 바로잡은 차로 남기지 않음(아이폰과 같음)
        chaTatda("땅 위를 차 빠르기로 달리고 계셔서 차로 가시는 것 같습니다. 차 안 안내로 바꿉니다.", false)
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것 구간이 없는 점지도를 걷는 중 차를 타셨는가 —
     *  증거가 뚜렷하면(배차된 콜 차를 못 박아 두었고 차를 알아챘거나, 위성이 좋고 시속 25킬로미터 넘게 30초 넘게 달림) 차 안 안내로 바꾸고,
     *  덜 뚜렷하면 바꾸지 않고 점지도 걷기 한 번에 한 번만 "차를 타셨으면 택시야라고 말씀해 주십시오."(아이폰과 같음) */
    private var jeomChaTtae = 0L
    private fun jeomChaBoda(w: Jari?) {
        val y = yj.jigeum
        if (!JeomEngine.georeoJung || JeomEngine.tagoGaneunJung || y == null) { jeomChaTtae = 0L; return }
        val now = System.currentTimeMillis()
        if (w != null) {
            if (!w.georeumChu && TalgeotGamji.wiseongJoeum && w.ochae <= 30 && w.sokdo * 3.6 > 25) {
                if (jeomChaTtae == 0L) jeomChaTtae = now
            } else {
                jeomChaTtae = 0L
            }
        }
        val chaGamji = yj.sokdoChujeong == Talgeot.CHA || TalgeotGamji.chujeong == Talgeot.CHA
        val sokdoGeunge = jeomChaTtae != 0L && now - jeomChaTtae >= 30_000
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 내리신 뒤 남은 묵은 「차」 판단으로 걷는 분을 바꾸지 않게 — 10초 안에 탈것 움직임이 있었을 때만(아이폰과 같음)
        val talgeotGeumbang = TalgeotGamji.majimakTalgeot > 0 && System.currentTimeMillis() - TalgeotGamji.majimakTalgeot < 10_000
        val kolGeunge = ChaBureugi.chaGojeong && chaGamji && talgeotGeumbang
        if (sokdoGeunge || kolGeunge) {
            if (y.danggye != Danggye.NAM_EUN_GIL && y.danggye != Danggye.EOTTEOKE) return
            jeomChaTtae = 0L
            Girok.namgi("jeom_cha_jeonhwan", mapOf("kol" to kolGeunge))
            talgeotBakkwim(Talgeot.CHA, true)
            return
        }
        if (chaGamji && !JeomEngine.chaMalHam) {
            JeomEngine.chaMalHam = true
            malHagi("차를 타셨으면 택시야라고 말씀해 주십시오.")
        }
    }

    private fun wichiBatda(w: Jari) {
        dochakNoki()   // 열두째 과제
        val y = yj.jigeum
        if (y == null) { namEunGeori = null; GichaAnnae.kkeut(); ChaGeodeul.kkeut(); JidoAllim.kkeut(); return }
        if (!(y.danggye == Danggye.TANEUN_JUNG && yj.talgeot == Talgeot.GICHA)) GichaAnnae.kkeut()   // 2.61.0
        if (!(y.danggye == Danggye.TANEUN_JUNG && yj.talgeot != Talgeot.SEONBAK && y.jiha == null)) JidoAllim.kkeut()   // 2.88.0 지도 알림은 탈것 안(배는 뺌)
        if (!(y.danggye == Danggye.TANEUN_JUNG && yj.talgeot != Talgeot.GICHA && yj.talgeot != Talgeot.SEONBAK && !(y.talgeot == Talgeot.JIHACHEOL && y.barojabeum) && y.jiha == null)) ChaGeodeul.kkeut()   // 2.62.0, 2.73.0 바로잡으신 지하철은 차 거들기 없음
        // 2.109.0 점지도를 따라 걷는 동안에는 위성으로 도착을 여쭙지 않음(위성과 이별)
        if (!JeomEngine.georeoJung) yj.dochakBoda(w)   // 2.62.0 목적지 50미터 안 2분이면 도착을 여쭘
        val d = Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
        namEunGeori = d
        jeomChaBoda(w)   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 탈것 구간이 없는 점지도를 걷다 차를 타셨는가(아이폰과 같음)
        // 점지도를 따라 걷는 동안(도착 전)과 점지도로 걸을지 여쭙는 동안에는 점지도 엔진이 안내를 맡음
        // 점지도로 닿은 뒤에는 이 엔진이 다시 맡음(차를 타시거나 다시 걸으실 때 조용하지 않게)
        if (JeomEngine.georeoJung || JeomEngine.muleum != null || JeomEngine.bulleoneun || jeomBoneun) return   // 2.48.0 내린 뒤 점지도를 살피는 동안도 조용히
        val b = y.beoseu
        if (b != null && y.danggye == Danggye.TANEUN_GOT_KKAJI) {
            val jr = b.jeongryujang
            if (!b.dochak) georeumAnnae(w, jr.ireum + " 정류장", jr.lat, jr.lon, true, y)
            return
        }
        val g = y.jiha
        if (g != null) {
            when (y.danggye) {
                Danggye.TANEUN_GOT_KKAJI -> if (!g.ipguDochak && !Wichi.tagoGaneunJung) georeumAnnae(w, g.ipgu.ireum, g.ipgu.lat, g.ipgu.lon, true, y)
                Danggye.TANEUN_JUNG -> { jihaChaBoda(w); if (g.kkeutnam || JihacheolEngine.kkeutJjimjak) naonGeotBoda(w) }   // 2.31.0 땅 위를 차 빠르기로 달리면 차로 바로잡음
                Danggye.NAM_EUN_GIL -> { val t = bgJari(w, y.mokjeok.lat, y.mokjeok.lon, y.mokjeok.ireum); georeumAnnae(w, y.mokjeok.ireum, t.first, t.second, false, y) }   // 2.16.0 볼거리 자리
                else -> {}
            }
            return
        }
        when (y.danggye) {
            // 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 배 안에서는 길 벗어남·사거리·간판 대신 바다 위 지금 자리(아이폰과 같음)
            Danggye.TANEUN_JUNG -> if (y.talgeot == Talgeot.JIHACHEOL && y.barojabeum) {
                // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 지하철인데 역 안내를 아직 못 시작했으면 차 안내(「멈춰 있습니다」)를 하지 않고, 3분마다 타신 역을 여쭘
                if (jihaMutYeojeong != y.sijak) { jihaMutYeojeong = y.sijak; jihaMutSu = 0 }
                // 내려서 15초 넘게 걸으시면(땅 위) 내리신 것으로 보고 걷는 안내로
                if (!TalgeotGamji.jiha && TalgeotGamji.georeum15cho) {
                    Girok.namgi("jiha_gil_eopseum_naerim")
                    naeryeotda(jadong = true)
                } else {
                    // 세 번까지만 여쭘(그 뒤에는 「약수역에서 탔어」라고 하시면 바로 시작)
                    val now = System.currentTimeMillis()
                    if (jihaMutSu < 3 && now - jihaGilEopseumTtae > 180_000L && !MalHagi.tanYeokMutneunJung && !JihacheolEngine.chatneunJung) {
                        jihaMutSu += 1
                        jihaGilEopseumTtae = now
                        tanYeokMutgi("")
                    }
                }
            } else {
                if (yj.talgeot == Talgeot.SEONBAK) TalgeotJikimi.baeAnnae(w, d, y) else chaAnnae(w, d, y)
                // 2.61.0 (261017-A49, 이사장님 승인 2026-10-17) 기차 안에서는 역·터널·도착 예정 안내를 함께(웹 길눈에서 옮김, 아이폰 2.91.0과 같음)
                if (yj.talgeot == Talgeot.GICHA) GichaAnnae.wichi(w, y) else GichaAnnae.kkeut()
            }
            Danggye.NAM_EUN_GIL -> { if (sijakBodaMok(w, y)) return; val t = bgJari(w, y.mokjeok.lat, y.mokjeok.lon, y.mokjeok.ireum); georeumAnnae(w, y.mokjeok.ireum, t.first, t.second, false, y) }   // 2.16.0 볼거리 자리
            else -> {}
        }
    }

    // MARK: 걷기

    // MARK: 2.16.0 마지막 스무 걸음과 볼거리(이사장님 승인 2026-10-06, 아이폰 길눈 2.48.0과 같음)
    //   목적지 80미터 앞에서 자봉이 남긴 볼거리(서버 lvd-jabong)를 받아, 있으면 그 정확한 자리로 이끎.
    //   스무 미터 안에서는 걸음 수와 시 방향으로 좁혀 말하고, 닿으면 볼거리 이름과 만져지는 것을 알려 드림.
    private class Bolgeori(val ireum: String, val mal: String, val lat: Double, val lon: Double)
    private var bgMok: Pair<Double, Double>? = null
    private var bg: Bolgeori? = null
    private var bgBatneun = false
    private var magakMalTtae = 0L
    private var magakSu = -1
    private var magakSigye = 0

    private fun bgJiugi() { bgMok = null; bg = null; magakSu = -1; magakSigye = 0 }

    /** 최종 목적지의 자리 — 가까이에 볼거리 기록이 있으면 그 자리 */
    private fun bgJari(w: Jari, lat: Double, lon: Double, ireum: String): Pair<Double, Double> {
        val m = bgMok
        if (m != null && (abs(m.first - lat) > 0.000001 || abs(m.second - lon) > 0.000001)) bgJiugi()
        if (bgMok == null && !bgBatneun && Wichi.geori(w.lat, w.lon, lat, lon) <= 80) {
            bgBatneun = true
            bgMok = Pair(lat, lon)
            val f = { v: Double -> String.format(java.util.Locale.US, "%.6f", v) }
            Tongsin.json("/jabong/hamkke.php", mapOf("a" to "bolgeori", "lat" to f(lat), "lon" to f(lon), "r" to "40")) { o ->
                bgBatneun = false
                val rows = o?.optJSONArray("rows")
                val ls = ArrayList<Bolgeori>()
                if (rows != null) for (i in 0 until rows.length()) {
                    val r = rows.optJSONObject(i) ?: continue
                    // 2.30.0 (점검) 좌표가 비거나 0이면 건너뜀 — 예전엔 숫자 아님(NaN)이 목적지 자리를 덮을 수 있었음(아이폰은 거르고 있었음)
                    val bla = r.optDouble("lat", Double.NaN); val blo = r.optDouble("lon", Double.NaN)
                    if (bla.isNaN() || blo.isNaN() || bla == 0.0 || blo == 0.0) continue
                    ls.add(Bolgeori(r.optString("ireum", ""), r.optString("mal", ""), bla, blo))
                }
                val nm = ireum.replace(" ", "")
                bg = ls.firstOrNull { it.ireum.isNotEmpty() && nm.contains(it.ireum.replace(" ", "")) }
                    ?: ls.firstOrNull { Wichi.geori(lat, lon, it.lat, it.lon) <= 25 }
                bg?.let { Girok.namgi("bolgeori_chajeum", mapOf("ireum" to it.ireum)) }
            }
        }
        val b = bg
        return if (b != null) Pair(b.lat, b.lon) else Pair(lat, lon)
    }

    /** 마지막 스무 미터 — 걸음 수와 시 방향(4초에 한 번, 바뀔 때만). 맡았으면 참 */
    private fun magakAnnae(w: Jari, d: Double, lat: Double, lon: Double, mok: String): Boolean {
        if (d > 20) return false
        // 2.18.0 보폭을 재기 전에는 걸음 수 대신 미터로
        val jaem = Seoljeong.bopokJaem
        val bp = if (jaem && Seoljeong.bopok > 0.3) Seoljeong.bopok else 1.0
        val su = max(1, Math.round(d / bp).toInt())
        val dan = if (jaem) "걸음" else "미터"
        val s = sigye(w, lat, lon)
        val now = System.currentTimeMillis()
        if (now - magakMalTtae < 4000) return true
        if (magakSu < 0) {
            magakMalTtae = now; magakSu = su; magakSigye = s
            malHagi("곧 도착합니다. ${bg?.ireum ?: mok}까지 ${su}$dan" + (if (s == 0) "." else ", ${s}시 방향."))
            if (s != 0) Jindong.banghyang(s)
        } else if (abs(su - magakSu) >= 2 || (s != 0 && s != magakSigye)) {
            magakMalTtae = now; magakSu = su; magakSigye = s
            malHagi("${su}$dan" + (if (s == 0) "." else ", ${s}시 방향."))
            if (s != 0) Jindong.banghyang(s)
        }
        return true
    }

    // MARK: 2.20.0 걷는 중 거리는 걸음 수로, 건널목·계단 미리 알림, 걷는 자리 기록(이사장님 승인 2026-10-06, 아이폰 2.52.0과 같음)
    /** 걷는 중 거리 말 — 보폭을 재 두셨으면 아흔아홉 걸음까지 걸음 수로(넘으면 미터·킬로미터), 차·버스 안이면 미터 */
    fun gm(d: Double): String {
        val georeum = (YeojeongEngine.jigeum?.talgeot ?: Talgeot.GEOREUM) == Talgeot.GEOREUM
        val bp = Seoljeong.bopok
        if (!georeum || !Seoljeong.bopokJaem || bp <= 0.3) return Annae.geoMal(d)
        return Annae.geotgiMal(d, bp)   // 2.505.0
    }

    private class TtGugan(val jong: String, val lat: Double, val lon: Double, val geori: Double, val sijak: Int = -1, val kkeut: Int = -1, val deo: String = "")
    private var ttGugan: List<TtGugan> = emptyList()
    private val ttGuganMi = HashSet<Int>()
    private val ttGuganAp = HashSet<Int>()
    private var jariGirokT = 0L

    /**
     * 2.82.0 (261027-A70, 이사장님 승인 2026-10-27 「순서대로 모두 고쳐」, 아이폰 2.117.0과 같음) 「횡단보도 어디야」, 「왜 횡단보도 말 안 해」, 「계단 있어」의 대답.
     * 점지도를 따라 걸으면 점지도 표시로, 걷는 길(지도 회사 자료)로 걸으면 그 자료로 — 자료에 없으면 없다고 있는 그대로 말씀드림
     */
    fun guganDap(gal: String): String {
        if (JeomEngine.georeoJung) JeomEngine.apPyoMal(gal).takeIf { it.isNotEmpty() }?.let { return it }
        if (ttPts.isEmpty()) return "지금은 길 안내 중이 아니라 $gal 자료가 없습니다. 길 안내를 시작하시면 자료에 있는 ${gal}을 미리 알려 드립니다."
        val w = Wichi.jigeum
        var choe: Pair<Double, TtGugan>? = null
        for ((i, g) in ttGugan.withIndex()) {
            if (g.jong != gal || i in ttGuganAp) continue
            val d = if (w != null) Wichi.geori(w.lat, w.lon, g.lat, g.lon) else 0.0
            if (choe == null || d < choe.first) choe = d to g
        }
        Girok.namgi("gugan_mureum", mapOf("gal" to gal, "itda" to (choe != null)))
        if (choe != null) return "걷는 길 자료에서 다음 ${gal}은 ${gm(choe.first)} 앞입니다. 길이 ${gm(choe.second.geori)}입니다. 지도 회사 자료라 작은 ${gal}은 빠져 있을 수 있습니다."
        return "지금 걷는 길 자료에는 남은 ${gal}이 없습니다. 점지도가 없는 길이라 지도 회사 자료만 쓰는데, 이 자료에는 작은 건널목이나 건물 사이 계단이 빠져 있을 수 있습니다. 차 소리와 발밑을 직접 살펴 주십시오."
    }

    /** 서버가 아는 건널목·계단·다리·지하도를 앞에서 미리, 닿으면 한 번 더. 건널목이면 음향신호기를 저절로 살핌
     *  2.503.0 (261207 서울시의회 본관→대한문, 이사장님 지시, 아이폰과 같음) 곧은 거리가 아니라 「길을 따라」 남은 거리로 셈.
     *  이미 지나간 것은 말하지 않음. 위성 오차가 크면 더 일찍(20~30미터 앞) 알림 */
    private fun guganAllim(w: Jari): String? {
        val tu = ttTuyeong(w)
        for ((i, g) in ttGugan.withIndex()) {
            if (g.jong !in setOf("건널목", "계단", "다리", "지하도")) continue
            if (i in ttGuganAp) continue
            var d = Wichi.geori(w.lat, w.lon, g.lat, g.lon)
            if (tu != null && g.sijak >= 0 && g.kkeut > g.sijak && g.kkeut < ttPts.size && tu.third <= max(30.0, w.ochae * 2)) {
                if (tu.first >= g.kkeut && d > 6) {   // 이미 지나감
                    ttGuganAp.add(i); ttGuganMi.add(i)
                    Girok.namgi("gugan_jinam", mapOf("jong" to g.jong))
                    continue
                }
                d = ttGilGeori(tu, g.sijak)
            }
            // 2.503.0 위치가 2~3초 늦게 따라오므로 걷는 빠르기만큼(최대 6미터) 앞당김
            if (d <= max(4.0, min(w.ochae, 8.0)) + min(6.0, w.sokdo * 3)) {
                ttGuganAp.add(i); ttGuganMi.add(i)
                Girok.namgi("gugan_ap", mapOf("jong" to g.jong, "d" to d.toInt(), "oc" to w.ochae.toInt()))
                return when (g.jong) {
                    "건널목" -> "건널목 앞입니다. 길이 ${gm(g.geori)}. 신호와 차 소리를 확인하신 뒤 건너십시오."
                    "계단" -> "계단 앞입니다. 지팡이로 첫 계단을 확인하십시오. 길이 ${gm(g.geori)}."
                    "다리" -> "다리에 들어섭니다. 길이 ${gm(g.geori)}."
                    else -> "지하도 입구입니다. 길이 ${gm(g.geori)}."
                }
            }
            if (i !in ttGuganMi && d <= max(20.0, min(30.0, w.ochae + 10))) {
                ttGuganMi.add(i)
                Girok.namgi("gugan_miri", mapOf("jong" to g.jong, "d" to d.toInt(), "oc" to w.ochae.toInt()))
                val josa = if (g.jong == "다리" || g.jong == "지하도") "가" else "이"
                var m = "${gm(d)} 앞에 ${g.jong}$josa 있습니다."
                if (g.deo.isNotEmpty()) m += " " + g.deo   // 2.503.0 전국 횡단보도 자료
                if (g.jong == "건널목") {
                    m += " 음향신호기를 살펴 드리겠습니다."
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ SinhogiEngine.juByeonSalpigi() }, 4000)
                }
                return m
            }
        }
        return null
    }

    /** 2.503.0 받은 길 위에 지금 자리를 내린 곳 — (구간 번호, 구간 안 비율, 길까지 거리) */
    private fun ttTuyeong(w: Jari): Triple<Int, Double, Double>? {
        if (ttPts.size < 2) return null
        val kx = 111320 * Math.cos(w.lat * Math.PI / 180); val ky = 110540.0
        var bi = 0; var bt = 0.0; var bd = Double.MAX_VALUE
        for (i in 0 until ttPts.size - 1) {
            val ax = (ttPts[i].second - w.lon) * kx; val ay = (ttPts[i].first - w.lat) * ky
            val bx = (ttPts[i + 1].second - w.lon) * kx; val by = (ttPts[i + 1].first - w.lat) * ky
            val dx = bx - ax; val dy = by - ay; val l2 = dx * dx + dy * dy
            var t = if (l2 > 0) -(ax * dx + ay * dy) / l2 else 0.0
            t = max(0.0, min(1.0, t))
            val px = ax + t * dx; val py = ay + t * dy
            val dd = Math.sqrt(px * px + py * py)
            if (dd < bd) { bd = dd; bi = i; bt = t }
        }
        return Triple(bi, bt, bd)
    }

    /** 2.503.0 내린 곳에서 길을 따라 k번째 점까지 거리(이미 지났으면 0) */
    private fun ttGilGeori(tu: Triple<Int, Double, Double>, k: Int): Double {
        val bi = tu.first
        if (k <= bi || k >= ttPts.size) return 0.0
        val a = ttPts[bi]; val b = ttPts[bi + 1]
        val la = a.first + (b.first - a.first) * tu.second; val lo = a.second + (b.second - a.second) * tu.second
        var d = Wichi.geori(la, lo, b.first, b.second)
        var i = bi + 1
        while (i < k) { d += Wichi.geori(ttPts[i].first, ttPts[i].second, ttPts[i + 1].first, ttPts[i + 1].second); i += 1 }
        return d
    }

    /** 2.503.0 (261207 서울시의회 별관 앞, 서 계신 4분 동안 폰 방향이 뒤집혀 「7시」「11시」가 번갈아 나온 일)
     *  서 계시고 방향 센서가 흔들려 시 방향을 셀 수 없으면 엉뚱한 방향 대신 이것을 30초에 한 번 말함 */
    // 2.515.0 (261222, 이사장님 승인 「그래」) 12-22 창원에서 서 계신 12분 동안 30초마다 20번 되풀이한 일(아이폰) — 서 계신 동안에는 한 번만, 걸으시면 다시 셈
    private var heundeullimMalTtae = 0L
    private var heundeullimHanbeon = false
    private fun bangHeundeullimMal(w: Jari, s: Int): Boolean {
        if (w.umjik) heundeullimHanbeon = false
        if (s != 0 || w.umjik || Wichi.nachimban < 0 || Wichi.nachimbanMideum) return false
        Girok.namgi("bang_heundeullim", mapOf("nc" to Wichi.nachimban.toInt(), "malham" to !heundeullimHanbeon))
        val now = System.currentTimeMillis()
        if (!heundeullimHanbeon && now - heundeullimMalTtae >= 30000) {
            heundeullimHanbeon = true
            heundeullimMalTtae = now
            malHagi("폰 방향이 흔들려 시 방향을 잡지 못하고 있습니다. 폰을 몸 앞에 똑바로 드시고 잠시 서 계시거나, 길을 따라 몇 걸음 걸으시면 다시 알려 드리겠습니다.")
        }
        return true
    }

    /** 걷는 동안 10초마다 자리·방향을 기록(관리자 폰만) — 방향이 어긋난 까닭을 나중에 찾기 위해 */
    private fun jariGirok(w: Jari, lat: Double, lon: Double, won: Jari? = null, buchim: Boolean = false) {
        val now = System.currentTimeMillis()
        if (Yeolsoe.eumakTk().isEmpty() || now - jariGirokT < 10000) return
        jariGirokT = now
        var mk = Pair(lat, lon)
        if (ttAn.isNotEmpty() && ttI < ttAn.size) mk = Pair(ttAn[ttI].lat, ttAn[ttI].lon)
        Girok.namgi("georeum_jari", mapOf(
            "la" to Math.round(w.lat * 1_000_000) / 1_000_000.0, "lo" to Math.round(w.lon * 1_000_000) / 1_000_000.0,
            "oc" to w.ochae.toInt(), "bh" to w.banghyang.toInt(), "nc" to Wichi.nachimban.toInt(),
            "sd" to Math.round(w.sokdo * 10) / 10.0, "s" to sigye(w, mk.first, mk.second),
            "d" to Wichi.geori(w.lat, w.lon, mk.first, mk.second).toInt(), "gc" to w.georeumChu, "ti" to ttI,
            "um" to w.umjik, "nm" to Wichi.nachimbanMideum,
            "bu" to buchim, "wla" to Math.round((won ?: w).lat * 1_000_000) / 1_000_000.0, "wlo" to Math.round((won ?: w).lon * 1_000_000) / 1_000_000.0
        ))
    }

    // MARK: 2.15.0 걸을 수 있는 길로 이끌기(이사장님 승인 2026-10-06, 아이폰 길눈 2.47.0과 같음)
    //   리눅스 서버의 걷기 길찾기(lvd-gil, 나스 /jeom/gilchatgi.php)로 걸을 수 있는 길을 받아 「다음 꺾는 곳」을 겨눔.
    //   열 걸음쯤 앞에서 미리, 닿으면 지금 꺾으라고. 크게 벗어나면 다시 찾고, 못 받으면 예전처럼 곧은 방향으로.
    private class TtAn(val sign: Int, val lat: Double, val lon: Double)
    private var ttPts: List<Pair<Double, Double>> = emptyList()
    /** 2.516.18 받은 걷는 길의 표시 — 길을 새로 받으면 달라짐(Sori 가 남긴 말을 버릴지 봄, 아이폰과 같음) */
    val gilPyo: String get() = if (ttPts.isEmpty()) "-" else "${ttPts.size},${ttPts[0].first},${ttPts[0].second}"
    private var ttAn: List<TtAn> = emptyList()
    private var ttI = 1
    private var ttMok: Pair<Double, Double>? = null
    private var ttBatneun = false
    private var ttMotTtae = 0L
    private val ttDasiTtae = ArrayList<Long>()   // 2.109.0 다시 길을 찾은 때
    private var ttBeoseo = 0
    private var ttYego = -1
    private var ttMalTtae = 0L
    private val bangGateun = GasilNoki.Gateun()   // 열두째 과제 — 한자리에서 같은 방향 말을 되풀이하지 않게

    private fun ttJiugi() { ttPts = emptyList(); ttAn = emptyList(); ttI = 1; ttMok = null; ttBeoseo = 0; ttYego = -1; ttGugan = emptyList(); ttGuganMi.clear(); ttGuganAp.clear() }

    private fun dolgiMal(sign: Int, jigeum: Boolean): String {
        val k = if (jigeum) "꺾으십시오" else "꺾습니다"
        val g = if (jigeum) "가십시오" else "갑니다"
        return when (sign) {
            -3, -2 -> "9시 방향으로 $k"
            2, 3 -> "3시 방향으로 $k"
            -1 -> "11시 방향으로 비스듬히 $g"
            1 -> "1시 방향으로 비스듬히 $g"
            -7 -> "갈림길에서 9시 방향 길로 $g"
            7 -> "갈림길에서 3시 방향 길로 $g"
            -98, 98 -> "뒤로 돌아 $g"
            6, -6 -> "둥근 길을 따라 $g"
            4 -> if (jigeum) "목적지입니다" else "목적지에 닿습니다"
            else -> "곧장 $g"
        }
    }

    private fun dolgiSigye(sign: Int): Int = when (sign) { -3, -2, -7 -> 9; 2, 3, 7 -> 3; -1 -> 11; 1 -> 1; -98, 98 -> 6; else -> 12 }

    /** 지금 자리에서 걷는 길까지 몇 미터 떨어졌는지 */
    private fun ttGeori(la: Double, lo: Double): Double {
        if (ttPts.size < 2) return 0.0
        val kx = 111320 * Math.cos(Math.toRadians(la)); val ky = 110540.0
        var m = Double.MAX_VALUE
        for (i in 0 until ttPts.size - 1) {
            val ax = (ttPts[i].second - lo) * kx; val ay = (ttPts[i].first - la) * ky
            val bx = (ttPts[i + 1].second - lo) * kx; val by = (ttPts[i + 1].first - la) * ky
            val dx = bx - ax; val dy = by - ay; val l2 = dx * dx + dy * dy
            var t = if (l2 > 0) -(ax * dx + ay * dy) / l2 else 0.0
            t = max(0.0, min(1.0, t))
            val px = ax + t * dx; val py = ay + t * dy
            m = min(m, Math.sqrt(px * px + py * py))
        }
        return m
    }

    private fun ttDaeumMal(w: Jari): String {
        if (ttI >= ttAn.size) return ""
        val a = ttAn[ttI]
        val d = Wichi.geori(w.lat, w.lon, a.lat, a.lon)
        // 2.109.0 꺾는 곳까지 곧은 방향이 아니라 길을 따라 15미터 앞 자리의 방향(아이폰 2.144.0)
        val q = ttApJeom(w)
        val s = sigye(w, q.first, q.second)
        return "${gm(d)} 앞에서 ${dolgiMal(a.sign, false)}." + (if (s == 0 || s == 12) "" else " 지금 길은 ${s}시 방향입니다.")
    }

    /** 2.109.0 받은 길 위에서 지금 자리와 가장 가까운 곳을 찾아 길을 따라 15미터 앞 자리 */
    private fun ttApJeom(w: Jari): Pair<Double, Double> {
        if (ttPts.size < 2) return if (ttI < ttAn.size) Pair(ttAn[ttI].lat, ttAn[ttI].lon) else Pair(w.lat, w.lon)
        val kx = 111320 * Math.cos(Math.toRadians(w.lat)); val ky = 110540.0
        var bi = 0; var bt = 0.0; var bd = Double.MAX_VALUE
        for (i in 0 until ttPts.size - 1) {
            val ax = (ttPts[i].second - w.lon) * kx; val ay = (ttPts[i].first - w.lat) * ky
            val bx = (ttPts[i + 1].second - w.lon) * kx; val by = (ttPts[i + 1].first - w.lat) * ky
            val dx = bx - ax; val dy = by - ay; val l2 = dx * dx + dy * dy
            var t = if (l2 > 0) -(ax * dx + ay * dy) / l2 else 0.0
            t = max(0.0, min(1.0, t))
            val px = ax + t * dx; val py = ay + t * dy
            val dd = Math.sqrt(px * px + py * py)
            if (dd < bd) { bd = dd; bi = i; bt = t }
        }
        var namEun = 15.0
        var la = ttPts[bi].first + (ttPts[bi + 1].first - ttPts[bi].first) * bt
        var lo = ttPts[bi].second + (ttPts[bi + 1].second - ttPts[bi].second) * bt
        var k = bi + 1
        while (k < ttPts.size) {
            val g = Wichi.geori(la, lo, ttPts[k].first, ttPts[k].second)
            if (g >= namEun) {
                val r = if (g > 0) namEun / g else 0.0
                return Pair(la + (ttPts[k].first - la) * r, lo + (ttPts[k].second - lo) * r)
            }
            namEun -= g
            la = ttPts[k].first; lo = ttPts[k].second
            k += 1
        }
        return Pair(la, lo)
    }

    private var ttTongsinMot = 0
    private var ttSijakGeori = 0.0   // 2.516.5 받은 길이 계신 곳에서 처음부터 떨어져 있던 거리(아이폰과 같음)
    private var dolagamMok: String? = null   // 2.503.0 돌아가는 길이라고 알린 목적지(한 번만)
    private fun ttBatgi(w: Jari, lat: Double, lon: Double, apMal: String, joyong: Boolean = false) {
        if (ttBatneun || System.currentTimeMillis() - ttMotTtae < 20000) return
        ttBatneun = true
        val f = { v: Double -> String.format(java.util.Locale.US, "%.6f", v) }
        Tongsin.json("gilchatgi.php", mapOf("slat" to f(w.lat), "slon" to f(w.lon), "mlat" to f(lat), "mlon" to f(lon)), 10000) { o ->
            ttBatneun = false
            val pts = o?.optJSONArray("pts"); val an = o?.optJSONArray("an")
            if (o == null || !o.optBoolean("ok", false) || pts == null || an == null || pts.length() < 2) {
                ttMotTtae = System.currentTimeMillis()
                // 2.73.0 (261024-A61, 아이폰 2.105.0과 같음) 통신이 막혀 걷는 길을 잇달아 못 받으면 한 번 말씀드림(10-24 월드컵경기장 앞 20분 동안 21번 말없이 실패)
                if (o == null) {
                    ttTongsinMot += 1
                    if (ttTongsinMot == 3) malHagi("통신이 원활하지 않아 걸을 수 있는 길을 받지 못하고 있습니다. 곧은 방향은 사람이 다니는 길이 아니어서 알려 드리지 않습니다. 통신이 돌아오면 길로 안내하겠습니다.")
                }
                return@json
            }
            ttTongsinMot = 0
            val p = ArrayList<Pair<Double, Double>>()
            for (i in 0 until pts.length()) { val x = pts.optJSONArray(i) ?: continue; if (x.length() >= 2) p.add(Pair(x.optDouble(0), x.optDouble(1))) }
            val l = ArrayList<TtAn>()
            for (i in 0 until an.length()) { val x = an.optJSONObject(i) ?: continue; val j = x.optJSONArray("jeom") ?: continue; if (j.length() >= 2) l.add(TtAn(x.optInt("sign", 0), j.optDouble(0), j.optDouble(1))) }
            if (l.size < 2) { ttJiugi(); ttMotTtae = System.currentTimeMillis(); return@json }
            // 2.20.0 길 종류 구간(건널목·계단·다리·지하도)
            val gg = ArrayList<TtGugan>()
            val ga = o.optJSONArray("gugan")
            if (ga != null) for (i in 0 until ga.length()) { val x = ga.optJSONObject(i) ?: continue; val j = x.optJSONArray("jeom") ?: continue; if (j.length() >= 2) gg.add(TtGugan(x.optString("jong", ""), j.optDouble(0), j.optDouble(1), x.optDouble("geori", 0.0), x.optInt("sijak", -1), x.optInt("kkeut", -1), x.optString("deo", ""))) }
            ttGugan = gg; ttGuganMi.clear(); ttGuganAp.clear()
            ttPts = p; ttAn = l; ttI = 1; ttMok = Pair(lat, lon); ttYego = -1; ttBeoseo = 0
            ttMalTtae = System.currentTimeMillis()
            val jeon = o.optDouble("geori", 0.0)
            ttSijakGeori = 0.0
            val w2 = Wichi.jigeum ?: return@json
            ttSijakGeori = ttGeori(w2.lat, w2.lon)
            // 2.503.0 (261207 서울시의회 본관→의원회관: 곧은 거리 376미터에 길은 765미터) 길이 크게 돌아가면 한 번 알림
            val gok = Wichi.geori(w2.lat, w2.lon, lat, lon)
            var dolMal = ""
            if (jeon > max(gok * 1.8, gok + 150) && gok < 1500 && dolagamMok != "$lat,$lon") {
                dolagamMok = "$lat,$lon"
                dolMal = "이 길은 곧은 거리 ${Jeomjido.geoMal(gok)}보다 많이 돌아가는 길입니다. 지도 자료에 가까운 입구가 빠졌을 수 있습니다. "
                Girok.namgi("gil_dolagam", mapOf("m" to jeon.toInt(), "gok" to gok.toInt()))
            }
            if (!joyong) malHagi(apMal + "걸을 수 있는 길로 안내합니다. 길 따라 ${gm(jeon)}. " + dolMal + ttDaeumMal(w2))
            Girok.namgi("gil_ttara", mapOf("m" to jeon.toInt(), "an" to l.size))
        }
    }

    private var ttTagoGirok = 0L
    /** 걷는 길을 따라 이끌기 — 맡았으면 참(받기 전·못 받았으면 거짓, 예전 곧은 방향 안내로) */
    private fun ttaraAnnae(w: Jari, lat: Double, lon: Double): Boolean {
        val m = ttMok
        if (m != null && (abs(m.first - lat) > 0.000001 || abs(m.second - lon) > 0.000001)) ttJiugi()
        if (ttAn.isEmpty()) { ttBatgi(w, lat, lon, ""); return false }
        val now = System.currentTimeMillis()
        // 2.109.0 (261126 남산) 길찾기 지도에 없는 산책로에서 30초마다 「다시 길을 찾았습니다」를 되풀이하던 일 —
        //   3분 안에 두 번 넘게 다시 찾았으면 벗어남 잣대를 50미터로 넓히고 조용히 다시 찾음
        ttDasiTtae.removeAll { now - it >= 180_000 }
        val jaju = ttDasiTtae.size >= 2
        if (ttGeori(w.lat, w.lon) > max(max(if (jaju) 50.0 else 25.0, w.ochae * 1.5), ttSijakGeori + 25)) ttBeoseo += 1 else ttBeoseo = 0
        // 2.516.5 되풀이될 때는 1분에 한 번까지만 다시 찾음(12-26 임실 한 시간 563번, 아이폰과 같음)
        if (ttBeoseo >= 3 && (!jaju || now - (ttDasiTtae.lastOrNull() ?: 0L) >= 60_000)) {
            // 2.503.0 (261208 대클, 이사장님 승인 「1」) 기차·지하철·고속버스로 가시거나 시속 22킬로미터 넘게 달리는 중에는 걷는 길을 다시 찾지 않음
            //   (12-07 KTX 안에서 걷는 길을 두 시간 동안 68번 다시 찾던 일 — 쓸데없이 통신·전지를 씀)
            val tal = TalgeotGamji.chujeong
            if (w.sokdo > 6.0 || tal == Talgeot.GICHA || tal == Talgeot.JIHACHEOL || tal == Talgeot.GOSOKBEOSEU) {
                ttBeoseo = 0
                if (now - ttTagoGirok > 600_000) { ttTagoGirok = now; Girok.namgi("gil_dasi_swim", mapOf("tal" to tal.raw, "kmh" to (w.sokdo * 3.6).toInt())) }
                return true
            }
            ttJiugi(); ttMotTtae = 0L
            ttDasiTtae.add(now)
            Girok.namgi("gil_dasi_chajeum", mapOf("jaju" to jaju))
            ttBatgi(w, lat, lon, if (jaju) "" else "길에서 벗어나신 것 같아 지금 자리에서 다시 길을 찾았습니다. ", jaju)
            return true
        }
        // 2.109.0 마지막 꺾는 곳을 지나도 목적지까지는 받은 길을 따라 이끎(곧은 방향으로 돌아가지 않음)
        if (ttI >= ttAn.size) {
            if (now - ttMalTtae >= 20000 && now - majimakMal >= 6000) {
                ttMalTtae = now
                val q = ttApJeom(w)
                val s = sigye(w, q.first, q.second)
                if (bangHeundeullimMal(w, s)) return true
                if (s == 12 || s == 11 || s == 1) {
                    if (AnnaeSeoljeong.hwaksinEum) Eum.naegi(EumJong.HWAKSIN)
                } else if (s != 0 && bangGateun.malhalkka(s, Wichi.georeumSu, w.lat, w.lon, w.ochae.toDouble())) {
                    malHagi("길은 ${s}시 방향입니다.")
                    Jindong.banghyang(s)
                }
            }
            return true
        }
        // 2.20.0 건널목·계단 미리 알림(꺾는 곳보다 먼저)
        val gm0 = guganAllim(w)
        if (gm0 != null) { ttMalTtae = now; malHagi(gm0); return true }
        val a = ttAn[ttI]
        val d = Wichi.geori(w.lat, w.lon, a.lat, a.lon)
        if (d <= max(8.0, min(w.ochae, 15.0)) && ttI < ttAn.size - 1) {
            ttI += 1; ttYego = -1; ttMalTtae = now
            Jindong.banghyang(dolgiSigye(a.sign))
            malHagi("지금 ${dolgiMal(a.sign, true)}. 그다음은 " + ttDaeumMal(w))
            return true
        }
        if (d <= 15 && ttYego != ttI && a.sign != 0 && a.sign != 4) {
            ttYego = ttI; ttMalTtae = now
            malHagi("열 걸음쯤 앞에서 ${dolgiMal(a.sign, false)}.")
            return true
        }
        if (now - ttMalTtae >= 20000 && now - majimakMal >= 6000) {
            ttMalTtae = now
            val q = ttApJeom(w)   // 2.109.0 길을 따라 15미터 앞 자리
            val s = sigye(w, q.first, q.second)
            if (bangHeundeullimMal(w, s)) return true
            if (s == 12 || s == 11 || s == 1) {
                if (AnnaeSeoljeong.hwaksinEum) Eum.naegi(EumJong.HWAKSIN)
            } else if (s != 0 && bangGateun.malhalkka(s, Wichi.georeumSu, w.lat, w.lon, w.ochae.toDouble())) {
                malHagi("길은 ${s}시 방향입니다. 다음 꺾는 곳까지 ${gm(d)}.")
                Jindong.banghyang(s)
            }
        }
        return true
    }

    private fun georeumAnnae(w0: Jari, mok: String, lat: Double, lon: Double, jungan: Boolean, y: Yeojeong) {
        // 2.503.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 걷는 길 위에 위치를 붙임 — 붙이지 못하면 위성 자리 그대로(GilBuchigi)
        val (w, buchim) = GilBuchigi.buchigi(w0)
        jariGirok(w, lat, lon, w0, buchim)   // 2.20.0 걷는 자리 기록(관리자 폰만)
        JidoGeot.wichi(w.lat, w.lon, if (w.banghyang >= 0 && w.umjik) w.banghyang else null)   // 2.88.0 걸을 때 지도 알림(시험 중)
        val d = Wichi.geori(w.lat, w.lon, lat, lon)
        if (!jungan) meoreojimBoda(w, d, mok)   // 2.39.0 목적지에서 멀어짐
        val beom = if (jungan) max(15.0, min(w.ochae, 30.0)) else if (bg != null) max(5.0, min(w.ochae, 10.0)) else max(12.0, min(w.ochae, 25.0))   // 2.16.0 볼거리면 더 가까이
        if (d <= beom) {
            if (jungan) {
                Eum.naegi(EumJong.DOCHAK)
                dasiSijak()
                if (y.beoseu != null) jeongryujangDochak() else JihacheolEngine.ipguDochak()
            } else {
                dochak(w, d, y)
            }
            return
        }
        // 2.16.0 마지막 스무 미터는 걸음 수와 시 방향으로 좁혀 말함
        if (!jungan && magakAnnae(w, d, lat, lon, mok)) return
        // 2.15.0 걸을 수 있는 길을 받았으면 그 길로 이끎(다음 꺾는 곳을 겨눔)
        // 2.109.0 위성으로 걷는 동안에도 1분마다 점지도를 다시 찾음 — 잡히면 곧바로 여쭘(점지도 먼저, 이사장님 11-26)
        if (!jungan) jeomDasiChatgi(w, y)
        if (ttaraAnnae(w, lat, lon)) { neagoriBoda(w, true); return }
        neagoriBoda(w, true)
        // 2.109.0 (261126 이사장님 지시 「직선으로 거리를 재고 방향을 주장해서 사람이 다니는 길이 아니고 직선길만 주장」, 아이폰 2.144.0과 같음)
        //   곧은 방향 안내를 없앰 — 길을 받기 전·못 받는 동안에는 길을 찾는 중이라는 것만 1분에 한 번. 목적지 20미터 안의 마지막 좁히기만 시 방향
        val now = System.currentTimeMillis()
        if (!ttBatneun && now - gilChatneunMalTtae >= 60_000 && now - majimakMal >= 8000) {
            gilChatneunMalTtae = now
            Girok.namgi("gil_chatneun_jung", mapOf("m" to Wichi.geori(w.lat, w.lon, lat, lon).toInt()))
            malHagi("사람이 다닐 수 있는 길을 찾고 있습니다. 찾는 대로 그 길로 안내하겠습니다. 흰지팡이로 지금 길을 따라 천천히 가 주십시오.", MalGeup.JEONGBO)
        }
    }

    /** 2.109.0 곧은 방향 대신 길을 찾는 중이라는 말 — 1분에 한 번 */
    private var gilChatneunMalTtae = 0L
    /** 2.109.0 위성으로 걷는 중 점지도 다시 찾기 — 1분마다, 위성으로 걷겠다 하신 목적지는 다시 여쭙지 않음 */
    private var jeomDasiTtae = 0L
    private var jeomDasiChatneun = false
    var jeomGeojeolMok: String? = null
    /** 2.504.0 (261210-A108, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 점지도 시작점까지만 위성으로 갈 때의 마지막 목적지 — 시작점 50미터 안에 드시면 점지도로 바꿈 */
    var jeomKkeutMok: JeomMokjeok? = null
    var jeomSijakMok: JeomMokjeok? = null   // 2.515.0 (261223-A143) 그때 가던 점지도 시작점

    private fun jeomDasiChatgi(w: Jari, y: Yeojeong) {
        val now = System.currentTimeMillis()
        if (jeomDasiChatneun || now - jeomDasiTtae < 60_000 || w.ochae > 50) return
        if (JeomEngine.georeoJung || JeomEngine.muleum != null || JeomEngine.bulleoneun || jeomGeojeolMok == y.mokjeok.ireum) return
        jeomDasiTtae = now
        jeomDasiChatneun = true
        val mok0 = JeomMokjeok(y.mokjeok.ireum, y.mokjeok.juso, y.mokjeok.lat, y.mokjeok.lon)
        val mok = jeomKkeutMok ?: mok0   // 2.504.0 점지도 시작점으로 가는 중이면 마지막 목적지까지의 점지도를 찾음
        Jeomjido.matneunGilDeul(w.lat, w.lon, mok) { hb ->
            main.post {
                jeomDasiChatneun = false
                if (hb.isNullOrEmpty() || yj.jigeum?.mokjeok?.ireum != mok0.ireum) return@post
                if (jeomKkeutMok != null) { jeomKkeutMok = null; JeomEngine.yeojeongJeonghagi?.invoke(mok) }
                JeomEngine.wiseongJungMutgi(mok, hb)
            }
        }
    }

    private fun neagoriBoda(w: Jari, malHam: Boolean) {
        val j = neagoriJari
        val badeulTtae = j == null || Wichi.geori(j.first, j.second, w.lat, w.lon) > 400
        if (badeulTtae && !neagoriBatneunJung) {
            neagoriBatneunJung = true
            neagoriJari = w.lat to w.lon
            Chatgi.neagori(w.lat, w.lon) { r ->
                neagoriBatneunJung = false
                if (r != null) neagori = r
            }
        }
        if (!malHam || w.ochae > 20 || (w.georeumChu && w.ochae > 15)) return
        // 꺾이는 곳 알리기(설정에서 끔), 몇 초 앞에서(걸음 초속 1.3미터로 셈, 기본 8초 → 10미터쯤)
        if (!AnnaeSeoljeong.kkeokOn) return
        val ap = max(6.0, AnnaeSeoljeong.kkeokCho * 1.3)
        val now = System.currentTimeMillis()
        for (n in neagori) {
            if (n.mal.isEmpty() || Wichi.geori(w.lat, w.lon, n.lat, n.lon) > ap) continue
            val k = Chatgi.f5(n.lat) + "," + Chatgi.f5(n.lon)
            val t = malHanNeagori[k]
            if (t == null || now - t > 300000) {
                malHanNeagori[k] = now
                malHagi("${n.mal}입니다.", MalGeup.JEONGBO)
                break
            }
        }
    }

    /** 버스 정류장에 닿음 — 오는 버스를 알려 드리고, 버스가 움직이면 저절로 버스 안 안내로 */
    private fun jeongryujangDochak() {
        val b = yj.jigeum?.beoseu ?: return
        yj.beoseuNoki(b.copy(dochak = true))
        val jr = b.jeongryujang
        Girok.namgi("beoseu_jeongryujang")
        // 2.502.0 (261206, 이사장님 승인 「그래」, 아이폰과 같음) 오는 버스를 모두 길게 읽지 않고, 타실 버스 번호를 여쭈어 그 버스만 지켜봄
        val mk = yj.jigeum?.mokjeok
        if (mk != null) BeoseuTagi.jeongryujangDochak(jr, mk.lat, mk.lon, mk.ireum) else malHagi("${jr.ireum} 정류장입니다.")
    }

    /** 지하철에서 내린 뒤 — 위성이 다시 잡히고 스무 걸음 넘게 걸으셨으면 밖으로 나오신 것 */
    private fun naonGeotBoda(w: Jari) {
        val georeum = Wichi.georeumSu
        val gijun = naonGijun
        if (gijun == null) { naonGijun = georeum; return }
        if (!w.georeumChu && w.ochae <= 30 && georeum - gijun >= 20) {
            // 열두째 과제 — 가실 곳이 내린 역 그 자체면 그 역으로 되돌리지 않고 마침(먼 길 계획이 있으면 예전대로)
            val y = yj.jigeum
            val to = y?.jiha?.to
            if (y != null && to != null && GasilNoki.yeokGeuJache(y.mokjeok.ireum, to) && GilGyehoek.jigeum == null) {
                val mok = y.mokjeok.ireum
                Girok.namgi("yeok_dochak_kkeut", mapOf("mok" to mok.take(20)))
                JihacheolEngine.meomchugi()
                yj.kkeut()
                ChaBureugi.kolPulgi("kkeut")
                TalgeotGamji.barojapgi(Talgeot.GEOREUM)
                yj.talgeotChoGihwa()
                namEunGeori = null
                dasiSijak()
                malHagi("${mok}에 도착하셨습니다. 밖으로 나오신 것 같아 안내를 마칩니다.")
                NunGwanri.gamgi("dochak", georeumDo = true)
                return
            }
            naeryeotda(mal = "밖으로 나오신 것 같습니다. 점지도가 있는지 확인해 드리겠습니다.")
        }
    }

    /** 열두째 과제 — 도착하고 10분이 지났거나 200미터 넘게 떠나셨으면 그 가실 곳을 말없이 놓음. 점지도로 걷는 중이거나 먼 길 계획 중이면 그대로 */
    fun dochakNoki() {
        val y = yj.jigeum ?: return
        if (y.danggye != Danggye.DOCHAK || JeomEngine.georeoJung || JeomEngine.muleum != null || JeomEngine.bulleoneun ||
            jeomSijakMok?.ireum == y.mokjeok.ireum || GilGyehoek.jigeum != null || MunIkkeulgi.ikkeuneunJung) return
        val w = Wichi.jigeum
        val g: Double? = if (w != null && w.ochae > 0 && w.ochae <= 50) Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon) else null
        if (!GasilNoki.dochakNoki((System.currentTimeMillis() - y.gaengsin) / 1000.0, g)) return
        Girok.namgi("dochak_noki", mapOf("m" to (g ?: -1.0).toInt()))
        yj.kkeut()
        namEunGeori = null
        dasiSijak()
    }

    private fun dochak(w: Jari, d: Double, y: Yeojeong) {
        yj.danggyeBakkugi(Danggye.DOCHAK)
        Eum.naegi(EumJong.DOCHAK)
        Jindong.dochak()
        // 2.504.0 (261210-A108, 이사장님 승인 「1」, 아이폰과 같음) 점지도 시작점에 닿으면 도착이 아니라 그곳부터 점지도로
        val km = jeomKkeutMok
        val jc = JeomEngine.ctx
        if (km != null && jc != null) {
            jeomKkeutMok = null
            Girok.namgi("jeom_sijak_dochak", mapOf("mok" to km.ireum.take(20)))
            malHagi("점지도 시작점에 닿았습니다. 여기서부터 점지도로 안내합니다.")
            JeomEngine.georeoGagiBoda(jc, km) { q -> if (q != null) YeojeongMal.jeomMureumAllim(q) }
            return
        }
        val s = sigye(w, y.mokjeok.lat, y.mokjeok.lon)
        val b = bg
        if (b != null) malHagi("도착했습니다. ${b.ireum} 앞입니다." + (if (b.mal.isEmpty()) "" else " ${b.mal}"))   // 2.16.0 볼거리 — 이름과 만져지는 것
        else malHagi("도착했습니다. ${y.mokjeok.ireum}입니다${if (s == 0) "" else ". ${s}시 방향에 있습니다"}." + ChatgeunMal.dochakMal(y.mokjeok.lat, y.mokjeok.lon))   // 2.504.0 (261210-A108) 찾을 때 받아 둔 근처 랜드마크로 끝맺음
        // 걸어서 닿으면 카메라로 문 찾기(카메라 묶음이 dochakHook 을 채움)
        // 2.38.0 (261013-A26, 이사장님 승인 2026-10-13) 담아 둔 문 자리가 있으면 시계 방향·걸음 수로 먼저 이끌고, 문 앞에서 카메라가 거듦(아이폰 2.66.0과 같음)
        val mk = y.mokjeok
        main.postDelayed({ MunIkkeulgi.sijak(mk.lat, mk.lon, dochakHook) }, 4000)
        Girok.namgi("dochak", mapOf("m" to d.toInt(), "ochae" to w.ochae.toInt()))
        NunGwanri.gamgi("dochak", georeumDo = true)   // 2.516.14 도착하면 감음(문 찾기는 따로 카메라를 엶)
    }

    // MARK: 차 안

    private fun chaAnnae(w: Jari, d0: Double, y: Yeojeong) {
        GanpanAllim.chaAn(w)   // 차 안 간판 알림
        // 2.62.0 (261017-A50, 이사장님 승인 2026-10-17) 터널 미리 알림·크게 돌 때·멈춘 까닭(웹 길눈에서 옮김, 아이폰 2.92.0과 같음) — 기차는 GichaAnnae 가 맡음
        if (y.talgeot != Talgeot.GICHA) ChaGeodeul.wichi(w, y) else ChaGeodeul.kkeut()
        // 2.88.0 (261101-A76, 이사장님 지시 2026-11-01) 지도 알림 — 다리·건너는 강·휴게소·나들목·요금소·고장 경계(기차·지하철은 기찻길 다리만, 아이폰과 같음)
        JidoAllim.wichi(w, y.talgeot == Talgeot.GICHA || y.talgeot == Talgeot.JIHACHEOL)
        // 2.31.0 (이사장님 승인) 승용차·택시는 받아 둔 차 길을 따라 남은 거리로 셈(아이폰과 같음)
        val d = (if (y.talgeot == Talgeot.CHA && ChaMat.gatEun(y.mokjeok.lat, y.mokjeok.lon)) ChaMat.namEunGilGeori(w) else null) ?: d0
        val mok = y.mokjeok.ireum
        val now = System.currentTimeMillis()
        // 2.27.0 차 안 길 맞춤(웹 길눈 0.84.0과 같음, 이사장님 허락) — 바른 길로 가는지, 내리는 곳의 길·건물·시계 방향·미터.
        // 승용차·택시에서만(버스·기차는 세워 달라 할 수 없음). 이 차례에 말했으면 남은 거리 눈금은 다음 차례로 미룸
        var mat = false
        if (y.talgeot == Talgeot.CHA && !w.georeumChu) {
            if (!ChaMat.gatEun(y.mokjeok.lat, y.mokjeok.lon)) {
                ChaMat.sijak(y.mokjeok.lat, y.mokjeok.lon, mok)
                // 2.97.0 (261121-A85, 이사장님 승인 2026-11-21 「1,2,3」, 아이폰 2.132.0과 같음) 드라이빙 모드 — 차로 가는 길 안내가 시작될 때 갈 길과 다른 길을 한 번
                if (AnnaeSeoljeong.deuraibingDoem) Deuraibing.mal(y.mokjeok.lat, y.mokjeok.lon, mok, false) { t -> main.post { Sori.mal(t, MalGeup.ANNAE) } }
            }
            mat = ChaMat.salpim(w) { malHagi(it) }
        }
        // 2.48.0 (261015-A36, 이사장님 승인 2026-10-15 「1」) 승용차·택시·콜은 100미터에서 내릴 준비, 30미터에서 내리셔도 좋다고(300·150미터는 너무 멀었음).
        //   버스·기차·고속버스는 아무 데서나 세울 수 없어 예전대로(아이폰 2.77.0과 같음)
        val chaNaerim = y.talgeot == Talgeot.CHA
        val dan = if (chaNaerim) listOf(5000, 3000, 2000, 1000, 500, 300, 100, 30) else listOf(5000, 3000, 2000, 1000, 500, 300, 150)
        if (mat || (chaNaerim && ChaMat.gilGidarim)) {
            // 남은 거리 눈금은 다음 위치 때(2.504.0(261213) 차 길을 받는 중이면 길 거리를 받은 뒤에)
        } else if (majimakGeoriMal == null) {
            for (g in dan) if (g.toDouble() >= d) chaGeori.add(g)
            majimakGeoriMal = d
            val g0 = "${mok}까지 ${Annae.geoMal(d)} 남았습니다."
            if (chaNaerim) {
                // 2.514.0 (아이폰과 같음) 시작할 때 말이 몰리지 않게 — 걸리는 시간과 길을 먼저, 그것을 10초 안에 못 받은 때만 남은 거리를
                val t0 = System.currentTimeMillis()
                chaSijakT = t0
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                    if (yj.jigeum != null && chaSijakT == t0 && Deuraibing.malT < t0 - 3000) malHagi(g0)
                }, 10000)
            } else malHagi(g0)
        } else {
            val saero = dan.filter { it.toDouble() >= d && !chaGeori.contains(it) }
            val g = saero.minOrNull()
            if (g != null) {
                chaGeori.addAll(saero)
                val beoseu = yj.talgeot == Talgeot.BEOSEU
                when {
                    beoseu && g == 500 -> malHagi("${mok}까지 ${Annae.geoMal(d)} 남았습니다. 버스 안내 방송을 잘 들으시고 내리실 준비를 하십시오.")
                    beoseu && g == 300 -> malHagi("곧 $mok 부근입니다. 버스 안내 방송을 잘 들으시고 가까운 정류장에서 내리십시오. 남은 거리 ${Annae.geoMal(d)}.")   // 2.31.0 단정하지 않음
                    chaNaerim && g == 100 -> { if (!ChaMat.hacha100Ham) malHagi("곧 ${mok}입니다${Annae.sigyeMal(sigye(w, y.mokjeok.lat, y.mokjeok.lon))}. 내리실 준비를 하십시오.") }
                    chaNaerim && g == 30 -> { if (!ChaMat.hacha30Ham) malHagi(Annae.naerimMal(mok)) }
                    chaNaerim -> malHagi("${mok}까지 ${Annae.geoMal(d)} 남았습니다.")
                    g == 300 -> malHagi("곧 $mok 부근입니다. 내리실 준비를 하십시오. 남은 거리 ${Annae.geoMal(d)}.")
                    g == 150 -> malHagi("$mok 부근입니다. 차에서 내려 걸으시면 저절로 걷는 안내로 연결해 드립니다.")
                    else -> malHagi("${mok}까지 ${Annae.geoMal(d)} 남았습니다.")
                }
            }
        }
        // 지나는 길과 동네
        if (w.sokdo > 3 && !w.georeumChu && now - gilMuleun >= 20000 && !gilMutneunJung) {
            gilMuleun = now
            gilMutneunJung = true
            Chatgi.gil(w.lat, w.lon) { r ->
                gilMutneunJung = false
                if (r != null) gilBoda(r.first, r.second)
            }
        }
        // 3분 넘게 말이 없으면 남은 거리 한 번
        if (now - majimakMal >= 180000) {
            malHagi("${mok}까지 ${Annae.geoMal(d)} 남았습니다.", MalGeup.JEONGBO)
        }
        // 내림 알아채기 — 목적지 800미터 안에서 40초 넘게 멈추고, 그사이 열다섯 걸음 넘게 걸으셨으면
        // 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 차 길과 곧은 거리 가운데 짧은 것으로 봄. 3킬로미터 안이면 1분 동안 꾸준히 걸으신 것으로도 내리신 것으로 봄
        if ((y.talgeot == Talgeot.CHA || y.talgeot == Talgeot.BEOSEU) && d0 <= 3000 && !w.georeumChu && w.ochae <= 30 &&
            naerimPandan.neoki(now / 1000.0, w.lat, w.lon, w.sokdo.toDouble(), Wichi.georeumSu, TalgeotGamji.georeum15cho)) {
            Girok.namgi("naerim_georeum", mapOf("d" to d.toInt(), "jik" to d0.toInt()))
            naeryeotda(jadong = true)
            return
        }
        if (!w.georeumChu && w.sokdo < 2 && minOf(d, d0) < 800) {
            if (neurinSijak == 0L) {
                neurinSijak = now
                neurinGeoreum = Wichi.georeumSu
            }
            if (now - neurinSijak >= 40000 && Wichi.georeumSu - neurinGeoreum >= 15) {
                naeryeotda(jadong = true)
            }
        } else if (w.sokdo >= 2) {
            neurinSijak = 0L   // 다시 달리면(초속 2미터 넘게) 내림 셈을 처음부터
        }
    }

    private fun gilBoda(gil: String, dong: String) {
        // 지나는 곳 안내(설정에서 끔), 말하는 간격(기본 60초), 동네는 자세히에서만
        val st = AnnaeSeoljeong
        if (!st.gilOn || System.currentTimeMillis() - gilMalTtae < st.gilGap * 1000L) return
        val jeonGil = majimakGil
        val jeonDong = majimakDong
        // 2.61.0 (261017-A49) 기차는 찻길을 달리지 않으니 길 이름은 말하지 않음(동네는 그대로, 웹 길눈과 같음)
        if (gil.isNotEmpty() && gil != majimakGil && yj.talgeot != Talgeot.GICHA) {
            if (majimakGil.isEmpty() && (System.currentTimeMillis() - chaSijakT < 25000 || majimakGeoriMal == null)) {   // 2.514.0 막 시작한 때 — 지금 길 이름은 말하지 않음
            } else if (majimakGil.isEmpty()) malHagi("지금 달리는 길은 ${gil}입니다.", MalGeup.JEONGBO)
            else malHagi("이제 ${gil}에 들어섰습니다.", MalGeup.JEONGBO)
            majimakGil = gil
        }
        if (dong.isNotEmpty() && dong != majimakDong) {
            if (majimakDong.isNotEmpty() && st.malSang >= 2) malHagi("${dong}에 들어왔습니다.", MalGeup.JEONGBO)
            majimakDong = dong
        }
        if (majimakGil != jeonGil || majimakDong != jeonDong) gilMalTtae = System.currentTimeMillis()
    }
}
