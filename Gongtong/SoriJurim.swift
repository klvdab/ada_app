// 소리 10% 줄이기 — 협회 모든 앱이 함께 씀 (1.0.0, 빌드 261217-SJ1, 새방클)
//   이사장님 원칙(261217): 「앱에서 나오는 모든 음향(동영상·라디오·안내 멘트)은 시각장애인이 화면을 터치하면
//   반드시 10%만 남기고 작아지게 — 그래야 보이스오버·톡백을 쓸 수 있다」(처음 20%라 하셨다가 같은 날 10%로, 길눈과 같게)
//
//   ● 보이스오버 커서가 옮겨 가면(화면을 만지면) 앱 소리를 곧바로 10%로 줄이고,
//     보이스오버가 그 줄을 다 읽고 2초 뒤(길눈과 같은 잣대: 0.8초 + 글자 수 × 0.075초, 7초까지 + 2초) 원래 크기로 되돌림
//   ● 쓰는 법
//       SoriJurim.sijak()                                  — 앱이 켜질 때 한 번
//       let id = SoriJurim.shared.butigi { g in 재생기.volume = 원래크기 * g }   — 소리 나는 것마다(되돌릴 때 g = 1)
//       SoriJurim.shared.tteigi(id)                        — 그 소리가 사라질 때
//       SoriJurim.shared.malhagi(syn, u)                   — syn.speak(u) 대신. 말하는 중에 만지면 남은 말을 10%로 이어 말함(끊지 않음)
//       SoriJurim.shared.web(웹뷰)                          — 웹 화면의 동영상·소리도 함께(아이폰은 웹 소리 크기를 막아 두어 그동안 잠시 끔)
//       SoriJurim.shared.gyesu                             — 지금 곱할 값(0.1 또는 1)

import UIKit
import AVFoundation
import WebKit

final class SoriJurim {
    static let shared = SoriJurim()
    static let JURIM: Float = 0.1

    private(set) var jurim = false
    var gyesu: Float { jurim ? SoriJurim.JURIM : 1 }

    private var kkaji = Date.distantPast
    private var sigye: Timer?
    private var bakkwim: [UUID: (Float) -> Void] = [:]
    private let webs = NSHashTable<WKWebView>.weakObjects()
    private var malDaeri: [ObjectIdentifier: MalJurimDaeri] = [:]

    static func sijak() { _ = shared }

    private init() {
        NotificationCenter.default.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil, queue: .main) { [weak self] n in
            guard UIAccessibility.isVoiceOverRunning else { return }
            var gil = 12
            if let el = n.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? NSObject {
                gil = (el.accessibilityLabel ?? "").count + (el.accessibilityValue ?? "").count + (el.accessibilityHint ?? "").count
            }
            self?.manjim(cho: min(7, 0.8 + Double(gil) * 0.075) + 2)
        }
    }

    /// 소리 나는 것 하나를 붙임 — 붙이는 순간 지금 값으로 한 번 부름
    @discardableResult
    func butigi(_ f: @escaping (Float) -> Void) -> UUID {
        let id = UUID()
        bakkwim[id] = f
        f(gyesu)
        return id
    }
    func tteigi(_ id: UUID?) { if let id = id { bakkwim[id] = nil } }

    /// 웹 화면을 붙임(약하게 쥠 — 화면이 닫히면 저절로 빠짐)
    func web(_ w: WKWebView) {
        webs.add(w)
        if jurim { w.evaluateJavaScript(SoriJurim.JS_JURIM, completionHandler: nil) }
    }

    /// 만졌음 — cho 초 동안 10%
    func manjim(cho: Double = 3) {
        kkaji = max(kkaji, Date().addingTimeInterval(cho))
        if !jurim { jurim = true; allyeo() }
        sigyeGeolgi()
    }

    private func sigyeGeolgi() {
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: max(0.2, kkaji.timeIntervalSinceNow), repeats: false) { [weak self] _ in
            guard let s = self else { return }
            if Date() < s.kkaji { s.sigyeGeolgi(); return }
            s.jurim = false
            s.allyeo()
        }
    }

    private func allyeo() {
        let g = gyesu
        for f in bakkwim.values { f(g) }
        for d in malDaeri.values { d.bakkwim(g) }
        let js = jurim ? SoriJurim.JS_JURIM : SoriJurim.JS_DOEGI
        for w in webs.allObjects { w.evaluateJavaScript(js, completionHandler: nil) }
    }

    /// syn.speak(u) 대신 — 지금 값으로 말하고, 말하는 중에 값이 바뀌면 남은 말을 바뀐 크기로 이어 말함
    func malhagi(_ syn: AVSpeechSynthesizer, _ u: AVSpeechUtterance) {
        let k = ObjectIdentifier(syn)
        let d = malDaeri[k] ?? MalJurimDaeri(syn)
        malDaeri[k] = d
        d.sijak(u, gyesu)
        syn.speak(u)
    }

    // 웹 화면: 소리 크기를 바꿀 수 있으면 10%로, 못 하면(아이폰) 그동안 끔. 이용자가 일부러 끈 것은 건드리지 않음. 화면이 따로 가진 줄이기(TV 해설 화면 등)도 부름
    static let JS_JURIM = "(function(){try{if(window.speechSynthesis)window.speechSynthesis.cancel();}catch(e){}try{if(window.__lvdManjim)window.__lvdManjim();}catch(e){}document.querySelectorAll('video,audio').forEach(function(m){try{if(m.dataset.lvdj||m.muted)return;var v=m.volume;m.volume=Math.min(v,0.1);if(Math.abs(m.volume-Math.min(v,0.1))<0.02){m.dataset.lvdj='1';m.dataset.lvdjv=String(v);}else{m.muted=true;m.dataset.lvdj='2';}}catch(e){}});})();"
    static let JS_DOEGI = "(function(){document.querySelectorAll('video,audio').forEach(function(m){try{if(m.dataset.lvdj==='1'){m.volume=parseFloat(m.dataset.lvdjv||'1');}else if(m.dataset.lvdj==='2'){m.muted=false;}delete m.dataset.lvdj;delete m.dataset.lvdjv;}catch(e){}});})();"
}

