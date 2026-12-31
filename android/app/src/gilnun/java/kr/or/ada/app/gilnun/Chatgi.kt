// 안드로이드 길눈 — 찾기(묶음 b1 목적지와 여정, 아이폰 Chatgi.swift 를 같은 나스 약속으로 옮김)
// 나스 자료 창고에 묻는 일을 한 곳에 모읍니다(웹 길눈·아이폰 길눈이 쓰는 자료 창고를 그대로 씀).
//   jeom.php a=jangso      이름·주소로 곳 찾기(가까운 곳부터)
//   jeom.php a=jimyeong    좌표를 주소로
//   jarimal.php            지금 내 자리를 한 문장으로(가까운 출구·건물까지)
//   chatta.php a=gil       지금 달리는 길 이름과 동네
//   neagori.php            둘레의 사거리·갈림길
// 결과는 모두 화면 줄(main)에서 돌려줍니다(Tongsin.json 과 같음).
package kr.or.ada.app.gilnun

import org.json.JSONObject
import java.util.Locale

/** 곳 하나 — 이름, 주소, 자리(아이폰 Jangso 와 같음). 다른 묶음도 이 꼴을 함께 씀 */
data class Jangso(val ireum: String, val juso: String, val lat: Double, val lon: Double) {
    val id: String get() = "$ireum|$lat|$lon"

    fun json(): JSONObject = JSONObject().put("ireum", ireum).put("juso", juso).put("lat", lat).put("lon", lon)

    companion object {
        fun batgi(o: JSONObject?): Jangso? {
            if (o == null) return null
            val la = Jeomjido.su(o, "lat") ?: return null
            val lo = Jeomjido.su(o, "lon") ?: return null
            return Jangso(Jeomjido.gul(o, "ireum"), Jeomjido.gul(o, "juso"), la, lo)
        }
    }
}

/** 둘레의 사거리·갈림길 하나 */
data class Neagori(val lat: Double, val lon: Double, val mal: String)

object Chatgi {
    fun f6(x: Double): String = String.format(Locale.US, "%.6f", x)
    fun f5(x: Double): String = String.format(Locale.US, "%.5f", x)

    private fun jari(q: HashMap<String, String>) {
        val w = Wichi.jigeum ?: return
        q["lat"] = f6(w.lat)
        q["lon"] = f6(w.lon)
    }

    /** 이름이나 주소로 곳 찾기 — 못 받으면 null, 없으면 빈 목록 */
    /** 2.504.0 (261213-A120, 아이폰 I119와 같음) 특별시·광역시 시청은 정식 이름으로 찾음(「부산시청」에 부산시청우체국을 찾던 일) */
    private val sicheongIreum = mapOf("서울시청" to "서울특별시청", "부산시청" to "부산광역시청", "대구시청" to "대구광역시청", "인천시청" to "인천광역시청",
        "광주시청" to "광주광역시청", "대전시청" to "대전광역시청", "울산시청" to "울산광역시청", "세종시청" to "세종특별자치시청")

