// 안드로이드 길눈 2.502.0 (261206 대클, 이사장님 승인 「그래」, 아이폰 BeoseuTagi.swift 와 같음) 버스 타기 —
//   타실 버스 하나만 지켜보고, 버스 안에서는 정류장마다 알림.
//   12-06 저녁 종각 정류장에서 「버스로」를 고르신 뒤 오는 버스 서른 대를 한 덩이로 길게 읽고는 10분 동안 아무 말이 없었고,
//   그 사이 안내가 꺼져 버스 안에서 정류장 안내가 하나도 없던 일.
//   나스: beoseu.php a=douchak(오는 버스), a=jinan(앞쪽 정류장 가운데 그 버스가 서는 곳), a=naeril(내리실 정류장)
package kr.or.ada.app.gilnun

import android.os.Handler
import android.os.Looper
import org.json.JSONObject

object BeoseuTagi {
    enum class Sangtae { EOPSEUM, BEONHO_MUREUM, GIDARIM, TAGO }
    var sangtae = Sangtae.EOPSEUM
        private set
    var noseon = ""
        private set
    private var jr: Jeongryujang? = null
    private var mok: Triple<Double, Double, String>? = null
    private data class Naeril(val nm: String, val no: String, val lat: Double, val lon: Double)
    private var naeril: Naeril? = null
    private val main = Handler(Looper.getMainLooper())
    private var dolm: Runnable? = null
    private var majimakMal = ""
    private var majimakMalTtae = 0L
    private var gotMalSu = 0
    private var ppareunSu = 0
    private val allin = HashSet<String>()
    private var jinanTtae = 0L

    /** 정류장에 닿음 — 타실 버스를 여쭘(이미 정하셨으면 그 버스를 바로 지켜봄) */
    fun jeongryujangDochak(j: Jeongryujang, mokLat: Double, mokLon: Double, mokIreum: String) {
        jr = j
        mok = Triple(mokLat, mokLon, mokIreum)
        if (noseon.isNotEmpty() && sangtae != Sangtae.TAGO) { gidarimSijak(); return }
        sangtae = Sangtae.BEONHO_MUREUM
        Girok.namgi("beoseu_beonho_mureum", mapOf("jr" to j.ireum))
        MalHagi.beoseuBeonhoMutgi("${j.ireum} 정류장입니다. 타실 버스 번호를 말씀해 주십시오. 오는 버스를 모두 들으시려면 오는 버스 다라고 하십시오.")
    }

    private val BEONHO_RE = Regex("(N|n|엔|새벽|급행|간선|지선|마을)?[0-9]{2,4}(-[0-9])?")

    /** 말에서 버스 번호를 찾음 — 「7212번」, 「471번 탈 거야」 */
    fun beonhoChatgi(z: String): String? {
        val t = z.replace(" ", "")
        val m = BEONHO_RE.find(t) ?: return null
        return m.value.replace("엔", "N").replace("n", "N").replace("간선", "").replace("지선", "").replace("마을", "")
    }

    /** 타실 버스를 정함 — 정류장을 모르면 가까운 정류장을 찾아 씀 */
    fun beonhoJeong(n: String) {
        noseon = n
        Girok.namgi("beoseu_beonho", mapOf("noseon" to n))
        if (jr != null) { gidarimSijak(); return }
        val w = Wichi.jigeum
        if (w == null) { Sori.mal("${n}번을 지켜보겠습니다. 자리를 잡는 대로 가까운 정류장을 찾겠습니다."); return }
        Beoseu.gakkaun(w.lat, w.lon) { l ->
            main.post {
                val j = l?.firstOrNull()
                if (j == null) { Sori.mal("가까운 정류장을 찾지 못했습니다."); return@post }
                jr = j
                gidarimSijak()
            }
        }
    }

    /** 오는 버스를 모두 읽음(물으실 때만) */
    fun moduIlgi() {
        val j = jr ?: run { Sori.mal("정류장을 아직 모릅니다."); return }
        Beoseu.douchak(j) { m -> main.post { Sori.mal(m, MalGeup.JEONGBO) } }
    }

