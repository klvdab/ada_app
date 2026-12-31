// 설정 탭에 더한 것 — 앱 2.9.0 (빌드 260928-11), 이사장님 승인(가1·나1).
// 알림(공지), 현 위치정보 말할 내용, 흔들면 자리 번호, 여기서 점검, 내 서류 보관함(콜 등록).
import SwiftUI
import UIKit
import PhotosUI
import Speech
import AVFoundation
import UserNotifications

// MARK: 알림

struct GongjiView: View {
    @ObservedObject private var e = GongjiEngine.shared
    @State private var heorakMal = ""
    @State private var heorakEop = false   // 2.507.0
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("길눈을 만드는 곳에서 드리는 알림입니다.").font(.body)
                if e.mok.isEmpty {
                    Text(e.batneunJung ? "알림을 받아 오는 중입니다." : (e.mot ? "알림을 받아 오지 못했습니다. 신호를 확인해 주십시오." : "지금 올라온 알림이 없습니다."))
                        .font(.title3)
                        .accessibilityFocused($chojeom)
                } else {
                    Mokrok5(e.mok) { g in
                        NavigationLink { GongjiBonView(g: g) } label: {
                            Text(g.julMal + (e.ilgeotna(g) ? "" : " · 새 알림"))
                        }
                        .buttonStyle(KeunDanchu())
                    }
                    .id(e.mok.first?.id ?? "")
                }
                Button("긴급 공지를 폰 알림으로 받기 — 길눈이 켜져 있는 동안") {
                    GongjiEngine.heorakMutgi { ok in
                        heorakMal = ok ? "폰 알림을 켰습니다. 길눈이 켜져 있는 동안 긴급 공지가 오면 폰 알림으로 알려 드립니다."
                                       : "폰 알림이 꺼져 있습니다. 아래 알림 허락 켜러 설정 열기를 누르십시오."
                        heorakEop = !ok
                        SoriEngine.shared.mal(heorakMal)
                    }
                }
                .buttonStyle(KeunDanchu())
                if !heorakMal.isEmpty { Text(heorakMal).font(.body) }
                if heorakEop {
                    Button("알림 허락 켜러 설정 열기") { SeoljeongDanyeo.shared.yeolgi(.allim, "seol.allim") }
                        .buttonStyle(KeunDanchu()).danyeoJari("seol.allim")
                }
            }
            .padding()
        }
        .sokHwamyeon("알림")
        .onAppear {
            e.batgi()
            chojeom = false   // 2.12.1 매번 첫 줄로
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { chojeom = true }
        }
    }
}

struct GongjiBonView: View {
    let g: Gongji
    @Environment(\.dismiss) private var dismiss
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text((g.gingeup ? "긴급 공지 · " : "") + g.jemok)
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($chojeom)
                if !g.nalMal.isEmpty { Text(g.nalMal).font(.footnote) }
                ForEach(Array(g.naeyong.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.enumerated()), id: \.offset) { _, p in
                    Text(p).font(.title3)
                }
                // 2.503.0 (261209, 이사장님 승인 「1」) 모임·행사 공지에 붙은 점지도 — 그 자리에서 바로 따라 걷기
                if !g.jeom.isEmpty {
                    Button("이 길 따라 걷기 — " + (g.jeomIreum.isEmpty ? "공지에 붙은 점지도" : g.jeomIreum)) { GongjiEngine.jeomGeotgi(g) }
                        .buttonStyle(KeunDanchu())
                }
                Button("알림 목록으로") { dismiss() }.buttonStyle(KeunDanchu())
            }
            .padding()
        }
        .sokHwamyeon("알림")
        .onAppear {
            GongjiEngine.shared.ilgeumPyosi(g)
            chojeom = false   // 2.12.1 매번 첫 줄로
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { chojeom = true }
        }
    }
}

/// 길 찾기 첫 화면 맨 위 — 읽지 않은 긴급 공지(안내와 단추를 한 자리에)
struct GingeupGongjiJul: View {
    @ObservedObject private var e = GongjiEngine.shared
    var body: some View {
        if let g = e.gingeupSae {
            Button("긴급 공지 — \(g.jemok). 두드리면 읽어 드리고 내립니다") {
                // 2.12.0 길눈 말소리를 꺼 두셨어도 긴급 공지는 보이스오버로 읽어 드림
                let t = "긴급 공지. \(g.jemok). \(g.naeyong)"
                if Seoljeong.shared.malKyeojim { SoriEngine.shared.mal(t) } else { UIAccessibility.post(notification: .announcement, argument: t) }
                e.ilgeumPyosi(g)
            }
            .buttonStyle(KeunDanchu())
        }
    }
}

// MARK: 말하기 설정 — 얼마나, 무엇을 말할지(웹 길눈과 같은 이름과 기본값)

