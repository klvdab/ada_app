// 아이폰 길눈 2.516.19 (대클, 할일장 대클 272번, 이사장님 승인 2026-12-31 21시 38분·23시 15분 「그래」) 새 부름말 감지기
//   옛 감지기(BureumGamji)는 소리가 섞인 녹음을 통째로 외워, 처음 듣는 분의 부름을 54번 가운데 2번만 알아들었음.
//   이번 것은 공개된 말소리 특징 모델(구글 speech_embedding, openWakeWord 배포, 아파치 2.0) 위에 작은 가름을 얹음.
//   셈은 안드로이드 BureumGwi.kt 와 한 줄 한 줄 같고, 그 셈은 컴퓨터에서 본보기 값과 맞대어 봄. 파일 BureumGwi.bin 도 두 폰이 같음.
//   켤 때마다 파일 안 시험 소리로 이 폰의 셈을 본보기 값과 대조함 — 판단 수가 0이거나 조금이라도 어긋나면 쓰지 않음(옛 감지기는 판단 0번인데도 통과했음).
import Accelerate
import AVFoundation
import Foundation
import QuartzCore

/// 셈만 — 16kHz 소리 → 멜 32칸 → 흐르는 합성곱 → 80밀리초마다 특징 96칸 → 「없음 / 하이 길눈 / 길눈아」
final class BureumGwiSem {
    static let CHANG = 512, GEOREUM = 160, MEL = 32, TEUK = 96

    private final class Cheung {
        let jong: Int, cout: Int, cin: Int, kh: Int, kw: Int
        let w: [Float], b: [Float]
        let hwal: Bool
        var moa: [[Float]] = []
        init(_ j: Int, _ co: Int, _ ci: Int, _ kh: Int, _ kw: Int, _ w: [Float], _ b: [Float], _ h: Bool) {
            jong = j; cout = co; cin = ci; self.kh = kh; self.kw = kw; self.w = w; self.b = b; hwal = h
        }
    }
    private struct Gareum { let h: Int; let n: Int; let w: [[Float]]; let b: [[Float]] }

    private(set) var pan = ""
    private(set) var kijun: Float = 0.7
    private var yeonsokKijun = 2, swim = 18, kan = 9
    private var chang = [Float](), melw = [Float](), mn = [Float](), sd = [Float]()
    private var cheung = [Cheung](), gareum = [Gareum]()
    private(set) var siheomSori = [Float](), siheomGab = [Float]()

    private var cosP = [Float](), sinP = [Float]()
    private var re = [Float](repeating: 0, count: 512), im = [Float](repeating: 0, count: 512)
    private var sori = [Float]()
    private var keun = [Float](repeating: -200, count: 200)
    private var keunI = 0
    private var teuk = [[Float]]()
    private var yeonsok = 0, swimNam = 0

    init?(_ d: Data) {
        let bt = [UInt8](d)
        var o = 0
        var ok = true
        func i32() -> Int {
            guard o + 4 <= bt.count else { ok = false; return 0 }
            let v = UInt32(bt[o]) | UInt32(bt[o + 1]) << 8 | UInt32(bt[o + 2]) << 16 | UInt32(bt[o + 3]) << 24
            o += 4
            return Int(Int32(bitPattern: v))
        }
        func fl(_ n: Int) -> [Float] {
            guard n >= 0, n < 4_000_000, o + 4 * n <= bt.count else { ok = false; return [] }
            var a = [Float](repeating: 0, count: n)
            a.withUnsafeMutableBytes { p in bt.withUnsafeBytes { q in
                if n > 0 { p.baseAddress!.copyMemory(from: q.baseAddress! + o, byteCount: 4 * n) }
            } }
            o += 4 * n
            return a
        }
        guard i32() == 0x324E4742 else { return nil }   // "BGN2"
        let np = i32()
        guard ok, np >= 0, np < 200, o + np <= bt.count else { return nil }
        pan = String(decoding: bt[o..<(o + np)], as: UTF8.self); o += np
        kijun = fl(1).first ?? 1
        yeonsokKijun = i32(); swim = i32(); kan = i32()
        chang = fl(Self.CHANG); melw = fl(Self.MEL * (Self.CHANG / 2 + 1))
        let nl = i32()
        guard ok, nl > 0, nl < 100, kan > 4, kan < 50 else { return nil }
        for _ in 0..<nl {
            let j = i32(), co = i32(), ci = i32(), kh = i32(), kw = i32(), bi = i32(), hw = i32()
            guard ok else { return nil }
            if j == 0 {
                let w = fl(co * ci * kh * kw)
                let b = bi == 1 ? fl(co) : []
                cheung.append(Cheung(0, co, ci, kh, kw, w, b, hw == 1))
            } else { cheung.append(Cheung(1, 0, 0, kh, kw, [], [], false)) }
        }
        mn = fl(Self.TEUK); sd = fl(Self.TEUK)
        let ng = i32()
        guard ok, ng > 0, ng < 20 else { return nil }
        for _ in 0..<ng {
            let h = i32(), n = i32()
            guard ok, h > 0, h < 1000, n > 0, n < 1000 else { return nil }
            var w = [[Float]](), b = [[Float]]()
            for (a, c) in [(h * Self.TEUK, h), (h * h * 3, h), (h * h * 3, h), (n * h * (kan - 4), n), (3 * n, 3)] { w.append(fl(a)); b.append(fl(c)) }
            gareum.append(Gareum(h: h, n: n, w: w, b: b))
        }
        let ns = i32()
        guard ok, ns > 0, o + 2 * ns <= bt.count else { return nil }
        for k in 0..<ns { siheomSori.append(Float(Int16(bitPattern: UInt16(bt[o + 2 * k]) | UInt16(bt[o + 2 * k + 1]) << 8)) / 32767) }
        o += 2 * ns
        siheomGab = fl(i32())
        guard ok else { return nil }
        for k in 0..<(Self.CHANG / 2) {
            let a = 2 * Double.pi * Double(k) / Double(Self.CHANG)
            cosP.append(Float(cos(a))); sinP.append(Float(sin(a)))
        }
    }

