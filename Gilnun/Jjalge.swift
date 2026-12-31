// 2.516.18 (할일장 대클 68, 이사장님 12-29 17시 22분 「3시방향으로이동. 9시방향으로.. 이렇게 간단명료하게 말하는 옵션」, 18시 4분 「짧게 말하기 승인」)
//   말 길이를 짧게로 하시면 방향 말을 「3시로」처럼 방향 먼저·꾸밈말 없이 바꿈. 위험 경고(경고 급)는 손대지 않음.
//   길 안내·점지도·화각 재기·커서 읽기 등 모든 말이 이 한 곳을 거쳐 나감(SoriEngine.mal·kkokMal)
import Foundation

enum Jjalge {
    static var kyeojim: Bool { Seoljeong.shared.malGili == 1 }

    private static let ppael = ["방향이 어긋났습니다.", "방향이 어긋났습니다", "방향이 다릅니다.", "가실 쪽을 다시 잡아 주십시오.", "가실 쪽을 다시 잡아 주세요."]
    private static let gyuchik: [(String, String)] = [
        ("뒤로,? ?6시 방향으로 돌아 ?서[가-힣]*", "6시로"),
        ("뒤로 돌아 ?서십시오", "6시로"),
        ("([0-9]{1,2})시 방향에 ([가-힣A-Za-z0-9 ]{1,14}?)(이|가|은|는)? ?있습니다", "$1시 $2"),
        ("([0-9]{1,2})시 방향으로 (?:(?!걸음|미터|킬로)[가-힣 ]){0,12}?(십시오|세요|습니다|니다)", "$1시로"),
        ("([0-9]{1,2})시 방향입니다", "$1시"),
        ("([0-9]{1,2})시 방향(으로|에서|의|에)?", "$1시"),
    ]

    /// 짧게일 때만 줄임 — 경고는 그대로
    static func juri(_ t: String, _ geup: MalGeup) -> String {
        guard kyeojim, geup != .gyeonggo, t.contains("시") || t.contains("방향") else { return t }
        var s = t
        for p in ppael { s = s.replacingOccurrences(of: p, with: "") }
        for (a, b) in gyuchik { s = s.replacingOccurrences(of: a, with: b, options: .regularExpression) }
        // 같은 짧은 말이 잇달아 나오면 한 번만(「3시로. 3시로.」)
        let ggeut = CharacterSet(charactersIn: ". ")
        var jul: [String] = []
        for m in s.components(separatedBy: ". ") {
            let x = m.trimmingCharacters(in: .whitespaces)
            if !x.isEmpty, jul.last?.trimmingCharacters(in: ggeut) != x.trimmingCharacters(in: ggeut) { jul.append(x) }
        }
        s = jul.joined(separator: ". ").replacingOccurrences(of: "  ", with: " ").trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? t : s
    }
}
