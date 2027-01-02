// 2.504.0 (261210-I108, 이사장님 2026-12-11 「시각장애인들이 어렵지 않게 예매하고 이용할 수 있게」·「1」) 예매 도우미 — 고속버스
//   이용자 폰 안 길눈 화면에 고속버스통합예매 누리집을 띄우고, 나스 yemae_kobus.js 대본으로 노선·날짜·차편·매수를 길눈이 대신 채움.
//   빈 자리를 말로 알려 드리고 고르시면 그 자리를 잡아 다음 화면으로. 로그인·비회원 예매·카드 결제·본인인증은 이용자가 직접(길눈은 칸만 말로 안내).
//   아이디·비밀번호·카드 번호는 길눈이 읽지도 저장하지도 않음 — 이 화면은 이용자 폰의 누리집 그대로이고, 대본은 결제 칸에 손대지 않음.
//   대본은 나스에 있어 누리집이 바뀌면 앱을 다시 내지 않고 나스만 고치면 됨.
import SwiftUI
import WebKit

/// 고속버스 한 차편 예매에 필요한 것 — yemae.php a=gosok 의 답에서 만듦
struct YemaeChapyeon: Equatable {
    var chulK: String
    var chul: String
    var dochakK: String
    var dochak: String
    var nal: String      // YYYYMMDD
    var sigan: String    // HH:MM
    var maesu: Int = 1
    var jong: String = "gosok"   // gosok 고속버스(kobus), siwoe 시외버스(txbus), bae 여객선(가보고싶은섬, 12-11 9시 「항공기와 여객선은 언제할래」)
    // hanggong 비행기(대한항공 누리집 — 아시아나 국내선도 대한항공으로 이관, 12-11 9시 「항공기와 여객선은 언제할래」), hanggong_7c 제주항공·hanggong_lj 진에어(12-11 10시 31분 「1 항공사부터하자」)
    // 2.504.0 (261213-I116, 이사장님 12-13 18시 52분·57분 「1」) hanggong_yb 노랑풍선 국내선 — 판매 사이트 한 곳에서 8개 항공사를 찾고 비회원으로 예매(항공사별 누리집은 꺼 둠, 코드는 남김)
    /// 2.504.0 (261213-I116) 노랑풍선에서 고르신 편 — 항공사·편명·좌석 종류·값(대본이 그 줄을 찾음)
    var hoesa: String = ""
    var pm: String = ""
    var unim: String = ""
    var won: Int = 0
    var daebon: String { ["bae": "yemae_bae.js", "siwoe": "yemae_txbus.js", "hanggong": "yemae_ke.js", "hanggong_7c": "yemae_7c.js", "hanggong_lj": "yemae_lj.js", "hanggong_tw": "yemae_tw.js", "hanggong_bx": "yemae_bx.js", "hanggong_rs": "yemae_rs.js", "hanggong_ze": "yemae_ze.js", "hanggong_we": "yemae_we.js", "hanggong_yb": "yemae_yb.js", "yeyak": "yemae_naver.js", "yeohaeng": "yemae_naver.js"][jong] ?? "yemae_kobus.js" }
    var juso: String {
        if jong == "hanggong_yb" { return YemaeChapyeon.ybJuso(chul, dochak, nal, maesu) }
        if jong == "yeyak" { return YemaeChapyeon.yeyakJuso(chul, dochak) }
        if jong == "yeohaeng" {   // 2.516.14 할일장 56 여행 상품 — chul 지역
            let q = ((chul.isEmpty ? "" : chul + " ") + "당일 버스여행 예약")
            return "https://m.search.naver.com/search.naver?query=" + (q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+=?#"))) ?? "")
        }
        return ["bae": "https://island.theksa.co.kr/page/booking", "siwoe": "https://txbus.t-money.co.kr/main.do", "hanggong": "https://www.koreanair.com/booking/search", "hanggong_7c": "https://www.jejuair.net/ko/ibe/booking/Availability.do", "hanggong_lj": "https://www.jinair.com/booking/index", "hanggong_tw": "https://www.trinityairways.com/app/main", "hanggong_bx": "https://www.airbusan.com/content/individual/", "hanggong_rs": "https://flyairseoul.com/CW/ko/main.do", "hanggong_ze": "https://main.eastarjet.com/", "hanggong_we": "https://www.parataair.com/ko"][jong] ?? "https://www.kobus.co.kr/mrs/rotinf.do"
    }
    var ireum: String { jong.hasPrefix("hanggong") ? "비행기" : (["bae": "여객선", "siwoe": "시외버스", "yeyak": "예약", "yeohaeng": "여행"][jong] ?? "고속버스") }
    /// 2.516.14 할일장 55 영화관 회사와 예매 화면
    static func yeonghwagwan(_ ireum: String) -> (String, String)? {
        let n = ireum.uppercased().replacingOccurrences(of: " ", with: "")
        if n.contains("CGV") { return ("CGV", "https://m.cgv.co.kr/") }
        if n.contains("롯데시네마") { return ("롯데시네마", "https://www.lottecinema.co.kr/NLCMW/Ticketing") }
        if n.contains("메가박스") { return ("메가박스", "https://m.megabox.co.kr/") }
        return nil
    }
    /// 2.516.14 할일장 54 둘러보기에서 고르신 곳(chul 이름, dochak 주소) — 이름과 동네로 네이버 검색 화면을 열어 그곳의 네이버 예약을 찾음
    static func yeyakJuso(_ ireum: String, _ juso: String) -> String {
        if let k = yeonghwagwan(ireum) { return k.1 }   // 2.516.14 할일장 55 영화관은 그 회사 예매 화면을 말로 누르기로
        let t = juso.split(separator: " ").map(String.init)
        let dongne = t.count >= 3 ? t[1...2].joined(separator: " ") : juso
        let q = (ireum + " " + dongne).trimmingCharacters(in: .whitespaces)
        return "https://m.search.naver.com/search.naver?query=" + (q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+=?#"))) ?? "")
    }
    /// 2.504.0 (261213-I116) 공항 이름 → 노랑풍선 공항 부호·이름
    static let gonghang: [String: (String, String)] = ["김포": ("GMP", "김포"), "서울": ("GMP", "김포"), "인천": ("ICN", "인천"), "제주": ("CJU", "제주"), "김해": ("PUS", "부산"), "부산": ("PUS", "부산"),
        "청주": ("CJJ", "청주"), "대구": ("TAE", "대구"), "광주": ("KWJ", "광주"), "여수": ("RSU", "여수"), "울산": ("USN", "울산"), "포항": ("KPO", "포항"), "포항경주": ("KPO", "포항"),
        "사천": ("HIN", "사천"), "진주": ("HIN", "사천"), "양양": ("YNY", "양양"), "무안": ("MWX", "무안"), "원주": ("WJU", "원주"), "군산": ("KUV", "군산")]
    static func gonghangBuho(_ n: String) -> (String, String)? {
        let k = n.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "국제공항", with: "").replacingOccurrences(of: "공항", with: "")
        if let v = gonghang[k] { return v }
        return gonghang.first { k.hasPrefix($0.key) }?.value
    }
    static func ybJuso(_ chul: String, _ dochak: String, _ nal: String, _ maesu: Int = 1) -> String {
        guard let c = gonghangBuho(chul), let d = gonghangBuho(dochak) else { return "https://domfly.ybtour.co.kr/" }
        var u = URLComponents(string: "https://domfly.ybtour.co.kr/subIndexNew.lts")!
        u.queryItems = [URLQueryItem(name: "depdate0", value: nal), URLQueryItem(name: "dep0", value: c.0), URLQueryItem(name: "arr0", value: d.0),
                        URLQueryItem(name: "depDesc0", value: c.1), URLQueryItem(name: "arrDesc0", value: d.1), URLQueryItem(name: "trip", value: "OW"),
                        URLQueryItem(name: "adt", value: String(max(1, min(2, maesu)))), URLQueryItem(name: "chd", value: "0"), URLQueryItem(name: "inf", value: "0")]
        return u.url?.absoluteString ?? "https://domfly.ybtour.co.kr/"
    }
}

final class YemaeDoumi: NSObject, ObservableObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    static let shared = YemaeDoumi()

    /// 가장 최근에 말로 찾은 고속버스 결과(「17시 차 예매해 줘」에 씀)
    // 2.516.24 (이사장님 2027-01-01 21시 35분 「그래」) 고속버스 비회원 예매의 인증번호와 동의 — 고속버스 누리집에서만 씀
    private var injeungTtae: Date? = nil          // 인증번호를 문자로 보낸 때
    private var donguiDasi: String? = nil         // 동의가 풀려 다시 여쭙는 중(넣어 둔 값은 이어 갈 결제 방법)
    private var goreugiMajimak: (mal: String, ttae: Date)? = nil
    // 2.516.25 (이사장님 2027-01-01 23시 57분 「다양한 경우의 수를 모두 통틀어서」) 고속버스 예매의 갈림길 — 고속버스에서만 씀
    private var gosokWeb: WKWebView?              // 다른 화면에 다녀오셔도 하던 예매가 처음으로 돌아가지 않게 붙들어 둠
    @Published var gosokMureum: GosokMureum = .eopseum
    private var gosokGyeolje = ""                 // 고르신 결제(네이버페이·토스페이)
    private var gosokGyeoljeTtae: Date?           // 결제 창을 연 때(돈이 나갔을 수 있음)
    private var gosokCheoeum = 0                  // 첫 화면이 열린 횟수
    private var gosokDasi = false                 // 처음부터 다시 하기를 고르심
    private var gosokBeon = 0                     // 새 단계가 올 때마다 늘림(멈춤 살피기)
    private var gosokBanjjok: (su: String, ttae: Date)?   // 인증번호를 나누어 말씀하신 앞쪽
    private var gosokJeonsongSilpae: Date?
    private var gosokJariAllimTtae: Date?   // 고르신 자리가 먼저 나가 누리집이 알린 때
    private var gosokJariDaeum = 0
    private var gosokDolaTtae = Date.distantPast   // 예매 화면으로 돌아오신 때(화면이 다시 붙기까지)
    enum GosokMureum { case eopseum, cheoeum, iljeong, chang, hwagin, imi }
    var injeungGidarim: Bool { chapyeon?.jong == "gosok" && injeungTtae != nil }
    var majimakChatgi: (chulK: String, chul: String, dochakK: String, dochak: String, nal: String, sigan: [String], jong: String)? { didSet { majimakTtae = Date() } }
    /// 2.504.0(261213) 마지막으로 차편을 찾은 때(20분 안이면 시각만 말씀하셔도 예매로)
    var majimakTtae = Date.distantPast

    @Published var chapyeon: YemaeChapyeon? { didSet { if chapyeon == nil, gosokWeb != nil { gosokBiugi() }; if chapyeon == nil || oldValue != nil { YbGyeolje.shared.dakhim(); TxGyeolje.shared.dakhim() } } }   // 2.516.25
    @Published var allim = ""
    @Published var binjari: [Int] = []
    @Published var jariDangye = false
    @Published var jikjeop = false
    @Published var dongui = false        // 여객선 여정 안내·비행기 비회원 동의 — 이용자가 듣고 「동의하고 다음」
    @Published var gari: [String] = []   // 누리집 갈림길(비행기 회원으로 진행·비회원으로 진행) — 이용자가 고름
    /// 말로 찾은 비행기 시각마다 항공사(「6시 30분 비행기 예매해 줘」 때 대한항공 편인지 봄)
    var hanggongHoesa: [String: [String]] = [:]
    @Published var hwagin: String?       // 직접 답하실 누리집 확인 창
    /// 2.504.0 (이사장님 2026-12-11 13시 39분 「1」) 운임·자리를 고른 뒤 닫으면 일정에 넣을지 여쭘
    @Published var iljeongMureum = false
    /// 2.504.0 (이사장님 2026-12-12 12시 13분 「1」 — 신분증·카드는 폰 안 금고에, 예매 때 여쭌 뒤 채움) 탑승객 칸 화면에서 「내 정보로 채울까요?」를 여쭌 때
    @Published var seungaekMureum = false
    private var doDal = false
    /// 2.504.0 (이사장님 2026-12-11 14시 4분 「1」 보완 1 로그인 유지) 로그인 화면 첫 안내 때 한 번만 덧붙임
    private var loginTip = false
    private var hwaginKkeut: ((Bool) -> Void)?
    private var jadong = true
    private var daebon = ""
    /// 2.504.0 (이사장님 12-12 「1」) 누리집 공통 탑승객 칸 채우기(yemae_chaeum.js) — 대본 앞에 붙여 넣음
    private var chaeumDaebon = ""
    weak var web: WKWebView?
    private var gosokKkeojimBatgi = false   // 2.516.25 화면 꺼짐을 길눈이 맡는 것은 고속버스 본 화면뿐
    override func responds(to s: Selector!) -> Bool {
        if let s = s, s == Selector(("webViewWebContentProcessDidTerminate:")) { return gosokKkeojimBatgi }
        return super.responds(to: s)
    }
    func butigi(_ w: WKWebView) { gosokKkeojimBatgi = chapyeon?.jong == "gosok"; w.navigationDelegate = self; gosokKkeojimBatgi = false }
    /// 2.504.0 (261217-I121, 이사장님 12-17 14시 19분 「예매를 해주는거지」) 누리집이 결제용으로 띄우는 새 창(네이버페이·토스페이) — 전에는 열리지 않아 결제까지 갈 수 없었음. 이 창에는 대본을 넣지 않음
    @Published var gyeoljeJul: [WKWebView] = []   // 새 창이 또 새 창(카드사 확인)을 띄우면 차례로 쌓음
    var gyeoljeWeb: WKWebView? { gyeoljeJul.last }
    /// 2.504.0 (261213-I110, 이사장님 15시 53분·56분 「1」) 항공사 창을 연 뒤 길눈이 채우는 동안 — 「만지지 마시고 기다려 주세요」, 가운데 음 1초마다, 손이 닿아도 받지 않음
    @Published var gidarim = false
    private var gidarimTimer: Timer?
    private var gidarimBun = 0
    /// 이용자 차례인 화면(로그인 등) — 이 화면에서는 대본이 「진행」을 보내도 다시 막지 않음(새 화면이 열려야 풂)
    private var isyongjaCharye = false
    /// 이용자 차례가 된 단계(고르기·동의·직접·자리·탑승객·결제·없음) — 여기서 기다림을 끝냄
    static let isyongjaDangye: Set<String> = ["goreugi", "dongui", "jikjeop", "jari", "jari_an", "seungaek_yocheong", "gyeolje", "eopseum", "allim"]   // 2.504.0 (261213-I119) allim: 누리집 안내 창

    // MARK: 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 하나씩 고르는 화면
    ///   물음 하나와 고를 것만 한 줄에 하나씩 — 위아래로 쓸면 하나씩 읽고 두 번 두드리면 정해짐. 판매처 화면은 뒤에 숨김
    struct GoreugiPan {
        let jemok: String; let mureum: String; let gari: [String]
        let mokrok: Bool              // 비행기 목록 — 번호·항공사·시각 말은 찾은 결과 고르기가 받음
        let goreum: (Int) -> Void; let dwiro: (() -> Void)?
    }
    @Published var pan: GoreugiPan?
    /// 판매처 화면에서 온 고르기의 이름(할인·약관·마지막 확인)과 앞으로 돌아갈 수 있는지
    @Published var jemok = ""
    @Published var dwiIt = false
    /// 판매처 화면을 보일지 — 직접 하셔야 할 때와 결제 때만
    @Published var nurijipBoim = true
    var gandan: Bool { pan != nil || (chapyeon?.jong == "hanggong_yb" && !nurijipBoim && hwagin == nil && gyeoljeJul.isEmpty && !iljeongMureum && !seungaekMureum) }

