// LVD 방송(듣는 앱) — 영상으로 보기 (2.5.0판, 빌드 261024-L7)
// 지금 나가는 인터넷 방송에 영상이 실려 있으면, 중계가 만들어 두는 HLS(조각 영상 목록, /hls/<sid>/index.m3u8)를
// 안드로이드 기본 VideoView 로 틉니다. 늦게 들어오셔도 영상이 나옵니다(새 라이브러리 없음).
// - 맨 위와 맨 아래에 「뒤로」, 뒤로 가기도 앱 첫 화면으로 — 앱 밖으로 나가지 않습니다.
// - 영상을 보는 동안에는 듣기 일꾼(DeutService)이 소리를 쉬어 소리가 겹치지 않습니다(Deut.bogiJung).
//   나오면 같은 방송을 소리로 계속 들려 드립니다.
// - 전화가 울리거나 통화 중이면 영상을 멈추고, 통화가 끝나면 지금 나가는 자리부터 다시 틉니다.
package kr.or.ada.app.bfb

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.VideoView

class BogiHwamyeon : Activity() {

    private val hd = Handler(Looper.getMainLooper())
    private lateinit var bv: VideoView
    private lateinit var sang: TextView
    private lateinit var dasiDanchu: Button
    private var sid = ""
    private var jemok = ""
    private var tonghwa = false      // 통화 때문에 멈춤
    private var teulgo = false       // 틀고 있는가(준비 중 포함)
    private var dasiSu = 0           // 끊겨서 저절로 다시 붙은 수
    private var gidariJung = false   // 2.14.0 보내는 쪽이 잠시 멈춰 기다리는 중
    private var boyeojunMal = ""
    // 2.20.0 (261231 새방클, 이사장님 승인 23:40 「1」) 송출 폰이 화질을 낮추거나 잠시 소리만 보내면 방을 닫고 같은 이름으로 새 방을 엶 —
    //   그때 「끝났습니다」 하고 나가 버리던 것을, 같은 현장영상해설사·같은 제목의 새 방을 20초까지 찾아 따라감
    private var bonWho = ""
    private var bonJemok = ""
    private var ieoChatneun = false
    private var ieoSijak = 0L

    private fun dp(v: Int): Int = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    private fun danchu(geul: String, f: () -> Unit): Button = Button(this).apply {
        text = geul
        isAllCaps = false
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
        typeface = Typeface.DEFAULT_BOLD
        setTextColor(Color.parseColor("#12346E"))
        background = GradientDrawable().apply { cornerRadius = dp(16).toFloat(); setColor(Color.WHITE); setStroke(dp(3), Color.parseColor("#FFCC00")) }
        minHeight = dp(64)
        setOnClickListener { f() }
    }

    /** 바뀔 때만 한 번 알림 — 같은 말을 되풀이하지 않음 */
    private fun allim(t: String) {
        if (t == boyeojunMal) return
        boyeojunMal = t
        sang.text = t
        sang.announceForAccessibility(t)
    }

    private fun tonghwaJung(): Boolean {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return am.mode == AudioManager.MODE_IN_CALL || am.mode == AudioManager.MODE_IN_COMMUNICATION || am.mode == AudioManager.MODE_RINGTONE
    }

    /** 1초마다 — 전화가 울리거나 통화 중이면 영상을 멈추고, 끝나면 지금 자리부터 다시 틂 */
    private val salpim = object : Runnable {
        override fun run() {
            val jung = tonghwaJung()
            if (jung && !tonghwa) {
                tonghwa = true
                meomchugi()
                allim("전화 중이라 영상을 멈추었습니다. 통화가 끝나면 저절로 다시 틀어 드립니다.")
            } else if (!jung && tonghwa) {
                tonghwa = false
                allim("통화가 끝나 영상을 다시 틀어 드립니다.")
                teulgi()
            }
            hd.postDelayed(this, 1000)
        }
    }

    private var bogiJid: Long? = null   // 2.19.0 소리 10% 줄이기
    override fun onCreate(savedInstanceState: Bundle?) {
        kr.or.ada.app.SoriJurim.buchigi(this)   // 2.19.0
        super.onCreate(savedInstanceState)
        Girok.sijak(applicationContext)
        sid = intent.getStringExtra("sid") ?: ""
        jemok = intent.getStringExtra("jemok") ?: ""
        title = "영상으로 보기"
        window.statusBarColor = Color.parseColor("#12346E")
        window.navigationBarColor = Color.parseColor("#12346E")
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)   // 보는 동안 화면이 꺼지지 않게
        volumeControlStream = AudioManager.STREAM_MUSIC

