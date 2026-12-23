// 2.515.0 (261223-A143, 이사장님 12-23 14시 44분 메타 안경 시험, 아이폰과 같음) 「책자가 부분적으로 보이니까 전체적인 내용을 읽는 기능을 만들어야겠다」
// 여러 장면에서 조금씩 보인 글을 한 쪽으로 모음 — 앞 장면과 겹치는 줄을 찾아 그 앞뒤에 새 줄을 끼움. 단으로 나뉜 쪽은 단마다 차례로.
// 셈만 하고 카메라·말소리는 모름(아이폰 GeulMoa.swift 와 같은 셈, 흉내 시험 tools/geulmoa_sihum)
package kr.or.ada.app.gilnun

class GeulMoa {
    /** 한 줄과 자리(왼쪽 위가 0, 오른쪽 아래가 1) */
    class Kan(val mal: String, val x0: Double, val y0: Double, val x1: Double, val y1: Double)
    private class Jul(var mal: String, var key: String, var beon: Int) {
        val pyo = HashMap<String, Int>().also { it[mal] = beon }
        val jang = HashSet<Int>()
    }
    private val jul = ArrayList<Jul>()
    private var jangBeon = 0
    private fun sae(x: Pair<String, String>, muge: Int) = Jul(x.first, x.second, muge).also { it.jang.add(jangBeon) }
    val su: Int get() = jul.size

    /** 한 장면의 줄들(읽는 차례)을 더하고, 새로 생긴 줄 수를 돌려줌 */
    fun deo(f0: List<String>, muge: Int = 1): Int {
        val f = f0.map { it to ttuk(it) }.filter { it.second.length >= 2 }
        if (f.isEmpty()) return 0
        jangBeon += 1
        val mat = IntArray(f.size) { -1 }
        var ap = -1
        val sseun = HashSet<Int>()
        for (i in f.indices) {
            var go = -1
            for (j in jul.indices) {
                if (j in sseun || !gatda(jul[j].key, f[i].second)) continue
                if (j > ap) { go = j; break }
                if (go < 0) go = j
            }
            if (go >= 0) { mat[i] = go; ap = go; sseun.add(go) }
        }
        for (i in f.indices) if (mat[i] >= 0) pyo(jul[mat[i]], f[i], muge)
        val cheot = mat.indexOfFirst { it >= 0 }
        if (cheot < 0) { for (x in f) jul.add(sae(x, muge)); return f.size }
        // 끼울 자리(그 줄 바로 뒤)마다 모아 뒤에서부터 끼움
        val kkiul = java.util.TreeMap<Int, ArrayList<Jul>>(java.util.Collections.reverseOrder())
        for (i in 0 until cheot) kkiul.getOrPut(mat[cheot] - 1) { ArrayList() }.add(sae(f[i], muge))
        var dwi = mat[cheot]
        for (i in cheot + 1 until f.size) {
            if (mat[i] >= 0) dwi = mat[i] else kkiul.getOrPut(dwi) { ArrayList() }.add(sae(f[i], muge))
        }
        for ((j, l) in kkiul) jul.addAll(j + 1, l)
        return mat.count { it < 0 }
    }

    private fun pyo(j: Jul, x: Pair<String, String>, muge: Int) {
        j.beon += muge
        j.jang.add(jangBeon)
        j.pyo[x.first] = (j.pyo[x.first] ?: 0) + muge
        // 잘리지 않고 길게 보인 것을, 길이가 같으면 여러 번 그렇게 읽힌 것을 씀
        val gil = ttuk(j.mal).length; val sae = x.second.length
        if (sae > gil + 1 || (kotlin.math.abs(sae - gil) <= 1 && (j.pyo[x.first] ?: 0) > (j.pyo[j.mal] ?: 0))) { j.mal = x.first; j.key = x.second }
    }

