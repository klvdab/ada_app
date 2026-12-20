// 길눈의 눈 — 카메라 하나를 모든 기능이 함께 씀 (2.511.0, 빌드 261220-I131, 대클)
// 이사장님 지시 2026-12-20 11시 50분: 「촛점 즉 시점이 가는곳에는 자연스럽게 다 눈에 들어오지만 … 보고자하는 그것을 뇌에 인식하게 하자는거 …
//   우선은 눈의 역할을 하는 카메라라도 제대로 세워 놓자 … 각종 기능들을 다 모아서 서로 상반돼는 부분이 없도록 조율해주고 카메라가 여러기능에 적응할 수 있는 환경을 만들어 놓자는거」
//
// 세 겹으로 나눔
//   눈(Nun)      : 장면을 대 줌. 지금은 폰 카메라, 나중에 원샷·메타 안경은 NunBakkat 으로 끼움 — 기능 쪽은 고칠 것이 없음
//   일꾼(각 기능) : 글자·사람·바코드·지폐와 색·빛·가리키기·한마디. 눈에 이름을 올려 두면 정한 때마다 장면을 받음. 카메라를 직접 열지 않음
//   뇌(NunNoe)   : 여럿이 한꺼번에 알리려 할 때 무엇을 먼저 말할지 고름. 지금은 폰 안의 차례표(PonNoe), 나중에 다른 뇌로 바꿔 끼울 수 있음
// 장면은 폰 안에서만 쓰고 곧바로 버림. 담지도 보내지도 않음.
import AVFoundation
import ImageIO
import UIKit

/// 눈이 일꾼에게 건네는 장면 하나
struct NunJang {
    let px: CVPixelBuffer
    /// 바로 세우는 방향
    let bang: CGImagePropertyOrientation
    /// 긴 쪽 시야(도) — 거리를 어림할 때
    let sijya: Double
    /// 장면 밝기(카메라가 붙여 준 값, 없으면 nil)
    let balgi: Double?
}

/// 폰 밖의 눈 — 원샷, 메타 안경 같은 카메라. 켜면 장면을 Nun.shared.neoki 로 넣어 줌
protocol NunBakkat: AnyObject {
    var ireum: String { get }
    func kyeogi(_ kkeut: @escaping (Bool) -> Void)
    func kkeugi()
}

