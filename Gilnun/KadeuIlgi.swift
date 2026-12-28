// 2.516.14 할일장 53 (이사장님 12-28 18시 31분 「카드도 사진을 찍어서 인식하는게 어떨까해 뒷면 cvc도 찍어서 인식하게」, 18시 33분 「그래. 그게 좋겠다」)
//   카드 앞뒤 면을 찍으면 폰 안의 글자 읽기(Vision)로 카드 번호·유효기간·뒷면 세 자리·카드사 이름을 찾음.
//   사진은 만들지도 남기지도 않음 — 카메라 장면에서 숫자만 읽고 버림. 바깥으로 보내는 것 없음. 기록에는 찾았는지만(숫자 없음).
//   카드 번호는 끝자리 셈(룬 셈)이 맞는 것만 받음 — 잘못 읽은 번호를 담지 않게.
import Foundation
import Vision
import CoreImage

enum KadeuIlgi {
    struct Gyeol {
        var beonho = ""   // 숫자만
        var yuhyo = ""    // 월 두 자리 + 년 두 자리 (예: 0529)
        var cvc = ""
        var ireum = ""
        var binna: Bool { beonho.isEmpty && yuhyo.isEmpty && cvc.isEmpty }
        mutating func hapchigi(_ o: Gyeol) {
            if beonho.isEmpty { beonho = o.beonho }
            if yuhyo.isEmpty { yuhyo = o.yuhyo }
            if cvc.isEmpty { cvc = o.cvc }
            if ireum.isEmpty { ireum = o.ireum }
        }
    }

    /// 장면 하나에서 카드 숫자 읽기 — 꼼꼼한 글자 읽기(찍는 순간 한 번만)
    static func ilgi(_ im: CIImage) -> Gyeol {
        let q = VNRecognizeTextRequest()
        q.recognitionLevel = .accurate
        q.usesLanguageCorrection = false
        q.recognitionLanguages = ["ko-KR", "en-US"]
        try? VNImageRequestHandler(ciImage: im, options: [:]).perform([q])
        // 위에서 아래 차례(Vision 은 아래가 0)
        let jul = (q.results ?? []).sorted { $0.boundingBox.maxY > $1.boundingBox.maxY }
            .compactMap { $0.topCandidates(1).first?.string }
        return chatgi(jul)
    }

    private static let amb: [Character: Character] = ["O": "0", "o": "0", "D": "0", "Q": "0", "I": "1", "l": "1", "|": "1", "i": "1",
                                                      "S": "5", "s": "5", "B": "8", "Z": "2", "z": "2"]
    private static func sut(_ c: Character) -> Bool { c >= "0" && c <= "9" }

    /// 숫자가 대부분인 줄만 헷갈리는 글자(O→0, I→1 등)를 숫자로
    static func norm(_ l: String) -> String {
        guard !l.isEmpty else { return l }
        let c = l.filter { sut($0) || amb[$0] != nil || " -/".contains($0) }.count
        let su = l.filter(sut).count
        guard Double(c) / Double(l.count) >= 0.7, su >= 3 else { return l }
        return String(l.map { amb[$0] ?? $0 })
    }

    static func luhn(_ s: String) -> Bool {
        var t = 0
        for (i, ch) in s.reversed().enumerated() {
            guard var d = ch.wholeNumberValue else { return false }
            if i % 2 == 1 { d *= 2; if d > 9 { d -= 9 } }
            t += d
        }
        return t % 10 == 0
    }

    private static func chaja(_ p: String, _ s: String) -> [[String]] {
        guard let r = try? NSRegularExpression(pattern: p, options: [.caseInsensitive]) else { return [] }
        let ns = s as NSString
        return r.matches(in: s, range: NSRange(location: 0, length: ns.length)).map { m in
            (0..<m.numberOfRanges).map { i in m.range(at: i).location == NSNotFound ? "" : ns.substring(with: m.range(at: i)) }
        }
    }

