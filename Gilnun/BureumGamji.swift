// 2.515.0 빌드 5 (261222-I141, 대클, 이사장님 승인 「그래.. 해보자」·「계속하자」 — 「메타보다 더 빠르게 0.1초로」) 길눈 전용 부름말 감지기
//   받아쓰기를 거치지 않고 소리 모양만 보고 0.03초마다 「없음 / 하이 길눈 / 길눈아」를 가름.
//   셈은 tools/bureum_gamji/pon_heullim.py(파이썬 본보기)를 한 줄 한 줄 그대로 옮긴 것 — 본보기는 기르는 셈과 값이 같음을 대조해 둠(차이 0.000002).
//   ★켤 때마다 JSON 에 담긴 시험 소리를 이 셈으로 돌려 본보기 값과 대조(jachegeomsa) — 어긋나면 감지기를 쓰지 않음.
//   ★지금은 「함께 쓰기 — 기록만」: 감지기가 알아들으면 기록만 남기고 부르지는 않음. 받아쓰기보다 몇 밀리초 먼저 알아들었는지,
//     받아쓰기가 알아들었을 때 감지기도 알아들었는지를 기록으로 견준 뒤, 숫자로 확인되면 앞세움(이사장님 승인 뒤).
//   ★JSON 의 gajja 가 참이면 기계로 만든 시험 감지기 — 폰 셈 대조만 하고 듣지 않음.
//   칸이 하나 들어올 때마다 합성곱 세 층의 새 값만 셈 → 1초에 약 5백만 번 곱셈(폰 전지·열 걱정 없는 크기)
import Accelerate
import AVFoundation
import Foundation
import QuartzCore

final class BureumGamji {
    static let shared = BureumGamji()

    // MARK: 감지기 무게와 잣대(JSON)
    private var W1 = [Float](), B1 = [Float](), W2 = [Float](), B2 = [Float](), W3 = [Float](), B3 = [Float]()
    private var D = [Float](), DB = [Float](), mn = [Float](), sd = [Float](), melw = [Float]()
    private var COS = [Float](), SIN = [Float]()
    private var kijun: Float = 0.85
    private var yeonsokKijun = 2
    private var georeumPan = 3
    private(set) var gajja = true
    private(set) var pan = ""
    private static let CHANG = 400, GEOREUM = 160, NFFT = 512, MEL = 40, KAN = 98, C = 64
    private static let BIN = NFFT / 2 + 1   // 257
    private static let gallae = ["eopseum", "hai", "gilnuna"]

    /// 켤 수 있음(JSON 을 읽었고 스스로 대조를 통과함)
    private(set) var junbi = false
    /// 실제로 듣고 있음(진짜 감지기 + 대조 통과)
    var deutneunda: Bool { junbi && !gajja }
    private var cheotBeon = true
    private let jul = DispatchQueue(label: "gn.bureumgamji", qos: .userInitiated)

    // MARK: 흐르는 셈의 자리(jul 에서만)
    private var sori = [Float]()          // 16kHz 로 바꾼 소리 중 아직 칸을 만들지 않은 것
    private var f = [[Float]](), h1 = [[Float]](), h2 = [[Float]](), h3 = [[Float]]()
    private var kan = 0
    private var yeonsok = 0
    private var last = 0
    private var swimKkaji = 0            // 한 번 알아들은 뒤 1.5초는 다시 부르지 않음
    // 16kHz 로 바꾸기 — BureumNokeum 녹음과 같은 직선 잇기
    private var wonRate: Double = 0
    private var won = [Float]()
    private var wonT: Double = 0

    /// 마지막으로 감지기가 알아들은 때(폰 시계, 초)와 갈래 — MalDeutgi 가 받아쓰기와 견줌
    private let jamgeum = NSLock()
    private var _majimak: (t: Double, mal: String)?
    var majimak: (t: Double, mal: String)? { jamgeum.lock(); defer { jamgeum.unlock() }; return _majimak }

    // MARK: 켜기

    /// 처음 한 번 — 길눈에 든 BureumGamji.json 을 읽고 스스로 대조
    func junbiHagi() {
        guard cheotBeon else { return }
        cheotBeon = false
        jul.async { [weak self] in self?._junbi() }
    }

