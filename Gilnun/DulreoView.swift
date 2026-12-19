// 둘러보기 탭 — 앱 2.7.0 (빌드 260928-9), 이사장님 승인(1번).
// 첫 화면은 급한 것부터: 둘레 찾기, 사진 읽어 주기, 안면인식. 나머지는 "가는 김에 펼치기" 안에.
// 목록은 다섯 개씩, 번호 없이, 나오면 초점을 첫 줄로. 이름을 두드리면 그곳까지 안내, 전화는 같은 줄의 동작(위아래로 쓸기)으로.
import SwiftUI
#if ANGYEONG
import AigrKit   // 2.510.0 (261220, 이사장님 1시 23분 「ai안경기능을 다넣어」)
#endif
import UIKit
import Vision
import AVFoundation   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 사진 읽어 주기 카메라 허락 살피기

enum DulreoHwamyeon: Hashable {
    case dulle
    case mokrok(GotCheo)
    case bapjip
    case daepiso
    case gabol(String)
    case gojang
    case sajin
    case anmyeon
    case miri
    case masil
    case masilGo(String)
    case haeseol      // 2.14.0 현장영상해설 받기
    case geulIlgi     // 2.16.0 즉석 글자 읽기(카메라 눈)
    case angyeong     // 2.510.0 (261220, 이사장님 1시 23분 「ai안경기능을 다넣어」)
    case gariki       // 2.17.0 가리키고 말하기(카메라 눈)
    case saram        // 2.18.0 사람 감지(카메라 눈)
    case sangpum      // 2.20.0 상품 바코드 읽기(카메라 눈)
    case jipye        // 2.21.0 지폐와 색깔 알아보기(카메라 눈)
    case bit          // 2.22.0 빛 알아보기(카메라 눈)
    case hanmadi      // 2.23.0 인터넷 없이 한마디 설명(카메라 눈)
}

/// 목록을 어디서 받아 오는가
enum GotCheo: Hashable {
    case dulle(DulleJong)
    case bapjip(BapjipGalae)
    case daepiso(String, String)
    case gabol(String)

    var jemok: String {
        switch self {
        case .dulle(let j): return j.ireum.components(separatedBy: " — ").first ?? j.ireum
        case .bapjip(let g): return g.ireum
        case .daepiso(let i, _): return i
        case .gabol(let a): return DulreoGabol.ireum(a)
        }
    }
}

enum DulreoGabol {
    static func ireum(_ a: String) -> String {
        switch a {
        case "chukje": return "축제"
        case "mujangae": return "무장애 여행 정보"
        default: return "가 볼 곳"
        }
    }
}

/// 탭 고르기 — 둘러보기에서 고른 곳으로 안내를 시작하면 길 찾기 탭으로 넘어감
final class TabGil: ObservableObject {
    static let shared = TabGil()
    @Published var tab = 0
    /// 2.108.0 (261025-I62) 탭을 고를 때마다 하나씩 늘어남 — 보이는 탭의 맨 위 화면이 이것을 받아 제 첫 줄로 커서를 옮김
    @Published var chojeomBeon = 0
    private var beon = 0

    /// 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 탭 바에서 고르심 — 탭을 바꾸고, 화면이 자리 잡은 뒤 보이스오버 커서를 그 탭 맨 위 첫 줄로.
    ///   onAppear 에 기대지 않으므로 iOS 27에서도, 같은 탭을 다시 고르셔도 됨. 탭을 고른 일과 커서를 옮긴 일을 기록에 남김
    func goreum(_ v: Int) {
        let gateun = v == tab
        if !gateun { tab = v }
        beon += 1
        let b = beon
        Girok.shared.namgi("tab_goreum", ["tab": v, "gateun": gateun, "vo": UIAccessibility.isVoiceOverRunning])
        guard UIAccessibility.isVoiceOverRunning else { return }
        sido(v, b, 0)
    }

    /// 2.112.0 (261026-I66, 이사장님 승인 2026-10-26 「1」) 탭 바 이름 — 커서가 아직 탭 바에 남았는지 가림
    private let tabIreum: Set<String> = ["길 찾기", "둘러보기", "음악·방송", "나눔", "설정"]
    /// 커서를 옮겨 보는 때(탭을 고른 뒤 초)
    private let sidoTtae: [Double] = [0.8, 1.5, 2.5]

