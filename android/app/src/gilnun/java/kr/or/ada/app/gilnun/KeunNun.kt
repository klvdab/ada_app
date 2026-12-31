// 안드로이드 길눈 — 큰 눈(장면 해설) 2.516.4 과제 27 (대클, 이사장님 12-25 「안드로이드에도 큰 눈」, 아이폰 KeunNun.swift 사진 방식과 같은 서버·같은 잣대)
//   카메라 눈(BogiNun)이 떠 있는 동안 장면을 나누어 받아, 장면이 바뀌면 사진 한 장을 협회 서버(keunnun.php)를 거쳐 재민에게 보내
//   16대 원칙대로 엮은 해설을 받아 읽어 드림. 서버가 칸을 엮고 조각(false 등)을 거름.
//   세 모드(아이폰과 같음): 보행모드(걸을 때 3초마다 걸어가는 쪽만 짧게), 드라이빙모드(차가 달릴 때 6초마다 새로 나타난 것만), 상세모드(멈추면 장면이 바뀔 때 자세히).
//   「자세히 봐 줘」라고 하시면 곧바로 자세히. 20초 안에 거의 같은 해설은 다시 읽지 않음. 사진은 서버에 남기지 않음.
package kr.or.ada.app.gilnun

import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import kotlin.math.abs

object KeunNun : KameraNunBupum {
    override val ireum = "큰 눈"
    @Volatile override var kyeojim = false
        private set
    private val main = Handler(Looper.getMainLooper())

    enum class Modeu(val ireum: String) { BOHAENG("보행모드"), DEURAIBING("드라이빙모드"), SANGSE("상세모드") }
    @Volatile var modeu = Modeu.SANGSE
        private set
    private var butdeum = false
    private var meomchumT = 0L
    // 2.516.9 (대클, 할일장 대클 1번, 이사장님 12-27 13시 59분 「1」) 차 안에서 신호마다 바뀌며 떠들던 것 고침 — 아이폰 NunModeu 와 같은 규칙
    private var hubo: Modeu? = null
    private var huboT = 0L
    private var naerimT = 0L
    private var georeumT = 0L
    private var salpinT = 0L

    @Volatile private var boneneunJung = false
    @Volatile private var bonaenT = 0L
    private var bonaenJimun: FloatArray? = null
    private var apJimun: FloatArray? = null
    @Volatile private var yocheong: String? = null
    private var ijeon = ""
    private var malhanMal = ""
    private var malhanT = 0L
    private var handoT = 0L
    private var httpMot = 0              // 2.516.19 잇달아 대답을 못 받은 수
    private var mothaeAllim = false

    /** 카메라 눈이 뜨면(BogiNun) */
    fun sijak() {
        if (kyeojim) return
        if (!GineungPan.doena("keunnun", false)) return
        kyeojim = true
        bonaenJimun = null; apJimun = null; ijeon = ""; butdeum = false; modeu = Modeu.SANGSE
        if (System.currentTimeMillis() - daegiJasehiT < 10_000) yocheong = "jasehi"   // 2.516.17
        daegiJasehiT = 0L
        BogiNun.ilkkunNeoki(this, 700L) { j -> jangBatgi(j) }
        Girok.namgi("keunnun_sijak")
    }

    override fun kkeugi(malHagi: Boolean) {
        if (!kyeojim) return
        kyeojim = false
        BogiNun.ilkkunPpaegi(this)
        Girok.namgi("keunnun_kkeut")
    }

    /** 「자세히 봐 줘」 */
    fun jasehi(): Boolean {
        if (!kyeojim) return false
        yocheong = "jasehi"
        return true
    }
    /** 2.516.17 (이사장님 12-28 22시 23분 직접 시험, 아이폰과 같음) 눈이 감겨 있을 때 「자세히 봐 줘」 — 눈을 뜬 뒤 10초 안에 큰 눈이 켜지면 첫 장을 자세히 */
    @Volatile private var daegiJasehiT = 0L
    fun jasehiDaegi() { daegiJasehiT = System.currentTimeMillis() }

    /** 2.516.17 (할일장 대클 3번, 이사장님 12-28 21시 44분 「그래」, 아이폰과 같음) 「지금은 큰 눈이 보는 거니」 — 물음인가 */
    fun keunNunMureum(z: String): Boolean =
        z.length <= 20 && z.contains("큰눈") && !z.contains("꺼") && !z.contains("켜줘") &&
            listOf("보는거", "보고있", "보니", "보냐", "보나", "켜져", "켜졌", "켜있", "떠있", "떴", "뜬거", "뜨고", "하는거", "하고있", "돌아가", "작동").any { z.contains(it) }
    fun keunNunDap(): String = when {
        !BogiNun.kyeojim -> "지금은 카메라 눈이 감겨 있어 큰 눈도 보지 않습니다. 눈 떠 줘라고 하시면 봅니다."
        kyeojim -> "네, 지금 큰 눈이 보고 있습니다. 지금 " + modeu.ireum + "입니다."
        else -> "지금은 폰 카메라 눈만 보고 있고, 큰 눈은 쉬고 있습니다."
    }

