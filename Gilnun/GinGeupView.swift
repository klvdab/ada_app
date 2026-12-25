// 영상통화서비스 화면 — 세 갈래, 한마디 먼저 남기기, 가족·지인 고르기.
// 2.4.1 (260928-6) 가족·지인 명단과 내 이름은 설계도대로 설정 탭에 둡니다(이사장님 지적). 명단이 비었을 때만 여기서 명단 화면을 곧장 엽니다.
// 요청 중·통화 중에는 맨 위 한 줄에 지금 형편과 "그만두기" 단추를 한 자리에.
import SwiftUI
import UIKit

struct GinGeupView: View {
    @ObservedObject private var g = GinGeup.shared
    @AccessibilityFocusState private var chojeom: Bool
    @AccessibilityFocusState private var neomChojeom: Bool

    /// 2.94.0 (261017-I48, 이사장님 승인 2026-10-17) 내 자리 보내기 — 그만 보내기·다시 보내기
    private var jariDanchu: some View {
        Button(g.jariBonaem ? "내 자리 보내는 중 — 그만 보내기" : "내 자리 보내기 — 다시 보내기") { g.jariBonaegiBakkugi() }
            .buttonStyle(KeunDanchu())
    }

    /// 2.104.0 (261024-I58, 이사장님 지시 2026-10-24) 카메라 형편 한 줄과, 허락이 꺼져 있으면 설정으로 가는 단추
    @ViewBuilder private var kameraJul: some View {
        if !g.kameraSangtae.isEmpty { Text(g.kameraSangtae).font(.title3) }
        if g.kameraMakhim { kameraSeoljeong }
    }

    private var kameraSeoljeong: some View {
        Button("아이폰 설정에서 길눈 카메라 켜기") {
            SeoljeongDanyeo.shared.yeolgi(.kamera, "gil.gingeup")
        }
        .buttonStyle(KeunDanchu()).danyeoJari("gil.gingeup")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                switch g.sangtae {
                case .eopseum:
                    if g.neomgilkka {
                        // 2.42.0 안내를 읽은 바로 그 자리에 단추
                        Button("\(g.geul) — 예, 요청합니다") { g.yocheong(.dowum) }
                            .buttonStyle(KeunDanchu())
                            .accessibilityFocused($neomChojeom)
                        Button("아니요, 그만둡니다") { g.neomgilkka = false }
                            .buttonStyle(KeunDanchu())
                    }
                    NavigationLink(value: GilHwamyeon.jiinGoreugi) { Text("가족·지인에게 화상통화 요청 — 한 분을 고르십시오") }
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($chojeom)
                    Button("자원봉사자에게 화상통화 요청" + GinGeup.suMal(g.suHaebong)) { g.yocheong(.haebong) }
                        .buttonStyle(KeunDanchu())
                    Button("전문 현장영상해설사에게 화상통화 요청" + GinGeup.suMal(g.suHaeseolsa)) { g.yocheong(.haeseolsa) }
                        .buttonStyle(KeunDanchu())
                    TextField("한마디 먼저 남기기 — 받는 분 화면에 뜹니다", text: $g.malHan)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                    if !g.geul.isEmpty && !g.neomgilkka { Text(g.geul).font(.title3) }
                    if g.kameraMakhim { kameraSeoljeong }   // 2.104.0
                case .tonghwa:
                    Button("\(g.geul) — 끊기") { g.geumanhagi() }
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($chojeom)
                    kameraJul   // 2.104.0
                    jariDanchu   // 2.94.0
                default:
                    Button("\(g.geul) — 요청 그만두기") { g.geumanhagi() }
                        .buttonStyle(KeunDanchu())
                        .accessibilityFocused($chojeom)
                    kameraJul   // 2.104.0
                    jariDanchu   // 2.94.0
                    if g.galrae == .jiin, let s = g.saram, !Jiin.shared.tel(s.id).isEmpty {
                        Button("\(s.name) 님께 전화 걸기") { g.jeonhwa() }
                            .buttonStyle(KeunDanchu())
                    }
                }
            }
            .padding()
        }
        .sokHwamyeon("보아드림 서비스")
        .task { await g.suSalpigi() }   // 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 지금 받을 수 있는 분 수
        .onAppear {   // 2.12.1 매번 첫 줄로 (2.42.0 넘길지 여쭐 때는 그 단추로)
            g.neomgilkkaSalpigi()   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 2분 지난 물음은 거둠
            chojeom = false; neomChojeom = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { if g.neomgilkka { neomChojeom = true } else { chojeom = true } }
        }
        .onChange(of: g.neomgilkka) { v in if v { neomChojeom = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { neomChojeom = true } } }
    }
}

