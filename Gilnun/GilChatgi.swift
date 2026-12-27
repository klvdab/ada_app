// 길 찾기 탭 — 2단계 첫 묶음(목적지 찾기, 즐겨찾기, 걷는 안내, 차 안 안내, 도착)
// 화면 원칙: 여정이 있으면 맨 위 한 줄에 "지금 무슨 차례인지"와 그 차례의 단추를 한 자리에.
// 안내는 화면이 아니라 안내 엔진이 맡으므로, 화면을 떠나도, 음악을 틀어도, 폰이 잠겨도 이어집니다.
import SwiftUI

enum GilHwamyeon: Hashable {
    case gyeolgwa(String)
    case mokjeok(Jangso)
    case jeulgyeo
    case gicho
    case jiha(Jangso)
    case beoseu(Jangso)
    case jeongryujang(Jangso, Jeongryujang)
    case talgeot
    case gingeup
    case jiinGoreugi
    case jiinMyeongdan
    case jeomMok      // 2.10.0 가까운 점지도 → 2.505.0 점지도(나만의 길과 함께)
    case naeGil       // 2.505.0 나만의 길
    case jeomGil(JeomMok)   // 2.78.0 길 고르기 — 이 길 따라 걷기, 거꾸로 걷기
    case munje        // 2.10.0 여기 문제 있어요
    case doe          // 2.13.0 되짚어 나가기
    case qr           // 2.13.0 QR 찾기
    case malgil       // 2.14.0 말로 그린 길(실내)
    case yudo         // 2.14.0 음성유도기와 승강기
    case munChatgi    // 2.15.0 문 찾기(카메라 눈)
    case chaBureugi   // 2.58.0 차 부르기(복지콜·교통약자 콜·정기 호출)
    case chajeun      // 2.93.0 요즘 찾으신 곳
    case gyotong      // 2.93.0 교통편(기차·고속버스·시외버스·여객선)
    case yemae        // 2.504.0 예매 도우미(고속버스)
}

/// 길 찾기 탭의 길(화면 쌓임) — 목적지를 정하면 첫 화면으로 곧장 돌아가게
final class GilGil: ObservableObject {
    static let shared = GilGil()
    @Published var path = NavigationPath()
    func cheotHwamyeon() { path = NavigationPath() }
}

struct GilChatgiTab: View {
    @ObservedObject private var gil = GilGil.shared
    var body: some View {
        NavigationStack(path: $gil.path) {
            GilChatgiView()
                .navigationDestination(for: GilHwamyeon.self) { h in
                    switch h {
                    case .gyeolgwa(let q): ChatgiGyeolgwaView(mal: q)
                    case .mokjeok(let j): MokjeokView(j: j)
                    case .jeulgyeo: JeulgyeoView()
                    case .gicho: GichoSiheomView()
                    case .jiha(let j): JihacheolGilView(mok: j)
                    case .beoseu(let j): BeoseuChatgiView(mok: j)
                    case .jeongryujang(let j, let jr): JeongryujangView(mok: j, j: jr)
                    case .talgeot: TalgeotView()
                    case .gingeup: GinGeupView()
                    case .jiinGoreugi: JiinGoreugiView()
                    case .jiinMyeongdan: JiinMyeongdanView()
                    case .jeomMok: GakkaunJeomView()
                    case .naeGil: NaeGilView()
                    case .jeomGil(let j): JeomGilGoreugiView(j: j)
                    case .munje: MunjeView()
                    case .doe: DoeView()
                    case .qr: QrView()
                    case .malgil: MalgilView()
                    case .yudo: YudoView()
                    case .munChatgi: MunChatgiView()
                    case .chaBureugi: ChaBureugiView()
                    case .chajeun: ChajeunView()
                    case .gyotong: GyotongView()
                    case .yemae: YemaeDoumiView()
                    }
                }
        }
    }
}

