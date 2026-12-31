// 안드로이드 길눈 2.516.19 (대클, 할일장 대클 272번, 이사장님 승인 2026-12-31 21시 38분·23시 15분 「그래」) 새 부름말 감지기의 셈
//   옛 감지기(BureumGamjiSem)는 소리가 섞인 녹음을 통째로 외워, 처음 듣는 분의 부름을 54번 가운데 2번만 알아들었음.
//   이번 것은 공개된 말소리 특징 모델(구글 speech_embedding, openWakeWord 배포, 아파치 2.0) 위에 작은 가름을 얹음.
//   셈: 16kHz 소리 → 10밀리초마다 멜 32칸 → 칸이 들어올 때마다 새 값만 셈하는 합성곱 → 80밀리초마다 특징 96칸 → 마지막 아홉 개로 「없음 / 하이 길눈 / 길눈아」
//   아이폰 Gilnun/BureumGwi.swift 와 한 줄 한 줄 같음. 파일 assets/BureumGwi.bin 도 두 폰이 같음. 안드로이드 부품을 쓰지 않아 컴퓨터에서도 그대로 돌려 볼 수 있음.
package kr.or.ada.app.gilnun

import java.nio.ByteBuffer
import java.nio.ByteOrder

class BureumGwi(bytes: ByteArray) {
    companion object { const val CHANG = 512; const val GEOREUM = 160; const val MEL = 32; const val TEUK = 96 }

    /** 합성곱·줄이기 한 층 — 소리 칸(폭 × 갈래)을 하나씩 받아 넘김 */
    private class Cheung(val jong: Int, val cout: Int, val cin: Int, val kh: Int, val kw: Int, val w: FloatArray, val b: FloatArray?, val hwal: Boolean) {
        val moa = ArrayList<FloatArray>()
    }
    private class Gareum(val h: Int, val w1: FloatArray, val b1: FloatArray, val w2: FloatArray, val b2: FloatArray, val w3: FloatArray, val b3: FloatArray,
                         val w4: FloatArray, val b4: FloatArray, val w5: FloatArray, val b5: FloatArray)

    val pan: String
    val kijun: Float
    private val yeonsokKijun: Int
    private val swim: Int
    private val kan: Int
    private val chang: FloatArray
    private val melw: FloatArray
    private val cheung = ArrayList<Cheung>()
    private val mn: FloatArray
    private val sd: FloatArray
    private val gareum = ArrayList<Gareum>()
    /** 스스로 대조할 시험 소리와 본보기 값 */
    val siheomSori: ShortArray
    val siheomGab: FloatArray

    init {
        val bb = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        fun f(n: Int) = FloatArray(n).also { bb.asFloatBuffer().get(it); bb.position(bb.position() + 4 * n) }
        require(bb.int == 0x324E4742) { "pail" }   // "BGN2"
        val pb = ByteArray(bb.int); bb.get(pb); pan = String(pb, Charsets.UTF_8)
        kijun = bb.float; yeonsokKijun = bb.int; swim = bb.int; kan = bb.int
        chang = f(CHANG); melw = f(MEL * (CHANG / 2 + 1))
        repeat(bb.int) {
            val j = bb.int; val co = bb.int; val ci = bb.int; val kh = bb.int; val kw = bb.int; val bi = bb.int; val hw = bb.int
            cheung.add(if (j == 0) Cheung(0, co, ci, kh, kw, f(co * ci * kh * kw), if (bi == 1) f(co) else null, hw == 1) else Cheung(1, 0, 0, kh, kw, FloatArray(0), null, false))
        }
        mn = f(TEUK); sd = f(TEUK)
        repeat(bb.int) {
            val h = bb.int; val n = bb.int
            gareum.add(Gareum(h, f(h * TEUK), f(h), f(h * h * 3), f(h), f(h * h * 3), f(h), f(n * h * (kan - 4)), f(n), f(3 * n), f(3)))
        }
        siheomSori = ShortArray(bb.int); for (i in siheomSori.indices) siheomSori[i] = bb.short
        siheomGab = f(bb.int)
    }

