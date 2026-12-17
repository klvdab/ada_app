// 안드로이드 점지도 2.505.0 (261218-A50, 이사장님 지시 2026-12-17 「그리는 사람이 하는 말은 모두 녹음」) — 걷기 시작부터 다 걸었습니다까지 하는 말을 모두 녹음
// (아이폰 JabongNokeum.swift 와 같은 잣대)
//   · 마이크는 이 장치 하나만 엶 — 말소리가 나면 0.8초 앞부터 담고, 0.9초 조용하면 한 마디로 끊음. 11초가 넘으면 끊김 없이 다음 마디로 이어 담음
//   · 말소리 크기는 둘레 소리에 맞춰 저절로 정함 — 시끄러우면 담는 쪽으로(빠뜨리는 것보다 낫게)
//   · 안드로이드 13 이상은 담는 소리를 폰의 받아쓰기에 함께 흘려 넣어 화면에 글자와 단추 불로 보임. 안 되는 폰은 녹음만 하고 협회가 글자로 옮김
//   · 녹음하는 동안 폰은 소리를 내지 않음(Geurigi 의 eum·malgi). 폰이 시작 안내를 말하는 동안에는 새 마디를 열지 않음(제 말이 담기지 않게)
package kr.or.ada.app.jabong

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaRecorder
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.MalDeutgi
import kr.or.ada.app.gilnun.Sori
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit
import kotlin.math.sqrt

object JbNokeum {
    private const val RATE = 16000
    private const val JOGAK = 640          // 20밀리초(16비트)
    private const val APSORI = 40          // 앞소리 0.8초
    private const val JOYONG = 45          // 0.9초 조용하면 끊음
    private const val CHOEDAE = 550        // 11초(협회 점검의 잣대 12초 안)

    private val main = Handler(Looper.getMainLooper())
    private val ilkkun = Executors.newSingleThreadExecutor()

    /** 녹음 중인가 */
    @Volatile var dolda = false; private set
    /** 말을 바로 글자로 보일 수 있는 폰인가 */
    @Volatile var baro = false; private set
    @Volatile private var swim = false
    private var jul: Thread? = null
    private var ctx: Context? = null
    private var gilId = ""

    /** 한 마디 */
    class Madi(val o: JSONObject) {
        val sori = ByteArrayOutputStream()
        val heureum = LinkedBlockingQueue<ByteArray>()
        @Volatile var kkeutnam = false
        var malJogak = 0
        var jari: JSONObject? = null
    }
    private val KKEUT = ByteArray(0)

