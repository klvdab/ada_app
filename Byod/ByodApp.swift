// BYOD 방송 아이폰 — 시작과 화면 (1.1.5판, 빌드 261010-BI1, 방송클, 이사장님 승인 2026-10-10 「아이폰용도 진행」)
// 안드로이드 BYOD 방송 1.1.5판(ByodActivity)과 같은 화면입니다.
// 첫 화면: 협회 로고 머리, 「현장 방송 시작」 큰 단추 하나, 그 바로 아래 「현장 점검」, 새 판이 있을 때만 업데이트 한 줄.
// 그 아래 상태 글은 바뀔 때만 한 번 알립니다(듣는 분 수는 10초에 한 번까지). 나머지는 「더 보기」 안에 둡니다.
// 도움말·접속 도구 화면은 맨 위와 맨 아래에 뒤로 단추를 두고, 보이스오버 두 손가락 문지르기로도 돌아옵니다.
// 1.2.0 (261014-BI3, 이사장님 승인 「1」, 방송클) 플린트 2 방식이 기본 — 더 보기에 방송 방식 바꾸기와 공유기 방송 서버 확인하기
// 1.3.0 (261014-BI4, 이사장님 승인 「1」, 방송클) 행사 이름·현장영상해설사 칸, 방송을 멈추면 녹음과 결과보고를 받아 배프에 올림, 더 보기에 지난 행사 기록
// 1.5.0 (261018-BI7, 이사장님 승인 「1」, 방클) LVD 방송 정리 — 첫 화면 차례: 행사 이름·현장영상해설사 이름·전화번호 칸, 현장 방송 시작(인터넷 방송도 함께), 상태 두 줄,
//   현장 점검, 인터넷 방송 시작, TV해설방송 하기, 현장영상해설교육 녹화, 새 판, 더 보기(함께 나가는 인터넷 방송 켜고 끄기 더함)
// 1.9.0 (261024-BI11, 새방송클, 대조표 송출 21·22·23번) 노트북판 현장 기능 — 현장 점검 아래 「피디 화면 열기」(사파리로 이 아이폰의 피디 화면)와
//   「관계자 붙이기 큐알 보기」(크게), 더 보기에 피디 번호 한 줄, 피디 화면의 긴급 안내도 첫 화면 한 줄로 바뀔 때만 한 번 알림
import SwiftUI
import UIKit
import AVFoundation

@main
struct ByodApp: App {
    @UIApplicationDelegateAdaptor(ByodAppDelegate.self) var appDelegate   // 1.22.0 교육 녹화·인터넷 방송 화면에서만 가로 허락
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .onAppear { ByodOllim.shared.sijak(); ByodGirok.shared.sijak(); HyeonjangJari.shared.sijak(); Jaewon.shared.sijak() }   // 1.22.0 폰 살림 지키기와 재기   // 1.8.0 이용 기록. 1.21.0 행사장 자리 알리기
        }
    }
}

// MARK: 꾸밈 — 법인 짙은 남색 바탕, 흰 단추에 노란 테, 큰 단추는 노랑(안드로이드판과 같은 색)

enum Saek {
    static let bada = Color(red: 18 / 255, green: 52 / 255, blue: 110 / 255)    // #12346E 화면 바탕
    static let nam = Color(red: 11 / 255, green: 33 / 255, blue: 76 / 255)      // 로고 머리 띠(바탕보다 짙게)
    static let norang = Color(red: 1, green: 204 / 255, blue: 0)                 // #FFCC00
    static let geom = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
    static let yeonhan = Color(red: 220 / 255, green: 230 / 255, blue: 245 / 255)
}

struct Danchu: View {
    let geul: String
    var keun = false
    var norang = false
    let f: () -> Void
    init(geul: String, keun: Bool = false, norang: Bool = false, f: @escaping () -> Void) {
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

struct Kan: View {
    let ireum: String
    @Binding var gap: String
    var pan: UIKeyboardType = .default   // 1.5.0 전화번호 칸은 숫자 자판
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ireum).font(.body).foregroundStyle(Saek.yeonhan).accessibilityHidden(true)
            TextField(ireum, text: $gap)
                .keyboardType(pan)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.title3)
                .padding(10)
                .foregroundStyle(Saek.geom)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                .accessibilityLabel(ireum)
        }
    }
}

// MARK: 화면 고르기

enum Hwamyeon { case cheot, doumal, jeopsok, haengsa, gyoyuk, live, tv, gwanQr, pdQr, flintJunbi }   // 1.11.0 pdQr 노트북에서 피디 화면 열기   // 1.4.0 gyoyuk 교육 녹화, 1.5.0 tv TV해설방송 하기, 1.9.0 gwanQr 관계자 붙이기 큐알

struct RootView: View {
    @State private var hwamyeon = SeoljeongDoragagi.doraon() ?? Hwamyeon.cheot   // 1.17.2 설정에 다녀와 앱이 다시 켜졌으면 하던 화면으로
    var body: some View {
        ZStack {
            Saek.bada.ignoresSafeArea()
            switch hwamyeon {
            case .cheot: CheotView(gagi: { hwamyeon = $0 })
            case .doumal: DoumalView(dwiro: { hwamyeon = .cheot })
            case .jeopsok: JeopsokView(dwiro: { hwamyeon = .cheot })
            case .haengsa: HaengsaView(dwiro: { hwamyeon = .cheot })   // 1.3.0
            case .gyoyuk: GyoyukView(dwiro: { hwamyeon = .cheot })   // 1.4.0
            case .live: GyoyukView(jemok: "인터넷 방송", juso: GyoyukPan.LIVE, dwiro: { hwamyeon = .cheot })   // 1.4.0, 1.5.0 이름
            case .tv: GyoyukView(jemok: "TV해설방송", juso: GyoyukPan.TV, kamera: false, dwiro: { hwamyeon = .cheot })   // 1.5.0
            case .gwanQr: GwanQrView(dwiro: { hwamyeon = .cheot })   // 1.9.0
            case .flintJunbi: FlintJunbiView(dwiro: { hwamyeon = .cheot })   // 1.16.0
            case .pdQr: PdQrView(dwiro: { hwamyeon = .cheot })   // 1.11.0
            }
        }
    }
}

// MARK: 첫 화면의 상태 글 — 바뀔 때만, 듣는 분 수만 바뀐 때는 10초에 한 번까지

final class SangtaeBogi: ObservableObject {
    @Published var geul = ""
    @Published var juso = ""
    @Published var yocheong = ""
    private var ttae = Date.distantPast
    private var kyeojim = false
    private var sojae = ""
    private var jalmot = ""
    private var yocheongSeq = -1
    private var gingeupSeq = -1   // 1.9.0
    private var cheoeum = true
    private var inteonetJul = ""   // 1.5.0

    func gochigi(baro: Bool) {
        let b = Bang.shared
        let now = Date()
        let k = b.kyeojim, so = b.sojae, jm = b.jalmot
        let fl = Flint.flintInga
        let t = !k ? "BYOD 방송이 꺼져 있습니다." + " 공유기: " + Flint.gongyugiIreum + "." + (jm.isEmpty ? "" : " " + jm)
                   : "BYOD 방송 중입니다. 듣는 분 \(b.deutnunSu)명. 소리 받는 곳: \(so)." + (fl && FlintBonaegi.shared.bonaenda ? " 공유기로 보내고 있습니다." : "") + (jm.isEmpty ? "" : " " + jm)
        let keunBakkwim = k != kyeojim || so != sojae || jm != jalmot
        if t != geul && (baro || keunBakkwim || now.timeIntervalSince(ttae) >= 10) {
            let allil = !cheoeum && !baro
            if keunBakkwim && !baro && !jm.isEmpty && jm != jalmot { Malsori.shared.mal(jm) }
            geul = t
            ttae = now
            kyeojim = k; sojae = so; jalmot = jm
            if allil { allyeo(t) }   // 낭독기에 바뀐 것만 한 번
        }
        cheoeum = false
        // 1.5.0 인터넷 방송 한 줄 — 바뀔 때만 한 번(시작·끝의 빈 글은 알리지 않음)
        if b.inteonet != inteonetJul {
            inteonetJul = b.inteonet
            if !inteonetJul.isEmpty && !baro { if Malsori.shared.kyeojim { Malsori.shared.mal(inteonetJul) } else { allyeo(inteonetJul) } }
        }
        // 듣기 주소 — 방송 중에만
        if k {
            let j = fl ? Flint.JUSO : Juso.deutgiJuso()   // 와이파이에서 랜으로 바꾸거나 주소가 바뀌면 바로 따라감(1.2.0 플린트 2 방식은 공유기 주소)
            if j.isEmpty {
                if juso != "공유기에 붙지 않았습니다. 와이파이나 랜선을 확인하십시오." { juso = "공유기에 붙지 않았습니다. 와이파이나 랜선을 확인하십시오." }
            } else {
                if b.juso != j { b.juso = j }
                if juso != j { juso = j }
            }
        } else if !juso.isEmpty { juso = "" }
        // 도움 요청 — 새로 온 것만 한 번
        if b.yocheongSeq != yocheongSeq {
            let cheotBeon = yocheongSeq < 0
            yocheongSeq = b.yocheongSeq
            if !cheotBeon, k, let y = b.majimakYocheong() {
                let f = DateFormatter()
                f.locale = Locale(identifier: "ko_KR")
                f.dateFormat = "a h시 m분"
                let bh = y.beonho.isEmpty ? "번호 없음" : y.beonho + "번"
                let g = "새 알림: \(bh), \(Bang.jongryuMal(y.jongryu)) (\(f.string(from: y.ttae)))"
                yocheong = g
                if Malsori.shared.kyeojim { Malsori.shared.mal(g) } else { allyeo(g) }
            }
        }
        // 1.9.0 (261024-BI11) 피디 화면의 긴급 안내 — 내거나 끝낼 때만 한 번
        if b.gingeupSeq != gingeupSeq {
            let cheotBeon = gingeupSeq < 0
            gingeupSeq = b.gingeupSeq
            if !cheotBeon, k {
                let g = b.gingeup.isEmpty ? "긴급 안내를 끝냈습니다." : "긴급 안내를 냈습니다: " + b.gingeup
                yocheong = g
                if Malsori.shared.kyeojim { Malsori.shared.mal(g) } else { allyeo(g) }
            }
        }
    }
}

