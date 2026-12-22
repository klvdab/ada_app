// 점지도 바로잡기 1.0 (2.515.0, 261222 — 이사장님 14시 13분 「그냥 하지 않는건 그야말로 못된짓」, 14시 20분 소리 구분, 승인). 안드로이드 JeomBarojapgi.kt 와 똑같이 고칠 것
//   2.509.0에서 틀린 경고가 쏟아져 「벗어났습니다」를 아예 막았던 것을 되돌려, 걷던 방향을 기준으로 되돌아올 길을 짧게 알려 드림.
//   ① 폰이 뒤집히거나 흔들린 것을 방향이 바뀐 것으로 보지 않음 — 걷던 방향을 기준으로. 길이 앞으로 뻗어 있으면 「곧게 걸으십시오」
//   ② 몸이 조금씩 비켜 나가면 소리(9시 쪽 띵띵, 3시 쪽 땡땡)로, 두 걸음쯤이면 「9시 방향으로 두 걸음 옮기십시오. 몸은 돌리지 마십시오.」
//   ③ 꺾는 곳을 지나치셨으면 돌아올 걸음과 방향을, 꺾지 않을 곳에서 몸을 돌리셨으면 돌아올 방향을
//   ④ 자리를 확신하지 못하면 5초마다 되풀이하지 않고 한 번 — 다시 맞으면 한 번
//   흉내 걷기 시험: tools/barojapgi_sihum (안드로이드 셈으로 돌림)
import Foundation

final class JeomBarojapgi {
    static let YEOP_MAL = 1.2      // 옆으로 이만큼(미터, 두 걸음쯤) 비켜나면 말로 알림
    static let YEOP_SORI = 0.6     // 이만큼(한 걸음쯤) 비켜나면 소리를 바꿈
    static let GIJUN_SU = 24       // 걷던 방향 기준을 잡는 걸음 수
    static let DOLAM_GAK = 50.0    // 걷던 방향에서 이만큼 넘게 돌면 몸을 돌리신 것으로 봄

    static func chai(_ a: Double, _ b: Double) -> Double { var d = (a - b + 540).truncatingRemainder(dividingBy: 360); if d < 0 { d += 360 }; return d - 180 }
    /// 몸 기준 각도(오른쪽 +)를 시계 방향 말로
    static func sigye(_ rel: Double) -> String { var h = Int((rel / 30.0).rounded()) % 12; if h <= 0 { h += 12 }; return "\(h)시" }
    static func georeumMal(_ n: Int) -> String { switch n { case 1: return "한 걸음"; case 2: return "두 걸음"; case 3: return "세 걸음"; case 4: return "네 걸음"; case 5: return "다섯 걸음"; default: return "\(n)걸음" } }

    private let bang: [Double]
    /// 점지도의 꺾임 — (자리 미터, 꺾는 각도 오른쪽 +)
    let kkeokDeul: [(Double, Double)]

    init(bang: [Double]) {
        self.bang = bang
        var r: [(Double, Double)] = []
        var i = 4
        while i < bang.count - 4 {
            let g = JeomBarojapgi.chai(bang[i + 4], bang[i - 4])
            if abs(g) >= 45 {
                var best = i; var bg = abs(g)
                for j in i..<min(bang.count - 4, i + 6) { let gj = abs(JeomBarojapgi.chai(bang[j + 4], bang[j - 4])); if gj > bg { bg = gj; best = j } }
                r.append((Double(best), JeomBarojapgi.chai(bang[min(bang.count - 1, best + 4)], bang[max(0, best - 4)])))
                i = best + 9
            } else { i += 1 }
        }
        kkeokDeul = r
    }

    private func bangAt(_ s: Double, _ dwi: Bool) -> Double { let a = bang[max(0, min(bang.count - 1, Int(s)))]; return dwi ? a + 180 : a }

    private var gijun: Double?
    private var moeum: [Double] = []
    private var yeop = 0.0                 // 옆으로 비켜난 거리(미터, 오른쪽 +)
    private var dev4: [Double] = []
    private var yeopMalT = 0.0, jaseMalT = 0.0, dolamMalT = 0.0, heurimMalT = 0.0
    private var dolamDwiSu = 0
    private var heurimMal = false
    private var kkeokSu = -1, kkeokI = -1, jinaMalHam = -1
    private var kkeokDolam = false
    private var kkeokNamun0 = 0.0
    /// 이때까지 「돌아서셨습니다」를 하지 않음(지나친 꺾는 곳으로 돌아가시는 동안) — 밀리초
    private(set) var dwiroSwimKkaji = 0.0
    /// 3초마다 내는 소리의 갈래 — 0 바르게(고른 비프), -1 9시 쪽으로 비켜남(띵띵), 1 3시 쪽으로 비켜남(땡땡)
    private(set) var jjok = 0

    /// 「여기야」나 셈을 새로 세웠을 때
    func saero() { gijun = nil; moeum = []; yeop = 0; dev4 = []; kkeokSu = -1; kkeokI = -1 }

    private func kkeokGakkai(_ s: Double, _ ap: Double, _ dwi: Double) -> (Double, Double)? { kkeokDeul.first { $0.0 >= s - dwi && $0.0 <= s + ap } }

