// 이용자 등록과 우수 이용자(표창) — 길눈 2.514.0 (대클, 이사장님 승인 2026-12-21 02시 9분 「만들어 놓고 적용은 내가 정하는 날 하게 해, 이용자들도 파악이 되어야」)
// 이용자가 이름과 휴대전화 번호를 스스로 등록하시면, 협회가 관리 화면에서 본인을 확인하고 그분께만 기능(처음에는 음악 전체)을 주고 거둠.
// 협회가 적용하는 날을 정하기 전에는 설정 탭에 아무것도 보이지 않음(서버 pyochang.php 의 yeolrim).
// ★협회 폰의 나스 음악 열쇠(eumakTk)와 따로 둠 — 허락받은 이용자의 폰은 관리자 폰이 아니므로 자리 기록·관리자 시험·말로 적은 길이 켜지지 않음.
import SwiftUI
import UIKit

final class Pyochang: ObservableObject {
    static let shared = Pyochang()
    private static let KI = "pyochangTk"
    private let d = UserDefaults.standard

    @Published private(set) var yeolrim: Bool        // 협회가 적용을 켰나
    @Published private(set) var deungrok = false     // 이 폰이 등록되어 있나
    @Published private(set) var ireum = ""
    @Published private(set) var hwagin = ""          // 본인 확인 번호 네 자리
    @Published private(set) var gineung: [String]
    private var majimak = Date.distantPast
    private var gwanchal: NSObjectProtocol?

    private init() {
        yeolrim = UserDefaults.standard.bool(forKey: "gn.pcYeolrim")
        gineung = UserDefaults.standard.stringArray(forKey: "gn.pcGineung") ?? []
    }

    private var tk: String { Yeolsoe.ilgi(Pyochang.KI) ?? "" }
    /// 허락받은 음악 표 — 없으면 빈 글
    var eumakPyo: String { gineung.contains("eumak") ? tk : "" }

    func sijak() {
        guard gwanchal == nil else { return }
        gwanchal = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in self?.salpigi() }
        salpigi()
    }

    /// 앱을 여실 때 — 30분에 한 번만 물음
    func salpigi(_ kkok: Bool = false) {
        guard kkok || Date().timeIntervalSince(majimak) > 1800 else { return }
        majimak = Date()
        Task { await batgi() }
    }

    @discardableResult
    func batgi() async -> Bool {
        let t = tk
        guard let o = await Nas.postJson("pyochang.php", [("a", "naegeot")], ["tk": t, "pan": Pan.pan]), (o["ok"] as? Bool) == true else { return false }
        await MainActor.run { self.badeum(o) }
        return true
    }

    private func badeum(_ o: [String: Any]) {
        yeolrim = (o["yeolrim"] as? Bool) ?? false
        d.set(yeolrim, forKey: "gn.pcYeolrim")
        if yeolrim {
            deungrok = (o["deungrok"] as? Bool) ?? false
            ireum = (o["ireum"] as? String) ?? ""
            hwagin = (o["hwagin"] as? String) ?? ""
        }
        let jeon = gineung
        gineung = (o["gineung"] as? [String]) ?? []
        d.set(gineung, forKey: "gn.pcGineung")
        let beon = (o["beon"] as? Int) ?? 0
        if !gineung.isEmpty, beon > d.integer(forKey: "gn.pcBeon"), let m = o["chukha"] as? String, !m.isEmpty {
            d.set(beon, forKey: "gn.pcBeon")
            Girok.shared.namgi("pyochang", ["g": gineung.joined(separator: ",")])
            alrigi(m)
        } else if jeon.contains("eumak"), !gineung.contains("eumak") {
            Girok.shared.namgi("pyochang_kkeut", [:])
            alrigi("우수 이용자 음악 듣기가 끝났습니다. 고장 노래와 누구나 음악은 그대로 들으실 수 있습니다.")
        }
        if jeon != gineung { Task { await BangsongEngine.shared.eumakJunbi() } }
    }

    /// 앱을 켠 인사말과 겹치지 않게 조금 뒤에
    private func alrigi(_ m: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { SoriEngine.shared.mal(m, .jeongbo) }
    }

    /// 등록하거나 고침 — 돌려주는 것: 알릴 말과 되었는지
    func deungrokHagi(_ i: String, _ j: String) async -> (String, Bool) {
        let o = await Nas.postJson("pyochang.php", [("a", "deungrok")],
                                   ["tk": tk, "ireum": i, "jeonhwa": j, "dongui": true, "dev": Girok.shared.dev,
                                    "gigi": "아이폰 iOS \(UIDevice.current.systemVersion)", "pan": Pan.pan])
        guard let o = o else { return ("등록하지 못했습니다. 통신을 확인해 주십시오.", false) }
        guard (o["ok"] as? Bool) == true, let t = o["tk"] as? String, !t.isEmpty else { return ((o["msg"] as? String) ?? "지금은 등록을 받지 않습니다.", false) }
        Yeolsoe.sseugi(Pyochang.KI, t)
        await batgi()
        return ("\((o["msg"] as? String) ?? "등록했습니다.") 확인 번호는 \(((o["hwagin"] as? String) ?? "").map { String($0) }.joined(separator: " "))입니다. 협회에서 전화로 여쭈면 이 번호를 말씀해 주십시오.", true)
    }

    func jiugi() async -> String {
        guard let o = await Nas.postJson("pyochang.php", [("a", "jiugi")], ["tk": tk]), (o["ok"] as? Bool) == true else { return "지우지 못했습니다. 통신을 확인해 주십시오." }
        Yeolsoe.sseugi(Pyochang.KI, "")
        await MainActor.run {
            self.gineung = []; self.deungrok = false; self.ireum = ""; self.hwagin = ""
            self.d.set([String](), forKey: "gn.pcGineung"); self.d.set(0, forKey: "gn.pcBeon")
        }
        await BangsongEngine.shared.eumakJunbi()
        return "등록을 지웠습니다. 협회에 남은 이름과 번호도 함께 지워졌습니다."
    }
}

