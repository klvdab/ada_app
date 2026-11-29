// 아이폰 자봉 2.44.0 (261130-I43, 이사장님 지시 2026-11-29 자봉 6단계) — 지하철역 안 점지도 그리기
// 안드로이드 JbYeok.kt 와 같음.
//   1. 출발 자리를 정해진 곳에서 — 역 안은 위성이 닿지 않으므로 「약수역 9번 출구」 「개찰구 앞」 「승강장 3-2 타는 곳」처럼 정해진 자리에서 시작
//      역 이름과 가까운 출구는 땅 위에 있을 때 위성으로 미리 찾음(나스 jeom/yeok.php a=gakkaun·chulgu)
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
    struct Gakkaun: Identifiable { var id: String { ireum }; let ireum: String; let meter: Int }
    @Published var gakkaunYeok: [Gakkaun] = []
    @Published var gakkaunChulgu: [Gakkaun] = []   // ireum 에 출구 번호
    @Published var chatneunJung = false

    static func yeokBul(_ y: String) -> String {
        let s = y.trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? "" : (s.hasSuffix("역") ? s : s + "역")
    }

    /// 정해진 자리 이름 — 약수역 9번 출구, 약수역 개찰구 앞(상일동 방면), 약수역 승강장 3-2 타는 곳
    static func jariIreum(_ y: String, _ jong: String, _ beon: String) -> String {
        let yb = yeokBul(y)
        var b = beon.trimmingCharacters(in: .whitespaces)
        let ap = yb.isEmpty ? "" : yb + " "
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

    var junbiDoem: Bool {
        !yeok.trimmingCharacters(in: .whitespaces).isEmpty && !chulJong.isEmpty && !doJong.isEmpty &&
        !(chulJong == doJong && chulBeon.trimmingCharacters(in: .whitespaces) == doBeon.trimmingCharacters(in: .whitespaces))
    }

    var bijin: String {
        if yeok.trimmingCharacters(in: .whitespaces).isEmpty { return "역 이름을 먼저 넣어 주십시오. 땅 위에서 가까운 역 찾기를 누르시면 저절로 들어갑니다." }
        if chulJong.isEmpty { return "출발 자리를 골라 주십시오." }
        if doJong.isEmpty { return "도착 자리를 골라 주십시오." }
        if chulJong == doJong && chulBeon.trimmingCharacters(in: .whitespaces) == doBeon.trimmingCharacters(in: .whitespaces) { return "출발 자리와 도착 자리가 같습니다. 한 토막은 서로 다른 두 자리 사이를 그립니다." }
        return ""
    }

    func gilJeongbo() -> GrYeok {
        GrYeok(ireum: Self.yeokBul(yeok), chulbal: GrYeokJari(jong: chulJong, beon: chulBeon.trimmingCharacters(in: .whitespaces)),
               dochak: GrYeokJari(jong: doJong, beon: doBeon.trimmingCharacters(in: .whitespaces)), toMak: chulJong + "→" + doJong)
    }

    func georkkuro() {
        let j = chulJong, b = chulBeon
        chulJong = doJong; chulBeon = doBeon; doJong = j; doBeon = b
    }

    /// 땅 위에서 가까운 역과 출구 찾기 — 이름이 비었으면 가장 가까운 역을 넣음
    @MainActor func chatgi(lat: Double, lon: Double) async -> String {
        if chatneunJung { return "찾는 중입니다." }
        chatneunJung = true
        defer { chatneunJung = false }
        let q = ["lat": String(format: "%.6f", lat), "lon": String(format: "%.6f", lon)]
        var ys: [Gakkaun] = []
        if let d = try? await Tongsin.shared.getSae("yeok.php", q.merging(["a": "gakkaun"]) { $1 }),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let rows = o["rows"] as? [[String: Any]] {
            for r in rows {
                let y = (r["yeok"] as? String) ?? ""
                if !y.isEmpty && !ys.contains(where: { $0.ireum == y }) { ys.append(Gakkaun(ireum: y, meter: (r["meter"] as? Int) ?? 0)) }
            }
        }
        gakkaunYeok = ys
        if yeok.trimmingCharacters(in: .whitespaces).isEmpty, let f = ys.first { yeok = f.ireum }
        var cs: [Gakkaun] = []
        let y0 = yeok.hasSuffix("역") ? String(yeok.dropLast()) : yeok
        if let d = try? await Tongsin.shared.getSae("yeok.php", q.merging(["a": "chulgu", "yeok": y0]) { $1 }),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let rows = o["rows"] as? [[String: Any]] {
            for r in rows {
                let b = (r["beon"] as? String) ?? ""
                if !b.isEmpty && !cs.contains(where: { $0.ireum == b }) { cs.append(Gakkaun(ireum: b, meter: (r["meter"] as? Int) ?? 0)) }
            }
        }
        gakkaunChulgu = Array(cs.sorted { $0.meter < $1.meter }.prefix(4))
        if ys.isEmpty { return "가까운 지하철역을 찾지 못했습니다. 역 이름을 직접 넣어 주십시오." }
        guard let c0 = gakkaunChulgu.first else { return "가까운 역은 \(Self.yeokBul(yeok))입니다. 출구 번호는 찾지 못했습니다." }
        return "가까운 역은 \(Self.yeokBul(yeok))입니다. 가장 가까운 출구는 \(c0.ireum)번 출구, 약 \(c0.meter)미터입니다."
    }

    // MARK: 역 안 큰 단추판과 말

    static let KEUN_DANCHU = ["꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임",
        "올라가는 계단 시작", "내려가는 계단 시작", "계단 끝",
        "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림",
        "엘리베이터 탐", "엘리베이터 내림",
        "개찰구", "넓은 개찰구", "출구", "승강장", "스크린도어",
        "점자블록 갈림", "점자블록 끊김", "기둥", "환승 통로", "화장실", "고객안내센터", "조심할 곳"]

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
        "점자블록갈림": "점자블록 갈림", "블록갈림": "점자블록 갈림", "갈림": "점자블록 갈림", "점자블록갈라짐": "점자블록 갈림",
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
}

