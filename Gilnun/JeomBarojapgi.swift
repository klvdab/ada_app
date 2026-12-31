// 점지도 바로잡기 1.0 (2.515.0, 261222 — 이사장님 14시 13분 「그냥 하지 않는건 그야말로 못된짓」, 14시 20분 소리 구분, 승인). 안드로이드 JeomBarojapgi.kt 와 똑같이 고칠 것
//   2.509.0에서 틀린 경고가 쏟아져 「벗어났습니다」를 아예 막았던 것을 되돌려, 걷던 방향을 기준으로 되돌아올 길을 짧게 알려 드림.
//   ① 폰이 뒤집히거나 흔들린 것을 방향이 바뀐 것으로 보지 않음 — 걷던 방향을 기준으로. 길이 앞으로 뻗어 있으면 「곧게 걸으십시오」
//   ② 몸이 조금씩 비켜 나가면 소리(9시 쪽 띵띵, 3시 쪽 땡땡)로, 두 걸음쯤이면 「9시 방향으로 두 걸음 옮기십시오. 몸은 돌리지 마십시오.」
//   ③ 꺾는 곳을 지나치셨으면 돌아올 걸음과 방향을, 꺾지 않을 곳에서 몸을 돌리셨으면 돌아올 방향을
//   ④ 자리를 확신하지 못하면 5초마다 되풀이하지 않고 한 번 — 다시 맞으면 한 번
//   흉내 걷기 시험: tools/barojapgi_sihum (안드로이드 셈으로 돌림)
import Foundation

/// 2.516.18 여섯째 과제 경고 말 짧게(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 점지도 경고 말 길이 — 0 짧게, 1 보통(처음값), 2 자세히
enum JeomMalGilyi {
    static var gap: Int {
        get { let v = UserDefaults.standard.object(forKey: "gn.jeomMalGilyi") as? Int ?? 1; return (0...2).contains(v) ? v : 1 }
        set { UserDefaults.standard.set((0...2).contains(newValue) ? newValue : 1, forKey: "gn.jeomMalGilyi") }
    }
    static let IREUM = ["짧게", "보통", "자세히"]
    static let MAL = ["점지도에서 벗어나실 때 9시 두 걸음처럼 옮기실 쪽과 걸음 수만 짧게 말합니다. 위험을 알리는 말은 줄이지 않습니다.", "점지도에서 벗어나실 때 처음에는 9시 방향 두 걸음, 10미터쯤 뒤부터는 9시 두 걸음이라고 말합니다. 위험을 알리는 말은 줄이지 않습니다.", "점지도에서 벗어나실 때 어떻게 옮기실지 풀어서 자세히 말합니다."]
    /// z 띄어쓰기를 뺀 말. 말 길이를 바꾸는 말이 아니면 nil. 「자세히 말해 줘」는 큰 눈도 쓰는 말이라 점지도를 걷는 중에만 받음
    static func mal(_ z: String, geotneun: Bool) -> Int? {
        func m(_ p: String) -> Bool { z.range(of: p, options: .regularExpression) != nil }
        if m("^(길눈아)?((점지도)?(말|경고|경고말|안내|안내말)(을|를|은|좀)?)?(좀|더)?(짧게|간단히|간단하게)(좀)?(해|해줘|말해|말해줘|안내해|안내해줘|하자)(요|주세요)?$") { return 0 }
        if m("^(길눈아)?(점지도)?(말|경고|경고말|안내|안내말)(을|를|은|좀)?(보통|보통으로)(해|해줘|말해|말해줘|안내해|안내해줘)?(요|주세요)?$") { return 1 }
        if geotneun && m("^(길눈아)?보통으로(말해|말해줘|해|해줘)$") { return 1 }
        if m("^(길눈아)?(점지도)?(말|경고|경고말|안내|안내말)(을|를|은|좀)?(더)?(자세히|길게)(해|해줘|말해|말해줘)?(요|주세요)?$") { return 2 }
        if geotneun && m("^(길눈아)?(말을|말)?(더|좀)?(자세히)(말해|말해줘|안내해줘)(요|주세요)?$") { return 2 }
        return nil
    }
}