    /// 2.112.0 (261026-I66, 이사장님 승인 2026-10-26 「1」) 커서를 첫 줄로 옮기고, 보이스오버 커서가 실제로 선 줄을 읽어 기록에 남김.
    ///   아직 탭 바(탭 이름)에 남아 있으면 0.8·1.5·2.5초에 세 번까지 다시 옮기고, 첫 줄에 서면 멈춤.
    ///   (2.103~2.110은 옮기라고 시킨 것만 기록해, 실제로는 탭 바에 머문 것을 「된다」고 잘못 보고한 일 — 10-26 이사장님 지적)
    private func sido(_ v: Int, _ b: Int, _ n: Int) {
        let kidaryeo = n == 0 ? sidoTtae[0] : max(0.1, sidoTtae[n] - sidoTtae[n - 1] - 0.65)
        DispatchQueue.main.asyncAfter(deadline: .now() + kidaryeo) { [weak self] in
            guard let self = self, self.beon == b, self.tab == v else { return }
            if n == 0 { UIAccessibility.post(notification: .screenChanged, argument: nil) }
            // 보이는 화면이 제 첫 줄을 콕 집어 커서를 받게 함(2.108.0)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                guard self.beon == b, self.tab == v else { return }
                self.chojeomBeon += 1
                // 0.5초 뒤 보이스오버 커서가 실제로 선 줄을 읽음
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    guard self.beon == b, self.tab == v else { return }
                    let el = UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject
                    let ireum = (el?.accessibilityLabel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    let tabBa = ireum.isEmpty || self.tabIreum.contains(ireum)
                        || (el?.accessibilityTraits.contains(.tabBar) ?? false)
                    Girok.shared.namgi("tab_chojeom", ["tab": v, "pan": "2.112", "sido": n + 1,
                                                       "kkeut": String(ireum.prefix(40)), "tabBa": tabBa])
                    if tabBa && n + 1 < self.sidoTtae.count { self.sido(v, b, n + 1) }
                }
            }
        }
    }
}

/// 2.108.0 (261025-I62) 이 화면이 몇 번 탭에 들어 있는지 — RootView 가 탭마다 넣어 줌
private struct TabBeonKey: EnvironmentKey { static let defaultValue = -1 }
extension EnvironmentValues {
    var tabBeon: Int {
        get { self[TabBeonKey.self] }
        set { self[TabBeonKey.self] = newValue }
    }
}

/// 2.108.0 (261025-I62) 탭 바에서 이 탭을 고르셨고 이 화면이 지금 맨 위에 보이면 f 로 제 첫 줄에 커서를 둠
struct TabChojeomBatgi: ViewModifier {
    @Environment(\.tabBeon) private var tabBeon
    @State private var boim = false
    let f: () -> Void
    func body(content: Content) -> some View {
        content
            .onAppear { boim = true }
            .onDisappear { boim = false }
            .onReceive(TabGil.shared.$chojeomBeon.dropFirst()) { _ in
                if boim && tabBeon >= 0 && TabGil.shared.tab == tabBeon { f() }
            }
    }
}

extension View {
    func tabChojeom(_ f: @escaping () -> Void) -> some View { modifier(TabChojeomBatgi(f: f)) }
}

final class DulreoGil: ObservableObject {
    static let shared = DulreoGil()
    @Published var path = NavigationPath()
}

/// 고른 곳으로 — 2킬로미터 안이면 곧바로 걷는 안내, 멀면 길 찾기 탭의 "어떻게 가실지" 화면
func gotEuroGagi(_ j: Jangso) {
    Jeulgyeo.shared.sseum(j)
    var meolda = false
    if let w = WichiEngine.shared.jigeum { meolda = WichiEngine.geori(w.lat, w.lon, j.lat, j.lon) > 2000 }
    TabGil.shared.tab = 0
    if meolda {
        GilGil.shared.cheotHwamyeon()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.mokjeok(j)) }
        SoriEngine.shared.mal("\(j.ireum). 걸어가시기에는 먼 곳이라 어떻게 가실지 고르시는 화면을 엽니다.")
    } else {
        // 2.10.0 맞는 점지도가 있으면 한 번 여쭘
        JeomEngine.shared.georeoGagiBoda(j) { q in if let q = q { SoriEngine.shared.mal(q) } }
        GilGil.shared.cheotHwamyeon()
    }
    Girok.shared.namgi("dulreo_gagi", ["meolda": meolda])
}

struct DulreoTab: View {
    @ObservedObject private var gil = DulreoGil.shared
    var body: some View {
        NavigationStack(path: $gil.path) {
            DulreoCheot()
                .navigationDestination(for: DulreoHwamyeon.self) { h in
                    switch h {
                    case .dulle: DulleView()
                    case .mokrok(let c): GotMokrokView(cheo: c)
                    case .bapjip: BapjipView()
                    case .daepiso: DaepisoView()
                    case .gabol(let a): GotMokrokView(cheo: .gabol(a))
                    case .gojang: GojangView()
                    case .sajin: SajinView()
                    case .anmyeon: AnmyeonView()
                    case .miri: MiriView()
                    case .masil: MasilView()
                    case .masilGo(let id): MasilGoView(id: id)
                    case .haeseol: HaeseolView()
                    case .geulIlgi: GeulIlgiView()
                    case .angyeong:
                        #if ANGYEONG
                        AngyeongHwamyeon().navigationTitle("AI 안경").navigationBarTitleDisplayMode(.inline)
                            .onAppear { AngyeongMyeong.maikBilrigi = { on in DispatchQueue.main.async { MalHagi.shared.maikBilrim(on) } } }
                        #else
                        EmptyView()
                        #endif
                    case .gariki: GarikiIlgiView()
                    case .saram: SaramGamjiView()
                    case .sangpum: SangpumIlgiView()
                    case .jipye: JipyeSaekView()
                    case .bit: BitAlgiView()
                    case .hanmadi: HanmadiView()
                    }
                }
        }
    }
}

