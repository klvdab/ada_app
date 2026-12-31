// 드라이빙 모드 더하기 — 2.504.0 (261212, 대클, 이사장님 승인 2026-12-12 「다 넣어야지」, 아이폰 DeuraibingDeo.swift 와 같음)
// 택시·남의 차를 타고 가시는 분이 기사님을 돕고, 돌아가는 길이나 요금에 속지 않도록:
//   ① 둘레 단속카메라(과속·신호·구간 단속, 제한 속도)·과속방지턱·휴게소·졸음쉼터 미리 알림 — 협회 서버 chaanjeon.php
//   ② 지금 달리는 속도와 앞쪽 단속카메라의 제한 속도 ③ 다음 휴게소·졸음쉼터
//   ④ 택시 요금 세기(시간거리병산제·심야 할증·서울 시계외 할증) — 지역 요금표는 협회 서버 taxi_yogeum.json
//   운전을 시키는 말은 하지 않음. 방향은 시계 방향으로.
package kr.or.ada.app.gilnun

import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

object DeuraibingAllim {
    private class Geot(
        val jong: String, val lat: Double, val lon: Double, val se: Int, val jehan: Int,
        val gugan: String, val guganM: Int, val ireum: String, val gareum: String, val bang: String
    ) { val ki: String get() = String.format(Locale.US, "%s%.5f%.5f", jong, lat, lon) }

    private var L: List<Geot> = emptyList()
    private var batTtae = 0L
    private var batLat = 0.0
    private var batLon = 0.0
    @Volatile private var batneunJung = false
    private val malhan = HashMap<String, Long>()
    private var teokTtae = 0L
    var apJehan = 0
        private set
    var apJehanM = 0.0
        private set

    private fun f5(v: Double) = String.format(Locale.US, "%.5f", v)

    private fun batgi(la: Double, lo: Double) {
        if (batneunJung) return
        batneunJung = true
        Tongsin.json("chaanjeon.php", mapOf("la" to f5(la), "lo" to f5(lo), "r" to "2500"), 10000) { o ->
            batneunJung = false
            val a = o?.optJSONArray("L")
            if (o == null || !o.optBoolean("ok") || a == null) return@json
            L = (0 until a.length()).mapNotNull { pulgi(a.optJSONArray(it)) }
            batTtae = System.currentTimeMillis(); batLat = la; batLon = lo
        }
    }

    private fun pulgi(x: JSONArray?): Geot? {
        if (x == null || x.length() < 4) return null
        val la = x.optDouble(1); val lo = x.optDouble(2)
        return when (x.optString(0)) {
            "k" -> if (x.length() >= 9) Geot("k", la, lo, x.optInt(3), x.optInt(4), x.optString(5), x.optInt(6), x.optString(7), "", "") else null
            "t" -> Geot("t", la, lo, 0, 0, "", 0, x.optString(3), "", "")
            "h" -> if (x.length() >= 7) Geot("h", la, lo, 0, 0, "", 0, x.optString(3), x.optString(4), x.optString(5)) else null
            else -> null
        }
    }

    fun bangMal(b: String): String = listOf("상행", "하행", "양방향").firstOrNull { b.contains(it) } ?: ""

    fun mMal(m: Double): String {
        if (m >= 1000) {
            val k = (m / 100).roundToInt() / 10.0
            return if (k == floor(k)) "${k.toInt()}킬로미터" else "${k}킬로미터"
        }
        return "${max(50, (m / 50).roundToInt() * 50)}미터"
    }

    fun danSokMal(se: Int): String = when (se) { 1 -> "과속 단속"; 2 -> "신호 단속"; 4 -> "과속과 신호 단속"; else -> "단속" }

    private fun chaGak(b: Double, head: Double): Double { var c = abs(b - head) % 360; if (c > 180) c = 360 - c; return c }

