// 자봉 앱 화면 — 처음 등록, 탭 넷(봉사, 나눔, 내 기록, 알림·설정)
// 길눈 화면 원칙 그대로: 탭 바는 모든 속 화면에 늘, 뒤로 단추는 위에 하나, 목록은 다섯 개씩, 결과가 나오면 커서를 첫 줄로
import SwiftUI

struct JabongRoot: View {
    @ObservedObject private var nae = JabongNae.shared
    var body: some View {
        Group {
            // 2.22.0 (이사장님 승인 2026-10-14) 교육을 안 마쳤다고 막지 않음 — 교육은 내 기록 탭 교육 마당에서 하고 싶을 때
            if nae.deungrokham && !nae.hwanyeong {
                JabongTab()
            } else if nae.deungrokham {
                NavigationStack { HwanyeongView() }   // 2.6.0 등록을 막 마친 분께 환영 화면부터
            } else {
                NavigationStack { DeungrokView() }
            }
        }
        // 2.38.0 (261126, 이사장님 지시 「자봉 음성 안내도 길눈에서와 같이 화면을 터치하면 멈출 수 있도록 반드시」)
        //   보이스오버를 쓰시면 커서가 옮겨 갈 때 멈추고(SoriEngine), 보이스오버 없이 누르셔도 여기서 멈춤
        .simultaneousGesture(TapGesture().onEnded {
            if !UIAccessibility.isVoiceOverRunning { SoriEngine.shared.manjimMeomchum() }
        })
    }
}

// MARK: 탭 넷

struct JabongTab: View {
    @ObservedObject private var t = JabongTonghwa.shared
    @AppStorage("jb.heorakChang") private var heorakHam = false   // 2.508.0 (261218-I55, 이사장님 지시 12-18 14시 41분·승인 14시 44분) 처음 한 번 허락 창
    @ObservedObject private var tg = JbTabGil.shared   // 2.7.0 그려 주세요에서 그리기 탭으로 보낼 수 있게
    var body: some View {
        // 2.33.0 (261025-I27, 이사장님 지적 2026-10-25) 탭 바에서 고르시면 그 탭 첫 줄로 — 길눈과 같은 길(TabGil.goreum)을 씀.
        //   iOS 27에서는 탭을 바꿔도 화면이 새로 열리지 않아(onAppear 가 불리지 않아) 커서가 따라가지 않았음
        Group {
        if !heorakHam && JeomGeurigi.shared.sangtae == .swim {
            NavigationStack { JbHamkkeView(cheoeum: true) { heorakHam = true } }
        } else {
        TabView(selection: Binding(get: { tg.tab }, set: { v in tg.tab = v; TabGil.shared.goreum(v) })) {
            NavigationStack { BongsaTab() }
                .environment(\.tabBeon, 0)
                .tabItem { Label("그리기", systemImage: "figure.walk") }.tag(0)
            JbNanumTab()   // 2.7.0 나눔 탭은 제 길(NavigationStack)을 가짐
                .environment(\.tabBeon, 1)
                .tabItem { Label("나눔", systemImage: "bubble.left.and.bubble.right") }.tag(1)
            NavigationStack { NaeGirokTab() }
                .environment(\.tabBeon, 2)
                .tabItem { Label("내 기록", systemImage: "list.bullet.rectangle") }.tag(2)
            NavigationStack { AllimTab() }
                .environment(\.tabBeon, 3)
                .tabItem { Label("알림·설정", systemImage: "gearshape") }.tag(3)
        }
        }
        }
        .tint(Saek.nam)
        .danyeoMureum()   // 2.507.0 설정에 다녀오기
        .fullScreenCover(isPresented: $t.boim) { TonghwaView() }   // 2.1.0 영상통화 통화 화면
        .task { JbMadang.shared.cheotGilSalpigi(); await JbMadang.shared.mokrokBatgi(); await JabongNae.shared.gyoyukBonaegi(); await JbBowan.shared.bulleo(gangje: true) }   // 2.13.0 켤 때 보완 부탁도 살핌   // 2.10.0 못 보낸 교육 기록을 다시
    }
}

/// 탭 첫 화면의 공통 틀 — 첫 줄로 커서
struct TabCheot<Naeyong: View>: View {
    let jemok: String
    @ViewBuilder let naeyong: () -> Naeyong
    @AccessibilityFocusState private var cheot: Bool
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(jemok).font(.title2.bold()).accessibilityAddTraits(.isHeader).accessibilityFocused($cheot)
                naeyong()
            }
            .padding()
        }
        .navigationTitle(jemok)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheot = true } }
        .tabChojeom { cheot = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { cheot = true } }   // 2.33.0 탭을 고르면 첫 줄로
    }
}

struct BongsaTab: View {
    @ObservedObject private var g = JabongDaegi.shared
    @ObservedObject private var nae = JabongNae.shared
    @ObservedObject private var s = Seoljeong.shared
    @ObservedObject private var gr = JeomGeurigi.shared   // 2.2.0
    @ObservedObject private var bw = JbBowan.shared        // 2.13.0 보완 부탁
    @ObservedObject private var md = JbMadang.shared       // 2.22.0 첫 길을 올리신 뒤 2편 권하기
    var body: some View {
        TabCheot(jemok: "그리기") {
            HyeophoeMeori(ireum: "길눈 자봉 — 점지도 그리기")   // 2.11.0 협회 로고(이사장님 지시)
            if !md.cheotGil && gr.geurinGil.isEmpty && gr.sangtae == .swim {   // 2.22.0 처음 오신 분께 한 줄
                Text("처음이시면 내 보폭 재기를 한 번 하시고, 점지도 그리기를 누르세요. 세 가지만 알려 드립니다.").font(.title3.bold()).foregroundColor(Saek.nam).fixedSize(horizontal: false, vertical: true)
            }
            OllimJul()   // 2.12.0 새 판이 있을 때만 — 두드리면 테스트플라이트에서 업데이트
            NavigationLink { JbHamkkeView() } label: {
                Text(g.geobu ? "보아드림 받기 — 받지 않기로 하심" : (g.kyeojim ? (g.seobeoSwim ? "보아드림 받기 — 지금은 협회 서버가 쉬어 울리지 않습니다" : "보아드림 받기 — 받고 있음") : "보아드림 받기 — 길손님이 도움을 청하면 전화처럼 울립니다"))
            }.buttonStyle(KeunDanchu())
            // 2.2.0 점지도 그리기(속까지 앱)
            NavigationLink { GeurigiView() } label: {
                Text(gr.sangtae == .georeum ? "점지도 그리기 — 그리는 중" : gr.sangtae == .meomchum ? "점지도 그리기 — 잠깐 멈춤, 이어 그리기"
                     : (gr.butak == nil ? gr.bowan.map { "점지도 그리기 — 보완 길 \($0.from)에서 \($0.to)까지" } : nil) ?? "점지도 그리기")   // 2.21.0 보완하기
            }.buttonStyle(KeunDanchu())
            Button("지금 상태 듣기") { jigeumSangtae() }.buttonStyle(KeunDanchu())
            // 2.40.0 (261126 이사장님 지시 「두 앱 모두 항상 음향신호기를 울리는 것을 기본으로」) — 둘레 음향신호기는 저절로 울리고, 손으로도
            Button("음향신호기 울리기 — 신호 안내") { SinhogiEngine.shared.ulligi(2) }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["음향신호기 울리기"])
            Button("음향신호기 울리기 — 위치 안내") { SinhogiEngine.shared.ulligi(1) }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["음향신호기 울리기"])
            NavigationLink { JabongBopokView() } label: {
                // 261019 이사장님 승인 「1」 — 보폭을 실제로 잰 때만 「다시 재기」(안드로이드와 같게)
                Text(s.bopok > 0.2 && s.bopokJaem ? "내 보폭 다시 재기 — 지금 \(Int((s.bopok * 100).rounded()))센티미터" : "내 보폭 재기 — 점지도를 그리기 전에 한 번")
            }.buttonStyle(KeunDanchu())
            NavigationLink { JbMannamView() } label: { Text("만남점 확인하기 — 두 점지도가 만나는 자리를 걸어서 확인").accessibilityInputLabels(["만남점 확인하기"]) }.buttonStyle(KeunDanchu())   // 2.509.0
            if !bw.namun.isEmpty {   // 2.13.0 보완 부탁이 있으면 한 줄 — 두드리면 알림·설정 탭으로
                Button("보완 부탁 \(bw.namun.count)건 — \(JbBowan.butak)") { JbTabGil.shared.tab = 3 }.buttonStyle(KeunDanchu())
            }
            if md.cheotGil && !md.bon.contains(2) {   // 2.22.0 첫 길을 올리신 뒤 — 더 잘하고 싶으실 때
                NavigationLink { JbDonghwaView(beonho: 2) } label: { Text("더 잘 그리고 싶으시면 — 2편 점지도 그리기 동영상 보기").accessibilityInputLabels(["더 잘 그리고 싶으시면"]) }.buttonStyle(KeunDanchu())
            }
        }
    }

    private func jigeumSangtae() {
        var m = "자봉 번호 \(nae.beonho), \(nae.ireum)님."
        m += g.kyeojim ? (g.seobeoSwim ? " 보아드림 서비스는 지금 협회 서버가 쉬어 울리지 않습니다." : " 보아드림 서비스를 받고 있습니다.") : " 보아드림 서비스는 받지 않는 중입니다."
        if gr.sangtae != .swim { m += " " + gr.sangtaeMal() }   // 2.2.0
        // 261019 이사장님 승인 「1」 — 보폭을 실제로 잰 때만 보폭 수를 알림
        m += s.bopok > 0.2 && s.bopokJaem ? " 보폭은 \(Int((s.bopok * 100).rounded()))센티미터입니다." : " 아직 보폭을 재지 않으셨습니다. 점지도를 그리기 전에 한 번 재 주십시오."
        if let w = WichiEngine.shared.jigeum {
            m += w.ochae <= 15 ? " 위성이 잘 잡혀 있습니다." : " 위성이 아직 흐립니다. 하늘이 트인 곳에서 잠시 기다려 주십시오."
        } else {
            m += " 아직 위치를 받지 못했습니다."
        }
        // 261019 이사장님 승인 「1」 — 안내 말소리를 끄셨으면 낭독기로 알림
        if s.malKyeojim { SoriEngine.shared.mal(m) } else { UIAccessibility.post(notification: .announcement, argument: m) }
    }
}

// MARK: 나눔 탭 (2.7.0, 261006-I2, 이사장님 승인) — 그려 주세요, 걸음 나눔, 나눔 마당. 길눈과 같은 나스 창고를 씀
struct JbNanumTab: View {
    @ObservedObject private var gil = NanumGil.shared
    var body: some View {
        NavigationStack(path: $gil.path) {
            JbNanumCheot()
                .navigationDestination(for: NanumHwamyeon.self) { h in
                    switch h {
                    case .mulnanum: MulnanumView()
                    case .mulMok(let j): MulMokView(jong: j)
                    case .mulSseugi: MulSseugiView()
                    case .georeum: GeoreumNanumView()
                    case .nanumGeul: JbGeoreumNanumView()   // 2.8.0 글마다 응원 박수
                    case .nanumSangse(let id): NanumSangseView(id: id)
                    case .hamkke: HamkkeView()
                    case .butak: JbGeuryeojuseyoView()
                    case .butakSseugi: ButakSseugiView()
                    case .butakMok: JbGeuryeojuseyoView()
                    case .butakSangse(let id): JbButakSangseView(id: id)
                    }
                }
        }
    }
}

struct JbNanumCheot: View {
    @AccessibilityFocusState private var chojeom: Bool
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                NavigationLink(value: NanumHwamyeon.butakMok) { Text("그려 주세요 — 길손님이 부탁한 길") }
                    .buttonStyle(KeunDanchu())
                    .accessibilityFocused($chojeom)
                NavigationLink(value: NanumHwamyeon.nanumGeul) { Text("걸음 나눔 — 봉사 이야기와 응원 박수") }.buttonStyle(KeunDanchu())
                NavigationLink { JbGirokpanView() } label: { Text("함께한 기록판 — 이번 주 우리가 그린 길").accessibilityInputLabels(["함께한 기록판"]) }.buttonStyle(KeunDanchu())   // 2.8.0
                DisclosureGroup("더 보기 펼치기") {
                    VStack(alignment: .leading, spacing: 12) {
                        NavigationLink(value: NanumHwamyeon.mulnanum) { Text("나눔 마당 — 쓰지 않는 물건 주고받기") }.buttonStyle(KeunDanchu())
                        NavigationLink(value: NanumHwamyeon.hamkke) { Text("함께하기 — 자원봉사 요령과 제도") }.buttonStyle(KeunDanchu())
                    }
                }
                .font(.title3)
            }
            .padding()
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { chojeom = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { chojeom = true } }
        .tabChojeom { chojeom = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { chojeom = true } }   // 2.33.0 탭을 고르면 첫 줄로
    }
}