struct GilChatgiView: View {
    @ObservedObject private var y = YeojeongEngine.shared
    @ObservedObject private var doe = DoeEngine.shared
    @ObservedObject private var malgil = MalgilEngine.shared
    @ObservedObject private var naeGeurigi = NaeGeurigi.shared   // 2.505.0
    @ObservedObject private var jeom = JeomEngine.shared
    @ObservedObject private var sj = Seoljeong.shared   // 2.52.0 처음 안내 줄
    @ObservedObject private var bs = BangsongEngine.shared   // 2.59.0 방송 이어 듣기
    @ObservedObject private var gongji = GongjiEngine.shared   // 2.60.0 편집 중 화면 굳히기에 씀
    @ObservedObject private var ollim = OllimEngine.shared
    @ObservedObject private var sh = SinhogiEngine.shared   // 2.73.0 음향신호기 찾기 켜기·멈추기
    @ObservedObject private var gg = GinGeup.shared         // 2.73.0 영상통화 요청·통화 중 글자
    @AppStorage("gn.cheotAnnae") private var cheotNajung = false
    @State private var mal = ""
    @State private var jeokgi = false   // 2.516.0 (이사장님 12-24 16시 46분 「주소를 쓰는 편집창이 열려서 많이 불편」) 편집창은 「글로 적어 찾기」를 누를 때만 엶
    @State private var geuBakkPyeol = false   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 그 밖에 펼치기·접기 — 안드로이드처럼 글자가 바뀜
    @AccessibilityFocusState private var meoriChojeom: Bool
    @State private var meomchumKkeutTtae = Date.distantPast   // 2.516.11 하던 일 멈추기를 누른 때
    @State private var meomchumHwaginTtae = Date.distantPast   // 2.502.0 길 안내 중 「하던 일 멈추기」는 한 번 더 눌러야 멈춤
    // 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산) 편집창에 글자를 넣으시는 동안 화면을 굳혀 둠 —
    //   위아래 줄이 새로 생기거나 사라지지 않고, 편집창이 여정 칸으로 바뀌지 않으며, 마이크 듣기도 쉼
    @FocusState private var pyeonjip: Bool
    @State private var gut: Gut?
    private struct Gut { let gongji: Bool; let ollim: Bool; let ieo: Bool; let cheot: Bool; let malgil: Bool; let doe: Bool }
    private func boim(_ k: KeyPath<Gut, Bool>, _ jigeum: Bool) -> Bool { gut?[keyPath: k] ?? jigeum }
    private func gutHigi() -> Gut {
        Gut(gongji: gongji.gingeupSae != nil, ollim: ollim.saePan != nil, ieo: bs.itda && bs.jeonhwaDwi,
            cheot: !cheotNajung && !sj.bopokJaem, malgil: malgil.geotneun, doe: doe.sangtae != .swim)
    }
    private func chatgi() {
        let q = mal.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        pyeonjip = false; jeokgi = false   // 2.516.0 찾으면 편집창을 닫음. 2.504.0 (261217-I121, 이사장님 말씀 12-17 「편집창이 떠서 없어지지도 않고 버티는건」) 빈 칸에서 엔터를 쳐도 편집이 끝나고 자판이 내려감(예전에는 빈 칸이면 그대로 남음)
        guard !q.isEmpty else { return }
        // 2.93.0 (261017-I47, 이사장님 승인 2026-10-17) 자동 입력 — 엔터를 치면 맨 위 후보로(딱 맞는 이름이면 그것, 역·정류장·터미널로 끝나면 적으신 그대로 찾기)
        if let h = Chajeun.shared.wi(q) { GilGil.shared.path.append(GilHwamyeon.mokjeok(h.j)); return }
        GilGil.shared.path.append(GilHwamyeon.gyeolgwa(q))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if boim(\.gongji, gongji.gingeupSae != nil) { GingeupGongjiJul() }   // 2.9.0 읽지 않은 긴급 공지 — 맨 위
                if boim(\.ollim, ollim.saePan != nil) { OllimJul() }                 // 2.54.0 새 판이 있을 때만 — 두드리면 테스트플라이트에서 업데이트
                // 2.59.0 통화로 멈춘 방송이 있으면 — 통화가 끝난 뒤 한 번 누르면 이어 들음(이사장님 승인 2026-10-09)
                if boim(\.ieo, bs.itda && bs.jeonhwaDwi) {
                    Button("방송 이어 듣기 — \(bs.jemok.isEmpty ? "듣던 방송" : bs.jemok)") { bs.ieoDeutgi() }
                        .buttonStyle(KeunDanchu())
                }
                // 2.12.6 하던 일 멈추기 — 접지 않고 맨 위에(이사장님 승인 1)
                // 2.52.0 무엇이 진행 중이든 아니든 늘 맨 위에(이사장님 승인 2026-10-06 — 문 찾기 중에 줄이 사라졌던 일)
                Button("하던 일 멈추기 — 안내를 모두 멈추고 새 목적지 찾기") {
                    // 2.502.0 (261206, 이사장님 승인 「그래」) 버스 정류장에서 길게 읽는 소리를 멈추려 화면을 만지시다 이 단추가 눌려
                    //   버스 안내가 꺼진 일 — 길 안내·버스 안내 중이면 처음 누르실 때 여쭙고, 10초 안에 한 번 더 누르셔야 멈춤
                    let ilJung = YeojeongEngine.shared.jigeum != nil || BeoseuTagi.shared.sangtae != .eopseum
                    if ilJung && Date().timeIntervalSince(meomchumHwaginTtae) > 10 {
                        meomchumHwaginTtae = Date()
                        Girok.shared.namgi("meomchum_hwagin", [:])
                        SoriEngine.shared.mal("길 안내 중입니다. 정말 멈추시려면 한 번 더 누르십시오.", .gyeonggo)
                        return
                    }
                    meomchumHwaginTtae = .distantPast
                    AnnaeEngine.shared.haneunIlMeomchum()
                    // 2.516.11 (이사장님 12-28 0시 21분 「왜 키보드가 열려서 버튼을 다 가리는건지」) 멈춘 뒤 커서를 「글로 적어 찾기」로 옮기던 것을 뺌 —
                    //   12-28 0시 17분 26초 멈춘 그 순간 편집창이 열림(커서가 옮겨 간 자리를 이어 누르심). 편집창도 닫고, 2초 동안은 「글로 적어 찾기」를 받지 않음
                    mal = ""; pyeonjip = false; jeokgi = false
                    meomchumKkeutTtae = Date()
                }
                .buttonStyle(KeunDanchu())
                if boim(\.cheot, !cheotNajung && !sj.bopokJaem) {
                    // 2.52.0 처음 안내는 화면 전체를 덮지 않고 첫 화면 안 한 줄로
                    NavigationLink { CheotAnnaeView { } } label: { Text("처음 안내 — 흰지팡이 당부와 보폭 재기, 처음 한 번").accessibilityInputLabels(["처음 안내"]) }
                        .buttonStyle(KeunDanchu())
                }
                if boim(\.malgil, malgil.geotneun) {
                    // 2.14.0 말로 그린 길을 걷는 중이면 맨 위에
                    NavigationLink(value: GilHwamyeon.malgil) { Text("말로 적은 나만의 길 — 따라 걷는 중, \(malgil.jemok)") }
                        .buttonStyle(KeunDanchu())
                }
                if boim(\.doe, doe.sangtae != .swim) {
                    // 2.13.0 되짚어 나가기 기억·안내 중이면 맨 위에(속 화면을 떠나도 찾기 쉽게)
                    NavigationLink(value: GilHwamyeon.doe) {
                        Text(doe.sangtae == .gieok ? "되짚어 나가기 — 길을 기억하는 중, 나가실 때 누르십시오" : "되짚어 나가기 — 나가는 길 안내 중")
                    }
                    .buttonStyle(KeunDanchu())
                }
                if gut == nil, let m = jeom.muleum {
                    JeomMuleumPan(m: m, chojeom: $meoriChojeom)   // 2.10.0 점지도로 걸을까요
                } else if gut == nil, jeom.bulleoneun {
                    // 2.78.0 (261015-I32, 이사장님 승인 2026-10-15) 점지도를 불러오는 동안 — 안드로이드와 같게
                    Button("점지도를 불러오는 중입니다 — 그만두기") { jeom.geuman() }
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($meoriChojeom)
                } else if gut == nil, let g = jeom.gil {
                    TtaraPan(g: g, chojeom: $meoriChojeom)        // 2.10.0 점지도 따라 걷는 중
                } else if gut == nil, let yj = y.jigeum {
                    YeojeongPan(yj: yj, chojeom: $meoriChojeom)
                } else {
                    // 2.60.0 여러 줄 — 긴 이름을 넣어도 글자가 옆으로 밀려 흐르지 않고 아래로 줄을 바꿈(엔터는 찾기)
                    if !jeokgi {
                        // 2.516.0 (이사장님 12-24 16시 46분) 첫 화면에는 편집창을 두지 않음 — 말로 하기가 먼저, 글로 적으실 때만 이 단추로 엶
                        Button("어디로 가실까요 — 글로 적어 찾기") {
                            if Date().timeIntervalSince(meomchumKkeutTtae) < 2 { Girok.shared.namgi("jeokgi_mageum", ["dwi": "meomchum"]); return }   // 2.516.11 멈춘 바로 뒤 이어 누른 것은 받지 않음
                            jeokgi = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { pyeonjip = true }
                        }
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($meoriChojeom)
                    } else {
                    TextField("어디로 가실까요 — 이름이나 주소를 넣고 엔터", text: $mal, axis: .vertical)
                        .lineLimit(1...4)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                        .submitLabel(.search)
                        .focused($pyeonjip)
                        .accessibilityFocused($meoriChojeom)
                        .onSubmit { chatgi() }
                        .onChange(of: mal) { v in if v.contains("\n") { chatgi(); mal = mal.replacingOccurrences(of: "\n", with: "") } }
                    // 2.504.0 (261217-I121) 편집을 그만두는 단추 — 자판을 내리고 편집창도 닫음(2.516.0)
                    Button("적기 그만두기 — 자판 닫기") { mal = ""; pyeonjip = false; jeokgi = false }
                        .buttonStyle(KeunDanchu())
                    }
                    // 2.93.0 (261017-I47, 이사장님 승인 2026-10-17) 자동 입력 — 요즘 찾으신 곳과 즐겨찾기에서 맞는 곳 세 줄까지(웹 길눈 jachu.js에서 옮김)
                    if !mal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { JachuHubo(mal: mal) }
                    NavigationLink(value: GilHwamyeon.jeomMok) { Text(naeGeurigi.geurineun ? "점지도 — 나만의 길을 그리는 중" : "점지도 — 둘레의 점지도와 나만의 길").accessibilityInputLabels(["점지도"]) }   // 2.505.0 겉으로(이사장님 「맞아」 12-18)
                        .buttonStyle(KeunDanchu())
                    NavigationLink(value: GilHwamyeon.jeulgyeo) { Text("즐겨찾기 — 자주 가는 곳") }
                        .buttonStyle(KeunDanchu())
                    NavigationLink(value: GilHwamyeon.chajeun) { Text("요즘 찾으신 곳 — 다시 한 번에 가기") }   // 2.93.0
                        .buttonStyle(KeunDanchu())
                    NavigationLink(value: GilHwamyeon.chaBureugi) { Text("차 부르기 — 복지콜, 교통약자 콜, 정기 호출") }
                        .buttonStyle(KeunDanchu())
                    NavigationLink(value: GilHwamyeon.gyotong) { Text("교통편 — 기차, 고속버스, 시외버스, 여객선 시간표") }   // 2.93.0
                        .buttonStyle(KeunDanchu())
                    Button("지금 내 자리 듣기") { AnnaeEngine.shared.jigeumJari() }
                        .buttonStyle(KeunDanchu())
                }
                MalHagiDanchu()
                NavigationLink(value: GilHwamyeon.gingeup) {
                    // 2.73.0 안드로이드와 같게 — 요청 중·통화 중이면 그렇다고
                    Text(gg.sangtae == .eopseum ? "보아드림 서비스 — 가족·지인, 자원봉사자, 해설사에게 화상통화"
                         : gg.sangtae == .yocheong ? "보아드림 요청 중 — 통화 화면으로" : "보아드림 통화 중 — 통화 화면으로")
                }
                .buttonStyle(KeunDanchu())
                // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 펼치면 「그 밖에 접기」로 글자가 바뀜(안드로이드와 같게), 기초 시험은 설정 탭 더 보기에만 둠
                DisclosureGroup(isExpanded: $geuBakkPyeol) {
                    VStack(alignment: .leading, spacing: 10) {
                        Button("주변 신호기 살피기 — 있는지, 블루투스로 울릴 수 있는지") { SinhogiEngine.shared.juByeonSalpigi() }   // 2.45.0
                            .buttonStyle(KeunDanchu())
                        Button("음향신호기 울리기 — 신호 안내") { SinhogiEngine.shared.ulligi(2) }
                            .buttonStyle(KeunDanchu())
                        Button("음향신호기 울리기 — 위치 안내") { SinhogiEngine.shared.ulligi(1) }   // 2.72.0 안드로이드와 같게(이사장님 승인 2026-10-14)
                            .buttonStyle(KeunDanchu())
                        // 2.73.0 안드로이드와 같게(이사장님 승인 2026-10-14) — 켤 때 알려 드리고, 다시 누르면 멈춤
                        Button(sh.chatneunJung ? "음향신호기 찾기 멈추기" : "음향신호기 찾기 — 가까워질수록 소리가 빨라집니다") {
                            if sh.chatneunJung { sh.chatgiKkeugi("음향신호기 찾기를 멈췄습니다.") }
                            else if let m = sh.makimMal() { SoriEngine.shared.mal(m, .annae) }   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 블루투스를 쓸 수 없으면 켜지 않고 까닭만
                            else {
                                sh.chatgiKyeogi()
                                SoriEngine.shared.mal("음향신호기 찾기를 켭니다. 가까워질수록 소리가 빨라집니다. 다시 누르시면 멈춥니다.", .annae)
                            }
                        }
                            .buttonStyle(KeunDanchu())
                        NavigationLink(value: GilHwamyeon.doe) { Text("되짚어 나가기 — 들어온 길로 혼자 나오기") }
                            .buttonStyle(KeunDanchu())
                        NavigationLink(value: GilHwamyeon.qr) { Text("QR 찾기 — 카메라로 둘레의 QR 저절로 찾기") }
                            .buttonStyle(KeunDanchu())
                        NavigationLink(value: GilHwamyeon.yudo) { Text("음성유도기와 승강기 — 가까운 역의 음성유도기, 엘리베이터") }
                            .buttonStyle(KeunDanchu())
                        NavigationLink(value: GilHwamyeon.munChatgi) { Text("문 찾기 — 카메라로 앞의 문을 찾아 방향과 걸음 수로") }
                            .buttonStyle(KeunDanchu())
                    }
                } label: {
                    Text(geuBakkPyeol ? "그 밖에 접기" : "그 밖에 펼치기")
                }
                .font(.title3)
            }
            .padding()
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard !pyeonjip else { return }   // 2.60.0 편집 중에는 커서를 옮기지 않음
            meoriChojeom = false   // 2.12.1 탭을 고를 때마다 첫 줄로
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { if !pyeonjip { meoriChojeom = true } }
        }
        .tabChojeom {   // 2.108.0 탭을 고르면 첫 줄로(편집 중에는 옮기지 않음)
            guard !pyeonjip else { return }
            meoriChojeom = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { if !pyeonjip { meoriChojeom = true } }
        }
        .onChange(of: pyeonjip) { p in
            if p { gut = gutHigi(); MalHagi.shared.pyeonjipSijak() }
            else { gut = nil; MalHagi.shared.pyeonjipKkeut() }
        }
        // 2.504.0 (261217-I121) 편집하시는 사이에 길 안내나 점지도가 시작되면 편집을 끝내 안내 화면이 보이게 함 — 편집칸이 안내 자리를 차지하고 남던 일
        .onChange(of: y.jigeum != nil) { i in if i { pyeonjip = false } }
        .onChange(of: jeom.gil != nil) { i in if i { pyeonjip = false } }
        .onChange(of: jeom.muleum != nil) { i in if i { pyeonjip = false } }
        .onDisappear { if pyeonjip { pyeonjip = false; gut = nil; MalHagi.shared.pyeonjipKkeut() } }
    }
}

