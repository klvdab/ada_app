// 협회 아이폰 앱 공통 — 알림장 (1.0.0, 빌드 261216-AJ1, 새방클, 이사장님 승인 2026-12-16 「1」)
// 이사장님 뜻:
//   앱을 쓰고 있을 때 새 판이 나오면 지금처럼 맨 윗줄에 알림이 뜨고,
//   앱을 껐다가 켤 때는 첫 화면을 「알림장」으로 써서 인사와 고친 것을 싣는다.
// 하는 일:
//   1. 켤 때(앱이 새로 뜰 때) 판 알림 한 장(pan.json)을 받아
//      - 새 판이 나왔는데 아직 안 깔았으면: 알림장 「새 판이 나왔습니다」 + 인사 + 바뀐 것 + 업데이트·나중에 단추(켤 때마다)
//      - 업데이트하고 처음 켰으면: 알림장 「이번 판에서 바뀐 것」 + 인사 + 시작하기 단추(그 판에 한 번만)
//   2. 앱을 쓰는 동안(앱으로 돌아올 때, 1시간에 한 번까지) 새 판이 보이면 화면 맨 윗줄에 알림 띠(두드리면 알림장)
//   3. 앱이 닫혀 있어도 아이폰이 틈틈이 깨워 주면 살펴, 새 판이면 폰 알림(같은 판은 한 번만)
//   4. 도움말·설정의 「알림장 다시 보기」로 언제든 다시 들음
// 알림장 글은 서버 판 알림 한 장(pan.json)의 [앱 번호].ios.allimjang 에 적음 — 글을 고쳐도 앱을 다시 짓지 않아도 됨.
//   {"pan":"2.18.0","testflight":"https://…","allimjang":{"insa":"인사말","bakkwin":["바뀐 것 하나","바뀐 것 둘"]}}
import SwiftUI
import UIKit
import UserNotifications
import BackgroundTasks

final class Allimjang: ObservableObject {
    static let shared = Allimjang()

    enum Kkol { case saePan, bakkwim }

    /// 지금 보이는 알림장(없으면 nil)
    @Published var boim: Kkol?
    /// 맨 윗줄 알림 띠
    @Published var tti: String?

    @Published private(set) var saePan: String?
    @Published private(set) var insa = ""
    @Published private(set) var bakkwin: [String] = []
    private var testflight = ""
    private var appstore = ""

    // 앱마다 정하는 것
    private(set) var aeBeonho = ""
    private(set) var aeIreum = "앱"
    private var juli = "https://lvd.ada.or.kr/sihum/pan.json"
    /// 지금 방송·녹화 중이라 업데이트하면 안 되는지
    private var bappeum: () -> Bool = { false }

    private var sijakham = false
    private var jeonghaem = false
    private var kyeonSigak = Date()
    private var majimak = Date.distantPast
    private var ttiPan = ""

    private let ud = UserDefaults.standard
    private var kBon: String { "allimjang_bon_\(aeBeonho)" }          // 바뀐 것 알림장을 본 판
    private var kAllim: String { "allimjang_allim_\(aeBeonho)" }      // 폰 알림을 보낸 새 판
    private var kJang: String { "allimjang_jang_\(aeBeonho)" }        // 마지막으로 받은 알림장(인터넷이 안 될 때 다시 보기용)
    private var kHeorak: String { "allimjang_heorak_\(aeBeonho)" }    // 폰 알림 허락을 여쭌 적 있는지

    var jigeumPan: String { (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "" }
    static var dwiId: String { (Bundle.main.bundleIdentifier ?? "kr.or.ada") + ".allimjang" }
    static var testFlightPan: Bool { Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" }

    /// 앱 이름 정하기 — 앱이 켜지는 자리(App init 또는 앱 대리자)에서 한 번. 뒤에서 깨우는 일 등록도 여기서 함(켜지는 이 자리에서만 할 수 있음).
    func jeonghagi(beonho: String, ireum: String, juli: String = "https://lvd.ada.or.kr/sihum/pan.json", bappeum: @escaping () -> Bool = { false }) {
        aeBeonho = beonho; aeIreum = ireum; self.juli = juli; self.bappeum = bappeum
        guard !jeonghaem else { return }
        jeonghaem = true
        if let d = ud.data(forKey: kJang), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] { ilkki(j) }
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Allimjang.dwiId, using: .main) { t in
            if let r = t as? BGAppRefreshTask { Allimjang.shared.dwiSalpim(r) } else { t.setTaskCompleted(success: false) }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
            Allimjang.shared.dwiYeyak()
        }
    }