    /// 새 귀를 열 때 — 앞소리를 잊음
    func choGihwa() {
        sori = []; keun = [Float](repeating: -200, count: 200); keunI = 0; teuk = []; yeonsok = 0; swimNam = 0
        for c in cheung { c.moa = [] }
    }

    private func puri() {
        let N = Self.CHANG
        re.withUnsafeMutableBufferPointer { re in im.withUnsafeMutableBufferPointer { im in
            var j = 0
            for i in 1..<N {
                var b = N >> 1
                while j & b != 0 { j ^= b; b >>= 1 }
                j ^= b
                if i < j {
                    let t = re[i]; re[i] = re[j]; re[j] = t
                    let u = im[i]; im[i] = im[j]; im[j] = u
                }
            }
            var n = 2
            while n <= N {
                let st = N / n, h = n / 2
                var s = 0
                while s < N {
                    for k in 0..<h {
                        let c = cosP[k * st], d = -sinP[k * st]
                        let a = s + k, b = s + k + h
                        let xr = re[b] * c - im[b] * d, xi = re[b] * d + im[b] * c
                        re[b] = re[a] - xr; im[b] = im[a] - xi
                        re[a] += xr; im[a] += xi
                    }
                    s += n
                }
                n <<= 1
            }
        } }
    }

    private func mel(_ x: [Float], _ o: Int) -> [Float] {
        for i in 0..<Self.CHANG { re[i] = x[o + i] * 32767 * chang[i]; im[i] = 0 }
        puri()
        let nb = Self.CHANG / 2 + 1
        var him = [Float](repeating: 0, count: nb)
        for k in 0..<nb { him[k] = re[k] * re[k] + im[k] * im[k] }
        var m = [Float](repeating: 0, count: Self.MEL)
        var mx: Float = -200
        for c in 0..<Self.MEL {
            var s: Float = 0
            for k in 0..<nb { s += melw[c * nb + k] * him[k] }
            m[c] = 10 * log10f(max(s, 1e-10))
            if m[c] > mx { mx = m[c] }
        }
        keun[keunI] = mx; keunI = (keunI + 1) % keun.count
        let g = keun.max() ?? -200
        for c in 0..<Self.MEL { m[c] = max(m[c], g - 80) / 10 + 2 }
        return m
    }

    /// l 층 앞에서 갈래 수
    private func galrae(_ l: Int) -> Int {
        var i = l - 1
        while i >= 0 { if cheung[i].jong == 0 { return cheung[i].cout }; i -= 1 }
        return 1
    }

