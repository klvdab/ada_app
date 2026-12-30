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

// 3단계 — 「새로 보이는 것 없음」이던 단추 다섯이 정말 안 열리는지 가림(할일장 대클 191).
//   가: 앱을 새로 켜고 글 칸을 건드리지 않은 채 누름 / 나: 글로 적어 찾기를 열었다가 적기 그만두기로 닫은 뒤 누름
final class HwamyeonSetJjae: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    func jul(_ s: String) { print("UIJUL3 " + s.replacingOccurrences(of: "\n", with: " ")) }
    let danchu = ["점지도 — 둘레의", "즐겨찾기 — 자주", "요즘 찾으신 곳", "차 부르기", "교통편 — 기차"]

    func kyeogi() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]; app.launchEnvironment["TZ"] = "Asia/Seoul"
        app.launch(); sleep(10)
        for _ in 0..<3 { let b = app.buttons["시작하기"]; if b.exists { b.tap(); sleep(3) } else { break } }
        app.tabBars.buttons["길 찾기"].tap(); sleep(2)
        return app
    }
    func bonda(_ app: XCUIApplication, _ gallae: String, _ d: String) {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", d)).firstMatch
        guard b.waitForExistence(timeout: 5) else { jul("\(gallae)|\(d)|못 찾음"); return }
        let tab = app.tabBars.buttons["길 찾기"]
        for _ in 0..<10 { if b.isHittable && b.frame.maxY < tab.frame.minY - 10 { break }; app.swipeUp(velocity: .slow); usleep(500_000) }
        jul("\(gallae)|\(d)|자리|\(b.frame) 탭 위끝 \(tab.frame.minY) 누를수있음 \(b.isHittable) 자판 \(app.keyboards.count)")
        b.tap(); sleep(4)
        let cheot = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "하던 일 멈추기")).firstMatch.exists
        let l = app.staticTexts.allElementsBoundByIndex.prefix(12).map { $0.label } + app.buttons.allElementsBoundByIndex.prefix(12).map { $0.label }
        jul("\(gallae)|\(d)|\(cheot ? "첫 화면 그대로" : "열림")|제목 \(app.navigationBars.firstMatch.identifier)|\(l.joined(separator: " / "))")
    }
    func testGa() { for d in danchu { let app = kyeogi(); bonda(app, "가", d); app.terminate() } }
    func testNa() {
        for d in danchu {
            let app = kyeogi()
            let g = app.buttons["어디로 가실까요 — 글로 적어 찾기"]
            if g.waitForExistence(timeout: 5) { g.tap(); sleep(3) }
            let k = app.buttons["적기 그만두기 — 자판 닫기"]
            if k.exists { k.tap(); sleep(2) } else { jul("나|\(d)|적기 그만두기 못 찾음") }
            bonda(app, "나", d); app.terminate()
        }
    }
}

