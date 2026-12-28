// 2.516.14 할일장 52 (이사장님 12-28 16시 33분·37분, 아이폰 GyeoljeSudan.swift 와 같음) 예매 결제 수단 — 등록해 둔 카드(3장까지)와 페이 가운데 말이나 단추로 고르기.
//   보안: 카드 번호는 폰 키스토어로 잠근 파일에만(서버·기록·백업에 보내거나 남기지 않음). 채울 때마다 지문·얼굴·화면 잠금 확인 — 폰에 화면 잠금이 없으면 채우지 않음.
//   정해 둔 결제 누리집(https, 주소 끝이 맞는 곳)에서만 채움. 클립보드를 쓰지 않고 소리로 번호를 읽지 않음. 결제 단추는 길눈이 절대 누르지 않음.
package kr.or.ada.app.gilnun

import android.app.KeyguardManager
import android.content.Context
import android.net.Uri
import android.webkit.WebView
import org.json.JSONObject

internal object GyeoljeSudan {
    val payMok = listOf("카카오페이", "네이버페이", "토스페이", "삼성페이", "페이코")
    fun pay(c: Context): List<String> = (c.getSharedPreferences("gilnun", Context.MODE_PRIVATE).getString("seoryu_pay", "") ?: "").split(",").filter { it in payMok }
    fun payNoki(c: Context, l: List<String>) { c.getSharedPreferences("gilnun", Context.MODE_PRIVATE).edit().putString("seoryu_pay", l.filter { it in payMok }.joinToString(",")).apply() }
    fun kadeu(c: Context): List<GyeoljeKadeu> = NnJungyo.kadeu(c).filter { k -> k.beonho.count { it.isDigit() } >= 14 }.take(3)
    fun kadeuIreum(k: GyeoljeKadeu): String = (k.ireum.trim().ifEmpty { "카드" }) + " 끝 네 자리 " + NnJungyo.dwiNe(k.beonho)

    val mideum = listOf("ybtour.co.kr", "inicis.com", "kginicis.com", "nicepay.co.kr", "tosspayments.com", "kcp.co.kr", "danal.co.kr",
        "kgmobilians.com", "mobilians.co.kr", "ksnet.co.kr", "kspay.co.kr", "settlebank.co.kr", "payco.com", "kobus.co.kr",
        "t-money.co.kr", "theksa.co.kr", "smartro.co.kr", "nicepay.com", "allthegate.com", "uplus.co.kr", "tosspay.com")
    fun mideulManhan(u: String?): Boolean {
        val p = try { Uri.parse(u ?: return false) } catch (e: Exception) { return false }
        if (p.scheme?.lowercase() != "https") return false
        val h = p.host?.lowercase() ?: return false
        return mideum.any { h == it || h.endsWith(".$it") }
    }

    private fun js(o: Map<String, String>): String { val j = JSONObject(); for ((k, v) in o) j.put(k, v); return j.toString() }

    fun sudanGoreugiJS(sudan: String, kadeusa: String): String = SUDAN.replace("PJSON", js(mapOf("s" to sudan, "k" to kadeusa)))

    fun kadeuChaeumJS(k: GyeoljeKadeu, saengil: String): String {
        val yu = k.yuhyo.filter { it.isDigit() }
        val sg = saengil.filter { it.isDigit() }
        return KADEU.replace("PJSON", js(mapOf("n" to k.beonho.filter { it.isDigit() }, "m" to (if (yu.length >= 4) yu.take(2) else ""), "y" to (if (yu.length >= 4) yu.takeLast(2) else ""),
            "p" to k.bimil.filter { it.isDigit() }.take(2), "c" to k.cvc.filter { it.isDigit() }, "b" to (if (sg.length == 8) sg.takeLast(6) else sg))))
    }

