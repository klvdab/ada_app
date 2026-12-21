// 말로 그린 길(실내) — 앱 2.14.0 (빌드 260929-9, 이사장님 승인). 웹 길눈 malgil.html 0.1판과 같은 자료, 같은 흐름.
// 이사장님이 몸으로 익혀 말로 적어 두신 실내 길(보기: 사무실 ↔ 집)을 손대지 않고 따라 걷게 합니다.
// ① 폰이 걸음을 세고(움직임 감지, 곧바로) 방향을 보며(나침반) 정해진 걸음에 닿으면 다음 안내를 스스로 말함
// ② 세 걸음 앞에서 다음 할 일을 미리, 방향이 75도 넘게 틀어지면 멈추라고, 예상보다 많이 걸으면 확인하라고 알림
// ③ 엘리베이터는 8초 넘게 멈췄다가 다시 두 걸음 걸으면 내린 것으로 봄. 문처럼 걸음 수가 없는 대목은 네 걸음 걸으면 다음으로
// ④ 나스 음악 열쇠가 있는 폰에만 내줌(malgil.php, 지금은 이사장님 한 분). 말로는 "다시", "그만"
import SwiftUI
import CoreMotion
import Combine

struct MalgilMok: Identifiable, Hashable {
    let id: String
    let ireum: String
    let gagiSu: Int
    let ogiSu: Int
}

final class MalgilEngine: ObservableObject {
    static let shared = MalgilEngine()

    struct Dangye {
        let mal: String
        let juui: String
        var n: Int
        var jong: String     // georeum, gyedan, elev, meomchum, dochak, georeum_dochak
        let gak: Double?     // "3시 방향"이면 90, 오른쪽이 +
        var tan = false      // 엘리베이터를 탄 뒤(멈춘 것을 봄)
    }

    @Published private(set) var mok: [MalgilMok] = []
    @Published private(set) var geotneun = false
    @Published private(set) var jemok = ""
    @Published private(set) var jul = ""

    private var S: [Dangye] = []
    private var si = -1
    private var geol = 0
    private var ddo = false
    private var gidaeHeading: Double?
    private var bangMal = Date.distantPast
    /// 방향이 어긋나게 잰 횟수(이어서) — 건물 안 나침반 흔들림에 한 번 재고 바로 멈추시게 하지 않으려고 두 번 이어서 어긋나야 알림
    private var bangEotgeum = 0
    private var majimak = ""

    private let mm = CMMotionManager()
    // 2.504.0 (261210 대클, 이사장님 승인 「1」 9시 37분) 12-10 아침 출근 길 — 엘리베이터에서 내리신 뒤 걸음을 8분 가까이 세지 못해 다음 안내가 없었고,
    //   마지막 일곱 걸음도 세지 못해 「닿으셨습니다」를 말하지 못한 일. ①아이폰 만보기로 걸음을 함께 셈(흔들림 셈이 놓쳐도 채움)
    //   ②엘리베이터는 기압계로 층이 바뀐 것을 알고, 멈춘 뒤 두 걸음이면 내린 것으로 봄 ③45초 넘게 나아감이 없으면 길눈이 먼저 「지금 어디쯤이세요」
    //   ④걷는 중 「엘리베이터」처럼 단계 이름만 말씀하셔도(지금·여기 없이) 지금이나 다음 두 단계 안이면 그 단계로 맞춤
    private let pedo = CMPedometer()
    private var pedoJigeum = 0, pedoGijun = 0
    /// 2.515.0 (261221, 이사장님 승인 「네」) 엘리베이터에서 내린 때 — 그 뒤 6초 동안 늦게 온 만보기 숫자는 걸음으로 치지 않고 기준으로만 삼음
    private var elevNaerinTtae: Date?
    private let altm = CMAltimeter()
    private var nopi: Double = 0, nopiGijun: Double?, nopiMaji: Double = 0
    private var nopiByeon = Date.distantPast
    private var cheungBakkwim = false
    private var elevGeolGijun = 0
    private var jinjeon = Date()
    private var mureumSu = 0
    private var jungMureum = false
    private var nopiDoem = false
    /// 길눈이 여쭙고 대답을 기다리는 중(처음 자리 물음·걷는 중 물음) — 말로 하기가 마이크를 엶
    var mutneunJung: Bool { jariMutneun || jungMureum }
    private var sm = 9.8, base = 9.8, wi = false
    private var lastStep = Date.distantPast
    private var meomchumSijak: Date?
    private var sigye: Timer?

    private var tk: String { Yeolsoe.ilgi("eumakTk") ?? "" }
    var yeolsoeItda: Bool { !tk.isEmpty }

