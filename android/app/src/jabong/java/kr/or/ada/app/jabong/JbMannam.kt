// 안드로이드 길눈 점지도 2.509.0 (이사장님 승인 2026-12-18 18시 30분) — 만남점 확인하기(아이폰 JabongMannam.swift 와 같음)
// 두 점지도가 만나 갈라지는 자리를 봉사자가 걸어서 확인합니다. 자리는 걸음과 몸이 돈 각도로만 정하고 위성은 쓰지 않습니다.
//   ① 표시 자리에 서서 확인 시작 → ② 갈라지는 자리에서 「여기서 갈라짐」(누르거나 말로) → ③ 다음 표시에 닿으면 「표시에 닿았습니다」 → ④ 찻길을 건넜는지 답함
//   서로 다른 두 분의 걸음이 맞으면 협회 서버가 확인된 만남점으로 정함(mannamjeom.php). 위성은 확인할 곳을 가까운 차례로 보여 드릴 때만 씀.
package kr.or.ada.app.jabong

import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.MomSensor
import kr.or.ada.app.gilnun.Seoljeong
import kr.or.ada.app.gilnun.Sori
import kr.or.ada.app.gilnun.Wichi
import org.json.JSONObject
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

object JbMannam {
    enum class Dan { JEON, GEOTGI, GALLAJIM, MUTGI, BONAEGI }
    var mok: List<JSONObject>? = null; private set
    var allim = ""; private set
    var dan = Dan.JEON; private set
    private var got: JSONObject? = null
    private var g0 = 0; private var g1 = 0; private var g2 = 0; private var d1 = 0.0
    private class Jari(val t: Long, val g: Int, val d: Double)
    private val jari = ArrayList<Jari>()   // 0.2초마다 걸음과 돈 각도 — 말로 하신 때를 되짚음
    private val main = Handler(Looper.getMainLooper())
    private var naemMom = false
    private var act: JabongActivity? = null
    private val sigye = object : Runnable {
        override fun run() {
            if (dan != Dan.GEOTGI && dan != Dan.GALLAJIM) return
            jari.add(Jari(System.currentTimeMillis(), MomSensor.georeumSu, MomSensor.nujeokDol)); if (jari.size > 9000) jari.subList(0, 3000).clear()
            main.postDelayed(this, 200)
        }
    }

    fun geolMal(m: Double): String { val b = if (Seoljeong.bopok > 0.2) Seoljeong.bopok.toDouble() else 0.67; val n = (m / b).roundToInt(); return if (n <= 99) "약 ${n}걸음" else "약 ${m.roundToInt()}미터" }
    fun annae(g: JSONObject) = "${g.optString("gilA")} 길에서 확인합니다. ${g.optString("sijakMal")}에 서서 시작해, ${geolMal(g.optDouble("geori"))} 가면 ${g.optInt("si")}시 방향으로 ${g.optString("gilB")} 길이 갈라집니다. 갈라진 길로 ${geolMal(g.optDouble("geori2"))} 더 걸어 ${g.optString("kkeutMal")}까지 가시면 됩니다."
    fun alrigi(t: String) { allim = t; Sori.mal(t); act?.let { if (it.wiHwamyeon is MannamHwamyeon || it.wiHwamyeon is MannamGilHwamyeon) it.dasiGeurigi() } }
    fun japgi(t: JabongActivity) { act = t }

    private fun bonaem(a: String, b: JSONObject, kkeut: (JSONObject?) -> Unit) {
        b.put("beonho", JabongNae.beonho).put("jam", JabongNae.jamGap).put("pan", JabongPan.pan).put("pon", "안드로이드")
        JbTongsin.postJson("mannamjeom.php", mapOf("a" to a), b.toString(), kkeut)
    }
    fun bulleo(allimYuji: Boolean = false) {
        val q = JSONObject()
        Wichi.jigeum?.let { q.put("lat", it.lat).put("lon", it.lon) }   // 가까운 차례로 보여 드릴 때만
        bonaem("mok", q) { j ->
            if (j == null) { alrigi("확인할 만남점을 받지 못했습니다. 통신을 확인해 주십시오."); return@bonaem }
            if (!j.optBoolean("ok")) { mok = emptyList(); alrigi(j.optString("msg", "확인할 만남점을 받지 못했습니다.")); return@bonaem }
            val a = j.optJSONArray("mok"); mok = (0 until (a?.length() ?: 0)).mapNotNull { a?.optJSONObject(it) }
            if (!allimYuji) allim = ""
            act?.let { if (it.wiHwamyeon is MannamHwamyeon) it.dasiGeurigi() }
        }
    }

