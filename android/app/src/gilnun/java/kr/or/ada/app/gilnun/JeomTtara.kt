package kr.or.ada.app.gilnun

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * 점지도 따라가기 셈 1.0 (2.509.0, 261219 — 12-19 제기동 첫 점검 뒤 이사장님 승인 21시 23분 「그래」). 아이폰 JeomTtara.swift 와 똑같이 고칠 것
 *   위성을 쓰지 않음. 걸음 한 번마다 「지금 점지도의 어디쯤이실까」를 사백 가지로 함께 짐작하고,
 *   몸이 돈 모양이 점지도의 꺾임·굽음과 맞는 짐작만 남김. 그러면서 그분의 보폭과 폰이 놓인 방향도 저절로 맞춰짐.
 *   옛 셈은 방향이 여섯 걸음 어긋나면 걸음 셈을 멈추어, 꺾이는 곳을 지나면 영영 멈춰 있었음(12-19 한 폰은 784걸음 동안 128미터에 멈춤).
 *   여기에는 셈만 둠 — 폰 없이도 시험할 수 있게(tools/ttara_sihum)
 *
 * bang 점지도 길 위 1미터마다의 나아갈 방향(도), jaenBopok 재신 보폭(미터, 재지 않으셨으면 null), sijak 걷기를 시작하는 자리(길 위 거리, 미터)
 */
class JeomTtara(bang: DoubleArray, jaenBopok: Double?, sijak: Double = 0.0, ssi: Long = 88172645463325252L) {
    companion object {
        const val SU = 400
        private const val SIG = 18.0      // 걷는 몸 방향의 흔들림(도)
        private const val MUGE = 0.07     // 한 걸음의 방향을 얼마나 믿는가(이어진 걸음은 서로 닮아 낮게)
        private const val DOLLIM = 0.0015 // 한 걸음마다 폰이 주머니·손에서 돌아갈 가망(폰이 놓인 자세는 그대로일 때)
        private const val DOLLIM_JASE = 0.15   // 폰이 놓인 자세(위아래)가 막 바뀌었을 때 — 몸이 아니라 폰이 움직인 것
        private const val DWIDOL = 0.95   // 방향이 거의 반대로 바뀌었을 때 몸이 돌아서신 것으로 볼 가망
        private const val DORA = 0.0003   // 한 걸음마다 걷는 분이 돌아서실 가망
        private const val HEOT = 0.07     // 나아가지 않는 헛걸음

        fun chai(a: Double, b: Double): Double { var d = (a - b + 540) % 360; if (d < 0) d += 360; return d - 180 }

        /** 점(길 위 거리, 동쪽, 북쪽 — 미터)을 1미터 간격의 고른 방향으로(앞뒤 4미터를 고름) */
        fun bangPyo(nu: List<Double>, x: List<Double>, y: List<Double>): DoubleArray {
            val last = nu.lastOrNull() ?: 0.0
            fun jari(s0: Double): Pair<Double, Double> {
                val s = s0.coerceIn(0.0, last)
                var lo = 0; var hi = nu.size - 1
                while (hi - lo > 1) { val m = (lo + hi) / 2; if (nu[m] <= s) lo = m else hi = m }
                val f = if (nu[hi] > nu[lo]) (s - nu[lo]) / (nu[hi] - nu[lo]) else 0.0
                return Pair(x[lo] + (x[hi] - x[lo]) * f, y[lo] + (y[hi] - y[lo]) * f)
            }
            val out = DoubleArray(last.toInt() + 1)
            var ap = 0.0
            for (i in out.indices) {
                val a = jari(i - 4.0); val b = jari(i + 4.0)
                val dx = b.first - a.first; val dy = b.second - a.second
                if (dx * dx + dy * dy > 0.25) ap = atan2(dx, dy) * 180 / PI   // 되돌아가는 자리에서는 앞 방향을 이어 씀
                out[i] = ap
            }
            return out
        }
    }

    private val d = bang
    private val kkeut = (bang.size - 1).toDouble()
    private var s = DoubleArray(SU)
    private var b = DoubleArray(SU)
    private var o = DoubleArray(SU)
    private var go = BooleanArray(SU)
    private var dw = BooleanArray(SU)
    private val w = DoubleArray(SU) { 1.0 / SU }
    private var x = ssi

    var su = 0; private set
    /** 지금 자리(미터) */
    var jari = sijak; private set
    /** 자리의 폭 — 짐작 열에 여덟이 드는 너비(미터). 넓을수록 자신이 없음 */
    var pok = 0.0; private set
    /** 걸으시는 동안 맞춰진 그분의 보폭(미터) */
    var bopok = jaenBopok ?: 0.55; private set
    /** 돌아서서 출발 쪽으로 걷고 계신가 */
    var dwiro = false; private set
    /** 도착하셨다고 볼 수 있는가 */
    var dochak = false; private set
    /** 걷기 시작하셨는가(출발 자리 서성임이 끝났는가) */
    var geonneun = false; private set
    /** 몸 각도(자이로 누계)에서 빼면 점지도 방향이 되는 값 */
    var eogeut = 0.0; private set