/// 그려 주세요 — 길손님이 부탁한 길. 아직 안 그려진 부탁이 먼저, 다섯 개씩
struct JbGeuryeojuseyoView: View {
    @State private var mok: [Butak]?
    @State private var mot = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let l = mok, !l.isEmpty {
                    Mokrok5(l) { b in
                        NavigationLink(value: NanumHwamyeon.butakSangse(b.id)) { Text(b.julMal) }   // 261019 이사장님 승인 「1」 — 「그려짐」 앞말을 뺌(줄 끝에 다 그려졌다는 말이 이미 있음)
                            .buttonStyle(KeunDanchu())
                    }
                } else if mok != nil {
                    Text("지금은 부탁된 길이 없습니다. 길손님이 부탁하시면 이곳에 바로 나타납니다.").font(.title2)
                } else if mot {
                    Button("불러오지 못했습니다 — 다시 불러오기") { bulreogi() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["불러오지 못했습니다"])
                } else {
                    Text("부탁된 길을 불러오고 있습니다.").font(.title2)
                }
            }
            .padding()
        }
        .sokHwamyeon("그려 주세요")
        .onAppear { bulreogi() }
    }

    private func bulreogi() {
        mot = false
        Task {
            let r = await GilButak.mok()
            await MainActor.run {
                if let r = r {
                    for b in r { NanumGil.shared.butak[b.id] = b }
                    mok = r.filter { !$0.doen } + r.filter { $0.doen }
                } else {
                    mot = true
                    SoriEngine.shared.mal("불러오지 못했습니다.")
                }
            }
        }
    }
}

/// 그려 주세요 한 건 — 이 길 그리러 가기, 응원 한마디, 다 그렸습니다(박수)
struct JbButakSangseView: View {
    let id: String
    @ObservedObject private var nae = JabongNae.shared
    @Environment(\.dismiss) private var dismiss
    @State private var datMal = ""
    @AccessibilityFocusState private var chojeom: Bool
    @State private var mitBatneun = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let b = NanumGil.shared.butak[id] {
                    Text(b.jaseMal).font(.title2).fixedSize(horizontal: false, vertical: true).accessibilityFocused($chojeom)
                    // 2.20.0 AI 밑그림 듣기 — 출발지 이름으로 자리를 찾고, 못 찾으면 지금 자리에서
                    if b.mlat != 0 || b.mlon != 0 {
                        Button(mitBatneun ? "AI 밑그림 받는 중입니다" : "AI 밑그림 듣기 — 실제 길과 다를 수 있습니다") { mitDeutgi(b) }
                            .buttonStyle(KeunDanchu()).disabled(mitBatneun)
                    }
                    if !b.doen {
                        Button("이 길 그리러 가기 — 그리기 탭으로") {
                            JeomGeurigi.shared.butakJeonghagi(b.id, sin: b.sin, min: b.min, mlat: b.mlat, mlon: b.mlon)   // 2.14.0 다음 걷기에 이름이 들어감
                            SoriEngine.shared.mal("고맙습니다. 그리기 탭의 점지도 그리기에서 \(b.sinMal)부터 \(b.min)까지 걸어 주십시오. 걷기 시작을 누르시면 출발지와 도착지 이름이 부탁대로 들어갑니다. 다 그려 올리시면 협회 점검을 통과할 때 저절로 다 그렸습니다로 알려 드립니다.")
                            JbTabGil.shared.tab = 0
                        }
                        .buttonStyle(KeunDanchu())
                    }
                    ForEach(b.daetgeul, id: \.id) { d in
                        Text("한마디 : \(d.mal)" + (d.nugu.isEmpty ? "" : " — \(d.nugu)")).font(.title3).fixedSize(horizontal: false, vertical: true)
                    }
                    DisclosureGroup("응원 한마디 남기기 펼치기") {
                        VStack(alignment: .leading, spacing: 10) {
                            TextField("한마디", text: $datMal)
                                .font(.title2).padding(12)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Saek.nam, lineWidth: 2))
                            Button("한마디 올리기") {
                                let m = datMal.trimmingCharacters(in: .whitespaces)
                                guard !m.isEmpty else { SoriEngine.shared.mal("한마디를 적어 주십시오."); return }
                                hagi("daet", [("mal", m), ("nugu", "자봉 \(nae.beonho)")], "한마디를 남겼습니다.", baksu: false)
                            }
                            .buttonStyle(KeunDanchu())
                        }
                    }
                    .font(.title3)
                    if !b.doen {   // 2.14.0 손으로 표시하지 않음 — 점검을 통과한 길만 길손님께 가도록(이사장님 원칙)
                        Text("다 그려 올리시면 협회 점검을 통과할 때 저절로 다 그렸습니다로 알려 드립니다.").font(.body).fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text("부탁을 찾지 못했습니다.").font(.title2)
                }
            }
            .padding()
        }
        .sokHwamyeon("그려 주세요")
        .onAppear { chojeom = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { chojeom = true } }
    }

    /// 2.20.0 AI 밑그림 듣기
    private func mitDeutgi(_ b: Butak) {
        mitBatneun = true
        SoriEngine.shared.mal("AI 밑그림을 받습니다. 잠시만 기다려 주십시오.")
        Task {
            var s: (Double, Double)? = nil
            if !Butak.wiseongJari(b.sin), let j = await Chatgi.jangso(b.sin), let f = j.first { s = (f.lat, f.lon) }   // 2.21.0 위성 위치로 남긴 출발지는 찾지 않음
            if s == nil, let w = WichiEngine.shared.jigeum { s = (w.lat, w.lon) }
            var m: GrMit? = nil
            if let s = s { m = await JbMitgeurim.batgi(s.0, s.1, b.mlat, b.mlon) }
            await MainActor.run {
                mitBatneun = false
                Girok.shared.namgi("jb_mit_deutgi", ["ok": m != nil])
                SoriEngine.shared.mal(m.map { JbMitgeurim.mal($0) } ?? "AI 밑그림을 받지 못했습니다. 출발지를 찾지 못했거나 통신이 어렵습니다.")
            }
        }
    }

    private func hagi(_ a: String, _ deo: [(String, String)], _ mal: String, baksu: Bool) {
        Task {
            let ok = await GilButak.hagi(a, id, deo)
            await MainActor.run {
                if ok && baksu { Baksu.chigi(keuge: true) }
                SoriEngine.shared.mal(ok ? mal : "하지 못했습니다. 통신을 확인해 주십시오.")
                if ok { dismiss() }
            }
        }
    }
}

struct NaeGirokTab: View {
    @ObservedObject private var nae = JabongNae.shared
    @State private var id1365Yeolim = false     // 2.21.0 1365 아이디 넣기·고치기 칸
    @State private var id1365Ip = ""
    @State private var jamIp = ""
    @State private var neonneun = false
    @AccessibilityFocusState private var kanChojeom: Bool
    var body: some View {
        TabCheot(jemok: "내 기록") {
            Text("자봉 번호 \(nae.beonho)").font(.title3)
            Text("이름 \(nae.ireum)").font(.body)
            if !nae.jiyeok.isEmpty { Text("활동 지역 \(nae.jiyeok)").font(.body) }
            Text(nae.id1365.isEmpty ? "1365 아이디는 아직 넣지 않으셨습니다." : "1365 아이디 \(nae.id1365)").font(.body)
            // 2.21.0 1365 아이디를 내 기록 탭에서 넣거나 고침(직원 시험 뒤 이사장님 지시 2026-10-14) — 안내와 단추를 한 자리에
            if !id1365Yeolim {
                Button(nae.id1365.isEmpty ? "1365 아이디 넣기" : "1365 아이디 고치기") {
                    id1365Ip = nae.id1365; jamIp = ""; id1365Yeolim = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { kanChojeom = true }
                }.buttonStyle(KeunDanchu())
            } else {
                TextField("1365 아이디 — 비우고 넣으면 지웁니다", text: $id1365Ip)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .font(.title2).padding(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Saek.nam, lineWidth: 2))
                    .accessibilityFocused($kanChojeom)
                if !nae.jamIssum {
                    SecureField("등록 때 정하신 네 자리 숫자", text: $jamIp)
                        .keyboardType(.numberPad).font(.title2).padding(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Saek.nam, lineWidth: 2))
                }
                Button(neonneun ? "넣는 중입니다" : "1365 아이디 넣기 — 협회 등록에도") {
                    guard !neonneun else { return }
                    neonneun = true
                    Task {
                        let e = await nae.id1365Gochigi(id1365Ip, jam: jamIp)
                        await MainActor.run {
                            neonneun = false
                            if let e = e { SoriEngine.shared.mal(e); return }
                            id1365Yeolim = false
                            SoriEngine.shared.mal(nae.id1365.isEmpty ? "1365 아이디를 지웠습니다." : "1365 아이디를 넣었습니다. 지난 봉사 기록도 이 아이디에 이어 붙습니다.")
                        }
                    }
                }.buttonStyle(KeunDanchu())
                Button("그만두기") { id1365Yeolim = false; SoriEngine.shared.mal("그만두었습니다.") }.buttonStyle(KeunDanchu())
            }
            Text("그려 주신 길 \(nae.geurinSu)개").font(.body)
            GyoyukMadangKan()   // 2.22.0 교육 마당 — 동영상 넷, 약속, 실력 다지기, 배지
        }
    }
}

struct AllimTab: View {
    @ObservedObject private var s = Seoljeong.shared
    @ObservedObject private var nae = JabongNae.shared
    @State private var ijeugiMureum = false
    @State private var taltoeMureum = false   // 2.28.0 회원 탈퇴
    @State private var taltoeJam = ""
    @State private var kkeutMureum = false   // 2.32.0 프로그램 끝내기
    @ObservedObject private var daegi = JabongDaegi.shared
    var body: some View {
        TabCheot(jemok: "알림·설정") {
            BowanKan()   // 2.13.0 보완 부탁 — 있을 때만 맨 위에
            Toggle(isOn: $s.malKyeojim) { Text("말소리").font(.title3.weight(.semibold)) }
                .padding(.horizontal, 4).frame(minHeight: 60)
            Button("빠르기 — 지금 \(["아주 느리게", "느리게", "보통", "빠르게", "아주 빠르게"][max(0, min(4, s.bbareugiDan))])") {
                s.bbareugiDan = (s.bbareugiDan + 1) % 5
                SoriEngine.shared.mal("이 빠르기로 말씀드립니다.")
            }.buttonStyle(KeunDanchu())
            Button("새로고침 — 등록 정보를 나스에서 다시 받기") {
                Task {
                    let ok = await nae.dasiBatgi()   // 261019 이사장님 승인 「1」 — 못 받았으면 그대로 알림(안드로이드와 같은 말)
                    await MainActor.run { SoriEngine.shared.mal(ok ? "새로 받았습니다. 그려 주신 길은 \(nae.geurinSu)개입니다." : "새로 받지 못했습니다. 통신을 확인하시고 다시 눌러 주십시오.") }
                }
            }.buttonStyle(KeunDanchu())
            OllimSeoljeongDanchu()   // 2.12.0 업데이트 — 새로고침 바로 아래 한 곳
            NavigationLink { JabongDoumalView() } label: { Text("도움말") }.buttonStyle(KeunDanchu())
            // 2.32.0 (261025-I26, 이사장님 승인 2026-10-25 「그래」) 프로그램 끝내기 — 영상통화 받기를 켜 두셨으면 계속 켜 둘지 한 번 여쭘
            Button("프로그램 끝내기") { kkeutMureum = true }.buttonStyle(KeunDanchu())
            DisclosureGroup("더 보기 펼치기") {
                VStack(alignment: .leading, spacing: 12) {
                    NavigationLink { JabongPanView() } label: { Text("판 기록 — 자봉 앱 \(JabongPan.pan)") }.buttonStyle(KeunDanchu())
                    Button("이 폰에서 등록 지우기 — 나스 기록은 그대로") { ijeugiMureum = true }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["이 폰에서 등록 지우기"])
                    if nae.deungrokham {
                        // 2.28.0 회원 탈퇴 — 협회 등록에서 이름·연락처까지 지움(이사장님 승인 2026-10-20 「그래」)
                        Button("회원 탈퇴 — 협회 등록에서 내 이름과 연락처 지우기") { taltoeMureum = true }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["회원 탈퇴"])
                        if !nae.jamIssum {
                            TextField("등록 때 정하신 네 자리 숫자", text: $taltoeJam)
                                .keyboardType(.numberPad).font(.title3).textFieldStyle(.roundedBorder)
                                .accessibilityLabel("회원 탈퇴에 쓸 네 자리 숫자")
                        }
                    }
                }
            }.font(.title3)
        }
        .confirmationDialog("회원 탈퇴를 할까요? 협회 등록에서 이름, 연락처, 1365 아이디, 네 자리 숫자가 지워지고 이 폰의 등록도 지워집니다. 그려 주신 길은 시각장애인을 위해 이름 없이 그대로 남습니다. 되돌릴 수 없으며, 다시 쓰시려면 새로 등록하셔야 합니다.", isPresented: $taltoeMureum, titleVisibility: .visible) {
            Button("탈퇴하기", role: .destructive) {
                Task {
                    let kkadak = await nae.taltoe(jam: taltoeJam)
                    // 2.516.19 (할일장 대클 205번) 탈퇴하신 분 폰이 계속 울리지 않게 보아드림 받기도 끔
                    if kkadak == nil { _ = await daegi.jeojang(gajok: false, haebong: false, haeseolsa: false, byeol: "", surye: "", tel: "", yoil: [], si: 0, kkeut: 0) }
                    await MainActor.run {
                        taltoeJam = ""
                        SoriEngine.shared.mal(kkadak ?? "회원 탈퇴를 마쳤습니다. 그동안 함께해 주셔서 고맙습니다.")
                    }
                }
            }
            Button("그만두기", role: .cancel) {}
        }
        .confirmationDialog(daegi.kyeojim ? "자봉을 끝냅니다. 보아드림 받기는 계속 켜 둘까요? 켜 두시면 앱을 끝내도 길손님이 부르실 때 폰이 울립니다." : "자봉을 끝낼까요? 그리던 길은 저장됩니다.", isPresented: $kkeutMureum, titleVisibility: .visible) {
            if daegi.kyeojim {
                Button("네, 받기는 켜 두고 끝내기") { JabongBonche.shared.kkeutnaegi(badgiYuji: true) }
                Button("아니요, 받기까지 끄고 끝내기") { JabongBonche.shared.kkeutnaegi(badgiYuji: false) }
            } else {
                Button("끝내기") { JabongBonche.shared.kkeutnaegi(badgiYuji: false) }
            }
            Button("그만두기", role: .cancel) {}
        }
        .confirmationDialog("이 폰에서 등록을 지울까요? 자봉 번호와 네 자리 숫자로 언제든 다시 이어 쓰실 수 있습니다.", isPresented: $ijeugiMureum, titleVisibility: .visible) {
            Button("지우기", role: .destructive) { nae.ijeugi() }
            Button("그만두기", role: .cancel) {}
        }
    }
}

