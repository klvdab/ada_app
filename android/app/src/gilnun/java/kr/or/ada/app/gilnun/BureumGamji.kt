// 안드로이드 길눈 2.515.0 (빌드 261223-A142, 대클, 이사장님 승인 「그래. 애써보자」 — 아이폰 BureumGamji.swift 와 같음) 길눈 전용 부름말 감지기 — 시험 중
//   감지기 파일(assets/BureumGamji.json)은 아이폰과 같은 것. 켤 때 파일 안 시험 소리를 이 폰 셈(BureumGamjiSem)으로 돌려 본보기 값과 대조(gamji_jachegeomsa).
//   ★안드로이드는 하이 길눈 받아쓰기(SpeechRecognizer)가 마이크를 쥐고 있어 같은 때 소리를 함께 받을 수 없음 — 그래서 이 판은 폰 셈 대조만 함.
//     진짜 감지기가 준비되면 부름을 기다리는 동안은 받아쓰기 대신 이 감지기가 마이크를 듣고, 알아들은 뒤에만 받아쓰기를 여는 길로 감(그때 여쭘).
//     그렇게 되면 갤럭시에서 받아쓰기를 다시 열 때마다 나던 소리도 없어짐.
package kr.or.ada.app.gilnun

import android.content.Context
import android.util.Base64
import org.json.JSONArray
import org.json.JSONObject

object BureumGamji {
    @Volatile var sem: BureumGamjiSem? = null; private set
    @Volatile var gajja = true; private set
    @Volatile var junbi = false; private set
    private var cheot = true

    fun junbiHagi(c: Context) {
        if (!cheot) return
        cheot = false
        val ac = c.applicationContext
        Thread { try { junbiSil(ac) } catch (e: Throwable) { Girok.namgi("gamji_mot", mapOf("kkadak" to (e.javaClass.simpleName + " " + (e.message ?: "")).take(120))) } }.apply { priority = Thread.MIN_PRIORITY }.start()
    }

    private fun pyeol(a: Any?, o: ArrayList<Float> = ArrayList()): ArrayList<Float> {
        when (a) { is JSONArray -> for (i in 0 until a.length()) pyeol(a.get(i), o); is Number -> o.add(a.toFloat()) }
        return o
    }

    private fun junbiSil(c: Context) {
        val t = try { c.assets.open("BureumGamji.json").bufferedReader().use { it.readText() } } catch (e: Exception) { Girok.namgi("gamji_eopseum"); return }
        val j = JSONObject(t); val mu = j.getJSONObject("muge")
        fun a(k: String) = pyeol(mu.get(k)).toFloatArray()
        val s = BureumGamjiSem(a("c1.weight"), a("c1.bias"), a("c2.weight"), a("c2.bias"), a("c3.weight"), a("c3.bias"), a("d.weight"), a("d.bias"),
            pyeol(j.get("mn")).toFloatArray(), pyeol(j.get("sd")).toFloatArray(), pyeol(j.get("melw")).toFloatArray(),
            j.optDouble("kijun", 0.85).toFloat(), j.optInt("yeonsok", 2), j.optInt("georeum_pan", 3))
        gajja = j.optBoolean("gajja", true)
        val pan = j.optString("pan") + " " + j.optString("mandeun")
        if (!s.bareun) { Girok.namgi("gamji_mot", mapOf("kkadak" to "muge_keugi")); return }
        val js = j.optJSONObject("jachegeomsa") ?: run { Girok.namgi("gamji_mot", mapOf("kkadak" to "jachegeomsa_eopseum")); return }
        val bt = Base64.decode(js.getString("sori_b64"), Base64.DEFAULT)
        val x = FloatArray(bt.size / 2) { i -> ((bt[2 * i].toInt() and 0xff) or (bt[2 * i + 1].toInt() shl 8)).toShort() / 32767f }
        val kanG = js.getJSONArray("kan"); val hw = js.getJSONArray("hwakryul")
        val jogak = js.optInt("jogak", 777); val heoyong = js.optDouble("heoyong", 1e-3).toFloat()
        val nae = ArrayList<Pair<Int, FloatArray>>()
        val t0 = System.nanoTime()
        var i = 0
        while (i < x.size) { nae += s.soriNeoki(x.copyOfRange(i, minOf(x.size, i + jogak))); i += jogak }
        val ms = (System.nanoTime() - t0) / 1_000_000
        var cha = 0f
        val gateum = nae.size == kanG.length() && nae.withIndex().all { (k, v) -> v.first == kanG.getInt(k) }
        if (gateum) for ((k, v) in nae.withIndex()) { val h = hw.getJSONArray(k); for (cc in 0 until 3) cha = maxOf(cha, kotlin.math.abs(v.second[cc] - h.getDouble(cc).toFloat())) }
        val ok = gateum && cha <= heoyong
        s.choGihwa()
        sem = s; junbi = ok
        Girok.namgi("gamji_jachegeomsa", mapOf("ok" to ok, "pandan" to nae.size, "gidae" to kanG.length(), "cha" to cha.toDouble(),
            "ms" to ms, "sori_cho" to x.size / 16000.0, "gajja" to gajja, "pan" to pan))
    }
}
