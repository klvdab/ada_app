// 아이폰 길눈 점지도 2.509.0 (이사장님 승인 2026-12-18 18시 30분) — 만남점 확인하기(안드로이드 JbMannam.kt 와 같음)
// 두 점지도가 만나 갈라지는 자리를 봉사자가 걸어서 확인합니다. 자리는 걸음과 몸이 돈 각도로만 정하고 위성은 쓰지 않습니다.
//   ① 한 길의 표시 자리에 서서 확인 시작 → ② 갈라지는 자리에서 「여기서 갈라짐」(누르거나 말로) → ③ 다음 표시에 닿으면 「표시에 닿았습니다」 → ④ 찻길을 건넜는지 답함
//   서로 다른 두 분의 걸음이 맞으면 협회 서버가 확인된 만남점으로 정함(mannamjeom.php). 위성은 확인할 곳을 가까운 차례로 보여 드릴 때만 씀.
import SwiftUI

struct MjGot: Decodable, Identifiable, Hashable {
    var id: String
    var gilA: String        // 걷던 길
    var sijakMal: String    // 어디에 서서 시작하나
    var georeum: Int        // 갈라질 때까지 대략 걸음(67센티미터 보폭)
    var geori: Double       // 같은 것을 미터로
    var si: Int             // 몇 시 방향으로 갈라지나
    var gilB: String        // 갈라져 가는 길
    var kkeutMal: String    // 어디까지 걷나
    var geori2: Double
    var lat: Double
    var lon: Double
    var m: Double?
    var su: Int             // 이미 확인한 사람 수
    var nae: Int?           // 그 가운데 내가 걸은 번 수(세 번까지 셈)
    func geolMal(_ g: Double) -> String { let b = Seoljeong.shared.bopok > 0.2 ? Seoljeong.shared.bopok : 0.67; let n = Int((g / b).rounded()); return n <= 99 ? "약 \(n)걸음" : "약 \(Int(g.rounded()))미터" }
    var annae: String { "\(gilA) 길에서 확인합니다. \(sijakMal)에 서서 시작해, \(geolMal(geori)) 가면 \(si)시 방향으로 \(gilB) 길이 갈라집니다. 갈라진 길로 \(geolMal(geori2)) 더 걸어 \(kkeutMal)까지 가시면 됩니다." }
}
private struct MjDap: Decodable { var ok: Bool; var msg: String?; var mok: [MjGot]?; var mal: String? }

final class JabongMannam: ObservableObject {
    static let shared = JabongMannam()
    enum Dan { case jeon, geotgi, gallajim, mutgi, bonaegi }
    @Published private(set) var mok: [MjGot]?
    @Published private(set) var allim = ""
    @Published private(set) var dan: Dan = .jeon
    private(set) var got: MjGot?
    private var g0 = 0, g1 = 0, g2 = 0, d1 = 0.0
    private var jari: [(t: Date, g: Int, d: Double)] = []   // 0.2초마다 걸음과 돈 각도 — 말로 하신 때를 되짚음
    private var sigye: Timer?
    private var naemMom = false
    private let ms = MomSensor.shared

    func alrigi(_ t: String) { allim = t; SoriEngine.shared.mal(t) }

    private func bonaem(_ a: String, _ bon: [String: Any]) async -> MjDap? {
        guard let u = URL(string: "https://lvd.ada.or.kr/jeom/mannamjeom.php?a=\(a)") else { return nil }
        var r = URLRequest(url: u, timeoutInterval: 20)
        r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var b = bon; b["beonho"] = JabongNae.shared.beonho; b["jam"] = Yeolsoe.ilgi("jbJam") ?? ""; b["pan"] = JabongPan.pan; b["pon"] = "아이폰"
        r.httpBody = try? JSONSerialization.data(withJSONObject: b)
        guard let d = try? await URLSession.shared.data(for: r) else { return nil }
        return try? JSONDecoder().decode(MjDap.self, from: d.0)
    }
    @MainActor func bulleo() async {
        var q: [String: Any] = [:]
        if let w = WichiEngine.shared.jigeum { q = ["lat": w.lat, "lon": w.lon] }   // 가까운 차례로 보여 드릴 때만
        guard let d = await bonaem("mok", q) else { alrigi("확인할 만남점을 받지 못했습니다. 통신을 확인해 주십시오."); return }
        guard d.ok else { mok = []; alrigi(d.msg ?? "확인할 만남점을 받지 못했습니다."); return }
        mok = d.mok ?? []
    }

