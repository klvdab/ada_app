package kr.or.ada.app.gilnun

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.AlertDialog
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityManager
import android.widget.Button
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import java.lang.ref.WeakReference

/**
 * 2.507.0 (261218-A126, 이사장님 지시 2026-12-18 13시 25분·승인 13시 29분, 아이폰 SeoljeongDanyeo.swift 와 같은 뜻)
 * 폰 설정에 다녀오기 — 마치면 하시던 길눈 자리로.
 *  ① 나가기 전에 무엇을 고르는지 짧게 말함
 *  ② 켜신 것이 보이면 길눈을 저절로 앞으로 불러옴. 폰이 막으면 「설정으로 돌아가기」 알림을 띄움
 *     (설정 화면을 길눈 위에 얹어 열므로, 폰의 뒤로 가기로도 길눈으로 돌아옴)
 *  ③ 돌아오시면 하시던 단추에 커서를 놓고 결과를 한 번 말함
 */
object SeoljeongDanyeo {
    enum class Jong(val ireum: String, val halIl: String) {
        WICHI("위치 허락", "권한, 위치에서 앱 사용 중에만 허용을 고르시고 정확한 위치 사용을 켜십시오."),
        PONWICHI("폰 위치", "위치 사용을 켜십시오."),
        MAIK("마이크 허락", "권한, 마이크에서 앱 사용 중에만 허용을 고르십시오."),
        KAMERA("카메라 허락", "권한, 카메라에서 앱 사용 중에만 허용을 고르십시오."),
        DALLYEOK("캘린더 허락", "권한, 캘린더에서 허용을 고르십시오."),
        ALLIM("알림 허락", "알림 허용을 켜십시오."),
        ALRAM("알람 허락", "알람 및 리마인더 허용을 켜십시오.")
    }

    private const val CHANNEL = "gilnun_seoljeong"
    private const val BEON = 26121
    private val main = Handler(Looper.getMainLooper())
    private var yeoneunJung = false
    private var salpim: Runnable? = null

    private fun sp(c: Context) = c.getSharedPreferences("gn_seoljeong_danyeo", Context.MODE_PRIVATE)
    private fun itda(c: Context, p: String) = ContextCompat.checkSelfPermission(c, p) == PackageManager.PERMISSION_GRANTED
    private fun aeIreum(c: Context) = try { c.applicationInfo.loadLabel(c.packageManager).toString() } catch (e: Exception) { "길눈" }

    /** 바라시던 대로 켜졌는가 */
    private fun doem(c: Context, j: Jong): Boolean = when (j) {
        Jong.WICHI -> itda(c, Manifest.permission.ACCESS_FINE_LOCATION)
        Jong.PONWICHI -> HeorakAllim.wichiMal(c) != "폰 위치 꺼짐"
        Jong.MAIK -> itda(c, Manifest.permission.RECORD_AUDIO)
        Jong.KAMERA -> itda(c, Manifest.permission.CAMERA)
        Jong.DALLYEOK -> itda(c, Manifest.permission.READ_CALENDAR) && itda(c, Manifest.permission.WRITE_CALENDAR)
        Jong.ALLIM -> NotificationManagerCompat.from(c).areNotificationsEnabled()
        Jong.ALRAM -> Build.VERSION.SDK_INT < 31 || (c.getSystemService(Context.ALARM_SERVICE) as? AlarmManager)?.canScheduleExactAlarms() != false
    }

    private fun sangtaeMal(c: Context, j: Jong): String = if (j == Jong.WICHI) HeorakAllim.wichiMal(c) else if (doem(c, j)) "켜짐" else "꺼짐"

