// 앞 거리 재기(카메라 눈) — 길눈 2.515.0 빌드 8 (대클, 이사장님 승인 2026-12-24 1시 29분 「그래」·1시 35분 「일단 그래야겠네」)
// 사람의 두 눈처럼 폰 뒤쪽 렌즈 두 개(넓은 렌즈·초광각 렌즈)가 같은 장면을 조금 다른 자리에서 보는 차이로, 정면 가운데 가장 가까운 것까지의 거리를 잽니다.
// 라이다가 있는 프로 아이폰은 라이다로 잽니다(더 정확). 거리를 설정의 보폭으로 바꿔 「앞 세 걸음」처럼 말하고, 가까울수록 확신음이 빨라집니다.
// 사람이 보이면 「앞 세 걸음에 사람」. 두 렌즈가 잘 못 재는 곳(어두운 곳·무늬 없는 벽)에서는 짐작하지 않고 「지금은 거리를 잴 수 없습니다」.
// 정확도를 실제로 재기 위해 잰 거리·믿을 만한 칸의 비율·폰이 밝힌 정확도 갈래를 기록에 남깁니다(사진과 깊이 자료는 담지도 보내지도 않음).
// 흰지팡이를 대신하지 않고 거드는 기능입니다.
// 특허 참고: 10-2291296(듀얼 카메라 시차 보행 보조)은 서버 학습·배터리 발열·발향까지 한 청구항에 묶여 있고 2025-08-13 연차료 미납으로 소멸로 나옴 — 여기는 폰 안 셈만 씀.
import SwiftUI
import AVFoundation
import Vision
import UIKit

final class ApGeori: NSObject, ObservableObject, AVCaptureDepthDataOutputDelegate, AVCaptureVideoDataOutputSampleBufferDelegate {
    static let shared = ApGeori()

    @Published private(set) var kyeojim = false
    @Published private(set) var sangtae = ""
    /// 어떤 눈으로 재는가 — 라이다, 두 렌즈
    @Published private(set) var nunIreum = ""

    // 카메라 준비물은 앞 거리 재기를 실제로 켤 때 jul 에서 처음 만듦 — 앱이 켜질 때나 다른 카메라 눈이 이것을 끌 때 카메라를 건드리지 않게
    private lazy var session = AVCaptureSession()
    private let jul = DispatchQueue(label: "gilnun.apgeori")
    private lazy var depthOut = AVCaptureDepthDataOutput()
    private lazy var videoOut = AVCaptureVideoDataOutput()
    private var junbiDoem = false
    // 아래는 jul 에서만
    private var boT = Date.distantPast
    private var saramBoT = Date.distantPast
    private var choegeun: [Double] = []      // 지난 세 번의 거리(가운데 값을 씀)
    private var saramGaunde = false
    private var jeonghwakMal = ""
    // 아래는 메인에서만
    private var malGeoreum = -1
    private var malT = Date.distantPast
    private var motJaemT = Date.distantPast
    private var motJaemJung = false
    private var saeT = Date()
    private var sigye: Timer?
    private var ttak: Timer?
    private var ttakGan: Double = 0
    private var girokT = Date.distantPast

    /// 거리를 잴 수 있는 폰인가(라이다 또는 뒤쪽 렌즈 둘)
    static var ganeung: Bool { nunChatgi() != nil }

    private static func nunChatgi() -> AVCaptureDevice? {
        var jong: [AVCaptureDevice.DeviceType] = []
        if #available(iOS 15.4, *) { jong.append(.builtInLiDARDepthCamera) }
        jong += [.builtInDualWideCamera, .builtInDualCamera, .builtInTripleCamera]
        let ds = AVCaptureDevice.DiscoverySession(deviceTypes: jong, mediaType: .video, position: .back)
        for t in jong { if let d = ds.devices.first(where: { $0.deviceType == t }), d.formats.contains(where: { !$0.supportedDepthDataFormats.isEmpty }) { return d } }
        return nil
    }

    // MARK: 켜기·끄기

