// AI점자도서관 앱 — 시작과 탭 (판 0.1.0, 빌드 260930-1)
// 탭 셋: 도서관, 내 서재, 설정·도움말. 탭 바는 모든 속 화면에서도 늘 보인다.
// 0.7.0 (261014-L16) 탭 넷: 도서관 다음에 엔터테인먼트(나스 AI문화관의 공개 갈래, 이사장님 승인 2026-10-14 18시 10분 「2」). 탭 번호는 그대로 두고(엔터테인먼트는 3) 놓는 자리만 둘째
import SwiftUI
import UIKit
import AVFoundation

@main
struct LibApp: App {
    @StateObject private var store = Store.shared
    @StateObject private var reader = Reader.shared
    @StateObject private var offline = Offline.shared
    @StateObject private var hoewon = Hoewon.shared
    @State private var bogangNajung = false   // 0.8.2 보강 화면을 마쳤거나 다음에 하기
    init() { Allimjang.shared.jeonghagi(beonho: "lib", ireum: "AI점자도서관", juli: "https://ailib.ada.or.kr/sihum/pan.json") }   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
    var body: some Scene {
        WindowGroup {
          Group {
            if hoewon.deungrokdoem && hoewon.bogangPilyo && !bogangNajung {   // 0.8.2 이미 등록한 분께 켤 때 한 번 회원 정보 여쭙기
                BogangView { bogangNajung = true }
                    .task { await hoewon.bogangHwakin() }
            } else if hoewon.deungrokdoem {
                RootView()
                    .environmentObject(store)
                    .environmentObject(reader)
                    .environmentObject(offline)
            } else {
                DeungrokView()   // 처음 켤 때 한 번만 나오는 회원 등록 화면
            }
          }
          .allimjang()   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
        }
    }
}

enum Route: Hashable {
    case list(String)
    case jakbon(String, String)
    case find(String)
    case book(Int)
    case reader(Int, String, String)
    case marks(Int)
    case mun(String, String)              // 0.3.0 세 겹의 문
    case seoga(String, String, String)    // 0.3.0 서가
    case pureo(String)                    // 0.6.0 풀어 읽기
    case sokchatgi(Int, String)           // 0.6.0 책 속에서 찾기
    case sajeon(String, String)           // 0.6.0 사전(책 이름, 지금 문단)
    case jungyo                           // 0.6.0 중요 표시 모음
    case nanmal                           // 0.6.0 내 낱말장
    case ent(String, String)              // 0.7.0 엔터테인먼트 폴더(열쇠, 이름)
    case entFind(String)                  // 0.7.0 엔터테인먼트 찾기
    case gesipan                          // 0.8.4 게시판
    case gsMok(String, String, Bool)      // 0.8.4 게시판 목록(판, 이름, 쓸 수 있나)
    case gsBogi(String, String, String)   // 0.8.4 글 보기(판, 이름, 글 번호)
    case bongsa(String)                   // 0.8.9 봉사자 방·손끝편지(도서관 웹 화면 안 길)
    case eumak                            // 0.9.0 음악 듣기(음원 서비스 앱 열기)
}

final class Nav: ObservableObject {
    @Published var lib = NavigationPath()
    @Published var seojae = NavigationPath()
    @Published var ent = NavigationPath()   // 0.7.0
    @Published var tab = 0
    @Published var gen = [0, 0, 0, 0]   // 0.3.1 — 탭을 고를 때마다 그 탭 화면을 새로 그려 맨 위에서 시작
    var cheotJulTab: Int? = 0   // 0.7.1 탭을 고르면 그 탭 첫 화면이 커서를 목록 첫 줄에 놓음(길눈처럼, 이사장님 지시 2026-10-14 23시 4분). 앱을 처음 열 때는 도서관 탭
    func tabGo(_ t: Int, _ same: Bool) {
        if same { if t == 0 { lib = NavigationPath() } else if t == 1 { seojae = NavigationPath() } else if t == 3 { ent = NavigationPath() } }
        let bium = t == 2 || (t == 0 && lib.isEmpty) || (t == 1 && seojae.isEmpty) || (t == 3 && ent.isEmpty)
        cheotJulTab = bium ? t : nil   // 그 탭이 속 화면에 머물러 있으면 그 화면이 제 첫 줄을 잡음
        if t >= 0 && t < 4 { gen[t] += 1 }
        if !bium { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { UIAccessibility.post(notification: .screenChanged, argument: nil) } }
    }
    /// 그 탭 첫 화면이 나타날 때 한 번만 참 — 상세 화면에서 돌아올 때는 커서를 건드리지 않음
    func cheotJulBatgi(_ t: Int) -> Bool { if cheotJulTab == t { cheotJulTab = nil; return true }; return false }
}