    // 창을 곱해 둔 푸리에 셈 자리
    private val re = FloatArray(CHANG)
    private val im = FloatArray(CHANG)
    private val him = FloatArray(CHANG / 2 + 1)
    private val cosP = FloatArray(CHANG / 2) { kotlin.math.cos(2 * Math.PI * it / CHANG).toFloat() }
    private val sinP = FloatArray(CHANG / 2) { kotlin.math.sin(2 * Math.PI * it / CHANG).toFloat() }
    private var sori = FloatArray(0)
    private val keun = FloatArray(200) { -200f }   // 지난 2초 칸마다 가장 큰 멜 값 — 바닥을 거기서 80 아래로
    private var keunI = 0
    private val teuk = ArrayList<FloatArray>()
    private var yeonsok = 0
    private var swimNam = 0

    /** 새 귀를 열 때 — 앞소리를 잊음 */
    fun choGihwa() {
        sori = FloatArray(0); keun.fill(-200f); keunI = 0; teuk.clear(); yeonsok = 0; swimNam = 0
        cheung.forEach { it.moa.clear() }
    }

    private fun puri() {
        // 비트 뒤집기 + 나비 셈
        var j = 0
        for (i in 1 until CHANG) {
            var b = CHANG shr 1
            while (j and b != 0) { j = j xor b; b = b shr 1 }
            j = j xor b
            if (i < j) { val t = re[i]; re[i] = re[j]; re[j] = t; val u = im[i]; im[i] = im[j]; im[j] = u }
        }
        var n = 2
        while (n <= CHANG) {
            val st = CHANG / n; val h = n / 2
            var s = 0
            while (s < CHANG) {
                for (k in 0 until h) {
                    val c = cosP[k * st]; val d = -sinP[k * st]
                    val a = s + k; val b = a + h
                    val xr = re[b] * c - im[b] * d; val xi = re[b] * d + im[b] * c
                    re[b] = re[a] - xr; im[b] = im[a] - xi; re[a] += xr; im[a] += xi
                }
                s += n
            }
            n = n shl 1
        }
    }

    private fun mel(x: FloatArray, o: Int): FloatArray {
        for (i in 0 until CHANG) { re[i] = x[o + i] * 32767f * chang[i]; im[i] = 0f }
        puri()
        val nb = CHANG / 2 + 1
        for (k in 0 until nb) him[k] = re[k] * re[k] + im[k] * im[k]
        val m = FloatArray(MEL)
        var mx = -200f
        for (c in 0 until MEL) {
            var s = 0f
            for (k in 0 until nb) s += melw[c * nb + k] * him[k]
            m[c] = (10.0 * kotlin.math.log10(maxOf(s, 1e-10f).toDouble())).toFloat()
            if (m[c] > mx) mx = m[c]
        }
        keun[keunI] = mx; keunI = (keunI + 1) % keun.size
        var g = -200f; for (v in keun) if (v > g) g = v
        for (c in 0 until MEL) m[c] = maxOf(m[c], g - 80f) / 10f + 2f
        return m
    }