    func kyeogi() {
        KameraNunIl.hollo()
        guard !kyeojim else { return }
        guard GineungPan.shared.doena("apgeori") else { return }
        if GinGeup.shared.kameraSseuneunJung { SoriEngine.shared.kkokMal("보아드림 통화 중에는 카메라 눈을 쓸 수 없습니다."); return }
        guard ApGeori.ganeung else {
            SoriEngine.shared.kkokMal("이 폰에는 뒤쪽 렌즈가 하나뿐이라 두 렌즈로 앞 거리를 잴 수 없습니다. 뒤쪽 렌즈가 둘 이상인 아이폰에서 됩니다.")
            Girok.shared.namgi("apgeori", ["motham": "lenjeu"])
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: sijak()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { if ok { self.sijak() } else { SoriEngine.shared.kkokMal("카메라를 쓸 수 없어 앞 거리 재기를 켜지 못했습니다.") } }
            }
        default:
            SeoljeongDanyeo.shared.kameraMakhim("dul.apgeori")
        }
    }

    private func sijak() {
        KameraNunIl.jariBiugi("apgeori")   // 카메라는 한 곳만
        kyeojim = true
        sangtae = "카메라를 여는 중입니다."
        jul.async {
            let ok = self.junbi()
            if ok { self.session.startRunning() }
            DispatchQueue.main.async {
                guard self.kyeojim else { if ok { self.jul.async { self.session.stopRunning() } }; return }
                guard ok else {
                    self.kyeojim = false; self.sangtae = ""
                    SoriEngine.shared.kkokMal("카메라를 열지 못해 앞 거리 재기를 켜지 못했습니다.")
                    return
                }
                self.malGeoreum = -1; self.malT = .distantPast; self.motJaemJung = false; self.saeT = Date()
                self.sangtae = "앞을 재는 중입니다."
                UIApplication.shared.isIdleTimerDisabled = true
                SoriEngine.shared.mal("앞 거리 재기를 시작합니다. \(self.nunIreum)로 잽니다. 폰을 가슴 앞에 세워 들고 가실 쪽을 향해 주십시오. 가까울수록 소리가 빨라집니다.")
                Girok.shared.namgi("apgeori", ["kyeogi": true, "nun": self.nunIreum])
                self.sigye?.invalidate()
                self.sigye = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.salpigi() }
            }
        }
    }

    /// jul 에서 — 장치와 깊이 형식을 고름
    private func junbi() -> Bool {
        if junbiDoem { return true }
        guard let d = ApGeori.nunChatgi() else { return false }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .inputPriority
        guard let inp = try? AVCaptureDeviceInput(device: d), session.canAddInput(inp) else { return false }
        session.addInput(inp)
        videoOut.alwaysDiscardsLateVideoFrames = true
        videoOut.setSampleBufferDelegate(self, queue: jul)
        guard session.canAddOutput(videoOut) else { return false }
        session.addOutput(videoOut)
        guard session.canAddOutput(depthOut) else { return false }
        session.addOutput(depthOut)
        depthOut.isFilteringEnabled = false   // 빈 곳을 채워 넣지 않음 — 짐작하지 않기
        depthOut.alwaysDiscardsLateDepthData = true
        depthOut.setDelegate(self, callbackQueue: jul)
        // 깊이를 주는 형식 가운데 가로 640~1280 사이, 깊이가 가장 촘촘한 것
        let hubo = d.formats.filter { f in
            let w = CMVideoFormatDescriptionGetDimensions(f.formatDescription).width
            return !f.supportedDepthDataFormats.isEmpty && w >= 640 && w <= 1920
        }
        func pok(_ f: AVCaptureDevice.Format) -> Int32 { CMVideoFormatDescriptionGetDimensions(f.formatDescription).width }
        guard let f = hubo.min(by: { pok($0) < pok($1) }) ?? d.formats.first(where: { !$0.supportedDepthDataFormats.isEmpty }) else { return false }
        let gf = f.supportedDepthDataFormats.filter { CMFormatDescriptionGetMediaSubType($0.formatDescription) == kCVPixelFormatType_DepthFloat32 }
        let gf2 = gf.isEmpty ? f.supportedDepthDataFormats.filter { CMFormatDescriptionGetMediaSubType($0.formatDescription) == kCVPixelFormatType_DisparityFloat32 } : gf
        guard let df = gf2.max(by: { CMVideoFormatDescriptionGetDimensions($0.formatDescription).width < CMVideoFormatDescriptionGetDimensions($1.formatDescription).width }) else { return false }
        do {
            try d.lockForConfiguration()
            d.activeFormat = f
            d.activeDepthDataFormat = df
            d.unlockForConfiguration()
        } catch { return false }
        var ireum = "두 렌즈"
        if #available(iOS 15.4, *), d.deviceType == .builtInLiDARDepthCamera { ireum = "라이다" }
        DispatchQueue.main.async { self.nunIreum = ireum }
        junbiDoem = true
        return true
    }

    func kkeugi(malHagi: Bool = true) {
        sigye?.invalidate(); sigye = nil
        ttakMeomchum()
        guard kyeojim else { return }
        kyeojim = false
        sangtae = ""
        jul.async { self.session.stopRunning(); self.choegeun = [] }
        UIApplication.shared.isIdleTimerDisabled = false
        Girok.shared.namgi("apgeori", ["kkeugi": true, "cho": Int(Date().timeIntervalSince(saeT))])
        if malHagi { SoriEngine.shared.mal("앞 거리 재기를 멈췄습니다.", .jeongbo) }
    }

    func jigeumMal() {
        SoriEngine.shared.kkokMal(kyeojim ? (sangtae.isEmpty ? "앞을 재는 중입니다." : sangtae) : "앞 거리 재기가 꺼져 있습니다.")
    }

    /// 20분 동안 쓰시면 끔(배터리)
    private func salpigi() {
        guard kyeojim else { return }
        if Date().timeIntervalSince(saeT) > 1200 {
            kkeugi(malHagi: false)
            SoriEngine.shared.mal("20분이 지나 앞 거리 재기를 껐습니다. 다시 쓰시려면 다시 켜 주십시오.")
        }
    }

    // MARK: 영상 — 사람이 가운데 있는지만(1초에 두 번)

    func captureOutput(_ output: AVCaptureOutput, didOutput sb: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = Date()
        guard now.timeIntervalSince(saramBoT) >= 0.5, let pb = CMSampleBufferGetImageBuffer(sb) else { return }
        saramBoT = now
        let r = VNDetectHumanRectanglesRequest()
        try? VNImageRequestHandler(cvPixelBuffer: pb, orientation: .right, options: [:]).perform([r])
        saramGaunde = (r.results ?? []).contains { o in
            let b = o.boundingBox
            return o.confidence > 0.6 && b.midX > 0.3 && b.midX < 0.7 && b.height > 0.2
        }
    }

    // MARK: 깊이 — 0.2초에 한 번

    func depthDataOutput(_ output: AVCaptureDepthDataOutput, didOutput depthData: AVDepthData, timestamp: CMTime, connection: AVCaptureConnection) {
        let now = Date()
        guard now.timeIntervalSince(boT) >= 0.2 else { return }
        boT = now
        let dd = depthData.depthDataType == kCVPixelFormatType_DepthFloat32 ? depthData : depthData.converting(toDepthDataType: kCVPixelFormatType_DepthFloat32)
        let jh = dd.depthDataAccuracy == .absolute ? "absolute" : "relative"
        let (m, biyul) = ApGeori.gaundeGakkaum(dd.depthDataMap)
        var georiM: Double? = nil
        if let m = m, biyul >= 0.25 {
            choegeun.append(m); if choegeun.count > 3 { choegeun.removeFirst() }
            georiM = choegeun.sorted()[choegeun.count / 2]
        } else { choegeun = [] }
        let saram = saramGaunde
        let ss = jh
        DispatchQueue.main.async { self.allida(georiM, biyul, saram, ss) }
    }

    /// 정면 가운데(가로·세로 가운데 3분의 1) 칸에서 믿을 만한 깊이의 아래 10번째 백분위 값(가장 가까운 것, 튀는 점 하나는 버림)과 믿을 만한 칸의 비율
    static func gaundeGakkaum(_ pb: CVPixelBuffer) -> (Double?, Double) {
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
        let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb)
        guard let base = CVPixelBufferGetBaseAddress(pb), w > 3, h > 3 else { return (nil, 0) }
        let rb = CVPixelBufferGetBytesPerRow(pb)
        var v: [Float] = []
        var modu = 0
        for y in stride(from: h / 3, to: h * 2 / 3, by: 2) {
            let jul = base.advanced(by: y * rb).assumingMemoryBound(to: Float32.self)
            for x in stride(from: w / 3, to: w * 2 / 3, by: 2) {
                modu += 1
                let z = jul[x]
                if z.isFinite && z > 0.15 && z < 8 { v.append(z) }
            }
        }
        guard modu > 0 else { return (nil, 0) }
        let biyul = Double(v.count) / Double(modu)
        guard v.count >= 20 else { return (nil, biyul) }
        v.sort()
        return (Double(v[v.count / 10]), biyul)
    }

    // MARK: 알리기(메인)

    private func allida(_ georiM: Double?, _ biyul: Double, _ saram: Bool, _ jeonghwak: String) {
        guard kyeojim else { return }
        let now = Date()
        let bopok = max(0.4, min(1.0, Seoljeong.shared.bopok))
        if now.timeIntervalSince(girokT) >= 2 {   // 정확도 확인용 — 2초에 한 번
            girokT = now
            Girok.shared.namgi("apgeori_jaem", ["m": georiM.map { (($0 * 100).rounded()) / 100 } ?? -1, "biyul": Int(biyul * 100), "jh": jeonghwak, "saram": saram, "nun": nunIreum])
        }
        guard let m = georiM else {
            ttakMeomchum()
            sangtae = "지금은 거리를 잴 수 없습니다."
            // 3초 넘게 잴 수 없으면 한 번만 알림
            if !motJaemJung { motJaemJung = true; motJaemT = now }
            else if now.timeIntervalSince(motJaemT) > 3 && malGeoreum != -2 {
                malGeoreum = -2
                SoriEngine.shared.mal("지금은 거리를 잴 수 없습니다. 너무 어둡거나 무늬 없는 벽처럼 두 렌즈가 맞추기 어려운 곳일 수 있습니다.", .jeongbo)
            }
            return
        }
        motJaemJung = false
        ttakMatchum(m)
        let georeum = max(1, Int((m / bopok).rounded()))
        let geot = saram ? "사람" : ""
        let mal: String
        if m > 4.0 { mal = "앞 4미터 안에는 막힌 것이 없습니다" }
        else { mal = "앞 \(JeomBarojapgi.georeumMal(georeum))" + (geot.isEmpty ? "" : "에 \(geot)") }
        sangtae = mal + ". 약 \(String(format: "%.1f", m))미터."
        let pyo = m > 4.0 ? 99 : georeum
        // 걸음 수가 바뀌었을 때만, 1.5초에 한 번까지 — 쉬지 않고 떠들지 않음
        guard pyo != malGeoreum, now.timeIntervalSince(malT) >= 1.5 else { return }
        malGeoreum = pyo; malT = now
        SoriEngine.shared.mal(mal + ".", m < 1.0 ? .gyeonggo : .annae)
    }

    /// 가까워질수록 빨라지는 확신음 — 1미터 안 0.3초, 2미터 안 0.6초, 3미터 안 1초, 그 밖엔 울리지 않음
    private func ttakMatchum(_ d: Double) {
        let gan: Double = d < 1 ? 0.3 : (d < 2 ? 0.6 : (d < 3 ? 1.0 : 0))
        guard gan != ttakGan else { return }
        ttakGan = gan
        ttak?.invalidate(); ttak = nil
        guard gan > 0 else { return }
        ttak = Timer.scheduledTimer(withTimeInterval: gan, repeats: true) { _ in SoriEngine.shared.sori(.hwaksin) }
    }

    private func ttakMeomchum() { ttak?.invalidate(); ttak = nil; ttakGan = 0 }
}

