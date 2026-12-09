// LVD 송출 안드로이드 — BYOD 방송과 함께 나가는 인터넷 방송에 뒤 카메라 영상 싣기 (1.21.0판, 빌드 261209-B39, 새방클, 이사장님 승인 2026-12-09 「1」)
// 이사장님 말씀(2026-12-09): 아이폰에만 있던 「BYOD 방송 때 인터넷으로 영상도 함께」(아이폰 1.17.0)를 안드로이드에도 — 두 폰에 차이가 없게.
// 아이폰 Byod/InteonetYeongsang.swift 와 같은 일을 합니다.
//   1. 현장(플)으로는 지금처럼 해설 소리만 나갑니다. 이 파일은 현장 방송에 손대지 않습니다.
//   2. 인터넷 쪽: 뒤 카메라 영상(H.264, 640x360 가까운 크기, 1초에 24장)과 현장으로 나가는 것과 같은 해설 소리(뮤 → 16비트 → AAC)를
//      2초 조각 mp4(fMP4, Fmp4.kt)로 만들어 Inteonet 에 넘깁니다. 아이폰과 같은 video/mp4 입니다.
//   3. 마이크는 한 곳(현장 방송)만 씁니다 — 이 파일은 마이크를 열지 않고 방송 소리를 받아 씁니다.
//   4. 안드로이드는 방송 일꾼(앞에서 도는 일꾼)에 카메라 종류를 붙여 두므로 화면을 잠가도 영상이 계속 나갑니다.
//   5. 카메라를 열지 못하거나 끊기면 실패를 한 번 알리고, Inteonet 이 소리만 보내는 길로 돌아갑니다.
//   6. 촬영 방향(ChwalyeongBanghyang)은 방을 열 때의 방향 — 세워 찍으면 mp4 의 돌림 표로 바로 서게 보임.
//   7. 영상이 나가는 동안 첫 화면에 찍히는 모습이 보임(아이폰과 같음, 이사장님 지시 2026-12-09 「4번도 고쳐야지」) —
//      무대 녹화와 같은 판(SurfaceView)을 카메라에 함께 물림. 판을 붙이지 못해도 영상 보내기는 절대 멈추지 않음(판 없이 다시 묶음).
package kr.or.ada.app.byod

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.util.Range
import android.util.Size
import android.view.Surface

@SuppressLint("MissingPermission")
object InteonetYeongsang {
    private const val A_RATE = 16000
    private const val FPS = 24

    /** 조각 mp4 가 나올 때마다(첫 조각은 머리 조각 + 첫 2초) — Inteonet 이 받음(이 실에서 부름) */
    @Volatile var jogakBatgi: ((ByteArray) -> Unit)? = null
    /** 영상을 이어 갈 수 없을 때 한 번 — 까닭 말 */
    @Volatile var silpae: ((String) -> Unit)? = null
    /** 아이폰 1.19.2 와 같은 화질 단계 — 70만 → 35만 → 20만 */
    @Volatile var bitRate = 700_000
    @Volatile var dolgo = false
        private set

    fun heorak(ctx: Context): Boolean = Build.VERSION.SDK_INT < 23 ||
        ctx.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    private var th: HandlerThread? = null
    private var h: Handler? = null
    // 아래는 h 실에서만 만짐
    private var sedae = 0
    private var silpaeHam = false
    private var kamera: CameraDevice? = null
    private var sesyeon: CameraCaptureSession? = null
    private var venc: MediaCodec? = null
    private var aenc: MediaCodec? = null
    private var pyomyeon: Surface? = null
    private var mux: Fmp4? = null
    private var meoriBonaem = false
    private var vPts0 = -1L               // 첫 영상 틀의 때(마이크로초)
    private var aSu = 0L                  // 소리 부호기에 넣은 표본 수(첫 영상 틀부터)
    private var aNaon = 0L                // 소리 부호기에서 나온 AAC 덩이 수
    private val vJul = ArrayList<Fmp4.Pyobon>()
    private val aJul = ArrayList<Fmp4.Pyobon>()
    private var vApPts = -1L; private var vApData: ByteArray? = null; private var vApKey = false
    private val pcmJul = ArrayDeque<ShortArray>()
    // 7. 첫 화면 판
    @Volatile private var bogi: Surface? = null
    private var sseunBogi: Surface? = null
    @Volatile var naganeunJung = false       // 카메라 영상이 부호기로 들어가는 중(첫 화면이 판을 보일지)
        private set
    @Volatile var bogiPyok = 640; private set
    @Volatile var bogiNopi = 360; private set
    @Volatile private var dollimV = 90
    fun bogiSero(): Boolean = dollimV % 180 != 0
    private var fpsV: Range<Int>? = null
    private var afV = false

