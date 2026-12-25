// 안드로이드 길눈 — 앞 거리 재기(아이폰 ApGeori.swift 2.515.0 빌드 8 과 같은 말·같은 셈) — 대클, 이사장님 승인 2026-12-24 1시 29분 「그래」
// 아이폰은 사람의 두 눈처럼 뒤쪽 렌즈 두 개(라이다 폰은 라이다)로 잽니다. 안드로이드는 렌즈 둘을 함께 여는 방법이 폰 회사마다 달라,
//   발 앞 계단·턱 알림과 같은 구글 AR 깊이(Depth API — 카메라와 움직임으로 깊이를 잼, 비행시간 센서가 있는 폰은 그것으로)를 씁니다.
// 정면 가운데(가로·세로 가운데 3분의 1)에서 가장 가까운 것(아래 10번째 백분위)까지의 거리를 보폭으로 바꿔 「앞 세 걸음」, 가까울수록 확신음.
// 믿을 만한 칸이 4분의 1이 안 되면 짐작하지 않고 「지금은 거리를 잴 수 없습니다」. 사람 이름 붙이기는 아직 아이폰만(구글 AR 장에서 사람 찾기는 다음 판).
// 폰 안에서만 재며 사진과 깊이 자료는 담지도 보내지도 않음. 정확도 확인용으로 잰 거리 숫자만 기록.
package kr.or.ada.app.gilnun

import android.content.Context
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLContext
import android.opengl.EGLDisplay
import android.opengl.EGLSurface
import android.opengl.GLES11Ext
import android.opengl.GLES20
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.view.View
import com.google.ar.core.ArCoreApk
import com.google.ar.core.Config
import com.google.ar.core.Session
import com.google.ar.core.TrackingState
import com.google.ar.core.exceptions.NotYetAvailableException
import java.nio.ByteOrder
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

object ApGeori : KameraNunBupum {
    override val ireum = "앞 거리 재기"
    @Volatile override var kyeojim = false
        private set
    var sangtae = ""
        private set
    var byeonhwa: (() -> Unit)? = null

    private val main = Handler(Looper.getMainLooper())
    private var sedae = 0
    @Volatile private var glH: Handler? = null
    private var gl: HandlerThread? = null
    private var session: Session? = null
    private var eglD: EGLDisplay? = null
    private var eglC: EGLContext? = null
    private var eglS: EGLSurface? = null
    private var tex = 0
    private var boT = 0L
    private val choegeun = ArrayList<Double>()
    // 화면 줄에서만
    private var malGeoreum = -1
    private var malT = 0L
    private var motJaemT = 0L
    private var motJaemJung = false
    private var saeT = 0L
    private var girokT = 0L
    private var ttakGan = 0L
    private val ttak = object : Runnable {
        override fun run() {
            if (!kyeojim || ttakGan <= 0) return
            Eum.naegi(EumJong.HWAKSIN)
            main.postDelayed(this, ttakGan)
        }
    }
    private val sigye = object : Runnable {
        override fun run() {
            if (!kyeojim) return
            if (System.currentTimeMillis() - saeT > 1200000) {
                kkeugi(false)
                Sori.mal("20분이 지나 앞 거리 재기를 껐습니다. 다시 쓰시려면 다시 켜 주십시오.")
                return
            }
            main.postDelayed(this, 5000)
        }
    }

    init { Kamera.deungrok(this) }

    fun kyeogi(a: GilnunActivity? = null) {
        val t = a ?: Kamera.hwalseongEotgi() ?: return
        if (kyeojim) return
        if (!GineungPan.doena("apgeori")) return
        val av = try { ArCoreApk.getInstance().checkAvailability(t) } catch (e: Exception) { null }
        if (av == null || av.isUnsupported) {
            Sori.mal("이 폰은 구글 AR 깊이 재기를 지원하지 않아 앞 거리 재기를 쓸 수 없습니다.")
            Girok.namgi("apgeori", mapOf("motham" to "arcore"))
            return
        }
        if (av.isTransient || av.isUnknown) { Sori.mal("이 폰이 구글 AR 을 쓸 수 있는지 살피는 중입니다. 잠시 뒤 다시 눌러 주십시오."); return }
        if (av != ArCoreApk.Availability.SUPPORTED_INSTALLED) {
            try {
                if (ArCoreApk.getInstance().requestInstall(t, true) == ArCoreApk.InstallStatus.INSTALL_REQUESTED) {
                    Sori.mal("구글 플레이 AR 서비스를 깔아야 합니다. 설치 화면을 엽니다. 다 깔고 돌아오시면 다시 눌러 주십시오.")
                    return
                }
            } catch (e: Exception) {
                Girok.namgi("apgeori_oryu", mapOf("dan" to "install", "e" to (e.message ?: "")))
                Sori.mal("구글 플레이 AR 서비스를 깔지 못해 앞 거리 재기를 켜지 못했습니다.")
                return
            }
        }
        Kamera.heorak(t, this, "앞 거리 재기를") { sijak(t) }
    }