    private func _junbi() {
        guard let u = Bundle.main.url(forResource: "BureumGamji", withExtension: "json"),
              let d = try? Data(contentsOf: u),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let mu = j["muge"] as? [String: Any] else {
            Self.girok("gamji_eopseum", [:])
            return
        }
        func pyeol(_ a: Any?) -> [Float] {
            var o = [Float]()
            func g(_ x: Any) { if let l = x as? [Any] { l.forEach(g) } else if let n = x as? NSNumber { o.append(n.floatValue) } }
            if let a = a { g(a) }
            return o
        }
        W1 = pyeol(mu["c1.weight"]); B1 = pyeol(mu["c1.bias"])
        W2 = pyeol(mu["c2.weight"]); B2 = pyeol(mu["c2.bias"])
        W3 = pyeol(mu["c3.weight"]); B3 = pyeol(mu["c3.bias"])
        D = pyeol(mu["d.weight"]); DB = pyeol(mu["d.bias"])
        mn = pyeol(j["mn"]); sd = pyeol(j["sd"]); melw = pyeol(j["melw"])
        kijun = (j["kijun"] as? NSNumber)?.floatValue ?? 0.85
        yeonsokKijun = (j["yeonsok"] as? NSNumber)?.intValue ?? 2
        georeumPan = (j["georeum_pan"] as? NSNumber)?.intValue ?? 3
        gajja = (j["gajja"] as? Bool) ?? true
        pan = (j["pan"] as? String ?? "") + " " + (j["mandeun"] as? String ?? "")
        let C = Self.C, M = Self.MEL
        guard W1.count == C * M * 5, W2.count == C * C * 5, W3.count == C * C * 5, B1.count == C, B2.count == C, B3.count == C,
              D.count == 3 * C, DB.count == 3, mn.count == M, sd.count == M, melw.count == M * Self.BIN else {
            Self.girok("gamji_mot", ["kkadak": "muge_keugi"])
            return
        }
        // 창(한)을 미리 곱한 실수·허수 판 — 본보기 COS·SIN 과 같음
        COS = [Float](repeating: 0, count: Self.BIN * Self.CHANG)
        SIN = [Float](repeating: 0, count: Self.BIN * Self.CHANG)
        for n in 0..<Self.CHANG {
            let han = 0.5 - 0.5 * cos(2 * Double.pi * Double(n) / Double(Self.CHANG))
            for k in 0..<Self.BIN {
                let a = 2 * Double.pi * Double((k * n) % Self.NFFT) / Double(Self.NFFT)
                COS[k * Self.CHANG + n] = Float(cos(a) * han)
                SIN[k * Self.CHANG + n] = Float(sin(a) * han)
            }
        }
        // 스스로 대조
        guard let js = j["jachegeomsa"] as? [String: Any], let b64 = js["sori_b64"] as? String, let sd16 = Data(base64Encoded: b64),
              let kanG = js["kan"] as? [NSNumber], let hw = js["hwakryul"] as? [[NSNumber]] else {
            Self.girok("gamji_mot", ["kkadak": "jachegeomsa_eopseum"])
            return
        }
        let jogak = (js["jogak"] as? NSNumber)?.intValue ?? 777
        let heoyong = (js["heoyong"] as? NSNumber)?.floatValue ?? 1e-3
        let bt = [UInt8](sd16)
        var x = [Float](); x.reserveCapacity(bt.count / 2)
        var bi = 0
        while bi + 1 < bt.count { x.append(Float(Int16(bitPattern: UInt16(bt[bi]) | (UInt16(bt[bi + 1]) << 8))) / 32767); bi += 2 }
        churiChoGihwa()
        var nae = [(Int, [Float])]()
        let t0 = CACurrentMediaTime()
        var i = 0
        while i < x.count { nae += soriNeoki(Array(x[i..<min(x.count, i + jogak)]), girokman: true); i += jogak }
        let ms = (CACurrentMediaTime() - t0) * 1000
        var cha: Float = 0
        let gateum = nae.count == kanG.count && zip(nae, kanG).allSatisfy { $0.0 == $1.intValue }
        if gateum {
            for (a, b) in zip(nae, hw) { for c in 0..<3 { cha = max(cha, abs(a.1[c] - b[c].floatValue)) } }
        }
        let ok = gateum && cha <= heoyong
        churiChoGihwa()
        junbi = ok
        Self.girok("gamji_jachegeomsa", ["ok": ok, "pandan": nae.count, "gidae": kanG.count, "cha": Double(cha),
                                                 "ms": Int(ms), "sori_cho": Double(x.count) / 16000, "gajja": gajja, "pan": pan])
    }