// MARK: 첫 화면

struct CheotView: View {
    let gagi: (Hwamyeon) -> Void
    @ObservedObject private var bang = Bang.shared
    @ObservedObject private var ollim = ByodOllim.shared
    @StateObject private var st = SangtaeBogi()
    @State private var meomchumDaegi = Date.distantPast
    @State private var meomchumMal = false
    @State private var deo = false
    @State private var malsoriOn = Malsori.shared.kyeojim
    @State private var flintOn = Flint.flintInga   // 1.2.0
    @State private var songchulOn = false   // 1.14.0
    @State private var neomBoim = false     // 1.16.2
    @State private var hyeonPonOn = Flint.hyeonPon   // 1.14.0
    @State private var hyeonGi = 0   // 1.14.0
    @State private var kiugiOn = true   // 1.14.0
    @State private var tteugiGeul = "듣기 화면 저절로 뜨기: 공유기에 붙어 있지 않습니다"   // 1.16.0
    @State private var konsolGeul = "음향 콘솔 입력: 공유기에 붙어 있지 않습니다"   // 1.16.0
    @State private var ssimGeul = "송수신기 해설(폰 없이 방송): 공유기 와이파이에 붙으면 여기서 켜고 끕니다"        // 261107 콘솔 쓰임새(현장음 / 수신기 해설). 1.22.0 늘 보임
    @State private var keugiGeul = ""       // 261107 수신기 받는 크기
    @State private var suhsinGeul = ""      // 261107 수신기 해설 송출
    @State private var konsolKeugi = -1
    @State private var suhsinKeu = false
    @State private var inetGeul = ""        // 261107 플 인터넷 방송 상태
    @State private var hsBoim = false       // 261107 핫스팟 넣는 칸 열림
    @State private var hsIreum = ""
    @State private var hsBimil = ""
    @State private var wifiHaebon = Date.distantPast   // 1.16.0
    @AppStorage("haengsa_jemok") private var haengsaJemok = ""   // 1.3.0
    @AppStorage("haeseolsa") private var haeseolsa = ""
    @AppStorage("haeseolsa_phone") private var haeseolsaPhone = ""   // 1.5.0 인터넷 방송에 씀(협회 명단 번호)
    @AppStorage("haeseolsa_phone_jamgeum") private var phoneJamgeum = false   // 261106 번호를 한 번 넣으면 칸을 닫음(열린 숫자 자판에 손이 닿아 숫자가 붙던 일, 이사장님 승인)
    @State private var hamkkeOn = InteonetBonaegi.hamkke   // 1.5.0
    @State private var keugiOn = JadongKeugi.on   // 1.9.2 소리 자동 맞춤
    @State private var keugiDan = JadongKeugi.dan   // 1.19.0 나가는 소리 크기
    @State private var chwalyeong = ChwalyeongBanghyang.goreum   // 1.22.0 촬영 방향
    @State private var opusOn = OpusSori.on   // 1.10.0 소리 방식 오푸스(시험)
    // 1.17.1 (261116, 이사장님 「보이스오버가 이 앱에서는 유난히 말을 안 들어」) 1초 셈은 화면 상태가 아니게 — @State 로 두어 1초마다 첫 화면 전체를 다시 그려 보이스오버 손놀림을 방해했음
    private static var tikSu = 0
    @State private var damgim = Jaryo.damgimMal
    @State private var jeomgeomGeul = ""
    @State private var jeomgeomBoim = false
    @State private var pdGoreumBoim = false   // 1.20.0
    @State private var gigiGeul = ""
    @State private var gigiBoim = false
    @State private var gongyugiGeul = ""      // 1.9.0 공유기 확인 창
    @State private var gongyugiBoim = false
    @State private var gongyugiWae = ""       // 1.20.2 로컬 네트워크 허용만 설정 앱에서 켤 수 있음 — 그때만 설정 열기
    @State private var salpineunJung = false
    @AppStorage("yeongsang_nokhwa") private var yeongsangOn = false   // 1.9.0 (261024-BI11) 무대 영상 녹화
    @State private var yeongsangJul = ""
    @State private var bogiPan: AVCaptureVideoPreviewLayer? = nil   // 1.15.0 (261105-BI19) 보내는 영상 보기
    @State private var bogiBanghyang: AVCaptureVideoOrientation = .landscapeRight
    @AccessibilityFocusState private var bangChojeom: Bool
    @AccessibilityFocusState private var deoChojeom: Bool
    private let tik = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var bangDanchuGeul: String {
        if meomchumMal { return "한 번 더 누르면 방송을 멈춥니다" }
        return bang.kyeojim ? "현장 방송 멈추기" : "현장 방송 시작"   // 1.20.0 이름(BYOD 방송)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HyeophoeMeori(ireum: "LVD 송출")
                // 1.3.0 행사 이름과 현장영상해설사(녹음 이름·다시듣기 제목·결과보고에 쓰임, 한 번 넣으면 기억), 1.5.0 두 방식 모두·전화번호(인터넷 방송)
                // 1.20.0 (261129 새방클, 이사장님 승인 「1」 고르고 누를 것 줄이기) 방송 전 첫 화면은 「무엇을 하실지」만 — 해설사 한 줄, 행사 이름, 큰 단추 셋, 더 보기.
                // 방송 중에만 쓰는 것(송출·현장 점검·피디 화면·관계자 큐알)은 현장 방송을 시작한 뒤에만 보임. 없앤 기능은 없음(무대 영상 녹화·이름 번호 바꾸기는 더 보기로)
                if phoneJamgeum && haeseolsaPhone.filter({ $0.isNumber }).count >= 10 {
                    if haeseolsa.trimmingCharacters(in: .whitespaces).isEmpty { Kan(ireum: "현장영상해설사 이름", gap: $haeseolsa) }
                    Geul((haeseolsa.trimmingCharacters(in: .whitespaces).isEmpty ? "" : haeseolsa + " 해설사님, ") + "전화번호 끝 " + String(haeseolsaPhone.filter({ $0.isNumber }).suffix(4)).map { String($0) }.joined(separator: " "))
                } else {
                    Kan(ireum: "현장영상해설사 이름", gap: $haeseolsa)
                    Kan(ireum: "현장영상해설사 전화번호 (인터넷 방송에 꼭 필요합니다)", gap: $haeseolsaPhone, pan: .phonePad)
                    Danchu(geul: "번호 다 넣었습니다") { beonhoDatgi() }
                }
                if yeongsangOn { Geul("무대 영상 녹화 켜짐") }
                Kan(ireum: "행사 이름 (비워 두면 날짜와 시각)", gap: $haengsaJemok)
                Danchu(geul: bangDanchuGeul, keun: true, norang: true) { bangNureum() }
                    .accessibilityFocused($bangChojeom)
                if bang.kyeojim && !hyeonPonOn {   // 1.14.0 (261104-BI18) 송출 시작
                    Danchu(geul: songchulOn ? "송출 멈춤" : "송출 시작", keun: true, norang: true) { songchulNureum() }
                }
                if let p = bogiPan, bang.kyeojim {   // 1.15.0 무대 영상 녹화 중에는 찍히는 화면이 보임
                    let sero = bogiBanghyang == .portrait || bogiBanghyang == .portraitUpsideDown
                    MudaeBogi(pan: p, banghyang: bogiBanghyang)
                        .aspectRatio(sero ? 9.0 / 16.0 : 16.0 / 9.0, contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: sero ? 360 : nil)
                        .accessibilityHidden(true)
                }
                Geul(st.geul, gulgeum: true)
                if !yeongsangJul.isEmpty { Geul(yeongsangJul) }   // 1.9.0 (261024-BI11) 무대 영상 녹화 한 줄
                if !bang.inteonet.isEmpty { Geul(bang.inteonet) }   // 1.5.0 함께 나가는 인터넷 방송
                else if !bang.kyeojim && hamkkeOn && haeseolsaPhone.filter({ $0.isNumber }).count < 9 {   // 1.9.0 방송 전에도 분명히(대조표 송출 3번)
                    Geul("인터넷 방송: 현장영상해설사 전화번호가 비어 있어, 이대로면 BYOD 방송만 나가고 인터넷 방송은 나가지 않습니다. 위 전화번호 칸에 협회 명단의 번호를 넣으십시오.", saek: Saek.norang)
                }
                if bang.kyeojim {   // 1.20.0 방송 중에만
                    Danchu(geul: "현장 점검") { hyeonjangJeomgeom() }
                    Danchu(geul: "피디 화면") { pdGoreumBoim = true }   // 1.20.0 이 폰에서 열기·노트북 큐알을 하나로
                    Danchu(geul: "관계자 붙이기 큐알 보기") { gwanQrBogi() }
                }
                Danchu(geul: "인터넷 방송 시작", keun: true) { gagi(.live) }   // 1.20.0 (공유기 없이)
                // 261109 「TV해설방송 하기」는 앱스토어 지침(방송사 허락)으로 아이폰 앱에서 뺌. 누리집과 안드로이드에는 그대로
                Danchu(geul: "교육 녹화 시작", keun: true) { gagi(.gyoyuk) }   // 1.20.0
                if let p = ollim.saePan {
                    Danchu(geul: "LVD 송출 새 판 \(p)이 나왔습니다. 두드리면 \(ByodOllim.gos)에서 업데이트합니다") { ollim.yeolgi() }
                }
                if !st.juso.isEmpty {
                    Geul(Flint.flintInga ? "듣기 화면 주소(앱이 없는 폰은 와이파이에 붙은 뒤 이 주소를 엶)" : "듣기 주소", saek: Saek.yeonhan).accessibilityHidden(true)
                    Text(st.juso).font(.title2.weight(.bold)).foregroundStyle(Saek.norang)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel((Flint.flintInga ? "듣기 화면 " : "듣기 주소 ") + st.juso)
                }
                if !st.yocheong.isEmpty {
                    Geul(st.yocheong, gulgeum: true, saek: Saek.norang)
                }
                Danchu(geul: deo ? "더 보기 접기" : "더 보기") {
                    deo.toggle()
                    if deo { peulDanchuGochigi(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { deoChojeom = true } }
                }
                if deo {
                    Danchu(geul: yeongsangOn ? "무대 영상 녹화: 켜짐. 누르면 끕니다" : "무대 영상 녹화: 꺼짐. 누르면 켭니다") { yeongsangBakkugi() }   // 1.20.0 첫 화면에서 옮김
                    Danchu(geul: "이름과 전화번호 바꾸기") { phoneJamgeum = false; malhagi("이름과 전화번호 칸을 열었습니다. 첫 화면 위에서 고치신 뒤 번호 다 넣었습니다 단추를 누르십시오.") }   // 1.20.0
                    if !bang.kyeojim { Danchu(geul: "현장 점검 (방송 전에 미리 살피기)") { hyeonjangJeomgeom() } }   // 1.20.0
                    // 1.22.0 (261209 이사장님 지시) 송수신기 해설(폰 없이 방송) 때는 현장 방송 시작을 누르지 않으므로 피디 화면(행운권 추첨·참석·명단)을 여기서도 엶
                    if !bang.kyeojim { Danchu(geul: "피디 화면: 행운권 추첨·참석·명단 (방송 전, 송수신기 해설 때)") { pdBangJeon() } }
                    Danchu(geul: "접속 도구: 엔에프시 태그와 큐알코드") { gagi(.jeopsok) }
                    Danchu(geul: "지난 행사 기록 (녹음과 결과보고)") { gagi(.haengsa) }   // 1.3.0
                    Danchu(geul: "플린트 2 준비하기 (공유기 처음 한 번)") { gagi(.flintJunbi) }   // 1.16.0
                        .accessibilityFocused($deoChojeom)
                    Danchu(geul: "BYOD 방송 서버 확인하기") { flintHwagin() }   // 1.2.0
                    Danchu(geul: hamkkeOn ? "BYOD 방송과 함께 인터넷 방송: 켜짐. 누르면 끕니다" : "BYOD 방송과 함께 인터넷 방송: 꺼짐. 누르면 켭니다") { hamkkeBakkugi() }   // 1.5.0
                    Danchu(geul: keugiOn ? "소리 자동 맞춤(작은 해설 소리 키우기): 켜짐. 누르면 끕니다" : "소리 자동 맞춤(작은 해설 소리 키우기): 꺼짐. 누르면 켭니다") { keugiBakkugi() }   // 1.9.2
                    Danchu(geul: "나가는 소리 크기: \(JadongKeugi.danMal(keugiDan)). 누르면 다음은 \(JadongKeugi.danMal((keugiDan + 1) % 3))") { keugiDanBakkugi() }   // 1.19.0 (261126-BI30)
                    Danchu(geul: "촬영 방향: \(ChwalyeongBanghyang.goreumMal(chwalyeong)). 누르면 다음은 \(ChwalyeongBanghyang.goreumMal(ChwalyeongBanghyang.daeum(chwalyeong)))") { chwalyeongBakkugi() }   // 1.22.0 (261209-BI37)
                    Danchu(geul: opusOn ? "소리 방식 오푸스(시험): 켜짐. 누르면 끕니다" : "소리 방식 오푸스(시험): 꺼짐. 누르면 켭니다") { opusBakkugi() }   // 1.10.0
                    Danchu(geul: "기기 점검: 소리 장치와 연결 보기") { gigiGeul = Sori.gigiJeomgeom(); gigiBoim = true }
                    Danchu(geul: "새로고침") { saerogochim() }
                    Danchu(geul: ollim.seoljeongGeul) { ollim.seoljeongNureum() }
                    Danchu(geul: malsoriOn ? "프로그램 말소리 끄기" : "프로그램 말소리 켜기") { malsoriBakkugi() }
                    Danchu(geul: "도움말") { gagi(.doumal) }
                    Danchu(geul: hyeonPonOn ? "이 아이폰은 무대 현장음 폰: 켜짐. 누르면 끕니다" : "이 아이폰은 무대 현장음 폰: 꺼짐. 누르면 켭니다") {   // 1.14.0
                        if bang.kyeojim { malhagi("방송을 멈춘 뒤 눌러 주십시오."); return }
                        hyeonPonOn.toggle(); Flint.hyeonPon = hyeonPonOn
                        malhagi(hyeonPonOn ? "무대 현장음 폰으로 정했습니다. 현장 방송 시작을 누르면 현장음을 공유기로 보냅니다." : "해설 폰으로 돌아왔습니다.")
                    }
                    Danchu(geul: ["현장음 크기: 보통. 누르면 작게", "현장음 크기: 작게. 누르면 크게", "현장음 크기: 크게. 누르면 끕니다", "현장음 크기: 끔. 누르면 보통"][hyeonGi]) { hyeonGiBakkugi() }
                    Danchu(geul: kiugiOn ? "플 소리 키우기: 켜짐. 누르면 끕니다" : "플 소리 키우기: 꺼짐. 누르면 켭니다") { kiugiBakkugi() }
                    Danchu(geul: tteugiGeul) { tteugiBakkugi() }   // 1.16.0
                    Danchu(geul: konsolGeul) { konsolBakkugi() }   // 1.16.0
                    // 261107 (이사장님 승인) 수신기 해설 — 방송을 시작하지 않고 플 상태만 보고 조절
                    if !ssimGeul.isEmpty { Danchu(geul: ssimGeul) { ssimBakkugi() } }
                    if !keugiGeul.isEmpty { Danchu(geul: keugiGeul) { suKeugiBakkugi() } }
                    if !suhsinGeul.isEmpty { Danchu(geul: suhsinGeul) { suhsinSongchul() } }
                    // 261107 (이사장님 승인) 폰 없이 인터넷 방송 — 핫스팟을 공유기에 기억시킴
                    if !inetGeul.isEmpty { Geul(inetGeul) }
                    if !inetGeul.isEmpty {
                        Danchu(geul: hsBoim ? "플 인터넷 핫스팟 칸 닫기" : "플 인터넷: 핫스팟 넣기") { hsBoim.toggle() }
                        if hsBoim {
                            Kan(ireum: "핫스팟 이름(직원 폰의 개인용 핫스팟 이름)", gap: $hsIreum)
                            Kan(ireum: "핫스팟 비밀번호", gap: $hsBimil)
                            Danchu(geul: "플에 핫스팟 기억시키기") { hsNeoki() }
                        }
                    }
                    Geul("피디 번호 \(HyeonjangGil.shared.pdKey)", saek: Saek.yeonhan)   // 1.9.0 (261024-BI11) 다른 폰에서 피디 화면을 열 때 씀
                    Geul("LVD 송출 아이폰 \(Bang.PAN)판, 빌드 \(Bang.BILD)", saek: Saek.yeonhan)
                    Geul(damgim, saek: Saek.yeonhan)
                }
            }
            .padding(20)
        }
        .accessibilityAction(.escape) {
            if deo { deo = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { bangChojeom = true } }
            else { allyeo("첫 화면입니다. 홈으로 나가도 방송은 계속됩니다.") }
        }
        .onAppear {
            HaengsaOlligi.shared.allim = { t in if Malsori.shared.kyeojim { Malsori.shared.mal(t) } else { allyeo(t) } }   // 1.3.0
            st.gochigi(baro: true)
            let pn = haeseolsaPhone.filter { $0.isNumber }.count; if pn == 10 || pn == 11 { phoneJamgeum = true }   // 261106 이미 바른 번호가 있으면 칸을 닫아 둠
            if Jaryo.pail("deut.html") == nil || Jaryo.pail("pd.html") == nil { Jaryo.batgi { _ in damgim = Jaryo.damgimMal } }   // 듣는 화면(1.9.0 피디 화면)을 한 번도 받지 못했으면 조용히 받아 둠
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { bangChojeom = true }
        }
        .onReceive(tik) { _ in
            if meomchumMal && Date().timeIntervalSince(meomchumDaegi) > 5 { meomchumMal = false }
            st.gochigi(baro: false)
            // 1.3.0 배프에 아직 못 올린 행사가 있으면 1분마다 다시 올려 봄
            Self.tikSu += 1
            if Self.tikSu % 60 == 0 && !bang.kyeojim && (HaengsaOlligi.nameum || !GamchumDaegi.mokrok.isEmpty) { HaengsaOlligi.shared.sijak(maegam: false) }   // 1.5.0 감출 인터넷 녹음도
            if Self.tikSu % 10 == 3 && !bang.kyeojim && BangIl.anKkeutnam { BangIl.shared.anKkeutnanMaegam() }   // 1.17.2 방송 끝 없이 꺼진 지난 방송 — 10초마다 플에 붙었는지 보고 마감
            // 1.9.0 (261024-BI11) 무대 영상 녹화 — 한 줄은 바뀔 때만 고침(읽어 주지는 않음, 문제는 녹화 쪽이 한 번 알림), 못 올린 영상은 1분마다 다시
            let yj = YeongsangNokhwa.shared.sangtaeMal
            if yj != yeongsangJul { yeongsangJul = yj }
            let bp = YeongsangNokhwa.shared.bogiPan ?? InteonetYeongsang.shared.bogiPan   // 1.15.0, 1.17.0 인터넷으로 나가는 영상도 보여 줌
            if bp !== bogiPan { bogiPan = bp }
            let bb = YeongsangNokhwa.shared.bogiBanghyang
            if bb != bogiBanghyang { bogiBanghyang = bb }
            if Self.tikSu % 60 == 30 && !bang.kyeojim && YeongsangOlligi.nameum { YeongsangOlligi.shared.sijak() }
        }
        .confirmationDialog("피디 화면", isPresented: $pdGoreumBoim, titleVisibility: .visible) {   // 1.20.0
            Button("이 폰에서 피디 화면 열기") { pdHwamyeonYeolgi() }
            Button("노트북에서 열 큐알 보기") { pdQrBogi() }
            Button("닫기", role: .cancel) { }
        }
        .alert("현장 점검", isPresented: $jeomgeomBoim) {
            Button("닫기", role: .cancel) { }
            Button("다시 점검") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { hyeonjangJeomgeom() } }
            Button("결과 복사") { UIPasteboard.general.string = jeomgeomGeul; malhagi("현장 점검 결과를 복사했습니다.") }
        } message: {
            Text(jeomgeomGeul)
        }
        .alert("방송 넘겨받기", isPresented: $neomBoim) {   // 1.16.2
            Button("넘겨받기") { bang.neomgyeoMul = ""; FlintBonaegi.shared.neomgyeoBatgi() }
            Button("그만두기", role: .cancel) { bang.neomgyeoMul = ""; BangIl.shared.kkeugi() }
        } message: {
            Text("이미 \(bang.neomgyeoMul) 기기가 방송 중입니다. 넘겨받으면 그 기기는 방송을 멈춥니다.")
        }
        .onChange(of: bang.neomgyeoMul) { v in
            if !v.isEmpty { neomBoim = true; malhagi("이미 \(v) 기기가 방송 중입니다. 넘겨받을지 골라 주십시오.") }
        }
        .alert("공유기 확인", isPresented: $gongyugiBoim) {   // 1.9.0
            Button("닫기", role: .cancel) { }
            Button("다시 살피기") { gongyugiSalpigo() }   // 1.14.0 공유기 없이는 시작하지 않음
            // 1.20.2 (261203-BI35, 새방클, 이사장님 지시 261203 「설정화면으로 가고 오고 하는 일 없게」) 와이파이는 앱이 붙음 — 설정 앱은 로컬 네트워크 허용 때만
            if gongyugiWae == "local_geobu" {
                Button("설정 열기") { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }
            } else {
                Button("와이파이 다시 붙기") { wifiHaebon = .distantPast; gongyugiSalpigo() }
            }
        } message: {
            Text(gongyugiGeul)
        }
        .alert("기기 점검", isPresented: $gigiBoim) {
            Button("닫기", role: .cancel) { }
            Button("결과 복사") { UIPasteboard.general.string = gigiGeul; malhagi("기기 점검 결과를 복사했습니다.") }
        } message: {
            Text(gigiGeul)
        }
    }

    private func malhagi(_ t: String) { Malsori.shared.mal(t) }

    // 1.9.0 (261024-BI11) 무대 영상 녹화 켜고 끄기 — 켤 때 카메라 허락을 미리 물음. 방송 중이면 바로 시작·멈춤
    private func yeongsangBakkugi() {
        yeongsangOn.toggle()
        if yeongsangOn {
            YeongsangNokhwa.heorakMutgi { ok in
                if !ok {
                    malhagi("카메라 허락이 없어 무대 영상을 녹화할 수 없습니다. 아이폰 설정, LVD 송출, 카메라를 켜 주십시오.")
                    return
                }
                if bang.kyeojim { BangIl.shared.yeongsangSijak(); malhagi("무대 영상 녹화를 시작합니다. 녹화 동안 화면을 켜 두십시오.") }
                else { malhagi("무대 영상 녹화를 켰습니다. BYOD 방송을 시작하면 뒤 카메라로 함께 녹화합니다. 녹화 동안 화면을 켜 두십시오.") }
            }
        } else {
            if bang.kyeojim { YeongsangNokhwa.shared.kkeugi() }
            malhagi(bang.kyeojim ? "무대 영상 녹화를 멈추었습니다. BYOD 방송은 그대로 계속됩니다." : "무대 영상 녹화를 껐습니다.")
        }
    }

    // 1.9.0 (261024-BI11) 피디 화면 — 아이피타임 방식에서 이 아이폰이 방송 서버일 때, 사파리로 http://127.0.0.1:8080/pd?k=피디 번호
    /// 피디 화면을 열 수 있는가 — 안 되면 까닭 한 줄
    private func hyeonjangMotham() -> String? {
        if Flint.flintInga { return "관계자 붙이기는 피디 화면 안에 있습니다. 피디 화면 단추를 누르십시오." }
        if !bang.kyeojim || !Seobeo.shared.dolgo { return "피디 화면과 관계자 붙이기는 BYOD 방송을 시작한 뒤에 쓸 수 있습니다. 먼저 현장 방송 시작을 누르십시오." }
        return nil
    }

    private func pdHwamyeonYeolgi() {
        // 1.16.0 (261105-BI20) 플린트 2 공유기의 피디 화면을 엶 — 예전 판은 아이피타임 방식에서만 열렸음
        Flint.pdMutgi { ok in
            guard ok, let u = URL(string: "\(Flint.JUSO)pd?k=\(Flint.pdBeonho)") else {
                let t = "공유기가 답하지 않습니다. 공유기 와이파이에 붙은 뒤 다시 눌러 주십시오."
                allyeo(t); malhagi(t); return
            }
            UIApplication.shared.open(u)
        }
    }
    private func pdYetHwamyeon() {
        if let m = hyeonjangMotham() { allyeo(m); malhagi(m); return }
        guard let u = URL(string: "http://127.0.0.1:\(Bang.PORT)/pd?k=\(HyeonjangGil.shared.pdKey)") else { return }
        let ap = Jaryo.pail("pd.html") == nil ? "이 아이폰에 피디 화면 파일이 아직 없어 받는 법만 보입니다. 인터넷이 되는 곳에서 더 보기의 새로고침을 누르십시오. " : ""
        let t = ap + "사파리에서 피디 화면을 엽니다. 피디 번호 \(HyeonjangGil.shared.pdKey). 방송은 그대로 계속됩니다. 무대 카메라와 관계자 무전은 아이폰 방송 서버에서는 열리지 않습니다."
        malhagi(t)
        UIApplication.shared.open(u)
    }

    /// 1.22.0 방송 전·송수신기 해설 때 피디 화면 — 플린트 2 와이파이에 붙어 있으면 방송을 시작하지 않아도 공유기의 피디 화면을 엶
    private func pdBangJeon() {
        if Flint.flintInga { pdGoreumBoim = true; return }
        let t = "피디 화면은 플린트 2 공유기 와이파이에 붙었을 때 방송 전에도 열 수 있습니다. 송수신기 해설을 하는 공유기 와이파이에 붙은 뒤 다시 눌러 주십시오. 아이피타임 방식은 현장 방송 시작을 누른 뒤 첫 화면의 피디 화면 단추를 쓰십시오."
        allyeo(t); malhagi(t)
    }

    /// 1.11.0 노트북에서 피디 화면 열기 큐알 — 플린트 2 방식도 됨(공유기에 피디 번호를 물음). 1.22.0 플린트 2는 방송 전·송수신기 해설 때도
    private func pdQrBogi() {
        if !Flint.flintInga && (!bang.kyeojim || !Seobeo.shared.dolgo) { let m = "노트북에서 피디 화면 열기는 BYOD 방송을 하는 동안 쓸 수 있습니다. 먼저 현장 방송 시작을 누르십시오."; allyeo(m); malhagi(m); return }
        gagi(.pdQr)
    }

    private func gwanQrBogi() {
        if let m = hyeonjangMotham() { allyeo(m); malhagi(m); return }
        gagi(.gwanQr)
    }

    private func hyeonjangJeomgeom() {
        let t = Hyeonjang.geul()
        jeomgeomGeul = t
        jeomgeomBoim = true
        if let cheot = t.split(separator: "\n").first { malhagi(String(cheot)) }
    }

    private func bangNureum() {
        if bang.kyeojim {
            if !meomchumMal || Date().timeIntervalSince(meomchumDaegi) > 5 {
                meomchumDaegi = Date()
                meomchumMal = true
                allyeo("한 번 더 누르면 방송을 멈춥니다.")
                malhagi("한 번 더 누르면 방송을 멈춥니다.")
                return
            }
            meomchumMal = false
            BangIl.shared.kkeugi()
            malhagi("방송을 멈추었습니다.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { st.gochigi(baro: true) }
            return
        }
        gongyugiSalpigo()
    }

    // 1.9.0 (261024-BI11, 이사장님 지시 2026-10-23 「직원이 헷갈려 한다, 더 간단하게」)
    // ① 붙은 공유기를 앱이 스스로 알아냄(플린트 2 방송 서버가 답하면 플린트 2, 아니면 아이피타임)
    // ② 방송 공유기가 아닌 와이파이(사무실 와이파이 등)에 붙어 있으면 시작 전에 분명히 알리고 묻습니다
    private func gongyugiSalpigo() {
        if salpineunJung { return }
        salpineunJung = true
        allyeo("붙은 공유기를 살피고 있습니다.")
        Flint.dasiMutgi("/status") { j in
            DispatchQueue.main.async {
                salpineunJung = false
                if j != nil { flintOn = true; sijakhagi(); return }
                // 1.16.0 (261105-BI20, 이사장님 승인) 어디서 막혔는지 말하고 기록, 와이파이에 붙어 있지 않으면 저절로 붙어 봄
                MangWae.salpigi { wae, mal in
                    ByodGirok.shared.namgi("flint_mot_chatgi", ["wae": wae, "mal": mal])
                    ByodGirok.shared.jeojang()
                    gongyugiWae = wae
                    if (wae == "wifi_eopseum" || wae == "dareun_wifi") && Date().timeIntervalSince(wifiHaebon) > 15 {   // 1.20.2 누를 때마다 붙어 봄(되풀이만 15초 막음)
                        wifiHaebon = Date()
                        let t = "와이파이 \(Flint.SSID) 에 붙어 봅니다. 아이폰이 연결할지 물으면 연결을 누르십시오."
                        allyeo(t); malhagi(t)
                        Flint.wifiButgi { ok in
                            if ok { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { gongyugiSalpigo() } }
                            else { gongyugiGeul = mal; gongyugiBoim = true; malhagi(mal) }
                        }
                        return
                    }
                    gongyugiGeul = mal; gongyugiBoim = true; malhagi(mal)
                }
            }
        }
    }

    // 1.16.0 듣기 화면 저절로 뜨기, 음향 콘솔 입력 — 방송 전에도 공유기에 붙어 있으면 바꿈
    private func peulDanchuGochigi() {
        Flint.mutgi("/status") { j in
            DispatchQueue.main.async {
                switch j?["ttuigi"] as? String {
                case "ttuim": tteugiGeul = "듣기 화면 저절로 뜨기: 켜짐. 누르면 끕니다"
                case "cheok": tteugiGeul = "듣기 화면 저절로 뜨기: 꺼짐. 누르면 켭니다"
                default: tteugiGeul = "듣기 화면 저절로 뜨기: 공유기에 붙어 있지 않습니다"
                }
                if j == nil { konsolGeul = "음향 콘솔 입력: 공유기에 붙어 있지 않습니다" }
                else if let k = j?["konsol"] as? Int {
                    konsolGeul = k == 1 ? "음향 콘솔 입력: 씀, \(j?["konsol_mal"] as? String ?? ""). 누르면 안 씁니다" : "음향 콘솔 입력: 안 씀. 누르면 씁니다"
                } else { konsolGeul = "음향 콘솔 입력: 공유기 새 판이 필요합니다" }
                // 261107 수신기 해설 — 공유기 1.9.5부터
                if let ss = j?["konsol_ssim"] as? String {
                    let hs = ss == "haeseol"
                    ssimGeul = hs ? "송수신기 해설(폰 없이 방송): 켜짐. 누르면 끄고 현장음으로" : "송수신기 해설(폰 없이 방송): 꺼짐(현장음). 누르면 켭니다"   // 1.22.0 이름을 쉽게(이사장님 「왜 찾을 수가 없고」)
                    konsolKeugi = j?["konsol_keugi"] as? Int ?? -1
                    let kg: String = konsolKeugi < 0 ? "그대로" : "\(konsolKeugi)퍼센트"
                    keugiGeul = "수신기 받는 크기: " + kg + ". 누르면 바꿉니다"
                    suhsinKeu = j?["keu"] as? Bool ?? false
                    let on = j?["suhsin"] as? Bool ?? false
                    let kkeut: String = suhsinKeu ? "멈춥니다" : "켭니다"
                    if !hs { suhsinGeul = "" }
                    else if !on { suhsinGeul = "수신기 해설: 소리가 오지 않습니다. 누르면 송출을 " + kkeut }
                    else if suhsinKeu { suhsinGeul = "수신기 해설 송출: 나가는 중. 누르면 멈춥니다" }
                    else { suhsinGeul = "수신기 해설 송출: 멈춤. 누르면 내보냅니다" }
                } else { ssimGeul = j == nil ? "송수신기 해설(폰 없이 방송): 공유기 와이파이에 붙으면 여기서 켜고 끕니다" : "송수신기 해설(폰 없이 방송): 공유기 새 판이 필요합니다"; keugiGeul = ""; suhsinGeul = "" }   // 1.22.0 공유기에 붙지 않아도 단추가 보이게
                // 261107 플 인터넷 방송 — 공유기 1.9.6부터. 상태를 볼 때 번호도 넘겨 둠
                if let it = j?["inet"] as? [String: Any] {
                    let bm = it["mal"] as? String ?? ""
                    let bm2: String = bm.isEmpty ? "나가지 않음" : bm
                    let bh: String = it["beonho"] as? String ?? "없음"
                    let hs: String = it["hotspot"] as? String ?? "없음"
                    let hm: String = it["hotspot_mal"] as? String ?? ""
                    inetGeul = "플 인터넷 방송: \(bm2). 번호 \(bh). 핫스팟 \(hs), \(hm)"
                    Flint.beonhoNeomgigi()
                } else { inetGeul = "" }
            }
        }
    }
    private func ssimBakkugi() {
        Flint.mutgi("/status") { j in
            DispatchQueue.main.async {
                guard let j = j, let ss = j["konsol_ssim"] as? String else { let t = "공유기가 답하지 않거나 판이 낮습니다. 공유기 1.9.5부터 쓸 수 있습니다."; allyeo(t); malhagi(t); return }
                let hs = ss != "haeseol"
                peulBakkugi(hs ? "/konsol?ssim=haeseol&v=1" : "/konsol?ssim=hyeon",
                            hs ? "수신기 해설로 바꿨습니다. 허브에 꽂은 수신기 소리를 공유기가 곧바로 해설로 내보냅니다. 이 폰에서 BYOD 방송을 시작하면 폰 해설이 먼저입니다." : "현장음으로 바꿨습니다. 허브 소리는 인터넷 방송에 섞는 현장음으로 씁니다.")
            }
        }
    }
    private func hsNeoki() {
        let i = hsIreum.trimmingCharacters(in: .whitespaces)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        Flint.seoljeong(["hs_ssid": i, "hs_pw": hsBimil, "beonho": InteonetBonaegi.jeonhwa]) { j in
            let t: String = j == nil ? "공유기가 답하지 않습니다. 공유기 와이파이에 붙은 뒤 다시 눌러 주십시오."
                : (i.isEmpty ? "핫스팟을 지웠습니다." : "\(i) 핫스팟을 공유기에 기억시켰습니다. 그 핫스팟이 켜지면 공유기가 저절로 붙습니다.")
            if j != nil { hsBoim = false; hsBimil = "" }
            if Malsori.shared.kyeojim { malhagi(t) } else { allyeo(t) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { peulDanchuGochigi() }
        }
    }
    private func suKeugiBakkugi() {   // 261107 수신기 받는 크기(1.9.2 소리 자동 맞춤의 keugiBakkugi 와 다름)
        let k = [30, 50, 70, 90]
        let sae = konsolKeugi < 0 ? 50 : k[((k.firstIndex(of: konsolKeugi) ?? -1) + 1) % k.count]
        peulBakkugi("/konsol?keugi=\(sae)", "수신기 받는 크기를 \(sae)퍼센트로 바꿨습니다. 소리가 찌그러지면 줄이고 작으면 키우십시오.")
    }
    private func suhsinSongchul() {
        let sae = !suhsinKeu
        peulBakkugi("/cue?v=\(sae ? 1 : 0)", sae ? "수신기 해설을 내보냅니다." : "수신기 해설을 멈췄습니다. 듣는 분께는 대기 음악과 안내가 나갑니다.")
    }
    private func peulBakkugi(_ gil: String, _ doem: String) {
        Flint.pdMutgi { ok in
            Flint.mutgi(gil + "&k=" + Flint.pdBeonho) { j in
                DispatchQueue.main.async {
                    let t = (ok && j != nil) ? doem : "바꾸지 못했습니다. 공유기 판이 1.9.0보다 낮으면 방송을 시작한 뒤에 눌러 주십시오."
                    if Malsori.shared.kyeojim { malhagi(t) } else { allyeo(t) }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { peulDanchuGochigi() }
                }
            }
        }
    }
    private func tteugiBakkugi() {
        Flint.mutgi("/status") { j in
            DispatchQueue.main.async {
                guard let j = j else { let t = "공유기가 답하지 않습니다. 공유기 와이파이에 붙은 뒤 다시 눌러 주십시오."; allyeo(t); malhagi(t); return }
                let kyeo = (j["ttuigi"] as? String) != "ttuim"
                peulBakkugi("/bangsik?v=\(kyeo ? 0 : 1)", kyeo ? "듣기 화면 저절로 뜨기를 켰습니다. 이제 와이파이에 붙는 폰에 듣기 화면이 뜹니다." : "듣기 화면 저절로 뜨기를 껐습니다.")
            }
        }
    }
    private func konsolBakkugi() {
        Flint.mutgi("/status") { j in
            DispatchQueue.main.async {
                guard let j = j else { let t = "공유기가 답하지 않습니다. 공유기 와이파이에 붙은 뒤 다시 눌러 주십시오."; allyeo(t); malhagi(t); return }
                guard let k = j["konsol"] as? Int else { let t = "공유기 판이 낮습니다. 공유기에 새 방송 서버를 넣은 뒤에 쓸 수 있습니다."; allyeo(t); malhagi(t); return }
                let sseum = k != 1
                peulBakkugi("/konsol?v=\(sseum ? 1 : 0)", sseum ? "음향 콘솔 입력을 씁니다. 유에스비 소리 장치를 플린트 2에 꽂으십시오." : "음향 콘솔 입력을 쓰지 않습니다.")
            }
        }
    }

    // 1.14.0 (261104-BI18, 이사장님 지시 2026-11-04) 송출 시작 — 그 전에는 현장 듣기 화면에 대기 음악, 인터넷으로는 안 나감
    private func songchulNureum() {
        let sae = !songchulOn
        Flint.dasiMutgi("/cue?v=\(sae ? 1 : 0)&k=\(Flint.pdBeonho)") { j in
            DispatchQueue.main.async {
                if j == nil { malhagi("공유기가 답하지 않아 송출을 바꾸지 못했습니다. 다시 눌러 주십시오."); return }
                if !sae { Gidarim.meomchumCheoeum() }   // 1.17.2 멈추면 기다림 안내를 처음부터
                songchulOn = sae
                Bang.shared.songchul = sae
                if sae { BangIl.shared.inteonetSijak() }
                malhagi(sae ? "송출을 시작했습니다. 대기 음악이 꺼지고 현장과 인터넷으로 나갑니다." : "송출을 멈추었습니다. 현장 듣기 화면에는 대기 음악이 나갑니다.")
            }
        }
    }

    private func hyeonGiBakkugi() {
        let n = (hyeonGi + 1) % 4
        Flint.dasiMutgi("/hyeongi?mok=\(["0", "-8", "5", "-30"][n])&k=\(Flint.pdBeonho)") { j in
            DispatchQueue.main.async {
                if j == nil { malhagi("공유기가 답하지 않습니다. 방송 중에 다시 눌러 주십시오."); return }
                hyeonGi = n
                malhagi(["현장음 크기 보통", "현장음 크기 작게", "현장음 크기 크게", "현장음 끔"][n])
            }
        }
    }

    private func kiugiBakkugi() {
        let sae = !kiugiOn
        Flint.dasiMutgi("/sorikiugi?on=\(sae ? 1 : 0)&k=\(Flint.pdBeonho)") { j in
            DispatchQueue.main.async {
                if j == nil { malhagi("공유기가 답하지 않습니다. 방송 중에 다시 눌러 주십시오."); return }
                kiugiOn = sae
                malhagi(sae ? "플 소리 키우기를 켰습니다." : "플 소리 키우기를 껐습니다.")
            }
        }
    }

    private func sijakhagi() {
        songchulOn = false
        BangIl.shared.kyeogi { r in
            let itJul = (InteonetBonaegi.hamkke && InteonetBonaegi.jeonhwa.count < 9) ? " 다만 현장영상해설사 전화번호가 비어 있어 인터넷 방송은 나가지 않습니다." : ""
            malhagi((Bang.shared.kyeojim ? (Flint.hyeonPon ? "현장음을 공유기로 보냅니다." : "점검을 시작했습니다. 아직 듣는 분과 인터넷으로 나가지 않습니다. 송출 시작을 누르면 나갑니다.") + " 공유기: " + Flint.gongyugiIreum + "." + itJul : r))
            if !Bang.shared.kyeojim { allyeo(r) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { st.gochigi(baro: true) }
        }
    }

    private func saerogochim() {
        allyeo("나스에서 듣는 화면과 대기 음악을 받고 있습니다.")
        ByodOllim.shared.salpigi()   // 새로고침 한 곳에서 새 판도 함께 살핌
        Jaryo.batgi { r in
            damgim = Jaryo.damgimMal
            if Malsori.shared.kyeojim { malhagi(r) } else { allyeo(r) }
        }
    }

    // 1.2.0 방송 방식 바꾸기 — 방송 중에는 바꾸지 않음. 1.7.0 「공유기: 아이피타임 / 플린트 2」
    private func bangsikBakkugi() {
        if bang.kyeojim { let t = "방송 중에는 공유기를 바꾸지 않습니다. 방송을 멈춘 뒤 눌러 주십시오."; allyeo(t); malhagi(t); return }
        Flint.flintInga = !Flint.flintInga
        flintOn = Flint.flintInga
        let t = "플린트 2로 씁니다."
        allyeo(t); malhagi(t)
        st.gochigi(baro: true)
    }

    // 1.2.0 공유기 방송 서버에 판·듣는 분 수를 물음(준비하기는 안드로이드 BYOD 앱에서)
    private func flintHwagin() {
        allyeo("BYOD 방송 서버에 묻고 있습니다.")
        Flint.mutgi("/status") { j in
            DispatchQueue.main.async {
                let t: String
                if let j = j {
                    t = "BYOD 방송 서버가 답합니다. \(j["pan"] as? String ?? "")판, 듣는 분 \(j["n"] as? Int ?? 0)명. " +
                        ((j["mp3"] as? Bool ?? false) ? "화면을 잠가도 계속 들리는 소리를 쓸 수 있습니다." : "늦음이 가장 적은 소리만 씁니다.")
                } else {
                    t = "BYOD 방송 서버가 답하지 않습니다. 이 아이폰이 와이파이 \(Flint.SSID) 에 붙었는지 보십시오. 새 공유기는 더 보기의 플린트 2 준비하기로 먼저 준비합니다."
                }
                if Malsori.shared.kyeojim { malhagi(t) } else { allyeo(t) }
                jeomgeomGeul = t; jeomgeomBoim = true
            }
        }
    }

    // 261106 전화번호 칸 닫기 — 자판을 내리고 칸을 닫음. 숫자가 10자리보다 적으면 닫지 않고 알림
    private func beonhoDatgi() {
        let n = haeseolsaPhone.filter { $0.isNumber }.count
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        if n >= 10 {
            phoneJamgeum = true
            malhagi("전화번호를 등록했습니다. 바꾸실 때는 더 보기의 이름과 전화번호 바꾸기 단추를 누르십시오.")
        } else {
            malhagi("전화번호가 \(n)자리입니다. 휴대전화 번호를 모두 넣어 주십시오.")
        }
    }

    // 1.5.0 현장 방송과 함께 인터넷 방송 켜고 끄기 — 다음 방송부터
    private func hamkkeBakkugi() {
        let on = !hamkkeOn
        InteonetBonaegi.hamkke = on
        hamkkeOn = on
        let ap: String = on ? "BYOD 방송을 켜면 인터넷 방송도 함께 나갑니다." : "BYOD 방송만 나갑니다. 인터넷 방송은 함께 나가지 않습니다."
        let dwi: String = bang.kyeojim ? " 다음 방송부터 적용됩니다." : ""
        let t = ap + dwi
        allyeo(t); malhagi(t)
    }

    // 1.22.0 (261209-BI37, 이사장님 결정 2026-12-07) 촬영 방향 — 폰 자세 따라 저절로(처음값), 가로로 고정, 세로로 고정 차례로 돎.
    // 무대 영상 녹화는 다음 1분 조각부터, 함께 나가는 인터넷 영상은 곧바로, 교육 녹화·인터넷 방송 화면은 녹화·방송을 시작하기 전에 적용
    private func chwalyeongBakkugi() {
        let g = ChwalyeongBanghyang.daeum(chwalyeong)
        ChwalyeongBanghyang.goreum = g
        chwalyeong = g
        let t: String
        switch g {
        case .jadong: t = "촬영 방향을 폰 자세 따라 저절로 바꿉니다. 폰을 눕혀 들면 가로로, 세워 들면 세로로 찍습니다. 화면 세로 고정을 켜 두셔도 됩니다."
        case .garo: t = "촬영 방향을 가로로 고정했습니다. 폰을 어느 쪽으로 눕혀 들든 가로로 바로 서게 찍습니다."
        case .sero: t = "촬영 방향을 세로로 고정했습니다."
        }
        ByodGirok.shared.namgi("chwalyeong_banghyang", ["goreum": g.rawValue])
        allyeo(t); malhagi(t)
    }

    // 1.19.0 (261126-BI30) 나가는 소리 크기 — 보통, 크게(처음값), 아주 크게 차례로 돎. 방송 중에도 곧바로 적용
    private func keugiDanBakkugi() {
        let d = (keugiDan + 1) % 3
        JadongKeugi.dan = d
        keugiDan = d
        let t = keugiOn ? "나가는 소리 크기를 바꿨습니다. 지금은 \(JadongKeugi.danMal(d))입니다."
                        : "나가는 소리 크기를 바꿨습니다. 지금은 \(JadongKeugi.danMal(d))입니다. 소리 자동 맞춤이 꺼져 있어 지금은 들어오는 그대로 나갑니다. 자동 맞춤을 켜면 적용됩니다."
        allyeo(t); malhagi(t)
    }
    // 1.9.2 (261026-BI13) 소리 자동 맞춤 켜고 끄기 — 방송 중에도 곧바로 적용
    private func keugiBakkugi() {
        let on = !keugiOn
        JadongKeugi.on = on
        JadongKeugi.cheoeum()
        keugiOn = on
        let t = on ? "소리 자동 맞춤을 켰습니다. 들어오는 해설 소리의 평균 크기를 맞춰 최대 16배까지 키워 내보냅니다." : "소리 자동 맞춤을 껐습니다. 들어오는 소리를 그대로 내보냅니다."
        allyeo(t); malhagi(t)
    }

    // 1.10.0 (261026-BI14) 소리 방식 오푸스(시험) 켜고 끄기 — 처음값 꺼짐, 다음 방송부터. 지금 방식(뮤)은 늘 함께 나감
    private func opusBakkugi() {
        let on = !opusOn
        OpusSori.on = on
        opusOn = on
        let t = on ? "오푸스(시험)를 켰습니다. 다음 방송부터 지금 방식과 함께 더 맑은 오푸스 소리도 내보냅니다. 엘브이디 방송 2.7.0 이상은 저절로 오푸스로 듣습니다." + (bang.kyeojim ? " 지금 방송은 그대로이니, 방송을 끝내고 다시 시작하십시오." : "")
                   : "오푸스(시험)를 껐습니다. 다음 방송부터 지금 방식으로만 내보냅니다."
        allyeo(t); malhagi(t)
    }

    private func malsoriBakkugi() {
        let on = !malsoriOn
        Malsori.shared.kyeojim = on
        malsoriOn = on
        allyeo(on ? "프로그램 말소리를 켰습니다." : "프로그램 말소리를 껐습니다.")
    }
}

// MARK: 도움말 화면 — 다섯 개씩, 아래에 더 보기, 그 아래 이전 보기

struct DoumalView: View {
    let dwiro: () -> Void
    @State private var chatgiMal = ""
    @State private var jjok = 0
    @State private var yeollin: Set<String> = []
    @State private var mok: [Doumal.Hang] = Doumal.modu
    @AccessibilityFocusState private var wiChojeom: Bool
    @AccessibilityFocusState private var cheotChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Danchu(geul: "뒤로") { dwiro() }.accessibilityFocused($wiChojeom)
                TextField("도움말 찾기 (낱말을 넣고 엔터)", text: $chatgiMal)
                    .submitLabel(.search)
                    .onSubmit {
                        mok = Doumal.chatgi(chatgiMal)
                        jjok = 0
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheotChojeom = true }
                    }
                    .font(.title3)
                    .padding(10)
                    .foregroundStyle(Saek.geom)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                    .accessibilityLabel("도움말 찾기")
                if mok.isEmpty {
                    Geul("찾는 낱말이 든 도움말이 없습니다. 다른 낱말로 찾아보십시오.")
                        .accessibilityFocused($cheotChojeom)
                } else {
                    let sijak = jjok * 5
                    let ichjjok = Array(mok[sijak..<min(sijak + 5, mok.count)])
                    ForEach(Array(ichjjok.enumerated()), id: \.element.id) { i, h in
                        if i == 0 {
                            Danchu(geul: h.jemok) { yeoldat(h.jemok) }.accessibilityFocused($cheotChojeom)
                        } else {
                            Danchu(geul: h.jemok) { yeoldat(h.jemok) }
                        }
                        if yeollin.contains(h.jemok) { Geul(h.naeyong) }
                    }
                    if sijak + 5 < mok.count {
                        Danchu(geul: "더 보기") { jjok += 1; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheotChojeom = true } }
                    }
                    if jjok > 0 {
                        Danchu(geul: "이전 보기") { jjok -= 1; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheotChojeom = true } }
                    }
                }
                Danchu(geul: "뒤로") { dwiro() }
            }
            .padding(20)
        }
        .accessibilityAction(.escape) { dwiro() }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { wiChojeom = true } }
    }

    private func yeoldat(_ j: String) {
        if yeollin.contains(j) { yeollin.remove(j) } else { yeollin.insert(j) }
    }
}

