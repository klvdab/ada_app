import Foundation

/// 2.516.18 열셋째 과제 곳 찾기(이사장님 12-31 16시 58분 「하고 싶은대로 해」, 방안은 16시 45분 보고, 두 폰 같음)
///   「가까운 태백산맥」이 231킬로미터, 「태백산맥 식당」이 169킬로미터 떨어진 곳을, 「중부 경찰서」가 양산경찰서를 찾던 일 —
///   이름이 아닌 말을 떼고 찾고, 이름이 같은 곳은 가까운 곳부터, 가까이에 꼭 같은 이름이 없으면 지금 계신 시·도를 붙여 한 번 더 찾음
enum GotGoreugi {
    private static let AP = "^((제일|가장|여기서|여기|이|내|지금|우리)\\s+)*(가까운|근처|주변|둘레|가까이|근처에|주변에|둘레에|이근처|이주변)(에)?(\\s*(있는|에 있는))?\\s+"
    private static let DWI = "\\s+(근처|주변|둘레|부근)$"
    private static let JONG = "\\s+(식당|음식점|맛집|가게|매장)$"
    private static let JIYEOK_KKEUT = "(역|동|구|시|군|읍|면|리|도|로|길|가|출구|대학교|대|공원|시장)$"
    private static let SIDO = ["서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종", "경기", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주"]
    private static let KKORI = ["교차로", "사거리", "삼거리", "오거리", "네거리", "정류장", "정류소", "주차장", "충전소", "별관", "영업점", "우체국"]
    static let MEOLDA = 30_000.0

    private static func itda(_ s: String, _ p: String) -> Bool { s.range(of: p, options: .regularExpression) != nil }
    private static func ppae(_ s: String, _ p: String) -> String { s.replacingOccurrences(of: p, with: "", options: .regularExpression) }
    private static func ttuk(_ s: String) -> String { ppae(s, "[\\s.,·()\\-]") }
    private static func trim(_ s: String) -> String { s.trimmingCharacters(in: .whitespaces) }

    /// 이름이 아닌 말을 뗌 — 「가까운 태백산맥」은 「태백산맥」. 떼고 남는 것이 없으면 그대로
    static func dadeum(_ q: String) -> String {
        let r = trim(ppae(ppae(trim(q), AP), DWI))
        return ttuk(r).count >= 2 ? r : trim(q)
    }
    /// 「태백산맥 식당」의 「태백산맥」 — 역·동네·길 이름 뒤의 식당은 그 둘레 식당이라는 뜻이므로 떼지 않음
    static func jongRyu(_ q: String) -> String? {
        let t = trim(q)
        guard itda(t, JONG) else { return nil }
        let a = trim(ppae(t, JONG))
        guard a.count >= 2, !itda(a, JIYEOK_KKEUT), !SIDO.contains(ttuk(a)) else { return nil }
        return a
    }
    /// 말씀에 지역이 들었는가
    static func jiyeokMal(_ q: String) -> Bool {
        let t = trim(q).split(separator: " ").map(String.init)
        guard let c = t.first else { return false }
        if SIDO.contains(where: { c.hasPrefix($0) }) { return true }
        return t.count >= 2 && t.dropLast().contains { (2...6).contains($0.count) && itda($0, "[가-힣](시|군|구|도|동|읍|면)$") }
    }
    private static func ppaen(_ s: String) -> String { ["특별자치시", "특별자치도", "특별시", "광역시"].reduce(ttuk(s)) { $0.replacingOccurrences(of: $1, with: "") } }
    private static func ap(_ s: String) -> String {
        guard let h = SIDO.first(where: { s.hasPrefix($0) && s.count >= $0.count + 3 }) else { return s }
        return String(s.dropFirst(h.count))
    }
    /// 말씀하신 이름과 같은가 — 「중부 경찰서」와 서울중부경찰서는 같은 이름으로 봄
    static func gateun(_ ireum: String, _ q: String) -> Bool {
        let n = ppaen(ireum), z = ppaen(q)
        // 「해운대역」과 해운대역 부산2호선도 같은 곳
        return z.count >= 2 && (n == z || (z.hasSuffix("역") && n.hasPrefix(z) && n.hasSuffix("선")) || ap(n) == ap(z) || ttuk(ireum).replacingOccurrences(of: "특별자치시|특별시|광역시", with: "시", options: .regularExpression) == ttuk(q))
    }
    static func kkori(_ ireum: String, _ q: String) -> Bool {
        let n = ttuk(ireum), z = ttuk(q)
        return KKORI.contains { n.hasSuffix($0) && !z.contains($0) }
    }
    /// 같은 이름은 가까운 곳부터 맨 앞, 나머지는 찾아 준 차례 그대로, 교차로·정류장 같은 이름은 맨 뒤
    static func goreugi(_ l: [Jangso], _ q: String, _ geori: (Jangso) -> Double) -> [Jangso] {
        let a = l.filter { gateun($0.ireum, q) }.map { ($0, geori($0)) }.sorted { $0.1 < $1.1 }.map { $0.0 }
        let b = l.filter { !gateun($0.ireum, q) }
        return a + b.filter { !kkori($0.ireum, q) } + b.filter { kkori($0.ireum, q) }
    }
    /// 가까이에서 제대로 찾지 못했는가 — 꼭 같은 이름이 없고, 맨 앞의 것이 30킬로미터 넘게 멂(지역을 말씀하셨으면 거짓)
    static func meonBiseut(_ cheot: String?, _ geori: Double, _ q: String) -> Bool {
        if jiyeokMal(q) { return false }
        guard let c = cheot else { return true }
        // 「105호」는 방 번호 — 꼭 같은 이름이 아니면 찾은 것으로 보지 않음
        return !gateun(c, q) && (geori > MEOLDA || itda(ttuk(q), "^[0-9]+호$") || kkori(c, q))
    }
}
