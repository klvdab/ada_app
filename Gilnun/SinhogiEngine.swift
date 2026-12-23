// 음향신호기 — 경찰청 「시각장애인용 음향신호기 규격서」(2022.4) Ⅶ 부가장치 공용 프로토콜로 폰이 블루투스로 울립니다.
// 앱 2.6.0 (빌드 260928-8) — 옛 껍데기 앱(1.x, 260927-3·260927-9)에서 이사장님이 승인하신 방식을 새 앱의 알맹이로 옮김.
//   · 건널목 앞에서 폰을 꺼내 단추를 찾게 하지 않음 — 길눈이 켜져 있으면 둘레의 음향신호기를 늘 살피고 스스로 울림(처음부터 켜짐, 설정에서 끔)
//   · 가까이(세기 -80 이상) 잡히면 "위치 안내" 한 번, 그 앞에 4초 넘게 머무르면(-65 이상) "신호 안내" 한 번, 같은 신호기에는 3분에 한 번
//   · 자동으로 울릴 때 길눈은 말하지 않고 짧게 진동만(신호기가 소리를 냄)
//   · 보행신호 음성안내 장치(이름 KPOL01)가 잡히면 "음성안내 장치가 있는 횡단보도 앞입니다"를 5분에 한 번
//   · 손으로 울리기: 워치 단추, 이어폰 재생 단추(신호기 앞일 때), 말로 하기, 길 찾기 첫 화면의 그 밖에 펼치기
//   · 음향신호기 찾기: 가까워질수록 확신음이 빨라짐, 바로 앞이면 알리고 위치 안내를 울림
// 규격: 이름 "AHG001", 서비스 0003cdd0-0000-1000-8000-00805f9b0131, 명령 0x31 0x00 (1 위치안내 / 2 신호안내 / 3 설치 위치 음성안내),
//       답 0x32 0x00 (아래 네 비트가 0 이면 받음)
// 폰이 잠겨 주머니에 있을 때는 아이폰 규칙상 공용 서비스 번호를 광고에 싣는 신호기만 잡힙니다.
import Foundation
import CoreBluetooth
import CoreLocation
import UIKit
import Combine
import CryptoKit

