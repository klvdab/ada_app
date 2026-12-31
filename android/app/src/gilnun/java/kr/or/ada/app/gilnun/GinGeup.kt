// 안드로이드 길눈 — 긴급통화서비스(2.6.0, 빌드 261002-A9, 대표님 지시: 아이폰 길눈의 긴급통화서비스를 안드로이드에도 똑같이)
// 아이폰 GinGeup.swift(2.4.1~2.12.1)·Jiin.swift 를 같은 차례, 같은 말, 같은 나스 약속으로 옮겼습니다.
//   가족·지인(고르신 한 분), 자원봉사자, 현장영상해설사에게 화상통화를 청합니다.
//   웹 길눈 buleugi.html·domum4.html과 같은 길: 나스 /eyec/rel.php 로 부르고(call·jindo·hangup),
//   받으시면 곧장(누르지 않아도) 뒤 카메라와 마이크로 화상통화(WebRTC, 신호는 rel.php sig_put·sig_get, 나스 턴 서버).
//   받는 분 화면(nun4.html·자봉 앱)은 지금 그대로입니다. 길눈이 먼저 제안(offer)을 보내고 받는 분이 답(answer)을 보냅니다.
//   이사장님 지시: 1분 30초 기다림(가족·지인은 2.50.0부터 40초), 말소리는 요청 시작·받음·연결 실패 때만, 통화 중에는 길눈 말소리를 내지 않음(경고는 길게 진동).
// 안드로이드에서 더한 것:
//   통화 중에는 화면이 꺼지지 않게(카메라가 멈추지 않게). 길눈 화면이 닫히면 통화를 끊고 치움
//   카메라·마이크 허락은 요청을 누를 때 미리 여쭘(받으신 뒤 3초 안에 허락 창을 찾지 않아도 되게)
//   폰의 뒤로 동작을 통화 중에 하시면 통화를 끊고 알려 드림(묻지 않음)
//   갤럭시 워치의 긴급통화(두 번 눌러 확인) — 마지막으로 요청하신 가족·지인 한 분, 없으면 자원봉사자에게
// 가족·지인 명단 — 나스 /eyec/jiin.php(웹·아이폰 길눈과 같은 명부). 서버에는 이름과 열쇠만, 전화번호는 폰 안에만.
package kr.or.ada.app.gilnun

import android.Manifest
import android.content.Context
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import org.webrtc.RtpParameters
import org.webrtc.AudioSource
import org.webrtc.Camera1Enumerator
import org.webrtc.Camera2Enumerator
import org.webrtc.CameraEnumerator
import org.webrtc.CameraVideoCapturer
import org.webrtc.CapturerObserver
import org.webrtc.DataChannel
import org.webrtc.DefaultVideoDecoderFactory
import org.webrtc.DefaultVideoEncoderFactory
import org.webrtc.EglBase
import org.webrtc.IceCandidate
import org.webrtc.MediaConstraints
import org.webrtc.MediaStream
import org.webrtc.PeerConnection
import org.webrtc.PeerConnectionFactory
import org.webrtc.RTCStatsCollectorCallback
import org.webrtc.SdpObserver
import org.webrtc.SessionDescription
import org.webrtc.SurfaceTextureHelper
import org.webrtc.VideoFrame
import org.webrtc.VideoSource
import org.webrtc.audio.JavaAudioDeviceModule
import java.lang.ref.WeakReference
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale
import java.util.UUID
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/** 2.12.0 (261004-I1, 이사장님 승인) 영상 다리(턴) 주소 — 나스 설정 쪽지 /eyec/ice.json 에서 읽음.
 *  다리를 리눅스 서버로 옮기는 날 앱을 새로 받지 않고 쪽지 한 줄로 넘어가게. 못 읽으면 마지막으로 받은 것, 그것도 없으면 나스 다리(3478).
 *  길눈과 자봉이 함께 씀 */
object IceJuso {
    private val il = Executors.newSingleThreadExecutor()
    private var d: SharedPreferences? = null
    @Volatile private var majimak: String? = null

    fun sijak(c: Context) {
        if (d != null) return
        d = c.applicationContext.getSharedPreferences("gilnun_ice", Context.MODE_PRIVATE)
        majimak = d?.getString("ice", null)
    }

    /** 통화를 청하거나 울릴 때 미리 받아 둠 */
    fun gaengsin() {
        il.execute {
            val t = GinGeup.getText("/eyec/ice.json", emptyMap()) ?: return@execute
            try {
                val a = JSONObject(t).optJSONArray("ice") ?: return@execute
                if (a.length() == 0) return@execute
                majimak = a.toString()
                d?.edit()?.putString("ice", majimak)?.apply()
            } catch (e: Exception) {}
        }
    }

    fun servers(): List<PeerConnection.IceServer> {
        val s = majimak
        if (s != null) {
            try {
                val a = JSONArray(s)
                val l = (0 until a.length()).mapNotNull { i ->
                    val o = a.optJSONObject(i) ?: return@mapNotNull null
                    val u = o.optJSONArray("urls") ?: return@mapNotNull null
                    val urls = (0 until u.length()).map { u.optString(it) }.filter { it.isNotEmpty() }
                    if (urls.isEmpty()) return@mapNotNull null
                    val b = PeerConnection.IceServer.builder(urls)
                    val un = o.optString("username", "")
                    if (un.isNotEmpty()) b.setUsername(un).setPassword(o.optString("credential", ""))
                    b.createIceServer()
                }
                if (l.isNotEmpty()) return l
            } catch (e: Exception) {}
        }
        return listOf(
            PeerConnection.IceServer.builder(listOf("stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302")).createIceServer(),
            PeerConnection.IceServer.builder(listOf("turn:221.146.173.20:3478?transport=udp", "turn:221.146.173.20:3478?transport=tcp"))
                .setUsername("gilnun").setPassword("gilnun-turn-260911-v8k2q").createIceServer()
        )
    }
}

enum class GinGeupGalrae(val kod: String, val ireum: String) {
    JIIN("jiin", "가족·지인"),
    HAEBONG("haebong", "자원봉사자"),
    HAESEOLSA("haeseolsa", "현장영상해설사"),
    /** 2.11.0 가족·지인이 받지 않으셨을 때 — 자원봉사자와 현장영상해설사 함께(나스 rel.php 261004-1 dowum) */
    DOWUM("dowum", "자원봉사자와 현장영상해설사")
}

enum class GinGeupSangtae { EOPSEUM, YOCHEONG, YEONGYEOL, TONGHWA }

object GinGeup {
    private const val REL = "/eyec/rel.php"
    private const val HANDO = 90.0          // 1분 30초 기다림(초)
    /** 2.50.0 (261016-A38, 이사장님 승인 2026-10-16 「1」) 가족·지인은 40초까지 울리고 넘길지 여쭘(아이폰과 같음) */
    private const val JIIN_HANDO = 40.0
    private val main = Handler(Looper.getMainLooper())
    private val il = Executors.newSingleThreadExecutor()       // 부르기·진도·끊기
    private val sinhoIl = Executors.newSingleThreadExecutor()  // 신호 보내기 — 차례가 섞이지 않게 하나씩
    private var ctx: Context? = null

    /** 지금 길눈 화면(허락 여쭙기·화면 깨우기에 씀) */
    var hwalseong: WeakReference<GilnunActivity>? = null
    /** 형편이 바뀌면 화면이 채움 — 상태가 바뀌었는지, 글만 바뀌었는지는 화면이 가림 */
    var byeonhwa: (() -> Unit)? = null

    var sangtae = GinGeupSangtae.EOPSEUM
        private set
    var geul = ""
        private set
    /** 한마디 먼저 남기기 — 받는 분 화면에 뜸 */
    var malHan = ""
    /** 2.11.0 (261004-G1, 이사장님 승인) 가족·지인이 받지 않으셨을 때 — 자원봉사자와 현장영상해설사에게 넘길지 여쭘 */
    var neomgilkka = false
    /** 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 넘길지 여쭌 때 — 2분이 지나면 물음(「예, 요청합니다」 단추)을 거둠 */
    private var neomgilkkaTtae = 0L
    /** 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 말로 하기에서 별명으로 요청하셨을 때 시작 말 앞에 붙일 별명 */
    private var byeolMeori: String? = null
    /** 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 자원봉사자·현장영상해설사를 30초쯤 기다렸을 때 한 번 알렸는지 */
    private var jungganMal = false
    var galrae = GinGeupGalrae.JIIN
        private set
    var saram: JiinSaram? = null
        private set

    private var room = ""
    private var sijakTtae = 0L
    /** 2.64.0 (261017-A52, 이사장님 승인 2026-10-17) 요청·통화하는 동안 내 자리를 8초마다 받는 분께 보냄(웹 길눈 jari_nanum.js 1.1에서 옮김, 아이폰 2.94.0과 같음) */
    var jariBonaem = true
        private set
    private val jariR = object : Runnable {
        override fun run() {
            if (sangtae == GinGeupSangtae.EOPSEUM || room.isEmpty()) return
            jariBonae()
            main.postDelayed(this, 8000)
        }
    }
    private var sigN = 0
    private var sigMutneun = false
    private var cheot = true
    private var telMal = false
    private var junbiMal = false
    private var dasiHan = false
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 지인 쪽 신호가 닿지 않는다(targetOn 0)고 처음 들은 때(나스 secs) — 10초 이어지면 넘길지 여쭘(아이폰과 같음) */
    private var targetEopTtae: Double? = null

    private var factory: PeerConnectionFactory? = null
    private var egl: EglBase? = null
    private var pc: PeerConnection? = null
    private var capturer: CameraVideoCapturer? = null
    private var stHelper: SurfaceTextureHelper? = null
    private var vSrc: VideoSource? = null

