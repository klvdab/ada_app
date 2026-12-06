// 지하철로 가기 — 가까운 역, 갈아타기, 들어갈 출구와 나갈 출구를 찾아 한 번에 보여 드리고, 누르면 역까지 걷는 안내를 시작합니다.
import SwiftUI

struct JihacheolGilView: View {
    let mok: Jangso
    @State private var gil: JihaGil?
    @State private var kkadak = ""
    @State private var chatneunJung = true
    @State private var daeumYeolcha = ""   // 2.92.0 다음 열차

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if chatneunJung {
                    Text("\(mok.ireum)까지 지하철 길을 찾는 중입니다.").font(.title3)
                } else if let g = gil {
                    Button("\(g.mal) 들어갈 곳은 \(g.ipgu.ireum)입니다 — 이 길로 가기, 역까지 걷는 안내 시작") {
                        Jeulgyeo.shared.sseum(mok)
                        AnnaeEngine.shared.jihacheolGagi(mok, g)
                        GilGil.shared.cheotHwamyeon()
                    }
                    .buttonStyle(KeunDanchu())
                    Button("이미 열차에 탔습니다 — 곧장 역 알림 시작") {
                        Jeulgyeo.shared.sseum(mok)
                        AnnaeEngine.shared.jihacheolGagi(mok, g)
                        JihacheolEngine.shared.tatda(jadong: false)
                        GilGil.shared.cheotHwamyeon()
                    }
                    .buttonStyle(KeunDanchu())
                    // 2.92.0 (261017-I46, 이사장님 승인 2026-10-17) 다음 열차가 몇 분 뒤에 오는지(웹 길눈에서 옮김)
                    Button(daeumYeolcha.isEmpty ? "다음 열차 알아보기" : "\(daeumYeolcha) 다시 알아보기") { yeolchaBoda(g, malHagi: true) }
                        .buttonStyle(KeunDanchu())
                    // 2.502.0 (261206, 이사장님 승인 2026-12-06) 가까운 역 역무원에게 전화 — 여쭙고 네면 겁니다
                    Button("가까운 역 역무원에게 전화") { MalHagi.shared.yeokMutgi() }
                        .buttonStyle(KeunDanchu())
                } else {
                    Button("\(kkadak) — 걸어가기로 안내 시작") {
                        AnnaeEngine.shared.georeoGagi(mok)
                        GilGil.shared.cheotHwamyeon()
                    }
                    .buttonStyle(KeunDanchu())
                    Button("다시 찾기") { chatgi() }
                        .buttonStyle(KeunDanchu())
                }
            }
            .padding()
        }
        .sokHwamyeon("지하철로 가기")   // 2.79.0 (261015-I33, 이사장님 승인 2026-10-15 「1」) 안드로이드와 같은 제목
        .task { if gil == nil && chatneunJung { chatgi() } }
    }

    private func chatgi() {
        chatneunJung = true
        Task {
            let (g, k) = await JihacheolEngine.gilChatgi(mok)
            await MainActor.run {
                gil = g
                kkadak = k == JihacheolEngine.tanYeokMureum ? JihacheolEngine.tanYeokMal : k   // 2.105.0 (261024-I59)
                chatneunJung = false
                if let g = g { yeolchaBoda(g, malHagi: false) }
            }
        }
    }

    private func yeolchaBoda(_ g: JihaGil, malHagi: Bool) {
        Task {
            let m = await JihacheolEngine.daeumYeolchaMal(g)
            await MainActor.run {
                daeumYeolcha = m ?? ""
                if malHagi { SoriEngine.shared.mal(m ?? "지금은 열차 도착 정보를 받지 못했습니다. 서울 지하철만 알려 드릴 수 있습니다.") }
            }
        }
    }
}
