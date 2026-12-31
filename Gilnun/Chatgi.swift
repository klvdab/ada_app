// 찾기 — 나스 자료 창고에 묻는 일을 한 곳에 모읍니다(웹 길눈이 쓰던 자료 창고를 그대로 씀).
//   jeom.php a=jangso      이름·주소로 곳 찾기(가까운 곳부터)
//   jeom.php a=jimyeong    좌표를 주소로
//   jarimal.php            지금 내 자리를 한 문장으로(가까운 출구·건물까지)
//   chatta.php a=gil       지금 달리는 길 이름과 동네
//   neagori.php            둘레의 사거리·갈림길
import Foundation

struct Jangso: Hashable, Identifiable, Codable {
    var ireum: String
    var juso: String
    var lat: Double
    var lon: Double
    var id: String { "\(ireum)|\(lat)|\(lon)" }
}

struct Neagori {
    let lat: Double
    let lon: Double
    let mal: String
}

enum Chatgi {
    static func su(_ v: Any?) -> Double? {
        if let d = v as? Double { return d }
        if let n = v as? NSNumber { return n.doubleValue }
        if let s = v as? String { return Double(s) }
        return nil
    }

    static func json(_ pail: String, _ q: [String: String]) async -> [String: Any]? {
        guard let d = try? await Tongsin.shared.get(pail, q),
              let o = try? JSONSerialization.jsonObject(with: d.data) as? [String: Any] else { return nil }
        return o
    }

    private static func jari(_ q: inout [String: String]) {
        if let w = WichiEngine.shared.jigeum {
            q["lat"] = String(format: "%.6f", w.lat)
            q["lon"] = String(format: "%.6f", w.lon)
        }
    }

    /// 2.504.0 (이사장님 2026-12-11 「1」 5번) 그 곳 이름으로 둘레 찾기(dulle.php)를 물어 안내 전화를 받음 — 이름, 전화
    static func anaeJeonhwa(_ ireum: String, _ lat: Double, _ lon: Double) async -> (String, String)? {
        let q = ["a": "chatgi", "q": ireum, "lat": String(format: "%.6f", lat), "lon": String(format: "%.6f", lon)]
        guard let o = await json("dulle.php", q) else { return nil }
        let rows = (o["rows"] as? [[String: Any]]) ?? []
        for r in rows {
            let ph = (r["jeonhwa"] as? String) ?? ""
            let nm = (r["ireum"] as? String) ?? ""
            if !ph.isEmpty, nm.replacingOccurrences(of: " ", with: "").contains(ireum.replacingOccurrences(of: " ", with: "")) { return (nm, ph) }
        }
        return nil
    }

    /// 이름이나 주소로 곳 찾기 — 못 받으면 nil, 없으면 빈 목록
    /// 2.504.0 (261213-I119, 이사장님 12-13 23시 49분 「부산시청 가자」에 부산시청우체국을 찾던 일) 특별시·광역시 시청은 정식 이름으로 찾음
    static let sicheongIreum: [String: String] = ["서울시청": "서울특별시청", "부산시청": "부산광역시청", "대구시청": "대구광역시청", "인천시청": "인천광역시청",
                                                 "광주시청": "광주광역시청", "대전시청": "대전광역시청", "울산시청": "울산광역시청", "세종시청": "세종특별자치시청"]

