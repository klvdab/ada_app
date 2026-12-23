// 전체 읽기 모으기(GeulMoa) 흉내 시험 — kotlinc main.kt GeulMoa.kt
package kr.or.ada.app.gilnun
import java.util.Random
val R = Random(3)
val JUL = ("동대문시각특화장애인복지관 안내\n우리 복지관은 시각장애인의 자립을 돕습니다\n이용 대상은 서울에 사시는 시각장애인입니다\n이용 시간 월요일부터 금요일 9시에서 18시\n점심시간 12시에서 13시에는 쉽니다\n상담 전화 02-1234-5601\n교육 전화 02-1234-5602\n점자 교육은 초급과 중급으로 나뉩니다\n초급은 매주 화요일 10시에 엽니다\n중급은 매주 목요일 10시에 엽니다\n보행 훈련은 한 분씩 차례로 합니다\n흰지팡이 쓰는 법을 처음부터 배웁니다\n정보화 교육실에는 컴퓨터가 열 대 있습니다\n화면낭독기를 함께 익히실 수 있습니다\n체육실에서는 탁구와 요가를 합니다\n도서관에는 점자책이 이천 권 있습니다\n녹음 도서도 빌려 드립니다\n식당은 지하 1층에 있습니다\n한 끼에 사천 원입니다\n찾아오시는 길\n제기동역 2번 출구에서 걸어서 8분\n엘리베이터는 1번 출구 옆에 있습니다\n주차장은 넉넉하지 않습니다\n도움이 필요하시면 미리 전화 주십시오").split("\n")
fun jap(s: String, p: Double): String { val b = StringBuilder(s); for (i in b.indices) if (b[i] != ' ' && !b[i].isDigit() && R.nextDouble() < p) b.setCharAt(i, "가나다라마바사".random(kotlin.random.Random(R.nextInt()))); return b.toString() }
fun jeomsu(n: String, o: List<String>, j: List<String>) {
    val gt = o.map { GeulMoa.ttuk(it) }
    val chatda = j.map { k -> gt.indexOfFirst { GeulMoa.gatda(it, GeulMoa.ttuk(k)) } }
    val chogwa = o.size - chatda.filter { it >= 0 }.toSet().size
    val charye = chatda.filter { it >= 0 }.zipWithNext().count { it.first > it.second }
    val hana = o.zip(j).count { GeulMoa.ttuk(it.first) == GeulMoa.ttuk(it.second) }
    println("$n: 있어야 ${j.size}줄, 읽음 ${o.size}줄, 빠짐 ${chatda.count { it < 0 }}, 남음 $chogwa, 차례 어긋남 $charye, 글자까지 똑같음 $hana")
}
fun main() {
    fun hulgi(p: Double, nochim: Double, pyo: List<Int>, ch: Int): List<String> { val m = GeulMoa(); for (s in pyo) { val f = JUL.drop(s).take(ch).filter { R.nextDouble() > nochim }.map { x -> val y = jap(x, p); if (R.nextDouble() < 0.12 && y.length > 9) y.drop(3) else y }; m.deo(f) }; return m.gyeolgwa() }
    val a = (0..18).flatMap { listOf(it, it) }
    jeomsu("가 천천히 훑음", hulgi(0.0, 0.0, a, 8), JUL)
    jeomsu("나 글자 4% 틀림·줄 10% 놓침", hulgi(0.04, 0.1, a, 8), JUL)
    jeomsu("다 갔다가 되돌아옴", hulgi(0.03, 0.1, a + a.reversed(), 7), JUL)
    jeomsu("라 6시 쪽에서 거꾸로", hulgi(0.03, 0.05, a.reversed(), 8), JUL)
    jeomsu("마 빨리 훑음(겹침 두 줄)", hulgi(0.03, 0.0, listOf(0, 0, 6, 6, 12, 12, 16, 16), 8), JUL)
    // 두 단: 제목 + 왼쪽 11줄 + 오른쪽 12줄, 살짝 기움
    val k = ArrayList<GeulMoa.Kan>(); k.add(GeulMoa.Kan(JUL[0], .1, .03, .9, .08))
    for (i in 1..11) k.add(GeulMoa.Kan(JUL[i], .05, .15 + i * .05, .40 + R.nextDouble() * .06, .18 + i * .05))
    for (i in 12..23) k.add(GeulMoa.Kan(JUL[i], .54, .16 + (i - 11) * .05, .85 + R.nextDouble() * .1, .19 + (i - 11) * .05))
    println("바 두 단 차례: " + if (GeulMoa.charye(k.shuffled(kotlin.random.Random(1))).map { it.mal } == JUL) "맞음" else "틀림")
    val g = JUL.mapIndexed { i, s -> GeulMoa.Kan(s, .1, i * .04, .8, i * .04 + .025) }
    println("사 한 단 차례: " + if (GeulMoa.charye(g.shuffled(kotlin.random.Random(2))).map { it.mal } == JUL) "맞음" else "틀림")
}
