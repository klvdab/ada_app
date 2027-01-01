// 말 듣기 — 아이폰 자체 받아쓰기를 폰 안에서 씁니다(돈이 들지 않고, 통신이 끊겨도 됨).
// 두 가지로 듣습니다.
//   명령 듣기: 말로 하기 단추나 "하이 길눈" 뒤에 한 번 — 말이 멈추면 곧 끝내고 알아들은 말들을 넘김
//   부름 듣기: "하이 길눈"을 기다리며 계속 — 음악을 막지 않고(섞어 틀기), 길눈이 말하는 동안에는 쉼
// 이어폰(블루투스·유선)의 마이크가 붙어 있으면 그 마이크로 듣습니다.
// 2.12.1 (빌드 260929-1, 이사장님 승인) 마이크를 한 번 열면 닫지 않고 알아듣기만 쉬었다가 새로 엽니다.
//   폰이 잠기면 아이폰이 마이크를 새로 여는 것을 막아 하이 길눈이 멈추던 것(9/29 기록: 잠긴 채 세 번 실패)을 고침.
//   마이크를 아주 닫는 것은 meomchugi() 하나뿐 — 하이 길눈을 끌 때, 영상통화, 전화, 이어폰을 바꿀 때.
// 2.12.2 (빌드 260929-2, 이사장님 승인 1) 걸러 듣기 — 폰이 내는 소리(방송·안내 말)를 마이크 소리에서 빼고 사람 목소리를 들음(통화 때 쓰는 아이폰 기능).
//   라디오가 나오는 동안 하이 길눈을 못 알아듣던 것(9/29 12시 5분 뒤 기록)을 고침. 부름을 들으면 다른 앱 소리를 크게 낮춤.
// 2.12.3 (빌드 260929-3, 이사장님 승인 1) 걸러 듣기와 소리 낮추기를 뺌 — 아이폰이 스피커 소리를 통화처럼 줄이고
//   길눈 대답("네")까지 낮춰 들리지 않았음. 소리 크기는 2.12.1처럼 그대로. 걸러 듣기는 길눈 소리를 같은 통로로 내는 방법을 따로 연구함.
// 2.12.4 (빌드 260929-4, 이사장님 승인 1) 마이크 살피기 — 켜져 있는데 10초 넘게 소리가 안 들어오면 닫았다 다시 엶(기록 maik_meomchum)
// 2.12.5 (빌드 260929-5) 명령 받아쓰기에 가까운 역·즐겨찾기 이름을 미리 알림, 되물은 뒤 10초 기다림, "하이길"까지만 들려도 알아들음
// 2.30.0 (빌드 261001-10, 대표님 승인 1) 귀를 하나로 — 새 알아듣기 부품이 하이 길눈을 알아들으면 그 귀를 끄지 않고 그대로 명령을 들음.
//   10월 1일 새벽 기록: 딩동 뒤 귀를 끄고 새 귀를 여는 데서 열 번 모두 명령 글자 0. 이제 귀를 넘기지 않음.
//   길눈이 「네」를 말하는 동안은 귀를 잠시 닫고(소리 조각을 넘기지 않음), 다 말한 뒤 엶. 받아 적은 말에서 하이 길눈 앞부분은 떼어 냄.
//   모든 소리 멈춤 뒤 0.4초 안에 마이크 소리가 안 들어오면 곧바로 마이크만 다시 엶(귀는 그대로). 소리 자리가 바뀌어 마이크가 멎어도 귀는 그대로.
// 2.31.0 (빌드 261001-12, 대표님 승인) 빠르게 — 10월 1일 낮 기록에서 귀를 하나로 이은 명령 듣기가 마이크 소리는 받는데(소리 조각 60) 글자를 한 번도 내지 못했고,
//   새로 연 옛 받아쓰기는 바로 알아들었음. 그래서 하이 길눈 부르기는 새 부품으로 듣고, 명령은 옛 받아쓰기로 곧바로 듣게 함(귀를 하나로는 꺼 둠, gwiHana).
//   말이 멈춘 것을 알아채는 기다림 1초 → 0.8초.
// 2.66.0 (빌드 261013-I20, 이사장님 승인 2026-10-13 「그래」) 말을 못 알아듣는 일 — 10월 12~13일 아홉 번 모두 마이크에는 소리가 들어오는데(소리 조각 53~100)
//   글자를 하나도 못 받았고, 네 번은 전화를 끊고 20초 안에 두 번씩 잇달아 실패. 그래서
//   ① 전화가 끝나면 알아듣는 엔진(마이크 엔진·받아쓰기)을 다음 듣기 때 새로 세움
//   ② 들어오는 소리 크기를 살펴, 말소리가 1.5초 넘게 들어왔는데 글자가 하나도 없으면 막힌 것으로 보고
//      엔진을 새로 세워 「다시 한번 말씀해 주세요」로 한 번 더 들음
//      (2.67.0 바로잡음: 처음에는 3초 만에 끊었으나 시끄러운 곳에서 말씀 전에 끊겨, 듣는 시간은 다 기다린 뒤에 판단함)
//   ③ 기록(maik_makhim)에 들어온 소리 크기(keugi, 데시벨)와 말소리 길이(malcho, 초)를 남김
// 나중에 다른 받아쓰기(애저 등)로 바꿀 때는 이 파일만 바꿔 끼우면 됩니다.
import Foundation
import Speech
import AVFoundation
import UIKit   // 2.12.6 앱이 뒤에 있는지 보려고

final class MalDeutgi: NSObject {
    static let shared = MalDeutgi()

    enum Bangsik { case myeongryeong, bureum }

    /// 2.66.0 막혔을 때 새로 세우려고 var
    private var recog = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
    /// 2.64.0 (261011-I18) 마이크 길이 비어 있으면(소리 자리가 재생 전용이던 때 만들어진 엔진) 새 엔진으로 바꿔 끼우려고 var
    private var engine = AVAudioEngine()
    private var req: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var beon = 0
    private(set) var bangsik: Bangsik = .myeongryeong
    /// 마이크가 열려 있음(알아듣는 중이거나, 길눈이 말하는 동안 잠시 쉬는 중)
    var dolgoItda: Bool { engine.isRunning }
    /// 지금 알아듣는 중
    private(set) var aradeutneun = false
    /// 2.12.2 걸러 듣기(폰이 내는 소리를 빼고 들음)로 마이크가 열려 있음
    var georeunda: Bool { engine.isRunning && engine.inputNode.isVoiceProcessingEnabled }

    // 마이크 소리를 지금의 알아듣기에 넘기는 자리 — 소리 줄(오디오 스레드)과 함께 쓰므로 잠금
    private let jamgeum = NSLock()
    private var _tapReq: SFSpeechAudioBufferRecognitionRequest?
    /// 2.515.0 빌드 5 귀를 갈아 끼우는 1.5초 동안 옛 귀에도 소리를 넣음
    private var _tapReqYet: SFSpeechAudioBufferRecognitionRequest?
    private var tapReq: SFSpeechAudioBufferRecognitionRequest? {
        get { jamgeum.lock(); defer { jamgeum.unlock() }; return _tapReq }
        set { jamgeum.lock(); _tapReq = newValue; _qAngyeong = nil; jamgeum.unlock() }
    }
    // 2.12.4 마이크에서 소리 조각이 들어온 수 — 멎었는지 살피려고
    private var _beopeoSu = 0
    private var jijeomSu = -1
    private var salpigiSigye: Timer?
    /// 2.27.0 새 알아듣기 부품에 소리 조각을 넘기는 자리
    private var _saeGeup: ((AVAudioPCMBuffer) -> Void)?
    /// 2.30.0 귀 닫음 — 길눈이 「네」를 말하는 동안 새 부품에 소리 조각을 넘기지 않음(마이크는 그대로)
    private var _gwiDatim = false
    // 2.66.0 소리 크기 — 귀가 열려 있는 동안 들어온 가장 큰 소리(0~1)와 말소리 크기를 넘은 길이(초)
    private var _choedae: Float = 0
    /// 2.515.0 빌드 5 (261222-I141) 부름 빠르기 재기 — 부름을 기다리는 동안 말소리가 마지막으로 들린 때(초, 폰 시계)
    private var _malKkeutT: Double = 0
    /// 2.515.0 빌드 5 부름말 녹음(BureumNokeum) 중 — 「하이 길눈」을 들어도 부르지 않음
    static var nokeumJung = false
    private var _malCho: Double = 0
    private var _gwiKeugi: Float = 0, _gwiCho: Double = 0   // 2.516.6 50초마다 귀에 든 가장 큰 소리와 말소리 길이 — 못 듣는 까닭을 알려고
    /// 2.505.0 (261218) 점지도 앱이 걷는 동안 하는 말을 모두 녹음할 때 — 들어오는 소리 조각을 함께 받음(소리 줄에서 부름)
    private var _nokeumBatgi: ((AVAudioPCMBuffer) -> Void)?
    var nokeumBatgi: ((AVAudioPCMBuffer) -> Void)? {
        get { jamgeum.lock(); defer { jamgeum.unlock() }; return _nokeumBatgi }
        set { jamgeum.lock(); _nokeumBatgi = newValue; jamgeum.unlock() }
    }
    /// 2.505.0 알아듣기 없이 마이크만 엶(녹음용)
    func maikManYeolgi() -> Bool { maikYeolgi(.myeongryeong) }
    /// 2.515.0 빌드 5 말소리가 마지막으로 들린 뒤 지난 밀리초(3초 넘으면 nil) — 감지기 기록용
    func malKkeutMs() -> Int? {
        jamgeum.lock(); let mk = _malKkeutT; jamgeum.unlock()
        let ms = (CACurrentMediaTime() - mk) * 1000
        return mk > 0 && ms >= 0 && ms < 3000 ? Int(ms) : nil
    }
    // 2.516.6 (261226, 이사장님 18시 45분 「호출어 안 되는 건 진짜 머리 아프다」) 안경을 쓰고 계셔도 부름은 폰 마이크로 듣고 있었음(폰이 주머니나 가방에 있으면 못 들음)
    //   → 안경 영상과 함께 오는 안경 마이크 소리를 귀에 넣음. 이 길은 아이폰 소리 자리와 따로라, 길눈이 뒤에 있어 마이크가 막혀도 들림
    private var _angyeongT: Double = 0
    /// 명령을 받아쓰는 이번 듣기가 안경 소리로 시작했는가 — 한 번 듣는 동안에는 한 마이크만(소리 모양이 섞이면 받아쓰기가 막힘)
    private var _qAngyeong: Bool?
    /// 안경 마이크 소리가 들어오고 있음(2초 안)
    var angyeongDeulli: Bool { jamgeum.lock(); defer { jamgeum.unlock() }; return CACurrentMediaTime() - _angyeongT < 2 }
    func angyeongSori(_ buf: AVAudioPCMBuffer) {
        jamgeum.lock(); let cheot = CACurrentMediaTime() - _angyeongT > 2; _angyeongT = CACurrentMediaTime(); jamgeum.unlock()
        tapBatgi(buf, angyeong: true)
        if cheot {
            let hz = Int(buf.format.sampleRate)
            DispatchQueue.main.async { Girok.shared.namgi("angyeong_gwi", ["hz": hz]); MalHagi.shared.angyeongGwiYeollim() }
        }
    }

