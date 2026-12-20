// 길눈 앱 — 속까지 앱으로 다시 짓는 판 (2.0.0, 빌드 260928-1)
// 2026-09-28 이사장님 지시: 껍데기 앱은 다시 만들지 않는다. 제로베이스에서 기초부터 세우고 그 위에 기능을 단다.
// 이 판은 1단계 기초판입니다. 앱의 틀, 소리 엔진, 위치 엔진, 여정 엔진, 통신과 저장, 기록을 세웠습니다.
// 설계도: 나스 /test/ada_app/길눈앱_설계도_260928.txt
import SwiftUI
import Vision
import UIKit
import BackgroundTasks

@main
struct GilnunApp: App {
    @UIApplicationDelegateAdaptor(GilnunAppDelegate.self) var delegate
    var body: some Scene {
        WindowGroup {
            RootView()
                .allimjang()   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        }
    }
}

final class GilnunAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        #if targetEnvironment(simulator)
        if let m = ProcessInfo.processInfo.environment["SIHUM_MAL"], !m.isEmpty {
            #if targetEnvironment(simulator)
            if let l = try? VNClassifyImageRequest().supportedIdentifiers() { for i in stride(from: 0, to: l.count, by: 25) { NSLog("GALLAE " + l[i..<min(i + 25, l.count)].joined(separator: " ")) } }
            #endif
            DispatchQueue.main.asyncAfter(deadline: .now() + 25) { NSLog("SIHUM 자리: \(WichiEngine.shared.jigeum.map { "\($0.lat) \($0.lon)" } ?? "없음")"); MalHagi.shared.malSihum(m.components(separatedBy: "|")) }
        }
        #endif
        Allimjang.shared.jeonghagi(beonho: "gilnun", ireum: "길눈")   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        // 2.11.2 앱을 닫아 두어도 아이폰이 틈틈이 길눈을 깨워 긴급 공지를 살핌 — 등록은 켜지는 이 자리에서만 할 수 있음
        BGTaskScheduler.shared.register(forTaskWithIdentifier: GongjiEngine.dwiId, using: .main) { t in
            if let r = t as? BGAppRefreshTask { GongjiEngine.shared.dwiSalpim(r) } else { t.setTaskCompleted(success: false) }
        }
        // 2.12.0 공지를 살피려고 아이폰이 뒤에서 깨운 것이면 — 위치·말소리 엔진은 켜지 않고 공지만 살핌.
        // 이용자가 앱을 여시면 그때 모든 엔진을 세움(위치 때문에 깨운 것이면 곧장 모두 세움)
        if application.applicationState == .background && launchOptions?[.location] == nil {
            Girok.shared.sijak()
            Tongsin.shared.sijak()
            GongjiEngine.shared.sijak()
            NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
                Bonche.shared.sijak()   // 두 번째부터는 Bonche 가 스스로 건너뜀
            }
        } else {
            Bonche.shared.sijak()
        }
        return true
    }
}
