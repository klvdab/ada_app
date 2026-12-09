// LVD 방송 안드로이드(듣는 앱) — 폰 살림 지키기와 재기 (2.17.0판, 빌드 261209-L28, 새방클, 이사장님 승인 2026-12-09 「1부터 순서대로 수정하자」)
// 이사장님 말씀(2026-12-09): 안경 시험 앱과 같은 기준으로 — 메모리에 주는 영향, 손쉬운 사용, 길눈과 여러 앱에서 되던 것을 놓치면 안 됨.
//   말로 「괜찮다」 하지 않고 잰 숫자로 보고하기 위함.
// 하는 일
//   1. 재기: 현장영상해설 듣기·영상으로 보기·앱 라디오 가운데 하나라도 도는 동안 30초마다 앱이 쓰는 메모리(MB, PSS),
//      계산 힘(CPU 퍼센트), 폰 온도 상태, 전지, 한 시간당 전지 소모, 절전 모드를 이용 기록(applog)에 남김.
//      이름·전화번호·위치는 남기지 않음.
//   2. 열: 듣는 분이 고른 것은 앱이 스스로 끄지 않음(이사장님 원칙 11-24). 폰이 아주 뜨거워지면(안드로이드 10부터 알려 줌)
//      한 번만 까닭과 할 수 있는 일을 알리고, 식으면 한 번 알림.
//   3. 메모리가 모자란다는 알림(onTrimMemory)이 오면 그때의 메모리를 기록함.
package kr.or.ada.app.bfb

import android.content.ComponentCallbacks2
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.os.BatteryManager
import android.os.Build
import android.os.Debug
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.system.Os
import android.system.OsConstants
import java.io.File
import java.util.concurrent.Executors

object Jaewon {
    private var app: Context? = null
    private val main = Handler(Looper.getMainLooper())
    private val pool = Executors.newSingleThreadExecutor()
    private var sijakDoem = false
    private var dolgo = false
    private var neomu = false
    private var jeonjiSijak = -1
    private var jeonjiSijakT = 0L
    private var cpuAp = -1L
    private var cpuApT = 0L

    /** 앱(화면이나 방송 일꾼)이 켜질 때 — 여러 번 불러도 한 번만 */
    fun sijak(ctx: Context) {
        if (sijakDoem) return
        sijakDoem = true
        val c = ctx.applicationContext
        app = c
        if (Build.VERSION.SDK_INT >= 29) {
            try {
                val pm = c.getSystemService(Context.POWER_SERVICE) as PowerManager
                pm.addThermalStatusListener(c.mainExecutor) { st -> yeolBakkwim(st) }
            } catch (_: Exception) { }
        }
        c.registerComponentCallbacks(object : ComponentCallbacks2 {
            override fun onTrimMemory(level: Int) {
                if (level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW || level == ComponentCallbacks2.TRIM_MEMORY_RUNNING_MODERATE) {
                    pool.execute { Girok.namgi("memory_gyeonggo", mapOf("level" to level, "mb" to memoryMB(), "doneun" to doneunMal())) }
                }
            }
            override fun onConfigurationChanged(newConfig: Configuration) {}
            @Deprecated("") override fun onLowMemory() { pool.execute { Girok.namgi("memory_gyeonggo", mapOf("level" to "low", "mb" to memoryMB())) } }
        })
        main.post(dolgi)
    }

    private fun doneunMal(): String = listOfNotNull(
        if (Deut.kyeojim) "deut" else null,
        if (Deut.bogiJung) "bogi" else null,
        if (AppRadio.jigeumId.isNotEmpty()) "radio" else null
    ).joinToString(",")

    // 30초마다 — 도는 일이 있을 때만 잼
    private val dolgi = object : Runnable {
        override fun run() {
            val d = doneunMal()
            if (d.isNotEmpty() && !dolgo) {
                dolgo = true
                jeonjiSijak = jeonji(); jeonjiSijakT = SystemClock.elapsedRealtime()
                pool.execute { cpuBaek(); Girok.namgi("jaewon_sijak", mapOf("mb" to memoryMB(), "yeol" to yeolIreum(), "jeonji" to jeonjiSijak, "doneun" to d)) }
            } else if (d.isNotEmpty()) {
                pool.execute { jaegi("jaewon", d) }
            } else if (dolgo) {
                dolgo = false
                pool.execute { jaegi("jaewon_kkeut", "") }
            }
            main.postDelayed(this, 30000)
        }
    }

