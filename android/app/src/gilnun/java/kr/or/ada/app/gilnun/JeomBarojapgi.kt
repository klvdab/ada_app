package kr.or.ada.app.gilnun

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * 점지도 바로잡기 1.0 (2.515.0, 261222 — 이사장님 14시 13분 「그냥 하지 않는건 그야말로 못된짓」, 승인). 아이폰 JeomBarojapgi.swift 와 똑같이 고칠 것
 *   2.509.0에서 틀린 경고가 쏟아져 「벗어났습니다」를 아예 막았던 것을 되돌려, 걷던 방향을 기준으로 되돌아올 길을 짧게 알려 드림.
 *   원칙(이사장님):
 *     ① 폰이 뒤집히거나 흔들린 것을 방향이 바뀐 것으로 보지 않음 — 걷던 방향을 기준으로 봄. 길이 앞으로 뻗어 있으면 「곧게 걸으십시오」
 *     ② 몸이 조금씩 비켜 나가면 되돌아올 방법을 짧게 — 「9시 방향으로 두 걸음 옮기십시오. 몸은 돌리지 마십시오.」
 *     ③ 꺾는 곳을 지나치셨으면 돌아올 걸음과 방향을, 꺾지 않을 곳에서 몸을 돌리셨으면 돌아올 방향을
 *     ④ 자리를 확신하지 못하면 5초마다 되풀이하지 않고 한 번 — 다시 맞으면 한 번
 *   셈만 둠 — 폰 없이 시험할 수 있게(tools/barojapgi_sihum)
 *
 * bang 점지도 길 위 1미터마다의 나아갈 방향(도, JeomTtara.bangPyo)
 */
class JeomBarojapgi(private val bang: DoubleArray) {
    companion object {
        const val YEOP_MAL = 1.2        // 옆으로 이만큼(미터, 두 걸음쯤) 비켜나면 말로 알림
        const val YEOP_SORI = 0.6       // 이만큼(한 걸음쯤) 비켜나면 소리를 바꿈
        const val GIJUN_SU = 24         // 걷던 방향 기준을 잡는 걸음 수
        const val DOLAM_GAK = 50.0      // 걷던 방향에서 이만큼 넘게 돌면 몸을 돌리신 것으로 봄
        fun chai(a: Double, b: Double): Double { var d = (a - b + 540) % 360; if (d < 0) d += 360; return d - 180 }
        /** 몸 기준 각도(오른쪽 +)를 시계 방향 말로 */
        fun sigye(rel: Double): String { var h = (rel / 30.0).roundToInt() % 12; if (h <= 0) h += 12; return "${h}시" }
        fun georeumMal(n: Int): String = when (n) { 1 -> "한 걸음"; 2 -> "두 걸음"; 3 -> "세 걸음"; 4 -> "네 걸음"; 5 -> "다섯 걸음"; else -> "${n}걸음" }
    }

    /** 점지도의 꺾임 — (자리 미터, 꺾는 각도 오른쪽 +) */
    val kkeokDeul: List<Pair<Double, Double>> = run {
        val r = ArrayList<Pair<Double, Double>>()
        var i = 4
        while (i < bang.size - 4) {
            val g = chai(bang[i + 4], bang[i - 4])
            if (abs(g) >= 45) {
                // 가장 많이 도는 자리를 꺾는 곳으로
                var best = i; var bg = abs(g)
                for (j in i until minOf(bang.size - 4, i + 6)) { val gj = abs(chai(bang[j + 4], bang[j - 4])); if (gj > bg) { bg = gj; best = j } }
                r.add(Pair(best.toDouble(), chai(bang[minOf(bang.size - 1, best + 4)], bang[maxOf(0, best - 4)])))
                i = best + 9
            } else i += 1
        }
        r
    }

    private fun bangAt(s: Double, dwi: Boolean): Double { val a = bang[s.toInt().coerceIn(0, bang.size - 1)]; return if (dwi) a + 180 else a }

    // 걷던 방향의 기준 — 몸 각도(자이로 누계)에서 이것을 빼면 점지도 방향과 견줄 수 있음
    private var gijun: Double? = null
    private val moeum = ArrayList<Double>()     // 기준을 잡는 동안 모은 (몸 각도 - 길 방향)
    private var yeop = 0.0                      // 옆으로 비켜난 거리(미터, 오른쪽 +)
    private val dev4 = ArrayList<Double>()      // 최근 걸음의 어긋남(도)
    private var yeopMalT = 0L
    private var jaseMalT = 0L
    private var dolamMalT = 0L
    private var dolamDwiSu = 0                  // 몸을 돌리신 것 같다고 말한 뒤 걸음
    private var heurimMal = false
    private var heurimMalT = 0L
    private var kkeokSu = -1                    // 꺾는 곳 둘레에 들어선 뒤 걸음
    private var kkeokI = -1
    private var jinaMalHam = -1
    private var kkeokDolam = false
    private var kkeokNamun0 = 0.0
    var dwiroSwimKkaji = 0L; private set        // 이때까지 「돌아서셨습니다」를 하지 않음(지나친 꺾는 곳으로 돌아가시는 동안)

