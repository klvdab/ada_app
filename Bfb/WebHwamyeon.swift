// LVD 방송 아이폰(듣는 앱) — 인터넷 생방송·지난 방송 다시 듣기·TV해설방송·TV·라디오 화면 (2.3.0판, 빌드 261019-LI4, 방클, 이사장님 결정 2026-10-19)
// 2.3.0: ① 다시 듣기의 내려받기(소리 mp3·받아쓰기 글)를 앱 안에서 받아 「파일」 앱 등에 저장 — 와이파이가 아니면 「데이터로 ○○메가를 받습니다. 받을까요?」를 먼저 물음
//        ② 화면을 잠가도 다시 듣기가 연결됨(뒤에서 소리), 전화가 오면 멈춤(아이폰이 소리를 끊어 줌)
//        ③ 누리집이 앱을 알아보도록 「LVDBangsong」 표지를 붙임 — 앱에서는 영상 내려받기 대신 「영상은 컴퓨터의 웹에서 받으실 수 있습니다」
// 2.1.0: 누리집 쪽 뒤로 단추(대문으로 가는 것)를 감추어 앱의 뒤로만 남김.
// LVD 방송 누리집 화면을 앱 안에서 엽니다. 맨 위와 맨 아래에 「뒤로」, 두 손가락 문지르기로도 돌아옵니다.
import SwiftUI
import WebKit
import AVFoundation
import Network

struct WebHwamyeon: View {
    let jemok: String
    let juso: String
    let dwiro: () -> Void
    var body: some View {
        VStack(spacing: 10) {
            Danchu("뒤로") { dwiro() }
            WebPan(juso: juso)
            Danchu("뒤로") { dwiro() }
        }
        .padding(12)
        .accessibilityAction(.escape) { dwiro() }
    }
}

/// 와이파이인지 — 셀룰러(데이터)면 isExpensive
final class MangSalpim {
    static let shared = MangSalpim()
    private let mon = NWPathMonitor()
    private(set) var deiteo = false
    private init() {
        mon.pathUpdateHandler = { [weak self] p in self?.deiteo = p.isExpensive || p.usesInterfaceType(.cellular) }
        mon.start(queue: DispatchQueue(label: "lvd.mang"))
    }
}

struct WebPan: UIViewRepresentable {
    let juso: String
    func makeCoordinator() -> Batgi { Batgi() }
    func makeUIView(context: Context) -> WKWebView {
        _ = MangSalpim.shared
        // 화면을 잠가도 다시 듣기가 계속되게(뒤에서 소리). 전화가 오면 아이폰이 소리를 끊어 멈춤
        // 2.18.0 영화해설 화면은 마이크로 영화 소리를 들으며 해설을 틀어야 하므로 듣기·녹음 함께(이어폰·블루투스로 해설)
        if juso.contains("/jeom/yeonghwa/") { try? AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP, .allowBluetooth, .defaultToSpeaker]) }   // 이어폰이 없으면 스피커로(수화기로 작게 나가지 않게)
        else { try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: []) }
        let c = WKWebViewConfiguration()
        c.userContentController.add(RadioDari(), name: "lvdRadio")   // 2.16.0 라디오 화면이 「틀기·멈춤」을 앱 소리 장치에 넘김(화면을 꺼도 계속)
        c.allowsInlineMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        c.applicationNameForUserAgent = "LVDBangsong/2.3.0"
        // 누리집 화면이 스스로 붙이는 뒤로·첫 화면 단추(누리집 대문으로 감)를 감춤 — 보이스오버에도 안 읽힘
        // 2.5.0 앱 안에서는 누리집의 「앱으로 더 편하게 듣기」(#btnAp·#apBox)도 감춤 — 이미 앱이므로
        let gamchugi = "(function(){var s=document.createElement('style');s.textContent='.dwiro-btn,#btnDwi1,#btnDwi2,#homeBtn,#btnAp,#apBox{display:none!important}';(document.head||document.documentElement).appendChild(s);})();"
        c.userContentController.addUserScript(WKUserScript(source: gamchugi, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        let w = WKWebView(frame: .zero, configuration: c)
        w.isOpaque = false
        w.navigationDelegate = context.coordinator
        w.uiDelegate = context.coordinator   // 2.18.0 영화해설 마이크 허락
        context.coordinator.web = w
        SoriJurim.shared.web(w)   // 2.20.0 (261217) 웹 화면 소리도 만지면 10%(아이폰은 그동안 잠시 끔)
        // 2.14.0 (261126 이사장님 지시 「웹과 앱을 동일하게」) 라디오와 화면해설방송 화면은 방송사 주소를 열어야 하므로 막기를 붙이지 않음
        if juso.contains("/bfblive/chae.html") {
            if let u = URL(string: juso) { w.load(URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData)) }
            return w
        }
        BangsongsaMakgi.butigi(w) { if let u = URL(string: juso) { w.load(URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData)) } }   // 2.12.2 (261116) 폰 저장본 말고 늘 새 화면   // 261109 방송사 채널 막기
        return w
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

/// 내려받기 — 첨부(attachment)로 오는 파일은 물어본 뒤 받아 공유 창(「파일에 저장」)을 띄움
/// 2.16.0 (261202 새방클, 이사장님 승인 「1」) 라디오 화면(chae.html)과 앱 라디오(AppRadio)를 잇는 다리 — {cmd:"teulgi", id, ireum} 또는 {cmd:"meomchum"}
final class RadioDari: NSObject, WKScriptMessageHandler {
    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let b = m.body as? [String: Any], let cmd = b["cmd"] as? String else { return }
        DispatchQueue.main.async {
            if cmd == "teulgi" { AppRadio.shared.teulgi(id: b["id"] as? String ?? "", ireum: b["ireum"] as? String ?? "") }
            else if cmd == "meomchum" { AppRadio.shared.meomchum() }
        }
    }
}

