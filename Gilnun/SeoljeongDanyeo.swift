// 2.507.0 (261218-I125, 이사장님 지시 2026-12-18 13시 25분·승인 13시 29분) 아이폰 설정에 다녀오기 — 마치면 하시던 길눈 자리로.
//
// 이사장님 말씀: 길눈 설정을 하던 중 아이폰의 기본 설정을 건드려야 할 때, 마치면 하던 길눈 설정으로 돌아오게.
//   아이폰은 앱이 스스로 앞으로 나오는 것을 막아 둡니다. 그래서
//   ① 나가기 전에 무엇을 고르고 어떻게 돌아오는지 짧게 말하고
//   ② 아이폰 설정에 계신 동안 「길눈 설정으로 돌아가기」 알림을 띄우고(바꾸신 것이 보이면 곧바로, 아니면 20초와 60초에)
//   ③ 어떤 길로 돌아오셔도, 아이폰이 앱을 껐다 켰어도(카메라·마이크를 바꾸면 꺼 버림) 하시던 화면의 그 단추에 커서를 놓고 결과를 한 번 말함
import SwiftUI
import UIKit
import CoreLocation
import AVFoundation
import Speech
import EventKit
import UserNotifications

final class SeoljeongDanyeo: ObservableObject {
    static let shared = SeoljeongDanyeo()

    enum Jong: String {
        case wichi, maik, kamera, kaelrindeo, allim, allam
        var ireum: String {
            switch self {
            case .wichi: return "위치 허락"
            case .maik: return "마이크 허락"
            case .kamera: return "카메라 허락"
            case .kaelrindeo: return "캘린더 허락"
            case .allim: return "알림 허락"
            case .allam: return "알람 허락"
            }
        }
        /// 아이폰 설정의 앱 화면에서 하실 일
        var halIl: String {
            switch self {
            case .wichi: return "위치를 누르고 항상을 고르십시오."
            case .maik: return "마이크와 음성 인식을 켜십시오."
            case .kamera: return "카메라를 켜십시오."
            case .kaelrindeo: return "캘린더를 누르고 전체 접근을 고르십시오."
            case .allim: return "알림을 누르고 알림 허용을 켜십시오."
            case .allam: return "알람을 켜십시오."
            }
        }
    }

    struct Mureum: Identifiable { let id = UUID(); let jong: Jong; let jari: String }
    /// 카메라 허락이 꺼져 있을 때 여쭙는 창
    @Published var mureum: Mureum?
    /// 커서를 받을 단추의 이름표
    @Published private(set) var doraon = ""
    @Published private(set) var doraonBeon = 0
    /// 껐다 켜진 뒤 설정 탭의 속 화면을 다시 열기
    @Published var yeolIljeong = false
    @Published var yeolGongji = false

    private let ud = UserDefaults.standard
    private let kJong = "gn.sd.jong", kJari = "gn.sd.jari", kJeon = "gn.sd.jeon", kTtae = "gn.sd.ttae"
    private let allimId = ["seoljeong-danyeo-1", "seoljeong-danyeo-2", "seoljeong-danyeo-0"]
    private var sijakham = false
    private var nagatda = false
    private var kkeojyeotda = false
    private var yeoneunJung = false
    private var allimKyeojim = false
    private var allimDoem = false
    private var sigye: Timer?
    private var dwiIl: UIBackgroundTaskIdentifier = .invalid
    private var malGwan: NSObjectProtocol?

    private var aeIreum: String { (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String) ?? "길눈" }

    // MARK: 처음