    /// 한 칸을 처음 층에 넣음 — 맨 끝까지 나오면 특징 96칸
    private func neoki(_ x0: [Float]) -> [Float]? {
        var x = x0
        for l in 0..<cheung.count {
            let c = cheung[l]
            if c.jong == 1 {
                if c.kh == 2 { c.moa.append(x); if c.moa.count < 2 { return nil } }
                let ch = galrae(l), np = x.count / ch / 2
                var y = [Float](repeating: -1e30, count: np * ch)
                let dul: [[Float]] = c.kh == 2 ? c.moa : [x]
                for z in dul { for p in 0..<np { for q in 0..<ch {
                    let v = max(z[2 * p * ch + q], z[(2 * p + 1) * ch + q])
                    if v > y[p * ch + q] { y[p * ch + q] = v }
                } } }
                c.moa = []
                x = y
            } else {
                if c.kh == 3 { c.moa.append(x); if c.moa.count < 3 { return nil } }
                let pok = x.count / c.cin, pad = c.kw / 2
                var y = [Float](repeating: 0, count: pok * c.cout)
                if !c.b.isEmpty { for p in 0..<pok { for q in 0..<c.cout { y[p * c.cout + q] = c.b[q] } } }
                let jul: [[Float]] = c.kh == 3 ? c.moa : [x]
                // 무게는 [시간][폭][들어옴][나감] 차례
                y.withUnsafeMutableBufferPointer { yp in c.w.withUnsafeBufferPointer { wp in
                    for t in 0..<c.kh { jul[t].withUnsafeBufferPointer { z in
                        for f in 0..<c.kw {
                            let wo = (t * c.kw + f) * c.cin * c.cout
                            for p in 0..<pok {
                                let pp = p + f - pad
                                if pp < 0 || pp >= pok { continue }
                                cblas_sgemv(CblasRowMajor, CblasTrans, Int32(c.cin), Int32(c.cout), 1, wp.baseAddress! + wo, Int32(c.cout),
                                            z.baseAddress! + pp * c.cin, 1, 1, yp.baseAddress! + p * c.cout, 1)
                            }
                        }
                    } }
                } }
                if c.hwal { for i in 0..<y.count { let v = y[i]; y[i] = max(v < 0 ? v * 0.2 : v, -0.4) } }
                if c.kh == 3 { c.moa.removeFirst() }
                x = y
            }
        }
        return x
    }

    private func gyeop(_ x: [[Float]], _ w: [Float], _ b: [Float], _ cin: Int, _ h: Int, _ k: Int) -> [[Float]] {
        var r = [[Float]]()
        for t in 0...(x.count - k) {
            var y = b
            for o in 0..<h {
                var s = b[o]
                for i in 0..<cin { for j in 0..<k { s += w[(o * cin + i) * k + j] * x[t + j][i] } }
                y[o] = max(s, 0)
            }
            r.append(y)
        }
        return r
    }

    private func pandan() -> [Float] {
        var x = [[Float]]()
        for t in 0..<kan { var a = teuk[t]; for i in 0..<Self.TEUK { a[i] = (a[i] - mn[i]) / sd[i] }; x.append(a) }
        var p: [Float] = [0, 0, 0]
        for g in gareum {
            let a1 = gyeop(x, g.w[0], g.b[0], Self.TEUK, g.h, 1)
            let a2 = gyeop(a1, g.w[1], g.b[1], g.h, g.h, 3)
            let a = gyeop(a2, g.w[2], g.b[2], g.h, g.h, 3)
            var v = [Float](repeating: 0, count: g.h * a.count)
            for i in 0..<g.h { for t in 0..<a.count { v[i * a.count + t] = a[t][i] } }
            var y = g.b[3]
            for o in 0..<g.n { var s = g.b[3][o]; for i in 0..<v.count { s += g.w[3][o * v.count + i] * v[i] }; y[o] = max(s, 0) }
            var z = g.b[4]
            for o in 0..<3 { var s = g.b[4][o]; for i in 0..<g.n { s += g.w[4][o * g.n + i] * y[i] }; z[o] = s }
            let m = max(z[0], max(z[1], z[2]))
            let e = z.map { expf($0 - m) }
            let h = e[0] + e[1] + e[2]
            for i in 0..<3 { p[i] += e[i] / h / Float(gareum.count) }
        }
        return p
    }

    /// 16kHz 소리를 받음 → 이번에 나온 판단들. 부름이면 bureum 에 갈래(1 하이 길눈, 2 길눈아)와 값
    @discardableResult
    func neoki16(_ x: [Float], _ bureum: ((Int, Float) -> Void)? = nil) -> [[Float]] {
        sori += x
        var nae = [[Float]]()
        var o = 0
        while sori.count - o >= Self.CHANG {
            let m = mel(sori, o)
            o += Self.GEOREUM
            guard let e = neoki(m) else { continue }
            teuk.append(e)
            if teuk.count > kan { teuk.removeFirst() }
            if teuk.count < kan { continue }
            let p = pandan()
            nae.append(p)
            if swimNam > 0 { swimNam -= 1 }
            if p[1] + p[2] >= kijun { yeonsok += 1 } else { yeonsok = 0 }
            if yeonsok >= yeonsokKijun && swimNam == 0 {
                yeonsok = 0; swimNam = swim
                bureum?(p[1] >= p[2] ? 1 : 2, p[1] + p[2])
            }
        }
        if o > 0 { sori.removeFirst(o) }
        return nae
    }
}

