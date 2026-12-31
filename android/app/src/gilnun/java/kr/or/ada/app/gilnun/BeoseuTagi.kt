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
    /** 열여섯째 과제(이사장님 12-31 17시 24분·26분, 아이폰과 같음) — 어디서 타셨든 지금 자리에서 다음 정류장을 찾아 말하고, 못 말한 정류장·지나친 정류장도 알아봄 */
    private var cheotMal = false
    private var apNo = ""
    private var apNm = ""
    private var naerilGakka = 99999.0

    /** 「143번 버스 탔어」 — 정류장에서 기다린 적이 없어도 바로 버스 안 안내 */
    /** 2.516.19 (할일장 대클 114번, 아이폰과 같음) 한 번에 가는 버스를 미리 정해 둠 */
    var gilMal: String? = null
        private set
    val naerilNm: String? get() = naeril?.nm
    fun miriJeong(h: Beoseu.HanBeon) {
        noseon = h.noseon
        naeril = Naeril(h.naeril.ireum, h.naeril.no, h.naeril.lat, h.naeril.lon)
        gilMal = h.mal
    }

    fun tatda(n: String) {
        if (n != noseon) { sangtae = Sangtae.EOPSEUM; naeril = null; gilMal = null }   // 다른 버스로 바로잡으심
        noseon = n
        if (YeojeongEngine.jigeum != null) AnnaeEngine.beoseuTatda() else tanHu()
    }

    /** 버스에 타신 뒤 — 번호를 알면 정류장마다 알리고, 모르면 번호를 말씀하시는 법을 알려 드림 */
    fun tanHu() {
        if (sangtae == Sangtae.TAGO) return
        if (noseon.isEmpty()) { Sori.mal("143번 버스 탔어처럼 버스 번호를 말씀해 주시면 정류장마다 알려 드립니다."); return }
        YeojeongEngine.jigeum?.mokjeok?.let { mok = Triple(it.lat, it.lon, it.ireum) }
        if (naeril == null) naerilChatgi()
        taneunSijak(true)
    }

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
        if (n != noseon) { naeril = null; gilMal = null }   // 2.516.19 다른 버스로 바꾸심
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
        if (naeril == null) naerilChatgi()
        jeomBatgi()
        dolgiSijak(20000)
    }

    private fun naerilChatgi() {
        val m = mok ?: return
        val n = noseon
        Tongsin.json("beoseu.php", mapOf("a" to "naeril", "noseon" to n, "lat" to Chatgi.f6(m.first), "lon" to Chatgi.f6(m.second))) { o ->
            val x = o?.optJSONArray("jeong")?.optJSONObject(0) ?: return@json
            val la = Jeomjido.su(x, "lat") ?: return@json
            val lo = Jeomjido.su(x, "lon") ?: return@json
            main.post {
                if (noseon != n) return@post
                naeril = Naeril(x.optString("nm"), x.optString("no"), la, lo)
                Girok.namgi("beoseu_naeril", mapOf("nm" to x.optString("nm"), "jr" to (jr?.ireum ?: "")))
                if (sangtae == Sangtae.TAGO) Sori.mal("내리실 정류장은 ${x.optString("nm")}입니다.")
            }
        }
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

    private fun taneunSijak(malsseum: Boolean = false) {
        sangtae = Sangtae.TAGO
        allin.clear()
        cheotMal = true; apNo = ""; apNm = ""; naerilGakka = 99999.0; jinanTtae = 0L
        Girok.namgi("beoseu_tam", mapOf("noseon" to noseon))
        val ne = naeril?.let { " 내리실 정류장은 ${it.nm}입니다." } ?: ""
        Sori.mal("${noseon}번에 타신 것으로 ${if (malsseum) "알겠습니다" else "보입니다"}. 정류장마다 알려 드리겠습니다.$ne")
        jeomBatgi()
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
                main.postDelayed({
                    val w2 = Wichi.jigeum
                    if (sangtae != Sangtae.TAGO) return@postDelayed
                    // 1분 뒤에도 빠르게 멀어지고 있으면 못 내리신 것 — 안내를 끝내지 않음
                    if (w2 != null && w2.sokdo > 3 && Wichi.geori(w2.lat, w2.lon, nr.lat, nr.lon) > 200) naerilJinachim(nr.nm) else kkeut()
                }, 60000)
                return
            }
            if (d < naerilGakka) naerilGakka = d
            if (naerilGakka <= 400 && d > naerilGakka + 300 && !allin.contains("naeril_dochak")) { naerilJinachim(nr.nm); return }
            // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 서울 밖처럼 앞쪽 정류장 자료가 없어
            //   「다음 정류장에서 내리십니다」가 나오지 않을 때를 위해, 내리실 정류장 400미터 안에 들면 알람(아이폰과 같음)
            if (d <= 400 && allin.add("naerim_allam")) {
                Jindong.naerimJeon()
                Sori.mal("곧 내리실 ${nr.nm} 정류장입니다. 하차 벨을 누를 준비를 하십시오.", MalGeup.ANNAE)
                Girok.namgi("beoseu_naerim_allam", mapOf("nm" to nr.nm, "m" to d.toInt()))
            }
        }
        val now = System.currentTimeMillis()
        if (now - jinanTtae < 7000) return   // 12초(실제로는 16초마다)였을 때 빨리 달리면 정류장을 건너뛰었음
        jinanTtae = now
        val head = if (w.jinhaeng >= 0) w.jinhaeng else w.banghyang
        val n = noseon
        // 2.516.19 (이사장님 2027-01-01 0시 41분) 정류장을 하나하나 점으로 — 지금 자리에서 다음 점이 어느 것인지 그때그때 새로 찾음(세지 않음). 점을 못 받았을 때만 예전처럼 서버에 물음
        val b = jeom
        if (b == null) jeomBatgi()
        else b.chatgi(w.lat, w.lon, head, w.sokdo)?.let { g ->
            val l = b.jul[g.l]; val x = l[g.k]; val d = l.getOrNull(g.k + 1); val ne = naeril
            val nam = ne?.let { b.nam(g, it.no, it.lat, it.lon) }
            jeongryuAllim(x.nm, x.no + "@" + g.k, g.m, d?.nm, nam, w.sokdo)
            return
        }
        Tongsin.json("beoseu.php", mapOf("a" to "jinan", "noseon" to n, "head" to String.format("%.0f", head),
            "lat" to Chatgi.f6(w.lat), "lon" to Chatgi.f6(w.lon))) { o ->
            main.post {
                if (sangtae != Sangtae.TAGO) return@post
                val l = o?.optJSONArray("jeong") ?: return@post
                val ap = l.optJSONObject(0) ?: return@post
                val nm = ap.optString("nm")
                val no = ap.optString("no").ifEmpty { nm }
                val dum = l.optJSONObject(1)
                val ne = naeril
                jeongryuAllim(nm, no, ap.optDouble("m", 9999.0), dum?.optString("nm"), if (ne != null && ne.no == no) 0 else if (ne != null && dum?.optString("no") == ne.no) 1 else null, w.sokdo)
            }
        }
    }

    /** 다음 정류장 한 점을 알림 — nm 이름, no 그 점의 이름표, m 거기까지, dum 그다음 이름, nam 내리실 곳까지 남은 정거장(0이면 여기서 내리심, 모르면 null) */
    private fun jeongryuAllim(nm: String, no: String, m: Double, dum: String?, nam: Int?, sokdo: Double) {
        val gakka = Math.max(150.0, Math.min(350.0, sokdo * 14))   // 빨리 달릴수록 멀리서 미리
        daeumNm = nm; daeumNam = nam
        // 말씀드리지 못한 채 지나간 정류장(터널에서 위치가 끊긴 때 등) — 지금 자리로 바로 맞춤
        if (apNo.isNotEmpty() && apNo != no && !allin.contains(apNo) && sokdo > 2 && m > gakka) {
            allin.add(apNo)
            Sori.mal("$apNm 정류장을 지났습니다. 다음 정류장은 ${nm}입니다.")
            Girok.namgi("beoseu_nochim", mapOf("nm" to apNm, "daeum" to nm))
        } else if (cheotMal && m > gakka) Sori.mal("다음 정류장은 ${nm}입니다." + (if (nam != null && nam > 0) " 내리실 곳까지 ${nam + 1}정거장 남았습니다." else ""))
        cheotMal = false
        apNo = no; apNm = nm
        if (m <= gakka && allin.add(no)) {
            var mal = "이번 정류장은 ${nm}입니다."
            if (nam == 0) mal += " 내리실 정류장입니다. 하차 벨을 누르십시오."
            else {
                if (!dum.isNullOrEmpty()) mal += " 다음은 ${dum}입니다."
                if (nam == 1) {
                    mal += " 다음 정류장에서 내리십니다."
                    if (allin.add("naerim_allam")) Jindong.naerimJeon()   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 한 번만
                } else if (nam != null && nam % 3 == 0) mal += " 내리실 곳까지 ${nam}정거장 남았습니다."
            }
            Sori.mal(mal, if (nam == 0) MalGeup.GYEONGGO else MalGeup.ANNAE)
            Girok.namgi("beoseu_jinan", mapOf("nm" to nm, "m" to m.toInt(), "nam" to (nam ?: -1), "jeom" to (jeom != null)))
        }
    }

    // 정류장 점
    private var jeom: BeoseuJeom? = null
    private var jeomNoseon = ""
    private var jeomTtae = 0L
    private var daeumNm = ""
    private var daeumNam: Int? = null
    private fun jeomBatgi() {
        val n = noseon; val w = Wichi.jigeum ?: return
        val now = System.currentTimeMillis()
        if (n.isEmpty() || (jeom != null && jeomNoseon == n) || (jeomNoseon == n && now - jeomTtae < 30000)) return
        jeom = null; jeomNoseon = n; jeomTtae = now
        Tongsin.json("beoseu_gil.php", mapOf("a" to "jeom", "noseon" to n, "lat" to Chatgi.f6(w.lat), "lon" to Chatgi.f6(w.lon)), 16000) { o ->
            val a = o?.optJSONArray("jul")
            val jul = ArrayList<List<BeoseuJeom.Jeom>>()
            if (a != null) for (i in 0 until a.length()) {
                val x = a.optJSONArray(i) ?: continue
                val l = ArrayList<BeoseuJeom.Jeom>()
                for (k in 0 until x.length()) { val r = x.optJSONObject(k) ?: continue; val la = Jeomjido.su(r, "lat") ?: continue; val lo = Jeomjido.su(r, "lon") ?: continue; l.add(BeoseuJeom.Jeom(r.optString("nm"), r.optString("no"), la, lo)) }
                if (l.size > 1) jul.add(l)
            }
            main.post { if (noseon == n && jul.isNotEmpty()) { jeom = BeoseuJeom(jul); Girok.namgi("beoseu_jeom", mapOf("noseon" to n, "su" to jul.sumOf { it.size })) } }
        }
    }

    /** 「몇 정거장 남았어」·「지금 어디쯤이야」 — 버스 안에서만, 지금 찾은 점으로 */
    fun jigeumMal(): String? {
        if (sangtae != Sangtae.TAGO || daeumNm.isEmpty()) return null
        val ne = naeril; val nam = daeumNam
        return "다음 정류장은 ${daeumNm}입니다." + (if (ne == null) "" else if (nam == 0) " 거기서 내리십니다." else if (nam != null) " 내리실 ${ne.nm}까지 ${nam + 1}정거장 남았습니다." else " 내리실 곳은 ${ne.nm}입니다.")
    }

    /** 내리실 정류장을 지나치심 — 다음 정류장에서 내리시게 */
    private fun naerilJinachim(nm: String) {
        naeril = null
        Girok.namgi("beoseu_jinachim", mapOf("nm" to nm))
        Sori.mal("내리실 $nm 정류장을 지나신 것 같습니다. 하차 벨을 누르시고 다음 정류장에서 내려 주십시오.", MalGeup.GYEONGGO)
        Jindong.dochak()
        cheotMal = true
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
        gilMal = null
        jeom = null; jeomNoseon = ""; daeumNm = ""; daeumNam = null
        allin.clear()
    }
}
