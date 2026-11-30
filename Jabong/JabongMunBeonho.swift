// 아이폰 자봉 2.44.0 (261130-I43, 이사장님 지시 2026-11-30 「1」 자봉 6단계) — 승강장 문 번호 저절로 읽기
// 안드로이드 JbMunBeonho.kt 와 같음.
//   봉사자가 역 안을 그리며 승강장을 따라 걸을 때, 폰 뒤 카메라가 스크린도어에 붙은 「4-2」 같은 칸-문 번호를 저절로 읽어
//   그 걸음 자리에 「승강장 문 4-2」 표시를 남김. 손을 대거나 서 있는 분께 비켜 달라고 하지 않아도 됨(이사장님 말씀 2026-09-05·11-30).
//   · 사진은 남기지 않고 화면도 띄우지 않음 — 1초에 한 장만 폰 안(Vision)에서 읽음
//   · 칸은 1~10, 문은 1~4 만 받음. 같은 번호를 3초 안에 두 번 읽어야 남김(헛읽기 막기)
import Foundation
import AVFoundation
import Vision
import UIKit

final class JabongMunBeonho: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    static let shared = JabongMunBeonho()

    @Published private(set) var kyeojim = false
    /// 읽어 낸 번호(4-2)를 화면 줄에서 받음
    var badeum: ((String) -> Void)?

    static var sseunda: Bool {
        get { (UserDefaults.standard.object(forKey: "jb.munBeonho") as? Bool) ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "jb.munBeonho") }
    }

    private let q = DispatchQueue(label: "kr.or.ada.jabong.munBeonho")
    private var ses: AVCaptureSession?
    private var maTtae = Date.distantPast
    private var bunseokJung = false
    private var hubo = ""
    private var huboTtae = Date.distantPast
    private var namgin = ""
    private var namginTtae = Date.distantPast

    private static let kkol = try! NSRegularExpression(pattern: "^\\s*(10|[1-9])\\s*[-–—_]\\s*([1-4])\\s*$")

    /// 2.44.0 화면·승강장 표시에서 켬 — 허락이 없으면 까닭을 말하고 설정을 바로 열어 고치러 가게
    func kyeogiAnnae() {
        if kyeojim { return }
        if badeum == nil { badeum = { JeomGeurigi.shared.munBeonhoBadeum($0) } }
        sijak { e in
            if e == "heorak" {
                JabongMunBeonho.mal("카메라 허락이 없어 문 번호를 읽지 못합니다. 설정에서 카메라를 허용해 주십시오. 설정을 엽니다.")
                if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
            } else if let e = e { JabongMunBeonho.mal(e) }
            else {
                UIApplication.shared.isIdleTimerDisabled = true
                JabongMunBeonho.mal("문 번호 저절로 읽기를 켰습니다. 폰 뒤 카메라가 앞을 보게 가슴 앞에 들고, 스크린도어 쪽으로 천천히 걸어 주십시오. 문 번호를 읽으면 그 자리에 남기고 짧게 진동합니다.")
            }
        }
    }

    static func mal(_ t: String) {
        if Seoljeong.shared.malKyeojim { SoriEngine.shared.mal(t) } else { UIAccessibility.post(notification: .announcement, argument: t) }
    }

    /// 카메라 허락까지 살펴 켬 — 오류 말(없으면 nil)을 돌려줌
    func sijak(_ kkeut: @escaping (String?) -> Void) {
        if kyeojim { kkeut(nil); return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: kyeogi(kkeut)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { ok ? self.kyeogi(kkeut) : kkeut("heorak") }
            }
        default: kkeut("heorak")
        }
    }

    private func kyeogi(_ kkeut: @escaping (String?) -> Void) {
        guard let d = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let inp = try? AVCaptureDeviceInput(device: d) else { kkeut("카메라를 켜지 못했습니다."); return }
        let s = AVCaptureSession()
        s.sessionPreset = .hd1280x720
        guard s.canAddInput(inp) else { kkeut("카메라를 켜지 못했습니다. 다른 앱이 카메라를 쓰고 있는지 살펴 주십시오."); return }
        s.addInput(inp)
        let out = AVCaptureVideoDataOutput()
        out.alwaysDiscardsLateVideoFrames = true
        out.setSampleBufferDelegate(self, queue: q)
        guard s.canAddOutput(out) else { kkeut("카메라를 켜지 못했습니다."); return }
        s.addOutput(out)
        ses = s
        hubo = ""; namgin = ""
        q.async { s.startRunning() }
        kyeojim = true
        Girok.shared.namgi("jb_munbeonho_sijak", [:])
        kkeut(nil)
    }

    func kkeugi() {
        let s = ses
        ses = nil
        q.async { s?.stopRunning() }
        DispatchQueue.main.async { self.kyeojim = false; UIApplication.shared.isIdleTimerDisabled = false }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = Date()
        guard !bunseokJung, now.timeIntervalSince(maTtae) >= 1.0, let px = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        bunseokJung = true; maTtae = now
        defer { bunseokJung = false }
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages = ["ko-KR", "en-US"]
        r.usesLanguageCorrection = false
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: .right, options: [:])
        try? h.perform([r])
        var chajeun: String?
        for x in r.results ?? [] {
            guard let c = x.topCandidates(1).first else { continue }
            let t = c.string
            let ns = t as NSString
            if let m = Self.kkol.firstMatch(in: t, range: NSRange(location: 0, length: ns.length)) {
                chajeun = ns.substring(with: m.range(at: 1)) + "-" + ns.substring(with: m.range(at: 2)); break
            }
        }
        guard let b = chajeun else { return }
        if b != hubo || now.timeIntervalSince(huboTtae) > 3 { hubo = b; huboTtae = now; return }   // 두 번째에 확정
        if b == namgin && now.timeIntervalSince(namginTtae) < 20 { return }   // 같은 문은 20초 안에 다시 남기지 않음
        namgin = b; namginTtae = now
        DispatchQueue.main.async { self.badeum?(b) }
    }
}