final class Batgi: NSObject, WKNavigationDelegate, WKDownloadDelegate, WKUIDelegate {
    weak var web: WKWebView?

    /// 2.18.0 (261216 새방클) 영화해설 화면(협회 주소 /jeom/yeonghwa/)에만 마이크를 내줌 — 아이폰이 앱 마이크 허락을 따로 한 번 물음. 다른 화면은 거절
    @available(iOS 15.0, *)
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        let ok = origin.host == "lvd.ada.or.kr" && type == .microphone && (webView.url?.path ?? "").hasPrefix("/jeom/yeonghwa/")
        decisionHandler(ok ? .grant : .deny)
    }

    // 2.16.1 (261203-LI29, 새방클, 이사장님 승인 261203) 보이스오버로 화면을 만지면 TV·라디오(웹) 소리를 줄임 —
    // 아이폰은 웹 영상의 소리 크기를 앱이 낮추지 못하게 막아 두어, 만지는 동안은 소리를 끄고 6초 동안 만지지 않으면 되살림
    private var manjimTtae = Date.distantPast
    override init() {
        super.init()
        // 2.20.0 (261217) 만지면 줄이기는 SoriJurim 이 맡음(모든 앱 같게) — 전에 따로 하던 6초 끄기는 쓰지 않음
    }
    @objc private func manjim(_ n: Notification) {
        guard let w = web, w.window != nil else { return }
        manjimTtae = Date()
        w.evaluateJavaScript("document.querySelectorAll('video,audio').forEach(function(m){if(!m.muted){m.muted=true;m.dataset.lvdm='1';}});", completionHandler: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 6.2) { [weak self] in
            guard let s = self, let w = s.web, Date().timeIntervalSince(s.manjimTtae) >= 6 else { return }
            w.evaluateJavaScript("document.querySelectorAll('video,audio').forEach(function(m){if(m.dataset.lvdm==='1'){m.muted=false;delete m.dataset.lvdm;}});", completionHandler: nil)
        }
    }
    private var dst: URL?
    private var irum = "파일"

    private func malhagi(_ t: String) { UIAccessibility.post(notification: .announcement, argument: t) }
    private func wi() -> UIViewController? {
        let s = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var v = s?.windows.first(where: { $0.isKeyWindow })?.rootViewController
        while let p = v?.presentedViewController { v = p }
        return v
    }
    /// 2.14.0 라디오 화면이 「현장영상해설 방송이 열렸다」며 첫 화면(bfb.html?lvdgo=deut)으로 가려 하면 — 누리집 대문으로 가지 않고 앱 듣기로 돌아감
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = navigationAction.request.url, u.path.hasSuffix("/bfb/bfb.html"),
              let q = URLComponents(url: u, resolvingAgainstBaseURL: false)?.queryItems,
              q.first(where: { $0.name == "lvdgo" })?.value == "deut" else { decisionHandler(.allow); return }
        decisionHandler(.cancel)
        let id = q.first(where: { $0.name == "akka" })?.value ?? ""
        let nm = q.first(where: { $0.name == "akkanm" })?.value ?? ""
        let jong = q.first(where: { $0.name == "akkakind" })?.value ?? "radio"   // 2.16.1 TV인지 라디오인지
        if !id.isEmpty { UserDefaults.standard.set(id, forKey: "bfb_akka_id"); UserDefaults.standard.set(nm, forKey: "bfb_akka_nm"); UserDefaults.standard.set(jong, forKey: "bfb_akka_jong") }
        DispatchQueue.main.async { NotificationCenter.default.post(name: .init("lvdHaeseolYeollim"), object: nil, userInfo: ["id": id, "nm": nm, "jong": jong]) }
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard let h = navigationResponse.response as? HTTPURLResponse,
              let cd = h.value(forHTTPHeaderField: "Content-Disposition"), cd.lowercased().contains("attachment") else {
            decisionHandler(.allow); return
        }
        irum = navigationResponse.response.suggestedFilename ?? "파일"
        let n = navigationResponse.response.expectedContentLength
        if MangSalpim.shared.deiteo {
            let meg = n > 0 ? max(1, Int((Double(n) / 1048576).rounded())) : 0
            let al = UIAlertController(title: "데이터로 받기", message: meg > 0 ? "데이터로 \(meg)메가를 받습니다. 받을까요?" : "데이터로 받습니다. 받을까요?", preferredStyle: .alert)
            al.addAction(UIAlertAction(title: "받기", style: .default) { _ in decisionHandler(.download) })
            al.addAction(UIAlertAction(title: "그만두기", style: .cancel) { _ in decisionHandler(.cancel) })
            if let v = wi() { v.present(al, animated: true) } else { decisionHandler(.cancel) }
        } else {
            decisionHandler(.download)
        }
    }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
        malhagi("내려받기를 시작합니다.")
    }
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("lvd_batgi", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        let u = d.appendingPathComponent(suggestedFilename.isEmpty ? irum : suggestedFilename)
        try? FileManager.default.removeItem(at: u)
        dst = u
        completionHandler(u)
    }
    func downloadDidFinish(_ download: WKDownload) {
        guard let u = dst else { return }
        malhagi("다 받았습니다. 저장할 곳을 고르십시오. 파일에 저장을 고르시면 파일 앱에 남습니다.")
        let a = UIActivityViewController(activityItems: [u], applicationActivities: nil)
        if let v = wi() {
            a.popoverPresentationController?.sourceView = v.view
            v.present(a, animated: true)
        }
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        malhagi("내려받기가 끊겼습니다. 다시 눌러 주십시오.")
    }
}
