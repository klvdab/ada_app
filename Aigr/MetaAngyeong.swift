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
import MWDATMockDevice
import MWDATInputs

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
    /// 끊은 뒤 폰 카메라를 다시 켜지 못했을 때(Sangtae 가 「설정 열기」 단추를 보이게 함)
    var kameraMot: (@MainActor () -> Void)?
    private var inputsTask: Task<Void, Never>?
    private var sajinGidarim: ((Data?) -> Void)?

    private var gusong = false
    private var session: DeviceSession?
    private var camera: MWDATCamera.Camera?
    private let sessionTok = ListenerTokenBag()
    private let streamTok = ListenerTokenBag()
    private var mouiAngyeong: MockGlasses?
    private var kkeuneunJung = false
    /// 모의 안경을 만드는 중(1초쯤) — 그동안 단추를 또 눌러도 겹치지 않게
    private var junbiJung = false
    /// 안경 때문에 앱의 폰 카메라를 내려놓았음 — 끊을 때 다시 켬
    private var ponNaerim = false
    /// 261213 메타 AI 앱에 등록하러 보냈음(돌아오시면 저절로 연결)
    private var deungrokGidarim = false
    /// 261213 안경 카메라 허락을 받으러 메타 AI 앱에 가 있는 중(이때는 20초 시계를 멈춤)
    private var heorakJung = false
    /// 261213 화면이 잠기거나 앱이 뒤로 간 동안
    private var dwiJung = false
    /// 그동안 안경 연결이 끊겼음(돌아오시면 알림)
    private var dwiKkeunkim = false
    private var dwiMoui = false
    private var cheotJangmyeon = false
    /// 0.4.2 안경 찾기 차례 번호 — 끊으면 기다리던 찾기를 멈춤
    private var sessionBeon = 0
    /// 0.4.2 안경이 목록에 나타나기를 기다리는 중
    private var chatneunJung = false
    private let ciCtx = CIContext()

    // MARK: 준비 — 앱이 켜질 때 한 번

    func junbi() {
        guard !gusong else { return }
        do {
            try Wearables.configure()
            gusong = true
            dwiJikigi()
        } catch {
            Girok.shared.namgi("meta", ["junbi_oryu": "\(error)"])
        }
    }

    /// 메타 AI 앱이 등록·허락을 마치고 우리 앱을 다시 부를 때(aigr://)
    func urlBatgi(_ u: URL) {
        guard let c = URLComponents(url: u, resolvingAgainstBaseURL: false),
              c.queryItems?.contains(where: { $0.name == "metaWearablesAction" }) == true else { return }
        // 261213: 앱이 꺼져 있다가 메타 AI 앱의 부름으로 켜지면 화면보다 이 신호가 먼저 올 수 있으므로 준비부터
        junbi()
        guard gusong else { allim("메타 안경 도구를 준비하지 못했습니다. 앱을 껐다 켜 주십시오."); return }
        Task {
            do {
                _ = try await Wearables.shared.handleUrl(u)
                // 261213: 등록을 마치고 돌아오셨으면 단추를 다시 누르실 필요 없이 저절로 연결을 시작(메타 예제처럼)
                if self.deungrokGidarim {
                    self.deungrokGidarim = false
                    if Wearables.shared.registrationState == .registered {
                        Girok.shared.namgi("meta", ["deungrok": "kkeut"])
                        self.allim("등록을 마쳤습니다. 안경과 연결을 시작합니다.")
                        self.kyeogi(moui: false)
                    } else {
                        self.allim("메타 AI 앱에서 돌아왔지만 등록이 끝나지 않았습니다. 「메타 안경 연결」을 다시 눌러 주십시오.")
                    }
                }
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
        if chatneunJung { allim("안경을 찾는 중입니다."); return }   // 0.4.2
        junbi()
        guard gusong else { allim("메타 안경 도구를 준비하지 못했습니다. 앱을 껐다 켜 주십시오."); return }
        mouiJung = moui
        Girok.shared.namgi("meta", ["kyeogi": true, "moui": moui])
        if moui {
            if junbiJung { allim("모의 안경을 준비하는 중입니다."); return }
            // 261213: 문 찾기·발 앞 계단·턱 알림이 폰 카메라를 쓰고 있으면 먼저 끔(모의 안경도 폰 뒤 카메라를 씀)
            var ap = ""
            if KameraNun.shared.kameraHonja, let i = KameraNun.shared.il {
                KameraNun.shared.kkeugi(malHagi: false)
                ap = i.ireum + "를 끄고 "
            }
            // 폰 카메라를 모의 안경이 써야 하므로 앱의 폰 카메라는 내려놓음
            Kamera.shared.kkeugi()
            ponNaerim = true
            Kamera.shared.angyeongJung = true   // 이제부터 폰 카메라를 다시 켜지 않음
            Kamera.shared.angyeongMoui = true
            junbiJung = true
            allim(ap + "모의 안경을 준비하는 중입니다.")
            let kit = MockDeviceKit.shared
            let itdeon = mouiAngyeong
            // 261213: 모의 안경 만들기는 1초쯤 걸려 화면이 멈추므로 뒤에서 함(메타 예제와 같음)
            Task { @MainActor in
                do {
                    let g: any MockGlasses = try await Task.detached(priority: .userInitiated) { () throws -> any MockGlasses in
                        if !kit.isEnabled { kit.enable() }   // 등록·허락을 마친 상태로 시작
                        let g = try itdeon ?? kit.pairGlasses(model: .rayBanMeta)
                        g.powerOn(); g.unfold(); g.don()
                        // 화면을 대 주지 않은 모의 안경은 앱이 꺼지므로 반드시 폰 뒤 카메라를 댐(메타 예제 설명)
                        g.services.camera.setCameraFeed(cameraFacing: .back)
                        return g
                    }.value
                    self.junbiJung = false
                    self.mouiAngyeong = g
                    self.allim("모의 안경을 켰습니다. 폰 뒤 카메라를 안경 카메라처럼 씁니다.")
                    self.sessionSijak()
                } catch {
                    self.junbiJung = false
                    self.allim("모의 안경을 만들지 못했습니다.")
                    Girok.shared.namgi("meta", ["moui_oryu": "\(error)"])
                    self.kkeugi(malHagi: false)
                }
            }
            return
        }
        // 진짜 안경 — 메타 AI 앱에 우리 앱 등록이 먼저
        switch Wearables.shared.registrationState {
        case .registered:
            Kamera.shared.kkeugi()
            ponNaerim = true
            Kamera.shared.angyeongJung = true
            sessionSijak()
        case .registering:
            allim("메타 AI 앱에서 등록하는 중입니다. 마치고 돌아오시면 다시 눌러 주십시오.")
        default:
            allim("메타 AI 앱으로 넘어가 이 앱을 안경에 등록합니다. 허락을 누르고 돌아와 주십시오. 돌아오시면 저절로 연결합니다.")
            deungrokGidarim = true
            Task {
                do { try await Wearables.shared.startRegistration() }
                catch {
                    self.deungrokGidarim = false
                    self.allim("메타 AI 앱을 열지 못했습니다. 메타 AI 앱이 깔려 있는지, 안경이 짝지어져 있는지 확인해 주십시오.")
                    Girok.shared.namgi("meta", ["deungrok_oryu": "\(error)"])
                }
            }
        }
    }

    func kkeugi(malHagi: Bool = true) {
        kkeuneunJung = true
        sessionBeon += 1   // 0.4.2 기다리던 안경 찾기를 멈춤
        chatneunJung = false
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
        Kamera.shared.angyeongMoui = false
        let mouiYeotdeon = mouiJung
        if mouiJung, let g = mouiAngyeong { g.doff(); g.fold(); g.powerOff() }
        mouiJung = false
        kkeuneunJung = false
        Girok.shared.namgi("meta", ["kkeugi": true])
        if watdeon { MetaAngyeong.maikBakkugi() }
        bakkwim?("")
        // 261213: 내려놓았던 폰 카메라를 다시 켜고, 첫 장면이 실제로 들어온 뒤에 돌아왔다고 알림
        if ponNaerim {
            ponNaerim = false
            if dwiJung {
                // 화면이 잠기거나 앱이 뒤로 간 동안 끊김 — 폰 카메라는 이때 켤 수 없으므로 앱으로 돌아오실 때 켜고 알림
                dwiKkeunkim = true
                dwiMoui = mouiYeotdeon
            } else {
                ponDasi(mal: malHagi && watdeon)
            }
        }
    }

    private func ponDasi(mal: Bool) {
        Kamera.shared.kyeogi { ok in
            Task { @MainActor in
                guard ok else {
                    MetaAngyeong.shared.kameraMot?()
                    MetaAngyeong.shared.allim("폰 카메라를 다시 켜지 못했습니다. 아래 「설정 열기」 단추로 카메라를 허용해 주십시오.")
                    Girok.shared.namgi("meta", ["pon_dasi": false])
                    return
                }
                Kamera.shared.junbiGidarim { jun in
                    Task { @MainActor in
                        Girok.shared.namgi("meta", ["pon_dasi": jun])
                        if !jun { MetaAngyeong.shared.allim("폰 카메라 화면이 들어오지 않습니다. 앱을 껐다 켜 주십시오.") }
                        else if mal { MetaAngyeong.shared.allim("안경 카메라를 끄고 폰 카메라로 돌아왔습니다.") }
                    }
                }
            }
        }
    }

    // MARK: 화면 잠금·앱 뒤로(261213)

    private func dwiJikigi() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in
                let m = MetaAngyeong.shared
                m.dwiJung = true
                if m.boneunJung || m.session != nil { Girok.shared.namgi("meta", ["dwiro": true, "moui": m.mouiJung]) }
            }
        }
        nc.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in
                let m = MetaAngyeong.shared
                m.dwiJung = false
                if m.dwiKkeunkim {
                    m.dwiKkeunkim = false
                    Girok.shared.namgi("meta", ["dorawa_kkeunkim": true, "moui": m.dwiMoui])
                    m.ponDasi(mal: false)
                    let ireum = m.dwiMoui ? "모의 안경" : "메타 안경"
                    let danchu = m.dwiMoui ? "모의 안경으로 시험" : "메타 안경 연결"
                    m.allim("화면이 잠긴 동안 \(ireum) 연결이 끊겨 폰 카메라로 돌아왔습니다. 다시 쓰시려면 「\(danchu)」 단추를 눌러 주십시오.")
                } else if m.boneunJung {
                    Girok.shared.namgi("meta", ["dorawa_itda": true])
                }
            }
        }
    }

    // MARK: 안경과 이어진 자리(DeviceSession) → 카메라

    /// 0.4.2 (261213 이사장님 시험: 모의 안경 세 번 모두 noEligibleDevice) 안경이 목록에 나타날 때까지 기다린 뒤 그 안경을 이름으로 집어 연결.
    /// 까닭: AutoDeviceSelector 는 안경 목록을 뒤늦게 채우므로, 모의 안경을 만든 바로 그때 만들면 비어 있어 noEligibleDevice 가 남(메타 예제 BirdSpotter 의 설명과 같음).
    private func sessionSijak() {
        sessionBeon += 1
        let beon = sessionBeon
        chatneunJung = true
        Task { @MainActor [weak self] in
            defer { if let me = self, beon == me.sessionBeon { me.chatneunJung = false } }
            var gidarin = 0
            while gidarin < 32 {   // 0.25초씩 8초까지
                guard let self = self, beon == self.sessionBeon, Kamera.shared.angyeongJung else { return }
                if let id = MetaAngyeong.goreunAngyeong() {
                    Girok.shared.namgi("meta", ["angyeong_chajeum_ms": gidarin * 250, "moui": self.mouiJung])
                    self.sessionMandeulgi(id)
                    return
                }
                if gidarin == 8 { self.allim("안경을 찾는 중입니다.") }
                gidarin += 1
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            guard let self = self, beon == self.sessionBeon, Kamera.shared.angyeongJung else { return }
            Girok.shared.namgi("meta", ["session_oryu": "angyeong_eopseum", "moui": self.mouiJung, "su": Wearables.shared.devices.count])
            self.allim(self.mouiJung ? "모의 안경이 목록에 나타나지 않아 그만둡니다. 앱을 껐다 켠 뒤 다시 눌러 주십시오."
                                     : "8초 동안 안경을 찾지 못했습니다. 안경을 켜서 쓰고 다리를 편 뒤, 메타 AI 앱에 안경이 짝지어져 있는지 확인해 주십시오.")
            self.kkeugi(malHagi: false)
        }
    }

    /// 짝지어진 안경 가운데 고르기 — 쓰고 있고 이어진 안경, 이어진 안경, 쓸 수 있는 안경 차례(메타 예제와 같음)
    private static func goreunAngyeong() -> DeviceIdentifier? {
        let ds = Wearables.shared.devices.compactMap { Wearables.shared.deviceForIdentifier($0) }
        func charye(_ d: MWDATCore.Device) -> Int {
            if d.linkState == .connected && d.donState == .donned { return 0 }
            if d.linkState == .connected { return 1 }
            if d.compatibility() == .compatible { return 2 }
            return 3
        }
        return ds.min { charye($0) < charye($1) }?.identifier
    }

    private func sessionMandeulgi(_ id: DeviceIdentifier) {
        let s: DeviceSession
        do {
            s = try Wearables.shared.createSession(deviceSelector: SpecificDeviceSelector(device: id))
        } catch {
            allim(MetaAngyeong.oryuMal(error))
            Girok.shared.namgi("meta", ["session_oryu": "\(error)"])
            kkeugi(malHagi: false)   // 261213: 내려놓은 폰 카메라를 다시 켜야 함(빠져 있었음)
            return
        }
        session = s
        s.statePublisher.listen { [weak self] st in
            Task { @MainActor in self?.sessionBakkwim(st) }
        }.store(in: sessionTok)
        s.errorPublisher.listen { [weak self] e in
            Task { @MainActor in
                self?.allim(MetaAngyeong.oryuMal(e))
                Girok.shared.namgi("meta", ["session_e": "\(e)"])
            }
        }.store(in: sessionTok)
        allim("안경과 잇는 중입니다.")
        do { try s.start() }
        catch { allim(MetaAngyeong.oryuMal(error)); Girok.shared.namgi("meta", ["start_oryu": "\(error)"]); kkeugi(malHagi: false); return }
        // 20초 안에 이어지지 않으면 거둠 — 261213: 메타 AI 앱에 허락받으러 가 있거나 화면이 잠긴 동안은 세지 않음
        Task { @MainActor [weak self] in
            var sen = 0
            while sen < 20 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self = self, self.session === s, self.camera == nil else { return }
                if !self.heorakJung && !self.dwiJung { sen += 1 }
            }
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
                heorakJung = true
                let r = try await Wearables.shared.requestPermission(.camera)
                heorakJung = false
                guard r == .granted else {
                    allim("안경 카메라 허락을 받지 못했습니다. 메타 AI 앱 설정에서 이 앱의 카메라를 허락해 주십시오.")
                    kkeugi(malHagi: false)   // 261213: 허락이 없으면 연결을 거두고 폰 카메라로
                    return
                }
            }
        } catch {
            heorakJung = false
            allim("안경 카메라 허락을 확인하지 못했습니다.")
            Girok.shared.namgi("meta", ["heorak_oryu": "\(error)"])
            kkeugi(malHagi: false)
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
            // 261213: 카메라 눈(지폐·색깔 등)은 폰 카메라와 같은 BGRA 꼴만 읽으므로, 안경 장면이 다른 꼴이면 바꿔서 넘김(메타 예제도 풀어서 씀)
            var pb0: CVPixelBuffer? = CMSampleBufferGetImageBuffer(frame.sampleBuffer)
            let kkol = pb0.map { CVPixelBufferGetPixelFormatType($0) } ?? 0
            if let p = pb0, kkol != kCVPixelFormatType_32BGRA { pb0 = MetaAngyeong.bgraRo(p, ci) }
            if pb0 == nil, let im = frame.makeUIImage() { pb0 = MetaAngyeong.pbMandeulgi(im, ci) }
            guard let pb = pb0 else { return }
            Kamera.shared.angyeongJangmyeon(pb)
            let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb)
            Task { @MainActor in self?.cheotJangmyeonBatgi(kkol, w, h) }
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

    private func cheotJangmyeonBatgi(_ kkol: OSType, _ w: Int, _ h: Int) {
        guard !cheotJangmyeon else { return }
        cheotJangmyeon = true
        boneunJung = true
        // 261213: 첫 장면의 꼴·크기를 남겨 지킴판에서 방향과 꼴이 맞는지 확인
        let k = kkol == 0 ? "geurim" : String(format: "%08X", kkol)
        Girok.shared.namgi("meta", ["cheot_jangmyeon": true, "moui": mouiJung, "kkol": k, "w": w, "h": h, "bh": w > h ? "right" : "up"])
        MetaAngyeong.maikBakkugi()
        // 261213: 이 알림을 받은 Sangtae 가 보는 대로 읽기를 저절로 켜고 그 말을 덧붙임
        allim((mouiJung ? "모의 안경" : "메타 안경") + " 카메라로 봅니다.")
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
        // 261213: 화면이 잠긴 동안에는 말하지 않고 기록만(돌아오시면 한 번에 알림)
        if dwiJung && !t.isEmpty { Girok.shared.namgi("meta", ["dwi_mal": t]); return }
        bakkwim?(t)
    }

    /// 261213 연결 실패 까닭별 안내(메타 도구가 알려 주는 16가지)
    nonisolated static func oryuMal(_ e: any Error) -> String {
        guard let d = e as? DeviceSessionError else { return "안경과 연결하지 못했습니다. 안경을 켜서 쓰고 다리를 편 뒤 다시 눌러 주십시오." }
        switch d {
        case .noEligibleDevice: return "쓸 수 있는 안경을 찾지 못했습니다. 안경을 켜서 쓰고 다리를 편 뒤, 메타 AI 앱에 안경이 짝지어져 있는지 확인해 주십시오."
        case .notRegistered: return "이 앱이 아직 안경에 등록되지 않았습니다. 「메타 안경 연결」을 다시 누르시면 메타 AI 앱으로 넘어가 등록합니다."
        case .datAppOnTheGlassesUpdateRequired: return "안경 소프트웨어를 업데이트해야 합니다. 메타 AI 앱에서 안경 업데이트를 마친 뒤 다시 눌러 주십시오."
        case .insufficientSDKVersion: return "메타 AI 앱, 안경, 이 앱의 판이 서로 맞지 않습니다. 메타 AI 앱과 안경을 업데이트해 주십시오."
        case .thermalCritical, .thermalEmergency: return "안경이 너무 뜨거워 쉬어야 합니다. 안경을 벗어 식힌 뒤 다시 눌러 주십시오."
        case .batteryCritical: return "안경 전지가 거의 없습니다. 충전한 뒤 다시 눌러 주십시오."
        case .peakPowerShutdown: return "안경 전력이 모자라 멈췄습니다. 충전한 뒤 다시 눌러 주십시오."
        case .dwaUnavailable, .dwaOutOfStuRange: return "안경 쪽 연결 기능을 지금 쓸 수 없습니다. 안경을 껐다 켠 뒤 다시 눌러 주십시오."
        case .sessionAlreadyExists, .capabilityAlreadyActive: return "이미 안경과 연결하는 중입니다. 잠시 기다려 주십시오."
        case .sessionAlreadyStopped, .sessionIdle, .capabilityNotFound: return "안경 연결이 끝나 있습니다. 다시 눌러 주십시오."
        case .unexpectedError: return "안경과 연결하는 중 뜻밖의 문제가 생겼습니다. 안경을 껐다 켠 뒤 다시 눌러 주십시오."
        @unknown default: return "안경과 연결하지 못했습니다. 안경을 켜서 쓰고 다시 눌러 주십시오."
        }
    }

    /// 261213 안경 장면이 BGRA 가 아닐 때(예: YUV) — 카메라 눈이 읽는 BGRA 로 바꿈
    nonisolated static func bgraRo(_ p: CVPixelBuffer, _ ctx: CIContext) -> CVPixelBuffer? {
        let w = CVPixelBufferGetWidth(p), h = CVPixelBufferGetHeight(p)
        var pb: CVPixelBuffer?
        let at = [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary
        guard CVPixelBufferCreate(kCFAllocatorDefault, w, h, kCVPixelFormatType_32BGRA, at, &pb) == kCVReturnSuccess, let o = pb else { return nil }
        ctx.render(CIImage(cvPixelBuffer: p), to: o)
        return o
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
