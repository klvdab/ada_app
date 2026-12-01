// 아이폰 자봉 2.44.0 (261130-I43, 이사장님 지시 2026-11-30 「1」 자봉 6단계) — 승강장 문 번호 저절로 읽기
// 안드로이드 JbMunBeonho.kt 와 같음.
//   봉사자가 역 안을 그리며 승강장을 따라 걸을 때, 폰 뒤 카메라가 스크린도어에 붙은 「4-2」 같은 칸-문 번호를 저절로 읽어
//   그 걸음 자리에 「승강장 문 4-2」 표시를 남김. 손을 대거나 서 있는 분께 비켜 달라고 하지 않아도 됨(이사장님 말씀 2026-09-05·11-30).
//   · 칸은 1~10, 문은 1~4 만 받음. 같은 번호를 3초 안에 두 번 읽어야 남김(헛읽기 막기)
// 다음 판(이사장님 결정 2026-12-01 「1」 약수역 시험 뒤) — 지나가기만 하면 읽히게
//   · 문 옆 묵자 표지(문 번호·방면)를 3시나 9시 방향으로 비추며 지나감. 1초에 세 장 넘게, 줄 안 어디서든 「칸-문」, 방면도 읽음
//   · 카메라가 비추는 장면을 화면에 띄움(봉사자가 보고 확신하게), 읽으면 표지 둘레만 잘라 사진을 문 번호 표시에 붙임
//   · 역 안은 걷기 시작부터 카메라를 켜 걷는 내내 동영상으로 담음(폰 안에 두었다가 와이파이에서 협회로) — 말하며 걷기로 마이크를 쓰는 동안은 소리 없이
import Foundation
import AVFoundation
import Vision
import UIKit
import SwiftUI
import CoreImage

final class JabongMunBeonho: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {
    static let shared = JabongMunBeonho()

    @Published private(set) var kyeojim = false
    /// 읽어 낸 번호(4-2), 표지 사진(JPEG base64), 방면
    var badeum: ((String, String?, String) -> Void)?
    /// 화면에 띄우는 카메라 장면
    private(set) var ses: AVCaptureSession?