    func panYeolgi(_ p: GoreugiPan, mal: String? = nil) {
        let saero = pan == nil
        pan = p
        Girok.shared.namgi("yemae_pan", ["jemok": p.jemok, "su": p.gari.count])
        if saero {
            TabGil.shared.tab = 0
            GilGil.shared.cheotHwamyeon()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { if self.pan != nil { GilGil.shared.path.append(GilHwamyeon.yemae) } }
        }
        if let m = mal { MalHagi.shared.nujeunDap(m, true) }
    }
    func panGol(_ i: Int) {
        guard let p = pan, i >= 0, i < p.gari.count else { return }
        pan = nil
        Girok.shared.namgi("yemae_pan_gol", ["jemok": p.jemok, "n": i + 1])
        p.goreum(i)
    }
    /// 다시 듣기
    func dasiDeutgi() {
        if let p = pan { MalHagi.shared.nujeunDap(YemaeDoumi.panMal(p), true) } else if !allim.isEmpty { MalHagi.shared.nujeunDap(allim, true) }
    }
    static func panMal(_ p: GoreugiPan) -> String {
        p.mureum + " " + p.gari.prefix(5).enumerated().map { "\($0.offset + 1)번 \($0.element)" }.joined(separator: ". ") + "." + (p.gari.count > 5 ? " 모두 \(p.gari.count)개입니다. 나머지는 화면에서 들으실 수 있습니다." : "")
    }
    func dwiroGagi() {
        if let p = pan { guard let f = p.dwiro else { return }; pan = nil; f(); return }
        guard dwiIt else { return }
        gari = []; dwiIt = false
        Girok.shared.namgi("yemae_dwiro", ["jemok": jemok])
        gidarimSijak("앞으로 돌아갑니다.")
        web?.evaluateJavaScript("window.gilnunDwiro && window.gilnunDwiro()", completionHandler: nil)
    }
    func geumanDugi(_ mal: String? = nil) {
        if YbGyeolje.shared.gidarimJung || TxGyeolje.shared.gidarimJung { SoriEngine.shared.kkokMal("결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return }   // 2.516.25 결제 도중에 닫으면 결과를 모르게 됨
        Girok.shared.namgi("yemae_geuman", ["jemok": pan?.jemok ?? jemok])
        let yeyak = chapyeon?.jong == "yeyak" || chapyeon?.jong == "yeohaeng"
        pan = nil; doDal = false
        if chapyeon != nil { saeroDakgi() } else { GilGil.shared.cheotHwamyeon() }
        #if targetEnvironment(simulator)
        NSLog("SIHUM 알림: \(mal ?? "그만두었습니다")")
        #endif
        SoriEngine.shared.kkokMal(mal ?? (yeyak ? "예약을 그만두었습니다." : "예매를 그만두었습니다."))
    }

    /// 고르신 비행기 — 좌석 종류가 둘 넘으면 좌석 종류를 고르신 뒤에 예매를 엶
    func pyeonYeolgi(_ x: JosaPyeon) {
        let hj = HanggongJosa.shared
        let l = hj.seokJong(x)
        let i = "\(x.hoesa) \(HanggongJosa.siganMal(x.sigan))"
        let yeolgi: (JosaPyeon) -> Void = { y in
            YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "", chul: hj.chul, dochakK: "", dochak: hj.dochak, nal: hj.nal, sigan: y.sigan, jong: y.jong, hoesa: y.hoesa, pm: y.pm, unim: y.unim, won: y.won))
        }
        guard l.count > 1 else { pan = nil; yeolgi(x); return }
        let p = GoreugiPan(jemok: "좌석 종류", mureum: "\(i) 비행기를 골랐습니다. 좌석 종류를 골라 주십시오.",
                           gari: l.map { "\($0.unim.isEmpty ? "일반" : $0.unim), \(HanggongJosa.wonMal($0.won))" + ($0.seok != nil ? ", \($0.seok!)석 남음" : "") },
                           mokrok: false, goreum: { n in yeolgi(l[n]) }, dwiro: { hj.pyeonPan(); YemaeDoumi.shared.dasiDeutgi() })
        panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    /// 2.516.14 할일장 51 (이사장님 12-28 16시 16분 「혼자 가는지, 동행인 즉 안내자나 활동지원사가 있는지, 그 사람 표까지 예매를 하는지를 물어보는 맨트」) 비행기는 처음에 한 번 여쭘
    private var dongbanMureun = false
    func sijak(_ c: YemaeChapyeon) {
        guard GineungPan.shared.doena("yemae") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 열지 않음
        if c.jong == "siwoe", !dongbanMureun {   // 2.516.25 할일장 304 시외버스도 동행인 표까지 — 이름 없이 두 장만 삼
            let mal = "혼자 가십니까? 안내자나 활동지원사가 함께 가시면 두 분 표를 함께 예매합니다. 1번 혼자 갑니다. 2번 동행인과 함께 갑니다."
            panYeolgi(GoreugiPan(jemok: "동행인", mureum: mal, gari: ["혼자 갑니다", "동행인과 함께 갑니다"], mokrok: false, goreum: { [weak self] i in
                var c2 = c; c2.maesu = i == 1 ? 2 : 1
                Girok.shared.namgi("yemae_dongban", ["maesu": c2.maesu])
                self?.dongbanMureun = true
                self?.sijak(c2)
            }, dwiro: nil), mal: mal)
            return
        }
        if c.jong == "hanggong_yb", !dongbanMureun {
            let dn = Seoryuham.jeokeun("dongban_ireum").trimmingCharacters(in: .whitespaces)
            let mal = "혼자 가십니까? 안내자나 활동지원사가 함께 가시면 그분 표도 함께 예매합니다." + (dn.isEmpty ? "" : " 적어 두신 동행인은 \(dn)님입니다.") + " 1번 혼자 갑니다. 2번 동행인과 함께 갑니다."
            panYeolgi(GoreugiPan(jemok: "동행인", mureum: mal, gari: ["혼자 갑니다", "동행인과 함께 갑니다"], mokrok: false, goreum: { [weak self] i in
                guard let self = self else { return }
                var c2 = c
                if i == 1 {
                    if dn.isEmpty || Seoryuham.jeokeun("dongban_saengil").filter({ $0.isNumber }).count != 8 {
                        SoriEngine.shared.kkokMal("동행인의 이름과 생년월일이 적혀 있지 않아 이번에는 한 분 표로 예매합니다. 설정의 내 서류 보관함, 적어 두기에 동행인 이름, 생년월일, 성별을 적어 두시면 다음부터 함께 예매합니다.")
                    } else { c2.maesu = 2 }
                }
                Girok.shared.namgi("yemae_dongban", ["maesu": c2.maesu])
                self.dongbanMureun = true
                self.sijak(c2)
            }, dwiro: nil), mal: mal)
            return
        }
        dongbanMureun = false
        pan = nil; jemok = ""; dwiIt = false; nurijipBoim = c.jong != "hanggong_yb"
        injeungTtae = nil; donguiDasi = nil; goreugiMajimak = nil   // 2.516.24
        gosokBiugi()
        chapyeon = c; allim = "\(c.ireum) 예매 화면을 엽니다."; binjari = []; jariDangye = false; jikjeop = false; dongui = false; gari = []; jadong = true; hwagin = nil; iljeongMureum = false; doDal = false; loginTip = false; seungaekMureum = false; gyeoljeJul = []
        Girok.shared.namgi("yemae_doumi_sijak", ["chul": c.chul, "dochak": c.dochak, "sigan": c.sigan, "jong": c.jong])   // 2.504.0 (261213-I110) 항공사별 단계표를 위해 종류도
        gidarimKkeut()
        if c.jong == "yeohaeng" {
            allim = "여행 상품을 찾습니다."
            gidarimSijak((c.chul.isEmpty ? "" : "\(c.chul) ") + "여행 상품을 찾는 동안 화면을 만지지 마시고 기다려 주세요.")
        } else if c.jong == "yeyak" {
            allim = "\(c.chul) 예약 화면을 엽니다."
            gidarimSijak("\(c.chul) 예약 창을 열었습니다. 길눈이 " + (YemaeChapyeon.yeonghwagwan(c.chul) != nil ? "예매 화면을 여는" : "네이버 예약을 찾는") + " 동안 화면을 만지지 마시고 기다려 주세요.")
        } else if c.jong.hasPrefix("hanggong") {
            gidarimSijak("창을 열었습니다. 화면을 만지지 마시고 기다려 주세요.")
        } else {
            gidarimSijak("\(c.chul)에서 \(c.dochak) 가는 " + (c.sigan.isEmpty ? "" : "\(c.sigan) ") + "\(c.ireum) 예매 창을 엽니다. 길눈이 " + (c.jong == "bae" ? "배편과 객실까지" : "차편과 자리까지") + " 채우는 동안 화면을 만지지 마시고 기다려 주세요.")   // 2.504.0 (261213-I117)
        }
        TabGil.shared.tab = 0
        GilGil.shared.cheotHwamyeon()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.yemae) }
        if c.jong == "gosok" { gosokJikigi(40) }   // 2.516.25
        Task {
            #if targetEnvironment(simulator)
            if c.jong == "siwoe", let n = ProcessInfo.processInfo.environment["SIHUM_TX_DAEBON"], let u = URL(string: n), let (d, _) = try? await URLSession.shared.data(from: u), let s = String(data: d, encoding: .utf8) {
                await MainActor.run { self.daebon = s; if let w = self.web { self.neoki(w) } }
                return
            }
            #endif
            if let d = try? await Tongsin.shared.getSae(c.daebon, [:]), let s = String(data: d, encoding: .utf8) {
                await MainActor.run { self.daebon = s; if let w = self.web { self.neoki(w) } }
            }
            let pilyo = await MainActor.run { self.chaeumDaebon.isEmpty }
            if pilyo, let d = try? await Tongsin.shared.getSae("yemae_chaeum.js", [:]), let s = String(data: d, encoding: .utf8) {
                await MainActor.run { self.chaeumDaebon = s; if let w = self.web { self.neoki(w) } }
            }
        }
    }

    /// 2.504.0 (261213-I110) 기다림 시작 — 말이 끝날 즈음(4초 뒤)부터 가운데 음(솔)을 1초마다, 2분이 지나도 이용자 차례가 오지 않으면 풀고 알림
    /// 2.504.0 (261213-I112, 이사장님 16시 「매 순간 기다려야 하는 때에는 같은 방법으로」) 처음 창을 열 때뿐 아니라 길눈이 다시 일을 할 때마다(고르기·동의·자리·내 정보 채우기 뒤, 다음 화면에서 대본이 다시 움직일 때) 같은 말·음·손 막기
    private func gidarimSijak(_ mal: String = "화면을 만지지 마시고 기다려 주세요.") {
        guard chapyeon != nil, !gidarim else { return }   // 2.504.0 (261213-I117, 이사장님 20시 48분) 버스·배도 비행기처럼 기다림 말·음·손 막기
        isyongjaCharye = false
        gidarim = true; gidarimBun += 1
        let my = gidarimBun
        web?.isUserInteractionEnabled = false
        SoriEngine.shared.kkokMal(mal)
        DispatchQueue.main.asyncAfter(deadline: .now() + (mal.count > 20 ? 4 : 2.5)) { [weak self] in
            guard let self = self, self.gidarim, self.gidarimBun == my else { return }
            self.gidarimTimer?.invalidate()
            self.gidarimTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                guard let self = self, self.gidarim else { return }
                SoriEngine.shared.sori(.josaDan(4))
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 120) { [weak self] in
            guard let self = self, self.gidarim, self.gidarimBun == my else { return }
            Girok.shared.namgi("yemae_gidarim_sigan", ["jong": self.chapyeon?.jong ?? ""])
            self.gidarimKkeut()
            SoriEngine.shared.kkokMal("길눈이 더 진행하지 못했습니다. 이제 화면을 직접 쓰셔도 됩니다.")
        }
    }

    /// 2.504.0 (261213-I110) 기다림 끝 — 음을 멈추고 화면을 다시 받음
    func gidarimKkeut() {
        gidarimTimer?.invalidate(); gidarimTimer = nil
        if gidarim { gidarim = false; gidarimBun += 1 }
        web?.isUserInteractionEnabled = true
    }

    /// 누리집 화면마다 값과 대본을 넣음
    private func neoki(_ w: WKWebView) {
        guard let c = chapyeon, !daebon.isEmpty else { return }
        let p: [String: Any] = ["chul_k": c.chulK, "chul": c.chul, "dochak_k": c.dochakK, "dochak": c.dochak, "nal": c.nal, "sigan": c.sigan, "maesu": String(c.maesu),
                                "hoesa": c.hoesa, "pm": c.pm, "unim": c.unim, "won": c.won, "jangae": Seoryuham.jeokeun("jangae"), "goreugi": Seoryuham.hanaSsikGoreugi ? 1 : 0, "gwanggo": Seoryuham.gwanggoBatgi ? "1" : "0", "txg": c.jong == "siwoe" ? "1" : ""]   // 2.516.14 할일장 51 처음 값은 일사천리(결제 화면에서만 멈춤)   // 2.504.0 (261213-I116) 노랑풍선 — 고르신 편·장애 정도
        guard let pd = try? JSONSerialization.data(withJSONObject: p), let ps = String(data: pd, encoding: .utf8) else { return }
        // 2.512.0 (261220) 누리집이 아직 열리지 않은 빈 화면에서 대본이 먼저 돌아 「여기부터는 직접 해 주십시오」로 멈추던 것 — 누리집이 열린 뒤에만
        w.evaluateJavaScript("if (/^http/.test(location.protocol)) {\nwindow.GILNUN_P = \(ps);\n" + chaeumDaebon + "\n" + daebon + "\n}", completionHandler: nil)
        if c.jong == "gosok" { w.evaluateJavaScript(YemaeDoumi.kobusInjeungJs, completionHandler: nil) }   // 2.516.24
    }

    /// 2.516.24 고속버스 비회원 화면에서만 — 말씀하신 인증번호 넣기, 번호 다시 받기, 동의가 켜져 있는지 보기·표시하기
    static let kobusInjeungJs = """
    (function () {
    if (!/stplcfmpym/i.test(location.pathname) || window.gnInjeungNeo) return;
    var K = function (i) { return document.getElementById(i); }, nureun = 0, A = ['agree1', 'agree2', 'agree3', 'agree4'];
    document.addEventListener('click', function (e) { if (e.target.closest && e.target.closest('.last_check')) nureun = Date.now(); }, true);
    var neo = function (e, v) { e.value = v; ['input', 'keyup', 'change', 'blur'].forEach(function (k) { e.dispatchEvent(new Event(k, { bubbles: true })); }); };
    var dwem = function () { return (K('nonMbrsAuthYn') || {}).value === 'Y'; };
    window.gnInjeungNeo = function (v) {
    var e = K('nonMbrsAuthNo'), t = Date.now(); if (dwem()) return 'imi'; if (!e) return 'eopseum'; neo(e, v);
    setTimeout(function () { var b = document.querySelector('.last_check'); if (nureun < t && !dwem() && b) b.click(); }, 1500); return 'dwem'; };
    window.gnInjeungDasi = function () {
    if (dwem()) return 'imi'; if (!window.gilnunDongui) return 'eopseum'; var e = K('nonMbrsAuthNo'); if (e) e.value = ''; window.gilnunDongui(); return 'dwem'; };
    window.gnDonguiBom = function () { return A.every(function (i) { return K(i) && K(i).checked; }); };
    window.gnGyeolje = function (j) {
    var g = K('payType6'), p = K(j === 'naver' ? 'payNaver' : 'payToss'), b = K('stplCfmBtn'); if (!dwem()) return 'injeung'; if (!window.gnDonguiBom()) return 'dongui';
    if (!g || !p || !b) return 'kan'; if (!g.checked) g.click(); if (!p.checked) p.click(); if (!g.checked || !p.checked) return 'kan'; setTimeout(function () { b.click(); }, 100); return 'dwem'; };
    window.gnDon = function () { var m = /총\\s*결제금액\\s*([\\d,]+)\\s*원/.exec((document.body.textContent || '').replace(/\\s+/g, ' ')); return m ? m[1] + '원' : ''; };
    window.gnDwem = dwem;
    window.gnDonguiPyo = function () { A.forEach(function (i) { var e = K(i); if (e && !e.checked) e.click(); }); return window.gnDonguiBom(); };
    })();
    """

    /// 2.516.24 말씀하신 인증번호 여섯 자리를 넣음
    func injeungNeoki(_ beonho: String) {
        web?.evaluateJavaScript("window.gnInjeungNeo ? window.gnInjeungNeo('\(beonho)') : 'eopseum'") { r, _ in
            let g = (r as? String) ?? "eopseum"
            Girok.shared.namgi("yemae_injeung", ["neoki": g])
            if g == "eopseum" { MalHagi.shared.nujeunDap("인증번호 칸을 찾지 못했습니다. 화면에서 직접 넣어 주십시오.", false) }
            else if g == "imi" { MalHagi.shared.nujeunDap("인증은 이미 되었습니다.", false) }
        }
    }

    /// 2.516.24 「다시 보내 줘」 — 새 인증번호 받기
    func injeungDasi() {
        web?.evaluateJavaScript("window.gnInjeungDasi ? window.gnInjeungDasi() : 'eopseum'") { r, _ in
            let g = (r as? String) ?? "eopseum"
            Girok.shared.namgi("yemae_injeung", ["dasi": g])
            if g != "dwem" { MalHagi.shared.nujeunDap(g == "imi" ? "인증은 이미 되었습니다." : "인증번호를 다시 보내지 못했습니다. 화면에서 인증번호 발송을 눌러 주십시오.", false) }
        }
    }

    /// 2.516.24 결제 앞에서 약관 동의가 풀려 있을 때 — 멋대로 켜지 않고 다시 여쭘
    private func donguiDasiMutgi(_ ieo: String) {
        donguiDasi = ieo
        gidarimKkeut(); isyongjaCharye = true
        gari = []; dongui = true; nurijipBoim = true
        let m = "약관 동의가 풀려 있어 결제로 넘어가지 못합니다. 서비스 이용약관, 운송약관, 개인정보 수집과 이용, 개인정보를 터미널과 고속버스 회사에 주는 것, 네 가지입니다. 1번 동의, 2번 동의 안 함. 번호로 말씀해 주십시오."
        allim = m
        Girok.shared.namgi("yemae_dongui_dasi", ["ieo": ieo])
        MalHagi.shared.nujeunDap(m, true)
    }

    func jariGoreugi(_ n: Int) {
        gidarimSijak()
        web?.evaluateJavaScript("window.gilnunJari && window.gilnunJari([\(n)])", completionHandler: nil)
    }

    func gilGoreugi(_ t: String) {
        // 2.516.24 고속버스 결제 방법을 고르셨을 때 — 동의가 켜져 있는지 먼저 봄
        if chapyeon?.jong == "gosok", t.hasSuffix("로 결제") || t == "결제하지 않기" { gosokGyeoljeHagi(t); return }   // 2.516.25
        if chapyeon?.jong == "hanggong_yb", YbGyeolje.shared.golIreum(t) { return }   // 2.516.25
        if chapyeon?.jong == "siwoe", TxGyeolje.shared.golIreum(t) { return }   // 2.516.25
        gilGoreugiHagi(t)
    }

    private func gilGoreugiHagi(_ t: String) {
        gari = []
        Girok.shared.namgi("yemae_goreum", ["gol": t, "jong": chapyeon?.jong ?? ""])   // 2.504.0 (261213-I115) 고르신 단추를 기록에
        if chapyeon?.jong == "hanggong_7c" && t.contains("비회원") {
            // 2.504.0 (261213-I115, 이사장님 16시 51분 「1」) 제주항공 비회원은 그림 보안문자가 있어 화면낭독기로 할 수 없음 — 기다리게 하지 않고 알림(12-13 16시 32분 2분 기다림)
            SoriEngine.shared.kkokMal("제주항공 비회원 로그인은 그림으로 된 보안문자가 있어 화면낭독기로 하실 수 없습니다. 카카오나 네이버 간편 로그인으로 하십시오.")
        } else if t == "결제하기" {
            // 2.504.0 (261213-I116) 이용자가 고르신 결제하기 — 다음은 결제 화면(이용자 차례)이라 화면을 막지 않음
            isyongjaCharye = true
        } else {
            gidarimSijak()
        }
        let q = t.replacingOccurrences(of: "'", with: "")
        web?.evaluateJavaScript("window.gilnunGoreugi && window.gilnunGoreugi('\(q)')", completionHandler: nil)
    }

    /// 2.504.0 내 서류 보관함 「적어 두기」에 적어 둔 것(이 폰 안 키체인) — 이름·생년월일이 있어야 채움
    static func naJeongbo() -> [String: String] {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["SIHUM_TX"] != nil { return ["ireum": "홍길동", "saengil": "19700101", "yeonrak": "010-1234-5678"] }
        if ProcessInfo.processInfo.environment["SIHUM_KOBUS"] != nil { return ["ireum": "홍길동", "saengil": "19900101", "yeonrak": "01000000000"] }   // 말 시험에서만(지어낸 값)
        #endif
        var o: [String: String] = [:]
        for (k, _) in Seoryuham.jeokgi { let v = Seoryuham.jeokeun(k).trimmingCharacters(in: .whitespaces); if !v.isEmpty { o[k] = v } }
        return o
    }

    static func seungaekMal() -> String {
        let o = naJeongbo()
        guard let ir = o["ireum"], o["saengil"] != nil else {
            return "탑승객 칸을 길눈이 채우려면 설정의 내 서류 보관함, 적어 두기에 이름, 생년월일, 성별, 연락처, 이메일을 한 번 적어 두십시오. 지금은 직접 넣으십시오."
        }
        let it = [("saengil", "생년월일"), ("seongbyeol", "성별"), ("yeonrak", "연락처"), ("imeil", "이메일")].filter { o[$0.0] != nil }.map { $0.1 }
        return "내 서류 보관함에 적어 두신 \(ir)님의 \(it.joined(separator: ", "))로 탑승객 칸을 채울까요? 채우시려면 내 정보로 채우기, 아니면 직접 넣기를 누르십시오."
    }

    /// 2.504.0 이용자가 「내 정보로 채우기」를 누르신 때만 누리집에 넘김(넘긴 값은 기록에 남기지 않음)
    func seungaekChaeugi() {
        seungaekMureum = false
        let o = YemaeDoumi.naJeongbo()
        guard o["ireum"] != nil, let d = try? JSONSerialization.data(withJSONObject: o), let js = String(data: d, encoding: .utf8) else {
            SoriEngine.shared.kkokMal(YemaeDoumi.seungaekMal()); return
        }
        Girok.shared.namgi("yemae_seungaek", ["kan": o.count])
        gidarimSijak()
        web?.evaluateJavaScript("window.gilnunSeungaek && window.gilnunSeungaek(\(js))", completionHandler: nil)
    }

    func seungaekJikjeop() {
        seungaekMureum = false
        SoriEngine.shared.kkokMal("탑승객 정보를 직접 넣으십시오.")
        web?.evaluateJavaScript("window.gilnunSeungaek && window.gilnunSeungaek(null)", completionHandler: nil)   // 대본이 다음 물음(할인 등)으로
    }

    /// 2.504.0 결제 화면 안내 — 카드 번호를 외우지 않아도 되게 간편결제로
    static let GYEOLJE_TIP = "결제는 카카오페이, 네이버페이, 토스페이, 삼성페이 같은 간편결제를 고르시면 그 앱이 열려 지문이나 얼굴, 비밀번호 여섯 자리로 본인 승인만 하시면 됩니다. 카드 번호를 외우실 필요가 없습니다. 길눈은 카드 번호를 보지 않습니다."

    func donguiHagi() {
        dongui = false
        // 2.516.24 풀린 동의를 다시 표시 — 인증번호를 또 보내지 않고 네 가지만 켠 뒤 하시던 결제로
        if let ieo = donguiDasi, let w = web {
            donguiDasi = nil
            w.evaluateJavaScript("window.gnDonguiPyo ? window.gnDonguiPyo() : false") { [weak self] r, _ in
                guard let self = self else { return }
                guard (r as? Bool) == true else { SoriEngine.shared.kkokMal("동의를 표시하지 못했습니다. 화면에서 직접 골라 주십시오."); return }
                if ieo.isEmpty { self.gosokGyeoljeMutgi("네 가지에 동의로 표시했습니다. ") } else { self.gosokGyeoljeHagi(ieo) }
            }
            return
        }
        gidarimSijak()
        web?.evaluateJavaScript("window.gilnunDongui && window.gilnunDongui()", completionHandler: nil)
    }

    func dakgi() {
        if YbGyeolje.shared.gidarimJung || TxGyeolje.shared.gidarimJung { SoriEngine.shared.kkokMal("결제 결과를 기다리고 있습니다. 창을 닫지 마시고 잠시만 기다려 주십시오."); return }   // 2.516.25 결제 도중에 닫으면 결과를 모르게 됨
        if chapyeon?.jong == "gosok", gosokMureum != .iljeong { doDal = false }   // 2.516.25 예매가 끝나지 않았는데 일정에 넣을지 여쭙지 않음
        if doDal && !iljeongMureum && chapyeon != nil {
            iljeongMureum = true
            SoriEngine.shared.kkokMal("예매를 마치셨으면 일정에 넣기를 누르십시오. 전날 저녁과 출발 두 시간 전에 알려 드리고, 떠나실 시각에 탈 곳까지 길 안내를 여쭙니다. 넣지 않으시려면 넣지 않고 닫기를 누르십시오.")
            return
        }
        gidarimKkeut()
        chapyeon = nil; web = nil; gyeoljeJul = []; iljeongMureum = false; doDal = false
        GilGil.shared.cheotHwamyeon()
    }

    /// 2.509.0 (261219, 이사장님 22시 51분 시험) 새 표를 찾기 시작하면 앞서 열어 둔 예매 창을 닫음 — 부산 편을 고르신 「2번」을 열려 있던 제주 예매가 받은 일
    func saeroDakgi() {
        guard chapyeon != nil else { return }
        Girok.shared.namgi("yemae_saero_dakgi", [:])
        gidarimKkeut()
        chapyeon = nil; web = nil; gyeoljeJul = []; iljeongMureum = false; doDal = false; gari = []; dongui = false; jariDangye = false; seungaekMureum = false
        GilGil.shared.cheotHwamyeon()
    }

    /// 탈 곳 이름 — 길 찾기가 알아듣게(공항·터미널·여객선터미널)
    static func talGot(_ c: YemaeChapyeon) -> String {
        let n = c.chul.trimmingCharacters(in: .whitespaces)
        if c.jong.hasPrefix("hanggong") { return n.hasSuffix("공항") ? n : n + "공항" }
        if c.jong == "bae" { return n.contains("터미널") ? n : n + " 여객선터미널" }
        return n.contains("터미널") ? n : n + " 터미널"
    }

    /// 예매한 편을 일정에 넣고 닫음
    func iljeongNeoki() {
        guard let c = chapyeon else { dakgi(); return }
        let fm = DateFormatter()
        fm.locale = Locale(identifier: "ko_KR")
        fm.dateFormat = "yyyyMMddHH:mm"
        guard let t = fm.date(from: c.nal + c.sigan) else { SoriEngine.shared.kkokMal("출발 날짜와 시각을 알 수 없어 일정에 넣지 못했습니다."); return }
        let got0 = YemaeDoumi.talGot(c)
        let yb = c.jong == "bae" ? 40 : (c.jong.hasPrefix("hanggong") ? 60 : 20)
        // 2.504.0 (이사장님 12-12 「1」) 비행기·배는 신분증이 있어야 타므로 알림 제목에 챙길 것을 붙임
        let jemok = "\(c.sigan) \(c.ireum) \(c.chul)에서 \(c.dochak)" + (c.jong.hasPrefix("hanggong") || c.jong == "bae" ? " — 신분증·복지카드 챙기기" : "")
        let hagi = { (got: String, dowum: String) in
            if Iljeong.shared.yemaeNeoki(jemok: jemok, jangso: got, sijak: t, yeoyu: yb, dowum: dowum) {
                SoriEngine.shared.kkokMal("일정에 넣었습니다. 전날 저녁 7시와 출발 두 시간 전에 알려 드리고, \(got)에 \(yb)분 먼저 닿게 떠나실 시각에 길 안내를 여쭙니다.")
            } else {
                SoriEngine.shared.kkokMal("일정에 넣지 못했습니다. 아이폰 설정의 길눈에서 캘린더 허락이 전체 접근인지 확인해 주십시오.")
            }
            self.iljeongMureum = true
            self.dakgi()
        }
        SoriEngine.shared.kkokMal("\(got0) 자리와 안내 전화를 찾아 일정에 넣습니다.")
        Task {
            let (got, dowum) = await YemaeDoumi.talGotChatgi(c, got0)
            await MainActor.run {
                if Iljeong.shared.heorak { hagi(got, dowum) } else { Iljeong.shared.heorakCheong { _ in hagi(got, dowum) } }
            }
        }
    }

    /// 탈 곳을 길 찾기로 찾아 정확한 이름으로 바꾸고, 도착해 도움을 청할 전화를 붙임 —
    ///   공항은 공식 안내(인천공항 대표번호 1577-2600 인천공항 누리집, 그 밖은 한국공항공사 공항 종합안내 1661-2626 김포공항 안내서),
    ///   터미널은 둘레 찾기에 나오는 그 터미널 전화
    static func talGotChatgi(_ c: YemaeChapyeon, _ got0: String) async -> (String, String) {
        if c.jong.hasPrefix("hanggong") {
            return (got0, got0.contains("인천") ? "인천공항 대표번호 1577-2600" : "한국공항공사 공항 종합안내 1661-2626")
        }
        guard let l = await Chatgi.jangso(got0), !l.isEmpty else { return (got0, "") }
        let j = l.first(where: { $0.ireum.contains("터미널") && !$0.ireum.contains("화장실") }) ?? l[0]
        if let p = await Chatgi.anaeJeonhwa(j.ireum, j.lat, j.lon) { return (p.0, "\(p.0) \(p.1)") }
        return (j.ireum, "")
    }

    // MARK: 대본이 보내는 말
    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
        guard m.webView === web else { return }   // 결제 창이 보내는 말은 받지 않음
        guard let s = m.body as? String, let d = s.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
        let dangye = (o["dangye"] as? String) ?? ""
        let mal = (o["mal"] as? String) ?? ""
        // 2.516.14 할일장 54 네이버 예약 — 화면 짜임(단추·칸 이름만, 값은 대본이 뺌)은 기록으로만, 전화로 잇기·그만두기
        if dangye == "jjaim" {
            var d: [String: Any] = ["jong": chapyeon?.jong ?? ""]
            if let j = o["jjaim"] as? [String: Any] { for (k, v) in j { d[k] = "\(v)".prefix(3500).description } }
            Girok.shared.namgi("yeyak_jjaim", d); return
        }
        if dangye == "jeonhwa" || dangye == "geuman" {
            DispatchQueue.main.async {
                let b = (self.chapyeon?.pm ?? "").filter { $0.isNumber }
                // 2.516.17 (할일장 대클 67, 이사장님 12-29 16시 10분) 전화로 잇기 — 할 말을 들려 드리고 말이 끝난 뒤 걸며, 통화 확인 창 소리를 명령으로 듣지 않게
                if dangye == "jeonhwa", let c = self.chapyeon { YeyakDoumi.jeonhwaGeolgi(c.chul, b, YeyakDoumi.halMal(c)) }
                else { self.geumanDugi(nil) }
            }
            return
        }
        jadong = (o["jadong"] as? Bool) ?? false
        DispatchQueue.main.async {
            if self.chapyeon?.jong == "gosok", self.gosokBatgi(dangye, mal, o) { return }   // 2.516.25
            if self.chapyeon?.jong == "siwoe" {   // 2.516.25 시외버스 결제
                if TxGyeolje.shared.batgi(m.webView) || TxGyeolje.shared.nagam(m.webView) { return }
                if dangye == "gyeolje", TxGyeolje.shared.sijak(m.webView) { self.doDal = false; return }
            }
            if self.chapyeon?.jong == "hanggong_yb" {   // 2.516.25 비행기 결제
                if YbGyeolje.shared.batgi(m.webView) || YbGyeolje.shared.nagam(m.webView) { return }
                if dangye == "gyeolje", YbGyeolje.shared.sijak(m.webView) { self.doDal = true; return }
            }
            // 2.516.24 고속버스 인증번호 — 보낸 때를 적어 두고, 인증이 되어 결제를 여쭈면 거둠. 번호를 다시 받으신 뒤 같은 물음이 두 번 오면 한 번만
            var injeungMal = ""
            if self.chapyeon?.jong == "gosok" {
                if dangye == "goreugi" {
                    if let g = self.goreugiMajimak, g.mal == mal, Date().timeIntervalSince(g.ttae) < 3 { return }
                    self.goreugiMajimak = (mal, Date())
                }
                if dangye == "jikjeop", mal.contains("인증번호 여섯 자리를 보냈습니다") { self.injeungTtae = Date(); injeungMal = " 하이 길눈이라고 부르시고 인증번호를 말씀하셔도 넣어 드립니다. 번호를 새로 받으시려면 다시 보내 줘라고 말씀해 주십시오." }
                else if dangye != "jinhaeng" { self.injeungTtae = nil }
                self.donguiDasi = nil
            }
            self.allim = mal
            if YemaeDoumi.isyongjaDangye.contains(dangye) { self.isyongjaCharye = true; if self.gidarim { self.gidarimKkeut() } }   // 2.504.0 (261213-I110) 이용자 차례 — 음 멈춤, 화면 받음
            else if !self.gidarim && !self.isyongjaCharye && dangye == "jinhaeng" { self.gidarimSijak() }   // 2.504.0 (261213-I112) 다음 화면에서 길눈이 다시 일을 시작함 — 다시 기다림
            if dangye == "jari" {
                self.binjari = ((o["binjari"] as? [Any]) ?? []).compactMap { ($0 as? NSNumber)?.intValue ?? Int("\($0)") }
                self.jariDangye = true
            } else if dangye == "jari_dwe" || dangye == "jikjeop" {
                self.jariDangye = false
            }
            if dangye == "jikjeop" { self.jikjeop = true }
            if ["goreugi", "dongui", "jari_dwe"].contains(dangye) { self.doDal = true }
            self.dongui = dangye == "dongui"
            // 2.504.0 탑승객 칸 화면 — 내 정보로 채울지 여쭘 / 결제 화면 — 간편결제 안내
            var deo = ""
            // 2.504.0 (261213-I119, 이사장님 12-14 0시 16분 「잘 읽어서 손이 가지 않게」) 적어 두신 정보가 있으면 묻지 않고 곧바로 채움 — 없을 때만 직접 넣으시라고
            var jadongChaeum = false
            if dangye == "seungaek_yocheong" {
                self.doDal = true
                let o0 = YemaeDoumi.naJeongbo()
                if let ir = o0["ireum"], o0["saengil"] != nil { jadongChaeum = true; deo = "내 서류 보관함에 적어 두신 \(ir)님 정보로 탑승객 칸을 채웁니다." }
                else { self.seungaekMureum = true; deo = YemaeDoumi.seungaekMal() }
            }
            if dangye == "gyeolje" { self.doDal = true; deo = YemaeDoumi.GYEOLJE_TIP; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.gyeoljeSudanMutgi() } }   // 2.516.14 할일장 52
            self.gari = dangye == "goreugi" ? ((o["gari"] as? [String]) ?? []) : []
            self.jemok = dangye == "goreugi" ? ((o["jemok"] as? String) ?? "고르기") : ""
            self.dwiIt = dangye == "goreugi" && (o["dwi"] as? Bool) == true
            if dangye == "goreugi" || dangye == "jinhaeng" || dangye == "seungaek_yocheong" { self.nurijipBoim = self.chapyeon?.jong != "hanggong_yb" }
            else if !(dangye == "jikjeop" && mal.isEmpty) { self.nurijipBoim = true }
            Girok.shared.namgi("yemae_doumi", ["dangye": dangye, "gil": String((m.webView?.url?.path ?? "").suffix(40)), "kka": dangye == "jikjeop" ? String(mal.prefix(50)) : ""])   // 2.512.0 어느 화면에서 왜 멈췄는지
            #if targetEnvironment(simulator)
            NSLog("SIHUM 예매[\(dangye)] \(m.webView?.url?.path ?? "") \(mal.prefix(160)) \((o["gari"] as? [String])?.prefix(6).joined(separator: " / ") ?? "") \(((o["binjari"] as? [Any]) ?? []).prefix(8))")
            #endif
            var m = deo.isEmpty ? mal : (mal.isEmpty ? deo : mal + " " + deo)
            if !deo.isEmpty { self.allim = m }
            if !injeungMal.isEmpty { m += injeungMal; self.allim = m }   // 2.516.24
            if dangye == "jikjeop", !self.loginTip, mal.contains("로그인") {
                self.loginTip = true
                m += " " + YemaeDoumi.LOGIN_TIP
                self.allim = m
            }
            // 2.504.0 (261213-I119, 이사장님 12-13 23시 52분 시험 — 할인·동의·결제하기를 말로 고를 수 있게 해 놓고 마이크를 열지 않아 모두 손으로 고르신 일) 고르기·동의 차례는 말한 뒤 듣기
            if !m.isEmpty {
                if ["goreugi", "dongui", "seungaek_yocheong", "jari", "jari_an"].contains(dangye) && !jadongChaeum { MalHagi.shared.nujeunDap(m, true) }   // jari: 버스 「몇 번 자리에 앉으시겠습니까?」 뒤 듣기(12-14 서버 시험에서 찾음)
                else { SoriEngine.shared.kkokMal(m) }
            }
            if jadongChaeum { self.seungaekChaeugi() }
        }
    }

    /// 앱 안 누리집은 아이폰의 기본 저장소(WKWebsiteDataStore.default)를 써 로그인이 남음 — 그 안내
    static let LOGIN_TIP = "회원 로그인은 한 번 하시면 이 폰의 길눈 안에 기억되어 다음 예매 때 다시 하지 않으셔도 됩니다. 폰의 비밀번호 자동 채우기에 저장해 두시면 아이디와 비밀번호를 치지 않고 넣으실 수 있습니다. 길눈은 아이디와 비밀번호를 보지도 저장하지도 않습니다."

    // MARK: 누리집
    /// 2.512.0 누리집이 열리지 않으면 말없이 기다리게 하지 않고 알림
    private func motYeolda(_ w: WKWebView, _ e: Error) {
        let c = (e as NSError).code
        guard w === web, c != NSURLErrorCancelled, c != 102 else { return }
        Girok.shared.namgi("yemae_mot", ["code": c, "gil": String((w.url?.path ?? "").suffix(40))])
        #if targetEnvironment(simulator)
        NSLog("SIHUM 예매[못 엶] \(c) \(w.url?.absoluteString ?? "")")
        #endif
        gidarimKkeut()
        // 2.516.20 보안 연결이 맞지 않은 것은 통신 탓이 아니므로 그대로 말함
        SoriEngine.shared.kkokMal(c == NSURLErrorSecureConnectionFailed ? "예매 누리집과 보안 연결이 맞지 않아 열지 못했습니다. 통신이 끊긴 것은 아닙니다." : "예매 누리집이 열리지 않습니다. 통신을 확인하시고 잠시 뒤 다시 예매해 줘라고 말씀해 주십시오.")
    }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { motYeolda(w, e) }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { motYeolda(w, e) }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        if gyeoljeJul.contains(where: { $0 === w }) { GyeoljeIeum.shared.changBoim(w); return }   // 2.516.14 할일장 52 결제 창이 뜨면 고르신 카드를 채움(정해 둔 결제 누리집만)
        guard w === web else { return }; isyongjaCharye = false; neoki(w)
    }   // 2.504.0 (261213-I112) 새 화면 — 이용자 차례 풂

    /// 누리집 확인 창 — 길눈이 대신 채우는 동안(출발일 확인 등)은 「예」, 직접 하실 차례에는 화면에 띄워 고르시게
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        if w === web, chapyeon?.jong == "gosok", gosokHwagin(message, completionHandler) { return }   // 2.516.25
        if YbGyeolje.shared.hwaginchang(w, message, completionHandler) { return }   // 2.516.25
        if TxGyeolje.shared.hwaginchang(w, message, completionHandler) { return }   // 2.516.25
        if w === web && jadong && !jikjeop { completionHandler(true); return }   // 결제 창의 물음은 늘 이용자가 답하심
        gidarimKkeut(); isyongjaCharye = true
        hwaginKkeut = completionHandler
        hwagin = message
        SoriEngine.shared.kkokMal("누리집이 묻습니다. \(message) 아래 예 또는 아니요를 누르십시오.")
    }
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        Girok.shared.namgi("yemae_allimchang", ["mal": String(message.prefix(60))])   // 2.504.0 (261213-I119) 누리집 알림 창도 기록
        // 2.516.24 고속버스 비회원 화면의 인증 실패와 동의 풀림 — 까닭과 하실 말씀까지
        if w === web, chapyeon?.jong == "gosok" {
            if gosokAllimchang(message) { completionHandler(); return }   // 2.516.25
            if let t = injeungTtae, message.contains("인증"), message.contains("실패") || message.contains("일치") || message.contains("만료") || message.contains("초과") {
                let bun = Int(Date().timeIntervalSince(t) / 60)
                allim = "인증이 되지 않았습니다. " + (bun >= 3 ? "번호를 보낸 지 \(bun)분이 지나 시간이 지난 번호일 수 있습니다. 새 번호를 받으시려면 다시 보내 줘라고 말씀해 주십시오." : "인증번호 여섯 자리를 다시 말씀해 주십시오. 새 번호를 받으시려면 다시 보내 줘라고 말씀해 주십시오.")
                MalHagi.shared.nujeunDap(allim, true); completionHandler(); return
            }
            if message.contains("약관"), message.contains("동의") { donguiDasiMutgi(""); completionHandler(); return }
        }
        if YbGyeolje.shared.allimchang(w, message) { completionHandler(); return }   // 2.516.25
        if TxGyeolje.shared.allimchang(w, message) { completionHandler(); return }   // 2.516.25
        SoriEngine.shared.kkokMal("누리집 알림. \(message)")
        allim = message
        completionHandler()
    }
    /// 결제 창 열기 — 누리집이 window.open 으로 부르는 창
    func webView(_ w: WKWebView, createWebViewWith cf: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard chapyeon != nil else { return nil }
        let p = WKWebView(frame: .zero, configuration: cf)
        p.customUserAgent = w.customUserAgent
        p.navigationDelegate = self
        p.uiDelegate = self
        gidarimKkeut(); isyongjaCharye = true
        gyeoljeJul.append(p)
        Girok.shared.namgi("yemae_gyeolje_chang", ["jong": chapyeon?.jong ?? ""])
        if chapyeon?.jong == "gosok" { gosokChangYeolrim(); return p }   // 2.516.25
        if chapyeon?.jong == "siwoe", TxGyeolje.shared.changYeolrim() { return p }   // 2.516.25 본인 인증 창
        allim = "새 창이 열렸습니다. 그만두시려면 새 창 닫기를 누르십시오."
        SoriEngine.shared.kkokMal(allim)
        return p
    }
    func webViewDidClose(_ w: WKWebView) { if let i = gyeoljeJul.firstIndex(where: { $0 === w }) { gyeoljeJul.removeSubrange(i...); if chapyeon?.jong == "gosok" { gosokChangDathim(); return }; if chapyeon?.jong == "siwoe", TxGyeolje.shared.changDathim() { return }; allim = "새 창이 닫혔습니다."; SoriEngine.shared.kkokMal(allim) } }
    func gyeoljeDakgi() { if chapyeon?.jong == "gosok" { gosokChangDakgi(); return }; if !gyeoljeJul.isEmpty { gyeoljeJul.removeLast() }; if chapyeon?.jong == "siwoe", TxGyeolje.shared.changDathim() { return }; allim = "새 창을 닫았습니다."; SoriEngine.shared.kkokMal(allim) }

    /// 토스·네이버·카드사 앱 열기 — 누리집 주소(http)가 아닌 앱 주소는 아이폰에 넘김
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = a.request.url, let sc = u.scheme?.lowercased(), !["http", "https", "about", "blob", "data", "javascript", "file"].contains(sc) else { decisionHandler(.allow); return }
        decisionHandler(.cancel)
        guard chapyeon != nil else { return }
        UIApplication.shared.open(u, options: [:]) { ok in
            if !ok { SoriEngine.shared.kkokMal("결제에 쓸 앱이 이 폰에 없습니다. 앱을 먼저 설치하시거나 다른 결제 방법을 고르십시오.") }
        }
    }
    func hwaginDap(_ ye: Bool) { hwaginKkeut?(ye); hwaginKkeut = nil; hwagin = nil }

    /// 2.516.14 할일장 52 (이사장님 12-28 16시 33분) 결제 화면 — 등록해 둔 카드·페이 가운데 말이나 단추로 고르기. 하나뿐이면 묻지 않음, 없으면 지금처럼 안내만
    func gyeoljeSudanMutgi() {
        let kd = GyeoljeSudan.kadeu, py = GyeoljeSudan.pay
        var gari = kd.map { GyeoljeSudan.kadeuIreum($0) } + py
        guard !gari.isEmpty else { return }
        let hana = gari.count == 1
        gari.append("직접 하기")
        let gol: (Int) -> Void = { [weak self] i in
            guard let self = self else { return }
            GilGil.shared.cheotHwamyeon(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.yemae) }
            if i >= kd.count + py.count { SoriEngine.shared.kkokMal("결제를 직접 해 주십시오."); return }
            let k: GyeoljeKadeu? = i < kd.count ? kd[i] : nil
            GyeoljeIeum.shared.goreum(k == nil ? py[i - kd.count] : "카드", kadeu: k, web: self.web) { m in self.allim = m; SoriEngine.shared.kkokMal(m) }
        }
        if hana { gol(0); return }
        let mal = "등록하신 결제 수단은 " + gari.dropLast().enumerated().map { "\($0.offset + 1)번 \($0.element)" }.joined(separator: ", ") + "입니다. 무엇으로 하시겠습니까? 직접 하시려면 \(gari.count)번입니다."
        panYeolgi(GoreugiPan(jemok: "결제 수단", mureum: mal, gari: gari, mokrok: false, goreum: gol, dwiro: nil), mal: mal)
    }
}

