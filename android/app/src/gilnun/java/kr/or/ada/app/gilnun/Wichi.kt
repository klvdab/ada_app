// 안드로이드 길눈 — 위치 엔진(2.1.0, 빌드 261001-A3 — 몸 센서를 함께, 대표님 지시)
// 2.1.0 길눈 앱에서는 몸 센서(MomSensor)를 늘 켜 둠 — 폰 걸음 센서가 몇 초씩 몰아서 알려 주는 늦음을 몸 센서 걸음으로 메우고,
//   방향은 자이로 합성 방향으로(쇠붙이·건물 옆에서도 틀어지지 않음). 자봉 앱에서는 켜지 않음(자봉은 그리기 때만 따로 켬).
// 위성·방향(폰 방향 센서)·걸음(폰 걸음 센서)을 한 곳에서 받습니다. 화면들은 위성에 직접 붙지 않고 여기서만 받습니다.
// 점지도의 바탕은 걸음 — 위성이 6초 넘게 끊기거나 오차가 25미터를 넘으면 걸음 수 × 보폭 × 방향으로 자리를 이어 셈(아이폰과 같음).
// 화면이 꺼져도 이어 돌도록 WichiService(알림 칸의 길눈)가 붙들어 둡니다.
package kr.or.ada.app.gilnun

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

data class Jari(
    val lat: Double,
    val lon: Double,
    val ochae: Double,      // 미터
    val banghyang: Double,  // 북쪽 기준 도, 모르면 -1
    val sokdo: Double,      // 초속 미터
    val ttae: Long,
    val georeumChu: Boolean, // 위성이 흐려 걸음으로 이어 셈한 자리
    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 위성이 아니라 와이파이·기지국으로 짐작한 자리(땅속·지하철 안) —
     *  6호선 땅속에서 폰이 신내차량기지를 「오차 16미터」로 내놓아 하루 내내 엉뚱한 역에서 길을 찾던 일. 짐작 자리는 지금 자리로 단정하지 않음 */
    val jjimjak: Boolean = false,
    /** 2.73.0 위성 자리 모양새만 본 것(땅속 여부는 뺌) — 땅 위로 나왔는지·위성이 좋은지 가릴 때 씀 */
    val jjimjakWon: Boolean = false,
    /** 2.73.0 이용자가 「여기는 ○○역이야」로 알려 주신 자리 */
    val sonJari: Boolean = false,
    /** 2.78.0 (261026-A66) 폰이 빠르기로 재 준 진행 방향(도) — 없으면 -1. banghyang 은 느릴 때 나침반으로 채우므로 차 안 돌기 셈에는 이것만 씀 */
    val jinhaeng: Double = -1.0,
    /** 2.503.0 (261207 서울시의회 본관→의원회관, 이사장님 지시, 아이폰과 같음) banghyang 이 실제로 움직인 방향인가(거짓이면 폰 방향 센서) */
    val umjik: Boolean = false
)

object Wichi : SensorEventListener, LocationListener {
    private var ctx: Context? = null
    private var lm: LocationManager? = null
    private var sm: SensorManager? = null
    private val main = Handler(Looper.getMainLooper())
    private var dolgo = false

    var jigeum: Jari? = null
        private set
    var batunSu = 0
        private set
    private var majimakWiseong = 0L
    /** 2.9.0 마지막으로 위성이 잡힌 때(탈것 알아채기가 씀) */
    val majimakWiseongTtae: Long get() = majimakWiseong
    /** 폰 방향(북쪽 기준 도), 모르면 -1 */
    var nachimban = -1.0
        private set
    /** 앱이 켜진 뒤 센 걸음 */
    var georeumSu = 0
        private set
    /** 오늘 걸음 */
    var oneulGeoreum = 0
        private set
    private var georeumCheot = -1
    /** 2.1.0 몸 센서로 걸음 늦음 메우기 */
    var momBbareum = false
        private set
    private var manboNujeok = 0
    private var momManboTtae: Int? = null
    private var iegoGijun = 0
    /** 2.73.0 (261024-A61) 마지막으로 위성이 확실히 잡아 준 자리(앱을 껐다 켜도 남김) */
    var majimakMideum: Jari? = null
        private set
    /** 2.73.0 이용자가 알려 주신 자리의 때 — 20분 안에는 이와 동떨어진 짐작 자리를 버림 */
    private var sonJariTtae = 0L
    private var jjimjakJeon: Boolean? = null
    private val deutneun = ArrayList<(Jari) -> Unit>()

    fun deutgi(f: (Jari) -> Unit) { deutneun.add(f) }

