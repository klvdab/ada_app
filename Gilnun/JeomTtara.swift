import Foundation

/// 점지도 따라가기 셈 1.0 (2.509.0, 261219 — 12-19 제기동 첫 점검 뒤 이사장님 승인 21시 23분 「그래」). 안드로이드 JeomTtara.kt 와 똑같이 고칠 것
///   위성을 쓰지 않음. 걸음 한 번마다 「지금 점지도의 어디쯤이실까」를 사백 가지로 함께 짐작하고,
///   몸이 돈 모양이 점지도의 꺾임·굽음과 맞는 짐작만 남김. 그러면서 그분의 보폭과 폰이 놓인 방향도 저절로 맞춰짐.
///   옛 셈은 방향이 여섯 걸음 어긋나면 걸음 셈을 멈추어, 꺾이는 곳을 지나면 영영 멈춰 있었음(12-19 한 폰은 784걸음 동안 128미터에 멈춤).
///   여기에는 셈만 둠 — 폰 없이도 시험할 수 있게(tools/ttara_sihum)
final class JeomTtara {
    static let SU = 400
    private static let SIG = 18.0           // 걷는 몸 방향의 흔들림(도)
    private static let MUGE = 0.07          // 한 걸음의 방향을 얼마나 믿는가(이어진 걸음은 서로 닮아 낮게)
    private static let DOLLIM = 0.0015      // 한 걸음마다 폰이 주머니·손에서 돌아갈 가망(폰이 놓인 자세는 그대로일 때)
    private static let DOLLIM_JASE = 0.15   // 폰이 놓인 자세(위아래)가 막 바뀌었을 때 — 몸이 아니라 폰이 움직인 것
    private static let DWIDOL = 0.95        // 방향이 거의 반대로 바뀌었을 때 몸이 돌아서신 것으로 볼 가망
    private static let DORA = 0.0003        // 한 걸음마다 걷는 분이 돌아서실 가망
    private static let HEOT = 0.07          // 나아가지 않는 헛걸음

    static func chai(_ a: Double, _ b: Double) -> Double {
        var d = (a - b + 540).truncatingRemainder(dividingBy: 360)
        if d < 0 { d += 360 }
        return d - 180
    }

    /// 점(길 위 거리, 동쪽, 북쪽 — 미터)을 1미터 간격의 고른 방향으로(앞뒤 4미터를 고름)
    static func bangPyo(nu: [Double], x: [Double], y: [Double]) -> [Double] {
        guard let last = nu.last, nu.count >= 2 else { return [] }
        func jari(_ s0: Double) -> (Double, Double) {
            let s = min(max(s0, 0), last)
            var lo = 0, hi = nu.count - 1
            while hi - lo > 1 { let m = (lo + hi) / 2; if nu[m] <= s { lo = m } else { hi = m } }
            let f = nu[hi] > nu[lo] ? (s - nu[lo]) / (nu[hi] - nu[lo]) : 0
            return (x[lo] + (x[hi] - x[lo]) * f, y[lo] + (y[hi] - y[lo]) * f)
        }
        var out: [Double] = []
        var ap = 0.0
        for i in 0...Int(last) {
            let a = jari(Double(i) - 4), b = jari(Double(i) + 4)
            let dx = b.0 - a.0, dy = b.1 - a.1
            if dx * dx + dy * dy > 0.25 { ap = atan2(dx, dy) * 180 / Double.pi }   // 되돌아가는 자리에서는 앞 방향을 이어 씀
            out.append(ap)
        }
        return out
    }

    private let d: [Double]
    private let kkeut: Double
    private var s: [Double], b: [Double], o: [Double], go: [Bool], dw: [Bool], w: [Double]
    private var x: UInt64

    private(set) var su = 0
    /// 지금 자리(미터)
    private(set) var jari: Double
    /// 자리의 폭 — 짐작 열에 여덟이 드는 너비(미터). 넓을수록 자신이 없음
    private(set) var pok = 0.0
    /// 걸으시는 동안 맞춰진 그분의 보폭(미터)
    private(set) var bopok: Double
    /// 돌아서서 출발 쪽으로 걷고 계신가
    private(set) var dwiro = false
    /// 도착하셨다고 볼 수 있는가
    private(set) var dochak = false
    /// 걷기 시작하셨는가(출발 자리 서성임이 끝났는가)
    private(set) var geonneun = false
    /// 몸 각도(자이로 누계)에서 빼면 점지도 방향이 되는 값
    private(set) var eogeut = 0.0

    private func u() -> Double {
        x ^= x << 13; x ^= x >> 7; x ^= x << 17
        return Double(x >> 11) * 1.1102230246251565e-16
    }
    private func g() -> Double { let a = u(), c = u(); return (-2 * log(a + 1e-300)).squareRoot() * cos(2 * Double.pi * c) }
    private func bangAt(_ v: Double, _ dwi: Bool) -> Double {
        let a = d[min(max(Int(v), 0), d.count - 1)]
        return dwi ? a + 180 : a
    }

