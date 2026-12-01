// 아이폰 자봉 2.44.0 (261130-I43, 이사장님 지시 2026-11-29 자봉 6단계) — 지하철역 안 점지도 그리기
// 안드로이드 JbYeok.kt 와 같음.
//   1. 출발 자리를 정해진 곳에서 — 역 안은 위성이 닿지 않으므로 「약수역 9번 출구」 「개찰구 앞」 「승강장 3-2 타는 곳」처럼 정해진 자리에서 시작
//      다음 판(2026-12-01 이사장님 「걷는 데 위성 금지」) 역 이름은 봉사자가 넣고 이름으로만 확인(나스 jeom/yeok.php a=chatgi), 출구 번호는 봉사자가 보고 넣음 — 위성 안 씀
//   2. 역 안은 토막으로 — 출구→개찰구, 개찰구→승강장처럼 한 토막씩, 가는 쪽과 오는 쪽을 따로
//   3. 층 바꾸기 — 계단·에스컬레이터·엘리베이터는 기압으로 높이를 재어 남김, 엘리베이터는 내린 층을 말로
//   4. 역 안 큰 단추판
//   5. 방향은 회전 센서로만 — 역 안 기록에는 나침반 방향을 남기지 않음
import Foundation
import SwiftUI

final class JabongYeok: ObservableObject {
    static let shared = JabongYeok()

    static let JARI = ["출구", "개찰구", "승강장 타는 곳", "환승 통로", "엘리베이터 앞"]

    static func beonMal(_ jong: String) -> String {
        switch jong {
        case "출구": return "출구 번호 — 예: 9"
        case "개찰구": return "어느 쪽 개찰구인지 — 예: 상일동 방면(없으면 비움)"
        case "승강장 타는 곳": return "타는 곳 번호 — 예: 3-2, 방면도 함께 적으시면 좋습니다"
        case "환승 통로": return "어느 선으로 가는지 — 예: 6호선 쪽"
        case "엘리베이터 앞": return "어디 엘리베이터인지 — 예: 대합실(없으면 비움)"
        default: return ""
        }
    }

    @Published var yeok = ""
    @Published var chulJong = ""
    @Published var chulBeon = ""
    @Published var doJong = ""
    @Published var doBeon = ""
    @Published var chatneunJung = false
    /// 다음 판(이사장님 결정 2026-12-01) 자봉은 이미 출구 앞에 선 봉사자 — 지금 선 출구 하나를 「3호선 약수역 5번 출구」로 정해 출발 도장
    @Published var hoseon = ""
    @Published var yeokHoseon: [String] = []   // 역 이름 확인에서 받은 그 역의 호선들

    static func yeokBul(_ y: String) -> String {
        let s = y.trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? "" : (s.hasSuffix("역") ? s : s + "역")
    }

    /// 정해진 자리 이름 — 약수역 9번 출구, 약수역 개찰구 앞(상일동 방면), 약수역 승강장 3-2 타는 곳
    static func jariIreum(_ y: String, _ jong: String, _ beon: String) -> String {
        let yb = yeokBul(y)
        var b = beon.trimmingCharacters(in: .whitespaces)
        let ho = JabongYeok.shared.hoseon
        let ap = yb.isEmpty ? "" : (ho.isEmpty ? "" : ho + " ") + yb + " "
        switch jong {
        case "출구":
            if b.hasSuffix("번 출구") { b = String(b.dropLast(4)) } else if b.hasSuffix("번") { b = String(b.dropLast(1)) }
            return b.isEmpty ? "\(ap)출구" : "\(ap)\(b)번 출구"
        case "개찰구": return "\(ap)개찰구 앞" + (b.isEmpty ? "" : "(\(b))")
        case "승강장 타는 곳": return "\(ap)승강장 " + (b.isEmpty ? "" : "\(b) ") + "타는 곳"
        case "환승 통로": return "\(ap)환승 통로" + (b.isEmpty ? "" : "(\(b))")
        case "엘리베이터 앞": return "\(ap)엘리베이터 앞" + (b.isEmpty ? "" : "(\(b))")
        default: return (ap + b).trimmingCharacters(in: .whitespaces)
        }
    }

    var chulIreum: String { Self.jariIreum(yeok, chulJong, chulBeon) }
    var doIreum: String { Self.jariIreum(yeok, doJong, doBeon) }

    /// 다음 판 — 도착은 미리 고르지 않음(봉사자가 「여기가 끝」을 찍는 자리가 도착)
    var junbiDoem: Bool { !yeok.trimmingCharacters(in: .whitespaces).isEmpty && !chulJong.isEmpty && (chulJong != "출구" || !chulBeon.trimmingCharacters(in: .whitespaces).isEmpty) }