    /// 2.94.0 (261017-I48, 이사장님 승인 2026-10-17) 「집에 가자」·「사무실 가자」 — 말로 하기에서 곧바로 쓸 수 있게 목록을 폰에 남겨 둠(웹 길눈 malbuteugi.js 1.9·malgil_mok.js 0.1에서 옮김)
    private static let MOK_KI = "gilnunMalgilMok"
    /// 2.141.0 (261126, 이사장님 「사무실에서 집으로 갔으면 자동으로 집에서 사무실이 되어야」) 마지막으로 끝까지 걸은 길과 방향 —
    ///   다음에는 그 거꾸로(되돌아가는 길)를 먼저 내놓음. 폰에 남겨 앱을 껐다 켜도 이어짐
    private static let MAJ_KI = "gilnunMalgilMajimak"
    private var jigeumGil: (String, Bool)?
    /// 2.501.0 (261205, 이사장님 건의 13:57 「말로 그리는 그 지도에도 항상 현재 위치부터 시작할 수 있도록」·승인 18:05 「1」)
    ///   ① 시작할 때 「지금 어디 계십니까?」 — 말씀하신 곳이 든 단계부터 ② 걷는 중 「지금 ○○이야」로 단계 맞추기, 「다음」·「이전 단계」
    ///   ③ 걸음 수가 없는 대목은 네 걸음이 아니라 방향을 바꾸시거나 여덟 걸음, 또는 「다음」에 넘어감 ④ 중간에 그만둔 길은 다음에 「이어서 갈까요?」
    private static let JUNGDAN_KI = "gilnunMalgilJungdan"
    @Published private(set) var jariMutneun = false
    private var jariMutTtae = Date.distantPast
    private var ieoseoSi: Int?
    private var meomBang: Double?
    /// 이 길에서 먼저 내놓을 방향 — 마지막으로 끝까지 걸은 것이 이 길이면 그 거꾸로, 아니면 가는 길
    func meonjeoOgi(_ m: MalgilMok) -> Bool {
        guard m.ogiSu > 0, let d = UserDefaults.standard.dictionary(forKey: MalgilEngine.MAJ_KI),
              (d["id"] as? String) == m.id, let o = d["ogi"] as? Bool else { return false }
        return !o
    }
    /// 마지막으로 끝까지 걸은 길이 있는가(되돌아가는 길을 알 수 있는가)
    func doraganeunGil() -> (MalgilMok, Bool)? {
        guard let d = UserDefaults.standard.dictionary(forKey: MalgilEngine.MAJ_KI), let id = d["id"] as? String,
              let m = mok.first(where: { $0.id == id }), m.ogiSu > 0 else { return nil }
        return (m, meonjeoOgi(m))
    }
    private init() {
        if let a = UserDefaults.standard.array(forKey: MalgilEngine.MOK_KI) as? [[String: Any]] {
            mok = a.compactMap { r in
                guard let id = r["id"] as? String else { return nil }
                return MalgilMok(id: id, ireum: (r["ireum"] as? String) ?? id, gagiSu: (r["gagi"] as? Int) ?? 0, ogiSu: (r["ogi"] as? Int) ?? 0)
            }
        }
        if yeolsoeItda { Task { await self.mokBatgi() } }
    }

    /// 2.141.0 (261126) 「사무실(지하 1층 105호) ↔ 집(11층 1111호)」 → 「사무실에서 집으로」(오는 길이면 거꾸로)
    static func eodiseo(_ m: MalgilMok, ogi: Bool) -> String {
        let nm = m.ireum.components(separatedBy: "↔").map {
            String($0.split(separator: "(").first ?? "").trimmingCharacters(in: .whitespaces)
        }
        guard nm.count >= 2, !nm[0].isEmpty, !nm[1].isEmpty else { return ogi ? "오는 길" : "가는 길" }
        let (a, b) = ogi ? (nm[1], nm[0]) : (nm[0], nm[1])
        return "\(a)에서 \(b)\(MalgilEngine.ro(b))"
    }

    private static func ro(_ w: String) -> String {
        guard let c = w.unicodeScalars.last?.value, c >= 0xAC00, c < 0xAC00 + 11172 else { return "으로" }
        let j = (c - 0xAC00) % 28
        return (j == 0 || j == 8) ? "로" : "으로"
    }

    /// 말(띄어쓰기 뺀 글)에서 「○○ 가자」를 찾음 — 찾으면 (길, 오는 길인지, 이름)
    func malroChatgi(_ z: String) -> (MalgilMok, Bool, String)? {
        guard yeolsoeItda, !geotneun, !mok.isEmpty,
              z.range(of: "(가자|갈래|가줘|데려다|안내해|가고싶|갈게)", options: .regularExpression) != nil else { return nil }
        for m in mok {
            let nm = m.ireum.components(separatedBy: "↔").map {
                String($0.split(separator: "(").first ?? "").filter { !$0.isWhitespace }
            }
            guard nm.count >= 2, !nm[0].isEmpty, !nm[1].isEmpty else { continue }
            for (from, to, ogi) in [(nm[0], nm[1], false), (nm[1], nm[0], true)] {
                let pt = NSRegularExpression.escapedPattern(for: to) + "(에|으로|로|까지)?(가자|갈래|가줘|데려|안내|가고|갈게)"
                if z.range(of: pt, options: .regularExpression) != nil {
                    return (m, ogi, "\(from)에서 \(to)\(MalgilEngine.ro(to))")
                }
            }
        }
        return nil
    }

    // MARK: 받기

    /// 목록 — 거짓이면 열쇠가 없거나 닿지 못함
    @discardableResult
    func mokBatgi() async -> Bool {
        guard yeolsoeItda, let u = BangsongEngine.juso("/jeom/malgil.php", [("a", "mok"), ("tk", tk)]),
              let dr = try? await URLSession.shared.data(from: u),
              let o = (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any], (o["ok"] as? Bool) == true else { return false }
        let ls = ((o["list"] as? [[String: Any]]) ?? []).compactMap { r -> MalgilMok? in
            guard let id = r["id"] as? String else { return nil }
            return MalgilMok(id: id, ireum: (r["ireum"] as? String) ?? id,
                             gagiSu: Int(Chatgi.su(r["gagi"]) ?? 0), ogiSu: Int(Chatgi.su(r["ogi"]) ?? 0))
        }
        await MainActor.run { self.mok = ls }
        // 2.94.0 말로 하기에서 곧바로 쓰도록 남겨 둠
        UserDefaults.standard.set(ls.map { ["id": $0.id, "ireum": $0.ireum, "gagi": $0.gagiSu, "ogi": $0.ogiSu] as [String: Any] }, forKey: MalgilEngine.MOK_KI)
        return true
    }

