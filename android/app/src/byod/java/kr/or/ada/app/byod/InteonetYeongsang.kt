// LVD 송출 안드로이드 1.23.0 (261231-B42, 새방클, 이사장님 승인 261229 「계획한 대로 모두 수정해」 — 조사 B-5)
// BYOD 방송과 함께 나가는 인터넷 방송에 뒤 카메라 영상을 싣습니다. 아이폰 Byod/InteonetYeongsang.swift 와 같은 잣대.
//   1. 현장(플)으로는 지금처럼 해설 소리만 나갑니다. 이 파일은 현장 방송에 손대지 않습니다.
//   2. 인터넷 쪽: 뒤 카메라 영상(가로, 되도록 640x360, H.264 기본 꼴)과 현장으로 나가는 것과 같은 해설 소리(뮤 → 16비트 → AAC)를
//      2초쯤 조각 mp4(Fmp4)로 묶어 Inteonet 에 넘깁니다. 중계에는 「video/mp4」 방으로 엽니다.
//   3. 마이크는 현장 방송만 씁니다(이 파일은 마이크를 열지 않음 — 들어온 해설 소리를 받아 씀).
//   4. 카메라가 안 되면 실패를 한 번 알리고, Inteonet 이 소리만 보내는 길로 돌아갑니다.
//   5. 무대 영상 녹화가 켜져 있으면 카메라를 빼앗지 않습니다(Inteonet 이 처음부터 소리만으로 엶).
package kr.or.ada.app.byod

import android.content.Context
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.os.Handler
import android.os.HandlerThread
import android.os.SystemClock
import android.util.Range
import android.util.Size
import android.view.Surface

object InteonetYeongsang {
    const val RATE = 16000

    /** 조각 mp4 가 나올 때마다(첫 조각은 머리를 앞에 붙임) */
    @Volatile var jogakBatgi: ((ByteArray) -> Unit)? = null
    /** 영상을 이어 갈 수 없을 때 한 번 — 까닭 말 */
    @Volatile var silpae: ((String) -> Unit)? = null
    /** 화질 — 조각이 밀리면 Inteonet 이 낮춰 새 방으로 다시 엶 */
    @Volatile var bitRate = 700_000

    private var th: HandlerThread? = null
    private var h: Handler? = null
    // 아래는 h 줄기에서만 만짐
    private var dolgo = false
    private var silpaeHam = false
    private var sedae = 0
    private var kamera: CameraDevice? = null
    private var sesyeon: CameraCaptureSession? = null
    private var venc: MediaCodec? = null
    private var aenc: MediaCodec? = null
    private var pyomyeon: Surface? = null
    private var mux: Fmp4? = null
    private var silsigan = false          // 카메라 때가 SystemClock.elapsedRealtimeNanos 인가(아니면 System.nanoTime)
    private var soriDaeumUs = -1L         // 다음 소리 덩이에 붙일 때

    fun heorak(ctx: Context): Boolean = MudaeNokhwa.heorak(ctx)

    private fun hd(): Handler {
        val t = th ?: HandlerThread("byod-inteonet-yeongsang").also { it.start(); th = it }
        return h ?: Handler(t.looper).also { h = it }
    }

    // MARK: 켜고 끄기 — Inteonet 이 부름

    fun kyeogi(ctx: Context) {
        val c = ctx.applicationContext
        hd().post {
            if (dolgo) return@post
            dolgo = true; silpaeHam = false; soriDaeumUs = -1L
            val nae = ++sedae
            if (!heorak(c)) { kkeutnae("카메라 허락이 없어 영상은 보내지 못합니다."); return@post }
            try { yeolgi(c, nae) } catch (e: SecurityException) { kkeutnae("카메라 허락이 없어 영상은 보내지 못합니다.") } catch (e: Exception) { kkeutnae("뒤 카메라를 열지 못했습니다.") }
            Girok.namgi("inteonet_yeongsang", mapOf("mal" to "켬"))
        }
    }

    fun kkeugi() { h?.post { dakgi() } }

    /** 0.1초 뮤 조각 — 현장으로 나가는 것과 같은 소리 */
    fun soriNeoki(mu: ByteArray) {
        if (mu.isEmpty()) return
        val jigeum = if (silsigan) SystemClock.elapsedRealtimeNanos() / 1000 else System.nanoTime() / 1000
        h?.post { soriButigi(mu, jigeum) }
    }

    // MARK: 줄기 안

    private fun kkeutnae(mal: String) {
        if (!dolgo) return
        val han = !silpaeHam
        silpaeHam = true
        dakgi()
        Girok.namgi("inteonet_yeongsang", mapOf("mal" to mal))
        if (han) silpae?.invoke(mal)
    }

