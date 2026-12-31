// 역 맞추기 — 폰이 잡은 자리를 가는 길의 역 자리와 맞대어, 짐작으로 센 역을 앞으로든 뒤로든 바로잡음
// 2.516.7 (261226-I157, 이사장님 12-26 「실제 역 위치를 그때그때 확인하는 줄 알았더니」)
//   12-26 새벽 옥수→양재: 폰은 압구정·신사·고속터미널·교대를 제대로 잡고 있었는데 역 세기에 쓰지 않아,
//   흔들림만 40초마다 세다가 신사역에서 「양재역입니다. 내리십시오」라고 한 일
// 화면·소리와 떨어진 셈만 둠(tools/yeok_sihum 에서 그날 기록으로 시험)
import Foundation

struct YeokMatchum {
    /// 지나는 역들의 자리([위도, 경도]) — 모르는 역은 빈 배열
    var jari: [[Double]] = []
    /// 바로 앞 역에서 그 역까지 걸리는 초
    var cho: [Double] = []
    /// 위치·실시간·말씀으로 확인된 마지막 역(-1은 타는 역)과 그때
    private(set) var hwagI = -1
    private(set) var hwagTtae: Double = 0
    private var hubo: (k: Int, ttae: Double)?
    private var jari0: (la: Double, lo: Double, ttae: Double)?

    static let gakkaum = 300.0     // 이 안이면 그 역
    static let meolda = 600.0      // 다음 역이 이보다 멀면 짐작으로 넘기지 않음

    mutating func saero(jari: [[Double]], cho: [Double], i: Int, now: Double) {
        self.jari = jari; self.cho = cho
        hwagI = i; hwagTtae = now; hubo = nil; jari0 = nil
    }

    mutating func hwagin(_ i: Int, now: Double) { hwagI = i; hwagTtae = now; hubo = nil }

    static func geori(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
        let y = (c - a) * 111_195, x = (d - b) * 111_195 * cos((a + c) / 2 * .pi / 180)
        return (x * x + y * y).squareRoot()
    }

    private func meo(_ k: Int, _ la: Double, _ lo: Double) -> Double? {
        guard jari.indices.contains(k), jari[k].count >= 2 else { return nil }
        return YeokMatchum.geori(la, lo, jari[k][0], jari[k][1])
    }

    /// 새 자리 — 어느 역인지 확실하면 그 역 번호. i 는 지금 센 역, kkaji 는 갈아타는 역처럼 넘어서면 안 되는 역
    mutating func wichi(_ la: Double, _ lo: Double, ochae: Double, now: Double, i: Int, kkaji: Int) -> Int? {
        guard ochae >= 0, ochae <= 300, !jari.isEmpty else { return nil }
        jari0 = (la, lo, now)
        var k = -1, m = YeokMatchum.gakkaum
        for q in jari.indices { if let d = meo(q, la, lo), d <= m { m = d; k = q } }
        guard k >= 0, k >= hwagI, k <= kkaji else { return nil }
        // 열다섯째 과제 역 감지(이사장님 12-31 17시 18분 「지하철역 감지 못하는건 여전하더만」, 두 폰 같음) — 땅속 와이파이 자리는 오차가 150미터를 넘기 일쑤(12-31 잠원 157, 신사 234). 오차를 다 쳐도 그 역이 가장 가까울 때만 300미터까지 받음
        if ochae > 150, jari.indices.contains(where: { q in q != k && (meo(q, la, lo).map { $0 - ochae <= m + ochae } ?? false) }) { return nil }
        if hwagI >= 0 && k > hwagI {   // 걸릴 수 없는 빠르기로 건너뛴 자리는 받지 않음
            let choso = (hwagI + 1 ... k).reduce(0.0) { $0 + (cho.indices.contains($1) ? cho[$1] : 100) } * 0.45
            if now - hwagTtae < choso { return nil }
        }
        if k == i { hubo = nil; return k }
        // 센 것과 다르면 3초 넘게 사이를 둔 두 자리가 같은 역이어야 함
        if let h = hubo, h.k == k, now - h.ttae >= 3, now - h.ttae <= 90 { hubo = nil; return k }
        if hubo == nil || hubo!.k != k || now - hubo!.ttae > 90 { hubo = (k, now) }
        return nil
    }

    /// 짐작(흔들림·시간)으로 다음 역 n 에 넘겨도 되는가 — jinan: 지난 역 뒤로 지난 초
    func neomgyeodo(_ n: Int, jinan: Double, gibon: Double, now: Double) -> Bool {
        let c = cho.indices.contains(n) && cho[n] > 0 ? cho[n] : gibon
        // 2.516.9 (할일장 대클 7번) 첫 역이 먼 구간(160초 넘게, 한강 다리 등)이면 첫 역도 0.75 — 26일 옥수→압구정을 1분 20초 일찍 짐작한 일
        if jinan < c * (n == 0 ? (c >= 160 ? 0.75 : 0.5) : 0.75) { return false }
        if let j = jari0, now - j.ttae <= 30, let d = meo(n, j.la, j.lo), d > YeokMatchum.meolda, jinan < c * 1.8 { return false }
        return true
    }

    /// 내리거나 갈아타실 다음 역 n 에 곧 닿는가 — 지난 역을 확인한 뒤 역 사이 걸리는 시간의 3분의 2쯤
    func gotDoch(_ n: Int, jinan: Double, gibon: Double) -> Bool { jinan >= (cho.indices.contains(n) && cho[n] > 0 ? cho[n] : gibon) * 0.65 }

    /// 시간만으로 넘길 때 — 흔들림도 자리도 없을 때
    func siganNeom(_ n: Int, jinan: Double, gibon: Double, now: Double) -> Bool {
        let c = cho.indices.contains(n) && cho[n] > 0 ? cho[n] : gibon
        return jinan > c * 1.35 && neomgyeodo(n, jinan: jinan, gibon: gibon, now: now)
    }

    /// 「잠원 교대역이야 교대」처럼 여러 말이 섞였을 때 — 길 위의 역 가운데 맨 뒤에 말씀하신 역
    static func malSok(_ mal: String, _ yeok: [String]) -> Int? {
        let z = mal.replacingOccurrences(of: " ", with: "")
        if let k = yeok.firstIndex(of: z) { return k }
        guard z.contains("역") else { return nil }
        var best: (Int, Int, Int)?   // 번호, 끝난 자리, 길이
        for (k, y) in yeok.enumerated() where y.count >= 2 {
            guard let r = z.range(of: y, options: .backwards) else { continue }
            let e = z.distance(from: z.startIndex, to: r.upperBound)
            if best == nil || e > best!.1 || (e == best!.1 && y.count > best!.2) { best = (k, e, y.count) }
        }
        return best?.0
    }
}
