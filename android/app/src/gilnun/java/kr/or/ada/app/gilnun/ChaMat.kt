// 안드로이드 길눈 2.27.0(빌드 261007-A15, 대장클, 이사장님 허락 2026-10-07 22:45) — 차 안 길 맞춤
// 웹 길눈 chamat.js 1.0(빌드 261007-3)을 앱으로 옮김(이사장님 지시: 차가 제대로 가는지 알려 주고, 목적지 근처에서
// 「어떤 길, 어떤 건물에서 몇 시 방향으로 몇 미터」를 알려 드려 기사님께 말씀하실 수 있게).
//   안내 정도(말하기 설정 「차 안 안내 정도」): 1 간단 / 2 보통(처음 값) / 3 자세히.
//   길 벗어남 알림과 내리는 곳 안내는 간단에서도 나옴(이사장님 승인).
//   방향은 늘 차가 가는 쪽을 12시로 삼아 시계 방향으로 말함.
//   길(경로)은 협회 서버 gilmat.php(카카오 길찾기)에서 받음. 못 받으면 조용히 기존 남은 거리 안내만 나감.
//   승용차·택시(탈것 「차」)에서만 씀 — 버스·기차·고속버스는 세워 달라 할 수 없으므로 뺌.
package kr.or.ada.app.gilnun

import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

object ChaMat {
    // 2.516.4 과제 13·14(아이폰과 같음) 말로 고른 길 — 거쳐서·다니던 길로·고속도로로
    data class GilGoreum(val mal: String, val gyeongyu: String?, val danidun: Boolean, val doro: String? = null)
    var gilGoreum: GilGoreum? = null
    var gilGoreumTtae = 0L
    private var gyeongyu: DoubleArray? = null
    private var gyeongyuIreum = ""
    private val jinanJari = ArrayList<DoubleArray>()
    private fun danidunKi(la: Double, lo: Double) = String.format(java.util.Locale.US, "%.3f,%.3f", la, lo)
    private class Gil(
        val pts: List<DoubleArray>,
        val gil: List<String>,
        val guides: List<JSONObject>,
        val mun: JSONObject?,
        val mokGil: String,
        val mokGeonmul: String
    )

    private var gil: Gil? = null
    private var mokLat = 0.0
    private var mokLon = 0.0
    private var mokIreum = ""
    private var itda = false
    private var sijakTtae = 0L   // 2.504.0(261213) 차 길을 청한 때
    /** 2.504.0 (261213-A110, 이사장님 승인) 차 길을 받는 중(20초까지) — 그동안 곧은 거리로 남은 거리를 말하지 않음 */
    val gilGidarim: Boolean get() = itda && gil == null && System.currentTimeMillis() - sijakTtae < 20_000
    private var banEum = 0L
    private var bulTime = 0L
    private var bulSijak = 0L
    private var bulMal = 0L
    private var meolSijak = 0L
    private var meolGeori = 0.0
    private var meolMal = 0L
    private var seoSijak = 0L
    private var seoMal = 0L
    private val gdMal = HashMap<Int, String>()
    private var hacha500 = false
    private var hacha100 = false
    private var hacha30 = false
    private val meolJikim = GasilNoki.Meol()   // 열두째 과제 — 거듭 멀어지면 한 번 여쭙고 되풀이하지 않음
    /** 2.48.0 안내 엔진이 같은 말을 되풀이하지 않게 봄 */
    val hacha100Ham: Boolean get() = itda && hacha100
    val hacha30Ham: Boolean get() = itda && hacha30
    private var batneunJung = false
    private var chaBang = -1.0   // 차가 마지막으로 달리던 쪽(멈춰도 이 쪽을 12시로)
    // 2.98.0 (261121-A86, 이사장님 승인 2026-11-21 「1,2,3」, 아이폰 2.133.0과 같음) 드라이빙 모드 ③ 다음 큰길 알림 ④ 돌아가는 길 알림
    private val deulGil = HashSet<String>()     // 이미 알린(또는 달리고 있는) 길 이름
    private var gilNam: Double? = null          // 길 위에 있을 때 마지막으로 셈한 남은 길
    private var ihalNam: Double? = null         // 길에서 벗어날 때의 남은 길
    private var ihalTime = 0L
    private var dolMal: String? = null          // 새 길을 받은 뒤 들려 드릴 돌아가는 길 말

