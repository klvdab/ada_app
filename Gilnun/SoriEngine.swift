// 소리 엔진 — 길눈이 하는 모든 말과 알림 소리는 여기 한 곳을 거칩니다.
// ① 말을 한 줄로 세워 차례대로 내보냄(겹치지 않음) ② 경고는 줄 맨 앞으로, 말소리를 꺼도 늘 말함
// ③ 말하는 동안만 다른 소리(음악·라디오)를 잠시 낮추고, 끝나면 되돌림 — 길눈 자체 방송은 소리를 줄이고 경고만 멈춤(2.8.0) ④ 폰이 잠겨도 말함(UIBackgroundModes audio)
// ⑤ 전화가 오면 멈췄다가 끝나면 이어 말함 ⑥ 같은 말을 3초 안에 되풀이하지 않음
import AVFoundation
import CryptoKit
import UIKit

enum MalGeup: Int {
    case jeongbo = 0   // 알려 드리는 말 — 줄이 길면 먼저 버림
    case annae = 1     // 안내
    case gyeonggo = 2  // 경고 — 줄 맨 앞, 끌 수 없음
}

enum SoriJong: Equatable {
    case hwaksin   // 제대로 가고 있음
    case gyeonggo  // 조심
    case bujeo(Int) // 2.513.0 경고 부저 — 0 낙상·턱, 1 건널목, 2 막다른 길, 3 고칠 곳, 4 그 밖(벗어남·안내 끊김)
    case dochak    // 도착
    case deutgi    // 말로 하기 — 이제 말씀하십시오
    case ttaeng    // 말로 하기 — 대답을 마치고 실행에 들어감
    case dingdong  // 2.26.0 하이 길눈 — 부름을 알아들음, 이제 말씀하십시오(또렷한 두 음)
    // 2.10.0 점지도 따라 걷기(웹 hwaksin.js 와 같은 소리)
    case jeomOk    // 점지도 위를 제대로 디딤 — 맑고 높은 띵
    case bikyeo    // 반 걸음 비켜남 — 가운데 소리
    case beoseo    // 한 걸음 벗어남 — 낮은 두 소리
    case doraom    // 점지도 위로 돌아옴 — 오르는 두 소리
    case ttingTting    // 2.515.0 (이사장님 12-22 14시 20분) 점지도에서 9시 쪽으로 비켜남 — 높고 짧은 두 소리
    case ttaengTtaeng  // 2.515.0 점지도에서 3시 쪽으로 비켜남 — 낮은 두 소리
    // 2.504.0 (261213-I110, 이사장님 12-13 15시 4분 「1」) 비행기 빈자리 찾기 진행 음향 — 항공사 하나 끝날 때마다 한 단계 높게, 늦으면 같은 음을 1초마다
    case josaDan(Int)  // 0~7 단계(도·레·미·파·솔·라·시·높은 도)
    case josaKkeut     // 다 찾음 — 오르는 세 음
    // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 오르는 두 음을 두 번(지하철·버스·기차)
    case naerimAllam
    // 2.516.11 (이사장님 12-28 0시 15분·16분 「1음자리로해」) 통역 — 한 마디를 알아듣고 보낼 때 한 번, 다른 소리와 다른 한 음
    case tongyeok
}

