// BYOD 방송 — 플린트 2 방식 (1.2.0판, 빌드 261014-B9, 이사장님 승인 「1」 — 방송 서버를 공유기 안에 둠, 방송클)
// 1.3.0 (261014-B10) 소리를 보낼 때 행사 이름·현장영상해설사·이 기기 시각을 함께 보냄(공유기가 행사 녹음과 기록을 남김)
// 플린트 2(GL-MT6000) 공유기 안에서 방송 서버(byod_flint.py)가 돌고, 이 앱은 해설 소리 한 줄기만 공유기로 보냅니다.
//   소리 보내기   192.168.8.2:7881  첫 줄 「BYOD 열쇠 이름」 뒤로 뮤 8비트 1초에 16000
//   상태 묻기     192.168.8.2:7880/status, /yocheong_mokrok
// 듣는 분 수백 명에게 나눠 보내는 일은 공유기가 하므로, 방송 기기는 와이파이로 붙어도 됩니다(랜선·허브 없이).
// 공유기 와이파이에는 인터넷이 없어서, 안드로이드는 인터넷이 되는 모바일 데이터 쪽으로 보내려 함 — 그래서 공유기 쪽 망을 찾아 그 망으로만 보냅니다.
package kr.or.ada.app.byod

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSuggestion
import android.os.Build
import java.io.InputStream
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.InetSocketAddress
import java.net.Socket
import java.net.URL
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.TimeUnit

object Flint {
    const val IP = "192.168.8.2"          // 듣기 화면과 방송 서버 주소(공유기에 덧붙인 주소)
    const val GWANRI = "192.168.8.1"      // 공유기 관리 주소(준비하기 때 씀)
    const val WEB = 7880
    const val SORI = 7881
    const val SSID = "현장영상해설방송"
    const val JUSO = "http://$IP/"

    @Volatile var seobeoPan = ""          // 공유기 안 방송 서버 판
    @Volatile var mp3 = false             // 화면을 잠가도 계속 들리는 소리 길이 있는가
    @Volatile var ttuigi = ""             // 듣기 화면 저절로 뜨기 방식
    @Volatile var dapTtae = 0L            // 공유기가 마지막으로 답한 때
    @Volatile var neomHal = false         // 1.16.1 넘겨받기를 고름
    @Volatile var bonaenda = false        // 소리를 공유기로 보내고 있는가
    @Volatile var haengsaJigeum = ""      // 1.9.0 (261024-B17) 무대 영상 녹화 — 공유기가 알려 준 지금 행사(sid), 영상과 행사를 짝짓는 데 씀

    private fun pref(ctx: Context) = ctx.getSharedPreferences("byod", Context.MODE_PRIVATE)

    /** 방송 방식: flint(플린트 2 공유기 안 서버) 또는 taebeullit(아이피타임 방식 — 이 기기가 서버, 아이피타임 공유기에 랜선으로 이음)
     *  1.7.0 (261021-B15, 이사장님 승인) 처음값을 아이피타임으로 — 플린트 2가 오기 전이라 지금 가진 아이피타임 A1004NS 로 방송 */
    fun bangsik(ctx: Context): String = "flint"   // 1.14.0 (이사장님 결정 2026-11-03) 아이피타임 방식을 뺌 — 언제나 플린트 2
    /** 1.14.0 이 기기는 무대 현장음 폰인가 */
    fun hyeonPon(ctx: Context) = pref(ctx).getBoolean("hyeon_pon", false)
    fun hyeonPonDugi(ctx: Context, v: Boolean) { pref(ctx).edit().putBoolean("hyeon_pon", v).apply() }
    @Volatile var pdBeonho = ""   // 1.14.0 공유기가 알려 준 피디 번호
    /** 1.14.0 송출 시작(큐) — 공유기에 세 번까지 알림 */
    fun kyuBonaegi(ctx: Context, v: Boolean): Boolean {
        for (i in 1..3) {
            if (mutgi(ctx, "/cue?v=" + (if (v) "1" else "0") + "&k=" + pdBeonho) != null) return true
            try { Thread.sleep(500) } catch (_: InterruptedException) { }
        }
        return false
    }
    fun bangsikBakkugi(ctx: Context, b: String) { pref(ctx).edit().putString("bangsik", b).apply() }
    fun flintInga(ctx: Context) = bangsik(ctx) == "flint"
    /** 1.7.0 공유기 이름(첫 화면·도움말·현장 점검에 씀) */
    fun gongyugiIreum(ctx: Context) = "플린트 2"