    /** 「보행모드」「드라이빙모드」「상세모드」「자동모드」(옛 말 「저절로모드」도 알아들음) */
    fun modeuMal(z: String): Boolean {
        // 2.516.9 「무슨 모드」「지금 모드」「어떤 모드」 — 지금 모드를 답함
        if (z.contains("무슨모드") || z.contains("지금모드") || z.contains("어떤모드") || z.contains("모드뭐") || z.contains("몇모드")) {
            Sori.mal("지금 " + modeu.ireum + "입니다. " + (if (butdeum) "말로 정하신 모드입니다. 자동모드라고 하시면 저절로 바꿉니다." else "자동모드라 걷기, 차, 멈춤에 따라 저절로 바뀝니다."))
            return true
        }
        val m = when {
            z.contains("드라이빙모드") && !z.contains("꺼") && !z.contains("끝") -> Modeu.DEURAIBING
            z.contains("보행모드") || z.contains("걷기모드") || z.contains("길이동모드") -> Modeu.BOHAENG
            z.contains("상세모드") || z.contains("자세히모드") -> Modeu.SANGSE
            z.contains("자동모드") || z.contains("저절로모드") -> null
            else -> return false
        }
        if (m == null) { butdeum = false; hubo = null; naerimT = 0L; Sori.mal("자동모드입니다. 걸으시면 보행모드, 차를 타시면 드라이빙모드, 멈추시면 상세모드로 바꿉니다. 차 안에서는 신호에 서도 드라이빙모드 그대로입니다."); return true }
        butdeum = true
        if (modeu != m) { modeu = m; Girok.namgi("nun_modeu", mapOf("modeu" to m.name.lowercase(), "butdeum" to true)) }
        Sori.mal(m.ireum + "입니다.")
        return true
    }

    private var ppareunT = 0L   // 2.516.10 빠르기가 초속 4미터를 넘기 시작한 때
    private fun modeuSalpigi() {
        if (butdeum) return
        val now = System.currentTimeMillis()
        if (now - salpinT < 1000) return
        salpinT = now
        // 2.516.10 (아이폰과 같음) 오차 30미터 안의 위성 자리 빠르기만 믿고, 초속 4미터를 4초 넘게 이어야 차로 봄(지하·건물 안 튄 자리로 차라 하던 일)
        val w = Wichi.jigeum
        val sok = if (w != null && w.ochae > 0 && w.ochae <= 30 && !w.jjimjak && !w.georeumChu) w.sokdo else 0.0
        if (sok > 4.0) { if (ppareunT == 0L) ppareunT = now } else ppareunT = 0L
        val ppareum = ppareunT != 0L && now - ppareunT >= 4000
        val yj = YeojeongEngine.jigeum
        val chaYeojeong = yj != null && yj.talgeot == Talgeot.CHA && yj.danggye != Danggye.DOCHAK
        val chaDochak = yj != null && yj.talgeot == Talgeot.CHA && yj.danggye == Danggye.DOCHAK
        val annae = AnnaeEngine.namEunGeori != null
        val georeum = sok in 0.5..2.6
        val chaSinho = ppareum || (chaYeojeong && sok > 1.5)
        if (georeum) { if (georeumT == 0L) georeumT = now } else georeumT = 0L
        val georeumGan = if (georeumT == 0L) 0L else now - georeumT
        // ① 차 안 — 드라이빙모드를 붙듦(신호·막힘으로 서도 그대로)
        if (modeu == Modeu.DEURAIBING) {
            hubo = null
            if (chaSinho) { naerimT = 0L; return }
            if (naerimT == 0L) naerimT = now
            val gan = now - naerimT
            if ((georeumGan >= 20000 && gan >= 20000) || (chaDochak && gan >= 8000)) { naerimT = 0L; bakkugi(if (georeum || annae) Modeu.BOHAENG else Modeu.SANGSE) }
            else if (!georeum && gan >= 120000) { naerimT = 0L; bakkugi(Modeu.SANGSE) }
            return
        }
        naerimT = 0L
        // ② 그 밖 — 새 상태가 이어져야 바꿈(걷기·차 8초, 상세 10초)
        val sae = when { chaSinho -> Modeu.DEURAIBING; annae || georeum -> Modeu.BOHAENG; else -> Modeu.SANGSE }
        if (sae == modeu) { hubo = null; return }
        if (hubo != sae) { hubo = sae; huboT = now; return }
        if (now - huboT >= (if (sae == Modeu.SANGSE) 10000 else 8000)) { hubo = null; bakkugi(sae) }
    }

