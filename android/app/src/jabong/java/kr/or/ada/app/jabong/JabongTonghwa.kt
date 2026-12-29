// 안드로이드 자봉 — 긴급통화 통화: 길눈님(받는 쪽) 화상통화 (2.3.0, 빌드 261002-J1 — 아이폰 JabongTonghwa.swift 2.1.0과 같음)
// 길손님 길눈 앱이 뒤 카메라 영상과 말소리를 보내고(offer), 길눈님은 말소리로 답함(answer).
// 신호는 나스 rel.php sig_put·sig_get, 길은 나스 턴 서버 — 길눈 앱(GinGeup)과 짝.
// 통화 중에는 길눈 말소리를 내지 않음(대표님 지시). 15초 넘는 통화 끝에 고맙다는 말.
// 이어폰이 없으면 스피커로(아이폰이 수화기 대신 스피커로 돌리는 것과 같음). 통화 중에는 화면이 꺼지지 않게(화면이 맡음).
package kr.or.ada.app.jabong

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import kr.or.ada.app.gilnun.Chatgi
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.IceJuso
import kr.or.ada.app.gilnun.Jeomjido
import kr.or.ada.app.gilnun.Sori
import org.json.JSONArray
import org.json.JSONObject
import org.webrtc.AudioSource
import org.webrtc.DataChannel
import org.webrtc.DefaultVideoDecoderFactory
import org.webrtc.DefaultVideoEncoderFactory
import org.webrtc.EglBase
import org.webrtc.IceCandidate
import org.webrtc.MediaConstraints
import org.webrtc.MediaStream
import org.webrtc.PeerConnection
import org.webrtc.PeerConnectionFactory
import org.webrtc.RTCStatsCollectorCallback
import org.webrtc.RendererCommon
import org.webrtc.RtpReceiver
import org.webrtc.SdpObserver
import org.webrtc.SessionDescription
import org.webrtc.SurfaceViewRenderer
import org.webrtc.VideoTrack
import org.webrtc.audio.JavaAudioDeviceModule
import java.util.concurrent.Executors

object JabongTonghwa {
    private const val REL = "/eyec/rel.php"
    private val main = Handler(Looper.getMainLooper())
    private val il = Executors.newSingleThreadExecutor()
    private val sinhoIl = Executors.newSingleThreadExecutor()   // 신호 보내기 — 차례가 섞이지 않게 하나씩

    var tonghwaJung = false; private set
    var iEojim = false; private set
    var geul = ""; private set
    var mok = ""; private set
    /** 형편이 바뀌면 화면이 채움 — 통화 화면 띄우기·닫기 */
    var byeonhwa: (() -> Unit)? = null
    /** 글만 바뀌면(화면 전체를 다시 그리지 않음) */
    var geulByeonhwa: (() -> Unit)? = null

    /** 자봉 2.26.0 (261017-A22, 이사장님 승인 2026-10-17) 길손님이 보내는 자리를 5초마다 받아 보임(웹 길눈 jari_nanum.js 1.1에서 옮김, 아이폰 자봉 2.25.0과 같음) */
    var jariGeul = ""; private set
    var jariLa = 0.0; private set
    var jariLo = 0.0; private set
    var jariIsseum = false; private set
    var jariByeonhwa: (() -> Unit)? = null
    private var jariMal = ""
    private var jariMalTtae = 0L
    private val jariR = object : Runnable {
        override fun run() {
            if (!tonghwaJung || room.isEmpty()) return
            jariBatda()
            main.postDelayed(this, 5000)
        }
    }