    /// 첫 화면이 뜰 때 한 번 — 켤 때 알림장을 살피고, 앱으로 돌아올 때마다(1시간에 한 번까지) 맨 윗줄 알림을 살핌
    func sijak() {
        guard !sijakham, !aeBeonho.isEmpty else { return }
        sijakham = true
        kyeonSigak = Date()
        salpigi { ok in
            let e = Allimjang.shared
            // 켠 뒤 12초 안에 받았으면 첫 화면을 알림장으로, 늦었으면 맨 윗줄 알림으로만
            let keolttae = Date().timeIntervalSince(e.kyeonSigak) < 12
            if !ok { return }
            if e.saePan != nil {
                if keolttae { e.boim = .saePan } else { e.ttiDuigi() }
            } else if e.jigeumPan != (e.ud.string(forKey: e.kBon) ?? ""), !e.bakkwin.isEmpty || !e.insa.isEmpty {
                // 업데이트하고 처음 켬(또는 처음 깔고 켬) — 그 판에 한 번
                if keolttae { e.boim = .bakkwim } else { e.ud.set(e.jigeumPan, forKey: e.kBon) }
            }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            let e = Allimjang.shared
            guard Date().timeIntervalSince(e.majimak) > 3600 else { return }
            e.salpigi { ok in if ok, e.saePan != nil, e.boim == nil { e.ttiDuigi() } }
        }
    }

