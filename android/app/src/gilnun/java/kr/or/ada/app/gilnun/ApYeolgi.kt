package kr.or.ada.app.gilnun

import android.content.Context
import android.content.Intent
import android.net.Uri

// 2.504.0 (261213-A110 대클, 이사장님 승인 「고칠 곳 7가지부터 해결해 보자」, 아이폰 ApYeolgi.swift 와 같음)
// 「AI 점자도서관 실행」, 「LVD 방송 열어」, 「카카오톡 켜 줘」 — 말로 다른 앱을 엶. 없으면 플레이 스토어의 그 앱 쪽.
// 화면이 꺼져 길눈이 뒤에 있으면 다른 앱을 띄울 수 없어, 화면을 켜시는 즉시 엶(GilnunActivity.onResume → ApYeolgi.ieogi).
data class ApMok(val ireum: String, val mal: List<String>, val pkg: String) {
    val eul: String get() {
        val c = ireum.lastOrNull() ?: return ireum
        if (c.code !in 0xAC00..0xD7A3) return ireum + "을"
        return ireum + if ((c.code - 0xAC00) % 28 == 0) "를" else "을"
    }
}

object ApYeolgi {
    val mok = listOf(
        ApMok("AI점자도서관", listOf("점자도서관", "도서관앱"), "kr.or.ada.lib"),
        ApMok("LVD 방송", listOf("lvd방송", "엘브이디방송"), "kr.or.ada.bfb"),
        ApMok("길눈 자봉", listOf("자봉", "점지도그리기"), "kr.or.ada.jabong"),
        ApMok("LVD투어스튜디오", listOf("투어스튜디오"), "kr.or.ada.tourstudio"),
        ApMok("카카오톡", listOf("카카오톡", "카톡"), "com.kakao.talk"),
        ApMok("카카오맵", listOf("카카오맵", "카카오지도"), "net.daum.android.map"),
        ApMok("네이버 지도", listOf("네이버지도", "네이버맵"), "com.nhn.android.nmap"),
        ApMok("유튜브", listOf("유튜브", "youtube"), "com.google.android.youtube"),
    )
    private val yeolMal = listOf("실행", "열어", "열기", "열자", "켜", "들어가", "띄워", "시작")

    fun chatgi(z0: String): ApMok? {
        val z = z0.lowercase()
        if (z.length > 20) return null
        val m = mok.firstOrNull { a -> a.mal.any { z.contains(it) } } ?: return null
        if (yeolMal.any { z.contains(it) }) return m
        if (z.endsWith("앱") && z.length <= 10) return m
        return null
    }

    @Volatile private var daegi: ApMok? = null
    private var ttae = 0L

    /** 열기 — 화면이 꺼져 있으면 기다렸다 켜실 때 엶 */
    fun yeolgi(c: Context, a: ApMok, jamgim: Boolean) {
        if (System.currentTimeMillis() - ttae < 5000) return
        ttae = System.currentTimeMillis()
        if (jamgim) { daegi = a; Girok.namgi("ap_yeolgi_daegi", mapOf("ap" to a.ireum)); return }
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ hagi(c.applicationContext, a) }, 2500)
    }

    fun ieogi(c: Context) {
        val a = daegi ?: return
        daegi = null
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ hagi(c.applicationContext, a) }, 1500)
    }

    private fun hagi(c: Context, a: ApMok) {
        try {
            c.startActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER).setPackage(a.pkg).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            Girok.namgi("ap_yeolgi", mapOf("ap" to a.ireum, "gil" to "ap", "ok" to true))
        } catch (e: Exception) {
            var ok = true
            try { c.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=${a.pkg}")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } catch (e2: Exception) { ok = false }
            Girok.namgi("ap_yeolgi", mapOf("ap" to a.ireum, "gil" to "seutoeo", "ok" to ok))
        }
    }
}