    /** 안내 정도 1 간단 · 2 보통 · 3 자세히 */
    var jeongdo: Int
        get() = AnnaeSeoljeong.chaJeongdo.coerceIn(1, 3)
        set(v) { AnnaeSeoljeong.chaJeongdo = v.coerceIn(1, 3) }
    val ireum: Array<String> = arrayOf("", "간단", "보통", "자세히")

    fun gatEun(lat: Double, lon: Double): Boolean = itda && abs(mokLat - lat) < 1e-7 && abs(mokLon - lon) < 1e-7

    fun sijak(lat: Double, lon: Double, ir: String) {
        mokLat = lat; mokLon = lon; mokIreum = ir; itda = true; sijakTtae = System.currentTimeMillis()
        gyeongyu = null; gyeongyuIreum = ""; jinanJari.clear()
        val g = gilGoreum
        if (g != null && System.currentTimeMillis() - gilGoreumTtae < 600000) {
            gilGoreum = null
            when {
                g.danidun -> {
                    val d = AnnaeSeoljeong.danidunGet(danidunKi(lat, lon))?.split(",")?.mapNotNull { it.toDoubleOrNull() }
                    if (d != null && d.size == 2) { gyeongyu = doubleArrayOf(d[0], d[1]); gyeongyuIreum = "다니던 길" }
                    Girok.namgi("gil_goreum_cha", mapOf("mal" to g.mal, "itda" to (gyeongyu != null)))
                    Sori.mal(if (gyeongyu != null) "지난번 다니시던 길로 안내합니다." else "아직 이곳으로 다니신 길이 없어 보통 길로 안내합니다. 이번에 가신 길을 다니던 길로 담아 두겠습니다.", MalGeup.JEONGBO)
                }
                g.gyeongyu != null -> {
                    val nm = g.gyeongyu
                    Chatgi.jangso(nm) { l ->
                        val w = Wichi.jigeum
                        val j = l?.take(8)?.minByOrNull { a -> (if (w != null) Wichi.geori(w.lat, w.lon, a.lat, a.lon) else 0.0) + Wichi.geori(a.lat, a.lon, lat, lon) }
                        android.os.Handler(android.os.Looper.getMainLooper()).post {
                            if (!itda || !gatEun(lat, lon)) return@post
                            Girok.namgi("gil_goreum_cha", mapOf("mal" to g.mal, "itda" to (j != null)))
                            if (j != null) {
                                gyeongyu = doubleArrayOf(j.lat, j.lon); gyeongyuIreum = nm
                                gil = null; bulTime = 0L
                                Sori.mal("$nm${MalHagi.eul(nm)} 거쳐 가는 길로 안내합니다.", MalGeup.JEONGBO)
                            } else Sori.mal("$nm${MalHagi.eul(nm)} 찾지 못해 보통 길로 안내합니다.", MalGeup.JEONGBO)
                        }
                    }
                }
                g.doro != null -> {
                    Girok.namgi("gil_goreum_cha", mapOf("mal" to g.mal, "itda" to true))
                    Sori.mal("가장 빠른 길로 안내합니다. 먼 길은 대개 ${g.doro}${MalHagi.eul(g.doro)} 탑니다. 꼭 지날 곳이 있으시면 ○○ 거쳐서라고 말씀해 주십시오.", MalGeup.JEONGBO)
                }
            }
        }
        gil = null; bulTime = 0L; bulMal = 0L; bulSijak = 0L; hacha500 = false; hacha100 = false; hacha30 = false; meolJikim.biugi()
        gdMal.clear(); meolSijak = 0L; seoSijak = 0L; batneunJung = false
        deulGil.clear(); gilNam = null; ihalNam = null; dolMal = null
    }