    /// 기록은 늘 큰 줄에서(감지기 줄에서 바로 쓰지 않음)
    private static func girok(_ e: String, _ g: [String: Any]) { DispatchQueue.main.async { Girok.shared.namgi(e, g) } }

    private func churiChoGihwa() {
        sori = []; f = []; h1 = []; h2 = []; h3 = []; kan = 0; yeonsok = 0; last = 0; swimKkaji = 0
        won = []; wonT = 0; wonRate = 0
    }

    // MARK: 소리 받기(마이크 줄에서 부름 — 조각을 베껴 내 줄로 넘김)

    func neoki(_ buf: AVAudioPCMBuffer) {
        guard deutneunda, let ch = buf.floatChannelData, buf.frameLength > 0, buf.format.sampleRate > 0 else { return }
        let a = Array(UnsafeBufferPointer(start: ch[0], count: Int(buf.frameLength)))
        let r = buf.format.sampleRate
        jul.async { [weak self] in self?.bakkugi(a, r) }
    }

    /// 마이크 빠르기(48kHz 등) → 16kHz, 조각 사이도 끊김 없이
    private func bakkugi(_ a: [Float], _ r: Double) {
        if r != wonRate { churiChoGihwa(); wonRate = r }
        won += a
        let geol = r / 16000
        var o = [Float]()
        o.reserveCapacity(Int(Double(won.count) / geol) + 1)
        while wonT + 1 < Double(won.count) {
            let j = Int(wonT), fr = Float(wonT - Double(j))
            let v0 = won[j], v1 = won[j + 1]
            o.append(max(-1, min(1, v0 + (v1 - v0) * fr)))
            wonT += geol
        }
        let beorim = min(Int(wonT), won.count)
        if beorim > 0 { won.removeFirst(beorim); wonT -= Double(beorim) }
        _ = soriNeoki(o, girokman: false)
    }

    // MARK: 셈 — pon_heullim.py 와 한 줄 한 줄 같음

    /// 출력[o] = 무게[o, :] · v + 치우침[o], 0 아래는 0
    private func cheung(_ W: [Float], _ B: [Float], _ v: [Float]) -> [Float] {
        var y = B
        let n = Int32(v.count)
        W.withUnsafeBufferPointer { w in v.withUnsafeBufferPointer { x in y.withUnsafeMutableBufferPointer { yy in
            cblas_sgemv(CblasRowMajor, CblasNoTrans, Int32(Self.C), n, 1, w.baseAddress!, n, x.baseAddress!, 1, 1, yy.baseAddress!, 1)
        } } }
        for i in 0..<y.count where y[i] < 0 { y[i] = 0 }
        return y
    }

    /// 층 값 여럿(오래된 것부터, 간격 dil)을 [i*5+k] 차례로 펼침
    private func pyeolchigi(_ a: [[Float]], _ dil: Int) -> [Float] {
        let n = a.count, ch = a[0].count
        var v = [Float](repeating: 0, count: ch * 5)
        for k in 0..<5 {
            let s = a[n - 1 - (4 - k) * dil]
            for i in 0..<ch { v[i * 5 + k] = s[i] }
        }
        return v
    }

    private func kanNeoki(_ fr: [Float]) {
        f.append(fr); kan += 1
        if f.count >= 5 { h1.append(cheung(W1, B1, pyeolchigi(f, 1))) }
        if h1.count >= 9 { h2.append(cheung(W2, B2, pyeolchigi(h1, 2))) }
        if h2.count >= 17 { h3.append(cheung(W3, B3, pyeolchigi(h2, 4))) }
        if f.count > 120 { f.removeFirst(f.count - 120) }
        if h1.count > 120 { h1.removeFirst(h1.count - 120) }
        if h2.count > 120 { h2.removeFirst(h2.count - 120) }
        if h3.count > 120 { h3.removeFirst(h3.count - 120) }
    }