    /// 2.509.0 (261220, 이사장님 「대전 국립묘지」) 흔히 부르는 이름으로 못 찾으면 공식 이름으로 다시
    static let DAREUN: [(String, [String])] = [("국립묘지", ["현충원", "민주묘지", "호국원"]), ("현충사", ["현충원"])]
    /// 2.512.0 (261220, 이사장님 13시 53분 시험 — 「대전 국립 현충원 가자」를 못 알아듣던 일) 낱말이 끼거나 차례가 달라 못 찾으면 다시 찾을 말들 — (찾을 말, 찾은 이름에 꼭 있어야 할 낱말)
    static func dasiMal(_ mal: String) -> [(String, String)] {
        var t: [String] = []
        for w in mal.split(separator: " ").map(String.init) {
            if let k = ["국립", "시립", "도립", "구립"].first(where: { w.hasPrefix($0) && w.count > $0.count + 1 }) { t += [k, String(w.dropFirst(k.count))] } else { t.append(w) }
        }
        guard t.count >= 2 else { return [] }
        var r: [(String, String)] = []
        func neo(_ a: [String], _ p: String) { let m = a.joined(separator: " "); if m != mal, !r.contains(where: { $0.0 == m }) { r.append((m, p)) } }
        for (i, w) in t.enumerated() where ["국립", "시립", "도립", "구립"].contains(w) { var a = t; a.remove(at: i); if !a.isEmpty { neo(a, w) } }
        if t.count >= 3 { for i in 1..<(t.count - 1) { var a = t; let w = a.remove(at: i); neo(a, w) } }
        neo([t.joined()], "")
        if t.count == 2 { neo([t[1], t[0]], "") }
        return Array(r.prefix(5))
    }
    /// 2.509.0 (261220, 이사장님 1시 12분 시험 — 「버스 가는 고속버스는 없습니다」, 「박물관 가는 비행기는 없습니다」) 섬 이름만 말씀하시면 그 섬 — 「제주도」에 제주도 민속자연사박물관을 고른 일
    static let SEOM_IREUM: [String: Jangso] = ["해운대": Jangso(ireum: "해운대", juso: "부산광역시 해운대구", lat: 35.1587, lon: 129.1604), "제주도": Jangso(ireum: "제주도", juso: "제주특별자치도 제주시", lat: 33.4996, lon: 126.5312), "제주": Jangso(ireum: "제주도", juso: "제주특별자치도 제주시", lat: 33.4996, lon: 126.5312),
                                               "울릉도": Jangso(ireum: "울릉도", juso: "경상북도 울릉군", lat: 37.4845, lon: 130.9057)]
    static func jangso(_ mal: String) async -> [Jangso]? {
        if let s = SEOM_IREUM[mal.replacingOccurrences(of: " ", with: "")] { return [s] }
        let l = await got(mal)   // 열셋째 과제
        if let l = l, !l.isEmpty { return l }
        // 2.514.0 (261220 전국 시험) 「서울 용산구청」, 「부산 중구청」, 「수원 장안구청」처럼 지역을 붙이면 못 찾던 일 —
        //   지역 이름을 떼고 그 지역 가운데에서 찾은 뒤, 정말 그 지역에 있는 곳만 남김
        let t0 = mal.split(separator: " ").map(String.init)
        if t0.count >= 2 {
            for j in Gyeonggye.shared.ireumChatgi(t0[0]) {
                let nam = t0.dropFirst().joined(separator: " ")
                if let x = await jangso1(nam, j.la, j.lo)?.filter({ j.matna($0.lat, $0.lon) }), !x.isEmpty {
                    Girok.shared.namgi("jiyeok_chatgi", ["mal": String(mal.prefix(30)), "su": x.count])
                    return x
                }
            }
        }
        for (m, p) in dasiMal(mal) {
            if let x = await jangso1(m)?.filter({ p.isEmpty || ($0.ireum + $0.juso).contains(p) }), !x.isEmpty { return x }
        }
        for (a, bs) in DAREUN where mal.contains(a) { for b in bs { if let m = await jangso1(mal.replacingOccurrences(of: a, with: b)), !m.isEmpty { return m } } }
        return l
    }
    /// 2.516.9 (할일장 대클 6번, 이사장님 12-27 14시 59분 「1」) 둘레 400미터 안에서 이름이 한두 글자만 다른 정식 장소 — 받아쓰기가 잘못 들은 이름 바로잡기
    ///   (26일 국립외교원 옆에서 「국립괴교원」으로 담긴 일). 같은 이름이거나 없으면 nil
    static func bareunIreum(_ nm: String, _ la: Double, _ lo: Double) async -> Jangso? {
        let z = Array(nm.replacingOccurrences(of: " ", with: ""))
        guard z.count >= 3 else { return nil }
        var mok: [Jangso] = []
        for q in Set([nm, String(z.prefix(2)), String(z.prefix(max(2, z.count / 2)))]) { if let r = await jangso1(q, la, lo) { mok += r } }
        let hubo = mok.compactMap { j -> (Jangso, Int, Double)? in
            let g = WichiEngine.geori(la, lo, j.lat, j.lon)
            guard g <= 400 else { return nil }
            let jz = Array(j.ireum.replacingOccurrences(of: " ", with: ""))
            guard jz != z, jz.count == z.count else { return nil }   // 글자 수가 같고 한두 글자만 바뀐 것(「약수역더시티」→「약수더시티」처럼 빠진 것은 그대로 둠)
            let d = Jeulgyeo.geori(z, jz)
            guard d >= 1, d <= max(1, z.count / 4) else { return nil }
            return (j, d, g)
        }
        return hubo.min { $0.1 != $1.1 ? $0.1 < $1.1 : $0.2 < $1.2 }?.0
    }