/// 여정 머리 — 지금 차례 한 줄과 그 차례의 큰 단추를 한 자리에
struct YeojeongPan: View {
    let yj: Yeojeong
    var chojeom: AccessibilityFocusState<Bool>.Binding
    @ObservedObject private var a = AnnaeEngine.shared
    @ObservedObject private var jikimi = TalgeotJikimi.shared   // 2.64.0 내리셨는지 여쭙기
    @ObservedObject private var yje = YeojeongEngine.shared   // 2.90.0 탈것 목록 펼침
    @ObservedObject private var gy = GilGyehoek.shared   // 2.142.0 여정 계획

    private var mok: String { yj.mokjeok.ireum }
    /// 2.65.0 (261012-I19, 이사장님 지시 2026-10-12) 「무엇을 타고 계신가요」 대답 단추 — 차와 걷기를 맨 앞에
    ///   (복지콜이 막혀 서 있자 앱이 걷는다고 고집하고, 버스로 잘못 알던 일)
    private let barojapgiMokrok: [(Talgeot, String)] = [(.cha, "차를 타고 있습니다"), (.georeum, "걷고 있습니다"), (.gicha, "기차를 타고 있습니다"), (.beoseu, "버스를 타고 있습니다"), (.jihacheol, "지하철을 타고 있습니다"), (.seonbak, "배를 타고 있습니다")]

