// 2.516.14 할일장 47·48 (이사장님 12-28 15시 41분·43분 「시각장애인이 직접 찍을 수 있도록 카메라를 비출 때 방향이 맞는지 안 맞는지 읽어 주면 좋겠는데」, 아이폰과 같음)
//   서류 찍기 전에 맞추기 — 폰 안의 글자 읽기(ML Kit)로 서류 글자가 있는 자리와 줄 기울기를 찾아 소리로 이끌고, 다 맞으면 저절로 찍음.
//   찍은 뒤 글자가 너무 적으면(흐림·잘림) 세 번까지 다시 맞춤. 바깥으로 보내는 것 없음(비용 없음).
//   안드로이드는 네모(모서리) 찾기가 폰에 따로 없어 글자 자리로 맞춤 — 글자가 거의 없는 면은 「그냥 찍기」를 쓰시도록 알림.
package kr.or.ada.app.gilnun

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
import java.io.File
import java.io.FileOutputStream
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

object SeoryuMatchum : KameraNunBupum {
    override val ireum = "서류 찍기"
    @Volatile override var kyeojim = false
        private set
    private val main = Handler(Looper.getMainLooper())
    private var client: TextRecognizer? = null
    private fun cl(): TextRecognizer = client ?: TextRecognition.getClient(KoreanTextRecognizerOptions.Builder().build()).also { client = it }

    var annaeMal = ""
        private set
    private var kkeut: ((Bitmap?) -> Unit)? = null
    private var kadeuKkeut: ((KadeuIlgi.Gyeol?) -> Unit)? = null   // 2.516.14 할일장 53 카드 찍기 — 사진 없이 읽은 숫자만 돌려줌
    @Volatile private var kadeu = false
    private var nm = "서류"
    private var byeonhwa: (() -> Unit)? = null
    @Volatile private var bappeum = false
    @Volatile private var jjikneun = false
    @Volatile private var geunyang = false
    private var matneunSu = 0
    private var ijeonX = -1.0
    private var ijeonY = -1.0
    private var dasiSu = 0
    private var sijakT = 0L
    private var majimakMal = ""
    private var majimakMalT = 0L
    private var majimakTtingT = 0L
    // 2.516.19 (할일장 대클 214번) 폰 기울기 — 서류와 나란하지 않으면 알림. 벽에 붙은 서류도 찍으실 수 있어 12초 뒤에는 막지 않음
    @Volatile private var giulgi = 0.0
    private var giulT = 0L
    private var sm: android.hardware.SensorManager? = null
    private val sl = object : android.hardware.SensorEventListener {
        override fun onSensorChanged(e: android.hardware.SensorEvent) {
            val g = kotlin.math.sqrt((e.values[0] * e.values[0] + e.values[1] * e.values[1] + e.values[2] * e.values[2]).toDouble())
            if (g > 1) giulgi = Math.toDegrees(kotlin.math.acos(min(1.0, abs(e.values[2]) / g)))
        }
        override fun onAccuracyChanged(s: android.hardware.Sensor?, a: Int) {}
    }
    private fun giulgiKyeogi(c: android.content.Context) {
        giulgi = 0.0; giulT = 0L
        val m = c.getSystemService(android.content.Context.SENSOR_SERVICE) as? android.hardware.SensorManager ?: return
        val s = m.getDefaultSensor(android.hardware.Sensor.TYPE_GRAVITY) ?: m.getDefaultSensor(android.hardware.Sensor.TYPE_ACCELEROMETER) ?: return
        sm = m; m.registerListener(sl, s, android.hardware.SensorManager.SENSOR_DELAY_UI)
    }

    /** 2.516.14 할일장 53 카드 찍기 — 맞추기는 서류와 같고, 찍는 순간 읽은 숫자만 돌려줌(사진은 만들지 않음) */
    fun sijakKadeu(a: GilnunActivity, nm: String, byeon: () -> Unit, k: (KadeuIlgi.Gyeol?) -> Unit) {
        sijak(a, nm, byeon, {}, k)
    }