    /** 「여기야」나 셈을 새로 세웠을 때 */
    fun saero() { gijun = null; moeum.clear(); yeop = 0.0; dev4.clear(); kkeokSu = -1; kkeokI = -1 }

    private fun kkeokGakkai(s: Double, ap: Double, dwi: Double): Pair<Double, Double>? = kkeokDeul.firstOrNull { it.first >= s - dwi && it.first <= s + ap }

    /**
     * 한 걸음 — h 몸 각도 누계(도), jase 폰 자세가 막 바뀌었는가, jari·pok·dwiro·bopok·geonneun 은 JeomTtara 의 것, now 밀리초.
     * 말씀드릴 것이 있으면 그 말을 돌려줌
     */
    var bogi = ""   // 시험 때 속 들여다보기
    /** 2.515.0 (이사장님 14시 20분) 3초마다 내는 소리의 갈래 — 0 바르게(고른 비프), -1 9시 쪽으로 비켜남(띵띵), 1 3시 쪽으로 비켜남(땡땡) */
    var jjok = 0; private set
    fun georeum(h: Double, jase: Boolean, jari: Double, pok: Double, dwiro: Boolean, bopok: Double, geonneun: Boolean, now: Long): String? {
        bogi = "g${gijun?.toInt()} y${"%.2f".format(yeop)} p${pok.toInt()} k$kkeokSu"
        jjok = 0
        if (!geonneun) { if (jase) { gijun = null; moeum.clear() }; return null }
        val gilBang = bangAt(jari, dwiro)

        // ③ 꺾는 곳 둘레(앞 8미터·뒤 6미터) — 옆 셈을 쉬고, 지나쳤는지 봄. 자리가 흐려도 셈(꺾는 곳에서 멈춰 서면 흐려지므로)
        // 짐작이 앞뒤로 흩어진 만큼 더 앞까지 봄(곧은 길에서는 걸을수록 앞뒤 짐작이 넓어짐)
        val kg = if (dwiro) null else kkeokGakkai(jari, maxOf(8.0, pok), 6.0)
        if (kg != null) {
            if (kkeokI != kg.first.toInt()) { kkeokI = kg.first.toInt(); kkeokSu = 0; kkeokDolam = false } else kkeokSu += 1
            val g0 = gijun
            if (g0 != null) {
                val jeonBang = bangAt(kg.first - 5, false)
                val momBang = h - g0                         // 걷던 기준으로 본 지금 몸이 향한 쪽
                if (abs(chai(momBang, jeonBang)) >= 35) kkeokDolam = true   // 꺾는 곳 둘레에서 몸을 돌리셨음
                // 꺾는 곳을 지나치심 — 둘레에서 몸을 돌리지 않은 채, 꺾는 곳까지 남았던 거리보다 8미터 넘게 더 걸으심
                val gan = kkeokSu * bopok
                if (!kkeokDolam && jinaMalHam != kkeokI && gan > kkeokNamun0 + 8) {
                    jinaMalHam = kkeokI
                    val dwiSu = maxOf(1, ((gan - kkeokNamun0) / bopok).roundToInt())
                    val huBang = bangAt(kg.first + 5, false)
                    val rel = chai(huBang, jeonBang + 180)   // 돌아서서 오신 몸 기준으로 꺾는 쪽
                    dwiroSwimKkaji = now + 60_000
                    return "꺾는 곳을 지나치셨습니다. 6시 방향으로 돌아 ${georeumMal(dwiSu)} 오신 뒤 ${sigye(rel)} 방향입니다."
                }
                // 꺾는 곳까지 남은 거리 — 짐작이 흩어진 앞쪽 절반만큼 당겨 잡음(걸음 셈이 조금씩 뒤처지므로)
                if (kkeokSu == 0) kkeokNamun0 = maxOf(0.0, kg.first - jari - pok / 2)
            }
            yeop = 0.0; dev4.clear()
            return null
        }
        if (kkeokSu >= 0) { gijun = null; moeum.clear() }   // 꺾는 곳을 지난 뒤 기준을 새로 잡음
        kkeokSu = -1

        // ④ 자리를 확신하지 못할 때 — 한 번만, 다시 맞으면 한 번
        if (pok > 15 && !heurimMal && now - heurimMalT > 30_000) {
            heurimMal = true; heurimMalT = now
            return "자리를 다시 맞추고 있습니다. 천천히 곧게 걸어 주십시오."
        }
        if (heurimMal && pok < 6) { heurimMal = false; saero(); return "다시 점지도 위입니다. 이어서 안내합니다." }
        // 짐작이 흩어진 너비 안의 길이 모두 같은 쪽으로 뻗어 있지 않으면 옆 거리를 셈하지 않음(앞뒤 자리는 몰라도 곧은 길이면 옆은 셈할 수 있음)
        if (abs(chai(bangAt(jari - pok, dwiro), gilBang)) > 15 || abs(chai(bangAt(jari + pok, dwiro), gilBang)) > 15) return null

        // 기준 잡기 — 곧은 길에서 스물네 걸음(적으면 기준이 기울어 틀린 말이 남 — 흉내 시험에서 여덟 걸음은 틀린 말이 났음)
        val g0 = gijun
        if (g0 == null) {
            moeum.add(chai(h, gilBang))
            if (moeum.size >= GIJUN_SU) {
                var sx = 0.0; var sy = 0.0
                for (a in moeum) { sx += sin(a * PI / 180); sy += cos(a * PI / 180) }
                gijun = atan2(sx, sy) * 180 / PI; moeum.clear(); yeop = 0.0; dev4.clear()
            }
            return null
        }
        // ① 폰이 뒤집히거나 꺼내 드셨을 때 — 방향이 바뀐 것으로 보지 않고, 길이 앞으로 뻗어 있으니 곧게 걸으시라 하고 기준을 새로 잡음
        if (jase) {
            gijun = null; moeum.clear(); dev4.clear()
            if (now - jaseMalT > 20_000) { jaseMalT = now; return "폰이 움직였습니다. 길은 그대로 앞입니다. 하던 대로 곧게 걸으십시오." }
            return null
        }
        val dev = chai(h - g0, gilBang)    // 걷던 기준에서 길과 어긋난 각도(오른쪽 +)
        dev4.add(dev); if (dev4.size > 12) dev4.removeAt(0)
        // 꺾지 않을 곳에서 몸이 크게 돌았을 때
        val sam = dev4.takeLast(3)
        if (sam.size == 3 && sam.all { abs(it) > DOLAM_GAK } && sam.all { (it > 0) == (dev > 0) }) {
            if (dolamDwiSu < 0 || now - dolamMalT > 15_000) {
                dolamMalT = now; dolamDwiSu = 0
                return "여기서는 꺾지 않습니다. 몸을 돌리셨으면 ${sigye(-dev)} 방향으로 돌아오십시오. 아니면 그대로 곧게 걸으십시오."
            }
            dolamDwiSu += 1
            // 말씀드린 뒤에도 여섯 걸음 그대로면 폰이 돌아간 것으로 보고 기준을 새로 잡음
            if (dolamDwiSu >= 6) { gijun = null; moeum.clear(); dev4.clear(); dolamDwiSu = -1 }
            return null
        }
        // ② 조금씩 비켜 나감 — 걸음마다 옆으로 간 거리를 더함. 흔들림이 쌓인 것은 조금씩 덜어 냄
        jjok = 0
        yeop *= 0.97
        if (abs(dev) < DOLAM_GAK) yeop += bopok * sin(dev * PI / 180)
        if (abs(dev) < 20) gijun = g0 + 0.02 * dev   // 기준을 아주 천천히 다듬음(처음 잡을 때 2~3도 기운 것이 쌓여 틀린 말이 나던 것)
        val pyeong = dev4.average()
        // 한 걸음쯤 비켜나 그쪽으로 계속 가시면 소리부터 바꿈(말은 두 걸음쯤에서)
        if (abs(yeop) >= YEOP_SORI && dev4.size >= 10 && abs(pyeong) >= 5 && (pyeong > 0) == (yeop > 0)) jjok = if (yeop > 0) 1 else -1
        if (abs(yeop) >= YEOP_MAL && dev4.size >= 12 && abs(pyeong) >= 6 && (pyeong > 0) == (yeop > 0) && now - yeopMalT > 12_000) {
            yeopMalT = now
            val n = (abs(yeop) / bopok).roundToInt().coerceIn(1, 4)
            val jjokMal = if (yeop > 0) "9시" else "3시"
            yeop = 0.0; jjok = 0   // 옮기신 것으로 보고 다시 셈
            val deo = if (abs(pyeong) >= 8) " 그다음 ${if (pyeong > 0) "11시" else "1시"} 쪽으로 조금 틀어 걸으십시오." else ""
            return "$jjokMal 방향으로 ${georeumMal(n)} 옮기십시오. 몸은 돌리지 마십시오.$deo"
        }
        return null
    }
}
