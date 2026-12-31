// 안드로이드 길눈 2.516.19 (대클, 할일장 대클 272번, 이사장님 승인 2026-12-31 23시 15분 「그래」) 빠른 부름 — 새 부름말 감지기로 마이크를 들음
//   안드로이드는 하이 길눈 받아쓰기와 이 감지기가 마이크를 함께 쓸 수 없음 → 설정에서 켜신 때만 받아쓰기 대신 이것이 들음(처음은 꺼짐).
//   마이크를 못 열거나 소리가 전혀 안 들어오면 스스로 물러나 전처럼 받아쓰기로 들음.
package kr.or.ada.app.gilnun

import android.annotation.SuppressLint
import android.content.Context
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper

object BureumGwiDeutgi {
    @Volatile var junbi = false; private set
    /** 이 폰에서 소리가 안 들어와 물러남 — 길눈을 다시 켤 때까지 받아쓰기로 */
    @Volatile var mulleonam = false; private set
    private var cheot = true
    private var sem: BureumGwi? = null
    @Volatile private var il: Il? = null
    private val main = Handler(Looper.getMainLooper())
    val dolgoItda: Boolean get() = il != null

    /** 처음 한 번 파일을 읽고, 안에 든 시험 소리로 이 폰의 셈을 본보기 값과 대조 — 판단이 0번이거나 어긋나면 쓰지 않음 */
    fun junbiHagi(c: Context) {
        if (!cheot) return
        cheot = false
        val ac = c.applicationContext
        Thread {
            try {
                val g = BureumGwi(ac.assets.open("BureumGwi.bin").use { it.readBytes() })
                val x = FloatArray(g.siheomSori.size) { g.siheomSori[it] / 32767f }
                val nae = ArrayList<FloatArray>(); val t0 = System.nanoTime()
                var i = 0
                while (i < x.size) { val e = minOf(i + 777, x.size); nae += g.sori(x.copyOfRange(i, e)); i = e }
                val ms = (System.nanoTime() - t0) / 1_000_000
                var cha = 0f
                val gateum = nae.isNotEmpty() && nae.size * 3 == g.siheomGab.size
                if (gateum) for ((k, p) in nae.withIndex()) for (q in 0 until 3) cha = maxOf(cha, kotlin.math.abs(p[q] - g.siheomGab[k * 3 + q]))
                // 셈이 소리보다 느린 폰(절반 넘게 걸림)에서는 쓰지 않음
                val ppareum = ms < x.size / 16 / 2
                g.choGihwa(); sem = g; junbi = gateum && cha < 0.02f && ppareum
                Girok.namgi("gwi_gamji_daejo", mapOf("ok" to junbi, "pandan" to nae.size, "gidae" to g.siheomGab.size / 3, "cha" to cha.toDouble(),
                    "ms" to ms, "sori_ms" to x.size / 16, "pan" to g.pan))
            } catch (e: Throwable) { Girok.namgi("gwi_gamji_mot", mapOf("kkadak" to (e.javaClass.simpleName + " " + (e.message ?: "")).take(100))) }
        }.apply { priority = Thread.MIN_PRIORITY }.start()
    }

    private class Il(val g: BureumGwi, val bureum: (String, Float) -> Unit) : Thread("gn.bureumgwi") {
        @Volatile var geuman = false
        @SuppressLint("MissingPermission")
        override fun run() {
            var ar: AudioRecord? = null
            try {
                val bs = maxOf(AudioRecord.getMinBufferSize(16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT), 6400)
                ar = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, 16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, bs * 2)
                if (ar.state != AudioRecord.STATE_INITIALIZED) { mul("yeolgi"); return }
                ar.startRecording()
                g.choGihwa()
                val b = ShortArray(640); val f = FloatArray(640)   // 0.04초씩
                var bin = 0L; var deureum = false
                while (!geuman) {
                    val r = ar.read(b, 0, b.size)
                    if (r <= 0) { if (!geuman) mul("ilgi$r"); return }
                    if (!deureum) {
                        for (i in 0 until r) if (b[i].toInt() != 0) { deureum = true; break }
                        bin += r
                        // 3초 내내 완전한 무음이면 마이크가 막힌 것
                        if (!deureum && bin > 48000) { mul("mueum"); return }
                    }
                    for (i in 0 until r) f[i] = b[i] / 32767f
                    g.sori(f, r) { k, v -> main.post { if (!geuman) bureum(if (k == 1) "hai" else "gilnuna", v) } }
                }
            } catch (e: Throwable) { if (!geuman) mul(e.javaClass.simpleName) }
            finally {
                try { ar?.stop() } catch (_: Exception) {}
                ar?.release()
            }
        }
        private fun mul(k: String) { mulleonam = true; Girok.namgi("gwi_gamji_mulleonam", mapOf("kkadak" to k)); main.post { if (il === this) il = null } }
    }

    fun yeolgi(bureum: (String, Float) -> Unit) {
        val g = sem ?: return
        if (il != null || !junbi || mulleonam) return
        il = Il(g, bureum).also { it.start() }
    }

    /** 마이크를 놓음 — 이어 여는 명령 듣기가 마이크를 쓸 수 있게 잠깐(길어야 0.25초) 기다림 */
    fun datgi() {
        val i = il ?: return
        il = null; i.geuman = true
        try { i.join(250) } catch (_: InterruptedException) {}
    }
}
