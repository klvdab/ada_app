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
    var daebon: String { ["bae": "yemae_bae.js", "siwoe": "yemae_txbus.js", "hanggong": "yemae_ke.js", "hanggong_7c": "yemae_7c.js", "hanggong_lj": "yemae_lj.js", "hanggong_tw": "yemae_tw.js", "hanggong_bx": "yemae_bx.js", "hanggong_rs": "yemae_rs.js", "hanggong_ze": "yemae_ze.js", "hanggong_we": "yemae_we.js"][jong] ?? "yemae_kobus.js" }
    var juso: String { ["bae": "https://island.theksa.co.kr/page/booking", "siwoe": "https://txbus.t-money.co.kr/main.do", "hanggong": "https://www.koreanair.com/booking/search", "hanggong_7c": "https://www.jejuair.net/ko/ibe/booking/Availability.do", "hanggong_lj": "https://www.jinair.com/booking/index", "hanggong_tw": "https://www.trinityairways.com/app/main", "hanggong_bx": "https://www.airbusan.com/content/individual/", "hanggong_rs": "https://flyairseoul.com/CW/ko/main.do", "hanggong_ze": "https://main.eastarjet.com/", "hanggong_we": "https://www.parataair.com/ko"][jong] ?? "https://www.kobus.co.kr/mrs/rotinf.do" }
    var ireum: String { ["bae": "여객선", "siwoe": "시외버스", "hanggong": "비행기", "hanggong_7c": "비행기", "hanggong_lj": "비행기", "hanggong_tw": "비행기", "hanggong_bx": "비행기", "hanggong_rs": "비행기", "hanggong_ze": "비행기", "hanggong_we": "비행기"][jong] ?? "고속버스" }
}

final class YemaeDoumi: NSObject, ObservableObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    static let shared = YemaeDoumi()

    /// 가장 최근에 말로 찾은 고속버스 결과(「17시 차 예매해 줘」에 씀)
    var majimakChatgi: (chulK: String, chul: String, dochakK: String, dochak: String, nal: String, sigan: [String], jong: String)?

    @Published var chapyeon: YemaeChapyeon?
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
    private var doDal = false
    /// 2.504.0 (이사장님 2026-12-11 14시 4분 「1」 보완 1 로그인 유지) 로그인 화면 첫 안내 때 한 번만 덧붙임
    private var loginTip = false
    private var hwaginKkeut: ((Bool) -> Void)?
    private var jadong = true
    private var daebon = ""
    weak var web: WKWebView?

    func sijak(_ c: YemaeChapyeon) {
        chapyeon = c; allim = "\(c.ireum) 예매 화면을 엽니다."; binjari = []; jariDangye = false; jikjeop = false; dongui = false; gari = []; jadong = true; hwagin = nil; iljeongMureum = false; doDal = false; loginTip = false
        Girok.shared.namgi("yemae_doumi_sijak", ["chul": c.chul, "dochak": c.dochak, "sigan": c.sigan])
        SoriEngine.shared.mal("\(c.chul)에서 \(c.dochak) 가는 \(c.sigan) \(c.ireum) 예매를 시작합니다. 길눈이 " + (c.jong == "bae" ? "배편과 객실까지" : (c.jong.hasPrefix("hanggong") ? "항공편과 운임까지" : "차편과 자리까지")) + " 채워 드립니다.")
        TabGil.shared.tab = 0
        GilGil.shared.cheotHwamyeon()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.yemae) }
        Task {
            if let d = try? await Tongsin.shared.getSae(c.daebon, [:]), let s = String(data: d, encoding: .utf8) {
                await MainActor.run { self.daebon = s; if let w = self.web { self.neoki(w) } }
            }
        }
    }

    /// 누리집 화면마다 값과 대본을 넣음
    private func neoki(_ w: WKWebView) {
        guard let c = chapyeon, !daebon.isEmpty else { return }
        let p: [String: Any] = ["chul_k": c.chulK, "chul": c.chul, "dochak_k": c.dochakK, "dochak": c.dochak, "nal": c.nal, "sigan": c.sigan, "maesu": String(c.maesu)]
        guard let pd = try? JSONSerialization.data(withJSONObject: p), let ps = String(data: pd, encoding: .utf8) else { return }
        w.evaluateJavaScript("window.GILNUN_P = \(ps);\n" + daebon, completionHandler: nil)
    }

    func jariGoreugi(_ n: Int) {
        web?.evaluateJavaScript("window.gilnunJari && window.gilnunJari([\(n)])", completionHandler: nil)
    }

    func gilGoreugi(_ t: String) {
        gari = []
        let q = t.replacingOccurrences(of: "'", with: "")
        web?.evaluateJavaScript("window.gilnunGoreugi && window.gilnunGoreugi('\(q)')", completionHandler: nil)
    }

    func donguiHagi() {
        dongui = false
        web?.evaluateJavaScript("window.gilnunDongui && window.gilnunDongui()", completionHandler: nil)
    }

    func dakgi() {
        if doDal && !iljeongMureum && chapyeon != nil {
            iljeongMureum = true
            SoriEngine.shared.mal("예매를 마치셨으면 일정에 넣기를 누르십시오. 전날 저녁과 출발 두 시간 전에 알려 드리고, 떠나실 시각에 탈 곳까지 길 안내를 여쭙니다. 넣지 않으시려면 넣지 않고 닫기를 누르십시오.")
            return
        }
        chapyeon = nil; web = nil; iljeongMureum = false; doDal = false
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
        guard let t = fm.date(from: c.nal + c.sigan) else { SoriEngine.shared.mal("출발 날짜와 시각을 알 수 없어 일정에 넣지 못했습니다."); return }
        let got0 = YemaeDoumi.talGot(c)
        let yb = c.jong == "bae" ? 40 : (c.jong.hasPrefix("hanggong") ? 60 : 20)
        let jemok = "\(c.sigan) \(c.ireum) \(c.chul)에서 \(c.dochak)"
        let hagi = { (got: String, dowum: String) in
            if Iljeong.shared.yemaeNeoki(jemok: jemok, jangso: got, sijak: t, yeoyu: yb, dowum: dowum) {
                SoriEngine.shared.mal("일정에 넣었습니다. 전날 저녁 7시와 출발 두 시간 전에 알려 드리고, \(got)에 \(yb)분 먼저 닿게 떠나실 시각에 길 안내를 여쭙니다.")
            } else {
                SoriEngine.shared.mal("일정에 넣지 못했습니다. 아이폰 설정의 길눈에서 캘린더 허락이 전체 접근인지 확인해 주십시오.")
            }
            self.iljeongMureum = true
            self.dakgi()
        }
        SoriEngine.shared.mal("\(got0) 자리와 안내 전화를 찾아 일정에 넣습니다.")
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
        guard let s = m.body as? String, let d = s.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
        let dangye = (o["dangye"] as? String) ?? ""
        let mal = (o["mal"] as? String) ?? ""
        jadong = (o["jadong"] as? Bool) ?? false
        DispatchQueue.main.async {
            self.allim = mal
            if dangye == "jari" {
                self.binjari = ((o["binjari"] as? [Any]) ?? []).compactMap { ($0 as? NSNumber)?.intValue ?? Int("\($0)") }
                self.jariDangye = true
            } else if dangye == "jari_dwe" || dangye == "jikjeop" {
                self.jariDangye = false
            }
            if dangye == "jikjeop" { self.jikjeop = true }
            if ["goreugi", "dongui", "jari_dwe"].contains(dangye) { self.doDal = true }
            self.dongui = dangye == "dongui"
            self.gari = dangye == "goreugi" ? ((o["gari"] as? [String]) ?? []) : []
            Girok.shared.namgi("yemae_doumi", ["dangye": dangye])
            var m = mal
            if dangye == "jikjeop", !self.loginTip, mal.contains("로그인") {
                self.loginTip = true
                m += " " + YemaeDoumi.LOGIN_TIP
                self.allim = m
            }
            if !m.isEmpty { SoriEngine.shared.mal(m) }
        }
    }

    /// 앱 안 누리집은 아이폰의 기본 저장소(WKWebsiteDataStore.default)를 써 로그인이 남음 — 그 안내
    static let LOGIN_TIP = "회원 로그인은 한 번 하시면 이 폰의 길눈 안에 기억되어 다음 예매 때 다시 하지 않으셔도 됩니다. 폰의 비밀번호 자동 채우기에 저장해 두시면 아이디와 비밀번호를 치지 않고 넣으실 수 있습니다. 길눈은 아이디와 비밀번호를 보지도 저장하지도 않습니다."

    // MARK: 누리집
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { neoki(w) }

    /// 누리집 확인 창 — 길눈이 대신 채우는 동안(출발일 확인 등)은 「예」, 직접 하실 차례에는 화면에 띄워 고르시게
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        if jadong && !jikjeop { completionHandler(true); return }
        hwaginKkeut = completionHandler
        hwagin = message
        SoriEngine.shared.mal("누리집이 묻습니다. \(message) 아래 예 또는 아니요를 누르십시오.")
    }
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        SoriEngine.shared.mal("누리집 알림. \(message)")
        allim = message
        completionHandler()
    }
    func hwaginDap(_ ye: Bool) { hwaginKkeut?(ye); hwaginKkeut = nil; hwagin = nil }
}