// MARK: 1.3.0 지난 행사 기록 — 다섯 개씩, 이름을 누르면 결과보고와 녹음 듣기

struct HaengsaView: View {
    let dwiro: () -> Void
    @State private var mok: [HaengsaOlligi.Jul] = HaengsaOlligi.mokrok()
    @State private var jjok = 0
    @State private var yeollin: Set<String> = []
    @State private var deutneun = ""
    @AccessibilityFocusState private var wiChojeom: Bool
    @AccessibilityFocusState private var cheotChojeom: Bool

    private func nalMal(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ko_KR"); f.dateFormat = "M월 d일 a h시 m분"; return f.string(from: d)
    }
    private func gileeMal(_ c: Double) -> String { let n = Int(c); return n >= 60 ? "\(n / 60)분" : "\(n)초" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Danchu(geul: "뒤로") { NokeumDeutgi.shared.meomchum(); dwiro() }.accessibilityFocused($wiChojeom)
                if mok.isEmpty {
                    Geul("아직 담아 둔 행사가 없습니다. 방송을 멈추면 녹음과 결과보고가 여기에 담깁니다.")
                } else {
                    if mok.contains(where: { !$0.olim }) {
                        Danchu(geul: "다시 듣기에 아직 못 올린 것 지금 올리기") { HaengsaOlligi.shared.sijak(maegam: false); allyeo("다시 듣기에 올리고 있습니다.") }
                    }
                    let sijak = jjok * 5
                    let ichjjok = Array(mok[min(sijak, mok.count)..<min(sijak + 5, mok.count)])
                    ForEach(Array(ichjjok.enumerated()), id: \.element.id) { i, x in
                        let geul = "\(x.jemok), \(nalMal(x.sijak)), \(gileeMal(x.gilee)), " + (x.olim ? "다시 듣기에 올림" : "아직 못 올림")
                        if i == 0 {
                            Danchu(geul: geul) { yeoldat(x.sid) }.accessibilityFocused($cheotChojeom)
                        } else {
                            Danchu(geul: geul) { yeoldat(x.sid) }
                        }
                        if yeollin.contains(x.sid) {
                            Geul(HaengsaOlligi.bogo(x.sid))
                            Danchu(geul: deutneun == x.sid ? "녹음 멈추기" : "녹음 듣기") {
                                if deutneun == x.sid { NokeumDeutgi.shared.meomchum(); deutneun = ""; allyeo("녹음을 멈추었습니다.") }
                                else if NokeumDeutgi.shared.teulgi(x.sid) { deutneun = x.sid }
                                else { allyeo("녹음을 틀지 못했습니다.") }
                            }
                        }
                    }
                    if sijak + 5 < mok.count {
                        Danchu(geul: "더 보기") { jjok += 1; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheotChojeom = true } }
                    }
                    if jjok > 0 {
                        Danchu(geul: "이전 보기") { jjok -= 1; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheotChojeom = true } }
                    }
                }
                Danchu(geul: "뒤로") { NokeumDeutgi.shared.meomchum(); dwiro() }
            }
            .padding(20)
        }
        .accessibilityAction(.escape) { NokeumDeutgi.shared.meomchum(); dwiro() }
        .onAppear {
            mok = HaengsaOlligi.mokrok()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { if mok.isEmpty { wiChojeom = true } else { cheotChojeom = true } }
        }
    }

    private func yeoldat(_ sid: String) {
        if yeollin.contains(sid) { yeollin.remove(sid) } else { yeollin.insert(sid) }
    }
}