    /// bang 점지도 길 위 1미터마다의 나아갈 방향(도, 비어 있으면 안 됨), jaenBopok 재신 보폭(미터, 재지 않으셨으면 nil), sijak 걷기를 시작하는 자리(길 위 거리, 미터)
    init(bang: [Double], jaenBopok: Double?, sijak: Double = 0, ssi: UInt64 = 88172645463325252) {
        let n = JeomTtara.SU
        d = bang
        kkeut = Double(bang.count - 1)
        s = Array(repeating: sijak, count: n); b = Array(repeating: 0, count: n); o = Array(repeating: 0, count: n)
        go = Array(repeating: false, count: n); dw = Array(repeating: false, count: n); w = Array(repeating: 1.0 / Double(n), count: n)
        x = ssi; jari = sijak; bopok = jaenBopok ?? 0.55
        for i in 0..<n {
            let m = sijak + (sijak > 0 ? 3 * g() : 0)
            s[i] = min(max(m, 0), kkeut)
            if let jb = jaenBopok { b[i] = jb * (1 + 0.06 * g()) } else { b[i] = 0.38 + 0.36 * u() }
        }
    }

    /// 한 걸음 — h 몸이 돈 각도의 누계(도, 오른쪽이 +), jase 폰이 놓인 자세가 막 바뀌었는가(주머니에서 넘어짐·손에 꺼내 듦)
    func georeum(_ h: Double, jase: Bool = false) {
        let n = JeomTtara.SU, sig2 = 2 * JeomTtara.SIG * JeomTtara.SIG
        su += 1
        let dol = jase ? JeomTtara.DOLLIM_JASE : JeomTtara.DOLLIM
        var hap = 0.0
        for i in 0..<n {
            var lk = 0.12
            if !go[i] && u() < 0.04 { go[i] = true; o[i] = h - bangAt(s[i], false) + 10 * g() }   // 출발 자리에서 서성이시는 걸음은 세지 않음
            if go[i] {
                if u() < JeomTtara.DORA { dw[i].toggle() }
                if u() > JeomTtara.HEOT { s[i] += (dw[i] ? -1 : 1) * b[i] * (1 + 0.08 * g()) }
                b[i] = min(max(b[i] * (1 + 0.003 * g()), 0.2), 1.1)
                s[i] = min(max(s[i], 0), kkeut)
                o[i] += 0.3 * g()
                let bg = bangAt(s[i], dw[i])
                var c = JeomTtara.chai(h, bg + o[i])
                if u() < dol {
                    if !jase && abs(c) > 140 && u() < JeomTtara.DWIDOL {   // 거의 반대로 바뀌었으면 폰보다 몸이 돌아서신 것으로 더 봄
                        dw[i].toggle(); c = JeomTtara.chai(h, bangAt(s[i], dw[i]) + o[i])
                    } else {
                        o[i] = h - bg + 14 * g(); c = JeomTtara.chai(h, bg + o[i])
                    }
                }
                lk = 0.93 * exp(-c * c / sig2) + 0.02
            }
            w[i] *= pow(lk, JeomTtara.MUGE)
            hap += w[i]
        }
        var je = 0.0
        for i in 0..<n { w[i] /= hap; je += w[i] * w[i] }
        if 1 / je < Double(n) * 0.5 || su % 5 == 0 { golla() }
        selda()
    }

    /// 만져서 아는 표시에 닿으셨을 때(「여기야」) — 모든 짐작을 그 자리로 모음. 보폭과 방향은 그대로 이어 씀
    func yeogi(_ v: Double) {
        for i in 0..<JeomTtara.SU {
            if !go[i] { go[i] = true; o[i] = eogeut }
            s[i] = min(max(v + 0.5 * g(), 0), kkeut)
            w[i] = 1.0 / Double(JeomTtara.SU)
        }
        selda()
    }

    private func golla() {
        let n = JeomTtara.SU
        var ns = s, nb = b, no = o, ng = go, nd = dw
        var t = u() / Double(n), cu = w[0], j = 0
        for i in 0..<n {
            while t > cu && j < n - 1 { j += 1; cu += w[j] }
            ns[i] = s[j]; nb[i] = b[j]; no[i] = o[j]; ng[i] = go[j]; nd[i] = dw[j]
            t += 1.0 / Double(n)
        }
        s = ns; b = nb; o = no; go = ng; dw = nd
        for i in 0..<n { w[i] = 1.0 / Double(n) }
    }

    private func selda() {
        let n = JeomTtara.SU
        let c = (0..<n).sorted { s[$0] < s[$1] }
        var cu = 0.0, q1 = -1.0, q25 = -1.0, q5 = -1.0, q9 = -1.0, bh = 0.0, dh = 0.0, gh = 0.0
        for i in c {
            cu += w[i]; bh += w[i] * b[i]
            if dw[i] { dh += w[i] }
            if go[i] { gh += w[i] }
            if q1 < 0 && cu >= 0.1 { q1 = s[i] }
            if q25 < 0 && cu >= 0.25 { q25 = s[i] }
            if q5 < 0 && cu >= 0.5 { q5 = s[i] }
            if q9 < 0 && cu >= 0.9 { q9 = s[i] }
        }
        jari = q5; pok = q9 - q1; bopok = bh
        geonneun = gh > 0.8
        if dh > 0.8 { dwiro = true } else if dh < 0.2 { dwiro = false }
        dochak = gh > 0.9 && !dwiro && q25 >= kkeut - 8
        var sx = 0.0, sy = 0.0
        for i in 0..<n where go[i] && abs(s[i] - q5) < 10 { sx += w[i] * sin(o[i] * Double.pi / 180); sy += w[i] * cos(o[i] * Double.pi / 180) }
        if sx != 0 || sy != 0 { eogeut = atan2(sx, sy) * 180 / Double.pi }
    }
}