    private val SUDAN = """
        (function(P){ function g(e){return e?(e.textContent||e.value||'').replace(/\s+/g,'').trim():'';}
          function ttak(t){ var l=document.querySelectorAll('label,button,a,li,span,input[type=radio],div[role=button]'); for(var i=0;i<l.length;i++){ var x=l[i], w=g(x)+(x.getAttribute('aria-label')||'').replace(/\s+/g,'')+(x.getAttribute('title')||''); if(w.length<=24 && w.indexOf(t)>=0 && !/결제하기|결제요청|구매하기|결제진행/.test(w)){ try{x.click();}catch(e){} return w;} } return ''; }
          var a=''; if(P.s==='카드'){ a=ttak('신용카드')||ttak('신용/체크')||ttak('카드결제')||ttak('일반결제'); } else { a=ttak(P.s)||ttak(P.s.replace('페이','pay')); }
          var b=''; if(P.k){ var ss=document.querySelectorAll('select'); for(var i=0;i<ss.length;i++){ var s=ss[i]; for(var j=0;j<s.options.length;j++){ var o=g(s.options[j]); if(o && P.k.indexOf(o.replace('카드',''))>=0 && o.length>=2){ s.selectedIndex=j; ['input','change'].forEach(function(k){s.dispatchEvent(new Event(k,{bubbles:true}));}); b=o; break; } } if(b) break; } if(!b) b=ttak(P.k.replace('카드',''))?P.k:''; }
          return JSON.stringify({a:a,b:b}); })(PJSON);
"""
    private val KADEU = """
        (function(P){ var su=0; function bit(e){ return ((e.name||'')+' '+(e.id||'')+' '+(e.placeholder||'')+' '+(e.getAttribute('aria-label')||'')+' '+(e.title||'')).toLowerCase(); }
          function neo(e,v){ if(!e||!v) return; var pr=e.tagName==='SELECT'?HTMLSelectElement.prototype:HTMLInputElement.prototype; try{ e.focus(); Object.getOwnPropertyDescriptor(pr,'value').set.call(e,v); ['input','keyup','change','blur'].forEach(function(k){e.dispatchEvent(new Event(k,{bubbles:true}));}); su++; }catch(x){} }
          function sel(e,v){ if(!e||!v) return; for(var i=0;i<e.options.length;i++){ var o=e.options[i]; if(o.value===v||o.value===('20'+v)||(o.textContent||'').replace(/\D/g,'')===v||(o.textContent||'').replace(/\D/g,'')===('20'+v)){ e.selectedIndex=i; e.dispatchEvent(new Event('change',{bubbles:true})); su++; return; } } }
          var l=[].slice.call(document.querySelectorAll('input,select')).filter(function(e){ return e.offsetParent!==null && !/hidden|checkbox|radio|submit|button/.test(e.type||''); });
          var kb=l.filter(function(e){ return /card.?no|cardnum|card_num|cardnumber|카드번호|cno/.test(bit(e)); });
          if(kb.length>=4){ for(var i=0;i<4;i++) neo(kb[i],P.n.slice(i*4,i===3?undefined:i*4+4)); } else if(kb.length===1){ neo(kb[0],P.n); }
          l.forEach(function(e){ var t=bit(e); if(e.tagName==='SELECT'){ if(/month|mm|월|expmon|exp_m/.test(t)) sel(e,P.m); else if(/year|yy|년|expyear|exp_y/.test(t)) sel(e,P.y); return; }
            if(/expmon|exp_m|validmonth|유효.*월|\bmm\b|month/.test(t)) neo(e,P.m); else if(/expyear|exp_y|validyear|유효.*년|\byy\b|year/.test(t)) neo(e,P.y);
            else if(/expiry|exp|유효기간|mm\/yy/.test(t)) neo(e,P.m+P.y); else if(/pass|pwd|비밀번호|비번/.test(t)) neo(e,P.p);
            else if(/birth|생년월일|jumin|social|인증번호.*6/.test(t)) neo(e,P.b); else if(/cvc|cvv|보안코드/.test(t)) neo(e,P.c); });
          return su; })(PJSON);
"""
}