    /** 2.516.14 할일장 49 (이사장님 12-28 15시 55분, 아이폰과 같음) 보아드림 영상을 가로(16:9)로 — 세로로 든 폰 장면이면 가운데 가로 띠만 잘라 보냄. 자를 것이 없으면 null */
    private fun garo(f: VideoFrame): VideoFrame? = try {
        val b = f.buffer
        val bw = b.width; val bh = b.height
        val doram = f.rotation == 90 || f.rotation == 270
        val dw = if (doram) bh else bw; val dh = if (doram) bw else bh
        if (bw <= 0 || bh <= 0 || dw * 9 >= dh * 16 - 16) null else {
            val th = (dw * 9 / 16) and 1.inv()
            val nb = if (doram) b.cropAndScale(((bw - th) / 2) and 1.inv(), 0, th, bh, th, bh)
                     else b.cropAndScale(0, ((bh - th) / 2) and 1.inv(), bw, th, bw, th)
            VideoFrame(nb, f.rotation, f.timestampNs)
        }
    } catch (e: Throwable) { null }
    private var aSrc: AudioSource? = null
    private var sorijariBakkum = false
    /** 2.72.0 (261024-A60, 이사장님 지시 2026-10-24) 카메라 영상이 실제로 나가는지 지킴(아이폰 2.104.0과 같음) —
     *  2026-10-24 새벽 아이폰 길눈 통화에서 말소리만 이어지고 영상이 가지 않았던 일. 그때까지 카메라가 켜졌는지·찍히는지 아무도 살피지 않았음 */
    private val kameraJang = AtomicInteger(0)
    private var kameraJang0 = 0
    private var kameraChasu = 0
    private var kameraDwi = true
    private var kameraJunbiMal = ""
    private var kameraAllimHam = false
    /** 통화 화면 글에 붙는 카메라 형편 한 줄 */
    var kameraSangtae = ""
        private set
    private val kameraJikimR = Runnable { kameraJikim() }
    // 2.516.19 (할일장 대클 214번, 아이폰 2.516.10과 같음) 통화 도중 길눈이 뒤로 가거나 화면이 잠겨 영상이 멈추면 알리고, 앞으로 오면 다시 켬
    private var jisokJang = 0
    private var jisokMeomchum = 0
    private val jisokR = object : Runnable {
        override fun run() {
            if (pc == null) return
            val n = kameraJang.get()
            if (sangtae != GinGeupSangtae.TONGHWA) { jisokJang = n; main.removeCallbacks(this); main.postDelayed(this, 5000); return }   // 아직 연결 중
            if (n > jisokJang) {
                if (jisokMeomchum >= 1) {
                    kameraSangtae = if (kameraDwi) "뒤쪽 카메라 영상이 가고 있습니다." else "앞쪽 카메라 영상이 가고 있습니다."
                    geulBakkum("통화 중입니다. $kameraSangtae")
                    Sori.tokbaek?.invoke("영상이 다시 갑니다.")
                    Girok.namgi("gingeup_kamera", mapOf("dan" to "dasi_gam", "cho" to jisokMeomchum * 5))
                }
                jisokMeomchum = 0
            } else {
                jisokMeomchum += 1
                val ap = Seongneung.apE
                val m = if (ap) "카메라 영상이 멈췄습니다. 다시 켜는 중입니다." else "길눈이 뒤로 가 있어 영상이 가지 않습니다. 화면을 켜고 길눈을 여시면 바로 영상이 갑니다."
                kameraSangtae = m
                if (jisokMeomchum == 1) {
                    geulBakkum("통화 중입니다. $m")
                    Girok.namgi("gingeup_kamera", mapOf("dan" to "jungdan", "ap" to ap))
                }
                if (jisokMeomchum % 3 == 1) Sori.tokbaek?.invoke(m)
                if (ap && jisokMeomchum % 3 == 1) {
                    val c = ctx; val v = vSrc
                    jisokJang = n
                    if (c != null && v != null) kameraSijak(c, v, 0)
                }
            }
            jisokJang = n
            main.removeCallbacks(this)
            main.postDelayed(this, 5000)
        }
    }
    private fun jisokSijak() { jisokJang = kameraJang.get(); main.removeCallbacks(jisokR); main.postDelayed(jisokR, 5000) }

    /** 3초마다 진도 묻기 — 요청 중일 때만 이어 돎 */
    private val jindoR = object : Runnable {
        override fun run() {
            if (sangtae != GinGeupSangtae.YOCHEONG || room.isEmpty()) return
            jindo()
            if (sangtae == GinGeupSangtae.YOCHEONG) main.postDelayed(this, 3000)
        }
    }
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 받으셨다는 소식 뒤 통화가 이어질 때까지 3초마다 받으신 분이 그대로인지 살핌 —
     *  자봉이 받기를 확인하지 못했거나 기다리는 사이 끊으면 나스 a=geojeol 로 taken 이 비고, 방이 닫히면 sal 이 거짓(아이폰과 같음) */
    @Volatile private var badeunJikimJung = false
    private val badeunJikimR = object : Runnable {
        override fun run() {
            if (sangtae != GinGeupSangtae.YEONGYEOL || room.isEmpty()) return
            main.postDelayed(this, 3000)
            if (badeunJikimJung) return
            badeunJikimJung = true
            val r = room
            il.execute {
                val t = getText(REL, mapOf("a" to "jindo", "room" to r))
                val j = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
                main.post {
                    badeunJikimJung = false
                    if (j == null || !j.optBoolean("ok", false)) return@post
                    if (sangtae != GinGeupSangtae.YEONGYEOL || room != r) return@post
                    // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) sal 은 참거짓·0/1 모두 읽음, 받은 분이 스스로 놓아 주었을 때(pulrim = geojeol)만 끝냄(아이폰과 같음)
                    val sv = j.opt("sal")
                    val sal = when (sv) { is Boolean -> sv; is Number -> sv.toInt() != 0; else -> true }
                    val noeum = j.optString("pulrim", "") == "geojeol" && (j.isNull("taken") || j.optString("taken", "").trim().isEmpty())
                    if (!sal || noeum) {
                        hangup()
                        Girok.namgi("gingeup_badeun_noeum", mapOf("sal" to sal))
                        kkeut("받으신 분과 연결되지 못했습니다. 다시 요청해 주십시오.")
                    }
                }
            }
        }
    }
    /** 1초마다 신호 받기 — 통화를 여는 동안·통화 중에만 이어 돎 */
    private val sigR = object : Runnable {
        override fun run() {
            if (pc == null || room.isEmpty()) return
            sigPoll()
            main.postDelayed(this, 1000)
        }
    }

    fun sijak(c: Context) {
        if (ctx == null) ctx = c.applicationContext
        Jiin.sijak(c)
        IceJuso.sijak(c)
    }

    /** 받는 분 화면에 뜰 내 이름 — 설정 탭에서 */
    var naIrum: String
        get() = Seoljeong.naIrum
        set(v) { Seoljeong.naIrum = v }