    val heorakItda: Boolean
        get() = ctx?.let { ContextCompat.checkSelfPermission(it, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(it, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED } == true   // 2.25.0 「대략적 위치」만 고르셔도 받음
    val georeumHeorak: Boolean
        get() = Build.VERSION.SDK_INT < 29 || ctx?.let { ContextCompat.checkSelfPermission(it, Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED } == true

    fun sijak(c: Context) {
        ctx = c.applicationContext
        if (dolgo) { wiseongDolligi(); return }
        dolgo = true
        // 2.73.0 (261024-A61) 마지막으로 위성이 확실히 잡은 자리를 되살림
        try {
            val ud = c.applicationContext.getSharedPreferences("gilnun", Context.MODE_PRIVATE)
            if (ud.contains("gn.mideumLat")) {
                majimakMideum = Jari(java.lang.Double.longBitsToDouble(ud.getLong("gn.mideumLat", 0L)), java.lang.Double.longBitsToDouble(ud.getLong("gn.mideumLon", 0L)),
                    20.0, -1.0, 0.0, ud.getLong("gn.mideumTtae", 0L), false)
            }
        } catch (e: Exception) {}
        lm = c.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        sm = c.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        // 2.25.0 회전 벡터가 없는 기기(자이로 없는 탭)는 지자기 회전 벡터, 그것도 없으면 가속도+자력계로 방향을 잡음
        val rv = sm?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: sm?.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        if (rv != null) sm?.registerListener(this, rv, SensorManager.SENSOR_DELAY_UI)
        else {
            sm?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let { sm?.registerListener(this, it, SensorManager.SENSOR_DELAY_UI) }
            sm?.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)?.let { sm?.registerListener(this, it, SensorManager.SENSOR_DELAY_UI) }
        }
        Girok.namgi("bang_sensor", mapOf("t" to (rv?.type ?: -1)))
        georeumDolligi()
        if (c.packageName == "kr.or.ada.app") momKyeogi(c)
        wiseongDolligi()
        val r = object : Runnable { override fun run() { iegoSem(); main.postDelayed(this, 1000) } }
        iegoR = r
        main.postDelayed(r, 1000)
    }
    private var iegoR: Runnable? = null

    /** 자봉 2.33.0 (261025-A29, 이사장님 승인 2026-10-25 「그래」) 「프로그램 끝내기」 — 위성·방향·걸음 센서를 모두 놓음. 다시 sijak 하면 처음처럼 켬(길눈은 부르지 않음) */
    fun meomchugi() {
        if (!dolgo) return
        dolgo = false
        iegoR?.let { main.removeCallbacks(it) }; iegoR = null
        try { lm?.removeUpdates(this) } catch (e: Exception) {}
        try { sm?.unregisterListener(this) } catch (e: Exception) {}
        georeumDolgo = false
        Girok.namgi("wichi_meomchum", mapOf("kkeutnaegi" to true))
    }

    /** 2.504.0 (이사장님 승인 2026-12-09 20시 39분 「1」 폰 버벅거림 줄이기) 위성을 얼마나 자주 받을지 — 길 안내·점지도 따라 걷기·자봉(그리기 앱)이면 가장 자주 */
    @Volatile private var jeongmil = true
    private var jeongmilR: Runnable? = null
    /** 2.504.0 자봉 (이사장님 승인 2026-12-09 21시 「1」) 점지도 그리기 화면이 열려 있거나 그리는 길이 있을 때만 정밀 위치 */
    @Volatile var geurigiHwamyeon = false
        set(v) { if (field != v) { field = v; main.post { jeongmilBakkugi() } } }
    @Volatile var geurigiGil = false
        set(v) { if (field != v) { field = v; main.post { jeongmilBakkugi() } } }
    private fun jeongmilPilyo(): Boolean =
        (ctx?.packageName == "kr.or.ada.jabong" && (geurigiHwamyeon || geurigiGil)) || YeojeongEngine.jigeum != null || JeomEngine.gil != null ||
            (ctx?.packageName != "kr.or.ada.jabong" && ChaBureugi.chaGidarim)   // 2.514.0 부른 차를 기다리실 때도(아이폰과 같음)
    /** 10초마다 살펴 형편이 바뀌었으면 위성만 다시 엶(걸음 세기는 건드리지 않음) */
    @SuppressLint("MissingPermission")
    private fun jeongmilSalpim() {
        if (jeongmilR != null) return
        val r = object : Runnable {
            override fun run() {
                if (!dolgo) { jeongmilR = null; return }
                jeongmilBakkugi()
                main.postDelayed(this, 10_000)
            }
        }
        jeongmilR = r
        main.postDelayed(r, 10_000)
    }

    /** 형편이 바뀌었으면 위성만 다시 엶(걸음 세기는 건드리지 않음) */
    @SuppressLint("MissingPermission")
    private fun jeongmilBakkugi() {
        if (!dolgo) return
        val jm = jeongmilPilyo()
        if (jm == jeongmil) return
        jeongmil = jm
        val m = lm
        val jeonghwak = ctx?.let { ContextCompat.checkSelfPermission(it, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED } == true
        if (m != null && heorakItda) try {
            m.removeUpdates(this)
            if (jeonghwak && m.isProviderEnabled(LocationManager.GPS_PROVIDER))
                m.requestLocationUpdates(LocationManager.GPS_PROVIDER, if (jm) 1000L else 5000L, if (jm) 0f else 5f, this, Looper.getMainLooper())
            if (m.isProviderEnabled(LocationManager.NETWORK_PROVIDER))
                m.requestLocationUpdates(LocationManager.NETWORK_PROVIDER, 3000L, 0f, this, Looper.getMainLooper())
            Girok.namgi("wichi_jeongmil", mapOf("on" to jm))
        } catch (e: Exception) {}
    }

    /** 허락을 받은 뒤 다시 부르면 위성·걸음을 엶 */
    @SuppressLint("MissingPermission")
    fun wiseongDolligi() {
        val m = lm ?: return
        if (!heorakItda) return
        try {
            m.removeUpdates(this)
            val jeonghwak = ctx?.let { ContextCompat.checkSelfPermission(it, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED } == true
            // 2.504.0 (이사장님 승인 2026-12-09 20시 39분 「1」 폰 버벅거림 줄이기) 길 안내(여정)·점지도 따라 걷기·자봉 그리기 중에만 1초마다, 그 밖에는 5초·5미터마다(자리 듣기·속도 감지에 넉넉함)
            val jm = jeongmilPilyo()
            jeongmil = jm
            if (jeonghwak && m.isProviderEnabled(LocationManager.GPS_PROVIDER))
                m.requestLocationUpdates(LocationManager.GPS_PROVIDER, if (jm) 1000L else 5000L, if (jm) 0f else 5f, this, Looper.getMainLooper())
            jeongmilSalpim()
            if (m.isProviderEnabled(LocationManager.NETWORK_PROVIDER))
                m.requestLocationUpdates(LocationManager.NETWORK_PROVIDER, 3000L, 0f, this, Looper.getMainLooper())
            Girok.namgi("wichi_yeolgi", mapOf("gps" to m.isProviderEnabled(LocationManager.GPS_PROVIDER)))
        } catch (e: Exception) {
            // 2.71.0 (261021-A59, 이사장님 승인 2026-10-21, 아이폰 2.103.0과 같음) 까닭을 가려 적음 — 허락이 없어 막힌 것(heorak)과 그 밖(gita)
            Girok.namgi("wichi_oryu", mapOf("e" to (e.message ?: ""), "iyu" to (if (e is SecurityException) "heorak" else "gita")))
        }
        georeumDolligi()
    }

    /** 2.1.0 길눈 앱 — 몸 센서를 켜고 걸음마다 받음 */
    private fun momKyeogi(c: Context) {
        MomSensor.gilnunGeoreum = { momGeoreumNal() }
        if (!MomSensor.dollyeo) MomSensor.kyeogi(c)
        momBbareum = true
        Girok.namgi("momsensor", mapOf("on" to true))
    }

    /** 몸 센서가 한 걸음을 잡을 때마다 — 폰 걸음 센서 값 + 그 뒤 몸 센서가 센 걸음(뒤로 줄지 않게) */
    private fun momGeoreumNal() {
        if (!momBbareum || !MomSensor.dollyeo) return
        val ms = MomSensor.georeumSu
        if (momManboTtae == null) { momManboTtae = ms - 1; manboNujeok = georeumSu }
        val bbareun = manboNujeok + (ms - (momManboTtae ?: ms))
        if (bbareun > georeumSu) georeumSu = bbareun
    }

    /** 2.1.0 방향 — 몸 센서를 쓰는 동안은 자이로 합성 방향, 아니면 폰 방향 센서 */
    val hapBang: Double
        get() = if (momBbareum && MomSensor.dollyeo) (MomSensor.hapseong ?: nachimban) else nachimban

    private var georeumDolgo = false
    private fun georeumDolligi() {
        if (georeumDolgo || !georeumHeorak) return
        val s = sm?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: return
        georeumDolgo = sm?.registerListener(this, s, SensorManager.SENSOR_DELAY_UI) == true
    }

    // MARK: 위성

    override fun onLocationChanged(l: Location) {
        if (System.currentTimeMillis() - l.time > 10000) return
        batunSu += 1
        val now = System.currentTimeMillis()
        if (l.provider == LocationManager.NETWORK_PROVIDER && majimakWiseong > 0 && now - majimakWiseong < 6000) return
        // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 위성으로 잡은 자리인가 — 위성 자리는 GPS 가 높이와 함께 줌.
        //   와이파이·기지국(NETWORK)이거나 높이가 없거나 기압계로 땅속에 계신 것을 알면 짐작한 자리로 봄
        val ochae0 = if (l.hasAccuracy()) l.accuracy.toDouble() else 99.0
        //   jjimjakWon 은 자리 모양새만(땅속 여부를 넣으면 땅 위로 나와 위성이 잡혀도 「나왔다」를 알 수 없음)
        val jjimjakWon = !(l.provider == LocationManager.GPS_PROVIDER && l.hasAltitude() && l.hasAccuracy() && l.accuracy <= 65)
        val jjimjak = jjimjakWon || TalgeotGamji.jiha
        if (jjimjakJeon != jjimjak) {
            jjimjakJeon = jjimjak
            val va = if (Build.VERSION.SDK_INT >= 26 && l.hasVerticalAccuracy()) l.verticalAccuracyMeters.toInt() else -1
            Girok.namgi("wichi_jjimjak", mapOf("jj" to jjimjak, "va" to va, "sp" to (l.speed * 10).toInt(), "oc" to ochae0.toInt(),
                "jiha" to TalgeotGamji.jiha, "la" to l.latitude, "lo" to l.longitude))
        }
        if (heoJariKkadak(l) == null) JihacheolEngine.wichiMatchugi(l.latitude, l.longitude, if (l.hasAccuracy()) l.accuracy.toDouble() else -1.0)   // 2.516.7 역 맞추기
        val beorim = if (jjimjakWon) (jjimjakBeorimKkadak(l, now) ?: heoJariKkadak(l)) else null
        if (beorim != null) {
            Girok.namgi("wichi_beorim", mapOf("kkadak" to beorim, "oc" to ochae0.toInt(), "la" to l.latitude, "lo" to l.longitude))
            return
        }
        val heurim = !l.hasAccuracy() || l.accuracy > 25 || jjimjakWon
        if (!heurim) majimakWiseong = now
        if (!jjimjakWon && l.hasAccuracy() && l.accuracy <= 30) {
            sonJariTtae = 0L
            val m = Jari(l.latitude, l.longitude, l.accuracy.toDouble(), -1.0, 0.0, now, false)
            majimakMideum = m
            try {
                ctx?.getSharedPreferences("gilnun", Context.MODE_PRIVATE)?.edit()
                    ?.putLong("gn.mideumLat", java.lang.Double.doubleToRawLongBits(m.lat))
                    ?.putLong("gn.mideumLon", java.lang.Double.doubleToRawLongBits(m.lon))
                    ?.putLong("gn.mideumTtae", m.ttae)?.apply()
            } catch (e: Exception) {}
        }
        val j = jigeum
        if (heurim && j != null && j.georeumChu && now - j.ttae < 10000) return
        if (majimakWiseong == 0L) majimakWiseong = now
        // 2.503.0 (261207 서울시의회 본관→의원회관, 이사장님 지시) 걷는 중에는 실제로 움직인 방향을 씀.
        //   전에는 초속 1.5미터보다 빨라야 움직인 방향을 써서, 사람 걸음(초속 1미터쯤)에서는 늘 폰 방향 센서를 썼음 —
        //   폰을 쥔 방향이 몸 방향과 다르거나 꺾을 때·서 있을 때 100~200도 틀어져 반대쪽 시 방향을 말하던 일
        val ub = umjikBangSem(l, ochae0, now)
        val bang = if (ub >= 0) ub else hapBang
        iegoGijun = georeumSu
        naegi(Jari(l.latitude, l.longitude, ochae0, bang, l.speed.toDouble(), now, false, jjimjak = jjimjak, jjimjakWon = jjimjakWon,
            jinhaeng = if (l.hasBearing() && l.speed > 0f) l.bearing.toDouble() else -1.0, umjik = ub >= 0))
    }

    /** 2.503.0 최근 방향 센서 값들과 최근 자리들 */
    private val nachimbanDeul = ArrayDeque<Pair<Double, Long>>()
    private val umjikJariDeul = ArrayDeque<Triple<Double, Double, Long>>()

    /** 2.503.0 (261207) 실제로 움직인 방향(도) — 모르면 -1.
     *  ① 폰이 재 준 진행 방향: 초속 0.5미터 이상이고 방향 오차가 40도 안이면
     *  ② 그것이 없으면 최근 12초 안 자리들로: 10미터 넘게(위치 오차의 0.7배보다 멀리) 움직였으면 그 방향
     *  멈추셨으면(초속 0.3미터 아래) 모름 — 서 계실 때는 방향 센서 */
    private fun umjikBangSem(l: Location, ochae: Double, now: Long): Double {
        if (ochae <= 25) umjikJariDeul.addLast(Triple(l.latitude, l.longitude, now))
        while (umjikJariDeul.isNotEmpty() && now - umjikJariDeul.first().third > 12000) umjikJariDeul.removeFirst()
        if (l.hasSpeed() && l.speed < 0.3f) return -1.0
        if (l.hasBearing() && l.hasSpeed() && l.speed >= 0.5f) {
            val ba = if (Build.VERSION.SDK_INT >= 26 && l.hasBearingAccuracy()) l.bearingAccuracyDegrees.toDouble() else -1.0
            if (ba < 0 || ba <= 40) return l.bearing.toDouble()
        }
        val f = umjikJariDeul.firstOrNull() ?: return -1.0
        val d = geori(f.first, f.second, l.latitude, l.longitude)
        if (d >= maxOf(10.0, ochae * 0.7)) return Jeomjido.bangwi(f.first, f.second, l.latitude, l.longitude)
        return -1.0
    }

    /** 2.503.0 (261207) 방향 센서를 믿을 만한가 — 최근 6초 값이 45도 안에 모여 있으면 참(폰을 돌리거나 흔드시는 중이면 거짓) */
    val nachimbanMideum: Boolean
        get() {
            val now = System.currentTimeMillis()
            val deul = synchronized(nachimbanDeul) { nachimbanDeul.filter { now - it.second <= 6000 }.map { it.first } }
            if (nachimban < 0) return false
            val c = deul.lastOrNull() ?: return true
            for (v in deul) {
                var cha = Math.abs(v - c) % 360.0
                if (cha > 180) cha = 360 - cha
                if (cha > 45) return false
            }
            return true
        }

    /** 2.503.0 시 방향을 셀 때 쓸 「앞쪽」 — 걷는 중이면 움직인 방향, 서 계시면 방향 센서(흔들리면 -1: 시 방향을 말하지 않음) */
    fun apjjok(w: Jari): Double {
        if (w.banghyang >= 0 && w.umjik) return w.banghyang
        return if (nachimbanMideum) hapBang else -1.0
    }

    /** 2.73.0 (261024-A61) 짐작 자리를 버릴 까닭 — 알려 주신 자리(20분 안)나 위성이 확실히 잡은 자리(3시간 안)에서 사람이 갈 수 없는 거리로 건너뛰었으면 버림 */
    private fun jjimjakBeorimKkadak(l: Location, now: Long): String? {
        val j = jigeum
        // 알려 주신 자리(20분 안)는 짐작 자리로 덮지 않음 — 위성이 다시 확실히 잡을 때까지 그대로
        if (sonJariTtae > 0L && now - sonJariTtae < 1_200_000L && j != null && j.sonJari) {
            return "알려 주신 자리 지킴(${geori(j.lat, j.lon, l.latitude, l.longitude).toInt()}미터)"
        }
        val m = majimakMideum
        if (m != null && now - m.ttae < 3 * 3600 * 1000L) {
            val d = geori(m.lat, m.lon, l.latitude, l.longitude)
            if (d > 1500 + 25 * ((now - m.ttae) / 1000.0)) return "위성 자리에서 ${d.toInt()}미터 건너뜀"
        }
        return null
    }

    /** 2.73.0 (261024-A61) 땅속에서 폰이 엉뚱하게 내놓는 것으로 확인된 자리 — 6호선 열차 안에서 신내차량기지(열차들이 밤에 서 있는 곳)가 두 번 나옴.
     *  위성이 마지막으로 확실히 잡은 자리가 3킬로미터 넘게 떨어져 있으면 버림(정말 그 근처에 계시면 위성이 다시 잡아 줌, 아이폰 2.105.0과 같음) */
    /** 2.516.7 걸음일 수 없는 빠르기(시속 22킬로미터 넘게)로 가는 중인가 */
    val tagoGaneunJung: Boolean
        get() = jigeum?.let { !it.georeumChu && it.sokdo >= 6 && System.currentTimeMillis() - it.ttae < 20000 } ?: false
    private val heoJari: List<Triple<String, Double, Double>> = listOf(Triple("6호선 신내차량기지", 37.6128, 127.1034))
    private fun heoJariKkadak(l: Location): String? {
        for (h in heoJari) {
            if (geori(h.second, h.third, l.latitude, l.longitude) >= 400) continue
            val m = majimakMideum ?: return "${h.first} 자리(위성 자리 없음)"
            if (geori(m.lat, m.lon, h.second, h.third) > 3000) return "${h.first} 자리"
        }
        return null
    }

    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24) 「여기는 ○○역이야」 — 이용자가 알려 주신 자리를 지금 자리로(위성이 다시 확실히 잡을 때까지) */
    fun sonJariNoki(lat: Double, lon: Double) {
        val now = System.currentTimeMillis()
        sonJariTtae = now
        iegoGijun = georeumSu
        naegi(Jari(lat, lon, 50.0, hapBang, 0.0, now, false, jjimjak = false, sonJari = true))
    }

    /** 2.73.0 지금 자리를 믿을 만한가 — 위성이 1분 안에 확실히 잡았거나, 알려 주신 자리이거나, 그 둘에서 걸음으로 이어 셈한 자리 */
    val jigeumMideum: Boolean
        get() {
            val j = jigeum ?: return false
            if (j.jjimjak) return false
            if (j.sonJari) return true
            return majimakWiseong > 0 && System.currentTimeMillis() - majimakWiseong < 60_000
        }

    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}
    @Deprecated("옛 안드로이드")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

    private fun naegi(j: Jari) {
        jigeum = j
        for (f in deutneun) f(j)
        TalgeotGamji.sokdoBoda(j)   // 2.514.0
    }

    // MARK: 방향·걸음

    private val rot = FloatArray(9)
    private val rot2 = FloatArray(9)
    private val ori = FloatArray(3)
    private var jungryeok: FloatArray? = null
    private var jagi: FloatArray? = null
    private var pyeongak = -8.5          // 자북과 진북의 차이(서울 약 -8.5도), 위치를 받으면 셈
    private var pyeongakTtae = 0L

    /** 2.25.0 회전 행렬 → 진북 기준 방향. 폰을 세워 드시면(가슴 앞·주머니) 뒷면 카메라 쪽을 앞으로 셈 */
    private fun bangNaegi() {
        SensorManager.getOrientation(rot, ori)
        if (Math.abs(Math.toDegrees(ori[1].toDouble())) > 45) {
            SensorManager.remapCoordinateSystem(rot, SensorManager.AXIS_X, SensorManager.AXIS_Z, rot2)
            SensorManager.getOrientation(rot2, ori)
        }
        val now = System.currentTimeMillis()
        val j = jigeum
        if (j != null && now - pyeongakTtae > 600000) {
            pyeongak = android.hardware.GeomagneticField(j.lat.toFloat(), j.lon.toFloat(), 0f, now).declination.toDouble()
            pyeongakTtae = now
        }
        var d = Math.toDegrees(ori[0].toDouble()) + pyeongak
        d = ((d % 360.0) + 360.0) % 360.0
        nachimban = d
        synchronized(nachimbanDeul) {
            nachimbanDeul.addLast(Pair(d, now))
            while (nachimbanDeul.isNotEmpty() && now - nachimbanDeul.first().second > 6000) nachimbanDeul.removeFirst()
        }
        MomSensor.nachimbanNeogi(d)   // 2.1.0 자이로 합성 방향이 나침반 쪽으로 천천히 맞춰지게
    }

    override fun onSensorChanged(e: SensorEvent) {
        when (e.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR, Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR -> {
                SensorManager.getRotationMatrixFromVector(rot, e.values)
                bangNaegi()
            }
            Sensor.TYPE_ACCELEROMETER -> jungryeok = e.values.clone()
            Sensor.TYPE_MAGNETIC_FIELD -> {
                val m = e.values.clone()
                jagi = m
                val g = jungryeok ?: return
                if (SensorManager.getRotationMatrix(rot, null, g, m)) bangNaegi()
            }
            Sensor.TYPE_STEP_COUNTER -> {
                val n = e.values[0].toInt()   // 폰을 켠 뒤 센 걸음
                if (georeumCheot < 0) georeumCheot = n
                val m = n - georeumCheot
                manboNujeok = m
                momManboTtae = if (momBbareum && MomSensor.dollyeo) MomSensor.georeumSu else null
                if (!momBbareum || m > georeumSu) georeumSu = m
                val nal = SimpleDateFormat("yyyyMMdd", Locale.KOREA).format(Date())
                var g = Seoljeong.georeumGijun(nal)
                if (g < 0 || g > n) { g = n; Seoljeong.georeumGijunNoki(nal, n) }
                oneulGeoreum = n - g
            }
        }
    }

    override fun onAccuracyChanged(s: Sensor?, a: Int) {}

    /** 시험 전용 가지(sihum-jeonsu)만 — 흉내 폰 걸음·나침반. 나가는 판에는 넣지 않음 */
    fun sihumNeoki(g: Int, n: Double) { georeumSu += g; nachimban = n }

    /** 1초마다 — 위성이 끊기거나 흐리면 걸음으로 자리를 이어 셈 */
    private fun iegoSem() {
        val j = jigeum ?: return
        val now = System.currentTimeMillis()
        val kkeunkim = majimakWiseong == 0L || now - majimakWiseong > 6000
        if (!kkeunkim && j.ochae <= 25) return
        val sae = georeumSu - iegoGijun
        val bang = hapBang
        if (sae <= 0 || bang < 0) return
        val geori = sae * Seoljeong.bopok
        val (la, lo) = olgida(j.lat, j.lon, geori, bang)
        iegoGijun = georeumSu
        naegi(Jari(la, lo, j.ochae + geori * 0.1, bang, geori, now, true, jjimjak = j.jjimjak, jjimjakWon = j.jjimjakWon, sonJari = j.sonJari))
    }

    // MARK: 셈

    fun geori(a1: Double, o1: Double, a2: Double, o2: Double): Double {
        val r = 6371000.0
        val p = Math.PI / 180
        val dla = (a2 - a1) * p
        val dlo = (o2 - o1) * p
        val x = sin(dla / 2) * sin(dla / 2) + cos(a1 * p) * cos(a2 * p) * sin(dlo / 2) * sin(dlo / 2)
        return 2 * r * atan2(sqrt(x), sqrt(1 - x))
    }

    fun olgida(la: Double, lo: Double, m: Double, deg: Double): Pair<Double, Double> {
        val p = Math.PI / 180
        val dla = m * cos(deg * p) / 111320.0
        val dlo = m * sin(deg * p) / (111320.0 * cos(la * p))
        return Pair(la + dla, lo + dlo)
    }

    /** 북쪽 기준 도를 말로 */
    fun bangwiMal(d: Double): String {
        // 2.25.0 이사장님 원칙 — 동서남북으로 말하지 않음(시계 방향만). 남은 부름 자리는 도로만 말함
        if (d < 0) return "방향을 아직 모릅니다"
        return "${d.toInt()}도"
    }
}

/** 화면이 꺼져도 위치를 붙들어 두는 알림 칸의 길눈 */
class WichiService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // 2.110.0 (261129-A100, 이사장님 지시 2026-11-29 「지금 당장 고쳐야지」) 안드로이드 15부터는 폰을 켤 때·시스템이 뒤에서 다시 살릴 때
        //   위치 포그라운드 서비스를 켜지 못하게 막아 앱이 꺼짐(구글 플레이 확인 필요 문제) — 길눈 화면이 부른 때(apeseo)만 켬. 아이폰과 같게: 길눈을 연 뒤에만 시작
        if (intent?.getBooleanExtra("apeseo", false) != true) {
            Girok.namgi("wichi_service", mapOf("ok" to false, "an_ap" to true))
            stopSelf()
            return START_NOT_STICKY
        }
        Seoljeong.sijak(this)   // 앱 없이 다시 살아난 때를 위해(보폭·설정)
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(NotificationChannel("gilnun", "길눈 안내", NotificationManager.IMPORTANCE_LOW))
        }
        val yeolgi = PendingIntent.getActivity(
            this, 0, Intent(this, GilnunActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "gilnun") else Notification.Builder(this)
        val n = b.setContentTitle("길눈")
            .setContentText("화면이 꺼져도 길눈이 위치를 이어 봅니다")
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentIntent(yeolgi)
            .setOngoing(true)
            .build()
        try {
            // 2.27.0 「화면이 꺼져도 하이 길눈 듣기」를 켜셨으면 마이크 쓰임도 함께(안드로이드 11 이상, 앱이 앞에 있을 때만 받아 줌 — 못 받으면 위치만)
            val maik = Build.VERSION.SDK_INT >= 30 && Seoljeong.hiGilnun && Seoljeong.hiJamgeum &&
                androidx.core.content.ContextCompat.checkSelfPermission(this, android.Manifest.permission.RECORD_AUDIO) == android.content.pm.PackageManager.PERMISSION_GRANTED
            var maikOk = false
            if (maik && Build.VERSION.SDK_INT >= 30) {
                try {
                    startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
                    maikOk = true
                } catch (e: Exception) {
                    Girok.namgi("wichi_service_maik", mapOf("ok" to false, "e" to (e.message ?: "")))
                }
            }
            if (!maikOk) {
                if (Build.VERSION.SDK_INT >= 29) startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
                else startForeground(1, n)
            }
            maikJabeum = maikOk
            Girok.namgi("wichi_service", mapOf("ok" to true))
        } catch (e: Exception) {
            Girok.namgi("wichi_service", mapOf("ok" to false, "e" to (e.message ?: "")))
            stopSelf()
            return START_NOT_STICKY
        }
        Wichi.sijak(this)
        main.removeCallbacks(kkaeoSalpim)
        main.postDelayed(kkaeoSalpim, 3000)
        return START_NOT_STICKY   // 2.110.0 뒤에서 저절로 다시 살리지 않음(안드로이드 14부터 뒤에서는 위치를 못 받고 15부터는 꺼짐)
    }