    /// 앱이 켜질 때 한 번 — 지난번에 설정으로 나가신 채 꺼졌으면 그 자리로
    func sijak() {
        guard !sijakham else { return }
        sijakham = true
        kkeojyeotda = namatna != nil
        let c = NotificationCenter.default
        c.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in self?.naganda() }
        c.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in self?.doraom() }
        allimSangtae()
        if UIApplication.shared.applicationState == .active { doraom() }
    }

    private var namatna: (jong: Jong, jari: String, jeon: String)? {
        guard let j = Jong(rawValue: ud.string(forKey: kJong) ?? ""), Date().timeIntervalSince1970 - ud.double(forKey: kTtae) < 1800 else { return nil }
        return (j, ud.string(forKey: kJari) ?? "", ud.string(forKey: kJeon) ?? "")
    }

    private func jiugi() { for k in [kJong, kJari, kJeon, kTtae] { ud.removeObject(forKey: k) } }

    // MARK: 지금 상태

    private func allimSangtae(_ kkeut: (() -> Void)? = nil) {
        UNUserNotificationCenter.current().getNotificationSettings { s in
            let on = s.authorizationStatus == .authorized || s.authorizationStatus == .provisional
            DispatchQueue.main.async { self.allimDoem = true; self.allimKyeojim = on; kkeut?() }
        }
    }

    private func sangtae(_ j: Jong) -> String {
        switch j {
        case .wichi:
            switch CLLocationManager().authorizationStatus {
            case .authorizedAlways: return "항상 허락"
            case .authorizedWhenInUse: return "앱을 쓰는 동안만 허락"
            case .notDetermined: return "아직 묻지 않음"
            default: return "꺼짐"
            }
        case .maik:
            let m = AVAudioSession.sharedInstance().recordPermission == .granted ? "켜짐" : "꺼짐"
            let s = SFSpeechRecognizer.authorizationStatus() == .authorized ? "켜짐" : "꺼짐"
            return "마이크 \(m), 음성 인식 \(s)"
        case .kamera: return AVCaptureDevice.authorizationStatus(for: .video) == .authorized ? "켜짐" : "꺼짐"
        case .kaelrindeo:
            let s = EKEventStore.authorizationStatus(for: .event)
            if #available(iOS 17.0, *) {
                if s == .fullAccess { return "전체 접근" }
                if s == .writeOnly { return "추가만 허용" }
                return "꺼짐"
            }
            return s == .authorized ? "켜짐" : "꺼짐"
        case .allim: return allimKyeojim ? "켜짐" : "꺼짐"
        case .allam: return ""
        }
    }

    // MARK: 나가기

    /// 나가실 자리를 적어 둠 — 앱이 설정을 바로 열 수 없는 때(아이폰 위치 서비스 켜기)에도 씀
    func jeokgi(_ jong: Jong, _ jari: String) {
        ud.set(jong.rawValue, forKey: kJong)
        ud.set(jari, forKey: kJari)
        ud.set(sangtae(jong), forKey: kJeon)
        ud.set(Date().timeIntervalSince1970, forKey: kTtae)
        nagatda = false
    }

    /// 무엇을 고르고 어떻게 돌아오는지 짧게 말한 뒤 아이폰 설정의 이 앱 화면을 엶
    func yeolgi(_ jong: Jong, _ jari: String = "") {
        guard !yeoneunJung else { return }
        yeoneunJung = true
        Girok.shared.namgi("seoljeong_danyeo", ["il": "naga", "jong": jong.rawValue, "jari": jari])
        allimSangtae {
            let m = jong.halIl + " 마치시면 " + (self.allimKyeojim ? "돌아가기 알림이나 " : "") + "화면 맨 위 10시 방향의 \(self.aeIreum) 단추를 누르십시오. 하시던 자리로 돌아옵니다."
            self.malhagi(m, jiyeon: 0.5, cho: 14) {
                self.yeoneunJung = false
                guard UIApplication.shared.applicationState == .active, let u = URL(string: UIApplication.openSettingsURLString) else { return }
                self.jeokgi(jong, jari)
                UIApplication.shared.open(u) { ok in if !ok { self.jiugi() } }
            }
        }
    }

    /// 카메라 허락이 꺼져 있을 때 — 말로만 알리지 않고 바로 켜러 가는 단추를 함께
    func kameraMakhim(_ jari: String) {
        DispatchQueue.main.async {
            self.mureum = Mureum(jong: .kamera, jari: jari)
            if !UIAccessibility.isVoiceOverRunning { SoriEngine.shared.mal(Self.kameraGeul) }   // 보이스오버가 창을 읽으므로 두 번 듣지 않게
        }
    }
    static let kameraGeul = "카메라 허락이 꺼져 있습니다. 설정 열기를 누르시면 켜는 곳으로 바로 갑니다."

    /// 보이스오버를 쓰시면 보이스오버로, 아니면 길눈 말소리로. 말이 끝나면(길어도 cho 초) 다음 일을 함
    private func malhagi(_ m: String, jiyeon: Double, cho: Double, _ kkeut: @escaping () -> Void) {
        var doem = false
        let machim = { [weak self] in
            guard !doem else { return }
            doem = true
            if let g = self?.malGwan { NotificationCenter.default.removeObserver(g); self?.malGwan = nil }
            kkeut()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + jiyeon) {
            if UIAccessibility.isVoiceOverRunning {
                if let g = self.malGwan { NotificationCenter.default.removeObserver(g) }
                self.malGwan = NotificationCenter.default.addObserver(forName: UIAccessibility.announcementDidFinishNotification, object: nil, queue: .main) { n in
                    if (n.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String) == m { machim() }
                }
                UIAccessibility.post(notification: .announcement, argument: m)
                DispatchQueue.main.asyncAfter(deadline: .now() + cho) { machim() }
            } else {
                SoriEngine.shared.mal(m)
                DispatchQueue.main.asyncAfter(deadline: .now() + min(cho, 1.0 + Double(m.count) * 0.12)) { machim() }
            }
        }
    }

    // MARK: 나가 계신 동안

    private func naganda() {
        guard let n = namatna else { return }
        nagatda = true
        guard allimKyeojim else { return }
        allimNaegi(allimId[0], 20)
        allimNaegi(allimId[1], 60)
        // 위치처럼 앱을 끄지 않는 허락은 바꾸신 것이 보이는 대로 곧바로 알림을 띄움
        dwiIl = UIApplication.shared.beginBackgroundTask(withName: "seoljeong-danyeo") { [weak self] in self?.salpimKkeut() }
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            guard self.namatna != nil else { self.salpimKkeut(); return }
            if n.jong != .allim && n.jong != .allam && self.sangtae(n.jong) != n.jeon {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: self.allimId)
                self.allimNaegi(self.allimId[2], 1.5)
                self.salpimKkeut()
            }
        }
    }

    private func salpimKkeut() {
        sigye?.invalidate(); sigye = nil
        if dwiIl != .invalid { UIApplication.shared.endBackgroundTask(dwiIl); dwiIl = .invalid }
    }

    private func allimNaegi(_ id: String, _ cho: Double) {
        let c = UNMutableNotificationContent()
        c.title = "\(aeIreum) 설정으로 돌아가기"
        c.body = "마치셨으면 이 알림을 누르십시오. 하시던 자리로 돌아갑니다."
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: cho, repeats: false)))
    }

    // MARK: 돌아오심

    private func doraom() {
        salpimKkeut()
        guard nagatda || kkeojyeotda else { return }
        let cha = kkeojyeotda && !nagatda
        kkeojyeotda = false
        nagatda = false
        let un = UNUserNotificationCenter.current()
        un.removePendingNotificationRequests(withIdentifiers: allimId)
        un.removeDeliveredNotifications(withIdentifiers: allimId)
        guard let n = namatna else { jiugi(); return }
        jiugi()
        allimSangtae {
            DispatchQueue.main.asyncAfter(deadline: .now() + (cha ? 1.5 : 0.1)) {
                if cha { self.hwamyeonYeolgi(n.jari) }
                let s = self.sangtae(n.jong)
                var m = "\(self.aeIreum)\(Allimjang.eulReul(self.aeIreum) == "을" ? "으로" : "로") 돌아왔습니다."
                if !s.isEmpty { m += s == n.jeon ? " \(n.jong.ireum)은 그대로입니다. 지금은 \(s)입니다." : " \(n.jong.ireum)이 바뀌었습니다. 지금은 \(s)입니다." }
                // 2.515.0 빌드 4 (261222-I137, 이사장님 승인 「그래」) 다녀오신 뒤 위치 허락이 「항상」이 아니게 되었으면, 무엇이 안 되는지와 바로잡는 차례를 말함
                //   (12-22 천안 첫 이용자가 「항상」에서 「안 함」으로 바꾼 뒤 「위치를 잡을 수 없습니다」만 듣고 멈춘 일)
                if n.jong == .wichi && s != "항상 허락" && !s.isEmpty {
                    m += s == "앱을 쓰는 동안만 허락"
                        ? " 이대로는 폰이 잠기면 길 안내가 멈춥니다. 설정 탭의 위치 허락 단추를 다시 누르고, 위치를 누른 뒤 항상을 두 번 두드려 주십시오."
                        : " 이대로는 길눈이 지금 계신 곳을 알 수 없어 길 안내를 하지 못합니다. 설정 탭의 위치 허락 단추를 다시 누르고, 위치를 누른 뒤 항상을 두 번 두드려 주십시오."
                }
                Girok.shared.namgi("seoljeong_danyeo", ["il": "doraom", "jong": n.jong.rawValue, "jari": n.jari, "jeon": n.jeon, "hu": s, "kkeojim": cha])
                self.malhagi(m, jiyeon: 0.9, cho: m.count > 60 ? 20 : 9) {
                    guard !n.jari.isEmpty else { return }
                    self.doraon = n.jari
                    self.doraonBeon += 1
                }
            }
        }
    }

    /// 아이폰이 앱을 껐다 켠 때 — 하시던 화면을 다시 엶
    private func hwamyeonYeolgi(_ jari: String) {
        let b = jari.split(separator: ".").map(String.init)
        guard b.count == 2 else { return }
        switch b[0] {
        case "seol":
            TabGil.shared.tab = 4
            if b[1] == "iljeong" { yeolIljeong = true }
            if b[1] == "allim" { yeolGongji = true }
        case "gil":
            TabGil.shared.tab = 0
            let h: GilHwamyeon? = ["qr": .qr, "munChatgi": .munChatgi, "gingeup": .gingeup, "gicho": .gicho][b[1]]
            if let h = h { GilGil.shared.path.append(h) }
        case "dul":
            TabGil.shared.tab = 1
            let h: DulreoHwamyeon? = ["anmyeon": .anmyeon, "sajin": .sajin, "geulIlgi": .geulIlgi, "gariki": .gariki, "saram": .saram, "sangpum": .sangpum,
                                      "jipye": .jipye, "bit": .bit, "hanmadi": .hanmadi, "nun": .nun, "apgeori": .apgeori][b[1]]
            if let h = h { DulreoGil.shared.path.append(h) }
        case "bang":
            TabGil.shared.tab = 2
            if b[1] == "yeyak" { BangsongGil.shared.path.append(BangsongHwamyeon.yeyak) }
        default: break
        }
    }
}

