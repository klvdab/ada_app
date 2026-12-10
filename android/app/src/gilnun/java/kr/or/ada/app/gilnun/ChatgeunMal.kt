// 2.505.0 (261210, 이사장님 승인 「1」, 아이폰 ChatgeunMal.swift와 같음) 찾은 곳 알림 — 방향·곧은 거리에 차로 가는 거리·지나는 길·걸리는 시간과 근처 랜드마크를 더함
//   이사장님 정의(2026-12-10): 「9시 방향, 직선 몇 미터(킬로). 차로 약 몇 킬로, 어디어디로 약 몇 분. 근처에는 북아현동주민센터가 있습니다.」
//   차 길은 나스 miri.php(카카오 내비), 랜드마크는 나스 ganpan.php(카카오 장소, 300미터 안)를 함께 물어 4초 안에 받은 것만 씀.
package kr.or.ada.app.gilnun

import android.os.Handler
import android.os.Looper
import org.json.JSONObject

object ChatgeunMal {
    /** 랜드마크로 먼저 고를 갈래(큰 수가 먼저) — 식당·카페·숙박·주유소는 고르지 않음 */
    private val MUGE = mapOf("공공기관" to 6, "지하철역" to 6, "관광명소" to 5, "문화시설" to 5,
        "병원" to 4, "마트" to 3, "은행" to 3, "약국" to 2, "편의점" to 1)

    class Deohal(var cha: String = "", var geunche: String = "", var geuncheIreum: String = "")

    private val main = Handler(Looper.getMainLooper())

    /** 지금 자리(wa, wo)에서 찾은 곳까지 — 곧은 거리 jik(미터). kkeut 는 메인에서 한 번만 */
    fun batgi(ireum: String, la: Double, lo: Double, wa: Double, wo: Double, jik: Double, juso: String = "", kkeut: (Deohal) -> Unit) {
        pyeonuiMiri(ireum, la, lo, juso)
        val dh = Deohal()
        var nameun = 2
        var kkeutnam = false
        fun matchim() { if (!kkeutnam) { kkeutnam = true; kkeut(dh) } }
        fun hana() { nameun -= 1; if (nameun <= 0) matchim() }
        main.postDelayed({ matchim() }, 4000)
        if (jik >= 500) {
            Tongsin.json("miri.php", mapOf("slat" to Chatgi.f6(wa), "slon" to Chatgi.f6(wo), "mlat" to Chatgi.f6(la), "mlon" to Chatgi.f6(lo),
                "ireum" to ireum.take(30)), 4000) { o -> if (!kkeutnam) dh.cha = chaMal(o); hana() }
        } else hana()
        Tongsin.json("ganpan.php", mapOf("lat" to Chatgi.f6(la), "lon" to Chatgi.f6(lo), "m" to "300"), 4000) { o ->
            if (!kkeutnam && o != null && o.optBoolean("ok")) {
                val g = goreugi(o.optJSONArray("rows"), ireum)
                if (g != null) {
                    val ga = if (Annae.batchim(g.first) == 0) "가" else "이"
                    dh.geunche = if (g.second < 80) " 바로 옆에 ${g.first}$ga 있습니다." else " 근처에 ${g.first}$ga 있습니다."
                    gieok[ki(la, lo)] = dh.geunche
                    dh.geuncheIreum = g.first
                }
            }
            hana()
        }
    }

    /** 도착 알림에 쓰려고 찾은 곳의 랜드마크 말을 기억해 둠(도착할 때 다시 묻지 않음 — 문 안내와 겹치지 않게) */
    private val gieok = HashMap<String, String>()
    private fun ki(la: Double, lo: Double) = String.format(java.util.Locale.US, "%.3f,%.3f", la, lo)
    fun dochakMal(la: Double, lo: Double): String = (gieok[ki(la, lo)] ?: "") + (pyeonui[ki(la, lo)] ?: "") + (hwajang[ki(la, lo)] ?: "")

