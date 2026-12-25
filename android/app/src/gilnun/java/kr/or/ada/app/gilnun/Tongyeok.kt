// 안드로이드 길눈 — 번역·통역 2.516.4 과제 21·22 (대클, 이사장님 12-25 23시 19분, 아이폰 Tongyeok.swift 와 같은 잣대·같은 말)
//   번역: 「안녕하세요를 영어로 번역해 줘」, 「감사합니다 일본어로 뭐라고 해」, 「방금 읽은 거 번역해 줘」
//   통역: 「통역해 줘」 — 마이크로 들리는 말을 한 마디씩 잘라 협회 서버(beonyeok.php → 재민)에 보냄. 외국말이면 우리말로, 우리말이면 상대의 말로 그 나라 목소리로.
//         통역하는 동안 하이 길눈 받아쓰기는 쉼(HaiGilnun.nokeumJung). 「통역 끝」이라고 하시면 끝, 3분 동안 말이 없어도 끝.
//   소리는 서버를 거쳐 재민에게 한 번 보내고 남기지 않음.
package kr.or.ada.app.gilnun

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.util.Locale
import kotlin.math.sqrt

object Tongyeok {
    val eonMok = listOf(
        Triple("영어", "en", "en-US"), Triple("일본어", "ja", "ja-JP"), Triple("일어", "ja", "ja-JP"), Triple("중국어", "zh", "zh-CN"), Triple("스페인어", "es", "es-ES"),
        Triple("프랑스어", "fr", "fr-FR"), Triple("독일어", "de", "de-DE"), Triple("러시아어", "ru", "ru-RU"), Triple("베트남어", "vi", "vi-VN"), Triple("태국어", "th", "th-TH"),
        Triple("인도네시아어", "id", "id-ID"), Triple("아랍어", "ar", "ar-SA"), Triple("이탈리아어", "it", "it-IT"), Triple("포르투갈어", "pt", "pt-PT"), Triple("몽골어", "mn", "mn-MN"),
        Triple("필리핀어", "tl", "fil-PH"), Triple("힌디어", "hi", "hi-IN"), Triple("터키어", "tr", "tr-TR"), Triple("한국어", "ko", "ko-KR"), Triple("우리말", "ko", "ko-KR")
    )
    fun ireum(k: String) = eonMok.firstOrNull { it.second == k }?.first ?: "외국어"
    private fun moksori(k: String) = eonMok.firstOrNull { it.second == k }?.third ?: "en-US"

    private val main = Handler(Looper.getMainLooper())
    private var ctx: Context? = null
    private var tts: TextToSpeech? = null
    private var ttsJunbi = false
    @Volatile var oegukMalJung = false
        private set
    @Volatile private var oegukKkeutT = 0L
    private var majimakOeguk: Pair<String, String>? = null