// MARK: - 2.516.25 비행기 결제(YbGyeolje)가 쓰는 화면
extension YemaeDoumi {
    func ybPan(_ g: [String], _ m: String) { gidarimKkeut(); isyongjaCharye = true; jemok = g.isEmpty ? "" : "결제"; dwiIt = false; dongui = false; gari = g; allim = m; nurijipBoim = false }
    func ybJikjeop(_ m: String) {
        gidarimKkeut(); isyongjaCharye = true; gari = []; jemok = ""; allim = m; nurijipBoim = true
        #if targetEnvironment(simulator)
        NSLog("SIHUM 알림: \(m)")
        #endif
        SoriEngine.shared.kkokMal(m)
    }
    func ybKkeut(_ m: String, boim: Bool) {
        gidarimKkeut(); isyongjaCharye = true; gari = []; doDal = true; iljeongMureum = true
        let t = m + "일정에 넣으시려면 일정에 넣기를, 아니면 넣지 않고 닫기를 누르십시오."
        allim = t
        #if targetEnvironment(simulator)
        NSLog("SIHUM 알림: \(t)")
        #endif
        SoriEngine.shared.kkokMal(boim ? t : "비행기 결제 알림입니다. " + m + "일정에 넣으시려면 예매 계속하자라고 말씀해 주십시오.")   // 다른 화면에 가 계시면 단추가 없으므로
    }
}

