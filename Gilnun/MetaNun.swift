// 길눈 2.515.0 (빌드 261221-I135, 대클) — 메타 안경(레이밴 메타 2세대 등) 카메라를 길눈의 눈으로
// 이사장님 승인 2026-12-21 11시 29분 「그래」: AI 안경 앱(Aigr/MetaAngyeong.swift, 새방클)의 메타 안경 연결과 모의 안경을 길눈으로 옮김.
// 길눈의 눈(Nun)에 「폰 밖의 눈」(NunBakkat)으로 끼우므로, 카메라 눈의 모든 일꾼(글자·사람·지폐·바코드·물건)이 고칠 것 없이 안경 장면을 받음.
// 모의 안경(메타 Mock Device Kit — 폰 뒤 카메라를 안경 카메라처럼)은 이사장님 시험 폰에서만 보임.
// META_ANGYEONG 표(seolgye_gilnun.yml 의 AdaApp 만)가 있을 때만 지음 — 같은 Gilnun 폴더를 쓰는 자봉 앱에는 들지 않음.
#if META_ANGYEONG
import Foundation
import UIKit
import SwiftUI
import CoreMedia
import CoreImage
import MWDATCore
import MWDATCamera
import MWDATMockDevice
import MWDATInputs
import MWDATMotion

@MainActor
final class MetaNun: ObservableObject, NunBakkat {
    static let shared = MetaNun()
    nonisolated let ireum = "메타 안경"

    /// 안경 카메라 장면이 들어오는 중
    @Published private(set) var boneunJung = false
    /// 모의 안경으로 시험 중
    @Published private(set) var mouiJung = false
    /// 안경을 끼워 두었음(장면이 아직 안 와도)
    @Published private(set) var kkiwojim = false

    private var gusong = false
    private var session: DeviceSession?
    private var camera: MWDATCamera.Camera?
    private let sessionTok = ListenerTokenBag()
    private let streamTok = ListenerTokenBag()
    private var mouiAngyeong: MockGlasses?
    private var deungrokGidarim = false
    private var heorakJung = false
    private var kkeuneunJung = false
    private var cheotJangmyeon = false
    private var sessionBeon = 0
    private var mouiSseulGeot = false
    /// 2.515.0 빌드 2 — 「쓸 수 있는 안경이 없다」로 곧바로 실패할 때 다시 해 본 횟수(이사장님 261221 11시 54분 시험에서 두 번 그랬음)
    private var dasiSu = 0
    /// 2.515.0 빌드 7 (261223-I144, 이사장님 12-23 18시 26분 「안정적인 연결, 간단한 연결」) 1초마다 연결을 지킴
    private var jikim = MetaJikim()
    private var jikimTask: Task<Void, Never>?
    private var dasiDaegi = false            // 쉬었다가 다시 연결하기를 기다리는 중
    private var meomchum = false             // 안경 카메라가 잠깐 멈춤
    private var angyeongId: DeviceIdentifier?
    private var sijakT = Date()
    private var kkiunT = Date()
    private var changNaom = false            // 연결하는 동안 아이폰이 묻는 창이 떴는지(길눈이 앞에서 밀려남)
    nonisolated static let changKey = "gn.metaChang"   // 지난 연결 때 창이 떴으면 참 — 뜰 때만 미리 알려 드림
    private var jadongMak = false            // 네 번 다 안 됐으면, 안경을 벗었다 다시 쓰실 때까지 저절로 연결하지 않음
    private var swimTask: Task<Void, Never>? // 벗어 두신 동안 다시 쓰시기를 기다림
    private var jjakTask: Task<Void, Never>?
    /// 메타의 새 와이파이 방식에서 처음 한 번 짝을 맞추는 숫자
    @Published var jjak: MetaJjak?
    /// 다른 줄에서 읽는 형편(카메라 눈 지킴이·장면 때)
    nonisolated static let sang = MetaSang()
    /// 한 번 연결해 보신 안경은 다음부터 저절로. 「안경 꺼 줘」 하시면 풀림
    nonisolated static let neulKey = "gn.metaNeul"
    private var neul: Bool {
        get { UserDefaults.standard.bool(forKey: MetaNun.neulKey) }
        set { UserDefaults.standard.set(newValue, forKey: MetaNun.neulKey) }
    }
    private let ciCtx = CIContext()
    /// 2.515.0 빌드 5 (이사장님 261222 승인 「그래」) 현장영상해설사 영상통화에 안경 장면을 보냄 — 카메라 눈(Nun)과 통화가 함께 쓸 수 있게 누가 쓰는지 셈
    private var nunSseum = false
    private var tonghwaSilpae: (() -> Void)?
    nonisolated static let tonghwaGori = TonghwaGori()
    /// 2.515.0 빌드 5 (이사장님 261222 승인, 시험 기능 — 개발자 모드 폰에서만) 안경 단추와 머리 방향
    private var inputs: Inputs?
    private var inputTask: Task<Void, Never>?
    private var motion: Motion?
    private var motionTask: Task<Void, Never>?
    private let danchuTok = ListenerTokenBag()
    /// 안경이 본 머리 방향(도, 위에서 내려다볼 때 오른쪽 +) — 점지도 걷기 기록에 함께 남겨 폰 방향과 견줌
    nonisolated static let meoriGori = MeoriGori()
    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 고개를 들고 내림, 몸을 돌림
    nonisolated static let meoriSem = MeoriSem()
    /// 안경 연결이 켜지거나 꺼질 때(통화가 카메라를 바꾸게)
    nonisolated static let bakkwimAllim = Notification.Name("gilnun.metaNun.bakkwim")

    /// 이사장님 시험 폰인지 — 나스 음악 열쇠는 이사장님 폰 두 대에만 있음
    nonisolated static var sihumPon: Bool { !(Yeolsoe.ilgi("eumakTk") ?? "").isEmpty }

    // MARK: 준비

    func junbi() {
        MeomchumJikim.jaguk("안경 준비")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        guard !gusong else { return }
        // 2.515.0 빌드 9 (12-24 1시 50분·53분 아이폰 12에서 새 판이 켜지자마자 멈춘 일 — 아이폰 XR은 멀쩡, 안경을 쓰는 폰만) 메타 도구 준비가
        //   새로 깔린 판에서 메타 AI 앱을 기다리며 화면을 붙잡을 수 있음 — 들어가기 전과 나온 뒤를 적어 두어, 지난번에 여기서 멈췄으면 앱을 켤 때는 건너뜀
        let d = UserDefaults.standard
        d.set(true, forKey: "gn.metaJunbiJung")
        Girok.shared.namgi("meta", ["junbi": "sijak"])
        let t0 = Date()
        do { try Wearables.configure(); gusong = true }
        catch { d.set(false, forKey: "gn.metaJunbiJung"); Girok.shared.namgi("meta", ["junbi_oryu": "\(error)"]); return }
        d.set(false, forKey: "gn.metaJunbiJung")
        Girok.shared.namgi("meta", ["junbi": "kkeut", "ms": Int(Date().timeIntervalSince(t0) * 1000)])
        // 2.515.0 빌드 7 메타 도구 1.2.0 의 새 와이파이 방식(시험 기능) — 안경마다 처음 한 번 숫자로 짝을 맞춤
        jjakTask = Task { @MainActor [weak self] in
            for await st in Wearables.shared.wiFiAwarePairingUpdates {
                switch st {
                case let .awaitingConfirmation(h):
                    Girok.shared.namgi("meta", ["jjak": "sutja"])
                    let j = MetaJjak(handle: h)
                    self?.jjak = j
                    self?.mal("안경과 처음 한 번 짝을 맞춥니다. 숫자는 \(j.sutjaMal)입니다. 계속을 누르시고, 숫자를 넣으라는 창이 나오면 이 숫자를 넣어 주십시오.")
                case .finished:
                    Girok.shared.namgi("meta", ["jjak": "kkeut"])
                    self?.jjak = nil
                @unknown default: break
                }
            }
        }
    }

