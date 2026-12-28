// 2.516.16 (할일장 대클 43번 ②, 이사장님 12-28 23시 1분 「그래」, 아이폰과 같음) 「화각 재 줘」 — A4 종이를 30센티미터 앞에 세우면
//   사진 속 흰 종이 크기로 이 폰 카메라가 30센티미터에서 실제로 가로·세로 몇 센티미터를 보는지 재어 말씀드리고 서버 기록(hwagak_jaegi)에 남김.
//   안드로이드에는 비전 사각형 찾기가 없어, 작게 줄인 그림에서 가장 큰 밝은 덩어리(흰 종이)를 찾음. 사진은 남기지 않음
package kr.or.ada.app.gilnun

import android.content.Context
import android.os.Handler
import android.os.Looper
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.tan

object HwagakJaegi : KameraNunBupum {
    override val ireum = "화각 재기"
    @Volatile override var kyeojim = false
        private set
    private val main = Handler(Looper.getMainLooper())
    private var sijakT = 0L
    private var allimT = 0L
    private val moeum = ArrayList<Pair<Double, Double>>()
    private var jeonNeolbi: Kamera.Neolbi? = null
    private var sijya = 63.0
    const val GEORI = 30.0

    fun mal(z: String) = z.length <= 14 && z.contains("화각") && (z.contains("재") || z.contains("측정") || z.contains("알아"))

    fun sijak(c: Context) {
        if (kyeojim) { Sori.mal("지금 화각을 재는 중입니다."); return }
        kyeojim = true; sijakT = System.currentTimeMillis(); allimT = sijakT
        synchronized(moeum) { moeum.clear() }
        sijya = try { Kamera.garoSijya(c) } catch (e: Exception) { 63.0 }
        if (Kamera.neolbi != Kamera.Neolbi.BOTONG) { jeonNeolbi = Kamera.neolbi; Kamera.neolbiBakkugi(Kamera.Neolbi.BOTONG, false) } else jeonNeolbi = null
        Girok.namgi("hwagak_jaegi", mapOf("sijak" to true))
        Sori.mal("화각을 잽니다. A4 종이를 세워 두고, 30센티미터 자로 종이와 폰 사이를 맞춘 뒤 폰을 종이 가운데로 똑바로 향해 주십시오. 다 재면 알려 드립니다.")
        BogiNun.ilkkunNeoki(this, 500L) { j -> try { jang(j) } catch (e: Exception) {} finally { j.kkeut() } }
    }

    override fun kkeugi(malHagi: Boolean) { kkeut(if (malHagi) "화각 재기를 그만둡니다." else null) }

    fun kkeut(mal: String?) {
        if (!kyeojim) return
        kyeojim = false
        BogiNun.ilkkunPpaegi(this)
        jeonNeolbi?.let { if (Kamera.neolbi == Kamera.Neolbi.BOTONG) Kamera.neolbiBakkugi(it, false) }
        jeonNeolbi = null
        if (mal != null) Sori.mal(mal)
    }

    private fun allim(m: String) {
        main.post {
            if (!kyeojim || System.currentTimeMillis() - allimT < 4000) return@post
            allimT = System.currentTimeMillis()
            Sori.mal(m)
        }
    }