struct JabongPanView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("자봉 앱 \(JabongPan.pan) (빌드 \(JabongPan.bild), 앱 짓기 번호 \(JabongPan.appBild))").font(.title3)
                ForEach(JabongPan.girok) { g in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(g.pan)판, \(g.nal)").font(.title3.bold())
                        ForEach(g.naeyong, id: \.self) { Text($0).font(.body) }
                    }
                }
            }.padding()
        }
        .sokHwamyeon("판 기록")
    }
}

struct JabongDoumalView: View {
    static let hangmok: [(String, String)] = [
        ("통합 점지도 — 같은 길을 여러 번 그리면", "같은 길을 여러 분이 그려 주시면 협회 서버가 모두 종합해 가장 정확한 점지도 하나로 만듭니다. 이것을 통합 점지도라고 합니다. 두 번 그린 길은 더 정확한 하나를 보여 드리고, 세 번부터 종합합니다. 그려 주신 원본은 지우지 않고 보관하며, 그려 주신 분의 이름은 통합 점지도에 모두 적습니다. 같은 분이 다시 그리셔도 됩니다. 잘못해서 다시 하시는 것은 횟수 제한이 없고, 가장 새로 그리신 세 번을 셈에 넣습니다. 열 번 넘게 그려진 길에서 그리기를 여시면, 아직 점지도가 없는 다른 길을 부탁드린다고 알려 드립니다. 길이 바뀌었으면 그대로 그리셔도 됩니다."),
        ("만남점 확인하기", "그리기 탭의 만남점 확인하기를 누르시면 두 점지도가 만나 갈라지는 자리 가운데 아직 확인하지 않은 곳이 가까운 차례로 나옵니다. 하나를 고르시면 어디에 서서 시작해 몇 걸음쯤 뒤 몇 시 방향으로 갈라지는지 알려 드립니다. 표시 자리에 서서 확인 시작을 누르고 걷다가, 길이 갈라지는 바로 그 자리에서 여기서 갈라짐을 누르거나 갈라짐이라고 말씀하십시오. 갈라진 길로 걸어 다음 표시에 닿으면 표시에 닿았습니다를 누르고, 찻길을 건넜는지 답하시면 협회로 보냅니다. 자리는 걸음과 몸이 돈 각도로만 정하고 위성은 쓰지 않으니, 보폭을 먼저 재 두셔야 합니다. 같은 자리를 거듭 확인하셔도 됩니다. 횟수에 제한이 없고, 가장 새로 걸으신 세 번을 함께 셈해 더 정확하게 합니다. 서로 다른 두 분의 걸음이 맞으면 확인된 만남점이 됩니다. 찻길을 건너는 자리는 건널목 표시가 있는 점지도가 있어야 인정합니다."),
        // 2.38.0 (261126, 이사장님 지시 「철저히 지켜서」) 맨 위에
        ("음향신호기 울리기 — 늘 켜져 있습니다", "자봉도 길눈처럼 둘레의 음향신호기를 늘 살피고, 가까이 오면 저절로 울립니다. 처음부터 켜져 있습니다. 건널목 앞에서 바로 울리시려면 첫 화면이나 점지도 그리기 화면의 음향신호기 울리기 — 신호 안내를 누르십시오. 신호기가 있는 곳을 소리로 찾으시려면 첫 화면의 음향신호기 울리기 — 위치 안내를 누르십시오. 블루투스가 꺼져 있거나 허락이 없으면 그렇다고 말씀드립니다."),
        ("안내 말 멈추기", "자봉이 말하는 중에 화면을 만지시면 하던 말이 곧바로 멈춥니다. 화면낭독기를 쓰시면 손가락으로 다른 줄을 만지실 때 멈추고, 화면낭독기 없이 쓰시면 화면 아무 곳이나 누르실 때 멈춥니다. 위험을 알리는 경고는 멈추지 않습니다. 협회 점검에서 고칠 곳이 나와도 앱이 처음부터 끝까지 줄줄이 읽지 않고, 가짓수와 앞의 몇 가지만 말씀드립니다. 나머지는 그린 길 목록에서 하나씩 보실 수 있습니다."),
        ("그리던 길 이어 그리기", "그리는 중에 전화가 오거나 앱이 꺼져도 그리던 길은 폰에 남아 있습니다. 앱을 다시 여시면 「그리던 길이 남아 있습니다」라고 말로 알려 드립니다. 그리기 화면에서 다시 걷기를 누르시면 이어 그리고, 다 걸었습니다를 누르시면 여기까지로 마칩니다."),
        ("동영상 강의 — 자봉 사용법 21편", "도움말 맨 위의 동영상 강의를 누르시면 자봉 아이폰 사용법 21편의 차례가 다섯 편씩 나오고, 편 이름을 누르시면 앱 안에서 바로 틀어 드립니다. 로그인이나 가입은 필요 없습니다. 틀면 뒤로, 재생과 멈춤, 10초 뒤로, 10초 앞으로, 다음 편 단추가 있고, 한 편을 다 보시면 다음 편 이름을 알려 드립니다. 도움말 한 항목을 펼치시면 내용 아래에 그 기능의 동영상 강의 보기 단추가 있는 것도 있습니다. 교육 마당의 짧은 동영상 네 편과 달리 기능마다 자세히 다룹니다. 같은 강의는 협회 홈페이지 온라인강좌에서도 누구나 보실 수 있습니다. 어느 편을 몇 번 틀었는지는 이름 없이 협회로 보내 강의를 고치는 데 씁니다."),   // 2.26.0 (261018-I20, 이사장님 승인 2026-10-18 「3」)
        ("알림장 — 새 판 인사와 바뀐 것", "길눈 점지도를 껐다가 켜시면 새 판 소식이 있을 때 첫 화면이 알림장으로 열립니다. 알림장은 제목, 인사, 바뀐 것을 한 줄에 하나씩 차례로 읽어 드립니다. 새 판이 나왔는데 아직 업데이트하지 않으셨으면 제목이 「길눈 점지도 새 판 ○○이 나왔습니다」이고, 아래에 업데이트 단추와 「나중에 — 앱으로 들어가기」 단추가 있습니다. 업데이트를 누르면 테스트플라이트(정식 출시 뒤에는 앱스토어)가 열리니 길눈 점지도 옆의 업데이트를 두 번 두드리십시오. 나중에를 누르시면 다음에 켜실 때 다시 알려 드립니다. 업데이트하고 처음 켜시면 「이번 판에서 바뀐 것」을 한 번 보여 드리고, 시작하기를 누르시면 앱으로 들어갑니다. 앱을 쓰고 계실 때 새 판이 나오면 화면 맨 윗줄에 노란 알림 띠가 뜹니다. 두드리면 알림장이 열리고, 닫기로 띠를 치웁니다. 앱이 닫혀 있어도 아이폰이 틈틈이 살펴 새 판이면 폰 알림으로 알려 드립니다. 알림장을 처음 닫으실 때 폰 알림 허락을 여쭈니 허용을 눌러 주십시오. 알림·설정 탭 업데이트 단추 아래의 「알림장 다시 보기」를 누르시면 언제든 다시 들으실 수 있습니다."),   // 261216-AJ1 새방클
        ("회원 탈퇴", "알림·설정 탭의 더 보기 펼치기 안에 회원 탈퇴 단추가 있습니다. 누르시면 한 번 더 여쭙고, 탈퇴하기를 누르시면 협회 등록 창고에서 이름, 연락처, 1365 아이디, 네 자리 숫자를 지우고 이 폰의 등록도 지웁니다. 그려 주신 길은 시각장애인을 위해 이름 없이 그대로 남습니다. 되돌릴 수 없으며, 다시 쓰시려면 새로 등록하셔야 합니다. 폰에 네 자리 숫자가 없으면 단추 아래 칸에 등록 때 정하신 네 자리 숫자를 먼저 적어 주십시오. 이 폰에서만 등록을 지우고 나중에 이어 쓰시려면 이 폰에서 등록 지우기를 누르십시오."),   // 2.28.0 (261020-I22, 이사장님 승인 2026-10-20 「그래」)
        ("처음 등록", "자봉 앱을 처음 여시면 한 번만 등록합니다. 이름, 연락처, 네 자리 숫자만 적고 등록 마치기를 누르시면 1분이면 끝납니다. 1365 아이디는 나중에 내 기록 탭에서 넣으시면 됩니다. 칸이 비었거나 맞지 않으면 무엇이 모자란지 말로 알려 드립니다. 등록을 마치면 큰 박수와 함께 환영 화면에서 자봉 번호를 알려 드리고, 첫 길 그려 보기를 누르시면 그리기 탭으로 갑니다. 처음 그리실 때는 그리기 화면에 세 가지만 알려 드립니다. 보폭부터 재기, 문 앞에서 시작하기, 꺾이는 그 자리에서 꺾임 누르기입니다. 첫 점지도를 올리시면 큰 박수로 축하드리고, 그리기 탭에 더 잘 그리고 싶으시면 2편 동영상 보기 단추가 나옵니다. 프로그램 말소리를 꺼 두셨으면 소리 대신 보이스오버 커서로 알려 드립니다. 웹 자봉에서 이미 등록하셨으면 자봉 번호와 네 자리 숫자로 이어서 쓰십시오."),   // 2.22.0
        ("교육 마당·사용법 동영상", "내 기록 탭 아래쪽에 있습니다. 사용법 동영상 네 편(1편 설치와 처음 등록, 2편 점지도 그리기, 3편 부탁 길과 AI 밑그림, 4편 점검과 보완)을 앱 안에서 바로 보실 수 있고, 한 편이 2분 안팎입니다. 끝까지 보신 편에는 다 보심이 붙습니다. 동영상 화면에는 재생과 멈춤, 10초 뒤로, 10초 앞으로, 처음부터 다시 보기, 다음 편 단추가 있습니다. 협회 점검에서 고칠 곳이 나오면 보완 부탁 화면의 도움 되는 동영상으로 맞는 편을 바로 여실 수 있습니다. 점지도 일곱 가지 약속도 이 교육 마당에서 보고 들으십니다. 첫 점지도, 약속 일곱 익힘, 동영상 다 보심, 길 열 개처럼 해 보신 만큼 배지가 늘어납니다."),   // 2.22.0
        ("실력 다지기", "교육 마당에 있는 아홉 문제입니다. 꼭 푸셔야 하는 것은 아니고, 더 잘하고 싶으실 때 편하게 풀어 보시면 됩니다. 문제와 고를 말 넷(가, 나, 다, 라)을 읽어 드리고, 맞히면 박수 소리와 진동으로, 틀리면 아쉽네요와 함께 풀이를 들려 드리니 한 번 더 고르시면 됩니다. 아홉 문제를 모두 맞히시면 약속 일곱 익힘 배지를 드리고, 교육을 마친 날짜가 협회 등록 창고에 남습니다."),   // 2.22.0
        ("보완 부탁", "올린 길은 협회 점검에서 고칠 곳이 나와도 모두 받아 점지도 창고에 넣고, 보완 필요 표를 붙여 보완 목록에도 올립니다. 그린 분이나 다른 봉사자 누구든 이어서 보완할 수 있습니다. 「조금만 더 보완해 주세요. 시각장애인이 기다립니다」로 보완을 부탁드립니다. 그리기 탭에 보완 부탁 몇 건이 한 줄로 뜨고, 알림·설정 탭 맨 위에 길마다 단계와 기한이 나옵니다. 길을 누르시면 고칠 곳을 몇 걸음째인지와 빛깔(빨강은 따라 걸을 수 없게 하는 것, 주황은 방향 빠짐, 노랑은 목소리 토막 손볼 것)로 보여 드리고, 빨강은 깜박입니다. 고칠 곳 말로 듣기를 누르시면 차례로 읽어 드립니다. 3일째에는 앱을 여실 때 한 번 다시 알려 드리고, 7일이 지나도 보완이 없으면 협회 보완팀이 맡습니다. 그린 분의 이름은 그대로 남습니다. 같은 출발지와 도착지로 다시 걸어 점검을 통과하면 저절로 보완 완료가 됩니다. 보완 부탁 한 건 화면 맨 위의 보완하기를 누르시면 출발지와 도착지가 그 길과 같게 들어간 채 그리기 탭으로 옮겨 가고, 점지도 그리기 단추에 보완 길이라고 나옵니다. 걷기 시작을 누르시면 그 이름으로 그려지고, 올려서 협회 점검을 통과하면 보완 완료가 됩니다. 그리기 화면의 보완 그만두기를 누르시면 보통 그리기로 돌아갑니다. 보완 부탁 목록 줄마다 협회가 매긴 등급이 A급, B급, C급으로 붙고, 한 건 화면 맨 위에 지금 몇 급인지와 보완하면 어떻게 되는지 알려 드립니다."),
        ("1365 아이디 넣기·고치기", "내 기록 탭에서 1365 아이디 넣기(넣은 분은 1365 아이디 고치기)를 누르시면 칸이 열립니다. 아이디를 적고 1365 아이디 넣기 — 협회 등록에도를 누르시면 협회 등록 창고에도 함께 들어가고, 지난 봉사 기록도 이 아이디에 이어 붙습니다. 칸을 비우고 누르시면 지웁니다. 폰에 네 자리 숫자가 없으면 등록 때 정하신 네 자리 숫자를 한 번 여쭙니다."),
        ("걸으며 하는 말 모두 녹음", "점지도 일곱 가지 약속의 일곱째입니다. 걷기를 시작하시면 다 걸었습니다를 누르실 때까지, 걸으시면서 하시는 말을 폰이 모두 녹음합니다. 말소리가 날 때만 담고, 말을 시작하신 걸음 자리에 묶습니다. 녹음하는 동안 폰은 딩동 소리도 안내 말도 내지 않고, 화면 맨 위에 녹음 중이라고만 보입니다. 시작 안내를 말하는 동안에는 담지 않으니, 안내가 끝난 뒤 말씀해 주십시오. 계단 시작, 3시 방향으로 꺾임처럼 단추에 적힌 말을 하시면 그 자리에 표시가 남고, 화면의 방금 들은 말 칸에 글자로 나타나며 같은 단추에 불이 들어옵니다. 틀렸으면 바로 아래 단추에서 빼거나 고치십시오. 표시를 남긴 뒤 10초 안에 하신 첫마디는 시각장애인이 그 자리에 닿기 전에 들으실 수 있게 점지도에 실립니다. 손이나 지팡이로 알 수 있는 것을 말씀해 주시면 가장 좋습니다. 그 밖의 말은 협회가 점지도를 다듬을 때만 쓰고 길손님께는 들려 드리지 않습니다. 곁에 계신 분의 말도 함께 담길 수 있으니, 사사로운 이야기를 하실 때는 잠깐 멈춤을 누르십시오. 멈춘 동안에는 녹음하지 않습니다. 다른 표시와 도구 펼치기 안의 걸으며 하는 말 모두 녹음에서 끄고 켤 수 있습니다."),
        ("새 표시 — 낙상 주의, 길 폭, 막다른 길과 유턴", "다른 표시와 도구 펼치기 안에 있습니다. 옆으로 떨어질 수 있는 곳(물가, 낭떠러지, 턱 없는 가장자리 같은 곳)이 시작되는 자리에서 낙상 주의 시작을 위험한 쪽에 맞춰 3시 쪽, 9시 쪽, 양쪽 가운데 하나로 누르시고, 위험이 끝나는 자리에서 낙상 주의 끝을 누르십시오. 그 사이 걸음과 거리를 적어 두면 길눈이 이 구간 앞에서 미리 알리고, 구간 안에서는 위험한 쪽으로 반 걸음만 비켜나도 끌 수 없는 경고로 겹으로 살핍니다. 끝을 빠뜨리시면 길눈은 시작 표시부터 열 걸음을 구간으로 봅니다. 길 폭이 바뀌는 곳에서는 길 폭 좁음, 보통, 넓음을 남겨 주십시오. 길이 없어 더 갈 수 없는 곳은 막다른 길을, 찾는 곳이 돌아선 쪽에 있어 방향을 틀어 가는 곳은 3시 방향으로 유턴이나 9시 방향으로 유턴을 누르십시오. 길눈은 막다른 길에서 막다른 길이니 되돌아가시라고, 유턴에서는 몇 걸음 가면 무엇이 있는지까지 알려 드립니다. 말로 3시 쪽 낙상, 낙상 끝, 좁은 길, 막다른 길, 오른쪽으로 유턴처럼 말씀하셔도 됩니다. 유턴이라고만 하시면 폰이 몸이 돈 쪽으로 3시, 9시를 정합니다."),   // 2.19.0 (261010-I13, 이사장님 승인 2026-10-10)
        ("AI 밑그림과 지도", "AI 밑그림은 협회 걷기 길찾기가 짐작한 길입니다. 밑그림은 짐작일 뿐, 실제로 걷는 길이 정답입니다. 그려 주세요 부탁을 열면 맨 위 AI 밑그림 듣기로 몇 미터 가서 몇 시 방향으로 꺾는지 미리 들으실 수 있습니다. 부탁 길을 출발 자리에서 걷기 시작하시면 밑그림을 받아 들려 드리고, 걷는 동안 밑그림의 꺾는 곳 15미터 앞에서 한 번씩 미리 알려 드립니다(다른 표시와 도구 펼치기 안에서 끄고 켬). 다 걸으시면 밑그림과 견주어 15미터 넘게 어긋난 구간과 꺾임 표시가 빠졌을 수 있는 곳을 알려 드립니다. 막지는 않으며, 그린 길 화면에서 까닭 말로 남기기를 눌러 공사 중이라 돌아갔습니다처럼 남겨 주시면 올릴 때 협회 점검에 함께 갑니다. 밑그림은 봉사자께만 쓰이고 길눈 이용자께 점지도로 가지 않습니다. 눈으로 보시는 분께는 걷는 화면 위쪽에 지도가 나옵니다. 회색 점선이 밑그림, 파란 선이 걸은 자취, 점이 표시, 주황이 어긋난 구간, 빨강 반짝임이 표시가 빠졌을 수 있는 곳이고, 걷는 쪽이 위로 오게 돌아갑니다. 화면낭독기에는 지도를 가립니다."),   // 2.20.0 (261012-I14, 이사장님 승인 2026-10-12)
        ("점지도 일곱 가지 약속", "시작과 끝은 문 앞에서, 걸음을 끊지 않기, 폰은 가슴 앞에 걷는 쪽으로, 꺾이는 그 자리에서 바로 표시, 짝 표시는 시작과 끝을 함께, 보폭은 걷기 전에, 표시마다 짧게 말로 남기기입니다. 서버의 점지도 점검과 같은 잣대라, 약속대로 걸으시면 점검을 통과합니다. 내 기록 탭 교육 마당의 점지도 일곱 가지 약속 보기에서 언제든 보고 들으실 수 있습니다. 약속 한 장을 누르시면 그 약속만 다시 들으실 수 있습니다."),

        ("나눔 탭 — 그려 주세요", "나눔 탭 맨 위에 있습니다. 길손님이 그려 주었으면 하고 부탁한 길이 다섯 개씩 나오며, 아직 안 그려진 부탁이 먼저 나옵니다. 줄에 엔터를 치시면 출발지와 도착지, 남긴 말이 나오고, 이 길 그리러 가기를 누르시면 그리기 탭으로 옮겨 가 어디부터 어디까지 걸으면 되는지 말씀드립니다. 걷기 시작을 누르시면 출발지와 도착지 이름이 부탁대로 들어가고, 다 그려 올리셔서 협회 점검을 통과하면 저절로 큰 박수와 함께 길손님께 다 그렸다고 알려집니다. 점검을 거치지 않은 길이 길손님께 가지 않도록 손으로 다 그렸습니다를 누르는 단추는 없앴습니다. 그리기 화면에서 부탁 길 그만두기를 누르시면 보통 그리기로 돌아갑니다. 응원 한마디 남기기로 짧은 말을 남기실 수 있고, 이름 대신 자봉 번호로 적힙니다. 길손님이 출발지를 이름 없이 위성 위치로 남긴 부탁은 출발지 이름 확인 필요로 나오고, 걷기 시작을 누르면 출발 자리 주소를 저절로 적습니다. 새 부탁은 건물이나 가게 이름으로만 올라옵니다."),
        // 261019 이사장님 승인 「1」 — 기록판은 올려서 점검을 통과한 길만 셈함
        ("함께한 기록판", "나눔 탭 셋째 줄에 있습니다. 모두 그린 길 수, 이번 주 함께 그린 길과 거리, 이번 주 가장 많이 그려 주신 분(자봉 번호, 1등부터 3등), 모두 보낸 응원 박수를 크게 보여 드리고 소리로도 읽어 드립니다. 그린 길을 올려 협회 점검에서 받아들여지면 그 길이 기록판에 저절로 셈해집니다. 이번 주 모든 자봉님께 응원 박수 보내기는 한 주에 한 번 보낼 수 있습니다. 기록판은 협회 리눅스 서버가 맡으며, 서버가 잠시 쉬면 쉬고 있다고 알려 드립니다."),
        ("나눔 탭 — 걸음 나눔과 나눔 마당", "걸음 나눔은 시각장애인과 자원봉사자가 함께 쓰는 이야기 마당입니다. 불쾌한 글은 글을 연 화면의 신고하기·보지 않기 펼치기에서 신고하시면 바로 가려지고 협회가 살펴보며, 그 분 글 보지 않기로 이 폰에서 그 별명의 글을 감출 수 있습니다. 욕설, 비방, 불쾌한 글은 올릴 수 없습니다. 다섯 개씩 나오고, 글마다 응원 박수 단추가 있어 한 글에 한 번 박수를 보낼 수 있습니다. 한마디 적기를 펼쳐 봉사 이야기나 응원 한마디를 올리시면 박수로 고마움을 전하며, 이름 대신 자봉 번호로 적힙니다. 더 보기 펼치기 안에 나눔 마당(쓰지 않는 물건 주고받기)과 함께하기(자원봉사 요령과 제도)가 있습니다."),
        ("탭 넷", "화면 아래에 그리기, 나눔, 내 기록, 알림·설정 탭이 있고, 속 화면에서도 늘 보입니다. 속 화면의 뒤로 단추는 위에 하나 있고, 두 손가락으로 문질러도 뒤로 갑니다."),
        ("보아드림 받기", "그리기 탭 맨 위에 있습니다. 가족·지인, 자원봉사자, 현장영상해설사 가운데 받으실 역할을 체크하시면 됩니다. 여럿을 함께 체크하셔도 되고, 전체 허락을 체크하시면 셋이 한꺼번에 켜집니다. 앱을 처음 여시면 같은 화면이 허락 창으로 한 번 뜨며, 그 뒤로는 여기서 언제든 바꾸실 수 있습니다. 가족·지인은 밤낮없이 언제든 울립니다. 자원봉사자와 현장영상해설사는 받으실 요일을 체크하고 시작 시각과 끝 시각을 정하셔야 하며, 그 시간에만 울립니다. 하루 내내를 체크하실 수도 있고, 끝 시각을 시작보다 이르게 정하시면 밤을 넘겨 다음 날까지 받습니다. 자원봉사자는 수료 번호로, 해설사는 협회에 등록한 전화번호로 처음 한 번 확인합니다. 다 고르신 뒤 이대로 저장하기를 누르십시오. 누르지 않고 화면을 나가시면 저절로 저장됩니다. 정한 시간이 아닌데 받고 싶으시면 지금부터 받기를 누르십시오. 2시간 동안 받습니다. 정한 시간인데 쉬고 싶으시면 오늘은 쉬기를 누르십시오. 자원봉사와 해설 요청만 오늘 자정까지 쉬고, 가족·지인의 요청은 그대로 울립니다. 되돌리시려면 정한 시간대로 돌아가기를 누르십시오. 자원봉사자와 해설사로 받으신 보아드림 서비스는 연결된 때부터 끊긴 때까지의 시간이 협회 서버의 실적 장부에 저절로 쌓입니다. 내 보아드림 서비스 봉사 실적 듣기를 누르시면 이번 달과 모두의 건수와 시간을 들으실 수 있습니다. 통화 내용과 길손님 이름은 남기지 않습니다. 이때 카메라와 마이크 허락도 한 번에 받아 둡니다. 그 뒤로는 길손님이 도움을 청하면 폰이 잠겨 있어도 일반 전화처럼 울리고, 받으시면 곧바로 길손님 카메라 화면과 말소리가 이어집니다. 다른 길눈님이 먼저 받으시면 벨이 멈추고 다른 분께 연결되었다고 알려 드립니다. 실명과 전화번호는 화면에 나오지 않고 별명만 씁니다. 보아드림 서비스는 이 자봉 앱으로만 받습니다. 자원봉사자와 현장영상해설사는 누구를 고를 수 없게 되어 있고, 받을 수 있는 분 가운데 먼저 받는 분이 연결됩니다. 기회가 고르게 가도록 처음 15초는 최근에 덜 받으신 다섯 분께 먼저 울리고, 그래도 아무도 안 받으면 모든 분께 울립니다. 통화료는 들지 않고 데이터만 씁니다(와이파이에서는 따로 드는 돈이 없음). 곧바로 연결하지 못할 때 거치는 영상 다리 주소는 협회 서버에서 받아 쓰므로, 다리를 옮겨도 앱을 새로 받으실 필요가 없습니다."),
        ("보아드림 서비스 — 길손님 카메라 영상 크기와 가로 화면", "길손님 카메라 영상은 가로로 긴 모양(16 대 9)으로 옵니다. 폰을 세로로 드시면 영상이 화면 폭 가득 위에 크게 나오고 길손이 자리 지도는 그 아래 작게 나옵니다. 지도를 누르면 지도가 커지고 영상을 누르면 다시 영상이 커집니다. 통화 화면의 영상 아래에도 폰을 가로로 돌리시면 길손님 영상이 더 크게 보인다고 적혀 있습니다. 폰을 가로로 돌리시면 영상이 화면 대부분을 채우고, 안내 글과 지도, 통화 마치기 단추는 9시 쪽 좁은 줄에 나옵니다. 가로로 돌아가는 것은 이 통화 화면뿐이고 다른 화면은 늘 세로입니다(2.516.14). 2.516.17부터는 길손님 영상이 또렷하게 오도록, 통신이 느릴 때는 그림 크기를 줄이지 않고 1초에 보내는 장 수를 줄입니다. 영상이 가로로 왔는지, 받는 폰을 가로로 드셨는지, 가로로 돌리시라는 문구가 나왔는지는 숫자로만 기록에 남아 협회가 확인합니다. 영상 자체는 남기지 않습니다."),
        ("보아드림 서비스 — 길손님 자리 보기", "길손님 길눈이 보내는 자리를 통화 화면의 카메라 화면 아래에 5초마다 새로 보여 드립니다. 주소, 국가지점번호, 지도 위쪽을 12시로 둔 길손님이 바라보시는 쪽, 움직이시는 빠르기나 멈춰 계신지, 위성 오차, 몇 초 전에 받은 자리인지가 나옵니다. 통화 화면은 위에 길손님 카메라를 크게, 아래에 길손이 자리 지도를 작게 함께 보여 드립니다. 지도를 누르시면 지도가 화면 반쯤으로 커지고, 카메라 영상을 누르시면 다시 영상이 커집니다. 지도는 자봉 안에서 그리므로 통화 소리가 끊기지 않습니다. 더 큰 지도가 필요하시면 카카오맵 앱으로 크게 보기를 누르십시오. 지도 앱이 열려도 내 목소리는 길손님께 계속 갑니다. 길손님이 내 자리 보내기를 멈추시면 마지막으로 받은 자리와 몇 초 전인지가 남습니다."),   // 자봉 2.25.0 (261017-I19, 이사장님 승인 2026-10-17)
        // 261019 이사장님 승인 「1」 — 실제 시간(100초·30초·45초)에 맞춤, 겹친 100초 말을 하나로
        ("보아드림 서비스 — 거절과 끊김", "울리는 보아드림 서비스를 거절하시면 길손님께 곧바로 알려 드려 다른 분께 넘어가게 합니다. 100초 안에 받지 않으시면 울림이 저절로 멈추고 닫힙니다. 받으신 뒤 30초 안에 길손님 쪽 연결이 오지 않거나 45초 안에 연결되지 않으면 연결되지 않았습니다라고 알려 드리고 닫습니다. 길눈과 자봉을 한 폰에 함께 깔아 두셨으면, 그 폰에서 보낸 보아드림 서비스 요청은 그 폰의 자봉으로 울리지 않습니다. 받으시면 길손님께 별명, 없으면 등록한 이름으로 알려 드립니다. 여러 분이 함께 받으시면 먼저 받으신 한 분만 이어지고, 다른 분은 다른 분이 먼저 받으셨습니다를 듣고 전화 화면이 닫힙니다. 길손님이 통화를 마치시면 곧바로 닫힙니다. 통화 중에 새 요청이 오면 자봉이 대신 지금 받기 어렵다고 알려 길손님이 곧바로 다른 분께 넘어가시며, 받기를 누른 뒤 8초 안에 연결이 확인되지 않거나 그사이 끊으시면 받기가 풀려 길손님이 오래 기다리지 않으십니다."),   // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09)
        ("마이크·카메라 켜기 — 설정에 다녀오기", "점지도를 그리며 하시는 말을 녹음하려면 마이크가, 승강장 문 번호를 읽거나 카메라로 보폭을 재려면 카메라가 켜져 있어야 합니다. 꺼져 있으면 앱이 알려 드리고 켜는 곳을 바로 엽니다. 나가기 전에 무엇을 켜실지 말씀드립니다. 마치시면 돌아가기 알림을 누르시거나, 화면 맨 위 10시 방향의 길눈 점지도 단추를 누르십시오. 아이폰은 앱이 스스로 앞으로 나오는 것을 막아 두어 이 한 번은 직접 누르셔야 합니다. 마이크나 카메라를 바꾸시면 아이폰이 앱을 한 번 껐다 켭니다. 그래서 걷는 중이시면 다 걷고 올리신 뒤에 바꾸시는 것이 안전합니다."),
        ("가족·지인으로 받기 — 내 전화번호 뒷자리로 등록", "길눈을 쓰시는 가족이나 지인이 나를 콕 집어 화상통화를 요청하실 수 있게 등록합니다. 먼저 길손님이 길눈 설정 탭의 가족·지인 명단에 내 이름과 휴대전화 번호를 적어 두셔야 합니다. 그다음 길눈 점지도 앱 그리기 탭, 보아드림 받기에서 가족·지인을 체크하고, 아래의 가족·지인으로 등록 칸에 내 휴대전화 번호 뒷자리 4개와 길손님이 부르실 내 이름(보기: 큰딸)을 넣고 가족·지인으로 등록하기를 누르십시오. 길손님이 길눈에서 예를 누르시면 연결되고, 이 앱이 연결되었다고 알려 드립니다. 번호를 불러 드리거나 받으실 일은 없습니다. 길손님이 적어 두신 때부터 사흘 안에 넣으시면 됩니다. 그 뒤로 그 길손님이 나를 고르시면 이 폰만 일반 전화처럼 울리고 화면에 그분 이름이 뜹니다. 자원봉사자로도 함께하시는 분은 두 가지가 다 됩니다."),
        ("보아드림 서비스 받지 않기", "점지도만 그려 주시고 통화는 원치 않으시면, 보아드림 받기 화면에서 역할의 체크를 모두 풀고 이대로 저장하기를 누르십시오. 어떤 요청도 울리지 않습니다. 점지도 그리기는 그대로 쓰십니다. 마음이 바뀌시면 같은 화면에서 다시 체크하시면 됩니다."),
        ("지금 상태 듣기", "그리기 탭에서 누르시면 자봉 번호, 보아드림 서비스를 받는지, 보폭, 위성이 잘 잡혔는지를 말씀드립니다."),
        ("내 보폭 재기 — 세 번", "그리기 탭에서 엽니다. 줄자나 바닥 표시로 10미터를 미리 재 둔 곳에서 합니다. 줄자가 없으시면 서울 지하철 1호선부터 8호선의 안전문이 있는 승강장에서, 4 다시 2번 문에서 6 다시 2번 문까지처럼 같은 뒷번호 문으로 두 칸을 걸으시면 40미터입니다. 안전문에 바짝 붙지 마시고, 열차가 드나들지 않고 사람이 적을 때 하십시오. 같은 거리를 보통, 빠르게, 아주 천천히 세 번 걷습니다. 출발점에 서서 걷기 시작을 누르고, 곧게 걸어 도착점에 닿으시면 다 걸었습니다를 누르십시오. 차례마다 걸음 수, 걸린 초, 보폭을 말씀드리고 다음 빠르기를 알려 드립니다. 빠르게가 보통보다 빠르지 않거나, 아주 천천히가 보통보다 느리지 않으면 그 차례를 다시 걷게 합니다. 세 번을 마치면 점지도는 보통 걸음 보폭으로 셈하고, 세 값은 그리신 길과 함께 협회로 보내져 길손님 걸음 빠르기에 맞춰 거리를 고치는 데 쓰입니다. 세 번 재는 까닭은 길손님이 혼자 걸으실 때 봉사자님보다 천천히 걷는 일이 많고, 천천히 걸으면 한 걸음이 짧아지기 때문입니다. 미리 재 둔 곳이 없으면 카메라로 잴 수도 있습니다. 카메라로 걸은 거리를 잴 수 있는 폰에서는 첫 차례 전에 거리 재는 법 단추가 보입니다. 카메라로를 고르시면 폰을 가슴 앞에 세워 들고 카메라가 앞을 보게 한 채, 밝은 곳에서 10미터 넘게 곧게 걸으십시오. 폰이 걸은 거리를 재어 보폭을 셈합니다. 카메라 화면은 띄우지 않고 사진도 남기지 않습니다. 걸어 잴 곳이 없을 때만 키를 넣어 보폭을 어림할 수 있습니다. 어림은 정확하지 않으니 나중에 꼭 세 번 재 주십시오. 아시는 보폭을 센티미터로 넣으셔도 됩니다."),
        ("프로그램 끝내기", "알림·설정 탭의 도움말 바로 아래에 프로그램 끝내기 단추가 있습니다. 누르시면 그리던 길을 저장하고 위치, 걸음 세기, 안내 말소리를 모두 멈춘 뒤 폰의 첫 화면으로 돌아갑니다. 아이폰은 앱이 스스로 꺼질 수 없어 첫 화면으로 물러나는 방식이며, 실제로는 꺼진 것과 같습니다. 보아드림 받기를 켜 두셨으면 계속 켜 둘지 한 번 여쭙습니다. 네를 고르시면 앱을 끝내도 길손님이 부르실 때 폰이 울리고, 아니요를 고르시면 받기까지 꺼져 다시 함께하기를 누르실 때까지 울리지 않습니다. 다시 여시면 위치와 걸음 세기가 저절로 다시 켜집니다."),
        ("새로고침", "알림·설정 탭에서 누르시면 등록 정보와 그려 주신 길 수를 나스에서 다시 받습니다."),
        ("업데이트 — 새 판 받기", "자봉 앱은 켤 때와 앱으로 돌아올 때 협회 서버에 새 판이 나왔는지 스스로 물어봅니다. 새 판이 있으면 그리기 탭 맨 위에 자봉 새 판이 나왔습니다, 두드리면 테스트플라이트에서 업데이트합니다라는 단추가 뜹니다. 두드리시면 테스트플라이트의 자봉 자리가 열리니 자봉 옆의 업데이트를 두 번 두드리십시오. 아이폰은 앱이 스스로 자기를 설치할 수 없어 이렇게 테스트플라이트를 거칩니다. 새 판이 나오면 테스트플라이트도 알림을 보내 드리고, 테스트플라이트의 자봉 화면에서 자동 업데이트를 켜 두시면 저절로 깔립니다. 알림·설정 탭의 새로고침 바로 아래 업데이트 단추로 언제든 새 판이 있는지 살피실 수 있습니다. 그리던 길과 그린 길, 등록 정보, 보폭은 그대로 남습니다. 점지도를 그리는 중이면 다 그리고 올리신 뒤에 업데이트하시기를 권합니다."),
        ("저절로 저장", "현장에서는 늘 의외의 일이 생기므로 1분마다 저절로 저장합니다. 점지도를 그리는 중에는 1분마다, 표시를 남길 때마다, 앱이 뒤로 갈 때 그리던 길을 저장하고, 앱이 꺼졌다 켜지면 그리던 길을 잠깐 멈춤으로 되살려 이어 그리실 수 있습니다."),
        ("몸 센서 — 걸음과 방향을 더 정확하게", "점지도를 그리시는 동안 폰의 가속도계, 자이로, 나침반을 1초에 50번 읽습니다. 발이 땅에 닿을 때마다 한 걸음을 바로 세고, 몸이 몇 도 돌았는지 자이로로 재어 쇠붙이나 건물 옆에서도 방향이 틀어지지 않게 합니다. 걸음마다 시각, 방향, 돈 각도, 위아래 충격, 높이, 멈춤과 걷기와 탈것 상태를 한 줄씩 남깁니다. 꺾이셨습니까 물음도 이 각도로 가려 다 도신 뒤에 여쭙니다. 다 걸었습니다를 누르시면 아이폰 만보기로 센 걸음과 몸 센서로 센 걸음을 견주어, 차이가 크면 알려 드립니다. 폰을 손에 드셔도 주머니에 넣으셔도 됩니다. 기록 모양은 안드로이드 자봉 앱과 똑같아 어느 폰으로 그린 점지도든 함께 쓰입니다."),
        ("자봉 앱과 하이 길눈", "자봉 앱은 길을 그리는 앱이라 하이 길눈이라고 불러 깨우는 듣기를 켜지 않습니다. 같은 폰에 길눈 앱이 있을 때 두 앱이 마이크를 다투지 않게 하려는 것입니다. 하이 길눈은 길눈 앱에서만 쓰십시오."),
        ("볼거리 표시", "점지도 그리기 화면에 볼거리 표시 펼치기가 있습니다. 팽나무, 동상, 안내판, 분수처럼 길손님이 찾아가실 만한 것 바로 앞에 서서, 이름과 만져지는 것과 다가가는 법(예를 들어 오른손을 뻗으면 줄기가 닿습니다, 둘레에 낮은 나무 울타리가 있습니다)을 적고 볼거리 남기기를 누르시면 지금 자리와 함께 협회 서버에 남습니다. 걷기 전에도, 그리는 중에도 남길 수 있습니다. 길손님이 그곳을 목적지로 걸어오시면 마지막 스무 걸음을 이 자리로 이끌고, 닿으면 남겨 주신 말을 들려 드립니다. 남기면 박수로 고마움을 전합니다."),
        ("점지도 그리기", "그리기 탭에서 엽니다. 보폭을 먼저 재 두셔야 시작할 수 있습니다. 걷기 시작을 누르시면 출발한 자리 주소를 저절로 적고, 걸음 수와 방향, 위성 자리, 높이를 1초마다 폰 안에 기록합니다. 화면이 잠기거나 다른 앱을 쓰셔도 이어 갑니다. 길을 접어드시면 무슨 길에 접어드셨는지 알려 드립니다. 다 걸었습니다를 누르시면 걸음과 거리, 표시 수를 말씀드리고 도착한 자리 주소를 적어 그린 길로 폰에 담아 둡니다. 안내 바로 아래 방금 그린 길 올리기를 누르시면 협회로 올라갑니다. 그린 길은 같은 화면의 그린 길 펼치기에서 다섯 개씩 보시고, 줄을 누르시면 그 길의 올리기, 이름 고치기, 지우기 화면이 열립니다. 2.504.0부터 위성을 1초마다 가장 정확히 받는 것은 점지도 그리기 화면에 들어와 있거나 길을 그리는 동안뿐이고, 자봉을 켜 두기만 하실 때는 위성을 덜 자주 받아 배터리와 열을 아낍니다. 협회로 올린 길도 폰에 원본을 그대로 남겨 둡니다. 협회 서버를 새로 세워 전에 올리신 길이 서버에 없으면, 앱을 켜실 때 폰에 남은 길을 저절로 다시 올립니다. 그대로 두시면 됩니다."),
        ("손쉬운 사용과 함께 쓰기 — 뒷면 탭, 시리, 큰 글자, 음성 제어", "아이폰 손쉬운 사용 기능과 자봉을 함께 쓰시면 걷는 동안 화면에서 단추를 찾지 않아도 됩니다. 첫째, 뒷면 탭입니다. 설정, 손쉬운 사용, 터치, 뒷면 탭으로 가서 이중 탭이나 삼중 탭을 고르고, 단축어 목록에서 길눈 점지도의 그리는 길 상태 듣기, 잠깐 멈추기, 다시 걷기 가운데 하나를 고르십시오. 그 뒤로는 걷다가 폰 뒤를 두세 번 두드리면 그 일을 하고 지금 걸음 수와 표시 수를 알려 드립니다. 동작 버튼이 있는 아이폰은 설정, 동작 버튼에서 단축어로 같은 일을 걸 수 있습니다. 다 걸었습니다는 잘못 두드려 길이 끝나 버리지 않게 일부러 넣지 않았으니 화면 단추로 눌러 주십시오. 둘째, 시리입니다. 시리야, 길눈 점지도 잠깐 멈춰, 시리야, 길눈 점지도 다시 걷기, 시리야, 길눈 점지도 상태 알려 줘처럼 말씀하시면 됩니다. 셋째, 큰 글자입니다. 설정, 손쉬운 사용, 디스플레이 및 텍스트 크기, 더 큰 텍스트에서 글자를 키우시면 자봉 글자도 함께 커집니다. 넷째, 음성 제어를 쓰시면 긴 단추는 앞 이름만 말씀하셔도 됩니다. 다섯째, 동작 줄이기를 켜시면 알아들은 단추의 깜박임이 멈춥니다."),   // 2.504.0 (이사장님 지시 2026-12-09 21시)
        ("방향은 시계 방향으로", "점지도의 모든 방향은 시계 방향으로 남깁니다. 걷는 쪽이 12시, 오른손 쪽이 3시, 뒤가 6시, 왼손 쪽이 9시입니다. 꺾임 단추를 누르시면 몸이 돈 만큼 폰이 재서 2시 방향으로 꺾임처럼 남기고, 폰이 먼저 여쭐 때는 실제로 도신 만큼 2시 방향으로 꺾이셨습니까처럼 여쭙니다. 말로 표시에서는 3시, 3시 방향이라고 말씀하셔도 되고, 오른쪽이라고 하셔도 3시 방향으로 꺾임으로 남깁니다. 걸으며 말씀하실 때도 3시 방향에 화단 턱이 있습니다처럼 시계 방향으로 말씀해 주십시오."),
        ("그린 길 올리기", "다 걸었습니다(역 안은 여기가 끝)를 누르시면 저절로 협회로 올라갑니다. 인터넷이 안 되면 폰에 두었다가 이어지는 대로, 앱을 다시 여실 때 저절로 올립니다. 그래도 못 올린 길은 안내 바로 아래 아직 못 올린 길 올리기를 누르시거나, 그린 길 펼치기에서 길을 골라 이 길 올리기를 누르십시오. 협회 서버가 점지도 일곱 가지 약속의 잣대로 점검해, 통과한 길만 점지도 창고에 넣어 길손님이 쓰시게 합니다. 고칠 곳이 있으면 40걸음째에서 길이 크게 꺾였는데 꺾임 표시가 없습니다처럼 걸음 자리로 알려 드리고 올리지 않습니다. 출발지나 도착지 이름이 빠진 것은 그 화면에서 바로 넣고 다시 올리시면 되고, 걸음이나 표시가 빠진 구간은 다시 걸어 새로 그려 주십시오. 함께한 기록판에는 올린 길만 셈합니다. 그린 길 줄에서 올림, 올리기 전, 고칠 곳 있음으로 들립니다. 2.502.0판부터는 도착지 이름이 없으면 다 걸었습니다 뒤 1분을 기다렸다가 올립니다. 그사이 그린 길 화면의 이름 적기로 도착지 이름을 적으시면 그 이름으로 올라갑니다. 걸음이 10걸음도 안 되는 빈 길은 올리지 않고 폰에만 남깁니다."),
        ("그린 길 지우기", "잘못 그린 길은 그린 길 펼치기에서 길을 골라 이 길 지우기를 누르십시오. 이 길을 지울까요 하고 한 번 여쭙고, 네 — 이 길 지우기를 누르시면 폰 안의 길과 그 길의 목소리 토막이 지워집니다. 이미 협회에 올린 길은 협회 창고에 그대로 남습니다."),
        ("출발지와 도착지 이름", "출발지와 도착지는 위성이 잡은 주소가 저절로 들어갑니다. 직접 넣고 싶으시면 걷기 시작 아래의 출발지 이름 직접 넣기 펼치기에 적고 걷기 시작을 누르십시오. 그리는 중에는 다른 표시와 도구 펼치기 안에서, 다 그린 뒤에는 그린 길 화면의 출발지·도착지 이름 고치기에서 적으실 수 있습니다. 직접 넣으신 이름이 있으면 위성 주소로 덮어쓰지 않습니다. GS25 마로니에점 문 앞처럼 문 앞 자리까지 적어 주시면 길손님이 찾아가시기 좋습니다. 이미 협회에 올린 길도 그린 길 화면의 출발지·도착지 이름 고치기에서 이름을 적으시면 협회 점지도 이름이 함께 바뀝니다. 인터넷이 안 되면 앱을 다시 여실 때 저절로 고칩니다. 길을 올린 봉사자 번호로만 고칠 수 있습니다."),
        // 261019 이사장님 승인 「1」 — 실제로 없는 「진동」 말을 뺌
        ("안내 말소리 끄기", "그리는 중 다른 표시와 도구 펼치기 안의 안내 말소리를 끄시면 앱이 하는 안내 말소리가 멈추고, 같은 안내가 화면 글자로만 나옵니다. 보이스오버를 쓰시면 커서가 그 안내 줄로 갑니다. 그리는 중의 지금 상태 듣기도 화면 글자로 보여 드리고, 그리기 탭 첫 화면의 지금 상태 듣기는 보이스오버가 읽어 드립니다. 설정의 말소리와 같은 스위치입니다. 처음 설치하시면 안내 말소리는 꺼져 있습니다. 소리로 들으시려면 설정의 말소리나 그리는 중 펼치기 안의 안내 말소리를 켜 주십시오."),
        ("표시 남기기", "그리는 중 화면 겉에 큰 단추가 일곱 묶음으로 두 칸씩 크게 있습니다. 방향(꺾임, 3시 방향으로 꺾임, 9시 방향으로 꺾임, 굽은 길 시작과 끝, 막다른 길, 3시 방향으로 유턴, 9시 방향으로 유턴), 오르내림(계단 시작, 계단 끝, 올라가는 계단 시작, 내려가는 계단 시작, 오르막, 내리막), 횡단보도(횡단보도 건너기 시작과 끝, 음향신호기 있는 곳), 바닥 턱과 점자블록(오름턱, 내림턱, 점자블록 끊김, 점자블록 있음, 점자블록 다시 이어짐, 점자블록 갈림), 길 조심(조심할 곳, 차 드나드는 곳, 볼라드, 낙상 주의 시작 3시 쪽·9시 쪽·양쪽, 낙상 주의 끝, 길 폭 좁음, 길 폭 넓음), 탈것과 승강기(버스 정류장, 지하철 출입구, 엘리베이터, 에스컬레이터 올라감·내려감·내림), 문과 쉴 곳(문, 화장실, 쉴 곳)입니다. 음향신호기 있는 곳은 신호기 기둥 바로 앞에서, 차 드나드는 곳은 주차장이나 건물의 차 출입구를 가로지르기 직전에, 볼라드는 차 막는 기둥 바로 앞에서 누르십시오. 점자블록 갈림을 누르시면 바깥 길에서도 시계 방향마다 무엇으로 가는 갈래인지(횡단보도, 버스 정류장, 지하철 출입구, 건물 입구 등) 넣는 화면이 나옵니다. 말로 2시 버스 정류장처럼 하셔도 됩니다. 다른 표시와 도구 펼치기 안에는 나머지 표시들과 잠깐 멈춤, 계단 칸수 고치기가 있습니다. 계단은 계단 시작만 찍으셔도 됩니다. 폰이 높이로 올라가는지 내려가는지 바로잡고, 평지를 열 걸음쯤 걸으시면 계단 끝을 처음 평지가 된 자리에 저절로 남깁니다. 쉼터를 사이에 두고 이어지는 계단은 한 묶음으로 남기고, 16, 16, 13 계단처럼 칸 수를 말씀하시면 그대로 담습니다. 한두 칸짜리 짧은 계단은 폰이 가리지 못하니 계단 세 칸처럼 말씀해 주십시오. 역 안처럼 높이가 흔들리는 곳에서는 폰이 바로잡지 않으니 계단 끝도 찍어 주십시오. 횡단보도는 시작을 찍으면 끝도 꼭 찍으셔야 하며, 그 사이 걸음을 셈합니다. 에스컬레이터, 지하철, 버스는 탈 때와 내릴 때를 찍으시면 그 사이는 걸음으로 재지 않습니다. 문은 딱 찍고 두 걸음 앞에서 한 번 더 찍으셔야 확실한 문이 됩니다."),
        // 2.34.0 (261025-I28, 이사장님 승인 2026-10-25 — 박재욱 현장영상해설사 물음)
        ("점자블록 — 가까운 길로 그리고 있는지 없는지만", "점자블록은 이어졌다 끊어졌다 하는 곳이 많습니다. 그래서 점지도는 점자블록을 따라 돌아가는 길이 아니라 가깝고 안전한 길로 그려 주십시오. 그리고 그 길 위에서 점자블록이 있는지 없는지만 남겨 주십시오. 점자블록이 시작되는 곳에서 점자블록 있음을, 끊어지는 곳에서 점자블록 끊김을, 끊겼다가 다시 나오는 곳에서 점자블록 다시 이어짐을 누르십시오. 말로 표시에서 점자블록 있음, 점자블록 끊김, 점자블록 다시 이어짐이라고 말씀하셔도 됩니다. 길손님께는 그 자리 앞에서 미리, 닿으시면 한 번 더 알려 드립니다. 끊기는 곳이 길손님이 가장 헷갈리시는 곳이니, 목소리 토막에 끊긴 뒤 무엇을 따라가면 되는지, 예를 들어 9시 방향 화단 턱을 따라가시면 됩니다처럼 한마디 남겨 주시면 더 좋습니다. 가까운 길이라도 차가 다니는 길이거나 위험한 곳이 있으면 안전한 길을 먼저 고르시고 조심할 곳을 남겨 주십시오."),
        ("꺾임과 굽은 길", "길이 꺾이는 곳에서는 꺾임 단추 하나만 누르시고 그대로 돌아서 걸으시면 됩니다. 몇 시 방향인지는 고르지 않으셔도 됩니다. 폰의 회전 센서가 몸이 돈 만큼 재서, 다 도신 뒤 2시 방향으로 꺾임처럼 남기고 화면 글로 알려 드립니다. 위성은 쓰지 않으므로 건물 옆에서도 맞습니다. 25도보다 적게 도셨으면 꺾임이 아니므로 남기지 않습니다. 방향이 틀렸으면 곧바로 말로 표시를 누르고 몇 시 방향인지 말씀하시면, 새로 남기지 않고 방금 것을 고칩니다. 공원 산책로나 건물을 끼고 도는 길처럼 몇 걸음에 걸쳐 둥글게 돌아가는 곳은 굽은 길이 시작되는 곳에서 굽은 길 시작을, 다 돌아 곧장 가게 되는 곳에서 굽은 길 끝을 누르십시오. 그 사이 걸음과 돈 방향을 폰이 재서 15걸음 동안 3시 방향으로 천천히 굽은 길처럼 남기고, 길손님께는 굽은 길 앞에서 미리 알려 드립니다. 모두 녹음을 켜 두셨으면 표시를 남긴 뒤 곧바로 꺾는 곳에서 손이나 지팡이로 알 수 있는 것, 예를 들어 벽이 끝나는 모서리처럼 한마디 남겨 주십시오. 길손님이 걸으실 때 그 목소리를 들려 드립니다. 꺾임과 굽은 길은 폰이 저절로 남기기도 합니다. 걷다가 몸이 35도 넘게 돌고 다시 곧게 걸으시면, 12걸음 안에 다 돈 것은 꺾임으로, 더 길게 천천히 돈 것은 굽은 길로 폰이 알아채 남기고 짧게 진동합니다. 틀렸으면 30초 안에 화면 맨 위의 방금 저절로 남긴 표시 빼기를 누르십시오. 손으로 꺾임이나 굽은 길을 누르신 자리에서는 저절로 남기지 않습니다. 다른 표시와 도구 펼치기 안의 꺾임·굽은 길 저절로 남기기로 끄고 켤 수 있으며, 처음에는 켜져 있습니다. 올린 점지도는 협회가 A급, B급, C급으로 매깁니다. A급은 점검에서 고칠 곳이 없고 출발과 도착 이름이 있으며 걸음 거리와 위성 거리가 거의 맞는 길입니다. B급은 고칠 곳이 3곳 이하인 길, C급은 걸음이 빈 구간이 있거나 고칠 곳이 많은 길입니다. B급과 C급은 보완 목록에 올라 그린 분이나 다른 봉사자 누구든 이어서 보완할 수 있고, 보완해서 기준을 넘으면 등급이 저절로 오릅니다."),
        ("승강장 문 번호 저절로 읽기와 갈래길", "역 안을 그리시면 걷기 시작부터 폰 뒤 카메라가 켜지고, 화면에 카메라가 비추는 장면이 나옵니다. 승강장에서는 폰 뒤 카메라를 3시나 9시 방향의 스크린도어 쪽으로 돌려 들고 지나가기만 하시면, 문 옆 묵자 표지의 4-2 같은 칸과 문 번호, 어느 방면인지를 폰이 저절로 읽어 그 걸음 자리에 승강장 문 4-2 표시를 남기고 진동합니다. 멈추거나 점자를 만지지 않으셔도 됩니다. 읽은 표지 둘레만 잘라 사진으로 붙여, 협회가 번호가 맞는지 살핍니다. 역 안을 걷는 동안은 걷는 길을 동영상으로도 담아 두었다가 와이파이에 이어졌을 때 협회로 올립니다. 말하며 걷기로 마이크를 쓰시는 동안은 동영상에 소리가 담기지 않습니다. 카메라 단추로 끄고 켤 수 있습니다. 갈림길에서는 갈림길, 갈래길, 점자블록 갈림 가운데 어느 말이든 하시거나 단추를 누르시면 갈래 넣기 화면이 됩니다. 1시부터 12시까지 시계 방향을 고르고 그 쪽에 있는 것(화장실, 출구, 에스컬레이터, 계단, 엘리베이터, 개찰구, 승강장, 그 역의 승강기 이름 등)을 고르십시오. 갈래는 몇 개든 넣을 수 있고 시간 제한은 없습니다. 말로 2시 엘리베이터, 9시 내려가는 계단처럼 이어서 말씀하셔도 됩니다. 다 넣으시면 갈래 다 넣었습니다를 누르십시오. 길눈은 갈림길에서 갈래를 모두 알려 드립니다."),
        ("지하철역 안 점지도 그리기", "그리기 탭의 지하철역 안 그리기 펼치기에서 합니다. 위성은 쓰지 않습니다. 역 이름을 넣고 역 이름 확인을 누르시면 서울 지하철 역 목록에서 이름을 바로잡고 호선을 알려 드립니다. 호선이 여럿인 역은 서 계신 출구 쪽 호선을 고르시고, 모르시면 비워 두셔도 됩니다. 다음에 출구 기둥이나 안내판에 있는 출구 번호를 넣으시면 맞습니다, 3호선 약수역 5번 출구 앞에서 시작 단추가 나옵니다. 누르시면 그 자리를 출발 도장으로 찍고 걷기를 시작합니다. 역 안에서 이어 그리실 때는 출구가 아닌 자리에서 시작하기를 펼쳐 개찰구, 승강장 타는 곳 같은 지금 선 자리를 고르십시오. 도착은 미리 고르지 않습니다. 다 걸으신 자리에서 여기가 끝을 누르시거나 말씀하시면 그 자리가 도착이 되고, 마지막에 남긴 표시(문 번호, 개찰구 등)로 이름을 붙입니다. 그리는 동안 폰은 방향을 말하거나 되묻지 않고 진동만 합니다. 계단, 에스컬레이터, 엘리베이터는 폰이 높이를 재지만 역 안은 열차 바람으로 높이가 흔들리기 쉬워, 흔들릴 때는 폰이 바로잡지 않습니다. 계단 칸 수는 16, 16, 13 계단처럼 말씀해 주시면 가장 정확합니다. 승강장에서는 가장자리 쪽으로 걷지 마시고 점자블록 안쪽으로 걸어 주십시오. 다 마치면 저절로 협회로 올라갑니다."),
        ("폰이 먼저 찾는 꺾임", "걸으시다 몸이 돌면 폰이 회전 센서로 알아보고 꺾임을 먼저 남깁니다. 맞으면 꺾임 단추를 누르시거나 꺾임이라고 말씀하십시오. 폰이 찾은 꺾임이 맞다고 담깁니다. 몇 시 방향이 다르면 3시 방향으로 꺾임처럼 말씀하시면 그대로 고칩니다. 틀렸으면 아니야라고 하시거나 방금 저절로 남긴 표시 빼기를 누르십시오. 말하며 걷기 중에는 폰이 말하지 않고 꺾임 단추에 불을 켜고 소리를 냅니다."),
        ("계단과 횡단보도 끝은 저절로", "계단 시작을 남기시면, 계단이 끝나 평지를 걸으실 때 폰이 높이로 알아보고 계단 끝을 저절로 남깁니다. 횡단보도는 건너편 인도에 올라서시면 끝을 눌러 주십시오. 끝을 잊으시고 다른 표시를 남기시면 그 자리에 끝을 저절로 남기고, 다 걸었습니다를 누르시면 다 걸은 자리에 남깁니다. 저절로 남긴 끝은 협회 점검에서 한 번 더 살핍니다."),
        ("걷는 자리 점검과 다 걸은 뒤 읽기", "걸으시는 동안 걸음이 세어지지 않거나 고르게 세어지지 않으면 그 자리에서 바로 알려 드립니다. 그때는 폰을 가슴 앞에 바로 들고 일정하게 걸어 주십시오. 다 걸었습니다를 누르시면 남기신 표시를 차례로, 앞 표시에서 몇 걸음 가서 무엇인지 읽어 드립니다. 다시 들으시려면 방금 그린 길 차례로 다시 듣기를 누르십시오. 틀린 곳이 있으면 그 길을 지우고 다시 그려 주십시오."),
        ("말하며 걷기 — 걸으며 말로 표시", "걷기 시작을 누르면 다 걸었습니다를 누를 때까지 마이크가 켜져 있습니다. 걸으시면서 단추에 적힌 말, 예를 들어 3시 방향으로 꺾임, 올라가는 계단 시작, 계단 끝, 횡단보도 건너기 시작, 문처럼 말씀하시면 말을 시작한 그 걸음 자리에 표시가 남습니다. 알아들으면 화면의 같은 이름 단추에 3초 동안 노랗게 불이 들어오고 짧은 소리와 진동이 한 번 납니다. 자봉은 이때 말로 대답하지 않습니다. 틀렸으면 30초 안에 아니야 또는 취소라고 하시면 방금 말로 남긴 표시를 뺍니다. 단추에 없는 말, 예를 들어 바닥이 미끄러워요는 표시로 만들지 않고 그 자리의 말 기록으로 남겨 협회가 길 안내에 쓸 말을 고릅니다. 자봉이 안내 말을 하는 동안 들어온 말은 받지 않습니다. 말 대신 큰 단추를 누르셔도 똑같이 남습니다. 끄시려면 걷는 화면의 다른 표시와 도구 펼치기에서 말하며 걷기를 끄십시오. 처음 쓰실 때 마이크와 받아쓰기 허락을 여쭙니다."),
        ("큰 단추 — 걷는 화면 차례", "걷는 화면은 지금 필요한 것부터 위에 놓입니다. 맨 위는 방금 들은 말 칸입니다. 말씀하신 것을 받아쓴 그대로와, 무엇으로 남겼는지가 나옵니다. 말로 남기셨으면 그 바로 밑에 방금 것 빼기와 말로 다시 고치기 단추가 있습니다. 큰 단추를 눌러 남기셨으면 고치기 칸이 누르신 단추 묶음 바로 밑에 노란 테두리로 나옵니다. 거기서 빼기, 말로 다시 고치기를 하시고, 계단이면 계단 칸수도 그 자리에서 고치십시오. 말로 다시 고치기를 누르고 맞는 이름을 말씀하시면 방금 것을 빼고 그 자리에 새로 남깁니다. 표시로 알아듣지 못한 말도 그대로 나오고, 들은 말 그대로 표시로 남기기를 누르시면 말한 그 자리에 표시가 됩니다. 그다음은 지금 상황 단추입니다. 계단을 오르내리는 중이면 계단 끝과 계단 칸 수 말하기가, 에스컬레이터나 엘리베이터를 타고 있으면 내림 단추가, 엘리베이터 안이면 층 단추가 먼저 나옵니다. 역 안에서는 그 아래에 카메라 장면과 카메라 단추가 있습니다. 큰 단추는 묶음마다 제목이 있어 화면낭독기의 제목 이동으로 건너뛰실 수 있습니다. 바깥 길은 방향, 오르내림, 횡단보도(바로 밑에 음향신호기 울리기), 바닥 턱과 점자블록, 길 조심, 탈것과 승강기, 문과 쉴 곳 차례입니다. 역 안은 방향, 오르내림, 역 시설, 바닥과 장애물, 편의 시설 차례입니다. 묶음 다음에 출발지·도착지 이름 칸과 이름 적기가 있고, 그 바로 밑에 다 걸었습니다(역 안은 여기가 끝)가 늘 같은 자리에 있습니다. 도착지 이름을 적어 두셔야 길눈 이용자가 그 이름으로 찾을 수 있습니다. 말하며 걷기가 꺼져 있을 때만 말로 표시 단추가 나옵니다. 지도와 볼거리 표시는 바깥 길에서만 나옵니다. 켜고 끄는 설정과 그 밖의 표시는 맨 아래 다른 표시와 도구 펼치기 안에 있습니다. 단추 글자가 곧 말로 하실 말입니다."),
        ("말로 표시", "손이 바쁘실 때 말로 표시 단추를 누르고 계단 시작, 3시 방향, 횡단보도 끝, 문처럼 말씀하시면 단추를 누른 그 자리에 표시를 남깁니다. 꺾임, 모퉁이, 굽은 길, 굽은 길 끝도 알아듣습니다. 좌회전, 우회전, 건널목, 승강기 같은 말도 알아듣습니다. 단추에 없는 것은 벤치, 공사 가림막처럼 말씀하신 그대로 표시로 남깁니다. 되묻지 않고 그대로 남깁니다. 틀렸으면 아니야라고 하시거나 방금 표시 빼기를 누르십시오."),
        ("폰이 먼저 여쭘", "봉사자분들의 말씀에 따라 계단은 폰이 먼저 여쭙지 않습니다. 계단 시작과 계단 끝은 단추나 말로 표시로 남겨 주십시오. 꺾임 여쭙기는 처음에는 꺼져 있고, 그리는 중 다른 표시와 도구 펼치기 안의 꺾임 여쭙기를 켜시면 방향이 크게 바뀔 때 2시 방향으로 꺾이셨습니까처럼 실제로 도신 만큼 시계 방향으로 여쭙니다. 네라고 말씀하시거나 화면 맨 위에 나오는 네 단추를 누르셔야 표시가 되며, 바뀐 것을 알아챈 그 자리에 남깁니다. 아니오면 남기지 않습니다. 20초 동안 답이 없으면 물음을 거둡니다.")
    ]
    @ObservedObject private var gangjwa = Gangjwa.shared   // 2.26.0 (261018-I20) 동영상 강의
    @State private var teul: GangjwaPyeon?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // 2.26.0 (261018-I20, 이사장님 승인 2026-10-18 「3」) 동영상 강의 — 자봉 사용법 21편, 항목마다 그 기능의 강의
                NavigationLink { GangjwaView() } label: { Text("동영상 강의 — 자봉 사용법 21편").accessibilityInputLabels(["동영상 강의"]) }
                    .buttonStyle(KeunDanchu())
                ForEach(JabongDoumalView.hangmok, id: \.0) { h in
                    DisclosureGroup(h.0) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(h.1).font(.body)
                            if let p = gangjwa.matneun(h.0) {
                                Button("이 기능 동영상 강의 보기 — \(p.title)") { teul = p }
                                    .buttonStyle(KeunDanchu())
                            }
                        }
                    }.font(.title3)
                }
            }.padding()
        }
        .sokHwamyeon("도움말")
        .task { await gangjwa.batgi() }
        .fullScreenCover(item: $teul) { p in GangjwaJaesaengView(cheot: p) }
    }
}