    /** 2.509.0 (261220, 이사장님 「대전 국립묘지」) 흔히 부르는 이름으로 못 찾으면 공식 이름으로 다시 */
    private val DAREUN = listOf("국립묘지" to listOf("현충원", "민주묘지", "호국원"), "현충사" to listOf("현충원"))
    /** 2.512.0 (261220, 아이폰 dasiMal 과 같음) 낱말이 끼거나 차례가 달라 못 찾으면 다시 찾을 말들 — (찾을 말, 찾은 이름에 꼭 있어야 할 낱말) */
    fun dasiMal(mal: String): List<Pair<String, String>> {
        val rip = listOf("국립", "시립", "도립", "구립")
        val t = ArrayList<String>()
        for (w in mal.split(" ").filter { it.isNotEmpty() }) {
            val k = rip.firstOrNull { w.startsWith(it) && w.length > it.length + 1 }
            if (k != null) { t.add(k); t.add(w.substring(k.length)) } else t.add(w)
        }
        if (t.size < 2) return emptyList()
        val r = ArrayList<Pair<String, String>>()
        fun neo(a: List<String>, p: String) { val m = a.joinToString(" "); if (m.isNotEmpty() && m != mal && r.none { it.first == m }) r.add(m to p) }
        for (i in t.indices) if (t[i] in rip) neo(t.filterIndexed { k, _ -> k != i }, t[i])
        for (i in 1 until t.size - 1) neo(t.filterIndexed { k, _ -> k != i }, t[i])
        neo(listOf(t.joinToString("")), "")
        if (t.size == 2) neo(listOf(t[1], t[0]), "")
        return r.take(5)
    }
    /** 2.509.0 (261220, 이사장님 1시 12분 시험 — 「버스 가는 고속버스는 없습니다」, 「박물관 가는 비행기는 없습니다」) 섬 이름만 말씀하시면 그 섬 */
    val SEOM_IREUM = mapOf("해운대" to Jangso("해운대", "부산광역시 해운대구", 35.1587, 129.1604), "제주도" to Jangso("제주도", "제주특별자치도 제주시", 33.4996, 126.5312), "제주" to Jangso("제주도", "제주특별자치도 제주시", 33.4996, 126.5312), "울릉도" to Jangso("울릉도", "경상북도 울릉군", 37.4845, 130.9057))
    /** 2.516.6 (12-26 「부산 중구청 가자」에 전기차충전소를 잡던 일, 아이폰과 같음) 특별시·광역시를 뗀 이름이 말씀과 똑같은 곳이 맨 먼저, 말씀에 없는 충전소·주차장·교차로는 뒤로 */
    private fun meonjeo(l: List<Jangso>, mal: String): List<Jangso> {
        fun ppaen(s: String): String { var r = s.replace(" ", ""); for (k in listOf("특별자치시", "특별자치도", "특별시", "광역시")) r = r.replace(k, ""); return r }
        val q = ppaen(mal)
        val dwi = listOf("교차로", "사거리", "삼거리", "네거리", "정류장", "정류소", "주차장", "충전소", "별관", "영업점", "우체국")
        return l.sortedBy { j -> val n = ppaen(j.ireum); if (n == q) 0 else if (dwi.any { n.endsWith(it) && !q.contains(it) }) 2 else 1 }
    }
    fun jangso(mal: String, kkeut0: (List<Jangso>?) -> Unit) {
        val kkeut: (List<Jangso>?) -> Unit = { l -> kkeut0(l?.let { meonjeo(it, mal) }) }
        SEOM_IREUM[mal.replace(" ", "")]?.let { kkeut(listOf(it)); return }
        val namu = ArrayList<Pair<String, String>>(dasiMal(mal))
        for ((a, bs) in DAREUN) if (mal.contains(a)) for (b in bs) namu.add(mal.replace(a, b) to "")
        fun haebogi(m: Pair<String, String>, cheot: List<Jangso>?) {
            jangso1(m.first) { l0 ->
                val l = l0?.filter { m.second.isEmpty() || (it.ireum + it.juso).contains(m.second) }
                if (!l.isNullOrEmpty() || namu.isEmpty()) kkeut(if (l.isNullOrEmpty()) (cheot ?: l) else l) else haebogi(namu.removeAt(0), cheot ?: l)
            }
        }
        // 2.514.0 (아이폰과 같음) 「서울 용산구청」「부산 중구청」 — 지역 이름을 떼고 그 지역에서 찾아 정말 그 지역에 있는 곳만
        val wj = Wichi.jigeum
        val cheot: (String, (List<Jangso>?) -> Unit) -> Unit = { m, k -> if (wj != null) got(m, wj.lat, wj.lon, k) else jangso1(m, null, null, k) }   // 열셋째 과제
        cheot(mal) { l0 ->
            val t0 = mal.split(" ").filter { it.isNotEmpty() }
            val jd = if (l0.isNullOrEmpty() && t0.size >= 2) ArrayList(Gyeonggye.ireumChatgi(t0[0])) else ArrayList()
            if (!l0.isNullOrEmpty()) { kkeut(l0); return@cheot }
            fun dara() {
                if (jd.isEmpty()) { if (namu.isEmpty()) kkeut(l0) else haebogi(namu.removeAt(0), l0); return }
                val j = jd.removeAt(0)
                jangso1(t0.drop(1).joinToString(" "), j.la, j.lo) { l ->
                    val x = l?.filter { j.matna(it.lat, it.lon) }
                    if (x.isNullOrEmpty()) dara() else { Girok.namgi("jiyeok_chatgi", mapOf("mal" to mal.take(30), "su" to x.size)); kkeut(x) }
                }
            }
            dara()
        }
    }
    /** 2.516.9 (할일장 대클 6번, 아이폰과 같음) 둘레 400미터 안에서 이름이 한두 글자만 다른 정식 장소 — 받아쓰기가 잘못 들은 이름 바로잡기. 없으면 null */
    fun bareunIreum(nm: String, la: Double, lo: Double, kkeut: (Jangso?) -> Unit) {
        val z = nm.replace(" ", "")
        if (z.length < 3) { kkeut(null); return }
        val qs = linkedSetOf(nm, z.take(2), z.take(maxOf(2, z.length / 2))).toList()
        val mok = ArrayList<Jangso>()
        fun goreugi() {
            val h = mok.mapNotNull { j ->
                val g = Wichi.geori(la, lo, j.lat, j.lon)
                val jz = j.ireum.replace(" ", "")
                if (g > 400 || jz == z || jz.length != z.length) null
                else { val d = Jeulgyeo.geori(z, jz); if (d < 1 || d > maxOf(1, z.length / 4)) null else Triple(j, d, g) }
            }
            kkeut(h.minWithOrNull(compareBy<Triple<Jangso, Int, Double>>({ it.second }, { it.third }))?.first)
        }
        fun dara(i: Int) { if (i >= qs.size) { goreugi(); return }; jangso1(qs[i], la, lo) { a -> a?.let { mok.addAll(it) }; dara(i + 1) } }
        dara(0)
    }
    /** 열셋째 과제 — 이름이 아닌 말을 떼고 찾고, 같은 이름은 가까운 곳부터. 가까이에 없으면 지금 계신 시·도를 붙여 한 번 더(아이폰과 같음) */
    fun got(q0: String, la: Double, lo: Double, kkeut: (List<Jangso>?) -> Unit) {
        val q = GotGoreugi.dadeum(q0)
        fun ge(j: Jangso) = Wichi.geori(la, lo, j.lat, j.lon).toDouble()
        fun gol(l: List<Jangso>, x: String) = GotGoreugi.goreugi(l, x, { it.ireum }, { ge(it) })
        fun ga(x: String) = jangso1(x, la, lo) { l0 ->
            if (l0 == null) { kkeut(null); return@jangso1 }
            val l = gol(l0, x)
            val sido = KolJiyeok.majimak?.sido ?: ""
            if (sido.isEmpty() || !GotGoreugi.meonBiseut(l.firstOrNull()?.ireum, l.firstOrNull()?.let { ge(it) } ?: 0.0, x)) { kkeut(l); return@jangso1 }
            jangso1("$sido $x", la, lo) { b0 ->
                val b = gol(b0 ?: emptyList(), x)
                val c = b.firstOrNull()
                if (c != null && !GotGoreugi.meonBiseut(c.ireum, ge(c), x)) {
                    Girok.namgi("got_sido_dasi", mapOf("mal" to x.take(20), "got" to c.ireum.take(20)))
                    kkeut(b + l.filter { j -> b.none { it.ireum == j.ireum && it.juso == j.juso } })
                } else kkeut(l)
            }
        }
        val jr = GotGoreugi.jongRyu(q)
        if (jr == null) ga(q)
        else jangso1(jr, la, lo) { l -> if (l != null && l.any { GotGoreugi.gateun(it.ireum, jr) && ge(it) <= GotGoreugi.MEOLDA }) kkeut(gol(l, jr)) else ga(q) }
    }
    private fun jangso1(mal: String, gLa: Double? = null, gLo: Double? = null, kkeut: (List<Jangso>?) -> Unit) {
        val mal0 = mal.replace(" ", "")
        val jeongsik = sicheongIreum[mal0]
        val q = hashMapOf("a" to "jangso", "q" to (jeongsik ?: mal))
        jari(q)
        if (gLa != null && gLo != null) { q["lat"] = String.format(java.util.Locale.US, "%.6f", gLa); q["lon"] = String.format(java.util.Locale.US, "%.6f", gLo) }
        Tongsin.json("jeom.php", q) { o ->
            if (o == null) { kkeut(null); return@json }
            val out = ArrayList<Jangso>()
            val rows = o.optJSONArray("rows")
            if (rows != null) for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val la = Jeomjido.su(r, "lat") ?: continue
                val lo = Jeomjido.su(r, "lon") ?: continue
                out.add(Jangso(Jeomjido.gul(r, "ireum"), Jeomjido.gul(r, "juso"), la, lo))
            }
            // 2.504.0 (261213-A120) 이름이 꼭 같은 곳을 맨 앞으로
            val i = out.indexOfFirst { val n = it.ireum.replace(" ", ""); n == mal0 || n == jeongsik }
            if (i > 0) out.add(0, out.removeAt(i))
            kkeut(out)
        }
    }

    /** 2.504.0 (이사장님 2026-12-11 「1」 5번, 아이폰과 같음) 그 곳 이름으로 둘레 찾기(dulle.php)를 물어 안내 전화를 받음 — 이름, 전화 */
    fun anaeJeonhwa(ireum: String, lat: Double, lon: Double, kkeut: (Pair<String, String>?) -> Unit) {
        Tongsin.json("dulle.php", mapOf("a" to "chatgi", "q" to ireum, "lat" to f6(lat), "lon" to f6(lon))) { o ->
            val rows = o?.optJSONArray("rows")
            var hit: Pair<String, String>? = null
            if (rows != null) for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val ph = r.optString("jeonhwa", ""); val nm = r.optString("ireum", "")
                if (ph.isNotEmpty() && nm.replace(" ", "").contains(ireum.replace(" ", ""))) { hit = nm to ph; break }
            }
            kkeut(hit)
        }
    }

    /** 좌표를 주소로 — 못 받거나 비면 null */
    fun juso(lat: Double, lon: Double, kkeut: (String?) -> Unit) {
        Tongsin.json("jeom.php", mapOf("a" to "jimyeong", "lat" to f6(lat), "lon" to f6(lon))) { o ->
            val j = o?.let { Jeomjido.gul(it, "juso") } ?: ""
            kkeut(if (j.isEmpty()) null else j)
        }
    }

    /** 지금 내 자리 자료(jarimal.php) 통째로 — 못 받으면 null */
    fun jarimalJson(lat: Double, lon: Double, kkeut: (JSONObject?) -> Unit) {
        Tongsin.json("jarimal.php", mapOf("lat" to f6(lat), "lon" to f6(lon)), 10000, kkeut)
    }

    /** 지금 달리는 길 이름과 동네 — 못 받으면 null */
    fun gil(lat: Double, lon: Double, kkeut: (Pair<String, String>?) -> Unit) {
        Tongsin.json("chatta.php", mapOf("a" to "gil", "lat" to f5(lat), "lon" to f5(lon))) { o ->
            if (o == null) { kkeut(null); return@json }
            kkeut(Jeomjido.gul(o, "gil") to Jeomjido.gul(o, "dong"))
        }
    }

    /** 둘레 1킬로미터의 사거리·갈림길 — 못 받으면 null */
    fun neagori(lat: Double, lon: Double, kkeut: (List<Neagori>?) -> Unit) {
        Tongsin.json("neagori.php", mapOf("lat" to f5(lat), "lon" to f5(lon), "ban" to "1000")) { o ->
            if (o == null) { kkeut(null); return@json }
            val out = ArrayList<Neagori>()
            val rows = o.optJSONArray("rows")
            if (rows != null) for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val la = Jeomjido.su(r, "lat") ?: continue
                val lo = Jeomjido.su(r, "lon") ?: continue
                out.add(Neagori(la, lo, Jeomjido.gul(r, "mal")))
            }
            kkeut(out)
        }
    }
}
