// 1.22.0 (261207-BI37, 새방클, 대표님 승인 261207 「1」) 촬영 방향 — 폰을 가로로 들면 가로로, 세로로 들면 세로로
// 대표님 말씀: 지금은 세로로만 촬영되어 바꾸려면 또 손을 대야 함 — 폰 자세에 따라 저절로 바뀌는 것도, 가로·세로를 골라 정하는 것도 좋음.
//   1. 폰 자세는 기울기 감지기(CoreMotion 중력)로 봄 — 화면 회전 잠금과 상관없이 폰을 든 자세만 봄(이 앱 화면은 세로 그대로라 보이스오버 순서가 흔들리지 않음).
//   2. 자세가 바뀌어도 3초쯤 그대로 있어야 바꿈(받는 쪽 화면이 출렁이지 않게). 폰을 눕혀 놓으면 앞의 자세 그대로.
//   3. 설정(더 보기 「촬영 방향」): 자동(기본)·가로 고정·세로 고정. 고정이면 나가는 영상 모양을 그것으로 못 박고 모자라는 쪽은 가운데를 잘라 맞춤.
//   4. 앱 안 웹 화면(교육 녹화·인터넷 방송)에는 window.__lvdJase(하늘 쪽이 폰 윗변에서 시계 방향으로 몇 도)와 window.__lvdBhSeol 로 알려 줌 — 웹 heorak.js 가 영상을 바로 세움.
import Foundation
import CoreMotion
import AVFoundation
import WebKit

final class JaseGamji {
    static let shared = JaseGamji()
    static let KI = "byodBhSeol"   // auto·garo·sero

    /// 촬영 방향 설정
    static var seol: String {
        get { let v = UserDefaults.standard.string(forKey: KI) ?? "auto"; return (v == "garo" || v == "sero") ? v : "auto" }
        set { UserDefaults.standard.set(newValue, forKey: KI); shared.webAllyeo() }
    }
    static func seolMal(_ s: String) -> String { s == "garo" ? "가로 고정" : (s == "sero" ? "세로 고정" : "자동(폰 자세 따라)") }
    static func daeumSeol(_ s: String) -> String { s == "auto" ? "garo" : (s == "garo" ? "sero" : "auto") }

    private let mm = CMMotionManager()
    private let q = OperationQueue()
    private let jamgeum = NSLock()
    private var _gak = 0            // 지금 정해진 자세: 하늘 쪽이 폰 윗변에서 시계 방향으로 0·90·180·270
    private var _hubo = -1
    private var _huboTtae = Date.distantPast
    private var _algo = false       // 감지기 값을 한 번이라도 받았나
    private var sseuneun = 0        // 켜 달라는 곳 수
    private var tik: Timer?         // 웹 화면에 1초마다 다시 알림(화면을 새로 읽어도 맞게)
    /// 감지기 값을 받았나 — 받기 전에는 영상 모양을 정하지 않으려고
    var algo: Bool { jamgeum.lock(); defer { jamgeum.unlock() }; return _algo }

    /// 지금 자세(도)
    var gak: Int { jamgeum.lock(); defer { jamgeum.unlock() }; return _gak }
    /// 카메라 연결에 줄 방향 — 화면이 세로로 고정된 이 앱에서 영상이 바로 서게
    var yeongsangBanghyang: AVCaptureVideoOrientation { JaseGamji.banghyang(gak) }
    static func banghyang(_ g: Int) -> AVCaptureVideoOrientation {
        switch g { case 90: return .landscapeRight; case 180: return .portraitUpsideDown; case 270: return .landscapeLeft; default: return .portrait }
    }
    /// 설정까지 따진 나가는 영상 모양 — true 면 가로
    var garoInga: Bool {
        switch JaseGamji.seol { case "garo": return true; case "sero": return false; default: return gak % 180 != 0 }
    }

    private init() { q.maxConcurrentOperationCount = 1 }

    /// 켜기 — 카메라를 쓰는 곳마다 부르고, 끝나면 kkeugi
    func kyeogi() {
        DispatchQueue.main.async {
            self.sseuneun += 1
            guard self.sseuneun == 1 else { return }
            self.tik?.invalidate()
            self.tik = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                guard let self = self, self.webdeul.count > 0 else { return }
                self.webAllyeo()
            }
            guard self.mm.isDeviceMotionAvailable else { return }
            self.mm.deviceMotionUpdateInterval = 0.2
            self.mm.startDeviceMotionUpdates(to: self.q) { [weak self] m, _ in
                guard let self = self, let g = m?.gravity else { return }
                // 중력은 땅 쪽 — 하늘 쪽은 그 반대. 폰 윗변(+y)에서 시계 방향 각도
                if (g.x * g.x + g.y * g.y).squareRoot() < 0.5 { return }   // 눕혀 놓음
                let a = atan2(-g.x, -g.y) * 180 / Double.pi
                let n = ((Int((a / 90).rounded()) * 90) % 360 + 360) % 360
                self.batgi(n)
            }
        }
    }
    func kkeugi() {
        DispatchQueue.main.async {
            if self.sseuneun > 0 { self.sseuneun -= 1 }
            if self.sseuneun == 0 { self.mm.stopDeviceMotionUpdates(); self.tik?.invalidate(); self.tik = nil }
        }
    }

    private func batgi(_ n: Int) {
        jamgeum.lock()
        var bakkwim = false
        if !_algo { _algo = true; bakkwim = _gak != n; _gak = n; _hubo = -1 }   // 처음 값은 바로
        else if n == _gak { _hubo = -1 }
        else if n != _hubo { _hubo = n; _huboTtae = Date() }
        else if Date().timeIntervalSince(_huboTtae) >= 3 { _gak = n; _hubo = -1; bakkwim = true }
        jamgeum.unlock()
        if bakkwim { webAllyeo() }
    }

    // MARK: 앱 안 웹 화면에 알리기
    private var webdeul = NSHashTable<WKWebView>.weakObjects()
    func webDalgi(_ w: WKWebView) { DispatchQueue.main.async { self.webdeul.add(w); self.webAllyeo() } }
    var jsMal: String { "window.__lvdJase=\(gak);window.__lvdBhSeol='\(JaseGamji.seol)';" }
    func webAllyeo() {
        DispatchQueue.main.async {
            let js = self.jsMal
            for w in self.webdeul.allObjects { w.evaluateJavaScript(js, completionHandler: nil) }
        }
    }
}
