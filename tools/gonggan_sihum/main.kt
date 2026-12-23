// 공간 보기(GongganSem) 흉내 시험 — kotlinc main.kt GongganSem.kt
package kr.or.ada.app.gilnun
import java.util.Random
// 방: (방향 도, 이름, 보이는 폭 도)
val BANG = listOf(Triple(0.0, "책상", 60.0), Triple(5.0, "모니터", 30.0), Triple(90.0, "책장", 50.0), Triple(150.0, "화초", 20.0), Triple(180.0, "문", 40.0), Triple(270.0, "창문", 60.0), Triple(240.0, "소파", 40.0), Triple(200.0, "의자", 25.0), Triple(20.0, "의자", 25.0))
fun cha(a: Double, b: Double): Double { var d = (a - b) % 360; if (d > 180) d -= 360; if (d < -180) d += 360; return Math.abs(d) }
fun run(n: String, cho: Double, kkeut: Double, sijya: Double, ssi: Long, dolO: Double = 0.0) {
    val r = Random(ssi); val s = GongganSem(); var t = 0.0
    while (t <= cho) {
        val g = kkeut * t / cho
        for (o in listOf(-sijya / 3, 0.0, sijya / 3)) {
            val na = BANG.filter { cha(it.first, g + o) < (it.third + sijya / 2) / 2 && r.nextDouble() < 0.6 }.map { it.second }.toMutableList()
            if (r.nextDouble() < 0.12) na.add(listOf("고양이", "컵", "우산", "가구").random(kotlin.random.Random(r.nextInt())))   // 헛본 것
            s.neoki(g * (1 + dolO) + o, na)
        }
        t += 0.7
    }
    println("$n → " + s.mal { l -> l.filter { it != "가구" }.ifEmpty { l } })
}
fun main() {
    println("바름: 12시 책상 모니터, 1시 의자, 3시 책장, 5시 화초, 6시 문, 7시 의자, 8시 소파, 9시 창문")
    run("안경 24초 한 바퀴", 24.0, 360.0, 68.0, 1); run("폰 24초 한 바퀴", 24.0, 360.0, 38.0, 2)
    run("9시 쪽으로 돎", 24.0, -360.0, 68.0, 3); run("센서 5% 어긋남", 24.0, 360.0, 68.0, 4, 0.05)
    run("빨리 8초", 8.0, 360.0, 68.0, 5); run("반만 돎", 14.0, 180.0, 68.0, 6)
}
