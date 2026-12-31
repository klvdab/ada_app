// BYOD 방송 아이폰 — 방송 상태 한곳 (1.1.5판, 빌드 261010-BI1, 방송클, 이사장님 승인 2026-10-10 「아이폰용도 진행」)
// 안드로이드 BYOD 방송 1.1.5판(261009-B7)과 같은 일을 아이폰에서 합니다. 소리 방식·듣는 화면·주소 길이 모두 같습니다.
// 화면(ByodView)과 방송 일꾼(Seobeo·Sori)이 함께 보는 상태입니다. 화면 고침은 바뀔 때만(낭독기가 쉬지 않고 떠들지 않게).
import Foundation
import Combine
import UIKit

final class Bang: ObservableObject {
    static let shared = Bang()

    static let PAN = "1.25.0"   // 1.25.0(261231-BI40) 와이파이 붙기 안 될 때 까닭 가려 말하기·세 번째부터 곁의 분께 플 확인 청하기(새방클, 이사장님 승인 261230 「1」). 1.24.0(261217-BI39) 소리 10% 줄이기(만지면 모든 소리 10%, 남은 말도 10%로 이어 말함)(새방클, 이사장님 승인 261217). 1.23.0(261216-BI38) 알림장(새방클, 이사장님 승인 261216 「1」). 1.22.0(261216-BI37) TV해설방송 하기를 아이폰에도 다시 넣음(이사장님 결정 261216). 송수신기 해설(플린트 2) 단추 셋을 더 보기 맨 아래에서 첫 화면으로 — 플 와이파이에 붙어 있으면 「인터넷 방송 시작」 위에 묶음으로(새방클, 이사장님 지시 261216 「그 버튼을 위로 올려 줘」). 1.21.0(261203-BI36) BYOD 현장 방송(플린트 2) 동안 행사장 자리를 협회 서버에 알림 — 듣는 분 폰이 근처에서 저절로 연결, 방송을 멈추면 지움(새방클, 이사장님 승인 261203 「지금 넣자」). 1.20.2(261203-BI35) 와이파이는 앱이 붙음 — 설정 앱으로 보내지 않음(이사장님 261203). 이전 1.20.1(261130-BI34) 현장 방송 동안 화면 꺼짐 막기, 기능마다 따로 풀던 것을 한곳으로(새방클, 이사장님 승인 261130 「1」). 1.20.0(261130-BI33) 첫 화면 고르고 누를 것 줄이기 — 해설사 한 줄·큰 단추 셋, 방송 중 단추는 방송 중에만, 무대 영상 녹화·이름 번호 바꾸기는 더 보기로(새방클, 이사장님 승인 261129 「1」). 1.19.2(261129-BI32) BYOD와 함께 나가는 인터넷 영상이 밀리면 소리만으로 바꾸지 않고 화질을 낮춰 계속, 「잇다」를 「연결」로, 카메라를 못 쓸 때 「지금은 소리만」(새방클, 이사장님 승인 261129 「1」). 1.19.1(261128-BI31) 교육 녹화·인터넷 방송 화면을 나갈 때 방송을 제대로 끝내고 나감·판 빌드 번호 바로잡음(새방클, 이사장님 지시 261128). 1.19.0(261126-BI30) 소리 자동 맞춤을 말소리 평균 크기로, 최대 16배, 넘치는 순간 곧바로 누름, 더 보기에 나가는 소리 크기(보통·크게·아주 크게), 현장 점검에 나가는 소리(새방클, 이사장님 승인 261126 「1」). 1.18.0(261123-BI29) 인터넷 방송에 해설 소리를 영상과 따로 작은 줄기로 먼저 보냄 — 영상이 밀려도 듣는 분 해설은 안 끊김(새방클, 이사장님 승인 261123 「1」). 1.17.2(261116-BI28) 송출 멈춤 때 인터넷으로 기다림 안내, 방송 끝 없이 꺼진 방송을 다음에 마감해 올림, 무대 녹화와 인터넷 영상이 카메라를 나눠 씀, 설정에 다녀오면 하던 화면으로, 플 붙음·거절 기록(새방클, 대표님 승인 261116). 1.17.1(261116-BI27) 교육 녹화·인터넷 방송·TV해설방송 화면의 마이크·카메라 허락 살피기와 설정 열기(대표님 지시 261116), 첫 화면이 1초마다 다시 그려져 보이스오버가 말을 안 듣던 것을 고침(새방클, 이사장님 지시 261116). 1.17.0(261115-BI26) BYOD 방송 때 인터넷으로 영상과 소리 함께(대클, 이사장님 지시 261115) / 1.16.5(261109-BI25) 앱스토어 준비 — 방송사 채널 막기·TV해설방송 하기 뺌·앱스토어 새 판 안내·교육녹화 이용 기록(새방클, 이사장님 승인 261109) / 1.16.4(261107-BI24) 수신기 해설·폰 없이 인터넷 방송·와이파이 세기(새방클, 이사장님 승인 261107) / 1.16.3(261106-BI23) 전화번호 칸 닫기·플 듣기 주소 8080 뺌·소리 장치 도움말(새방클, 이사장님 승인 261106) / 1.14.0(261104-BI18) 송출 시작 단추, 현장음 폰, 소리 키우기 켜고 끄기, 아이피타임 뺌 / 1.13.0: 1.13.0(261104-BI17) 플 주소대 8~11, 세 번 묻기, 이동통신으로 새지 않게 / 1.12.0: 1.12.0(261030-BI16) 플린트 2 원격 관리(공유기 1.7.0) 안내, 인터넷 있는 척, 아이피타임은 예비로 더 보기 맨 아래에, 플린트 2에 붙어 있으면 아이피타임으로 바꾸지 않음, 접속 도구·A4·도움말을 플린트 2에 맞춤(방클, 이사장님 승인 2026-10-30 「1」). 1.11.01.11.0(261028-BI15) 이름 추첨 — 명단 넣기·명단에서 이름 추첨·대형 화면 이름 돌리기·호명 때 명단 이름도·결과보고에 이름(새방클, 이사장님 승인 2026-10-28 「1」). 1.10.0(261026-BI14) 소리 방식 오푸스(시험) — 더 보기에서 켜면 지금 방식과 함께 오푸스(1초에 48000, 48kbps)도 내보냄(새방클, 이사장님 승인 2026-10-26). 1.9.2(261026-BI13) 소리 자동 맞춤 — 작은 해설 소리를 최대 8배까지 키움(새방클, 이사장님 지시 2026-10-26). 1.9.1(261025-BI12) 접속 도구에 한 번에 듣기 엔에프시 태그·큐알, 공유기에서 떨어짐 알림 — 아이피타임 방식에서 와이파이를 떠나면 진동 세 번과 보이스오버로 알리고 기록(새방클, 이사장님 승인 2026-10-25). 1.9.0(261024-BI11) 대조표 미진한 부분 고치기(새방송클, 이사장님 지시 2026-10-24) — 공유기 스스로 알아내기·다른 와이파이 경고·전화번호 안내·무대 영상 녹화·노트북판 현장 기능·여러 갈래 해설·만족도·구역별 인원. 1.8.0(261023-BI10) 이용 기록(방송 켜고 끔·인터넷 방송 상태·1분마다 듣는 분 수)을 협회 서버에 남김, 현장 점검에 「듣는 앱이 이 폰을 찾을 수 있는지」(새방클, 이사장님 지시 2026-10-23). 1.7.0(261021-BI9) 공유기 고르기(아이피타임·플린트 2)를 첫 화면 방송 시작 바로 위에, 처음값 아이피타임, 「예비 방식」을 「아이피타임 방식」으로, 아이피타임 방식에서 이 아이폰이 행사 녹음·결과보고·다시 듣기에 올림, 큐알을 작게(인쇄 약 5센티미터, 화면 약 4센티미터)·A4 자르는 선(방클, 이사장님 승인 2026-10-21). 1.6.0(261019-BI8) 녹화·방송 지킴이 — 교육 녹화·인터넷 방송이 멈추거나 화면이 잠겨 녹화가 끊기면, BYOD 방송의 해설 소리가 6초 넘게 안 들어오면 3초에 한 번 조용한 알림 소리(통화 중에는 안 울림), 화면 쪽 녹화 다시 연결하기, 「BYOD 방송」 이름(방클, 이사장님 지시 2026-10-19). 1.5.0(261018-BI7) LVD 방송 정리 — 현장 방송 시작(켜면 인터넷 방송도 함께, 셀룰러로), 현장영상해설사 전화번호 칸, 인터넷 방송 시작·TV해설방송 하기, 같은 행사 녹음 하나만 다시 듣기에(방클, 이사장님 승인 「1」). 1.4.0(261016-BI6) 첫 화면에 라이브 현장영상해설 방송(인터넷)·현장영상해설교육 녹화 — 배프 화면을 앱 안에서, 카메라·마이크, 화면 꺼짐 막기(방클, 이사장님 지시). 1.3.1(261015-BI5) 이름을 LVD 송출로 바꿈(듣는 앱 LVD 방송과 나눔), 통화 중 듣는 분께 「잠시 기다려 주십시오」 안내(방송클, 이사장님 승인 「1」). 1.3.0(261014-BI4) 행사 이름·현장영상해설사 칸, 공유기가 녹음과 행사 기록을 남기고 방송을 멈추면 받아 배프 다시듣기에 올림, 지난 행사 기록(방송클, 이사장님 승인 「1」). 1.2.0(261014-BI3) 플린트 2 방식 — 방송 서버를 공유기 안에, 이 아이폰은 해설 소리만 보냄·와이파이 태그·큐알 한 장으로 듣기까지(방송클, 이사장님 승인 「1」). 1.1.6(261012-BI2) 스티커를 엔에프시 태그로 부름·듣기 주소 바로잡기와 확인·엔에프시 태그 쓴 뒤 다시 읽어 확인·A4 인쇄용 한 장·듣기 화면 단추에 커서(방송클, 이사장님 승인). 1.1.5(261010-BI1) 아이폰 첫 판 — 안드로이드 1.1.5와 같은 기능(방송·현장 점검·소리 크기·멈춘 폰 빼기·접속 도구·도움말·새 판 알림), 방송클, 이사장님 승인
    static let BILD = "261216-BI38"
    static var mundapTtae = Date.distantPast   // 1.8.0 듣는 앱이 이 아이폰(아이피타임 방식 방송 서버)을 찾을 수 있다고 마지막으로 확인한 때
    static let PORT: UInt16 = 8080