    private fun dakgi() {
        dolgo = false; sedae++
        try { sesyeon?.close() } catch (_: Exception) { }
        try { kamera?.close() } catch (_: Exception) { }
        sesyeon = null; kamera = null
        try { venc?.stop() } catch (_: Exception) { }
        try { venc?.release() } catch (_: Exception) { }
        try { aenc?.stop() } catch (_: Exception) { }
        try { aenc?.release() } catch (_: Exception) { }
        venc = null; aenc = null
        try { pyomyeon?.release() } catch (_: Exception) { }
        pyomyeon = null
        mux = null   // 닫을 때 남은 2초는 버림(아이폰과 같음) — 새 방은 머리부터 다시
    }

    private fun dwiKamera(cm: CameraManager): String? = cm.cameraIdList.firstOrNull {
        cm.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_BACK
    }

    /** 16:9 가운데 640x360 이 있으면 그것, 없으면 가로 1280 이하에서 가장 작은 16:9, 그래도 없으면 640x480 쪽 */
    private fun keugiGoreugi(l: Array<Size>?): Size {
        val m = l?.toList() ?: emptyList()
        m.firstOrNull { it.width == 640 && it.height == 360 }?.let { return it }
        m.filter { it.width <= 1280 && it.width * 9 == it.height * 16 && it.width >= 480 }.minByOrNull { it.width }?.let { return it }
        m.filter { it.width <= 1280 && it.width >= 480 }.minByOrNull { it.width }?.let { return it }
        return Size(640, 480)
    }