    // 2.25.0 (전체 점검) 화면이 꺼져도 계산이 멈추지 않게 — 길 안내·점지도 걷기·되짚기·말로 그린 길 동안만 폰을 깨워 둠(땅속·실내는 위성이 없어 폰이 잠들면 역 알림·걸음 셈이 멈췄음)
    private val main = android.os.Handler(Looper.getMainLooper())
    private var kkaeum: android.os.PowerManager.WakeLock? = null
    private val kkaeoSalpim = object : Runnable {
        override fun run() {
            val pilyo = try {
                JeomEngine.georeoJung || YeojeongEngine.jigeum != null || DoeEngine.sangtae != DoeEngine.Sangtae.SWIM || MalgilEngine.geotneun ||
                    GichoSiheomEngine.doneunJung   // 2.27.0 기초 시험 30분 동안
            } catch (e: Exception) { false }
            try {
                if (pilyo && kkaeum?.isHeld != true) {
                    val pm = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
                    val w = pm.newWakeLock(android.os.PowerManager.PARTIAL_WAKE_LOCK, "gilnun:annae")
                    w.setReferenceCounted(false)
                    w.acquire(3 * 60 * 60 * 1000L)   // 길어도 세 시간이면 스스로 놓음
                    kkaeum = w
                    Girok.namgi("kkaeum", mapOf("on" to true))
                } else if (!pilyo && kkaeum?.isHeld == true) {
                    kkaeum?.release()
                    kkaeum = null
                    Girok.namgi("kkaeum", mapOf("on" to false))
                }
            } catch (e: Exception) {}
            main.postDelayed(this, 15000)
        }
    }