    private fun bakkugi(m: Modeu) {
        if (m == modeu) return
        val jeon = modeu
        modeu = m
        // ③ 2.516.10 (이사장님 12-27 21시 16분, 아이폰과 같음) 저절로 바뀔 때는 어떤 때도 이름을 말하지 않고 띵 소리만 — 궁금하시면 「무슨 모드」
        Eum.naegi(EumJong.JEOMOK)
        Girok.namgi("nun_modeu", mapOf("modeu" to m.name.lowercase(), "jeon" to jeon.name.lowercase()))
    }

    /** 작은 회색 지문(12×12) */
    private fun jimun(b: Bitmap): FloatArray {
        val s = Bitmap.createScaledBitmap(b, 12, 12, true)
        val f = FloatArray(144)
        for (y in 0 until 12) for (x in 0 until 12) { val p = s.getPixel(x, y); f[y * 12 + x] = (((p shr 16) and 0xff) * 0.3f + ((p shr 8) and 0xff) * 0.59f + (p and 0xff) * 0.11f) / 255f }
        if (s !== b) s.recycle()
        return f
    }
    private fun dareum(a: FloatArray?, b: FloatArray): Double {
        if (a == null) return 1.0
        var t = 0.0
        for (i in b.indices) t += abs(a[i] - b[i])
        return t / b.size
    }

    private fun jangBatgi(j: KameraJang) {
        try {
            if (!kyeojim || boneneunJung) return
            main.post { modeuSalpigi() }
            val now = System.currentTimeMillis()
            val jm = jimun(j.bitmap)
            val umjik = dareum(apJimun, jm); apJimun = jm
            val bakkwim = dareum(bonaenJimun, jm)
            val yc = yocheong
            val jong: String
            if (yc == "jasehi") jong = "jasehi"
            else when (modeu) {
                Modeu.DEURAIBING -> { if (now - bonaenT < 6000) return; if (bonaenJimun != null && bakkwim <= 0.03) return; jong = "cha" }
                Modeu.BOHAENG -> { if (now - bonaenT < 3000) return; if (bonaenJimun != null && bakkwim <= 0.03) return; jong = "gil" }
                Modeu.SANGSE -> { if (now - bonaenT < 4000) return; if (umjik >= 0.12) return; if (bonaenJimun != null && bakkwim <= 0.05) return; jong = "gabyeoun" }
            }
            if (now - handoT < 600000) return
            yocheong = null
            val bb = j.baroBitmap()
            val gin = maxOf(bb.width, bb.height)
            val sc = if (gin > 768) Bitmap.createScaledBitmap(bb, bb.width * 768 / gin, bb.height * 768 / gin, true) else bb
            val o = ByteArrayOutputStream(); sc.compress(Bitmap.CompressFormat.JPEG, 60, o)
            boneneunJung = true; bonaenT = now; bonaenJimun = jm
            val bam = try { BitAlgi.jangmyeonBalgi(j) < 0.5 } catch (e: Exception) { false }   // 과제 30 밤눈
            bonaegi(o.toByteArray(), jong, bam)
        } finally { j.kkeut() }
    }