    /** 한 칸을 l 층에 넣음 — 다음 층으로 넘길 값이 생기면 이어서, 맨 끝이면 특징 96칸을 돌려줌 */
    private fun neoki(l0: Int, x0: FloatArray): FloatArray? {
        var l = l0; var x = x0
        while (l < cheung.size) {
            val c = cheung[l]
            if (c.jong == 1) {
                if (c.kh == 2) { c.moa.add(x); if (c.moa.size < 2) return null }
                val ch = galrae(l); val pok = x.size / ch; val np = pok / 2
                val y = FloatArray(np * ch) { -1e30f }
                val dul = if (c.kh == 2) c.moa.toList() else listOf(x)
                for (z in dul) for (p in 0 until np) for (q in 0 until ch) {
                    val v = maxOf(z[2 * p * ch + q], z[(2 * p + 1) * ch + q]); if (v > y[p * ch + q]) y[p * ch + q] = v
                }
                c.moa.clear(); x = y
            } else {
                if (c.kh == 3) { c.moa.add(x); if (c.moa.size < 3) return null }
                val pok = x.size / c.cin; val y = FloatArray(pok * c.cout)
                val jul = if (c.kh == 3) c.moa else listOf(x)
                val pad = c.kw / 2
                // 무게는 [시간][폭][들어옴][나감] 차례 — 나가는 갈래끼리 이웃해 빠름
                for (p in 0 until pok) {
                    val yo = p * c.cout
                    c.b?.let { for (q in 0 until c.cout) y[yo + q] = it[q] }
                    for (t in 0 until c.kh) { val z = jul[t]
                        for (f in 0 until c.kw) { val pp = p + f - pad; if (pp < 0 || pp >= pok) continue
                            val wo0 = (t * c.kw + f) * c.cin * c.cout
                            for (i in 0 until c.cin) { val v = z[pp * c.cin + i]; val wo = wo0 + i * c.cout
                                for (q in 0 until c.cout) y[yo + q] += v * c.w[wo + q] } } }
                }
                if (c.hwal) for (i in y.indices) { val v = y[i]; y[i] = maxOf(if (v < 0) v * 0.2f else v, -0.4f) }
                if (c.kh == 3) c.moa.removeAt(0)
                x = y
            }
            l += 1
        }
        return x
    }
    /** l 층 앞에서 갈래 수 */
    private fun galrae(l: Int): Int { var i = l - 1; while (i >= 0) { if (cheung[i].jong == 0) return cheung[i].cout; i -= 1 }; return 1 }

    private fun gyeop(x: Array<FloatArray>, w: FloatArray, b: FloatArray, cin: Int, h: Int, k: Int): Array<FloatArray> =
        Array(x.size - k + 1) { t -> FloatArray(h) { o -> var s = b[o]; for (i in 0 until cin) for (j in 0 until k) s += w[(o * cin + i) * k + j] * x[t + j][i]; maxOf(s, 0f) } }

    private fun pandan(): FloatArray {
        val x = Array(kan) { t -> FloatArray(TEUK) { (teuk[t][it] - mn[it]) / sd[it] } }
        val p = FloatArray(3)
        for (g in gareum) {
            val a = gyeop(gyeop(gyeop(x, g.w1, g.b1, TEUK, g.h, 1), g.w2, g.b2, g.h, g.h, 3), g.w3, g.b3, g.h, g.h, 3)
            val n = g.b4.size; val v = FloatArray(g.h * a.size)
            for (i in 0 until g.h) for (t in a.indices) v[i * a.size + t] = a[t][i]
            val y = FloatArray(n) { o -> var s = g.b4[o]; for (i in v.indices) s += g.w4[o * v.size + i] * v[i]; maxOf(s, 0f) }
            val z = FloatArray(3) { o -> var s = g.b5[o]; for (i in 0 until n) s += g.w5[o * n + i] * y[i]; s }
            val m = z.max(); val e = FloatArray(3) { kotlin.math.exp((z[it] - m).toDouble()).toFloat() }; val h = e.sum()
            for (i in 0 until 3) p[i] += e[i] / h / gareum.size
        }
        return p
    }

    /** 16kHz 소리(-1~1)를 받음 → 이번에 나온 판단들(없음·하이 길눈·길눈아). 부름이면 bureum 에 갈래(1·2)와 값 */
    fun sori(x: FloatArray, n: Int = x.size, bureum: ((Int, Float) -> Unit)? = null): List<FloatArray> {
        val s = FloatArray(sori.size + n); sori.copyInto(s); x.copyInto(s, sori.size, 0, n)
        val nae = ArrayList<FloatArray>()
        var o = 0
        while (s.size - o >= CHANG) {
            val e = neoki(0, mel(s, o)); o += GEOREUM
            if (e == null) continue
            teuk.add(e); if (teuk.size > kan) teuk.removeAt(0)
            if (teuk.size < kan) continue
            val p = pandan(); nae.add(p)
            if (swimNam > 0) swimNam -= 1
            if (p[1] + p[2] >= kijun) yeonsok += 1 else yeonsok = 0
            if (yeonsok >= yeonsokKijun && swimNam == 0) { yeonsok = 0; swimNam = swim; bureum?.invoke(if (p[1] >= p[2]) 1 else 2, p[1] + p[2]) }
        }
        sori = s.copyOfRange(o, s.size)
        return nae
    }
}
