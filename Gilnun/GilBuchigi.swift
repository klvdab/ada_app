import Foundation

/// 2.503.0 (261207, 이사장님 승인 「1」) 걷는 길 위에 위치를 붙이기 — 위성 안내로 걷는 동안만.
///   12-07 서울시의회 기록으로 다시 돌려 보니, 서 계신 3분 동안 위성 자리가 제자리에서 58.9미터 떠돌았는데 걷는 길에 붙이면 0미터.
///   서울 도보 네트워크(서울 열린데이터광장, 나스 hoengdan.php a=dobo)를 칸(0.01도)마다 받아 두고,
///   위성 자리 둘레의 걷는 길 선 가운데 ① 가까움 ② 앞 자리에서 이어짐 ③ 걸어가는 방향과 길 방향을 견주어 가장 그럴듯한 길 위 점을 씀.
///   안전장치: 걷는 길이 없거나(서울 밖·건물 입구 쪽) 위성 자리와 20미터 넘게 벌어지면 붙이지 않고 위성 자리 그대로,
///   두 번 잇달아 벌어지면 풀어 두었다가 10미터 안에 길이 다시 잡혀야 붙임. 점지도 따라 걷기·짐작 자리·알려 주신 자리에는 쓰지 않음.
final class GilBuchigi {
    static let shared = GilBuchigi()

    private var kanDeul: [String: [[(Double, Double)]]] = [:]
    private var batneun: Set<String> = []
    private var eopneun: [String: Date] = [:]
    private var majimak: (Double, Double)?
    private var majimakWon: (Double, Double)?
    private var beoreojim = 0
    private var pulrim = false
    private var bureunTtae = Date.distantPast
    private var naem: (Double, Double, Bool)?   // 마지막으로 내보낸 자리와 붙였는지

    static func kan(_ la: Double, _ lo: Double) -> String { "\(Int(floor(la * 100)))_\(Int(floor(lo * 100)))" }

    func chogihwa() { majimak = nil; majimakWon = nil; beoreojim = 0; pulrim = false; naem = nil }

    private func kanBatgi(_ k: String) {
        guard kanDeul[k] == nil, !batneun.contains(k) else { return }
        if let t = eopneun[k], Date().timeIntervalSince(t) < 86400 { return }
        batneun.insert(k)
        Task {
            let o = await Chatgi.json("hoengdan.php", ["a": "dobo", "kan": k])
            await MainActor.run {
                self.batneun.remove(k)
                guard let o = o, (o["ok"] as? Bool) == true else { return }
                let l = (o["l"] as? [[[Double]]]) ?? []
                if l.isEmpty { self.eopneun[k] = Date(); return }
                self.kanDeul[k] = l.map { $0.compactMap { $0.count >= 2 ? ($0[0], $0[1]) : nil } }.filter { $0.count >= 2 }
                if self.kanDeul.count > 40 { self.kanDeul.removeAll() }   // 너무 많이 쌓이면 비움(다시 받음)
            }
        }
    }

    /// 걷는 길 위 자리와 붙였는지. 붙이지 못하면 받은 자리 그대로
    func buchigi(_ w: Wichi) -> (Wichi, Bool) {
        if Date().timeIntervalSince(bureunTtae) > 30 { chogihwa() }   // 안내가 끊겼다 다시 시작하면 새로
        bureunTtae = Date()
        guard !w.jjimjak, !w.sonJari, !w.georeumChu else { chogihwa(); return (w, false) }
        // 서 계실 때 — 마지막으로 내보낸 자리가 오차 안이면 그 자리에 가만히(제자리 떠돎 없앰, 걷는 길 자료가 없어도)
        if !w.umjik && w.sokdo < 0.5, let n = naem, WichiEngine.geori(n.0, n.1, w.lat, w.lon) <= max(15, min(w.ochae, 25)) {
            majimakWon = (w.lat, w.lon)
            return (gochin(w, (n.0, n.1)), n.2)
        }
        let (o, b) = buchigiNae(w)
        naem = (o.lat, o.lon, b)
        return (o, b)
    }

    private func buchigiNae(_ w: Wichi) -> (Wichi, Bool) {
        var kanSet = Set<String>()
        for a in [-0.003, 0, 0.003] { for b in [-0.004, 0, 0.004] { kanSet.insert(GilBuchigi.kan(w.lat + a, w.lon + b)) } }
        var seon: [[(Double, Double)]] = []
        for k in kanSet { if let ls = kanDeul[k] { seon += ls } else { kanBatgi(k) } }
        let won = (w.lat, w.lon)
        defer { majimakWon = won }
        if seon.isEmpty { majimak = nil; return (w, false) }
        let kx = 111320 * cos(w.lat * .pi / 180), ky = 110540.0
        let r = max(20, min(40, w.ochae * 1.5))
        let sig = max(5, min(w.ochae, 15))
        let dr: Double? = majimakWon.map { WichiEngine.geori($0.0, $0.1, w.lat, w.lon) }
        var best: (Double, Double)?
        var bestJeom = Double.greatestFiniteMagnitude
        var bestD = 0.0
        for l in seon {
            for i in 0..<(l.count - 1) {
                let ax = (l[i].1 - w.lon) * kx, ay = (l[i].0 - w.lat) * ky
                let bx = (l[i + 1].1 - w.lon) * kx, by = (l[i + 1].0 - w.lat) * ky
                let dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy
                var t = l2 > 0 ? -(ax * dx + ay * dy) / l2 : 0
                t = max(0, min(1, t))
                let px = ax + t * dx, py = ay + t * dy
                let d = (px * px + py * py).squareRoot()
                if d > r { continue }
                var jeom = d * d / (2 * sig * sig)
                let q = (w.lat + py / ky, w.lon + px / kx)
                if let m = majimak, let dr = dr { jeom += abs(WichiEngine.geori(m.0, m.1, q.0, q.1) - dr) / 6 }
                if w.umjik && w.banghyang >= 0 && l2 > 1 {
                    let gb = (atan2(dx, dy) * 180 / .pi + 360).truncatingRemainder(dividingBy: 180)
                    var cha = abs((w.banghyang.truncatingRemainder(dividingBy: 180)) - gb)
                    cha = min(cha, 180 - cha)
                    if cha > 50 { jeom += 1.5 }
                }
                if jeom < bestJeom { bestJeom = jeom; best = q; bestD = d }
            }
        }
        guard let b = best else { majimak = nil; return (w, false) }
        if pulrim {
            if bestD <= 10 { pulrim = false; beoreojim = 0 } else { majimak = nil; return (w, false) }
        }
        if bestD > 20 {
            beoreojim += 1
            if beoreojim >= 2 { pulrim = true; Girok.shared.namgi("gil_buchigi_pulrim", ["d": Int(bestD)]) }
            majimak = nil
            return (w, false)
        }
        beoreojim = 0
        majimak = b
        return (gochin(w, b), true)
    }

    private func gochin(_ w: Wichi, _ q: (Double, Double)) -> Wichi {
        Wichi(lat: q.0, lon: q.1, ochae: w.ochae, banghyang: w.banghyang, sokdo: w.sokdo, ttae: w.ttae, georeumChu: w.georeumChu,
              jjimjak: w.jjimjak, jjimjakWon: w.jjimjakWon, sonJari: w.sonJari, jinhaeng: w.jinhaeng, umjik: w.umjik)
    }
}