struct MalSeolDeoView: View {
    @ObservedObject private var s = Seoljeong.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button("얼마나 자세히 — 지금 \(Seoljeong.sangIreum[max(0, min(2, s.malSang))]) (누르면 바뀝니다)") {
                s.malSang = s.malSang >= 2 ? 1 : (s.malSang == 1 ? 0 : 2)
                SoriEngine.shared.mal("이제 \(Seoljeong.sangIreum[s.malSang])로 말씀드립니다.")
            }
            .buttonStyle(KeunDanchu())
            Button("꺾이는 곳 알리기 — " + (s.kkeokOn ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.kkeokOn.toggle()
                SoriEngine.shared.mal(s.kkeokOn ? "꺾이는 곳을 알려 드립니다." : "꺾이는 곳을 알리지 않습니다.")
            }
            .buttonStyle(KeunDanchu())
            Button("몇 초 앞에서 알릴지 — 지금 \(s.kkeokCho)초 (누르면 바뀝니다)") {
                s.kkeokCho = s.kkeokCho == 5 ? 8 : (s.kkeokCho == 8 ? 12 : 5)
                SoriEngine.shared.mal("\(s.kkeokCho)초 앞에서 알려 드립니다. 걸으실 때는 \(Int((Double(s.kkeokCho) * 1.3).rounded()))미터쯤 앞입니다.")
            }
            .buttonStyle(KeunDanchu())
            Button("되풀이 사이 시간 — 지금 \(s.doepul)초 (누르면 바뀝니다)") {
                s.doepul = s.doepul == 4 ? 6 : (s.doepul == 6 ? 10 : 4)
                SoriEngine.shared.mal("한 번 말한 뒤 \(s.doepul)초 동안은 다시 말하지 않습니다.")
            }
            .buttonStyle(KeunDanchu())
            // 2.516.18 (할일장 대클 68) 말 길이 — 짧게면 방향 먼저(「3시로」), 큰 눈 해설도 「3시 컵. 9시 문」처럼
            Button("말 길이 — 지금 \(["", "짧게", "보통", "자세히"][min(3, max(1, s.malGili))]) (누르면 바뀝니다)") {
                MalHagi.malGiliJeong(s.malGili >= 3 ? 1 : s.malGili + 1)
                SoriEngine.shared.mal(MalHagi.malGiliMal(s.malGili))
            }
            .buttonStyle(KeunDanchu())
            // 2.56.0 차 안 안내 정도(웹 길눈 0.84.0과 같음) — 바른 길로 가는지 알림과 내리는 곳 안내는 간단에서도 나옴
            Button("차 안 안내 정도 — 지금 \(ChaMat.ireum[min(3, max(1, s.chaJeongdo))]) (누르면 바뀝니다)") {
                s.chaJeongdo = s.chaJeongdo >= 3 ? 1 : s.chaJeongdo + 1
                switch s.chaJeongdo {
                case 1: SoriEngine.shared.mal("차 안 안내를 간단히 합니다. 남은 거리, 길에서 벗어났을 때, 내리는 곳만 말씀드립니다.")
                case 2: SoriEngine.shared.mal("차 안 안내를 보통으로 합니다. 마지막 꺾는 곳과 목적지에서 멀어질 때도 말씀드립니다.")
                default: SoriEngine.shared.mal("차 안 안내를 자세히 합니다. 꺾는 곳마다, 길대로 가는지, 오래 서 있을 때도 말씀드립니다.")
                }
            }
            .buttonStyle(KeunDanchu())
            Button("지나는 곳 안내 — " + (s.gilOn ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.gilOn.toggle()
                SoriEngine.shared.mal(s.gilOn ? "지나는 길을 알려 드립니다." : "지나는 길을 알리지 않습니다.")
            }
            .buttonStyle(KeunDanchu())
            // 2.123.0 (261101-I77, 이사장님 지시 2026-11-01) 지도 알림 — 차·버스·기차·지하철 안에서 다리·건너는 강·휴게소·나들목·요금소·고장 경계
            Button("지도 알림 — " + (s.jidoOn ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.jidoOn.toggle()
                SoriEngine.shared.mal(s.jidoOn ? "차나 기차를 타고 가실 때 다리, 건너는 강, 휴게소, 나들목, 요금소, 들어서는 고장을 알려 드립니다." : "지도 알림을 하지 않습니다. 터널 알림은 그대로 나옵니다.")
                if !s.jidoOn { JidoAllim.shared.kkeut() }
            }
            .buttonStyle(KeunDanchu())
            // 2.132.0 (261121-I86, 이사장님 승인 2026-11-21 「1,2,3」) 드라이빙 모드 — 차로 가실 때 갈 길을 미리, 다른 길과 견주어
            Button("드라이빙 모드 — " + (!GineungPan.shared.kyeojim("deuraibing") ? "협회에서 잠시 쉬게 해 두었습니다" : s.deuraibing ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                guard GineungPan.shared.doena("deuraibing") else { return }   // 2.515.0 빌드 8
                s.deuraibing.toggle()
                SoriEngine.shared.mal(s.deuraibing ? "드라이빙 모드를 켭니다. 차로 가는 길 안내가 시작되면 지나는 큰길과 다리, 걸리는 시간을 미리 들려 드리고, 더 빠르거나 짧은 길이 있으면 함께 알려 드립니다." : "드라이빙 모드를 끕니다. 길 미리 들려 줘, 다른 길 알려 줘라고 말씀하시면 언제든 들려 드립니다.")
            }
            .buttonStyle(KeunDanchu())
            // 2.123.0 (261102, 이사장님 승인 「1」) 지나는 교차로 이름 — 공식 이름이 있는 교차로만
            Button("지나는 교차로 알림 — " + (s.gyoJinaOn ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.gyoJinaOn.toggle()
                SoriEngine.shared.mal(s.gyoJinaOn ? "차 안에서 이름 있는 교차로를 지나면 그 이름과 다음 교차로를 알려 드립니다. 지도 알림이 켜져 있어야 합니다." : "지나는 교차로를 알리지 않습니다. 멈췄을 때 교차로 이름은 그대로 알려 드립니다.")
            }
            .buttonStyle(KeunDanchu())
            // 2.123.0 걸을 때 지도 알림(시험 중, 처음 꺼짐)
            Button("걸을 때 지도 알림(시험 중) — " + (s.jidoGeotOn ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.jidoGeotOn.toggle()
                SoriEngine.shared.mal(s.jidoGeotOn ? "걸으실 때 계단, 육교, 지하도, 경사로, 보도 없는 길, 횡단보도, 엘리베이터, 지하철 출입구, 화장실, 버스 정류장, 건물 출입구를 알려 드립니다. 시험 중이라 틀린 곳이 있을 수 있습니다." : "걸을 때 지도 알림을 하지 않습니다.")
                if !s.jidoGeotOn { JidoGeot.shared.kkeut() }
            }
            .buttonStyle(KeunDanchu())
            Button("차 안에서 지나는 곳 말하는 간격 — 지금 \(s.gilGap)초 (누르면 바뀝니다)") {
                s.gilGap = s.gilGap == 30 ? 60 : (s.gilGap == 60 ? 120 : 30)
                SoriEngine.shared.mal("\(s.gilGap)초에 한 번까지 지금 달리는 길을 말씀드립니다.")
            }
            .buttonStyle(KeunDanchu())
            // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 배 안 지금 자리 간격
            Button("배 안에서 지금 자리 말하는 간격 — " + (s.baeGap == 0 ? "꺼져 있음" : "지금 \(s.baeGap)분") + " (누르면 바뀝니다)") {
                s.baeGap = s.baeGap == 10 ? 20 : (s.baeGap == 20 ? 30 : (s.baeGap == 30 ? 0 : (s.baeGap == 0 ? 5 : 10)))
                SoriEngine.shared.mal(s.baeGap == 0 ? "배 안에서 지금 자리는 섬이나 등대를 지날 때와 물으실 때만 말씀드립니다." : "배 안에서 \(s.baeGap)분에 한 번 지금 자리를 말씀드립니다.")
            }
            .buttonStyle(KeunDanchu())
            // 2.25.0 차 안 간판 알림
            Button("차 안 간판 알림 — " + (s.ganpanOn ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.ganpanOn.toggle()
                SoriEngine.shared.mal(s.ganpanOn ? "달릴 때 지나는 가게와 건물을 시계 방향으로 알려 드립니다." : "지나는 가게와 건물을 알리지 않습니다.")
            }
            .buttonStyle(KeunDanchu())
            Button("서 있을 때 창밖 간판 읽기(카메라) — " + (s.ganpanKamera ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.ganpanKamera.toggle()
                SoriEngine.shared.mal(s.ganpanKamera ? "차가 서 있거나 천천히 갈 때 카메라로 창밖 간판을 읽어 드립니다. 폰 뒤쪽 카메라를 창밖으로 향해 주십시오." : "창밖 간판을 카메라로 읽지 않습니다.")
            }
            .buttonStyle(KeunDanchu())
            Button("말 자르고 새로 말하기 — " + (s.malJaru ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.malJaru.toggle()
                SoriEngine.shared.mal(s.malJaru ? "새 안내가 하던 말을 끊고 바로 나옵니다." : "하던 말을 다 마친 뒤에 새 안내가 나옵니다.")
            }
            .buttonStyle(KeunDanchu())
            Button("걸을 때 확신음 — " + (s.hwaksinEum ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                s.hwaksinEum.toggle()
                if s.hwaksinEum { SoriEngine.shared.sori(.hwaksin) }
                SoriEngine.shared.mal(s.hwaksinEum ? "확신음을 켭니다. 제대로 가고 계시면 짧은 맑은 소리가 납니다." : "확신음을 끕니다. 방향이 틀어졌을 때의 말은 그대로 나옵니다.")
            }
            .buttonStyle(KeunDanchu())
            // 2.10.0 점지도 따라 걷기 — "제대로 가고 있습니다"를 몇 미터마다
            Button("제대로 가고 있다는 말 — 점지도에서 \(s.hwaksinGan)미터마다 (누르면 바뀝니다)") {
                s.hwaksinGan = s.hwaksinGan == 5 ? 10 : (s.hwaksinGan == 10 ? 20 : 5)
                SoriEngine.shared.mal("점지도를 따라 걸으실 때 \(s.hwaksinGan)미터마다 제대로 가고 있다고 말씀드립니다.")
            }
            .buttonStyle(KeunDanchu())
            Button("지금 설정으로 들어 보기") {
                let m: String
                switch s.malSang {
                case 0: m = "사거리 백삼십 미터. 두 시 방향 왕산로."
                case 1: m = "백삼십 미터 앞 사거리. 곧장 다산로. 두 시 방향 왕산로, 열 시 방향 정릉천동로."
                default: m = "백삼십 미터 앞이 사거리입니다. 곧장 가면 다산로입니다. 두 시 방향은 왕산로, 열 시 방향은 정릉천동로입니다."
                }
                SoriEngine.shared.mal("이렇게 들으십니다. " + m)
            }
            .buttonStyle(KeunDanchu())
        }
    }
}

// MARK: 현 위치정보 말할 내용

struct JariSeoljeongView: View {
    @ObservedObject private var s = Seoljeong.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("지금 내 자리 듣기에서 무엇을 말할지 정합니다.").font(.body)
                jul("도로명주소 말하기", $s.jariJuso)
                jul("가까운 곳 이름 말하기", $s.jariGot)
                jul("지번주소 말하기", $s.jariJibeon)
                jul("국가지점번호 말하기", $s.jariJijeom)
                jul("위성 오차 말하기", $s.jariOcha)
                Button("지금 설정으로 내 자리 듣기") { AnnaeEngine.shared.jigeumJari() }.buttonStyle(KeunDanchu())
                Text("도심에서는 위성 오차가 5미터에서 20미터쯤 됩니다. 건물 이름이 옆 건물로 나올 수 있어 오차를 함께 말씀드립니다.").font(.body)
            }
            .padding()
        }
        .sokHwamyeon("현 위치정보 말할 내용")
    }

    private func jul(_ ireum: String, _ b: Binding<Bool>) -> some View {
        Button("\(ireum) — " + (b.wrappedValue ? "켜짐 (누르면 끕니다)" : "꺼짐 (누르면 켭니다)")) {
            b.wrappedValue.toggle()
            SoriEngine.shared.mal(ireum + "를 " + (b.wrappedValue ? "켰습니다." : "껐습니다."))
        }
        .buttonStyle(KeunDanchu())
    }
}

// MARK: 흔들면

struct HeundeulView: View {
    @ObservedObject private var s = Seoljeong.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button("폰 흔들기 — " + (s.heundeulKyeojim ? "켜져 있음 (누르면 끕니다)" : "꺼져 있음 (누르면 켭니다)")) {
                    s.heundeulKyeojim.toggle()
                    SoriEngine.shared.mal(s.heundeulKyeojim ? "폰을 세게 두 번 흔드시면 \(s.heundeulIl == "jari" ? "지금 자리 번호를 말씀드립니다" : "보아드림 서비스가 열립니다")."
                                                            : "폰 흔들기를 껐습니다.")
                }
                .buttonStyle(KeunDanchu())
                Button("흔들면 하는 일 — 지금은 " + (s.heundeulIl == "jari" ? "내 자리 번호 말하기" : "보아드림 서비스 열기") + " (누르면 바뀝니다)") {
                    s.heundeulIl = s.heundeulIl == "jari" ? "gingeup" : "jari"
                    SoriEngine.shared.mal(s.heundeulIl == "jari" ? "폰을 세게 흔드시면 지금 자리의 국가지점번호를 말해 드립니다."
                                                                 : "폰을 세게 흔드시면 보아드림 서비스가 곧바로 열립니다.")
                }
                .buttonStyle(KeunDanchu())
                Button("지금 자리 번호 듣기") { Heundeul.jariBeonhoMal() }.buttonStyle(KeunDanchu())
                Text("국가지점번호는 산과 강과 바닷가처럼 도로명주소가 없는 곳에서 119가 쓰는 위치 번호입니다. 폰이 스스로 셈하므로 통신이 끊겨도 됩니다. 걷다가 한 번 튀는 것은 흔들기로 치지 않고, 세게 두 번 흔드셔야 합니다.")
                    .font(.body)
            }
            .padding()
        }
        .sokHwamyeon("흔들면 자리 번호")
    }
}

// MARK: 여기서 점검

struct YeogiJeomgeomView: View {
    @State private var jul: [String] = []
    @State private var doneun = false
    @State private var kkeutna = false
    @State private var bonaen = ""
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("아래 단추를 한 번 누르시면 지금 이 자리에서 길눈이 제대로 도는지 하나하나 살펴 읽어 드립니다.").font(.body)
                Button(doneun ? "점검하는 중입니다" : "점검 시작") { Task { await jeomgeom() } }
                    .buttonStyle(KeunDanchu())
                if kkeutna {
                    Button("점검 결과 클에게 보내기") { Task { await bonaegi() } }.buttonStyle(KeunDanchu())
                    if !bonaen.isEmpty { Text(bonaen).font(.body) }
                }
                ForEach(Array(jul.enumerated()), id: \.offset) { i, t in
                    if i == jul.count - 1 && kkeutna {
                        Text(t).font(.title3).accessibilityFocused($chojeom)
                    } else {
                        Text(t).font(.body)
                    }
                }
            }
            .padding()
        }
        .sokHwamyeon("여기서 점검")
    }

    @MainActor private func jeogi(_ t: String) { jul.append(t) }

    private func seobeo(_ pail: String, _ q: [(String, String)], _ ireum: String) async -> String {
        let t0 = Date()
        guard let j = await Nas.get(pail, q) else { return ireum + " 닿지 않음" }
        if (j["ok"] as? Bool) == false { return ireum + " 실패, " + ((j["error"] as? String) ?? "까닭 모름") }
        return ireum + " 정상, \(Int(Date().timeIntervalSince(t0) * 1000))밀리초"
    }

    private func jeomgeom() async {
        guard !doneun else { return }
        await MainActor.run { doneun = true; kkeutna = false; jul = []; bonaen = "" }
        SoriEngine.shared.mal("점검을 시작합니다.", .jeongbo)
        await jeogi("길눈 \(Pan.pan)판, 빌드 \(Pan.bild)")
        await jeogi(Tongsin.shared.yeongyeol ? "인터넷 연결됨" : "인터넷이 끊겨 있습니다")
        let w = WichiEngine.shared.jigeum
        if let w = w {
            await jeogi("위치 잡힘, 오차 약 \(Int(w.ochae))미터" + (w.georeumChu ? ", 위성이 흐려 걸음으로 이어 셈하는 중" : ""))
        } else {
            await jeogi("위치를 아직 잡지 못했습니다. 하늘이 트인 곳으로 나가 보십시오")
        }
        let la = String(format: "%.6f", w?.lat ?? 37.5665), lo = String(format: "%.6f", w?.lon ?? 126.9780)
        await jeogi(await seobeo("jeom.php", [("a", "jimyeong"), ("lat", la), ("lon", lo)], "지금 자리 이름"))
        await jeogi(await seobeo("jeom.php", [("a", "jangso"), ("q", "서울역"), ("lat", la), ("lon", lo)], "목적지 찾기"))
        await jeogi(await seobeo("jeom.php", [("a", "find"), ("lat", la), ("lon", lo)], "가까운 점지도"))
        await jeogi(await seobeo("jic.php", [("a", "yeok"), ("lat", la), ("lon", lo)], "지하철 역 찾기"))
        await jeogi(await seobeo("dulle.php", [("a", "yakguk"), ("lat", la), ("lon", lo)], "둘레 찾기"))
        await jeogi(await seobeo("gabolgot.php", [("a", "gabol"), ("lat", la), ("lon", lo)], "가 볼 곳"))
        let malOk = SFSpeechRecognizer.authorizationStatus() == .authorized && AVAudioSession.sharedInstance().recordPermission == .granted
        await jeogi(malOk ? "말로 하기 허락 받음" : "말로 하기 허락이 없습니다. 말로 하기를 한 번 두드려 허락해 주십시오")
        await jeogi(Seoljeong.shared.malKyeojim ? "길눈 말소리 켜짐" : "길눈 말소리가 꺼져 있습니다. 경고 부저와 청하신 일의 대답만 들립니다")
        let an = await UNUserNotificationCenter.current().notificationSettings()
        await jeogi(an.authorizationStatus == .authorized ? "폰 알림 허락 받음" : "폰 알림 허락이 없습니다. 알림 화면에서 켜실 수 있습니다")
        let mot = await MainActor.run { jul.filter { $0.contains("막힘") || $0.contains("실패") || $0.contains("닿지") || $0.contains("없습니다") || $0.contains("끊겨") || $0.contains("못") } }
        let kkeut = mot.isEmpty ? "점검 끝. 모두 정상입니다." : "점검 끝. 걸린 곳이 \(mot.count)군데입니다. " + mot.joined(separator: ". ")
        await jeogi(kkeut)
        SoriEngine.shared.mal(kkeut)
        Girok.shared.namgi("yeogi_jeomgeom", ["mot": mot.count])
        await MainActor.run {
            doneun = false
            kkeutna = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { chojeom = true }
        }
    }

    private func bonaegi() async {
        let j = await Nas.postJson("jeomgeom.php", [("a", "put")], ["jul": jul, "gigi": "길눈 앱 \(Pan.pan) (\(Pan.bild)) iOS \(UIDevice.current.systemVersion)", "jjok": "app"])
        await MainActor.run {
            bonaen = j != nil ? "보냈습니다. 클이 나스에서 그대로 읽습니다." : "보내지 못했습니다. 신호를 확인해 주십시오."
            SoriEngine.shared.mal(bonaen)
        }
    }
}

