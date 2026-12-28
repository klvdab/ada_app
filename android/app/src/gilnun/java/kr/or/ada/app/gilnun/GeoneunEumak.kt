// 2.514.0 (261220, 이사장님 발안·결정 17시 26분·31분, 아이폰 GeoneunEumak.swift와 같음) 영상통화를 거는 동안 나는 음악 —
//   가족·지인은 「즐거운 나의 집」, 자원봉사자는 신세계 교향곡 라르고, 현장영상해설사는 「전람회의 그림」 프롬나드
//   말소리를 꺼 두셔도 나고, 길눈이나 톡백이 말하는 동안에는 작아짐. 받으시거나 끝나면 바로 멈춤
package kr.or.ada.app.gilnun

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper

object GeoneunEumak {
    private var player: MediaPlayer? = null
    private val main = Handler(Looper.getMainLooper())
    private var keugi = 0f
    @Volatile private var manjimKkaji = 0L

    private fun pail(g: GinGeupGalrae) = when (g) {
        GinGeupGalrae.JIIN -> "geoneun_gajok.mp3"
        GinGeupGalrae.HAESEOLSA -> "geoneun_haeseol.mp3"
        GinGeupGalrae.HAEBONG, GinGeupGalrae.DOWUM -> "geoneun_bongsa.mp3"
    }

    private val sigye = object : Runnable {
        override fun run() {
            val p = player ?: return
            val mal = Sori.malhaneunJung || System.currentTimeMillis() < manjimKkaji
            val v = if (mal) 0.1f else minOf(0.6f, keugi + 0.15f)
            if (v != keugi) { keugi = v; try { p.setVolume(v, v) } catch (e: Exception) {} }
            main.postDelayed(this, 200)
        }
    }

    fun sijak(c: Context, g: GinGeupGalrae) {
        NunGwanri.gamgi("eumak")   // 2.516.14 할일장 50(걷는 중이면 그대로)
        meomchugi()
        val n = pail(g)
        val p = MediaPlayer()
        try {
            p.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            c.assets.openFd(n).use { p.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            p.isLooping = true
            p.prepare()
            keugi = 0.1f
            p.setVolume(keugi, keugi)
            p.start()
            player = p
            Girok.namgi("geoneun_eumak", mapOf("n" to n))
            main.postDelayed(sigye, 200)
        } catch (e: Exception) {
            try { p.release() } catch (e2: Exception) {}
            Girok.namgi("geoneun_eumak", mapOf("mot" to n, "e" to (e.message ?: "")))
        }
    }

    /** 톡백 커서가 옮겨 가면 그 글을 읽는 동안 작게 */
    fun manjim() { manjimKkaji = System.currentTimeMillis() + 2500 }

    fun meomchugi() {
        main.removeCallbacks(sigye)
        val p = player ?: return
        player = null
        try { p.stop() } catch (e: Exception) {}
        p.release()
    }
}
