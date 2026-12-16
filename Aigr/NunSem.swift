// AI 안경 시험 아이폰 — 카메라 눈 셈 모음 (0.3.0판, 빌드 261212-AG5, 새방클)
// 길눈(2.502.0)의 카메라 눈 셈을 그대로 옮김 — 길눈에서 시험을 마친 셈이라 고치지 않고 이름만 이 앱에 맞춤.
// 찾는 글자(GeulIlgi 2.128.0) · 가리키고 말하기(GarikiIlgi 2.17.0) · 지폐와 색깔(JipyeSaek 2.21.0) · 빛 알아보기(BitAlgi 2.22.0)
// 상품 바코드(SangpumIlgi 2.20.0) · QR(QrEngine 2.13.0·2.53.0) · 한마디 설명(Hanmadi 2.23.0) · 문 찾기(MunChatgi 2.15.0·2.128.0)
// 모두 폰 안에서만 셈하며 사진은 담지도 보내지도 않음(상품 이름만 바코드 번호로 오픈푸드팩츠에 물음).
import Vision
import ARKit
import CoreVideo
import ImageIO
import UIKit

enum NunSem {
    // MARK: 글자(길눈 GeulIlgi)
    static func ilgi(_ px: CVPixelBuffer, _ bang: CGImagePropertyOrientation) -> ([String], String?) {
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages = ["ko-KR", "en-US"]
        r.usesLanguageCorrection = true
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: bang, options: [:])
        try? h.perform([r])
        var hang: [(String, CGRect)] = []
        for x in r.results ?? [] {
            guard let c = x.topCandidates(1).first, c.confidence >= 0.4 else { continue }
            let t = c.string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard t.count >= 2 else { continue }
            hang.append((t, x.boundingBox))
        }
        // 위(1 - maxY)부터, 같은 높이면 왼쪽부터
        hang.sort { a, b in
            let ya = 1 - a.1.maxY, yb = 1 - b.1.maxY
            if abs(ya - yb) > 0.03 { return ya < yb }
            return a.1.minX < b.1.minX
        }
        var jallim: String?
        for (_, b) in hang {
            if b.minX < 0.015 { jallim = "9시 쪽"; break }   // 2.53.0 시계 방향으로
            if b.maxX > 0.985 { jallim = "3시 쪽"; break }
            if b.maxY > 0.985 { jallim = "12시 쪽"; break }
            if b.minY < 0.015 { jallim = "6시 쪽"; break }
        }
        return (hang.map { $0.0 }, jallim)
    }

    static func ttuk(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "").uppercased() }

    /// 2.128.0 찾는 글자용 — 줄과 자리(화면 비율, 왼쪽 아래가 0)
    static func ilgiCheol(_ px: CVPixelBuffer, _ bang: CGImagePropertyOrientation, _ level: VNRequestTextRecognitionLevel) -> [(String, CGRect)] {
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = level
        r.recognitionLanguages = ["ko-KR", "en-US"]
        r.usesLanguageCorrection = false
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: bang, options: [:])
        try? h.perform([r])
        var hang: [(String, CGRect)] = []
        for x in r.results ?? [] {
            guard let c = x.topCandidates(1).first, c.confidence >= 0.3 else { continue }
            let t = c.string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { continue }
            hang.append((t, x.boundingBox))
        }
        return hang
    }

    static func chatneunMal(_ z: String) -> (String, [String])? {
        let u = z.uppercased()
        guard u.contains("찾") || u.contains("어디") else { return nil }
        let kamera = u.contains("표지") || u.contains("카메라") || u.contains("글자") || u.contains("글씨") || u.contains("간판") || u.contains("문패")
        // 호수 — 「105호」「B105호」「지하105호」
        if let r = u.range(of: "(B|지하)?[0-9]{1,4}호", options: .regularExpression), !u.contains("역"), !u.contains("호선"), !u.contains("호차"), !u.contains("호기") {
            var s = String(u[r]).replacingOccurrences(of: "호", with: "")
            if s.hasPrefix("지하") { s = "B" + String(s.dropFirst(2)) }
            let su = s.replacingOccurrences(of: "B", with: "")
            return ("\(s)호", [s + "호", s, su + "호"].filter { $0.count >= 2 })
        }
        guard kamera else { return nil }
        if let r = u.range(of: "[0-9]{1,2}번출구", options: .regularExpression), !u.contains("역") {
            let n = String(u[r]).replacingOccurrences(of: "번출구", with: "")
            return ("\(n)번 출구 표지", ["\(n)번출구", "출구\(n)", "EXIT\(n)", "\(n)EXIT", "\(n)번"])
        }
        if u.contains("화장실") { return ("화장실 표지", ["화장실", "TOILET", "RESTROOM", "WC"]) }
        if u.contains("엘리베이터") || u.contains("승강기") { return ("엘리베이터 표지", ["엘리베이터", "승강기", "ELEVATOR", "LIFT"]) }
        if u.contains("비상구") { return ("비상구 표지", ["비상구", "EXIT"]) }
        if u.contains("계단") { return ("계단 표지", ["계단", "STAIRS"]) }
        // 「약국 글자 찾아 줘」 — 앞말을 그대로
        for kk in ["글자찾", "글씨찾", "간판찾", "표지찾", "문패찾"] {
            if let r = u.range(of: kk) {
                var ap = String(u[..<r.lowerBound])
                for x in ["카메라로", "카메라", "이라는", "라는", "란", "이", "가"] where ap.hasSuffix(x) && ap.count > x.count { ap = String(ap.dropLast(x.count)) }
                ap = ap.replacingOccurrences(of: "카메라로", with: "")
                if ap.count >= 1 && ap.count <= 12 { return (ap, [ap]) }
            }
        }
        return nil
    }

    // MARK: 가리키고 말하기(길눈 GarikiIlgi) — 폰을 든 방향을 받음
    static func garikiBoda(_ px: CVPixelBuffer, _ bang: CGImagePropertyOrientation) -> (Bool, String?) {
        let son = VNDetectHumanHandPoseRequest()
        son.maximumHandCount = 2
        let geul = VNRecognizeTextRequest()
        geul.recognitionLevel = .accurate
        geul.recognitionLanguages = ["ko-KR", "en-US"]
        geul.usesLanguageCorrection = false
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: bang, options: [:])
        try? h.perform([son, geul])
        // 검지 끝 — 믿음이 가장 큰 손
        var kkeut: CGPoint?
        var bang = CGVector(dx: 0, dy: 1)
        var mideum: Float = 0
        for o in son.results ?? [] {
            guard let tip = try? o.recognizedPoint(.indexTip), tip.confidence > 0.5, tip.confidence > mideum else { continue }
            mideum = tip.confidence
            kkeut = tip.location
            if let dip = try? o.recognizedPoint(.indexDIP), dip.confidence > 0.3 {
                let dx = tip.location.x - dip.location.x, dy = tip.location.y - dip.location.y
                let l = max(0.0001, (dx * dx + dy * dy).squareRoot())
                bang = CGVector(dx: dx / l, dy: dy / l)
            }
        }
        guard let t = kkeut else { return (false, nil) }
        // 가리키는 곳 — 손끝에서 가리키는 쪽으로 조금 앞
        let p = CGPoint(x: t.x + bang.dx * 0.03, y: t.y + bang.dy * 0.03)
        var best: (String, CGFloat)?
        for o in geul.results ?? [] {
            guard let c = o.topCandidates(1).first, c.confidence >= 0.4 else { continue }
            let s = c.string
            // 낱말마다 자리를 받아 가장 가까운 낱말을 고름
            var i = s.startIndex
            while i < s.endIndex {
                while i < s.endIndex && s[i] == " " { i = s.index(after: i) }
                guard i < s.endIndex else { break }
                var j = i
                while j < s.endIndex && s[j] != " " { j = s.index(after: j) }
                let w = String(s[i..<j]).trimmingCharacters(in: .punctuationCharacters)
                if !w.isEmpty, let b = try? c.boundingBox(for: i..<j)?.boundingBox {
                    let cx = b.midX, cy = b.midY
                    // 가리키는 쪽 뒤(손 쪽)에 있는 글은 버림
                    let ap = (cx - t.x) * bang.dx + (cy - t.y) * bang.dy
                    if ap > -0.01 {
                        let d = b.contains(p) ? 0 : ((cx - p.x) * (cx - p.x) + (cy - p.y) * (cy - p.y)).squareRoot()
                        if d < 0.12 && (best == nil || d < best!.1) { best = (w, d) }
                    }
                }
                i = j
            }
        }
        return (true, best?.0)
    }

    // MARK: 0.3.1 가리키고 말하기 더 — 엘리베이터 단추처럼 둘레 글자와 길 안내, 손이 없으면 화면 가운데(포인터)
    // 이사장님 말씀(2026-12-12 18:24): 손이 가리키는 곳을 읽어 주면 엘리베이터 단추처럼 자리를 설명할 때와 어떤 곳을 정확히 읽게 할 때 필요하다.
    //   모니터 포인터처럼 정확히 지목해 주는 것도 필요하다.
    struct Gariki {
        var son = false          // 검지가 보였나
        var geul: String?        // 가리키는 곳(손이 없으면 화면 가운데)의 글자
        var iut = ""             // 둘레 글자 — 예: 「12시 쪽 6, 6시 쪽 4」
        var meon = ""            // 가까이에 글자가 없을 때, 가장 가까운 글자가 있는 쪽 — 예: 「1시 쪽」
    }

    /// 화면 비율 좌표(왼쪽 아래 0)에서 b 가 a 의 어느 시계 방향인지
    static func sigye(_ a: CGPoint, _ b: CGPoint) -> Int {
        let dx = Double(b.x - a.x), dy = Double(b.y - a.y)
        var gak = atan2(dx, dy) * 180 / .pi    // 12시가 0도, 시계 방향으로 늘어남
        if gak < 0 { gak += 360 }
        var si = Int((gak + 15) / 30) % 12
        if si == 0 { si = 12 }
        return si
    }

    static func garikiJasehi(_ px: CVPixelBuffer, _ bang0: CGImagePropertyOrientation) -> Gariki {
        let son = VNDetectHumanHandPoseRequest()
        son.maximumHandCount = 2
        let geul = VNRecognizeTextRequest()
        geul.recognitionLevel = .accurate
        geul.recognitionLanguages = ["ko-KR", "en-US"]
        geul.usesLanguageCorrection = false
        geul.minimumTextHeight = 0.02      // 엘리베이터 숫자처럼 작은 한 글자도
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: bang0, options: [:])
        try? h.perform([son, geul])
        var g = Gariki()
        var kkeut: CGPoint?
        var bang = CGVector(dx: 0, dy: 1)
        var mideum: Float = 0
        for o in son.results ?? [] {
            guard let tip = try? o.recognizedPoint(.indexTip), tip.confidence > 0.5, tip.confidence > mideum else { continue }
            mideum = tip.confidence
            kkeut = tip.location
            if let dip = try? o.recognizedPoint(.indexDIP), dip.confidence > 0.3 {
                let dx = tip.location.x - dip.location.x, dy = tip.location.y - dip.location.y
                let l = max(0.0001, (dx * dx + dy * dy).squareRoot())
                bang = CGVector(dx: dx / l, dy: dy / l)
            }
        }
        // 낱말과 그 가운데 자리
        var mal: [(String, CGPoint, CGRect)] = []
        for o in geul.results ?? [] {
            guard let c = o.topCandidates(1).first, c.confidence >= 0.35 else { continue }
            let s = c.string
            var i = s.startIndex
            while i < s.endIndex {
                while i < s.endIndex && s[i] == " " { i = s.index(after: i) }
                guard i < s.endIndex else { break }
                var j = i
                while j < s.endIndex && s[j] != " " { j = s.index(after: j) }
                let w = String(s[i..<j]).trimmingCharacters(in: .punctuationCharacters)
                if !w.isEmpty, let b = try? c.boundingBox(for: i..<j)?.boundingBox {
                    mal.append((w, CGPoint(x: b.midX, y: b.midY), b))
                }
                i = j
            }
        }
        g.son = kkeut != nil
        let jeom: CGPoint
        if let t = kkeut {
            jeom = CGPoint(x: t.x + bang.dx * 0.03, y: t.y + bang.dy * 0.03)
        } else {
            jeom = CGPoint(x: 0.5, y: 0.5)     // 손이 없으면 폰이 향한 가운데가 포인터
        }
        var best: (String, CGPoint, CGFloat)?
        for (w, c, b) in mal {
            if let t = kkeut {
                let ap = (c.x - t.x) * bang.dx + (c.y - t.y) * bang.dy
                if ap <= -0.01 { continue }      // 손 쪽 뒤의 글은 버림
            }
            let d = b.contains(jeom) ? 0 : ((c.x - jeom.x) * (c.x - jeom.x) + (c.y - jeom.y) * (c.y - jeom.y)).squareRoot()
            if d < (kkeut == nil ? 0.08 : 0.12) && (best == nil || d < best!.2) { best = (w, c, d) }
        }
        if let b = best {
            g.geul = b.0
            // 둘레 — 12시·3시·6시·9시 쪽마다 가장 가까운 글자 하나(0.2 안)
            var gat: [Int: (String, CGFloat)] = [:]
            for (w, c, _) in mal where !(c.x == b.1.x && c.y == b.1.y) {
                let d = ((c.x - b.1.x) * (c.x - b.1.x) + (c.y - b.1.y) * (c.y - b.1.y)).squareRoot()
                guard d < 0.2 else { continue }
                let si = sigye(b.1, c)
                let k = [12: 12, 1: 12, 11: 12, 3: 3, 2: 3, 4: 3, 6: 6, 5: 6, 7: 6, 9: 9, 8: 9, 10: 9][si] ?? 12
                if gat[k] == nil || d < gat[k]!.1 { gat[k] = (w, d) }
            }
            g.iut = [12, 3, 6, 9].compactMap { k in gat[k].map { "\(k)시 쪽 \($0.0)" } }.joined(separator: ", ")
        } else if let n = mal.min(by: { a, b in
            let da = (a.1.x - jeom.x) * (a.1.x - jeom.x) + (a.1.y - jeom.y) * (a.1.y - jeom.y)
            let db = (b.1.x - jeom.x) * (b.1.x - jeom.x) + (b.1.y - jeom.y) * (b.1.y - jeom.y)
            return da < db
        }) {
            g.meon = "\(sigye(jeom, n.1))시 쪽"
        }
        return g
    }

    // MARK: 지폐와 색깔(길눈 JipyeSaek)
    static func jipyeGalla(_ juldeul: [String]) -> String? {
        let t = juldeul.joined(separator: " ")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: ".", with: "")
        if t.contains("50000") || t.contains("오만원") { return "오만 원" }
        if t.contains("10000") || t.contains("만원") { return "만 원" }
        if t.contains("5000") || t.contains("오천원") { return "오천 원" }
        if t.contains("1000") || t.contains("천원") { return "천 원" }
        return nil
    }

    // MARK: 색 셈 — 가운데 점들을 모아 바탕색과 무늬 색을 가름

    /// (색 이름, 너무 어두움)
    static func saekSem(_ px: CVPixelBuffer) -> (String, Bool)? {
        guard CVPixelBufferGetPixelFormatType(px) == kCVPixelFormatType_32BGRA else { return nil }
        CVPixelBufferLockBaseAddress(px, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(px, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(px) else { return nil }
        let w = CVPixelBufferGetWidth(px), h = CVPixelBufferGetHeight(px)
        let bpr = CVPixelBufferGetBytesPerRow(px)
        let p = base.assumingMemoryBound(to: UInt8.self)
        // 가운데 가로·세로 40% 안을 24×24 점으로
        var jeom: [(Double, Double, Double)] = []
        let n = 24
        for iy in 0..<n {
            for ix in 0..<n {
                let x = Int(Double(w) * (0.3 + 0.4 * (Double(ix) + 0.5) / Double(n)))
                let y = Int(Double(h) * (0.3 + 0.4 * (Double(iy) + 0.5) / Double(n)))
                let o = y * bpr + x * 4
                jeom.append((Double(p[o + 2]) / 255, Double(p[o + 1]) / 255, Double(p[o]) / 255))
            }
        }
        let balgi = jeom.reduce(0.0) { $0 + max($1.0, $1.1, $1.2) } / Double(jeom.count)
        if balgi < 0.12 { return ("", true) }
        // 두 무리로 나누기(k-평균 두 개, 여섯 번)
        let sorted = jeom.sorted { ($0.0 + $0.1 + $0.2) < ($1.0 + $1.1 + $1.2) }
        var c1 = sorted[sorted.count / 4], c2 = sorted[sorted.count * 3 / 4]
        var gat = [Int](repeating: 0, count: jeom.count)
        func geori(_ a: (Double, Double, Double), _ b: (Double, Double, Double)) -> Double {
            let d0 = a.0 - b.0, d1 = a.1 - b.1, d2 = a.2 - b.2
            return (d0 * d0 + d1 * d1 + d2 * d2).squareRoot()
        }
        for _ in 0..<6 {
            var s1 = (0.0, 0.0, 0.0), s2 = (0.0, 0.0, 0.0), n1 = 0, n2 = 0
            for (i, q) in jeom.enumerated() {
                if geori(q, c1) <= geori(q, c2) { gat[i] = 0; s1.0 += q.0; s1.1 += q.1; s1.2 += q.2; n1 += 1 }
                else { gat[i] = 1; s2.0 += q.0; s2.1 += q.1; s2.2 += q.2; n2 += 1 }
            }
            if n1 > 0 { c1 = (s1.0 / Double(n1), s1.1 / Double(n1), s1.2 / Double(n1)) }
            if n2 > 0 { c2 = (s2.0 / Double(n2), s2.1 / Double(n2), s2.2 / Double(n2)) }
        }
        let n2 = gat.filter { $0 == 1 }.count, n1 = jeom.count - n2
        let (badak, mu, muBi) = n1 >= n2 ? (c1, c2, Double(n2) / Double(jeom.count)) : (c2, c1, Double(n1) / Double(jeom.count))
        let badakIreum = saekIreum(badak)
        if muBi >= 0.15 && geori(badak, mu) > 0.25 {
            let muIreum = saekIreum(mu)
            if muIreum != badakIreum { return ("\(badakIreum) 바탕에 \(muIreum) 무늬", false) }
        }
        return (badakIreum, false)
    }

    /// 사람들이 늘 쓰는 색 이름
    static func saekIreum(_ c: (Double, Double, Double)) -> String {
        let r = c.0, g = c.1, b = c.2
        let mx = max(r, g, b), mn = min(r, g, b)
        let v = mx, s = mx > 0 ? (mx - mn) / mx : 0
        var hu = 0.0
        if mx != mn {
            if mx == r { hu = 60 * ((g - b) / (mx - mn)) }
            else if mx == g { hu = 60 * ((b - r) / (mx - mn) + 2) }
            else { hu = 60 * ((r - g) / (mx - mn) + 4) }
            if hu < 0 { hu += 360 }
        }
        // 무채색
        if v < 0.18 { return "검정" }
        if s < 0.13 {
            if v > 0.85 { return "흰색" }
            if v > 0.62 { return "연한 회색" }
            if v > 0.38 { return "회색" }
            return "진한 회색"
        }
        var ireum: String
        switch hu {
        case ..<12, 345...: ireum = (s < 0.5 && v > 0.7) ? "분홍" : "빨강"
        case 12..<40: ireum = v < 0.55 ? "갈색" : ((s < 0.45 && v > 0.7) ? "살구색" : "주황")
        case 40..<66: ireum = v < 0.55 ? "황토색" : ((s < 0.35) ? "베이지" : "노랑")
        case 66..<95: ireum = v < 0.5 ? "올리브색" : "연두"
        case 95..<165: ireum = "초록"
        case 165..<195: ireum = "청록"
        case 195..<232: ireum = (s < 0.5 && v > 0.65) ? "하늘색" : "파랑"
        case 232..<258: ireum = v < 0.55 ? "남색" : "파랑"
        case 258..<292: ireum = "보라"
        default: ireum = (s < 0.5 && v > 0.7) ? "분홍" : "자주"
        }
        // 짙고 옅음
        let bunhong = ["분홍", "하늘색", "살구색", "베이지"].contains(ireum)
        if v < 0.4 && !["갈색", "올리브색", "황토색"].contains(ireum) { return "진한 " + ireum }
        if ireum == "갈색" && v < 0.3 { return "진한 갈색" }
        if !bunhong && s < 0.4 && v > 0.75 { return "연한 " + ireum }
        if s > 0.75 && v > 0.85 { return "밝은 " + ireum }
        return ireum
    }

    // MARK: 빛(길눈 BitAlgi)
    static func jeomBalgi(_ px: CVPixelBuffer) -> Double? {
        guard CVPixelBufferGetPixelFormatType(px) == kCVPixelFormatType_32BGRA else { return nil }
        CVPixelBufferLockBaseAddress(px, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(px, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(px) else { return nil }
        let w = CVPixelBufferGetWidth(px), h = CVPixelBufferGetHeight(px), bpr = CVPixelBufferGetBytesPerRow(px)
        let p = base.assumingMemoryBound(to: UInt8.self)
        var hap = 0.0
        for iy in 0..<16 { for ix in 0..<16 {
            let o = (h * (2 * iy + 1) / 32) * bpr + (w * (2 * ix + 1) / 32) * 4
            hap += (0.114 * Double(p[o]) + 0.587 * Double(p[o + 1]) + 0.299 * Double(p[o + 2])) / 255
        } }
        return hap / 256 * 12 - 4   // 0~1 을 -4~8 으로
    }

    // MARK: 알리기(메인)

    /// 밝기 값(-4 캄캄 ~ 10 햇빛)을 말로
    static func dangye(_ b: Double) -> String {
        if b < -2.5 { return "캄캄합니다" }
        if b < 0.5 { return "어둡습니다" }
        if b < 4 { return "실내 불빛 밝기입니다" }
        if b < 7.5 { return "밝습니다" }
        return "햇빛처럼 아주 밝습니다"
    }

    // MARK: 상품 바코드(길눈 SangpumIlgi)
    /// 0.3.1 우리 서버(편의점 상품 목록)에 먼저 묻고, 없으면 오픈푸드팩츠
    static func ireumChatgi(_ beonho: String) async -> String? {
        if let u = await seobeoMutgi(["b": beonho]) { return u }
        return await opeunpudeuIreum(beonho)
    }

    /// 우리 서버 sangpum.php — 상품(b=바코드)·알약(yak=새긴 글자) 찾기. 찾으면 읽을 말을 돌려줌
    static func seobeoMutgi(_ q: [String: String]) async -> String? {
        var c = URLComponents(string: "https://lvd.ada.or.kr/aigr/sangpum.php")!
        c.queryItems = q.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let u = c.url else { return nil }
        var rq = URLRequest(url: u, timeoutInterval: 5)
        rq.setValue("AigrApp/0.3.1 (kr.or.ada.app)", forHTTPHeaderField: "User-Agent")
        guard let dr = try? await URLSession.shared.data(for: rq),
              (dr.1 as? HTTPURLResponse)?.statusCode == 200,
              let j = try? JSONSerialization.jsonObject(with: dr.0) as? [String: Any],
              (j["ok"] as? Bool) == true,
              let m = j["mal"] as? String, !m.isEmpty else { return nil }
        return m
    }

    static func opeunpudeuIreum(_ beonho: String) async -> String? {
        guard beonho.allSatisfy({ $0.isNumber }),
              let u = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(beonho).json?fields=product_name_ko,product_name,brands,quantity") else { return nil }
        var rq = URLRequest(url: u, timeoutInterval: 6)
        rq.setValue("AigrApp/0.3 (kr.or.ada.app)", forHTTPHeaderField: "User-Agent")
        guard let dr = try? await URLSession.shared.data(for: rq),
              (dr.1 as? HTTPURLResponse)?.statusCode == 200,
              let j = try? JSONSerialization.jsonObject(with: dr.0) as? [String: Any],
              let p = j["product"] as? [String: Any] else { return nil }
        func g(_ k: String) -> String { ((p[k] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
        let ireum = g("product_name_ko").isEmpty ? g("product_name") : g("product_name_ko")
        guard !ireum.isEmpty else { return nil }
        var s = ""
        let br = g("brands").components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces) ?? ""
        if !br.isEmpty && !ireum.contains(br) { s += br + ", " }
        s += ireum
        let yang = g("quantity")
        if !yang.isEmpty { s += ", " + yang }
        return s
    }

    /// 0.3.1 알약 새긴 글자 — 가운데 가까운 영문·숫자 조각만(한 조각 1~8자)
    static func yakGeulja(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) -> [String] {
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages = ["en-US"]
        r.usesLanguageCorrection = false
        r.minimumTextHeight = 0.01
        try? VNImageRequestHandler(cvPixelBuffer: px, orientation: bh, options: [:]).perform([r])
        var on: [(String, Double)] = []
        for o in r.results ?? [] {
            guard let t = o.topCandidates(1).first, t.confidence >= 0.3 else { continue }
            let b = o.boundingBox
            let d = hypot(Double(b.midX) - 0.5, Double(b.midY) - 0.5)
            guard d < 0.35 else { continue }
            let k = t.string.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
            guard (1...8).contains(k.count) else { continue }
            on.append((k, d))
        }
        return on.sorted { $0.1 < $1.1 }.prefix(3).map { $0.0 }
    }

    /// 바코드 앞자리로 어느 나라에서 번호를 받은 상품인지
    static func nara(_ b: String) -> String {
        guard b.count == 13, let a3 = Int(b.prefix(3)) else { return "" }
        switch a3 {
        case 880: return "우리나라 상품입니다."
        case 450...459, 490...499: return "일본 상품입니다."
        case 690...699: return "중국 상품입니다."
        case 0...139: return "미국이나 캐나다 상품입니다."
        case 400...440: return "독일 상품입니다."
        case 300...379: return "프랑스 상품입니다."
        case 471: return "대만 상품입니다."
        case 885: return "태국 상품입니다."
        case 893: return "베트남 상품입니다."
        default: return ""
        }
    }

    /// 번호를 한 자씩 또박또박(영은 공으로)
    static func suja(_ b: String) -> String {
        let ir: [Character: String] = ["0": "공", "1": "일", "2": "이", "3": "삼", "4": "사",
                                       "5": "오", "6": "육", "7": "칠", "8": "팔", "9": "구"]
        return b.map { ir[$0] ?? String($0) }.joined(separator: " ")
    }

    // MARK: QR(길눈 QrEngine)
    static func eodi(_ x: Double, _ y: Double) -> String {
        // 2.53.0 카메라 화면 속 자리도 시계 방향으로(가운데에서 본 쪽, 위가 열두 시)
        let dx = x - 0.5, dy = 0.5 - y
        if abs(dx) < 0.17 && abs(dy) < 0.17 { return "카메라 한가운데에 있습니다." }
        var s = Int((atan2(dx, dy) * 180 / .pi / 30).rounded())
        if s <= 0 { s += 12 }
        return "카메라 화면의 \(s)시 쪽에 있습니다."
    }

    static func jongryuBoda(_ t: String) -> (String, String) {
        let l = t.lowercased()
        if l.hasPrefix("http://") || l.hasPrefix("https://") {
            let host = URL(string: t)?.host ?? ""
            return ("주소", "\(host) 사이트로 가는 QR입니다.")
        }
        if l.hasPrefix("tel:") { return ("전화번호", "전화번호 \(t.dropFirst(4)) 입니다.") }
        if l.hasPrefix("sms:") || l.hasPrefix("mailto:") { return ("연락처", "연락처 QR입니다.") }
        if l.hasPrefix("wifi:") { return ("와이파이", "와이파이 연결 QR입니다.") }
        return ("글", "글이 담긴 QR입니다.")
    }

    // MARK: 한마디 설명(길눈 Hanmadi)
    static func hanmadiBoda(_ px: CVPixelBuffer, _ bang: CGImagePropertyOrientation) -> String {
        let gal = VNClassifyImageRequest()
        let saram = VNDetectHumanRectanglesRequest()
        let geul = VNDetectTextRectanglesRequest()
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: bang, options: [:])
        try? h.perform([gal, saram, geul])
        var ireum: [String] = []
        for o in (gal.results ?? []).sorted(by: { $0.confidence > $1.confidence }) where o.confidence >= 0.35 {
            guard let k = NunSem.urimal[o.identifier], !ireum.contains(k) else { continue }
            ireum.append(k)
            if ireum.count >= 3 { break }
        }
        var jogak: [String] = []
        let su = (saram.results ?? []).filter { $0.confidence > 0.5 }.count
        if su == 1 { jogak.append("사람 한 명이 보입니다") }
        else if su > 1 { jogak.append("사람 \(su)명이 보입니다") }
        if !ireum.isEmpty {
            // 사람을 따로 셌으면 갈래의 사람은 뺌
            let nam = su > 0 ? ireum.filter { $0 != "사람" && $0 != "어린이" } : ireum
            if !nam.isEmpty { jogak.append(nam.joined(separator: ", ") + "인 듯합니다") }
        }
        if (geul.results ?? []).count >= 2 { jogak.append("글자가 보입니다") }
        return jogak.joined(separator: ". ")
    }

    static let urimal: [String: String] = [
        // 사람·동물
        "people": "사람", "adult": "사람", "child": "어린이", "baby": "아기", "crowd": "사람들",
        "dog": "개", "cat": "고양이", "bird": "새", "fish": "물고기", "horse": "말", "cow": "소",
        "chicken_animal": "닭", "insect": "벌레", "butterfly": "나비", "pigeon": "비둘기", "duck": "오리",
        // 먹을 것
        "food": "먹을 것", "fruit": "과일", "apple": "사과", "banana": "바나나", "orange": "귤", "grape": "포도",
        "strawberry": "딸기", "watermelon": "수박", "vegetable": "채소", "bread": "빵", "cake": "케이크",
        "cookie": "과자", "dessert": "후식", "rice": "밥", "noodles": "국수", "soup": "국", "pizza": "피자",
        "hamburger": "햄버거", "sandwich": "샌드위치", "sushi": "초밥", "egg": "달걀", "meat": "고기",
        "salad": "샐러드", "coffee": "커피", "tea_drink": "차", "juice": "주스", "beer": "맥주", "wine": "포도주",
        "drink": "마실 것", "ice_cream": "아이스크림", "chocolate": "초콜릿", "candy": "사탕", "kimchi": "김치",
        // 그릇·부엌
        "cup": "컵", "mug": "머그잔", "bottle": "병", "plate": "접시", "bowl": "그릇", "utensil": "수저",
        "spoon": "숟가락", "fork": "포크", "knife": "칼", "chopsticks": "젓가락", "kettle": "주전자",
        "refrigerator": "냉장고", "microwave": "전자레인지", "oven": "오븐", "stove": "가스레인지", "sink": "개수대",
        "kitchen_room": "부엌", "kitchen": "부엌",
        // 집·가구
        "chair": "의자", "table": "탁자", "desk": "책상", "sofa": "소파", "couch": "소파", "bed": "침대",
        "pillow": "베개", "blanket": "이불", "shelf": "선반", "bookshelf": "책장", "cabinet": "장",
        "door": "문", "window": "창문", "stairs": "계단", "curtain": "커튼", "lamp": "전등", "chandelier": "샹들리에",
        "mirror": "거울", "clock": "시계", "toilet": "변기", "bathroom_room": "화장실", "bathroom": "화장실",
        "bathtub": "욕조", "shower": "샤워기", "towel": "수건", "carpet": "깔개", "fan": "선풍기",
        "bedroom": "침실", "living_room": "거실", "office": "사무실", "classroom": "교실", "restaurant": "식당",
        "store": "가게", "supermarket": "마트",
        // 물건
        "book": "책", "document": "서류", "paper": "종이", "newspaper": "신문", "magazine": "잡지",
        "pen": "펜", "pencil": "연필", "scissors": "가위", "bag": "가방", "handbag": "손가방", "backpack": "배낭",
        "wallet": "지갑", "money": "돈", "coin": "동전", "key": "열쇠", "umbrella": "우산", "glasses": "안경",
        "sunglasses": "선글라스", "hat": "모자", "shoes": "신발", "sneaker": "운동화", "clothing": "옷",
        "shirt": "셔츠", "jacket": "외투", "coat": "외투", "pants": "바지", "jeans": "청바지", "dress": "원피스",
        "sock": "양말", "glove": "장갑", "watch": "손목시계", "jewelry": "장신구", "necklace": "목걸이",
        "toy": "장난감", "ball": "공", "doll": "인형", "teddy_bear": "곰 인형", "box": "상자", "basket": "바구니",
        "flower_pot": "화분", "vase": "꽃병", "candle": "양초", "medicine": "약", "pill": "알약",
        "cane": "지팡이", "wheelchair": "휠체어", "trash_can": "쓰레기통",
        // 전자 기기
        "computer": "컴퓨터", "laptop": "노트북", "computer_keyboard": "자판", "keyboard": "자판",
        "computer_mouse": "마우스", "monitor": "모니터", "television": "텔레비전", "phone": "전화기",
        "cellphone": "휴대전화", "smartphone": "휴대전화", "tablet": "태블릿", "headphones": "헤드폰",
        "speaker": "스피커", "camera": "카메라", "remote_control": "리모컨", "printer": "프린터",
        // 바깥
        "sky": "하늘", "cloud": "구름", "sun": "해", "moon": "달", "tree": "나무", "grass": "풀밭", "flower": "꽃",
        "plant": "식물", "leaf": "나뭇잎", "forest": "숲", "mountain": "산", "hill": "언덕", "rock": "바위",
        "river": "강", "lake": "호수", "sea": "바다", "ocean": "바다", "beach": "바닷가", "sand": "모래",
        "snow": "눈", "rain": "비", "water": "물", "fountain": "분수", "park": "공원", "garden": "정원",
        "road": "길", "street": "거리", "sidewalk": "보도", "crosswalk": "횡단보도", "bridge": "다리",
        "building": "건물", "house": "집", "apartment": "아파트", "skyscraper": "높은 건물", "tower": "탑",
        "temple": "절", "church": "교회", "palace": "궁궐", "castle": "성", "fence": "울타리", "wall": "벽",
        "signboard": "간판", "sign": "표지판", "traffic_light": "신호등", "streetlight": "가로등",
        "bench": "벤치", "parking_lot": "주차장", "station": "역", "airport": "공항", "stadium": "경기장",
        // 탈것
        "car": "자동차", "bus": "버스", "truck": "트럭", "taxi": "택시", "motorcycle": "오토바이",
        "bicycle": "자전거", "train": "기차", "subway": "지하철", "airplane": "비행기", "boat": "배", "ship": "배",
        "scooter": "킥보드",
        // 그 밖
        "painting": "그림", "drawing": "그림", "sculpture": "조각", "statue": "동상", "poster": "포스터",
        "musical_instrument": "악기", "piano": "피아노", "guitar": "기타", "drum": "북",
        "fire": "불", "smoke": "연기"
    ]

    // MARK: 문 찾기(길눈 MunChatgi)
    static func sigye(_ gak: Double) -> Int {
        var s = Int((gak / 30).rounded())
        s = ((s % 12) + 12) % 12
        return s == 0 ? 12 : s
    }

    /// 라이다 폰 — 공간 그물에서 "문"으로 나뉜 면들의 가운데(세상 좌표). 작으면 버림
    static func munJungsim(_ m: ARMeshAnchor) -> SIMD3<Float>? {
        let g = m.geometry
        guard let cls = g.classification else { return nil }
        let fc = g.faces.count
        guard fc > 0 else { return nil }
        let ipf = g.faces.indexCountPerPrimitive
        let bpi = g.faces.bytesPerIndex
        let ib = g.faces.buffer.contents()
        let vb = g.vertices.buffer.contents()
        let cb = cls.buffer.contents()
        let munBeon = UInt8(ARMeshClassification.door.rawValue)
        var hap = SIMD3<Float>(0, 0, 0)
        var n = 0
        let gan = max(1, fc / 2000)   // 면이 많으면 건너뛰며 셈
        var i = 0
        while i < fc {
            let c = cb.advanced(by: cls.offset + cls.stride * i).assumingMemoryBound(to: UInt8.self).pointee
            if c == munBeon {
                let ip = ib.advanced(by: i * ipf * bpi)
                let vi = bpi == 4 ? Int(ip.assumingMemoryBound(to: UInt32.self).pointee) : Int(ip.assumingMemoryBound(to: UInt16.self).pointee)
                let vp = vb.advanced(by: g.vertices.offset + g.vertices.stride * vi).assumingMemoryBound(to: Float.self)
                let w = m.transform * SIMD4<Float>(vp[0], vp[1], vp[2], 1)
                hap += SIMD3<Float>(w.x, w.y, w.z)
                n += 1
            }
            i += gan
        }
        guard n >= 12 else { return nil }
        return hap / Float(n)
    }

    /// 문 둘레 글자 — 호수·출입구 같은 짧은 글만 두 줄까지(폰 안에서만)
    static func munGeul(_ px: CVPixelBuffer) -> [String] {
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages = ["ko-KR", "en-US"]
        r.usesLanguageCorrection = false
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: .right, options: [:])
        try? h.perform([r])
        let obs = r.results ?? []
        var o: [String] = []
        for x in obs {
            guard let c = x.topCandidates(1).first, c.confidence >= 0.5 else { continue }
            let t = c.string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard t.count >= 1, t.count <= 14 else { continue }
            let jeokhap = t.range(of: "[0-9]", options: .regularExpression) != nil
                || ["호", "실", "입구", "출입", "출구", "문", "화장실", "사무", "센터", "PUSH", "PULL", "당기", "미세"].contains { t.contains($0) }
            guard jeokhap, !o.contains(t) else { continue }
            o.append(t)
            if o.count >= 2 { break }
        }
        return o
    }

    // MARK: 발 앞 계단·턱(길눈 TeokAllim 2.24.0) — 라이다 깊이로 바닥 높이의 끊김만 셈
    struct Teok { let georiM: Double; let nopi: Double; let naeryeo: Bool; let keun: Bool }

    /// 발 앞 폭 70센티미터 띠의 바닥 높이를 10센티미터 칸마다 모아, 끊겨 꺼지거나 솟는 첫 곳을 찾음
    static func bunseok(_ frame: ARFrame, _ dp: ARDepthData) -> Teok? {
        guard let pum = jeomdeul(frame, dp) else { return nil }
        // 칸: 앞 0.3미터~3.0미터, 10센티미터씩
        var kan = [[Float]](repeating: [], count: 27)
        for q in pum { let i = Int((q.0 - 0.3) / 0.1); if i >= 0 && i < 27 { kan[i].append(q.1) } }
        let nopi: [Float?] = kan.map { k in
            guard k.count >= 4 else { return nil }
            let s = k.sorted(); return s[s.count / 2]
        }
        // 이어지는 두 칸(사이 빈칸 50센티미터까지)의 높이가 6센티미터 넘게 끊기면 턱
        var ap: (Int, Float)? = nil
        for i in 0..<27 {
            guard let h = nopi[i] else { continue }
            if let a = ap, i - a.0 <= 6 {
                let j = a.0, hj = a.1
                let cha = h - hj
                if abs(cha) >= 0.06 {
                    // 뒤 칸 하나 더로 다짐(잡티 거르기)
                    let dwi = ((i + 1)..<min(27, i + 4)).compactMap { nopi[$0] }.first ?? h
                    if abs(dwi - hj) >= 0.05 && (dwi - hj) * cha > 0 {
                        let geori = 0.3 + Double(j) * 0.1 + 0.05 + Double(i - j) * 0.05
                        let n = Double(abs(cha))
                        return Teok(georiM: geori, nopi: n, naeryeo: cha < 0, keun: n >= 0.4)
                    }
                }
            }
            ap = (i, h)
        }
        return nil
    }

    /// 바닥 쪽 점이 넉넉히 보이는가(숙이기 안내용)
    static func badakBoim(_ frame: ARFrame, _ dp: ARDepthData) -> Bool {
        guard let pum = jeomdeul(frame, dp) else { return false }
        return pum.filter { $0.0 < 2.0 }.count >= 60
    }

    /// 깊이 점들을 세상 좌표로 옮겨, 몸 앞 띠 안의 (앞으로 거리, 높이)만 모음
    static func jeomdeul(_ frame: ARFrame, _ dp: ARDepthData) -> [(Float, Float)]? {
        let dm = dp.depthMap
        CVPixelBufferLockBaseAddress(dm, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(dm, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(dm) else { return nil }
        let w = CVPixelBufferGetWidth(dm), h = CVPixelBufferGetHeight(dm), bpr = CVPixelBufferGetBytesPerRow(dm)
        var sinroe: UnsafeMutableRawPointer? = nil
        var sbpr = 0
        if let cm = dp.confidenceMap {
            CVPixelBufferLockBaseAddress(cm, .readOnly)
            sinroe = CVPixelBufferGetBaseAddress(cm); sbpr = CVPixelBufferGetBytesPerRow(cm)
        }
        defer { if let cm = dp.confidenceMap { CVPixelBufferUnlockBaseAddress(cm, .readOnly) } }
        let img = frame.camera.imageResolution
        let sx = Float(w) / Float(img.width), sy = Float(h) / Float(img.height)
        let K = frame.camera.intrinsics
        let fx = K[0][0] * sx, fy = K[1][1] * sy, cx = K[2][0] * sx, cy = K[2][1] * sy
        let T = frame.camera.transform
        let kam = SIMD3<Float>(T.columns.3.x, T.columns.3.y, T.columns.3.z)
        // 카메라가 보는 쪽(-z)을 수평으로 눕힌 앞 방향과 오른쪽
        var ap = SIMD3<Float>(-T.columns.2.x, 0, -T.columns.2.z)
        let gil = (ap.x * ap.x + ap.z * ap.z).squareRoot()
        guard gil > 0.2 else { return nil }   // 폰이 너무 바닥만 보거나 하늘만 보면 쉼
        ap /= gil
        let oreun = SIMD3<Float>(-ap.z, 0, ap.x)
        var pum: [(Float, Float)] = []
        pum.reserveCapacity(1200)
        var v = 2
        while v < h {
            var u = 2
            while u < w {
                if let sp = sinroe, sp.load(fromByteOffset: v * sbpr + u, as: UInt8.self) < 1 { u += 6; continue }   // 믿음이 낮은 점은 뺌
                let d = base.load(fromByteOffset: v * bpr + u * 4, as: Float32.self)
                if d > 0.2 && d < 4.0 {
                    let xc = (Float(u) - cx) * d / fx, yc = (Float(v) - cy) * d / fy
                    let pc = SIMD4<Float>(xc, -yc, -d, 1)
                    let pw = T * pc
                    let rel = SIMD3<Float>(pw.x, pw.y, pw.z) - kam
                    let apGeori = rel.x * ap.x + rel.z * ap.z
                    let yeop = rel.x * oreun.x + rel.z * oreun.z
                    if abs(yeop) < 0.35 && apGeori > 0.3 && apGeori < 3.0 { pum.append((apGeori, pw.y)) }
                }
                u += 6
            }
            v += 6
        }
        return pum
    }


    /// 걸음 수를 우리말 수로(길눈 GeoreumSu)
    static func georeumSu(_ n: Int) -> String {
        let ir = ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉", "열"]
        return n >= 1 && n <= 10 ? ir[n] : "\(n)"
    }
}
