// LVD 방송 아이폰(듣는 앱) — 시작과 화면 (2.1.0판, 빌드 261016-LI2, 방클, 이사장님 승인 「1」)
// 배프 웹 껍데기(BfbApp)를 속까지 앱으로 새로 지음. 고유 번호 kr.or.ada.bfb 를 그대로 이어 업데이트로 바뀝니다.
// 이사장님 뜻: 듣는 분께는 들을 것만. 방송 방식·공유기 같은 말은 어디에도 보이지 않게.
// 첫 화면(2.2.0): 협회 로고 머리 → 「지금 현장영상해설 듣기」(큰 단추, 커서, 행사장이면 현장 방송·아니면 인터넷 방송) → 상태 한 줄(바뀔 때만 알림)
//   → (인터넷 방송이 여럿이면 고르기) → TV해설방송 듣기 → 다시 듣기 → 「현장영상해설사 도움 요청」(행사장에서) → (처음 한 번) 저절로 들리게 하기 → 새 판 한 줄
//   → 더 보기(방송 알림 받기, 인터넷 방송 목록(2.13.0부터 첫 화면 목록으로), 그 밖에 들을 거리 TV방송·라디오방송, 저절로 듣기, 와이파이, 말소리, 도움말, 새로고침, 업데이트, 판 정보)
// 행사장(행사장 와이파이)이면 앱을 열기만 해도 곧바로 들려 드립니다.
// 2.5.0(빌드 261024-LI7): 듣는 인터넷 방송에 영상이 실려 있으면 상태 한 줄 아래에 「영상으로 보기」(Bogi.swift). 고르기 목록에도 영상이 있는 방송은 영상으로 보기 단추를 함께.
import SwiftUI
import UIKit
import AVFoundation

