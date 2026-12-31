// 기록 — 폰이 겪은 일을 나스(applog.php → /volume1/lvt_data/applog/날짜.txt)에 남깁니다.
// 클이 그 자리에 없어도 실물로 확인하려는 것입니다. 말씀하신 내용이나 걸으신 길은 남기지 않습니다.
// 통신이 끊기면 폰에 쌓아 두었다가(앱을 껐다 켜도 남음) 이어지면 보냅니다.
import Foundation
import Combine
import UIKit
import CryptoKit

/// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 한 폰 표(gd) — 같은 폰에 길눈과 자봉 앱을 함께 둔 분이
/// 내 길눈의 영상통화 요청에 내 자봉 앱이 울리지 않게, 두 앱이 같은 값을 냄.
/// identifierForVendor(같은 팀 앱끼리 한 폰에서 같음)에 "klvdab-gd" 를 섞은 SHA-256 앞 16자.
/// 길눈(GinGeup a=call)과 자봉(JabongDaegi a=daegi)이 함께 씀 — 자봉 앱도 이 파일을 싣습니다.
/// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 빈 값은 담아 두지 않음 — 첫 잠금 해제 전에 알림으로 깨어 identifierForVendor 가 없을 때
///   빈 표를 앱이 꺼질 때까지 쓰던 일. 얻을 때까지 다음에 다시 셈(안드로이드 HanPon 과 같음)
enum HanPon {
    private static var gap = ""
    private static let jamgeum = NSLock()

    static var gd: String {
        jamgeum.lock()
        defer { jamgeum.unlock() }
        if !gap.isEmpty { return gap }
        guard let v = UIDevice.current.identifierForVendor?.uuidString, !v.isEmpty else { return "" }
        let h = SHA256.hash(data: Data(("klvdab-gd" + v).utf8))
        let r = String(h.map { String(format: "%02x", $0) }.joined().prefix(16))
        gap = r
        return r
    }
}

final class Girok {
    static let shared = Girok()

