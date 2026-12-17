import Foundation

/// 「여기야」 맞춤 1.0 (2.504.0, 261217-I122, 이사장님 승인 2026-12-17 16시 1분)
///   만져서 아는 표시(계단·점자블록 갈림·횡단보도·문 등)에 닿아 「여기야」 하시면 점지도 자리를 그 표시로 맞춤.
///   여기에는 말 알아듣기와 표시 고르기만 둠 — 폰 없이도 시험할 수 있게(tools/yeogi_sihum). 안드로이드 YeogiYa.kt 와 똑같이 고칠 것
enum YeogiYa {
    struct Mal: Equatable { var gal: String; var kkeut: Bool? }            // gal 빈 글자 = 이름 없이 「여기야」
    struct Pyosi: Equatable { var i: Int; var ireum: String; var s: Double }   // i 표시 차례, s 길 위 거리(미터)

    /// 말 → 표시 갈래. 점자블록은 갈림·끊김·이어짐만(그냥 있는 자리는 어디나 같아 맞출 수 없음)
    static let GALLAE: [(String, [String])] = [
        ("계단", ["계단"]), ("엘리베이터", ["엘리베이터", "승강기"]), ("에스컬레이터", ["에스컬레이터"]), ("개찰구", ["개찰구"]),
        ("횡단보도", ["횡단보도", "건널목"]), ("점자블록", ["점자블록", "점자블럭", "갈림"]), ("볼라드", ["볼라드"]), ("경사로", ["경사로"]),
        ("턱", ["턱"]), ("문", ["출입문", "문"]),
    ]

    static func gallae(_ ireum: String) -> String? {
        let n = ireum.replacingOccurrences(of: " ", with: "")
        if n.contains("점자블록있음") || n.contains("꺾임") || n.hasPrefix("승강장문") { return nil }
        for (g, mal) in GALLAE where g != "문" && g != "턱" && mal.contains(where: { n.contains($0) }) { return g }
        if n.hasPrefix("턱") { return "턱" }
        if n == "문" || n.hasSuffix("출입문") || n.hasPrefix("문앞") { return "문" }
        return nil
    }

    /// z 는 띄어쓰기를 뺀 말. 자리를 맞춰 달라는 말이 아니면 nil
    static func mal(_ z0: String) -> Mal? {
        var z = z0
        for c in [".", ",", "!", "~"] { z = z.replacingOccurrences(of: c, with: "") }
        if z.isEmpty || z.count > 18 { return nil }
        if ["어디", "뭐", "무엇", "문제", "찾", "까지", "가자", "가줘", "얼마", "몇", "담아", "저장", "기억", "걸렸", "아니", "안닿", "못", "?", "역이", "역에", "탔", "내렸", "맞아", "맞나", "인가", "일까"].contains(where: { z.contains($0) }) { return nil }
        for a in ["길눈아", "하이길눈"] where z.hasPrefix(a) { z = String(z.dropFirst(a.count)) }
        if ["여기야", "여기다", "여기예요", "여기에요", "여기요", "여기입니다", "여기왔어", "여기왔다", "여기닿았어", "여기닿았다", "나여기야", "지금여기야", "닿았어", "닿았다", "닿았습니다", "표시에닿았어", "여기로맞춰", "여기로맞춰줘", "여기맞춰줘"].contains(z) {
            return Mal(gal: "", kkeut: nil)
        }
        let ap = ["여기", "지금", "나"].contains { z.hasPrefix($0) }
        let dwi = ["닿았어", "닿았다", "닿았습니다", "왔어", "왔다", "왔습니다", "로맞춰", "로맞춰줘", "에맞춰", "에맞춰줘"].contains { z.hasSuffix($0) }
        guard ap || dwi else { return nil }
        if ap && !dwi {   // 「여기 계단이야」처럼 표시 이름으로 끝날 때만(「여기 문 닫았다」·「여기 계단 많다」는 아님)
            guard let k = ["입니다", "이에요", "예요", "에요", "이요", "이야", "이다", "야", "다", "요"].first(where: { z.hasSuffix($0) }) else { return nil }
            let m = String(z.dropLast(k.count))
            if !(GALLAE.flatMap { $0.1 } + ["시작", "끝", "갈림", "끊김", "앞", "이어짐"]).contains(where: { m.hasSuffix($0) }) { return nil }
        }
        return ireumMal(z)
    }

    /// 이름만 말한 것도 받음(「어느 것입니까」를 여쭌 뒤)
    static func ireumMal(_ z: String) -> Mal? {
        for (g, mal) in GALLAE {
            if mal.contains(where: { z.contains($0) }) {
                if g == "문" && (z.contains("승강장문") || z.contains("문자") || z.contains("신문")) { continue }
                return Mal(gal: g, kkeut: z.contains("끝") ? true : (z.contains("시작") ? false : nil))
            }
        }
        return nil
    }

    /// 맞출 수 있는 거리 — 마지막으로 맞춘 뒤 걸은 길의 15퍼센트, 적어도 8미터·많아도 25미터
    static func beomwi(_ georeun: Double) -> Double { min(25, max(8, georeun * 0.15)) }

    /// 둘레의 맞출 표시(가까운 차례). 하나면 그 자리로, 둘이 넘으면 여쭘, 없으면 맞추지 않음
    static func hubo(_ p: [Pyosi], jin: Double, georeun: Double, mal: Mal) -> [Pyosi] {
        let b = beomwi(georeun)
        return p.filter { q in
            guard let g = gallae(q.ireum), abs(q.s - jin) <= b else { return false }
            if mal.gal.isEmpty { return true }
            if g != mal.gal { return false }
            if let k = mal.kkeut { return (q.ireum.contains("끝") || q.ireum.contains("내림")) == k }
            return true
        }.sorted { abs($0.s - jin) < abs($1.s - jin) }
    }

    /// 여쭌 뒤의 대답 — 몇 번째인가(0부터). 「일반」은 1번이 잘못 적힌 말
    static func beonho(_ z: String, _ n: Int) -> Int? {
        let t: [[String]] = [["1번", "일번", "일반", "첫번째", "첫째", "1"], ["2번", "이번", "두번째", "둘째", "2"], ["3번", "삼번", "세번째", "셋째", "3"]]
        for k in 0..<min(n, t.count) where t[k].contains(where: { z == $0 || (z.hasPrefix($0) && $0.count > 1 && z.count <= $0.count + 4) }) { return k }
        return nil
    }

    /// 다시 걸은 세 걸음의 방향으로 몸 방향을 새로 잡을지. h 세 걸음의 길눈 방향(지금 기준), gb 그 자리 길 방향.
    ///   세 걸음이 서로 20도 안으로 고르고 길과 35도 안일 때만 — 엉뚱한 쪽으로 걸으신 것을 바른 방향으로 덮어쓰지 않게. 고칠 각도(도)를 돌려줌
    static func bangGochim(_ h: [Double], gb: Double) -> Double? {
        guard h.count == 3 else { return nil }
        func c(_ a: Double, _ b: Double) -> Double { (a - b + 900).truncatingRemainder(dividingBy: 360) - 180 }
        if abs(c(h[0], h[1])) > 20 || abs(c(h[1], h[2])) > 20 || abs(c(h[0], h[2])) > 20 { return nil }
        let d = h.map { c(gb, $0) }
        let m = d.reduce(0, +) / 3
        return abs(m) <= 35 ? m : nil
    }
}
