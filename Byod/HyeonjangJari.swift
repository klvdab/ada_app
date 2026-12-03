import Foundation
import CoreLocation

/// 1.21.0 (261203-BI36, 새방클, 이사장님 승인 261203 「좋아. 기능이 필요할거 같아. 지금 넣자」) 행사장 자리 알리기
/// 플린트 2로 BYOD 현장 방송이 켜져 있는 동안 이 폰의 자리(= 행사장)를 나스 hyeonjang_jari.php 에 남김.
/// LVD 방송 앱(2.17.0)은 이 자리와 듣는 분 폰 자리를 폰 안에서 견주어 150미터 안이면 행사장 와이파이에 붙음.
/// - 위치 허락은 처음 방송을 켤 때 한 번 물음. 자리는 10분마다 새로, 방송을 멈추면 곧바로 지움(나스도 12시간 지나면 버림)
/// - 행사장 와이파이에는 인터넷이 없으므로 휴대전화망으로 보내고, 안 되면 보통 길로 한 번 더
final class HyeonjangJari: NSObject, CLLocationManagerDelegate {
    static let shared = HyeonjangJari()
    static let GIL = "/bfblive/hyeonjang_jari.php"

    private let lm = CLLocationManager()
    private var na: CLLocation?
    private var nameunTtae = Date.distantPast
    private var kyeojyeotda = false
    private var tm: Timer?
    private let q = DispatchQueue(label: "hyeonjang.jari")
    private lazy var id: String = {
        if let s = UserDefaults.standard.string(forKey: "jari_id"), !s.isEmpty { return s }
        let s = "p" + String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(16)).lowercased()
        UserDefaults.standard.set(s, forKey: "jari_id")
        return s
    }()

    private override init() {
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    func sijak() {
        guard tm == nil else { return }
        tm = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in self?.salpigi() }
    }

    private func salpigi() {
        let on = Bang.shared.kyeojim && Flint.flintInga
        if on {
            if !kyeojyeotda { kyeojyeotda = true; na = nil; nameunTtae = .distantPast }
            if na == nil || (na!.horizontalAccuracy > 65 && Date().timeIntervalSince(nameunTtae) > 60) {
                switch lm.authorizationStatus {
                case .notDetermined: lm.requestWhenInUseAuthorization()
                case .authorizedWhenInUse, .authorizedAlways: lm.requestLocation()
                default: break   // 허락하지 않으면 자리를 알리지 않음 — 듣는 분은 단추로
                }
            }
            if na != nil && Date().timeIntervalSince(nameunTtae) > 600 { bonaegi() }
        } else if kyeojyeotda {
            kyeojyeotda = false
            na = nil
            yocheong("a=kkeum&id=\(id)", "kkeum")
        }
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        if kyeojyeotda && (s == .authorizedWhenInUse || s == .authorizedAlways) { m.requestLocation() }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) {
        guard kyeojyeotda, let c = l.last, c.horizontalAccuracy >= 0, c.horizontalAccuracy < 300 else { return }
        if let a = na, a.horizontalAccuracy <= c.horizontalAccuracy { return }   // 더 정확한 자리만 바꿈
        na = c
        bonaegi()
    }

    func locationManager(_ m: CLLocationManager, didFailWithError e: Error) { }

    private func bonaegi() {
        guard let c = na else { return }
        nameunTtae = Date()
        let qs = String(format: "a=namgi&id=%@&lat=%.6f&lng=%.6f&acc=%d", id, c.coordinate.latitude, c.coordinate.longitude, Int(c.horizontalAccuracy))
        yocheong(qs, "namgi")
    }

    private func yocheong(_ qs: String, _ il: String) {
        let gil = HyeonjangJari.GIL + "?k=" + HaengsaOlligi.YEOLSOE + "&" + qs
        func han(_ cell: Bool) {
            HttpsHana(m: "GET", gil: gil, mom: nil, cell: cell, port: 443, q: q) { code, mom in
                let ok = code == 200 && (mom.map { String(decoding: $0, as: UTF8.self).contains("\"ok\":true") } ?? false)
                if !ok && cell { han(false); return }
                ByodGirok.shared.namgi("hyeonjang_jari", ["il": il, "ok": ok ? "1" : "0"])
            }.sijak()
        }
        han(true)
    }
}