    private fun bakkum(s: GinGeupSangtae) {
        sangtae = s
        // 2.514.0 거는 동안에만 음악(아이폰과 같음)
        if (s == GinGeupSangtae.YOCHEONG) ctx?.let { GeoneunEumak.sijak(it, galrae) } else GeoneunEumak.meomchugi()
        // 2.25.0 통화가 이어진 동안 잠가도 마이크·카메라가 끊기지 않게
        ctx?.let { c -> if (s == GinGeupSangtae.YEONGYEOL || s == GinGeupSangtae.TONGHWA) TonghwaService.kyeogi(c) else TonghwaService.kkeugi(c) }
        // 통화 중에는 화면이 꺼지지 않게 — 카메라가 멈추지 않게
        val a = hwalseong?.get()
        if (a != null && !a.isFinishing) {
            if (s == GinGeupSangtae.EOPSEUM) a.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            else a.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
        byeonhwa?.invoke()
    }

    private fun geulBakkum(t: String) {
        if (geul == t) return
        geul = t
        byeonhwa?.invoke()
    }

    // MARK: 부르기

    /** 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) byeol — 말로 하기에서 별명으로 부르셨으면 「큰딸, 홍길동 님께 화상통화를 요청합니다.」 */
    fun yocheong(g: GinGeupGalrae, s: JiinSaram? = null, byeol: String? = null) {
        if (!GineungPan.doena("yeongsang")) return   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 걸지 않음(자봉 앱은 늘 켜짐)
        main.post { yocheongSok(g, s, byeol) }
    }

    private fun yocheongSok(g: GinGeupGalrae, s: JiinSaram?, byeol: String?) {
        if (sangtae != GinGeupSangtae.EOPSEUM) return
        if (ctx == null) return
        IceJuso.gaengsin()
        neomgilkka = false
        jungganMal = false
        byeolMeori = if (g == GinGeupGalrae.JIIN) byeol else null
        galrae = g
        saram = s
        cheot = true
        telMal = false
        junbiMal = false
        dasiHan = false
        targetEopTtae = null
        room = "j" + UUID.randomUUID().toString().lowercase(Locale.US).filter { it.isLetterOrDigit() }.take(10)
        sijakTtae = System.currentTimeMillis()
        if (g == GinGeupGalrae.JIIN && s != null) Jiin.majimakNoki(s.id)   // 워치 긴급통화가 부를 한 분
        MalHagi.meomchum()   // 긴급통화 중에는 마이크를 통화에 내어 줌
        bakkum(GinGeupSangtae.YOCHEONG)
        jariBonaem = true   // 2.64.0
        main.removeCallbacks(jariR)
        main.postDelayed(jariR, 1500)
        var mal: String
        if (g == GinGeupGalrae.JIIN) {
            val nm = s?.name ?: "가족·지인"
            mal = (byeolMeori?.let { "$it, " } ?: "") + "$nm 님께 화상통화를 요청합니다."
            if (s != null && Jiin.tel(s.id).isNotEmpty()) mal += " 전화 걸기 단추도 있습니다."
        } else {
            mal = "${g.ireum}에게 호출 신호를 보냅니다."
        }
        geul = mal
        byeonhwa?.invoke()
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 하던 길눈 말과 목소리 토막을 멈추고 시작 말만(아이폰과 같게)
        Sori.meomchugi()
        TomakDeutgi.meomchugi()
        Sori.mal(mal)
        Girok.namgi("gingeup_yocheong", mapOf("g" to g.kod))
        heorakMiri()

        var where = ""
        val jari = HashMap<String, String>()
        Wichi.jigeum?.let { w ->
            where = String.format(Locale.US, "%.3f,%.3f", w.lat, w.lon)
            jari["lat"] = String.format(Locale.US, "%.6f", w.lat)
            jari["lon"] = String.format(Locale.US, "%.6f", w.lon)
        }
        val meonjeo = if (g == GinGeupGalrae.HAESEOLSA) "haeseolsa" else "jiin"
        val target = if (g == GinGeupGalrae.JIIN) (s?.k ?: "") else ""
        val q = hashMapOf("a" to "call", "room" to room, "who" to naIrum.ifEmpty { "길눈 이용자" },
            "where" to where, "gil" to malHan, "meonjeo" to meonjeo, "galrae" to g.kod, "target" to target)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 한 폰 표 — 같은 폰의 내 자봉 앱은 울리지 않게(나스가 가림)
        val gd = HanPon.gd(ctx)
        if (gd.isNotEmpty()) q["gd"] = gd
        // 아이폰은 여정의 목적지를 실음 — 안드로이드는 점지도 따라 걷는 중이면 그 길의 도착지
        val jg = JeomEngine.gil
        if (JeomEngine.georeoJung && jg != null && jg.to.isNotEmpty()) {
            q["mok"] = jg.to
            // 다음 판(261201) 따라 걷는 점지도는 걸음 좌표라 실제 자리가 아님 — 길 끝의 원래 자리를 보냄(없으면 보내지 않음)
            (jg.wonKkeut ?: if (jg.georeumJwa) null else jg.pts.lastOrNull()?.let { it.lat to it.lon })?.let { q["mlat"] = it.first.toString(); q["mlon"] = it.second.toString() }
        }
        val bureum = hashMapOf("a" to "bureum", "room" to room, "gil" to malHan, "meonjeo" to meonjeo, "galrae" to g.kod, "target" to target)
        for ((k, v) in jari) if (!bureum.containsKey(k)) bureum[k] = v
        val r = room
        val owner = Jiin.owner
        il.execute {
            // 나스 통화 중계(턴) 서버가 꺼져 있으면 켬 — 웹 길눈과 같게
            getText("/jungye/turn_ctl.php", mapOf("k" to "turn-260911-p7wq", "a" to "kyeogi"))
            getText("jeom_db.php", bureum)
            // 지인은 먼저 찍어 두고(누구에게 가는지 서버가 알게) 그다음 부름
            if (g == GinGeupGalrae.JIIN && s != null) {
                getText("/eyec/jiin.php", mapOf("a" to "jjik", "owner" to owner, "id" to s.id, "room" to r))
            }
            // 2.504.0 (261217-A122, 아이폰과 같음) 서버가 쉬는 것과 통신이 안 되는 것을 가려 말함
            majimakKod = 0
            val ok = getText(REL, q) != null
            val swim = majimakKod >= 400
            main.post {
                if (sangtae != GinGeupSangtae.YOCHEONG || room != r) return@post
                if (!ok) {
                    kkeut(if (swim) "보아드림 서비스를 연결하는 협회 서버가 지금 쉬고 있어 부르지 못했습니다. 다시 누르셔도 되지 않습니다. 급하시면 112나 119에, 아니면 가족이나 지인에게 전화하십시오." else "요청을 보내지 못했습니다. 통신을 확인하시고 다시 눌러 주십시오.")
                    return@post
                }
                main.removeCallbacks(jindoR)
                main.post(jindoR)   // 곧바로 한 번, 그 뒤 3초마다
            }
        }
    }

    /** 요청 그만두기 / 통화 끊기 */
    fun geumanhagi() {
        main.post {
            if (sangtae == GinGeupSangtae.EOPSEUM) return@post
            val tonghwa = sangtae == GinGeupSangtae.TONGHWA
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 끊었다는 신호(bye)를 먼저 보내고 1.5초 뒤에 방을 닫음(a=hangup) —
            //   함께 보내면 방이 먼저 지워져 자봉이 끊긴 줄 모르던 일(아이폰과 같음)
            if (pc != null) {
                sigPut(JSONObject().put("t", "bye"))
                hangup(1500)
            } else {
                hangup()
            }
            kkeut(if (tonghwa) "통화를 끊었습니다." else "요청을 그만두었습니다.")
        }
    }

    /** 길눈 화면이 닫힐 때 — 받는 분께 끊었다고 알리고 모두 치움 */
    fun dateum() {
        if (sangtae == GinGeupSangtae.EOPSEUM) return
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) bye 먼저, 방 닫기는 1.5초 뒤
        if (pc != null) {
            sigPut(JSONObject().put("t", "bye"))
            hangup(1500)
        } else {
            hangup()
        }
        kkeut("통화를 끊었습니다.")
    }

    /** 가족·지인께 전화 걸기 — 전화 앱을 번호를 넣은 채로 엶 */
    fun jeonhwa(a: GilnunActivity) {
        val s = saram ?: return
        val t = Jiin.tel(s.id)
        if (t.isEmpty()) return
        try {
            a.startActivity(android.content.Intent(android.content.Intent.ACTION_DIAL, android.net.Uri.parse("tel:$t")))
        } catch (e: Exception) {
            Sori.mal("전화 앱을 열지 못했습니다.")
        }
    }

    /** 갤럭시 워치의 긴급통화 — 마지막으로 요청하신 가족·지인 한 분(받겠다고 하신 분이 한 분뿐이면 그분), 없으면 자원봉사자.
     *  명단을 아직 받지 않았으면 먼저 받아 봄(3초 안에). 워치에 돌려줄 말은 dap 으로 */
    fun watchYocheong(dap: (String) -> Unit) {
        if (sangtae != GinGeupSangtae.EOPSEUM) { dap("이미 보아드림 통화 중입니다. 폰 길눈의 보아드림 서비스 화면에서 끊으실 수 있습니다."); return }
        hwamyeonYeolgi()
        var han = false
        val hagi: () -> Unit = {
            if (!han) {
                han = true
                val s = Jiin.majimak()
                if (s != null) {
                    yocheong(GinGeupGalrae.JIIN, s)
                    dap("폰 길눈이 ${s.name} 님께 화상통화를 요청합니다.")
                } else {
                    yocheong(GinGeupGalrae.HAEBONG)
                    dap("폰 길눈이 자원봉사자에게 호출 신호를 보냅니다.")
                }
            }
        }
        if (Jiin.bulreoom) { hagi(); return }
        Jiin.bureogi { hagi() }
        main.postDelayed({ hagi() }, 3000)
    }

    /** 길 찾기 탭의 긴급통화서비스 화면을 엶(말로 하기·워치에서 요청할 때 — 끊기 단추가 바로 보이게) */
    fun hwamyeonYeolgi() {
        val a = hwalseong?.get() ?: return
        if (a.isFinishing) return
        if (a.wiHwamyeon is GinGeupHwamyeon) return
        a.cheotHwamyeonEuro(GinGeupHwamyeon())
    }

    private fun jindo() {
        if (sangtae != GinGeupSangtae.YOCHEONG || room.isEmpty()) return
        // 나스가 답하지 않아도 폰 시계로 한도를 지킴 — 요청이 끝없이 걸려 있지 않게
        if ((System.currentTimeMillis() - sijakTtae) / 1000.0 >= (if (galrae == GinGeupGalrae.JIIN) JIIN_HANDO else HANDO) + 10) {
            hangup()
            // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 전화번호가 있는 가족·지인일 때만 전화 말을 붙임
            kkeut(if (telItda()) "연결되지 못했습니다. 통신이 약할 수 있습니다. 다시 요청하시거나 전화를 거실 수 있습니다."
                  else "연결되지 못했습니다. 통신이 약할 수 있습니다. 다시 요청해 주십시오.")
            return
        }
        val r = room
        il.execute {
            val t = getText(REL, mapOf("a" to "jindo", "room" to r)) ?: return@execute
            val j = try { JSONObject(t) } catch (e: Exception) { return@execute }
            if (!j.optBoolean("ok", false)) return@execute
            main.post { jindoBatda(j, r) }
        }
    }