    // MARK: 걷기

    func sijak(_ m: MalgilMok, ogi: Bool) {
        Task {
            guard let u = BangsongEngine.juso("/jeom/malgil.php", [("a", "get"), ("id", m.id), ("tk", tk)]),
                  let dr = try? await URLSession.shared.data(from: u),
                  let o = (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any],
                  let g = o["gil"] as? [String: Any],
                  let dan = g[ogi ? "ogi" : "gagi"] as? [[String: Any]], !dan.isEmpty else {
                await MainActor.run { SoriEngine.shared.mal("길을 받아 오지 못했습니다. 통신과 나스 음악 열쇠를 확인해 주십시오.") }
                return
            }
            await MainActor.run {
                self.S = dan.map { self.pulgi($0) }
                self.si = -1   // 2.501.0 지금 자리를 여쭙는 동안 걸음이 앞 길 단계에 붙지 않게
                self.jemok = MalgilEngine.eodiseo(m, ogi: ogi)   // 2.141.0 (261126) 「사무실에서 집으로」처럼
                self.geotneun = true
                WichiEngine.shared.sijak()
                self.umjikKyeogi()
                self.jigeumGil = (m.id, ogi)
                Girok.shared.namgi("malgil", ["id": m.id, "ogi": ogi])
                self.ieoseoSi = nil
                if let j = UserDefaults.standard.dictionary(forKey: MalgilEngine.JUNGDAN_KI), (j["id"] as? String) == m.id, (j["ogi"] as? Bool) == ogi,
                   let jsi = j["si"] as? Int, jsi > 0, jsi < self.S.count, let jt = j["t"] as? Double, Date().timeIntervalSince1970 - jt < 12 * 3600 {
                    self.ieoseoSi = jsi
                }
                self.jariMutneun = true
                self.jariMutTtae = Date()
                let q: String
                if let jsi = self.ieoseoSi {
                    q = "\(self.jemok), 모두 \(self.S.count)단계입니다. 지난번 \(jsi + 1)단계, \(self.yoyak(jsi))에서 멈추셨습니다. 이어서 가시려면 네, 처음부터는 처음, 다른 곳이면 지금 계신 곳을 말씀해 주십시오."
                } else {
                    q = "\(self.jemok), 모두 \(self.S.count)단계입니다. 지금 어디 계십니까? 계신 곳을 말씀해 주시면 거기서부터 안내합니다. 처음 자리시면 처음이라고 하십시오."
                }
                Girok.shared.namgi("malgil_jari_mureum", ["ieoseo": self.ieoseoSi.map { $0 + 1 } ?? 0])
                MalHagi.shared.malgilJariMutgi(q)
                // 20초 안에 대답이 없으면 처음부터
                let ttae = self.jariMutTtae
                DispatchQueue.main.asyncAfter(deadline: .now() + 25) {
                    guard self.jariMutneun, self.jariMutTtae == ttae, self.geotneun else { return }
                    self.jariMutneun = false
                    Girok.shared.namgi("malgil_jari_dap", ["dap": "eopseum", "i": 1])
                    self.mal("대답이 없어 처음부터 안내합니다. 걷다가 지금 계신 곳을 말씀하시면 그 단계로 맞춥니다.")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { self.dangye(0) }
                }
            }
        }
    }

    func geuman(malHagi: Bool = true) {
        guard geotneun else { return }
        Girok.shared.namgi("malgil_geuman", ["i": si + 1, "geol": geol])
        if let g = jigeumGil, si > 0, si < S.count - 1 {   // 2.501.0 중간에 그만둔 자리를 남김 — 다음에 「이어서 갈까요?」
            UserDefaults.standard.set(["id": g.0, "ogi": g.1, "si": si, "t": Date().timeIntervalSince1970], forKey: MalgilEngine.JUNGDAN_KI)
        }
        jariMutneun = false
        umjikKkeugi()
        geotneun = false
        si = -1
        jul = ""
        if malHagi { SoriEngine.shared.mal("말로 적은 나만의 길 안내를 그만둡니다.") }
    }

    func dasiDeutgi() {
        SoriEngine.shared.mal(majimak.isEmpty ? "들려 드릴 안내가 없습니다." : majimak)
    }

    // MARK: 2.501.0 지금 자리 맞추기(말로)

    /// 단계 글을 짧게 — 「엘리베이터를 타고 11층」처럼 앞 대목만
    private func yoyak(_ i: Int) -> String {
        guard i >= 0, i < S.count else { return "" }
        let t = S[i].mal.components(separatedBy: ",")[0].components(separatedBy: ".")[0]
        return String(t.prefix(30))
    }

    private static func ttuk(_ t: String) -> String { String(t.filter { !" \t\n.,!?~·'\"".contains($0) }) }