    fun heorakItda(c: Context) = c.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    /** 걷기 시작·다시 걷기 때 — geulja 는 말하며 걷기(말로 표시) 켜짐. 못 열면 거짓 */
    @SuppressLint("MissingPermission")
    fun sijak(c: Context, id: String, geulja: Boolean): Boolean {
        if (dolda) return true
        if (!heorakItda(c)) { Girok.namgi("jb_nokeum", mapOf("ok" to false, "why" to "heorak")); return false }
        val buf = maxOf(AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT), RATE)
        val rec = try { AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, buf) } catch (e: Exception) { null }
        if (rec == null || rec.state != AudioRecord.STATE_INITIALIZED) {
            rec?.release(); Girok.namgi("jb_nokeum", mapOf("ok" to false, "why" to "maik")); return false
        }
        try { rec.startRecording() } catch (e: Exception) { rec.release(); Girok.namgi("jb_nokeum", mapOf("ok" to false, "why" to "sijak")); return false }
        if (rec.recordingState != AudioRecord.RECORDSTATE_RECORDING) { rec.release(); Girok.namgi("jb_nokeum", mapOf("ok" to false, "why" to "motdol")); return false }
        ctx = c.applicationContext; gilId = id; swim = false
        baro = geulja && Build.VERSION.SDK_INT >= 33 && MalDeutgi.sseulSuItda(c) && !anDoem(c)
        bonaeDaegi.clear(); silpae = 0; doemHanbeon = false; gibuAn = false
        dolda = true
        jul = Thread({ dolligi(rec) }, "jb-nokeum").apply { start() }
        Girok.namgi("jb_nokeum", mapOf("ok" to true, "baro" to baro, "api" to Build.VERSION.SDK_INT))
        return true
    }

    /** 말로 표시처럼 다른 귀가 마이크를 잠깐 쓸 때 — 글자로 못 바꾸는 폰에서만 씀 */
    fun swigi(on: Boolean) { swim = on }

    /** 멈춤·다 걸었습니다 — 담던 마디를 마무리하고, 파일로 다 바꿀 때까지 잠깐(길어도 2.5초) 기다림 */
    fun datgi() {
        if (!dolda) return
        dolda = false
        try { jul?.join(1200) } catch (e: Exception) {}
        jul = null
        val l = CountDownLatch(1)
        try { ilkkun.execute { l.countDown() }; l.await(2500, TimeUnit.MILLISECONDS) } catch (e: Exception) {}
        bonaeDaegi.clear(); baro = false
        srDatgi()
    }

    // MARK: 담기

    private fun dolligi(rec: AudioRecord) {
        val b = ByteArray(JOGAK)
        val ap = ArrayDeque<ByteArray>()
        var badak = 300.0
        var ma: Madi? = null
        var joyong = 0
        val choegeun = BooleanArray(5); var ci = 0
        var n0 = 0L; var binSu = 0
        try {
            while (dolda) {
                var r = 0
                while (r < JOGAK && dolda) { val k = rec.read(b, r, JOGAK - r); if (k <= 0) break; r += k }
                if (r < JOGAK) { if (!dolda) break; binSu++; if (binSu > 50) { Girok.namgi("jb_nokeum_kkeun", mapOf("ok" to false)); break }; Thread.sleep(20); continue }
                binSu = 0; n0++
                var hap = 0.0
                var i = 0
                while (i < JOGAK) { val v = ((b[i + 1].toInt() shl 8) or (b[i].toInt() and 0xff)).toDouble(); hap += v * v; i += 2 }
                val k = sqrt(hap / (JOGAK / 2))
                badak = if (k < badak) badak * 0.7 + k * 0.3 else minOf(badak * 1.0006, 4000.0)
                val keum = k > maxOf(badak * 2.2, 180.0)
                val jo = b.copyOf()
                if (swim) { ma?.let { matchim(it) }; ma = null; ap.clear(); choegeun.fill(false); continue }
                val m = ma
                if (m == null) {
                    if (Sori.malhaneunJung) { ap.clear(); choegeun.fill(false); continue }
                    ap.addLast(jo); while (ap.size > APSORI) ap.removeFirst()
                    choegeun[ci] = keum; ci = (ci + 1) % 5
                    if (choegeun.count { it } >= 3) {
                        val s = saeMadi(ap.size)
                        for (x in ap) neoki(s, x)
                        s.malJogak = 3; joyong = 0; ma = s
                        ap.clear(); choegeun.fill(false)
                    }
                } else {
                    neoki(m, jo)
                    if (keum) { m.malJogak++; joyong = 0 } else joyong++
                    if (joyong >= JOYONG) { matchim(m); ma = null }
                    else if (m.sori.size() >= CHOEDAE * JOGAK) { matchim(m); ma = saeMadi(0) ; joyong = 0 }
                }
            }
        } catch (e: Exception) {
            Girok.namgi("jb_nokeum_kkeun", mapOf("e" to (e.message ?: "").take(60)))
        } finally {
            ma?.let { matchim(it) }
            try { rec.stop() } catch (e: Exception) {}
            rec.release()
            if (dolda) { dolda = false; main.post { srDatgi(); Geurigi.nokeumKkeunkim() } }   // 마이크가 뜻밖에 멎음 — 화면에 알리고 다시 엶
        }
    }

    private fun neoki(m: Madi, x: ByteArray) { m.sori.write(x, 0, x.size); if (baro) m.heureum.offer(x) }

    private fun saeMadi(apJogak: Int): Madi {
        val m = Madi(JSONObject())
        val ttae = System.currentTimeMillis() - apJogak * 20L
        main.post {
            if (!Geurigi.nokeumYeolrim(m, ttae, gilId)) return@post
            if (baro) { bonaeDaegi.addLast(m); badaSseugi() }
        }
        return m
    }

    private fun matchim(m: Madi) {
        m.kkeutnam = true
        m.heureum.offer(KKEUT)
        val pcm = m.sori.toByteArray()
        val cho = pcm.size / 2.0 / RATE
        val c = ctx ?: return
        // 이름에 때와 차례를 넣어 겹치지 않게
        val pail = "${gilId}_n${System.currentTimeMillis()}.m4a"
        val sseulDe = m.malJogak >= 8   // 말소리가 0.16초도 안 되면 문 닫히는 소리 같은 것
        ilkkun.execute {
            var ok = false
            if (sseulDe) {
                val f = File(Tomak.pyeolDae(c), pail)
                ok = try { aac(pcm, f) } catch (e: Exception) { Girok.namgi("jb_nokeum_oryu", mapOf("e" to (e.message ?: "").take(60))); false }
                if (!ok) f.delete()
            }
            synchronized(m.o) {
                if (ok) { m.o.put("pail", pail); m.o.put("cho", Math.round(cho * 10) / 10.0) } else m.o.put("beorim", true)
            }
            main.post { Geurigi.nokeumDam() }
        }
    }

    /** 16킬로헤르츠 한 줄 소리를 m4a 로 */
    private fun aac(pcm: ByteArray, f: File): Boolean {
        val fm = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, RATE, 1).apply {
            setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            setInteger(MediaFormat.KEY_BIT_RATE, 32000)
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16384)
        }
        val cd = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        var mx: MediaMuxer? = null
        var nal = -1
        var sseun = 0
        try {
            cd.configure(fm, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            cd.start()
            mx = MediaMuxer(f.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val bi = MediaCodec.BufferInfo()
            var j = 0; var ipKkeut = false
            val hando = System.currentTimeMillis() + 15000
            while (System.currentTimeMillis() < hando) {
                if (!ipKkeut) {
                    val ii = cd.dequeueInputBuffer(5000)
                    if (ii >= 0) {
                        val bb = cd.getInputBuffer(ii)!!; bb.clear()
                        val n = minOf(bb.capacity(), 4096, pcm.size - j)
                        val us = j / 2L * 1000000L / RATE
                        if (n <= 0) { cd.queueInputBuffer(ii, 0, 0, us, MediaCodec.BUFFER_FLAG_END_OF_STREAM); ipKkeut = true }
                        else { bb.put(pcm, j, n); cd.queueInputBuffer(ii, 0, n, us, 0); j += n }
                    }
                }
                val oi = cd.dequeueOutputBuffer(bi, 5000)
                if (oi == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) { nal = mx.addTrack(cd.outputFormat); mx.start() }
                else if (oi >= 0) {
                    val ob = cd.getOutputBuffer(oi)!!
                    if (bi.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0 && bi.size > 0 && nal >= 0) { ob.position(bi.offset); ob.limit(bi.offset + bi.size); mx.writeSampleData(nal, ob, bi); sseun++ }
                    cd.releaseOutputBuffer(oi, false)
                    if (bi.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return sseun > 0
                }
            }
            return false
        } finally {
            try { cd.stop() } catch (e: Exception) {}
            cd.release()
            try { if (nal >= 0) mx?.stop() } catch (e: Exception) {}
            try { mx?.release() } catch (e: Exception) {}
        }
    }

    // MARK: 바로 글자로 (안드로이드 13 이상) — 마디마다 담는 소리를 받아쓰기에 흘려 넣음. 모두 화면 줄(main)에서

    private val bonaeDaegi = ArrayDeque<Madi>()
    private var sr: SpeechRecognizer? = null
    private var srMadi: Madi? = null
    private var srBeon = 0
    private var silpae = 0
    private var doemHanbeon = false
    /** 폰 안 받아쓰기로 바꿔 쓰는 중 */
    private var gibuAn = false

    /** 이 판에서 해 보니 소리를 흘려 넣을 수 없던 폰 */
    private fun anDoem(c: Context) = c.getSharedPreferences("jabong", Context.MODE_PRIVATE).getString("jb.nokeumBaroAn", "") == JabongPan.pan

    private fun srDatgi() {
        srBeon++
        val r = sr; sr = null; srMadi = null
        try { r?.cancel() } catch (e: Exception) {}
        try { r?.destroy() } catch (e: Exception) {}
    }

    private fun badaSseugi() {
        if (!dolda || !baro || srMadi != null) return
        if (Build.VERSION.SDK_INT < 33) return
        val c = ctx ?: return
        val m = bonaeDaegi.removeFirstOrNull() ?: return
        if (synchronized(m.o) { m.o.optBoolean("beorim") }) { badaSseugi(); return }
        srMadi = m
        val b0 = ++srBeon
        val pp = try { ParcelFileDescriptor.createPipe() } catch (e: Exception) { srMadi = null; return }
        val r = try {
            if (gibuAn) SpeechRecognizer.createOnDeviceSpeechRecognizer(c) else SpeechRecognizer.createSpeechRecognizer(c)
        } catch (e: Exception) { null }
        if (r == null) { try { pp[0].close(); pp[1].close() } catch (e: Exception) {}; matda(b0, m, null, -1); return }
        sr = r
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(p: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(v: Float) {}
            override fun onBufferReceived(b: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onPartialResults(p: Bundle?) {}
            override fun onEvent(t: Int, p: Bundle?) {}
            override fun onResults(b: Bundle?) { matda(b0, m, b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION) ?: arrayListOf(), 0) }
            override fun onError(e: Int) { matda(b0, m, null, e) }
        })
        val sik = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ko-KR")
            .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, pp[0])
            .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_CHANNEL_COUNT, 1)
            .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_ENCODING, AudioFormat.ENCODING_PCM_16BIT)
            .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_SAMPLING_RATE, RATE)
        try { r.startListening(sik) } catch (e: Exception) { try { pp[0].close(); pp[1].close() } catch (x: Exception) {}; matda(b0, m, null, -2); return }
        Thread({
            try {
                ParcelFileDescriptor.AutoCloseOutputStream(pp[1]).use { o ->
                    while (b0 == srBeon) {
                        val x = m.heureum.poll(3, TimeUnit.SECONDS) ?: break
                        if (x.isEmpty()) break
                        o.write(x)
                    }
                    if (b0 == srBeon) o.write(ByteArray(RATE))   // 끝에 조용한 0.5초 — 말이 끝난 것을 알아채게
                }
            } catch (e: Exception) { }   // 받아쓰기가 먼저 닫으면 여기로 — 녹음은 따로 담기고 있어 잃지 않음
        }, "jb-heureum").start()
        jikim(b0, m, r, pp[0])
    }

    /** 마디가 끝났는데 6초가 지나도 답이 없으면 끊고 다음 마디로 */
    private fun jikim(b0: Int, m: Madi, r: SpeechRecognizer, ip: ParcelFileDescriptor) {
        var gidarin = 0
        val s = object : Runnable { override fun run() {
            if (b0 != srBeon) { try { ip.close() } catch (e: Exception) {}; return }
            if (m.kkeutnam) gidarin++
            if (gidarin > 12) { try { ip.close() } catch (e: Exception) {}; matda(b0, m, null, -3); return }
            main.postDelayed(this, 500)
        } }
        main.postDelayed(s, 500)
    }

    private fun matda(b0: Int, m: Madi, ls: List<String>?, oryu: Int) {
        if (b0 != srBeon) return
        srDatgi()
        val mal = ls?.firstOrNull()?.trim() ?: ""
        if (mal.isNotEmpty()) {
            silpae = 0; doemHanbeon = true
            synchronized(m.o) { m.o.put("geul", mal.take(200)) }
            try { Geurigi.nokeumGeulja(ls!!, m) } catch (e: Exception) { Girok.namgi("jb_malgeotgi_oryu", mapOf("e" to (e.message ?: "").take(80))) }
        } else if (m.malJogak >= 25) {   // 0.5초 넘는 말소리였는데 글자가 없음
            silpae++
            Girok.namgi("jb_nokeum_geulmot", mapOf("oryu" to oryu, "su" to silpae, "an" to gibuAn))
            val c = ctx
            if (!doemHanbeon && silpae >= 3 && c != null) {
                val an = Build.VERSION.SDK_INT >= 31 && try { SpeechRecognizer.isOnDeviceRecognitionAvailable(c) } catch (e: Exception) { false }
                if (!gibuAn && an) { gibuAn = true; silpae = 0 }
                else {
                    // 이 폰은 소리를 흘려 넣을 수 없음 — 녹음은 그대로 두고, 표시는 단추(와 말로 표시 단추)로
                    baro = false; bonaeDaegi.clear()
                    c.getSharedPreferences("jabong", Context.MODE_PRIVATE).edit().putString("jb.nokeumBaroAn", JabongPan.pan).apply()
                    Girok.namgi("jb_nokeum_baroan", mapOf("api" to Build.VERSION.SDK_INT, "gigi" to Build.MODEL))
                    Geurigi.bakkwim?.invoke()
                    return
                }
            }
        }
        main.postDelayed({ badaSseugi() }, 60)
    }
}
