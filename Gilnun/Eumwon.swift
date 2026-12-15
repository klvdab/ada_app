// 음악 서비스 연결 — 2.127.0 (261216, 이사장님 지시)
//  ★랜섬으로 「길 위의 음악」(나스 음원)이 초토화됨. 그래서 멜론·지니 등 바깥 음원 서비스에
//   연결해 쓰도록 「틀」을 세움. 오늘은 틀만:
//    ① 서비스 열기(앱이 있으면 앱, 없으면 홈페이지)
//    ② 아이디·비밀번호를 이 폰(키체인)에만 담아 두어 다음부터 자동 로그인(한 번 담으면 지울 때까지)
//    ③ 앞으로 각 서비스가 공개한 방식에 맞춰, 곡 목록·찾기를 큰 글씨·큰 단추로 길눈 안에서 바로 쓰게 이어 붙일 자리
//  비밀번호는 서버로 보내지 않고 폰 키체인에만 둡니다(가족·지인 열쇠와 같은 원칙 — Yeolsoe).
import SwiftUI
import UIKit

struct EumwonSeobiseu: Identifiable {
    let id: String        // 열쇠 저장용 짧은 이름
    let ireum: String     // 보이는 이름
    let juso: String      // 열 주소 — 앱이 있으면 앱으로, 없으면 홈페이지로 이어지는 주소
    let chatgi: String    // 곡·가수 찾기 주소 틀({q} 자리) — 다음 판 간소화 찾기에 씀
}

enum EumwonMok {
    // 주소는 앱-또는-홈페이지로 바로 이어지는 주소(유니버설 링크/홈페이지)
    static let mok: [EumwonSeobiseu] = [
        EumwonSeobiseu(id: "melon",   ireum: "멜론",       juso: "https://www.melon.com",        chatgi: "https://www.melon.com/search/total/index.htm?q={q}"),
        EumwonSeobiseu(id: "genie",   ireum: "지니뮤직",     juso: "https://www.genie.co.kr",      chatgi: "https://www.genie.co.kr/search/searchMain?query={q}"),
        EumwonSeobiseu(id: "bugs",    ireum: "벅스",        juso: "https://music.bugs.co.kr",     chatgi: "https://music.bugs.co.kr/search/integrated?q={q}"),
        EumwonSeobiseu(id: "ytmusic", ireum: "유튜브 뮤직",  juso: "https://music.youtube.com",    chatgi: "https://music.youtube.com/search?q={q}"),
        EumwonSeobiseu(id: "spotify", ireum: "스포티파이",   juso: "https://open.spotify.com",     chatgi: "https://open.spotify.com/search/{q}"),
    ]

    /// 서비스 열기 — 앱이 깔려 있으면 앱으로, 없으면 홈페이지로 이어집니다.
    static func yeolgi(_ s: EumwonSeobiseu) {
        if let u = URL(string: s.juso) {
            UIApplication.shared.open(u) { ok in Girok.shared.namgi("eumwon_yeolgi", ["eo": s.id, "ok": ok]) }
        }
    }
}

/// 연결(자동 로그인) 상태 — 아이디·비밀번호는 폰 키체인(Yeolsoe)에만 담습니다.
final class EumwonYeongyeol: ObservableObject {
    static let shared = EumwonYeongyeol()
    @Published private(set) var sae = 0   // 상태가 바뀌면 화면을 새로 그리게 함

    private func idKi(_ s: EumwonSeobiseu) -> String { "eumwon_\(s.id)_id" }
    private func pwKi(_ s: EumwonSeobiseu) -> String { "eumwon_\(s.id)_pw" }

    func aidi(_ s: EumwonSeobiseu) -> String { Yeolsoe.ilgi(idKi(s)) ?? "" }
    func yeongyeoldoem(_ s: EumwonSeobiseu) -> Bool { !aidi(s).isEmpty }

    /// 아이디를 반쯤 가려 보여 줌(앞 두 자만)
    func garinAidi(_ s: EumwonSeobiseu) -> String {
        let a = aidi(s)
        guard a.count > 2 else { return a.isEmpty ? a : String(a.prefix(1)) + "*" }
        return String(a.prefix(2)) + String(repeating: "*", count: max(1, a.count - 2))
    }

