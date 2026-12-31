// 안드로이드 길눈 2.515.0 (빌드 261223-A142, 대클, 이사장님 승인 「그래」·「1」·「그래. 애써보자」 — 아이폰 BureumNokeum.swift 와 같음) 부름말 녹음
//   길눈 전용 부름말 감지기를 기르려고 「하이 길눈」 30·「길눈아」 30·비슷한 다른 말 25·둘레 소리 10번을 2초씩 16kHz wav 로 담음.
//   담은 것은 폰 안에만 두고, 「녹음한 것 보내기」를 누르실 때만 zip 하나로 묶어 메일 창(a2015pkj@gmail.com)이나 공유 창에 붙임 — 보내기는 이용자가 누름.
//   녹음하는 동안은 하이 길눈 받아쓰기를 쉬게 함(HaiGilnun.nokeumJung) — 마이크를 함께 쓸 수 없고, 「하이 길눈」에 대답하면 안 되므로.
package kr.or.ada.app.gilnun

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

/** 2.516.19 (할일장 대클 272번) 담은 녹음을 그 자리에서 살핌 — 톡백·라디오 소리가 섞이거나, 말끝이 잘리거나, 소리가 아예 안 담긴 것을 걸러 다시 담게 함(아이폰과 같은 셈) */
object NokeumSalpim {
    /** 괜찮으면 빈 글, 아니면 까닭(eopda·jageum·sikkeureowo·apgyeop·jallim) */
    fun bogi(x: ShortArray, rate: Int, bureum: Boolean): String {
        val k = maxOf(1, rate / 20)
        val e = ArrayList<Float>()
        var i = 0
        while (i + k <= x.size) { var h = 0.0; for (j in i until i + k) { val v = x[j] / 32767.0; h += v * v }; e.add(kotlin.math.sqrt(h / k).toFloat()); i += k }
        if (e.size < 10) return "eopda"
        val keun = e.max()
        if (keun < 0.0003f) return "eopda"
        if (!bureum) return ""
        if (keun < 0.01f) return "jageum"
        val badak = e.sorted()[e.size / 5]
        if (badak > 0.02f && keun < badak * 5) return "sikkeureowo"
        val jul = badak + 0.15f * (keun - badak)
        val cheot = e.indexOfFirst { it > jul }; val kkeut = e.indexOfLast { it > jul }
        if (cheot < 0) return "jageum"
        if (cheot < 2) return "apgyeop"              // 삐 소리 뒤 0.1초 안에 벌써 소리가 남 — 다른 소리가 겹침
        if (kkeut >= e.size - 2) return "jallim"     // 끝 0.1초까지 소리가 이어짐 — 말끝이 잘림
        if (kkeut - cheot > 34) return "sikkeureowo" // 부름말은 길어야 1.7초
        return ""
    }
    fun mal(k: String): String = when (k) {
        "eopda" -> "소리가 담기지 않았습니다. 다시 담겠습니다."
        "jageum" -> "목소리가 너무 작게 담겼습니다. 다시 담겠습니다."
        "sikkeureowo" -> "둘레 소리가 함께 담겼습니다. 다시 담겠습니다."
        "apgyeop" -> "다른 소리가 겹쳤습니다. 삐 소리가 난 뒤에 말씀해 주십시오."
        else -> "말씀 끝이 잘렸습니다. 삐 소리가 나면 바로 말씀해 주십시오."
    }
}

object BureumNokeum {
    class Mok(val k: String, val ireum: String, val su: Int, val annae: String)
    val mokrok = listOf(
        Mok("hai", "하이 길눈", 30, "삐 소리가 나면 하이 길눈, 하고 평소처럼 말씀해 주십시오."),
        Mok("gilnuna", "길눈아", 30, "삐 소리가 나면 길눈아, 하고 평소처럼 말씀해 주십시오."),
        Mok("dareun", "비슷한 다른 말", 25, "삐 소리 앞에 들려 드리는 말을 따라 말씀해 주십시오."),
        Mok("joyong", "둘레 소리", 10, "삐 소리가 나면 아무 말씀 하지 마시고 2초 동안 기다려 주십시오. 둘레 소리를 담습니다."))
    /** 아이폰과 같은 목록 — 부름말과 앞은 같고 끝만 다른 말(길눈이·길눈·하이 길·하이 길눈이)을 꼭 담음 */
    val dareunMal = listOf("하이 기린", "길눈이", "길이 넓네", "하이 길", "길 눈이 와요", "길눈", "하이마트", "하이 길눈이",
        "기름 넣어", "길눈이 좋아", "길은 어디야", "길눈에", "아이 길어", "그 눈 아니야", "하늘 맑네",
        "길동아", "기린아", "하이 킥", "길 건너", "눈 와", "하나 둘", "길눈 설정", "이 길로", "하이 파이브", "길이 막혀")