final class Nun: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    static let shared = Nun()

    /// 보는 넓이
    enum Neolbi: String, CaseIterable {
        case neolge, botong, gakkapge
        var ireum: String { self == .neolge ? "넓게" : (self == .botong ? "보통" : "가깝게") }
    }
    @Published private(set) var neolbi: Neolbi = Neolbi(rawValue: UserDefaults.standard.string(forKey: "gn.nunNeolbi") ?? "") ?? .botong

    private struct Ilkkun {
        let gan: Double                 // 몇 초마다 장면을 받을지
        let gakkai: Bool                // 손에 든 것을 가까이 보는 일인가(초점)
        let jul: DispatchQueue          // 그 기능의 줄 — 한 기능 안에서는 장면이 겹치지 않음
        let jang: (NunJang) -> Void
        var jiT = Date.distantPast
        var bappeum = false
    }

    private var wonham: [String: Int] = [:]   // 메인에서만 — 지금 켜 두기를 바라는 일꾼
    private var beon = 0
    private let sesyeon = AVCaptureSession()
    private let jul = DispatchQueue(label: "gilnun.nun", qos: .userInitiated)
    // 아래는 jul 에서만
    private var ilkkun: [String: Ilkkun] = [:]
    private var dolgo = 0               // 지금 장면을 보고 있는 일꾼 수
    private let hanbeone = 2            // 한꺼번에 둘까지 — 폰이 버벅거리지 않게
    private var kige: AVCaptureDevice?
    private var kkin: Neolbi?           // 지금 끼워 둔 카메라의 넓이
    private var sijya: Double = 63
    private var bakkat: NunBakkat?
    private var bakkatKyeojim = false
    private var bang: CGImagePropertyOrientation = .right
    private var jangSu = 0              // 카메라가 준 장면 수
    private var jangT = Date.distantPast
    private var meomchumIyu = 0

    /// 2.512.0 (261220, 이사장님 「보겠다고만 하고 함흥차사였어」) 장면이 정말 들어오는지 — (장면 수, 마지막 장면 뒤 초, 멈춘 까닭)
    func sangtae(_ f: @escaping (Int, Double, Int) -> Void) {
        jul.async {
            let a = self.jangSu, b = Date().timeIntervalSince(self.jangT), c = self.meomchumIyu
            DispatchQueue.main.async { f(a, b, c) }
        }
    }
    /// 장면이 들어오지 않을 때 카메라를 처음부터 다시 엶
    func dasiYeolgi() {
        jul.async {
            guard self.bakkat == nil, !self.ilkkun.isEmpty else { return }
            if self.sesyeon.isRunning { self.sesyeon.stopRunning() }
            self.sesyeon.beginConfiguration()
            for i in self.sesyeon.inputs { self.sesyeon.removeInput(i) }
            for o in self.sesyeon.outputs { self.sesyeon.removeOutput(o) }
            self.sesyeon.commitConfiguration()
            self.kige = nil; self.kkin = nil
            self.matchugi()
        }
    }

    override init() {
        super.init()
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        NotificationCenter.default.addObserver(forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            let b: CGImagePropertyOrientation?
            switch UIDevice.current.orientation {
            case .portrait: b = .right
            case .portraitUpsideDown: b = .left
            case .landscapeLeft: b = .up
            case .landscapeRight: b = .down
            default: b = nil            // 눕혀 드셨으면 앞의 방향 그대로
            }
            if let b = b { self?.jul.async { self?.bang = b } }
        }
        NotificationCenter.default.addObserver(forName: .AVCaptureSessionWasInterrupted, object: sesyeon, queue: nil) { [weak self] n in
            let r = (n.userInfo?[AVCaptureSessionInterruptionReasonKey] as? NSNumber)?.intValue ?? 0
            Girok.shared.namgi("nun_meomchum", ["iyu": r])
            self?.jul.async { self?.meomchumIyu = r }
        }
        NotificationCenter.default.addObserver(forName: .AVCaptureSessionInterruptionEnded, object: sesyeon, queue: nil) { [weak self] _ in
            self?.jul.async { self?.meomchumIyu = 0 }
        }
        NotificationCenter.default.addObserver(forName: .AVCaptureSessionRuntimeError, object: sesyeon, queue: nil) { [weak self] n in
            Girok.shared.namgi("nun_oryu", ["code": ((n.userInfo?[AVCaptureSessionErrorKey] as? NSError)?.code ?? 0)])
            self?.jul.asyncAfter(deadline: .now() + 1) { self?.matchugi() }
        }
    }

    // MARK: 일꾼이 쓰는 문

    /// 이름을 올림 — 눈이 꺼져 있으면 켬. kkeut 는 메인에서(카메라를 열었으면 참)
    func deul(_ ireum: String, gan: Double, gakkai: Bool = false, jul q: DispatchQueue, jang: @escaping (NunJang) -> Void, kkeut: @escaping (Bool) -> Void) {
        beon += 1
        let b = beon
        wonham[ireum] = b
        jul.async {
            self.ilkkun[ireum] = Ilkkun(gan: gan, gakkai: gakkai, jul: q, jang: jang)
            let ok = self.matchugi()
            if !ok { self.ilkkun[ireum] = nil }
            // 여는 사이에 그만두셨으면 켜졌다고 알리지 않음
            DispatchQueue.main.async { if self.wonham[ireum] == b { kkeut(ok); if ok { HolloJikim.shared.sijak(ireum) } } }
        }
    }

    /// 이름을 내림 — 아무도 없으면 눈을 감음
    func naga(_ ireum: String) {
        wonham[ireum] = nil
        HolloJikim.shared.kkeut(ireum)
        jul.async {
            guard self.ilkkun.removeValue(forKey: ireum) != nil else { return }
            self.matchugi()
        }
    }

    func neolbiBakkugi(_ n: Neolbi) {
        if n == .neolge, AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) == nil {
            SoriEngine.shared.kkokMal("이 폰에는 넓게 보는 카메라가 없습니다. 보통으로 둡니다.")
            return
        }
        neolbi = n
        UserDefaults.standard.set(n.rawValue, forKey: "gn.nunNeolbi")
        Girok.shared.namgi("nun_neolbi", ["n": n.rawValue])
        jul.async { self.matchugi() }
    }

    /// 폰 밖의 눈을 끼움(nil 이면 폰 카메라로 돌아옴)
    func bakkatKkiugi(_ b: NunBakkat?) {
        jul.async {
            if self.bakkatKyeojim { self.bakkat?.kkeugi(); self.bakkatKyeojim = false }
            self.bakkat = b
            Girok.shared.namgi("nun_bakkat", ["ireum": b?.ireum ?? "폰"])
            self.matchugi()
        }
    }

    /// 폰 밖의 눈이 장면을 넣는 문
    func neoki(_ px: CVPixelBuffer, bang: CGImagePropertyOrientation, sijya: Double) {
        jul.async {
            guard self.bakkat != nil else { return }
            self.nanugi(NunJang(px: px, bang: bang, sijya: sijya, balgi: nil))
        }
    }

    // MARK: 카메라(jul)

    @discardableResult
    private func matchugi() -> Bool {
        if ilkkun.isEmpty {
            if sesyeon.isRunning { sesyeon.stopRunning() }
            if bakkatKyeojim { bakkat?.kkeugi(); bakkatKyeojim = false }
            return true
        }
        if let b = bakkat {
            if sesyeon.isRunning { sesyeon.stopRunning() }
            if !bakkatKyeojim {
                bakkatKyeojim = true
                b.kyeogi { ok in
                    if !ok { SoriEngine.shared.kkokMal("\(b.ireum) 카메라를 열지 못해 폰 카메라로 봅니다."); self.bakkatKkiugi(nil) }
                }
            }
            return true
        }
        let n = UserDefaults.standard.string(forKey: "gn.nunNeolbi").flatMap { Neolbi(rawValue: $0) } ?? .botong
        if kkin != n { guard kkiugi(n) else { return false } }
        chojeom()
        if !sesyeon.isRunning { sesyeon.startRunning() }
        return true
    }

    private func kkiugi(_ n: Neolbi) -> Bool {
        let k0 = n == .neolge ? AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) : nil
        guard let k = k0 ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else { return false }
        sesyeon.beginConfiguration()
        defer { sesyeon.commitConfiguration() }
        if k !== kige {
            for i in sesyeon.inputs { sesyeon.removeInput(i) }
            sesyeon.sessionPreset = .high
            guard let ip = try? AVCaptureDeviceInput(device: k), sesyeon.canAddInput(ip) else { kige = nil; kkin = nil; return false }
            sesyeon.addInput(ip)
            kige = k
        }
        if sesyeon.outputs.isEmpty {
            let op = AVCaptureVideoDataOutput()
            op.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]   // 색과 밝기를 세는 기능도 함께 쓰게
            op.alwaysDiscardsLateVideoFrames = true
            guard sesyeon.canAddOutput(op) else { return false }
            sesyeon.addOutput(op)
            op.setSampleBufferDelegate(self, queue: jul)
        }
        let bae: CGFloat = n == .gakkapge ? min(2, k.activeFormat.videoMaxZoomFactor) : 1
        if (try? k.lockForConfiguration()) != nil { k.videoZoomFactor = bae; k.unlockForConfiguration() }
        let bon = Double(k.activeFormat.videoFieldOfView) * .pi / 180
        sijya = 2 * atan(tan(bon / 2) / Double(bae)) * 180 / .pi
        kkin = n
        return true
    }

    /// 손에 든 것만 보는 일들뿐이면 가까운 초점으로, 하나라도 먼 것을 보는 일이 있으면 두루
    private func chojeom() {
        guard let k = kige, (try? k.lockForConfiguration()) != nil else { return }
        if k.isFocusModeSupported(.continuousAutoFocus) { k.focusMode = .continuousAutoFocus }
        if k.isAutoFocusRangeRestrictionSupported { k.autoFocusRangeRestriction = ilkkun.values.allSatisfy({ $0.gakkai }) ? .near : .none }
        k.unlockForConfiguration()
    }

    // MARK: 장면 나누기(jul)

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        jangT = Date()
        guard bakkat == nil, dolgo < hanbeone, let px = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        var bv: Double?
        if let att = CMCopyDictionaryOfAttachments(allocator: nil, target: sampleBuffer, attachmentMode: kCMAttachmentMode_ShouldPropagate) as? [String: Any],
           let exif = att[kCGImagePropertyExifDictionary as String] as? [String: Any] {
            bv = (exif[kCGImagePropertyExifBrightnessValue as String] as? NSNumber)?.doubleValue
        }
        nanugi(NunJang(px: px, bang: bang, sijya: sijya, balgi: bv))
    }

    /// 오래 기다린 일꾼부터, 한꺼번에 둘까지. 폰이 뜨거우면 띄엄띄엄
    private func nanugi(_ j: NunJang) {
        let now = Date()
        jangSu += 1; jangT = now
        let neurim: Double
        switch ProcessInfo.processInfo.thermalState {
        case .serious: neurim = 2
        case .critical: neurim = 4
        default: neurim = 1
        }
        let doen = ilkkun.filter { !$0.value.bappeum && now.timeIntervalSince($0.value.jiT) >= $0.value.gan * neurim }
            .sorted { now.timeIntervalSince($0.value.jiT) / $0.value.gan > now.timeIntervalSince($1.value.jiT) / $1.value.gan }
        for (n, ik) in doen {
            guard dolgo < hanbeone else { break }
            ilkkun[n]?.jiT = now
            ilkkun[n]?.bappeum = true
            dolgo += 1
            ik.jul.async {
                ik.jang(j)
                self.jul.async { self.dolgo -= 1; self.ilkkun[n]?.bappeum = false }
            }
        }
    }
}