    fun kkeut() {
        // 다니던 길로 담기 — 2킬로미터 넘게 간 길의 한가운데 자리(아이폰과 같음)
        if (itda && jinanJari.size >= 4) {
            val a = jinanJari.first(); val b = jinanJari.last()
            if (Wichi.geori(a[0], a[1], b[0], b[1]) > 2000) { val m = jinanJari[jinanJari.size / 2]; AnnaeSeoljeong.danidunSet(danidunKi(mokLat, mokLon), String.format(java.util.Locale.US, "%.5f,%.5f", m[0], m[1])) }
        }
        itda = false; gil = null; chaBang = -1.0; gyeongyu = null; jinanJari.clear()
    }

    // MARK: 말 거리
    private fun dist(a1: Double, o1: Double, a2: Double, o2: Double) = Wichi.geori(a1, o1, a2, o2)
    private fun bearing(a1: Double, o1: Double, a2: Double, o2: Double) = Jeomjido.bangwi(a1, o1, a2, o2)
    private fun sigye(head: Double, b: Double): String {
        if (head < 0) return ""
        return "${Jeomjido.sigyeBanghyang(head, b)}시 방향"
    }
    private fun mMal(m: Double): String {
        if (m >= 1000) {
            val k = (m / 100).roundToInt() / 10.0
            return if (k == Math.floor(k)) "${k.toInt()}킬로미터" else "${k}킬로미터"
        }
        if (m >= 100) return "${(m / 50).roundToInt() * 50}미터"
        return "${max(10, (m / 10).roundToInt() * 10)}미터"
    }
    /** 받침에 따라 조사 고르기 */
    private fun bat(w: String): Int {
        if (w.isEmpty()) return 0
        val c = w.last()
        if (c < '가' || c > '힣') return if (c.isDigit()) 1 else 0
        return (c - '가') % 28
    }
    private fun eun(w: String) = w + (if (bat(w) != 0) "은" else "는")
    private fun eul(w: String) = w + (if (bat(w) != 0) "을" else "를")
    private fun ro(w: String): String { val b = bat(w); return w + (if (b != 0 && b != 8) "으로" else "로") }
    private fun wichi(head: Double, la: Double, lo: Double, pa: Double, po: Double, m: Double): String {
        val b = sigye(head, bearing(la, lo, pa, po))
        return (if (b.isNotEmpty()) "$b " else "") + mMal(m)
    }
    private fun mal(x: String, kkok: Boolean = false, malHagi: (String) -> Unit) {
        val t = System.currentTimeMillis()
        if (!kkok && t - banEum < 6000) return
        banEum = t
        malHagi(x)
    }
    private fun mokNm() = if (mokIreum.isEmpty()) "목적지" else mokIreum

    // MARK: 길 위치
    /** 점에서 길(선분들)까지 가장 가까운 거리와 그 자리의 순번 */
    private fun gilGeori(g: Gil, la: Double, lo: Double): Pair<Double, Int> {
        val p = g.pts
        var best = 1e9
        var bi = 0
        for (i in 0 until p.size - 1) {
            val ax = (p[i][1] - lo) * 88000; val ay = (p[i][0] - la) * 111000
            val bx = (p[i + 1][1] - lo) * 88000; val by = (p[i + 1][0] - la) * 111000
            val dx = bx - ax; val dy = by - ay; val l = dx * dx + dy * dy
            val tt = if (l > 0) max(0.0, min(1.0, -(ax * dx + ay * dy) / l)) else 0.0
            val cx = ax + tt * dx; val cy = ay + tt * dy
            val d = sqrt(cx * cx + cy * cy)
            if (d < best) { best = d; bi = i }
        }
        return Pair(best, bi)
    }
    /** 길을 따라 남은 거리 */
    private fun namGil(g: Gil, i: Int, la: Double, lo: Double): Double {
        val p = g.pts
        var s = 0.0
        if (i + 1 < p.size) s += dist(la, lo, p[i + 1][0], p[i + 1][1])
        for (k in i + 1 until p.size - 1) s += dist(p[k][0], p[k][1], p[k + 1][0], p[k + 1][1])
        return s
    }

