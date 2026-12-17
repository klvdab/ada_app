// 안드로이드 자봉 다음 판 (이사장님 결정 2026-12-01 「1」 동영상 담기를 이번 판에) — 역 안 걷는 내내 담은 동영상 올리기
// 아이폰 JabongYeongsang.swift 와 같음.
//   · 동영상은 폰 안(jb_yeongsang)에 두었다가 와이파이처럼 요금이 들지 않는 망에 이어졌을 때만 협회로 올림 — 점지도는 따로 바로 올라감
//   · 4메가바이트씩 나누어 올림(협회 jeom/yeongsang_olligi.php, 나스 /lvt_data/jeom/yeongsang/<토막 번호>/) — 끊기면 다음에 그 조각부터
//   · 다 올라가면 폰에서 지움(저장 공간), 못 올린 것은 앱을 열 때·와이파이에 이어질 때 다시
package kr.or.ada.app.jabong

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import kr.or.ada.app.gilnun.Girok
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.RandomAccessFile
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.util.concurrent.Executors

object JbYeongsang {
    private const val JURI = "https://lvd.ada.or.kr/jeom/yeongsang_olligi.php"
    private const val JOGAK = 4 * 1024 * 1024
    private val il = Executors.newSingleThreadExecutor()
    @Volatile private var olliJung = false

    private fun mok(c: Context): JSONArray = try { JSONArray(c.getSharedPreferences("jabong", 0).getString("jb.yeongsangDaegi", "[]")) } catch (e: Exception) { JSONArray() }
    private fun mokJeojang(c: Context, a: JSONArray) { c.getSharedPreferences("jabong", 0).edit().putString("jb.yeongsangDaegi", a.toString()).apply() }

    /** 못 올린 동영상 수 */
    fun nameunSu(c: Context): Int = mok(c).length()

    /** 다 담은 동영상을 올릴 차례에 넣음 */
    fun daegiNeoki(c: Context, f: File, gilId: String) {
        if (!f.exists() || f.length() < 1024) return
        val a = mok(c)
        a.put(JSONObject().put("pail", f.absolutePath).put("id", gilId).put("jogak", 0))
        mokJeojang(c, a)
        olligi(c)
    }

    private fun wifi(c: Context): Boolean = try {
        val cm = c.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val nc = cm.getNetworkCapabilities(cm.activeNetwork)
        nc != null && nc.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) && nc.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    } catch (e: Exception) { false }

    /** 와이파이일 때 차례대로 올림 — 앱을 열 때·걷기를 마칠 때 부름 */
    fun olligi(c: Context) {
        if (olliJung || !wifi(c) || mok(c).length() == 0) return
        olliJung = true
        val ac = c.applicationContext
        il.execute {
            try {
                while (true) {
                    val a = mok(ac)
                    if (a.length() == 0 || !wifi(ac)) break
                    val o = a.getJSONObject(0)
                    val f = File(o.optString("pail"))
                    if (!f.exists()) { a.remove(0); mokJeojang(ac, a); continue }
                    val modu = ((f.length() + JOGAK - 1) / JOGAK).toInt()
                    var k = o.optInt("jogak")
                    var ok = true
                    RandomAccessFile(f, "r").use { r ->
                        while (k < modu) {
                            val buf = ByteArray(minOf(JOGAK.toLong(), f.length() - k.toLong() * JOGAK).toInt())
                            r.seek(k.toLong() * JOGAK); r.readFully(buf)
                            val d0 = jogakBonaegi(o.optString("id"), f.name, k, modu, buf)
                            if (d0 == 2 && k > 0) { k = 0; o.put("jogak", 0); a.put(0, o); mokJeojang(ac, a); Girok.namgi("jb_yeongsang_cheoeum"); continue }   // 2.505.0 협회가 앞 조각을 갖고 있지 않으면 처음부터
                            if (d0 != 1) { ok = false; break }
                            k++
                            o.put("jogak", k); a.put(0, o); mokJeojang(ac, a)
                        }
                    }
                    if (!ok) break
                    Girok.namgi("jb_yeongsang_olim", mapOf("id" to o.optString("id"), "kugi" to (f.length() / 1024 / 1024)))
                    f.delete()
                    val b = mok(ac); if (b.length() > 0) b.remove(0); mokJeojang(ac, b)
                }
            } catch (e: Exception) { Girok.namgi("jb_yeongsang_olim_oryu", mapOf("e" to (e.message ?: "").take(80))) }
            olliJung = false
        }
    }

    private fun jogakBonaegi(id: String, ireum: String, k: Int, modu: Int, buf: ByteArray): Int = try {   // 1 됨, 2 처음부터 다시, 0 안 됨
        val q = "id=" + URLEncoder.encode(id, "UTF-8") + "&pail=" + URLEncoder.encode(ireum, "UTF-8") + "&k=$k&modu=$modu"
        val c = URL("$JURI?$q").openConnection() as HttpURLConnection
        c.requestMethod = "POST"; c.doOutput = true; c.useCaches = false
        c.connectTimeout = 30000; c.readTimeout = 120000
        c.setRequestProperty("Content-Type", "application/octet-stream")
        c.setFixedLengthStreamingMode(buf.size)
        c.outputStream.use { it.write(buf) }
        val dt = if (c.responseCode == 200) c.inputStream.bufferedReader().use { it.readText() } else ""
        val ok = if (dt.contains("\"ok\":true")) 1 else if (dt.contains("\"cheoeum\":true")) 2 else 0
        c.disconnect()
        ok
    } catch (e: Exception) { 0 }
}
