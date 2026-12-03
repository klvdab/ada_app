// LVD투어스튜디오 앱 — 1.5.0 투어 글쓰기 덜기, 토큰(유료 AI) 없이 규칙으로 (판 1.5.0, 빌드 261204-T12, 새방클, 이사장님 승인 261204 「1」)
//   ① 말로 지점 채우기 — 「말로 대본 쓰기」의 넣을 칸 「저절로 나누기」: 받아쓴 말을 문장마다 알맞은 칸으로 나눔(칸 이름을 말하면 그 칸으로), 먼저 알리고 「붙이기」로
//   ② 메모 정리하기 — 받아쓴 현장 메모의 군말 빼기·잇단 같은 낱말 줄이기·시계 숫자·문장 나누기 뒤 ①로
//   ③ 규칙으로 고치기 — 왼쪽·오른쪽 → 9시·3시 방향, 더듬어 → 만져, 말로 적은 시계 숫자 → 숫자. 이쪽·저쪽·분면은 알림만
// 규칙은 웹 lvdts_sae150.js(G150) · 안드로이드 Gyuchik150.kt 와 같음 — 같은 글이면 같은 결과
import Foundation
import SwiftUI

enum Gyuchik150 {
    static let KAN: [(String, String)] = [("text", "대본"), ("access", "이동 구간 안내"), ("touch", "만져 볼 것"), ("safe", "조심할 것"), ("gpos", "현장영상해설사 위치")]
    static func ireum(_ k: String) -> String { KAN.first { $0.0 == k }?.1 ?? "대본" }
    static let PYOJI: [(String, String)] = [("현장영상해설사 위치", "gpos"), ("해설사 위치", "gpos"), ("이동 구간 안내", "access"), ("이동 구간", "access"),
                                            ("만져 볼 것", "touch"), ("만져볼 것", "touch"), ("조심할 것", "safe"), ("대본", "text")]
    static let W_SAFE = ["조심", "위험", "주의", "미끄러", "미끄럽", "부딪", "차가 다니", "차가 지나", "자전거", "오토바이", "웅덩이", "턱이", "턱을", "문턱", "낮은 천장", "머리 위"]
    static let W_TOUCH = ["만져", "만지", "손으로", "손끝", "손바닥", "결이", "차갑", "차가운", "따뜻", "매끈", "매끄러", "거칠", "촉감", "감촉", "우툴두툴", "오돌토돌"]
    static let W_ACC = ["계단", "걸음", "미터", "걸어", "걸으", "돌아", "지나", "따라", "직진", "엘리베이터", "점자블록", "오르막", "내리막", "건너", "이동", "나아가"]
    static let FILLER: Set<String> = ["어", "어어", "어어어", "음", "음음", "으음", "흠", "에", "에에", "아아"]
    static let KKEUT = "(니다|세요|어요|아요|에요|예요|해요|지요|네요|군요|죠)(?=\\s)"

