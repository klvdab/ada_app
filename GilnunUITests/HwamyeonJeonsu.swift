// 시험 전용 가지(sihum-jeonsu)만 — 길눈 화면 전수 점검(이사장님 12-30 「아직 못한거 진행하자」)
// 탭 다섯마다 아래로 밀며 보이는 모든 단추·글·켜고 끄기·칸의 이름을 「UIJUL」 줄로 남김. 누르지는 않음(1단계: 무엇이 있는지).
import XCTest

final class HwamyeonJeonsu: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    func jul(_ s: String) { print("UIJUL " + s.replacingOccurrences(of: "\n", with: " ")) }

    func dakgi(_ app: XCUIApplication) {
        // 첫 화면의 허락 창·알림장 같은 것을 닫음
        for _ in 0..<6 {
            var nulleum = false
            for ireum in ["허용", "앱을 사용하는 동안 허용", "확인", "닫기", "나중에", "허락", "계속", "OK", "Allow", "Allow While Using App"] {
                let b = app.alerts.buttons[ireum]
                if b.exists { b.tap(); nulleum = true; break }
                let s = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons[ireum]
                if s.exists { s.tap(); nulleum = true; break }
            }
            if !nulleum { break }
            sleep(1)
        }
    }

    func modu(_ app: XCUIApplication, _ tab: String) {
        var bon = Set<String>()
        var gamanBon = 0
        for jang in 0..<30 {
            var sae = 0
            let jongryu: [(String, XCUIElementQuery)] = [("단추", app.buttons), ("글", app.staticTexts), ("켜끄기", app.switches), ("칸", app.textFields), ("고르기", app.pickers), ("줄", app.cells)]
            for (j, q) in jongryu {
                let n = min(q.count, 300)
                for i in 0..<n {
                    let e = q.element(boundBy: i)
                    guard e.exists else { continue }
                    let l = e.label
                    if l.isEmpty { continue }
                    let k = j + "|" + l
                    if bon.contains(k) { continue }
                    bon.insert(k); sae += 1
                    jul("\(tab)|\(jang)|\(j)|\(l)")
                }
            }
            if sae == 0 { gamanBon += 1; if gamanBon >= 2 { break } } else { gamanBon = 0 }
            app.swipeUp(velocity: .fast)
            usleep(700_000)
        }
        jul("\(tab)|끝|모두 \(bon.count)")
    }

    func testTabMada() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launch()
        sleep(12)
        dakgi(app)
        jul("첫화면|0|시작|탭 \(app.tabBars.buttons.count)개")
        // 알림장 같은 첫 안내를 「시작하기」로 닫음
        for _ in 0..<3 { let b = app.buttons["시작하기"]; if b.exists { b.tap(); sleep(3) } else { break } }
        dakgi(app)
        for tab in ["길 찾기", "둘러보기", "음악·방송", "나눔", "설정"] {
            let t = app.tabBars.buttons[tab]
            if !t.exists { jul("\(tab)|없음|탭을 못 찾음"); continue }
            t.tap(); sleep(3); dakgi(app)
            modu(app, tab)
            // 맨 위로 되돌리기
            for _ in 0..<15 { app.swipeDown(velocity: .fast) }
        }
    }
}
