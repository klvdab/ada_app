package kr.or.ada.app.jabong
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Handler
import android.os.Looper
import android.util.Log
import kr.or.ada.app.gilnun.MomSensor
import kr.or.ada.app.gilnun.Wichi
/** 시험 전용 가지(sihum-jeonsu)만 — 디버그 판 흉내 폰에서 걸음(G30)·도는 각(D90, 도는 동안 세 걸음)·말(M…)·쉼(S3)을 차례로 넣음. 나가는 판에는 넣지 않음 */
object SihumGeotgi {
    private val h = Handler(Looper.getMainLooper()); private var doen = false; private var nachim = 0.0
    private var act: JabongActivity? = null
    fun sijak(a: Context) {
        act = a as? JabongActivity
        if (doen || (a.applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) == 0) return
        doen = true
        val r = object : BroadcastReceiver() { override fun onReceive(c: Context?, i: Intent?) { hagi((i?.getStringExtra("m") ?: "").split(";"), 0) } }
        if (android.os.Build.VERSION.SDK_INT >= 33) a.applicationContext.registerReceiver(r, IntentFilter("SIHUM_GEOTGI"), Context.RECEIVER_EXPORTED) else a.applicationContext.registerReceiver(r, IntentFilter("SIHUM_GEOTGI"))
    }
    private fun neo(g: Int, d: Double) { nachim = (nachim + d + 360) % 360; Wichi.sihumNeoki(g, nachim); MomSensor.sihumNeoki(g, d) }
    private fun hagi(l: List<String>, k: Int) {
        if (k >= l.size) { Log.i("SIHUMG", "끝 ${Geurigi.sangtaeMal()}"); return }
        val m = l[k]; if (m.isEmpty()) { hagi(l, k + 1); return }
        val v = m.drop(1)
        fun da() { Log.i("SIHUMG", "$m → ${Geurigi.sangtaeMal()}"); hagi(l, k + 1) }
        when (m[0]) {
            'G' -> { val n = v.toInt(); for (j in 1..n) h.postDelayed({ neo(1, 0.0) }, j * 500L); h.postDelayed({ da() }, n * 500L + 100) }
            'D' -> { for (j in 1..6) h.postDelayed({ neo(j % 2, v.toDouble() / 6) }, j * 330L); h.postDelayed({ da() }, 2100) }
            'M' -> { Geurigi.malgeotgiBadeum(listOf(v), null); h.postDelayed({ da() }, 1500) }
            'N' -> { act?.yeolgi(MannamGilHwamyeon(org.json.JSONObject().put("id", "SIHUM").put("gilA", "시험 가").put("gilB", "시험 나").put("si", 3).put("sijakMal", "첫 표시").put("kkeutMal", "다음 표시").put("geori", 13.0).put("geori2", 9.0).put("lat", 37.55).put("lon", 127.01))); h.postDelayed({ da() }, 1500) }
            'S' -> h.postDelayed({ da() }, v.toLong() * 1000)
        }
    }
}
