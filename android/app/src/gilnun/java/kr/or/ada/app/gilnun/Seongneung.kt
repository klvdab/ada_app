package kr.or.ada.app.gilnun

// 성능 재기 — 2.504.0 (이사장님 승인 2026-12-09 20시 39분 「1」 폰 버벅거림 줄이기, 아이폰 Seongneung.swift 와 같은 뜻)
// 앱이 앞에 있는 동안 5분마다 메모리(실제 차지, PSS), 앱 CPU(5분 평균 %), 폰 열 상태, 절전 모드, 기기 이름·램 크기를
// 기록 "seongneung" 으로 남깁니다. 대클이 1시간 점검·아침 보고에서 폰 사양별로 견주어 봅니다. 개인 정보는 담지 않습니다.
import android.app.ActivityManager
import android.content.Context
import android.os.Build
import android.os.Debug
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock

object Seongneung {
    private val h = Handler(Looper.getMainLooper())
    private var sijakham = false
    private var apCpu = 0L
    private var apTtae = 0L
    @Volatile var apE = false   // 화면이 앞에 있는가(onResume·onPause 에서)

    fun sijak(c: Context) {
        if (sijakham) return
        sijakham = true
        val ac = c.applicationContext
        apCpu = Process.getElapsedCpuTime(); apTtae = SystemClock.elapsedRealtime()
        val r = object : Runnable {
            override fun run() { try { jaegi(ac) } catch (e: Exception) {}; h.postDelayed(this, 300_000) }
        }
        h.postDelayed(r, 60_000)
    }

    private fun jaegi(c: Context) {
        val cpu = Process.getElapsedCpuTime()
        val now = SystemClock.elapsedRealtime()
        val pct = if (now > apTtae) (cpu - apCpu).toDouble() / (now - apTtae) * 100.0 else 0.0
        apCpu = cpu; apTtae = now
        if (!apE) return
        val mi = Debug.MemoryInfo(); Debug.getMemoryInfo(mi)
        val am = c.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val sm = ActivityManager.MemoryInfo(); am.getMemoryInfo(sm)
        val pm = c.getSystemService(Context.POWER_SERVICE) as PowerManager
        val yeol = if (Build.VERSION.SDK_INT >= 29) pm.currentThermalStatus else -1
        Girok.namgi("seongneung", mapOf(
            "mb" to mi.totalPss / 1024,
            "cpu" to Math.round(pct * 10) / 10.0,
            "yeol" to yeol,
            "jeojeollyeok" to pm.isPowerSaveMode,
            "ram_gb" to Math.round(sm.totalMem / 1e8) / 10.0,
            "ram_moja" to sm.lowMemory,
            "gigi" to (Build.MANUFACTURER + " " + Build.MODEL),
            // 무거울 때 무엇을 쓰고 있었는지
            "yeojeong" to (YeojeongEngine.jigeum != null),
            "jeom" to (JeomEngine.gil != null),
            "hai" to Seoljeong.hiGilnun,
            "bangsong" to (Bangsong.jong != BangsongJong.EOPSEUM && !Bangsong.meomchum)
        ))
    }
}
