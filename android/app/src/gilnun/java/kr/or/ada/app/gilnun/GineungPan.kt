// 길눈 관리(gilnun20261204.ada.or.kr)의 「길눈 설정」을 받아 쓰기 — 안드로이드 길눈 2.515.0 빌드 8 (대클, 이사장님 승인 2026-12-23 23:53 「그래」, 아이폰 GineungPan.swift 와 같음)
// 관리 화면에서 기능을 켜고 끄면 앱을 새로 내지 않아도 길눈이 따라 바뀜. 「새로 연 것」은 나눔 탭 맨 위에 보임.
//   - 길눈 화면이 앞에 올 때(30분에 한 번)와 30분마다 받음(서버 seoljeong.php)
//   - 통신이 안 되면 마지막에 받은 설정대로. 한 번도 받지 못한 폰은 모든 기능이 켜진 채(지금까지와 똑같이)
//   - 길눈 화면(GilnunActivity)에서만 받으므로 자봉 앱은 늘 모두 켜짐(자원봉사자가 영상통화를 받는 앱)
package kr.or.ada.app.gilnun

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Handler
import android.os.Looper
import org.json.JSONObject

object GineungPan {
    private var d: SharedPreferences? = null
    private var majimak = 0L
    private var sigye: Runnable? = null
    private val main = Handler(Looper.getMainLooper())
    private var kkeojin: Set<String> = emptySet()
    private var gap: Map<String, Double> = emptyMap()
    var saero: List<SaeroGeot> = emptyList()
        private set
    var beon = 0
        private set
    /** 새로 연 것이 바뀌면 나눔 탭을 다시 그림 */
    var bakkwim: (() -> Unit)? = null

    data class SaeroGeot(val id: String, val ireum: String, val mal: String, val jong: String, val gap: String)

    /** 관리 화면의 기능 이름 — 서버 _bonbu.php 의 BB_GINEUNG 과 같은 키 */
    val ireum = mapOf(
        "deuraibing" to "드라이빙 모드", "yeokmuwon" to "역무원 불러 줘", "chabureugi" to "차 부르기", "yemae" to "교통 예매 도우미",
        "nalssi" to "날씨", "kamera" to "카메라 눈", "meta" to "메타 안경 연결", "sinhogi" to "음향신호기 찾기", "ganpan" to "간판 알림",
        "radio" to "라디오와 TV", "eumak" to "길 위의 음악", "yeongsang" to "보아드림 서비스", "geonui" to "건의 올리기", "malbeot" to "말벗",
        "jeomjido" to "점지도 따라 걷기", "apgeori" to "앞 거리 재기",
    )

    fun sijak(c: Context) {
        if (d != null) return
        d = c.applicationContext.getSharedPreferences("gilnun_gineung_pan", Context.MODE_PRIVATE)
        d?.getString("o", null)?.let { try { badeum(JSONObject(it), false) } catch (_: Exception) {} }
        val r = object : Runnable { override fun run() { salpigi(true); main.postDelayed(this, 1_800_000L) } }
        sigye = r
        main.postDelayed(r, 1_800_000L)
        salpigi(true)
    }

    fun salpigi(kkok: Boolean = false) {
        if (d == null) return
        val now = System.currentTimeMillis()
        if (!kkok && now - majimak < 1_800_000L) return
        majimak = now
        NanumNas.get("seoljeong.php", listOf("dev" to Seoljeong.dev, "pan" to Pan.pan)) { o ->
            if (o != null && o.optBoolean("ok", false)) badeum(o, true)
        }
    }

    private fun badeum(o: JSONObject, jeojang: Boolean) {
        val g = o.optJSONObject("gineung")
        val kk = HashSet<String>()
        if (g != null) for (k in g.keys()) if (!g.optBoolean(k, true)) kk.add(k)
        val gp = HashMap<String, Double>()
        o.optJSONObject("gap")?.let { v -> for (k in v.keys()) { val x = v.optDouble(k, Double.NaN); if (!x.isNaN()) gp[k] = x } }
        val sa = ArrayList<SaeroGeot>()
        o.optJSONArray("saero")?.let { a -> for (i in 0 until a.length()) { val x = a.optJSONObject(i) ?: continue
            val nm = x.optString("ireum", ""); if (nm.isEmpty()) continue
            sa.add(SaeroGeot(x.optString("id", ""), nm, x.optString("mal", ""), x.optString("jong", "mal"), x.optString("gap", ""))) } }
        val b = o.optInt("beon", 0)
        if (jeojang) {
            if (b != beon || kk != kkeojin) Girok.namgi("gineung_pan", mapOf("beon" to b, "kkeojin" to kk.sorted().joinToString(",")))
            d?.edit()?.putString("o", o.toString())?.apply()
        }
        val saBakkwim = sa != saero
        kkeojin = kk; gap = gp; saero = sa; beon = b
        if (saBakkwim) bakkwim?.invoke()
    }

    /** 이 기능이 켜져 있나 — 한 번도 받지 못했으면 늘 켜짐 */
    fun kyeojim(k: String): Boolean = !kkeojin.contains(k)

    /** 기능을 열기 전에 — 꺼져 있으면 알려 드리고 false */
    fun doena(k: String, malHagi: Boolean = true): Boolean {
        if (kyeojim(k)) return true
        if (malHagi) Sori.mal(kkeojinMal(k))
        Girok.namgi("gineung_makhim", mapOf("k" to k))
        return false
    }

    fun kkeojinMal(k: String): String = "${ireum[k] ?: "이 기능"}은 지금 협회에서 잠시 쉬게 해 두었습니다. 다시 열리면 길눈이 바로 쓸 수 있게 됩니다."

    fun gapEo(k: String, gibon: Double): Double = gap[k] ?: gibon

    fun saeroNureugi(c: Context, x: SaeroGeot) {
        Girok.namgi("saero_nureum", mapOf("id" to x.id))
        when (x.jong) {
            "juso" -> {
                if (x.mal.isNotEmpty()) Sori.mal(x.mal)
                if (x.gap.startsWith("https://")) try { c.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(x.gap))) } catch (_: Exception) {}
            }
            "jeonhwa" -> {
                if (x.mal.isNotEmpty()) Sori.mal(x.mal)
                val z = x.gap.filter { it.isDigit() }
                if (z.isNotEmpty()) try { c.startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:$z"))) } catch (_: Exception) {}
            }
            else -> Sori.mal(x.mal.ifEmpty { x.ireum })
        }
    }
}