    /// 메타 AI 앱이 등록·허락을 마치고 길눈을 다시 부를 때(gilnun://). 메타가 부른 것이면 참
    @discardableResult
    func urlBatgi(_ u: URL) -> Bool {
        guard let c = URLComponents(url: u, resolvingAgainstBaseURL: false),
              c.queryItems?.contains(where: { $0.name == "metaWearablesAction" }) == true else { return false }
        junbi()
        guard gusong else { mal("메타 안경 도구를 준비하지 못했습니다. 길눈을 껐다 켜 주십시오."); return true }
        Task {
            do {
                _ = try await Wearables.shared.handleUrl(u)
                if self.deungrokGidarim {
                    self.deungrokGidarim = false
                    if Wearables.shared.registrationState == .registered {
                        Girok.shared.namgi("meta", ["deungrok": "kkeut"])
                        self.mal("등록을 마쳤습니다. 안경과 연결을 시작합니다.")
                        self.yeongyeol(moui: false)
                    } else {
                        self.mal("메타 AI 앱에서 돌아왔지만 등록이 끝나지 않았습니다. 「메타 안경으로 보기」를 다시 눌러 주십시오.")
                    }
                }
            } catch {
                self.mal("메타 AI 앱에서 돌아왔지만 연결을 마치지 못했습니다. 다시 눌러 주십시오.")
                Girok.shared.namgi("meta", ["url_oryu": "\(error)"])
            }
        }
        return true
    }

    // MARK: 단추에서 — 안경을 눈으로 끼우기·빼기