// MARK: - 뇌 — 여럿이 알리려 할 때 무엇을 먼저

/// 알리고 싶은 말 하나
struct NunHubo {
    enum Jong: Int {            // 뒤로 갈수록 먼저
        case hanmadi = 0, saek, geul, sangpum, don, saram, wiheom
    }
    let jong: Jong
    let mal: String
    let ttae: Date
    /// 이만큼 지나면 때를 놓친 말이라 버림(초)
    var sumyeong: Double {
        switch jong {
        case .wiheom, .saram: return 2
        case .geul: return 4
        default: return 8
        }
    }
}

/// 무엇을 말할지 고르는 뇌 — 바꿔 끼울 수 있음
protocol NunNoe {
    /// 기다리는 말 가운데 지금 말할 것의 차례(없으면 nil)
    func goreugi(_ hubo: [NunHubo]) -> Int?
    /// 지금 하는 말을 끊고 이 말을 할지
    func kkeunki(_ jigeum: NunHubo, _ sae: NunHubo, chaek: Bool) -> Bool
}

/// 폰 안의 차례표 — 다가오는 사람 → 사람 → 지폐 → 상품 → 글자 → 색 → 한마디. 같은 것끼리는 방금 본 것
struct PonNoe: NunNoe {
    func goreugi(_ h: [NunHubo]) -> Int? {
        h.indices.max { a, b in h[a].jong.rawValue != h[b].jong.rawValue ? h[a].jong.rawValue < h[b].jong.rawValue : h[a].ttae < h[b].ttae }
    }
    func kkeunki(_ jigeum: NunHubo, _ sae: NunHubo, chaek: Bool) -> Bool {
        if sae.jong == .wiheom { return false }                    // 경고는 말소리 쪽에서 저절로 먼저 나옴
        if jigeum.jong == .hanmadi || jigeum.jong == .saek { return sae.jong.rawValue >= NunHubo.Jong.geul.rawValue }
        if jigeum.jong != .geul { return false }
        if chaek { return false }                                  // 책 읽기 — 읽던 글을 끝까지
        return sae.jong.rawValue >= NunHubo.Jong.geul.rawValue     // 즉시 읽기 — 새로 비친 것이 먼저
    }
}

