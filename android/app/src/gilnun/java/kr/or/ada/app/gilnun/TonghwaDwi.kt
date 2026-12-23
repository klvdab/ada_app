// 길눈 안드로이드 2.515.0 (261223-A144, 이사장님 12-23 18시 46분, 아이폰 TonghwaDwi.swift 와 같은 뜻, 대클)
// 통화가 끝나면 카메라 눈으로 돌아가기 — 통화 때문에 저절로 감은 카메라 눈만. 직접 끄신 것은 다시 켜지 않음
package kr.or.ada.app.gilnun

import android.os.Handler
import android.os.Looper

object TonghwaDwi {
    private val main = Handler(Looper.getMainLooper())
    private var gamgimT = 0L
    private var doraol = false
    private var dolgo = false
    private var su = 0

    /** 카메라 눈을 저절로 감기 바로 전에 */
    fun gamgim() { if (BogiNun.kyeojim) gamgimT = System.currentTimeMillis() }

    /** 통화 시작 — 카메라 눈을 감기 전에 부를 것 */
    fun sijak() {
        dolgo = false; main.removeCallbacks(boda)
        if (BogiNun.kyeojim || System.currentTimeMillis() - gamgimT < 90000) doraol = true
        gamgimT = 0L
    }

    /** 통화 끝 — 다른 통화가 없고, 길눈이 앞에 있고, 하던 말이 끝나면 */
    fun kkeut() {
        if (!doraol || dolgo) return
        dolgo = true; su = 0
        main.removeCallbacks(boda); main.postDelayed(boda, 1000)
    }

    private val boda: Runnable = object : Runnable {
        override fun run() {
            if (!dolgo) return
            su += 1
            if (BogiNun.kyeojim || su > 1800) { chwiso(); return }
            val t = Kamera.hwalseongEotgi()
            if (su >= 2 && !JeonhwaGamsi.jeonhwaJung && GinGeup.sangtae == GinGeupSangtae.EOPSEUM && t != null && t.hasWindowFocus() &&
                !Sori.malhaneunJung && MalHagi.sangtae == MalSangtae.SWIM) {
                Girok.namgi("tonghwa_dwi", mapOf("cho" to su))
                chwiso()
                BogiNun.kyeogi(t)
                return
            }
            main.postDelayed(this, 1000)
        }
    }

    /** 카메라 눈을 직접 끄셨거나 이미 켜졌음 */
    fun chwiso() { doraol = false; gamgimT = 0L; dolgo = false; main.removeCallbacks(boda) }
}