// MARK: 내 서류 보관함 — 복지카드와 신분증, 콜 등록

struct SajinGoreugi: UIViewControllerRepresentable {
    let kkeut: (UIImage?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(kkeut) }
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var c = PHPickerConfiguration()
        c.filter = .images
        c.selectionLimit = 1
        let p = PHPickerViewController(configuration: c)
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}
    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let kkeut: (UIImage?) -> Void
        init(_ k: @escaping (UIImage?) -> Void) { kkeut = k }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let p = results.first?.itemProvider, p.canLoadObject(ofClass: UIImage.self) else { kkeut(nil); return }
            p.loadObject(ofClass: UIImage.self) { o, _ in
                DispatchQueue.main.async { self.kkeut(o as? UIImage) }
            }
        }
    }
}

struct SeoryuhamView: View {
    @State private var goreun = Seoryuham.jongryu[0].0
    @State private var kamera = false
    @State private var sajinham = false
    @State private var gaeng = 0
    @State private var jeok: [String: String] = [:]
    @State private var hoe: [String: String] = [:]
    @State private var jiulGeot: String?
    @State private var butin = ""
    @State private var damgiPyeol = false
    @State private var payPyeol = false   // 2.516.14 할일장 52
    @State private var ireumPyeol = false
    @State private var butinDeul: [String: String] = [:]
    @State private var dwiMureum: String?      // 2.516.14 앞면을 담은 뒤 「뒷면을 찍으시겠습니까」
    @State private var bakkuMureum: String?    // 2.516.14 이미 담긴 서류를 다시 찍을 때 먼저 여쭘

