// LVD 송출 안드로이드 — 폰 살림 지키기와 재기 (1.21.0판, 빌드 261209-B39, 새방클, 이사장님 승인 2026-12-09 「1부터 순서대로 수정하자」)
// 이사장님 말씀(2026-12-09): 안경 시험 앱과 같은 기준으로 — 메모리에 주는 영향, 손쉬운 사용, 길눈과 여러 앱에서 되던 것을 놓치면 안 됨.
//   또 「LVD 송출이 켜져 있으면 폰이 심하게 버벅거린다」 하심 — 말로 「괜찮다」 하지 않고 잰 숫자로 보고하기 위함.
// 하는 일
//   1. 재기: 현장 방송·무대 영상 녹화·교육 녹화 가운데 하나라도 도는 동안 30초마다 앱이 쓰는 메모리(MB, PSS),
//      계산 힘(CPU 퍼센트), 폰 온도 상태, 전지, 한 시간당 전지 소모, 절전 모드, 듣는 분 수를 이용 기록(applog)에 남김.
//      이름·전화번호·위치·해설 소리는 남기지 않음.
//   2. 열: 뜨거워지거나 절전이면 인터넷 영상 화질을 한 단계 낮춤(영상과 소리는 계속). 아주 뜨거우면(안드로이드 10부터 알려 줌)
//      인터넷 영상만 쉬고 해설 소리는 계속, 첫 화면 한 줄로 까닭과 할 수 있는 일을 알림. 식으면 지우고 저절로 영상으로.
//      현장 방송(듣는 분께 가는 해설 소리)과 녹화는 어떤 경우에도 멈추지 않음.
//   3. 메모리가 모자란다는 알림(onTrimMemory)이 오면 그때의 메모리를 기록함.
package kr.or.ada.app.byod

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
    const val NEOMU_MAL = "폰이 아주 뜨겁습니다. 현장 방송과 녹화는 그대로 합니다. 인터넷 영상만 잠시 쉬고 해설 소리는 계속 나갑니다. 햇볕을 피하고 폰 덮개를 벗기면 빨리 식습니다."

    @Volatile var gyoyukJung = false   // 교육 녹화·인터넷 방송·TV해설방송 화면이 열려 있는가(GyoyukActivity 가 적음)

    private var app: Context? = null
    private val main = Handler(Looper.getMainLooper())
    private val pool = Executors.newSingleThreadExecutor()
    private var sijakDoem = false
    private var dolgo = false
    private var neomu = false
    private var apDan = -1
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
        if (Bang.kyeojim) "bang" else null,
        if (MudaeNokhwa.nokhwaJung) "mudae" else null,
        if (gyoyukJung) "gyoyuk" else null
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
                danBogi()   // 1.21.0 절전 모드가 바뀐 것도 30초마다 살핌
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
            "jeoljeon" to jeoljeon(), "doneun" to d, "deutneun" to Bang.deutnunSu, "bps" to InteonetYeongsang.bitRate)
        val bun = (SystemClock.elapsedRealtime() - jeonjiSijakT) / 60000.0
        val j = jeonji()
        if (jeonjiSijak >= 0 && j >= 0 && bun >= 5 && !chungjeon()) m["jeonji_siganmada"] = ((jeonjiSijak - j) / bun * 60).toInt()
        Girok.namgi(e, m)
    }

    // ───── 열 ─────

    /** 1.21.0 폰 열 단계 — 0 보통, 1 뜨거움(MODERATE)·절전, 2 아주 뜨거움(SEVERE 이상) */
    fun yeolDan(): Int {
        val pm = app?.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return 0
        val st = if (Build.VERSION.SDK_INT >= 29) pm.currentThermalStatus else 0
        return when {
            st >= PowerManager.THERMAL_STATUS_SEVERE -> 2
            st >= PowerManager.THERMAL_STATUS_MODERATE || pm.isPowerSaveMode -> 1
            else -> 0
        }
    }

    /** 단계가 바뀌면 인터넷 영상에 알림(뜨거우면 화질 낮춤, 아주 뜨거우면 영상만 쉼, 식으면 다시) */
    private fun danBogi() {
        val d = yeolDan()
        if (d == apDan) return
        apDan = d
        Inteonet.yeolBakkwim(d)
    }

    private fun yeolBakkwim(st: Int) {
        val nm = st >= PowerManager.THERMAL_STATUS_SEVERE
        pool.execute { Girok.namgi("yeol", mapOf("yeol" to yeolIreum(), "jeoljeon" to jeoljeon(), "mb" to memoryMB(), "doneun" to doneunMal())) }
        danBogi()
        if (nm == neomu) return
        neomu = nm
        if (nm) { if (Bang.jalmot.isEmpty() && doneunMal().isNotEmpty()) { Bang.jalmot = NEOMU_MAL; Bang.allyeo() } }
        else if (Bang.jalmot == NEOMU_MAL) { Bang.jalmot = ""; Bang.allyeo() }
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
