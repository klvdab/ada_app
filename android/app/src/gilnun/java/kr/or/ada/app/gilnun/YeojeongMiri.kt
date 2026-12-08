package kr.or.ada.app.gilnun

/** 2.503.0 (261208, 이사장님 승인 「1」, 아이폰과 같음) 여정 미리 듣기 — 짠 여정 계획을 움직이지 않고 차례마다 미리 들어 봄.
 *  걷기는 걷는 길 조각마다(길 이름·꺾는 방향·걸음 수·건널목), 지하철은 타는 역·호선·방면·지나는 역 수·갈아타는 곳·내리는 문 쪽·빠른 하차 문,
 *  기차·비행기·배·버스는 오늘 시각과 챙길 것. 미리 듣는 동안에는 실제 안내를 시작하지 않음. 다음·이전·다시·출발·그만 */
object YeojeongMiri {
    var gye: Gyehoek? = null
        private set
    var i = 0
        private set
    private val mal = HashMap<Int, String>()
    private val batneun = HashSet<Int>()
    private val kkeutDeul = HashMap<Int, MutableList<(String) -> Unit>>()
    private var jeongeun = false

    val hwalseong: Boolean get() = gye != null

    fun sijak(malHagi: (String) -> Unit, danchu: Boolean = false): Boolean {
        val jj = GilGyehoek.jeanJung
        val jg = GilGyehoek.jigeum
        if (jj != null) { gye = jj; i = 0; jeongeun = true }
        else if (jg != null) { gye = jg; i = minOf(jg.i, jg.gugan.size - 1); jeongeun = false }
        else return false
        mal.clear(); batneun.clear(); kkeutDeul.clear()
        val g = gye!!
        Girok.namgi("miri_deutgi", mapOf("mok" to g.mokjeok.take(30), "su" to g.gugan.size))
        deutgi(malHagi, danchu, "여정 미리 듣기입니다. ${g.mokjeok}까지 모두 ${g.gugan.size}차례입니다. 움직이지 않고 차례마다 미리 들려 드립니다. 다음, 이전, 다시, 출발, 그만이라고 말씀하시거나 단추를 누르십시오. ")
        if (i + 1 < g.gugan.size) batgi(i + 1, null)
        return true
    }

    fun geuman() { gye = null; mal.clear(); batneun.clear(); kkeutDeul.clear() }

    fun daeum(malHagi: (String) -> Unit, danchu: Boolean = false) {
        val g = gye ?: return
        if (i + 1 >= g.gugan.size) {
            malHagi("마지막 차례였습니다. " + if (jeongeun) "이 길로 출발하시려면 출발이라고 말씀하십시오." else "미리 듣기를 마치시려면 그만이라고 말씀하십시오.")
            return
        }
        i += 1
        deutgi(malHagi, danchu)
        if (i + 1 < g.gugan.size) batgi(i + 1, null)
    }

    fun ijeon(malHagi: (String) -> Unit, danchu: Boolean = false) {
        if (gye == null) return
        if (i == 0) { deutgi(malHagi, danchu, "첫 차례입니다. "); return }
        i -= 1
        deutgi(malHagi, danchu)
    }

    fun dasi(malHagi: (String) -> Unit, danchu: Boolean = false) = deutgi(malHagi, danchu)

    fun chulbal(malHagi: (String) -> Unit) {
        val jj = jeongeun
        if (jj) GilGyehoek.jeanGaengsin()
        GilGyehoek.miriButeo?.let { mb -> if (jj) { malHagi("이 길은 ${mb.first}에서 떠나는 길이라 지금 자리에서는 안내를 시작하지 않습니다. ${mb.first}에 닿으셔서 가실 곳을 말씀해 주십시오."); return } }
        geuman()
        val gu = if (jj) GilGyehoek.hwakjeong() else null
        if (gu != null) MalHagi.gyehoekGuganSijak(gu, "네, 이 길로 안내합니다. ")
        else malHagi("미리 듣기를 마칩니다. 하던 안내를 이어 갑니다.")
    }

    private fun chasuMal(k: Int) = if (k < GilGyehoek.chasu.size) GilGyehoek.chasu[k] else "${k + 1}번째"

