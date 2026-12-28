// 음악·방송 엔진 — 앱 2.8.0 (빌드 260928-10), 이사장님 승인(가1·나1).
// 길 위의 음악(나스 음악·누구나 음악), 라디오, TV 소리, 지금 세상 이야기(기사 읽기)를 한 곳에서 틉니다.
// ① 화면을 옮겨도, 폰을 잠가도, 길 찾기 탭에서 안내를 받아도 끊기지 않음(앱 자체 재생기)
// ② 길눈 안내 말이 나오면 방송 소리를 작게 줄였다가 끝나면 되돌림, 경고만 멈췄다가 말하고 다시 틂(가1)
// ③ 말로 하기가 명령을 듣는 동안과 영상통화 동안에는 잠시 멈춤
// ④ 끊기거나 16초 넘게 제자리면 저절로 다시 이음(라디오·TV는 새 주소를 받아)
// ⑤ 여정이 아닐 때 이어폰 단추가 방송을 다룸(나1 — RemoteDanchu가 나눠 줌)
// 나스 쪽은 손대지 않고 웹 길눈과 같은 자료 창고(eumak.php, nuguna, sori.php, sesang.php, gojang.php)를 씁니다.
import Foundation
import AVFoundation
import MediaPlayer
import UIKit
import Combine

enum BangsongJong: String {
    case eopseum, eumak, nuguna, radio, tv, gisa
}

struct EumakGok: Identifiable, Hashable {
    let f: String
    let ireum: String
    var s: String = ""   // 2.19.0 고장 노래에 서버가 붙인 표 — 열쇠 없이 그 곡만 틀 수 있음
    var id: String { f }
}

struct NugunaGok: Identifiable, Hashable {
    let sn: String
    let ireum: String
    let jakgok: String
    let jeojakja: String
    let jogeon: String
    let bun: String
    let mp3: String
    var id: String { sn + mp3 }
    var pyosi: String {
        "저작자 \(jeojakja)" + (jakgok.isEmpty ? "" : ", 원곡 \(jakgok)") + ", 출처 공유마당(한국저작권위원회), 이용 조건 \(jogeon)"
    }
}

struct Chaeneol: Identifiable, Hashable {
    let id: String
    let name: String
    let freq: String
    let kind: String   // radio, tv
    var grp: String = ""   // 2.120.0 (261028-I74, 방클 쪽지 2026-10-28·이사장님 지시 「방송에 관한거 적용해 길눈을 수정」, 안드로이드 2.85.0과 같음) 분류(지상파·홈쇼핑·KBS …)
    var julMal: String { freq.isEmpty ? name : "\(name) \(freq)" }
}

struct Gisa: Identifiable, Hashable {
    let saem: String
    let jemok: String
    let yoyak: String
    let juso: String
    let ttaeMal: String
    let sokbo: Bool
    var id: String { juso + jemok }
    var julMal: String { jemok + (ttaeMal.isEmpty ? "" : ", \(saem) \(ttaeMal)") }
}