    /** 1.16.0 (261105-B26, 새방클, 이사장님 승인) 플을 못 찾을 때 어디서 막혔는지 — (기록용 낱말, 들려 드릴 말) */
    fun wae(ctx: Context): Pair<String, String> {
        val cm = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        if (mang(ctx) != null) return "seobeo_mudap" to "방송 와이파이에는 붙었는데 방송 서버가 답하지 않습니다. 플린트 2가 켜진 지 1분이 안 되었으면 잠시 뒤 다시 살피기를 누르십시오. 그래도 답이 없으면 플린트 2 전원을 껐다 켜십시오. 처음 쓰는 플린트 2면 더 보기의 플린트 2 준비하기를 먼저 하십시오."
        try {
            val wm = ctx.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            if (!wm.isWifiEnabled) return "wifi_kkeojim" to "이 기기의 와이파이가 꺼져 있습니다. 와이파이를 켜고 " + SSID + " 에 붙이십시오."
            @Suppress("DEPRECATION")
            for (n in cm.allNetworks) {
                val nc = cm.getNetworkCapabilities(n) ?: continue
                if (nc.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) || nc.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET))
                    return "dareun_wifi" to "이 기기가 방송 공유기가 아닌 다른 와이파이나 랜에 붙어 있습니다. 와이파이 다시 붙기를 누르시면 앱이 " + SSID + " 에 붙습니다. 폰이 연결을 물으면 연결을 누르십시오."
            }
        } catch (_: Exception) { }
        return "wifi_eopseum" to "이 기기가 어느 공유기에도 붙어 있지 않습니다. 플린트 2가 켜져 있는지 보시고, 와이파이 다시 붙기를 누르십시오. 폰이 연결을 물으면 연결을 누르십시오."
    }

    private var wifiCb: ConnectivityManager.NetworkCallback? = null
    /** 1.16.0 방송 와이파이에 저절로 붙기 — 안드로이드 10 이상. 폰이 연결할지 물을 수 있음 */
    fun wifiButgi(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < 29) return false
        return try {
            val ac = ctx.applicationContext
            if (!pref(ac).getBoolean("wifi_deungrok", false)) {
                val wm = ac.getSystemService(Context.WIFI_SERVICE) as WifiManager
                val r = wm.addNetworkSuggestions(listOf(WifiNetworkSuggestion.Builder().setSsid(SSID).build()))
                if (r == WifiManager.STATUS_NETWORK_SUGGESTIONS_SUCCESS || r == WifiManager.STATUS_NETWORK_SUGGESTIONS_ERROR_ADD_DUPLICATE)
                    pref(ac).edit().putBoolean("wifi_deungrok", true).apply()
            }
            val cm = ac.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            wifiCb?.let { try { cm.unregisterNetworkCallback(it) } catch (_: Exception) { } }
            val req = android.net.NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .setNetworkSpecifier(android.net.wifi.WifiNetworkSpecifier.Builder().setSsid(SSID).build())
                .build()
            val cb = object : ConnectivityManager.NetworkCallback() { }
            cm.requestNetwork(req, cb)
            wifiCb = cb
            true
        } catch (_: Exception) { false }
    }

    /** 1.16.0 방송 전에도 설정을 바꿀 수 있게 공유기에 피디 번호를 물음(공유기 1.9.0부터) */
    fun pdMutgi(ctx: Context): Boolean {
        if (pdBeonho.isNotEmpty()) return true
        return try {
            val s = yeonggyeol(ctx, IP, SORI, 3000)
            s.soTimeout = 3000
            s.getOutputStream().write(("PDKEY " + yeolsoe(ctx).ifEmpty { "-" } + "\n").toByteArray())
            val j = s.getInputStream().bufferedReader().readLine() ?: ""
            s.close()
            val k = j.trim().split(" ")
            if (k.size >= 3 && k[0] == "OK") { pdBeonho = k[2]; true } else false
        } catch (_: Exception) { false }
    }
    fun yeolsoe(ctx: Context): String = pref(ctx).getString("flint_yeolsoe", "") ?: ""

    /** 1.13.0 (261104-B23) 플린트 2 주소대인가 — 플은 192.168.8~11 번대를 줌(9 번대를 몰라 말없이 아이피타임으로 빠졌음) */
    fun peulJuso(host: String) = host.startsWith("192.168.8.") || host.startsWith("192.168.9.") || host.startsWith("192.168.10.") || host.startsWith("192.168.11.")

    /** 공유기 쪽 망 — 주소가 192.168.8.0~11.255 인 망(와이파이든 랜이든) */
    fun mang(ctx: Context): Network? {
        val cm = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        try {
            @Suppress("DEPRECATION")
            for (n in cm.allNetworks) {
                val lp = cm.getLinkProperties(n) ?: continue
                for (la in lp.linkAddresses) {
                    val a = la.address.hostAddress ?: continue
                    if (a.startsWith("192.168.8.") || a.startsWith("192.168.9.") || a.startsWith("192.168.10.") || a.startsWith("192.168.11.")) return n
                }
            }
        } catch (_: Exception) { }
        return null
    }

    private fun yeonggyeol(ctx: Context, host: String, port: Int, ttae: Int): Socket {
        val n = mang(ctx)
        val s = n?.socketFactory?.createSocket() ?: Socket()
        s.connect(InetSocketAddress(host, port), ttae)
        return s
    }

    /** 공유기 안 서버에 묻기 — 공유기 쪽 망으로만 */
    fun mutgi(ctx: Context, gil: String, ttae: Int = 3000): String? = try {
        val n = mang(ctx)
        val u = URL("http://$IP:$WEB$gil")
        val c = (n?.openConnection(u) ?: u.openConnection()) as HttpURLConnection
        c.connectTimeout = ttae; c.readTimeout = ttae; c.useCaches = false
        val t = if (c.responseCode == 200) c.inputStream.bufferedReader().readText() else null
        c.disconnect(); t
    } catch (_: Exception) { null }

    /** 261107 (이사장님 승인) 공유기에 설정을 넘김 — 본문 JSON, 피디 번호 확인. 번호·비밀번호를 주소에 싣지 않음 */
    fun seoljeong(ctx: Context, mom: org.json.JSONObject): String? = try {
        if (!pdMutgi(ctx)) null else {
            val n = mang(ctx)
            val u = URL("http://$IP:$WEB/seoljeong?k=$pdBeonho")
            val c = (n?.openConnection(u) ?: u.openConnection()) as HttpURLConnection
            c.connectTimeout = 4000; c.readTimeout = 4000; c.useCaches = false
            c.requestMethod = "POST"; c.doOutput = true
            c.setRequestProperty("Content-Type", "application/json")
            c.outputStream.use { it.write(mom.toString().toByteArray(Charsets.UTF_8)) }
            val t = if (c.responseCode == 200) c.inputStream.bufferedReader().readText() else null
            c.disconnect(); t
        }
    } catch (_: Exception) { null }
    /** 261107 송출 앱에 등록된 현장영상해설사 번호를 공유기에 넘겨 기억시킴 */
    fun beonhoNeomgigi(ctx: Context) {
        val b = Inteonet.jeonhwa(ctx)
        if (b.length >= 10) seoljeong(ctx, org.json.JSONObject().put("beonho", b))
    }

    /** 해설 소리를 공유기로 보내는 일꾼 — 끊기면 2초마다 다시 붙음 */
    class Bonaegi(private val ctx: Context, private val hyeon: Boolean = false) {   // 1.14.0 hyeon: 무대 현장음 폰
        private val jul = ArrayBlockingQueue<ByteArray>(50)   // 5초까지 쌓아 둠
        private val julOpus = ArrayBlockingQueue<ByteArray>(250)   // 1.10.0 (261026-B20) 오푸스(시험) 덩이 — 5초까지
        @Volatile private var kkol2 = false   // 1.10.0 공유기가 BYOD2 꼴(종류+길이)을 받아들였는가
        @Volatile private var dolgo = false
        private var il: Thread? = null
        private var salpim: Thread? = null
        private var sk: Socket? = null

        fun neoki(b: ByteArray) { if (!jul.offer(b)) { jul.poll(); jul.offer(b) } }
        /** 1.10.0 오푸스 한 덩이 — 공유기가 BYOD2 꼴을 받아들였을 때만 쌓음(옛 공유기면 버림) */
        fun neokiOpus(p: ByteArray) { if (!kkol2) return; if (!julOpus.offer(p)) { julOpus.poll(); julOpus.offer(p) } }
        private fun teul2(t: Int, b: ByteArray): ByteArray {
            val o = ByteArray(b.size + 3)
            o[0] = t.toByte(); o[1] = ((b.size shr 8) and 0xFF).toByte(); o[2] = (b.size and 0xFF).toByte()
            System.arraycopy(b, 0, o, 3, b.size)
            return o
        }

        private var buteotda = false   // 1.16.1 이번 방송에서 공유기에 붙은 적 있는가

        fun sijak() {
            dolgo = true
            buteotda = false; neomHal = false; Bang.neomgyeoMul = ""
            il = Thread({ dolgi() }, "byod-flint-bonae").apply { isDaemon = true; start() }
            salpim = Thread({ salpigi() }, "byod-flint-salpim").apply { isDaemon = true; start() }
            if (!hyeon) Thread({ seokkimDolgi() }, "byod-flint-seokkim").apply { isDaemon = true; start() }
        }

        fun meomchugi() {
            dolgo = false
            try { sk?.close() } catch (_: Exception) { }
            il?.interrupt(); salpim?.interrupt()
            bonaenda = false
        }

        /** 1.14.0 현장음이 있으면 공유기가 섞은 소리(갈래 8)를 받아 인터넷 방송으로. 끊기면 이 기기 소리로 돌아감 */
        private fun seokkimDolgi() {
            while (dolgo) {
                if (!Bang.hyeonIssum || !Bang.songchul) { Bang.seokkimBatneun = false; try { Thread.sleep(1000) } catch (_: InterruptedException) { }; continue }
                var so: Socket? = null
                try {
                    val s = yeonggyeol(ctx, IP, WEB, 3000); so = s
                    s.soTimeout = 3000
                    val o = s.getOutputStream(); o.write("GET /stream?gal=8 HTTP/1.0\r\n\r\n".toByteArray()); o.flush()
                    val i = s.getInputStream()
                    var jul = 0
                    while (jul < 2) {   // 머리 건너뛰기 — 빈 줄까지
                        val c = i.read()
                        if (c < 0) throw java.io.EOFException()
                        if (c == 10) jul++ else if (c != 13) jul = 0
                    }
                    val b = ByteArray(1600)
                    while (dolgo && Bang.hyeonIssum && Bang.songchul) {
                        val n = i.read(b)
                        if (n < 0) break
                        if (n > 0) { Bang.seokkimBatneun = true; Inteonet.neoki(b.copyOf(n)) }
                    }
                } catch (_: Exception) {
                } finally {
                    Bang.seokkimBatneun = false
                    try { so?.close() } catch (_: Exception) { }
                }
                try { Thread.sleep(1000) } catch (_: InterruptedException) { }
            }
        }

        // 1.16.5 (261116-B37, 새방클, 대표님 승인 261116) 송출 앱이 플에 붙었는지·거절당했는지를 이용 기록에 남김(바뀔 때만, 2초마다 다시 붙어도 쌓이지 않게) —
        // 11-16 녹음이 통째로 안 남았을 때 까닭을 찾을 길이 없었음
        private var girokSangtae = ""
        private fun butgiGirok(sangtae: String, mal: String = "") {
            if (sangtae == girokSangtae) return
            girokSangtae = sangtae
            Girok.namgi("flint_" + sangtae, mapOf("mal" to mal.take(80), "hyeon" to hyeon, "songchul" to Bang.songchul))
        }

        private fun dolgi() {
            var allyeotda = ""
            while (dolgo) {
                try {
                    val s = yeonggyeol(ctx, IP, SORI, 4000)
                    s.tcpNoDelay = true
                    s.soTimeout = 5000
                    sk = s
                    val o: OutputStream = s.getOutputStream()
                    val i: InputStream = s.getInputStream()
                    val ireum = (Build.MODEL ?: "방송기기").replace(" ", "")
                    // 1.3.0 행사 이름·현장영상해설사·이 기기 시각을 함께 보냄(공유기는 현장에서 시계를 맞출 길이 없음)
                    val p = ctx.getSharedPreferences("byod", Context.MODE_PRIVATE)
                    fun kan(k: String) = (p.getString(k, "") ?: "").replace("\t", " ").replace("\n", " ").trim()
                    // 1.10.0 (261026-B20) 오푸스(시험)를 켜 두셨고 이 폰이 만들 수 있으면 끝에 「2」(BYOD2 꼴로 보내겠다) — 옛 공유기는 이 칸을 보지 않음
                    val opusHal = OpusSori.on(ctx) && OpusSori.doena()
                    if (hyeon) o.write(("HYEON " + yeolsoe(ctx).ifEmpty { "-" } + " " + ireum + "\n").toByteArray(Charsets.UTF_8))
                    else o.write(("BYOD " + yeolsoe(ctx).ifEmpty { "-" } + " " + ireum + "\t" + kan("haengsa_jemok") + "\t" + kan("haeseolsa") + "\t" +
                        (System.currentTimeMillis() / 1000.0) + (if (opusHal) "\t2" else "\t-") + (if (Bang.songchul) "\t-" else "\tq") + (if (neomHal) "\tneom" else "\tmut") + "\n").toByteArray(Charsets.UTF_8))   // 1.14.0 q: 송출 시작 전
                    o.flush()
                    val dap = StringBuilder()
                    while (true) { val ch = i.read(); if (ch < 0 || ch == '\n'.code) break; dap.append(ch.toChar()) }
                    // 1.16.1 (261106-B27, 이사장님 승인) 다른 기기가 방송 중 — 앞서 보내던 기기면 교대된 것이니 멈추고, 새로 시작하면 넘겨받을지 물음
                    if (dap.toString().startsWith("BAPPEUM")) {
                        val nm = dap.toString().removePrefix("BAPPEUM").trim()
                        butgiGirok("geojeol", "다른 기기 방송 중: " + nm)   // 1.16.5
                        try { s.close() } catch (_: Exception) { }
                        if (buteotda) {
                            val ac = ctx.applicationContext
                            android.os.Handler(android.os.Looper.getMainLooper()).post { ByodService.kkeugi(ac) }
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ Bang.jalmot = nm + " 기기가 방송을 넘겨받아 이 기기는 방송을 멈췄습니다."; Bang.allyeo() }, 900)
                            return
                        }
                        Bang.neomgyeoMul = nm; Bang.allyeo()
                        while (dolgo && !neomHal) Thread.sleep(300)
                        Bang.neomgyeoMul = ""
                        continue
                    }
                    if (!dap.startsWith("OK")) { butgiGirok("geojeol", dap.toString().take(40)); throw IllegalStateException("열쇠") }   // 1.16.5
                    butgiGirok("butum", dap.toString().trim())   // 1.16.5
                    if (!hyeon) buteotda = true   // 1.16.1
                    dap.trim().split(" ").filter { it.isNotEmpty() }.getOrNull(2)?.let { pdBeonho = it }   // 1.14.0
                    // 공유기 1.5.0 부터는 받아들이면 대답 끝에 「 2」를 붙임(OK 판 피디번호 2)
                    val k2 = opusHal && dap.trim().split(" ").filter { it.isNotEmpty() }.let { it.size >= 3 && it.last() == "2" }
                    jul.clear(); julOpus.clear()
                    kkol2 = k2
                    bonaenda = true
                    if (Bang.jalmot.startsWith("공유기")) Bang.jalmot = ""
                    allyeotda = ""
                    Bang.allyeo()
                    if (!k2) {
                        while (dolgo) {
                            val b = jul.poll(2, TimeUnit.SECONDS) ?: continue
                            o.write(b)
                            o.flush()
                        }
                    } else {
                        while (dolgo) {   // 1.10.0 BYOD2 꼴 — 오푸스 덩이를 먼저 다 보내고, 뮤 조각은 20밀리초까지 기다려 봄
                            var op = julOpus.poll()
                            while (op != null) { o.write(teul2(2, op)); op = julOpus.poll() }
                            val b = jul.poll(20, TimeUnit.MILLISECONDS)
                            if (b != null) o.write(teul2(1, b))
                            o.flush()
                        }
                    }
                } catch (_: InterruptedException) {
                } catch (e: Exception) {
                    bonaenda = false
                    kkol2 = false
                    val m = if (mang(ctx) == null) "공유기: 플린트 2 와이파이(" + SSID + ")나 랜선에 붙지 않았습니다. 이 기기를 공유기에 붙이십시오."
                            else if (e.message == "열쇠") "공유기: 방송 서버가 이 기기를 받지 않습니다. 더 보기의 플린트 2 준비하기를 다시 하십시오."
                            else "공유기: 방송 서버에 닿지 않습니다. 공유기 전원을 확인하고, 처음 쓰는 공유기면 더 보기의 플린트 2 준비하기를 하십시오."
                    if (e.message != "열쇠") butgiGirok("mot_dateum", (e.javaClass.simpleName + " " + (e.message ?: "")).trim())   // 1.16.5
                    if (m != allyeotda) { allyeotda = m; Bang.jalmot = m; Bang.allyeo() }
                } finally {
                    try { sk?.close() } catch (_: Exception) { }
                }
                if (dolgo) try { Thread.sleep(2000) } catch (_: InterruptedException) { }
            }
        }

        /** 3초마다 듣는 분 수·도움 요청을 공유기에 물음 */
        private fun salpigi() {
            var yseq = -1
            while (dolgo) {
                val t = mutgi(ctx, "/status")
                if (t != null) {
                    try {
                        val j = org.json.JSONObject(t)
                        dapTtae = System.currentTimeMillis()
                        Bang.hyeonIssum = j.optBoolean("hyeon")   // 1.14.0
                        seobeoPan = j.optString("pan"); mp3 = j.optBoolean("mp3"); ttuigi = j.optString("ttuigi")
                        j.optString("haengsa").let { if (it.isNotEmpty()) haengsaJigeum = it }   // 1.9.0 (261024-B17) 무대 영상 녹화
                        val su = j.optInt("n")
                        if (su != Bang.deutnunSu) { Bang.deutnunSu = su; Bang.allyeo() }
                        val ys = j.optInt("yseq")
                        if (yseq < 0) yseq = ys
                        else if (ys != yseq) {
                            val m = mutgi(ctx, "/yocheong_mokrok")
                            if (m != null) {
                                val l = org.json.JSONObject(m).optJSONArray("mokrok")
                                val sae = ys - yseq
                                if (l != null) for (k in maxOf(0, l.length() - sae) until l.length()) {
                                    val y = l.getJSONObject(k)
                                    Bang.yocheong.add(Bang.Yocheong(y.optLong("t") * 1000, y.optString("n"), y.optString("k")))
                                }
                                while (Bang.yocheong.size > 200) Bang.yocheong.removeAt(0)
                                Bang.yocheongSeq++
                                Bang.allyeo()
                            }
                            yseq = ys
                        }
                    } catch (_: Exception) { }
                }
                try { Thread.sleep(3000) } catch (_: InterruptedException) { return }
            }
        }
    }
}
