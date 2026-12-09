// LVD 송출 아이폰 — 촬영 방향 (1.22.0판, 빌드 261209-BI37, 새방클, 이사장님 결정 2026-12-07 「1」, 고치기 승인 2026-12-09 「1부터 순서대로 수정하자」)
// 이사장님 말씀(2026-12-07): LVD 송출 카메라가 세로로만 찍혀 불편 — 가로 촬영도 되게. 폰 자세 따라 저절로 바뀌고, 가로·세로를 골라 고정할 수도 있게.
// 하는 일
//   1. 더 보기의 「촬영 방향」 단추로 세 가지를 차례로 고름: 폰 자세 따라 저절로(처음값) → 가로로 고정 → 세로로 고정.
//   2. 폰 자세는 폰의 기울기(가속도)로 가림 — 아이폰 「화면 세로 고정」을 켜 두셔도 알아챔(예전에는 화면 방향을 따라 세로로만 찍혔음).
//      1초 넘게 같은 자세일 때만 바꿈(걷거나 흔들릴 때 자꾸 바뀌지 않게). 폰을 바닥에 눕혀 두면 앞 방향을 그대로 둠.
//   3. 가로로 고정: 폰을 어느 쪽으로 눕혀 들든 영상이 바로 서게 가로로만. 세로로 고정: 늘 세로.
//   4. 쓰는 곳: 무대 영상 녹화(1분 조각마다 그때 방향), BYOD와 함께 나가는 인터넷 영상(바뀌면 곧바로),
//      교육 녹화·인터넷 방송 화면(녹화·방송을 시작하기 전까지 화면이 방향을 따라 돌고, 시작하면 그 방향으로 고정 — 녹화 중 영상 크기가 바뀌어 끊기지 않게).
//   5. 기울기는 카메라를 쓰는 동안만 잼(전지를 아끼려고 1초에 다섯 번).
import Foundation
import CoreMotion
import AVFoundation
import UIKit

final class ChwalyeongBanghyang {
    static let shared = ChwalyeongBanghyang()

    enum Goreum: String { case jadong, garo, sero }

