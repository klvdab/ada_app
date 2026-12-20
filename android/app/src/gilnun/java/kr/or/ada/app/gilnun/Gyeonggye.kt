// 2.514.0 (261220, 이사장님 21시 37분, 아이폰 Gyeonggye.swift와 같음) 전국 시·군·구 경계(assets/sigungu.bin) — 인터넷 없이 지금 지역을 곧바로 앎
package kr.or.ada.app.gilnun

object Gyeonggye {
    private class Goli(val x: IntArray, val y: IntArray)
    private class Gu(val sido: String, val ireum: String, val goli: List<Goli>, val x0: Int, val y0: Int, val x1: Int, val y1: Int)
    /** 앱이 경계 자료를 읽는 법을 채움 */
    var ilgeum: (() -> ByteArray?)? = null
    private var deul: List<Gu>? = null

    private fun pulgi(b: ByteArray): List<Gu> {
        var i = 0
        fun u8(): Int { i += 1; return b[i - 1].toInt() and 255 }
        fun u16(): Int { val a = u8(); return a or (u8() shl 8) }
        fun i16(): Int = u16().toShort().toInt()
        fun i32(): Int { val a = u16(); return a or (u16() shl 16) }
        fun geul(n: Int): String { i += n; return String(b, i - n, n, Charsets.UTF_8) }
        val sn = u8()
        val sd = ArrayList<String>()
        for (q in 0 until sn) { val n = u8(); sd.add(geul(n)) }
        val l = ArrayList<Gu>()
        val gn = u16()
        for (q in 0 until gn) {
            val s = sd[u8()]
            val nn = u8()
            val nm = geul(nn)
            val gl = ArrayList<Goli>()
            var x0 = Int.MAX_VALUE; var y0 = Int.MAX_VALUE; var x1 = Int.MIN_VALUE; var y1 = Int.MIN_VALUE
            val rn = u16()
            for (w in 0 until rn) {
                val n = u16()
                val xs = IntArray(n); val ys = IntArray(n)
                xs[0] = i32(); ys[0] = i32()
                for (k in 1 until n) { xs[k] = xs[k - 1] + i16(); ys[k] = ys[k - 1] + i16() }
                for (k in 0 until n) { x0 = minOf(x0, xs[k]); x1 = maxOf(x1, xs[k]); y0 = minOf(y0, ys[k]); y1 = maxOf(y1, ys[k]) }
                gl.add(Goli(xs, ys))
            }
            l.add(Gu(s, nm, gl, x0, y0, x1, y1))
        }
        return l
    }

    class Jy(val la: Double, val lo: Double, val matna: (Double, Double) -> Boolean)
    /** 「부산」「경기도」「수원」「해남군」 같은 지역 이름(아이폰 ireumChatgi와 같음) */
    fun ireumChatgi(w: String): List<Jy> {
        chatgi(37.5, 127.0)   // 자료를 읽어 둠
        val dl = deul ?: return emptyList()
        if (w.length < 2) return emptyList()
        fun gaun(l: List<Gu>) = Pair(l.map { (it.y0 + it.y1) / 2.0 }.average() / 1e5, l.map { (it.x0 + it.x1) / 2.0 }.average() / 1e5)
        val r = ArrayList<Jy>()
        val sd = KolJiyeok.sidoJeongni(if (w.endsWith("시")) w.dropLast(1) else w, emptyList()).let { if (dl.any { g -> g.sido == it }) it else w }
        val a = dl.filter { it.sido == sd }
        if (a.isNotEmpty()) { val c = gaun(a); r.add(Jy(c.first, c.second) { la, lo -> chatgi(la, lo)?.first == sd }) }
        fun mat(n: String) = (n.endsWith("시") || n.endsWith("군")) && (n == w || n.dropLast(1) == w)
        for (s in dl.filter { mat(it.ireum.split(" ")[0]) }.map { it.sido }.toSet()) {
            val c = gaun(dl.filter { it.sido == s && mat(it.ireum.split(" ")[0]) })
            r.add(Jy(c.first, c.second) { la, lo -> chatgi(la, lo)?.let { g -> g.first == s && g.second.firstOrNull()?.let { n -> mat(n) } == true } == true })
        }
        return r
    }

    /** (시·도, [시·군, 구]) — 경계 밖이면 5킬로미터 안의 가장 가까운 곳, 우리나라 밖이면 null */
    @Synchronized
    fun chatgi(la: Double, lo: Double): Pair<String, List<String>>? {
        val dl = deul ?: (try { ilgeum?.invoke()?.let { pulgi(it) } } catch (e: Exception) { null } ?: return null).also { deul = it }
        val px = Math.round(lo * 1e5).toInt(); val py = Math.round(la * 1e5).toInt()
        var dap: Gu? = null
        for (g in dl) {
            if (px < g.x0 || px > g.x1 || py < g.y0 || py > g.y1) continue
            var an = false
            for (r in g.goli) {
                var j = r.x.size - 1
                for (k in r.x.indices) {
                    if ((r.y[k] > py) != (r.y[j] > py) &&
                        px.toDouble() < (r.x[j] - r.x[k]).toDouble() * (py - r.y[k]) / (r.y[j] - r.y[k]) + r.x[k]) an = !an
                    j = k
                }
            }
            if (an) { dap = g; break }
        }
        if (dap == null) {
            val cx = 1.1132 * Math.cos(Math.toRadians(la)); val cy = 1.1132
            var best = 5000.0
            for (g in dl) {
                if (px < g.x0 - 6000 || px > g.x1 + 6000 || py < g.y0 - 5000 || py > g.y1 + 5000) continue
                for (r in g.goli) for (k in r.x.indices) {
                    val d = Math.hypot((r.x[k] - px) * cx, (r.y[k] - py) * cy)
                    if (d < best) { best = d; dap = g }
                }
            }
        }
        return dap?.let { Pair(it.sido, if (it.ireum.isEmpty()) emptyList() else it.ireum.split(" ")) }
    }
}