    static var sseunda: Bool {
        get { (UserDefaults.standard.object(forKey: "jb.munBeonho") as? Bool) ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "jb.munBeonho") }
    }
    /// 걷는 내내 동영상 담기(처음값 켬)
    static var yeongsangSseunda: Bool {
        get { (UserDefaults.standard.object(forKey: "jb.yeongsang") as? Bool) ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "jb.yeongsang") }
    }

    private let q = DispatchQueue(label: "kr.or.ada.jabong.munBeonho")
    private let oq = DispatchQueue(label: "kr.or.ada.jabong.munBeonho.ocr")
    private var maTtae = Date.distantPast
    private var bunseokJung = false
    private var hubo = ""
    private var huboTtae = Date.distantPast
    private var namgin = ""
    private var namginTtae = Date.distantPast
    private let ci = CIContext()

    private static let kkol = try! NSRegularExpression(pattern: "^\\s*(10|[1-9])\\s*[-–—_]\\s*([1-4])\\s*$")
    /// 줄 안 어디서든 「칸-문」 — 앞뒤에 다른 숫자가 붙으면 받지 않음
    private static let kkol2 = try! NSRegularExpression(pattern: "(?<![0-9])(10|[1-9])\\s*[-–—_~]\\s*([1-4])(?![0-9])")
    private var bonJang = 0
    private var bonTtae = Date.distantPast
    private var geulTtae = Date.distantPast

    // 동영상
    private var writer: AVAssetWriter?
    private var vIn: AVAssetWriterInput?
    private var aIn: AVAssetWriterInput?
    private var sijakdoem = false
    private(set) var yeongsangPail: URL?
    private var yeongsangId = ""

    /// 화면에서 켬 — gilId 가 있으면 걷는 내내 동영상. 허락이 없으면 설정을 바로 열어 고치러 가게
    func kyeogiAnnae(gilId: String? = nil, soriDo: Bool = false, sonEuro: Bool = true) {
        if kyeojim { return }
        if badeum == nil { badeum = { JeomGeurigi.shared.munBeonhoBadeum($0, sajin: $1, bang: $2) } }
        sijak(gilId: gilId, soriDo: soriDo) { e in
            if e == "heorak" {
                JabongMunBeonho.mal("카메라 허락이 없어 문 번호를 읽지 못합니다. 설정에서 카메라를 허용해 주십시오. 설정을 엽니다.")
                if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
            } else if let e = e { JabongMunBeonho.mal(e) }
            else {
                UIApplication.shared.isIdleTimerDisabled = true
                if sonEuro { JabongMunBeonho.mal("카메라를 켰습니다. 화면에 카메라가 비추는 장면이 나옵니다. 승강장에서는 폰 뒤 카메라를 3시나 9시 방향의 스크린도어 쪽으로 돌려 들고 지나가시면 문 옆 표지의 문 번호를 저절로 읽습니다.") }
            }
        }
    }

    static func mal(_ t: String) {
        if Seoljeong.shared.malKyeojim { SoriEngine.shared.mal(t) } else { UIAccessibility.post(notification: .announcement, argument: t) }
    }

    /// 카메라 허락까지 살펴 켬 — 오류 말(없으면 nil)을 돌려줌
    func sijak(gilId: String? = nil, soriDo: Bool = false, _ kkeut: @escaping (String?) -> Void) {
        if kyeojim { kkeut(nil); return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: kyeogi(gilId: gilId, soriDo: soriDo, kkeut)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { ok ? self.kyeogi(gilId: gilId, soriDo: soriDo, kkeut) : kkeut("heorak") }
            }
        default: kkeut("heorak")
        }
    }

    private func kyeogi(gilId: String?, soriDo: Bool, _ kkeut: @escaping (String?) -> Void) {
        guard let d = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let inp = try? AVCaptureDeviceInput(device: d) else { kkeut("카메라를 켜지 못했습니다."); return }
        let s = AVCaptureSession()
        s.sessionPreset = .hd1280x720
        s.automaticallyConfiguresApplicationAudioSession = false   // 앱 소리(안내·받아쓰기) 자리를 건드리지 않음
        guard s.canAddInput(inp) else { kkeut("카메라를 켜지 못했습니다. 다른 앱이 카메라를 쓰고 있는지 살펴 주십시오."); return }
        s.addInput(inp)
        let out = AVCaptureVideoDataOutput()
        out.alwaysDiscardsLateVideoFrames = true
        out.setSampleBufferDelegate(self, queue: q)
        guard s.canAddOutput(out) else { kkeut("카메라를 켜지 못했습니다."); return }
        s.addOutput(out)
        out.connection(with: .video)?.videoOrientation = .portrait
        if gilId != nil && soriDo && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
           let md = AVCaptureDevice.default(for: .audio), let mi = try? AVCaptureDeviceInput(device: md), s.canAddInput(mi) {
            s.addInput(mi)
            let ao = AVCaptureAudioDataOutput()
            ao.setSampleBufferDelegate(self, queue: q)
            if s.canAddOutput(ao) { s.addOutput(ao) }
        }
        ses = s
        hubo = ""; namgin = ""
        if let id = gilId, Self.yeongsangSseunda { yeongsangJunbi(id, soriDo: soriDo) }
        q.async { s.startRunning() }
        kyeojim = true
        Girok.shared.namgi("jb_munbeonho_sijak", ["yeongsang": gilId != nil])
        kkeut(nil)
    }

    private func yeongsangJunbi(_ id: String, soriDo: Bool) {
        do {
            let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("jb_yeongsang", isDirectory: true)
            try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
            var k = 1; var f = d.appendingPathComponent("\(id)_\(k).mp4")
            while FileManager.default.fileExists(atPath: f.path) { k += 1; f = d.appendingPathComponent("\(id)_\(k).mp4") }
            let w = try AVAssetWriter(outputURL: f, fileType: .mp4)
            let vs: [String: Any] = [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 480, AVVideoHeightKey: 854,
                                     AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 1_500_000]]
            let vi = AVAssetWriterInput(mediaType: .video, outputSettings: vs); vi.expectsMediaDataInRealTime = true
            if w.canAdd(vi) { w.add(vi) }
            var ai: AVAssetWriterInput?
            if soriDo {
                let a = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVNumberOfChannelsKey: 1, AVSampleRateKey: 44100, AVEncoderBitRateKey: 64000])
                a.expectsMediaDataInRealTime = true
                if w.canAdd(a) { w.add(a); ai = a }
            }
            writer = w; vIn = vi; aIn = ai; sijakdoem = false; yeongsangPail = f; yeongsangId = id
            Girok.shared.namgi("jb_yeongsang_sijak", ["sori": soriDo])
        } catch { Girok.shared.namgi("jb_yeongsang_mot", ["e": String(error.localizedDescription.prefix(80))]) }
    }

    func kkeugi() {
        let s = ses
        ses = nil
        q.async {
            s?.stopRunning()
            if let w = self.writer, self.sijakdoem {
                self.vIn?.markAsFinished(); self.aIn?.markAsFinished()
                let f = self.yeongsangPail, id = self.yeongsangId
                w.finishWriting {
                    Girok.shared.namgi("jb_yeongsang_kkeut", ["ok": w.status == .completed])
                    if w.status == .completed, let f = f { DispatchQueue.main.async { JabongYeongsang.shared.daegiNeoki(f, id) } }
                }
            }
            self.writer = nil; self.vIn = nil; self.aIn = nil; self.sijakdoem = false
        }
        DispatchQueue.main.async { self.kyeojim = false; UIApplication.shared.isIdleTimerDisabled = false }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        // 동영상 담기(카메라 줄에서 바로)
        if let w = writer {
            let pt = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            if !sijakdoem, output is AVCaptureVideoDataOutput { if w.startWriting() { w.startSession(atSourceTime: pt); sijakdoem = true } }
            if sijakdoem {
                if output is AVCaptureVideoDataOutput, let v = vIn, v.isReadyForMoreMediaData { v.append(sampleBuffer) }
                else if output is AVCaptureAudioDataOutput, let a = aIn, a.isReadyForMoreMediaData { a.append(sampleBuffer) }
            }
        }
        guard output is AVCaptureVideoDataOutput else { return }
        let now = Date()
        guard !bunseokJung, now.timeIntervalSince(maTtae) >= 0.3, let px = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        bunseokJung = true; maTtae = now
        let pb = px
        oq.async { self.bunseok(pb, now); self.bunseokJung = false }
    }

    private func bunseok(_ px: CVPixelBuffer, _ now: Date) {
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages = ["ko-KR", "en-US"]
        r.usesLanguageCorrection = false
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: .up, options: [:])   // 줄을 세로(portrait)로 맞춰 둠
        try? h.perform([r])
        var chajeun: String?
        var bakseu: CGRect?
        bonJang += 1
        if now.timeIntervalSince(bonTtae) > 60 {
            if bonTtae != Date.distantPast { Girok.shared.namgi("jb_munbeonho_salpim", ["jang": bonJang]) }
            bonJang = 0; bonTtae = now
        }
        var sut: [String] = []
        var bang = ""
        for x in r.results ?? [] {
            guard let c = x.topCandidates(1).first else { continue }
            let t = c.string
            if bang.isEmpty && t.contains("방면") { bang = String(t.trimmingCharacters(in: .whitespaces).prefix(30)) }
            let ns = t as NSString
            let rg = NSRange(location: 0, length: ns.length)
            if chajeun == nil, let m = Self.kkol.firstMatch(in: t, range: rg) ?? Self.kkol2.firstMatch(in: t, range: rg) {
                chajeun = ns.substring(with: m.range(at: 1)) + "-" + ns.substring(with: m.range(at: 2)); bakseu = x.boundingBox
            }
            if t.rangeOfCharacter(from: .decimalDigits) != nil, sut.count < 4 { sut.append(t) }
        }
        if chajeun == nil, !sut.isEmpty, now.timeIntervalSince(geulTtae) > 10 {
            geulTtae = now
            Girok.shared.namgi("jb_munbeonho_bom", ["geul": String(sut.joined(separator: " | ").prefix(120))])
        }
        guard let b = chajeun else { return }
        if b != hubo || now.timeIntervalSince(huboTtae) > 3 { hubo = b; huboTtae = now; return }   // 두 번째에 확정
        if b == namgin && now.timeIntervalSince(namginTtae) < 20 { return }   // 같은 문은 20초 안에 다시 남기지 않음
        namgin = b; namginTtae = now
        let sajin = bakseu.flatMap { pyojiSajin(px, $0) }
        DispatchQueue.main.async { self.badeum?(b, sajin, bang) }
    }

    /// 표지 둘레만 잘라 작은 JPEG(가로 480 안쪽) — 사람 얼굴이 크게 담기지 않게
    private func pyojiSajin(_ px: CVPixelBuffer, _ nb: CGRect) -> String? {
        let im = CIImage(cvPixelBuffer: px)
        let W = im.extent.width, H = im.extent.height
        let r = CGRect(x: nb.minX * W, y: nb.minY * H, width: nb.width * W, height: nb.height * H)
        let k = r.insetBy(dx: -r.width * 2, dy: -r.height * 3).intersection(im.extent)
        guard k.width > 8, k.height > 8 else { return nil }
        var c = im.cropped(to: k)
        if k.width > 480 { let sc = 480 / k.width; c = c.transformed(by: CGAffineTransform(scaleX: sc, y: sc)) }
        guard let cg = ci.createCGImage(c, from: c.extent), let d = UIImage(cgImage: cg).jpegData(compressionQuality: 0.7) else { return nil }
        return d.base64EncodedString()
    }
}

/// 다음 판 — 카메라가 비추는 장면(화면낭독기에는 「카메라가 비추는 장면」)
struct JabongKameraJangmyeon: UIViewRepresentable {
    let ses: AVCaptureSession
    final class Bon: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var pl: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
    func makeUIView(context: Context) -> Bon {
        let v = Bon()
        v.pl.session = ses; v.pl.videoGravity = .resizeAspectFill
        v.isAccessibilityElement = true; v.accessibilityLabel = "카메라가 비추는 장면"
        return v
    }
    func updateUIView(_ v: Bon, context: Context) { if v.pl.session !== ses { v.pl.session = ses } }
}
