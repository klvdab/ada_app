import Foundation

/// 버스 정류장 점 1.0 (2.516.19, 할일장 대클 114번, 이사장님 2027-01-01 0시 41분 「빨래줄 늘이듯 이어서 쭉 늘이는게 아니야 … 정류장이면 정류장으로, 서는 역이면 서는 역으로 … 단절 시켜 포인트가 되게」)
///   타신 버스가 서는 정류장을 하나하나 따로 선 점으로 두고, 지금 자리에서 다음 점이 어느 것인지 그때그때 새로 찾음. 정거장 수를 세어 나가지 않음.
///   그래서 하나를 놓쳐도 다음 자리에서 저절로 맞고, 도중에 타셔도 그 점부터 이어짐. 남은 정거장도 지금 찾은 점에서 다시 셈.
///   안드로이드 BeoseuJeom.kt 와 똑같이 고칠 것
final class BeoseuJeom {
    struct Jeom { let nm: String; let no: String; let lat: Double; let lon: Double }
    /// l 몇째 줄(오가는 방향), k 다음 정류장 차례, m 거기까지 미터
    struct Got { let l: Int; let k: Int; let m: Double }

    let jul: [[Jeom]]
    private(set) var got: Got?
    init(_ jul: [[Jeom]]) { self.jul = jul }

    private func chai(_ a: Double, _ b: Double) -> Double { let d = abs(a - b).truncatingRemainder(dividingBy: 360); return d > 180 ? 360 - d : d }

    /// 지금 자리(head 가는 쪽, 모르면 -1. v 초속 미터)에서 다음 정류장을 찾음 — 못 찾으면 nil
    func chatgi(_ la: Double, _ lo: Double, head: Double, v: Double) -> Got? {
        let ap = got
        var best: Got?
        var bestC = 1e9
        let kx = 111320 * cos(la * .pi / 180), ky = 111320.0
        for (li, l) in jul.enumerated() where l.count > 1 {
            for k in 1..<l.count {
                let ax = (l[k - 1].lon - lo) * kx, ay = (l[k - 1].lat - la) * ky
                let bx = (l[k].lon - lo) * kx, by = (l[k].lat - la) * ky
                let dx = bx - ax, dy = by - ay
                let g = dx * dx + dy * dy
                let t = g < 1 ? 1.0 : min(1, max(0, -(ax * dx + ay * dy) / g))
                let e = hypot(ax + dx * t, ay + dy * t)          // 두 정류장 사이 줄에서 떨어진 거리 — 길이 굽어 있어 넉넉히 봄
                if e > 450 { continue }
                var c = e
                if head >= 0, v >= 2, g >= 400 {                 // 맞은편 정류장(오는 쪽 버스)을 가림
                    let s = chai((atan2(dx, dy) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360), head)
                    if s > 100 { c += 400 } else if s > 60 { c += 60 }
                }
                if let ap = ap {
                    if ap.l != li { c += 150 } else {
                        switch k - ap.k { case 0: break; case 1, 2: c += 10; case 3...8: c += 30; case -1: c += 80; default: c += 150 }
                    }
                }
                if c < bestC { bestC = c; best = Got(l: li, k: k, m: hypot(bx, by)) }
            }
        }
        guard let b = best, bestC <= 600 else { return nil }
        got = b
        return b
    }

    /// 내리실 곳까지 남은 정거장 — 0이면 다음 정류장이 내리실 곳. 지났거나 이 버스에 없으면 nil
    func nam(_ g: Got, _ no: String, _ la: Double, _ lo: Double) -> Int? {
        let l = jul[g.l]
        if !no.isEmpty, let k = (g.k..<l.count).first(where: { l[$0].no == no }) { return k - g.k }
        let kx = 111320 * cos(la * .pi / 180)
        if let k = (g.k..<l.count).first(where: { hypot((l[$0].lon - lo) * kx, (l[$0].lat - la) * 111320) <= 60 }) { return k - g.k }
        return nil
    }
}