    private fun gilBatgi(la: Double, lo: Double, saero: Boolean = false) {
        if (!itda || batneunJung) return
        val t = System.currentTimeMillis()
        if (t - bulTime < 45000 && !saero) return
        bulTime = t
        batneunJung = true
        jinanJari.add(doubleArrayOf(la, lo)); if (jinanJari.size > 400) jinanJari.removeAt(0)
        gyeongyu?.let { if (Wichi.geori(la, lo, it[0], it[1]) < 400) { gyeongyu = null; Girok.namgi("gyeongyu_jinam", mapOf("ir" to gyeongyuIreum)) } }
        val q = HashMap(mapOf(
            "la1" to String.format(java.util.Locale.US, "%.5f", la), "lo1" to String.format(java.util.Locale.US, "%.5f", lo),
            "la2" to String.format(java.util.Locale.US, "%.5f", mokLat), "lo2" to String.format(java.util.Locale.US, "%.5f", mokLon)
        ))
        gyeongyu?.let { q["la3"] = String.format(java.util.Locale.US, "%.5f", it[0]); q["lo3"] = String.format(java.util.Locale.US, "%.5f", it[1]) }
        val mok0 = Pair(mokLat, mokLon)
        Tongsin.json("gilmat.php", q, 10000) { o ->
            batneunJung = false
            if (o == null || !o.optBoolean("ok") || !itda || mok0 != Pair(mokLat, mokLon)) return@json
            val pa = o.optJSONArray("pts") ?: return@json
            val pts = ArrayList<DoubleArray>()
            for (i in 0 until pa.length()) { val a = pa.optJSONArray(i) ?: continue; pts.add(doubleArrayOf(a.optDouble(0), a.optDouble(1))) }
            if (pts.size < 2) return@json
            gil = Gil(pts, strs(o.optJSONArray("gil")), objs(o.optJSONArray("guides")), o.optJSONObject("mun"),
                o.optString("mokGil", ""), o.optString("mokGeonmul", ""))
            gdMal.clear()
            Girok.namgi("chamat_gil", mapOf("m" to o.optInt("meter")))
            // 2.98.0 ④ 돌아가는 길 — 길에서 벗어나 새로 받은 길이면 처음 길과 견주어 한 번
            val old = ihalNam
            if (AnnaeSeoljeong.deuraibingDoem && old != null && System.currentTimeMillis() - ihalTime < 180000) {
                ihalNam = null
                dolMal = dolaMal(gil!!, o.optDouble("meter", 0.0), old)
            }
        }
    }
    private fun strs(a: JSONArray?): List<String> { val l = ArrayList<String>(); if (a != null) for (i in 0 until a.length()) l.add(a.optString(i, "")); return l }
    private fun objs(a: JSONArray?): List<JSONObject> { val l = ArrayList<JSONObject>(); if (a != null) for (i in 0 until a.length()) a.optJSONObject(i)?.let { l.add(it) }; return l }

    /** 2.98.0 다리·터널·지하차도는 지도 알림과 터널 알림이 따로 말하므로 큰길 알림에서 뺌 */
    private fun teukGil(n: String) = n.contains("대교") || n.contains("터널") || n.contains("지하차도") || n.contains("고가") || n.endsWith("교")

    /** 2.98.0 ④ 돌아가는 길 말 — 새 길의 남은 거리와 지나는 큰길, 처음 길과의 차이 */
    private fun dolaMal(g: Gil, newM: Double, oldM: Double): String {
        var s = "미리 알아본 길과 다른 길로 가고 있어, 지금 자리에서 길을 다시 알아보았습니다. ${eun(mokNm())} 이 길로 약 ${mMal(newM)} 남았습니다."
        val cha = newM - oldM
        s += if (cha >= 1000) " 처음 길보다 약 ${mMal(cha)} 더 돌아갑니다." else if (cha <= -1000) " 처음 길보다 약 ${mMal(-cha)} 짧습니다." else " 처음 길과 거리는 비슷합니다."
        val ir = ArrayList<String>()
        for (n in g.gil) { if (n.isNotEmpty() && !teukGil(n) && !ir.contains(n)) { ir.add(n); if (ir.size >= 3) break } }
        if (ir.isNotEmpty()) s += " " + ir.dropLast(1).joinToString("") { "$it, " } + eul(ir.last()) + " 지나 갑니다."
        Girok.namgi("deuraibing_dol", mapOf("cha" to cha.toInt()))
        return s
    }

