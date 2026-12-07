package kr.or.ada.app.gilnun

import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/** 2.503.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 걷는 길 위에 위치를 붙이기 — 위성 안내로 걷는 동안만.
 *  12-07 서울시의회 기록으로 다시 돌려 보니, 서 계신 3분 동안 위성 자리가 제자리에서 58.9미터 떠돌았는데 걷는 길에 붙이면 0미터.
 *  서울 도보 네트워크(나스 hoengdan.php a=dobo)를 칸(0.01도)마다 받아 두고, 가까움·앞 자리에서 이어짐·걸어가는 방향을 견주어 길 위 점을 씀.
 *  안전장치: 걷는 길이 없거나 위성 자리와 20미터 넘게 벌어지면 위성 자리 그대로, 두 번 잇달아면 풀었다가 10미터 안에서 다시 붙임. */
object GilBuchigi {
    private val kanDeul = HashMap<String, List<List<Pair<Double, Double>>>>()
    private val batneun = HashSet<String>()
    private val eopneun = HashMap<String, Long>()
    private var majimak: Pair<Double, Double>? = null
    private var majimakWon: Pair<Double, Double>? = null
    private var beoreojim = 0
    private var pulrim = false
    private var bureunTtae = 0L
    private var naem: Triple<Double, Double, Boolean>? = null   // 마지막으로 내보낸 자리와 붙였는지

    fun kan(la: Double, lo: Double) = "${floor(la * 100).toInt()}_${floor(lo * 100).toInt()}"

    fun chogihwa() { majimak = null; majimakWon = null; beoreojim = 0; pulrim = false; naem = null }

    private fun kanBatgi(k: String) {
        if (kanDeul.containsKey(k) || k in batneun) return
        val t = eopneun[k]; if (t != null && System.currentTimeMillis() - t < 86_400_000L) return
        batneun.add(k)
        Tongsin.json("hoengdan.php", mapOf("a" to "dobo", "kan" to k)) { o ->
            batneun.remove(k)
            if (o == null || !o.optBoolean("ok", false)) return@json
            val ja = o.optJSONArray("l")
            if (ja == null || ja.length() == 0) { eopneun[k] = System.currentTimeMillis(); return@json }
            val out = ArrayList<List<Pair<Double, Double>>>()
            for (i in 0 until ja.length()) {
                val ln = ja.optJSONArray(i) ?: continue
                val pts = ArrayList<Pair<Double, Double>>()
                for (j in 0 until ln.length()) { val p = ln.optJSONArray(j) ?: continue; if (p.length() >= 2) pts.add(Pair(p.optDouble(0), p.optDouble(1))) }
                if (pts.size >= 2) out.add(pts)
            }
            if (kanDeul.size > 40) kanDeul.clear()
            kanDeul[k] = out
        }
    }

    /** 걷는 길 위 자리와 붙였는지. 붙이지 못하면 받은 자리 그대로 */
    fun buchigi(w: Jari): Pair<Jari, Boolean> {
        val now = System.currentTimeMillis()
        if (now - bureunTtae > 30_000L) chogihwa()
        bureunTtae = now
        if (w.jjimjak || w.sonJari || w.georeumChu) { chogihwa(); return Pair(w, false) }
        // 서 계실 때 — 마지막으로 내보낸 자리가 오차 안이면 그 자리에 가만히(걷는 길 자료가 없어도)
        val n = naem
        if (!w.umjik && w.sokdo < 0.5 && n != null && Wichi.geori(n.first, n.second, w.lat, w.lon) <= max(15.0, min(w.ochae, 25.0))) {
            majimakWon = Pair(w.lat, w.lon)
            return Pair(gochin(w, Pair(n.first, n.second)), n.third)
        }
        val res = buchigiNae(w)
        naem = Triple(res.first.lat, res.first.lon, res.second)
        return res
    }

    private fun buchigiNae(w: Jari): Pair<Jari, Boolean> {
        val kanSet = HashSet<String>()
        for (a in listOf(-0.003, 0.0, 0.003)) for (b in listOf(-0.004, 0.0, 0.004)) kanSet.add(kan(w.lat + a, w.lon + b))
        val seon = ArrayList<List<Pair<Double, Double>>>()
        for (k in kanSet) { val ls = kanDeul[k]; if (ls != null) seon.addAll(ls) else kanBatgi(k) }
        val won = Pair(w.lat, w.lon)
        try {
            if (seon.isEmpty()) { majimak = null; return Pair(w, false) }
            val kx = 111320 * cos(w.lat * Math.PI / 180); val ky = 110540.0
            val m0 = majimak
            val r = max(20.0, min(40.0, w.ochae * 1.5))
            val sig = max(5.0, min(w.ochae, 15.0))
            val mw = majimakWon
            val dr = if (mw != null) Wichi.geori(mw.first, mw.second, w.lat, w.lon) else null
            var best: Pair<Double, Double>? = null
            var bestJeom = Double.MAX_VALUE
            var bestD = 0.0
            for (l in seon) for (i in 0 until l.size - 1) {
                val ax = (l[i].second - w.lon) * kx; val ay = (l[i].first - w.lat) * ky
                val bx = (l[i + 1].second - w.lon) * kx; val by = (l[i + 1].first - w.lat) * ky
                val dx = bx - ax; val dy = by - ay; val l2 = dx * dx + dy * dy
                var t = if (l2 > 0) -(ax * dx + ay * dy) / l2 else 0.0
                t = max(0.0, min(1.0, t))
                val px = ax + t * dx; val py = ay + t * dy
                val d = sqrt(px * px + py * py)
                if (d > r) continue
                var jeom = d * d / (2 * sig * sig)
                val q = Pair(w.lat + py / ky, w.lon + px / kx)
                if (m0 != null && dr != null) jeom += abs(Wichi.geori(m0.first, m0.second, q.first, q.second) - dr) / 6
                if (w.umjik && w.banghyang >= 0 && l2 > 1) {
                    val gb = ((Math.toDegrees(atan2(dx, dy)) + 360) % 180)
                    var cha = abs((w.banghyang % 180) - gb); cha = min(cha, 180 - cha)
                    if (cha > 50) jeom += 1.5
                }
                if (jeom < bestJeom) { bestJeom = jeom; best = q; bestD = d }
            }
            val b = best ?: run { majimak = null; return Pair(w, false) }
            if (pulrim) {
                if (bestD <= 10) { pulrim = false; beoreojim = 0 } else { majimak = null; return Pair(w, false) }
            }
            if (bestD > 20) {
                beoreojim += 1
                if (beoreojim >= 2) { pulrim = true; Girok.namgi("gil_buchigi_pulrim", mapOf("d" to bestD.toInt())) }
                majimak = null
                return Pair(w, false)
            }
            beoreojim = 0
            majimak = b
            return Pair(gochin(w, b), true)
        } finally { majimakWon = won }
    }

    private fun gochin(w: Jari, q: Pair<Double, Double>) = w.copy(lat = q.first, lon = q.second)
}