    private fun gidarimSijak() {
        val j = jr ?: return
        sangtae = Sangtae.GIDARIM
        gotMalSu = 0; ppareunSu = 0; majimakMal = ""; allin.clear()
        Sori.mal("${noseon}번을 지켜보겠습니다. 오면 바로 알려 드리고, 타시면 정류장마다 알려 드립니다.")
        mok?.let { m ->
            Tongsin.json("beoseu.php", mapOf("a" to "naeril", "noseon" to noseon, "lat" to Chatgi.f6(m.first), "lon" to Chatgi.f6(m.second))) { o ->
                val x = o?.optJSONArray("jeong")?.optJSONObject(0) ?: return@json
                val la = Jeomjido.su(x, "lat") ?: return@json
                val lo = Jeomjido.su(x, "lon") ?: return@json
                main.post {
                    naeril = Naeril(x.optString("nm"), x.optString("no"), la, lo)
                    Girok.namgi("beoseu_naeril", mapOf("nm" to x.optString("nm"), "jr" to j.ireum))
                }
            }
        }
        dolgiSijak(20000)
    }

    private fun dolgiSijak(gan: Long) {
        dolm?.let { main.removeCallbacks(it) }
        val r = object : Runnable {
            override fun run() {
                if (sangtae == Sangtae.GIDARIM) gidarimSalpim() else if (sangtae == Sangtae.TAGO) taneunSalpim() else return
                main.postDelayed(this, gan)
            }
        }
        dolm = r
        main.post(r)
    }

    private fun gidarimSalpim() {
        val j = jr ?: return
        val w = Wichi.jigeum
        if (w != null && w.sokdo > 5 && !w.georeumChu) {
            ppareunSu += 1
            if (ppareunSu >= 2) { taneunSijak(); return }
        } else ppareunSu = 0
        val q = hashMapOf("a" to "douchak", "lat" to Chatgi.f6(j.lat), "lon" to Chatgi.f6(j.lon), "nm" to j.ireum)
        if (j.no.isNotEmpty()) q["no"] = j.no
        val n = noseon
        Tongsin.json("beoseu.php", q, 10000) { o -> main.post { gidarimDap(o, n) } }
    }

    private fun gidarimDap(o: JSONObject?, n: String) {
        if (sangtae != Sangtae.GIDARIM || noseon != n) return
        val rows = o?.optJSONArray("rows")
        var r: JSONObject? = null
        if (rows != null) for (i in 0 until rows.length()) {
            val x = rows.optJSONObject(i) ?: continue
            if (x.optString("noseon").replace(" ", "") == n) { r = x; break }
        }
        if (r == null) {
            if (majimakMal.isEmpty()) {
                majimakMal = "eopseum"
                Sori.mal("이 정류장에 ${n}번 도착 정보가 없습니다. 번호가 맞는지, 길 건너 정류장인지 살펴 주십시오. 오는 버스를 모두 들으시려면 오는 버스 다라고 하십시오.")
            }
            return
        }
        var mal = ""
        var got = false
        val c = r.optString("cheot", "")
        if (c.isNotEmpty()) {
            got = c.contains("곧 도착") || c.contains("전역 출발") || Regex("^[0-9]+초후").containsMatchIn(c)
            Regex("([0-9]+)분").find(c)?.let { mal = "약 ${it.groupValues[1]}분 뒤" }
            Regex("\\[([0-9]+)번째 전\\]").find(c)?.let { mal = "${it.groupValues[1]}정거장 전" + (if (mal.isEmpty()) "" else ", $mal") }
            if (c.contains("운행종료")) mal = "운행이 끝났습니다"
            if (c.contains("출발대기")) mal = "아직 출발 전입니다"
        } else if (r.has("cho")) {
            val s = r.optInt("cho", 99999)
            got = s < 60
            mal = if (s < 60) "곧 도착" else "약 ${s / 60}분 뒤"
            val jn = r.optInt("jeon", -1)
            if (jn >= 0) mal = "${jn}정거장 전, $mal"
        }
        if (r.optBoolean("jeosang1", false) || r.optBoolean("jeosang", false)) mal += ", 저상버스"
        if (got) {
            gotMalSu += 1
            if (gotMalSu <= 3) {
                Sori.mal(if (gotMalSu == 1) "${n}번이 곧 도착합니다. 정류장 앞쪽에서 기다리십시오." else "${n}번이 곧 들어옵니다.", MalGeup.GYEONGGO)
                Jindong.dochak()
            }
            return
        }
        gotMalSu = 0
        if (mal.isEmpty()) return
        val now = System.currentTimeMillis()
        if (mal != majimakMal && now - majimakMalTtae > 55000) {
            majimakMal = mal
            majimakMalTtae = now
            Sori.mal("${n}번, ${mal}입니다.")
        }
    }

