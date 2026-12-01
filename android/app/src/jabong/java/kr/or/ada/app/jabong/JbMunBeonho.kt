// 안드로이드 자봉 2.45.0 (261130-A42, 이사장님 지시 2026-11-30 「1」 자봉 6단계) — 승강장 문 번호 저절로 읽기
// 아이폰 JabongMunBeonho.swift 와 같음.
//   봉사자가 역 안을 그리며 승강장을 따라 걸을 때, 폰 뒤 카메라가 스크린도어에 붙은 「4-2」 같은 칸-문 번호를 저절로 읽어
//   그 걸음 자리에 「승강장 문 4-2」 표시를 남김. 손을 대거나 서 있는 분께 비켜 달라고 하지 않아도 됨(이사장님 말씀 2026-09-05·11-30).
//   길눈은 이 표시로 계단·엘리베이터에서 몇 걸음이 몇 번 문인지 알아 「세 문 더 가시면 4-2입니다」로 안내(길눈 다음 판).
//   · 사진은 남기지 않고 화면도 띄우지 않음 — 1초에 한 장만 읽음(글자 읽기 부품은 앱 안에 실려 있음, 인터넷 필요 없음)
//   · 칸은 1~10, 문은 1~4 만 받음. 같은 번호를 3초 안에 두 번 읽어야 남김(헛읽기 막기)
// 다음 판(이사장님 결정 2026-12-01 「1」 약수역 시험 뒤) — 지나가기만 하면 읽히게
//   · 문 옆 묵자 표지(문 번호·방면)를 3시나 9시 방향으로 비추며 지나감. 1초에 세 장 넘게, 줄 안 어디서든 「칸-문」, 방면도 읽음
//   · 카메라가 비추는 장면을 화면에 띄움(봉사자가 보고 확신하게), 읽으면 표지 둘레만 잘라 사진을 문 번호 표시에 붙임(얼굴이 크게 담기지 않게)
//   · 역 안은 걷기 시작부터 카메라를 켜 걷는 내내 동영상으로 담음(폰 안에 두었다가 와이파이에서 협회로) — 말하며 걷기로 마이크를 쓰는 동안은 소리 없이
package kr.or.ada.app.jabong

import android.os.Handler
import android.os.Looper
import android.util.Size
import androidx.appcompat.app.AppCompatActivity
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
import java.util.concurrent.Executors
import android.Manifest
import android.annotation.SuppressLint
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Matrix
import android.graphics.Rect
import android.util.Base64
import androidx.camera.core.Preview
import androidx.camera.video.FileOutputOptions
import androidx.camera.video.Quality
import androidx.camera.video.QualitySelector
import androidx.camera.video.FallbackStrategy
import androidx.camera.video.Recorder
import androidx.camera.video.Recording
import androidx.camera.video.VideoCapture
import androidx.camera.video.VideoRecordEvent
import androidx.camera.view.PreviewView
import java.io.ByteArrayOutputStream
import java.io.File
import kr.or.ada.app.gilnun.Girok

object JbMunBeonho {
    private val main = Handler(Looper.getMainLooper())
    private val il = Executors.newSingleThreadExecutor()
    private var provider: ProcessCameraProvider? = null
    private var analysis: ImageAnalysis? = null
    private var preview: Preview? = null
    private var video: VideoCapture<Recorder>? = null
    private var recording: Recording? = null
    private var client: TextRecognizer? = null
    @Volatile private var bunseokJung = false
    @Volatile private var maTtae = 0L
    private var hubo = ""
    private var huboTtae = 0L
    private var namgin = ""
    private var namginTtae = 0L
    var kyeojim = false; private set
    /** 읽어 낸 번호(4-2), 표지 사진(JPEG base64, 없으면 null), 방면(없으면 "") */
    var badeum: ((String, String?, String) -> Unit)? = null
    /** 화면에 띄우는 카메라 장면 — 화면을 다시 그려도 같은 것을 다시 붙임 */
    var hwamyeon: PreviewView? = null; private set
    /** 지금 담는 동영상 파일 */
    var yeongsangPail: File? = null; private set

    /** 한 줄이 통째로 「칸-문」 꼴일 때 — 4-2, 10-3, 4 - 2 */
    private val KKOL = Regex("^\\s*(10|[1-9])\\s*[-–—_]\\s*([1-4])\\s*$")
    /** 줄 안 어디서든 「칸-문」(4-2, 4-2번, 빠른하차 4-2) — 앞뒤에 다른 숫자가 붙으면 받지 않음 */
    private val KKOL2 = Regex("(?<![0-9])(10|[1-9])\\s*[-–—_~]\\s*([1-4])(?![0-9])")
    @Volatile private var bonJang = 0
    @Volatile private var bonTtae = 0L
    @Volatile private var geulTtae = 0L