// MARK: - 2.516.25 (이사장님 2027-01-01 23시 57분 「생길 수 있는 다양한 경우의 수를 모두 통틀어서」) 고속버스 예매의 갈림길
//   말(잘못 들린 말·번호·이름·되묻기·딴 말씀)과 누리집(물음 창·알림 창·결제 창 닫힘·처음으로 돌아감·멈춤)을 단계마다 받아 끝까지 이어 감. 고속버스에서만 움직임.
extension YemaeDoumi {
    var gosokButdeunWeb: WKWebView? { chapyeon?.jong == "gosok" ? gosokWeb : nil }
    func gosokButdeum(_ w: WKWebView) { if chapyeon?.jong == "gosok" { gosokWeb = w } }
    func gosokBiugi() {
        gosokWeb?.removeFromSuperview(); gosokWeb?.configuration.userContentController.removeScriptMessageHandler(forName: "gilnun")
        gosokWeb = nil; gosokMureum = .eopseum; gosokGyeolje = ""; gosokGyeoljeTtae = nil; gosokCheoeum = 0; gosokDasi = false
        gosokBeon += 1; gosokBanjjok = nil; gosokJeonsongSilpae = nil; gosokJariDaeum = 0; gosokJariAllimTtae = nil
    }
    private var gosokGil: String { web?.url?.path ?? "" }
    private var gosokBiHoewon: Bool { gosokGil.contains("stplcfmpym") }

    /// 말하기만
    private func gosokAllida(_ m: String) {
        #if targetEnvironment(simulator)
        NSLog("SIHUM 알림: \(m)")
        #endif
        SoriEngine.shared.kkokMal(m)
    }
    /// 말하고 듣기 — 화면 글도 같게
    private func gosokYeojjum(_ m: String) {
        gidarimKkeut(); isyongjaCharye = true; allim = m
        guard gosokBoim else {   // 예매 화면을 나가 계시면 말을 걸지 않고 적어만 둠 — 「예매 계속하자」 하시면 들려 드림. 돈이 걸린 결과만 알림
            #if targetEnvironment(simulator)
            NSLog("SIHUM 적어 둠: \(m.prefix(60))")
            #endif
            if gosokMureum == .iljeong || gosokMureum == .imi || (gosokMureum == .cheoeum && gosokGyeoljeTtae != nil) {
                gosokAllida("고속버스 예매 알림입니다. " + m.replacingOccurrences(of: " 일정에 넣으면.*$| 1번 .*$", with: "", options: .regularExpression) + " 이어서 하시려면 예매 계속하자라고 말씀해 주십시오.")
            }
            return
        }
        MalHagi.shared.nujeunDap(m, true)
    }
    /// 고속버스 예매 화면이 지금 눈앞에 있는지 — 나가 계시면 「1번」 「네」 「그만」은 다른 기능의 것(이사장님 2027-01-02 11시 6분 「그래」)
    var gosokBoim: Bool { Date().timeIntervalSince(gosokDolaTtae) < 3 || (TabGil.shared.tab == 0 && gosokWeb?.window != nil) }
    /// 나가 계신 동안 예매로 돌아오시는 말
    static func gosokDolaMal(_ z: String) -> Bool { z.count <= 14 && ["예매계속", "예매이어", "하던예매", "예매화면", "예매로돌아", "고속버스계속", "고속버스예매계속", "이어서예매"].contains(where: { z.contains($0) }) }

    /// 지금 고르실 것(단추와 말이 같은 번호)
    var gosokBogi: [String] {
        switch gosokMureum {
        case .cheoeum: return ["처음부터 다시 하기", "예매 그만두기"]
        case .iljeong: return ["일정에 넣기", "넣지 않기"]
        case .chang: return ["결제 창 그대로 두기", "결제 창 닫고 다시 고르기"]
        case .hwagin: return ["예", "아니요"]
        case .imi: return ["예매 마치기", "결제 다시 고르기"]
        case .eopseum: return dongui ? ["동의", "동의 안 함"] : []
        }
    }
    private var gosokBogiMal: String { gosokBogi.enumerated().map { "\($0.offset + 1)번 \($0.element)" }.joined(separator: ", ") + ". 번호로 말씀해 주십시오." }

    func gosokGol(_ n: Int) {
        let m = gosokMureum
        Girok.shared.namgi("yemae_gosok_gol", ["mureum": "\(m)", "n": n])
        switch m {
        case .cheoeum: gosokMureum = .eopseum; if n == 1 { gosokCheoeumButeo() } else { gosokGeuman() }
        case .iljeong: if n == 1 { gosokMureum = .eopseum; iljeongNeoki() } else { doDal = false; iljeongMureum = false; gosokMureum = .eopseum; dakgi(); gosokAllida("일정에 넣지 않고 예매 창을 닫았습니다.") }
        case .chang: gosokMureum = .eopseum; if n == 1 { gosokAllida("결제 창을 그대로 둡니다. 승인하시면 길눈이 이어서 알려 드립니다.") } else { gosokChangDakgi() }
        case .hwagin: gosokMureum = .eopseum; hwaginDap(n == 1); if n != 1, gosokBiHoewon { gosokGyeoljeMutgi("결제하지 않았습니다. ") }
        case .imi: gosokMureum = .eopseum; if n == 1 { geumanDugi("예매 창을 닫았습니다. 결제하신 앱에서 결제 내역을 확인해 주십시오.") } else { gosokGyeoljeTtae = nil; gosokGyeoljeMutgi("") }
        case .eopseum:
            guard dongui else { return }
            if n == 1 { donguiHagi() } else { gosokYeojjum("동의하지 않으시면 이 누리집에서는 표를 살 수 없습니다. 그만두시려면 예매 그만두기라고 말씀해 주십시오. 다시 정하시려면 1번 동의, 2번 동의 안 함입니다.") }
        }
    }

    private func gosokGeuman() {
        let don = gosokGyeoljeTtae != nil, g = gosokGyeolje
        gyeoljeJul = []
        geumanDugi(don ? "예매 창을 닫았습니다. 결제 창이 열렸었으니 \(g) 앱에서 결제 내역을 한 번 확인해 주십시오." : "예매를 그만두었습니다. 예매된 표는 없습니다.")
    }
    /// 처음부터 다시 — 노선과 날짜, 차는 그대로
    private func gosokCheoeumButeo() {
        gosokDasi = true; gosokBeon += 1; injeungTtae = nil; gosokGyeoljeTtae = nil; gyeoljeJul = []; gari = []; dongui = false; jariDangye = false; jikjeop = false; isyongjaCharye = false
        var u = URL(string: chapyeon?.juso ?? "")
        #if targetEnvironment(simulator)
        if let n = ProcessInfo.processInfo.environment["SIHUM_KOBUS"] { u = URL(string: n) }
        #endif
        guard let w = web, let j = u else { gosokYeojjum("예매 화면을 다시 열지 못했습니다. 예매 그만두기라고 하신 뒤 다시 예매해 주십시오."); return }
        gosokAllida("같은 차로 처음부터 다시 엽니다.")
        w.load(URLRequest(url: j))
        gosokJikigi(40)
    }