/// 마이크 소리를 받아 부름을 알림 — 받아쓰기 귀(MalDeutgi)와 함께 돎. 먼저 알아들은 쪽이 대답
final class BureumGwi {
    static let shared = BureumGwi()
    private let jul = DispatchQueue(label: "gn.bureumgwi", qos: .userInitiated)
    private var sem: BureumGwiSem?          // jul 에서만
    private var cheot = true
    private let jamgeum = NSLock()
    private var _junbi = false
    /// 스스로 대조를 통과해 듣고 있음
    var junbi: Bool { jamgeum.lock(); defer { jamgeum.unlock() }; return _junbi }
    private var wonRate = 0.0, wonT = 0.0, majimakT = 0.0
    private var won = [Float]()
    private var millim = 0                  // 셈이 밀린 조각 수(jamgeum)

    func junbiHagi() {
        guard cheot else { return }
        cheot = false
        jul.async { [weak self] in self?.junbiSil() }
    }

    private func girok(_ e: String, _ g: [String: Any]) { DispatchQueue.main.async { Girok.shared.namgi(e, g) } }

    private func junbiSil() {
        guard let u = Bundle.main.url(forResource: "BureumGwi", withExtension: "bin"), let d = try? Data(contentsOf: u), let s = BureumGwiSem(d) else {
            girok("gwi_gamji_mot", ["kkadak": "pail"]); return
        }
        let t0 = CACurrentMediaTime()
        var nae = [[Float]](), i = 0
        while i < s.siheomSori.count {
            let e = min(i + 777, s.siheomSori.count)
            nae += s.neoki16(Array(s.siheomSori[i..<e])); i = e
        }
        let ms = (CACurrentMediaTime() - t0) * 1000
        var cha: Float = 0
        let gateum = !nae.isEmpty && nae.count * 3 == s.siheomGab.count
        if gateum { for (k, p) in nae.enumerated() { for q in 0..<3 { cha = max(cha, abs(p[q] - s.siheomGab[k * 3 + q])) } } }
        let ok = gateum && cha < 0.02
        s.choGihwa()
        sem = s
        jamgeum.lock(); _junbi = ok; jamgeum.unlock()
        girok("gwi_gamji_daejo", ["ok": ok, "pandan": nae.count, "gidae": s.siheomGab.count / 3, "cha": Double(cha), "ms": Int(ms),
                                  "sori_ms": s.siheomSori.count / 16, "pan": s.pan])
    }

    /// 마이크 줄에서 부름 — 조각을 베껴 내 줄로
    func neoki(_ buf: AVAudioPCMBuffer) {
        guard junbi, buf.frameLength > 0, buf.format.sampleRate > 0 else { return }
        let n = Int(buf.frameLength), st = max(1, buf.stride)
        var a = [Float](repeating: 0, count: n)
        if let ch = buf.floatChannelData { for i in 0..<n { a[i] = ch[0][i * st] } }
        else if let ch = buf.int16ChannelData { for i in 0..<n { a[i] = Float(ch[0][i * st]) / 32768 } }
        else { return }
        jamgeum.lock()
        // 셈이 1초 넘게 밀리면(폰이 바쁠 때) 새 소리를 버려 뒤처지지 않게
        if millim > 40 { jamgeum.unlock(); return }
        millim += 1
        jamgeum.unlock()
        let r = buf.format.sampleRate
        jul.async { [weak self] in
            guard let s = self else { return }
            s.bakkugi(a, r)
            s.jamgeum.lock(); s.millim -= 1; s.jamgeum.unlock()
        }
    }

    /// 마이크 빠르기 → 16kHz(녹음과 같은 직선 연결). 빠르기가 바뀌거나 1초 넘게 끊기면 앞소리를 잊음
    private func bakkugi(_ a: [Float], _ r: Double) {
        guard let s = sem else { return }
        let t = CACurrentMediaTime()
        if r != wonRate || t - majimakT > 1 { s.choGihwa(); won = []; wonT = 0; wonRate = r }
        majimakT = t
        won += a
        let geol = r / 16000
        var o = [Float]()
        o.reserveCapacity(Int(Double(won.count) / geol) + 1)
        while wonT + 1 < Double(won.count) {
            let j = Int(wonT), f = Float(wonT - Double(j))
            o.append(max(-1, min(1, won[j] + (won[j + 1] - won[j]) * f)))
            wonT += geol
        }
        let beorim = min(Int(wonT), won.count)
        if beorim > 0 { won.removeFirst(beorim); wonT -= Double(beorim) }
        s.neoki16(o) { g, v in
            DispatchQueue.main.async { MalDeutgi.shared.gamjiBureum(g == 1 ? "hai" : "gilnuna", Double(v)) }
        }
    }
}