    static var goreum: Goreum {
        get { Goreum(rawValue: UserDefaults.standard.string(forKey: "chwalyeong_banghyang") ?? "") ?? .jadong }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "chwalyeong_banghyang"); shared.allyeo() }
    }

    static func goreumMal(_ g: Goreum) -> String {
        switch g {
        case .jadong: return "폰 자세 따라 저절로"
        case .garo: return "가로로 고정"
        case .sero: return "세로로 고정"
        }
    }

    static func daeum(_ g: Goreum) -> Goreum {
        switch g {
        case .jadong: return .garo
        case .garo: return .sero
        case .sero: return .jadong
        }
    }

    private let motion = CMMotionManager()
    private let mq = OperationQueue()
    private let jamgeum = NSLock()
    private var _pon: AVCaptureVideoOrientation = .portrait        // 폰 자세(바로 선 영상이 되는 방향)
    private var _garo: AVCaptureVideoOrientation = .landscapeRight // 마지막으로 눕혀 든 쪽
    private var hubo: AVCaptureVideoOrientation?
    private var huboSu = 0
    private var cheot = true                                       // 재기 시작 뒤 첫 값은 곧바로 씀(첫 녹화 조각이 바로 서게)
    private var sseuneun = Set<String>()                          // main 에서만 만짐
    private var bomyeon: [String: () -> Void] = [:]                // main 에서만 만짐

    private init() {
        mq.maxConcurrentOperationCount = 1   // 처음값은 세로 — 재기 시작 뒤 첫 기울기 값을 곧바로 씀
    }

    /// 지금 찍을 방향(어느 줄기에서나)
    var jigeum: AVCaptureVideoOrientation {
        jamgeum.lock(); defer { jamgeum.unlock() }
        switch ChwalyeongBanghyang.goreum {
        case .jadong: return _pon == .portraitUpsideDown ? .portrait : _pon
        case .garo: return _garo
        case .sero: return .portrait
        }
    }

    var garoInga: Bool { let o = jigeum; return o == .landscapeLeft || o == .landscapeRight }

    /// 카메라를 쓰기 시작할 때·끝낼 때(어느 줄기에서나) — 쓰는 곳이 하나라도 있으면 기울기를 잼
    func kyeogi(_ i: String) { DispatchQueue.main.async { self.sseuneun.insert(i); self.jaegiKyeogi() } }
    func kkeugi(_ i: String) {
        DispatchQueue.main.async {
            self.sseuneun.remove(i)
            if self.sseuneun.isEmpty { self.motion.stopAccelerometerUpdates() }
        }
    }

    /// 방향이 바뀌면 부를 것(main) — 이름마다 하나
    func bogi(_ i: String, _ f: (() -> Void)?) { DispatchQueue.main.async { self.bomyeon[i] = f } }

    private func allyeo() { DispatchQueue.main.async { self.bomyeon.values.forEach { $0() } } }

    private func jaegiKyeogi() {
        guard motion.isAccelerometerAvailable, !motion.isAccelerometerActive else { return }
        motion.accelerometerUpdateInterval = 0.2
        mq.addOperation { [weak self] in self?.cheot = true }
        motion.startAccelerometerUpdates(to: mq) { [weak self] d, _ in
            guard let s = self, let a = d?.acceleration else { return }
            s.gariggi(a.x, a.y, a.z)
        }
    }

    /// 기울기로 자세 가리기 — 중력이 폰의 어느 쪽으로 쏠렸는가(mq 에서만)
    private func gariggi(_ x: Double, _ y: Double, _ z: Double) {
        if abs(z) > 0.8 { hubo = nil; huboSu = 0; return }   // 눕혀 둠 — 앞 방향 그대로
        let sae: AVCaptureVideoOrientation?
        if abs(x) > abs(y) + 0.25 { sae = x < 0 ? .landscapeRight : .landscapeLeft }    // 위쪽이 왼편(홈 쪽이 오른편)이면 landscapeRight
        else if abs(y) > abs(x) + 0.25 { sae = y < 0 ? .portrait : .portraitUpsideDown }
        else { sae = nil }
        guard let o = sae else { return }
        if o == hubo { huboSu += 1 } else { hubo = o; huboSu = 1 }
        guard huboSu >= 5 || cheot else { return }   // 1초(처음 한 번은 곧바로)
        cheot = false
        jamgeum.lock()
        let ap = _pon, apGaro = _garo
        _pon = o
        if o == .landscapeLeft || o == .landscapeRight { _garo = o }
        let bakkwim = (ap != _pon) || (apGaro != _garo)
        jamgeum.unlock()
        if bakkwim { allyeo() }
    }

    // MARK: 교육 녹화·인터넷 방송 화면 돌리기 — 화면(웹)의 카메라는 화면 방향을 따름

    /// 화면이 허락하는 방향으로 돌림(main)
    static func hwamyeonDollim(_ o: AVCaptureVideoOrientation?, allim: Bool = false) {
        let m: UIInterfaceOrientationMask
        switch o {
        case .some(.landscapeRight): m = .landscapeRight
        case .some(.landscapeLeft): m = .landscapeLeft
        default: m = .portrait
        }
        guard ByodAppDelegate.heoyong != m else { return }
        ByodAppDelegate.heoyong = m
        if allim { UIAccessibility.post(notification: .announcement, argument: m == .portrait ? "카메라가 세로로 찍습니다." : "카메라가 가로로 찍습니다.") }
        for sc in UIApplication.shared.connectedScenes {
            guard let ws = sc as? UIWindowScene else { continue }
            ws.windows.forEach { $0.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations() }
            ws.requestGeometryUpdate(.iOS(interfaceOrientations: m)) { e in
                ByodGirok.shared.namgi("hwamyeon_dollim", ["mal": e.localizedDescription])
            }
        }
    }
}

/// 1.22.0 화면이 허락하는 방향 — 교육 녹화·인터넷 방송 화면에서만 가로를 허락하고, 나머지는 늘 세로
final class ByodAppDelegate: NSObject, UIApplicationDelegate {
    static var heoyong: UIInterfaceOrientationMask = .portrait
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        ByodAppDelegate.heoyong
    }
}
