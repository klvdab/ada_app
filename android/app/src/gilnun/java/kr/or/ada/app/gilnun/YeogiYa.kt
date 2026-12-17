package kr.or.ada.app.gilnun

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/** 「여기야」 맞춤 1.0 (2.504.0, 261217-A123, 이사장님 승인 2026-12-17 16시 1분)
 *  만져서 아는 표시에 닿아 「여기야」 하시면 점지도 자리를 그 표시로 맞춤. 말 알아듣기와 표시 고르기만 둠. 아이폰 YeogiYa.swift 와 똑같이 고칠 것 */
object YeogiYa {
    data class Mal(val gal: String, val kkeut: Boolean?)
    data class Pyosi(val i: Int, val ireum: String, val s: Double)

    private val GALLAE: List<Pair<String, List<String>>> = listOf(
        "계단" to listOf("계단"), "엘리베이터" to listOf("엘리베이터", "승강기"), "에스컬레이터" to listOf("에스컬레이터"), "개찰구" to listOf("개찰구"),
        "횡단보도" to listOf("횡단보도", "건널목"), "점자블록" to listOf("점자블록", "점자블럭", "갈림"), "볼라드" to listOf("볼라드"), "경사로" to listOf("경사로"),
        "턱" to listOf("턱"), "문" to listOf("출입문", "문"))

    fun gallae(ireum: String): String? {
        val n = ireum.replace(" ", "")
        if (n.contains("점자블록있음") || n.contains("꺾임") || n.startsWith("승강장문")) return null
        for ((g, mal) in GALLAE) if (g != "문" && g != "턱" && mal.any { n.contains(it) }) return g
        if (n.startsWith("턱")) return "턱"
        if (n == "문" || n.endsWith("출입문") || n.startsWith("문앞")) return "문"
        return null
    }

    fun mal(z0: String): Mal? {
        var z = z0
        for (c in listOf(".", ",", "!", "~")) z = z.replace(c, "")
        if (z.isEmpty() || z.length > 18) return null
        if (listOf("어디", "뭐", "무엇", "문제", "찾", "까지", "가자", "가줘", "얼마", "몇", "담아", "저장", "기억", "걸렸", "아니", "안닿", "못", "?", "역이", "역에", "탔", "내렸", "맞아", "맞나", "인가", "일까").any { z.contains(it) }) return null
        for (a in listOf("길눈아", "하이길눈")) if (z.startsWith(a)) z = z.drop(a.length)
        if (z in listOf("여기야", "여기다", "여기예요", "여기에요", "여기요", "여기입니다", "여기왔어", "여기왔다", "여기닿았어", "여기닿았다", "나여기야", "지금여기야", "닿았어", "닿았다", "닿았습니다", "표시에닿았어", "여기로맞춰", "여기로맞춰줘", "여기맞춰줘")) return Mal("", null)
        val ap = listOf("여기", "지금", "나").any { z.startsWith(it) }
        val dwi = listOf("닿았어", "닿았다", "닿았습니다", "왔어", "왔다", "왔습니다", "로맞춰", "로맞춰줘", "에맞춰", "에맞춰줘").any { z.endsWith(it) }
        if (!ap && !dwi) return null
        if (ap && !dwi) {   // 「여기 계단이야」처럼 표시 이름으로 끝날 때만(「여기 문 닫았다」·「여기 계단 많다」는 아님)
            val k = listOf("입니다", "이에요", "예요", "에요", "이요", "이야", "이다", "야", "다", "요").firstOrNull { z.endsWith(it) } ?: return null
            val m = z.dropLast(k.length)
            if ((GALLAE.flatMap { it.second } + listOf("시작", "끝", "갈림", "끊김", "앞", "이어짐")).none { m.endsWith(it) }) return null
        }
        return ireumMal(z)
    }

    fun ireumMal(z: String): Mal? {
        for ((g, mal) in GALLAE) {
            if (mal.any { z.contains(it) }) {
                if (g == "문" && (z.contains("승강장문") || z.contains("문자") || z.contains("신문"))) continue
                return Mal(g, if (z.contains("끝")) true else if (z.contains("시작")) false else null)
            }
        }
        return null
    }

    fun beomwi(georeun: Double): Double = min(25.0, max(8.0, georeun * 0.15))

    fun hubo(p: List<Pyosi>, jin: Double, georeun: Double, mal: Mal): List<Pyosi> {
        val b = beomwi(georeun)
        return p.filter { q ->
            val g = gallae(q.ireum)
            if (g == null || abs(q.s - jin) > b) false
            else if (mal.gal.isEmpty()) true
            else if (g != mal.gal) false
            else if (mal.kkeut != null) (q.ireum.contains("끝") || q.ireum.contains("내림")) == mal.kkeut
            else true
        }.sortedBy { abs(it.s - jin) }
    }

    fun beonho(z: String, n: Int): Int? {
        val t = listOf(listOf("1번", "일번", "일반", "첫번째", "첫째", "1"), listOf("2번", "이번", "두번째", "둘째", "2"), listOf("3번", "삼번", "세번째", "셋째", "3"))
        for (k in 0 until min(n, t.size)) if (t[k].any { z == it || (z.startsWith(it) && it.length > 1 && z.length <= it.length + 4) }) return k
        return null
    }

    fun bangGochim(h: List<Double>, gb: Double): Double? {
        if (h.size != 3) return null
        fun c(a: Double, b: Double): Double = (a - b + 900) % 360 - 180
        if (abs(c(h[0], h[1])) > 20 || abs(c(h[1], h[2])) > 20 || abs(c(h[0], h[2])) > 20) return null
        val m = h.map { c(gb, it) }.sum() / 3
        return if (abs(m) <= 35) m else null
    }
}