    func sijak(_ g: MjGot) {
        guard JeomGeurigi.shared.sangtae == .swim else { alrigi("그리는 중인 길이 있습니다. 그 길을 먼저 마치신 뒤 확인해 주십시오."); return }
        guard Seoljeong.shared.bopokJaem, Seoljeong.shared.bopok > 0.2 else { alrigi("보폭이 있어야 걸음으로 자리를 정할 수 있습니다. 그리기 탭에서 내 보폭 재기를 먼저 해 주십시오."); return }
        got = g; jari = []
        naemMom = !ms.dollyeo; if naemMom { ms.kyeogi() }
        g0 = ms.georeumSu
        UIApplication.shared.isIdleTimerDisabled = true
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let s = self else { return }
            s.jari.append((Date(), s.ms.georeumSu, s.ms.nujeokDol)); if s.jari.count > 9000 { s.jari.removeFirst(3000) }
        }
        dan = .geotgi
        JabongMalgeotgi.shared.gadoero = { [weak self] alts, ap in
            let m = alts.joined(separator: " ").replacingOccurrences(of: " ", with: "")
            if m.contains("갈라") || m.contains("갈림") { self?.gallajim(ap) } else if m.contains("닿았") || m.contains("도착") { self?.dateum(ap) }
        }
        JabongMalgeotgi.shared.sijak()
        alrigi("확인을 시작합니다. 폰을 몸에 붙이고 평소처럼 걸어 주십시오. 길이 갈라지는 바로 그 자리에서 여기서 갈라짐을 누르거나 갈라짐이라고 말씀해 주십시오.")
    }
    private func jeok(_ ap: Double) -> (Int, Double) {
        let t = Date().addingTimeInterval(-ap)
        if ap > 0, let x = jari.last(where: { $0.t <= t }) { return (x.g, x.d) }
        return (ms.georeumSu, ms.nujeokDol)
    }
    func gallajim(_ ap: Double = 0) {
        guard dan == .geotgi else { return }
        let x = jeok(ap)
        guard x.0 - g0 >= 4 else { alrigi("아직 걸음이 \(max(0, x.0 - g0))걸음입니다. 시작한 표시에서 갈라지는 자리까지 걸으신 뒤 눌러 주십시오."); return }
        g1 = x.0; d1 = x.1; dan = .gallajim
        alrigi("\(g1 - g0)걸음 자리에서 갈라짐을 남겼습니다. 이제 \(got?.si ?? 12)시 방향 길로 가셔서 \(got?.kkeutMal ?? "다음 표시")에 닿으면 표시에 닿았습니다를 눌러 주십시오.")
    }
    func gallajimDasi() { guard dan == .gallajim else { return }; dan = .geotgi; alrigi("갈라짐 자리를 지웠습니다. 바른 자리에서 다시 눌러 주십시오. 이미 지나쳤으면 그만두기를 누르고 처음부터 해 주십시오.") }
    func dateum(_ ap: Double = 0) {
        guard dan == .gallajim else { return }
        let x = jeok(ap)
        guard x.0 - g1 >= 5 else { alrigi("갈라진 길로 조금 더 걸어 \(got?.kkeutMal ?? "다음 표시")까지 가 주십시오."); return }
        g2 = x.0; kkeugi(); dan = .mutgi
        alrigi("걸으면서 찻길을 건너셨습니까. 아래에서 골라 주십시오.")
    }
    /// 갈라지기 다섯 걸음 앞과 여섯 걸음 뒤 사이에 몸이 돈 각도(시계 방향 +)
    private func dol() -> Double {
        let a = jari.last(where: { $0.g <= max(g0, g1 - 5) })?.d ?? d1, b = jari.first(where: { $0.g >= min(g2, g1 + 6) })?.d ?? d1
        return ((b - a) * 10).rounded() / 10
    }
    @MainActor func bonae(geonneom: Bool) async {
        guard dan == .mutgi, let g = got else { return }
        dan = .bonaegi
        let bon: [String: Any] = ["id": g.id, "g1": g1 - g0, "g2": g2 - g1, "dol": dol(), "bopok": Seoljeong.shared.bopok, "geonneom": geonneom]
        Girok.shared.namgi("jb_mannam", ["id": g.id, "g1": g1 - g0, "g2": g2 - g1, "dol": dol()])
        guard let d = await bonaem("olligi", bon) else { dan = .mutgi; alrigi("보내지 못했습니다. 걸으신 기록은 그대로 있습니다. 통신을 확인하고 다시 눌러 주십시오."); return }
        dan = .jeon
        alrigi(d.ok ? (d.mal ?? "고맙습니다. 확인을 받았습니다.") : (d.msg ?? "협회 서버가 받지 못했습니다."))
        if d.ok { let m = allim; await bulleo(); allim = m }
    }
    private func kkeugi() {
        sigye?.invalidate(); sigye = nil
        JabongMalgeotgi.shared.datgi(); JabongMalgeotgi.shared.gadoero = nil
        if naemMom { ms.kkeugi(); naemMom = false }
        UIApplication.shared.isIdleTimerDisabled = false
    }
    func geuman(_ malHagi: Bool = true) { guard dan != .jeon, dan != .bonaegi else { return }; kkeugi(); dan = .jeon; if malHagi { alrigi("확인을 그만두었습니다.") } }
}