    /// 한 걸음 — h 몸 각도 누계(도), jase 폰 자세가 막 바뀌었는가, now 밀리초. 말씀드릴 것이 있으면 그 말
    func georeum(_ h: Double, jase: Bool, jari: Double, pok: Double, dwiro: Bool, bopok: Double, geonneun: Bool, now: Double) -> String? {
        let C = JeomBarojapgi.self
        jjok = 0
        if !geonneun { if jase { gijun = nil; moeum = [] }; return nil }
        let gilBang = bangAt(jari, dwiro)

        // ③ 꺾는 곳 둘레 — 옆 셈을 쉬고, 지나쳤는지 봄
        if !dwiro, let kg = kkeokGakkai(jari, max(8, pok), 6) {
            if kkeokI != Int(kg.0) { kkeokI = Int(kg.0); kkeokSu = 0; kkeokDolam = false } else { kkeokSu += 1 }
            if let g0 = gijun {
                let jeonBang = bangAt(kg.0 - 5, false)
                if abs(C.chai(h - g0, jeonBang)) >= 35 { kkeokDolam = true }
                let gan = Double(kkeokSu) * bopok
                if !kkeokDolam && jinaMalHam != kkeokI && gan > kkeokNamun0 + 8 {
                    jinaMalHam = kkeokI
                    let dwiSu = max(1, Int(((gan - kkeokNamun0) / bopok).rounded()))
                    let rel = C.chai(bangAt(kg.0 + 5, false), jeonBang + 180)   // 돌아서서 오신 몸 기준으로 꺾는 쪽
                    dwiroSwimKkaji = now + 60_000
                    return "꺾는 곳을 지나치셨습니다. 6시 방향으로 돌아 \(C.georeumMal(dwiSu)) 오신 뒤 \(C.sigye(rel)) 방향입니다."
                }
                if kkeokSu == 0 { kkeokNamun0 = max(0, kg.0 - jari - pok / 2) }
            }
            yeop = 0; dev4 = []
            return nil
        }
        if kkeokSu >= 0 { gijun = nil; moeum = [] }
        kkeokSu = -1

        // ④ 자리를 확신하지 못할 때 — 한 번만, 다시 맞으면 한 번
        if pok > 15 && !heurimMal && now - heurimMalT > 30_000 {
            heurimMal = true; heurimMalT = now
            return "자리를 다시 맞추고 있습니다. 천천히 곧게 걸어 주십시오."
        }
        if heurimMal && pok < 6 { heurimMal = false; saero(); return "다시 점지도 위입니다. 이어서 안내합니다." }
        if abs(C.chai(bangAt(jari - pok, dwiro), gilBang)) > 15 || abs(C.chai(bangAt(jari + pok, dwiro), gilBang)) > 15 { return nil }

        // 기준 잡기 — 곧은 길에서 스물네 걸음
        guard let g0 = gijun else {
            moeum.append(C.chai(h, gilBang))
            if moeum.count >= C.GIJUN_SU {
                var sx = 0.0, sy = 0.0
                for a in moeum { sx += sin(a * .pi / 180); sy += cos(a * .pi / 180) }
                gijun = atan2(sx, sy) * 180 / .pi; moeum = []; yeop = 0; dev4 = []
            }
            return nil
        }
        // ① 폰이 뒤집히거나 꺼내 드셨을 때
        if jase {
            gijun = nil; moeum = []; dev4 = []
            if now - jaseMalT > 20_000 { jaseMalT = now; return "폰이 움직였습니다. 길은 그대로 앞입니다. 하던 대로 곧게 걸으십시오." }
            return nil
        }
        let dev = C.chai(h - g0, gilBang)
        dev4.append(dev); if dev4.count > 12 { dev4.removeFirst() }
        let sam = Array(dev4.suffix(3))
        if sam.count == 3 && sam.allSatisfy({ abs($0) > C.DOLAM_GAK }) && sam.allSatisfy({ ($0 > 0) == (dev > 0) }) {
            if dolamDwiSu < 0 || now - dolamMalT > 15_000 {
                dolamMalT = now; dolamDwiSu = 0
                return "여기서는 꺾지 않습니다. 몸을 돌리셨으면 \(C.sigye(-dev)) 방향으로 돌아오십시오. 아니면 그대로 곧게 걸으십시오."
            }
            dolamDwiSu += 1
            if dolamDwiSu >= 6 { gijun = nil; moeum = []; dev4 = []; dolamDwiSu = -1 }
            return nil
        }
        // ② 조금씩 비켜 나감
        yeop *= 0.97
        if abs(dev) < C.DOLAM_GAK { yeop += bopok * sin(dev * .pi / 180) }
        if abs(dev) < 20 { gijun = g0 + 0.02 * dev }
        let pyeong = dev4.reduce(0, +) / Double(dev4.count)
        if abs(yeop) >= C.YEOP_SORI && dev4.count >= 10 && abs(pyeong) >= 5 && (pyeong > 0) == (yeop > 0) { jjok = yeop > 0 ? 1 : -1 }
        if abs(yeop) >= C.YEOP_MAL && dev4.count >= 12 && abs(pyeong) >= 6 && (pyeong > 0) == (yeop > 0) && now - yeopMalT > 12_000 {
            yeopMalT = now
            let n = max(1, min(4, Int((abs(yeop) / bopok).rounded())))
            let jjokMal = yeop > 0 ? "9시" : "3시"
            yeop = 0; jjok = 0
            let deo = abs(pyeong) >= 8 ? " 그다음 \(pyeong > 0 ? "11시" : "1시") 쪽으로 조금 틀어 걸으십시오." : ""
            return "\(jjokMal) 방향으로 \(C.georeumMal(n)) 옮기십시오. 몸은 돌리지 마십시오.\(deo)"
        }
        return nil
    }
}