    /// 멈춤 살피기 — 새 단계가 오지 않으면 말없이 두지 않음
    private func gosokJikigi(_ cho: Double) {
        gosokBeon += 1
        let my = gosokBeon
        DispatchQueue.main.asyncAfter(deadline: .now() + cho) { [weak self] in
            guard let self = self, self.chapyeon?.jong == "gosok", self.gosokBeon == my, self.gyeoljeJul.isEmpty, self.hwagin == nil else { return }
            Girok.shared.namgi("yemae_gosok_meomchum", ["gil": String(self.gosokGil.suffix(40))])
            self.gosokMutgiCheoeum("누리집이 다음 화면으로 넘어가지 않습니다. ")
        }
    }
    private func gosokMutgiCheoeum(_ ap: String) {
        gari = []; dongui = false; jariDangye = false; gosokMureum = .cheoeum
        gosokYeojjum(ap + "1번 처음부터 다시 하기, 2번 예매 그만두기. 번호로 말씀해 주십시오.")
    }

    // MARK: 대본이 보낸 단계 — 여기서 다 맡으면 true
    fileprivate func gosokBatgi(_ dangye: String, _ mal: String, _ o: [String: Any]) -> Bool {
        // 2.516.25 (이사장님 2027-01-02 12시 6분 「그래라」) 자리가 먼저 나간 뒤, 누리집 대본이 오지 않을 로그인 창을 15초 기다리다 보내는 말은 버림 — 자리를 고르시는 물음이 지워지지 않게
        if dangye == "jikjeop", mal.contains("로그인 창을 읽지 못"), gosokGil.contains("satschc"), let t = gosokJariAllimTtae, jariDangye || Date().timeIntervalSince(t) < 20 {
            Girok.shared.namgi("yemae_gosok_jari_neujeun", ["jariDangye": jariDangye])
            #if targetEnvironment(simulator)
            NSLog("SIHUM 늦은 말 버림")
            #endif
            return true
        }
        gosokBeon += 1
        let gil = gosokGil
        if dangye == "jinhaeng" { gosokJikigi(25); return false }
        gosokMureum = .eopseum
        func girok() {
            Girok.shared.namgi("yemae_doumi", ["dangye": dangye, "gil": String(gil.suffix(40)), "kka": dangye == "jikjeop" ? String(mal.prefix(50)) : "", "gosok": true])
            #if targetEnvironment(simulator)
            NSLog("SIHUM 예매[\(dangye)] \(gil) \(mal.prefix(160)) \((o["gari"] as? [String])?.prefix(6).joined(separator: " / ") ?? "")")
            #endif
        }
        if dangye == "dongui" {
            var ap = ""
            if gil.contains("rotinf") || gil.contains("main") {
                gosokCheoeum += 1
                if gosokCheoeum > 1, !gosokDasi {
                    girok()
                    injeungTtae = nil; gyeoljeJul = []
                    if gosokGyeoljeTtae != nil { gosokImiMutgi("누리집이 처음 화면으로 돌아갔습니다. ") } else { gosokMutgiCheoeum("누리집이 처음 화면으로 돌아갔습니다. 예매된 표는 없습니다. ") }
                    return true
                }
                if gosokDasi { ap = "처음부터 다시 합니다. " }
                gosokDasi = false
            }
            girok()
            injeungTtae = nil; donguiDasi = nil; gari = []; jariDangye = false; doDal = true; nurijipBoim = true; dongui = true; seungaekMureum = false
            let m = mal.replacingOccurrences(of: "(동의하시면 )?동의라고 말씀하시거나 동의하고 다음을 누르십시오\\.", with: "1번 동의, 2번 동의 안 함. 번호로 말씀해 주십시오.", options: .regularExpression)
            // 고르실 것을 맨 끝에 둠(뒤에 붙은 말은 앞으로)
            let ko = "1번 동의, 2번 동의 안 함. 번호로 말씀해 주십시오."
            gosokYeojjum(ap + m.replacingOccurrences(of: ko, with: "").trimmingCharacters(in: .whitespaces) + " " + ko)
            return true
        }
        if dangye == "goreugi", let g = o["gari"] as? [String], g.contains("네이버페이로 결제") {
            if let m = goreugiMajimak, m.mal == mal, Date().timeIntervalSince(m.ttae) < 8 { return true }   // 번호를 다시 받으신 뒤 두 번 오는 물음
            goreugiMajimak = (mal, Date()); girok()
            injeungTtae = nil; gosokBanjjok = nil
            gosokGyeoljeMutgi("인증되었습니다. ")
            return true
        }
        if dangye == "gyeolje", gosokBiHoewon { girok(); return true }   // 결제 창은 누리집이 염 — 결제 수단을 또 여쭙지 않음
        if dangye == "jikjeop" || dangye == "gyeolje" {
            if gil.contains("mblIdx") { girok(); gosokMutgiCheoeum("누리집이 휴대폰 첫 화면으로 넘어갔습니다. "); return true }
            if !["rotinf", "main", "alcnSrch", "satschc", "stplcfmpym"].contains(where: { gil.contains($0) }) { girok(); gosokKkeutBogi(mal); return true }
            if mal.contains("인증번호 여섯 자리를 보냈습니다") {
                if let s = gosokJeonsongSilpae, Date().timeIntervalSince(s) < 6 { girok(); injeungTtae = Date(); return true }   // 보내지 못했다고 이미 알림
                girok()
                injeungTtae = Date(); gosokBanjjok = nil; dongui = false; gari = []
                allim = "휴대폰 문자로 인증번호 여섯 자리를 보냈습니다. 문자를 확인하시고 번호를 말씀해 주십시오. 길눈을 나갔다 오셨으면 하이 길눈이라고 부르신 뒤 말씀하시면 됩니다. 문자가 오지 않으면 다시 보내 줘라고 말씀해 주십시오."
                gidarimKkeut(); isyongjaCharye = true
                MalHagi.shared.nujeunDap(allim, true)
                return true
            }
            if mal.contains("회원 로그인 창") { return false }
            girok()
            gosokMutgiCheoeum(mal.replacingOccurrences(of: "화면에서 직접 [^.]*\\.", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces) + " ")
            return true
        }
        if dangye == "jari" { gosokJariDaeum = 0 }
        return false
    }

    /// 아는 화면이 아닐 때 — 예매가 끝났는지 읽어 봄
    private func gosokKkeutBogi(_ mal: String) {
        web?.evaluateJavaScript("(function(){var t=(document.title+' '+(document.body?document.body.innerText:'')).replace(/\\s+/g,' ');var b=/예매\\s*번호\\s*:?\\s*([0-9][0-9 -]{4,30}[0-9])/.exec(t);var s=/(결제|예매|발권)[^.]{0,8}(실패|취소되|오류|중단)/.test(t);var k=/(예매|결제|발권)(가|이|를|을)?\\s*(정상적으로\\s*)?(완료|되었습니다|마쳤)/.test(t);return JSON.stringify({k:k&&!s,s:s,b:b?b[1]:''});})()") { [weak self] r, _ in
            guard let self = self, self.chapyeon?.jong == "gosok" else { return }
            let j = (r as? String).flatMap { $0.data(using: .utf8) }.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            let kk = (j["k"] as? Bool) == true, sp = (j["s"] as? Bool) == true, b = (j["b"] as? String) ?? ""
            Girok.shared.namgi("yemae_gosok_kkeut", ["kkeut": kk, "silpae": sp, "beonho": !b.isEmpty, "gil": String(self.gosokGil.suffix(40))])
            self.gyeoljeJul = []; self.injeungTtae = nil
            if kk {
                self.gosokGyeoljeTtae = nil; self.doDal = true; self.iljeongMureum = true; self.gosokMureum = .iljeong
                self.gosokYeojjum("예매가 끝났습니다. " + (b.isEmpty ? "" : "예매 번호는 \(b.filter { $0.isNumber }.map { String($0) }.joined(separator: " "))입니다. ") + "일정에 넣으면 전날 저녁과 출발 두 시간 전에 알려 드립니다. 1번 일정에 넣기, 2번 넣지 않기. 번호로 말씀해 주십시오.")
            } else if self.gosokGyeoljeTtae != nil { self.gosokImiMutgi(sp ? "누리집이 결제가 되지 않았다고 합니다. " : "예매가 끝났다는 글을 찾지 못했습니다. ") }
            else { self.gosokMutgiCheoeum("길눈이 모르는 화면이 나왔습니다. ") }
        }
    }
    /// 결제 창을 연 뒤라 돈이 나갔을 수 있을 때 — 두 번 결제하시지 않게 먼저 확인
    private func gosokImiMutgi(_ ap: String) {
        gari = []; dongui = false; jariDangye = false; gosokMureum = gosokBiHoewon ? .imi : .cheoeum
        gosokYeojjum(ap + "두 번 결제하지 않으시도록 \(gosokGyeolje.isEmpty ? "결제하신" : gosokGyeolje) 앱에서 결제 내역을 먼저 확인해 주십시오. " + gosokBogiMal)
    }

