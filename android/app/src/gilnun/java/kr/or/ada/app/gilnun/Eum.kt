// 안드로이드 길눈 — 알림 소리(2.2.0, 빌드 261002-A4, 대표님 지시: 점지도 따라 걷기를 안드로이드에도)
// 아이폰 SoriEngine.sori 와 같은 높이·길이의 짧은 소리를 그 자리에서 만들어 냅니다(소리 파일 없음).
// 길 안내 소리 자리(USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)로 내므로 음악을 들으셔도 함께 들립니다.
//   확신 880 · 경고 440 두 번 · 도착 660-880-1100
//   점지도 위를 제대로 디딤 1320 짧게 · 반 걸음 비켜남 700 · 한 걸음 벗어남 330-247 낮은 두 소리 · 돌아옴 880-1320 오르는 두 소리
// 2.4.0(빌드 261002-A7, 대표님 지시) 말로 하기 — 딩동 1318.5-1046.5(이제 말씀하십시오), 땡 1320(다 들었음). 아이폰과 같은 값.
//   마이크가 열려 있는 동안은 경고음·벗어남·딩동·땡만 내고 나머지는 쉼(아이폰 myeongryeongDeutneunJung 과 같음)
// 2.6.0(빌드 261002-A9, 대표님 지시) 긴급통화 중에는 알림 소리를 내지 않음(아이폰 SoriEngine.sori 와 같음)
package kr.or.ada.app.gilnun

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin

enum class EumJong { HWAKSIN, GYEONGGO, DOCHAK, JEOMOK, BIKYEO, BEOSEO, DORAOM, DINGDONG, TTAENG, TTINGTTING, TTAENGTTAENG, NAERIM, TONGYEOK, BUJEO0, BUJEO1, BUJEO2, BUJEO3, BUJEO4 }   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람(NAERIM)

object Eum {
    private const val SR = 22050
    private val main = Handler(Looper.getMainLooper())
    private val gotgan = HashMap<EumJong, ShortArray>()

    /** (높이 Hz, 길이 초) 조각 — 높이 0 은 쉼. 아이폰과 같은 값 */
    private fun jogak(j: EumJong): List<Pair<Double, Double>> = when (j) {
        EumJong.HWAKSIN -> listOf(880.0 to 0.08)
        EumJong.GYEONGGO -> listOf(440.0 to 0.15, 0.0 to 0.08, 440.0 to 0.15)
        // 2.513.0 경고 부저(아이폰과 같은 값) — 0 낙상·턱, 1 건널목, 2 막다른 길, 3 고칠 곳, 4 그 밖
        EumJong.BUJEO0 -> listOf(330.0 to 0.16, 0.0 to 0.06, 330.0 to 0.16, 0.0 to 0.06, 330.0 to 0.16)
        EumJong.BUJEO1 -> listOf(880.0 to 0.16, 587.0 to 0.16, 880.0 to 0.16, 587.0 to 0.16)
        EumJong.BUJEO2 -> listOf(294.0 to 0.9)
        EumJong.BUJEO3 -> listOf(440.0 to 0.15, 0.0 to 0.08, 440.0 to 0.15)
        EumJong.BUJEO4 -> listOf(440.0 to 0.45)
        EumJong.DOCHAK -> listOf(660.0 to 0.12, 0.0 to 0.04, 880.0 to 0.12, 0.0 to 0.04, 1100.0 to 0.22)
        EumJong.JEOMOK -> listOf(1320.0 to 0.07)
        EumJong.BIKYEO -> listOf(700.0 to 0.12)
        EumJong.BEOSEO -> listOf(330.0 to 0.2, 0.0 to 0.07, 247.0 to 0.26)
        EumJong.DORAOM -> listOf(880.0 to 0.08, 0.0 to 0.04, 1320.0 to 0.1)
        EumJong.DINGDONG -> listOf(1318.5 to 0.14, 0.0 to 0.03, 1046.5 to 0.3)
        EumJong.TTAENG -> listOf(1320.0 to 0.2)
        // 2.515.0 (이사장님 12-22 14시 20분) 점지도에서 9시 쪽으로 비켜나면 띵띵(높고 짧은 두 소리), 3시 쪽으로 비켜나면 땡땡(낮은 두 소리) — 아이폰과 같은 값
        EumJong.TTINGTTING -> listOf(1568.0 to 0.07, 0.0 to 0.06, 1568.0 to 0.07)
        EumJong.TTAENGTTAENG -> listOf(784.0 to 0.1, 0.0 to 0.06, 784.0 to 0.1)
        EumJong.NAERIM -> listOf(880.0 to 0.15, 0.0 to 0.05, 1175.0 to 0.15, 0.0 to 0.12, 880.0 to 0.15, 0.0 to 0.05, 1175.0 to 0.25)   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람(아이폰 naerimAllam 과 같은 값)
        EumJong.TONGYEOK -> listOf(466.0 to 0.25)   // 2.516.11 (이사장님 12-28 「1음자리로해」) 통역 한 음, 아이폰과 같은 값
    }