struct DulreoCheot: View {
    @AccessibilityFocusState private var chojeom: Bool
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                NavigationLink(value: DulreoHwamyeon.dulle) { Text("둘레 찾기 — 식당, 약국, 화장실, 응급실") }
                    .buttonStyle(KeunDanchu())
                    .accessibilityFocused($chojeom)
                NavigationLink(value: DulreoHwamyeon.sajin) { Text("사진 읽어 주기") }
                    .buttonStyle(KeunDanchu())
                #if ANGYEONG
                NavigationLink(value: DulreoHwamyeon.angyeong) { Text("AI 안경 — 보는 대로 읽기, 카메라가 향한 곳의 글자와 사람을 저절로 알려 드립니다") }   // 2.510.0 (261220, 이사장님 1시 23분 「ai안경기능을 다넣어」)
                    .buttonStyle(KeunDanchu())
                #endif
                NavigationLink(value: DulreoHwamyeon.geulIlgi) { Text("즉석 글자 읽기 — 카메라를 대면 글자를 곧바로 읽어 드립니다") }   // 2.16.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.gariki) { Text("가리키고 말하기 — 손가락으로 가리킨 단추의 글자를 읽어 드립니다") }   // 2.17.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.saram) { Text("사람 감지 — 앞의 사람을 방향과 걸음 수로 알려 드립니다") }   // 2.18.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.sangpum) { Text("상품 바코드 읽기 — 상품을 카메라에 돌려 대면 이름을 읽어 드립니다") }   // 2.20.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.jipye) { Text("지폐와 색깔 알아보기 — 옷과 물건의 색, 지폐가 얼마짜리인지 알려 드립니다") }   // 2.21.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.bit) { Text("빛 알아보기 — 불이 켜졌는지, 창이 어느 쪽인지 소리 높낮이로 알려 드립니다") }   // 2.22.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.hanmadi) { Text("한마디 설명 — 인터넷 없이 카메라 앞을 한마디로 알려 드립니다") }   // 2.23.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.anmyeon) { Text("안면인식 — 카메라 앞의 사람을 알려 드립니다") }
                    .buttonStyle(KeunDanchu())
                // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 현장영상해설 받기 줄을 둘러보기 첫 화면에서 감춤 —
                //   화면(HaeseolView)은 지우지 않고 그대로 둠. 말로 「현장영상해설 받고 싶어」는 영상통화서비스로 현장영상해설사에게 요청함(MalHagi)
                // NavigationLink(value: DulreoHwamyeon.haeseol) { Text("현장영상해설 받기 — 현장영상해설사 화상통화, 현장영상해설 코스") }
                //     .buttonStyle(KeunDanchu())
                DisclosureGroup("가는 김에 펼치기") {
                    VStack(alignment: .leading, spacing: 10) {
                        NavigationLink(value: DulreoHwamyeon.gabol("gabol")) { Text("가 볼 곳") }.buttonStyle(KeunDanchu())
                        NavigationLink(value: DulreoHwamyeon.gabol("chukje")) { Text("축제") }.buttonStyle(KeunDanchu())
                        NavigationLink(value: DulreoHwamyeon.gabol("mujangae")) { Text("무장애 여행 정보") }.buttonStyle(KeunDanchu())
                        NavigationLink(value: DulreoHwamyeon.gojang) { Text("고장 이야기 — 지나는 고장의 먹을 곳·볼 곳") }.buttonStyle(KeunDanchu())
                        NavigationLink(value: DulreoHwamyeon.miri) { Text("어디서 어디로 — 미리 들어 보기") }.buttonStyle(KeunDanchu())
                        NavigationLink(value: DulreoHwamyeon.masil) { Text("마실 — 앉은자리에서 떠나는 여행") }.buttonStyle(KeunDanchu())
                    }
                }
                .font(.title3)
            }
            .padding()
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { chojeom = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { chojeom = true } }   // 2.12.1 매번 첫 줄로
        .tabChojeom { chojeom = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { chojeom = true } }   // 2.108.0 탭을 고르면 첫 줄로
    }
}

// MARK: 둘레 찾기

