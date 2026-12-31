// 역 맞추기 — 폰이 잡은 자리를 가는 길의 역 자리와 맞대어, 짐작으로 센 역을 앞으로든 뒤로든 바로잡음
// 2.516.7 (261226-A151, 이사장님 12-26) 아이폰 YeokMatchum.swift 와 같은 잣대. 화면·소리와 떨어진 셈만 둠
package kr.or.ada.app.gilnun

import kotlin.math.cos
import kotlin.math.sqrt

class YeokMatchum {
    /** 지나는 역들의 자리(위도, 경도) — 모르는 역은 null */
    var jari: List<Pair<Double, Double>?> = emptyList()
    /** 바로 앞 역에서 그 역까지 걸리는 초 */
    var cho: List<Double> = emptyList()
    private var hwagI = -1
    private var hwagTtae = 0.0
    private var huboK = -9
    private var huboTtae = 0.0
    private var jari0: Triple<Double, Double, Double>? = null

    fun saero(j: List<Pair<Double, Double>?>, c: List<Double>, i: Int, now: Double) {
        jari = j; cho = c; hwagI = i; hwagTtae = now; huboK = -9; jari0 = null
    }

    fun hwagin(i: Int, now: Double) { hwagI = i; hwagTtae = now; huboK = -9 }

    private fun meo(k: Int, la: Double, lo: Double): Double? = jari.getOrNull(k)?.let { geori(la, lo, it.first, it.second) }

    /** 새 자리 — 어느 역인지 확실하면 그 역 번호. i 는 지금 센 역, kkaji 는 넘어서면 안 되는 역(갈아타는 역) */
    fun wichi(la: Double, lo: Double, ochae: Double, now: Double, i: Int, kkaji: Int): Int? {
        if (ochae < 0 || ochae > 300 || jari.isEmpty()) return null
        jari0 = Triple(la, lo, now)
        var k = -1
        var m = GAKKAUM
        for (q in jari.indices) { val d = meo(q, la, lo); if (d != null && d <= m) { m = d; k = q } }
        if (k < 0 || k < hwagI || k > kkaji) return null
        // 열다섯째 과제 역 감지(이사장님 12-31 17시 18분 「지하철역 감지 못하는건 여전하더만」, 두 폰 같음) — 땅속 와이파이 자리는 오차가 150미터를 넘기 일쑤(12-31 잠원 157, 신사 234). 오차를 다 쳐도 그 역이 가장 가까울 때만 300미터까지 받음
        if (ochae > 150 && jari.indices.any { q -> q != k && (meo(q, la, lo)?.let { it - ochae <= m + ochae } ?: false) }) return null
        if (hwagI >= 0 && k > hwagI) {   // 걸릴 수 없는 빠르기로 건너뛴 자리는 받지 않음
            val choso = (hwagI + 1..k).sumOf { cho.getOrNull(it) ?: 100.0 } * 0.45
            if (now - hwagTtae < choso) return null
        }
        if (k == i) { huboK = -9; return k }
        // 센 것과 다르면 3초 넘게 사이를 둔 두 자리가 같은 역이어야 함
        if (huboK == k && now - huboTtae in 3.0..90.0) { huboK = -9; return k }
        if (huboK != k || now - huboTtae > 90) { huboK = k; huboTtae = now }
        return null
    }

    /** 짐작(흔들림·시간)으로 다음 역 n 에 넘겨도 되는가 — jinan: 지난 역 뒤로 지난 초 */
    fun neomgyeodo(n: Int, jinan: Double, gibon: Double, now: Double): Boolean {
        val c = (cho.getOrNull(n) ?: 0.0).let { if (it > 0) it else gibon }
        // 2.516.9 (할일장 대클 7번, 아이폰과 같음) 첫 역이 먼 구간(160초 넘게)이면 첫 역도 0.75
        if (jinan < c * (if (n == 0) (if (c >= 160) 0.75 else 0.5) else 0.75)) return false
        val j = jari0
        if (j != null && now - j.third <= 30) {
            val d = meo(n, j.first, j.second)
            if (d != null && d > MEOLDA && jinan < c * 1.8) return false
        }
        return true
    }

    /** 내리거나 갈아타실 다음 역 n 에 곧 닿는가 — 지난 역을 확인한 뒤 역 사이 걸리는 시간의 3분의 2쯤 */
    fun gotDoch(n: Int, jinan: Double, gibon: Double): Boolean { val c = cho.getOrNull(n)?.takeIf { it > 0 } ?: gibon; return jinan >= c * 0.65 }

    /** 시간만으로 넘길 때 */
    fun siganNeom(n: Int, jinan: Double, gibon: Double, now: Double): Boolean {
        val c = (cho.getOrNull(n) ?: 0.0).let { if (it > 0) it else gibon }
        return jinan > c * 1.35 && neomgyeodo(n, jinan, gibon, now)
    }

    companion object {
        const val GAKKAUM = 300.0
        const val MEOLDA = 600.0

        fun geori(a: Double, b: Double, c: Double, d: Double): Double {
            val y = (c - a) * 111195.0
            val x = (d - b) * 111195.0 * cos((a + c) / 2 * Math.PI / 180)
            return sqrt(x * x + y * y)
        }

        /** 「잠원 교대역이야 교대」처럼 여러 말이 섞였을 때 — 길 위의 역 가운데 맨 뒤에 말씀하신 역 */
        fun malSok(mal: String, yeok: List<String>): Int? {
            val z = mal.replace(" ", "")
            val same = yeok.indexOf(z)
            if (same >= 0) return same
            if (!z.contains("역")) return null
            var bk = -1; var be = -1; var bl = 0
            for ((k, y) in yeok.withIndex()) {
                if (y.length < 2) continue
                val p = z.lastIndexOf(y)
                if (p < 0) continue
                val e = p + y.length
                if (e > be || (e == be && y.length > bl)) { bk = k; be = e; bl = y.length }
            }
            return if (bk >= 0) bk else null
        }
    }
}