    /// 지금 알고 있는 것을 말로 — 「걷고 계신 것으로」, 「지하철을 타고 계신 것으로」
    private func alGoItneunMal(_ t: Talgeot) -> String {
        switch t {
        case .georeum: return "걷고 계신 것으로"
        case .jihacheol: return "지하철을 타고 계신 것으로"
        default: let n = Annae.talgeotIreum(t); return "\(n)\(Annae.eulReul(n)) 타고 계신 것으로"   // 2.77.0 부른 콜이면 「복지콜을」
        }
    }

    /// 2.77.0 부른 콜이 있으면 「차를 타고 있습니다」 대신 「복지콜을 타고 있습니다」
    private func barojapgiGeul(_ e: (Talgeot, String)) -> String {
        guard e.0 == .cha else { return e.1 }
        let n = Annae.talgeotIreum(.cha)
        return "\(n)\(Annae.eulReul(n)) 타고 있습니다"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 여정 계획을 따라가는 중이면 맨 위에 지금 차례와 남은 차례
            if let gp = gy.jigeum {
                GyehoekKan(g: gp)
            }
            // 2.503.0 (261208, 이사장님 승인 「1」) 여정 미리 듣기
            if gy.jigeum != nil || gy.jeanJung != nil || YeojeongMiri.shared.hwalseong {
                MiriDeutgiKan()
            }
            if let b = yj.beoseu, yj.danggye == .taneunGotKkaji {
                beoseuDanchu(b)
            } else if let g = yj.jiha, yj.danggye == .taneunGotKkaji || yj.danggye == .taneunJung {
                jihaDanchu(g)
            } else {
                gibonDanchu
            }
            // 2.92.0 (261017-I46, 이사장님 승인 2026-10-17) 지난 여정·도착을 여쭌 바로 그 자리에 대답 단추(웹 길눈에서 옮김)
            if yje.dochakMureum {
                Button("\(mok)에 도착했습니다 — 여정 끝내기") { a.kkeut() }
                    .buttonStyle(KeunDanchu())
            }
            if yje.jinanMureum {
                Button("지난 여정 끝내기 — 예상 도착 시간이 30분 넘게 지났습니다") { a.kkeut() }
                    .buttonStyle(KeunDanchu())
                Button("이어서 가기 — \(mok)까지 안내를 이어 갑니다") { yje.ieogaGagi() }
                    .buttonStyle(KeunDanchu())
            }
            // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 「내리셨습니까」를 여쭌 바로 그 자리에 대답 단추
            if jikimi.naerimMureum && yj.danggye == .taneunJung {
                Button("아직 \(Annae.talgeotIreum(YeojeongEngine.shared.talgeot))에 타고 있습니다 — 안내 이어 가기") { jikimi.ajikTago() }
                    .buttonStyle(KeunDanchu())
            }
            // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 탈것 바로잡기를 펼치기 밖, 맨 위 큰 단추 바로 아래에 둠 —
            //   KTX에서 바로잡는 단추를 찾지 못해 내렸습니다로 여정을 끝내셔야 했던 일
            // 2.65.0 (261012-I19, 이사장님 지시 2026-10-12) 「무엇을 타고 계신가요」로 여쭙고 차·걷기도 넣음, 남은 길을 걷는 차례에도 보임 —
            //   복지콜이 막혀 서 있자 앱이 걷는다고 고집해 바로잡기 어려웠던 일. 지금 알고 있는 것은 빼고 나머지만
            // 2.90.0 (261017-I44, 이사장님 승인 2026-10-17) 평소에는 「탈것 바꾸기」 한 줄만 — 누르시거나 「탈것 바꿔」라고 하시면 목록을 펼침.
            //   길눈이 스스로 탈것을 바꾸었을 때와 내리셨는지 여쭐 때는 저절로 펼침. 고르시면 다시 접음
            //   (KTX 부산행에서 기차로 정하신 뒤에도 다섯 단추가 늘 남아 있던 일)
            if yj.danggye == .taneunJung || yj.danggye == .namEunGil || (yj.jiha != nil && yj.danggye == .taneunGotKkaji) {
                let jigeum: Talgeot = yj.danggye == .namEunGil ? .georeum : YeojeongEngine.shared.talgeot
                let pyeol = yje.talgeotPyeolchim || (jikimi.naerimMureum && yj.danggye == .taneunJung)
                Button(pyeol ? "무엇을 타고 계신가요? 지금은 \(alGoItneunMal(jigeum)) 알고 있습니다 — 탈것 목록 접기"
                             : "탈것 바꾸기 — 지금은 \(alGoItneunMal(jigeum)) 알고 있습니다") {
                    if pyeol { yje.talgeotMokrokJeopgi(); SoriEngine.shared.mal("탈것 목록을 접었습니다.") }
                    else { yje.talgeotMokrokPyeolgi(jadong: false); SoriEngine.shared.mal("탈것 목록을 펼쳤습니다. 바로 아래에서 고르십시오.") }
                }
                .buttonStyle(KeunDanchu())
                if pyeol {
                    ForEach(barojapgiMokrok.filter { $0.0 != jigeum }, id: \.0) { e in
                        Button(barojapgiGeul(e)) {
                            if e.0 == .georeum { a.naeryeotda(mal: "걷고 계신 것으로 알겠습니다. 점지도가 있는지 확인해 드리겠습니다.") }
                            else { a.talgeotBarojapgi(e.0) }
                        }
                        .buttonStyle(KeunDanchu())
                    }
                }
            }
            if yj.danggye != .dochak {
                DisclosureGroup("여정 다른 할 일 펼치기") {
                    VStack(alignment: .leading, spacing: 10) {
                        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 타고 가는 중이거나 지하철 안내 중이면 언제나 탈것 바로잡기 단추를 바로 둠
                        //   (예전에는 지하철 안내 중에는 숨어 있어 잘못 본 지하철을 바로잡을 수 없었음)
                        if yj.danggye == .taneunJung || (yj.jiha != nil && yj.danggye == .taneunGotKkaji) {
                            // 걷기(내렸습니다)는 지하철 안내 중일 때만 — 차·버스 안이면 맨 위 큰 단추가 이미 「내렸습니다」
                            if yj.jiha != nil {
                                Button((yj.danggye == .taneunJung ? "밖으로 나왔습니다" : "걸어서 갑니다") + " — 남은 길 걸어서 안내") { a.naeryeotdaDanchu() }.buttonStyle(KeunDanchu())
                            }
                            NavigationLink(value: GilHwamyeon.talgeot) {
                                Text("그 밖의 탈것 바로잡기 — 지금 \(Annae.talgeotIreum(YeojeongEngine.shared.talgeot))\(Annae.ro(Annae.talgeotIreum(YeojeongEngine.shared.talgeot))) 알고 있습니다")
                            }
                            .buttonStyle(KeunDanchu())
                        }
                        Button("지금 내 자리 듣기") { a.jigeumJari() }.buttonStyle(KeunDanchu())
                        Button("여정 끝내기 — 목적지를 바꾸실 때도") { a.kkeut() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["여정 끝내기"])
                    }
                }
                .font(.title3)
            }
        }
    }

    @ViewBuilder
    private func beoseuDanchu(_ b: BeoseuGil) -> some View {
        if b.dochak {
            Button("\(b.jeongryujang.ireum) 정류장에 닿았습니다 — 버스에 탔습니다, 버스 안 안내") { a.beoseuTatda() }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused(chojeom)
            Button("오는 버스 듣기") {
                Task {
                    let m = await Beoseu.douchak(b.jeongryujang)
                    await MainActor.run { SoriEngine.shared.mal(m) }
                }
            }
            .buttonStyle(KeunDanchu())
        } else {
            Button("\(b.jeongryujang.ireum) 정류장까지 걸어가는 중 — 지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused(chojeom)
            Button("버스에 탔습니다 — 버스 안 안내") { a.beoseuTatda() }
                .buttonStyle(KeunDanchu())
        }
    }

    @ViewBuilder
    private func jihaDanchu(_ g: JihaGil) -> some View {
        if yj.danggye == .taneunGotKkaji && !g.ipguDochak {
            Button("\(g.ipgu.ireum)까지 걸어가는 중 — 지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused(chojeom)
            Button("열차에 탔습니다 — 지나는 역 알려 주기") { JihacheolEngine.shared.tatda(jadong: false) }
                .buttonStyle(KeunDanchu())
        } else if yj.danggye == .taneunGotKkaji {
            Button("\(g.ipgu.ireum)에 닿았습니다 — 열차에 탔습니다, 지나는 역 알려 주기") { JihacheolEngine.shared.tatda(jadong: false) }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused(chojeom)
        } else if g.kkeutnam || JihacheolEngine.shared.kkeutJjimjak {
            Button("\(g.to)역에 \(g.kkeutnam ? "닿았습니다" : "거의 오신 것 같습니다") — 밖으로 나왔습니다, 남은 길 걸어서 안내") { a.naeryeotdaDanchu() }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused(chojeom)
        } else {
            Button("\(g.to)역까지 지하철로 가는 중 — 몇 정거장 남았습니까") { a.hyeonhwang() }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused(chojeom)
        }
    }

    @ViewBuilder
    private var gibonDanchu: some View {
            switch yj.danggye {
            case .namEunGil:
                Button("\(mok)까지 걸어가는 중 — 지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                    .buttonStyle(KeunDanchu())
                    .accessibilityFocused(chojeom)
            case .taneunJung:
                let tn = Annae.talgeotIreum(YeojeongEngine.shared.talgeot)   // 2.77.0 부른 콜이면 그 이름으로
                Button("\(mok)까지 \(tn)\(Annae.ro(tn)) 가는 중 — 내렸습니다, 남은 길 걸어서 안내") {
                    a.naeryeotdaDanchu()
                }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused(chojeom)
                Button("지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                    .buttonStyle(KeunDanchu())
            case .dochak:
                Button("\(mok)에 도착했습니다 — 여정 끝내기") { a.kkeut() }
                    .buttonStyle(KeunDanchu())
                    .accessibilityFocused(chojeom)
            default:
                Button("\(mok)까지 — 걸어가기, 걷는 안내 시작") {
                    // 2.10.0 맞는 점지도가 있으면 한 번 여쭘
                    let m = yj.mokjeok
                    JeomEngine.shared.georeoGagiBoda(Jangso(ireum: m.ireum, juso: m.juso, lat: m.lat, lon: m.lon)) { q in
                        if let q = q { SoriEngine.shared.mal(q) }
                    }
                }
                    .buttonStyle(KeunDanchu())
                    .accessibilityFocused(chojeom)
                Button("차에 탔습니다 — 차 안 안내 시작") { a.chaTatda() }
                    .buttonStyle(KeunDanchu())
                // 2.90.0 (261017-I44, 이사장님 승인 2026-10-17) 기차·배도 처음부터
                Button("기차에 탔습니다 — 기차 안 안내 시작") { a.talgeotBarojapgi(.gicha) }
                    .buttonStyle(KeunDanchu())
                Button("배에 탔습니다 — 배 안 안내 시작") { a.talgeotBarojapgi(.seonbak) }
                    .buttonStyle(KeunDanchu())
            }
    }
}

/// 찾은 곳 목록 — 결과만 남기고 초점을 첫 줄로
struct ChatgiGyeolgwaView: View {
    let mal: String
    @State private var gyeolgwa: [Jangso]?
    @State private var mothbadeum = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let g = gyeolgwa {
                    if g.isEmpty {
                        Text("\(mal) — 찾지 못했습니다. 뒤로 가셔서 달리 적어 보십시오.").font(.title3)
                    } else {
                        Mokrok5(g) { j in
                            NavigationLink(value: GilHwamyeon.mokjeok(j)) {
                                Text("\(j.ireum) — \(j.juso)\(geoMal(j))")
                            }
                            .buttonStyle(KeunDanchu())
                        }
                    }
                } else if mothbadeum {
                    Button("찾기를 받지 못했습니다. 통신이 끊겼을 수 있습니다 — 다시 찾기") { chatgi() }
                        .buttonStyle(KeunDanchu())
                } else {
                    Text("\(mal) 찾는 중입니다.").font(.title3)
                }
            }
            .padding()
        }
        .sokHwamyeon("\(mal) 찾기")   // 2.75.0 안드로이드와 같게 — 제목
        .task { if gyeolgwa == nil { chatgi() } }
    }

    private func geoMal(_ j: Jangso) -> String {
        guard let w = WichiEngine.shared.jigeum else { return "" }
        // 2.504.0 (261210-I107, 이사장님 승인 「1」) 검색 목록에도 시 방향 — 「9시 방향 약 1.2킬로미터」
        let bang = w.banghyang >= 0 ? "\(MunChatgi.sigye(GanpanAllim.bangwi(w.lat, w.lon, j.lat, j.lon) - w.banghyang))시 방향 약 " : ""
        return ", " + bang + Annae.geoMal(WichiEngine.geori(w.lat, w.lon, j.lat, j.lon))
    }

    private func chatgi() {
        mothbadeum = false
        Task {
            let r = await Chatgi.jangso(mal)
            await MainActor.run {
                if let r = r { gyeolgwa = r } else { mothbadeum = true }
            }
        }
    }
}