    /// 말씀에서 곳 이름만 남김 — 「지금 엘리베이터 앞이야」 → 「엘리베이터앞」
    private static func gotMal(_ z0: String) -> String {
        var z = ttuk(z0)
        for a in ["지금은", "지금", "여기는", "여기가", "여기", "저는", "나는", "제가", "내가"] where z.hasPrefix(a) { z = String(z.dropFirst(a.count)); break }
        for b in ["에도착했어", "도착했어", "에도착", "에왔어", "왔어", "에있어", "있어", "이에요", "예요", "입니다", "이야", "야", "이요", "요", "에서", "에"] where z.hasSuffix(b) && z.count > b.count + 1 {
            z = String(z.dropLast(b.count)); break
        }
        return z
    }

    /// 두 글에 함께 든 가장 긴 이어진 글자 수
    private static func gatEun(_ a: [Character], _ b: [Character]) -> Int {
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        var best = 0
        var prev = [Int](repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            var cur = [Int](repeating: 0, count: b.count + 1)
            for j in 1...b.count where a[i - 1] == b[j - 1] { cur[j] = prev[j - 1] + 1; best = max(best, cur[j]) }
            prev = cur
        }
        return best
    }

    /// 말씀하신 곳이 든 단계 — 걷는 중이면 지금 단계와 가까운 쪽을 먼저
    private func danggyeChatgi(_ z: String) -> Int? {
        let g = Array(MalgilEngine.gotMal(z))
        guard g.count >= 2 else { return nil }
        let pilyo = g.count <= 3 ? g.count : 3
        var best: (Int, Int)? = nil   // (점수, 단계)
        for (i, d) in S.enumerated() {
            let n = MalgilEngine.gatEun(g, Array(MalgilEngine.ttuk(d.juui + d.mal)))
            guard n >= pilyo else { continue }
            let geori = si >= 0 ? abs(i - si) : i
            if best == nil || n > best!.0 || (n == best!.0 && geori < (si >= 0 ? abs(best!.1 - si) : best!.1)) { best = (n, i) }
        }
        return best?.1
    }