final class JeomBarojapgi {
    static let YEOP_MAL = 1.5      // 옆으로 이만큼(미터, 두세 걸음쯤) 비켜나면 말로 알림. 2.516.18 일곱째 과제 1.2 → 1.5(이사장님 12-31 10시 27분 「점지도 1.5 진행」) — 바르게 걸어도 몸 흔들림이 쌓여 나던 헛경고를 줄임. 소리(YEOP_SORI)는 그대로 먼저 남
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

    /// 2.516.18 여섯째 과제 경고 말 짧게(이사장님 12-31 01시 30분 말씀, 01시 34분 「1」, 두 폰 같음) — 말을 듣는 사이에 이미 몇 걸음을 더 가시므로 옮기실 쪽과 걸음 수만.
    ///   0 짧게 「9시 두 걸음」, 1 보통(첫 말 뒤 10미터는 「9시 방향 두 걸음」, 그 뒤 「9시 두 걸음」), 2 자세히(풀어서). 위험을 알리는 말은 여기에 없음(줄이지 않음)
    var gilyi = 1
    private var georeun = 0.0          // 걷기 시작하신 뒤 걸은 거리(미터)
    private var cheotMal: Double?      // 첫 말을 한 자리
    private var majimak = ""
    private var majimakT = -1.0e15
    private var pureo: Bool { gilyi == 1 && georeun - (cheotMal ?? georeun) <= 10 }
    private func jjokMal(_ si: String) -> String { pureo ? si + " 방향" : si }
    private func jjokEuro(_ si: String) -> String { pureo ? si + " 방향으로" : si + "로" }
    /// 같은 말은 30초 안에 되풀이하지 않음(방향이나 걸음 수가 바뀌면 바로)
    private func naegi(_ t: String, _ now: Double) -> String? {
        if gilyi < 2 && t == majimak && now - majimakT < 30_000 { return nil }
        majimak = t; majimakT = now
        if cheotMal == nil { cheotMal = georeun }
        return t
    }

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
        georeun += bopok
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
                    if gilyi < 2 { return naegi((pureo ? "꺾는 곳을 지나쳤습니다. " : "") + "\(jjokMal("6시")) \(C.georeumMal(dwiSu)), 그다음 \(C.sigye(rel)).", now) }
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
            if gilyi < 2 { return "자리 확인 중입니다. 곧게 걸으십시오." }
            return "자리를 다시 맞추고 있습니다. 천천히 곧게 걸어 주십시오."
        }
        if heurimMal && pok < 6 { heurimMal = false; saero(); return gilyi < 2 ? "자리 맞습니다." : "다시 점지도 위입니다. 이어서 안내합니다." }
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
            if now - jaseMalT > 20_000 { jaseMalT = now; if gilyi < 2 { return "폰이 움직였습니다. 그대로 곧게." }; return "폰이 움직였습니다. 길은 그대로 앞입니다. 하던 대로 곧게 걸으십시오." }
            return nil
        }
        let dev = C.chai(h - g0, gilBang)
        dev4.append(dev); if dev4.count > 12 { dev4.removeFirst() }
        let sam = Array(dev4.suffix(3))
        if sam.count == 3 && sam.allSatisfy({ abs($0) > C.DOLAM_GAK }) && sam.allSatisfy({ ($0 > 0) == (dev > 0) }) {
            if dolamDwiSu < 0 || now - dolamMalT > 15_000 {
                dolamMalT = now; dolamDwiSu = 0
                if gilyi < 2 { return naegi("꺾는 곳이 아닙니다. 도셨으면 \(jjokEuro(C.sigye(-dev))).", now) }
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
            let jjokMal1 = yeop > 0 ? "9시" : "3시"
            yeop = 0; jjok = 0
            if gilyi < 2 {   // 옆 걸음 수는 앞뒤 자리가 흐려도 곧은 길이면 셈할 수 있음(곧지 않으면 위에서 이미 말하지 않고 돌아감)
                return naegi("\(jjokMal(jjokMal1)) \(C.georeumMal(n)).", now)
            }
            let deo = abs(pyeong) >= 8 ? " 그다음 \(pyeong > 0 ? "11시" : "1시") 쪽으로 조금 틀어 걸으십시오." : ""
            return "\(jjokMal1) 방향으로 \(C.georeumMal(n)) 옮기십시오. 몸은 돌리지 마십시오.\(deo)"
        }
        return nil
    }
}