    private let q = DispatchQueue(label: "gilnun.girok")
    private var jul: [[String: Any]] = []
    private var bonaeneunJung = false
    private var sigye: Timer?
    private var ssak = Set<AnyCancellable>()
    private let pail: URL
    private let url = URL(string: "https://lvd.ada.or.kr/jeom/applog.php")!
    /// 2.504.0 (이사장님 지시 2026-12-09 22시 34분 「지역마다 폰 종류도」) 아이폰 판 뒤에 기기 이름(iPhone13,2 같은)을 붙임 — 안드로이드는 이미 「android 16 SM-S918N」처럼 보냄
    let ios: String = {   // 2.515.0 빌드 10 멈춤 지킴이도 씀
        var u = utsname(); uname(&u)
        let m = withUnsafePointer(to: &u.machine) { $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) } }
        return UIDevice.current.systemVersion + " " + m
    }()
    let dev: String = {
        let k = "adaDiagDev"
        if let v = UserDefaults.standard.string(forKey: k) { return v }
        let v = String(UUID().uuidString.prefix(8))
        UserDefaults.standard.set(v, forKey: k)
        return v
    }()

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("gilnun", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        pail = dir.appendingPathComponent("girok_jul.json")
        if let d = try? Data(contentsOf: pail),
           let a = try? JSONSerialization.jsonObject(with: d) as? [[String: Any]] {
            jul = a
        }
    }

    func sijak() {
        guard sigye == nil else { return }
        sigye = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in self?.bonaegi() }
        Tongsin.shared.yeongyeolBakkwim
            .filter { $0 }
            .sink { [weak self] _ in self?.bonaegi() }
            .store(in: &ssak)
    }

    /// 2.132.0 (261121-I86, 이사장님 승인 2026-11-21 「1」) 관리자 폰에서 자리를 함께 남기는 기록
    static let jariGirok: Set<String> = ["chageodeul_mal", "jido_mal", "teoneol_naom", "dari_naeryeom", "cha_doram", "ganpan", "chamat_mal",
                                         "deuraibing_mal", "deuraibing_daeum", "deuraibing_dol", "malhagi", "yeojeong_sijak", "yeojeong_danggye", "dochak", "bangsong_jageum", "maik_makhim", "maldeutgi_makhim"]

    func namgi(_ e: String, _ d: [String: Any] = [:]) {
        var row: [String: Any] = ["t": Date().timeIntervalSince1970, "e": e]
        // 2.64.0 (261011-I18) 칸 이름 "t"·"e" 가 기록 시각·이름을 덮어써 지우던 것 — 그런 칸은 이름 뒤에 _ 를 붙여 남김
        for (k, v) in d where JSONSerialization.isValidJSONObject([k: v]) { row[(k == "t" || k == "e") ? k + "_" : k] = v }
        // 2.132.0 (261121-I86, 이사장님 승인 2026-11-21 「1」) 관리자 폰(이사장님 폰)에서만 차 안·지도 알림 기록에 그때 자리·빠르기·위성 오차를 함께 남김 —
        //   이사장님이 다니신 길로 길눈을 고치고 그 길 그대로 다시 시험하려고(이사장님 말씀 「내가 움직이는 모든 정보는 길눈에 적용해서 테스트하고 현실화하는데 사용해도 좋아」).
        //   나스 아침 기록(applog)에만 가고 앱에는 담지 않음. 다른 분 폰은 전과 같이 자리를 남기지 않음
        if Girok.jariGirok.contains(e), TeokAllim.boim, let w = WichiEngine.shared.jigeum {
            row["la"] = (w.lat * 1e6).rounded() / 1e6; row["lo"] = (w.lon * 1e6).rounded() / 1e6
            row["oc"] = Int(w.ochae); row["sd"] = Int(w.sokdo * 3.6); row["bg"] = Int(w.banghyang)
        }
        // 2.516.19 시험 녹화 중이면 같은 때에 적어 둠(할일장 대클 270번)
        if SihumNokhwa.shared.dolda, let d = try? JSONSerialization.data(withJSONObject: row.filter { $0.key != "t" && $0.key != "e" }, options: [.sortedKeys]) {
            SihumNokhwa.shared.jeokgi(e == "malhagi" ? "말씀" : "기록", e == "malhagi" ? "\(row["mal"] ?? "")" : e + " " + (String(data: d, encoding: .utf8) ?? ""))
        }
        // 2.141.0 (261126) 건의할 때 바로 앞 상황을 함께 보내려고 마지막 기록 이름 열다섯 개를 따로 둠
        let ttae = Date()
        q.async {
            self.choegeunJul.append(GeonuiTtae.f.string(from: ttae) + " " + e)
            if self.choegeunJul.count > 15 { self.choegeunJul.removeFirst() }
            self.jul.append(row)
            if self.jul.count > 2000 { self.jul.removeFirst(self.jul.count - 2000) }
        }
    }

    private var choegeunJul: [String] = []
    /// 2.141.0 (261126) 바로 앞 기록 이름(시각 붙임) — 건의에 함께 보냄
    func choegeun() -> [String] { q.sync { choegeunJul } }

    var ssainSu: Int { q.sync { jul.count } }

    func jeojang() {
        q.async {
            if let d = try? JSONSerialization.data(withJSONObject: self.jul) {
                try? d.write(to: self.pail, options: .atomic)
            }
        }
    }

    func bonaegi() {
        q.async {
            guard !self.bonaeneunJung, !self.jul.isEmpty else { return }
            let mukeum = Array(self.jul.prefix(100))
            // 2.59.0 (점검) 자봉 앱도 이 기록 부품을 함께 써서 「gilnun-app 길눈 판」으로 잘못 찍혔음 — 앱 번호로 가림
            let jabong = (Bundle.main.bundleIdentifier ?? "").contains("jabong")
            let ireum = jabong ? "jabong-app " + ((Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "")
                               : "gilnun-app " + Pan.pan + "(" + Pan.bild + ")"
            let body: [String: Any] = ["dev": self.dev, "app": ireum,
                                       "ios": self.ios, "ev": mukeum]
            guard let data = try? JSONSerialization.data(withJSONObject: body) else {
                self.jul.removeFirst(mukeum.count)
                return
            }
            self.bonaeneunJung = true
            var r = URLRequest(url: self.url)
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = data
            r.timeoutInterval = 15
            URLSession.shared.dataTask(with: r) { _, res, _ in
                let ok = (res as? HTTPURLResponse)?.statusCode == 200
                self.q.async {
                    self.bonaeneunJung = false
                    guard ok else { return }
                    self.jul.removeFirst(min(mukeum.count, self.jul.count))
                    if let d = try? JSONSerialization.data(withJSONObject: self.jul) {
                        try? d.write(to: self.pail, options: .atomic)
                    }
                    if !self.jul.isEmpty { DispatchQueue.main.async { self.bonaegi() } }
                }
            }.resume()
        }
    }
}

/// 2.141.0 (261126) 기록 시각 꼴(시:분:초)
enum GeonuiTtae {
    static let f: DateFormatter = { let d = DateFormatter(); d.dateFormat = "HH:mm:ss"; return d }()
}