    private val main = Handler(Looper.getMainLooper())
    @Volatile var dolda = false; private set
    @Volatile private var meomchum = false
    @Volatile var jigeum = ""; private set
    var bakkwim: (() -> Unit)? = null

    fun jari(c: Context): File = File(c.filesDir, "bureum_nokeum").apply { mkdirs() }
    fun su(c: Context, k: String): Int = jari(c).listFiles()?.count { it.name.startsWith(k + "_") && it.name.endsWith(".wav") } ?: 0
    fun moduSu(c: Context): Int = mokrok.sumOf { su(c, it.k) }

    private fun malGidarim(t: String) {
        val l = CountDownLatch(1)
        Sori.mal(t) { l.countDown() }
        l.await(20, TimeUnit.SECONDS)
        Thread.sleep(250)
    }

    fun meomchugi() { meomchum = true }

    @SuppressLint("MissingPermission")
    fun sijak(c: Context, m: Mok) {
        if (dolda) return
        if (ContextCompat.checkSelfPermission(c, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            Sori.mal("마이크를 쓸 수 없습니다. 설정 탭의 마이크 허락을 눌러 길눈의 마이크를 켜 주십시오."); return
        }
        // 2.516.19 라디오나 음악이 나오면 녹음에 섞임
        if (Bangsong.itda) { Sori.mal("라디오나 음악이 나오는 동안에는 담을 수 없습니다. 끄신 뒤 다시 눌러 주십시오."); return }
        val ac = c.applicationContext
        dolda = true; meomchum = false
        HaiGilnun.nokeumJung = true; HaiGilnun.datgi()
        main.post { bakkwim?.invoke() }
        val n0 = su(ac, m.k)
        Girok.namgi("bureum_nokeum", mapOf("k" to m.k, "itdeon" to n0))
        Thread {
            var n = n0
            var ar: AudioRecord? = null
            var geodeup = 0; var geoleum = 0; var gil = 0
            // 2.516.19 어떤 폰은 받아쓰기용 마이크 길로 소리가 전혀 안 들어옴(12-28·29 두 대의 녹음 88개가 모두 무음) — 다른 길로 바꾸어 봄
            val gildeul = intArrayOf(MediaRecorder.AudioSource.VOICE_RECOGNITION, MediaRecorder.AudioSource.MIC, MediaRecorder.AudioSource.CAMCORDER)
            try {
                Thread.sleep(400)   // 받아쓰기가 마이크를 놓을 틈
                val bs = maxOf(AudioRecord.getMinBufferSize(16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT), 3200)
                ar = AudioRecord(gildeul[gil], 16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, bs * 2)
                if (ar.state != AudioRecord.STATE_INITIALIZED) { Sori.mal("마이크를 열지 못했습니다. 잠시 뒤 다시 눌러 주십시오."); return@Thread }
                malGidarim(m.annae + " 멈추시려면 멈추기 단추를 누르십시오.")
                ar.startRecording()
                val bu = ShortArray(1600)
                while (n < n0 + m.su && !meomchum) {
                    val ttara = if (m.k == "dareun") dareunMal[n % dareunMal.size] else null
                    if (ttara != null) malGidarim(ttara)
                    jigeum = "${m.ireum} ${n - n0 + 1}번째"   // 2.516.19 담는 동안 화면을 다시 그리지 않음 — 톡백이 새 화면을 읽어 그 소리가 녹음에 담겼음
                    Eum.naegi(EumJong.HWAKSIN)
                    // 2.516.19 삐 소리가 담기지 않게 0.4초 버림(전에는 0.25초), 그 뒤 2.3초 담기(전에는 2초 — 말끝이 잘림)
                    var beorim = 6400
                    while (beorim > 0) { val r = ar!!.read(bu, 0, minOf(bu.size, beorim)); if (r <= 0) break; beorim -= r }
                    val damgi = ShortArray(36800); var o = 0
                    while (o < damgi.size && !meomchum) { val r = ar!!.read(damgi, o, minOf(1600, damgi.size - o)); if (r <= 0) break; o += r }
                    if (meomchum) break
                    // 2.516.19 담은 것을 바로 살펴, 못 쓸 녹음은 까닭을 알리고 다시 담음. 잇달아 다섯 번이면 멈춤
                    val kk = NokeumSalpim.bogi(damgi.copyOf(o), 16000, m.k == "hai" || m.k == "gilnuna")
                    if (kk.isNotEmpty()) {
                        geodeup += 1; geoleum += 1
                        Girok.namgi("bureum_nokeum_georeum", mapOf("k" to m.k, "kkadak" to kk, "gil" to gil))
                        if (kk == "eopda" && gil < gildeul.size - 1) {
                            gil += 1
                            try { ar?.stop() } catch (_: Exception) {}
                            ar?.release()
                            ar = AudioRecord(gildeul[gil], 16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, bs * 2)
                            if (ar!!.state != AudioRecord.STATE_INITIALIZED) { malGidarim("마이크를 열지 못했습니다. 잠시 뒤 다시 눌러 주십시오."); break }
                            ar!!.startRecording()
                        } else if (geodeup >= 5) {
                            malGidarim(if (kk == "eopda") "소리가 계속 담기지 않아 멈춥니다. 다른 앱이 마이크를 쓰고 있지 않은지 살펴 주십시오."
                                else "다른 소리가 계속 섞여 멈춥니다. 조용한 곳에서 다시 눌러 주십시오.")
                            break
                        }
                        malGidarim(NokeumSalpim.mal(kk))
                        while (ar!!.read(bu, 0, bu.size, AudioRecord.READ_NON_BLOCKING) > 0) {}
                        continue
                    }
                    geodeup = 0
                    if (o >= 24000 && wavSseugi(ac, damgi.copyOf(o), m.k, n, ttara)) n += 1
                    if ((n - n0) % 10 == 0 && n > n0 && n < n0 + m.su) malGidarim("${n - n0}번 담았습니다.")
                    // 기다리는 동안 쌓인 소리는 버림
                    Thread.sleep(400)
                    while (ar!!.read(bu, 0, bu.size, AudioRecord.READ_NON_BLOCKING) > 0) {}
                }
            } catch (e: Exception) {
                Girok.namgi("bureum_nokeum_oryu", mapOf("e" to (e.message ?: e.javaClass.simpleName).take(100)))
            } finally {
                try { ar?.stop() } catch (_: Exception) {}
                ar?.release()
                HaiGilnun.nokeumJung = false
                dolda = false; jigeum = ""
                val modu = moduSu(ac)
                Sori.mal("${m.ireum} ${n - n0}번을 담았습니다. 모두 ${modu}개입니다.")
                Girok.namgi("bureum_nokeum_kkeut", mapOf("k" to m.k, "damum" to n - n0, "georeum" to geoleum, "gil" to gil, "modu" to modu))
                main.post { bakkwim?.invoke() }
            }
        }.start()
    }

    private fun wavSseugi(c: Context, a: ShortArray, k: String, n: Int, mal: String?): Boolean = try {
        val ireum = "${k}_${"%03d".format(n)}_${System.currentTimeMillis() / 1000}.wav"
        val bytes = a.size * 2
        FileOutputStream(File(jari(c), ireum)).use { f ->
            fun u32(v: Int) { f.write(v and 0xff); f.write((v shr 8) and 0xff); f.write((v shr 16) and 0xff); f.write((v shr 24) and 0xff) }
            fun u16(v: Int) { f.write(v and 0xff); f.write((v shr 8) and 0xff) }
            f.write("RIFF".toByteArray()); u32(36 + bytes); f.write("WAVEfmt ".toByteArray())
            u32(16); u16(1); u16(1); u32(16000); u32(32000); u16(2); u16(16)
            f.write("data".toByteArray()); u32(bytes)
            val b = ByteArray(bytes); for (i in a.indices) { b[2 * i] = (a[i].toInt() and 0xff).toByte(); b[2 * i + 1] = ((a[i].toInt() shr 8) and 0xff).toByte() }
            f.write(b)
        }
        if (mal != null) File(jari(c), "$ireum.txt").writeText(mal)
        true
    } catch (e: Exception) { false }

    /** 담은 것을 zip 하나로 묶어 메일 창에(받는 곳 채움), 메일 앱이 없으면 공유 창 */
    fun bonaegi(a: GilnunActivity) {
        val modu = moduSu(a)
        if (modu == 0) { Sori.mal("아직 담은 녹음이 없습니다."); return }
        try {
            val d = File(a.cacheDir, NnSeoryuham.BONAEGI).apply { mkdirs() }
            val z = File(d, "gilnun_bureum_${System.currentTimeMillis() / 1000}.zip")
            ZipOutputStream(FileOutputStream(z)).use { zo ->
                jari(a).listFiles()?.sortedBy { it.name }?.forEach { f -> zo.putNextEntry(ZipEntry("bureum_nokeum/" + f.name)); f.inputStream().use { it.copyTo(zo) }; zo.closeEntry() }
            }
            // 2.516.3 (261225, 이사장님 11시 39분 「나머지도 채워서」, 아이폰과 같음) 메일 창을 거치지 않고 협회 서버로 곧바로 올림 — 못 올리면 그때만 보내기 창
            Sori.mal("녹음 ${modu}개를 협회 서버로 보내는 중입니다.")
            Girok.namgi("bureum_nokeum_bonaegi", mapOf("modu" to modu))
            val hai = su(a, "hai"); val gn = su(a, "gilnuna"); val dr = su(a, "dareun"); val jy = su(a, "joyong")
            Thread {
                var ok = false; var why = "tongsin"
                try {
                    val g = "gb" + System.currentTimeMillis()
                    val c = (java.net.URL("https://lvd.ada.or.kr/jeom/bureum_olim.php").openConnection() as java.net.HttpURLConnection).apply {
                        requestMethod = "POST"; doOutput = true; connectTimeout = 15000; readTimeout = 120000
                        setRequestProperty("Content-Type", "multipart/form-data; boundary=$g")
                    }
                    c.outputStream.use { o ->
                        fun kan(k: String, v: String) = o.write("--$g\r\nContent-Disposition: form-data; name=\"$k\"\r\n\r\n$v\r\n".toByteArray())
                        kan("dev", Seoljeong.dev); kan("su", "$modu"); kan("hai", "$hai"); kan("gilnuna", "$gn"); kan("dareun", "$dr"); kan("joyong", "$jy"); kan("os", "android")
                        o.write("--$g\r\nContent-Disposition: form-data; name=\"zip\"; filename=\"${z.name}\"\r\nContent-Type: application/zip\r\n\r\n".toByteArray())
                        z.inputStream().use { it.copyTo(o) }
                        o.write("\r\n--$g--\r\n".toByteArray())
                    }
                    val t = c.inputStream.bufferedReader().readText()
                    ok = org.json.JSONObject(t).optBoolean("ok"); if (!ok) why = org.json.JSONObject(t).optString("why")
                } catch (e: Exception) { why = (e.message ?: "tongsin").take(60) }
                Handler(Looper.getMainLooper()).post {
                    Girok.namgi("bureum_nokeum_bonaem", mapOf("ok" to ok, "gil" to "seobeo", "why" to why))
                    if (ok) Sori.mal("녹음 ${modu}개를 협회 서버로 보냈습니다. 고맙습니다. 이 녹음으로 하이 길눈 감지기를 기릅니다.")
                    else meilChang(a, z, modu)
                }
            }.start()
        } catch (e: Exception) {
            Girok.namgi("bureum_nokeum_bonaegi_mot", mapOf("e" to (e.message ?: "").take(100)))
            Sori.mal("녹음 묶음을 만들지 못했습니다.")
        }
    }

    /** 서버에 못 올렸을 때만 — 예전처럼 보내기 창 */
    private fun meilChang(a: GilnunActivity, z: File, modu: Int) {
        try {
            val u = FileProvider.getUriForFile(a, NnSeoryuham.gwonhan(a), z)
            val gyeol = "하이 길눈 ${su(a, "hai")}, 길눈아 ${su(a, "gilnuna")}, 다른 말 ${su(a, "dareun")}, 둘레 소리 ${su(a, "joyong")}"
            val i = Intent(Intent.ACTION_SEND).setType("application/zip")
                .putExtra(Intent.EXTRA_EMAIL, arrayOf("a2015pkj@gmail.com"))
                .putExtra(Intent.EXTRA_SUBJECT, "길눈 부름말 녹음 ${modu}개")
                .putExtra(Intent.EXTRA_TEXT, "길눈 부름말 감지기를 기를 녹음입니다. $gyeol.")
                .putExtra(Intent.EXTRA_STREAM, u)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            i.clipData = android.content.ClipData.newRawUri("녹음", u)
            a.startActivity(Intent.createChooser(i, "녹음 보내기"))
            Sori.mal("녹음 묶음을 붙인 보내기 창을 열었습니다. 지메일 같은 메일 앱을 고르시면 받는 곳이 협회 메일로 채워져 있습니다. 보내기를 누르십시오.")
        } catch (e: Exception) {
            Girok.namgi("bureum_nokeum_bonaegi_mot", mapOf("e" to (e.message ?: "").take(100)))
            Sori.mal("녹음 묶음을 만들지 못했습니다.")
        }
    }

    fun jiugi(c: Context) {
        jari(c).deleteRecursively()
        Girok.namgi("bureum_nokeum_jiugi")
        Sori.mal("담은 녹음을 모두 지웠습니다.")
    }
}

class BureumNokeumHwamyeon : Hwamyeon("부름말 녹음") {
    private var jiulkka = false
    override fun chaeugi(t: GilnunActivity) {
        BureumNokeum.bakkwim = { t.dasiGeurigi() }
        t.geul("하이 길눈과 길눈아를 더 빨리 알아듣는 길눈 전용 감지기를 기르려고 목소리를 담습니다. 갈래 단추를 누르시면 길눈이 안내하고, 삐 소리마다 2초쯤 담습니다. 조용한 곳에서 담아 주십시오. 다른 소리가 섞이거나 말끝이 잘리면 알려 드리고 다시 담습니다. 담은 것은 이 폰에만 있다가 「녹음한 것 보내기」를 누르실 때만 협회로 갑니다.")
        for (m in BureumNokeum.mokrok) {
            val b = t.danchu("${m.ireum} 담기 — ${m.su}번, 지금까지 ${BureumNokeum.su(t, m.k)}개") { t.maikHeorak { ok -> if (ok) BureumNokeum.sijak(t, m) else Sori.mal("마이크 허락이 없어 담지 못합니다.") } }
            b.isEnabled = !BureumNokeum.dolda
        }
        if (BureumNokeum.dolda) {
            t.geul(BureumNokeum.jigeum, keuge = true)
            t.danchu("멈추기") { BureumNokeum.meomchugi() }
        }
        val modu = BureumNokeum.moduSu(t)
        t.danchu("녹음한 것 보내기 — 모두 ${modu}개") { BureumNokeum.bonaegi(t) }.isEnabled = !BureumNokeum.dolda
        if (!jiulkka) {
            t.danchu("녹음한 것 모두 지우기") { jiulkka = true; t.dasiGeurigi(); Sori.mal("담은 녹음 ${modu}개를 모두 지울까요? 되살릴 수 없습니다. 지우기 또는 그만두기를 누르십시오.") }.isEnabled = !BureumNokeum.dolda && modu > 0
        } else {
            t.danchu("지우기 — 담은 녹음 ${modu}개를 모두 지움") { jiulkka = false; BureumNokeum.jiugi(t); t.dasiGeurigi() }
            t.danchu("그만두기") { jiulkka = false; t.dasiGeurigi() }
        }
    }
}