    /// 판 알림 한 장을 받아 이 앱 몫을 읽음. kkeut(받았는지)
    func salpigi(kkeut: ((Bool) -> Void)? = nil) {
        majimak = Date()
        guard let u = URL(string: juli + "?t=\(Int(Date().timeIntervalSince1970))") else { kkeut?(false); return }
        let r = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        URLSession.shared.dataTask(with: r) { d, res, _ in
            var a: [String: Any]? = nil
            if let d = d, (res as? HTTPURLResponse)?.statusCode == 200,
               let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
                a = (j[Allimjang.shared.aeBeonho] as? [String: Any])?["ios"] as? [String: Any] ?? [:]
            }
            DispatchQueue.main.async {
                let e = Allimjang.shared
                if let a = a {
                    e.ilkki(a)
                    if let s = try? JSONSerialization.data(withJSONObject: a) { e.ud.set(s, forKey: e.kJang) }
                }
                kkeut?(a != nil)
            }
        }.resume()
    }

    private func ilkki(_ a: [String: Any]) {
        let pan = a["pan"] as? String ?? ""
        saePan = (!pan.isEmpty && Allimjang.deoSae(pan, jigeumPan)) ? pan : nil
        testflight = (a["testflight"] as? String).flatMap { $0.hasPrefix("https://") ? $0 : nil } ?? ""
        appstore = (a["appstore"] as? String).flatMap { $0.hasPrefix("https://") ? $0 : nil } ?? ""
        let jang = a["allimjang"] as? [String: Any] ?? [:]
        insa = (jang["insa"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        bakkwin = (jang["bakkwin"] as? [Any] ?? []).compactMap { ($0 as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    /// 받침 따라 을·를
    static func eulReul(_ w: String) -> String {
        guard let u = w.unicodeScalars.last?.value, u >= 0xAC00, u <= 0xD7A3 else { return "을" }
        return (u - 0xAC00) % 28 == 0 ? "를" : "을"
    }

    static func deoSae(_ a: String, _ b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0.filter(\.isNumber)) ?? 0 }
        let y = b.split(separator: ".").map { Int($0.filter(\.isNumber)) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }

    // MARK: 맨 윗줄 알림 띠
    private func ttiDuigi() {
        guard let p = saePan, ttiPan != p else { return }
        ttiPan = p
        let m = "\(aeIreum) 새 판 \(p)이 나왔습니다. 두드리면 알림장을 봅니다."
        tti = m
        UIAccessibility.post(notification: .announcement, argument: m)
    }

    // MARK: 단추
    /// 알림장 다시 보기(도움말·설정)
    func dasiBogi() {
        boim = saePan != nil ? .saePan : .bakkwim
        salpigi { ok in
            let e = Allimjang.shared
            if ok, e.boim != nil { e.boim = e.saePan != nil ? .saePan : .bakkwim }
        }
    }

    /// 알림장 닫기 — 시작하기·나중에
    func datgi() {
        if boim == .bakkwim { ud.set(jigeumPan, forKey: kBon) }
        boim = nil
        heorakYeojjum()
    }

    /// 업데이트 — 테스트플라이트(또는 앱스토어)의 이 앱 자리를 엶
    func eopdeiteu() {
        if bappeum() { mal("방송이나 녹화 중에는 업데이트하지 않습니다. 멈춘 뒤 업데이트를 눌러 주십시오."); return }
        let jusoGeul: String
        if !testflight.isEmpty && Allimjang.testFlightPan { jusoGeul = testflight }
        else if !Allimjang.testFlightPan && !appstore.isEmpty { jusoGeul = appstore }
        else if !testflight.isEmpty { jusoGeul = testflight }
        else { jusoGeul = "itms-beta://" }
        guard let u = URL(string: jusoGeul) else { return }
        let gos = jusoGeul.contains("apps.apple.com") ? "앱스토어" : "테스트플라이트"
        mal("\(gos)를 엽니다. \(aeIreum) 옆의 업데이트를 두 번 두드리십시오.")
        boim = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { UIApplication.shared.open(u) }
    }

    private func mal(_ t: String) { UIAccessibility.post(notification: .announcement, argument: t) }

    // MARK: 폰 알림(앱이 닫혀 있을 때)
    /// 알림장을 처음 닫을 때 한 번 — 폰 알림 허락을 여쭘(새 판이 나오면 폰 맨 윗줄로 알려 드리려고)
    private func heorakYeojjum() {
        guard !ud.bool(forKey: kHeorak) else { return }
        UNUserNotificationCenter.current().getNotificationSettings { s in
            guard s.authorizationStatus == .notDetermined else { return }
            DispatchQueue.main.async {
                Allimjang.shared.ud.set(true, forKey: Allimjang.shared.kHeorak)
                Allimjang.shared.mal("새 판이 나오면 폰 맨 윗줄로 알려 드리려고 알림 허락을 여쭙니다. 허용을 눌러 주십시오.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
                }
            }
        }
    }

    /// 앱이 뒤로 갈 때 — 아이폰에 「틈날 때 깨워 달라」고 청함(6시간 뒤부터)
    func dwiYeyak() {
        let r = BGAppRefreshTaskRequest(identifier: Allimjang.dwiId)
        r.earliestBeginDate = Date(timeIntervalSinceNow: 6 * 3600)
        try? BGTaskScheduler.shared.submit(r)
    }

    /// 아이폰이 뒤에서 깨웠을 때 — 새 판이면 폰 알림(같은 판은 한 번)
    func dwiSalpim(_ t: BGAppRefreshTask) {
        dwiYeyak()
        t.expirationHandler = { t.setTaskCompleted(success: false) }
        salpigi { ok in
            let e = Allimjang.shared
            if ok, let p = e.saePan, p != (e.ud.string(forKey: e.kAllim) ?? "") {
                e.ud.set(p, forKey: e.kAllim)
                let c = UNMutableNotificationContent()
                c.title = "\(e.aeIreum) 새 판 \(p)"
                c.body = "새 판이 나왔습니다. \(e.aeIreum)\(Allimjang.eulReul(e.aeIreum)) 열면 알림장에서 인사와 바뀐 것을 들으시고 업데이트하실 수 있습니다."
                c.sound = .default
                UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "allimjang_\(p)", content: c, trigger: nil)) { _ in
                    t.setTaskCompleted(success: true)
                }
            } else {
                t.setTaskCompleted(success: ok)
            }
        }
    }
}

// MARK: 화면

/// 첫 화면에 덧씌우기 — 앱 뿌리 화면에 .allimjang() 한 줄
extension View {
    func allimjang() -> some View { modifier(AllimjangDeopgi()) }
}

struct AllimjangDeopgi: ViewModifier {
    @ObservedObject private var e = Allimjang.shared
    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            content
                .accessibilityHidden(e.boim != nil)
                .onAppear { Allimjang.shared.sijak() }
            if let m = e.tti, e.boim == nil {
                AllimjangTti(mal: m)
            }
            if e.boim != nil {
                AllimjangHwamyeon()
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
    }
}

/// 맨 윗줄 알림 띠 — 두드리면 알림장, 닫기
struct AllimjangTti: View {
    let mal: String
    var body: some View {
        HStack(spacing: 8) {
            Button { Allimjang.shared.tti = nil; Allimjang.shared.boim = .saePan } label: {
                Text(mal).font(.headline).foregroundColor(.black).multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button { Allimjang.shared.tti = nil } label: {
                Text("닫기").font(.headline).foregroundColor(.black).padding(.horizontal, 10).padding(.vertical, 6)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.black, lineWidth: 2))
            }
            .accessibilityLabel("알림 닫기")
        }
        .padding(12)
        .background(Color(red: 1.0, green: 0.84, blue: 0.2))
        .cornerRadius(12)
        .padding(.horizontal, 10)
        .padding(.top, 4)
    }
}