enum Pan {
    static let PAN = "2.21.0"   // 2.21.0(261231-LI34) 영상으로 보다가 송출 폰이 화질을 바꾸거나 소리만 보내 방을 새로 열면 「끝났습니다」 하지 않고 같은 방송의 새 방으로 따라감(영상이면 이어 보기, 소리만이면 소리로)(새방클, 이사장님 승인 261231 「1」). 2.20.0(261217-LI33) 소리 10% 줄이기(만지면 모든 소리 10%, 남은 말도 10%로 이어 말함)·첫 화면 TV 해설 방송 알림과 바로 듣기(새방클, 이사장님 승인 261217 「네. 모두 승인」). 2.19.0(261216-LI32) 알림장(새방클, 이사장님 승인 261216 「1」). 2.18.0(261216-LI31) 영화해설(폰이 영화 소리를 듣고 해설을 맞춤, 마이크는 영화해설 화면에서만) 첫 화면에 더함. 방송 알림을 문자 대신 아이폰 알림으로 — 더 보기 「방송 알림 받기」를 켜 두면 앱을 닫아도 현장영상해설사가 방송을 열 때 알림(새방클, 이사장님 승인 261215 「1」). 2.17.0(261203-LI30) 행사장 근처 저절로 연결 — LVD 송출 앱이 남긴 행사장 자리 150미터 안이면 「현장영상해설 방송 연결」을 누른 것처럼 붙음, 위치는 폰 안에서만(새방클, 이사장님 승인 261203 「지금 넣자」). 2.16.1(261203-LI29) 261203 이사장님 시험 뒤 — 현장영상해설 방송 연결 단추 한 번으로 행사장 와이파이와 방송 연결(설정 앱으로 보내지 않음), 앱으로 돌아오면 곧바로 다시 찾기, TV방송으로도 돌아가기, 바뀌기·돌아가기 30초 안, 만지면 라디오·TV 소리 줄임, 입장 번호는 그날만, 라디오 기록. 이전 2.16.0"   // 2.16.0(261202-LI28) 261202 앱을 켤 때 조용히(저절로 들은 것이면 대기 음악·되풀이 안내 없이 한 번만), 화면을 만지면 대기 소리 작게(새방클, 이사장님 승인 「1」). 2.15.1(261129-LI27) 영상 화면 「연결이 약합니다」를 사실대로, 「잇다」를 「연결」로, 카메라를 못 쓸 때 「지금은 소리만」(새방클, 이사장님 승인 261129 「1」). 2.15.0(261128-LI26) 첫 화면에 「TV방송 보기」 되살림 — 앱 안 화면의 방송사 막기를 풂, 웹·안드로이드와 같게(새방클, 이사장님 승인 261128 19시 55분 「1」). 2.14.1(261128-LI25) 영상 묶음이 없으면 소리부터, 준비되면 저절로 영상 화면(새방클, 이사장님 승인 261128 「1」). 2.14.0(261126-LI24) 첫 화면에 「라디오와 화면해설방송 듣기」·「아까 듣던 ○○ 다시 듣기」, 라디오를 듣다가 현장영상해설 방송이 열리면 앱 듣기로 돌아와 곧바로 들려 드림(새방클, 이사장님 지시 261126 「웹과 앱을 동일하게」). 2.13.1(261126-LI23) 도움말에 짧은 주소 항목(새방클, 이사장님 승인 261126). 2.13.0(261123-LI22) 해설 소리 따로 줄기를 들음·영상은 10초 여유, 첫 화면에 지금 나가는 인터넷 방송 목록을 늘 두고 누르면 곧바로(영상은 영상 화면으로), 더 보기 인터넷 방송 목록도 첫 화면 목록으로(새방클, 이사장님 승인 261123 「1」). 2.12.3(261116-LI21) 영상이 준비되면 영상 화면을 저절로 엶(새방클, 대표님 지시 261116). 2.12.2(261116-LI20) 인터넷 방송 앞으로 당기기가 10~15초마다 소리를 끊던 것을 고침(15초 넘게 늦은 것이 20초 계속될 때만 한 번 새로 붙음), 빈 목록 되풀이로 화면 다시 그리기 멈춤(새방클, 이사장님 지시 261116). 2.12.1(261115-LI19) 플 와이파이에 붙어 있어도 플에 송출이 10초 넘게 없고 인터넷 방송이 나가고 있으면 인터넷 방송을 들려 드리고, 행사장 해설이 시작되면 현장 방송으로 돌아감(새방클, 이사장님 승인 261115 「1」). 2.12.0(261115-LI18) 끝난 방송(마지막 자료 30초 넘게 끊김)은 목록에서 빼고 남은 하나는 곧바로, 영상 길이 열릴 때만 영상으로 보기(대클, 이사장님 원칙 261115). 2.11.3(261114-LI17) 행사장 밖에서 와이파이 붙어 보기를 2분마다 되풀이해 「연결할 수 없음」 창이 끝없이 뜨던 것을 고침 — 와이파이 붙기는 이용자가 직접 할 때만(대클, 이사장님 긴급 지시 261114). 2.11.2(261109-LI16) 앱스토어 심사 준비 — 행운권 추첨에 「애플은 후원자가 아니고 관계없음」 문구(입장 번호 칸·도움말), 판 빌드 번호 바로잡음(대클, 이사장님 승인 261109 「1」). 2.11.1(261109-LI15) 앱스토어 준비 — 방송사 채널 막기·TV방송 라디오방송 뺌·앱스토어 새 판 안내(새방클, 이사장님 승인 261109). 2.11.0(261105-LI14) 대기 안내와 대기 음악. 2.10.0(261104-LI13) 다른 소리와 겹쳐도 계속, 점검 듣기 / 2.9.0: 2.9.0(261104-LI12) 플이 바쁠 때도 현장 방송을 놓치지 않게 3초까지 기다림 / 2.8.0: 2.8.0(261028-LI11) 입장 번호와 행운권 추첨 — 첫 화면 「내 입장 번호」, 행사장에서 듣는 동안 번호를 알리고 당첨되면 진동·소리·말로(새방클, 이사장님 승인 2026-10-28 「1」). 2.7.0(261026-LI10) 오푸스(시험) — 송출이 오푸스도 내보내면 저절로 오푸스로 듣고, 없으면 지금 방식(새방클, 이사장님 승인 2026-10-26). 2.6.1(261026-LI9) 현장영상해설 소리 더 크게(보통·두 배·네 배, 새방클, 이사장님 지시 2026-10-26). 2.6.0(261025-LI8) 한 번에 듣기 — 송출 앱이 만든 큐알·엔에프시 태그로 앱이 열리고 행사장 와이파이에 붙어 곧바로 들림(새방클, 이사장님 승인 2026-10-25). 2.5.0(261024-LI7) 대조표 미진한 부분 고치기(새방송클, 이사장님 지시 2026-10-24) — 인터넷 방송 영상으로 보기(늦게 들어와도). 2.4.1(261023-LI6) 이용 기록 — 듣기 상태가 바뀔 때마다 협회 서버에 남김(새방클, 이사장님 지시 2026-10-22). 2.4.0(261023-LI5) 아이피타임 방식 BYOD 방송도 저절로 찾아 들음(와이파이 안에서 8080번 문을 연 LVD 송출 폰 찾기, 찾은 자리 기억), 도움말 두 항목(새방클, 이사장님 지시 2026-10-23). 2.3.0(261019-LI4) 다시 듣기 내려받기를 앱 안에서(소리 mp3 두 가지·받아쓰기 글, 와이파이가 아니면 데이터 크기를 먼저 여쭘), 다시 듣기도 화면 잠가도 이어지고 전화 오면 멈춤, BYOD 방송 이름, 도움말 네 항목 더함(방클, 이사장님 결정 2026-10-19). 2.2.0(261018-LI3) LVD 방송 정리 — 지금 현장영상해설 듣기 하나로(행사장이면 현장 방송, 아니면 인터넷 방송을 앱 안에서), TV해설방송 듣기·다시 듣기를 첫 화면에, 방송 알림 받기, 그 밖에 들을 거리(방클, 이사장님 승인 「1」). 2.1.0(261016-LI2) 더 보기에 TV해설방송 듣기·TV방송·라디오방송, 인터넷 생방송 듣기로 이름 줄임, 앱 안 누리집의 겹친 뒤로 감춤(방클, 이사장님 승인 「1」). 2.0.0(261015-LI1) LVD 방송 아이폰 첫 판 — 행사장 와이파이 저절로 붙기, 앱 열면 곧바로 듣기, 도움 요청, 화면 잠가도 듣기, 통화 때 멈춤, 벗어나면 알림, 인터넷 생방송·다시 듣기, 도움말, 새 판 알림(방송클, 이사장님 승인 「1」)
    static let BILD = "261231-LI34"
    static let BAEP = "https://lvd.ada.or.kr/bfblive/"
}

@main
struct LvdBangsongApp: App {
    @UIApplicationDelegateAdaptor(BfbAppDelegate.self) var appDelegate   // 2.18.0 방송 알림 — 애플 알림 주소 받기
    init() { Allimjang.shared.jeonghagi(beonho: "bfb", ireum: "LVD 방송"); SoriJurim.sijak() }   // 2.20.0 소리 10% 줄이기(261217)   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
    var body: some Scene {
        WindowGroup {
            CheotHwamyeon()
                .preferredColorScheme(.dark)
                .allimjang()   // 261216-AJ1 알림장(새방클, 이사장님 승인 「1」)
                .onAppear { BfbOllim.shared.sijak(); BfbGirok.shared.sijak(); BangsongAllim.shared.sijak() }   // 2.4.1 이용 기록
                .onOpenURL { u in Hyeonjang.hanbeon(u); NotificationCenter.default.post(name: .init("lvdBeonhoBakkwim"), object: nil) }   // 2.6.0 (261025-LI8) 한 번에 듣기 — 큐알·태그(lvdbangsong://deut?w=…)로 열림
        }
    }
}

