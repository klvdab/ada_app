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
        app.launchArguments += ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]; app.launchEnvironment["TZ"] = "Asia/Seoul"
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

// 2단계 — 탭마다 단추를 하나씩 눌러 열리는 둘째 화면의 이름을 「UIJUL2」로 남기고 되돌아옴
final class HwamyeonDulJjae: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    func jul(_ s: String) { print("UIJUL2 " + s.replacingOccurrences(of: "\n", with: " ")) }
    let tabs = ["길 찾기", "둘러보기", "음악·방송", "나눔", "설정"]
    let ppae = ["보아드림", "말로 하기", "하던 일 멈추기", "지금 내 자리 듣기", "업데이트", "새로고침", "위치 허락", "마이크 허락", "알림장 다시 보기"]

    func ireumdeul(_ app: XCUIApplication) -> [String] {
        var l: [String] = []
        for q in [app.buttons, app.staticTexts, app.switches, app.textFields] {
            let n = min(q.count, 200)
            for i in 0..<n { let e = q.element(boundBy: i); if e.exists, !e.label.isEmpty { l.append(e.label) } }
        }
        return l
    }
    func doragagi(_ app: XCUIApplication, _ tab: String) {
        if app.keyboards.count > 0 {
            let k = app.buttons["적기 그만두기 — 자판 닫기"]
            if k.exists && k.isHittable { k.tap() } else { app.swipeDown(velocity: .fast) }
            sleep(1)
        }
        let nb = app.navigationBars.buttons.element(boundBy: 0)
        if nb.exists && nb.isHittable { nb.tap(); sleep(1) }
        for ireum in ["닫기", "완료", "돌아가기", "취소", "그만"] {
            let b = app.buttons[ireum]; if b.exists && b.isHittable { b.tap(); sleep(1); break }
        }
        if !app.tabBars.buttons[tab].isHittable { app.swipeDown(velocity: .fast); sleep(1) }
        if app.tabBars.buttons[tab].exists { app.tabBars.buttons[tab].tap(); sleep(1) }
    }
    func testDanchuMada() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]; app.launchEnvironment["TZ"] = "Asia/Seoul"
        app.launch(); sleep(12)
        for _ in 0..<3 { let b = app.buttons["시작하기"]; if b.exists { b.tap(); sleep(3) } else { break } }
        for tab in tabs {
            guard app.tabBars.buttons[tab].exists else { continue }
            app.tabBars.buttons[tab].tap(); sleep(2)
            let gibon = Set(ireumdeul(app))
            var danchu: [String] = []
            for _ in 0..<12 {
                for l in app.buttons.allElementsBoundByIndex.map({ $0.label }) where !l.isEmpty && !danchu.contains(l) && !tabs.contains(where: { l.hasPrefix($0) }) && !ppae.contains(where: { l.hasPrefix($0) }) && !["Continue","shift","다음 키보드","받아쓰기","검색","적기 그만두기 — 자판 닫기","시작하기"].contains(l) { danchu.append(l) }
                app.swipeUp(velocity: .fast)
            }
            for _ in 0..<14 { app.swipeDown(velocity: .fast) }
            jul("\(tab)|단추 수|\(danchu.count)")
            for d in danchu {
                let b = app.buttons[d]
                guard b.exists else { jul("\(tab)|\(d)|못 찾음"); continue }
                if app.keyboards.count > 0 { let k = app.buttons["적기 그만두기 — 자판 닫기"]; if k.exists { k.tap(); sleep(1) } }
                if !b.isHittable { for _ in 0..<14 { app.swipeUp(velocity: .slow); if b.isHittable { break } } }
                guard b.isHittable else { jul("\(tab)|\(d)|누를 수 없음"); continue }
                b.tap(); sleep(3)
                if app.alerts.count > 0 { let a = app.alerts.element(boundBy: 0); jul("\(tab)|\(d)|알림창|\(a.label)"); a.buttons.element(boundBy: 0).tap(); sleep(1) }
                var sae = 0
                for l in ireumdeul(app) where !gibon.contains(l) { jul("\(tab)|\(d)|\(l)"); sae += 1; if sae > 80 { break } }
                if sae == 0 { jul("\(tab)|\(d)|(새로 보이는 것 없음)") }
                doragagi(app, tab)
                for _ in 0..<10 { app.swipeDown(velocity: .fast) }
            }
        }
    }
}
