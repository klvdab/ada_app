// 2.516.12 (261228, 이사장님 12-28 10시 41분 「커서나 마우스 즉 집중할 수 있는 곳을 따라다니면 읽어 주는 기능이 꼭 필요해」, 아이폰과 같음) 커서 따라 읽기
//   모니터 앞에 폰을 세워 두거나 안경으로 보실 때 화면 전체를 읽지 않고, 움직이는 곳(깜박이는 글자 커서·마우스·옮겨 간 선택 칸)만 따라가 그 줄을 읽음.
//   앞 장면과 지금 장면을 가로 160칸 회색으로 줄여 견주고, 조금만 바뀐 작은 자리를 커서 자리로 봄. 크게 바뀌면(폰이 움직임·화면이 넘어감) 멈출 때까지 기다림.
//   글자 읽기(ML Kit)로 줄마다 읽고 커서 자리에 걸치거나 가장 가까운 줄만 읽음. 사진과 글은 폰 안에서만 쓰고 담지 않음.
package kr.or.ada.app.gilnun

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Matrix

object KeoseoIlgi {
    private val main = android.os.Handler(android.os.Looper.getMainLooper())
    var kyeojim = false
        private set
    var majimak = ""
        private set
    private const val W = 320
    private var beon = 0
    private var ijeon: IntArray? = null
    private var H = 0
    private var heundeulT = 0L
    private var choX = -1.0
    private var choY = -1.0
    private var choT = 0L
    private var ilgunT = 0L
    private var majimakJul = ""
    private var majimakJulT = 0L
    private var majimakJulX = -1.0; private var majimakJulY = -1.0   // 2.516.17 마지막으로 읽은 자리
    /** 2.516.17 두 글의 두 글자 묶음이 얼마나 겹치나(0~1, 아이폰과 같음) */
    fun bisut(a: String, b: String): Double {
        fun mukeum(s: String): Set<String> { val c = s.replace(" ", ""); return if (c.length < 2) c.map { it.toString() }.toSet() else (0 until c.length - 1).map { c.substring(it, it + 2) }.toSet() }
        val x = mukeum(a); val y = mukeum(b)
        if (x.isEmpty() || y.isEmpty()) return 0.0
        return x.intersect(y).size.toDouble() / minOf(x.size, y.size)
    }
    private var hubo = ""             // 2.516.19 같은 자리에서 달리 읽힌 글 — 두 번 이어 같게 읽혀야 새 글로 봄
    private var heundeulSijak = 0L
    private var nochimT = 0L
    private var jeonNeolbi: Kamera.Neolbi? = null
    private var chatgiAllimT = 0L
    private var sijakT = 0L

    /** 커서 따라 읽는 동안에는 다른 눈의 말이 끼어들지 않게 */
    val jongyong: Boolean get() = kyeojim

    private val OYEON = listOf("고속", "고서", "거서", "코서", "커저", "커소", "고소", "거소", "커스", "코스", "커쏘", "콘서", "컨서", "가서")   // 2.516.19 「가서 따라 읽어 줘」로 적힌 일(아이폰과 같음)
    fun mal(z: String): Boolean {
        if (z.length > 16) return false
        if (z.contains("커서") || z.contains("마우스따라") || z.contains("마우스를따라") || z.contains("마우스읽")) return true
        // 2.516.17 (할일장 대클 42번, 아이폰과 같음) 받아쓰기가 「커서」를 「고속」「고서」로 적던 일 — 비슷한 소리도 커서로
        if (OYEON.any { z.contains(it) } && (z.contains("따라읽") || z.contains("따라서읽") || z.contains("따라가") || (z.length <= 8 && (z.contains("그만") || z.contains("꺼"))))) return true
        return listOf("모니터따라", "화면따라읽", "집중하는곳", "포커스따라", "포커스읽").any { z.contains(it) }
    }

    fun kyeogi() {
        if (kyeojim) return
        kyeojim = true; beon += 1
        ijeon = null; choX = -1.0; majimakJul = ""
        hubo = ""; heundeulSijak = 0L; nochimT = 0L
        // 2.516.19 커서를 읽는 동안은 보통 넓이로, 끄면 쓰시던 넓이로(아이폰과 같음)
        jeonNeolbi = if (Kamera.neolbi != Kamera.Neolbi.BOTONG) Kamera.neolbi.also { Kamera.neolbiBakkugi(Kamera.Neolbi.BOTONG, false) } else null
        sijakT = System.currentTimeMillis(); heundeulT = sijakT; chatgiAllimT = sijakT
        Girok.namgi("keoseo_ilgi", mapOf("kyeogi" to true))
        val b = beon
        jang(b)
    }

