// 2.515.0 (261223-A143, 이사장님 12-23 15시 2분, 아이폰과 같음) 공간 설명 첫 단계 — 제자리에서 한 바퀴 도시면 어느 방향에 무엇이 있는지 모아서 말함
package kr.or.ada.app.gilnun

import android.graphics.Bitmap

object GongganBogi {
    private val main = android.os.Handler(android.os.Looper.getMainLooper())
    var dolgo = false
        private set
    private var yeyakT = 0L
    /** 카메라 눈이 꺼져 있을 때 시키셨으면 켜진 뒤 시작(20초 안에 켜졌을 때만) */
    var yeyak: Boolean
        get() = System.currentTimeMillis() - yeyakT < 20000
        set(v) { yeyakT = if (v) System.currentTimeMillis() else 0L }
    private var sem = GongganSem()
    private var beon = 0
    private var gijun = 0.0
    private var momNaega = false
    private var sijakT = 0L
    private var umjigimT = 0L
    private var jangT = 0L
    private var majimakGak = 0.0
    private var malKan = 0
    private var dokchok = false
    private var malT = 0L

    /** 도시거나 결과를 말하는 동안에는 다른 말이 끼어들지 않게(위험 경고는 그대로) */
    val jongyong: Boolean get() {
        if (dolgo) return true
        if (malT == 0L) return false
        if (System.currentTimeMillis() - malT < 1500 || Sori.malhaneunJung) return true
        malT = 0L
        return false
    }
    /** 처음 보신 쪽에서 돈 각도(3시 쪽 +) */
    private val gak: Double get() = MomSensor.nujeokDol - gijun

    fun sijak() {
        yeyak = false
        val c = Kamera.hwalseongEotgi() ?: return
        if (!BogiNun.kyeojim || dolgo) return
        JeoncheIlgi.kkeugi()
        sem = GongganSem()
        if (!MomSensor.dollyeo) { MomSensor.kyeogi(c); momNaega = true }
        gijun = MomSensor.nujeokDol
        val now = System.currentTimeMillis()
        sijakT = now; umjigimT = now; majimakGak = 0.0; malKan = 0; dokchok = false; malT = 0L
        dolgo = true; beon += 1
        NunMal.biugi()
        Sori.mal("공간 보기입니다. 지금 보시는 쪽이 12시입니다. 제자리에서 3시 쪽으로 천천히 한 바퀴 도십시오.")
        Girok.namgi("gonggan", mapOf("sijak" to true))
        val b = beon
        jang(b); main.postDelayed({ boda(b) }, 250)
        BogiNun.byeonhwa?.invoke()
    }

    private fun jang(b: Int) {
        if (!dolgo || b != beon) return
        jangT = System.currentTimeMillis()
        BogiNun.hanJangBatgi { j ->
            val g = gak
            try {
                val bm = j.baroBitmap()
                val w = bm.width; val h = bm.height
                val t = kotlin.math.tan(Kamera.jigeumSijya() * Math.PI / 360) * (if (h >= w) w.toDouble() / h else 1.0)   // 가로 반쪽 시야의 탄젠트
                // 반씩 겹치게 9시 쪽·가운데·3시 쪽
                val kan = listOf(0.0 to 1.0 / 6, 0.25 to 0.5, 0.5 to 5.0 / 6)
                val jo = kan.map { Bitmap.createBitmap(bm, (w * it.first).toInt(), 0, w / 2, h) }
                Hanmadi.jogakBogi(jo) { l ->
                    main.post {
                        if (dolgo && b == beon) {
                            for ((i, n) in l.withIndex()) sem.neoki(g + Math.toDegrees(kotlin.math.atan((kan[i].second * 2 - 1) * t)), n)
                            main.postDelayed({ jang(b) }, 200)
                        }
                    }
                }
            } catch (e: Exception) { main.postDelayed({ jang(b) }, 500) }
            j.kkeut()
        }
    }

    private fun boda(b: Int) {
        if (!dolgo || b != beon) return
        val g = gak; val now = System.currentTimeMillis()
        if (kotlin.math.abs(g - majimakGak) > 5) { majimakGak = g; umjigimT = now }
        val a = kotlin.math.abs(g)
        // 3시·6시·9시 쪽을 지날 때마다 한 마디
        val k = (a / 90).toInt()
        if (k > malKan && k < 4) { malKan = k; Sori.mal("${if (g > 0) k * 3 else 12 - k * 3}시 쪽.") }
        val cho = (now - sijakT) / 1000.0; val swim = (now - umjigimT) / 1000.0
        if (a >= 345 || cho > 90 || (a > 20 && swim > 8) || (a <= 20 && cho > 45)) { kkeutnaegi(); return }
        if (a <= 20 && cho > 20 && !dokchok) { dokchok = true; Sori.mal("몸을 3시 쪽으로 천천히 돌려 주십시오.") }
        if (now - jangT > 5000) jang(b)   // 장면을 놓쳤으면 다시 청함
        main.postDelayed({ boda(b) }, 250)
    }

    /** 다 돌았거나, 단추를 다시 누르시거나, 「다 돌았어」 */
    fun kkeutnaegi() {
        if (!dolgo) return
        val p = gak.toInt()
        kkeugi()
        val m = sem.mal { Hanmadi.neolbeunMalPpaegi(it) }
        Girok.namgi("gonggan", mapOf("pon" to p, "cho" to ((System.currentTimeMillis() - sijakT) / 1000).toInt(), "mal" to m.take(200)))
        malT = System.currentTimeMillis()
        if (m.isNotEmpty()) BogiNun.bangeum(m)
        Sori.mal(if (m.isEmpty()) "알아본 물건이 없습니다. 밝은 곳에서 더 천천히 돌아 주십시오." else m)
    }

    fun kkeugi() {
        if (!dolgo) return
        dolgo = false; beon += 1
        if (momNaega && !JeomEngine.georeoJung) MomSensor.kkeugi()
        momNaega = false
        BogiNun.byeonhwa?.invoke()
    }

    /** 말 — z 는 띄어쓰기를 뺀 말 */
    fun mal(z: String) = z.length <= 16 && listOf("공간보기", "공간설명", "공간을설명", "공간알려", "공간말해", "어떤공간", "여기어떤곳이", "이곳은어떤곳", "이방어떻", "방안에뭐", "방에뭐가있", "한바퀴볼", "한바퀴보").any { z.contains(it) }
}