    static func bakkum(_ t: String, _ pat: String, _ to: String) -> String { MalDaebon.bakkum(t, pat, to) }
    static func has(_ t: String, _ pat: String) -> Bool { t.range(of: pat, options: .regularExpression) != nil }
    static func sp(_ t: String) -> String {
        var x = bakkum(t, "[ \\t]+", " "); x = bakkum(x, " *\\n *", "\n")
        return x.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    /// 시계 숫자만 — 말로 한 「열두 시 방향」 → 「12시 방향」
    static func sigye(_ t0: String) -> String {
        var t = t0
        for (w, n) in MalDaebon.SU { t = bakkum(t, "(^|[^가-힣])" + w + " ?시 ?(방향|쪽)", "$1\(n)시 $2") }
        return bakkum(t, "(\\d{1,2}) *시 *(방향|쪽)", "$1시 $2")
    }
    /// 말한 글 다듬기 — 시계 숫자, 부호 말
    static func dadeum(_ t0: String) -> String {
        var t = sigye(t0)
        for (w, b) in MalDaebon.BUHO { t = t.replacingOccurrences(of: w, with: b) }
        t = bakkum(t, " +([.,?!])", "$1")
        return sp(t)
    }
    /// 문장 나누기
    static func munjang(_ t0: String) -> [String] {
        let t = bakkum(t0, KKEUT, "$1.")
        var out: [String] = [], cur = ""
        for c in t {
            cur.append(c)
            if c == "." || c == "!" || c == "?" || c == "\n" {
                let x = cur.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
                if !x.isEmpty && x != "." { out.append(x) }
                cur = ""
            }
        }
        let y = cur.trimmingCharacters(in: .whitespacesAndNewlines)
        if !y.isEmpty { out.append(has(y, "[.!?]$") ? y : y + ".") }
        return out
    }
    static func gareugi(_ m: String) -> String {
        if has(m, "(저는|제가|해설사는)") && has(m, "(서 ?있|섭니다|서서|자리|위치)") { return "gpos" }
        if W_SAFE.contains(where: { m.contains($0) }) { return "safe" }
        if W_TOUCH.contains(where: { m.contains($0) }) { return "touch" }
        if W_ACC.contains(where: { m.contains($0) }) { return "access" }
        return "text"
    }
    struct Mun: Identifiable { let id: Int; var kan: String; let m: String; let jeong: Bool }
    /// ① 칸 저절로 나누기
    static func nanugi(_ t0: String) -> [Mun] {
        let t = bakkum(dadeum(t0), KKEUT, "$1.")
        let pat = "(" + PYOJI.map { $0.0.replacingOccurrences(of: " ", with: " ?") }.joined(separator: "|") + ")( ?칸)?"
        guard let re = try? NSRegularExpression(pattern: pat) else { return [] }
        let ns = t as NSString
        var segs: [(String, String)] = [], last = 0, kan = ""
        for m in re.matches(in: t, range: NSRange(location: 0, length: ns.length)) {
            if m.range.location < last { continue }
            let ap = ns.substring(to: m.range.location).trimmingCharacters(in: .whitespacesAndNewlines)
            if !(ap.isEmpty || has(ap, "[.!?]$")) { continue }
            let end = m.range.location + m.range.length
            if end < ns.length { let dwi = ns.substring(with: NSRange(location: end, length: 1)); if !has(dwi, "^[\\s.,:]$") { continue } }
            segs.append((kan, ns.substring(with: NSRange(location: last, length: m.range.location - last))))
            let nm = ns.substring(with: m.range(at: 1)).replacingOccurrences(of: " ", with: "")
            kan = PYOJI.first { $0.0.replacingOccurrences(of: " ", with: "") == nm }?.1 ?? "text"
            last = end
            while last < ns.length, has(ns.substring(with: NSRange(location: last, length: 1)), "^[\\s.,:]$") { last += 1 }
        }
        segs.append((kan, last < ns.length ? ns.substring(from: last) : ""))
        var out: [Mun] = []
        for (k, sg) in segs { for x in munjang(sg) { out.append(Mun(id: out.count, kan: k.isEmpty ? gareugi(x) : k, m: x, jeong: !k.isEmpty)) } }
        return out
    }
    /// ② 메모 정리하기
    static func jeongri(_ t0: String) -> String {
        let t1 = bakkum(t0, "[ \\t]+", " ")
        var o = "", prev = "", tok = ""
        func naegi() {
            guard !tok.isEmpty else { return }
            let bare = bakkum(tok, "[.,?!…~]+$", "")
            if FILLER.contains(bare) { if has(tok, "[.?!]$") && !o.isEmpty { o += String(tok.dropFirst(bare.count)) } }
            else if !(bare == prev && !bare.isEmpty) { prev = bare; o += tok }
            tok = ""
        }
        for c in t1 { if c == " " || c == "\n" { naegi(); o.append(c) } else { tok.append(c) } }
        naegi()
        var t = bakkum(o, " +([.,?!])", "$1"); t = bakkum(t, "([.,?!]){2,}", "$1"); t = bakkum(t, "^[ ,.]+", "")
        return munjang(dadeum(t)).joined(separator: " ")
    }
    /// ③ 규칙으로 고치기
    static let GOCHIM: [(String, String, Bool)] = [
        ("(^|[^(가-힣])(왼쪽|왼편)", "9시 방향", true),
        ("(^|[^(가-힣])(오른쪽|오른편)", "3시 방향", true),
        ("(^|[^가-힣])좌측(?!\\s*(상단|하단))", "9시 방향", true),
        ("(^|[^가-힣])우측(?!\\s*(상단|하단))", "3시 방향", true),
        ("더듬어", "만져", false), ("더듬으", "만지", false), ("더듬는", "만지는", false)
    ]
    struct Gochim { let t: String; let il: [String]; let namun: [String] }
    static func gochigi(_ t0: String) -> Gochim {
        var t = t0, il: [String] = []
        for (pat, to, pre) in GOCHIM {
            guard let re = try? NSRegularExpression(pattern: pat) else { continue }
            let ns = t as NSString
            let ms = re.matches(in: t, range: NSRange(location: 0, length: ns.length))
            if ms.isEmpty { continue }
            var ws: [String] = [], out = t as NSString
            for m in ms.reversed() {
                let preS = pre ? ns.substring(with: m.range(at: 1)) : ""
                let whole = ns.substring(with: m.range)
                let w = String(whole.dropFirst(preS.count)); if !ws.contains(w) { ws.insert(w, at: 0) }
                out = out.replacingCharacters(in: m.range, with: preS + to) as NSString
            }
            t = out as String
            il.append(ws.joined(separator: "·") + " → " + to + " (\(ms.count)곳)")
        }
        let d = sigye(t); if d != t { il.append("말로 적은 시계 숫자 → 숫자"); t = d }
        var namun: [String] = []
        if has(t, "(^|[^가-힣])(이쪽|저쪽)") { namun.append("이쪽·저쪽 — 어느 시 방향인지 정해 고쳐 주십시오") }
        if t.contains("더듬") { namun.append("더듬 — 만져로 고쳐 주십시오") }
        if t.contains("분면") { namun.append("분면 — 좌측 상단처럼 풀어 써 주십시오") }
        return Gochim(t: t, il: il, namun: namun)
    }
}

/// 나누기·고치기 미리 들은 것을 화면이 들고 있음
@MainActor
final class G150Sangtae: ObservableObject {
    static let shared = G150Sangtae()
    @Published var spotId = ""
    @Published var geul = ""
    @Published var miri: [Gyuchik150.Mun] = []
    struct Go: Identifiable { let id: Int; let spotId: String; let kan: String; let t: String }
    @Published var go: [Go] = []
    @Published var goIl: [String] = []
    @Published var goNamun: [String] = []