final class BangsongEngine: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static let shared = BangsongEngine()

    /// 2.46.0 꼭 맞는 곡이 없을 때 권한 비슷한 곡(말로 하기에서 "네" 하시면 틂)
    var biseutQ: String?

    // MARK: 화면이 보는 것
    @Published private(set) var jong: BangsongJong = .eopseum
    @Published private(set) var jemok = ""            // 지금 나오는 곡·채널·기사 이름
    @Published private(set) var sangtaeMal = ""       // 한 번만 알릴 상태(연결 중, 다시 잇는 중)
    @Published private(set) var meomchum = false      // 이용자가 멈춤
    /// 2.59.0 통화로 멈춘 방송이 있음 — 길 찾기 첫 화면·음악·방송 첫 화면 맨 위에 「방송 이어 듣기」
    @Published private(set) var jeonhwaDwi = false
    private var jeonhwaJeonNaneun = false
    @Published private(set) var eumakDeureom = false  // 나스 음악 열쇠로 들어옴
    @Published private(set) var cheoumIra = false     // 나스 음악 열쇠가 아직 정해지지 않음
    @Published private(set) var galraeDeul: [String] = []
    @Published private(set) var gokMok: [EumakGok] = []
    @Published private(set) var gokI = -1
    @Published private(set) var jadoKyeojim = false
    @Published private(set) var jadoJul = ""
    @Published private(set) var nugunaPyosi = ""
    @Published private(set) var chaeneolDeul: [Chaeneol] = []
    @Published private(set) var chaeneolNote = ""
    @Published private(set) var gisaMok: [Gisa] = []
    @Published private(set) var gisaI = -1
    @Published private(set) var gisaMeori = ""
    @Published private(set) var gisaBon: [String] = []
    @Published private(set) var gisaIlkneun = false
    @Published var yeongsangKkeum: Bool {
        didSet {
            UserDefaults.standard.set(yeongsangKkeum, forKey: "gn.yeongsangKkeum")
            hwajilMatchugi()
        }
    }

    let player = AVPlayer()
    private let gisaSynth = AVSpeechSynthesizer()
    private var gisaMajimak: AVSpeechUtterance?
    private var naebuMeomchum = Set<String>()   // gyeonggo, deutgi, tonghwa
    private var malJung = false
    /// 2.135.0 (261125, 이사장님 승인 2026-11-25 「라디오 소리도 조절이 안 되고」) 이용자가 정한 라디오 크기(0.2~1.0) — 길눈 말소리와 따로, 기억함
    var jeongKeugi: Float = {
        let v = UserDefaults.standard.object(forKey: "gn.bangsongKeugi") as? Double ?? 1.0
        return Float(min(1.0, max(0.2, v)))
    }()
    /// 라디오 크기만 바꿈 — 한 번에 20퍼센트, 바꾼 크기(퍼센트)를 돌려줌
    func keugiBakkugi(_ deo: Bool) -> Int {
        jeongKeugi = min(1.0, max(0.2, jeongKeugi + (deo ? 0.2 : -0.2)))
        UserDefaults.standard.set(Double(jeongKeugi), forKey: "gn.bangsongKeugi")
        if !malJung { ramp?.invalidate(); ramp = nil; player.volume = mokpyoKeugi }
        Girok.shared.namgi("bangsong_keugi_bakkum", ["keugi": Int((jeongKeugi * 100).rounded())])
        return Int((jeongKeugi * 100).rounded())
    }
    /// 2.138.0 (261125, 이사장님 말씀 「라디오가 나오는 중에 화면을 만지면 라디오·음악 소리를 지금의 10퍼센트만 남기고 작게」)
    ///   화면을 만지시거나(보이스오버 커서가 옮겨 감) 「하이」로 부르기 시작하시면 방송을 정한 크기의 10퍼센트로 줄여 두었다가, 잠잠해지면 되돌림
    static let MANJIM: Float = 0.1
    private var jurimKkaji = Date.distantPast
    private var jurimSigye: Timer?
    /// 지금 있어야 할 방송 크기 — 만짐·부름으로 줄인 동안은 10퍼센트, 길눈이 말하는 동안은 45퍼센트, 그 밖에는 정한 크기
    private var mokpyoKeugi: Float {
        if Date() < jurimKkaji { return jeongKeugi * BangsongEngine.MANJIM }
        return malJung ? BangsongEngine.JAGEUN * jeongKeugi : jeongKeugi
    }
    /// cho 초 동안 방송을 10퍼센트로 줄임(거듭 부르면 늘림) — 끝나면 부드럽게 되돌림
    func jamkkanJurim(_ cho: Double, _ iyu: String) {
        guard itda, jong != .gisa, naebuMeomchum.isEmpty, !meomchum else { return }
        let cheot = Date() >= jurimKkaji
        jurimKkaji = max(jurimKkaji, Date().addingTimeInterval(cho))
        ramp?.invalidate(); ramp = nil
        player.volume = mokpyoKeugi
        if cheot { Girok.shared.namgi("bangsong_manjim_jurim", ["iyu": iyu, "jong": jong.rawValue]) }
        jurimSigye?.invalidate()
        jurimSigye = Timer.scheduledTimer(withTimeInterval: max(0.2, jurimKkaji.timeIntervalSinceNow + 0.05), repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.jurimSigye = nil
            if Date() >= self.jurimKkaji && !self.malJung { self.sseurukDollim() }
        }
    }
    /// 2.135.0 말이 끝난 뒤 되돌리기를 잠깐 기다림 — 안내가 이어지면 줄인 채로 둠(오르내림 줄임)
    private var dollimSigye: Timer?
    /// 2.126.0 (261109-I80) 길눈 말 때문에 방송을 작게 한 때 — 말 끝 신호를 놓쳐 작은 채로 남는 일을 풀려고
    private var malSijakTtae = Date.distantPast
    private var jigeumChaeneol: Chaeneol?
    /// 2.115.0 (261027-I69) 듣기 예약이 지금 나오는 채널을 알게
    var jigeumChaeneolId: String? { jigeumChaeneol?.id }
    private var nuguna: [NugunaGok] = []
    private var nugunaJul: [NugunaGok] = []
    private var nugunaI = -1
    private var kkeutGwanchal: Any?
    private var sigye: Timer?
    private var jadoSigye: Timer?
    private var jadoKey = ""
    private var majimakJari = -1.0
    private var majimakUmjik = Date()
    private var ieumSu = 0
    /// 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 틀 때마다 하나씩 늘림 — 미뤄 둔 다시 잇기는 번호가 같을 때만(안드로이드 teulgiBeon 과 같음)
    private var teulgiBeon = 0
    private var meomchunTtae: Date?
    // 2.122.0 (261029-I76, 이사장님 승인 2026-10-29 「1」) 문자 알림처럼 짧은 끊김 뒤 저절로 잇기
    private var bakkatGgadak = ""          // 바깥 까닭으로 멈춘 까닭(ireopon·dareunApp)
    private var kkeunkimSijakTtae: Date?   // 아이폰이 소리를 끊은 때
    private var kkeunkimDasiTtae: Date?    // 아이폰이 「다시 틀어도 된다」고 돌려준 때
    private var gaengsinJakeop: DispatchWorkItem?   // 2.122.0 방송사 주소가 끝나기 전에 새 주소 받기
    private var ssak = Set<AnyCancellable>()
    private var sttGwanchal: NSKeyValueObservation?
    /// 협회 폰의 열쇠가 먼저, 없으면 우수 이용자로 허락받은 표(2.514.0 이사장님 12-21)
    private var tk: String { let t = Yeolsoe.ilgi("eumakTk") ?? ""; return t.isEmpty ? Pyochang.shared.eumakPyo : t }
    var eumakYeollim: Bool { !tk.isEmpty }

    static let ppuri = "https://lvd.ada.or.kr"

    override init() {
        yeongsangKkeum = (UserDefaults.standard.object(forKey: "gn.yeongsangKkeum") as? Bool) ?? false
        super.init()
        gisaSynth.delegate = self
        player.automaticallyWaitsToMinimizeStalling = true
    }

    func sijak() {
        // 영상통화 동안에는 잠시 멈춤
        GinGeup.shared.$sangtae
            .map { $0 != .eopseum }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] t in self?.naebu("tonghwa", t) }
            .store(in: &ssak)
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in self?.jikigi() }
        // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 이어폰이 빠지거나 다른 앱이 소리를 가져가면
        //   멈춘 채로 둠(안드로이드 Bangsong.kt 와 같게) — 멈춤 지킴이가 16초 뒤 스피커로 다시 트는 일 막기
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] n in
            guard let self = self,
                  let v = n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let r = AVAudioSession.RouteChangeReason(rawValue: v),
                  r == .oldDeviceUnavailable else { return }
            // 지금 소리가 폰 스피커로 나오게 되었을 때만(블루투스 갈아타기 따위는 건드리지 않음)
            let naegeot = AVAudioSession.sharedInstance().currentRoute.outputs.contains {
                $0.portType == .builtInSpeaker || $0.portType == .builtInReceiver
            }
            guard naegeot else { return }
            self.bakkatMeomchum("ireopon")
        }
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            guard let self = self,
                  let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let ty = AVAudioSession.InterruptionType(rawValue: v) else { return }
            // 2.122.0 (261029-I76, 이사장님 승인 2026-10-29 「1」) 끊김이 끝났다는 알림 — 아이폰이 「다시 틀어도 된다」고 하면 짧은 끊김으로 보고 이어 틂
            //   (10월 29일 8시 4분 문자 알림이 4초 만에 소리를 돌려주었는데 라디오가 멈춘 채로 남던 일)
            if ty == .ended {
                let ov = (n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt) ?? 0
                let dasi = AVAudioSession.InterruptionOptions(rawValue: ov).contains(.shouldResume)
                if self.itda {
                    Girok.shared.namgi("bangsong_kkeunkim_kkeut", ["dasi": dasi, "jong": self.jong.rawValue, "meomchum": self.meomchum, "ggadak": self.bakkatGgadak])
                }
                if dasi { self.kkeunkimDasiTtae = Date(); self.jjalbeunKkeunkimIeum() }
                return
            }
            guard ty == .began else { return }
            if let rv = n.userInfo?[AVAudioSessionInterruptionReasonKey] as? UInt,
               AVAudioSession.InterruptionReason(rawValue: rv) == .appWasSuspended { return }   // 앱이 잠들어 있던 동안의 묵은 알림
            self.kkeunkimSijakTtae = Date()
            self.kkeunkimDasiTtae = nil
            // 2.122.0 길눈 말 때문에 5분의 1로 줄여 둔 방송 소리를 곧바로 제자리로 — 끊김 뒤 작은 소리로 남던 일
            if self.malJung { self.malKkeut() }
            // 전화는 jeonhwa 가 맡음 — 3초 기다려 전화·영상통화·말로 하기가 아닐 때만 멈춘 채로
            let beon = self.teulgiBeon
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                guard beon == self.teulgiBeon, self.naebuMeomchum.isEmpty,
                      GinGeup.shared.sangtae == .eopseum,
                      self.jong != .gisa, self.player.rate == 0 else { return }
                // 2.122.0 3초 안에 이미 「다시 틀어도 된다」를 받았으면 멈춰 두지 않고 이어 틂
                if self.kkeunkimDasiTtae != nil, !self.meomchum, !JeonhwaGamsi.shared.jeonhwaJung {
                    Girok.shared.namgi("bangsong_jeojeollo_ieum", ["jong": self.jong.rawValue, "cho": 3])
                    self.dasiTeulgi()
                    return
                }
                self.bakkatMeomchum("dareunApp")
            }
        }
    }

    /// 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 바깥 까닭(이어폰 빠짐·다른 앱)으로 멈춤 — 이용자가 다시 틀기를 누르셔야 이어짐
    private func bakkatMeomchum(_ ggadak: String) {
        guard itda, !meomchum else { return }
        meomchum = true
        meomchunTtae = Date()
        bakkatGgadak = ggadak
        if jong == .gisa { if gisaSynth.isSpeaking { gisaSynth.pauseSpeaking(at: .immediate) } } else { player.pause() }
        Girok.shared.namgi("bangsong_bakkat_meomchum", ["jong": jong.rawValue, "ggadak": ggadak])
        pyosiGaengsin()
    }

    /// 2.122.0 (261029-I76, 이사장님 승인 2026-10-29 「1」) 문자 알림처럼 짧은 끊김 뒤 아이폰이 「다시 틀어도 된다」고 하면 —
    ///   다른 앱 때문에 멈춘 지 90초 안이고 전화·영상통화가 아니면 저절로 이어 틂.
    ///   이어폰이 빠졌을 때와 다른 앱이 오래 소리를 가져간 때는 지금처럼 멈춘 채로(10월 17일 승인 그대로)
    private func jjalbeunKkeunkimIeum() {
        guard itda, meomchum, bakkatGgadak == "dareunApp",
              let s = kkeunkimSijakTtae, Date().timeIntervalSince(s) < 90,
              !JeonhwaGamsi.shared.jeonhwaJung, GinGeup.shared.sangtae == .eopseum else { return }
        meomchum = false
        bakkatGgadak = ""
        Girok.shared.namgi("bangsong_jeojeollo_ieum", ["jong": jong.rawValue, "cho": Int(Date().timeIntervalSince(s))])
        if naebuMeomchum.isEmpty { dasiTeulgi() }
    }

    /// 지금 소리가 나고 있거나 멈춰 둔 방송이 있음
    var itda: Bool { jong != .eopseum }
    /// 지금 실제로 소리를 내는 중
    var naneunJung: Bool { jong != .eopseum && !meomchum && naebuMeomchum.isEmpty }

    // MARK: 소리 자리

    /// 방송이 쓸 소리 자리 — 재생 전용, 다른 앱과 섞지 않음(이어폰 단추가 길눈으로 오게)
    func sesyeonJapgi() {
        MeomchumJikim.jaguk("방송 소리 세션 잡기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        NunGwanri.gamgi("bangsong")   // 2.516.14 할일장 50 방송·라디오·TV를 트시면 카메라 눈을 감음(걷는 중이면 그대로)
        let s = AVAudioSession.sharedInstance()
        if MalDeutgi.shared.dolgoItda && s.category == .playAndRecord { try? s.setActive(true); return }   // 말로 하기 마이크가 열려 있음(2.12.1 이어폰 단추보다 먼저)
        if RemoteDanchu.shared.kyeojim { RemoteDanchu.shared.sesyeonJapgi(); return }
        do {
            // 2.127.0 (261109-I81) 길눈 안내 말이 먼저 「재생·음성 안내(VoicePrompt)·다른 소리 낮추기」로 잡아 둔 채 방송이 시작되면
            //   종류가 같은 「재생」이라 그대로 두어서, 방송 내내 음성 안내 방식으로 나왔음(이사장님 11-09 기록: Playback/VoicePrompt/19).
            //   화면을 만지면 낭독기 말과 겹쳐 소리가 커졌다 작아짐 → 종류만이 아니라 방식·섞기까지 방송 방식으로 바로잡음
            if s.category != .playback || s.mode != .default || !s.categoryOptions.isEmpty { SoriGirok.nuga = "bangsong"; try s.setCategory(.playback, mode: .default, options: []) }
            try s.setActive(true)
        } catch {
            let code = (error as NSError).code
            Girok.shared.namgi("bangsong_oryu", ["dan": "sesyeon", "code": code])
            // 2.145.0 (261130-I99, 이사장님 승인 2026-11-30 「속히 수정」) 폰이 잠겼거나 길눈이 뒤에 있을 때는 다른 소리를 끊고 들어가지 못함(!int).
            //   11-30 출근길에 이 실패를 30분 동안 315번 되풀이했음 → 섞기로라도 한 번 열고, 바로잡기는 잠시 쉼(SoriGirok)
            if code == 560557684 {
                sesyeonSilpaeTtae = Date()
                do {
                    try s.setCategory(.playback, mode: .default, options: [.mixWithOthers])
                    try s.setActive(true)
                    Girok.shared.namgi("bangsong_seokgi", ["ok": true])
                } catch {
                    Girok.shared.namgi("bangsong_seokgi", ["ok": false, "code": (error as NSError).code])
                }
            }
        }
    }
    /// 2.145.0 마지막으로 소리 자리를 잡지 못한(!int) 때 — 이 뒤 얼마 동안은 방식 바로잡기를 하지 않음
    private(set) var sesyeonSilpaeTtae: Date?

    // MARK: 길눈 말과 함께(가1)

    /// 길눈이 말을 시작함 — 보통 말은 소리를 작게, 경고는 멈춤
    func malSijak(_ geup: MalGeup) {
        guard itda else { return }
        malJung = true
        dollimSigye?.invalidate(); dollimSigye = nil   // 2.135.0 되돌리기 전에 다음 말이 오면 줄인 채로 이어 감
        if geup == .gyeonggo {
            naebu("gyeonggo", true)
        } else if jong == .gisa {
            if gisaSynth.isSpeaking && !gisaSynth.isPaused { gisaSynth.pauseSpeaking(at: .word) }
        } else {
            // 2.130.0 (261121-I84, 이사장님 승인 2026-11-21 「1」) 방송은 길눈 말에 지장이 없을 만큼만 줄임(전에는 0.2로 크게 줄여 줄었다 커짐이 거슬렸음)
            ramp?.invalidate(); ramp = nil
            let jeon = player.volume
            player.volume = mokpyoKeugi   // 2.138.0 만짐으로 줄인 동안은 10퍼센트 그대로
            malSijakTtae = Date()
            if jeon > player.volume + 0.01 { Girok.shared.namgi("bangsong_jageum", ["jong": jong.rawValue]) }   // 2.126.0 방송을 작게 한 때를 기록(2.135.0 실제로 줄였을 때만)
        }
    }

    /// 길눈이 말을 마침 — 되돌림
    func malKkeut() {
        guard malJung else { return }
        malJung = false
        naebu("gyeonggo", false)
        // 2.135.0 (261125) 1.5초 조용하면 되돌림 — 안내가 잇달면 줄인 채로 두어 라디오가 오르내리지 않게(11-25 아침 20분에 140번 오르내림)
        dollimSigye?.invalidate()
        dollimSigye = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
            guard let self = self, !self.malJung else { return }
            self.dollimSigye = nil
            if self.player.volume < self.jeongKeugi - 0.01 { Girok.shared.namgi("bangsong_doedollim", ["jong": self.jong.rawValue, "cho": Int(Date().timeIntervalSince(self.malSijakTtae))]) }   // 2.126.0
            self.sseurukDollim()   // 2.130.0 (261121-I84, 이사장님 승인 2026-11-21 「1」) 0.6초에 걸쳐 부드럽게 되돌림
        }
        if jong == .gisa && gisaIlkneun && !meomchum && naebuMeomchum.isEmpty && gisaSynth.isPaused {
            gisaSynth.continueSpeaking()
        }
    }

    /// 2.130.0 (261121-I84, 이사장님 승인 2026-11-21 「1」) 길눈 말 동안의 방송 크기(1.0이 정한 크기)
    static let JAGEUN: Float = 0.45
    private var ramp: Timer?
    /// 0.6초에 걸쳐 정한 크기로 부드럽게 되돌림
    private func sseurukDollim() {
        ramp?.invalidate()
        let v0 = player.volume
        var i = 0
        ramp = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] t in
            guard let self = self else { t.invalidate(); return }
            i += 1
            if self.malJung { t.invalidate(); return }
            let k = self.mokpyoKeugi   // 2.138.0 만짐으로 줄인 동안은 10퍼센트에서 멈춤
            self.player.volume = i >= 6 ? k : v0 + (k - v0) * Float(i) / 6
            if i >= 6 { t.invalidate(); self.ramp = nil }
        }
    }

    /// 말로 하기가 명령을 듣는 동안 멈춤
    /// 2.126.0 (261109-I80, 이사장님 승인 2026-11-09) 길눈이 말을 마쳤는데 말 끝 신호가 오지 않아 방송이 작은 채(0.2)로 남으면
    ///   말이 없는 채 2.5초가 지나면 저절로 되돌림(안드로이드 길눈 0.5초 살피기와 같은 잣대) — 화면을 만질 때마다 갑자기 커졌다 작아지는 일을 막음. SoriGirok 이 1초마다 부름
    func jageunChaeNamumPulgi() {
        guard malJung, Date().timeIntervalSince(malSijakTtae) > 2.5, !SoriEngine.shared.bappeum else { return }
        Girok.shared.namgi("bangsong_jageum_pulgi", ["jong": jong.rawValue, "cho": Int(Date().timeIntervalSince(malSijakTtae))])
        malKkeut()
    }

    func deutgiMeomchum(_ t: Bool) { naebu("deutgi", t) }
    /// 2.12.2 "하이 길눈"을 들은 때부터 명령을 마칠 때까지 멈춤
    func bureumMeomchum(_ t: Bool) { naebu("bureum", t) }

    private func naebu(_ k: String, _ t: Bool) {
        let jeon = naebuMeomchum.isEmpty
        if t { naebuMeomchum.insert(k) } else { naebuMeomchum.remove(k) }
        let hu = naebuMeomchum.isEmpty
        guard itda, !meomchum, jeon != hu else { return }
        if !hu {
            meomchunTtae = Date()
            if jong == .gisa { if gisaSynth.isSpeaking { gisaSynth.pauseSpeaking(at: .immediate) } } else { player.pause() }
        } else {
            dasiTeulgi()
        }
    }

    /// 멈췄던 것을 다시 — 생방송을 1분 넘게 멈췄으면 새로 이음
    private func dasiTeulgi() {
        let oraeMeomchum = Date().timeIntervalSince(meomchunTtae ?? Date()) > 60
        meomchunTtae = nil
        sesyeonJapgi()
        switch jong {
        case .gisa:
            if gisaSynth.isPaused { gisaSynth.continueSpeaking() }
        case .radio, .tv:
            if oraeMeomchum, let c = jigeumChaeneol { chaeneolTeulgi(c, malHagi: false) } else { player.play() }
        case .eumak, .nuguna:
            player.play()
        case .eopseum:
            break
        }
        pyosiGaengsin()
    }

    // MARK: 이용자 단추

    // MARK: 2.59.0 전화(이사장님 지시 2026-10-09) — 전화 중에는 멈추고(지킴이도 다시 틀지 않음), 끝나면 저절로 틀지 않고 「방송 이어 듣기」

    func jeonhwa(_ on: Bool) {
        DispatchQueue.main.async {
            if on {
                self.jeonhwaJeonNaneun = self.naneunJung
                self.naebu("jeonhwa", true)
                return
            }
            guard self.naebuMeomchum.contains("jeonhwa") else { return }
            if !self.itda || !self.jeonhwaJeonNaneun || Seoljeong.shared.tonghwaDwiIeum {
                self.naebu("jeonhwa", false)
                return
            }
            // 저절로 다시 틀지 않음 — 이용자 멈춤으로 돌려 두고 단추를 보임
            self.meomchum = true
            if self.meomchunTtae == nil { self.meomchunTtae = Date() }
            self.naebuMeomchum.remove("jeonhwa")
            self.jeonhwaDwi = true
            Girok.shared.namgi("jeonhwa_dwi", ["jong": self.jong.rawValue])
            self.pyosiGaengsin()
        }
    }

    /// 「방송 이어 듣기」 — 통화 전에 듣던 것을 다시
    func ieoDeutgi() {
        jeonhwaDwi = false
        if itda && meomchum { meomchumTogeul() }
    }

    /// 멈춤과 다시 틀기
    func meomchumTogeul() {
        guard itda else { return }
        jeonhwaDwi = false   // 2.59.0 손수 누르시면 이어 듣기 단추는 거둠
        if meomchum {
            meomchum = false
            if naebuMeomchum.isEmpty { dasiTeulgi() }
        } else {
            meomchum = true
            meomchunTtae = Date()
            if jong == .gisa { gisaSynth.pauseSpeaking(at: .word) } else { player.pause() }
            pyosiGaengsin()
        }
    }

    /// 다음 곡·다음 채널·다음 기사
    func daeum() {
        switch jong {
        case .eumak: gokTeulgi(gokI + 1)
        case .nuguna: nugunaDaeum()
        case .radio, .tv: chaeneolBakkugi(1)
        case .gisa: gisaYeolgi(gisaI + 1)
        case .eopseum: SoriEngine.shared.mal("지금 틀고 있는 것이 없습니다.", .jeongbo)
        }
    }

    /// 이전 곡·앞 채널·기사 처음부터
    func ijeon() {
        switch jong {
        case .eumak: gokTeulgi(max(0, gokI - 1))
        case .nuguna: nugunaI = max(0, nugunaI - 2); nugunaDaeum()
        case .radio, .tv: chaeneolBakkugi(-1)
        case .gisa: gisaCheoeumButeo()
        case .eopseum: break
        }
    }

    /// 모두 그만
    func geuman(malHagi: Bool = true) {
        guard itda else { return }
        let jeon = jong
        teulgiBeon += 1   // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17)
        jadoKkeugi(malHagi: false)
        player.pause()
        player.replaceCurrentItem(with: nil)
        if gisaSynth.isSpeaking { gisaSynth.stopSpeaking(at: .immediate) }
        gisaIlkneun = false
        jong = .eopseum
        jemok = ""
        sangtaeMal = ""
        meomchum = false
        nugunaPyosi = ""
        kkeutGwanchalChiugi()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        RemoteDanchu.shared.matchugi()
        if malHagi {
            let m: String
            switch jeon {
            case .radio: m = "라디오를 껐습니다."
            case .tv: m = "TV를 껐습니다."
            case .gisa: m = "기사 읽기를 그만둡니다."
            default: m = "음악을 껐습니다."
            }
            SoriEngine.shared.mal(m, .jeongbo)
        }
        Girok.shared.namgi("bangsong_geuman", ["jong": jeon.rawValue])
    }

    /// 지금 무엇이 나오는가
    var jigeumMal: String {
        switch jong {
        case .eopseum: return "지금 틀고 있는 것이 없습니다."
        case .eumak, .nuguna: return "지금 곡은 \(jemok)입니다."
        case .radio: return "지금 \(jemok)을 듣고 계십니다."
        case .tv: return "지금 \(jemok)을 틀어 두셨습니다."
        case .gisa: return "지금 읽는 기사는 \(jemok)입니다."
        }
    }

    // MARK: 재생 속

    private func teulgi(_ url: URL, _ j: BangsongJong, _ ireum: String, seek: Double = 0) {
        if jong == .gisa && j != .gisa {
            gisaSynth.stopSpeaking(at: .immediate)
            gisaIlkneun = false
        }
        sesyeonJapgi()
        kkeutGwanchalChiugi()
        teulgiBeon += 1   // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17)
        let beon = teulgiBeon
        let item = AVPlayerItem(url: url)
        item.preferredForwardBufferDuration = 20
        player.replaceCurrentItem(with: item)
        jong = j
        jemok = ireum
        Girok.shared.namgi("bangsong_teulgi", ["jong": j.rawValue, "beon": beon])   // 2.126.0 곡·채널이 바뀔 때마다(이어 듣는 동안의 빈자리 메움)
        meomchum = false
        naebuMeomchum.remove("gyeonggo")
        hwajilMatchugi()
        majimakJari = -1
        majimakUmjik = Date()
        kkeutGwanchal = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            self?.kkeunnam()
        }
        sttGwanchal = item.observe(\.status, options: [.new]) { [weak self] it, _ in
            DispatchQueue.main.async {
                guard let s = self, s.player.currentItem === it else { return }
                if it.status == .readyToPlay {
                    if seek > 1 { s.player.seek(to: CMTime(seconds: seek, preferredTimescale: 600)) }
                    s.sangtaeMal = ""
                } else if it.status == .failed {
                    // 2.66.0 (261013-I20, 이사장님 승인 2026-10-13 「그래」) 못 받은 까닭(오류 번호)도 남기고, 곧바로 거듭 잇다가 그만두지 않게
                    //   세 번은 2초 뒤, 넷째는 30초 뒤, 그 뒤로는 1분 뒤에 다시 이음(10월 13일 새벽 2시 32분 몇 초 사이 여섯 번 실패하고 멈춘 일)
                    let e = it.error as NSError?
                    Girok.shared.namgi("bangsong_oryu", ["dan": "item", "jong": j.rawValue, "code": e?.code ?? 0, "gyeok": String((e?.domain ?? "").suffix(24))])
                    let dwi: Double = s.ieumSu < 3 ? 2 : (s.ieumSu == 3 ? 30 : 60)
                    // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 그 사이 다른 것을 트셨으면 다시 잇지 않음
                    DispatchQueue.main.asyncAfter(deadline: .now() + dwi) { if beon == s.teulgiBeon { s.dasiIeum() } }
                }
            }
        }
        if naebuMeomchum.isEmpty { player.play() }
        player.volume = mokpyoKeugi   // 2.130.0 (2.135.0 이용자가 정한 크기, 2.138.0 만짐으로 줄인 동안은 10퍼센트)
        pyosiGaengsin()
        RemoteDanchu.shared.matchugi()
    }

    private func kkeutGwanchalChiugi() {
        if let k = kkeutGwanchal { NotificationCenter.default.removeObserver(k) }
        kkeutGwanchal = nil
        sttGwanchal?.invalidate()
        sttGwanchal = nil
    }

    private func kkeunnam() {
        switch jong {
        case .eumak:
            if gokI + 1 < gokMok.count {
                gokTeulgi(gokI + 1, malHagi: false)
            } else {
                SoriEngine.shared.mal("목록의 마지막 곡까지 들으셨습니다.", .jeongbo)
                geuman(malHagi: false)
            }
        case .nuguna:
            // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 한 바퀴 다 들으시면 멈추고 알림(끝없이 되풀이하지 않음)
            if nugunaI + 1 >= nugunaJul.count {
                SoriEngine.shared.mal("누구나 음악을 한 바퀴 다 들으셨습니다. 더 들으시려면 다시 틀어 주십시오.", .jeongbo)
                geuman(malHagi: false)
            } else {
                nugunaDaeum(malHagi: false)
            }
        case .tv, .radio:
            // MBC 듣는방송24처럼 프로그램 단위로 나오는 채널은 끝나면 다음 프로그램으로
            if let c = jigeumChaeneol {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.chaeneolTeulgi(c, malHagi: false) }
            }
        default:
            break
        }
    }

    /// 4초마다 — 멈춤 지킴이
    private func jikigi() {
        guard jong != .eopseum, jong != .gisa, !meomchum, naebuMeomchum.isEmpty else {
            majimakUmjik = Date()
            return
        }
        let t = player.currentTime().seconds
        if t.isFinite && t > max(majimakJari, 0) + 0.5 {   // 2.12.0 새로 이은 흐름이 막 시작한 것은 움직임으로 치지 않음
            majimakJari = t
            majimakUmjik = Date()
            ieumSu = 0
            return
        }
        if Date().timeIntervalSince(majimakUmjik) > 16 { dasiIeum() }
    }

    /// 다시 잇기 — 음악은 멈춘 자리부터, 라디오·TV는 새 주소로
    private func dasiIeum() {
        guard jong != .eopseum, jong != .gisa else { return }
        ieumSu += 1
        majimakUmjik = Date()
        Girok.shared.namgi("bangsong_ieum", ["jong": jong.rawValue, "su": ieumSu])
        // 2.30.0 헛돌기 막기 — 여섯 번 잇달아 잇지 못하면(10월 1일 새벽 곡 불러오기 실패를 4초마다 421번 되풀이) 멈추고 한 번만 알림
        if ieumSu > 5 {
            Girok.shared.namgi("bangsong_meomchum", ["jong": jong.rawValue, "su": ieumSu])
            let ireum: String
            switch jong {
            case .radio: ireum = "라디오"
            case .tv: ireum = "TV"
            default: ireum = "길 위의 음악"
            }
            ieumSu = 0
            sangtaeMal = ""
            geuman(malHagi: false)
            SoriEngine.shared.mal("\(ireum) 연결이 거듭 끊겨 멈췄습니다. 잠시 뒤 다시 틀어 주십시오.", .annae)
            return
        }
        if ieumSu == 2 {
            sangtaeMal = "끊겨서 다시 연결하는 중입니다."
            SoriEngine.shared.mal("끊겨서 다시 연결하는 중입니다.", .jeongbo)
        }
        switch jong {
        case .radio, .tv:
            if let c = jigeumChaeneol { chaeneolTeulgi(c, malHagi: false) }
        case .eumak:
            let jari = max(0, majimakJari)
            if gokI >= 0 && gokI < gokMok.count, let u = gokJuso(gokMok[gokI]) {
                teulgi(u, .eumak, gokMok[gokI].ireum, seek: jari)
            }
        case .nuguna:
            let jari = max(0, majimakJari)
            if nugunaI >= 0 && nugunaI < nugunaJul.count, let u = URL(string: BangsongEngine.ppuri + "/jeom/nuguna/" + nugunaJul[nugunaI].mp3) {
                teulgi(u, .nuguna, nugunaJul[nugunaI].ireum, seek: jari)
            }
        default:
            break
        }
    }

    /// TV 영상 끄기 — 가장 낮은 화질 단계를 골라 데이터를 아낌(영상 자체는 막지 않음)
    private func hwajilMatchugi() {
        guard let it = player.currentItem else { return }
        it.preferredPeakBitRate = (jong == .tv && yeongsangKkeum) ? 1 : 0
    }

    // MARK: 잠금 화면에 보이는 것

    func pyosiGaengsin() {
        guard jong != .eopseum else { return }
        if RemoteDanchu.shared.kyeojim { return }   // 여정 중에는 길눈 안내가 그 자리를 씀
        let bu: String
        switch jong {
        case .radio: bu = "길눈 — 라디오 듣기"
        case .tv: bu = "길눈 — TV 보기"
        case .gisa: bu = "길눈 — 지금 세상 이야기"
        default: bu = "길눈 — 길 위의 음악"
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: jemok,
            MPMediaItemPropertyArtist: bu,
            MPNowPlayingInfoPropertyPlaybackRate: (meomchum ? 0.0 : 1.0),
            MPNowPlayingInfoPropertyIsLiveStream: (jong == .radio || jong == .tv)
        ]
    }

    // MARK: 나스에 묻기

    /// 2.122.0 (261029-I76) 방송사 주소 창구에 폰이 직접 물어 지금 쓸 주소를 받음 — kbs 는 json 의 라디오 service_url, mbc·sbs 는 글 속 첫 주소
    static func changMutgi(_ chang: String, _ cu: String) async -> String? {
        guard let u = URL(string: cu) else { return nil }
        var r = URLRequest(url: u)
        r.cachePolicy = .reloadIgnoringLocalCacheData
        r.timeoutInterval = 15
        guard let dr = try? await URLSession.shared.data(for: r),
              (dr.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        if chang == "kbs" {
            guard let j = (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any],
                  let its = j["channel_item"] as? [[String: Any]] else { return nil }
            let ra = its.first { ($0["media_type"] as? String) == "radio" }
            return (ra?["service_url"] as? String) ?? (its.first?["service_url"] as? String)
        }
        let t = String(data: dr.0, encoding: .utf8) ?? ""
        guard let rg = t.range(of: "https?://[^\\s\"]+", options: .regularExpression) else { return nil }
        return String(t[rg])
    }

    /// 주소 — 값은 모두 글자·숫자 밖을 퍼센트로(파일 이름의 +·& 도 안전하게)
    static func juso(_ pail: String, _ q: [(String, String)]) -> URL? {
        var hm = CharacterSet.alphanumerics
        hm.insert(charactersIn: "-._~")
        let s = q.map { "\($0.0)=\($0.1.addingPercentEncoding(withAllowedCharacters: hm) ?? "")" }.joined(separator: "&")
        return URL(string: BangsongEngine.ppuri + pail + (s.isEmpty ? "" : "?" + s))
    }

    private static func mutgi(_ pail: String, _ q: [(String, String)]) async -> [String: Any]? {
        guard let u = juso(pail, q + [("_", String(Int(Date().timeIntervalSince1970 * 1000)))]) else { return nil }
        var r = URLRequest(url: u)
        r.cachePolicy = .reloadIgnoringLocalCacheData
        r.timeoutInterval = 20
        guard let dr = try? await URLSession.shared.data(for: r),
              (dr.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let d = dr.0
        return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
    }

    private func eumakMutgi(_ a: String, _ q: [(String, String)] = []) async -> [String: Any]? {
        var qq: [(String, String)] = [("a", a)]
        if !tk.isEmpty { qq.append(("tk", tk)) }
        return await BangsongEngine.mutgi("/jeom/eumak.php", qq + q)
    }

    private static func gokDeul(_ o: [String: Any]?) -> [EumakGok] {
        ((o?["rows"] as? [[String: Any]]) ?? []).compactMap { r in
            guard let f = r["f"] as? String, !f.isEmpty else { return nil }
            return EumakGok(f: f, ireum: (r["ireum"] as? String) ?? f, s: (r["s"] as? String) ?? "")
        }
    }

    // MARK: 길 위의 음악 — 나스 음악(열쇠)

    /// 화면이 열릴 때 — 열쇠가 있으면 갈래를 받아 둠(2.19.0 이사장님 지시 2: 음악 전체는 열쇠, 고장 노래만 모든 분께)
    func eumakJunbi() async {
        let s = await eumakMutgi("sangtae")
        let cheoum = !((s?["jeonghaessna"] as? Bool) ?? true)
        await MainActor.run { self.cheoumIra = cheoum }
        guard !tk.isEmpty else { await MainActor.run { self.eumakDeureom = false }; return }
        let g = await eumakMutgi("galrae")
        let ok = (g?["ok"] as? Bool) == true
        await MainActor.run {
            self.eumakDeureom = ok
            if ok { self.galraeDeul = (g?["rows"] as? [String]) ?? [] }
        }
    }

    /// 열쇠 넣기 — 2.89.0부터 정해진 열쇠로 들어가기만(처음 정하기는 협회에서)
    func yeolsoeNeoki(_ pw: String) async -> String? {
        let s = await BangsongEngine.mutgi("/jeom/eumak.php", [("a", "sangtae")])
        guard s != nil else { return "자료 창고에 닿지 못했습니다. 통신을 확인해 주십시오." }
        // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 폰에서 공용 열쇠를 새로 정하지 않음(pwset 길을 없앰)
        guard ((s?["jeonghaessna"] as? Bool) ?? false) else { return "나스 음악 열쇠는 협회에서 받으십시오." }
        let k = await BangsongEngine.mutgi("/jeom/eumak.php", [("a", "deulgi"), ("pw", pw)])
        guard (k?["ok"] as? Bool) == true, let t = k?["tk"] as? String, !t.isEmpty else {
            return (k?["error"] as? String) ?? "들어가지 못했습니다. 열쇠를 다시 넣어 주십시오."
        }
        Yeolsoe.sseugi("eumakTk", t)
        await eumakJunbi()
        return nil
    }

    func temaDeul(_ g: String) async -> [String] {
        let j = await eumakMutgi("tema", [("g", g)])
        return (j?["rows"] as? [String]) ?? []
    }

    /// 갈래·테마로 이어서 틀기
    func galraeTeulgi(_ g: String, _ t: String) async {
        await MainActor.run { SoriEngine.shared.mal("노래를 고르고 있습니다.", .jeongbo) }
        var q: [(String, String)] = [("g", g)]
        if !t.isEmpty { q.append(("t", t)) }
        let j = await eumakMutgi("gok", q)
        await MainActor.run { self.mokBadeum(j, apMal: "") }
    }

    // MARK: 2.13.0 기분과 날씨에 맞춰 틀기(웹 길눈 음성비서와 같은 다섯 기분 + 날씨, 이사장님 지시)

    enum Gibun: String, CaseIterable, Identifiable {
        case jeonhwan, heung, chabun, jam, sseulsseul, seollem, nalssi
        var id: String { rawValue }
        /// 화면 단추 이름
        var danchu: String {
            switch self {
            case .jeonhwan: return "기분 전환 — 가라앉을 때 신나는 곡"
            case .heung: return "흥겹게 — 기분 좋을 때"
            case .chabun: return "차분하게 — 쉬고 싶을 때"
            case .jam: return "잠들기 전에 — 밤에 어울리는 곡"
            case .sseulsseul: return "마음을 달래 — 쓸쓸할 때"
            case .seollem: return "분위기 있게 — 설렐 때"
            case .nalssi: return "지금 날씨에 맞게"
            }
        }
        var apMal: String {
            switch self {
            case .jeonhwan: return "기분이 가라앉으셨군요. 기분을 바꿔 줄 신나는 곡으로 골라 드리겠습니다."
            case .heung: return "기분이 좋으시군요. 흥을 돋울 곡으로 골라 드리겠습니다."
            case .chabun: return "차분하게 쉬고 싶으시군요. 잔잔한 곡으로 골라 드리겠습니다."
            case .jam: return "편히 주무시도록 밤에 어울리는 곡으로 골라 드리겠습니다."
            case .sseulsseul: return "마음이 쓸쓸하시군요. 마음을 달래 줄 곡으로 골라 드리겠습니다."
            case .seollem: return "설레는 기분이시군요. 분위기 있는 곡으로 골라 드리겠습니다."
            case .nalssi: return ""
            }
        }
        /// 열쇠가 없을 때 누구나 음악의 어느 쪽
        var nugunaBun: String { (self == .jeonhwan || self == .heung) ? "bal" : "jan" }
    }

    /// 기분에 맞춰 틀기 — 돌려주는 말(빈 글이면 이미 말함)
    func gibunTeulgi(_ g: Gibun) async -> String {
        var juje = ""
        var ap = g.apMal
        if g == .nalssi {
            let (j, haneul) = await Nalssi.shared.eumakJuje()
            juje = j
            ap = "지금 날씨는 \(haneul)입니다. \(j)에 어울리는 곡으로 골라 드리겠습니다."
        }
        Girok.shared.namgi("gibun_eumak", ["g": g.rawValue])
        if tk.isEmpty {
            await nugunaTeulgi(g.nugunaBun, ap + " 나스 음악 열쇠가 없어 누구나 음악의 \(g.nugunaBun == "bal" ? "밝은" : "잔잔한") 곡을 틉니다.")
            return ""
        }
        if !eumakDeureom { await eumakJunbi() }
        switch g {
        case .jeonhwan, .heung: juje = "신나는 댄스"
        case .chabun: juje = "잔잔한 음악"
        case .jam: juje = "밤"
        case .sseulsseul:
            await galraeTeulgi("가곡·성악·합창", "")
            return ap
        case .seollem:
            await galraeTeulgi("샹송", "")
            return ap
        case .nalssi: break
        }
        let m = await malChatgi(juje)
        return ap + " " + m
    }

    /// 말 속의 기분(띄어쓰기를 뗀 말) — 없으면 nil
    static func gibunChatgi(_ z: String) -> Gibun? {
        let pyo: [(Gibun, [String])] = [
            (.nalssi, ["날씨에맞", "날씨에어울", "날씨따라", "날씨맞춰", "날씨에따라"]),
            (.jam, ["잠이안", "잠들", "잠잘", "자기전", "잘때"]),
            (.jeonhwan, ["꿀꿀", "우울", "처지", "처져", "기운없", "힘들", "지쳐", "지친", "짜증", "답답", "기분전환", "기분바꿔"]),
            (.heung, ["신나", "신난", "즐거", "흥겨", "흥나", "기분좋"]),
            (.chabun, ["차분", "잔잔", "편안", "쉬고싶", "조용한", "쉬고파"]),
            (.sseulsseul, ["슬퍼", "슬프", "외로", "쓸쓸", "그리워", "그립", "울적"]),
            (.seollem, ["설레", "낭만", "분위기있", "분위기좋"])
        ]
        for (g, l) in pyo where l.contains(where: { z.contains($0) }) { return g }
        return nil
    }

    /// 고장 이름으로 찾기
    func gojangChatgi(_ q: String) async {
        await MainActor.run { SoriEngine.shared.mal("\(q) 노래를 찾고 있습니다.", .jeongbo) }
        let j = await eumakMutgi("gojang", [("q", q)])
        await MainActor.run {
            if BangsongEngine.gokDeul(j).isEmpty {
                SoriEngine.shared.mal("\(q)\(MalHagi.i(q)) 든 노래를 찾지 못했습니다.")
            } else {
                self.mokBadeum(j, apMal: "\(q) 노래 \(BangsongEngine.gokDeul(j).count)곡을 찾았습니다. ")
            }
        }
    }

    /// 말로 찾기 — 가수·곡 이름·주제(웹 길눈과 같은 서버 찾기)
    func malChatgi(_ q: String) async -> String {
        let j = await eumakMutgi("chatgi", [("q", q)])
        if (j?["gallim"] as? Bool) == true { return (j?["mal"] as? String) ?? "어느 쪽으로 틀까요? 다시 말씀해 주십시오." }
        let ls = BangsongEngine.gokDeul(j)
        // 2.46.0 꼭 맞는 곡이 없으면 나스가 권한 비슷한 제목·가수를 여쭘(이사장님 승인)
        if ls.isEmpty, let bs = j?["biseut"] as? [String: Any], let bq = bs["q"] as? String, !bq.isEmpty {
            await MainActor.run { self.biseutQ = bq }
            return (bs["mal"] as? String) ?? "비슷한 곡이 있습니다. 틀까요?"
        }
        guard !ls.isEmpty else { return "찾는 곡이 없습니다. 가수나 곡 이름을 다시 말씀해 주십시오." }
        let n = (j?["su"] as? Int) ?? ls.count
        let ir = (j?["ireum"] as? String) ?? q
        let kind = (j?["kind"] as? String) ?? ""
        var m: String
        switch kind {
        case "주제": m = ir + (ir.hasSuffix("음악") ? "" : " 음악") + " \(n)곡을 찾았습니다. 섞어서 틉니다."
        case "가수": m = "\(ir) 노래 \(n)곡을 찾았습니다. 섞어서 틉니다."
        case "작곡가": m = "\(ir) 작품 \(n)곡을 찾았습니다. 섞어서 틉니다."
        case "제목": m = "\(ir), \(n)곡을 찾았습니다. 같은 제목의 곡부터 틉니다."
        default: m = "\(ir), \(n)곡을 찾았습니다. 섞어서 틉니다."
        }
        m += " 첫 곡은 \(ls[0].ireum)입니다."
        await MainActor.run {
            self.gokMok = ls
            self.gokTeulgi(0, malHagi: false)
        }
        return m
    }

    private func mokBadeum(_ j: [String: Any]?, apMal: String) {
        if (j?["ok"] as? Bool) != true {
            let e = (j?["error"] as? String) ?? "불러오지 못했습니다. 통신을 확인해 주십시오."
            if (j?["error"] as? String)?.contains("열쇠") == true {
                if (Yeolsoe.ilgi("eumakTk") ?? "").isEmpty, !Pyochang.shared.eumakPyo.isEmpty { Pyochang.shared.salpigi(true); return }   // 허락이 끝났으면 그 까닭을 거기서 말함
                Yeolsoe.sseugi("eumakTk", ""); eumakDeureom = false
            }
            SoriEngine.shared.mal(e)
            return
        }
        let ls = BangsongEngine.gokDeul(j)
        guard !ls.isEmpty else { SoriEngine.shared.mal("그 자리에 노래가 없습니다."); return }
        gokMok = ls
        gokTeulgi(0, malHagi: false)
        SoriEngine.shared.mal(apMal + "첫 곡은 \(ls[0].ireum)입니다.", .jeongbo)
    }

    private func gokJuso(_ g: EumakGok) -> URL? {
        if let p = BangsongEngine.batadun(g.f) { return p }
        return BangsongEngine.juso("/jeom/eumak.php", [("a", "teul"), ("tk", tk), ("f", g.f), ("q", "g"), ("s", g.s)])
    }

    func gokTeulgi(_ i: Int, malHagi: Bool = true) {
        guard GineungPan.shared.doena("eumak") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 틀지 않음
        guard i >= 0, i < gokMok.count else {
            SoriEngine.shared.mal("마지막 곡입니다. 목록의 끝입니다.", .jeongbo)
            return
        }
        guard let u = gokJuso(gokMok[i]) else { return }
        gokI = i
        teulgi(u, .eumak, gokMok[i].ireum)
        if malHagi { SoriEngine.shared.mal(gokMok[i].ireum, .jeongbo) }
        // 다음 곡을 나스가 줄여 두게 하고, 폰에도 받아 둠(굴속에서도 이어지게)
        let nx = i + 1
        if nx < gokMok.count {
            let g = gokMok[nx]
            let tk0 = tk
            Task.detached {
                if let ju = BangsongEngine.juso("/jeom/eumak.php", [("a", "junbi"), ("tk", tk0), ("f", g.f), ("s", g.s)]) {
                    _ = try? await URLSession.shared.data(from: ju)
                }
                await BangsongEngine.badaduki(g.f, tk0, g.s)
            }
        }
    }

    // 폰에 받아 둔 곡 — 세 곡까지만
    private static var batadunGot: URL {
        let u = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("gilnun_eumak", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    private static func batadunIreum(_ f: String) -> String {
        String(f.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? Character($0) : "_" }.suffix(80)) + ".mp3"
    }

    static func batadun(_ f: String) -> URL? {
        let u = batadunGot.appendingPathComponent(batadunIreum(f))
        return FileManager.default.fileExists(atPath: u.path) ? u : nil
    }

    static func badaduki(_ f: String, _ tk: String, _ s: String = "") async {
        guard batadun(f) == nil, !tk.isEmpty || !s.isEmpty,
              let u = juso("/jeom/eumak.php", [("a", "teul"), ("tk", tk), ("f", f), ("q", "g"), ("s", s)]),
              let dr = try? await URLSession.shared.download(from: u),
              (dr.1 as? HTTPURLResponse)?.statusCode == 200 else { return }
        let tmp = dr.0
        let fm = FileManager.default
        let mok = batadunGot.appendingPathComponent(batadunIreum(f))
        try? fm.moveItem(at: tmp, to: mok)
        // 오래된 것부터 지워 세 곡만 남김
        if let ls = try? fm.contentsOfDirectory(at: batadunGot, includingPropertiesForKeys: [.contentModificationDateKey]) {
            let jeongryeol = ls.sorted {
                let a = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let b = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return a > b
            }
            for x in jeongryeol.dropFirst(3) { try? fm.removeItem(at: x) }
        }
    }

    // MARK: 지나는 고장 노래 저절로(1분마다)

    /// 2.19.0 고장 노래는 열쇠 없이 모든 분께(이사장님 지시 2 — 모든 시각장애인에게 드리는 선물)
    func jadoKyeogi() {
        jadoKyeojim = true
        jadoKey = ""
        SoriEngine.shared.mal("지나는 고장 노래를 저절로 틀어 드립니다.")
        jadoBoda()
        jadoSigye?.invalidate()
        jadoSigye = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.jadoBoda() }
    }

    /// 2.12.7 차에 타면 지나는 고장 노래를 저절로(설정에서 끔) — 라디오·TV·기사를 듣고 계시면 건드리지 않음(이사장님 승인 1)
    private var jadoChaRo = false
    func chaTamGojangNorae() {
        guard Seoljeong.shared.gojangNorae, !jadoKyeojim else { return }
        guard jong == .eopseum || jong == .eumak else { return }
        Task {
            await MainActor.run {
                guard !self.jadoKyeojim, self.jong == .eopseum || self.jong == .eumak else { return }
                self.jadoChaRo = true
                self.jadoKyeogi()
                Girok.shared.namgi("gojang_norae_cha", [:])
            }
        }
    }
    /// 차에서 내리시거나 여정을 마치시면 고장 따라 바꾸기만 멈춤(듣던 노래는 그대로)
    func chaNaerimGojangNorae() {
        guard jadoKyeojim, jadoChaRo else { return }
        jadoChaRo = false
        jadoKkeugi(malHagi: false)
    }

    func jadoKkeugi(malHagi: Bool = true) {
        guard jadoKyeojim else { return }
        jadoChaRo = false
        jadoKyeojim = false
        jadoSigye?.invalidate()
        jadoSigye = nil
        jadoJul = ""
        if malHagi { SoriEngine.shared.mal("저절로 틀기를 그만둡니다. 듣던 노래는 그대로 이어집니다.") }
    }

    private func jadoBoda() {
        guard jadoKyeojim, let w = WichiEngine.shared.jigeum else { return }
        Task {
            guard let j = await BangsongEngine.mutgi("/jeom/gojang.php", [("lat", String(format: "%.6f", w.lat)), ("lon", String(format: "%.6f", w.lon))]),
                  (j["ok"] as? Bool) == true, let key = j["key"] as? String else { return }
            let gonna = await MainActor.run { () -> Bool in
                if key == self.jadoKey { return false }
                self.jadoKey = key
                return true
            }
            guard gonna else { return }
            let si0 = (j["si"] as? String) ?? ""
            let gu0 = (j["gu"] as? String) ?? ""
            let gj = (j["gojang"] as? String) ?? ""
            // 시·군 이름을 먼저, 구 이름은 쓰지 않음(웹 길눈 260911 고침과 같게)
            var nm = ""
            if let r = gu0.range(of: "^[^\\s]+?(시|군)(\\s|$)", options: .regularExpression) {
                nm = String(gu0[r]).trimmingCharacters(in: .whitespaces)
                if nm.hasSuffix("시") || nm.hasSuffix("군") { nm = String(nm.dropLast()) }
            } else {
                nm = si0.replacingOccurrences(of: "(특별시|광역시|특별자치시|특별자치도|통합특별시|도)$", with: "", options: .regularExpression)
            }
            guard !nm.isEmpty else { return }
            await MainActor.run { self.jadoJul = "지금 \(gj) — \(nm) 노래를 찾습니다." }
            var k = await self.eumakMutgi("gojang", [("q", nm)])
            var ireum = nm
            if BangsongEngine.gokDeul(k).isEmpty {
                let si = si0.replacingOccurrences(of: "(특별시|광역시|특별자치시|특별자치도|도)$", with: "", options: .regularExpression)
                if !si.isEmpty && si != nm {
                    k = await self.eumakMutgi("gojang", [("q", si)])
                    ireum = si
                }
            }
            let ls = BangsongEngine.gokDeul(k)
            await MainActor.run {
                guard self.jadoKyeojim else { return }
                if ls.isEmpty {
                    self.jadoJul = "지금 \(gj) — 이 고장 노래를 찾지 못해 앞서 듣던 것을 이어 갑니다."
                    return
                }
                self.gokMok = ls
                self.gokTeulgi(0, malHagi: false)
                self.jadoJul = "지금 \(gj) — \(ireum) 노래 \(ls.count)곡"
                SoriEngine.shared.mal("\(ireum) 노래 \(ls.count)곡으로 바꿉니다.", .jeongbo)
            }
        }
    }

    // MARK: 누구나 음악(열쇠 없이, 공유마당 자유이용 곡)

    func nugunaTeulgi(_ bun: String, _ mal: String) async {
        if nuguna.isEmpty {
            if let u = URL(string: BangsongEngine.ppuri + "/jeom/nuguna/mok.json?_=\(Int(Date().timeIntervalSince1970))"),
               let dr = try? await URLSession.shared.data(from: u),
               let a = (try? JSONSerialization.jsonObject(with: dr.0)) as? [[String: Any]] {
                let ls = a.compactMap { r -> NugunaGok? in
                    guard let mp3 = r["mp3"] as? String, !mp3.isEmpty else { return nil }
                    let sn = (r["sn"] as? Int).map { String($0) } ?? ((r["sn"] as? String) ?? mp3)
                    return NugunaGok(sn: sn, ireum: (r["ireum"] as? String) ?? "", jakgok: (r["jakgok"] as? String) ?? "",
                                     jeojakja: (r["jeojakja"] as? String) ?? "", jogeon: (r["jogeon"] as? String) ?? "",
                                     bun: (r["bun"] as? String) ?? "", mp3: mp3)
                }
                await MainActor.run { self.nuguna = ls }
            }
        }
        await MainActor.run {
            let jul = self.nuguna.filter { bun.isEmpty || $0.bun == bun }.shuffled()
            guard !jul.isEmpty else { SoriEngine.shared.mal("누구나 음악 목록을 받지 못했습니다. 잠시 뒤 다시 해 주십시오."); return }
            self.nugunaJul = jul
            self.nugunaI = -1
            self.nugunaDaeum(malHagi: false)
            SoriEngine.shared.mal(mal + " 첫 곡은 \(jul[0].ireum)입니다.", .jeongbo)
        }
    }

    private func nugunaDaeum(malHagi: Bool = true) {
        guard !nugunaJul.isEmpty else { return }
        nugunaI = (nugunaI + 1) % nugunaJul.count
        let g = nugunaJul[nugunaI]
        guard let u = URL(string: BangsongEngine.ppuri + "/jeom/nuguna/" + g.mp3) else { return }
        teulgi(u, .nuguna, g.ireum)
        nugunaPyosi = g.pyosi
        if malHagi { SoriEngine.shared.mal(g.ireum, .jeongbo) }
    }

    // MARK: 라디오·TV

    func chaeneolBatgi() async {
        // 2.127.0 (261216, 이사장님 지시) 라디오·TV 모두 길눈 전용 목록(서버 jeom/radio.php)에서 받음 —
        //   라디오 28·TV 39, 폰이 방송사 공식 주소를 직접 받아 틂(나스 중계 없음). 옛 길(bfblive/sori.php)은 radio.php를 못 받을 때만.
        var ls: [Chaeneol] = []
        if let rj = await BangsongEngine.mutgi("/jeom/radio.php", [("a", "list")]) {
            ls += ((rj["list"] as? [[String: Any]]) ?? []).compactMap { r -> Chaeneol? in
                guard let id = r["id"] as? String, let nm = r["name"] as? String else { return nil }
                return Chaeneol(id: id, name: nm, freq: (r["freq"] as? String) ?? "", kind: "radio", grp: (r["grp"] as? String) ?? "")
            }
        }
        if let tj = await BangsongEngine.mutgi("/jeom/radio.php", [("a", "list"), ("kind", "tv")]) {
            ls += ((tj["list"] as? [[String: Any]]) ?? []).compactMap { r -> Chaeneol? in
                guard let id = r["id"] as? String, let nm = r["name"] as? String else { return nil }
                return Chaeneol(id: id, name: nm, freq: (r["freq"] as? String) ?? "", kind: "tv", grp: (r["grp"] as? String) ?? "")
            }
        }
        // 길눈 전용 목록을 하나도 못 받으면 예전 길(bfblive)로
        if ls.isEmpty, let j = await BangsongEngine.mutgi("/bfblive/sori.php", [("a", "list")]) {
            ls = ((j["list"] as? [[String: Any]]) ?? []).compactMap { r -> Chaeneol? in
                guard let id = r["id"] as? String, let nm = r["name"] as? String else { return nil }
                return Chaeneol(id: id, name: nm, freq: (r["freq"] as? String) ?? "", kind: (r["kind"] as? String) ?? "radio", grp: (r["grp"] as? String) ?? "")
            }
        }
        await MainActor.run { if !ls.isEmpty { self.chaeneolDeul = ls } }
    }

    func kindChaeneol(_ kind: String) -> [Chaeneol] { chaeneolDeul.filter { $0.kind == kind } }

    /// 2.120.0 (261028-I74, 방클 쪽지 2026-10-28·이사장님 지시 「방송에 관한거 적용해 길눈을 수정」, 안드로이드 2.85.0과 같음) 분류 이름들 — 나스 목록에 나온 차례대로(TV 지상파·지역 SBS와 MBC·교육·공공과 문화·홈쇼핑·종교, 라디오 KBS·MBC·EBS와 기타)
    func bunryuDeul(_ kind: String) -> [String] {
        var l: [String] = []
        for c in kindChaeneol(kind) where !c.grp.isEmpty && !l.contains(c.grp) { l.append(c.grp) }
        return l
    }

    func bunryuChaeneol(_ kind: String, _ grp: String) -> [Chaeneol] { kindChaeneol(kind).filter { $0.grp == grp } }

    /// 지난번에 튼 채널의 분류(없으면 빈 글)
    func majimakBunryu(_ kind: String) -> String {
        let id = UserDefaults.standard.string(forKey: kind == "radio" ? "gn.majimakRadio" : "gn.majimakTv") ?? ""
        return kindChaeneol(kind).first { $0.id == id }?.grp ?? ""
    }

    func chaeneolTeulgi(_ c: Chaeneol, malHagi: Bool = true) {
        MeomchumJikim.jaguk("방송 채널 틀기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        guard GineungPan.shared.doena("radio") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 틀지 않음
        jigeumChaeneol = c
        if malHagi {
            sangtaeMal = "\(c.name)에 연결 중입니다."
            SoriEngine.shared.mal("\(c.name)에 연결 중입니다.", .jeongbo)
        }
        if c.kind == "radio" { UserDefaults.standard.set(c.id, forKey: "gn.majimakRadio") } else { UserDefaults.standard.set(c.id, forKey: "gn.majimakTv") }
        Girok.shared.namgi("bangsong", ["id": c.id])
        Task {
            // 2.122.0 (261029-I76, 이사장님 승인 2026-10-29) 라디오·TV 모두 길눈 전용 목록이 알려 주는 길로 — 폰이 방송사 공식 주소를 직접 받음(나스 중계 없음). 2.127.0 TV도 포함.
            if (c.kind == "radio" || c.kind == "tv"), let r = await BangsongEngine.mutgi("/jeom/radio.php", [("a", "url"), ("id", c.id)]), (r["ok"] as? Bool) == true {
                var s = (r["url"] as? String) ?? ""
                let chang = (r["chang"] as? String) ?? ""
                if s.isEmpty, let cu = r["changUrl"] as? String { s = await BangsongEngine.changMutgi(chang, cu) ?? "" }
                if !s.isEmpty, let u = URL(string: s) {
                    await MainActor.run {
                        guard self.jigeumChaeneol?.id == c.id else { return }
                        Girok.shared.namgi("bangsong_jikjeop", ["id": c.id, "chang": chang])
                        self.chaeneolNote = ""
                        self.gaengsinJakeop?.cancel()
                        self.gaengsinJakeop = nil
                        self.teulgi(u, c.kind == "tv" ? .tv : .radio, c.name)
                    }
                    return
                }
                Girok.shared.namgi("bangsong_jikjeop_mot", ["id": c.id, "chang": chang])   // 방송사 창구에서 주소를 못 받음 — 아래 예전 길로
            }
            let j = await BangsongEngine.mutgi("/bfblive/sori.php", [("a", "url"), ("id", c.id), ("jikjeop", "1")])   // 2.122.0 방송사 주소를 폰이 직접(나스 중계 없이) — 나스가 아직 모르면 예전처럼
            await MainActor.run {
                guard self.jigeumChaeneol?.id == c.id else { return }
                guard (j?["ok"] as? Bool) == true, let s = j?["url"] as? String, !s.isEmpty else {
                    self.sangtaeMal = (j?["msg"] as? String) ?? "\(c.name)에 연결하지 못했습니다."
                    SoriEngine.shared.mal(self.sangtaeMal)
                    return
                }
                let url: URL? = s.hasPrefix("http") ? URL(string: s) : URL(string: BangsongEngine.ppuri + "/bfblive/" + s)
                guard let u = url else { return }
                let seek = (j?["seek"] as? Double) ?? Double((j?["seek"] as? Int) ?? 0)
                self.chaeneolNote = (j?["note"] as? String) ?? ""
                self.teulgi(u, c.kind == "tv" ? .tv : .radio, c.name, seek: seek)
                // 2.122.0 (261029-I76, 이사장님 승인 2026-10-29 「1」) 방송사 주소의 통행표가 끝나기 전에 새 주소를 받아 이어 틂(나스가 gaengsin 초를 알려 줄 때만)
                self.gaengsinJakeop?.cancel()
                self.gaengsinJakeop = nil
                let gs = (j?["gaengsin"] as? Double) ?? Double((j?["gaengsin"] as? Int) ?? 0)
                if gs >= 30 {
                    let w = DispatchWorkItem { [weak self] in
                        guard let self = self, self.jigeumChaeneol?.id == c.id else { return }
                        if !self.naneunJung { return }   // 멈춰 두셨으면 다시 트실 때 새 주소를 받음(1분 넘게 멈추면 새로 이음)
                        Girok.shared.namgi("bangsong_juso_gaengsin", ["id": c.id, "cho": Int(gs)])
                        self.chaeneolTeulgi(c, malHagi: false)
                    }
                    self.gaengsinJakeop = w
                    DispatchQueue.main.asyncAfter(deadline: .now() + gs, execute: w)
                }
            }
        }
    }

    /// 2.12.7 방송 이름을 한 가지 꼴로 — 영문·한글·띄어쓰기·말 순서가 달라도 같게(MBC·엠비씨·엠비시 → mbc)
    static func bangsongPyojun(_ t: String) -> String {
        var s = MalSajeon.ttuk(t).lowercased()
        let bakkum: [(String, String)] = [
            // 2.120.0 (261028-I74, 방클 쪽지 2026-10-28·이사장님 지시 「방송에 관한거 적용해 길눈을 수정」, 안드로이드 2.85.0과 같음) 새 채널 이름 — 「티비」를 tv 로 바꾸기 전에
            ("케이티비", "ktv"), ("케이티브이", "ktv"), ("에프지티비", "fgtv"), ("에프지티브이", "fgtv"),
            ("케이엔엔", "knn"), ("케이비씨", "kbc"), ("케이비시", "kbc"), ("유비씨", "ubc"), ("유비시", "ubc"),
            ("오유엔", "oun"), ("엔비에스", "nbs"), ("비티엔", "btn"), ("에이비엔", "abn"), ("에스비에스", "sbs"),
            ("씨제이", "cj"), ("시제이", "cj"), ("지에스", "gs"), ("엔에스", "ns"), ("더블유", "w"), ("에스에스지", "신세계"),
            ("엠비씨", "mbc"), ("엠비시", "mbc"), ("앰비씨", "mbc"), ("앰비시", "mbc"), ("엠비", "mbc"), ("문화방송", "mbc"),
            ("케이비에스", "kbs"), ("케이비애스", "kbs"), ("캐이비에스", "kbs"), ("한국방송", "kbs"),
            ("이비에스", "ebs"), ("이비애스", "ebs"), ("교육방송", "ebs"),
            ("오비에스", "obs"), ("티비에스", "tbs"), ("비비에스", "bbs"), ("불교방송", "bbs"), ("아리랑", "arirang"),
            ("에프엠", "fm"), ("애프엠", "fm"), ("포유", "4u"),
            ("티브이", "tv"), ("티비", "tv"), ("텔레비전", "tv"),
            ("일라디오", "1라디오"), ("원라디오", "1라디오"), ("삼라디오", "3라디오"),
            ("일tv", "1tv"), ("이tv", "2tv"), ("원tv", "1tv"), ("투tv", "2tv")
        ]
        for (a, b) in bakkum { s = s.replacingOccurrences(of: a, with: b) }
        return s
    }

    /// 말 속의 방송사
    private static func bangsongsa(_ s: String) -> String? {
        for b in ["kbs", "mbc", "ebs", "obs", "tbs", "bbs", "arirang"] where s.contains(b) { return b }
        return nil
    }

    /// 말로 — "MBC 라디오 틀어 줘", "라디오 엠비씨", "표준FM", "라디오 틀어 줘"(지난번 채널)
    /// 돌려주는 것: (할 말, 되묻는 말인지). 모르는 이름이면 아무것도 틀지 않고 여쭘(2.12.7 이사장님 승인 1)
    func chaeneolMalro(_ z: String, kind: String) async -> (String, Bool) {
        if chaeneolDeul.isEmpty { await chaeneolBatgi() }
        let ls = kindChaeneol(kind)
        guard !ls.isEmpty else { return ("채널 목록을 받지 못했습니다. 통신을 확인해 주십시오.", false) }
        let zz = BangsongEngine.bangsongPyojun(z)
        // 채널 이름 풀기: 방송사와 나머지(표준fm, 1라디오 따위)
        let pul: [(Chaeneol, String?, String)] = ls.map { c in
            let nm = BangsongEngine.bangsongPyojun(c.name)
            let sa = BangsongEngine.bangsongsa(nm)
            var bu = nm
            if let sa = sa { bu = bu.replacingOccurrences(of: sa, with: "") }
            bu = bu.replacingOccurrences(of: "(화면해설)", with: "")
            return (c, sa, bu)
        }
        let sa = BangsongEngine.bangsongsa(zz)
        let hubo = sa == nil ? pul : pul.filter { $0.1 == sa }
        // 1) 이름 통째로 — 2.120.0 가장 길게 맞는 이름(현대홈쇼핑과 현대홈쇼핑 플러스샵을 가림)
        var gorun = hubo.filter { !$0.2.isEmpty && zz.contains(($0.1 ?? "") + $0.2) }.max { $0.2.count < $1.2.count }?.0
        // 2) 방송사를 뺀 나머지(표준fm, fm4u, 1라디오, 해피fm …)
        let heunhan: Set<String> = ["tv", "fm", "라디오", "방송"]
        if gorun == nil { gorun = hubo.filter { $0.2.count >= 2 && !heunhan.contains($0.2) && zz.contains($0.2) }.max { $0.2.count < $1.2.count }?.0 }
        // 2-1) 2.120.0 이름의 한 토막만(KNN, KBC, 방송대, 국민방송, 불교TV, GS샵 …)
        if gorun == nil {
            let ppaem: Set<String> = ["sbs", "계열", "tv", "fm", "라디오", "방송", "플러스", "kbs", "mbc", "ebs"]
            var gin = 0
            for p in hubo {
                for tm in p.0.name.split(whereSeparator: { $0 == " " || $0 == "(" || $0 == ")" }) {
                    let k = BangsongEngine.bangsongPyojun(String(tm))
                    if k.count < 2 || ppaem.contains(k) || !zz.contains(k) { continue }
                    if k.count > gin { gin = k.count; gorun = p.0 }
                }
            }
        }
        // 3) 줄여 부른 말
        if gorun == nil {
            let jjal: [(String, String)] = [("표준", "표준fm"), ("4u", "fm4u"), ("해피", "해피fm"), ("쿨", "쿨fm"), ("클래식", "클래식fm"),
                                            ("사랑의소리", "3라디오"), ("3라디오", "3라디오"), ("1라디오", "1라디오"), ("한민족", "한민족"),
                                            ("듣는방송", "듣는방송"), ("화면해설", "듣는방송"), ("1tv", "1tv"), ("2tv", "2tv"), ("플러스", "플러스")]
            for (m, k) in jjal where zz.contains(m) {
                gorun = hubo.first { $0.2.contains(k) }?.0
                if gorun != nil { break }
            }
        }
        // 3-1) 2.122.0 (261029-I76) 새 라디오 이름 — SBS, CBS, YTN, 교통방송, 국악방송, 극동방송, 불교방송, 국방FM, 경인방송 …
        if gorun == nil && kind == "radio" {
            let sae: [(String, String)] = [("고릴라", "sbsdmb"), ("파워", "sbspfm"), ("러브", "sbslfm"), ("sbs", "sbspfm"),
                                           ("조이", "cbsjoy"), ("음악fm", "cbsmfm"), ("cbs", "cbssfm"), ("ytn", "ytnr"), ("와이티엔", "ytnr"),
                                           ("tbn", "tbngi"), ("교통방송", "tbngi"), ("영어방송", "tbsefm"), ("반디", "ebsbandi"),
                                           ("국악", "gugakr"), ("극동", "febcr"), ("불교", "bbsr"), ("국방", "kookbang"),
                                           ("경인방송", "ifm"), ("ifm", "ifm"), ("아리랑", "arirangr")]
            for (m, id) in sae where zz.contains(m) {
                if let c = ls.first(where: { $0.id == id }) { gorun = c; break }
            }
        }
        // 4) 방송사만 말씀하시면 그 방송사의 으뜸 채널(MBC → MBC 표준FM, KBS → KBS 1라디오)
        if gorun == nil, sa != nil, !hubo.isEmpty {
            let eutteum: [String: String] = kind == "radio"
                ? ["mbc": "mbcsfm", "kbs": "kbs1r", "ebs": "ebsfm"]
                : ["mbc": "mbcdeut", "kbs": "kbs1tv", "ebs": "ebs1tv"]
            gorun = hubo.first { $0.0.id == eutteum[sa!] }?.0 ?? hubo.first?.0
        }
        // 4-1) 2.120.0 분류 이름(홈쇼핑, 종교, 교육, 지역, 지상파, 공공·문화, SBS)이면 그 분류의 채널을 알려 드리고 여쭘
        if gorun == nil {
            let bm: [(String, String)] = [("홈쇼핑", "홈쇼핑"), ("쇼핑", "홈쇼핑"), ("종교", "종교"), ("교육", "교육"), ("지역", "지역 SBS와 MBC"), ("sbs", "지역 SBS와 MBC"),
                                          ("지상파", "지상파"), ("공공", "공공과 문화"), ("문화", "공공과 문화"), ("기타", "EBS와 기타"),
                                          ("종교", "국악과 종교"), ("교통", "뉴스와 교통"), ("기타", "그 밖에")]   // 2.122.0 길눈 전용 라디오 분류
            let bd = bunryuDeul(kind)
            if let g = bm.first(where: { zz.contains($0.0) && bd.contains($0.1) })?.1 {
                let gl = bunryuChaeneol(kind, g)
                let sbsMal = (zz.contains("sbs") && g == "지역 SBS와 MBC") ? "서울 SBS는 아직 없고, " : ""
                return ("\(sbsMal)\(g) 채널은 \(gl.count)개입니다. \(gl.map { $0.name }.joined(separator: ", ")). 이 가운데 말씀해 주십시오.", true)
            }
        }
        // 5) 아무 이름도 없이 "라디오 틀어 줘"면 지난번 채널
        if gorun == nil {
            var namun = zz
            for w in ["라디오", "tv", "fm", "방송", "채널", "틀어", "틀자", "켜", "들려", "듣자", "들을래", "보자", "볼래", "주세요", "줘", "좀", "다시", "지금", "을", "를"] {
                namun = namun.replacingOccurrences(of: w, with: "")
            }
            if namun.isEmpty {
                let id = UserDefaults.standard.string(forKey: kind == "radio" ? "gn.majimakRadio" : "gn.majimakTv") ?? ""
                gorun = ls.first { $0.id == id } ?? ls.first
            }
        }
        if gorun == nil && kind == "radio" && !zz.contains("라디오") && !zz.contains("fm") && !kindChaeneol("tv").isEmpty {
            // 2.120.0 라디오에 없는 이름(TBS, 국악방송, SBS …)이고 라디오라고 하지 않으셨으면 TV에서 한 번 더 찾음
            return await chaeneolMalro(z, kind: "tv")
        }
        guard let c = gorun else {
            Girok.shared.namgi("bangsong_moreum", ["mal": String(z.prefix(40))])
            let bd = bunryuDeul(kind)
            if kind == "tv" && bd.count > 1 {   // 2.120.0 TV는 채널이 많아 분류로 여쭘
                return ("어느 방송을 보실까요? 채널 이름을 말씀하시거나, \(bd.joined(separator: ", ")) 가운데 분류를 말씀하시면 그 분류의 채널을 알려 드립니다.", true)
            }
            let ireum = ls.prefix(10).map { $0.name }.joined(separator: ", ")
            return ("어느 방송을 \(kind == "radio" ? "들으실까요" : "보실까요")? \(ireum) 가운데 말씀해 주십시오.", true)
        }
        await MainActor.run { self.chaeneolTeulgi(c, malHagi: false) }
        return ("\(c.name)을 틉니다.", false)
    }

    private func chaeneolBakkugi(_ d: Int) {
        guard let c = jigeumChaeneol else { return }
        // 2.120.0 앞·다음 채널은 같은 분류 안에서만(홈쇼핑을 보다 다음이면 다음 홈쇼핑)
        let gl = c.grp.isEmpty ? [] : bunryuChaeneol(c.kind, c.grp)
        let ls = gl.isEmpty ? kindChaeneol(c.kind) : gl
        guard let i = ls.firstIndex(of: c), !ls.isEmpty else { return }
        let n = ls[(i + d + ls.count) % ls.count]
        chaeneolTeulgi(n)
    }

    // MARK: 지금 세상 이야기

    static let garae: [(String, String)] = [("sokbo", "속보·특보"), ("all", "두루 소식"), ("jangae", "장애·복지"), ("jeongchi", "정치"),
                                             ("gyeongje", "경제"), ("gukje", "국제"), ("sahoe", "사회"), ("spo", "스포츠·연예")]

    private static func gisaDeul(_ j: [String: Any]?) -> [Gisa] {
        ((j?["rows"] as? [[String: Any]]) ?? []).compactMap { r in
            guard let jm = r["jemok"] as? String, let ju = r["juso"] as? String else { return nil }
            return Gisa(saem: (r["saem"] as? String) ?? "", jemok: jm, yoyak: (r["yoyak"] as? String) ?? "", juso: ju,
                        ttaeMal: (r["ttaeMal"] as? String) ?? "", sokbo: (r["sokbo"] as? Bool) ?? false)
        }
    }

    /// 갈래의 기사 — nil 은 받지 못함
    func gisaBatgi(_ g: String, sae: Bool = false) async -> [Gisa]? {
        var q: [(String, String)] = [("garae", g)]
        if sae { q.append(("sae", "1")) }
        guard let j = await BangsongEngine.mutgi("/jeom/sesang.php", q), (j["ok"] as? Bool) == true else { return nil }
        let ls = BangsongEngine.gisaDeul(j)
        await MainActor.run { self.gisaMok = ls }
        return ls
    }

    func gisaChatgi(_ q: String) async -> [Gisa]? {
        guard let j = await BangsongEngine.mutgi("/jeom/sesang.php", [("a", "chatgi"), ("q", q)]), (j["ok"] as? Bool) == true else { return nil }
        let ls = BangsongEngine.gisaDeul(j)
        await MainActor.run { self.gisaMok = ls }
        return ls
    }

    /// 기사 열기 — 원문 전체를 받아 읽음(말소리를 꺼 두셨으면 화면에만)
    func gisaYeolgi(_ i: Int) {
        guard i >= 0, i < gisaMok.count else { SoriEngine.shared.mal("더 들려 드릴 기사가 없습니다."); return }
        let r = gisaMok[i]
        player.pause()
        player.replaceCurrentItem(with: nil)
        kkeutGwanchalChiugi()
        jadoKkeugi(malHagi: false)
        if gisaSynth.isSpeaking { gisaSynth.stopSpeaking(at: .immediate) }
        teulgiBeon += 1   // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17)
        gisaI = i
        jong = .gisa
        jemok = r.jemok
        meomchum = false
        gisaBon = []
        gisaMeori = r.saem + (r.ttaeMal.isEmpty ? "" : " · " + r.ttaeMal) + " · 원문을 여는 중입니다"
        pyosiGaengsin()
        RemoteDanchu.shared.matchugi()
        Task {
            let j = await BangsongEngine.mutgi("/jeom/sesang.php", [("a", "bonmun"), ("u", r.juso)])
            await MainActor.run {
                guard self.gisaI == i, self.jong == .gisa else { return }
                var mundan: [String]
                var meori: String
                if (j?["ok"] as? Bool) == true {
                    mundan = (j?["mundan"] as? [String]) ?? []
                    let tm = (j?["ttaeMal"] as? String) ?? r.ttaeMal
                    let gija = (j?["gija"] as? String) ?? ""
                    meori = ((j?["saem"] as? String) ?? r.saem) + (tm.isEmpty ? "" : " · " + tm) + (gija.isEmpty ? "" : " · " + gija) + " · 원문 전체"
                } else {
                    let msg = (j?["msg"] as? String) ?? "원문을 열지 못했습니다."
                    mundan = (!r.yoyak.isEmpty && !msg.contains("속보는")) ? [r.yoyak] : []
                    meori = r.saem + (r.ttaeMal.isEmpty ? "" : " · " + r.ttaeMal) + " · " + msg + (mundan.isEmpty ? "" : " 요약을 읽어 드립니다.")
                }
                self.gisaMeori = meori
                self.gisaBon = mundan
                self.gisaIlkgi()
            }
        }
    }

    /// 제목부터 끝까지 읽기
    private func gisaIlkgi() {
        guard jong == .gisa, gisaI >= 0, gisaI < gisaMok.count else { return }
        if gisaSynth.isSpeaking { gisaSynth.stopSpeaking(at: .immediate) }
        guard Seoljeong.shared.malKyeojim else { gisaIlkneun = false; return }   // 보이스오버로 들으시는 분은 화면 글로
        sesyeonJapgi()
        let ilk = [gisaMok[gisaI].jemok + ".", gisaMeori.replacingOccurrences(of: " · ", with: ", ") + "."] + gisaBon
            + ["기사 끝입니다. 다음 기사를 들으시려면 다음 기사를 누르십시오."]
        let v = BangsongEngine.gisaMoksori()
        let rate = Seoljeong.bbareugiGap[max(0, min(4, Seoljeong.shared.gisaBbareugiDan))]
        var majimak: AVSpeechUtterance?
        for s in ilk where !s.trimmingCharacters(in: .whitespaces).isEmpty {
            let u = AVSpeechUtterance(string: s)
            u.voice = v
            u.rate = rate
            u.postUtteranceDelay = 0.25
            gisaSynth.speak(u)
            majimak = u
        }
        gisaMajimak = majimak
        gisaIlkneun = true
        if meomchum || !naebuMeomchum.isEmpty || malJung { gisaSynth.pauseSpeaking(at: .immediate) }
    }

    func gisaCheoeumButeo() {
        guard jong == .gisa else { return }
        meomchum = false
        gisaIlkgi()
    }

    static func gisaMoksori() -> AVSpeechSynthesisVoice? {
        let id = Seoljeong.shared.gisaMoksoriId
        if !id.isEmpty, let v = AVSpeechSynthesisVoice(identifier: id) { return v }
        return SoriEngine.shared.moksori()
    }

    /// 목소리 들어 보기
    func moksoriDeureoboki() {
        if jong == .gisa && gisaSynth.isSpeaking { return }
        let u = AVSpeechUtterance(string: "이 목소리로 기사를 읽어 드립니다.")
        u.voice = BangsongEngine.gisaMoksori()
        u.rate = Seoljeong.bbareugiGap[max(0, min(4, Seoljeong.shared.gisaBbareugiDan))]
        sesyeonJapgi()
        gisaSynth.speak(u)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            guard utterance === self.gisaMajimak else { return }
            self.gisaMajimak = nil
            self.gisaIlkneun = false
        }
    }
}
