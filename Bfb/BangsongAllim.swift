// LVD 방송 아이폰 — 방송 알림(2.18.0, 261215 새방클, 이사장님 승인 「1」 — 방송 알림은 문자가 아니라 앱 알림으로)
// 더 보기 「방송 알림 받기」를 켜면 아이폰 알림 허락을 받고, 애플이 준 이 폰의 알림 주소(토큰)를 협회 서버(bfblive/allim.php a=deung)에 올려 둠.
// 현장영상해설사가 방송을 열면 협회 서버가 애플 알림으로 「○○ 현장영상해설 방송이 열렸습니다」를 보냄 — 앱이 닫혀 있어도 옴.
// 이름·전화번호는 보내지 않음(알림 주소만). 끄면 서버에 「끔」으로 알림(a=kkeugi). 알림을 누르면 LVD 방송이 열려 첫 화면 목록에서 곧바로 들음.
import SwiftUI
import UIKit
import UserNotifications

final class BangsongAllim: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = BangsongAllim()
    private let ALLIM = "https://lvd.ada.or.kr/bfblive/allim.php"
    @Published var kyeojim = UserDefaults.standard.bool(forKey: "bangsongAllimOn")
    @Published var heorakEopseum = false   // 아이폰 설정에서 알림이 꺼져 있음 — 그 자리에 「알림 설정 열기」

    /** 앱을 켤 때마다 — 켜져 있으면 알림 주소를 새로 받아 다시 올림(애플이 주소를 바꿀 수 있음) */
    func sijak() {
        UNUserNotificationCenter.current().delegate = self
        if kyeojim { DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() } }
    }

    func bakkugi(_ dwi: @escaping (String) -> Void) {
        if kyeojim {
            kyeojim = false; UserDefaults.standard.set(false, forKey: "bangsongAllimOn")
            if let t = UserDefaults.standard.string(forKey: "bangsongAllimToken") { bonaegi("kkeugi", t) }
            dwi("방송 알림을 껐습니다."); return
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async {
                if !ok {
                    self.heorakEopseum = true
                    dwi("이 아이폰에서 LVD 방송 알림이 꺼져 있어 알려 드릴 수 없습니다. 바로 아래 알림 설정 열기를 눌러 알림을 켜 주십시오.")
                    return
                }
                self.heorakEopseum = false
                self.kyeojim = true; UserDefaults.standard.set(true, forKey: "bangsongAllimOn")
                UIApplication.shared.registerForRemoteNotifications()
                dwi("방송 알림을 켰습니다. 이제부터 현장영상해설 방송이나 TV해설방송이 새로 열리면 아이폰 알림으로 알려 드립니다. 앱을 닫아 두셔도 됩니다.")
            }
        }
    }

    func seoljeongYeolgi() {
        if let u = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(u) }
    }

    func jusoBateum(_ d: Data) {
        let t = d.map { String(format: "%02x", $0) }.joined()
        UserDefaults.standard.set(t, forKey: "bangsongAllimToken")
        if kyeojim { bonaegi("deung", t) }
    }

    private func bonaegi(_ a: String, _ t: String) {
        guard let u = URL(string: ALLIM + "?a=" + a) else { return }
        var r = URLRequest(url: u); r.httpMethod = "POST"; r.timeoutInterval = 10
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["pf": "ios", "token": t])
        URLSession.shared.dataTask(with: r).resume()
    }

    // 앱을 보고 있는 중에 알림이 오면 — 알림 띠와 소리도 그대로 내 드림
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification, withCompletionHandler h: @escaping (UNNotificationPresentationOptions) -> Void) {
        h([.banner, .sound, .list])
    }
}

final class BfbAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ a: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken d: Data) { BangsongAllim.shared.jusoBateum(d) }
    func application(_ a: UIApplication, didFailToRegisterForRemoteNotificationsWithError e: Error) { }
}