/// 말소리 대리 — 앱이 쓰던 말 알림(delegate)을 그대로 이어 주면서, 크기가 바뀌면 남은 말을 바뀐 크기로 이어 말함
final class MalJurimDaeri: NSObject, AVSpeechSynthesizerDelegate {
    private weak var syn: AVSpeechSynthesizer?
    private weak var wonrae: AVSpeechSynthesizerDelegate?
    private var wonU: AVSpeechUtterance?      // 앱이 아는 말
    private var jigeum: AVSpeechUtterance?    // 지금 나오는 말(이어 말하기면 새 말)
    private var bonKeugi: Float = 1
    private var wichi = 0
    private var gyesuJigeum: Float = 1
    private var bakkuneun: AVSpeechUtterance?

    init(_ s: AVSpeechSynthesizer) {
        syn = s
        wonrae = s.delegate
        super.init()
        s.delegate = self
    }

    func sijak(_ u: AVSpeechUtterance, _ g: Float) {
        if let s = syn, s.delegate !== self { wonrae = s.delegate; s.delegate = self }   // 앱이 알림을 다시 단 경우
        bonKeugi = u.volume
        u.volume = bonKeugi * g
        gyesuJigeum = g
        wonU = u; jigeum = u; wichi = 0; bakkuneun = nil
    }

    func bakkwim(_ g: Float) {
        guard g != gyesuJigeum else { return }
        gyesuJigeum = g
        guard let s = syn, s.isSpeaking, let j = jigeum else { return }
        let str = j.speechString as NSString
        guard wichi < str.length else { return }
        let nameum = str.substring(from: wichi)
        guard !nameum.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let n = AVSpeechUtterance(string: nameum)
        n.voice = j.voice; n.rate = j.rate; n.pitchMultiplier = j.pitchMultiplier
        n.volume = bonKeugi * g
        bakkuneun = j
        jigeum = n; wichi = 0
        s.stopSpeaking(at: .immediate)
        s.speak(n)
    }

    private func bon(_ u: AVSpeechUtterance) -> AVSpeechUtterance? { u === jigeum ? (wonU ?? u) : nil }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, willSpeakRangeOfSpeechString r: NSRange, utterance u: AVSpeechUtterance) {
        if u === jigeum { wichi = r.location }
        if u === wonU { wonrae?.speechSynthesizer?(s, willSpeakRangeOfSpeechString: r, utterance: u) }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didStart u: AVSpeechUtterance) {
        if u === wonU { wonrae?.speechSynthesizer?(s, didStart: u) }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
        if let b = bon(u) { wonrae?.speechSynthesizer?(s, didFinish: b) }
        else if u !== bakkuneun { wonrae?.speechSynthesizer?(s, didFinish: u) }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) {
        if u === bakkuneun { bakkuneun = nil; return }   // 크기를 바꾸려고 끊은 것 — 앱에는 알리지 않음
        if let b = bon(u) { wonrae?.speechSynthesizer?(s, didCancel: b) } else { wonrae?.speechSynthesizer?(s, didCancel: u) }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didPause u: AVSpeechUtterance) { wonrae?.speechSynthesizer?(s, didPause: bon(u) ?? u) }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didContinue u: AVSpeechUtterance) { wonrae?.speechSynthesizer?(s, didContinue: bon(u) ?? u) }
}