    private func pandan() -> [Float]? {
        guard kan >= Self.KAN else { return nil }
        let n = Self.KAN - 28
        guard h3.count >= n else { return nil }
        var m = [Float](repeating: -.greatestFiniteMagnitude, count: Self.C)
        for s in h3.suffix(n) { for i in 0..<Self.C where s[i] > m[i] { m[i] = s[i] } }
        var z = [Float](repeating: 0, count: 3)
        for c in 0..<3 {
            var hap = DB[c]
            for i in 0..<Self.C { hap += D[c * Self.C + i] * m[i] }
            z[c] = hap
        }
        let zm = z.max()!
        let e = z.map { exp($0 - zm) }
        let s = e.reduce(0, +)
        return e.map { $0 / s }
    }

    /// 16kHz 소리 → 칸 → 3칸마다 판단. girokman 이면(스스로 대조) 부르지 않고 판단만 돌려줌
    @discardableResult
    private func soriNeoki(_ x16: [Float], girokman: Bool) -> [(Int, [Float])] {
        sori += x16
        var nae = [(Int, [Float])]()
        var p = [Float](repeating: 0, count: Self.BIN)
        var lm = [Float](repeating: 0, count: Self.MEL)
        var s0 = 0
        while sori.count - s0 >= Self.CHANG {
            var re = [Float](repeating: 0, count: Self.BIN), im = [Float](repeating: 0, count: Self.BIN)
            sori.withUnsafeBufferPointer { sp in
                let fr = sp.baseAddress! + s0
                COS.withUnsafeBufferPointer { c in re.withUnsafeMutableBufferPointer { r in
                    cblas_sgemv(CblasRowMajor, CblasNoTrans, Int32(Self.BIN), Int32(Self.CHANG), 1, c.baseAddress!, Int32(Self.CHANG), fr, 1, 0, r.baseAddress!, 1) } }
                SIN.withUnsafeBufferPointer { c in im.withUnsafeMutableBufferPointer { r in
                    cblas_sgemv(CblasRowMajor, CblasNoTrans, Int32(Self.BIN), Int32(Self.CHANG), 1, c.baseAddress!, Int32(Self.CHANG), fr, 1, 0, r.baseAddress!, 1) } }
            }
            for k in 0..<Self.BIN { p[k] = re[k] * re[k] + im[k] * im[k] }
            melw.withUnsafeBufferPointer { w in p.withUnsafeBufferPointer { pp in lm.withUnsafeMutableBufferPointer { l in
                cblas_sgemv(CblasRowMajor, CblasNoTrans, Int32(Self.MEL), Int32(Self.BIN), 1, w.baseAddress!, Int32(Self.BIN), pp.baseAddress!, 1, 0, l.baseAddress!, 1) } } }
            var fr = [Float](repeating: 0, count: Self.MEL)
            for i in 0..<Self.MEL { fr[i] = (log(lm[i] + 1e-6) - mn[i]) / sd[i] }
            kanNeoki(fr)
            s0 += Self.GEOREUM
            if kan >= Self.KAN && (kan - Self.KAN) % georeumPan == 0, let pr = pandan() {
                nae.append((kan - 1, pr))
                if !girokman { palbyeol(pr) }
            }
        }
        if s0 > 0 { sori.removeFirst(s0) }
        return nae
    }

    /// 본보기 heullyeo_bogi 와 같은 잣대 — 같은 갈래가 기준을 두 번 잇달아 넘으면 알아들음
    private func palbyeol(_ pr: [Float]) {
        let g = pr[1] >= pr[2] ? 1 : 2
        if pr[g] >= kijun && (yeonsok == 0 || g == last) { yeonsok += 1; last = g } else { yeonsok = 0 }
        guard yeonsok >= yeonsokKijun, kan >= swimKkaji else { return }
        yeonsok = 0
        swimKkaji = kan + 150
        let mal = Self.gallae[g]
        let t = CACurrentMediaTime()
        jamgeum.lock(); _majimak = (t, mal); jamgeum.unlock()
        let malKkeut = MalDeutgi.shared.malKkeutMs()
        DispatchQueue.main.async {
            Self.girok("gamji_bureum", ["mal": mal, "hwakryul": Double(pr[g]), "malkkeut_ms": malKkeut ?? -1, "bangsik": "girokman"])
        }
    }
}
