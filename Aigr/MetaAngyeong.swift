// AI 안경 시험 0.4.0 (261212-AG7 새방클) — 메타 안경(레이밴 메타) 카메라를 AI 안경의 눈으로
// 이사장님 말씀(2026-12-12 22:20) 「그건 새방클이 만들고 있는 AI 안경 쪽에서 테스트를 하는 게 어떠니」, 22:47 「그래」.
// 메타 Wearables Device Access Toolkit(MWDAT) 1.1.1 을 씀. 안경 카메라 장면을 폰 카메라 장면과 똑같이
// Kamera 로 넘겨, 보는 대로 읽기·글자 바로 읽기·사람 알림·카메라 눈(가리키기·바코드·알약 등)이 그대로 안경으로 됨.
// 협회에 안경이 없으므로 「모의 안경」(메타 Mock Device Kit — 폰 뒤 카메라를 안경 카메라처럼)으로 먼저 시험함.
// 문 찾기·발 앞 계단·턱 알림은 폰 깊이 센서(ARKit)를 쓰므로 안경 중에도 폰으로 함.

import Foundation
import UIKit
import CoreMedia
import CoreImage
import MWDATCore
import MWDATCamera
import MWDATInputs
import MWDATMockDevice

@MainActor
final class MetaAngyeong {
    static let shared = MetaAngyeong()

    /// 안경 카메라로 보는 중
    private(set) var boneunJung = false
    /// 모의 안경으로 시험 중
    private(set) var mouiJung = false
    /// 화면·말로 알릴 곳(Sangtae 가 붙임)
    var bakkwim: (@MainActor (String) -> Void)?
    /// 안경 찍기 단추를 눌렀을 때(Sangtae 가 「찍고 해설 받기」를 붙임)
    var jjikgiDanchu: (@MainActor () -> Void)?
    private var inputsTask: Task<Void, Never>?
    private var sajinGidarim: ((Data?) -> Void)?

    private var gusong = false
    private var session: DeviceSession?
    private var camera: MWDATCamera.Camera?
    private let sessionTok = ListenerTokenBag()
    private let streamTok = ListenerTokenBag()
    private var mouiAngyeong: MockGlasses?
    private var kkeuneunJung = false
    private var cheotJangmyeon = false
    private let ciCtx = CIContext()

    // MARK: 준비 — 앱이 켜질 때 한 번

    func junbi() {
        guard !gusong else { return }
        do {
            try Wearables.configure()
            gusong = true
        } catch {
            Girok.shared.namgi("meta", ["junbi_oryu": "\(error)"])
        }
    }

    /// 메타 AI 앱이 등록·허락을 마치고 우리 앱을 다시 부를 때(aigr://)
    func urlBatgi(_ u: URL) {
        guard let c = URLComponents(url: u, resolvingAgainstBaseURL: false),
              c.queryItems?.contains(where: { $0.name == "metaWearablesAction" }) == true else { return }
        Task {
            do {
                _ = try await Wearables.shared.handleUrl(u)
                self.allim("메타 AI 앱에서 돌아왔습니다. 「메타 안경 연결」을 한 번 더 눌러 주십시오.")
            } catch {
                self.allim("메타 AI 앱에서 돌아왔지만 연결을 마치지 못했습니다. 다시 눌러 주십시오.")
                Girok.shared.namgi("meta", ["url_oryu": "\(error)"])
            }
        }
    }

    // MARK: 켜기·끄기

