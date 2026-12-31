// 2.516.14 할일장 50 (이사장님 12-28 16시 4분·5분, 아이폰과 같음) 카메라 눈은 기본이 감음 — 필요할 때만 뜸.
//   켤 때: 카메라를 잠깐(몇 초) 열어 밝기와 시각만 알리고 감음.
//   뜨는 때: 둘러보기 카메라 눈, 말로 「보는 대로 알려 줘」, 걷는 안내·점지도 따라 걷기를 시작할 때(설정 「걸을 때 저절로 눈 뜨기」)
//   감는 때: 방송·라디오·TV·음악, 통역, 도착·여정 끝, 둘러보기에서 다른 탭으로(걷는 중이 아니면), 30초 넘게 캄캄할 때
package kr.or.ada.app.gilnun

import android.content.Context
import android.os.BatteryManager
import android.os.Handler
import android.os.Looper

object NunGwanri {
    private val main = Handler(Looper.getMainLooper())
    /** 걷는 중에 저절로 뜬 눈인가 */
    @Volatile var jadongIda = false
        private set

    val georeumJung: Boolean
        get() = JeomEngine.georeoJung || (YeojeongEngine.jigeum != null && YeojeongEngine.talgeot == Talgeot.GEOREUM)

    private var jeonjiAllim = false
    /** 2.516.19 (할일장 대클 214번, 아이폰과 같음) 저절로 뜬 눈이 떠 있는 동안 전지가 20퍼센트 아래로 내려가면 까닭을 말하고 쉼 */
    fun jeonjiSalpim(): Boolean {
        if (!jadongIda) return false
        val bm = Kamera.hwalseongEotgi()?.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager ?: return false
        if (bm.isCharging || bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) !in 0..19) return false
        jadongIda = false
        BogiNun.kkeugi(false)
        if (!jeonjiAllim) { jeonjiAllim = true; Sori.mal("폰 전지가 20퍼센트 아래라 늘 보는 눈을 쉽니다. 눈 떠라고 하시면 다시 봅니다.") }
        Girok.namgi("nun_gwanri", mapOf("gam" to "jeonji"))
        return true
    }

    fun georeumTteugi(wae: String) {
        main.post {
            val a = Kamera.hwalseongEotgi() ?: return@post
            if (!georeumJung || !Seoljeong.georeumNun || BogiNun.kyeojim || !Kamera.heorakItda(a) || !GineungPan.doena("kamera") || Tongyeok.dolda) return@post
            if (GinGeup.sangtae != GinGeupSangtae.EOPSEUM) return@post
            val bm = a.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
            if (bm != null && !bm.isCharging && bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) in 0..19) {
                if (!jeonjiAllim) { jeonjiAllim = true; Sori.mal("폰 전지가 20퍼센트 아래라 걸을 때 저절로 뜨는 눈을 쉽니다. 눈 떠라고 하시면 봅니다.", MalGeup.JEONGBO) }   // 2.516.19 (할일장 대클 214번) 까닭을 한 번
                return@post
            }
            jeonjiAllim = false
            jadongIda = true
            BogiNun.kyeogi(a)
            Eum.naegi(EumJong.DINGDONG)   // 말은 카메라 눈이 「걸으시는 동안 카메라 눈을 떴습니다」로 함
            Girok.namgi("nun_gwanri", mapOf("tteum" to wae))
        }
    }

    /** 떠 있으면 감음 — 걷는 중이면 방송·음악·탭으로는 감지 않음(발 앞 위험을 보려고) */
    fun gamgi(wae: String, georeumDo: Boolean = false) {
        main.post {
            if (!BogiNun.kyeojim) { jadongIda = false; return@post }
            if (!georeumDo && georeumJung) return@post
            jadongIda = false
            BogiNun.kkeugi(false)
            Eum.naegi(EumJong.TTAENG)
            Sori.mal("카메라 눈을 감았습니다.", MalGeup.JEONGBO)
            Girok.namgi("nun_gwanri", mapOf("gam" to wae))
        }
    }

    /** 카메라 눈이 꺼지면(어디서 껐든) 저절로 뜬 표시를 지움 */
    fun kkeojim() { jadongIda = false }
}

/** 2.516.14 할일장 50 길눈을 켤 때 카메라를 몇 초만 열어 밝기와 시각을 한 번 알리고 감음(아이폰 JodoAllim 과 같음) */
object SijakBalgi : KameraNunBupum {
    override val ireum = "켤 때 밝기"
    @Volatile override var kyeojim = false
        private set
    private val main = Handler(Looper.getMainLooper())
    private val momjip = ArrayList<Double>()
    private var hanbeon = false

    fun sijak(a: GilnunActivity) {
        if (hanbeon) return
        hanbeon = true
        main.postDelayed({
            if (!Seoljeong.kyeolBalgi) return@postDelayed   // 2.516.18 설정 「켤 때 밝기 알림」을 끄셨으면 카메라도 열지 않음
            if (!Kamera.heorakItda(a) || BogiNun.kyeojim || !GineungPan.doena("kamera") || GinGeup.sangtae != GinGeupSangtae.EOPSEUM) {
                Sori.mal(JodoAllim.ttaeMal(), MalGeup.JEONGBO); return@postDelayed
            }
            kyeojim = true
            synchronized(momjip) { momjip.clear() }
            Kamera.sijak(a, this, null, 300L, { j ->
                try {
                    val b = try { BitAlgi.jangmyeonBalgi(j) } catch (e: Exception) { null }
                    if (b != null) {
                        val l = synchronized(momjip) { momjip.add(b); momjip.toList() }
                        if (l.size >= 3) {
                            val gap = (l[l.size - 1] + l[l.size - 2]) / 2
                            main.post { if (kyeojim) { kkeugi(false); Sori.mal(JodoAllim.sangtae(gap) + ". " + JodoAllim.ttaeMal(), MalGeup.JEONGBO); Girok.namgi("jodo", mapOf("sijak" to true, "balgi_gap" to Math.round(gap * 10) / 10.0)) } }
                        }
                    }
                } finally { j.kkeut() }
            }) { ok -> if (!ok) main.post { kyeojim = false; Sori.mal(JodoAllim.ttaeMal(), MalGeup.JEONGBO) } }
            main.postDelayed({ if (kyeojim) { kkeugi(false); Sori.mal(JodoAllim.ttaeMal() + " 폰 카메라가 가려져 있어 밝기는 알려 드리지 못했습니다.", MalGeup.JEONGBO) } }, 8000)
        }, 3000)
    }

    override fun kkeugi(malHagi: Boolean) {
        if (!kyeojim) return
        kyeojim = false
        Kamera.kkeugi(this)
    }
}
