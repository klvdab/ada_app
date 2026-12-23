// 2.515.0 (261223-A143, 이사장님 12-23 15시 2분, 아이폰과 같음) 공간 설명 첫 단계의 셈 — 한 바퀴 도시는 동안 본 물건을 시계 방향마다 모음
package kr.or.ada.app.gilnun

class GongganSem {
    private val pyo = java.util.TreeMap<String, DoubleArray>()
    private val bon = DoubleArray(12)   // 시계 칸마다 본 장면 수(0이 12시)

    /** gak — 처음 보신 쪽이 0도, 3시 쪽이 + */
    fun neoki(gak: Double, ireum: List<String>) {
        val k = Math.floorMod(Math.round(gak / 30).toInt(), 12)
        bon[k] += 1.0
        for (n in ireum.toSet()) pyo.getOrPut(n) { DoubleArray(12) }[k] += 1.0
    }

    private fun sam(v: DoubleArray, k: Int) = v[k] + v[(k + 1) % 12] + v[(k + 11) % 12]

    /** 물건마다 가장 또렷한 방향(멀리 떨어진 곳에 또 있으면 두 곳까지) */
    fun banghyang(): List<List<Pair<String, Double>>> {
        val out = List(12) { ArrayList<Pair<String, Double>>() }
        for ((n, v) in pyo) {
            val nam = ArrayList<Pair<Int, Double>>()
            for (k in 0 until 12) {
                val m = sam(v, k); val b = sam(bon, k)
                // 이웃 칸까지 세 번 넘게, 그 방향을 본 장면의 넷에 하나 넘게 보인 것만
                if (v[k] > 0 && m >= 3 && b > 0 && m / b >= 0.25) nam.add(k to v[k] + 0.4 * (m - v[k]))
            }
            nam.sortWith(compareBy({ -it.second }, { it.first }))
            val a = nam.firstOrNull() ?: continue
            out[a.first].add(n to a.second)
            nam.firstOrNull { val d = kotlin.math.abs(it.first - a.first); minOf(d, 12 - d) >= 3 && it.second >= a.second * 0.5 }?.let { out[it.first].add(n to it.second) }
        }
        return out
    }

    /** goreugi — 한 방향의 이름들에서 넓은 말(가구, 전자 제품)을 덜어 냄 */
    fun mal(goreugi: (List<String>) -> List<String>): String {
        val jogak = ArrayList<String>()
        for ((k, l) in banghyang().withIndex()) {
            val n = goreugi(l.sortedWith(compareBy({ -it.second }, { it.first })).map { it.first }).take(4)
            if (n.isNotEmpty()) jogak.add("${if (k == 0) 12 else k}시 방향에 " + n.joinToString(", "))
        }
        if (jogak.isEmpty()) return ""
        val motBon = listOf(0, 3, 6, 9).filter { sam(bon, it) == 0.0 }.map { "${if (it == 0) 12 else it}시" }
        return jogak.joinToString(". ") + "." + (if (motBon.isEmpty()) "" else " " + motBon.joinToString(", ") + " 방향은 보지 못했습니다.")
    }
}