    /** 차 안 안내 중(드라이빙 모드)에 위치가 올 때마다 — 할 말이 있으면 돌려줌 */
    fun salpim(w: Jari, head: Double): String? {
        val t = System.currentTimeMillis()
        val sokKm = w.sokdo * 3.6
        if (t - batTtae > 25000 || Wichi.geori(batLat, batLon, w.lat, w.lon) > 700) batgi(w.lat, w.lon)
        if (head < 0 || sokKm < 15) return null
        var jehan = 0; var jehanM = 99999.0
        var mal: String? = null
        for (g in L) {
            val d = Wichi.geori(w.lat, w.lon, g.lat, g.lon)
            val b = Jeomjido.bangwi(w.lat, w.lon, g.lat, g.lon)
            if (chaGak(b, head) > 30 || d < 20) continue
            if (g.jong == "k" && g.jehan > 0 && d < jehanM && d < 1500) { jehan = g.jehan; jehanM = d }
            if (mal != null || malhan.containsKey(g.ki)) continue
            when (g.jong) {
                "k" -> {
                    val ap = max(300.0, min(600.0, w.sokdo * 15))
                    if (d > ap) continue
                    var m: String
                    if (g.gugan == "1") {
                        m = "${mMal(d)} 앞부터 구간 단속입니다."
                        if (g.guganM > 0) m += " 구간 길이는 ${mMal(g.guganM.toDouble())}입니다."
                        if (g.jehan > 0) m += " 제한 속도 ${g.jehan}킬로미터입니다."
                    } else if (g.gugan == "2") {
                        m = "${mMal(d)} 앞에서 구간 단속이 끝납니다."
                    } else {
                        m = "${mMal(d)} 앞 ${danSokMal(g.se)} 카메라입니다."
                        if (g.jehan > 0) m += " 제한 속도 ${g.jehan}킬로미터, 지금 시속 ${sokKm.roundToInt()}킬로미터입니다."
                    }
                    malhan[g.ki] = t; mal = m
                }
                "t" -> {
                    if (d > 90 || sokKm > 80 || t - teokTtae < 15000) continue
                    malhan[g.ki] = t; teokTtae = t
                    mal = "곧 과속방지턱입니다."
                }
                "h" -> {
                    if (d > 2000 || d < 500 || sokKm < 80 || listOf("택시", "퀵", "승강장").any { g.ireum.contains(it) }) continue   // 2.514.0 (아이폰과 같음) 고속도로에서만
                    val bm = bangMal(g.bang)
                    malhan[g.ki] = t
                    mal = "${mMal(d)} 앞에 ${g.ireum}" + (if (bm.isEmpty()) "" else "($bm)") + "가 있습니다."
                }
            }
        }
        apJehan = jehan; apJehanM = if (jehan > 0) jehanM else 0.0
        if (malhan.size > 200) { val it = malhan.entries.iterator(); while (it.hasNext()) if (t - it.next().value > 600000) it.remove() }
        mal?.let { Girok.namgi("deuraibing_dulle", mapOf("mal" to it)) }
        return mal
    }

    /** 「지금 몇 킬로야」 */
    fun sokdoMal(): String {
        val w = Wichi.jigeum
        if (w == null || System.currentTimeMillis() - w.ttae > 20000) return "지금 자리를 잡지 못해 속도를 알 수 없습니다."
        val km = (w.sokdo * 3.6).roundToInt()
        var m = if (km < 3) "지금은 서 있습니다." else "지금 시속 ${km}킬로미터입니다."
        if (apJehan > 0) m += " 앞쪽 ${mMal(apJehanM)} 단속카메라의 제한 속도는 ${apJehan}킬로미터입니다."
        Girok.namgi("deuraibing_sokdo", mapOf("km" to km, "jehan" to apJehan))
        return m
    }