    private fun u(): Double {
        x = x xor (x shl 13); x = x xor (x ushr 7); x = x xor (x shl 17)
        return (x ushr 11).toDouble() * 1.1102230246251565e-16
    }
    private fun g(): Double = sqrt(-2 * ln(u() + 1e-300)) * cos(2 * PI * u())
    private fun bangAt(v: Double, dwi: Boolean): Double {
        val a = d[v.toInt().coerceIn(0, d.size - 1)]
        return if (dwi) a + 180 else a
    }

    init {
        for (i in 0 until SU) {
            s[i] = (sijak + (if (sijak > 0) 3 * g() else 0.0)).coerceIn(0.0, kkeut)
            b[i] = if (jaenBopok != null) jaenBopok * (1 + 0.06 * g()) else 0.38 + 0.36 * u()
        }
    }

    /** 한 걸음 — h 몸이 돈 각도의 누계(도, 오른쪽이 +), jase 폰이 놓인 자세가 막 바뀌었는가(주머니에서 넘어짐·손에 꺼내 듦) */
    fun georeum(h: Double, jase: Boolean = false) {
        su += 1
        val dol = if (jase) DOLLIM_JASE else DOLLIM
        var hap = 0.0
        for (i in 0 until SU) {
            var lk = 0.12
            if (!go[i] && u() < 0.04) { go[i] = true; o[i] = h - bangAt(s[i], false) + 10 * g() }   // 출발 자리에서 서성이시는 걸음은 세지 않음
            if (go[i]) {
                if (u() < DORA) dw[i] = !dw[i]
                if (u() > HEOT) s[i] += (if (dw[i]) -1 else 1) * b[i] * (1 + 0.08 * g())
                b[i] = (b[i] * (1 + 0.003 * g())).coerceIn(0.2, 1.1)
                s[i] = s[i].coerceIn(0.0, kkeut)
                o[i] += 0.3 * g()
                val bg = bangAt(s[i], dw[i])
                var c = chai(h, bg + o[i])
                if (u() < dol) {
                    if (!jase && abs(c) > 140 && u() < DWIDOL) { dw[i] = !dw[i]; c = chai(h, bangAt(s[i], dw[i]) + o[i]) }   // 거의 반대로 바뀌었으면 폰보다 몸이 돌아서신 것으로 더 봄
                    else { o[i] = h - bg + 14 * g(); c = chai(h, bg + o[i]) }
                }
                lk = 0.93 * exp(-c * c / (2 * SIG * SIG)) + 0.02
            }
            w[i] *= lk.pow(MUGE)
            hap += w[i]
        }
        var je = 0.0
        for (i in 0 until SU) { w[i] /= hap; je += w[i] * w[i] }
        if (1 / je < SU * 0.5 || su % 5 == 0) golla()
        selda()
    }

    /** 만져서 아는 표시에 닿으셨을 때(「여기야」) — 모든 짐작을 그 자리로 모음. 보폭과 방향은 그대로 이어 씀 */
    fun yeogi(v: Double) {
        for (i in 0 until SU) {
            if (!go[i]) { go[i] = true; o[i] = eogeut }
            s[i] = (v + 0.5 * g()).coerceIn(0.0, kkeut)
            w[i] = 1.0 / SU
        }
        selda()
    }

    private fun golla() {
        val ns = DoubleArray(SU); val nb = DoubleArray(SU); val no = DoubleArray(SU)
        val ng = BooleanArray(SU); val nd = BooleanArray(SU)
        var t = u() / SU; var cu = w[0]; var j = 0
        for (i in 0 until SU) {
            while (t > cu && j < SU - 1) { j += 1; cu += w[j] }
            ns[i] = s[j]; nb[i] = b[j]; no[i] = o[j]; ng[i] = go[j]; nd[i] = dw[j]
            t += 1.0 / SU
        }
        s = ns; b = nb; o = no; go = ng; dw = nd
        for (i in 0 until SU) w[i] = 1.0 / SU
    }

    private fun selda() {
        val c = (0 until SU).sortedBy { s[it] }
        var cu = 0.0
        var q1 = -1.0; var q25 = -1.0; var q5 = -1.0; var q9 = -1.0
        var bh = 0.0; var dh = 0.0; var gh = 0.0
        for (i in c) {
            cu += w[i]; bh += w[i] * b[i]
            if (dw[i]) dh += w[i]
            if (go[i]) gh += w[i]
            if (q1 < 0 && cu >= 0.1) q1 = s[i]
            if (q25 < 0 && cu >= 0.25) q25 = s[i]
            if (q5 < 0 && cu >= 0.5) q5 = s[i]
            if (q9 < 0 && cu >= 0.9) q9 = s[i]
        }
        jari = q5; pok = q9 - q1; bopok = bh
        geonneun = gh > 0.8
        if (dh > 0.8) dwiro = true else if (dh < 0.2) dwiro = false
        dochak = gh > 0.9 && !dwiro && q25 >= kkeut - 8
        var sx = 0.0; var sy = 0.0
        for (i in 0 until SU) if (go[i] && abs(s[i] - q5) < 10) { sx += w[i] * sin(o[i] * PI / 180); sy += w[i] * cos(o[i] * PI / 180) }
        if (sx != 0.0 || sy != 0.0) eogeut = atan2(sx, sy) * 180 / PI
    }
}