/// 가족·지인 고르기 — 이름에 두 번 두드리면 그 한 분께만 요청이 갑니다
struct JiinGoreugiView: View {
    @ObservedObject private var jiin = Jiin.shared
    @Environment(\.dismiss) private var dismiss
    @State private var mot = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !jiin.bulreoom && !mot {
                    Text("명단을 받는 중입니다.").font(.title3)
                } else if jiin.mokrok.isEmpty {
                    NavigationLink(value: GilHwamyeon.jiinMyeongdan) {
                        Text(mot ? "명단을 받지 못했습니다. 통신이 끊겼을 수 있습니다 — 명단 화면 열기" : "명단이 비어 있습니다 — 명단 화면을 열어 등록하기. 설정 탭의 가족·지인 명단과 같은 화면입니다")
                    }
                    .buttonStyle(KeunDanchu())
                } else {
                    Mokrok5(jiin.mokrok) { s in
                        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 별명도 함께
                        Button(s.badeum ? jiin.julIreum(s) : "\(jiin.julIreum(s)) (아직 받겠다고 안 하심)") {
                            GinGeup.shared.yocheong(.jiin, s)
                            dismiss()
                        }
                        .buttonStyle(KeunDanchu())
                    }
                }
            }
            .padding()
        }
        .sokHwamyeon("가족·지인 고르기")   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 제목(안드로이드와 같게)
        .task { if !(await jiin.bureogi()) { mot = true } }
    }
}

/// 가족·지인 명단 — 2.506.0 전화번호 뒷자리 4개로 등록하고 길손님이 「예」로 마침(이사장님 승인 12-18), 빼기. 세 자리 연결 번호와 초대 주소는 거둠
struct JiinMyeongdanView: View {
    @ObservedObject private var jiin = Jiin.shared
    @ObservedObject private var gg = GinGeup.shared   // 2.70.0 내 이름 칸
    @State private var ireum = ""
    @State private var tel = ""
    @State private var allim = ""
    @AccessibilityFocusState private var beonhoChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // 2.506.0 (261218, 이사장님 승인 12-18 11시 37분) 번호를 주고받지 않고 전화번호 뒷자리 4개로 — 청하신 분이 있으면 맨 위에서 여쭘
                ForEach(jiin.mokrok.filter { !$0.cheong.isEmpty }) { s in
                    ForEach(s.cheong, id: \.r) { c in
                        Button("예 — \(c.name)라고 적으신 분이 \(s.name) 님이 맞습니다. 연결합니다") { heorak(s, c, true) }
                            .buttonStyle(KeunDanchu()).accessibilityFocused($beonhoChojeom)
                        Button("아니요 — \(c.name)라고 적으신 분은 모르는 분입니다") { heorak(s, c, false) }
                            .buttonStyle(KeunDanchu())
                    }
                }
                if !allim.isEmpty { Text(allim).font(.title3) }
                TextField("더하실 분 이름 — 보기: 큰딸", text: $ireum).textFieldStyle(.roundedBorder).font(.title3).submitLabel(.done)
                TextField("그분 휴대전화 번호 — 뒷자리 4개만 확인에 쓰고 나머지는 이 폰에만 담깁니다", text: $tel).textFieldStyle(.roundedBorder).font(.title3).keyboardType(.phonePad)
                Button("가족·지인 더하기") { mandeulgi() }.buttonStyle(KeunDanchu())
                // 2.70.0 받는 분 화면에 뜰 내 이름 — 설정 첫 화면에서 이리로 옮김(이사장님 승인 2026-10-14)
                TextField("받는 분 화면에 뜰 내 이름 — 보아드림 서비스 때 보입니다", text: $gg.naIrum)
                    .textFieldStyle(.roundedBorder)
                    .font(.title3)
                    .submitLabel(.done)
                // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 몇 분인지와 열 분 한도
                if jiin.bulreoom {
                    Text("등록된 분 \(jiin.mokrok.count)분, 열 분까지").font(.title3)
                }
                if !jiin.mokrok.isEmpty {
                    Text("이름을 두드리시면 부르는 이름(별명)을 적거나 명단에서 빼실 수 있습니다. 위아래로 쓸어 명단에서 빼기를 고르셔도 됩니다.").font(.body)
                    Mokrok5(jiin.mokrok) { s in
                        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 이름을 두드리면 별명·빼기 화면
                        NavigationLink { JiinSaramView(s: s) } label: {
                            Text("\(jiin.julIreum(s)) — \(s.badeum ? "받음" : "아직 받겠다고 안 하심")")
                                .font(.title3)
                                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                        }
                            .buttonStyle(KeunDanchu())
                            .accessibilityAction(named: "명단에서 빼기") {
                                Task { await jiin.jiugi(s) }
                                SoriEngine.shared.mal("\(s.name) 님을 명단에서 뺐습니다.")
                            }
                            .contextMenu {
                                Button("명단에서 빼기", role: .destructive) { Task { await jiin.jiugi(s) } }
                            }
                    }
                }
            }
            .padding()
        }
        .sokHwamyeon("가족·지인 명단")
        .task {
            await jiin.bureogi()
            // 아직 연결되지 않은 분은 이 화면을 여실 때마다 사흘을 새로 엶
            for s in jiin.mokrok where !s.badeum && !Jiin.dwiNet(jiin.tel(s.id)).isEmpty { await jiin.dwiYeolgi(s); jiin.gidarimKyeogi() }
            if jiin.mokrok.contains(where: { !$0.cheong.isEmpty }) { beonhoChojeom = true }
        }
    }

    private func heorak(_ s: JiinSaram, _ c: JiinCheong, _ ye: Bool) {
        Task {
            let t = await jiin.heorak(s, c, ye)
            await MainActor.run {
                allim = t ?? (ye ? "\(s.name) 님과 연결되었습니다. 이제 보아드림 서비스에서 \(s.name) 님을 고르시면 그분 폰이 울립니다." : "연결하지 않았습니다.")
                SoriEngine.shared.mal(allim)
            }
        }
    }

    private func mandeulgi() {
        let nm = ireum.trimmingCharacters(in: .whitespaces)
        guard !nm.isEmpty else { allim = "이름을 적어 주십시오."; SoriEngine.shared.mal(allim); return }
        let t = tel
        let d = Jiin.dwiNet(t)
        guard !d.isEmpty else { allim = "그분 휴대전화 번호를 모두 적어 주십시오."; SoriEngine.shared.mal(allim); return }
        guard jiin.mokrok.count < Jiin.HANDO_SU else { allim = Jiin.gadeukMal; SoriEngine.shared.mal(allim); return }
        allim = "더하고 있습니다."
        Task {
            let (s, k) = await jiin.mandeulgi(nm, t)
            await MainActor.run {
                if let s = s {
                    ireum = ""
                    tel = ""
                    jiin.gidarimKyeogi()
                    allim = "\(s.name) 님을 명단에 적었습니다. 그분 폰의 길눈 점지도 앱에서 보아드림 받기(앱에 따라 영상통화 받기), 가족·지인으로 받기를 고르고 본인 전화번호 뒷자리 \(Jiin.ttuim(d))를 넣으시면, 길눈이 맞는 분인지 한 번 여쭙습니다. 사흘 안에 넣으시면 됩니다."
                    SoriEngine.shared.mal(allim)
                } else {
                    allim = k
                    SoriEngine.shared.mal(k)
                }
            }
        }
    }
}

/// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 등록된 한 분 — 부르는 이름(별명) 적기, 명단에서 빼기
/// 별명은 폰 안에만 담고 나스에는 보내지 않습니다. 말로 하기에서 이름 대신 별명으로 부르셔도 됩니다
struct JiinSaramView: View {
    let s: JiinSaram
    @ObservedObject private var jiin = Jiin.shared
    @Environment(\.dismiss) private var dismiss
    @State private var byeolGeul = ""
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(s.badeum ? "받겠다고 하셨습니다." : "아직 받겠다고 하지 않으셨습니다.")
                    .font(.title3)
                    .accessibilityFocused($chojeom)
                if !s.badeum, !Jiin.dwiNet(jiin.tel(s.id)).isEmpty {
                    Text("\(s.name) 님이 길눈 점지도 앱에서 본인 전화번호 뒷자리 \(Jiin.ttuim(Jiin.dwiNet(jiin.tel(s.id))))를 넣으시면, 길눈이 맞는 분인지 여쭙습니다.").font(.title3)
                } else if s.badeum, !Jiin.dwiNet(jiin.tel(s.id)).isEmpty {
                    Button("그분이 폰을 바꾸셨으면 — 전화번호 뒷자리로 다시 연결하기") {
                        Task {
                            let ok = await jiin.dwiYeolgi(s); if ok { jiin.gidarimKyeogi() }
                            await MainActor.run { SoriEngine.shared.mal(ok ? "다시 열었습니다. 새 폰의 길눈 점지도 앱에서 전화번호 뒷자리를 넣으시면 여쭙겠습니다. 그때까지는 예전 폰이 울립니다." : "통신이 닿지 않았습니다. 잠시 뒤 다시 눌러 주십시오.") }
                        }
                    }
                    .buttonStyle(KeunDanchu())
                }
                TextField("부르는 이름 — 별명, 쉼표로 나누어 여럿", text: $byeolGeul)
                    .textFieldStyle(.roundedBorder)
                    .font(.title3)
                    .submitLabel(.done)
                    .onSubmit { jeojang() }
                Button("별명 저장") { jeojang() }
                    .buttonStyle(KeunDanchu())
                Button("명단에서 빼기 — \(s.name) 님") {
                    Task { await jiin.jiugi(s) }
                    SoriEngine.shared.mal("\(s.name) 님을 명단에서 뺐습니다.")
                    dismiss()
                }
                .buttonStyle(KeunDanchu())
            }
            .padding()
        }
        .sokHwamyeon(s.name)
        .onAppear {
            byeolGeul = jiin.byeol(s.id).joined(separator: ", ")
            chojeom = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { chojeom = true }
        }
    }

    private func jeojang() {
        let l = Jiin.byeolPulgi(byeolGeul)
        jiin.byeolNoki(s.id, l)
        Girok.shared.namgi("jiin_byeol", ["n": l.count])
        if l.isEmpty {
            SoriEngine.shared.mal("별명을 지웠습니다. \(s.name)\(MalHagi.ro(s.name)) 부르시면 됩니다.")
        } else {
            let mal = l.joined(separator: ", ")
            SoriEngine.shared.mal("별명을 저장했습니다. \(mal)\(MalHagi.ro(l.last ?? mal)) 부르셔도 됩니다.")
        }
    }
}