    // MARK: 결제
    fileprivate func gosokGyeoljeMutgi(_ ap: String) {
        gosokMureum = .eopseum; dongui = false; jariDangye = false
        web?.evaluateJavaScript("window.gnDon ? window.gnDon() : ''") { [weak self] r, _ in
            guard let self = self, self.chapyeon?.jong == "gosok" else { return }
            let don = (r as? String) ?? ""
            self.gari = ["네이버페이로 결제", "토스페이로 결제", "결제하지 않기"]; self.jemok = "결제"; self.nurijipBoim = true
            self.gosokYeojjum(ap + (don.isEmpty ? "" : "\(don)을 ") + "결제할까요? 1번 네이버페이, 2번 토스페이, 3번 결제하지 않기. 번호나 이름으로 말씀해 주십시오. 폰 명의와 카드 명의가 같아야 합니다.")
        }
    }
    fileprivate func gosokGyeoljeHagi(_ t: String) {
        gari = []
        Girok.shared.namgi("yemae_goreum", ["gol": t, "jong": "gosok"])
        if t == "결제하지 않기" { geumanDugi("결제하지 않고 예매를 그만두었습니다. 예매된 표는 없습니다."); return }
        let naver = t.hasPrefix("네이버")
        gosokGyeolje = naver ? "네이버페이" : "토스페이"
        web?.evaluateJavaScript("window.gnGyeolje ? window.gnGyeolje('\(naver ? "naver" : "toss")') : 'kan'") { [weak self] r, _ in
            guard let self = self else { return }
            switch (r as? String) ?? "kan" {
            case "dwem":
                self.isyongjaCharye = true
                gosokAllida("\(self.gosokGyeolje) 결제 창을 엽니다.")
                self.gosokBeon += 1
                let my = self.gosokBeon
                DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in
                    guard let self = self, self.gosokBeon == my, self.chapyeon != nil, self.gyeoljeJul.isEmpty, self.hwagin == nil, self.gosokBiHoewon else { return }
                    self.gosokGyeoljeMutgi("결제 창이 열리지 않았습니다. 결제되지 않았습니다. ")
                }
            case "dongui": self.donguiDasiMutgi(t)
            case "injeung": self.injeungTtae = Date(); self.gosokYeojjum("휴대폰 인증이 풀렸습니다. 다시 보내 줘라고 말씀하시면 인증번호를 새로 보냅니다.")
            default: self.gosokMutgiCheoeum("결제 방법을 고르지 못했습니다. ")
            }
        }
    }
    fileprivate func gosokChangYeolrim() {
        gosokBeon += 1; gosokGyeoljeTtae = Date()
        allim = "\(gosokGyeolje.isEmpty ? "결제" : gosokGyeolje) 결제 창이 열렸습니다. 그 창이나 열리는 앱에서 본인 승인을 하시면 결제됩니다. 다른 방법으로 하시려면 결제 창 닫아라고 말씀해 주십시오."
        gosokAllida(allim)
    }
    /// 결제 창을 닫음 — 누리집이 닫힌 줄 알게 창 스스로 닫게 함
    fileprivate func gosokChangDakgi() {
        guard let p = gyeoljeJul.last else { return }
        p.evaluateJavaScript("window.close()", completionHandler: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self = self, let i = self.gyeoljeJul.firstIndex(where: { $0 === p }) else { return }
            self.gyeoljeJul.removeSubrange(i...); self.gosokChangDathim()
        }
    }
    fileprivate func gosokChangDathim() {
        guard gyeoljeJul.isEmpty else { return }
        gosokBeon += 1
        let my = gosokBeon
        allim = "결제 창이 닫혔습니다. 누리집이 결제를 확인하고 있습니다. 잠시 기다려 주십시오."
        gosokAllida(allim)
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
            guard let self = self, self.chapyeon?.jong == "gosok", self.gosokBeon == my, self.gyeoljeJul.isEmpty else { return }
            self.gosokImiMutgi("예매가 끝났다는 화면이 나오지 않았습니다. ")
        }
    }

    // MARK: 누리집의 물음 창과 알림 창
    fileprivate func gosokHwagin(_ m: String, _ kkeut: @escaping (Bool) -> Void) -> Bool {
        Girok.shared.namgi("yemae_hwaginchang", ["mal": String(m.prefix(60)), "jadong": jadong])
        // 얼마를 결제할지 길눈이 여쭙고 방금 답하셨으므로 같은 물음을 또 하지 않음(진짜 승인은 결제 창에서 본인이 하심)
        if m.contains("결제하시겠습니까"), !gosokGyeolje.isEmpty, gosokBiHoewon { kkeut(true); return true }
        if jadong && !jikjeop { return false }
        hwaginKkeut?(false)
        hwaginKkeut = kkeut; hwagin = m; gosokMureum = .hwagin
        gosokYeojjum("누리집이 묻습니다. \(m.replacingOccurrences(of: "\n", with: " ")) 1번 예, 2번 아니요. 번호로 말씀해 주십시오.")
        return true
    }
    fileprivate func gosokAllimchang(_ m0: String) -> Bool {
        let m = m0.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        gosokBeon += 1
        #if targetEnvironment(simulator)
        NSLog("SIHUM 알림창: \(m)")
        #endif
        if m.contains("전송에 실패") || m.contains("유효하지 않은 휴대폰") || m.contains("휴대폰번호를 확인") {
            gosokJeonsongSilpae = Date(); injeungTtae = Date()
            let hp = (YemaeDoumi.naJeongbo()["yeonrak"] ?? "").filter { $0.isNumber }
            gosokYeojjum("누리집이 인증번호를 보내지 못했습니다. " + (hp.count >= 4 ? "내 서류 보관함에 적어 두신 휴대폰 번호의 끝 네 자리는 \(hp.suffix(4).map { String($0) }.joined(separator: " "))입니다. " : "") + "맞으면 다시 보내 줘라고 말씀해 주십시오. 틀리면 예매 그만두기라고 하신 뒤 설정의 내 서류 보관함에서 고쳐 주십시오.")
            return true
        }
        if m.contains("인증번호를 확인해") { gosokYeojjum("인증번호가 비어 있거나 맞지 않습니다. 여섯 자리를 다시 말씀해 주십시오. 새 번호를 받으시려면 다시 보내 줘라고 말씀해 주십시오."); return true }
        if m.contains("비회원 인증이 필요") { injeungTtae = Date(); gosokYeojjum("휴대폰 인증이 풀렸습니다. 다시 보내 줘라고 말씀하시면 인증번호를 새로 보냅니다."); return true }
        if m.contains("인증되었습니다") {
            injeungTtae = nil
            let my = gosokBeon
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in   // 대본의 기다림이 끝난 뒤에 인증되어도 이어 감
                guard let self = self, self.gosokBeon == my, self.gari.isEmpty, self.gosokBiHoewon else { return }
                self.gosokGyeoljeMutgi("인증되었습니다. ")
            }
            return true
        }
        if m.contains("인증번호가 전송") { return true }   // 곧 길눈이 더 자세히 말함
        if m.contains("팝업창을 종료") || (m.contains("결제") && m.contains("중단")) { gyeoljeJul = []; gosokGyeoljeTtae = nil; gosokGyeoljeMutgi("결제 창이 닫혀 결제되지 않았습니다. "); return true }
        if m.contains("결제가 실패") || m.contains("결제에 실패") || m.contains("결제 실패") { gyeoljeJul = []; gosokGyeoljeTtae = nil; gosokGyeoljeMutgi("결제가 되지 않았습니다. "); return true }
        if gosokBiHoewon, m.contains("약관") || m.contains("인증") { return false }   // 2.516.24 처리로
        let ij = m.hasSuffix(".") ? m : m + "."
        if gosokGil.contains("satschc"), !binjari.isEmpty {   // 그 자리를 다른 분이 먼저 잡은 때 등
            gari = []; dongui = false; jariDangye = true; gosokMureum = .eopseum; gosokJariAllimTtae = Date()
            gosokYeojjum("누리집 알림입니다. \(ij) 다른 자리를 고르시려면 번호를 말씀해 주십시오. 빈자리를 다시 들으시려면 빈자리라고 하십시오.")
            return true
        }
        gosokMutgiCheoeum("누리집 알림입니다. \(ij) ")
        return true
    }

    /// 누리집 화면이 꺼졌을 때(문자나 결제 앱에 오래 다녀오셔서 폰이 거둔 때)
    ///   이 처리가 있으면 아이폰이 저절로 다시 여는 일을 그만두므로, 고속버스 본 화면이 아닌 것(비행기·시외버스·여객선·결제 창)에는 없는 것처럼 함 — 아래 responds
    @objc(webViewWebContentProcessDidTerminate:) func webViewWebContentProcessDidTerminate(_ w: WKWebView) {
        guard chapyeon?.jong == "gosok", w === web else { w.reload(); return }
        Girok.shared.namgi("yemae_gosok_kkeojim", ["gil": String(gosokGil.suffix(40))])
        if gosokGyeoljeTtae != nil { gosokImiMutgi("다른 앱에 다녀오시는 동안 예매 화면이 꺼졌습니다. ") } else { gosokMutgiCheoeum("다른 앱에 다녀오시는 동안 예매 화면이 꺼졌습니다. 예매된 표는 없습니다. ") }
    }

    // MARK: 하신 말씀
    /// 말에서 번호 — 「1번」 「이번」 「세 번째」 「십사번」 「14번 자리」. 번호 말이 아니면 nil
    static func gosokSu(_ z: String) -> Int? {
        var t = z
        for k in ["으로할게요", "으로할게", "으로해줘", "으로해주세요", "으로할래", "으로예매해줘", "으로예매", "으로결제해줘", "으로결제", "이요", "으로요", "으로", "할게요", "할게", "할래", "해줘", "해주세요", "선택", "골라줘", "자리로", "자리요", "자리", "좌석", "입니다", "이에요", "이야", "요"] where t.hasSuffix(k) && t.count > k.count { t = String(t.dropLast(k.count)); break }
        if ["일본", "일벌", "일반", "한번", "하나", "첫번째", "첫째", "첫번", "원"].contains(t) { return 1 }
        if ["두번째", "둘째", "둘", "두번", "이반", "이본", "이벌", "이벤", "이것"].contains(t) { return t == "이것" ? nil : 2 }
        if ["세번째", "셋째", "셋", "세번", "삼본", "산번", "쌈번"].contains(t) { return 3 }
        for k in ["번째", "번", "호"] where t.hasSuffix(k) && t.count > k.count { t = String(t.dropLast(k.count)); break }
        if let n = Int(t), t.count <= 2 { return n }
        let il: [Character: Int] = ["일": 1, "이": 2, "삼": 3, "사": 4, "오": 5, "육": 6, "륙": 6, "칠": 7, "팔": 8, "구": 9]
        let c = Array(t)
        guard !c.isEmpty, c.count <= 3, z != t || c.count > 1 || c[0] == "십" || il[c[0]] != nil else { return nil }
        if c.count == 1 { return c[0] == "십" ? 10 : (z == t && c[0] != "일" && c[0] != "이" && c[0] != "삼" ? nil : il[c[0]]) }
        guard let i = c.firstIndex(of: "십"), i <= 1 else { return nil }
        let sip = i == 0 ? 1 : (il[c[0]] ?? 0)
        let na = Array(c.dropFirst(i + 1))
        guard sip > 0, na.count <= 1 else { return nil }
        if let k = na.first { guard let v = il[k] else { return nil }; return sip * 10 + v }
        return sip * 10
    }
    private static func gosokYe(_ z: String) -> Bool { z.count <= 8 && MalHagi.hwaginDap1(z) == .ye }
    private static func gosokAni(_ z: String) -> Bool { MalHagi.hwaginDap1(z) == .ani || ["안해", "안할", "안합", "하지않", "하지마", "안함", "싫", "아니", "취소"].contains(where: { z.contains($0) }) }

    /// 예매가 열려 있는 동안의 말 — 예매와 상관없는 말씀(날씨, 길 찾기, 전화)은 false로 돌려 전처럼 받음
    func gosokMal(_ z0: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        guard chapyeon?.jong == "gosok", web != nil else { return false }
        let z = z0.filter { !" .,!?~".contains($0) }
        guard !z.isEmpty else { return false }
        if ["112", "119"].contains(z) || z.contains("도와줘") || z.contains("살려") { return false }
        if !gosokBoim, !YemaeDoumi.gosokDolaMal(z) { return false }
        func bat(_ e: String) { Girok.shared.namgi("yemae_gosok_mal", ["gol": e, "dan": "\(gosokMureum)", "mal": String(z.prefix(20))]); gosokBoigi(); dap("", false) }
        func dasiMal(_ ap: String = "") { bat("dasi"); let g = gosokJigeum; gosokYeojjum(ap + g); allim = g }

        // 그만두기 — 어느 단계에서든
        let gosokHanjung: Bool = gari.contains("네이버페이로 결제") || dongui || gosokMureum != .eopseum || !gyeoljeJul.isEmpty
        let gosokKkeun: [String] = ["예매그만", "예매끝", "예매취소", "예매안", "예매닫", "예매하지", "예매창닫", "다그만", "그만둘", "그만두", "그만할", "그만해", "안살래", "표안사"]
        let gosokKkeunDeo: [String] = gosokHanjung ? [] : ["안할래", "안할게", "결제안", "안사"]
        if z.count <= 12, (gosokKkeun + gosokKkeunDeo).contains(where: { z.contains($0) }) || z == "그만" || z == "취소" || z == "끝" {
            if gosokMureum == .iljeong { bat("geuman"); gosokGol(2); return true }
            bat("geuman")
            gosokGeuman()
            return true
        }
        // 다시 듣기 · 지금 어디까지
        let dasiBone = z.contains("다시보내") || z.contains("다시받") || z.contains("재발송") || z.contains("새번호") || z.contains("새로보내") || z.contains("새로받") || z.contains("안왔") || z.contains("안와") || z.contains("안온")
        if z.count <= 14, !dasiBone, ["다시말", "다시읽", "다시들", "다시한번", "다시얘기", "뭐라고", "뭐라그", "못들었", "어디까지", "지금뭐", "뭐하고있", "뭐하는거", "어떻게해", "어떻게하", "이어서", "계속하", "계속해", "예매계속", "예매이어", "하던예매", "예매화면", "예매로돌아"].contains(where: { z.contains($0) }) || z == "다시" || z == "예매하자" || z == "예매해줘" || z == "예매" { dasiMal(); return true }

        let n = YemaeDoumi.gosokSu(z)
        // 물음이 떠 있을 때(처음부터·일정·결제 창·누리집 물음·결제 확인)
        if gosokMureum != .eopseum {
            if let n = n, n >= 1, n <= gosokBogi.count { bat("\(n)"); gosokGol(n); return true }
            if YemaeDoumi.gosokYe(z) || (gosokMureum == .iljeong && z.contains("넣") && !YemaeDoumi.gosokAni(z)) || (gosokMureum == .cheoeum && z.contains("처음")) { bat("1"); gosokGol(1); return true }
            if YemaeDoumi.gosokAni(z) || (gosokMureum == .chang && z.contains("닫")) || (gosokMureum == .imi && z.contains("결제")) { bat("2"); gosokGol(2); return true }
            if gosokMotbatMal(z) { return false }
            dasiMal("알아듣지 못했습니다. "); return true
        }
        // 결제 창이 떠 있을 때
        if !gyeoljeJul.isEmpty {
            if z.contains("닫") || z.contains("다른") || z.contains("취소") || z.contains("토스") || z.contains("네이버") || z.contains("안할") { bat("chang_dakgi"); gosokChangDakgi(); return true }
            if ["승인", "결제", "했어", "끝났", "다했", "됐"].contains(where: { z.contains($0) }) || z.count <= 4 {
                bat("chang_mutgi"); gosokMureum = .chang
                gosokYeojjum("누리집에서 아직 결제가 끝났다는 답이 오지 않았습니다. 승인하셨으면 조금 더 기다려 주십시오. " + gosokBogiMal); return true
            }
            return false
        }
        // 인증번호
        if injeungGidarim {
            if dasiBone { bat("dasi_bonae"); gosokBanjjok = nil; gosokJeonsongSilpae = nil; gosokAllida("인증번호를 새로 보냅니다."); injeungDasi(); return true }
            var (b, jari) = MalHagi.injeungBeonho(z)
            var su = YemaeDoumi.gosokSutja(z)
            if su.isEmpty { let d = String(z.filter { "0123456789".contains($0) }); if d.count == 6, z.count <= 16 { su = d; if b == nil { b = d } } }   // 「266-844번」 「번호가 266844래」
            if b == nil, let ap = gosokBanjjok, Date().timeIntervalSince(ap.ttae) < 40, !su.isEmpty, ap.su.count + su.count == 6 { b = ap.su + su }
            if let b = b { bat("injeung"); gosokBanjjok = nil; gosokAllida(b.map { String($0) }.joined(separator: " ") + ", 넣고 확인합니다."); injeungNeoki(b); return true }
            if su.count >= 2, su.count <= 5 {
                bat("injeung_banjjok"); gosokBanjjok = (su, Date())
                gosokYeojjum("\(su.map { String($0) }.joined(separator: " ")), 숫자가 \(su.count)자리로 들렸습니다. 나머지 \(6 - su.count)자리를 말씀하시거나 여섯 자리를 처음부터 다시 말씀해 주십시오."); return true
            }
            if su.count > 6 { jari = su.count }
            if jari > 6 { bat("injeung_manha"); gosokBanjjok = nil; gosokYeojjum("숫자가 \(jari)자리로 들렸습니다. 인증번호 여섯 자리만 다시 말씀해 주십시오."); return true }
            if ["인증", "번호", "문자", "동의", "결제"].contains(where: { z.contains($0) }) || z.count <= 3 { bat("injeung_annae"); gosokYeojjum("지금은 인증번호를 기다리고 있습니다. 문자로 온 여섯 자리를 말씀해 주십시오. 문자가 오지 않으면 다시 보내 줘라고 말씀해 주십시오."); return true }
            return false
        }
        // 동의
        if dongui {
            if n == 1 { bat("dongui"); donguiHagi(); return true }
            if n == 2 { bat("dongui_an"); gosokGol(2); return true }
            let dong = ["동의", "동이", "동희", "동위", "동에", "돈의", "통의", "도의", "동의함"].contains(where: { z.contains($0) })
            if YemaeDoumi.gosokAni(z) { bat("dongui_an"); gosokGol(2); return true }
            if dong || YemaeDoumi.gosokYe(z) { bat("dongui"); donguiHagi(); return true }
            if gosokMotbatMal(z) { return false }
            dasiMal("알아듣지 못했습니다. "); return true
        }
        // 자리
        if jariDangye, !binjari.isEmpty {
            func jap(_ k: Int) {
                bat("jari"); gosokAllida("\(k)번 자리를 잡습니다."); jariDangye = false
                web?.evaluateJavaScript("[].forEach.call(document.querySelectorAll('input[name=seatBoxDtl]:checked'), function (x) { if (+x.value !== \(k)) x.click(); })", completionHandler: nil)   // 앞서 고른 자리를 풂
                jariGoreugi(k)
            }
            if z.contains("빈자리") || z.contains("다음") || z.contains("또") || z.contains("더들") || z.contains("더알") || z.contains("더읽") || z.contains("더말") || z.contains("무슨자리") {
                bat("jari_deo")
                if !z.contains("빈자리") { gosokJariDaeum += 12 } else { gosokJariDaeum = 0 }
                if gosokJariDaeum >= binjari.count { gosokJariDaeum = 0 }
                let l = binjari.dropFirst(gosokJariDaeum).prefix(12)
                gosokYeojjum("빈자리는 " + l.map { "\($0)번" }.joined(separator: ", ") + (gosokJariDaeum + 12 < binjari.count ? "이고, 더 있습니다. 더 들으시려면 다음이라고 하십시오. " : "입니다. ") + "몇 번 자리에 앉으시겠습니까?"); return true
            }
            if let n = n {
                if binjari.contains(n) { jap(n) }
                else { bat("jari_eopseum"); let g = binjari.sorted { abs($0 - n) < abs($1 - n) }.prefix(5).sorted(); gosokYeojjum("\(n)번은 빈자리가 아닙니다. 가까운 빈자리는 " + g.map { "\($0)번" }.joined(separator: ", ") + "입니다. 몇 번 자리에 앉으시겠습니까?") }
                return true
            }
            if z.contains("혼자") || z.contains("독석") || z.contains("한자리") { if allim.contains("혼자") || binjari.max() ?? 99 <= 28, let k = binjari.first(where: { $0 % 3 == 0 && $0 <= 27 }) { jap(k); return true } }
            if z.contains("뒤") { jap(binjari.max()!); return true }
            if z.contains("앞") || z.contains("아무") || z.contains("알아서") || z.contains("골라") { jap(binjari.min()!); return true }
            if gosokMotbatMal(z) { return false }
            bat("jari_mot"); gosokYeojjum("알아듣지 못했습니다. 앉으실 자리를 번호로 말씀해 주십시오. 앞자리, 뒷자리, 아무 자리라고 하셔도 됩니다. 빈자리를 다시 들으시려면 빈자리라고 하십시오."); return true
        }
        // 고르기(차편·선택완료·비회원·결제)
        if !gari.isEmpty {
            var g: String? = nil
            if let n = n, n >= 1 { if n <= gari.count { g = gari[n - 1] } }
            else if gari.contains("네이버페이로 결제") {
                let ani = YemaeDoumi.gosokAni(z)
                if ani { g = "결제하지 않기" }
                else if z.contains("토스") || z.contains("도스") || z.contains("또스") { g = "토스페이로 결제" }
                else if z.contains("네이버") || z.contains("내이버") || z.contains("네이브") || z.contains("엔페이") { g = "네이버페이로 결제" }
                else if z.contains("카카오") || z.contains("삼성") || z.contains("카드") || z.contains("페이코") || z.contains("애플") { bat("gyeolje_eopseum"); gosokYeojjum("고속버스 비회원 예매에서 길눈이 도와 드리는 결제는 네이버페이와 토스페이입니다. 1번 네이버페이, 2번 토스페이, 3번 결제하지 않기. 번호나 이름으로 말씀해 주십시오."); return true }
            } else if gari.contains("비회원으로 예매") {
                if z.contains("비회") || z.contains("미회") || z.contains("피회") || z.contains("비원") || z.contains("회원아니") || z.contains("회원이아니") || z.contains("회원안") { g = "비회원으로 예매" }
                else if z.contains("회원") || z.contains("로그인") { g = "회원으로 로그인" }
            } else if gari == ["선택완료"] {
                if YemaeDoumi.gosokAni(z) || z.contains("다른자리") || z.contains("자리바꿔") || z.contains("자리바꾸") || z.contains("다른데") {
                    bat("jari_dasi"); gari = []; jariDangye = true; gosokJariDaeum = 0
                    gosokYeojjum("다른 자리를 고르십시오. 빈자리는 " + binjari.prefix(12).map { "\($0)번" }.joined(separator: ", ") + (binjari.count > 12 ? " 들입니다. " : "입니다. ") + "몇 번 자리에 앉으시겠습니까?"); return true
                }
                if YemaeDoumi.gosokYe(z) || z.contains("선택") || z.contains("완료") || z.contains("이대로") || z.contains("맞") || z.contains("예매해") { g = "선택완료" }
            } else if let r = z.range(of: "[0-9]{1,2}시([0-9]{1,2}분)?", options: .regularExpression) {
                let s = String(z[r]); g = gari.first { $0.replacingOccurrences(of: " ", with: "").hasPrefix(s) }
            }
            if let g = g { bat("gol"); if !g.hasSuffix("로 결제"), g != "결제하지 않기" { gosokAllida(g == "선택완료" ? "이 자리로 합니다." : (g == "비회원으로 예매" ? "비회원으로 예매합니다." : "\(g)입니다.")) }; gilGoreugi(g); return true }
            if gosokMotbatMal(z) { return false }
            dasiMal(n == nil ? "알아듣지 못했습니다. " : "그 번호는 없습니다. "); return true
        }
        // 길눈이 넘기는 중이거나 물음이 없을 때 — 예매 말이 장소 찾기로 새지 않게
        if n != nil || YemaeDoumi.gosokYe(z) || MalHagi.hwaginDap1(z) == .ani || ["동의", "동이", "동희", "결제", "비회원", "선택완료", "인증", "자리", "토스페이", "네이버페이"].contains(where: { z.contains($0) }) && z.count <= 14 {
            bat("gidarim"); gosokAllida(gidarim ? "지금 누리집이 다음 화면을 여는 중입니다. 잠시만 기다려 주십시오." : gosokJigeum); return true
        }
        return false
    }
    /// 숫자만 말씀하셨을 때의 숫자
    static func gosokSutja(_ z: String) -> String {
        var t = z
        for w in ["인증번호", "번호", "나머지", "입니다", "이에요", "예요", "이야", "야", "는", "은"] { t = t.replacingOccurrences(of: w, with: "") }
        let su: [Character: Character] = ["공": "0", "영": "0", "일": "1", "이": "2", "삼": "3", "사": "4", "오": "5", "육": "6", "륙": "6", "칠": "7", "팔": "8", "구": "9"]
        t = String(t.filter { !"-".contains($0) }.map { su[$0] ?? $0 })
        return !t.isEmpty && t.allSatisfy({ "0123456789".contains($0) }) ? t : ""
    }
    /// 예매와 상관없는 말씀 — 전처럼 받음
    private func gosokMotbatMal(_ z: String) -> Bool {
        z.count > 14 || ["날씨", "몇시", "전화", "음악", "라디오", "방송", "소리", "크게", "작게", "빠르", "천천", "찾아", "가자", "어디야", "일정", "기온", "뉴스", "꺼줘", "켜줘", "읽어줘", "시외버스", "고속버스", "비행기", "여객선", "기차", "도움말", "멈추", "멈춰", "배터리"].contains(where: { z.contains($0) })
    }
    /// 지금 단계의 물음을 다시
    private var gosokJigeum: String {
        if gosokMureum == .eopseum, gari.isEmpty, !dongui, !jariDangye, !injeungGidarim, gyeoljeJul.isEmpty, gidarim { return "지금 누리집이 다음 화면을 여는 중입니다. 잠시만 기다려 주십시오." }
        return allim.isEmpty ? "고속버스 예매 화면이 열려 있습니다." : allim
    }
    /// 다른 화면에 가 계시면 예매 화면을 다시 보임 — 하던 데 그대로
    private func gosokBoigi() {
        guard chapyeon != nil else { return }
        if TabGil.shared.tab == 0, gosokWeb?.window != nil { return }
        gosokDolaTtae = Date()
        if TabGil.shared.tab != 0 { TabGil.shared.tab = 0 }
        GilGil.shared.cheotHwamyeon()   // 다른 화면이 위에 열려 있으면 거두고
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { GilGil.shared.path.append(GilHwamyeon.yemae) }
    }
}