    private var ctx: Context? = null
    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 받기에서 지금 통화 중인 방을 알 수 있게 읽기만 엶 */
    var room = ""
        private set
    private var pc: PeerConnection? = null
    private var factory: PeerConnectionFactory? = null
    private var egl: EglBase? = null
    private var aSrc: AudioSource? = null
    private var yeongsang: VideoTrack? = null
    private var hwamyeon: SurfaceViewRenderer? = null
    private var sigN = 0
    private var sigMutneun = false
    private var sijakT = 0L
    private var sorijariBakkum = false
    // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 잇는 동안 지킴 — 길손님의 제안(offer)이 30초 안에 오지 않거나, 나스에서 방이 닫혔거나 다른 분 것이 되면
    // 통화 화면에 갇히지 않게 "연결되지 않았습니다."로 닫음(길눈은 hangup 만 보내고 bye 를 못 보낼 때가 있음). 아이폰과 같음
    private var offerOm = false
    @Volatile private var jindoMutneun = false
    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 지킴으로 닫을 때 마지막에 할 말(없으면 빈 글) — 옛 motIeum 을 넓힘(아이폰과 같음) */
    private var kkeutMal = ""
    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 참이면 닫을 때 길눈에 끊었다는 신호(bye)를 보내지 않음 —
     *  다른 분이 받은 방이거나 길눈이 이미 닫은 방이면, 내 bye 가 진짜 통화를 끊어 버리던 일(아이폰과 같음) */
    private var byeEopsi = false
    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 이어진 뒤에도 통화 내내 3초마다 지킴(아이폰과 같음) */
    private val jikimR = object : Runnable {
        override fun run() {
            if (!tonghwaJung || room.isEmpty()) return
            jikim()
            if (tonghwaJung) main.postDelayed(this, 3000)
        }
    }

    /** 1초마다 신호 받기 */
    private val sigR = object : Runnable {
        override fun run() {
            if (pc == null || room.isEmpty()) return
            sigPoll()
            main.postDelayed(this, 1000)
        }
    }

    private fun geulBakkum(t: String) {
        geul = t
        geulByeonhwa?.invoke()
    }