    private fun mandeulgi(jg: List<Pair<Double, Double>>): ShortArray {
        var modu = 0
        for ((_, len) in jg) modu += (SR * len).toInt()
        val out = ShortArray(modu)
        var w = 0
        for ((f, len) in jg) {
            val n = (SR * len).toInt()
            for (i in 0 until n) {
                if (f == 0.0) { out[w++] = 0; continue }
                val gajangjari = min(i, n - i).toDouble() / (SR * 0.01)   // 앞뒤 0.01초는 부드럽게(딸깍 소리 막음)
                val env = min(1.0, gajangjari)
                val v = sin(2 * PI * f * i / SR) * 0.5 * env
                out[w++] = (v * 32767).toInt().toShort()
            }
        }
        return out
    }

    // 2.513.0 부르시거나 화면을 만지시면 울리던 부저를 바로 멈춤
    private var bujeoT: AudioTrack? = null
    private var bujeoKkeut = 0L
    fun bujeoMeomchugi(): Boolean {
        if (System.currentTimeMillis() > bujeoKkeut) return false
        bujeoKkeut = 0L
        try { bujeoT?.pause(); bujeoT?.flush() } catch (e: Exception) {}
        bujeoT = null
        return true
    }

    /** 소리 하나 내기 — 겹쳐도 되고, 다 나면 스스로 치움 */
    fun naegi(j: EumJong) {
        main.post {
            if (Sori.malAnham) return@post   // 2.6.0 긴급통화 중에는 알림 소리도 내지 않음(아이폰과 같음)
            // 2.516.11 통역 중에는 통역 소리와 위험·벗어남·도착·내리기 알림만(아이폰과 같음)
            if (Tongyeok.dolda && j.ordinal < EumJong.BUJEO0.ordinal && j !in setOf(EumJong.TONGYEOK, EumJong.GYEONGGO, EumJong.BEOSEO, EumJong.DORAOM, EumJong.TTINGTTING, EumJong.TTAENGTTAENG, EumJong.DOCHAK, EumJong.NAERIM)) return@post
            if (Sori.deutneunJung && j.ordinal < EumJong.BUJEO0.ordinal && j != EumJong.GYEONGGO && j != EumJong.BEOSEO && j != EumJong.DINGDONG && j != EumJong.TTAENG && j != EumJong.NAERIM) return@post
            val s = gotgan.getOrPut(j) { mandeulgi(jogak(j)) }
            val t = teulgi(s)
            if (j.ordinal >= EumJong.BUJEO0.ordinal) { bujeoT = t; bujeoKkeut = System.currentTimeMillis() + 1100 }
        }
    }

    // 2.504.0 (261213-A111, 이사장님 12-13 15시 4분 「1」, 아이폰 SoriJong.josaDan·josaKkeut 과 같은 값) 비행기 빈자리 찾기 진행 음향
    //   항공사 하나 끝날 때마다 한 단계 높게(도·레·미·파·솔·라·시·높은 도), 그사이 같은 음을 1초마다. 다 찾으면 오르는 세 음
    private val josaGyeong = doubleArrayOf(523.25, 587.33, 659.25, 698.46, 783.99, 880.0, 987.77, 1046.5)
    private val josaGotgan = HashMap<Int, ShortArray>()
    fun josaDan(d: Int) {
        main.post {
            if (Sori.malAnham || Sori.deutneunJung) return@post   // 말씀을 듣는 동안(「그만」)은 쉼
            val k = d.coerceIn(0, 7)
            teulgi(josaGotgan.getOrPut(k) { mandeulgi(listOf(josaGyeong[k] to 0.12)) }, 0.4f)   // 2.504.0 (261213-A118, 이사장님 20시 48분 「볼륨을 반으로」) 0.8 → 0.4
        }
    }
    fun josaKkeut() {
        main.post {
            if (Sori.malAnham) return@post
            teulgi(josaGotgan.getOrPut(99) { mandeulgi(listOf(1046.5 to 0.1, 0.0 to 0.03, 1318.5 to 0.1, 0.0 to 0.03, 1568.0 to 0.25)) })
        }
    }

    private fun teulgi(s: ShortArray, bol: Float = 0.8f): AudioTrack? {
            if (s.isEmpty()) return null
            try {
                val t = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(SR)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .setBufferSizeInBytes(s.size * 2)
                    .build()
                t.write(s, 0, s.size)
                t.setVolume(bol)
                t.play()
                val gil = s.size * 1000L / SR + 200
                main.postDelayed({
                    try { t.stop() } catch (e: Exception) {}
                    t.release()
                }, gil)
                return t
            } catch (e: Exception) {
                Girok.namgi("eum_oryu", mapOf("e" to (e.message ?: "")))
                return null
            }
    }
}
