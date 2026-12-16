// 협회 안드로이드 앱 공통 — 알림장 (1.0.0, 빌드 261216-AJ1, 새방클, 이사장님 승인 2026-12-16 「1」)
// 이사장님 뜻:
//   앱을 쓰고 있을 때 새 판이 나오면 지금처럼 폰 맨 윗줄에 알림이 뜨고(각 앱 Ollim 이 이미 함),
//   앱을 껐다가 켤 때는 첫 화면을 「알림장」으로 써서 인사와 고친 것을 싣는다.
// 하는 일:
//   켤 때 한 번(앱이 새로 뜰 때) 판 알림 한 장(pan.json)의 [앱 번호].android 를 받아
//   - 새 판이 나왔는데 아직 안 깔았으면: 알림장 「새 판이 나왔습니다」 + 인사 + 바뀐 것 + 업데이트·나중에(켤 때마다)
//   - 업데이트하고 처음 켰으면: 알림장 「이번 판에서 바뀐 것」 + 인사 + 시작하기(그 판에 한 번만)
//   설정의 「알림장 다시 보기」로 언제든 다시 들음.
// 알림장 글: {"pan":"2.17.0","apk":"…","allimjang":{"insa":"인사말","bakkwin":["바뀐 것 하나","바뀐 것 둘"]}}
package kr.or.ada.app

import android.app.Activity
import android.app.Dialog
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

object Allimjang {
    private val main = Handler(Looper.getMainLooper())
    private var sijakham = false
    private var boinun: Dialog? = null

    private var beonho = ""
    private var ireum = "앱"
    private var juli = "https://lvd.ada.or.kr/sihum/pan.json"
    private var eopdeiteu: (Activity) -> Unit = {}

    // 마지막으로 받은 것
    private var saePan: String? = null
    private var insa = ""
    private var bakkwin: List<String> = emptyList()

    private const val PREF = "ada_allimjang"
    private val YELLOW = Color.rgb(255, 214, 51)
    private val NAMSAEK = Color.rgb(13, 20, 51)

    private fun jigeumPan(c: Context): String = try {
        c.packageManager.getPackageInfo(c.packageName, 0).versionName ?: ""
    } catch (e: Exception) { "" }

    private fun deoSae(a: String, b: String): Boolean {
        val x = a.split(".").map { it.filter(Char::isDigit).toIntOrNull() ?: 0 }
        val y = b.split(".").map { it.filter(Char::isDigit).toIntOrNull() ?: 0 }
        for (i in 0 until maxOf(x.size, y.size)) {
            val p = x.getOrElse(i) { 0 }; val q = y.getOrElse(i) { 0 }
            if (p != q) return p > q
        }
        return false
    }

    /**
     * 첫 화면 onCreate 에서 한 줄 — 앱이 새로 뜬 뒤 처음 한 번만 알림장을 살핌.
     * eopdeiteu: 알림장의 업데이트 단추가 할 일(각 앱 Ollim.seoljeongNureum)
     */
    fun sijak(a: Activity, beonho: String, ireum: String, juli: String, eopdeiteu: (Activity) -> Unit) {
        this.beonho = beonho; this.ireum = ireum; this.juli = juli; this.eopdeiteu = eopdeiteu
        if (sijakham) return
        sijakham = true
        val kyeon = SystemClock.elapsedRealtime()
        salpigi(a) { ok ->
            if (!ok || a.isFinishing) return@salpigi
            // 켠 뒤 12초 안에 받았을 때만 첫 화면을 알림장으로(늦으면 폰 맨 윗줄 알림이 알려 드림)
            if (SystemClock.elapsedRealtime() - kyeon > 12_000) return@salpigi
            val pr = a.getSharedPreferences(PREF, Context.MODE_PRIVATE)
            val jigeum = jigeumPan(a)
            if (saePan != null) boyeojugi(a, true)
            else if ((pr.getString("bon_$beonho", "") ?: "") != jigeum && (insa.isNotEmpty() || bakkwin.isNotEmpty())) boyeojugi(a, false)
        }
    }

    /** 설정·도움말의 「알림장 다시 보기」 */
    fun dasiBogi(a: Activity) {
        salpigi(a) { _ -> if (!a.isFinishing) boyeojugi(a, saePan != null) }
    }

    private fun salpigi(c: Context, kkeut: (Boolean) -> Unit) {
        val pr = c.getSharedPreferences(PREF, Context.MODE_PRIVATE)
        val jigeum = jigeumPan(c)
        Thread {
            var ok = false
            var json: String? = null
            try {
                val k = URL("$juli?t=${System.currentTimeMillis() / 1000}").openConnection() as HttpURLConnection
                k.connectTimeout = 8000; k.readTimeout = 8000; k.useCaches = false
                if (k.responseCode == 200) {
                    val t = k.inputStream.bufferedReader().use { it.readText() }
                    json = (JSONObject(t).optJSONObject(beonho)?.optJSONObject("android") ?: JSONObject()).toString()
                    pr.edit().putString("jang_$beonho", json).apply()
                    ok = true
                }
                k.disconnect()
            } catch (e: Exception) { }
            if (json == null) json = pr.getString("jang_$beonho", null)
            val a = try { JSONObject(json ?: "{}") } catch (e: Exception) { JSONObject() }
            val pan = a.optString("pan", "")
            val sp = if (pan.isNotEmpty() && deoSae(pan, jigeum)) pan else null
            val j = a.optJSONObject("allimjang") ?: JSONObject()
            val ins = j.optString("insa", "").trim()
            val bk = mutableListOf<String>()
            j.optJSONArray("bakkwin")?.let { arr -> for (i in 0 until arr.length()) arr.optString(i, "").trim().takeIf { it.isNotEmpty() }?.let { bk.add(it) } }
            main.post {
                saePan = sp; insa = ins; bakkwin = bk
                kkeut(ok)
            }
        }.start()
    }