    fun sijak(c: Context, room0: String, mok0: String) {
        kkeunki(false)
        ctx = c.applicationContext
        room = room0
        mok = mok0
        tonghwaJung = true
        iEojim = false
        sijakT = System.currentTimeMillis()
        geul = "길손님과 연결 중입니다."
        Sori.meomchugi()
        Sori.tonghwaJung = true
        JabongDaegiService.tonghwa(c.applicationContext, true)   // 2.516.10 통화 동안 「마이크 씀」을 밝힘 — 다른 앱을 열어도 목소리가 끊기지 않게(이사장님 12-27 21시 45분)
        val f = factoryJunbi(c.applicationContext)
        if (f == null) { geul = "통화를 열지 못했습니다."; byeonhwa?.invoke(); kkeunki(true); return }
        val ice = IceJuso.servers()   // 자봉 2.5.0 나스 설정 쪽지에서(길눈 GinGeup.kt 의 IceJuso)
        val cfg = PeerConnection.RTCConfiguration(ice).apply {
            sdpSemantics = PeerConnection.SdpSemantics.UNIFIED_PLAN
            continualGatheringPolicy = PeerConnection.ContinualGatheringPolicy.GATHER_CONTINUALLY
        }
        val p = try { f.createPeerConnection(cfg, Jikkim()) } catch (x: Throwable) { null }
        if (p == null) {
            geul = "통화를 열지 못했습니다."
            byeonhwa?.invoke()
            kkeunki(true)
            return
        }
        pc = p
        sorijariKyeogi()
        try {
            val a0 = f.createAudioSource(MediaConstraints())
            aSrc = a0
            p.addTrack(f.createAudioTrack("a1", a0), listOf("s1"))
        } catch (x: Throwable) {
            Girok.namgi("jabong_tonghwa_oryu", mapOf("dan" to "track", "e" to (x.message ?: "")))
        }
        sigN = 0
        sigMutneun = false
        main.removeCallbacks(sigR)
        main.postDelayed(sigR, 1000)
        // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 잇는 동안, 그리고 이어진 뒤에도 통화 내내 3초마다 지킴
        offerOm = false
        jindoMutneun = false
        kkeutMal = ""
        byeEopsi = false
        main.removeCallbacks(jikimR)
        main.postDelayed(jikimR, 3000)
        jariIsseum = false; jariGeul = "길손님 자리를 기다리는 중입니다."; jariMal = ""; jariMalTtae = 0L   // 자봉 2.26.0
        main.removeCallbacks(jariR)
        main.postDelayed(jariR, 2000)
        byeonhwa?.invoke()
    }

    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 통화 내내 지킴 — a=jindo 에 내 열쇠(k)를 실어 나스가 "받은 분이 살아 있다"고 알게 함
     *  (나스는 25초 동안 소식이 없으면 받은 분을 지워 다른 자봉 폰이 진행 중인 통화로 울렸음).
     *  방이 지워졌으면(sal 거짓 — 길눈이 마침) 곧바로 닫고, 다른 분 것이 되었으면 끊었다는 신호 없이 말없이 닫음(아이폰과 같음) */
    private fun jikim() {
        if (!iEojim) {
            val jinan = (System.currentTimeMillis() - sijakT) / 1000
            // 제안이 30초 안에 안 오거나, 왔어도 45초가 되도록 이어지지 않으면(길눈은 받은 뒤 40초에 그만둠) 닫음
            if ((!offerOm && jinan >= 30) || jinan >= 45) { motIeumKkeut(); return }
        }
        if (jindoMutneun) return
        jindoMutneun = true
        val r = room
        val naK = JabongDaegi.k
        val ieo = if (iEojim) "1" else "0"   // 2.508.0 (이사장님 12-18 14시 50분) 연결된 때부터 실적 장부에 셈
        il.execute {
            val t = JbTongsin.getText(REL, mapOf("a" to "jindo", "room" to r, "k" to naK, "ieo" to ieo), 8000)
            val j = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post {
                jindoMutneun = false
                if (j == null || r != room || !tonghwaJung) return@post
                val sal = when (val v = j.opt("sal")) { is Boolean -> v; is Number -> v.toInt() != 0; else -> true }
                val takenK = if (j.isNull("takenK")) "" else j.optString("takenK", "").trim()
                if (takenK.isNotEmpty() && takenK != naK) {
                    // 다른 분이 받은 방 — 그분의 통화를 끊지 않게 신호 없이 닫음
                    if (iEojim) jikimKkeut("연결이 끝났습니다.", "", false, "nam")
                    else jikimKkeut("다른 분이 먼저 받으셨습니다.", "다른 분이 먼저 받으셨습니다.", false, "nam")
                } else if (!sal) {
                    // 방이 지워짐 — 이어진 뒤면 길손님이 마치신 것, 잇는 중이면 길손님이 그만두신 것(이미 닫힌 방이니 신호 없이)
                    if (iEojim) jikimKkeut("길손님이 통화를 마쳤습니다.", "", false, "kkeut")
                    else jikimKkeut("연결되지 않았습니다.", "연결되지 않았습니다.", false, "eopseum")
                }
            }
        }
    }

    private fun motIeumKkeut() {
        Girok.namgi("jabong_mot_ieum", mapOf("offer" to offerOm, "android" to true))
        jikimKkeut("연결되지 않았습니다.", "연결되지 않았습니다.", true, "sigan")
    }

    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 지킴으로 닫음 — bye 가 거짓이면 길눈에 끊었다는 신호를 보내지 않음(아이폰과 같음) */
    private fun jikimKkeut(g: String, mal: String, bye: Boolean, why: String) {
        main.removeCallbacks(jikimR)
        if (!tonghwaJung) return
        kkeutMal = mal
        byeEopsi = !bye
        geulBakkum(g)
        Girok.namgi("jabong_jikim_kkeut", mapOf("why" to why, "ieojim" to iEojim, "android" to true))
        kkeutnaegi()
    }