    /** 모은 글 — 한 번만 스친 줄은 헛글로 보고 뺌(그것뿐이면 그대로) */
    fun gyeolgwa(): List<String> {
        // 가까이 있고 꽤 비슷한데 한 장면에 함께 보인 적이 없으면, 달리 읽힌 같은 줄 — 여러 번 읽힌 쪽만 남김
        //   (「초급은 화요일」·「중급은 목요일」처럼 비슷한 이웃 줄은 한 장면에 함께 보이므로 남음)
        val ppaem = HashSet<Int>()
        for (i in jul.indices) {
            if (i in ppaem) continue
            for (j in i + 1 until minOf(jul.size, i + 6)) {
                if (j in ppaem || jul[i].jang.any { it in jul[j].jang } || !biseut(jul[i].key, jul[j].key)) continue
                if (jul[i].beon >= jul[j].beon) ppaem.add(j) else { ppaem.add(i); break }
            }
        }
        val m = jul.filterIndexed { i, _ -> i !in ppaem }
        return m.filter { it.beon >= 2 }.ifEmpty { m }.map { it.mal }
    }

    companion object {
        fun ttuk(s: String) = s.replace(" ", "").uppercase()

        /** 같은 줄인가 — 똑같거나, 다섯 글자에 한 글자까지만 다르거나, 잘려 보인 토막(네 글자 넘고 긴 것의 열에 넷 넘음) */
        fun gatda(a: String, b: String): Boolean {
            if (a == b) return true
            val gin = if (a.length >= b.length) a else b; val jjal = if (a.length >= b.length) b else a
            if (jjal.length >= 4 && jjal.length * 10 >= gin.length * 4 && gin.contains(jjal)) return true
            if (jjal.length < 5 || gin.length - jjal.length > 2 || a.filter { it.isDigit() } != b.filter { it.isDigit() }) return false
            return dareum(gin, jjal) * 5 <= gin.length
        }

        /** 꽤 비슷한가 — 열 글자에 넷까지 다름, 또는 잘려 보인 것이 거의 들어맞음 */
        fun biseut(a: String, b: String): Boolean {
            val gin = if (a.length >= b.length) a else b; val jjal = if (a.length >= b.length) b else a
            if (jjal.length < 3) return false
            return dareum(gin, jjal) * 10 <= gin.length * 4 || dareum(gin.takeLast(jjal.length), jjal) * 10 <= jjal.length * 3 || dareum(gin.take(jjal.length), jjal) * 10 <= jjal.length * 3
        }

        /** 고쳐야 같아지는 글자 수 */
        private fun dareum(gin: String, jjal: String): Int {
            var ap = IntArray(jjal.length + 1) { it }
            for (i in 1..gin.length) {
                val ji = IntArray(jjal.length + 1); ji[0] = i
                for (j in 1..jjal.length) ji[j] = minOf(ap[j] + 1, ji[j - 1] + 1, ap[j - 1] + (if (gin[i - 1] == jjal[j - 1]) 0 else 1))
                ap = ji
            }
            return ap[jjal.length]
        }

        /** 읽는 차례 — 세로로 빈 틈이 있으면 왼쪽 단부터, 아니면 가장 넓게 벌어진 줄 사이에서 위아래로 나눔 */
        fun charye(l: List<Kan>): List<Kan> {
            if (l.size <= 1) return l
            val nopi = l.map { it.y1 - it.y0 }.sorted()[l.size / 2]
            val gx = l.sortedBy { it.x0 }
            var kkeut = gx[0].x1; var teumX = 0.015; var ix = -1
            for (i in 1 until gx.size) {
                val t = gx[i].x0 - kkeut
                if (t > teumX && i >= 3 && gx.size - i >= 3) { teumX = t; ix = i }
                kkeut = maxOf(kkeut, gx[i].x1)
            }
            if (ix > 0) return charye(gx.subList(0, ix)) + charye(gx.subList(ix, gx.size))
            val gy = l.sortedBy { it.y0 }
            kkeut = gy[0].y1
            var teumY = nopi * 0.7; var iy = -1
            for (i in 1 until gy.size) {
                val t = gy[i].y0 - kkeut
                if (t > teumY) { teumY = t; iy = i }
                kkeut = maxOf(kkeut, gy[i].y1)
            }
            if (iy > 0) return charye(gy.subList(0, iy)) + charye(gy.subList(iy, gy.size))
            // 같은 줄(가운데 높이가 글자 반 높이 안)끼리는 왼쪽부터
            var nam = gy; val out = ArrayList<Kan>()
            while (nam.isNotEmpty()) {
                val g = (nam[0].y0 + nam[0].y1) / 2
                val (hj, da) = nam.partition { kotlin.math.abs((it.y0 + it.y1) / 2 - g) <= nopi * 0.5 }
                out.addAll(hj.sortedBy { it.x0 }); nam = da
            }
            return out
        }
    }
}