    private var kolDeul: [KolBeonho] { MalSajeon.shared.kolDeul() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("여기에 담긴 것은 이 폰 안에만 있습니다. 서버로 올라가지 않고 아이클라우드 백업에도 넣지 않습니다. 폰을 바꾸시면 다시 담으셔야 합니다.")
                    .font(.body)
                DisclosureGroup("복지콜·교통약자 콜 번호 펼치기 — 지금 계신 지역") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(MalSajeon.shared.kolJiyeokMal()).font(.body)
                        ForEach(Array(kolDeul.enumerated()), id: \.offset) { _, k in
                            Button("\(k.ireum) 전화 걸기" + (k.bigo.isEmpty ? "" : " — \(k.bigo)")) {
                                if let u = URL(string: "tel:" + k.jeonhwa) { UIApplication.shared.open(u) }
                            }
                            .buttonStyle(KeunDanchu())
                        }
                        Text("가입할 때 서류를 내라고 하면 아래 담아 둔 서류에서 보내기를 누르십시오. 문자나 메일로 보내는 창이 열리고 받는 곳은 직접 고르십니다.")
                            .font(.body)
                    }
                }
                .font(.title3)
                Text("담아 둔 서류").font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
                let damgin = Seoryuham.jongryu.filter { Seoryuham.itna($0.0) }
                if damgin.isEmpty {
                    Text("아직 담아 둔 서류가 없습니다.").font(.body)
                } else {
                    // 2.515.0 빌드 5 (261222-I141) 크게 보여 주기 — 남에게 보여 줄 때 화면 가득, 가장 밝게. 말로는 「복지카드 보여 줘」
                    Text("남에게 보여 주실 때는 크게 보여 주기를 누르시거나, 길눈에게 복지카드 보여 줘, 주민등록증 보여 줘처럼 말씀하십시오.").font(.body)
                    ForEach(SeoryuBoyeogi.damgin) { j in
                        Button("\(j.ireum) 크게 보여 주기") { SeoryuBoyeogi.shared.boyeo(j) }
                            .buttonStyle(KeunDanchu())
                    }
                    ForEach(damgin, id: \.0) { x in
                        ShareLink(item: Seoryuham.pail(x.0), preview: SharePreview(Seoryuham.ireum(x.0))) {
                            Text("\(Seoryuham.ireum(x.0)) 보내기")
                        }
                        .buttonStyle(KeunDanchu())
                        .accessibilityAction(named: "이 서류 빼기") { jiulGeot = x.0 }
                        .contextMenu { Button("이 서류 빼기") { jiulGeot = x.0 } }
                    }
                    if damgin.count > 1 {
                        ShareLink(items: damgin.map { Seoryuham.pail($0.0) }) { Text("담아 둔 서류 모두 보내기") }
                            .buttonStyle(KeunDanchu())
                    }
                }
                // 2.516.14 할일장 47 (이사장님 12-28 15시 36분 「뒷면을 찍는 기능이 나타나질 않네」) 고르기 메뉴 대신 서류마다 찍기 단추 —
                //   담김·아직 없음을 함께 읽고, 앞면을 담으면 뒷면으로 이어 가며, 담은 뒤에도 펼친 칸이 접히지 않음
                DisclosureGroup("서류 담기 펼치기 — 서류마다 찍기", isExpanded: $damgiPyeol) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("찍을 서류를 누르십시오. 길눈이 서류가 화면에 맞는지 소리로 알려 드리고, 맞으면 저절로 찍습니다. 이미 찍어 둔 사진에서 고르시려면 서류 이름에서 위아래로 쓸어 사진에서 고르기를 고르십시오.").font(.body)
                        ForEach(Seoryuham.jongryu, id: \.0) { x in
                            let it = Seoryuham.itna(x.0)
                            Button("\(Seoryuham.ireum(x.0)) 찍기 — \(it ? "담김" : "아직 없음")") { jjikgiMureum(x.0) }
                                .buttonStyle(KeunDanchu())
                                .accessibilityAction(named: "사진에서 고르기") { goreun = x.0; sajinham = true }
                                .contextMenu { Button("사진에서 고르기") { goreun = x.0; sajinham = true } }
                        }
                        // 그 밖의 서류에는 이름을 붙임 — 그 이름으로 「국가유공자증 보여 줘」처럼 부름
                        DisclosureGroup("그 밖의 서류 이름 붙이기 펼치기", isExpanded: $ireumPyeol) {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(["geubak", "geubak2", "geubak3"], id: \.self) { k in
                                    TextField("\(Seoryuham.jongryu.first { $0.0 == k }?.1 ?? "그 밖의 서류") 이름 (예: 국가유공자증)", text: Binding(get: { butinDeul[k] ?? Seoryuham.butinIreum(k) }, set: { butinDeul[k] = $0 }))
                                        .textFieldStyle(.roundedBorder).font(.title3)
                                    Button("\(Seoryuham.jongryu.first { $0.0 == k }?.1 ?? "그 밖의 서류") 이름 붙이기") {
                                        let v = (butinDeul[k] ?? Seoryuham.butinIreum(k)).trimmingCharacters(in: .whitespaces)
                                        Seoryuham.ireumButigi(k, v)
                                        SoriEngine.shared.mal(v.isEmpty ? "이름을 지웠습니다." : "\(v) 이름을 붙였습니다. \(v) 보여 줘라고 하시면 크게 띄워 드립니다.")
                                        gaeng += 1
                                    }
                                    .buttonStyle(KeunDanchu())
                                }
                            }
                        }
                        .font(.title3)
                    }
                }
                .font(.title3)
                DisclosureGroup("적어 두기 펼치기 — 이름, 생년월일, 연락처, 주소") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("가입신청서에 늘 적게 되는 것들입니다. 한 번 적어 두시면 다음부터 다시 적지 않으셔도 됩니다.").font(.body)
                        ForEach(Seoryuham.jeokgi, id: \.0) { x in
                            TextField(x.1, text: Binding(get: { jeok[x.0] ?? "" }, set: { jeok[x.0] = $0 }))
                                .textFieldStyle(.roundedBorder)
                                .font(.title3)
                        }
                        Button("적은 것 담기") {
                            for (k, _) in Seoryuham.jeokgi { Seoryuham.jeokgi(k, (jeok[k] ?? "").trimmingCharacters(in: .whitespaces)) }
                            SoriEngine.shared.mal("적은 것을 담았습니다. 이 폰 안에만 있습니다.")
                            gaeng += 1
                        }
                        .buttonStyle(KeunDanchu())
                        // 2.516.14 할일장 51 예매 때 쓰는 두 가지 — 한 번 정해 두시면 예매마다 묻지 않음
                        Button("예매 때 광고·알림 받기 — 지금 \(Seoryuham.gwanggoBatgi ? "받음" : "받지 않음") (누르면 바뀝니다)") {
                            Seoryuham.gwanggoBatgi.toggle(); gaeng += 1
                            SoriEngine.shared.mal(Seoryuham.gwanggoBatgi ? "예매 때 광고와 알림을 받는 것으로 바꿨습니다." : "예매 때 광고와 알림을 받지 않는 것으로 바꿨습니다.")
                        }
                        .buttonStyle(KeunDanchu())
                        Button("예매 방식 — 지금 \(Seoryuham.hanaSsikGoreugi ? "하나씩 고르기" : "일사천리, 결제 화면에서만 멈춤") (누르면 바뀝니다)") {
                            Seoryuham.hanaSsikGoreugi.toggle(); gaeng += 1
                            SoriEngine.shared.mal(Seoryuham.hanaSsikGoreugi ? "예매 때 할인, 약관, 광고, 마지막 확인을 하나씩 여쭙는 것으로 바꿨습니다." : "예매 때 적어 두신 대로 일사천리로 하고 결제 화면에서만 멈추는 것으로 바꿨습니다.")
                        }
                        .buttonStyle(KeunDanchu())
                        if !Seoryuham.jeokeunGeul.isEmpty {
                            ShareLink(item: Seoryuham.jeokeunGeul) { Text("적어 둔 것 보내기") }.buttonStyle(KeunDanchu())
                        }
                    }
                }
                .font(.title3)
                JungyoBeonhoKan()   // 2.515.0 빌드 5 주민등록번호·복지카드 번호·결제 카드 — 얼굴 인식이나 폰 암호로 엶
                // 2.516.14 할일장 52 예매 결제 수단 — 카드는 위 결제 카드에 적어 두신 것(세 장까지), 페이는 쓰시는 것만 여기서 고름
                DisclosureGroup("예매 결제 수단 펼치기 — 카드와 페이", isExpanded: $payPyeol) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("예매하다 결제 화면에 닿으면 길눈이 여기 등록하신 카드와 페이 가운데 무엇으로 할지 여쭙니다. 신한카드로, 카카오페이로처럼 말로 고르셔도 됩니다. 카드는 위의 중요 번호 적어 두기, 결제 카드에 적어 두신 것 가운데 세 장까지 씁니다. 카드를 고르시면 얼굴이나 지문으로 본인 확인을 한 뒤 정해 둔 결제 화면에서만 카드 칸을 채우고, 결제 단추는 직접 누르십니다. 카드 번호는 이 폰 안에만 있습니다. 카드 번호를 외우지 못하시면 위의 중요 번호 적어 두기에서 카드 찍어서 넣기를 쓰십시오. 페이는 적을 정보가 없습니다. 아래에서 쓰시는 페이만 씀으로 바꾸시면 등록이 끝나고, 결제할 때는 늘 하시던 대로 그 페이 앱에서 얼굴로 승인하시면 됩니다.").font(.body)
                        Text("등록된 카드: " + (GyeoljeSudan.kadeu.isEmpty ? "없음" : GyeoljeSudan.kadeu.map { GyeoljeSudan.kadeuIreum($0) }.joined(separator: ", "))).font(.body)
                        ForEach(GyeoljeSudan.payMok, id: \.self) { n in
                            let it = GyeoljeSudan.pay.contains(n)
                            Button("\(n) — \(it ? "씀" : "안 씀") (누르면 바뀝니다)") {
                                var l = GyeoljeSudan.pay
                                if it { l.removeAll { $0 == n } } else { l.append(n) }
                                GyeoljeSudan.pay = l; gaeng += 1
                                SoriEngine.shared.mal(it ? "\(n)를 결제 수단에서 뺐습니다." : "\(n)를 결제 수단에 넣었습니다.")
                            }
                            .buttonStyle(KeunDanchu())
                        }
                    }
                }
                .font(.title3)
                // 2.504.0 (이사장님 12-12 17시 5분) 회원번호 적어 두기 — 예매·전화 때 길눈이 말과 글로 알려 드림
                DisclosureGroup("회원번호 적어 두기 펼치기 — 코레일, 항공사, 버스, 여객선") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("한 번 가입하신 회원번호를 적어 두시면, 길눈에게 「코레일 회원번호 알려 줘」라고 하실 때 말과 글로 알려 드립니다. 전화 예매 때 상담원에게 불러 주실 수 있습니다. 이 폰 안에만 있습니다.").font(.body)
                        ForEach(Seoryuham.hoewon, id: \.0) { x in
                            TextField(x.1, text: Binding(get: { hoe[x.0] ?? "" }, set: { hoe[x.0] = $0 }))
                                .textFieldStyle(.roundedBorder)
                                .font(.title3)
                        }
                        // 2.515.0 빌드 5 회원번호 크게 띄우기 — 보이스오버로 한 글자씩, 네 자리씩
                        ForEach(Seoryuham.hoewon.filter { !Seoryuham.hoewonEun($0.0).isEmpty }, id: \.0) { x in
                            Button("\(x.1) 크게 띄우기") { SeoryuBoyeogi.shared.beonhoBoyeo(BeonhoJul(jemok: x.1, gap: Seoryuham.hoewonEun(x.0))) }
                                .buttonStyle(KeunDanchu())
                        }
                        Button("회원번호 담기") {
                            for (k, _, _) in Seoryuham.hoewon { Seoryuham.hoewonJeokgi(k, (hoe[k] ?? "").trimmingCharacters(in: .whitespaces)) }
                            SoriEngine.shared.mal("회원번호를 담았습니다. 이 폰 안에만 있습니다.")
                            gaeng += 1
                        }
                        .buttonStyle(KeunDanchu())
                    }
                }
                .font(.title3)
            }
            .padding()
            .id(gaeng)
        }
        .sokHwamyeon("내 서류 보관함")
        .onAppear {
            for (k, _) in Seoryuham.jeokgi { jeok[k] = Seoryuham.jeokeun(k) }
            for (k, _, _) in Seoryuham.hoewon { hoe[k] = Seoryuham.hoewonEun(k) }
        }
        .fullScreenCover(isPresented: $kamera) {
            SeoryuJjikgiView(ireum: Seoryuham.ireum(goreun)) { img in   // 2.516.14 할일장 48 찍기 전에 맞추기
                kamera = false
                damgi(img)
            }
        }
        .confirmationDialog(dwiMureum.map { "이제 \(Seoryuham.ireum($0))을 찍으시겠습니까?" } ?? "", isPresented: Binding(get: { dwiMureum != nil }, set: { if !$0 { dwiMureum = nil } }), titleVisibility: .visible) {
            Button("뒷면 찍기") { if let k = dwiMureum { goreun = k; dwiMureum = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { kamera = true } } }
            Button("나중에", role: .cancel) { dwiMureum = nil }
        }
        .confirmationDialog(bakkuMureum.map { "\(Seoryuham.ireum($0))은 이미 담겨 있습니다. 새로 찍어 바꿀까요?" } ?? "", isPresented: Binding(get: { bakkuMureum != nil }, set: { if !$0 { bakkuMureum = nil } }), titleVisibility: .visible) {
            Button("새로 찍어 바꾸기") { if let k = bakkuMureum { goreun = k; bakkuMureum = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { kamera = true } } }
            Button("그만두기", role: .cancel) { bakkuMureum = nil }
        }
        .sheet(isPresented: $sajinham) {
            SajinGoreugi { img in
                sajinham = false
                damgi(img)
            }
        }
        .confirmationDialog("이 서류를 뺄까요?", isPresented: Binding(get: { jiulGeot != nil }, set: { if !$0 { jiulGeot = nil } }), titleVisibility: .visible) {
            Button("빼기", role: .destructive) {
                if let k = jiulGeot { Seoryuham.jiugi(k) }
                jiulGeot = nil
                gaeng += 1
                SoriEngine.shared.mal("서류를 뺐습니다.")
            }
            Button("그만두기", role: .cancel) { jiulGeot = nil }
        }
    }

    /// 2.516.14 서류 찍기 — 카메라가 없으면 알리고, 이미 담긴 것이면 먼저 여쭘
    private func jjikgiMureum(_ k: String) {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { SoriEngine.shared.mal("이 기기에서는 카메라를 쓸 수 없습니다. 사진에서 고르기를 써 주십시오."); return }
        if Seoryuham.itna(k) { bakkuMureum = k; return }
        goreun = k; kamera = true
    }

    private func damgi(_ img: UIImage?) {
        guard let img = img else { return }
        let nm = Seoryuham.ireum(goreun)
        if Seoryuham.damgi(goreun, img) {
            SoriEngine.shared.mal("\(nm)\(MalHagi.eul(nm)) 담았습니다. 이 폰 안에만 있습니다.")
            Girok.shared.namgi("seoryu_damgi", [:])
            // 2.516.14 앞면을 담았고 뒷면이 아직 없으면 바로 이어서
            if goreun.hasSuffix("_ap") {
                let dw = String(goreun.dropLast(3)) + "_dwi"
                if !Seoryuham.itna(dw) { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { dwiMureum = dw } }
            }
        } else {
            SoriEngine.shared.mal("담지 못했습니다. 다시 해 주십시오.")
        }
        gaeng += 1
    }
}
