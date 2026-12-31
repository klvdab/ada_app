// 안드로이드 길눈 — 즐겨찾기(묶음 b1, 아이폰 Jeulgyeo.swift 와 같음)
// 자주 가는 곳. 폰 안(filesDir/jeulgyeo.json)에 담고, 요즘 쓴 곳이 맨 위로 옵니다. 나스로 보내지 않습니다.
// 담기는 것은 반드시 주소와 함께(2026-09-11 이사장님 지시).
package kr.or.ada.app.gilnun

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import kotlin.math.abs

data class JeulgyeoHang(val ireum: String, val juso: String, val lat: Double, val lon: Double, val ttae: Long) {
    val id: String get() = "$ireum|$lat|$lon"
    val jangso: Jangso get() = Jangso(ireum, juso, lat, lon)
}

object Jeulgyeo {
    private var pail: File? = null
    var mokrok: List<JeulgyeoHang> = emptyList()
        private set

    fun sijak(c: Context) {
        if (pail != null) return
        val f = File(c.applicationContext.filesDir, "jeulgyeo.json")
        pail = f
        try {
            if (f.exists()) {
                val a = JSONArray(f.readText())
                val l = ArrayList<JeulgyeoHang>()
                for (i in 0 until a.length()) {
                    val o = a.optJSONObject(i) ?: continue
                    val la = Jeomjido.su(o, "lat") ?: continue
                    val lo = Jeomjido.su(o, "lon") ?: continue
                    l.add(JeulgyeoHang(Jeomjido.gul(o, "ireum"), Jeomjido.gul(o, "juso"), la, lo, o.optLong("ttae", 0L)))
                }
                mokrok = l
            }
        } catch (e: Exception) {
            Girok.namgi("jeulgyeo_oryu", mapOf("e" to (e.message ?: "")))
        }
    }

    fun itna(j: Jangso): Boolean =
        mokrok.any { it.ireum == j.ireum || (abs(it.lat - j.lat) < 0.00005 && abs(it.lon - j.lon) < 0.00005) }

    /** 담기 — 같은 이름이나 같은 자리가 이미 있으면 거짓 */
    fun damgi(j: Jangso): Boolean {
        if (itna(j)) return false
        mokrok = listOf(JeulgyeoHang(j.ireum, j.juso, j.lat, j.lon, System.currentTimeMillis())) + mokrok
        jeojang()
        Girok.namgi("jeulgyeo_damgi")
        return true
    }

    fun jiugi(h: JeulgyeoHang) {
        mokrok = mokrok.filter { it.id != h.id }
        jeojang()
    }

    /** 쓴 곳을 맨 위로 */
    fun sseum(j: Jangso) {
        val i = mokrok.indexOfFirst { it.ireum == j.ireum }
        if (i < 0) return
        val h = mokrok[i].copy(ttae = System.currentTimeMillis())
        mokrok = listOf(h) + mokrok.filterIndexed { k, _ -> k != i }
        jeojang()
    }

    /** 2.516.9 (할일장 대클 6번, 아이폰과 같음) 담아 둔 이름만 바꿈(자리는 그대로) — 「예」라고 하신 뒤에만 */
    fun ireumBakkugi(jeon: String, sae: String) {
        val i = mokrok.indexOfFirst { it.ireum == jeon }
        if (i >= 0) { val l = mokrok.toMutableList(); l[i] = l[i].copy(ireum = sae); mokrok = l; jeojang() }
        Girok.namgi("jeulgyeo_ireum_gochim")
    }
    private fun jeojang() {
        val f = pail ?: return
        val a = JSONArray()
        for (h in mokrok) {
            a.put(JSONObject().put("ireum", h.ireum).put("juso", h.juso).put("lat", h.lat).put("lon", h.lon).put("ttae", h.ttae))
        }
        try {
            val t = File(f.parentFile, f.name + ".tmp")
            t.writeText(a.toString())
            if (!t.renameTo(f)) { f.writeText(a.toString()); t.delete() }
        } catch (e: Exception) {
            Girok.namgi("jeulgyeo_oryu", mapOf("e" to (e.message ?: "")))
        }
    }

