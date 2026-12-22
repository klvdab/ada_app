// 점지도 바로잡기 흉내 걷기 시험 — JeomTtara + JeomBarojapgi 를 폰 없이 돌림
import kr.or.ada.app.gilnun.*
import kotlin.math.*

val rnd = java.util.Random(7)
fun gil(): DoubleArray {
    // 동쪽 80미터, 오른쪽으로 꺾어 남쪽 40미터 (동쪽 x, 북쪽 y)
    val nu = ArrayList<Double>(); val x = ArrayList<Double>(); val y = ArrayList<Double>()
    for (i in 0..80) { nu.add(i.toDouble()); x.add(i.toDouble()); y.add(0.0) }
    for (j in 1..40) { nu.add(80.0 + j); x.add(80.0); y.add(-j.toDouble()) }
    return JeomTtara.bangPyo(nu, x, y)
}
class Georeum(val h: Double, val jase: Boolean = false)
fun dolligi(ireum: String, gs: List<Georeum>, gidae: String) {
    val b = gil(); val t = JeomTtara(b, 0.6, 0.0); val bj = JeomBarojapgi(b)
    var now = 0L; val mal = ArrayList<String>(); var ttingSu = 0; var ttaengSu = 0
    for ((i, g) in gs.withIndex()) {
        now += 600
        t.georeum(g.h, g.jase)
        val m = bj.georeum(g.h, g.jase, t.jari, t.pok, t.dwiro, t.bopok, t.geonneun, now)
        if (System.getenv("BOGI") == ireum.take(1) && i % 3 == 0) println("  ${i} 자리${t.jari.toInt()} ${bj.bogi} ${t.geonneun} h${g.h.toInt()}")
        if (bj.jjok < 0) ttingSu++ else if (bj.jjok > 0) ttaengSu++
        if (m != null) mal.add("${i + 1}걸음 자리${t.jari.toInt()}m 폭${t.pok.toInt()}: $m")
    }
    if (ireum.startsWith("A") && ireum.length < 25 && System.getenv("MODU") == null) { println("■ $ireum 띵띵${ttingSu} 땡땡${ttaengSu}걸음 말 ${mal.size}번 " + mal.joinToString(" / ") { it.substringAfter(": ").take(14) }); return }
    println("■ $ireum (바람: $gidae) — 띵띵 ${ttingSu}걸음, 땡땡 ${ttaengSu}걸음, 말 ${mal.size}번, 끝 자리 ${t.jari.toInt()}m")
    mal.forEach { println("   $it") }
}
fun n(sd: Double) = rnd.nextGaussian() * sd
val OFF = 37.0   // 폰이 놓인 방향(자이로 각도와 길 방향의 차이)
fun bareun(sway: Double, eotgal: (Int) -> Double = { 0.0 }, jase: (Int) -> Boolean = { false }): List<Georeum> {
    val r = ArrayList<Georeum>(); var s = 0.0; var i = 0
    while (s < 120 && i < 300) { val gb = if (s < 80) 90.0 else 180.0; r.add(Georeum(gb + OFF + eotgal(i) + n(sway), jase(i))); s += 0.6; i++ }
    return r
}
fun main() {
    for (sd in 1..20) { rnd.setSeed(sd.toLong()); dolligi("A$sd 바르게 걸음(흔들림 8도)", bareun(8.0), "말 없음") }
    rnd.setSeed(7)
    dolligi("A 바르게 걸음(흔들림 6도)", bareun(6.0), "말 없음")
    dolligi("G 몸이 많이 흔들림(15도)", bareun(15.0), "말 없음 또는 아주 적게")
    dolligi("B 곧은 길에서 12도 비스듬히(10~40걸음)", bareun(6.0, { i -> if (i in 60..90) 12.0 else 0.0 }), "9시 방향으로 옮기라는 말")
    dolligi("C 폰이 뒤집힘(20걸음에 자세 바뀜, 이후 120도 돌아감)", bareun(6.0, { i -> if (i >= 60) 120.0 else 0.0 }, { it == 60 }), "폰이 움직였습니다 한 번, 그 밖에 없음")
    dolligi("D 폰만 손에서 90도 돌아감(자세 그대로)", bareun(6.0, { i -> if (i >= 60) 90.0 else 0.0 }), "몸을 돌리셨으면… 한 번, 그 뒤 없음")
    dolligi("E 몸을 90도 돌렸다가 말 듣고 돌아옴", bareun(6.0, { i -> if (i in 60..64) 90.0 else 0.0 }), "몸을 돌리셨으면 9시… 한 번")
    // F 꺾는 곳을 지나침 — 동쪽으로 계속
    val f = ArrayList<Georeum>(); for (i in 0 until 165) f.add(Georeum(90.0 + OFF + n(6.0)))
    dolligi("F 꺾는 곳을 지나쳐 곧게 감", f, "꺾는 곳을 지나치셨습니다 … 9시 방향")
}