        val mom = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(Color.parseColor("#12346E")); setPadding(dp(12), dp(12), dp(12), dp(12)) }
        val wiDwiro = danchu("뒤로") { dwiro() }
        mom.addView(wiDwiro, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        val jemokGeul = TextView(this).apply {
            text = "영상으로 보기" + (if (jemok.isEmpty()) "" else " — " + jemok)
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(0, dp(8), 0, dp(4))
        }
        mom.addView(jemokGeul, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        sang = TextView(this).apply {
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            setPadding(0, dp(4), 0, dp(8))
            accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_NONE   // 바뀔 때 한 번은 allim 이 맡음
        }
        mom.addView(sang, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        // 영상 칸 — 검은 바탕 가운데에 비율을 지켜 놓음
        val teul = FrameLayout(this).apply { setBackgroundColor(Color.BLACK) }
        bv = VideoView(this).apply { contentDescription = "현장영상해설 방송 영상" }
        teul.addView(bv, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER))
        mom.addView(teul, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        dasiDanchu = danchu("영상 다시 연결하기") { dasiSu = 0; gidariJung = false; teulgi() }
        dasiDanchu.visibility = View.GONE
        mom.addView(dasiDanchu, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        mom.addView(danchu("뒤로") { dwiro() }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        setContentView(mom)

        // 영상이 소리 자리(오디오 포커스)를 따로 쥐지 않게 — 듣기 일꾼이 「다른 소리가 시작되었다」며 아주 멈추지 않도록.
        // 전화는 위 salpim 이 1초마다 살펴 멈춤
        if (Build.VERSION.SDK_INT >= 26) { try { bv.setAudioFocusRequest(AudioManager.AUDIOFOCUS_NONE) } catch (_: Exception) { } }
        bv.setOnPreparedListener { mp ->
            dasiSu = 0
            dasiDanchu.visibility = View.GONE
            try { mp.setVolume(kr.or.ada.app.SoriJurim.gyesu, kr.or.ada.app.SoriJurim.gyesu) } catch (_: Exception) { }
            kr.or.ada.app.SoriJurim.tteigi(bogiJid)   // 2.19.0 (261217) 영상 소리도 만지면 10%
            bogiJid = kr.or.ada.app.SoriJurim.butigi { g -> try { mp.setVolume(g, g) } catch (_: Exception) { } }
            bv.start()
            allim("영상으로 연결되었습니다.")
            try { Girok.namgi("bogi", mapOf("mal" to "영상 연결됨", "sid" to sid)) } catch (_: Exception) { }
        }
        bv.setOnErrorListener { _, what, extra ->
            try { Girok.namgi("bogi", mapOf("mal" to "영상 오류", "sid" to sid, "what" to what, "extra" to extra)) } catch (_: Exception) { }
            teulgo = false
            if (tonghwa) return@setOnErrorListener true
            // 2.14.0 (261128 새방클) 다시 연결하기 전에 방송이 살아 있는지 중계에 물음 — 보내는 쪽이 멈췄는데 남은 조각을 되풀이해 틀던 일
            bangSalpigi { st -> dwiil(st) }
            true
        }
        bv.setOnCompletionListener {
            // 생방송 목록이 끝났다고 알려 옴 — 방송이 끝났거나 보내는 쪽이 멈춤. 2.14.0 중계에 물어 끝났으면 첫 화면으로, 아니면 다시 이음
            teulgo = false
            if (!tonghwa) bangSalpigi { st -> dwiil(st) }
        }

        Deut.bogiJung = true   // 듣기 일꾼은 소리를 쉼
        Deut.bogiBang?.let { if (it.sid == sid) { bonWho = it.who; bonJemok = it.jemok } }   // 2.20.0
        if (bonJemok.isEmpty()) bonJemok = jemok
        if (sid.isEmpty()) { allim("볼 방송을 찾지 못했습니다. 뒤로 가서 다시 골라 주십시오."); return }
        allim("영상을 불러오고 있습니다.")
        if (!tonghwaJung()) teulgi() else { tonghwa = true; allim("전화 중이라 통화가 끝나면 영상을 틀어 드립니다.") }
        hd.postDelayed(salpim, 1000)
        hd.postDelayed({ wiDwiro.requestFocus() }, 250)
    }

    /** 2.14.0 잠깐 끊긴 것이면 저절로 다시 붙음(세 번까지), 그래도 안 되면 다시 연결하기 단추 */
    private fun dasiJalmot() {
        if (dasiSu < 3) {
            dasiSu++
            allim("영상이 끊겨 다시 연결하고 있습니다.")
            hd.postDelayed({ if (!tonghwa && !isFinishing) teulgi() }, 3000)
        } else {
            allim("영상을 세 번 다시 열어 보았지만 열리지 않았습니다. 아래 영상 다시 연결하기를 누르시거나, 뒤로 가서 소리로 들으십시오.")
            dasiDanchu.visibility = View.VISIBLE
        }
    }

    /** 2.14.0 중계 대답에 따라 — 0 방이 닫힘(첫 화면으로), 2 보내는 쪽이 잠시 멈춤(기다림), 1 살아 있음(다시 이음) */
    private fun dwiil(st: Int) {
        if (ieoChatneun) return   // 2.20.0 새 방을 찾는 중
        when (st) {
            0 -> bangKkeunnam()
            2 -> gidarigi()
            else -> dasiJalmot()
        }
    }

    /** 2.14.0 방이 닫힘 — 알리고 3초 뒤 첫 화면으로 */
    private fun bangKkeunnam() {
        if (ieoChatneun) return
        ieoChatneun = true; ieoSijak = System.currentTimeMillis()
        gidariJung = false
        dasiDanchu.visibility = View.GONE
        allim("보내는 쪽이 방송을 새로 여는지 잠시 살펴봅니다.")
        ieoChatgi()
    }

    /** 2.20.0 이름 끝의 「(이어서)」·「(다시 연결)」은 빼고 견줌(웹 듣기 화면과 같게) */
    private fun gibon(t: String) = t.replace(Regex("(\\s*\\((이어서|다시 연결)\\))+\\s*$"), "")

    /** 2.20.0 같은 현장영상해설사·같은 제목의 새 방을 3초마다 찾음 — 영상이 있으면 그 자리에서 이어 보이고, 소리만이면 첫 화면에서 소리로, 20초 안에 없으면 끝 */
    private fun ieoChatgi() {
        val s0 = sid
        Thread {
            var hit: org.json.JSONObject? = null
            try {
                val c = java.net.URL(Deut.JUNGYE + "/moklok?_c=" + System.currentTimeMillis()).openConnection() as java.net.HttpURLConnection
                c.connectTimeout = 6000; c.readTimeout = 6000; c.useCaches = false
                val a = org.json.JSONObject(c.inputStream.bufferedReader().readText()).optJSONArray("rows")
                if (a != null && bonWho.isNotEmpty()) for (i in 0 until a.length()) {
                    val o = a.optJSONObject(i) ?: continue
                    val jong = o.optString("jong")
                    if (jong != "live" && jong != "bangsong") continue
                    if (o.optString("sid") == s0 || o.optString("sid").isEmpty() || o.optInt("maji", 0) > 30) continue
                    if (o.optString("who") == bonWho && gibon(o.optString("title")) == gibon(bonJemok)) { hit = o; break }
                }
            } catch (_: Exception) { }
            hd.post {
                if (isFinishing || sid != s0 || !ieoChatneun) return@post
                val h = hit
                val jinan = System.currentTimeMillis() - ieoSijak
                if (h != null && h.optBoolean("hls", false)) {
                    sid = h.optString("sid"); ieoChatneun = false; dasiSu = 0
                    Deut.bogiBang = Deut.InteonetBang(sid, h.optString("title"), h.optString("who"), h.optInt("cho"), true)
                    allim("같은 방송이 새로 열렸습니다. 영상을 이어 보여 드립니다.")
                    try { Girok.namgi("bogi", mapOf("mal" to "새 방으로 영상 따라감", "sid" to sid, "jeon" to s0)) } catch (_: Exception) { }
                    teulgi()
                    return@post
                }
                val soriMan = h != null && !h.optString("mime").contains("video")
                if (h != null && (soriMan || jinan >= 20000)) {
                    sid = h.optString("sid"); ieoChatneun = false
                    Deut.bogiBang = null
                    allim("보내는 쪽이 지금 소리만 보내고 있어 소리로 이어 들려 드립니다. 영상이 다시 오면 첫 화면에 영상으로 보기가 나옵니다.")
                    try { Girok.namgi("bogi", mapOf("mal" to "새 방이 소리만이라 소리로", "sid" to sid, "jeon" to s0)) } catch (_: Exception) { }
                    hd.postDelayed({ if (!isFinishing) dwiro() }, 3000)
                    return@post
                }
                if (jinan < 20000) { hd.postDelayed({ if (!isFinishing && ieoChatneun) ieoChatgi() }, 3000); return@post }
                ieoChatneun = false
                bangKkeunnamJinjja()
            }
        }.start()
    }

    /** 새 방도 없을 때 — 정말 끝남. 알리고 3초 뒤 첫 화면으로 */
    private fun bangKkeunnamJinjja() {
        gidariJung = false
        dasiDanchu.visibility = View.GONE
        allim("이 방송은 끝났습니다. 첫 화면으로 돌아갑니다.")
        try { Girok.namgi("bogi", mapOf("mal" to "방송 끝나 영상 닫음", "sid" to sid)) } catch (_: Exception) { }
        hd.postDelayed({ if (!isFinishing) dwiro() }, 3000)
    }

    /** 2.14.0 보완 — 방은 열려 있는데 45초 넘게 조각이 안 옴(보내는 쪽 「일시정지」·인터넷 끊김). 닫지 않고 15초마다 물어, 다시 나오면 이어 틀고 방이 닫히면 첫 화면으로 */
    private fun gidarigi() {
        if (!gidariJung) {
            gidariJung = true
            dasiDanchu.visibility = View.GONE
            allim("보내는 쪽이 잠시 멈췄습니다. 다시 나오면 저절로 연결해 드립니다.")
            try { Girok.namgi("bogi", mapOf("mal" to "보내는 쪽 멈춰 기다림", "sid" to sid)) } catch (_: Exception) { }
        }
        hd.postDelayed({
            if (gidariJung && !tonghwa && !isFinishing) bangSalpigi { st ->
                if (!gidariJung || tonghwa) return@bangSalpigi
                when (st) {
                    0 -> bangKkeunnam()
                    1 -> { gidariJung = false; dasiSu = 0; allim("방송이 다시 나옵니다. 영상을 연결합니다."); teulgi() }
                    else -> gidarigi()
                }
            }
        }, 15000)
    }

    /** 2.14.0 중계에 방송 상태를 물음 — 0 방이 닫힘, 1 살아 있음, 2 방은 열렸는데 45초 넘게 조각이 안 옴. 물어보지 못하면 1(다시 연결하기) */
    private fun bangSalpigi(f: (Int) -> Unit) {
        Thread {
            var st = 1
            try {
                val c = java.net.URL(Deut.JUNGYE + "/sangtae?sid=" + Uri.encode(sid)).openConnection() as java.net.HttpURLConnection
                c.connectTimeout = 6000; c.readTimeout = 6000; c.useCaches = false
                val j = org.json.JSONObject(c.inputStream.bufferedReader().readText())
                if (j.optBoolean("ok", false)) {
                    if (j.optBoolean("on", false)) { val w0 = j.optString("who"); val t0 = j.optString("title"); if (w0.isNotEmpty()) hd.post { bonWho = w0; if (t0.isNotEmpty()) bonJemok = t0 } }   // 2.20.0
                    st = if (!j.optBoolean("on", false)) 0 else if (j.optDouble("maji", 0.0) < 45) 1 else 2
                }
            } catch (_: Exception) { }
            hd.post { if (!isFinishing) f(st) }
        }.start()
    }

    /** 지금 나가는 자리부터 틂 — 생방송이라 처음부터 목록을 다시 받음 */
    private fun teulgi() {
        if (sid.isEmpty()) return
        try {
            bv.stopPlayback()
            bv.setVideoURI(Uri.parse(Deut.JUNGYE + "/hls/" + Uri.encode(sid) + "/index.m3u8"))
            teulgo = true
        } catch (_: Exception) {
            teulgo = false
            allim("영상을 틀지 못했습니다. 아래 영상 다시 연결하기를 눌러 주십시오.")
            dasiDanchu.visibility = View.VISIBLE
        }
    }

    private fun meomchugi() {
        try { bv.stopPlayback() } catch (_: Exception) { }
        teulgo = false
    }

    /** 뒤로 — 늘 앱 첫 화면으로(앱 밖으로 나가지 않음). 같은 방송을 소리로 이어 들려 드림 */
    private fun dwiro() {
        meomchugi()
        Deut.bogiJung = false
        if (sid.isNotEmpty() && Deut.kyeojim) Deut.goreun = sid
        startActivity(Intent(this, BangsongActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
        finish()
    }

    @Deprecated("옛 뒤로 가기 받기")
    override fun onBackPressed() { dwiro() }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_BACK) { dwiro(); return true }
        return super.onKeyDown(keyCode, event)
    }

    override fun onDestroy() {
        kr.or.ada.app.SoriJurim.tteigi(bogiJid)   // 2.19.0
        hd.removeCallbacksAndMessages(null)
        meomchugi()
        Deut.bogiJung = false
        super.onDestroy()
    }
}
