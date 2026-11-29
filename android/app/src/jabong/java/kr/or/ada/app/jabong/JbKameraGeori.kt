// 안드로이드 자봉 2.43.0 (261129-A40, 이사장님 승인 2026-11-29 자봉 3단계) — 카메라로 걸은 거리 재기(구글 AR)
// 미리 재 둔 10미터가 없어도, 폰 카메라와 움직임 센서로 걸은 거리를 재어 보폭을 셈합니다(아이폰 JabongKameraGeori.swift 와 같음).
//   · 구글 AR(ARCore)의 자리 따라가기만 씀 — 깊이·사진은 쓰지 않고, 화면에 카메라를 띄우지 않으며, 아무것도 담거나 보내지 않음
//   · 출발 자리에서 도착 자리까지 땅 위 곧은 거리(위아래 흔들림 뺌)를 잼 — 그래서 곧게 걸어야 함
//   · 자리를 잃은 장이 많으면 믿지 않음(어두운 곳·카메라 가림)
//   · 길눈 TeokAllim(발 앞 계단·턱 알림)의 GL 그림판 준비를 그대로 따름 — 구글 AR 은 그림판 하나가 있어야 장을 내어 줌
package kr.or.ada.app.jabong

import android.app.Activity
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
import com.google.ar.core.ArCoreApk
import com.google.ar.core.Config
import com.google.ar.core.Session
import com.google.ar.core.TrackingState
import kr.or.ada.app.gilnun.Girok
import kotlin.math.sqrt

object JbKameraGeori {
    private val main = Handler(Looper.getMainLooper())
    @Volatile var kyeojim = false; private set
    @Volatile private var glH: Handler? = null
    private var gl: HandlerThread? = null
    private var session: Session? = null
    private var eglD: EGLDisplay? = null
    private var eglC: EGLContext? = null
    private var eglS: EGLSurface? = null
    private var tex = 0
    // GL 줄에서만 씀
    @Volatile private var sijakX = Float.NaN
    @Volatile private var sijakZ = 0f
    @Volatile private var kkeutX = Float.NaN
    @Volatile private var kkeutZ = 0f
    @Volatile private var jangSu = 0
    @Volatile private var ileunSu = 0

    /** 이 폰이 구글 AR 을 쓸 수 있나 — 지원하지 않는 폰에서는 카메라로 재기를 보이지 않음(밖으로 티 내지 않음) */
    fun doenda(c: Context): Boolean = try { ArCoreApk.getInstance().checkAvailability(c).isSupported } catch (e: Exception) { false }

    /** 구글 플레이 AR 서비스가 없거나 낡았으면 설치를 청함 — 깔렸으면 true */
    fun junbi(a: Activity): Boolean = try {
        ArCoreApk.getInstance().requestInstall(a, true) == ArCoreApk.InstallStatus.INSTALLED
    } catch (e: Exception) { Girok.namgi("jb_kamera_geori", mapOf("dan" to "install", "e" to (e.message ?: "").take(60))); false }

    /** 재기 시작 — 끝나면 f(오류 말 또는 null)를 화면 줄에서 부름 */
    fun sijak(c: Context, f: (String?) -> Unit) {
        if (kyeojim) { f(null); return }
        kyeojim = true
        sijakX = Float.NaN; kkeutX = Float.NaN; jangSu = 0; ileunSu = 0
        val th = HandlerThread("jabong-kamera-geori"); th.start(); gl = th
        val h = Handler(th.looper); glH = h
        val ctx = c.applicationContext
        h.post {
            val oryu = glJunbi(ctx)
            main.post { if (oryu != null) { kkeutnaegi(); f(oryu) } else f(null) }
            if (oryu == null) h.post(jangRun)
        }
    }