/// 정한 곳 — 걸어가기, 차로 가기, 즐겨찾기에 담기
struct MokjeokView: View {
    let j: Jangso
    @ObservedObject private var jeul = Jeulgyeo.shared
    @State private var damam = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 먼 곳·섬이면 길눈이 짠 가장 알맞은 길을 맨 위에
                if let gp = gyehoekGil {
                    Button("길눈이 짠 길 — \(GilGyehoek.galraeMal(gp))로, 모두 \(gp.gugan.count)차례, 대략 \(GilGyehoek.bunMal(gp.chong)). 누르시면 이 길로 안내 시작") {
                        jeul.sseum(j)
                        GilGyehoek.shared.jeanHagi([gp])
                        if let gu = GilGyehoek.shared.hwakjeong() {
                            GilGil.shared.cheotHwamyeon()
                            MalHagi.shared.guganSijak(gu, ap: GilGyehoek.jeanMal(gp, cheot: true))
                        }
                    }
                    .buttonStyle(KeunDanchu())
                    DisclosureGroup("길눈이 짠 길의 차례 펼치기") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(gp.gugan.enumerated()), id: \.offset) { e in
                                Text("\(GilGyehoek.chasu[min(e.offset, 7)]), \(GilGyehoek.talMal(e.element.tal)) \(e.element.mok)까지 대략 \(GilGyehoek.bunMal(e.element.bun))").font(.title3)
                            }
                            Text("걸리는 시간은 보통 때의 어림입니다.").font(.title3)
                        }
                    }
                    .font(.title3)
                }
                // 2.93.0 (261017-I47, 이사장님 승인 2026-10-17) 섬이면 육지 교통편을 내놓지 않고 타는 공항·항구를(웹 길눈 seom.js에서 옮김)
                if let sm = seom {
                    Text(Seom.malGoreugi(sm, WichiEngine.shared.jigeum)).font(.title3)
                    ForEach(Array(Seom.taneungot(sm, WichiEngine.shared.jigeum, bihaeng: true).prefix(3).enumerated()), id: \.offset) { e in
                        NavigationLink(value: GilHwamyeon.mokjeok(Jangso(ireum: e.element.0.ireum, juso: "", lat: e.element.0.lat, lon: e.element.0.lon))) {
                            Text("비행기로 — \(e.element.0.ireum)" + (e.element.1 > 0 ? ", 여기서 \(Annae.geoMal(e.element.1))" : "") + Seom.ttaeKkori("bihaeng"))
                        }
                        .buttonStyle(KeunDanchu())
                    }
                    ForEach(Array(Seom.taneungot(sm, WichiEngine.shared.jigeum, bihaeng: false).prefix(3).enumerated()), id: \.offset) { e in
                        NavigationLink(value: GilHwamyeon.mokjeok(Jangso(ireum: e.element.0.ireum, juso: "", lat: e.element.0.lat, lon: e.element.0.lon))) {
                            Text("배로 — \(e.element.0.ireum)" + (e.element.1 > 0 ? ", 여기서 \(Annae.geoMal(e.element.1))" : "") + Seom.ttaeKkori("bae"))
                        }
                        .buttonStyle(KeunDanchu())
                    }
                    NavigationLink(value: GilHwamyeon.gyotong) { Text("교통편 — 여객선 시간표") }
                        .buttonStyle(KeunDanchu())
                } else {
                Button("\(j.ireum)\(geoMal) — 걸어가기, 걷는 안내 시작") {
                    jeul.sseum(j)
                    // 2.10.0 맞는 점지도가 있으면 "점지도로 걸을까요, 위성으로 걸을까요" 한 번 여쭘(점지도를 먼저 권함)
                    JeomEngine.shared.georeoGagiBoda(j) { q in if let q = q { SoriEngine.shared.mal(q) } }
                    GilGil.shared.cheotHwamyeon()
                }
                .buttonStyle(KeunDanchu())
                if gichaMok { gichaDanchu }   // 2.90.0 먼 기차역이면 기차로 가기를 맨 앞 가까이에
                if baeMok { baeDanchu }
                Button("차로 가기 — 차에 탔거나 곧 탑니다, 차 안 안내 시작") {
                    jeul.sseum(j)
                    AnnaeEngine.shared.chaTagi(j)
                    GilGil.shared.cheotHwamyeon()
                }
                .buttonStyle(KeunDanchu())
                if !gichaMok { gichaDanchu }
                if !baeMok { baeDanchu }
                // 2.93.0 지하철이 다니는 고장에서만(웹 길눈 seom.js 2026-09-08), 지금 시각에 끊겼을 만하면 그렇다고
                if jicheolGojang {
                    NavigationLink(value: GilHwamyeon.jiha(j)) {
                        Text("지하철로 가기 — 가까운 역, 갈아타기, 나갈 출구를 찾아 드립니다" + Seom.ttaeKkori("jicheol"))
                    }
                    .buttonStyle(KeunDanchu())
                }
                NavigationLink(value: GilHwamyeon.beoseu(j)) {
                    Text("버스로 가기 — 가까운 정류장과 오는 버스" + Seom.ttaeKkori("beoseu"))
                }
                .buttonStyle(KeunDanchu())
                if meon { NavigationLink(value: GilHwamyeon.gyotong) { Text("교통편 — 기차, 고속버스, 시외버스, 여객선 시간표") }.buttonStyle(KeunDanchu()) }
                }
                // 2.93.0 목적지가 공항·항구면 「타기 전에 챙길 것」
                if let jong = Seom.taneungosinga(j.ireum) {
                    DisclosureGroup("타기 전에 챙길 것 펼치기") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Seom.chaenggim[jong] ?? [], id: \.self) { t in Text(t).font(.title3) }
                            if j.ireum.contains("인천") && jong == "bihaenggi" { Text(Seom.incheonAnsim).font(.title3) }
                            if jong == "bae" { Button(baram.isEmpty ? "그곳 바람 알아보기" : baram) { baramBoda() }.buttonStyle(KeunDanchu()) }
                        }
                    }
                    .font(.title3)
                }
                if damam || jeul.itna(j) {
                    Text("즐겨찾기에 담겨 있습니다.").font(.title3)
                } else {
                    Button("즐겨찾기에 담기") {
                        jeul.damgi(j)
                        damam = true
                        SoriEngine.shared.mal("즐겨찾기에 담았습니다.")
                    }
                    .buttonStyle(KeunDanchu())
                }
                Text("주소 — \(j.juso)").font(.title3)
            }
            .padding()
        }
        .sokHwamyeon(j.ireum)   // 2.75.0 안드로이드와 같게 — 제목
    }

    private var geoMal: String {
        guard let w = WichiEngine.shared.jigeum else { return "" }
        return ", 여기서 " + Annae.geoMal(WichiEngine.geori(w.lat, w.lon, j.lat, j.lon))
    }

    /// 2.142.0 30킬로미터 넘게 멀거나 바다 건너 섬이면 길눈이 짠 가장 알맞은 길
    private var gyehoekGil: Gyehoek? {
        guard let w = WichiEngine.shared.jigeum else { return nil }
        let d = WichiEngine.geori(w.lat, w.lon, j.lat, j.lon)
        guard d > 30_000 || seom != nil else { return nil }
        return GilGyehoek.jjagi(w.lat, w.lon, j).first
    }

    // MARK: 2.93.0 (261017-I47) 섬·지하철 고장·먼 곳·바람
    @State private var baram = ""
    /// 목적지가 섬이고 아직 그 섬 밖에 계시면
    private var seom: SeomJeongbo? {
        guard let s = Seom.chatgi(j), !Seom.anIn(s, WichiEngine.shared.jigeum) else { return nil }
        return s
    }
    /// 지금 자리나 목적지가 지하철이 다니는 고장이면(자리를 모르면 목적지로)
    private var jicheolGojang: Bool {
        if Seom.jicheolItna(j.lat, j.lon) { return true }
        guard let w = WichiEngine.shared.jigeum else { return false }
        return Seom.jicheolItna(w.lat, w.lon)
    }
    /// 25킬로미터 넘게 먼 곳이면 교통편을 함께
    private var meon: Bool {
        guard let w = WichiEngine.shared.jigeum else { return false }
        return WichiEngine.geori(w.lat, w.lon, j.lat, j.lon) > 25_000
    }
    private func baramBoda() {
        Task {
            let m = await Seom.baramMal(j.lat, j.lon)
            await MainActor.run { baram = m ?? "바람을 알아보지 못했습니다."; SoriEngine.shared.mal(baram) }
        }
    }

    // MARK: 2.90.0 (261017-I44, 이사장님 승인 2026-10-17) 기차로 가기·배로 가기 — 부산역을 목적지로 정하고 기차가 없어 차로 가기를 누르셔야 했던 일
    private var gichaDanchu: some View {
        Button("기차로 가기 — 기차에 탔거나 곧 탑니다, 기차 안 안내 시작") {
            jeul.sseum(j)
            AnnaeEngine.shared.talgeotRoGagi(j, .gicha)
            GilGil.shared.cheotHwamyeon()
        }
        .buttonStyle(KeunDanchu())
    }
    private var baeDanchu: some View {
        Button("배로 가기 — 배에 탔거나 곧 탑니다, 배 안 안내 시작") {
            jeul.sseum(j)
            AnnaeEngine.shared.talgeotRoGagi(j, .seonbak)
            GilGil.shared.cheotHwamyeon()
        }
        .buttonStyle(KeunDanchu())
    }
    /// 목적지가 기차역이고 여기서 25킬로미터 넘게 멂(자리를 모르면 기차역이기만 하면)
    private var gichaMok: Bool {
        let yeok = GichaYeok.mokrok.contains { j.ireum.hasPrefix($0.0 + "역") }
            || (j.ireum.contains("역") && GichaYeok.gakkaun(j.lat, j.lon, banGyeong: 500) != nil)
        guard yeok else { return false }
        guard let w = WichiEngine.shared.jigeum else { return true }
        return WichiEngine.geori(w.lat, w.lon, j.lat, j.lon) >= 25_000
    }
    /// 목적지가 항구·여객터미널·선착장
    private var baeMok: Bool {
        let n = j.ireum
        return ["여객터미널", "여객선", "선착장", "항구", "부두", "나루터", "도선장"].contains { n.contains($0) }
            || n.hasSuffix("항") || n.contains("항 ") || n.contains("항여객")
    }
}