/// 설정 탭 — 이용자 등록(협회가 적용을 켠 뒤에만 보임)
struct PyochangView: View {
    @ObservedObject private var p = Pyochang.shared
    @State private var ireum = ""
    @State private var jeonhwa = ""
    @State private var dongui = false
    @State private var allim = ""
    @State private var haneun = false
    @State private var jiulkka = false
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !allim.isEmpty { Text(allim).font(.title3).accessibilityFocused($chojeom) }
                if p.deungrok {
                    Text("\(p.ireum) 님으로 등록되어 있습니다. 확인 번호는 \(p.hwagin.map { String($0) }.joined(separator: " "))입니다.").font(.title3)
                    Text(p.gineung.contains("eumak") ? "우수 이용자로 뽑히셔서 음악을 모두 들으실 수 있습니다. 음악·방송 탭의 길 위의 음악에서 들으십시오." : "우수 이용자로 뽑히시면 길눈이 알려 드립니다.").font(.title3)
                } else {
                    Text("길눈을 쓰시는 분을 협회가 알고 도와드리려고 이름과 휴대전화 번호를 받습니다. 등록하지 않으셔도 길눈의 다른 기능은 그대로 쓰십니다.").font(.title3)
                }
                TextField("내 이름", text: $ireum).textFieldStyle(.roundedBorder).font(.title3).textContentType(.name).submitLabel(.done)
                TextField("내 휴대전화 번호", text: $jeonhwa).textFieldStyle(.roundedBorder).font(.title3).keyboardType(.phonePad).textContentType(.telephoneNumber)
                Text("협회가 받는 것은 이름, 휴대전화 번호, 폰 종류, 길눈 판 번호, 길눈을 쓰신 날 수입니다. 이용자를 확인하고 우수 이용자를 뽑는 데만 쓰며, 등록을 지우시면 이름과 번호도 함께 지웁니다.").font(.body)
                Toggle("위 내용에 동의합니다", isOn: $dongui).font(.title3)
                Button(haneun ? "보내는 중입니다" : (p.deungrok ? "등록 고치기" : "등록하기")) { hagi() }.buttonStyle(KeunDanchu()).disabled(haneun)
                if p.deungrok {
                    if jiulkka {
                        Button("예 — 내 등록을 지웁니다. 허락받은 기능도 닫힙니다") { jiugi() }.buttonStyle(KeunDanchu()).disabled(haneun)
                        Button("아니요 — 그대로 둡니다") { jiulkka = false }.buttonStyle(KeunDanchu())
                    } else {
                        Button("내 등록 지우기") { jiulkka = true }.buttonStyle(KeunDanchu())
                    }
                }
            }
            .padding()
        }
        .sokHwamyeon("이용자 등록")
        .task { if ireum.isEmpty { ireum = GinGeup.shared.naIrum }; await p.batgi() }
    }

    private func alrigi(_ m: String) {
        allim = m
        SoriEngine.shared.mal(m, .jeongbo)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { chojeom = true }
    }

    private func hagi() {
        guard dongui else { alrigi("동의를 켜신 뒤 다시 눌러 주십시오."); return }
        haneun = true
        Task {
            let r = await p.deungrokHagi(ireum.trimmingCharacters(in: .whitespaces), jeonhwa)
            await MainActor.run { haneun = false; if r.1 { jeonhwa = "" }; alrigi(r.0) }
        }
    }

    private func jiugi() {
        haneun = true
        Task {
            let m = await p.jiugi()
            await MainActor.run { haneun = false; jiulkka = false; alrigi(m) }
        }
    }
}

/// 설정 탭의 단추 한 줄 — 협회가 적용을 켠 뒤에만 보임
struct PyochangDanchu: View {
    @ObservedObject private var p = Pyochang.shared
    var body: some View {
        if p.yeolrim {
            NavigationLink { PyochangView() } label: { Text("이용자 등록 — 이름과 휴대전화 번호, 우수 이용자").accessibilityInputLabels(["이용자 등록"]) }
                .buttonStyle(KeunDanchu())
        }
    }
}
