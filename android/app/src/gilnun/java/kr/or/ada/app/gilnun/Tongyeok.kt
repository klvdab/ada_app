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
    // 2.516.9 (이사장님 12-27 14시 16분 「1」) 우리말 밖 85개 나라 말 — gj/eon/eon.py 에서 만듦(아이폰과 같음)
    val eonMok = listOf(
        Triple("영어", "en", "en-US"), Triple("영문", "en", "en-US"), Triple("미국말", "en", "en-US"), Triple("영국말", "en", "en-US"),
        Triple("일본어", "ja", "ja-JP"), Triple("일본말", "ja", "ja-JP"), Triple("일어", "ja", "ja-JP"),
        Triple("중국어", "zh", "zh-CN"), Triple("중국말", "zh", "zh-CN"), Triple("만다린어", "zh", "zh-CN"),
        Triple("대만어", "zh-TW", "zh-TW"), Triple("대만말", "zh-TW", "zh-TW"), Triple("번체 중국어", "zh-TW", "zh-TW"),
        Triple("광둥어", "yue", "zh-HK"), Triple("광동어", "yue", "zh-HK"), Triple("홍콩말", "yue", "zh-HK"), Triple("광둥말", "yue", "zh-HK"),
        Triple("스페인어", "es", "es-ES"), Triple("스페인말", "es", "es-ES"), Triple("서반아어", "es", "es-ES"),
        Triple("프랑스어", "fr", "fr-FR"), Triple("프랑스말", "fr", "fr-FR"), Triple("불어", "fr", "fr-FR"),
        Triple("독일어", "de", "de-DE"), Triple("독일말", "de", "de-DE"), Triple("독어", "de", "de-DE"),
        Triple("러시아어", "ru", "ru-RU"), Triple("러시아말", "ru", "ru-RU"),
        Triple("베트남어", "vi", "vi-VN"), Triple("베트남말", "vi", "vi-VN"), Triple("월남어", "vi", "vi-VN"),
        Triple("태국어", "th", "th-TH"), Triple("태국말", "th", "th-TH"), Triple("타이어", "th", "th-TH"),
        Triple("인도네시아어", "id", "id-ID"), Triple("인도네시아말", "id", "id-ID"),
        Triple("아랍어", "ar", "ar-SA"), Triple("아랍말", "ar", "ar-SA"), Triple("아라비아어", "ar", "ar-SA"),
        Triple("이탈리아어", "it", "it-IT"), Triple("이탈리아말", "it", "it-IT"), Triple("이태리어", "it", "it-IT"), Triple("이태리말", "it", "it-IT"),
        Triple("포르투갈어", "pt", "pt-PT"), Triple("포르투갈말", "pt", "pt-PT"),
        Triple("브라질어", "pt-BR", "pt-BR"), Triple("브라질말", "pt-BR", "pt-BR"), Triple("브라질 포르투갈어", "pt-BR", "pt-BR"),
        Triple("몽골어", "mn", "mn-MN"), Triple("몽골말", "mn", "mn-MN"),
        Triple("필리핀어", "tl", "fil-PH"), Triple("필리핀말", "tl", "fil-PH"), Triple("타갈로그어", "tl", "fil-PH"),
        Triple("힌디어", "hi", "hi-IN"), Triple("인도말", "hi", "hi-IN"), Triple("힌디말", "hi", "hi-IN"),
        Triple("터키어", "tr", "tr-TR"), Triple("터키말", "tr", "tr-TR"), Triple("튀르키예어", "tr", "tr-TR"),
        Triple("우즈베크어", "uz", "uz-UZ"), Triple("우즈벡어", "uz", "uz-UZ"), Triple("우즈베키스탄어", "uz", "uz-UZ"), Triple("우즈베크말", "uz", "uz-UZ"),
        Triple("캄보디아어", "km", "km-KH"), Triple("캄보디아말", "km", "km-KH"), Triple("크메르어", "km", "km-KH"),
        Triple("네팔어", "ne", "ne-NP"), Triple("네팔말", "ne", "ne-NP"),
        Triple("미얀마어", "my", "my-MM"), Triple("미얀마말", "my", "my-MM"), Triple("버마어", "my", "my-MM"),
        Triple("카자흐어", "kk", "kk-KZ"), Triple("카자흐스탄어", "kk", "kk-KZ"), Triple("카자흐말", "kk", "kk-KZ"),
        Triple("말레이어", "ms", "ms-MY"), Triple("말레이시아어", "ms", "ms-MY"), Triple("말레이말", "ms", "ms-MY"),
        Triple("우르두어", "ur", "ur-PK"), Triple("파키스탄어", "ur", "ur-PK"), Triple("우르두말", "ur", "ur-PK"),
        Triple("라오스어", "lo", "lo-LA"), Triple("라오스말", "lo", "lo-LA"), Triple("라오어", "lo", "lo-LA"),
        Triple("벵골어", "bn", "bn-BD"), Triple("방글라데시어", "bn", "bn-BD"), Triple("벵골말", "bn", "bn-BD"),
        Triple("싱할라어", "si", "si-LK"), Triple("스리랑카어", "si", "si-LK"), Triple("스리랑카말", "si", "si-LK"), Triple("싱할라말", "si", "si-LK"),
        Triple("타밀어", "ta", "ta-IN"), Triple("타밀말", "ta", "ta-IN"),
        Triple("텔루구어", "te", "te-IN"), Triple("텔루구말", "te", "te-IN"),
        Triple("마라티어", "mr", "mr-IN"), Triple("마라티말", "mr", "mr-IN"),
        Triple("구자라트어", "gu", "gu-IN"), Triple("구자라트말", "gu", "gu-IN"),
        Triple("펀자브어", "pa", "pa-IN"), Triple("펀자브말", "pa", "pa-IN"),
        Triple("칸나다어", "kn", "kn-IN"), Triple("칸나다말", "kn", "kn-IN"),
        Triple("말라얄람어", "ml", "ml-IN"), Triple("말라얄람말", "ml", "ml-IN"),
        Triple("페르시아어", "fa", "fa-IR"), Triple("이란어", "fa", "fa-IR"), Triple("이란말", "fa", "fa-IR"), Triple("페르시아말", "fa", "fa-IR"),
        Triple("파슈토어", "ps", "ps-AF"), Triple("아프가니스탄어", "ps", "ps-AF"), Triple("파슈토말", "ps", "ps-AF"),
        Triple("히브리어", "he", "he-IL"), Triple("이스라엘어", "he", "he-IL"), Triple("이스라엘말", "he", "he-IL"), Triple("히브리말", "he", "he-IL"),
        Triple("그리스어", "el", "el-GR"), Triple("그리스말", "el", "el-GR"), Triple("희랍어", "el", "el-GR"),
        Triple("네덜란드어", "nl", "nl-NL"), Triple("네덜란드말", "nl", "nl-NL"), Triple("화란어", "nl", "nl-NL"),
        Triple("스웨덴어", "sv", "sv-SE"), Triple("스웨덴말", "sv", "sv-SE"),
        Triple("노르웨이어", "no", "nb-NO"), Triple("노르웨이말", "no", "nb-NO"),
        Triple("덴마크어", "da", "da-DK"), Triple("덴마크말", "da", "da-DK"),
        Triple("핀란드어", "fi", "fi-FI"), Triple("핀란드말", "fi", "fi-FI"),
        Triple("아이슬란드어", "is", "is-IS"), Triple("아이슬란드말", "is", "is-IS"),
        Triple("폴란드어", "pl", "pl-PL"), Triple("폴란드말", "pl", "pl-PL"),
        Triple("체코어", "cs", "cs-CZ"), Triple("체코말", "cs", "cs-CZ"),
        Triple("슬로바키아어", "sk", "sk-SK"), Triple("슬로바키아말", "sk", "sk-SK"),
        Triple("헝가리어", "hu", "hu-HU"), Triple("헝가리말", "hu", "hu-HU"),
        Triple("루마니아어", "ro", "ro-RO"), Triple("루마니아말", "ro", "ro-RO"),
        Triple("불가리아어", "bg", "bg-BG"), Triple("불가리아말", "bg", "bg-BG"),
        Triple("우크라이나어", "uk", "uk-UA"), Triple("우크라이나말", "uk", "uk-UA"),
        Triple("벨라루스어", "be", "be-BY"), Triple("벨라루스말", "be", "be-BY"),
        Triple("크로아티아어", "hr", "hr-HR"), Triple("크로아티아말", "hr", "hr-HR"),
        Triple("세르비아어", "sr", "sr-RS"), Triple("세르비아말", "sr", "sr-RS"),
        Triple("보스니아어", "bs", "bs-BA"), Triple("보스니아말", "bs", "bs-BA"),
        Triple("슬로베니아어", "sl", "sl-SI"), Triple("슬로베니아말", "sl", "sl-SI"),
        Triple("마케도니아어", "mk", "mk-MK"), Triple("마케도니아말", "mk", "mk-MK"),
        Triple("알바니아어", "sq", "sq-AL"), Triple("알바니아말", "sq", "sq-AL"),
        Triple("리투아니아어", "lt", "lt-LT"), Triple("리투아니아말", "lt", "lt-LT"),
        Triple("라트비아어", "lv", "lv-LV"), Triple("라트비아말", "lv", "lv-LV"),
        Triple("에스토니아어", "et", "et-EE"), Triple("에스토니아말", "et", "et-EE"),
        Triple("카탈루냐어", "ca", "ca-ES"), Triple("카탈로니아어", "ca", "ca-ES"), Triple("카탈루냐말", "ca", "ca-ES"),
        Triple("바스크어", "eu", "eu-ES"), Triple("바스크말", "eu", "eu-ES"),
        Triple("갈리시아어", "gl", "gl-ES"), Triple("갈리시아말", "gl", "gl-ES"),
        Triple("아일랜드어", "ga", "ga-IE"), Triple("아일랜드말", "ga", "ga-IE"),
        Triple("웨일스어", "cy", "cy-GB"), Triple("웨일스말", "cy", "cy-GB"),
        Triple("조지아어", "ka", "ka-GE"), Triple("그루지야어", "ka", "ka-GE"), Triple("조지아말", "ka", "ka-GE"),
        Triple("아르메니아어", "hy", "hy-AM"), Triple("아르메니아말", "hy", "hy-AM"),
        Triple("아제르바이잔어", "az", "az-AZ"), Triple("아제르바이잔말", "az", "az-AZ"),
        Triple("키르기스어", "ky", "ky-KG"), Triple("키르기스스탄어", "ky", "ky-KG"), Triple("키르기스말", "ky", "ky-KG"),
        Triple("타지크어", "tg", "tg-TJ"), Triple("타지키스탄어", "tg", "tg-TJ"), Triple("타지크말", "tg", "tg-TJ"),
        Triple("투르크멘어", "tk", "tk-TM"), Triple("투르크멘말", "tk", "tk-TM"),
        Triple("암하라어", "am", "am-ET"), Triple("에티오피아어", "am", "am-ET"), Triple("에티오피아말", "am", "am-ET"), Triple("암하라말", "am", "am-ET"),
        Triple("스와힐리어", "sw", "sw-KE"), Triple("스와힐리말", "sw", "sw-KE"), Triple("케냐어", "sw", "sw-KE"),
        Triple("소말리어", "so", "so-SO"), Triple("소말리아어", "so", "so-SO"), Triple("소말리말", "so", "so-SO"),
        Triple("하우사어", "ha", "ha-NG"), Triple("하우사말", "ha", "ha-NG"),
        Triple("요루바어", "yo", "yo-NG"), Triple("요루바말", "yo", "yo-NG"),
        Triple("줄루어", "zu", "zu-ZA"), Triple("줄루말", "zu", "zu-ZA"),
        Triple("아프리칸스어", "af", "af-ZA"), Triple("남아공어", "af", "af-ZA"), Triple("아프리칸스말", "af", "af-ZA"),
        Triple("자바어", "jv", "jv-ID"), Triple("자바말", "jv", "jv-ID"),
        Triple("라틴어", "la", "la"), Triple("라틴말", "la", "la"),
        Triple("에스페란토어", "eo", "eo"), Triple("에스페란토", "eo", "eo"), Triple("에스페란토말", "eo", "eo"),
        Triple("한국어", "ko", "ko-KR"), Triple("우리말", "ko", "ko-KR"), Triple("한국말", "ko", "ko-KR")
    )
    /** 긴 이름부터 — 「중국어」가 「국어」보다 먼저 */
    private val eonGilGoon = eonMok.sortedByDescending { it.first.length }
    private val eonPat = eonGilGoon.map { e -> Regex(e.first.replace(" ", "").map { Regex.escape(it.toString()) }.joinToString("\\s*") + "\\s*(으로|로)") to e }
    /** 2.516.9 말 이름 찾기 — 「프랑스 말로」「불어로」처럼 이름 뒤에 (으)로, 띄어 말해도 됨. 가장 앞에 나온 것: (코드, 이름, 자리) */
    fun eonChatgi(t: String): Triple<String, String, IntRange>? {
        var best: Triple<String, String, IntRange>? = null
        for ((re, e) in eonPat) { val m = re.find(t) ?: continue; if (best == null || m.range.first < best.third.first) best = Triple(e.second, e.first, m.range) }
        return best
    }
    /** 2.516.11 (이사장님 12-28 0시 20분 「통역끝을 잘 못 알아듣고」) 통역을 마치는 말 — 띄어 쓴 것·비슷하게 들린 것까지(ttuk 한 글, 아이폰과 같음) */
    fun kkeutMal(z: String): Boolean {
        val tong = listOf("통역", "토역", "통영", "통녁", "통연", "통약")
        val kk = listOf("끝", "그만", "멈춰", "꺼", "종료", "마쳐", "마치", "중지", "닫아")
        if (tong.any { t -> kk.any { z.contains(t + it) } }) return true
        return z in setOf("그만", "그만해", "끝", "끝내", "끝내줘", "멈춰", "다멈춰", "모두멈춰", "그만해줘", "끝났어")
    }
    /** 2.516.10 (이사장님 12-27 22시 1분·16분) 서버 목소리(파이퍼, jeom/moksori.php)가 내는 말 — 폰에 그 나라 목소리가 없어도 원어민 목소리로 읽음 */
    val seobeoEon = setOf("af","ar","bg","bn","ca","cs","cy","da","de","el","en","es","et","eu","fa","fi","fr","gu","he","hi","hu","hy","id","is","it","ja","ka","kk","kn","lt","lv","ml","mr","ne","nl","no","pl","pt","pt-BR","ro","ru","si","sk","sl","sq","sr","sv","sw","ta","te","th","tr","uk","ur","vi","zh","zh-TW")
    private const val MOKSORI_JUSO = "https://lvd.ada.or.kr/jeom/moksori.php?k=moksori-ffd32522be63"
    /** 그 나라 목소리가 폰에 있거나 서버가 낼 수 있나 */
    fun moksoriItda(k: String): Boolean = seobeoEon.contains(k) || ponMoksoriItda(k)
    fun ponMoksoriItda(k: String): Boolean = try { (tts?.isLanguageAvailable(Locale.forLanguageTag(moksori(k))) ?: -1) >= TextToSpeech.LANG_AVAILABLE } catch (e: Exception) { false }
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
    /** 2.516.12 할일장 46 (이사장님 12-28 13시 14분, 아이폰과 같음) 메아리 막기 — 길눈이 낸 외국말을 마이크가 되받아 우리말로 엉뚱하게 읽던 일 */
    private val naenMal = mutableListOf<Pair<String, Long>>()
    fun malGatgi(a: String, b: String): Double {
        val x = a.lowercase().filter { it.isLetterOrDigit() }; val y = b.lowercase().filter { it.isLetterOrDigit() }
        if (x.isEmpty() || y.isEmpty()) return 0.0
        if (x.contains(y) || y.contains(x)) return 1.0
        fun bi(c: String): Set<String> = if (c.length < 2) setOf(c) else (0 until c.length - 1).map { c.substring(it, it + 2) }.toSet()
        val p = bi(x); val q = bi(y)
        return p.intersect(q).size.toDouble() / minOf(p.size, q.size)
    }
    private fun meariInga(won: String): String? {
        val jigeum = System.currentTimeMillis()
        val mok = synchronized(naenMal) { naenMal.toList() }
        for ((t, d) in mok.reversed()) if (jigeum - d < 60000 && malGatgi(won, t) >= 0.6) return "gatda"
        if (jigeum - oegukKkeutT < 3000 && won.count { it.isLetter() } <= 8) return "jjalda"
        return null
    }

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
    private var oegukPl: android.media.MediaPlayer? = null
    /** 2.516.11 (이사장님 12-28 0시 20분) 하던 일 멈추기 — 나오던 외국말 소리를 곧바로 멈춤(아이폰과 같음) */
    fun oegukGeuman() {
        main.post {
            ihuJul.clear()
            try { oegukPl?.stop() } catch (e: Exception) {}
            try { oegukPl?.release() } catch (e: Exception) {}
            oegukPl = null
            try { tts?.stop() } catch (e: Exception) {}
            oegukMalJung = false
        }
    }
    fun oegukMal(t: String, eon: String, gidarimMs: Long, ihu: () -> Unit) {
        synchronized(naenMal) { naenMal.add(t to System.currentTimeMillis()); if (naenMal.size > 6) naenMal.removeAt(0) }   // 2.516.12 할일장 46 메아리 막기
        var n = 0
        // 2.516.10 서버 목소리는 기다리는 동안 미리 받아 둠(8초 안에 못 받으면 폰 목소리)
        val seobeoPail = java.util.concurrent.atomic.AtomicReference<java.io.File?>(null)
        val seobeoKkeut = java.util.concurrent.atomic.AtomicBoolean(!seobeoEon.contains(eon))
        if (!seobeoKkeut.get()) Thread {
            val t0 = System.currentTimeMillis(); var ok = false
            try {
                val u = java.net.URL(MOKSORI_JUSO + "&eon=" + java.net.URLEncoder.encode(eon, "UTF-8") + "&t=" + java.net.URLEncoder.encode(t.take(800), "UTF-8"))
                val c = u.openConnection() as java.net.HttpURLConnection
                c.connectTimeout = 5000; c.readTimeout = 8000
                if (c.responseCode == 200) {
                    val b = c.inputStream.use { it.readBytes() }
                    if (b.size > 100) { val f = java.io.File(ctx?.cacheDir, "oeguk_moksori.wav"); f.writeBytes(b); seobeoPail.set(f); ok = true }
                }
                c.disconnect()
            } catch (e: Exception) {}
            Girok.namgi("moksori_seobeo", mapOf("eon" to eon, "ok" to ok, "cho" to ((System.currentTimeMillis() - t0) / 100).toInt()))
            seobeoKkeut.set(true)
        }.start()
        fun malhagi() {
            val f = seobeoPail.get()
            if (f != null) {
                try {
                    oegukPl?.release()
                    val pl = android.media.MediaPlayer()
                    pl.setDataSource(f.absolutePath)
                    pl.setOnCompletionListener { it.release(); if (oegukPl === it) oegukPl = null; main.post { oegukMalJung = false; oegukKkeutT = System.currentTimeMillis(); ihu() } }
                    pl.setOnErrorListener { mp, _, _ -> mp.release(); if (oegukPl === mp) oegukPl = null; main.post { oegukMalJung = false; ihu() }; true }
                    pl.prepare(); oegukPl = pl; oegukMalJung = true; pl.start()
                    return
                } catch (e: Exception) { oegukPl = null; oegukMalJung = false }
            }
            if (!ponMoksoriItda(eon)) {
                Sori.mal("지금은 그 나라 목소리를 받지 못해 소리로 읽어 드리지 못합니다. 인터넷 연결을 확인해 주십시오.")
                keugeBoyeo(ireum(eon), t)
                ihu(); return
            }
            val tt = tts
            if (tt == null || !ttsJunbi) { Sori.mal(t); ihu(); return }
            tt.language = Locale.forLanguageTag(moksori(eon))
            val id = "ty" + System.currentTimeMillis()
            ihuJul[id] = ihu
            oegukMalJung = true
            tt.speak(t, TextToSpeech.QUEUE_FLUSH, Bundle(), id)
        }
        fun gidarigi() {
            if ((Sori.malhaneunJung || !seobeoKkeut.get()) && n < 40) { n += 1; main.postDelayed({ gidarigi() }, 200); return }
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
        if (dolda && kkeutMal(z)) { kkeut("malsseum"); dap("통역을 마칩니다.", false); return true }
        if (z.contains("통역") && !z.contains("통역사") && (z.contains("해줘") || z.contains("시작") || z.contains("켜") || z.contains("하자") || z.endsWith("통역")) && !z.contains("끝") && !z.contains("그만")) {
            val mok = eonMok.firstOrNull { it.second != "ko" && z.contains(it.first) }?.second ?: ""
            sijak(mok, dap); return true
        }
        // 2.516.9 (할일장 대클 2번, 이사장님 12-27 14시 13~16분 「1」, 아이폰과 같음) 「번역」 없이도 — 「○○를 영어로 해 봐」「○○ 프랑스 말로 해 봐」「프랑스 말로」
        val beonyeokMal = z.contains("번역") && !z.contains("번역가")
        val ez = eonChatgi(z)
        var eonMal = false
        if (ez != null) {
            val dwi = z.substring(ez.third.last + 1)
            // 2.516.16 (할일장 대클 3번, 아이폰과 같음) 「러시아 말로 안녕하세요라고 해」처럼 말 이름 뒤에 옮길 말이 오는 것도
            val haeMal = dwi.isEmpty() || listOf("해봐", "해줘", "해주", "말해", "바꿔", "옮겨", "알려", "뭐라고", "어떻게", "뭐야", "뭔지", "하면", "번역", "얘기해", "읽어줘", "라고해", "라고말", "라고얘기").any { dwi.contains(it) }
            val dareunIl = listOf("된", "쓰인", "적힌", "가자", "가는", "길찾", "찾아", "전화", "검색", "틀어", "들려", "설정").any { dwi.startsWith(it) }
            eonMal = haeMal && !dareunIl
        }
        if (!beonyeokMal && !eonMal) {
            val p = gidarimMok
            if (p != null && System.currentTimeMillis() < p.second && z.isNotEmpty() && z.length <= 100 && listOf("그만", "취소", "아니", "됐어", "됐다").none { z.contains(it) }) {
                gidarimMok = null; beonyeokHagi(won.trim(), p.first, dap); return true
            }
            return false
        }
        gidarimMok = null
        if ((ez == null || ez.first == "ko") && listOf("방금", "이글", "읽은", "이거", "그거", "간판").any { z.contains(it) }) {
            if (banggeum.isEmpty()) { dap("카메라 눈이 아직 읽은 글이 없습니다. 카메라를 글에 대고 글 읽어 줘라고 하신 뒤 번역해 줘라고 하십시오.", false); return true }
            Girok.namgi("beonyeok", mapOf("jong" to "banggeum"))
            dap("우리말로 옮기는 중입니다.", false)
            geul(banggeum, "ko") { r ->
                if (r == null) dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false)
                else dap(if (r.beon.isEmpty()) "옮길 외국 글이 없습니다." else (if (r.eonIreum.isEmpty()) "" else r.eonIreum + "를 ") + "우리말로 옮기면, " + r.beon, false)
            }
            return true
        }
        val ew = eonChatgi(won)
        val e = ew ?: ez
        if (e == null) { dap("어느 나라 말로 옮길까요? 예를 들어 감사합니다를 영어로 해 줘라고 말씀해 주십시오.", true); return true }
        var g = if (ew != null) won.substring(0, ew.third.first) else ""
        g = g.replace(Regex("(이라는\\s*말|라는\\s*말|이란\\s*말|란\\s*말|을|를|은|는)?\\s*$"), "").replace(Regex("^(번역해\\s*줘|번역)\\s*"), "").trim()
        if (Regex("^(이|그|저|방금|방금\\s*그)\\s*(말|거|것|문장)$").matches(g)) g = ""   // 「이 말 중국어로」 — 방금 옮긴 말
        // 2.516.16 「러시아 말로 안녕하세요라고 해」 — 말 이름 뒤 「…라고」 앞의 말을 옮김(아이폰과 같음)
        if (MalSajeon.ttuk(g).isEmpty() && ew != null) {
            val dwiW = won.substring(ew.third.last + 1)
            val i = dwiW.lastIndexOf("라고")
            if (i > 0) { val a = dwiW.substring(0, i).trim().trim('.', ',', '?', '!', ' '); if (MalSajeon.ttuk(a).isNotEmpty()) g = a }
        }
        if (MalSajeon.ttuk(g).isEmpty()) {
            val m = majimakWon
            if (m != null && System.currentTimeMillis() - m.second < 120000) g = m.first
            else { gidarimMok = e.first to System.currentTimeMillis() + 30000; dap("무엇을 ${ireum(e.first)}로 옮길까요? 옮길 말을 말씀해 주십시오.", true); return true }
        }
        beonyeokHagi(g, e.first, dap)
        return true
    }
    private var gidarimMok: Pair<String, Long>? = null
    private var majimakWon: Pair<String, Long>? = null
    /** 글을 mok 말로 옮겨 읽어 드림 — 목소리가 없으면 까닭을 말하고 화면에 크게 */
    private fun beonyeokHagi(g: String, mok: String, dap: (String, Boolean) -> Unit) {
        majimakWon = g to System.currentTimeMillis()
        Girok.namgi("beonyeok", mapOf("jong" to "geul", "mok" to mok, "geulja" to g.length))
        geul(g, mok) { r ->
            if (r == null || r.beon.isEmpty()) { dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return@geul }
            if (mok == "ko") { dap("우리말로는 ${r.beon}", false); return@geul }
            val nm = ireum(mok)
            majimakOeguk = r.beon to mok
            if (!moksoriItda(mok)) {
                Girok.namgi("beonyeok_moksori_eopseum", mapOf("mok" to mok))
                keugeBoyeo(nm, r.beon)
                dap("${nm}로 옮겼습니다. 이 말은 폰에 목소리가 없어 소리로 읽어 드리지 못합니다. 화면에 크게 띄웠으니 상대분께 보여 주십시오." + (if (r.bareum.isEmpty()) "" else " 읽는 소리는 ${r.bareum}입니다."), false)
                return@geul
            }
            // 2.516.10 (이사장님 12-27 22시 36분) 「○○로는 이렇습니다」·「읽는 소리는」 같은 말 없이 옮긴 말만 그 나라 목소리로
            dap("", false)
            oegukMal(r.beon, mok, 200) {}
        }
    }
    /** 옮긴 글을 화면 가득 크게 — 상대에게 보여 주기(검은 바탕 흰 글자, 닫기 단추) */
    private fun keugeBoyeo(ireum: String, geul: String) {
        val a = MalHagi.hwalseong?.get() ?: return
        a.runOnUiThread {
            try {
                val d = android.app.Dialog(a, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
                val bon = android.widget.LinearLayout(a).apply { orientation = android.widget.LinearLayout.VERTICAL; setBackgroundColor(android.graphics.Color.BLACK); setPadding(40, 40, 40, 40) }
                bon.addView(android.widget.Button(a).apply { text = "닫기"; textSize = 22f; isAllCaps = false; setOnClickListener { d.dismiss(); Sori.mal("닫았습니다.") } })
                bon.addView(android.widget.TextView(a).apply { text = ireum; textSize = 26f; setTextColor(android.graphics.Color.WHITE) })
                val sc = android.widget.ScrollView(a)
                sc.addView(android.widget.TextView(a).apply { text = geul; textSize = 44f; setTextColor(android.graphics.Color.WHITE); setTextIsSelectable(true) })
                bon.addView(sc)
                d.setContentView(bon); d.show()
            } catch (e: Exception) { }
        }
    }

    // MARK: 통역

    @Volatile var dolda = false
        private set
    private var sangdae = ""
    @Volatile private var bonaeneunJung = false
    private var majimakMalT = 0L

    private val malHaneun: Boolean get() = Sori.malhaneunJung || oegukMalJung || System.currentTimeMillis() - oegukKkeutT < 1500

    fun sijak(mok: String, dap: (String, Boolean) -> Unit) {
        val c = ctx ?: run { dap("통역을 준비하지 못했습니다.", false); return }
        if (ContextCompat.checkSelfPermission(c, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) { dap("마이크를 쓸 수 없습니다. 설정 탭의 마이크 허락을 눌러 길눈의 마이크를 켜 주십시오.", false); return }
        if (mok.isNotEmpty()) sangdae = mok
        if (dolda) { dap("통역 중입니다." + if (sangdae.isEmpty()) "" else " 상대는 ${ireum(sangdae)}입니다.", false); return }
        NunGwanri.gamgi("tongyeok", georeumDo = true)   // 2.516.14 할일장 50
        dolda = true
        majimakMalT = System.currentTimeMillis()
        Girok.namgi("tongyeok_sijak", mapOf("mok" to sangdae))
        HaiGilnun.nokeumJung = true; HaiGilnun.datgi()
        dap("통역을 시작합니다. 폰을 상대와 사이에 두십시오. 상대가 말하면 우리말로 옮기고, 우리말로 말씀하시면 " + (if (sangdae.isEmpty()) "상대의 말" else ireum(sangdae)) + "로 옮겨 크게 말합니다. 길눈아 하고 부르지 않고 그냥 말씀하시면 됩니다. 마치시려면 통역 끝이라고 하십시오.", false)   // 2.516.16 부르지 않아도 됨을 알림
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

    /** 2.516.16 (할일장 대클 29번, 이사장님 12-28 22시 41분 「그래」, 아이폰과 같음) 통역 중 「길눈아」 하고 하신 우리말을 말로 하기가 넘겨주면 상대의 말로 옮겨 크게 */
    @Volatile private var malroT = 0L
    private val mainH = android.os.Handler(android.os.Looper.getMainLooper())
    fun malroOmgigi(t: String, beon: Int = 0) {
        if (!dolda) return
        val w = t.trim()
        if (w.isEmpty()) return
        if (bonaeneunJung && beon < 20) { mainH.postDelayed({ malroOmgigi(t, beon + 1) }, 500); return }
        malroT = System.currentTimeMillis(); majimakMalT = malroT
        val mok = if (sangdae.isEmpty()) "en" else sangdae
        Girok.namgi("tongyeok_malro", mapOf("geulja" to w.length, "mok" to mok))
        bonaeneunJung = true
        Eum.naegi(EumJong.TONGYEOK)
        geul(w, mok) { r ->
            bonaeneunJung = false
            if (!dolda) return@geul
            if (r == null || r.beon.isEmpty()) { Sori.mal("지금은 옮기지 못했습니다. 다시 말해 주십시오."); return@geul }
            oegukMal(r.beon, mok, 0) {}
        }
    }

    private fun hanmadi(pcm: ByteArray) {
        if (System.currentTimeMillis() - malroT < 4000) return   // 2.516.16 말로 하기가 막 넘겨준 말과 같은 소리
        majimakMalT = System.currentTimeMillis()
        bonaeneunJung = true
        Eum.naegi(EumJong.TONGYEOK)   // 2.516.11 통역에만 쓰는 한 음
        bonae(mapOf("dev" to Seoljeong.dev, "a" to "sori", "mok" to "ko", "eon" to sangdae), wav(pcm)) { g, why ->
            bonaeneunJung = false
            if (!dolda) return@bonae
            if (g == null) { Sori.mal(if (why == "hando") "지금은 통역 한도가 찼습니다. 잠시 뒤 다시 말해 주십시오." else "알아듣지 못했습니다. 다시 말해 주십시오."); return@bonae }
            if (g.won.isEmpty()) return@bonae
            // 2.516.12 (12-28 8시 56분 기록, 아이폰과 같음) 들은 말이 한글이면 재민이 붙인 언어와 상관없이 이사장님 말로 봄
            val hangul = g.won.count { it in '\uAC00'..'\uD7A3' }
            val geulja = g.won.count { it.isLetter() }
            val urimal = g.eon == "ko" || (geulja > 0 && hangul * 2 >= geulja)
            Girok.namgi("tongyeok_hanmadi", mapOf("eon" to g.eon, "geulja" to g.won.length, "urimal" to urimal))
            if (urimal) {
                val z = MalSajeon.ttuk(g.won)
                if (kkeutMal(z)) { kkeut("mal"); Sori.mal("통역을 마칩니다."); return@bonae }
                val mok = if (sangdae.isEmpty()) "en" else sangdae
                bonaeneunJung = true
                geul(g.won, mok) { r ->
                    bonaeneunJung = false
                    if (dolda && r != null && r.beon.isNotEmpty()) oegukMal(r.beon, mok, 0) {}
                }
            } else {
                meariInga(g.won)?.let { w -> Girok.namgi("tongyeok_meari", mapOf("iyu" to w, "eon" to g.eon, "geulja" to g.won.length)); return@bonae }
                if (sangdae.isEmpty() && g.eon.isNotEmpty()) { sangdae = g.eon; Sori.mal("상대는 ${if (g.eonIreum.isEmpty()) ireum(g.eon) else g.eonIreum}로 말합니다.") }
                Sori.mal(if (g.beon.isEmpty()) "알아듣지 못했습니다." else g.beon)
            }
        }
    }
}