    var bijin: String {
        if yeok.trimmingCharacters(in: .whitespaces).isEmpty { return "역 이름을 먼저 넣어 주십시오." }
        if chulJong.isEmpty { return "출발 자리를 골라 주십시오." }
        if chulJong == "출구" && chulBeon.trimmingCharacters(in: .whitespaces).isEmpty { return "지금 서 계신 출구 번호를 넣어 주십시오. 출구 기둥이나 안내판에 있는 번호입니다." }
        return ""
    }

    func gilJeongbo() -> GrYeok {
        GrYeok(ireum: Self.yeokBul(yeok), chulbal: GrYeokJari(jong: chulJong, beon: chulBeon.trimmingCharacters(in: .whitespaces)),
               dochak: GrYeokJari(jong: "", beon: ""), toMak: chulJong + "→", hoseon: hoseon.isEmpty ? nil : hoseon)   // 다음 판 — 도착은 「여기가 끝」에서
    }

    /// 다음 판 — 「여기가 끝」을 찍은 자리 이름: 마지막에 남긴 자리 표시로
    static func kkeutIreum(_ marks: [String], _ yb: String) -> String {
        let jari = ["승강장 문", "지하철 개찰구", "넓은 개찰구", "출구", "승강장", "환승 통로", "엘리베이터 내림", "에스컬레이터", "화장실", "고객안내센터"]
        for n in marks.reversed() where jari.contains(where: { n.hasPrefix($0) }) {
            return (yb.isEmpty ? "" : yb + " ") + (n == "지하철 개찰구" ? "개찰구" : n) + " 앞"
        }
        return (yb.isEmpty ? "" : yb + " ") + "안"
    }

    func georkkuro() {
        let j = chulJong, b = chulBeon
        chulJong = doJong; chulBeon = doBeon; doJong = j; doBeon = b
    }