// MARK: 꾸밈 — 법인 짙은 남색 바탕, 흰 단추에 노란 테, 큰 단추는 노랑(LVD 송출과 같은 색)

enum Saek {
    static let bada = Color(red: 18 / 255, green: 52 / 255, blue: 110 / 255)
    static let nam = Color(red: 11 / 255, green: 33 / 255, blue: 76 / 255)
    static let norang = Color(red: 1, green: 204 / 255, blue: 0)
    static let geom = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
    static let yeonhan = Color(red: 220 / 255, green: 230 / 255, blue: 245 / 255)
}

struct Danchu: View {
    let geul: String
    var keun = false
    var norang = false
    let f: () -> Void
    init(_ geul: String, keun: Bool = false, norang: Bool = false, f: @escaping () -> Void) {
        self.geul = geul; self.keun = keun; self.norang = norang; self.f = f
    }
    var body: some View {
        Button(action: f) {
            Text(geul)
                .font(keun ? .title.weight(.bold) : .title3.weight(.bold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: keun ? 120 : 52)
                .padding(.vertical, keun ? 20 : 10)
                .padding(.horizontal, 14)
                .foregroundStyle(norang ? Saek.geom : Saek.bada)
                .background(RoundedRectangle(cornerRadius: 16).fill(norang ? Saek.norang : Color.white))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(norang ? Saek.geom : Saek.norang, lineWidth: 3))
        }
        .buttonStyle(.plain)
    }
}

struct Geul: View {
    let t: String
    var gulgeum = false
    var saek: Color = .white
    init(_ t: String, gulgeum: Bool = false, saek: Color = .white) { self.t = t; self.gulgeum = gulgeum; self.saek = saek }
    var body: some View {
        Text(t)
            .font(gulgeum ? .title3.weight(.bold) : .body)
            .foregroundStyle(saek)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 프로그램 말소리 — 켜고 끌 수 있음(화면 글과 보이스오버는 그대로)
final class Malsori {
    static let shared = Malsori()
    private let synth = AVSpeechSynthesizer()
    var kyeojim: Bool {
        get { UserDefaults.standard.object(forKey: "malsori") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "malsori") }
    }
    func mal(_ t: String) {
        guard kyeojim else { return }
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        let u = AVSpeechUtterance(string: t)
        u.voice = AVSpeechSynthesisVoice(language: "ko-KR")
        SoriJurim.shared.malhagi(synth, u)   // 2.20.0 만지면 남은 말을 10%로
    }
}

/// 한 번 알릴 말 — 말소리가 켜져 있으면 말로, 꺼져 있으면 보이스오버에(두 번 겹쳐 듣지 않게)
func allim(_ t: String) {
    if Malsori.shared.kyeojim { Malsori.shared.mal(t) } else { UIAccessibility.post(notification: .announcement, argument: t) }
}

// MARK: 첫 화면

enum Hwamyeon: Equatable { case cheot, doumal, web(String, String), bogi(String, String) }   // 2.5.0 bogi(방 번호, 제목) — 영상으로 보기

struct CheotHwamyeon: View {
    @ObservedObject private var bAllim = BangsongAllim.shared   // 2.18.0 방송 알림
    @ObservedObject private var deut = Deut.shared
    @ObservedObject private var radio = AppRadio.shared   // 2.16.0
    @State private var radioDoragagi = AppRadio.doragagi   // 2.16.0
    @ObservedObject private var ollim = BfbOllim.shared
    @State private var hwamyeon: Hwamyeon = {
        #if DEBUG
        // 2.11.2 앱스토어 사진 찍기용(시험 짓기에만 들어감) — SAJIN_HWAMYEON=doumal 이면 도움말 화면으로 염
        if ProcessInfo.processInfo.environment["SAJIN_HWAMYEON"] == "doumal" { return .doumal }
        #endif
        return .cheot
    }()
    @State private var yocheongYeollim = false
    @State private var deoYeollim = false
    @State private var deungrok = Hyeonjang.deungrokDoem
    @State private var jeoljeolo = UserDefaults.standard.object(forKey: "jeoljeolo_deutgi") as? Bool ?? true
    @State private var jeomgeomOn = false   // 2.10.0
    @State private var keugi = Deut.keugi   // 2.6.1 소리 더 크게
    @State private var malsori = Malsori.shared.kyeojim
    @State private var salpimJung = false
    @State private var gitaYeollim = false   // 2.2.0 그 밖에 들을 거리
    @State private var beonhoYeollim = false   // 2.8.0 내 입장 번호
    @State private var beonhoGeul = ""
    @State private var beonhoMal = Chucheom.danchuMal
    @AccessibilityFocusState private var beonhoCursor: Bool
    @AccessibilityFocusState private var beonhoDanchuCursor: Bool
    @AccessibilityFocusState private var deutCursor: Bool
    @AccessibilityFocusState private var mokCursor: Bool   // 2.13.0 지금 나가는 방송 목록 첫 줄
    @Environment(\.scenePhase) private var scenePhase
    private let tik = Timer.publish(every: 3, on: .main, in: .common).autoconnect()
    @AppStorage("bfb_akka_id") private var akkaId = ""   // 2.14.0 라디오를 듣다가 해설 방송으로 돌아올 때 듣던 방송
    @AppStorage("bfb_akka_nm") private var akkaNm = ""
    @AppStorage("bfb_akka_jong") private var akkaJong = "radio"   // 2.16.1 radio 또는 tv
    @State private var tvDoragalId = ""   // 2.16.1 앱이 뒤에 있을 때 해설이 끝나면, 앱을 여는 순간 그 TV 채널 화면을 엶
    @State private var tvDoragalNm = ""
    @State private var jeoljeoloBon = ""   // 2.12.3 영상 화면을 저절로 연 방송(같은 방송에서는 한 번만)

