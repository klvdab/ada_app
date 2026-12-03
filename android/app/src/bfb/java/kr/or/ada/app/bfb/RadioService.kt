// LVD 방송 안드로이드 — 라디오를 앱의 소리 장치로 직접 틀기 (2.15.0, 빌드 261202-L25, 새방클, 이사장님 승인 2026-12-02 「1」)
// 까닭: 라디오를 웹 화면에서 틀면 화면이 꺼지거나 앱이 뒤로 가면 끊김. 길눈처럼 앱의 재생기(미디어3 ExoPlayer)로 틀면 화면을 꺼도 계속 나옴.
// ① 라디오 고르는 화면(chae.html)은 그대로. 그 화면이 앱 안이면 「틀기·멈춤」만 앱에 넘김(LvdRadio.bonaegi)
// ② 방송사 주소는 길눈과 같은 길 — 나스 jeom/radio.php 가 url 을 주면 그대로, 아니면 방송사 창구(kbs·mbc·sbs)에 폰이 직접 물음
// ③ 끊기면 3초 뒤 새 주소를 받아 다시 틂, 세 번째부터 「다시 연결합니다」를 한 번 알림
// ④ 라디오를 듣는 동안 10초마다 현장영상해설(인터넷 방송·행사장 BYOD 방송)이 열렸는지 봄 — 열리면 라디오를 끄고 해설로 바꿈
// ⑤ 해설이 끝나 20초 넘게 아무 방송이 없으면 듣던 라디오로 돌아감(더 보기에서 끌 수 있음)
// 2.15.1 (261203-L26, 새방클, 이사장님 승인 261203 「그래」) 이사장님 시험 뒤 고침 —
//   ⑥ TV방송(웹 화면)을 보다 해설로 바뀐 때도 해설이 끝나면 그 TV 채널 화면으로 돌아감(akkaJong = "tv")
//   ⑦ 5초마다 살피고, 끝 판단은 마지막 자료 10초, 15초 기다려 돌아감 — 바뀌기·돌아가기 30초 안
//   ⑧ 톡백으로 화면을 만지면 라디오를 10퍼센트로, 6초 동안 만지지 않으면 되돌림
//   ⑨ 틀기·멈춤·바꾸기·돌아가기를 이용 기록에 남김
package kr.or.ada.app.bfb

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

object AppRadio {
    @Volatile var jigeumId = ""
    @Volatile var jigeumIreum = ""
    @Volatile var akkaId = ""
    @Volatile var akkaIreum = ""
    @Volatile var akkaJong = "radio"   // 2.15.1 radio 또는 tv
    /** 2.15.1 해설이 끝나 TV로 돌아갈 때 — 첫 화면이 앞에 있으면 그 화면이 받아 TV 채널 화면을 엶, 없으면 기억해 두었다가 앱을 열 때 */
    @Volatile var tvDoragal: ((String, String) -> Unit)? = null
    @Volatile var tvDoragalId = ""
    @Volatile var tvDoragalNm = ""
    fun girok(il: String, id: String, nm: String) { try { Girok.namgi("radio", mapOf("il" to il, "id" to id, "ireum" to nm)) } catch (_: Exception) { } }
    val gwanchal = mutableListOf<() -> Unit>()
    fun allyeo() { for (f in gwanchal.toList()) try { f() } catch (_: Exception) { } }
    fun doragagi(c: Context) = c.getSharedPreferences("lvd_bangsong", Context.MODE_PRIVATE).getBoolean("radio_doragagi", true)
    fun doragagiBakkugi(c: Context, v: Boolean) { c.getSharedPreferences("lvd_bangsong", Context.MODE_PRIVATE).edit().putBoolean("radio_doragagi", v).apply() }

    fun teulgi(c: Context, id: String, ireum: String) {
        if (id.isEmpty()) return
        if (Deut.kyeojim) { Deut.sonMeomchum = true; DeutService.kkeugi(c) }   // 해설 듣기 중이면 멈추고 라디오로
        akkaId = ""; akkaIreum = ""; akkaJong = "radio"
        girok("teulgi", id, ireum)
        val i = Intent(c, RadioService::class.java).putExtra("id", id).putExtra("ireum", ireum)
        if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
    }

