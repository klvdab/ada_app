// 자봉 앱(점지도그리기) — 속까지 앱으로 다시 짓는 판 (2.0.0, 빌드 261001-7)
// 2026-10-01 대표님 승인: 웹을 띄우던 껍데기 대신 모든 화면을 앱으로. 설계도: 나스 /test/ada_app/자봉앱_설계도_261001.txt
// 길눈 부품 폴더(Gilnun)를 통째로 함께 싣고, 시작 파일만 자봉 것(이 파일)으로 바꿔 짓습니다.
// 2.0.0 기초판: 앱의 틀, 탭 넷, 처음 등록, 위치·말소리·기록, 1분 자동 저장. 2.1.0 영상통화 받기(전화처럼 울림, 받으면 곧바로 화상통화).
import SwiftUI
import UIKit

@main
struct JabongApp: App {
    @UIApplicationDelegateAdaptor(JabongAppDelegate.self) var delegate
    var body: some Scene {
        WindowGroup {
            JabongRoot()
                .allimjang()   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        }
    }
}

final class JabongAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        Allimjang.shared.jeonghagi(beonho: "jabong", ireum: "길눈 점지도")   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        JabongYeongsang.shared.olligi()   // 다음 판 — 못 올린 역 안 동영상(와이파이에서만, 와이파이에 이어지면 저절로)
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { JeomGeurigi.shared.motOllinOlligi(); DispatchQueue.main.asyncAfter(deadline: .now() + 6) { JeomGeurigi.shared.dasiOlligiSalpigi() }; JabongYeongsang.shared.olligi() }   // 다음 판 — 못 올린 길·동영상 저절로
        }
        JabongBonche.shared.sijak()
        return true
    }

    /// 2.516.14 할일장 49 (이사장님 12-28 15시 55분) 보아드림 통화 화면에서만 가로로 돌려 볼 수 있게 — 다른 화면은 늘 세로
    static var garoHeoyong = false
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Self.garoHeoyong ? [.portrait, .landscapeLeft, .landscapeRight] : .portrait
    }

    static func banghyangMatchugi() {
        guard let sc = UIApplication.shared.connectedScenes.first(where: { $0 is UIWindowScene }) as? UIWindowScene else { return }
        for w in sc.windows { w.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations() }
        if !garoHeoyong { sc.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait)) { _ in } }
    }
}

/// 자봉 앱의 몸통 — 길눈 부품 가운데 자봉에 필요한 것만 세우고, 1분마다 저절로 저장
final class JabongBonche {
    static let shared = JabongBonche()
    private var sigye: Timer?
    private var sijakham = false

    func sijak() {
        guard !sijakham else { return }
        sijakham = true
        _ = Seoljeong.shared
        _ = SoriEngine.shared
        Girok.shared.sijak()
        Seongneung.shared.sijak()   // 2.504.0 (이사장님 승인 2026-12-09) 성능 재기 — 폰 버벅거림 숫자로
        Tongsin.shared.sijak()
        SeoljeongDanyeo.shared.sijak()   // 2.507.0 (이사장님 12-18) 아이폰 설정에 다녀오기
        WichiEngine.shared.sijak()
        JeonhwaGamsi.shared.sijak()  // 2.15.0 전화가 오거나 걸면 자봉 안내 말도 멈춤(길눈과 같음, 이사장님 지시)
        SinhogiEngine.shared.sijak() // 2.40.0 (261126 이사장님 지시) 음향신호기 자동 울리기 — 처음부터 켜짐(길눈과 같음)
        JabongDaegi.shared.sijak()   // 2.1.0 영상통화 받기 — 애플 알림(VoIP) 받을 준비
        Task { @MainActor in OllimEngine.shared.sijak() }   // 2.12.0 새 판 알림(이사장님 승인)
        Girok.shared.namgi("jabong_app_sijak", ["pan": JabongPan.pan, "bild": JabongPan.bild, "beonho": JabongNae.shared.beonho])
        // 현장에서는 늘 의외의 일이 생깁니다 — 1분마다 저절로 저장
        sigye = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.jeojang() }
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in self?.jeojang() }
        nc.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in self?.jeojang() }
    }

    // MARK: 2.32.0 (261025-I26, 이사장님 승인 2026-10-25 「그래」) 프로그램 끝내기
    /// 끝낸 뒤 다시 앱을 여시면 위치·걸음을 다시 켬
    private(set) var kkeutnaem = false

    /// 저장하고 위치·걸음·소리를 모두 멈춘 뒤 폰의 첫 화면으로 — 아이폰은 앱 스스로 꺼질 수 없어 첫 화면으로 물러남.
    /// badgiYuji 가 false 이면 영상통화 받기까지 끔(true 면 길손님이 부르실 때 애플 알림이 폰을 깨워 그대로 울림)
    func kkeutnaegi(badgiYuji: Bool) {
        Girok.shared.namgi("jabong_kkeutnaegi", ["badgi_yuji": badgiYuji, "badgi_kyeojim": JabongDaegi.shared.kyeojim])
        JeomGeurigi.shared.jamkkan()   // 그리는 중이면 잠깐 멈춤으로 저장 — 다시 여시면 이어 그리기
        jeojang()
        Task {
            if !badgiYuji, JabongDaegi.shared.kyeojim { await JabongDaegi.shared.swigi(true) }
            await MainActor.run {
                SoriEngine.shared.jeonhwaMeomchum()
                WichiEngine.shared.meomchugi()
                MomSensor.shared.kkeugi()
                self.kkeutnaem = true
                Girok.shared.jeojang()
                if !self.dasiObserver {
                    self.dasiObserver = true
                    NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in self?.dasiKyeogi() }
                }
                // 폰의 첫 화면으로 물러남
                UIControl().sendAction(#selector(URLSessionTask.suspend), to: UIApplication.shared, for: nil)
            }
        }
    }
    private var dasiObserver = false

    /// 끝낸 뒤 다시 여시면 위치·걸음을 다시 켬
    private func dasiKyeogi() {
        guard kkeutnaem else { return }
        kkeutnaem = false
        WichiEngine.shared.sijak()
        Girok.shared.namgi("jabong_dasi_yeolgi", [:])
    }

    func jeojang() {
        Girok.shared.jeojang()
        NotificationCenter.default.post(name: JabongBonche.jeojangHal, object: nil)   // 그리기 등이 제 것을 저장
    }
    static let jeojangHal = Notification.Name("jabong.jeojang")
}