    /** 「다음 휴게소 어디야」, 「졸음쉼터 어디야」 */
    fun hyugeMal(swimteoMan: Boolean, kkeut: (String) -> Unit) {
        val w = Wichi.jigeum
        if (w == null) { kkeut("지금 자리를 알 수 없어 휴게소를 찾지 못했습니다."); return }
        Tongsin.json("chaanjeon.php", mapOf("jong" to "h", "la" to f5(w.lat), "lo" to f5(w.lon)), 10000) { o ->
            val a = o?.optJSONArray("L")
            if (o == null || a == null) { kkeut("지금은 휴게소 자료를 받지 못했습니다. 조금 뒤에 다시 말씀해 주십시오."); return@json }
            val head = if (w.banghyang >= 0 && w.sokdo > 3) w.banghyang else -1.0
            var hyu: Pair<Geot, Double>? = null; var swim: Pair<Geot, Double>? = null
            for (i in 0 until a.length()) {
                val g = pulgi(a.optJSONArray(i)) ?: continue
                val dd = Wichi.geori(w.lat, w.lon, g.lat, g.lon)
                if (head >= 0 && chaGak(Jeomjido.bangwi(w.lat, w.lon, g.lat, g.lon), head) > 45) continue
                if (g.gareum == "졸음쉼터") { if (swim == null || dd < swim.second) swim = Pair(g, dd) }
                else if (hyu == null || dd < hyu.second) hyu = Pair(g, dd)
            }
            fun jul(p: Pair<Geot, Double>): String {
                val bm = bangMal(p.first.bang)
                return mMal(p.second) + (if (head < 0) " 떨어진 " else " 앞 ") + p.first.ireum + (if (bm.isEmpty()) "" else "($bm)")
            }
            var m = ""
            if (!swimteoMan) m = hyu?.let { "다음 휴게소는 ${jul(it)}입니다." } ?: "60킬로미터 안에 앞쪽 휴게소가 없습니다."
            if (swim != null) m += (if (m.isEmpty()) "" else " ") + "가까운 졸음쉼터는 ${jul(swim)}입니다."
            else if (swimteoMan) m = "60킬로미터 안에 앞쪽 졸음쉼터가 없습니다."
            if (head < 0) m += " 차가 달리는 쪽을 아직 몰라 가까운 차례로 말씀드렸습니다."
            Girok.namgi("deuraibing_hyuge", mapOf("mal" to m))
            kkeut(m)
        }
    }
}

object TaxiMiteo {
    private class Pyo {
        var gibon = 4800.0; var gibonM = 1600.0; var danM = 131.0; var danCho = 30.0
        var yagan: List<List<Int>> = listOf(listOf(22, 23, 20), listOf(23, 2, 40), listOf(2, 4, 20))
        var sigyeoe = 0.0
    }

    var doljung = false
        private set
    private var pyo = Pyo()
    private var pyoItda = false
    private var sido = ""
    private var sijakTtae = 0L
    private var yogeum = 0.0
    private var gachiM = 0.0
    private var dalinM = 0.0
    private var danSu = 0
    private var ap: Jari? = null
    private var deutneun = false
    private var pyoModu: JSONObject? = null

    private fun pyoGoreugi(sd: String): Pyo {
        val p = Pyo()
        val jy = pyoModu?.optJSONObject("jiyeok")
        pyoItda = jy?.has(sd) == true
        val o = jy?.optJSONObject(sd) ?: pyoModu?.optJSONObject("gita") ?: return p
        p.gibon = o.optDouble("gibon", p.gibon); p.gibonM = o.optDouble("gibonM", p.gibonM)
        p.danM = o.optDouble("danM", p.danM); p.danCho = o.optDouble("danCho", p.danCho)
        o.optJSONArray("yagan")?.let { a -> p.yagan = (0 until a.length()).map { i -> val r = a.optJSONArray(i); (0 until (r?.length() ?: 0)).map { r!!.optInt(it) } } }
        p.sigyeoe = o.optDouble("sigyeoe", 0.0)
        return p
    }

    private fun yaganPro(t: Long): Double {
        val h = Calendar.getInstance().apply { timeInMillis = t }.get(Calendar.HOUR_OF_DAY)
        for (y in pyo.yagan) {
            if (y.size < 3) continue
            val s = y[0]; val e = y[1]
            val an = if (s < e) h in s until e else (h >= s || h < e)
            if (an) return y[2].toDouble()
        }
        return 0.0
    }

    private fun sigyeoePro(): Double {
        val j = KolJiyeok.majimak ?: return 0.0
        return if (pyo.sigyeoe > 0 && j.sido != sido) pyo.sigyeoe else 0.0
    }

    private fun baegwon(w: Double): Int = (w / 100).roundToInt() * 100

    fun wonMal(w0: Double): String {
        val w = baegwon(w0)
        if (w < 10000) return String.format(Locale.KOREA, "%,d원", w)
        val man = w / 10000; val na = w % 10000
        return "${man}만" + (if (na > 0) String.format(Locale.KOREA, " %,d", na) else "") + "원"
    }