/// 2.504.0 (이사장님 12-12 14시 42분 「처음 예매할 때 위치 허용을 묻는 질문이 3개쯤 나왔다」) 예매·조사 누리집이 위치를 물어
///   아이폰이 「위치를 사용하도록 허용하겠습니까」를 누리집마다 띄우던 일 — 예매에는 위치가 필요 없어, 누리집의 위치 묻기를 길눈이 먼저 조용히 거절함
enum YemaeWichiMakgi {
    static let js = "(function(){try{var n=function(s,e){if(e)setTimeout(function(){e({code:1,message:'denied',PERMISSION_DENIED:1})},0);return 0;};if(navigator.geolocation){navigator.geolocation.getCurrentPosition=n;navigator.geolocation.watchPosition=n;navigator.geolocation.clearWatch=function(){};}}catch(x){}})();"
    static func butigi(_ cf: WKWebViewConfiguration) {
        cf.userContentController.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: false))
    }
}

struct YemaeWeb: UIViewRepresentable {
    static let kobusUA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    static let kobusJs = "(function(){try{var d=function(k,v){Object.defineProperty(Navigator.prototype,k,{get:function(){return v},configurable:true})};d('platform','Win32');d('maxTouchPoints',0);}catch(e){}})();"
    func makeUIView(context: Context) -> WKWebView {
        if YemaeDoumi.shared.chapyeon?.jong == "hanggong_yb", let w = YbGyeolje.shared.jikin, YemaeDoumi.shared.web === w { w.removeFromSuperview(); return w }   // 2.516.25 비행기 결제 화면을 나갔다 돌아오셔도 그대로
        if YemaeDoumi.shared.chapyeon?.jong == "siwoe", let w = TxGyeolje.shared.jikin, YemaeDoumi.shared.web === w { w.removeFromSuperview(); return w }   // 2.516.25
        return YemaeWeb.mandeum()
    }
    static func mandeum() -> WKWebView {
        let cf = WKWebViewConfiguration()
        YemaeWichiMakgi.butigi(cf)
        cf.userContentController.add(YemaeDoumi.shared, name: "gilnun")
        cf.preferences.javaScriptCanOpenWindowsAutomatically = true   // 2.504.0 (261217-I121) 결제 창이 막히지 않게
        // 2.504.0 (261213-I110, 이사장님 15시 56분 「1」) 항공사 예매 화면도 컴퓨터 화면으로 — 휴대폰이면 에어부산·트리니티·파라타가 휴대폰 전용 누리집으로 넘겨 대본이 시작도 못 함
        // 2.504.0 (261213-I117, 서버 크롬 진단 12-13 19시 46분) 고속버스·시외버스도 휴대폰이면 휴대폰 전용 화면으로 넘어가 대본이 멈춤 — 컴퓨터 화면으로. 여객선은 휴대폰 화면에서만 되므로 그대로
        let hanggong = YemaeDoumi.shared.chapyeon.map { $0.jong.hasPrefix("hanggong") || $0.jong == "gosok" || $0.jong == "siwoe" } ?? false
        if hanggong { cf.defaultWebpagePreferences.preferredContentMode = .desktop }
        let w = WKWebView(frame: YemaeDoumi.shared.chapyeon?.jong == "gosok" ? GosokWebTeul.cheot : .zero, configuration: cf)   // 2.516.25 고속버스는 열 때부터 넓게
        if hanggong { w.customUserAgent = HanggongJosa.keomUA }
        // 2.516.22 (이사장님 2027-01-01 16시 46분 「그래」) 고속버스 누리집만 윈도 컴퓨터로 알림(휴대폰 첫 화면으로 가던 진짜 까닭은 창 폭 — 2.516.23 YemaeDoumiView)
        if YemaeDoumi.shared.chapyeon?.jong == "gosok" {
            w.customUserAgent = YemaeWeb.kobusUA
            w.configuration.userContentController.addUserScript(WKUserScript(source: YemaeWeb.kobusJs, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        }
        YemaeDoumi.shared.butigi(w)
        w.uiDelegate = YemaeDoumi.shared
        w.isUserInteractionEnabled = !YemaeDoumi.shared.gidarim
        YemaeDoumi.shared.web = w
        YemaeDoumi.shared.gosokButdeum(w)
        #if targetEnvironment(simulator)
        // 말 시험에서만 — 흉내 기계는 외국이라 고속버스 누리집에 닿지 못해, 같은 차례로 움직이는 흉내 누리집을 엶(폰에는 들어가지 않음)
        if YemaeDoumi.shared.chapyeon?.jong == "siwoe", let n = ProcessInfo.processInfo.environment["SIHUM_TX_NURI"], let u = URL(string: n) { w.load(URLRequest(url: u)); return w }
        if YemaeDoumi.shared.chapyeon?.jong == "hanggong_yb", let n = ProcessInfo.processInfo.environment["SIHUM_YB_NURI"], let u = URL(string: n) { w.load(URLRequest(url: u)); return w }
        if YemaeDoumi.shared.chapyeon?.jong == "gosok", let n = ProcessInfo.processInfo.environment["SIHUM_KOBUS"], let u = URL(string: n) { w.load(URLRequest(url: u)); return w }
        if let n = ProcessInfo.processInfo.environment["SIHUM_DAREUN"], let u = URL(string: n) { w.load(URLRequest(url: u)); return w }
        #endif
        if let u = URL(string: YemaeDoumi.shared.chapyeon?.juso ?? "https://www.kobus.co.kr/mrs/rotinf.do") { w.load(URLRequest(url: u)) }
        return w
    }
    func updateUIView(_ w: WKWebView, context: Context) {}
    static func dismantleUIView(_ w: WKWebView, coordinator: ()) {
        w.configuration.userContentController.removeScriptMessageHandler(forName: "gilnun")
    }
}

/// 2.516.25 고속버스 누리집을 담는 틀 — 다른 화면에 다녀오셔도 하던 누리집을 그대로 다시 담고, 폭을 늘 1024 이상으로 지킴(좁아지면 누리집이 휴대폰 첫 화면으로 보냄)
struct GosokWebTeul: UIViewRepresentable {
    static let cheot = CGRect(x: 0, y: 0, width: 1024, height: 1400)
    final class Teul: UIView {
        override func layoutSubviews() {
            super.layoutSubviews()
            for v in subviews { v.frame = CGRect(x: 0, y: 0, width: max(1024, bounds.width), height: max(600, bounds.height)) }
        }
    }
    func makeUIView(context: Context) -> Teul { let t = Teul(frame: GosokWebTeul.cheot); t.clipsToBounds = true; damgi(t); return t }
    func updateUIView(_ t: Teul, context: Context) {}
    private func damgi(_ t: Teul) {
        let w = YemaeDoumi.shared.gosokButdeunWeb ?? YemaeWeb.mandeum()
        w.removeFromSuperview(); t.addSubview(w); t.setNeedsLayout()
    }
    static func dismantleUIView(_ t: Teul, coordinator: ()) {}
}

/// 누리집이 띄운 결제 창을 그대로 보여 줌
struct GyeoljeWeb: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ w: WKWebView, context: Context) {}
}

/// 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 물음 하나, 고를 것 한 줄에 하나씩
///   보이스오버: 아래로 쓸면 다음, 위로 쓸면 앞, 두 번 두드리면 고름(왼쪽·오른쪽으로 쓸어도 됨)
struct GoreugiView: View {
    let jemok: String; let mureum: String; let gari: [String]
    let goreum: (Int) -> Void; let dwiro: (() -> Void)?
    @AccessibilityFocusState private var jul: Int?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if !jemok.isEmpty { Text(jemok).font(.title.bold()).accessibilityAddTraits(.isHeader) }
                Text(mureum).font(.title3).frame(maxWidth: .infinity, alignment: .leading)
                ForEach(Array(gari.enumerated()), id: \.offset) { i, g in
                    Button("\(i + 1)번, \(g)") { goreum(i) }
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($jul, equals: i)
                        .accessibilityAdjustableAction { b in jul = b == .decrement ? min(i + 1, gari.count - 1) : max(i - 1, 0) }
                        .accessibilityAction { goreum(i) }
                }
                if !gari.isEmpty { Button("다시 듣기") { YemaeDoumi.shared.dasiDeutgi() }.buttonStyle(KeunDanchu()) }
                if let f = dwiro { Button("앞으로 돌아가기") { f() }.buttonStyle(KeunDanchu()) }
                Button("예매 그만두기") { YemaeDoumi.shared.geumanDugi() }.buttonStyle(KeunDanchu())
            }
            .padding(.horizontal)
        }
    }
}

struct YemaeDoumiView: View {
    @ObservedObject private var d = YemaeDoumi.shared
    var body: some View {
        ZStack {
            if d.chapyeon != nil { nurijip.accessibilityHidden(d.gandan) }
            if d.gandan {
                Group {
                    if let p = d.pan { GoreugiView(jemok: p.jemok, mureum: p.mureum, gari: p.gari, goreum: { d.panGol($0) }, dwiro: p.dwiro == nil ? nil : { d.dwiroGagi() }) }
                    else { GoreugiView(jemok: d.gari.isEmpty ? "예매하는 중" : d.jemok, mureum: d.allim, gari: d.gari, goreum: { i in if i < d.gari.count { d.gilGoreugi(d.gari[i]) } }, dwiro: d.dwiIt ? { d.dwiroGagi() } : nil) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(UIColor.systemBackground))
            }
        }
        .navigationTitle(d.pan?.jemok == "탈것" ? "무엇으로 가실지 고르기" : (d.gandan ? "비행기 예매" : "\(d.chapyeon?.ireum ?? "버스") 예매 도우미"))   // 2.516.4 과제 15 탈것 고르기는 예매가 아님
    }
    private var nurijip: some View {
        VStack(spacing: 8) {
            Text(d.allim).font(.title3).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.updatesFrequently)
            if let h = d.hwagin, d.gosokMureum != .hwagin {
                Text("누리집이 묻습니다. \(h)")
                HStack {
                    Button("예") { d.hwaginDap(true) }.buttonStyle(KeunDanchu())
                    Button("아니요") { d.hwaginDap(false) }.buttonStyle(KeunDanchu())
                }
            }
            if d.jariDangye && !d.binjari.isEmpty {
                Text("빈 자리 \(d.binjari.count)석 — 번호를 누르시면 그 자리를 잡습니다").font(.headline)
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(d.binjari, id: \.self) { n in
                            Button("\(n)번") { d.jariGoreugi(n) }.buttonStyle(KeunDanchu())
                        }
                    }
                }
            }
            ForEach(d.gari, id: \.self) { g in
                Button(g) { d.gilGoreugi(g) }.buttonStyle(KeunDanchu())
            }
            if d.chapyeon?.jong == "gosok", d.dongui || d.gosokMureum != .eopseum {   // 2.516.25 말과 같은 번호로
                ForEach(Array(d.gosokBogi.enumerated()), id: \.offset) { i, g in
                    Button("\(i + 1)번 \(g)") { d.gosokGol(i + 1) }.buttonStyle(KeunDanchu())
                }
            } else if d.dongui {
                Button("동의하고 다음") { d.donguiHagi() }.buttonStyle(KeunDanchu())
            }
            if d.seungaekMureum {
                Button("내 정보로 채우기") { d.seungaekChaeugi() }.buttonStyle(KeunDanchu())
                Button("직접 넣기") { d.seungaekJikjeop() }.buttonStyle(KeunDanchu())
            }
            if d.iljeongMureum, d.gosokMureum != .iljeong {
                Button("일정에 넣기") { d.iljeongNeoki() }.buttonStyle(KeunDanchu())
                Button("넣지 않고 닫기") { d.dakgi() }.buttonStyle(KeunDanchu())
            }
            ZStack {
                if d.chapyeon?.jong == "gosok" {
                    // 2.516.23 고속버스 누리집은 창 폭이 768보다 좁으면 휴대폰 첫 화면(mblIdx)으로 보냄(01-01 18시 20분 컴퓨터 크롬으로 폭을 바꿔 가며 확인) — 창을 1024로 열고 화면에 맞게 줄여 보임. 다른 예매는 그대로
                    GeometryReader { g in
                        let pok = max(1024, g.size.width), bae = max(g.size.width, 1) / pok
                        GosokWebTeul().frame(width: pok, height: max(g.size.height, 1) / bae).scaleEffect(bae, anchor: .topLeading)
                    }
                    .clipped()
                    .accessibilityHidden(d.gyeoljeWeb != nil)
                } else {
                    YemaeWeb().accessibilityHidden(d.gyeoljeWeb != nil)
                }
                if let p = d.gyeoljeWeb { GyeoljeWeb(web: p).id(ObjectIdentifier(p)) }
            }
            if d.gyeoljeWeb != nil { Button("새 창 닫기") { d.gyeoljeDakgi() }.buttonStyle(KeunDanchu()) }
            Button("예매 도우미 닫기") { d.dakgi() }.buttonStyle(KeunDanchu())
        }
        .padding(.horizontal)
    }
}

// MARK: - 2.504.0 (이사장님 2026-12-11 15시 44분 「그래」) 비행기표 한꺼번에 찾기
//   「18일 김포에서 제주 가는 비행기표 있는지 찾아 줘」 — 그 노선 항공사 누리집을 폰 안에서 화면 없이 한꺼번에 열어
//   조사만 하고(GILNUN_P.josa), 자리 있는 편과 값을 모아 싼 순서로 읽어 드림. 고르기·로그인·결제는 하지 않음.
//   좁히기(오전만·대한항공만·10만 원 아래)와 「1번 예매해 줘」는 말로 하기에서.
struct JosaPyeon {
    let hoesa: String; let jong: String; let sigan: String; let pm: String; let unim: String; let won: Int; let seok: Int?; let unhang: String
}