    // 2.516.4 과제 12(아이폰과 같음) — 길눈으로 다녀온 곳 30곳, 비슷하게 말씀하셔도 즐겨찾기·다녀온 곳에서 찾기
    var gatdeon: List<JeulgyeoHang> = emptyList()
        private set
    private var gatdeonIlgeum = false
    private fun gatdeonPail(): File? = pail?.let { File(it.parentFile, "gatdeon.json") }
    private fun gatdeonBureogi() {
        if (gatdeonIlgeum) return
        gatdeonIlgeum = true
        try {
            val f = gatdeonPail() ?: return
            if (!f.exists()) return
            val a = JSONArray(f.readText()); val l = ArrayList<JeulgyeoHang>()
            for (i in 0 until a.length()) { val o = a.optJSONObject(i) ?: continue
                l.add(JeulgyeoHang(o.optString("ireum"), o.optString("juso"), o.optDouble("lat"), o.optDouble("lon"), o.optLong("ttae", 0L))) }
            gatdeon = l
        } catch (e: Exception) { }
    }
    fun gatdeonGot(j: Jangso) {
        gatdeonBureogi()
        gatdeon = (listOf(JeulgyeoHang(j.ireum, j.juso, j.lat, j.lon, System.currentTimeMillis())) + gatdeon.filter { it.ireum != j.ireum }).take(30)
        try {
            val a = JSONArray()
            for (h in gatdeon) a.put(JSONObject().put("ireum", h.ireum).put("juso", h.juso).put("lat", h.lat).put("lon", h.lon).put("ttae", h.ttae))
            gatdeonPail()?.writeText(a.toString())
        } catch (e: Exception) { }
    }
    private val GYOCHA = Regex("(교차로|사거리|삼거리|오거리|입구|정류장|정류소|주차장|출구)$")
    private val GYOCHA_MAL = Regex("(교차로|사거리|삼거리|오거리|입구|정류장|정류소|주차장|출구)")
    private fun ttuk(s: String) = s.replace(Regex("[\\s.,·()\\-]"), "")
    fun geori(a: String, b: String): Int {
        if (a.isEmpty()) return b.length; if (b.isEmpty()) return a.length
        var p = IntArray(b.length + 1) { it }
        for (i in 1..a.length) { val c = IntArray(b.length + 1); c[0] = i
            for (j in 1..b.length) c[j] = minOf(p[j] + 1, c[j - 1] + 1, p[j - 1] + if (a[i - 1] == b[j - 1]) 0 else 1); p = c }
        return p[b.length]
    }
    private val HOSEON = Regex("[0-9]호선")
    /** 비슷한 곳 — (곳, 즐겨찾기인가) */
    fun biseutan(q: String): Pair<Jangso, Boolean>? {
        gatdeonBureogi()
        val qz = ttuk(q); if (qz.length < 2) return null
        var choe: Triple<Jangso, Boolean, Int>? = null
        for ((l, jg) in listOf(mokrok to true, gatdeon to false)) for (h in l) {
            val hz = ttuk(h.ireum); if (hz.length < 2) continue
            if (GYOCHA.containsMatchIn(hz) && !GYOCHA_MAL.containsMatchIn(qz)) continue
            val qh = HOSEON.find(qz)?.value; val hh = HOSEON.find(hz)?.value; if (qh != null && hh != null && qh != hh) continue   // 열셋째 과제 — 3호선을 말씀하셨는데 6호선을 권하지 않음
            var jeom = -1
            if (hz == qz) jeom = 100
            else if (qz.length >= (if (jg) 3 else 4) && hz.contains(qz)) jeom = 80 - (hz.length - qz.length)   // 다녀온 곳은 네 글자 넘게
            else if (jg && hz.length >= 3 && qz.contains(hz)) jeom = 70
            else { val d = geori(qz, hz); val mx = maxOf(qz.length, hz.length); val heo = if (mx >= 8) 2 else if (mx >= 5) 1 else 0; if (d <= heo) jeom = 60 - d * 10 }
            if (jeom >= 0) { jeom += if (jg) 5 else 0; if (choe == null || jeom > choe.third) choe = Triple(h.jangso, jg, jeom) }
        }
        return choe?.let { it.first to it.second }
    }
}