    static let ireumMok: [(String, String)] = [
        ("카카오", "카카오뱅크카드"), ("토스", "토스뱅크카드"), ("케이뱅크", "케이뱅크카드"),
        ("신한", "신한카드"), ("SHINHAN", "신한카드"), ("국민", "KB국민카드"), ("KB", "KB국민카드"),
        ("삼성", "삼성카드"), ("SAMSUNG", "삼성카드"), ("현대", "현대카드"), ("HYUNDAI", "현대카드"),
        ("롯데", "롯데카드"), ("LOTTE", "롯데카드"), ("하나", "하나카드"), ("HANA", "하나카드"),
        ("우리", "우리카드"), ("WOORI", "우리카드"), ("농협", "NH농협카드"), ("NH", "NH농협카드"),
        ("비씨", "BC카드"), ("BC", "BC카드"), ("씨티", "씨티카드"), ("CITI", "씨티카드"),
        ("IBK", "IBK기업카드"), ("기업", "IBK기업카드"), ("수협", "수협카드"), ("우체국", "우체국카드"),
        ("새마을", "새마을금고카드"), ("신협", "신협카드"), ("광주", "광주카드"), ("전북", "전북카드"), ("제주", "제주카드")]

    static let yuP = "(?<!\\d)(0[1-9]|1[0-2])\\s?[/\\-.]\\s?(?:20)?(\\d{2})(?!\\d)"

    /// 읽은 줄들에서 찾기(안드로이드 KadeuIlgi.chatgi 와 같은 셈)
    static func chatgi(_ jul0: [String]) -> Gyeol {
        let n = jul0.map(norm)
        var hubo = n
        if n.count > 1 { for i in 0..<(n.count - 1) { hubo.append(n[i] + " " + n[i + 1]) } }
        var g = Gyeol()
        func jeom(_ c: String) -> (Int, Int) { (c.count == 16 ? 1 : 0, c.count) }
        // 카드 번호 — 숫자 묶음을 이어 13~19자리, 끝자리 셈이 맞는 것(16자리를 먼저)
        for h in hubo {
            for m in chaja("\\d[\\d \\-]{10,30}\\d", h) {
                let gr = m[0].split(whereSeparator: { $0 == " " || $0 == "-" }).map(String.init)
                guard !gr.isEmpty else { continue }
                for i in 0..<gr.count {
                    for j in (i + 1)...gr.count {
                        let c = gr[i..<j].joined()
                        guard (13...19).contains(c.count), Set(c).count > 2, luhn(c) else { continue }
                        if g.beonho.isEmpty || jeom(c) > jeom(g.beonho) { g.beonho = c }
                    }
                }
            }
        }
        // 유효기간 — 월/년, 가장 늦은 것(발급일이 함께 찍힌 카드)
        var ysc = -1
        for h in n {
            for m in chaja(yuP, h) {
                if let mm = Int(m[1]), let yy = Int(m[2]), (20...45).contains(yy), yy * 100 + mm > ysc { ysc = yy * 100 + mm; g.yuhyo = m[1] + m[2] }
            }
        }
        // 뒷면 세 자리 — ① CVC·보안 글자 옆 ② 서명란의 「끝 네 자리 + 세 자리」 ③ 세 자리만 있는 짧은 줄이 하나뿐일 때
        func jiun(_ h: String) -> String { h.replacingOccurrences(of: yuP, with: " ", options: .regularExpression) }
        let seP = "(?<!\\d)\\d{3}(?!\\d)"
        outer: for (i, h) in n.enumerated() where h.range(of: "cvc|cvv|cvn|보안|security", options: [.regularExpression, .caseInsensitive]) != nil {
            for hh in [h] + (i + 1 < n.count ? [n[i + 1]] : []) {
                if let m = chaja(seP, jiun(hh)).last { g.cvc = m[0]; break outer }
            }
        }
        if g.cvc.isEmpty {
            for h in n { if let m = chaja("^\\D*\\d{4}\\s+(\\d{3})\\D*$", h).first { g.cvc = m[1]; break } }
        }
        if g.cvc.isEmpty {
            let c = n.filter { $0.trimmingCharacters(in: .whitespaces).count <= 6 && $0.filter(sut).count == 3 }.map { String($0.filter(sut)) }
            if c.count == 1 { g.cvc = c[0] }
        }
        let mo = jul0.joined().uppercased().replacingOccurrences(of: " ", with: "")
        if let x = ireumMok.first(where: { mo.contains($0.0) }) { g.ireum = x.1 }
        return g
    }
}