// MARK: 1.11.0 (261028-BI15, 새방클, 이사장님 승인 2026-10-28) 노트북에서 피디 화면 열기 큐알 — 아이피타임 방식은 이 아이폰 주소, 플린트 2는 공유기 주소

struct PdQrView: View {
    let dwiro: () -> Void
    @State private var juso = ""
    @State private var pk = ""
    @State private var mal = "주소를 만들고 있습니다."
    @State private var qr: UIImage?
    @AccessibilityFocusState private var wiChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Danchu(geul: "뒤로") { dwiro() }.accessibilityFocused($wiChojeom)
                Geul("노트북에서 피디 화면 열기", gulgeum: true)
                Geul("1. 노트북을 방송 공유기(\(Flint.gongyugiIreum))에 무선(와이파이)이나 유선(랜선)으로 붙입니다. 무선이면 그동안 노트북에서 인터넷이 되지 않고, 유선이면 노트북 와이파이로 인터넷을 그대로 씁니다. 랜선은 공유기 뒷면의 따로 떨어진 인터넷 구멍을 피해 나란히 붙은 구멍에 꽂습니다.\n2. 노트북 카메라 앱으로 이 큐알을 비추거나, 크롬 주소 칸에 아래 주소를 칩니다.\n3. 피디 화면이 열리면 참석과 추첨에서 명단을 넣고, 행사장 대형 화면 열기를 눌러 그 창을 빔 쪽으로 옮깁니다.\n방송은 이 아이폰이 맡으므로 노트북이 꺼져도 방송은 계속됩니다.")
                if let q = qr {
                    Image(uiImage: q).resizable().interpolation(.none).scaledToFit()
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("노트북에서 피디 화면 열기 큐알코드")
                } else {
                    Geul(mal, saek: Saek.norang)
                }
                Geul("주소", saek: Saek.yeonhan).accessibilityHidden(true)
                Text(juso).font(.title3.weight(.bold)).foregroundStyle(Saek.norang)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("주소 " + juso)
                if !pk.isEmpty { Geul("피디 번호 " + pk.map { String($0) }.joined(separator: " "), saek: Saek.yeonhan) }
                Danchu(geul: "뒤로") { dwiro() }
            }
            .padding(20)
        }
        .accessibilityAction(.escape) { dwiro() }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { wiChojeom = true }
            if !Flint.flintInga {
                let h = Juso.deutgiJuso().replacingOccurrences(of: "http://", with: "").replacingOccurrences(of: "/", with: "")
                pk = HyeonjangGil.shared.pdKey
                juso = "http://" + (h.isEmpty ? "192.168.0.2:\(Bang.PORT)" : h) + "/pd?k=" + pk
                qr = Jeopsok.qrGeurim(juso)
                UIAccessibility.post(notification: .announcement, argument: "큐알을 띄웠습니다. 할 일과 주소가 큐알 위아래에 있습니다.")
                return
            }
            // 1.22.0 방송 전·송수신기 해설 때도 — 먼저 공유기에 피디 번호를 물음(방송 앱 열쇠로), 안 되면 예전처럼 /beonho
            Flint.pdMutgi { ok in
                if ok && Flint.pdBeonho.count == 4 {
                    pk = Flint.pdBeonho; juso = "http://\(Flint.IP)/pd?k=" + pk; qr = Jeopsok.qrGeurim(juso)
                    UIAccessibility.post(notification: .announcement, argument: "큐알을 띄웠습니다. 할 일과 주소가 큐알 위아래에 있습니다.")
                } else { pdBeonhoYetGil() }
            }
        }
    }

    private func pdBeonhoYetGil() {
        do {
            guard let u = URL(string: "http://\(Flint.IP):\(Flint.WEB)/beonho") else { return }
            var r = URLRequest(url: u); r.timeoutInterval = 4; r.cachePolicy = .reloadIgnoringLocalCacheData
            URLSession.shared.dataTask(with: r) { d, res, _ in
                let k = ((res as? HTTPURLResponse)?.statusCode == 200 ? d.map { String(decoding: $0, as: UTF8.self) } : nil)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                DispatchQueue.main.async {
                    if k.count == 4, k.allSatisfy({ $0.isASCII && $0.isNumber }) {
                        pk = k; juso = "http://\(Flint.IP)/pd?k=" + k; qr = Jeopsok.qrGeurim(juso)
                        UIAccessibility.post(notification: .announcement, argument: "큐알을 띄웠습니다. 할 일과 주소가 큐알 위아래에 있습니다.")
                    } else {
                        mal = "플린트 2 공유기에서 피디 번호를 받지 못했습니다. 방송 공유기에 붙어 소리를 보내는 중인지 확인하고 뒤로 갔다가 다시 누르십시오."
                        UIAccessibility.post(notification: .announcement, argument: mal)
                    }
                }
            }.resume()
        }
    }
}