    private fun jaegi(e: String, d: String) {
        val m = mutableMapOf<String, Any?>("mb" to memoryMB(), "cpu" to cpuBaek(), "yeol" to yeolIreum(), "jeonji" to jeonji(),
            "jeoljeon" to jeoljeon(), "doneun" to d)
        val bun = (SystemClock.elapsedRealtime() - jeonjiSijakT) / 60000.0
        val j = jeonji()
        if (jeonjiSijak >= 0 && j >= 0 && bun >= 5 && !chungjeon()) m["jeonji_siganmada"] = ((jeonjiSijak - j) / bun * 60).toInt()
        Girok.namgi(e, m)
    }

    // ───── 열 ─────

    private fun yeolBakkwim(st: Int) {
        val nm = st >= PowerManager.THERMAL_STATUS_SEVERE
        pool.execute { Girok.namgi("yeol", mapOf("yeol" to yeolIreum(), "jeoljeon" to jeoljeon(), "mb" to memoryMB(), "doneun" to doneunMal())) }
        if (nm == neomu) return
        neomu = nm
        val d = doneunMal()
        if (d.isEmpty()) return
        Deut.mal?.invoke(if (!nm) "폰이 식었습니다."
            else if (d.contains("bogi")) "폰이 아주 뜨겁습니다. 영상 화면에서 뒤로 나와 소리로만 들으시면 폰이 빨리 식습니다. 해설은 그대로 들립니다."
            else "폰이 아주 뜨겁습니다. 듣기는 그대로 이어집니다. 햇볕을 피하고 폰 덮개를 벗기면 빨리 식습니다.")
    }

    // ───── 재는 도구 ─────

    /** 앱이 쓰는 메모리(MB) — 다른 앱과 나눠 쓰는 몫까지 셈한 PSS */
    fun memoryMB(): Int = try { val mi = Debug.MemoryInfo(); Debug.getMemoryInfo(mi); mi.totalPss / 1024 } catch (_: Exception) { -1 }

    /** 앞에 잰 뒤로 이 앱이 쓴 계산 힘(퍼센트, 코어 하나가 꽉 차면 100) */
    private fun cpuBaek(): Int = try {
        val f = File("/proc/self/stat").readText()
        val p = f.substring(f.lastIndexOf(')') + 2).split(" ")
        val tik = p[11].toLong() + p[12].toLong()   // utime, stime (14·15번째 칸)
        val hz = Os.sysconf(OsConstants._SC_CLK_TCK).let { if (it > 0) it else 100L }
        val jigeum = SystemClock.elapsedRealtime()
        val r = if (cpuAp >= 0 && jigeum - cpuApT > 1000) (((tik - cpuAp) * 1000.0 / hz) / (jigeum - cpuApT) * 100).toInt() else -1
        cpuAp = tik; cpuApT = jigeum
        r
    } catch (_: Exception) { -1 }

    fun yeolIreum(): String {
        if (Build.VERSION.SDK_INT < 29) return "모름"
        val pm = app?.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return "모름"
        return when (pm.currentThermalStatus) {
            PowerManager.THERMAL_STATUS_NONE -> "보통"
            PowerManager.THERMAL_STATUS_LIGHT -> "조금 따뜻"
            PowerManager.THERMAL_STATUS_MODERATE -> "따뜻"
            PowerManager.THERMAL_STATUS_SEVERE -> "뜨거움"
            PowerManager.THERMAL_STATUS_CRITICAL -> "아주 뜨거움"
            else -> "위험하게 뜨거움"
        }
    }

    private fun jeoljeon(): Boolean = (app?.getSystemService(Context.POWER_SERVICE) as? PowerManager)?.isPowerSaveMode ?: false

    fun jeonji(): Int = try { (app?.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager)?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1 } catch (_: Exception) { -1 }

    private fun chungjeon(): Boolean = try {
        (app?.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0
    } catch (_: Exception) { false }
}