    private fun factoryJunbi(c: Context): PeerConnectionFactory? {
        factory?.let { return it }
        return try {
            PeerConnectionFactory.initialize(PeerConnectionFactory.InitializationOptions.builder(c).createInitializationOptions())
            val e = EglBase.create()
            egl = e
            val adm = JavaAudioDeviceModule.builder(c)
                .setUseHardwareAcousticEchoCanceler(true)
                .setUseHardwareNoiseSuppressor(true)
                .createAudioDeviceModule()
            val f = PeerConnectionFactory.builder()
                .setAudioDeviceModule(adm)
                .setVideoEncoderFactory(DefaultVideoEncoderFactory(e.eglBaseContext, true, true))
                .setVideoDecoderFactory(DefaultVideoDecoderFactory(e.eglBaseContext))
                .createPeerConnectionFactory()
            factory = f
            f
        } catch (x: Throwable) {
            Girok.namgi("jabong_tonghwa_oryu", mapOf("dan" to "factory", "e" to (x.message ?: "")))
            null
        }
    }

    // MARK: 길손님 카메라 화면 — 통화 화면이 붙이고 뗌

    private var moyangBi = 0.0   // 2.516.17 마지막으로 남긴 영상 모양(가로÷세로)
    fun hwamyeonBuchigi(v: SurfaceViewRenderer) {
        if (hwamyeon === v) return
        moyangBi = 0.0   // 2.516.17 폰을 돌려 화면이 새로 붙으면 다시 남김
        hwamyeonTteoki()
        val e = egl ?: return
        try {
            // 2.516.17 (할일장 대클 20번, 이사장님 12-28 22시 16분 「1,2 모두」, 아이폰과 같음) 받은 영상이 가로인지, 받는 폰을 가로로 들었는지, 「가로로 돌리시면」 문구가 나왔는지를 숫자로만 남김
            v.init(e.eglBaseContext, object : RendererCommon.RendererEvents {
                override fun onFirstFrameRendered() {}
                override fun onFrameResolutionChanged(w: Int, h: Int, rot: Int) {
                    if (w <= 0 || h <= 0) return
                    val bi = if (rot == 90 || rot == 270) h.toDouble() / w else w.toDouble() / h
                    main.post {
                        if (Math.abs(bi - moyangBi) < 0.05) return@post
                        moyangBi = bi
                        val ponGaro = v.context.resources.configuration.orientation == android.content.res.Configuration.ORIENTATION_LANDSCAPE
                        Girok.namgi("jabong_yeongsang_moyang", mapOf("bi" to Math.round(bi * 100) / 100.0, "yeongsang_garo" to (bi > 1), "pon_garo" to ponGaro, "mungu" to !ponGaro))
                    }
                }
            })
            v.setScalingType(RendererCommon.ScalingType.SCALE_ASPECT_FIT)
            v.setEnableHardwareScaler(true)
            hwamyeon = v
            yeongsang?.addSink(v)
        } catch (x: Throwable) {
            Girok.namgi("jabong_tonghwa_oryu", mapOf("dan" to "hwamyeon", "e" to (x.message ?: "")))
        }
    }

    fun hwamyeonTteoki() {
        val v = hwamyeon ?: return
        hwamyeon = null
        try { yeongsang?.removeSink(v) } catch (x: Throwable) {}
        try { v.release() } catch (x: Throwable) {}
    }

    private fun yeongsangBatda(t: VideoTrack) {
        if (yeongsang === t) return
        val h = hwamyeon
        if (h != null) try { yeongsang?.removeSink(h) } catch (x: Throwable) {}
        yeongsang = t
        if (h != null) try { t.addSink(h) } catch (x: Throwable) {}
    }

    /** 통화 끊기(길눈님이 누름) */
    fun kkeutnaegi() { kkeunki(true) }

