import Foundation
import CoreLocation

/// 2.17.0 (261203-LI30, 새방클, 이사장님 승인 261203 「좋아. 기능이 필요할거 같아. 지금 넣자」) 행사장 근처 저절로 연결
/// 1. LVD 송출 앱이 BYOD 현장 방송(플린트 2) 동안 남긴 행사장 자리를 나스(hyeonjang_jari.php)에서 읽음
/// 2. 나가는 현장 방송이 하나도 없으면 위치를 묻지도 쓰지도 않음 — 처음 위치 허락은 현장 방송이 있을 때 한 번만 물음
/// 3. 이 폰이 행사장 150미터(위치 오차 100미터까지 더함) 안이면 「현장영상해설 방송 연결」 단추를 누른 것처럼 붙음
/// 4. 앱이 앞에 있을 때만(아이폰은 앱이 앞에 있어야 와이파이 「연결」을 물을 수 있음), 같은 행사장은 10분에 한 번만 — 엉뚱한 곳에서 창이 계속 뜨지 않게(11-14 일)
/// 이 폰의 위치는 이 폰 안에서 견주는 데만 쓰고 어디에도 보내거나 남기지 않음(기록에는 거리 미터만)
final class Geuncheo: NSObject, CLLocationManagerDelegate {
    static let shared = Geuncheo()
    static let JUSO = "https://lvd.ada.or.kr/bfblive/hyeonjang_jari.php?a=bogi"
    static let GEORI = 150.0

    private let lm = CLLocationManager()
    private var jari: [(id: String, c: CLLocation)] = []
    private var butinTtae: [String: Date] = [:]
    private var salpimJung = false
    private var majimak = Date.distantPast

    private override init() {
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    /// 화면이 앞에 있을 때 부름. baro 가 아니면 30초에 한 번만 살핌
    func salpigi(baro: Bool = false) {
        guard !salpimJung else { return }
        if !baro && Date().timeIntervalSince(majimak) < 30 { return }
        if Hyeonjang.peulInna() { return }   // 이미 행사장 와이파이
        salpimJung = true
        majimak = Date()
        guard let u = URL(string: Geuncheo.JUSO) else { salpimJung = false; return }
        var rq = URLRequest(url: u)
        rq.timeoutInterval = 8
        rq.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with: rq) { d, _, _ in
            let j = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            var l: [(id: String, c: CLLocation)] = []
            for x in (j?["jari"] as? [[String: Any]] ?? []) {
                guard let id = x["id"] as? String,
                      let la = (x["lat"] as? NSNumber)?.doubleValue,
                      let lo = (x["lng"] as? NSNumber)?.doubleValue else { continue }
                l.append((id: id, c: CLLocation(latitude: la, longitude: lo)))
            }
            DispatchQueue.main.async {
                self.jari = l
                guard !l.isEmpty else { self.salpimJung = false; return }
                switch self.lm.authorizationStatus {
                case .notDetermined:
                    self.salpimJung = false
                    BfbGirok.shared.namgi("geuncheo", ["il": "heorak_mureum"])
                    self.lm.requestWhenInUseAuthorization()   // 처음 한 번만 물음 — 답이 오면 아래 위임에서 이어 감
                case .authorizedWhenInUse, .authorizedAlways:
                    self.lm.requestLocation()
                default:
                    self.salpimJung = false   // 허락하지 않으신 분은 지금처럼 단추로
                }
            }
        }.resume()
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        guard s == .authorizedWhenInUse || s == .authorizedAlways, !jari.isEmpty, !salpimJung else { return }
        salpimJung = true
        m.requestLocation()
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) {
        salpimJung = false
        guard let na = l.last, na.horizontalAccuracy >= 0, na.horizontalAccuracy < 500 else { return }
        var gakkaun: (id: String, d: Double)? = nil
        for j in jari {
            let d = j.c.distance(from: na)
            if gakkaun == nil || d < gakkaun!.d { gakkaun = (id: j.id, d: d) }
        }
        guard let g = gakkaun, g.d <= Geuncheo.GEORI + min(na.horizontalAccuracy, 100) else { return }
        if let t = butinTtae[g.id], Date().timeIntervalSince(t) < 600 { return }
        if Hyeonjang.peulInna() { return }
        butinTtae[g.id] = Date()
        BfbGirok.shared.namgi("geuncheo", ["il": "butgi", "geori": Int(g.d), "ocha": Int(na.horizontalAccuracy)])
        NotificationCenter.default.post(name: .init("lvdGeuncheo"), object: nil)
    }

    func locationManager(_ m: CLLocationManager, didFailWithError e: Error) {
        salpimJung = false
    }
}
