// 2.504.0 자봉 (이사장님 지시 2026-12-09 21시 「손쉬운 사용도 자봉앱에 적용해야지」) 빠른 실행 —
// 아이폰 뒷면 탭(손쉬운 사용 › 터치 › 뒷면 탭), 동작 버튼, 단축어, 시리에 하나씩 걸 수 있는 일.
// 걷는 동안 화면에서 단추를 찾지 않고 폰 뒤를 두드려 멈추고 다시 걷고 지금 상태를 듣습니다.
// 「다 걸었습니다」는 잘못 두드려 길이 끝나 버리지 않게 일부러 넣지 않음(화면 단추로만).
import AppIntents

struct JbSangtaeIntent: AppIntent {
    static var title: LocalizedStringResource = "그리는 길 상태 듣기"
    static var description = IntentDescription("지금 그리는 길의 걸음 수와 표시 수를 알려 줍니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let dap = await MainActor.run { () -> String in
            Girok.shared.namgi("barogagi", ["a": "JbSangtaeIntent"])
            return JeomGeurigi.shared.sangtaeMal()
        }
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct JbJamkkanIntent: AppIntent {
    static var title: LocalizedStringResource = "잠깐 멈추기"
    static var description = IntentDescription("점지도를 그리다가 잠깐 멈춥니다. 다시 걷기로 이어 그립니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let dap = await MainActor.run { () -> String in
            let g = JeomGeurigi.shared
            Girok.shared.namgi("barogagi", ["a": "JbJamkkanIntent"])
            guard g.sangtae == .georeum else { return g.sangtae == .meomchum ? "이미 잠깐 멈춤입니다." : "지금 그리는 길이 없습니다." }
            g.jamkkan()
            return g.sangtaeMal()
        }
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct JbDasiIntent: AppIntent {
    static var title: LocalizedStringResource = "다시 걷기"
    static var description = IntentDescription("잠깐 멈췄던 점지도 그리기를 이어 갑니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let dap = await MainActor.run { () -> String in
            let g = JeomGeurigi.shared
            Girok.shared.namgi("barogagi", ["a": "JbDasiIntent"])
            guard g.sangtae == .meomchum else { return g.sangtae == .georeum ? "이미 걷는 중입니다." : "지금 그리는 길이 없습니다." }
            g.dasiGeotgi()
            return "다시 걷기입니다. 이어서 그립니다."
        }
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct JabongShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: JbSangtaeIntent(), phrases: ["\(.applicationName) 상태 알려 줘", "\(.applicationName) 몇 걸음이야"])
        AppShortcut(intent: JbJamkkanIntent(), phrases: ["\(.applicationName) 잠깐 멈춰", "\(.applicationName) 멈춰 줘"])
        AppShortcut(intent: JbDasiIntent(), phrases: ["\(.applicationName) 다시 걷기", "\(.applicationName) 다시 걸을게"])
    }
}
