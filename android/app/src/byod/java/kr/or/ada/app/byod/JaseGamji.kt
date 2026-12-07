package kr.or.ada.app.byod

// 1.22.0 (261207-B39, 새방클, 대표님 승인 261207 「1」) 촬영 방향 — 폰을 가로로 들면 가로로, 세로로 들면 세로로
// 대표님 말씀: 지금은 세로로만 촬영되어 바꾸려면 또 손을 대야 함 — 폰 자세에 따라 저절로 바뀌는 것도, 가로·세로를 골라 정하는 것도 좋음.
//   1. 폰 자세는 가속도 감지기로 봄 — 「자동 회전」이 꺼져 있어도 폰을 든 자세만 봄.
//   2. 자세가 바뀌어도 3초쯤 그대로 있어야 바꿈(받는 쪽 화면이 출렁이지 않게). 폰을 눕혀 놓으면 앞의 자세 그대로.
//   3. 설정(더 보기 「촬영 방향」): 자동(기본)·가로 고정·세로 고정.
//   4. 앱 안 웹 화면(교육 녹화·인터넷 방송)에는 window.__lvdJase(하늘 쪽이 폰 윗변에서 시계 방향으로 몇 도)와 window.__lvdBhSeol 로 알려 줌.

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import kotlin.math.atan2
import kotlin.math.roundToInt
import kotlin.math.sqrt

object JaseGamji : SensorEventListener {
    private const val KI = "bhSeol"   // auto·garo·sero

    fun seol(ctx: Context): String {
        val v = ctx.getSharedPreferences("byod", Context.MODE_PRIVATE).getString(KI, "auto") ?: "auto"
        return if (v == "garo" || v == "sero") v else "auto"
    }
    fun seolDugi(ctx: Context, v: String) { ctx.getSharedPreferences("byod", Context.MODE_PRIVATE).edit().putString(KI, v).apply() }
    fun seolMal(s: String): String = when (s) { "garo" -> "가로 고정"; "sero" -> "세로 고정"; else -> "자동(폰 자세 따라)" }
    fun daeumSeol(s: String): String = when (s) { "auto" -> "garo"; "garo" -> "sero"; else -> "auto" }

    @Volatile private var gak0 = 0          // 정해진 자세: 0·90·180·270
    @Volatile var algo = false; private set // 감지기 값을 한 번이라도 받았나
    private var hubo = -1
    private var huboTtae = 0L
    private var sseuneun = 0
    private var sm: SensorManager? = null

    /** 지금 자세(도) — 하늘 쪽이 폰 윗변에서 시계 방향 */
    val gak: Int get() = gak0

    /** 카메라를 쓰는 곳마다 켜고, 끝나면 kkeugi */
    @Synchronized fun kyeogi(ctx: Context) {
        sseuneun += 1
        if (sseuneun != 1) return
        val m = ctx.applicationContext.getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        val s = m.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
        sm = m
        m.registerListener(this, s, SensorManager.SENSOR_DELAY_UI)
    }
    @Synchronized fun kkeugi() {
        if (sseuneun > 0) sseuneun -= 1
        if (sseuneun == 0) { try { sm?.unregisterListener(this) } catch (_: Exception) { }; sm = null }
    }

    override fun onSensorChanged(e: SensorEvent) {
        val x = e.values[0]; val y = e.values[1]
        if (sqrt(x * x + y * y) < 5f) return   // 눕혀 놓음
        // 가속도 감지기는 하늘 쪽을 가리킴(세로로 바로 들면 y 가 +9.8)
        val a = Math.toDegrees(atan2(x.toDouble(), y.toDouble()))
        val n = (((a / 90).roundToInt() * 90) % 360 + 360) % 360
        synchronized(this) {
            if (!algo) { algo = true; gak0 = n; hubo = -1; return }
            if (n == gak0) { hubo = -1; return }
            val jigeum = System.currentTimeMillis()
            if (n != hubo) { hubo = n; huboTtae = jigeum; return }
            if (jigeum - huboTtae >= 3000) { gak0 = n; hubo = -1 }
        }
    }
    override fun onAccuracyChanged(s: Sensor?, a: Int) {}

    /** 뒤 카메라 영상 기록기 회전(setOrientationHint) — 감지기 방향과 폰 자세로 */
    fun hoejeon(gamji: Int): Int = ((gamji - gak0) % 360 + 360) % 360

    /** 설정까지 따진 나가는 영상 모양 — true 면 가로 */
    fun garoInga(ctx: Context): Boolean = when (seol(ctx)) { "garo" -> true; "sero" -> false; else -> gak0 % 180 != 0 }

    /** 웹 화면에 줄 말 */
    fun jsMal(ctx: Context): String = "window.__lvdJase=$gak0;window.__lvdBhSeol='${seol(ctx)}';"
}