final class SoriEngine: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    static let shared = SoriEngine()

    private struct Mal {
        let t: String
        let geup: MalGeup
        /// 2.516.18 여덟째 과제 — 어느 갈래의 말인가(말을 시킨 파일 이름), 들어온 때, 만지신 뒤 남긴 말인가, 그때의 안내 표시
        var gal = ""
        var ttae = Date()
        var manjim = false
        var pyo = ""
        var gyeonggo: Bool { geup == .gyeonggo }
        var cho: Double { Date().timeIntervalSince(ttae) }
    }
    /// 2.516.18 지금 안내의 표시 — 가실 곳·단계·탈것·점지도·받은 길이 하나라도 바뀌면 달라짐(남겨 둔 말을 버릴지 봄)
    private static var annaePyo: String {
        let y = YeojeongEngine.shared.jigeum
        return "\(y?.sijak.timeIntervalSince1970 ?? 0)|\(y?.mokjeok.ireum ?? "")|\(String(describing: y?.danggye))|\(String(describing: y?.talgeot))|\(JeomEngine.shared.gil?.id ?? "")|\(JeomEngine.shared.georeoJung)|\(MalgilEngine.shared.geotneun)|\(DoeEngine.shared.sangtae == .annae)|\(AnnaeEngine.shared.gilPyo)"
    }
    private var jigeumGal = ""
    private static func galIreum(_ eodi: String) -> String { (eodi as NSString).lastPathComponent.replacingOccurrences(of: ".swift", with: "") }

    private let synth = AVSpeechSynthesizer()
    private var jul: [Mal] = []
    /// 빌드 12 길이동모드의 눈 말 — 이 글은 20퍼센트 빠르게(메인)
    private var bbareunMal: [String: Date] = [:]
    func bbareugeHagi(_ t: String) {
        let t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        DispatchQueue.main.async {
            let now = Date()
            self.bbareunMal = self.bbareunMal.filter { now.timeIntervalSince($0.value) < 30 }
            self.bbareunMal[t] = now
        }
    }
    private var jigeumGeup: MalGeup?
    private var naerigiJakeop: DispatchWorkItem?
    private var dunmal: [String: Date] = [:]
    private var player: AVAudioPlayer?
    // 2.28.0 길눈 목소리(마이크로소프트 선희, 나스 sori/mal.php) — 받아 틀기
    private var msPlayer: AVAudioPlayer?
    private var msJung = false          // 선희 목소리로 말하는 중(받는 중 포함)
    private var msBeon = 0              // 받는 중에 멈추면 늦게 온 소리를 버리려고
    private var msSilpae = 0            // 잇달아 못 받은 수 — 셋이면 5분 쉼
    private var msSwimTtae = Date.distantPast
    /// 말하는 중인가(폰 목소리든 선희 목소리든)
    private var malJung: Bool { synth.isSpeaking || msJung || (synthDaegi && Date().timeIntervalSince(synthDaegiTtae) < 3) }
    /// 2.504.0 (261213-I118, 이사장님 12-13 23시 「좌석을 찾아서는 왜 말이 끊기니」) synth.speak 를 부른 뒤 말이 실제로 시작되기 전 —
    ///   이때 isSpeaking 이 아직 거짓이라 「다 말했다」로 여겨 곧바로 마이크를 열고, 그 마이크가 막 나오던 긴 말(190자 넘는 좌석 결과)을 끊던 일
    private var synthDaegi = false
    private var synthDaegiTtae = Date.distantPast
    private func synthMalhagi(_ u: AVSpeechUtterance) {
        synthDaegi = true; synthDaegiTtae = Date()
        synth.speak(u)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.1) { [weak self] in self?.kkeutBoda() }
    }
    private var meomchum = false
    /// 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 소리 관리자가 봄 — 다른 앱이 소리 자리를 가져간 중
    var meomchumJung: Bool { meomchum }
    /// 2.96.0 (261017-I50, 이사장님 KTX에서 겪으심 2026-10-17) 소리 자리를 빼앗긴 때와 지금 말을 시작한 때 — 막힘 풀기에 씀
    private var meomchumTtae = Date.distantPast
    private var malSijakTtae = Date.distantPast
    /// 2.136.0 마지막으로 말이 들어온 때 — 앱이 결과를 말하며 커서를 옮긴 것을 화면 만짐으로 잘못 보지 않게
    private var malDeureonTtae = Date.distantPast
    private var malGilyi = 0
    private var jikimTimer: Timer?
    /// 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 보이스오버가 줄을 읽는 동안에는 길눈 안내가 기다렸다가 말함(경고는 기다리지 않음).
    ///   보이스오버 커서가 옮겨 갈 때 그 줄 글자 길이로 읽는 시간을 어림함 — iOS 27에서 두 소리가 한꺼번에 나던 일(10-21)
    private(set) var voKkaji = Date.distantPast
    private var voGidarim = false
    /// 화상통화 중 — 길눈 말소리를 내지 않음(통화 소리 보호, 2026-09-11 이사장님 지시: 통화 중에는 화면 글로만)
    var tonghwaJung = false
    /// 2.59.0 폰 전화 중(벨·걸기·통화) — JeonhwaGamsi 가 켜고 끔. 화상통화 때와 같이 말하지 않고 경고는 진동
    var jeonhwaJung = false
    /// 지금 길눈이 소리를 내면 안 됨(화상통화 중이거나 전화 중)
    var malAnham: Bool { tonghwaJung || jeonhwaJung }
    private(set) var majimak = ""
    private(set) var malHaneunSu = 0

    // MARK: 말로 하기와 함께 쓰기 (2.5.0)
    /// "하이 길눈"을 기다리는 중 — 말을 마친 뒤 소리 세션을 닫지 않음(말로 하기가 이어서 씀)
    var deutgiKyeojim = false
    /// 명령을 듣는 동안 — 다른 말은 줄에 세워 두고(경고만 빼고), 듣기가 끝나면 이어서 냄
    var myeongryeongDeutneunJung = false {
        didSet {
            let t = myeongryeongDeutneunJung
            DispatchQueue.main.async { BangsongEngine.shared.deutgiMeomchum(t) }   // 2.8.0 명령을 듣는 동안 방송 멈춤
            if !t { DispatchQueue.main.async { self.naeboenda() } }
        }
    }
    /// 길눈이 막 말을 시작하려 할 때 — 말로 하기가 마이크를 잠시 닫음
    var malSijakHook: (() -> Void)?
    /// 2.12.2 막 하려는 말(알림 소리면 빈칸) — 말로 하기가 들을지 쉴지 가르는 데 씀
    private(set) var hanunMal = ""
    private var kkeutJul: [() -> Void] = []
    /// 2.6.0 최근에 한 말(이어폰 이전 단추 — 앞 안내)
    private var malGirok: [String] = []
    private var apJari: Int?   // 2.12.0 앞 안내를 거듭 누르면 한 말씩 더 앞으로

    /// 앞 안내 — 방금 한 말의 앞 말을 다시(거듭 누르면 더 앞의 말)
    func apDeutgi() {
        DispatchQueue.main.async {
            guard !self.malGirok.isEmpty else { return }
            let i = max(0, (self.apJari ?? (self.malGirok.count - 1)) - 1)
            self.apJari = i
            let t = self.malGirok[i]
            guard !t.isEmpty else { return }
            self.dunmal[t] = nil
            self.jul.insert(Mal(t: "앞 안내. " + t, geup: .annae), at: 0)
            self.naeboenda()
        }
    }

    /// 말하고 있거나 줄에 선 말이 있는가
    var bappeum: Bool { malJung || !jul.isEmpty }
    /// 2.12.6 지금 입으로 말하는 중인가(줄에 남은 말은 셈하지 않음 — 멈춘 줄이 남아 부름을 버리던 것)
    var malhaneunJung: Bool { malJung || Date() < voMalT }

    // MARK: 2.513.0 (261220, 이사장님 승인 16시 41분) 위험 경고 부저 · 말소리를 꺼 두셔도 들려 드리는 말

    private var bujeoJung = false
    private var malsoriMutT = Date.distantPast
    private var bujeoBeon = 0
    private(set) var majimakGyeonggo: (mal: String, ttae: Date)?
    /// 보이스오버로 건넨 말이 끝날 즈음
    private var voMalT = Date.distantPast
    private var voMal = ""

    /// 어떤 부저인가 — 위험을 알리는 말만(버스가 들어온다, 여기서 내리라는 말 등은 그대로 말로)
    static func bujeoGalla(_ t: String) -> Int? {
        if t.contains("낙상") { return 0 }
        if t.contains("건널목입니다. 멈추십시오") { return 1 }
        if t.contains("막다른 길입니다") { return 2 }
        if t.contains("고칠 곳입니다") { return 3 }
        if t.contains("벗어났습니다") || t.contains("확인이 어렵습니다") || t.contains("안내가 끊겼습니다") { return 4 }
        return nil
    }
    /// 부저 뒤에도 말로 남기는 것 — 어느 쪽으로 몇 걸음, 어느 쪽이 낙상 위험인지, 신호등이 있는지처럼 움직이시는 데 꼭 필요한 문장만
    static func bujeoKkori(_ t: String) -> String {
        t.components(separatedBy: ". ").filter { m in
            !m.contains("벗어났습니다") && !m.contains("비켜나") && m.range(of: "[0-9]+시|걸음|미터|신호등|차 소리|주머니", options: .regularExpression) != nil
        }.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " ")
    }
    static let bujeoIreum = ["낮은 소리 세 번은 낙상 주의", "높고 낮은 소리가 번갈아 나면 건널목", "낮은 소리가 길게 한 번 나면 막다른 길", "짧은 소리 두 번은 점지도에서 고칠 곳", "중간 소리 한 번은 길에서 벗어났거나 안내가 끊긴 것"]

    /// 「무슨 경고야」
    func gyeonggoMal() -> String {
        guard let g = majimakGyeonggo, Date().timeIntervalSince(g.ttae) < 600 else { return "조금 전에 울린 경고가 없습니다. " + SoriEngine.bujeoIreum.joined(separator: ". ") + "입니다." }
        let cho = Int(Date().timeIntervalSince(g.ttae))
        return (cho < 60 ? "방금" : "\(cho / 60)분 전") + " 울린 경고는 이것입니다. " + g.mal
    }

    /// 2.514.0 길눈이 여쭌 말을 다 들으신 뒤에 — 말소리를 꺼 두셨으면 보이스오버가 다 읽은 뒤(길게 여쭈면 8초 만에 마이크가 열려 겹치던 일)
    func malKkeutnamyeon(_ f: @escaping () -> Void) {
        if Seoljeong.shared.malKyeojim { kkeutnamyeon(f); return }
        let sijak = Date()
        func boda() {
            let t = Date().timeIntervalSince(sijak)
            if t < 50, self.malhaneunJung || !self.jul.isEmpty { DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { boda() } } else { f() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { boda() }
    }

    /// 카메라 눈과 예매처럼 청하신 일의 대답 — 길눈 말소리를 꺼 두셨으면 보이스오버로, 보이스오버도 안 쓰시면 그래도 길눈 목소리로
    func kkokMal(_ t0: String, _ geup: MalGeup = .annae, _ eodi: String = #fileID) {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["SIHUM_KAN"] != nil { NSLog("SIHUM 꼭: \(t0)") }
        #endif
        let gal = SoriEngine.galIreum(eodi)
        let t = Jjalge.juri(t0.trimmingCharacters(in: .whitespacesAndNewlines), geup)   // 2.516.18 할일장 68 짧게 말하기
        guard !t.isEmpty else { return }
        if Seoljeong.shared.malKyeojim { mal(t, geup, gal); return }
        DispatchQueue.main.async {
            if self.malAnham { self.majimak = t; return }
            let now = Date()
            if let d = self.dunmal[t], now.timeIntervalSince(d) < 3 { return }
            self.dunmal[t] = now
            self.majimak = t
            #if targetEnvironment(simulator)
            NSLog("SIHUM 보이스오버로: \(t.prefix(80))")
            #endif
            // 길눈이 뒤에 있거나 화면이 꺼져 있으면 보이스오버가 읽어 주지 못해 길눈 목소리로
            if UIAccessibility.isVoiceOverRunning, UIApplication.shared.applicationState != .background {
                if geup == .gyeonggo { Jindong.hagi("long") }
                self.voMal = t
                self.voMalT = max(now, self.voMalT).addingTimeInterval(min(45, 0.6 + Double(t.count) * 0.14))
                UIAccessibility.post(notification: .announcement, argument: NSAttributedString(string: t, attributes: [.accessibilitySpeechQueueAnnouncement: true]))
            } else {
                self.jul.append(Mal(t: t, geup: .annae, gal: gal))
                self.naeboenda()
            }
        }
    }
    /// 2.136.0 (261125) 말을 마친 때 — 받아쓰기가 조금 늦게 적는 길눈 제 말소리를 부름으로 듣지 않게 1.5초 더 봄
    private(set) var malKkeutTtae = Date.distantPast
    /// 2.136.0 길눈이 제 입으로 「길눈」·「하이」를 말하는 중이거나 막 마쳤는가
    var jegaBureumMal: Bool {
        guard malJung || Date().timeIntervalSince(malKkeutTtae) < 1.5 else { return false }
        return hanunMal.contains("길눈") || hanunMal.contains("하이")
    }

    /// 지금 줄에 선 말까지 다 하고 나면 한 번 부름(말이 없으면 곧바로)
    func kkeutnamyeon(_ f: @escaping () -> Void) {
        DispatchQueue.main.async {
            if !self.malJung && self.jul.isEmpty && !(self.player?.isPlaying ?? false) {
                f()
            } else {
                self.kkeutJul.append(f)
            }
        }
    }

    private func kkeutBoda() {
        guard !malJung, jul.isEmpty, !(player?.isPlaying ?? false), !kkeutJul.isEmpty else { return }
        let fs = kkeutJul
        kkeutJul = []
        fs.forEach { $0() }
    }

    override init() {
        super.init()
        synth.delegate = self
        daehwaSynth.delegate = self   // 2.30.0 대화 말
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.msKkaeugi() }   // 2.28.0
        NotificationCenter.default.addObserver(self, selector: #selector(kkeunkim(_:)),
                                               name: AVAudioSession.interruptionNotification, object: nil)
        // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 보이스오버 커서가 옮겨 가면(보이스오버가 그 줄을 읽기 시작함) 길눈 안내를 잠시 기다리게 함
        NotificationCenter.default.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil, queue: .main) { [weak self] n in
            guard let self = self, UIAccessibility.isVoiceOverRunning else { return }
            var gil = 12
            if let el = n.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? NSObject {
                gil = (el.accessibilityLabel ?? "").count + (el.accessibilityValue ?? "").count + (el.accessibilityHint ?? "").count
            }
            self.voKkaji = Date().addingTimeInterval(min(7, 0.8 + Double(gil) * 0.075))
            // 2.138.0 (261125, 이사장님 말씀) 화면을 만지시면 라디오·음악을 정한 크기의 10퍼센트로 줄여 보이스오버가 또렷이 들리게 — 보이스오버가 다 읽고 2초 뒤 되돌림
            BangsongEngine.shared.jamkkanJurim(min(7, 0.8 + Double(gil) * 0.075) + 2, "manjim")
            // 2.136.0 (261125, 이사장님 말씀 「화면을 터치하면 그 신호를 반드시 지키도록」) 화면을 만지시면 길눈이 하던 말과 줄에 선 말을 곧바로 멈춤(경고는 남김)
            // 앱이 새 화면·결과를 보이며 커서를 옮긴 것(말이 막 들어오거나 막 시작한 1.5초 안)은 만짐으로 치지 않음
            let gakkai = min(Date().timeIntervalSince(self.malDeureonTtae), Date().timeIntervalSince(self.malSijakTtae))
            let buj = self.bujeoJung && (self.player?.isPlaying ?? false)
            if buj || ((self.malJung || !self.jul.isEmpty) && gakkai > 1.5) {
                Girok.shared.namgi("teochi_meomchum", ["mal": String(self.hanunMal.prefix(20)), "jul": self.jul.count])
                if Seoljeong.jabongApp { self.modu_geodugi() } else { self.manjimNamgigi() }   // 2.516.18 길눈은 기다리던 길 안내와 경고를 남김
            }
            // 2.140.0 (261125, 이사장님 승인 「1」) 말벗 같은 대답을 기다리는 중에 화면을 만지시면 기다리던 대답을 버림(늦게 와도 말하지 않음)
            MalHagi.shared.manjimGeodugi()
        }
        // 2.513.0 보이스오버가 건넨 말을 다 읽었으면 곧바로 다음 말로
        NotificationCenter.default.addObserver(forName: UIAccessibility.announcementDidFinishNotification, object: nil, queue: .main) { [weak self] n in
            guard let self = self, let s = n.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String, s == self.voMal else { return }
            self.voMalT = .distantPast
        }
        // 2.96.0 (261017-I50) 5초마다 막힘 살피기 — 끊김이 끝났다는 알림이 오지 않거나, 말이 끝났다는 신호가 오지 않아도 줄이 멈추지 않게
        DispatchQueue.main.async {
            self.jikimTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.makhimPulgi() }
        }
        // 2.12.0 끊김이 끝났다는 알림이 오지 않아도 앱으로 돌아오면 다시 말함
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self, self.meomchum else { return }
            self.meomchum = false
            SoriGwanri.shared.meomchumKkeut("dasi")   // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 멈춤 한 번을 한 줄로
            self.naeboenda()
        }
    }

    // MARK: 말하기

    /// 길눈이 하는 모든 말은 여기를 거칩니다.
    /// 2.514.0 (261220, 이사장님 승인 17시 31분) 걷고 타는 동안 길눈이 스스로 하는 안내 — 말소리를 끄시면 이것만 조용히.
    ///   누르신 일의 대답과 설정을 바꾼 알림은 보이스오버로(안드로이드는 톡백). eodi 는 말을 시킨 파일 이름
    private static let geotneunAnnae: Set<String> = ["AnnaeEngine", "JeomEngine", "YeojeongEngine", "Malgil", "JihacheolEngine", "GichaAnnae", "ChaGeodeul", "ChaMat", "Doe",
        "MunBanghyang", "MunIkkeulgi", "JidoAllim", "JidoGeot", "GanpanAllim", "GeurinBun", "TalgeotGamji", "TalgeotJikimi", "BeoseuTagi", "WichiEngine", "TeokAllim"]

    func mal(_ t: String, _ geup: MalGeup = .annae, _ eodi: String = #fileID) {
        let t = Jjalge.juri(t.trimmingCharacters(in: .whitespacesAndNewlines), geup)   // 2.516.18 할일장 68 짧게 말하기
        guard !t.isEmpty else { return }
        DispatchQueue.main.async {
            self.malDeureonTtae = Date()   // 2.136.0
            if self.malAnham {   // 2.59.0 전화 중에도
                self.majimak = t
                if geup == .gyeonggo { Jindong.hagi("long") }   // 2.12.0 통화 중 경고는 진동으로
                return
            }
            if geup == .gyeonggo { Jindong.hagi("long") }   // 2.509.0 경고는 먼저 진동
            // 2.513.0 (261220, 이사장님 승인 16시 41분 「네」) 위험 경고는 말 대신 부저와 진동으로 — 말소리를 꺼 두셔도 남
            //   어느 소리가 무엇인지 익히시도록 처음 세 번은 말을 다 붙이고, 그 뒤로는 어느 쪽으로 몇 걸음처럼 꼭 필요한 것만 짧게(보통 안내 말이라 부르시거나 만지시면 바로 멈춤). 그 뒤로는 「무슨 경고야」로 들으심
            // 자봉은 말소리를 꺼 두면 그대로 조용히(그리는 동안 소리 없음)
            if geup == .gyeonggo, !(Seoljeong.jabongApp && !Seoljeong.shared.malKyeojim), let n = SoriEngine.bujeoGalla(t) {
                let now = Date()
                if let d = self.dunmal["부저\(n)"], now.timeIntervalSince(d) < 3 { return }
                self.dunmal["부저\(n)"] = now
                self.majimakGyeonggo = (t, now)
                self.sori(.bujeo(n))
                let k = "gn.bujeo\(n)", su = UserDefaults.standard.integer(forKey: k)
                Girok.shared.namgi("bujeo", ["n": n, "su": su])
                #if targetEnvironment(simulator)
                NSLog("SIHUM 부저 \(n) \(su)번째")
                #endif
                self.majimak = t
                let hal = su >= 3 ? SoriEngine.bujeoKkori(t) : t
                if su < 3 { UserDefaults.standard.set(su + 1, forKey: k) }
                if hal.isEmpty { return }
                // 부저가 끝난 뒤에 말을 붙임(겹치지 않게). 그사이 부르시거나 만지시면 말도 하지 않음
                let bb = self.bujeoBeon
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                    guard let self = self, self.bujeoBeon == bb else { return }
                    self.kkokMal(hal, .annae, NamginMal.GYEONGGO_MAL)
                    self.majimak = t
                }
                return
            }
            if !Seoljeong.shared.malKyeojim {   // 2.509.0 (261219) 끄면 경고 말도 꺼짐
                // 2.513.0 다만 「여기서 내리십시오」처럼 급한 말은 보이스오버로(안드로이드는 톡백으로 이미 들림)
                if UIAccessibility.isVoiceOverRunning, !Seoljeong.jabongApp, geup == .gyeonggo || UIApplication.shared.applicationState != .background {
                    let f = (eodi as NSString).lastPathComponent.replacingOccurrences(of: ".swift", with: "")
                    if geup == .gyeonggo || !SoriEngine.geotneunAnnae.contains(f) { self.kkokMal(t, .annae, eodi); return }
                    // 2.514.0 (261220, 이사장님 21시 37분 「그래」) 말소리가 꺼진 채 안내가 시작되면 조용히 있지 않고 켤지 여쭘(30분에 한 번)
                    if ["AnnaeEngine", "JeomEngine", "JihacheolEngine", "GichaAnnae"].contains(f), Date().timeIntervalSince(self.malsoriMutT) > 1800 {
                        self.malsoriMutT = Date()
                        self.majimak = t
                        MalHagi.shared.malsoriMutgi(t)
                        return
                    }
                }
                self.majimak = t
                return
            }
            let now = Date()
            if let d = self.dunmal[t], now.timeIntervalSince(d) < 3 { return }
            self.dunmal[t] = now
            if self.dunmal.count > 60 {
                self.dunmal = self.dunmal.filter { now.timeIntervalSince($0.value) < 10 }
            }
            let m = Mal(t: t, geup: geup, gal: SoriEngine.galIreum(eodi))
            if geup == .gyeonggo {
                // 2.12.0 끊김이 끝났다는 알림을 못 받아 멈춰 있으면 — 경고는 소리 자리를 다시 잡아 봄
                if self.meomchum {
                    do { try AVAudioSession.sharedInstance().setActive(true); self.meomchum = false } catch {}
                }
                self.jul.insert(m, at: 0)
                if self.malJung && self.jigeumGeup != .gyeonggo {
                    self.jigeumMalKkeunki(.word)   // 끊긴 뒤 didCancel 에서 경고부터 냄
                    return
                }
            } else if geup == .annae && Seoljeong.shared.malJaru && self.malJung && self.jigeumGeup != .gyeonggo {
                // 2.9.0 말 자르고 새로 말하기(설정에서 켬) — 하던 말을 끊고 새 안내부터
                self.jul.insert(m, at: 0)
                self.jigeumMalKkeunki(.word)
                return
            } else {
                // 2.516.18 만지신 뒤 남겨 둔 같은 갈래의 길 안내는 새 안내가 오면 버림(열 걸음 앞 → 지금 도십시오)
                if SoriEngine.geotneunAnnae.contains(m.gal) { self.jul.removeAll { $0.manjim && !$0.gyeonggo && $0.gal == m.gal } }
                if self.jul.count >= 4, let i = self.jul.firstIndex(where: { $0.geup == .jeongbo }) {
                    self.jul.remove(at: i)
                }
                // 2.516.18 아홉째 과제 길 안내는 기다리는 카메라 말보다 앞에 세우고, 카메라 설명을 하던 중이면 끊고 길 안내부터
                if SoriEngine.geotneunAnnae.contains(m.gal), let i = self.jul.firstIndex(where: { !$0.gyeonggo && NamginMal.NUN.contains($0.gal) }) { self.jul.insert(m, at: i) } else { self.jul.append(m) }
                if self.malJung, NamginMal.kkeunki(self.jigeumGal, self.jigeumGeup == .gyeonggo, m.gal, SoriEngine.geotneunAnnae) {
                    Girok.shared.namgi("nun_kkeunki", ["mal": String(self.majimak.prefix(20)), "annae": String(m.t.prefix(20))])
                    self.jigeumMalKkeunki(.word)
                    return
                }
            }
            self.naeboenda()
        }
    }

    /// 방금 한 말 다시 듣기
    func dasiDeutgi() {
        DispatchQueue.main.async {
            guard !self.majimak.isEmpty else { return }
            let t = self.majimak
            self.dunmal[t] = nil
            self.jul.insert(Mal(t: t, geup: .annae), at: 0)
            self.naeboenda()
        }
    }

    /// 줄에 선 말을 모두 거두고 지금 말도 멈춤(경고는 남김)
    /// 자봉 2.38.0 (261126, 이사장님 지시) 보이스오버를 쓰지 않는 분이 화면을 누르셔도 하던 말과 줄에 선 말을 곧바로 멈춤
    /// 보이스오버 커서가 옮겨 갈 때와 같은 잣대 — 말이 막 들어오거나 막 시작한 1.5초 안은 빼고. 길눈은 부르지 않음(자봉만 씀)
    func manjimMeomchum() {
        let gakkai = min(Date().timeIntervalSince(malDeureonTtae), Date().timeIntervalSince(malSijakTtae))
        guard (malJung || !jul.isEmpty) && gakkai > 1.5 else { return }
        Girok.shared.namgi("teochi_meomchum", ["mal": String(hanunMal.prefix(20)), "jul": jul.count, "nureum": true])
        modu_geodugi()
    }

    /// 2.516.18 여덟째 과제 — 화면을 만지시면 하던 말은 바로 멈추고, 기다리던 길 안내와 경고만 남겨 보이스오버가 다 읽은 뒤 이어서 말함(경고는 곧바로).
    ///   그만·하던 일 멈추기·부르심은 modu_geodugi 그대로(기다리던 말까지 거둠)
    private func manjimNamgigi() {
        DispatchQueue.main.async {
            // 부저 소리는 멈추되 뒤에 붙을 경고의 짧은 말은 그대로 둠(bujeoBeon 을 올리지 않음)
            if self.bujeoJung { self.player?.stop(); self.player = nil; self.bujeoJung = false }
            if Date() < self.voMalT { self.voMalT = .distantPast; UIAccessibility.post(notification: .announcement, argument: " ") }
            let pyo = SoriEngine.annaePyo
            // 앞서 만지실 때 남긴 말인데 그사이 안내가 바뀌었으면 뺌
            let l = self.jul.filter { !$0.manjim || $0.gyeonggo || $0.gal == NamginMal.GYEONGGO_MAL || $0.pyo == pyo }
            let nam = NamginMal.goreugi(l.map { (gal: $0.gal, gyeonggo: $0.gyeonggo, cho: $0.cho, t: $0.t) }, SoriEngine.geotneunAnnae)
            self.jul = nam.map { i in var m = l[i]; m.manjim = true; m.pyo = pyo; return m }
            if !self.jul.isEmpty { Girok.shared.namgi("teochi_namgim", ["n": self.jul.count, "mal": String(self.jul[0].t.prefix(20))]) }
            let malhadeon = self.malJung
            self.jigeumMalKkeunki(.immediate)
            if !malhadeon { self.naeboenda() }   // 말하던 것이 없으면 끊겼다는 알림이 오지 않으니 여기서 이어 감
        }
    }

    func modu_geodugi() {
        DispatchQueue.main.async {
            self.bujeoBeon += 1
            if self.bujeoJung { self.player?.stop(); self.player = nil; self.bujeoJung = false }   // 2.513.0 부저도 바로 멈춤
            if Date() < self.voMalT { self.voMalT = .distantPast; UIAccessibility.post(notification: .announcement, argument: " ") }
            self.jul.removeAll()   // 2.509.0 (261219) 멈추면 경고도 멈춤
            self.jigeumMalKkeunki(.immediate)
        }
    }

    private func naeboenda() {
        guard !meomchum, !malJung, !jul.isEmpty else { return }
        // 2.516.18 만지신 뒤 남겨 둔 말이 이미 지났거나 안내가 바뀌었으면 버림
        if jul.contains(where: { $0.manjim }) {
            let pyo = SoriEngine.annaePyo, n = jul.count
            jul.removeAll { m in m.manjim && (!NamginMal.yuhyo(m.gal, m.gyeonggo, m.cho, m.t) || (!NamginMal.geuphan(m.gal, m.gyeonggo) && m.pyo != pyo)) }
            if jul.count < n { Girok.shared.namgi("teochi_beorim", ["n": n - jul.count]) }
            if jul.isEmpty { daeum(); return }
        }
        if myeongryeongDeutneunJung && jul.first?.geup != .gyeonggo { return }
        if daehwaJung && jul.first?.geup != .gyeonggo { return }   // 2.30.0 대화 말(네·잠깐만)을 마친 뒤에
        // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 보이스오버가 읽는 중이면 다 읽을 때까지 기다렸다가(경고는 곧바로)
        if jul.first?.geup != .gyeonggo, jul.first?.gal != NamginMal.GYEONGGO_MAL, UIAccessibility.isVoiceOverRunning, Date() < voKkaji {
            if !voGidarim {
                voGidarim = true
                let w = max(0.15, voKkaji.timeIntervalSinceNow + 0.15)
                DispatchQueue.main.asyncAfter(deadline: .now() + w) { [weak self] in
                    self?.voGidarim = false
                    self?.naeboenda()
                }
            }
            return
        }
        hanunMal = jul.first?.t ?? ""
        malSijakHook?()
        let m = jul.removeFirst()
        naerigiJakeop?.cancel()
        sesyeonKyeogi()
        BangsongEngine.shared.malSijak(m.geup)   // 2.8.0 방송 소리를 작게(경고는 멈춤)
        SihumNokhwa.shared.jeokgi("길눈", m.t)   // 2.516.19 시험 녹화
        let u = AVSpeechUtterance(string: m.t)
        u.voice = moksori()
        u.rate = Seoljeong.shared.malBbareugi
        if bbareunMal.removeValue(forKey: m.t) != nil { u.rate = min(AVSpeechUtteranceMaximumSpeechRate, u.rate * 1.2) }   // 빌드 12 길이동모드 눈 말
        u.preUtteranceDelay = 0.05
        jigeumGeup = m.geup
        jigeumGal = m.gal
        majimak = m.t
        malSijakTtae = Date(); malGilyi = m.t.count   // 2.96.0
        if !m.t.hasPrefix("앞 안내. ") {   // 다시 들려 드린 앞 안내는 기록에 넣지 않음
            malGirok.append(m.t)
            if malGirok.count > 12 { malGirok.removeFirst(malGirok.count - 12) }
            apJari = nil
        }
        if m.t.count > 2 { WatchLink.shared.malBonae(m.t) }
        malHaneunSu += 1
        // 2.28.0 길눈 목소리(선희) — 경고는 기다리지 않고 폰 목소리로 곧바로
        if msSseum(m.t) {   // 2.509.0 경고도 설정한 목소리 하나로
            msMalhagi(m, u)
            return
        }
        synthMalhagi(u)
    }

    // MARK: 2.28.0 길눈 목소리(마이크로소프트 선희) — 대표님 승인 1

    /// 선희 목소리를 쓸 수 있나 — 켜 두셨고, 짧은 말만
    private func msSseum(_ t: String) -> Bool {
        guard Seoljeong.shared.msMoksori, SoriEngine.msYeollim, t.count <= 190, Tongsin.shared.yeongyeol else { return false }
        if msSilpae >= 3 {
            if Date().timeIntervalSince(msSwimTtae) < 300 { return false }
            msSilpae = 0
        }
        return true
    }

    /// 2.506.0 (261218, 이사장님 승인 12-18 11시 37분) 마이크로소프트 정식 열쇠(12-18)로 길눈을 쓰시는 모든 분께 엶
    static var msYeollim: Bool { true }
    /// 자주 한 말을 켤 때 미리 받아 두는 일은 협회 폰(나스 음악 열쇠)에서만 — 모든 폰이 하면 무료 한도를 금세 다 씀
    private static var msMiriBatgi: Bool { !(Yeolsoe.ilgi("eumakTk") ?? "").isEmpty }

    private static let msGotgan: URL = {
        let u = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("gilnun_mal", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()

    private static func msJuso(_ t: String) -> (URL?, URL) {
        let r = max(0, min(4, Seoljeong.shared.bbareugiDan))
        var c = URLComponents(string: "https://lvd.ada.or.kr/jeom/sori/mal.php")
        c?.queryItems = [URLQueryItem(name: "q", value: "2"), URLQueryItem(name: "v", value: "0"),
                         URLQueryItem(name: "r", value: String(r)), URLQueryItem(name: "p", value: "1"),
                         URLQueryItem(name: "t", value: t)]
        let h = SHA256.hash(data: Data("0|\(r)|\(t)".utf8)).map { String(format: "%02x", $0) }.joined()
        return (c?.url, msGotgan.appendingPathComponent(h + ".mp3"))
    }

    /// 받아 둔 소리가 있으면 곧바로, 없으면 나스에서 받아(기다림 한도 안에) 틂. 못 받으면 폰 목소리로
    private func msMalhagi(_ m: Mal, _ u: AVSpeechUtterance) {
        msJung = true
        msBeon += 1
        let b0 = msBeon
        let (url, pail) = SoriEngine.msJuso(m.t)
        if let d = try? Data(contentsOf: pail), d.count > 500 {
            msTeulgi(d, b0, u)
            return
        }
        guard let url = url else { msDaesin(b0, u); return }
        SoriEngine.jajuSeogi(m.t)   // 2.66.0 자주 하는 말 세기
        // 2.60.0 (261009-I14, 이사장님 승인) 말벗 대답처럼 긴 말은 만드는 데 오래 걸려 3초 안에 못 받고 늘 폰 목소리로 나가던 일 —
        //   글자 수에 맞춰 더 기다림(한 자에 0.03초, 많아야 8초). 긴 말을 못 받은 것은 세 번 실패(5분 쉼)에 셈하지 않음
        // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) KTX에서 21번 모두 못 받던 일 — 협회 서버가 짧은 말도 만드는 데 2초 남짓 걸리고
        //   달리는 기차 안 통신은 더 늦음. 기다림을 늘림(처음 4초, 한 자에 0.04초, 많아야 10초). 타고 가는 중이면 1.5초 더
        let tagoGam = YeojeongEngine.shared.jigeum?.danggye == .taneunJung ? 1.5 : 0
        let handO: Double = min(10.0, (m.geup == .jeongbo ? 4.5 : 4.0) + tagoGam + Double(m.t.count) * 0.04)
        // 2.66.0 (261013-I20, 이사장님 승인 2026-10-13 「그래」) 기다림 한도가 지나면 폰 목소리로 바로 말하되, 받기는 끊지 않고 30초까지 이어 받아
        //   폰에 담아 둠 — 같은 말은 다음부터 기다리지 않고 협회 목소리로 나감(어제 일곱 번·오늘 한 번 폰 목소리로 바뀐 일)
        var rq = URLRequest(url: url, timeoutInterval: 30)
        rq.cachePolicy = .reloadIgnoringLocalCacheData
        var kkeunnam = false
        let neomeum = DispatchWorkItem { [weak self] in
            guard let self = self, !kkeunnam else { return }
            kkeunnam = true
            if m.t.count <= 60 { self.msSilpae += 1 }
            if self.msSilpae >= 3 { self.msSwimTtae = Date() }
            Girok.shared.namgi("ms_moksori_mot", ["silpae": self.msSilpae, "geulja": m.t.count, "ieo": true])
            self.msDaesin(b0, u)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + handO, execute: neomeum)
        URLSession.shared.dataTask(with: rq) { [weak self] d, res, _ in
            let ok = (res as? HTTPURLResponse)?.statusCode == 200 && (d?.count ?? 0) > 500
            if ok, let d = d { try? d.write(to: pail, options: .atomic) }
            DispatchQueue.main.async {
                guard let self = self else { return }
                if kkeunnam {
                    // 이미 폰 목소리로 말함 — 담아 두기만
                    if ok { self.msSilpae = 0; Girok.shared.namgi("ms_moksori_dameum", ["geulja": m.t.count]) }
                    return
                }
                kkeunnam = true
                neomeum.cancel()
                if ok, let d = d {
                    self.msSilpae = 0
                    self.msTeulgi(d, b0, u)
                } else {
                    if m.t.count <= 60 { self.msSilpae += 1 }
                    if self.msSilpae >= 3 { self.msSwimTtae = Date() }
                    Girok.shared.namgi("ms_moksori_mot", ["silpae": self.msSilpae, "geulja": m.t.count])
                    self.msDaesin(b0, u)
                }
            }
        }.resume()
    }

    private func msTeulgi(_ d: Data, _ b0: Int, _ u: AVSpeechUtterance) {
        guard b0 == msBeon, msJung else { return }   // 그사이 멈췄으면 버림
        guard let p = try? AVAudioPlayer(data: d) else { msDaesin(b0, u); return }
        p.delegate = self
        p.volume = 1.0
        msPlayer = p
        if !p.play() { msDaesin(b0, u) }
    }

    /// 못 받았으면 같은 말을 폰 목소리로
    private func msDaesin(_ b0: Int, _ u: AVSpeechUtterance) {
        guard b0 == msBeon, msJung else { return }
        msJung = false
        msPlayer = nil
        synthMalhagi(u)
    }

    /// 하던 말을 멈춤(폰 목소리든 선희 목소리든)
    private func jigeumMalKkeunki(_ ttae: AVSpeechBoundary) {
        if msJung {
            msBeon += 1
            msPlayer?.stop()
            msPlayer = nil
            msJung = false
            daeum()
        } else {
            synthDaegi = false
            synth.stopSpeaking(at: ttae)
        }
    }

    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            if p === self.daehwaPlayer { self.daehwaKkeut(); return }   // 2.30.0
            guard p === self.msPlayer else { return }
            self.msPlayer = nil
            self.msJung = false
            self.daeum()
        }
    }

    /// 앱을 켤 때 한 번 — 한동안 쉬던 나스 소리 창고를 깨워 둠(첫 말이 늦지 않게)
    func msKkaeugi() {
        guard Seoljeong.shared.msMoksori, SoriEngine.msYeollim else { return }
        let (url, _) = SoriEngine.msJuso("네")
        if let url = url { URLSession.shared.dataTask(with: url).resume() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self.daehwaMalBatadugi() }   // 2.30.0
    }

    // MARK: 2.516.3 (261225, 이사장님 11시 39분 「나머지도 채워서」) 말하는 중에 부르시면 잠깐 숨 죽이기
    //   길눈이 말하는 소리가 마이크에 섞이면 「하이 길눈」이 묻혀 늦거나 놓쳤음 — 부름 앞소리가 들리면 하던 말을 바로 멈춰(잠시 쉼) 귀를 비우고,
    //   부름이 맞으면 그대로 끝내고, 아니면 1.5초 뒤 하던 말을 이어 감
    private var sumJugim = 0
    private(set) var sumJugineunJung = false
    func jamkkanSumJugigi(_ cho: Double = 1.5) {
        guard synth.isSpeaking || msJung else { return }
        sumJugim += 1; let n = sumJugim
        if synth.isSpeaking && !synth.isPaused { synth.pauseSpeaking(at: .immediate) }
        if msJung, let p = msPlayer, p.isPlaying { p.pause() }
        sumJugineunJung = true
        Girok.shared.namgi("sum_jugim", ["cho": cho])
        DispatchQueue.main.asyncAfter(deadline: .now() + cho) { [weak self] in
            guard let self, n == self.sumJugim, self.sumJugineunJung else { return }
            self.sumPulgi()
        }
    }
    /// 부름이 아니었음 — 하던 말을 이어 감
    func sumPulgi() {
        guard sumJugineunJung else { return }
        sumJugineunJung = false
        if synth.isPaused { synth.continueSpeaking() }
        if msJung, let p = msPlayer, !p.isPlaying { p.play() }
    }
    /// 부름이 맞음 — 쉬던 말은 이어 가지 않음(뒤의 모두 멈춤이 정리)
    func sumKkeutnaem() {
        let jung = sumJugineunJung
        sumJugineunJung = false; sumJugim += 1
        guard jung else { return }
        if synth.isPaused { synth.stopSpeaking(at: .immediate) }        // 멈춰 둔 말이 남아 다음 말을 막지 않게
        if msJung, let p = msPlayer, !p.isPlaying { msBeon += 1; p.stop(); msPlayer = nil; msJung = false }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        if synthesizer === synth { DispatchQueue.main.async { self.synthDaegi = false } }   // 2.504.0 (261213-I118)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        if synthesizer === daehwaSynth { DispatchQueue.main.async { self.daehwaKkeut() }; return }   // 2.30.0
        DispatchQueue.main.async { self.synthDaegi = false; self.daeum() }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        if synthesizer === daehwaSynth { DispatchQueue.main.async { self.daehwaKkeut() }; return }   // 2.30.0
        DispatchQueue.main.async { self.synthDaegi = false; self.daeum() }
    }

    // MARK: 2.30.0 하이 길눈 대화 말 — 「네」·「잠깐만 기다려 주세요」·「다시 한번 말씀해 주세요」(대표님 승인 1)

    /// 대화 말에 쓰는 따로 된 목소리 — 줄에 서지 않고, 말로 하기 듣기를 닫지 않음
    private let daehwaSynth = AVSpeechSynthesizer()
    private var daehwaPlayer: AVAudioPlayer?
    private var daehwaIhu: (() -> Void)?
    private var daehwaBeon = 0
    static let daehwaMalMok = ["네", "잠깐만 기다려 주세요", "다시 한번 말씀해 주세요"]
    /// 대화 말을 하는 중
    var daehwaJung: Bool { daehwaIhu != nil }

    /// 짧은 대화 말을 곧바로 하고, 다 말하면 ihu 를 한 번 부름(길어도 정한 시간이 지나면 넘어감)
    func daehwaMal(_ t: String, _ ihu: @escaping () -> Void) {
        DispatchQueue.main.async {
            self.daehwaGeuman()
            self.daehwaBeon += 1
            let b0 = self.daehwaBeon
            self.daehwaIhu = ihu
            // 2.31.0 말이 끝났다는 신호가 늦게 오거나 안 와도 말 길이만큼만 기다림(전에는 「네」 하나에 2초를 기다렸음)
            let bae = [1.6, 1.3, 1.0, 0.85, 0.75][max(0, min(4, Seoljeong.shared.bbareugiDan))]   // 말 빠르기에 맞춤
            let gidarim = 0.5 + Double(t.count) * 0.17 * bae
            DispatchQueue.main.asyncAfter(deadline: .now() + gidarim) { [weak self] in
                guard let self = self, b0 == self.daehwaBeon else { return }
                self.daehwaKkeut()
            }
            if self.malAnham { self.daehwaKkeut(); return }
            self.naerigiJakeop?.cancel()
            self.sesyeonKyeogi()   // 마이크가 열려 있으면 소리 자리를 바꾸지 않고 켜기만 함
            // 길눈 목소리(선희)를 받아 둔 것이 있으면 그것으로, 없으면 폰 목소리로 곧바로(기다리지 않음)
            if Seoljeong.shared.msMoksori, SoriEngine.msYeollim,
               let d = try? Data(contentsOf: SoriEngine.msJuso(t).1), d.count > 500,
               let p = try? AVAudioPlayer(data: d) {
                p.delegate = self
                p.volume = 1.0
                self.daehwaPlayer = p
                if p.play() {
                    // 2.31.0 받아 둔 소리는 길이를 알므로 그 길이가 지나면 곧바로 넘어감
                    DispatchQueue.main.asyncAfter(deadline: .now() + p.duration + 0.1) { [weak self] in
                        guard let self = self, b0 == self.daehwaBeon else { return }
                        self.daehwaKkeut()
                    }
                    return
                }
                self.daehwaPlayer = nil
            }
            SihumNokhwa.shared.jeokgi("길눈", t)   // 2.516.19 시험 녹화
            let u = AVSpeechUtterance(string: t)
            u.voice = self.moksori()
            u.rate = Seoljeong.shared.malBbareugi
            u.preUtteranceDelay = 0
            self.daehwaSynth.speak(u)
        }
    }

    /// 2.59.0 전화가 오거나 걸면 — 줄에 선 말을 비우고 하던 말·알림 소리·대화 말을 곧바로 끊음
    func jeonhwaMeomchum() {
        DispatchQueue.main.async {
            self.jul.removeAll()
            self.jigeumMalKkeunki(.immediate)
            self.player?.stop()
            self.player = nil
            self.daehwaGeuman()
        }
    }

    /// 대화 말 멈춤(기다리던 일은 부르지 않음)
    func daehwaGeuman() {
        daehwaBeon += 1
        daehwaIhu = nil
        daehwaPlayer?.stop()
        daehwaPlayer = nil
        if daehwaSynth.isSpeaking { daehwaSynth.stopSpeaking(at: .immediate) }
    }

    private func daehwaKkeut() {
        daehwaPlayer = nil
        guard let f = daehwaIhu else { return }
        daehwaIhu = nil
        daehwaBeon += 1
        f()
        naeboenda()   // 대화 말 동안 세워 둔 말을 이어서
    }

    // MARK: 2.66.0 자주 하는 말 — 셈해 두었다가 앱을 켤 때 미리 받아 둠(이사장님 승인 2026-10-13)
    private static let jajuKi = "gn.msJaju"
    /// 협회 목소리로 말하려던 말을 셈(많아야 300가지, 넘으면 적게 쓴 것부터 버림)
    static func jajuSeogi(_ t: String) {
        var d = (UserDefaults.standard.dictionary(forKey: jajuKi) as? [String: Int]) ?? [:]
        d[t, default: 0] += 1
        if d.count > 300 {
            for (k, _) in d.sorted(by: { $0.value < $1.value }).prefix(d.count - 300) { d.removeValue(forKey: k) }
        }
        UserDefaults.standard.set(d, forKey: jajuKi)
    }
    /// 두 번 넘게 한 말 가운데 많이 한 것부터 80가지
    static var jajuMal: [String] {
        let d = (UserDefaults.standard.dictionary(forKey: jajuKi) as? [String: Int]) ?? [:]
        return d.filter { $0.value >= 2 }.sorted { $0.value > $1.value }.prefix(80).map { $0.key }
    }
    /// 길눈이 늘 하는 말(이용자마다 셈이 쌓이기 전에도 미리 받아 둠)
    static let neulMal = ["남은 길을 걸어서 안내합니다.", "차 안 안내를 시작합니다.", "다시 한번 말씀해 주세요", "목적지에 도착했습니다.",
                          "지금은 마이크를 열지 못했습니다. 잠시 뒤 다시 해 주십시오.", "음악을 껐습니다.", "라디오를 껐습니다.", "TV를 껐습니다.",
                          "여정을 끝냈습니다.", "걷는 안내를 시작합니다. 흰지팡이를 꼭 짚어 주십시오."]

    /// 앱을 켤 때 — 대화 말을 선희 목소리로 미리 받아 둠(처음부터 곧바로 나오게)
    /// 2.66.0 자주 하는 말·늘 하는 말도 함께, 나스가 몰리지 않게 하나씩 차례로
    private func daehwaMalBatadugi() {
        guard Seoljeong.shared.msMoksori, SoriEngine.msYeollim, Tongsin.shared.yeongyeol else { return }
        var cha: [String] = []
        for t in SoriEngine.neulMal + (SoriEngine.msMiriBatgi ? SoriEngine.jajuMal : []) where !cha.contains(t) && !SoriEngine.daehwaMalMok.contains(t) { cha.append(t) }
        SoriEngine.chaRyeroBatgi(cha, 0, 0)
        for t in SoriEngine.daehwaMalMok {
            let (url, pail) = SoriEngine.msJuso(t)
            if let d = try? Data(contentsOf: pail), d.count > 500 { continue }
            guard let url = url else { continue }
            URLSession.shared.dataTask(with: url) { d, res, _ in
                guard (res as? HTTPURLResponse)?.statusCode == 200, let d = d, d.count > 500 else { return }
                try? d.write(to: pail, options: .atomic)
            }.resume()
        }
    }

    /// 2.66.0 하나씩 차례로 받아 담음 — 이미 있으면 건너뜀
    private static func chaRyeroBatgi(_ ls: [String], _ i: Int, _ badeum: Int) {
        guard i < ls.count else {
            if badeum > 0 { Girok.shared.namgi("ms_miri_batgi", ["su": badeum, "modu": ls.count]) }
            return
        }
        let (url, pail) = SoriEngine.msJuso(ls[i])
        if let d = try? Data(contentsOf: pail), d.count > 500 { chaRyeroBatgi(ls, i + 1, badeum); return }
        guard let url = url else { chaRyeroBatgi(ls, i + 1, badeum); return }
        URLSession.shared.dataTask(with: URLRequest(url: url, timeoutInterval: 30)) { d, res, _ in
            var n = badeum
            if (res as? HTTPURLResponse)?.statusCode == 200, let d = d, d.count > 500 { try? d.write(to: pail, options: .atomic); n += 1 }
            DispatchQueue.main.async { chaRyeroBatgi(ls, i + 1, n) }
        }.resume()
    }

    private func daeum() {
        jigeumGeup = nil
        malKkeutTtae = Date()   // 2.136.0
        if jul.isEmpty {
            sesyeonNaerigi(1.0)
            bangsongDoedollim()
            kkeutBoda()
        } else {
            naeboenda()
            // 명령을 듣는 중이라 줄에 세워 둔 말은 나중에 — 기다리던 일은 그대로 둠
        }
    }

    /// 2.8.0 말을 다 마치면 방송 소리를 되돌림
    private func bangsongDoedollim() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            if self.malJung || !self.jul.isEmpty || (self.player?.isPlaying ?? false) { return }
            BangsongEngine.shared.malKkeut()
        }
    }

    // MARK: 알림 소리

    func sori(_ j: SoriJong) {
        if malAnham { return }   // 2.59.0 전화 중에도
        let data: Data
        var gil = 0.3
        switch j {
        case .hwaksin: data = SoriEngine.wav([(880, 0.08)])
        case .gyeonggo: data = SoriEngine.wav([(440, 0.15), (0, 0.08), (440, 0.15)]); gil = 0.4
        case .bujeo(let n):
            let l: [[(Double, Double)]] = [
                [(330, 0.16), (0, 0.06), (330, 0.16), (0, 0.06), (330, 0.16)],        // 낮은 소리 짧게 세 번
                [(880, 0.16), (587, 0.16), (880, 0.16), (587, 0.16)],                  // 높고 낮은 소리 번갈아
                [(294, 0.9)],                                                          // 낮은 소리 길게 한 번
                [(440, 0.15), (0, 0.08), (440, 0.15)],                                 // 짧게 두 번
                [(440, 0.45)]]                                                         // 중간 소리 한 번
            let g = l[max(0, min(4, n))]
            data = SoriEngine.wav(g); gil = g.reduce(0) { $0 + $1.1 }
        case .dochak: data = SoriEngine.wav([(660, 0.12), (0, 0.04), (880, 0.12), (0, 0.04), (1100, 0.22)]); gil = 0.6
        case .deutgi: data = SoriEngine.wav([(660, 0.07), (0, 0.03), (990, 0.1)])
        case .ttaeng: data = SoriEngine.wav([(1320, 0.2)])
        case .dingdong: data = SoriEngine.wav([(1318.5, 0.14), (0, 0.03), (1046.5, 0.3)]); gil = 0.5
        case .jeomOk: data = SoriEngine.wav([(1320, 0.07)]); gil = 0.1
        case .bikyeo: data = SoriEngine.wav([(700, 0.12)]); gil = 0.15
        case .beoseo: data = SoriEngine.wav([(330, 0.2), (0, 0.07), (247, 0.26)]); gil = 0.55
        case .doraom: data = SoriEngine.wav([(880, 0.08), (0, 0.04), (1320, 0.1)]); gil = 0.25
        case .ttingTting: data = SoriEngine.wav([(1568, 0.07), (0, 0.06), (1568, 0.07)]); gil = 0.22
        case .ttaengTtaeng: data = SoriEngine.wav([(784, 0.1), (0, 0.06), (784, 0.1)]); gil = 0.28
        case .josaDan(let d):
            let gyeong: [Double] = [523.25, 587.33, 659.25, 698.46, 783.99, 880.0, 987.77, 1046.5]
            data = SoriEngine.wav([(gyeong[max(0, min(7, d))], 0.12)]); gil = 0.15
        case .josaKkeut: data = SoriEngine.wav([(1046.5, 0.1), (0, 0.03), (1318.5, 0.1), (0, 0.03), (1568.0, 0.25)]); gil = 0.55
        case .naerimAllam: data = SoriEngine.wav([(880, 0.15), (0, 0.05), (1175, 0.15), (0, 0.12), (880, 0.15), (0, 0.05), (1175, 0.25)]); gil = 1.0
        case .tongyeok: data = SoriEngine.wav([(466, 0.25)]); gil = 0.3   // 2.516.11 통역 한 음(라♯/시♭) — 길눈에 없는 높이
        }
        DispatchQueue.main.async {
            // 명령을 듣는 동안에는 걷는 안내의 작은 소리를 내지 않음(마이크를 지킴) — 경고와 말로 하기 소리는 냄
            var buj = false; if case .bujeo = j { buj = true }
            // 2.516.11 (이사장님 12-28 0시 15분) 통역 중에는 통역 소리와 위험·벗어남·도착·내리기 알림만 — 띵·딩동·확신음 같은 다른 소리는 내지 않음
            if Tongyeok.shared.dolda && !buj && ![SoriJong.tongyeok, .gyeonggo, .beoseo, .doraom, .ttingTting, .ttaengTtaeng, .dochak, .naerimAllam].contains(j) { return }
            if self.myeongryeongDeutneunJung && !buj && j != .gyeonggo && j != .deutgi && j != .ttaeng && j != .dingdong && j != .naerimAllam { return }
            // 2.12.0 짧은 확신음은 하이 길눈 듣기를 닫지 않고, 듣는 중이면 소리 자리도 건드리지 않음
            var jjalbeun = (j == .jeomOk || j == .bikyeo || j == .hwaksin || j == .ttingTting || j == .ttaengTtaeng)
            // 2.504.0 (261213-I117, 이사장님 20시 48분 「지금의 음향소리 볼륨을 반으로」) 찾기·기다림 음은 다른 소리의 절반(0.8 → 0.4)
            var jjalbeunBol: Float = 0.8
            if case .josaDan = j { jjalbeunBol = 0.4 }
            if case .josaDan = j { jjalbeun = true }   // 2.504.0 (261213-I110) 찾기 진행 음향도 짧은 소리 — 듣기(「그만」)를 닫지 않음
            let deutneun = jjalbeun && MalDeutgi.shared.dolgoItda
            if j != .deutgi && j != .ttaeng && j != .dingdong && !jjalbeun { self.hanunMal = ""; self.malSijakHook?() }
            if deutneun {
                self.player = try? AVAudioPlayer(data: data)
                self.player?.volume = jjalbeunBol
                self.player?.play()
                // 2.12.6 짧은 소리가 끝나면 기다리던 일(하이 길눈 다시 열기 등)을 꼭 이어 줌 — 빠져서 30초 넘게 귀가 닫히던 것
                let gil = self.player?.duration ?? 0.3
                DispatchQueue.main.asyncAfter(deadline: .now() + gil + 0.1) { self.kkeutBoda() }
                return
            }
            self.naerigiJakeop?.cancel()
            self.sesyeonKyeogi()
            BangsongEngine.shared.malSijak((j == .gyeonggo || buj) ? .gyeonggo : .annae)
            self.bujeoJung = buj
            if j == .dingdong { self.bujeoBeon += 1 }   // 부르시면 부저 뒤에 붙일 말도 거둠
            self.player = try? AVAudioPlayer(data: data)
            self.player?.volume = jjalbeunBol
            self.player?.play()
            if !self.malJung && self.jul.isEmpty { self.sesyeonNaerigi(1.5) }
            DispatchQueue.main.asyncAfter(deadline: .now() + gil + 0.1) { self.kkeutBoda(); self.bangsongDoedollim() }
        }
    }

    // MARK: 소리 설정(세션)

    /// 말할 때만 다른 소리를 낮추고 켬
    private func sesyeonKyeogi() {
        MeomchumJikim.jaguk("소리 세션 켜기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        // 2.12.1 하이 길눈 마이크가 열려 있으면 소리 자리를 바꾸지 않음(바꾸면 마이크가 멎고, 잠긴 폰에서는 다시 못 엶)
        if MalDeutgi.shared.dolgoItda && AVAudioSession.sharedInstance().category == .playAndRecord {
            try? AVAudioSession.sharedInstance().setActive(true)
            return
        }
        // 2.6.0 안내 중 이어폰 단추를 받을 때는 소리 자리를 섞지 않고 그대로 쥠
        if RemoteDanchu.shared.kyeojim { RemoteDanchu.shared.sesyeonJapgi(); return }
        // 2.8.0 길눈 방송(음악·라디오·TV·기사)이 소리 자리를 쥐고 있으면 그대로 두고 방송 소리만 줄임
        if BangsongEngine.shared.itda {
            let s0 = AVAudioSession.sharedInstance()
            if s0.category != .playback && s0.category != .playAndRecord { BangsongEngine.shared.sesyeonJapgi() } else { try? s0.setActive(true) }
            return
        }
        let s = AVAudioSession.sharedInstance()
        do {
            SoriGirok.nuga = "annae_mal"   // 2.126.0 소리 방식을 누가 바꿨는지 기록
            try s.setCategory(.playback, mode: .voicePrompt,
                              options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
            try s.setActive(true)
        } catch {
            let code = (error as NSError).code
            Girok.shared.namgi("sori_oryu", ["dan": "kyeogi", "code": code])
            // 2.124.0 (261102 이사장님 「1」 2번) 제기동 센터 앞에서 2분 동안 스무 번 「다른 소리를 끊고 낼 수 없다」(!int)로 막혔음
            //   — 다른 소리를 낮추지 않고 섞어서라도 다시 잡고, 그래도 안 되면 진동으로 알림
            do {
                SoriGirok.nuga = "annae_mal"   // 2.126.0 소리 방식을 누가 바꿨는지 기록
                try s.setCategory(.playback, mode: .voicePrompt, options: [.mixWithOthers])
                try s.setActive(true)
                Girok.shared.namgi("sori_seokgi", ["code": code])
            } catch {
                Girok.shared.namgi("sori_oryu", ["dan": "kyeogi_seokgi", "code": (error as NSError).code])
                Jindong.hagi("short")
            }
        }
    }

    /// 2.514.0 영상통화를 거는 음악이 소리 자리를 쥠·놓음
    func eumakJari() { naerigiJakeop?.cancel(); sesyeonKyeogi() }
    func eumakKkeut() { sesyeonNaerigi(1.5) }

    /// 다 말하고 나면 다른 소리를 되돌려 줌
    private func sesyeonNaerigi(_ dwi: Double) {
        MeomchumJikim.jaguk("소리 세션 내리기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        let w = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            if self.malJung || !self.jul.isEmpty || (self.player?.isPlaying ?? false) { return }
            if self.deutgiKyeojim || self.myeongryeongDeutneunJung || MalDeutgi.shared.dolgoItda { return }   // 말로 하기가 이어서 씀(2.12.1 마이크가 열려 있으면 그대로)
            if RemoteDanchu.shared.kyeojim { return }   // 이어폰 단추를 받는 중
            if GeoneunEumak.shared.nagoItda { return }   // 2.514.0
            if BangsongEngine.shared.itda { return }     // 2.8.0 길눈 방송이 소리 자리를 씀
            do {
                try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            } catch {
                Girok.shared.namgi("sori_oryu", ["dan": "naerigi", "code": (error as NSError).code])
            }
        }
        naerigiJakeop = w
        DispatchQueue.main.asyncAfter(deadline: .now() + dwi, execute: w)
    }

    // MARK: 2.96.0 (261017-I50, 이사장님 승인 2026-10-17) 막힘 풀기
    // KTX에서 김천을 지난 뒤 안내가 한 마디도 나오지 않던 일 — 선희 목소리로 말하는 중에 다른 소리가 소리 자리를 가져가자
    // 말이 끝났다는 신호가 오지 않아 「아직 말하는 중」으로 남고, 뒤의 말이 모두 줄에서 멈춰 있었음.

    /// 소리 자리를 빼앗기면 하던 말을 멈추고 줄 맨 앞에 다시 세움(돌려받으면 처음부터 다시 말함)
    private func kkeunginMalDollyeonoki() {
        guard malJung else { return }
        let t = majimak
        let g = jigeumGeup ?? .annae
        if msJung {
            msBeon += 1
            msPlayer?.stop()
            msPlayer = nil
            msJung = false
        }
        synthDaegi = false
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        if !t.isEmpty, !t.hasPrefix("앞 안내. ") { jul.insert(Mal(t: t, geup: g, gal: jigeumGal), at: 0) }
        jigeumGeup = nil
    }

    /// 5초마다 — ① 빼앗긴 지 8초가 지나도 돌려받았다는 알림이 없으면 스스로 다시 잡음 ② 말 하나가 너무 오래 끝나지 않으면 끊고 다음 말로
    private func makhimPulgi() {
        MeomchumJikim.jaguk("소리 막힘 풀기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        let now = Date()
        if meomchum, !malAnham, now.timeIntervalSince(meomchumTtae) > 8, !jul.isEmpty {
            do {
                try AVAudioSession.sharedInstance().setActive(true)
                meomchum = false
                SoriGwanri.shared.meomchumKkeut("seuseuro")   // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21)
                naeboenda()
            } catch {
                meomchumTtae = now   // 아직 못 잡으면 8초 뒤 다시
            }
            return
        }
        guard malJung else { return }
        // 말 한 자에 0.25초쯤, 받는 시간 10초를 더 넉넉히 — 이보다 오래면 막힌 것으로 봄
        let hando = 15.0 + Double(malGilyi) * 0.25
        if now.timeIntervalSince(malSijakTtae) > hando {
            Girok.shared.namgi("sori_makhim_pulgi", ["ms": msJung, "geulja": malGilyi])
            if msJung {
                msBeon += 1
                msPlayer?.stop()
                msPlayer = nil
                msJung = false
                daeum()
            } else {
                synth.stopSpeaking(at: .immediate)   // didCancel 에서 다음 말로
            }
        }
    }

    @objc private func kkeunkim(_ n: Notification) {
        guard let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let ty = AVAudioSession.InterruptionType(rawValue: v) else { return }
        DispatchQueue.main.async {
            if ty == .began {
                // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 이미 멈춘 중에 또 온 알림은 새 멈춤으로 세지 않음 — 한 번 멈춘 것이 두세 번으로 세어지던 일
                let saeMeomchum = !self.meomchum
                self.meomchum = true
                self.meomchumTtae = Date()
                if saeMeomchum { SoriGwanri.shared.meomchumSijakham(SoriGwanri.meomchumIyu(n)) }
                self.kkeunginMalDollyeonoki()   // 2.96.0
            } else {
                self.meomchum = false
                SoriGwanri.shared.meomchumKkeut("kkeut")
                self.naeboenda()
            }
        }
    }

    // MARK: 목소리

    static func hangukMoksori() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == "ko-KR" }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
    }

    static func moksoriIreum(_ v: AVSpeechSynthesisVoice?) -> String {
        guard let v = v else { return "기본 목소리" }
        switch v.quality {
        case .premium: return v.name + " (가장 좋은 음질)"
        case .enhanced: return v.name + " (좋은 음질)"
        default: return v.name
        }
    }

    func moksori() -> AVSpeechSynthesisVoice? {
        let id = Seoljeong.shared.moksoriId
        if !id.isEmpty, let v = AVSpeechSynthesisVoice(identifier: id) { return v }
        return SoriEngine.hangukMoksori().first ?? AVSpeechSynthesisVoice(language: "ko-KR")
    }

    // MARK: 소리 만들기

    /// (높이 Hz, 길이 초) 조각들로 짧은 소리를 그 자리에서 만듭니다. 높이 0 은 쉼.
    static func wav(_ jogak: [(Double, Double)]) -> Data {
        let sr = 22050.0
        var samples: [Int16] = []
        for (f, len) in jogak {
            let n = Int(sr * len)
            for i in 0..<n {
                if f == 0 { samples.append(0); continue }
                let gajangjari = Double(min(i, n - i)) / (sr * 0.01)
                let env = min(1.0, gajangjari)
                let v = sin(2 * Double.pi * f * Double(i) / sr) * 0.5 * env
                samples.append(Int16(v * 32767))
            }
        }
        var d = Data()
        func u32(_ v: UInt32) {
            var x = v.littleEndian
            withUnsafeBytes(of: &x) { d.append(contentsOf: $0) }
        }
        func u16(_ v: UInt16) {
            var x = v.littleEndian
            withUnsafeBytes(of: &x) { d.append(contentsOf: $0) }
        }
        let bytes = UInt32(samples.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + bytes); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1)
        u32(UInt32(sr)); u32(UInt32(sr) * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(bytes)
        for s in samples { u16(UInt16(bitPattern: s)) }
        return d
    }
}