    // 2.504.0 (261210-A109, 이사장님 12-10 23:29 「할 수 있는 걸 알아서」, 아이폰과 같음) 찾은 곳의 장애인 편의시설
    //   한국사회보장정보원 장애인편의시설 현황(나스 pyeonui.php) — 이름과 자리로 맞는 시설을 찾아 승강기·장애인 화장실·유도·안내 설비 등을 말함.
    //   받는 데 5~7초 걸려 찾을 때 미리 물어 두고, 「더 자세한 위치」 대답과 도착 알림에 씀(맞는 시설이 없으면 아무 말도 하지 않음).
    private val pyeonui = HashMap<String, String>()
    private val hwajang = HashMap<String, String>()
    private fun pyeonuiMiri(ireum: String, la: Double, lo: Double, juso: String = "") {
        val k = ki(la, lo)
        // 2.504.0 (261210-A109, 이사장님 12-11 1시 6분 「두 가지 다 넣도록해」) 그 건물이 공중화장실 공공자료에 있으면 장애인 칸·여는 시간 — 도착 알림에
        if (juso.isNotEmpty() && !hwajang.containsKey(k)) {
            Tongsin.json("hwajangsil.php", mapOf("a" to "chatgi", "juso" to juso, "jibeon" to juso, "ireum" to ireum.take(40)), 8000) { o ->
                if (o != null && o.optBoolean("ok") && o.optBoolean("chatum")) {
                    val m = o.optString("mal", "")
                    if (m.isNotEmpty()) main.post { hwajang[k] = " 이 건물에 공중화장실이 있습니다. $m." }
                }
            }
        }
        if (ireum.isEmpty() || pyeonui.containsKey(k)) return
        Tongsin.json("pyeonui.php", mapOf("ireum" to ireum.take(40), "lat" to Chatgi.f6(la), "lon" to Chatgi.f6(lo)), 9000) { o ->
            if (o != null && o.optBoolean("ok") && o.optBoolean("chatum")) {
                val mal = o.optString("mal", "")
                if (mal.isNotEmpty()) {
                    main.post { pyeonui[k] = " $mal" }
                    Girok.namgi("pyeonui_batum", mapOf("su" to (o.optJSONArray("gotdeul")?.length() ?: 0).toString()))
                }
            }
        }
    }
    /** 「더 자세한 위치」 대답에 붙일 편의시설 말(아직 못 받았으면 빈 말) */
    fun pyeonuiMal(la: Double, lo: Double): String = pyeonui[ki(la, lo)] ?: ""

    private fun chaMal(o: JSONObject?): String {
        if (o == null || !o.optBoolean("ok")) return ""
        val c = o.optJSONObject("cha") ?: return ""
        val m = c.optDouble("m", 0.0)
        if (m <= 0) return ""
        val ls = mutableListOf<String>()
        c.optJSONArray("doro")?.let { a -> for (i in 0 until a.length()) ls.add(a.optString(i)) }
        val doro = gilGoreugi(ls)
        val sigan = c.optString("sigan", "")
        var s = " 차로 약 ${Jeomjido.geoMal(m)}"
        if (doro.isNotEmpty()) s += ", " + doro.joinToString(", ") + "${Annae.ro(doro.last())} 거쳐"
        s += if (sigan.isEmpty()) "." else if (sigan.startsWith("1분이")) ", 1분이 안 걸립니다." else " 약 $sigan."
        return s
    }

    /** 지나는 길 이름 — 같은 이름 거듭은 빼고, 「○○로10길」 같은 작은 길보다 큰길을 셋까지(처음·가운데·끝) */
    fun gilGoreugi(ls: List<String>): List<String> {
        val a = mutableListOf<String>()
        for (x in ls.map { it.trim() }) if (x.isNotEmpty() && !a.contains(x)) a.add(x)
        val keun = a.filter { !Regex("[0-9]+(번)?(가)?길$").containsMatchIn(it) }
        val b = if (keun.isEmpty()) a.take(2) else keun
        if (b.size <= 3) return b
        return listOf(b[0], b[b.size / 2], b[b.size - 1])
    }

    /** 근처 랜드마크 하나 — 300미터 안에서 갈래 차례(공공기관·지하철역 먼저), 같은 갈래면 가까운 것 */
    fun goreugi(rows: org.json.JSONArray?, mok: String): Pair<String, Double>? {
        if (rows == null) return null
        val mz = MalSajeon.ttuk(mok)
        var best: Triple<String, Double, Int>? = null
        for (i in 0 until rows.length()) {
            val r = rows.optJSONObject(i) ?: continue
            val ir = r.optString("ireum", ""); val gal = r.optString("gal", "")
            val w = MUGE[gal] ?: continue
            val m = r.optDouble("meter", -1.0); if (m < 0) continue
            val iz = MalSajeon.ttuk(ir)
            if (iz.isEmpty() || (mz.isNotEmpty() && (iz.contains(mz) || mz.contains(iz)))) continue   // 찾은 곳 자신은 빼기
            if (m < 15 && gal != "지하철역") continue   // 같은 건물 안 가게는 랜드마크가 못 됨
            val b = best
            if (b != null && (b.third > w || (b.third == w && b.second <= m))) continue
            best = Triple(ir, m, w)
        }
        return best?.let { Pair(it.first, it.second) }
    }

    /** 말씀하신 구·군이 찾은 곳 주소에 없으면 — 「말씀하신 용산구가 아니라 종로구에 있습니다.」 */
    fun jiyeokBaro(mal: String, juso: String): String {
        if (juso.isEmpty()) return ""
        val t = mal.replace(" ", "")
        val jy = Regex("[가-힣]{1,4}(구|군)").find(t)?.value ?: return ""
        for (x in listOf("입구", "출구", "친구", "가구", "도구", "연구", "요구", "항구", "통로구", "비상구", "분출구")) if (jy.endsWith(x)) return ""
        if (juso.replace(" ", "").contains(jy)) return ""
        val sil = juso.split(" ").firstOrNull { it.endsWith("구") || it.endsWith("군") } ?: return ""
        val ga = if (Annae.batchim(jy) == 0) "가" else "이"
        return " 말씀하신 $jy$ga 아니라 ${sil}에 있습니다."
    }
}