    fun sijak(a: GilnunActivity, nm: String, byeon: () -> Unit, k: (Bitmap?) -> Unit, kd: ((KadeuIlgi.Gyeol?) -> Unit)? = null) {
        kkeut = k; byeonhwa = byeon; kadeuKkeut = kd; kadeu = kd != null; this.nm = nm
        jjikneun = false; geunyang = false; matneunSu = 0; dasiSu = 0; ijeonX = -1.0; majimakMal = ""
        sijakT = System.currentTimeMillis()
        annaeMal = "카메라를 여는 중입니다."
        Kamera.heorak(a, this, "서류 찍기를") {
            kyeojim = true
            giulgiKyeogi(a.applicationContext)
            if (kadeu) Sori.mal("$nm 찍기입니다. " + (if (nm.contains("뒷면")) "카드를 뒤집어 뒷면이 위로 오게 " else "카드를 앞면이 위로 오게 ") + "밝은 곳 탁자 위에 놓고, 폰을 카드 위 20센티쯤에서 화면이 위로 오게 나란히 들어 주십시오. 맞으면 저절로 찍고 숫자만 읽습니다. 사진은 남기지 않습니다.")
            else Sori.mal("$nm 찍기입니다. 서류를 밝은 곳 탁자 위에 놓고, 폰을 서류 위 30센티쯤에서 화면이 위로 오게 나란히 들어 주십시오. 맞으면 저절로 찍습니다.")
            Girok.namgi("seoryu_matchum", mapOf("sijak" to true))
            Kamera.sijak(a, this, null, 250, { j -> jang(j) }) { ok -> if (!ok) kkeutnaegi(null, "카메라를 열지 못했습니다.") }
        }
    }

    fun geunyangJjikgi() { geunyang = true }
    fun geumanduggi() { kkeutnaegi(null, "찍기를 그만두었습니다.") }

    override fun kkeugi(malHagi: Boolean) { kkeutnaegi(null, if (malHagi) "찍기를 그만두었습니다." else null) }

    private fun kkeutnaegi(bm: Bitmap?, mal: String?, gyeol: KadeuIlgi.Gyeol? = null) {
        main.post {
            if (!kyeojim && kkeut == null && kadeuKkeut == null) return@post
            kyeojim = false
            sm?.unregisterListener(sl); sm = null
            Kamera.kkeugi(this)
            if (mal != null) Sori.mal(mal)
            Girok.namgi("seoryu_matchum", mapOf("kkeut" to (bm != null || gyeol != null), "cho" to ((System.currentTimeMillis() - sijakT) / 1000), "dasi" to dasiSu, "kadeu" to kadeu))
            val k = kkeut; val kk = kadeuKkeut; kkeut = null; kadeuKkeut = null; byeonhwa = null
            if (kk != null) {
                // 숫자는 남기지 않고 찾았는지만
                if (gyeol != null) Girok.namgi("kadeu_jjikgi", mapOf("myeon" to (if (nm.contains("뒷면")) "dwi" else "ap"), "beonho" to gyeol.beonho.isNotEmpty(), "yuhyo" to gyeol.yuhyo.isNotEmpty(), "cvc" to gyeol.cvc.isNotEmpty()))
                kk(gyeol)
            } else k?.invoke(bm)
        }
    }

    // MARK: 장면마다

