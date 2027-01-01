// 2.516.14 할일장 52 (이사장님 12-28 16시 33분 「카드와 페이 두 가지가 다 있으면 좋겠어 … 그렇게 선택을, 버튼을 찾기 어려운 건 말로도」,
//   16시 37분 「보안은 무엇보다 철저해야 돼」) 예매 결제 수단 — 결제 화면에서 등록해 둔 카드(3장까지)와 페이 가운데 말이나 단추로 고르기.
//   보안: 카드 번호는 폰 잠금 보관함(키체인)에만, 서버·기록·백업에 보내거나 남기지 않음. 채울 때마다 얼굴·지문(폰 암호) 확인 — 폰에 잠금 암호가 없으면 채우지 않음.
//   정해 둔 결제 누리집(https, 주소 끝이 맞는 곳)에서만 채움. 클립보드를 쓰지 않고 소리로 번호를 읽지 않음. 결제 단추는 길눈이 절대 누르지 않음.
import Foundation
import WebKit
import LocalAuthentication

enum GyeoljeSudan {
    /// 쓰실 수 있는 페이(이용자가 등록한 것만 결제 화면에서 여쭘)
    static let payMok = ["카카오페이", "네이버페이", "토스페이", "삼성페이", "페이코", "애플페이"]
    static var pay: [String] {
        get {
            #if targetEnvironment(simulator)
            if ProcessInfo.processInfo.environment["SIHUM_KOBUS"] != nil { return ["카카오페이", "토스페이", "네이버페이"] }   // 시험에서만 — 결제 수단을 등록하신 폰과 같게
            #endif
            return (Yeolsoe.ilgi("seoryu_pay") ?? "").split(separator: ",").map(String.init).filter { payMok.contains($0) }
        }
        set { Yeolsoe.sseugi("seoryu_pay", newValue.filter { payMok.contains($0) }.joined(separator: ",")) }
    }
    /// 결제 화면에서 고를 카드 — 번호가 있는 것만, 세 장까지
    static var kadeu: [GyeoljeKadeu] { Array(JungyoBeonho.kadeu.filter { $0.beonho.filter { $0.isNumber }.count >= 14 }.prefix(3)) }
    static func kadeuIreum(_ k: GyeoljeKadeu) -> String {
        let n = k.ireum.trimmingCharacters(in: .whitespaces)
        return (n.isEmpty ? "카드" : n) + " 끝 네 자리 " + JungyoBeonho.dwiNe(k.beonho)
    }

    /// 카드 칸을 채워도 되는 누리집 — 판매처와 결제 대행사. https 이고 주소 끝이 이 가운데 하나여야 함
    static let mideum = ["ybtour.co.kr", "inicis.com", "kginicis.com", "nicepay.co.kr", "tosspayments.com", "kcp.co.kr", "danal.co.kr",
                         "kgmobilians.com", "mobilians.co.kr", "ksnet.co.kr", "kspay.co.kr", "settlebank.co.kr", "payco.com", "kobus.co.kr",
                         "t-money.co.kr", "theksa.co.kr", "smartro.co.kr", "nicepay.com", "allthegate.com", "uplus.co.kr", "tosspay.com"]
    static func mideulManhan(_ u: URL?) -> Bool {
        guard let u = u, u.scheme?.lowercased() == "https", let h = u.host?.lowercased() else { return false }
        return mideum.contains { h == $0 || h.hasSuffix("." + $0) }
    }