    private fun jang(j: KameraJang) {
        if (!kyeojim) return
        if (System.currentTimeMillis() - sijakT > 40000) {
            main.post { Girok.namgi("hwagak_jaegi", mapOf("mot" to true)); kkeut("40초 안에 종이를 찾지 못해 화각 재기를 그만둡니다. 다시 하시려면 화각 재 줘라고 하십시오.") }
            return
        }
        val bm = j.bitmap
        val bw = bm.width; val bh = bm.height
        if (bw <= 0 || bh <= 0) return
        // 가로 120칸으로 줄여 밝기 그물을 만듦(누운 그림 그대로)
        val gw = 120; val gh = max(1, bh * gw / bw)
        val sm = android.graphics.Bitmap.createScaledBitmap(bm, gw, gh, true)
        val px = IntArray(gw * gh); sm.getPixels(px, 0, gw, 0, 0, gw, gh)
        if (sm !== bm) sm.recycle()
        val lum = IntArray(px.size) { val p = px[it]; (((p shr 16) and 255) * 3 + ((p shr 8) and 255) * 6 + (p and 255)) / 10 }
        // 오츠 문턱
        val hist = IntArray(256); lum.forEach { hist[it]++ }
        var sum = 0.0; for (i in 0..255) sum += i * hist[i].toDouble()
        var sB = 0.0; var wB = 0; var best = 0.0; var th = 128
        for (i in 0..255) { wB += hist[i]; if (wB == 0) continue; val wF = lum.size - wB; if (wF == 0) break; sB += i * hist[i].toDouble()
            val mB = sB / wB; val mF = (sum - sB) / wF; val v = wB.toDouble() * wF * (mB - mF) * (mB - mF); if (v > best) { best = v; th = i } }
        // 가장 큰 밝은 덩어리
        val bon = IntArray(px.size); var kNo = 0; var kSu = 0; var kx0 = 0; var ky0 = 0; var kx1 = 0; var ky1 = 0
        val q = IntArray(px.size)
        for (s in px.indices) {
            if (lum[s] <= th || bon[s] != 0) continue
            kNo++; var h = 0; var t = 0; q[t++] = s; bon[s] = kNo
            var n = 0; var x0 = gw; var y0 = gh; var x1 = 0; var y1 = 0
            while (h < t) { val c = q[h++]; val x = c % gw; val y = c / gw; n++
                if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y
                for (d in intArrayOf(c - 1, c + 1, c - gw, c + gw)) { if (d < 0 || d >= px.size) continue; if ((d == c - 1 && x == 0) || (d == c + 1 && x == gw - 1)) continue
                    if (lum[d] > th && bon[d] == 0) { bon[d] = kNo; q[t++] = d } } }
            if (n > kSu) { kSu = n; kx0 = x0; ky0 = y0; kx1 = x1; ky1 = y1 }
        }
        if (kSu < px.size * 0.03) { allim("종이가 보이지 않습니다. 폰을 종이 쪽으로 똑바로 향해 주십시오."); return }
        if (kx0 <= 0 || ky0 <= 0 || kx1 >= gw - 1 || ky1 >= gh - 1) { allim("종이가 화면 끝에 걸렸습니다. 폰을 종이 가운데로 향해 주십시오."); return }
        val kw = (kx1 - kx0 + 1).toDouble(); val kh = (ky1 - ky0 + 1).toDouble()
        if (kSu / (kw * kh) < 0.75) { allim("종이가 비뚤게 보입니다. 폰을 종이와 나란히 똑바로 세워 주십시오."); return }
        // 바로 세운 쪽으로: 90·270도면 가로세로가 바뀜
        val doram = j.dolim == 90 || j.dolim == 270
        var cx = ((kx0 + kx1) / 2.0) / gw - 0.5; var cy = ((ky0 + ky1) / 2.0) / gh - 0.5
        when (j.dolim) { 90 -> { val t = cx; cx = -cy; cy = t }; 180 -> { cx = -cx; cy = -cy }; 270 -> { val t = cx; cx = cy; cy = -t } }
        if (max(abs(cx), abs(cy)) > 0.18) {
            val si = if (abs(cx) >= abs(cy)) (if (cx > 0) 3 else 9) else (if (cy > 0) 6 else 12)
            allim("종이가 ${si}시 쪽에 있습니다. 폰을 ${si}시 쪽으로 조금 돌려 주십시오."); return
        }
        val gin = max(kw, kh); val jjal = minOf(kw, kh)
        if (jjal / gin !in 0.6..0.82) { allim("종이가 비뚤게 보입니다. 폰을 종이와 나란히 똑바로 세워 주십시오."); return }
        val ppcm = (gin / 29.7 + jjal / 21.0) / 2
        val sw = if (doram) gh.toDouble() else gw.toDouble(); val sh = if (doram) gw.toDouble() else gh.toDouble()
        val garo = sw / ppcm; val sero = sh / ppcm
        val gk = 2 * GEORI * tan(sijya * PI / 360)   // 센서 긴 쪽(누운 가로)
        val gyuGaro = if (sw >= sh) gk else gk * sw / sh; val gyuSero = if (sw >= sh) gk * sh / sw else gk
        val l = synchronized(moeum) { moeum.add(garo to sero); moeum.toList() }
        if (l.size == 1) main.post { Eum.naegi(EumJong.JEOMOK) }
        if (l.size < 5) return
        synchronized(moeum) { moeum.clear() }
        val mg = l.map { it.first }.sorted()[l.size / 2]; val ms = l.map { it.second }.sorted()[l.size / 2]
        val r1 = { x: Double -> Math.round(x * 10) / 10.0 }
        main.post {
            if (!kyeojim) return@post
            Girok.namgi("hwagak_jaegi", mapOf("garo_cm" to r1(mg), "sero_cm" to r1(ms), "gyu_garo_cm" to r1(gyuGaro), "gyu_sero_cm" to r1(gyuSero),
                "geori_cm" to GEORI, "sijya_do" to r1(sijya), "garo_px" to (if (doram) bh else bw), "sero_px" to (if (doram) bw else bh), "bangsik" to "balgeun_deongeori"))
            kkeut("다 쟀습니다. 이 폰은 30센티미터에서 가로 ${Math.round(mg)}센티미터, 세로 ${Math.round(ms)}센티미터를 봅니다. 카메라 규격으로 셈하면 가로 ${Math.round(gyuGaro)}센티미터, 세로 ${Math.round(gyuSero)}센티미터입니다. 기록에 남겼습니다.")
        }
    }
}
