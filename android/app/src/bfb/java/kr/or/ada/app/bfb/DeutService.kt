// 2.8.0(빌드 261028-L12, 새방클, 이사장님 승인 2026-10-28 「1」): 행사장에서 듣는 동안 입장 번호 알리기·행운권 당첨 보기(Chucheom)를 따로 도는 일꾼으로.
// LVD 방송(듣는 앱) — 지금 현장영상해설 듣기 일꾼 (2.2.0판, 빌드 261018-L3, 방클, 이사장님 승인 「1」 — LVD 방송 정리안)
// 2.5.0(빌드 261024-L7): 듣고 있는 인터넷 방송에 영상이 실려 있으면(중계 /moklok·/sangtae 의 hls·yeongsang) Deut.bogiBang 에 두어
//   첫 화면에 「영상으로 보기」를 띄움. 영상을 보는 동안(Deut.bogiJung)은 소리를 쉬어 겹치지 않게 하고, 나오면 같은 방송을 이어 들려 드림.
// 2.2.0: 단추 하나로 — 행사장이면 현장 방송, 아니면 LVD 방송 중계(lvd.ada.or.kr:2053 /moklok)에서 지금 나가는 인터넷 방송을 찾아 /mp3 를 틂.
//   하나면 바로, 여럿이면 화면에 고를 단추(Deut.gorgi), 없으면 알리고 10초마다 살핌. 인터넷으로 듣다가 행사장 와이파이에 붙으면 현장 방송으로.
// (2.0.0판, 빌드 261015-L1, 방송클, 이사장님 승인 「1」)
// 행사장 와이파이로만 현장 방송(192.168.8.2:7880/stream, 뮤 8비트 1초에 16000)을 받아 폰 스피커·이어폰으로 틉니다.
// - 화면을 잠가도 들립니다(알림 줄에 「LVD 방송 듣는 중」 하나, 멈추기 단추).
// - 전화가 오거나 걸면 소리를 멈추고, 통화가 끝나면 저절로 다시 들려줍니다(이사장님 원칙).
// - 행사장을 벗어나면 한 번만 알리고 기다리다가, 다시 들어오면 저절로 이어 들려줍니다.
// - 같은 폰에서 LVD 송출이 방송 중이면, 스피커로는 틀지 않습니다(소리가 마이크로 되돌아 들어가 울리지 않게). 이어폰이면 틉니다.
package kr.or.ada.app.bfb

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaCodec
import android.media.MediaFormat
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import android.media.MediaPlayer
import org.json.JSONObject
import java.io.DataInputStream
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.net.HttpURLConnection
import java.net.URL

/** 듣기 상태 한곳 — 화면과 일꾼이 함께 봄 */
object Deut {
    @Volatile var waeMal = ""   // 2.11.0 방송을 못 찾은 까닭
    @Volatile var waeNatmal = ""
    @Volatile var jeomgeom = false   // 2.10.0 점검 듣기 — 송출 시작 전에도 해설 소리를 들음(직원용)
    @Volatile var keugi = 1   // 2.6.1 (261026-L10) 현장영상해설 소리 더 크게 — 1 보통, 2 두 배, 4 네 배(BYOD 방송에 적용)
    @Volatile var kyeojim = false         // 듣기 일꾼이 도는가
    @Volatile var jeoljeoloSijak = false   // 2.16.0 (261202 새방클, 이사장님 승인 「1」) 앱을 켤 때 저절로 들은 것이면 대기 음악·되풀이 안내 없이 한 번만 짧게
    @Volatile var manjimTtae = 0L          // 2.16.0 톡백으로 화면을 만진 때 — 6초 동안 대기 소리를 아주 작게
    fun manjimGyesu(): Float = kr.or.ada.app.SoriJurim.gyesu   // 2.19.0 (261217) 모든 앱 같은 「소리 10% 줄이기」로 — 되돌림은 톡백이 다 읽고 2초 뒤(길눈과 같게)   // 2.15.1 이사장님 원칙 「무조건 10퍼센트」
    @Volatile var deullim = false         // 지금 소리가 나오는가
    @Volatile var jemok = ""              // 행사 이름
    @Volatile var sangtae = "듣기가 꺼져 있습니다."
    @Volatile var songchulJung = false    // 같은 폰의 LVD 송출이 방송 중인가
    @Volatile var sonMeomchum = false     // 이용자가 손으로 멈춤 — 행사장을 벗어날 때까지 저절로 다시 켜지 않음
    data class InteonetBang(val sid: String, val jemok: String, val who: String, val cho: Int, val yeongsang: Boolean = false)   // 2.5.0 yeongsang — 영상으로 볼 수 있는가(hls)
    @Volatile var gorgi: List<InteonetBang> = emptyList()   // 2.2.0 인터넷 방송이 여럿일 때 고를 것
    @Volatile var goreun = ""                                // 2.2.0 화면에서 고른 방 번호
    @Volatile var bogiBang: InteonetBang? = null             // 2.5.0 지금 듣는 인터넷 방송이 영상으로도 볼 수 있으면 그 방송
    @Volatile var bogiJung = false                           // 2.5.0 영상으로 보는 중 — 듣기 일꾼은 소리를 쉼
    @Volatile var deunneunSid = ""                           // 2.13.0 지금 소리로 듣는 인터넷 방송(첫 화면 목록 「듣는 중」)
    // 2.11.0 (261105-L15) 웹 듣기 화면과 맞춤 — 소리 크기 나누어 조절, 해설 고르기, 만족도
    val KG = doubleArrayOf(0.0, 0.1, 0.2, 0.3, 0.4, 0.55, 0.7, 0.85, 1.0, 1.25, 1.6)
    @Volatile var kgH = 8; @Volatile var kgM = 8
    @Volatile var gal = 1
    data class Gal(val n: Int, val nm: String, val on: Boolean)
    @Volatile var galMok: List<Gal> = emptyList()
    @Volatile var mjSeq = -1; @Volatile var mjQ = ""
    @Volatile var kkeunki: (() -> Unit)? = null
    fun haeseolBae(): Double = keugi * KG[kgH]
    fun ilkgi(c: Context) {
        val p = c.getSharedPreferences("lvd_bangsong", Context.MODE_PRIVATE)
        kgH = p.getInt("kg_h", 8).coerceIn(1, 10); kgM = p.getInt("kg_m", 8).coerceIn(0, 10); gal = p.getInt("gal", 1).coerceIn(1, 3)
    }
    // 2.11.1 (261115-L16, 새방클, 이사장님 승인 2026-11-15 「1」) 플 와이파이에 붙어 있어도 플에 송출이 없으면 인터넷 방송을 들려 드림
    @Volatile var keuEopseumTtae = 0L    // 플에 해설(송출 소리)이 없기 시작한 때(대기 일꾼이 적음)
    @Volatile var flintBium = false      // 플에 송출이 없어 인터넷 방송을 듣는 중 — 플에 송출이 들어오면 현장으로 돌아감
    @Volatile var hyeonjangJung = false                      // 2.8.0 (261028-L12) 지금 행사장(BYOD 방송)에 붙어 있는가 — 추첨 일꾼이 봄
    const val JUNGYE = "https://lvd.ada.or.kr:2053"
    /** 2.13.0 (261123 새방클, 이사장님 승인 「1」) 해설 소리를 영상과 따로 보내는 방송(중계 1.7.0 소리 따로 줄기) — 이 방송은 소리 줄기로 들음 */
    @Volatile var soriBang: Set<String> = emptySet()
    val gwanchal = mutableListOf<() -> Unit>()
    var mal: ((String) -> Unit)? = null   // 한 번만 알릴 말(화면이 있으면 화면이, 없으면 알림 줄이)
    fun allyeo() { for (f in gwanchal.toList()) try { f() } catch (_: Exception) { } }
    fun bakkum(t: String, malhal: Boolean) {
        if (t == sangtae) return
        sangtae = t
        try { Girok.namgi("deut", mapOf("mal" to t, "jari" to Hyeonjang.jari)) } catch (_: Exception) { }   // 2.4.1 이용 기록
        allyeo()
        if (malhal) mal?.invoke(t)
    }
}