/// 즐겨찾기 — 줄에는 이름 하나, 지우기는 보이스오버 동작(위아래로 쓸기)으로
struct JeulgyeoView: View {
    @ObservedObject private var jeul = Jeulgyeo.shared
    @State private var ireum = ""
    @State private var allim = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if jeul.mokrok.isEmpty {
                    Text("아직 담은 곳이 없습니다. 목적지를 찾아 고르신 뒤 즐겨찾기에 담기를 누르시면 여기에 모입니다. 아래 펼치기에서 지금 자리를 담으실 수도 있습니다.")
                        .font(.title3)
                } else {
                    Mokrok5(jeul.mokrok) { h in
                        NavigationLink(value: GilHwamyeon.mokjeok(h.jangso)) {
                            Text("\(h.ireum) — \(h.juso)")
                        }
                        .buttonStyle(KeunDanchu())
                        .accessibilityAction(named: "즐겨찾기에서 지우기") {
                            jeul.jiugi(h)
                            SoriEngine.shared.mal("\(h.ireum), 즐겨찾기에서 지웠습니다.")
                        }
                        .contextMenu {
                            Button("즐겨찾기에서 지우기", role: .destructive) { jeul.jiugi(h) }
                        }
                    }
                }
                DisclosureGroup("지금 자리를 즐겨찾기에 담기 펼치기") {
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("이름 — 예: 집, 사무실", text: $ireum)
                            .textFieldStyle(.roundedBorder)
                            .font(.title3)
                        Button("지금 자리를 이 이름으로 담기") { jigeumDamgi() }
                            .buttonStyle(KeunDanchu())
                        if !allim.isEmpty { Text(allim) }
                    }
                }
                .font(.title3)
            }
            .padding()
        }
        .sokHwamyeon("즐겨찾기")
    }

    private func jigeumDamgi() {
        let nm = ireum.trimmingCharacters(in: .whitespaces)
        guard !nm.isEmpty else { allim = "이름을 먼저 적어 주십시오."; SoriEngine.shared.mal(allim); return }
        guard let w = WichiEngine.shared.jigeum else { allim = "아직 위치를 잡는 중입니다."; SoriEngine.shared.mal(allim); return }
        if w.ochae > 30 {
            allim = "지금은 위성이 흐려 자리가 \(Int(w.ochae))미터쯤 어긋날 수 있습니다. 밖으로 나가 다시 담아 주십시오."
            SoriEngine.shared.mal(allim)
            return
        }
        allim = "주소를 알아보는 중입니다."
        Task {
            let juso = await Chatgi.juso(w.lat, w.lon)
            await MainActor.run {
                guard let juso = juso else {
                    allim = "주소를 받지 못했습니다. 통신을 확인하신 뒤 다시 눌러 주십시오."
                    SoriEngine.shared.mal(allim)
                    return
                }
                if jeul.damgi(Jangso(ireum: nm, juso: juso, lat: w.lat, lon: w.lon)) {
                    allim = "\(nm) — \(juso), 즐겨찾기에 담았습니다."
                    ireum = ""
                } else {
                    allim = "같은 이름이나 같은 자리가 이미 담겨 있습니다."
                }
                SoriEngine.shared.mal(allim)
            }
        }
    }
}