    /// moui 참: 모의 안경 / 거짓: 진짜 메타 안경
    func yeongyeol(moui: Bool) {
        guard GineungPan.shared.doena("meta") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 잇지 않음
        if kkiwojim {
            // 12-23 18시 47분 통화로 카메라 눈이 감겼는데 「이미 안경 카메라로 보고 있습니다」 하고 아무것도 하지 않던 일 — 카메라 눈부터 뜸
            if !nunSseum, !MetaNun.tonghwaGori.itda, !BogiNun.shared.kyeojim {
                jadongMak = false; kkiunT = Date(); jikim = MetaJikim()
                mal("안경에 연결합니다.")
                BogiNun.shared.kyeogi()
                return
            }
            if boneunJung, !meomchum, MetaNun.sang.jinan < 3 { mal("이미 안경 카메라로 보고 있습니다."); return }
            if !boneunJung { mal("안경에 연결하는 중입니다. 잠시만 기다려 주십시오."); return }
            // 2.515.0 빌드 7 장면이 멎어 있는데 「이미 보고 있습니다」 하고 말던 것 — 곧바로 다시 연결
            jikim = MetaJikim()
            dasiHagi("malsseum")
            return
        }
        junbi()
        guard gusong else { mal("메타 안경 도구를 준비하지 못했습니다. 길눈을 껐다 켜 주십시오."); return }
        jadongMak = false
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 모의 안경을 한 번 켜면 길눈을 끌 때까지 남아 진짜 안경을 막던 일(12-23 10시 21분~14시 1분 다섯 번 noEligibleDevice)
        if !moui && MockDeviceKit.shared.isEnabled {
            mouiKkeugi()
            mal("모의 안경을 끄고 진짜 안경을 찾습니다.")
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                self.yeongyeol(moui: false)
            }
            return
        }
        if !moui {
            switch Wearables.shared.registrationState {
            case .registered: break
            case .registering:
                mal("메타 AI 앱에서 등록하는 중입니다. 마치고 돌아오시면 다시 눌러 주십시오."); return
            default:
                mal("메타 AI 앱으로 넘어가 길눈을 안경에 등록합니다. 허락을 누르고 돌아와 주십시오. 돌아오시면 저절로 연결합니다.")
                deungrokGidarim = true
                Task {
                    do { try await Wearables.shared.startRegistration() }
                    catch {
                        self.deungrokGidarim = false
                        self.mal("메타 AI 앱을 열지 못했습니다. 메타 AI 앱이 깔려 있는지, 안경이 짝지어져 있는지 확인해 주십시오.")
                        Girok.shared.namgi("meta", ["deungrok_oryu": "\(error)"])
                    }
                }
                return
            }
        }
        kkiugiSok(moui: moui, jadong: false)
        if MetaNun.tonghwaGori.itda || GinGeup.shared.tonghwaJung {
            // 현장영상해설사와 통화 중이면 카메라 눈을 켜지 않고 통화 영상을 안경으로 바꿈
            NotificationCenter.default.post(name: MetaNun.bakkwimAllim, object: nil)
        } else {
            BogiNun.shared.kyeogi()
        }
    }

    /// 안경을 눈으로 끼움 — 이 뒤로 연결은 지킴이가 봄
    private func kkiugiSok(moui: Bool, jadong: Bool) {
        MeomchumJikim.jaguk("안경 끼우기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        mouiSseulGeot = moui
        dasiSu = 0
        kkiwojim = true
        swimTask?.cancel(); swimTask = nil
        dasiDaegi = false; meomchum = false
        jikim = MetaJikim()
        sijakT = Date(); kkiunT = Date(); changNaom = false
        MetaNun.sang.yeonJung = true
        Girok.shared.namgi("meta", ["kkiugi": true, "moui": moui, "jadong": jadong])
        mal(moui ? "모의 안경에 연결합니다." : "안경에 연결합니다." + (UserDefaults.standard.object(forKey: MetaNun.changKey) as? Bool ?? true ? " 연결할지 묻는 창이 나오면 연결을 눌러 주십시오." : ""))
        jikimTask?.cancel()
        jikimTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, let self = self, self.kkiwojim else { return }
                self.jikimCho()
            }
        }
        Nun.shared.bakkatKkiugi(self)   // 카메라 눈이 보고 있으면 곧바로 kyeogi 가 불림
    }

    // MARK: 2.515.0 빌드 7 저절로 연결하고 지키기

    private static func angyeong(_ id: DeviceIdentifier?) -> MWDATCore.Device? { id.flatMap { Wearables.shared.deviceForIdentifier($0) } }

    /// 지금 폰과 이어져 있고 쓰고 계신 안경이 있는가
    private var sseugoGyesim: Bool {
        Wearables.shared.devices.compactMap { Wearables.shared.deviceForIdentifier($0) }.contains { $0.linkState == .connected && $0.donState == .donned }
    }

    /// 열일곱째 과제 — 안경을 카메라로 쓰고 계시는가
    var sseuneunAngyeong: Bool { kkiwojim || (neul && gusong && sseugoGyesim) }
    private var yeolDan = ""                      // 안경이 뜨거워진 정도(기록용)
    private var yeolMalT = Date.distantPast
    /// 안경이 뜨거워지기 시작하면 꺼지기 전에 미리 한 번(10분에 한 번까지)
    private func yeolSalpim(_ d: MWDATCore.Device?) {
        guard let d = d else { return }
        let l = d.thermalLevel
        if "\(l)" != yeolDan {
            yeolDan = "\(l)"
            Girok.shared.namgi("meta", ["yeol": yeolDan, "jeonji": d.batteryLevel ?? -1])
        }
        switch l {
        case .moderate, .severe:
            guard Date().timeIntervalSince(yeolMalT) > 600 else { return }
            yeolMalT = Date()
            mal("안경이 뜨거워지고 있습니다. 더 뜨거워지면 안경이 저절로 꺼질 수 있으니, 볼 일이 없으실 때는 눈 감아라고 말씀해 주십시오.")
        default: break
        }
    }

    /// 앱이 켜질 때 — 안경을 써 보신 분만 미리 준비해 두어, 카메라 눈을 여실 때 안경 목록이 벌써 와 있게
    func miriJunbi() {
        guard neul else { return }
        // 2.515.0 빌드 9 지난번 앱을 켤 때 메타 도구 준비에서 멈췄으면, 앱을 켤 때는 건너뛰고 카메라 눈을 여실 때 준비함
        if UserDefaults.standard.bool(forKey: "gn.metaJunbiJung") {
            UserDefaults.standard.set(false, forKey: "gn.metaJunbiJung")
            Girok.shared.namgi("meta", ["junbi": "geonneom"])
            return
        }
        junbi()
        sseumSalpigi()
    }

    /// 2.515.0 빌드 10 (이사장님 12-24 「안경을 쓰면 그냥 무엇이든 보이는 것」) 늘 보는 눈 — 안경을 벗었다가 쓰시면 카메라 눈이 저절로 뜸.
    ///   눈 감아라고 하셨으면 안경을 벗었다가 다시 쓰실 때까지 다시 뜨지 않음
    private var sseumTask: Task<Void, Never>?
    private func sseumSalpigi() {
        guard sseumTask == nil, gusong else { return }
        sseumTask = Task { @MainActor [weak self] in
            var jeon = false   // 처음 살필 때(켜고 7초쯤) 쓰고 계신데 눈이 감겨 있으면 띄움
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard let self = self else { return }
                let sseum = self.sseugoGyesim
                defer { jeon = sseum }
                guard sseum, !jeon, Seoljeong.shared.neulBogi, NunGwanri.georeumJung, self.neul, self.swimTask == nil,
                      UIApplication.shared.applicationState == .active, !BogiNun.shared.kyeojim,
                      !GinGeup.shared.tonghwaJung, !MetaNun.tonghwaGori.itda, GineungPan.shared.kyeojim("kamera") else { continue }
                Girok.shared.namgi("meta", ["neul_sseum": true])
                BogiNun.shared.kyeogi(jadong: true)
            }
        }
    }

    /// 카메라 눈을 여실 때와 여신 동안 1초마다 — 써 보신 안경을 쓰고 계시면 저절로 안경으로
    func jadong() {
        guard GineungPan.shared.kyeojim("meta") else { return }   // 2.515.0 빌드 8
        // 안경을 끼워 둔 채 카메라 눈을 감으셨다가, 안경을 벗고 다시 여셨으면 폰 카메라로
        if kkiwojim, !mouiSseulGeot, !nunSseum, session == nil, !dasiDaegi, gusong, Date().timeIntervalSince(kkiunT) > 5, !sseugoGyesim, !MetaNun.tonghwaGori.itda { ppaegi(malHagi: false) }
        guard neul, !kkiwojim, !MetaNun.tonghwaGori.itda, !GinGeup.shared.tonghwaJung else { return }
        junbi()
        guard gusong, !MockDeviceKit.shared.isEnabled, Wearables.shared.registrationState == .registered else { return }
        guard sseugoGyesim else { jadongMak = false; return }
        guard !jadongMak, !JeoncheIlgi.shared.jongyong, !GongganBogi.shared.jongyong else { return }
        kkiugiSok(moui: false, jadong: true)
    }

    private func jikimCho() {
        guard nunSseum || MetaNun.tonghwaGori.itda else { return }   // 카메라 눈을 감아 두신 동안
        if heorakJung || dasiDaegi || keunSajinGidarim { return }
        if !boneunJung, UIApplication.shared.applicationState == .inactive { changNaom = true }
        let d = MetaNun.angyeong(angyeongId)
        if !mouiJung { yeolSalpim(d) }
        let hal = jikim.cho(jang: boneunJung ? MetaNun.sang.jinan : nil,
                            beoseum: !mouiJung && d?.donState == .doffed,
                            meomchum: meomchum,
                            apAnim: MetaNun.swieoya,
                            jjak: jjak != nil)
        switch hal {
        case .eopseum: break
        case .sori: SoriEngine.shared.sori(.josaDan(2))
        case .beoseum: beoseusyeosseum()
        case .ieo:
            Girok.shared.namgi("meta", ["ieo": true])
            session?.resume()
        case .dasi, .pogi: halIl(hal, boneunJung ? (meomchum ? "meomchum" : "jang_kkeunkim") : "neujeum")
        }
    }

    /// 전화 중이거나 길눈이 앞에 있지 않음 — 이동안은 다시 연결을 세지 않음
    private static var swieoya: Bool { UIApplication.shared.applicationState != .active || JeonhwaGamsi.shared.jeonhwaJung }

    /// 연결이 안 됐거나 끊긴 것을 안 자리에서 곧바로 부름
    private func dasiHagi(_ iyu: String) {
        guard kkiwojim, !dasiDaegi, !kkeuneunJung else { return }
        halIl(jikim.silpae(), iyu)
    }

    private func halIl(_ h: MetaJikim.Hal, _ iyu: String) {
        Girok.shared.namgi("meta", ["dasi": jikim.dasiSu, "iyu": iyu, "bodeon": boneunJung, "jinan": Int(min(999, MetaNun.sang.jinan))])
        switch h {
        case .dasi(let swim):
            if boneunJung { mal("안경 영상이 끊겨 다시 연결합니다."); sijakT = Date() }
            dakki()
            dasiDaegi = true
            MetaNun.sang.yeonJung = true
            let beon = sessionBeon
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(swim) * 1_000_000_000)
                // 전화 중이거나 길눈이 뒤에 있으면 돌아오실 때까지 기다렸다가
                while MetaNun.swieoya, self?.kkiwojim == true, beon == self?.sessionBeon { try? await Task.sleep(nanoseconds: 1_000_000_000) }
                guard let self = self, self.kkiwojim, beon == self.sessionBeon else { return }
                self.dasiDaegi = false
                if self.session == nil, self.nunSseum || MetaNun.tonghwaGori.itda { self.sijak() }
            }
        case .pogi:
            jadongMak = true
            mal("안경 영상이 연결되지 않아 폰 카메라로 봅니다. 안경을 벗었다가 다시 쓰시면 저절로 다시 연결합니다. 되풀이되면 폰의 와이파이가 켜져 있는지, 아이폰 설정의 길눈에서 로컬 네트워크가 켜져 있는지 보아 주십시오.")
            ppaegi(malHagi: false)
        default: break
        }
    }

    /// 안경을 벗으시면 카메라 눈을 쉬고, 다시 쓰시면 저절로 이어서 봄(두 시간까지)
    private func beoseusyeosseum() {
        Girok.shared.namgi("meta", ["beoseum": true])
        let nun = BogiNun.shared.kyeojim && !MetaNun.tonghwaGori.itda
        if nun { BogiNun.shared.kkeugi(malHagi: false) }
        ppaegi(malHagi: false)
        guard nun else { mal("안경을 벗으셔서 폰 카메라로 봅니다."); return }
        mal("안경을 벗으셔서 카메라 눈을 쉽니다. 다시 쓰시면 저절로 연결합니다.")
        swimTask = Task { @MainActor [weak self] in
            for _ in 0..<3600 {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard !Task.isCancelled, let self = self, self.neul, !BogiNun.shared.kyeojim else { return }
                guard UIApplication.shared.applicationState == .active, !GinGeup.shared.tonghwaJung, self.sseugoGyesim else { continue }
                self.swimTask = nil
                Girok.shared.namgi("meta", ["dasi_sseum": true])
                BogiNun.shared.kyeogi()
                return
            }
        }
    }

    /// 이용자가 끄실 때 — 다음에 저절로 연결하지 않음
    func kkeuda() {
        swimTask?.cancel(); swimTask = nil
        TonghwaDwi.shared.chwiso()
        neul = false
        ppaegi()
    }

    func ppaegi(malHagi: Bool = true) {
        guard kkiwojim else { if malHagi { mal("안경 카메라는 쓰고 있지 않습니다.") }; return }
        kkiwojim = false
        jikimTask?.cancel(); jikimTask = nil
        dasiDaegi = false; meomchum = false; jjak = nil
        MetaNun.sang.yeonJung = false
        Nun.shared.bakkatKkiugi(nil)   // 눈이 kkeugi 를 부르고 폰 카메라로 돌아옴
        // 통화가 안경 장면을 받고 있었으면 통화를 폰 카메라로 돌림
        if MetaNun.tonghwaGori.itda {
            MetaNun.tonghwaGori.noki(nil)
            let f = tonghwaSilpae; tonghwaSilpae = nil
            f?()
        }
        if !nunSseum && session != nil { dakki() }
        NotificationCenter.default.post(name: MetaNun.bakkwimAllim, object: nil)
        if malHagi { mal("안경 카메라를 끄고 폰 카메라로 돌아왔습니다.") }
    }

    /// 2.515.0 빌드 2 — 말로 안경 켜고 끄기(이사장님 261221 11시 57분 「매탄 안경으로 사용해줘」를 못 알아듣던 일). z 는 띄어쓰기를 뺀 말. 안경 말이면 참
    nonisolated static func malBatgi(_ z0: String) -> Bool {
        // 2.515.0 빌드 5 (이사장님 261222 18시 36~41분 시험) 「안경 켜줘」, 「메탈 안경 켜줘」, 「Meta 안경 켜줘」, 「매타 연결해」를 모두 못 알아듣던 일 —
        //   메타라는 말이 꼭 있어야 하던 것을 풀고(길눈이 켜는 안경은 메타 안경뿐), 받아쓰기가 메타를 다르게 적는 것(메탈·매탈·메따·Meta)도 받음
        let z = MetaJikim.angyeongMal(z0)
        let metaMal = ["메타", "매타", "매탄", "메탄", "멧타", "메탈", "매탈", "메따", "매따", "메다", "meta", "레이밴", "레이벤"].contains { z.contains($0) }
        guard z.count <= 20, z.contains("안경") || metaMal else { return false }   // 「모의고사」 같은 말이 안경으로 가지 않게 「모의」는 안경과 함께일 때만
        let moui = z.contains("안경") && (z.contains("모의") || z.contains("모이"))
        // 2.515.0 빌드 5 「안경 상태 알려 줘」, 「안경 연결됐어」
        if ["상태", "됐어", "됐나", "되어있", "됐니", "어때", "확인"].contains(where: { z.contains($0) }) {
            Task { @MainActor in MetaNun.shared.mal(MetaNun.shared.sangtaeMal()) }
            return true
        }
        let kkeum = ["꺼", "끄", "그만", "빼", "멈춰", "끊", "닫"].contains { z.contains($0) }
        if kkeum {
            Task { @MainActor in MetaNun.shared.kkeuda() }
            return true
        }
        guard ["켜", "사용", "써", "쓰", "연결", "보", "이어", "잇", "열", "필요", "시작", "붙"].contains(where: { z.contains($0) }) else { return false }
        if moui && !sihumPon { Task { @MainActor in SoriEngine.shared.kkokMal("모의 안경은 시험 폰에서만 씁니다.") }; return true }
        Task { @MainActor in MetaNun.shared.yeongyeol(moui: moui) }
        return true
    }

    // MARK: NunBakkat — 눈이 부름(눈의 줄에서 오므로 메인으로 넘김)

    nonisolated func kyeogi(_ kkeut: @escaping (Bool) -> Void) {
        Task { @MainActor in
            self.nunSseum = true
            self.sijak()
            kkeut(true)   // 연결이 늦거나 안 되면 sijak 쪽에서 말하고 폰 카메라로 돌려놓음
        }
    }

    nonisolated func kkeugi() {
        Task { @MainActor in
            self.nunSseum = false
            if !MetaNun.tonghwaGori.itda { MetaNun.sang.yeonJung = false; self.dakki() }   // 통화가 아직 안경 장면을 받고 있으면 닫지 않음
        }
    }

    // MARK: 통화 — 현장영상해설사가 안경 눈으로 봄

    /// 통화가 영상을 내보낼 때. 안경을 켜 두지 않았으면 false(폰 카메라를 씀)
    func tonghwaKyeogi(_ batgi: @escaping (CVPixelBuffer) -> Void, silpae: @escaping () -> Void) -> Bool {
        guard kkiwojim else { return false }
        MetaNun.tonghwaGori.noki(batgi)
        tonghwaSilpae = silpae
        Girok.shared.namgi("meta", ["tonghwa": "kyeogi", "session": session != nil])
        if session == nil { sijak() }
        return true
    }

    /// 통화가 끝나거나 폰 카메라로 바꿀 때
    func tonghwaKkeugi() {
        guard MetaNun.tonghwaGori.itda else { return }
        MetaNun.tonghwaGori.noki(nil)
        tonghwaSilpae = nil
        Girok.shared.namgi("meta", ["tonghwa": "kkeugi"])
        guard !nunSseum else { return }
        // 2.515.0 빌드 7 통화 뒤 카메라 눈으로 돌아갈 것이면, 안경 연결을 20초 동안 그대로 두어 곧바로 이어 봄
        guard TonghwaDwi.shared.doraol, boneunJung else { dakki(); return }
        let beon = sessionBeon
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            guard let self = self, beon == self.sessionBeon, !self.nunSseum, !MetaNun.tonghwaGori.itda else { return }
            self.dakki()
        }
    }

    // MARK: 안에서

    private func sijak() {
        MeomchumJikim.jaguk("안경 영상 시작")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        guard session == nil else { return }
        MetaNun.sang.yeonJung = true
        jikim.saero()
        if jikim.dasiSu == 0 { sijakT = Date(); changNaom = false }
        mouiJung = mouiSseulGeot
        if mouiJung {
            mal("모의 안경을 준비하는 중입니다.")
            let kit = MockDeviceKit.shared
            let itdeon = mouiAngyeong
            Task { @MainActor in
                do {
                    let g: any MockGlasses = try await Task.detached(priority: .userInitiated) { () throws -> any MockGlasses in
                        if !kit.isEnabled { kit.enable() }
                        let g = try itdeon ?? kit.pairGlasses(model: .rayBanMeta)
                        g.powerOn(); g.unfold(); g.don()
                        g.services.camera.setCameraFeed(cameraFacing: .back)   // 폰 뒤 카메라를 안경 카메라처럼
                        return g
                    }.value
                    self.mouiAngyeong = g
                    self.sessionChatgi()
                } catch {
                    self.mal("모의 안경을 만들지 못했습니다. 폰 카메라로 봅니다.")
                    Girok.shared.namgi("meta", ["moui_oryu": "\(error)"])
                    self.ppaegi(malHagi: false)
                }
            }
            return
        }
        sessionChatgi()
    }

    /// 안경이 목록에 나타날 때까지 8초 기다린 뒤 그 안경으로 연결(AI 안경 앱 0.4.2 에서 확인한 방법)
    private func sessionChatgi() {
        sessionBeon += 1
        let beon = sessionBeon
        Task { @MainActor [weak self] in
            var n = 0
            while n < 32 {
                guard let self = self, beon == self.sessionBeon, self.kkiwojim else { return }
                // 처음 6초는 「연결됨」인 안경만 — 목록에 막 나타난 안경은 아직 잇지 못해 곧바로 실패함
                if let id = MetaNun.goreunAngyeong(yeongyeolMan: n < 24) { self.sessionMandeulgi(id); return }
                n += 1
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            guard let self = self, beon == self.sessionBeon, self.kkiwojim else { return }
            Girok.shared.namgi("meta", ["session_oryu": "angyeong_eopseum", "moui": self.mouiJung])
            self.dasiHagi("angyeong_eopseum")
        }
    }

    private static func goreunAngyeong(yeongyeolMan: Bool = false) -> DeviceIdentifier? {
        var ds = Wearables.shared.devices.compactMap { Wearables.shared.deviceForIdentifier($0) }
        if yeongyeolMan { ds = ds.filter { $0.linkState == .connected } }
        func charye(_ d: MWDATCore.Device) -> Int {
            if d.linkState == .connected && d.donState == .donned { return 0 }
            if d.linkState == .connected { return 1 }
            if d.compatibility() == .compatible { return 2 }
            return 3
        }
        return ds.min { charye($0) < charye($1) }?.identifier
    }

    /// 모의 안경을 아주 끔 — 남아 있으면 진짜 안경이 목록에 나오지 않음
    private func mouiKkeugi() {
        mouiAngyeong = nil
        guard MockDeviceKit.shared.isEnabled else { return }
        MockDeviceKit.shared.disable()
        Girok.shared.namgi("meta", ["moui_kkeum": true])
    }

    private func sessionMandeulgi(_ id: DeviceIdentifier) {
        let s: DeviceSession
        do { s = try Wearables.shared.createSession(deviceSelector: SpecificDeviceSelector(device: id)) }
        catch {
            Girok.shared.namgi("meta", ["session_oryu": "\(error)"])
            if !MetaNun.kkokHalOryu(error) { dasiHagi("session"); return }
            jadongMak = true; mal(MetaNun.oryuMal(error)); ppaegi(malHagi: false); return
        }
        session = s
        angyeongId = id
        s.statePublisher.listen { [weak self] st in Task { @MainActor in self?.sessionBakkwim(st) } }.store(in: sessionTok)
        s.errorPublisher.listen { [weak self] e in
            Task { @MainActor in
                Girok.shared.namgi("meta", ["session_e": "\(e)"])
                guard let self = self, self.kkiwojim, self.session === s, MetaNun.kkokHalOryu(e) else { return }
                self.jadongMak = true
                self.mal(MetaNun.oryuMal(e) + " 폰 카메라로 봅니다.")
                self.ppaegi(malHagi: false)
            }
        }.store(in: sessionTok)
        do { try s.start() }
        catch {
            Girok.shared.namgi("meta", ["start_oryu": "\(error)", "dasi": dasiSu])
            // 안경이 아직 덜 이어져 곧바로 실패하면 1초 쉬고 세 번까지 다시 해 봄
            if case DeviceSessionError.noEligibleDevice = error, dasiSu < 3 {
                dasiSu += 1
                sessionTok.clear(); session = nil
                Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    guard let self = self, self.kkiwojim, self.session == nil else { return }
                    self.sessionChatgi()
                }
                return
            }
            if !MetaNun.kkokHalOryu(error) { dasiHagi("start"); return }
            jadongMak = true
            mal(MetaNun.oryuMal(error)); ppaegi(malHagi: false); return
        }
    }

    /// 다시 해 보아도 소용없고 이용자가 손보셔야 하는 까닭인가
    nonisolated static func kkokHalOryu(_ e: any Error) -> Bool {
        guard let d = e as? DeviceSessionError else { return false }
        switch d {
        case .notRegistered, .datAppOnTheGlassesUpdateRequired, .insufficientSDKVersion, .thermalCritical, .thermalEmergency, .batteryCritical, .peakPowerShutdown, .deviceNotWorn: return true
        default: return false
        }
    }

    private func sessionBakkwim(_ st: DeviceSessionState) {
        guard !kkeuneunJung else { return }
        if st == .started && camera == nil {
            if let s = session { danchuDalgi(s); meoriDalgi(s) }
            Task { await self.kameraSijak() }
        } else if st == .stopped {
            Girok.shared.namgi("meta", ["session": "stopped"])
            dasiHagi("session_stopped")   // 14시 44분·18시 20분 안경이 스스로 연결을 끝낸 일
        }
    }

    private func kameraSijak() async {
        guard let s = session else { return }
        do {
            if try await Wearables.shared.checkPermissionStatus(.camera) != .granted {
                mal("안경 카메라 허락을 받으러 메타 AI 앱으로 넘어갑니다. 허락을 누르고 돌아와 주십시오.")
                heorakJung = true
                let r = try await Wearables.shared.requestPermission(.camera)
                heorakJung = false
                guard r == .granted else {
                    mal("안경 카메라 허락을 받지 못했습니다. 메타 AI 앱 설정에서 길눈의 카메라를 허락해 주십시오. 폰 카메라로 봅니다.")
                    ppaegi(malHagi: false); return
                }
            }
        } catch {
            heorakJung = false
            Girok.shared.namgi("meta", ["heorak_oryu": "\(error)"])
            if session === s { dasiHagi("heorak") }
            return   // 15시 48분 메타 AI 앱이 늦게 대답한 일
        }
        // 2.516.6 안경 마이크 — 메타 AI 앱의 마이크 허락이 있어야 함. 한 번만 여쭙고, 안 되면 영상만
        let d = UserDefaults.standard
        var sori = !mouiJung && !soriMakhim && GineungPan.shared.gapEo("meta_sori", 1) >= 1 && Seoljeong.shared.haiGilnun
        if sori, (try? await Wearables.shared.checkPermissionStatus(.microphone)) != .granted {
            if !d.bool(forKey: "gn.metaMaikYeojjum"), UIApplication.shared.applicationState == .active {
                d.set(true, forKey: "gn.metaMaikYeojjum")
                mal("안경 마이크로 하이 길눈을 들으려고 메타 AI 앱으로 넘어갑니다. 마이크를 허락하고 돌아와 주십시오.")
                heorakJung = true
                sori = (try? await Wearables.shared.requestPermission(.microphone)) == .granted
                heorakJung = false
                if !sori { mal("안경 마이크 허락을 받지 못해 폰 마이크로 듣습니다.") }
            } else { sori = false }
        }
        Girok.shared.namgi("meta", ["sori": sori])
        // 글자를 읽어야 하므로 큰 화면, 15장/초(전지·열 아낌)
        let cfg = StreamConfiguration(videoCodec: .raw, audioCodec: sori ? .pcm(sampleRate: .rate16000, numberOfChannels: 1) : nil, resolution: .high, frameRate: 15)
        let cam: MWDATCamera.Camera
        do {
            guard let c = try s.addCamera(config: cfg) else { dasiHagi("camera_eopseum"); return }
            cam = c
        } catch {
            Girok.shared.namgi("meta", ["camera_oryu": "\(error)"])
            dasiHagi("camera"); return
        }
        // 허락을 묻는 사이에 연결을 거두었으면 그만둠
        guard session === s else { cam.stop(); return }
        camera = cam
        cheotJangmyeon = false
        let st = cam.stream
        st.statePublisher.listen { [weak self] v in Task { @MainActor in self?.streamBakkwim(v) } }.store(in: streamTok)
        st.errorPublisher.listen { [weak self] e in Task { @MainActor in self?.streamOryu(e) } }.store(in: streamTok)
        let ci = ciCtx
        let sijya: Double = mouiJung ? 63 : 100
        st.videoFramePublisher.listen { [weak self] frame in
            // 카메라 눈 일꾼은 BGRA 꼴을 읽으므로 다른 꼴이면 바꿔서 넘김
            var pb0: CVPixelBuffer? = CMSampleBufferGetImageBuffer(frame.sampleBuffer)
            if let p = pb0, CVPixelBufferGetPixelFormatType(p) != kCVPixelFormatType_32BGRA { pb0 = MetaNun.bgraRo(p, ci) }
            if pb0 == nil, let im = frame.makeUIImage() { pb0 = MetaNun.pbMandeulgi(im, ci) }
            guard let pb = pb0 else { return }
            MetaNun.sang.jangOm()
            let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb)
            Nun.shared.neoki(pb, bang: w > h ? .right : .up, sijya: sijya)
            MetaNun.tonghwaGori.bonaegi(pb)   // 2.515.0 빌드 5 현장영상해설사 통화에도
            Task { @MainActor in self?.cheotJangmyeonBatgi(w, h) }
        }.store(in: streamTok)
        // 2.515.0 빌드 6 전체 읽기 — 안경이 찍은 또렷한 사진
        st.photoDataPublisher.listen { p in
            JeoncheIlgi.shared.sajinBatgi(p.data)
            KeunNun.shared.sajinBatgi(p.data)     // 2.516.5 고개를 드셨거나 숙이셨을 때 큰 눈이 씀
        }.store(in: streamTok)
        if sori { st.audioFramePublisher.listen { f in MalDeutgi.shared.angyeongSori(f.pcmBuffer) }.store(in: streamTok) }
        st.start()
    }
    private var soriMakhim = false   // 안경 소리 때문에 영상이 멎으면 이번에 켠 동안은 영상만

    /// 전체 읽기가 3초마다 부름 — 안경 장면을 보고 있을 때만
    func sajinJjikgi() {
        // 2.516.10 (이사장님 12-27 21시 19분 「찰칵 소리는 무조건 빼야 돼. 사람들이 불법 사진을 찍는 줄 알고 시비 붙겠어」)
        //   안경 사진은 찍을 때 안경이 찰칵 소리를 내므로 어떤 때도 찍지 않음 — 큰 눈·글 읽기는 소리 없는 영상 장면만 씀
        guard MetaNun.sajinHeorak else { return }
        guard boneunJung, let c = camera else { return }
        if !c.stream.capturePhoto(format: .jpeg) { Girok.shared.namgi("meta", ["sajin": "mot_jjikeum"]) }
    }

    private func cheotJangmyeonBatgi(_ w: Int, _ h: Int) {
        guard !cheotJangmyeon, camera != nil else { return }
        cheotJangmyeon = true
        dasiSu = 0
        boneunJung = true
        meomchum = false
        MetaNun.sang.yeonJung = false
        if !mouiJung { neul = true; UserDefaults.standard.set(changNaom, forKey: MetaNun.changKey) }
        Girok.shared.namgi("meta", ["cheot_jangmyeon": true, "moui": mouiJung, "w": w, "h": h, "geollin": Int(Date().timeIntervalSince(sijakT)), "dasi": jikim.dasiSu, "chang": changNaom])
        mal((mouiJung ? "모의 안경" : "안경") + "으로 봅니다.")
    }

    private func streamBakkwim(_ v: StreamState) {
        guard !kkeuneunJung else { return }
        Girok.shared.namgi("meta", ["stream": "\(v)"])   // 18시 7분 장면이 멎은 까닭을 기록에서 알 수 없던 일
        if keunSajinGidarim { return }   // 2.516.5 큰 사진 때문에 우리가 멈춘 것
        switch v {
        case .paused:
            guard boneunJung, !meomchum else { return }
            meomchum = true
            MetaNun.sang.yeonJung = true
            mal("안경 카메라가 잠깐 멈췄습니다. 곧 저절로 다시 봅니다.")
        case .streaming:
            guard meomchum else { return }
            meomchum = false
            MetaNun.sang.yeonJung = false
            MetaNun.sang.jangOm()   // 멈춘 동안의 묵은 시간을 끊김으로 잘못 세지 않게
            mal("안경으로 다시 봅니다.")
        case .stopped: if boneunJung { dasiHagi("stream_stopped") }
        default: break
        }
    }

    private func streamOryu(_ e: StreamError) {
        Girok.shared.namgi("meta", ["stream_e": "\(e)"])
        if case .audioStreamingError = e { soriMakhim = true; dasiHagi("audio"); return }   // 2.516.6 소리를 빼고 다시 연결
        if case .photoCaptureFailed = e { return }   // 2.516.5 사진 한 장을 못 찍은 것 — 영상 장면으로 봄
        switch e {
        case .permissionDenied: jadongMak = true; mal("안경 카메라 허락이 없습니다. 메타 AI 앱에서 길눈의 카메라를 허락해 주십시오. 폰 카메라로 봅니다."); ppaegi(malHagi: false)
        case .localNetworkPermissionDenied:
            jadongMak = true
            mal("아이폰이 길눈의 로컬 네트워크를 막아 두어 안경 영상을 받지 못합니다. 아이폰 설정, 앱, 길눈에서 로컬 네트워크를 켜 주십시오. 폰 카메라로 봅니다.")
            ppaegi(malHagi: false)
        case .deviceNotConnected: dasiHagi("deviceNotConnected")   // 알고도 남은 30초를 기다리던 것을 곧바로 다시
        case .hingesClosed: jadongMak = true; mal("안경 다리가 접혀 폰 카메라로 봅니다. 다리를 펴고 다시 쓰시면 저절로 연결합니다."); ppaegi(malHagi: false)
        case .thermalHot: jadongMak = true; mal("안경이 뜨거워 폰 카메라로 봅니다. 벗어서 식힌 뒤 다시 쓰시면 저절로 연결합니다."); ppaegi(malHagi: false)
        case .batteryLow: jadongMak = true; mal("안경 전지가 모자라 폰 카메라로 봅니다. 충전해 주십시오."); ppaegi(malHagi: false)
        default:
            // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 12-23 14시 13분·14분·18분 오류가 났지만 장면은 이어졌음 — 4초 뒤에도 장면이 들어오면 말하지 않음
            //   2.515.0 빌드 7 장면이 정말 멎었는지는 1초마다 보는 지킴이가 정함
            break
        }
    }

    /// 눈이 안경을 내려놓을 때(카메라 눈을 끄거나 폰 카메라로 돌아올 때) — 연결을 모두 닫음
    private func dakki() {
        kkeuneunJung = true
        sessionBeon += 1
        inputTask?.cancel(); inputTask = nil
        motionTask?.cancel(); motionTask = nil
        keunSajinJung = false; keunTok.clear(); keunDoraT = .distantPast; siseonBeon += 1
        if siseonJigeum != 0 { siseonJigeum = 0; Nun.shared.siseon(0) }
        danchuTok.clear()
        motion?.stop()
        if inputs != nil { try? session?.removeInputs() }
        if motion != nil { try? session?.removeMotion() }
        inputs = nil; motion = nil
        MetaNun.meoriGori.noki(nil)
        MetaNun.meoriSem.biugi()
        if !Nun.shared.meolliGojeong { Nun.shared.meolliPulgi() }
        streamTok.clear()
        camera?.stop(); camera = nil
        session?.stop()
        sessionTok.clear(); session = nil
        boneunJung = false
        meomchum = false
        dasiDaegi = false
        angyeongId = nil
        if mouiJung { if let g = mouiAngyeong { g.doff(); g.fold(); g.powerOff() }; mouiKkeugi() }
        mouiJung = false
        kkeuneunJung = false
        Girok.shared.namgi("meta", ["dakki": true])
    }

    private func mal(_ t: String) { SoriEngine.shared.kkokMal(t) }

    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 고개를 드시면 멀리, 내리시면 가까이(카메라 눈 화면에서 끌 수 있음)
    nonisolated static let meoriKey = "gn.meoriMeolli"
    private func meoriBakkwim(_ s: Int) {
        guard boneunJung, UserDefaults.standard.object(forKey: MetaNun.meoriKey) as? Bool ?? true,
              !JeoncheIlgi.shared.jongyong, !GongganBogi.shared.jongyong else { return }
        siseonJigeum = s
        Nun.shared.siseon(s)
        if s != 0 { sajinJjikgi() }   // 2.516.5 영상보다 또렷한 사진 한 장(영상은 그대로 이어짐)
        siseonBeon += 1
        guard s > 0 else { if keunSajinJung { keunSajinKkeut("goge") }; return }
        let beon = siseonBeon
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard let self, beon == self.siseonBeon, self.siseonJigeum > 0 else { return }
            self.keunSajin()
        }
    }

    // MARK: 2.516.5 (261226, 이사장님 17시 31분 승인) 가장 센 눈 — 안경의 가장 큰 사진(3024×4032, 영상의 13배)
    //   찍는 동안 영상을 멈춰야 해서, 걸음을 멈추고 고개를 3초 넘게 들고 계실 때만. 1분에 한 번까지, 두 번 안 되면 이번에 쓰시는 동안은 그만둠
    //   걷기 시작하시거나 고개를 내리시면 곧바로 그만두고 영상으로 돌아감. 메타의 시험 기능이라 스토어에 내는 판에는 넣지 못함
    private var siseonJigeum = 0
    private var siseonBeon = 0
    private var keunSajinJung = false
    private var keunSajinCheong = false
    private var keunSajinT = Date.distantPast
    private var keunSajinMot = 0
    private var keunSajinBeon = 0
    private let keunTok = ListenerTokenBag()

    /// 2.516.10 안경 사진(찰칵 소리)을 찍어도 되는가 — 이사장님 말씀으로 늘 아니오
    static let sajinHeorak = false

    private func keunSajin() {
        guard MetaNun.sajinHeorak else { return }   // 2.516.10 찰칵 소리 빼기(위 sajinJjikgi 참조)
        guard boneunJung, !mouiJung, !meomchum, !keunSajinJung, keunSajinMot < 2, let c = camera,
              GineungPan.shared.gapEo("keun_sajin", 1) >= 1, KeunNun.shared.kyeojim,
              Date().timeIntervalSince(keunSajinT) > 60, !NunModeu.shared.umjigineunJung, !MetaNun.tonghwaGori.itda else { return }
        keunSajinJung = true; keunSajinCheong = false; keunSajinT = Date(); keunSajinBeon += 1
        MetaNun.sang.yeonJung = true
        let beon = keunSajinBeon
        Girok.shared.namgi("meta", ["keun_sajin": "sijak"])
        c.photo.photoDataPublisher.listen { [weak self] p in
            Task { @MainActor in
                guard let self, self.keunSajinJung, beon == self.keunSajinBeon else { return }
                Girok.shared.namgi("meta", ["keun_sajin": "wasseum", "kb": p.imageData.count / 1024, "ms": Int(Date().timeIntervalSince(self.keunSajinT) * 1000)])
                KeunNun.shared.sajinBatgi(p.imageData, keun: true)
                self.keunSajinMot = 0
                self.keunSajinKkeut("doem")
            }
        }.store(in: keunTok)
        c.photo.errorPublisher.listen { [weak self] e in
            Task { @MainActor in
                guard let self, self.keunSajinJung, beon == self.keunSajinBeon else { return }
                self.keunSajinMot += 1
                self.keunSajinKkeut("oryu \(e)")
            }
        }.store(in: keunTok)
        c.photo.statePublisher.listen { [weak self] v in
            Task { @MainActor in
                guard let self, self.keunSajinJung, beon == self.keunSajinBeon, !self.keunSajinCheong else { return }
                if case .started = v { self.keunSajinCheong = true; self.camera?.photo.capturePhoto(resolution: .full, quality: .medium) }
            }
        }.store(in: keunTok)
        c.stream.stop()
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 900_000_000)          // 카메라가 놓일 때까지(메타 개발자 자료: 멈춘 뒤 0.75초)
            guard let self, self.keunSajinJung, beon == self.keunSajinBeon else { return }
            self.camera?.photo.start()
            for _ in 0..<80 {                                        // 16초 안에 안 오거나 걷기 시작하시면 그만둠
                try? await Task.sleep(nanoseconds: 200_000_000)
                guard self.keunSajinJung, beon == self.keunSajinBeon else { return }
                if NunModeu.shared.umjigineunJung { self.keunSajinKkeut("georeum"); return }
            }
            self.keunSajinMot += 1
            self.keunSajinKkeut("neujeum")
        }
    }

    /// 사진을 마치고(또는 그만두고) 영상으로 돌아감. 5초 안에 장면이 돌아오지 않으면 연결을 새로 함
    private func keunSajinKkeut(_ iyu: String) {
        guard keunSajinJung else { return }
        keunSajinJung = false
        keunTok.clear()
        Girok.shared.namgi("meta", ["keun_sajin": "kkeut", "iyu": String(iyu.prefix(80))])
        guard let c = camera else { return }
        c.photo.stop()
        keunDoraT = Date()
        let beon = sessionBeon
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard let self, beon == self.sessionBeon, let c = self.camera else { return }
            c.stream.start()
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            guard beon == self.sessionBeon, self.boneunJung, !self.keunSajinJung else { return }
            self.keunDoraT = .distantPast
            if MetaNun.sang.jinan > 4 { self.keunSajinMot = 9; self.dasiHagi("keun_sajin") } else { MetaNun.sang.yeonJung = false }
        }
    }
    private var keunDoraT = Date.distantPast
    /// 큰 사진을 찍는 중이거나 막 영상으로 돌아가는 중 — 이동안 장면이 없는 것은 끊긴 것이 아님
    private var keunSajinGidarim: Bool { keunSajinJung || Date().timeIntervalSince(keunDoraT) < 6 }

    // MARK: 2.515.0 빌드 5 안경 단추 — 찍기 단추 짧게: 보이는 거 읽기, 두 번: 지금 어디, 길게: 영상통화(현장영상해설사)

    private func danchuDalgi(_ s: DeviceSession) {
        guard inputs == nil else { return }
        do {
            // 옆면 두드리기는 메타가 카메라 멈춤·다시 보기로 쓰므로 받지 않고, 찍기 단추와 동작 단추만 받음
            guard let i = try s.addInputs(configuration: InputsConfiguration(sources: [.captureButton, .actionButton], consumeBack: false)) else {
                Girok.shared.namgi("meta", ["danchu": "eopseum"]); return
            }
            inputs = i
            i.errorPublisher.listen { e in Task { @MainActor in Girok.shared.namgi("meta", ["danchu_oryu": "\(e)"]) } }.store(in: danchuTok)
            let ev = i.events
            inputTask = Task { @MainActor [weak self] in
                for await e in ev { self?.danchuBatgi(e) }
            }
            Girok.shared.namgi("meta", ["danchu": "dalm"])
        } catch {
            // 시험 기능 허락이 없는 폰(일반 출시판)에서는 조용히 넘어감
            Girok.shared.namgi("meta", ["danchu_oryu": "\(error)"])
        }
    }

    private func danchuBatgi(_ e: InputEvent) {
        var mal: String?
        switch e {
        case .capture(let p, _, _):
            switch p {
            case .shortPress: mal = "보이는 거 읽어 줘"
            case .doublePress: mal = "지금 여기 어디야"
            case .hold: mal = "보아드림 불러 줘"
            }
        case .button(_, _, _): mal = "보이는 거 읽어 줘"
        default: break
        }
        Girok.shared.namgi("meta", ["danchu_nurum": String("\(e)".prefix(40))])
        guard let m = mal else { return }
        SoriEngine.shared.sori(.deutgi)
        MalHagi.shared.bakkatCheori(m) { _ in }
    }

    // MARK: 2.515.0 빌드 5 머리 방향 — 우선 기록에 남겨 폰 방향과 견주고(실제 걸음으로 맞춘 뒤 점지도 걷기에 씀)

    private func meoriDalgi(_ s: DeviceSession) {
        guard motion == nil else { return }
        do {
            guard let m = try s.addMotion(configuration: MotionConfiguration(samplingRate: .hz10)) else {
                Girok.shared.namgi("meta", ["meori": "eopseum"]); return
            }
            motion = m
            m.errorPublisher.listen { e in Task { @MainActor in Girok.shared.namgi("meta", ["meori_oryu": "\(e)"]) } }.store(in: danchuTok)
            let smp = m.samples
            motionTask = Task.detached(priority: .utility) {
                var cheot = true
                var nal = true
                var su = 0
                for await x in smp {
                    // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 12-23 14시 9분 진짜 안경은 합친 방향(orientation)이 오지 않은 것으로 보임 — 가속도와 회전만으로 고개와 몸 돌림을 잼
                    if nal {
                        nal = false
                        let a0 = x.accelerometer.map { "\(Int($0.x * 10)),\(Int($0.y * 10)),\(Int($0.z * 10))" } ?? "eopseum"
                        let r0 = "\(x.source)", h0 = x.gyroscope != nil, b0 = x.orientation != nil
                        Task { @MainActor in Girok.shared.namgi("meta", ["meori_nal": a0, "source": r0, "hoejeon": h0, "banghyang": b0]) }
                    }
                    su += 1
                    if su % 300 == 0 {   // 2.516.6 30초마다 고개를 가장 숙이고 든 각도 — 기준을 맞추려고
                        let b = MetaNun.meoriSem.beomIlgi()
                        Task { @MainActor in Girok.shared.namgi("meori_beom", ["sugim": b.0, "deum": b.1]) }
                    }
                    if x.source == .glasses, let a = x.accelerometer {
                        let g = x.gyroscope.map { (Double($0.x), Double($0.y), Double($0.z)) }
                        if let d = MetaNun.meoriSem.neoki((Double(a.x), Double(a.y), Double(a.z)), g, Double(x.timestampNs) / 1e9) {
                            Task { @MainActor in MetaNun.shared.meoriBakkwim(d) }
                        }
                    }
                    guard x.source == .glasses, let q = x.orientation else { continue }
                    let (w, qx, qy, qz) = (Double(q.w), Double(q.x), Double(q.y), Double(q.z))
                    let yaw = atan2(2 * (w * qz + qx * qy), 1 - 2 * (qy * qy + qz * qz)) * 180 / .pi
                    MetaNun.meoriGori.noki(-yaw)
                    if cheot {
                        cheot = false
                        let r = "\(Int(w * 100)),\(Int(qx * 100)),\(Int(qy * 100)),\(Int(qz * 100))"
                        Task { @MainActor in Girok.shared.namgi("meta", ["meori_cheot": r, "yaw": Int(yaw)]) }
                    }
                }
            }
            m.start()
            Girok.shared.namgi("meta", ["meori": "dalm"])
        } catch {
            Girok.shared.namgi("meta", ["meori_oryu": "\(error)"])
        }
    }

    /// 2.515.0 빌드 5 — 안경이 지금 어떤지 한 번에
    func sangtaeMal() -> String {
        junbi()
        var m: [String] = []
        switch Wearables.shared.registrationState {
        case .registered: m.append("길눈은 메타 AI 앱에 등록되어 있습니다.")
        case .registering: m.append("메타 AI 앱에 등록하는 중입니다.")
        default: m.append("길눈이 아직 메타 AI 앱에 등록되지 않았습니다. 메타 안경 켜 줘라고 하시면 등록부터 합니다.")
        }
        let ds = Wearables.shared.devices.compactMap { Wearables.shared.deviceForIdentifier($0) }
        if ds.isEmpty { m.append("짝지어진 메타 안경이 보이지 않습니다.") }
        else if ds.contains(where: { $0.linkState == .connected && $0.donState == .donned }) { m.append("안경이 폰과 이어져 있고, 쓰고 계십니다.") }
        else if ds.contains(where: { $0.linkState == .connected }) { m.append("안경이 폰과 이어져 있지만, 쓰고 계시지 않거나 다리가 접혀 있습니다.") }
        if let b = ds.first(where: { $0.linkState == .connected })?.batteryLevel { m.append("안경 전지는 \(b)퍼센트 남았습니다.") }
        else { m.append("안경이 폰과 이어져 있지 않습니다. 안경을 켜서 써 주십시오.") }
        if boneunJung { m.append((mouiJung ? "모의 안경" : "안경") + " 카메라로 보고 있습니다.") }
        else if kkiwojim { m.append("안경 카메라를 켜는 중입니다.") }
        else { m.append("안경 카메라는 꺼져 있습니다.") }
        if MetaNun.tonghwaGori.itda { m.append("현장영상해설사 통화에 안경 장면을 보내고 있습니다.") }
        return m.joined(separator: " ")
    }

    nonisolated static func oryuMal(_ e: any Error) -> String {
        guard let d = e as? DeviceSessionError else { return "안경과 연결하지 못했습니다. 안경을 켜서 쓰고 다리를 편 뒤 다시 눌러 주십시오." }
        switch d {
        case .deviceNotWorn: return "안경을 쓰고 계시지 않습니다. 안경을 쓰신 뒤 다시 말씀해 주십시오."
        case .noEligibleDevice: return "쓸 수 있는 안경을 찾지 못했습니다. 안경을 켜서 쓰고 다리를 편 뒤, 메타 AI 앱에 안경이 짝지어져 있는지 확인해 주십시오."
        case .notRegistered: return "길눈이 아직 안경에 등록되지 않았습니다. 「메타 안경으로 보기」를 다시 누르시면 메타 AI 앱으로 넘어가 등록합니다."
        // 2.515.0 빌드 5 (이사장님 261222 17시 30분 시험에서 이 오류로 막힘) 무엇을 어디서 누르는지 그대로 말함
        case .datAppOnTheGlassesUpdateRequired: return "안경 쪽에 길눈과 이어 주는 메타 도구를 깔아야 합니다. 안경을 쓰고 다리를 편 채로, 메타 AI 앱의 설정, 앱 정보로 가서 개발자 모드 아래의 설치 단추를 눌러 주십시오. 설치가 끝나면 메타 안경 켜 줘라고 다시 말씀해 주십시오. 그래도 같으면 메타 AI 앱에서 안경 소프트웨어 업데이트를 해 주십시오."
        case .insufficientSDKVersion: return "메타 AI 앱, 안경, 길눈의 판이 서로 맞지 않습니다. 메타 AI 앱과 안경을 업데이트해 주십시오."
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

    nonisolated static func bgraRo(_ p: CVPixelBuffer, _ ctx: CIContext) -> CVPixelBuffer? {
        let w = CVPixelBufferGetWidth(p), h = CVPixelBufferGetHeight(p)
        var pb: CVPixelBuffer?
        let at = [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary
        guard CVPixelBufferCreate(kCFAllocatorDefault, w, h, kCVPixelFormatType_32BGRA, at, &pb) == kCVReturnSuccess, let o = pb else { return nil }
        ctx.render(CIImage(cvPixelBuffer: p), to: o)
        return o
    }

    nonisolated static func pbMandeulgi(_ im: UIImage, _ ctx: CIContext) -> CVPixelBuffer? {
        guard let cg = im.cgImage else { return nil }
        var pb: CVPixelBuffer?
        let at = [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary
        guard CVPixelBufferCreate(kCFAllocatorDefault, cg.width, cg.height, kCVPixelFormatType_32BGRA, at, &pb) == kCVReturnSuccess, let p = pb else { return nil }
        ctx.render(CIImage(cgImage: cg), to: p)
        return p
    }
}

/// 2.515.0 빌드 7 — 여러 줄에서 읽는 안경 형편
final class MetaSang: @unchecked Sendable {
    private let jamgeum = NSLock()
    private var yj = false
    private var jt = Date.distantPast
    /// 안경에 연결하는 중이거나 안경이 잠깐 멈춤 — 카메라 눈 지킴이가 「장면이 들어오지 않습니다」 하지 않게
    var yeonJung: Bool { get { jamgeum.lock(); defer { jamgeum.unlock() }; return yj } set { jamgeum.lock(); yj = newValue; jamgeum.unlock() } }
    func jangOm() { jamgeum.lock(); jt = Date(); jamgeum.unlock() }
    var jinan: Double { jamgeum.lock(); defer { jamgeum.unlock() }; return Date().timeIntervalSince(jt) }
}

/// 2.515.0 빌드 7 — 안경과 처음 한 번 짝을 맞추는 숫자
struct MetaJjak: Identifiable {
    let handle: WiFiAwarePairingHandle
    var id: DeviceIdentifier { handle.deviceIdentifier }
    /// 숫자를 하나씩 띄어 읽게
    var sutjaMal: String { String(handle.pairingCode).map { String($0) }.joined(separator: ", ") }
}

struct MetaJjakView: View {
    let jjak: MetaJjak
    @State private var gidarim = false
    var body: some View {
        VStack(spacing: 24) {
            Text("안경과 짝 맞추기").font(.title2.weight(.bold)).accessibilityAddTraits(.isHeader)
            Text("처음 한 번만 합니다. 숫자를 넣으라는 창이 나오면 이 숫자를 넣어 주십시오.").font(.title3)
            Text(jjak.sutjaMal).font(.largeTitle.weight(.bold)).accessibilityLabel("숫자 " + jjak.sutjaMal)
            Button("숫자 다시 듣기") { SoriEngine.shared.kkokMal("숫자는 \(jjak.sutjaMal)입니다.") }.buttonStyle(KeunDanchu())
            if gidarim { Text("짝을 맞추는 중입니다.").font(.title3) }
            else {
                Button("계속") { gidarim = true; jjak.handle.confirm() }.buttonStyle(KeunDanchu())
                Button("이번에는 예전 방식으로 연결") { jjak.handle.cancel() }.buttonStyle(KeunDanchu())
            }
        }
        .padding(24)
    }
}
struct MetaJjakChang: ViewModifier {
    @ObservedObject private var m = MetaNun.shared
    func body(content: Content) -> some View { content.sheet(item: $m.jjak) { MetaJjakView(jjak: $0) } }
}

// MARK: - 카메라 눈 화면에 붙는 단추

struct MetaNunDanchu: View {
    @ObservedObject private var m = MetaNun.shared
    @AppStorage(MetaNun.meoriKey) private var meoriMeolli = true
    var body: some View {
        Text("안경 카메라").font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
        Toggle(isOn: $meoriMeolli) { Text("고개를 들면 먼 곳, 숙이면 발밑과 손 쪽 보기").font(.title3.weight(.semibold)) }
            .padding(.horizontal, 4).frame(minHeight: 60)
        if m.kkiwojim {
            Button(m.mouiJung ? "모의 안경 끄기 — 폰 카메라로 돌아가기" : "메타 안경 끄기 — 폰 카메라로 돌아가기") { m.kkeuda() }
                .buttonStyle(KeunDanchu())
        } else {
            Button("메타 안경으로 보기 — 안경 카메라를 눈으로") { m.yeongyeol(moui: false) }
                .buttonStyle(KeunDanchu())
            if MetaNun.sihumPon {
                Button("모의 안경으로 시험 — 폰 뒤 카메라를 안경처럼") { m.yeongyeol(moui: true) }
                    .buttonStyle(KeunDanchu())
            }
        }
    }
}
/// 안경 장면을 통화로 넘기는 고리 — 안경 장면은 메타 도구의 줄에서 오므로 자물쇠로 지킴
final class TonghwaGori: @unchecked Sendable {
    private let jamgeum = NSLock()
    private var batgi: ((CVPixelBuffer) -> Void)?
    var itda: Bool { jamgeum.lock(); defer { jamgeum.unlock() }; return batgi != nil }
    func noki(_ b: ((CVPixelBuffer) -> Void)?) { jamgeum.lock(); batgi = b; jamgeum.unlock() }
    func bonaegi(_ pb: CVPixelBuffer) { jamgeum.lock(); let b = batgi; jamgeum.unlock(); b?(pb) }
}
/// 안경 머리 방향을 다른 줄(점지도 걷기)에서 읽게 하는 자리
final class MeoriGori: @unchecked Sendable {
    private let jamgeum = NSLock()
    private var gak: Double?
    private var ttae = Date.distantPast
    func noki(_ g: Double?) { jamgeum.lock(); gak = g; ttae = Date(); jamgeum.unlock() }
    /// 2초 안의 값만
    var jigeum: Double? { jamgeum.lock(); defer { jamgeum.unlock() }; return Date().timeIntervalSince(ttae) < 2 ? gak : nil }
}
#endif
