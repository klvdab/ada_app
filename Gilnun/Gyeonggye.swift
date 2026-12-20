import Foundation

/// 2.514.0 (261220, 이사장님 21시 37분 「지역경계와 지역을 자동으로 체크해 대입해주는 기능을 소홀히 하면 안 돼」)
/// 전국 시·군·구 경계(sigungu.bin, 통계청 2018 경계를 바탕으로 이름 바뀐 곳을 고침 — 군위군은 대구, 나뉜 인천 구는 시까지만).
/// 인터넷 없이 위도·경도만으로 지금 어느 시·도, 시·군·구인지 곧바로 앎
final class Gyeonggye {
    static let shared = Gyeonggye()
    private struct Goli { let x: [Int32]; let y: [Int32] }
    private struct Gu { let sido: String; let ireum: String; let goli: [Goli]; let x0: Int32, y0: Int32, x1: Int32, y1: Int32 }
    private var deul: [Gu] = []
    private let jamulsoe = NSLock()
    private var majimak: (Double, Double, (String, [String])?)?

    private init() {
        guard let u = Bundle.main.url(forResource: "sigungu", withExtension: "bin"), let d = try? Data(contentsOf: u) else { return }
        let b = [UInt8](d); var i = 0
        func u8() -> Int { i += 1; return Int(b[i - 1]) }
        func u16() -> Int { i += 2; return Int(b[i - 2]) | Int(b[i - 1]) << 8 }
        func i16() -> Int32 { Int32(Int16(bitPattern: UInt16(u16()))) }
        func i32() -> Int32 { let a = u16(), c = u16(); return Int32(bitPattern: UInt32(a) | UInt32(c) << 16) }
        func geul(_ n: Int) -> String { i += n; return String(decoding: b[(i - n)..<i], as: UTF8.self) }
        let sd = (0..<u8()).map { _ in geul(u8()) }
        for _ in 0..<u16() {
            let s = sd[u8()], nm = geul(u8())
            var gl: [Goli] = []
            var x0 = Int32.max, y0 = Int32.max, x1 = Int32.min, y1 = Int32.min
            for _ in 0..<u16() {
                let n = u16()
                var x = i32(), y = i32(), xs: [Int32] = [x], ys: [Int32] = [y]
                for _ in 1..<n { x += i16(); y += i16(); xs.append(x); ys.append(y) }
                x0 = min(x0, xs.min()!); x1 = max(x1, xs.max()!); y0 = min(y0, ys.min()!); y1 = max(y1, ys.max()!)
                gl.append(Goli(x: xs, y: ys))
            }
            deul.append(Gu(sido: s, ireum: nm, goli: gl, x0: x0, y0: y0, x1: x1, y1: y1))
        }
    }

    /// 「부산」, 「경기도」, 「수원」, 「해남군」 같은 지역 이름 — 그 지역인지 보는 셈과 가운데 자리(찾을 때 기준). 지역 이름이 아니면 빈 목록
    func ireumChatgi(_ w: String) -> [(la: Double, lo: Double, matna: (Double, Double) -> Bool)] {
        guard w.count >= 2 else { return [] }
        func gaun(_ l: [Gu]) -> (Double, Double) {
            let y = l.map { Double($0.y0 + $0.y1) / 2 }.reduce(0, +) / Double(l.count), x = l.map { Double($0.x0 + $0.x1) / 2 }.reduce(0, +) / Double(l.count)
            return (y / 1e5, x / 1e5)
        }
        var r: [(la: Double, lo: Double, matna: (Double, Double) -> Bool)] = []
        let sd = JiyeokEngine.byeolching[w] ?? JiyeokEngine.byeolching[w.hasSuffix("시") ? String(w.dropLast()) : w] ?? w
        let a = deul.filter { $0.sido == sd }
        if !a.isEmpty { let c = gaun(a); r.append((c.0, c.1, { la, lo in self.chatgi(la, lo)?.sido == sd })) }
        // 시·군 — 「수원」「수원시」(구는 시·도와 함께 말씀하실 때만이라 뺌). 강원 고성과 경남 고성처럼 같은 이름이 둘이면 둘 다
        for s in Set(deul.filter { g in let n = g.ireum.components(separatedBy: " ")[0]; return (n.hasSuffix("시") || n.hasSuffix("군")) && (n == w || String(n.dropLast()) == w) }.map { $0.sido }) {
            let b = deul.filter { g in let n = g.ireum.components(separatedBy: " ")[0]; return g.sido == s && (n == w || ((n.hasSuffix("시") || n.hasSuffix("군")) && String(n.dropLast()) == w)) }
            let c = gaun(b)
            r.append((c.0, c.1, { la, lo in guard let g = self.chatgi(la, lo), g.sido == s, let n = g.sigungu.first else { return false }; return n == w || String(n.dropLast()) == w }))
        }
        return r
    }

    /// (시·도, [시·군, 구]) — 다리 위나 바닷가처럼 경계 밖이면 5킬로미터 안의 가장 가까운 곳. 우리나라 밖이면 nil
    func chatgi(_ la: Double, _ lo: Double) -> (sido: String, sigungu: [String])? {
        jamulsoe.lock(); defer { jamulsoe.unlock() }
        if let m = majimak, m.0 == la, m.1 == lo { return m.2.map { (sido: $0.0, sigungu: $0.1) } }
        let px = Int32((lo * 1e5).rounded()), py = Int32((la * 1e5).rounded())
        var dap: Gu?
        for g in deul where px >= g.x0 && px <= g.x1 && py >= g.y0 && py <= g.y1 {
            var an = false
            for r in g.goli {
                var j = r.x.count - 1
                for k in 0..<r.x.count {
                    if (r.y[k] > py) != (r.y[j] > py),
                       Double(px) < Double(r.x[j] - r.x[k]) * Double(py - r.y[k]) / Double(r.y[j] - r.y[k]) + Double(r.x[k]) { an.toggle() }
                    j = k
                }
            }
            if an { dap = g; break }
        }
        if dap == nil {
            let cx = 1.1132 * cos(la * .pi / 180), cy = 1.1132
            var best = 5000.0
            for g in deul where px > g.x0 - 6000 && px < g.x1 + 6000 && py > g.y0 - 5000 && py < g.y1 + 5000 {
                for r in g.goli {
                    for k in 0..<r.x.count {
                        let d = hypot(Double(r.x[k] - px) * cx, Double(r.y[k] - py) * cy)
                        if d < best { best = d; dap = g }
                    }
                }
            }
        }
        let r = dap.map { ($0.sido, $0.ireum.isEmpty ? [String]() : $0.ireum.components(separatedBy: " ")) }
        majimak = (la, lo, r)
        return r.map { (sido: $0.0, sigungu: $0.1) }
    }
}