/// 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 여정 계획 칸 — 지금 차례, 남은 차례, 다음 차례로, 그만
struct GyehoekKan: View {
    let g: Gyehoek
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button("여정 계획 — \(g.mokjeok)까지 \(g.gugan.count)차례 가운데 \(GilGyehoek.chasu[min(g.i, 7)]) 차례: \(GilGyehoek.talMal(g.gugan[min(g.i, g.gugan.count - 1)].tal)) \(g.gugan[min(g.i, g.gugan.count - 1)].mok)까지. 누르시면 남은 차례를 말씀드립니다") {
                SoriEngine.shared.mal(GilGyehoek.shared.namEunMal())
            }
            .buttonStyle(KeunDanchu())
            if g.i + 1 < g.gugan.count {
                Button("다음 차례로 넘기기 — \(GilGyehoek.talMal(g.gugan[g.i + 1].tal)) \(g.gugan[g.i + 1].mok)까지") {
                    if let n = GilGyehoek.shared.daeum("danchu") { MalHagi.shared.guganSijak(n, ap: "다음 차례로 넘어갑니다. 지금 계신 곳에서 이 차례가 시작되는 곳까지 가는 길부터 안내합니다. ") }
                }
                .buttonStyle(KeunDanchu())
            }
            Button("여정 계획 그만 — 지금 하던 안내는 그대로") {
                GilGyehoek.shared.geuman("danchu")
                SoriEngine.shared.mal("여정 계획을 그만둡니다.")
            }
            .buttonStyle(KeunDanchu())
        }
    }
}