struct YemaeWeb: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let cf = WKWebViewConfiguration()
        cf.userContentController.add(YemaeDoumi.shared, name: "gilnun")
        let w = WKWebView(frame: .zero, configuration: cf)
        w.navigationDelegate = YemaeDoumi.shared
        w.uiDelegate = YemaeDoumi.shared
        YemaeDoumi.shared.web = w
        if let u = URL(string: YemaeDoumi.shared.chapyeon?.juso ?? "https://www.kobus.co.kr/mrs/rotinf.do") { w.load(URLRequest(url: u)) }
        return w
    }
    func updateUIView(_ w: WKWebView, context: Context) {}
    static func dismantleUIView(_ w: WKWebView, coordinator: ()) {
        w.configuration.userContentController.removeScriptMessageHandler(forName: "gilnun")
    }
}

struct YemaeDoumiView: View {
    @ObservedObject private var d = YemaeDoumi.shared
    var body: some View {
        VStack(spacing: 8) {
            Text(d.allim).font(.title3).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.updatesFrequently)
            if let h = d.hwagin {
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
            if d.dongui {
                Button("동의하고 다음") { d.donguiHagi() }.buttonStyle(KeunDanchu())
            }
            if d.iljeongMureum {
                Button("일정에 넣기") { d.iljeongNeoki() }.buttonStyle(KeunDanchu())
                Button("넣지 않고 닫기") { d.dakgi() }.buttonStyle(KeunDanchu())
            }
            YemaeWeb()
            Button("예매 도우미 닫기") { d.dakgi() }.buttonStyle(KeunDanchu())
        }
        .padding(.horizontal)
        .navigationTitle("\(d.chapyeon?.ireum ?? "버스") 예매 도우미")
    }
}