    private fun sijak(t: GilnunActivity) {
        if (kyeojim) return
        if (GinGeup.sangtae != GinGeupSangtae.EOPSEUM) { Sori.mal("보아드림 통화 중에는 카메라 눈을 쓸 수 없습니다."); return }
        Kamera.chajiHagi(this)
        val ctx = t.applicationContext
        sedae += 1
        val my = sedae
        kyeojim = true
        malGeoreum = -1; malT = 0L; motJaemJung = false
        saeT = System.currentTimeMillis()
        sangtae = "앞을 재는 중입니다."
        Kamera.hwamyeonKeojiAnke(true)
        val th = HandlerThread("gilnun-apgeori")
        th.start()
        gl = th
        val h = Handler(th.looper)
        glH = h
        h.post {
            val oryu = glJunbi(ctx)
            main.post {
                if (my != sedae) return@post
                if (oryu != null) { kkeugi(false); Sori.mal(oryu); return@post }
                Sori.mal("앞 거리 재기를 시작합니다. 구글 AR 깊이로 잽니다. 폰을 가슴 앞에 세워 들고 가실 쪽을 향해 주십시오. 처음 몇 초는 폰이 조금 움직여야 자리를 잡습니다. 가까울수록 소리가 빨라집니다.")
                Girok.namgi("apgeori", mapOf("kyeogi" to true, "nun" to "arcore"))
                byeonhwa?.invoke()
            }
            if (oryu == null) h.post(jangRun)
        }
        main.removeCallbacks(sigye)
        main.postDelayed(sigye, 5000)
    }

    override fun kkeugi(malHagi: Boolean) {
        main.removeCallbacks(sigye)
        ttakMeomchum()
        if (!kyeojim) return
        kyeojim = false
        sedae += 1
        sangtae = ""
        val h = glH
        val th = gl
        glH = null
        gl = null
        h?.post {
            try { session?.pause() } catch (e: Exception) {}
            try { session?.close() } catch (e: Exception) {}
            session = null
            glChiugi()
            th?.quitSafely()
        }
        Kamera.noaJugi(this)
        Girok.namgi("apgeori", mapOf("kkeugi" to true, "cho" to ((System.currentTimeMillis() - saeT) / 1000)))
        if (malHagi) Sori.mal("앞 거리 재기를 멈췄습니다.", MalGeup.JEONGBO)
        byeonhwa?.invoke()
    }

    fun jigeumMal() {
        Sori.mal(if (kyeojim) (if (sangtae.isEmpty()) "앞을 재는 중입니다." else sangtae) else "앞 거리 재기가 꺼져 있습니다.")
    }