    /// 열셋째 과제 — 이름이 아닌 말을 떼고 찾고, 같은 이름은 가까운 곳부터. 가까이에 없으면 지금 계신 시·도를 붙여 한 번 더(안드로이드와 같음)
    private static func got(_ q0: String) async -> [Jangso]? {
        guard let w = await MainActor.run(body: { WichiEngine.shared.jigeum }) else { return await jangso1(q0) }
        let sido = await MainActor.run { JiyeokEngine.shared.majimak?.sido ?? "" }
        let q = GotGoreugi.dadeum(q0)
        func ge(_ j: Jangso) -> Double { WichiEngine.geori(w.lat, w.lon, j.lat, j.lon) }
        if let jr = GotGoreugi.jongRyu(q), let l = await jangso1(jr), l.contains(where: { GotGoreugi.gateun($0.ireum, jr) && ge($0) <= GotGoreugi.MEOLDA }) {
            return GotGoreugi.goreugi(l, jr, ge)
        }
        guard let l0 = await jangso1(q) else { return nil }
        let l = GotGoreugi.goreugi(l0, q, ge)
        guard !sido.isEmpty, GotGoreugi.meonBiseut(l.first?.ireum, l.first.map(ge) ?? 0, q) else { return l }
        let b = GotGoreugi.goreugi(await jangso1(sido + " " + q) ?? [], q, ge)
        guard let c = b.first, !GotGoreugi.meonBiseut(c.ireum, ge(c), q) else { return l }
        Girok.shared.namgi("got_sido_dasi", ["mal": String(q.prefix(20)), "got": String(c.ireum.prefix(20))])
        return b + l.filter { j in !b.contains { $0.ireum == j.ireum && $0.juso == j.juso } }
    }

    private static func jangso1(_ mal: String, _ gLa: Double? = nil, _ gLo: Double? = nil) async -> [Jangso]? {
        let mal0 = mal.replacingOccurrences(of: " ", with: "")
        let jeongsik = sicheongIreum[mal0]
        var q = ["a": "jangso", "q": jeongsik ?? mal]
        jari(&q)
        if let a = gLa, let b = gLo { q["lat"] = String(format: "%.6f", a); q["lon"] = String(format: "%.6f", b) }
        guard let o = await json("jeom.php", q) else { return nil }
        let rows = (o["rows"] as? [[String: Any]]) ?? []
        var l: [Jangso] = rows.compactMap { r in
            guard let la = su(r["lat"]), let lo = su(r["lon"]) else { return nil }
            return Jangso(ireum: (r["ireum"] as? String) ?? "", juso: (r["juso"] as? String) ?? "", lat: la, lon: lo)
        }
        // 2.504.0 (261213-I119) 이름이 꼭 같은 곳을 맨 앞으로(「수원시청」에 수원시청역이 먼저 나오던 일)
        if let i = l.firstIndex(where: { let n = $0.ireum.replacingOccurrences(of: " ", with: ""); return n == mal0 || n == jeongsik }), i > 0 {
            l.insert(l.remove(at: i), at: 0)
        }
        return l
    }

    static func juso(_ lat: Double, _ lon: Double) async -> String? {
        let q = ["a": "jimyeong", "lat": String(format: "%.6f", lat), "lon": String(format: "%.6f", lon)]
        guard let o = await json("jeom.php", q) else { return nil }
        let j = (o["juso"] as? String) ?? ""
        return j.isEmpty ? nil : j
    }

    static func jarimal(_ lat: Double, _ lon: Double) async -> String? {
        let q = ["lat": String(format: "%.6f", lat), "lon": String(format: "%.6f", lon)]
        guard let o = await json("jarimal.php", q) else { return nil }
        let m = (o["mal"] as? String) ?? ""
        return m.isEmpty ? nil : m
    }

    static func gil(_ lat: Double, _ lon: Double) async -> (gil: String, dong: String)? {
        let q = ["a": "gil", "lat": String(format: "%.5f", lat), "lon": String(format: "%.5f", lon)]
        guard let o = await json("chatta.php", q) else { return nil }
        return ((o["gil"] as? String) ?? "", (o["dong"] as? String) ?? "")
    }

    static func neagori(_ lat: Double, _ lon: Double) async -> [Neagori]? {
        let q = ["lat": String(format: "%.5f", lat), "lon": String(format: "%.5f", lon), "ban": "1000"]
        guard let o = await json("neagori.php", q) else { return nil }
        let rows = (o["rows"] as? [[String: Any]]) ?? []
        return rows.compactMap { r in
            guard let la = su(r["lat"]), let lo = su(r["lon"]) else { return nil }
            return Neagori(lat: la, lon: lo, mal: (r["mal"] as? String) ?? "")
        }
    }
}