    var body: some View {
        ZStack {
            Saek.bada.ignoresSafeArea()
            switch hwamyeon {
            case .cheot: cheot
            case .doumal: DoumalHwamyeon { hwamyeon = .cheot }
            case .web(let jemok, let juso): WebHwamyeon(jemok: jemok, juso: juso) { hwamyeon = .cheot }
            case .bogi(let sid, let jemok): BogiHwamyeon(sid: sid, jemok: jemok) { hwamyeon = .cheot }
            }
        }
        .onAppear {
            Deut.shared.mal = { m in allim(m) }
            AppRadio.shared.mal = { m in allim(m) }   // 2.16.0
            hyeonjangSalpigi(baro: false)
        }
        .onReceive(tik) { _ in
            if hwamyeon == .cheot && !deut.kyeojim && jeoljeolo && !salpimJung { hyeonjangSalpigi(baro: false) }
            if hwamyeon == .cheot && scenePhase == .active { mokBatgi() }   // 2.13.0 지금 나가는 인터넷 방송 목록을 늘 새로
            if hwamyeon == .cheot && scenePhase == .active && jeoljeolo && !Deut.shared.sonMeomchum { Geuncheo.shared.salpigi() }   // 2.17.0 행사장 근처면 저절로 연결(30초에 한 번)
        }
        .onChange(of: scenePhase) { p in
            guard p == .active else { return }
            hyeonjangSalpigi(baro: false)
            if jeoljeolo && !Deut.shared.sonMeomchum { Geuncheo.shared.salpigi(baro: true) }   // 2.17.0 앱을 열면 곧바로 행사장 근처인지 봄
            Deut.shared.dasiChatgi()   // 2.16.1 다른 화면(설정 등)에 다녀오면 듣던 방송을 곧바로 다시 찾음 — 다시 누르지 않아도 됨
            if !tvDoragalId.isEmpty {   // 2.16.1 뒤에 있는 동안 해설이 끝났으면 보던 TV 채널 화면을 엶
                let id = tvDoragalId; tvDoragalId = ""
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { tvYeolgi(id) }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .init("lvdTvDoragagi"))) { n in   // 2.16.1 해설이 끝나 보던 TV 채널로
            let id = n.userInfo?["id"] as? String ?? "", nm = n.userInfo?["nm"] as? String ?? ""
            guard !id.isEmpty else { return }
            if scenePhase == .active { tvYeolgi(id) } else { tvDoragalId = id; tvDoragalNm = nm; allim("앱을 여시면 보던 " + nm + " 화면을 엽니다.") }
        }
        // 2.12.3 (261116-LI18, 새방클, 대표님 지시 261116 「이용자는 다 기억하지 못하니 손이 덜 가게」) 영상이 함께 나가는 방송이면
        // 「영상으로 보기」를 누르지 않아도 영상 화면을 엶. 같은 방송에서는 한 번만(닫고 나오시면 다시 열지 않음). 열기 1.5초 전에 먼저 알림
        .onChange(of: deut.bogiBang?.id ?? "") { id in
            guard !id.isEmpty, id != jeoljeoloBon, hwamyeon == .cheot, let bb = deut.bogiBang else { return }
            jeoljeoloBon = id
            allim("영상 화면을 엽니다.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                guard hwamyeon == .cheot, deut.bogiBang?.id == id else { return }
                hwamyeon = .bogi(bb.id, bb.jemok)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .init("lvdGeuncheo"))) { _ in   // 2.17.0 행사장 근처 — 연결 단추를 누른 것처럼
            guard hwamyeon == .cheot, scenePhase == .active else { return }
            hyeonjangYeongyeol(geuncheo: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: .init("lvdBeonhoBakkwim"))) { _ in beonhoMal = Chucheom.danchuMal }
        .onReceive(NotificationCenter.default.publisher(for: .init("lvdHaeseolYeollim"))) { n in   // 2.14.0 라디오 화면이 「현장영상해설 방송이 열렸다」고 알림
            hwamyeon = .cheot
            // 2.16.1 TV(웹)를 보다 바뀐 때도 해설이 끝나면 돌아가게 기억
            if let id = n.userInfo?["id"] as? String, !id.isEmpty { AppRadio.shared.haeseolRoBakkwim(id: id, ireum: n.userInfo?["nm"] as? String ?? "", jong: n.userInfo?["jong"] as? String ?? "radio") }
            if !deut.kyeojim {
                Deut.shared.sonMeomchum = false
                deut.kyeogi()
                allim("현장영상해설 방송이 열렸습니다. 해설 방송을 들려 드립니다.")
            }
        }   // 2.8.0 큐알·태그로 번호가 들어오면 단추 글을 고침
    }

    /// 2.11.0 해설 소리와 대기 음악 크기 따로
    private func kgBakkugi(_ hae: Bool, _ d: Int) {
        if hae {
            let n = min(10, max(1, Deut.kgH + d))
            allim(n == Deut.kgH ? "해설 소리는 이미 가장 \(d > 0 ? "큰" : "작은") \(n)단계입니다." : "해설 소리 크기 \(n)단계입니다. (10단계까지, 처음은 8단계)")
            Deut.kgH = n
        } else {
            let n = min(10, max(0, Deut.kgM + d))
            allim(n == Deut.kgM ? (n == 0 ? "대기 음악과 안내는 이미 꺼져 있습니다." : "대기 음악과 안내는 이미 가장 큰 \(n)단계입니다.")
                  : (n == 0 ? "대기 음악과 안내를 껐습니다. 0단계입니다." : "대기 음악과 안내 크기 \(n)단계입니다. (10단계까지, 처음은 8단계)"))
            Deut.kgM = n
        }
    }

