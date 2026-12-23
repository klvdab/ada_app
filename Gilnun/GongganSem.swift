// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 공간 설명 첫 단계의 셈 — 한 바퀴 도시는 동안 본 물건을 시계 방향마다 모음
//   (방향, 보인 이름들)을 받아 「12시 방향에 책상, 모니터. 3시 방향에 책장.」을 만듦. 안드로이드 GongganSem.kt 와 같은 셈, 흉내 시험 tools/gonggan_sihum
import Foundation

struct GongganSem {
    private var pyo: [String: [Double]] = [:]
    private var bon = [Double](repeating: 0, count: 12)   // 시계 칸마다 본 장면 수(0이 12시)

    /// gak — 처음 보신 쪽이 0도, 3시 쪽이 +
    mutating func neoki(_ gak: Double, _ ireum: [String]) {
        let k = ((Int((gak / 30).rounded()) % 12) + 12) % 12
        bon[k] += 1
        for n in Set(ireum) { pyo[n, default: [Double](repeating: 0, count: 12)][k] += 1 }
    }

    private static func sam(_ v: [Double], _ k: Int) -> Double { v[k] + v[(k + 1) % 12] + v[(k + 11) % 12] }

    /// 물건마다 가장 또렷한 방향(멀리 떨어진 곳에 또 있으면 두 곳까지)
    func banghyang() -> [[(String, Double)]] {
        var out = [[(String, Double)]](repeating: [], count: 12)
        for n in pyo.keys.sorted() {
            let v = pyo[n]!
            var nam: [(Int, Double)] = []
            for k in 0..<12 {
                let m = GongganSem.sam(v, k), b = GongganSem.sam(bon, k)
                // 이웃 칸까지 세 번 넘게, 그 방향을 본 장면의 넷에 하나 넘게 보인 것만
                if v[k] > 0, m >= 3, b > 0, m / b >= 0.25 { nam.append((k, v[k] + 0.4 * (m - v[k]))) }
            }
            nam.sort { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 < $1.0 }
            guard let a = nam.first else { continue }
            out[a.0].append((n, a.1))
            if let b = nam.first(where: { let d = abs($0.0 - a.0); return min(d, 12 - d) >= 3 && $0.1 >= a.1 * 0.5 }) { out[b.0].append((n, b.1)) }
        }
        return out
    }

    /// goreugi — 한 방향의 이름들에서 넓은 말(가구, 전자 제품)을 덜어 냄
    func mal(_ goreugi: ([String]) -> [String]) -> String {
        var jogak: [String] = []
        for (k, l) in banghyang().enumerated() {
            let n = goreugi(l.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 < $1.0 }.map { $0.0 }).prefix(4)
            if !n.isEmpty { jogak.append("\(k == 0 ? 12 : k)시 방향에 " + n.joined(separator: ", ")) }
        }
        let motBon = [0, 3, 6, 9].filter { GongganSem.sam(bon, $0) == 0 }.map { "\($0 == 0 ? 12 : $0)시" }
        if jogak.isEmpty { return "" }
        return jogak.joined(separator: ". ") + "." + (motBon.isEmpty ? "" : " " + motBon.joined(separator: ", ") + " 방향은 보지 못했습니다.")
    }
}