    fun sseunda(t: AppCompatActivity): Boolean = t.getSharedPreferences("jabong", 0).getBoolean("jb.munBeonho", true)
    fun sseugi(t: AppCompatActivity, v: Boolean) { t.getSharedPreferences("jabong", 0).edit().putBoolean("jb.munBeonho", v).apply() }
    /** 걷는 내내 동영상 담기(처음값 켬) */
    fun yeongsangSseunda(t: AppCompatActivity): Boolean = t.getSharedPreferences("jabong", 0).getBoolean("jb.yeongsang", true)
    fun yeongsangSseugi(t: AppCompatActivity, v: Boolean) { t.getSharedPreferences("jabong", 0).edit().putBoolean("jb.yeongsang", v).apply() }

    /** 카메라 켜기 — 장면 띄우기·문 번호 읽기, 그리고 gilId 가 있으면 걷는 내내 동영상 */
    fun sijak(t: AppCompatActivity, gilId: String? = null, soriDo: Boolean = false, kkeut: (String?) -> Unit) {
        if (kyeojim) { kkeut(null); return }
        val f = ProcessCameraProvider.getInstance(t)
        f.addListener({
            try {
                val p = f.get()
                val a = ImageAnalysis.Builder()
                    .setTargetResolution(Size(1280, 720))
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .build()
                a.setAnalyzer(il) { img -> bunseok(img) }
                val pv = hwamyeon ?: PreviewView(t).apply {
                    implementationMode = PreviewView.ImplementationMode.COMPATIBLE
                    contentDescription = "카메라가 비추는 장면"
                    importantForAccessibility = android.view.View.IMPORTANT_FOR_ACCESSIBILITY_YES
                }
                hwamyeon = pv
                val pr = Preview.Builder().build().also { it.setSurfaceProvider(pv.surfaceProvider) }
                p.unbindAll()
                var vc: VideoCapture<Recorder>? = null
                if (gilId != null && yeongsangSseunda(t)) {
                    val rec = Recorder.Builder().setQualitySelector(QualitySelector.from(Quality.SD, FallbackStrategy.lowerQualityOrHigherThan(Quality.SD))).build()
                    vc = VideoCapture.withOutput(rec)
                }
                try {
                    if (vc != null) p.bindToLifecycle(t, CameraSelector.DEFAULT_BACK_CAMERA, pr, a, vc)
                    else p.bindToLifecycle(t, CameraSelector.DEFAULT_BACK_CAMERA, pr, a)
                } catch (e: Exception) {
                    // 이 폰이 셋을 함께 못 하면 동영상을 빼고 장면·읽기만(폰에 따라 안 되는 것은 드러내지 않고 기록만)
                    p.unbindAll(); vc = null
                    p.bindToLifecycle(t, CameraSelector.DEFAULT_BACK_CAMERA, pr, a)
                    Girok.namgi("jb_yeongsang_mot", mapOf("e" to (e.message ?: "").take(80)))
                }
                provider = p; analysis = a; preview = pr; video = vc; kyeojim = true
                hubo = ""; namgin = ""
                if (vc != null && gilId != null) yeongsangSijak(t, vc, gilId, soriDo)
                Girok.namgi("jb_munbeonho_sijak", mapOf("yeongsang" to (vc != null)))
                kkeut(null)
            } catch (e: Exception) {
                kyeojim = false
                kkeut("카메라를 켜지 못했습니다. 다른 앱이 카메라를 쓰고 있는지 살펴 주십시오.")
            }
        }, ContextCompat.getMainExecutor(t))
    }