    private fun glJunbi(ctx: Context): String? {
        try {
            val d = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
            val ver = IntArray(2)
            if (d == EGL14.EGL_NO_DISPLAY || !EGL14.eglInitialize(d, ver, 0, ver, 1)) return "카메라를 열지 못했습니다."
            eglD = d
            val attr = intArrayOf(
                EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT,
                EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT,
                EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8, EGL14.EGL_BLUE_SIZE, 8,
                EGL14.EGL_NONE
            )
            val cfgs = arrayOfNulls<EGLConfig>(1)
            val n = IntArray(1)
            if (!EGL14.eglChooseConfig(d, attr, 0, cfgs, 0, 1, n, 0) || n[0] < 1) { glChiugi(); return "카메라를 열지 못했습니다." }
            val cfg = cfgs[0]
            val c = EGL14.eglCreateContext(d, cfg, EGL14.EGL_NO_CONTEXT, intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE), 0)
            if (c == null || c == EGL14.EGL_NO_CONTEXT) { glChiugi(); return "카메라를 열지 못했습니다." }
            eglC = c
            val s = EGL14.eglCreatePbufferSurface(d, cfg, intArrayOf(EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE), 0)
            if (s == null || s == EGL14.EGL_NO_SURFACE) { glChiugi(); return "카메라를 열지 못했습니다." }
            eglS = s
            if (!EGL14.eglMakeCurrent(d, s, s, c)) { glChiugi(); return "카메라를 열지 못했습니다." }
            val tx = IntArray(1)
            GLES20.glGenTextures(1, tx, 0)
            tex = tx[0]
            GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, tex)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)

            val se = Session(ctx)
            if (!se.isDepthModeSupported(Config.DepthMode.AUTOMATIC)) {
                se.close()
                glChiugi()
                return "이 폰은 깊이를 잴 수 없어 앞 거리 재기를 쓸 수 없습니다."
            }
            val cf = Config(se)
            cf.setDepthMode(Config.DepthMode.AUTOMATIC)
            cf.setUpdateMode(Config.UpdateMode.LATEST_CAMERA_IMAGE)
            cf.setFocusMode(Config.FocusMode.AUTO)
            se.configure(cf)
            se.setCameraTextureName(tex)
            se.resume()
            session = se
            boT = 0L
            choegeun.clear()
            return null
        } catch (e: Exception) {
            Girok.namgi("apgeori_oryu", mapOf("dan" to "session", "e" to (e.javaClass.simpleName + " " + (e.message ?: ""))))
            try { session?.close() } catch (e2: Exception) {}
            session = null
            glChiugi()
            return "카메라를 열지 못해 앞 거리 재기를 켜지 못했습니다."
        }
    }

    private fun glChiugi() {
        try {
            val d = eglD
            if (d != null) {
                if (tex != 0) { GLES20.glDeleteTextures(1, intArrayOf(tex), 0); tex = 0 }
                EGL14.eglMakeCurrent(d, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT)
                eglS?.let { EGL14.eglDestroySurface(d, it) }
                eglC?.let { EGL14.eglDestroyContext(d, it) }
                EGL14.eglTerminate(d)
            }
        } catch (e: Exception) {}
        eglD = null
        eglC = null
        eglS = null
    }

    private val jangRun = object : Runnable {
        override fun run() {
            val s = session ?: return
            val h = glH ?: return
            try {
                hanJang(s)
            } catch (e: Exception) {
                if (e is com.google.ar.core.exceptions.CameraNotAvailableException || e is com.google.ar.core.exceptions.SessionPausedException) {
                    main.post { if (kyeojim) { kkeugi(false); Sori.mal("카메라를 쓰지 못해 앞 거리 재기를 멈췄습니다.") } }
                    return
                }
            }
            h.postDelayed(this, 66)
        }
    }

    private fun hanJang(s: Session) {
        val frame = s.update()
        val now = System.currentTimeMillis()
        if (now - boT < 200) return
        boT = now
        if (frame.camera.trackingState != TrackingState.TRACKING) { main.post { allida(null, 0.0) }; return }
        val img = try { frame.acquireDepthImage16Bits() } catch (e: NotYetAvailableException) { return }
        val r = try { gaundeGakkaum(img) } finally { img.close() }
        var geori: Double? = null
        if (r.first != null && r.second >= 0.25) {
            choegeun.add(r.first!!); if (choegeun.size > 3) choegeun.removeAt(0)
            geori = choegeun.sorted()[choegeun.size / 2]
        } else choegeun.clear()
        val b = r.second
        main.post { allida(geori, b) }
    }

    /** 정면 가운데 3분의 1 칸에서 믿을 만한 깊이의 아래 10번째 백분위(가장 가까운 것)와 믿을 만한 칸의 비율 — 아이폰과 같은 셈 */
    private fun gaundeGakkaum(img: android.media.Image): Pair<Double?, Double> {
        val w = img.width; val h = img.height
        if (w < 8 || h < 8) return null to 0.0
        val pl = img.planes[0]
        val buf = pl.buffer.order(ByteOrder.LITTLE_ENDIAN)
        val rs = pl.rowStride; val ps = pl.pixelStride
        val v = ArrayList<Float>(2000)
        var modu = 0
        var y = h / 3
        while (y < h * 2 / 3) {
            var x = w / 3
            while (x < w * 2 / 3) {
                modu++
                val idx = y * rs + x * ps
                if (idx + 1 < buf.limit()) {
                    val d = (buf.getShort(idx).toInt() and 0xFFFF) / 1000f
                    if (d > 0.15f && d < 8f) v.add(d)
                }
                x += 2
            }
            y += 2
        }
        if (modu == 0) return null to 0.0
        val biyul = v.size.toDouble() / modu
        if (v.size < 20) return null to biyul
        v.sort()
        return v[v.size / 10].toDouble() to biyul
    }

    private fun allida(georiM: Double?, biyul: Double) {
        if (!kyeojim) return
        val now = System.currentTimeMillis()
        val bopok = max(0.4, min(1.0, KameraNun.bopok))
        if (now - girokT >= 2000) {
            girokT = now
            Girok.namgi("apgeori_jaem", mapOf("m" to (georiM?.let { (it * 100).roundToInt() / 100.0 } ?: -1.0), "biyul" to (biyul * 100).roundToInt(), "nun" to "arcore"))
        }
        if (georiM == null) {
            ttakMeomchum()
            sangtae = "지금은 거리를 잴 수 없습니다."
            if (!motJaemJung) { motJaemJung = true; motJaemT = now }
            else if (now - motJaemT > 3000 && malGeoreum != -2) {
                malGeoreum = -2
                Sori.mal("지금은 거리를 잴 수 없습니다. 너무 어둡거나 무늬 없는 벽처럼 맞추기 어려운 곳이거나, 폰이 아직 자리를 잡는 중일 수 있습니다.", MalGeup.JEONGBO)
            }
            return
        }
        motJaemJung = false
        ttakMatchum(georiM)
        val georeum = max(1, (georiM / bopok).roundToInt())
        val mal = if (georiM > 4.0) "앞 4미터 안에는 막힌 것이 없습니다" else "앞 ${KameraNun.georeumSu(georeum)} 걸음"
        sangtae = "$mal. 약 ${String.format("%.1f", georiM)}미터."
        val pyo = if (georiM > 4.0) 99 else georeum
        if (pyo == malGeoreum || now - malT < 1500) return
        malGeoreum = pyo; malT = now
        Sori.mal("$mal.", if (georiM < 1.0) MalGeup.GYEONGGO else MalGeup.ANNAE)
    }

    /** 가까워질수록 빨라지는 확신음 — 1미터 안 0.3초, 2미터 안 0.6초, 3미터 안 1초 */
    private fun ttakMatchum(d: Double) {
        val gan = if (d < 1) 300L else if (d < 2) 600L else if (d < 3) 1000L else 0L
        if (gan == ttakGan) return
        ttakGan = gan
        main.removeCallbacks(ttak)
        if (gan > 0) main.postDelayed(ttak, gan)
    }

    private fun ttakMeomchum() { main.removeCallbacks(ttak); ttakGan = 0 }
}

