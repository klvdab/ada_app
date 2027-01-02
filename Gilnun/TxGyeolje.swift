// 2.516.25 (이사장님 2027-01-02 22시 35분 할일장 304 — 비행기와 같게) 시외버스 결제 — 시외버스 카드 화면에서만 움직임(YbGyeolje.swift 와 같은 짜임).
//   카드 회사를 고름 → 본인 인증 창(휴대폰·카카오뱅크·토스, 승인은 이용자가 하심) → 차편·시각·금액·카드를 읽어 드리고 「결제해」 → 얼굴이나 폰 암호 → 칸을 채우고 「예매하기」를 한 번만 누름.
//   카드 번호는 본인 인증 창을 연 뒤, 결제를 승낙하신 다음에만 넣음. 기록·말에 남기지 않음.
import Foundation
import WebKit

final class TxGyeolje {
    static let shared = TxGyeolje()
    enum Dan { case eopseum, sudan, injeung, injeungJung, hwagin, bonin, gidarim, silpae, imi }
    private(set) var dan = Dan.eopseum
    private var web: WKWebView?            // 결제가 끝날 때까지 붙들고 있음(화면을 나가셔도 결과를 알려 드리게)
    private var mok: [(ireum: String, kadeu: GyeoljeKadeu)] = []
    private var gorn = 0
    private var won = 0
    private var ilneunJung = false
    private var nulleotta: Date?           // 결제 단추를 누른 때 — 있으면 다시 누르지 않음
    private var beon = 0
    private var yd: YemaeDoumi { YemaeDoumi.shared }

    static func ibeonHwamyeon(_ w: WKWebView?) -> Bool {
        guard let u = w?.url, u.path.contains("readPcpySats") else { return false }
        #if targetEnvironment(simulator)
        if u.host == "localhost" { return true }
        #endif
        return u.scheme == "https" && u.host == "txbus.t-money.co.kr"
    }
    private static func kadeuMok() -> [GyeoljeKadeu] {
        #if targetEnvironment(simulator)
        if let s = ProcessInfo.processInfo.environment["SIHUM_TX"] {   // 시험에서만 — 지어낸 카드
            return s.split(separator: ",").map { n in var k = GyeoljeKadeu(); k.ireum = String(n); k.beonho = n == "번호모자람카드" ? "11112222333344" : "1111222233334444"; k.yuhyo = "05/29"; k.bimil = n == "비번없음카드" ? "" : "1234"; return k }
        }
        #endif
        return GyeoljeSudan.kadeu
    }
    private static func bonin(_ f: @escaping (Bool, String) -> Void) {
        #if targetEnvironment(simulator)
        if let s = ProcessInfo.processInfo.environment["SIHUM_TX_BONIN"] { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { f(s == "1", s == "1" ? "" : "본인 확인이 되지 않았습니다.") }; return }
        #endif
        GyeoljeSudan.bonin(f)
    }
    private static func sajin() -> [String: String] {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["SIHUM_TX"] != nil { return ["ireum": "홍길동", "saengil": "19700101", "yeonrak": "010-1234-5678"] }
        #endif
        return YemaeDoumi.naJeongbo()
    }
    /// 지금 열려 있는 예매 창이 이 결제의 창인지 — 닫고 새로 예매하신 창을 가로채지 않게
    private var naChang: Bool { web != nil && yd.web === web && yd.chapyeon?.jong == "siwoe" }
    private func girok(_ e: String, _ o: [String: Any] = [:]) { Girok.shared.namgi("yemae_tx_gyeolje", o.merging(["il": e]) { a, _ in a }) }

    // MARK: 묻기
    private func mutgi(_ d: Dan, _ m: String, _ gari: [String]) {
        dan = d
        yd.ybPan(gari, m)
        #if targetEnvironment(simulator)
        NSLog("SIHUM 결제 물음: \(m)")
        #endif
        guard boim else { SoriEngine.shared.kkokMal("시외버스 결제 알림입니다. " + m.replacingOccurrences(of: " ?1번 .*$", with: "", options: .regularExpression) + " 이어서 하시려면 예매 계속하자라고 말씀해 주십시오."); return }   // 다른 화면에 가 계시면 알리기만
        MalHagi.shared.nujeunDap(m, true)
    }
    private func allida(_ m: String) {
        yd.ybPan([], m)
        #if targetEnvironment(simulator)
        NSLog("SIHUM 알림: \(m)")
        #endif
        SoriEngine.shared.kkokMal(m)
    }
    private func bogi(_ gari: [String]) -> String { gari.enumerated().map { "\($0.offset + 1)번 \($0.element)" }.joined(separator: ", ") + ". 번호로 말씀해 주십시오." }