    @SuppressLint("MissingPermission")
    private fun yeongsangSijak(t: AppCompatActivity, vc: VideoCapture<Recorder>, gilId: String, soriDo: Boolean) {
        try {
            val d = File(t.filesDir, "jb_yeongsang").apply { mkdirs() }
            var k = 1; var f = File(d, "${gilId}_$k.mp4"); while (f.exists()) { k++; f = File(d, "${gilId}_$k.mp4") }
            yeongsangPail = f
            var pend = vc.output.prepareRecording(t, FileOutputOptions.Builder(f).build())
            if (soriDo && ContextCompat.checkSelfPermission(t, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) pend = pend.withAudioEnabled()
            recording = pend.start(ContextCompat.getMainExecutor(t)) { e ->
                if (e is VideoRecordEvent.Finalize) {
                    Girok.namgi("jb_yeongsang_kkeut", mapOf("kugi" to (f.length() / 1024 / 1024), "oryu" to e.error))
                    JbYeongsang.daegiNeoki(t, f, gilId)
                }
            }
            Girok.namgi("jb_yeongsang_sijak", mapOf("sori" to soriDo))
        } catch (e: Exception) { Girok.namgi("jb_yeongsang_mot", mapOf("e" to (e.message ?: "").take(80))) }
    }

    fun kkeugi() {
        try { recording?.stop() } catch (e: Exception) {}
        recording = null
        try { provider?.unbindAll() } catch (e: Exception) {}
        analysis = null; preview = null; video = null; kyeojim = false
        (hwamyeon?.parent as? android.view.ViewGroup)?.removeView(hwamyeon)
        hwamyeon = null   // 화면(액티비티)이 바뀌어도 옛 화면에 묶인 장면을 다시 쓰지 않게
    }

    private fun bunseok(img: androidx.camera.core.ImageProxy) {
        val now = System.currentTimeMillis()
        val m = img.image
        if (bunseokJung || now - maTtae < 300 || m == null) { img.close(); return }
        bunseokJung = true; maTtae = now
        val c = client ?: TextRecognition.getClient(KoreanTextRecognizerOptions.Builder().build()).also { client = it }
        c.process(InputImage.fromMediaImage(m, img.imageInfo.rotationDegrees))
            .addOnSuccessListener { t ->
                var chajeun: String? = null
                var bakseu: Rect? = null
                bonJang++
                val n0 = System.currentTimeMillis()
                if (n0 - bonTtae > 60000) { if (bonTtae > 0) Girok.namgi("jb_munbeonho_salpim", mapOf("jang" to bonJang)); bonJang = 0; bonTtae = n0 }
                for (b in t.textBlocks) { for (l in b.lines) {
                    val g = KKOL.find(l.text) ?: KKOL2.find(l.text) ?: continue
                    chajeun = "${g.groupValues[1]}-${g.groupValues[2]}"; bakseu = l.boundingBox; break
                }; if (chajeun != null) break }
                if (chajeun == null && n0 - geulTtae > 10000) {
                    val sut = t.textBlocks.flatMap { it.lines }.map { it.text }.filter { Regex("[0-9]").containsMatchIn(it) }.take(4)
                    if (sut.isNotEmpty()) { geulTtae = n0; Girok.namgi("jb_munbeonho_bom", mapOf("geul" to sut.joinToString(" | ").take(120))) }
                }
                val b = chajeun ?: return@addOnSuccessListener
                val n = System.currentTimeMillis()
                if (b != hubo || n - huboTtae > 3000) { hubo = b; huboTtae = n; return@addOnSuccessListener }   // 두 번째에 확정
                if (b == namgin && n - namginTtae < 20000) return@addOnSuccessListener   // 같은 문은 20초 안에 다시 남기지 않음
                namgin = b; namginTtae = n
                val bang = t.textBlocks.flatMap { it.lines }.map { it.text.trim() }.firstOrNull { it.contains("방면") }?.take(30) ?: ""
                val sajin = try { pyojiSajin(img, bakseu) } catch (e: Exception) { null }
                main.post { badeum?.invoke(b, sajin, bang) }
            }
            .addOnCompleteListener { img.close(); bunseokJung = false }
    }

    /** 표지 둘레만 잘라 작은 JPEG(가로 480 안쪽) — 사람 얼굴이 크게 담기지 않게 */
    private fun pyojiSajin(img: androidx.camera.core.ImageProxy, r: Rect?): String? {
        val bm0 = img.toBitmap()
        val rot = img.imageInfo.rotationDegrees
        val bm = if (rot != 0) Bitmap.createBitmap(bm0, 0, 0, bm0.width, bm0.height, Matrix().apply { postRotate(rot.toFloat()) }, true) else bm0
        val box = r ?: return null
        val w = box.width(); val h = box.height()
        val l = (box.left - w * 2).coerceAtLeast(0); val tp = (box.top - h * 3).coerceAtLeast(0)
        val rt = (box.right + w * 2).coerceAtMost(bm.width); val bt = (box.bottom + h * 3).coerceAtMost(bm.height)
        if (rt - l < 8 || bt - tp < 8) return null
        var cut = Bitmap.createBitmap(bm, l, tp, rt - l, bt - tp)
        if (cut.width > 480) cut = Bitmap.createScaledBitmap(cut, 480, (cut.height * 480f / cut.width).toInt().coerceAtLeast(1), true)
        val o = ByteArrayOutputStream()
        cut.compress(Bitmap.CompressFormat.JPEG, 70, o)
        return Base64.encodeToString(o.toByteArray(), Base64.NO_WRAP)
    }
}
