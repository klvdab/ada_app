// 2.516.25 (이사장님 2027-01-02 16시 3분 「1」 — 길눈이 누르기) 비행기(노랑풍선) 결제 — 이 화면에서만 움직임.
//   항공사·날짜·시각·금액·카드를 읽어 드리고 「결제해」 하신 뒤, 얼굴이나 폰 암호로 확인되면 칸을 채우고 결제 단추를 한 번만 누름.
//   누르지 않는 때: 금액이 들려 드린 것과 다름, 빈 칸이 있음, 본인 확인이 안 됨, 이미 한 번 누름. 카드 번호는 폰 잠금 보관함에서 바로 칸으로만 가고 기록·말에 남기지 않음.
import Foundation
import WebKit

final class YbGyeolje {
    static let shared = YbGyeolje()
    enum Dan { case eopseum, sudan, hwagin, bonin, gidarim, silpae, imi }
    private(set) var dan = Dan.eopseum
    private var web: WKWebView?            // 결제가 끝날 때까지 붙들고 있음(화면을 나가셔도 결과를 알려 드리게)
    private var mok: [(ireum: String, kadeu: GyeoljeKadeu?)] = []
    private var gorn = 0
    private var won = 0
    private var ilneunJung = false
    private var nulleotta: Date?           // 결제 단추를 누른 때 — 있으면 다시 누르지 않음
    private var beon = 0
    private var yd: YemaeDoumi { YemaeDoumi.shared }

    static func ibeonHwamyeon(_ w: WKWebView?) -> Bool {
        guard let u = w?.url, u.path.contains("domairCreate") else { return false }
        #if targetEnvironment(simulator)
        if u.host == "localhost" { return true }
        #endif
        return u.scheme == "https" && u.host == "domfly.ybtour.co.kr"
    }
    private static func kadeuMok() -> [GyeoljeKadeu] {
        #if targetEnvironment(simulator)
        if let s = ProcessInfo.processInfo.environment["SIHUM_YB"] {   // 시험에서만 — 지어낸 카드
            return s.split(separator: ",").map { n in var k = GyeoljeKadeu(); k.ireum = String(n); k.beonho = n == "번호모자람카드" ? "11112222333344" : "1111222233334444"; k.yuhyo = "05/29"; k.bimil = n == "비번없음카드" ? "" : "1234"; return k }
        }
        #endif
        return GyeoljeSudan.kadeu
    }
    private static func bonin(_ f: @escaping (Bool, String) -> Void) {
        #if targetEnvironment(simulator)
        if let s = ProcessInfo.processInfo.environment["SIHUM_YB_BONIN"] { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { f(s == "1", s == "1" ? "" : "본인 확인이 되지 않았습니다.") }; return }
        #endif
        GyeoljeSudan.bonin(f)
    }
    private static func sajin() -> [String: String] {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["SIHUM_YB"] != nil { return ["ireum": "홍길동", "saengil": "19700101", "imeil": "a@gmail.com"] }
        #endif
        return YemaeDoumi.naJeongbo()
    }
    /// 지금 열려 있는 예매 창이 이 결제의 창인지 — 닫고 새로 예매하신 창을 가로채지 않게
    private var naChang: Bool { web != nil && yd.web === web && yd.chapyeon?.jong == "hanggong_yb" }
    private func girok(_ e: String, _ o: [String: Any] = [:]) { Girok.shared.namgi("yemae_yb_gyeolje", o.merging(["il": e]) { a, _ in a }) }

