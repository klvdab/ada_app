package kr.or.ada.app.bfb

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.ConnectivityManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * 2.16.0 (261203-L27, 새방클, 이사장님 승인 261203 「좋아. 기능이 필요할거 같아. 지금 넣자」) 행사장 근처 저절로 연결
 * 1. LVD 송출 앱이 BYOD 현장 방송(플린트 2) 동안 남긴 행사장 자리를 나스(hyeonjang_jari.php)에서 읽음
 * 2. 나가는 현장 방송이 없으면 위치를 묻지도 쓰지도 않음 — 처음 위치 허락은 현장 방송이 있을 때 한 번만 물음
 * 3. 이 폰이 행사장 150미터(위치 오차 100미터까지 더함) 안이면 「현장영상해설 방송 연결」 단추를 누른 것처럼 붙음
 * 4. 첫 화면이 앞에 있을 때만, 같은 행사장은 10분에 한 번만
 * 이 폰의 위치는 폰 안에서 견주는 데만 쓰고 어디에도 보내거나 남기지 않음(기록에는 거리 미터만)
 */
object Geuncheo {
    private const val JUSO = "https://lvd.ada.or.kr/bfblive/hyeonjang_jari.php?a=bogi"
    private const val GEORI = 150.0
    @Volatile private var salpimJung = false
    private var majimak = 0L
    private val butinTtae = HashMap<String, Long>()
    private val h = Handler(Looper.getMainLooper())

    /** 행사장 와이파이(플 주소대 192.168.8~11)에 붙어 있는가 */
    fun peulInna(c: Context): Boolean = try {
        val cm = c.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        @Suppress("DEPRECATION")
        cm.allNetworks.any { n ->
            (cm.getLinkProperties(n)?.linkAddresses ?: emptyList()).any { la ->
                val a = la.address.hostAddress ?: ""
                a.startsWith("192.168.8.") || a.startsWith("192.168.9.") || a.startsWith("192.168.10.") || a.startsWith("192.168.11.")
            }
        }
    } catch (_: Exception) { false }

    private fun heorakInna(c: Context) =
        c.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
        c.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    /** 첫 화면이 앞에 있을 때 부름. baro 가 아니면 30초에 한 번만. 근처면 butgi() 를 화면 줄에서 부름 */
    fun salpigi(act: Activity, baro: Boolean, butgi: () -> Unit) {
        if (salpimJung) return
        val now = System.currentTimeMillis()
        if (!baro && now - majimak < 30_000L) return
        salpimJung = true
        majimak = now
        val c = act.applicationContext
        Thread {
            try {
                if (peulInna(c)) { salpimJung = false; return@Thread }
                val jari = mokrok()
                if (jari.isEmpty()) { salpimJung = false; return@Thread }
                h.post {
                    if (!heorakInna(c)) {
                        salpimJung = false
                        val pref = c.getSharedPreferences("lvd_bangsong", Context.MODE_PRIVATE)
                        if (!pref.getBoolean("geuncheo_mureum", false) && !act.isFinishing) {   // 처음 한 번만 물음
                            pref.edit().putBoolean("geuncheo_mureum", true).apply()
                            try { Girok.namgi("geuncheo", mapOf("il" to "heorak_mureum")) } catch (_: Exception) { }
                            act.requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), 21)
                        }
                        return@post
                    }
                    jariBatgi(c) { na ->
                        salpimJung = false
                        if (na == null || !na.hasAccuracy() || na.accuracy > 500f) return@jariBatgi
                        var gId = ""; var gD = Double.MAX_VALUE
                        for ((id, la, lo) in jari) {
                            val r = FloatArray(1)
                            Location.distanceBetween(na.latitude, na.longitude, la, lo, r)
                            if (r[0] < gD) { gD = r[0].toDouble(); gId = id }
                        }
                        if (gD > GEORI + minOf(na.accuracy.toDouble(), 100.0)) return@jariBatgi
                        val t = butinTtae[gId] ?: 0L
                        if (System.currentTimeMillis() - t < 600_000L) return@jariBatgi
                        Thread {
                            if (peulInna(c)) return@Thread
                            h.post {
                                butinTtae[gId] = System.currentTimeMillis()
                                try { Girok.namgi("geuncheo", mapOf("il" to "butgi", "geori" to gD.toInt(), "ocha" to na.accuracy.toInt())) } catch (_: Exception) { }
                                butgi()
                            }
                        }.start()
                    }
                }
            } catch (_: Exception) { salpimJung = false }
        }.start()
    }

    /** 나스에서 켜진 행사장 자리 목록 — (아이디, 위도, 경도) */
    private fun mokrok(): List<Triple<String, Double, Double>> {
        val u = URL(JUSO)
        val cn = u.openConnection() as HttpURLConnection
        cn.connectTimeout = 8000; cn.readTimeout = 8000; cn.useCaches = false
        val t = try { cn.inputStream.bufferedReader().readText() } finally { cn.disconnect() }
        val a = JSONObject(t).optJSONArray("jari") ?: return emptyList()
        val l = ArrayList<Triple<String, Double, Double>>()
        for (i in 0 until a.length()) {
            val o = a.optJSONObject(i) ?: continue
            val id = o.optString("id"); if (id.isEmpty()) continue
            l.add(Triple(id, o.optDouble("lat"), o.optDouble("lng")))
        }
        return l
    }

    /** 이 폰 자리 하나 — 2분 안의 마지막 자리가 있으면 그것, 없으면 한 번 새로 받음(15초까지) */
    @Suppress("DEPRECATION", "MissingPermission")
    private fun jariBatgi(c: Context, kkeut: (Location?) -> Unit) {
        val lm = c.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val now = System.currentTimeMillis()
        var choe: Location? = null
        for (p in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER, "fused")) {
            val l = try { lm.getLastKnownLocation(p) } catch (_: Exception) { null } ?: continue
            if (now - l.time > 120_000L) continue
            if (choe == null || l.accuracy < choe.accuracy) choe = l
        }
        val ch = choe
        if (ch != null && ch.accuracy <= 100f) { kkeut(ch); return }
        val p = when {
            try { lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) } catch (_: Exception) { false } -> LocationManager.NETWORK_PROVIDER
            try { lm.isProviderEnabled(LocationManager.GPS_PROVIDER) } catch (_: Exception) { false } -> LocationManager.GPS_PROVIDER
            else -> { kkeut(ch); return }
        }
        var kkeunam = false
        val ls = object : LocationListener {
            override fun onLocationChanged(l: Location) { if (!kkeunam) { kkeunam = true; try { lm.removeUpdates(this) } catch (_: Exception) { }; kkeut(l) } }
            override fun onStatusChanged(p: String?, s: Int, e: Bundle?) { }
            override fun onProviderEnabled(p: String) { }
            override fun onProviderDisabled(p: String) { }
        }
        try { lm.requestSingleUpdate(p, ls, Looper.getMainLooper()) } catch (_: Exception) { kkeut(ch); return }
        h.postDelayed({ if (!kkeunam) { kkeunam = true; try { lm.removeUpdates(ls) } catch (_: Exception) { }; kkeut(ch) } }, 15_000L)
    }
}