    private fun yeolgi(c: Context, nae: Int) {
        val cm = c.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val id = dwiKamera(cm) ?: run { kkeutnae("이 기기에서 뒤 카메라를 찾지 못했습니다."); return }
        val ch = cm.getCameraCharacteristics(id)
        silsigan = ch.get(CameraCharacteristics.SENSOR_INFO_TIMESTAMP_SOURCE) == CameraCharacteristics.SENSOR_INFO_TIMESTAMP_SOURCE_REALTIME
        val map = ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
        val s = keugiGoreugi(map?.getOutputSizes(MediaCodec::class.java))
        val fps = (ch.get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES) ?: emptyArray())
            .filter { it.upper in 20..30 }.minByOrNull { kotlin.math.abs(it.upper - 24) * 10 + (it.upper - it.lower) }
        val m = Fmp4(s.width, s.height, RATE)
        mux = m
        // 영상 꾸리개 — 카메라가 바로 그리는 표면
        fun vFmt(kkol: Boolean) = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, s.width, s.height).apply {
            setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
            setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
            setInteger(MediaFormat.KEY_FRAME_RATE, 24)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 2)
            if (kkol) {   // 기본 꼴 — 뒤바뀐 틀(B) 없이, 조각 묶기가 쉬움
                setInteger(MediaFormat.KEY_PROFILE, MediaCodecInfo.CodecProfileLevel.AVCProfileBaseline)
                setInteger(MediaFormat.KEY_LEVEL, MediaCodecInfo.CodecProfileLevel.AVCLevel31)
            }
        }
        val v = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        try { v.configure(vFmt(true), null, null, MediaCodec.CONFIGURE_FLAG_ENCODE) } catch (e: Exception) {
            // 꼴·수준을 못 받는 기기 — 둘을 빼고 기기 기본으로(대개 기본 꼴)
            v.reset(); v.configure(vFmt(false), null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        }
        v.setCallback(object : MediaCodec.Callback() {
            override fun onInputBufferAvailable(codec: MediaCodec, index: Int) { }
            override fun onOutputBufferAvailable(codec: MediaCodec, index: Int, info: MediaCodec.BufferInfo) {
                if (nae != sedae) return
                try {
                    val b = codec.getOutputBuffer(index)
                    if (b != null && info.size > 0 && (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                        val d = ByteArray(info.size); b.position(info.offset); b.get(d)
                        val yeolsoe = (info.flags and MediaCodec.BUFFER_FLAG_KEY_FRAME) != 0
                        m.yeongsangNeoki(d, info.presentationTimeUs, yeolsoe)?.let { jogakBatgi?.invoke(it) }
                    }
                    codec.releaseOutputBuffer(index, false)
                } catch (_: Exception) { }
            }
            override fun onError(codec: MediaCodec, e: MediaCodec.CodecException) { if (nae == sedae) kkeutnae("영상 만들기가 멈췄습니다.") }
            override fun onOutputFormatChanged(codec: MediaCodec, format: MediaFormat) {
                val a = format.getByteBuffer("csd-0"); val b = format.getByteBuffer("csd-1")
                if (a != null) m.yeongsangMeori(ByteArray(a.remaining()).also { a.duplicate().get(it) }, b?.let { x -> ByteArray(x.remaining()).also { x.duplicate().get(it) } })
            }
        }, h)
        val pm = v.createInputSurface()
        v.start()
        venc = v; pyomyeon = pm
        // 소리 꾸리개 — AAC-LC, 1초에 16000, 홑소리, 32kbps
        val af = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, RATE, 1).apply {
            setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            setInteger(MediaFormat.KEY_BIT_RATE, 32000)
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16384)
        }
        val a = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        a.configure(af, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        a.start()
        aenc = a
        // 카메라
        cm.openCamera(id, object : CameraDevice.StateCallback() {
            override fun onOpened(cd: CameraDevice) {
                if (nae != sedae || !dolgo) { try { cd.close() } catch (_: Exception) { }; return }
                kamera = cd
                try {
                    @Suppress("DEPRECATION")
                    cd.createCaptureSession(listOf(pm), object : CameraCaptureSession.StateCallback() {
                        override fun onConfigured(ss: CameraCaptureSession) {
                            if (nae != sedae) { try { ss.close() } catch (_: Exception) { }; return }
                            sesyeon = ss
                            try {
                                val rq = cd.createCaptureRequest(CameraDevice.TEMPLATE_RECORD).apply {
                                    addTarget(pm)
                                    fps?.let { set(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, Range(it.lower, it.upper)) }
                                    set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO)
                                }
                                ss.setRepeatingRequest(rq.build(), null, h)
                            } catch (_: Exception) { kkeutnae("카메라 영상을 받지 못했습니다.") }
                        }
                        override fun onConfigureFailed(ss: CameraCaptureSession) { if (nae == sedae) kkeutnae("카메라 영상을 받지 못했습니다.") }
                    }, h)
                } catch (_: Exception) { kkeutnae("카메라 영상을 받지 못했습니다.") }
            }
            override fun onDisconnected(cd: CameraDevice) {
                try { cd.close() } catch (_: Exception) { }
                if (nae == sedae) { kamera = null; kkeutnae("다른 앱이 카메라를 가져가 영상이 멈췄습니다.") }
            }
            override fun onError(cd: CameraDevice, error: Int) {
                try { cd.close() } catch (_: Exception) { }
                if (nae == sedae) {
                    kamera = null
                    kkeutnae(if (error == CameraDevice.StateCallback.ERROR_CAMERA_IN_USE || error == CameraDevice.StateCallback.ERROR_MAX_CAMERAS_IN_USE)
                        "카메라를 다른 앱이 쓰고 있어 영상은 보내지 못합니다." else "카메라에 탈이 나 영상이 멈췄습니다.")
                }
            }
        }, h)
    }

    /** 해설 소리를 AAC 로 — 받은 때에서 길이를 빼 시작 때로, 0.5초 넘게 어긋나면 다시 맞춤(소리가 끊기지 않게 이어 붙임) */
    private fun soriButigi(mu: ByteArray, badeunUs: Long) {
        val a = aenc ?: return
        val m = mux ?: return
        if (!dolgo) return
        val gilUs = mu.size * 1_000_000L / RATE
        val mat = badeunUs - gilUs
        if (soriDaeumUs < 0 || kotlin.math.abs(mat - soriDaeumUs) > 500_000) soriDaeumUs = mat
        val pcm = MuLaw.pulgi(mu)
        try {
            val ix = a.dequeueInputBuffer(5_000)
            if (ix >= 0) {
                val b = a.getInputBuffer(ix)
                if (b != null) {
                    b.clear()
                    val n = minOf(pcm.size, b.remaining() / 2)
                    for (i in 0 until n) { b.put(pcm[i].toInt().toByte()); b.put((pcm[i].toInt() shr 8).toByte()) }
                    a.queueInputBuffer(ix, 0, n * 2, soriDaeumUs, 0)
                }
            }
            soriDaeumUs += gilUs
            val info = MediaCodec.BufferInfo()
            while (true) {
                val ox = a.dequeueOutputBuffer(info, 0)
                if (ox == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    a.outputFormat.getByteBuffer("csd-0")?.let { x -> m.soriMeori(ByteArray(x.remaining()).also { x.duplicate().get(it) }) }
                    continue
                }
                if (ox < 0) break
                val ob = a.getOutputBuffer(ox)
                if (ob != null && info.size > 0) {
                    val d = ByteArray(info.size); ob.position(info.offset); ob.get(d)
                    if ((info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0) m.soriMeori(d)
                    else m.soriNeoki(d, info.presentationTimeUs)
                }
                a.releaseOutputBuffer(ox, false)
            }
        } catch (_: Exception) { }
    }
}