    func damda(_ s: EumwonSeobiseu, _ id: String, _ pw: String) {
        Yeolsoe.sseugi(idKi(s), id)
        Yeolsoe.sseugi(pwKi(s), pw)
        Girok.shared.namgi("eumwon_yeongyeol_damda", ["eo": s.id])
        sae += 1
    }

    func jiwoda(_ s: EumwonSeobiseu) {
        Yeolsoe.sseugi(idKi(s), "")
        Yeolsoe.sseugi(pwKi(s), "")
        Girok.shared.namgi("eumwon_yeongyeol_jiwoda", ["eo": s.id])
        sae += 1
    }
}

// MARK: 음악 서비스 목록

struct EumwonView: View {
    @ObservedObject private var yeon = EumwonYeongyeol.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("멜론·지니뮤직 같은 음악 서비스에 연결해 길눈 안에서 바로 들으실 수 있도록 준비하는 자리입니다. 지금은 서비스를 열고, 아이디와 비밀번호를 이 폰에만 안전하게 담아 두는 틀까지 마련했습니다.")
                    .font(.body)
                ForEach(EumwonMok.mok) { s in
                    NavigationLink { EumwonHanView(s: s) } label: {
                        Text("\(s.ireum)\(yeon.yeongyeoldoem(s) ? " — 연결됨" : "")")
                    }
                    .buttonStyle(KeunDanchu())
                    .accessibilityInputLabels([s.ireum])
                }
            }
            .padding()
        }
        .sokHwamyeon("음악 서비스 연결")
    }
}

// MARK: 음악 서비스 한 곳 — 열기와 연결(자동 로그인)

struct EumwonHanView: View {
    let s: EumwonSeobiseu
    @ObservedObject private var yeon = EumwonYeongyeol.shared
    @State private var aidi = ""
    @State private var bimil = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // 지금 할 일 먼저 — 열기
                Button("\(s.ireum) 열기 — 앱이 있으면 앱에서, 없으면 홈페이지에서") { EumwonMok.yeolgi(s) }
                    .buttonStyle(KeunDanchu())

                // 연결(자동 로그인) 자리
                if yeon.yeongyeoldoem(s) {
                    Text("연결됨 — \(s.ireum)에 아이디 \(yeon.garinAidi(s))로 연결해 두었습니다. 다음부터 자동으로 로그인합니다.")
                        .font(.body)
                    Button("\(s.ireum) 연결 지우기") {
                        yeon.jiwoda(s)
                        SoriEngine.shared.mal("\(s.ireum) 연결을 지웠습니다.")
                    }
                    .buttonStyle(KeunDanchu())
                } else {
                    Text("\(s.ireum) 아이디와 비밀번호를 한 번 담아 두시면, 이 폰에만 안전하게 보관해 다음부터 자동으로 로그인합니다. 비밀번호는 서버로 보내지 않습니다.")
                        .font(.body)
                    TextField("\(s.ireum) 아이디", text: $aidi)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("\(s.ireum) 비밀번호", text: $bimil)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                    Button("연결해 두기") {
                        guard !aidi.isEmpty, !bimil.isEmpty else {
                            SoriEngine.shared.mal("아이디와 비밀번호를 적어 주십시오.")
                            return
                        }
                        yeon.damda(s, aidi, bimil)
                        bimil = ""
                        SoriEngine.shared.mal("\(s.ireum)에 연결해 두었습니다. 다음부터 자동으로 로그인합니다.")
                    }
                    .buttonStyle(KeunDanchu())
                }

                // 다음 판에 이어 붙일 자리(틀)
                Text("앞으로 \(s.ireum)의 곡 목록과 찾기를, 복잡한 그림과 찾기 어려운 단추를 덜어 내고 큰 글씨·큰 단추로 길눈 화면에서 바로 쓰실 수 있도록 이어 붙입니다. 각 서비스가 공개한 연결 방식에 맞춰 준비합니다.")
                    .font(.footnote)
            }
            .padding()
        }
        .sokHwamyeon(s.ireum)
    }
}
