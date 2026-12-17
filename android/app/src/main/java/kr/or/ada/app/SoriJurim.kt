// 소리 10% 줄이기 — 협회 모든 앱이 함께 씀 (1.0.0, 빌드 261217-SJ1, 새방클)
//   이사장님 원칙(261217): 「앱에서 나오는 모든 음향(동영상·라디오·안내 멘트)은 시각장애인이 화면을 터치하면
//   반드시 10%만 남기고 작아지게 — 그래야 보이스오버·톡백을 쓸 수 있다」(처음 20%라 하셨다가 같은 날 10%로, 길눈과 같게)
//
//   ● 톡백 커서가 옮겨 가면(화면을 만지면) 앱 소리를 곧바로 10%로 줄이고,
//     톡백이 그 줄을 다 읽고 2초 뒤(길눈과 같은 잣대: 0.8초 + 글자 수 × 0.075초, 7초까지 + 2초) 원래 크기로 되돌림
//   ● 쓰는 법
//       SoriJurim.buchigi(activity)                         — 화면(액티비티)마다 onCreate 에서 한 번
//       val id = SoriJurim.butigi { g -> 재생기.setVolume(원래크기 * g) }   — 소리 나는 것마다(되돌릴 때 g = 1)
//       SoriJurim.tteigi(id)                                — 그 소리가 사라질 때
//       SoriJurim.malhagi(tts, 글, 이름)                     — tts.speak 대신. 말하는 중에 만지면 남은 말을 10%로 이어 말함(끊지 않음)
//       SoriJurim.web(웹뷰)                                  — 웹 화면의 동영상·소리도 함께
//       SoriJurim.gyesu                                     — 지금 곱할 값(0.1 또는 1)

package kr.or.ada.app

import android.app.Activity
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityManager
import android.webkit.WebView
import java.util.WeakHashMap
import java.util.concurrent.ConcurrentHashMap

object SoriJurim {
    const val JURIM = 0.1f

    @Volatile var jurim = false
        private set
    val gyesu: Float get() = if (jurim) JURIM else 1f

    private val h = Handler(Looper.getMainLooper())
    private var kkaji = 0L
    private val bakkwim = ConcurrentHashMap<Long, (Float) -> Unit>()
    private var beonho = 0L
    private val webs = WeakHashMap<WebView, Boolean>()
    private val malDaeri = WeakHashMap<TextToSpeech, MalDaeri>()

    /** 소리 나는 것 하나를 붙임 — 붙이는 순간 지금 값으로 한 번 부름(늘 화면 줄에서) */
    fun butigi(f: (Float) -> Unit): Long {
        val id = synchronized(this) { ++beonho }
        bakkwim[id] = f
        val g = gyesu
        h.post { try { f(g) } catch (_: Exception) { } }
        return id
    }
    fun tteigi(id: Long?) { if (id != null) bakkwim.remove(id) }

    /** 웹 화면을 붙임 */
    fun web(w: WebView) {
        h.post { webs[w] = true; if (jurim) try { w.evaluateJavascript(JS_JURIM, null) } catch (_: Exception) { } }
    }

    /** 화면(액티비티)마다 한 번 — 톡백 커서가 옮겨 가는 것을 들음 */
    fun buchigi(a: Activity) {
        val am = a.getSystemService(Activity.ACCESSIBILITY_SERVICE) as? AccessibilityManager
        val d = a.window?.decorView as? ViewGroup ?: return
        d.accessibilityDelegate = object : View.AccessibilityDelegate() {
            override fun onRequestSendAccessibilityEvent(host: ViewGroup, child: View, event: AccessibilityEvent): Boolean {
                try {
                    if (event.eventType == AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUSED && am?.isTouchExplorationEnabled == true) {
                        val gil = event.text.joinToString("").length + (event.contentDescription?.length ?: 0)
                        manjim(minOf(7.0, 0.8 + gil * 0.075) + 2)
                    }
                } catch (_: Exception) { }
                return super.onRequestSendAccessibilityEvent(host, child, event)
            }
        }
    }

