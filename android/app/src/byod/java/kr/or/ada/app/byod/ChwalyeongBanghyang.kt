// LVD 송출 안드로이드 — 촬영 방향 (1.21.0판, 빌드 261209-B39, 새방클, 이사장님 결정 2026-12-07 「1」, 고치기 승인 2026-12-09 「1부터 순서대로 수정하자」)
// 이사장님 말씀(2026-12-07): LVD 송출 카메라가 세로로만 찍혀 불편 — 가로 촬영도 되게. 폰 자세 따라 저절로 바뀌고, 가로·세로를 골라 고정할 수도 있게.
// 하는 일 (아이폰 1.22.0 ChwalyeongBanghyang 과 같음)
//   1. 더 보기의 「촬영 방향」 단추로 세 가지를 차례로 고름: 폰 자세 따라 저절로(처음값) → 가로로 고정 → 세로로 고정.
//   2. 폰 자세는 폰의 기울기(가속도)로 가림 — 「자동 회전」을 꺼 두셔도 알아챔. 1초 넘게 같은 자세일 때만 바꾸고, 눕혀 두면 앞 방향 그대로.
//   3. 쓰는 곳: 무대 영상 녹화(녹화를 시작하거나 다시 연결할 때의 방향), 교육 녹화·인터넷 방송 화면(녹화·방송을 시작하기 전까지
//      화면이 방향을 따라 돌고, 시작하면 그 방향으로 고정 — 녹화 중 영상 크기가 바뀌어 끊기지 않게).
//   4. 기울기는 카메라를 쓰는 동안만 잼(전지를 아끼려고 1초에 다섯 번쯤).
package kr.or.ada.app.byod

import android.content.Context
import android.content.pm.ActivityInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import kotlin.math.abs

object ChwalyeongBanghyang {
    const val JADONG = "jadong"
    const val GARO = "garo"
    const val SERO = "sero"

    private fun pref(ctx: Context) = ctx.getSharedPreferences("byod", Context.MODE_PRIVATE)
    fun goreum(ctx: Context): String = pref(ctx).getString("chwalyeong_banghyang", JADONG) ?: JADONG
    fun goreumDugi(ctx: Context, g: String) { pref(ctx).edit().putString("chwalyeong_banghyang", g).apply(); allyeo() }
    fun goreumMal(g: String): String = when (g) { GARO -> "가로로 고정"; SERO -> "세로로 고정"; else -> "폰 자세 따라 저절로" }
    fun daeum(g: String): String = when (g) { JADONG -> GARO; GARO -> SERO; else -> JADONG }

    // 폰 자세 — 화면 회전과 같은 셈(0 세움, 90 위쪽이 왼편, 180 거꾸로, 270 위쪽이 오른편)
    @Volatile private var pon = 0
    @Volatile private var garo = 90
    private var hubo = -1
    private var huboSu = 0
    private var cheot = true
    private val main = Handler(Looper.getMainLooper())
    private val sseuneun = mutableSetOf<String>()          // main 에서만
    private val bomyeon = mutableMapOf<String, () -> Unit>() // main 에서만
    private var sm: SensorManager? = null

    /** 지금 찍을 방향(화면 회전 도수와 같은 셈) */
    fun jigeum(ctx: Context): Int = when (goreum(ctx)) {
        GARO -> garo
        SERO -> 0
        else -> if (pon == 180) 0 else pon
    }

    fun garoInga(ctx: Context): Boolean = jigeum(ctx) % 180 != 0

    private val deutgi = object : SensorEventListener {
        override fun onSensorChanged(e: SensorEvent) {
            val x = e.values[0].toDouble() / 9.81; val y = e.values[1].toDouble() / 9.81; val z = e.values[2].toDouble() / 9.81
            if (abs(z) > 0.8) { hubo = -1; huboSu = 0; return }   // 눕혀 둠 — 앞 방향 그대로
            val sae = when {
                abs(x) > abs(y) + 0.25 -> if (x > 0) 90 else 270
                abs(y) > abs(x) + 0.25 -> if (y > 0) 0 else 180
                else -> return
            }
            if (sae == hubo) huboSu++ else { hubo = sae; huboSu = 1 }
            if (huboSu < 5 && !cheot) return   // 1초(처음 한 번은 곧바로)
            cheot = false
            val bakkwim = sae != pon || (sae % 180 != 0 && sae != garo)
            pon = sae
            if (sae % 180 != 0) garo = sae
            if (bakkwim) allyeo()
        }
        override fun onAccuracyChanged(s: Sensor?, a: Int) {}
    }

    /** 카메라를 쓰기 시작할 때·끝낼 때(어느 줄기에서나) */
    fun kyeogi(ctx: Context, i: String) {
        val c = ctx.applicationContext
        main.post {
            sseuneun.add(i)
            if (sm == null) {
                val m = c.getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return@post
                val s = m.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return@post
                cheot = true; hubo = -1; huboSu = 0
                m.registerListener(deutgi, s, 200_000, main)
                sm = m
            }
        }
    }

    fun kkeugi(i: String) {
        main.post {
            sseuneun.remove(i)
            if (sseuneun.isEmpty()) { try { sm?.unregisterListener(deutgi) } catch (_: Exception) { }; sm = null }
        }
    }

    /** 방향이 바뀌면 부를 것(main) — 이름마다 하나 */
    fun bogi(i: String, f: (() -> Unit)?) { main.post { if (f == null) bomyeon.remove(i) else bomyeon[i] = f } }
    private fun allyeo() { main.post { for (f in bomyeon.values.toList()) try { f() } catch (_: Exception) { } } }

    /** 교육 녹화·인터넷 방송 화면이 허락할 방향(화면의 카메라는 화면 방향을 따름) */
    fun hwamyeonBanghyang(ctx: Context): Int = when (jigeum(ctx)) {
        90 -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        270 -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
        else -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
    }
}