    private func tapBatgi(_ buf: AVAudioPCMBuffer, angyeong: Bool = false) {
        var rms: Float = 0
        if let ch = buf.int16ChannelData, buf.frameLength > 0 {
            let n = Int(buf.frameLength), st = max(1, buf.stride)
            var hap: Float = 0
            var i = 0
            while i < n { let v = Float(ch[0][i * st]) / 32768; hap += v * v; i += 2 }
            rms = (hap / Float((n + 1) / 2)).squareRoot()
        }
        if let ch = buf.floatChannelData, buf.frameLength > 0 {
            let n = Int(buf.frameLength)
            var hap: Float = 0
            let p = ch[0]
            var i = 0
            while i < n { let v = p[i]; hap += v * v; i += 2 }
            rms = (hap / Float((n + 1) / 2)).squareRoot()
        }
        let cho = buf.format.sampleRate > 0 ? Double(buf.frameLength) / buf.format.sampleRate : 0
        jamgeum.lock()
        _beopeoSu &+= 1
        let q = _tapReq
        let qYet = _tapReqYet
        let nb = _nokeumBatgi
        // 안경 소리가 들어오는 동안 새 귀에는 안경 소리만(두 마이크가 섞이지 않게)
        if q != nil, _qAngyeong == nil { _qAngyeong = angyeong || CACurrentMediaTime() - _angyeongT < 1 }
        let qMat = _qAngyeong == angyeong
        if !angyeong, CACurrentMediaTime() - _angyeongT < 1 {
            jamgeum.unlock(); if qMat { q?.append(buf) }; nb?(buf); return
        }
        let sg = _gwiDatim ? nil : _saeGeup
        if !_gwiDatim && (q != nil || sg != nil) {
            if rms > _choedae { _choedae = rms }
            if rms > MalDeutgi.malKeugi { _malCho += cho; _malKkeutT = CACurrentMediaTime() }
        }
        if rms > _gwiKeugi { _gwiKeugi = rms }
        if rms > MalDeutgi.malKeugi { _gwiCho += cho }
        jamgeum.unlock()
        SihumNokhwa.shared.sori(buf)    // 2.516.19 시험 녹화 중일 때만 담음(할일장 대클 270번)
        BureumGwi.shared.neoki(buf)     // 2.516.19 새 부름말 감지기(할일장 대클 272번) — 폰 마이크와 안경 마이크 모두
        if angyeong { sg?(buf); if qMat { q?.append(buf) }; return }
        if qMat { q?.append(buf) }
        qYet?.append(buf)
        BureumGamji.shared.neoki(buf)   // 2.515.0 빌드 5 길눈 전용 부름말 감지기(지금은 기록만)
        sg?(buf)
        nb?(buf)
    }
    /// 2.27.0 새 알아듣기 부품(iOS 26) — 이번 듣기에 쓰는 것, 잇달아 막힌 수
    private var sae: AnyObject?
    private var saeSilpae = 0
    private var gwiGeulja = 0      // 2.516.6 이번 귀가 알아들은 글자 수(무슨 말인지는 남기지 않음)
    private var saeSseulSuItda: Bool {
        guard Seoljeong.shared.saeDeutgi, saeSilpae < 3 else { return false }
        if #available(iOS 26.0, *) { return SaeDeutgi.junbi }
        return false
    }
    private func beopeoSuIlgi() -> Int { jamgeum.lock(); defer { jamgeum.unlock() }; return _beopeoSu }

    // MARK: 2.66.0 막힘 살피기와 엔진 새로 세우기
    /// 말소리로 치는 크기(약 -36데시벨)
    static let malKeugi: Float = 0.016
    /// 다음 듣기 때 엔진을 새로 세울지 — 전화가 끝났거나 막힘을 보았을 때
    private(set) var saeroSeuel = false
    private var makhimSigye: Timer?
    private var myeongSijakT = Date()
    /// 이번 명령 듣기에 들어온 가장 큰 소리(데시벨, 조용하면 -160)·말소리 길이(초) — 기록용
    private(set) var majimakKeugi: Double = -160
    private(set) var majimakMalCho: Double = 0
    /// 이번 명령 듣기를 막힘으로 끝냈는가 — 기록용
    private(set) var majimakMakhim = false
    private func keugiChoGihwa() { jamgeum.lock(); _choedae = 0; _malCho = 0; jamgeum.unlock() }
    private func keugiIlgi() -> (Double, Double) {
        jamgeum.lock(); defer { jamgeum.unlock() }
        let db = _choedae > 0 ? 20 * log10(Double(_choedae)) : -160
        return ((db * 10).rounded() / 10, (_malCho * 10).rounded() / 10)
    }
    /// 전화가 끝났을 때 — 다음 듣기 때 엔진을 새로 세움
    func jeonhwaKkeut() {
        saeroSeuel = true
        Girok.shared.namgi("maldeutgi_saero", ["kkadak": "jeonhwa"])
    }
    /// 마이크 엔진과 받아쓰기를 새로 세움 — 듣는 중이 아닐 때만
    private func saeroSeugi(_ kkadak: String) {
        MeomchumJikim.jaguk("말 듣기 새로 세우기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        saeroSeuel = false
        let b = bangsik
        swigi()
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        engine = AVAudioEngine()
        recog = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
        // 2.504.0 (261212, 이사장님 승인 「1」) 길눈이 뒤에 있으면 소리 자리를 끄지 않음 — 끄면 아이폰이 다시 열어 주지 않음
        if MalDeutgi.apIda { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        let ok = maikYeolgi(b)
        Girok.shared.namgi("maldeutgi_saero", ["kkadak": kkadak, "ok": ok])
    }
    /// 명령을 듣는 동안 0.5초마다 — 말소리가 1.5초 넘게 들어왔는데 3초가 지나도 글자가 없으면 막힌 것
    private func makhimSalpimSijak() {
        makhimSigye?.invalidate()
        myeongSijakT = Date()
        majimakMakhim = false
        makhimSigye = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] t in
            guard let s = self, s.bangsik == .myeongryeong, s.myeongryeongKkeut != nil else { t.invalidate(); return }
            if s.malHam { t.invalidate(); return }
            guard Date().timeIntervalSince(s.myeongSijakT) >= 3 else { return }
            let (_, malCho) = s.keugiIlgi()
            guard malCho >= 1.5 else { return }
            t.invalidate()
            s.majimakMakhim = true
            s.saeroSeuel = true
            Girok.shared.namgi("maldeutgi_makhim", ["malcho": malCho])
            s.myeongryeongMaechim()
        }
    }

    // MARK: 2.30.0 귀를 하나로
    /// 2.31.0 귀를 하나로 이어 듣기 — 기록상 글자를 내지 못해 꺼 둠(원인을 밝히면 다시 켬)
    static let gwiHana = false
    /// 하이 길눈을 알아들은 새 부품 귀를 끄지 않고 명령 듣기로 이어 쓰는 중
    private(set) var saeIeum = false
    /// 새 부품이 지금까지 받아 적은 말 전부, 명령이 시작되는 자리(글자 수)
    private var saeModu = ""
    private var saeKijun = 0
    /// 명령을 듣는 동안 마이크에서 들어온 소리 조각 수(0이면 마이크가 막힌 것) — 기록용
    private var myeongBeopeo0 = 0
    private(set) var majimakBeopeo = -1
    /// 이번 명령을 새 부품으로 들었나 — 기록용
    var saeSseumJung: Bool { sae != nil }

    /// 귀를 잠시 닫거나 엶 — 마이크는 그대로 열어 둠
    func gwiDatgi(_ on: Bool) {
        jamgeum.lock(); _gwiDatim = on; jamgeum.unlock()
    }

    /// 새 부품이 받아 적은 말에서 명령 부분만 — 하이 길눈 앞부분을 떼어 냄
    private func myeongMal(_ t: String) -> String {
        let ch = Array(t)
        guard ch.count > saeKijun else { return "" }
        // 받아 적은 말이 고쳐져 하이 길눈 꼬리가 기준 뒤로 밀렸을 수 있어, 기준 앞 여섯 글자부터 다시 살핌
        let k0 = max(0, saeKijun - 6)
        let kc = Array(ch[k0...])
        var kkeut = -1
        if !kc.isEmpty {
            for k in 1...min(kc.count, 14) where MalDeutgi.bureumKkeut(String(kc[0..<k])) { kkeut = k; break }   // 2.129.0
        }
        var nam: String
        if kkeut > 0 {
            var k = kkeut
            if k < kc.count, "눈는룬론문운아".contains(kc[k]) { k += 1 }
            nam = k < kc.count ? String(kc[k...]) : ""
        } else {
            nam = String(ch[saeKijun...])
        }
        nam = nam.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
        return nam
    }

    private var alts: [String] = []
    private var malHam = false
    private var jamjamSigye: Timer?
    private var handoSigye: Timer?
    private var myeongryeongKkeut: (([String]) -> Void)?
    private var bureumDeureum: (() -> Void)?
    private var bureumKkeunkim: (() -> Void)?
    private var moreuneunMal = Date.distantPast
    /// 2.12.5 명령을 들을 때 받아쓰기에 미리 알려 줄 말(가까운 역·즐겨찾기)
    var doumMal: [String] = []
    /// 2.26.0 하이 길눈을 들은 뒤 대화가 끝날 때까지 폰의 다른 소리(다른 앱 음악 등)를 멈춤
    private(set) var moduMeomchumJung = false
    /// 마이크를 열어 두어야 함(아주 닫으면 false) — 소리 자리가 바뀌어 멎었을 때만 다시 돌리려고
    private var yeollyeoya = false