    // 화면이 보는 값 — 바뀔 때만 고침
    @Published var kyeojim = false {          // 방송이 돌고 있는가
        didSet { if kyeojim != oldValue { if kyeojim { HwamyeonKkeumMakgi.kyeogi("bang") } else { HwamyeonKkeumMakgi.kkeugi("bang") } } }   // 1.20.1 현장 방송 동안 화면이 꺼지지 않게
    }
    @Published var sojae = "아직 정하지 않음"   // 실제로 소리를 받는 곳 이름
    @Published var juso = ""                   // 듣기 주소(http://…:8080/)
    @Published var neomgyeoMul = ""            // 1.16.2 이미 방송 중인 기기 이름 — 넘겨받을지 묻는 중
    @Published var jalmot = ""                 // 잘못된 일(없으면 빈 글)
    @Published var deutnunSu = 0               // 지금 듣는 분 수
    @Published var yocheongSeq = 0             // 새 도움 요청이 오면 하나씩 늘어남
    @Published var inteonet = ""               // 1.5.0 함께 나가는 인터넷 방송 한 줄(없으면 빈 글)
    @Published var gingeup = ""                // 1.9.0 (261024-BI11) 피디 화면에서 낸 긴급 안내(끝나면 빈 글)
    @Published var gingeupSeq = 0              // 1.9.0 긴급 안내를 내거나 끝낼 때마다 하나씩 늘어남