    private fun deutgi(malHagi: (String) -> Unit, danchu: Boolean, ap: String = "") {
        if (jeongeun) GilGyehoek.jeanGaengsin()
        val k = i
        mal[k]?.let { malHagi(ap + it); return }
        if (danchu) Sori.mal(ap + "${chasuMal(k)} 차례를 알아보고 있습니다. ")
        val ap2 = if (danchu) "" else ap
        batgi(k) { m -> if (gye != null && i == k) malHagi(ap2 + m) }
    }

    private fun batgi(k: Int, kkeut: ((String) -> Unit)?) {
        mal[k]?.let { kkeut?.invoke(it); return }
        if (kkeut != null) kkeutDeul.getOrPut(k) { mutableListOf() }.add(kkeut)
        val g = gye ?: return
        if (k >= g.gugan.size || k in batneun) return
        batneun.add(k)
        val gu = g.gugan[k]
        var sla = 0.0; var slo = 0.0
        val mb = GilGyehoek.miriButeo
        if (k == 0 && jeongeun && mb != null) { sla = mb.second; slo = mb.third }
        else if (k == 0 || (!jeongeun && k == g.i)) Wichi.jigeum?.let { sla = it.lat; slo = it.lon }
        else { sla = g.gugan[k - 1].lat; slo = g.gugan[k - 1].lon }
        val gyeMok = g.mokjeok
        chaRyeMal(gu, k, g.gugan.size, sla, slo, gyeMok) { m ->
            batneun.remove(k)
            if (gye?.mokjeok != gyeMok) return@chaRyeMal
            mal[k] = m
            val fs = kkeutDeul.remove(k) ?: mutableListOf()
            fs.forEach { it(m) }
        }
    }

    private fun chaRyeMal(gu: Gugan, k: Int, su: Int, sla: Double, slo: Double, gyeMok: String, kkeut: (String) -> Unit) {
        val c = chasuMal(k)
        var t = "$c 차례, " + (if (k == 0 || gu.buteo.isEmpty()) "" else "${gu.buteo}에서 ") + "${GilGyehoek.talMal(gu.tal)} ${gu.mok}까지, 대략 ${GilGyehoek.bunMal(gu.bun)} 걸립니다. "
        if (gu.sigak.isNotEmpty()) t += gu.sigak + ". "
        val dwi = { m: String ->
            var s = t + m
            if (gu.deo.isNotEmpty()) s += gu.deo + " "
            s += if (k + 1 >= su) "이 차례가 끝나면 ${gyeMok}에 닿으십니다. " else "다음 차례를 들으시려면 다음이라고 말씀하십시오. "
            kkeut(s)
        }
        when (gu.tal) {
            "georeum" -> georeumMal(sla, slo, gu.lat, gu.lon, dwi)
            "jihacheol" -> jihaMal(gu, sla, slo, dwi)
            "beoseu" -> dwi("버스 번호와 타는 정류장은 이 차례를 시작하시면 그 자리에서 가장 빨리 오는 버스로 알려 드립니다. ")
            "cha" -> dwi("차는 복지콜이나 택시로 부르실 수 있습니다. 이 차례를 시작하시면 차 부르기를 도와 드립니다. ")
            "gicha" -> dwi("역에 닿으시면 역무원 불러 줘라고 말씀하셔서 타는 곳까지 도움을 청하실 수 있습니다. ")
            "bihaenggi" -> dwi("공항에 닿으시면 항공사 카운터의 교통약자 도움을 청하십시오. ")
            else -> dwi("")
        }
    }