    /** 2.98.0 ③ 다음 큰길 알림 — 지금 길과 다른 이름의 큰길(300미터 넘게 이어짐)이 앞에 다가오면 한 번 */
    private fun daeumGil(g: Gil, gi: Int, la: Double, lo: Double, sok: Double): String? {
        val p = g.pts
        if (gi + 1 >= p.size || gi >= g.gil.size) return null
        val cur = g.gil[gi]
        if (cur.isNotEmpty()) deulGil.add(cur)
        val ap = max(300.0, min(800.0, sok * 25))
        var s = dist(la, lo, p[gi + 1][0], p[gi + 1][1])
        var k = gi + 1
        while (k + 1 < p.size && k < g.gil.size && s <= ap) {
            val nm = g.gil[k]
            if (nm.isNotEmpty() && nm != cur && !teukGil(nm) && !deulGil.contains(nm)) {
                var c = 0.0; var j = k
                while (j + 1 < p.size && j < g.gil.size && (g.gil[j] == nm || g.gil[j].isEmpty()) && c < 300) { c += dist(p[j][0], p[j][1], p[j + 1][0], p[j + 1][1]); j++ }
                if (c >= 300) {
                    deulGil.add(nm)
                    if (s < 100) return null   // 너무 가까우면 늦은 말이 되므로 조용히
                    Girok.namgi("deuraibing_daeum", mapOf("gil" to nm))
                    return "곧 ${ro(nm)} 들어섭니다. 약 ${mMal(s)} 앞입니다."
                }
            }
            s += dist(p[k][0], p[k][1], p[k + 1][0], p[k + 1][1])
            k++
        }
        return null
    }

    /** 꺾는 곳에서 몇 시 방향으로 꺾는지 — 길 모양(들어오는 쪽과 나가는 쪽)으로 셈 */
    private fun kkeokBang(g: Gil, ga: Double, go: Double): String {
        val p = g.pts
        var bi = 0
        var bd = 1e9
        for (i in p.indices) { val d = dist(ga, go, p[i][0], p[i][1]); if (d < bd) { bd = d; bi = i } }
        var a: DoubleArray? = null
        var b: DoubleArray? = null
        for (j in bi - 1 downTo 0) if (dist(p[j][0], p[j][1], ga, go) >= 25) { a = p[j]; break }
        for (j in bi + 1 until p.size) if (dist(p[j][0], p[j][1], ga, go) >= 25) { b = p[j]; break }
        if (a == null || b == null) return ""
        return sigye(bearing(a[0], a[1], ga, go), bearing(ga, go, b[0], b[1]))
    }

    private fun munJari(g: Gil): Pair<Double, Double> {
        val m = g.mun
        if (m != null && m.has("lat") && m.has("lon")) return Pair(m.optDouble("lat"), m.optDouble("lon"))
        return Pair(mokLat, mokLon)
    }

