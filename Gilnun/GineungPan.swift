// 길눈 관리(gilnun20261204.ada.or.kr)의 「길눈 설정」을 받아 쓰기 — 길눈 2.515.0 빌드 8 (대클, 이사장님 승인 2026-12-23 23:53 「그래」)
// 관리 화면에서 기능을 켜고 끄거나 값을 바꾸면 앱을 새로 내지 않아도 길눈이 따라 바뀜. 「새로 연 것」은 나눔 탭 맨 위 목록에 보임.
//   - 앱을 열 때, 앞으로 돌아올 때(30분에 한 번), 그리고 30분마다 받음(서버 seoljeong.php)
//   - 통신이 안 되면 마지막에 받은 설정대로. 한 번도 받지 못한 폰은 모든 기능이 켜진 채(지금까지와 똑같이) — 설정 때문에 갑자기 꺼지는 일이 없게
//   - 자봉 앱은 따르지 않음(자원봉사자가 영상통화를 받는 앱이라 꺼지면 안 됨)
import Foundation
import UIKit

final class GineungPan: ObservableObject {
    static let shared = GineungPan()
    private let d = UserDefaults.standard
    private let KI = "gn.gineungPan"

    @Published private(set) var kkeojin: Set<String> = []        // 관리 화면이 끈 기능
    @Published private(set) var gap: [String: Double] = [:]
    @Published private(set) var saero: [SaeroGeot] = []
    @Published private(set) var beon = 0
    private var majimak = Date.distantPast
    private var sigye: Timer?
    private var gwanchal: NSObjectProtocol?

    struct SaeroGeot: Identifiable, Equatable {
        let id: String, ireum: String, mal: String, jong: String, gap: String
    }

    /// 관리 화면의 기능 이름 — 꺼졌을 때 알려 드리는 말에 씀(서버 _bonbu.php 의 BB_GINEUNG 과 같은 키)
    static let ireum: [String: String] = [
        "deuraibing": "드라이빙 모드", "yeokmuwon": "역무원 불러 줘", "chabureugi": "차 부르기", "yemae": "교통 예매 도우미",
        "nalssi": "날씨", "kamera": "카메라 눈", "meta": "메타 안경 연결", "sinhogi": "음향신호기 찾기", "ganpan": "간판 알림",
        "radio": "라디오와 TV", "eumak": "길 위의 음악", "yeongsang": "보아드림 서비스", "geonui": "건의 올리기", "malbeot": "말벗",
        "jeomjido": "점지도 따라 걷기", "apgeori": "앞 거리 재기",
    ]

    private init() {
        if let o = d.dictionary(forKey: KI) { badeum(o, jeojang: false) }
    }

    func sijak() {
        guard !Seoljeong.jabongApp, gwanchal == nil else { return }
        gwanchal = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in self?.salpigi() }
        sigye = Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in self?.salpigi(true) }
        salpigi(true)
    }

    func salpigi(_ kkok: Bool = false) {
        guard kkok || Date().timeIntervalSince(majimak) > 1800 else { return }
        majimak = Date()
        Task {
            guard let o = await Nas.get("seoljeong.php", [("dev", Girok.shared.dev), ("pan", Pan.pan)]), (o["ok"] as? Bool) == true else { return }
            await MainActor.run { self.badeum(o, jeojang: true) }
        }
    }

    private func badeum(_ o: [String: Any], jeojang: Bool) {
        MeomchumJikim.jaguk("길눈 설정 받음")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        let g = (o["gineung"] as? [String: Any]) ?? [:]
        let kk = Set(g.compactMap { ($0.value as? Bool) == false ? $0.key : nil })
        let gp = ((o["gap"] as? [String: Any]) ?? [:]).compactMapValues { ($0 as? NSNumber)?.doubleValue }
        let sa: [SaeroGeot] = ((o["saero"] as? [[String: Any]]) ?? []).compactMap { x in
            guard let id = x["id"] as? String, let i = x["ireum"] as? String, !i.isEmpty else { return nil }
            return SaeroGeot(id: id, ireum: i, mal: (x["mal"] as? String) ?? "", jong: (x["jong"] as? String) ?? "mal", gap: (x["gap"] as? String) ?? "")
        }
        let b = (o["beon"] as? Int) ?? 0
        if jeojang {
            if b != beon || kk != kkeojin { Girok.shared.namgi("gineung_pan", ["beon": b, "kkeojin": kk.sorted().joined(separator: ",")]) }
            d.set(o.filter { ["gineung", "gap", "saero", "beon"].contains($0.key) }, forKey: KI)
        }
        kkeojin = kk; gap = gp; saero = sa; beon = b
    }

    /// 이 기능이 켜져 있나 — 자봉 앱과 한 번도 받지 못한 폰은 늘 켜짐
    func kyeojim(_ k: String) -> Bool { Seoljeong.jabongApp || !kkeojin.contains(k) }

    /// 기능을 열기 전에 — 꺼져 있으면 알려 드리고 false
    @discardableResult
    func doena(_ k: String, malHagi: Bool = true) -> Bool {
        if kyeojim(k) { return true }
        if malHagi { SoriEngine.shared.mal(GineungPan.kkeojinMal(k)) }
        Girok.shared.namgi("gineung_makhim", ["k": k])
        return false
    }

    static func kkeojinMal(_ k: String) -> String {
        "\(ireum[k] ?? "이 기능")은 지금 협회에서 잠시 쉬게 해 두었습니다. 다시 열리면 길눈이 바로 쓸 수 있게 됩니다."
    }

    /// 관리 화면이 정한 값 — 받지 못했으면 처음 값
    func gapEo(_ k: String, _ gibon: Double) -> Double { gap[k] ?? gibon }

    /// 새로 연 것 누르기
    func saeroNureugi(_ x: SaeroGeot) {
        Girok.shared.namgi("saero_nureum", ["id": x.id])
        switch x.jong {
        case "juso":
            if !x.mal.isEmpty { SoriEngine.shared.mal(x.mal) }
            if let u = URL(string: x.gap), u.scheme == "https" { UIApplication.shared.open(u) }
        case "jeonhwa":
            if !x.mal.isEmpty { SoriEngine.shared.mal(x.mal) }
            let z = x.gap.filter(\.isNumber)
            if !z.isEmpty, let u = URL(string: "tel://\(z)") { UIApplication.shared.open(u) }
        default:
            SoriEngine.shared.mal(x.mal.isEmpty ? x.ireum : x.mal)
        }
    }
}