// MARK: 화면 — 카메라 눈 안

struct ApGeoriView: View {
    @ObservedObject private var g = ApGeori.shared
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button(g.kyeojim ? "멈추기 — 앞 거리를 재는 중" : "다시 재기 — 카메라를 켜고 앞 거리 재기") {
                    if g.kyeojim { g.kkeugi() } else { g.kyeogi() }
                }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused($chojeom)
                Button("지금 거리 듣기") { g.jigeumMal() }
                    .buttonStyle(KeunDanchu())
                DisclosureGroup("알아 두실 것 펼치기") {
                    Text("화면을 여시면 바로 시작합니다. 사람의 두 눈처럼 폰 뒤쪽 렌즈 두 개가 같은 곳을 조금 다른 자리에서 보는 차이로, 폰이 향한 정면 가운데에서 가장 가까운 것까지의 거리를 잽니다. 라이다가 있는 프로 아이폰은 라이다로 잽니다. 거리는 설정의 보폭으로 바꿔 앞 세 걸음처럼 말씀드리고, 사람이 보이면 앞 세 걸음에 사람이라고 말씀드립니다. 3미터 안에 들어오면 확신음이 울리고, 가까울수록 빨라집니다. 1미터 안이면 경고로 말씀드립니다. 걸음 수가 바뀔 때만 말씀드립니다. 4미터 밖은 막힌 것이 없다고만 말씀드립니다. 너무 어둡거나 무늬 없는 벽처럼 두 렌즈가 맞추기 어려운 곳에서는 짐작하지 않고 지금은 거리를 잴 수 없습니다라고 말씀드립니다. 폰은 두 렌즈 사이가 좁아 가까운 거리는 잘 맞고 멀수록 덜 맞습니다. 흰지팡이를 대신하는 기능이 아니라 거드는 기능입니다. 말로 하기에서 앞에 얼마나 남았어, 앞 거리 재 줘라고 하셔도 열립니다. 20분이 지나면 배터리를 아끼려고 저절로 끕니다. 폰 안에서만 재며 사진과 거리 자료는 담지도 보내지도 않습니다. 잰 거리 숫자만 정확도를 확인하려고 기록에 남깁니다.")
                        .font(.body)
                }
                .font(.title3)
            }
            .padding()
        }
        .sokHwamyeon("앞 거리 재기")
        .onAppear {
            g.kyeogi()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { chojeom = true }
        }
        .onDisappear { g.kkeugi(malHagi: false) }
    }
}
