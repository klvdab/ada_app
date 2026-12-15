// LVD 방송 안드로이드 — 방송 알림(2.17.0, 261215 새방클, 이사장님 승인 「1」 — 방송 알림은 문자가 아니라 앱 알림으로)
// 더 보기 「방송 알림 받기」를 켜 두면, 앱이 닫혀 있어도 안드로이드 일꾼(WorkManager, 15분 간격 — 언제 깨울지는 안드로이드가 정함)이
// 중계 서버 목록(/moklok)을 살펴 새로 열린 현장영상해설 방송·TV해설방송이 있으면 폰 알림 「○○ 현장영상해설 방송이 열렸습니다」.
// 알림을 누르면 LVD 방송이 열리고 첫 화면 목록에 그 방송이 있어 곧바로 들을 수 있음. 같은 방송은 한 번만, 시험 방송은 알리지 않음.
// 켤 때 이미 나가고 있던 방송은 알리지 않음(그때부터 새로 열리는 것만). 서버에는 받는 폰 수를 세려고 폰마다 만든 무작위 번호만 보냄(이름·전화번호 없음).
// 아이폰은 같은 일을 협회 서버가 애플 알림으로 보냄(allim.php) — 안드로이드는 알림 회사를 거치지 않음.
package kr.or.ada.app.bfb

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID
import java.util.concurrent.TimeUnit

object BangsongAllim {
    private const val PREF = "lvd_bangsong_allim"
    private const val IL = "lvd_bangsong_allim"
    private const val CHANNEL = "lvd_bangsong_yeollim"
    private const val MOKLOK = "https://lvd.ada.or.kr:2053/moklok"
    private const val ALLIM = "https://lvd.ada.or.kr/bfblive/allim.php"
    private val SIHUM = Regex("시험|테스트|sihum|test", RegexOption.IGNORE_CASE)

    fun kyeojim(c: Context) = c.getSharedPreferences(PREF, Context.MODE_PRIVATE).getBoolean("on", false)

    /** 더 보기 「방송 알림 받기」 — 켜고 끔. 돌려주는 말을 앱이 읽어 드림 */
    fun bakkugi(c: Context, on: Boolean): String {
        val p = c.getSharedPreferences(PREF, Context.MODE_PRIVATE)
        val id = p.getString("id", null) ?: UUID.randomUUID().toString().replace("-", "").also { p.edit().putString("id", it).apply() }
        p.edit().putBoolean("on", on).apply()
        Thread { bonaegi(if (on) "deung" else "kkeugi", "{\"pf\":\"android\",\"token\":\"$id\"}") }.start()
        return if (on) {
            Thread { bonGeotJeokgi(c, salpigi(c, false)) }.start()   // 지금 나가는 방송은 알리지 않음
            matgigi(c)
            "방송 알림을 켰습니다. 이제부터 현장영상해설 방송이나 TV해설방송이 새로 열리면 폰 알림으로 알려 드립니다. 앱을 닫아 두셔도 됩니다. 안드로이드가 깨우는 때에 따라 열린 뒤 15분쯤 늦을 수 있습니다."
        } else {
            WorkManager.getInstance(c).cancelUniqueWork(IL)
            "방송 알림을 껐습니다."
        }
    }

    /** 앱을 켤 때마다 — 켜져 있으면 일꾼을 다시 맡겨 둠(폰을 껐다 켜도 이어지게) */
    fun sijak(c: Context) { if (kyeojim(c)) matgigi(c.applicationContext) }

    private fun matgigi(c: Context) {
        val r = PeriodicWorkRequestBuilder<Ilkkun>(15, TimeUnit.MINUTES)
            .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()).build()
        WorkManager.getInstance(c).enqueueUniquePeriodicWork(IL, ExistingPeriodicWorkPolicy.KEEP, r)
    }

    /** 중계 목록에서 알릴 만한 방송(sid → 알림 말) */
    private fun salpigi(c: Context, @Suppress("UNUSED_PARAMETER") x: Boolean): Map<String, String> {
        val t = try {
            (URL(MOKLOK).openConnection() as HttpURLConnection).run { connectTimeout = 8000; readTimeout = 8000; inputStream.bufferedReader().use { it.readText() } }
        } catch (e: Exception) { return emptyMap() }
        val rows = try { JSONObject(t).optJSONArray("rows") } catch (e: Exception) { null } ?: return emptyMap()
        val m = LinkedHashMap<String, String>()
        for (i in 0 until rows.length()) {
            val r = rows.optJSONObject(i) ?: continue
            val sid = r.optString("sid"); val jong = r.optString("jong"); val title = r.optString("title")
            if (sid.isEmpty() || jong !in setOf("live", "bangsong", "tv") || SIHUM.containsMatchIn(title)) continue
            val chan = r.optString("chan")
            m[sid] = (if (chan.isNotEmpty()) "$chan " else "") + title + (if (jong == "tv") " TV해설방송이" else " 현장영상해설 방송이") + " 열렸습니다. 누르시면 LVD 방송이 열립니다."
        }
        return m
    }

    private fun bonGeotJeokgi(c: Context, m: Map<String, String>) {
        val p = c.getSharedPreferences(PREF, Context.MODE_PRIVATE)
        val s = (p.getStringSet("bon", emptySet()) ?: emptySet()).toMutableList()
        m.keys.forEach { if (it !in s) s.add(it) }
        p.edit().putStringSet("bon", s.takeLast(300).toSet()).apply()
    }

    internal fun ilhagi(c: Context) {
        if (!kyeojim(c)) return
        val m = salpigi(c, true); if (m.isEmpty()) return
        val bon = c.getSharedPreferences(PREF, Context.MODE_PRIVATE).getStringSet("bon", emptySet()) ?: emptySet()
        val sae = m.filterKeys { it !in bon }
        bonGeotJeokgi(c, m)
        if (sae.isEmpty()) return
        if (Build.VERSION.SDK_INT >= 26) {
            (c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(NotificationChannel(CHANNEL, "방송이 열렸을 때", NotificationManager.IMPORTANCE_HIGH))
        }
        val pi = PendingIntent.getActivity(c, 7, Intent(c, BangsongActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        sae.entries.forEachIndexed { i, (sid, mal) ->
            val n = NotificationCompat.Builder(c, CHANNEL).setSmallIcon(android.R.drawable.ic_lock_silent_mode_off)
                .setContentTitle("LVD 방송").setContentText(mal).setStyle(NotificationCompat.BigTextStyle().bigText(mal))
                .setPriority(NotificationCompat.PRIORITY_HIGH).setAutoCancel(true).setContentIntent(pi).build()
            try { NotificationManagerCompat.from(c).notify(7700 + (sid.hashCode() and 0xff) + i, n) } catch (e: SecurityException) { }   // 알림 허락이 없으면 조용히
        }
    }

    private fun bonaegi(a: String, json: String) {
        try {
            (URL("$ALLIM?a=$a").openConnection() as HttpURLConnection).run {
                requestMethod = "POST"; doOutput = true; connectTimeout = 8000; readTimeout = 8000
                setRequestProperty("Content-Type", "application/json")
                outputStream.use { it.write(json.toByteArray()) }; inputStream.close()
            }
        } catch (e: Exception) { }
    }

    class Ilkkun(c: Context, p: WorkerParameters) : Worker(c, p) {
        override fun doWork(): Result { ilhagi(applicationContext); return Result.success() }
    }
}