struct DulleView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(DulleJong.modu.filter { $0.geot }) { j in
                    NavigationLink(value: jariro(j)) { Text(j.ireum) }
                        .buttonStyle(KeunDanchu())
                }
                DisclosureGroup("그 밖에 펼치기") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(DulleJong.modu.filter { !$0.geot }) { j in
                            NavigationLink(value: jariro(j)) { Text(j.ireum) }
                                .buttonStyle(KeunDanchu())
                        }
                    }
                }
                .font(.title3)
            }
            .padding()
        }
        .sokHwamyeon("둘레 찾기")
    }

    private func jariro(_ j: DulleJong) -> DulreoHwamyeon {
        if j.id == "bapjip" { return .bapjip }
        if j.id == "daepiso" { return .daepiso }
        return .mokrok(.dulle(j))
    }
}

struct BapjipView: View {
    @State private var galae: [BapjipGalae]?
    @State private var mot = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let l = galae {
                    Mokrok5(l) { g in
                        NavigationLink(value: DulreoHwamyeon.mokrok(.bapjip(g))) { Text(g.ireum) }
                            .buttonStyle(KeunDanchu())
                    }
                } else if mot {
                    Button("갈래를 받지 못했습니다 — 다시 받기") { bureogi() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["갈래를 받지 못했습니다"])
                } else {
                    Text("밥집 갈래를 받는 중입니다.").font(.title3)
                }
            }
            .padding()
        }
        .sokHwamyeon("식당")
        .task { if galae == nil { bureogi() } }
    }
    private func bureogi() {
        mot = false
        Task {
            let r = await Dulreo.bapjipGalae()
            await MainActor.run { if let r = r { galae = r } else { mot = true } }
        }
    }
}

struct DaepisoView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(DulleJong.daepi, id: \.0) { d in
                    NavigationLink(value: DulreoHwamyeon.mokrok(.daepiso(d.0, d.1))) { Text(d.0) }
                        .buttonStyle(KeunDanchu())
                }
            }
            .padding()
        }
        .sokHwamyeon("대피소")
    }
}

/// 찾은 곳 목록 — 다섯 개씩, 이름을 두드리면 그곳으로, 전화는 같은 줄의 동작
struct GotMokrokView: View {
    let cheo: GotCheo
    @State private var mokrok: [Got]?
    @State private var mot = ""
    @State private var gage: HaeseolJuso?   // 2.504.0 카카오맵 가게 쪽(앱 안 웹 화면)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let l = mokrok, !l.isEmpty {
                    Mokrok5(l) { g in
                        Button(g.julMal) { gotEuroGagi(g.jangso) }
                            .buttonStyle(KeunDanchu())
                            .accessibilityAction(named: "전화 걸기") { jeonhwa(g) }
                            .accessibilityAction(named: "메뉴·가격·영업시간 보기") { gageBogi(g) }   // 2.504.0 (261213, 이사장님 승인 「1」)
                            .accessibilityAction(named: "주소 듣기") { SoriEngine.shared.mal(g.juso.isEmpty ? "주소가 없습니다." : g.juso) }
                            .contextMenu {
                                if !g.jeonhwa.isEmpty { Button("전화 걸기 — \(g.jeonhwa)") { jeonhwa(g) } }
                                if !g.url.isEmpty { Button("메뉴·가격·영업시간 보기") { gageBogi(g) } }
                                Button("주소 듣기") { SoriEngine.shared.mal(g.juso.isEmpty ? "주소가 없습니다." : g.juso) }   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 주소가 없으면 빈 말 대신
                            }
                    }
                    Text("이름을 두드리시면 그곳까지 안내합니다. 전화 걸기, 메뉴·가격·영업시간 보기, 주소 듣기는 이름에서 위아래로 쓸어 고르십시오.").font(.body)
                } else if !mot.isEmpty {
                    Text(mot).font(.title3)
                    Button("다시 찾기") { chatgi() }.buttonStyle(KeunDanchu())
                } else {
                    Text("\(cheo.jemok)\(MalHagi.eul(cheo.jemok)) 찾는 중입니다.").font(.title3)   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 받침에 맞게 을/를
                }
            }
            .padding()
        }
        .sokHwamyeon(cheo.jemok)
        .task { if mokrok == nil { chatgi() } }
        .sheet(item: $gage) { SafariBogi(url: $0.url).ignoresSafeArea() }
    }

    /// 2.504.0 (261213, 이사장님 승인 「1」 공식 통로만) 카카오맵의 그 가게 쪽을 앱 안에서 엶 — 메뉴·가격·영업시간·후기, 톡주문이 되는 가게는 주문까지.
    ///   닫으면 목록으로 돌아오고, 같은 줄의 「전화 걸기」로 바로 주문 전화
    private func gageBogi(_ g: Got) {
        guard !g.url.isEmpty, let u = URL(string: g.url) else { SoriEngine.shared.mal("이곳은 카카오맵 가게 정보가 없습니다. 전화 걸기로 여쭤 보십시오."); return }
        Girok.shared.namgi("gage_bogi", ["galae": g.galae.components(separatedBy: ">").last?.trimmingCharacters(in: .whitespaces) ?? ""])
        gage = HaeseolJuso(url: u)
    }

    private func jeonhwa(_ g: Got) {
        let b = g.jeonhwa.filter { $0.isNumber }
        guard !b.isEmpty, let u = URL(string: "tel:" + b) else { SoriEngine.shared.mal("이곳은 전화번호가 없습니다."); return }
        UIApplication.shared.open(u)
    }

    private func chatgi() {
        mot = ""
        guard WichiEngine.shared.jigeum != nil else {
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 위치 허락이 꺼져 있으면 그렇다고 알림(잡는 중이라고만 되풀이하던 것)
            mot = WichiEngine.shared.geojeoldoem ? "위치 허락이 꺼져 있습니다. 폰 설정의 길눈에서 위치를 허용해 주십시오." : "아직 위치를 잡는 중입니다. 잠시 뒤 다시 찾기를 눌러 주십시오."
            SoriEngine.shared.mal(mot)
            return
        }
        Task {
            let r: [Got]?
            switch cheo {
            case .dulle(let j): r = await Dulreo.dulle(j)
            case .bapjip(let g): r = await Dulreo.bapjip(g.id)
            case .daepiso(_, let n): r = await Dulreo.daepiso(n)
            case .gabol(let a): r = await Dulreo.gabol(a)
            }
            await MainActor.run {
                guard let r = r else {
                    mot = "찾지 못했습니다. 통신이 끊겼을 수 있습니다."
                    SoriEngine.shared.mal(mot)
                    return
                }
                if r.isEmpty {
                    if case .daepiso(let i, _) = cheo {
                        mot = "\(i) 자료를 아직 받아 오지 못했습니다. 행정안전부 대피소 자료가 들어오는 대로 이 자리에서 알려 드립니다. 급하실 때는 가까운 주민센터나 학교 운동장으로 가시고, 둘레 찾기의 공공기관에서 주민센터를 찾으실 수 있습니다."
                    } else {
                        mot = "가까이에서 \(cheo.jemok)\(MalHagi.eul(cheo.jemok)) 찾지 못했습니다."   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 받침에 맞게 을/를
                    }
                    SoriEngine.shared.mal(mot)
                    return
                }
                mokrok = r
                SoriEngine.shared.mal("\(cheo.jemok) \(r.count)곳을 가까운 차례로 찾았습니다.", .jeongbo)
                Girok.shared.namgi("dulreo_mokrok", ["cheo": cheo.jemok, "su": r.count])
            }
        }
    }
}