    private var cheot: some View {
        ScrollView {
            VStack(spacing: 14) {
                HyeophoeMeori(ireum: "LVD 방송")
                Danchu(deut.kyeojim ? "듣기 멈추기" : "지금 현장영상해설 듣기", keun: true, norang: true) { deutNureum() }
                    .accessibilityFocused($deutCursor)
                Geul(deut.sangtae, gulgeum: true)
                // 2.16.1 (261203-LI29, 이사장님 지시 261203 「한 번 누르면 와이파이 잡고 방송 연결해 주고」) 행사장 와이파이와 방송을 한 번에
                Danchu("현장영상해설 방송 연결 (행사장 와이파이)") { hyeonjangYeongyeol() }
                // 2.11.0 (261105-LI14) 해설 고르기 — 소리가 나오는 갈래가 둘 이상일 때
                if deut.galMok.filter({ $0.on }).count >= 2 {
                    ForEach(deut.galMok.filter { $0.on }) { g in
                        Danchu(g.nm + (g.n == Deut.gal ? " — 듣는 중" : "")) { deut.galGoreum(g.n); allim(g.nm + "을 듣습니다.") }
                    }
                }
                if !deut.mjQ.isEmpty { ManjokPan(q: deut.mjQ, seq: deut.mjSeq) }   // 2.11.0 만족도
                // 2.5.0 듣는 인터넷 방송에 영상이 있으면 영상으로 보기
                if let bb = deut.bogiBang {
                    Danchu("영상으로 보기" + (bb.jemok.isEmpty ? "" : " — " + bb.jemok)) { hwamyeon = .bogi(bb.id, bb.jemok) }
                }
                // 2.13.0 (261123 새방클, 이사장님 승인 「1」) 지금 나가는 인터넷 방송 — 듣기를 켜지 않아도 늘 보이고, 누르면 곧바로(영상이 있으면 영상 화면으로)
                if !deut.jigeumMok.isEmpty {
                    Geul("지금 나가는 인터넷 방송 \(deut.jigeumMok.count)개 — 누르시면 곧바로 나옵니다", gulgeum: true)
                        .accessibilityFocused($mokCursor)
                    ForEach(deut.jigeumMok) { b in
                        Danchu(b.ireum + (deut.deunneun(b.id) ? " — 듣는 중" + (b.yeongsang ? ". 누르면 영상 화면" : "") : (b.yeongsang ? " — 누르면 영상과 함께" : " — 누르면 듣기"))) { mokGoreum(b) }
                    }
                }
                // 2.20.0 (261217 새방클, 이사장님 승인) 지금 TV 해설 방송이 있으면 첫 화면에 알리고, 누르면 고르는 단계 없이 곧바로 해설
                if !deut.tvMok.isEmpty {
                    Geul("지금 TV 해설 방송 \(deut.tvMok.count)개 — 누르시면 곧바로 나옵니다", gulgeum: true)
                    ForEach(deut.tvMok) { b in
                        Danchu(b.jemok + (b.who.isEmpty ? "" : " — " + b.who + " 해설사") + " — 누르면 듣기") { tvHaeseolYeolgi(b.id) }
                    }
                }
                Danchu("TV해설방송 듣기") { hwamyeon = .web("TV해설방송 듣기", "https://lvd.ada.or.kr/lvds/haeseol_deutgi.html") }
                // 2.14.0 (261126 새방클, 이사장님 지시 「웹과 앱을 동일하게」) 라디오와 화면해설방송 — 웹과 같은 화면. 앱 듣기와 소리가 겹치지 않게 앱 듣기를 먼저 멈춤
                Danchu("라디오와 화면해설방송 듣기") { radioYeolgi("") }
                if !radio.jigeumId.isEmpty {   // 2.16.0 앱이 트는 라디오 — 화면을 꺼도 계속 나옴
                    Danchu("지금 " + radio.jigeumIreum + " 듣는 중 — 누르면 라디오 멈춤") { radio.meomchum(); allim("라디오를 멈추었습니다.") }
                }
                // 2.15.0 (261128 새방클, 이사장님 승인 「1」) TV방송 — 웹·안드로이드와 같은 화면(지상파·교육·공공·홈쇼핑·종교 분류)
                Danchu("TV방송 보기") { tvYeolgi() }
                if !akkaId.isEmpty && !deut.kyeojim {
                    Danchu("아까 " + (akkaJong == "tv" ? "보던 " : "듣던 ") + akkaNm + " 다시 " + (akkaJong == "tv" ? "보기" : "듣기")) { if akkaJong == "tv" { tvYeolgi(akkaId) } else { radioYeolgi(akkaId) } }
                }
                Danchu("다시 듣기") { hwamyeon = .web("다시 듣기", Pan.BAEP + "dasi.html") }
                Danchu("영화해설 (영화 소리에 맞춰 해설 듣기)") { hwamyeon = .web("영화해설", "https://lvd.ada.or.kr/jeom/yeonghwa/index.html") }   // 2.18.0 (261216 새방클, 이사장님 지시) 영화해설
                Danchu("현장영상해설사 도움 요청 (행사장에서)") { yocheongYeollim.toggle() }
                if yocheongYeollim {
                    Danchu("도와주세요 (현장영상해설사가 찾아갑니다)") { yocheong("dowum") }
                    Danchu("소리가 끊겨요") { yocheong("kkeunkim") }
                    Danchu("궁금한 것이 있어요") { yocheong("gungeum") }
                }
                // 2.8.0 (261028-LI11) 입장 번호와 행운권 추첨
                Danchu(beonhoMal) {
                    beonhoYeollim.toggle()
                    if beonhoYeollim { beonhoGeul = Chucheom.beonho; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { beonhoCursor = true } }
                }
                .accessibilityFocused($beonhoDanchuCursor)
                if beonhoYeollim {
                    TextField("입장 번호 (숫자만 넣고 아래 이 번호로 정하기)", text: $beonhoGeul)
                        .keyboardType(.numberPad)
                        .font(.title2).padding(10).foregroundStyle(Saek.geom)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                        .onSubmit { beonhoDugi(beonhoGeul) }
                        .accessibilityLabel("입장 번호. 번호 카드나 안내받은 번호를 숫자로 넣으십시오")
                        .accessibilityFocused($beonhoCursor)
                    Danchu("이 번호로 정하기") { beonhoDugi(beonhoGeul) }
                    Danchu("입장 번호 지우기") { beonhoDugi("") }
                    Geul(Chucheom.aeplMal, saek: Saek.yeonhan)   // 2.11.2 앱스토어 지침 5.3 — 추첨 주최와 애플 무관
                }
                if !deungrok {
                    Danchu("행사장에 들어서면 저절로 들리게 하기 (처음 한 번 허락)") { deungrokHagi() }
                }
                if let p = ollim.saePan {
                    Danchu("LVD 방송 새 판 \(p)이 있습니다. 누르면 업데이트합니다") { ollim.yeolgi() }
                }
                Danchu(deoYeollim ? "더 보기 접기" : "더 보기") { deoYeollim.toggle() }
                if deoYeollim {
                    Danchu(bAllim.kyeojim ? "방송 알림 받는 중 (누르면 끕니다)" : "방송 알림 받기 (방송이 열리면 아이폰 알림)") { bAllim.bakkugi { allim($0) } }   // 2.18.0 문자 대신 앱 알림(이사장님 승인 261215 「1」)
                    if bAllim.heorakEopseum { Danchu("알림 설정 열기") { bAllim.seoljeongYeolgi() } }
                    Danchu("인터넷 방송 목록") {   // 2.13.0 누리집 화면을 띄우지 않고 첫 화면 목록으로(두 소리가 부딪혀 멈추던 것 고침)
                        deut.mokSalpigi { _ in
                            let n = deut.jigeumMok.count
                            deoYeollim = false
                            allim(n == 0 ? "지금 나가는 인터넷 방송이 없습니다. 방송이 열리면 첫 화면 목록에 저절로 나옵니다." : "지금 나가는 인터넷 방송이 \(n)개 있습니다. 첫 화면 목록에서 누르시면 곧바로 나옵니다.")
                            if n > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { mokCursor = true } }
                        }
                    }
                    // 261109 「그 밖에 들을 거리 — TV방송과 라디오방송」은 앱스토어 지침(방송사 허락)으로 뺌. 방송사 허락서를 받으면 되살림
                    Danchu(radioDoragagi ? "해설이 끝나면 듣던 라디오로 돌아가기: 켜짐. 누르면 끕니다" : "해설이 끝나면 듣던 라디오로 돌아가기: 꺼짐. 누르면 켭니다") {   // 2.16.0
                        radioDoragagi.toggle(); AppRadio.doragagi = radioDoragagi
                        allim(radioDoragagi ? "해설 방송이 끝나면 듣던 라디오로 돌아갑니다." : "해설 방송이 끝나도 라디오로 돌아가지 않습니다.")
                    }
                    Danchu(jeoljeolo ? "행사장에 들어서면 저절로 듣기: 켜짐. 누르면 끕니다" : "행사장에 들어서면 저절로 듣기: 꺼짐. 누르면 켭니다") {
                        jeoljeolo.toggle()
                        UserDefaults.standard.set(jeoljeolo, forKey: "jeoljeolo_deutgi")
                        allim(jeoljeolo ? "행사장에서 앱을 열면 저절로 들려 드립니다." : "저절로 듣기를 껐습니다. 행사장에서는 듣기 단추를 눌러 주십시오.")
                    }
                    Danchu(jeomgeomOn ? "점검 듣기(직원용): 켜짐. 누르면 끕니다" : "점검 듣기(직원용): 꺼짐. 누르면 켭니다") {   // 2.10.0
                        jeomgeomOn.toggle()
                        Hyeonjang.jeomgeom = jeomgeomOn
                        if Deut.shared.kyeojim { Deut.shared.kkeugi(son: true); DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { Deut.shared.kyeogi() } }
                        allim(jeomgeomOn ? "점검 듣기를 켰습니다. 송출 시작 전 해설 소리가 들립니다." : "점검 듣기를 껐습니다.")
                    }
                    Danchu("해설 소리 크게") { kgBakkugi(true, 1) }   // 2.11.0 소리 크기 나누어 조절
                    Danchu("해설 소리 작게") { kgBakkugi(true, -1) }
                    Danchu("대기 음악과 안내 크게") { kgBakkugi(false, 1) }
                    Danchu("대기 음악과 안내 작게") { kgBakkugi(false, -1) }
                    Danchu("현장영상해설 소리 더 크게: 지금 " + (keugi == 2 ? "두 배" : keugi == 4 ? "네 배" : "보통") + ". 누르면 바꿉니다") {   // 2.6.1 (261026-LI9)
                        let sae = keugi == 1 ? 2 : (keugi == 2 ? 4 : 1)
                        Deut.keugi = sae
                        keugi = sae
                        let ir = sae == 2 ? "두 배" : sae == 4 ? "네 배" : "보통"
                        allim("현장영상해설 소리를 " + ir + (sae == 1 ? "로 들려 드립니다." : "로 키워 들려 드립니다. 너무 크면 다시 누르십시오."))
                    }
                    Danchu("행사장 와이파이 저절로 붙기 다시 하기") { deungrokHagi() }
                    Danchu(malsori ? "프로그램 말소리 끄기" : "프로그램 말소리 켜기") {
                        malsori.toggle()
                        Malsori.shared.kyeojim = malsori
                        allim(malsori ? "프로그램 말소리를 켰습니다." : "프로그램 말소리를 껐습니다.")
                    }
                    Danchu("도움말") { hwamyeon = .doumal }
                    Danchu("새로고침") {
                        allim("새로고침합니다. 행사장인지 다시 살피고, 새 판이 있는지 살핍니다.")
                        BfbOllim.shared.salpigi()
                        hyeonjangSalpigi(baro: true)
                    }
                    Danchu(ollim.seoljeongGeul) { ollim.seoljeongNureum() }
                    Danchu("알림장 다시 보기 — 이번 판 인사와 바뀐 것 듣기") { Allimjang.shared.dasiBogi() }   // 261216-AJ1 알림장 다시 보기(새방클)
                    Geul("LVD 방송 아이폰 \(Pan.PAN)판, 빌드 \(Pan.BILD). 사단법인 한국시각장애인현장영상해설협회", saek: Saek.yeonhan)
                }
            }
            .padding(20)
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { deutCursor = true } }
    }