    /// 본인 확인 — 폰 잠금 암호가 없으면 확인할 길이 없으므로 카드를 채우지 않음(서류 보기와 달리 더 엄격하게)
    static func bonin(_ kkeut: @escaping (Bool, String) -> Void) {
        let c = LAContext()
        var e: NSError?
        guard c.canEvaluatePolicy(.deviceOwnerAuthentication, error: &e) else { kkeut(false, "폰에 잠금 암호가 없어 카드를 채우지 않습니다. 폰 설정에서 암호를 정하시거나 결제를 직접 해 주십시오."); return }
        c.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "결제 카드 칸을 채우려고 본인인지 확인합니다.") { ok, _ in
            DispatchQueue.main.async { kkeut(ok, ok ? "" : "본인 확인이 되지 않아 카드를 채우지 않았습니다.") }
        }
    }

    private static func js(_ o: [String: Any]) -> String {
        guard let d = try? JSONSerialization.data(withJSONObject: o), let s = String(data: d, encoding: .utf8) else { return "{}" }
        return s
    }

    /// 판매처 결제 화면에서 결제 수단(페이 이름이나 신용카드)과 카드사를 고름 — 결제 단추는 누르지 않음. 고른 것의 이름을 돌려줌
    static func sudanGoreugiJS(_ sudan: String, kadeusa: String) -> String {
        let p = js(["s": sudan, "k": kadeusa])
        return """
        (function(P){ function g(e){return e?(e.textContent||e.value||'').replace(/\\s+/g,'').trim():'';}
          function ttak(t){ var l=document.querySelectorAll('label,button,a,li,span,input[type=radio],div[role=button]'); for(var i=0;i<l.length;i++){ var x=l[i], w=g(x)+(x.getAttribute('aria-label')||'').replace(/\\s+/g,'')+(x.getAttribute('title')||''); if(w.length<=24 && w.indexOf(t)>=0 && !/결제하기|결제요청|구매하기|결제진행/.test(w)){ try{x.click();}catch(e){} return w;} } return ''; }
          var a=''; if(P.s==='카드'){ a=ttak('신용카드')||ttak('신용/체크')||ttak('카드결제')||ttak('일반결제'); } else { a=ttak(P.s)||ttak(P.s.replace('페이','pay')); }
          var b=''; if(P.k){ var ss=document.querySelectorAll('select'); for(var i=0;i<ss.length;i++){ var s=ss[i]; for(var j=0;j<s.options.length;j++){ var o=g(s.options[j]); if(o && P.k.indexOf(o.replace('카드',''))>=0 && o.length>=2){ s.selectedIndex=j; ['input','change'].forEach(function(k){s.dispatchEvent(new Event(k,{bubbles:true}));}); b=o; break; } } if(b) break; } if(!b) b=ttak(P.k.replace('카드',''))?P.k:''; }
          return JSON.stringify({a:a,b:b}); })(\(p));
        """
    }

    /// 결제 대행사 화면에서 카드 칸 채우기 — 채운 칸의 수만 돌려줌(번호는 돌려주지도 남기지도 않음)
    static func kadeuChaeumJS(_ k: GyeoljeKadeu, saengil: String) -> String {
        let bh = k.beonho.filter { $0.isNumber }
        let yu = k.yuhyo.filter { $0.isNumber }   // MMYY 또는 MMYYYY
        let mm = yu.count >= 4 ? String(yu.prefix(2)) : ""
        let yy = yu.count >= 4 ? String(yu.suffix(2)) : ""
        let bi = String(k.bimil.filter { $0.isNumber }.prefix(2))
        let sg = saengil.filter { $0.isNumber }
        let p = js(["n": bh, "m": mm, "y": yy, "p": bi, "c": k.cvc.filter { $0.isNumber }, "b": sg.count == 8 ? String(sg.suffix(6)) : sg])
        return """
        (function(P){ var su=0; function bit(e){ return ((e.name||'')+' '+(e.id||'')+' '+(e.placeholder||'')+' '+(e.getAttribute('aria-label')||'')+' '+(e.title||'')).toLowerCase(); }
          function neo(e,v){ if(!e||!v) return; var pr=e.tagName==='SELECT'?HTMLSelectElement.prototype:HTMLInputElement.prototype; try{ e.focus(); Object.getOwnPropertyDescriptor(pr,'value').set.call(e,v); ['input','keyup','change','blur'].forEach(function(k){e.dispatchEvent(new Event(k,{bubbles:true}));}); su++; }catch(x){} }
          function sel(e,v){ if(!e||!v) return; for(var i=0;i<e.options.length;i++){ var o=e.options[i]; if(o.value===v||o.value===('20'+v)||(o.textContent||'').replace(/\\D/g,'')===v||(o.textContent||'').replace(/\\D/g,'')===('20'+v)){ e.selectedIndex=i; e.dispatchEvent(new Event('change',{bubbles:true})); su++; return; } } }
          var l=[].slice.call(document.querySelectorAll('input,select')).filter(function(e){ return e.offsetParent!==null && !/hidden|checkbox|radio|submit|button/.test(e.type||''); });
          var kb=l.filter(function(e){ return /card.?no|cardnum|card_num|cardnumber|카드번호|cno/.test(bit(e)); });
          if(kb.length>=4){ for(var i=0;i<4;i++) neo(kb[i],P.n.slice(i*4,i===3?undefined:i*4+4)); } else if(kb.length===1){ neo(kb[0],P.n); }
          l.forEach(function(e){ var t=bit(e); if(e.tagName==='SELECT'){ if(/month|mm|월|expmon|exp_m/.test(t)) sel(e,P.m); else if(/year|yy|년|expyear|exp_y/.test(t)) sel(e,P.y); return; }
            if(/expmon|exp_m|validmonth|유효.*월|\\bmm\\b|month/.test(t)) neo(e,P.m); else if(/expyear|exp_y|validyear|유효.*년|\\byy\\b|year/.test(t)) neo(e,P.y);
            else if(/expiry|exp|유효기간|mm\\/yy/.test(t)) neo(e,P.m+P.y); else if(/pass|pwd|비밀번호|비번/.test(t)) neo(e,P.p);
            else if(/birth|생년월일|jumin|social|인증번호.*6/.test(t)) neo(e,P.b); else if(/cvc|cvv|보안코드/.test(t)) neo(e,P.c); });
          return su; })(\(p));
        """
    }
}