    private fun taneunSijak() {
        sangtae = Sangtae.TAGO
        allin.clear()
        Girok.namgi("beoseu_tam", mapOf("noseon" to noseon))
        val ne = naeril?.let { " 내리실 정류장은 ${it.nm}입니다." } ?: ""
        Sori.mal("${noseon}번에 타신 것으로 보입니다. 정류장마다 알려 드리겠습니다.$ne")
        dolgiSijak(8000)
    }

    private fun taneunSalpim() {
        val w = Wichi.jigeum ?: return
        if (w.georeumChu || w.ochae > 60) return
        naeril?.let { nr ->
            val d = Wichi.geori(w.lat, w.lon, nr.lat, nr.lon)
            if (d <= 60 && allin.add("naeril_dochak")) {
                Sori.mal("${nr.nm} 정류장입니다. 여기서 내리십시오.", MalGeup.GYEONGGO)
                Jindong.dochak()
                main.postDelayed({ kkeut() }, 60000)
                return
            }
            // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 서울 밖처럼 앞쪽 정류장 자료가 없어
            //   「다음 정류장에서 내리십니다」가 나오지 않을 때를 위해, 내리실 정류장 400미터 안에 들면 알람(아이폰과 같음)
            if (d <= 400 && allin.add("naerim_allam")) {
                Jindong.naerimJeon()
                Sori.mal("곧 내리실 ${nr.nm} 정류장입니다. 하차 벨을 누를 준비를 하십시오.", MalGeup.ANNAE)
                Girok.namgi("beoseu_naerim_allam", mapOf("nm" to nr.nm, "m" to d.toInt()))
            }
        }
        val now = System.currentTimeMillis()
        if (now - jinanTtae < 12000) return
        jinanTtae = now
        val head = if (w.jinhaeng >= 0) w.jinhaeng else w.banghyang
        val n = noseon
        Tongsin.json("beoseu.php", mapOf("a" to "jinan", "noseon" to n, "head" to String.format("%.0f", head),
            "lat" to Chatgi.f6(w.lat), "lon" to Chatgi.f6(w.lon))) { o ->
            main.post {
                if (sangtae != Sangtae.TAGO) return@post
                val l = o?.optJSONArray("jeong") ?: return@post
                val ap = l.optJSONObject(0) ?: return@post
                val nm = ap.optString("nm")
                val m = ap.optDouble("m", 9999.0)
                val no = ap.optString("no").ifEmpty { nm }
                val ne = naeril
                if (m <= 150 && allin.add(no)) {
                    var mal = "이번 정류장은 ${nm}입니다."
                    if (ne != null && ne.no == no) {
                        mal += " 내리실 정류장입니다. 하차 벨을 누르십시오."
                    } else if (l.length() > 1) {
                        val dum = l.optJSONObject(1)
                        if (dum != null) {
                            mal += " 다음은 ${dum.optString("nm")}입니다."
                            if (ne != null && dum.optString("no") == ne.no) {
                                mal += " 다음 정류장에서 내리십니다."
                                if (allin.add("naerim_allam")) Jindong.naerimJeon()   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 한 번만
                            }
                        }
                    }
                    Sori.mal(mal, if (ne?.no == no) MalGeup.GYEONGGO else MalGeup.ANNAE)
                    Girok.namgi("beoseu_jinan", mapOf("nm" to nm, "m" to m.toInt()))
                }
            }
        }
    }

    /** 버스 안내를 마침(내리셨거나 하던 일 멈춤·여정 끝) */
    fun kkeut(mal: Boolean = false) {
        if (sangtae == Sangtae.EOPSEUM && noseon.isEmpty()) return
        dolm?.let { main.removeCallbacks(it) }
        dolm = null
        if (mal && sangtae == Sangtae.TAGO) Sori.mal("버스 안내를 마칩니다.")
        Girok.namgi("beoseu_kkeut", mapOf("noseon" to noseon, "sangtae" to sangtae.name))
        sangtae = Sangtae.EOPSEUM
        noseon = ""
        jr = null
        naeril = null
        allin.clear()
    }
}