    fun sijak() {
        if (doljung) return
        doljung = true
        sido = KolJiyeok.majimak?.sido ?: ""
        sijakTtae = System.currentTimeMillis()
        gachiM = 0.0; dalinM = 0.0; danSu = 0; ap = null
        pyo = pyoGoreugi(sido)
        yogeum = pyo.gibon * (1 + yaganPro(sijakTtae) / 100)
        Tongsin.json("taxi_yogeum.json", mapOf("t" to (System.currentTimeMillis() / 3600000).toString()), 8000) { o ->
            if (o != null) pyoModu = o
            val sae = pyoGoreugi(sido)
            if (danSu == 0) { pyo = sae; yogeum = pyo.gibon * (1 + yaganPro(sijakTtae) / 100) } else pyo = sae
            Girok.namgi("taxi_sijak", mapOf("sido" to sido, "gibon" to pyo.gibon))
        }
        if (!deutneun) { deutneun = true; Wichi.deutgi { batgi(it) } }
    }

    private fun batgi(w: Jari) {
        if (!doljung) return
        if (w.jjimjak) return
        val a = ap
        ap = w
        if (a == null) return
        val dt = min(30.0, max(0.0, (w.ttae - a.ttae) / 1000.0))
        if (dt <= 0) return
        var d = Wichi.geori(a.lat, a.lon, w.lat, w.lon)
        // 2.516.19 (할일장 대클 138·178번, 아이폰과 같음) 폰이 빠르기를 안 주면(0) 달린 거리는 느는데 요금이 기본에서 안 오르던 일 — 자리가 오차보다 넉넉히 옮겨졌으면 거리와 때로 빠르기를 셈
        val v = if (w.sokdo < 1 && d >= max(15.0, w.ochae) && d / dt <= 45) d / dt else w.sokdo
        if (v < 1 && d < 15) d = 0.0
        if (v > 0) d = min(d, v * dt * 1.5 + 5)
        dalinM += d
        val gijun = pyo.danM / pyo.danCho
        gachiM += if (v >= gijun) d else dt * gijun
        // 기본 거리를 넘으면 거리 단위(서울 131미터)마다 100원 — 서울 5킬로미터면 (5000-1600)/131 = 25단위, 4,800원 + 2,500원
        val saeSu = if (gachiM > pyo.gibonM) floor((gachiM - pyo.gibonM) / pyo.danM).toInt() else 0
        if (saeSu > danSu) {
            val pro = yaganPro(w.ttae) + sigyeoePro()
            yogeum += (saeSu - danSu) * 100 * (1 + min(60.0, pro) / 100)
            danSu = saeSu
        }
    }

    fun jigeumMal(): String {
        if (!doljung) return "택시 요금은 지금 세고 있지 않습니다. 택시에 타시면서 택시 탔어라고 말씀하시면 그때부터 셉니다. 가실 곳이 정해져 있으면 길 미리 들려 줘라고 하셔도 어림 요금을 들려 드립니다."
        val bun = ((System.currentTimeMillis() - sijakTtae) / 60000.0).roundToInt()
        var m = "지금까지 약 ${wonMal(yogeum)}입니다. ${DeuraibingAllim.mMal(dalinM)}, ${bun}분 달렸습니다."
        if (!pyoItda) m += " 이 지역 요금표가 아직 없어 어림한 요금입니다."
        Girok.namgi("taxi_jigeum", mapOf("won" to baegwon(yogeum), "m" to dalinM.toInt(), "bun" to bun))
        return m
    }

    fun kkeut(jadong: Boolean = false): String {
        if (!doljung) return if (jadong) "" else "택시 요금은 세고 있지 않았습니다."
        doljung = false
        val bun = ((System.currentTimeMillis() - sijakTtae) / 60000.0).roundToInt()
        Girok.namgi("taxi_kkeut", mapOf("won" to baegwon(yogeum), "m" to dalinM.toInt(), "bun" to bun, "sido" to sido))
        return "택시 요금은 길눈 셈으로 약 ${wonMal(yogeum)}입니다. ${DeuraibingAllim.mMal(dalinM)}, ${bun}분 달렸습니다. 폰 위치로 센 것이라 몇백 원 다를 수 있습니다. 미터기 요금이 이보다 훨씬 많으면 기사님께 여쭤 보십시오."
    }
}