    /** 무엇을 고르는지 짧게 말한 뒤 폰 설정을 엶. jari 는 돌아와 커서를 놓을 단추의 첫머리 글 */
    fun yeolgi(a: Activity, j: Jong, jari: String = "") {
        if (yeoneunJung) return
        yeoneunJung = true
        Girok.namgi("seoljeong_danyeo", mapOf("il" to "naga", "jong" to j.name, "jari" to jari))
        val m = j.halIl + " 마치시면 하시던 자리로 돌아옵니다."
        Sori.mal(m)
        main.postDelayed({
            yeoneunJung = false
            if (a.isFinishing) return@postDelayed
            val pkg = Uri.parse("package:" + a.packageName)
            val i = when {
                j == Jong.PONWICHI -> Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                j == Jong.ALLIM && Build.VERSION.SDK_INT >= 26 -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, a.packageName)
                j == Jong.ALRAM && Build.VERSION.SDK_INT >= 31 -> Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, pkg)
                else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg)
            }
            sp(a).edit().putString("jong", j.name).putString("jari", jari).putString("jeon", sangtaeMal(a, j))
                .putLong("ttae", System.currentTimeMillis()).apply()
            try {
                a.startActivity(i)   // 길눈 위에 얹어 엶(새 묶음으로 열지 않음) — 뒤로 가기로 길눈에 돌아오게
                jikigi(a, j)
            } catch (e: Exception) {
                try { a.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg)); jikigi(a, j) }
                catch (e2: Exception) { sp(a).edit().clear().apply(); Sori.mal("설정 화면을 열지 못했습니다.") }
            }
        }, minOf(9000L, 800L + m.length * 115L))
    }

    /** 나가 계신 동안 1초마다 — 켜지면 길눈을 앞으로. 5분까지 */
    private fun jikigi(a: Activity, j: Jong) {
        salpim?.let { main.removeCallbacks(it) }
        val w = WeakReference(a)
        val app = a.applicationContext
        val cheoeum = doem(app, j)
        val sijak = System.currentTimeMillis()
        var allimHam = false
        val r = object : Runnable {
            override fun run() {
                val t = w.get()
                if (t == null || t.isFinishing || sp(app).getString("jong", null) == null || System.currentTimeMillis() - sijak > 300_000) { salpim = null; return }
                if (!cheoeum && doem(app, j)) {
                    salpim = null
                    main.postDelayed({
                        if (sp(app).getString("jong", null) == null) return@postDelayed
                        try { t.startActivity(dorawaIntent(t)) } catch (e: Exception) { Girok.namgi("seoljeong_danyeo_oryu", mapOf("e" to (e.message ?: ""))) }
                        main.postDelayed({ if (sp(app).getString("jong", null) != null) allim(t) }, 2000)   // 폰이 막았으면 알림으로
                    }, 1200)
                    return
                }
                if (!allimHam && System.currentTimeMillis() - sijak > 25_000) { allimHam = true; allim(t) }
                main.postDelayed(this, 1000)
            }
        }
        salpim = r
        main.postDelayed(r, 2000)
    }

    private fun dorawaIntent(a: Activity) = Intent(a, a.javaClass).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)

    private fun allim(a: Activity) {
        try {
            if (!NotificationManagerCompat.from(a).areNotificationsEnabled()) return
            val nm = a.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26 && nm.getNotificationChannel(CHANNEL) == null)
                nm.createNotificationChannel(NotificationChannel(CHANNEL, "설정에서 돌아가기", NotificationManager.IMPORTANCE_HIGH))
            nm.notify(BEON, NotificationCompat.Builder(a, CHANNEL)
                .setSmallIcon(android.R.drawable.ic_menu_revert)
                .setContentTitle("${aeIreum(a)} 설정으로 돌아가기")
                .setContentText("마치셨으면 이 알림을 누르십시오. 하시던 자리로 돌아갑니다.")
                .setPriority(NotificationCompat.PRIORITY_HIGH).setAutoCancel(true)
                .setContentIntent(PendingIntent.getActivity(a, BEON, dorawaIntent(a).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
                .build())
        } catch (e: Exception) { Girok.namgi("seoljeong_danyeo_oryu", mapOf("e" to (e.message ?: ""))) }
    }

    /** 화면이 앞으로 올 때 — 다녀오신 것이면 화면을 새로 그리고(saero), 결과를 말하고, 하시던 단추에 커서를(chojeom) */
    fun dorawatda(a: Activity, saero: (String) -> Unit, chojeom: (View) -> Unit) {
        val p = sp(a)
        val j = try { Jong.valueOf(p.getString("jong", null) ?: return) } catch (e: Exception) { p.edit().clear().apply(); return }
        val jari = p.getString("jari", "") ?: ""
        val jeon = p.getString("jeon", "") ?: ""
        val orae = System.currentTimeMillis() - p.getLong("ttae", 0L) > 1_800_000
        p.edit().clear().apply()
        salpim?.let { main.removeCallbacks(it) }; salpim = null
        try { (a.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(BEON) } catch (e: Exception) {}
        if (orae) return
        main.postDelayed({
            if (a.isFinishing) return@postDelayed
            val s = sangtaeMal(a, j)
            Girok.namgi("seoljeong_danyeo", mapOf("il" to "doraom", "jong" to j.name, "jari" to jari, "jeon" to jeon, "hu" to s))
            saero(jari)
            val ir = aeIreum(a)
            val m = (if (ir.endsWith("눈")) "${ir}으로" else "${ir}로") + " 돌아왔습니다. " +
                (if (s == jeon) "${j.ireum}${if (j == Jong.PONWICHI) "는" else "은"} 그대로입니다." else "${j.ireum}${if (j == Jong.PONWICHI) "가" else "이"} 바뀌었습니다.") + " 지금은 $s 입니다." +
                // 2.515.0 (261222, 이사장님 승인 「그래」) 다녀오신 뒤 위치를 쓸 수 없게 되었으면 무엇이 안 되는지와 바로잡는 차례를 말함
                (if (j == Jong.WICHI && s != "허락됨") " 이대로는 길눈이 지금 계신 곳을 알 수 없어 길 안내를 하지 못합니다. 설정 탭의 위치 허락 단추를 다시 누르고, 권한, 위치에서 앱 사용 중에만 허용을 골라 주십시오." else "")
            Sori.mal(m.replace(" 입니다", "입니다"))
            if (jari.isNotEmpty()) main.postDelayed({ if (!a.isFinishing) chatgi(a.window.decorView, jari)?.let(chojeom) }, minOf(9000L, 1000L + m.length * 115L))
        }, 900)
    }

    private fun chatgi(v: View, jari: String): View? {
        if (v is Button && v.text.startsWith(jari) && v.isShown) return v
        if (v is ViewGroup) for (n in 0 until v.childCount) chatgi(v.getChildAt(n), jari)?.let { return it }
        return null
    }

    /** 허락이 꺼져 있을 때 — 말로만 알리지 않고 바로 켜러 가는 단추를 함께 */
    fun mureum(a: Activity, j: Jong, geul: String, jari: String = "") {
        val m = "$geul 설정 열기를 누르시면 켜는 곳으로 바로 갑니다."
        val tokbaek = (a.getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager)?.isTouchExplorationEnabled == true
        if (!tokbaek) Sori.mal(m)   // 톡백이 창을 읽으므로 두 번 듣지 않게
        try {
            AlertDialog.Builder(a).setTitle(j.ireum).setMessage(m)
                .setPositiveButton("설정 열기") { _, _ -> yeolgi(a, j, jari) }
                .setNegativeButton("나중에", null).show()
        } catch (e: Exception) { Sori.mal(geul) }
    }
}