    /// 말로 하기가 이 길에 대한 말이면 받아 처리하고 참 — 「지금 어디 계십니까」의 대답, 걷는 중의 「다음」·「이전 단계」·「지금 ○○이야」
    func malBatgi(_ z0: String) -> Bool {
        let z = MalgilEngine.ttuk(z0)
        if jariMutneun && geotneun {
            if Date().timeIntervalSince(jariMutTtae) > 120 { jariMutneun = false; return false }
            let ne = ["네", "예", "응", "어", "그래", "그래요", "좋아", "네네", "예예", "넵", "넹", "녜"].contains(z) || ((z.hasPrefix("네") || z.hasPrefix("예")) && z.count <= 4) || z.hasPrefix("이어서")
            if z.contains("처음") && z.count <= 8 {
                jariMutneun = false
                Girok.shared.namgi("malgil_jari_dap", ["dap": "cheoeum", "i": 1])
                mal("처음부터 안내합니다.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.dangye(0) }
                return true
            }
            if ne, let jsi = ieoseoSi {
                jariMutneun = false
                Girok.shared.namgi("malgil_jari_dap", ["dap": "ieoseo", "i": jsi + 1])
                mal("\(jsi + 1)단계부터 이어서 안내합니다.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.dangye(jsi) }
                return true
            }
            if let i = danggyeChatgi(z) {
                jariMutneun = false
                Girok.shared.namgi("malgil_jari_dap", ["dap": "mal", "i": i + 1, "mal": String(z.prefix(30))])
                mal("\(i + 1)단계부터 안내합니다.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.dangye(i) }
                return true
            }
            if ne || (z.hasPrefix("아니") && z.count <= 6) {
                jariMutneun = false
                Girok.shared.namgi("malgil_jari_dap", ["dap": "cheoeum", "i": 1])
                mal("처음부터 안내합니다.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.dangye(0) }
                return true
            }
            if z.count <= 20 {
                Girok.shared.namgi("malgil_jari_dap", ["dap": "mot", "mal": String(z.prefix(30))])
                mal("그곳을 이 길에서 찾지 못했습니다. 다른 말로 말씀해 주시거나, 처음이라고 하십시오.")
                jariMutTtae = Date()
                MalHagi.shared.malgilJariMutgi("")
                return true
            }
            return false
        }
        guard geotneun, si >= 0 else { return false }
        // 2.504.0 길눈이 먼저 여쭌 뒤 — 「계속」이면 그대로, 단계 이름이면 그 단계로(아래 「다음」·「지금 ○○」도 그대로 됨)
        if jungMureum && z.count <= 8 && (["계속", "그대로", "괜찮", "가고있"].contains(where: { z.hasPrefix($0) }) || ["네", "예", "응", "넵", "네네"].contains(z)) {
            jungMureum = false; jinjeon = Date()
            Girok.shared.namgi("malgil_mureum_dap", ["dap": "gyesok", "i": si + 1])
            mal("알겠습니다. \(si + 1)단계를 이어서 안내합니다.")
            return true
        }
        if z.count <= 10 && !["지금", "여기", "다음", "이전", "앞으로", "넘어가", "건너뛰", "전단계", "앞단계", "처음"].contains(where: { z.hasPrefix($0) }),
           let i = danggyeChatgi(z), i >= si, i <= si + 2 {
            jungMureum = false
            Girok.shared.namgi("malgil_son", ["mal": "ireum", "i": si + 1, "dan": i + 1, "geol": geol])
            if i == si { mal("지금 \(si + 1)단계입니다. " + S[si].mal) } else {
                mal("알겠습니다. \(i + 1)단계로 맞춥니다.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.dangye(i) }
            }
            return true
        }
        if z.count <= 8 && (["다음", "다음단계", "앞으로", "넘어가", "건너뛰"].contains(where: { z.hasPrefix($0) })) {
            Girok.shared.namgi("malgil_son", ["mal": "daeum", "i": si + 1, "geol": geol])
            daeum()
            return true
        }
        if z.count <= 8 && (["이전단계", "전단계", "앞단계", "이전"].contains(where: { z.hasPrefix($0) })) {
            Girok.shared.namgi("malgil_son", ["mal": "ijeon", "i": si + 1, "geol": geol])
            if si > 0 { dangye(si - 1) } else { mal("첫 단계입니다. " + (S.first?.mal ?? "")) }
            return true
        }
        if (z.hasPrefix("지금") || z.hasPrefix("여기")) && z.count <= 24, let i = danggyeChatgi(z) {
            Girok.shared.namgi("malgil_son", ["mal": "jari", "i": si + 1, "dan": i + 1, "geol": geol])
            mal("알겠습니다. \(i + 1)단계로 맞춥니다.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.dangye(i) }
            return true
        }
        return false
    }

    // MARK: 단계 풀기(웹과 같은 규칙)

    private func pulgi(_ s: [String: Any]) -> Dangye {
        let t = (s["mal"] as? String) ?? ""
        var d = Dangye(mal: t, juui: (s["juui"] as? String) ?? "", n: 0, jong: "georeum", gak: MalgilEngine.sigak(t))
        let bocok: Double = { let b = Seoljeong.shared.bopok; return (b > 0.3 && b < 1.2) ? b : 0.7 }()
        if let g = Chatgi.su(s["georeum"]), g > 0 { d.n = Int(g) }
        else if let m = Chatgi.su(s["meter"]), m > 0 { d.n = Int((m / bocok).rounded()) }
        if t.contains("계단") && d.n == 0 { d.n = 3; d.jong = "gyedan" }
        let cheung = t.range(of: "층\\s*$|층 단추|단추로\\s*\\d+층|지하\\s*1층", options: .regularExpression) != nil
        if cheung && (t.contains("엘리베이터") || t.contains("단추")) && Chatgi.su(s["georeum"]) == nil { d.jong = "elev" }
        else if d.n == 0 { d.jong = "meomchum" }
        if (s["pyosi"] as? String) == "도착" { d.jong = d.n > 0 ? "georeum_dochak" : "dochak" }
        return d
    }

    /// "9시 방향", "10시 30분 방향" → 몸 기준 도(오른쪽 +)
    static func sigak(_ t: String) -> Double? {
        guard let r = t.range(of: "(\\d{1,2})\\s*시(\\s*30\\s*분)?\\s*방향", options: .regularExpression) else { return nil }
        let s = String(t[r])
        let h = Double(s.prefix { $0.isNumber }) ?? 12
        let ban = s.contains("30") ? 0.5 : 0
        let d = (h.truncatingRemainder(dividingBy: 12) + ban) * 30
        return d > 180 ? d - 360 : d
    }

    // MARK: 흐름

    private func dangye(_ i: Int) {
        guard geotneun, i < S.count else { return }
        bangEotgeum = 0
        if si >= 0 && si < S.count { Girok.shared.namgi("malgil_neomeogam", ["i": si + 1, "geol": geol, "n": S[si].n]) }
        si = i; geol = 0; ddo = false
        let k = S[i]
        var tt = (k.juui.isEmpty ? "" : k.juui.trimmingCharacters(in: CharacterSet(charactersIn: ". ")) + ". ") + k.mal
        if k.jong == "elev" { tt += ". 엘리베이터에서 내리셔서 걷기 시작하시면 다음을 알려 드리겠습니다." }
        mal(tt)
        jul = "\(i + 1)단계 — \(k.mal)"
        // 2.141.0 (261126) 단계마다 기록 — 어느 단계에서 몇 걸음째 넘어갔는지 보고 길을 바로잡으려고(11-26 기록에 시작과 끝만 남았던 일)
        Girok.shared.namgi("malgil_dangye", ["i": i + 1, "n": k.n, "jong": k.jong, "geol": geol, "bang": WichiEngine.shared.nachimban])
        let h = WichiEngine.shared.nachimban
        if let g = k.gak, h >= 0 { gidaeHeading = (h + g + 360).truncatingRemainder(dividingBy: 360) }
        else if k.gak == nil { gidaeHeading = nil }
        if k.jong == "dochak" { kkeutnaegi(); return }
        meomBang = (k.jong == "meomchum" && h >= 0) ? h : nil   // 2.501.0 걸음 수 없는 대목 — 방향을 바꾸시면 넘어감
        meomchumSijak = nil
        pedoGijun = pedoJigeum; jinjeon = Date(); mureumSu = 0; jungMureum = false
        nopiGijun = k.jong == "elev" ? nopi : nil; cheungBakkwim = false
    }

    private func daeum() { if si + 1 < S.count { dangye(si + 1) } else { kkeutnaegi() } }

    private func kkeutnaegi() {
        umjikKkeugi()
        geotneun = false
        jul = ""
        Girok.shared.namgi("malgil_kkeut", [:])
        UserDefaults.standard.removeObject(forKey: MalgilEngine.JUNGDAN_KI)   // 2.501.0 끝까지 걸었으면 이어서 갈 자리는 지움
        if let g = jigeumGil {   // 2.141.0 끝까지 걸은 길을 남김 — 다음에는 거꾸로를 먼저
            UserDefaults.standard.set(["id": g.0, "ogi": g.1, "t": Date().timeIntervalSince1970], forKey: MalgilEngine.MAJ_KI)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { SoriEngine.shared.mal("닿으셨습니다. 말로 적은 나만의 길 안내를 마칩니다.") }
    }

    private func georeum() {
        guard geotneun, si >= 0, si < S.count else { return }
        let k = S[si]
        geol += 1
        jinjeon = Date()
        if k.jong == "georeum" || k.jong == "gyedan" || k.jong == "georeum_dochak" {
            if k.n >= 6 && geol == k.n - 3 && si + 1 < S.count {
                let dm = S[si + 1].mal.components(separatedBy: ",")[0].components(separatedBy: ".")[0]
                mal("세 걸음 뒤, " + dm)
            }
            let h = WichiEngine.shared.nachimban
            // 2.142.0 (261126, 점심 「오는 길」 시험 — 3분 반에 「방향이 다릅니다. 멈추십시오」 일곱 번, 그중 둘은 차례 마지막 걸음과 같은 때)
            //   두 번 이어서 어긋나야 알리고, 차례의 마지막 세 걸음 안에서는 알리지 않음
            if let gd = gidaeHeading, h >= 0, geol >= 3, geol % 2 == 1 {
                bangEotgeum = abs(DoeEngine.chai(h, gd)) > 75 ? bangEotgeum + 1 : 0
            }
            if let gd = gidaeHeading, h >= 0, geol >= 3, geol % 2 == 1, bangEotgeum >= 2, geol <= k.n - 3,
               Date().timeIntervalSince(bangMal) > 8 {
                bangEotgeum = 0
                bangMal = Date()
                // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 어느 쪽으로 돌아 서실지 시계 방향으로 덧붙임(되짚어 나가기와 같은 셈)
                let s = WichiEngine.sigyeBanghyang(jeongmyeon: h, mokpyo: gd)
                Girok.shared.namgi("malgil_banghyang", ["i": si + 1, "geol": geol, "sigye": s])
                mal("방향이 다릅니다. 멈추십시오. 가실 쪽을 다시 잡아 주십시오. " + (s == 6 ? "뒤로 돌아서십시오." : "\(s)시 방향으로 돌아 서십시오."))   // 2.130.0 (261121-I84, 이사장님 승인 2026-11-21 「1」) 6시는 뒤로
            }
            if geol >= k.n {
                if k.jong == "georeum_dochak" { kkeutnaegi(); return }
                daeum()
            } else if Double(geol) > Double(k.n) * 1.5 + 3 && !ddo {
                ddo = true
                Girok.shared.namgi("malgil_neomchim", ["i": si + 1, "geol": geol, "n": k.n])
                mal("예상보다 많이 걸으셨습니다. 멈추고 확인하십시오.")
            }
        } else if k.jong == "meomchum" {
            // 2.501.0 (261205) 네 걸음이면 넘기던 것을 — 방향을 50도 넘게 바꾸시면(두 걸음 뒤부터), 아니면 여덟 걸음에 넘어감. 「다음」이라고 하셔도 넘어감
            let h = WichiEngine.shared.nachimban
            if let mb = meomBang, h >= 0, geol >= 2, abs(DoeEngine.chai(h, mb)) > 50 {
                Girok.shared.namgi("malgil_meomchum_neomeo", ["i": si + 1, "geol": geol, "iyu": "bang"])
                daeum()
            } else if geol >= 8 {
                Girok.shared.namgi("malgil_meomchum_neomeo", ["i": si + 1, "geol": geol, "iyu": "geol"])
                daeum()
            }
        }
    }

    /// 엘리베이터처럼 멈췄다가 다시 걷는 대목 — 1초마다
    private func dolgi() {
        guard geotneun, si >= 0, si < S.count else { return }
        if S[si].jong == "elev" {
            if !S[si].tan, let m = meomchumSijak, Date().timeIntervalSince(m) > 8 { S[si].tan = true; geol = 0; elevGeolGijun = 0; Girok.shared.namgi("malgil_elev_tam", ["i": si + 1]) }
            // 2.504.0 기압계 — 층이 2.5미터 넘게 바뀌면 탄 것, 높이가 5초 넘게 그대로이면 멈춘 것. 멈춘 뒤 두 걸음이면 내린 것
            if let g0 = nopiGijun, abs(nopi - g0) >= 2.5, !cheungBakkwim {
                cheungBakkwim = true
                if !S[si].tan { S[si].tan = true; Girok.shared.namgi("malgil_elev_tam", ["i": si + 1, "kkadak": "nopi"]) }
                jinjeon = Date()
            }
            if cheungBakkwim, Date().timeIntervalSince(nopiByeon) >= 5 {
                if elevGeolGijun == 0 { elevGeolGijun = geol + 1 }   // 멈춘 때의 걸음(+1: 0과 가리려고)
                if geol - (elevGeolGijun - 1) >= 2 {
                    Girok.shared.namgi("malgil_elev_naerim", ["i": si + 1, "cheung": Int((nopi - (nopiGijun ?? nopi)) / 3.0)])
                    elevNaerinTtae = Date()
                    daeum(); return
                }
            } else if cheungBakkwim { elevGeolGijun = 0 }
            // 기압계가 없는 폰은 예전처럼(멈춘 뒤 두 걸음). 기압계가 있으면 층이 바뀐 뒤에만 넘어감 — 엘리베이터에 오르는 두 걸음에 넘어가지 않게
            if !nopiDoem && S[si].tan && geol >= 2 { elevNaerinTtae = Date(); daeum(); return }
        }
        // 2.504.0 45초 넘게 나아감이 없으면 먼저 여쭘(한 단계에 세 번까지). 엘리베이터는 탄 뒤 층이 멈추고 25초가 지나야
        let gidarim: TimeInterval = S[si].jong == "elev" ? 25 : 45
        let elevJunbi = S[si].jong != "elev" || (cheungBakkwim && Date().timeIntervalSince(nopiByeon) >= gidarim) || (S[si].tan && !nopiDoem)
            || (S[si].tan && !cheungBakkwim && Date().timeIntervalSince(jinjeon) > 180)
        if !jariMutneun, !jungMureum, mureumSu < 3, elevJunbi, Date().timeIntervalSince(jinjeon) > gidarim {
            mureumSu += 1; jungMureum = true; jinjeon = Date()
            Girok.shared.namgi("malgil_mureum", ["i": si + 1, "geol": geol, "beon": mureumSu])
            MalHagi.shared.malgilJariMutgi("\(si + 1)단계, \(yoyak(si)) 중입니다. 지금 어디쯤이세요? 다음이라고 하시거나 계신 곳을 말씀해 주십시오. 그대로 가실 때는 계속이라고 하십시오.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in self?.jungMureum = false }
        }
    }

    /// 2.504.0 만보기가 센 걸음이 흔들림 셈보다 둘 넘게 많으면 그만큼 채움
    private func pedoChaeum() {
        guard geotneun, si >= 0, si < S.count else { return }
        // 2.515.0 엘리베이터에서 내린 뒤 6초 안에 늦게 온 만보기 숫자 — 엘리베이터 안팎에서 센 걸음이므로 새 단계에 채우지 않음(261221 4단계 7걸음이 2초 만에 지나간 일)
        if let t = elevNaerinTtae, Date().timeIntervalSince(t) < 6 {
            let p0 = pedoJigeum - pedoGijun
            if p0 > geol { Girok.shared.namgi("malgil_pedo_gijun_dasi", ["i": si + 1, "beorim": p0 - geol]); pedoGijun = pedoJigeum - geol }
            return
        }
        let p = pedoJigeum - pedoGijun
        guard p > geol + 1 else { return }
        let si0 = si, eop = p - geol
        var k = 0
        while geotneun && si == si0 && geol < p && k < 80 { georeum(); k += 1 }
        Girok.shared.namgi("malgil_pedo_chaeum", ["i": si0 + 1, "chaeum": eop])
    }

    // MARK: 걸음 감지 — 가속도(웹과 같은 셈, 곧바로)

    private func umjikKyeogi() {
        sm = 9.8; base = 9.8; wi = false; meomchumSijak = nil
        if mm.isAccelerometerAvailable {
            mm.accelerometerUpdateInterval = 1.0 / 50
            mm.startAccelerometerUpdates(to: .main) { [weak self] d, _ in
                guard let self = self, let a = d?.acceleration else { return }
                let m = sqrt(a.x * a.x + a.y * a.y + a.z * a.z) * 9.81
                let now = Date()
                self.sm = self.sm * 0.75 + m * 0.25
                self.base = self.base * 0.98 + m * 0.02
                if !self.wi && self.sm > self.base + 1.1 && now.timeIntervalSince(self.lastStep) > 0.33 {
                    self.wi = true; self.lastStep = now; self.georeum()
                } else if self.wi && self.sm < self.base + 0.3 { self.wi = false }
                if abs(self.sm - self.base) < 0.35 {
                    if self.meomchumSijak == nil { self.meomchumSijak = now }
                } else if now.timeIntervalSince(self.lastStep) < 1.5 { self.meomchumSijak = nil }
            }
        }
        pedoJigeum = 0; pedoGijun = 0
        if CMPedometer.isStepCountingAvailable() {
            pedo.startUpdates(from: Date()) { [weak self] d, _ in
                guard let n = d?.numberOfSteps.intValue else { return }
                DispatchQueue.main.async { self?.pedoJigeum = n; self?.pedoChaeum() }
            }
        }
        nopi = 0; nopiMaji = 0; nopiByeon = Date()
        nopiDoem = CMAltimeter.isRelativeAltitudeAvailable()
        if nopiDoem {
            altm.startRelativeAltitudeUpdates(to: .main) { [weak self] d, _ in
                guard let self = self, let v = d?.relativeAltitude.doubleValue else { return }
                self.nopi = v
                if abs(v - self.nopiMaji) > 0.3 { self.nopiMaji = v; self.nopiByeon = Date() }
            }
        }
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.dolgi() }
    }

    private func umjikKkeugi() {
        mm.stopAccelerometerUpdates()
        pedo.stopUpdates()
        altm.stopRelativeAltitudeUpdates()
        sigye?.invalidate(); sigye = nil
    }

    private func mal(_ t: String) {
        majimak = t
        SoriEngine.shared.mal(t)
    }
}

struct MalgilView: View {
    @ObservedObject private var e = MalgilEngine.shared
    @State private var sangtae = 0   // 0 받는 중, 1 받음, 2 못 받음
    @AccessibilityFocusState private var chojeom: Bool
    @AccessibilityFocusState private var mokChojeom: String?   // 2.141.0 되돌아가는 길 단추에 커서

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if e.geotneun {
                    Button("지금 단계 다시 듣기") { e.dasiDeutgi() }   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 단계마다 바뀌던 글자를 고정
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($chojeom)
                    Button("안내 그만 — \(e.jemok)") { e.geuman() }.buttonStyle(KeunDanchu())
                } else if !e.yeolsoeItda {
                    Text("말로 적은 나만의 길은 나스 열쇠를 넣은 폰에서만 쓰실 수 있습니다. 음악·방송 탭의 길 위의 음악에서 열쇠를 한 번 넣어 주십시오.")
                        .font(.title3)
                        .accessibilityFocused($chojeom)
                } else if sangtae == 0 {
                    Text("말로 적은 나만의 길을 받는 중입니다.").font(.title3)
                } else if e.mok.isEmpty {
                    Button("말로 적은 나만의 길을 받지 못했습니다 — 다시 받기") { batgi() }
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($chojeom)
                } else {
                    ForEach(e.mok) { m in
                        Text(m.ireum).font(.title3.weight(.semibold))
                        // 2.141.0 (261126) 단추에 어디서 어디로인지 넣음 — 가는 길·오는 길만으로는 어느 쪽인지 알 수 없었던 일.
                        //   마지막으로 끝까지 걸은 길의 거꾸로(되돌아가는 길)를 맨 위에 두고 커서도 거기 세움(이사장님 「자동으로 집에서 사무실이 되어야」)
                        let a = e.meonjeoOgi(m)
                        let doraga = e.doraganeunGil()?.0.id == m.id
                        Button("\(MalgilEngine.eodiseo(m, ogi: a)) 걷기 — \(a ? m.ogiSu : m.gagiSu)단계" + (doraga ? ", 되돌아가는 길" : "")) { e.sijak(m, ogi: a) }
                            .buttonStyle(KeunDanchu())
                            .accessibilityFocused($mokChojeom, equals: m.id)
                        if m.ogiSu > 0 {
                            Button("\(MalgilEngine.eodiseo(m, ogi: !a)) 걷기 — \(!a ? m.ogiSu : m.gagiSu)단계") { e.sijak(m, ogi: !a) }.buttonStyle(KeunDanchu())
                        }
                    }
                }
                DisclosureGroup("알아 두실 것 펼치기") {
                    Text("몸으로 익혀 말로 적어 둔 실내 길을 손대지 않고 따라 걷게 해 드립니다. 한 번 두드리시면 그 뒤로는 폰이 걸음을 세고 방향을 보며, 정해진 걸음에 닿으면 다음 안내를 스스로 말씀드립니다. 세 걸음 앞에서 다음 할 일을 미리 알려 드리고, 방향이 크게 틀어지면 멈추시라고 하며 몇 시 방향으로 돌아 서실지를, 예상보다 많이 걸으시면 확인하시라고 알려 드립니다. 엘리베이터는 기압계로 층이 바뀐 것을 알고, 멈춘 뒤 두 걸음을 걸으시면 내리신 것으로 봅니다(기압계가 없는 폰은 멈췄다가 다시 걸으시면). 걸음은 폰의 흔들림과 만보기로 함께 셉니다. 45초 넘게 안내가 나아가지 않으면 길눈이 먼저 지금 어디쯤이신지 여쭙습니다. 다음, 계신 곳, 또는 계속이라고 대답해 주십시오. 걷는 중에는 엘리베이터처럼 단계 이름만 말씀하셔도 그 단계로 맞춥니다. 말로 하기에서 다시라고 하시면 지금 안내를 다시, 그만이라고 하시면 멈춥니다. 길을 시작하면 길눈이 지금 어디 계신지 여쭙습니다. 사무실 문 앞, 엘리베이터 앞처럼 말씀하시면 그곳이 든 단계부터 안내하고, 처음이라고 하시면 처음부터 안내합니다. 걷다가 안내가 실제 자리와 어긋나면 지금 엘리베이터 앞이야처럼 말씀하십시오. 그 단계로 바로 맞춥니다. 다음이라고 하시면 다음 단계로, 이전 단계라고 하시면 앞 단계로 갑니다. 문처럼 걸음 수가 없는 대목은 방향을 바꾸시거나 여덟 걸음을 걸으시면 다음으로 넘어갑니다. 중간에 그만두신 길은 다음에 시작할 때 이어서 갈지 여쭙습니다. 폰을 몸에 지니고 평소처럼 걸으십시오.")   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 말로 그린 길 방향 안내
                        .font(.body)
                }
                .font(.title3)
            }
            .padding()
        }
        .sokHwamyeon("말로 적은 나만의 길")
        .onAppear {
            if e.yeolsoeItda && e.mok.isEmpty { batgi() } else { sangtae = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                if !e.geotneun, e.yeolsoeItda, let m = e.mok.first { mokChojeom = m.id } else { chojeom = true }
            }
        }
    }

    private func batgi() {
        sangtae = 0
        Task {
            await e.mokBatgi()
            await MainActor.run { sangtae = 1 }
        }
    }
}