    // MARK: 화면

    private fun dp(c: Context, v: Int) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), c.resources.displayMetrics).toInt()

    private fun geul(c: Context, t: String, sp: Float, saek: Int = Color.WHITE, gulge: Boolean = false): TextView =
        TextView(c).apply {
            text = t; setTextColor(saek); setTextSize(TypedValue.COMPLEX_UNIT_SP, sp)
            if (gulge) setTypeface(typeface, Typeface.BOLD)
            setPadding(0, dp(c, 6), 0, dp(c, 6))
        }

    private fun danchu(c: Context, t: String, gangjo: Boolean, f: () -> Unit): Button =
        Button(c).apply {
            text = t; isAllCaps = false
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f); setTypeface(typeface, Typeface.BOLD)
            setTextColor(if (gangjo) Color.BLACK else Color.WHITE)
            background = GradientDrawable().apply {
                cornerRadius = dp(c, 14).toFloat()
                setColor(if (gangjo) YELLOW else Color.argb(40, 255, 255, 255))
            }
            minHeight = dp(c, 64)
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(c, 14) }
            setOnClickListener { f() }
        }

    private fun boyeojugi(a: Activity, saePanKkol: Boolean) {
        try { boinun?.dismiss() } catch (e: Exception) { }
        val c: Context = a
        val jigeum = jigeumPan(a)
        val sp = saePan
        val d = Dialog(a, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
        val mom = LinearLayout(c).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(c, 22), dp(c, 28), dp(c, 22), dp(c, 28))
            setBackgroundColor(NAMSAEK)
        }
        val ttae = geul(c, "알림장", 18f, YELLOW, true).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO }
        mom.addView(ttae)
        val jemok = geul(c, if (saePanKkol && sp != null) "$ireum 새 판 ${sp}이 나왔습니다" else "$ireum ${jigeum}판 알림장", 30f, Color.WHITE, true).apply {
            if (Build.VERSION.SDK_INT >= 28) isAccessibilityHeading = true
            isFocusable = true
        }
        mom.addView(jemok)
        if (saePanKkol && sp != null) mom.addView(geul(c, "지금 쓰시는 판은 ${jigeum}입니다. 아래 업데이트를 누르면 새 판으로 바꿉니다.", 20f))
        if (insa.isNotEmpty()) mom.addView(geul(c, insa, 20f))
        if (bakkwin.isNotEmpty()) {
            mom.addView(geul(c, if (saePanKkol) "새 판에서 바뀐 것" else "이번 판에서 바뀐 것", 24f, YELLOW, true).apply {
                if (Build.VERSION.SDK_INT >= 28) isAccessibilityHeading = true
            })
            bakkwin.forEachIndexed { i, g -> mom.addView(geul(c, "${i + 1}. $g", 20f)) }
        }
        if (insa.isEmpty() && bakkwin.isEmpty()) mom.addView(geul(c, "이번 판의 인사와 바뀐 것은 아직 실리지 않았습니다.", 20f))

        val datgi = {
            if (!saePanKkol || sp == null) a.getSharedPreferences(PREF, Context.MODE_PRIVATE).edit().putString("bon_$beonho", jigeum).apply()
            try { d.dismiss() } catch (e: Exception) { }
        }
        if (saePanKkol && sp != null) {
            mom.addView(danchu(c, "업데이트", true) { try { d.dismiss() } catch (e: Exception) { }; eopdeiteu(a) })
            mom.addView(danchu(c, "나중에 — 앱으로 들어가기", false) { datgi() })
        } else {
            mom.addView(danchu(c, "시작하기", true) { datgi() })
        }
        mom.addView(geul(c, "알림장은 설정의 「알림장 다시 보기」에서 언제든 다시 들으실 수 있습니다.", 17f, Color.argb(220, 255, 255, 255)))
        mom.addView(geul(c, "사단법인 한국시각장애인현장영상해설협회", 14f, Color.argb(180, 255, 255, 255)).apply { gravity = Gravity.START })

        val sv = ScrollView(c).apply { setBackgroundColor(NAMSAEK); addView(mom) }
        d.setContentView(sv)
        d.setCancelable(true)   // 뒤로 단추 = 나중에·시작하기
        d.setOnCancelListener { if (!saePanKkol || sp == null) a.getSharedPreferences(PREF, Context.MODE_PRIVATE).edit().putString("bon_$beonho", jigeum).apply() }
        d.setOnShowListener {
            main.postDelayed({
                jemok.performAccessibilityAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
            }, 600)
        }
        boinun = d
        try { d.show() } catch (e: Exception) { }
    }
}
