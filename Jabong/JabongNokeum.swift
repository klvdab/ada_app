// 아이폰 점지도 2.505.0 (261218-I51, 이사장님 지시 2026-12-17 「그리는 사람이 하는 말은 모두 녹음」) — 걷기 시작부터 다 걸었습니다까지 하는 말을 모두 녹음
// (안드로이드 JbNokeum.kt 와 같은 잣대)
//   · 마이크는 받아쓰기 귀(MalDeutgi)가 연 것을 함께 씀 — 들어오는 소리 조각을 받아 말소리만 m4a 로 담음. 걷는 동안 마이크를 닫지 않음
//   · 말소리가 나면 0.8초 앞부터 담고, 0.9초 조용하면 한 마디로 끊음. 11초가 넘으면 끊김 없이 다음 마디로
//   · 말소리 크기는 둘레 소리에 맞춰 저절로 정함 — 시끄러우면 담는 쪽으로(빠뜨리는 것보다 낫게)
//   · 녹음하는 동안 폰은 소리를 내지 않음(JeomGeurigi 의 eum·malgi). 폰이 시작 안내를 말하는 동안에는 새 마디를 열지 않음
import AVFoundation
import Combine
import Foundation

struct GrNokeum: Codable {
    var t: Int             // 그리기 시작부터 몇 초째에 말을 시작했나
    var st: Int            // 그때의 걸음 자리
    var pail: String       // 폰 안 파일 이름(문서/tomak/)
    var cho: Double? = nil // 길이(초) — 다 담기면 채워짐
    var geul: String? = nil    // 폰이 받아쓴 글자
    var pyosi: String? = nil   // 이 말이 남긴 표시 이름(또는 명령) — 들려 드릴 말과 가르려고
}

final class JabongNokeum: ObservableObject {
    static let shared = JabongNokeum()

    @Published private(set) var dolda = false
    static var heorakItda: Bool { AVAudioSession.sharedInstance().recordPermission == .granted }

    private let jul = DispatchQueue(label: "jb.nokeum")
    private let jamgeum = NSLock()
    private var _ponMal = false        // 폰이 말하는 중
    private var _gyeol: [(pail: String, cho: Double?)] = []   // 다 담은 마디(cho 가 nil 이면 버림)
    private var _yeolrim: [(pail: String, ttae: Date)] = []
    private var sigye: Timer?
    private var gilId = ""

    // 아래는 jul 에서만 씀
    private var apSori: [[Float]] = []
    private var apGil = 0.0
    private var madi: [Float] = []
    private var madiPail = ""
    private var madiRate = 0.0
    private var malCho = 0.0
    private var joyongCho = 0.0
    private var iyeoCho = 0.0
    private var badak: Float = 0.01
    private var beon = 0