    fun sijakCtx(c: Context) {
        if (ctx != null) return
        ctx = c.applicationContext
        tts = TextToSpeech(ctx) { st -> ttsJunbi = st == TextToSpeech.SUCCESS }
        tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String?) { oegukMalJung = true }
            override fun onDone(id: String?) { kkeutOeguk(id) }
            @Deprecated("옛 안드로이드") override fun onError(id: String?) { kkeutOeguk(id) }
        })
    }
    private val ihuJul = HashMap<String, () -> Unit>()
    private fun kkeutOeguk(id: String?) { main.post { oegukMalJung = false; oegukKkeutT = System.currentTimeMillis(); id?.let { ihuJul.remove(it) }?.invoke() } }

    /** 외국말을 그 나라 목소리로 — 길눈 말이 끝나기를 기다린 뒤 */
    fun oegukMal(t: String, eon: String, gidarimMs: Long, ihu: () -> Unit) {
        var n = 0
        fun malhagi() {
            val tt = tts
            if (tt == null || !ttsJunbi) { Sori.mal(t); ihu(); return }
            tt.language = Locale.forLanguageTag(moksori(eon))
            val id = "ty" + System.currentTimeMillis()
            ihuJul[id] = ihu
            oegukMalJung = true
            tt.speak(t, TextToSpeech.QUEUE_FLUSH, Bundle(), id)
        }
        fun gidarigi() {
            if (Sori.malhaneunJung && n < 40) { n += 1; main.postDelayed({ gidarigi() }, 200); return }
            malhagi()
        }
        main.postDelayed({ gidarigi() }, gidarimMs)
    }
    fun dasiOeguk(): Boolean {
        val m = majimakOeguk ?: return false
        if (System.currentTimeMillis() - oegukKkeutT > 300000) return false
        oegukMal(m.first, m.second, 0) {}
        return true
    }

    // MARK: 서버

    class Gyeolgwa(val won: String, val eon: String, val eonIreum: String, val beon: String, val bareum: String)

    private fun bonae(kan: Map<String, String>, sori: ByteArray?, kkeut: (Gyeolgwa?, String) -> Unit) {
        Thread {
            var g: Gyeolgwa? = null; var why = "tongsin"
            try {
                val b = "by" + System.currentTimeMillis()
                val c = (java.net.URL("https://lvd.ada.or.kr/jeom/beonyeok.php").openConnection() as java.net.HttpURLConnection).apply {
                    requestMethod = "POST"; doOutput = true; connectTimeout = 8000; readTimeout = 20000
                    setRequestProperty("Content-Type", "multipart/form-data; boundary=$b")
                }
                c.outputStream.use { o ->
                    for ((k, v) in kan) o.write("--$b\r\nContent-Disposition: form-data; name=\"$k\"\r\n\r\n$v\r\n".toByteArray())
                    if (sori != null) { o.write("--$b\r\nContent-Disposition: form-data; name=\"sori\"; filename=\"s.wav\"\r\nContent-Type: audio/wav\r\n\r\n".toByteArray()); o.write(sori); o.write("\r\n".toByteArray()) }
                    o.write("--$b--\r\n".toByteArray())
                }
                val j = JSONObject(c.inputStream.bufferedReader().readText())
                if (j.optBoolean("ok")) g = Gyeolgwa(j.optString("won"), j.optString("eon"), j.optString("eonIreum"), j.optString("beon"), j.optString("bareum"))
                else why = j.optString("why")
            } catch (e: Exception) { why = "tongsin" }
            main.post { kkeut(g, why) }
        }.start()
    }

    fun geul(t: String, mok: String, kkeut: (Gyeolgwa?) -> Unit) =
        bonae(mapOf("dev" to Seoljeong.dev, "a" to "geul", "mok" to mok, "geul" to t.take(2000)), null) { g, why -> Girok.namgi("beonyeok_dap", mapOf("ok" to (g != null), "why" to why)); kkeut(g) }

    // MARK: 말 알아듣기(MalHagi 에서)

    fun malBatgi(z: String, won: String, banggeum: String, dap: (String, Boolean) -> Unit): Boolean {
        if (dolda && (z.contains("통역끝") || z.contains("통역그만") || z.contains("통역멈춰") || z.contains("통역꺼"))) { kkeut("malsseum"); dap("통역을 마칩니다.", false); return true }
        if (z.contains("통역") && !z.contains("통역사") && (z.contains("해줘") || z.contains("시작") || z.contains("켜") || z.contains("하자") || z.endsWith("통역")) && !z.contains("끝") && !z.contains("그만")) {
            val mok = eonMok.firstOrNull { it.second != "ko" && z.contains(it.first) }?.second ?: ""
            sijak(mok, dap); return true
        }
        val eonItda = eonMok.any { it.second != "ko" && z.contains(it.first + "로") }
        if (!((z.contains("번역") && !z.contains("번역가")) || (eonItda && (z.contains("뭐라고해") || z.contains("뭐라고하") || z.contains("어떻게말해") || z.contains("뭐야"))))) return false
        if (listOf("방금", "이글", "읽은", "이거", "그거", "간판").any { z.contains(it) }) {
            if (banggeum.isEmpty()) { dap("카메라 눈이 아직 읽은 글이 없습니다. 카메라를 글에 대고 글 읽어 줘라고 하신 뒤 번역해 줘라고 하십시오.", false); return true }
            Girok.namgi("beonyeok", mapOf("jong" to "banggeum"))
            dap("우리말로 옮기는 중입니다.", false)
            geul(banggeum, "ko") { r ->
                if (r == null) dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false)
                else dap(if (r.beon.isEmpty()) "옮길 외국 글이 없습니다." else (if (r.eonIreum.isEmpty()) "" else r.eonIreum + "를 ") + "우리말로 옮기면, " + r.beon, false)
            }
            return true
        }
        val e = eonMok.firstOrNull { it.second != "ko" && won.contains(it.first) }
        var mok = e?.second ?: ""
        if (mok.isEmpty() && (z.contains("한국어로") || z.contains("우리말로"))) mok = "ko"
        var g = won
        if (e != null) g = g.substring(0, g.indexOf(e.first))
        else Regex("(한국어|우리말)").find(g)?.let { g = g.substring(0, it.range.first) }
        g = g.replace(Regex("(을|를|은|는)?\\s*$"), "").replace(Regex("^(번역해\\s*줘|번역)\\s*"), "").trim()
        if (mok.isEmpty()) { dap("어느 나라 말로 옮길까요? 예를 들어 감사합니다를 영어로 번역해 줘라고 말씀해 주십시오.", true); return true }
        if (MalSajeon.ttuk(g).isEmpty()) { dap("옮길 말을 함께 말씀해 주십시오. 예를 들어 화장실이 어디예요를 ${ireum(if (mok == "ko") "en" else mok)}로 번역해 줘.", true); return true }
        Girok.namgi("beonyeok", mapOf("jong" to "geul", "mok" to mok, "geulja" to g.length))
        geul(g, mok) { r ->
            if (r == null || r.beon.isEmpty()) { dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return@geul }
            if (mok == "ko") { dap("우리말로는 ${r.beon}", false); return@geul }
            dap("${ireum(mok)}로는 이렇습니다.", false)
            majimakOeguk = r.beon to mok
            oegukMal(r.beon, mok, 1600) { if (r.bareum.isNotEmpty()) Sori.mal("읽는 소리는 ${r.bareum}입니다. 다시 들으시려면 다시 말해 줘라고 하십시오.") }
        }
        return true
    }

    // MARK: 통역

    @Volatile var dolda = false
        private set
    private var sangdae = ""
    @Volatile private var bonaeneunJung = false
    private var majimakMalT = 0L

    private val malHaneun: Boolean get() = Sori.malhaneunJung || oegukMalJung || System.currentTimeMillis() - oegukKkeutT < 600

    fun sijak(mok: String, dap: (String, Boolean) -> Unit) {
        val c = ctx ?: run { dap("통역을 준비하지 못했습니다.", false); return }
        if (ContextCompat.checkSelfPermission(c, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) { dap("마이크를 쓸 수 없습니다. 설정 탭의 마이크 허락을 눌러 길눈의 마이크를 켜 주십시오.", false); return }
        if (mok.isNotEmpty()) sangdae = mok
        if (dolda) { dap("통역 중입니다." + if (sangdae.isEmpty()) "" else " 상대는 ${ireum(sangdae)}입니다.", false); return }
        dolda = true
        majimakMalT = System.currentTimeMillis()
        Girok.namgi("tongyeok_sijak", mapOf("mok" to sangdae))
        HaiGilnun.nokeumJung = true; HaiGilnun.datgi()
        dap("통역을 시작합니다. 폰을 상대와 사이에 두십시오. 상대가 말하면 우리말로 옮기고, 우리말로 말씀하시면 " + (if (sangdae.isEmpty()) "상대의 말" else ireum(sangdae)) + "로 옮겨 크게 말합니다. 마치시려면 통역 끝이라고 하십시오.", false)
        Thread { dolgi() }.start()
    }

    fun kkeut(kkadak: String) {
        if (!dolda) return
        dolda = false
        HaiGilnun.nokeumJung = false
        Girok.namgi("tongyeok_kkeut", mapOf("kkadak" to kkadak))
    }

    private fun dolgi() {
        var ar: AudioRecord? = null
        try {
            Thread.sleep(400)
            val bs = maxOf(AudioRecord.getMinBufferSize(16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT), 3200)
            ar = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, 16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, bs * 2)
            if (ar.state != AudioRecord.STATE_INITIALIZED) { Sori.mal("마이크를 열지 못했습니다."); kkeut("maik"); return }
            ar.startRecording()
            val bu = ShortArray(800)   // 0.05초
            val damgi = ByteArrayOutputStream()
            var damneun = false; var joyong = 0; var malsori = 0
            while (dolda) {
                val r = ar.read(bu, 0, bu.size)
                if (r <= 0) { Thread.sleep(20); continue }
                if (malHaneun || bonaeneunJung) { damneun = false; damgi.reset(); malsori = 0; majimakMalT = System.currentTimeMillis(); continue }
                if (System.currentTimeMillis() - majimakMalT > 180000) { kkeut("joyong"); Sori.mal("3분 동안 말이 없어 통역을 마칩니다."); break }
                var s = 0.0
                for (i in 0 until r) { val v = bu[i] / 32768.0; s += v * v }
                val keun = sqrt(s / r) > 0.02
                if (keun) { malsori += 1; joyong = 0 } else joyong += 1
                if (!damneun && keun) { damneun = true; damgi.reset() }
                if (damneun) for (i in 0 until r) { damgi.write(bu[i].toInt() and 0xff); damgi.write((bu[i].toInt() shr 8) and 0xff) }
                val cho = damgi.size() / 32000.0
                if (damneun && (joyong >= 18 || cho > 20)) {   // 0.9초 조용하면 한 마디
                    damneun = false
                    val pcm = damgi.toByteArray(); damgi.reset()
                    val ms = malsori; malsori = 0
                    if (cho >= 0.6 && ms >= 6) hanmadi(pcm)
                }
            }
        } catch (e: Exception) {
            Girok.namgi("tongyeok_oryu", mapOf("e" to (e.message ?: e.javaClass.simpleName).take(80)))
            kkeut("oryu")
        } finally {
            try { ar?.stop() } catch (_: Exception) {}
            ar?.release()
            HaiGilnun.nokeumJung = false
        }
    }

    private fun wav(pcm: ByteArray): ByteArray {
        val o = ByteArrayOutputStream()
        fun u32(v: Int) { o.write(v and 0xff); o.write((v shr 8) and 0xff); o.write((v shr 16) and 0xff); o.write((v shr 24) and 0xff) }
        fun u16(v: Int) { o.write(v and 0xff); o.write((v shr 8) and 0xff) }
        o.write("RIFF".toByteArray()); u32(36 + pcm.size); o.write("WAVEfmt ".toByteArray())
        u32(16); u16(1); u16(1); u32(16000); u32(32000); u16(2); u16(16)
        o.write("data".toByteArray()); u32(pcm.size); o.write(pcm)
        return o.toByteArray()
    }

    private fun hanmadi(pcm: ByteArray) {
        majimakMalT = System.currentTimeMillis()
        bonaeneunJung = true
        Eum.naegi(EumJong.HWAKSIN)
        bonae(mapOf("dev" to Seoljeong.dev, "a" to "sori", "mok" to "ko", "eon" to sangdae), wav(pcm)) { g, why ->
            bonaeneunJung = false
            if (!dolda) return@bonae
            if (g == null) { Sori.mal(if (why == "hando") "지금은 통역 한도가 찼습니다. 잠시 뒤 다시 말해 주십시오." else "알아듣지 못했습니다. 다시 말해 주십시오."); return@bonae }
            if (g.won.isEmpty()) return@bonae
            Girok.namgi("tongyeok_hanmadi", mapOf("eon" to g.eon, "geulja" to g.won.length))
            if (g.eon == "ko") {
                val z = MalSajeon.ttuk(g.won)
                if (z.contains("통역끝") || z.contains("통역그만") || z.contains("통역멈춰")) { kkeut("mal"); Sori.mal("통역을 마칩니다."); return@bonae }
                val mok = if (sangdae.isEmpty()) "en" else sangdae
                bonaeneunJung = true
                geul(g.won, mok) { r ->
                    bonaeneunJung = false
                    if (dolda && r != null && r.beon.isNotEmpty()) oegukMal(r.beon, mok, 0) {}
                }
            } else {
                if (sangdae.isEmpty() && g.eon.isNotEmpty()) { sangdae = g.eon; Sori.mal("상대는 ${if (g.eonIreum.isEmpty()) ireum(g.eon) else g.eonIreum}로 말합니다.") }
                Sori.mal(if (g.beon.isEmpty()) "알아듣지 못했습니다." else g.beon)
            }
        }
    }
}