/// 2.44.0 그리기 탭의 「지하철역 안 그리기」 칸
struct JabongYeokKan: View {
    @ObservedObject var y = JabongYeok.shared
    @ObservedObject var g = JeomGeurigi.shared
    @State private var pyeol = false
    @State private var malHal = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(pyeol ? "지하철역 안 그리기 접기" : "지하철역 안 그리기 펼치기 — 출구, 개찰구, 승강장 사이를 한 토막씩") { pyeol.toggle() }
                .buttonStyle(.borderedProminent)
            if pyeol {
                Text("역 안은 위성이 닿지 않으므로 정해진 자리에서 시작해 정해진 자리에서 마칩니다. 출구에서 개찰구까지, 개찰구에서 승강장까지처럼 한 토막씩 그리시고, 가는 쪽과 오는 쪽을 따로 그려 주십시오. 땅 위 출구에서 시작하실 때는 먼저 가까운 역 찾기를 누르십시오.")
                Button(y.chatneunJung ? "찾는 중입니다" : "가까운 역 찾기 — 땅 위에서 위성으로") {
                    guard let w = WichiEngine.shared.jigeum else { malhagi("위성 자리를 아직 받지 못했습니다. 땅 위에서 잠시 뒤 다시 눌러 주시거나 역 이름을 직접 넣어 주십시오."); return }
                    Task { let mal = await y.chatgi(lat: w.lat, lon: w.lon); malhagi(mal) }
                }.buttonStyle(.bordered)
                TextField("역 이름 — 예: 약수", text: $y.yeok).textFieldStyle(.roundedBorder).font(.title3)
                ForEach(Array(y.gakkaunYeok.dropFirst().prefix(2))) { e in
                    Button("\(JabongYeok.yeokBul(e.ireum))으로 바꾸기 — 약 \(e.meter)미터") { y.yeok = e.ireum; malhagi("\(JabongYeok.yeokBul(e.ireum))으로 정했습니다.") }.buttonStyle(.bordered)
                }
                ForEach(y.gakkaunChulgu) { c in
                    Button("\(c.ireum)번 출구에서 출발 — 약 \(c.meter)미터") {
                        y.chulJong = "출구"; y.chulBeon = c.ireum
                        malhagi("출발 자리를 \(y.chulIreum)로 정했습니다. 이제 도착 자리를 골라 주십시오.")
                    }.buttonStyle(.bordered)
                }
                Text("출발 자리 — 지금 " + (y.chulJong.isEmpty ? "고르지 않음" : y.chulIreum))
                ForEach(JabongYeok.JARI, id: \.self) { j in
                    Button("출발: \(j)" + (y.chulJong == j ? " — 골랐음" : "")) { y.chulJong = j; malhagi("출발 자리를 \(j)로 골랐습니다. " + JabongYeok.beonMal(j)) }.buttonStyle(.bordered)
                }
                if !y.chulJong.isEmpty { TextField("출발 " + JabongYeok.beonMal(y.chulJong), text: $y.chulBeon).textFieldStyle(.roundedBorder).font(.title3) }
                Text("도착 자리 — 지금 " + (y.doJong.isEmpty ? "고르지 않음" : y.doIreum))
                ForEach(JabongYeok.JARI, id: \.self) { j in
                    Button("도착: \(j)" + (y.doJong == j ? " — 골랐음" : "")) { y.doJong = j; malhagi("도착 자리를 \(j)로 골랐습니다. " + JabongYeok.beonMal(j)) }.buttonStyle(.bordered)
                }
                if !y.doJong.isEmpty { TextField("도착 " + JabongYeok.beonMal(y.doJong), text: $y.doBeon).textFieldStyle(.roundedBorder).font(.title3) }
                Button(y.junbiDoem ? "역 안 걷기 시작 — \(y.chulIreum)에서 \(y.doIreum)까지" : "역 안 걷기 시작 — 아직 고를 것이 남았습니다") {
                    guard y.junbiDoem else { malhagi(y.bijin); return }
                    let ci = y.chulIreum, di = y.doIreum, gj = y.gilJeongbo()
                    if JabongMalgeotgi.sseunda && !MalDeutgi.heorakItda { MalDeutgi.heorak { _ in g.sijak(chulbal: ci, yeok: gj, dochak: di) } } else { g.sijak(chulbal: ci, yeok: gj, dochak: di) }
                }.buttonStyle(.borderedProminent)
                if !y.chulJong.isEmpty && !y.doJong.isEmpty {
                    Button("거꾸로 — 오는 쪽 그리기로 출발과 도착 바꾸기") {
                        y.georkkuro()
                        malhagi("출발과 도착을 바꿨습니다. \(y.chulIreum)에서 \(y.doIreum)까지입니다.")
                    }.buttonStyle(.bordered)
                }
            }
        }
    }

    private func malhagi(_ t: String) {
        if Seoljeong.shared.malKyeojim { SoriEngine.shared.mal(t) } else { UIAccessibility.post(notification: .announcement, argument: t) }
    }
}