/** 앞 거리 재기 화면 — 카메라 눈 안(한 가지만 자세히 보기) */
class ApGeoriHwamyeon : KameraHwamyeon("앞 거리 재기") {
    override val bupum: KameraNunBupum get() = ApGeori
    override fun kyeogi(t: GilnunActivity) = ApGeori.kyeogi(t)

    override fun juljul(t: GilnunActivity): View {
        val g = ApGeori
        val kb = t.danchu(kGeul()) { if (g.kyeojim) g.kkeugi(true) else g.kyeogi(t) }
        g.byeonhwa = {
            if (t.wiHwamyeon === this) {
                val n = kGeul()
                if (kb.text.toString() != n) kb.text = n
            }
        }
        t.danchu("지금 거리 듣기") { g.jigeumMal() }
        alaDuSil(t, "화면을 여시면 바로 시작합니다. 폰이 향한 정면 가운데에서 가장 가까운 것까지의 거리를 잽니다. 아이폰은 사람의 두 눈처럼 뒤쪽 렌즈 두 개로 재고, 안드로이드는 구글 AR 깊이로 잽니다. 구글 AR 깊이 재기를 지원하는 폰에서 되며, 구글 플레이 AR 서비스가 없으면 설치 화면을 엽니다. 거리는 설정의 보폭으로 바꿔 앞 세 걸음처럼 말씀드립니다. 3미터 안에 들어오면 확신음이 울리고 가까울수록 빨라지며, 1미터 안이면 경고로 말씀드립니다. 걸음 수가 바뀔 때만 말씀드리고, 4미터 밖은 막힌 것이 없다고만 말씀드립니다. 너무 어둡거나 무늬 없는 벽처럼 맞추기 어려운 곳에서는 짐작하지 않고 지금은 거리를 잴 수 없습니다라고 말씀드립니다. 처음 몇 초는 폰이 조금 움직여야 자리를 잡습니다. 사람인지 알려 드리기는 아직 아이폰에만 있습니다. 흰지팡이를 대신하지 않고 거드는 기능입니다. 말로 하기에서 앞에 얼마나 남았어, 앞 거리 재 줘라고 하셔도 열립니다. 20분이 지나거나 화면을 떠나시면 끕니다. 폰 안에서만 재며, 정확도를 확인하려고 잰 거리 숫자만 기록에 남깁니다.")
        return kb
    }

    private fun kGeul() = if (ApGeori.kyeojim) "멈추기 — 앞 거리를 재는 중" else "다시 재기 — 앞 거리 재기 켜기"
}
