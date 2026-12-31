// 즐겨찾기 — 자주 가는 곳. 폰 안에 담고, 요즘 쓴 곳이 맨 위로 옵니다.
// 담기는 것은 반드시 주소와 함께(2026-09-11 이사장님 지시).
import Foundation

struct JeulgyeoHang: Codable, Identifiable, Hashable {
    var ireum: String
    var juso: String
    var lat: Double
    var lon: Double
    var ttae: Date
    var id: String { "\(ireum)|\(lat)|\(lon)" }
    var jangso: Jangso { Jangso(ireum: ireum, juso: juso, lat: lat, lon: lon) }
}

final class Jeulgyeo: ObservableObject {
    static let shared = Jeulgyeo()
    @Published private(set) var mokrok: [JeulgyeoHang] = []
    private let pail: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("gilnun", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        pail = dir.appendingPathComponent("jeulgyeo.json")
        if let d = try? Data(contentsOf: pail), let l = try? JSONDecoder().decode([JeulgyeoHang].self, from: d) {
            mokrok = l
        }
    }

    func itna(_ j: Jangso) -> Bool {
        mokrok.contains { $0.ireum == j.ireum || (abs($0.lat - j.lat) < 0.00005 && abs($0.lon - j.lon) < 0.00005) }
    }

    @discardableResult
    func damgi(_ j: Jangso) -> Bool {
        guard !itna(j) else { return false }
        mokrok.insert(JeulgyeoHang(ireum: j.ireum, juso: j.juso, lat: j.lat, lon: j.lon, ttae: Date()), at: 0)
        jeojang()
        Girok.shared.namgi("jeulgyeo_damgi", [:])
        return true
    }

    /// 2.516.9 담아 둔 이름만 바꿈(자리는 그대로) — 이사장님이 「예」라고 하신 뒤에만
    func ireumBakkugi(_ jeon: String, _ sae: String) {
        if let i = mokrok.firstIndex(where: { $0.ireum == jeon }) { mokrok[i].ireum = sae; jeojang() }
        gatdeonBureogi()
        if let i = gatdeon.firstIndex(where: { $0.ireum == jeon }) {
            gatdeon[i].ireum = sae
            if let d = try? JSONEncoder().encode(gatdeon) { try? d.write(to: gatdeonPail, options: .atomic) }
        }
        Girok.shared.namgi("jeulgyeo_ireum_gochim", [:])
    }

    func jiugi(_ h: JeulgyeoHang) {
        mokrok.removeAll { $0.id == h.id }
        jeojang()
    }

    /// 쓴 곳을 맨 위로
    func sseum(_ j: Jangso) {
        guard let i = mokrok.firstIndex(where: { $0.ireum == j.ireum }) else { return }
        var h = mokrok.remove(at: i)
        h.ttae = Date()
        mokrok.insert(h, at: 0)
        jeojang()
    }

    // 2.516.4 과제 12(이사장님 12-25 「말을 조금 다르게 해도 즐겨찾기·다녀온 곳에서 알아듣게」) — 가 본 곳 30곳을 폰 안에 담음
    @Published private(set) var gatdeon: [JeulgyeoHang] = []
    private lazy var gatdeonPail: URL = pail.deletingLastPathComponent().appendingPathComponent("gatdeon.json")
    func gatdeonBureogi() {
        if gatdeon.isEmpty, let d = try? Data(contentsOf: gatdeonPail), let l = try? JSONDecoder().decode([JeulgyeoHang].self, from: d) { gatdeon = l }
    }
    func gatdeonGot(_ j: Jangso) {
        gatdeonBureogi()
        gatdeon.removeAll { $0.ireum == j.ireum }
        gatdeon.insert(JeulgyeoHang(ireum: j.ireum, juso: j.juso, lat: j.lat, lon: j.lon, ttae: Date()), at: 0)
        if gatdeon.count > 30 { gatdeon.removeLast(gatdeon.count - 30) }
        if let d = try? JSONEncoder().encode(gatdeon) { try? d.write(to: gatdeonPail, options: .atomic) }
    }
    /// 글자 하나둘 다르게 말씀하셔도 즐겨찾기·다녀온 곳에서 찾음(「현충원」→「국립서울현충원」, 「약수 더 시티」→「약수역더시티」)
    func biseutan(_ q: String) -> (Jangso, Bool)? {
        gatdeonBureogi()
        let qz = Jeulgyeo.ttuk(q)
        guard qz.count >= 2 else { return nil }
        var choe: (Jangso, Bool, Int)? = nil
        for (l, jg) in [(mokrok, true), (gatdeon, false)] {
            for h in l {
                let hz = Jeulgyeo.ttuk(h.ireum)
                guard hz.count >= 2 else { continue }
                // 열셋째 과제 — 3호선을 말씀하셨는데 6호선을 권하지 않음
                if let a = qz.range(of: "[0-9]호선", options: .regularExpression), let b = hz.range(of: "[0-9]호선", options: .regularExpression), qz[a] != hz[b] { continue }
                // 교차로·사거리·정류장 같은 이름은 말씀에 그 말이 있을 때만(12-25 「국립현충원교차로」 일)
                if hz.range(of: "(교차로|사거리|삼거리|오거리|입구|정류장|정류소|주차장|출구)$", options: .regularExpression) != nil,
                   qz.range(of: "(교차로|사거리|삼거리|오거리|입구|정류장|정류소|주차장|출구)", options: .regularExpression) == nil { continue }
                var jeom = -1
                if hz == qz { jeom = 100 }
                else if qz.count >= (jg ? 3 : 4) && hz.contains(qz) { jeom = 80 - (hz.count - qz.count) }   // 이름 일부 — 다녀온 곳은 네 글자 넘게(「서울역」이 「수원역」으로 가지 않게)
                else if jg && hz.count >= 3 && qz.contains(hz) { jeom = 70 }
                else {
                    let d = Jeulgyeo.geori(Array(qz), Array(hz))
                    let mx = max(qz.count, hz.count)
                    let heo = mx >= 8 ? 2 : (mx >= 5 ? 1 : 0)
                    if d <= heo { jeom = 60 - d * 10 }
                }
                if jeom >= 0 { jeom += jg ? 5 : 0; if choe == nil || jeom > choe!.2 { choe = (h.jangso, jg, jeom) } }
            }
        }
        return choe.map { ($0.0, $0.1) }
    }
    static func ttuk(_ s: String) -> String {
        s.replacingOccurrences(of: #"[\s.,·()\-]"#, with: "", options: .regularExpression)
    }
    /// 글자 단위로 몇 글자 다른가
    static func geori(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }; if b.isEmpty { return a.count }
        var p = Array(0...b.count)
        for i in 1...a.count {
            var c = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count { c[j] = min(p[j] + 1, c[j-1] + 1, p[j-1] + (a[i-1] == b[j-1] ? 0 : 1)) }
            p = c
        }
        return p[b.count]
    }

    private func jeojang() {
        if let d = try? JSONEncoder().encode(mokrok) { try? d.write(to: pail, options: .atomic) }
    }
}
