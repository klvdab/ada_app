// 말로 하기 — 길눈을 말로 시킵니다(이사장님 발안 2026-09-17, 앱 2.5.0 빌드 260928-7).
// 2.12.1 (빌드 260929-1) 하이 길눈 — 길눈이 말할 때 마이크를 닫지 않고 알아듣기만 쉼(잠긴 폰에서도 이어지게)
// 2.12.2 (빌드 260929-2) 걸러 듣기로 방송·안내 말 중에도 부름을 듣고, 부름을 들으면 길눈 소리를 멈추고 다른 소리를 낮춤
// 2.12.3 (빌드 260929-3) 걸러 듣기·소리 낮추기를 뺌. 명령을 기다리는 중 "하이 길눈"만 들리면 "네" 하고 다시 기다림
// 2.12.4 (빌드 260929-4) 멈춤 풀기(25초 넘게 한 자리에 멈추면 처음으로, 30초 넘게 부름을 못 기다리면 다시 엶)와 걸음마다 기록
// 2.12.5 (빌드 260929-5, 이사장님 승인 1) 역 이름 찾기 — 한글 번호(오 번→5번), 줄인 역 이름(제기역→제기동역), 가까운 역·즐겨찾기를 받아쓰기에 미리 알림,
//   되묻고 기다리는 시간 10초, 길거리 음악
// 웹 길눈에서 이사장님이 정하신 것을 앱의 알맹이로 옮겼습니다.
//   부르기: 말로 하기 단추, 보이스오버 두 손가락 두 번 두드리기, "하이 길눈"(설정에서 켬), 화면이 잠긴 채 "시리야, 길눈"
//   알아듣기: 아이폰 자체 받아쓰기(폰 안, 무료) + 웹과 같은 나스 알아듣기 사전
//   명령 먼저: 묻는 중이라도 네·아니오가 아니면 새 명령을 따름
//   목적지를 알아들으면 되묻지 않고 곧바로 안내(가자는 말 없이 이름만 들리면 한 번 여쭘)
//   "그만"은 어디서나, 급한 순서는 영상통화 > 경고 > 길 안내
//   대답을 마치면 땡 소리, 묻는 말에는 마이크를 한 번만 저절로 엶
//   모르는 말은 사과하고 기록해 두었다가 사전을 키움
// 2.30.0 (빌드 261001-10, 대표님 승인 1) 딩동 대신 또렷한 목소리 「네」, 땡 대신 「잠깐만 기다려 주세요」(말소리를 끈 분께는 딩동·땡 그대로).
//   하이 길눈을 알아들은 귀가 그대로 명령을 들음(귀를 하나로). 못 들으면 「다시 한번 말씀해 주세요」 한 번만, 그래도 못 들으면 조용히 물러남.
//   명령 글자가 0이면 마이크 막힘(maik_makhim)을 따로 남김.
import Foundation
import UIKit
import UserNotifications
import AVFoundation
import Combine
import SwiftUI   // 2.7.0 둘러보기 화면 길(NavigationPath)

final class MalHagi: ObservableObject {
    static let shared = MalHagi()

    enum Sangtae { case swim, deutneun, araboneun }
    @Published private(set) var sangtae: Sangtae = .swim { didSet { sangtaeTtae = Date() } }
    // 2.12.4 멈춤 풀기
    private var sangtaeTtae = Date()
    private var bureumEopseumTtae: Date?
    private var gamsiSigye: Timer?
    @Published private(set) var deureunMal = ""
    @Published private(set) var dapMal = ""

    // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) neomgilkka — 영상통화 「자원봉사자와 현장영상해설사에게 요청할까요?」
    private enum Mureum { case eopseum, mokjeok, bangsik, chaYocheong, kol, galrae, hoching, hubo, jasehi, jeom, eumakBiseut, kolHwagin, neomgilkka, tanYeok, gyehoek, sayong, sayongGoreum, beoseuBeonho }
    /// 2.502.0 「○○ 사용법 동영상을 틀어 드릴까요?」라고 여쭌 편
    private var sayongDaegi: GangjwaPyeon?
    /// 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 「○○ 가는 길 알려 줘」처럼 길을 물으신 때 — 2분 안에 정한 곳은 가까워도 여정 계획을 짬
    private var gilMureumTtae = Date.distantPast
    /// 2.60.0 "○○에 전화할까요?"라고 여쭌 콜
    private var kolDaegi: KolBeonho?
    private var bisangTtae: Date?   // 2.516.18 「119에 전화할까요?」를 여쭌 때
    private var mureum: Mureum = .eopseum
    /// 2.143.0 점지도 먼저 — 말로 하기 밖(걷기 관문·걷는 중 다시 찾기)에서 점지도를 여쭐 때도 「네」를 점지도로 알아듣게
    func jeomMureumAllim(_ q: String) {
        mureum = .jeom
        mureumTtae = Date()
        SoriEngine.shared.mal(q, .annae)
    }
    /// 2.502.0 (261206, 이사장님 승인 「그래」) 버스 정류장에 닿으면 「몇 번 버스를 타십니까?」 — 대답(번호)을 받으려고 마이크를 엶
    /// 2.502.0 (261206) 「○○역 고객안내센터에 전화할까요?」라고 여쭌 번호
    func beoseuBeonhoMutgi(_ q: String) {
        DispatchQueue.main.async {
            self.mureum = .beoseuBeonho
            self.mureumTtae = Date()
            self.dapHagi(q, true)
        }
    }
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 새로 여쭐 때마다 차 부르기의 묵은 물음(다음 수단에 걸까요·복지카드 메일)을 거둠
    ///   — 10분 전 「다음 수단에 걸까요」가 뒤에 여쭌 「목적지를 변경하실 건가요?」의 「네」를 가로채 다른 콜에 걸던 일
    private var mureumTtae = Date.distantPast {
        didSet { if mureumTtae > oldValue { ChaBureugi.shared.mureumBiugi() } }
    }
    /// 2.61.0 (261009-I15) 말로 하기가 마지막으로 여쭌 때 — 차 부르기는 이보다 뒤에 여쭌 물음일 때만 네·아니오를 씀
    var majimakMureumTtae: Date { mureumTtae }
    private var mok: Jangso?
    private var talgeotDaegi: Talgeot?
    private var hubo: [Jangso] = []
    private var huboI = 0
    private var huboTalgeot: Talgeot?
    private var huboHwagin = false
    private var huboMal = ""      // 2.505.0 찾을 때 하신 말씀(구·군 바로잡기)
    private var huboSedae = 0     // 2.505.0 차 길·랜드마크를 받는 동안 다른 곳을 찾으면 앞 것은 버림
    /// 2.504.0 (261210-I107, 이사장님 승인 「1」) 두 단계 대답 — 「더 자세한 위치를 말씀드릴까요?」를 여쭌 곳과 미리 받아 둔 자세한 말
    private var jasehiGot: (h: Jangso, jik: Double, hwagin: Bool)?
    private var jasehiDeohal: ChatgeunMal.Deohal?
    private var motBeon = 0
    private var motTtae = Date.distantPast
    private var jadongYeolim = 0
    private var voGidarimHam = false   // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 보이스오버를 기다려 한 번 미룬 중
    // 2.49.0 대화 이어 가기(이사장님 승인 2026-10-06) — 대답 뒤 하이 길눈 없이 이어 듣기, 같은 말 세 번이면 부드럽게 끊음
    private var ieoSu = 0
    private var ieoGeumman = false
    private var watchMal = false
    private var choegeunMal: [String] = []
    private var choegeunT = Date.distantPast
    private var daehwaGirok: [[String]] = []
    private var bureumDolgo = false
    /// 2.142.0 (261126, 이사장님 승인 「네」) 대답을 기다리는 동안 연 부름 귀인가 — 대답이 나오면 이 귀를 내려놓고, 대답 뒤 새로 엶
    private var araboYeolrim = false
    private var bureumYeyak = false
    private var bureumSilpae = 0   // 2.12.0 뒤에서 부름 기다리기를 거듭 못 열면 앱으로 돌아올 때까지 쉼
    private var swimAllimHam = false   // 2.515.0 빌드 4 하이 길눈이 쉰다는 알림을 이번에 이미 남겼는지(길눈을 열면 다시 남길 수 있음)
    private var swimAllimT = Date.distantPast   // 2.516.5
    private var ijeonMal = ""
    /// 2.30.0 「다시 한번 말씀해 주세요」를 이미 했음(한 번만)
    private var dasiHanbeon = false
    private var ssak = Set<AnyCancellable>()
    private var sijakham = false
    // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 명령 차례 번호 — 전화가 오거나 편집을 시작하면 하나 올려 늦게 온 대답을 버림
    private var myeongBeon = 0
    /// 2.504.0 (12-12) 떠나는 곳을 여쭌 표 찾기 — (가실 곳, 탈것 말, 날짜·시각 말, 여쭌 때)
    /// 2.504.0 (이사장님 12-12 17시 5분 「길눈 표예매 과정 스토리」) 표 예매 묻고 답하기 — 언제 → 어디로(공항·터미널·항구 고르기) → 어디서(가까운 순 고르기) → 좌석 확인
    private struct PyoJul {
        var tal: String; var jong: String; var nal = ""; var nalMal = ""; var dochak = ""; var dochakIreum = ""; var chul = ""
        var chulDosi = ""; var chulIreum = ""; var jjak: [(chul: String, chulI: String, dochak: String, dochakI: String)] = []; var ttan: [String] = []   // 2.509.0 노선부터 확인
        var dan = 0; var hubo: [(ireum: String, chatgi: String)] = []; var mureum = ""; var ttae = Date()
    }
    private var pyoJul: PyoJul?
    /// 2.504.0 (261213-I113, 이사장님 16시 9분 「1」) 탈것 말 없이 「제주 가는 거 예매해 줘」 — 무엇으로 가실지 여쭌 처음 말과 때
    private var talMureum: (mal: String, ttae: Date)?
    private var pyoSijakTtae: Date?
    /// 2.504.0 (261213-I118, 이사장님 12-13 23시 「바보같은」 고속버스 시험) 떠나는 곳 후보 가운데 고르지 않은 터미널 — 고른 곳에 노선이 없으면 차례로 더 찾음(서울경부에 없던 광주행을 센트럴시티에서)
    private var chulDaean: [String] = []
    private var chulDaeanTtae = Date.distantPast
    /// 2.504.0 (261213-I118) 마지막 표 찾기 묻고 답하기(가실 곳·날짜)와 찾지 못한 때 — 「1시 차 예매해 줘」에 처음부터 다시 묻지 않음
    private var pyoMajimak: PyoJul?
    private var pyoSilpaeTtae = Date.distantPast
    /// 2.504.0 (261213-I119, 이사장님 23시 49분 시험 「부산시청 가자」 뒤 「비행기 예매하자」에 「조금 전에 정했잖아」) 길찾기로 찾아 알려 드린 곳 — 아직 「가자」로 정하지 않았어도 표 예매의 가실 곳으로 씀
    private var pyoChajeun: (j: Jangso, ttae: Date)?
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「알아보는 중입니다」를 기다리는 명령 번호(대답이 나오면 0)
    private var araboGidarim = 0
    /// 2.140.0 (261125, 이사장님 승인 2026-11-25 「1」) 말씀을 다 들은 때 — 말벗 대답은 이때부터 6초까지만 기다림
    private var deureunTtae = Date.distantPast
    /// 2.140.0 말벗 대답이 6초를 넘겨 그만둔 것인가(「지금은 대답이 늦습니다」로 말씀드림)
    private var malbeotNeujeum = false
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 한 마디(맞장구)에 마지막으로 대답한 때 — 20초 안에 또 오면 조용히 물러남
    private var geunyangTtae = Date.distantPast
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 기억해 둔 가실 곳(mok)을 정한 때 — 여정이 없으면 3분 안의 것만 씀
    private var mokTtae = Date.distantPast

    private var sajeon: MalSajeon { MalSajeon.shared }
    private var ho: String { Seoljeong.shared.ho }

    // MARK: 세우기

    func sijak() {
        guard !sijakham else { return }
        sijakham = true
        sajeon.bureogi()
        SoriEngine.shared.malSijakHook = { [weak self] in self?.malSijakham() }
        gamsiSigye = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.gamsi() }
        Seoljeong.shared.$haiGilnun
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] on in self?.haiGilnunBakkwim(on) }
            .store(in: &ssak)
        // 2.12.2 "방송 중에도 하이 길눈 듣기"를 바꾸시면 마이크를 새로 엶
        Seoljeong.shared.$haiBangsongDeutgi
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self, self.sangtae == .swim, MalDeutgi.shared.dolgoItda else { return }
                MalDeutgi.shared.meomchugi()
                self.bureumDolgo = false
                self.bureumDasi(0.5)
            }
            .store(in: &ssak)
        // 2.59.0 폰 전화 중에도 마이크를 통화에 내어 줌(통화 말을 명령으로 알아듣지 않게)
        JeonhwaGamsi.shared.$jeonhwaJung
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] j in
                guard let self = self else { return }
                // 2.67.0 통화가 끝나면 끊긴 물음(목적지 바꾸기·가실 곳·가는 방법)을 다시 여쭘
                if j { self.jeonhwaOm() } else {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                        guard let self = self, !JeonhwaGamsi.shared.jeonhwaJung else { return }
                        if !self.kkeunkinDasiMutgi() { self.bureumDasi(0.1) }
                    }
                }
            }
            .store(in: &ssak)
        // 영상통화 중에는 마이크를 통화에 내어 줌
        GinGeup.shared.$sangtae
            .receive(on: DispatchQueue.main)
            .sink { [weak self] s in
                guard let self = self else { return }
                if s != .eopseum { self.moduMeomchum() } else { self.bureumDasi(1.5) }
            }
            .store(in: &ssak)
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            guard let self = self,
                  let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let ty = AVAudioSession.InterruptionType(rawValue: v) else { return }
            if ty == .began { self.moduMeomchum() } else { self.bureumDasi(1.0) }
        }
        nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] n in
            guard let self = self, self.bureumDolgo,
                  let v = n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let r = AVAudioSession.RouteChangeReason(rawValue: v),
                  r == .newDeviceAvailable || r == .oldDeviceUnavailable else { return }
            // 이어폰을 꽂거나 빼면 그 마이크로 다시 엶
            MalDeutgi.shared.meomchugi()
            self.bureumDolgo = false
            // 2.515.0 빌드 3 (261221-I136) 블루투스·메타 안경 마이크는 붙은 뒤 형식이 자리 잡기까지 조금 걸림 — 0.8초에서 1.5초로 기다렸다 엶
            Girok.shared.namgi("sori_gil_bakkwim", ["iyu": Int(v), "ibryeok": AVAudioSession.sharedInstance().currentRoute.inputs.first?.portType.rawValue ?? "-"])
            self.bureumDasi(1.5)
        }
        nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            if (self?.bureumSilpae ?? 0) >= 3 {   // 2.134.0 쉬던 하이 길눈을 다시 엶 — 남긴 알림은 거둠
                UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["bureum-swim"])
                Girok.shared.namgi("bureum_kkaeum", ["silpae": self?.bureumSilpae ?? 0])
            }
            if self?.swimAllimHam == true {   // 2.515.0 빌드 4 알림을 보고 여셨으면 쉬던 것을 거두고 다시 듣는다고 한마디
                UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["bureum-swim"])
                self?.swimAllimHam = false
                SoriEngine.shared.mal("하이 길눈을 다시 듣습니다.", .annae)
            }
            self?.bureumSilpae = 0
            self?.bureumDasi(1.0)
        }
        // 2.502.0 (261206, 이사장님 승인 「그래」) 12-06 9시 19분 건의를 마치고 폰을 잠그신 사이 귀가 닫혀 있어, 뒤로 간 뒤에는
        //   아이폰이 마이크를 다시 열어 주지 않아 2시간 20분 동안 257번 헛시도만 하던 일 — 앱이 뒤로 가기 직전(아직 앞일 때)에 귀가 닫혀 있으면 곧바로 엶
        nc.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self, Seoljeong.shared.haiGilnun, self.sangtae == .swim, !self.pyeonjipJung,
                  GinGeup.shared.sangtae == .eopseum, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            if self.bureumDolgo && MalDeutgi.shared.dolgoItda { return }   // 귀가 열려 있으면 그대로
            self.bureumDolgo = false
            self.bureumYeyak = false
            Girok.shared.namgi("bureum_dwiro_jeon", [:])
            self.bureumDasiGangje()
        }
        // 2.12.6 폰 잠금을 풀면 듣기를 포기했던 것을 다시 셈하고 엶
        nc.addObserver(forName: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil, queue: .main) { [weak self] _ in
            self?.bureumSilpae = 0
            self?.bureumDasi(1.0)
        }
    }

    // MARK: 부르기

    /// 말로 하기 단추·보이스오버 두 손가락 두 번 두드리기·시리로 앱을 열 때
    func dudeurim() {
        DispatchQueue.main.async {
            self.sijak()
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 전화 중이면 단추를 누르셔도 아무 말 없이 마이크를 열지 않음(통화 말을 명령으로 듣지 않게)
            if JeonhwaGamsi.shared.jeonhwaJung {
                Girok.shared.namgi("malhagi_jeonhwa", ["dan": "dudeurim"])
                return
            }
            if self.sangtae == .deutneun {
                self.myeongryeongChwiso()
                SoriEngine.shared.sori(.ttaeng)
                self.bureumDasi(0.8)
                return
            }
            self.jadongYeolim = 0
            self.dasiHanbeon = false
            SoriGwanri.shared.danchuNureum()   // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 단추를 직접 누르시면 쉬던 저절로 듣기를 풂
            self.ijeonMal = SoriEngine.shared.majimak
            self.myeongryeongYeolgi(sori: true)
        }
    }

    /// 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산) 길 찾기 편집창에 글자를 넣으시는 중 — 마이크 듣기를 쉼
    ///   (말을 잘못 알아들어 목적지가 정해졌다 풀렸다 하며 편집창이 사라졌다 나타나 커서가 옆으로 밀리던 일)
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 편집을 시작한 때 — 안드로이드와 같이 5분이 지나면 저절로 풂
    private var pyeonjipTtae: Date?
    var pyeonjipJung: Bool {
        guard let t = pyeonjipTtae else { return false }
        return Date().timeIntervalSince(t) < 300
    }

    func pyeonjipSijak() {
        guard !pyeonjipJung else { return }
        pyeonjipTtae = Date()
        if sangtae == .deutneun { myeongryeongChwiso() }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 알아보던 명령의 대답이 편집을 시작한 뒤에 오면 조용히 버림
        myeongBeon += 1
        araboGidarim = 0
        if sangtae == .araboneun { sangtae = .swim }
        moduMeomchum()
        Girok.shared.namgi("pyeonjip", ["on": true])
    }

    func pyeonjipKkeut() {
        guard pyeonjipTtae != nil else { return }
        pyeonjipTtae = nil
        Girok.shared.namgi("pyeonjip", ["on": false])
        bureumDasi(1.0)
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 전화가 옴 — 마이크를 닫고, 알아보던 명령과 묻던 말(목적지 바꾸기·콜 걸기)을 모두 거둠
    private func jeonhwaOm() {
        moduMeomchum()
        myeongBeon += 1
        araboGidarim = 0
        malbeotGidarim = 0
        malbeotIeo = false
        jadongYeolim = 0
        ieoSu = 0
        dasiHanbeon = false
        if sangtae != .swim { sangtae = .swim }
        // 2.67.0 묻던 말을 거두기 전에 담아 둠 — 통화가 끝나면 다시 여쭘(10월 13일 「아현 전철역 가자」를 여쭙는 사이 전화로 끊겨 목적지가 바뀌지 않은 일)
        if [.hubo, .jasehi, .mokjeok, .bangsik].contains(mureum), Date().timeIntervalSince(mureumTtae) < 120 {
            kkeunkin = KkeunkinMureum(mureum: mureum == .jasehi ? .hubo : mureum, hubo: hubo, huboI: huboI, huboTalgeot: huboTalgeot, huboHwagin: huboHwagin,
                                     talgeotDaegi: talgeotDaegi, ttae: Date())
        }
        hwaginBiugi()
        Girok.shared.namgi("malhagi_jeonhwa", ["dan": "om"])
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 영상통화가 가족·지인께 닿지 않아 「자원봉사자와 현장영상해설사에게 요청할까요?」를 여쭘(GinGeup 이 말함) —
    ///   네·아니오 물음으로 걸어 두고(마지막 물음 하나, 2분), 그 말을 다 한 뒤 마이크를 한 번 엶. 전화 중·편집 중·마이크 허락이 없으면 열지 않음(단추는 그대로)
    func neomgilkkaMutgi(_ q: String) {
        hwaginBiugi()
        mureum = .neomgilkka
        mureumTtae = Date()
        Girok.shared.namgi("malhagi_neomgilkka", [:])
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, self.mureum == .neomgilkka, self.sangtae == .swim,
                  GinGeup.shared.neomgilkka, GinGeup.shared.sangtae == .eopseum,
                  !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1   // 저절로 연 마이크 — 딩동, 10초 기다리고 말씀이 없으면 조용히 닫음
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }   // 2.514.0
    }

    /// 2.67.0 (261013-I21, 이사장님 승인 2026-10-13) 길눈이 먼저 가실 곳을 여쭙고 마이크를 한 번 엶 — 걷는 안내 중 열차를 타신 것 같을 때 등.
    ///   yeolcha: 열차 안에 계신 것으로 보고 지하철 길을 곧장 역 알림으로 시작
    func eodikkajiMutgi(_ q: String, talgeot: Talgeot?, yeolcha: Bool = false) {
        hwaginBiugi()
        mureum = .mokjeok
        mureumTtae = Date()
        talgeotDaegi = talgeot
        yeolchaAnTtae = yeolcha ? Date() : nil
        Girok.shared.namgi("malhagi_eodikkaji", ["yeolcha": yeolcha])
        SoriEngine.shared.mal(q, .annae)
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, self.mureum == .mokjeok, self.sangtae == .swim, GinGeup.shared.sangtae == .eopseum,
                  !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }   // 2.514.0
    }
    /// 2.77.0 (261015-I31, 이사장님 승인 2026-10-15 「1」) 차 부르기 단추 — 바로 걸지 않고 「○○에 전화할까요?」를 여쭙고 마이크를 엶. 네면 길눈이 겁니다.
    ///   마이크를 쓸 수 없으면(허락 없음·통화 중·영상통화 중) 예전처럼 곧장 겁니다
    private var malsoriDaegi: (mal: String, ttae: Date)?
    /// 2.514.0 말소리가 꺼진 채 길 안내가 시작됨 — 켤지 여쭘. 「네」면 켜고, 못 들으신 안내를 다시 말함
    func malsoriMutgi(_ mal: String) {
        malsoriDaegi = (mal, Date())
        Girok.shared.namgi("malsori_mutgi", [:])
        SoriEngine.shared.kkokMal("길눈 말소리가 꺼져 있어 안내가 들리지 않습니다. 켤까요? 네 하시면 켭니다.")
        SoriEngine.shared.malKkeutnamyeon { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                guard let self = self, self.sijakham, self.malsoriDaegi != nil, self.sangtae == .swim, GinGeup.shared.sangtae == .eopseum,
                      !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
                self.dasiHanbeon = false
                self.jadongYeolim = 1
                self.myeongryeongYeolgi(sori: true)
            }
        }
    }

    func kolMutgi(_ k: KolBeonho, q q0: String? = nil) {
        guard sijakham, MalDeutgi.heorakItda, !JeonhwaGamsi.shared.jeonhwaJung, GinGeup.shared.sangtae == .eopseum else {
            if YeokJeonhwa.geolgiInga(k) { YeokJeonhwa.shared.geolgi(k, dap: nil) } else { ChaBureugi.shared.geolgi(k) }   // 2.502.0
            return
        }
        hwaginBiugi()
        kolDaegi = k
        mureum = .kolHwagin
        mureumTtae = Date()
        Girok.shared.namgi("kol_mureum", ["ireum": k.ireum])
        let q = (q0 ?? "\(k.ireum)에 전화할까요?") + " 네 하시면 길눈이 겁니다."
        SoriEngine.shared.mal(q, .annae)
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, self.mureum == .kolHwagin, self.sangtae == .swim, GinGeup.shared.sangtae == .eopseum,
                  !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, !ChaBureugi.shared.geoneunJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }   // 2.514.0
    }

    /// 2.502.0 (261206, 이사장님 승인 2026-12-06) 「역무원에게 전화」 단추 — 가까운 역(이름을 주면 그 역)을 찾아 「○○역 역무실에 전화할까요?」를 여쭙고 마이크를 엶
    func yeokMutgi(_ yeokIreum: String? = nil) {
        let w = WichiEngine.shared.jigeum
        let mal = yeokIreum.map { $0.contains("역") ? $0 : $0 + "역" } ?? ""
        switch YeokJeonhwa.shared.chatgi(mal, w.map { ($0.lat, $0.lon) }) {
        case .geolgi(let k, let q):
            Girok.shared.namgi("yeok_jeonhwa_danchu", ["ireum": k.ireum])
            kolMutgi(k, q: q)
        case .malman(let m):
            SoriEngine.shared.mal(m, .annae)
        }
    }

    /// 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 「계신 곳 이름을 말씀해 주십시오」 뒤 하던 말이 끝나면 마이크를 한 번 엶
    func jeomJariMutgi() {
        hwaginBiugi()
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, JeomEngine.shared.jariMutneunJung, self.sangtae == .swim, GinGeup.shared.sangtae == .eopseum,
                  !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }
    }

    /// 2.504.0 (261217-I122) 단추로 「여기야」를 누르셨을 때 — 표시가 여럿이면 여쭙고 마이크를 한 번 엶
    func yeogiDanchu() {
        let d = JeomEngine.shared.yeogiMatchugi(YeogiYa.Mal(gal: "", kkeut: nil))
        guard !d.0.isEmpty else { return }
        SoriEngine.shared.mal(d.0, .annae)
        guard d.1 else { return }
        hwaginBiugi()
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, JeomEngine.shared.yeogiMutneunJung, self.sangtae == .swim, GinGeup.shared.sangtae == .eopseum,
                  !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }   // 2.514.0
    }

    /// 2.501.0 (261205, 이사장님 승인 「1」) 말로 그린 길 — 「지금 어디 계십니까?」를 여쭙고 마이크를 한 번 엶(q가 비면 하던 말이 끝난 뒤 엶)
    func malgilJariMutgi(_ q: String) {
        hwaginBiugi()
        mureum = .eopseum
        mureumTtae = Date()
        if !q.isEmpty { SoriEngine.shared.mal(q, .annae) }
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, MalgilEngine.shared.mutneunJung, self.sangtae == .swim, GinGeup.shared.sangtae == .eopseum,
                  !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }   // 2.514.0
    }

    /// 2.105.0 타신 역을 여쭌 지 2분 안인가
    var tanYeokMutneunJung: Bool { mureum == .tanYeok && Date().timeIntervalSince(mureumTtae) < 120 }

    /// 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 타신 역을 여쭙고 마이크를 한 번 엶
    func tanYeokMutgi(_ q: String) {
        hwaginBiugi()
        mureum = .tanYeok
        mureumTtae = Date()
        SoriEngine.shared.mal(q, .annae)
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, self.mureum == .tanYeok, self.sangtae == .swim, GinGeup.shared.sangtae == .eopseum,
                  !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }   // 2.514.0
    }

    // MARK: 2.105.0 (261024-I59) 역 말 알아듣기 — z 는 띄어쓰기를 뺀 말
    private static let hoseonPat = "(?:[0-9]{1,2}|일|이|삼|사|오|육|륙|칠|팔|구)호선"
    /// 이름에 들어 있으면 역 이름으로 보지 않는 말(묻는 말·가자는 말 등)
    private static let anDeun = ["어디", "어딘", "어떤", "뭐", "무슨", "가까운", "탔", "가자", "가줘", "끝", "도착", "정거장", "남았", "몇"]
    private static let anIreum: Set<String> = ["출구", "입구", "정류장", "터미널", "공항", "역", "여기", "거기", "저기", "지하철", "전철", "버스", "차", "택시", "열차", "기차", "집", "사무실", "어디", "뭐", "무슨역", "어느역", "어느", "무슨", "다음", "이번", "몇", "몇시", "지금"]

    private static func gureum(_ z: String, _ pat: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pat) else { return nil }
        let ns = z as NSString
        guard let m = re.firstMatch(in: z, range: NSRange(location: 0, length: ns.length)), m.range(at: 1).location != NSNotFound else { return nil }
        let n = ns.substring(with: m.range(at: 1))
        guard !n.isEmpty, n.count <= 10, !anIreum.contains(n), !anDeun.contains(where: { n.contains($0) }) else { return nil }
        return n
    }

    /// 「6호선」「육 호선」 → "6호선"
    static func hoseonMal(_ z: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: "([0-9]{1,2}|일|이|삼|사|오|육|륙|칠|팔|구)호선") else { return nil }
        let ns = z as NSString
        guard let m = re.firstMatch(in: z, range: NSRange(location: 0, length: ns.length)) else { return nil }
        let w = ns.substring(with: m.range(at: 1))
        let su = ["일": "1", "이": "2", "삼": "3", "사": "4", "오": "5", "육": "6", "륙": "6", "칠": "7", "팔": "8", "구": "9"]
        return (su[w] ?? w) + "호선"
    }

    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 엘리베이터·에스컬레이터 말인가(z 는 띄어쓰기를 뺀 말)
    static func seunggangiMal(_ z: String) -> Bool {
        ["엘리베이터", "엘레베이터", "엘리베이타", "엘레베이타", "엘베", "앨베", "승강기", "에스컬레이터", "에스컬레이타", "에스컬", "에스칼", "무빙워크", "리프트"].contains { z.contains($0) }
    }
    /// 「약수역에서 탔어」「6호선 약수에서 탔어」「약수역에서 탈 거야」 → "약수"
    static func tanYeokMal(_ z: String) -> String? {
        gureum(z, "^(?:\(hoseonPat))?(.+?)(?:역)?에서(?:\(hoseonPat))?(?:탔|탈거|탈게|탈께|탈래|탑니다|타요|타고|타)")
    }

    /// 「여기는 삼각지역이야」「지금 약수역」「여기 6호선 용산역이라고」 → "삼각지". 역이나 호선이 없으면 「여기는/여기가」로 시작할 때만
    static func yeogiMal(_ z: String, jihaAn: Bool = false) -> String? {
        let kkeut = "(?:이야|야|이라고|라고|이라니까|라니까|입니다|이에요|예요|에요|이다|다|이거든|거든)?$"
        if z.contains("역") || hoseonMal(z) != nil {
            if let n = gureum(z, "^(?:지금여기는|지금여기가|여기는|여기가|여긴|여기|지금역은|지금역이|지금은|지금이(?!대역|촌역|매역|수역|천역|태원역|문역)|지금|이번역은|이번역이|이번역)(?:\(hoseonPat))?(.+?)역" + kkeut) { return n }
            // 「6호선 용산역이라고」처럼 호선으로 시작해 알려 주시는 말(가자·가줘 같은 말은 받지 않음)
            if let n = gureum(z, "^\(hoseonPat)(.+?)역(?:이야|야|이라고|라고|이라니까|라니까|입니다|이에요|예요|에요)$") { return n }
            // 2.502.0 (261207, 이사장님 승인 「1」) 「이번 역은 충무로」처럼 끝에 역을 붙이지 않으신 말
            return gureum(z, "^(?:이번역은|이번역이|이번역)(?:\(hoseonPat))?(.+?)(?:역)?" + kkeut)
        }
        guard jihaAn else { return nil }
        return gureum(z, "^(?:지금여기는|지금여기가|여기는|여기가)(?:\(hoseonPat))?(.+?)" + kkeut)
    }

    /// 2.516.9 (할일장 대클 7번) 「여기는 고속버스 터미널 역이야 약수역까지 가자」 → ("고속터미널", "약수역까지가자") — 지금 역 말과 가실 곳 말이 한 말에
    static func yeogiGaja(_ z: String, _ won: String = "") -> (String, String)? {
        guard z.contains("역"), let r = z.range(of: #"^(?:지금여기는|지금여기가|여기는|여기가|여긴|지금역은|지금은|이번역은)(.+?)역(?:이야|야|이고|인데|이라고|이니까|이거든|입니다|이에요|예요)"#, options: .regularExpression) else { return nil }
        let ap = String(z[r]); var dwi = String(z[r.upperBound...])
        // 원래 말(띄어쓰기 있는)에서 같은 자리부터 뒤를 잘라 냄 — 곳 찾기가 띄어쓰기를 쓰므로
        if !won.isEmpty {
            var n = ap.count, k = won.startIndex
            while n > 0, k < won.endIndex { if !" \t\n.,!?~·'\"".contains(won[k]) { n -= 1 }; k = won.index(after: k) }
            let d2 = won[k...].trimmingCharacters(in: CharacterSet(charactersIn: " ,."))
            if !d2.isEmpty { dwi = d2 }
        }
        let dz = MalSajeon.ttuk(dwi)
        guard dz.count >= 3, ["가자", "가줘", "갈래", "갈게", "가려", "가야", "가고싶", "까지", "으로", "로가"].contains(where: { dz.contains($0) }) else { return nil }
        guard let yeok = gureum(ap, #"^(?:지금여기는|지금여기가|여기는|여기가|여긴|지금역은|지금은|이번역은)(?:\#(hoseonPat))?(.+?)역"#) else { return nil }
        return (yeokByeolching(yeok), dwi)
    }
    /// 2.516.9 사람들이 부르는 역 이름 → 노선도 이름(「고속버스 터미널」→「고속터미널」)
    static func yeokByeolching(_ y0: String) -> String {
        let y = y0.replacingOccurrences(of: " ", with: "")
        let m = ["고속버스터미널": "고속터미널", "강남고속터미널": "고속터미널", "강남고속버스터미널": "고속터미널", "서울고속버스터미널": "고속터미널", "센트럴시티": "고속터미널",
                 "동서울터미널": "강변", "동서울": "강변", "서울역사": "서울", "남부버스터미널": "남부터미널", "김포공항역": "김포공항", "인천공항": "인천공항1터미널"]
        return m[y] ?? y
    }

    /// 타신 역을 여쭌 뒤의 대답 — 「약수역」「약수」「6호선 약수역이요」
    static func yeokMalBon(_ z: String) -> String? {
        if ["아니", "아니요", "아니오", "아냐", "몰라", "모르겠어", "모르겠다", "모르겠습니다", "그만", "취소", "멈춰", "됐어"].contains(where: { z.hasPrefix($0) }) { return nil }
        return gureum(z, "^(?:\(hoseonPat))?(.+?)(?:역)?(?:이야|야|이요|요|입니다|이에요|예요|에요|에서탔어|에서탔다|에서탔습니다)?$")
    }

    /// 2.67.0 열차 안에서 가실 곳을 여쭌 때 — 10분 안에 정하시면 지하철 길을 곧장 역 알림으로
    private var yeolchaAnTtae: Date?

    // MARK: 2.67.0 전화로 끊긴 물음 — 통화가 끝나면 다시 여쭘(이사장님 승인 2026-10-13)
    private struct KkeunkinMureum { let mureum: Mureum; let hubo: [Jangso]; let huboI: Int; let huboTalgeot: Talgeot?; let huboHwagin: Bool; let talgeotDaegi: Talgeot?; let ttae: Date }
    private var kkeunkin: KkeunkinMureum?

    private func kkeunkinDasiMutgi() -> Bool {
        guard let k = kkeunkin else { return false }
        kkeunkin = nil
        guard Date().timeIntervalSince(k.ttae) < 15 * 60, GinGeup.shared.sangtae == .eopseum else { return false }
        Girok.shared.namgi("kkeunkin_mureum", ["mureum": String(describing: k.mureum)])
        hubo = k.hubo; huboI = k.huboI; huboTalgeot = k.huboTalgeot; huboHwagin = k.huboHwagin; talgeotDaegi = k.talgeotDaegi
        mureum = k.mureum
        mureumTtae = Date()
        let ap = "통화 전에 여쭙던 것을 다시 여쭙니다. "
        switch k.mureum {
        case .hubo where huboI < hubo.count:
            huboAnnae({ [weak self] t, m in self?.dapHagi(ap + t, m) }, hwagin: huboHwagin)
        case .mokjeok:
            dapHagi(ap + "\(ho), 어디로 가실까요?", true)
        case .bangsik:
            dapHagi(ap + "\(ho), 걸어서, 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true)
        default:
            mureum = .eopseum
            return false
        }
        return true
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 네·아니오를 기다리던 물음(목적지 바꾸기·콜 걸기·후보)을 비움
    /// 2.516.18 열한째 과제 가실 곳 하나로 연결하기(이사장님 12-31 16:20 「1」, 두 폰 같음) — 찾아서 여쭌 곳을 같은 자리에 적음. 「걸어서」·「지하철로」·「택시로」·「택시 탔어」·「다른 길 알려 줘」가 모두 이곳으로.
    ///   가시는 곳이 이미 있으면 적지 않음(바꿀지 먼저 여쭘)
    private func chajeunNoki(_ j: Jangso) {
        guard YeojeongEngine.shared.jigeum == nil else { return }
        mok = j; mokTtae = Date()
    }
    /// 그곳이 아니라고 하셨거나 그만두심 — 적어 둔 곳을 지움(가시는 중이면 그대로)
    private func chajeunJiugi() {
        guard YeojeongEngine.shared.jigeum == nil else { return }
        mok = nil
    }
    /// 찾은 곳을 여쭙던 말만 거둠
    private func chajeunMureumBiugi() {
        if mureum == .jasehi || mureum == .hubo { mureum = .eopseum }
        jasehiGot = nil; hubo = []; huboMal = ""; huboSedae &+= 1; huboI = 0; huboHwagin = false
    }

    private func hwaginBiugi() {
        mureum = .eopseum
        ChaBureugi.shared.mureumBiugi()   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 차 부르기의 물음(다음 수단·복지카드 메일)도 거둠
        kolDaegi = nil
        hubo = []
        huboMal = ""; huboSedae &+= 1
        huboI = 0
        huboHwagin = false
        Iljeong.shared.mureumBiugi()      // 2.116.0 일정의 물음도 거둠
    }

    /// 2.116.0 (261027-I70, 이사장님 승인 2026-10-27) 일정이 여쭙고(떠날 시각 — 길 안내를 시작할까요) 마이크를 한 번 엶. 일정의 물음은 남기고 다른 물음만 비움
    func iljeongMutgi(_ q: String) {
        mureum = .eopseum
        ChaBureugi.shared.mureumBiugi()
        kolDaegi = nil
        hubo = []
        huboMal = ""; huboSedae &+= 1
        huboI = 0
        huboHwagin = false
        let beon = Iljeong.shared.mureumBeon
        SoriEngine.shared.kkokMal(q)   // 2.513.0 말소리를 꺼 두셔도 여쭌 말은 들리게
        let yeolgi = { [weak self] in
            guard let self = self, self.sijakham, Iljeong.shared.mureumBeon == beon, Iljeong.shared.mureumItda, self.sangtae == .swim,
                  GinGeup.shared.sangtae == .eopseum, !self.pyeonjipJung, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else { return }
            self.dasiHanbeon = false
            self.jadongYeolim = 1
            self.myeongryeongYeolgi(sori: true)
        }
        SoriEngine.shared.malKkeutnamyeon { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: yeolgi) }   // 2.514.0
    }

    /// 「네」·「잠깐만 기다려 주세요」를 목소리로 하는가 — 2.513.0부터 모두 소리(두 음·한 음)로
    static let neMal = false
    private func myeongryeongYeolgi(sori: Bool) {
        guard GinGeup.shared.sangtae == .eopseum else { return }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 전화 중이면 어떤 길로도 마이크를 열지 않음(이어 듣기·하이 길눈·지킴이·단추 모두)
        if JeonhwaGamsi.shared.jeonhwaJung {
            if sangtae == .deutneun { myeongryeongChwiso() }
            jadongYeolim = 0
            Girok.shared.namgi("malhagi_jeonhwa", ["dan": "yeolgi"])
            return
        }
        if !sori && pyeonjipJung { return }   // 2.60.0 편집 중에는 저절로 이어 듣지 않음
        // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 저절로 여는 마이크(대답 뒤 이어 듣기·콜 물음 뒤)는 소리 관리자에게 먼저 물음 —
        //   보이스오버가 읽는 중이면 다 읽을 때까지 기다렸다가 열고, 다른 앱이 소리 자리를 가졌거나 거는 중이면 열지 않음.
        //   마이크가 잇달아 막혀 쉬는 중이면 열지 않음(말로 하기 단추를 누르시면 풀림)
        if jadongYeolim > 0 {
            if SoriGwanri.shared.jadongSwim {
                jadongYeolim = 0
                Girok.shared.namgi("maik_gidarim", ["iyu": "makhim_swim"])
                bureumDasi(0.8)
                return
            }
            let mk = SoriGwanri.shared.maikMakim()
            if mk == .voIlgeum && !voGidarimHam {
                voGidarimHam = true
                let w = min(7, SoriGwanri.shared.voNameunCho + 0.3)
                Girok.shared.namgi("maik_gidarim", ["iyu": mk.rawValue, "cho": w])
                DispatchQueue.main.asyncAfter(deadline: .now() + w) { [weak self] in
                    guard let me = self else { return }
                    if me.sangtae == .swim && me.jadongYeolim > 0 {
                        me.myeongryeongYeolgi(sori: sori)   // 아직 보이스오버가 읽으면 이번에는 기다리지 않고 엶(한 번만 미룸)
                    }
                    me.voGidarimHam = false
                }
                return
            }
            if mk == .sorijari || mk == .geoneun {
                jadongYeolim = 0
                Girok.shared.namgi("maik_gidarim", ["iyu": mk.rawValue, "dan": "an_yeolm"])
                bureumDasi(0.8)
                return
            }
        }
        if !MalDeutgi.heorakItda {
            MalDeutgi.heorak { [weak self] ok in
                guard let self = self else { return }
                if ok {
                    self.myeongryeongYeolgi(sori: sori)
                } else {
                    self.malHam("말로 하기에는 마이크와 음성 인식 허락이 필요합니다. 아이폰 설정의 길눈에서 마이크와 음성 인식을 켜 주십시오.") {}
                }
            }
            return
        }
        // 2.30.0 하이 길눈을 알아들은 귀가 이어 들을 때는 끄지 않음(귀를 하나로)
        if !MalDeutgi.shared.saeIeum { MalDeutgi.shared.swigi() }   // 2.12.1 마이크는 열어 둔 채 알아듣기만 바꿈
        bureumDolgo = false
        SoriEngine.shared.modu_geodugi()   // 명령 먼저 — 하던 말을 멈춤(경고는 남김)
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 마이크를 열 때 명령 차례 번호를 올림 —
        //   알아보던 앞 명령의 늦은 대답이 새로 연 듣기 도중에 끼어들지 않게(안드로이드 yeolgi 의 sedae += 1 과 같음)
        myeongBeon += 1
        araboGidarim = 0
        sangtae = .deutneun
        SoriEngine.shared.myeongryeongDeutneunJung = true   // 2.12.0 마이크를 여는 틈에 다른 말이 끼어 닫지 않게
        let yeolgi = { [weak self] in
            guard let self = self, self.sangtae == .deutneun else { return }
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「네」를 말하는 사이에 전화가 왔으면 열지 않음
            if JeonhwaGamsi.shared.jeonhwaJung { self.myeongryeongChwiso(); return }
            SoriEngine.shared.myeongryeongDeutneunJung = true
            MalDeutgi.shared.doumMal = self.doumMal()   // 2.12.5 가까운 역·즐겨찾기
            let gidarim: Double = self.jadongYeolim > 0 ? 10 : 6   // 2.12.5 되물은 뒤에는 10초 기다림
            let ok = MalDeutgi.shared.myeongryeong(gidarim: gidarim) { [weak self] alts in self?.deureum(alts) }
            Girok.shared.namgi("myeong_yeolgi", ["ok": ok])
            if !ok {
                SoriEngine.shared.myeongryeongDeutneunJung = false
                self.sangtae = .swim
                self.malHam("지금은 마이크를 열지 못했습니다. 잠시 뒤 다시 해 주십시오.") { [weak self] in self?.bureumDasi(1.0) }
            }
        }
        // 2.62.0 (261010-I16, 이사장님 승인 2026-10-10) 대답 뒤 이어 들을 때도 딩동 대신 「네」(10월 1일 결정 — 딩동 자리는 「네」, 말소리를 끈 분만 딩동)
        // 2.513.0 (261220, 이사장님 승인 16시 41분 「네」) 말소리를 켜든 끄든 모두 같은 소리 — 부르시면 두 음, 다 들으면 한 음
        if sori && MalHagi.neMal {
            // 2.30.0 딩동 대신 또렷한 「네」 — 말하는 동안 귀를 닫고, 다 말한 뒤 곧바로 엶
            MalDeutgi.shared.gwiDatgi(true)
            Girok.shared.namgi("ne", ["gwi": MalDeutgi.shared.saeIeum ? "hana" : "sae"])
            SoriEngine.shared.daehwaMal("네") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: yeolgi)
            }
        } else if sori {
            Girok.shared.namgi("dingdong_sori", [:])   // 2.514.0 단추로 여셨을 때도 남김
            SoriEngine.shared.sori(.dingdong)   // 2.26.0 딩동 — 이제 말씀하십시오(말소리를 끈 분, 되물은 뒤)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: yeolgi)
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: yeolgi)
        }
    }

    private func myeongryeongChwiso() {
        MalDeutgi.shared.swigi()
        SoriEngine.shared.myeongryeongDeutneunJung = false
        sangtae = .swim
    }

    /// 명령을 다 들었음
    private func deureum(_ alts0: [String]) {
        SoriEngine.shared.myeongryeongDeutneunJung = false
        let beopeo = MalDeutgi.shared.majimakBeopeo
        Girok.shared.namgi("myeong_deureum", ["su": alts0.count, "sangtae": sangtae == .deutneun, "beopeo": beopeo,
                                              "sae": MalDeutgi.shared.saeSseumJung])
        guard sangtae == .deutneun else { return }
        let alts = alts0.map { MalHagi.gilMalDadeum($0.trimmingCharacters(in: .whitespacesAndNewlines)) }.filter { !$0.isEmpty }
        // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 마이크에 소리가 하나도 들어오지 않은 일이 두 번 잇달면 까닭을 한 번 말씀드리고 저절로 듣기를 쉼
        let soriEopseum = alts.isEmpty && (beopeo == 0 || MalDeutgi.shared.majimakKeugi <= -120)
        // 2.110.0 (261025-I64, 이사장님 승인 2026-10-25 「1」) 소리가 하나도 안 들어왔으면 마이크를 새로 엶 — 블루투스였으면 폰 마이크로 바꿔서
        //   (10-25 저녁 블루투스 여덟 번·폰 마이크 두 번 모두 소리 0 — 이미 돌던 마이크를 그대로 다시 써서 한 번도 되살아나지 않던 일)
        if soriEopseum { MalDeutgi.shared.maikDasiYeolgi(naejang: SoriGwanri.ipryeokJari() == "bluetooth") }
        if SoriGwanri.shared.myeongDeureum(soriEopseum: soriEopseum, geulja: !alts.isEmpty) {
            Girok.shared.namgi("maik_makhim", ["dan": "yeonsok_allim", "ipryeok": SoriGwanri.ipryeokJari()])
            sangtae = .swim
            jadongYeolim = 0
            dasiHanbeon = false
            MalDeutgi.shared.swigi()
            malHam(SoriGwanri.makhimMalBogi()) { [weak self] in self?.bureumDasi(1.0) }
            return
        }
        if alts.isEmpty && GeonuiEngine.shared.jinhaengJung {
            // 2.141.0 (261126) 건의를 받아 적는 중에 말씀이 끊기면 — 받아 적은 것을 읽어 드리고 보낼지 여쭘
            geonuiBatgi(GeonuiEngine.shared.chimmuk())
            return
        }
        if alts.isEmpty {
            // 2.30.0 명령 글자가 0 — 마이크 막힘을 따로 남김(beopeo 0이면 마이크에 소리가 안 들어옴, 아니면 알아듣기가 못 적음)
            // 2.66.0 (261013-I20) 들어온 소리 크기(데시벨)·말소리 길이(초)·막힘으로 끝냈는지도 남김
            Girok.shared.namgi("maik_makhim", ["dan": "myeongryeong", "beopeo": beopeo, "dasi": dasiHanbeon,
                                               "ipryeok": SoriGwanri.ipryeokJari(), "yeonsok": SoriGwanri.shared.makhimYeonsok,
                                               "sae": MalDeutgi.shared.saeSseumJung,
                                               "keugi": MalDeutgi.shared.majimakKeugi, "malcho": MalDeutgi.shared.majimakMalCho,
                                               "makhim": MalDeutgi.shared.majimakMakhim])
            sangtae = .swim
            if jadongYeolim > 0 {
                // 저절로 연 마이크에 말씀이 없으면 조용히 닫음
                jadongYeolim = 0
                MalDeutgi.shared.swigi()
                if !MalHagi.neMal { SoriEngine.shared.sori(.ttaeng) }
                bureumDasi(0.8)
                return
            }
            if !dasiHanbeon && GinGeup.shared.sangtae == .eopseum {
                // 2.30.0 한 번만 「다시 한번 말씀해 주세요」 하고 같은 귀로 한 번 더 들음
                dasiHanbeon = true
                if MalHagi.neMal {
                    sangtae = .deutneun
                    SoriEngine.shared.myeongryeongDeutneunJung = true
                    MalDeutgi.shared.gwiDatgi(true)
                    SoriEngine.shared.daehwaMal("다시 한번 말씀해 주세요") { [weak self] in
                        guard let self = self, self.sangtae == .deutneun else { return }
                        self.myeongryeongYeolgi(sori: false)
                    }
                } else {
                    myeongryeongYeolgi(sori: true)   // 말소리를 끄셨으면 딩동으로 다시 말씀하실 차례를 알림
                }
                return
            }
            // 그래도 못 들으면 조용히 물러남
            dasiHanbeon = false
            MalDeutgi.shared.swigi()
            if !MalHagi.neMal { SoriEngine.shared.sori(.ttaeng) }
            Girok.shared.namgi("dap_kkeut", ["mureoNam": true])
            bureumDasi(0.8)
            return
        }
        dasiHanbeon = false
        // 2.12.3 "하이 길눈"만 들렸으면(대답을 못 들어 한 번 더 부르심) 명령으로 치지 않고 "네" 하고 다시 기다림
        // 2.516.21 듣는 중에 다시 부르신 「하이 길눈」을 「나이키런」으로 받아 적어 없는 기능이라고 답하던 일 — 부름말 귀가 방금 확실히 들었고 말이 부름처럼 짧을 때만
        if alts.contains(where: { MalDeutgi.bureumMal($0) && MalSajeon.ttuk($0).count <= 6 }) || MalDeutgi.shared.deutneunJungBureum(MalSajeon.ttuk(alts.first ?? "")) {
            Girok.shared.namgi("hai_dasi", [:])
            sangtae = .swim
            bureumDeureum()
            return
        }
        // 2.141.0 (261126, 이사장님 승인) 건의와 소감 말하기 — 받아 적는 중이면 명령으로 풀지 않고 그대로 받아 적음
        if GeonuiEngine.shared.jinhaengJung {
            geonuiBatgi(GeonuiEngine.shared.deureum(alts))
            return
        }
        // 2.49.0 말씀이 있으면 이어 듣기를 새로 셈, 「됐어」면 그침, 같은 말 세 번이면 부드럽게 끊음
        let zz = MalSajeon.ttuk(alts[0])
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 한 마디(맞장구·잡소리)는 새 대화로 치지 않아 이어 듣기 셈을 새로 하지 않음
        if !MalHagi.geunyangMal(zz) { ieoSu = 0 }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「배차됐어」「배차 됐어」「배차되었어」는 대화 끝이 아니라 배차 대답으로(차 부르기가 먼저 받음)
        if !MalHagi.baechaDapMal(alts) && ["됐어", "됐어요", "됐습니다", "고마워", "고마워요", "고맙습니다", "알았어", "알겠어", "이제됐어", "충분해"].contains(zz) {
            ieoGeumman = true
            sangtae = .swim
            hwaginBiugi()   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 대화를 마치면 묻던 목적지·콜 확인도 비움
            // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 하이 길눈을 꺼 두셨으면 단추로 안내(안드로이드와 같음)
            dapHagi(Seoljeong.shared.haiGilnun ? "네, 필요하시면 하이 길눈이라고 불러 주십시오." : "네, 필요하시면 말로 하기 단추를 두드려 주십시오.", false)
            return
        }
        // 2.514.0 (261220, 이사장님 17시 40분 「같은 소리 자꾸 한다고 타박이네」) 카메라 눈에 거듭 물으시는 것은 세지 않고, 2분이 지난 말도 세지 않음
        if Date().timeIntervalSince(choegeunT) > 120 || KameraNunIl.jagiMal(zz) { choegeunMal = [] }
        choegeunT = Date()
        choegeunMal.append(zz)
        if choegeunMal.count > 3 { choegeunMal.removeFirst() }
        if choegeunMal.count == 3 && Set(choegeunMal).count == 1 && zz.count > 1 {
            choegeunMal = []
            ieoGeumman = true
            sangtae = .swim
            // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 부르실 → 요청하실
            dapHagi("제가 원하시는 답을 드리지 못한 것 같습니다. 죄송합니다. 다르게 말씀해 주시거나, 보아드림 서비스로 현장영상해설사에게 물어보실 수 있습니다.", false)
            return
        }
        deureunMal = alts[0]
        sangtae = .araboneun
        deureunTtae = Date()
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 명령 차례 번호 — 전화·편집으로 거둔 뒤 늦게 온 대답은 조용히 버림.
        //   말씀을 마치신 때부터 3초가 지나도 대답이 없으면 「알아보는 중입니다」를 한 번(어떤 대답이든 나오면 그만)
        // 2.140.0 (261125, 이사장님 승인 「1」) 말소리를 켜 두셨으면 1초에 「잠깐만 기다려 주세요」를 이미 했으므로 3초 알림은 하지 않음(말이 겹치지 않게)
        myeongBeon += 1
        let mb = myeongBeon
        araboGidarim = mb
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            guard let self = self, self.araboGidarim == mb, self.myeongBeon == mb else { return }
            self.araboGidarim = 0
            if !MalHagi.neMal { self.malHamMan("알아보는 중입니다.") }
        }
        // 2.140.0 (261125, 이사장님 승인 「1」) 기다리는 동안에도 「길눈아」·「하이 길눈」을 들음 — 부르시면 기다리던 대답은 버리고 새 말씀을 따름
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self = self, self.myeongBeon == mb, self.sangtae == .araboneun else { return }
            self.araboBureumYeolgi()
        }
        // 2.516.18 (이사장님 12-29 20시 20분 「그래」) 부름말 없이 저절로 연 마이크로 들어온 말인가 — 옆 사람 말을 말벗으로 보내지 않으려고
        ieoMal = jadongYeolim > 0 && !alts.joined().contains("길눈")
        if MalHagi.neMal {
            // 2.30.0 (대표님 지시) 땡 대신 「잠깐만 기다려 주세요」 — 귀는 이미 닫음
            // 2.31.0 (대표님 승인) 결과가 1초 안에 나오면 곧바로 말씀드리고, 1초 넘게 걸릴 때만 「잠깐만 기다려 주세요」
            var malSijak = false   // 잠깐만을 말하기 시작했나
            var malKkeut = false
            var dap: (String, Bool)?
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                guard dap == nil, self?.myeongBeon == mb else { return }
                malSijak = true
                SoriEngine.shared.daehwaMal("잠깐만 기다려 주세요") {
                    malKkeut = true
                    if let d = dap, self?.myeongBeon == mb { self?.dapHagi(d.0, d.1) }
                }
            }
            cheori(alts) { [weak self] t, mutneun in
                DispatchQueue.main.async {
                    guard dap == nil else { return }
                    dap = (t, mutneun)
                    guard let self = self, self.myeongBeon == mb else { return }   // 2.61.0 거둔 명령의 대답은 버림
                    self.araboGidarim = 0
                    if !malSijak || malKkeut { self.dapHagi(t, mutneun) }
                }
            }
            return
        }
        // 2.26.0 (대표님 지시) 말씀을 다 들으면 땡 — 그때서야 길눈 목소리로 결과를 말함(말소리를 끄신 분)
        SoriEngine.shared.sori(.ttaeng)
        let ttaengT = Date()
        cheori(alts) { [weak self] t, mutneun in
            DispatchQueue.main.async {
                guard let self = self, self.myeongBeon == mb else { return }   // 2.61.0 거둔 명령의 대답은 버림
                self.araboGidarim = 0
                let nameun = max(0, 0.35 - Date().timeIntervalSince(ttaengT))
                DispatchQueue.main.asyncAfter(deadline: .now() + nameun) { [weak self] in
                    guard let self = self, self.myeongBeon == mb else { return }
                    self.dapHagi(t, mutneun)
                }
            }
        }
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 기다리게 하는 짧은 알림 — 말소리를 꺼 두셨으면 보이스오버로(안드로이드는 톡백)
    /// 2.509.0 (261220, 이사장님 승인 「그래」) 뒤에 있고 소리 자리를 못 잡았을 때 — 여쭌 말을 진동과 알림 글로
    private func makhimAllim(_ t: String) {
        guard MalDeutgi.soriMakhim, UIApplication.shared.applicationState != .active, !t.isEmpty else { return }
        Jindong.hagi("long")
        let c = UNMutableNotificationContent(); c.title = "길눈"; c.body = String(t.prefix(180)); c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "mal_makhim", content: c, trigger: nil))
        Girok.shared.namgi("mal_makhim_allim", [:])
    }
    private func malHamMan(_ t: String) {
        if Seoljeong.shared.malKyeojim {
            SoriEngine.shared.mal(t, .jeongbo)
        } else {
            SoriEngine.shared.kkokMal(t)
        }
    }

    /// 2.129.0 (261120-I83, 이사장님 승인 2026-11-20 「1」) 길눈이 일하는 중인가 — 길 안내(도착 전)·점지도 걷기·되짚어 나가기·말로 그린 길·신호기 찾기·문 찾기·카메라로 읽기
    static var ilhaneunJung: Bool {
        if let y = YeojeongEngine.shared.jigeum, y.danggye != .dochak { return true }
        if JeomEngine.shared.georeoJung || JeomEngine.shared.tagoGaneunJung { return true }
        if DoeEngine.shared.sangtae == .annae || MalgilEngine.shared.geotneun || SinhogiEngine.shared.chatneunJung { return true }
        if BogiNun.shared.kyeojim { return true }
        if MunChatgi.shared.kyeojim || GeulIlgi.shared.kyeojim || GarikiIlgi.shared.kyeojim || SaramGamji.shared.kyeojim { return true }
        if SangpumIlgi.shared.kyeojim || JipyeSaek.shared.kyeojim || BitAlgi.shared.kyeojim || Hanmadi.shared.kyeojim || TeokAllim.shared.kyeojim || ApGeori.shared.kyeojim { return true }
        return false
    }

    /// 2.129.0 「지금 ○○로 가는 중입니다. △△로 바꿀까요?」를 여쭌 곳과 때 — 같은 곳은 5분 안에 다시 여쭙지 않음
    private var bakkumMureum: [String: Date] = [:]
    /// 2.129.0 「목적지 바꿔」라고 하신 때 — 이때 말씀하신 곳은 5분 안이라도 여쭘
    private var bakkumCheongTtae = Date.distantPast

    /// 대답하고, 묻는 말이면 마이크를 한 번만 저절로 엶. 아니면 땡 소리로 마침
    /// 2.141.0 (261126) 건의 대답 — 말하고 이어 듣거나, 소리 없이(딩동만) 다시 들어 이어 받아 적음
    private func geonuiBatgi(_ d: GeonuiEngine.Dap) {
        sangtae = .swim
        switch d {
        case .deutgi:
            jadongYeolim += 1
            myeongryeongYeolgi(sori: true)
        case .malHago(let m, let ieo):
            dapHagi(m, ieo)
        }
    }

    /// 2.504.0 (이사장님 12-12 14시 40분 「항공사 이름만 쭉 나오고 30초에서 1분 걸린다는 말 이후로는 아무 변화가 없다」)
    ///   늦게 오는 대답(비행기표 한꺼번에 찾기 결과) — 첫 대답(「30초에서 1분쯤 걸립니다」)을 한 뒤라 한 번만 받는 대답 자리에서 버려지던 것을,
    ///   따로 말씀드림. 그 사이 말씀하시는 중이면 끝날 때까지(최대 40초) 기다렸다가. 결과 뒤에는 「더 알려 줘」·「1번 예매해 줘」를 바로 들음
    func nujeunDap(_ t: String, _ mutneun: Bool = true, _ beon: Int = 0) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if (self.sangtae == .deutneun || self.sangtae == .araboneun) && beon < 20 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.nujeunDap(t, mutneun, beon + 1) }
                return
            }
            Girok.shared.namgi("nujeun_dap", ["gil": t.count, "gidarim": beon])
            self.myeongBeon += 1
            // 표 예매 묻고 답하기 뒤의 첫 결과 — 「예매 가능성을 확인하고 예매를 시작하겠습니다」(이사장님 스토리 11)
            var m = t
            if let st = self.pyoSijakTtae, Date().timeIntervalSince(st) < 200 { self.pyoSijakTtae = nil; m = "예매 가능성을 확인하고 예매를 시작하겠습니다. " + t }
            self.dapHagi(m, mutneun)
        }
    }
    /// 오래 걸리는 일의 중간 알림 — 말씀하시는 중이면 건너뜀
    func jungganMal(_ t: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.sangtae == .swim else { return }
            Girok.shared.namgi("junggan_mal", [:])
            self.malHamMan(t)
        }
    }

    /// 2.516.24 인증번호 여섯 자리 — 숫자만 남는 말일 때만. (번호, 여섯이 아니면 들린 자릿수)
    static func injeungBeonho(_ z: String) -> (String?, Int) {
        var t = z
        for w in ["인증번호", "번호는", "번호", "넣어줘", "넣어주세요", "입력해줘", "입력", "입니다", "이에요", "예요", "이야", "야"] { t = t.replacingOccurrences(of: w, with: "") }
        t = t.filter { !" -,.~".contains($0) }
        if let f = t.first, "는은가".contains(f) { t.removeFirst() }
        let su: [Character: Character] = ["공": "0", "영": "0", "일": "1", "이": "2", "삼": "3", "사": "4", "오": "5", "육": "6", "륙": "6", "칠": "7", "팔": "8", "구": "9"]
        t = String(t.map { su[$0] ?? $0 })
        guard !t.isEmpty, t.allSatisfy({ "0123456789".contains($0) }) else { return (nil, 0) }
        return t.count == 6 ? (t, 6) : (nil, t.count >= 4 ? t.count : 0)   // 112·119는 그대로 둠
    }

    /// 2.504.0 (261213-I110, 이사장님 2026-12-13 15시 18분 「1」) 찾은 결과에서 고르기
    ///   ①번호만(「1번」, 「1번이요」), 내용만(「대한항공 10시」, 「10시 거」), 둘 다(「1번 대한항공 10시」 — 번호를 따름) — 「1번」이 곳 찾기로 빠지던 일
    ///   ②찾은 뒤 「예매해 줘」만 하시면 새 표 묻기를 시작하지 않고 찾은 결과를 지킨 채 무엇을 고를지 여쭘 — 찾은 결과가 지워지던 일
    private func chajeunGoreugi(_ z: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        // 2.504.0 (261213-I113, 이사장님 16시 9분 「1」) 예매 창이 열려 있으면 — 끝내는 말은 창 닫기, 번호·회원·비회원은 창 안의 고르기로만(앞서 찾은 목록의 다른 편을 다시 열던 일)
        let yd = YemaeDoumi.shared
        // 2.509.0 (261219, 이사장님 23시 14분 「하나하나 챙기면서 선택하게 … 화면을 간단하게 만들어 주는거. 그게 복지야」) 하나씩 고르는 화면의 말 — 번호, 이름, 다시, 앞으로, 그만
        if yd.pan == nil, TxGyeolje.shared.hanjung { return TxGyeolje.shared.mal(z, dap) }   // 2.516.25 시외버스 결제
        if yd.pan == nil, YbGyeolje.shared.hanjung { return YbGyeolje.shared.mal(z, dap) }   // 2.516.25 비행기 결제를 여쭙는 동안 — 결제 말은 여기서만 받고, 상관없는 말씀은 전처럼 그 기능으로
        if yd.gandan, yd.pan != nil || !yd.gari.isEmpty {
            if z.contains("다시") && !z.contains("전체") { dap("", false); yd.dasiDeutgi(); return true }
            if z.contains("돌아가") || z.contains("이전") || z.contains("뒤로") {
                if yd.pan != nil ? yd.pan?.dwiro != nil : yd.dwiIt { dap("", false); yd.dwiroGagi() } else { dap("여기가 처음입니다. 번호로 골라 주십시오.", true) }
                return true
            }
            if z.count <= 10, z.contains("그만") || z.contains("예매끝") || z.contains("취소") || z.contains("닫") { dap("", false); yd.geumanDugi(); return true }
            // 2.516.4 과제 15 탈것 판 — 차로 가신다는 말은 바로 차 안 안내, 보기에 없는 말은 판을 닫고 보통 말로 받음(갇히지 않게)
            if let p = yd.pan, p.jemok == "탈것", let tm = talgotMok {
                if MalHagi.charoMal(z) { dap("", false); talgotCha(tm, taxi: z.contains("택시")); return true }
                var t0 = z
                for (h, n) in [("일번", "1번"), ("이번", "2번"), ("삼번", "3번"), ("사번", "4번"), ("오번", "5번")] where t0.hasPrefix(h) { t0 = n + t0.dropFirst(2); break }
                let beonho = t0.range(of: "^[0-9]{1,2}(번|$)", options: .regularExpression) != nil
                let ireumMat = p.gari.contains { g in let w = String(g.split(separator: ",").first ?? "").replacingOccurrences(of: " ", with: ""); return w.count >= 2 && t0.contains(w) }
                if !beonho && !ireumMat && !z.contains("예매") && !MalHagi.motDeureumMal(z) {
                    Girok.shared.namgi("talgot_pan_dakgi", ["mal": String(z.prefix(20))])
                    yd.pan = nil; talgotMok = nil
                    GilGil.shared.cheotHwamyeon()
                    return false
                }
            }
            if let p = yd.pan, !p.mokrok {
                var t = z
                for (h, n) in [("일번", "1번"), ("이번", "2번"), ("삼번", "3번"), ("사번", "4번"), ("오번", "5번")] where t.hasPrefix(h) { t = n + t.dropFirst(2); break }
                // 2.516.20 (이사장님 2027-01-01 12시 33분 승인) 떠나는 시각을 고르는 중 「1번 예매해 줘」가 「일본 예매해 줘」로 들려 처음부터 다시 여쭙던 일 — 이 판에서만
                let siganPanIda = p.jemok == "떠나는 시각"
                if siganPanIda, t == "일본" || t.hasPrefix("일본예매") || t.hasPrefix("일본으로") { t = "1번" + t.dropFirst(2) }
                // 2.516.20 「이어서 하자」 — 못 알아들었다고 하지 않고 고르던 것을 이어서 여쭘
                if siganPanIda, z.count <= 8, z.hasPrefix("이어서") || z.hasPrefix("계속") { siganIlgeun = min(5, p.gari.count); dap(YemaeDoumi.panMal(p), true); return true }
                // 2.516.21 「다음」·「더 들려줘」 — 다음 번호들
                if siganPanIda, z.count <= 8, z == "다음" || z.hasPrefix("다음거") || z.hasPrefix("다음번") || z.hasPrefix("더들") || z.hasPrefix("더알려") || z.hasPrefix("더읽") || z.hasPrefix("더말") { siganDaeum(p, dap); return true }
                var n: Int? = nil
                if let r = t.range(of: "^[0-9]{1,2}(번|$)", options: .regularExpression) { n = Int(t[r].replacingOccurrences(of: "번", with: "")) }
                else if let i = p.gari.firstIndex(where: { g in let w = String(g.split(separator: ",").first ?? "").replacingOccurrences(of: " ", with: ""); return w.count >= 2 && t.contains(w) }) { n = i + 1 }
                if let n = n, n >= 1, n <= p.gari.count { dap(siganPanIda ? "" : "\(n)번을 골랐습니다.", false); yd.panGol(n - 1); return true }   // 2.516.20 시각은 예매 창 말이 고른 시각을 말하므로 겹쳐 말하지 않음
                if MalHagi.motDeureumMal(z) { dap("", false); yd.dasiDeutgi(); return true }
                // 2.516.18 (이사장님 12-29 18시 47분) 예약할 곳 고르는 중 「다음」·「태백산맥 찾아 줘」 — 목록에 붙잡아 두지 않음
                if p.jemok == "예약할 곳" || p.jemok == "예약 없음", YeyakDoumi.goreugiMal(z, dap) { return true }
                if z.count <= 12, !z.contains("예매"), !z.contains("시"), !z.contains("가자") { dap("알아듣지 못했습니다. " + YemaeDoumi.panMal(p), true); return true }
            }
        }
        // 2.504.0 (261213-I114, 이사장님 16시 17분 「1」) 「예약센터에 전화해 줘」 — 고르신 편의 항공사 예약센터로, 말할 내용을 먼저 들려 드리고 여쭘
        if let mg = HanggongJosa.shared.majimakGoreun, Date().timeIntervalSince(mg.ttae) < 1800,
           z.contains("전화"), ["예약센터", "예매", "항공사", "고객센터", "전화로"].contains(where: { z.contains($0) }),
           let beon = HanggongJosa.yeyakJeonhwa[mg.pyeon.hoesa] {
            let hj0 = HanggongJosa.shared
            let nalMal: String = { let n = hj0.nal; guard n.count == 8, let m = Int(n.dropFirst(4).prefix(2)), let d = Int(n.suffix(2)) else { return "그날" }; return "\(m)월 \(d)일" }()
            let beonMal = beon.count == 8 ? String(beon.prefix(4)) + " " + String(beon.suffix(4)) : beon
            Girok.shared.namgi("josa_jeonhwa", ["hoesa": mg.pyeon.hoesa])
            kolMutgi(KolBeonho(ireum: "\(mg.pyeon.hoesa) 예약센터", jeonhwa: beon, bigo: "비행기 예매"),
                     q: "\(mg.pyeon.hoesa) 예약센터 \(beonMal)로 예매하실 수 있습니다. 연결되면 시각장애인이라고 먼저 말씀하시고, \(nalMal) \(hj0.chul)에서 \(hj0.dochak) 가는 \(HanggongJosa.siganMal(mg.pyeon.sigan)) 편, 어른 1명, 장애인 할인으로 해 달라고 말씀하십시오. 공항에서 도움이 필요하시면 그것도 함께 청하십시오. \(mg.pyeon.hoesa) 예약센터에 전화할까요?")
            return true
        }
        if yd.chapyeon?.jong == "gosok", yd.pan == nil, yd.gosokMal(z, dap) { return true }   // 2.516.25 고속버스 예매가 열려 있으면 그 단계의 말부터
        if yd.chapyeon != nil, yd.web != nil, yd.chapyeon?.jong != "gosok" || yd.gosokBoim {   // 2.516.25 고속버스 화면을 나가 계시면 전처럼 다른 기능이 받음
            let kkeunMal = ["예매끝", "예매그만", "예매취소", "예매닫", "창닫", "닫아", "닫기", "그만"].contains(where: { z.contains($0) }) && z.count <= 10
            if kkeunMal {
                Girok.shared.namgi("yemae_mal_dakgi", [:])
                yd.dakgi()
                dap(yd.chapyeon == nil ? "예매 창을 닫았습니다." : "", false)   // 고른 뒤면 일정에 넣을지 여쭘(그 말은 예매 도우미가 함)
                return true
            }
            // 2.516.24 (이사장님 2027-01-01 21시 35분 「그래」) 고속버스 인증번호를 기다리는 동안만 — 「266-844」, 「인증번호 266844」, 「다시 보내 줘」
            if yd.injeungGidarim {
                if z.contains("다시보내") || z.contains("다시받") || z.contains("재발송") || z.contains("새번호") || z.contains("새로보내") || z.contains("새로받") { dap("인증번호를 새로 보냅니다.", false); yd.injeungDasi(); return true }
                let (beonho, jari) = MalHagi.injeungBeonho(z)
                if let b = beonho { dap(b.map { String($0) }.joined(separator: " ") + ", 넣고 확인합니다.", false); yd.injeungNeoki(b); return true }
                if jari > 0 { dap("숫자가 \(jari)자리로 들렸습니다. 인증번호 여섯 자리를 다시 말씀해 주십시오.", true); return true }
                if z.contains("인증번호"), z.count <= 14 { dap("인증번호 여섯 자리를 말씀해 주십시오. 새로 받으시려면 다시 보내 줘라고 말씀해 주십시오.", true); return true }
            }
            // 2.504.0 (261213-I119) 탑승객 칸 — 「채워 줘」·「내 정보로」·「직접 할게」를 말로
            if yd.seungaekMureum {
                if z.contains("채워") || z.contains("내정보") || z.contains("채우기") { Girok.shared.namgi("yemae_mal_seungaek", ["chaeum": true]); dap("", false); yd.seungaekChaeugi(); return true }
                if z.contains("직접") { Girok.shared.namgi("yemae_mal_seungaek", ["chaeum": false]); dap("", false); yd.seungaekJikjeop(); return true }
            }
            // 2.504.0 (261214-I119, 이사장님 0시 41분 「고속버스, 시외버스, 여객선까지 되도록 확인해 봐」 — 서버 시험에서 「5번」이라 말하면 「지금은 예매 창이 열려 있습니다」로 막던 일) 버스 자리를 말로
            if yd.jariDangye && !yd.binjari.isEmpty {
                var n: Int? = nil
                if let r = z.range(of: "^[0-9]{1,2}", options: .regularExpression) { n = Int(z[r]) }
                else if z.contains("앞") || z.contains("아무") || z.contains("맨앞") || (yd.chapyeon?.jong == "siwoe" && z.contains("옆")) { n = yd.binjari.first }
                if let n = n {
                    if yd.binjari.contains(n) {
                        Girok.shared.namgi("yemae_mal_jari", ["n": n])
                        dap("\(n)번 자리를 잡습니다.", false)
                        yd.jariGoreugi(n)
                    } else {
                        dap("\(n)번은 빈 자리가 아닙니다. 빈 자리는 " + yd.binjari.prefix(8).map { "\($0)번" }.joined(separator: ", ") + (yd.binjari.count > 8 ? " 들입니다." : "입니다.") + " 몇 번 자리에 앉으시겠습니까?", true)
                    }
                    return true
                }
            }
            if !yd.gari.isEmpty {
                var gol: String? = nil
                if z.contains("비회원") { gol = yd.gari.first { $0.contains("비회원") } }
                else if z.contains("회원") { gol = yd.gari.first { $0.contains("회원") && !$0.contains("비회원") } }
                else if !(yd.gari.first?.hasSuffix(" 배") == true && z.range(of: "[0-9]{1,2}시", options: .regularExpression) != nil), let r = z.range(of: "^[0-9]{1,2}", options: .regularExpression), let n = Int(z[r]), n >= 1, n <= yd.gari.count { gol = yd.gari[n - 1] }
                // 2.504.0 (261213-I116) 노랑풍선 할인·결제 — 「중증」·「1급에서 4급」·「동반자」·「경증」·「할인 없이」·「결제하기」를 말로
                // 2.504.0 (261213-I117) 여객선 배 고르기 — 「7시 50분」, 「13시 40분 배」
                else if yd.gari.first?.hasSuffix(" 배") == true, let r = z.range(of: "[0-9]{1,2}시([0-9]{1,2}분)?", options: .regularExpression) {
                    let hs = String(z[r]).components(separatedBy: "시"); let h = Int(hs[0]) ?? -1; let mi = Int(hs.count > 1 ? hs[1].replacingOccurrences(of: "분", with: "") : "") ?? 0
                    let pm = z.contains("오후") || z.contains("저녁") || z.contains("밤")
                    let hubo = [String(format: "%02d:%02d 배", pm && h < 12 ? h + 12 : h, mi), String(format: "%02d:%02d 배", h + 12, mi)]
                    gol = hubo.lazy.compactMap { hb in yd.gari.first { $0 == hb } }.first
                }
                else if z.contains("결제") { gol = yd.gari.first { $0 == "결제하기" } }
                // 2.504.0 (261213-I118, 이사장님 22시 49분 시험) 노랑풍선 화면 글자는 「1-3급 장애인」·「동반보호자」 — 「1~4급」·「동반자」로만 찾아 말을 알아듣지 못하고 보호자 할인이 골라진 일. 본인 할인은 동반·보호자 말이 없는 줄에서만 고름
                // 2.504.0 (261213-I119, 서버 크롬으로 8개 항공사 할인 칸을 모아 맞춤) 본인 할인 = 장애가 들고 동반·보호자·제주도민·소아·국가유공·상이·만65가 없는 줄
                else if z.contains("동반") || z.contains("보호자") { gol = yd.gari.first { g in (g.contains("동반") || g.contains("보호자")) && g.contains("장애") && !g.contains("국가유공") && !g.contains("상이") && !g.contains("소아") } }
                else if z.contains("경증") || z.contains("심하지않") { gol = yd.gari.first { g in MalHagi.halinBonin(g) && g.range(of: "경증|심하지|[45]\\s*[-~]\\s*6\\s*급", options: .regularExpression) != nil } ?? yd.gari.first { $0.range(of: "장애인\\s*본인", options: .regularExpression) != nil } }
                else if z.contains("중증") || z.contains("심한") || z.contains("장애인") || z.contains("본인") { gol = yd.gari.first { g in MalHagi.halinBonin(g) && g.range(of: "중증|심한|1\\s*[-~]\\s*[34]\\s*급", options: .regularExpression) != nil && g.range(of: "경증|심하지|[45]\\s*[-~]\\s*6\\s*급", options: .regularExpression) == nil } ?? yd.gari.first { $0.range(of: "장애인\\s*본인", options: .regularExpression) != nil } }
                else if z.contains("할인없") || z.contains("일반") || z == "성인" { gol = yd.gari.first { $0.hasSuffix(")성인") } }
                if let g = gol {
                    Girok.shared.namgi("yemae_mal_goreum", ["gol": g])
                    dap("\(g)을 고릅니다.", false)
                    yd.gilGoreugi(g)
                    return true
                }
            }
            // 2.504.0 (261213-I116) 약관 동의를 말로 — 「동의」, 「동의해」
            if yd.dongui, z.contains("동의"), !z.contains("안"), !z.contains("않") {
                Girok.shared.namgi("yemae_mal_dongui", [:])
                dap("동의합니다.", false)
                yd.donguiHagi()
                return true
            }
            if z.range(of: "^[0-9]{1,2}번?", options: .regularExpression) != nil || z.range(of: "[0-9]{1,2}시", options: .regularExpression) != nil {
                dap("지금은 \(yd.chapyeon?.ireum ?? "") 예매 창이 열려 있습니다." + (yd.gari.isEmpty ? "" : " 화면 위 고르기는 \(yd.gari.joined(separator: ", ")) 가운데 말씀해 주십시오.") + " 다른 편을 고르시려면 먼저 예매 끝이라고 말씀하십시오.", true)
                return true
            }
            // 2.509.0 (261219) 고르실 차례에 못 알아들은 말 — 마이크를 닫고 끝내지 않고 보기를 다시 불러 드림(12-17 「그것은 제가 조금」 뒤 그대로 끝난 일)
            let chaM = !yd.gari.isEmpty || yd.dongui || yd.jariDangye
            if chaM, z.count <= 14, !["어디", "날씨", "전화", "음악", "라디오", "소리", "말소리", "빠르", "천천", "크게", "작게", "몇시", "도와", "112", "119"].contains(where: { z.contains($0) }) {
                if yd.gari.count == 1, ["네", "예", "응", "그래", "좋아", "해줘", "예약"].contains(where: { z.hasPrefix($0) }), !z.hasPrefix("예매"), let g = yd.gari.first, g != "결제하기" {
                    dap("\(g)을 고릅니다.", false); yd.gilGoreugi(g); return true
                }
                Girok.shared.namgi("yemae_mal_mot", ["mal": String(z.prefix(20))])
                let bogi = yd.gari.isEmpty ? (yd.dongui ? "동의하시면 동의라고 말씀해 주십시오." : "몇 번 자리에 앉으실지 번호로 말씀해 주십시오.")
                    : yd.gari.prefix(5).enumerated().map { "\($0.offset + 1)번 \($0.element)" }.joined(separator: ", ") + " 가운데 번호로 말씀해 주십시오."
                dap("알아듣지 못했습니다. " + bogi + " 그만두시려면 예매 끝이라고 하십시오.", true)
                return true
            }
            return false
        }
        if z.contains("에서") { return false }
        let hj = HanggongJosa.shared
        // 2.504.0 (261213-I113) 가장 나중에 찾은 결과만 — 비행기를 한꺼번에 찾은 뒤 버스를 새로 찾았으면 비행기 목록은 쓰지 않음
        let josa = !hj.gyeolgwa.isEmpty && Date().timeIntervalSince(hj.gyeolgwaTtae) < 1800 && hj.gyeolgwaTtae >= YemaeDoumi.shared.majimakTtae
        let ttanJul = ["출구", "버스", "호선", "게이트", "번지", "번길", "번째", "번호", "방", "칸", "문"]
        if josa {
            // 2.509.0 (261219) 「2번」이 「이번」으로 들려 「이번역은 파스타입니다」라는 가게를 찾던 일 — 목록을 읽어 드린 뒤에는 번호로
            var z = z
            for (h, n) in [("일번", "1번"), ("이번", "2번"), ("삼번", "3번"), ("사번", "4번"), ("오번", "5번")] where z == h || z.hasPrefix(h + "으로") || z.hasPrefix(h + "예매") || z.hasPrefix(h + "이요") { z = n + z.dropFirst(2); break }
            if hj.boyeojun.isEmpty { hj.boyeojun = hj.pyeonMan(hj.gyeolgwa) }
            func yeolgi(_ n: Int, _ x: JosaPyeon) {
                Girok.shared.namgi("josa_goreum", ["n": n, "hoesa": x.hoesa, "sigan": x.sigan])
                hj.majimakGoreun = (x, Date())
                // 2.504.0 (261213-I114) 회원만 되는 곳은 먼저 알리고, 전화로 하는 길을 일러 드림
                if HanggongJosa.hoewonMan.contains(x.hoesa) {
                    dap("\(n)번, \(x.hoesa) \(HanggongJosa.siganMal(x.sigan)) 비행기는 회원만 예매할 수 있습니다. 예매 화면을 엽니다. 회원이 아니시면 예약센터에 전화해 줘라고 말씀하십시오.", false)
                } else {
                    dap("\(n)번, \(x.hoesa) \(HanggongJosa.siganMal(x.sigan)) 비행기입니다.", false)
                }
                YemaeDoumi.shared.pyeonYeolgi(x)
            }
            // ①-1 번호(번호가 있으면 번호를 따름)
            if let r = z.range(of: "^[0-9]{1,2}(번)?", options: .regularExpression), !ttanJul.contains(where: { z.contains($0) }) {
                let su = String(z[r]).replacingOccurrences(of: "번", with: "")
                let dwi = String(z[r.upperBound...])
                let beonIt = z[r].hasSuffix("번")
                if let n = Int(su), (beonIt || dwi.isEmpty), !dwi.hasPrefix("시"), !dwi.hasPrefix("분") {
                    guard n >= 1, n <= hj.boyeojun.count else { dap("\(n)번은 목록에 없습니다. 1번부터 \(hj.boyeojun.count)번 가운데 말씀해 주십시오.", true); return true }
                    yeolgi(n, hj.boyeojun[n - 1]); return true
                }
            }
            // ①-2 내용(항공사·시각) — 「대한항공 10시」, 「10시 40분 거」, 「오후 3시 진에어」
            if let r = z.range(of: "[0-9]{1,2}시([0-9]{1,2}분)?", options: .regularExpression), !z.contains("만원"), !z.hasSuffix("만") {
                let t = String(z[r]); let hs = t.components(separatedBy: "시")
                let h0 = Int(hs[0]) ?? -1
                let mi = Int(hs.count > 1 ? hs[1].replacingOccurrences(of: "분", with: "") : "") ?? -1
                let ohu = z.contains("오후") || z.contains("저녁") || z.contains("밤")
                let ojeon = z.contains("오전") || z.contains("아침") || z.contains("새벽")
                let hoesaJul: [(String, String)] = [("대한항공", "대한항공"), ("아시아나", "대한항공"), ("대한", "대한항공"), ("제주항공", "제주항공"), ("진에어", "진에어"), ("트리니티", "트리니티항공"), ("티웨이", "트리니티항공"), ("에어부산", "에어부산"), ("에어서울", "에어서울"), ("이스타", "이스타항공"), ("파라타", "파라타항공")]
                let gol = hoesaJul.first { z.contains($0.0) }?.1
                func majna(_ x: JosaPyeon) -> Bool {
                    let p = x.sigan.split(separator: ":"); guard p.count == 2, let xh = Int(p[0]), let xm = Int(p[1]) else { return false }
                    var hm: [Int] = []
                    if ohu { hm = [h0 < 12 ? h0 + 12 : h0] } else if ojeon { hm = [h0 == 12 ? 0 : h0] } else { hm = h0 < 12 ? [h0, h0 + 12] : [h0] }
                    return hm.contains(xh) && (mi < 0 || xm == mi) && (gol == nil || x.hoesa == gol!)
                }
                // 시각이 든 다른 말(「10시에 깨워 줘」)을 예매로 받지 않게 — 항공사 이름, 예매·거·편·비행기, 짧은 시각 말만
                let naeyongMal = gol != nil || ["예매", "거", "것", "편", "비행기", "걸로", "로해"].contains(where: { z.contains($0) }) || z.count <= 7
                if !naeyongMal { return false }
                var jul = hj.boyeojun
                var cha = jul.indices.filter { majna(jul[$0]) }
                if cha.isEmpty { jul = hj.pyeonMan(hj.gyeolgwa); cha = jul.indices.filter { majna(jul[$0]) }; if !cha.isEmpty { hj.boyeojun = jul } }
                if cha.count == 1 { let i = cha[0]; yeolgi(i + 1, jul[i]); return true }
                if cha.count > 1 {
                    let mal = cha.prefix(5).map { i in "\(i + 1)번 \(jul[i].hoesa) \(HanggongJosa.siganMal(jul[i].sigan)) \(HanggongJosa.wonMal(jul[i].won))" }.joined(separator: ", ")
                    dap("그 시각 편이 \(cha.count)개입니다. \(mal). 번호로 말씀해 주십시오.", true); return true
                }
                if z.contains("예매") || gol != nil {
                    dap("찾은 편 가운데 그 시각 편이 없습니다. 번호나 항공사와 시각으로 다시 말씀해 주십시오.", true); return true
                }
            }
            // ② 「예매해 줘」만 — 찾은 결과를 지키고 여쭘
            if z.contains("예매"), z.count <= 10, z.range(of: "[0-9]", options: .regularExpression) == nil, !["끝", "그만", "취소", "닫", "버스", "기차", "ktx", "열차", "여객선", "배편", "배표", "비행기", "항공"].contains(where: { z.lowercased().contains($0) }) {
                Girok.shared.namgi("josa_goreum_yeojjum", [:])
                dap("어느 편을 예매할까요? 번호나 항공사와 시각으로 말씀해 주십시오. 1번, 또는 대한항공 10시처럼 말씀하시면 됩니다.", true); return true
            }
            return false
        }
        // ② 버스·배·비행기 시각 찾기 뒤 20분 안에 「예매해 줘」만 — 찾은 결과를 지키고 몇 시를 고를지 여쭘
        if let mc = YemaeDoumi.shared.majimakChatgi, Date().timeIntervalSince(YemaeDoumi.shared.majimakTtae) < 1200,
           z.contains("예매"), z.count <= 10, z.range(of: "[0-9]", options: .regularExpression) == nil, !["끝", "그만", "취소", "닫", "버스", "기차", "ktx", "열차", "여객선", "배편", "배표", "비행기", "항공"].contains(where: { z.lowercased().contains($0) }),
           !["기차", "케이티엑스", "ktx", "열차"].contains(where: { z.lowercased().contains($0) }) {
            let tal = mc.jong == "bae" ? "배" : (mc.jong == "hanggong" ? "비행기" : "차")
            if mc.sigan.isEmpty {
                // 2.504.0 (261213-I117, 이사장님 20시 48분 「운항이 안 되는 날이면 그 상황을 말로」) 운항 정보에 배가 없던 날 — 예매 누리집에서 그날 배를 직접 찾아 읽어 드림
                guard mc.jong == "bae" else { return false }
                Girok.shared.namgi("chajeun_bae_nurijip", [:])
                dap("예매 누리집에서 \(mc.chul)에서 \(mc.dochak) 가는 배를 직접 찾습니다.", false)
                YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "", chul: mc.chul, dochakK: "", dochak: mc.dochak, nal: mc.nal, sigan: "", jong: "bae"))
                return true
            }
            let mok = mc.sigan.prefix(12).map { MalHagi.ojeonOhuMal($0) }.joined(separator: ", ")
            Girok.shared.namgi("chajeun_yeojjum", ["jong": mc.jong])
            // 2.516.21 버스·배는 시각을 외우지 않으시게 번호로 고르는 판을 다시 엶(예매 창이 열려 있지 않을 때만)
            if mc.jong != "hanggong", YemaeDoumi.shared.chapyeon == nil {
                siganPan(mc.chul, mc.dochak, mc.sigan, mc.jong)
                if let p = YemaeDoumi.shared.pan { siganIlgeun = min(5, p.gari.count); dap(YemaeDoumi.panMal(p), true); return true }
            }
            dap("방금 찾은 \(mc.chul)에서 \(mc.dochak) 가는 \(tal) 가운데 몇 시 \(tal)를 예매할까요? \(mok)\(mc.sigan.count > 12 ? " 등" : "")이 있습니다. 몇 시 \(tal)라고 말씀해 주십시오.", true)
            return true
        }
        return false
    }

    /// 2.504.0 (12-12) 표 찾기에서 떠나는 곳이 빠진 말 — 가실 곳·탈것·날짜를 뽑아 두고 떠나는 곳만 여쭘
    private func pyoMureumHagi(_ t: String, _ z: String, _ dap: @escaping (String, Bool) -> Void) {
        // 2.504.0 (261213-I118, 이사장님 12-13 22시 57분 시험) 방금 버스 차편을 찾지 못했는데 「1시 차 예매해 줘」 — 처음부터 다시 묻지 않고, 까닭을 말씀드린 뒤 떠나는 곳만 다시 여쭘
        if YemaeDoumi.shared.majimakChatgi == nil, var pm = pyoMajimak, Date().timeIntervalSince(pyoSilpaeTtae) < 1200,
           z.contains("예매"), z.range(of: "[0-9]{1,2}시", options: .regularExpression) != nil,
           !["비행기", "항공", "여객선", "배편", "기차", "ktx", "열차"].contains(where: { z.lowercased().contains($0) }) {
            pyoSilpaeTtae = .distantPast
            let ap = pm.chul
            pm.chul = ""; pm.hubo = []
            pyoJul = pm
            Girok.shared.namgi("pyo_silpae_dasi", ["chul": ap, "dochak": pm.dochak])
            pyoMutgi(4, "방금 \(ap)에서 \(MalHagi.malEuro(pm.dochakIreum.isEmpty ? pm.dochak : pm.dochakIreum)) 가는 차편을 찾지 못해서 예매할 차가 없습니다. 다른 곳에서 떠나시려면 출발할 곳을 말씀해 주십시오. 서울, 수원처럼 말씀하시면 가까운 터미널을 찾아 드립니다.", dap)
            return
        }
        // 2.504.0 (261213-I113, 이사장님 16시 9분 「1」) 탈것 말이 없으면 고속버스로 정하지 않음 — 공항이면 비행기, 섬이면 비행기·여객선 가운데, 모르면 넷 가운데 여쭘(「제주공항 가는 거 예매해 줘」를 고속버스로 찾던 일)
        let talMal = ["비행기", "항공", "기차", "ktx", "srt", "열차", "케이티엑스", "무궁화", "새마을", "itx", "여객선", "배편", "가는배", "뱃표", "배표", "시외버스", "고속버스", "버스"]
        if !talMal.contains(where: { z.lowercased().contains($0) }) {
            if z.contains("공항") { pyoMureumHagi(t + " 비행기표", z + "비행기표", dap); return }
            // 2.509.0 (261220, 이사장님 1시 12분 시험 — 「버스 가는 고속버스는 없습니다」, 「박물관 가는 비행기는 없습니다」) 방금 찾으신 먼 곳이 있으면 그곳에서 가까운 역·터미널로
            if z.count <= 10, let c = pyoChajeun, Date().timeIntervalSince(c.ttae) < 1800, meonGotInga(c.j) { talgotBaro(c.j, "", "\(c.j.ireum) 가는 표입니다. ", dap); return }
            let seom = ["제주", "울릉", "백령", "흑산", "홍도", "거문도", "연평", "덕적", "추자", "우도", "독도"].contains(where: { z.contains($0) })
            talMureum = (t, Date())
            Girok.shared.namgi("pyo_tal_mureum", ["seom": seom])
            dap(seom ? "비행기와 여객선 가운데 무엇으로 가십니까?" : "비행기, 고속버스, 시외버스, 여객선 가운데 무엇으로 가십니까?", true)
            return
        }
        let tal: String
        if z.contains("비행기") || z.contains("항공") { tal = "비행기표" }
        else if ["기차", "ktx", "srt", "열차", "케이티엑스", "무궁화", "새마을", "itx"].contains(where: { z.contains($0) }) { tal = "기차" }
        else if z.contains("여객선") || z.contains("배편") || z.contains("가는배") || z.contains("뱃표") { tal = "배편" }
        else if z.contains("시외버스") { tal = "시외버스표" }
        else { tal = "고속버스표" }
        // 날짜·시각 말
        var nal: [String] = []
        if let r = t.range(of: "[0-9]{1,2}월\\s*[0-9]{1,2}일", options: .regularExpression) { nal.append(String(t[r]).replacingOccurrences(of: " ", with: "")) }
        else { for w in ["오늘", "내일", "모레"] where t.contains(w) { nal.append(w); break } }
        for w in ["새벽", "아침", "오전", "오후", "저녁", "밤"] where t.contains(w) { nal.append(w); break }
        if let r = t.range(of: "[0-9]{1,2}시(\\s*[0-9]{1,2}분)?", options: .regularExpression) { nal.append(String(t[r]).replacingOccurrences(of: " ", with: "")) }
        // 가실 곳 — 「가는·갈·가자·가려고·행」 앞의 낱말(날짜·시각 말은 건너뜀)
        let ttui = t.replacingOccurrences(of: "([가-힣]{2,})행(\\s|$)", with: "$1 가는$2", options: .regularExpression).split(separator: " ").map(String.init)
        var dochak = ""
        let gaMal = ["갈", "가는", "가자", "가려고", "가려", "가고", "갈려고", "갈라고", "가요", "갈건데", "갈거야", "가려는데", "가는데"]
        if let i = ttui.firstIndex(where: { w in gaMal.contains(where: { w.hasPrefix($0) }) }), i > 0 {
            var k = i - 1
            let sigan = try? NSRegularExpression(pattern: "^(오늘|내일|모레|새벽|아침|오전|오후|저녁|밤|[0-9]{1,2}시|[0-9]{1,2}분)(에)?$")
            while k > 0, let re = sigan, re.firstMatch(in: ttui[k], range: NSRange(ttui[k].startIndex..., in: ttui[k])) != nil { k -= 1 }
            dochak = ttui[k].replacingOccurrences(of: "(으로|에는|에|를|을|로)$", with: "", options: .regularExpression)
            if dochak == "제주도" { dochak = "제주" }
            if ["오늘", "내일", "모레", "새벽", "아침", "오전", "오후", "저녁", "밤", "어디", "거기", "여기"].contains(dochak) { dochak = "" }
        }
        Girok.shared.namgi("pyo_mureum", ["dochak": dochak, "tal": tal, "mal": String(t.prefix(50))])
        if tal == "기차" {
            let gm = (dochak.isEmpty ? "" : "\(dochak) ") + "기차 예매해 줘"
            if myeongryeong([gm], MalSajeon.ttuk(gm), nil, dap) { return }
            cheoriSok([gm], dap)
            return
        }
        let jong = tal == "비행기표" ? "hanggong" : (tal == "배편" ? "bae" : (tal == "시외버스표" ? "siwoe" : "gosok"))
        var pj = PyoJul(tal: tal, jong: jong)
        if let n = MalHagi.pyoNalPuri(t) { pj.nal = n.mal; pj.nalMal = n.ilk }
        pj.dochak = dochak.count >= 2 ? dochak : ""
        // 2.504.0 (261213-I118, 이사장님 12-13 23시 23분 「1」) 가실 곳을 말씀하지 않으셨으면 길찾기에서 정해 두신 곳의 도시로
        var mokMal = ""
        if pj.dochak.isEmpty, pj.nal.isEmpty, ["gosok", "siwoe"].contains(pj.jong) || (pj.jong != "gicha" && pyoChajeun.map { GilGyehoek.jejuInga($0.j.lat, $0.j.lon) } == true),
           let c = pyoChajeun, Date().timeIntervalSince(c.ttae) < 1800, meonGotInga(c.j), !(GilGyehoek.jejuInga(c.j.lat, c.j.lon) && ["gosok", "siwoe"].contains(pj.jong)) {
            talgotBaro(c.j, pj.jong, "\(c.j.ireum) 가는 표입니다. ", dap); return
        }
        // 2.516.23 (이사장님 2027-01-01 18시 5분) 찾아 둔 곳이 지금 계신 도시면 표의 가실 곳이 될 수 없음 — 「비행기표 예매하자」를 서울에서 서울로 찾던 일. 다른 도시면 예전대로
        if pj.dochak.isEmpty, let gm = gilMokjeok(), gm.dosi != jigeumDosi() {
            pj.dochak = gm.dosi
            mokMal = "길찾기에서 찾으신 \(gm.ireum) 쪽, \(gm.dosi)의 \(MalHagi.malEuro(pj.jong == "hanggong" ? "공항" : (pj.jong == "bae" ? "항구" : "터미널"))) 찾겠습니다. 다른 곳이면 그 도시 이름을 말씀해 주십시오. "
            Girok.shared.namgi("pyo_gil_mokjeok", ["dosi": gm.dosi])
        }
        pyoJul = pj
        let cheot = yemaeCheotAllim()
        // 2.509.0 (261219, 이사장님 22시 6분 「노선이 없는 곳의 대화는 아예 안 되게 하는 게 맞아」) 날짜보다 노선을 먼저 — 어디서 어디로를 알면 곧바로 노선이 있는지 보고, 없으면 거기서 끝냄
        if let m = t.range(of: "([가-힣]{2,10})에서", options: .regularExpression) {
            let c = String(t[m].dropLast(2))
            if !["여기", "거기", "지금", "집"].contains(c) { pyoJul?.chulDosi = c }
        }
        if pj.dochak.isEmpty {
            pyoMutgi(2, cheot + "\(pj.tal.replacingOccurrences(of: "표", with: "")) 예매입니다. 어디로 가시나요? 제주, 부산처럼 말씀해 주십시오.", dap)
        } else {
            pyoHuboChatgi(pj.dochak, false, cheot + mokMal, dap)
        }
    }

    /// 「제주국제공항으로」·「센트럴시티로」 — 받침 따라 으로/로(ㄹ 받침은 로), 괄호는 뺌
    static func malEuro(_ w0: String) -> String {
        let w = w0.replacingOccurrences(of: "\\s*\\(.*\\)", with: "", options: .regularExpression)
        guard let c = w.unicodeScalars.last, (0xAC00...0xD7A3).contains(c.value) else { return w + "로" }
        let bat = (c.value - 0xAC00) % 28
        return w + ((bat == 0 || bat == 8) ? "로" : "으로")
    }

    /// 2.504.0 (261213-I118, 이사장님 12-13 23시 23분 「1」) 주소에서 도시 이름 — 「부산광역시 해운대구」→부산, 「경기도 수원시」→수원, 「제주특별자치도 서귀포시」→서귀포
    static func dosiIreum(_ juso: String) -> String? {
        let w = juso.split(separator: " ").map(String.init)
        guard let a = w.first, !a.isEmpty else { return nil }
        func ttem(_ x: String) -> String { (x.count > 2 && (x.hasSuffix("시") || x.hasSuffix("군"))) ? String(x.dropLast()) : x }
        for suf in ["특별시", "광역시", "특별자치시"] where a.hasSuffix(suf) { return String(a.dropLast(suf.count)) }
        // 2.509.0 (261220, 이사장님 1시 12분 시험 — 「버스 가는 고속버스는 없습니다」, 「박물관 가는 비행기는 없습니다」) 서버가 주소 자리에 「버스 정류장이나 승강장」·「박물관」 같은 종류를 주어 그 첫 낱말을 도시로 안 일 — 진짜 시·도·군 이름일 때만
        guard ["서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종", "경기", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주"].contains(a) || a.hasSuffix("도") || (a.count >= 3 && (a.hasSuffix("시") || a.hasSuffix("군"))) else { return nil }
        let doMal = ["경기", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주"]
        if (a.hasSuffix("도") || doMal.contains(a)), w.count > 1 { return ttem(w[1]) }
        return ttem(a)
    }

    /// 2.504.0 (261213-I118) 길찾기에서 정해 두신 가실 곳 — 가는 중인 여정, 아니면 30분 안에 찾으신 곳
    private func gilMokjeok() -> (ireum: String, dosi: String)? {
        // 방금 찾으신 곳이 먼저 — 제주 안이면 제주
        if let c = pyoChajeun, Date().timeIntervalSince(c.ttae) < 1800 {
            if GilGyehoek.jejuInga(c.j.lat, c.j.lon) { return (c.j.ireum, "제주") }
            if let d = MalHagi.dosiIreum(c.j.juso), d.count >= 2 { return (c.j.ireum, d) }
        }
        if let y = YeojeongEngine.shared.jigeum, y.danggye != .dochak, let d = MalHagi.dosiIreum(y.mokjeok.juso), d.count >= 2 { return (y.mokjeok.ireum, d) }
        if let j = mok, Date().timeIntervalSince(mokTtae) < 1800, let d = MalHagi.dosiIreum(j.juso), d.count >= 2 { return (j.ireum, d) }
        if let c = pyoChajeun, Date().timeIntervalSince(c.ttae) < 1800, let d = MalHagi.dosiIreum(c.j.juso), d.count >= 2 { return (c.j.ireum, d) }
        return nil
    }

    /// 2.504.0 (261213-I118) 지금 계신 도시 — 「서울」·「수원」
    private func jigeumDosi() -> String? {
        guard let j = JiyeokEngine.shared.majimak else { return nil }
        if let d = MalHagi.dosiIreum(j.sido + " " + j.sigungu.joined(separator: " ")), d.count >= 2 { return d }
        return nil
    }

    /// 2.504.0 (261213-I118, 이사장님 12-13 23시 19분 「딱 한 번쯤은」) 예매를 처음 시작하실 때 한 번만 — 적어 두면 자동으로 넣어 드린다는 안내
    private func yemaeCheotAllim() -> String {
        let k = "yemae_jeokgi_allim_1"
        if UserDefaults.standard.bool(forKey: k) { return "" }
        UserDefaults.standard.set(true, forKey: k)
        Girok.shared.namgi("yemae_cheot_allim", [:])
        return "처음 한 번만 말씀드립니다. 예매할 때 넣어야 하는 이름, 생년월일, 성별, 연락처, 이메일, 장애 정도를 설정 탭의 내 서류 보관함, 적어 두기에 미리 등록해 두시면 길눈이 예매 화면에 자동으로 입력해 드립니다. "
    }

    /// 2.504.0 (261213-I119) 할인 줄이 장애인 본인 할인인가 — 동반·보호자·제주도민·소아·국가유공·상이·만65 줄은 아님
    static func halinBonin(_ g: String) -> Bool {
        g.contains("장애") && g.range(of: "동반|보호자|제주도민|소아|국가유공|상이|만\\s*65", options: .regularExpression) == nil
    }

    /// 코레일 전화 앞에 — 적어 둔 회원번호를 읽어 드리거나 적는 법을 알려 드림
    static func korailHoewon() -> String {
        let v = Seoryuham.hoewonEun("korail")
        return v.isEmpty ? "회원번호를 길눈에 적어 두시면 통화 전에 읽어 드립니다. 코레일 회원번호 1234 5678 적어 줘처럼 말씀하십시오. " : "적어 두신 코레일 회원번호는 \(Seoryuham.hoewonIlkgi(v))입니다. 상담원이 물으면 불러 주십시오. "
    }

    /// 회원번호 말 — 읽기·적기. 회원번호 말이 아니면 nil
    static func hoewonMal(_ t: String, _ z0: String) -> String? {
        let z = z0.lowercased()
        let hoe = z.contains("회원번호") || z.contains("스카이패스") || z.contains("멤버십번호") || (z.contains("아이디") && Seoryuham.hoewon.contains { h in h.2.contains { z.contains($0) } })
        guard hoe, z.count <= 40 else { return nil }
        let k = Seoryuham.hoewon.first { h in h.2.contains { z.contains($0) } }
        let jeok = ["적어", "저장", "등록", "기억", "넣어", "담아"].contains { z.contains($0) }
        let sutja = t.filter { $0.isNumber }
        if jeok {
            guard let k = k else { return "어느 회원번호인지 함께 말씀해 주십시오. 코레일 회원번호 1234 5678 적어 줘처럼요." }
            guard sutja.count >= 4 else { return "\(k.1)를 숫자로 말씀해 주십시오. 영문이 섞인 아이디는 설정의 내 서류 보관함, 회원번호 적어 두기에 적어 주십시오." }
            Seoryuham.hoewonJeokgi(k.0, sutja)
            return "\(k.1)를 \(Seoryuham.hoewonIlkgi(sutja))로 적어 두었습니다. 이 폰 안에만 있습니다. 회원번호 알려 줘라고 하시면 읽어 드립니다."
        }
        if let k = k {
            let v = Seoryuham.hoewonEun(k.0)
            if v.isEmpty { return "\(k.1)가 적혀 있지 않습니다. \(k.2[0]) 회원번호 1234 5678 적어 줘처럼 말씀하시거나, 설정의 내 서류 보관함, 회원번호 적어 두기에 적어 주십시오." }
            return "\(k.1)는 \(Seoryuham.hoewonIlkgi(v))입니다. 글자로는 \(v)입니다."
        }
        let da = Seoryuham.hoewon.compactMap { h -> String? in let v = Seoryuham.hoewonEun(h.0); return v.isEmpty ? nil : "\(h.1)는 \(Seoryuham.hoewonIlkgi(v))" }
        if da.isEmpty { return "적어 두신 회원번호가 없습니다. 코레일 회원번호 1234 5678 적어 줘처럼 말씀하시거나, 설정의 내 서류 보관함, 회원번호 적어 두기에 적어 주십시오." }
        return da.joined(separator: ". ") + "입니다."
    }

    /// 표 예매 물음 — 단계와 물은 말을 남겨 「다시」에 되풀이
    private func pyoMutgi(_ dan: Int, _ m: String, _ dap: @escaping (String, Bool) -> Void) {
        // 2.510.0 (261220 말 시험에서 찾음) 「처음 한 번만 말씀드립니다」가 다시 여쭐 때마다 나오던 것
        var m1 = m; if m.hasPrefix("처음 한 번만"), let r = m.range(of: "입력해 드립니다. ") { m1 = String(m[r.upperBound...]) }
        pyoJul?.dan = dan; pyoJul?.mureum = m1; pyoJul?.ttae = Date()
        Girok.shared.namgi("pyo_dan", ["dan": dan, "tal": pyoJul?.tal ?? ""])
        dap(m, true)
    }

    /// 「27년 4월 13일 오후 3시」·「내일 아침 9시」 → 찾기 말(4월13일 오후 3시)과 읽는 말(2027년 4월 13일 오후 3시)
    static func pyoNalPuri(_ t0: String) -> (mal: String, ilk: String)? {
        let t = t0.replacingOccurrences(of: " ", with: "")
        let cal = Calendar.current; let onul = cal.startOfDay(for: Date())
        var dc = cal.dateComponents([.year, .month, .day], from: onul)
        var ikkeum = false
        if let r = t.range(of: "([0-9]{1,2})월([0-9]{1,2})일", options: .regularExpression) {
            let ps = t[r].replacingOccurrences(of: "일", with: "").components(separatedBy: "월")
            guard ps.count == 2, let mo = Int(ps[0]), let da = Int(ps[1]), (1...12).contains(mo), (1...31).contains(da) else { return nil }
            dc.month = mo; dc.day = da; ikkeum = true
            if let yr = t.range(of: "([0-9]{2,4})년", options: .regularExpression), var y = Int(t[yr].dropLast()) {
                if y < 100 { y += 2000 }
                dc.year = y
            } else if let d = cal.date(from: dc), d < onul { dc.year = (dc.year ?? 2026) + 1 }
        } else if t.contains("모레") { dc = cal.dateComponents([.year, .month, .day], from: cal.date(byAdding: .day, value: 2, to: onul)!); ikkeum = true }
        else if t.contains("내일") { dc = cal.dateComponents([.year, .month, .day], from: cal.date(byAdding: .day, value: 1, to: onul)!); ikkeum = true }
        else if t.contains("오늘") { ikkeum = true }
        guard ikkeum, let nal = cal.date(from: dc), nal >= onul else { return nil }
        var ttae = ""
        for w in ["새벽", "아침", "오전", "오후", "저녁", "밤"] where t.contains(w) { ttae = w; break }
        var si = ""
        if let r = t.range(of: "[0-9]{1,2}시([0-9]{1,2}분|반)?", options: .regularExpression) { si = String(t[r]) }
        // 2.504.0 (261213-I119, 이사장님 23시 50분 「2027년 12월 19일」을 올해 12월 19일로 찾던 일) 올해가 아니면 해를 붙여 찾음
        let olhae = cal.component(.year, from: onul)
        let mal = (dc.year! != olhae ? "\(dc.year!)년" : "") + "\(dc.month!)월\(dc.day!)일" + (ttae.isEmpty ? "" : " \(ttae)") + (si.isEmpty ? "" : " \(si)")
        let ilk = "\(dc.year!)년 \(dc.month!)월 \(dc.day!)일" + (ttae.isEmpty ? "" : " \(ttae)") + (si.isEmpty ? "" : " " + si.replacingOccurrences(of: "시", with: "시 ").trimmingCharacters(in: .whitespaces))
        return (mal, ilk)
    }

    /// 고른 말 — 「1번」·「일 번」·「첫 번째」·「둘째」 또는 이름의 일부
    static func pyoGorim(_ t: String, _ hubo: [(ireum: String, chatgi: String)]) -> Int? {
        let z = t.replacingOccurrences(of: " ", with: "")
        if let r = z.range(of: "[0-9]{1,2}", options: .regularExpression), let n = Int(z[r]), n >= 1, n <= hubo.count { return n - 1 }
        let su: [(String, Int)] = [("첫", 1), ("하나", 1), ("일번", 1), ("일반", 1), ("두번", 2), ("둘", 2), ("이번", 2), ("세번", 3), ("셋", 3), ("삼번", 3), ("네번", 4), ("넷", 4), ("사번", 4), ("다섯", 5), ("오번", 5), ("여섯", 6), ("육번", 6)]
        for (w, n) in su where z.contains(w) && n <= hubo.count { return n - 1 }
        let zz = z.replacingOccurrences(of: "(으로|로|에서|요|할게|해줘|해|이요)$", with: "", options: .regularExpression)
        guard zz.count >= 2 else { return nil }
        if let i = hubo.firstIndex(where: { $0.ireum.replacingOccurrences(of: " ", with: "").contains(zz) || zz.contains($0.chatgi.replacingOccurrences(of: "\\(.*\\)", with: "", options: .regularExpression)) }) { return i }
        return nil
    }

    private static let PYO_IREUM = ["hanggong": "비행기", "gosok": "고속버스", "siwoe": "시외버스", "bae": "배"]

    /// 2.509.0 (261219) 가실 곳(chul=false)·떠나는 곳(chul=true)의 도시를 받아, 둘 다 알면 노선이 있는지부터 봄(서버 yemae_noseon.php).
    ///   실제로 이어지는 공항·터미널·항구만 여쭘. 옛 방식은 이름이 비슷한 터미널을 모두 불러 드려, 갈 수 없는 광주운암을 고르시게 했음(12-18)
    private func pyoHuboChatgi(_ mal: String, _ chul: Bool, _ dwiMal: String, _ dap: @escaping (String, Bool) -> Void) {
        guard pyoJul != nil else { return }
        if chul { pyoJul?.chulDosi = mal } else { pyoJul?.dochak = mal }
        pyoJul?.chul = ""; pyoJul?.hubo = []; pyoJul?.jjak = []
        if pyoJul!.dochak.isEmpty { pyoMutgi(2, dwiMal + "어디로 가시나요? 제주, 부산처럼 말씀해 주십시오.", dap); return }
        var ap = dwiMal
        if pyoJul!.chulDosi.isEmpty {
            guard let jd = jigeumDosi() else { pyoMutgi(4, dwiMal + "어디서 출발하시나요? 서울, 수원, 부산처럼 말씀해 주십시오.", dap); return }
            pyoJul?.chulDosi = jd; ap += "지금 계신 \(jd)에서 찾습니다. "
        }
        let pj = pyoJul!
        let im = MalHagi.PYO_IREUM[pj.jong] ?? "차"
        Task { @MainActor in
            let d = try? await Tongsin.shared.getSae("yemae_noseon.php", ["jong": pj.jong, "chul": pj.chulDosi, "dochak": pj.dochak])
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            guard self.pyoJul != nil else { return }
            guard let o = o, (o["ok"] as? Bool) == true else {
                Girok.shared.namgi("pyo_noseon", ["jong": pj.jong, "chul": pj.chulDosi, "dochak": pj.dochak, "su": -1])
                self.pyoJul = nil
                dap(ap + "\(im) 노선을 지금 확인하지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return
            }
            let jj: [(chul: String, chulI: String, dochak: String, dochakI: String)] = ((o["jjak"] as? [[String: Any]]) ?? []).compactMap { x in
                guard let c = x["chul"] as? String, let e = x["dochak"] as? String else { return nil }
                return (c, (x["chulI"] as? String) ?? c, e, (x["dochakI"] as? String) ?? e)
            }
            let ttan = ((o["ttan"] as? [String]) ?? []).filter { MalHagi.PYO_IREUM[$0] != nil }
            Girok.shared.namgi("pyo_noseon", ["jong": pj.jong, "chul": pj.chulDosi, "dochak": pj.dochak, "su": jj.count, "ttan": ttan.joined(separator: ",")])
            if jj.isEmpty {
                let hwaksil = (o["hwaksil"] as? Bool) ?? false   // 자료가 온전해 없다고 잘라 말해도 되는가(배·자료가 늦은 노선은 아님)
                var m = ap + "\(pj.chulDosi)에서 \(pj.dochak) 가는 \(im)는 " + (hwaksil ? "없습니다." : "자료에 없습니다.")
                // 2.512.0 (261220, 이사장님 13시 52분 시험 — 「현충사」에 노선이 없다고만 하고 끝나던 일) 도시가 아니라 장소면 그곳을 찾아 가까운 터미널로
                if MalHagi.dosiIreum(pj.dochak) == nil, let h = await Chatgi.jangso(pj.dochak)?.first, self.pyoJul != nil, self.meonGotInga(h),
                   h.ireum.replacingOccurrences(of: " ", with: "").contains(pj.dochak.replacingOccurrences(of: " ", with: "")) {
                    let ju = await Chatgi.juso(h.lat, h.lon) ?? ""
                    self.pyoJul = nil; self.mureum = .eopseum
                    self.chajeunJeokgi(h)
                    Girok.shared.namgi("pyo_jangso", ["mok": String(h.ireum.prefix(20))])
                    self.talgotBaro(h, pj.jong, (ju.isEmpty ? "\(h.ireum)에서 " : "\(h.ireum)\(MalHagi.eun(h.ireum)) \(ju)에 있습니다. ") + "가까운 곳까지 가는 차를 찾습니다. ", dap)
                    return
                }
                if ttan.isEmpty { self.pyoJul = nil; dap(m, false); return }
                self.pyoJul?.ttan = ttan
                let l = ttan.compactMap { MalHagi.PYO_IREUM[$0] }
                m += " \(l.joined(separator: ", "))는 있습니다. \(l.count > 1 ? "무엇으로 가시겠습니까?" : "\(l[0])로 예매할까요?")"
                self.pyoMutgi(6, m, dap)
                return
            }
            self.pyoJul?.jjak = Array(jj.prefix(6))
            self.pyoJul?.hubo = jj.prefix(6).map { (ireum: "\($0.chulI)에서 \($0.dochakI)", chatgi: $0.chul) }
            if jj.count == 1 { self.pyoGoreun(0, false, ap, dap); return }
            let mok = self.pyoJul!.hubo.enumerated().map { "\($0.offset + 1)번 \($0.element.ireum)" }.joined(separator: ", ")
            let pjP = self.pyoJul!
            self.pyoPan("노선", "\(im) 노선을 골라 주십시오.", pjP.hubo.map { $0.ireum }, pjP) { i, d in MalHagi.shared.pyoGoreun(i, false, "", d) }
            self.pyoMutgi(3, ap + "\(im)는 \(mok)이 있습니다. 몇 번으로 가시겠습니까?", dap)
        }
    }

    /// 고른 구간을 정하고, 날짜를 모르면 그때 여쭘. 날짜까지 알면 찾기로
    private func pyoGoreun(_ i: Int, _ chul: Bool, _ ap: String, _ dap: @escaping (String, Bool) -> Void) {
        guard var pj = pyoJul, i < pj.jjak.count else { return }
        let j = pj.jjak[i]
        pj.chul = j.chul; pj.chulIreum = j.chulI; pj.dochak = j.dochak; pj.dochakIreum = j.dochakI
        pyoJul = pj
        if YemaeDoumi.shared.pan != nil { YemaeDoumi.shared.pan = nil; GilGil.shared.cheotHwamyeon() }
        if pj.nal.isEmpty {
            pyoMutgi(1, ap + "\(j.chulI)에서 \(j.dochakI) 가는 \(MalHagi.PYO_IREUM[pj.jong] ?? "차")가 있습니다. 언제 가십니까? 27년 4월 13일 오후 3시처럼 년, 월, 일, 시로 말씀해 주십시오.", dap)
            return
        }
        pyoMachim(ap, dap)
    }

    /// 2.509.0 (261220, 이사장님 승인 「그래」) 여쭌 말을 못 들으셨다는 뜻의 말 — 「말을 해」를 가실 곳 이름으로 받던 일(12-20 0시 26분)
    static func motDeureumMal(_ z: String) -> Bool {
        ["말을해", "말해봐", "말좀해", "왜말이", "안들", "못들", "어디로갈까", "어디로가냐", "뭐라", "대답해", "대답을"].contains { z.contains($0) } || z == "말해" || z == "뭐" || z == "응"
    }
    static func ojeonOhuMoreum(_ nal: String) -> Bool {
        guard let r = nal.range(of: "[0-9]{1,2}시", options: .regularExpression), let h = Int(nal[r].dropLast()), h >= 1, h <= 11 else { return false }
        return !["새벽", "아침", "오전", "오후", "저녁", "밤"].contains { nal.contains($0) }
    }
    private func ojeonOhuNeoki(_ w: String, _ dap: @escaping (String, Bool) -> Void) {
        guard var pj = pyoJul else { return }
        func neo(_ s: String) -> String { s.replacingOccurrences(of: "([0-9]{1,2}시)", with: "\(w) $1", options: .regularExpression) }
        pj.nal = neo(pj.nal); pj.nalMal = neo(pj.nalMal); pyoJul = pj
        pyoMachim("", dap)
    }
    /// 2.509.0 (261220, 이사장님 승인 「그래」) 여쭙는 것을 고르는 화면에도 — 말을 못 알아들어도 화면은 그대로 남아 쓸어서 고르실 수 있음
    private func pyoPan(_ jemok: String, _ mureum: String, _ gari: [String], _ pj: PyoJul, _ goreum: @escaping (Int, @escaping (String, Bool) -> Void) -> Void) {
        YemaeDoumi.shared.panYeolgi(YemaeDoumi.GoreugiPan(jemok: jemok, mureum: mureum, gari: gari, mokrok: false, goreum: { i in
            GilGil.shared.cheotHwamyeon()
            MalHagi.shared.pyoJul = pj
            goreum(i) { t, m in MalHagi.shared.nujeunDap(t, m) }
        }, dwiro: nil))
    }

    /// 2.516.21 (이사장님 2027-01-01 14시 34분 「시간으로 말하게하지말고 번호로 하는게 좋겠어」) 들려 드린 차례와 번호가 같은 떠나는 시각들, 들려 드린 수
    private var siganSunseo: [String] = []
    private var siganIlgeun = 0
    /// 서버가 읽어 준 편들 앞에 번호를 붙임. 차례는 말씀하신 때부터 차례로, 그 뒤에 더 이른 편을 가까운 것부터. 들려 준 시각과 차례가 어긋나면 번호를 붙이지 않음(nil)
    static func beonhoMal(_ mal: String, _ sigan: [String], _ si: Int) -> (mal: String, l: [String], k: Int)? {
        guard let g = try? NSRegularExpression(pattern: "(?:편 있습니다\\. (?:먼저 [세네] 편은 )?|그 앞 [차배]는 )((?:오전|오후) .+?)입니다\\."),
              let m = g.firstMatch(in: mal, range: NSRange(mal.startIndex..., in: mal)), let r = Range(m.range(at: 1), in: mal) else { return nil }
        let jul = mal[r].components(separatedBy: ", ")
        func h(_ s: String) -> Int { Int(s.prefix(2)) ?? 0 }
        let dwi = sigan.filter { h($0) >= si }
        let ap = dwi.isEmpty ? Array(sigan.suffix(jul.count)) : dwi
        let l = ap + (dwi.isEmpty ? Array(sigan.dropLast(jul.count)) : sigan.filter { h($0) < si }).reversed()
        guard !jul.isEmpty, jul.count <= l.count, zip(jul, l).allSatisfy({ $0 == ojeonOhuMal($1) || $0.hasPrefix(ojeonOhuMal($1) + " ") }) else { return nil }
        return (mal.replacingCharacters(in: r, with: jul.enumerated().map { "\($0.offset + 1)번 \($0.element)" }.joined(separator: ", ")), l, jul.count)
    }
    /// 떠나는 시각을 고르는 중 「다음」 — 번호를 이어서 다섯씩
    private func siganDaeum(_ p: YemaeDoumi.GoreugiPan, _ dap: @escaping (String, Bool) -> Void) {
        if siganIlgeun >= p.gari.count { siganIlgeun = 0; dap("다 읽어 드렸습니다. 번호로 골라 주십시오. 처음부터 다시 들으시려면 다음이라고 말씀해 주십시오.", true); return }
        let a = siganIlgeun, b = min(a + 5, p.gari.count)
        siganIlgeun = b
        dap((a..<b).map { "\($0 + 1)번 \(p.gari[$0])" }.joined(separator: ". ") + ". 번호로 골라 주십시오." + (b < p.gari.count ? " 더 들으시려면 다음이라고 말씀해 주십시오." : ""), true)
    }

    /// 2.509.0 (261220, 이사장님 승인 「그래」) 찾은 고속버스·시외버스·배의 떠나는 시각을 고르는 화면
    private func siganPan(_ chul: String, _ dochak: String, _ sigan: [String], _ jong: String) {
        // 2.510.0 (261220 말 시험에서 찾음) 오후 4시라고 하셨는데 오전 5시 30분부터 나오던 것 — 말씀하신 시각에서 가까운 것부터
        var l = sigan
        if let b = HanggongJosa.siganBun(pyoMajimak?.nal ?? "") {
            func bun(_ s: String) -> Int { let p = s.split(separator: ":").compactMap { Int($0) }; return p.count == 2 ? p[0] * 60 + p[1] : 0 }
            l = l.enumerated().sorted { let x = abs(bun($0.element) - b), y = abs(bun($1.element) - b); return x != y ? x < y : $0.offset < $1.offset }.map { $0.element }
        }
        if siganSunseo.count == sigan.count { l = siganSunseo }   // 2.516.21 들려 드린 번호와 같은 차례
        l = Array(l.prefix(40))
        YemaeDoumi.shared.panYeolgi(YemaeDoumi.GoreugiPan(jemok: "떠나는 시각", mureum: "\(chul)에서 \(dochak) 가는 \(MalHagi.PYO_IREUM[jong] ?? "차")의 시각을 번호로 골라 주십시오.",
            gari: l.map { MalHagi.ojeonOhuMal($0) }, mokrok: false, goreum: { i in
                GilGil.shared.cheotHwamyeon()
                let p = l[i].split(separator: ":").compactMap { Int($0) }
                guard p.count == 2 else { return }
                let m = "\(p[0])시" + (p[1] > 0 ? " \(p[1])분" : "") + " \(jong == "bae" ? "배" : "차") 예매해 줘"
                MalHagi.shared.cheoriSok([m]) { t, mu in MalHagi.shared.nujeunDap(t, mu) }
            }, dwiro: nil))
    }

    /// 구간과 날짜가 다 정해짐 — 시간표와 자리를 찾음
    private func pyoMachim(_ ap: String, _ dap: @escaping (String, Bool) -> Void) {
        guard let pj = pyoJul, !pj.chul.isEmpty, !pj.nal.isEmpty else { return }
        // 2.509.0 (261220, 이사장님 승인 「그래」) 「12월 26일 4시」를 새벽 4시로 알던 일 — 1시에서 11시는 오전인지 오후인지 여쭘
        if MalHagi.ojeonOhuMoreum(pj.nal) {
            pyoPan("오전 오후", "\(pj.nalMal), 오전입니까, 오후입니까?", ["오전", "오후"], pj) { i, d in MalHagi.shared.ojeonOhuNeoki(i == 0 ? "오전" : "오후", d) }
            pyoMutgi(7, ap + "\(pj.nalMal), 오전입니까, 오후입니까? 1번 오전, 2번 오후.", dap)
            return
        }
        let ck = pj.chul
        pyoJul = nil
        pyoMajimak = pj
        chulDaean = []   // 2.509.0 노선이 있는 구간만 고르므로 다른 터미널로 더 찾지 않음
        let s2 = "\(pj.nal) \(ck)에서 \(pj.dochak) 가는 \(pj.tal == "배편" ? "여객선 표" : pj.tal) 알아봐 줘"
        YemaeDoumi.shared.saeroDakgi()
        if YemaeDoumi.shared.pan != nil { YemaeDoumi.shared.pan = nil; GilGil.shared.cheotHwamyeon() }
        HanggongJosa.shared.baram = pj.tal == "비행기표" ? HanggongJosa.siganBun(pj.nal) : nil
        Girok.shared.namgi("pyo_chul", ["chul": ck, "dochak": pj.dochak, "tal": pj.tal])
        let apMal = ap + "\(pj.chulIreum)에서 \(MalHagi.malEuro(pj.dochakIreum)), \(pj.nalMal)입니다. 이제 좌석이 있는지 확인하겠습니다. "
        pyoSijakTtae = Date()
        var cheot = true
        let dap2: (String, Bool) -> Void = { m, ieo in
            if cheot {
                cheot = false
                let gidarim = m.contains("걸립니다") || m.contains("살피는")
                if !gidarim { MalHagi.shared.pyoSijakTtae = nil }
                dap(apMal + (gidarim ? "" : "예매 가능성을 확인하고 예매를 시작하겠습니다. ") + m, ieo)
            } else { dap(m, ieo) }
        }
        if myeongryeong([s2], MalSajeon.ttuk(s2), nil, dap2) { return }
        cheoriSok([s2], dap2)
    }

    // 2.504.0 (261213-I109, 이사장님 승인) 카카오 T 열기 — 한 번만, 잠긴 화면이면 켜실 때
    private var kakaotTtae = Date.distantPast
    private var kakaotGwan: NSObjectProtocol?
    private func kakaotYeolgi(_ jamgim: Bool) {
        kakaotTtae = Date()
        let yeolgi = {
            UIApplication.shared.open(URL(string: "kakaot://")!) { ok in
                Girok.shared.namgi("kakaot_yeolgi", ["ok": ok])
                if !ok { UIApplication.shared.open(URL(string: "https://apps.apple.com/kr/app/id981110422")!) }
            }
        }
        if let g = kakaotGwan { NotificationCenter.default.removeObserver(g); kakaotGwan = nil }
        if jamgim {
            Girok.shared.namgi("kakaot_daegi", [:])
            kakaotGwan = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                if let g = self?.kakaotGwan { NotificationCenter.default.removeObserver(g); self?.kakaotGwan = nil }
                self?.kakaotTtae = Date()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { yeolgi() }
            }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { yeolgi() }
    }

    /// 2.504.0 (261213-I109, 이사장님 승인) 찾은 차편이 20분 안에 있고 말이 시각뿐이면(「오전 10시」, 「6시 차」, 「여섯 시 반 거로 해 줘」) 「…예매」 말로 바꿈
    /// 2.504.0 (261213-I109) 다른 도우미나 길눈을 부르는 말뿐인가(시리야·헤이 시리·빅스비·오케이 구글·길눈아·하이 길눈)
    static func bureumMalMan(_ z: String) -> Bool {
        let l = z.lowercased()
        return ["siri", "시리야", "시리", "헤이시리", "빅스비", "오케이구글", "헤이구글", "길눈아", "하이길눈", "길눈", "헤이길눈"].contains(where: { l == $0 || l == $0 + "야" || (l.hasPrefix($0) && l.count <= $0.count + 2) })
    }
    /// 2.504.0(261213) 「07:50」 → 「오전 7시 50분」
    static func ojeonOhuMal(_ s: String) -> String {
        let p = s.split(separator: ":"); guard p.count == 2, let h = Int(p[0]), let mi = Int(p[1]) else { return s }
        let h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h)
        return (h < 12 ? "오전 " : "오후 ") + "\(h12)시" + (mi > 0 ? " \(mi)분" : "")
    }
    static func yemaeSiganMal(_ z: String) -> String? {
        guard YemaeDoumi.shared.majimakChatgi != nil, Date().timeIntervalSince(YemaeDoumi.shared.majimakTtae) < 1200, !z.contains("에서"), z.count <= 18 else { return nil }
        var t = z
        let su: [(String, String)] = [("열두시", "12시"), ("열한시", "11시"), ("열시", "10시"), ("아홉시", "9시"), ("여덟시", "8시"), ("일곱시", "7시"), ("여섯시", "6시"), ("다섯시", "5시"), ("네시", "4시"), ("세시", "3시"), ("두시", "2시"), ("한시", "1시")]
        for (k, v) in su { t = t.replacingOccurrences(of: k, with: v) }
        t = t.replacingOccurrences(of: "시반", with: "시30분")
        guard let r = t.range(of: "^(오전|오후|새벽|아침|낮|저녁|밤)?[0-9]{1,2}시([0-9]{1,2}분)?(쯤|경)?(에|에있는|출발)?(차|거|것|꺼|표|편|배|비행기|버스)?(로|으로|를|을)?(예매|예약)?(해|하자|할래|해줘|해주세요|부탁해|줘|요|주세요)?$", options: .regularExpression), r.lowerBound == t.startIndex else { return nil }
        return t.contains("예매") ? t : t + "예매"
    }

    #if targetEnvironment(simulator)
    /// 2.509.0 (261220, 이사장님 1시 12분 시험 뒤) 올리기 전 시험 — 하신 말씀을 글로 차례차례 넣어 길눈이 무어라 하는지 봄(시뮬레이터에서만, 폰에는 들어가지 않음)
    func malSihum(_ l: [String], _ i: Int = 0) {
        guard i < l.count else { NSLog("SIHUM 끝"); return }
        let m = l[i]
        if m == "==" { NSLog("SIHUM ----------"); pyoJul = nil; talMureum = nil; pyoChajeun = nil; mureum = .eopseum; jasehiGot = nil; YemaeDoumi.shared.pan = nil; YemaeDoumi.shared.majimakChatgi = nil; YeojeongEngine.shared.kkeut(); DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.malSihum(l, i + 1) }; return }
        NSLog("SIHUM 나: \(m)")
        // 2.516.25 고속버스 갈림길 시험에서만 — 차를 바로 엶, 다른 화면으로 나감, 단추를 누름, 기다림
        if m == "[예매열기]" {
            let fm = DateFormatter(); fm.dateFormat = "yyyyMMdd"
            YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "010", chul: "서울경부", dochakK: "700", dochak: "부산", nal: fm.string(from: Date().addingTimeInterval(86400 * 3)), sigan: "16:05"))
        } else if m == "[나가기]" { GilGil.shared.cheotHwamyeon() }
        else if m == "[창닫기 단추]" { YemaeDoumi.shared.gyeoljeDakgi() }
        else if m == "[첫째 단추]" { let y = YemaeDoumi.shared; if y.gosokBogi.isEmpty { if let g = y.gari.first { y.gilGoreugi(g) } } else { y.gosokGol(1) } }
        else if m == "[기다리기]" || m == "[화면꺼짐]" {}
        else if m == "[시외버스열기]" || m == "[여객선열기]" || m == "[비행기열기]" { YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "", chul: "동서울", dochakK: "", dochak: "속초", nal: "20270110", sigan: "14:00", jong: m == "[시외버스열기]" ? "siwoe" : (m == "[여객선열기]" ? "bae" : "hanggong_yb"))) }
        else if m.hasPrefix("고르기"), let n = Int(m.dropFirst(3)) { NSLog("SIHUM 화면: \(YemaeDoumi.shared.pan?.gari ?? [])"); YemaeDoumi.shared.panGol(n - 1) }
        else { cheoriSok([m]) { t, mu in NSLog("SIHUM 길눈: \(t) [듣기 \(mu)]"); self.dapMal = t } }
        DispatchQueue.main.asyncAfter(deadline: .now() + (Double(ProcessInfo.processInfo.environment["SIHUM_KAN"] ?? "") ?? 22)) { self.malSihum(l, i + 1) }
    }
    #endif
    private func dapHagi(_ t: String, _ mutneun0: Bool) {
        #if targetEnvironment(simulator)
        if !t.isEmpty { NSLog("SIHUM 길눈(늦은 대답): \(t)") }
        #endif
        sangtae = .swim
        let mutneun = mutneun0 || malbeotIeo
        malbeotIeo = false
        // 2.142.0 (261126, 이사장님 승인 「네」) 기다리는 동안 연 부름 귀를 대답 앞에서 내려놓음 —
        //   11-26 12시 48분 말벗 대답 뒤 그 귀가 열린 것으로 남아 대답 뒤 「길눈아」 귀를 새로 열지 못하고 51초 동안 부르셔도 듣지 않던 일(「몇 번을 불러야 답을 하니」)
        if araboYeolrim {
            araboYeolrim = false
            if bureumDolgo {
                bureumDolgo = false
                Girok.shared.namgi("arabo_gwi_naeryeom", [:])
            }
        }
        if !t.isEmpty { dapMal = t; makhimAllim(t) }
        // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 할 말이 없는 대답(그만·하던 일 멈춰·음악 틀기처럼 엔진이 스스로 말하는 명령)이면
        //   「네」 하고 다시 듣지 않음(안드로이드 MalHagi.kt dapHagi 와 같음) — 그만이라 하셨는데 다시 듣거나 막 나온 음악 위로 마이크를 열던 일
        if t.isEmpty {
            ieoGeumman = false
            watchMal = false
            ieoSu = 0
            jadongYeolim = 0
            Girok.shared.namgi("dap_kkeut", ["bin": true])
            bureumDasi(0.8)
            return
        }
        malHam(t) { [weak self] in
            guard let self = self else { return }
            // 2.49.0 묻는 말이든 아니든 대답 뒤에는 하이 길눈 없이 10초 이어 들음(딩동으로 알림). 말씀이 없으면 조용히 닫음
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 편집 중이거나 전화 중이면 이어 듣지 않음(안드로이드와 같이 이 자리에서 바로 봄)
            // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 전화를 거는 중(통화 확인 창)이면 이어 듣지 않음
            // 2.129.0 (261120-I83, 이사장님 승인 2026-11-20 「1」) 길눈이 일하는 중(안내·걷기·찾기)이면 길눈이 여쭌 때만 한 번 이어 듣고,
            //   묻지 않은 대답 뒤에는 이어 듣지 않고 바로 부름말 기다림으로 — 옆에서 하는 말을 알아듣고 「바꿀까요?」를 거듭 여쭈다 하던 일을 잊던 일
            // 2.130.0 (261121-I84, 이사장님 승인 2026-11-21 「1」) 새 말은 언제나 부름말(길눈아·하이 길눈)로 시작 — 길눈이 여쭌 대화 안에서만 부름말 없이 이어 들음(첫 화면도 같음)
            // 2.504.0 (261217-I121, 이사장님 말씀 12-17) 다만 말벗과 이야기할 때는 묻지 않은 대답 뒤에도 이어 들음(길눈이 일하는 중이 아닐 때)
            if !mutneun {
                Girok.shared.namgi("ieo_an", ["kkadak": MalHagi.ilhaneunJung ? "iljung" : "bureum_pilyo"])
            }
            if GinGeup.shared.sangtae == .eopseum && !self.ieoGeumman && !self.watchMal && self.ieoSu < 20
                && mutneun
                && !self.pyeonjipJung && !JeonhwaGamsi.shared.jeonhwaJung && !ChaBureugi.shared.geoneunJung {
                self.ieoSu += 1
                self.jadongYeolim += 1
                self.myeongryeongYeolgi(sori: true)
            } else {
                self.ieoGeumman = false
                self.watchMal = false
                self.ieoSu = 0
                self.jadongYeolim = 0
                Girok.shared.namgi("dap_kkeut", [:])
                self.bureumDasi(0.8)   // 2.26.0 땡은 대답 앞에서 이미 울림
            }
        }
    }

    /// 길눈이 말하기 — 말소리를 꺼 두셨으면 보이스오버로
    private func malHam(_ t: String, _ ihu: @escaping () -> Void) {
        if t.isEmpty {
            SoriEngine.shared.kkeutnamyeon(ihu)
            return
        }
        if Seoljeong.shared.malKyeojim {
            SoriEngine.shared.mal(t, .annae)
            SoriEngine.shared.kkeutnamyeon(ihu)
        } else {
            SoriEngine.shared.kkokMal(t)
            SoriEngine.shared.malKkeutnamyeon(ihu)   // 2.514.0 다 들으신 뒤에
        }
    }

    // MARK: 하이 길눈

    private func haiGilnunBakkwim(_ on: Bool) {
        if on {
            MalDeutgi.heorak { [weak self] ok in
                guard let self = self else { return }
                if ok {
                    self.malHam("이제 하이 길눈이라고 부르시면 대답합니다.") { [weak self] in self?.bureumDasi(0.5) }
                } else {
                    Seoljeong.shared.haiGilnun = false
                    self.malHam("하이 길눈에는 마이크와 음성 인식 허락이 필요합니다. 아이폰 설정의 길눈에서 켜 주십시오.") {}
                }
            }
        } else {
            if sangtae != .deutneun { MalDeutgi.shared.meomchugi() }   // 2.12.1 마이크를 아주 닫음
            bureumDolgo = false
            SoriEngine.shared.deutgiKyeojim = false
        }
    }

    /// 2.516.6 안경 마이크 소리가 들어오기 시작함 — 폰 마이크가 막혀 쉬던 하이 길눈을 곧바로 엶
    func angyeongGwiYeollim() {
        guard Seoljeong.shared.haiGilnun, sangtae == .swim, !bureumDolgo else { return }
        bureumDasi(0.2)
    }

    /// 부름 기다리기를 다시 엶 — 길눈이 말하는 중이면 다 말한 뒤에
    private func bureumDasi(_ dwi: Double) {
        if sangtae == .swim { bureumSoriDollim() }   // 2.12.2 명령을 마쳤으면 멈췄던 소리를 되돌림
        guard !bureumYeyak else { return }
        bureumYeyak = true
        DispatchQueue.main.asyncAfter(deadline: .now() + dwi) { [weak self] in
            guard let self = self else { return }
            self.bureumYeyak = false
            // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 전화를 거는 중이면 하이 길눈 귀도 잠시 쉬었다가(통화 확인 창을 읽는 보이스오버 소리를 부름으로 듣지 않게)
            if ChaBureugi.shared.geoneunJung { self.bureumDasi(5); return }
            guard Seoljeong.shared.haiGilnun, self.sangtae == .swim, !self.bureumDolgo, !self.pyeonjipJung,
                  GinGeup.shared.sangtae == .eopseum, !JeonhwaGamsi.shared.jeonhwaJung, MalDeutgi.heorakItda else {
                if !Seoljeong.shared.haiGilnun {
                    SoriEngine.shared.deutgiKyeojim = false
                    // 2.12.1 하이 길눈을 꺼 두셨으면 말로 하기를 마친 뒤 마이크를 닫음
                    if self.sangtae == .swim && MalDeutgi.shared.dolgoItda { MalDeutgi.shared.meomchugi() }
                }
                return
            }
            // 2.136.0 (261125, 이사장님 말씀 「말하는 중에도 길눈아·하이 길눈을 반드시 지키도록」) 길눈이 말하는 중이어도 기다리지 않고 곧바로 부름을 엶
            SoriEngine.shared.deutgiKyeojim = true
            let ok = MalDeutgi.shared.bureum(deureum: { [weak self] in
                self?.bureumDeureum()
            }, kkeunkim: { [weak self] in
                self?.bureumDolgo = false
                self?.bureumDasi(0.3)
            })
            self.bureumDolgo = ok
            Girok.shared.namgi("bureum_yeolgi", ["ok": ok])
            if ok { self.bureumSilpae = 0; self.swimAllimHam = false; return }
            self.bureumSilpae += 1
            // 2.134.0 (261123) 통화를 마친 뒤 앱이 뒤에 있으면 마이크가 열리지 않아 하이 길눈이 다섯 시간 가까이 쉬던 일(11-23 9시 27분~) —
            //   세 번 못 열면 쉬지 않고 1분·2분·5분 간격으로 계속 다시 열어 보고, 처음 쉴 때 한 번 「길눈을 한 번 열어 주십시오」 알림을 남김
            // 2.515.0 빌드 4 (261222-I137, 이사장님 승인 「그래」) 12-22 9시 29분 통화를 마친 뒤 길눈이 뒤에 있어 아이폰이 마이크를 내주지 않아(!int)
            //   하이 길눈이 1시간 반 동안 54번 헛시도만 하던 일 — 소리 없는 알림이라 이사장님이 알 길이 없었음.
            //   통화를 막 마친 뒤(2분 안)에는 첫 실패에 곧바로, 그 밖에는 세 번째 실패에 「소리 나는」 알림을 한 번 남김(보이스오버가 읽음)
            let tonghwaDwi = Date().timeIntervalSince(JeonhwaGamsi.shared.kkeutT) < 120
            if UIApplication.shared.applicationState == .background && (self.bureumSilpae >= 3 || tonghwaDwi) {
                // 2.516.5 (261226 15시~17시 한 번만 알리고 두 시간 동안 못 듣던 일) 계속 못 열면 30분마다 다시 알림
                if !self.swimAllimHam || Date().timeIntervalSince(self.swimAllimT) > 1800 {
                    self.swimAllimHam = true; self.swimAllimT = Date()
                    Girok.shared.namgi("bureum_swim", ["tonghwaDwi": tonghwaDwi, "silpae": self.bureumSilpae])
                    let c = UNMutableNotificationContent()
                    c.title = "하이 길눈이 쉬고 있습니다"
                    c.body = tonghwaDwi
                        ? "통화가 끝났습니다. 아이폰이 뒤에 있는 길눈에게 마이크를 다시 내주지 않습니다. 하이 길눈을 다시 쓰시려면 이 알림을 두드리거나 길눈을 한 번 열어 주십시오."
                        : "길눈이 뒤에 있는 동안 마이크를 다시 열지 못했습니다. 이 알림을 두드리거나 길눈을 한 번 열어 주시면 바로 다시 듣습니다."
                    c.sound = .default
                    c.interruptionLevel = .timeSensitive
                    c.threadIdentifier = "bureum-swim"
                    UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "bureum-swim", content: c,
                        trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)), withCompletionHandler: nil)
                }
                self.bureumDasi(self.bureumSilpae < 3 ? 60 : (self.bureumSilpae < 6 ? 120 : 300))
                return
            }
            self.bureumDasi(10)
        }
    }

    /// 2.12.2 "하이 길눈"을 들은 동안 멈추고 낮췄던 소리를 되돌림
    private var bureumSoriJurim = false
    private func bureumSoriDollim() {
        MalDeutgi.shared.moduSoriMeomchum(false)   // 2.26.0 멈췄던 다른 앱 소리도 되돌림
        guard bureumSoriJurim else { return }
        bureumSoriJurim = false
        BangsongEngine.shared.bureumMeomchum(false)
        MalDeutgi.shared.dareunSori(jurim: false)
    }

    /// 길눈이 막 말하려 함 — 명령 듣는 중 경고가 오면 경고부터(2.136.0 부름 기다리기는 닫지 않음)
    private func malSijakham() {
        if sangtae == .deutneun {
            myeongryeongChwiso()
            return
        }
        // 2.136.0 (261125, 이사장님 말씀) 길눈이 말하는 동안에도 부름 듣기를 닫지 않음 — 말하는 중에 「하이 길눈」·「길눈아」를 하시면
        //   곧바로 말을 끊고 명령을 들음. 길눈이 제 입으로 「길눈」·「하이」를 말한 것은 받아쓰기 쪽(jegaBureumMal)에서 거름
    }

    /// 2.140.0 (261125, 이사장님 승인 「1」) 대답을 기다리는 동안 부름 듣기를 엶 — 「길눈아」·「하이 길눈」을 하시면 기다리던 대답을 버림
    private func araboBureumYeolgi() {
        guard Seoljeong.shared.haiGilnun, sangtae == .araboneun, !bureumDolgo, !pyeonjipJung, MalDeutgi.heorakItda,
              !JeonhwaGamsi.shared.jeonhwaJung, GinGeup.shared.sangtae == .eopseum, !watchMal else { return }
        SoriEngine.shared.deutgiKyeojim = true
        let ok = MalDeutgi.shared.bureum(deureum: { [weak self] in
            self?.bureumDeureum()
        }, kkeunkim: { [weak self] in
            self?.bureumDolgo = false
            self?.bureumDasi(0.3)
        })
        bureumDolgo = ok
        araboYeolrim = ok
        Girok.shared.namgi("bureum_yeolgi", ["ok": ok, "arabo": true])
    }

    /// 2.140.0 (261125, 이사장님 승인 「1」) 기다리던 대답을 버림 — 화면을 만지셨거나 새로 부르심. 늦게 온 대답은 다른 말을 끊지 않고 조용히 버려짐
    private func gidarimBeorigi(_ iyu: String) {
        guard sangtae == .araboneun else { return }
        myeongBeon += 1
        araboGidarim = 0
        malbeotGidarim = 0
        SoriEngine.shared.daehwaGeuman()
        sangtae = .swim
        Girok.shared.namgi("gidarim_beorim", ["iyu": iyu, "cho": (Date().timeIntervalSince(deureunTtae) * 10).rounded() / 10])
    }

    /// 2.140.0 화면을 만지심(보이스오버 커서가 옮겨 감) — 말씀을 마치신 뒤 1.5초가 지나 만지셨으면 기다리던 대답을 버림
    func manjimGeodugi() {
        guard sangtae == .araboneun, Date().timeIntervalSince(deureunTtae) > 1.5 else { return }
        gidarimBeorigi("teochi")
        bureumDasi(0.5)
    }

    /// "하이 길눈"을 들음 — "네" 하고 명령을 들음
    private func bureumDeureum() {
        bureumDolgo = false
        if sangtae == .araboneun { gidarimBeorigi("bureum") }   // 2.140.0 기다리던 대답을 버리고 새 말씀을 따름
        guard sangtae == .swim, GinGeup.shared.sangtae == .eopseum else { return }
        guard !JeonhwaGamsi.shared.jeonhwaJung else { return }   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 전화 중에 들린 부름은 버림
        jadongYeolim = 0
        dasiHanbeon = false
        ijeonMal = SoriEngine.shared.majimak
        gakkaunYeokGaengsin()   // 2.12.5
        // 2.12.2 부름을 들으면 곧바로 길눈 방송을 멈추고 다른 앱 소리를 크게 낮춤(명령을 마치면 되돌림)
        bureumSoriJurim = true
        BangsongEngine.shared.bureumMeomchum(true)
        MalDeutgi.shared.dareunSori(jurim: true)
        SoriEngine.shared.modu_geodugi()
        // 2.26.0 (대표님 지시) "하이 길눈"하고 끊으시면 곧바로 — 폰의 모든 소리를 멈추고 다음 말씀을 기다림
        // 2.30.0 말소리를 켜 두셨으면 딩동 대신 또렷한 「네」(myeongryeongYeolgi 에서)
        MalDeutgi.shared.moduSoriMeomchum(true)
        if !MalHagi.neMal { Girok.shared.namgi("dingdong", ["bappeum": SoriEngine.shared.bappeum]) }
        myeongryeongYeolgi(sori: true)
    }

    // MARK: 2.12.4 멈춤 풀기 — 어디서 막히든 하이 길눈이 영영 먹통이 되지 않게

    private func gamsi() {
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 전화 중에는 지킴이도 마이크를 다시 열지 않음
        guard Seoljeong.shared.haiGilnun, GinGeup.shared.sangtae == .eopseum, !JeonhwaGamsi.shared.jeonhwaJung else { bureumEopseumTtae = nil; return }
        let now = Date()
        if sangtae != .swim {
            bureumEopseumTtae = nil
            guard now.timeIntervalSince(sangtaeTtae) > 25 else { return }
            Girok.shared.namgi("malhagi_pulgi", ["sangtae": sangtae == .deutneun ? "deutneun" : "araboneun",
                                                 "bappeum": SoriEngine.shared.bappeum])
            MalDeutgi.shared.swigi()
            SoriEngine.shared.myeongryeongDeutneunJung = false
            jadongYeolim = 0
            sangtae = .swim
            bureumDolgo = false
            bureumDasiGangje()
            return
        }
        if bureumDolgo || bureumYeyak { bureumEopseumTtae = nil; return }
        if UIApplication.shared.applicationState == .background && bureumSilpae >= 3 { return }
        guard let t0 = bureumEopseumTtae else { bureumEopseumTtae = now; return }
        guard now.timeIntervalSince(t0) > 30 else { return }
        Girok.shared.namgi("bureum_gangje", ["bappeum": SoriEngine.shared.bappeum])
        bureumEopseumTtae = nil
        bureumDasiGangje()
    }

    /// 길눈이 말을 마치기를 기다리지 않고 곧바로 부름 기다리기를 엶
    private func bureumDasiGangje() {
        bureumYeyak = false
        bureumSoriDollim()
        guard Seoljeong.shared.haiGilnun, sangtae == .swim, !bureumDolgo, !pyeonjipJung, MalDeutgi.heorakItda else { return }   // 2.60.0 편집 중 쉼, 2.52.1 하이 길눈이 꺼져 있으면(자봉 앱 포함) 열지 않음
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 전화 중·영상통화 중이면 열지 않음
        guard !JeonhwaGamsi.shared.jeonhwaJung, GinGeup.shared.sangtae == .eopseum else { return }
        SoriEngine.shared.deutgiKyeojim = true
        let ok = MalDeutgi.shared.bureum(deureum: { [weak self] in
            self?.bureumDeureum()
        }, kkeunkim: { [weak self] in
            self?.bureumDolgo = false
            self?.bureumDasi(0.3)
        })
        bureumDolgo = ok
        Girok.shared.namgi("bureum_yeolgi", ["ok": ok, "gangje": true])
        // 2.504.0 (261209 점검) 억지로 다시 열기도 못 연 횟수에 셈 — 세지 않아 뒤에서 30초마다 마이크를 두드리며 1분·2분·5분 쉬기를
        //   건너뛰던 일(12-09 아이폰 한 분 13시~16시 마이크 실패 213번)
        if ok { bureumSilpae = 0 } else { bureumSilpae += 1 }
    }

    private func moduMeomchum() {
        SoriEngine.shared.daehwaGeuman()   // 2.30.0
        bureumSoriDollim()
        MalDeutgi.shared.meomchugi()
        bureumDolgo = false
        SoriEngine.shared.myeongryeongDeutneunJung = false
        SoriEngine.shared.deutgiKyeojim = false
        if sangtae == .deutneun { sangtae = .swim }
    }

    // MARK: 시리

    /// 시리로 받은 말 — 길눈의 대답을 시리가 읽어 줌
    func siriCheori(_ t: String) async -> String {
        await withCheckedContinuation { (c: CheckedContinuation<String, Never>) in
            DispatchQueue.main.async {
                self.sijak()
                var kkeut = false
                self.deureunMal = t
                self.cheori([t]) { d, _ in
                    guard !kkeut else { return }
                    kkeut = true
                    if !d.isEmpty { self.dapMal = d }
                    c.resume(returning: d.isEmpty ? "알겠습니다." : d)
                }
            }
        }
    }

    // MARK: 워치에서 온 말 (2.6.0)

    /// 손목(워치)에 말씀하신 글 — 폰 길눈이 알아듣고 폰에서 대답을 말하며, 대답 글을 워치에 돌려줌
    func bakkatCheori(_ t: String, _ kkeut: @escaping (String) -> Void) {
        DispatchQueue.main.async {
            self.sijak()
            let s = t.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !s.isEmpty else { kkeut("말씀이 들리지 않았습니다."); return }
            if self.sangtae == .deutneun { self.myeongryeongChwiso() }
            MalDeutgi.shared.swigi()
            self.bureumDolgo = false
            self.deureunMal = s
            self.jadongYeolim = 1   // 워치에서 온 말에는 폰 마이크를 저절로 열지 않음
            self.watchMal = true   // 2.49.0 이어 듣기도 하지 않음
            self.sangtae = .araboneun
            var han = false
            self.cheori([s]) { d, m in
                guard !han else { return }
                han = true
                self.dapHagi(d, m)
                kkeut(d.isEmpty ? "알겠습니다." : d)
            }
        }
    }

    // MARK: 알아듣고 하기

    /// 알아들은 말들로 할 일을 하고, 대답(dap)을 꼭 한 번 부름 — (할 말, 묻는 말인가)
    /// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 카메라 눈은 그 일 하나에만 — 카메라 눈이 켜져 있을 때 다른 일을 시키시면(알아들은 말일 때만) 카메라 눈을 끄고
    ///   대답 앞에 「지폐와 색깔 알아보기를 껐습니다」 한 마디만 붙임. 카메라 눈을 여는 말·다시 말해·말 빠르게 같은 말은 그대로 둠.
    ///   못 알아들은 말이나 말벗과 나눈 이야기로는 끄지 않음(10-27 서울역 길 안내를 하는 동안에도 색깔을 계속 말하던 일)
    private var motAlHam = false
    func cheori(_ alts0: [String], _ dap: @escaping (String, Bool) -> Void) {
        motAlHam = false
        let t0 = alts0.first.map { MalSajeon.ttuk($0) } ?? ""
        guard KameraNunIl.kyeojinIreum() != nil, !t0.isEmpty, !KameraNunIl.jagiMal(t0) else { cheoriSok(alts0, dap); return }
        var hanBeon = false
        cheoriSok(alts0) { [weak self] m, b in
            if !hanBeon {
                hanBeon = true
                if self?.motAlHam != true, !KameraNunIl.geudaeroDum, let k = KameraNunIl.kkeugi() {
                    dap(m.isEmpty ? k : k + " " + m, b)
                    return
                }
            }
            dap(m, b)
        }
    }

    private func cheoriSok(_ alts0: [String], _ dap: @escaping (String, Bool) -> Void) {
        AnnaeEngine.shared.dochakNoki()   // 열두째 과제 — 도착해 끝난 가실 곳은 새 말씀 앞에 놓음
        var alts = alts0.map { MalHagi.ledLvd(MalHagi.beonhoSutja($0.trimmingCharacters(in: .whitespacesAndNewlines))) }.filter { !$0.isEmpty }
        // 2.502.0 (261206, 이사장님 승인 「그래」) 「불광역에서 이호철 북콘서트장까지」를 세 번 알아듣지 못하던 일 —
        //   「○○에서 △△까지」는 △△로 가자는 말로 받음(얼마나 걸려는 그대로 두고, 출발은 지금 계신 곳)
        if mureum == .eopseum || mureum == .mokjeok, let a0 = alts.first,
           !a0.contains("걸려"), !a0.contains("얼마"), !a0.contains("몇 분"), !a0.contains("몇분"),
           let r = a0.range(of: "^(.+?)에서\\s*(.+?)까지(\\s*(가자|가 줘|가줘|가는 길.*|안내.*|알려.*|어떻게.*))?$", options: .regularExpression), r.lowerBound == a0.startIndex {
            let dwi = a0.components(separatedBy: "에서").dropFirst().joined(separator: "에서")
            if let k = dwi.range(of: "까지") {
                let mokMal = String(dwi[..<k.lowerBound]).trimmingCharacters(in: .whitespaces)
                if mokMal.count >= 2 {
                    Girok.shared.namgi("eseo_kkaji", ["mal": String(a0.prefix(40)), "mok": mokMal])
                    alts = [mokMal + " 가자"]
                }
            }
        }
        guard let t = alts.first else { dap("말씀이 들리지 않았습니다.", false); return }
        // 2.516.11 (이사장님 12-28 0시 7분 「기능을 사용하고 있는데 다른 기능이 튀어 드는거」) 통역 중에는 말로 하기가 들은 말 가운데 통역을 마치는 말만 받고
        //   다른 말(곳 찾기·말벗 등)은 버림 — 12-28 0시 2분~3분 「뭐래」가 곳 찾기로, 다른 말이 말벗으로 들어간 일
        if Tongyeok.shared.dolda {
            if alts.contains(where: { Tongyeok.kkeutMal(MalSajeon.ttuk($0)) }) { hwaginBiugi(); Tongyeok.shared.kkeut("말씀"); dap("통역을 마칩니다.", false); return }
            // 2.516.17 (할일장 대클 29번, 이사장님 12-28 22시 41분 「그래」) 버리지 않고 통역으로 넘겨 상대의 말로 옮김(곳 찾기·말벗으로는 여전히 보내지 않음)
            Girok.shared.namgi("malhagi_tongyeok_mageum", ["mal": String(t.prefix(30)), "omgim": true])
            hwaginBiugi(); dap("", false); Tongyeok.shared.malroOmgigi(t); return
        }
        // 2.516.18 (261230, 이사장님 12-30 20시 36분 「1」, 안드로이드와 같음) 119를 부르시는 말은 다른 물음(버스 번호·일정·탈것)에 걸려 있어도 가장 먼저 받음
        let zb = MalSajeon.ttuk(t)
        if let b = bisangTtae, !zb.isEmpty {
            bisangTtae = nil   // 다른 일을 말씀하시면 거둠 — 나중의 「네」나 「택시 불러 줘」가 119로 가지 않게
            if kolDaegi?.bigo == "bisang", Date().timeIntervalSince(b) < 120, let k = kolDaegi {
                if let d = MalHagi.bisangDap(zb) {
                    hwaginBiugi()
                    if d { kolGeolgiK(k, dap) } else { dap("알겠습니다. 걸지 않겠습니다.", false) }
                    return
                }
            }
            if kolDaegi?.bigo == "bisang" { kolDaegi = nil; if mureum == .kolHwagin { mureum = .eopseum } }
        }
        if MalHagi.geupMal(zb) { bisangMutgi(t, dap); return }
        if let md = malsoriDaegi {
            malsoriDaegi = nil
            if Date().timeIntervalSince(md.ttae) < 60, let h = MalHagi.hwaginDap1(t) ?? (MalSajeon.ttuk(t).hasPrefix("켜") ? .ye : nil) {
                Girok.shared.namgi("malsori_dap", ["ye": h == .ye])
                if h == .ye { Seoljeong.shared.malKyeojim = true; dap("길눈 말소리를 켰습니다. " + md.mal, false) }
                else { dap("말소리를 꺼 둔 채로 안내합니다. 켜시려면 길눈 말소리 켜 줘라고 하십시오.", false) }
                return
            }
        }
        Girok.shared.namgi("malhagi", ["mal": String(t.prefix(60))])
        // 2.505.0 (261218, 이사장님 12-18) 나만의 길 — 시작·표시·도착·이름·따라 걷기
        if let (m, ieo) = NaeGeurigi.shared.malDap(alts0.first ?? t) { hwaginBiugi(); dap(m, ieo); return }
        let z = MalSajeon.ttuk(t)
        // 2.504.0 (261213-I110, 이사장님 12-13 15시 4분 「1」) 비행기 빈자리를 찾는 동안(진행 음향이 나는 동안)에는 「그만」만 알아들음
        if HanggongJosa.shared.dolgo {
            if z.contains("그만") || MalHagi.geumanMan(z) || MalHagi.kkeutMal(z) {
                HanggongJosa.shared.geuman()
                dap("빈자리 찾기를 그만두겠습니다.", false)
            } else {
                Girok.shared.namgi("josa_jung_geonneom", ["mal": String(t.prefix(30))])
                dap("", false)
            }
            return
        }
        // 2.504.0 (261213-I110, 이사장님 15시 18분 「1」) 찾은 결과에서 고르기 — 번호만·내용만·둘 다, 「예매해 줘」만 하시면 찾은 결과를 지키고 여쭘
        // 2.504.0 (261213-I113) 무엇으로 가실지 여쭌 대답
        if let tm = talMureum {
            talMureum = nil
            if Date().timeIntervalSince(tm.ttae) < 120 {
                if z.contains("그만") || z.contains("취소") || MalHagi.geumanMan(z) || MalHagi.kkeutMal(z) { dap("표 예매를 그만두겠습니다.", false); return }
                let dap2: String? = (z.contains("비행기") || z.contains("항공")) ? "비행기표" : (z.contains("시외") ? "시외버스표" : (z.contains("고속") || z.contains("버스") ? "고속버스표" : (z.contains("배") || z.contains("여객선") ? "여객선" : nil)))
                if let d = dap2 { let t2 = tm.mal + " " + d; pyoMureumHagi(t2, MalSajeon.ttuk(t2), dap); return }
                talMureum = (tm.mal, Date())
                dap("비행기, 고속버스, 시외버스, 여객선 가운데 하나로 말씀해 주십시오.", true)
                return
            }
        }
        if pyoJul == nil, chajeunGoreugi(z, dap) { return }
        // 2.504.0 (이사장님 12-12 17시 5분 「길눈 표예매 과정 스토리」) 표 예매 묻고 답하기의 대답 — 언제·어디로·고르기·어디서·고르기
        if var pj = pyoJul {
            if Date().timeIntervalSince(pj.ttae) > 180 { pyoJul = nil }
            else if (["그만", "취소", "됐어", "안해", "필요없"].contains(where: { z.hasPrefix($0) || z.hasSuffix($0) }) && z.count <= 10) || MalHagi.geumanMan(z) || MalHagi.kkeutMal(z) {
                pyoJul = nil
                dap("표 예매를 그만두겠습니다.", false)
                return
            } else if ["비행기", "항공", "고속버스", "시외버스", "여객선", "배편", "기차", "열차"].contains(where: { z.contains($0) }), ["아니", "말고", "안타", "싫"].contains(where: { z.contains($0) }), !z.contains("예매") {
                // 2.504.0 (261217-I121, 이사장님 시험 12-17 12시 51분 「비행기 아니」를 도시 이름으로 찾던 일) 탈것을 물리는 말 — 그만두고 무엇으로 가실지 여쭘
                pyoJul = nil
                Girok.shared.namgi("pyo_tal_aniya", ["mal": String(z.prefix(20))])
                dap("\(pj.tal) 예매를 그만두었습니다. 다른 것으로 가시려면 고속버스 예매하자, 여객선 예매하자처럼 말씀해 주십시오.", false)
                return
            } else if z.contains("예매"), ["비행기", "항공", "고속버스", "시외버스", "여객선", "배편", "기차", "열차"].contains(where: { z.contains($0) }) {
                // 2.504.0 (261217-I121, 이사장님 시험 12-17 12시 52분 「고속버스 예매하자」를 공항 이름으로 거듭 찾던 일) 묻는 중에 다른 탈것 예매를 말씀하시면 그 예매로 새로 시작
                pyoJul = nil
                Girok.shared.namgi("pyo_tal_bakkum", ["mal": String(z.prefix(20))])
                pyoMureumHagi(t, z, dap)
                return
            } else if z.count <= 10 && MalHagi.bureumMalMan(z) {
                // 2.504.0 (261213-I109, 이사장님 승인) 묻는 중에 들린 「시리야」·「길눈아」 같은 부르는 말은 대답(터미널 이름)으로 받지 않고 다시 여쭘 — 12-13 「Siri야」를 터미널로 찾던 일
                Girok.shared.namgi("pyo_bureum_geonneom", ["dan": pj.dan])
                pyoMutgi(pj.dan, pj.mureum, dap)
                return
            } else if z.count <= 12 && (z.hasPrefix("다시") || z.contains("다시말") || z.contains("다시읽") || z.contains("뭐라고") || MalHagi.motDeureumMal(z)) {
                Girok.shared.namgi("pyo_dasi", ["dan": pj.dan])
                pyoMutgi(pj.dan, pj.mureum, dap)
                return
            } else {
                switch pj.dan {
                case 1:
                    if let n = MalHagi.pyoNalPuri(t) {
                        pj.nal = n.mal; pj.nalMal = n.ilk; pyoJul = pj
                        if !pj.chul.isEmpty { pyoMachim("", dap) }   // 2.509.0 구간을 먼저 정해 두었으면 곧바로 찾기
                        else if pj.dochak.isEmpty { pyoMutgi(2, "\(n.ilk)에 떠나십니다. 어디로 가시나요? 제주, 부산처럼 말씀해 주십시오.", dap) }
                        else { pyoHuboChatgi(pj.dochak, false, "\(n.ilk)에 떠나십니다. ", dap) }
                    } else {
                        pyoMutgi(1, "날짜를 알아듣지 못했습니다. 27년 4월 13일 오후 3시처럼 년, 월, 일로 말씀해 주십시오. 지난 날짜는 예매할 수 없습니다.", dap)
                    }
                    return
                case 2, 4:
                    // 2.504.0 (261213-I119, 이사장님 23시 50분 「조금 전에 정했잖아」를 도시 이름으로 찾던 일) 앞서 정한 곳을 가리키는 말 — 길찾기에서 찾은 곳을 쓰고, 없으면 까닭을 말씀드림
                    if ["정했", "했잖", "말했", "아까", "방금", "조금전", "알잖", "찾았잖"].contains(where: { z.contains($0) }) {
                        Girok.shared.namgi("pyo_apmal", ["dan": pj.dan])
                        if pj.dan == 2, let gm = gilMokjeok() {
                            pyoJul?.dochak = gm.dosi
                            pyoHuboChatgi(gm.dosi, false, "네, 길찾기에서 찾으신 \(gm.ireum) 쪽, \(MalHagi.malEuro(gm.dosi)) 찾겠습니다. ", dap)
                        } else if pj.dan == 4, let jd = jigeumDosi() {
                            pyoHuboChatgi(jd, true, "네, 지금 계신 \(jd)에서 떠나시는 것으로 찾겠습니다. ", dap)
                        } else {
                            pyoMutgi(pj.dan, "죄송합니다. 길눈이 앞서 정하신 곳을 찾지 못했습니다. " + (pj.dan == 2 ? "가실 도시 이름을 한 번만 더 말씀해 주십시오. 부산, 제주처럼요." : "떠나실 도시 이름을 한 번만 더 말씀해 주십시오. 서울, 수원처럼요."), dap)
                        }
                        return
                    }
                    var mal = t.replacingOccurrences(of: "(에서|으로|로|에)?\\s*(출발|떠나|가)?\\s*(요|해요|해|할게요|할게|합니다|입니다|이요|예요|야)?\\s*$", with: "", options: .regularExpression)
                    mal = mal.replacingOccurrences(of: "\\s", with: "", options: .regularExpression)
                    if mal.count < 2 { mal = t.replacingOccurrences(of: "\\s", with: "", options: .regularExpression) }   // 「동해」처럼 끝이 「해」인 곳
                    if mal.count >= 2 && mal.count <= 14 {
                        pyoHuboChatgi(mal, pj.dan == 4, "", dap)
                    } else {
                        pyoMutgi(pj.dan, pj.dan == 2 ? "어디로 가시는지 도시 이름으로 말씀해 주십시오. 제주, 부산처럼요." : "어디서 출발하시는지 도시 이름으로 말씀해 주십시오. 서울, 수원처럼요.", dap)
                    }
                    return
                case 3, 5:
                    if let i = MalHagi.pyoGorim(t, pj.hubo) { pyoGoreun(i, pj.dan == 5, "", dap) }
                    else if case let dd = t.replacingOccurrences(of: "(에서|으로|로|에)?\\s*(출발|떠나|가)?\\s*(요|해요|해|할게요|할게|합니다|입니다|이요|예요|야)?\\s*$", with: "", options: .regularExpression).replacingOccurrences(of: "\\s", with: "", options: .regularExpression),
                            dd.count >= 2, dd.count <= 8, dd.range(of: "^[가-힣]+$", options: .regularExpression) != nil, !["몇번", "다시", "그거", "이거"].contains(where: { dd.contains($0) }) {
                        // 2.504.0 (261213-I118) 고르기 대신 다른 도시 이름 — 그 도시의 공항·터미널로 다시 찾음
                        pyoHuboChatgi(dd, pj.dan == 5, "", dap)
                    }
                    else { pyoMutgi(pj.dan, "고르신 곳을 알아듣지 못했습니다. " + pj.mureum, dap) }
                    return
                case 7:   // 2.509.0 (261220) 오전·오후
                    let w = ["오후", "저녁", "낮", "밤"].contains(where: { z.contains($0) }) || z.hasPrefix("2번") || z.hasPrefix("이번") ? "오후" : (["오전", "아침", "새벽"].contains(where: { z.contains($0) }) || z.hasPrefix("1번") || z.hasPrefix("일번") ? "오전" : "")
                    if w.isEmpty { pyoMutgi(7, "알아듣지 못했습니다. " + pj.mureum, dap) } else { ojeonOhuNeoki(w, dap) }
                    return
                case 6:   // 2.509.0 그 구간에 있는 다른 교통수단 가운데
                    let nm = [("비행기", "hanggong"), ("항공", "hanggong"), ("고속", "gosok"), ("시외", "siwoe"), ("배", "bae"), ("여객선", "bae")]
                    var j = nm.first { z.contains($0.0) && pj.ttan.contains($0.1) }?.1
                    if j == nil, pj.ttan.count == 1, ["네", "예", "응", "어", "그래", "좋아", "해줘"].contains(where: { z.hasPrefix($0) }), !z.hasPrefix("아니") { j = pj.ttan[0] }
                    if j == nil, let i = MalHagi.pyoGorim(t, pj.ttan.map { (ireum: MalHagi.PYO_IREUM[$0] ?? "", chatgi: $0) }) { j = pj.ttan[i] }
                    if let j = j {
                        pj.jong = j; pj.tal = ["hanggong": "비행기표", "gosok": "고속버스표", "siwoe": "시외버스표", "bae": "배편"][j] ?? pj.tal; pj.ttan = []
                        pyoJul = pj
                        pyoHuboChatgi(pj.dochak, false, "", dap)
                    } else if z.hasPrefix("아니") || z.contains("안가") { pyoJul = nil; dap("표 예매를 그만두겠습니다.", false) }
                    else { pyoMutgi(6, "알아듣지 못했습니다. " + pj.mureum, dap) }
                    return
                default: pyoJul = nil
                }
            }
        }
        // 2.504.0 (이사장님 12-12 17시 5분) 「코레일 회원번호 알려 줘」·「코레일 회원번호 1234 적어 줘」 — 적어 둔 회원번호를 말과 글로
        // 2.515.0 빌드 5 (261222-I141, 이사장님 승인) 「복지카드 보여 줘」 크게 띄우기, 「주민등록번호 알려 줘」·「카드 번호 알려 줘」 확인 뒤 읽기
        if MalHagi.seoryuChuri(t, z, dap) { return }
        if let hm = MalHagi.hoewonMal(t, z) {
            Girok.shared.namgi("hoewon_mal", [:])
            dap(hm, false)
            return
        }
        // 2.502.0 (261206, 이사장님 승인 「그래」) 「변경된 사항 알려줘」 — 12-06 9시 12분 새 판을 받으시고 물으셨는데 알아듣지 못한 일. 이번 판에서 달라진 점을 읽음
        if ["변경된사항", "변경사항", "바뀐거", "바뀐것", "바뀐점", "달라진", "새기능", "새로운기능", "업데이트내용", "업그레이드내용", "새판"].contains(where: { z.contains($0) }),
           z.count <= 16, let g = Pan.girok.first {
            hwaginBiugi()
            Girok.shared.namgi("bakkwin_mal", ["pan": g.pan])
            let nae = g.naeyong.filter { !$0.hasPrefix("도움말") }.prefix(6).enumerated()
                .map { "\($0.offset + 1). " + ($0.element.components(separatedBy: " — ").first ?? $0.element).replacingOccurrences(of: "★", with: "")
                    .replacingOccurrences(of: "\\([^)]*\\)", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces) }
            dap("길눈 \(g.pan)에서 달라진 점입니다. " + nae.joined(separator: ". ") + ".", false)
            return
        }
        // 2.141.0 (261126, 이사장님 승인 「이번 판에 꼭 넣어서」) 「길눈아, 건의할게」·「소감 말할게」 — 말로 건의 받아 적기
        if GeonuiEngine.sijakMal(z) {
            let (m, ieo) = GeonuiEngine.shared.sijak(z)
            dap(m, ieo)
            return
        }
        if let jm = GeonuiEngine.jeonhalMal(t) {   // 2.516.17 「대클에게 고맙다고 전해」
            let (m, ieo) = GeonuiEngine.shared.jeonhagi(jm)
            dap(m, ieo)
            return
        }
        let y = YeojeongEngine.shared.jigeum
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 묻던 말을 잊는 때를 안드로이드와 맞춤 — 점지도로 걸을까요·호칭은 1분, 그 밖(목적지·콜 확인 등)은 2분
        let sumyeong: TimeInterval = (mureum == .jeom || mureum == .hoching) ? 60 : 120
        if Date().timeIntervalSince(mureumTtae) > sumyeong { mureum = .eopseum; kolDaegi = nil }

        // 0-SG. 2.502.0 (261205, 이사장님 발안·승인 「1」) 사용법 동영상을 트는 동안 「그만」·「다음 편」·「다시」
        if Gangjwa.shared.teulneunJung && z.count <= 10 {
            var m: String? = nil
            if ["그만", "닫아", "닫기", "꺼", "멈춰", "끝", "나가"].contains(where: { z.hasPrefix($0) }) { m = "geuman" }
            else if z.hasPrefix("다음") { m = "daeum" }
            else if z.hasPrefix("다시") || z.hasPrefix("처음부터") { m = "dasi" }
            if let m = m {
                hwaginBiugi()
                Girok.shared.namgi("sayong_mal_son", ["m": m])
                Gangjwa.shared.malMyeong = m
                dap("", false)
                return
            }
        }
        // 0. 2.12.6 하던 일 멈추기 — 안내·따라 걷기·묻던 말을 모두 멈춤(음악·방송은 그대로)
        if sajeon.itda(alts, "hadeon_meomchum") && z.count <= 10 {
            dap("", false)
            AnnaeEngine.shared.haneunIlMeomchum()
            return
        }
        // 0-G. 2.516.18 둘째 과제 「그만」 — 무엇을 여쭙는 중이면 그 물음만 거둠. 「아니요」로 받아 안내를 시작하거나 번호로 듣지 않게 가장 앞에서
        if MalHagi.geumanMan(z) || MalHagi.kkeutMal(z), GinGeup.shared.sangtae == .eopseum {
            TomakDeutgi.shared.meomchugi()   // 2.516.18 여섯째 과제 — 「그만」이면 자원봉사자 목소리도 그침
            let mg = MalgilEngine.shared
            let jean = GilGyehoek.shared.jeanJung != nil && GilGyehoek.shared.jigeum == nil
            let jariMul = mg.jariMutneun && mg.geotneun
            let mutdeon = (mureum != .eopseum && mureum != .jeom) || jariMul || YeojeongMiri.shared.hwalseong
            if jean { GilGyehoek.shared.geuman("geuman") }
            YeojeongMiri.shared.geuman()
            // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 점지도는 여쭙는 것이 아니라 알리는 것. 「그만」이면 말만 멈추고 곧 시작, 「안내 끝」이면 거둠(아래 여정 끝내기가 마침)
            if mureum == .jeom { mureum = .eopseum }
            if JeomEngine.shared.muleum != nil, MalHagi.kkeutMal(z) { JeomEngine.shared.muleumJiugi() }
            if mutdeon {
                Girok.shared.namgi("geuman_mureum", ["mal": String(z.prefix(12))])
                hwaginBiugi()
                if jariMul { mg.geuman(malHagi: false) }
                // 어떻게 가실지 여쭙기만 하고 아직 떠나지 않은 가실 곳도 거둠
                if y?.danggye == .eotteoke, JeomEngine.shared.muleum == nil, !JeomEngine.shared.bulleoneun { YeojeongEngine.shared.kkeut() }
                chajeunJiugi(); talgeotDaegi = nil   // 열한째 과제 — 여쭙던 곳도 거둠
                if MalHagi.geumanMan(z) || !MalHagi.gilAnnaeJung {
                    SoriEngine.shared.modu_geodugi()
                    dap(("알겠습니다. 그만두었습니다. " + gyesokMal()).trimmingCharacters(in: .whitespaces), false)
                    return
                }
            }
        }
        // 0-T. 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 「틀렸어」 — 무엇을 하고 있든 「알겠습니다」라고 하고 바로 앞 단계로 되돌림
        if z.contains("틀렸") && z.count <= 14 {
            hwaginBiugi()
            dap("", false)
            AnnaeEngine.shared.doedolligi()
            return
        }
        // 0-MG. 2.501.0 (261205, 이사장님 건의·승인 「1」) 말로 그린 길 — 「지금 어디 계십니까」의 대답, 걷는 중 「다음」·「이전 단계」·「지금 ○○이야」
        if (MalgilEngine.shared.jariMutneun || MalgilEngine.shared.geotneun) && MalgilEngine.shared.malBatgi(t) {
            dap("", false)
            return
        }
        // 0-YG. 2.504.0 (261217-I122, 이사장님 승인 2026-12-17) 점지도를 따라 걷는 중 「여기야」·「여기 계단이야」 — 만져서 아는 표시로 자리를 맞춤
        // 2.516.18 여섯째 과제 경고 말 짧게(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 「말 짧게 해」·「경고 자세히 해 줘」
        if let g = JeomMalGilyi.mal(z, geotneun: JeomEngine.shared.georeoJung) {
            hwaginBiugi()
            // 2.516.18 점지도나 경고라고 콕 집지 않으셨으면 말 길이 모두
            if !z.contains("점지도") && !z.contains("경고") {
                MalHagi.malGiliJeong(g + 1)
                Girok.shared.namgi("mal_gili", ["v": g + 1])
                dap(MalHagi.malGiliMal(g + 1), false)
                return
            }
            JeomMalGilyi.gap = g
            Girok.shared.namgi("jeom_mal_gilyi", ["gap": g])
            dap(JeomMalGilyi.MAL[g], false)
            return
        }
        if let d = JeomEngine.shared.yeogiBatda(z) {
            hwaginBiugi()
            dap(d.0, d.1)
            return
        }
        // 0-JD. 2.501.0 (261205, 이사장님 승인 「순서대로하자」) 「여기를 쓰레기장으로 담아 줘」 — 지도에 없는 나만의 곳을 말로 즐겨찾기에 담음
        if let r = z.range(of: "^(지금여기|지금자리|여기|이곳|이자리)(를|을|는)?(.{1,12}?)(으로|로|이라고|라고)(즐겨찾기에)?(담아|저장|기억)", options: .regularExpression) {
            let nm0 = String(z[r]).replacingOccurrences(of: "^(지금여기|지금자리|여기|이곳|이자리)(를|을|는)?", with: "", options: .regularExpression)
                .replacingOccurrences(of: "(으로|로|이라고|라고)(즐겨찾기에)?(담아|저장|기억)$", with: "", options: .regularExpression)
            let nm = nm0.trimmingCharacters(in: .whitespaces)
            if !nm.isEmpty && nm != "길" {
                hwaginBiugi()
                Girok.shared.namgi("jeulgyeo_mal", ["ireum": String(nm.prefix(12))])
                guard let w = WichiEngine.shared.jigeum else { dap("아직 지금 자리를 잡는 중입니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
                if w.ochae > 30 { dap("지금은 위성이 흐려 자리가 \(Int(w.ochae))미터쯤 어긋날 수 있습니다. 밖으로 나가 다시 말씀해 주십시오.", false); return }
                Task {
                    let juso = await Chatgi.juso(w.lat, w.lon) ?? ""
                    // 2.516.9 (할일장 대클 6번) 둘레에 이름이 한두 글자만 다른 정식 장소가 있으면 정식 이름으로(받아쓰기 잘못 바로잡기)
                    let bareun = await Chatgi.bareunIreum(nm0.trimmingCharacters(in: .whitespaces), w.lat, w.lon)
                    await MainActor.run {
                        let nm2 = bareun?.ireum ?? nm
                        let deureun = bareun == nil ? "" : " 들은 말은 \(nm0)이었는데, 바로 곁의 \(nm2)\(MalHagi.ro(nm2)) 바로잡았습니다."
                        if bareun != nil { Girok.shared.namgi("jeulgyeo_mal_barojapgi", ["jeon": String(nm0.prefix(12)), "hu": String(nm2.prefix(12))]) }
                        if Jeulgyeo.shared.damgi(Jangso(ireum: nm2, juso: juso, lat: w.lat, lon: w.lon)) {
                            dap("지금 자리를 \(nm2)\(MalHagi.eul(nm2)) 즐겨찾기에 담았습니다.\(deureun) 다음부터 \(nm2)\(MalHagi.euro(nm2)) 가자라고 말씀하시면 됩니다.", false)
                        } else {
                            dap("같은 이름이나 같은 자리가 이미 즐겨찾기에 담겨 있습니다.", false)
                        }
                    }
                }
                return
            }
        }
        // 0-AN. 2.501.0 (261205, 이사장님 승인 「순서대로하자」) 「안내해 주세요」·「다시 안내해 주세요」 — 가실 곳 없이 안내만 청하신 말
        //   (12-05 처음 쓰신 안드로이드 한 분이 네 번 말씀하셨는데 길눈이 알아듣지 못한 일) 안내 중이면 마지막 안내를 다시, 아니면 가실 곳을 여쭘
        if z.range(of: "^(네|예|응|어|내)?(다시|좀|길)?안내(를|좀)*(해|하)?(주세요|주십시오|주실래요|줘|줄래|부탁[가-힣]*|세요|해주세요|시작해?|해)?요?$", options: .regularExpression) != nil {
            hwaginBiugi()
            Girok.shared.namgi("annae_man", ["mal": String(z.prefix(20))])
            if DoeEngine.shared.sangtae == .annae || YeojeongEngine.shared.jigeum != nil {
                dap(ijeonMal.isEmpty ? "지금 들려 드릴 안내가 없습니다. 가실 곳을 말씀해 주십시오." : ijeonMal, false)
            } else {
                mok = nil
                talgeotDaegi = nil
                mureum = .mokjeok
                mureumTtae = Date()
                dap("네, \(ho), 어디로 안내해 드릴까요? 가실 곳을 말씀해 주십시오. 보기를 들면 약수역으로 가자처럼 말씀하시면 됩니다.", true)
            }
            return
        }
        // 0-BS. 2.502.0 (261206, 이사장님 승인 「그래」) 버스 타기 — 정류장에서 여쭌 「몇 번 버스를 타십니까?」의 대답, 언제든 「7212번 탈 거야」·「7212번 기다려」,
        //   「오는 버스 다」(모두 읽기), 「버스 안내 그만」
        // 열여섯째 과제 — 「143번 버스 탔어」가 버스 번호를 버리고 정류장 안내를 켜지 않던 것(12-31 14시 6분)
        if z.contains("번") && z.contains("탔") && !z.contains("출구") && !z.contains("호선") && !z.contains("지하철"), let n = BeoseuTagi.beonhoChatgi(z) {
            mureum = .eopseum
            hwaginBiugi()
            dap("", false)
            BeoseuTagi.shared.tatda(n)
            return
        }
        // 2.516.19 버스 안에서 「몇 정거장 남았어」·「지금 어디쯤이야」 — 지금 자리에서 찾은 점으로
        if ["몇정거장", "몇정류장", "어디쯤", "얼마나남", "다음정류장", "이번정류장"].contains(where: { z.contains($0) }), let m = BeoseuTagi.shared.jigeumMal() { dap(m, false); return }
        // 2.516.19 (할일장 대클 114번) 버스로 가시는 중의 「몇 번 버스 타」·「어디서 내려」
        if YeojeongEngine.shared.jigeum?.beoseu != nil, let nr = BeoseuTagi.shared.naerilNm, ["어디서내려", "어디서내리", "어디에서내려", "내릴정류장"].contains(where: { z.contains($0) }) { dap("\(nr) 정류장에서 내리십니다.", false); return }
        if YeojeongEngine.shared.jigeum?.beoseu != nil, BeoseuTagi.shared.sangtae != .tago, z.contains("몇정거장") || z.contains("몇정류장"), let m = BeoseuTagi.shared.gilMal { dap("아직 버스에 타지 않으셨습니다. " + m, false); return }
        if YeojeongEngine.shared.jigeum?.beoseu != nil, let m = BeoseuTagi.shared.gilMal, ["몇번버스", "무슨버스", "버스몇번", "어디서내려", "어디서내리", "어디에서내려", "내릴정류장", "어디서타"].contains(where: { z.contains($0) }) {
            dap(m, false)
            return
        }
        if mureum == .beoseuBeonho || BeoseuTagi.shared.sangtae != .eopseum || z.contains("번탈") || z.contains("번기다") || z.contains("번지켜") || z.contains("번버스탈") {
            let bt = BeoseuTagi.shared
            if z.contains("오는버스") && (z.contains("다") || z.contains("모두") || z.contains("전부")) {
                mureum = .eopseum
                hwaginBiugi()
                dap("", false)
                bt.moduIlgi()
                return
            }
            if bt.sangtae != .eopseum && (z.hasPrefix("버스안내그만") || z.hasPrefix("버스안내끝") || z.hasPrefix("버스그만")) {
                mureum = .eopseum
                hwaginBiugi()
                bt.kkeut(mal: false)
                dap("버스 안내를 멈췄습니다.", false)
                return
            }
            if let n = BeoseuTagi.beonhoChatgi(z), mureum == .beoseuBeonho ||
                (z.contains("번") && !z.contains("출구") && ["탈", "기다", "지켜", "버스"].contains(where: { z.contains($0) })) {
                mureum = .eopseum
                hwaginBiugi()
                dap("", false)
                bt.beonhoJeong(n)
                return
            }
            if mureum == .beoseuBeonho && z.count <= 12 && !GeonuiEngine.aniyo(z) {
                mureumTtae = Date()
                dap("번호를 알아듣지 못했습니다. 칠 이 일 이 번처럼 숫자로 한 번 더 말씀해 주십시오.", true)
                return
            }
            if mureum == .beoseuBeonho { mureum = .eopseum }
        }
        // 0-SY. 2.502.0 (261205, 이사장님 발안·승인 「1」) 사용법 동영상 — 「음향신호기 사용법 알려 줘」·「동영상 보기」·「어떻게 하는 거야」
        //   기능 이름이 있으면 그 편을 찾아 「틀어 드릴까요?」, 없으면 어느 기능인지 여쭘. 길 안내 중에는 「사용법·동영상·강의」가 든 말만
        if mureum == .sayong, let p = sayongDaegi {
            if GeonuiEngine.ne(z) {
                mureum = .eopseum; sayongDaegi = nil
                hwaginBiugi()
                MalHagi.sayongTeulgi(p, dap)
                return
            }
            if GeonuiEngine.aniyo(z) {
                mureum = .eopseum; sayongDaegi = nil
                hwaginBiugi()
                dap("알겠습니다.", false)
                return
            }
        }
        if mureum == .sayongGoreum {
            let gj = Gangjwa.shared
            if z.hasPrefix("처음"), let p = gj.pyeon.first {
                mureum = .eopseum
                hwaginBiugi()
                MalHagi.sayongTeulgi(p, dap)
                return
            }
            if let p = gj.malChatgi(Gangjwa.gineungMal(z)) {
                mureum = .eopseum
                hwaginBiugi()
                MalHagi.sayongTeulgi(p, dap)
                return
            }
            if z.count <= 12 && !GeonuiEngine.aniyo(z) {
                mureumTtae = Date()
                Girok.shared.namgi("sayong_mot", ["mal": String(z.prefix(20))])
                dap("그 기능의 동영상을 찾지 못했습니다. 다른 이름으로 말씀해 주시거나, 처음부터 보시려면 처음이라고 하십시오.", true)
                return
            }
            mureum = .eopseum
        }
        if Gangjwa.mutneunMal(z, annaeJung: DoeEngine.shared.sangtae == .annae || y != nil)
            && (mureum == .eopseum || z.range(of: "(사용법|동영상|강의)", options: .regularExpression) != nil) {
            hwaginBiugi()
            Girok.shared.namgi("sayong_mal", ["mal": String(z.prefix(30))])
            let gj = Gangjwa.shared
            if gj.pyeon.isEmpty {
                Task { await gj.batgi() }
                dap("사용법 동영상 차례를 받는 중입니다. 잠시 뒤 다시 말씀해 주십시오.", false)
                return
            }
            if let p = gj.malChatgi(Gangjwa.gineungMal(z)) {
                sayongDaegi = p
                mureum = .sayong
                mureumTtae = Date()
                dap("\(p.title), 이 사용법 동영상을 틀어 드릴까요?", true)
                return
            }
            mureum = .sayongGoreum
            mureumTtae = Date()
            dap("어느 기능의 사용법이 궁금하십니까? 길 찾기, 음향신호기, 말로 적은 나만의 길처럼 말씀해 주십시오. 처음부터 보시려면 처음이라고 하십시오.", true)
            return
        }
        // 0-Y. 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 타신 역과 지금 역 — 「약수역에서 탔어」, 「여기는 삼각지역이야」, 타신 역을 여쭌 뒤의 대답.
        //   길눈이 짐작한 자리보다 이용자의 말씀을 앞에 둠
        if y != nil, let yeok = MalHagi.tanYeokMal(z) {
            hwaginBiugi()
            if let h = MalHagi.hoseonMal(z) { JihacheolEngine.shared.hoseonHint = h }
            AnnaeEngine.shared.tanYeokDap(yeok, dap)
            return
        }
        // 「여기는 ○○이야」처럼 역 없이 하시는 말은 지하철을 타고 가시거나 타신 역을 여쭌 때만 받음
        let jihaAn = mureum == .tanYeok || (y?.danggye == .taneunJung && YeojeongEngine.shared.talgeot == .jihacheol)
        // 2.516.9 (할일장 대클 7번) 「여기는 고속버스 터미널 역이야 약수역까지 가자」 — 지금 역과 가실 곳을 한 말에(26일 20시 8분 못 알아들은 일)
        if let yg = MalHagi.yeogiGaja(z, t) {
            hwaginBiugi()
            if let h = MalHagi.hoseonMal(z) { JihacheolEngine.shared.hoseonHint = h }
            Girok.shared.namgi("yeogi_gaja", ["yeok": yg.0])
            AnnaeEngine.shared.jariBarojapgi(yg.0, hoseon: MalHagi.hoseonMal(z)) { m, _ in if !m.isEmpty { SoriEngine.shared.kkokMal(m) } }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.cheoriSok([yg.1], dap) }
            return
        }
        // 2.516.9 (할일장 대클 7번) 지하철 안에서 「실시간」「왜 안내 안 해」「어디쯤이야」 — 지금 형편으로(26일 말벗으로 넘기던 일)
        if JihacheolEngine.shared.dolgo, z.count <= 20,
           ["실시간", "왜안내", "안내안해", "안내를안", "안내안하", "어디쯤", "몇정거장", "몇정거장남", "얼마나남", "언제내려", "어디서내려", "어디에서내려"].contains(where: { z.contains($0) }) {
            hwaginBiugi(); Girok.shared.namgi("jiha_hyeonhwang_mal", [:])
            let mk = YeojeongEngine.shared.jigeum?.mokjeok.ireum ?? ""
            dap((mk.isEmpty ? "" : "지금 \(mk)\(MalHagi.ro(mk)) 지하철로 가는 중입니다. ") + JihacheolEngine.shared.hyeonhwang(), false); return
        }
        if let yeok = MalHagi.yeogiMal(z, jihaAn: jihaAn) {
            hwaginBiugi()
            let hoMal = MalHagi.hoseonMal(z)
            if let h = hoMal { JihacheolEngine.shared.hoseonHint = h }
            AnnaeEngine.shared.jariBarojapgi(yeok, hoseon: hoMal, dap)
            return
        }
        // 0-M. 2.94.0 (261017-I48, 이사장님 승인 2026-10-17) 「집에 가자」·「사무실 가자」 — 말로 그린 길이 있으면 손 없이 바로 안내 시작(웹 길눈 malbuteugi.js 1.9에서 옮김)
        if let hit = MalgilEngine.shared.malroChatgi(z) {
            dap("\(hit.2) 말로 적은 나만의 길 안내를 시작합니다.", false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { MalgilEngine.shared.sijak(hit.0, ogi: hit.1) }
            return
        }
        // 0-0. 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 콜 취소 — "콜 취소", "콜 취소했어", "택시 취소"(아래 「그만」의 취소보다 먼저)
        if MalHagi.kolChwisoMal(z) {
            hwaginBiugi()
            ChaBureugi.shared.kolPulgi("malro")
            dap("알겠습니다. 콜을 취소하신 것으로 남겼습니다.", false)
            return
        }
        // 0-1a. 2.115.0 (261027-I69, 이사장님 승인 2026-10-27) 듣기 예약 — 「매일 7시에 MBC 표준FM 틀어 줘」, 「30분 뒤에 라디오 꺼 줘」, 「듣기 예약 알려 줘」
        // 0-1i. 2.116.0 (261027-I70, 이사장님 승인 2026-10-27) 일정 — 「오늘 일정 알려 줘」, 「내일 오후 2시 국립극장 회의 넣어 줘」, 「내일 회의 3시로 바꿔 줘」, 「아침 브리핑 7시로 해 줘」
        // 0-1g. 2.117.0 (261027-I71, 이사장님 승인 2026-10-27 「순서대로 모두 고쳐」) 「횡단보도 어디야」, 「왜 횡단보도 말 안 해」, 「계단 있어」 — 걷는 길 자료로 바로 답함
        if let gal = MalHagi.guganMuneun(z) {
            hwaginBiugi()
            dap(AnnaeEngine.shared.guganDap(gal), false)
            return
        }
        // 2.516.18 (할일장 대클 68) 「짧게 말해」, 「말 짧게」, 「보통으로 말해」, 「자세히 말하기」 — 말 길이
        // 2.516.19 (할일장 대클 270번, 이사장님 12-31 21시 15분) 시험 녹화 — 협회 시험용 폰에서만
        if SihumNokhwa.shared.malro(z, dap) { return }
        // 2.516.19 (할일장 대클 136번) 「몇 시 방향이야」에 지금 시각을 대답하던 일 — 다음에 가실 쪽을 말함
        if MalHagi.siBanghyangMal(z) { dap(AnnaeEngine.shared.gaSilJjokMal(), false); return }
        if let v = MalHagi.malGiliMalEseo(z) { MalHagi.malGiliJeong(v); Girok.shared.namgi("mal_gili", ["v": v]); dap(MalHagi.malGiliMal(v), false); return }
        if let g = YeyakDoumi.malEseo(z) { dap("", false); YeyakDoumi.sijak(g); return }   // 2.516.17 (할일장 대클 67) 「2번 예약해 줘」도 일정보다 먼저
        // 2.516.18 (이사장님 12-29 20시 14분 「가까운 버스정류장을 찾으라 했더니 이상한 답만」) 「가까운 버스 정류장 찾아 줘·알려 줘·어디야」 —
        //   「가까운」을 곳 이름으로 찾아 충무로 쪽 정류장으로 가거나 약수역(지하철)을 알려 주던 일. 지금 자리에서 가까운 정류장 세 곳을 거리·번호와 함께
        if MalHagi.jeongryuMalMan(z) {
            guard let w = WichiEngine.shared.jigeum else { dap("아직 위치를 잡는 중입니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
            dap("가까운 버스 정류장을 찾습니다.", false)
            Task {
                let l = await Beoseu.gakkaun(w.lat, w.lon) ?? []
                await MainActor.run {
                    guard let j = l.first else { dap("가까운 버스 정류장을 찾지 못했습니다. 통신을 확인해 주십시오.", false); return }
                    let jul = l.prefix(3).enumerated().map { (i, r) -> String in
                        let m = Int(WichiEngine.geori(w.lat, w.lon, r.lat, r.lon).rounded())
                        return "\(i + 1)번 \(r.ireum), \(m)미터" + (r.no.isEmpty ? "" : ", 정류장 번호 \(r.no)")
                    }
                    Girok.shared.namgi("jeongryu_gakkaun", ["su": l.count, "jr": j.ireum])
                    self.hubo = l.prefix(3).map { Jangso(ireum: $0.ireum + " 버스 정류장", juso: $0.no.isEmpty ? "" : "정류장 번호 " + $0.no, lat: $0.lat, lon: $0.lon) }
                    SoriEngine.shared.kkokMal("가까운 버스 정류장은 " + jul.joined(separator: ". ") + "입니다. 가장 가까운 곳부터 말씀드립니다.")
                    self.huboMal = ""
                    self.huboSedae &+= 1
                    self.huboI = 0
                    self.huboTalgeot = nil
                    self.huboAnnae(dap, hwagin: true)
                }
            }
            return
        }
        if let jy = YeyakDoumi.jongMal(z) { YeyakDoumi.jongYeyak(jy, dap); return }   // 2.516.17 (할일장 대클 67) 「식당 예약해 줘」를 일정으로 넣던 일
        // 2.516.21 표를 찾은 뒤 20분 안의 「오후 3시 차 예매해 줘」는 일정이 아니라 예매가 받음 — 일정으로 넣을지 묻고 캘린더에 넣던 일(이사장님 01-01 14시 21분 시험). 일정의 다른 말은 그대로
        let yemaeSigan = z.contains("예매") && MalHagi.yemaeSiganMal(z) != nil
        if yemaeSigan { Iljeong.shared.mureumBiugi() }
        if !yemaeSigan, Iljeong.shared.malCheori(alts, z, t, dap) { return }
        if DeutgiYeyak.shared.malCheori(z, dap) { return }
        // 0-1. 2.58.0 차 부르기 — 배차 대답, 다음 수단, 복지카드 메일, 성적표, 이용 조건, 정기 호출(이사장님 승인 2026-10-09)
        if ChaBureugi.shared.malCheori(alts, z, dap) { return }
        // 1. 여정 끝내기
        // 2.516.18 「안내 종료」·「종료해 줘」·「끝내 줘」도 받음. 「안내 끝나면 알려 줘」는 마치는 말이 아님
        if MalHagi.kkeutMal(z) || (sajeon.itda(alts, "yeojeong_kkeut") && !z.contains("끝나")) {
            mureum = .eopseum
            let hadeon = MunIkkeulgi.shared.ikkeuneunJung || MalgilEngine.shared.geotneun || DoeEngine.shared.sangtae == .annae
            MunIkkeulgi.shared.meomchugi()
            if MalgilEngine.shared.geotneun { MalgilEngine.shared.geuman(malHagi: false) }
            if DoeEngine.shared.sangtae == .annae { DoeEngine.shared.annaeGeuman() }
            if y != nil || JeomEngine.shared.georeoJung {
                dap("", false)
                AnnaeEngine.shared.kkeut()
                // 열한째 과제 — 안내 끝이면 가실 곳·탈것·먼 길 계획·여쭙던 말도 함께 지움
                mok = nil; talgeotDaegi = nil
                GilGyehoek.shared.geuman("annae_kkeut"); chajeunMureumBiugi()
            } else if hadeon {
                dap("안내를 마쳤습니다.", false)
            } else if !z.contains("안내"), !z.contains("여정"), !z.contains("가"), BangsongEngine.shared.naneunJung {
                dap("", false)
                BangsongEngine.shared.meomchumTogeul()
            } else {
                dap("지금 가시는 여정이 없습니다.", false)
            }
            return
        }
        // 1-2. 2.12.7 도착 — "도착", "도착했어", "다 왔어"를 목적지 이름으로 찾지 않고 여정 끝내기로(이사장님 승인 1)
        let dochakMal = ["도착", "도착했어", "도착했다", "도착했어요", "도착했습니다", "도착이야", "도착했네", "다왔어", "다왔다", "다왔어요", "다왔습니다", "다왔네", "도착완료", "여기도착"]
        if dochakMal.contains(z) || (z.hasPrefix("도착") && z.count <= 6 && !z.contains("까지") && !z.contains("시간")) {
            mureum = .eopseum
            if y != nil {
                dap("도착하셨습니다. 여정을 마칩니다.", false)
                AnnaeEngine.shared.kkeut()
                mok = nil; talgeotDaegi = nil   // 열한째 과제 — 닿은 곳을 다시 가실 곳으로 잡지 않게(먼 길 계획의 다음 차례는 그대로)
            } else {
                dap("지금 가시는 여정이 없습니다. 가실 곳을 말씀하시려면 어디로 가자라고 해 주십시오.", false)
            }
            return
        }
        // 1-3. 2.44.0 (261004-I2, 2026-10-04 KTX 부산행, 이사장님 승인) 탈것 바로잡는 말 — "기차 탔어", "기차야", "케이티엑스", "고속버스야", "택시 탔어"
        //      어떤 상태(지하철로 잘못 알고 있을 때 포함)에서도 받음. 장소 찾기("기차역으로 가자")와 섞이지 않게 가자·가줘·까지·으로가 든 말은 뺌
        if y != nil && z.count <= 14 && !z.contains("가자") && !z.contains("가줘") && !z.contains("까지") && !z.contains("으로") && !z.contains("예매") {   // 2.504.0 「6시 KTX 예매해 줘」는 기차 예매로
            let lz = z.lowercased()
            var tk: Talgeot? = nil
            if lz.contains("ktx") || z.contains("케이티엑스") || lz.contains("srt") || z.contains("에스알티")
                || z.contains("기차탔") || z.contains("기차야") || z.contains("기차예요") || z.contains("기차에요") || z.contains("기차입니다") || z.contains("기차타고") {
                tk = .gicha
            } else if z.contains("고속버스탔") || z.contains("고속버스야") || z.contains("고속버스예요") || z.contains("고속버스에요") || z.contains("고속버스입니다") || z.contains("고속버스타고") {
                tk = .gosokbeoseu
            } else if z.contains("배탔") || z.contains("배야") || z.contains("배예요") || z.contains("배에요") || z.contains("배입니다") || z.contains("배타고")
                        || z.contains("여객선") || z.contains("페리") || z.contains("선박") {
                tk = .seonbak   // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」)
            } else if z.contains("택시탔") || z.contains("택시야") || z.contains("택시예요") || z.contains("택시에요") || z.contains("택시입니다") || z.contains("택시타고") {
                tk = .cha
            }
            if let tk = tk {
                mureum = .eopseum
                dap("", false)
                // 2.504.0 (261212) 「택시 탔어」 — 드라이빙 모드면 택시 요금을 세기 시작
                if tk == .cha && z.contains("택시") && Seoljeong.shared.deuraibingDoem { TaxiMiteo.shared.sijak() }
                AnnaeEngine.shared.talgeotBarojapgi(tk)
                return
            }
        }
        // 2. 영상통화 중 그만·끊어
        if GinGeup.shared.sangtae != .eopseum && (sajeon.itda(alts, "geuman") || z.contains("끊어")) {
            dap("", false)
            GinGeup.shared.geumanhagi()
            return
        }
        // 2.10.0 점지도 — 점지도로 걸을까요의 대답, 따라 걷는 중의 명령("그만 걷기"는 아래 "그만"보다 먼저)
        let jm = JeomEngine.shared
        if jm.muleum != nil {
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 네·아니오는 말 전체로만(응급실·예술의전당을 네로 듣지 않게)
            let hd0 = MalHagi.hwaginDap(alts)
            let ye0 = hd0 == .ye, ani0 = hd0 == .ani
            if z.contains("위성") || (mureum == .jeom && ani0 && !ye0 && z.count <= 10) {
                mureum = .eopseum
                // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 떠나기 전 「아니요」는 시작하지 않음. 「위성」이나 걷던 중 「아니요」는 점지도로 안내한다는 한마디만(엔진이 말함)
                if ani0 && !z.contains("위성") && jm.muleum?.geotdeon != true {
                    Girok.shared.namgi("jeom_ani", [:])
                    jm.muleumJiugi()
                    YeojeongEngine.shared.kkeut()
                    SoriEngine.shared.modu_geodugi()
                    dap("알겠습니다. 시작하지 않겠습니다.", false)
                    return
                }
                dap("", false)
                jm.muleumDap(jeom: false)
                return
            }
            // 2.143.0 여러 점지도 가운데 고르기 — 「A급」「에이급」「둘째」「두 번째」「2번」
            if jm.muleum?.hubo.count ?? 0 > 1 {
                let hb = jm.muleum?.hubo ?? []
                var k: Int?
                let deung: [(String, [String])] = [("A", ["a급", "에이급", "에이 급", "a 급"]), ("B", ["b급", "비급", "비 급", "b 급"]), ("C", ["c급", "씨급", "시급", "씨 급", "c 급"])]
                let zz = z.lowercased()
                for (d, ms) in deung where ms.contains(where: { zz.contains($0) }) { k = hb.firstIndex { $0.deunggeup == d } }
                if k == nil {
                    if zz.contains("셋째") || zz.contains("세 번째") || zz.contains("세번째") || zz.contains("3번") { k = 2 }
                    else if zz.contains("둘째") || zz.contains("두 번째") || zz.contains("두번째") || zz.contains("2번") { k = 1 }
                    else if zz.contains("첫째") || zz.contains("첫 번째") || zz.contains("첫번째") || zz.contains("1번") { k = 0 }
                }
                if let k = k, k < hb.count {
                    mureum = .eopseum
                    dap("\(hb[k].deunggeup.isEmpty ? "" : hb[k].deunggeup + "급 ")점지도로 걷습니다.", false)
                    jm.muleumGoreugi(k)
                    return
                }
            }
            if z.contains("점지도") || (mureum == .jeom && ye0 && !ani0 && z.count <= 10) {
                mureum = .eopseum
                dap("점지도로 걷습니다.", false)
                jm.muleumDap(jeom: true)
                return
            }
        }
        // 2.508.0 (이사장님 승인 2026-12-18 16시 34분) 갈림길 설명 방법을 말로 — 「랜드마크로 설명해 줘」「길 이름으로 설명해 줘」「둘 다 설명해 줘」
        if let b = MalHagi.galBangsik(z) {
            JeomGarae.bangsik = b
            Girok.shared.namgi("gal_seolmyeong", ["bangsik": "\(b)", "mal": "1"])
            dap(JeomGarae.BANGSIK_MAL[b] + ((jm.gallimMal()).map { " " + $0 } ?? ""), false)
            return
        }
        if jm.gil != nil {
            if let s = MalHagi.siMureum(z), let m = jm.gallimMal(s) { dap(m, false); return }   // 2.508.0 길목에 서서 「3시 방향은 어디야」
            if z.contains("갈림길") && (z.contains("설명") || z.contains("다시") || z.contains("여기") || z.contains("어디") || z.contains("방향")), let m = jm.gallimMal() { dap(m, false); return }
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 점지도의 탈것 구간을 지나는 중 「내렸어」 — 내림 자리부터 다시 걸음 안내
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「밖으로 나왔어」「나왔어」도 내림으로
            //   2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「나왔어」는 말 전체이거나 짧은 말의 끝일 때만, 「안 나왔어」는 받지 않음
            if jm.tagoGaneunJung && !MalHagi.mureumMal(z) && (z.contains("내렸") || z.contains("하차") || MalSajeon.naoatdaMal(alts)) {
                dap("", false)
                jm.naeryeotda()
                return
            }
            if z.contains("그만걷") || z.contains("따라걷기그만") || z.contains("따라걷기끝") || z.contains("걷기그만") {
                dap("", false)
                jm.geuman()
                return
            }
            if z.contains("다음에무엇") || z.contains("다음에뭐") || z.contains("다음은뭐") || z.contains("다음표시") || z.contains("앞에뭐") ||
                z.contains("갈림길") || z.contains("다음꺾") || z.contains("다음에꺾") || z.contains("꺾는곳") {   // 2.84.0 (261016-I38, 이사장님 승인 2026-10-16 「1」) 안드로이드와 같은 말
                dap(jm.daeumMuotMal(), false)
                return
            }
            if jm.dochakHam && z.contains("되돌아") {
                dap("", false)
                jm.doedoragagi()
                return
            }
            // 2.84.0 (261016-I38, 이사장님 승인 2026-10-16 「1」) 점지도를 따라 걷는 중 「지금 어디야」「어디쯤이야」는 주소 대신 점지도에서 남은 거리(안드로이드와 같음)
            if jm.georeoJung && (sajeon.itda(alts, "eodi") || z.contains("어디쯤") || sajeon.itda(alts, "sigan") || sajeon.itda(alts, "jigeum_gil") || sajeon.itda(alts, "charye")) {
                dap("", false)
                jm.jigeumEodi()
                return
            }
            if z.contains("문제있") || z.contains("여기문제") {
                dap("무슨 문제인지 고르시는 화면을 엽니다.", false)
                TabGil.shared.tab = 0
                GilGil.shared.cheotHwamyeon()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.munje) }
                return
            }
            if z.contains("길목") {
                dap("", false)
                jm.gilmok()
                return
            }
            if z.contains("정류장") && !z.contains("까지") {
                dap("", false)
                jm.beoseuJeongryujang()
                return
            }
            if z.contains("다른문") {
                dap("", false)
                jm.dareunMun()
                return
            }
            if z.contains("여기걸렸") {
                dap("", false)
                jm.geollimNamgigi()
                return
            }
        }
        // 2.502.0 (261207, 이사장님 승인 「1」) 「점지도 따라 가자」·「점지도로 가자」(잠지도로 잘못 받아 적힌 말도) —
        //   가시는 곳이 있으면 그곳까지의 점지도를 찾아 여쭙고, 없으면 가까운 점지도 목록. (12-07 14시 32·38분 못 알아들음)
        let jeomByeon = ["점지도", "잠지도", "좀지도", "짐지도", "젬지도", "점찌도"]
        if JeomEngine.shared.muleum == nil, jeomByeon.contains(where: { z.contains($0) }),
           ["따라", "로가자", "로가줘", "로걸", "로안내"].contains(where: { z.contains($0) }) {
            var nm = z
            for w in jeomByeon + ["따라", "가자", "가줘", "걸어", "걷자", "걷기", "안내", "해줘", "으로", "로", "해"] { nm = nm.replacingOccurrences(of: w, with: "") }
            if nm.count <= 2 {
                if let y = YeojeongEngine.shared.jigeum {
                    let j = Jangso(ireum: y.mokjeok.ireum, juso: y.mokjeok.juso, lat: y.mokjeok.lat, lon: y.mokjeok.lon)
                    Girok.shared.namgi("jeom_ttara_mal", ["mok": String(y.mokjeok.ireum.prefix(20))])
                    JeomEngine.shared.georeoGagiBoda(j) { [weak self] q in
                        // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 점지도가 있는지 없는지는 엔진이 말함. 마이크는 여럿 가운데 고르실 수 있을 때만
                        if let q = q {
                            self?.mureum = .jeom
                            self?.mureumTtae = Date()
                            dap(q, (JeomEngine.shared.muleum?.hubo.count ?? 0) > 1)
                        } else {
                            dap("", false)
                        }
                    }
                } else {
                    dap("가까운 점지도를 엽니다. 골라서 누르시면 따라 걷습니다.", false)
                    TabGil.shared.tab = 0
                    GilGil.shared.cheotHwamyeon()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.jeomMok) }
                }
                return
            }
        }
        // 2.134.0 (261123) 「잠 지도 찾아」처럼 점지도를 잘못 알아들은 말도 점지도로(11-23 8시 58분)
        if (z.contains("점지도") || ["잠지도", "좀지도", "짐지도", "젬지도", "점찌도"].contains(where: { z.contains($0) }))
            && (z.contains("가까운") || z.contains("근처") || z.contains("목록") || z.contains("찾아")) {
            dap("가까운 점지도를 엽니다. 골라서 누르시면 따라 걷습니다.", false)
            TabGil.shared.tab = 0
            GilGil.shared.cheotHwamyeon()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.jeomMok) }
            return
        }
        // 3-0. 2.130.0 (261121-I84, 이사장님 승인 2026-11-21 「1」) 「길눈아 꺼」 — 방송·음악이 나오는 중에 꺼·꺼 줘·끄기 한 마디면 되묻지 않고 끔
        if BangsongEngine.shared.itda && ["꺼", "꺼줘", "꺼요", "끄기", "끄자", "꺼주세요", "소리꺼"].contains(z) {
            Girok.shared.namgi("kkeo_hanmadi", [:])
            // 2.135.0 (261125) 조용히 끄면 꺼진 줄 모르심(11-25 아침 「꺼」 뒤 「말로 하기가 잘 안 되고 있어」) — 짧게 알려 드림
            let mueot = BangsongEngine.shared.jong == .radio ? "라디오를" : (BangsongEngine.shared.jong == .tv ? "텔레비전을" : "방송을")
            BangsongEngine.shared.geuman()
            dap("\(mueot) 껐습니다.", false)
            return
        }
        // 3-0b. 2.135.0 (261125, 이사장님 승인 「라디오 소리도 조절이 안 되고」) 라디오 크기만 따로 — 「라디오 소리 줄여」·「소리 키워」(방송이 나올 때)
        if BangsongEngine.shared.itda, !["말소리", "목소리", "길눈소리", "안내소리"].contains(where: { z.contains($0) }) {
            let julim = ["줄여", "작게", "낮춰", "줄이", "작아", "낮게"].contains { z.contains($0) }
            let kium = ["키워", "크게", "높여", "키우", "높게", "올려"].contains { z.contains($0) }
            if (julim != kium) && (["라디오", "방송", "음악", "티비", "소리", "볼륨"].contains { z.contains($0) }) && z.count <= 14 {
                let p = BangsongEngine.shared.keugiBakkugi(kium)
                dap(p >= 100 ? "라디오 소리를 가장 크게 했습니다." : (p <= 20 ? "라디오 소리를 가장 작게 했습니다." : "라디오 소리를 \(kium ? "키웠" : "줄였")습니다. 지금 \(p)퍼센트입니다."), false)
                return
            }
        }
        // 3. 그만 — 어디서나
        if (sajeon.itda(alts, "geuman") && z.count <= 8) || MalHagi.geumanMan(z) {
            TomakDeutgi.shared.meomchugi()   // 2.516.18 여섯째 과제 — 「그만」이면 자원봉사자 목소리도 그침
            // 2.516.18 걷는 중 「그만」만 하시면 말만 멈추고 안내·이끌기·계단 알림은 그대로(「문 찾기 그만」처럼 콕 집으시면 예전대로)
            let gyesok = MalHagi.geumanMan(z) && MalHagi.gilAnnaeJung
            let ikkeum = MunIkkeulgi.shared.ikkeuneunJung
            hwaginBiugi()   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 묻던 목적지·콜 확인도 비움
            SinhogiEngine.shared.chatgiKkeugi()
            SoriEngine.shared.modu_geodugi()
            if BangsongEngine.shared.naneunJung { BangsongEngine.shared.meomchumTogeul() }   // 2.8.0 방송도 멈춤(이어서 틀어로 다시)
            if !gyesok { MalgilEngine.shared.geuman() }   // 2.14.0 말로 그린 길 안내도 그만
            if !(gyesok && ikkeum) { MunChatgi.shared.kkeugi() }     // 2.15.0 문 찾기도 그만
            if !gyesok { MunIkkeulgi.shared.meomchugi() } // 2.66.0 문까지 이끌기도 그만
            TonghwaDwi.shared.chwiso()
            BogiNun.shared.kkeugi()        // 2.511.0 카메라 눈(함께 보기)도 그만
            GeulIlgi.shared.kkeugi()       // 2.16.0 즉석 글자 읽기도 그만
            GarikiIlgi.shared.kkeugi()     // 2.17.0 가리키고 말하기도 그만
            SaramGamji.shared.kkeugi()     // 2.18.0 사람 감지도 그만
            SangpumIlgi.shared.kkeugi()    // 2.20.0 상품 바코드 읽기도 그만
            JipyeSaek.shared.kkeugi()      // 2.21.0 지폐와 색깔 알아보기도 그만
            BitAlgi.shared.kkeugi()        // 2.22.0 빛 알아보기도 그만
            Hanmadi.shared.kkeugi()        // 2.23.0 한마디 설명도 그만
            if !gyesok { TeokAllim.shared.kkeugi() }      // 2.24.0 발 앞 계단·턱 알림도 그만
            ApGeori.shared.kkeugi()   // 2.515.0 빌드 8 앞 거리 재기도 그만
            dap(gyesok ? gyesokMal() : "", false)
            return
        }

        // 4. 묻던 말의 대답
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 네·아니오는 말 전체가 대답일 때만(앞에 붙은 「응」「네」로 응급실·예술의전당·길 안내해 줘를 네로 듣지 않게)
        let hd = MalHagi.hwaginDap(alts)
        let ye = hd == .ye
        let ani = hd == .ani
        let jjalbeun = z.count <= 10
        // 2.503.0 (261208, 이사장님 승인 「1」) 여정 미리 듣기 — 짠 계획을 움직이지 않고 차례마다 미리 들음(다음·이전·다시·출발·그만)
        let mi = YeojeongMiri.shared
        let miMal: (String) -> Void = { m in dap(m, true) }
        if z.count <= 14 && (z.contains("미리듣기") || z.contains("미리들어") || z.contains("미리들려") || z.contains("여정미리")) && !z.contains("그만") {
            if mi.sijak(miMal) { return }
            dap("미리 들을 여정 계획이 없습니다. 먼저 부산 시청 가는 길 알려 줘처럼 길을 물어 주십시오.", false)
            return
        }
        if mi.hwalseong && z.count <= 12 {
            if ["다음", "다음차례", "다음거", "넘겨", "다음으로", "다음단계"].contains(where: { z.hasPrefix($0) }) { mi.daeum(miMal); return }
            if ["이전", "앞에", "앞차례", "전차례", "이전차례", "뒤로", "이전단계"].contains(where: { z.hasPrefix($0) }) { mi.ijeon(miMal); return }
            if ["다시", "한번더", "다시들려", "다시말해"].contains(where: { z.hasPrefix($0) }) { mi.dasi(miMal); return }
            if !ani && (z.contains("출발") || ["가자", "이길로", "그길로", "안내해", "시작", "네", "응", "좋아"].contains(where: { z.hasPrefix($0) })) { dap("", false); mi.chulbal(miMal); return }
            if ["그만", "끝", "취소", "멈춰", "됐어", "미리듣기그만"].contains(where: { z.hasPrefix($0) }) || ani {
                let jean = GilGyehoek.shared.jeanJung != nil && GilGyehoek.shared.jigeum == nil
                mi.geuman()
                dap("미리 듣기를 마칩니다." + (jean ? " 이 길로 안내할까요? 네 또는 출발이라고 말씀해 주십시오." : ""), jean)
                return
            }
        }
        switch mureum {
        case .hoching:
            mureum = .eopseum
            var h = t
            for k in ["이라고 불러 줘", "라고 불러 줘", "이라고 불러줘", "라고 불러줘", "이라고 불러", "라고 불러",
                      "이라고 해 줘", "라고 해 줘", "이라고", "라고", "으로 불러 줘", "로 불러 줘", "으로 불러", "로 불러"] where h.hasSuffix(k) {
                h = String(h.dropLast(k.count))
                break
            }
            h = h.trimmingCharacters(in: .whitespaces)
            if h.isEmpty || (ani && jjalbeun) {
                dap("알겠습니다. 호칭은 그대로 \(ho)입니다.", false)
                return
            }
            Seoljeong.shared.hoching = h
            dap("알겠습니다. 이제 \(h)\(MalHagi.irago(h)) 부르겠습니다.", false)
            return
        case .galrae:
            if gingeupJikjeop(z, t, dap) { return }
            if z.contains("가족") || z.contains("지인") {
                gingeup(t, dap)
                return
            }
        case .kol:
            if let jong = kolJong(alts) {
                mureum = .eopseum
                kolGeolgi(jong, dap)
                return
            }
            if let k = sajeon.kolIreumChatgi(alts) {
                mureum = .eopseum
                kolGeolgiK(k, dap)
                return
            }
            if ani && jjalbeun {
                mureum = .eopseum
                dap("알겠습니다. 차에 타시면 차에 탔어라고 말씀해 주십시오.", false)
                return
            }
        case .chaYocheong:
            if MalHagi.chaGidarimMal(z) && kolJong(alts) == nil {   // 2.134.0 「차를 요청할까요?」에 「차 불렀어」
                mureum = .eopseum
                dap(MalHagi.chaGidarimDap(y?.mokjeok.ireum), false)
                return
            }
            if let jong = kolJong(alts) {
                mureum = .eopseum
                kolGeolgi(jong, dap)
                return
            }
            if let k = sajeon.kolIreumChatgi(alts) {
                mureum = .eopseum
                kolGeolgiK(k, dap)
                return
            }
            if ye && !ani && jjalbeun {
                mureum = .kol
                mureumTtae = Date()
                dap(kolMutgi(), true)
                return
            }
            if ani && jjalbeun {
                mureum = .eopseum
                dap("알겠습니다. 차에 타시면 차에 탔어라고 말씀해 주십시오.", false)
                return
            }
        case .bangsik:
            if let m = mok, let tg = talgeotChatgi(alts), z.count <= 10 {
                mureum = .eopseum
                gagi(m, tg, dap)
                return
            }
            if ani && jjalbeun {
                mureum = .eopseum
                dap("알겠습니다.", false)
                return
            }
        case .jasehi:
            if z.hasPrefix("예매") { break }   // 2.516.23 「예매하자」의 「예」를 예라는 대답으로 받던 일
            // 2.504.0 (261210-I107) 「더 자세한 위치를 말씀드릴까요?」 — 예·자세히는 자세한 말, 아니요·됐어는 건너뜀, 다른 곳은 다음 곳
            // 2.516.4 과제 16 「대전 쪽」, 「대전 거」, 「대전」처럼 함께 알려 드린 다른 지역 곳을 고르심
            if z.count <= 12, let jg = jasehiGot, let i = hubo.firstIndex(where: { d in
                let sd = MalSajeon.ttuk(MalHagi.sido(d)); let k = String(sd.prefix(2))
                return d.id != jg.h.id && !sd.isEmpty && k.count == 2 && z.hasPrefix(k) && !MalSajeon.ttuk(MalHagi.sido(jg.h)).hasPrefix(k)
            }) {
                jasehiGot = nil
                mureum = .eopseum
                huboI = i
                Girok.shared.namgi("jiyeok_goreum", ["mok": String(hubo[i].ireum.prefix(20))])
                huboAnnae(dap, hwagin: false)
                return
            }
            if z.contains("다른곳") || z.contains("다른데") || MalHagi.DAEUM_MAL.contains(z) {   // 열셋째 과제 「다음」도
                jasehiGot = nil
                daeumHubo(dap)
                return
            }
            // 빌드 12 「출발」「가자」「안내해 줘」— 자세한 말 없이 그곳으로 바로 길 안내(부산 신고)
            if MalHagi.gajaMal(z), let jg = jasehiGot, !MalHagi.saeIreumItda(z, jg.h.ireum) {   // 2.516.4 과제 16 「대전 현충원까지 가자」처럼 새 이름이면 새로 찾음
                jasehiGot = nil
                mureum = .eopseum
                Girok.shared.namgi("chatgeun_gaja", ["mok": String(jg.h.ireum.prefix(20))])
                gagi(jg.h, huboTalgeot, dap, apMal: "\(jg.h.ireum)\(MalHagi.ro(jg.h.ireum)) 안내합니다. ")
                return
            }
            if jjalbeun && (z.contains("자세히") || (ye && !ani)) || MalHagi.yeSijak(z) {
                jasehiDap(true, dap)
                return
            }
            if jjalbeun && (ani || z.contains("됐어") || z.contains("괜찮아")) {
                jasehiDap(false, dap)
                return
            }
        case .hubo:
            if z.hasPrefix("예매") { break }   // 2.516.23 「예매하자」를 예로 받아 가게 안내를 시작하던 일
            if huboHwagin && ((ye && !ani && jjalbeun) || MalHagi.yeSijak(z) || (MalHagi.gajaMal(z) && !MalHagi.saeIreumItda(z, hubo[min(huboI, max(hubo.count - 1, 0))].ireum))) && huboI < hubo.count {   // 빌드 12 「예 알려 주세요」「출발」도
                huboHwagin = false
                mureum = .eopseum
                let h = hubo[huboI]
                gagi(h, huboTalgeot, dap, apMal: "\(h.ireum)\(MalHagi.ro(h.ireum)) 안내합니다. ")
                return
            }
            if z.contains("다른곳") || z.contains("다른데") || MalHagi.DAEUM_MAL.contains(z) {   // 열셋째 과제 「다음」도
                daeumHubo(dap)
                return
            }
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 가시는 중에 「목적지를 ○○로 변경하실 건가요?」에 아니라고 하시면
            //   다음 후보로 넘기지 않고 지금 목적지로 계속 안내함(다른 곳·다른 데라고 하실 때만 다음 후보)
            if ani && jjalbeun, huboHwagin, let yy = y {
                hwaginBiugi()
                dap("알겠습니다. \(yy.mokjeok.ireum)\(MalHagi.ro(yy.mokjeok.ireum)) 계속 안내합니다.", false)
                return
            }
            if ani && jjalbeun {
                daeumHubo(dap)
                return
            }
        case .kolHwagin:
            // 2.60.0 (261009-I14, 이사장님 승인) "○○에 전화할까요?"의 대답 — 네일 때만 겁니다
            // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 「오케이 알았어 네」처럼 말끝의 네, 「복지콜에 전화해 줘」「통화」처럼 거는 말도 네로 받음(10-21 같은 물음이 되풀이되던 일)
            if ((ye && !ani && jjalbeun) || (hd == nil && MalHagi.kolHwaginNe(alts))), let k = kolDaegi {
                mureum = .eopseum
                kolDaegi = nil
                kolGeolgiK(k, dap)
                return
            }
            if ani && jjalbeun {
                mureum = .eopseum
                kolDaegi = nil
                dap("알겠습니다. 걸지 않겠습니다.", false)
                return
            }
        case .neomgilkka:
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「자원봉사자와 현장영상해설사에게 요청할까요?」의 대답 — 네면 예 단추와 같이 두 갈래 함께 호출
            let g = GinGeup.shared
            g.neomgilkkaSalpigi()   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 2분 지난 물음은 거둠
            if !g.neomgilkka || g.sangtae != .eopseum {
                mureum = .eopseum   // 단추로 이미 고르셨음 — 아래로 흘려 보통 말로 받음
            } else if ye && !ani && jjalbeun {
                mureum = .eopseum
                dap("", false)
                g.hwamyeonYeolgi()   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 끊기 단추가 바로 보이게
                g.yocheong(.dowum)
                return
            } else if ani && jjalbeun {
                mureum = .eopseum
                g.neomgilkka = false
                dap("알겠습니다.", false)
                return
            } else {
                // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 딱 떨어지는 네·아니오가 아니면 물음을 거두고 보통 말로 받음 —
                //   2분 동안 남겨 두면 나중에 다른 뜻으로 한 「네」가 영상통화를 걸 수 있음(안드로이드와 같음)
                mureum = .eopseum
            }
        case .eumakBiseut:
            // 2.46.0 "비슷한 제목으로 옛사랑이 있습니다. 틀까요?" — 네면 틂, 아니면 그만
            let b = BangsongEngine.shared
            mureum = .eopseum
            if ye && !ani && jjalbeun, let bq = b.biseutQ {
                b.biseutQ = nil
                Task {
                    let m = await b.malChatgi(bq)
                    DispatchQueue.main.async { dap(m, false) }
                }
                return
            }
            b.biseutQ = nil
            if ani && jjalbeun { dap("알겠습니다.", false); return }
        case .tanYeok:
            // 2.105.0 (261024-I59) 타신 역을 여쭌 뒤의 대답 — 여정 끝·도착·탈것 바로잡기(「택시야」) 같은 말은 위에서 먼저 받음
            let talgeotMal = ["택시", "버스", "차", "걸어", "기차", "배"].contains(where: { z.contains($0) })
            if z.count <= 6 && !talgeotMal && ["아니", "몰라", "모르겠"].contains(where: { z.hasPrefix($0) }) {
                mureum = .eopseum
                dap("알겠습니다. 타신 역이 생각나시면 약수역에서 탔어처럼 말씀해 주십시오.", false)
                return
            }
            if y != nil, !talgeotMal, let yeok = MalHagi.yeokMalBon(z) {
                mureum = .eopseum
                if let h = MalHagi.hoseonMal(z) { JihacheolEngine.shared.hoseonHint = h }
                AnnaeEngine.shared.tanYeokDap(yeok, dap, mureumDap: true)
                return
            }
        case .gyehoek:
            // 2.142.0 (261126) 「이 길로 안내할까요?」의 대답 — 네·다른 길·배로·아니요
            let gg = GilGyehoek.shared
            // 2.503.0 (261207 대전역, 이사장님 「출발」에 아무 일도 없던 일) 「출발」, 「가자」, 「안내해」, 「그 길로」도 「네」로 받음
            let chulbal = !z.contains("다른") && !ani && z.count <= 10 && (z.contains("출발") || ["가자", "가자고", "가자니까", "그래가자", "그럼가자", "시작", "시작해", "가", "가요", "갑시다"].contains(z)
                || z.hasPrefix("안내해") || z.hasPrefix("그길로") || z.hasPrefix("이길로"))
            if (ye && !ani && jjalbeun || chulbal), let mb = gg.miriButeo {
                mureum = .eopseum
                dap("이 길은 \(mb.0)에서 떠나는 길이라 지금 자리에서는 안내를 시작하지 않습니다. 차례마다 들으시려면 미리 듣기라고 말씀해 주십시오.", true)
                return
            }
            if (ye && !ani && jjalbeun || chulbal), let gu = gg.hwakjeong() {
                mureum = .eopseum
                guganSijak(gu, ap: "네, 이 길로 안내합니다. ")
                return
            }
            // 2.503.0 「어떻게 가」, 「가는 방법 알려 줘」 — 짜 둔 길을 다시 말씀드리고 그대로 여쭘(말벗에 넘기지 않음)
            if let gq = GilGyehoek.gilMureum(t), MalSajeon.ttuk(gq).count < 2, let jj = gg.jeanJung {
                mureumTtae = Date()
                dap(GilGyehoek.jeanMal(jj, cheot: false).replacingOccurrences(of: "다른 길입니다. ", with: "") + "이 길로 안내할까요? 네 또는 출발이라고 말씀해 주십시오.", true)
                return
            }
            if (z.contains("다른곳") || z.contains("다른데")) && hubo.count > huboI + 1 {
                // 가실 곳이 다른 곳이면 다음 후보 곳으로(길이 아니라 곳을 바꾸심)
                gg.geuman("dareun_got")
                mureum = .hubo
                daeumHubo(dap)
                return
            }
            if z.contains("다른길") || z.contains("다른방법") || z.contains("다른거") || z.contains("다른코스") {
                if let g2 = gg.dareunGil() {
                    mureumTtae = Date()
                    Task {
                        let g3 = await GilGyehoek.junbiHagi(g2)
                        await MainActor.run { GilGyehoek.shared.jigeumHuboGochigi(g3); dap(GilGyehoek.jeanMal(g3, cheot: false) + "이 길로 안내할까요?", true) }
                    }
                } else {
                    mureum = .bangsik
                    mureumTtae = Date()
                    gg.geuman("hubo_eopseum")
                    dap("더 짤 수 있는 길이 없습니다. \(ho), 걸어서, 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true)
                }
                return
            }
            let talMal: [(String, String)] = [("비행기", "bihaenggi"), ("배로", "bae"), ("배타고", "bae"), ("기차", "gicha"), ("케이티엑스", "gicha"), ("ktx", "gicha"), ("KTX", "gicha")]
            if z.count <= 14, let tm = talMal.first(where: { z.contains($0.0) }) {
                if let g2 = gg.talgeotGil(tm.1) {
                    mureumTtae = Date()
                    Task {
                        let g3 = await GilGyehoek.junbiHagi(g2)
                        await MainActor.run { GilGyehoek.shared.jigeumHuboGochigi(g3); dap(GilGyehoek.jeanMal(g3, cheot: false) + "이 길로 안내할까요?", true) }
                    }
                } else {
                    dap("\(GilGyehoek.talMal(tm.1)) 가는 길은 짜지 못했습니다. 이 길로 안내할까요? 다른 길을 원하시면 다른 길이라고 말씀해 주십시오.", true)
                }
                return
            }
            if ani && jjalbeun {
                gg.geuman("ani")
                mureum = .bangsik
                mureumTtae = Date()
                dap("알겠습니다. \(ho), 걸어서, 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true)
                return
            }
        case .mokjeok, .eopseum, .jeom, .sayong, .sayongGoreum, .beoseuBeonho:   // 2.502.0 사용법 동영상 물음은 위(0-SY)에서 받음
            break
        }

        // 4-1. 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산) 한 마디 대답("그럼", "그래", "응" 등)은 곳 이름으로 찾지 않음
        //      — "그럼"을 곳 이름으로 찾아 상봉역 길을, "그래"에 비자변경 학원 길을 잡던 일
        if MalHagi.geunyangMal(z) {
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 잡소리가 되풀이되어 헛돌지 않게 — 한 번만 대답하고, 20초 안에 또 오면 조용히 듣기를 그침
            if Date().timeIntervalSince(geunyangTtae) < 20 {
                Girok.shared.namgi("geunyang_dasi", [:])
                ieoGeumman = true
                dap("", false)
                return
            }
            geunyangTtae = Date()
            dap(mureum == .mokjeok ? "가실 곳의 이름을 말씀해 주십시오." : "네, 말씀하십시오. 가실 곳이나 하실 일을 말씀해 주십시오.", true)
            return
        }
        // 2.503.0 (261209, 이사장님 승인 「1」) 「공지 점지도 따라 가자」 — 모임·행사 공지에 붙은 점지도로 따라 걷기
        if (z.contains("공지") || z.contains("알림") || z.contains("모임") || z.contains("행사")) && z.contains("점지도") {
            if let g = GongjiEngine.shared.jeomGongji {
                dap("\(g.jemok) 공지에 붙은 점지도로 안내합니다.", false)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { GongjiEngine.jeomGeotgi(g) }
            } else {
                dap("점지도가 붙은 공지가 아직 없습니다.", false)
            }
            return
        }
        // 4-2. 2.60.0 "변경", "목적지 변경", "목적지 바꿔" — 곳 이름이 아니라 목적지를 바꾸자는 명령
        if MalHagi.byeongyeongMal(z) {
            mureum = .mokjeok
            mureumTtae = Date()
            bakkumCheongTtae = Date()   // 2.129.0
            if let yy = y {
                dap("지금 \(yy.mokjeok.ireum)\(MalHagi.ro(yy.mokjeok.ireum)) 가시는 중입니다. 어디로 바꿀까요?", true)
            } else {
                dap("\(ho), 어디로 가실까요?", true)
            }
            return
        }

        // 2.516.4 과제 21·22(이사장님 12-25 23시 19분) 번역·통역 — 「○○를 영어로 번역해 줘」, 「방금 읽은 거 번역해 줘」, 「통역해 줘」
        // 2.516.9 (할일장 대클 6번) 「담아 두신 이름 ○○을 ○○으로 고칠까요?」의 대답(1분 안)
        if let g = ireumGochimDaegi, Date().timeIntervalSince(g.2) < 60 {
            ireumGochimDaegi = nil
            if MalHagi.yeSijak(z) || z.hasPrefix("고쳐") || z.hasPrefix("바꿔") {
                hwaginBiugi(); Jeulgyeo.shared.ireumBakkugi(g.0, g.1)
                if YeojeongEngine.shared.jigeum?.mokjeok.ireum == g.0 { YeojeongEngine.shared.ireumBarojapgi(g.1) }
                dap("즐겨찾기 이름을 \(g.1)\(MalHagi.ro(g.1)) 고쳤습니다.", false); return
            }
            if z.hasPrefix("아니") || z.hasPrefix("그냥") || z.hasPrefix("놔둬") || z.hasPrefix("됐어") {
                hwaginBiugi(); dap("네, \(g.0) 이름 그대로 둡니다.", false); return
            }
        }
        // 2.516.9 (할일장 대클 3번) 말벗 대답의 나머지 — 「더 말해 줘」「더 알려 줘」「계속해」(3분 안)
        if let n = malbeotNameun, Date().timeIntervalSince(n.1) < 180, z.count <= 10,
           ["더말해", "더알려", "계속해", "계속말해", "더들려", "나머지", "더얘기해"].contains(where: { z.contains($0) }) {
            malbeotNameun = nil; hwaginBiugi(); mureum = .eopseum; malbeotIeo = !MalHagi.ilhaneunJung
            Girok.shared.namgi("malbeot_deo", [:]); dap(n.0, false); return
        }
        if (z.contains("다시말해줘") || z.contains("다시들려줘")) && z.count <= 8, Tongyeok.shared.dasiOeguk() { hwaginBiugi(); dap("", false); return }
        if Tongyeok.shared.malBatgi(z, t, { m, q in dap(m, q) }) { hwaginBiugi(); return }
        // 5. 영상통화 — 가장 급한 일
        // 2.516.4 과제 11(이사장님 12-25 「비상 상황」에 길눈이 아무것도 하지 않던 일) — 비상·위급·응급·위험해·살려 줘는 곧바로 119 걸지 여쭘
        if MalHagi.bisangMal(z) {
            bisangMutgi(t, dap)
            return
        }
        if sajeon.itda(alts, "doum") || z.contains("화상통화") || z.contains("영상통화") || z.contains("보아드림") || z.contains("봐드림") {
            if gingeupJikjeop(z, t, dap) { return }
            gingeup(t, dap)
            return
        }

        // 5-1. 2.67.0 (261013-I21, 이사장님 승인 2026-10-13) 역 이름 없이 「전철역」「가까운 전철역」만 — 어디까지 가시는지 여쭙고 지하철 길로
        //   (10월 13일 약수역 앞에서 「전철역」만 들려 약수역 입구까지만 걸어서 이끌고, 3호선을 반대쪽 끝 오금역까지 타신 일)
        if MalHagi.yeokMalMan(t) {
            hwaginBiugi()
            mureum = .mokjeok
            mureumTtae = Date()
            talgeotDaegi = .jihacheol
            Girok.shared.namgi("yeok_mureum", [:])
            let ga = gakkaunYeok.first.map { "가까운 역은 \($0)입니다. " } ?? ""
            dap(ga + "\(ho), 어디까지 가십니까? 가실 곳을 말씀하시면 지하철로 가는 길을 갈아타는 곳까지 안내해 드립니다. 역까지만 가시려면 역 이름을 말씀해 주십시오.", true)
            return
        }

        // 6-0. 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」, 안드로이드 2.83.0과 같음) 뉴스·라디오를 청하시는 말은 「찾아 줘」가 붙어도 곳 찾기로 새지 않게 먼저 봄
        //   (「SBS 방송국 가자」, 「YTN 가 줘」처럼 가자는 말은 길 안내로 — 앞에서 보지 않음)
        if !NyuseuMal.gajaMal(z) && (NyuseuMal.mutneunInga(z) || NyuseuMal.radioMal(z)) && bangsongMyeongryeong(alts, alts.first ?? t, z, dap) { return }
        // 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」, 안드로이드 2.83.0과 같음) 「택시 불러 줘」, 「공항 가는 택시 예약해 줘」 —
        //   곳 찾기나 탈것 고르기로 새지 않게, 일반 택시는 아직 없다고 말씀드리고 이 지역에서 전화로 부를 수 있는 콜을 알려 드림
        if doeMal(z, dap) { return }   // 2.118.0 「되짚어 나가자」가 곳 찾기로 새지 않게
        if EopneunGineung.taeksiBureum(z) {
            let l = sajeon.kolDeul()
            Girok.shared.namgi("malhagi_taeksi", ["mal": String((alts.first ?? "").prefix(60))])
            // 2.504.0 (261212, 이사장님 승인 「카카오택시 부르기부터」 「동시에」) 카카오 T 앱을 열고 가실 곳 이름을 복사해 둠 —
            //   호출·결제는 카카오 T에서 본인이. 장애인 콜도 함께 알려 드림. 카카오 T가 없으면 앱스토어의 카카오 T를 엶
            let mok = YeojeongEngine.shared.jigeum?.mokjeok.ireum ?? ""
            // 2.504.0 (261213-I109, 이사장님 승인) 12-13 2시 53분 첫 「택시 불러」에 카카오 T가 열리지 않고, 다시 부르시자 두 번 열리던 일 —
            //   30초 안에 다시 부르시면 한 번만, 화면이 잠겨 있으면(뒤에서는 다른 앱을 열 수 없음) 화면을 켜시는 즉시 엶
            if Date().timeIntervalSince(kakaotTtae) < 30 { dap("카카오 T를 여는 중입니다. 잠시만 기다려 주십시오.", false); return }
            if !mok.isEmpty { UIPasteboard.general.string = mok }
            let jamgim = UIApplication.shared.applicationState != .active
            let kolMal = l.isEmpty ? sajeon.kolJiyeokMal() : "장애인 콜은 " + l.prefix(3).map { $0.ireum }.joined(separator: ", ") + "입니다. \(l[0].ireum)에 전화해 줘처럼 말씀하시면 전화를 겁니다."
            dap((jamgim ? "화면이 잠겨 있어 지금은 카카오 T를 열 수 없습니다. 화면을 켜시면 바로 카카오 T가 열립니다. " : "카카오 T 앱을 엽니다. ") + (mok.isEmpty ? "" : "가실 곳 \(mok) 이름을 복사해 두었으니 도착지 칸에 붙여 넣으십시오. ")
                + "호출과 결제는 카카오 T에서 하시고, 타시면 길눈에서 택시 탔어라고 말씀해 주십시오. " + kolMal, false)
            kakaotYeolgi(jamgim)
            return
        }

        // 2.504.0 (261213-I109, 이사장님 승인) 「AI 점자도서관 실행」, 「LVD 방송 열어」, 「카카오톡 켜 줘」 — 말로 다른 앱 열기(ApYeolgi)
        if let ap = ApYeolgi.chatgi(z) {
            hwaginBiugi()
            let jamgim = UIApplication.shared.applicationState != .active
            dap(jamgim ? "화면이 잠겨 있어 지금은 \(ap.eul) 열 수 없습니다. 화면을 켜시면 바로 열립니다." : "\(ap.eul) 엽니다. 이 폰에 없으면 앱스토어의 \(ap.ireum) 쪽이 열립니다.", false)
            ApYeolgi.yeolgi(ap)
            return
        }
        // 2.504.0 (261213-I109, 이사장님 승인) 가실 곳 없이 「시외버스 타자」, 「고속버스 타고 갈래」 — 12-13 「여주」를 곳 찾기(여주보 인증센터)로 받은 일. 표 찾기로 이어 감
        if z.contains("고속버스") || z.contains("시외버스"),
           z.replacingOccurrences(of: "(고속버스|시외버스|타자|탈래|타고|타야|탈까|갈래|가자|갈까|로|으로|싶어|하자|할래|해|줘|요|좀|나)", with: "", options: .regularExpression).isEmpty {
            pyoMureumHagi(t, z, dap)
            return
        }
        // 5-2. 2.141.0 (261126, 이사장님 승인 「우선 길눈을 손보자」) 「버전」, 「몇 판이야」 — 지금 쓰시는 판을 말씀드림
        //   (11-26 새벽 「니 버전이 어떻게 돼」, 「버전」을 곳 이름으로 찾거나 대답하지 못했던 일)
        if MalHagi.panMal(z) {
            mureum = .eopseum
            Girok.shared.namgi("malhagi_pan", [:])
            dap("지금 쓰시는 길눈은 \(Pan.pan)판입니다.", false)
            return
        }
        // 5-3. 2.141.0 (261126) 「이따가 가자」, 「조금 후에 갈게」 — 지금 떠나지 않으신다는 말. 곳 이름으로 찾지 않음
        //   (11-26 새벽 「이따가 가자」를 「이따가다」라는 251킬로미터 밖 곳으로 찾아 걷기 안내를 시작했던 일)
        // 5-2-1. 2.142.0 (261126, 이사장님 승인 「네」) 「언제 나왔어」 — 판을 여쭌 뒤이거나 판·버전이 든 말이면 이번 판이 나온 날을 말씀드림
        //   (11-26 12시 48분 「버전이 어떻게 돼」 다음 「언제 나왔어」를 말벗으로 보냈던 일)
        if MalHagi.panNalMal(z, dapMal) {
            mureum = .eopseum
            Girok.shared.namgi("malhagi_pannal", [:])
            dap("지금 쓰시는 길눈 \(Pan.pan)판은 \(MalHagi.bildNal(Pan.bild))에 나왔습니다.", false)
            return
        }
        // 5-2-2. 2.142.0 (261126, 이사장님 승인 「네」) 「안내 잘했어」, 「어때 잘 안내한 것 같아」 — 길눈이 바로 고맙다고 하고 건의하는 길을 알려 드림
        //   (11-26 1시 1분 말로 그린 길을 마치신 뒤 세 번 하신 소감이 말벗으로 갔다가 대답하지 못했던 일)
        if MalHagi.sogamMal(z) {
            mureum = .eopseum
            Girok.shared.namgi("malhagi_sogam", ["mal": String((alts.first ?? "").prefix(40))])
            dap("고맙습니다. 도움이 되었다니 기쁩니다. 소감이나 고칠 점이 있으시면 길눈아, 건의할게라고 말씀해 주십시오. 협회로 보내 드립니다.", false)
            return
        }
        if MalHagi.najungMal(z) {
            mureum = .eopseum
            Girok.shared.namgi("malhagi_najung", ["mal": String((alts.first ?? "").prefix(40))])
            //   「집에 가자」로 막 시작한 말로 그린 길이 돌고 있으면 멈춤(11-26 새벽 「집에 가자」 뒤 「조금 후에 갈게」)
            if MalgilEngine.shared.geotneun {
                MalgilEngine.shared.geuman(malHagi: false)
                dap("네, 말로 적은 나만의 길 안내를 멈춥니다. 가실 때 다시 불러 주십시오.", false)
                return
            }
            dap("네, 가실 때 다시 불러 주십시오.", false)
            return
        }

        // 5-3-1. 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 여정 계획을 따라가는 중의 말 — 다음 차례·남은 차례·계획 그만
        if GilGyehoek.shared.jigeum != nil && z.count <= 16 {
            if ["다음차례", "다음차례로", "다음차례로가자", "다음차례로넘겨", "다음차례야", "다음으로넘겨"].contains(z) {
                mureum = .eopseum
                if let n = GilGyehoek.shared.daeum("malhagi") { guganSijak(n, ap: "다음 차례로 넘어갑니다. 지금 계신 곳에서 이 차례가 시작되는 곳까지 가는 길부터 안내합니다. ") }
                else { dap("마지막 차례였습니다. 여정 계획을 마칩니다.", false) }
                return
            }
            if z.contains("남은차례") || z.contains("여정계획") && !z.contains("그만") && !z.contains("취소") || z.contains("계획다시") || z.contains("계획알려") {
                mureum = .eopseum
                dap(GilGyehoek.shared.namEunMal(), false)
                return
            }
            if z.contains("계획그만") || z.contains("계획취소") || z.contains("계획멈춰") || z.contains("계획끝") {
                mureum = .eopseum
                GilGyehoek.shared.geuman("malhagi")
                dap("여정 계획을 그만둡니다. 지금 하던 안내는 그대로 이어 갑니다.", false)
                return
            }
        }
        // 5-3-2. 2.142.0 길을 묻는 말 — 「우도 가는 길 알려 줘」, 「우도 어떻게 가」, 「우도 가려면 뭐 타야 돼」, 「우도까지 얼마나 걸려」.
        //   가실 곳 말을 떼어 곳을 찾고(아래 7과 같은 길), 정하시면 여정 계획을 짬. 가실 곳 말 없이 「교통편 알려 줘」면 지금 가시는 곳으로 짬
        // 2.503.0 (261207, 이사장님 승인) 「충무로역에서 갈아탈 때 몇 번 문이 가까워」, 「서울역 내릴 때 어느 방향으로 나가」 — 문 방향과 빠른 하차
        if let m = MalHagi.munMureum(t, z) {
            mureum = .eopseum
            Girok.shared.namgi("mun_mureum", ["mal": String(t.prefix(40))])
            dap(m, false)
            return
        }
        // 2.503.0 여정 계획을 따라가는 중 「어떻게 가」, 「가는 방법 알려 줘」 — 남은 차례를, 걷기·탈것 안내 중이면 지금 형편을
        if let gq = GilGyehoek.gilMureum(t), MalSajeon.ttuk(gq).count < 2, !z.contains("교통편"), !z.contains("뭐타") {
            if GilGyehoek.shared.jigeum != nil {
                mureum = .eopseum
                dap(GilGyehoek.shared.namEunMal() + "다음 차례로 넘기시려면 다음 차례라고 말씀해 주십시오.", false)
                return
            }
            if y != nil {
                mureum = .eopseum
                dap("", false)
                AnnaeEngine.shared.hyeonhwang()
                return
            }
        }
        var tMok = t
        // 2.503.0 「수원역으로 바꿔」 — 그곳으로 가자는 말로(가시는 곳이 있으면 바꿀지 여쭘)
        if let rr = t.range(of: "\\s*(으로|로)\\s*바꿔(\\s*줘|\\s*주세요)?\\s*$", options: .regularExpression) {
            let p = String(t[..<rr.lowerBound]).trimmingCharacters(in: .whitespaces)
            if MalSajeon.ttuk(p).count >= 2 && !["목적지", "탈것", "목소리", "호칭", "말소리", "목소"].contains(where: { p.contains($0) }) {
                tMok = p + " 가자"
                Girok.shared.namgi("bakkwo_mal", ["mok": String(p.prefix(30))])
            }
        }
        // 2.503.0 (261208, 이사장님 승인 「1」 — 12-07 밤 「서울에서 대전 시청까지」, 「거제도에서 서울 가는 길」 건의) 떠나는 곳을 말씀하시면 그곳부터 길을 짬(미리 알아보기)
        if let (bu, mo) = MalHagi.buteoTteokgi(GilGyehoek.gilMureum(t) ?? t, gilMureum: GilGyehoek.gilMureum(t) != nil) {
            Girok.shared.namgi("buteo_mureum", ["buteo": String(bu.prefix(30)), "mok": String(mo.prefix(30))])
            mureum = .eopseum
            Task {
                async let a = Chatgi.jangso(MalHagi.sichungMal(bu))
                async let b = Chatgi.jangso(MalHagi.sichungMal(mo))
                let (la, lb) = await (a, b)
                await MainActor.run {
                    guard let o = la?.first else { dap("\(bu)을 찾지 못했습니다. 떠나실 곳 이름을 다시 말씀해 주십시오.", false); return }
                    guard let d = lb?.first else { dap("\(mo)을 찾지 못했습니다. 가실 곳 이름을 다시 말씀해 주십시오.", false); return }
                    self.gyehoekMiriJean(o, d, bu, dap)
                }
            }
            return
        }
        if let gq = GilGyehoek.gilMureum(t) {
            let gz = MalSajeon.ttuk(gq)
            // 지금 가시는 곳을 두고 묻는 말(「집까지 얼마나 걸려」)은 지금처럼 남은 길로 대답
            let jigeumGot = y.map { yy -> Bool in let mz = MalSajeon.ttuk(yy.mokjeok.ireum); return !gz.isEmpty && (mz.contains(gz) || gz.contains(mz)) } ?? false
            let gyotongMal = ["교통편", "뭐타", "뭘타", "무엇을타", "차편", "코스", "여정짜"].contains { z.contains($0) }
            if jigeumGot {
                // 지금 가시는 곳의 교통편을 물으시면 그곳으로 여정 계획, 아니면 그대로 아래로(남은 길 대답)
                if gyotongMal, let yy = y, let w = WichiEngine.shared.jigeum,
                   WichiEngine.geori(w.lat, w.lon, yy.mokjeok.lat, yy.mokjeok.lon) > 200,   // 2.504.0 (12-12 이사장님) 가까워도 차를 타실 수 있음 — 1200미터에서 200미터로
                   gyehoekJean(Jangso(ireum: yy.mokjeok.ireum, juso: yy.mokjeok.juso, lat: yy.mokjeok.lat, lon: yy.mokjeok.lon), dap, apMal: "") { return }
            } else if gz.count >= 2 && !MalHagi.geunyangMal(gz) {
                gilMureumTtae = Date()
                tMok = gq + " 가자"
                Girok.shared.namgi("gil_mureum", ["mok": String(gq.prefix(30))])
            } else if gyotongMal, let yy = y, let w = WichiEngine.shared.jigeum,
                      WichiEngine.geori(w.lat, w.lon, yy.mokjeok.lat, yy.mokjeok.lon) > 200 {
                Girok.shared.namgi("gil_mureum", ["mok": "", "yeojeong": String(yy.mokjeok.ireum.prefix(30))])
                if gyehoekJean(Jangso(ireum: yy.mokjeok.ireum, juso: yy.mokjeok.juso, lat: yy.mokjeok.lat, lon: yy.mokjeok.lon), dap, apMal: "") { return }
            }
        }

        // 6. 목적지 말을 떼어 보고, 가자는 말이 없으면 명령부터 살핌
        let (q0, gagiMal, roTtem) = sajeon.mokjeokMal(tMok)
        let tg = talgeotChatgi(alts)
        var q = MalHagi.talgeotTteokgi(q0)
        // 2.516.4 과제 13·14 「고속도로로」「올림픽대로 타고」「○○ 거쳐서」「다니던 길로」는 곳 이름이 아니라 길 고르기 — 떼어 차 길에 넘김
        let (q3, gy) = MalHagi.gilGoreumTteokgi(q)
        if gy != nil { q = q3; ChaMat.gilGoreum = gy; ChaMat.gilGoreumTtae = Date(); Girok.shared.namgi("gil_goreum", ["mal": gy!.mal, "q": String(q.prefix(20))]) }
        // "서울역까지 버스로 가자"처럼 한 번 더 뗌(두 자 넘는 것만)
        let (q2, g2, _) = sajeon.mokjeokMal(q)
        if g2 && MalSajeon.ttuk(q2).count >= 2 { q = q2 }
        // "지금 가는 길 알려 줘"처럼 떼고 나서 남는 것이 없으면 명령으로 봄
        // 2.504.0 (261212) 「드라이빙 모드로 가자」는 가는 곳이 아니라 명령
        if (!gagiMal || MalSajeon.ttuk(q).count <= 2 || z.contains("드라이빙") || z.contains("드라이브모드")) && myeongryeong(alts, z, tg, dap) { return }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) "그럼 가자", "어 가자" — 가자를 떼고 남은 것이 한 마디(맞장구)이거나 없으면 찾지 않고 이름을 여쭘
        let qz0 = MalSajeon.ttuk(q)
        if gagiMal && tg == nil && (qz0.isEmpty || MalHagi.geunyangMal(qz0)) {
            mureum = .mokjeok
            mureumTtae = Date()
            dap("가실 곳의 이름을 말씀해 주십시오.", true)
            return
        }
        // 6-1. 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」, 안드로이드 2.83.0과 같음) 길눈에 없는 기능(메일·전등·목록·요리법·주식 등)은
        //   곳 이름으로 찾지 않고 정직하게 말씀드림 — 되는 기능을 모두 살핀 뒤 맨 끝에서만 봄
        // 2.504.0 (이사장님 12-12 13시 25분 「제주도를 내일 갈 생각이야 비행기표 알아봐 줘」에 「아직 없는 기능」이라 답한 일) 표 찾기·예매는 이제 됨 —
        //   떠나는 곳이 빠졌으면 여쭙고 이어서 찾음. 기차는 코레일 전화로, 가실 곳도 없으면 말하는 법을 알려 드림
        if !gagiMal, EopneunGineung.galrae(z) == "표 예매" || ((z.contains("예매") || z.contains("예약")) && ["표", "기차", "비행기", "버스", "배편", "여객선", "항공"].contains(where: { z.contains($0) })) {
            pyoMureumHagi(t, z, dap)
            return
        }
        if !gagiMal, tg == nil, let m = MalHagi.ilsangMal(z) { Girok.shared.namgi("ilsang_mal", ["mal": z]); dap(m, false); return }   // 2.516.19
        if !gagiMal, let ep = EopneunGineung.dap(z) {
            Girok.shared.namgi("malhagi_eopneun", ["k": EopneunGineung.galrae(z) ?? "", "mal": String((alts.first ?? "").prefix(60))])
            dap(ep, false)
            return
        }

        // 7. 목적지 — 이름 끝의 로(종로·을지로)는 되살려 한 번 더 찾아봄
        var qB: String? = roTtem ? q + "로" : nil
        for p in ["으로", "까지", "에게", "한테", "로", "에"] where q.hasSuffix(p) && q.count > p.count + 1 {
            if p == "로" { qB = q }
            q = String(q.dropLast(p.count)).trimmingCharacters(in: .whitespaces)
            break
        }
        let mureunJung = (mureum == .mokjeok)
        if q.isEmpty {
            mureum = .mokjeok
            mureumTtae = Date()
            if let tg = tg { talgeotDaegi = tg }
            dap("\(ho), 어디로 가실까요?", true)
            return
        }
        // 2.60.0 (이사장님 승인 2026-10-09) 목적지가 정해진 뒤에는 어떤 말이 들려도 "목적지를 변경하실 건가요?"라고 먼저 여쭘.
        //   목적지가 없을 때도 "가자"라는 말 없이 이름만 들렸으면(대답으로 말씀하신 이름 포함) 한 번 여쭘
        let hwagin = !(gagiMal || tg != nil) || y != nil
        meonGaja = gagiMal && tg == nil; meonGajaTtae = Date()
        // 2.141.0 (261126) 가실 곳을 여쭌 뒤라도 묻는 말(뭐야·어떻게 돼·니가·버전 등)이면 말벗에게 — 11-26 새벽 한 번 못 찾은 뒤
        //   「니가 할 수 있는 게 뭐야」 같은 물음이 2분 동안 모두 곳 이름으로 찾아져 「찾지 못했습니다」만 나왔던 일
        let malbeotGa = !(gagiMal || tg != nil) && (!mureunJung || MalHagi.malbeotMal(t))
        let taltgeot = tg ?? talgeotDaegi
        // 2.502.0 (261206, 이사장님 승인 「그래」) 「약수역 3번 출구 버스 정거장」을 이름 찾기로 넘겨 가게 「간식 정거장」으로 길을 잡던 일 —
        //   버스 정류장·정거장을 말씀하시면 앞의 곳(역·출구·건물)을 찾아 그 둘레의 가장 가까운 버스 정류장으로 모심
        let qzB = MalSajeon.ttuk(q)
        if (qzB.hasSuffix("정류장") || qzB.hasSuffix("정거장") || qzB.contains("버스정류") || qzB.contains("버스정거")) && !qzB.contains("고속") && !qzB.contains("터미널") {
            var ap = q
            for w in ["버스 정거장", "버스 정류장", "버스정거장", "버스정류장", "정거장", "정류장", "버스", " 앞", "제일 가까운", "가장 가까운", "가까운", "근처", "주변", "둘레"] { ap = ap.replacingOccurrences(of: w, with: "") }   // 2.516.18 「가까운」을 곳 이름으로 찾던 일
            ap = ap.trimmingCharacters(in: .whitespaces)
            let tg0 = taltgeot
            Task {
                var gijun: (Double, Double)? = nil
                if !ap.isEmpty, let r = await MalHagi.jangsoChatgi(ap, nil).1, let f = r.first { gijun = (f.lat, f.lon) }
                if gijun == nil, let w = await MainActor.run(body: { WichiEngine.shared.jigeum }) { gijun = (w.lat, w.lon) }
                guard let g = gijun, let l = await Beoseu.gakkaun(g.0, g.1), let j = l.first else {
                    await MainActor.run { dap("그 둘레의 버스 정류장을 찾지 못했습니다. 다른 이름으로 말씀해 주십시오.", true) }
                    return
                }
                await MainActor.run {
                    Girok.shared.namgi("jeongryujang_chatgi", ["mal": q, "jr": j.ireum])
                    self.hubo = [Jangso(ireum: j.ireum + " 버스 정류장", juso: ap.isEmpty ? "" : ap + " 둘레", lat: j.lat, lon: j.lon)]
                    self.huboMal = ""; self.huboSedae &+= 1
                    self.huboI = 0
                    self.huboTalgeot = tg0
                    self.huboAnnae(dap, hwagin: true)
                }
            }
            return
        }
        // 즐겨찾기 먼저
        let favs = Jeulgyeo.shared.mokrok.sorted { $0.ireum.count > $1.ireum.count }
        for a in alts {
            let az = MalSajeon.ttuk(a)
            if let f = favs.first(where: { let fz = MalSajeon.ttuk($0.ireum); return !fz.isEmpty && az.contains(fz) }) {
                hubo = [f.jangso]
                huboMal = ""; huboSedae &+= 1
                huboI = 0
                huboTalgeot = taltgeot
                huboAnnae(dap, hwagin: hwagin)
                return
            }
        }
        // 2.516.4 과제 12 — 조금 다르게 말씀하셔도 즐겨찾기·다녀온 곳에서 찾아 「○○ 말씀이십니까」로 여쭘
        if MalSajeon.ttuk(q).count >= 2, !biseutanMak.contains(MalSajeon.ttuk(q)), let bs = Jeulgyeo.shared.biseutan(q) {
            let bj = bs.0, jg = bs.1
            Girok.shared.namgi("biseutan_got", ["mal": String(q.prefix(16)), "got": String(bj.ireum.prefix(16)), "jeulgyeo": jg])
            hubo = [bj]
            huboMal = ""; huboSedae &+= 1
            huboI = 0
            huboTalgeot = taltgeot
            biseutanQ = q; biseutanSedae = huboSedae
            huboAnnae(dap, hwagin: true)
            return
        }
        // 2.503.0 (261209, 이사장님 승인 「1」) 한 글자 말(「너」, 「넵」)은 곳 이름으로 찾지 않고 다시 여쭘 — 즐겨찾기(「집」)는 위에서 이미 봄
        //   (12-09 진주에서 「너」를 찾아 「너랑한컷」으로 여정을 시작한 일)
        if MalSajeon.ttuk(q).count <= 1 || ["여기", "여기는", "여기가", "지금", "지금은"].contains(MalSajeon.ttuk(q)) {   // 열셋째 과제 — 「여기는」만 들렸을 때 가게를 찾지 않음
            Girok.shared.namgi("hangeulja_an_chatgi", ["mal": String(q.prefix(4))])
            mureum = .mokjeok
            mureumTtae = Date()
            if let yy = y {
                dap("지금 \(yy.mokjeok.ireum)\(MalHagi.ro(yy.mokjeok.ireum)) 가는 중입니다. 다른 곳으로 바꾸시려면 그곳 이름을 말씀해 주십시오.", true)
            } else {
                dap("가실 곳의 이름을 말씀해 주십시오.", true)
            }
            return
        }
        // 2.516.9 (할일장 대클 3번, 이사장님 12-27 14시 31분 「1」) 곳 찾기와 말벗 묻기를 함께 — 곳이 아니면 이미 와 있는 말벗 대답을 바로
        //   (26일 말씀을 마치신 뒤 「명령이 아니다」까지 가운데값 3.2초, 말벗 대답까지 4.7초 걸리던 것)
        if malbeotGa, GineungPan.shared.kyeojim("malbeot"), !MalHagi.jangsoGateunMal(t), t.split(separator: " ").count >= 2, !(ieoMal && !malbeotDaehwaJung) { malbeotMiri(t) }   // 2.516.18 옆 사람 말은 서버로 미리 보내지 않음
        let qA = q
        let qB0 = qB
        Task {
            // 2.12.5 "제기역 2번 출구", "제기 전철역" → 지하철역 목록의 바른 이름(제기동역)으로
            let yk = await MalHagi.yeokBarojapgi(qA)
            let res: (String, [Jangso]?)
            if let y = yk { res = await MalHagi.jangsoChatgi(y, nil) } else { res = await MalHagi.jangsoChatgi(qA, qB0) }
            let (q, r) = res
            // 2.26.0 (대표님 지시) "약수역 5번 출구"를 못 찾으면 그 역의 가까운 다른 출구를 권함
            var daean: Jangso? = nil
            var rMatjum = r
            if let y = yk, let bn = MalHagi.chulguBeon(y) {
                if let i = (r ?? []).prefix(5).firstIndex(where: { MalHagi.chulguBeon($0.ireum) == bn }), var rr0 = r {
                    let a = rr0.remove(at: i); rr0.insert(a, at: 0); rMatjum = rr0   // 맞는 출구를 맨 앞으로
                } else {
                    let yeok = y.components(separatedBy: " ").first ?? y
                    let w = await MainActor.run { WichiEngine.shared.jigeum }
                    if let rs = await Chatgi.jangso(yeok + " 출구") {
                        let chulgu = rs.filter { MalHagi.chulguBeon($0.ireum) != nil && MalHagi.chulguBeon($0.ireum) != bn }
                        if let w = w {
                            daean = chulgu.min { WichiEngine.geori(w.lat, w.lon, $0.lat, $0.lon) < WichiEngine.geori(w.lat, w.lon, $1.lat, $1.lon) }
                        } else {
                            daean = chulgu.first
                        }
                    }
                }
            }
            let rFinal = rMatjum
            let daeanFinal = daean
            DispatchQueue.main.async {
                if let dn = daeanFinal, let y = yk, let bn = MalHagi.chulguBeon(dn.ireum) {
                    self.hubo = [dn]
                    self.chajeunNoki(dn)   // 열한째 과제
                    self.huboMal = ""; self.huboSedae &+= 1
                    self.huboI = 0
                    self.huboTalgeot = taltgeot
                    self.huboHwagin = true
                    self.mureum = .hubo
                    self.mureumTtae = Date()
                    Girok.shared.namgi("chulgu_daean", ["mal": String(y.prefix(30)), "daean": bn])
                    dap("네, \(y)\(MalHagi.eul(y)) 찾지 못했습니다. 가까운 \(bn)번 출구로 안내해 드릴까요?", true)
                    return
                }
                guard let r = rFinal else {
                    dap("찾는 중에 연결이 끊겼습니다. 통신을 확인하시고 다시 말씀해 주십시오.", false)
                    return
                }
                if r.isEmpty {
                    // 2.29.0 사전으로 못 알아들은 말은 폰 안 인공지능에게 한 번 풀어 달라고 함(8초 안에 거듭 묻지 않음)
                    if MalAI.sseulSuItda && Date().timeIntervalSince(self.aiTtae) > 8 {
                        self.aiTtae = Date()
                        Task {
                            let s = await MalAI.puri(t)
                            await MainActor.run {
                                if let s = s, MalSajeon.ttuk(s) != MalSajeon.ttuk(t) {
                                    Girok.shared.namgi("mal_ai", ["jeon": String(t.prefix(40)), "hu": String(s.prefix(40))])
                                    self.cheori([s], dap)
                                } else {
                                    Girok.shared.namgi("mal_ai", ["jeon": String(t.prefix(40)), "hu": ""])
                                    self.motChatgiDap(t, q, malbeotGa, dap)
                                }
                            }
                        }
                        return
                    }
                    self.motChatgiDap(t, q, malbeotGa, dap)
                    return
                }
                // 2.12.7 주소로 말씀하시면(동호로 7길 14) 그 건물 안 가게 이름(주전) 대신 주소를 이름으로(이사장님 승인 1)
                var rr = Array(r.prefix(3))
                if MalHagi.jusoMalinga(qA), let a = rr.first {
                    let jj = a.juso.isEmpty ? qA : a.juso
                    rr = [Jangso(ireum: MalHagi.jusoIreum(jj), juso: jj, lat: a.lat, lon: a.lon)]
                    Girok.shared.namgi("juso_mokjeok", ["mal": String(qA.prefix(30)), "ireum": String(a.ireum.prefix(20))])
                }
                // 2.502.0 (261207, 이사장님 승인 「1」) 지하철로 가는 중에 같은 곳을 다시 말씀하시면 길을 새로 시작하지 않고 지금 가는 형편을 알려 드림
                //   (12-07 시청역 3번 출구를 세 번 다시 정하실 때마다 지하철 판단이 지워지고 타는 역을 잘못 잡음)
                if let y = YeojeongEngine.shared.jigeum, y.jiha != nil, y.danggye == .taneunGotKkaji || y.danggye == .taneunJung,
                   let a = rr.first, WichiEngine.geori(a.lat, a.lon, y.mokjeok.lat, y.mokjeok.lon) < 150 {
                    Girok.shared.namgi("gateun_mokjeok", ["mok": String(y.mokjeok.ireum.prefix(20))])
                    dap("지금 \(y.mokjeok.ireum)\(MalHagi.ro(y.mokjeok.ireum)) 지하철로 가는 중입니다. " + JihacheolEngine.shared.hyeonhwang()
                        + " 열차를 타셨으면 이번 역 이름을 말씀해 주십시오.", false)
                    return
                }
                // 2.516.9 (할일장 대클 6번) 가는 중에 「국립 외교원이야」처럼 바로잡으시면 — 찾은 곳이 가는 곳에서 300미터 안이면 이름만 바로잡고 그대로 감
                //   (26일 19시 13분 바로잡아 주셨는데도 「국립괴교원까지 14킬로미터」라고 계속 말한 일)
                if let y = YeojeongEngine.shared.jigeum, let a = rr.first, MalSajeon.ttuk(a.ireum) != MalSajeon.ttuk(y.mokjeok.ireum),
                   WichiEngine.geori(a.lat, a.lon, y.mokjeok.lat, y.mokjeok.lon) < 300,
                   Jeulgyeo.geori(Array(MalSajeon.ttuk(a.ireum)), Array(MalSajeon.ttuk(y.mokjeok.ireum))) <= max(2, MalSajeon.ttuk(a.ireum).count / 3) {
                    let jeon = y.mokjeok.ireum
                    YeojeongEngine.shared.ireumBarojapgi(a.ireum)
                    let jeul = Jeulgyeo.shared.mokrok.contains { $0.ireum == jeon }
                    if jeul { self.ireumGochimDaegi = (jeon, a.ireum, Date()) }
                    dap("네, 가시는 곳 이름을 \(a.ireum)\(MalHagi.ro(a.ireum)) 바로잡았습니다. 같은 곳이라 길은 그대로 갑니다." + (jeul ? " 즐겨찾기에 담긴 \(jeon)도 \(a.ireum)\(MalHagi.ro(a.ireum)) 고칠까요?" : ""), jeul)
                    return
                }
                let qD = GotGoreugi.dadeum(qA)   // 열셋째 과제
                self.hubo = MalHagi.huboJeongni(rr, GotGoreugi.jongRyu(qD) ?? qD)   // 2.516.4 과제 16 교차로·정류장 같은 이름은 뒤로
                self.huboMal = qA
                self.huboI = 0
                self.huboTalgeot = taltgeot
                // 열셋째 과제 — 가까이에 꼭 같은 이름이 없으면 먼 곳으로 바로 안내하지 않고 알린 뒤 여쭘
                if let w = WichiEngine.shared.jigeum, let c = self.hubo.first, !MalHagi.jusoMalinga(qA), MalHagi.chulguBeon(qA) == nil,
                   WichiEngine.geori(w.lat, w.lon, c.lat, c.lon) > GotGoreugi.MEOLDA,
                   GotGoreugi.meonBiseut(c.ireum, WichiEngine.geori(w.lat, w.lon, c.lat, c.lon), qD) {
                    Girok.shared.namgi("got_meon_biseut", ["mal": String(qA.prefix(20)), "got": String(c.ireum.prefix(20))])
                    self.meonGaja = false
                    self.huboTalgeot = nil
                    self.gotApMal = "가까이에서는 \(qA)\(MalHagi.eul(qA)) 찾지 못했습니다. 비슷한 이름으로 "
                    self.huboAnnae(dap, hwagin: true)
                    return
                }
                self.huboAnnae(dap, hwagin: hwagin)
            }
        }
    }

    /// 2.516.18 곳 이름 없이 가까운 버스 정류장만 찾는 말인가 — 가까운 버스 정류장 찾아 줘, 주변 정류장 어디야, 버스 정거장 알려 줘
    static func jeongryuMalMan(_ t: String) -> Bool {
        var z = t.replacingOccurrences(of: " ", with: "")
        guard z.contains("정류장") || z.contains("정거장"), !["고속", "터미널", "기차", "시외"].contains(where: { z.contains($0) }) else { return false }
        for w in ["길눈아", "여기서", "이근처", "제일가까운", "가장가까운", "가까운", "가까이", "가장", "제일", "근처", "주변", "둘레", "내", "좀", "여기"] { z = z.replacingOccurrences(of: w, with: "") }
        for sf in ["어디에있어", "어디있어", "어디야", "어디", "찾아줘", "찾아봐", "찾아", "알려줘", "알려", "있어", "은", "는", "이", "가"] where z.hasSuffix(sf) && z.count > sf.count { z = String(z.dropLast(sf.count)); break }
        return ["버스정류장", "정류장", "버스정거장", "정거장", "버스타는곳"].contains(z)
    }

    /// 2.67.0 역 이름 없이 역만 찾는 말인가 — 전철역, 가까운 전철역, 지하철역 가자, 가까운 역 어디야
    ///   「지하철로 가자」처럼 탈것을 고르는 말은 아님(지하철·전철 뒤에 로가 붙으면 제외)
    static func yeokMalMan(_ t: String) -> Bool {
        var z = t.replacingOccurrences(of: " ", with: "")
        for w in ["여기서", "이근처", "가까운", "가장", "제일", "근처", "주변", "좀"] { z = z.replacingOccurrences(of: w, with: "") }
        var roPutim = false
        for sf in ["으로가자", "로가자", "에가자", "까지가자", "으로가줘", "로가줘", "가자", "가줘", "가고싶어", "찾아줘", "알려줘", "어디있어", "어디야", "어디", "으로", "로", "에", "까지", "은", "는"]
            where z.hasSuffix(sf) && z.count > sf.count {
            if sf.hasPrefix("로") || sf.hasPrefix("으로") { roPutim = true }
            z = String(z.dropLast(sf.count))
            break
        }
        if ["역", "전철역", "지하철역", "지하철타는곳", "전철타는곳"].contains(z) { return true }
        return !roPutim && ["전철", "지하철"].contains(z)
    }

    /// 2.12.7 도로명 주소나 지번 주소로 말씀하셨는가 — 동호로 7길 14, 동호로7길 14번지, 신당동 432-1
    static func jusoMalinga(_ q: String) -> Bool {
        let t = q.trimmingCharacters(in: .whitespaces)
        return t.range(of: "[가-힣0-9]+(로|길)\\s*[0-9]+(\\s*(번?길|가길))?\\s*[0-9-]*\\s*(번지|호)?\\s*$", options: .regularExpression) != nil
            && t.range(of: "[0-9]", options: .regularExpression) != nil
            || t.range(of: "[가-힣]+(동|리|가)\\s*[0-9]+(-[0-9]+)?\\s*(번지)?\\s*$", options: .regularExpression) != nil
    }

    /// 주소를 부를 이름으로 — "서울 중구 동호로7길 14" → "동호로7길 14"
    static func jusoIreum(_ juso: String) -> String {
        let t = juso.trimmingCharacters(in: .whitespaces)
        if let r = t.range(of: "[가-힣0-9]+(로|길)[0-9가-힣]*\\s*[0-9-]+.*$", options: .regularExpression) { return String(t[r]) }
        return t
    }

    /// 명령 — 하면 참
    /// 2.13.0 되짚어 나가기 — "길 기억해 줘"(들어갈 때), "되짚어 나가자"(나올 때). 하면 참
    /// 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」, 안드로이드 2.83.0과 같음) 따로 떼어 앞에서도 봄 —
    ///   「되짚어 나가자」가 가자는 말로 곳 찾기에, 「길 기억해 줘」가 즐겨찾기 담기(기억해 줘)로 새던 일
    private func doeMal(_ z: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        if z.contains("되짚") || z.contains("왔던길로나가") || z.contains("들어온길로나가") {
            let d = DoeEngine.shared
            if d.sangtae == .annae { dap("", false); d.jigeumMal() }
            else if d.gieokItda || d.sangtae == .gieok { dap("", false); d.doejipgi() }
            else { dap("기억해 둔 길이 없습니다. 들어가실 때 길 기억해 줘라고 말씀해 주십시오.", false) }
            return true
        }
        if z.contains("길기억") || z.contains("길을기억") || z.contains("길좀기억") {
            if z.contains("그만") || z.contains("멈춰") || z.contains("꺼") { dap("", false); DoeEngine.shared.gieokGeuman(); return true }
            dap("", false)
            DoeEngine.shared.gieokSijak()
            return true
        }
        return false
    }

    private func myeongryeong(_ alts: [String], _ z: String, _ tg: Talgeot?, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        let s = sajeon
        #if targetEnvironment(simulator)
        // 흉내 시험: 「시험 부저 N」(처음처럼 말을 다 붙임), 「둘째 부저 N」(세 번 들으신 뒤처럼 꼭 필요한 말만)
        let shB = ["낙상": "낙상 주의. 3시 쪽으로 비켜나셨습니다. 9시 방향으로 반 걸음 옮기십시오.", "건널목": "신호등 없는 건널목입니다. 멈추십시오. 차 소리를 잘 들으십시오. 건널목은 12시 방향으로 스무 걸음입니다.", "막다른길": "여기는 막다른 길입니다. 앞으로 길이 없습니다. 멈추십시오. 6시 방향으로 도십시오.", "고칠곳": "곧 이 점지도의 고칠 곳입니다. 아직 확인이 덜 된 자리이니 더 조심하십시오.", "끊김": "안내가 끊겼습니다. 멈추고 주변을 확인하십시오.", "내림": "약수역 정류장입니다. 여기서 내리십시오."]
        if z == "시험지역" {   // 우리나라를 0.04도 눈금으로 — 어느 시·군·구로 아는지
            DispatchQueue.global().async {
                var l: [String] = []
                for i in 0..<138 { for k in 0..<140 {
                    let la = 33.10 + Double(i) * 0.04, lo = 125.0 + Double(k) * 0.04
                    if let g = Gyeonggye.shared.chatgi(la, lo) { l.append("\(i),\(k),\(g.sido) \(g.sigungu.joined(separator: " "))") }
                    if l.count == 8 { NSLog("SIHUM 지역 " + l.joined(separator: ";")); l = [] }
                } }
                NSLog("SIHUM 지역 " + l.joined(separator: ";"))
                let a = Gyeonggye.shared.chatgi(37.514343, 126.937994)
                NSLog("SIHUM 노량진 \(a?.sido ?? "") \(a?.sigungu.joined(separator: " ") ?? "")")
            }
            dap("지역 시험입니다.", false); return true
        }
        if z.hasPrefix("시험음악") {   // 거는 음악만 — 아무에게도 걸지 않음
            GeoneunEumak.shared.sijak(z.contains("가족") ? .jiin : z.contains("해설") ? .haeseolsa : .haebong)
            SoriEngine.shared.mal("음악 시험입니다.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { GeoneunEumak.shared.meomchugi() }
            dap("", false); return true
        }
        if z.hasPrefix("시험부저") || z.hasPrefix("둘째부저"), let m = shB[String(z.dropFirst(4))] {
            for k in 0..<5 { UserDefaults.standard.set(z.hasPrefix("시험") ? 0 : 3, forKey: "gn.bujeo\(k)") }
            SoriEngine.shared.mal(m, .gyeonggo); dap("", false); return true
        }
        #endif
        // 2.513.0 부저만 울린 경고를 말로 — 「무슨 경고야」
        if z.count <= 16, z.contains("경고") || z.contains("부저") || z.contains("무슨소리"), ["무슨", "뭐", "무엇", "알려", "다시"].contains(where: { z.contains($0) }) { dap(SoriEngine.shared.gyeonggoMal(), false); return true }
        // 2.516.14 할일장 54 둘러보기·말로 찾은 곳 예약 — 「2번 예약해 줘」, 「약수식당 예약해 줘」
        if let g = YeyakDoumi.malEseo(z) { dap("", false); YeyakDoumi.sijak(g); return true }
        if let ym = YeonghwaDoumi.mal(z) { dap("", false); YeonghwaDoumi.sijak(ym.0, ym.1); return true }   // 2.516.14 할일장 57
        if let jy = YeyakDoumi.yeohaengMal(z) { dap("", false); YeyakDoumi.yeohaeng(jy); return true }   // 2.516.14 할일장 56
        if BogiNun.shared.malMyeong(z, dap) { return true }   // 2.511.0 카메라 눈 — 함께 보기
        if doeMal(z, dap) { return true }   // 2.118.0 즐겨찾기 담기(「기억해 줘」)보다 먼저
        // 2.128.0 (261109-I82, 이사장님 승인 2026-11-09 「1」) 찾는 글자로 길잡기 — 「105호 찾아 줘」「화장실 표지 찾아 줘」「7번 출구 표지 찾아 줘」
        if let c = GeulIlgi.chatneunMal(z) {
            dap("", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            GeulIlgi.shared.chatgiSijak(c.0, c.1)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.geulIlgi) }
            return true
        }
        let y = YeojeongEngine.shared.jigeum
        // 2.502.0 (261206, 이사장님 승인 2026-12-06 「1」) 역무원·공항·여객선터미널에 전화 — 「역무원에게 전화해 줘」「약수역에 전화해 줘」
        //   「김포공항에 전화해 줘」「목포 여객선터미널에 전화해 줘」. 묻고 답하기 4번(12-06 역무원에게 전화 걸기가 안 됩니다)
        if YeokJeonhwa.malInga(z) {
            guard GineungPan.shared.kyeojim("yeokmuwon") else { dap(GineungPan.kkeojinMal("yeokmuwon"), false); return true }   // 2.515.0 빌드 8
            let w = WichiEngine.shared.jigeum
            switch YeokJeonhwa.shared.chatgi(z, w.map { ($0.lat, $0.lon) }) {
            case .geolgi(let k, let mal):
                Girok.shared.namgi("yeok_jeonhwa_mureum", ["ireum": k.ireum])
                kolDaegi = k
                mureum = .kolHwagin
                mureumTtae = Date()
                dap(mal, true)
            case .malman(let mal):
                mureum = .eopseum
                dap(mal, false)
            }
            return true
        }
        // 2.6.0 음향신호기 — "신호기 울려 줘", "신호 알려 줘", "신호기 어디", "신호기 찾아 줘"
        if z.contains("신호기") || z.contains("신호알려") || z.contains("신호안내") || z.contains("신호등") {
            // 2.45.0 "주변에 신호기 있어?", "신호기 살펴 줘", "블루투스 신호기 있나" — 있는지와 블루투스로 울릴 수 있는지(이사장님 승인)
            if !(z.contains("어디") || z.contains("위치")) && (z.contains("있") || z.contains("주변") || z.contains("살펴") || z.contains("둘레") || z.contains("블루투스")) {
                dap("", false)
                SinhogiEngine.shared.juByeonSalpigi()
                return true
            }
            if z.contains("찾") {
                if let m = SinhogiEngine.shared.makimMal() { dap(m, false); return true }   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 블루투스를 쓸 수 없으면 켠다고 하지 않고 까닭만
                dap("음향신호기 찾기를 켭니다. 가까워질수록 소리가 빨라집니다. 그만이라고 하시면 멈춥니다.", false)
                SinhogiEngine.shared.chatgiKyeogi()
            } else {
                let cmd: UInt8 = (z.contains("어디") || z.contains("위치")) ? 1 : 2
                dap("", false)
                SinhogiEngine.shared.ulligi(cmd)
            }
            return true
        }
        // 2.13.0 기분과 날씨에 맞춰 음악 — "기분이 꿀꿀해", "잔잔한 음악 틀어 줘", "날씨에 맞게 틀어 줘"(이사장님 지시)
        if let g = BangsongEngine.gibunChatgi(z),
           g == .nalssi || ["음악", "노래", "틀어", "틀자", "들려", "추천", "곡", "기분"].contains(where: { z.contains($0) }),
           !["그만", "꺼", "끄기", "멈춰", "중지"].contains(where: { z.contains($0) }) {
            Task {
                let m = await BangsongEngine.shared.gibunTeulgi(g)
                DispatchQueue.main.async { dap(m, false) }
            }
            return true
        }
        // 2.13.0 날씨 — "날씨 어때", "오늘 날씨"(웹 길눈과 같은 자료)
        // 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」, 안드로이드 2.83.0과 같음) 웹 길눈의 날씨 묻기를 앱으로 — 내일·요일·이번 주·주말, 도시,
        //   비·우산·눈·기온·옷·바람·자외선·습도·미세먼지를 물으신 것부터(10-27 공개 자료 시험: 날씨 855문장 가운데 371개만 알아들음)
        let wt = alts.first ?? z
        if z.contains("날씨") || z.contains("미세먼지") || NalssiMal.mutneunInga(wt) {
            Task {
                let n = await Nalssi.shared.mureum(wt)
                DispatchQueue.main.async { dap(n.isEmpty ? "날씨를 받아 오지 못했습니다. 통신과 위치를 확인해 주십시오." : n, false) }
            }
            return true
        }
        if doeMal(z, dap) { return true }
        // 2.22.0 빛 알아보기(카메라 눈) — "불 켜져 있어", "빛 알려 줘", "밝은 쪽 찾아 줘"
        if z.contains("불켜") || z.contains("불꺼") || z.contains("빛알") || z.contains("빛찾") || z.contains("밝은쪽") || z.contains("창문어느") {
            // 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」) 「불 꺼 줘」처럼 시키는 말은 집안 전등 다루기(아직 없음)로 정직하게,
            //   「불 켜져 있어」처럼 묻는 말만 카메라 빛 알아보기로
            if EopneunGineung.galrae(z) == "집안 전등 켜고 끄기", let ep = EopneunGineung.dap(z) {
                Girok.shared.namgi("malhagi_eopneun", ["k": "jeondeung", "mal": String((alts.first ?? "").prefix(60))])
                dap(ep, false)
                return true
            }
            dap("빛 알아보기를 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.bit) }
            return true
        }
        // 2.21.0 지폐와 색깔 알아보기(카메라 눈) — "무슨 색이야", "색깔 알려 줘", "지폐 알려 줘", "얼마짜리야"
        if z.contains("무슨색") || z.contains("색깔") || z.contains("색알려") || z.contains("색이뭐") || z.contains("지폐") || z.contains("얼마짜리") || z.contains("무슨카드") || z.contains("어느카드") || z.contains("카드뭐") || z.contains("무슨신분증") {
            dap("지폐와 색깔 알아보기를 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.jipye) }
            return true
        }
        // 2.20.0 상품 바코드 읽기(카메라 눈) — "바코드 읽어 줘", "이 상품 뭐야", "무슨 상품이야"
        if z.contains("바코드") || z.contains("상품뭐") || z.contains("무슨상품") || z.contains("상품이름") || z.contains("상품읽") {
            dap("상품 바코드 읽기를 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.sangpum) }
            return true
        }
        // 2.23.0 인터넷 없이 한마디 설명(카메라 눈) — "이게 뭐야", "뭐가 보여", "한마디 설명"
        if z.contains("이게뭐") || z.contains("이거뭐") || z.contains("뭐가보여") || z.contains("무엇이보여") || z.contains("한마디설명") {
            dap("한마디 설명을 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.hanmadi) }
            return true
        }
        // 2.515.0 빌드 8 (이사장님 승인 2026-12-24) 앞 거리 재기(카메라 눈, 두 렌즈) — "앞에 얼마나 남았어", "앞 거리 재 줘"
        if z.contains("앞에얼마나") || z.contains("앞거리") || z.contains("앞에거리") || (z.contains("거리재") && !z.contains("남은")) {
            dap("앞 거리 재기를 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.apgeori) }
            return true
        }
        // 2.18.0 사람 감지(카메라 눈) — "사람 있어", "사람 감지", "앞에 사람"
        if z.contains("사람있") || z.contains("사람감지") || z.contains("앞에사람") || z.contains("사람찾") {
            dap("사람 감지를 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.saram) }
            return true
        }
        // 2.17.0 가리키고 말하기(카메라 눈) — "가리키는 거 읽어 줘", "가리킨 글자"
        if z.contains("가리키") || z.contains("가리킨") {
            dap("가리키고 말하기를 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.gariki) }
            return true
        }
        // 2.16.0 즉석 글자 읽기(카메라 눈)
        if z.contains("글자읽") || z.contains("글읽어") || z.contains("글씨읽") {
            dap("즉석 글자 읽기를 엽니다.", false)
            TabGil.shared.tab = 1
            DulreoGil.shared.path = NavigationPath()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.geulIlgi) }
            return true
        }
        // 2.15.0 문 찾기(카메라 눈)
        if z.contains("문찾") || z.contains("문어디") {
            dap("카메라로 문을 찾습니다.", false)
            TabGil.shared.tab = 0
            GilGil.shared.cheotHwamyeon()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.munChatgi) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { MunChatgi.shared.kyeogi("malhagi") }
            return true
        }
        // 2.14.0 말로 그린 길, 음성유도기와 승강기, 현장영상해설 받기
        if z.contains("말로그린") || z.contains("말로하는지도") || z.contains("말로하는길") {   // 2.134.0 「말로 하는 지도 찾아」도(11-23)
            // 2.141.0 (261126, 이사장님 「사무실에서 집으로 갔으면 자동으로 집에서 사무실이 되어야」) 끝까지 걸은 길이 있으면 그 되돌아가는 길을 바로 시작
            if !MalgilEngine.shared.geotneun, let (m, ogi) = MalgilEngine.shared.doraganeunGil() {
                dap("\(MalgilEngine.eodiseo(m, ogi: ogi)), 되돌아가는 말로 적은 나만의 길 안내를 시작합니다.", false)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { MalgilEngine.shared.sijak(m, ogi: ogi) }
                return true
            }
            dap("말로 적은 나만의 길을 엽니다.", false)
            TabGil.shared.tab = 0
            GilGil.shared.cheotHwamyeon()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.malgil) }
            return true
        }
        // 2.504.0 (261211 대클, 이사장님 12-11 14시 1분 「안되는 설명을 달아서 전화로 연결하는 것까지 하자」) 기차 예매 — 코레일이 자동 입력을 막아(12-11 시험, 「자동화된 요청으로 감지되어 차단」)
        //   왜 안 되는지 말씀드리고 코레일 대표전화 1588-7788(코레일 누리집·철도데이터포털 역사정보의 번호)로 겁니다
        if z.contains("예매"), ["기차", "케이티엑스", "ktx", "KTX", "열차", "무궁화", "새마을", "itx", "ITX"].contains(where: { z.contains($0) }) {
            Girok.shared.namgi("gicha_yemae_jeonhwa", [:])
            kolMutgi(KolBeonho(ireum: "코레일 대표전화", jeonhwa: "15887788", bigo: "기차 예매"), q: "코레일 누리집이 길눈 같은 도우미의 자동 입력을 막고 있어, 기차는 길눈이 예매 화면을 대신 채워 드릴 수 없습니다. 대신 코레일 대표전화 1588 7788로 예매하실 수 있습니다. 전화 예매는 코레일 회원만 됩니다. " + MalHagi.korailHoewon() + "연결되면 시각장애인이라고 먼저 말씀하시고, 날짜와 시각, 출발역과 도착역, 몇 명인지, 장애인 할인으로 해 달라고 말씀하십시오. 역에서 도움이 필요하시면 그것도 함께 청하십시오. 코레일 대표전화에 전화할까요?")
            return true
        }
        // 2.504.0 (이사장님 2026-12-11 15시 44분 「그래」) 비행기표 한꺼번에 찾기 — 「자리 있는 거 찾아 줘」, 결과 좁히기·더 듣기·「1번 예매해 줘」
        let hj = HanggongJosa.shared
        if !z.contains("에서"), (z.contains("자리") || z.contains("좌석") || z.contains("표") || z.contains("값") || z.contains("가격") || z.contains("싼") || z.contains("비교")),
           (z.contains("찾") || z.contains("비교") || z.contains("알려") || z.contains("있") || z.contains("뒤져")), !z.contains("예매"),
           let mc = YemaeDoumi.shared.majimakChatgi, mc.jong == "hanggong" {
            let hs = Array(Set(YemaeDoumi.shared.hanggongHoesa.values.flatMap { $0 }))
            dap("빈자리를 찾습니다.", false)   // 2.504.0 (261213-I110) 시작은 한마디만, 나머지는 진행 음향
            hj.sijak(chul: mc.chul, dochak: mc.dochak, nal: mc.nal, hoesa: hs) { m in MalHagi.shared.nujeunDap(m) }
            return true
        }
        if !hj.gyeolgwa.isEmpty, !z.contains("에서"), Date().timeIntervalSince(hj.gyeolgwaTtae) < 1800 {
            if z.contains("예매"), !z.contains("시"), let r = z.range(of: "[0-9]{1,2}번", options: .regularExpression), let n = Int(z[r].dropLast()) {
                guard n >= 1, n <= hj.boyeojun.count else { dap("\(n)번은 목록에 없습니다. 1번부터 \(hj.boyeojun.count)번 가운데 말씀해 주십시오.", false); return true }
                let x = hj.boyeojun[n - 1]
                dap("\(n)번, \(x.hoesa) \(HanggongJosa.siganMal(x.sigan)) 비행기입니다.", false)
                YemaeDoumi.shared.pyeonYeolgi(x)
                return true
            }
            if z.contains("더알려") || z.contains("더읽어") || z.contains("다음거") || z.contains("더들려") {
                dap(hj.ilgeunSu >= hj.boyeojun.count ? "다 읽어 드렸습니다. 전체 다시라고 하시면 처음부터 읽어 드립니다." : hj.ilgeum(meori: ""), false); return true
            }
            if z.contains("전체다시") || z.contains("처음부터") || z.contains("다시읽") {
                hj.boyeojun = hj.pyeonMan(hj.gyeolgwa); hj.ilgeunSu = 0; dap(hj.ilgeum(meori: ""), false); return true
            }
            let hoesaJul: [(String, String)] = [("대한항공", "대한항공"), ("아시아나", "대한항공"), ("대한", "대한항공"), ("제주항공", "제주항공"), ("진에어", "진에어"), ("트리니티", "트리니티항공"), ("티웨이", "트리니티항공"), ("에어부산", "에어부산"), ("에어서울", "에어서울"), ("이스타", "이스타항공"), ("파라타", "파라타항공")]
            let gol = hoesaJul.first { z.contains($0.0) }?.1
            let ojeon = z.contains("오전") || z.contains("아침")
            let ohu = z.contains("오후") || z.contains("저녁")
            var hando: Int? = nil
            if let r = z.range(of: "[0-9]+만원?(아래|이하|밑|안쪽|까지|안)", options: .regularExpression) { hando = Int(String(z[r].prefix { $0.isNumber })).map { $0 * 10000 } }
            let pyeonMal = ["만", "편", "거", "것", "비행기"].contains(where: { z.contains($0) })
            if !z.contains("예매"), (gol != nil && z.contains("만")) || ((ojeon || ohu) && pyeonMal) || hando != nil {
                hj.boyeojun = hj.pyeonMan(hj.gyeolgwa.filter { x in
                    let h = Int(x.sigan.prefix(2)) ?? 0
                    return (gol == nil || x.hoesa == gol!) && (!ojeon || h < 12) && (!ohu || h >= 12) && (hando == nil || x.won <= hando!)
                })
                hj.ilgeunSu = 0
                dap(hj.ilgeum(meori: ""), false); return true
            }
        }
        // 2.504.0 (261213-I109, 이사장님 승인) 버스·배·비행기를 찾은 뒤 20분 안에 시각만 말씀하셔도(「오전 10시」, 「10시 차」, 「여섯 시 거」) 그 차편 예매로,
        //   「몇 시에 있어」는 찾은 시각을 읽어 드림 — 12-13 「오전 10시」를 못 알아듣고 「오전 7시」를 곳 찾기로 받은 일
        if let mc = YemaeDoumi.shared.majimakChatgi, Date().timeIntervalSince(YemaeDoumi.shared.majimakTtae) < 1200, !z.contains("에서"),
           z.count <= 14, (z.contains("몇시") || z.contains("시간")), ["있", "알려", "뭐", "언제", "읽어", "말해"].contains(where: { z.contains($0) }) {
            let tal = mc.jong == "bae" ? "배" : (mc.jong == "hanggong" ? "비행기" : "차")
            if mc.sigan.isEmpty { dap("방금 찾은 \(tal) 가운데 빈자리가 있는 것이 없습니다. 다른 날짜로 다시 찾아 주십시오.", false); return true }
            let mok = mc.sigan.prefix(12).map { MalHagi.ojeonOhuMal($0) }.joined(separator: ", ")
            dap("\(mc.chul)에서 \(mc.dochak) 가는 빈자리 있는 \(tal)는 \(mc.sigan.count)대입니다. \(mok)\(mc.sigan.count > 12 ? " 등" : "")입니다. 예매하시려면 몇 시 \(tal)라고 말씀하십시오.", false)
            return true
        }
        let zy = MalHagi.yemaeSiganMal(z) ?? z
        // 2.504.0 (261210-I108, 이사장님 12-11 「예매하고 이용할 수 있게」) 「17시 차 예매해 줘」 — 방금 찾은 고속버스에서 그 시각 차편으로 예매 도우미를 엶
        if zy.contains("예매"), !zy.contains("에서"), let mc = YemaeDoumi.shared.majimakChatgi,
           let r = zy.range(of: "[0-9]{1,2}시([0-9]{1,2}분)?", options: .regularExpression) {
            let t = String(zy[r]); let hs = t.components(separatedBy: "시")
            var h = Int(hs[0]) ?? -1; let mi = Int(hs.count > 1 ? hs[1].replacingOccurrences(of: "분", with: "") : "") ?? -1
            if (zy.contains("오후") || zy.contains("저녁") || zy.contains("밤")) && h < 12 { h += 12 }
            if (zy.contains("오전") || zy.contains("새벽")) && h == 12 { h = 0 }
            var hubo = mc.sigan.filter { Int($0.prefix(2)) == h && (mi < 0 || Int($0.suffix(2)) == mi) }
            // 2.504.0 (261213-I109, 이사장님 승인) 「6시 차」, 「2시 표」처럼 오전·오후 없이 말씀하시면 그 시각이 없을 때 오후로(12-13 「6시 차 예매해 줘」에 없다고만 하던 일)
            if hubo.isEmpty, h < 12, !["오전", "새벽", "아침"].contains(where: { zy.contains($0) }) {
                let h2 = h + 12
                let hb2 = mc.sigan.filter { Int($0.prefix(2)) == h2 && (mi < 0 || Int($0.suffix(2)) == mi) }
                if !hb2.isEmpty { h = h2; hubo = hb2 }
            }
            let tal = mc.jong == "bae" ? "배" : (mc.jong == "hanggong" ? "비행기" : "차편")
            // 비행기는 항공사마다 누리집이 달라 그 시각 편의 항공사로 대본을 고름 — 대한항공·아시아나항공(대한항공으로 이관)은 대한항공 누리집, 제주항공은 제주항공 누리집
            var jongG = mc.jong
            var hoesaG = ""
            if mc.jong == "hanggong", let sg0 = hubo.first {
                let hh = YemaeDoumi.shared.hanggongHoesa[sg0] ?? []
                let doum = ["대한항공", "아시아나항공", "제주항공", "진에어", "티웨이항공", "트리니티항공", "에어부산", "에어서울", "이스타항공", "파라타항공", "플라이강원"]
                let gol = doum.first { hh.contains($0) && (zy.contains($0) || ($0 == "아시아나항공" && zy.contains("아시아나")) || ($0 == "이스타항공" && zy.contains("이스타")) || ($0 == "파라타항공" && zy.contains("파라타")) || ($0.hasPrefix("티웨이") || $0.hasPrefix("트리니티")) && (zy.contains("티웨이") || zy.contains("트리니티"))) } ?? doum.first { hh.contains($0) }
                guard let g = gol else {
                    dap("\(sg0) 비행기는 \(hh.joined(separator: ", ")) 편입니다. 길눈 예매 도우미는 지금 대한항공, 아시아나항공, 제주항공, 진에어, 트리니티항공(옛 티웨이항공), 에어부산, 에어서울, 이스타항공, 파라타항공 편만 됩니다. 그 항공사 누리집이나 전화로 예매하시고, 도와 드리는 항공사 편 시각을 말씀하시면 길눈이 도와 드립니다.", false)
                    return true
                }
                // 2.504.0 (261213-I116, 이사장님 12-13 18시 57분 「1」) 항공사별 누리집 대신 노랑풍선에서 그 항공사·시각 편을 찾아 비회원으로 예매
                jongG = "hanggong_yb"; hoesaG = g == "티웨이항공" ? "트리니티항공" : g
            }
            guard let sg = hubo.first else { dap("방금 찾은 \(tal)에 \(t) " + (mc.jong == "bae" ? "배가" : (mc.jong == "hanggong" ? "비행기가" : "빈자리 차편이")) + " 없습니다. 다른 시각을 말씀해 주십시오.", false); return true }
            // 2.516.20 버스·배는 예매 창이 같은 말을 하므로 겹쳐 말하지 않음 — 열리지 않는다고 한 뒤에 「예매 화면을 엽니다」가 나오던 일
            dap(jongG.hasPrefix("hanggong") ? "\(mc.chul)에서 \(mc.dochak) 가는 \(sg) \(tal) 예매 화면을 엽니다." : "", false)
            YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: mc.chulK, chul: mc.chul, dochakK: mc.dochakK, dochak: mc.dochak, nal: mc.nal, sigan: sg, jong: jongG, hoesa: hoesaG))
            return true
        }
        // 2.516.17 (할일장 대클 65·66, 이사장님 12-29 15시 30분 「그래」) 「신도림에서 서울역까지 지하철 몇 분 걸려」, 「서면에서 해운대까지 몇 정거장이야」
        //   서울은 서울교통공사 최단경로, 부산은 부산교통공사 역간 시간표로 서버 jihagil.php 가 셈(열쇠는 서버에만)
        if let jm = MalHagi.jihagilMul(z) {
            let (c, d) = jm
            dap("지하철 길을 알아보는 중입니다.", false)
            Task { @MainActor in
                var mal = "\(c)에서 \(d)까지 지하철 길을 지금 받지 못했습니다."
                for jy in ["seoul", "busan"] {
                    if let dd = try? await Tongsin.shared.getSae("jihagil.php", ["a": jy, "chul": c, "dochak": d]),
                       let o = try? JSONSerialization.jsonObject(with: dd) as? [String: Any], (o["ok"] as? Bool) == true, let m = o["mal"] as? String, !m.isEmpty {
                        mal = m; break
                    }
                }
                Girok.shared.namgi("jihagil_mureum", ["chul": c, "dochak": d])
                dap(mal, false)
            }
            return true
        }
        // 2.504.0 (261210-I108, 이사장님 12-11 1시 47분 「1」 — 예매 1단계 조회) 「내일 오후 2시 동서울에서 강릉 가는 고속버스 찾아 줘」
        //   나스 yemae.php 가 고속버스통합예매 노선조회를 대신 물어 빈자리 있는 차편 셋(시각·등급·빈자리·요금)을 말함. 로그인·결제는 하지 않음
        if (z.contains("고속버스") || z.contains("시외버스") || z.contains("비행기") || z.contains("항공편") || z.contains("항공권") || z.contains("여객선") || z.contains("배편") || z.contains("가는배")) && (z.contains("찾") || z.contains("예매") || z.contains("표") || z.contains("자리") || z.contains("알려") || z.contains("있")),
           case let zz = z.replacingOccurrences(of: "([0-9]{1,2}월[0-9]{1,2}일(에|날)?|오늘|내일|모레|오전|오후|저녁|아침|밤|[0-9]+시([0-9]+분)?(쯤|경)?(에)?)", with: "|", options: .regularExpression),
           let m = zz.range(of: "([가-힣]+?)에서([가-힣]+?)(가는|까지|행|으로|로)", options: .regularExpression) {
            let ss = String(zz[m])
            let chul = ss.components(separatedBy: "에서").first ?? ""
            var dochak = String(ss.components(separatedBy: "에서").dropFirst().joined(separator: "에서"))
            for x in ["가는", "까지", "행", "으로", "로"] where dochak.hasSuffix(x) { dochak = String(dochak.dropLast(x.count)); break }
            var il = 0
            if z.contains("모레") { il = 2 } else if z.contains("내일") { il = 1 }
            // 2.504.0 (이사장님 12-12 15시 19분 「1월 3일에 제주 갈 비행기표」) 「○월 ○일」 — 지난 날짜면 다음 해로
            if let dr = z.range(of: "([0-9]{1,2})월([0-9]{1,2})일", options: .regularExpression) {
                let ps = z[dr].replacingOccurrences(of: "일", with: "").components(separatedBy: "월")
                if ps.count == 2, let mo = Int(ps[0]), let da = Int(ps[1]), (1...12).contains(mo), (1...31).contains(da) {
                    let cal = Calendar.current; let onul = cal.startOfDay(for: Date())
                    var dc = DateComponents(); dc.year = cal.component(.year, from: onul); dc.month = mo; dc.day = da
                    // 2.504.0 (261213-I119) 「2027년 12월 19일」처럼 해를 말씀하셨으면 그 해로
                    var haeIsseum = false
                    if let yr = z.range(of: "20[0-9]{2}년", options: .regularExpression), let y = Int(z[yr].dropLast()) { dc.year = y; haeIsseum = true }
                    if var d = cal.date(from: dc) {
                        if d < onul && !haeIsseum { dc.year = dc.year! + 1; d = cal.date(from: dc) ?? d }
                        il = cal.dateComponents([.day], from: onul, to: d).day ?? il
                    }
                }
            }
            let nal = Calendar.current.date(byAdding: .day, value: il, to: Date()) ?? Date()
            let fm = DateFormatter(); fm.dateFormat = "yyyyMMdd"; fm.locale = Locale(identifier: "ko_KR")
            var si = ""
            if let r = z.range(of: "[0-9]{1,2}시", options: .regularExpression), var h = Int(z[r].dropLast()) {
                if (z.contains("오후") || z.contains("저녁") || z.contains("밤")) && h < 12 { h += 12 }
                si = String(h)
            } else if il == 0 {
                si = String(Calendar.current.component(.hour, from: Date()))
            }
            Task { @MainActor in
                // 시외버스라고 하시면 시외버스만, 고속버스인데 바로 잇는 노선이 없으면 시외버스로 한 번 더(12-11 2시 15분)
                var jong = (z.contains("비행기") || z.contains("항공편") || z.contains("항공권")) ? "hanggong" : ((z.contains("여객선") || z.contains("배편") || z.contains("가는배")) ? "bae" : (z.contains("시외버스") ? "siwoe" : "gosok"))
                var mal = "차편을 지금 받지 못했습니다."
                var hubo = false
                var chaeum = false
                // 2.504.0 (261213-I117, 12-13 16시 4분 시험 — 시외버스 찾기가 실패했는데 앞서 찾은 비행기 결과가 남아 「4시 예매해 줘」에 김포→김해 비행기 창이 열린 일) 새로 찾을 때 앞 결과를 지움
                YemaeDoumi.shared.majimakChatgi = nil
                YemaeDoumi.shared.hanggongHoesa = [:]
                var sido: Set<String> = []
                var bakkwo = ""
                // 2.504.0 (261213-I118) 같은 도시의 다른 터미널 — 묻고 답하기로 고른 곳이면 그 후보들, 아니면 서울경부·센트럴시티(같은 고속터미널 건물)
                let chul0 = chul
                var chulQ = chul
                var daean: [String] = Date().timeIntervalSince(self.chulDaeanTtae) < 60 ? self.chulDaean : []
                self.chulDaean = []
                for (a, b) in [("서울경부", "센트럴시티"), ("센트럴시티", "서울경부"), ("서울", "센트럴시티")] where chul == a && !daean.contains(b) { daean.append(b) }
                for _ in 0..<7 {
                    sido.insert(jong)
                    if let d = try? await Tongsin.shared.getSae("yemae.php", ["a": jong, "chul": chulQ, "dochak": dochak, "nal": fm.string(from: nal), "si": si]),
                       let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let mm = o["mal"] as? String, !mm.isEmpty {
                        mal = mm; hubo = o["hubo"] != nil
                        chaeum = (o["chaeum"] as? Bool) == true   // 2.504.0 (261217-I121) 서버가 예매 화면 채우기까지 된다고 할 때만 「예매해 줘」를 권함 — 안 되는 것을 된다고 말하지 않게
                        // 예매 도우미가 쓸 수 있게 고속버스 결과를 기억(「17시 차 예매해 줘」)
                        if jong == "gosok" || jong == "siwoe", let ck = o["chul_k"] as? String, let dk = o["dochak_k"] as? String {
                            let sg = ((o["chapyeon"] as? [[String: Any]]) ?? []).filter { ($0["maejin"] as? Bool) != true && (($0["jansuk"] as? Int) ?? 1) > 0 }.compactMap { $0["sigan"] as? String }
                            YemaeDoumi.shared.majimakChatgi = (ck, (o["chul"] as? String) ?? chul, dk, (o["dochak"] as? String) ?? dochak, (o["nal"] as? String) ?? fm.string(from: nal), sg, jong)
                        }
                        // 비행기도 예매 도우미로(대한항공 편, 12-11 9시)
                        if jong == "hanggong" {
                            var hs: [String: [String]] = [:]; var sg: [String] = []
                            for x in (o["pyeon"] as? [[String: Any]]) ?? [] {
                                guard let t = x["chul"] as? String, t.count == 5 else { continue }
                                if hs[t] == nil { sg.append(t) }
                                hs[t, default: []].append((x["hoesa"] as? String) ?? "")
                            }
                            YemaeDoumi.shared.hanggongHoesa = hs
                            YemaeDoumi.shared.majimakChatgi = ("", (o["chul"] as? String) ?? chul, "", (o["dochak"] as? String) ?? dochak, (o["nal"] as? String) ?? fm.string(from: nal), sg, "hanggong")
                        }
                        // 여객선도 예매 도우미로(12-11 9시 「항공기와 여객선은 언제할래」) — 「7시 50분 배 예매해 줘」
                        if jong == "bae" {
                            let sg = ((o["pyeon"] as? [[String: Any]]) ?? []).compactMap { $0["ttae"] as? String }.filter { $0.count == 4 }.map { String($0.prefix(2)) + ":" + String($0.suffix(2)) }
                            YemaeDoumi.shared.majimakChatgi = ("", (o["chul"] as? String) ?? chul, "", (o["dochak"] as? String) ?? dochak, fm.string(from: nal), sg, "bae")
                        }
                    }
                    // 2.504.0 (261213-I118) 고른 터미널에 그 노선이 없으면 같은 도시의 다른 터미널로 먼저 더 찾음 — 서울경부→광주(호남선은 센트럴시티), 서울남부→부산(고속은 서울경부)
                    if (jong == "gosok" || jong == "siwoe") && YemaeDoumi.shared.majimakChatgi == nil && (mal.contains("노선이 없습니다") || mal.contains("출발 터미널을 찾지 못했습니다")) && !daean.isEmpty {
                        let w = daean.removeFirst()
                        bakkwo = "\(chul0)에는 \(dochak) 가는 \(jong == "gosok" ? "고속버스" : "시외버스")가 없어 \(w)에서 찾았습니다. "
                        chulQ = w
                        continue
                    }
                    if jong == "gosok" && mal.contains("바로 잇는 고속버스 노선이 없습니다") && !sido.contains("siwoe") { jong = "siwoe"; chulQ = chul0; bakkwo = ""; continue }
                    // 2.504.0 (261213-I117) 시외버스로 터미널·차편을 찾지 못하면 고속버스로 한 번 더(12-13 수원→센트럴시티 「시외버스 도착 터미널을 찾지 못했습니다」)
                    if jong == "siwoe" && !sido.contains("gosok") && YemaeDoumi.shared.majimakChatgi == nil && mal.contains("찾지 못했습니다") { bakkwo = "시외버스로는 찾지 못해 고속버스로 찾았습니다. "; jong = "gosok"; continue }
                    break
                }
                Girok.shared.namgi("yemae_" + jong, ["chul": chul, "dochak": dochak, "il": String(il)])
                // 2.504.0 (이사장님 12-11 15시 44분) 「비행기표 있는지」·「자리」·「값」을 물으시면 항공사마다 남은 자리와 값을 한꺼번에 알아봄
                if jong == "hanggong", !hubo, !YemaeDoumi.shared.hanggongHoesa.isEmpty, let mc = YemaeDoumi.shared.majimakChatgi,
                   ["표", "자리", "좌석", "값", "가격", "싼", "비교", "항공권"].contains(where: { z.contains($0) }) {
                    let hs = Array(Set(YemaeDoumi.shared.hanggongHoesa.values.flatMap { $0 }))
                    // 2.504.0 (261213-I110, 이사장님 12-13) 시작은 「빈자리를 찾습니다」 한마디만 — 항공사 이름·걸리는 시간은 말하지 않고 진행 음향으로
                    dap("빈자리를 찾습니다.", false)
                    HanggongJosa.shared.sijak(chul: mc.chul, dochak: mc.dochak, nal: mc.nal, hoesa: hs) { m in MalHagi.shared.nujeunDap(m) }
                    return
                }
                if !bakkwo.isEmpty && YemaeDoumi.shared.majimakChatgi != nil { mal = bakkwo + mal }
                // 2.504.0 (261213-I118) 버스 차편을 끝내 찾지 못함 — 「몇 시 차 예매해 줘」에 처음부터 다시 묻지 않게 때를 적어 둠
                if (jong == "gosok" || jong == "siwoe") && YemaeDoumi.shared.majimakChatgi == nil && !hubo { self.pyoSilpaeTtae = Date() }
                // 2.516.17 (할일장 대클 64) 예매 누리집 운항표에 없는 배는 국토교통부 국내선박운항정보(서버 bae.php)로 다시 찾음
                if jong == "bae", !hubo, YemaeDoumi.shared.majimakChatgi?.sigan.isEmpty ?? true,
                   let dd = try? await Tongsin.shared.getSae("bae.php", ["a": "unhang", "chul": chul, "dochak": dochak, "nal": fm.string(from: nal)]),
                   let o = try? JSONSerialization.jsonObject(with: dd) as? [String: Any], let bb = o["bae"] as? [Any], !bb.isEmpty, let bm = o["mal"] as? String {
                    dap(bm + " 국토교통부 운항 정보로 찾았습니다. 이 배들은 길눈 예매 도우미가 채워 드릴 수 없을 수 있어, 예매는 선사나 터미널에 확인하십시오.", false)
                    return
                }
                var beonhoKkori = ""   // 2.516.21 번호로 고르시게
                if chaeum, !hubo, jong != "hanggong", let mc = YemaeDoumi.shared.majimakChatgi, !mc.sigan.isEmpty {
                    let bm = MalHagi.beonhoMal(mal, mc.sigan, Int(si) ?? 0)
                    self.siganSunseo = bm?.l ?? []; self.siganIlgeun = bm?.k ?? 0
                    if let b = bm { mal = b.mal }
                    self.siganPan(mc.chul, mc.dochak, mc.sigan, jong)
                    beonhoKkori = " 예매하시려면 번호로 말씀해 주십시오." + ((bm?.k ?? 0) < min(40, mc.sigan.count) ? " 더 들으시려면 다음이라고 말씀해 주십시오." : "") + (jong == "bae" ? " 길눈이 가보고싶은섬 예매 화면을 열어 배편과 객실까지 채워 드립니다." : " 길눈이 예매 화면을 열어 자리까지 채워 드립니다.")
                    if jong == "bae", il < 1 { beonhoKkori = "" }   // 오늘 배는 인터넷 예매가 되지 않는다는 말 그대로
                }
                dap(mal + (!beonhoKkori.isEmpty ? beonhoKkori : !hubo && !chaeum ? "" : hubo ? " 터미널 이름을 넣어 다시 말씀해 주십시오." : (jong == "gosok" ? " 예매하시려면 몇 시 차 예매해 줘라고 말씀하십시오. 길눈이 예매 화면을 열어 자리까지 채워 드립니다." : (jong == "siwoe" ? " 예매하시려면 몇 시 차 예매해 줘라고 말씀하십시오. 길눈이 예매 화면을 열어 자리까지 채워 드립니다." : (jong == "hanggong" ? " 몇 시 비행기 예매해 줘라고 말씀하시면 길눈이 여행사 노랑풍선 예매 화면을 열어 그 편을 골라 비회원 예약으로 넘어갑니다. 같은 시각에 여러 항공사가 있으면 6시 25분 제주항공 예매해 줘처럼 항공사 이름을 넣으십시오. 항공사마다 남은 자리와 값을 한꺼번에 비교하시려면 자리 있는 거 찾아 줘라고 말씀하십시오." : (il < 1 ? " 여객선 인터넷 예매는 출항 1일 전까지라, 오늘 배는 터미널 창구나 선사 전화로 하십시오. 내일 배부터는 날짜를 넣어 다시 찾으시면 길눈이 예매까지 도와 드립니다." : ((YemaeDoumi.shared.majimakChatgi?.sigan.isEmpty ?? true) ? " 배 운항 정보는 4~5일 뒤까지만 나와서, 그보다 먼 날이거나 운항 정보에 없는 노선일 수 있습니다. 예매 누리집에서 그날 배를 직접 찾아보시려면 배 예매해 줘라고 말씀하십시오." : " 예매하시려면 몇 시 배 예매해 줘라고 말씀하십시오. 길눈이 가보고싶은섬 예매 화면을 열어 배편과 객실까지 채워 드립니다.")))))), YemaeDoumi.shared.majimakChatgi != nil && !hubo)   // 2.504.0 (261213-I119) 「몇 시 것을 예매해 줘」를 여쭌 뒤 귀를 닫던 일 — 찾은 것이 있으면 이어 들음
            }
            return true
        }
        // 2.504.0 (261210-I108, 이사장님 12-11 0시 52분 「기능 넣기 계속하자」) 「서면역 편의시설」 — 부산 도시철도 역의 엘리베이터·에스컬레이터·유도로·장애인 화장실, 서울교통공사 1~8호선 역의 장애인 화장실 자리·도우미 전화·수어 영상전화기(나스 yeokpyeonui.php)
        if z.contains("편의시설"), let rr = z.range(of: "[가-힣]{1,8}역", options: .regularExpression) {
            var yeok = String(String(z[rr]).dropLast())
            if yeok.hasPrefix("부산") && yeok.count > 3 { yeok = String(yeok.dropFirst(2)) }
            Task { @MainActor in
                var mal = ""
                if let d = try? await Tongsin.shared.getSae("yeokpyeonui.php", ["yeok": yeok]),
                   let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (o["ok"] as? Bool) == true {
                    mal = (o["chatum"] as? Bool) == true ? ((o["mal"] as? String) ?? "") : "\(yeok)역 편의시설 자료를 찾지 못했습니다. 지금은 부산 도시철도와 서울교통공사 1호선부터 8호선 역이 있습니다."
                }
                Girok.shared.namgi("yeokpyeonui", ["yeok": yeok, "chatum": (mal.hasPrefix("부산") || mal.hasPrefix("서울")) ? "1" : "0"])
                dap(mal.isEmpty ? "역 편의시설 자료를 지금 받지 못했습니다." : mal, false)
            }
            return true
        }
        if z.contains("음성유도기") || z.contains("유도기") || z.contains("승강기") || (z.contains("엘리베이터") && (z.contains("역") || z.contains("어디"))) {
            dap("가까운 역의 음성유도기와 승강기를 찾습니다.", false)
            TabGil.shared.tab = 0
            GilGil.shared.cheotHwamyeon()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.yudo) }
            return true
        }
        // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 잘못 걸리는 화상통화가 더 나쁨 — 「지금 현장영상해설을 받고 싶다」는 말만 요청, 코스·파견 말은 여기서 빼고 다른 처리로 넘김
        if (z.contains("현장영상해설") || z.contains("현장해설") || z.contains("해설받")) && !z.contains("코스") && !z.contains("파견") {
            // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 현장영상해설 받기 화면은 둘러보기에서 감춤 —
            //   「해설사 요청해 줘」와 똑같이 영상통화서비스로 현장영상해설사에게 요청하고 영상통화서비스 화면을 엶
            return gingeupJikjeop("해설", "", dap)
        }
        // 2.13.0 QR 찾기 — "QR 찾아 줘", "큐알"
        if z.lowercased().contains("qr") || z.contains("큐알") || z.contains("큐아르") {
            dap("QR 찾기를 엽니다.", false)
            TabGil.shared.tab = 0
            GilGil.shared.cheotHwamyeon()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.qr) }
            return true
        }
        // 2.13.0 배리어프리방송국은 앞으로 따로 앱으로 키우기로 함(이사장님 결정) — 길눈에서는 모르는 척하지 않고 그렇다고 말씀드림
        if z.contains("배프") || z.contains("배리어프리") {
            dap("죄송합니다. 배리어프리방송국은 앞으로 따로 앱으로 만들 예정이라 길눈에는 들어 있지 않습니다.", false)
            return true
        }
        if s.itda(alts, "doumal") {
            dap(MalHagi.doumalMal, false)
            return true
        }
        if s.itda(alts, "dasi") && z.count <= 10 && MalgilEngine.shared.geotneun {   // 2.14.0 말로 그린 길을 걷는 중이면 그 안내를
            dap("", false)
            MalgilEngine.shared.dasiDeutgi()
            return true
        }
        // 2.504.0 (이사장님 12-12 13시 28분 「다시 해줘」·「부산 가는 길 다시 설명해줘」·「설명 하던거 마저 해야지」를 못 알아들은 일) 다시·마저 말도 앞 말을 다시
        if (s.itda(alts, "dasi") && z.count <= 10) || (z.count <= 18 && ["다시해", "다시설명", "다시말", "다시알려", "다시들려", "다시읽", "마저해", "마저말", "마저설명", "하던거마저", "하던말"].contains(where: { z.contains($0) }) && !z.contains("찾아") && !z.contains("틀어")) {
            dap(ijeonMal.isEmpty ? "다시 들려 드릴 말이 없습니다." : ijeonMal, false)
            return true
        }
        if s.itda(alts, "cheoeum") && z.count <= 8 {
            mok = nil
            talgeotDaegi = nil
            mureum = .mokjeok
            mureumTtae = Date()
            dap("처음부터 하겠습니다. \(ho), 어디로 가실까요?", true)
            return true
        }
        if s.itda(alts, "kol_beonho") {
            let l = s.kolDeul().map { "\($0.ireum) \(MalSajeon.beonhoMal($0.jeonhwa))" }
            if l.isEmpty { dap(s.kolJiyeokMal(), false); return true }
            dap(s.kolJiyeokMal() + " 콜 번호입니다. " + l.joined(separator: ". ") + ".", false)
            return true
        }
        // 2.134.0 (261123) 「차 불렀어」·「차 기다리는 중」·「차 타면 알려 줄게」를 알아듣지 못하던 일(11-23 14시 58분, 15시 36분)
        if MalHagi.chaGidarimMal(z) && kolJong(alts) == nil {
            mureum = .eopseum
            dap(MalHagi.chaGidarimDap(y?.mokjeok.ireum), false)
            return true
        }
        if let jong = kolJong(alts) {
            // 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산) "복지 콜 기다리는 중"을 부르라는 말로 알아듣고 한 번 더 걸던 일 —
            //   부르는 말(전화·불러·걸어·연결·호출)이 있을 때만 여쭙고, 없으면 형편만 알려 드림. 걸기 전에는 늘 한 번 여쭘
            kolHwaginMutgi(jong: jong, k: nil, bureum: MalHagi.kolBureumMal(alts), dap)
            return true
        }
        // 2.39.0 지역 콜 이름(두리발, 나드리콜, 새빛콜 등)으로 부르기 — 목적지 이름과 헷갈리지 않게 콜·전화·불러가 함께 있을 때만
        if alts.contains(where: { $0.contains("콜") || $0.contains("전화") || $0.contains("불러") }), let k = s.kolIreumChatgi(alts) {
            kolHwaginMutgi(jong: nil, k: k, bureum: MalHagi.kolBureumMal(alts), dap)
            return true
        }
        // 2.515.0 빌드 6 (261223-I143) 「엘베 내렸어」도 같음 — 걷는 안내나 역으로 가는 안내를 끊지 않음
        if s.itda(alts, "naerim"), MalHagi.seunggangiMal(z), !MalHagi.mureumMal(z), y?.danggye != .taneunJung {
            dap(y == nil ? "네, 알겠습니다." : "네, 알겠습니다. 하던 안내를 그대로 계속합니다.", false)
            return true
        }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「나왔어」 갈래는 말 전체이거나 짧은 말의 끝일 때만 내림(「소리가 안 나왔어」는 내림 아님)
        // 2.503.0 (261207) 「서울역 하차 시 어느 방향으로 나가」처럼 묻는 말이면 「내렸다」로 보지 않음(그 말로 4.9킬로미터 걷기가 시작된 일)
        if !MalHagi.mureumMal(z) && (s.itda(alts, "naerim") || MalSajeon.naoatdaMal(alts)) {
            // 2.516.17 (할일장 대클 15번) 달리는 중이면 택시 요금도 끝내지 않고 한 번 더 여쭘
            if let yy = y, yy.danggye == .taneunJung || yy.danggye == .taneunGotKkaji, AnnaeEngine.shared.naerimHwaginPillyo(malRo: true) { dap("", false); return true }
            // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」) 택시 요금을 세던 중이면 다 센 요금을 말씀드림
            let yo = TaxiMiteo.shared.kkeut(jadong: true)
            if let yy = y, yy.danggye == .taneunJung || yy.danggye == .taneunGotKkaji {
                dap(yo, false)
                AnnaeEngine.shared.naeryeotda()
                GilGil.shared.cheotHwamyeon()
            } else {
                dap(yo.isEmpty ? "지금 타고 가시는 여정이 없습니다. 가실 곳을 말씀해 주시면 안내하겠습니다." : yo, false)
            }
            return true
        }
        // 2.90.0 (261017-I44, 이사장님 승인 2026-10-17) 「탈것 바꿔」·「탈것 목록」 — 첫 화면의 탈것 목록을 펼침
        let zt = z.replacingOccurrences(of: " ", with: "")
        if zt.contains("탈것") && (zt.contains("바꿔") || zt.contains("바꾸") || zt.contains("목록") || zt.contains("고를") || zt.contains("골라")) {
            if let yy = y, yy.danggye == .taneunJung || yy.danggye == .namEunGil || (yy.jiha != nil && yy.danggye == .taneunGotKkaji) {
                YeojeongEngine.shared.talgeotMokrokPyeolgi(jadong: false)
                TabGil.shared.tab = 0
                GilGil.shared.cheotHwamyeon()
                let tn = Annae.talgeotIreum(yy.talgeot)
                let al = (yy.danggye == .namEunGil || yy.talgeot == .georeum) ? "걷고 계신 것으로" : "\(tn)\(Annae.eulReul(tn)) 타고 계신 것으로"
                dap("탈것 목록을 펼쳤습니다. 지금은 \(al) 알고 있습니다. 첫 화면 맨 위 단추 아래에서 고르시거나, 기차 탔어처럼 말씀해 주십시오.", false)
            } else {
                dap("지금 가시는 여정이 없습니다. 가실 곳을 말씀해 주시면 안내하겠습니다.", false)
            }
            return true
        }
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 12-23 10시 46분 「엘베 탔어」를 차에 타신 것으로 알고 걷는 안내를 차 안 안내로 바꾼 일 —
        //   엘리베이터·에스컬레이터는 걷는 길의 하나. 차·버스 안내 중에 말씀하시면 이미 내려 걸으시는 것으로 봄
        if s.itda(alts, "tatda"), MalHagi.seunggangiMal(z), !MalHagi.mureumMal(z) {
            Girok.shared.namgi("seunggangi_tatda", ["danggye": y == nil ? "eopseum" : "\(y!.danggye)"])
            if let yy = y, yy.danggye == .taneunJung, yy.talgeot == .cha || yy.talgeot == .beoseu {
                dap("", false)
                if AnnaeEngine.shared.naerimHwaginPillyo(malRo: true) { return true }   // 2.516.17 달리는 중이면 한 번 더 여쭘
                AnnaeEngine.shared.naeryeotda(mal: "차에서 내려 걸으시는 것으로 알겠습니다. 점지도가 있는지 확인해 드리겠습니다.")
            } else {
                dap(y == nil ? "네, 알겠습니다." : "네, 알겠습니다. 하던 안내를 그대로 계속합니다.", false)
            }
            return true
        }
        if s.itda(alts, "tatda") {
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「차에 탔어」「택시 탔어」는 여정에 지하철 길이 있어도 늘 차 안 안내로.
            //   지하철 역 알림은 「지하철 탔어」「열차 탔어」「전철 탔어」라고 하실 때만
            // 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 「6호선 탔어」도 지하철로 — 예전에는 호선을 몰라 차 안 안내로 넘어갔음
            let hoMal = MalHagi.hoseonMal(z)
            if let h = hoMal { JihacheolEngine.shared.hoseonHint = h }
            let jihaMal = z.contains("지하철") || z.contains("열차") || z.contains("전철") || hoMal != nil
                || ["신분당", "경의중앙", "공항철도", "수인분당", "경춘선", "우이신설", "신림선", "김포골드", "서해선"].contains(where: { z.contains($0) })
            // 열셋째 과제 — 「여기는 고속터미널역이야」라고 알려 주신 자리나 땅속에서 「탔어」만 하시면 지하철(버스를 기다리시던 중이면 버스)
            let yeokEseo = (TalgeotGamji.shared.jiha || WichiEngine.shared.jigeum?.sonJari == true) && !z.contains("차") && !z.contains("택시") && !z.contains("버스") && y?.beoseu == nil
            let jihaRo = jihaMal || yeokEseo
            let beoseuMal = !jihaMal && z.contains("버스") && !z.contains("고속버스")
            let chaMal = !jihaMal && !beoseuMal && (z.contains("차") || z.contains("택시"))
            // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」) 「택시 탔어」 — 드라이빙 모드면 택시 요금을 세기 시작(시간거리병산제·심야 할증)
            if chaMal && z.contains("택시") && Seoljeong.shared.deuraibingDoem { TaxiMiteo.shared.sijak() }
            if let yy = y {
                dap("", false)
                if jihaRo {
                    if yy.jiha != nil { JihacheolEngine.shared.tatda(jadong: false) } else { AnnaeEngine.shared.talgeotBarojapgi(.jihacheol) }
                } else if beoseuMal || (!chaMal && yy.beoseu != nil) {
                    if yy.beoseu != nil { AnnaeEngine.shared.beoseuTatda() } else { AnnaeEngine.shared.talgeotBarojapgi(.beoseu); BeoseuTagi.shared.tanHu() }
                } else {
                    AnnaeEngine.shared.chaTatda()
                }
                GilGil.shared.cheotHwamyeon()
            } else if let m = mokSaengsaeng {   // 2.61.0 여정이 없으면 3분 안에 정한 곳만(끝난 여정의 옛 목적지로 가지 않게)
                chajeunMureumBiugi()   // 열한째 과제 — 여쭙던 말을 거두고 그곳으로
                dap("", false)
                if jihaRo {
                    YeojeongEngine.shared.jeonghagi(Mokjeok(ireum: m.ireum, lat: m.lat, lon: m.lon, juso: m.juso))
                    AnnaeEngine.shared.talgeotBarojapgi(.jihacheol)
                } else { AnnaeEngine.shared.chaTagi(m) }
                GilGil.shared.cheotHwamyeon()
            } else {
                talgeotDaegi = .cha
                mureum = .mokjeok
                mureumTtae = Date()
                dap("차 안 안내를 하겠습니다. \(ho), 어디로 가십니까?", true)
            }
            return true
        }
        // 2.134.0 (261123) 「드라이빙 모드 켜 줘」, 「드라이빙 모드 꺼 줘」
        // 2.504.0 (261212, 이사장님 승인 「1」) 12-12 19시 37분 「드라이빙 모드」·「드라이빙 모드로 가자」를 알아듣지 못하고 곳 이름으로 찾던 일 —
        //   「켜」·「꺼」가 없어도 드라이빙 모드 말이면 켬. 「켜져 있어?」처럼 물으시면 지금 켜졌는지 꺼졌는지 말씀드림
        if (z.contains("드라이빙") || z.contains("드라이브모드")) && z.count <= 16 {
            guard GineungPan.shared.kyeojim("deuraibing") else { dap(GineungPan.kkeojinMal("deuraibing"), false); return true }   // 2.515.0 빌드 8
            if z.contains("켜져") || z.contains("꺼져") || z.contains("켜졌") || z.contains("꺼졌") || z.contains("상태") {
                let jigeum = Seoljeong.shared.deuraibing
                Girok.shared.namgi("deuraibing_mureum", ["on": jigeum])
                dap(jigeum ? "드라이빙 모드는 지금 켜져 있습니다. 끄시려면 드라이빙 모드 꺼 줘라고 말씀하십시오."
                           : "드라이빙 모드는 지금 꺼져 있습니다. 켜시려면 드라이빙 모드 켜 줘라고 말씀하십시오.", false)
                return true
            }
            let on = !(z.contains("꺼") || z.contains("끄") || z.contains("그만") || z.contains("해제"))
            Seoljeong.shared.deuraibing = on
            Girok.shared.namgi("deuraibing_kyeogi", ["on": on])
            dap(on ? "드라이빙 모드를 켭니다. 차로 가는 길 안내가 시작되면 지나는 큰길과 다리, 걸리는 시간을 미리 들려 드리고, 더 빠르거나 짧은 길이 있으면 함께 알려 드립니다."
                   : "드라이빙 모드를 끕니다. 길 미리 들려 줘, 다른 길 알려 줘라고 말씀하시면 언제든 들려 드립니다.", false)
            return true
        }
        // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」) 드라이빙 모드 더하기 — 속도, 다음 휴게소·졸음쉼터, 택시 요금
        if Deuraibing.sokdoMal(z) { dap(DeuraibingAllim.shared.sokdoMal(), false); return true }
        if Deuraibing.hyugeMal(z) {
            malHamMan("찾는 중입니다.")
            let swim = z.contains("졸음쉼터") && !z.contains("휴게소")
            Task { @MainActor in dap(await DeuraibingAllim.shared.hyugeMal(swimteoMan: swim), false) }
            return true
        }
        if Deuraibing.taxiSijakMal(z) {
            guard GineungPan.shared.kyeojim("deuraibing") else { dap(GineungPan.kkeojinMal("deuraibing"), false); return true }   // 2.515.0 빌드 8
            TaxiMiteo.shared.sijak()
            dap("택시 요금을 세기 시작합니다. 택시비 얼마야라고 물으시면 지금까지 요금을, 택시 내렸어라고 하시면 다 센 요금을 말씀드립니다.", false)
            return true
        }
        if Deuraibing.taxiKkeutMal(z) { dap(TaxiMiteo.shared.kkeut(), false); return true }
        if Deuraibing.yogeumMal(z) {
            if TaxiMiteo.shared.doljung { dap(TaxiMiteo.shared.jigeumMal(), false); return true }
            guard let yy = y else { dap(TaxiMiteo.shared.jigeumMal(), false); return true }
            malHamMan("요금을 알아보는 중입니다.")
            Task { @MainActor in
                dap(await Deuraibing.yogeum(mokLat: yy.mokjeok.lat, mokLon: yy.mokjeok.lon, mok: yy.mokjeok.ireum), false)
            }
            return true
        }
        // 2.132.0 (261121-I86, 이사장님 승인 2026-11-21 「1,2,3」) 드라이빙 모드 — 「길 미리 들려 줘」, 「다른 길 알려 줘」(가시는 곳이 정해져 있을 때)
        if Deuraibing.miriMal(z) || Deuraibing.gyeonMal(z) {
            let yG: Jangso? = y.map { Jangso(ireum: $0.mokjeok.ireum, juso: $0.mokjeok.juso, lat: $0.mokjeok.lat, lon: $0.mokjeok.lon) } ?? mokSaengsaeng   // 열한째 과제 — 방금 찾은 곳도
            guard let yy = yG else { dap("먼저 가실 곳을 정해 주십시오. 집으로 가자처럼 말씀하시면 그곳까지 차로 가는 길을 들려 드립니다.", false); return true }
            let gyeon = Deuraibing.gyeonMal(z) && !Deuraibing.miriMal(z)
            malHamMan("길을 알아보는 중입니다.")
            Task { @MainActor in
                let t = await Deuraibing.mal(mokLat: yy.lat, mokLon: yy.lon, mok: yy.ireum, gyeon: gyeon)
                dap(t, false)
            }
            return true
        }
        // 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 「얼마나 걸릴까」, 「시간이 얼마나」도 걸리는 시간 물음으로. 「○○까지」가 있으면 가실 곳을 정하지 않으셨어도 그곳을 찾아 답함
        if s.itda(alts, "sigan") || MalHagi.siganMal(z) {
            let t = alts.first ?? ""
            if let q = MalHagi.kkajiGot(t), y == nil || !(MalSajeon.ttuk(y!.mokjeok.ireum).contains(MalSajeon.ttuk(q)) || MalSajeon.ttuk(q).contains(MalSajeon.ttuk(y!.mokjeok.ireum))) {
                kkajiSiganDap(q, t, dap)
                return true
            }
            if y == nil {
                mureum = .mokjeok
                mureumTtae = Date()
                dap("아직 가시는 곳이 없습니다. \(ho), 어디로 가실까요?", true)
            } else {
                geollineunDap(dap)   // 2.92.0
            }
            return true
        }
        if s.itda(alts, "jigeum_gil") || s.itda(alts, "charye") {
            if y != nil {
                dap("", false)
                AnnaeEngine.shared.hyeonhwang()
            } else {
                mureum = .mokjeok
                mureumTtae = Date()
                dap("지금 가시는 길이 없습니다. \(ho), 어디로 가실까요?", true)
            }
            return true
        }
        // 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」) 「화장실 어디야」는 내 자리가 아니라 둘레 찾기로
        if s.itda(alts, "eodi") && DulleJong.malEseo(z) == nil {
            dap("", false)
            AnnaeEngine.shared.jigeumJari()
            return true
        }
        if s.itda(alts, "sigan_now") {
            dap(MalHagi.jigeumSigak(), false)
            return true
        }
        // 2.56.0 차 안 안내 정도(웹 길눈 0.84.0과 같은 말 「자세히·간단히·보통으로 안내해」)
        if s.itda(alts, "cha_jasehi") || s.itda(alts, "cha_gandan") || s.itda(alts, "cha_botong") {
            let v = s.itda(alts, "cha_jasehi") ? 3 : (s.itda(alts, "cha_gandan") ? 1 : 2)
            ChaMat.shared.jeongdo = v
            dap(v == 1 ? "차 안 안내를 간단히 합니다. 남은 거리, 길에서 벗어났을 때, 내리는 곳만 말씀드립니다."
                : (v == 2 ? "차 안 안내를 보통으로 합니다." : "차 안 안내를 자세히 합니다. 꺾는 곳마다 미리 말씀드립니다."), false)
            return true
        }
        if s.itda(alts, "bareuge") && !NyuseuMal.mutneunInga(z) {   // 2.118.0 「선거 소식 업데이트」, 「소식 빠르게 전해 줘」는 뉴스로
            let d = min(Seoljeong.bbareugiIreum.count - 1, Seoljeong.shared.bbareugiDan + 1)
            Seoljeong.shared.bbareugiDan = d
            dap("\(Seoljeong.bbareugiIreum[d]) 말씀드립니다.", false)
            return true
        }
        if s.itda(alts, "neurige") {
            let d = max(0, Seoljeong.shared.bbareugiDan - 1)
            Seoljeong.shared.bbareugiDan = d
            dap("\(Seoljeong.bbareugiIreum[d]) 말씀드립니다.", false)
            return true
        }
        if s.itda(alts, "annae_kkeum") {
            Seoljeong.shared.malKyeojim = false
            dap("길눈 말소리를 껐습니다. 경고는 부저 소리와 진동으로 알리고, 말로 하기와 카메라 눈, 예매의 대답은 보이스오버로 드립니다.", false)
            return true
        }
        if s.itda(alts, "annae_kyeom") {
            Seoljeong.shared.malKyeojim = true
            dap("길눈 말소리를 켰습니다.", false)
            return true
        }
        if s.itda(alts, "mok_bakkum") {
            let l = SoriEngine.hangukMoksori()
            if l.count < 2 {
                dap("이 폰에는 한국어 목소리가 하나뿐입니다. 아이폰 설정의 손쉬운 사용, 읽기 및 말하기, 음성에서 한국어 목소리를 더 받으시면 바꿀 수 있습니다.", false)
            } else {
                let jigeum = SoriEngine.shared.moksori()?.identifier ?? ""
                let i = l.firstIndex { $0.identifier == jigeum } ?? -1
                Seoljeong.shared.moksoriId = l[(i + 1) % l.count].identifier
                dap("이 목소리로 말씀드립니다.", false)
            }
            return true
        }
        if s.itda(alts, "hoching") {
            mureum = .hoching
            mureumTtae = Date()
            dap("지금은 \(ho)\(MalHagi.irago(ho)) 부릅니다. 뭐라고 불러 드릴까요?", true)
            return true
        }
        if s.itda(alts, "saerogochim") && !NyuseuMal.mutneunInga(z) {   // 2.118.0 「선거 소식 업데이트」, 「소식 빠르게 전해 줘」는 뉴스로
            Tongsin.shared.gamchumBiugi()
            s.bureogi()
            dap("새로고침을 마쳤습니다. 나스에서 새 자료를 받습니다.", false)
            return true
        }
        if s.itda(alts, "jeulgyeo_mok") {
            let l = Jeulgyeo.shared.mokrok.prefix(5).map { $0.ireum }
            if l.isEmpty {
                dap("즐겨찾기가 비어 있습니다. 가시는 곳에서 즐겨찾기에 담아 줘라고 말씀하시면 담아 둡니다.", false)
            } else {
                mureum = .mokjeok
                mureumTtae = Date()
                dap("즐겨찾기에 담긴 곳은 \(l.joined(separator: ", "))입니다. \(ho), 어디로 가실까요?", true)
            }
            return true
        }
        if s.itda(alts, "jeulgyeo_dam") {
            var j: Jangso?
            if let yy = y {
                j = Jangso(ireum: yy.mokjeok.ireum, juso: yy.mokjeok.juso, lat: yy.mokjeok.lat, lon: yy.mokjeok.lon)
            } else {
                j = mok
            }
            if let j = j {
                if Jeulgyeo.shared.damgi(j) {
                    dap("\(j.ireum)\(MalHagi.eul(j.ireum)) 즐겨찾기에 담았습니다.", false)
                } else {
                    dap("\(j.ireum)\(MalHagi.eun(j.ireum)) 이미 즐겨찾기에 있습니다.", false)
                }
            } else {
                dap("담을 곳이 없습니다. 먼저 가실 곳을 말씀해 주십시오.", false)
            }
            return true
        }
        // 2.7.0 둘러보기 — 고장 이야기, 마실, 사진 읽어 주기, 안면인식, 축제, 둘레 찾기
        if s.itda(alts, "gojang") && !(z.contains("노래") || z.contains("음악") || z.contains("축제")) {   // 2.118.0 「축제 알려 줘」는 아래 축제로   // 2.12.7 고장 노래는 음악으로
            Task {
                let r = await Dulreo.gojang()
                DispatchQueue.main.async {
                    guard let r = r, !r.0.isEmpty else { dap("이 고장 이야기를 받지 못했습니다. 통신과 위치를 확인해 주십시오.", false); return }
                    dap(r.0, false)
                }
            }
            return true
        }
        if s.itda(alts, "masil") { dulreoYeolgi(.masil, "마실을 엽니다. 떠나실 고장을 고르십시오.", dap); return true }
        // 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 「길눈이 찍어서 알려 줘」, 「내 앞에 있는 거 사진 찍어 줘」도 사진 읽어 주기로(띄어쓰기가 달라도)
        if s.itda(alts, "sajin") || MalHagi.sajinMal(z) { dulreoYeolgi(.sajin, "사진 읽어 주기를 엽니다. 사진 찍어 읽어 주기 단추를 두드리십시오.", dap); return true }
        if z.contains("안면") || z.contains("얼굴인식") || z.contains("누가있") || z.contains("사람있") {
            dulreoYeolgi(.anmyeon, "안면인식을 엽니다.", dap)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { AnmyeonEngine.shared.kyeogi() }
            return true
        }
        if z.contains("축제") {
            Task {
                let r = await Dulreo.gabol("chukje")
                DispatchQueue.main.async {
                    guard let r = r else { dap("축제 소식을 받지 못했습니다. 통신과 위치를 확인해 주십시오.", false); return }
                    if r.isEmpty { dap("10킬로미터 안에 지금 알려진 축제가 없습니다.", false); return }
                    dap("가까운 축제 \(min(3, r.count))곳입니다. " + r.prefix(3).map { $0.julMal }.joined(separator: " ") + " 더 들으시려면 둘러보기 탭의 가는 김에에서 축제를 여십시오.", false)
                }
            }
            return true
        }
        if let jong = DulleJong.malEseo(z),
           ["근처", "가까운", "가까이", "주변", "제일가까", "찾아", "어디"].contains(where: { z.contains($0) }) || z.count <= 6 {
            Task {
                var r = await Dulreo.dulle(jong)
                if jong.id == "sikdang" && (r ?? []).isEmpty {
                    r = await Dulreo.dulle(DulleJong(id: "", ireum: "식당", natmal: "음식점", geot: true))
                }
                DispatchQueue.main.async {
                    let nm = jong.ireum.components(separatedBy: " — ").first ?? jong.ireum
                    guard let r = r else { dap("\(nm)\(MalHagi.eul(nm)) 찾지 못했습니다. 통신과 위치를 확인해 주십시오.", false); return }
                    if r.isEmpty { dap(jong.id == "eungeup" ? Dulreo.eungeupEopda : "1킬로미터 안에 \(nm)\(MalHagi.i(nm)) 없습니다.", false); return }
                    YeyakDoumi.damgi(Array(r.prefix(3)))   // 2.516.14 할일장 54
                    self.hubo = r.prefix(3).map { $0.jangso }
                    self.huboI = 0
                    self.huboTalgeot = tg
                    self.huboAnnae(dap, hwagin: true)
                }
            }
            return true
        }
        // 2.8.0 음악·방송 — 다음 곡, 무슨 곡이야, 음악 틀어 줘, 트롯 틀어 줘, 라디오 틀어 줘, 뉴스 들려줘, 음악 꺼
        if bangsongMyeongryeong(alts, alts.first ?? "", z, dap) { return true }
        // 아직 앱에 넣지 못한 기능 — 모르는 척하지 않고, 기록해 두었다가 그 기능을 넣을 때 말로도 되게
        let aJik: [(String, String)] = [("mun_namgigi", "문 남기기"),
                                       ("hwaksin_kkeum", "확신음 켜고 끄기"), ("hwaksin_kyeom", "확신음 켜고 끄기"),
                                       ("nopge", "목소리 높낮이"), ("natge", "목소리 높낮이")]
        for (k, nm) in aJik where s.itda(alts, k) {
            Girok.shared.namgi("malhagi_eopneun", ["k": k, "mal": String((alts.first ?? "").prefix(60))])
            dap("죄송합니다. \(nm)\(MalHagi.eun(nm)) 아직 앱에 넣지 못했습니다. 그 기능을 넣을 때 말로도 되게 하겠습니다. 이 말씀은 기록해 두었습니다.", false)
            return true
        }
        // 탈것만 말씀하심 — "걸어가자", "지하철로 가자"
        if let tg = tg, z.count <= 8 {
            if let yy = y {
                let j = Jangso(ireum: yy.mokjeok.ireum, juso: yy.mokjeok.juso, lat: yy.mokjeok.lat, lon: yy.mokjeok.lon)
                if tg == .georeum {
                    dap("", false)
                    if yy.danggye == .taneunJung { if !AnnaeEngine.shared.naerimHwaginPillyo(malRo: true) { AnnaeEngine.shared.naeryeotda() } } else { AnnaeEngine.shared.georeoGagi() }
                    GilGil.shared.cheotHwamyeon()
                } else {
                    gagi(j, tg, dap)
                }
            } else if let m = mokSaengsaeng {   // 2.61.0 여정이 없으면 3분 안에 정한 곳만(끝난 여정의 옛 목적지로 가지 않게)
                chajeunMureumBiugi()   // 열한째 과제 — 여쭙던 말을 거두고 그곳으로
                gagi(m, tg, dap)
            } else {
                talgeotDaegi = tg
                mureum = .mokjeok
                mureumTtae = Date()
                dap("\(ho), 어디로 가실지 먼저 말씀해 주십시오.", true)
            }
            return true
        }
        // 네·아니오만 — 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 말 전체가 대답일 때만
        let hdM = MalHagi.hwaginDap(alts)
        if hdM == .ye {
            mureum = .mokjeok
            mureumTtae = Date()
            dap("네, \(ho). 어디로 가실까요?", true)
            return true
        }
        if hdM == .ani {
            dap("알겠습니다.", false)
            return true
        }
        return false
    }

    /// 2.8.0 음악·방송 명령 — 하면 참
    private func bangsongMyeongryeong(_ alts: [String], _ t: String, _ z: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        let s = sajeon
        let b = BangsongEngine.shared
        let zl = z.lowercased()
        if s.itda(alts, "gok_daeum") {
            if b.itda { dap("", false); b.daeum() } else { dap("지금 틀고 있는 것이 없습니다.", false) }
            return true
        }
        if s.itda(alts, "gok_ijeon") {
            if b.itda { dap("", false); b.ijeon() } else { dap("지금 틀고 있는 것이 없습니다.", false) }
            return true
        }
        if s.itda(alts, "musun_gok") {
            dap(b.jigeumMal, false)
            return true
        }
        if s.itda(alts, "dasiteul") && b.itda && b.meomchum {
            dap("", false)
            b.meomchumTogeul()
            return true
        }
        let kkeugi = ["그만", "꺼", "끄기", "끄자", "멈춰", "중지"].contains { z.contains($0) }
        // 2.12.7 방송사 이름만 말씀하셔도(MBC 틀어 줘, 엠비시) 라디오로 — 음악 찾기로 새지 않게
        let pj = BangsongEngine.bangsongPyojun(z)
        let bangsongsaMal = ["kbs", "mbc", "ebs", "obs", "tbs", "bbs", "arirang", "표준fm", "fm4u", "4u", "해피fm", "쿨fm", "클래식fm", "사랑의소리", "한민족",
                             // 2.122.0 (261029-I76) 새 라디오 — 길눈 전용 라디오 목록 27개
                             "sbs", "cbs", "ytn", "와이티엔", "tbn", "교통방송", "국악방송", "극동방송", "불교방송", "국방fm", "경인방송", "ifm",
                             "파워fm", "러브fm", "음악fm", "고릴라디오", "조이포유", "반디"].contains { pj.contains($0) }
        // 2.120.0 (261028-I74) TV에만 있는 채널·분류 이름이면 TV로(홈쇼핑, KNN, 방송대 OUN, KTV 국민방송, 불교TV …)
        let tvMal = ["홈쇼핑", "종교방송", "지상파", "knn", "kbc", "ubc", "oun", "방송대", "ktv", "국민방송", "nbs", "농업방송", "국악방송tv",
                     "btn", "fgtv", "순복음", "abn", "아가페", "cj온스타일", "gs샵", "gs마이샵", "ns샵", "롯데원tv", "공영쇼핑", "홈앤쇼핑", "신세계쇼핑", "w쇼핑", "쇼핑엔티",
                     "광주mbc", "대전mbc"].contains { pj.contains($0) }
        // 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」) 방송국·주파수·SBS·CBS·국악방송도 라디오로, 세상 일·선거 소식 같은 말도 뉴스로(NyuseuMal)
        let radio = z.contains("라디오") || zl.contains("fm") || z.contains("에프엠") || bangsongsaMal || NyuseuMal.radioMal(z)
        let tv = zl.contains("tv") || z.contains("티비") || z.contains("티브이") || z.contains("텔레비전") || z.contains("듣는방송") || (tvMal && !z.contains("라디오"))
        let nyuseu = s.itda(alts, "nyuseu") || s.itda(alts, "jangae") || z.contains("뉴스") || z.contains("세상이야기") || z.contains("속보") || z.contains("기사읽") || z.contains("기사들려") || NyuseuMal.mutneunInga(z)
        // 2.516.17 (할일장 대클 3번, 이사장님 12-28 21시 44분 「그래」) 「동요 해줘」 — 노래·틀어가 없어도 음악으로, 동요를 찾아 틂
        let dongyo = z.contains("동요") && z.count <= 12
        let eumak = s.itda(alts, "eumak") || z.contains("노래") || z.contains("음악") || z.contains("틀어") || dongyo
        // 2.12.7 지나는 고장 노래 — "고장 노래 틀어 줘", "지나는 고장 노래 꺼"(이사장님 승인 1)
        if z.contains("고장노래") || z.contains("고장음악") || (z.contains("지나는고장") && (z.contains("노래") || z.contains("음악"))) {
            if kkeugi {
                if b.jadoKyeojim { dap("", false); b.jadoKkeugi() } else { dap("지나는 고장 노래는 켜져 있지 않습니다.", false) }
                return true
            }
            if b.jadoKyeojim { dap("지나는 고장 노래가 이미 켜져 있습니다.", false); return true }
            dap("", false)   // 2.19.0 고장 노래는 열쇠 없이 모든 분께
            b.jadoKyeogi()
            return true
        }
        if kkeugi {
            // 2.118.0 (261027-I72, 이사장님 승인 2026-10-27 「1」) 아무것도 틀고 있지 않을 때 「음악 꺼」, 「라디오 꺼」가 곳 찾기로 새던 일 — 그렇다고 말씀드림
            if !b.itda && (radio || tv || nyuseu || eumak || z.contains("방송")) && z.count <= 12 { dap("지금 틀고 있는 것이 없습니다.", false); return true }
            guard b.itda, radio || tv || nyuseu || eumak || z.contains("방송") else { return false }
            dap("", false)
            b.geuman()
            return true
        }
        if nyuseu {
            var g = "all"
            if z.contains("속보") || z.contains("특보") { g = "sokbo" }
            else if z.contains("장애") || z.contains("복지") { g = "jangae" }
            else if z.contains("정치") { g = "jeongchi" }
            else if z.contains("경제") { g = "gyeongje" }
            else if z.contains("국제") || z.contains("세계") { g = "gukje" }
            else if z.contains("사회") { g = "sahoe" }
            else if z.contains("스포츠") || z.contains("연예") { g = "spo" }
            else if let ng = NyuseuMal.galrae(z) { g = ng }
            let nm = BangsongEngine.garae.first { $0.0 == g }?.1 ?? "두루 소식"
            Task {
                let ls = await b.gisaBatgi(g)
                DispatchQueue.main.async {
                    guard let ls = ls else { dap("소식을 받아 오지 못했습니다. 통신을 확인해 주십시오.", false); return }
                    if ls.isEmpty { dap("지금 \(nm)에는 새 기사가 없습니다.", false); return }
                    b.gisaYeolgi(0)
                    TabGil.shared.tab = 2
                    BangsongGil.shared.path = NavigationPath()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        BangsongGil.shared.path.append(BangsongHwamyeon.sesang)
                        BangsongGil.shared.path.append(BangsongHwamyeon.gisa)
                    }
                    dap("\(nm), 최신 기사부터 읽어 드립니다. 다음 기사라고 하시면 넘어갑니다.", false)
                }
            }
            return true
        }
        if tv || radio {
            Task {
                let (m, mutneun) = await b.chaeneolMalro(z, kind: tv ? "tv" : "radio")
                DispatchQueue.main.async { dap(m, mutneun) }
            }
            return true
        }
        if eumak {
            var q = t
            for w in ["길 위의", "길위의", "길 위", "길거리", "틀어 주세요", "틀어 줘", "틀어줘", "틀어 봐", "틀어봐", "틀어", "들려 줘", "들려줘", "듣고 싶어", "듣자", "들을래",
                      "음악", "노래", "좀", "곡", "줘"] {
                q = q.replacingOccurrences(of: w, with: " ")
            }
            q = q.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            for p in ["을", "를"] where q.hasSuffix(p) && q.count > 2 { q = String(q.dropLast()).trimmingCharacters(in: .whitespaces) }
            if dongyo { q = "동요" }
            if !b.eumakYeollim {   // 2.19.0 음악 전체는 다시 열쇠(이사장님 지시 2)
                Task { await b.nugunaTeulgi("", "나스 음악 열쇠를 아직 넣지 않으셔서 누구나 음악을 틉니다. 지나는 고장 노래는 열쇠 없이 고장 노래 틀어 줘라고 하시면 됩니다.") }
                dap("", false)
                return true
            }
            if q.isEmpty {
                if b.itda && b.meomchum { dap("", false); b.meomchumTogeul(); return true }
                Task { await b.galraeTeulgi("가요", "") }
                dap("", false)
                return true
            }
            b.biseutQ = nil
            Task {
                let m = await b.malChatgi(q)
                DispatchQueue.main.async {
                    // 2.46.0 비슷한 곡을 여쭈었으면 "네"를 기다림
                    if b.biseutQ != nil { self.mureum = .eumakBiseut; self.mureumTtae = Date(); dap(m, true) } else { dap(m, false) }
                }
            }
            return true
        }
        return false
    }

    /// 2.7.0 둘러보기 탭의 화면을 열어 드림
    private func dulreoYeolgi(_ h: DulreoHwamyeon, _ mal: String, _ dap: @escaping (String, Bool) -> Void) {
        TabGil.shared.tab = 1
        DulreoGil.shared.path = NavigationPath()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(h) }
        dap(mal, false)
    }

    // MARK: 가기

    private var meonGaja = false
    private var meonGajaTtae = Date.distantPast
    /// 45킬로미터 넘게 멀고 지금 타고 가는 중이 아닌가(제주는 바다 건너일 때)
    private func meonGotInga(_ h: Jangso) -> Bool {
        guard let w = WichiEngine.shared.jigeum, YeojeongEngine.shared.sokdoChujeong == .georeum else { return false }
        if GilGyehoek.jejuInga(h.lat, h.lon) { return !GilGyehoek.jejuInga(w.lat, w.lon) }
        return Seom.chatgi(h) == nil && !GilGyehoek.jejuInga(w.lat, w.lon) && WichiEngine.geori(w.lat, w.lon, h.lat, h.lon) > 45_000
    }
    /// 찾은 곳을 적어 둠 — 주소가 없으면 자리로 주소를 받아 채움(「예매하자」 때 도시를 바르게)
    private func chajeunJeokgi(_ h: Jangso) {
        pyoChajeun = (h, Date())
        guard MalHagi.dosiIreum(h.juso) == nil else { return }
        Task { @MainActor [weak self] in
            guard let a = await Chatgi.juso(h.lat, h.lon), let self = self, let c = self.pyoChajeun, c.j.ireum == h.ireum else { return }
            var h2 = h; h2.juso = a
            self.pyoChajeun = (h2, c.ttae)
        }
    }
    /// 그곳에서 가까운 역·터미널로 — jong 이 비면 무엇으로 가실지 여쭙고, 탈것을 말씀하셨으면 그 탈것으로 바로 언제 가실지
    private func talgotBaro(_ j: Jangso, _ jong: String, _ apMal: String, _ dap: @escaping (String, Bool) -> Void) {
        if GilGyehoek.jejuInga(j.lat, j.lon) {
            let l = [("hanggong", "비행기표", "비행기, 제주공항까지"), ("bae", "배편", "배, 제주항까지")]
            let gara: (Int, @escaping (String, Bool) -> Void) -> Void = { i, d in
                let mh = MalHagi.shared
                mh.mureum = .eopseum
                mh.pyoJul = PyoJul(tal: l[i].1, jong: l[i].0)
                mh.pyoHuboChatgi("제주", false, "", d)
            }
            if let i = l.firstIndex(where: { $0.0 == jong }) { gara(i, dap); return }
            let p = YemaeDoumi.GoreugiPan(jemok: "탈것", mureum: "\(j.ireum)까지 무엇으로 가시겠습니까?", gari: l.map { $0.2 }, mokrok: false, goreum: { i in
                GilGil.shared.cheotHwamyeon()
                gara(i) { t, m in MalHagi.shared.nujeunDap(t, m) }
            }, dwiro: nil)
            mureum = .eopseum
            YemaeDoumi.shared.panYeolgi(p)
            dap(apMal + YemaeDoumi.panMal(p), true)
            return
        }
        Task {
            let l = await MalHagi.talgotBatgi(j)
            await MainActor.run {
                if l.isEmpty { if !self.gyehoekJean(j, dap, apMal: apMal, talBoda: false) { dap("\(j.ireum) 가는 길을 짜지 못했습니다.", false) }; return }
                if !jong.isEmpty {
                    if let x = l.first(where: { $0.jong == jong }) { self.talgotGoreum(j, x, dap, apMal); return }
                    let im = MalHagi.PYO_IREUM[jong] ?? "그 차"
                    self.talgotMutgi(j, l, dap, apMal + "\(j.ireum) 가까이 가는 \(im)는 찾지 못했습니다. ")
                    return
                }
                self.talgotMutgi(j, l, dap, apMal)
            }
        }
    }

    /// 찾은 곳을 알려 드리고 곧바로 안내 — 가자는 말 없이 이름만 들렸으면 한 번 여쭘
    private var gotApMal = ""
    static let DAEUM_MAL: Set<String> = ["다음", "다음거", "다음것", "다음곳", "그다음", "다음은"]
    private func huboAnnae(_ dap: @escaping (String, Bool) -> Void, hwagin: Bool) {
        guard huboI < hubo.count else { return }
        let h = hubo[huboI]
        chajeunJeokgi(h)
        // 2.509.0 (261220, 이사장님 1시 12분 시험 — 「버스 가는 고속버스는 없습니다」, 「박물관 가는 비행기는 없습니다」) 먼 곳을 「가자」 하시면 「더 자세한 위치」·「여기로 안내할까요」를 거치지 않고 무엇으로 가실지 바로 여쭘
        if meonGaja, Date().timeIntervalSince(meonGajaTtae) < 30, huboTalgeot == nil, meonGotInga(h) {
            meonGaja = false
            Girok.shared.namgi("meon_gaja", ["mok": String(h.ireum.prefix(20))])
            let d = WichiEngine.shared.jigeum.map { WichiEngine.geori($0.lat, $0.lon, h.lat, h.lon) } ?? 0
            talgotBaro(h, "", "네, \(h.ireum)\(MalHagi.eun(h.ireum)) 여기서 약 \(Annae.geoMal(d))입니다. ", dap)
            return
        }
        // 2.26.0 (대표님 지시) "네, 약수역 5번 출구는 1시 방향, 120미터에 있습니다."
        // 2.504.0 (261210-I107, 이사장님 승인 「1」) 두 단계 대답 — 음성으로 길게 말하면 듣기 힘듦.
        //   첫 대답: 「네, 서울맹학교는 9시 방향 약 4킬로미터에 있습니다. (점지도가 있습니다.) 더 자세한 위치를 말씀드릴까요?」
        //   예: 직선 거리·차로 가는 거리와 지나는 큰길·걸리는 시간·근처 랜드마크. 아니요: 자세한 말 없이 안내(가자) 또는 「여기로 안내할까요?」
        //   말씀하신 구·군이 실제 주소와 다르면 먼저 바로잡음
        let apG = gotApMal.isEmpty ? "네, " : gotApMal; gotApMal = ""   // 열셋째 과제
        var m = apG + MalHagi.jiyeokBuchim(h, hubo, huboMal) + h.ireum   // 2.516.4 과제 16 다른 지역에 같은 이름이 있으면 지역을 붙임
        let jy = ChatgeunMal.jiyeokBaro(huboMal, h.juso)
        if let w = WichiEngine.shared.jigeum {
            let d = WichiEngine.geori(w.lat, w.lon, h.lat, h.lon)
            if d < 30 {
                m += MalHagi.eun(h.ireum) + " 지금 계신 곳에서 " + Annae.geotgiMal(d) + " 안에 있습니다. 방향은 확실하지 않습니다." + jy
            } else {
                let bang = w.banghyang >= 0 ? "\(MunChatgi.sigye(GanpanAllim.bangwi(w.lat, w.lon, h.lat, h.lon) - w.banghyang))시 방향 " : ""
                m += MalHagi.eun(h.ireum) + jy + " \(bang)약 \(Annae.geoMal(d))에 있습니다."
                if d > 3000 { m += MalHagi.dareunJiyeokMal(h, hubo, huboMal) }   // 2.516.19 (할일장 대클 82번) 두 말이 한 문장으로 엉키던 것 — 뒤에 따로, 가까운 곳이면 말하지 않음
                let sd = huboSedae &+ 1
                huboSedae = sd
                jasehiGot = (h, d, hwagin)
                jasehiDeohal = nil
                // 자세한 말은 지금부터 미리 받아 둠(「예」 하시면 바로 말씀드리게)
                Task { @MainActor [weak self] in
                    let dh = await ChatgeunMal.batgi(h, w.lat, w.lon, jik: d)
                    guard let self = self, self.huboSedae == sd else { return }
                    self.jasehiDeohal = dh
                }
                let m0 = m
                Task { @MainActor [weak self] in
                    // 점지도는 불변의 원칙 — 첫 대답에서 점지도가 어디서부터 있는지 알림(4초 안에 확인한 것만).
                    //   점지도가 있으면 점지도로 안내, 시작점이 멀면 시작점까지만 위성, 정말 없을 때만 위성
                    let jeomMal: String = await withTaskGroup(of: String?.self) { g in
                        g.addTask {
                            if let hb = await Jeomjido.matneunGilDeul(w, h), let c = hb.first { return " \(c.mal)\(MalHagi.eun(c.mal) == "은" ? "이" : "가") 있습니다. 점지도로 안내합니다." }
                            if let x = await Jeomjido.mokjeokJeomGil(w, h) {
                                if !Jeomjido.deulreolManhan(w.lat, w.lon, h, x.sijak) && WichiEngine.geori(w.lat, w.lon, x.sijak.lat, x.sijak.lon) > 80 {
                                    return " " + Jeomjido.andeulleumMal(w.lat, w.lon, h, x.sijak)   // 2.515.0 빌드 6
                                }
                                return " 점지도는 \(x.sijak.ireum)에서 시작합니다. 그곳까지는 위성으로, 그곳부터는 점지도로 안내합니다."
                            }
                            return " 이곳까지 가는 점지도가 없어 위성으로 안내해 드립니다."
                        }
                        g.addTask { try? await Task.sleep(nanoseconds: 4_000_000_000); return nil }
                        let r = await g.next() ?? nil
                        g.cancelAll()
                        return r ?? ""
                    }
                    guard let self = self, self.huboSedae == sd else { return }
                    Girok.shared.namgi("chatgeun_cheot", ["jeom": jeomMal.contains("점지도로 안내") ? "1" : "0", "mok": String(h.ireum.prefix(20))])
                    self.mureum = .jasehi
                    self.chajeunNoki(h)   // 열한째 과제
                    self.mureumTtae = Date()
                    dap(m0 + jeomMal + " 더 자세한 위치를 말씀드릴까요?", true)
                }
                return
            }
        } else {
            m += "." + jy
        }
        huboAnnaeIeoseo(h, m, dap, hwagin: hwagin)
    }

    /// 2.504.0 (261210-I107) 「더 자세한 위치를 말씀드릴까요?」의 대답 — 예면 자세한 말, 아니요면 건너뜀. 그 뒤는 예전과 같음(가자면 안내, 아니면 「여기로 안내할까요?」)
    private func jasehiDap(_ ye: Bool, _ dap: @escaping (String, Bool) -> Void) {
        guard let jg = jasehiGot else { return }
        jasehiGot = nil
        let sd = huboSedae
        Girok.shared.namgi("chatgeun_jasehi", ["ye": ye ? "1" : "0"])
        if !ye { huboAnnaeIeoseo(jg.h, "알겠습니다.", dap, hwagin: jg.hwagin); return }
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            var dh = self.jasehiDeohal
            if dh == nil, let w = WichiEngine.shared.jigeum { dh = await ChatgeunMal.batgi(jg.h, w.lat, w.lon, jik: jg.jik) }
            guard self.huboSedae == sd else { return }
            var t = "직선 \(Annae.geoMal(jg.jik))." + (dh?.cha ?? "") + (dh?.geunche ?? "")
            if (dh?.cha ?? "").isEmpty && (dh?.geunche ?? "").isEmpty { t += " 차 길과 근처 자료는 지금 받지 못했습니다." }
            let py = ChatgeunMal.pyeonuiMal(jg.h.lat, jg.h.lon)   // 2.504.0 (261210-I108) 장애인 편의시설
            t += py
            Girok.shared.namgi("chatgeun_mal", ["cha": (dh?.cha ?? "").isEmpty ? "0" : "1", "geunche": String((dh?.geuncheIreum ?? "").prefix(20)), "pyeonui": py.isEmpty ? "0" : "1"])
            self.huboAnnaeIeoseo(jg.h, t, dap, hwagin: jg.hwagin)
        }
    }

    private func huboAnnaeIeoseo(_ h: Jangso, _ m: String, _ dap: @escaping (String, Bool) -> Void, hwagin: Bool) {
        mureum = .hubo
        mureumTtae = Date()
        huboHwagin = hwagin
        chajeunNoki(h)   // 열한째 과제
        if hwagin {
            // 2.60.0 (이사장님 승인 2026-10-09) 이미 가시는 곳이 있으면 바꿀지를 분명히 여쭘
            if let yy = YeojeongEngine.shared.jigeum, MalSajeon.ttuk(yy.mokjeok.ireum) != MalSajeon.ttuk(h.ireum) {
                // 2.129.0 (261120-I83, 이사장님 승인 2026-11-20 「1」) 한 번만 여쭘 — 같은 곳을 5분 안에 또 들으면 여쭙지 않고 지금 길을 그대로(「목적지 바꿔」 뒤에는 여쭘)
                let ki = MalSajeon.ttuk(h.ireum)
                if let t0 = bakkumMureum[ki], Date().timeIntervalSince(t0) < 300, Date().timeIntervalSince(bakkumCheongTtae) > 60 {
                    Girok.shared.namgi("bakkum_an_mureum", ["mok": String(h.ireum.prefix(20))])
                    mureum = .eopseum
                    huboHwagin = false
                    dap("\(yy.mokjeok.ireum)\(MalHagi.ro(yy.mokjeok.ireum)) 그대로 안내합니다. 바꾸시려면 목적지 바꿔라고 말씀해 주십시오.", false)
                    return
                }
                bakkumMureum[ki] = Date()
                dap(m + " 지금 \(yy.mokjeok.ireum)\(MalHagi.ro(yy.mokjeok.ireum)) 가는 중입니다. \(h.ireum)\(MalHagi.ro(h.ireum)) 바꿀까요?", true)
            } else {
                dap(m + " 여기로 안내할까요?", true)
            }
            return
        }
        let dareun = hubo.count > huboI + 1 ? " 다른 곳이면 다른 곳이라고 말씀하십시오." : ""   // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 이어 듣기가 저절로 되므로 불러서를 뺌
        gagi(h, huboTalgeot, dap, apMal: m + " 여기로 안내합니다." + dareun + " ")
    }

    private var biseutanQ = ""            // 2.516.4 과제 12 즐겨찾기·다녀온 곳에서 비슷하게 찾은 말
    private var biseutanMak: Set<String> = []
    private var biseutanSedae = -1
    private func daeumHubo(_ dap: @escaping (String, Bool) -> Void) {
        chajeunJiugi()   // 열한째 과제 — 그곳이 아니라고 하심. 다음 곳이 있으면 여쭐 때 다시 적음
        huboI += 1
        if huboI < hubo.count {
            huboAnnae(dap, hwagin: huboHwagin)
        } else if !biseutanQ.isEmpty && biseutanSedae == huboSedae {
            // 비슷한 곳이 아니라고 하시면 말씀하신 이름 그대로 새로 찾음
            let q = biseutanQ; biseutanQ = ""
            biseutanMak.insert(MalSajeon.ttuk(q))
            Girok.shared.namgi("biseutan_ani", ["mal": String(q.prefix(16))])
            mureum = .mokjeok; mureumTtae = Date()
            cheoriSok([q + "로 가자"], dap)
        } else {
            mureum = .mokjeok
            mureumTtae = Date()
            dap("다른 곳을 말씀해 주십시오. \(ho), 어디로 가실까요?", true)
        }
    }

    /// 탈것에 맞춰 안내 시작 — 대답을 먼저 하고 안내 엔진을 움직임(말 차례가 맞게)
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 기억해 둔 가실 곳 — 여정이 있거나, 이번 물음 흐름에서 3분 안에 정한 것만
    ///   (여정이 끝난 뒤 「택시 탔어」「걸어가자」로 옛 목적지를 향해 안내를 시작하던 일)
    private var mokSaengsaeng: Jangso? {
        guard let m = mok else { return nil }
        if YeojeongEngine.shared.jigeum != nil || Date().timeIntervalSince(mokTtae) < 180 { return m }
        return nil
    }

    /// 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 여정 계획을 짜서 여쭘 — 짜지 못하면 false
    /// 2.503.0 (261208) 떠나는 곳을 말씀하신 길 — 그곳에서부터 여정을 짜 들려 드림. 지금 자리가 아니므로 바로 안내하지 않고 미리 듣기를 권함
    private func gyehoekMiriJean(_ o: Jangso, _ d: Jangso, _ buMal: String, _ dap: @escaping (String, Bool) -> Void) {
        let l = GilGyehoek.jjagi(o.lat, o.lon, d)
        guard let cheot = l.first else { dap("\(o.ireum)에서 \(d.ireum)까지 가는 길을 짜지 못했습니다.", false); return }
        GilGyehoek.shared.jeanHagi(l, miri: (o.ireum, o.lat, o.lon))
        mureum = .gyehoek   // 「다른 길」, 「미리 듣기」를 받음(「네·출발」은 안내를 시작하지 않고 까닭을 말씀드림)
        mureumTtae = Date()
        Task {
            let c2 = await GilGyehoek.junbiHagi(cheot)
            await MainActor.run {
                var l2 = l; l2[0] = c2
                GilGyehoek.shared.huboGochigi(l2)
                dap("\(buMal)에서 떠나시는 길로 알아보았습니다. 떠나는 곳은 \(o.ireum)입니다. " + GilGyehoek.jeanMal(c2, cheot: true)
                    + "지금 계신 곳에서 떠나는 길이 아니어서 바로 안내하지는 않습니다. 차례마다 자세히 들으시려면 미리 듣기라고 말씀해 주십시오."
                    + (l.count > 1 ? " 다른 길을 원하시면 다른 길이라고 말씀해 주십시오." : "")
                    + " \(o.ireum)에 닿으셔서 \(d.ireum) 가자고 하시면 그때부터 안내해 드립니다.", true)
            }
        }
    }

    /// 2.504.0 (261212, 이사장님 말씀 「길눈의 기준은 3킬로로 해 놓고 항상 다르게 요청해도 즉시 받아들일 수 있도록」)
    ///   걷기 관문에서 3킬로미터가 넘는데 걸어서 가자고 하지 않으셨으면, 걷기 대신 지하철·버스 길을 짜서 「이 길로 안내할까요?」로 여쭘
    func meonGilGyehoek(_ j: Jangso, apMal: String) -> Bool {
        return gyehoekJean(j, { [weak self] t, m in self?.dapHagi(t, m) }, apMal: apMal)
    }

    /// 2.509.0 (261220, 이사장님 0시 38분 「대전 국립묘지 가자 이렇게 말해도 그 장소에 맞는 기차로, 고속버스로 … 내가 있는 곳에서 대전 현충원이 가까운 터미널로」) 서버 talgot_gil.php 가 그곳에서 가까운 역·터미널과, 지금 계신 곳에서 가까운 역·터미널 가운데 실제로 차편이 있는 짝을 골라 줌
    /// 2.516.4 과제 15 — 탈것 판에서 자가용·택시를 고르시거나 「차로」「차 탔어」「자가용으로」「운전해서」라고 하신 때: 그곳까지 바로 차 안 안내
    private var talgotMok: Jangso?
    func talgotCha(_ j: Jangso, taxi: Bool) {
        YemaeDoumi.shared.pan = nil
        talgotMok = nil
        mureum = .eopseum
        Girok.shared.namgi("talgot_cha", ["mok": String(j.ireum.prefix(20)), "taxi": taxi])
        if taxi && Seoljeong.shared.deuraibingDoem { TaxiMiteo.shared.sijak() }
        nujeunDap("네, \(j.ireum)까지 \(taxi ? "택시" : "자가용") 안내를 합니다.", false)
        AnnaeEngine.shared.chaTagi(j)
    }
    /// 탈것 판에서 차로 가신다는 말인가(기차·버스·지하철·배·비행기 말은 아님)
    static func charoMal(_ z: String) -> Bool {
        if ["기차", "열차", "고속버스", "시외버스", "버스", "지하철", "전철", "비행기", "배로", "여객선", "ktx", "케이티엑스", "srt"].contains(where: { z.lowercased().contains($0) }) { return false }
        return ["차로", "차타", "차에타", "차에탔", "차탔", "자가용", "승용차", "내차", "운전", "드라이브", "차가지고", "차몰고", "택시"].contains { z.contains($0) }
    }

    private struct TalgotJul { let jong: String; let chul: String; let chulI: String; let dochak: String; let dochakI: String; let km: Double }
    private func talgotMutgi(_ j: Jangso, _ l: [TalgotJul], _ dap: @escaping (String, Bool) -> Void, _ apMal: String) {
        let im = ["gicha": "기차", "gosok": "고속버스", "siwoe": "시외버스", "hanggong": "비행기"]
        Girok.shared.namgi("talgot_mutgi", ["mok": j.ireum, "su": l.count])
        // 2.516.4 과제 15·16(이사장님 12-25 12시 11분~17분 「차로」「자가용으로」「차에 탔어」를 받지 않고 옛 목적지로 가던 일)
        //   ① 새 목적지를 정했으니 하던 여정(옛 목적지)은 끝내고 이곳을 가실 곳으로 둠 — 「차 탔어」가 옛 곳으로 가지 않게
        if let yy = YeojeongEngine.shared.jigeum, WichiEngine.geori(yy.mokjeok.lat, yy.mokjeok.lon, j.lat, j.lon) > 300 {
            Girok.shared.namgi("mok_bakkwim", ["yet": String(yy.mokjeok.ireum.prefix(20)), "sae": String(j.ireum.prefix(20))])
            YeojeongEngine.shared.kkeut()
        }
        mok = j; mokTtae = Date(); talgotMok = j
        //   ② 보기에 자가용·택시를 넣음(기차·버스·비행기 뒤에)
        var gari = l.map { x in "\(im[x.jong] ?? ""), \(x.chulI)에서 \(x.dochakI)까지. 내리신 뒤 \(x.km < 1 ? "1킬로미터 안" : "약 \(Int(x.km.rounded()))킬로미터")" }
        gari += ["자가용으로, \(j.ireum)까지 차 안 안내", "택시로, \(j.ireum)까지 차 안 안내"]
        let p = YemaeDoumi.GoreugiPan(jemok: "탈것", mureum: "\(j.ireum)까지 무엇으로 가시겠습니까?",
            gari: gari,
            mokrok: false, goreum: { i in
                GilGil.shared.cheotHwamyeon()
                if i < l.count { MalHagi.shared.talgotGoreum(j, l[i], { t, m in MalHagi.shared.nujeunDap(t, m) }, ""); return }
                MalHagi.shared.talgotCha(j, taxi: i == l.count + 1)
            }, dwiro: nil)
        mureum = .eopseum
        YemaeDoumi.shared.panYeolgi(p)
        dap(apMal + YemaeDoumi.panMal(p), true)
    }
    private func talgotGoreum(_ j: Jangso, _ x: TalgotJul, _ dap: @escaping (String, Bool) -> Void, _ ap: String) {
        Girok.shared.namgi("talgot_gol", ["jong": x.jong, "chul": x.chul, "dochak": x.dochak])
        if x.jong == "gicha" { _ = gyehoekJean(j, dap, apMal: ap, talBoda: false, tal: "gicha"); return }
        var pj = PyoJul(tal: ["hanggong": "비행기표", "siwoe": "시외버스표"][x.jong] ?? "고속버스표", jong: x.jong)
        pj.jjak = [(x.chul, x.chulI, x.dochak, x.dochakI)]
        mureum = .eopseum
        pyoJul = pj
        pyoGoreun(0, false, ap, dap)
    }
    private static func talgotBatgi(_ j: Jangso) async -> [TalgotJul] {
        guard let w = WichiEngine.shared.jigeum else { return [] }
        let o = await Chatgi.json("talgot_gil.php", ["la": String(format: "%.4f", w.lat), "lo": String(format: "%.4f", w.lon), "mla": String(format: "%.5f", j.lat), "mlo": String(format: "%.5f", j.lon)])
        return ((o?["rows"] as? [[String: Any]]) ?? []).compactMap { x in
            guard let g = x["jong"] as? String, let c = x["chul"] as? String, let d = x["dochak"] as? String, let k = Chatgi.su(x["km"]) else { return nil }
            return TalgotJul(jong: g, chul: c, chulI: (x["chulI"] as? String) ?? c, dochak: d, dochakI: (x["dochakI"] as? String) ?? d, km: k)
        }
    }

    private func gyehoekJean(_ j: Jangso, _ dap: @escaping (String, Bool) -> Void, apMal: String, talBoda: Bool = true, tal: String = "") -> Bool {
        guard let w = WichiEngine.shared.jigeum else { return false }
        if talBoda, WichiEngine.geori(w.lat, w.lon, j.lat, j.lon) > 45_000, Seom.chatgi(j) == nil, !GilGyehoek.jejuInga(j.lat, j.lon), !GilGyehoek.jejuInga(w.lat, w.lon) {
            talgotBaro(j, "", apMal, dap)
            return true
        }
        var l = GilGyehoek.jjagi(w.lat, w.lon, j)
        if !tal.isEmpty, let k = l.firstIndex(where: { g in g.gugan.contains { $0.tal == tal } }) { l.insert(l.remove(at: k), at: 0) }
        guard let cheot = l.first else { return false }
        GilGyehoek.shared.jeanHagi(l)
        mok = j
        mokTtae = Date()
        YeojeongEngine.shared.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
        GilGil.shared.cheotHwamyeon()
        mureum = .gyehoek
        mureumTtae = Date()
        // 2차(2.142.0) 기차·배·비행기 차례는 오늘 실제 시각을 알아보고 말씀드림(6초 안)
        // 3차: 안전(날씨 예보·특보·재난문자)도 함께. 배가 모두 통제된 길이면 통제 없는 다른 길을 먼저 말씀드림
        Task {
            var c2 = await GilGyehoek.junbiHagi(cheot)
            var ap2 = apMal
            var l2 = l
            l2[0] = c2
            if GilGyehoek.tongjeIna(c2) {
                let lc = l2
                let ok = await MainActor.run { () -> Bool in GilGyehoek.shared.huboGochigi(lc); return GilGyehoek.shared.tongjeDwiro() }
                if ok, let n = await MainActor.run(body: { GilGyehoek.shared.jeanJung }) {
                    c2 = await GilGyehoek.junbiHagi(n)
                    ap2 += "오늘 남은 배가 모두 운항이 통제되어, 배를 타지 않는 길을 먼저 말씀드립니다. "
                    l2 = await MainActor.run { GilGyehoek.shared.hubo }
                    if let k = l2.firstIndex(where: { $0.gugan == n.gugan }) { l2[k] = c2 }
                }
            }
            let l3 = l2, c3 = c2, ap3 = ap2
            await MainActor.run {
                GilGyehoek.shared.huboGochigi(l3)
                Girok.shared.namgi("gyehoek_sigak", ["su": c3.gugan.filter { !$0.sigak.isEmpty }.count, "anjeon": !c3.anjeon.isEmpty])
                dap(ap3 + GilGyehoek.jeanMal(c3, cheot: true) + "이 길로 안내할까요?" + (l.count > 1 ? " 다른 길을 원하시면 다른 길이라고 말씀해 주십시오." : ""), true)
            }
        }
        return true
    }

    /// 2.142.0 여정 계획의 한 차례를 시작 — 그 차례의 탈것 안내(걷기·지하철·버스·차·기차·배)를 그대로 씀. 비행기는 알리기만 함
    func guganSijak(_ gu: Gugan, ap: String) {
        guard let g = GilGyehoek.shared.jigeum else { return }
        // 2차(2.142.0) 기차·배·비행기 차례는 시작할 때 오늘 실제 시각을 다시 알아보고 붙임
        if ["gicha", "bae", "bihaenggi"].contains(gu.tal) && !ap.hasSuffix("[시각]") {
            Task {
                let r = await GilGyehoek.sigakChatgi(gu, buteo: Date())
                await MainActor.run {
                    var gu2 = gu
                    gu2.sigak = r?.0 ?? ""
                    self.guganSijak(gu2, ap: ap + "[시각]")
                }
            }
            return
        }
        let ap = ap.replacingOccurrences(of: "[시각]", with: "")
        var mal = ap + GilGyehoek.guganMal(gu, g.i, g.gugan.count)
        if !gu.sigak.isEmpty { mal += gu.sigak + " " }
        let dap: (String, Bool) -> Void = { [weak self] t, m in self?.dapHagi(t, m) }
        if gu.tal == "bihaenggi" {
            AnnaeEngine.shared.gyehoekSwim()
            dapHagi(mal, false)
            return
        }
        let tg: Talgeot
        switch gu.tal {
        case "georeum": tg = .georeum
        case "jihacheol": tg = .jihacheol
        case "beoseu": tg = .beoseu
        case "gicha": tg = .gicha
        case "bae": tg = .seonbak
        default: tg = .cha
        }
        let jari = Jangso(ireum: gu.mok, juso: "", lat: gu.lat, lon: gu.lon)
        let sijak: (Jangso) -> Void = { [weak self] j in
            guard let self = self else { return }
            if tg == .gicha || tg == .seonbak {
                // 기차·배는 타는 곳에서 바로 그 탈것 안 안내로(차를 요청할까요를 여쭙지 않음)
                AnnaeEngine.shared.talgeotRoGagi(j, tg)
                self.dapHagi(mal + "\(tg.ireum)에 타시면 안내를 이어 갑니다.", false)
                return
            }
            if tg == .georeum { AnnaeEngine.georeoMalTtae = Date() }   // 2.504.0 여정 계획의 걷는 차례는 이미 정한 길 — 3킬로미터 관문에서 다시 여쭙지 않음
            self.gagi(j, tg, dap, apMal: mal)
        }
        // 갈아타는 곳(역·공항·항구)은 이름으로 다시 찾아 바른 자리로 — 표에 적은 자리에서 3킬로미터 안의 것만
        if gu.majimak { sijak(jari); return }
        Task {
            let r = await Chatgi.jangso(gu.mok)
            await MainActor.run {
                let j = r?.first(where: { WichiEngine.geori($0.lat, $0.lon, gu.lat, gu.lon) < 3000 })
                sijak(j.map { Jangso(ireum: gu.mok, juso: $0.juso, lat: $0.lat, lon: $0.lon) } ?? jari)
            }
        }
    }

    private func gagi(_ j: Jangso, _ tg0: Talgeot?, _ dap: @escaping (String, Bool) -> Void, apMal: String = "") {
        // 2.516.9 (할일장 대클 7번, 이사장님 12-27 18시 2분 「1」) 지하철을 타고 가시는 중에 목적지를 바꾸시면 — 지하철 상태를 이어 가며 새 목적지로
        if (tg0 == nil || tg0 == .jihacheol), let y = YeojeongEngine.shared.jigeum, y.danggye == .taneunJung, y.talgeot == .jihacheol, JihacheolEngine.shared.dolgo {
            mok = j; mokTtae = Date(); hwaginBiugi()
            Jeulgyeo.shared.sseum(j)
            dap(apMal + "지금 타신 열차에서 \(j.ireum)까지 길을 다시 찾습니다.", false)
            JihacheolEngine.shared.mokjeokBakkugi(j) { m in if !m.isEmpty { SoriEngine.shared.kkokMal(m) } }
            return
        }
        mok = j
        mokTtae = Date()
        Jeulgyeo.shared.sseum(j)
        let d: Double? = WichiEngine.shared.jigeum.map { WichiEngine.geori($0.lat, $0.lon, j.lat, j.lon) }
        let yj = YeojeongEngine.shared
        yj.talgeotSaeroBogi()   // 2.60.0 묵은 탈것 판단을 지우고 새로 봄(이사장님 승인 2026-10-09)
        let taneunJung = yj.sokdoChujeong != .georeum || (yj.jigeum?.danggye == .taneunJung && yj.jigeum?.jiha == nil && yj.choegeunTalgeotUmjigim)
        var tg = tg0 ?? talgeotDaegi
        talgeotDaegi = nil
        // 2.67.0 가까운 역(1.5킬로미터 안)까지 지하철로 가실 수는 없으므로 걸어서 — 「전철역」만 말씀하신 뒤 역 이름을 대신 때
        if tg == .jihacheol, let dd = d, dd < 1500, j.ireum.contains("역"), yeolchaAnTtae == nil { tg = .georeum }
        if tg == nil {
            if taneunJung {
                tg = yj.sokdoChujeong == .jihacheol ? .jihacheol : .cha   // 2.40.0 땅속에서 타고 가는 중이면 지하철로
                if let jt = yj.jikimTalgeot { tg = jt }   // 2.64.0 기차·배 지킴 중이면 그 탈것으로
            } else if d == nil || (d ?? 0) <= 3000 {   // 걷기 기준 3킬로미터(이사장님 12-12)
                tg = .georeum
            }
        }
        let mk = Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso)
        // 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 탈것을 말씀하지 않으셨고 타고 가는 중이 아닌데, 길을 물으셨거나
        //   30킬로미터 넘게 멀거나 바다 건너 섬이면 — 무엇을 타고 갈지 여쭙지 않고 길눈이 가장 알맞은 길을 짜서 여쭘
        if tg0 == nil && !taneunJung, let dd = d {
            let mureoNa = Date().timeIntervalSince(gilMureumTtae) < 120
            let seomGa = Seom.chatgi(j).map { !Seom.anIn($0, WichiEngine.shared.jigeum) } ?? false
            let jageunSeomGa = GilGyehoek.jejuInga(j.lat, j.lon) && dd > 1200
            if (mureoNa && dd > 1200) || dd > 30_000 || seomGa || (jageunSeomGa && mureoNa) {
                gilMureumTtae = .distantPast
                if gyehoekJean(j, dap, apMal: apMal) { return }
            }
        }
        guard let g = tg else {
            yj.jeonghagi(mk)
            GilGil.shared.cheotHwamyeon()
            mureum = .bangsik
            mureumTtae = Date()
            dap(apMal + "걸어가시기에는 먼 곳입니다. \(ho), 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true)
            return
        }
        switch g {
        case .georeum:
            // 맞는 점지도가 있으면 묻지 않고 점지도로(12-10). 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 마이크는 여럿 가운데 고르실 수 있을 때만
            GilGil.shared.cheotHwamyeon()
            JeomEngine.shared.georeoGagiBoda(j) { [weak self] q in
                if let q = q {
                    self?.mureum = .jeom
                    self?.mureumTtae = Date()
                    dap(apMal + q, (JeomEngine.shared.muleum?.hubo.count ?? 0) > 1)
                } else {
                    dap(apMal, false)
                }
            }
        case .cha, .gicha, .gosokbeoseu, .seonbak:
            if taneunJung {
                dap(apMal + "타고 가시는 중이니 \(g == .cha ? "차" : g.ireum) 안 안내로 연결합니다.", false)
                AnnaeEngine.shared.chaTagi(j)
            } else {
                yj.jeonghagi(mk)
                mureum = .chaYocheong
                mureumTtae = Date()
                dap(apMal + "차를 요청할까요? 이미 차가 있으시면 타신 뒤 차에 탔어라고 말씀해 주십시오.", true)
            }
            GilGil.shared.cheotHwamyeon()
        case .jihacheol:
            // 2.40.0 이미 열차를 타고 가는 중이면(움직임 감지기가 탈것, 또는 땅속에서 탈것) 역 입구 안내를 건너뛰고 곧장 역 알림
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 땅속 승강장에 서 계실 때 곧장 역 알림을 시작하던 일 —
            //   움직임 감지기가 지하철로 보고 30초 안에 탈것이 실제로 움직였을 때만 타고 가는 중으로 봄.
            //   아니면 역 입구에 닿은 것으로 보아(ipguDochak) 열차가 움직이면 저절로 역 알림을 시작
            let tg2 = TalgeotGamji.shared
            let umjigimNa = tg2.majimakTalgeot.map { Date().timeIntervalSince($0) < 30 } ?? false
            // 2.67.0 걷는 안내 중 열차를 타신 것 같아 가실 곳을 여쭌 뒤면(10분 안) 열차 안으로 봄
            let yeolchaAn = yeolchaAnTtae.map { Date().timeIntervalSince($0) < 600 } ?? false
            yeolchaAnTtae = nil
            if (tg2.chujeong == .jihacheol && umjigimNa) || yeolchaAn {
                SoriEngine.shared.mal(apMal + "타고 가시는 중이니 지하철 길을 찾아 곧장 역 알림을 시작합니다.", .jeongbo)
                // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 이용자가 지하철로 가자고 하셨으니 짐작 안내가 아님(땅 위 구간에서 차로 되돌리지 않음)
                JihacheolEngine.shared.jungganSijak(j, jadong: false) { [weak self] ok, mal in
                    GilGil.shared.cheotHwamyeon()
                    if !ok {
                        // 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 역 안내를 못 시작하면 목적지와 지하철을 담아 두고 타신 역을 여쭘
                        yj.jeonghagi(mk)
                        yj.talgeotBarojapgi(.jihacheol)
                        yj.danggyeBakkugi(.taneunJung)
                        TalgeotGamji.shared.barojapgi(.jihacheol)
                        self?.mureum = .tanYeok
                        self?.mureumTtae = Date()
                        dap((mal == JihacheolEngine.tanYeokMureum ? "" : mal + " ") + "어느 역에서 타셨습니까? 약수역처럼 말씀해 주십시오.", true)
                        return
                    }
                    dap(mal, false)
                }
                return
            }
            let ttangsok = tg2.jiha
            let buteo: Wichi? = ttangsok ? tg2.jisangJari : nil
            SoriEngine.shared.mal(apMal + "지하철 길을 찾는 중입니다.", .jeongbo)
            Task {
                let (gg, k) = await JihacheolEngine.gilChatgi(j, buteo: buteo)
                DispatchQueue.main.async {
                    if let gg = gg {
                        if ttangsok {
                            // 이미 땅속(역 안) — 걷는 안내 없이 역 입구에 닿은 것으로
                            dap(gg.mal, false)
                            AnnaeEngine.shared.jihacheolGagi(j, gg, malEopsi: true)
                            JihacheolEngine.shared.ipguDochak()
                        } else {
                            dap("\(gg.mal) 들어갈 곳은 \(gg.ipgu.ireum)입니다.", false)
                            AnnaeEngine.shared.jihacheolGagi(j, gg)
                        }
                        GilGil.shared.cheotHwamyeon()
                    } else {
                        yj.jeonghagi(mk)
                        self.mureum = .bangsik
                        self.mureumTtae = Date()
                        if k == JihacheolEngine.tanYeokMureum {
                            // 2.105.0 (261024-I59) 땅속이라 자리를 믿을 수 없으면 타실 역을 여쭘
                            yj.talgeotBarojapgi(.jihacheol)
                            self.mureum = .tanYeok
                            self.mureumTtae = Date()
                            dap(JihacheolEngine.tanYeokMal, true)
                            return
                        }
                        dap(k + " 걸어서, 차로, 버스로 가운데 어떻게 가실까요?", true)
                    }
                }
            }
        case .beoseu:
            guard let w = WichiEngine.shared.jigeum else {
                dap(apMal + "아직 위치를 잡는 중이라 가까운 정류장을 찾지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false)
                return
            }
            SoriEngine.shared.mal(apMal + "타실 버스를 찾는 중입니다.", .jeongbo)
            Task {
                // 2.516.19 (할일장 대클 114번) 가장 가까운 정류장만 말하던 것 — 몇 번 버스를 어디서 타고 어디서 내리는지부터
                if let h = await Beoseu.hanBeon(w.lat, w.lon, j.lat, j.lon) {
                    DispatchQueue.main.async {
                        Girok.shared.namgi("beoseu_gil", ["noseon": h.noseon, "tal": h.tal.ireum, "naeril": h.naeril.ireum])
                        dap(h.mal, false)
                        AnnaeEngine.shared.beoseuGagi(j, h.tal)
                        BeoseuTagi.shared.miriJeong(h)
                        GilGil.shared.cheotHwamyeon()
                    }
                    return
                }
                let r = await Beoseu.gakkaun(w.lat, w.lon)
                DispatchQueue.main.async {
                    if let jr = r?.first {
                        dap("한 번에 가는 버스를 찾지 못했습니다. 가장 가까운 정류장은 \(Beoseu.julMal(jr))입니다.", false)
                        AnnaeEngine.shared.beoseuGagi(j, jr)
                        GilGil.shared.cheotHwamyeon()
                    } else {
                        yj.jeonghagi(mk)
                        self.mureum = .bangsik
                        self.mureumTtae = Date()
                        dap("가까운 정류장을 찾지 못했습니다. 걸어서, 차로, 지하철로 가운데 어떻게 가실까요?", true)
                    }
                }
            }
        }
    }

    // MARK: 2.12.5 역 이름과 번호

    /// 한글로 적힌 번호를 숫자로 — "약수역 오 번출구" → "약수역 5번 출구"(번 뒤에 출구·출입구가 올 때만)
    /// 열셋째 과제 「삼호선」은 3호선
    static func beonhoSutja(_ t: String) -> String {
        var s = beonhoSutja1(t)
        for (k, v) in [("일", "1"), ("이", "2"), ("삼", "3"), ("사", "4"), ("오", "5"), ("육", "6"), ("칠", "7"), ("팔", "8"), ("구", "9")] {
            s = s.replacingOccurrences(of: "(?<![가-힣])\(k)\\s*호선", with: "\(v)호선", options: .regularExpression)
        }
        return s
    }
    private static func beonhoSutja1(_ t: String) -> String {
        let su: [String: String] = ["일": "1", "이": "2", "삼": "3", "사": "4", "오": "5", "육": "6", "륙": "6", "칠": "7", "팔": "8", "구": "9",
                                    "십": "10", "십일": "11", "십이": "12", "십삼": "13", "십사": "14", "십오": "15", "십육": "16",
                                    "십칠": "17", "십팔": "18", "십구": "19", "이십": "20"]
        guard let re = try? NSRegularExpression(pattern: "(?<![가-힣0-9])(이십|십[일이삼사오육륙칠팔구]?|[일이삼사오육륙칠팔구])\\s*번\\s*(?=출)") else { return t }
        var s = t
        let ns = s as NSString
        for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)).reversed() {
            let w = ns.substring(with: m.range(at: 1))
            guard let d = su[w], let r = Range(m.range, in: s) else { continue }
            s.replaceSubrange(r, with: d + "번 ")
        }
        return s
    }

    /// 역 이름을 바로잡음 — 역을 찾는 말이 아니면 nil. "제기역 2번 출구" → "제기동역 2번 출구", "제기 전철역" → "제기동역"
    static func yeokBarojapgi(_ q: String) async -> String? {
        let t = q.trimmingCharacters(in: .whitespaces)
        guard let re = try? NSRegularExpression(pattern: "^(.+?)\\s*(지하철역|전철역|지하철|전철|역)\\s*(?:(\\d{1,2})\\s*번\\s*(?:출구|출입구)?)?$") else { return nil }
        let ns = t as NSString
        guard let m = re.firstMatch(in: t, range: NSRange(location: 0, length: ns.length)) else { return nil }
        let bon = ns.substring(with: m.range(at: 1)).trimmingCharacters(in: .whitespaces)
        let beon = m.range(at: 3).location != NSNotFound ? ns.substring(with: m.range(at: 3)) : ""
        guard !bon.isEmpty, bon.count <= 10 else { return nil }
        var ireum = bon.replacingOccurrences(of: " ", with: "")
        if let o = await Chatgi.json("yeok.php", ["a": "chatgi", "q": ireum]),
           let rows = o["rows"] as? [[String: Any]] {
            let nms = rows.compactMap { $0["nm"] as? String }
            if let n = nms.first(where: { $0 == ireum }) ?? nms.first(where: { $0.hasPrefix(ireum) }) { ireum = n }
        }
        let bakkum = ireum + "역" + (beon.isEmpty ? "" : " \(beon)번 출구")
        Girok.shared.namgi("yeok_barojapgi", ["jeon": String(t.prefix(30)), "hu": bakkum])
        return bakkum
    }

    /// 가까운 역 이름(받아쓰기에 미리 알려 줄 것) — 자리가 300미터 넘게 바뀌면 새로 받음
    private var gakkaunYeok: [String] = []
    private var gakkaunYeokJari: (Double, Double)?
    private func gakkaunYeokGaengsin() {
        guard let w = WichiEngine.shared.jigeum else { return }
        if let j = gakkaunYeokJari, WichiEngine.geori(j.0, j.1, w.lat, w.lon) < 300 { return }
        gakkaunYeokJari = (w.lat, w.lon)
        Task {
            let q = ["a": "gakkaun", "lat": String(format: "%.6f", w.lat), "lon": String(format: "%.6f", w.lon)]
            guard let o = await Chatgi.json("yeok.php", q), let rows = o["rows"] as? [[String: Any]] else { return }
            var l: [String] = []
            for r in rows { if let y = r["yeok"] as? String, !l.contains(y + "역") { l.append(y + "역") } }
            DispatchQueue.main.async { self.gakkaunYeok = Array(l.prefix(12)) }
        }
    }

    /// 명령을 들을 때 받아쓰기에 미리 알려 줄 말
    private func doumMal() -> [String] {
        var l = gakkaunYeok
        l += Jeulgyeo.shared.mokrok.prefix(30).map { $0.ireum }
        l += ["출구", "번 출구", "여기가 어디야", "길 위의 음악", "라디오 틀어 줘", "뉴스 들려줘", "집으로 가자",
              "점지도 따라 가자", "점지도로 가자", "음성 안내해", "이번 역은", "역에서 탔어", "여기야", "여기 계단이야", "여기 문이야", "1호선", "2호선", "3호선", "4호선", "5호선", "6호선", "7호선", "8호선", "9호선"]   // 2.502.0 (261207) 잘못 받아 적힌 말
        return Array(l.prefix(80))
    }

    /// 되살린 이름(qB)으로 찾아 첫 곳 이름에 그 말이 들어 있으면 그것을, 아니면 뗀 이름(qA)으로
    private static func jangsoChatgi(_ qA: String, _ qB: String?) async -> (String, [Jangso]?) {
        if let b = qB, let rb = await Chatgi.jangso(b), !rb.isEmpty {
            // 뗀 이름이 한 자뿐이면(종로 → 종) 되살린 이름으로, 아니면 찾은 곳 이름에 그 말이 들어 있을 때만
            let bz = MalSajeon.ttuk(b)
            if MalSajeon.ttuk(qA).count <= 1 || rb.prefix(3).contains(where: { MalSajeon.ttuk($0.ireum).contains(bz) }) {
                return (b, rb)
            }
        }
        return (qA, await Chatgi.jangso(qA))
    }

    // MARK: 영상통화

    /// 해설사·봉사자·명단의 이름이 바로 들리면 곧장 요청 — 하면 참
    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 이름과 별명으로 찾음(뒤에 붙은 님·씨·에게·한테·께·이·을·를은 떼고, 없으면 자모가 비슷한 이름),
    ///   여러 분이 똑같이 맞으면 한 번 여쭘. 요청하면 영상통화서비스 화면을 엶(안드로이드와 같게)
    private func gingeupJikjeop(_ z: String, _ t: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        if z.contains("해설") {
            mureum = .eopseum
            dap("", false)
            GinGeup.shared.hwamyeonYeolgi()
            GinGeup.shared.yocheong(.haeseolsa)
            return true
        }
        if z.contains("봉사") {
            mureum = .eopseum
            dap("", false)
            GinGeup.shared.hwamyeonYeolgi()
            GinGeup.shared.yocheong(.haebong)
            return true
        }
        let mat = Jiin.shared.malChatgi(t)
        if mat.count == 1, let m = mat.first {
            mureum = .eopseum
            dap("", false)
            GinGeup.shared.hwamyeonYeolgi()
            GinGeup.shared.yocheong(.jiin, m.saram, byeol: m.byeol)
            return true
        }
        if mat.count > 1, let m = mat.first {
            mureum = .galrae
            mureumTtae = Date()
            let su = [2: "두", 3: "세", 4: "네"][mat.count] ?? "\(mat.count)"
            let ireumdeul = mat.map { "\($0.saram.name) 님" }.joined(separator: ", ")
            dap("\(m.mal)\(MalHagi.i(m.mal)) \(su) 분입니다. \(ireumdeul) 가운데 누구에게 요청할까요?", true)
            return true
        }
        return false
    }

    /// 누구에게 요청할지 여쭘(명단을 먼저 받아 봄)
    private func gingeup(_ t: String, _ dap: @escaping (String, Bool) -> Void) {
        let z = MalSajeon.ttuk(t)
        Task {
            if Jiin.shared.mokrok.isEmpty { await Jiin.shared.bureogi() }
            DispatchQueue.main.async {
                if self.gingeupJikjeop(z, t, dap) { return }
                let l = Jiin.shared.mokrok
                self.mureum = .galrae
                self.mureumTtae = Date()
                if z.contains("가족") || z.contains("지인") {
                    if l.isEmpty {
                        dap("가족·지인 명단이 비어 있습니다. 설정 탭의 가족·지인 명단에서 먼저 등록해 주십시오. 자원봉사자나 현장영상해설사에게 요청하시려면 말씀해 주십시오.", true)
                    } else {
                        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 열 분까지, 별명이 있으면 첫 별명을 함께(「홍길동 님, 큰딸」)
                        let mok = l.prefix(Jiin.HANDO_SU).map { s -> String in
                            if let b = Jiin.shared.byeol(s.id).first { return "\(s.name) 님, \(b)" }
                            return "\(s.name) 님"
                        }
                        dap("가족·지인 가운데 누구에게 요청할까요? " + mok.joined(separator: ". ") + ".", true)
                    }
                } else {
                    dap("\(self.ho), 누구에게 요청할까요? 가족·지인이면 이름을, 아니면 자원봉사자나 현장영상해설사라고 말씀해 주십시오.", true)
                }
            }
        }
    }

    // MARK: 콜

    private func kolJong(_ alts: [String]) -> String? {
        if sajeon.itda(alts, "kol_jangaein") { return "jangaein" }
        if sajeon.itda(alts, "kol_nabi") { return "nabi" }
        if sajeon.itda(alts, "kol_bokji") { return "bokji" }
        if alts.contains(where: { $0.replacingOccurrences(of: " ", with: "").contains("콜택시") }) { return "jangaein" }   // 2.83.0 (261016-I37, 이사장님 승인 2026-10-16 「2」) 「콜택시」만 하셔도 교통약자 콜(안드로이드와 같음)
        return nil
    }

    private func kolMutgi() -> String {
        let l = sajeon.kolDeul()
        if l.isEmpty { return sajeon.kolJiyeokMal() }
        return sajeon.kolJiyeokMal() + " 어디에 전화할까요? " + l.prefix(5).map { $0.ireum }.joined(separator: ", ") + " 가운데 말씀해 주십시오. 복지콜이라고만 하셔도 이 지역 센터로 겁니다."
    }

    /// 2.60.0 곳 이름 같은 말인가(코스·입구·산책로·공원·출구·정류장·광장·시장·병원·센터·둘레길)
    static func jangsoGateunMal(_ t: String) -> Bool {
        ["코스", "입구", "산책로", "공원", "출구", "정류장", "광장", "시장", "병원", "센터", "둘레길", "주차장", "매표소"].contains { t.contains($0) }
    }

    /// 2.60.0 곳 이름으로 찾지 않을 한 마디(맞장구·망설임·대답)
    static let geunyangMalDeul: Set<String> = ["그럼", "그럼요", "그래", "그래요", "그래그래", "그래서", "그러면", "그러니까", "그렇지", "그렇죠", "그렇구나",
        "응", "응응", "어", "어어", "음", "음음", "으음", "글쎄", "글쎄요",
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「됐어」「됐어요」는 뺌 — 맞장구가 아니라 아니오·그만으로 받음(「네, 말씀하십시오」라 하던 일)
        "좋아", "좋아요", "알았어", "알았어요", "알겠어", "알겠어요", "알겠습니다", "맞아", "맞아요", "오케이", "잠깐", "잠깐만",
        "뭐", "뭐야", "왜", "저기", "저기요", "있잖아", "여보세요", "나는그래", "아", "아아", "에", "야", "자", "참", "글쎄다", "그래서요",
        // 2.503.0 (261209, 이사장님 승인 「1」) 대답 말 — 곳 이름으로 찾지 않음(12-09 진주 「넵」, 「너」)
        "넵", "넹", "녜", "넵넵", "넹넹", "네엡", "예압", "웅", "웅웅", "엉", "너", "니", "넌"]
    static func geunyangMal(_ z: String) -> Bool {
        geunyangMalDeul.contains(z)
    }

    // MARK: 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 네·아니오는 말 전체로만 — 안드로이드 MalHagi.hwaginDap 과 같은 낱말, 같은 잣대

    enum HwaginDap { case ye, ani }
    /// 네로 받는 말(띄어쓰기를 뺀 꼴)
    static let yeMalDeul: [String] = ["네", "예", "응", "그래", "그래요", "좋아", "좋아요", "맞아", "맞아요", "그렇게해", "그렇게해줘",
        "가자", "안내해", "안내해줘", "걸어줘", "전화해", "전화해줘", "부탁해", "오케이", "네네", "응응", "예예", "그럼요",
        // 2.503.0 (261209, 이사장님 승인 「1」) 「넵」을 네로 알아듣지 못하고 곳 이름으로 찾아 287킬로 밖을 말씀드린 일(12-09 진주)
        "넵", "넹", "녜", "넵넵", "넹넹", "네엡", "예압", "웅", "웅웅", "엉"]
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 배차되었다는 대답인가 — 「배차됐어」「배차 됐어」「배차되었어」(알아들은 말 가운데 하나라도)
    static func baechaDapMal(_ alts: [String]) -> Bool {
        alts.contains { a in
            let z = MalSajeon.ttuk(a)
            return z.count <= 12 && (z.contains("배차됐") || z.contains("배차되었") || z.contains("배차돼"))
        }
    }

    /// 아니오로 받는 말(띄어쓰기를 뺀 꼴)
    static let aniMalDeul: [String] = ["아니", "아니요", "아니오", "아뇨", "됐어", "안해", "싫어", "그만", "하지마"]
    /// 대답 낱말 뒤에 붙어도 되는 끝 글자(두 자까지) — 「네요」「아니야」는 받고 「응급실」「예술」「네거리」는 받지 않음
    private static let kkoriGeulja: Set<Character> = ["요", "네", "예", "응", "죠", "지", "야", "어", "에", "해", "줘", "다", "니", "세", "용", "여"]

    /// 한 마디가 네인가 아니오인가 — 말 전체가 대답 낱말이거나, 대답 낱말 뒤에 끝 글자 두 자까지, 또는 대답 낱말 둘(네 좋아요)
    static func hwaginDap1(_ z0: String) -> HwaginDap? {
        let z = MalSajeon.ttuk(z0)
        guard !z.isEmpty else { return nil }
        if aniMalDeul.contains(z) { return .ani }
        if yeMalDeul.contains(z) { return .ye }
        let mokrok: [([String], HwaginDap)] = [(aniMalDeul, .ani), (yeMalDeul, .ye)]
        for (l, d) in mokrok {
            for w in l.sorted(by: { $0.count > $1.count }) where z.hasPrefix(w) {
                let kkori = String(z.dropFirst(w.count))
                if kkori.count <= 2 && kkori.allSatisfy({ kkoriGeulja.contains($0) }) { return d }
                if l.contains(kkori) || (d == .ye && ["알겠어", "알겠어요", "알겠습니다", "알았어", "알았어요"].contains(kkori)) { return d }
            }
        }
        return nil
    }

    /// 알아들은 말(맨 앞의 것)이 네인가 아니오인가 — 다른 후보 말로는 셈하지 않음
    /// 빌드 12 (이사장님 12-24 15시 34분 승인, 부산 E06D 「괘법동 동사무소」 신고) 「목적지 ○○」「○○ 출발(한다)」「○○로 출발」을 「○○로 가자」로 다듬음
    static func gilMalDadeum(_ t: String) -> String {
        var m = t.trimmingCharacters(in: CharacterSet(charactersIn: " .?!"))
        if m.hasPrefix("목적지") {
            let n = m.dropFirst(3).trimmingCharacters(in: CharacterSet(charactersIn: " 는은:"))
            let mak = ["바꿔", "변경", "어디", "취소", "지워", "알려", "뭐", "말해"]
            if n.count >= 2, !mak.contains(where: { n.contains($0) }) { return n + "로 가자" }
            return t
        }
        for kkori in ["으로 출발합니다", "로 출발합니다", "으로 출발한다", "로 출발한다", "으로 출발해", "로 출발해", "으로 출발", "로 출발", " 출발합니다", " 출발한다", " 출발해", " 출발"] where m.hasSuffix(kkori) {
            m = String(m.dropLast(kkori.count)).trimmingCharacters(in: .whitespaces)
            if m.count >= 2, !["지금", "이제", "그럼", "자", "다시", "빨리"].contains(m) { return m + "로 가자" }
            return t
        }
        return t
    }

    /// 빌드 12 곳을 찾은 바로 뒤 「출발」「가자」「안내해」「데려가」「길 알려 줘」— 그곳으로 길 안내
    /// 2.516.4 과제 16(이사장님 12-25 12시 51분 「대전」 뒤 「대전 현충원까지 가자」에 대전역 동광장으로 간 일) — 가자는 말에 앞서 찾은 곳과 다른 이름이 들었는가
    static func saeIreumItda(_ z: String, _ got: String) -> Bool {
        var n = z
        for w in ["출발해", "출발", "가자", "가요", "갈게", "갈래", "안내해줘", "안내해", "안내하", "데려가줘", "데려가", "데려다줘", "데려다", "길알려줘", "길알려", "길좀알려줘", "길안내", "가줘", "가주세요",
                  "그대로", "그리로", "거기로", "거기", "그곳으로", "그곳", "여기로", "이곳으로", "지금", "바로", "얼른", "빨리", "네", "예", "응", "그래", "좋아", "까지", "으로", "로"] {
            n = n.replacingOccurrences(of: w, with: "")
        }
        guard n.count >= 2 else { return false }
        let g = MalSajeon.ttuk(got)
        return !g.contains(n) && !n.contains(g)
    }
    /// 2.516.4 과제 16 — 말씀하신 말에 없는 교차로·사거리·정류장·입구 같은 이름은 뒤로(12-25 「국립 현충원」에 「국립현충원교차로」가 먼저 나온 일)
    static func huboJeongni(_ l: [Jangso], _ q: String) -> [Jangso] {
        let qz = MalSajeon.ttuk(q)
        let dwi = ["교차로", "사거리", "삼거리", "오거리", "입구", "정류장", "정류소", "버스정류장", "주차장", "출구", "네거리", "충전소", "별관", "영업점", "우체국", "대리점"]
        func naeryeo(_ j: Jangso) -> Bool { let n = MalSajeon.ttuk(j.ireum); return dwi.contains { n.hasSuffix($0) && !qz.contains($0) } }
        // 2.516.6 (12-26 「부산 중구청 가자」에 전기차충전소를 잡던 일) 특별시·광역시를 뗀 이름이 말씀과 똑같은 곳이 맨 먼저
        func ppaen(_ s: String) -> String { ["특별자치시", "특별자치도", "특별시", "광역시"].reduce(s) { $0.replacingOccurrences(of: $1, with: "") } }
        func ttok(_ j: Jangso) -> Bool { ppaen(MalSajeon.ttuk(j.ireum)) == ppaen(qz) || GotGoreugi.gateun(j.ireum, q) }   // 2.516.19 서울신라호텔과 신라호텔은 같은 이름 — 86킬로미터 떨어진 곳이 앞서던 일
        let na = l.filter { !ttok($0) }
        return l.filter { ttok($0) } + na.filter { !naeryeo($0) } + na.filter { naeryeo($0) }
    }
    /// 시·도(주소 첫 낱말)
    static func sido(_ j: Jangso) -> String { String(j.juso.split(separator: " ").first ?? "") }
    static func jiyeokMalHaetna(_ q: String) -> Bool {
        let qz = MalSajeon.ttuk(q)
        return ["서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종", "경기", "강원", "충북", "충남", "충청", "전북", "전남", "전라", "경북", "경남", "경상", "제주",
                "수원", "성남", "고양", "용인", "창원", "청주", "천안", "전주", "포항", "아산", "춘천", "원주", "강릉", "여수", "목포", "순천", "김해", "구미", "진주", "동작", "유성"].contains { qz.contains($0) }
    }
    /// 다른 시·도에 이름이 비슷한 곳이 함께 찾아졌고 지역을 말씀하지 않으셨으면 — 첫 곳 이름 앞에 「서울 동작구」처럼 지역을 붙임
    static func jiyeokBuchim(_ h: Jangso, _ l: [Jangso], _ q: String) -> String {
        guard !jiyeokMalHaetna(q), let d = l.first(where: { $0.id != h.id && sido($0) != sido(h) && !sido($0).isEmpty }), !sido(h).isEmpty else { return "" }
        _ = d
        let t = h.juso.split(separator: " ").prefix(2).joined(separator: " ")
        return t.isEmpty ? "" : t + " "
    }
    /// 그리고 다른 지역의 비슷한 곳을 한 줄로 알려 드림 — 그곳이면 지역 이름을 말씀하시면 됨
    static func dareunJiyeokMal(_ h: Jangso, _ l: [Jangso], _ q: String) -> String {
        guard !jiyeokMalHaetna(q), let d = l.first(where: { $0.id != h.id && sido($0) != sido(h) && !sido($0).isEmpty }), !sido(h).isEmpty else { return "" }
        let t = d.juso.split(separator: " ").prefix(2).joined(separator: " ")
        return " \(t) \(d.ireum)도 있습니다. 그곳이시면 \(sido(d)) 쪽이라고 말씀해 주십시오."
    }

    static func gajaMal(_ z: String) -> Bool {
        z.count <= 12 && ["출발", "가자", "가요", "갈게", "갈래", "안내해", "안내하", "데려가", "데려다", "길알려", "길좀알려", "길안내", "가줘", "가주세요", "출발해"].contains(where: { z.contains($0) })
    }
    /// 빌드 12 「예 알려 주세요」「네 말해 줘」처럼 예로 시작하는 대답
    static func yeSijak(_ z: String) -> Bool {
        z.count <= 14 && ["예", "네", "응", "그래", "좋아"].contains(where: { z.hasPrefix($0) }) && !["아니", "싫", "됐어", "괜찮"].contains(where: { z.contains($0) })
    }

    static func hwaginDap(_ alts: [String]) -> HwaginDap? {
        guard let a = alts.first else { return nil }
        return hwaginDap1(a)
    }

    /// 2.117.0 건널목·계단을 묻는 말이면 그 갈래("건널목"·"계단")
    static func guganMuneun(_ z: String) -> String? {
        // 일정을 묻는 중이거나 일정·길 고르기 말이면 받지 않음(「내일 계단 청소 일정 있어」, 「계단 없는 길로 안내해 줘」)
        if Iljeong.shared.mureumItda || ["일정", "약속", "스케줄", "캘린더", "달력", "가자", "안내", "길로"].contains(where: { z.contains($0) }) { return nil }
        let gal: String
        if z.contains("횡단보도") || z.contains("건널목") { gal = "건널목" } else if z.contains("계단") { gal = "계단" } else { return nil }
        let mut = ["어디", "있", "몇", "말", "얘기", "애기", "알려", "왜", "안해", "언제", "나와", "남았", "멀어", "가까", "없"].contains { z.contains($0) }
        return (mut || z.count <= 6) && z.count <= 30 ? gal : nil
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 콜을 취소했다는 말 — "콜 취소", "콜 취소했어", "택시 취소", "복지콜 취소했어"
    static func kolChwisoMal(_ z: String) -> Bool {
        (z.contains("콜") || z.contains("택시")) && z.contains("취소") && z.count <= 12
    }

    /// 2.141.0 (261126) 판 번호를 묻는 말
    static func panMal(_ z: String) -> Bool {
        guard z.count <= 16 else { return false }
        return z.contains("버전") || z.contains("몇판") || z.contains("판번호") || z.contains("몇번째판")
    }

    /// 2.142.0 (261126) 이번 판이 언제 나왔느냐는 말 — 판·버전이 들었거나, 바로 앞에 판을 말씀드렸을 때만
    static func panNalMal(_ z: String, _ apDap: String) -> Bool {
        guard z.count <= 16 else { return false }
        let eonje = z.contains("언제나왔") || z.contains("언제나온") || z.contains("언제만들") || z.contains("언제새로") || z.contains("언제바뀌")
        guard eonje else { return false }
        return z.contains("버전") || z.contains("판") || z.contains("길눈") || apDap.hasPrefix("지금 쓰시는 길눈은")
    }

    /// 2.142.0 짓기 번호(261126-I96)에서 나온 날(2026년 11월 26일)
    static func bildNal(_ b: String) -> String {
        let d = Array(b.prefix(6))
        guard d.count == 6, d.allSatisfy({ $0.isNumber }), let y = Int(String(d[0...1])), let m = Int(String(d[2...3])), let dd = Int(String(d[4...5])) else { return "최근" }
        return "20\(String(format: "%02d", y))년 \(m)월 \(dd)일"
    }

    /// 2.142.0 (261126) 길눈 안내에 대한 소감·칭찬(「안내 잘했어」, 「수고했어」, 「잘 안내한 것 같아」) — 고마워·됐어는 그만하자는 말로 따로 다룸
    static func sogamMal(_ z: String) -> Bool {
        guard z.count <= 20, !z.contains("건의") else { return false }
        if z.contains("잘안내") || z.contains("안내잘") || z.contains("안내를잘") || z.contains("길잘찾") || z.contains("잘데려") { return true }
        let k = ["잘했어", "잘했다", "잘했네", "잘했어요", "수고했어", "수고했다", "수고했어요", "수고많았어", "잘하네", "잘한다", "최고야", "훌륭해", "멋지다", "멋져"]
        return k.contains { z == $0 || z == "길눈아" + $0 || z == "길눈" + $0 }
    }

    /// 2.141.0 (261126) 지금 떠나지 않으신다는 말(이따가·조금 후에·나중에 + 가자·갈게)
    static func najungMal(_ z: String) -> Bool {
        guard z.count <= 16 else { return false }
        let ttae = ["이따가", "이따", "조금후에", "조금후", "조금있다가", "조금있다", "좀있다가", "좀있다", "좀이따", "나중에", "잠시후에", "잠시후", "있다가", "이따가요"]
        let ga = ["가자", "갈게", "갈께", "갈래", "가요", "갈거야", "갈께요", "갈게요", "가께", "가"]
        for a in ttae where z.hasPrefix(a) {
            let r = String(z.dropFirst(a.count))
            if r.isEmpty || ga.contains(r) { return true }
        }
        return false
    }

    /// 2.141.0 (261126) 말벗에게 보낼 묻는 말인가 — 가실 곳을 여쭌 뒤에도 곳 이름이 아니라 말벗에게
    static func malbeotMal(_ t: String) -> Bool {
        let z = MalSajeon.ttuk(t)
        if z.isEmpty { return false }
        if MalHagi.jangsoGateunMal(t) { return false }   // 공원·센터·시장 같은 곳 이름은 곳으로
        if MalHagi.mutneunMal(t) { return true }
        let cheot = t.split(separator: " ").first.map(String.init) ?? ""
        if ["너", "니", "넌", "네가", "니가", "너는", "너도", "니는", "너가"].contains(cheot) { return true }
        if ["뭐야", "뭐니", "뭔데", "뭐냐", "누구", "무엇", "무슨", "왜", "언제", "할수있", "버전", "어떻게돼", "어때"].contains(where: { z.contains($0) }) { return true }
        return ["냐", "냐고", "니", "나요", "까", "까요", "는데"].contains(where: { z.hasSuffix($0) })
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 묻는 말인가 — 곳 이름으로 다시 찾지 않음
    static func mutneunMal(_ t: String) -> Bool {
        let z = MalSajeon.ttuk(t)
        return ["어때", "알려줘", "어떻게", "얼마", "가격", "예약", "몇시"].contains { z.contains($0) }
    }

    /// 2.60.0 목적지를 바꾸자는 말("변경", "목적지 변경", "목적지 바꿔", "다른 데로 바꿔")
    static func byeongyeongMal(_ z: String) -> Bool {
        if ["변경", "변경해", "변경해줘", "바꿔", "바꿔줘", "바꾸자", "목적지", "목적지변경", "목적지바꿔", "목적지바꿔줘", "목적지바꾸자", "목적지변경해줘",
            "목적지를변경", "목적지를바꿔", "목적지를바꿔줘", "목적지를변경해줘", "가는곳바꿔", "가는곳변경", "다른곳으로바꿔", "다른데로바꿔"].contains(z) { return true }
        return z.count <= 10 && (z.hasPrefix("목적지") || z.hasPrefix("가는곳")) && (z.contains("변경") || z.contains("바꿔") || z.contains("바꾸"))
    }

    /// 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 「○○에 전화할까요?」를 여쭌 때만 — 말끝이 네·예·응이거나(아니가 없을 때), 다시 거는 말·「통화」면 네로 받음
    static func kolHwaginNe(_ alts: [String]) -> Bool {
        guard let a = alts.first else { return false }
        let z = MalSajeon.ttuk(a)
        guard !z.isEmpty, z.count <= 20, !z.contains("아니"), !z.contains("취소"), !z.contains("하지마"), !z.contains("말고") else { return false }
        if ["네", "예", "응", "네네", "예예", "네요", "예요", "넵", "넹"].contains(where: { z.hasSuffix($0) }) { return true }   // 2.503.0 넵·넹
        if z.contains("통화") { return true }
        return kolBureumMal([a])
    }

    /// 2.60.0 부르는 말인가 — 전화·불러·걸어·연결·호출·콜 해
    static func kolBureumMal(_ alts: [String]) -> Bool {
        alts.contains { a in
            let z = MalSajeon.ttuk(a)
            return ["전화", "불러", "부르", "걸어", "걸자", "걸까", "연결", "호출", "콜해", "콜좀", "콜불", "잡아", "요청"].contains { z.contains($0) }
        }
    }

    /// 2.60.0 (261009-I14, 이사장님 승인) 콜에 걸기 전 — 3시간 안에 이미 부르셨으면 형편을 알려 드리고, 걸 때는 늘 한 번 여쭘
    private func kolHwaginMutgi(jong: String?, k k0: KolBeonho?, bureum: Bool, _ dap: @escaping (String, Bool) -> Void) {
        var k = k0
        if k == nil, let jong = jong { k = sajeon.kolChatgi(jong) }
        guard let kk = k else {
            if let jong = jong { kolGeolgi(jong, dap) }   // 이 지역 목록에 없음 등의 대답
            return
        }
        var hyeongpyeon = ""
        // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 실제로 통화가 이어졌거나 결과를 아는 기록만 「○시에 전화하셨습니다」로 알림(걸지 못한 시도로 되묻지 않게)
        if let h = ChaBureugi.shared.choegeun, h.yeongyeol == true || h.gyeolgwa != nil || h.tan != nil {
            let cal = Calendar.current
            let si = JeonggiHochul.sigakMal(cal.component(.hour, from: h.ttae), cal.component(.minute, from: h.ttae))
            hyeongpyeon = "\(si)에 \(h.ireum)에 전화하셨습니다. "
            if h.tan != nil { hyeongpyeon += "지금 차에 타고 계신 것으로 압니다. " }
            else if h.gyeolgwa == "baecha" { hyeongpyeon += "배차되어 차를 기다리시는 중입니다. " }
            else if h.gyeolgwa == "gidarim" { hyeongpyeon += "기다리라고 해서 기다리시는 중입니다. " }
        }
        if !bureum && !hyeongpyeon.isEmpty {
            mureum = .eopseum
            dap(hyeongpyeon + "다시 거시려면 \(kk.ireum)에 전화해 줘라고 말씀해 주십시오.", false)
            return
        }
        kolDaegi = kk
        mureum = .kolHwagin
        mureumTtae = Date()
        dap(hyeongpyeon + (hyeongpyeon.isEmpty ? "" : "그래도 다시 ") + "\(kk.ireum)에 전화할까요?", true)
    }

    private func kolGeolgi(_ jong: String, _ dap: @escaping (String, Bool) -> Void) {
        guard let k = sajeon.kolChatgi(jong) else {
            if sajeon.kolDeul().isEmpty { dap(sajeon.kolJiyeokMal(), false); return }
            dap("그 콜은 이 지역 목록에 없습니다. 콜 번호 알려 줘라고 말씀하시면 이 지역 번호를 읽어 드립니다.", false)
            return
        }
        Girok.shared.namgi("malhagi_kol", ["k": jong])
        kolGeolgiK(k, dap)
    }

    /// 2.39.0 고른 콜에 바로 걸기(지역 이름을 함께 알려 드림)
    /// 2.516.4 과제 11 — 비상을 알리는 말인가(비상구·비상계단·비상등처럼 곳 이름은 뺌)
    static func bisangMal(_ z0: String) -> Bool {
        // 2.516.18 (이사장님 12-30 20시 36분) 119·구급차를 부르는 말, 「119」만 하신 말도 비상. 비상벨·응급실은 곳을 찾는 말이라 빼고 봄
        let b = ilIlGu(z0)
        if geupMal(z0) || ["119", "119요", "119야"].contains(b) { return true }
        if b.range(of: geupMala, options: .regularExpression) != nil || ["영어", "일본어", "중국어", "번역", "통역"].contains(where: { b.contains($0) }) { return false }
        if ["비상구", "비상계단", "비상등", "비상문", "비상깜빡이", "비상금", "비상약", "응급처치"].contains(where: { z0.contains($0) }) { return false }
        let z = z0.replacingOccurrences(of: "안전비상벨", with: "").replacingOccurrences(of: "비상벨", with: "").replacingOccurrences(of: "응급실", with: "")
        return ["비상", "위급", "응급", "위험해", "살려줘", "살려주세요", "사람살려", "다쳤어", "쓰러졌"].contains(where: { z.contains($0) })
    }

    private func bisangMutgi(_ t: String, _ dap: @escaping (String, Bool) -> Void) {
        hwaginBiugi()
        kolDaegi = KolBeonho(ireum: "119", jeonhwa: "119", bigo: "bisang")
        mureum = .kolHwagin
        mureumTtae = Date()
        bisangTtae = Date()
        Girok.shared.namgi("bisang_mureum", ["mal": String(t.prefix(20))])
        let gos = AnnaeEngine.shared.majimakGil.isEmpty ? "" : " 지금 계신 곳은 \(AnnaeEngine.shared.majimakGil) 근처입니다."
        dap("119에 전화할까요? 네라고 하시면 바로 겁니다.\(gos) 가족이나 해설사를 부르시려면 도와줘라고 말씀해 주십시오.", true)
    }
    private static func ilIlGu(_ z: String) -> String { z.replacingOccurrences(of: "일일구", with: "119").replacingOccurrences(of: "백십구", with: "119") }
    /// 2.516.18 다른 물음에 걸려 있어도 받을 급한 말 — 119·구급차를 부르는 말과 살려 줘. 버스 119번처럼 번호로 쓰신 말은 뺌(안드로이드와 같음)
    private static let geupMala = "(부르|불러주|전화하|전화걸|걸|신고하|연결하|호출하|보내)지(마|말|않)|안(불러|걸어|보내)|(119|구급차|앰뷸런스|소방차)(는|은|가|이|에|도)?(전화는|전화)?필요(는|가)?없|(전화|신고|연결|호출)안(해|하)"
    private static let geupDarun = "119(번지|번|동|호|층|길|버스|노선|정류|미터|킬로|안전|센터|소방|구조대)|전화번호|영어|일본어|중국어|러시아|스페인|프랑스|독일|베트남|번역|통역|뭐라고|노래|동요|불렀|해줬|불러줬"
    private static let geupYocheong = "119(에|에다|로|를|을|좀|한테|에게|구급차|구급대|정말로|빨리|얼른|당장|제발|지금|바로)*(불러|부르|전화(해|좀|걸|부탁)|걸어|걸자|연결(해|좀)|호출(해|좀)|신고(해|좀)|도와)"
    private static let geupCha = "(구급차|앰뷸런스|앰블런스|엠뷸런스|응급차|소방차)(를|을|좀|빨리|얼른|당장|제발|지금|바로)*(불러|부르|호출(해|좀)|보내|와줘|필요(해|합|하))"
    static func geupMal(_ z0: String) -> Bool {
        let z = ilIlGu(z0)
        func it(_ p: String) -> Bool { z.range(of: p, options: .regularExpression) != nil }
        if z.count > 40 || it(geupMala) || it(geupDarun) { return false }
        if z.count <= 20 && ["살려줘", "살려주세요", "사람살려"].contains(where: { z.contains($0) }) { return true }
        return it(geupYocheong) || it(geupCha)
    }
    // MARK: 2.516.18 둘째 과제 「그만」 (이사장님 12-30 22시 31분 「1번으로해야지」·23시 21분 「1」, 안드로이드와 같음)
    //   「그만」은 하던 말과 여쭙던 것만 거두고 길 안내는 계속, 안내를 마치는 말은 「안내 끝」. 앞에 다른 말이 붙은 「라디오 그만」·「콜 취소」는 그 기능이 받음
    private static let geumanGyu = "^(아|야|이제|좀|잠깐|됐어|제발)?(그만|그만해|그만해줘|그만하자|그만말해|그만둬|취소|취소해|취소해줘|멈춰|멈춰줘|멈춰봐|조용히해|조용히|조용히좀해|조용히해줘|말그만|말그만해|말멈춰)(요|주세요)?$"
    private static let kkeutGyu = "^(길|차안|지금|이제|결론)?(안내|길안내|여정|목적지)(를|을|좀|은)?(끝|끝내|끝내줘|끝내자|종료|종료해|종료해줘|종료할게요|그만|그만해|그만해줘|취소|취소해|취소해줘|멈춰|멈춰줘|마쳐|마쳐줘|꺼|꺼줘)(요|주세요)?$|^(종료|종료해|종료해줘|종료할게요|끝내|끝내줘|끝낼게)(요|주세요)?$|^(이제)?(그만가자|그만가|그만갈래|안갈래|가지말자)$"
    static func geumanMan(_ z: String) -> Bool { z.range(of: geumanGyu, options: .regularExpression) != nil }
    static func kkeutMal(_ z: String) -> Bool { z.range(of: kkeutGyu, options: .regularExpression) != nil }
    /// 지금 길을 안내하는 중인가(어떻게 가실지 여쭙기만 한 것은 아님)
    static var gilAnnaeJung: Bool {
        if let y = YeojeongEngine.shared.jigeum, y.danggye != .dochak, y.danggye != .eotteoke { return true }
        return JeomEngine.shared.muleum != nil || JeomEngine.shared.bulleoneun || JeomEngine.shared.georeoJung || JeomEngine.shared.tagoGaneunJung || DoeEngine.shared.sangtae == .annae
            || MalgilEngine.shared.geotneun || MunIkkeulgi.shared.ikkeuneunJung
    }
    private var gyesokTtae = Date.distantPast
    /// 안내하는 중이면 「길 안내는 계속합니다」 — 마치는 법은 10분에 한 번만
    private func gyesokMal() -> String {
        guard MalHagi.gilAnnaeJung else { return "" }
        let gin = Date().timeIntervalSince(gyesokTtae) > 600
        if gin { gyesokTtae = Date() }
        return "길 안내는 계속합니다." + (gin ? " 마치시려면 안내 끝이라고 말씀하십시오." : "")
    }

    /// 「119에 전화할까요?」의 대답 — 네면 참, 아니오면 거짓, 다른 말이면 nil
    static func bisangDap(_ z0: String) -> Bool? {
        let z = ilIlGu(z0)
        if z.range(of: geupMala, options: .regularExpression) != nil { return false }
        if geupMal(z) { return true }
        switch hwaginDap1(z) { case .some(.ye): return true; case .some(.ani): return false; default: break }
        if ["아니", "취소", "그만", "지마", "됐어", "괜찮"].contains(where: { z.contains($0) }) { return false }
        if z.count <= 8 && !z.contains("모르") && ["네", "예", "응", "넵"].contains(where: { z.hasSuffix($0) }) { return true }
        return ["불러", "불러줘", "불러주세요", "전화해", "전화해줘", "전화해주세요", "걸어", "걸어줘", "걸어주세요", "빨리", "얼른", "빨리불러줘", "빨리걸어줘", "빨리전화해줘", "통화"].contains(z) ? true : nil
    }

    private func kolGeolgiK(_ k: KolBeonho, _ dap: @escaping (String, Bool) -> Void) {
        // 2.516.4 과제 11 — 119는 차 부르기를 거치지 않고 바로 겁니다. 아이폰은 앱이 거는 전화에 확인 단추를 꼭 띄우므로 그 단추를 안내
        if k.bigo == "bisang" {
            Girok.shared.namgi("bisang_georeum", [:])
            dap("119에 겁니다. 화면에 통화 확인이 뜨면 화면 아래쪽 통화 단추를 두 번 누르십시오.", false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { if let u = URL(string: "tel://119") { UIApplication.shared.open(u) } }
            return
        }
        // 2.502.0 (261206) 역무원·공항·터미널 번호는 차 부르기 기록에 넣지 않고 따로 겁니다
        if YeokJeonhwa.geolgiInga(k) { YeokJeonhwa.shared.geolgi(k, dap: dap); return }
        Girok.shared.namgi("malhagi_kol_georeum", ["ireum": k.ireum])
        // 2.58.0 차 부르기 엔진으로 — 기록을 남기고, 상담원께 말할 것을 들려 드린 뒤 겁니다
        ChaBureugi.shared.geolgi(k, dap: dap)
    }

    // MARK: 돕는 말

    /// 남은 거리와 대략 걸리는 시간(길 막힘은 넣지 못한 셈)
    /// 2.92.0 (261017-I46, 이사장님 승인 2026-10-17) 「차에 탔어, 집까지 얼마나 걸리겠니」 — 차로 가시면 지금 길 상황(카카오 길찾기, 협회 서버 sigan.php)으로,
    ///   기차는 맞춘 열차의 도착 예정 시각으로 답함(웹 길눈 2026-09-17에서 옮김). 못 받으면 예전처럼 거리로 어림
    private func geollineunDap(_ dap: @escaping (String, Bool) -> Void) {
        guard let y = YeojeongEngine.shared.jigeum, let w = WichiEngine.shared.jigeum else { dap(geollineunMal(), false); return }
        let t = YeojeongEngine.shared.talgeot
        if t == .gicha, let dy = GichaAnnae.shared.dochakYejeong {
            dap("타신 열차는 \(dy.0)에 \(GichaAnnae.shared.sigakMalHagi(dy.1))에 도착할 예정입니다. " + geollineunMal().replacingOccurrences(of: " 길 막힘은 넣지 못한 셈입니다.", with: ""), false)
            return
        }
        guard t == .cha || t == .beoseu || t == .gosokbeoseu || (t == .georeum && WichiEngine.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon) > 3000) else { dap(geollineunMal(), false); return }
        let q = ["la1": String(format: "%.6f", w.lat), "lo1": String(format: "%.6f", w.lon),
                 "la2": String(format: "%.6f", y.mokjeok.lat), "lo2": String(format: "%.6f", y.mokjeok.lon)]
        Task {
            let o = await Chatgi.json("sigan.php", q)
            await MainActor.run {
                guard let o = o, (o["ok"] as? Bool) == true, let sec = Chatgi.su(o["sec"]), let mt = Chatgi.su(o["meter"]) else {
                    dap(self.geollineunMal(), false); return
                }
                let bun = max(1, Int((sec / 60).rounded()))
                let bunMal = bun < 60 ? "\(bun)분" : (bun % 60 == 0 ? "\(bun / 60)시간" : "\(bun / 60)시간 \(bun % 60)분")
                let deo = t == .beoseu ? " 버스는 정류장마다 서므로 이보다 더 걸립니다." : ""
                dap("\(y.mokjeok.ireum)까지 차로 가는 길로 \(Annae.geoMal(mt)), 지금 길 상황으로 약 \(bunMal) 걸립니다.\(deo)", false)
            }
        }
    }

    private func geollineunMal() -> String {
        guard let y = YeojeongEngine.shared.jigeum else { return "아직 가시는 곳이 없습니다." }
        guard let w = WichiEngine.shared.jigeum else { return "아직 위치를 잡는 중입니다. 잠시 뒤 다시 물어 주십시오." }
        let d = WichiEngine.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
        let t = YeojeongEngine.shared.talgeot
        let sokdo: Double
        let doragam: Double
        switch t {
        case .georeum: sokdo = 1.1; doragam = 1.3
        case .jihacheol: sokdo = 8.5; doragam = 1.3
        case .beoseu: sokdo = 5.0; doragam = 1.4
        case .gicha: sokdo = 25; doragam = 1.2
        case .gosokbeoseu: sokdo = 20; doragam = 1.2
        case .seonbak: sokdo = 8; doragam = 1.15   // 2.64.0 배(시속 약 29킬로미터)
        case .cha: sokdo = 7.0; doragam = 1.35
        }
        let bun = max(1, Int((d * doragam / sokdo / 60).rounded()))
        let bunMal = bun < 60 ? "\(bun)분" : (bun % 60 == 0 ? "\(bun / 60)시간" : "\(bun / 60)시간 \(bun % 60)분")
        let tal = t == .georeum ? "걸어서" : "\(t.ireum)\(MalHagi.ro(t.ireum))"
        return "\(y.mokjeok.ireum)까지 남은 거리는 \(Annae.geoMal(d)), \(tal) 대략 \(bunMal) 걸립니다. 길 막힘은 넣지 못한 셈입니다."
    }

    private static func jigeumSigak() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일 EEEE a h시 m분"
        return "지금은 \(f.string(from: Date()))입니다."
    }

    /// 2.12.6 하던 일 멈추기 때 — 묻던 말과 기다리던 목적지·탈것·후보를 모두 비움
    func mureumChoGihwa() {
        mureum = .eopseum
        mok = nil
        talgeotDaegi = nil
        hubo = []
        huboMal = ""; huboSedae &+= 1
        huboI = 0
        huboTalgeot = nil
        huboHwagin = false
    }

    // 2.85.0 / 2.55.0 (261016-I39 / 261016-A43, 이사장님 승인 2026-10-16) 안드로이드 도움말과 같은 차례로 채움(아이폰이 알아듣는 말만)
    /// 2.508.0 갈림길 설명 방법을 바꾸는 말인가 — 0 랜드마크, 1 길 이름, 2 둘 다(z 는 띄어쓰기를 뺀 말)
    static func galBangsik(_ z: String) -> Int? {
        let ra = z.contains("랜드마크"), gi = z.contains("길이름") || z.contains("도로이름") || z.contains("주소로설명")
        let si = z.contains("설명") || z.contains("바꿔") || z.contains("바꾸") || z.contains("로알려") || z.contains("로말해") || z.contains("로안내")
        guard si else { return nil }
        if (ra && gi) || (z.contains("둘다") && (ra || gi || z.contains("갈림길"))) { return 2 }
        if ra { return 0 }
        return gi ? 1 : nil
    }
    /// 「3시 방향은 어디야」 → 3
    static func siMureum(_ z: String) -> Int? {
        guard let r = z.range(of: "(1[0-2]|[1-9])시(방향|쪽)", options: .regularExpression),
              ["어디", "뭐", "무엇", "무슨", "어떤", "뭔"].contains(where: { z.contains($0) }) else { return nil }
        return Int(z[r].prefix(while: { $0.isNumber }))
    }
    static let doumalMal = "이렇게 말씀하시면 됩니다. 지금 어디야. 집으로 가자처럼 가실 곳. 가까운 점지도 찾아 줘. 점지도를 따라 걸을 때는 다음에 무엇, 다음 갈림길, 어디쯤이야, 그만 걷기, 도착하면 되돌아가자. 신호기 울려 줘. 신호 알려 줘. 신호기 찾아 줘. 주변에 신호기 있어. 도와줘, 보아드림 서비스, 해설사 요청해 줘, 또는 가족 이름과 화상통화. 날씨 어때. 몇 시야. 말 빠르게, 말 느리게. 말소리 꺼, 말소리 켜. 다시 말해. 그만. 하던 일 멈춰. 여정 끝. 새로고침. 걸어서 가자, 차로 가자, 지하철로 가자, 버스로 가자. 버스 정류장에서는 7212번 탈 거야, 오는 버스 다, 버스 안내 그만. 시청에서 광화문까지. 변경된 사항. 차에 탔어, 내렸어. 복지콜에 전화해 줘, 콜 번호 알려 줘, 택시야, 콜 취소. 역무원에게 전화해 줘, 약수역에 전화해 줘, 김포공항에 전화해 줘, 목포 여객선터미널에 전화해 줘. 자세히 안내해, 간단히 안내해, 보통으로 안내해. 얼마나 걸려, 서울역까지 얼마나 걸려, 지금 가는 길. 도착했어. 목적지 바꿔. 즐겨찾기 목록, 즐겨찾기에 담아 줘. 점지도로, 위성으로. 점지도를 따라 걸을 때는 여기 문제 있어, 여기 걸렸어, 길목, 정류장, 다른 문. 길 기억해 줘. 되짚어 나가자. 말로 적은 나만의 길. 음성유도기 어디 있어. QR 찾아 줘. 문 찾아 줘. 글자 읽어 줘. 사람 있어. 빛 알려 줘. 바코드 읽어 줘. 무슨 색이야. 얼마짜리야. 이게 뭐야. 가리키는 거 읽어 줘. 근처 약국. 축제 알려 줘. 고장 이야기. 마실 가자. 사진 읽어 줘, 사진 찍어 줘. 안면인식. 음악 틀어 줘. 트롯 틀어 줘, 또는 가수나 곡 이름. 다음 곡, 이전 곡. 무슨 곡이야. 이어서 틀어. 고장 노래 틀어 줘. 라디오 틀어 줘. KBS 1라디오 틀어 줘. TV 틀어 줘. 뉴스 들려줘. 장애 소식, 속보, 경제 뉴스. 기분이 꿀꿀해. 날씨에 맞게 틀어 줘. 음악 꺼, 라디오 꺼. 목소리 바꿔. 호칭 바꿔. 현장영상해설 받고 싶어. 건의할게, 소감 말할게. 지도에 없는 곳은 그 자리에서 여기를 쓰레기장으로 담아 줘. 말로 적은 나만의 길을 걸을 때는 지금 엘리베이터 앞이야, 다음, 이전 단계. 사용법이 궁금하면 음향신호기 사용법 알려 줘, 동영상 보기. 버전. 도움말."

    /// 2.29.0 인공지능이 풀어 본 때(거듭 묻지 않으려고)
    private var aiTtae = Date.distantPast

    /// 찾는 곳을 못 찾았을 때의 대답
    private func motChatgiDap(_ t: String, _ q: String, _ hwagin: Bool, _ dap: @escaping (String, Bool) -> Void) {
        motAradeureum(t)
        mureum = .mokjeok
        mureumTtae = Date()
        // 2.60.0 (261009-I14, 이사장님 승인) 곳 이름 같은 말("남산 산책로 B코스")을 못 찾으면 말벗으로 넘기지 않고
        //   앞 낱말(남산)로 다시 찾아 가까운 곳을 여쭘
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 가자고 하셨든, 어디로 가실까요의 대답이든 늘 다시 찾음(말벗으로 넘기는 것만 가자는 말이 없을 때).
        //   다만 묻는 말(어때·알려 줘·어떻게·얼마·가격·예약·몇 시)이면 다시 찾지 않음
        // 2.503.0 (261209, 이사장님 승인 「1」) 앞에 붙은 동·읍·면·시·군 이름을 떼고 지금 계신 둘레에서 한 번 더 찾음
        //   (12-09 진주에서 「신안동」이 「신암동」으로 들려 「신암동 남부 경로당」을 못 찾고, 둘레의 「남부경로당」으로 모시지 못한 일)
        if let dwi = MalHagi.haengjeongTteokgi(q) {
            Girok.shared.namgi("haengjeong_tteim", ["jeon": String(q.prefix(30)), "hu": String(dwi.prefix(30))])
            Task {
                let r = await Chatgi.jangso(dwi)
                await MainActor.run {
                    if let r = r, !r.isEmpty {
                        self.hubo = Array(r.prefix(3))
                        self.huboI = 0
                        self.huboTalgeot = nil
                        let ap2 = "\(q)\(MalHagi.eul(q)) 찾지 못했습니다. 계신 둘레에서 찾은 "
                        self.huboAnnae({ m, b in dap(ap2 + (m.hasPrefix("네, ") ? String(m.dropFirst(3)) : m), b) }, hwagin: true)
                    } else {
                        self.motChatgiMal(q, dap)
                    }
                }
            }
            return
        }
        let nat = t.split(separator: " ").map(String.init)
        if MalHagi.jangsoGateunMal(t), !MalHagi.mutneunMal(t), nat.count >= 2, let ap = nat.first, ap.count >= 2 {
            Task {
                let r = await Chatgi.jangso(ap)
                await MainActor.run {
                    if let r = r, !r.isEmpty {
                        self.hubo = Array(r.prefix(3))
                        self.huboI = 0
                        self.huboTalgeot = nil
                        let ap2 = "\(q)\(MalHagi.eul(q)) 찾지 못했습니다. 비슷한 곳으로 "
                        self.huboAnnae({ m, b in dap(ap2 + (m.hasPrefix("네, ") ? String(m.dropFirst(3)) : m), b) }, hwagin: true)
                    } else {
                        dap("죄송합니다. \(q)\(MalHagi.eul(q)) 찾지 못했습니다. 다른 이름으로 말씀해 주십시오. 지도에 없는 곳이면, 그곳에 서 계실 때 여기를 ○○으로 담아 줘라고 말씀하시면 그 이름으로 즐겨찾기에 담아 두고, 다음부터 그 이름으로 찾아 갑니다.", true)
                    }
                }
            }
            return
        }
        if hwagin {
            // 2.49.0 명령도 곳 이름도 아니면 말벗(서버 인공지능)에게 물어 끝까지 대답함
            guard GineungPan.shared.kyeojim("malbeot") else { mureum = .eopseum; dap(GineungPan.kkeojinMal("malbeot"), false); return }   // 2.515.0 빌드 8
            // 2.516.18 (이사장님 12-29 20시 20분 「그래」) 대답 뒤 이어 듣는 동안 들린 말이 명령도 곳 이름도 아니면, 말벗과 이야기하던 중이 아닌 한
            //   말벗으로 보내지 않고 조용히 부름말 기다림으로 — 20시 12분 옆에서 나눈 「아직은 더 봐」, 「빌려준 거니까 갚아야 되잖아」에 말벗이 대답하던 일
            if ieoMal && !malbeotDaehwaJung {
                Girok.shared.namgi("yeop_mal_georeum", ["geulja": t.count])
                mureum = .eopseum
                dap("", false)
                return
            }
            malbeotMutgi(t) { [weak self] d in
                guard let self = self else { return }
                if let d = d {
                    self.malbeotTtae = Date()
                    self.mureum = .eopseum
                    self.malbeotIeo = !MalHagi.ilhaneunJung   // 말벗과는 주고받기(261217)
                    dap(d, false)
                } else if self.malbeotSwim {
                    self.malbeotSwim = false
                    dap("지금은 말벗 서버가 쉬고 있어 그 물음에는 대답하지 못합니다. 길 안내와 다른 명령은 그대로 됩니다.", false)
                } else if self.malbeotNeujeum {
                    // 2.140.0 (261125, 이사장님 승인 「1」) 6초가 지나도 대답이 없으면 기다리기를 끝냄
                    dap("지금은 대답이 늦습니다. 다시 물어 주십시오.", true)
                } else {
                    dap(self.sagwa() + "다시 말씀해 주십시오.", true)
                }
            }
        } else {
            motChatgiMal(q, dap)   // 2.503.0 가시는 중이면 그곳으로 그대로 간다는 것과 바꾸는 법을 함께
        }
    }

    /// 2.503.0 못 찾았다는 말 — 가시는 곳이 있으면 그곳으로 그대로 간다는 것과 바꾸는 법을 함께
    private func motChatgiMal(_ q: String, _ dap: @escaping (String, Bool) -> Void) {
        if let yy = YeojeongEngine.shared.jigeum {
            //   (12-09 진주에서 다른 곳을 세 번 말씀하셨는데 「너랑한컷까지 가는 중입니다」만 되풀이한 일)
            dap("죄송합니다. \(q)\(MalHagi.eul(q)) 찾지 못했습니다. 지금은 \(yy.mokjeok.ireum)\(MalHagi.ro(yy.mokjeok.ireum)) 가는 중입니다. 목적지를 바꾸시려면 가실 곳 이름을 다르게 말씀해 주십시오.", true)
        } else {
            dap("죄송합니다. \(q)\(MalHagi.eul(q)) 찾지 못했습니다. 다른 이름으로 말씀해 주십시오. 지도에 없는 곳이면, 그곳에 서 계실 때 여기를 ○○으로 담아 줘라고 말씀하시면 그 이름으로 즐겨찾기에 담아 두고, 다음부터 그 이름으로 찾아 갑니다.", true)
        }
    }

    /// 2.503.0 「신암동 남부 경로당」 → "남부 경로당", 「진주시 신안동 남부 경로당」 → "남부 경로당" — 앞의 행정 이름(○○시·군·구·동·읍·면·리)을 뗌.
    ///   뗄 것이 없거나 남는 말이 두 자보다 짧으면 nil
    static func haengjeongTteokgi(_ q: String) -> String? {
        var nat = q.split(separator: " ").map(String.init)
        var tteim = false
        let kkeut: [Character] = ["시", "군", "구", "동", "읍", "면", "리", "도"]
        while nat.count >= 2, let a = nat.first, a.count >= 2, a.count <= 6, let k = a.last, kkeut.contains(k),
              !(a.first?.isNumber ?? false),   // 「10시」는 동네 이름이 아님
              !a.hasSuffix("역"), !["경로당", "시장", "광장"].contains(where: { a.hasSuffix($0) }) {
            nat.removeFirst()
            tteim = true
        }
        let dwi = nat.joined(separator: " ")
        guard tteim, MalSajeon.ttuk(dwi).count >= 2 else { return nil }
        return dwi
    }

    /// 2.60.0 말벗 대답을 기다리는 차례 번호(0이면 기다리지 않음)
    private var malbeotBeon = 0
    private var malbeotGidarim = 0
    private var malbeotSwim = false
    /// 2.504.0 (261217-I121, 이사장님 말씀 12-17 「한 마디 답하고 끊어졌다」) 말벗 대답 뒤에는 단추나 부름말 없이 이어 들음 — 길 안내·걷기·찾기 중에는 예전대로(옆 사람 말을 알아듣지 않게)
    private var malbeotIeo = false
    /// 2.516.18 이번 말이 이어 듣기(부름말 없이)로 들어왔나, 말벗이 마지막으로 대답한 때
    private var ieoMal = false
    private var malbeotTtae = Date.distantPast
    private var malbeotDaehwaJung: Bool { Date().timeIntervalSince(malbeotTtae) < 60 }

    /// 2.49.0 말벗 — 명령이 아닌 질문은 협회 리눅스 서버의 인공지능(엑사원)에게. 지금 자리·가는 곳·앞의 대화 넉 마디를 함께 넘김
    /// 2.516.9 말벗에게 미리 묻기 — 곳 찾기와 함께 시작해 두고, 말벗으로 넘어오면 그 대답을 씀(15초 안, 같은 말일 때만)
    private var miriMalbeot: (t: String, tk: Task<[String: Any]?, Never>, ttae: Date)?
    private func malbeotMiri(_ t: String) {
        guard let r = malbeotYocheong(t, 7) else { return }
        miriMalbeot = (t, Task { await MalHagi.malbeotBatgi(r) }, Date())
        Girok.shared.namgi("malbeot_miri", [:])
    }
    static func malbeotBatgi(_ r: URLRequest) async -> [String: Any]? {
        guard let dr = try? await URLSession.shared.data(for: r) else { return nil }
        return (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any]
    }
    private func malbeotYocheong(_ t: String, _ gidarim: Double) -> URLRequest? {
        var c = URLComponents(string: "https://lvd.ada.or.kr/jeom/malbeot.php")
        var q = [URLQueryItem(name: "mal", value: t)]
        if !AnnaeEngine.shared.majimakGil.isEmpty { q.append(URLQueryItem(name: "juso", value: AnnaeEngine.shared.majimakGil)) }
        if let y = YeojeongEngine.shared.jigeum { q.append(URLQueryItem(name: "mok", value: y.mokjeok.ireum)) }
        if let d = try? JSONSerialization.data(withJSONObject: Array(daehwaGirok.suffix(4))), let s = String(data: d, encoding: .utf8) {
            q.append(URLQueryItem(name: "ijeon", value: s))
        }
        q.append(URLQueryItem(name: "dev", value: Girok.shared.dev))   // 2.503.0 (261209, 이사장님 승인 「1」) 말벗 제미나이 시험 — 시험 폰만 가르려고 폰 구별 번호(8자리)를 함께
        c?.queryItems = q
        guard let u = c?.url else { return nil }
        var r = URLRequest(url: u)
        r.timeoutInterval = gidarim
        r.cachePolicy = .reloadIgnoringLocalCacheData
        return r
    }
    private func malbeotMutgi(_ t: String, _ kkeut: @escaping (String?) -> Void) {
        // 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산) 대답이 20초 넘게 걸리는 동안 아무 말이 없던 일 — 10초가 넘으면 그만두고 다시 여쭘
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 「알아보는 중입니다」는 말씀을 마치신 때부터 셈(deureum 에서).
        //   URLRequest 의 기다림은 「소식이 끊긴 동안」만 세므로, 부른 때부터 10초가 넘으면 꼭 그만두는 마감을 따로 둠
        // 2.140.0 (261125, 이사장님 승인 2026-11-25 「1」 「10초 이상은 나도 못기다려」) 마감을 10초에서 6초로 — 말씀을 마치신 때부터 셈
        let nameun = max(1.5, 6.0 - Date().timeIntervalSince(deureunTtae))
        let miri = miriMalbeot.flatMap { $0.t == t && Date().timeIntervalSince($0.ttae) < 15 ? $0.tk : nil }
        miriMalbeot = nil
        guard miri != nil || malbeotYocheong(t, nameun + 1) != nil else { kkeut(nil); return }
        let r = malbeotYocheong(t, nameun + 1)
        if miri != nil { Girok.shared.namgi("malbeot_miri_sseum", [:]) }
        malbeotBeon += 1
        let beon = malbeotBeon
        malbeotGidarim = beon
        malbeotNeujeum = false
        let magam = DispatchWorkItem { [weak self] in
            guard let self = self, self.malbeotGidarim == beon else { return }
            self.malbeotGidarim = 0
            self.malbeotNeujeum = true
            Girok.shared.namgi("malbeot_mot", ["magam": true])
            kkeut(nil)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + nameun, execute: magam)
        Task {
            let o: [String: Any]?
            if let m = miri { o = await m.value } else if let r = r { o = await MalHagi.malbeotBatgi(r) } else { o = nil }
            await MainActor.run {
                magam.cancel()
                guard self.malbeotGidarim == beon else { return }   // 마감이 이미 대답했거나, 전화로 거둔 물음
                self.malbeotGidarim = 0
                if let o = o, (o["ok"] as? Bool) == true, let d0 = o["dap"] as? String, case let d = MalHagi.malbeotSsitgi(d0), !d.isEmpty {
                    self.daehwaGirok.append([t, d])
                    if self.daehwaGirok.count > 6 { self.daehwaGirok.removeFirst() }
                    Girok.shared.namgi("malbeot", ["cho": Chatgi.su(o["cho"]) ?? 0, "miri": miri != nil, "geulja": d.count])
                    // 2.516.9 (할일장 대클 3번) 긴 대답은 두 문장만 먼저 — 나머지는 「더 말해 줘」
                    let (ap, dwi) = MalHagi.malbeotNanugi(d)
                    self.malbeotNameun = dwi.isEmpty ? nil : (dwi, Date())
                    kkeut(dwi.isEmpty ? d : ap + " 더 들으시려면 더 말해 줘라고 하십시오.")
                } else {
                    // 2.503.0 (261207) 나스가 「말벗 서버가 쉼」을 바로 알려 주면 기다림 없이 그대로 말씀드림
                    self.malbeotSwim = (o?["ok"] as? Bool) == false && o?["msg"] != nil
                    Girok.shared.namgi("malbeot_mot", ["swim": self.malbeotSwim])
                    kkeut(nil)
                }
            }
        }
    }

    /// 2.516.9 (할일장 대클 6번) 즐겨찾기 이름 고칠지 여쭌 것 — (지금 이름, 바른 이름, 때)
    private var ireumGochimDaegi: (String, String, Date)?
    func ireumGochimYeojjugi(_ jeon: String, _ sae: String) {
        ireumGochimDaegi = (jeon, sae, Date())
        Girok.shared.namgi("jeulgyeo_ireum_yeojjum", ["jeon": String(jeon.prefix(12)), "hu": String(sae.prefix(12))])
        // 길을 시작하는 말이 끝난 뒤에 여쭘
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
            guard let self, let g = self.ireumGochimDaegi, g.0 == jeon else { return }
            self.ireumGochimDaegi = (jeon, sae, Date())
            self.dapHagi("담아 두신 이름이 \(jeon)입니다. 바로 곁에 \(sae)\(MalHagi.i(sae)) 있습니다. 이름을 \(sae)\(MalHagi.ro(sae)) 고칠까요? 네 또는 아니요로 말씀해 주십시오.", true)
        }
    }
    /// 2.516.9 말벗 대답 나머지(「더 말해 줘」 때)
    private var malbeotNameun: (String, Date)?
    /// 2.516.9 긴 대답(세 문장 넘고 90자 넘음)을 앞 두 문장과 나머지로
    static func malbeotNanugi(_ d: String) -> (String, String) {
        let mun = d.replacingOccurrences(of: #"([.!?。])\s+"#, with: "$1\n", options: .regularExpression).split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard mun.count > 2, d.count > 90 else { return (d, "") }
        return (mun.prefix(2).joined(separator: " "), mun.dropFirst(2).joined(separator: " "))
    }
    /// 2.140.0 (261125, 이사장님 승인 「1」) 말벗 대답의 ** # 같은 기호를 걷어 냄(소리로 「별표」를 읽지 않게)
    static func malbeotSsitgi(_ d: String) -> String {
        var s = d.replacingOccurrences(of: "[*#`_>|~\\[\\]]+", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "(?m)^\\s*([-•]|\\d+\\.)\\s+", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 사진 읽어 주기로 받을 말 — 「찍어서 알려」, 「찍어 줘」, 「사진 찍어」, 「찍어서 읽어」(띄어쓰기를 뺀 말로 봄)
    static func sajinMal(_ z: String) -> Bool {
        if z.contains("사진찍") { return true }
        guard z.contains("찍어") else { return false }
        return z.contains("찍어서알려") || z.contains("찍어서읽어") || z.contains("찍어서설명") || z.hasSuffix("찍어줘") || z.hasSuffix("찍어줄래") || z.contains("앞에있는거찍")
    }

    /// 2.516.19 (할일장 대클 136번) 가실 쪽을 시계 방향으로 묻는 말 — 지하철 문·출구를 묻는 말은 뺌
    static func siBanghyangMal(_ z: String) -> Bool {
        z.count <= 14 && (z.contains("몇시방향") || z.contains("몇시쪽")) && !["문", "내려", "내리", "출구", "지하철", "열차"].contains(where: { z.contains($0) })
    }
    /// 2.516.19 (할일장 대클 81·164·269번) 곳 이름으로 찾던 짧은 일상말 — 말 전체가 이것뿐일 때만
    static func ilsangMal(_ z: String) -> String? {
        switch z {
        case "고마워", "고마워요", "고맙습니다", "감사합니다", "감사해요", "고맙다", "길눈아고마워": return "네, 언제든 불러 주십시오."
        case "안녕", "안녕하세요", "안녕하십니까", "길눈아안녕": return "네, 안녕하십니까. 가실 곳이나 궁금하신 것을 말씀해 주십시오."
        case "사랑해", "사랑해요", "사랑합니다": return "고맙습니다. 더 잘 도와드리겠습니다."
        case "여기야", "나여기야": return "지금 계신 곳을 알고 싶으시면 지금 어디야라고 말씀해 주십시오."
        case "읽어", "읽어줘", "읽어봐", "읽어주세요", "보면", "봐", "봐줘", "봐봐", "보자": return "카메라로 앞을 보시려면 눈 떠라고 말씀해 주십시오. 글을 읽으시려면 눈을 뜬 뒤 읽어 줘라고 하시면 됩니다."
        default: return nil
        }
    }

    /// 2.516.18 (할일장 대클 68) 말 길이 바꾸는 말 — 1 짧게 · 2 보통 · 3 자세히
    static func malGiliMalEseo(_ z: String) -> Int? {
        guard z.count <= 16 else { return nil }
        if ["짧게말해", "짧게말하기", "말짧게", "말을짧게", "짧게말씀", "간단명료하게말해", "짧게읽어"].contains(where: { z.contains($0) }) { return 1 }
        if ["보통으로말해", "보통으로말하기", "말보통", "말길이보통", "보통으로읽어"].contains(where: { z.contains($0) }) { return 2 }
        if ["자세히말하기", "길게말해", "말길게", "말길이자세히", "말을길게"].contains(where: { z.contains($0) }) { return 3 }
        return nil
    }
    static func malGiliMal(_ v: Int) -> String {
        switch v {
        case 1: return "짧게 말합니다. 방향은 3시로처럼 방향만, 큰 눈은 3시 컵처럼 말합니다. 위험 경고는 그대로입니다."
        case 3: return "자세히 말합니다. 큰 눈은 크기, 색, 재질, 사람의 옷차림과 표정까지 풍부하게 말합니다."
        default: return "보통으로 말합니다."
        }
    }
    /// 말 길이를 바꾸면 점지도 경고 말 길이도 함께(12-31 여섯째 과제와 한마디로 묶음). 점지도 경고만 따로 바꾸시려면 「점지도 경고 짧게」
    static func malGiliJeong(_ v: Int) {
        Seoljeong.shared.malGili = v
        JeomMalGilyi.gap = v - 1
    }

    /// 2.516.17 (할일장 대클 65·66) 두 역 사이 지하철 물음 — 「신도림에서 서울역까지 지하철 몇 분」, 「서면역에서 부산역까지 몇 정거장」, 「약수에서 강남 가려면 어디서 갈아타」. 가자·안내해는 길 안내로 둠
    static func jihagilMul(_ z: String) -> (String, String)? {
        let jiha = z.contains("지하철") || z.contains("전철")
        let mut = ["몇분", "얼마나걸", "시간이얼마", "몇정거장", "정거장몇", "갈아타", "환승", "몇역", "걸려", "걸리"].contains { z.contains($0) }
        guard mut, jiha || z.contains("정거장") || z.contains("갈아타") || z.contains("환승") else { return nil }
        guard !["가자", "가줘", "안내해", "데려다", "고속버스", "시외버스", "기차", "ktx", "비행기", "여객선", "배편", "버스로", "택시", "차로", "걸어서"].contains(where: { z.contains($0) }) else { return nil }
        guard let m = z.range(of: "([가-힣0-9]+?)(역)?에서([가-힣0-9]+?)(역)?(까지|가려면|가는|으로|로)", options: .regularExpression) else { return nil }
        let ss = String(z[m])
        var c = ss.components(separatedBy: "에서").first ?? ""
        var d = ss.components(separatedBy: "에서").dropFirst().joined(separator: "에서")
        for x in ["까지", "가려면", "가는", "으로", "로"] where d.hasSuffix(x) { d = String(d.dropLast(x.count)); break }
        for w in ["지하철로", "지하철", "전철로", "전철", "길눈아", "길눈", "여기", "지금"] { c = c.replacingOccurrences(of: w, with: ""); d = d.replacingOccurrences(of: w, with: "") }
        guard c.count >= 2 || (c.count == 1 && c != "역"), d.count >= 1, c != d else { return nil }
        return (c, d)
    }

    /// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 걸리는 시간 물음 — 「얼마나 걸릴까」, 「얼마나 걸립니까」, 「시간이 얼마나」, 「몇 분 걸려」
    static func siganMal(_ z: String) -> Bool {
        z.contains("얼마나걸") || z.contains("시간이얼마") || z.contains("시간얼마") || z.contains("몇분걸") || z.contains("몇시간걸")
    }

    /// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 「여기서 서울역까지 시간이 얼마나 걸릴까」 → 서울역. 떠나는 곳(여기서·지금·○○에서)은 뺌
    static func kkajiGot(_ t: String) -> String? {
        guard let r = t.range(of: "까지") else { return nil }
        // 「차에 탔어, 집까지」처럼 앞말이 있으면 쉼표 뒤만
        let ap = String(t[t.startIndex..<r.lowerBound]).split(whereSeparator: { ",.".contains($0) }).last.map(String.init) ?? ""
        let bbae: Set<String> = ["여기서", "여기에서", "지금", "현재", "이곳에서", "내", "자리에서", "지금은", "길눈아", "길눈", "헤이", "하이", "어디", "언제", "몇", "시"]
        let ws = ap.split(separator: " ").map(String.init).filter { !bbae.contains($0) && !$0.hasSuffix("에서") && !$0.hasSuffix("서부터") }
        let q = ws.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        return MalSajeon.ttuk(q).count >= 2 ? q : nil
    }

    /// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 그곳을 찾아 차로 걸리는 시간과 걸어서 걸리는 시간을 알리고, 안내할지 여쭘(묻기만 하셨을 때는 시작하지 않음)
    private func kkajiSiganDap(_ q: String, _ t: String, _ dap: @escaping (String, Bool) -> Void) {
        let wj = WichiEngine.shared.jigeum
        Task {
            let (q2, r) = await MalHagi.jangsoChatgi(q, nil)
            guard let r = r, let h = r.first else {
                await MainActor.run { self.motChatgiDap(t, q2, false, dap) }
                return
            }
            // 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 30킬로미터 넘게 멀거나 바다 건너 섬이면 차·걸음 시간 대신 여정 계획(차례마다 걸리는 시간)으로
            if let w = wj {
                let dd = WichiEngine.geori(w.lat, w.lon, h.lat, h.lon)
                let seomGa = Seom.chatgi(h).map { !Seom.anIn($0, w) } ?? false
                let jageun = GilGyehoek.jejuInga(h.lat, h.lon) && GilGyehoek.jejuInga(w.lat, w.lon) == false
                if dd > 30_000 || seomGa || jageun {
                    let ok = await MainActor.run { self.gyehoekJean(h, dap, apMal: "") }
                    if ok { return }
                }
            }
            var ap = ""
            if let w = wj {
                let qq = ["la1": String(format: "%.6f", w.lat), "lo1": String(format: "%.6f", w.lon),
                          "la2": String(format: "%.6f", h.lat), "lo2": String(format: "%.6f", h.lon)]
                let o = await Chatgi.json("sigan.php", qq)
                if let o = o, (o["ok"] as? Bool) == true, let sec = Chatgi.su(o["sec"]), let mt = Chatgi.su(o["meter"]) {
                    ap = "여기서 \(h.ireum)까지 차로 \(Annae.geoMal(mt)), 지금 길 상황으로 약 \(MalHagi.bunMal(sec / 60)) 걸립니다. 걸으시면 약 \(MalHagi.bunMal(mt / 67))입니다. "
                } else {
                    let d = WichiEngine.geori(w.lat, w.lon, h.lat, h.lon)
                    ap = "여기서 \(h.ireum)까지 곧은 거리로 \(Annae.geoMal(d))입니다. 걸으시면 약 \(MalHagi.bunMal(d * 1.3 / 67)) 걸립니다. 차로 걸리는 시간은 지금 받지 못했습니다. "
                }
            } else {
                ap = "아직 위치를 잡는 중이라 걸리는 시간을 셈하지 못했습니다. "
            }
            let ap2 = ap
            await MainActor.run {
                self.hubo = [h]
                self.huboMal = ""; self.huboSedae &+= 1
                self.huboI = 0
                self.huboTalgeot = nil
                self.huboAnnae({ m, b in dap(ap2 + (m.hasPrefix("네, ") ? String(m.dropFirst(3)) : m), b) }, hwagin: true)
            }
        }
    }

    /// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 분을 우리말로 — 12분, 1시간 5분
    static func bunMal(_ b0: Double) -> String {
        let bun = max(1, Int(b0.rounded()))
        return bun < 60 ? "\(bun)분" : (bun % 60 == 0 ? "\(bun / 60)시간" : "\(bun / 60)시간 \(bun % 60)분")
    }

    private func motAradeureum(_ t: String) {
        Girok.shared.namgi("mal_motaradeureum", ["mal": String(t.prefix(60))])
        motAlHam = true   // 2.119.0 못 알아들은 말로는 카메라 눈을 끄지 않음
    }

    /// 모르면 먼저 사과하고, 거듭 모르면 기록해 두었다고 알림
    private func sagwa() -> String {
        let now = Date()
        motBeon = now.timeIntervalSince(motTtae) < 120 ? motBeon + 1 : 1
        motTtae = now
        return motBeon < 2 ? "죄송합니다. 제가 잘 알아듣지 못했습니다. "
                           : "죄송합니다. 이 말씀은 아직 배우지 못했습니다. 기록해 두었으니 다음 업그레이드에 넣겠습니다. "
    }

    // MARK: 탈것 말

    /// 2.135.0 (261125) 「제기동 LED 센터」처럼 LVD를 LED로 들은 말을 바로잡음
    static func ledLvd(_ t: String) -> String {
        t.replacingOccurrences(of: "(?i)(LED|엘이디|엘디|엘브디|엘비디)\\s*센터", with: "LVD 센터", options: .regularExpression)
    }
    /// 2.134.0 (261123) 차를 이미 부르셨거나 기다리시는 중이라는 말 — 「차 불렀어」, 「택시 기다리는 중」, 「차 타면 알려 줄게」
    static func chaGidarimMal(_ z0: String) -> Bool {
        let z = MalSajeon.ttuk(z0)
        // 2.135.0 (261125) 「기다리라고 했다」(11-25 아침 콜을 기다리며) — 차 낱말이 없어도 차 기다림으로
        if z.contains("기다리라고") || z.contains("기다리라니까") || z.contains("기다리래") { return true }
        let cha = ["차", "택시", "콜", "카카오", "기사"].contains { z.contains($0) } && !z.contains("차례")
        if z.contains("타면알려") || z.contains("타면말") || z.contains("타면얘기") || z.contains("타면이야기") { return true }
        if cha && z.hasSuffix("타면") && z.count <= 6 { return true }   // 「차 타면」
        if cha && (z.contains("불렀") || z.contains("잡았") || z.contains("오고있") || z.contains("온대") || z.contains("온다고")) { return true }
        if cha && (z.contains("기다리는중") || z.contains("기다리고있") || z.contains("기다려") || z.contains("기다릴")) && !z.contains("기다려줘") { return true }
        return false
    }
    static func chaGidarimDap(_ mok: String?) -> String {
        Girok.shared.namgi("cha_gidarim", [:])
        let m = (mok ?? "").isEmpty ? "" : "\(mok!)까지 "
        return "알겠습니다. 차를 기다리시는 것으로 알겠습니다. 차에 타시면 길눈이 저절로 알아채 \(m)차 안 안내를 시작합니다. 차에 탔어라고 말씀하셔도 됩니다."
    }
    private static let talgeotMal: Set<String> = ["걸어서", "걸어", "도보로", "도보", "차로", "차", "택시로", "택시", "콜택시로",
                                                  "지하철로", "지하철", "전철로", "전철", "버스로", "버스", "타고", "차타고", "대중교통으로"]

    /// 2.516.4 과제 13·14 — 말 속의 길 고르기를 떼어 냄. 돌려주는 것: (남은 말, 길 고르기)
    static func gilGoreumTteokgi(_ q: String) -> (String, ChaMat.GilGoreum?) {
        var n = q
        var g: ChaMat.GilGoreum? = nil
        // 다니던 길
        if let r = n.range(of: #"((늘|항상|맨날|자주)\s*(다니던|가던|다니는|가는)|다니던|늘\s*가던|다니는)\s*길(로|으로)"#, options: .regularExpression) {
            n.removeSubrange(r); g = ChaMat.GilGoreum(mal: "다니던 길", gyeongyu: nil, danidun: true)
        }
        // ○○ 거쳐서 / 지나서 / 경유해서 / 들러서
        if let r = n.range(of: #"([가-힣0-9A-Za-z ]{2,20}?)\s*(을|를)?\s*(거쳐서|거쳐|지나서|지나|경유해서|경유하여|경유|들러서|들렀다가)\s*"#, options: .regularExpression) {
            let jm = String(n[r]).replacingOccurrences(of: #"\s*(을|를)?\s*(거쳐서|거쳐|지나서|지나|경유해서|경유하여|경유|들러서|들렀다가)\s*$"#, with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
            if jm.count >= 2 { n.removeSubrange(r); g = ChaMat.GilGoreum(mal: jm + " 거쳐서", gyeongyu: jm, danidun: false) }
        }
        // 고속도로로 / 올림픽대로 타고 / 국도로
        if let r = n.range(of: #"([가-힣]{0,8}(고속도로|대로|국도|순환로|강변북로|고가도로|자동차전용도로|간선도로))\s*(로|으로|를\s*타고|을\s*타고|타고)\s*"#, options: .regularExpression) {
            let dr = String(n[r]).replacingOccurrences(of: #"\s*(로|으로|를\s*타고|을\s*타고|타고)\s*$"#, with: "", options: .regularExpression)
            n.removeSubrange(r)
            if g == nil { g = ChaMat.GilGoreum(mal: dr + "로", gyeongyu: dr.hasSuffix("국도") || dr == "고속도로" ? nil : dr, danidun: false, doro: dr) }
        }
        n = n.replacingOccurrences(of: "  ", with: " ").trimmingCharacters(in: .whitespaces)
        if MalSajeon.ttuk(n).count < 2 { return (q, nil) }   // 남는 곳 이름이 없으면 길 이름이 곧 가실 곳(「세종대로로 가자」)
        return (g == nil ? q : n, g)
    }
    static func talgeotTteokgi(_ q: String) -> String {
        q.split(separator: " ").map(String.init)
            .filter { !talgeotMal.contains(MalSajeon.ttuk($0)) }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    private func talgeotChatgi(_ alts: [String]) -> Talgeot? {
        let z = MalSajeon.ttuk(alts.first ?? "")
        if z.contains("지하철") || z.contains("전철") { return .jihacheol }
        if z.contains("버스") && !z.contains("버스터미널") && !z.contains("고속버스") { return .beoseu }
        if z.contains("걸어") || z.contains("도보") || z.contains("걷자") { AnnaeEngine.georeoMalTtae = Date(); return .georeum }
        if z.contains("택시") || z.contains("차타고") || z.hasPrefix("차로") || z.contains("차로가") || z.contains("타고가") { return .cha }
        return nil
    }

    // MARK: 토씨

    /// 받침이 있는가(ㄹ 받침인가)
    private static func batchim(_ w: String) -> (Bool, Bool) {
        guard let u = w.unicodeScalars.last else { return (false, false) }
        let c = Int(u.value) - 0xAC00
        guard c >= 0 && c < 11172 else { return (false, false) }
        let j = c % 28
        return (j != 0, j == 8)
    }
    static func eul(_ w: String) -> String { batchim(w).0 ? "을" : "를" }
    /// 2.501.0 「쓰레기장으로」·「집으로」·「사무실로」
    static func euro(_ w: String) -> String { let b = batchim(w); return (b.0 && !b.1) ? "으로" : "로" }
    /// 2.502.0 사용법 동영상 한 편을 알리고 틂 — 말이 끝날 즈음 온 화면으로
    static func sayongTeulgi(_ p: GangjwaPyeon, _ dap: (String, Bool) -> Void) {
        Girok.shared.namgi("sayong_teulgi", ["v": p.id])
        dap("\(p.title) 동영상을 틀어 드립니다. 다 보시면 다음 편, 그만이라고 말씀하실 수 있습니다.", false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { Gangjwa.shared.malTeul = p }
    }
    /// 2.26.0 "약수역 5번 출구", "약수역 5번출구" → 5
    static func chulguBeon(_ t: String) -> Int? {
        guard let r = t.range(of: "([0-9]{1,2})\\s*번\\s*(출구|출입구)", options: .regularExpression) else { return nil }
        return Int(t[r].prefix { $0.isNumber })
    }
    static func eun(_ w: String) -> String { batchim(w).0 ? "은" : "는" }
    static func i(_ w: String) -> String { batchim(w).0 ? "이" : "가" }
    static func ro(_ w: String) -> String { let b = batchim(w); return b.0 && !b.1 ? "으로" : "로" }
    static func irago(_ w: String) -> String { batchim(w).0 ? "이라고" : "라고" }
}


// MARK: 길눈에 없는 기능을 청하시면 정직하게 — 아이폰 2.118.0(빌드 261027-I72, 대클, 이사장님 승인 2026-10-27 「1」 공개 자료로 넓히기)
// 공개 자료(아마존 MASSIVE 한국어) 시험에서 메일·전등·목록·요리법·주식 같은 말 약 4천 문장이 곳 이름으로 잘못 찾아졌음.
// 곳 찾기로 넘기지 않고 「아직 길눈에 없는 기능」이라고 바로 말씀드리고, 쓸 수 있는 다른 길이 있으면 함께 알려 드림. 안드로이드 EopneunGineung.kt와 같은 셈, 같은 말.
enum EopneunGineung {
    private struct Galrae { let ireum: String; let itda: [String]; let anida: [String]; let deotmal: String }
    private static let MOK: [Galrae] = [
        Galrae(ireum: "녹화", itda: ["녹화시작", "녹화해", "녹화끝", "녹화그만"], anida: ["방송", "일정"], deotmal: ""),   // 2.516.19 말벗이 하는 척 대답하던 일
        Galrae(ireum: "메일 읽기와 보내기", itda: ["메일", "이메일"], anida: [], deotmal: ""),
        Galrae(ireum: "알람", itda: ["알람", "모닝콜", "깨워줘", "깨워줄", "깨워주"], anida: ["듣기예약", "라디오"], deotmal: "정한 시각에 알려 드리려면 일정으로 넣어 주십시오. 내일 아침 7시 기상 일정 넣어 줘처럼 말씀하시면 그 시각 전에 알려 드립니다."),
        Galrae(ireum: "연락처 찾기", itda: ["연락처", "전화번호부", "주소록", "전화번호", "번호알려", "번호뭐"], anida: ["콜", "택시", "센터", "협회", "역", "병원", "가게", "식당", "112", "119"], deotmal: ""),
        Galrae(ireum: "집안 전등 켜고 끄기", itda: ["불켜줘", "불꺼줘", "불좀켜", "불좀꺼", "불켜", "불꺼", "전등", "조명", "전구", "라이트"], anida: ["있어", "켜져", "켜졌", "꺼져", "꺼졌", "어디", "찾아", "알려", "밝은쪽", "카메라"], deotmal: "불이 켜져 있는지는 불 켜져 있어라고 물으시면 카메라로 알려 드립니다."),
        Galrae(ireum: "집안 기기 다루기", itda: ["청소기", "로봇청소", "세탁기", "건조기", "에어컨", "보일러", "커피머신", "커피메이커", "커피만들", "커피내려", "커피끓", "스마트플러그", "콘센트", "가습기", "공기청정기", "제습기", "선풍기", "히터"], anida: [], deotmal: ""),
        Galrae(ireum: "목록 만들기", itda: ["목록", "리스트", "장보기", "쇼핑목록", "할일목록"], anida: ["즐겨찾기", "점지도", "예약", "일정", "노래", "곡", "뉴스", "명단", "콜", "재생목록", "식당", "가게", "맛집", "근처"], deotmal: ""),
        Galrae(ireum: "요리법 안내", itda: ["레시피", "요리법", "조리법", "만드는법", "만드는방법", "굽는법", "끓이는법", "요리하는"], anida: [], deotmal: ""),
        Galrae(ireum: "환율과 주식", itda: ["환율", "주가", "주식", "코스피", "코스닥", "나스닥", "달러", "엔화", "유로", "비트코인", "증시"], anida: [], deotmal: ""),
        Galrae(ireum: "계산", itda: ["더하기", "빼기", "곱하기", "나누기", "제곱", "루트", "계산해", "퍼센트는", "몇퍼센트야"], anida: ["비올확률", "습도"], deotmal: ""),
        Galrae(ireum: "게임", itda: ["게임", "퀴즈", "끝말잇기", "스무고개"], anida: [], deotmal: ""),
        Galrae(ireum: "팟캐스트와 오디오북", itda: ["팟캐스트", "팟빵", "오디오북", "책읽어", "소설읽어", "책들려"], anida: [], deotmal: "책은 협회의 AI점자도서관 앱에서 들으실 수 있습니다."),
        Galrae(ireum: "SNS 글 올리기", itda: ["트윗", "트위터", "페이스북", "인스타", "카톡보내", "카카오톡보내", "게시해", "포스팅"], anida: [], deotmal: ""),
        Galrae(ireum: "음식 주문", itda: ["배달", "주문해", "주문할", "주문하고", "배민", "요기요", "포장주문"], anida: ["콜", "택시"], deotmal: ""),
        Galrae(ireum: "영화 상영 안내", itda: ["상영", "영화예매", "영화표", "개봉작", "개봉영화", "개봉한", "개봉하는", "개봉했"], anida: [], deotmal: ""),
        Galrae(ireum: "표 예매", itda: ["예매", "기차표", "항공권", "비행기표", "버스표", "표예약", "표좀예약", "승차권", "좌석예약", "기차예약", "버스예약", "비행기예약", "ktx예약", "srt예약", "열차예약", "항공편"], anida: [], deotmal: "기차나 버스로 가는 길 안내는 됩니다. 부산 가자처럼 가실 곳을 말씀해 주십시오."),
        Galrae(ireum: "도로 교통 상황 안내", itda: ["교통상황", "교통정보", "교통혼잡", "교통체증", "교통상태", "교통문제", "도로상황", "교통어때", "교통은어때", "교통이어때", "교통얼마나", "교통이얼마나", "교통안좋", "교통이안좋", "교통괜찮", "교통은괜찮", "차막혀", "차가막혀", "길막혀", "길이막혀", "정체", "통근길", "통근로"], anida: ["교통약자", "콜"], deotmal: ""),
        Galrae(ireum: "폰 소리 크기 조절", itda: ["볼륨", "음량", "소리크게", "소리작게", "소리줄여", "소리키워", "소리높여", "소리낮춰", "음소거", "무음"], anida: ["말소리", "목소리"], deotmal: "폰 옆의 음량 단추로 조절해 주십시오. 길눈 말소리만 끄시려면 말소리 꺼라고 말씀하십시오."),
    ]

    /// 2.516.19 (할일장 대클 128번) 「제주 가는」·「전주 가는」을 붙여 쓰면 「주가」가 생겨 주식으로 들리던 일
    static func jugaAnim(_ zl: String) -> Bool {
        var n = zl
        for g in ["제주가", "전주가", "광주가", "경주가", "파주가", "여주가", "원주가", "청주가", "충주가", "진주가", "양주가", "나주가", "공주가", "상주가", "영주가", "성주가", "무주가", "아주가", "자주가"] { n = n.replacingOccurrences(of: g, with: "") }
        return !n.contains("주가")
    }

    private static func chatgi(_ z: String) -> Galrae? {
        let zl = z.lowercased()
        return MOK.first { g in g.itda.contains { zl.contains($0) && !($0 == "주가" && EopneunGineung.jugaAnim(zl)) } && !g.anida.contains { zl.contains($0) } }
    }

    /** 길눈에 없는 기능을 청하는 말이면 그 대답, 아니면 nil — z 는 띄어쓰기를 뺀 말 */
    static func dap(_ z: String) -> String? {
        guard let g = chatgi(z) else { return nil }
        var josa = "는"
        if let v = g.ireum.unicodeScalars.last?.value, v >= 0xAC00, v <= 0xD7A3, (v - 0xAC00) % 28 != 0 { josa = "은" }
        return "죄송합니다. \(g.ireum)\(josa) 아직 길눈에 없는 기능입니다." + (g.deotmal.isEmpty ? "" : " " + g.deotmal) +
            " 이 말씀은 기록해 두었다가 다음에 넣을 때 참고하겠습니다."
    }

    /** 택시를 불러 달라는 말인가 — 「공항 가는 택시 불러 줘」, 「택시 예약해 줘」, 「택시 잡아야 해」. 콜 이름(복지콜·장애인콜·나비콜)은 원래 콜 처리로 */
    static func taeksiBureum(_ z: String) -> Bool {
        guard z.contains("택시") || z.contains("우버") else { return false }
        if ["취소", "콜", "교통약자", "장애인", "바우처", "왔", "탔", "기다려", "기사", "타는곳", "승강장", "정류장", "필요없", "필요는없", "했어", "했다", "했는데"].contains(where: { z.contains($0) }) { return false }
        if ["불러", "부를", "부르", "잡아", "잡을", "예약", "필요", "찾아", "준비", "호출", "보내줘", "오게", "와줘", "부탁"].contains(where: { z.contains($0) }) { return true }
        // 2.504.0 (261213-I109, 이사장님 승인) 가실 곳 없이 「택시 타자」, 「택시 탈래」, 「택시 타고 가자」 — 곳 찾기로 새지 않고 택시 부르기로
        return z.replacingOccurrences(of: "(택시|우버|타자|탈래|타고|타야|탈까|갈래|가자|갈까|로|으로|싶어|하자|할래|해|줘|요|좀|나)", with: "", options: .regularExpression).isEmpty
    }

    /** 이용 기록에 남길 갈래 이름 */
    static func galrae(_ z: String) -> String? { chatgi(z)?.ireum }
}


// MARK: 뉴스·라디오 말 넓히기 — 아이폰 2.118.0(빌드 261027-I72, 대클, 이사장님 승인 2026-10-27 「1」 공개 자료로 넓히기)
// 「요즘 세상에 무슨 일 있어」, 「선거 소식 업데이트 해 줘」, 「라디오 찾아 줘」, 「SBS 틀어 줘」 같은 말이 곳 찾기나 새로고침으로 잘못 갔음.
// 안드로이드 NyuseuMal.kt와 같은 셈.
enum NyuseuMal {
    private static let SESANG = ["세상", "세계", "요즘", "요새", "오늘", "최근", "국내", "해외", "나라", "전세계", "지금", "이번주", "어제"]
    private static let ILEO = ["무슨일", "어떤일", "무슨소식", "별일", "어떻게돌아가", "일어나고", "일어난", "벌어지", "벌어진", "돌아가고", "무슨일들"]
    private static let SINHO = ["헤드라인", "리포트", "이슈", "화제", "실검", "실시간검색", "최신소식", "최근소식", "새소식", "논란", "속보", "특보", "뉴스", "소식"]
    private static let DEOT = ["업데이트", "최신", "최근", "결과", "어떻게됐", "요약", "논란", "화제", "소식"]
    // 뉴스가 아닌 말(길눈에 없는 기능·음악·셈) — 「검정치마」의 정치, 「더하기 사는」의 기사, 「청소기 사용」의 기사에 걸리지 않게
    private static let ANIM = ["트위터", "트윗", "페이스북", "인스타", "유튜브", "카톡", "메일", "환율", "주가", "주식", "코인",
        "더하기", "빼기", "곱하기", "나누기", "청소기", "음악", "노래", "앨범", "곡",
        "날씨", "미세먼지", "신호기", "현장영상해설"]   // 날씨·신호기·현장영상해설은 두 앱 모두 그 처리로
    private static let GAL: [(String, [String])] = [
        ("jeongchi", ["선거", "총선", "대선", "대통령", "국회", "정당", "여론조사", "정치", "정부", "장관", "의회", "외교", "시의회"]),
        ("spo", ["리그", "야구", "축구", "농구", "배구", "골프", "올림픽", "월드컵", "스포츠", "선수", "점수", "연예", "시상식", "경기결과"]),
        ("gyeongje", ["경제", "물가", "금리", "부동산", "수출", "기업"]),
        ("gukje", ["세계", "국제", "해외", "미국", "중국", "일본", "유럽", "동남아"]),
        ("sahoe", ["사회", "사건", "사고", "시위", "화재", "지진", "코로나", "재난"])
    ]

    private static func mat(_ p: String, _ z: String) -> Bool { z.range(of: p, options: .regularExpression) != nil }

    /** 뉴스를 청하시는 말인가 — z 는 띄어쓰기를 뺀 말 */
    static func mutneunInga(_ z0: String) -> Bool {
        let z = z0.replacingOccurrences(of: "영화제", with: "").replacingOccurrences(of: "축제", with: "")
        if !z.contains("뉴스") && ANIM.contains(where: { z.contains($0) }) { return false }
        if mat("기사(읽|들|보여|알려|있|를|목록|제목|요약|$)", z) &&
            !(z.contains("택시기사") || z.contains("기사님") || z.contains("운전기사") || z.contains("버스기사")) { return true }
        if SINHO.contains(where: { z.contains($0) }) { return true }
        // 「오후 두 시 네 시 사이에 무슨 일 있어」는 일정, 「동네에 무슨 일 있어」는 고장 이야기 쪽이라 뉴스로 잡지 않음
        if ILEO.contains(where: { z.contains($0) }) && !["오전", "오후", "사이에", "동네", "지역", "근처", "여기", "이곳"].contains(where: { z.contains($0) }) &&
            (SESANG.contains(where: { z.contains($0) }) || mat("[가-힣]{2,}(에서|에)(는)?(무슨|어떤)일", z)) { return true }
        let g = GAL.contains(where: { $0.1.contains(where: { z.contains($0) }) }) || (z.contains("경기") && !z.contains("경기도"))
        return g && DEOT.contains(where: { z.contains($0) })
    }

    /** 뉴스 갈래(정치·스포츠·경제·국제·사회) — 모르면 nil */
    static func galrae(_ z: String) -> String? {
        if let g = GAL.first(where: { $0.1.contains(where: { z.contains($0) }) }) { return g.0 }
        return z.contains("경기") && !z.contains("경기도") ? "spo" : nil
    }

    /** 가자는 말(「SBS 방송국 가자」, 「YTN 가 줘」) — 이런 말은 뉴스·라디오로 먼저 잡지 않고 길 안내로 */
    static func gajaMal(_ z: String) -> Bool { mat("가(자|줘|주|고싶|려|볼래)|갈래|데려", z) }

    /** 라디오를 청하시는 말(방송국·주파수·SBS·CBS·국악방송 …) */
    static func radioMal(_ z: String) -> Bool {
        let zl = z.lowercased()
        return ["라디오", "방송국", "주파수", "sbs", "에스비에스", "cbs", "씨비에스", "tbn", "티비엔", "국악방송", "경인방송", "ytn", "와이티엔"].contains(where: { zl.contains($0) })
    }
}

// MARK: 2.503.0 (261207, 이사장님 승인) 묻는 말 가리기·지하철 문 물음
extension MalHagi {
    /// 2.503.0 여정 미리 듣기에서 「출발」로 정했을 때 여쭙던 물음을 비움
    func mureumBiugi() { mureum = .eopseum }

    /// 2.503.0 「거제도에서 서울까지」, 「서울에서 대전 시청까지 가는 길」 — (떠나는 곳, 가는 곳). 「여기서」, 「지금 자리에서」는 nil(보통 길)
    /// 2.503.0 「서울」, 「대전」처럼 도시 이름만 말씀하시면 그 도시의 시청으로 찾음(「서울」을 찾으면 서울식물원이 먼저 나오던 일)
    static func sichungMal(_ s: String) -> String {
        let z = MalSajeon.ttuk(s)
        let si = ["서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종", "제주", "수원", "성남", "고양", "용인", "창원", "청주", "전주", "천안", "포항", "김해", "상주", "거제", "춘천", "원주", "강릉", "목포", "여수", "순천", "안동", "구미", "경주", "진주", "통영", "군산", "익산", "평택", "의정부", "파주", "김포", "안산", "안양", "부천", "화성", "남양주", "시흥", "광명", "충주", "제천", "공주", "아산", "서산", "논산", "정읍", "남원", "김천", "영주", "문경", "경산", "밀양", "양산", "사천", "속초", "삼척", "동해", "태백", "서귀포", "오산", "하남", "이천", "안성", "여주", "구리", "포천", "동두천", "양주", "의왕", "군포", "과천", "당진", "보령", "계룡", "나주", "광양", "김제", "영천"]
        if si.contains(z) { return z + "시청" }
        if z.hasSuffix("시"), si.contains(String(z.dropLast())) { return z + "청" }
        return s
    }

    static func buteoTteokgi(_ s0: String, gilMureum: Bool = true) -> (String, String)? {
        var s = s0.trimmingCharacters(in: .whitespaces)
        for a in ["길눈아 ", "길눈 ", "하이 길눈 "] where s.hasPrefix(a) { s = String(s.dropFirst(a.count)) }
        for b in ["가는 길 알려 줘", "가는 길 알려줘", "가는 길", "가자고", "가자", "가고 싶어", "갈래", "가려고 해", "가려면", "갈려면", "갈라면"] where s.hasSuffix(b) {
            s = String(s.dropLast(b.count)).trimmingCharacters(in: .whitespaces); break
        }
        // 길 묻는 말(가는 길·어떻게 가)이 아니면 「○○에서 △△까지」로 끝날 때만(「집에서 가까운 약국」은 아님)
        if !gilMureum && !s.hasSuffix("까지") { return nil }
        guard let r = s.range(of: "에서 ") else { return nil }
        let bu = String(s[..<r.lowerBound]).trimmingCharacters(in: .whitespaces)
        var mo = String(s[r.upperBound...]).trimmingCharacters(in: .whitespaces)
        for p in ["까지는", "까지", "으로", "로"] where mo.hasSuffix(p) && mo.count > p.count + 1 { mo = String(mo.dropLast(p.count)).trimmingCharacters(in: .whitespaces); break }
        let bz = MalSajeon.ttuk(bu), mz = MalSajeon.ttuk(mo)
        guard bz.count >= 2, mz.count >= 2, bz.count <= 20, mz.count <= 20 else { return nil }
        if ["여기", "이곳", "지금", "지금자리", "현재위치", "내자리", "우리집앞", "여기서"].contains(bz) { return nil }
        if ["어떻게", "뭐", "무엇", "어디"].contains(where: { mz.hasPrefix($0) }) { return nil }
        return (bu, mo)
    }

    /// 묻는 말인가 — 「어느」, 「몇」, 「방향」, 「알려」, 「~때」, 「~시 」가 들어 있으면(「서울역 하차 시 어느 방향으로 나가」)
    static func mureumMal(_ z: String) -> Bool {
        let k = ["어느", "몇번", "몇", "방향", "알려", "어디로", "어떻게", "할때", "릴때", "탈때", "하차시", "환승시", "갈아탈", "나가야", "나가는", "가까운문", "가까워"]
        return k.contains { z.contains($0) }
    }

    /// 「충무로역에서 갈아탈 때 몇 번 문이 가까워」, 「서울역 내릴 때 어느 쪽 문이야」 — 대답 말(아니면 nil). 빠른 하차는 따로 말씀드림
    static func munMureum(_ t: String, _ z: String) -> String? {
        let ttae = ["내릴때", "갈아탈때", "환승할때", "하차할때", "하차시", "환승시", "내리는문", "갈아타는문", "내릴문", "내리면"].contains { z.contains($0) }
        let mun = ["몇번문", "어느문", "어느쪽", "어느방향", "무슨문", "문이가까", "가까운문", "나가", "방향", "문번호", "몇번째"].contains { z.contains($0) }
        guard ttae && mun else { return nil }
        // 역 이름 — 「역」 앞 말
        guard let re = try? NSRegularExpression(pattern: "([가-힣0-9]{1,10})\\s*역"),
              let m = re.firstMatch(in: t, range: NSRange(location: 0, length: (t as NSString).length)) else {
            return "어느 역인지 함께 말씀해 주십시오. 예를 들어 충무로역에서 갈아탈 때 몇 번 문이 가까워라고 말씀하시면 됩니다."
        }
        var yeok = (t as NSString).substring(with: m.range(at: 1))
        // 지금 가는 지하철 길에 있는 역이면 그 호선과 앞 역으로
        if let g = JihacheolEngine.shared.gil {
            var apYeok = g.from   // jina 에는 타는 역이 빠져 있음 — 첫 역의 앞 역은 탄 역
            for gu in g.gugan {
                let names = gu.jina.map { JihacheolEngine.ireum($0) }
                defer { apYeok = names.last ?? apYeok }
                if let k = names.firstIndex(where: { $0 == yeok || $0.hasPrefix(yeok) }) {
                    yeok = names[k]
                    let jeon = k > 0 ? names[k - 1] : apYeok
                    var mal = "\(yeok)역에서 \(gu.hoseon) 열차를 내리실 때, " + (MunBanghyang.si(gu.hoseon, yeok).map { "열차가 가는 쪽을 12시로 보면 \($0)시 쪽 문이 열립니다." } ?? "내리는 문이 어느 쪽인지는 자료가 없습니다.")
                    if MunBanghyang.hoBeonho(gu.hoseon) != nil { mal += " 빠른 하차 정보를 이어서 알려 드리겠습니다."; MunBanghyang.ppareun(gu.hoseon, yeok, jeon: jeon) }
                    return mal
                }
            }
        }
        // 가는 길에 없는 역 — 호선마다 열리는 문 쪽(가는 방향과 상관없이 같음)
        var mal: [String] = []
        for h in 1...8 {
            let ho = "\(h)호선"
            if let s = MunBanghyang.si(ho, yeok) { mal.append("\(ho)은 \(s)시 쪽") }
        }
        if mal.isEmpty {
            return "\(yeok)역은 내리는 문 방향 자료가 없습니다. 서울교통공사 1호선부터 8호선 역만 알려 드릴 수 있습니다."
        }
        return "\(yeok)역에서 내리실 때 열차가 가는 쪽을 12시로 보면, " + mal.joined(separator: ", ") + " 문이 열립니다. 빠른 하차 문 번호는 그 역으로 가는 길을 시작하시면 한 정거장 전에 가시는 방향에 맞추어 알려 드립니다."
    }
}