    override fun onDestroy() {
        main.removeCallbacks(kkaeoSalpim)
        try { if (kkaeum?.isHeld == true) kkaeum?.release() } catch (e: Exception) {}
        kkaeum = null
        super.onDestroy()
    }

    companion object {
        /** 2.27.0 알림 칸 길눈이 마이크 쓰임까지 받았는가(화면이 꺼져도 하이 길눈 듣기) */
        @Volatile var maikJabeum = false
        fun kyeogi(c: Context) {
            if (!Wichi.heorakItda) return
            // 2.110.0 길눈 화면(Activity)이 앞에서 부를 때만 — 알람·폰 켜기 같은 뒤쪽 길에서는 켜지 않음
            if (c !is android.app.Activity) { Girok.namgi("wichi_service", mapOf("ok" to false, "kyeogi" to "an_ap")); return }
            try {
                val i = Intent(c, WichiService::class.java).putExtra("apeseo", true)
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            } catch (e: Exception) {
                Girok.namgi("wichi_service", mapOf("ok" to false, "kyeogi" to (e.message ?: "")))
            }
        }
    }
}

/** 2.34.0 / 자봉 2.18.0 (261010, 이사장님 승인 2026-10-10 — 이다현 님 신고) 걸음 세기를 시작한 뒤 15초 동안 헛걸음 빼기.
 *  폰 걸음 센서는 걸음을 모았다가 한꺼번에 보내므로, 시작 전에 걸은 걸음이 시작 직후에 몰려 들어와 수십 걸음이 얹힐 수 있음.
 *  사람은 1초에 2.5걸음 넘게 걷지 못하므로, 시작한 뒤 지난 초 × 2.5 + 6걸음을 넘게 늘었으면 넘은 만큼을 기준에 더해 뺌 */