    fun kyeogi(ctx: Context) {
        val c = ctx.applicationContext
        val t = th ?: HandlerThread("byod-inteonet-yeongsang").also { it.start(); th = it }
        val hh = h ?: Handler(t.looper).also { h = it }
        hh.post {
            if (dolgo) return@post
            dolgo = true; silpaeHam = false
            val nae = ++sedae
            if (!heorak(c)) { kkeutnae("카메라 허락이 없어 영상은 보내지 못합니다."); return@post }
            ChwalyeongBanghyang.kyeogi(c, "inteonet")
            hh.postDelayed({ if (nae == sedae && dolgo) try { yeolgi(c, nae) } catch (e: Exception) { kkeutnae("뒤 카메라를 열지 못했습니다.") } }, 400)   // 기울기를 먼저 잼
            Girok.namgi("inteonet_yeongsang", mapOf("mal" to "켬", "bps" to bitRate))
        }
    }

    fun kkeugi() { h?.post { dakgi() } }

    /** 첫 화면 판이 생기거나 크기가 바뀜 */
    fun bogiBuchigi(s: Surface) { bogi = s; h?.post { jaeguseong(null) } }

    /** 판이 사라지기 직전 — 세션에서 뺄 때까지 잠깐 기다림(사라진 판을 카메라가 쥐고 있지 않게) */
    fun bogiTteoi() {
        bogi = null
        val hh = h ?: return
        val l = java.util.concurrent.CountDownLatch(1)
        hh.post { jaeguseong(l) }
        try { l.await(700, java.util.concurrent.TimeUnit.MILLISECONDS) } catch (_: InterruptedException) { }
    }

    private fun jaeguseong(l: java.util.concurrent.CountDownLatch?) {
        val c = kamera
        if (c == null || sesyeon == null || !dolgo || bogi === sseunBogi) { l?.countDown(); return }
        sesyeonMandeul(c, sedae, l)
    }