    private fun jang(j: KameraJang) {
        if (jjikneun || bappeum || !kyeojim) { j.kkeut(); return }
        if (System.currentTimeMillis() - sijakT > 180000) { j.kkeut(); kkeutnaegi(null, "3분이 지나 서류 찍기를 마칩니다."); return }
        bappeum = true
        val gw = j.garo.toDouble(); val sr = j.sero.toDouble()
        cl().process(j.inputImage()).addOnSuccessListener { txt ->
            try {
                val julDeul = txt.textBlocks.flatMap { it.lines }.filter { it.text.trim().length >= 2 && it.boundingBox != null }
                val geulSu = julDeul.sumOf { it.text.trim().length }
                val geul = julDeul.joinToString("") { it.text.replace(" ", "") }
                if (kadeu && (geunyang || matneunSu >= 2)) {
                    // 카드 — 이 장면의 글자에서 숫자 찾기(맞춘 장면 또는 그냥 찍기)
                    val g = KadeuIlgi.chatgi(txt.textBlocks.flatMap { it.lines }.sortedBy { it.boundingBox?.top ?: 0 }.map { it.text })
                    if (!g.binna || geunyang || dasiSu >= 8) {
                        jjikneun = true; j.kkeut()
                        main.post { Eum.naegi(EumJong.DOCHAK) }
                        kkeutnaegi(null, if (g.binna) "숫자를 읽지 못했습니다." else "찍었습니다.", g)
                        return@addOnSuccessListener
                    }
                    if (matneunSu >= 2) { dasiSu += 1; if (dasiSu % 3 == 0) malHagi("카드 숫자가 잘 읽히지 않습니다. 그대로 계시거나 밝은 곳으로 옮겨 주십시오.", 0.0, true) }
                }
                if (geunyang) { jjikgi(j, geul, geulSu, true); return@addOnSuccessListener }
                if (julDeul.size < 2) {
                    matneunSu = 0; ijeonX = -1.0
                    malHagi(if (System.currentTimeMillis() - sijakT > 15000) "서류가 잡히지 않습니다. 글자가 거의 없는 면이면 맞추지 않고 그냥 찍기를 눌러 주십시오." else "서류가 잡히지 않습니다. 폰을 서류 위로 가져가 조금 떼어 들어 주십시오.", 0.0)
                    j.kkeut(); return@addOnSuccessListener
                }
                val u = Rect(julDeul[0].boundingBox!!)
                for (l in julDeul) u.union(l.boundingBox!!)
                // 글자 자리를 조금 넓혀 서류 자리로 봄
                val mx = u.width() * 0.08; val my = u.height() * 0.08
                val x0 = max(0.0, (u.left - mx) / gw); val y0 = max(0.0, (u.top - my) / sr)
                val x1 = min(1.0, (u.right + mx) / gw); val y1 = min(1.0, (u.bottom + my) / sr)
                val cx = (x0 + x1) / 2; val cy = (y0 + y1) / 2
                val ddx = cx - 0.5; val ddy = cy - 0.5
                val neolbi = max(x1 - x0, y1 - y0)
                val gaeT = u.left < gw * 0.02 || u.top < sr * 0.02 || u.right > gw * 0.98 || u.bottom > sr * 0.98
                // 기울기 — 긴 줄들의 각(도)
                val gin = julDeul.sortedByDescending { it.text.length }.take(3)
                var gak = gin.map { abs(it.angle.toDouble()) }.average()
                if (gak > 90) gak = 180 - gak
                if (gak > 45) gak = 90 - gak
                var mal = ""
                if (gak > 12) mal = "서류가 비스듬히 돌아가 있습니다. 폰을 서류와 같은 방향으로 조금 돌려 주십시오."
                else if (abs(ddx) > 0.12 || abs(ddy) > 0.12) {
                    val jjok = if (abs(ddx) >= abs(ddy)) (if (ddx > 0) "3시" else "9시") else (if (ddy > 0) "6시" else "12시")
                    mal = "서류가 $jjok 쪽으로 치우쳤습니다. 폰을 $jjok 쪽으로 조금 옮기십시오."
                }
                else if (gaeT || neolbi > 0.95) mal = "너무 가깝습니다. 폰을 조금 떼십시오."
                else if (neolbi < 0.45) mal = "조금 더 가까이 대십시오."
                else if (giulgi > 25) {
                    if (giulT == 0L) giulT = System.currentTimeMillis()
                    if (System.currentTimeMillis() - giulT < 12000) mal = "폰이 기울었습니다. 폰을 서류와 나란히 눕혀 주십시오."
                }
                val eogin = min(1.0, max(abs(ddx), abs(ddy)) * 3 + max(0.0, 0.6 - neolbi) * 1.5 + min(gak, 30.0) / 60)
                if (mal.isNotEmpty()) { matneunSu = 0; ijeonX = -1.0; malHagi(mal, 1 - eogin); j.kkeut(); return@addOnSuccessListener }
                matneunSu = if (ijeonX >= 0 && abs(ijeonX - cx) < 0.03 && abs(ijeonY - cy) < 0.03) matneunSu + 1 else 1
                ijeonX = cx; ijeonY = cy
                if (matneunSu == 1) malHagi("맞았습니다. 그대로 계십시오.", 1.0, true) else malHagi("", 1.0)
                if (matneunSu >= 3 && !kadeu) { jjikgi(j, geul, geulSu, false); return@addOnSuccessListener }
                j.kkeut()
            } finally { bappeum = false }
        }.addOnFailureListener { bappeum = false; j.kkeut() }
    }