// MARK: 고장 이야기

struct GojangView: View {
    @ObservedObject private var s = Seoljeong.shared
    @State private var mal = ""
    @State private var batneun = false
    @AccessibilityFocusState private var malChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button(batneun ? "알아보는 중입니다" : "지금 이 고장 이야기 듣기") { deutgi() }
                    .buttonStyle(KeunDanchu())
                if !mal.isEmpty {
                    Text(mal).font(.title3).accessibilityFocused($malChojeom)
                }
                Toggle(isOn: $s.gojangJadong) { Text("차 안에서 고장이 바뀌면 들려 주기").font(.title3.weight(.semibold)) }
                    .padding(.horizontal, 4)
                    .frame(minHeight: 60)
            }
            .padding()
        }
        .sokHwamyeon("고장 이야기")
    }

    private func deutgi() {
        guard !batneun else { return }
        // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 위치 허락이 꺼져 있으면 그렇다고 알림
        guard WichiEngine.shared.jigeum != nil else { SoriEngine.shared.mal(WichiEngine.shared.geojeoldoem ? "위치 허락이 꺼져 있습니다. 폰 설정의 길눈에서 위치를 허용해 주십시오." : "아직 위치를 잡는 중입니다."); return }
        batneun = true
        Task {
            let r = await Dulreo.gojang()
            await MainActor.run {
                batneun = false
                mal = r?.0 ?? "나스에 닿지 못했습니다. 통신을 확인해 주십시오."
                if mal.isEmpty { mal = "이 고장 이야기를 알아내지 못했습니다." }   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 빈 말이 오면 아무 말도 없던 것(안드로이드와 같게)
                SoriEngine.shared.mal(mal)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { malChojeom = true }
            }
        }
    }
}

// MARK: 사진 읽어 주기