// MARK: 1.9.0 (261024-BI11) 관계자 붙이기 큐알 — 진행요원·현장영상해설사·무대 카메라가 폰 카메라로 비추면 붙기 화면(/gwan)이 열림

struct GwanQrView: View {
    let dwiro: () -> Void
    @State private var juso = ""
    @State private var qr: UIImage?
    @AccessibilityFocusState private var wiChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Danchu(geul: "뒤로") { dwiro() }.accessibilityFocused($wiChojeom)
                Geul("관계자 붙이기 큐알", gulgeum: true)
                Geul("진행요원, 현장영상해설사, 피디 보조가 이 큐알을 폰 카메라로 비추면 붙기 화면이 열립니다. 역할을 고르고 이름을 적으면 피디 화면의 관계자 목록에 나오고, 피디 화면과 현장영상해설사 화면을 함께 씁니다. " +
                     "듣는 분 폰과 같은 공유기 와이파이에 붙어 있어야 합니다. 아이폰 방송 서버에는 자물쇠(https) 주소가 없어, 무대 카메라와 관계자 무전은 안드로이드 LVD 송출이나 플린트 2에서만 됩니다.")
                if let q = qr {
                    Image(uiImage: q).resizable().interpolation(.none).scaledToFit()
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("관계자 붙이기 큐알코드")
                } else {
                    Geul("큐알을 만들지 못했습니다. 이 아이폰이 공유기에 붙었는지 확인하십시오.", saek: Saek.norang)
                }
                Geul("붙기 주소", saek: Saek.yeonhan).accessibilityHidden(true)
                Text(juso).font(.title3.weight(.bold)).foregroundStyle(Saek.norang)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("붙기 주소 " + juso)
                Danchu(geul: "뒤로") { dwiro() }
            }
            .padding(20)
        }
        .accessibilityAction(.escape) { dwiro() }
        .onAppear {
            juso = HyeonjangGil.shared.gwanJuso(host: "")
            qr = Jeopsok.qrGeurim(juso)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { wiChojeom = true }
        }
    }
}
