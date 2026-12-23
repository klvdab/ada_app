// 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 차·버스에서 내려 걷고 계신가
//   막힌 차 안에서 폰이 흔들린 것과 가르려고 네 가지가 모두 맞아야 함(1분 동안):
//   걸음이 50걸음 넘게 늘고, 자리가 실제로 25~150미터 옮겨 가고, 빠르기가 줄곧 초속 2.5미터 아래이고, 움직임 감지기가 걷기로 15초 넘게 봄
package kr.or.ada.app.gilnun

class NaerimPandan {
    private class Jul(val t: Double, val la: Double, val lo: Double, val g: Int)
    private val jul = ArrayList<Jul>()

    fun biugi() { jul.clear() }

    fun neoki(t: Double, la: Double, lo: Double, sokdo: Double, georeum: Int, geotgi: Boolean): Boolean {
        if (sokdo >= 2.5) { jul.clear(); return false }
        val m0 = jul.lastOrNull()
        if (m0 != null && (t - m0.t > 40 || georeum < m0.g)) jul.clear()
        jul.add(Jul(t, la, lo, georeum))
        while (jul.size > 1 && t - jul[1].t >= 60) jul.removeAt(0)
        val a = jul[0]
        if (!geotgi || t - a.t < 60 || georeum - a.g < 50) return false
        val m = geori(a.la, a.lo, la, lo)
        if (m < 25 || m > 150 * maxOf(1.0, (t - a.t) / 60)) return false
        jul.clear()
        return true
    }

    companion object {
        fun geori(a: Double, b: Double, c: Double, d: Double): Double {
            val y = (c - a) * 111195; val x = (d - b) * 111195 * Math.cos((a + c) / 2 * Math.PI / 180)
            return Math.sqrt(x * x + y * y)
        }
    }
}