/// 2.503.0 (261208, 이사장님 승인 「1」) 여정 미리 듣기 단추 — 짠 계획을 움직이지 않고 차례마다 미리 들음
struct MiriDeutgiKan: View {
    @ObservedObject private var mi = YeojeongMiri.shared
    private let malHagi: (String) -> Void = { SoriEngine.shared.mal($0) }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let g = mi.gye {
                Text("여정 미리 듣기 — \(g.mokjeok)까지 \(g.gugan.count)차례 가운데 \(GilGyehoek.chasu[min(mi.i, 7)]) 차례: \(GilGyehoek.talMal(g.gugan[mi.i].tal)) \(g.gugan[mi.i].mok)까지")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Button("다음 차례 듣기") { mi.daeum(malHagi, danchu: true) }.buttonStyle(KeunDanchu())
                Button("이전 차례 듣기") { mi.ijeon(malHagi, danchu: true) }.buttonStyle(KeunDanchu())
                Button("이 차례 다시 듣기") { mi.dasi(malHagi, danchu: true) }.buttonStyle(KeunDanchu())
                Button(GilGyehoek.shared.jigeum == nil ? "이 길로 출발 — 첫 차례 안내 시작" : "미리 듣기 마치고 하던 안내 이어 가기") { mi.chulbal(malHagi) }.buttonStyle(KeunDanchu())
                Button("미리 듣기 그만") { mi.geuman(); SoriEngine.shared.mal("미리 듣기를 마칩니다.") }.buttonStyle(KeunDanchu())
            } else {
                Button("여정 미리 듣기 — 움직이지 않고 차례마다 미리 들어 보기") { mi.sijak(malHagi, danchu: true) }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["여정 미리 듣기"])
            }
        }
    }
}