    // 화면에 바로 보이지 않는 값 — 여러 일꾼이 씀(잠금으로 지킴)
    private let jamgeum = NSLock()
    private var _keu = false
    private var _sorikeugi = -99
    private var _sorikeugiTtae = Date.distantPast
    var sigakTtae = Date.distantPast

    struct Yocheong { let ttae: Date; let beonho: String; let jongryu: String }
    private(set) var yocheong: [Yocheong] = []

    /// 1.14.0 「송출 시작」을 눌렀는가, 공유기에 현장음이 있는가, 공유기가 섞은 소리를 인터넷으로 보내는 중인가
    private var _songchul = false
    private var _hyeon = false
    private var _seokkim = false
    var songchul: Bool { get { jamgeum.lock(); defer { jamgeum.unlock() }; return _songchul } set { jamgeum.lock(); _songchul = newValue; jamgeum.unlock() } }
    var hyeonIssum: Bool { get { jamgeum.lock(); defer { jamgeum.unlock() }; return _hyeon } set { jamgeum.lock(); _hyeon = newValue; jamgeum.unlock() } }
    var seokkimBatneun: Bool { get { jamgeum.lock(); defer { jamgeum.unlock() }; return _seokkim } set { jamgeum.lock(); _seokkim = newValue; jamgeum.unlock() } }