class GeoreumGijun {
    var gijun = Wichi.georeumSu; private set
    private val sijak = System.currentTimeMillis()
    /** 시작한 뒤 뺀 헛걸음 — 기록용 */
    var ppaen = 0; private set
    fun geomsa(): Int {
        val cho = (System.currentTimeMillis() - sijak) / 1000.0
        if (cho > 15) return 0
        val neureum = Wichi.georeumSu - gijun
        val hando = (cho * 2.5 + 6).toInt()
        if (neureum > hando) {
            val neom = neureum - hando
            gijun += neom; ppaen += neom
            Girok.namgi("heotgeoreum", mapOf("neom" to neom, "cho" to cho.toInt()))
            return neom
        }
        return 0
    }
    /** 기준을 옮김(자봉 그리기 — 몸 센서와 견준 헛걸음) */
    fun deohagi(n: Int) { gijun += n; ppaen += n }
    /** 15초 동안 1초마다 스스로 살핌(보폭 재기·걸음 오차 재기처럼 따로 1초 셈이 없는 곳) */
    private val hm = android.os.Handler(android.os.Looper.getMainLooper())
    private var dolgo = false
    private val r = object : Runnable {
        override fun run() {
            if (!dolgo) return
            geomsa()
            if (System.currentTimeMillis() - sijak <= 15000) hm.postDelayed(this, 1000) else dolgo = false
        }
    }
    fun seuseuro(): GeoreumGijun { dolgo = true; hm.postDelayed(r, 1000); return this }
    fun meomchum() { dolgo = false; hm.removeCallbacks(r) }
    /** 끝낼 때 — 마지막으로 살피고 시작 뒤 걸음을 돌려줌 */
    fun georeum(): Int { geomsa(); meomchum(); return maxOf(0, Wichi.georeumSu - gijun) }
}