    /// moui 참: 모의 안경(폰 뒤 카메라를 안경 카메라처럼) / 거짓: 진짜 메타 안경
    func kyeogi(moui: Bool) {
        if boneunJung || session != nil { allim("이미 안경 카메라로 보고 있습니다."); return }
        junbi()
        guard gusong else { allim("메타 안경 도구를 준비하지 못했습니다. 앱을 껐다 켜 주십시오."); return }
        mouiJung = moui
        Girok.shared.namgi("meta", ["kyeogi": true, "moui": moui])
        if moui {
            // 폰 카메라를 모의 안경이 써야 하므로 앱의 폰 카메라는 내려놓음
            Kamera.shared.kkeugi()
            let kit = MockDeviceKit.shared
            if !kit.isEnabled { kit.enable() }   // 등록·허락을 마친 상태로 시작
            if mouiAngyeong == nil {
                do { mouiAngyeong = try kit.pairGlasses(model: .rayBanMeta) }
                catch { allim("모의 안경을 만들지 못했습니다."); Girok.shared.namgi("meta", ["moui_oryu": "\(error)"]); return }
            }
            guard let g = mouiAngyeong else { return }
            g.powerOn(); g.unfold(); g.don()
            g.services.camera.setCameraFeed(cameraFacing: .back)
            allim("모의 안경을 켰습니다. 폰 뒤 카메라를 안경 카메라처럼 씁니다.")
            Kamera.shared.angyeongJung = true   // 이제부터 폰 카메라를 다시 켜지 않음
            sessionSijak()
            return
        }
        // 진짜 안경 — 메타 AI 앱에 우리 앱 등록이 먼저
        switch Wearables.shared.registrationState {
        case .registered:
            Kamera.shared.kkeugi()
            Kamera.shared.angyeongJung = true
            sessionSijak()
        case .registering:
            allim("메타 AI 앱에서 등록하는 중입니다. 마치고 돌아오시면 다시 눌러 주십시오.")
        default:
            allim("메타 AI 앱으로 넘어가 이 앱을 안경에 등록합니다. 허락을 누르고 돌아와 주십시오.")
            Task {
                do { try await Wearables.shared.startRegistration() }
                catch {
                    self.allim("메타 AI 앱을 열지 못했습니다. 메타 AI 앱이 깔려 있는지, 안경이 짝지어져 있는지 확인해 주십시오.")
                    Girok.shared.namgi("meta", ["deungrok_oryu": "\(error)"])
                }
            }
        }
    }

    func kkeugi(malHagi: Bool = true) {
        kkeuneunJung = true
        inputsTask?.cancel(); inputsTask = nil
        Kamera.shared.angyeongSajin = nil
        if let g = sajinGidarim { sajinGidarim = nil; g(nil) }
        streamTok.clear()
        camera?.stop(); camera = nil
        session?.stop()
        sessionTok.clear(); session = nil
        let watdeon = boneunJung
        boneunJung = false
        Kamera.shared.angyeongJung = false
        if mouiJung, let g = mouiAngyeong { g.doff(); g.fold(); g.powerOff() }
        mouiJung = false
        kkeuneunJung = false
        Girok.shared.namgi("meta", ["kkeugi": true])
        if watdeon { MetaAngyeong.maikBakkugi() }
        if malHagi && watdeon { allim("안경 카메라를 끄고 폰 카메라로 돌아왔습니다.") }
        bakkwim?("")
    }

    // MARK: 안경과 이어진 자리(DeviceSession) → 카메라

