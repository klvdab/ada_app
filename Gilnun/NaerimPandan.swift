// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 차·버스에서 내려 걷고 계신가
//   막힌 차 안에서 폰이 흔들린 것과 가르려고 네 가지가 모두 맞아야 함(1분 동안):
//   걸음이 50걸음 넘게 늘고, 자리가 실제로 25~150미터 옮겨 가고, 빠르기가 줄곧 초속 2.5미터 아래이고, 움직임 감지기가 걷기로 15초 넘게 봄
import Foundation

struct NaerimPandan {
    private var jul: [(t: Double, la: Double, lo: Double, g: Int)] = []

    mutating func biugi() { jul.removeAll() }

    mutating func neoki(_ t: Double, _ la: Double, _ lo: Double, _ sokdo: Double, _ georeum: Int, _ geotgi: Bool) -> Bool {
        if sokdo >= 2.5 { jul.removeAll(); return false }
        if let m = jul.last, t - m.t > 40 || georeum < m.g { jul.removeAll() }
        jul.append((t, la, lo, georeum))
        while jul.count > 1, t - jul[1].t >= 60 { jul.removeFirst() }
        guard geotgi, let a = jul.first, t - a.t >= 60, georeum - a.g >= 50 else { return false }
        let m = NaerimPandan.geori(a.la, a.lo, la, lo)
        guard m >= 25, m <= 150 * max(1, (t - a.t) / 60) else { return false }
        jul.removeAll()
        return true
    }

    static func geori(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
        let y = (c - a) * 111_195, x = (d - b) * 111_195 * cos((a + c) / 2 * .pi / 180)
        return (x * x + y * y).squareRoot()
    }
}