    /** 손으로 멈춤 — 돌아갈 곳도 지움 */
    fun meomchum(c: Context) {
        if (jigeumId.isNotEmpty() || akkaId.isNotEmpty()) girok("meomchum", jigeumId, jigeumIreum)
        akkaId = ""; akkaIreum = ""; akkaJong = "radio"
        jigeumId = ""; jigeumIreum = ""
        c.stopService(Intent(c, RadioService::class.java))
        allyeo()
    }

    /** 2.15.1 TV방송(웹 화면)을 보다가 해설로 바뀐 때 — 듣던 채널을 기억하고 지켜보기만 함(해설이 끝나면 돌아감) */
    fun haeseolRoBakkwim(c: Context, id: String, ireum: String, jong: String) {
        if (id.isEmpty()) return
        jigeumId = ""; jigeumIreum = ""
        akkaId = id; akkaIreum = ireum; akkaJong = if (jong == "tv") "tv" else "radio"
        girok("haeseol_ro", id, ireum + "(" + akkaJong + ")")
        val i = Intent(c, RadioService::class.java).putExtra("salpim", true)
        if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
    }
}

class RadioService : Service() {
    companion object {
        private const val CHANNEL = "lvd_radio"
        private const val BEONHO = 22
    }

    private val h = Handler(Looper.getMainLooper())
    private var exo: ExoPlayer? = null
    private var dasiSu = 0
    private var bon = 0
    @Volatile private var dolgo = false
    private var salpimIl: Thread? = null
    private var eopseumTtae = 0L
    private var haeseolTtae = 0L   // 해설로 바꾼 때

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        tongjiCheot()
        val id = intent?.getStringExtra("id") ?: ""
        val nm = intent?.getStringExtra("ireum") ?: ""
        if (id.isNotEmpty()) {
            AppRadio.jigeumId = id; AppRadio.jigeumIreum = nm
            dasiSu = 0
            AppRadio.allyeo()
            tongjiGochigi()
            jusoBatgoTeulgi(id)
        }
        if (intent?.getBooleanExtra("salpim", false) == true) { eopseumTtae = 0L; haeseolTtae = System.currentTimeMillis(); try { exo?.stop() } catch (_: Exception) { }; tongjiGochigi() }   // 2.15.1 TV에서 해설로 — 지켜보기만
        if (!dolgo) {
            dolgo = true
            salpimIl = Thread({ salpigiDolligi() }, "lvd-radio-salpim").also { it.start() }
            h.post(manjimIl)   // 2.15.1
        }
        return START_NOT_STICKY
    }

    // 2.15.1 톡백으로 화면을 만지면 라디오를 10퍼센트로(Deut.manjimTtae 를 첫 화면·라디오 화면이 적음)
    private val manjimIl: Runnable = object : Runnable {
        override fun run() {
            if (!dolgo) return
            if (bakkuneunJung == 0) try { exo?.volume = Deut.manjimGyesu() } catch (_: Exception) { }
            h.postDelayed(this, 400L)
        }
    }
    private var bakkuneunJung = 0

    override fun onDestroy() {
        dolgo = false
        h.removeCallbacks(manjimIl)
        salpimIl?.interrupt()
        bon++
        try { exo?.release() } catch (_: Exception) { }
        exo = null
        if (AppRadio.akkaId.isEmpty()) { AppRadio.jigeumId = ""; AppRadio.jigeumIreum = "" }
        AppRadio.allyeo()
        super.onDestroy()
    }

    private fun mal(t: String) { h.post { Deut.mal?.invoke(t) } }

    // ───── 틀기 ─────
    private fun jusoBatgoTeulgi(id: String) {
        val b = ++bon
        Thread {
            val u = jusoBatgi(id)
            h.post {
                if (b != bon || AppRadio.jigeumId != id) return@post
                if (u == null) { mal(AppRadio.jigeumIreum + "을(를) 열지 못했습니다. 잠시 뒤 다시 눌러 보십시오."); return@post }
                teulgiURL(u)
            }
        }.start()
    }

    private fun teulgiURL(u: String) {
        val p = exo ?: ExoPlayer.Builder(this).build().also { e ->
            e.setAudioAttributes(AudioAttributes.Builder().setUsage(C.USAGE_MEDIA).setContentType(C.AUDIO_CONTENT_TYPE_SPEECH).build(), true)
            e.setWakeMode(C.WAKE_MODE_NETWORK)
            e.addListener(object : Player.Listener {
                override fun onPlayerError(error: PlaybackException) { kkeunkim() }
            })
            exo = e
        }
        p.volume = Deut.manjimGyesu()
        p.setMediaItem(MediaItem.fromUri(u))
        p.prepare()
        p.playWhenReady = true
    }

    private fun kkeunkim() {
        val id = AppRadio.jigeumId
        if (id.isEmpty()) return
        dasiSu++
        if (dasiSu == 3) mal(AppRadio.jigeumIreum + " 연결이 끊겨 다시 연결합니다.")
        AppRadio.girok("kkeunkim", id, AppRadio.jigeumIreum)
        val b = bon
        h.postDelayed({
            if (b == bon && AppRadio.jigeumId == id) jusoBatgoTeulgi(id)
            h.postDelayed({ if (AppRadio.jigeumId == id && exo?.isPlaying == true) dasiSu = 0 }, 20_000L)
        }, 3000L)
    }

    // ───── 주소 받기 — 길눈과 같은 길 ─────
    private fun gajyeoogi(u: String): Pair<Int, String>? = try {
        val k = URL(u).openConnection() as HttpURLConnection
        k.connectTimeout = 8000; k.readTimeout = 12000; k.useCaches = false
        k.setRequestProperty("User-Agent", "Mozilla/5.0 (Android) LVDbangsong")
        val c = k.responseCode
        val t = if (c == 200) k.inputStream.bufferedReader().readText() else ""
        k.disconnect()
        Pair(c, t)
    } catch (_: Exception) { null }

    private fun jusoBatgi(id: String): String? {
        val r = gajyeoogi("https://lvd.ada.or.kr/jeom/radio.php?a=url&id=" + URLEncoder.encode(id, "UTF-8") + "&_=" + System.currentTimeMillis()) ?: return null
        val j = try { JSONObject(r.second) } catch (_: Exception) { return null }
        val url = j.optString("url", "")
        if (url.isNotEmpty()) return url
        val cu = j.optString("changUrl", ""); val ch = j.optString("chang", "")
        if (cu.isEmpty()) return null
        val d = gajyeoogi(cu) ?: return null
        if (d.first != 200) return null
        if (ch == "kbs") return try {
            val a = JSONObject(d.second).optJSONArray("channel_item") ?: return null
            var su = ""
            for (i in 0 until a.length()) { val o = a.optJSONObject(i) ?: continue; if (o.optString("media_type") == "radio") { su = o.optString("service_url"); break } }
            if (su.isEmpty() && a.length() > 0) su = a.optJSONObject(0)?.optString("service_url") ?: ""
            su.ifEmpty { null }
        } catch (_: Exception) { null }
        return Regex("https?://[^\\s\"]+").find(d.second)?.value
    }

    // ───── 해설이 열리면 바꾸고, 끝나면 돌아가기 ─────
    private fun inteonetInna(maji: Int = 30): Boolean {
        val r = gajyeoogi(Deut.JUNGYE + "/moklok") ?: return false
        val a = try { JSONObject(r.second).optJSONArray("rows") } catch (_: Exception) { null } ?: return false
        for (i in 0 until a.length()) {
            val o = a.optJSONObject(i) ?: continue
            if ((o.optString("jong") == "live" || o.optString("jong") == "bangsong") && o.optString("sid").isNotEmpty() && o.optInt("maji", 0) <= maji) return true
        }
        return false
    }

    private fun haeseolInna(maji: Int): Boolean {
        if (inteonetInna(maji)) return true
        if (Hyeonjang.salpigi(applicationContext) == null) return false
        val t = Hyeonjang.mutgi(applicationContext, "/status", 2000) ?: return false
        return try { JSONObject(t).optBoolean("keu", false) } catch (_: Exception) { false }
    }

    private fun salpigiDolligi() {
        while (dolgo) {
            try { Thread.sleep(5_000L) } catch (_: InterruptedException) { break }   // 2.15.1 10초 → 5초
            if (!dolgo) break
            val inna = try { haeseolInna(if (AppRadio.jigeumId.isEmpty()) 10 else 30) } catch (_: Exception) { false }
            h.post { salpigi(inna) }
        }
    }

    private fun salpigi(inna: Boolean) {
        if (AppRadio.jigeumId.isNotEmpty()) {
            if (!inna) return
            // 라디오 → 해설
            AppRadio.akkaId = AppRadio.jigeumId; AppRadio.akkaIreum = AppRadio.jigeumIreum; AppRadio.akkaJong = "radio"
            AppRadio.girok("haeseol_ro", AppRadio.jigeumId, AppRadio.jigeumIreum)
            bon++
            bakkuneunJung = 1
            try { exo?.volume = 0.3f } catch (_: Exception) { }
            h.postDelayed({
                try { exo?.stop() } catch (_: Exception) { }
                bakkuneunJung = 0
                AppRadio.jigeumId = ""; AppRadio.jigeumIreum = ""
                AppRadio.allyeo()
                mal("현장영상해설 방송이 열렸습니다. 해설 방송으로 바꿉니다.")
                Deut.sonMeomchum = false
                Deut.jeoljeoloSijak = false
                haeseolTtae = System.currentTimeMillis()
                DeutService.kyeogi(this)
                tongjiGochigi()
            }, 600L)
            eopseumTtae = 0L
            return
        }
        if (AppRadio.akkaId.isEmpty()) { stopSelf(); return }
        if (!Deut.kyeojim && System.currentTimeMillis() - haeseolTtae > 15_000L) { AppRadio.girok("son_meomchum", AppRadio.akkaId, AppRadio.akkaIreum); AppRadio.akkaId = ""; AppRadio.akkaIreum = ""; stopSelf(); return }   // 손으로 멈추셨으면 돌아가지 않음
        if (inna) { eopseumTtae = 0L; return }
        if (eopseumTtae == 0L) { eopseumTtae = System.currentTimeMillis(); return }
        if (!AppRadio.doragagi(this) || System.currentTimeMillis() - eopseumTtae < 15_000L) return   // 2.15.1 20초 → 15초
        val id = AppRadio.akkaId; val nm = AppRadio.akkaIreum; val jong = AppRadio.akkaJong
        DeutService.kkeugi(this)
        AppRadio.girok("doragam", id, nm + "(" + jong + ")")
        if (jong == "tv") {   // 2.15.1 TV는 화면이 틀어야 함 — 첫 화면이 앞에 있으면 곧바로, 아니면 앱을 여실 때
            AppRadio.akkaId = ""; AppRadio.akkaIreum = ""; AppRadio.akkaJong = "radio"
            mal("현장영상해설 방송이 끝났습니다. 보던 " + nm + "(으)로 돌아갑니다.")
            val f = AppRadio.tvDoragal
            if (f != null) f(id, nm) else { AppRadio.tvDoragalId = id; AppRadio.tvDoragalNm = nm; mal("앱을 여시면 보던 " + nm + " 화면을 엽니다.") }
            AppRadio.allyeo()
            stopSelf()
            return
        }
        mal("현장영상해설 방송이 끝났습니다. 듣던 " + nm + "(으)로 돌아갑니다.")
        AppRadio.akkaId = ""; AppRadio.akkaIreum = ""
        AppRadio.jigeumId = id; AppRadio.jigeumIreum = nm
        dasiSu = 0; eopseumTtae = 0L
        AppRadio.allyeo(); tongjiGochigi()
        jusoBatgoTeulgi(id)
    }

    // ───── 알림 줄 ─────
    private fun tongji(): Notification {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(NotificationChannel(CHANNEL, "LVD 방송 라디오", NotificationManager.IMPORTANCE_LOW))
        val yeolgi = PendingIntent.getActivity(this, 11, Intent(this, BangsongActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE)
        return NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle(if (AppRadio.jigeumIreum.isNotEmpty()) "라디오 " + AppRadio.jigeumIreum else "LVD 방송 라디오")
            .setContentText(if (AppRadio.akkaId.isNotEmpty()) "해설이 끝나면 " + AppRadio.akkaIreum + "(으)로 돌아갑니다" else "화면을 꺼도 계속 나옵니다")
            .setContentIntent(yeolgi)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }

    private fun tongjiCheot() {
        try {
            if (Build.VERSION.SDK_INT >= 29) startForeground(BEONHO, tongji(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            else startForeground(BEONHO, tongji())
        } catch (_: Exception) { }
    }

    private fun tongjiGochigi() {
        try { (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(BEONHO, tongji()) } catch (_: Exception) { }
    }
}