struct SajinView: View {
    @State private var kamera = false
    @State private var sajin: UIImage?
    @State private var geul = ""
    @State private var ilneun = false
    @AccessibilityFocusState private var geulChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button(ilneun ? "사진을 읽고 있습니다" : (sajin == nil ? "사진 찍어 읽어 주기" : "다시 찍기")) {
                    guard !ilneun else { return }
                    guard UIImagePickerController.isSourceTypeAvailable(.camera) else { SoriEngine.shared.mal("이 기기에서는 카메라를 쓸 수 없습니다."); return }
                    // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 카메라 허락을 먼저 살핌 — 꺼져 있으면 아무 말 없이 빈 화면이 뜨던 것
                    switch AVCaptureDevice.authorizationStatus(for: .video) {
                    case .authorized: kamera = true
                    case .notDetermined:
                        AVCaptureDevice.requestAccess(for: .video) { ok in
                            DispatchQueue.main.async {
                                if ok { kamera = true } else { SoriEngine.shared.mal("카메라를 쓸 수 없어 사진 읽어 주기를 켜지 못했습니다.") }
                            }
                        }
                    default:
                        SeoljeongDanyeo.shared.kameraMakhim("dul.sajin")   // 2.507.0 바로 켜러 가고, 마치면 이 자리로
                    }
                }
                .buttonStyle(KeunDanchu())
                if !geul.isEmpty {
                    Text(geul).font(.title3).accessibilityFocused($geulChojeom)
                }
                if sajin != nil && !ilneun {
                    Button("더 자세히 읽어 주기") { bonaegi("jasehi") }.buttonStyle(KeunDanchu())
                    Button("글씨만 읽어 주기 — 폰 안에서") { geulssi() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["글씨만 읽어 주기"])
                }
                Button("사람에게 물어보기 — 영상통화서비스") {
                    TabGil.shared.tab = 0
                    GilGil.shared.cheotHwamyeon()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.gingeup) }
                }
                .buttonStyle(KeunDanchu())
            }
            .padding()
        }
        .sokHwamyeon("사진 읽어 주기")
        .fullScreenCover(isPresented: $kamera) {
            KameraJjikgi { img in
                kamera = false
                if let img = img {
                    sajin = img
                    bonaegi("boki")
                }
            }
            .ignoresSafeArea()
        }
    }

    private func allim(_ t: String) {
        geul = t
        SoriEngine.shared.mal(t)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { geulChojeom = true }
    }

    private func bonaegi(_ mode: String) {
        guard let img = sajin, let jpeg = SajinView.jureogi(img) else { return }
        ilneun = true
        SoriEngine.shared.mal("사진을 읽고 있습니다. 잠시만 기다려 주십시오.", .jeongbo)
        Girok.shared.namgi("sajin", ["mode": mode])
        Task {
            let (_, mal) = await Dulreo.sajin(jpeg, mode)
            await MainActor.run {
                ilneun = false
                allim(mal)
            }
        }
    }

    /// 글씨만 — 아이폰 자체 글자 읽기(폰 안, 통신 없이)
    private func geulssi() {
        guard let cg = sajin?.cgImage else { return }
        ilneun = true
        let req = VNRecognizeTextRequest { r, _ in
            let t = ((r.results as? [VNRecognizedTextObservation]) ?? []).compactMap { $0.topCandidates(1).first?.string }
            DispatchQueue.main.async {
                ilneun = false
                allim(t.isEmpty ? "사진에서 글씨를 찾지 못했습니다. 글씨에 더 가까이 대고 다시 찍어 보십시오." : t.joined(separator: " "))
            }
        }
        req.recognitionLanguages = ["ko-KR", "en-US"]
        req.recognitionLevel = .accurate
        req.usesLanguageCorrection = true
        let o = SajinView.banghyang(sajin?.imageOrientation ?? .up)
        DispatchQueue.global(qos: .userInitiated).async {
            try? VNImageRequestHandler(cgImage: cg, orientation: o, options: [:]).perform([req])
        }
        Girok.shared.namgi("sajin", ["mode": "geulja_pon"])
    }

    /// 긴 쪽 1600픽셀로 줄여 JPEG
    static func jureogi(_ img: UIImage) -> Data? {
        let k = 1600 / max(img.size.width, img.size.height)
        guard k < 1 else { return img.jpegData(compressionQuality: 0.7) }
        let sz = CGSize(width: img.size.width * k, height: img.size.height * k)
        let r = UIGraphicsImageRenderer(size: sz)
        return r.image { _ in img.draw(in: CGRect(origin: .zero, size: sz)) }.jpegData(compressionQuality: 0.7)
    }

    static func banghyang(_ o: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch o {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
}

/// 아이폰 카메라로 한 장 찍기
struct KameraJjikgi: UIViewControllerRepresentable {
    let kkeut: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(kkeut) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.cameraCaptureMode = .photo
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let kkeut: (UIImage?) -> Void
        init(_ k: @escaping (UIImage?) -> Void) { kkeut = k }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            kkeut(info[.originalImage] as? UIImage)
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { kkeut(nil) }
    }
}