    /// 다음 판(이사장님 결정 2026-12-01 「1」 걷는 데 위성 금지) 역 이름으로만 역을 확인 — 위성을 쓰지 않음.
    /// 나스 jeom/yeok.php a=chatgi(서울 지하철 역 목록)로 이름을 바로잡고 그 역의 호선을 받음. 하나면 저절로, 여럿이면 yeokHoseon 에서 고름
    @MainActor func hwagin() async -> String {
        if chatneunJung { return "확인하는 중입니다." }
        var q0 = yeok.trimmingCharacters(in: .whitespaces)
        if q0.hasSuffix("역") { q0 = String(q0.dropLast()) }
        if q0.isEmpty { return "역 이름을 먼저 넣어 주십시오." }
        chatneunJung = true
        defer { chatneunJung = false }
        guard let d = try? await Tongsin.shared.getSae("yeok.php", ["a": "chatgi", "q": q0]),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else {
            return "협회에 닿지 못했습니다. 역 이름은 넣으신 대로 두고 그릴 수 있습니다."
        }
        var irs: [String] = []; var hm: [String: [String]] = [:]
        for r in (o["rows"] as? [[String: Any]]) ?? [] {
            var nm = ((r["nm"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
            if nm.hasSuffix("역") { nm = String(nm.dropLast()) }
            let ho = ((r["hoseon"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
            if nm.isEmpty { continue }
            if hm[nm] == nil { irs.append(nm); hm[nm] = [] }
            if !ho.isEmpty && !(hm[nm]!.contains(ho)) { hm[nm]!.append(ho) }
        }
        if irs.isEmpty { return "\(Self.yeokBul(q0))을 서울 지하철 역 목록에서 찾지 못했습니다. 이름을 다시 넣으시거나, 넣으신 대로 그대로 그리셔도 됩니다." }
        if irs.count > 1 { return "이름이 비슷한 역이 여럿입니다. " + irs.map { Self.yeokBul($0) }.joined(separator: ", ") + ". 역 이름을 끝까지 넣어 주십시오." }
        let nm = irs[0], hos = hm[nm] ?? []
        yeok = nm; yeokHoseon = hos
        if hos.count == 1 { hoseon = hos[0] } else if !hos.contains(hoseon) { hoseon = "" }
        if hos.count == 1 { return "\(hos[0]) \(Self.yeokBul(nm))입니다. 이제 지금 선 출구 번호를 넣어 주십시오." }
        if hos.count > 1 { return "\(Self.yeokBul(nm))은 " + hos.joined(separator: ", ") + "이 지납니다. 서 계신 출구가 어느 호선 쪽인지 아시면 고르시고, 모르시면 그대로 두셔도 됩니다." }
        return "\(Self.yeokBul(nm))입니다. 이제 지금 선 출구 번호를 넣어 주십시오."
    }

    // MARK: 역 안 큰 단추판과 말

    static let KEUN_DANCHU = ["꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임",
        "계단 시작", "계단 끝", "올라가는 계단 시작", "내려가는 계단 시작",   // 다음 판 — 「계단 시작」(오르내림은 폰이 높이로)을 안드로이드와 같게
        "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림",
        "엘리베이터 탐", "엘리베이터 내림",
        "개찰구", "넓은 개찰구", "출구", "승강장", "스크린도어",
        "점자블록 갈림", "점자블록 끊김", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴", "기둥", "환승 통로", "화장실", "고객안내센터", "조심할 곳"]

    /// 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) 역 안 큰 단추 묶음 — 걸으며 만나는 차례로, 관계있는 것끼리(KEUN_DANCHU 와 같은 단추)
    static let MUKKEUM: [(String, [String])] = [
        ("방향", ["꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴"]),
        ("오르내림", ["계단 시작", "계단 끝", "올라가는 계단 시작", "내려가는 계단 시작",
            "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림", "엘리베이터 탐", "엘리베이터 내림"]),
        ("역 시설", ["출구", "개찰구", "넓은 개찰구", "승강장", "스크린도어", "환승 통로"]),
        ("바닥과 장애물", ["점자블록 갈림", "점자블록 끊김", "기둥", "조심할 곳"]),
        ("편의 시설", ["화장실", "고객안내센터"])]
    static let CHEUNG = ["지하 1층", "지하 2층", "지하 3층", "지하 4층", "지하 5층", "지하 6층", "지상 1층", "지상 2층", "지상 3층"]
    static let MARKS = ["넓은 개찰구", "출구", "승강장", "스크린도어", "점자블록 갈림", "기둥", "환승 통로", "화장실", "고객안내센터", "엘리베이터 탐", "엘리베이터 내림"] + CHEUNG

    /// 역 안 다른 표시 펼치기 — 층 표시가 먼저, 큰 단추판에 있는 것은 뺌
    static var deoPyosi: [String] {
        var bon = Set<String>()
        return (CHEUNG + JeomGeurigi.MARKS).filter { !KEUN_DANCHU.contains(danchuIreum($0)) && bon.insert($0).inserted }
    }

    static func pyosiIreum(_ dan: String) -> String { dan == "개찰구" ? "지하철 개찰구" : dan }
    static func danchuIreum(_ pyo: String) -> String { pyo == "지하철 개찰구" ? "개찰구" : pyo }

    static let BYEOLCHING: [String: String] = [
        "넓은개찰구": "넓은 개찰구", "장애인개찰구": "넓은 개찰구", "휠체어개찰구": "넓은 개찰구",
        "출구": "출구", "나가는곳": "출구",
        "승강장": "승강장", "타는곳": "승강장", "플랫폼": "승강장",
        "스크린도어": "스크린도어", "안전문": "스크린도어", "안전도어": "스크린도어",
        "점자블록갈림": "점자블록 갈림", "블록갈림": "점자블록 갈림", "갈림": "점자블록 갈림", "갈림길": "점자블록 갈림", "갈래길": "점자블록 갈림", "갈래": "점자블록 갈림", "점자블록갈라짐": "점자블록 갈림",
        "기둥": "기둥", "환승통로": "환승 통로", "환승": "환승 통로", "갈아타는곳": "환승 통로",
        "화장실": "화장실", "고객안내센터": "고객안내센터", "안내센터": "고객안내센터", "역무실": "고객안내센터",
        "엘리베이터탐": "엘리베이터 탐", "엘리베이터탔어": "엘리베이터 탐", "엘리베이터타": "엘리베이터 탐", "승강기탐": "엘리베이터 탐",
        "엘리베이터내림": "엘리베이터 내림", "엘리베이터내렸어": "엘리베이터 내림", "엘리베이터에서내": "엘리베이터 내림", "승강기내림": "엘리베이터 내림",
        "지하1층": "지하 1층", "지하2층": "지하 2층", "지하3층": "지하 3층", "지하4층": "지하 4층", "지하5층": "지하 5층", "지하6층": "지하 6층",
        "비1층": "지하 1층", "비2층": "지하 2층", "비3층": "지하 3층", "비4층": "지하 4층",
        "지상1층": "지상 1층", "지상2층": "지상 2층", "지상3층": "지상 3층", "1층": "지상 1층", "2층": "지상 2층", "3층": "지상 3층"
    ]

    /// 말 안에서 역 안 표시 찾기
    static func malChatgi(_ z: String) -> String? {
        if let m = MARKS.first(where: { MalSajeon.ttuk($0) == z }) { return m }
        if let m = BYEOLCHING[z] { return m }
        for k in BYEOLCHING.keys.sorted(by: { $0.count > $1.count }) where k.count >= 3 && z.contains(k) { return BYEOLCHING[k] }
        return nil
    }

    /// 오르내린 높이를 말로 — 역 한 층은 대개 5미터 안팎
    static func nopiMal(_ nopi: Double) -> String {
        if abs(nopi) < 1.0 { return "높이는 거의 그대로입니다." }
        let m = (abs(nopi) * 10).rounded() / 10
        let cheung = Int((abs(nopi) / 5.0).rounded())
        return "약 \(m)미터 \(nopi > 0 ? "올라가셨습니다" : "내려가셨습니다")" + (cheung >= 1 ? ", 한 층을 5미터로 보면 \(cheung)층쯤입니다." : ".")
    }
}

/// 그린 길에 붙는 역 정보
struct GrYeokJari: Codable { var jong: String; var beon: String }
struct GrYeok: Codable {
    var ireum: String
    var chulbal: GrYeokJari
    var dochak: GrYeokJari
    var toMak: String
    var hoseon: String? = nil   // 다음 판 — 3호선 등
}

/// 2.44.0 그리기 탭의 「지하철역 안 그리기」 칸
struct JabongYeokKan: View {
    @ObservedObject var y = JabongYeok.shared
    @ObservedObject var g = JeomGeurigi.shared
    @State private var pyeol = false
    @State private var malHal = ""
    @State private var jikjeop = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(pyeol ? "지하철역 안 그리기 접기" : "지하철역 안 그리기 펼치기 — 출구, 개찰구, 승강장 사이를 한 토막씩") { pyeol.toggle() }
                .buttonStyle(.borderedProminent)
            if pyeol {
                // 다음 판(이사장님 결정 2026-12-01 「1」 걷는 데 위성 금지) 위성으로 출구를 짐작하지 않음 — 봉사자가 역 이름과 출구 번호를 넣고, 역 이름은 이름으로만 확인
                Text("지금 서 계신 출구 앞에서 시작합니다. 역 이름과 출구 번호를 넣어 주십시오. 출구 번호는 출구 기둥이나 안내판에 있습니다. 위성은 쓰지 않습니다. 도착은 미리 고르지 않습니다. 다 걸으신 자리에서 여기가 끝을 누르시면 그 자리가 도착이 됩니다.")
                TextField("역 이름 — 예: 약수", text: $y.yeok).textFieldStyle(.roundedBorder).font(.title3)
                Button(y.chatneunJung ? "역 이름 확인하는 중입니다" : "역 이름 확인") {
                    Task { let mal = await y.hwagin(); malhagi(mal) }
                }.buttonStyle(.bordered)
                if y.yeokHoseon.count > 1 {
                    ForEach(y.yeokHoseon, id: \.self) { h in
                        Button("호선: \(h)" + (y.hoseon == h ? " — 골랐음" : "")) { y.hoseon = h; malhagi("\(h)로 골랐습니다.") }.buttonStyle(.bordered)
                    }
                }
                TextField("호선 — 예: 3호선(모르면 비움)", text: $y.hoseon).textFieldStyle(.roundedBorder).font(.title3)
                Text("지금 선 자리 — " + y.chulIreum)
                TextField(JabongYeok.beonMal(y.chulJong), text: $y.chulBeon).textFieldStyle(.roundedBorder).font(.title3)
                Button(y.junbiDoem ? "맞습니다 — \(y.chulIreum) 앞에서 시작" : "시작 — 아직 넣을 것이 남았습니다") {
                    guard y.junbiDoem else { malhagi(y.bijin); return }
                    let ci = y.chulIreum, gj = y.gilJeongbo()
                    y.chulBeon = ""   // 다음 토막은 그 자리에서 새로 넣게
                    if JabongMalgeotgi.sseunda && !MalDeutgi.heorakItda { MalDeutgi.heorak { _ in g.sijak(chulbal: ci, yeok: gj, dochak: "") } } else { g.sijak(chulbal: ci, yeok: gj, dochak: "") }
                }.buttonStyle(.borderedProminent)
                // 역 안에서 이어 그릴 때 — 출구가 아닌 자리(개찰구·승강장 등)에서 시작
                Button(jikjeop ? "출구가 아닌 자리에서 시작하기 접기" : "출구가 아닌 자리에서 시작하기 — 개찰구, 승강장 타는 곳 등") { jikjeop.toggle() }.buttonStyle(.bordered)
                if jikjeop {
                    ForEach(JabongYeok.JARI, id: \.self) { j in
                        Button("지금 선 자리: \(j)" + (y.chulJong == j ? " — 골랐음" : "")) { y.chulJong = j; y.chulBeon = ""; malhagi("\(j)로 골랐습니다. " + JabongYeok.beonMal(j)) }.buttonStyle(.bordered)
                    }
                }
            }
        }
        .onAppear { if y.chulJong.isEmpty { y.chulJong = "출구" } }
    }

    private func malhagi(_ t: String) {
        if Seoljeong.shared.malKyeojim { SoriEngine.shared.mal(t) } else { UIAccessibility.post(notification: .announcement, argument: t) }
    }
}