    private fun georeumMal(sla: Double, slo: Double, mla: Double, mlo: Double, kkeut: (String) -> Unit) {
        if (sla == 0.0 || mla == 0.0) { kkeut("지금 자리를 몰라 걷는 길을 미리 받지 못했습니다. "); return }
        val q = mapOf("slat" to "%.6f".format(sla), "slon" to "%.6f".format(slo), "mlat" to "%.6f".format(mla), "mlon" to "%.6f".format(mlo))
        Tongsin.json("gilchatgi.php", q, 15000) { o ->
            if (o == null || !o.optBoolean("ok", false)) { kkeut("걷는 길을 받지 못했습니다. 통신이 끊겼거나 걷는 길 자료가 없는 곳일 수 있습니다. "); return@json }
            val geori = o.optDouble("geori", 0.0).toInt()
            val gl = o.optJSONArray("gugan")
            val jogak = ArrayList<String>()
            if (gl != null) for (n in 0 until gl.length()) {
                val g = gl.optJSONObject(n) ?: continue
                var m = g.optString("mal", "")
                val d = g.optString("deo", "")
                if (d.isNotEmpty()) m += " $d"
                if (m.isNotEmpty()) jogak.add(m)
            }
            var t = "걷는 길은 모두 약 ${geori}미터, ${jogak.size}조각입니다. "
            jogak.take(30).forEachIndexed { n, m -> t += "${n + 1}. $m " }
            if (jogak.size > 30) t += "그 뒤 ${jogak.size - 30}조각은 걸으실 때 알려 드립니다. "
            kkeut(t)
        }
    }

    private fun jihaMal(gu: Gugan, sla: Double, slo: Double, kkeut: (String) -> Unit) {
        val mok = Jangso(gu.mok, "", gu.lat, gu.lon)
        val buteo = if (sla != 0.0) Jari(sla, slo, 10.0, -1.0, 0.0, System.currentTimeMillis(), false) else null
        JihacheolEngine.gilChatgi(mok, buteo) { g, motMal ->
            if (g == null) { kkeut(if (motMal.isEmpty()) "지하철 길을 미리 받지 못했습니다. " else "$motMal "); return@gilChatgi }
            val juldeul = ArrayList<String>()
            if (g.ipgu.ireum.isNotEmpty() && g.ipgu.lat != 0.0 && sla != 0.0) {
                juldeul.add("먼저 ${g.ipgu.ireum}까지 곧은 거리로 약 ${Wichi.geori(sla, slo, g.ipgu.lat, g.ipgu.lon).toInt()}미터 걸어가십니다. ")
            }
            // 구간마다 말과 빠른 하차 물음(차례대로 받아 붙임)
            data class Ham(val ho: String, val naeril: String, val jeon: String, val mal: String)
            val hamDeul = ArrayList<Ham>()
            var yeok = g.from
            g.gugan.forEachIndexed { n, s ->
                val names = s.jina.map { JihacheolEngine.ireum(it) }
                val naeril = names.lastOrNull() ?: g.to
                val jeon = if (names.size >= 2) names[names.size - 2] else yeok
                val jg = maxOf(names.size, 1)   // jina 에는 타는 역이 빠져 있음
                var m = if (n == 0) "${yeok}역에서 ${s.hoseon} ${s.bangmyeon} 방면 열차를 타고 ${jg}정거장 가서 ${naeril}역에서 " + (if (n + 1 < g.gugan.size) "내려 갈아타십니다. " else "내리십니다. ")
                        else "${yeok}역에서 ${s.hoseon} ${s.bangmyeon} 방면으로 갈아타고 ${jg}정거장 가서 ${naeril}역에서 " + (if (n + 1 < g.gugan.size) "내려 다시 갈아타십니다. " else "내리십니다. ")
                MunBanghyang.si(s.hoseon, naeril)?.let { m += "${naeril}역에서는 열차가 가는 쪽을 12시로 보면 ${it}시 쪽 문이 열립니다. " }
                hamDeul.add(Ham(s.hoseon, naeril, jeon, m))
                yeok = naeril
            }
            val nagal = if (g.naeril.isNotEmpty()) "내리신 뒤에는 ${g.naeril}로 나가시면 가장 가깝습니다. " else ""
            fun ieo(n: Int) {
                if (n >= hamDeul.size) { kkeut(juldeul.joinToString("") + nagal); return }
                val h = hamDeul[n]
                if (MunBanghyang.hoBeonho(h.ho) == null) { juldeul.add(h.mal); ieo(n + 1); return }
                Tongsin.json("ppareun.php", mapOf("ho" to h.ho.replace(" ", ""), "yeok" to h.naeril, "jeon" to h.jeon)) { o ->
                    val p = o?.optString("mal", "") ?: ""
                    juldeul.add(h.mal + if (p.isNotEmpty()) "빠른 하차는 $p " else "")
                    ieo(n + 1)
                }
            }
            ieo(0)
        }
    }
}