    private fun jindoBatda(j: JSONObject, r: String) {
        if (sangtae != GinGeupSangtae.YOCHEONG || r != room) return
        val s = Jeomjido.su(j, "secs") ?: ((System.currentTimeMillis() - sijakTtae) / 1000.0)
        val taken = j.optString("taken", "").trim()
        if (!j.isNull("taken") && taken.isNotEmpty()) {
            main.removeCallbacks(jindoR)
            geul = "$taken 님이 받으셨습니다. 연결 중입니다."
            bakkum(GinGeupSangtae.YEONGYEOL)
            Sori.mal("$taken 님이 받으셨습니다. 카메라와 마이크를 켭니다.")
            Girok.namgi("gingeup_badeum")
            main.postDelayed({ if (room == r) tonghwaSijak() }, 3000)
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 받으신 분이 받기를 놓으면(나스 taken 이 비면) 40초를 기다리지 않고 곧바로 마침(아이폰과 같음)
            main.removeCallbacks(badeunJikimR)
            main.postDelayed(badeunJikimR, 3000)
            // 받으신 뒤 40초 안에 통화가 이어지지 않으면 마침
            main.postDelayed({
                if (sangtae == GinGeupSangtae.YEONGYEOL && room == r) {
                    hangup()
                    kkeut("통화를 연결하지 못했습니다. 다시 요청해 주십시오.")
                }
            }, 40000)
            return
        }
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 받는 분이 거절하시면(나스 a=geojeol) 한도(가족·지인 40초, 그 밖 1분 30초)를 기다리지 않음 —
        //   지인 한 분이면 한 번의 거절로, 여럿에게 갔으면 울린 분(dae) 모두가 거절하셨을 때
        val geojeol = (Jeomjido.su(j, "geojeol") ?: 0.0).toInt()
        val daeSu = (Jeomjido.su(j, "dae") ?: 0.0).toInt()
        if (galrae == GinGeupGalrae.JIIN && geojeol >= 1) {
            val nm = saram?.name ?: "가족·지인"
            hangup()
            Girok.namgi("gingeup_geojeol", mapOf("g" to galrae.kod))
            neomgilkkaMutgi("$nm 님이 지금 받기 어렵다고 하셨습니다. 자원봉사자와 현장영상해설사에게 요청할까요?")
            return
        }
        if (galrae != GinGeupGalrae.JIIN && daeSu > 0 && geojeol >= daeSu) {
            hangup()
            Girok.namgi("gingeup_geojeol", mapOf("g" to galrae.kod, "n" to geojeol))
            kkeut("${galrae.ireum}가 지금 받기 어렵다고 하셨습니다. 다른 갈래를 고르시거나 잠시 뒤 다시 호출해 주십시오.")
            return
        }
        if (galrae == GinGeupGalrae.JIIN) {
            val nm = saram?.name ?: "가족·지인"
            if (s >= 15 && !telMal) {
                telMal = true
                val tel = saram?.let { Jiin.tel(it.id) } ?: ""
                Sori.mal("$nm 님이 아직 받지 않으셨습니다. 계속 요청 중입니다." + (if (tel.isEmpty()) "" else " 전화로 하시려면 전화 걸기를 누르십시오."))
            }
            val targetOn = when (val v = j.opt("targetOn")) {
                is Boolean -> v
                is Number -> v.toInt() != 0
                else -> true
            }
            if (cheot && !targetOn && !junbiMal) {
                junbiMal = true
                Sori.mal("$nm 님은 아직 자봉 앱으로 받기를 켜지 않으셨거나 받지 않기로 해 두셔서 신호가 닿지 않을 수 있습니다.")
            }
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 신호가 닿지 않는 지인(받기를 꺼 두셨거나 같은 폰의 내 자봉 앱)이면
            //   40초를 말없이 기다리지 않고 10초 뒤 자원봉사자와 현장영상해설사에게 넘길지 여쭘(받으신 분이 있으면 위에서 이미 이음, 아이폰과 같음)
            if (targetOn) targetEopTtae = null
            else if (targetEopTtae == null) targetEopTtae = s
            val t0 = targetEopTtae
            if (t0 != null && s - t0 >= 10) {
                hangup()
                Girok.namgi("gingeup_target_eopseum")
                neomgilkkaMutgi("$nm 님께 지금 연결할 수 없습니다. 자원봉사자와 현장영상해설사에게 요청할까요?")
                return
            }
            if (s >= JIIN_HANDO) {
                hangup()
                neomgilkkaMutgi("$nm 님이 받지 않으십니다. 자원봉사자와 현장영상해설사에게 요청할까요?")
                return
            }
        } else {
            val n = (Jeomjido.su(j, "dae") ?: 0.0).toInt()
            val gi = galrae.ireum
            geulBakkum(if (n > 0) "$gi ${n}분께 호출 중입니다." else "지금 받으실 수 있는 ${gi}가 없습니다.")
            if (cheot && n == 0) {
                hangup()
                kkeut("지금 받으실 수 있는 ${gi}가 없습니다. 다른 갈래를 고르시거나 잠시 뒤 다시 호출해 주십시오." + bamMal())   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16)
                return
            }
            if (s >= HANDO) {
                hangup()
                kkeut("${gi}와 연결되지 못했습니다. 다른 갈래를 고르시거나 다시 호출해 주십시오." + bamMal())   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16)
                return
            }
            // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 1분 30초 가운데 30초쯤에 한 번만 — 말없이 오래 기다리지 않게
            if (s >= 30 && !jungganMal && n > 0) {
                jungganMal = true
                Sori.mal("$gi ${n}분께 계속 요청 중입니다.")
            }
        }
        cheot = false
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) dwi 밀리초 뒤에 방을 닫을 수 있게 — 끊었다는 신호(bye)가 먼저 닿도록(아이폰과 같음) */
    private fun hangup(dwi: Long = 0L) {
        val r = room
        if (r.isEmpty()) return
        val bonae = Runnable { il.execute { getText(REL, mapOf("a" to "hangup", "room" to r)) } }
        if (dwi > 0L) main.postDelayed(bonae, dwi) else bonae.run()
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 가족·지인께 닿지 않았을 때 — 자원봉사자와 현장영상해설사에게 넘길지 여쭙고,
     *  말로 하기에도 「네·아니요」 물음으로 걸어 둠(말로 하기가 여쭌 뒤 마이크를 한 번 엶). 단추(예·아니요)는 그대로(아이폰과 같음) */
    private fun neomgilkkaMutgi(mal: String) {
        neomgilkka = true
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 2분이 지나면 물음을 거둠(말로 하기의 물음도 2분)
        val t = System.currentTimeMillis()
        neomgilkkaTtae = t
        main.postDelayed({ if (neomgilkkaTtae == t) neomgilkkaSalpigi() }, 121_000L)
        kkeut(mal, malEopsi = true)
        MalHagi.neomgilkkaMutgi(mal)
    }

    /** 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 넘길지 여쭌 지 2분이 지났으면 물음과 그 글을 거둠 — 화면을 그릴 때와 말로 대답할 때 살핌 */
    fun neomgilkkaSalpigi() {
        if (!neomgilkka || sangtae != GinGeupSangtae.EOPSEUM) return
        if (System.currentTimeMillis() - neomgilkkaTtae < 120_000L) return
        neomgilkka = false
        geul = ""
        byeonhwa?.invoke()
    }

    /** 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 지금 요청한 가족·지인께 전화번호가 있는가 */
    private fun telItda(): Boolean {
        val s = saram ?: return false
        return galrae == GinGeupGalrae.JIIN && Jiin.tel(s.id).isNotEmpty()
    }

    /** 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 받을 분이 없거나 연결되지 못했을 때 덧붙이는 말 */
    fun bamMal(): String = " 자원봉사자와 현장영상해설사는 스스로 정하신 요일과 시간에만 받으십니다."

    /** 지금 받을 수 있는 분 수(-1 은 아직 모름) — 요청하시기 전에 단추 이름에 담음 */
    var suHaebong = -1
        private set
    var suHaeseolsa = -1
        private set
    fun suMal(n: Int) = if (n < 0) "" else if (n == 0) " — 지금은 받을 수 있는 분이 없습니다" else " — 지금 받을 수 있는 분 ${n}분"
    fun suSalpigi(gd: String, kkeut: () -> Unit) {
        Thread {
            val t = getText("/eyec/rel.php", if (gd.isEmpty()) mapOf("a" to "su") else mapOf("a" to "su", "gd" to gd))
            val o = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            if (o == null || !o.optBoolean("ok", false)) return@Thread
            main.post { suHaebong = o.optInt("haebong", -1); suHaeseolsa = o.optInt("haeseolsa", -1); kkeut() }
        }.start()
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) malEopsi 면 말은 하지 않음(말로 하기가 대신 말하고 다 말한 뒤 마이크를 엶) */
    // MARK: 2.64.0 (261017-A52, 이사장님 승인 2026-10-17) 내 자리 보내기 — 받는 분 화면에 주소·국가지점번호·바라보는 쪽·빠르기·지도
    fun jariBonaegiBakkugi() {
        jariBonaem = !jariBonaem
        Sori.mal(if (jariBonaem) "내 자리를 다시 보냅니다." else "내 자리를 보내지 않습니다. 받는 분은 지금 어디 계신지 모르십니다.")
        if (jariBonaem) jariBonae()
        byeonhwa?.invoke()
    }

    private fun jariBonae() {
        if (!jariBonaem || sangtae == GinGeupSangtae.EOPSEUM || room.isEmpty()) return
        val w = Wichi.jigeum ?: return
        val q = mapOf("a" to "jari", "room" to room,
            "la" to String.format(Locale.US, "%.6f", w.lat), "lo" to String.format(Locale.US, "%.6f", w.lon),
            "acc" to w.ochae.toInt().toString(), "bang" to (if (w.banghyang >= 0) w.banghyang.toInt().toString() else ""),
            "sok" to (if (w.sokdo > 0) String.format(Locale.US, "%.1f", w.sokdo) else "0"),
            "jj" to (Jijeom.geul(w.lat, w.lon) ?: ""))
        il.execute { getText(REL, q) }
    }

    private fun kkeut(mal: String, malEopsi: Boolean = false) {
        main.removeCallbacks(jariR)   // 2.64.0
        main.removeCallbacks(jindoR)
        main.removeCallbacks(badeunJikimR)   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09)
        main.removeCallbacks(sigR)
        chiugi()
        room = ""
        sigMutneun = false
        Sori.tonghwaJung = false
        geul = mal
        bakkum(GinGeupSangtae.EOPSEUM)
        if (!malEopsi) Sori.mal(mal)
        Girok.namgi("gingeup_kkeut")
        TonghwaDwi.kkeut()
    }

    /** 카메라·통화·소리 자리를 모두 치움 — 화면 줄에서만 부름(WebRTC 의 알림 줄에서 부르면 멈춰 섬) */
    private fun chiugi() {
        main.removeCallbacks(kameraJikimR)   // 2.72.0
        main.removeCallbacks(jisokR); jisokMeomchum = 0   // 2.516.19
        kameraSangtae = ""
        kameraJunbiMal = ""
        kameraAllimHam = false
        try { capturer?.stopCapture() } catch (e: Exception) {}
        try { capturer?.dispose() } catch (e: Exception) {}
        capturer = null
        try { pc?.dispose() } catch (e: Exception) {}   // 보내던 소리·화면 줄도 함께 치움
        pc = null
        try { vSrc?.dispose() } catch (e: Exception) {}
        vSrc = null
        try { aSrc?.dispose() } catch (e: Exception) {}
        aSrc = null
        try { stHelper?.dispose() } catch (e: Exception) {}
        stHelper = null
        sorijariDoedollim()
    }

    // MARK: 허락

    private fun heorakItda(p: String): Boolean {
        val c = ctx ?: return false
        return ContextCompat.checkSelfPermission(c, p) == PackageManager.PERMISSION_GRANTED
    }

    /** 요청을 누를 때 — 카메라·마이크 허락이 없으면 미리 여쭘(통화를 기다리는 동안 답하시게) */
    private fun heorakMiri() {
        if (heorakItda(Manifest.permission.CAMERA) && heorakItda(Manifest.permission.RECORD_AUDIO)) return
        val a = hwalseong?.get() ?: return
        if (a.isFinishing) return
        a.tonghwaHeorak { }
    }

    // MARK: 화상통화

    private fun tonghwaSijak() {
        if (sangtae != GinGeupSangtae.YEONGYEOL || room.isEmpty()) return
        val a = hwalseong?.get()
        if ((!heorakItda(Manifest.permission.CAMERA) || !heorakItda(Manifest.permission.RECORD_AUDIO)) && a != null && !a.isFinishing) {
            a.tonghwaHeorak { main.post { tonghwaIeum() } }
            return
        }
        tonghwaIeum()
    }

    private fun factoryJunbi(c: Context): PeerConnectionFactory? {
        factory?.let { return it }
        return try {
            PeerConnectionFactory.initialize(PeerConnectionFactory.InitializationOptions.builder(c).createInitializationOptions())
            val e = EglBase.create()
            egl = e
            val adm = JavaAudioDeviceModule.builder(c)
                .setUseHardwareAcousticEchoCanceler(true)
                .setUseHardwareNoiseSuppressor(true)
                .createAudioDeviceModule()
            val f = PeerConnectionFactory.builder()
                .setAudioDeviceModule(adm)
                .setVideoEncoderFactory(DefaultVideoEncoderFactory(e.eglBaseContext, true, true))
                .setVideoDecoderFactory(DefaultVideoDecoderFactory(e.eglBaseContext))
                .createPeerConnectionFactory()
            factory = f
            f
        } catch (x: Throwable) {
            Girok.namgi("gingeup_oryu", mapOf("dan" to "factory", "e" to (x.message ?: "")))
            null
        }
    }

    private fun tonghwaIeum() {
        if (sangtae != GinGeupSangtae.YEONGYEOL || pc != null) return
        val c = ctx ?: return
        val f = factoryJunbi(c)
        if (f == null) { hangup(); kkeut("통화를 열지 못했습니다. 다시 요청해 주십시오."); return }
        Sori.tonghwaJung = true
        Sori.meomchugi()
        TomakDeutgi.meomchugi()   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 목소리 토막도 멈춤
        val ice = IceJuso.servers()   // 2.12.0 나스 설정 쪽지에서
        val cfg = PeerConnection.RTCConfiguration(ice).apply {
            sdpSemantics = PeerConnection.SdpSemantics.UNIFIED_PLAN
            continualGatheringPolicy = PeerConnection.ContinualGatheringPolicy.GATHER_CONTINUALLY
        }
        val p = try { f.createPeerConnection(cfg, Jikkim()) } catch (x: Throwable) { null }
        if (p == null) {
            hangup()
            kkeut("통화를 열지 못했습니다. 다시 요청해 주십시오.")
            return
        }
        pc = p
        sorijariKyeogi()
        try {
            val a0 = f.createAudioSource(MediaConstraints())
            aSrc = a0
            p.addTrack(f.createAudioTrack("a0", a0), listOf("s0"))
            val v0 = f.createVideoSource(false)
            vSrc = v0
            val vSender = p.addTrack(f.createVideoTrack("v0", v0), listOf("s0"))
            // 2.516.17 (할일장 대클 20번, 이사장님 12-28 22시 16분 「1,2 모두」, 아이폰과 같음) 해설사께는 또렷함이 먼저 — 그림 크기는 지키고 보내는 양 위쪽 2.5메가. 이어진 뒤에도 두 번 더 맞춤
            val matchum = Runnable {
                try {
                    val pr = vSender.parameters
                    pr.degradationPreference = RtpParameters.DegradationPreference.MAINTAIN_RESOLUTION
                    for (e in pr.encodings) { e.maxBitrateBps = 2_500_000; e.minBitrateBps = 600_000 }
                    vSender.setParameters(pr)
                } catch (x: Throwable) { Girok.namgi("gingeup_oryu", mapOf("dan" to "hwajil", "e" to (x.message ?: ""))) }
            }
            matchum.run(); main.postDelayed(matchum, 3000); main.postDelayed({ matchum.run(); Girok.namgi("gingeup_hwajil", mapOf("deul" to vSender.parameters.encodings.size)) }, 8000)
            kameraKyeogi(c, v0)
        } catch (x: Throwable) {
            Girok.namgi("gingeup_oryu", mapOf("dan" to "track", "e" to (x.message ?: "")))
        }
        sigN = 0
        sigMutneun = false
        main.removeCallbacks(sigR)
        main.postDelayed(sigR, 1000)
        offerBonaegi(false)
        geulBakkum("도와주실 분과 연결 중입니다.")
        Girok.namgi("gingeup_tonghwa_sijak")
    }

    /** 뒤 카메라를 켬 — 가로 1280에 가깝게, 초당 24장(아이폰과 같음). 허락이 없으면 목소리만
     *  2.72.0 (261024-A60, 이사장님 지시 2026-10-24) 켜졌는지·실제로 찍히는지 살핌 — 0: 뒤 1280, 1: 뒤 640, 2: 앞 640. 못 켜거나 4초 동안 한 장도 안 찍히면 다음 차례로 */
    private fun kameraKyeogi(c: Context, v0: VideoSource) {
        // 2.72.0 길눈의 다른 카메라 눈(문 찾기·글자 읽기·사람 감지·계단·턱 알림 등)이 카메라를 쥐고 있으면 통화 영상이 막힘 — 통화 전에 모두 멈춤(아이폰과 같음)
        val kkeun = try { Kamera.juin?.ireum ?: "" } catch (x: Throwable) { "" }
        TonghwaDwi.sijak()   // 2.515.0 (261223-A144) 통화 뒤 카메라 눈으로 — 감기 전에
        try { Kamera.modukkeugi(false) } catch (x: Throwable) {}
        Girok.namgi("gingeup_kamera", mapOf("dan" to "dareun_meomchum", "kkeun" to kkeun))
        kameraSijak(c, v0, 0)
    }

    private fun kameraSijak(c: Context, v0: VideoSource, chasu: Int) {
        kameraChasu = chasu
        main.removeCallbacks(kameraJikimR)
        try { capturer?.stopCapture() } catch (e: Exception) {}
        try { capturer?.dispose() } catch (e: Exception) {}
        capturer = null
        try { stHelper?.dispose() } catch (e: Exception) {}
        stHelper = null
        if (!heorakItda(Manifest.permission.CAMERA)) {
            Girok.namgi("gingeup_oryu", mapOf("dan" to "kamera_heorak"))
            Girok.namgi("gingeup_kamera", mapOf("dan" to "heorak_eopseum"))
            kameraMotham("길눈의 카메라 허락이 꺼져 있어 영상이 가지 않습니다. 말소리만 이어집니다. 통화를 마치신 뒤 폰 설정의 애플리케이션, 길눈, 권한에서 카메라를 허용해 주십시오.")
            return
        }
        val en: CameraEnumerator = if (Camera2Enumerator.isSupported(c)) Camera2Enumerator(c) else Camera1Enumerator(true)
        val names = en.deviceNames
        val dwi = names.firstOrNull { en.isBackFacing(it) }
        val ap = names.firstOrNull { en.isFrontFacing(it) }
        val nm = (if (chasu >= 2) (ap ?: dwi) else (dwi ?: ap)) ?: names.firstOrNull()
        if (nm == null) {
            Girok.namgi("gingeup_kamera", mapOf("dan" to "jangchi_eopseum", "su" to names.size))
            kameraMotham("카메라를 찾지 못해 영상이 가지 않습니다. 말소리만 이어집니다.")
            return
        }
        kameraDwi = en.isBackFacing(nm)
        val ch = chasu
        val cap = try {
            en.createCapturer(nm, object : CameraVideoCapturer.CameraEventsHandler {
                override fun onCameraError(e: String?) { main.post { Girok.namgi("gingeup_kamera", mapOf("dan" to "oryu", "e" to (e ?: ""), "chasu" to ch)) } }
                override fun onCameraDisconnected() { main.post { Girok.namgi("gingeup_kamera", mapOf("dan" to "kkeunkim", "chasu" to ch)) } }
                override fun onCameraFreezed(e: String?) { main.post { Girok.namgi("gingeup_kamera", mapOf("dan" to "meomchum", "e" to (e ?: ""), "chasu" to ch)) } }
                override fun onCameraOpening(n: String?) {}
                override fun onFirstFrameAvailable() {}
                override fun onCameraClosed() {}
            })
        } catch (x: Throwable) { null }
        if (cap == null) {
            Girok.namgi("gingeup_kamera", mapOf("dan" to "kyeogi_silpae", "chasu" to chasu, "e" to "createCapturer"))
            daeumKamera(c, v0)
            return
        }
        val bon = v0.capturerObserver
        val segi = object : CapturerObserver {
            override fun onCapturerStarted(ok: Boolean) {
                bon.onCapturerStarted(ok)
                if (!ok) main.post { Girok.namgi("gingeup_kamera", mapOf("dan" to "kyeogi_silpae", "chasu" to ch, "e" to "started false")) }
            }
            override fun onCapturerStopped() { bon.onCapturerStopped() }
            override fun onFrameCaptured(f: VideoFrame?) {
                kameraJang.incrementAndGet()
                val g = if (f != null) garo(f) else null
                bon.onFrameCaptured(g ?: f)
                g?.release()
            }
        }
        try {
            val h = SurfaceTextureHelper.create("GinGeupKamera", egl?.eglBaseContext)
            stHelper = h
            cap.initialize(h, c, segi)
            if (chasu == 0) cap.startCapture(1280, 720, 24) else cap.startCapture(640, 480, 24)
        } catch (x: Throwable) {
            Girok.namgi("gingeup_kamera", mapOf("dan" to "kyeogi_silpae", "chasu" to chasu, "e" to (x.message ?: "")))
            try { cap.dispose() } catch (e: Exception) {}
            daeumKamera(c, v0)
            return
        }
        capturer = cap
        kameraSangtae = "카메라를 켜는 중입니다."
        Girok.namgi("gingeup_kamera", mapOf("dan" to "kyeojim", "chasu" to chasu, "dwi" to kameraDwi))
        kameraJang0 = kameraJang.get()
        main.postDelayed(kameraJikimR, 4000)
    }

    private fun kameraJikim() {
        if (pc == null) return
        val n = kameraJang.get() - kameraJang0
        if (n > 0) {
            kameraDoem(n)
        } else {
            Girok.namgi("gingeup_kamera", mapOf("dan" to "jang_eopseum", "chasu" to kameraChasu))
            val c = ctx ?: return
            val v = vSrc ?: return
            daeumKamera(c, v)
        }
    }

    private fun daeumKamera(c: Context, v0: VideoSource) {
        if (pc == null) return
        if (kameraChasu < 2) {
            kameraSijak(c, v0, kameraChasu + 1)
        } else {
            try { capturer?.stopCapture() } catch (e: Exception) {}
            try { capturer?.dispose() } catch (e: Exception) {}
            capturer = null
            kameraMotham("카메라를 켜지 못해 영상이 가지 않습니다. 말소리만 이어집니다. 통화를 마치신 뒤 다시 요청해 주십시오.")
        }
    }

    private fun kameraDoem(n: Int) {
        kameraSangtae = if (kameraDwi) "뒤쪽 카메라 영상이 가고 있습니다." else "뒤쪽 카메라가 켜지지 않아 앞쪽 카메라 영상이 가고 있습니다."
        Girok.namgi("gingeup_kamera", mapOf("dan" to "jang_doem", "dwi" to kameraDwi, "jang" to n, "chasu" to kameraChasu))
        val mal = if (kameraDwi) "카메라가 켜졌습니다. 뒤쪽 카메라로 비추고 있습니다." else "뒤쪽 카메라가 켜지지 않아 앞쪽 카메라로 비추고 있습니다."
        kameraAllimNeoki(mal)
        jisokSijak()   // 2.516.19
    }

    private fun kameraMotham(mal: String) {
        kameraSangtae = mal
        kameraAllimNeoki(mal)
    }

    /** 통화 중이면 톡백으로 한 번 알리고 통화 화면 글을 바꿈, 아직 잇는 중이면 연결 알림에 함께 */
    private fun kameraAllimNeoki(mal: String) {
        if (sangtae == GinGeupSangtae.TONGHWA) {
            geulBakkum("통화 중입니다. $kameraSangtae")
            if (!kameraAllimHam) {
                kameraAllimHam = true
                Sori.tokbaek?.invoke(mal)
            }
        } else {
            kameraJunbiMal = mal
        }
    }

    /** 통화가 이어진 뒤 실제로 나간 영상 장 수·크기를 기록에 남김(받는 쪽 자봉 앱도 받은 장 수를 남김) */
    private fun tonggyeNamgi(ttae: String) {
        val p = pc ?: return
        val kj = kameraJang.get()
        try {
            p.getStats(RTCStatsCollectorCallback { r ->
                val o = mutableMapOf<String, Any?>("ttae" to ttae, "kamera_jang" to kj)
                for (st in r.statsMap.values) {
                    if (st.type != "outbound-rtp" || st.members["kind"] != "video") continue
                    st.members["framesEncoded"]?.let { o["bonaen_jang"] = it.toString() }
                    st.members["framesSent"]?.let { o["bonaen_jang2"] = it.toString() }
                    st.members["bytesSent"]?.let { o["bonaen_baiteu"] = it.toString() }
                    st.members["frameWidth"]?.let { o["garo"] = it.toString() }
                }
                main.post { Girok.namgi("gingeup_yeongsang", o) }
            })
        } catch (x: Throwable) {}
    }

    private fun offerBonaegi(iceRestart: Boolean) {
        val p = pc ?: return
        val m = MediaConstraints()
        m.mandatory.add(MediaConstraints.KeyValuePair("OfferToReceiveAudio", "true"))
        m.mandatory.add(MediaConstraints.KeyValuePair("OfferToReceiveVideo", "false"))
        if (iceRestart) m.mandatory.add(MediaConstraints.KeyValuePair("IceRestart", "true"))
        p.createOffer(object : SdpPyeon() {
            override fun onCreateSuccess(sdp: SessionDescription?) {
                if (sdp == null) return
                main.post {
                    if (pc !== p) return@post
                    p.setLocalDescription(object : SdpPyeon() {
                        override fun onSetSuccess() {
                            main.post { if (pc === p) sigPut(JSONObject().put("t", "offer").put("sdp", sdp.description)) }
                        }
                    }, sdp)
                }
            }
        }, m)
    }

    /** 신호 보내기 — rel.php sig_put, 받는 분(helper)께. 본문은 JSON 그대로 */
    private fun sigPut(m: JSONObject) {
        val r = room
        if (r.isEmpty()) return
        val body = m.toString()
        sinhoIl.execute {
            try {
                val c = URL(Tongsin.juso(REL, mapOf("a" to "sig_put", "room" to r, "to" to "helper"))).openConnection() as HttpURLConnection
                c.requestMethod = "POST"
                c.doOutput = true
                c.useCaches = false
                c.connectTimeout = 10000
                c.readTimeout = 10000
                c.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
                c.responseCode
                c.disconnect()
            } catch (e: Exception) {}
        }
    }

    /** 신호 받기 — 1초마다 rel.php sig_get(나에게 온 것, n 번째 다음부터) */
    private fun sigPoll() {
        if (pc == null || sigMutneun || room.isEmpty()) return
        sigMutneun = true
        val r = room
        val n = sigN
        il.execute {
            val t = getText(REL, mapOf("a" to "sig_get", "room" to r, "to" to "caller", "n" to n.toString()))
            main.post {
                sigMutneun = false
                if (t == null || r != room) return@post
                val j = try { JSONObject(t) } catch (e: Exception) { return@post }
                if (!j.optBoolean("ok", false)) return@post
                Jeomjido.su(j, "cur")?.let { sigN = maxOf(sigN, it.toInt()) }
                val l = j.optJSONArray("list") ?: JSONArray()
                for (i in 0 until l.length()) {
                    val m = l.optJSONObject(i)?.optJSONObject("msg") ?: continue
                    sinhoBatda(m)
                    if (pc == null) break   // 끊었다는 신호를 받았으면 그만
                }
            }
        }
    }

    private fun sinhoBatda(m: JSONObject) {
        val p = pc ?: return
        when (m.optString("t", "")) {
            "answer" -> {
                val sdp = m.optString("sdp", "")
                if (sdp.isEmpty()) return
                p.setRemoteDescription(SdpPyeon(), SessionDescription(SessionDescription.Type.ANSWER, sdp))
            }
            "ice" -> {
                val c = m.optJSONObject("c") ?: return
                val cand = c.optString("candidate", "")
                if (cand.isEmpty()) return
                val idx = (Jeomjido.su(c, "sdpMLineIndex") ?: 0.0).toInt()
                val mid = if (c.isNull("sdpMid")) "" else c.optString("sdpMid", "")
                p.addIceCandidate(IceCandidate(mid, idx, cand))
            }
            "bye" -> {
                // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 받는 분이 끊으셨으면 방도 닫음(a=hangup) — 10분 동안 방이 남아 있던 일(아이폰과 같음)
                hangup()
                kkeut("도와주시던 분이 끊었습니다.")
            }
        }
    }

    private fun iuGeotda() {
        if (sangtae == GinGeupSangtae.TONGHWA) return
        geul = if (kameraSangtae.isEmpty()) "통화 중입니다." else "통화 중입니다. $kameraSangtae"
        bakkum(GinGeupSangtae.TONGHWA)
        jindongGilge(false)
        // 통화 중에는 길눈 말소리를 내지 않으므로 톡백으로 한 번만
        // 2.72.0 (261024-A60) 카메라 형편을 연결 알림에 함께(카메라가 아직이면 켜지는 대로 따로 한 번)
        var yeonMal = "연결되었습니다. 말씀하십시오."
        if (kameraJunbiMal.isNotEmpty()) {
            yeonMal = "연결되었습니다. $kameraJunbiMal 말씀하십시오."
            kameraJunbiMal = ""
            kameraAllimHam = true
        }
        Sori.tokbaek?.invoke(yeonMal)
        main.postDelayed({ tonggyeNamgi("8cho") }, 8000)
        main.postDelayed({ tonggyeNamgi("30cho") }, 30000)
        // 이어폰이 없으면 스피커로 — 귀에 대지 않아도 들리게
        seupikeo()
        Girok.namgi("gingeup_yeongyeol")
    }

    // MARK: 소리 자리 — 통화 모드, 이어폰이 없으면 스피커

    private val am: AudioManager? get() = ctx?.getSystemService(Context.AUDIO_SERVICE) as? AudioManager

    private fun sorijariKyeogi() {
        val a = am ?: return
        try {
            a.mode = AudioManager.MODE_IN_COMMUNICATION
            sorijariBakkum = true
        } catch (e: Exception) {}
    }

    private fun iyeoponItda(a: AudioManager): Boolean {
        val l = a.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        return l.any {
            it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET || it.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO || it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                it.type == AudioDeviceInfo.TYPE_USB_HEADSET || (Build.VERSION.SDK_INT >= 31 && it.type == AudioDeviceInfo.TYPE_BLE_HEADSET)
        }
    }

    @Suppress("DEPRECATION")
    private fun seupikeo() {
        val a = am ?: return
        try {
            if (iyeoponItda(a)) return
            if (Build.VERSION.SDK_INT >= 31) {
                val sp = a.availableCommunicationDevices.firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
                if (sp != null) a.setCommunicationDevice(sp)
            } else {
                a.isSpeakerphoneOn = true
            }
        } catch (e: Exception) {}
    }

    @Suppress("DEPRECATION")
    private fun sorijariDoedollim() {
        if (!sorijariBakkum) return
        sorijariBakkum = false
        val a = am ?: return
        try {
            if (Build.VERSION.SDK_INT >= 31) a.clearCommunicationDevice() else a.isSpeakerphoneOn = false
            a.mode = AudioManager.MODE_NORMAL
        } catch (e: Exception) {}
    }

    /** 진동 — 연결되면 짧게 두 번, 통화 중 경고는 길게(아이폰 Jindong 과 같음) */
    @Suppress("DEPRECATION")
    fun jindongGilge(gilge: Boolean) {
        val c = ctx ?: return
        try {
            val v: android.os.Vibrator? = if (Build.VERSION.SDK_INT >= 31)
                (c.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? android.os.VibratorManager)?.defaultVibrator
            else c.getSystemService(Context.VIBRATOR_SERVICE) as? android.os.Vibrator
            val gil = if (gilge) longArrayOf(0, 700) else longArrayOf(0, 80, 100, 80)
            if (Build.VERSION.SDK_INT >= 26) v?.vibrate(android.os.VibrationEffect.createWaveform(gil, -1)) else v?.vibrate(gil, -1)
        } catch (e: Exception) {}
    }

    // MARK: 통화 지킴이 — WebRTC 알림은 다른 줄에서 오므로 화면 줄로 넘겨서

    private class Jikkim : PeerConnection.Observer {
        override fun onSignalingChange(s: PeerConnection.SignalingState?) {}
        override fun onIceConnectionReceivingChange(b: Boolean) {}
        override fun onIceGatheringChange(s: PeerConnection.IceGatheringState?) {}
        override fun onIceCandidatesRemoved(c: Array<out IceCandidate>?) {}
        override fun onAddStream(s: MediaStream?) {}
        override fun onRemoveStream(s: MediaStream?) {}
        override fun onDataChannel(d: DataChannel?) {}
        override fun onRenegotiationNeeded() {}

        override fun onIceCandidate(c: IceCandidate?) {
            if (c == null) return
            val o = JSONObject().put("candidate", c.sdp).put("sdpMid", c.sdpMid ?: "0").put("sdpMLineIndex", c.sdpMLineIndex)
            GinGeup.main.post { GinGeup.iceBonaegi(o) }
        }

        override fun onIceConnectionChange(s: PeerConnection.IceConnectionState?) {
            GinGeup.main.post { GinGeup.iceSangtae(s) }
        }
    }

    private fun iceBonaegi(o: JSONObject) {
        if (pc != null) sigPut(JSONObject().put("t", "ice").put("c", o))
    }

    private fun iceSangtae(s: PeerConnection.IceConnectionState?) {
        if (pc == null) return
        when (s) {
            PeerConnection.IceConnectionState.CONNECTED, PeerConnection.IceConnectionState.COMPLETED -> iuGeotda()
            PeerConnection.IceConnectionState.FAILED -> {
                if (!dasiHan) {
                    dasiHan = true
                    geulBakkum("연결이 막혀 한 번 더 연결하는 중입니다.")
                    offerBonaegi(true)
                } else {
                    hangup()
                    kkeut("연결하지 못했습니다. 다시 요청해 주십시오.")
                }
            }
            PeerConnection.IceConnectionState.DISCONNECTED -> geulBakkum("연결이 잠시 끊겼습니다. 다시 연결하는 중입니다.")
            else -> {}
        }
    }

    /** 제안·답 알림의 빈 틀 — 필요한 것만 덮어씀 */
    private open class SdpPyeon : SdpObserver {
        override fun onCreateSuccess(sdp: SessionDescription?) {}
        override fun onSetSuccess() {}
        override fun onCreateFailure(e: String?) { Girok.namgi("gingeup_oryu", mapOf("dan" to "sdp_create", "e" to (e ?: ""))) }
        override fun onSetFailure(e: String?) { Girok.namgi("gingeup_oryu", mapOf("dan" to "sdp_set", "e" to (e ?: ""))) }
    }

    // MARK: 나스 — 일하는 줄에서만 부름(기다리며 받음). 200 이면 본문, 아니면 null

    @Volatile private var majimakKod = 0
    fun getText(pail: String, q: Map<String, String>): String? = try {
        val c = URL(Tongsin.juso(pail, q)).openConnection() as HttpURLConnection
        c.useCaches = false
        c.connectTimeout = 10000
        c.readTimeout = 10000
        majimakKod = c.responseCode
        val t = if (c.responseCode == 200) c.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() } else null
        c.disconnect()
        t
    } catch (e: Exception) { null }
}

