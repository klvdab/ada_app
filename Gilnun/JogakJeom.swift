import Foundation

/// 조각 점지도 — 계신 곳 이름으로 점지도 가운데부터 들어가기 1.0 (2.516.18, 이사장님 12-31 01시 10분 말씀, 01시 34분 「1」)
///   점지도는 시작점에서만 출발하는 길이 아님. 말씀하신 곳이 모두 몇 미터 가운데 몇 미터 자리인지 찾아 거기서부터 안내함.
///   위성은 쓰지 않음. 여기에는 말 알아듣기와 자리 고르기만 둠. 안드로이드 JogakJeom.kt 와 똑같이 고칠 것
enum JogakJeom {
    static let SIJAK = -1, KKEUT = -2
    struct Garae { var si: Int; var ireum: String }                       // si 몇 시 쪽, ireum 길 이름(없으면 그린 분이 남긴 이름)
    struct Pyo { var i: Int; var ireum: String; var s: Double; var garae: [Garae] }
    /// i 표시 차례(시작점 -1, 끝 -2), ireum 들려 드릴 이름, s 길 위 거리(미터), mal 알아들을 이름들
    struct Got { var i: Int; var ireum: String; var s: Double; var mal: [String] }
    enum Dap { case got([Got]), moreum, geokkuro, eopseum }

    static func norm(_ t: String) -> String {
        var z = t.lowercased()
        for c in [" ", ".", ",", "!", "?", "~", "-"] { z = z.replacingOccurrences(of: c, with: "") }
        return z
    }

    /// 점지도에서 이름으로 찾을 수 있는 곳들 — 양쪽 끝, 옆으로 갈라지는 길 이름이 있는 갈림길, 버스 정류장·지하철 출입구
    static func gotDeul(_ pyo: [Pyo], from: String, to: String, last: Double) -> [Got] {
        var r: [Got] = []
        if !from.isEmpty { r.append(Got(i: SIJAK, ireum: from, s: 0, mal: byeolmyeong(from))) }
        for p in pyo {
            var im: [String] = []
            for g in p.garae where [2, 3, 4, 8, 9, 10].contains(g.si) && !g.ireum.isEmpty && !im.contains(g.ireum) { im.append(g.ireum) }
            if !im.isEmpty {
                r.append(Got(i: p.i, ireum: im.joined(separator: ", ") + " 갈림길", s: p.s, mal: im.map { norm($0) }))
            } else if p.ireum.contains("버스 정류장") || p.ireum.contains("지하철 출입구") {
                r.append(Got(i: p.i, ireum: p.ireum, s: p.s, mal: [norm(p.ireum.contains("버스") ? "정류장" : "지하철출입구")]))
            }
        }
        if !to.isEmpty { r.append(Got(i: KKEUT, ireum: to, s: last, mal: byeolmyeong(to))) }
        return r
    }

    /// 「제기동역 2번출구」는 「제기동역」으로도, 「LVD서울센터」는 「센터」로도
    static func byeolmyeong(_ t: String) -> [String] {
        let n = norm(t)
        var r = [n]
        if let x = n.range(of: "[0-9]+번?출구$", options: .regularExpression), x.lowerBound > n.startIndex { r.append(String(n[n.startIndex..<x.lowerBound])) }
        if n.hasSuffix("센터") { r.append("센터") }
        return r.filter { $0.count >= 2 }
    }

    /// mutneun 「계신 곳 이름을 말씀해 주십시오」라고 여쭌 뒤인가(그때는 이름만 말씀하셔도 받음)
    static func dap(_ z0: String, _ gots: [Got], mutneun: Bool) -> Dap? {
        var z = norm(z0)
        for a in ["길눈아", "하이길눈"] where z.hasPrefix(a) { z = String(z.dropFirst(a.count)) }
        if z.count < 2 || z.count > 24 { return nil }
        if mutneun {
            if ["몰라", "모르", "모름", "글쎄"].contains(where: { z.contains($0) }) { return .moreum }
            if z.contains("거꾸로") || z.contains("반대로") { return .geokkuro }
        }
        if ["어디", "뭐", "무엇", "무슨", "문제", "찾", "까지", "가자", "가줘", "가는", "갈래", "얼마", "몇", "담아", "저장", "기억", "아니", "못", "전화", "예약", "알려", "설명", "바꿔", "남았", "멀었", "있어", "있나", "탈", "언제"].contains(where: { z.contains($0) })
            && !z.hasSuffix("에있어") && !z.hasSuffix("에있어요") { return nil }
        let kkeutmal = ["이야", "야", "입니다", "이에요", "예요", "에요", "이요", "이다", "앞", "왔어", "왔다", "에있어", "에있어요", "갈림길", "사거리"]
        guard mutneun || ["여기", "지금"].contains(where: { z.hasPrefix($0) }) || kkeutmal.contains(where: { z.hasSuffix($0) }) else { return nil }
        if mutneun {
            if ["시작점", "출발점", "시작하는곳", "처음"].contains(where: { z.contains($0) }), let g = gots.first(where: { $0.i == SIJAK }) { return .got([g]) }
            if ["도착점", "끝점", "종점"].contains(where: { z.contains($0) }), let g = gots.first(where: { $0.i == KKEUT }) { return .got([g]) }
        }
        var gin = 0
        var r: [Got] = []
        for g in gots {
            var b = 0
            for k in g.mal where k.count > b { if deureotda(z, k) { b = k.count } }
            if b == 0 { continue }
            if b > gin { gin = b; r = [g] } else if b == gin { r.append(g) }
        }
        if !r.isEmpty { return .got(r) }
        // 여쭌 뒤에 이름처럼 말씀하셨는데 이 점지도에 없는 곳
        if mutneun, z.count <= 16, kkeutmal.contains(where: { z.hasSuffix($0) }), !z.hasPrefix("그") { return .eopseum }
        return nil
    }

    /// 「고산자로」가 「고산자로38길」 안에 든 것은 그 이름으로 보지 않음(뒤에 숫자가 이어지면 다른 길)
    private static func deureotda(_ z: String, _ k: String) -> Bool {
        var from = z.startIndex
        while let x = z.range(of: k, range: from..<z.endIndex) {
            if x.upperBound == z.endIndex { return true }
            let c = z[x.upperBound]
            if !(c >= "0" && c <= "9") { return true }
            from = x.upperBound
        }
        return false
    }

    /// 두 방향이 거의 반대인가 — a 지금 폰이 향한 쪽, b 그 자리를 그린 분들이 향했던 쪽들(도). 나침반은 서른 도쯤 틀리므로 넉넉히 120도 넘을 때만
    static func bandae(_ a: Double, _ b: [Double]) -> Bool {
        if b.count < 3 { return false }
        var x = 0.0, y = 0.0
        for h in b { x += sin(h * .pi / 180); y += cos(h * .pi / 180) }
        if (x * x + y * y).squareRoot() < Double(b.count) * 0.7 { return false }   // 그 둘레에서 길이 꺾여 방향이 고르지 않음
        let m = atan2(x, y) * 180 / .pi
        var d = (a - m).truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d < -180 { d += 360 }
        return abs(d) > 120
    }
}