    private fun bonaegi(jpg: ByteArray, jong: String, bam: Boolean) {
        val ij = if (jong == "jasehi") "" else ijeon
        Thread {
            var mal = ""; var ok = false; var why = ""
            val t0 = System.currentTimeMillis()
            try {
                val b = "kn" + System.currentTimeMillis()
                val c = (java.net.URL("https://lvd.ada.or.kr/jeom/keunnun.php").openConnection() as java.net.HttpURLConnection).apply {
                    requestMethod = "POST"; doOutput = true; connectTimeout = 6000; readTimeout = 15000
                    setRequestProperty("Content-Type", "multipart/form-data; boundary=$b")
                }
                c.outputStream.use { w ->
                    for ((k, v) in listOf("dev" to Seoljeong.dev, "jong" to jong, "ijeon" to ij, "angyeong" to "0", "os" to "android", "bam" to if (bam) "1" else "0", "malgil" to AnnaeSeoljeong.malGili.toString()))   // 2.516.18 할일장 68 말 길이
                        w.write("--$b\r\nContent-Disposition: form-data; name=\"$k\"\r\n\r\n$v\r\n".toByteArray())
                    w.write("--$b\r\nContent-Disposition: form-data; name=\"sajin\"; filename=\"j.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".toByteArray())
                    w.write(jpg); w.write("\r\n--$b--\r\n".toByteArray())
                }
                val o = JSONObject(c.inputStream.bufferedReader().readText())
                ok = o.optBoolean("ok"); mal = o.optString("mal"); why = o.optString("why")
            } catch (e: Exception) { why = "tongsin" }
            val ms = System.currentTimeMillis() - t0
            main.post {
                boneneunJung = false
                Girok.namgi("keunnun", mapOf("ok" to ok, "jong" to jong, "ms" to ms, "kb" to jpg.size / 1024, "why" to why))
                if (!kyeojim) return@post
                if (!ok) {
                    if (why == "hando" || why == "kkeojim" || why == "yeolsoe") { handoT = System.currentTimeMillis(); if (mal.isNotEmpty()) Sori.mal(mal) }
                    else {
                        // 2.516.19 (할일장 대클 214번, 아이폰 2.516.2와 같음) 말없이 넘어가던 것 — 자세히 보아 달라 하셨으면 바로, 아니면 두 번 이어 못 받을 때 한 번
                        httpMot += 1
                        if (jong == "jasehi") Sori.mal(mal.ifEmpty { "큰 눈이 지금 대답하지 못했습니다. 폰 눈은 그대로 봅니다." })
                        else if (httpMot >= 2 && !mothaeAllim) { mothaeAllim = true; Sori.mal("큰 눈이 지금 대답하지 못합니다. 폰 눈은 그대로 봅니다.") }
                    }
                    return@post
                }
                httpMot = 0; mothaeAllim = false
                if (mal.startsWith("그대로입니다") && jong != "jasehi") return@post
                val m = mal.trim()
                if (m.isEmpty()) return@post
                ijeon = m.take(300)
                val now = System.currentTimeMillis()
                if (jong != "jasehi" && now - malhanT < 20000 && gatgi(m, malhanMal) >= 0.7) { Girok.namgi("keunnun_dasi", mapOf("why" to "doepuri")); return@post }
                malhanMal = m; malhanT = now
                Sori.mal(m, MalGeup.JEONGBO)
            }
        }.start()
    }

    /** 두 해설의 낱말이 얼마나 같은가(0~1, 아이폰과 같음) */
    fun gatgi(a: String, b: String): Double {
        fun nm(s: String) = s.split(' ', '.', ',').filter { it.length >= 2 }.toSet()
        val x = nm(a); val y = nm(b)
        if (x.isEmpty() || y.isEmpty()) return 0.0
        return x.intersect(y).size.toDouble() / minOf(x.size, y.size)
    }
}

/** 2.516.4 과제 10(아이폰 JodoAllim 과 같은 말) — 카메라 눈을 뜨면 첫 장들로 밝기 상태와 시각을 한 번 알림. 「캄캄합니다. 오후 9시 10분입니다.」 */
object JodoAllim : KameraNunBupum {
    override val ireum = "켤 때 밝기"
    @Volatile override var kyeojim = false
        private set
    private val main = Handler(Looper.getMainLooper())
    private val momjip = ArrayList<Double>()
    fun sangtae(b: Double) = when { b < -2.5 -> "캄캄합니다"; b < 0.5 -> "어둡습니다"; b < 7.5 -> "밝습니다"; else -> "아주 밝습니다" }
    fun ttaeMal(): String {
        val c = java.util.Calendar.getInstance()
        val h = c.get(java.util.Calendar.HOUR_OF_DAY); val m = c.get(java.util.Calendar.MINUTE)
        val h12 = if (h % 12 == 0) 12 else h % 12
        return (if (h < 12) "오전 " else "오후 ") + "${h12}시" + (if (m > 0) " ${m}분" else "") + "입니다."
    }
    fun sijak() {
        if (kyeojim) return
        kyeojim = true
        synchronized(momjip) { momjip.clear() }
        BogiNun.ilkkunNeoki(this, 300L) { j ->
            try {
                val b = try { BitAlgi.jangmyeonBalgi(j) } catch (e: Exception) { null }
                if (b != null) {
                    val l = synchronized(momjip) { momjip.add(b); momjip.toList() }
                    if (l.size >= 3) {
                        val gap = (l[l.size - 1] + l[l.size - 2]) / 2
                        main.post { if (kyeojim) { kkeugi(false); Sori.mal(sangtae(gap) + ". " + ttaeMal(), MalGeup.JEONGBO); Girok.namgi("jodo", mapOf("balgi_gap" to Math.round(gap * 10) / 10.0)) } }
                    }
                }
            } finally { j.kkeut() }
        }
        main.postDelayed({ if (kyeojim) kkeugi(false) }, 15000)
    }
    override fun kkeugi(malHagi: Boolean) {
        if (!kyeojim) return
        kyeojim = false
        BogiNun.ilkkunPpaegi(this)
    }
}