    /** 재기 끝 — 걸은 곧은 거리(미터)와 믿을 만한지. 못 쟀으면 null */
    fun kkeut(): Pair<Double, Boolean>? {
        val sx = sijakX; val ex = kkeutX
        val su = jangSu; val il = ileunSu
        val sz = sijakZ; val ez = kkeutZ
        kkeutnaegi()
        if (sx.isNaN() || ex.isNaN() || su < 10) return null
        val dx = (ex - sx).toDouble(); val dz = (ez - sz).toDouble()
        val geori = sqrt(dx * dx + dz * dz)
        val mideum = il.toDouble() / (su + il).coerceAtLeast(1) < 0.25
        Girok.namgi("jb_kamera_geori", mapOf("geori" to geori, "jang" to su, "ileum" to il, "mideum" to mideum))
        return Pair(geori, mideum)
    }

    fun kkeutnaegi() {
        if (!kyeojim) return
        kyeojim = false
        val h = glH; val th = gl
        glH = null; gl = null
        h?.post {
            try { session?.pause() } catch (e: Exception) {}
            try { session?.close() } catch (e: Exception) {}
            session = null
            glChiugi()
            th?.quitSafely()
        }
    }

    private val jangRun = object : Runnable {
        override fun run() {
            val s = session ?: return
            val h = glH ?: return
            try {
                val cam = s.update().camera
                if (cam.trackingState == TrackingState.TRACKING) {
                    val p = cam.pose
                    if (sijakX.isNaN()) { sijakX = p.tx(); sijakZ = p.tz() }
                    kkeutX = p.tx(); kkeutZ = p.tz()
                    jangSu += 1
                } else if (!sijakX.isNaN()) ileunSu += 1
            } catch (e: Exception) {
                if (e is com.google.ar.core.exceptions.CameraNotAvailableException || e is com.google.ar.core.exceptions.SessionPausedException) return
            }
            h.postDelayed(this, 100)
        }
    }

    private fun glJunbi(ctx: Context): String? {
        val mot = "카메라로 거리를 재지 못했습니다. 미리 재 둔 곳에서 재 주십시오."
        try {
            val d = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
            val ver = IntArray(2)
            if (d == EGL14.EGL_NO_DISPLAY || !EGL14.eglInitialize(d, ver, 0, ver, 1)) return mot
            eglD = d
            val attr = intArrayOf(EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT, EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT,
                EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8, EGL14.EGL_BLUE_SIZE, 8, EGL14.EGL_NONE)
            val cfgs = arrayOfNulls<EGLConfig>(1); val n = IntArray(1)
            if (!EGL14.eglChooseConfig(d, attr, 0, cfgs, 0, 1, n, 0) || n[0] < 1) { glChiugi(); return mot }
            val cfg = cfgs[0]
            val c = EGL14.eglCreateContext(d, cfg, EGL14.EGL_NO_CONTEXT, intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE), 0)
            if (c == null || c == EGL14.EGL_NO_CONTEXT) { glChiugi(); return mot }
            eglC = c
            val s = EGL14.eglCreatePbufferSurface(d, cfg, intArrayOf(EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE), 0)
            if (s == null || s == EGL14.EGL_NO_SURFACE) { glChiugi(); return mot }
            eglS = s
            if (!EGL14.eglMakeCurrent(d, s, s, c)) { glChiugi(); return mot }
            val tx = IntArray(1)
            GLES20.glGenTextures(1, tx, 0)
            tex = tx[0]
            GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, tex)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
            val se = Session(ctx)
            val cf = Config(se)
            cf.setUpdateMode(Config.UpdateMode.LATEST_CAMERA_IMAGE)
            cf.setFocusMode(Config.FocusMode.AUTO)
            cf.setPlaneFindingMode(Config.PlaneFindingMode.DISABLED)
            se.configure(cf)
            se.setCameraTextureName(tex)
            se.resume()
            session = se
            return null
        } catch (e: Exception) {
            Girok.namgi("jb_kamera_geori", mapOf("dan" to "session", "e" to (e.javaClass.simpleName + " " + (e.message ?: "")).take(80)))
            try { session?.close() } catch (e2: Exception) {}
            session = null
            glChiugi()
            return mot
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
        eglD = null; eglC = null; eglS = null
    }
}