struct RootView: View {
    @StateObject private var nav = Nav()
    @ObservedObject private var hw = Hoewon.shared   // 0.8.6 엔터테인먼트는 인증 회원에게만(서버 enter.php 와 같은 기준)
    var body: some View {
        TabView(selection: Binding(get: { nav.tab }, set: { t in let same = (t == nav.tab); nav.tab = t; nav.tabGo(t, same) })) {   // 0.3.0 — 지금 탭을 다시 누르면 그 탭 첫 화면 맨 위로
            NavigationStack(path: $nav.lib) {
                HomeView().routes()
            }
            .id(nav.gen[0])
            .tabItem { Label("도서관", systemImage: "books.vertical") }
            .tag(0)
            if hw.entBoim {   // 0.8.6 (261109-L25) 일반 회원에게는 엔터테인먼트 탭을 감춤(이사장님 승인 2026-11-09 「1」)
                NavigationStack(path: $nav.ent) {   // 0.7.0 엔터테인먼트
                    EntHomeView().routes()
                }
                .id(nav.gen[3])
                .tabItem { Label("엔터테인먼트", systemImage: "film") }
                .tag(3)
            }
            NavigationStack(path: $nav.seojae) {
                SeojaeView().routes()
            }
            .id(nav.gen[1])
            .tabItem { Label("내 서재", systemImage: "bookmark") }
            .tag(1)
            NavigationStack {
                SettingsView()
            }
            .id(nav.gen[2])
            .tabItem { Label("설정·도움말", systemImage: "gearshape") }
            .tag(2)
        }
        .environmentObject(nav)
        .onChange(of: hw.entBoim) { _, boim in if !boim && nav.tab == 3 { nav.tab = 0 } }   // 0.8.6
        .onOpenURL { u in if let g = BongsaJuso.deulgil(u) { nav.tab = 0; nav.lib.append(Route.bongsa(g)) } }   // 0.8.9 받은 손끝편지를 앱으로 열기(adalib://pyeonji?p=…)
        .onAppear { LibOllim.shared.sijak(); LibGirok.shared.sijak(); Dongi.shared.sijak(); SoriJeojang.jeongri() }   // 0.8.9 폰과 컴퓨터 기록 함께 쓰기, 0.9.1 들은 소리 저장 상한
        #if DEBUG
        .onAppear {   // 0.8.6 앱스토어 사진 찍기용(시험 짓기에만 들어감, 도클 261110 — 이사장님 승인 「1」): SAJIN_TAB 탭을 열고, SAJIN_CHAEK 책 정보 화면을 띄움
            let e = ProcessInfo.processInfo.environment
            if let t = e["SAJIN_TAB"], let n = Int(t) { nav.tab = n }
            if let b = e["SAJIN_CHAEK"], let n = Int(b) { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { nav.lib.append(Route.book(n)) } }
        }
        #endif
        .task { await Hoewon.shared.deungHwakin() }   // 0.8.3 켤 때 내 회원 등급   // 0.4.3 새 판 알림(대장클, 이사장님 지시) · 0.6.3 이용 기록(도서관 창 클, 이사장님 승인)
    }
}

extension View {
    func routes() -> some View {
        navigationDestination(for: Route.self) { r in
            switch r {
            case .list(let g): GalListView(g: g).dwiro()
            case .jakbon(let j, let t): JakbonView(j: j, ttl: t).dwiro()
            case .find(let s): FindView(s: s).dwiro()
            case .book(let i): BookView(i: i).dwiro()
            case .reader(let i, let t, let k): ReaderView(i: i, title: t, kind: k).dwiro().onDisappear { Reader.shared.pause() }   // 0.3.1 — 독서기 화면을 떠나면 멈춤
            case .marks(let i): MarksView(i: i).dwiro()
            case .mun(let m, let t): MunView(mun: m, ttl: t).dwiro()
            case .seoga(let m, let k, let t): SeogaView(mun: m, k: k, ttl: t).dwiro()
            case .pureo(let g): PureoView(geul: g).dwiro()
            case .sokchatgi(let i, let t): SokChatgiView(i: i, ttl: t).dwiro()
            case .sajeon(let c, let m): SajeonView(chaek: c, munjang: m).dwiro()
            case .jungyo: JungyoListView().dwiro()
            case .nanmal: NanmalJangView().dwiro()
            case .ent(let j, let t): EntListView(j: j, ttl: t).dwiro()
            case .entFind(let s): EntFindView(s: s).dwiro()
            case .gesipan: GesipanView().dwiro()
            case .gsMok(let b, let t, let w): GsMokView(b: b, ttl: t, sseugi: w).dwiro()
            case .gsBogi(let b, let t, let id): GsBogiView(b: b, ttl: t, gid: id).dwiro()
            case .bongsa(let g): BongsaView(gil: g).dwiro()
            case .eumak: EumakView().dwiro()
            }
        }
    }
    /// 뒤로 단추는 탭 바가 있으므로 위에만 둔다. 두 손가락 문지르기(보이스오버)로도 뒤로 간다.
    func dwiro() -> some View { modifier(Dwiro()) }
}

struct Dwiro: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("뒤로") { dismiss() }
                }
            }
            .accessibilityAction(.escape) { dismiss() }
    }
}