    /** 통화를 정리. bonaegi 면 길손님 쪽에 끊었다고 알림 */
    fun kkeunki(bonaegi: Boolean) {
        if (!tonghwaJung) return
        ctx?.let { JabongDaegiService.tonghwa(it, false) }   // 2.516.10
        if (bonaegi && !byeEopsi) sigPut(JSONObject().put("t", "bye"))   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 남의 통화·닫힌 방이면 보내지 않음
        val gil = (System.currentTimeMillis() - sijakT) / 1000
        val eojeotna = iEojim
        main.removeCallbacks(sigR)
        main.removeCallbacks(jikimR)
        main.removeCallbacks(jariR); jariIsseum = false; jariGeul = ""   // 자봉 2.26.0
        hwamyeonTteoki()
        yeongsang = null
        try { pc?.dispose() } catch (x: Throwable) {}
        pc = null
        try { aSrc?.dispose() } catch (x: Throwable) {}
        aSrc = null
        sorijariDoedollim()
        tonghwaJung = false
        iEojim = false
        Sori.tonghwaJung = false
        Girok.namgi("jabong_tonghwa_kkeut", mapOf("chou" to gil.toInt(), "ieojim" to eojeotna))
        if (eojeotna && gil > 15) {
            val b = JabongDaegi.byeol
            Sori.mal("고맙습니다. ${if (b.isEmpty()) "" else "$b 님, "}오늘 덕분에 한 분이 길을 찾았습니다.")
        }
        if (kkeutMal.isNotEmpty()) {
            Sori.mal(kkeutMal)   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09)
            kkeutMal = ""
        }
        byeEopsi = false
        room = ""
        byeonhwa?.invoke()
    }

    // MARK: 자봉 2.26.0 (261017-A22, 이사장님 승인 2026-10-17) 길손님 자리 받기 — 주소·국가지점번호·바라보는 쪽(시계 방향)·빠르기·지도
    private fun jariBatda() {
        val r = room
        il.execute {
            val t = JbTongsin.getText(REL, mapOf("a" to "jariget", "room" to r), 8000) ?: return@execute
            val o = try { JSONObject(t) } catch (x: Exception) { return@execute }
            val j = o.optJSONObject("jari") ?: return@execute
            fun su(k: String): Double? = j.opt(k)?.toString()?.toDoubleOrNull()
            val la = su("la") ?: return@execute
            val lo = su("lo") ?: return@execute
            val jigeum = o.opt("now")?.toString()?.toDoubleOrNull() ?: (System.currentTimeMillis() / 1000.0)
            val chu = maxOf(0, (jigeum - (su("t") ?: jigeum)).toInt())
            val acc = su("acc") ?: 0.0
            val bang = su("bang") ?: -1.0
            val sok = su("sok") ?: 0.0
            val jj = j.optString("jj", "")
            main.post {
                if (r != room || !tonghwaJung) return@post
                val olmgim = if (jariIsseum) geori(jariLa, jariLo, la, lo) else 999.0
                fun chaeum() {
                    jariLa = la; jariLo = lo; jariIsseum = true
                    jariGeul = jariMun(jariMal, jj, bang, sok, acc, chu)
                    jariByeonhwa?.invoke()
                }
                if (jariMal.isEmpty() || olmgim > 30 || System.currentTimeMillis() - jariMalTtae > 30000) {
                    Chatgi.jarimalJson(la, lo) { m ->
                        main.post {
                            if (r != room || !tonghwaJung) return@post
                            val mm = m?.optString("mal", "") ?: ""
                            if (mm.isNotEmpty() && mm != jariMal) { jariMal = mm; jariMalTtae = System.currentTimeMillis() }
                            chaeum()
                        }
                    }
                } else chaeum()
            }
        }
    }

    private fun geori(a1: Double, o1: Double, a2: Double, o2: Double): Double {
        val d = FloatArray(1)
        android.location.Location.distanceBetween(a1, o1, a2, o2, d)
        return d[0].toDouble()
    }

    /** 바라보는 쪽은 지도 위쪽(북쪽)을 12시로 둔 시계 방향 */
    private fun jariMun(juso: String, jj: String, bang: Double, sok: Double, acc: Double, chu: Int): String {
        val l = mutableListOf(if (juso.isEmpty()) "길손님 자리를 받았습니다." else juso)
        if (jj.isNotEmpty()) l.add("국가지점번호 $jj.")
        if (bang >= 0) { val h = Math.round(bang / 30).toInt() % 12; l.add("지도 위쪽을 12시로 두면 ${if (h == 0) 12 else h}시 쪽을 보고 계십니다.") }
        if (sok >= 0.5) l.add("초속 ${String.format(java.util.Locale.US, "%.1f", sok)}미터, 시속 ${Math.round(sok * 3.6)}킬로미터로 움직이고 계십니다.")
        else l.add("지금은 멈춰 계십니다.")
        if (acc > 0) l.add("오차 ${acc.toInt()}미터.")
        l.add(if (chu < 3) "방금 받은 자리입니다." else "${chu}초 전에 받은 자리입니다.")
        return l.joinToString(" ")
    }

    /** 카카오맵 「길손이」 표시 주소 */
    fun jidoJuso(): String = "https://map.kakao.com/link/map/" + android.net.Uri.encode("길손이") +
        ",${String.format(java.util.Locale.US, "%.6f", jariLa)},${String.format(java.util.Locale.US, "%.6f", jariLo)}"

    // MARK: 신호

    private fun sigPut(m: JSONObject) {
        val r = room
        if (r.isEmpty()) return
        val body = m.toString()
        sinhoIl.execute { JbTongsin.postText(REL, mapOf("a" to "sig_put", "room" to r, "to" to "caller"), body, 10000) }
    }

    private fun sigPoll() {
        if (pc == null || sigMutneun || room.isEmpty()) return
        sigMutneun = true
        val r = room
        val n = sigN
        il.execute {
            val t = JbTongsin.getText(REL, mapOf("a" to "sig_get", "room" to r, "to" to "helper", "n" to n.toString()))
            main.post {
                sigMutneun = false
                if (t == null || r != room) return@post
                val j = try { JSONObject(t) } catch (e: Exception) { return@post }
                if (!j.optBoolean("ok", false)) return@post
                Jeomjido.su(j, "cur")?.let { sigN = maxOf(sigN, it.toInt()) }
                val l = j.optJSONArray("list") ?: JSONArray()
                for (i in 0 until l.length()) {
                    val m = l.optJSONObject(i)?.optJSONObject("msg") ?: continue
                    sinhoBatda(m)
                    if (pc == null) break
                }
            }
        }
    }

    private fun sinhoBatda(m: JSONObject) {
        val p = pc ?: return
        when (m.optString("t", "")) {
            "offer" -> {
                val sdp = m.optString("sdp", "")
                if (sdp.isEmpty()) return
                offerOm = true   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09)
                p.setRemoteDescription(object : SdpPyeon() {
                    override fun onSetSuccess() { main.post { if (pc === p) dapBonaegi(p) } }
                }, SessionDescription(SessionDescription.Type.OFFER, sdp))
            }
            "ice" -> {
                val c = m.optJSONObject("c") ?: return
                val cand = c.optString("candidate", "")
                if (cand.isEmpty()) return
                val idx = (Jeomjido.su(c, "sdpMLineIndex") ?: 0.0).toInt()
                val mid = if (c.isNull("sdpMid")) "" else c.optString("sdpMid", "")
                p.addIceCandidate(IceCandidate(mid, idx, cand))
            }
            "bye" -> {
                geulBakkum("길손님이 통화를 마쳤습니다.")
                kkeutnaegi()
            }
        }
    }

    /** 답(answer) 만들어 보내기 */
    private fun dapBonaegi(p: PeerConnection) {
        p.createAnswer(object : SdpPyeon() {
            override fun onCreateSuccess(sdp: SessionDescription?) {
                if (sdp == null) return
                main.post {
                    if (pc !== p) return@post
                    p.setLocalDescription(object : SdpPyeon() {
                        override fun onSetSuccess() {
                            main.post { if (pc === p) sigPut(JSONObject().put("t", "answer").put("sdp", sdp.description)) }
                        }
                    }, sdp)
                }
            }
        }, MediaConstraints())
    }

    // MARK: 소리 자리 — 통화 모드, 이어폰이 없으면 스피커

    private val am: AudioManager? get() = ctx?.getSystemService(Context.AUDIO_SERVICE) as? AudioManager

    private fun sorijariKyeogi() {
        val a = am ?: return
        try { a.mode = AudioManager.MODE_IN_COMMUNICATION; sorijariBakkum = true } catch (e: Exception) {}
    }

    private fun iyeoponItda(a: AudioManager): Boolean {
        val l = a.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        return l.any {
            it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET || it.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO || it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                it.type == AudioDeviceInfo.TYPE_USB_HEADSET || (Build.VERSION.SDK_INT >= 31 && it.type == AudioDeviceInfo.TYPE_BLE_HEADSET)
        }
    }

    @Suppress("DEPRECATION")
    private fun seupikeo() {
        val a = am ?: return
        try {
            if (iyeoponItda(a)) return
            if (Build.VERSION.SDK_INT >= 31) {
                val sp = a.availableCommunicationDevices.firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
                if (sp != null) a.setCommunicationDevice(sp)
            } else {
                a.isSpeakerphoneOn = true
            }
        } catch (e: Exception) {}
    }

    @Suppress("DEPRECATION")
    private fun sorijariDoedollim() {
        if (!sorijariBakkum) return
        sorijariBakkum = false
        val a = am ?: return
        try {
            if (Build.VERSION.SDK_INT >= 31) a.clearCommunicationDevice() else a.isSpeakerphoneOn = false
            a.mode = AudioManager.MODE_NORMAL
        } catch (e: Exception) {}
    }

    // MARK: 통화 지킴이 — WebRTC 알림은 다른 줄에서 오므로 화면 줄로 넘겨서

    private class Jikkim : PeerConnection.Observer {
        override fun onSignalingChange(s: PeerConnection.SignalingState?) {}
        override fun onIceConnectionReceivingChange(b: Boolean) {}
        override fun onIceGatheringChange(s: PeerConnection.IceGatheringState?) {}
        override fun onIceCandidatesRemoved(c: Array<out IceCandidate>?) {}
        override fun onAddStream(s: MediaStream?) {
            val v = s?.videoTracks?.firstOrNull() ?: return
            JabongTonghwa.main.post { JabongTonghwa.yeongsangBatda(v) }
        }
        override fun onRemoveStream(s: MediaStream?) {}
        override fun onDataChannel(d: DataChannel?) {}
        override fun onRenegotiationNeeded() {}
        override fun onAddTrack(r: RtpReceiver?, streams: Array<out MediaStream>?) {
            val v = r?.track() as? VideoTrack ?: return
            JabongTonghwa.main.post { JabongTonghwa.yeongsangBatda(v) }
        }

        override fun onIceCandidate(c: IceCandidate?) {
            if (c == null) return
            val o = JSONObject().put("candidate", c.sdp).put("sdpMid", c.sdpMid ?: "0").put("sdpMLineIndex", c.sdpMLineIndex)
            JabongTonghwa.main.post { if (JabongTonghwa.pc != null) JabongTonghwa.sigPut(JSONObject().put("t", "ice").put("c", o)) }
        }

        override fun onIceConnectionChange(s: PeerConnection.IceConnectionState?) {
            JabongTonghwa.main.post { JabongTonghwa.iceSangtae(s) }
        }
    }

    private fun iceSangtae(s: PeerConnection.IceConnectionState?) {
        if (pc == null) return
        when (s) {
            PeerConnection.IceConnectionState.CONNECTED, PeerConnection.IceConnectionState.COMPLETED -> {
                if (!iEojim) {
                    iEojim = true
                    geulBakkum("길손님과 연결되었습니다.")
                    seupikeo()
                    // 통화 중에는 길눈 말소리를 내지 않으므로 톡백으로 한 번만
                    Sori.tokbaek?.invoke("길손님과 연결되었습니다. 말씀하십시오.")
                    // 자봉 2.30.0 (261024-A26, 이사장님 지시 2026-10-24) 길손님 카메라 영상이 실제로 오는지 살펴 기록하고, 오지 않으면 화면에 알림
                    val r = room
                    main.postDelayed({ yeongsangSalpigi("8cho", r) }, 8000)
                    main.postDelayed({ yeongsangSalpigi("30cho", r) }, 30000)
                }
            }
            PeerConnection.IceConnectionState.DISCONNECTED -> geulBakkum("연결이 잠시 끊겼습니다. 다시 연결하는 중입니다.")
            PeerConnection.IceConnectionState.FAILED -> {
                geulBakkum("연결하지 못했습니다.")
                kkeutnaegi()
            }
            else -> {}
        }
    }

    /** 자봉 2.30.0 (261024-A26, 이사장님 지시 2026-10-24) 길손님 영상을 받은 장 수 — 2026-10-24 새벽 말소리만 오고 영상이 오지 않았던 일을 가리려고 */
    private fun yeongsangSalpigi(ttae: String, r: String) {
        val p = pc ?: return
        if (r != room || !tonghwaJung) return
        val iteum = yeongsang != null
        val hwa = hwamyeon != null
        try {
            p.getStats(RTCStatsCollectorCallback { rep ->
                val o = mutableMapOf<String, Any?>("ttae" to ttae, "track" to iteum, "hwamyeon" to hwa, "android" to true)
                var jang = 0L
                for (st in rep.statsMap.values) {
                    if (st.type != "inbound-rtp" || st.members["kind"] != "video") continue
                    st.members["framesReceived"]?.let { o["badeun_jang"] = it.toString(); jang = maxOf(jang, it.toString().toDoubleOrNull()?.toLong() ?: 0L) }
                    st.members["framesDecoded"]?.let { o["pun_jang"] = it.toString(); jang = maxOf(jang, it.toString().toDoubleOrNull()?.toLong() ?: 0L) }
                    st.members["bytesReceived"]?.let { o["badeun_baiteu"] = it.toString() }
                    st.members["frameWidth"]?.let { o["garo"] = it.toString() }
                    st.members["frameHeight"]?.let { o["sero"] = it.toString() }   // 2.516.17 세로도 함께(아이폰과 같음)
                }
                val j = jang
                main.post {
                    Girok.namgi("jabong_yeongsang", o)
                    if (r != room || !tonghwaJung) return@post
                    if (j == 0L) geulBakkum("길손님과 연결되었습니다. 길손님 카메라 영상은 아직 오지 않았습니다. 길손님 폰의 길눈 화면이 가려져 있으면 카메라를 기다립니다. 화면을 한 번 눌러 달라고 말씀해 주십시오. 말소리는 연결되어 있습니다.")
                    else if (geul.contains("영상은 아직")) geulBakkum("길손님과 연결되었습니다.")
                }
            })
        } catch (x: Throwable) {}
    }

    /** 제안·답 알림의 빈 틀 — 필요한 것만 덮어씀 */
    private open class SdpPyeon : SdpObserver {
        override fun onCreateSuccess(sdp: SessionDescription?) {}
        override fun onSetSuccess() {}
        override fun onCreateFailure(e: String?) { Girok.namgi("jabong_tonghwa_oryu", mapOf("dan" to "sdp_create", "e" to (e ?: ""))) }
        override fun onSetFailure(e: String?) { Girok.namgi("jabong_tonghwa_oryu", mapOf("dan" to "sdp_set", "e" to (e ?: ""))) }
    }
}