struct JbMannamView: View {
    @ObservedObject private var m = JabongMannam.shared
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !m.allim.isEmpty { Text(m.allim).font(.title3) }
                Text("두 점지도가 만나 갈라지는 자리를 걸어서 확인해 주십시오. 두 분이 확인하면 시각장애인이 그 자리에서 다른 길로 갈아타실 수 있습니다.").font(.title3).fixedSize(horizontal: false, vertical: true)
                if let l = m.mok {
                    if l.isEmpty { Text("지금은 확인할 만남점이 없습니다. 길이 더 그려지면 여기에 나옵니다.").font(.title3.bold()) }
                    Mokrok5(l) { g in
                        NavigationLink { JbMannamGilView(got: g) } label: {
                            Text("\(g.gilA) 길에서 \(g.si)시 방향 \(g.gilB) 길" + (g.m.map { ", 여기서 " + g.geolMal($0) } ?? "") + ((g.nae ?? 0) > 0 ? ", 내가 \(g.nae!)번 확인함" : g.su > 0 ? ", 한 분이 확인함" : ""))
                        }.buttonStyle(KeunDanchu())
                    }
                } else { Text("확인할 만남점을 찾는 중입니다.").font(.title3) }
                Button("새로 보기") { Task { await m.bulleo() } }.buttonStyle(KeunDanchu())
            }.padding()
        }
        .sokHwamyeon("만남점 확인하기")
        .task { if m.mok == nil { await m.bulleo() } }
    }
}

struct JbMannamGilView: View {
    let got: MjGot
    @ObservedObject private var m = JabongMannam.shared
    @AccessibilityFocusState private var chojeom: Bool
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !m.allim.isEmpty { Text(m.allim).font(.title3.bold()).accessibilityFocused($chojeom) }
                switch m.dan {
                case .jeon:
                    Text(got.annae).font(.title3).fixedSize(horizontal: false, vertical: true)
                    Button("확인 시작 — 표시 자리에 서서 누르기") { m.sijak(got) }.buttonStyle(KeunDanchu())
                    Button("안내 다시 듣기") { SoriEngine.shared.mal(got.annae) }.buttonStyle(KeunDanchu())
                    if let u = URL(string: "https://map.kakao.com/link/map/\(got.lat),\(got.lon)") { Link("시작할 자리를 지도로 보기", destination: u).buttonStyle(KeunDanchu()) }
                case .geotgi:
                    Button("여기서 갈라짐") { m.gallajim() }.buttonStyle(KeunDanchu())
                    Button("그만두기") { m.geuman() }.buttonStyle(KeunDanchu())
                case .gallajim:
                    Button("표시에 닿았습니다") { m.dateum() }.buttonStyle(KeunDanchu())
                    Button("갈라짐 자리 다시 남기기") { m.gallajimDasi() }.buttonStyle(KeunDanchu())
                    Button("그만두기") { m.geuman() }.buttonStyle(KeunDanchu())
                case .mutgi:
                    Button("찻길을 건너지 않았습니다 — 보내기") { Task { await m.bonae(geonneom: false) } }.buttonStyle(KeunDanchu())
                    Button("찻길을 건넜습니다 — 보내기") { Task { await m.bonae(geonneom: true) } }.buttonStyle(KeunDanchu())
                    Button("그만두기 — 보내지 않음") { m.geuman() }.buttonStyle(KeunDanchu())
                case .bonaegi: Text("협회로 보내는 중입니다.").font(.title3)
                }
            }.padding()
        }
        .sokHwamyeon("만남점 확인")
        .onChange(of: m.dan) { _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { chojeom = true } }
        .onDisappear { m.geuman(false) }
    }
}

/// 2.509.0 (이사장님 12-18 21시) 여기서 출발하는 길을 열 번 넘게 그려 통합 점지도가 있으면 다른 길을 부탁드림 — 막지 않고 권하기만
struct JbGadeukKan: View {
    @State private var mal = ""
    private struct Dap: Decodable { var mal: String? }
    var body: some View {
        Group { if !mal.isEmpty { Text(mal).font(.title3.bold()).fixedSize(horizontal: false, vertical: true) } else { Color.clear.frame(height: 1).accessibilityHidden(true) } }
            .task {
                guard mal.isEmpty, let w = WichiEngine.shared.jigeum, let u = URL(string: "https://lvd.ada.or.kr/jeom/jeom.php?a=gadeuk&lat=\(w.lat)&lon=\(w.lon)") else { return }
                guard let d = try? await URLSession.shared.data(from: u), let j = try? JSONDecoder().decode(Dap.self, from: d.0), let m = j.mal, !m.isEmpty else { return }
                mal = m
                if JeomGeurigi.shared.sangtae == .swim { SoriEngine.shared.mal(m, .annae) }
            }
    }
}
