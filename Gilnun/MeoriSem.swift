// 고개와 몸 돌림을 재는 셈 — 길눈 2.516.5 (261226, 대클, 이사장님 12-26 17시 12분·31분)
// 안경의 가속도와 회전만 씀. 축은 메타 견본 앱이 쓰고 잰 것 — X 하늘 쪽, Y 3시 쪽, Z 앞쪽
// 2.516.6 숙이는 기준 20도 → 13도(12-26 저녁 시험에서 숙이심이 한 번도 잡히지 않음)
// 2.515.0 에서는 켠 뒤 처음 3초의 고개를 끝까지 「평소」로 삼고 0.7초만 넘어도 바꿔, 12-26 하루 205번(절반은 4.6초 안에) 오락가락함
//   → 평소 고개는 지난 1분의 가운데 값으로 늘 새로 잡고, 1초 넘게 이어질 때만 바꾸며, 한 번 바꾸면 2초는 그대로 둠
import Foundation

final class MeoriSem: @unchecked Sendable {
    static let deulGak = 14.0, sugimGak = -13.0, doraGak = 7.0, doraSugim = -7.0
    private let jamgeum = NSLock()
    private var gak: Double?            // 부드럽게 한 고개 각도(위 +, 도)
    private var gijun: Double?          // 평소 고개 각도
    private var cheoeum: [Double] = []
    private var moa: [Double] = []      // 0.5초에 하나씩 1분
    private var moaT = 0.0
    private var siseon = 0              // 1 드심, 0 평소, -1 숙이심
    private var hubo = 0, huboT = 0.0   // 옮겨 가려는 쪽과 그때
    private var bakkunT = -99.0
    private var beomA = 0.0, beomB = 0.0   // 지난 30초 동안 평소에서 가장 숙이고 가장 든 각도(기준을 맞추려고 기록)
    private var dol = 0.0, dolItda = false, apT = 0.0

    func biugi() {
        jamgeum.lock(); defer { jamgeum.unlock() }
        gak = nil; gijun = nil; cheoeum = []; moa = []; moaT = 0; siseon = 0; hubo = 0; huboT = 0; bakkunT = -99; dol = 0; dolItda = false; apT = 0
    }
    /// 지난번에 읽은 뒤 가장 숙인 각도와 가장 든 각도
    func beomIlgi() -> (Int, Int) { jamgeum.lock(); defer { jamgeum.unlock() }; let r = (Int(beomA), Int(beomB)); beomA = 0; beomB = 0; return r }
    func dolSijak() { jamgeum.lock(); dol = 0; jamgeum.unlock() }
    /// dolSijak 뒤로 돈 각도(3시 쪽 +). 안경이 회전을 보내지 않으면 nil
    var dolGak: Double? { jamgeum.lock(); defer { jamgeum.unlock() }; return dolItda ? dol : nil }

    /// 고개를 드셨거나(1) 숙이셨거나(-1) 평소로 돌아오셨으면(0) 바뀐 그때 한 번만
    func neoki(_ a: (Double, Double, Double), _ g: (Double, Double, Double)?, _ t: Double) -> Int? {
        jamgeum.lock(); defer { jamgeum.unlock() }
        let k = (a.0 * a.0 + a.1 * a.1 + a.2 * a.2).squareRoot()
        guard k > 0.01 else { return nil }
        let dt = apT > 0 ? min(0.5, max(0, t - apT)) : 0
        apT = t
        if let g = g {
            dolItda = true
            dol -= (g.0 * a.0 + g.1 * a.1 + g.2 * a.2) / k * dt * 180 / .pi   // 하늘 쪽 축으로 돈 만큼, 3시 쪽이 +
        }
        let p = asin(min(1, max(-1, a.2 / k))) * 180 / .pi
        let m = gak.map { $0 + (p - $0) * 0.25 } ?? p
        gak = m
        guard var gj = gijun else {
            cheoeum.append(m)
            if cheoeum.count >= 30 { gijun = cheoeum.sorted()[cheoeum.count / 2] }
            return nil
        }
        if t - moaT >= 0.5 {
            moaT = t
            moa.append(m)
            if moa.count > 120 { moa.removeFirst() }
            if moa.count >= 20 { let c = moa.sorted()[moa.count / 2]; gj += max(-0.5, min(0.5, c - gj)); gijun = gj }
        }
        let cha = m - gj
        beomA = min(beomA, cha); beomB = max(beomB, cha)
        let gal: Int
        switch siseon {
        case 1: gal = cha < MeoriSem.sugimGak ? -1 : (cha < MeoriSem.doraGak ? 0 : 1)
        case -1: gal = cha > MeoriSem.deulGak ? 1 : (cha > MeoriSem.doraSugim ? 0 : -1)
        default: gal = cha > MeoriSem.deulGak ? 1 : (cha < MeoriSem.sugimGak ? -1 : 0)
        }
        guard gal != siseon else { hubo = siseon; return nil }
        if gal != hubo { hubo = gal; huboT = t; return nil }
        guard t - huboT >= 1.0, t - bakkunT >= 2.0 else { return nil }
        siseon = gal; bakkunT = t
        return gal
    }
}