    private func sessionSijak() {
        let s: DeviceSession
        do {
            s = try Wearables.shared.createSession(deviceSelector: AutoDeviceSelector(wearables: Wearables.shared))
        } catch {
            allim("안경을 찾지 못했습니다. 안경을 켜서 쓰고, 다리를 펴 주십시오.")
            Girok.shared.namgi("meta", ["session_oryu": "\(error)"])
            return
        }
        session = s
        s.statePublisher.listen { [weak self] st in
            Task { @MainActor in self?.sessionBakkwim(st) }
        }.store(in: sessionTok)
        s.errorPublisher.listen { [weak self] e in
            Task { @MainActor in
                self?.allim("안경과 이어지지 않았습니다. 안경을 켜서 쓰고 다시 눌러 주십시오.")
                Girok.shared.namgi("meta", ["session_e": "\(e)"])
            }
        }.store(in: sessionTok)
        allim("안경과 잇는 중입니다.")
        do { try s.start() }
        catch { allim("안경과 잇지 못했습니다."); Girok.shared.namgi("meta", ["start_oryu": "\(error)"]); kkeugi(malHagi: false); return }
        // 20초 안에 이어지지 않으면 거둠
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            guard let self = self, self.session === s, self.camera == nil else { return }
            self.allim("20초 동안 안경과 이어지지 않아 그만둡니다. 안경이 켜져 있는지 확인해 주십시오.")
            self.kkeugi(malHagi: false)
        }
    }

    private func sessionBakkwim(_ st: DeviceSessionState) {
        guard !kkeuneunJung else { return }
        if st == .started && camera == nil {
            Task { await self.kameraSijak() }
        } else if st == .stopped && boneunJung {
            allim("안경과 끊어졌습니다. 폰 카메라로 돌아옵니다.")
            kkeugi(malHagi: false)
        }
    }

    private func kameraSijak() async {
        guard let s = session else { return }
        do {
            if try await Wearables.shared.checkPermissionStatus(.camera) != .granted {
                allim("안경 카메라 허락을 받으러 메타 AI 앱으로 넘어갑니다. 허락을 누르고 돌아와 주십시오.")
                guard try await Wearables.shared.requestPermission(.camera) == .granted else {
                    allim("안경 카메라 허락을 받지 못했습니다. 메타 AI 앱 설정에서 이 앱의 카메라를 허락해 주십시오.")
                    return
                }
            }
        } catch {
            allim("안경 카메라 허락을 확인하지 못했습니다.")
            Girok.shared.namgi("meta", ["heorak_oryu": "\(error)"])
            return
        }
        // 글자를 읽어야 하므로 가장 큰 화면(720×1280), 15장/초면 충분(전지·열 아낌)
        let cfg = StreamConfiguration(videoCodec: .raw, resolution: .high, frameRate: 15)
        let cam: MWDATCamera.Camera
        do {
            guard let c = try s.addCamera(config: cfg) else { allim("안경 카메라를 열지 못했습니다."); return }
            cam = c
        } catch {
            allim("안경 카메라를 열지 못했습니다.")
            Girok.shared.namgi("meta", ["camera_oryu": "\(error)"])
            return
        }
        camera = cam
        cheotJangmyeon = false
        let st = cam.stream
        st.statePublisher.listen { [weak self] v in
            Task { @MainActor in self?.streamBakkwim(v) }
        }.store(in: streamTok)
        st.errorPublisher.listen { [weak self] e in
            Task { @MainActor in self?.streamOryu(e) }
        }.store(in: streamTok)
        let ci = ciCtx
        st.videoFramePublisher.listen { [weak self] frame in
            if let pb = CMSampleBufferGetImageBuffer(frame.sampleBuffer) {
                Kamera.shared.angyeongJangmyeon(pb)
            } else if let im = frame.makeUIImage(), let pb = MetaAngyeong.pbMandeulgi(im, ci) {
                Kamera.shared.angyeongJangmyeon(pb)
            } else { return }
            Task { @MainActor in self?.cheotJangmyeonBatgi() }
        }.store(in: streamTok)
        // 0.4.0 찍고 해설 받기 때 안경이 찍는 선명한 사진
        st.photoDataPublisher.listen { [weak self] pd in
            let d = pd.data
            Task { @MainActor in self?.sajinBatgi(d) }
        }.store(in: streamTok)
        Kamera.shared.angyeongSajin = { [weak self] f in
            Task { @MainActor in self?.sajinCheong(f) }
        }
        st.start()
        inputsSijak(s)
    }

    // MARK: 안경 사진 한 장(영상은 그대로 흐름)

    private func sajinCheong(_ f: @escaping (Data?) -> Void) {
        guard let st = camera?.stream, !mouiJung else { f(nil); return }   // 모의 안경은 영상 장면으로
        if sajinGidarim != nil { f(nil); return }   // 앞 사진을 기다리는 중
        sajinGidarim = f
        st.capturePhoto(format: .jpeg)
        // 4초 안에 안 오면 영상 장면으로
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard let self = self, let g = self.sajinGidarim else { return }
            self.sajinGidarim = nil
            Girok.shared.namgi("meta", ["sajin": "sigan_neomeum"])
            g(nil)
        }
    }

    private func sajinBatgi(_ d: Data) {
        guard let g = sajinGidarim else { return }
        sajinGidarim = nil
        g(d)
    }

    // MARK: 안경 단추(찍기 단추를 누르면 찍고 해설 받기) — 메타 「Inputs」(시험 기능, 개발자 센터에서 켜야 함)

    private func inputsSijak(_ s: DeviceSession) {
        do {
            guard let inp = try s.addInputs(configuration: InputsConfiguration(consumeBack: false)) else { return }
            let ev = inp.events
            inputsTask?.cancel()
            inputsTask = Task { @MainActor [weak self] in
                for await e in ev {
                    if case .capture = e {
                        Girok.shared.namgi("meta", ["danchu": "capture"])
                        self?.jjikgiDanchu?()
                    }
                }
            }
        } catch {
            // 개발자 센터에서 Inputs 가 켜지지 않았으면 여기로 옴 — 안경 카메라는 그대로 씀
            Girok.shared.namgi("meta", ["inputs_oryu": "\(error)"])
        }
    }

    private func cheotJangmyeonBatgi() {
        guard !cheotJangmyeon else { return }
        cheotJangmyeon = true
        boneunJung = true
        Girok.shared.namgi("meta", ["cheot_jangmyeon": true, "moui": mouiJung])
        MetaAngyeong.maikBakkugi()
        allim((mouiJung ? "모의 안경" : "메타 안경") + " 카메라로 봅니다. 보는 대로 읽기와 카메라 눈을 그대로 쓰시면 됩니다. 말로 찍기를 켜 두시면 「길눈아」라고 부르실 수 있습니다.")
    }

    private func streamBakkwim(_ v: StreamState) {
        guard !kkeuneunJung else { return }
        switch v {
        case .paused: allim("안경 카메라가 잠깐 멈췄습니다. 안경 옆을 한 번 누르면 다시 봅니다.")
        case .waitingForDevice: allim("안경을 기다리는 중입니다.")
        case .stopped: if boneunJung { allim("안경 카메라가 꺼졌습니다. 폰 카메라로 돌아옵니다."); kkeugi(malHagi: false) }
        default: break
        }
    }

    private func streamOryu(_ e: StreamError) {
        Girok.shared.namgi("meta", ["stream_e": "\(e)"])
        switch e {
        case .permissionDenied: allim("안경 카메라 허락이 없습니다. 메타 AI 앱에서 이 앱의 카메라를 허락해 주십시오.")
        case .deviceNotConnected: allim("안경 카메라와 이어지지 않았습니다. 안경이 켜져 있는지, 폰의 로컬 네트워크 허락이 켜져 있는지 확인해 주십시오.")
        case .hingesClosed: allim("안경 다리가 접혀 있습니다. 다리를 펴 주십시오.")
        case .thermalHot: allim("안경이 뜨거워 카메라를 쉽니다. 잠시 뒤 다시 켜 주십시오.")
        case .batteryLow: allim("안경 전지가 모자랍니다. 충전해 주십시오.")
        default: allim("안경 카메라에 문제가 생겼습니다. 다시 켜 주십시오.")
        }
    }

    // MARK: 도움

    /// 말 듣기가 켜져 있으면 다시 켜서 안경 마이크(또는 폰 마이크)로 옮김
    private static func maikBakkugi() {
        guard MalDeutgi.shared.kyeojim else { return }
        MalDeutgi.shared.kkeugi()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { _ = MalDeutgi.shared.kyeogi() }
    }

    private func allim(_ t: String) {
        bakkwim?(t)
    }

    /// 장면이 그림으로만 올 때 — 카메라 눈이 읽는 꼴(BGRA)로 바꿈
    nonisolated static func pbMandeulgi(_ im: UIImage, _ ctx: CIContext) -> CVPixelBuffer? {
        guard let cg = im.cgImage else { return nil }
        var pb: CVPixelBuffer?
        let at = [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary
        guard CVPixelBufferCreate(kCFAllocatorDefault, cg.width, cg.height, kCVPixelFormatType_32BGRA, at, &pb) == kCVReturnSuccess, let p = pb else { return nil }
        ctx.render(CIImage(cgImage: cg), to: p)
        return p
    }
}