/// 아이폰 설정에서 돌아오시면 이 단추에 커서를 놓음
private struct DanyeoJari: ViewModifier {
    let jari: String
    @ObservedObject private var d = SeoljeongDanyeo.shared
    @AccessibilityFocusState private var yeogi: Bool
    func body(content: Content) -> some View {
        content
            .accessibilityFocused($yeogi)
            .onReceive(d.$doraonBeon.dropFirst()) { _ in
                // doraon 이 먼저 정해진 뒤 번호가 오름
                guard d.doraon == jari else { return }
                yeogi = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { yeogi = true }
            }
    }
}

extension View {
    func danyeoJari(_ jari: String) -> some View { modifier(DanyeoJari(jari: jari)) }

    /// 카메라 허락이 꺼져 있을 때 여쭙는 창 — 첫 틀에 한 번
    func danyeoMureum() -> some View { modifier(DanyeoMureumChang()) }
}

private struct DanyeoMureumChang: ViewModifier {
    @ObservedObject private var d = SeoljeongDanyeo.shared
    func body(content: Content) -> some View {
        content.alert("카메라 허락", isPresented: Binding(get: { d.mureum != nil }, set: { if !$0 { d.mureum = nil } }), presenting: d.mureum) { q in
            Button("설정 열기") { SeoljeongDanyeo.shared.yeolgi(q.jong, q.jari) }
            Button("나중에", role: .cancel) {}
        } message: { _ in Text(SeoljeongDanyeo.kameraGeul) }
    }
}
