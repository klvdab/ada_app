package kr.or.ada.app.gilnun

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot

/** 버스 정류장 점 1.0 (2.516.19, 할일장 대클 114번, 이사장님 2027-01-01 0시 41분 「빨래줄 늘이듯 이어서 쭉 늘이는게 아니야 … 정류장이면 정류장으로, 서는 역이면 서는 역으로 … 단절 시켜 포인트가 되게」)
 *   타신 버스가 서는 정류장을 하나하나 따로 선 점으로 두고, 지금 자리에서 다음 점이 어느 것인지 그때그때 새로 찾음. 정거장 수를 세어 나가지 않음.
 *   그래서 하나를 놓쳐도 다음 자리에서 저절로 맞고, 도중에 타셔도 그 점부터 이어짐. 남은 정거장도 지금 찾은 점에서 다시 셈.
 *   안드로이드 부품을 쓰지 않아 따로 시험함. 아이폰 BeoseuJeom.swift 와 똑같이 고칠 것 */
class BeoseuJeom(val jul: List<List<Jeom>>) {
    class Jeom(val nm: String, val no: String, val lat: Double, val lon: Double)
    /** l 몇째 줄(오가는 방향), k 다음 정류장 차례, m 거기까지 미터 */
    class Got(val l: Int, val k: Int, val m: Double)

    var got: Got? = null
        private set

    private fun chai(a: Double, b: Double): Double { val d = abs(a - b) % 360; return if (d > 180) 360 - d else d }

    /** 지금 자리(head 가는 쪽, 모르면 -1. v 초속 미터)에서 다음 정류장을 찾음 — 못 찾으면 null */
    fun chatgi(la: Double, lo: Double, head: Double, v: Double): Got? {
        val ap = got
        var best: Got? = null
        var bestC = 1e9
        val kx = 111320 * cos(Math.toRadians(la)); val ky = 111320.0
        for ((li, l) in jul.withIndex()) for (k in 1 until l.size) {
            val ax = (l[k - 1].lon - lo) * kx; val ay = (l[k - 1].lat - la) * ky
            val bx = (l[k].lon - lo) * kx; val by = (l[k].lat - la) * ky
            val dx = bx - ax; val dy = by - ay; val g = dx * dx + dy * dy
            val t = if (g < 1) 1.0 else (-(ax * dx + ay * dy) / g).coerceIn(0.0, 1.0)
            val e = hypot(ax + dx * t, ay + dy * t)          // 두 정류장 사이 줄에서 떨어진 거리 — 길이 굽어 있어 넉넉히 봄
            if (e > 450) continue
            var c = e
            if (head >= 0 && v >= 2 && g >= 400) {           // 맞은편 정류장(오는 쪽 버스)을 가림
                val s = chai((Math.toDegrees(Math.atan2(dx, dy)) + 360) % 360, head)
                if (s > 100) c += 400 else if (s > 60) c += 60
            }
            if (ap != null) {
                val dk = k - ap.k
                c += if (ap.l != li) 150 else when (dk) { 0 -> 0; 1, 2 -> 10; in 3..8 -> 30; -1 -> 80; else -> 150 }
            }
            if (c < bestC) { bestC = c; best = Got(li, k, hypot(bx, by)) }
        }
        if (best == null || bestC > 600) return null
        got = best
        return best
    }

    /** 내리실 곳까지 남은 정거장 — 0이면 다음 정류장이 내리실 곳. 지났거나 이 버스에 없으면 null */
    fun nam(g: Got, no: String, la: Double, lo: Double): Int? {
        val l = jul[g.l]
        for (k in g.k until l.size) if (no.isNotEmpty() && l[k].no == no) return k - g.k
        val kx = 111320 * cos(Math.toRadians(la))
        for (k in g.k until l.size) if (hypot((l[k].lon - lo) * kx, (l[k].lat - la) * 111320) <= 60) return k - g.k
        return null
    }
}