/** 가족·지인 한 분 */
/** 2.506.0 (261218, 이사장님 승인 12-18 11시 37분, 아이폰과 같음) 받는 분이 전화번호 뒷자리 4개로 청한 것 — 길손님이 「예」 하셔야 연결됨 */
data class JiinCheong(val r: String, val name: String)

data class JiinSaram(val id: String, val name: String, val k: String, val state: String, val cheong: List<JiinCheong> = emptyList(), val yeollim: Boolean = false) {
    val badeum: Boolean get() = state == "받음"
}

/** 가족·지인 명단 — 나스 /eyec/jiin.php(웹·아이폰 길눈과 같은 명부). 서버에는 이름과 열쇠만, 전화번호는 폰 안에만 */
object Jiin {
    private const val PHP = "/eyec/jiin.php"
    private val main = Handler(Looper.getMainLooper())
    private val il = Executors.newSingleThreadExecutor()
    private var d: SharedPreferences? = null

    var mokrok: List<JiinSaram> = emptyList()
        private set
    var bulreoom = false
        private set

    fun sijak(c: Context) {
        if (d == null) d = c.applicationContext.getSharedPreferences("gilnun_jiin", Context.MODE_PRIVATE)
    }

    /** 주인 열쇠 — 한 번 만들면 바뀌지 않음(아이폰 Yeolsoe.juin 과 같은 꼴, 스물두 자) */
    val owner: String
        get() {
            val p = d ?: return ""
            val v = p.getString("juin", null)
            if (v != null && v.length >= 16) return v
            val ja = "abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789"
            val n = (0 until 22).map { ja.random() }.joinToString("")
            p.edit().putString("juin", n).apply()
            return n
        }