    /// 결제 화면이 떴을 때 — 맡으면 true
    func sijak(_ w: WKWebView?) -> Bool {
        guard yd.chapyeon?.jong == "siwoe", TxGyeolje.ibeonHwamyeon(w), let w = w else { return false }
        guard (dan == .eopseum && !ilneunJung) || web !== w else { return true }   // 화면이 같은 말을 두 번 보내도 한 번만 여쭘
        let ap = nulleotta == nil ? "" : "앞서 요청하신 결제가 되었는지 아직 모릅니다. 카드 내역을 먼저 확인해 주십시오. "   // 누른 뒤 창을 닫고 새로 예매하신 때
        biugi()
        web = w; jikin = w; ilneunJung = true; gorn = 0; beon += 1
        w.evaluateJavaScript(TxGyeolje.ilgiJS) { [weak self] r, _ in
            guard let self = self, self.web === w else { return }
            self.ilneunJung = false
            let j = TxGyeolje.puli(r)
            self.won = (j["won"] as? NSNumber)?.intValue ?? 0
            self.tteo = (j["si"] as? String).flatMap { $0.isEmpty ? nil : HanggongJosa.siganMal($0) } ?? ""
            guard self.won > 0 else { self.dan = .eopseum; self.yd.ybJikjeop("결제 화면의 금액을 읽지 못해 결제하지 않았습니다. 돈은 나가지 않았습니다. 화면에서 직접 확인해 주십시오."); return }
            self.mok = TxGyeolje.kadeuMok().map { (GyeoljeSudan.kadeuIreum($0), $0) }
            self.girok("sijak", ["su": self.mok.count])
            guard !self.mok.isEmpty else { self.dan = .eopseum; self.yd.ybJikjeop("모두 \(HanggongJosa.wonMal(self.won))입니다. 등록해 두신 카드가 없어 길눈이 결제하지 못합니다. 설정의 내 서류 보관함에 카드를 등록해 두시면 다음부터 길눈이 결제해 드립니다. 지금은 화면에서 직접 하셔야 합니다. 돈은 아직 나가지 않았습니다."); return }
            if self.mok.count == 1 { self.hoesaGoreugi(ap) } else { self.sudanMutgi(ap) }
        }
        return true
    }
    private func sudanMutgi(_ ap: String) {
        let g = mok.map { $0.ireum } + ["결제하지 않기"]
        mutgi(.sudan, ap + "모두 \(HanggongJosa.wonMal(won))입니다. 무엇으로 결제할까요? " + bogi(g), g)
    }
    private func hwaginMutgi(_ ap: String) {
        let c = yd.chapyeon
        let n = (c?.nal ?? "").filter { $0.isNumber }
        let nal = n.count == 8 ? "\(Int(n.dropFirst(4).prefix(2)) ?? 0)월 \(Int(n.suffix(2)) ?? 0)일 " : ""
        let si = (c?.sigan ?? "").isEmpty ? "" : HanggongJosa.siganMal(c!.sigan) + " "
        let pyo = nal + (tteo.isEmpty ? si : tteo + " ") + "\(c?.chul ?? "")에서 \(c?.dochak ?? "") 가는 시외버스" + ((c?.maesu ?? 1) > 1 ? " \(c!.maesu)사람" : "")
        let k = mok[gorn]
        let g = ["결제하기", "결제하지 않기"]
        mutgi(.hwagin, ap + "\(pyo), 모두 \(HanggongJosa.wonMal(won))입니다. \(k.ireum) 카드로 결제할까요? 아직 돈은 나가지 않았습니다. " + bogi(g), g)
    }