    /** 카메라 세션 묶기 — 부호기 판 + (있으면) 첫 화면 판. 판 때문에 안 되면 판을 빼고 다시 */
    @Suppress("DEPRECATION")
    private fun sesyeonMandeul(cd: CameraDevice, nae: Int, l: java.util.concurrent.CountDownLatch? = null) {
        val pm = pyomyeon ?: run { l?.countDown(); return }
        val hh = h ?: run { l?.countDown(); return }
        val b = bogi
        fun bogiPpaegi(m: String) {
            if (b != null) { if (bogi === b) bogi = null; sesyeonMandeul(cd, nae, l) }
            else { l?.countDown(); kkeutnae(m) }
        }
        try {
            try { sesyeon?.close() } catch (_: Exception) { }
            sesyeon = null
            cd.createCaptureSession(if (b != null) listOf(pm, b) else listOf(pm), object : CameraCaptureSession.StateCallback() {
                override fun onConfigured(s: CameraCaptureSession) {
                    if (nae != sedae || !dolgo) { l?.countDown(); try { s.close() } catch (_: Exception) { }; return }
                    sesyeon = s
                    sseunBogi = b
                    try {
                        val rq = cd.createCaptureRequest(CameraDevice.TEMPLATE_RECORD).apply {
                            addTarget(pm)
                            if (b != null) addTarget(b)
                            fpsV?.let { set(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, it) }
                            if (afV) set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO)
                        }
                        s.setRepeatingRequest(rq.build(), null, hh)
                        if (!naganeunJung) { naganeunJung = true; Bang.allyeo() }
                        l?.countDown()
                        if (bogi !== b) jaeguseong(null)   // 묶는 사이에 판이 바뀌었으면
                    } catch (e: Exception) { bogiPpaegi("카메라 영상을 받지 못했습니다.") }
                }
                override fun onConfigureFailed(s: CameraCaptureSession) { if (nae == sedae) bogiPpaegi("카메라 영상을 받지 못했습니다.") else l?.countDown() }
            }, hh)
        } catch (e: Exception) { bogiPpaegi("카메라 영상을 받지 못했습니다.") }
    }

    /** 0.1초 뮤 조각 — 현장으로 나가는 것과 같은 소리(Inteonet 실에서 옴) */
    fun soriNeoki(mu: ByteArray) {
        if (!dolgo || mu.isEmpty()) return
        val p = MuLaw.pulgi(mu)
        h?.post { soriButigi(p) }
    }

    // ───── 실 안 ─────

    private fun kkeutnae(mal: String) {
        if (!dolgo) return
        val han = !silpaeHam
        silpaeHam = true
        dakgi()
        Girok.namgi("inteonet_yeongsang", mapOf("mal" to mal))
        if (han) silpae?.invoke(mal)
    }

    private fun dakgi() {
        if (!dolgo && kamera == null && venc == null) return
        dolgo = false
        sedae++
        try { sesyeon?.close() } catch (_: Exception) { }
        sesyeon = null
        try { kamera?.close() } catch (_: Exception) { }
        kamera = null
        try { venc?.stop() } catch (_: Exception) { }
        try { venc?.release() } catch (_: Exception) { }
        venc = null
        try { aenc?.stop() } catch (_: Exception) { }
        try { aenc?.release() } catch (_: Exception) { }
        aenc = null
        try { pyomyeon?.release() } catch (_: Exception) { }
        pyomyeon = null
        sseunBogi = null
        if (naganeunJung) { naganeunJung = false; Bang.allyeo() }
        mux = null; meoriBonaem = false; vPts0 = -1L; aSu = 0L; aNaon = 0L
        vJul.clear(); aJul.clear(); pcmJul.clear(); vApPts = -1L; vApData = null
        ChwalyeongBanghyang.kkeugi("inteonet")
    }

    private fun yeolgi(ctx: Context, nae: Int) {
        val hh = h ?: return
        val cm = ctx.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val id = cm.cameraIdList.firstOrNull { cm.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_BACK }
            ?: run { kkeutnae("뒤 카메라를 찾지 못했습니다."); return }
        val ch = cm.getCameraCharacteristics(id)
        val map = ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
        val k = keugiGoreugi(map?.getOutputSizes(MediaCodec::class.java))
        val gamji = ch.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
        val dollim = (gamji - ChwalyeongBanghyang.jigeum(ctx) + 360) % 360
        val fps = fpsGoreugi(ch.get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES))
        val af = (ch.get(CameraCharacteristics.CONTROL_AF_AVAILABLE_MODES) ?: IntArray(0)).contains(CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO)
        mux = Fmp4(k.width, k.height, dollim, A_RATE)
        bogiPyok = k.width; bogiNopi = k.height; dollimV = dollim; fpsV = fps; afV = af

        // 영상 부호기 — 카메라가 판(Surface)에 그리면 H.264 로
        val vf = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, k.width, k.height).apply {
            setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
            setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
            setInteger(MediaFormat.KEY_FRAME_RATE, FPS)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 2)
        }
        val v = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        try {
            vf.setInteger(MediaFormat.KEY_PROFILE, MediaCodecInfo.CodecProfileLevel.AVCProfileBaseline)   // 뒤바뀐 틀(B 틀) 없이
            v.configure(vf, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        } catch (e: Exception) {
            vf.removeKey(MediaFormat.KEY_PROFILE)
            v.configure(vf, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        }
        v.setCallback(object : MediaCodec.Callback() {
            override fun onInputBufferAvailable(c: MediaCodec, i: Int) {}
            override fun onOutputBufferAvailable(c: MediaCodec, i: Int, info: MediaCodec.BufferInfo) {
                if (nae != sedae) return
                try {
                    val b = c.getOutputBuffer(i)
                    if (b != null && info.size > 0) {
                        val a = ByteArray(info.size); b.position(info.offset); b.get(a)
                        yeongsangNaom(a, info)
                    }
                    c.releaseOutputBuffer(i, false)
                } catch (_: Exception) { }
            }
            override fun onError(c: MediaCodec, e: MediaCodec.CodecException) { if (nae == sedae) kkeutnae("영상 부호기에 탈이 났습니다.") }
            override fun onOutputFormatChanged(c: MediaCodec, f: MediaFormat) {}
        }, hh)
        val pm = v.createInputSurface()
        v.start()
        venc = v; pyomyeon = pm

        // 소리 부호기 — 방송 소리(16비트)를 AAC 로
        val af2 = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, A_RATE, 1).apply {
            setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            setInteger(MediaFormat.KEY_BIT_RATE, 32000)
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 8192)
        }
        val a = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        a.configure(af2, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        a.start()
        aenc = a

        cm.openCamera(id, object : CameraDevice.StateCallback() {
            override fun onOpened(cd: CameraDevice) {
                if (nae != sedae || !dolgo) { try { cd.close() } catch (_: Exception) { }; return }
                kamera = cd
                sesyeonMandeul(cd, nae)   // 7. 첫 화면 판도 함께
            }
            override fun onDisconnected(cd: CameraDevice) { try { cd.close() } catch (_: Exception) { }; if (nae == sedae) kkeutnae("다른 앱이 카메라를 가져가 영상이 멈췄습니다.") }
            override fun onError(cd: CameraDevice, error: Int) { try { cd.close() } catch (_: Exception) { }; if (nae == sedae) kkeutnae("카메라를 열지 못했습니다.") }
        }, hh)
    }

    /** 영상 부호기에서 나온 것 */
    private fun yeongsangNaom(d: ByteArray, info: MediaCodec.BufferInfo) {
        val m = mux ?: return
        if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) {
            for (n in Fmp4.nalNanugi(d)) {
                if (n.isEmpty()) continue
                when (n[0].toInt() and 0x1F) { 7 -> m.sps = n; 8 -> m.pps = n }
            }
            return
        }
        val nals = Fmp4.nalNanugi(d)
        if (m.sps == null) for (n in nals) if (n.isNotEmpty()) when (n[0].toInt() and 0x1F) { 7 -> m.sps = n; 8 -> m.pps = n }
        val key = info.flags and MediaCodec.BUFFER_FLAG_KEY_FRAME != 0
        if (vPts0 < 0) { if (!key) return; vPts0 = info.presentationTimeUs }   // 첫 열쇠 틀부터
        val pts = info.presentationTimeUs - vPts0
        if (pts < 0) return
        val sam = Fmp4.pyobonMandeul(nals)
        // 앞 틀의 길이는 이번 틀이 와야 앎
        val ap = vApData
        if (ap != null) {
            val dur = (((pts - vApPts) * 90) / 1000).toInt().coerceIn(1, 90000)
            // 열쇠 틀이 오고 2초 가까이 쌓였으면 앞까지를 한 조각으로
            if (key && vJul.isNotEmpty() && pts - (vJul[0].dts * 1000 / 90) >= 1_800_000L) {
                vJul.add(Fmp4.Pyobon(ap, vApPts * 90 / 1000, dur, vApKey))
                jogakNaegi(pts)
            } else vJul.add(Fmp4.Pyobon(ap, vApPts * 90 / 1000, dur, vApKey))
        }
        vApPts = pts; vApData = sam; vApKey = key
        if (vJul.size > 400) { vJul.clear(); aJul.clear() }   // 밀림 막이(10초 넘게 조각을 못 냄)
    }

    /** 조각 하나 내보내기 — 소리는 이 때(kkeutUs) 앞까지 */
    private fun jogakNaegi(kkeutUs: Long) {
        val m = mux ?: return
        if (!m.junbiDoem) { vJul.clear(); return }   // 소리 머리가 아직 — 첫 2초는 버림
        val kkeutA = kkeutUs * A_RATE / 1_000_000L
        val aIs = aJul.takeWhile { it.dts < kkeutA }
        val out = java.io.ByteArrayOutputStream()
        if (!meoriBonaem) { out.write(m.meori()); meoriBonaem = true }
        out.write(m.jogak(ArrayList(vJul), aIs))
        vJul.clear()
        repeat(aIs.size) { aJul.removeAt(0) }
        jogakBatgi?.invoke(out.toByteArray())
    }

    /** 방송 소리를 AAC 부호기에 넣고, 나온 것을 받음(첫 영상 틀이 나온 뒤부터 — 영상과 소리의 0이 맞게) */
    private fun soriButigi(p: ShortArray) {
        val a = aenc ?: return
        if (vPts0 < 0) return
        pcmJul.addLast(p)
        if (pcmJul.size > 50) pcmJul.removeFirst()
        try {
            while (pcmJul.isNotEmpty()) {
                val i = a.dequeueInputBuffer(0)
                if (i < 0) break
                val q = pcmJul.removeFirst()
                val buf = a.getInputBuffer(i) ?: break
                buf.clear(); buf.order(java.nio.ByteOrder.LITTLE_ENDIAN)
                val n = minOf(q.size, buf.capacity() / 2)
                for (k in 0 until n) buf.putShort(q[k])
                a.queueInputBuffer(i, 0, n * 2, aSu * 1_000_000L / A_RATE, 0)
                aSu += n
            }
            val info = MediaCodec.BufferInfo()
            while (true) {
                val o = a.dequeueOutputBuffer(info, 0)
                if (o < 0) break
                val b = a.getOutputBuffer(o)
                if (b != null && info.size > 0) {
                    val d = ByteArray(info.size); b.position(info.offset); b.get(d)
                    if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) mux?.asc = d
                    else { aJul.add(Fmp4.Pyobon(d, aNaon * 1024, 1024, true)); aNaon++ }
                }
                a.releaseOutputBuffer(o, false)
            }
        } catch (_: Exception) { }
    }

    private fun keugiGoreugi(l: Array<Size>?): Size {
        if (l == null || l.isEmpty()) return Size(640, 360)
        l.firstOrNull { it.width == 640 && it.height == 360 }?.let { return it }
        val bi = l.filter { Math.abs(it.width * 9 - it.height * 16) <= it.height && it.width >= 480 && it.width <= 1280 }
        return bi.minByOrNull { it.width } ?: l.filter { it.width in 480..1280 }.minByOrNull { it.width } ?: l.minByOrNull { it.width * it.height } ?: l[0]
    }

    private fun fpsGoreugi(l: Array<Range<Int>>?): Range<Int>? {
        if (l == null || l.isEmpty()) return null
        return l.firstOrNull { it.lower == FPS && it.upper == FPS } ?: l.filter { it.upper in FPS..30 && it.lower >= 15 }.minByOrNull { it.upper }
            ?: l.filter { it.upper in 15..30 }.maxByOrNull { it.upper }
    }
}