    /** 받는 분께 보낼 초대 주소 — 한 번 열어 "받겠습니다"를 누르시면 끝 */
    fun chodaeJuso(k: String): String = "https://lvd.ada.or.kr/eyec/badgi.html?k=" + java.net.URLEncoder.encode(k, "UTF-8")

    fun chodaeGeul(s: JiinSaram): String =
        "${s.name}님, 제가 앞이 보이지 않을 때 도움을 청하면 이 주소로 알려 드립니다. 한 번만 열어서 받겠습니다를 눌러 주십시오. " + chodaeJuso(s.k)

    /** 2.11.0 이음 번호(30분) — (번호, 못 받은 까닭). 2.50.0 (261016-A38, 이사장님 승인 2026-10-16 「1」) 세 자리 */
    fun ieumBeonho(kkeut: (String?, String) -> Unit) {
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 열 분이 차 있으면 번호를 청하지 않음
        if (bulreoom && mokrok.size >= HANDO_SU) { main.post { kkeut(null, gadeukMal) }; return }
        val ow = owner
        val nm = GinGeup.naIrum.ifEmpty { "길눈 이용자" }
        il.execute {
            val t = GinGeup.getText(PHP, mapOf("a" to "ieum_man", "owner" to ow, "who" to nm))
            val o = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post {
                if (o == null) { kkeut(null, "연결 번호를 받지 못했습니다. 통신이 끊겼을 수 있습니다."); return@post }
                val b = o.optString("beonho", "")
                if (!o.optBoolean("ok", false) || b.length != 3) {
                    // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 나스가 열 분이 찼다고 하면 같은 말로
                    val e = o.optString("error", "")
                    if (e.contains("10") || e.contains("열 분") || e.contains("가득") || e.contains("찼")) { kkeut(null, gadeukMal); return@post }
                    kkeut(null, e.ifEmpty { "연결 번호를 받지 못했습니다." })
                    return@post
                }
                Girok.namgi("jiin_ieum_man")
                kkeut(b, "")
            }
        }
    }