// MARK: 처음 등록
// 2.6.0 (261006-I1, 이사장님 승인 2026-10-06) — 화면을 크고 선명하게, 봉사의 보람과 재미를 느끼게
// 2.22.0 (261014-I16, 이사장님 승인 2026-10-14) — 처음엔 가볍게: 이름, 연락처, 네 자리 숫자만. 약속과 문제는 내 기록 탭 교육 마당으로
// 프로그램 말소리가 켜져 있으면 길눈 목소리로 알리고(보이스오버 커서는 옮기지 않아 겹치지 않게), 꺼져 있으면 보이스오버 커서를 옮겨 글로 알림

struct DeungrokView: View {
    @ObservedObject private var nae = JabongNae.shared
    @ObservedObject private var seol = Seoljeong.shared
    @State private var dangye = 0          // 0 첫 화면, 1 적기, 4 이어 쓰기
    @State private var ireum = ""
    @State private var yeonrak = ""
    @State private var jam = ""
    @State private var beonhoIeo = ""
    @State private var allim = ""
    @State private var boneunJung = false
    @AccessibilityFocusState private var allimChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !allim.isEmpty {
                    Text(allim)
                        .font(.title2.weight(.semibold))
                        .foregroundColor(Saek.nam)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityFocused($allimChojeom)
                }
                switch dangye {
                case 0: cheotHwamyeon
                case 1: jeokgi
                default: ieoSseugiHwamyeon
                }
            }
            .padding()
        }
        .navigationTitle("자원봉사 등록")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// 알리기 — 말소리가 켜져 있으면 길눈 목소리로, 꺼져 있으면 보이스오버 커서를 옮겨 글로
    private func allyeo(_ t: String, malHagi: Bool = true) {
        allim = t
        allimChojeom = false
        if malHagi && seol.malKyeojim {
            SoriEngine.shared.modu_geodugi()
            SoriEngine.shared.mal(t)
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { allimChojeom = true }
        }
    }

    private var cheotHwamyeon: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "figure.walk.circle.fill")
                    .font(.system(size: 64)).foregroundColor(Saek.nam).accessibilityHidden(true)
                Text("길눈 자봉에 오신 것을 환영합니다")
                    .font(.title.bold()).foregroundColor(Saek.nam).fixedSize(horizontal: false, vertical: true)
            }
            Text("여러분이 걸으며 그리는 점지도가 시각장애인이 혼자 걷는 길이 됩니다. 등록은 이름, 연락처, 네 자리 숫자만 적으시면 1분이면 끝납니다.")
                .font(.title2).fixedSize(horizontal: false, vertical: true)
            Button("등록 시작하기") { dangye = 1; allyeo("이름부터 적어 주십시오.") }.buttonStyle(KeunDanchu())
            Button("웹 자봉에서 이미 등록했습니다 — 자봉 번호로 이어 쓰기") { dangye = 4; allyeo("자봉 번호와 네 자리 숫자를 적어 주십시오.") }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["웹 자봉에서 이미 등록했습니다"])
        }
    }

    /// 크고 선명한 적는 칸 — 눈에는 칸 위 이름표, 보이스오버에는 칸 이름 한 번만
    private func keunKan<V: View>(_ ireumpyo: String, _ kan: V) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ireumpyo).font(.headline).foregroundColor(Saek.nam).accessibilityHidden(true)
            kan
                .font(.title2)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.systemBackground)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Saek.nam, lineWidth: 2))
                .accessibilityLabel(ireumpyo)
        }
    }

    private var jeokgi: some View {
        VStack(alignment: .leading, spacing: 16) {
            keunKan("이름", TextField("예: 홍길동", text: $ireum))
            keunKan("연락처 — 보완 요청과 회신을 드릴 때 씁니다", TextField("예: 010-1234-5678", text: $yeonrak).keyboardType(.phonePad))
            keunKan("네 자리 숫자 — 나중에 등록 정보를 고치실 때 씁니다", SecureField("숫자 네 개", text: $jam).keyboardType(.numberPad))
            Text("1365 아이디는 나중에 내 기록 탭에서 넣으시면 됩니다.").font(.title3).fixedSize(horizontal: false, vertical: true)
            Button(boneunJung ? "등록하는 중입니다" : "등록 마치기") {
                guard !boneunJung else { return }
                if ireum.trimmingCharacters(in: .whitespaces).isEmpty { allyeo("이름 칸이 비어 있습니다. 이름을 적어 주십시오."); return }
                if yeonrak.filter({ $0.isNumber }).count < 9 { allyeo("연락처가 짧습니다. 전화번호를 끝까지 적어 주십시오."); return }
                if jam.filter({ $0.isNumber }).count != 4 { allyeo("네 자리 숫자 칸에 숫자 네 개를 정해 적어 주십시오."); return }
                boneunJung = true
                allyeo("등록하는 중입니다.")
                Task {
                    let t = await nae.deungrok(ireum: ireum.trimmingCharacters(in: .whitespaces), yeonrak: yeonrak, jiyeok: "", id1365: "", jam: jam)
                    await MainActor.run {
                        boneunJung = false
                        if let t = t { allyeo(t) }
                    }
                }
            }.buttonStyle(KeunDanchu()).disabled(boneunJung)
            // 261019 이사장님 승인 「1」 — 뒤로 가면 이름·연락처는 두고 네 자리 숫자와 자봉 번호는 비움
            Button("뒤로 — 등록 첫 화면으로") { dangye = 0; allim = ""; jam = ""; beonhoIeo = "" }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["뒤로"])
        }
    }

    private var ieoSseugiHwamyeon: some View {
        VStack(alignment: .leading, spacing: 16) {
            keunKan("자봉 번호", TextField("예: J0001", text: $beonhoIeo).textInputAutocapitalization(.characters).autocorrectionDisabled())
            keunKan("네 자리 숫자", SecureField("숫자 네 개", text: $jam).keyboardType(.numberPad))
            Button("이어 쓰기") {
                boneunJung = true
                allyeo("찾는 중입니다.")
                Task {
                    let t = await nae.ieoSseugi(beonho: beonhoIeo, jam: jam)
                    await MainActor.run {
                        boneunJung = false
                        if let t = t { allyeo(t) } else { SoriEngine.shared.mal("\(nae.ireum)님, 이어서 쓰십니다. 자봉 번호는 \(nae.beonho)입니다.") }
                    }
                }
            }.buttonStyle(KeunDanchu()).disabled(boneunJung)
            // 261019 이사장님 승인 「1」 — 뒤로 가면 이름·연락처는 두고 네 자리 숫자와 자봉 번호는 비움
            Button("뒤로 — 등록 첫 화면으로") { dangye = 0; allim = ""; jam = ""; beonhoIeo = "" }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["뒤로"])
        }
    }
}