    private fun jjikgi(j: KameraJang, geul: String, geulSu: Int, gy: Boolean) {
        if (!gy && geulSu < 6 && dasiSu < 3) {
            dasiSu += 1; matneunSu = 0
            malHagi("글자가 흐립니다. 조금만 더 그대로 계시거나 밝은 곳으로 옮겨 주십시오.", 0.0, true)
            j.kkeut(); return
        }
        jjikneun = true
        val bm = try { val b = j.baroBitmap(); if (b === j.bitmap) b.copy(Bitmap.Config.ARGB_8888, false) else b } catch (e: Exception) { null }
        j.kkeut()
        var boim = ""
        if (geul.contains("복지") || geul.contains("장애인")) boim = "복지카드로 보입니다. "
        else if (geul.contains("주민등록")) boim = "주민등록증으로 보입니다. "
        else if (geul.contains("운전면허") || geul.contains("자동차운전")) boim = "운전면허증으로 보입니다. "
        main.post { Eum.naegi(EumJong.DOCHAK) }
        kkeutnaegi(bm, if (bm == null) "찍지 못했습니다. 다시 해 주십시오." else "찍었습니다. " + boim + (if (geulSu < 6) "글자가 잘 읽히지 않았습니다. 필요하시면 다시 찍어 주십시오." else ""))
    }

    /** 이끄는 말 — 바뀌었을 때나 같은 말은 3초에 한 번. ting 0이면 소리 없음, 0~1이면 맞을수록 빠른 띵 */
    private fun malHagi(t0: String, ting: Double, gangje: Boolean = false) {
        val t = if (kadeu) t0.replace("서류", "카드") else t0
        main.post {
            if (!kyeojim) return@post
            val now = System.currentTimeMillis()
            if (t.isNotEmpty() && (gangje || t != majimakMal || now - majimakMalT > 3000)) {
                majimakMal = t; majimakMalT = now; annaeMal = t
                Sori.mal(t)
                Girok.namgi("seoryu_matchum_mal", mapOf("mal" to t.take(20)))
                byeonhwa?.invoke()
            }
            if (ting > 0 && !Sori.malhaneunJung) {
                val gan = (1200 - 900 * min(1.0, ting)).toLong()
                if (now - majimakTtingT >= gan) { majimakTtingT = now; Eum.naegi(EumJong.JEOMOK) }
            }
        }
    }

    /** 찍은 그림을 잠깐 파일로 — 서류함 담기(Uri)에 넘김 */
    fun imsiPail(c: android.content.Context, bm: Bitmap): File? = try {
        val d = File(c.cacheDir, NnSeoryuham.JJIKGI); d.mkdirs()
        val f = File(d, "matchum_${System.currentTimeMillis()}.jpg")
        FileOutputStream(f).use { bm.compress(Bitmap.CompressFormat.JPEG, 92, it) }
        f
    } catch (e: Exception) { null }
}

/** 서류 찍기 화면 — 맞추는 말을 크게 보이고, 그냥 찍기와 그만두기 단추 */
class SeoryuJjikgiHwamyeon(private val nm: String, private val kadeuKkeut: ((KadeuIlgi.Gyeol?) -> Unit)? = null, private val kkeut: (Bitmap?) -> Unit) : Hwamyeon("$nm 찍기") {
    private var sijakham = false
    private var kkeunna = false
    override fun chaeugi(t: GilnunActivity) {
        if (!sijakham) {
            sijakham = true
            val kk = kadeuKkeut
            if (kk != null) SeoryuMatchum.sijakKadeu(t, nm, { if (!kkeunna) t.dasiGeurigi() }) { g ->
                kkeunna = true
                t.dwiro()
                kk(g)
            }
            else SeoryuMatchum.sijak(t, nm, { if (!kkeunna) t.dasiGeurigi() }, { bm ->
                kkeunna = true
                t.dwiro()
                kkeut(bm)
            })
        }
        val g = t.geul(SeoryuMatchum.annaeMal.ifEmpty { "카메라를 여는 중입니다." }, keuge = true)
        g.setBackgroundColor(Color.YELLOW); g.setTextColor(Color.BLACK); g.gravity = Gravity.CENTER
        t.danchu("맞추지 않고 그냥 찍기") { SeoryuMatchum.geunyangJjikgi() }
        t.danchu("찍기 그만두기") { SeoryuMatchum.geumanduggi() }
    }
}