    /// 2.13.0 지금 나가는 인터넷 방송 목록 받기 — 새 방송이 생기면 한 번만 알림(듣는 중이 아닐 때)
    private func mokBatgi() {
        deut.mokSalpigi { sae in
            // 2.20.0 새 TV 해설 방송이 열리면 한 번 알림
            if let t = deut.tvSaeMok.first, hwamyeon == .cheot, !deut.kyeojim {
                allim("지금 TV 해설 방송이 열렸습니다. " + t.jemok + (t.who.isEmpty ? "" : ", " + t.who + " 해설사") + ". 첫 화면 목록에서 누르시면 곧바로 나옵니다.")
            }
            guard !sae.isEmpty, hwamyeon == .cheot, !deut.kyeojim else { return }
            let b = sae[0]
            allim("지금 나가는 인터넷 방송이 있습니다. " + (b.jemok.isEmpty ? "" : b.jemok + ". ") + "화면 목록에서 누르시면 곧바로 나옵니다.")
        }
    }

    /// 2.20.0 TV 해설 방송 곧바로 듣기 — 앱 듣기(대기 음악 포함)와 소리가 겹치지 않게 먼저 멈추고, 듣는 화면에 방송 번호를 넘겨 바로 틂
    private func tvHaeseolYeolgi(_ sid: String) {
        if deut.kyeojim { deut.kkeugi(son: true) }
        hwamyeon = .web("TV해설방송 듣기", "https://lvd.ada.or.kr/lvds/haeseol_deutgi.html?sid=" + sid)
    }