/// 알림장 — 첫 화면을 덮는 한 장
struct AllimjangHwamyeon: View {
    @ObservedObject private var e = Allimjang.shared
    @AccessibilityFocusState private var jemokChojeom: Bool

    private var jemok: String {
        if let p = e.saePan, e.boim == .saePan { return "\(e.aeIreum) 새 판 \(p)이 나왔습니다" }
        return "\(e.aeIreum) \(e.jigeumPan)판 알림장"
    }

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.08, blue: 0.2).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("알림장").font(.title3.bold()).foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.2))
                        .accessibilityHidden(true)
                    Text(jemok)
                        .font(.largeTitle.bold()).foregroundColor(.white)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($jemokChojeom)
                    if e.boim == .saePan, e.saePan != nil {
                        Text("지금 쓰시는 판은 \(e.jigeumPan)입니다. 아래 업데이트를 누르면 새 판으로 바꿉니다.")
                            .font(.title3).foregroundColor(.white)
                    }
                    if !e.insa.isEmpty {
                        Text(e.insa).font(.title3).foregroundColor(.white)
                    }
                    if !e.bakkwin.isEmpty {
                        Text(e.boim == .saePan ? "새 판에서 바뀐 것" : "이번 판에서 바뀐 것")
                            .font(.title2.bold()).foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.2))
                            .accessibilityAddTraits(.isHeader)
                        ForEach(Array(e.bakkwin.enumerated()), id: \.offset) { i, g in
                            Text("\(i + 1). \(g)").font(.title3).foregroundColor(.white)
                        }
                    }
                    if e.insa.isEmpty && e.bakkwin.isEmpty {
                        Text("이번 판의 인사와 바뀐 것은 아직 실리지 않았습니다.").font(.title3).foregroundColor(.white)
                    }
                    if e.boim == .saePan, e.saePan != nil {
                        AllimjangDanchuMoyang(geul: "업데이트", gangjo: true) { e.eopdeiteu() }
                        AllimjangDanchuMoyang(geul: "나중에 — 앱으로 들어가기", gangjo: false) { e.datgi() }
                    } else {
                        AllimjangDanchuMoyang(geul: "시작하기", gangjo: true) { e.datgi() }
                    }
                    Text("알림장은 도움말의 「알림장 다시 보기」에서 언제든 다시 들으실 수 있습니다.")
                        .font(.body).foregroundColor(Color.white.opacity(0.85))
                    Text("사단법인 한국시각장애인현장영상해설협회").font(.footnote).foregroundColor(Color.white.opacity(0.7))
                }
                .padding(22)
            }
        }
        .accessibilityAddTraits(.isModal)
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { jemokChojeom = true } }
    }
}

struct AllimjangDanchuMoyang: View {
    let geul: String
    let gangjo: Bool
    let haeng: () -> Void
    var body: some View {
        Button(action: haeng) {
            Text(geul).font(.title2.bold())
                .foregroundColor(gangjo ? .black : .white)
                .frame(maxWidth: .infinity, minHeight: 60)
                .background(gangjo ? Color(red: 1.0, green: 0.84, blue: 0.2) : Color.white.opacity(0.15))
                .cornerRadius(14)
        }
    }
}

/// 설정·도움말의 「알림장 다시 보기」 단추(그 앱 단추 모양을 쓰지 않는 곳에서)
struct AllimjangDasiBogiDanchu: View {
    var body: some View {
        Button("알림장 다시 보기 — 이번 판 인사와 바뀐 것 듣기") { Allimjang.shared.dasiBogi() }
    }
}