    /// 말로 대본 쓰기에서 「저절로 나누기」로 받아쓴 글이 오면 미리 나눔
    func batgi(_ s: Spot, _ t: String) {
        if spotId != s.id { geul = "" }
        spotId = s.id
        geul = geul.isEmpty ? t : geul + " " + t
        miriBogi()
    }
    func miriBogi() {
        miri = Gyuchik150.nanugi(geul)
        if miri.isEmpty { Danchu.shared.malhae("나눌 글이 없습니다."); return }
        Danchu.shared.malhae("칸마다 이렇게 나뉩니다. " + yoyak() + ". 문장마다 칸을 바꿀 수 있습니다. 붙이기를 누르면 붙습니다.")
    }
    func yoyak() -> String {
        var su: [String: Int] = [:]; for x in miri { su[x.kan, default: 0] += 1 }
        return Gyuchik150.KAN.filter { su[$0.0] != nil }.map { $0.1 + " \(su[$0.0]!)문장" }.joined(separator: ", ")
    }
    func butigi(_ k: Kos, _ s: Spot) {
        var n = 0
        for x in miri {
            if x.kan == "text" { k.setSpotText(s, MalDaebon.ipgi(k.spotText(s), x.m)) }
            else { s.d[x.kan] = MalDaebon.ipgi(s.s(x.kan), x.m) }
            n += 1
        }
        TourStore.shared.bakkwim()
        miri = []; geul = ""
        Danchu.shared.malhae("\(n)문장을 칸마다 붙였습니다.")
        Task { @MainActor in _ = await TourStore.shared.save(quiet: true) }
    }
    func gochimSalpi(_ k: Kos, _ spots: [Spot]) {
        var go: [Go] = [], il: [String] = [], namun: [String] = []
        for s in spots {
            for (key, nm) in Gyuchik150.KAN {
                let v = key == "text" ? k.spotText(s) : s.s(key)
                if v.isEmpty { continue }
                let r = Gyuchik150.gochigi(v), lab = k.spotLab(s) + " " + nm
                if r.t != v { go.append(Go(id: go.count, spotId: s.id, kan: key, t: r.t)); il.append(lab + ": " + r.il.joined(separator: ", ")) }
                for x in r.namun { namun.append(lab + ": " + x) }
            }
        }
        self.go = go; goIl = il; goNamun = namun
        Danchu.shared.malhae(il.isEmpty ? "규칙으로 바꿀 곳이 없습니다." + (namun.isEmpty ? "" : " 손으로 고칠 곳은 \(namun.count)군데 있습니다.")
                             : "\(il.count)군데를 이렇게 바꿉니다. " + il.joined(separator: ". ") + ". 고치기를 누르면 바뀝니다." + (namun.isEmpty ? "" : " 손으로 고칠 곳도 \(namun.count)군데 있습니다."))
    }
    func gochimHagi(_ k: Kos) {
        for x in go {
            guard let s = k.spot(x.spotId) else { continue }
            if x.kan == "text" { k.setSpotText(s, x.t) } else { s.d[x.kan] = x.t }
        }
        let n = go.count
        go = []; goIl = []; goNamun = []
        TourStore.shared.bakkwim()
        Danchu.shared.malhae("\(n)군데를 고쳤습니다. 앞 글은 판 되돌리기에 남습니다.")
        Task { @MainActor in _ = await TourStore.shared.save(quiet: true) }
    }
}

/// 지점 한 화면에 붙는 1.5.0 묶음 — 칸 나누기 미리 듣기·메모 정리·규칙으로 고치기
struct Gyuchik150Section: View {
    @EnvironmentObject var store: TourStore
    @ObservedObject private var g = G150Sangtae.shared
    let k: Kos
    let s: Spot
    var body: some View {
        Section("말로 지점 채우기 · 메모 정리 · 규칙으로 고치기") {
            Text("위 「말로 대본 쓰기」에서 넣을 칸을 「저절로 나누기」로 고르고 말하면, 문장마다 알맞은 칸으로 나누어 여기서 먼저 알려 드립니다. 아래 칸에 글을 직접 쳐도 됩니다.")
                .font(.footnote)
            TextField("나눌 글", text: Binding(get: { g.spotId == s.id ? g.geul : "" }, set: { g.spotId = s.id; g.geul = $0 }), axis: .vertical)
                .lineLimit(3...12).accessibilityLabel("나눌 글")
            Button("칸 나누기 미리 듣기") { g.spotId = s.id; g.miriBogi() }
            let memos = ((s.d["memos"] as? [[String: Any]]) ?? []).enumerated().filter { !geulja($0.element["text"]).isEmpty }
            ForEach(memos, id: \.offset) { i, m in
                Button("\(i + 1)번 메모 정리하기") {
                    let t = Gyuchik150.jeongri(geulja(m["text"]))
                    g.spotId = s.id
                    g.geul = g.geul.isEmpty ? t : g.geul + " " + t
                    store.say("정리한 메모를 나눌 글에 넣었습니다. " + t)
                    g.miriBogi()
                }
            }
            if g.spotId == s.id && !g.miri.isEmpty {
                Text("칸마다 이렇게 나뉩니다: " + g.yoyak() + ".").font(.headline)
                ForEach($g.miri) { $x in
                    Picker("\(x.id + 1). " + x.m + (x.jeong ? " (말로 정한 칸)" : ""), selection: $x.kan) {
                        ForEach(Gyuchik150.KAN, id: \.0) { Text($0.1).tag($0.0) }
                    }
                }
                Button("붙이기") { g.butigi(k, s) }.font(.headline)
            }
            Button("이 지점 규칙으로 고치기") { g.gochimSalpi(k, [s]) }
            Button("모든 지점 규칙으로 고치기") { g.gochimSalpi(k, k.allSpots) }
            if !g.goIl.isEmpty {
                Text("\(g.goIl.count)군데를 이렇게 바꿉니다.").font(.headline)
                ForEach(Array(g.goIl.enumerated()), id: \.offset) { i, x in Text("\(i + 1). " + x) }
                Button("고치기") { g.gochimHagi(k) }.font(.headline)
            }
            if !g.goNamun.isEmpty {
                Text("뜻을 알아야 해서 바꾸지 않은 곳(손으로 고쳐 주십시오):")
                ForEach(Array(g.goNamun.enumerated()), id: \.offset) { i, x in Text("\(i + 1). " + x) }
            }
        }
    }
}