    /** 목적지 근처 내리는 곳 안내 한 덩어리 */
    private fun hachaMal(g: Gil, la: Double, lo: Double, head: Double, gi: Int): String {
        val jigeumGil = g.gil.getOrNull(gi) ?: ""
        val namM = namGil(g, gi, la, lo)
        val mp = munJari(g)
        val bang = sigye(head, bearing(la, lo, mp.first, mp.second))
        val s = ArrayList<String>()
        if (jigeumGil.isNotEmpty()) s.add("지금 ${eul(jigeumGil)} 달리고 있습니다.")
        val nm = mokNm()
        val gilBit = if (g.mokGil.isNotEmpty() && g.mokGil != jigeumGil) " ${ro(g.mokGil)} 들어가" else " 이 길을 따라"
        s.add("${eun(nm)}$gilBit 약 ${mMal(namM)} 가면 있습니다.")
        if (bang.isNotEmpty()) s.add("지금 자리에서 보면 ${bang}입니다.")
        // 마지막 꺾는 곳이 아직 앞에 있으면 함께 말함
        val k = g.guides.size - 1
        if (k >= 0 && !gdMal.containsKey(k)) {
            val gd = g.guides[k]
            val ga = gd.optDouble("lat"); val go = gd.optDouble("lon")
            val dg = dist(la, lo, ga, go)
            val bb = kkeokBang(g, ga, go)
            if (dg < namM && bb.isNotEmpty() && bb != "12시 방향") {
                gdMal[k] = "h"
                val gm = gd.optString("geonmul", "")
                s.add("약 ${mMal(dg)} 앞 " + (if (gm.isNotEmpty()) "$gm 앞 " else "") + "꺾는 곳에서 ${ro(bb)} 꺾어야 합니다.")
            }
        }
        if (g.mokGeonmul.isNotEmpty() && !g.mokGeonmul.contains(nm) && !nm.contains(g.mokGeonmul)) s.add("건물 이름은 ${g.mokGeonmul}입니다.")
        val munGil = g.mun?.optString("gil", "") ?: ""
        if (munGil.isNotEmpty()) s.add("문은 $munGil 쪽에 있습니다.")
        else if (g.mokGil.isNotEmpty()) s.add("건물은 ${g.mokGil}에 붙어 있습니다.")
        return s.joinToString(" ")
    }

    /** 2.31.0 (261009-A19, 이사장님 승인) 받아 둔 차 길을 따라 남은 거리 — 길 위(100미터 안)에 있을 때만, 아니면 null(아이폰과 같음) */
    fun namEunGilGeori(w: Jari): Double? {
        val g = gil ?: return null
        if (!itda) return null
        val (gd0, gi) = gilGeori(g, w.lat, w.lon)
        if (gd0 > 100) return null
        return namGil(g, gi, w.lat, w.lon)
    }

