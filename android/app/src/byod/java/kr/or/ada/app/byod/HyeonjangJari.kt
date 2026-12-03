package kr.or.ada.app.byod

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import java.lang.ref.WeakReference
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale
import java.util.UUID
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * 1.19.0 (261203-B38, 새방클, 이사장님 승인 261203 「좋아. 기능이 필요할거 같아. 지금 넣자」) 행사장 자리 알리기
 * 플린트 2로 BYOD 현장 방송이 켜져 있는 동안 이 폰의 자리(= 행사장)를 나스 hyeonjang_jari.php 에 남김.
 * LVD 방송 앱은 이 자리와 듣는 분 폰 자리를 폰 안에서 견주어 150미터 안이면 행사장 와이파이에 붙음.
 * - 위치 허락은 처음 방송을 켤 때 한 번 물음. 자리는 10분마다 새로, 방송을 멈추면 곧바로 지움(나스도 12시간 지나면 버림)
 * - 행사장 와이파이에는 인터넷이 없으므로 모바일 데이터로 보내고, 안 되면 보통 길로 한 번 더
 */
object HyeonjangJari {
    private const val GIL = "https://lvd.ada.or.kr/bfblive/hyeonjang_jari.php"
    private val h = Handler(Looper.getMainLooper())
    private var ctx: Context? = null
    private var act = WeakReference<Activity>(null)
    private var na: Location? = null
    private var nameunTtae = 0L
    private var kyeojyeotda = false
    private var batneunJung = false
    private var sijakDoem = false

    private val tik = object : Runnable {
        override fun run() {
            try { salpigi() } catch (_: Exception) { }
            h.postDelayed(this, 15_000L)
        }
    }

    fun sijak(a: Activity) {
        act = WeakReference(a)
        ctx = a.applicationContext
        if (!sijakDoem) { sijakDoem = true; h.postDelayed(tik, 5_000L) }
    }

    private fun id(c: Context): String {
        val p = c.getSharedPreferences("byod_jari", Context.MODE_PRIVATE)
        p.getString("jari_id", "")?.let { if (it.isNotEmpty()) return it }
        val s = "a" + UUID.randomUUID().toString().replace("-", "").take(16)
        p.edit().putString("jari_id", s).apply()
        return s
    }

    private fun heorakInna(c: Context) =
        c.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
        c.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    private fun salpigi() {
        val c = ctx ?: return
        val on = Bang.kyeojim && Flint.flintInga(c)
        if (on) {
            if (!kyeojyeotda) { kyeojyeotda = true; na = null; nameunTtae = 0L }
            if (!heorakInna(c)) {
                val p = c.getSharedPreferences("byod_jari", Context.MODE_PRIVATE)
                val a = act.get()
                if (!p.getBoolean("mureum", false) && a != null && !a.isFinishing) {   // 처음 방송을 켤 때 한 번만 물음
                    p.edit().putBoolean("mureum", true).apply()
                    a.requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), 31)
                }
                return
            }
            val n = na
            if ((n == null || (n.accuracy > 65f && System.currentTimeMillis() - nameunTtae > 60_000L)) && !batneunJung) jariBatgi(c)
            if (n != null && System.currentTimeMillis() - nameunTtae > 600_000L) bonaegi(c)
        } else if (kyeojyeotda) {
            kyeojyeotda = false
            na = null
            yocheong(c, "a=kkeum&id=" + id(c), "kkeum")
        }
    }

    @Suppress("DEPRECATION", "MissingPermission")
    private fun jariBatgi(c: Context) {
        val lm = c.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val now = System.currentTimeMillis()
        for (p in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER, "fused")) {
            val l = try { lm.getLastKnownLocation(p) } catch (_: Exception) { null } ?: continue
            if (now - l.time < 120_000L) saeJari(c, l)
        }
        val p = when {
            try { lm.isProviderEnabled(LocationManager.GPS_PROVIDER) } catch (_: Exception) { false } -> LocationManager.GPS_PROVIDER
            try { lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) } catch (_: Exception) { false } -> LocationManager.NETWORK_PROVIDER
            else -> return
        }
        batneunJung = true
        var kkeunam = false
        val ls = object : LocationListener {
            override fun onLocationChanged(l: Location) {
                if (kkeunam) return
                kkeunam = true; batneunJung = false
                try { lm.removeUpdates(this) } catch (_: Exception) { }
                saeJari(c, l)
            }
            override fun onStatusChanged(p: String?, s: Int, e: Bundle?) { }
            override fun onProviderEnabled(p: String) { }
            override fun onProviderDisabled(p: String) { }
        }
        try { lm.requestSingleUpdate(p, ls, Looper.getMainLooper()) } catch (_: Exception) { batneunJung = false; return }
        h.postDelayed({ if (!kkeunam) { kkeunam = true; batneunJung = false; try { lm.removeUpdates(ls) } catch (_: Exception) { } } }, 30_000L)
    }

    /** 더 정확한 자리만 바꾸고 곧바로 알림 */
    private fun saeJari(c: Context, l: Location) {
        if (!kyeojyeotda || !l.hasAccuracy() || l.accuracy > 300f) return
        val a = na
        if (a != null && a.accuracy <= l.accuracy) return
        na = l
        bonaegi(c)
    }

    private fun bonaegi(c: Context) {
        val l = na ?: return
        nameunTtae = System.currentTimeMillis()
        val qs = String.format(Locale.US, "a=namgi&id=%s&lat=%.6f&lng=%.6f&acc=%d", id(c), l.latitude, l.longitude, l.accuracy.toInt())
        yocheong(c, qs, "namgi")
    }

    private fun yocheong(c: Context, qs: String, il: String) {
        val u = GIL + "?k=" + Haengsa.YEOLSOE + "&" + qs
        Thread {
            var ok = false
            val mang = try { moba(c) } catch (_: Exception) { null }
            for (n in listOf(mang, null)) {   // 모바일 데이터로 먼저, 안 되면 보통 길로 한 번 더
                if (ok) break
                ok = try {
                    val url = URL(u)
                    val cn = (n?.openConnection(url) ?: url.openConnection()) as HttpURLConnection
                    cn.connectTimeout = 8000; cn.readTimeout = 8000; cn.useCaches = false
                    val t = try { cn.inputStream.bufferedReader().readText() } finally { cn.disconnect() }
                    t.contains("\"ok\":true")
                } catch (_: Exception) { false }
                if (mang == null) break   // 모바일 데이터를 못 잡았으면 보통 길로 한 번만(같은 길 두 번 하지 않음)
            }
            try { Girok.namgi("hyeonjang_jari", mapOf("il" to il, "ok" to if (ok) "1" else "0")) } catch (_: Exception) { }
        }.start()
    }

    /** 모바일 데이터 망 — 행사장 와이파이에는 인터넷이 없음. 8초 안에 못 잡으면 null */
    private fun moba(c: Context): Network? {
        val cm = c.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        var jabeun: Network? = null
        val l = CountDownLatch(1)
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) { jabeun = network; l.countDown() }
        }
        try {
            cm.requestNetwork(NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_CELLULAR)
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET).build(), cb)
            l.await(8, TimeUnit.SECONDS)
        } catch (_: Exception) { }
        h.postDelayed({ try { cm.unregisterNetworkCallback(cb) } catch (_: Exception) { } }, 20_000L)
        return jabeun
    }
}
