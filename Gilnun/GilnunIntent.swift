// 시리로 길눈 부르기 — 화면이 잠긴 채로도 "시리야, 길눈에게 말하기" 하고 할 일을 말씀하시면
// 시리가 받아 적어 길눈에게 넘기고, 길눈의 대답을 시리가 읽어 드립니다. 안내는 길눈이 이어서 합니다.
import AppIntents

struct GilnunMalIntent: AppIntent {
    static var title: LocalizedStringResource = "길눈에게 말하기"
    static var description = IntentDescription("화면이 잠긴 채로 길눈에게 가실 곳이나 할 일을 말합니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "할 말", requestValueDialog: IntentDialog("무엇을 할까요?"))
    var malsseum: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Bonche.shared.sijak() }
        let dap = await MalHagi.shared.siriCheori(malsseum)
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

// 2.504.0 (이사장님 승인 2026-12-09 21시 「1」 손쉬운 사용) 빠른 실행 — 아이폰 뒷면 탭(손쉬운 사용 › 터치 › 뒷면 탭), 동작 버튼, 단축어, 시리에 하나씩 걸 수 있는 일
struct JariIntent: AppIntent {
    static var title: LocalizedStringResource = "지금 내 자리 듣기"
    static var description = IntentDescription("지금 있는 곳과 바라보는 방향을 알려 줍니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Bonche.shared.sijak() }
        Girok.shared.namgi("barogagi", ["a": "JariIntent"])
        let dap = await MalHagi.shared.siriCheori("지금 어디야")
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct SinhogiIntent: AppIntent {
    static var title: LocalizedStringResource = "음향신호기 울리기"
    static var description = IntentDescription("가까운 음향신호기를 울려 신호를 알려 줍니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Bonche.shared.sijak() }
        Girok.shared.namgi("barogagi", ["a": "SinhogiIntent"])
        let dap = await MalHagi.shared.siriCheori("신호기 울려 줘")
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct JipIntent: AppIntent {
    static var title: LocalizedStringResource = "집으로 가기"
    static var description = IntentDescription("즐겨찾기의 집으로 길 안내를 시작합니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Bonche.shared.sijak() }
        Girok.shared.namgi("barogagi", ["a": "JipIntent"])
        let dap = await MalHagi.shared.siriCheori("집으로 가자")
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct MeomchumIntent: AppIntent {
    static var title: LocalizedStringResource = "방송 멈추기"
    static var description = IntentDescription("듣고 있는 라디오·TV·음악을 멈춥니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Bonche.shared.sijak() }
        Girok.shared.namgi("barogagi", ["a": "MeomchumIntent"])
        let dap = await MalHagi.shared.siriCheori("라디오 꺼 줘")
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct NalssiIntent: AppIntent {
    static var title: LocalizedStringResource = "날씨 듣기"
    static var description = IntentDescription("지금 자리의 날씨를 알려 줍니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Bonche.shared.sijak() }
        Girok.shared.namgi("barogagi", ["a": "NalssiIntent"])
        let dap = await MalHagi.shared.siriCheori("날씨 어때")
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct JeomChatgiIntent: AppIntent {
    static var title: LocalizedStringResource = "가까운 점지도 찾기"
    static var description = IntentDescription("가까운 점지도를 찾아 알려 줍니다.")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Bonche.shared.sijak() }
        Girok.shared.namgi("barogagi", ["a": "JeomChatgiIntent"])
        let dap = await MalHagi.shared.siriCheori("가까운 점지도 찾아 줘")
        return .result(dialog: IntentDialog(stringLiteral: dap))
    }
}

struct GilnunShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: GilnunMalIntent(), phrases: [
            "\(.applicationName)에게 말하기",
            "\(.applicationName) 불러 줘",
            "\(.applicationName)"
        ])
        AppShortcut(intent: JariIntent(), phrases: ["\(.applicationName) 지금 어디야", "\(.applicationName) 내 자리"])
        AppShortcut(intent: SinhogiIntent(), phrases: ["\(.applicationName) 신호기 울려 줘", "\(.applicationName) 신호기"])
        AppShortcut(intent: JipIntent(), phrases: ["\(.applicationName) 집으로 가자"])
        AppShortcut(intent: MeomchumIntent(), phrases: ["\(.applicationName) 라디오 꺼 줘", "\(.applicationName) 방송 멈춰"])
        AppShortcut(intent: NalssiIntent(), phrases: ["\(.applicationName) 날씨 어때"])
        AppShortcut(intent: JeomChatgiIntent(), phrases: ["\(.applicationName) 가까운 점지도 찾아 줘", "\(.applicationName) 점지도 찾아 줘"])
    }
}