final class SinhogiEngine: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    static let shared = SinhogiEngine()

    static let serviceUUID = CBUUID(string: "0003cdd0-0000-1000-8000-00805f9b0131")
    static let charA = CBUUID(string: "0003cdd1-0000-1000-8000-00805f9b0131")
    static let charB = CBUUID(string: "0003cdd2-0000-1000-8000-00805f9b0131")
    static let apMal = "AHG001"
    static let bojaApMal = "KPOL01"

    typealias Done = (Bool, String) -> Void

    private var central: CBCentralManager?
    private var junbiDoemyeon: (() -> Void)?
    private var pending: (cmd: UInt8, jadong: Bool, done: Done)?
    private var chajeun: [UUID: (p: CBPeripheral, rssi: Int, ttae: Date)] = [:]
    private var target: CBPeripheral?
    private var chatgiSigye: Timer?
    private var hanSigye: Timer?
    private var jadongOn = false
    private var dwi = false
    private var lastWichi: [UUID: Date] = [:]
    // 2.503.0 (261209 대클, 이사장님 승인 「1」 11시 38분) 신호기가 거절하면 그 신호기에는 10분 동안 저절로 다시 보내지 않음(손으로 울리기는 그대로, 안드로이드와 같음)
    private var geojeol: [UUID: Date] = [:]
    // 2.504.0 (261210 대클, 이사장님 승인 「1」 9시 16분) 저절로 울리기가 같은 신호기에 거듭 붙지 못하면(세 번) 그 신호기는 1시간 쉼 — 걸어서 50미터 넘게 옮기면 바로 풂(안드로이드와 같음). 손으로 울리기는 그대로
    private var kkeunkimSu: [UUID: Int] = [:]
    private var kkeunkimSwim: [UUID: (kkaji: Date, lat: Double?, lon: Double?)] = [:]
    static let geojeolMal = "음향신호기가 요청을 거절했습니다. 잠시 뒤 다시 해 주십시오."
    private var lastSinho: [UUID: Date] = [:]
    private var gakkaSince: [UUID: Date] = [:]
    private var lastBoja: [UUID: Date] = [:]
    private var girokHan = Set<UUID>()   // 2.38.0 잡힌 기기 기록 — 앱을 켤 때마다 기기 하나에 한 번
    private var ssak = Set<AnyCancellable>()

    // 찾기(이끌기)
    @Published private(set) var chatneunJung = false   // 2.73.0 첫 화면 단추 글자가 따라 바뀌게
    private var chatgiSijak = Date()
    private var chatgiSori = Date.distantPast
    private var eopdaMal = false

    private var salpim: Bool { jadongOn || chatneunJung || pending != nil || salpigiJung }

    // MARK: 세우기

    func sijak() {
        // 자봉 2.40.0 (261127, 이사장님 지시 11-26 「자봉앱이든 길눈 앱이든 두 앱 모두는 항상 음향신호기를 울리는 것을 기본으로」) 자봉도 음향신호기를 씀(2.36.0의 막음을 풂)
        // (옛 막음: 자봉 2.36.0 (261103-I30, 이사장님 승인 2026-11-03 「2」) 자봉은 블루투스를 쓰지 않음 — 앱스토어 심사 지침 2.1(블루투스 시연 영상 요구) 풀기
        dwi = UIApplication.shared.applicationState == .background   // 2.12.0 잠긴 채 켜졌으면 처음부터 뒤 살피기로
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.dwi = true
            self?.dasiSalpim()
        }
        nc.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.dwi = false
            self?.dasiSalpim()
        }
        if Seoljeong.shared.sinhogiJadong { jadongKyeogi(true) }
        Seoljeong.shared.$sinhogiJadong
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] on in self?.jadongKyeogi(on) }
            .store(in: &ssak)
    }

    /// 자동 울리기 켜기/끄기(설정)
    func jadongKyeogi(_ on: Bool) {
        // 자봉 2.40.0 자봉도 음향신호기 자동 울리기를 씀
        DispatchQueue.main.async {
            self.jadongOn = on
            if on { self.withCentral { self.dasiSalpim() } } else { self.dasiSalpim() }
            Girok.shared.namgi("sinhogi_jadong", ["on": on])
        }
    }

    /// 이어폰·워치 재생 단추를 음향신호기 앞에서 눌렀는가 — 5초 안에 세기 -75 이상으로 잡힌 것이 있으면 참
    func apeIssna() -> Bool {
        let n = Date()
        return chajeun.values.contains { n.timeIntervalSince($0.ttae) < 5 && $0.rssi >= -75 }
    }

    /// 손으로 울리기 — 결과를 말하고, 진동하고, 워치에도 알림
    func ulligi(_ cmd: UInt8) {
        Girok.shared.namgi("sinhogi_son", ["cmd": Int(cmd)])
        // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 블루투스가 꺼졌거나 허락이 없으면 9초 기다리지 않고 바로 알림
        DispatchQueue.main.async {
            if let m = self.makimMal() {
                SoriEngine.shared.mal(m, .annae)
                Jindong.hagi("long")
                WatchLink.shared.sinhogiDap(false, m)
                return
            }
            self.bonaegi(cmd) { ok, mal in
                SoriEngine.shared.mal(mal, .annae)
                Jindong.hagi(ok ? "arrive" : "long")
                WatchLink.shared.sinhogiDap(ok, mal)
            }
        }
    }

    /// 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16)
    ///   블루투스 상태를 먼저 살핌 — 꺼짐·허락 없음·지원 안 함이면 드릴 말, 쓸 수 있거나 아직 모르면(켜지는 중) nil
    ///   자동 울리기가 앱을 켤 때 부품을 미리 만들어 두어 상태 바뀜 알림이 다시 오지 않으므로, 누를 때마다 여기서 살핌
    func makimMal() -> String? {
        // 자봉 2.40.0 자봉도 음향신호기를 씀(2.36.0의 「자봉은 블루투스를 쓰지 않습니다」를 뺌)   // 자봉 2.36.0 (261103-I30, 이사장님 승인 2026-11-03 「2」)
        if CBManager.authorization == .denied || CBManager.authorization == .restricted {
            return "음향신호기를 찾으려면 블루투스 허락이 필요합니다. 아이폰 설정의 \(Seoljeong.jabongApp ? "자봉" : "길눈")에서 블루투스를 켜 주십시오."
        }
        guard let c = central else { return nil }
        switch c.state {
        case .poweredOff: return "블루투스가 꺼져 있습니다. 제어 센터에서 블루투스를 켜신 뒤 다시 눌러 주십시오."
        case .unauthorized: return "음향신호기를 찾으려면 블루투스 허락이 필요합니다. 아이폰 설정의 \(Seoljeong.jabongApp ? "자봉" : "길눈")에서 블루투스를 켜 주십시오."
        case .unsupported: return "이 폰은 블루투스를 쓸 수 없습니다."
        default: return nil
        }
    }

    private func withCentral(_ go: @escaping () -> Void) {
        // 자봉 2.40.0 자봉에서도 블루투스 부품을 만듦
        if central == nil { central = CBCentralManager(delegate: self, queue: .main) }
        if central?.state == .poweredOn { go() } else { junbiDoemyeon = go }
    }

    /// 살피기를 지금 형편에 맞춰 다시 — 앞에서는 모든 기기를, 뒤(잠김)에서는 공용 서비스 번호만
    private func dasiSalpim() {
        guard let c = central, c.state == .poweredOn else { return }
        c.stopScan()
        guard salpim else { return }
        if dwi {
            c.scanForPeripherals(withServices: [SinhogiEngine.serviceUUID], options: nil)
        } else {
            c.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
            swimSigyeKyeogi()
        }
    }

    /// 2.504.0 (이사장님 승인 2026-12-09 20시 39분 「1」 폰 버벅거림 줄이기) 앞에서 모든 블루투스 기기를 쉬지 않고 훑으면 CPU를 쓰고 블루투스 이어폰 소리가 끊김 —
    ///   둘레 15초 안에 신호기·보행 안내 장치가 잡혔거나 요청·찾기·살피기 중이면 쉬지 않고, 아니면 12초 가운데 4초만 훑음
    private var swimSigye: Timer?
    private var swimCha = 0
    private var majimakBom = Date.distantPast
    private func swimSigyeKyeogi() {
        guard swimSigye == nil else { return }
        swimSigye = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in
            guard let self = self, let c = self.central, c.state == .poweredOn else { return }
            guard self.salpim, !self.dwi else { self.swimSigye?.invalidate(); self.swimSigye = nil; return }
            let bappeum = self.pending != nil || self.chatneunJung || self.salpigiJung || Date().timeIntervalSince(self.majimakBom) < 15
            self.swimCha = (self.swimCha + 1) % 3
            let hunneunda = bappeum || self.swimCha == 0
            if hunneunda && !c.isScanning {
                c.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
            } else if !hunneunda && c.isScanning {
                c.stopScan()
            }
        }
    }

    // MARK: 보내기

    private func bonaegi(_ cmd: UInt8, done: @escaping Done) {
        DispatchQueue.main.async {
            if self.pending != nil { done(false, "앞의 요청을 처리하는 중입니다. 잠시 뒤 다시 해 주십시오."); return }
            self.pending = (cmd, false, done)
            self.withCentral {
                self.chajeun = self.chajeun.filter { Date().timeIntervalSince($0.value.ttae) < 3 }
                self.dasiSalpim()
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { self.goruGoBuchigi() }
            }
            self.hanSigye?.invalidate()
            self.hanSigye = Timer.scheduledTimer(withTimeInterval: 9, repeats: false) { [weak self] _ in
                self?.maechim(false, "음향신호기의 답이 없습니다. 가까이 가서 다시 해 주십시오.")
            }
        }
    }

    private func jadongBonaegi(_ cmd: UInt8, _ p: CBPeripheral) {
        guard pending == nil else { return }
        let id = p.identifier
        pending = (cmd, true, { [weak self] ok, mal in
            if ok { Jindong.hagi("short"); self?.geojeol[id] = nil; self?.kkeunkimSu[id] = nil }
            else if mal == SinhogiEngine.geojeolMal {
                self?.geojeol[id] = Date()
                Girok.shared.namgi("sinhogi_geojeol_swim", ["bun": 10])
            } else if let s = self {
                let su = (s.kkeunkimSu[id] ?? 0) + 1
                s.kkeunkimSu[id] = su
                if su >= 3 {
                    let j = WichiEngine.shared.jigeum
                    s.kkeunkimSwim[id] = (Date().addingTimeInterval(3600), j?.lat, j?.lon)
                    Girok.shared.namgi("sinhogi_swim", ["bun": 60, "su": su])
                }
            }
        })
        target = p
        p.delegate = self
        central?.connect(p, options: nil)
        hanSigye?.invalidate()
        hanSigye = Timer.scheduledTimer(withTimeInterval: 8, repeats: false) { [weak self] _ in
            self?.maechim(false, "음향신호기의 답이 없습니다.")
        }
        Girok.shared.namgi("sinhogi_jadong_bonaem", ["cmd": Int(cmd)])
    }

    private func goruGoBuchigi() {
        guard pending != nil, target == nil else { return }
        let best = chajeun.values.filter { Date().timeIntervalSince($0.ttae) < 4 }.max { $0.rssi < $1.rssi }
        guard let b = best else {
            maechim(false, "가까이에 블루투스 음향신호기가 잡히지 않습니다. 이 횡단보도는 리모컨으로만 울릴 수 있을지 모릅니다.")
            return
        }
        target = b.p
        b.p.delegate = self
        central?.connect(b.p, options: nil)
    }

    private func maechim(_ ok: Bool, _ mal: String, dapGap: String = "") {
        hanSigye?.invalidate()
        hanSigye = nil
        if let t = target { central?.cancelPeripheralConnection(t) }
        target = nil
        guard let p = pending else { return }
        pending = nil
        if !salpim { central?.stopScan() }
        // 2.125.0 (261103-I79, 이사장님 승인 2026-11-03 「모두 하자」) 저절로 울린 결과도 남기고, 어느 단계에서 막혔는지 말을 함께 남김 — 앱스토어 시연 영상 전에 실제로 울렸는지 확인하려고
        var gm: [String: Any] = ["ok": ok, "cmd": Int(p.cmd), "jadong": p.jadong, "kkadak": mal]
        if !dapGap.isEmpty { gm["dap"] = dapGap }
        Girok.shared.namgi("sinhogi_gyeolgwa", gm)
        p.done(ok, mal)
    }

    static func boneMal(_ cmd: UInt8, hwagin: Bool) -> String {
        let what: String
        switch cmd {
        case 1: what = "위치 안내"
        case 2: what = "신호 안내"
        default: what = "설치 위치 안내"
        }
        return hwagin ? "음향신호기가 \(what) 요청을 받았습니다." : "음향신호기에 \(what) 요청을 보냈습니다."
    }

    // MARK: 찾기(이끌기)

    func chatgiKyeogi() {
        guard GineungPan.shared.doena("sinhogi") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 찾지 않음
        DispatchQueue.main.async {
            guard !self.chatneunJung else { return }
            // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 블루투스를 쓸 수 없으면 6초 뒤 「잡히지 않습니다」 대신 바로 까닭을 알리고 켜지 않음
            if let m = self.makimMal() { SoriEngine.shared.mal(m, .annae); return }
            self.chatneunJung = true
            self.chatgiSijak = Date()
            self.eopdaMal = false
            self.withCentral { self.dasiSalpim() }
            self.chatgiSigye?.invalidate()
            self.chatgiSigye = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.chatgiBoda() }
            Girok.shared.namgi("sinhogi_chatgi_kyeogi", [:])   // 2.38.0 이름 바꿈 — sinhogi_chatgi 는 잡힌 기기 기록으로(안드로이드와 같게)
        }
    }

    func chatgiKkeugi(_ mal: String? = nil) {
        DispatchQueue.main.async {
            guard self.chatneunJung else { return }
            self.chatneunJung = false
            self.chatgiSigye?.invalidate()
            self.chatgiSigye = nil
            self.dasiSalpim()
            if let m = mal { SoriEngine.shared.mal(m, .annae) }
        }
    }

    private func chatgiBoda() {
        let n = Date()
        if n.timeIntervalSince(chatgiSijak) > 60 {
            chatgiKkeugi("음향신호기 찾기를 마칩니다.")
            return
        }
        let best = chajeun.values.filter { n.timeIntervalSince($0.ttae) < 3 }.max { $0.rssi < $1.rssi }
        guard let b = best else {
            if !eopdaMal && n.timeIntervalSince(chatgiSijak) > 6 {
                eopdaMal = true
                SoriEngine.shared.mal("가까이에 음향신호기가 아직 잡히지 않습니다. 천천히 둘러보십시오.", .annae)
            }
            return
        }
        if b.rssi >= -55 {
            chatgiKkeugi("음향신호기 바로 앞입니다.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { self.ulligi(1) }
            return
        }
        let gan: Double = b.rssi >= -62 ? 0.35 : (b.rssi >= -70 ? 0.7 : (b.rssi >= -80 ? 1.2 : 2.0))
        if n.timeIntervalSince(chatgiSori) >= gan && !SoriEngine.shared.bappeum {
            chatgiSori = n
            SoriEngine.shared.sori(.hwaksin)
        }
    }

    // MARK: CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ c: CBCentralManager) {
        switch c.state {
        case .poweredOn:
            let go = junbiDoemyeon
            junbiDoemyeon = nil
            go?()
            dasiSalpim()
        case .poweredOff:
            junbiDoemyeon = nil
            maechim(false, "블루투스가 꺼져 있습니다. 제어 센터에서 블루투스를 켜신 뒤 다시 눌러 주십시오.")   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 누를 때 살피는 말(makimMal)과 같게
        case .unauthorized:
            junbiDoemyeon = nil
            maechim(false, "음향신호기를 찾으려면 블루투스 허락이 필요합니다. 아이폰 설정의 \(Seoljeong.jabongApp ? "자봉" : "길눈")에서 블루투스를 켜 주십시오.")   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 누를 때 살피는 말(makimMal)과 같게
        case .unsupported:
            junbiDoemyeon = nil
            maechim(false, "이 폰은 블루투스를 쓸 수 없습니다.")   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 누를 때 살피는 말(makimMal)과 같게
        default:
            break
        }
    }

    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData ad: [String: Any], rssi RSSI: NSNumber) {
        let name = (ad[CBAdvertisementDataLocalNameKey] as? String) ?? p.name ?? ""
        let r = RSSI.intValue
        guard r < 0 && r > -100 else { return }
        let now = Date()
        if name.hasPrefix(SinhogiEngine.bojaApMal) || name.hasPrefix(SinhogiEngine.apMal) { majimakBom = now }   // 2.504.0 (이사장님 승인 2026-12-09 20시 39분 「1」 폰 버벅거림 줄이기)
        if name.hasPrefix(SinhogiEngine.bojaApMal) {
            if salpigiJung { salpigiDam(p.identifier, "boja", r) }   // 2.45.0 주변 신호기 살피기
            girokNamgi(p, name, r, "boja")
            if jadongOn, r >= -80, now.timeIntervalSince(lastBoja[p.identifier] ?? .distantPast) > 300 {
                lastBoja[p.identifier] = now
                SoriEngine.shared.mal("음성안내 장치가 있는 횡단보도 앞입니다.", .annae)
                Girok.shared.namgi("sinhogi_boja", [:])
            }
            return
        }
        let gongyong = ((ad[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? []).contains(SinhogiEngine.serviceUUID)
        guard name.hasPrefix(SinhogiEngine.apMal) || gongyong else { return }
        // 2.504.0 (261211 대클) 현대·기아 차 디지털 키(G80·카니발 등)가 같은 서비스 번호를 내보내 신호기로 잘못 잡힘 — 이름에 Digital Key가 들면 뺌
        if name.range(of: "Digital Key", options: .caseInsensitive) != nil { return }
        majimakBom = now
        if salpigiJung { salpigiDam(p.identifier, "sinhogi", r) }   // 2.45.0 주변 신호기 살피기
        girokNamgi(p, name, r, "sinhogi")
        chajeun[p.identifier] = (p, r, now)
        guard jadongOn, pending == nil, !chatneunJung else { return }
        // 가장 센 것 하나에만
        if let best = chajeun.values.filter({ now.timeIntervalSince($0.ttae) < 3 }).max(by: { $0.rssi < $1.rssi }),
           best.p.identifier != p.identifier { return }
        let id = p.identifier
        if now.timeIntervalSince(geojeol[id] ?? .distantPast) < 600 { return }
        if let sw = kkeunkimSwim[id] {
            var olgim = false
            if let j = WichiEngine.shared.jigeum, let la = sw.lat, let lo = sw.lon {
                olgim = CLLocation(latitude: la, longitude: lo).distance(from: CLLocation(latitude: j.lat, longitude: j.lon)) > 50
            }
            if now < sw.kkaji && !olgim { return }
            kkeunkimSwim[id] = nil; kkeunkimSu[id] = nil
            Girok.shared.namgi("sinhogi_swim_pullim", ["kkadak": olgim ? "옮김" : "1시간"])
        }
        if r >= -65 {
            if gakkaSince[id] == nil { gakkaSince[id] = now }
        } else if r < -72 {
            gakkaSince[id] = nil
        }
        // 2.504.0 (261211 대클) AHG001은 -72보다 약하면 붙기 실패가 잦음 — 가까워진 뒤 첫 시도(BHG001·이름 없는 것은 -80 그대로)
        let cheotSegi = name.hasPrefix(SinhogiEngine.apMal) ? -72 : -80
        if r >= cheotSegi, now.timeIntervalSince(lastWichi[id] ?? .distantPast) > 180 {
            lastWichi[id] = now
            jadongBonaegi(1, p)
            return
        }
        // 2.12.0 잠겨 있으면 아이폰이 같은 기기를 한 번만 알려 주므로 — 가까이(-65 이상) 한 번 잡혀도 신호 안내
        let meomum = gakkaSince[id].map { now.timeIntervalSince($0) >= 4 } ?? false
        if meomum || (dwi && r >= -65),
           now.timeIntervalSince(lastSinho[id] ?? .distantPast) > 180,
           now.timeIntervalSince(lastWichi[id] ?? .distantPast) > 6 {
            lastSinho[id] = now
            jadongBonaegi(2, p)
        }
    }

    // MARK: 2.45.0 내 주변 신호기 살피기(이사장님 승인 2026-10-06) — 있는지, 블루투스로 울릴 수 있는지
    private var salpigiJung = false
    private var salpigiJaba: [UUID: (jong: String, rssi: Int)] = [:]
    private(set) var salpigiGyeolgwa = ""

    private func salpigiDam(_ id: UUID, _ jong: String, _ r: Int) {
        if let o = salpigiJaba[id], o.rssi >= r { return }
        salpigiJaba[id] = (jong, r)
    }

    /// 둘레를 8초 살펴 음향신호기가 있는지, 블루투스로 울릴 수 있는지 알림
    func juByeonSalpigi() {
        DispatchQueue.main.async {
            guard !self.salpigiJung else { SoriEngine.shared.mal("지금 살피는 중입니다.", .jeongbo); return }
            // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 블루투스를 쓸 수 없으면 8초 기다리지 않고 바로 알림
            if let m = self.makimMal() { self.salpigiGyeolgwa = m; SoriEngine.shared.mal(m, .annae); return }
            self.salpigiJaba = [:]
            self.salpigiJung = true
            SoriEngine.shared.mal("둘레의 음향신호기를 8초 동안 살핍니다. 폰을 앞으로 들어 주십시오.", .annae)
            if self.central == nil { self.central = CBCentralManager(delegate: self, queue: .main) }   // 자봉 2.36.0 (261103-I30)
            self.dasiSalpim()
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { self.salpigiKkeut() }
        }
    }

    private func salpigiKkeut() {
        salpigiJung = false
        dasiSalpim()
        guard central?.state == .poweredOn else {
            let m = "블루투스가 꺼져 있거나 길눈에 블루투스 허락이 없어 살피지 못했습니다. 폰 설정에서 블루투스를 켜고 길눈의 블루투스 허락을 확인해 주십시오."
            salpigiGyeolgwa = m
            SoriEngine.shared.mal(m, .annae)
            return
        }
        let s = salpigiJaba.values.filter { $0.jong == "sinhogi" }.map { $0.rssi }.sorted(by: >)
        let b = salpigiJaba.values.filter { $0.jong == "boja" }.count
        var m: String
        if let ga = s.first {
            let geori = ga >= -65 ? "바로 앞" : (ga >= -80 ? "가까이" : "조금 떨어진 곳")
            m = "블루투스로 울릴 수 있는 음향신호기가 \(s.count)대 잡힙니다. 가장 가까운 것은 \(geori)에 있습니다. 울리시려면 신호기 울려 줘라고 말씀하시거나 신호기 울리기를 누르십시오."
            Jindong.hagi("arrive")
        } else {
            m = "블루투스로 울릴 수 있는 음향신호기는 잡히지 않습니다. 이 근처 신호기가 리모컨 전용이거나, 신호기가 없을 수 있습니다."
        }
        if b > 0 { m += " 보행신호 음성안내 장치도 \(b)대 있습니다." }
        salpigiGyeolgwa = m
        SoriEngine.shared.mal(m, .annae)
        Girok.shared.namgi("sinhogi_salpigi", ["sinhogi": s.count, "boja": b])
    }

    /// 2.38.0 (빌드 261002-7, 대표님 승인) 남산 점검 — 음향신호기·음성안내 장치가 잡히면 종류·세기·자리를 한 번 남김(안드로이드 길눈 2.3.0과 같은 기록 sinhogi_chatgi)
    ///   기기 주소는 그대로 남기지 않고 sha256 앞 10자리만
    private func girokNamgi(_ p: CBPeripheral, _ name: String, _ r: Int, _ jong: String) {
        guard !girokHan.contains(p.identifier) else { return }
        girokHan.insert(p.identifier)
        let ju = SHA256.hash(data: Data(p.identifier.uuidString.utf8)).map { String(format: "%02x", $0) }.joined().prefix(10)
        var d: [String: Any] = ["jong": jong, "ireum": name, "ju": String(ju), "rssi": r]
        if let w = WichiEngine.shared.jigeum {
            d["lat"] = (w.lat * 1e6).rounded() / 1e6
            d["lon"] = (w.lon * 1e6).rounded() / 1e6
            d["ochae"] = Int(w.ochae)
        }
        Girok.shared.namgi("sinhogi_chatgi", d)
    }

    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
        p.discoverServices([SinhogiEngine.serviceUUID])
    }

    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        maechim(false, "음향신호기에 붙지 못했습니다. 다시 해 주십시오.")
    }

    // MARK: CBPeripheralDelegate

    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        guard let s = p.services?.first(where: { $0.uuid == SinhogiEngine.serviceUUID }) else {
            maechim(false, "이 음향신호기는 공용 방식을 받지 않습니다.")
            return
        }
        p.discoverCharacteristics([SinhogiEngine.charA, SinhogiEngine.charB], for: s)
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
        let cs = s.characteristics ?? []
        // 쓰기가 되는 특성으로 명령을 보내고, 알림이 되는 특성으로 답을 받음(규격서의 TX·RX 이름은 기기 쪽 기준이라 성질로 가림)
        let w = cs.first { $0.properties.contains(.write) || $0.properties.contains(.writeWithoutResponse) }
        for c in cs where c.properties.contains(.notify) || c.properties.contains(.indicate) { p.setNotifyValue(true, for: c) }
        guard let wc = w, let cmd = pending?.cmd else {
            maechim(false, "음향신호기에 명령을 보낼 수 없습니다.")
            return
        }
        let data = Data([0x31, 0x00, cmd & 0x0F])
        let ty: CBCharacteristicWriteType = wc.properties.contains(.write) ? .withResponse : .withoutResponse
        p.writeValue(data, for: wc, type: ty)
        // 답이 오지 않는 기기도 있어 3초 기다린 뒤에는 보냈다고만 알림
        hanSigye?.invalidate()
        hanSigye = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
            self?.maechim(true, SinhogiEngine.boneMal(cmd, hwagin: false))
        }
    }

    func peripheral(_ p: CBPeripheral, didWriteValueFor c: CBCharacteristic, error: Error?) {
        if error != nil { maechim(false, "음향신호기가 명령을 받지 않았습니다. 다시 해 주십시오.") }
    }

    func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
        guard let v = c.value, v.count >= 3, v[0] == 0x32, let cmd = pending?.cmd else { return }
        if (v[2] & 0x0F) == 0 {
            maechim(true, SinhogiEngine.boneMal(cmd, hwagin: true))
        } else {
            // 2.503.0 (261209 대클, 이사장님 승인 「1」 11시 38분) 거절할 때 신호기가 보낸 답 전체를 기록 — 왜 거절했는지 알려고(안드로이드와 같음)
            maechim(false, SinhogiEngine.geojeolMal, dapGap: v.map { String(format: "%02X", $0) }.joined())
        }
    }
}