    fun kkeugi() {
        if (!kyeojim) return
        kyeojim = false; beon += 1
        jeonNeolbi?.let { if (Kamera.neolbi == Kamera.Neolbi.BOTONG) Kamera.neolbiBakkugi(it, false) }; jeonNeolbi = null
        Girok.namgi("keoseo_ilgi", mapOf("kkeugi" to true, "cho" to ((System.currentTimeMillis() - sijakT) / 1000).toInt()))
    }

    /** 「읽어」 — 지금 커서 줄을 다시 */
    fun dasiIlgi() { majimakJul = ""; majimakJulT = 0L; ilgunT = 0L }

    /** 2.516.19 「커서 찾아 줘」 — 켜 둔 채 커서를 처음부터 다시 찾음(아이폰과 같음) */
    fun dasiChatgi() {
        choX = -1.0; majimakJul = ""; hubo = ""; nochimT = 0L; chatgiAllimT = System.currentTimeMillis()
        Sori.mal("커서를 다시 찾습니다. 글자를 치시거나 마우스를 움직여 주십시오.")
    }

    private fun jang(b: Int) {
        if (!kyeojim || b != beon) return
        BogiNun.hanJangBatgi { j ->
            val now = System.currentTimeMillis()
            val g = try { jakge(j.bitmap, j.dolim) } catch (e: Exception) { null }
            var ilgeul = false
            if (g != null) {
                val p = ijeon
                ijeon = g
                if (p != null && p.size == g.size) ilgeul = salpigi(p, g, now)
            }
            if (!ilgeul) { j.kkeut(); main.postDelayed({ jang(b) }, 200); return@hanJangBatgi }
            ilgunT = now
            val cx = choX; val cy = choY
            GeulIlgi.ilgiTeul(j.inputImage(), j.garo, j.sero) { l ->
                j.kkeut()
                val w = j.garo.toDouble(); val h = j.sero.toDouble()
                var gajang: String? = null; var gd = 1e9
                for (x in l) {
                    if (x.mal.isBlank()) continue
                    val x0 = x.teul.left / w - 0.015; val x1 = x.teul.right / w + 0.015
                    val y0 = x.teul.top / h - 0.012; val y1 = x.teul.bottom / h + 0.012
                    val d = if (cx in x0..x1 && cy in y0..y1) 0.0 else maxOf(x0 - cx, 0.0, cx - x1) + maxOf(y0 - cy, 0.0, cy - y1) * 3
                    if (d < 0.12 && d < gd) { gd = d; gajang = x.mal.trim() }
                }
                main.post {
                    if (kyeojim && b == beon) { gajang?.let { malHagi(it, cx, cy) }; main.postDelayed({ jang(b) }, 200) }
                }
            }
        }
    }

    /** 바뀐 곳으로 커서 자리를 정함 — 읽을 때가 되었으면 참 */
    private fun salpigi(p: IntArray, g: IntArray, now: Long): Boolean {
        val k = 8; val cw = W / k; val ch = maxOf(1, H / k)
        val kan = IntArray(cw * ch)
        var modu = 0
        for (y in 0 until ch * k) { val ro = y * W
            for (x in 0 until cw * k) { val i = ro + x
                if (kotlin.math.abs(g[i] - p[i]) > 28) { modu += 1; kan[(y / k) * cw + x / k] += 1 } } }
        if (modu.toDouble() / (W * H) > 0.05) {
            heundeulT = now
            // 2.516.19 0.6초 넘게 흔들리면 앞에 찾은 커서 자리는 믿을 수 없음 — 다시 찾음
            if (heundeulSijak == 0L) heundeulSijak = now
            if (now - heundeulSijak > 600 && choX >= 0) { choX = -1.0; nochimT = now }
            return false
        }
        heundeulSijak = 0L
        var minX = cw; var minY = ch; var maxX = -1; var maxY = -1; var su = 0
        for (cy in 0 until ch) for (cx in 0 until cw) if (kan[cy * cw + cx] >= 3) {
            su += 1; minX = minOf(minX, cx); maxX = maxOf(maxX, cx); minY = minOf(minY, cy); maxY = maxOf(maxY, cy) }
        if (su in 1..60 && now - heundeulT > 400) {
            var x = (minX + maxX + 1) / 2.0 / cw
            val y = (minY + maxY + 1) / 2.0 / ch
            if ((maxX - minX + 1).toDouble() / cw > 0.25 && choX >= 0) {
                val l = (minX + 0.5) / cw; val r = (maxX + 0.5) / cw
                x = if (kotlin.math.abs(l - choX) > kotlin.math.abs(r - choX)) l else r
            }
            choX = x; choY = y; choT = now; nochimT = 0L
        }
        if (choX < 0) {
            if (nochimT > 0 && now - nochimT > 3000 && now - heundeulT > 1000) {
                nochimT = 0L; chatgiAllimT = now
                main.post { Sori.mal("커서를 놓쳤습니다. 글자를 치시거나 마우스를 움직여 주십시오.") }
                return false
            }
            if (now - chatgiAllimT > 15000 && now - heundeulT > 2000) { chatgiAllimT = now; main.post { Sori.mal("커서를 찾는 중입니다. 글자를 치시거나 마우스를 움직여 주십시오.") } }
            return false
        }
        return now - heundeulT > 500 && now - ilgunT > 700
    }