class DeutService : Service() {

    companion object {
        private const val CHANNEL = "lvd_deutgi"
        private const val BEONHO = 21
        private const val KKEUGI = "kr.or.ada.bfb.KKEUGI"
        const val SONGCHUL = "kr.or.ada.songchul.SANGTAE"   // LVD 송출이 방송을 켜고 끌 때 보내는 알림(같은 협회 서명만 받음)

        fun kyeogi(c: Context) {
            if (AppRadio.jigeumId.isNotEmpty()) AppRadio.meomchum(c)   // 2.15.0 해설을 들으면 앱 라디오는 멈춤(겹치지 않게)
            val i = Intent(c, DeutService::class.java)
            if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
        }

        fun kkeugi(c: Context) { c.stopService(Intent(c, DeutService::class.java)) }
    }

    @Volatile private var dolgo = false
    @Volatile private var jamsi = false          // 전화 따위로 잠시 멈춤
    @Volatile private var focusIssum = true      // 소리 자리를 쥐고 있는가
    @Volatile private var dasiCheong = false     // 통화 때문에 소리 자리를 아주 잃음 — 통화가 끝나면 곧바로 다시 청함
    private var jamsiCho = 0                      // 통화가 끝난 뒤 소리 자리를 기다린 초
    private var il: Thread? = null
    private var daegiIl: Thread? = null   // 2.11.0 (261105-L15) 대기 안내와 대기 음악
    private var chucheomIl: Thread? = null   // 2.8.0 (261028-L12) 입장 번호 알리기·당첨 보기 — 듣기 줄기를 막지 않게 따로
    private var kon: HttpURLConnection? = null
    private var gaksi: PowerManager.WakeLock? = null
    private lateinit var am: AudioManager
    private var focusReq: AudioFocusRequest? = null