// MARK: 어디서 어디로 — 미리 들어 보기

struct MiriView: View {
    @State private var chulMal = ""
    @State private var mokMal = ""
    @State private var chul: Jangso?
    @State private var mok: Jangso?
    @State private var hubo: [Jangso] = []
    @State private var huboChul = false
    @State private var geul = ""
    @State private var batneun = false
    @AccessibilityFocusState private var geulChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !hubo.isEmpty {
                    Text(huboChul ? "출발지를 고르십시오." : "목적지를 고르십시오.").font(.title3)
                    Mokrok5(hubo) { j in
                        Button(j.ireum + (j.juso.isEmpty ? "" : " — " + j.juso)) { goreugi(j) }
                            .buttonStyle(KeunDanchu())
                    }
                    Button("고르지 않고 돌아가기") { hubo = [] }.buttonStyle(KeunDanchu())   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 후보에서 빠져나올 길(안드로이드와 같게)
                } else {
                    TextField("가실 곳 — 이름이나 주소를 넣고 엔터", text: $mokMal)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                        .submitLabel(.search)
                        .onSubmit { chatgi(mokMal, chul: false) }
                    if let m = mok {
                        Button(batneun ? "미리 들어 보는 중입니다" : "\(m.ireum) — 미리 들어 보기") { deutgi() }
                            .buttonStyle(KeunDanchu())
                    }
                    if !geul.isEmpty {
                        Text(geul).font(.title3).accessibilityFocused($geulChojeom)
                        Button("다시 듣기") { SoriEngine.shared.mal(geul) }.buttonStyle(KeunDanchu())
                        if chul == nil, let m = mok {
                            Button("이 길로 가기 — \(m.ireum)") { gotEuroGagi(m) }.buttonStyle(KeunDanchu())
                        }
                    }
                    DisclosureGroup("출발지 바꾸기 — 지금은 \(chul?.ireum ?? "지금 내 자리")") {
                        VStack(alignment: .leading, spacing: 10) {
                            TextField("출발지 — 이름이나 주소를 넣고 엔터", text: $chulMal)
                                .textFieldStyle(.roundedBorder)
                                .font(.title3)
                                .submitLabel(.search)
                                .onSubmit { chatgi(chulMal, chul: true) }
                            if chul != nil {
                                Button("출발지를 지금 내 자리로") {
                                    chul = nil
                                    geul = ""
                                    SoriEngine.shared.mal("출발지를 지금 내 자리로 바꿨습니다.", .jeongbo)   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 바꾼 것을 알림(안드로이드와 같게)
                                }
                                .buttonStyle(KeunDanchu())
                            }
                        }
                    }
                    .font(.title3)
                }
            }
            .padding()
        }
        .sokHwamyeon("어디서 어디로")
    }

    private func chatgi(_ q0: String, chul c: Bool) {
        let q = q0.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        Task {
            let r = await Chatgi.jangso(q)
            await MainActor.run {
                guard let r = r, !r.isEmpty else {
                    SoriEngine.shared.mal(r == nil ? "찾지 못했습니다. 통신을 확인해 주십시오." : "\(q)\(MalHagi.eul(q)) 찾지 못했습니다. 다른 이름으로 찾아 보십시오.")   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 받침에 맞게 을/를
                    return
                }
                huboChul = c
                hubo = r
            }
        }
    }

    private func goreugi(_ j: Jangso) {
        if huboChul { chul = j } else { mok = j }
        hubo = []
        geul = ""
        if mok != nil { deutgi() }
    }

    private func deutgi() {
        guard let m = mok, !batneun else { return }
        let c: Jangso
        if let x = chul {
            c = x
        } else if let w = WichiEngine.shared.jigeum {
            c = Jangso(ireum: "지금 내 자리", juso: "", lat: w.lat, lon: w.lon)
        } else {
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 위치 허락이 꺼져 있으면 그렇다고 알림
            SoriEngine.shared.mal(WichiEngine.shared.geojeoldoem ? "위치 허락이 꺼져 있습니다. 폰 설정의 길눈에서 위치를 허용해 주십시오. 출발지를 바꾸셔도 됩니다." : "아직 위치를 잡는 중입니다. 출발지를 바꾸셔도 됩니다.")
            return
        }
        batneun = true
        SoriEngine.shared.mal("미리 들어 보는 중입니다. 잠시만 기다려 주십시오.", .jeongbo)
        Task {
            let t = await Dulreo.miri(c, chul == nil, m)
            await MainActor.run {
                batneun = false
                geul = t ?? "미리 들어 보기를 셈하지 못했습니다. 다시 해 주십시오."
                SoriEngine.shared.mal(geul)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { geulChojeom = true }
                Girok.shared.namgi("miri", [:])
            }
        }
    }
}

// MARK: 마실