    /** 명단 받기 — 결과(받았는가)는 화면 줄에서 */
    fun bureogi(kkeut: ((Boolean) -> Unit)? = null) {
        val ow = owner
        il.execute {
            val t = GinGeup.getText(PHP, mapOf("a" to "list", "owner" to ow))
            val o = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            var l: List<JiinSaram>? = null
            if (o != null && o.optBoolean("ok", false)) {
                val a = o.optJSONArray("jiin") ?: JSONArray()
                l = (0 until a.length()).mapNotNull { i ->
                    val x = a.optJSONObject(i) ?: return@mapNotNull null
                    JiinSaram(x.optString("id", ""), x.optString("name", ""), x.optString("k", ""), x.optString("state", "기다리는 중"),
                        x.optJSONArray("cheong")?.let { c -> (0 until c.length()).mapNotNull { n -> c.optJSONObject(n)?.let { JiinCheong(it.optString("r", ""), it.optString("name", "")) } } } ?: emptyList(),
                        x.optBoolean("yeollim", false))
                }
            }
            main.post {
                if (l != null) { mokrok = l; bulreoom = true }
                kkeut?.invoke(l != null)
            }
        }
    }

    // MARK: 2.506.0 (261218, 이사장님 승인 12-18 11시 37분, 아이폰과 같음) 전화번호 뒷자리 4개로 등록 — 길손님이 이름과 전화번호를 적고, 받는 분이 자기 뒷자리를 넣으면, 길손님이 「예」로 마침

    /** 전화번호의 뒷자리 4개(전화번호 나머지는 폰 밖으로 나가지 않음) */
    fun dwiNet(tel: String): String {
        val n = tel.filter { it in '0'..'9' }
        return if (n.length >= 8) n.takeLast(4) else ""
    }
    fun ttuim(s: String): String = s.toList().joinToString(" ")
    private val naMal: String get() = GinGeup.naIrum.ifEmpty { "길눈 이용자" }