    private fun malHagi(t: String, cx: Double, cy: Double) {
        val now = System.currentTimeMillis()
        val gateun = t == majimakJul
        if (gateun && now - majimakJulT < 15000) return
        if (gateun && choT < majimakJulT) return
        // 2.516.17 (할일장 대클 42번, 이사장님 12-28 23시 15분 「그래」, 아이폰과 같음) 깜박이는 커서 자리에서 10초 안에 거의 같은 글·2자 아래 짧은 글은 다시 읽지 않음
        val gateunJari = kotlin.math.abs(cx - majimakJulX) < 0.02 && kotlin.math.abs(cy - majimakJulY) < 0.02
        if (gateunJari && now - majimakJulT < 10000 && (t.length < 3 || bisut(t, majimakJul) >= 0.8)) return
        if (t.length < 3 && majimakJul.isNotEmpty() && now - majimakJulT < 10000) return
        // 2.516.19 커서가 같은 줄에 있으면 카메라가 글을 조금씩 달리 읽어도 되읽지 않음. 정말 바뀐 것은 잇달아 두 번 같게 읽혔을 때만(아이폰과 같음)
        val gateunJul = kotlin.math.abs(cy - majimakJulY) < 0.03 && kotlin.math.abs(cx - majimakJulX) < 0.25
        if (gateunJul && majimakJul.isNotEmpty()) {
            if (bisut(t, majimakJul) >= 0.6 && kotlin.math.abs(t.length - majimakJul.length) < 3) { hubo = ""; return }
            if (hubo.isEmpty() || bisut(t, hubo) < 0.8 || kotlin.math.abs(t.length - hubo.length) > 2) { hubo = t; return }
        }
        hubo = ""
        majimakJul = t; majimakJulT = now; majimakJulX = cx; majimakJulY = cy
        majimak = t
        Girok.namgi("keoseo_jul", mapOf("geulja" to t.length, "x" to (cx * 100).toInt(), "y" to (cy * 100).toInt()))
        BogiNun.bangeum(t)
        Sori.meomchugi()   // 커서가 옮겨 가면 읽던 줄을 끊고 새 줄을(화면낭독기처럼)
        Sori.mal(t, MalGeup.JEONGBO)
    }

    /** 세운 폰 기준 가로 160칸 회색(위가 0) */
    private fun jakge(bm: Bitmap, dolim: Int): IntArray {
        val garo0 = if (dolim % 180 == 0) bm.width else bm.height
        val sero0 = if (dolim % 180 == 0) bm.height else bm.width
        val h = maxOf(8, sero0 * W / garo0)
        val sw = if (dolim % 180 == 0) W else h
        val sh = if (dolim % 180 == 0) h else W
        var s = Bitmap.createScaledBitmap(bm, sw, sh, false)
        if (dolim != 0) { val m = Matrix(); m.postRotate(dolim.toFloat()); val r = Bitmap.createBitmap(s, 0, 0, sw, sh, m, false); s.recycle(); s = r }
        val px = IntArray(W * h)
        s.getPixels(px, 0, W, 0, 0, minOf(W, s.width), minOf(h, s.height))
        s.recycle()
        H = h
        for (i in px.indices) { val c = px[i]; px[i] = (Color.red(c) * 3 + Color.green(c) * 6 + Color.blue(c)) / 10 }
        return px
    }
}
