// 안드로이드 길눈 2.515.0 (빌드 261223-A142, 대클, 이사장님 승인 「그래. 애써보자」 — 아이폰 Gilnun/BureumGamji.swift 와 같은 셈) 부름말 감지기의 셈만 따로
//   안드로이드 것을 하나도 쓰지 않아 작업 공간에서도 돌려 파이썬 본보기(tools/bureum_gamji/pon_heullim.py)와 값을 대조할 수 있음.
//   칸이 하나 들어올 때마다 합성곱 세 층의 새 값만 셈, 3칸(0.03초)마다 「없음 / 하이 길눈 / 길눈아」 판단.
package kr.or.ada.app.gilnun

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.sin

class BureumGamjiSem(
    private val w1: FloatArray, private val b1: FloatArray, private val w2: FloatArray, private val b2: FloatArray,
    private val w3: FloatArray, private val b3: FloatArray, private val d: FloatArray, private val db: FloatArray,
    private val mn: FloatArray, private val sd: FloatArray, private val melw: FloatArray,
    val kijun: Float, val yeonsokKijun: Int, val georeumPan: Int,
) {
    companion object {
        const val CHANG = 400; const val GEOREUM = 160; const val NFFT = 512; const val MEL = 40; const val KAN = 98; const val C = 64
        const val BIN = NFFT / 2 + 1
        val GALLAE = arrayOf("eopseum", "hai", "gilnuna")
    }

    /** 무게 크기가 맞는가 */
    val bareun: Boolean = w1.size == C * MEL * 5 && w2.size == C * C * 5 && w3.size == C * C * 5 && b1.size == C && b2.size == C && b3.size == C &&
        d.size == 3 * C && db.size == 3 && mn.size == MEL && sd.size == MEL && melw.size == MEL * BIN

    // 창(한)을 미리 곱한 실수·허수 판 — 본보기 COS·SIN 과 같음
    private val cosP = FloatArray(BIN * CHANG)
    private val sinP = FloatArray(BIN * CHANG)
    init {
        for (n in 0 until CHANG) {
            val han = 0.5 - 0.5 * cos(2 * PI * n / CHANG)
            for (k in 0 until BIN) {
                val a = 2 * PI * ((k * n) % NFFT) / NFFT
                cosP[k * CHANG + n] = (cos(a) * han).toFloat()
                sinP[k * CHANG + n] = (sin(a) * han).toFloat()
            }
        }
    }

    private var sori = FloatArray(0)
    private val f = ArrayList<FloatArray>(); private val h1 = ArrayList<FloatArray>(); private val h2 = ArrayList<FloatArray>(); private val h3 = ArrayList<FloatArray>()
    var kan = 0; private set
    private var yeonsok = 0
    private var last = 0
    private var swimKkaji = 0

    fun choGihwa() { sori = FloatArray(0); f.clear(); h1.clear(); h2.clear(); h3.clear(); kan = 0; yeonsok = 0; last = 0; swimKkaji = 0 }

    private fun cheung(w: FloatArray, b: FloatArray, v: FloatArray): FloatArray {
        val n = v.size
        val y = FloatArray(C)
        for (o in 0 until C) {
            var s = b[o]; val base = o * n
            for (i in 0 until n) s += w[base + i] * v[i]
            y[o] = if (s < 0f) 0f else s
        }
        return y
    }

    /** 층 값 여럿(오래된 것부터, 간격 dil)을 [i*5+k] 차례로 펼침 */
    private fun pyeolchigi(a: ArrayList<FloatArray>, dil: Int): FloatArray {
        val n = a.size; val ch = a[0].size
        val v = FloatArray(ch * 5)
        for (k in 0 until 5) { val s = a[n - 1 - (4 - k) * dil]; for (i in 0 until ch) v[i * 5 + k] = s[i] }
        return v
    }

    private fun kanNeoki(fr: FloatArray) {
        f.add(fr); kan += 1
        if (f.size >= 5) h1.add(cheung(w1, b1, pyeolchigi(f, 1)))
        if (h1.size >= 9) h2.add(cheung(w2, b2, pyeolchigi(h1, 2)))
        if (h2.size >= 17) h3.add(cheung(w3, b3, pyeolchigi(h2, 4)))
        for (a in arrayOf(f, h1, h2, h3)) if (a.size > 120) a.subList(0, a.size - 120).clear()
    }

    private fun pandan(): FloatArray? {
        if (kan < KAN) return null
        val n = KAN - 28
        if (h3.size < n) return null
        val m = FloatArray(C) { -Float.MAX_VALUE }
        for (j in h3.size - n until h3.size) { val s = h3[j]; for (i in 0 until C) if (s[i] > m[i]) m[i] = s[i] }
        val z = FloatArray(3)
        for (c in 0 until 3) { var s = db[c]; for (i in 0 until C) s += d[c * C + i] * m[i]; z[c] = s }
        val zm = maxOf(z[0], z[1], z[2])
        val e = FloatArray(3) { exp(z[it] - zm) }
        val s = e[0] + e[1] + e[2]
        return FloatArray(3) { e[it] / s }
    }

    /** 16kHz 소리 → 칸 → 3칸마다 판단. 알아들으면 bureum(갈래, 확률) 을 부름. 판단을 모두 돌려줌(스스로 대조용) */
    fun soriNeoki(x16: FloatArray, bureum: ((String, Float) -> Unit)? = null): List<Pair<Int, FloatArray>> {
        val nae = ArrayList<Pair<Int, FloatArray>>()
        val s = FloatArray(sori.size + x16.size); System.arraycopy(sori, 0, s, 0, sori.size); System.arraycopy(x16, 0, s, sori.size, x16.size)
        val re = FloatArray(BIN); val im = FloatArray(BIN); val p = FloatArray(BIN)
        var s0 = 0
        while (s.size - s0 >= CHANG) {
            for (k in 0 until BIN) {
                var a = 0f; var b = 0f; val base = k * CHANG
                for (n in 0 until CHANG) { val v = s[s0 + n]; a += cosP[base + n] * v; b += sinP[base + n] * v }
                re[k] = a; im[k] = b; p[k] = a * a + b * b
            }
            val fr = FloatArray(MEL)
            for (i in 0 until MEL) {
                var l = 0f; val base = i * BIN
                for (k in 0 until BIN) l += melw[base + k] * p[k]
                fr[i] = (ln(l + 1e-6f) - mn[i]) / sd[i]
            }
            kanNeoki(fr)
            s0 += GEOREUM
            if (kan >= KAN && (kan - KAN) % georeumPan == 0) {
                val pr = pandan()
                if (pr != null) { nae.add((kan - 1) to pr); if (bureum != null) palbyeol(pr, bureum) }
            }
        }
        sori = s.copyOfRange(s0, s.size)
        return nae
    }

    /** 본보기 heullyeo_bogi 와 같은 잣대 — 같은 갈래가 기준을 두 번 잇달아 넘으면 알아들음, 그 뒤 1.5초 쉼 */
    private fun palbyeol(pr: FloatArray, bureum: (String, Float) -> Unit) {
        val g = if (pr[1] >= pr[2]) 1 else 2
        if (pr[g] >= kijun && (yeonsok == 0 || g == last)) { yeonsok += 1; last = g } else yeonsok = 0
        if (yeonsok < yeonsokKijun || kan < swimKkaji) return
        yeonsok = 0; swimKkaji = kan + 150
        bureum(GALLAE[g], pr[g])
    }
}