    /// 소리를 내보내는 중인가(노트북판의 큐)
    var keu: Bool {
        get { jamgeum.lock(); defer { jamgeum.unlock() }; return _keu }
        set { jamgeum.lock(); _keu = newValue; jamgeum.unlock() }
    }

    /// 들어오는 소리 크기(최근 3초 가장 큰 값, dB, 0이 가장 큼)와 잰 때
    func sorikeugiNeogi(_ db: Int) {
        jamgeum.lock(); _sorikeugi = db; _sorikeugiTtae = Date(); jamgeum.unlock()
    }
    func sorikeugiBogi() -> (Int, Date) {
        jamgeum.lock(); defer { jamgeum.unlock() }; return (_sorikeugi, _sorikeugiTtae)
    }

    // 일꾼(다른 줄기)에서 부르면 화면 줄기로 넘겨 고침
    func juge(_ f: @escaping (Bang) -> Void) {
        if Thread.isMainThread { f(self) } else { DispatchQueue.main.async { f(self) } }
    }

    func suGochigi(_ n: Int) { GigiNokeum.shared.su = n; juge { b in if b.deutnunSu != n { b.deutnunSu = n } } }   // 1.7.0 녹음 기록에도

    /// 듣는 분의 도움 요청을 받음 — 같은 번호·같은 종류는 1분에 한 번
    func yocheongBatgi(beonho: String, jongryu: String) -> Bool {
        jamgeum.lock()
        let majimak = yocheong.last(where: { $0.beonho == beonho && $0.jongryu == jongryu })
        let ok = beonho.isEmpty || majimak == nil || Date().timeIntervalSince(majimak!.ttae) > 60
        if ok {
            yocheong.append(Yocheong(ttae: Date(), beonho: beonho, jongryu: jongryu))
            if yocheong.count > 200 { yocheong.removeFirst(yocheong.count - 200) }
        }
        jamgeum.unlock()
        if ok { juge { b in b.yocheongSeq += 1 }; GigiNokeum.shared.yocheong(jongryu: jongryu, beonho: beonho) }   // 1.7.0 아이피타임 방식 행사 기록에도
        return ok
    }

    /// 1.9.0 (261024-BI11) 피디 화면의 긴급 안내(HyeonjangGil 이 부름) — 첫 화면 한 줄로 한 번 알림
    func gingeupBatgi(_ t: String) { juge { b in b.gingeup = t; b.gingeupSeq += 1 } }

    func majimakYocheong() -> Yocheong? {
        jamgeum.lock(); defer { jamgeum.unlock() }; return yocheong.last
    }

    static func jongryuMal(_ k: String) -> String {
        switch k {
        case "dowum": return "도움 요청"
        case "gungeum", "gunggeum": return "궁금함"   // 1.9.0 노트북판 듣는 화면은 gunggeum
        case "kkeunkim": return "소리가 끊김"
        case "jakda": return "소리가 작음"            // 1.9.0 노트북판 듣는 화면의 짧은 요청
        case "cheoncheon": return "조금 천천히"
        default: return k
        }
    }
}

/// 1.20.1 (261130-BI34, 새방클, 이사장님 승인 「1」) 화면 꺼짐 막기를 한곳에서 — 현장 방송·무대 영상 녹화·인터넷 영상·교육 녹화·플린트 준비 가운데
/// 하나라도 돌고 있으면 화면이 꺼지지 않음. 예전에는 기능마다 따로 풀어서, 방송 중에 무대 녹화를 끄면 화면 꺼짐 막기까지 풀렸음
enum HwamyeonKkeumMakgi {
    private static var butjapgi = Set<String>()
    static func kyeogi(_ i: String) { DispatchQueue.main.async { butjapgi.insert(i); UIApplication.shared.isIdleTimerDisabled = true } }
    static func kkeugi(_ i: String) { DispatchQueue.main.async { butjapgi.remove(i); UIApplication.shared.isIdleTimerDisabled = !butjapgi.isEmpty } }
}