/** 결제 화면에서 고른 수단으로 이어 가기 — 카드는 본인 확인 뒤 결제 창이 뜨면 그곳에서만 채움 */
internal object GyeoljeIeum {
    private var gidarim: GyeoljeKadeu? = null
    private var gidarimT = 0L

    fun goreum(a: GilnunActivity, sudan: String, kadeu: GyeoljeKadeu?, web: WebView?, kkeut: (String) -> Unit) {
        val w = web ?: run { kkeut("결제 화면을 찾지 못했습니다. 직접 해 주십시오."); return }
        if (kadeu != null) {
            val km = a.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            if (km == null || !km.isDeviceSecure) { kkeut("폰에 화면 잠금이 없어 카드를 채우지 않습니다. 폰 설정에서 화면 잠금을 정하시거나 결제를 직접 해 주십시오."); return }
            NnJungyo.hwagin(a, "결제 카드 칸을 채우려고 본인인지 확인합니다.") { ok ->
                if (!ok) { kkeut("본인 확인이 되지 않아 카드를 채우지 않았습니다."); return@hwagin }
                gidarim = kadeu; gidarimT = System.currentTimeMillis()
                Girok.namgi("yemae_gyeolje_sudan", mapOf("jong" to "kadeu"))
                if (!mideulManhan(w.url)) { biugi(); kkeut("이 화면은 정해 둔 결제 화면이 아닐 수 있어 카드를 넣지 않았습니다. 직접 해 주십시오."); return@hwagin }
                w.evaluateJavascript(sudanGoreugiJS("카드", kadeu.ireum)) { _ -> w.postDelayed({ chaeugi(w, kkeut) }, 1200) }
            }
            return
        }
        Girok.namgi("yemae_gyeolje_sudan", mapOf("jong" to "pay", "pay" to sudan))
        if (!mideulManhan(w.url)) { kkeut("이 화면은 정해 둔 결제 화면이 아닐 수 있어 고르지 않았습니다. 직접 해 주십시오."); return }
        w.evaluateJavascript(sudanGoreugiJS(sudan, "")) { r ->
            val a2 = try { JSONObject(JSONObject("{\"v\":$r}").optString("v", "{}")).optString("a", "") } catch (e: Exception) { "" }
            kkeut(if (a2.isEmpty()) "결제 화면에서 ${sudan}를 찾지 못했습니다. 화면에서 직접 골라 주십시오." else "${sudan}를 골랐습니다. 금액을 확인하시고 결제하기 단추를 누르시면 $sudan 앱이 열립니다. 그 앱에서 승인만 하시면 됩니다.")
        }
    }

    private fun sudanGoreugiJS(s: String, k: String) = GyeoljeSudan.sudanGoreugiJS(s, k)

    fun changBoim(w: WebView) {
        if (gidarim == null || System.currentTimeMillis() - gidarimT > 180000) { biugi(); return }
        chaeugi(w) { m -> Sori.mal(m) }
    }

    private fun mideulManhan(u: String?) = GyeoljeSudan.mideulManhan(u)

    private fun chaeugi(w: WebView, kkeut: (String) -> Unit) {
        val k = gidarim ?: return
        if (System.currentTimeMillis() - gidarimT > 180000) { biugi(); return }
        if (!mideulManhan(w.url)) return
        val sg = MalHagi.hwalseong?.get()?.let { NnSeoryuham.jeokeun(it, "saengil") } ?: ""
        w.evaluateJavascript(GyeoljeSudan.kadeuChaeumJS(k, sg)) { r ->
            val su = r?.trim()?.toIntOrNull() ?: 0
            if (su <= 0) return@evaluateJavascript
            biugi()
            Girok.namgi("yemae_gyeolje_chaeum", mapOf("kan" to su))
            kkeut("카드 칸을 채웠습니다. 화면의 금액을 확인하시고 결제 단추를 직접 눌러 주십시오. 길눈은 결제 단추를 누르지 않습니다.")
        }
    }

    fun biugi() { gidarim = null }
}