    // MARK: 묻기
    private func mutgi(_ d: Dan, _ m: String, _ gari: [String]) {
        dan = d
        yd.ybPan(gari, m)
        #if targetEnvironment(simulator)
        NSLog("SIHUM 결제 물음: \(m)")
        #endif
        guard boim else { SoriEngine.shared.kkokMal("비행기 결제 알림입니다. " + m.replacingOccurrences(of: " ?1번 .*$", with: "", options: .regularExpression) + " 이어서 하시려면 예매 계속하자라고 말씀해 주십시오."); return }   // 다른 화면에 가 계시면 알리기만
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
        guard yd.chapyeon?.jong == "hanggong_yb", YbGyeolje.ibeonHwamyeon(w), let w = w else { return false }
        guard (dan == .eopseum && !ilneunJung) || web !== w else { return true }   // 화면이 같은 말을 두 번 보내도 한 번만 여쭘
        let ap = nulleotta == nil ? "" : "앞서 요청하신 결제가 되었는지 아직 모릅니다. 카드 내역을 먼저 확인해 주십시오. "   // 누른 뒤 창을 닫고 새로 예매하신 때
        biugi()
        web = w; jikin = w; ilneunJung = true; gorn = 0; beon += 1
        w.evaluateJavaScript(YbGyeolje.ilgiJS) { [weak self] r, _ in
            guard let self = self, self.web === w else { return }
            self.ilneunJung = false
            let j = YbGyeolje.puli(r)
            self.won = (j["won"] as? NSNumber)?.intValue ?? 0
            guard self.won > 0 else { self.dan = .eopseum; self.yd.ybJikjeop("결제 화면의 금액을 읽지 못해 결제하지 않았습니다. 돈은 나가지 않았습니다. 화면에서 직접 확인해 주십시오."); return }
            self.mok = YbGyeolje.kadeuMok().map { (GyeoljeSudan.kadeuIreum($0), $0) }
            if (j["naver"] as? Bool) == true, GyeoljeSudan.pay.contains("네이버페이") { self.mok.append(("네이버페이", nil)) }
            self.girok("sijak", ["su": self.mok.count])
            guard !self.mok.isEmpty else { self.dan = .eopseum; self.yd.ybJikjeop("모두 \(HanggongJosa.wonMal(self.won))입니다. 등록해 두신 카드가 없어 길눈이 결제하지 못합니다. 설정의 내 서류 보관함에 카드를 등록해 두시면 다음부터 길눈이 결제해 드립니다. 지금은 화면에서 직접 하셔야 합니다. 돈은 아직 나가지 않았습니다."); return }
            if self.mok.count == 1 { self.hwaginMutgi(ap) } else { self.sudanMutgi(ap) }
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
        let pyo = nal + si + "\(c?.chul ?? "")에서 \(c?.dochak ?? "") 가는 \((c?.hoesa ?? "").isEmpty ? "비행기" : c!.hoesa)" + ((c?.maesu ?? 1) > 1 ? " \(c!.maesu)사람" : "")
        let k = mok[gorn]
        let g = ["결제하기", "결제하지 않기"]
        mutgi(.hwagin, ap + "\(pyo), 모두 \(HanggongJosa.wonMal(won))입니다. \(k.ireum)\(k.kadeu == nil ? "로" : " 카드, 일시불로") 결제할까요? 아직 돈은 나가지 않았습니다. " + bogi(g), g)
    }

    // MARK: 대답
    /// 번호나 단추 — i는 1부터
    func gol(_ i: Int) {
        switch dan {
        case .sudan:
            if i >= 1, i <= mok.count { gorn = i - 1; hwaginMutgi("") } else if i == mok.count + 1 { anham() }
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
        yd.geumanDugi("결제하지 않았습니다. 돈은 나가지 않았고, 예약은 시간이 지나면 저절로 풀립니다.")
    }
    func biugi() { dan = .eopseum; ilneunJung = false; web = nil; mok = []; nulleotta = nil; won = 0; beon += 1 }

    static func aniMal(_ z: String) -> Bool { ["안해", "안할", "안합", "안하", "하지않", "하지마", "하지말", "않", "싫", "아니", "취소", "그만", "끝", "닫", "말아", "나중"].contains { z.contains($0) } || MalHagi.hwaginDap1(z) == .ani }
    /// 「결제해도 돼?」「결제해야 하나」 같은 물음은 승낙으로 받지 않게 말 전체가 맞을 때만
    static func yeMal(_ z: String) -> Bool { MalHagi.hwaginDap1(z) == .ye || z.range(of: "^(네|예|응|그래|어|좋아|그럼|이제|바로|그카드로|이카드로|그걸로|카드로)?결제(를)?(해|해요|해라|해줘|해줘요|해주세요|해주십시오|해주라|하자|합시다|할게|할게요|할래|할래요|하기|하십시오|하세요|부탁해|부탁해요|부탁합니다|진행해|진행해줘|진행하자)$", options: .regularExpression) != nil }
    static func beonho(_ z: String) -> Int? {
        guard z.range(of: "^([0-9]{1,2}번?|[일이삼사오]번)(이요|이야|요|으로|으로요|으로할게|으로할게요|으로해|으로해줘|으로해주세요|으로결제해|으로결제해줘|할게|할게요|선택)?$", options: .regularExpression) != nil else { return nil }
        let n = z.prefix { $0.isNumber }
        if !n.isEmpty { return Int(n) }
        return z.first.flatMap { c in ["일", "이", "삼", "사", "오"].firstIndex(of: c) }.map { $0 + 1 }
    }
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
            if dan == .eopseum || dan == .bonin || dan == .gidarim { SoriEngine.shared.kkokMal(yd.allim) } else { MalHagi.shared.nujeunDap(yd.allim, true) }
            return true
        }
        guard dan != .eopseum else { return false }
        if !gyeolMal, YbGyeolje.ttanMal(z) { girok("mal", ["gol": "ttan"]); return false }   // 날씨, 길 안내처럼 결제와 상관없는 말씀은 그 기능으로
        if dan == .bonin || dan == .gidarim {
            bat("gidarim"); allida(dan == .bonin ? "본인 확인을 기다리고 있습니다. 얼굴이나 폰 암호로 확인해 주십시오." : "결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return true
        }
        if z.count <= 14, ["다시말", "다시읽", "다시들", "뭐라고", "얼마", "못들었"].contains(where: { z.contains($0) }) || z == "다시" { bat("dasi"); MalHagi.shared.nujeunDap(yd.allim, true); return true }
        if let n = YbGyeolje.beonho(z), n >= 1, n <= yd.gari.count { bat("\(n)"); gol(n); return true }
        if z.count <= 8, ["잠깐", "잠시", "기다려", "기다리"].contains(where: { z.contains($0) }) { bat("mulleo"); SoriEngine.shared.kkokMal("결제하지 않고 기다립니다. 준비되시면 길눈을 부르시고 번호로 말씀해 주십시오."); return true }
        if YbGyeolje.aniMal(z) { bat("ani"); if dan == .imi { gol(1) } else { anham() }; return true }
        if dan == .sudan, let i = mok.firstIndex(where: { k in let n = (k.kadeu?.ireum ?? k.ireum).replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "카드", with: ""); return n.count >= 2 && z.contains(n) }) { bat("ireum"); gol(i + 1); return true }
        if dan == .hwagin, mok.count > 1, z.contains("다른카드") || z.contains("다른걸로") { bat("dareun"); sudanMutgi(""); return true }
        if dan == .hwagin, YbGyeolje.yeMal(z) { bat("ye"); gol(1); return true }
        if dan == .silpae, z.contains("다시결제") { bat("dasi_gyeolje"); gol(1); return true }
        bat("mot"); MalHagi.shared.nujeunDap("알아듣지 못했습니다. 결제하지 않고 기다립니다. " + bogi(yd.gari), true); return true
    }
    static func ttanMal(_ z: String) -> Bool { z.count > 14 || ["날씨", "기온", "몇시", "전화", "음악", "라디오", "방송", "노래", "소리", "크게", "작게", "빠르", "천천", "찾아", "가자", "가는길", "길안내", "안내", "어디야", "여기어디", "일정", "뉴스", "꺼줘", "켜줘", "읽어", "알람", "깨워", "알려", "시외버스", "고속버스", "버스", "지하철", "택시", "비행기", "여객선", "기차", "도움말", "멈추", "멈춰", "배터리", "점지도", "번역", "통역"].contains { z.contains($0) } }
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
        YbGyeolje.bonin { [weak self] ok, why in
            guard let self = self, self.dan == .bonin else { return }
            guard ok else { self.girok("bonin_an"); self.hwaginMutgi((why.isEmpty ? "본인 확인이 되지 않았습니다." : why) + " 결제하지 않았습니다. "); return }
            guard YbGyeolje.ibeonHwamyeon(w) else { self.girok("hwamyeon_dareum"); self.biugi(); self.yd.ybJikjeop("결제 화면이 바뀌어 결제하지 않았습니다. 시간이 지나 예약이 풀렸을 수 있습니다. 비행기 예매하자라고 다시 말씀해 주십시오."); return }
            let s = YbGyeolje.sajin()
            w.evaluateJavaScript(YbGyeolje.chaeugiJS(k.kadeu, ireum: s["ireum"] ?? "", saengil: s["saengil"] ?? "", imeil: s["imeil"] ?? "")) { [weak self] r, _ in
                guard let self = self, self.dan == .bonin else { return }
                let j = YbGyeolje.puli(r), mot = (j["mot"] as? [String]) ?? ["결제 화면"], w2 = (j["won"] as? NSNumber)?.intValue ?? 0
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
        girok("nureum", ["jong": mok[gorn].kadeu == nil ? "pay" : "kadeu"])
        allida("결제를 요청했습니다. 2분쯤 걸릴 수 있습니다. 끝났다고 말씀드릴 때까지 창을 닫지 마시고 기다려 주십시오.")
        w.evaluateJavaScript(YbGyeolje.nureugiJS(won)) { [weak self] r, _ in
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
            w.evaluateJavaScript(YbGyeolje.kkeutJS) { [weak self] r, _ in
                guard let self = self, self.beon == b, self.dan == .gidarim else { return }
                let j = YbGyeolje.puli(r)
                let b0 = (j["b"] as? String) ?? ""
                if (j["k"] as? Bool) == true { self.kkeut(b0); return }
                if (j["f"] as? Bool) == true { self.moreum("노랑풍선이 찾기 화면으로 돌아가 결제 결과를 확인하지 못했습니다. "); return }
                if n + 1 >= hando { self.moreum("결제 결과를 확인하지 못했습니다. "); return }
                self.jikigi(b, n + 1)
            }
        }
    }
    private func kkeut(_ b: String) {
        girok("kkeut", ["beonho": !b.isEmpty])
        let m = "결제와 예매가 끝났습니다. " + (b.isEmpty ? "" : "예약 번호는 \(b.map { String($0) }.joined(separator: " "))입니다. ") + "공항에서는 신분증과 복지카드를 보여 주십시오. "
        let na = naChang, bo = boim
        biugi()
        if na { yd.ybKkeut(m, boim: bo) } else { SoriEngine.shared.kkokMal(m) }
    }
    private func moreum(_ ap: String) {
        girok("moreum")
        guard naChang else { biugi(); SoriEngine.shared.kkokMal("비행기 결제 알림입니다. " + ap + "돈이 나갔을 수 있으니 카드사 앱이나 문자에서 먼저 확인해 주십시오."); return }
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
        guard naChang else { biugi(); SoriEngine.shared.kkokMal("비행기 결제 알림입니다. 누리집이 결제를 받지 않았습니다. \(ij)"); return true }
        let g = ["결제 다시 하기", "결제하지 않기"]
        mutgi(.silpae, "누리집이 결제를 받지 않았습니다. \(ij) 아직 예매되지 않았습니다. " + bogi(g), g)
        return true
    }
    /// 확인 창 — 이미 승인하신 결제를 다시 묻는 것이면 예. 금액이 다르면 아니요
    func hwaginchang(_ w: WKWebView, _ m: String, _ f: @escaping (Bool) -> Void) -> Bool {
        guard dan == .gidarim, w === web, m.contains("결제") || m.contains("예약") || m.contains("진행"), !m.contains("취소") else { return false }
        let su = m.components(separatedBy: CharacterSet(charactersIn: "0123456789,").inverted).map { $0.filter { $0.isNumber } }.compactMap { Int($0) }.filter { $0 >= 1000 }
        if let s = su.first, s != won { girok("hwagin_geumaek"); f(false); pulgi(); hwaginMutgi("누리집이 다른 금액을 물어 결제하지 않았습니다. "); return true }
        girok("hwagin_ye"); f(true); return true
    }
    /// 누른 뒤에 온 대본의 말(결제 화면입니다, 직접 하십시오)은 버림 — 결과는 길눈이 직접 읽음
    var gidarimJung: Bool { dan == .gidarim && naChang }
    func batgi(_ w: WKWebView?) -> Bool { nulleotta != nil && w === web }
    /// 결제를 여쭙는 동안 시간이 지나 다른 화면으로 나간 때 — 맡으면 true
    func nagam(_ w: WKWebView?) -> Bool {
        if w != nil, w === jikin, Date().timeIntervalSince(jinamTtae) < 6, !YbGyeolje.ibeonHwamyeon(w) { return true }   // 같은 일을 두 번 알리지 않게
        guard dan != .eopseum, nulleotta == nil, w === web, !YbGyeolje.ibeonHwamyeon(w) else { return false }
        girok("sigan_jinam"); biugi(); jinamTtae = Date()
        yd.ybJikjeop("결제할 수 있는 시간이 지나 예약이 풀렸습니다. 돈은 나가지 않았습니다. 다시 하시려면 비행기 예매하자라고 말씀해 주십시오.")
        return true
    }
    /// 예매 창이 닫힌 때 — 누르기 전이면 비움, 누른 뒤면 결과를 끝까지 살핌
    func dakhim() { jikin = nil; if dan != .eopseum, nulleotta == nil { biugi() } }

    // MARK: 누리집에서 읽고 쓰는 글
    private static func puli(_ r: Any?) -> [String: Any] { (r as? String).flatMap { $0.data(using: .utf8) }.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:] }
    static let wonJS = "function W(){var t=(document.body?document.body.innerText:'').replace(/\\s+/g,' '),R=/총\\s*결제\\s*금액\\s*(?:\\([^)]*\\))?\\s*([\\d,]+)\\s*원/g,m,l=[];while((m=R.exec(t)))l.push(+m[1].replace(/,/g,''));return l.length&&l.every(function(x){return x===l[0]})?l[0]:0}"
    static let ilgiJS = "(function(){\(wonJS) var n=[].some.call(document.querySelectorAll('label,button,a,li,span'),function(e){return (e.textContent||'').replace(/\\s/g,'')==='네이버페이'&&e.offsetParent});return JSON.stringify({won:W(),naver:n})})()"
    static let kkeutJS = "(function(){var t=(document.title+' '+(document.body?document.body.innerText:'')).replace(/\\s+/g,' ');var k=/(예약|예매|결제|발권)(이|가)?\\s*(정상적으로\\s*|정상\\s*)?(완료\\s*되었습니다|완료\\s*됐습니다|완료하였습니다|되었습니다)/.test(t)&&!document.getElementById('paymentBtn');var b=/(예약|예매)\\s*번호\\s*[:：]?\\s*([A-Z0-9][A-Z0-9-]{4,14})/.exec(t);if(!k&&b&&!/domairCreate/.test(location.pathname)&&/(결제|발권)\\s*완료/.test(t))k=true;return JSON.stringify({k:k,f:/findAirSearch/i.test(location.pathname),b:b?b[2].replace(/-/g,''):''})})()"
    static func nureugiJS(_ won: Int) -> String {
        "(function(){\(wonJS) var b=document.getElementById('paymentBtn');if(!/domairCreate/.test(location.pathname)||!b||W()!==\(won)||window.__gnGyeolje)return 'mot';window.__gnGyeolje=1;setTimeout(function(){b.click()},50);return 'nureum'})()"
    }
    static func chaeugiJS(_ k: GyeoljeKadeu?, ireum: String, saengil: String, imeil: String) -> String {
        let yu = (k?.yuhyo ?? "").filter { $0.isNumber }, sg = saengil.filter { $0.isNumber }
        let o: [String: Any] = ["naver": k == nil, "sa": k?.ireum ?? "", "n": (k?.beonho ?? "").filter { $0.isNumber }, "m": yu.count >= 4 ? String(yu.prefix(2)) : "", "y": yu.count >= 4 ? String(yu.suffix(2)) : "",
                                "p": String((k?.bimil ?? "").filter { $0.isNumber }.prefix(2)), "i": ireum.replacingOccurrences(of: " ", with: ""), "b": sg.count == 8 ? String(sg.suffix(6)) : (sg.count == 6 ? sg : ""), "e": imeil.trimmingCharacters(in: .whitespaces)]
        let p = (try? JSONSerialization.data(withJSONObject: o)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return "(function(P){" + wonJS + chaeugiBon + "})(\(p))"
    }
    private static let chaeugiBon = #"""
    var D=document,mot=[];function I(i){return D.getElementById(i)}function bi(e,k){e.dispatchEvent(new Event(k,{bubbles:true}))}
    function neo(i,v,t){var e=I(i);if(!e||!v){mot.push(t);return}try{e.focus()}catch(x){}Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(e,v);['input','keyup','change','blur'].forEach(function(k){bi(e,k)});if(e.value!==v)mot.push(t)}
    function gol(i,f,t){var e=I(i);if(!e){mot.push(t);return}for(var j=0;j<e.options.length;j++)if(f(e.options[j])){e.selectedIndex=j;bi(e,'input');bi(e,'change');return}mot.push(t)}
    if(P.naver){var l=[].filter.call(D.querySelectorAll('label,button,a,li,span'),function(e){return (e.textContent||'').replace(/\s/g,'')==='네이버페이'&&e.offsetParent});if(!l.length)mot.push('네이버페이');else l[l.length-1].click();return JSON.stringify({mot:mot,won:W()})}
    var c=[].filter.call(D.querySelectorAll('label,button,a,li'),function(e){return (e.textContent||'').replace(/\s/g,'')==='신용카드'&&e.offsetParent});if(c.length)c[0].click();
    var g=I('personalCard');if(g&&!g.checked)g.click();
    var S=[['신한',/신한/],['국민',/국민|KB/i],['비씨',/비씨|BC|페이북/i],['농협',/농협|NH/i],['삼성',/삼성/],['현대',/현대/],['롯데',/롯데/],['하나',/하나|외환/],['씨티',/씨티|시티|citi/i],['토스',/토스/],['카카오',/카카오/],['우리',/우리/],['수협',/수협/],['광주',/광주/],['전북',/전북/],['제주',/제주/],['케이뱅크',/케이뱅크|K뱅크/i],['기업',/기업|IBK/i]],sa=null;S.forEach(function(x){if(!sa&&x[1].test(P.sa))sa=x[1]});
    gol('cardCode',function(o){return sa&&o.index>0&&sa.test(o.textContent)},P.sa?'카드 종류 '+P.sa:'카드 종류');
    if(I('installment'))gol('installment',function(o){return /일시불/.test(o.textContent)},'일시불');
    if(P.n.length===16)for(var j=0;j<4;j++)neo('cardNo'+(j+1),P.n.slice(j*4,j*4+4),'카드 번호');else mot.push('카드 번호 열여섯 자리');
    if(I('cardOwnerName'))neo('cardOwnerName',P.i,'카드 주인 이름');
    gol('expYYYY',function(o){return P.y&&(o.value==='20'+P.y||o.value===P.y)},'유효기간');gol('expMM',function(o){return P.m&&(o.value===P.m||o.value===String(+P.m))},'유효기간');
    if(I('krID'))neo('krID',P.b,'생년월일');if(I('cardPassword'))neo('cardPassword',P.p,'카드 비밀번호 앞 두 자리');if(I('tasfCardOwnerEmail'))neo('tasfCardOwnerEmail',P.e,'이메일');
    return JSON.stringify({mot:mot.filter(function(x,i){return mot.indexOf(x)===i}),won:W()});
    """#
}
