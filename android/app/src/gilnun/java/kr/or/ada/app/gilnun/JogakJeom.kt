package kr.or.ada.app.gilnun

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

/** 조각 점지도 — 계신 곳 이름으로 점지도 가운데부터 들어가기 1.0 (2.516.18, 이사장님 12-31 01시 10분 말씀, 01시 34분 「1」)
 *  점지도는 시작점에서만 출발하는 길이 아님. 말씀하신 곳이 모두 몇 미터 가운데 몇 미터 자리인지 찾아 거기서부터 안내함.
 *  위성은 쓰지 않음. 여기에는 말 알아듣기와 자리 고르기만 둠. 아이폰 JogakJeom.swift 와 똑같이 고칠 것 */
object JogakJeom {
    const val SIJAK = -1
    const val KKEUT = -2
    data class Garae(val si: Int, val ireum: String)
    data class Pyo(val i: Int, val ireum: String, val s: Double, val garae: List<Garae>)
    /** i 표시 차례(시작점 -1, 끝 -2), ireum 들려 드릴 이름, s 길 위 거리(미터), mal 알아들을 이름들 */
    data class Got(val i: Int, val ireum: String, val s: Double, val mal: List<String>)
    enum class Gal { GOT, MOREUM, GEOKKURO, EOPSEUM }
    data class Dap(val gal: Gal, val got: List<Got> = emptyList())

    fun norm(t: String): String {
        var z = t.lowercase()
        for (c in listOf(" ", ".", ",", "!", "?", "~", "-")) z = z.replace(c, "")
        return z
    }

    /** 점지도에서 이름으로 찾을 수 있는 곳들 — 양쪽 끝, 옆으로 갈라지는 길 이름이 있는 갈림길, 버스 정류장·지하철 출입구 */
    fun gotDeul(pyo: List<Pyo>, from: String, to: String, last: Double): List<Got> {
        val r = ArrayList<Got>()
        if (from.isNotEmpty()) r.add(Got(SIJAK, from, 0.0, byeolmyeong(from)))
        for (p in pyo) {
            val im = p.garae.filter { it.si in listOf(2, 3, 4, 8, 9, 10) && it.ireum.isNotEmpty() }.map { it.ireum }.distinct()
            if (im.isNotEmpty()) r.add(Got(p.i, im.joinToString(", ") + " 갈림길", p.s, im.map { norm(it) }))
            else if (p.ireum.contains("버스 정류장") || p.ireum.contains("지하철 출입구"))
                r.add(Got(p.i, p.ireum, p.s, listOf(norm(if (p.ireum.contains("버스")) "정류장" else "지하철출입구"))))
        }
        if (to.isNotEmpty()) r.add(Got(KKEUT, to, last, byeolmyeong(to)))
        return r
    }

    /** 「제기동역 2번출구」는 「제기동역」으로도, 「LVD서울센터」는 「센터」로도 */
    fun byeolmyeong(t: String): List<String> {
        val n = norm(t)
        val r = arrayListOf(n)
        Regex("[0-9]+번?출구$").find(n)?.let { if (it.range.first > 0) r.add(n.substring(0, it.range.first)) }
        if (n.endsWith("센터")) r.add("센터")
        return r.filter { it.length >= 2 }
    }

    /** mutneun 「계신 곳 이름을 말씀해 주십시오」라고 여쭌 뒤인가(그때는 이름만 말씀하셔도 받음) */
    fun dap(z0: String, gots: List<Got>, mutneun: Boolean): Dap? {
        var z = norm(z0)
        for (a in listOf("길눈아", "하이길눈")) z = z.removePrefix(a)
        if (z.length < 2 || z.length > 24) return null
        if (mutneun) {
            if (listOf("몰라", "모르", "모름", "글쎄").any { z.contains(it) }) return Dap(Gal.MOREUM)
            if (z.contains("거꾸로") || z.contains("반대로")) return Dap(Gal.GEOKKURO)
        }
        if (listOf("어디", "뭐", "무엇", "무슨", "문제", "찾", "까지", "가자", "가줘", "가는", "갈래", "얼마", "몇", "담아", "저장", "기억", "아니", "못", "전화", "예약", "알려", "설명", "바꿔", "남았", "멀었", "있어", "있나", "탈", "언제").any { z.contains(it) }
            && !z.endsWith("에있어") && !z.endsWith("에있어요")) return null
        val kkeutmal = listOf("이야", "야", "입니다", "이에요", "예요", "에요", "이요", "이다", "앞", "왔어", "왔다", "에있어", "에있어요", "갈림길", "사거리")
        if (!(mutneun || listOf("여기", "지금").any { z.startsWith(it) } || kkeutmal.any { z.endsWith(it) })) return null
        if (mutneun) {
            if (listOf("시작점", "출발점", "시작하는곳", "처음").any { z.contains(it) }) gots.firstOrNull { it.i == SIJAK }?.let { return Dap(Gal.GOT, listOf(it)) }
            if (listOf("도착점", "끝점", "종점").any { z.contains(it) }) gots.firstOrNull { it.i == KKEUT }?.let { return Dap(Gal.GOT, listOf(it)) }
        }
        var gin = 0
        val r = ArrayList<Got>()
        for (g in gots) {
            var b = 0
            for (k in g.mal) if (k.length > b && deureotda(z, k)) b = k.length
            if (b == 0) continue
            if (b > gin) { gin = b; r.clear(); r.add(g) } else if (b == gin) r.add(g)
        }
        if (r.isNotEmpty()) return Dap(Gal.GOT, r)
        // 여쭌 뒤에 이름처럼 말씀하셨는데 이 점지도에 없는 곳
        if (mutneun && z.length <= 16 && kkeutmal.any { z.endsWith(it) } && !z.startsWith("그")) return Dap(Gal.EOPSEUM)
        return null
    }

    /** 「고산자로」가 「고산자로38길」 안에 든 것은 그 이름으로 보지 않음(뒤에 숫자가 이어지면 다른 길) */
    private fun deureotda(z: String, k: String): Boolean {
        var from = 0
        while (true) {
            val x = z.indexOf(k, from)
            if (x < 0) return false
            val e = x + k.length
            if (e >= z.length || z[e] !in '0'..'9') return true
            from = e
        }
    }

    /** 두 방향이 거의 반대인가 — a 지금 폰이 향한 쪽, b 그 자리를 그린 분들이 향했던 쪽들(도). 나침반은 서른 도쯤 틀리므로 넉넉히 120도 넘을 때만 */
    fun bandae(a: Double, b: List<Double>): Boolean {
        if (b.size < 3) return false
        val x = b.sumOf { sin(it * PI / 180) }; val y = b.sumOf { cos(it * PI / 180) }
        if (sqrt(x * x + y * y) < b.size * 0.7) return false   // 그 둘레에서 길이 꺾여 방향이 고르지 않음
        var d = (a - atan2(x, y) * 180 / PI) % 360
        if (d > 180) d -= 360
        if (d < -180) d += 360
        return abs(d) > 120
    }
}