    private val focusBaram = AudioManager.OnAudioFocusChangeListener { f ->
        when (f) {
            AudioManager.AUDIOFOCUS_LOSS -> {
                // 다른 앱(음악 따위)이 소리 자리를 아주 가져감 — 다투지 않고 멈춤. 전화 때문이면 잠시 멈춤으로
                // 2.5.0 영상으로 보기 화면(옛 안드로이드의 VideoView)이 소리 자리를 가져간 때도 아주 멈추지 않고 쉬었다가 다시 청함
                if (tonghwaJung() || Deut.bogiJung) { jamsi = true; focusIssum = false; dasiCheong = true; try { kon?.disconnect() } catch (_: Exception) { } }
                else { Deut.sonMeomchum = true; Deut.bakkum("다른 소리가 시작되어 듣기를 멈추었습니다. 다시 들으시려면 듣기 단추를 누르십시오.", true); stopSelf() }
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT, AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> {
                // 2.10.0 (261104-L14, 이사장님 지시 2026-11-04) 문자·카톡 같은 잠깐 소리에는 멈추지 않음. 통화만 멈춤
                if (!tonghwaJung()) return@OnAudioFocusChangeListener
                focusIssum = false
                if (!jamsi) { jamsi = true; Deut.bakkum("전화나 다른 소리 때문에 잠시 멈추었습니다. 끝나면 저절로 다시 들려 드립니다.", false) }
                try { kon?.disconnect() } catch (_: Exception) { }
            }
            AudioManager.AUDIOFOCUS_GAIN -> {
                focusIssum = true
                if (jamsi) { jamsi = false; Deut.bakkum("다시 들려 드립니다.", true) }
            }
        }
    }

    private val songchulBaram = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            Deut.songchulJung = i.getBooleanExtra("bangsong", false)
            if (Deut.songchulJung) try { kon?.disconnect() } catch (_: Exception) { }
        }
    }

    private val kkeugiBaram = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) { Deut.sonMeomchum = true; stopSelf() }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        Deut.ilkgi(this)   // 2.11.0
        Deut.kkeunki = { try { kon?.disconnect() } catch (_: Exception) { } }
        Deut.keugi = getSharedPreferences("lvd_bangsong", Context.MODE_PRIVATE).getInt("deo_keuge", 1)   // 2.6.1
        Girok.sijak(applicationContext)   // 2.4.1 이용 기록
        am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        tongjiCheot()
        val f = IntentFilter(SONGCHUL)
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(songchulBaram, f, "kr.or.ada.permission.SONGCHUL", null, Context.RECEIVER_EXPORTED)
        else registerReceiver(songchulBaram, f, "kr.or.ada.permission.SONGCHUL", null)
        val k = IntentFilter(KKEUGI)
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(kkeugiBaram, k, Context.RECEIVER_NOT_EXPORTED) else registerReceiver(kkeugiBaram, k)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        tongjiCheot()
        if (!dolgo) {
            dolgo = true
            Deut.kyeojim = true
            try {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                gaksi = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "lvd:deutgi").apply { setReferenceCounted(false); acquire(8 * 60 * 60 * 1000L) }
            } catch (_: Exception) { }
            focusBatgi()
            wifiJabgi()   // 2.5.1 (261025-L8) 인터넷 없는 행사장 와이파이를 폰이 버리지 않게 붙잡아 둠
            Deut.bakkum("현장영상해설을 찾고 있습니다.", false)
            il = Thread({ dolligi() }, "lvd-deutgi").also { it.priority = Thread.MAX_PRIORITY; it.start() }
            daegiIl = Thread({ DaegiSori(applicationContext, { dolgo }, { Deut.hyeonjangJung && !jamsi && !Deut.bogiJung && !Deut.jeomgeom && !tonghwaJung() && !(Deut.songchulJung && !iyeopon()) }).dolligi() }, "lvd-daegi").also { it.start() }   // 2.11.0
            chucheomIl = Thread({ while (dolgo) { if (Deut.hyeonjangJung) try { Chucheom.salpigi(applicationContext) } catch (_: Exception) { }; try { Thread.sleep(1000) } catch (_: InterruptedException) { break } } }, "lvd-chucheom").also { it.start() }   // 2.8.0
            Deut.allyeo()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        inetDaegiKkeugi()   // 2.11.1
        Deut.flintBium = false; Deut.keuEopseumTtae = 0L   // 2.11.1
        Deut.jeoljeoloSijak = false   // 2.16.0
        dolgo = false
        Deut.kyeojim = false
        Deut.deullim = false
        Deut.gorgi = emptyList(); Deut.goreun = ""
        Deut.bogiBang = null   // 2.5.0
        try { kon?.disconnect() } catch (_: Exception) { }
        il?.interrupt()
        chucheomIl?.interrupt()   // 2.8.0
        daegiIl?.interrupt()   // 2.11.0
        Deut.hyeonjangJung = false
        try { unregisterReceiver(songchulBaram) } catch (_: Exception) { }
        try { unregisterReceiver(kkeugiBaram) } catch (_: Exception) { }
        try { if (Build.VERSION.SDK_INT >= 26) focusReq?.let { am.abandonAudioFocusRequest(it) } else @Suppress("DEPRECATION") am.abandonAudioFocus(focusBaram) } catch (_: Exception) { }
        try { gaksi?.release() } catch (_: Exception) { }
        wifiNoki()   // 2.5.1
        Deut.bakkum("듣기를 멈추었습니다.", false)
        super.onDestroy()
    }

    /** 소리 자리를 청함 — 받으면 참 */
    private fun focusBatgi(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= 26) {
                val r = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                    .setOnAudioFocusChangeListener(focusBaram)
                    .setWillPauseWhenDucked(true)
                    .build()
                focusReq = r
                am.requestAudioFocus(r) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(focusBaram, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            }
        } catch (_: Exception) { true }
    }

    /** 전화 중인가 — 소리 자리를 다시 받지 못한 채여도 통화 중이면 틀지 않음 */
    private fun tonghwaJung(): Boolean = am.mode == AudioManager.MODE_IN_CALL || am.mode == AudioManager.MODE_IN_COMMUNICATION || am.mode == AudioManager.MODE_RINGTONE

    /** 이어폰(유선·블루투스·USB)으로 나가는가 */
    private fun iyeopon(): Boolean = try {
        am.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any {
            it.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES || it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP || it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
                it.type == AudioDeviceInfo.TYPE_USB_HEADSET || (Build.VERSION.SDK_INT >= 31 && it.type == AudioDeviceInfo.TYPE_BLE_HEADSET)
        }
    } catch (_: Exception) { false }

    private val DEC = ShortArray(256).also { t ->
        for (i in 0 until 256) {
            val u = i.inv() and 0xFF
            val s = u and 0x80; val e = (u shr 4) and 7; val m = u and 0x0F
            val x = (((m shl 3) + 0x84) shl e) - 0x84
            t[i] = (if (s != 0) -x else x).toShort()
        }
    }

    private fun dolligi() {
        var beoseonaTtae = 0L          // 행사장 망이 사라진 때
        var beoseonaAllim = false
        var cheotYeongyeol = true
        val minBuf = AudioTrack.getMinBufferSize(16000, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT)
        while (dolgo) {
            // 0. 2.5.0 영상으로 보는 중 — 소리가 겹치지 않게 쉼(영상 화면을 나오면 이어 들려 드림)
            if (Deut.bogiJung) {
                inetDaegiKkeugi()   // 2.11.1
                Deut.deullim = false
                Deut.bakkum("영상으로 보시는 동안 소리 듣기를 쉬고 있습니다.", false)
                swigi(1000); continue
            }
            // 1. 틀 수 없는 때 — 전화 중, 같은 폰 송출 중(스피커)
            if (jamsi || tonghwaJung()) {
                inetDaegiKkeugi()   // 2.11.1
                // 잠시 멈춤 — 소리 자리가 돌아오면(AUDIOFOCUS_GAIN) 풀림. 통화가 끝난 뒤 30초가 지나도 안 돌아오면 한 번 청함
                Deut.deullim = false; jamsi = true; swigi(1000)
                if (!tonghwaJung() && dasiCheong) { dasiCheong = false; if (focusBatgi()) focusIssum = true }
                if (!tonghwaJung() && focusIssum) { jamsi = false; jamsiCho = 0; Deut.bakkum("통화가 끝나 다시 들려 드립니다.", true); continue }
                if (tonghwaJung()) jamsiCho = 0 else if (++jamsiCho >= 30) { jamsiCho = 0; if (focusBatgi()) { jamsi = false; Deut.bakkum("다시 들려 드립니다.", true) } }
                continue
            }
            jamsiCho = 0
            if (Deut.songchulJung && !iyeopon()) { Deut.deullim = false; Deut.bakkum("이 폰에서 LVD 송출이 방송 중이라 스피커로는 틀지 않습니다. 이어폰을 꽂으시면 들립니다.", false); swigi(2000); continue }
            // 2. 행사장 망 찾기
            val n = Hyeonjang.mang(this)
            val jm0 = if (n != null) Hyeonjang.salpigi(this) else null   // 2.4.0 아무 와이파이나 붙어 있어도 방송이 답해야 행사장
            if (n == null || jm0 == null) {
                Deut.deullim = false
                Deut.hyeonjangJung = false   // 2.8.0
                Deut.keuEopseumTtae = 0L   // 2.11.1 플을 벗어남
                // 2.11.0 어디서 막혔는지 알아 두고, 까닭이 바뀔 때만 기록(인터넷이 될 때 나스로 올라감)
                val wae = Hyeonjang.wae(this)
                if (wae.first != Deut.waeNatmal) {
                    Deut.waeNatmal = wae.first; Deut.waeMal = wae.second
                    try { Girok.namgi("bangsong_mot_chatgi", mapOf("wae" to wae.first, "mal" to wae.second)); Girok.jeojang() } catch (_: Exception) { }
                }
                val now = System.currentTimeMillis()
                if (beoseonaTtae == 0L) beoseonaTtae = now
                if (!beoseonaAllim && !cheotYeongyeol && now - beoseonaTtae > 8000) {
                    beoseonaAllim = true
                    Deut.bakkum("BYOD 방송에서 벗어났습니다. 다시 들어오시면 저절로 계속 들려 드립니다. 그사이 인터넷 방송이 있으면 그것을 들려 드립니다.", true)
                }
                // 2.2.0 행사장이 아니면 인터넷 방송
                inetBium = false; kkeunGidari = false
                val s = inteonetGoreugi()
                if (s != null) { inetDaegiKkeugi(); inteonetTeulgi(s); continue }
                if (inetBium) inetDaegiKyeogi() else inetDaegiKkeugi()   // 2.11.1 지금 나가는 방송이 없으면 대기 음악
                inetEumak?.let { m -> val v = (0.35 * Deut.KG[Deut.kgM]).toFloat() * Deut.manjimGyesu(); try { m.setVolume(v, v) } catch (_: Exception) { } }   // 2.16.0 만지면 작게
                swigiGoreum(if (kkeunGidari) 2_000 else 10_000); continue   // 2.11.1 같은 방송의 새 방을 기다리는 동안은 2초마다
            }
            // 2.11.1 플에 송출이 없어 인터넷 방송을 듣는 중 — 플에 송출이 들어왔으면 현장으로, 아니면 인터넷 방송을 이어 감(끝났으면 플로)
            if (Deut.flintBium) {
                if (flintKeu()) { Deut.flintBium = false; Deut.keuEopseumTtae = 0L; Deut.bakkum("행사장 방송이 시작되어 현장 방송으로 바꿉니다.", true) }
                else if (inteonetInna()) {
                    Deut.hyeonjangJung = false
                    val s = inteonetGoreugi()
                    if (s != null) { inteonetTeulgi(s); continue }
                    swigiGoreum(10_000); continue
                } else { Deut.flintBium = false; Deut.keuEopseumTtae = 0L }
            }
            Deut.waeNatmal = ""; Deut.waeMal = ""
            inetDaegiKkeugi()   // 2.11.1
            Deut.hyeonjangJung = true   // 2.8.0 행사장 — 추첨 일꾼이 입장 번호를 알리고 당첨을 봄
            // 2.7.0 (261026-L11) 오푸스(시험) — 송출이 오푸스도 내보내면 오푸스로, 없으면(없는 주소) 30초 동안은 묻지 않고 아래 지금 방식으로
            if (!Deut.jeomgeom && Deut.gal == 1 && System.currentTimeMillis() >= opusSwim) {   // 2.10.0 점검 듣기는 오푸스를 쓰지 않음
                val dap = opusDeutgi(n, jm0, beoseonaAllim && !cheotYeongyeol)
                if (dap) {
                    beoseonaTtae = 0L; beoseonaAllim = false; cheotYeongyeol = false
                    if (dolgo) swigi(1000)
                    continue
                }
            }
            // 3. 받아 틀기
            val g0 = Deut.gal   // 2.11.0 고른 해설 갈래가 바뀌면 다시 붙음
            var at: AudioTrack? = null
            var atG = 1f   // 2.19.0
            try {
                val jm = jm0
                Deut.jemok = jm
                val k = n.openConnection(Hyeonjang.stream()) as HttpURLConnection   // 2.4.0 찾아 둔 자리(플린트 2 또는 아이피타임 방식 송출 폰)
                k.connectTimeout = 4000; k.readTimeout = 8000; k.useCaches = false
                kon = k
                val ins: InputStream = k.inputStream
                at = AudioTrack.Builder()
                    .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                    .setAudioFormat(AudioFormat.Builder().setSampleRate(16000).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build())
                    .setBufferSizeInBytes(maxOf(minBuf, 16000 * 2 / 2))   // 0.5초 남짓 — 늦음을 적게
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .build()
                at.play()
                beoseonaTtae = 0L
                val mal = (if (jm.isNotEmpty()) jm + " 행사 " else "") + "현장영상해설에 연결되었습니다."
                Deut.bakkum(if (beoseonaAllim && !cheotYeongyeol) "다시 연결되었습니다. " + mal else mal, true)
                beoseonaAllim = false
                cheotYeongyeol = false
                Deut.deullim = true
                tongjiGochigi()
                val b = ByteArray(1600)
                val pcm = ShortArray(1600)
                while (dolgo && !jamsi && Deut.gal == g0 && !Deut.bogiJung && !(Deut.songchulJung && !iyeopon()) && !bimBakkul()) {   // 2.11.1 bimBakkul
                    val r = ins.read(b)
                    if (r < 0) break
                    for (i in 0 until r) pcm[i] = DEC[b[i].toInt() and 0xFF]
                    val kg = Deut.haeseolBae()
                    if (kg != 1.0) for (i in 0 until r) {   // 2.6.1 소리 더 크게 — 넘치는 소리는 부드럽게 눌러 찢어지지 않게
                        var x = pcm[i] * kg.toDouble()
                        val ax = Math.abs(x)
                        if (ax > 28000.0) x = Math.signum(x) * minOf(32767.0, 28000.0 + (ax - 28000.0) * 0.2)
                        pcm[i] = x.toInt().toShort()
                    }
                    val ggat = kr.or.ada.app.SoriJurim.gyesu; if (ggat != atG) { try { at.setVolume(ggat) } catch (_: Exception) { }; atG = ggat }   // 2.19.0 해설 소리도 만지면 10%
                    at.write(pcm, 0, r)
                    if (tonghwaJung()) { jamsi = true; Deut.bakkum("전화 중이라 잠시 멈추었습니다. 통화가 끝나면 저절로 다시 들려 드립니다.", false); break }
                }
            } catch (_: Exception) {
                // 끊김 — 잠깐 쉬고 다시
            } finally {
                Deut.deullim = false
                try { kon?.disconnect() } catch (_: Exception) { }
                kon = null
                try { at?.stop() } catch (_: Exception) { }
                try { at?.release() } catch (_: Exception) { }
            }
            if (dolgo) swigi(1000)
        }
    }

    // 2.7.0 (261026-L11, 새방클, 이사장님 승인 2026-10-26) 오푸스(시험) 듣기 — 길이 2바이트 + 오푸스 덩이(길이 0은 살아 있음).
    //   소리가 한 번이라도 나왔으면 참(끊기면 다시 오푸스부터 물음), 오푸스가 없거나 열지 못하면 거짓(지금 방식으로 들음)
    @Volatile private var opusSwim = 0L
    private fun opusMeori(): MediaFormat {
        val f = MediaFormat.createAudioFormat("audio/opus", 48000, 1)
        val h = ByteBuffer.allocate(19).order(ByteOrder.LITTLE_ENDIAN)
        h.put("OpusHead".toByteArray(Charsets.US_ASCII)); h.put(1.toByte()); h.put(1.toByte())
        h.putShort(312.toShort()); h.putInt(48000); h.putShort(0.toShort()); h.put(0.toByte())
        h.flip()
        f.setByteBuffer("csd-0", h)
        f.setByteBuffer("csd-1", ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN).putLong(312L * 1_000_000_000L / 48000L).also { it.flip() })
        f.setByteBuffer("csd-2", ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN).putLong(80_000_000L).also { it.flip() })
        return f
    }
    private fun opusDeutgi(n: android.net.Network, jm: String, dasi: Boolean): Boolean {
        var at: AudioTrack? = null
        var dc: MediaCodec? = null
        var nawatda = false
        try {
            val k = n.openConnection(Hyeonjang.opus()) as HttpURLConnection
            k.connectTimeout = 4000; k.readTimeout = 8000; k.useCaches = false
            kon = k
            if (k.responseCode != 200 || (k.contentType ?: "").indexOf("x-lvd-opus") < 0) { opusSwim = System.currentTimeMillis() + 30_000; return false }
            val ins = DataInputStream(java.io.BufferedInputStream(k.inputStream, 4096))
            val d = try { MediaCodec.createDecoderByType("audio/opus").also { it.configure(opusMeori(), null, null, 0); it.start() } }
                    catch (e: Exception) { opusSwim = System.currentTimeMillis() + 600_000; return false }
            dc = d
            val minBuf = AudioTrack.getMinBufferSize(48000, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT)
            val t = AudioTrack.Builder()
                .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                .setAudioFormat(AudioFormat.Builder().setSampleRate(48000).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build())
                .setBufferSizeInBytes(maxOf(minBuf, 48000 * 2 / 2))   // 0.5초 남짓 — 지금 방식과 같게
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
            at = t
            var tG = 1f   // 2.19.0
            t.play()
            Deut.jemok = jm
            val mal = (if (jm.isNotEmpty()) jm + " 행사 " else "") + "현장영상해설에 연결되었습니다. 맑은 소리(오푸스 시험)로 듣습니다."
            Deut.bakkum(if (dasi) "다시 연결되었습니다. " + mal else mal, true)
            val buteunTtae = System.currentTimeMillis()
            Deut.deullim = true
            tongjiGochigi()
            val info = MediaCodec.BufferInfo()
            var pts = 0L
            var pcm = ShortArray(1920)
            val dlen = ByteArray(2)
            var pk = ByteArray(1500)
            while (dolgo && !jamsi && Deut.gal == 1 && !Deut.bogiJung && !(Deut.songchulJung && !iyeopon())) {
                if (!nawatda && System.currentTimeMillis() - buteunTtae > 3000) break   // 3초 넘게 소리가 안 나오면 지금 방식으로
                ins.readFully(dlen)
                val len = ((dlen[0].toInt() and 0xFF) shl 8) or (dlen[1].toInt() and 0xFF)
                if (len == 0) continue
                if (len > pk.size) pk = ByteArray(len)
                ins.readFully(pk, 0, len)
                val ii = d.dequeueInputBuffer(20_000)
                if (ii >= 0) {
                    val ib = d.getInputBuffer(ii)
                    if (ib != null && ib.capacity() >= len) {
                        ib.clear(); ib.put(pk, 0, len)
                        d.queueInputBuffer(ii, 0, len, pts, 0)
                    } else d.queueInputBuffer(ii, 0, 0, pts, 0)
                    pts += 20_000L
                }
                while (true) {
                    val oi = d.dequeueOutputBuffer(info, 0)
                    if (oi < 0) break
                    val ob = d.getOutputBuffer(oi)
                    if (ob != null && info.size > 0) {
                        ob.position(info.offset); ob.limit(info.offset + info.size)
                        val sb = ob.order(ByteOrder.nativeOrder()).asShortBuffer()
                        val m = sb.remaining()
                        if (m > pcm.size) pcm = ShortArray(m)
                        sb.get(pcm, 0, m)
                        val kg = Deut.haeseolBae()
                        if (kg != 1.0) for (i in 0 until m) {   // 2.6.1 소리 더 크게와 같게
                            var x = pcm[i] * kg.toDouble()
                            val ax = Math.abs(x)
                            if (ax > 28000.0) x = Math.signum(x) * minOf(32767.0, 28000.0 + (ax - 28000.0) * 0.2)
                            pcm[i] = x.toInt().toShort()
                        }
                        val ggt = kr.or.ada.app.SoriJurim.gyesu; if (ggt != tG) { try { t.setVolume(ggt) } catch (_: Exception) { }; tG = ggt }   // 2.19.0
                        t.write(pcm, 0, m)
                        nawatda = true   // 소리가 실제로 나온 뒤에야 오푸스로 들은 것으로 봄
                    }
                    d.releaseOutputBuffer(oi, false)
                }
                if (tonghwaJung()) { jamsi = true; Deut.bakkum("전화 중이라 잠시 멈추었습니다. 통화가 끝나면 저절로 다시 들려 드립니다.", false); break }
            }
        } catch (_: Exception) {
            // 끊김 — 소리가 나왔었으면 다시 오푸스부터, 아니면 아래에서 지금 방식으로
        } finally {
            Deut.deullim = false
            try { kon?.disconnect() } catch (_: Exception) { }
            kon = null
            try { at?.stop() } catch (_: Exception) { }
            try { at?.release() } catch (_: Exception) { }
            try { dc?.stop() } catch (_: Exception) { }
            try { dc?.release() } catch (_: Exception) { }
        }
        if (!nawatda && opusSwim < System.currentTimeMillis()) opusSwim = System.currentTimeMillis() + 30_000
        return nawatda
    }

    // 2.5.1 (261025-L8, 새방클, 이사장님 승인 2026-10-25) 인터넷 없는 와이파이 붙잡아 두기 — LVD 송출 1.8.1과 같은 방법.
    //   안드로이드는 인터넷이 안 되는 와이파이를 끊고 모바일 데이터로 옮겨 가는데, 이 앱이 「인터넷 없어도 되는 와이파이」를 청해 들고 있으면
    //   그 와이파이를 끊지 않음. 듣기를 멈추면 놓음. 듣는 분이 모바일 데이터를 끄지 않아도 행사장 방송이 계속되게
    private var wifiCb: android.net.ConnectivityManager.NetworkCallback? = null
    private fun wifiJabgi() {
        if (wifiCb != null) return
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
            val req = android.net.NetworkRequest.Builder()
                .addTransportType(android.net.NetworkCapabilities.TRANSPORT_WIFI)
                .removeCapability(android.net.NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .build()
            val cb = object : android.net.ConnectivityManager.NetworkCallback() { }
            cm.requestNetwork(req, cb)
            wifiCb = cb
        } catch (_: Exception) { }
    }
    private fun wifiNoki() {
        val cb = wifiCb ?: return
        wifiCb = null
        try { (getSystemService(Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager).unregisterNetworkCallback(cb) } catch (_: Exception) { }
    }

    private fun swigi(ms: Long) { try { Thread.sleep(ms) } catch (_: InterruptedException) { } }

    /** 쉬되, 화면에서 방송을 고르면 곧바로 깸 */
    private fun swigiGoreum(ms: Long) {
        var t = 0L
        while (dolgo && t < ms && Deut.goreun.isEmpty()) { swigi(500); t += 500 }
    }

    // ───── 2.11.1 (261115-L16, 이사장님 승인 「1」) 인터넷으로 들을 때도 지금 나가는 방송이 없으면 대기 음악 ─────
    @Volatile private var inetBium = false
    // 2.11.1 송출 1.17.0 은 화면이 꺼지면(영상 → 소리) 방을 닫고 새 방을 엶 — 같은 현장영상해설사·같은 제목의 새 방이 15초 안에 나오면 「계속됩니다」로 곧바로 붙음
    private var teunWho = ""
    private var kkeunWho: String? = null
    private var kkeunJemok = ""
    private var kkeunTtae = 0L
    private var kkeunGidari = false
    private var inetEumak: MediaPlayer? = null
    private fun inetDaegiKyeogi() {
        if (inetEumak != null || !dolgo || Deut.jeoljeoloSijak) return   // 2.16.0 저절로 들은 것이면 대기 음악 없음
        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            mp.setDataSource("https://lvd.ada.or.kr/bfblive/hyeonjang/daegi.mp3")
            mp.isLooping = true
            val v = (0.35 * Deut.KG[Deut.kgM]).toFloat()
            mp.setVolume(v, v)
            mp.setOnPreparedListener { try { if (inetEumak === it) it.start() } catch (_: Exception) { } }
            mp.setOnErrorListener { m, _, _ -> try { m.release() } catch (_: Exception) { }; if (inetEumak === m) inetEumak = null; true }
            inetEumak = mp
            mp.prepareAsync()
        } catch (_: Exception) { inetEumak = null }
    }
    private fun inetDaegiKkeugi() {
        val mp = inetEumak ?: return
        inetEumak = null
        try { mp.stop() } catch (_: Exception) { }
        try { mp.release() } catch (_: Exception) { }
    }

    // ───── 2.11.1 (261115-L16) 플에 송출이 없을 때 인터넷 방송으로 ─────
    private var bimMutTtae = 0L
    /** 플에 붙어 듣는데 송출이 10초 넘게 없으면, 지금 나가는 인터넷 방송이 있는지 10초마다 보고 있으면 그리로 바꿈(참이면 플 듣기를 그만둠) */
    private fun bimBakkul(): Boolean {
        val t = Deut.keuEopseumTtae
        val now = System.currentTimeMillis()
        if (Deut.jeomgeom || Deut.flintBium || t == 0L || now - t < 10_000L || now - bimMutTtae < 10_000L) return false
        bimMutTtae = now
        if (!inteonetInna()) return false
        Deut.flintBium = true
        Deut.hyeonjangJung = false
        Deut.bakkum("행사장 공유기에 방송하는 기기가 없어, 지금 나가는 인터넷 방송을 들려 드립니다. 행사장 방송이 시작되면 저절로 바꿉니다.", true)
        return true
    }

    /** 플에 해설이 나오거나 송출 폰·수신기·무대 폰이 붙어 있는가(현장이 먼저) — 답이 없으면 아니라고 봄 */
    private fun flintKeu(): Boolean = try {
        val j = JSONObject(Hyeonjang.mutgi(this, "/status", 1500) ?: "{}")
        j.optBoolean("keu", false) || j.optString("bonaem", "").isNotEmpty() || j.optBoolean("hyeon", false)
    } catch (_: Exception) { false }

    /** 지금 나가는(마지막 자료가 30초 안인) 인터넷 방송이 하나라도 있는가 — 인터넷에 닿지 않으면 없음 */
    private fun inteonetInna(): Boolean {
        val a = jungyeMutgi("/moklok")?.optJSONArray("rows") ?: return false
        for (i in 0 until a.length()) {
            val o = a.optJSONObject(i) ?: continue
            if ((o.optString("jong") == "live" || o.optString("jong") == "bangsong") && o.optString("sid").isNotEmpty() && o.optInt("maji", 0) <= 30) return true
        }
        return false
    }

    // ───── 2.2.0 인터넷 방송 ─────
    private fun jungyeMutgi(gil: String): JSONObject? = try {
        val k = URL(Deut.JUNGYE + gil).openConnection() as HttpURLConnection
        k.connectTimeout = 6000; k.readTimeout = 8000; k.useCaches = false
        k.setRequestProperty("User-Agent", "Mozilla/5.0 (Android) LVDbangsong")
        val t = if (k.responseCode == 200) k.inputStream.bufferedReader().readText() else null
        k.disconnect()
        t?.let { JSONObject(it) }
    } catch (_: Exception) { null }

    /** 들을 인터넷 방송 — 고른 것이 있으면 그것, 하나면 그것, 여럿이면 화면에 고르기를 띄우고 null */
    private fun inteonetGoreugi(): String? {
        val j = jungyeMutgi("/moklok")
        if (j == null) { Deut.bakkum("인터넷에 닿지 않습니다. " + Deut.waeMal.ifEmpty { "행사장에서는 행사장 와이파이에 붙으면 저절로 들립니다." }, false); return null }
        val a = j.optJSONArray("rows")
        val l = mutableListOf<Deut.InteonetBang>()
        val sb = mutableSetOf<String>()   // 2.13.0
        if (a != null) for (i in 0 until a.length()) { a.optJSONObject(i)?.let { o0 -> if (o0.optBoolean("sori", false)) sb.add(o0.optString("sid")) } }
        Deut.soriBang = sb
        if (a != null) for (i in 0 until a.length()) {
            val o = a.optJSONObject(i) ?: continue
            if (o.optString("jong") != "live" && o.optString("jong") != "bangsong") continue
            if (o.optString("sid").isEmpty()) continue
            l.add(Deut.InteonetBang(o.optString("sid"), o.optString("title"), o.optString("who"), o.optInt("cho"), o.optBoolean("hls", false)))   // 2.13.1 영상 묶음(hls)이 실제로 있을 때만 영상 방송으로 — 없으면 소리부터, 준비되면 저절로 영상 화면
        }
        // 2.11.1 듣던 방송이 새 방으로 연결되었으면(같은 현장영상해설사·같은 제목) 곧바로 붙음. 15초 기다려도 없으면 그제야 끝났다고 알림
        var ap = ""
        kkeunWho?.let { kw ->
            val b = l.firstOrNull { it.who == kw && it.jemok == kkeunJemok }
            if (b != null) { kkeunWho = null; Deut.gorgi = emptyList(); Deut.jemok = b.jemok; bogiDugi(b); teunWho = b.who; Deut.bakkum("같은 현장영상해설이 계속 들립니다.", true); return b.sid }
            if (System.currentTimeMillis() - kkeunTtae < 15_000L) { kkeunGidari = true; return null }
            kkeunWho = null; ap = "그 현장영상해설 방송이 끝났습니다. "
        }
        val g = Deut.goreun
        if (g.isNotEmpty()) { Deut.goreun = ""; l.firstOrNull { it.sid == g }?.let { Deut.gorgi = emptyList(); Deut.jemok = it.jemok; bogiDugi(it); inteonetMal(it); return it.sid } }
        when {
            l.isEmpty() -> {
                inetBium = true   // 2.11.1
                if (Deut.gorgi.isNotEmpty()) { Deut.gorgi = emptyList(); Deut.allyeo() }
                Deut.bakkum(ap + "지금 나가는 현장영상해설이 없습니다. 방송이 열리거나 행사장에 들어서시면 저절로 들려 드립니다. 그동안 첫 화면의 라디오와 화면해설방송 듣기로 다른 방송을 들으실 수 있습니다." + (if (Deut.waeNatmal == "wifi_eopseum" || Deut.waeNatmal == "") "" else " 행사장이시면, " + Deut.waeMal), true)
            }
            l.size == 1 -> { Deut.gorgi = emptyList(); Deut.jemok = l[0].jemok; bogiDugi(l[0]); inteonetMal(l[0], ap); return l[0].sid }
            else -> if (ap.isNotEmpty() || Deut.gorgi.map { it.sid } != l.map { it.sid }) {
                Deut.gorgi = l
                Deut.bakkum(ap + "지금 나가는 현장영상해설이 " + l.size + "개 있습니다. 아래에서 들으실 것을 고르십시오.", true)
                Deut.allyeo()
            }
        }
        return null
    }

    /** 2.5.0 듣는 방송이 영상으로도 볼 수 있으면 첫 화면에 「영상으로 보기」를 띄우도록 둠 — 바뀔 때만 화면에 알림 */
    private fun bogiDugi(b: Deut.InteonetBang?) {
        val sae = if (b != null && b.yeongsang) b else null
        if (sae?.sid != Deut.bogiBang?.sid) { Deut.bogiBang = sae; Deut.allyeo() }
    }

    // 2.11.2 (261116, 새방클) 인터넷 방송이 짧게 끊겼다 연결되기를 거듭해 늦어지면, 같은 방송에 다시 붙어 지금 나가는 데로 당김(아이폰 2.12.2와 같은 뜻)
    private var danggin = 0L
    private var danggimSid = ""
    private fun inteonetMal(b: Deut.InteonetBang, ap: String = "") {
        teunWho = b.who   // 2.11.1
        if (b.sid == danggimSid && ap.isEmpty()) { danggimSid = ""; return }   // 2.11.2 당기려고 다시 붙은 것 — 같은 안내를 되풀이하지 않음
        Deut.bakkum(ap + "인터넷으로 " + (if (b.jemok.isEmpty()) "" else b.jemok + " ") + "현장영상해설을 들려 드립니다." + (if (b.who.isEmpty()) "" else " 현장영상해설사 " + b.who + "."), true)
    }

    /** 인터넷 방송 틀기 — 끝나거나, 멈추거나, 행사장에 들어서거나, 다른 것을 고르면 돌아감 */
    private fun inteonetTeulgi(sid: String) {
        val mp = MediaPlayer()
        var jid: Long? = null   // 2.19.0
        val jalmot = java.util.concurrent.atomic.AtomicBoolean(false)
        try {
            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
            mp.setOnErrorListener { _, _, _ -> jalmot.set(true); true }
            mp.setDataSource(Deut.JUNGYE + "/mp3?sid=" + sid + (if (Deut.soriBang.contains(sid)) "&gil=sori" else "") + "&_c=" + System.currentTimeMillis())   // 2.13.0 소리 줄기가 있으면 그것을
            val l = java.util.concurrent.CountDownLatch(1)
            mp.setOnPreparedListener { l.countDown() }
            mp.prepareAsync()
            if (!l.await(15, java.util.concurrent.TimeUnit.SECONDS) || jalmot.get()) { swigi(2000); return }
            mp.setVolume(kr.or.ada.app.SoriJurim.gyesu, kr.or.ada.app.SoriJurim.gyesu)   // 2.19.0 인터넷 방송도 만지면 10%
            jid = kr.or.ada.app.SoriJurim.butigi { g -> try { mp.setVolume(g, g) } catch (_: Exception) { } }
            mp.start()
            Deut.deullim = true
            Deut.deunneunSid = sid; Deut.allyeo()   // 2.13.0
            tongjiGochigi()
            var cho = 0
            var meomchum = 0
            var neujeum = 0   // 2.11.2 듣는 중 소리가 멈췄던 초(그만큼 늦어짐)
            while (dolgo) {
                swigi(1000); cho++
                if (jamsi || tonghwaJung()) break
                if (Deut.songchulJung && !iyeopon()) break
                if (jalmot.get()) break
                if (Deut.goreun.isNotEmpty() && Deut.goreun != sid) break
                if (Deut.bogiJung) break   // 2.5.0 영상으로 보기로 넘어감 — 소리는 쉼
                meomchum = if (mp.isPlaying) 0 else meomchum + 1
                if (!mp.isPlaying) neujeum++
                if (meomchum > 10) break   // 10초 넘게 소리가 없으면 다시 붙음
                // 2.11.2 짧은 끊김이 쌓여 8초 넘게 늦어졌으면 같은 방송에 다시 붙어 앞으로 당김(2분에 한 번까지, 안내 말 되풀이 없음)
                if (neujeum >= 8 && mp.isPlaying && System.currentTimeMillis() - danggin > 120_000L) {
                    danggin = System.currentTimeMillis(); danggimSid = sid; Deut.goreun = sid
                    Girok.namgi("inteonet_danggim", mapOf("neujeum" to neujeum))
                    break
                }
                if (cho % 10 == 0) {
                    // 행사장에 들어서면 현장 방송으로(더 빠름)
                    if (Hyeonjang.mang(this) != null && Hyeonjang.salpigi(this) != null) {
                        if (!Deut.flintBium) { Deut.bakkum("행사장에 들어서서 BYOD 방송으로 바꿉니다.", true); break }
                        // 2.11.1 플에 송출이 없어 인터넷으로 듣는 중 — 플에 해설이 시작되면 현장으로
                        if (flintKeu()) { Deut.flintBium = false; Deut.keuEopseumTtae = 0L; Deut.bakkum("행사장 방송이 시작되어 현장 방송으로 바꿉니다.", true); break }
                    } else if (Deut.flintBium) { Deut.flintBium = false; Deut.keuEopseumTtae = 0L }   // 플을 벗어남 — 보통 인터넷 방송 듣기로
                    val j = jungyeMutgi("/sangtae?sid=$sid")
                    if (j != null && (!j.optBoolean("on", true) || j.optInt("maji", 0) > 30)) {   // 2.20.0 (261231) 아이폰처럼 30초 넘게 자료가 끊긴 방도 끝난 것으로 보고 새 방을 찾음. 2.11.1 같은 방송이 새 방으로 연결되는지 먼저 봄(끝났다는 말은 아닐 때만)
                        kkeunWho = teunWho; kkeunJemok = Deut.jemok; kkeunTtae = System.currentTimeMillis()
                        Deut.bakkum("방송을 다시 찾고 있습니다.", false); break
                    }
                    // 2.5.0 처음엔 영상 조각이 준비되지 않았다가 뒤에 준비될 수 있음
                    if (j != null && (j.optBoolean("hls", false) || j.optBoolean("yeongsang", false)) && Deut.bogiBang?.sid != sid)
                        bogiDugi(Deut.InteonetBang(sid, j.optString("title"), j.optString("who"), j.optInt("cho"), true))
                }
            }
        } catch (_: Exception) {
            swigi(2000)
        } finally {
            Deut.deullim = false
            Deut.deunneunSid = ""   // 2.13.0
            if (!Deut.bogiJung) bogiDugi(null)   // 2.5.0 이 방송을 그만 들으면 영상으로 보기도 거둠(영상으로 넘어간 때는 그대로)
            kr.or.ada.app.SoriJurim.tteigi(jid)   // 2.19.0
            try { mp.stop() } catch (_: Exception) { }
            try { mp.release() } catch (_: Exception) { }
        }
    }

    // ───── 알림 줄 — 「LVD 방송 듣는 중」 하나, 멈추기 단추 ─────
    private fun tongji(): Notification {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(NotificationChannel(CHANNEL, "LVD 방송 듣기", NotificationManager.IMPORTANCE_LOW))
        val yeolgi = PendingIntent.getActivity(this, 1, Intent(this, BangsongActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE)
        val kkeum = PendingIntent.getBroadcast(this, 2, Intent(KKEUGI).setPackage(packageName), PendingIntent.FLAG_IMMUTABLE)
        return NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle("LVD 방송 듣는 중")
            .setContentText(if (Deut.jemok.isNotEmpty()) Deut.jemok else "현장영상해설")
            .setContentIntent(yeolgi)
            .addAction(android.R.drawable.ic_media_pause, "멈추기", kkeum)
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