    /// 2.13.0 목록에서 고른 방송 — 곧바로 틀고, 영상이 있으면 영상 화면을 곧바로 엶
    private func mokGoreum(_ b: InteonetBang) {
        deut.baroDeutgi(b)
        if b.yeongsang {
            jeoljeoloBon = b.id   // 저절로 한 번 더 열지 않게
            hwamyeon = .bogi(b.id, b.jemok)
        }
    }

    /// 2.14.0 라디오와 화면해설방송 화면 열기 — 앱 듣기(대기 음악 포함)를 먼저 멈춤. id 가 있으면 그 방송에 커서
    private func tvYeolgi(_ id: String = "") {   // 2.15.0 앱 듣기와 소리가 겹치지 않게 먼저 멈춤. 2.16.1 채널을 주면 그 채널로 곧바로
        if deut.kyeojim { deut.kkeugi(son: true) }
        let q = id.isEmpty ? "" : "&auto=1&id=" + (id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? id)   // auto=1 그 채널을 곧바로 틂(chae.html 3.10)
        hwamyeon = .web("TV방송 보기", Pan.BAEP + "chae.html?kind=tv" + q)
    }

    /// 2.16.1 (261203-LI29) 「현장영상해설 방송 연결」 — 와이파이에 붙고(아이폰이 한 번 물음) 곧바로 방송을 찾아 들려 드림. 설정 앱으로 보내지 않음
    private func hyeonjangYeongyeol(geuncheo: Bool = false) {
        allim((geuncheo ? "현장영상해설 행사장 근처입니다. " : "") + "행사장 와이파이에 붙습니다. 아이폰이 연결할지 물으면 연결을 눌러 주십시오.")
        Hyeonjang.yeongyeol { ok in
            Deut.shared.sonMeomchum = false
            Deut.shared.jeoljeoloSijak = false
            if ok { allim("행사장 와이파이에 붙었습니다. 현장영상해설 방송을 연결합니다.") }
            else { allim("행사장 와이파이를 찾지 못했습니다. 인터넷으로 들을 수 있는 현장영상해설을 찾습니다.") }
            if deut.kyeojim { Deut.shared.dasiChatgi() } else { deut.kyeogi() }
        }
    }

    private func radioYeolgi(_ id: String) {
        if deut.kyeojim { deut.kkeugi(son: true) }
        let q = id.isEmpty ? "" : "&id=" + (id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? id)
        hwamyeon = .web("라디오와 화면해설방송 듣기", Pan.BAEP + "chae.html?kind=radio" + q)
    }

    private func deutNureum() {
        if deut.kyeojim { deut.kkeugi(son: true); allim("듣기를 멈추었습니다. 다시 들으시려면 같은 단추를 누르십시오."); return }
        deut.jeoljeoloSijak = false   // 2.16.0 직접 누르면 대기 음악과 안내가 나감
        deut.kyeogi()
        allim("현장영상해설을 찾고 있습니다. 행사장이면 BYOD 방송을, 아니면 인터넷 방송을 들려 드립니다.")
    }