struct MasilView: View {
    @ObservedObject private var m = Masil.shared
    @State private var mot = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !m.gojang.isEmpty {
                    Mokrok5(m.gojang) { g in
                        NavigationLink(value: DulreoHwamyeon.masilGo(g.id)) { Text(g.ireum) }
                            .buttonStyle(KeunDanchu())
                    }
                    Text("앉은자리에서 다녀오는 여행입니다. 가는 길과 그 고장의 것을 차례로 들으시고, 가끔은 겪는 일도 만나십니다.").font(.body)
                } else if mot {
                    Button("마실 이야기를 받지 못했습니다 — 다시 받기") { bureogi() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["마실 이야기를 받지 못했습니다"])
                } else {
                    Text("마실 이야기를 받는 중입니다.").font(.title3)
                }
            }
            .padding()
        }
        .sokHwamyeon("마실")
        .task { if m.gojang.isEmpty { bureogi() } }
    }
    private func bureogi() {
        mot = false
        Task {
            let ok = await Masil.shared.bureogi()
            await MainActor.run { mot = !ok }
        }
    }
}

struct MasilGoView: View {
    let id: String
    @ObservedObject private var m = Masil.shared
    @State private var na = 0
    @State private var jog = ""
    @State private var quizDap: String?
    @State private var cheoeum = true   // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 첫 인사는 처음 열 때 한 번만(탭을 오가도 되풀이하지 않게)
    @AccessibilityFocusState private var chojeom: Bool

    private var go: MasilGojang? { m.gojang.first { $0.id == id } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let g = go {
                    if na >= g.madi.count {
                        // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 받침에 맞게 을/를
                        Text("오늘 \(g.jjalb.isEmpty ? g.ireum : g.jjalb)\(MalHagi.eul(g.jjalb.isEmpty ? g.ireum : g.jjalb)) 다녀오셨습니다. 같은 곳을 다시 떠나셔도 만나시는 일이 달라집니다.")
                            .font(.title3)
                            .accessibilityFocused($chojeom)
                        Button("한 번 더 떠나기") { na = 0; madiMal() }.buttonStyle(KeunDanchu())
                    } else {
                        let md = g.madi[na]
                        if md.quiz {
                            if let d = quizDap {
                                Text(d).font(.title3).accessibilityFocused($chojeom)
                                daeumDanchu(g)
                            } else {
                                Text("여쭈어 봅니다. \(md.mut)").font(.title3).accessibilityFocused($chojeom)
                                ForEach(Array(md.bogi.enumerated()), id: \.offset) { i, t in
                                    Button(t) {
                                        let d = (i == md.dap) ? "맞았습니다. " + md.matda : "이렇습니다. " + md.teulida
                                        quizDap = d
                                        SoriEngine.shared.mal(d)
                                    }
                                    .buttonStyle(KeunDanchu())
                                }
                            }
                        } else {
                            Text(md.t + ". " + md.mal + (jog.isEmpty ? "" : " " + jog))
                                .font(.title3)
                                .accessibilityFocused($chojeom)
                            daeumDanchu(g)
                        }
                    }
                } else {
                    Text("이 마실 이야기를 찾지 못했습니다.").font(.title3)
                }
            }
            .padding()
        }
        // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 짧은 이름이 비면 고장 이름으로(안드로이드와 같게)
        .sokHwamyeon(go.map { $0.jjalb.isEmpty ? $0.ireum : $0.jjalb } ?? "마실")
        .onAppear {
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 처음 열 때만 인사와 첫 마디(다시 보일 때마다 되풀이하던 것, 안드로이드와 같게)
            guard cheoeum else { return }
            cheoeum = false
            if let g = go { SoriEngine.shared.mal("\(g.ireum). \(g.han). 떠납니다.") }
            madiMal()
        }
    }

    @ViewBuilder
    private func daeumDanchu(_ g: MasilGojang) -> some View {
        let kkeutin = na >= g.madi.count - 1
        Button(kkeutin ? "다녀왔습니다 — 마무리" : "다음으로 (\(na + 2)번째 마디)") {
            na += 1
            madiMal()
        }
        .buttonStyle(KeunDanchu())
        Text("모두 \(g.madi.count)마디 가운데 \(na + 1)번째입니다.").font(.body)
    }

    private func madiMal() {
        quizDap = nil
        jog = ""
        guard let g = go else { return }
        if na >= g.madi.count {
            SoriEngine.shared.mal("다녀오셨습니다.")
            Girok.shared.namgi("masil_kkeut", ["id": id])
        } else {
            let md = g.madi[na]
            if md.quiz {
                SoriEngine.shared.mal("여쭈어 봅니다. " + md.mut)
            } else {
                jog = m.hanjogak(md.gyeokda)
                SoriEngine.shared.mal(md.mal + (jog.isEmpty ? "" : " " + jog))
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { chojeom = true }
    }
}