/// 결제 화면에서 고른 수단으로 이어 가기(메인) — 카드는 본인 확인 뒤 결제 창이 뜨면 그곳에서만 채움
final class GyeoljeIeum {
    static let shared = GyeoljeIeum()
    private var gidarim: GyeoljeKadeu?
    private var gidarimT = Date.distantPast

    func goreum(_ sudan: String, kadeu: GyeoljeKadeu?, web: WKWebView?, kkeut: @escaping (String) -> Void) {
        guard let w = web else { kkeut("결제 화면을 찾지 못했습니다. 직접 해 주십시오."); return }
        if let k = kadeu {
            GyeoljeSudan.bonin { ok, why in
                guard ok else { kkeut(why); return }
                self.gidarim = k; self.gidarimT = Date()
                Girok.shared.namgi("yemae_gyeolje_sudan", ["jong": "kadeu"])
                if GyeoljeSudan.mideulManhan(w.url) {
                    w.evaluateJavaScript(GyeoljeSudan.sudanGoreugiJS("카드", kadeusa: k.ireum)) { _, _ in
                        // 같은 화면에 카드 칸이 있으면 바로 채움, 없으면 결제 창이 뜰 때 채움
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { self.chaeugi(w, kkeut) }
                    }
                } else {
                    kkeut("이 화면은 정해 둔 결제 화면이 아닐 수 있어 카드를 넣지 않았습니다. 직접 해 주십시오.")
                    self.biugi()
                }
            }
            return
        }
        Girok.shared.namgi("yemae_gyeolje_sudan", ["jong": "pay", "pay": sudan])
        guard GyeoljeSudan.mideulManhan(w.url) else { kkeut("이 화면은 정해 둔 결제 화면이 아닐 수 있어 고르지 않았습니다. 직접 해 주십시오."); return }
        w.evaluateJavaScript(GyeoljeSudan.sudanGoreugiJS(sudan, kadeusa: "")) { r, _ in
            let a = ((r as? String).flatMap { $0.data(using: .utf8) }.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: String] })?["a"] ?? ""
            kkeut(a.isEmpty ? "결제 화면에서 \(sudan)를 찾지 못했습니다. 화면에서 직접 골라 주십시오." : "\(sudan)를 골랐습니다. 금액을 확인하시고 결제하기 단추를 누르시면 \(sudan) 앱이 열립니다. 그 앱에서 승인만 하시면 됩니다.")
        }
    }

    /// 결제 창(새 창)이 다 뜨면 — 기다리는 카드가 있고 정해 둔 결제 누리집이면 채움
    func changBoim(_ w: WKWebView) {
        guard gidarim != nil, Date().timeIntervalSince(gidarimT) < 180 else { biugi(); return }
        chaeugi(w) { m in SoriEngine.shared.kkokMal(m) }
    }

    private func chaeugi(_ w: WKWebView, _ kkeut: @escaping (String) -> Void) {
        guard let k = gidarim, Date().timeIntervalSince(gidarimT) < 180 else { biugi(); return }
        guard GyeoljeSudan.mideulManhan(w.url) else { return }   // 판매처 화면이면 결제 창을 기다림
        let sg = Seoryuham.jeokeun("saengil")
        w.evaluateJavaScript(GyeoljeSudan.kadeuChaeumJS(k, saengil: sg)) { r, _ in
            let su = (r as? NSNumber)?.intValue ?? 0
            guard su > 0 else { return }   // 카드 칸이 아직 없는 화면 — 다음 창을 기다림
            self.biugi()
            Girok.shared.namgi("yemae_gyeolje_chaeum", ["kan": su])   // 몇 칸을 채웠는지만(번호·금액은 남기지 않음)
            kkeut("카드 칸을 채웠습니다. 화면의 금액을 확인하시고 결제 단추를 직접 눌러 주십시오. 길눈은 결제 단추를 누르지 않습니다.")
        }
    }

    /// 들고 있던 카드를 지움 — 채웠거나 3분이 지나면
    func biugi() { gidarim = nil }
}