    /** 등록 기다림을 사흘 더 열어 둠 — 폰을 바꾸신 분도 이것으로 다시 */
    fun dwiYeolgi(s: JiinSaram, kkeut: ((Boolean) -> Unit)? = null) {
        val dw = dwiNet(tel(s.id))
        if (dw.isEmpty()) { kkeut?.let { main.post { it(false) } }; return }
        val ow = owner
        val nm = naMal
        il.execute {
            val t = GinGeup.getText(PHP, mapOf("a" to "dwi", "owner" to ow, "id" to s.id, "dwi" to dw, "who" to nm))
            val ok = try { t != null && JSONObject(t).optBoolean("ok", false) } catch (e: Exception) { false }
            main.post { if (ok) gidarimKyeogi(); kkeut?.invoke(ok) }
        }
    }

    /** 길손님의 「예」·「아니요」 — 못 했으면 까닭 */
    fun heorak(s: JiinSaram, c: JiinCheong, ye: Boolean, kkeut: (String?) -> Unit) {
        val ow = owner
        il.execute {
            val t = GinGeup.getText(PHP, mapOf("a" to "heorak", "owner" to ow, "id" to s.id, "r" to c.r, "ye" to (if (ye) "1" else "0")))
            val o = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post {
                bureogi {
                    if (o == null) kkeut("통신이 닿지 않았습니다. 잠시 뒤 다시 눌러 주십시오.")
                    else if (!o.optBoolean("ok", false)) kkeut(o.optString("error", "").ifEmpty { "마치지 못했습니다. 다시 눌러 주십시오." })
                    else { Girok.namgi("jiin_heorak", mapOf("ye" to (if (ye) 1 else 0))); kkeut(null) }
                }
            }
        }
    }

    private var salpineun = false
    private val allinCheong = HashSet<String>()

    /** 앱을 켤 때 — 기다리는 분이 있으면 30초마다 살펴, 청이 오면 한 번만 말로 알림 */
    fun cheongSalpigi() {
        if (salpineun) return
        salpineun = true
        main.postDelayed(object : Runnable {
            override fun run() {
                main.postDelayed(this, 30_000)
                if (d?.getBoolean("gidarimEopseum", false) != false || !Tongsin.yeongyeol || GinGeup.sangtae != GinGeupSangtae.EOPSEUM) return
                bureogi { ok ->
                    if (!ok) return@bureogi
                    // 전화번호로 등록을 기다리는 분이 없으면 더 묻지 않음(더하실 때 다시 켬)
                    d?.edit()?.putBoolean("gidarimEopseum", mokrok.none { it.yeollim })?.apply()
                    var sae = false
                    for (s in mokrok) for (c in s.cheong) if (allinCheong.add(c.r)) {
                        sae = true
                        Sori.mal("${s.name} 님 전화번호로, ${c.name}라고 적으신 분이 보아드림 서비스 등록을 청하셨습니다. 설정 탭의 가족·지인 명단에서 예를 누르시면 연결됩니다.")
                    }
                    val a = GinGeup.hwalseong?.get()
                    if (sae && a != null && a.wiHwamyeon is JiinMyeongdanHwamyeon) a.dasiGeurigi()
                }
            }
        }, 6000)
    }

    fun gidarimKyeogi() { d?.edit()?.putBoolean("gidarimEopseum", false)?.apply() }

    /** 새 사람 만들기 — (사람, 못 한 까닭) */
    fun mandeulgi(name: String, tel: String, kkeut: (JiinSaram?, String) -> Unit) {
        val ow = owner
        il.execute {
            val t = GinGeup.getText(PHP, mapOf("a" to "man", "owner" to ow, "name" to name, "dwi" to dwiNet(tel), "who" to naMal))
            val o = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post {
                if (o == null) { kkeut(null, "만들지 못했습니다. 통신이 끊겼을 수 있습니다."); return@post }
                val id = o.optString("id", "")
                val k = o.optString("k", "")
                if (!o.optBoolean("ok", false) || id.isEmpty() || k.isEmpty()) {
                    kkeut(null, o.optString("error", "").ifEmpty { "만들지 못했습니다." })
                    return@post
                }
                if (tel.isNotEmpty()) telNoki(id, tel)
                Girok.namgi("jiin_man")
                val s = JiinSaram(id, name, k, "기다리는 중")
                bureogi { kkeut(s, "") }
            }
        }
    }

    fun jiugi(s: JiinSaram, kkeut: (() -> Unit)? = null) {
        val ow = owner
        telNoki(s.id, "")
        byeolNoki(s.id, emptyList())   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 별명도 함께 지움
        il.execute {
            GinGeup.getText(PHP, mapOf("a" to "jiwoo", "owner" to ow, "id" to s.id))
            main.post { bureogi { kkeut?.invoke() } }
        }
    }

    // MARK: 전화번호 — 폰 안에만

    private fun telMokrok(): JSONObject = try { JSONObject(d?.getString("jiinTel", "{}") ?: "{}") } catch (e: Exception) { JSONObject() }

    fun tel(id: String): String = telMokrok().optString(id, "")

    fun telNoki(id: String, t: String) {
        val m = telMokrok()
        val beon = t.filter { "0123456789+".indexOf(it) >= 0 }
        if (beon.isEmpty()) m.remove(id) else m.put(id, beon)
        d?.edit()?.putString("jiinTel", m.toString())?.apply()
    }

    // MARK: 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 열 분까지·별명

    /** 가족·지인은 열 분까지 */
    const val HANDO_SU = 10
    const val gadeukMal = "열 분이 모두 찼습니다. 한 분을 빼셔야 새로 등록됩니다."

    /** 별명 — 폰 안에만(SharedPreferences "jiinByeol" JSON, id → [별명]). 나스에는 보내지 않음 */
    private fun byeolMokrok(): JSONObject = try { JSONObject(d?.getString("jiinByeol", "{}") ?: "{}") } catch (e: Exception) { JSONObject() }

    fun byeol(id: String): List<String> {
        val a = byeolMokrok().optJSONArray(id) ?: return emptyList()
        return (0 until a.length()).map { a.optString(it, "") }.filter { it.isNotEmpty() }
    }

    fun byeolNoki(id: String, l: List<String>) {
        val ll = l.map { it.trim() }.filter { it.isNotEmpty() }
        val m = byeolMokrok()
        if (ll.isEmpty()) m.remove(id) else m.put(id, JSONArray(ll))
        d?.edit()?.putString("jiinByeol", m.toString())?.apply()
    }

    /** 쉼표로 나눈 별명 글 → 별명들 */
    fun byeolPulgi(t: String): List<String> = t.split(',', '，', '、').map { it.trim() }.filter { it.isNotEmpty() }

    /** 목록 줄 이름 — 「이름 (별명: 큰딸, 우리 딸)」 */
    fun julIreum(s: JiinSaram): String {
        val b = byeol(s.id)
        return if (b.isEmpty()) s.name else "${s.name} (별명: ${b.joinToString(", ")})"
    }

    /** 말로 찾을 때 뒤에 붙은 높임·토씨 떼기(님, 씨, 에게, 한테, 께, 이, 을, 를) */
    fun malDdegi(w: String): String {
        var t = w
        var bakkwim = true
        while (bakkwim) {
            bakkwim = false
            for (k in listOf("에게", "한테", "님", "씨", "께", "이", "을", "를")) {
                if (t.endsWith(k) && t.length > k.length + 1) { t = t.dropLast(k.length); bakkwim = true; break }
            }
        }
        return t
    }

    /** 말로 찾은 한 분 — 맞은 별명(이름으로 맞았으면 null)과 맞은 말 */
    class Matchum(val saram: JiinSaram, val byeol: String?, val mal: String)

    /** 말(t)에서 명단의 이름·별명을 찾음 — 가장 잘 맞는 분들(같은 점수면 여럿).
     *  들어 있으면 먼저, 없으면 자모가 비슷한 말(두 글자 이상 이름, 자모 네 자에 한 자까지 틀려도). 아이폰 Jiin.malChatgi 와 같음 */
    fun malChatgi(t: String): List<Matchum> {
        val z = MalSajeon.ttuk(t)
        if (z.isEmpty()) return emptyList()
        val l = t.split(" ").map { MalSajeon.ttuk(it) }.filter { it.isNotEmpty() }
        val tokens = ArrayList<String>()
        for (i in l.indices) {
            tokens.add(l[i]); tokens.add(malDdegi(l[i]))
            if (i + 1 < l.size) { tokens.add(l[i] + l[i + 1]); tokens.add(malDdegi(l[i] + l[i + 1])) }
        }
        val gyeol = ArrayList<Pair<Matchum, Int>>()
        for (s in mokrok) {
            var choe: Pair<Matchum, Int>? = null
            val ki = listOf<Pair<String, String?>>(s.name to null) + byeol(s.id).map { it to it }
            for ((k, b) in ki) {
                val kz = malDdegi(MalSajeon.ttuk(k))
                if (kz.isEmpty()) continue
                var jeom = 0
                if (z.contains(kz)) {
                    jeom = 1000 + kz.length
                } else if (kz.length >= 2) {
                    val kj = MalSajeon.jamo(kz)
                    val heoyong = maxOf(1, kj.size / 4)
                    for (tk in tokens) {
                        if (Math.abs(tk.length - kz.length) > 1) continue
                        val dd = MalSajeon.geori(MalSajeon.jamo(tk), kj)
                        if (dd <= heoyong) jeom = maxOf(jeom, 500 - dd * 10 + kz.length)
                    }
                }
                if (jeom > 0 && jeom > (choe?.second ?: 0)) choe = Matchum(s, b, k) to jeom
            }
            choe?.let { gyeol.add(it) }
        }
        val top = gyeol.maxOfOrNull { it.second } ?: return emptyList()
        return gyeol.filter { it.second == top }.map { it.first }
    }

    // MARK: 워치 긴급통화가 부를 한 분 — 마지막으로 요청하신 가족·지인

    fun majimakNoki(id: String) { d?.edit()?.putString("majimak", id)?.apply() }

    /** 마지막으로 요청하신 분이 아직 명단에 있으면 그분, 아니면 받겠다고 하신 분이 한 분뿐일 때 그분 */
    fun majimak(): JiinSaram? {
        val id = d?.getString("majimak", "") ?: ""
        mokrok.firstOrNull { it.id == id && id.isNotEmpty() }?.let { return it }
        val b = mokrok.filter { it.badeum }
        return if (b.size == 1) b[0] else null
    }
}
