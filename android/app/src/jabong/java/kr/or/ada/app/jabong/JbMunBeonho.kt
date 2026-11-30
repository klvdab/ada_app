// 안드로이드 자봉 2.45.0 (261130-A42, 이사장님 지시 2026-11-30 「1」 자봉 6단계) — 승강장 문 번호 저절로 읽기
// 아이폰 JabongMunBeonho.swift 와 같음.
//   봉사자가 역 안을 그리며 승강장을 따라 걸을 때, 폰 뒤 카메라가 스크린도어에 붙은 「4-2」 같은 칸-문 번호를 저절로 읽어
//   그 걸음 자리에 「승강장 문 4-2」 표시를 남김. 손을 대거나 서 있는 분께 비켜 달라고 하지 않아도 됨(이사장님 말씀 2026-09-05·11-30).
//   길눈은 이 표시로 계단·엘리베이터에서 몇 걸음이 몇 번 문인지 알아 「세 문 더 가시면 4-2입니다」로 안내(길눈 다음 판).
//   · 사진은 남기지 않고 화면도 띄우지 않음 — 1초에 한 장만 읽음(글자 읽기 부품은 앱 안에 실려 있음, 인터넷 필요 없음)
//   · 칸은 1~10, 문은 1~4 만 받음. 같은 번호를 3초 안에 두 번 읽어야 남김(헛읽기 막기)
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
import kr.or.ada.app.gilnun.Girok

object JbMunBeonho {
    private val main = Handler(Looper.getMainLooper())
    private val il = Executors.newSingleThreadExecutor()
    private var provider: ProcessCameraProvider? = null
    private var analysis: ImageAnalysis? = null
    private var client: TextRecognizer? = null
    @Volatile private var bunseokJung = false
    @Volatile private var maTtae = 0L
    private var hubo = ""
    private var huboTtae = 0L
    private var namgin = ""
    private var namginTtae = 0L
    var kyeojim = false; private set
    /** 읽어 낸 번호(4-2)를 화면 줄에서 받음 */
    var badeum: ((String) -> Unit)? = null

    /** 한 줄이 통째로 「칸-문」 꼴일 때만 — 4-2, 10-3, 4 - 2 */
    private val KKOL = Regex("^\\s*(10|[1-9])\\s*[-–—_]\\s*([1-4])\\s*$")

    fun sseunda(t: AppCompatActivity): Boolean = t.getSharedPreferences("jabong", 0).getBoolean("jb.munBeonho", true)
    fun sseugi(t: AppCompatActivity, v: Boolean) { t.getSharedPreferences("jabong", 0).edit().putBoolean("jb.munBeonho", v).apply() }

    fun sijak(t: AppCompatActivity, kkeut: (String?) -> Unit) {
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
                analysis?.let { p.unbind(it) }
                p.bindToLifecycle(t, CameraSelector.DEFAULT_BACK_CAMERA, a)
                provider = p; analysis = a; kyeojim = true
                hubo = ""; namgin = ""
                Girok.namgi("jb_munbeonho_sijak")
                kkeut(null)
            } catch (e: Exception) {
                kyeojim = false
                kkeut("카메라를 켜지 못했습니다. 다른 앱이 카메라를 쓰고 있는지 살펴 주십시오.")
            }
        }, ContextCompat.getMainExecutor(t))
    }

    fun kkeugi() {
        try { analysis?.let { provider?.unbind(it) } } catch (e: Exception) {}
        analysis = null; kyeojim = false
    }

    private fun bunseok(img: androidx.camera.core.ImageProxy) {
        val now = System.currentTimeMillis()
        val m = img.image
        if (bunseokJung || now - maTtae < 1000 || m == null) { img.close(); return }
        bunseokJung = true; maTtae = now
        val c = client ?: TextRecognition.getClient(KoreanTextRecognizerOptions.Builder().build()).also { client = it }
        c.process(InputImage.fromMediaImage(m, img.imageInfo.rotationDegrees))
            .addOnSuccessListener { t ->
                var chajeun: String? = null
                for (b in t.textBlocks) for (l in b.lines) {
                    val g = KKOL.find(l.text) ?: continue
                    chajeun = "${g.groupValues[1]}-${g.groupValues[2]}"; break
                }
                val b = chajeun ?: return@addOnSuccessListener
                val n = System.currentTimeMillis()
                if (b != hubo || n - huboTtae > 3000) { hubo = b; huboTtae = n; return@addOnSuccessListener }   // 두 번째에 확정
                if (b == namgin && n - namginTtae < 20000) return@addOnSuccessListener   // 같은 문은 20초 안에 다시 남기지 않음
                namgin = b; namginTtae = n
                main.post { badeum?.invoke(b) }
            }
            .addOnCompleteListener { img.close(); bunseokJung = false }
    }
}