    /// 걷기 시작·다시 걷기 때
    @discardableResult func sijak(gilId: String) -> Bool {
        guard !dolda else { return true }
        guard JabongNokeum.heorakItda else { Girok.shared.namgi("jb_nokeum", ["ok": false, "why": "heorak"]); return false }
        self.gilId = gilId
        jul.sync { apSori = []; apGil = 0; madi = []; madiPail = ""; malCho = 0; joyongCho = 0; iyeoCho = 0; badak = 0.01 }
        MalDeutgi.shared.nokeumBatgi = { [weak self] buf in self?.batgi(buf) }
        dolda = true
        salpigi()
        let ok = MalDeutgi.shared.dolgoItda
        Girok.shared.namgi("jb_nokeum", ["ok": ok])
        sigye = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.salpigi() }
        return ok
    }

    private var majimakYeolgi = Date.distantPast
    /// 0.2초마다 — 폰이 말하는지 알려 두고, 마이크가 닫혀 있으면(전화·다른 소리 뒤) 다시 엶
    private func salpigi() {
        let m = SoriEngine.shared.malhaneunJung
        jamgeum.lock(); _ponMal = m; jamgeum.unlock()
        if dolda, !m, !MalDeutgi.shared.dolgoItda, !JeomGeurigi.shared.malDeutneun, Date().timeIntervalSince(majimakYeolgi) > 2 {
            majimakYeolgi = Date()
            _ = MalDeutgi.shared.maikManYeolgi()
        }
        heulligi()
    }

    /// 멈춤·다 걸었습니다 — 담던 마디까지 마무리해 길에 적음
    func datgi() {
        guard dolda else { return }
        dolda = false
        sigye?.invalidate(); sigye = nil
        MalDeutgi.shared.nokeumBatgi = nil
        jul.sync { if !madiPail.isEmpty { matchim() } }
        heulligi()
        MalDeutgi.shared.meomchugi()
    }

    /// 담긴 것을 길 기록에 적음(화면 줄에서)
    private func heulligi() {
        jamgeum.lock(); let y = _yeolrim, g = _gyeol; _yeolrim = []; _gyeol = []; jamgeum.unlock()
        guard !y.isEmpty || !g.isEmpty else { return }
        JeomGeurigi.shared.nokeumJeokgi(yeolrim: y, gyeol: g, gilId: gilId)
    }

    // MARK: 담기

    private func batgi(_ buf: AVAudioPCMBuffer) {
        guard let ch = buf.floatChannelData, buf.frameLength > 0, buf.format.sampleRate > 0 else { return }
        let a = Array(UnsafeBufferPointer(start: ch[0], count: Int(buf.frameLength)))
        let rate = buf.format.sampleRate
        jamgeum.lock(); let pon = _ponMal; jamgeum.unlock()
        jul.async { [weak self] in self?.salpim(a, rate, pon) }
    }

    private func salpim(_ a: [Float], _ rate: Double, _ pon: Bool) {
        let cho = Double(a.count) / rate
        var hap: Float = 0
        for v in a { hap += v * v }
        let k = (hap / Float(a.count)).squareRoot()
        badak = k < badak ? badak * 0.7 + k * 0.3 : min(badak * Float(1 + 0.03 * cho), 0.12)
        let keum = k > max(badak * 2.2, 0.0055)
        // 이어폰을 바꾸면 소리 빠르기가 달라짐 — 담던 마디는 끊고 새로
        if !madiPail.isEmpty, rate != madiRate { matchim() }
        if madiRate != rate { madiRate = rate; apSori = []; apGil = 0 }
        if madiPail.isEmpty {
            if pon { apSori = []; apGil = 0; iyeoCho = 0; return }
            apSori.append(a); apGil += cho
            while apSori.count > 1, apGil - Double(apSori[0].count) / rate > 0.8 { apGil -= Double(apSori[0].count) / rate; apSori.removeFirst() }
            iyeoCho = keum ? iyeoCho + cho : 0
            if iyeoCho >= 0.04 {
                yeolgi(ap: apGil)
                madi = apSori.flatMap { $0 }
                malCho = iyeoCho; joyongCho = 0
                apSori = []; apGil = 0; iyeoCho = 0
            }
        } else {
            madi += a
            if keum { malCho += cho; joyongCho = 0 } else { joyongCho += cho }
            if joyongCho >= 0.9 { matchim() }
            else if Double(madi.count) / rate >= 11 { matchim(); yeolgi(ap: 0) }
        }
    }

    private func yeolgi(ap: Double) {
        beon += 1
        madiPail = "\(gilId)_n\(Int(Date().timeIntervalSince1970 * 1000))\(beon % 10).m4a"
        madi = []; malCho = 0; joyongCho = 0
        jamgeum.lock(); _yeolrim.append((madiPail, Date().addingTimeInterval(-ap))); jamgeum.unlock()
    }

    private func matchim() {
        let pail = madiPail, sori = madi, rate = madiRate, mal = malCho
        madiPail = ""; madi = []; malCho = 0; joyongCho = 0
        var cho: Double? = nil
        if mal >= 0.16, !sori.isEmpty {   // 그보다 짧으면 문 닫히는 소리 같은 것
            let u = TomakNokeum.pyeolDae.appendingPathComponent(pail)
            do { try JabongNokeum.sseugi(sori, rate, u); cho = (Double(sori.count) / rate * 10).rounded() / 10 } catch {
                try? FileManager.default.removeItem(at: u)
                Girok.shared.namgi("jb_nokeum_oryu", ["code": (error as NSError).code])
            }
        }
        jamgeum.lock(); _gyeol.append((pail, cho)); jamgeum.unlock()
    }

    private static func sseugi(_ a: [Float], _ rate: Double, _ u: URL) throws {
        guard let fmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: rate, channels: 1, interleaved: false),
              let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(a.count)), let ch = b.floatChannelData else { throw NSError(domain: "jb.nokeum", code: 1) }
        a.withUnsafeBufferPointer { p in if let s = p.baseAddress { ch[0].update(from: s, count: a.count) } }
        b.frameLength = AVAudioFrameCount(a.count)
        let f = try AVAudioFile(forWriting: u, settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1,
                                                          AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue])
        try f.write(from: b)
    }   // 여기서 파일이 닫힘
}