// 4단계 — 할일장 194·196번: 말로 하기 설정 속 화면, 위치를 넉넉히 기다린 뒤 점지도·차 부르기, 펼친 뒤 화면 자리가 그대로인지
final class HwamyeonNetJjae: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    func jul(_ s: String) { print("UIJUL4 " + s.replacingOccurrences(of: "\n", with: " ")) }
    func kyeogi(_ tab: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]; app.launchEnvironment["TZ"] = "Asia/Seoul"
        app.launch(); sleep(6)
        // 위치·마이크 허락 창(스프링보드)을 차례로 허용 — 앞 돌림은 이것을 닫지 않아 위치를 못 받았을 수 있음
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<8 {
            var n = false
            for i in ["앱을 사용하는 동안 허용", "허용", "확인", "Allow While Using App", "Allow", "OK"] { let b = sb.buttons[i]; if b.exists { jul("허락 창|\(sb.alerts.firstMatch.label)|\(i)"); b.tap(); n = true; sleep(2); break } }
            if !n { sleep(1); if !sb.alerts.firstMatch.exists { break } }
        }
        sleep(4)
        for _ in 0..<3 { let b = app.buttons["시작하기"]; if b.exists { b.tap(); sleep(3) } else { break } }
        app.tabBars.buttons[tab].tap(); sleep(2)
        return app
    }
    func chatgi(_ app: XCUIApplication, _ d: String) -> XCUIElement? {
        let b = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND (elementType == %d OR elementType == %d)", d, XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.disclosureTriangle.rawValue)).firstMatch
        let tabY = app.tabBars.firstMatch.frame.minY
        for _ in 0..<20 { if b.exists && b.isHittable && b.frame.maxY < tabY - 10 { return b }; app.swipeUp(velocity: .slow); usleep(600_000) }
        return nil
    }
    func ireum(_ app: XCUIApplication) -> [String] { (app.staticTexts.allElementsBoundByIndex + app.buttons.allElementsBoundByIndex + app.switches.allElementsBoundByIndex + app.textFields.allElementsBoundByIndex).map { $0.label }.filter { !$0.isEmpty } }
    func testMalSeoljeong() {
        let app = kyeogi("설정")
        guard let b = chatgi(app, "말로 하기 설정") else { jul("말로 하기 설정|못 찾음"); return }
        b.tap(); sleep(3); var bon = Set<String>()
        for k in 0..<8 { var sae = 0; for l in ireum(app) where !bon.contains(l) { bon.insert(l); sae += 1; jul("말로 하기 설정|\(k)|\(l)") }; if sae == 0 { break }; app.swipeUp(velocity: .slow); sleep(1) }
    }
    func testWichiGidarim() {
        for d in ["점지도 — 둘레의", "차 부르기"] {
            let app = kyeogi("길 찾기"); sleep(45)
            guard let b = chatgi(app, d) else { jul("\(d)|못 찾음"); continue }
            b.tap(); sleep(15); for l in ireum(app).prefix(30) { jul("위치 기다림|\(d)|\(l)") }; app.terminate()
        }
    }
    func testPyeolchigi() {
        for (tab, d) in [("설정", "폰 펼치기")] {
            let app = kyeogi(tab)
            let q = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", d))
            var b: XCUIElement? = nil
            // 위 제목 줄(아이폰 위 160)과 아래 탭 줄에 가리지 않은 자리에서만 누름 — 앞 시험은 135 높이라 제목 줄을 눌렀을 수 있음
            for k in 0..<40 {
                let e = q.firstMatch
                if k % 5 == 0 { jul("펼침|\(d)|찾는 중 \(k) 있음 \(e.exists) 자리 \(e.exists ? Int(e.frame.minY) : -1)~\(e.exists ? Int(e.frame.maxY) : -1)") }
                if e.exists { let f = e.frame; if f.minY > 170 && f.maxY < 740 { b = e; break }
                    if f.minY <= 200 && f.maxY > 0 { let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.40)); let b2 = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.52)); a.press(forDuration: 0.05, thenDragTo: b2); usleep(700_000); continue } }
                do { let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: k < 25 ? 0.62 : 0.42)); let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: k < 25 ? 0.42 : 0.62)); a.press(forDuration: 0.05, thenDragTo: b) }; usleep(700_000)
            }
            guard let b else { jul("펼침|\(d)|못 찾음"); app.terminate(); continue }
            let jeon = Set(app.staticTexts.allElementsBoundByIndex.map { $0.label } + app.buttons.allElementsBoundByIndex.map { $0.label })
            let y = b.frame.minY; let l0 = b.label
            b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(3)
            let sae = (app.buttons.allElementsBoundByIndex + app.staticTexts.allElementsBoundByIndex).filter { !jeon.contains($0.label) && !$0.label.isEmpty }
            jul("펼침|\(d)|누르기 전 \(l0.prefix(20)) \(Int(y))|누른 뒤 새로 보임 \(sae.count) — " + sae.prefix(10).map { "\($0.label.prefix(26)) \(Int($0.frame.minY))" }.joined(separator: " / "))
            app.terminate()
        }
    }
}