    /** 차 안 안내가 위치를 받을 때마다 부름(AnnaeEngine.chaAnnae). 말했으면 참 */
    fun salpim(w: Jari, malHagi: (String) -> Unit): Boolean {
        if (!itda) return false
        val la = w.lat; val lo = w.lon
        val sokM = w.sokdo
        if (w.banghyang >= 0 && sokM > 1.5) chaBang = w.banghyang
        val head = if (chaBang >= 0) chaBang else -1.0
        val lv = jeongdo
        val t = System.currentTimeMillis()
        val dMok = dist(la, lo, mokLat, mokLon)
        meolJikim.boda(dMok)
        val g = gil
        if (g == null) gilBatgi(la, lo)
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 시속 120킬로미터 넘게 달리거나 기차·고속버스로 알고 있으면 길 벗어남·멀어짐을 말하지 않음
        //   (기차 선로는 찻길과 달라 "길에서 벗어났습니다"가 되풀이되던 일, 아이폰과 같음)
        val tg = YeojeongEngine.talgeot
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 10분 안에 기차 빠르기로 달렸거나 빠르기로 기차로 알아챘으면 기차로 봄
        //   (이용자가 차·택시라고 하신 때만 빼고). 기차·고속버스에서는 「여기서 세워 달라고 하십시오」도 하지 않음(아이폰과 같음)
        val yy = YeojeongEngine.jigeum
        val chaHwakjeong = yy != null && yy.barojabeum && yy.talgeot == Talgeot.CHA
        val gicha = tg == Talgeot.GICHA || tg == Talgeot.GOSOKBEOSEU ||
            (!chaHwakjeong && (YeojeongEngine.choegeunGicha || YeojeongEngine.sokdoChujeong == Talgeot.GICHA))
        val gosok = sokM * 3.6 > 120 || gicha
        if (gosok) { bulSijak = 0L; meolSijak = 0L }

        // 2.98.0 ④ 새 길을 받았으면 돌아가는 길 말을 먼저
        dolMal?.let { dolMal = null; mal(it, true, malHagi); return true }
        if (g != null) {
            val (gd0, gi) = gilGeori(g, la, lo)
            val namM = namGil(g, gi, la, lo)
            if (gd0 <= 100) gilNam = namM
            // 내리는 곳 안내 — 모든 단계
            if (!hacha500 && namM <= 600 && dMok > 120) { hacha500 = true; mal(hachaMal(g, la, lo, head, gi), true, malHagi); return true }
            if (!hacha100 && !gicha && (namM <= 100 || dMok <= 80)) {
                hacha100 = true
                val mp = munJari(g)
                val bang = sigye(head, bearing(la, lo, mp.first, mp.second))
                // 2.504.0 택시 요금을 세는 중이면 내리실 때 요금도 함께
                val yo = if (TaxiMiteo.doljung) " " + TaxiMiteo.jigeumMal() else ""
                mal("곧 " + (if (bang.isNotEmpty()) "${bang}에 " else "") + mokNm() + "입니다. 내리실 준비를 하십시오." + yo, true, malHagi)   // 2.48.0 100미터에서는 내릴 준비
                return true
            }
            // 2.48.0 (261015-A36, 이사장님 승인 2026-10-15 「1」) 30미터 앞 — 내리셔도 좋다고, 내리시면 점지도를 살핀다고(아이폰 2.77.0과 같음)
            if (!hacha30 && !gicha && (namM <= 30 || dMok <= 30)) {
                hacha30 = true
                mal(Annae.naerimMal(mokNm()), true, malHagi)
                return true
            }
            // 길 벗어남 — 모든 단계. 100미터 넘게 15초
            if (gd0 > 100 && sokM > 2 && !gosok) {
                if (bulSijak == 0L) bulSijak = t
                if (t - bulSijak > 15000 && t - bulMal > 60000) {
                    bulMal = t
                    bulSijak = 0L
                    // 열두째 과제 — 거듭 멀어지시면 가실 곳이 바뀌셨는지 한 번 여쭙고, 그 뒤로는 길만 조용히 다시 받음(도착 전이면 5분마다 한 번 알림)
                    val jr = wichi(head, la, lo, mokLat, mokLon, dMok)
                    when (meolJikim.beoseo(dMok, hacha30, t / 1000.0)) {
                        GasilNoki.Meol.Mal.BOTONG -> mal("길에서 벗어났습니다. ${eun(mokNm())} 지금 ${jr}입니다.", true, malHagi)
                        GasilNoki.Meol.Mal.YEOJJUM -> {
                            Girok.namgi("meol_yeojjum", mapOf("m" to dMok.toInt(), "naerim" to hacha30))
                            gilBatgi(la, lo, true)
                            mal("${mokNm()}에서 계속 멀어지고 있습니다. 지금 ${jr}입니다. 가실 곳이 바뀌셨으면 새로 가실 곳을 말씀해 주십시오. 그만 가시려면 안내 끝이라고 말씀하십시오.", true, malHagi)
                            return true
                        }
                        GasilNoki.Meol.Mal.DASI -> {
                            gilBatgi(la, lo, true)
                            mal("아직 ${mokNm()}에서 멀어지고 있습니다. 지금 ${jr}입니다.", true, malHagi)
                            return true
                        }
                        GasilNoki.Meol.Mal.JOYONG -> { gilBatgi(la, lo, true); return false }
                    }
                    if (AnnaeSeoljeong.deuraibingDoem) gilNam?.let { ihalNam = it; ihalTime = t }   // 2.98.0 ④
                    gilBatgi(la, lo, true)
                    return true
                }
            } else bulSijak = 0L
            if (meolJikim.joyong) return false   // 열두째 과제 — 떠나온 곳으로 되돌아가는 꺾을 곳은 말하지 않음
            // 2.98.0 ③ 드라이빙 모드 — 다음 큰길 미리 알림(길 위에 있을 때만, 기차 빼고)
            if (AnnaeSeoljeong.deuraibingDoem && !gicha && gd0 <= 60 && t - banEum >= 6000) {
                daeumGil(g, gi, la, lo, sokM)?.let { mal(it, false, malHagi); return true }
            }
            // 꺾을 곳 미리 알림 — 보통은 마지막 꺾는 곳만, 자세히는 꺾는 곳마다
            val gds = g.guides
            // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」, 아이폰과 같음) 드라이빙 모드를 켜 두셨으면 안내 정도와 상관없이 꺾는 곳마다 미리 알림
            val lvGd = if (AnnaeSeoljeong.deuraibingDoem && !gicha) 3 else lv
            for (k in gds.indices) {
                if (lvGd < 2) break
                val majimak = k == gds.size - 1
                if (lvGd == 2 && !majimak) continue
                val ga = gds[k].optDouble("lat"); val go = gds[k].optDouble("lon")
                val dg = dist(la, lo, ga, go)
                val ap = max(120.0, min(300.0, (if (sokM > 0) sokM else 10.0) * 12))
                val st = gdMal[k]
                if (dg < ap && dg > 25 && (st == null || st == "h") && t - banEum >= 6000) {
                    val bb = kkeokBang(g, ga, go)
                    gdMal[k] = "1"
                    if (bb.isNotEmpty() && bb != "12시 방향") {
                        val gm = gds[k].optString("geonmul", "")
                        val ir = gds[k].optString("ireum", "")
                        val ap2 = if (gm.isNotEmpty()) "$gm 앞 " else if (ir.isNotEmpty()) "$ir 쪽 " else ""
                        mal("다음 ${ap2}꺾는 곳에서 ${ro(bb)} 꺾어야 " + (if (majimak) "목적지 쪽입니다." else "길대로 갑니다."), false, malHagi)
                        return true
                    }
                }
                if (lv == 3 && dg <= 25 && gdMal[k] == "1" && gd0 < 40) { gdMal[k] = "2"; mal("길대로 가고 있습니다.", false, malHagi); return true }
            }
        }

        // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」, 아이폰과 같음) 드라이빙 모드 — 앞쪽 단속카메라·구간 단속·과속방지턱·휴게소·졸음쉼터
        if (AnnaeSeoljeong.deuraibingDoem && !gicha && t - banEum >= 6000) {
            val x = DeuraibingAllim.salpim(w, head)
            if (x != null) { mal(x, false, malHagi); return true }
        }

        // 멀어짐 — 보통 이상. 30초 넘게 거리가 200미터 넘게 늘면
        if (lv >= 2 && !gosok && !meolJikim.joyong) {
            if (meolSijak == 0L || dMok < meolGeori) { meolSijak = t; meolGeori = dMok }
            else if (t - meolSijak > 30000 && dMok - meolGeori > 200 && t - meolMal > 90000) {
                meolMal = t; meolSijak = t; meolGeori = dMok
                mal("목적지에서 멀어지고 있습니다. ${eun(mokNm())} 지금 ${wichi(head, la, lo, mokLat, mokLon, dMok)}입니다.", true, malHagi)
                return true
            }
        }

        // 오래 서 있음 — 자세히만. 꺾는 곳 40미터 안(신호 대기)은 빼고 1분
        if (lv == 3) {
            if (sokM < 1) {
                if (seoSijak == 0L) seoSijak = t
                val sagori = g?.guides?.any { dist(la, lo, it.optDouble("lat"), it.optDouble("lon")) < 40 } ?: false
                if (!sagori && t - seoSijak > 60000 && t - seoMal > 120000) {
                    seoMal = t
                    mal("${((t - seoSijak) / 60000.0).roundToInt()}분째 서 있습니다. ${eun(mokNm())} ${wichi(head, la, lo, mokLat, mokLon, dMok)}입니다.", false, malHagi)
                    return true
                }
            } else seoSijak = 0L
        }
        return false
    }
}