    // MARK: 카드 회사와 본인 인증
    static let injeungMok = ["휴대폰", "카카오뱅크", "토스"]
    private var tteo = ""                  // 누리집에 적힌 떠나는 시각
    private var injeungBun = 0
    private var chang = false              // 본인 인증 창이 떴는지
    /// 카드 회사를 고름 — 카드 번호는 아직 넣지 않음
    private func hoesaGoreugi(_ ap: String) {
        guard let w = web else { return }
        let b = beon
        w.evaluateJavaScript(TxGyeolje.hoesaJS(mok[gorn].kadeu.ireum)) { [weak self] r, _ in
            guard let self = self, self.beon == b, self.web === w else { return }
            let j = TxGyeolje.puli(r)
            guard let hs = j["hs"] as? String, !hs.isEmpty else {
                self.girok("hoesa_mot")
                let m = "결제 화면에서 \(self.mok[self.gorn].ireum) 카드의 회사를 고르지 못했습니다. 돈은 나가지 않았습니다. "
                if self.mok.count > 1 { self.sudanMutgi(m) } else { self.biugi(); self.yd.ybJikjeop(m + "화면에서 직접 골라 주십시오.") }
                return
            }
            self.girok("hoesa", ["gita": (j["gita"] as? Bool) == true])
            if (j["in"] as? Bool) == true { self.hwaginMutgi(ap) } else { self.injeungMutgi(ap + ((j["gita"] as? Bool) == true ? "이 카드의 회사가 목록에 없어 기타국내카드로 골랐습니다. " : "")) }
        }
    }
    private func injeungMutgi(_ ap: String) {
        let g = TxGyeolje.injeungMok + ["결제하지 않기"]
        mutgi(.injeung, ap + "카드 주인 본인 인증을 하셔야 합니다. 무엇으로 인증할까요? 아직 돈은 나가지 않았습니다. " + bogi(g), g)
    }
    private func injeungYeolgi(_ i: Int) {
        guard dan == .injeung, let w = web else { return }
        dan = .injeungJung; chang = false; injeungBun += 1
        let my = injeungBun, nm = TxGyeolje.injeungMok[i]
        girok("injeung", ["jong": nm])
        allida("\(nm) 본인 인증 창을 엽니다. 열린 창에서 안내대로 인증을 끝내 주십시오. 끝나면 길눈이 이어서 결제를 여쭙니다. 그만두시려면 인증 그만이라고 말씀하십시오.")
        w.evaluateJavaScript(TxGyeolje.injeungJS(nm)) { [weak self] r, _ in
            guard let self = self, self.injeungBun == my, self.dan == .injeungJung else { return }
            if (r as? String) != "dwem" { self.injeungAn("본인 인증 단추를 찾지 못했습니다. ") }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in
            guard let self = self, self.injeungBun == my, self.dan == .injeungJung, !self.chang else { return }
            self.injeungAn("본인 인증 창이 열리지 않았습니다. ")
        }
        injeungSalpim(my, 0)
    }
    /// 카드 주인 칸이 채워지면 인증이 끝난 것 — 10분까지 살핌
    private func injeungSalpim(_ my: Int, _ n: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self = self, self.injeungBun == my, self.dan == .injeungJung, let w = self.web else { return }
            guard n < 300 else { self.yd.gyeoljeJul = []; self.injeungAn("10분 동안 본인 인증이 끝나지 않았습니다. "); return }
            w.evaluateJavaScript(TxGyeolje.injeungBomJS) { [weak self] r, _ in
                guard let self = self, self.injeungBun == my, self.dan == .injeungJung else { return }
                if (r as? Bool) == true { self.yd.gyeoljeJul = []; self.girok("injeung_dwem"); self.hwaginMutgi("본인 인증이 되었습니다. ") } else { self.injeungSalpim(my, n + 1) }
            }
        }
    }
    private func injeungAn(_ m: String) { girok("injeung_an"); injeungBun += 1; injeungMutgi(m + "결제되지 않았습니다. ") }
    /// 본인 인증 창이 뜸·닫힘 — 맡으면 true
    func changYeolrim() -> Bool { guard dan == .injeungJung, naChang else { return false }; chang = true; return true }
    func changDathim() -> Bool {
        guard naChang, dan != .eopseum else { return false }
        guard dan == .injeungJung else { return true }
        let my = injeungBun
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self = self, self.injeungBun == my, self.dan == .injeungJung else { return }
            self.injeungAn("본인 인증 창이 닫혔는데 인증이 되지 않았습니다. ")
        }
        return true
    }

    // MARK: 대답
    /// 번호나 단추 — i는 1부터
    func gol(_ i: Int) {
        switch dan {
        case .sudan:
            if i >= 1, i <= mok.count { gorn = i - 1; hoesaGoreugi("") } else if i == mok.count + 1 { anham() }
        case .injeung: if i >= 1, i <= 3 { injeungYeolgi(i - 1) } else if i == 4 { anham() }
        case .hwagin: if i == 1 { hagi() } else if i == 2 { anham() }
        case .silpae: if i == 1 { pulgi(); sudanMutgi("") } else if i == 2 { anham() }
        case .imi: if i == 1 { biugi(); yd.geumanDugi("예매 창을 닫았습니다. 카드사 앱이나 문자에서 결제되었는지 꼭 확인해 주십시오.") }
        default: break
        }
    }
    func golIreum(_ t: String) -> Bool {
        guard dan != .eopseum, naChang, let i = yd.gari.firstIndex(of: t) else { return false }
        gol(i + 1); return true
    }
    private func pulgi() { nulleotta = nil; web?.evaluateJavaScript("window.__gnGyeolje=0", completionHandler: nil) }
    private func anham() {
        girok("anham")
        biugi()
        yd.geumanDugi("결제하지 않았습니다. 돈은 나가지 않았고, 잡아 둔 자리는 시간이 지나면 풀립니다.")
    }
    func biugi() { dan = .eopseum; injeungBun += 1; chang = false; ilneunJung = false; web = nil; mok = []; nulleotta = nil; won = 0; beon += 1 }

    /// 결제를 여쭙는 동안의 말 — 모르는 말은 결코 「네」로 받지 않음. 돌려주는 값이 false면 다른 기능이 전처럼 받음
    func mal(_ z0: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        guard hanjung else { return false }
        let z = z0.filter { !" .,!?~".contains($0) }
        guard !z.isEmpty, !z.contains("119"), !z.contains("112"), !z.contains("도와줘"), !z.contains("살려") else { return false }
        func bat(_ e: String) { girok("mal", ["gol": e]); dap("", false) }
        let gyeolMal = z.contains("결제") || z.contains("예매")
        // 예매 화면을 나가 계시면 번호나 「네」를 결제로 받지 않음 — 「예매 계속하자」나 결제 말씀에만 화면으로 돌아가 다시 여쭘
        if !boim {
            guard z.count <= 14, ["예매계속", "예매이어", "하던예매", "예매화면", "예매로돌아", "이어서예매", "결제계속", "결제화면", "하던결제"].contains(where: { z.contains($0) }) || (gyeolMal && !YbGyeolje.ttanMal(z)) else { return false }
            bat("dola"); boigi()
            if dan == .eopseum || dan == .injeungJung || dan == .bonin || dan == .gidarim { SoriEngine.shared.kkokMal(yd.allim) } else { MalHagi.shared.nujeunDap(yd.allim, true) }
            return true
        }
        guard dan != .eopseum else { return false }
        if !gyeolMal, dan != .injeung || !z.contains("전화"), YbGyeolje.ttanMal(z) { girok("mal", ["gol": "ttan"]); return false }   // 날씨, 길 안내처럼 결제와 상관없는 말씀은 그 기능으로
        if dan == .injeungJung {
            if z.contains("결제안") || z.contains("결제하지") || z.contains("예매그만") || z.contains("예매끝") { bat("ani"); yd.gyeoljeJul = []; anham(); return true }
            if YbGyeolje.aniMal(z) { bat("injeung_geuman"); yd.gyeoljeJul = []; injeungAn("본인 인증을 그만두었습니다. "); return true }
            bat("injeungJung"); SoriEngine.shared.kkokMal("본인 인증을 기다리고 있습니다. 열린 창에서 인증을 끝내 주십시오. 그만두시려면 인증 그만이라고 말씀하십시오."); return true
        }
        if dan == .bonin || dan == .gidarim {
            bat("gidarim"); allida(dan == .bonin ? "본인 확인을 기다리고 있습니다. 얼굴이나 폰 암호로 확인해 주십시오." : "결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return true
        }
        if z.count <= 14, ["다시말", "다시읽", "다시들", "뭐라고", "얼마", "못들었"].contains(where: { z.contains($0) }) || z == "다시" { bat("dasi"); MalHagi.shared.nujeunDap(yd.allim, true); return true }
        if let n = YbGyeolje.beonho(z), n >= 1, n <= yd.gari.count { bat("\(n)"); gol(n); return true }
        if z.count <= 8, ["잠깐", "잠시", "기다려", "기다리"].contains(where: { z.contains($0) }) { bat("mulleo"); SoriEngine.shared.kkokMal("결제하지 않고 기다립니다. 준비되시면 길눈을 부르시고 번호로 말씀해 주십시오."); return true }
        if YbGyeolje.aniMal(z) { bat("ani"); if dan == .imi { gol(1) } else { anham() }; return true }
        if dan == .sudan, let i = mok.firstIndex(where: { k in let n = k.kadeu.ireum.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "카드", with: ""); return n.count >= 2 && z.contains(n) }) { bat("ireum"); gol(i + 1); return true }
        if dan == .injeung, let i = TxGyeolje.injeungMok.firstIndex(where: { z.contains($0) }) ?? (z.contains("핸드폰") || z.contains("전화") ? 0 : (z.contains("카카오") ? 1 : nil)) { bat("injeung_ireum"); gol(i + 1); return true }
        if dan == .hwagin, mok.count > 1, z.contains("다른카드") || z.contains("다른걸로") { bat("dareun"); sudanMutgi(""); return true }
        if dan == .hwagin, YbGyeolje.yeMal(z) { bat("ye"); gol(1); return true }
        if dan == .silpae, z.contains("다시결제") { bat("dasi_gyeolje"); gol(1); return true }
        bat("mot"); MalHagi.shared.nujeunDap("알아듣지 못했습니다. 결제하지 않고 기다립니다. " + bogi(yd.gari), true); return true
    }
    /// 이 결제의 창이 열려 있는지(끝난 뒤 일정에 넣으실 때까지) — 이때는 번호나 「결제」가 든 말을 다른 예매의 고르기가 받지 않게 함
    var hanjung: Bool { dan != .eopseum ? naChang : (jikin != nil && yd.web === jikin && !boim) }
    /// 결제 화면을 나가셨다 돌아오셔도 처음부터 다시 열지 않고 그대로 보임
    private(set) var jikin: WKWebView?
    private var dolaTtae = Date.distantPast
    private var jinamTtae = Date.distantPast
    private var boim: Bool { Date().timeIntervalSince(dolaTtae) < 3 || (TabGil.shared.tab == 0 && yd.web?.window != nil) }
    private func boigi() {
        dolaTtae = Date()
        if TabGil.shared.tab != 0 { TabGil.shared.tab = 0 }
        GilGil.shared.cheotHwamyeon()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { GilGil.shared.path.append(GilHwamyeon.yemae) }
    }

    // MARK: 채우고 누르기
    private func hagi() {
        guard dan == .hwagin, nulleotta == nil, let w = web else { return }
        dan = .bonin
        yd.ybPan([], "얼굴이나 폰 암호로 본인인지 확인합니다.")
        let k = mok[gorn]
        TxGyeolje.bonin { [weak self] ok, why in
            guard let self = self, self.dan == .bonin else { return }
            guard ok else { self.girok("bonin_an"); self.hwaginMutgi((why.isEmpty ? "본인 확인이 되지 않았습니다." : why) + " 결제하지 않았습니다. "); return }
            guard TxGyeolje.ibeonHwamyeon(w) else { self.girok("hwamyeon_dareum"); self.biugi(); self.yd.ybJikjeop("결제 화면이 바뀌어 결제하지 않았습니다. 시간이 지나 자리가 풀렸을 수 있습니다. 시외버스 예매하자라고 다시 말씀해 주십시오."); return }
            let s = TxGyeolje.sajin()
            w.evaluateJavaScript(TxGyeolje.chaeugiJS(k.kadeu, saengil: s["saengil"] ?? "", yeonrak: s["yeonrak"] ?? "")) { [weak self] r, _ in
                guard let self = self, self.dan == .bonin else { return }
                let j = TxGyeolje.puli(r), mot = (j["mot"] as? [String]) ?? ["결제 화면"], w2 = (j["won"] as? NSNumber)?.intValue ?? 0
                guard w2 == self.won else { self.girok("geumaek_dareum"); let m = w2; self.won = m; guard m > 0 else { self.biugi(); self.yd.ybJikjeop("금액을 다시 읽지 못해 결제하지 않았습니다. 돈은 나가지 않았습니다."); return }; self.hwaginMutgi("금액이 바뀌어 결제하지 않았습니다. 다시 여쭙니다. "); return }
                guard mot.isEmpty else {
                    self.girok("bin", ["su": mot.count])
                    let m = "결제하지 않았습니다. 돈은 나가지 않았습니다. 넣지 못한 칸은 " + mot.joined(separator: ", ") + "입니다. 설정의 내 서류 보관함에서 카드와 적어 두기를 확인해 주십시오. "
                    if self.mok.count > 1 { self.sudanMutgi(m) } else { self.biugi(); self.yd.ybJikjeop(m + "지금은 화면에서 직접 하실 수 있습니다.") }
                    return
                }
                self.nureugi(w)
            }
        }
    }
    private func nureugi(_ w: WKWebView) {
        guard nulleotta == nil else { return }
        nulleotta = Date(); dan = .gidarim; beon += 1
        girok("nureum", ["jong": "kadeu"])
        allida("결제를 요청했습니다. 2분쯤 걸릴 수 있습니다. 끝났다고 말씀드릴 때까지 창을 닫지 마시고 기다려 주십시오.")
        w.evaluateJavaScript(TxGyeolje.nureugiJS(won)) { [weak self] r, _ in
            guard let self = self else { return }
            if (r as? String) != "nureum" { self.nulleotta = nil; self.girok("mot_nureum"); self.dan = .hwagin; self.hwaginMutgi("결제 단추를 누르지 못했습니다. 결제되지 않았습니다. ") }
        }
        jikigi(beon, 0)
    }
    /// 누른 뒤 살핌 — 끝난 글이 보이면 알리고, 3분이 지나도 모르면 두 번 결제하시지 않게 함
    private func jikigi(_ b: Int, _ n: Int) {
        #if targetEnvironment(simulator)
        let hando = 12
        #else
        let hando = 60
        #endif
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self = self, self.beon == b, self.dan == .gidarim, let w = self.web else { return }
            w.evaluateJavaScript(TxGyeolje.kkeutJS) { [weak self] r, _ in
                guard let self = self, self.beon == b, self.dan == .gidarim else { return }
                let j = TxGyeolje.puli(r)
                let b0 = (j["b"] as? String) ?? ""
                if (j["k"] as? Bool) == true { self.kkeut(b0); return }
                if (j["f"] as? Bool) == true { self.moreum("누리집이 잠시 뒤 다시 하라고 하거나 다른 화면으로 넘어가 결제 결과를 확인하지 못했습니다. "); return }
                if n + 1 >= hando { self.moreum("결제 결과를 확인하지 못했습니다. "); return }
                self.jikigi(b, n + 1)
            }
        }
    }
    private func kkeut(_ b: String) {
        girok("kkeut", ["beonho": !b.isEmpty])
        let m = "결제와 예매가 끝났습니다. " + (b.isEmpty ? "" : "예매 번호는 \(b.map { String($0) }.joined(separator: " "))입니다. ") + "표는 터미널 창구에서 예매하신 카드를 보이고 받으십시오. "
        let na = naChang, bo = boim
        biugi()
        if na { yd.ybKkeut(m, boim: bo) } else { SoriEngine.shared.kkokMal(m) }
    }
    private func moreum(_ ap: String) {
        girok("moreum")
        guard naChang else { biugi(); SoriEngine.shared.kkokMal("시외버스 결제 알림입니다. " + ap + "돈이 나갔을 수 있으니 카드사 앱이나 문자에서 먼저 확인해 주십시오."); return }
        mutgi(.imi, ap + "돈이 나갔을 수 있으니 다시 결제하지 마시고, 카드사 앱이나 문자에서 결제되었는지 먼저 확인해 주십시오. 1번 예매 창 닫기.", ["예매 창 닫기"])
    }

    // MARK: 누리집이 띄우는 창
    /// 알림 창 — 맡으면 true
    func allimchang(_ w: WKWebView, _ m0: String) -> Bool {
        guard dan == .gidarim, w === web else { return false }
        let m = m0.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression), ij = m.hasSuffix(".") ? m : m + "."
        #if targetEnvironment(simulator)
        NSLog("SIHUM 알림창: \(m)")
        #endif
        if m.range(of: "(완료|되었습니다|성공)", options: .regularExpression) != nil, m.range(of: "취소|실패|오류|거절|중단", options: .regularExpression) == nil { return true }   // 곧 끝난 화면이 뜸
        if m.range(of: "통신|이중|중복|시간|확인되지", options: .regularExpression) != nil { moreum("누리집 알림입니다. \(ij) "); return true }
        girok("silpae")
        guard naChang else { biugi(); SoriEngine.shared.kkokMal("시외버스 결제 알림입니다. 누리집이 결제를 받지 않았습니다. \(ij)"); return true }
        let g = ["결제 다시 하기", "결제하지 않기"]
        mutgi(.silpae, "누리집이 결제를 받지 않았습니다. \(ij) 아직 예매되지 않았습니다. " + bogi(g), g)
        return true
    }
    /// 확인 창 — 이미 승인하신 결제를 다시 묻는 것이면 예. 금액이 다르면 아니요
    func hwaginchang(_ w: WKWebView, _ m: String, _ f: @escaping (Bool) -> Void) -> Bool {
        guard dan == .gidarim, w === web, m.contains("결제") || m.contains("예매") || m.contains("발권") || m.contains("진행"), !m.contains("취소") else { return false }
        let su = m.components(separatedBy: CharacterSet(charactersIn: "0123456789,").inverted).map { $0.filter { $0.isNumber } }.compactMap { Int($0) }.filter { $0 >= 1000 }
        if let s = su.first, s != won { girok("hwagin_geumaek"); f(false); pulgi(); hwaginMutgi("누리집이 다른 금액을 물어 결제하지 않았습니다. "); return true }
        girok("hwagin_ye"); f(true); return true
    }
    /// 누른 뒤에 온 대본의 말(결제 화면입니다, 직접 하십시오)은 버림 — 결과는 길눈이 직접 읽음
    var gidarimJung: Bool { dan == .gidarim && naChang }
    func batgi(_ w: WKWebView?) -> Bool { nulleotta != nil && w === web }
    /// 결제를 여쭙는 동안 시간이 지나 다른 화면으로 나간 때 — 맡으면 true
    func nagam(_ w: WKWebView?) -> Bool {
        if w != nil, w === jikin, Date().timeIntervalSince(jinamTtae) < 6, !TxGyeolje.ibeonHwamyeon(w) { return true }   // 같은 일을 두 번 알리지 않게
        guard dan != .eopseum, nulleotta == nil, w === web, !TxGyeolje.ibeonHwamyeon(w) else { return false }
        girok("sigan_jinam"); biugi(); jinamTtae = Date()
        yd.ybJikjeop("시외버스 카드 화면이 닫혀 결제하지 못했습니다. 시간이 지나 자리가 풀렸을 수 있습니다. 돈은 나가지 않았습니다. 다시 하시려면 시외버스 예매하자라고 말씀해 주십시오.")
        return true
    }
    /// 예매 창이 닫힌 때 — 누르기 전이면 비움, 누른 뒤면 결과를 끝까지 살핌
    func dakhim() { jikin = nil; if dan != .eopseum, nulleotta == nil { biugi() } }

    // MARK: 누리집에서 읽고 쓰는 글
    private static func puli(_ r: Any?) -> [String: Any] { (r as? String).flatMap { $0.data(using: .utf8) }.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:] }
    private static func js(_ o: [String: Any]) -> String { (try? JSONSerialization.data(withJSONObject: o)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}" }
    static let gibonJS = #"""
var D=document;function S(o){var t=Array.prototype.toJSON,s;if(t)delete Array.prototype.toJSON;try{s=JSON.stringify(o)}finally{if(t)Array.prototype.toJSON=t}return s}
function L(q){return [].slice.call(D.querySelectorAll(q))}function I(i){return D.getElementById(i)}function G(e){return e?(e.textContent||'').replace(/\s+/g,' ').trim():''}
function Y(r){return L('a,button').filter(function(e){return r.test(e.getAttribute('onclick')||'')})[0]}
function W(){var t=(D.body?D.body.innerText:'').replace(/\s+/g,' '),R=/결제\s*금액\s*([\d,]+)\s*원/g,m,l=[];while((m=R.exec(t)))l.push(+m[1].replace(/,/g,''));return l.length&&l.every(function(x){return x===l[0]})?l[0]:0}
function T(){try{return sessionStorage.getItem('gnSi')||''}catch(e){return ''}}
"""#
    static let ilgiJS = "(function(){" + gibonJS + "return S({won:W(),si:T()})})()"
    static func hoesaJS(_ sa: String) -> String { "(function(P){" + gibonJS + hoesaBon + "})(" + js(["sa": sa]) + ")" }
    private static let hoesaBon = #"""
var R=[['신한',/신한/],['국민',/국민|KB/i],['비씨',/비씨|BC/i],['농협',/농협|NH/i],['삼성',/삼성/],['현대',/현대/],['롯데',/롯데/],['하나',/하나|외환/],['씨티',/씨티|시티|citi/i],['우리',/우리/]],r=null,l=L('a').filter(function(e){return /setPaymentCard\s*\(\s*'DOMESTIC'/.test(e.getAttribute('onclick')||'')});
R.forEach(function(x){if(!r&&x[1].test(P.sa))r=x[1]});var a=r?l.filter(function(e){return r.test(G(e))})[0]:null,gi=false;if(!a){a=l.filter(function(e){return /기타\s*국내/.test(G(e))})[0];gi=true}
var c=I('card1');if(c&&!c.checked)c.click();if(!a)return S({hs:''});a.click();var n=I('card_No1');if(!n||!n.offsetParent)return S({hs:''});var b=I('brdt');return S({hs:G(a),gita:gi,'in':!!(b&&b.value.replace(/\D/g,'').length>=6)});
"""#
    static func injeungJS(_ nm: String) -> String { "(function(P){" + gibonJS + #"""
var a=L('a,button').filter(function(e){return G(e).replace(/\s/g,'')===P.nm+'본인인증'&&e.offsetParent})[0];if(!a)return 'eopseum';a.click();return 'dwem';
"""# + "})(" + js(["nm": nm]) + ")" }
    static let injeungBomJS = "(function(){var e=document.getElementById('brdt');return !!(e&&e.value.replace(/\\D/g,'').length>=6)})()"
    static func nureugiJS(_ won: Int) -> String { "(function(){" + gibonJS + "var b=Y(/tisuMrsInfo\\s*\\(/);if(!/readPcpySats/.test(location.pathname)||!b||W()!==\(won)||window.__gnGyeolje)return 'mot';window.__gnGyeolje=1;setTimeout(function(){b.click()},50);return 'nureum'})()" }
    static func chaeugiJS(_ k: GyeoljeKadeu, saengil: String, yeonrak: String) -> String {
        let yu = k.yuhyo.filter { $0.isNumber }, sg = saengil.filter { $0.isNumber }
        return "(function(P){" + gibonJS + chaeugiBon + "})(" + js(["n": k.beonho.filter { $0.isNumber }, "m": yu.count >= 4 ? String(yu.prefix(2)) : "", "y": yu.count >= 4 ? String(yu.suffix(2)) : "",
            "p": String(k.bimil.filter { $0.isNumber }.prefix(2)), "b": sg.count == 8 ? String(sg.suffix(6)) : (sg.count == 6 ? sg : ""), "h": yeonrak.filter { $0.isNumber }]) + ")"
    }
    private static let chaeugiBon = #"""
var mot=[];function neo(e,v,t){if(!e||!v){mot.push(t);return}try{e.focus()}catch(x){}Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(e,v);['input','keyup','change','blur'].forEach(function(k){e.dispatchEvent(new Event(k,{bubbles:true}))});if(e.value!==v)mot.push(t)}
['Tk_card_No2_checkbox','Tk_card_No3_checkbox','Tk_card_Pwd_checkbox'].forEach(function(i){var e=I(i);if(e&&e.checked)e.click()});
if(!['agreement_1','agreement_0','agreement_2'].every(function(i){return I(i)&&I(i).checked}))mot.push('약관 동의');
var n1=I('card_No1');if(!n1||!n1.offsetParent)mot.push('카드 회사');var b=I('brdt');if(!b||b.value.replace(/\D/g,'').length<6)mot.push('본인 인증');
var h=D.querySelector('[name=mrsp_Tel_No2]'),g=I('mrsp_Brdt');neo(g,P.b||(g&&g.value)||'','생년월일');neo(h,/^01\d{8,9}$/.test(P.h)?P.h:((h&&h.value)||''),'휴대폰 번호');
if(P.n.length===16)for(var j=0;j<4;j++)neo(I('card_No'+(j+1)),P.n.slice(j*4,j*4+4),'카드 번호');else mot.push('카드 번호 열여섯 자리');
neo(I('month'),P.m,'유효기간');neo(I('year'),P.y,'유효기간');neo(I('card_Pwd'),P.p,'카드 비밀번호 앞 두 자리');
return S({mot:mot.filter(function(x,i){return mot.indexOf(x)===i}),won:W()});
"""#
    static let kkeutJS = "(function(){" + gibonJS + #"""
var t=(D.title+' '+(D.body?D.body.innerText:'')).replace(/\s+/g,' '),h=/readPcpySats/.test(location.pathname),x=/잠시 후 다시 시도|오류|실패|거절|취소되/.test(t),b=/예매\s*번호\s*[:：]?\s*([0-9][0-9 -]{4,30}[0-9])/.exec(t);
var k=!h&&!x&&(/(예매|결제|발권)(이|가)?\s*(정상적으로\s*|정상\s*)?(완료\s*되었습니다|완료\s*됐습니다|완료하였습니다|되었습니다)/.test(t)||(!!b&&/(예매|결제)\s*완료/.test(t)));
return S({k:k,f:!h&&!k&&D.readyState==='complete'&&(x||/main\.do/.test(location.pathname)),b:k&&b?b[1].replace(/\D/g,''):''});
"""# + "})()"
}