    override init() {
        super.init()
        // 다른 소리가 소리 자리를 바꿔 마이크가 멎으면 곧바로 다시 돌림
        // 2.64.0 엔진을 새로 바꿔 끼울 수 있으므로 지금 엔진에서 온 알림인지 보고 받음
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: nil, queue: .main) { [weak self] n in
            guard let self = self, (n.object as AnyObject?) === self.engine else { return }
            self.dasiDollim()
        }
        // 2.27.0 새 알아듣기 부품의 한국어 모델을 미리 준비
        if #available(iOS 26.0, *) { SaeDeutgi.junbiHagi() }
        // 2.12.4 10초마다 마이크가 살아 있는지 살핌
        DispatchQueue.main.async { [weak self] in
            self?.salpigiSigye = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.maikSalpigi() }
        }
    }

    /// 2.504.0 길눈이 앞에 있는가(뒤에 있거나 폰이 잠겼으면 거짓)
    static var apIda: Bool { UIApplication.shared.applicationState == .active }

    // MARK: 허락

    static var heorakItda: Bool {
        SFSpeechRecognizer.authorizationStatus() == .authorized
            && AVAudioSession.sharedInstance().recordPermission == .granted
    }

    static func heorak(_ f: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { s in
            let ok1 = (s == .authorized)
            AVAudioSession.sharedInstance().requestRecordPermission { ok2 in
                DispatchQueue.main.async { f(ok1 && ok2) }
            }
        }
    }

    // MARK: 듣기 시작과 멈춤

    /// 명령 한 번 듣기 — 말이 1초 멈추면 끝, 아무 말이 없으면 6초, 길어도 12초
    func myeongryeong(gidarim: Double = 6, _ kkeut: @escaping ([String]) -> Void) -> Bool {
        // 2.30.0 귀를 하나로 — 하이 길눈을 알아들은 귀로 그대로 명령을 들음
        if saeIeum, sae != nil, engine.isRunning || maikYeolgi(.myeongryeong) {
            jamjamSigye?.invalidate(); jamjamSigye = nil
            handoSigye?.invalidate(); handoSigye = nil
            bangsik = .myeongryeong
            myeongryeongKkeut = kkeut
            alts = []
            malHam = false
            saeKijun = saeModu.count
            keugiChoGihwa()
            myeongBeopeo0 = beopeoSuIlgi()
            majimakBeopeo = -1
            aradeutneun = true
            gwiDatgi(false)
            handoSigye = Timer.scheduledTimer(withTimeInterval: gidarim, repeats: false) { [weak self] _ in
                guard let s = self, !s.malHam else { return }
                s.myeongryeongMaechim()
            }
            return true
        }
        swigi()
        bangsik = .myeongryeong
        // 2.66.0 전화가 끝났거나 지난번에 막혔으면 엔진을 새로 세운 뒤 들음
        if saeroSeuel { saeroSeugi(majimakMakhim ? "makhim" : "jeonhwa_dwi") }
        myeongryeongKkeut = kkeut
        alts = []
        malHam = false
        keugiChoGihwa()
        guard sijak(.myeongryeong) else {
            myeongryeongKkeut = nil
            return false
        }
        myeongBeopeo0 = beopeoSuIlgi()
        majimakBeopeo = -1
        majimakMakhim = false
        // 2.67.0 (261013-I21, 이사장님 승인 2026-10-13) 3초 막힘 판단(makhimSalpimSijak)은 쓰지 않음 — 시끄러운 길·지하철역에서 주변 소리를
        //   말소리로 셈해 말씀하시기도 전에 듣기를 끊던 일(10월 13일 열두 번). 듣는 시간은 다 기다리고, 끝내 글자가 없을 때만 다음에 새로 세움
        handoSigye = Timer.scheduledTimer(withTimeInterval: gidarim, repeats: false) { [weak self] _ in
            guard let s = self, !s.malHam else { return }
            s.myeongryeongMaechim()
        }
        return true
    }

    /// "하이 길눈" 기다리기
    func bureum(deureum: @escaping () -> Void, kkeunkim: @escaping () -> Void) -> Bool {
        swigi()
        bangsik = .bureum
        bureumDeureum = deureum
        bureumKkeunkim = kkeunkim
        guard sijak(.bureum) else { return false }
        // 한 번 듣기가 너무 길어지지 않게 50초마다 알아듣기만 새로 엶(마이크는 그대로)
        handoSigye = Timer.scheduledTimer(withTimeInterval: 50, repeats: false) { [weak self] _ in
            guard let s = self, s.bangsik == .bureum, s.aradeutneun else { return }
            s.gwiGaraKkiugi()   // 2.515.0 빌드 5 틈 없이 갈아 끼움
        }
        return true
    }

    /// 알아듣기만 쉼 — 마이크는 열어 둠(길눈이 말하는 동안, 한 번 듣기를 마쳤을 때)
    func swigi() {
        beon += 1
        jamjamSigye?.invalidate()
        jamjamSigye = nil
        handoSigye?.invalidate()
        handoSigye = nil
        tapReq = nil
        jamgeum.lock(); _saeGeup = nil; _gwiDatim = false; _tapReqYet = nil; jamgeum.unlock()
        saeIeum = false
        saeModu = ""
        saeKijun = 0
        if #available(iOS 26.0, *), let s = sae as? SaeDeutgi { s.kkeut() }
        sae = nil
        task?.cancel()
        task = nil
        req?.endAudio()
        req = nil
        aradeutneun = false
    }

    /// 2.12.2 부름을 들은 동안 다른 소리(다른 앱·방송)를 크게 낮추고, 끝나면 되돌림 — 걸러 듣기일 때만
    func dareunSori(jurim: Bool) {
        guard georeunda else { return }
        if jurim { return }   // 2.12.3 크게 낮추지 않음 — 길눈 대답까지 낮아졌음
        if #available(iOS 17.0, *) {
            engine.inputNode.voiceProcessingOtherAudioDuckingConfiguration =
                AVAudioVoiceProcessingOtherAudioDuckingConfiguration(enableAdvancedDucking: false, duckingLevel: jurim ? .max : .min)
        }
    }

    /// 2.26.0 폰의 모든 소리 멈춤(켬) / 되돌림(끔). 켤 때 다른 앱 소리가 멈추고, 끌 때 앱이 앞에 있으면 다른 앱이 이어 틀게 알림
    /// 2.509.0 (261220) 소리 자리를 끝내 못 잡음 — 대답을 진동과 알림 글로도 알림
    static var soriMakhim = false
    func moduSoriMeomchum(_ on: Bool) {
        MeomchumJikim.jaguk("말 듣기 모든 소리 멈춤")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        guard on != moduMeomchumJung else { return }
        moduMeomchumJung = on
        let s = AVAudioSession.sharedInstance()
        if on {
            guard engine.isRunning, s.category == .playAndRecord else { return }
            var o: AVAudioSession.CategoryOptions = [.defaultToSpeaker, .allowBluetoothA2DP]
            if bangsik != .bureum { o.insert(.allowBluetooth) }
            do {
                let n0 = beopeoSuIlgi()
                SoriGirok.nuga = "maldeutgi"   // 2.126.0 소리 방식을 누가 바꿨는지 기록
                try s.setCategory(.playAndRecord, mode: .default, options: o)
                try s.setActive(true)
                Girok.shared.namgi("modu_meomchum", ["ok": true])
                // 2.30.0 소리 자리를 바꾼 뒤 마이크 소리가 끊겼으면 마이크만 곧바로 다시 엶(귀는 그대로)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                    guard let self = self, self.yeollyeoya, self.beopeoSuIlgi() == n0 else { return }
                    Girok.shared.namgi("maik_makhim", ["dan": "modu_meomchum"])
                    self.engine.stop()
                    self.engine.inputNode.removeTap(onBus: 0)
                    let ok = self.maikYeolgi(self.bangsik)
                    Girok.shared.namgi("maik_dasi", ["ok": ok, "gwi": "geudaero"])
                }
                MalDeutgi.soriMakhim = false
            } catch {
                // 2.509.0 (261220, 이사장님 승인 「그래」) 길눈이 뒤에 있으면 아이폰이 다른 앱 소리를 끊고 들어가는 것을 막음(560557684) — 다른 소리와 함께 나는 방식으로 다시 잡음
                var ok2 = false
                do { try s.setCategory(.playAndRecord, mode: .default, options: o.union(.mixWithOthers)); try s.setActive(true); ok2 = true } catch {}
                MalDeutgi.soriMakhim = !ok2
                Girok.shared.namgi("modu_meomchum", ["ok": false, "code": (error as NSError).code, "hamkke": ok2])
            }
            return
        }
        // 되돌림 — 앱이 앞에 있으면 마이크를 잠깐 닫고 소리 자리를 내놓아 다른 앱이 이어 틀게 함(곧 부름 듣기로 다시 엶)
        if UIApplication.shared.applicationState == .active && engine.isRunning {
            yeollyeoya = false
            swigi()
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
            try? s.setActive(false, options: .notifyOthersOnDeactivation)
            Girok.shared.namgi("modu_doedollim", ["dadeum": true])
        } else if engine.isRunning {
            // 잠긴 폰에서는 마이크를 닫으면 다시 못 여니 섞기로만 되돌림(다른 앱은 멈춘 그대로)
            SoriGirok.nuga = "maldeutgi"   // 2.126.0 소리 방식을 누가 바꿨는지 기록
            try? s.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP, .mixWithOthers])
            Girok.shared.namgi("modu_doedollim", ["dadeum": false])
        }
    }

    /// 2.110.0 (261025-I64, 이사장님 승인 2026-10-25 「1」) 블루투스 마이크에서 소리가 오지 않으면 이 앱을 쓰는 동안 폰 마이크를 먼저 씀(소리는 그대로 이어폰으로)
    static var naejangUseon = false

    /// 2.110.0 소리가 하나도 안 들어온 뒤 — 돌던 마이크를 멈추고 새로 엶. naejang 이면 폰 마이크로 바꿔서
    func maikDasiYeolgi(naejang: Bool) {
        if naejang { MalDeutgi.naejangUseon = true }
        let s = AVAudioSession.sharedInstance()
        Girok.shared.namgi("maik_saero", ["naejang": naejang, "dareunSori": s.isOtherAudioPlaying,
                                          "kategori": s.category.rawValue.replacingOccurrences(of: "AVAudioSessionCategory", with: ""),
                                          "chulryeok": s.currentRoute.outputs.first?.portType.rawValue ?? "", "dolgo": engine.isRunning])
        guard engine.isRunning else { return }
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        let ok = maikYeolgi(bangsik)
        Girok.shared.namgi("maik_dasi", ["ok": ok, "gwi": "bin_beopeo", "ipryeok": SoriGwanri.ipryeokJari()])
    }

    /// 마이크까지 아주 닫음(넘길 것 없이)
    func meomchugi() {
        yeollyeoya = false
        swigi()
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
    }

    // MARK: 속

    private func sesyeon(_ b: Bangsik, seokgi: Bool = false) throws {
        MeomchumJikim.jaguk("말 듣기 소리 세션")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        let s = AVAudioSession.sharedInstance()
        var o: AVAudioSession.CategoryOptions = [.defaultToSpeaker, .allowBluetoothA2DP]
        // 2.12.0 부름을 기다릴 때는 이어폰을 통화 음질(HFP)로 바꾸지 않음 — 음악이 먹먹해지지 않게
        if b != .bureum { o.insert(.allowBluetooth) }
        // 부름을 기다릴 때는 음악을 그대로 두고, 명령을 들을 때만 잠시 낮춤
        // 2.6.0 안내 중 이어폰 단추를 받을 때는 섞지 않음(단추가 길눈으로 오게)
        if !RemoteDanchu.shared.kyeojim { o.insert(b == .bureum ? .mixWithOthers : .duckOthers) }
        // 2.26.0 하이 길눈 대화 중에는 섞지도 낮추지도 않음 — 다른 앱 소리가 멈춤
        if moduMeomchumJung && !seokgi { o.remove(.mixWithOthers); o.remove(.duckOthers) }
        // 2.12.7 폰이 잠겼거나 앱이 뒤에 있을 때 다른 소리를 끊고 들어가지 못하면(!int) 섞어서라도 엶
        if seokgi { o.remove(.duckOthers); o.insert(.mixWithOthers) }
        SoriGirok.nuga = "maldeutgi"   // 2.126.0 소리 방식을 누가 바꿨는지 기록
        try s.setCategory(.playAndRecord, mode: .default, options: o)
        try s.setActive(true)
        // 2.110.0 블루투스 마이크가 소리를 주지 않았으면 폰 마이크를 고름
        if MalDeutgi.naejangUseon, let naejang = s.availableInputs?.first(where: { $0.portType == .builtInMic }) {
            try? s.setPreferredInput(naejang)
        }
    }

    /// 2.515.0 빌드 3 (261221-I136) 마이크에 귀를 댐 — 아이폰이 형식 어긋남으로 예외를 던져도 앱을 끄지 않고 false 와 기록만 남김
    private func tapDalgi(_ inp: AVAudioInputNode, _ fmt: AVAudioFormat, _ dan: String) -> Bool {
        var kkadak: NSString?
        let ok = ObjcJapgi.dollyeo({
            inp.installTap(onBus: 0, bufferSize: 1024, format: fmt) { [weak self] buf, _ in self?.tapBatgi(buf) }
        }, kkadak: &kkadak)
        if !ok {
            let s = AVAudioSession.sharedInstance()
            Girok.shared.namgi("maik_tap_yeoe", ["dan": dan, "kkadak": String((kkadak as String? ?? "").prefix(160)),
                                                "hz": fmt.sampleRate, "ch": Int(fmt.channelCount), "hwHz": s.sampleRate,
                                                "ibryeok": s.currentRoute.inputs.first?.portType.rawValue ?? "-"])
        }
        return ok
    }

    /// 마이크를 엶 — 이미 열려 있으면 그대로 씀
    private func maikYeolgi(_ b: Bangsik) -> Bool {
        MeomchumJikim.jaguk("말 듣기 마이크 열기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        if engine.isRunning && AVAudioSession.sharedInstance().category == .playAndRecord { return true }
        if engine.isRunning { engine.stop() }
        // 2.515.0 빌드 5 (261222-I141, 이사장님 승인 「그래」 — 「하이 길눈·길눈아 반응이 너무 늦다」) 12-22 하루 하이 길눈 귀 열기 실패 105번·「듣지 못함」 178번이
        //   모두 길눈이 뒤에 있을 때였고, 대부분 아이폰이 「다른 소리를 끊고 들어갈 수 없다」(!int)며 거절한 것. 소리 방식이 이미 「듣고 말하기」인데도
        //   부름 기다리기(섞기)와 명령 듣기(낮추기)의 선택을 바꿔 다시 세우려다 뒤에서는 막힌 것 — 뒤에 있을 때는 소리 방식을 건드리지 않고 엔진만 다시 켜 봄
        if !MalDeutgi.apIda, AVAudioSession.sharedInstance().category == .playAndRecord {
            // 2.516.5 (261226 15시, 블루투스 소리 길이 바뀐 바로 뒤 엔진이 멎고 새 엔진은 두 시간 내내 거절됨) 쓰던 엔진을 버리지 않고 먼저 그대로 다시 켜 봄
            if geuEngineKyeogi() {
                Girok.shared.namgi("maik_enginman", ["ok": true, "geu": true, "bangsik": b == .bureum ? "bureum" : "myeongryeong"])
                yeollyeoya = true
                return true
            }
            if enginManKyeogi() {
                Girok.shared.namgi("maik_enginman", ["ok": true, "bangsik": b == .bureum ? "bureum" : "myeongryeong"])
                yeollyeoya = true
                return true
            }
            Girok.shared.namgi("maik_enginman", ["ok": false])
        }
        do {
            try sesyeon(b)
        } catch {
            let code = (error as NSError).code
            Girok.shared.namgi("maldeutgi_mot", ["kkadak": "sesyeon", "code": code])
            // 2.12.7 앱을 켠 직후 마이크가 아홉 번 열리지 못하던 것(9/29 17시 7분) — 다른 소리를 끊지 못한다는 까닭이면 섞어서 한 번 더
            do {
                try sesyeon(b, seokgi: true)
                Girok.shared.namgi("maik_seokgi", ["code": code])
            } catch {
                Girok.shared.namgi("maldeutgi_mot", ["kkadak": "sesyeon_seokgi", "code": (error as NSError).code])
                return false
            }
        }
        // 2.515.0 빌드 3 (261221-I136, 이사장님 승인 「그래」) 소리 길(폰 마이크 ↔ 블루투스·메타 안경 마이크)이 바뀐 뒤 묵은 엔진의
        //   마이크 형식을 그대로 쓰다 installTap 이 예외를 던져 길눈이 꺼지던 일(12-21 21시 20분, 12-06 9시 19분 충돌) — 열 때마다 엔진을 새로 만들어 지금 마이크의 형식을 받음
        engine.inputNode.removeTap(onBus: 0)
        engine = AVAudioEngine()
        var inp = engine.inputNode
        // 2.12.2 걸러 듣기 — 하이 길눈과 "방송 중에도 하이 길눈 듣기"를 켜 두셨을 때
        let geureo = false   // 2.12.3 걸러 듣기를 쓰지 않음(켜져 있던 폰은 여기서 끔)
        if inp.isVoiceProcessingEnabled != geureo {
            do {
                try inp.setVoiceProcessingEnabled(geureo)
            } catch {
                Girok.shared.namgi("maldeutgi_mot", ["kkadak": "georeugi", "code": (error as NSError).code])
            }
        }
        if inp.isVoiceProcessingEnabled {
            if #available(iOS 17.0, *) {
                // 기다리는 동안에는 다른 소리를 되도록 낮추지 않음
                inp.voiceProcessingOtherAudioDuckingConfiguration =
                    AVAudioVoiceProcessingOtherAudioDuckingConfiguration(enableAdvancedDucking: false, duckingLevel: .min)
            }
            _ = engine.mainMixerNode   // 걸러 듣기는 소리 내보내는 길도 함께 있어야 돌아감
        }
        var fmt = inp.outputFormat(forBus: 0)
        // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) KTX 부산역에서 이어폰 단추가 켜진 바로 뒤 말로 하기가 여섯 번 모두 「마이크 없음」으로
        //   실패하던 일 — 이어폰 단추가 소리 자리를 재생 전용으로 잡은 사이에 만들어진 엔진은 마이크 길이 비어 있음(빠르기 0).
        //   그럴 때 엔진을 새로 만들어 마이크 길을 다시 받고, 그래도 비면 소리 자리를 껐다 켜서 한 번 더
        if fmt.sampleRate <= 0 || fmt.channelCount == 0 {
            engine.stop()
            inp.removeTap(onBus: 0)
            engine = AVAudioEngine()
            inp = engine.inputNode
            fmt = inp.inputFormat(forBus: 0)
            if fmt.sampleRate <= 0 || fmt.channelCount == 0 {
                if MalDeutgi.apIda { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }   // 2.504.0 뒤에서는 끄지 않음
                try? sesyeon(b, seokgi: true)
                engine = AVAudioEngine()
                inp = engine.inputNode
                fmt = inp.inputFormat(forBus: 0)
            }
            Girok.shared.namgi("maik_saeengine", ["ok": fmt.sampleRate > 0 && fmt.channelCount > 0])
        }
        guard fmt.sampleRate > 0, fmt.channelCount > 0 else {
            Girok.shared.namgi("maldeutgi_mot", ["kkadak": "mike_eopseum"])
            return false
        }
        inp.removeTap(onBus: 0)
        if !tapDalgi(inp, fmt, "cheot") {
            // 2.515.0 빌드 3 형식이 어긋나면 엔진을 한 번 더 새로 만들어 다시 받은 형식으로
            engine = AVAudioEngine()
            inp = engine.inputNode
            fmt = inp.inputFormat(forBus: 0)
            guard fmt.sampleRate > 0, fmt.channelCount > 0, tapDalgi(inp, fmt, "dasi") else {
                Girok.shared.namgi("maldeutgi_mot", ["kkadak": "tap"])
                return false
            }
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            inp.removeTap(onBus: 0)
            Girok.shared.namgi("maldeutgi_mot", ["kkadak": "engine", "code": (error as NSError).code])
            // 2.502.0 (261207, 이사장님 승인 「1」) 엔진이 서지 못하면 소리 자리를 껐다 켜고 엔진을 새로 만들어 한 번 더 —
            //   (12-07 11시~12시 59분 「하이 길눈」 귀가 27번 모두 열리지 못함, 엔진 오류 2003329396. 묵은 엔진을 그대로 다시 쓰고 있었음)
            // 2.504.0 (261212, 이사장님 승인 「1」) 12-12 19시 14분 전화를 마친 뒤 폰이 잠긴 채 엔진이 한 번 서지 못하자 여기서 소리 자리를 꺼 버려,
            //   그 뒤로는 아이폰이 마이크를 다시 열어 주지 않아(!int) 하이 길눈이 밤까지 쉬던 일 — 길눈이 뒤에 있으면 소리 자리를 켠 채로 엔진만 새로
            if MalDeutgi.apIda { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
            Girok.shared.namgi("maik_saeengine", ["dan": "engine_sijak", "ap": MalDeutgi.apIda])
            guard (try? sesyeon(b, seokgi: true)) != nil else { return false }
            engine = AVAudioEngine()
            let inp2 = engine.inputNode
            let fmt2 = inp2.inputFormat(forBus: 0)
            guard fmt2.sampleRate > 0, fmt2.channelCount > 0 else {
                Girok.shared.namgi("maik_saeengine", ["ok": false, "dan": "engine"])
                return false
            }
            inp2.removeTap(onBus: 0)
            guard tapDalgi(inp2, fmt2, "engine") else {   // 2.515.0 빌드 3 예외를 받아 내고 앱은 그대로
                Girok.shared.namgi("maik_saeengine", ["ok": false, "dan": "tap"])
                return false
            }
            engine.prepare()
            do {
                try engine.start()
                Girok.shared.namgi("maik_saeengine", ["ok": true, "dan": "engine"])
            } catch {
                inp2.removeTap(onBus: 0)
                Girok.shared.namgi("maik_saeengine", ["ok": false, "dan": "engine", "code": (error as NSError).code])
                return false
            }
        }
        yeollyeoya = true
        return true
    }

    /// 2.516.5 쓰던 엔진 그대로 귀만 다시 대고 켬
    private func geuEngineKyeogi() -> Bool {
        let inp = engine.inputNode
        inp.removeTap(onBus: 0)
        let fmt = inp.inputFormat(forBus: 0)
        guard fmt.sampleRate > 0, fmt.channelCount > 0, tapDalgi(inp, fmt, "geu") else { return false }
        engine.prepare()
        do { try engine.start(); return true } catch { inp.removeTap(onBus: 0); return false }
    }

    /// 2.515.0 빌드 5 — 소리 방식(세션)은 그대로 두고 엔진만 새로 세워 마이크에 귀를 댐. 뒤에 있어도 아이폰이 거절하지 않는 길
    private func enginManKyeogi() -> Bool {
        MeomchumJikim.jaguk("말 듣기 엔진만 켜기")   // 2.515.0 빌드 10 멈춤 지킴이 발자국
        engine.inputNode.removeTap(onBus: 0)
        engine = AVAudioEngine()
        let inp = engine.inputNode
        let fmt = inp.inputFormat(forBus: 0)
        guard fmt.sampleRate > 0, fmt.channelCount > 0 else { return false }
        inp.removeTap(onBus: 0)
        guard tapDalgi(inp, fmt, "enginman") else { return false }
        engine.prepare()
        do { try engine.start() } catch {
            inp.removeTap(onBus: 0)
            Girok.shared.namgi("maldeutgi_mot", ["kkadak": "enginman", "code": (error as NSError).code])
            return false
        }
        return true
    }

    /// 2.12.4 마이크가 켜진 것으로 되어 있는데 소리가 들어오지 않으면 닫았다 다시 엶
    private func maikSalpigi() {
        guard yeollyeoya, engine.isRunning else { jijeomSu = -1; return }
        let n = beopeoSuIlgi()
        if n == jijeomSu {
            Girok.shared.namgi("maik_meomchum", ["bangsik": bangsik == .bureum ? "bureum" : "myeongryeong", "aradeut": aradeutneun])
            // 2.12.6 폰이 잠겨 앱이 뒤에 있으면 마이크를 끄지 않음 — 아이폰은 잠긴 채로는 다시 열어 주지 않아 아예 못 듣게 되던 것
            if UIApplication.shared.applicationState != .active {
                jijeomSu = -1
                return
            }
            engine.stop()
            jijeomSu = -1
            dasiDollim()
            return
        }
        jijeomSu = n
    }

    /// 소리 자리가 바뀌어 마이크가 멎었을 때 — 듣던 대로 다시 돌림
    private func dasiDollim() {
        guard yeollyeoya, !engine.isRunning else { return }
        // 2.30.0 새 부품 귀는 마이크와 따로 돌므로 끄지 않고 마이크만 다시 엶
        if sae != nil {
            engine.inputNode.removeTap(onBus: 0)
            if maikYeolgi(bangsik) {
                Girok.shared.namgi("maik_dasi", ["ok": true, "gwi": "geudaero"])
                return
            }
            if angyeongDeulli { return }   // 2.516.6 안경 마이크로 이어 들음
        }
        let b = bangsik
        let dd = aradeutneun
        swigi()
        engine.inputNode.removeTap(onBus: 0)
        let ok = maikYeolgi(b)
        Girok.shared.namgi("maik_dasi", ["ok": ok])
        guard ok else {
            Girok.shared.namgi("maldeutgi_mot", ["kkadak": "dasi_dollim"])
            if b == .bureum { bureumKkeunkim?() } else { myeongryeongMaechim() }
            return
        }
        if dd { if b == .bureum { bureumKkeunkim?() } else { myeongryeongMaechim() } }
    }

    private func sijak(_ b: Bangsik) -> Bool {
        // 2.516.5 (261226 하루 기록) 전용 감지기가 2683번 울렸는데 진짜 부르신 8번에는 한 번도 울리지 않음 — 쓸모가 없어 다시 기를 때까지 끔(전지 아낌)
        if GineungPan.shared.gapEo("bureum_gwi", 1) >= 1 { BureumGwi.shared.junbiHagi() }   // 2.516.19 새 부름말 감지기 — 처음 한 번 읽고 스스로 대조(서버에서 끌 수 있음)
        if GineungPan.shared.gapEo("bureum_gamji", 0) >= 1 { BureumGamji.shared.junbiHagi() }   // 2.515.0 빌드 5 처음 한 번 감지기를 읽고 스스로 대조
        // 2.27.0 새 알아듣기 부품 — 준비된 iOS 26 폰에서
        // 2.31.0 새 부품은 하이 길눈 부르기에만 씀 — 명령은 옛 받아쓰기가 곧바로 알아들음(10월 1일 기록)
        if b == .bureum, saeSseulSuItda, MalDeutgi.heorakItda {
            guard maikYeolgi(b) || angyeongDeulli else { return false }   // 2.516.6 폰 마이크가 막혀도 안경 마이크가 들어오면 엶
            if #available(iOS 26.0, *) {
                beon += 1
                let s = saeMandeulgi(beon)
                sae = s
                jamgeum.lock(); _saeGeup = { [weak s] buf in s?.neoki(buf) }; jamgeum.unlock()
                aradeutneun = true
                return true
            }
        }
        guard MalDeutgi.heorakItda, let r = recog, r.isAvailable else {
            Girok.shared.namgi("maldeutgi_mot", ["kkadak": "heorak_ttoneun_bappeum"])
            return false
        }
        guard maikYeolgi(b) || angyeongDeulli else { return false }
        let q = SFSpeechAudioBufferRecognitionRequest()
        q.shouldReportPartialResults = true
        if r.supportsOnDeviceRecognition { q.requiresOnDeviceRecognition = true }
        q.addsPunctuation = false
        // 2.12.1 "하이 길눈"을 바르게 알아듣도록 받아쓰기에 미리 알려 줌
        q.contextualStrings = b == .myeongryeong ? (["하이 길눈", "메타 안경 연결해 줘", "메타 안경 켜 줘", "안경 꺼 줘"] + doumMal) : ["하이 길눈", "길눈아", "길눈"]
        req = q
        tapReq = q
        beon += 1
        let b0 = beon
        task = r.recognitionTask(with: q) { [weak self] res, err in
            let ls: [String] = res.map { Array($0.transcriptions.prefix(3)).map { $0.formattedString } } ?? []
            let final = res?.isFinal ?? false
            let oryu = (err != nil)
            DispatchQueue.main.async { self?.gyeolgwa(b0, ls, final, oryu) }
        }
        aradeutneun = true
        return true
    }

    /// 2.515.0 빌드 5 새 알아듣기 부품 하나를 세움 — 처음 켤 때와 50초마다 갈아 끼울 때 함께 씀
    @available(iOS 26.0, *)
    private func saeMandeulgi(_ b0: Int) -> SaeDeutgi {
        let s = SaeDeutgi()
        s.sijak(ttui: { [weak self] t in
            DispatchQueue.main.async {
                guard let self = self, b0 == self.beon else { return }
                self.saeSilpae = 0
                self.saeModu = t
                if self.bangsik == .bureum { self.gwiGeulja = max(self.gwiGeulja, t.count) }
                // 부름을 기다릴 때는 끝부분만 봄(오래 쌓인 말에 걸리지 않게)
                // 2.30.0 하이 길눈에 이어 듣는 명령은 하이 길눈 뒤의 말만
                let tt = self.bangsik == .bureum ? String(t.suffix(30)) : (self.saeIeum ? self.myeongMal(t) : t)
                self.gyeolgwa(b0, tt.isEmpty ? [] : [tt], false, false)
            }
        }, oryu: { [weak self] in
            DispatchQueue.main.async {
                guard let self = self, b0 == self.beon else { return }
                self.saeSilpae += 1
                Girok.shared.namgi("sae_deutgi", ["oryu": self.saeSilpae])
                self.saeIeum = false   // 2.30.0 막힌 귀는 이어 쓰지 않음
                self.gyeolgwa(b0, [], true, true)
            }
        })
        return s
    }

    /// 2.515.0 빌드 5 (261222-I141, 이사장님 승인 「그래」 — 「하이 길눈 반응이 너무 늦다」) 50초마다 알아듣기를 새로 열 때 틈을 없앰 —
    ///   전에는 귀를 닫고 0.3초 뒤 새로 열어, 그 틈과 새 귀가 깨어나는 동안 하신 「하이 길눈」을 놓쳤음(12-22 하루 511번 갈아 끼움).
    ///   이제는 새 귀를 먼저 열어 1.5초 동안 두 귀에 함께 소리를 넣은 뒤 옛 귀를 닫음. 마이크는 그대로
    private func gwiGaraKkiugi() {
        guard bangsik == .bureum, aradeutneun else { return }
        if #available(iOS 26.0, *), let yet = sae as? SaeDeutgi {
            beon += 1
            let s2 = saeMandeulgi(beon)
            sae = s2
            saeModu = ""
            jamgeum.lock(); _saeGeup = { [weak yet, weak s2] buf in yet?.neoki(buf); s2?.neoki(buf) }; jamgeum.unlock()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self, weak s2] in
                guard let self = self else { yet.kkeut(); return }
                self.jamgeum.lock()
                if self.sae === s2 { self._saeGeup = { [weak s2] buf in s2?.neoki(buf) } }
                self.jamgeum.unlock()
                yet.kkeut()
            }
        } else if let r = recog, r.isAvailable, let yetReq = req {
            let yetTask = task
            let q = SFSpeechAudioBufferRecognitionRequest()
            q.shouldReportPartialResults = true
            if r.supportsOnDeviceRecognition { q.requiresOnDeviceRecognition = true }
            q.addsPunctuation = false
            q.contextualStrings = ["하이 길눈", "길눈아", "길눈"]
            beon += 1
            let b0 = beon
            req = q
            task = r.recognitionTask(with: q) { [weak self] res, err in
                let ls: [String] = res.map { Array($0.transcriptions.prefix(3)).map { $0.formattedString } } ?? []
                let final = res?.isFinal ?? false
                let oryu = (err != nil)
                DispatchQueue.main.async { self?.gyeolgwa(b0, ls, final, oryu) }
            }
            jamgeum.lock(); _tapReqYet = yetReq; _tapReq = q; _qAngyeong = nil; jamgeum.unlock()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                if let self = self { self.jamgeum.lock(); if self._tapReqYet === yetReq { self._tapReqYet = nil }; self.jamgeum.unlock() }
                yetReq.endAudio()
                yetTask?.cancel()
            }
        } else {
            swigi()
            bureumKkeunkim?()
            return
        }
        jamgeum.lock(); let kg = _gwiKeugi, gc = _gwiCho; _gwiKeugi = 0; _gwiCho = 0; jamgeum.unlock()
        Girok.shared.namgi("gwi_garakkium", ["sae": sae != nil, "db": kg > 0 ? Int(20 * log10(Double(kg))) : -160, "malcho": (gc * 10).rounded() / 10, "angyeong": angyeongDeulli, "geulja": gwiGeulja])
        gwiGeulja = 0
        handoSigye?.invalidate()
        handoSigye = Timer.scheduledTimer(withTimeInterval: 50, repeats: false) { [weak self] _ in self?.gwiGaraKkiugi() }
    }

    private func gyeolgwa(_ b0: Int, _ ls: [String], _ final: Bool, _ oryu: Bool) {
        guard b0 == beon else { return }
        // 2.30.0 하이 길눈을 알아듣고 「네」를 말하는 동안 — 명령 듣기를 열 때까지 기다림
        if saeIeum && myeongryeongKkeut == nil {
            if oryu { swigi() }
            return
        }
        if bangsik == .bureum {
            // 2.12.2 길눈이 제 입으로 "길눈"을 말하는 중이면 부름으로 치지 않음
            // 2.136.0 (261125) 길눈이 말하는 동안에도 부름을 들으므로 「하이」가 든 제 말과 막 마친 말(1.5초)도 거름
            let jegaMalham = SoriEngine.shared.jegaBureumMal
            // 2.129.0 (261120-I83, 이사장님 승인 2026-11-20 「1」) 쉼 뒤 새로 시작한 말(말머리)을 봄 — 「길눈아」·「길눈」은 말머리에서만
            let u = malMeori(b0, MalSajeon.ttuk(sae != nil ? saeModu : (ls.first ?? "")))
            // 2.138.0 (261125, 이사장님 「길눈아·하이 길눈이 아직 잘 먹히지 않는다」 — 18시 36분~53분 라디오가 나오는 동안 「하이에」·「하이에나」·「하이힐」·「아이디」·「아이거」로 들려 다섯 번 놓침)
            //   방송이 나오는 중에 말머리가 「하이」·「헤이」·「아이」·「길눈」으로 들리기 시작하면 곧바로 방송을 10퍼센트로 줄여, 뒤따르는 부름말이 라디오에 묻히지 않게 함
            if !jegaMalham, BangsongEngine.shared.itda {
                let m = u.isEmpty ? MalSajeon.ttuk(ls.first ?? "") : u
                if m.count <= 4, ["하이", "헤이", "아이", "길눈", "기룬", "길누"].contains(where: { m.hasPrefix($0) }) {
                    BangsongEngine.shared.jamkkanJurim(4, "hai_meori")
                }
            }
            // 2.516.3 (261225, 이사장님 11시 39분) 길눈이 말하는 중에 부름 앞소리(하이·헤이·길눈)가 말머리에 들리면 하던 말을 잠깐 멈춰 귀를 비움
            if !jegaMalham, !final {
                let m = u.isEmpty ? MalSajeon.ttuk(ls.first ?? "") : u
                if m.count <= 4, ["하이", "헤이", "길눈", "기룬", "길누"].contains(where: { m.hasPrefix($0) }) { SoriEngine.shared.jamkkanSumJugigi(1.5) }
            }
            var kind: String? = nil
            if ls.contains(where: { MalDeutgi.haiMal($0) }) { kind = "hai" } else if let k = MalDeutgi.meoriMal(u) { kind = k }
            // 2.504.0 (261212, 이사장님 승인 「1」 — 「길눈아는 거의 못 알아듣는 것 같다」) 「길눈아」를 말 맨 앞이 아니어도 받음 — 막 들린 끝 여덟 글자 안에서
            //   (12-12 하루 「길눈아」로 받은 것 4번, 하이 길눈 8번. 앞말이 붙어 들리면 말머리로 보지 않아 놓쳤음)
            if kind == nil, !jegaMalham, (sae != nil && MalDeutgi.gilnunaKkori(saeModu)) || ls.contains(where: { MalDeutgi.gilnunaKkori($0) }) { kind = "gilnuna_jung" }
            // 2.138.0 라디오에 묻혀 「하이에나」·「하이힐」·「하이에」로 들린 부름 — 말머리에서만(라디오 말 가운데 섞인 것은 받지 않음)
            if kind == nil, !jegaMalham, ["하이에나", "하이힐", "하이에", "헤이에"].contains(where: { u.hasPrefix($0) }), u.count <= 5 { kind = "hai" }
            // 2.139.0 (261125 20시 48분 시험 — 라디오 중 「아이클」·「하이클론」·「아이론」으로 들려 세 번 놓침)
            //   라디오가 나오는 동안에만, 말머리가 「하이」·「아이」·「헤이」 + ㄱ·ㅋ·ㄴ·ㄹ로 시작하는 한두 글자(길·클·론·니 …)면 부름으로 받음.
            //   아이고·아이구처럼 흔한 말은 뺌
            if kind == nil, !jegaMalham, (BangsongEngine.shared.itda || angyeongDeulli), MalDeutgi.radioBureum(u) { kind = "hai" }   // 2.516.6 입 바로 옆 안경 마이크로 들을 때도
            if !jegaMalham, kind == nil, MalDeutgi.gilnunHanmadi(u) {
                if final {
                    kind = "gilnun"
                } else {
                    // 「길눈」 한 마디 — 0.7초 동안 뒤에 말(토씨)이 붙지 않으면 부름
                    swimSigye?.invalidate()
                    let f0 = meoriJigeum
                    swimSigye = Timer.scheduledTimer(withTimeInterval: 0.7, repeats: false) { [weak self] _ in
                        guard let s = self, b0 == s.beon, s.bangsik == .bureum, s.meoriJigeum == f0 else { return }
                        s.bureumBadeum("gilnun")
                    }
                }
            }
            // 2.516.3 (261225, 이사장님 11시 16분 「하이 길눈을 불렀을 때 대답이 몹시 늦다」·11시 29분 「그래」)
            //   「하이기」·「하이길」 같은 부름 앞소리가 말머리에 들리고 0.5초 동안 말이 더 붙지 않으면, 받아쓰기가 말을 끝맺기(1~2초)를 기다리지 않고 바로 부름으로 받음.
            //   12-25 아침 기록: 「하이기」·「하이기이사…」로만 들려 놓친 일, 말끝을 기다리느라 늦은 일
            // 2.516.9 (할일장 대클 4번, 이사장님 12-27 14시 43분 「1」) 받아쓰기가 말을 끝맺은 뒤(마지막 글자)에 「아이길」「하이길로」만 남아도 부름 —
            //   25일 「하이길」 5번, 26일 「아이길」「아이길로」「아이클」「아이기」를 놓친 일. 들린 말 전체가 이 말 그대로일 때만(「아이기저귀」「아이클론 접어」는 아님)
            if kind == nil, !jegaMalham, final {
                let z = MalSajeon.ttuk(sae != nil ? saeModu : (ls.first ?? ""))
                let m = u.isEmpty ? z : u
                if m.count <= 6, MalDeutgi.haiApSori.contains(m) { kind = "hai_apsori_kkeut" }
            }
            if kind == nil, !jegaMalham, !final {
                let z = MalSajeon.ttuk(sae != nil ? saeModu : (ls.first ?? ""))
                let m = u.isEmpty ? z : u
                let apSori = MalDeutgi.haiApSori.contains(where: { m.hasSuffix($0) }) && m.count <= 6
                if apSori {
                    swimSigye?.invalidate()
                    let f0 = meoriJigeum
                    let jong = "hai_apsori"
                    swimSigye = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
                        guard let s = self, b0 == s.beon, s.bangsik == .bureum, s.meoriJigeum == f0 else { return }
                        s.bureumBadeum(jong)
                    }
                }
            }
            if !jegaMalham, kind == nil { beorimGirok(u); geunjeopGirok(sae != nil ? saeModu : (ls.first ?? "")) }
            if !jegaMalham, let kind = kind {
                bureumBadeum(kind)
                return
            }
            // 2.12.1 "하이"·"헤이"로 시작했는데 못 알아들은 짧은 말만 남김(알아듣는 말을 키우려고)
            if let t = ls.first, Date().timeIntervalSince(moreuneunMal) > 5 {
                let z = MalSajeon.ttuk(t)
                if let i = z.range(of: "하이") ?? z.range(of: "헤이") ?? z.range(of: "아이") {
                    let kkori = String(z[i.lowerBound...].prefix(8))
                    if kkori.count >= 3 {
                        moreuneunMal = Date()
                        Girok.shared.namgi("hai_moreum", ["mal": kkori])
                        // 2.502.0 (261206, 이사장님 승인 「그래」) 버스 안처럼 시끄러운 곳에서 「하이 길눈」이 「하이치입」·「하이 치」로만 들려
                        //   한 시간 가까이 길눈이 대답하지 않던 일 — 말머리가 「하이」·「헤이」로 시작하면 부르신 것으로 받고 「네」로 되물음(「아이」는 아이고·아이디가 흔해 뺌)
                        if final, !jegaMalham, z.hasPrefix("하이") || z.hasPrefix("헤이"),
                           !["하이라이트", "하이브리드", "하이패스", "하이마트", "하이닉스", "하이킹"].contains(where: { z.hasPrefix($0) }) {
                            bureumBadeum("hai_bisut")
                            return
                        }
                    }
                }
            }
            if final || oryu {
                swigi()
                bureumKkeunkim?()
            }
            return
        }
        // 명령 듣기
        if !ls.isEmpty, !(ls.first ?? "").trimmingCharacters(in: .whitespaces).isEmpty {
            let cheotMal = !malHam
            alts = ls
            malHam = true
            jamjamSigye?.invalidate()
            jamjamSigye = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: false) { [weak self] _ in   // 2.31.0 말이 0.8초 멈추면 끝(전에는 1초)
                self?.myeongryeongMaechim()
            }
            if cheotMal {
                // 말을 시작했으면 길어도 12초에서 끊음
                handoSigye?.invalidate()
                handoSigye = Timer.scheduledTimer(withTimeInterval: 12, repeats: false) { [weak self] _ in
                    self?.myeongryeongMaechim()
                }
            }
        }
        if final || oryu { myeongryeongMaechim() }
    }

    // MARK: 2.129.0 부름말 말머리 (261120-I83, 이사장님 승인 2026-11-20 「1」)

    private var swimSigye: Timer?
    private var meoriBeon = -1
    private var meoriJeon = ""          // 쉼 앞까지 쌓인 말(뚝)
    private(set) var meoriJigeum = ""   // 지금까지 받아 적은 말(뚝)
    private var meoriT = Date.distantPast
    private var beorimT = Date.distantPast
    private var beorimMal = ""

    /// 0.7초 넘게 쉰 뒤 새로 시작한 말 — 받아쓰기가 앞말을 고쳐 쓰면 길이로 어림
    private func malMeori(_ b0: Int, _ f: String) -> String {
        if b0 != meoriBeon { meoriBeon = b0; meoriJeon = ""; meoriJigeum = ""; meoriT = .distantPast; beorimJari = -1 }
        if f != meoriJigeum {
            if Date().timeIntervalSince(meoriT) >= 0.7 { meoriJeon = meoriJigeum }
            meoriJigeum = f
            meoriT = Date()
        }
        if f.hasPrefix(meoriJeon) { return String(f.dropFirst(meoriJeon.count)) }
        return f.count > meoriJeon.count ? String(f.dropFirst(meoriJeon.count)) : ""
    }

    /// 부름을 알아들음 — 무엇으로 불렀는지(hai·gilnuna·gilnun) 남김. 버린 부름 뒤 8초 안이면 「다시 부름」(놓친 부름)으로도 남김
    private func bureumBadeum(_ kind: String) {
        if MalDeutgi.nokeumJung { return }   // 2.515.0 빌드 5 부름말 녹음 중에는 부르지 않음
        SoriEngine.shared.sumKkeutnaem()      // 2.516.3 숨 죽이던 말은 이어 가지 않음
        swimSigye?.invalidate(); swimSigye = nil
        var g: [String: Any] = ["mal": kind]
        // 2.515.0 빌드 5 (261222-I141, 이사장님 「메타보다 더 빠르게 0.1초로」) 말소리가 마지막으로 들린 때부터 알아들은 때까지(밀리초)
        //   — 지금 받아쓰기와 새 감지기를 숫자로 견주려고. 3초가 넘으면 말소리를 못 잰 것이라 적지 않음
        jamgeum.lock(); let mk = _malKkeutT; jamgeum.unlock()
        let ms = (CACurrentMediaTime() - mk) * 1000
        if mk > 0 && ms >= 0 && ms < 3000 { g["ppareugi_ms"] = Int(ms) }
        // 2.515.0 빌드 5 길눈 전용 감지기와 견줌 — 감지기가 3초 안에 먼저 알아들었으면 몇 밀리초 먼저였는지
        // 2.516.19 새 감지기와 받아쓰기 가운데 누가 먼저였는지
        if BureumGwi.shared.junbi {
            g["gwi_gamji"] = true
            if CACurrentMediaTime() - gamjiT < 3 { g["gwi_ap_ms"] = Int((CACurrentMediaTime() - gamjiT) * 1000) }
        }
        majimakBureumT = CACurrentMediaTime()
        if BureumGamji.shared.deutneunda {
            g["gamji"] = true
            if let m = BureumGamji.shared.majimak, CACurrentMediaTime() - m.t < 3 {
                g["gamji_ap_ms"] = Int((CACurrentMediaTime() - m.t) * 1000); g["gamji_mal"] = m.mal
            }
        }
        if Date().timeIntervalSince(beorimT) < 8 { g["dasi"] = true; Girok.shared.namgi("bureum_nochim", ["mal": beorimMal]) }
        beorimT = .distantPast
        if MalDeutgi.gwiHana && sae != nil {
            // 2.30.0 귀를 하나로 — 이 귀를 끄지 않고 명령 듣기로 이어 씀(「네」를 말하는 동안은 닫아 둠)
            jamjamSigye?.invalidate(); jamjamSigye = nil
            handoSigye?.invalidate(); handoSigye = nil
            saeIeum = true
            bangsik = .myeongryeong
            myeongryeongKkeut = nil
            gwiDatgi(true)
            g["gwi"] = "hana"
            Girok.shared.namgi("hai_gilnun", g)
        } else {
            swigi()
            Girok.shared.namgi("hai_gilnun", g)
        }
        bureumDeureum?()
    }

    // 2.516.19 (할일장 대클 272번, 이사장님 승인 2026-12-31 23시 15분 「그래」) 새 부름말 감지기 — 받아쓰기보다 먼저 알아들으면 바로 부름으로 받음
    private var gamjiT = 0.0            // 감지기가 마지막으로 알아들은 때
    private var majimakBureumT = 0.0    // 마지막으로 부름을 받은 때
    func gamjiBureum(_ mal: String, _ gab: Double) {
        let t = CACurrentMediaTime()
        // 부름을 기다리는 때만, 길눈이 제 입으로 부름말을 말한 때와 녹음 중은 빼고, 방금 받은 부름은 거듭 받지 않음
        let kkadak = bangsik != .bureum ? "deutneun_jung" : MalDeutgi.nokeumJung ? "nokeum" : SoriEngine.shared.jegaBureumMal ? "jega_mal" : t - majimakBureumT < 2 ? "banggeum" : ""
        Girok.shared.namgi("gwi_gamji", ["mal": mal, "gab": (gab * 1000).rounded() / 1000, "badeum": kkadak.isEmpty, "kkadak": kkadak])
        if kkadak == "deutneun_jung", gab >= 0.97 { deutneunBureumT = t }   // 2.516.21
        guard kkadak.isEmpty else { return }
        // 2.516.20 (이사장님 2027-01-01 12시 33분 「부르지 않고 아무 소리도 안 나는 상황인데 혼자서도 응답」) 확실한 부름은 지금처럼 바로 대답하고,
        //   라디오·TV가 나오는 중이거나, 값이 낮거나, 방금 말소리가 없었으면 받아쓰기에도 부름 비슷한 말이 적히는지 1초까지 기다려 봄. 받아쓰기가 스스로 부름을 알아들으면 그 길로 대답함
        jamgeum.lock(); let mk = _malKkeutT; jamgeum.unlock()
        if MalDeutgi.gamjiHwaksil(gab, bangsong: BangsongEngine.shared.itda, malJeon: mk > 0 ? t - mk : 99) { gamjiT = t; bureumBadeum("gamji_" + mal); return }
        gamjiHwagin(mal, t, beon)
    }
    /// 2.516.21 명령을 듣는 중에 다시 부르셨는가 — 귀가 4초 안에 확실히 들었고, 받아 적은 말이 여섯 자 안이며 부름 비슷하게 시작할 때만
    private var deutneunBureumT = 0.0
    func deutneunJungBureum(_ z: String) -> Bool {
        let d = CACurrentMediaTime() - deutneunBureumT
        deutneunBureumT = 0
        return d < 4 && z.count <= 6 && ["하이", "헤이", "아이", "나이", "길눈", "길룬", "기룬", "기눈"].contains { z.hasPrefix($0) }
    }
    /// 바로 대답해도 될 만큼 확실한 부름인가 — 01-01 아침 기록으로 정한 값
    static func gamjiHwaksil(_ gab: Double, bangsong: Bool, malJeon: Double) -> Bool { !bangsong && gab >= 0.97 && malJeon < 0.5 }
    /// 받아쓰기 끝자락에 부름 비슷한 말이 있는가
    static func gamjiBisut(_ m: String) -> Bool {
        let k = String(m.suffix(10))
        return ["하이", "헤이", "길눈", "길룬", "길는", "길누", "길루", "기눈", "기룬", "기누", "기루", "귀눈"].contains { k.contains($0) }
    }
    private func gamjiHwagin(_ mal: String, _ t0: Double, _ b0: Int) {
        let t = CACurrentMediaTime()
        guard bangsik == .bureum, b0 == beon, majimakBureumT < t0, !SoriEngine.shared.jegaBureumMal else { return }
        if Date().timeIntervalSince(meoriT) < 2.5, MalDeutgi.gamjiBisut(meoriJigeum) {
            Girok.shared.namgi("gwi_hwagin", ["ok": true, "ms": Int((t - t0) * 1000)])
            gamjiT = t0
            bureumBadeum("gamji_" + mal)
            return
        }
        if t - t0 >= 1.0 { Girok.shared.namgi("gwi_hwagin", ["ok": false]); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.gamjiHwagin(mal, t0, b0) }
    }

    /// 「길눈」이 들렸는데 부름으로 받지 않은 말 — 말머리가 아니거나 토씨가 붙음(같은 자리는 한 번만 남김)
    private var beorimJari = -1
    private func beorimGirok(_ u: String) {
        let f = meoriJigeum
        guard let r = f.range(of: "길눈", options: .backwards) else { return }
        let jari = f.distance(from: f.startIndex, to: r.lowerBound)
        let dwi = f[r.upperBound...]
        // 뒷말이 두 자 넘게 붙은 뒤에만(받아쓰기가 아직 고쳐 쓰는 중일 수 있어), 최근 12자 안에서, 같은 자리는 한 번
        guard dwi.count >= 2, f.count - jari <= 12, jari != beorimJari else { return }
        beorimJari = jari
        beorimT = Date()
        beorimMal = String(f[r.lowerBound...].prefix(5))
        let kkadak = jari == meoriJeon.count ? "tossi" : "meori_ani"
        Girok.shared.namgi("bureum_beorim", ["mal": beorimMal, "kkadak": kkadak])
    }

    /// 2.504.0 (261212, 이사장님 승인 「1」) 「길눈아」에 가깝게 들렸는데 받지 않은 말 — 놓친 부름을 숫자로 보려고(같은 말은 한 번, 5초 간격, 라디오 중엔 남기지 않음).
    ///   8초 안에 다시 부르시면 「bureum_nochim」으로도 남음
    private var geunjeopT = Date.distantPast
    private var geunjeopMal = ""
    private func geunjeopGirok(_ t: String) {
        guard !BangsongEngine.shared.itda, Date().timeIntervalSince(geunjeopT) > 5,
              let m = MalDeutgi.gilnunaGeunjeop(t), m != geunjeopMal else { return }
        geunjeopT = Date()
        geunjeopMal = m
        beorimT = Date()
        beorimMal = m
        Girok.shared.namgi("bureum_geunjeop", ["mal": m])
    }

    /// 2.504.0 「길눈아」로 들린 말(아이폰 받아쓰기가 적는 꼴)
    static let gilnunaPyogi = ["길눈아", "길는아", "기루나", "길누나", "길룬아", "기룬아", "길루나", "길문아", "길운아", "길론아", "기론아",
                               "길눈야", "길는야", "기눈아", "기누나", "질눈아", "귀눈아", "길륜아", "기른아", "길른아"]
    /// 「길눈아」와 자모 하나 차이지만 부름이 아닌 말(토씨)
    static let gilnunaAnim = ["길눈이", "길눈은", "길눈을", "길눈에", "길눈의", "길눈도", "길눈앱", "길눈과", "길눈만", "길눈앞", "길눈안"]
    /// 2.504.0 말 어디서든 「길눈아」 — 막 들린 끝 여덟 글자 안에 있으면 부름(비슷하게 들린 말·자모 하나 차이 포함, 토씨는 뺌)
    static func gilnunaKkori(_ t: String) -> Bool {
        let z = MalSajeon.ttuk(t)
        guard z.count >= 3 else { return false }
        let k = Array(z.suffix(8))
        let bon = MalSajeon.jamo("길눈아")
        for s in 0...(k.count - 3) {
            let w = String(k[s..<(s + 3)])
            if gilnunaPyogi.contains(w) { return true }
            if gilnunaAnim.contains(w) { continue }
            if MalSajeon.geori(MalSajeon.jamo(w), bon) <= 1 { return true }
        }
        return false
    }
    /// 2.504.0 「길눈아」에 가깝게 들린 말(자모 둘 차이, 첫소리 ㄱ·ㄲ·ㅋ·ㅈ) — 그 자리부터 끝까지
    static func gilnunaGeunjeop(_ t: String) -> String? {
        let z = MalSajeon.ttuk(t)
        guard z.count >= 3 else { return nil }
        let k = Array(z.suffix(8))
        let bon = MalSajeon.jamo("길눈아")
        for s in 0...(k.count - 3) {
            let w = String(k[s..<(s + 3)])
            if gilnunaAnim.contains(w) { continue }
            guard let v = String(k[s]).unicodeScalars.first?.value, v >= 0xAC00, v <= 0xD7A3,
                  [0, 1, 12, 15].contains((Int(v) - 0xAC00) / 588) else { continue }
            let d = MalSajeon.geori(MalSajeon.jamo(w), bon)
            if d == 2 { return String(k[s...]) }
        }
        return nil
    }

    /// 명령 앞에 붙은 부름말이 여기서 끝나나 — 명령 부분만 떼어 내려고
    static func bureumKkeut(_ t: String) -> Bool {
        let z = MalSajeon.ttuk(t)
        return haiMal(z) || gilnunaPyogi.contains(where: { z.hasSuffix($0) }) || z.hasSuffix("길눈")   // 2.504.0 비슷하게 들린 「길눈아」도
    }

    private func myeongryeongMaechim() {
        guard bangsik == .myeongryeong, let f = myeongryeongKkeut else { return }
        myeongryeongKkeut = nil
        makhimSigye?.invalidate(); makhimSigye = nil
        let a = alts
        majimakBeopeo = beopeoSuIlgi() - myeongBeopeo0
        (majimakKeugi, majimakMalCho) = keugiIlgi()
        // 2.67.0 소리는 들어왔는데 글자가 끝내 없으면 막힌 것 — 다음 듣기(「다시 한번 말씀해 주세요」) 때 엔진을 새로 세움
        if a.isEmpty && majimakMalCho >= 1.5 {
            majimakMakhim = true
            saeroSeuel = true
            Girok.shared.namgi("maldeutgi_makhim", ["malcho": majimakMalCho, "dwi": true])
        }
        if a.isEmpty && saeIeum && sae != nil {
            // 2.30.0 못 들었으면 귀를 끄지 않고 닫아만 둠 — 「다시 한번 말씀해 주세요」 뒤 같은 귀로 한 번 더 들음
            jamjamSigye?.invalidate(); jamjamSigye = nil
            handoSigye?.invalidate(); handoSigye = nil
            aradeutneun = false
            gwiDatgi(true)
        } else {
            swigi()
        }
        f(a)
    }

    /// 부름말인가 — 받아 적은 말 하나(명령으로 들은 말 등)를 통째로 볼 때
    /// 2.129.0 (261120-I83, 이사장님 승인 2026-11-20 「1」) 「하이 길눈」은 어디서든, 「길눈」 한 마디는 말머리에서 토씨 없이. 2.504.0 「길눈아」도 어디서든
    static func bureumMal(_ t: String) -> Bool {
        let z = MalSajeon.ttuk(t)
        if z.isEmpty { return false }
        return haiMal(z) || meoriMal(z) != nil || gilnunHanmadi(z) || gilnunaKkori(z)   // 2.504.0 「길눈아」는 어디서든
    }

    /// 「하이 길눈」 — 말 어디에 있어도 부름(전과 같음). 끝부분만 보고, 발음이 조금 달라도 알아들음
    /// 2.12.1 아이폰이 잘못 적는 말(하이론 등)도 받아들임
    /// 2.139.0 라디오 중 말머리 부름 — 하이·아이·헤이 + 첫소리 ㄱ·ㅋ·ㄴ·ㄹ 글자(3~5자), 흔한 말(아이고·아이구·아이가) 뺌
    /// 2.516.3·2.516.9 「하이 길눈」의 앞소리로 들린 말(안드로이드 HaiGilnun 과 같음)
    static let haiApSori: [String] = ["하이기", "헤이기", "하이길", "헤이길", "하이기누", "하이기루", "아이기누", "아이길", "아이킬", "하이킬",
                                      "아이기", "하이길로", "아이길로", "하이클", "아이클", "하이길누", "아이길누", "아이너", "아이자"]   // 2.516.10 「아이너」「아이자」(12-27 저녁)
    static func radioBureum(_ u: String) -> Bool {
        let z = Array(u)
        guard z.count >= 3, z.count <= 5 else { return false }
        let meori = String(z[0..<2])
        guard ["하이", "아이", "헤이"].contains(meori) else { return false }
        let set = z[2]
        if ["고", "구", "가", "거"].contains(set) { return false }
        guard let v = String(set).unicodeScalars.first?.value, v >= 0xAC00, v <= 0xD7A3 else { return false }
        let cho = (Int(v) - 0xAC00) / 588
        return [0, 2, 5, 15].contains(cho)   // ㄱ ㄴ ㄹ ㅋ
    }

    static func haiMal(_ t: String) -> Bool {
        let z = MalSajeon.ttuk(t)
        if z.isEmpty { return false }
        // 2.12.5 "하이길"까지만 들려도 곧바로(기록상 0.3~0.5초 빨라짐)
        if z.hasSuffix("하이길") || z.hasSuffix("헤이길") { return true }
        for m in ["하이길눈", "하이길는", "하이기룬", "하이길론", "헤이길눈",
                  "하이론", "하이기론", "하이기눈", "하이길룬", "하이길문", "하이길운", "아이길눈", "하이킬눈", "헤이기룬", "헤이론",
                  // 2.135.0 (261125, 이사장님 11-25 출근길 차 안에서 세 번 놓침 — 「아이결론」·「아이결」로 들림)
                  "아이결론", "하이결론", "아이걸론", "하이걸론", "아이결눈", "하이결눈", "아이기룬", "아이길론", "아이길룬", "아이기른", "하이기른"] where z.contains(m) { return true }
        if z.hasSuffix("아이결") || z.hasSuffix("하이결") { return true }
        let kkori = MalSajeon.jamo(String(z.suffix(8)))
        let bon = MalSajeon.jamo("하이길눈")
        let n = bon.count
        if kkori.count < n - 1 { return false }
        var s = 0
        while s + n - 1 <= kkori.count {
            let e = min(kkori.count, s + n)
            if MalSajeon.geori(Array(kkori[s..<e]), bon) <= 2 { return true }
            s += 1
        }
        return false
    }

    /// 2.129.0 「길눈」 뒤에 붙으면 부름이 아닌 토씨(길눈이·길눈은·길눈을·길눈에서 …)
    static let gilnunTossi = ["이", "은", "을", "에", "의", "도", "과", "으로", "하고", "한테", "보다", "만", "처럼", "앱", "어플"]
    /// 2.129.0 「길눈」 한 마디 바로 뒤에 이어지면 부름으로 받는 명령 머리말
    static let gilnunDwiMal = ["어디", "지금", "다음", "다시", "소리", "말소리", "멈춰", "그만", "가자", "안내", "여기", "날씨", "몇시",
                               "전화", "도와", "도움", "목적지", "바꿔", "변경", "뉴스", "라디오", "음악", "찾아", "읽어", "얼마", "됐어",
                               "하던일", "긴급", "신호", "집으로", "길기억", "되짚어", "문찾아", "글자"]
    private static let gilnunPyogi = ["길눈", "길는", "기룬"]

    /// 2.129.0 말머리 부름 — 「길눈아」(비슷하게 들린 말 포함, 길눈이·길눈은 등은 아님) 또는 「길눈」 바로 뒤 명령. 무엇으로 불렀는지(gilnuna·gilnun)
    static func meoriMal(_ u: String) -> String? {
        let z = MalSajeon.ttuk(u)
        if z.count < 3 { return nil }
        let ap3 = String(z.prefix(3))
        if gilnunaPyogi.contains(ap3) { return "gilnuna" }   // 2.504.0 비슷하게 들린 말 더
        if let p = gilnunPyogi.first(where: { z.hasPrefix($0) }) {
            let dwi = String(z.dropFirst(p.count))
            if gilnunTossi.contains(where: { dwi.hasPrefix($0) }) && !gilnunDwiMal.contains(where: { dwi.hasPrefix($0) }) { return nil }
            if gilnunDwiMal.contains(where: { dwi.hasPrefix($0) }) { return "gilnun" }
            return nil
        }
        // 비슷하게 들린 「길눈아」 — 자모 하나까지(길눈이처럼 토씨로 끝나면 아님)
        if gilnunaAnim.contains(ap3) { return nil }
        if MalSajeon.geori(MalSajeon.jamo(ap3), MalSajeon.jamo("길눈아")) <= 1 { return "gilnuna" }
        return nil
    }

    /// 2.129.0 말머리의 「길눈」 한 마디뿐인가 — 뒤에 토씨가 붙는지 쉬는지 보아야 함
    static func gilnunHanmadi(_ u: String) -> Bool {
        gilnunPyogi.contains(MalSajeon.ttuk(u))
    }
}