// MARK: 등록을 마친 환영 화면 (2.6.0) — 봉사의 보람을 느끼게. 2.22.0 단추 하나 「첫 길 그려 보기」
struct HwanyeongView: View {
    @ObservedObject private var nae = JabongNae.shared
    @AccessibilityFocusState private var chojeom: Bool
    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 96)).foregroundColor(Saek.norang)
                    .shadow(color: Saek.nam.opacity(0.5), radius: 2)
                    .accessibilityHidden(true)
                Text("환영합니다, \(nae.ireum)님!")
                    .font(.largeTitle.bold()).foregroundColor(Saek.nam)
                    .multilineTextAlignment(.center)
                    .accessibilityFocused($chojeom)
                Text("자봉 번호 \(nae.beonho)")
                    .font(.title.bold()).foregroundColor(.white)
                    .padding(.horizontal, 22).padding(.vertical, 12)
                    .background(Capsule().fill(Saek.nam))
                Text("오늘부터 걸으시는 한 걸음 한 걸음이 시각장애인이 혼자 걷는 길이 됩니다. 함께해 주셔서 고맙습니다.")
                    .font(.title2).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text("어렵지 않습니다. 집 앞 가까운 길 하나부터 그려 보세요.")
                    .font(.title3).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Button("첫 길 그려 보기") { nae.hwanyeongKkeut(); JbTabGil.shared.tab = 0 }.buttonStyle(KeunDanchu())
            }
            .padding()
        }
        .navigationTitle("등록을 마쳤습니다")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            Baksu.chigi(keuge: true)   // 2.7.0 등록을 마치면 큰 박수
            Jindong.hagi("arrive")
            if Seoljeong.shared.malKyeojim {
                SoriEngine.shared.mal("등록을 마쳤습니다. 환영합니다, \(nae.ireum)님. 자봉 번호는 \(nae.beonho)입니다. 오늘부터 걸으시는 한 걸음 한 걸음이 시각장애인이 혼자 걷는 길이 됩니다. 어렵지 않습니다. 첫 길 그려 보기를 눌러 집 앞 가까운 길 하나부터 그려 보세요.")
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { chojeom = true }
            }
        }
    }
}