    fun sijak(t: JabongActivity, g: JSONObject) {
        act = t
        if (Geurigi.sangtae != Geurigi.Sangtae.SWIM) { alrigi("그리는 중인 길이 있습니다. 그 길을 먼저 마치신 뒤 확인해 주십시오."); return }
        if (!Seoljeong.bopokJaem || Seoljeong.bopok <= 0.2) { alrigi("보폭이 있어야 걸음으로 자리를 정할 수 있습니다. 그리기 탭에서 내 보폭 재기를 먼저 해 주십시오."); return }
        got = g; jari.clear()
        naemMom = !MomSensor.dollyeo; if (naemMom) MomSensor.kyeogi(t)
        g0 = MomSensor.georeumSu; dan = Dan.GEOTGI
        t.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        main.post(sigye)
        JbMalgeotgi.gadoero = { alts, ttae ->
            val m = alts.joinToString(" ").replace(" ", "")
            if (m.contains("갈라") || m.contains("갈림")) gallajim(ttae) else if (m.contains("닿았") || m.contains("도착")) dateum(ttae)
        }
        JbMalgeotgi.sijak(t)
        alrigi("확인을 시작합니다. 폰을 몸에 붙이고 평소처럼 걸어 주십시오. 길이 갈라지는 바로 그 자리에서 여기서 갈라짐을 누르거나 갈라짐이라고 말씀해 주십시오.")
    }
    private fun jeok(ttae: Long): Pair<Int, Double> {
        if (ttae > 0) jari.lastOrNull { it.t <= ttae }?.let { return it.g to it.d }
        return MomSensor.georeumSu to MomSensor.nujeokDol
    }
    fun gallajim(ttae: Long = 0L) {
        if (dan != Dan.GEOTGI) return
        val x = jeok(ttae)
        if (x.first - g0 < 4) { alrigi("아직 걸음이 ${max(0, x.first - g0)}걸음입니다. 시작한 표시에서 갈라지는 자리까지 걸으신 뒤 눌러 주십시오."); return }
        g1 = x.first; d1 = x.second; dan = Dan.GALLAJIM
        alrigi("${g1 - g0}걸음 자리에서 갈라짐을 남겼습니다. 이제 ${got?.optInt("si") ?: 12}시 방향 길로 가셔서 ${got?.optString("kkeutMal") ?: "다음 표시"}에 닿으면 표시에 닿았습니다를 눌러 주십시오.")
    }
    fun gallajimDasi() { if (dan != Dan.GALLAJIM) return; dan = Dan.GEOTGI; alrigi("갈라짐 자리를 지웠습니다. 바른 자리에서 다시 눌러 주십시오. 이미 지나쳤으면 그만두기를 누르고 처음부터 해 주십시오.") }
    fun dateum(ttae: Long = 0L) {
        if (dan != Dan.GALLAJIM) return
        val x = jeok(ttae)
        if (x.first - g1 < 5) { alrigi("갈라진 길로 조금 더 걸어 ${got?.optString("kkeutMal") ?: "다음 표시"}까지 가 주십시오."); return }
        g2 = x.first; kkeugi(); dan = Dan.MUTGI
        alrigi("걸으면서 찻길을 건너셨습니까. 아래에서 골라 주십시오.")
    }
    /** 갈라지기 다섯 걸음 앞과 여섯 걸음 뒤 사이에 몸이 돈 각도(시계 방향 +) */
    private fun dol(): Double {
        val a = jari.lastOrNull { it.g <= max(g0, g1 - 5) }?.d ?: d1; val b = jari.firstOrNull { it.g >= min(g2, g1 + 6) }?.d ?: d1
        return ((b - a) * 10).roundToInt() / 10.0
    }
    fun bonae(geonneom: Boolean) {
        val g = got ?: return
        if (dan != Dan.MUTGI) return
        dan = Dan.BONAEGI; act?.dasiGeurigi()
        val b = JSONObject().put("id", g.optString("id")).put("g1", g1 - g0).put("g2", g2 - g1).put("dol", dol()).put("bopok", Seoljeong.bopok.toDouble()).put("geonneom", geonneom)
        Girok.namgi("jb_mannam", mapOf("id" to g.optString("id"), "g1" to g1 - g0, "g2" to g2 - g1, "dol" to dol()))
        bonaem("olligi", b) { d ->
            if (d == null) { dan = Dan.MUTGI; alrigi("보내지 못했습니다. 걸으신 기록은 그대로 있습니다. 통신을 확인하고 다시 눌러 주십시오."); return@bonaem }
            dan = Dan.JEON
            val ok = d.optBoolean("ok")
            alrigi(if (ok) d.optString("mal", "고맙습니다. 확인을 받았습니다.") else d.optString("msg", "협회 서버가 받지 못했습니다."))
            if (ok) bulleo(true)
        }
    }
    private fun kkeugi() {
        main.removeCallbacks(sigye)
        JbMalgeotgi.datgi(); JbMalgeotgi.gadoero = null
        if (naemMom) { MomSensor.kkeugi(); naemMom = false }
        act?.window?.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
    fun geuman(allim: Boolean = true) { if (dan == Dan.JEON || dan == Dan.BONAEGI) return; kkeugi(); dan = Dan.JEON; if (allim) alrigi("확인을 그만두었습니다.") }
}

class MannamHwamyeon : JbHwamyeon("만남점 확인하기") {
    private var jjok = 0
    private var cheot = true
    override fun chaeugi(t: JabongActivity) {
        JbMannam.japgi(t)
        if (cheot) { cheot = false; JbMannam.bulleo() }
        if (JbMannam.allim.isNotEmpty()) t.geul(JbMannam.allim, true)
        t.geul("두 점지도가 만나 갈라지는 자리를 걸어서 확인해 주십시오. 두 분이 확인하면 시각장애인이 그 자리에서 다른 길로 갈아타실 수 있습니다.")
        val l = JbMannam.mok
        if (l == null) t.geul("확인할 만남점을 찾는 중입니다.")
        else if (l.isEmpty()) t.geul("지금은 확인할 만남점이 없습니다. 길이 더 그려지면 여기에 나옵니다.", true)
        else {
            if (jjok * 5 >= l.size) jjok = 0
            for (g in l.drop(jjok * 5).take(5)) t.danchu("${g.optString("gilA")} 길에서 ${g.optInt("si")}시 방향 ${g.optString("gilB")} 길" +
                (if (!g.isNull("m") && g.has("m")) ", 여기서 " + JbMannam.geolMal(g.optDouble("m")) else "") + if (g.optInt("nae") > 0) ", 내가 ${g.optInt("nae")}번 확인함" else if (g.optInt("su") > 0) ", 한 분이 확인함" else "") { t.yeolgi(MannamGilHwamyeon(g)) }
            if (jjok * 5 + 5 < l.size) t.danchu("더 보기") { jjok += 1; t.dasiGeurigi() }
            if (jjok > 0) t.danchu("이전 보기") { jjok -= 1; t.dasiGeurigi() }
        }
        t.danchu("새로 보기") { JbMannam.bulleo() }
    }
}

class MannamGilHwamyeon(private val g: JSONObject) : JbHwamyeon("만남점 확인") {
    override fun chaeugi(t: JabongActivity) {
        JbMannam.japgi(t)
        if (JbMannam.allim.isNotEmpty()) { val v = t.geul(JbMannam.allim, true); t.gibon(v) }
        when (JbMannam.dan) {
            JbMannam.Dan.JEON -> {
                t.geul(JbMannam.annae(g))
                t.danchu("확인 시작 — 표시 자리에 서서 누르기") { t.maikHeorak("갈라짐을 말로 남기시려면") { JbMannam.sijak(t, g) } }
                t.danchu("안내 다시 듣기") { Sori.mal(JbMannam.annae(g)) }
                t.danchu("시작할 자리를 지도로 보기") {
                    try { t.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://map.kakao.com/link/map/${g.optDouble("lat")},${g.optDouble("lon")}"))) } catch (e: Exception) { Sori.mal("지도를 열지 못했습니다.") }
                }
            }
            JbMannam.Dan.GEOTGI -> {
                t.danchu("여기서 갈라짐") { JbMannam.gallajim() }
                t.danchu("그만두기") { JbMannam.geuman() }
            }
            JbMannam.Dan.GALLAJIM -> {
                t.danchu("표시에 닿았습니다") { JbMannam.dateum() }
                t.danchu("갈라짐 자리 다시 남기기") { JbMannam.gallajimDasi() }
                t.danchu("그만두기") { JbMannam.geuman() }
            }
            JbMannam.Dan.MUTGI -> {
                t.danchu("찻길을 건너지 않았습니다 — 보내기") { JbMannam.bonae(false) }
                t.danchu("찻길을 건넜습니다 — 보내기") { JbMannam.bonae(true) }
                t.danchu("그만두기 — 보내지 않음") { JbMannam.geuman() }
            }
            JbMannam.Dan.BONAEGI -> t.geul("협회로 보내는 중입니다.")
        }
    }
}

/** 2.509.0 (이사장님 12-18 21시) 여기서 출발하는 길을 열 번 넘게 그려 통합 점지도가 있으면 다른 길을 부탁드림 — 막지 않고 권하기만 */
object JbGadeuk {
    private var mal = ""
    private var ttae = 0L
    fun kan(t: JabongActivity) {
        if (mal.isNotEmpty()) t.geul(mal, true)
        val w = Wichi.jigeum ?: return
        if (System.currentTimeMillis() - ttae < 60_000) return
        ttae = System.currentTimeMillis()
        JbTongsin.getJson("jeom.php", mapOf("a" to "gadeuk", "lat" to w.lat.toString(), "lon" to w.lon.toString())) { j ->
            val m = j?.optString("mal") ?: ""
            if (m != mal) { mal = m; if (Geurigi.sangtae == Geurigi.Sangtae.SWIM) { t.dasiGeurigi(); if (m.isNotEmpty()) Sori.mal(m) } }
        }
    }
}
