// 안드로이드 자봉 — 화면이 꺼져도 점지도 그리기를 붙들어 두는 알림 칸의 자봉 (2.3.0, 빌드 261001-A2에 만듦, 261002-J1 에 JabongActivity.kt 에서 떼어 옮김)
// 위치와 몸 센서가 잠들지 않게 — 아이폰은 위치 바탕 실행이 같은 일을 함.
package kr.or.ada.app.jabong

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.Wichi

class JabongService : Service() {
    private var jamsoe: PowerManager.WakeLock? = null
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // 2.42.0 (261129-A39) 자봉 화면이 부를 때만 켬 — 시스템이 뒤에서 다시 살릴 때 위치·마이크 포그라운드를 켜려다 안드로이드 15에서 꺼지던 일 막음(길눈 2.110.0과 같음)
        if (intent?.getBooleanExtra("apeseo", false) != true) { stopSelf(); return START_NOT_STICKY }
        JabongBonche.sijak(this)
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(NotificationChannel("jabong", "자봉 점지도 그리기", NotificationManager.IMPORTANCE_LOW))
        val yeolgi = PendingIntent.getActivity(this, 0, Intent(this, JabongActivity::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "jabong") else Notification.Builder(this)
        val n = b.setContentTitle("자봉").setContentText("점지도를 그리는 중입니다. 화면이 꺼져도 이어 그립니다")
            .setSmallIcon(android.R.drawable.ic_menu_mylocation).setContentIntent(yeolgi).setOngoing(true).build()
        try {
            // 2.42.0 말하며 걷기 — 마이크 허락이 있으면 마이크 쓰임도 함께 알려 화면이 꺼져도 들음(못 받으면 위치만)
            var maik = false
            if (Build.VERSION.SDK_INT >= 30 && (JbMalgeotgi.sseunda(this) || Tomak.kyeojim(this)) &&
                androidx.core.content.ContextCompat.checkSelfPermission(this, android.Manifest.permission.RECORD_AUDIO) == android.content.pm.PackageManager.PERMISSION_GRANTED) {
                try { startForeground(2, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE); maik = true } catch (e: Exception) { Girok.namgi("jb_service_maik", mapOf("e" to (e.message ?: "").take(60))) }
            }
            if (!maik) { if (Build.VERSION.SDK_INT >= 29) startForeground(2, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION) else startForeground(2, n) }
        } catch (e: Exception) {
            Girok.namgi("jb_service", mapOf("ok" to false, "e" to (e.message ?: "")))
            stopSelf(); return START_NOT_STICKY
        }
        if (jamsoe == null) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            jamsoe = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "jabong:geurigi").apply { acquire(3 * 60 * 60 * 1000L) }
        }
        Wichi.sijak(this)
        return START_NOT_STICKY   // 2.42.0 뒤에서 저절로 다시 살리지 않음
    }

    override fun onDestroy() {
        try { jamsoe?.takeIf { it.isHeld }?.release() } catch (e: Exception) {}
        jamsoe = null
        super.onDestroy()
    }

    companion object {
        fun kyeogi(c: Context) {
            if (!Wichi.heorakItda) return
            try {
                val i = Intent(c, JabongService::class.java).putExtra("apeseo", true)
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            } catch (e: Exception) { Girok.namgi("jb_service", mapOf("ok" to false, "kyeogi" to (e.message ?: ""))) }
        }
        fun kkeugi(c: Context?) { c?.let { try { it.stopService(Intent(it, JabongService::class.java)) } catch (e: Exception) {} } }
    }
}