final class HanggongJosa: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    static let shared = HanggongJosa()
    /// 항공사 이름 → 예매 도우미 종류(대본)
    static let jongMap: [String: String] = ["대한항공": "hanggong", "아시아나항공": "hanggong", "제주항공": "hanggong_7c", "진에어": "hanggong_lj", "티웨이항공": "hanggong_tw", "트리니티항공": "hanggong_tw", "에어부산": "hanggong_bx", "에어서울": "hanggong_rs", "이스타항공": "hanggong_ze", "파라타항공": "hanggong_we", "플라이강원": "hanggong_we"]
    static let ireumMap: [String: String] = ["hanggong": "대한항공", "hanggong_7c": "제주항공", "hanggong_lj": "진에어", "hanggong_tw": "트리니티항공", "hanggong_bx": "에어부산", "hanggong_rs": "에어서울", "hanggong_ze": "이스타항공", "hanggong_we": "파라타항공", "hanggong_yb": "노랑풍선"]
    /// 2.504.0 (261213-I110, 이사장님 12-13 14시 57분 「1」) 서버가 찾는 곳 — 나머지는 항공사가 서버를 막아 폰이 찾음
    static let seobeoJong: Set<String> = ["hanggong", "hanggong_rs"]
    /// 2.504.0 (261213-I110) 폰은 컴퓨터 화면으로 엶(사파리 「데스크톱 웹사이트 요청」과 같음) — 휴대폰 전용 누리집으로 넘어가 대본이 길을 잃던 일
    static let keomUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Safari/605.1.15"
    static let gidarimCho = 110.0
    /// 2.504.0 (261213-I114, 이사장님 16시 17분 「1」) 회원만 예매되는 곳(에어부산·에어서울은 비회원 예매 없음, 트리니티는 비회원 인증번호가 그림) — 읽을 때 「회원만 예매 가능」을 붙임
    ///   2.504.0 (261213-I116) 노랑풍선은 비회원으로 모든 항공사가 되므로 비워 둠(항공사별 누리집으로 돌아가면 다시 채움: 에어부산·에어서울·트리니티항공)
    static let hoewonMan: Set<String> = []
    /// 2.504.0 (261213-I114) 항공사 예약센터(두 곳 이상에서 맞대어 확인, 2026-12-13)
    static let yeyakJeonhwa: [String: String] = ["대한항공": "15882001", "제주항공": "15991500", "진에어": "16006200", "트리니티항공": "16888686", "에어부산": "16663060", "에어서울": "18008100", "이스타항공": "15440080", "파라타항공": "18008877"]
    /// 마지막으로 고르신 편(전화 예매에 씀)
    var majimakGoreun: (pyeon: JosaPyeon, ttae: Date)?
    var baram: Int?   // 말씀하신 시각(분)

    private var webs: [WKWebView] = []
    private var jongOf: [ObjectIdentifier: String] = [:]
    private var daebon: [String: String] = [:]
    private var namun: Set<String> = []
    private var moduSu = 0
    private var mok: [JosaPyeon] = []
    private var mot: [String] = []
    private var pJson = ""
    private var kkeut: ((String) -> Void)? = nil
    private var bun = 0
    private var sigyeBun = 0
    private var seobeoGidarim = false
    private var eumTimer: Timer? = nil
    private var jeonIdle = false
    private var dwiroGam = false
    private var jusoOf: [String: String] = [:]
    private var seobeoBon: Set<String> = []
    private(set) var dolgo = false
    /// 마지막 결과(싼 순)와 지금 좁힌 목록·읽은 자리
    var gyeolgwa: [JosaPyeon] = []
    var boyeojun: [JosaPyeon] = []
    var ilgeunSu = 0
    var gyeolgwaTtae = Date.distantPast
    var chul = "", dochak = "", nal = ""

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(dwiroGa), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(apeuroOm), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    /// hoesa: 그 노선에서 찾은 항공사 이름들. kkeut: 다 모은 뒤 읽을 말
    func sijak(chul: String, dochak: String, nal: String, hoesa: [String], kkeut: @escaping (String) -> Void) {
        if dolgo { kkeut("지금 빈자리를 찾고 있습니다. 조금만 기다려 주십시오."); return }
        // 2.504.0 (261213-I116, 이사장님 12-13 18시 52분·57분 「1」) 항공사 8곳을 하나씩 열지 않고 노랑풍선 한 곳에서 모든 항공사를 찾음(항공사별 찾기는 꺼 둠)
        let jongs: [String] = ["hanggong_yb"]
        self.chul = chul; self.dochak = dochak; self.nal = nal
        self.kkeut = kkeut; mok = []; mot = []; namun = Set(jongs); moduSu = jongs.count; dolgo = true; bun += 1; dwiroGam = false; jusoOf = [:]
        let p: [String: Any] = ["chul": chul, "dochak": dochak, "nal": nal, "sigan": "", "maesu": "1", "josa": true]
        pJson = (try? JSONSerialization.data(withJSONObject: p)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        Girok.shared.namgi("josa_sijak", ["chul": chul, "dochak": dochak, "su": String(jongs.count)])
        // 2.504.0 (261213-I110) 찾는 동안 화면이 꺼지지 않게(꺼지면 아이폰이 누리집을 멈춤)
        jeonIdle = UIApplication.shared.isIdleTimerDisabled
        UIApplication.shared.isIdleTimerDisabled = true
        eumSijak()
        let myBun = bun
        let seobeo = jongs.filter { HanggongJosa.seobeoJong.contains($0) }
        let pon = jongs.filter { !HanggongJosa.seobeoJong.contains($0) }
        for j in pon { ponYeolgi(j, myBun) }
        if !seobeo.isEmpty { seobeoChatgi(seobeo, myBun) }
        sigyeGeolgi(myBun)
    }

    /// 2.504.0 (261213-I110) 「그만」 — 찾기를 멈추고 아무것도 읽지 않음
    func geuman() {
        guard dolgo else { return }
        bun += 1
        dolgo = false; seobeoGidarim = false
        for w in webs { dateum(w) }
        webs = []; namun = []
        eumKkeum()
        UIApplication.shared.isIdleTimerDisabled = jeonIdle
        kkeut = nil
        Girok.shared.namgi("josa_geuman", [:])
    }

    private func ponYeolgi(_ j: String, _ myBun: Int) {
        let c = YemaeChapyeon(chulK: "", chul: chul, dochakK: "", dochak: dochak, nal: nal, sigan: "", jong: j)
        jusoOf[j] = c.juso
        Task {
            if self.daebon[j] == nil, let d = try? await Tongsin.shared.getSae(c.daebon, [:]), let s = String(data: d, encoding: .utf8) { await MainActor.run { self.daebon[j] = s } }
            await MainActor.run { if self.bun == myBun && self.namun.contains(j) { self.yeolgi(j, c.juso) } }
        }
    }

    /// 기다리는 시간(1분 50초) — 길눈으로 돌아오면 다시 셈
    private func sigyeGeolgi(_ myBun: Int) {
        sigyeBun += 1
        let mySigye = sigyeBun
        DispatchQueue.main.asyncAfter(deadline: .now() + HanggongJosa.gidarimCho) { [weak self] in
            guard let self = self, self.bun == myBun, self.sigyeBun == mySigye, self.dolgo else { return }
            for j in self.namun { self.mot.append(HanggongJosa.ireumMap[j] ?? j) }
            self.namun = []; self.seobeoGidarim = false; self.majim()
        }
    }

    // MARK: 2.504.0 (261213-I110) 서버에 묻기(대한항공·에어서울) — 안 되면 폰이 직접 엶

    private func seobeoChatgi(_ seobeo: [String], _ myBun: Int) {
        seobeoGidarim = true
        Task {
            var id = ""
            if let d = try? await Tongsin.shared.getSae("/hanggong/sijak", ["chul": self.chul, "dochak": self.dochak, "nal": self.nal]),
               let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let i = o["id"] as? String { id = i }
            if id.isEmpty {
                await MainActor.run { self.seobeoMot(seobeo, myBun, "sijak") }
                return
            }
            Girok.shared.namgi("josa_seobeo_sijak", ["su": String(seobeo.count)])
            await MainActor.run { self.seobeoBon = [] }
            let sijakTtae = Date()
            while Date().timeIntervalSince(sijakTtae) < HanggongJosa.gidarimCho - 5 {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                if await MainActor.run(body: { self.bun != myBun || !self.dolgo }) { return }
                guard let d = try? await Tongsin.shared.getSae("/hanggong/bogi", ["id": id]),
                      let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { continue }
                let kk = (o["kkeut"] as? [[String: Any]]) ?? []
                let da = (o["da"] as? Bool) ?? false
                let l = ((o["mok"] as? [[String: Any]]) ?? []).map { x in
                    JosaPyeon(hoesa: (x["hoesa"] as? String) ?? "", jong: (x["jong"] as? String) ?? "", sigan: (x["sigan"] as? String) ?? "", pm: (x["pm"] as? String) ?? "",
                              unim: (x["unim"] as? String) ?? "", won: (x["won"] as? NSNumber)?.intValue ?? 0, seok: (x["seok"] as? NSNumber)?.intValue, unhang: (x["unhang"] as? String) ?? "")
                }
                let stop: Bool = await MainActor.run {
                    guard self.bun == myBun, self.dolgo else { return true }
                    for k in kk {
                        guard let j = k["jong"] as? String, !self.seobeoBon.contains(j) else { continue }
                        self.seobeoBon.insert(j)
                        if (k["sangtae"] as? String) == "mot" { self.ponYeolgi(j, myBun) }   // 서버가 못 본 곳은 폰이 다시
                        else { self.namun.remove(j); self.danOllim() }
                    }
                    if da {
                        self.mok += l
                        self.seobeoGidarim = false
                        Girok.shared.namgi("josa_seobeo_kkeut", ["su": String(l.count)])
                        if self.namun.isEmpty { self.majim() }
                        return true
                    }
                    return false
                }
                if stop { return }
            }
            await MainActor.run { self.seobeoMot(seobeo.filter { !self.seobeoBon.contains($0) }, myBun, "sigan") }
        }
    }

    private func seobeoMot(_ js: [String], _ myBun: Int, _ wae: String) {
        guard bun == myBun, dolgo else { return }
        Girok.shared.namgi("josa_seobeo_mot", ["wae": wae])
        seobeoGidarim = false
        for j in js where namun.contains(j) { ponYeolgi(j, myBun) }
        if namun.isEmpty { majim() }
    }

    // MARK: 2.504.0 (261213-I110) 앞화면 지키기 — 뒤로 가거나 잠기면 아이폰이 누리집을 멈추므로, 돌아오면 남은 곳을 다시 엶

    @objc private func dwiroGa() {
        if dolgo { dwiroGam = true; Girok.shared.namgi("josa_dwiro", ["namun": String(namun.count)]) }
    }

    @objc private func apeuroOm() {
        guard dolgo, dwiroGam else { return }
        dwiroGam = false
        let myBun = bun
        let dasi = webs.compactMap { jongOf[ObjectIdentifier($0)] }
        for w in webs { dateum(w) }
        webs = []
        for j in dasi where namun.contains(j) { if let u = jusoOf[j] { yeolgi(j, u) } }
        sigyeGeolgi(myBun)
        Girok.shared.namgi("josa_dasi", ["su": String(dasi.count)])
        MalHagi.shared.jungganMal("화면을 켜 두셔야 찾을 수 있습니다.")
    }

    // MARK: 2.504.0 (261213-I110) 진행 음향 — 한 곳 끝날 때마다 한 단계 높게, 그사이 같은 음을 1초마다

    private var danSu: Int { max(0, moduSu - namun.count) }
    private func eumDan() -> Int { moduSu <= 1 ? 0 : min(7, danSu * 7 / max(1, moduSu - 1)) }

    private func eumSijak() {
        eumTimer?.invalidate()
        SoriEngine.shared.sori(.josaDan(0))
        eumTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self, self.dolgo else { return }
            SoriEngine.shared.sori(.josaDan(self.eumDan()))
        }
    }

    private func danOllim() {
        guard dolgo, !namun.isEmpty else { return }
        eumTimer?.fireDate = Date().addingTimeInterval(1.0)
        SoriEngine.shared.sori(.josaDan(eumDan()))
    }

    private func eumKkeum() { eumTimer?.invalidate(); eumTimer = nil }

    /// 화면 뒤(맨 아래)에 보이지 않게 붙여 염 — 2.504.0 (261213-I110) 컴퓨터 화면 크기·데스크톱 누리집으로
    private func yeolgi(_ j: String, _ juso: String) {
        guard daebon[j] != nil, let u = URL(string: juso) else { wanryo(j, nil); return }
        let cf = WKWebViewConfiguration()
        YemaeWichiMakgi.butigi(cf)
        cf.userContentController.add(self, name: "gilnun")
        cf.websiteDataStore = .nonPersistent()   // 조사는 로그인과 상관없이
        cf.defaultWebpagePreferences.preferredContentMode = .desktop
        let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 1280, height: 900), configuration: cf)
        w.customUserAgent = HanggongJosa.keomUA
        w.navigationDelegate = self; w.uiDelegate = self
        w.isUserInteractionEnabled = false; w.accessibilityElementsHidden = true; w.alpha = 0.01
        if let win = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first { win.insertSubview(w, at: 0) }
        jongOf[ObjectIdentifier(w)] = j
        webs.append(w)
        w.load(URLRequest(url: u))
    }

    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        guard let j = jongOf[ObjectIdentifier(w)], let s = daebon[j] else { return }
        w.evaluateJavaScript("window.GILNUN_P = \(pJson);\n" + s, completionHandler: nil)
    }
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) { completionHandler(true) }
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }

    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let w = m.webView, let j = jongOf[ObjectIdentifier(w)], let s = m.body as? String, let d = s.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
        let dangye = (o["dangye"] as? String) ?? ""
        DispatchQueue.main.async {
            if dangye == "josa" {
                let hoesa = (o["hoesa"] as? String) ?? (HanggongJosa.ireumMap[j] ?? "")
                let l = ((o["mok"] as? [[String: Any]]) ?? []).map { x in
                    JosaPyeon(hoesa: ((x["hoesa"] as? String) ?? "").isEmpty ? hoesa : (x["hoesa"] as? String ?? hoesa), jong: j, sigan: (x["sigan"] as? String) ?? "", pm: (x["pm"] as? String) ?? "", unim: (x["unim"] as? String) ?? "",
                              won: (x["won"] as? NSNumber)?.intValue ?? 0, seok: (x["seok"] as? NSNumber)?.intValue, unhang: (x["unhang"] as? String) ?? "")
                }
                self.wanryo(j, l)
            } else if dangye == "jikjeop" || dangye == "eopseum" {
                self.wanryo(j, [])   // 그 항공사엔 이 노선·날짜가 없음
            }
        }
    }

    /// 한 항공사 끝 — l이 nil이면 보지 못함
    private func wanryo(_ j: String, _ l: [JosaPyeon]?) {
        guard namun.contains(j) else { return }
        namun.remove(j)
        if let l = l { mok += l } else { mot.append(HanggongJosa.ireumMap[j] ?? j) }
        if let i = webs.firstIndex(where: { jongOf[ObjectIdentifier($0)] == j }) { let w = webs.remove(at: i); dateum(w) }
        danOllim()
        if namun.isEmpty && !seobeoGidarim { majim() }
    }

    private func dateum(_ w: WKWebView) {
        w.stopLoading(); w.configuration.userContentController.removeScriptMessageHandler(forName: "gilnun"); w.removeFromSuperview()
        jongOf[ObjectIdentifier(w)] = nil
    }

    private func majim() {
        guard dolgo else { return }
        dolgo = false
        for w in webs { dateum(w) }
        webs = []
        eumKkeum()
        UIApplication.shared.isIdleTimerDisabled = jeonIdle
        gyeolgwa = mok.sorted { $0.won != $1.won ? $0.won < $1.won : $0.sigan < $1.sigan }
        boyeojun = pyeonMan(gyeolgwa); ilgeunSu = 0; gyeolgwaTtae = Date()
        Girok.shared.namgi("josa_kkeut", ["su": String(gyeolgwa.count), "mot": mot.joined(separator: ",")])
        var m = gyeolgwa.isEmpty ? "그날 \(chul)에서 \(dochak) 가는 비행기 가운데 인터넷으로 자리가 남은 편을 찾지 못했습니다." : ilgeum(meori: "\(chul)에서 \(dochak), ")
        if !mot.isEmpty { m += " \(mot.joined(separator: ", "))은 이번에 보지 못했습니다." }
        // 2.504.0 (261213-I110) 마침 음을 내고 결과를 읽음
        SoriEngine.shared.sori(.josaKkeut)
        let k = kkeut; kkeut = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { k?(m) }
    }

    static func wonMal(_ n: Int) -> String { let f = NumberFormatter(); f.numberStyle = .decimal; return (f.string(from: NSNumber(value: n)) ?? "\(n)") + "원" }
    static func siganMal(_ s: String) -> String {
        let p = s.split(separator: ":"); guard p.count == 2, let h = Int(p[0]), let mi = Int(p[1]) else { return s }
        return "\(h)시" + (mi > 0 ? " \(mi)분" : "")
    }
    /// 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 바라시는 시각(분) — 말씀하신 시각에서 가까운 편부터
    static func siganBun(_ t: String) -> Int? {
        let z = t.replacingOccurrences(of: " ", with: "")
        guard let r = z.range(of: "[0-9]{1,2}시([0-9]{1,2}분)?", options: .regularExpression) else { return nil }
        let p = String(z[r]).components(separatedBy: "시"); guard var h = Int(p[0]) else { return nil }
        let mi = Int(p.count > 1 ? p[1].replacingOccurrences(of: "분", with: "") : "") ?? 0
        if ["오후", "저녁", "밤"].contains(where: { z.contains($0) }), h < 12 { h += 12 }
        if ["오전", "새벽", "아침"].contains(where: { z.contains($0) }), h == 12 { h = 0 }
        return h * 60 + mi
    }
    private static func bun(_ s: String) -> Int { let p = s.split(separator: ":"); return p.count == 2 ? (Int(p[0]) ?? 0) * 60 + (Int(p[1]) ?? 0) : 0 }
    /// 같은 비행기를 한 줄로(가장 싼 값) — 좌석 종류는 그 다음에 고르심
    func pyeonMan(_ l: [JosaPyeon]) -> [JosaPyeon] {
        var bon = Set<String>(), o: [JosaPyeon] = []
        for x in l.sorted(by: { $0.won < $1.won }) where bon.insert("\(x.sigan) \(x.hoesa) \(x.pm)").inserted { o.append(x) }
        guard let b = baram else { return o }
        return o.sorted { let a = abs(HanggongJosa.bun($0.sigan) - b), c = abs(HanggongJosa.bun($1.sigan) - b); return a != c ? a < c : $0.won < $1.won }
    }
    func seokJong(_ x: JosaPyeon) -> [JosaPyeon] {
        var bon = Set<String>()
        return gyeolgwa.filter { $0.sigan == x.sigan && $0.hoesa == x.hoesa && $0.pm == x.pm }.sorted { $0.won < $1.won }.filter { bon.insert($0.unim).inserted }
    }
    /// 찾은 비행기를 고르는 화면으로
    func pyeonPan() {
        guard !boyeojun.isEmpty else { return }
        let l = boyeojun
        YemaeDoumi.shared.panYeolgi(YemaeDoumi.GoreugiPan(jemok: "비행기", mureum: "\(chul)에서 \(dochak) 가는 비행기를 골라 주십시오.",
            gari: l.map { "\($0.hoesa)\($0.unhang.isEmpty ? "" : "(\($0.unhang) 운항)") \(HanggongJosa.siganMal($0.sigan)), \(HanggongJosa.wonMal($0.won))부터" },
            mokrok: true, goreum: { n in HanggongJosa.shared.majimakGoreun = (l[n], Date()); YemaeDoumi.shared.pyeonYeolgi(l[n]) }, dwiro: nil))
    }
    /// 지금 좁힌 목록에서 다음 다섯을 읽음
    func ilgeum(meori: String) -> String {
        guard !boyeojun.isEmpty else { return meori + "그 조건에 맞는 편이 없습니다. 전체 다시라고 하시면 모두 다시 읽어 드립니다." }
        let si = ilgeunSu
        if si == 0 { pyeonPan() }
        let ggeut = min(si + 5, boyeojun.count)
        var hang: [String] = []
        for i in si..<ggeut {
            let x = boyeojun[i]
            hang.append("\(i + 1)번, \(x.hoesa)" + (x.unhang.isEmpty ? "" : "(\(x.unhang) 운항)") + " \(HanggongJosa.siganMal(x.sigan)), \(HanggongJosa.wonMal(x.won))부터" + (x.seok != nil ? ", \(x.seok!)석" : "") + (HanggongJosa.hoewonMan.contains(x.hoesa) ? ", 회원만 예매 가능" : ""))
        }
        ilgeunSu = ggeut
        var m = meori + (si == 0 ? "자리가 남은 편이 \(boyeojun.count)개입니다. \(baram == nil ? "싼 순서로" : "말씀하신 시각에서 가까운 순서로") " : "") + hang.joined(separator: ". ") + "."
        if ggeut < boyeojun.count { m += " 더 들으시려면 더 알려 줘라고 하십시오." }
        if si == 0 { m += " 오전만, 오후만, 대한항공만, 10만 원 아래처럼 좁히실 수 있고, 예매하실 편은 2번으로 예매해 줘, 또는 대한항공 10시 예매해 줘처럼 말씀해 주십시오." }
        return m
    }
}