    private func hyeonjangSalpigi(baro: Bool) {
        salpimJung = true
        Hyeonjang.salpigi { jm in
            salpimJung = false
            if jm == nil { Deut.shared.sonMeomchum = false; return }
            if baro { Deut.shared.sonMeomchum = false }
            if !Deut.shared.kyeojim && !Deut.shared.sonMeomchum && (jeoljeolo || baro) { Deut.shared.jeoljeoloSijak = !baro; Deut.shared.kyeogi() }   // 2.16.0 저절로 들은 것이면 조용히
        }
    }

    private func yocheong(_ k: String) {
        Hyeonjang.yocheong(k) { ok in
            allim(ok ? "알렸습니다. 현장영상해설사가 곧 찾아갑니다." : "현장영상해설사에게 알리지 못했습니다. 도움 요청은 행사장 안에서만 됩니다. 잠시 뒤 다시 눌러 주십시오.")
        }
    }

    /// 2.8.0 입장 번호 정하기·지우기
    private func beonhoDugi(_ t: String) {
        guard let n = Chucheom.dadeum(t) else { allim("입장 번호는 숫자 네 자리 안으로 넣어 주십시오."); return }
        Chucheom.dugi(n)
        beonhoMal = Chucheom.danchuMal
        beonhoYeollim = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        allim(n.isEmpty ? "입장 번호를 지웠습니다." : "입장 번호를 \(n)번으로 정했습니다. 행사장에서 듣는 동안 추첨에 당첨되시면 진동과 함께 알려 드립니다.")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { beonhoDanchuCursor = true }
    }

    private func deungrokHagi() {
        allim("아이폰이 연결할지 물으면 연결을 눌러 주십시오.")
        Hyeonjang.deungrok { m in
            deungrok = Hyeonjang.deungrokDoem
            allim(m)
        }
    }
}

// MARK: 도움말 — 찾기 칸, 다섯 개씩, 위아래 뒤로, 두 손가락 문지르기로 돌아옴

/// 2.11.0 (261105-LI14) 만족도 물음 — 웹 듣기 화면과 같게
struct ManjokPan: View {
    let q: String
    let seq: Int
    @State private var gol = 0
    @State private var hanmadi = ""
    @State private var mal = ""
    @State private var dapBon = UserDefaults.standard.string(forKey: "mj_dap") ?? ""
    private var kiy: String { "\(seq)|\(q)" }
    var body: some View {
        if dapBon != kiy {
            VStack(spacing: 10) {
                Geul("만족도 물음: " + q, gulgeum: true)
                ForEach([(5, "매우 좋음 5"), (4, "좋음 4"), (3, "보통 3"), (2, "아쉬움 2"), (1, "매우 아쉬움 1")], id: \.0) { p, nm in
                    Danchu(nm) { gol = p; mal = nm + "점을 골랐습니다. 한마디를 적으시거나 바로 보내기를 누르십시오." }
                }
                TextField("한마디 (적지 않으셔도 됩니다)", text: $hanmadi)
                    .font(.title3).padding(10).foregroundStyle(Saek.geom)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                    .accessibilityLabel("한마디. 적지 않으셔도 됩니다")
                Danchu("보내기") { bonaegi() }
                if !mal.isEmpty { Geul(mal) }
            }
        }
    }
    private func bonaegi() {
        guard gol > 0 else { mal = "점수를 먼저 골라 주십시오."; return }
        mal = "보내고 있습니다."
        let t = String(hanmadi.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100)).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        let k = kiy
        Hyeonjang.mutgi("/manjok?i=" + Chucheom.jid + "&n=" + Chucheom.beonho + "&p=\(gol)&t=" + t + "&z=\(Int(Date().timeIntervalSince1970 * 1000))") { d in
            let ok = d.flatMap { String(data: $0, encoding: .utf8) }?.contains("\"ok\":true") ?? false
            DispatchQueue.main.async {
                if ok {
                    UserDefaults.standard.set(k, forKey: "mj_dap")
                    mal = "보냈습니다. 고맙습니다."
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { dapBon = k }
                } else { mal = "보내지 못했습니다. 다시 눌러 주십시오." }
            }
        }
    }
}

struct DoumalHwamyeon: View {
    let dwiro: () -> Void
    @State private var chatgi = ""
    @State private var jjok = 0
    @State private var yeollin: String? = nil
    @AccessibilityFocusState private var cheotCursor: Bool

    var body: some View {
        let l = Doumal.chatgi(chatgi)
        let sijak = jjok * 5
        let boil = Array(l[min(sijak, l.count)..<min(sijak + 5, l.count)])
        ScrollView {
            VStack(spacing: 12) {
                Danchu("뒤로") { dwiro() }.accessibilityFocused($cheotCursor)
                TextField("도움말 찾기 (낱말을 넣고 엔터)", text: $chatgi)
                    .font(.title3).padding(10).foregroundStyle(Saek.geom)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                    .onSubmit { jjok = 0 }
                    .accessibilityLabel("도움말 찾기")
                if l.isEmpty { Geul("찾는 낱말이 든 도움말이 없습니다. 다른 낱말로 찾아보십시오.") }
                ForEach(boil) { h in
                    Danchu(h.jemok) { yeollin = (yeollin == h.jemok) ? nil : h.jemok }
                    if yeollin == h.jemok { Geul(h.naeyong) }
                }
                if sijak + 5 < l.count { Danchu("더 보기") { jjok += 1 } }
                if jjok > 0 { Danchu("이전 보기") { jjok -= 1 } }
                Danchu("뒤로") { dwiro() }
            }
            .padding(20)
        }
        .accessibilityAction(.escape) { dwiro() }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheotCursor = true } }
    }
}