    /** 만졌음 — cho 초 동안 10% */
    fun manjim(cho: Double = 3.0) {
        h.post {
            kkaji = maxOf(kkaji, System.currentTimeMillis() + (cho * 1000).toLong())
            if (!jurim) { jurim = true; allyeo() }
            h.removeCallbacks(doegi)
            h.postDelayed(doegi, maxOf(200L, kkaji - System.currentTimeMillis()))
        }
    }

    private val doegi: Runnable = object : Runnable {
        override fun run() {
            val nam = kkaji - System.currentTimeMillis()
            if (nam > 0) { h.postDelayed(this, nam); return }
            jurim = false
            allyeo()
        }
    }

    private fun allyeo() {
        val g = gyesu
        for (f in bakkwim.values) try { f(g) } catch (_: Exception) { }
        for (d in malDaeri.values.toList()) try { d.bakkwim(g) } catch (_: Exception) { }
        val js = if (jurim) JS_JURIM else JS_DOEGI
        for (w in webs.keys.toList()) try { w.evaluateJavascript(js, null) } catch (_: Exception) { }
    }

    /** tts.speak 대신 — 지금 값으로 말하고, 말하는 중에 값이 바뀌면 남은 말을 바뀐 크기로 이어 말함 */
    fun malhagi(tts: TextToSpeech?, t: String, ireum: String, juljuli: Int = TextToSpeech.QUEUE_FLUSH) {
        val s = tts ?: return
        val d = synchronized(malDaeri) { malDaeri.getOrPut(s) { MalDaeri(s) } }
        d.malhagi(t, ireum, juljuli, gyesu)
    }

    private class MalDaeri(val tts: TextToSpeech) {
        @Volatile var geul = ""
        @Volatile var wichi = 0
        @Volatile var ireum = ""
        @Volatile var malhaneun = false
        @Volatile var gyesuJigeum = 1f

        init {
            tts.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) { if (id == ireum) malhaneun = true }
                override fun onDone(id: String?) { if (id == ireum) malhaneun = false }
                @Deprecated("Deprecated in Java") override fun onError(id: String?) { if (id == ireum) malhaneun = false }
                override fun onStop(id: String?, interrupted: Boolean) { if (id == ireum) malhaneun = false }
                override fun onRangeStart(id: String?, start: Int, end: Int, frame: Int) { if (id == ireum) wichi = start }
            })
        }

        fun malhagi(t: String, nm: String, juljuli: Int, g: Float) {
            geul = t; wichi = 0; ireum = nm; gyesuJigeum = g; malhaneun = true
            tts.speak(t, juljuli, Bundle().apply { putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, g) }, nm)
        }

        fun bakkwim(g: Float) {
            if (g == gyesuJigeum) return
            gyesuJigeum = g
            if (!malhaneun || !tts.isSpeaking || wichi >= geul.length) return
            val nameum = geul.substring(wichi)
            if (nameum.isBlank()) return
            val nm = ireum.substringBefore("~j") + "~j" + System.currentTimeMillis() % 100000
            geul = nameum; wichi = 0; ireum = nm
            tts.speak(nameum, TextToSpeech.QUEUE_FLUSH, Bundle().apply { putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, g) }, nm)
        }
    }

    // 웹 화면: 소리 크기를 10%로(이용자가 일부러 끈 것은 건드리지 않음). 화면이 따로 가진 줄이기(TV 해설 화면 등)도 부름
    const val JS_JURIM = "(function(){try{if(window.speechSynthesis)window.speechSynthesis.cancel();}catch(e){}try{if(window.__lvdManjim)window.__lvdManjim();}catch(e){}document.querySelectorAll('video,audio').forEach(function(m){try{if(m.dataset.lvdj||m.muted)return;var v=m.volume;m.volume=Math.min(v,0.1);if(Math.abs(m.volume-Math.min(v,0.1))<0.02){m.dataset.lvdj='1';m.dataset.lvdjv=String(v);}else{m.muted=true;m.dataset.lvdj='2';}}catch(e){}});})();"
    const val JS_DOEGI = "(function(){document.querySelectorAll('video,audio').forEach(function(m){try{if(m.dataset.lvdj==='1'){m.volume=parseFloat(m.dataset.lvdjv||'1');}else if(m.dataset.lvdj==='2'){m.muted=false;}delete m.dataset.lvdj;delete m.dataset.lvdjv;}catch(e){}});})();"
}
