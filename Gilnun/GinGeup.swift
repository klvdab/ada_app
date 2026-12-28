// 영상통화서비스 — 가족·지인(지정한 한 분), 자원봉사자, 현장영상해설사에게 화상통화를 청합니다.
// 웹 길눈 buleugi.html·domum4.html과 같은 길: 나스 /eyec/rel.php 로 부르고(call·jindo·hangup),
// 받으시면 곧장(누르지 않아도) 뒤 카메라와 마이크로 화상통화(WebRTC, 신호는 rel.php sig_put·sig_get, 나스 턴 서버).
// 받는 분 화면(nun4.html·자봉 앱)은 지금 그대로입니다.
// 이사장님 지시: 1분 30초 기다림(가족·지인은 2.80.0부터 40초), 말소리는 요청 시작·받음·연결 실패 때만, 통화 중에는 길눈 말소리를 내지 않음.
// 2.42.0 (261004-G1, 이사장님 승인 2026-10-04) 받는 쪽은 자봉 앱 하나로 — 가족·지인은 이음 번호로 등록한 그 한 분께만 울림.
//   가족·지인이 40초 안에 받지 않으시면(2.80.0부터, 처음에는 1분 30초) "자원봉사자와 현장영상해설사에게 요청할까요?"를 여쭙고, 예 한 번이면 두 갈래 함께(dowum) 호출.
//   자원봉사자·현장영상해설사는 나스가 처음 15초 최근에 덜 받으신 다섯 분께 먼저, 그다음 모두에게 울림(기회 고르게).
import Foundation
import AVFoundation
import UIKit
import WebRTC

/// 2.43.0 (261004-I1, 이사장님 승인) 영상 다리(턴) 주소 — 나스 설정 쪽지 /eyec/ice.json 에서 읽음.
/// 다리를 리눅스 서버로 옮기는 날 앱을 새로 받지 않고 쪽지 한 줄로 넘어가게. 못 읽으면 마지막으로 받은 것, 그것도 없으면 나스 다리(3478).
/// 길눈과 자봉 앱이 함께 씀(자봉 앱도 Gilnun 폴더를 싣음).
enum IceJuso {
    static let kibon: [RTCIceServer] = [
        RTCIceServer(urlStrings: ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302"]),
        RTCIceServer(urlStrings: ["turn:221.146.173.20:3478?transport=udp", "turn:221.146.173.20:3478?transport=tcp"],
                     username: "gilnun", credential: "gilnun-turn-260911-v8k2q")
    ]

    /// 통화를 청하거나 울릴 때 미리 받아 둠
    static func gaengsin() {
        Task.detached {
            guard let d = try? await Tongsin.shared.getSae("/eyec/ice.json"),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let l = o["ice"] as? [[String: Any]], !l.isEmpty,
                  let dd = try? JSONSerialization.data(withJSONObject: l) else { return }
            UserDefaults.standard.set(dd, forKey: "gn.iceJuso")
        }
    }

    static var servers: [RTCIceServer] {
        if let dd = UserDefaults.standard.data(forKey: "gn.iceJuso"),
           let l = try? JSONSerialization.jsonObject(with: dd) as? [[String: Any]] {
            let s: [RTCIceServer] = l.compactMap { o in
                guard let u = o["urls"] as? [String], !u.isEmpty else { return nil }
                if let un = o["username"] as? String, !un.isEmpty {
                    return RTCIceServer(urlStrings: u, username: un, credential: (o["credential"] as? String) ?? "")
                }
                return RTCIceServer(urlStrings: u)
            }
            if !s.isEmpty { return s }
        }
        return kibon
    }
}

enum GinGeupGalrae: String {
    case jiin, haebong, haeseolsa, dowum
    var ireum: String {
        switch self {
        case .jiin: return "가족·지인"
        case .haebong: return "자원봉사자"
        case .haeseolsa: return "현장영상해설사"
        case .dowum: return "자원봉사자와 현장영상해설사"
        }
    }
}

final class GinGeup: NSObject, ObservableObject, RTCPeerConnectionDelegate {
    static let shared = GinGeup()

    enum Sangtae { case eopseum, yocheong, yeongyeol, tonghwa }
    /// 2.515.0 빌드 5 — 현장영상해설사와 이어지는 중(요청부터 통화까지)
    var tonghwaJung: Bool { sangtae != .eopseum }

    @Published private(set) var sangtae: Sangtae = .eopseum {
        didSet {   // 2.514.0 거는 동안에만 음악
            if sangtae == .yocheong { GeoneunEumak.shared.sijak(galrae) } else if oldValue == .yocheong { GeoneunEumak.shared.meomchugi() }
        }
    }
    @Published private(set) var geul = ""
    @Published var malHan = ""
    /// 2.94.0 (261017-I48, 이사장님 승인 2026-10-17) 요청·통화하는 동안 내 자리를 8초마다 받는 분께 보냄(웹 길눈 jari_nanum.js 1.1에서 옮김)
    @Published private(set) var jariBonaem = true
    private var jariTimer: Timer?
    /// 2.42.0 가족·지인이 받지 않으셨을 때 — 자원봉사자와 현장영상해설사에게 넘길지 여쭘
    @Published var neomgilkka = false
    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 넘길지 여쭌 때 — 2분이 지나면 물음(「예, 요청합니다」 단추)을 거둠
    private var neomgilkkaTtae = Date.distantPast
    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 말로 하기에서 별명으로 요청하셨을 때 시작 말 앞에 붙일 별명
    private var byeolMeori: String?
    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 자원봉사자·현장영상해설사를 30초쯤 기다렸을 때 한 번 알렸는지
    private var jungganMal = false
    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 영상통화가 화면 잠김을 막아 두었는지(다른 화면이 막은 것은 건드리지 않게)
    private var hwamyeonKyeoduim = false
    @Published var naIrum: String = UserDefaults.standard.string(forKey: "gn.naIrum") ?? "" {
        didSet { UserDefaults.standard.set(naIrum, forKey: "gn.naIrum") }
    }
    private(set) var galrae: GinGeupGalrae = .jiin
    private(set) var saram: JiinSaram?

    private let REL = "/eyec/rel.php"
    private static let HANDO: Double = 90
    /// 2.80.0 (261016-I34, 이사장님 승인 2026-10-16 「1」) 가족·지인은 40초까지 울리고 넘길지 여쭘
    private static let JIIN_HANDO: Double = 40
    private var room = ""
    private var sijakTtae = Date()
    private var jindoTimer: Timer?
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 받으셨다는 소식 뒤 통화가 이어질 때까지 3초마다 받으신 분이 그대로인지 살핌
    private var badeunJikimTimer: Timer?
    private var badeunJikimJung = false
    private var sigTimer: Timer?
    private var sigN = 0
    private var sigMutneun = false
    private var cheot = true
    private var telMal = false
    private var junbiMal = false
    private var dasiHan = false
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 지인 쪽 신호가 닿지 않는다(targetOn 0)고 처음 들은 때(나스 secs) — 10초 이어지면 넘길지 여쭘
    private var targetEopTtae: Double?
    private var pc: RTCPeerConnection?
    private var capturer: RTCCameraVideoCapturer?
    /// 2.515.0 빌드 5 (이사장님 261222 승인 「그래」) 메타 안경 카메라 장면을 영상으로 보낼 때의 자리(폰 카메라 대신)
    private var angyeongCap: RTCVideoCapturer?
    private var angyeongGwanchal: NSObjectProtocol?
    /// 안경 장면이 끊겨 폰 카메라로 돌아온 뒤에는 이 통화에서 다시 안경으로 가지 않음(사람이 다시 켜실 때만)
    private var angyeongAnSseum = false
    /// 2.104.0 (261024-I58, 이사장님 지시 2026-10-24) 카메라 영상이 실제로 나가는지 지킴 — 2026-10-24 새벽 신국 님 통화에서 말소리는 이어졌는데 영상이 가지 않았던 일.
    ///   그때까지는 카메라 허락·켜짐·찍힌 장 수를 아무도 살피지 않아, 카메라가 켜지지 못해도 말없이 말소리만 이어졌음.
    private var segi: KameraSegi?
    /// 2.104.0 ★영상 자리와 영상·소리 트랙을 통화 내내 붙잡아 둠 — 전에는 함수 안 지역 변수로만 두어, 함수가 끝나면 영상 자리가 사라지고
    ///   카메라가 찍은 장이 받을 곳 없이 버려졌음(카메라는 영상 자리를 약하게만 붙잡음). 말소리는 그대로 가서 「말은 되는데 영상만 안 가는」 일이 됨
    private var naeVSrc: RTCVideoSource?
    private var naeVTrack: RTCVideoTrack?
    private var naeATrack: RTCAudioTrack?
    /// 화면이 잠겼거나 앱이 뒤에 있어 카메라를 켤 수 없을 때 — 앱이 다시 앞으로 오면 켬
    private var kameraGidarim = false
    private var apGwanchal: NSObjectProtocol?
    private var kameraChasu = 0
    private var kameraJikim: Timer?
    private var kameraGwanchalja: [NSObjectProtocol] = []
    private var kameraJunbiMal = ""        // 연결 전에 카메라가 켜졌으면 연결될 때 함께 알림
    private var kameraAllimHam = false
    /// 통화 화면에 보이는 카메라 형편 한 줄(「뒤쪽 카메라 영상이 가고 있습니다」 등)
    @Published private(set) var kameraSangtae = ""
    /// 길눈의 카메라 허락이 꺼져 있음 — 화면에 「아이폰 설정에서 길눈 카메라 켜기」 단추
    @Published private(set) var kameraMakhim = false

    private static let factory: RTCPeerConnectionFactory = {
        RTCInitializeSSL()
        return RTCPeerConnectionFactory(encoderFactory: RTCDefaultVideoEncoderFactory(),
                                        decoderFactory: RTCDefaultVideoDecoderFactory())
    }()

    // MARK: 부르기

    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) byeol — 말로 하기에서 별명으로 부르셨으면 「큰딸, 홍길동 님께 화상통화를 요청합니다.」
    func yocheong(_ g: GinGeupGalrae, _ s: JiinSaram? = nil, byeol: String? = nil) {
        guard sangtae == .eopseum else { return }
        guard GineungPan.shared.doena("yeongsang") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 걸지 않음(자봉 앱은 늘 켜짐)
        IceJuso.gaengsin()
        neomgilkka = false
        jungganMal = false
        byeolMeori = (g == .jiin) ? byeol : nil
        galrae = g
        saram = s
        cheot = true
        telMal = false
        junbiMal = false
        dasiHan = false
        targetEopTtae = nil
        room = "j" + String(UUID().uuidString.lowercased().filter { $0.isLetter || $0.isNumber }.prefix(10))
        sijakTtae = Date()
        sangtae = .yocheong
        // 2.104.0 요청을 기다리는 동안 화면이 잠기면 받으셨을 때 카메라를 켤 수 없음 — 요청할 때부터 화면 잠김을 막음
        if !UIApplication.shared.isIdleTimerDisabled { UIApplication.shared.isIdleTimerDisabled = true; hwamyeonKyeoduim = true }
        jariSijak()   // 2.94.0
        var mal: String
        if g == .jiin {
            let nm = s?.name ?? "가족·지인"
            mal = (byeolMeori.map { "\($0), " } ?? "") + "\(nm) 님께 화상통화를 요청합니다."
            if let s = s, !Jiin.shared.tel(s.id).isEmpty { mal += " 전화 걸기 단추도 있습니다." }
        } else {
            mal = "\(g.ireum)에게 호출 신호를 보냅니다."
        }
        // 2.104.0 (261024-I58, 이사장님 지시 2026-10-24) 카메라 허락을 요청할 때 미리 살핌 — 꺼져 있으면 시작 말에 함께 알리고, 아직 묻지 않았으면 기다리는 동안 허락 창을 띄움
        if kameraHeorakMiri() == false {
            mal += " 다만 길눈의 카메라 허락이 꺼져 있어 영상은 가지 않고 말소리만 이어집니다. 아이폰 설정의 길눈에서 카메라를 켜 주십시오."
        }
        geul = mal
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 요청을 시작하면 하던 길눈 말과 목소리 토막을 멈추고 시작 말만(방송은 BangsongEngine 이 상태를 보고 멈춤)
        SoriEngine.shared.jeonhwaMeomchum()
        TomakDeutgi.shared.meomchugi()
        SoriEngine.shared.mal(mal)
        Girok.shared.namgi("gingeup_yocheong", ["g": g.rawValue])

        var where_ = ""
        var jari: [String: String] = [:]
        if let w = WichiEngine.shared.jigeum {
            where_ = String(format: "%.3f,%.3f", w.lat, w.lon)
            jari = ["lat": String(format: "%.6f", w.lat), "lon": String(format: "%.6f", w.lon)]
        }
        let meonjeo = (g == .haeseolsa) ? "haeseolsa" : "jiin"
        let target = (g == .jiin) ? (s?.k ?? "") : ""
        var q: [String: String] = ["a": "call", "room": room, "who": naIrum.isEmpty ? "길눈 이용자" : naIrum,
                                   "where": where_, "gil": malHan, "meonjeo": meonjeo, "galrae": g.rawValue, "target": target]
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 한 폰 표 — 같은 폰의 내 자봉 앱은 울리지 않게(나스가 가림)
        if !HanPon.gd.isEmpty { q["gd"] = HanPon.gd }
        if let y = YeojeongEngine.shared.jigeum {
            q["mok"] = y.mokjeok.ireum
            q["mlat"] = String(y.mokjeok.lat)
            q["mlon"] = String(y.mokjeok.lon)
        }
        var bureum: [String: String] = ["a": "bureum", "room": room, "gil": malHan, "meonjeo": meonjeo, "galrae": g.rawValue, "target": target]
        bureum.merge(jari) { a, _ in a }
        let r = room
        let owner = Jiin.shared.owner
        Task {
            // 나스 통화 중계(턴) 서버가 꺼져 있으면 켬 — 웹 길눈과 같게
            _ = try? await Tongsin.shared.getSae("/jungye/turn_ctl.php", ["k": "turn-260911-p7wq", "a": "kyeogi"])
            _ = try? await Tongsin.shared.getSae("jeom_db.php", bureum)
            // 지인은 먼저 찍어 두고(누구에게 가는지 서버가 알게) 그다음 부름
            if g == .jiin, let s = s {
                _ = try? await Tongsin.shared.getSae("/eyec/jiin.php", ["a": "jjik", "owner": owner, "id": s.id, "room": r])
            }
            // 2.504.0 (261217-I121) 서버가 쉬는 것과 통신이 안 되는 것을 가려 말함 — 오지 않을 답을 기다리거나 헛되이 다시 누르지 않게
            var ok = true; var seobeoSwim = false
            do { _ = try await Tongsin.shared.getSae(self.REL, q) } catch { ok = false; seobeoSwim = (error as? URLError)?.code == .badServerResponse }
            let swim = seobeoSwim, doem = ok
            await MainActor.run {
                guard self.sangtae == .yocheong, self.room == r else { return }
                if !doem {
                    self.kkeut(swim ? "보아드림 서비스를 연결하는 협회 서버가 지금 쉬고 있어 부르지 못했습니다. 다시 누르셔도 되지 않습니다. 급하시면 112나 119에, 아니면 가족이나 지인에게 전화하십시오." : "요청을 보내지 못했습니다. 통신을 확인하시고 다시 눌러 주십시오.")
                    return
                }
                self.jindoTimer?.invalidate()
                self.jindoTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.jindo() }
                self.jindo()
            }
        }
    }

    /// 요청 그만두기 / 통화 끊기
    func geumanhagi() {
        guard sangtae != .eopseum else { return }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 끊었다는 신호(bye)를 먼저 보내고 1.5초 뒤에 방을 닫음(a=hangup) —
        //   함께 보내면 방이 먼저 지워져 자봉이 끊긴 줄 모르던 일
        if pc != nil {
            sigPut(["t": "bye"])
            hangup(dwi: 1.5)
        } else {
            hangup()
        }
        kkeut(sangtae == .tonghwa ? "통화를 끊었습니다." : "요청을 그만두었습니다.")
    }

    func jeonhwa() {
        guard let s = saram else { return }
        let t = Jiin.shared.tel(s.id)
        guard !t.isEmpty, let u = URL(string: "tel:" + t) else { return }
        UIApplication.shared.open(u)
    }

    private func jindo() {
        guard sangtae == .yocheong, !room.isEmpty else { return }
        // 2.12.0 나스가 답하지 않아도 폰 시계로 한도를 지킴 — 요청이 끝없이 걸려 있지 않게
        if Date().timeIntervalSince(sijakTtae) >= (galrae == .jiin ? GinGeup.JIIN_HANDO : GinGeup.HANDO) + 10 {
            hangup()
            // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 전화번호가 있는 가족·지인일 때만 전화 말을 붙임
            kkeut(telItda ? "연결되지 못했습니다. 통신이 약할 수 있습니다. 다시 요청하시거나 전화를 거실 수 있습니다."
                          : "연결되지 못했습니다. 통신이 약할 수 있습니다. 다시 요청해 주십시오.")
            return
        }
        let r = room
        Task {
            guard let d = try? await Tongsin.shared.getSae(REL, ["a": "jindo", "room": r]),
                  let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (j["ok"] as? Bool) == true else { return }
            await MainActor.run { self.jindoBatda(j, r) }
        }
    }

    private func jindoBatda(_ j: [String: Any], _ r: String) {
        guard sangtae == .yocheong, r == room else { return }
        let s = Chatgi.su(j["secs"]) ?? Date().timeIntervalSince(sijakTtae)
        if let t = j["taken"] as? String, !t.trimmingCharacters(in: .whitespaces).isEmpty {
            jindoTimer?.invalidate()
            jindoTimer = nil
            sangtae = .yeongyeol
            UIApplication.shared.isIdleTimerDisabled = true; hwamyeonKyeoduim = true   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 잇는 동안·통화 중 화면이 잠겨 카메라가 멈추지 않게
            geul = "\(t) 님이 받으셨습니다. 연결 중입니다."
            SoriEngine.shared.mal("\(t) 님이 받으셨습니다. 카메라와 마이크를 켭니다.")
            Girok.shared.namgi("gingeup_badeum", [:])
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 3초 사이에 그만두고 새로 요청하셨으면 옛 방의 통화를 열지 않음(안드로이드와 같음)
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                guard let self = self, self.room == r else { return }
                self.tonghwaSijak()
            }
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 받으신 분이 받기를 놓으면(나스 taken 이 비면) 40초를 기다리지 않고 곧바로 마침
            badeunJikimTimer?.invalidate()
            badeunJikimTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.badeunJikim() }
            // 2.12.0 받으신 뒤 40초 안에 통화가 이어지지 않으면 마침
            DispatchQueue.main.asyncAfter(deadline: .now() + 40) {
                guard self.sangtae == .yeongyeol, self.room == r else { return }
                self.hangup()
                self.kkeut("통화를 연결하지 못했습니다. 다시 요청해 주십시오.")
            }
            return
        }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 받는 분이 거절하시면(나스 a=geojeol) 한도(가족·지인 40초, 그 밖 1분 30초)를 기다리지 않음 —
        //   지인 한 분이면 한 번의 거절로, 여럿에게 갔으면 울린 분(dae) 모두가 거절하셨을 때
        let geojeol = Int(Chatgi.su(j["geojeol"]) ?? 0)
        let daeSu = Int(Chatgi.su(j["dae"]) ?? 0)
        if galrae == .jiin && geojeol >= 1 {
            let nm = saram?.name ?? "가족·지인"
            hangup()
            Girok.shared.namgi("gingeup_geojeol", ["g": galrae.rawValue])
            neomgilkkaMutgi("\(nm) 님이 지금 받기 어렵다고 하셨습니다. 자원봉사자와 현장영상해설사에게 요청할까요?")
            return
        }
        if galrae != .jiin && daeSu > 0 && geojeol >= daeSu {
            hangup()
            kkeut("\(galrae.ireum)가 지금 받기 어렵다고 하셨습니다. 다른 갈래를 고르시거나 잠시 뒤 다시 호출해 주십시오.")
            Girok.shared.namgi("gingeup_geojeol", ["g": galrae.rawValue, "n": geojeol])
            return
        }
        if galrae == .jiin {
            let nm = saram?.name ?? "가족·지인"
            if s >= 15 && !telMal {
                telMal = true
                let tel = saram.map { Jiin.shared.tel($0.id) } ?? ""
                SoriEngine.shared.mal("\(nm) 님이 아직 받지 않으셨습니다. 계속 요청 중입니다." + (tel.isEmpty ? "" : " 전화로 하시려면 전화 걸기를 누르십시오."))
            }
            let targetOn = (j["targetOn"] as? Bool) ?? ((j["targetOn"] as? Int).map { $0 != 0 } ?? true)
            if cheot && !targetOn && !junbiMal {
                junbiMal = true
                SoriEngine.shared.mal("\(nm) 님은 아직 자봉 앱으로 받기를 켜지 않으셨거나 받지 않기로 해 두셔서 신호가 닿지 않을 수 있습니다.")
            }
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 신호가 닿지 않는 지인(받기를 꺼 두셨거나 같은 폰의 내 자봉 앱)이면
            //   40초를 말없이 기다리지 않고 10초 뒤 자원봉사자와 현장영상해설사에게 넘길지 여쭘(받으신 분이 있으면 위에서 이미 이음)
            if targetOn {
                targetEopTtae = nil
            } else if targetEopTtae == nil {
                targetEopTtae = s
            }
            if let t0 = targetEopTtae, s - t0 >= 10 {
                hangup()
                Girok.shared.namgi("gingeup_target_eopseum", [:])
                neomgilkkaMutgi("\(nm) 님께 지금 연결할 수 없습니다. 자원봉사자와 현장영상해설사에게 요청할까요?")
                return
            }
            if s >= GinGeup.JIIN_HANDO {
                hangup()
                neomgilkkaMutgi("\(nm) 님이 받지 않으십니다. 자원봉사자와 현장영상해설사에게 요청할까요?")
                return
            }
        } else {
            let n = Int(Chatgi.su(j["dae"]) ?? 0)
            geul = n > 0 ? "\(galrae.ireum) \(n)분께 호출 중입니다." : "지금 받으실 수 있는 \(galrae.ireum)가 없습니다."
            if cheot && n == 0 {
                hangup()
                kkeut("지금 받으실 수 있는 \(galrae.ireum)가 없습니다. 다른 갈래를 고르시거나 잠시 뒤 다시 호출해 주십시오." + GinGeup.bamMal)
                return
            }
            if s >= GinGeup.HANDO {
                hangup()
                kkeut("\(galrae.ireum)와 연결되지 못했습니다. 다른 갈래를 고르시거나 다시 호출해 주십시오." + GinGeup.bamMal)
                return
            }
            // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 1분 30초 가운데 30초쯤에 한 번만 — 말없이 오래 기다리지 않게
            if s >= 30 && !jungganMal && n > 0 {
                jungganMal = true
                SoriEngine.shared.mal("\(galrae.ireum) \(n)분께 계속 요청 중입니다.")
            }
        }
        cheot = false
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) dwi 초 뒤에 방을 닫을 수 있게 — 끊었다는 신호(bye)가 먼저 닿도록
    private func hangup(dwi: Double = 0) {
        let r = room
        guard !r.isEmpty else { return }
        let rel = REL
        let bonae: () -> Void = { _ = Task { _ = try? await Tongsin.shared.getSae(rel, ["a": "hangup", "room": r]) } }
        if dwi > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + dwi, execute: bonae)
        } else {
            bonae()
        }
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 가족·지인께 닿지 않았을 때 — 자원봉사자와 현장영상해설사에게 넘길지 여쭙고,
    ///   말로 하기에도 「네·아니요」 물음으로 걸어 둠(다 여쭌 뒤 마이크를 한 번 엶). 단추(예·아니요)는 그대로
    private func neomgilkkaMutgi(_ mal: String) {
        kkeut(mal)
        neomgilkka = true
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 2분이 지나면 물음을 거둠(말로 하기의 물음도 2분)
        let t = Date()
        neomgilkkaTtae = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 121) { [weak self] in
            guard let self = self, self.neomgilkkaTtae == t else { return }
            self.neomgilkkaSalpigi()
        }
        MalHagi.shared.neomgilkkaMutgi(mal)
    }

    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 넘길지 여쭌 지 2분이 지났으면 물음과 그 글을 거둠
    func neomgilkkaSalpigi() {
        guard neomgilkka, sangtae == .eopseum, Date().timeIntervalSince(neomgilkkaTtae) >= 120 else { return }
        neomgilkka = false
        geul = ""
    }

    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 지금 요청한 가족·지인께 전화번호가 있는가
    private var telItda: Bool {
        guard galrae == .jiin, let s = saram else { return false }
        return !Jiin.shared.tel(s.id).isEmpty
    }

    /// 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 받을 분이 없거나 연결되지 못했을 때 덧붙이는 말
    static let bamMal = " 자원봉사자와 현장영상해설사는 스스로 정하신 요일과 시간에만 받으십니다."

    /// 지금 받을 수 있는 분 수(-1 은 아직 모름) — 요청하시기 전에 단추 이름에 담음
    @Published var suHaebong = -1
    @Published var suHaeseolsa = -1
    static func suMal(_ n: Int) -> String { n < 0 ? "" : n == 0 ? " — 지금은 받을 수 있는 분이 없습니다" : " — 지금 받을 수 있는 분 \(n)분" }
    func suSalpigi() async {
        var q = ["a": "su"]
        if !HanPon.gd.isEmpty { q["gd"] = HanPon.gd }
        guard let dt = try? await Tongsin.shared.getSae(REL, q), let j = try? JSONSerialization.jsonObject(with: dt) as? [String: Any], (j["ok"] as? Bool) == true else { return }
        let a = (j["haebong"] as? Int) ?? -1, b = (j["haeseolsa"] as? Int) ?? -1
        await MainActor.run { self.suHaebong = a; self.suHaeseolsa = b }
    }

    /// 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 말로 하기에서 요청할 때 — 길 찾기 탭의 영상통화서비스 화면을 엶(끊기 단추가 바로 보이게, 안드로이드와 같게)
    func hwamyeonYeolgi() {
        TabGil.shared.tab = 0
        GilGil.shared.cheotHwamyeon()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { GilGil.shared.path.append(GilHwamyeon.gingeup) }
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 받으신 분이 받기를 놓았는지(자봉이 받기를 확인하지 못했거나 기다리는 사이 끊으면
    ///   나스 a=geojeol 로 taken 을 비움), 방이 닫혔는지 살핌 — 통화가 이어지면(tonghwa) 그침
    private func badeunJikim() {
        guard sangtae == .yeongyeol, !room.isEmpty else {
            badeunJikimTimer?.invalidate(); badeunJikimTimer = nil
            return
        }
        guard !badeunJikimJung else { return }
        badeunJikimJung = true
        let r = room
        Task {
            let d = try? await Tongsin.shared.getSae(REL, ["a": "jindo", "room": r])
            await MainActor.run {
                self.badeunJikimJung = false
                guard self.sangtae == .yeongyeol, self.room == r, let d = d,
                      let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (j["ok"] as? Bool) == true else { return }
                let sal = (j["sal"] as? Bool) ?? ((j["sal"] as? Int).map { $0 != 0 } ?? true)
                // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 받은 분이 스스로 놓아 주었을 때(나스 pulrim = geojeol)만 끝냄 —
                //   살아 있음 신호를 보내지 않는 옛 판 자봉은 25초 뒤 나스가 받은 분을 지우므로, 빈 taken 만으로는 끝내지 않음
                let noeum = ((j["pulrim"] as? String) ?? "") == "geojeol" && ((j["taken"] as? String) ?? "").trimmingCharacters(in: .whitespaces).isEmpty
                if !sal || noeum {
                    self.hangup()
                    Girok.shared.namgi("gingeup_badeun_noeum", ["sal": sal])
                    self.kkeut("받으신 분과 연결되지 못했습니다. 다시 요청해 주십시오.")
                }
            }
        }
    }

    // MARK: 2.94.0 (261017-I48, 이사장님 승인 2026-10-17) 내 자리 보내기 — 받는 분 화면에 주소·국가지점번호·바라보는 쪽·빠르기·지도
    private func jariSijak() {
        jariBonaem = true
        jariTimer?.invalidate()
        jariTimer = Timer.scheduledTimer(withTimeInterval: 8, repeats: true) { [weak self] _ in self?.jariBonae() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.jariBonae() }
    }

    func jariBonaegiBakkugi() {
        jariBonaem.toggle()
        SoriEngine.shared.mal(jariBonaem ? "내 자리를 다시 보냅니다." : "내 자리를 보내지 않습니다. 받는 분은 지금 어디 계신지 모르십니다.")
        if jariBonaem { jariBonae() }
    }

    private func jariBonae() {
        guard jariBonaem, sangtae != .eopseum, !room.isEmpty, let w = WichiEngine.shared.jigeum else { return }
        var q: [String: String] = ["a": "jari", "room": room,
                                   "la": String(format: "%.6f", w.lat), "lo": String(format: "%.6f", w.lon),
                                   "acc": String(Int(w.ochae)), "bang": w.banghyang >= 0 ? String(Int(w.banghyang)) : "",
                                   "sok": w.sokdo > 0 ? String(format: "%.1f", w.sokdo) : "0"]
        q["jj"] = Jijeom.geul(w.lat, w.lon) ?? ""
        Task { _ = try? await Tongsin.shared.getSae(REL, q) }
    }

    private func kkeut(_ mal: String) {
        jariTimer?.invalidate(); jariTimer = nil   // 2.94.0
        let tonghwaYeollim = pc != nil   // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16)
        jindoTimer?.invalidate()
        jindoTimer = nil
        badeunJikimTimer?.invalidate()
        badeunJikimTimer = nil
        sigTimer?.invalidate()
        sigTimer = nil
        kameraJikim?.invalidate()   // 2.104.0
        kameraJikim = nil
        kameraGwanchalHaeje()
        capturer?.stopCapture()
        capturer = nil
        angyeongKkeugi()
        angyeongAnSseum = false
        if let o = angyeongGwanchal { NotificationCenter.default.removeObserver(o); angyeongGwanchal = nil }
        segi = nil
        naeVSrc = nil
        naeVTrack = nil
        naeATrack = nil
        kameraGidarim = false; kameraGidarimTimer?.invalidate(); kameraGidarimTimer = nil   // 2.516.10
        if let o = apGwanchal { NotificationCenter.default.removeObserver(o); apGwanchal = nil }
        kameraSangtae = ""
        kameraJunbiMal = ""
        kameraAllimHam = false
        pc?.close()
        pc = nil
        room = ""
        sangtae = .eopseum
        SoriEngine.shared.tonghwaJung = false
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 화면 잠김을 되돌리고, 통화를 열었으면 스피커 돌림과 소리 자리를 길눈 말소리 자리로 되돌림
        if hwamyeonKyeoduim { UIApplication.shared.isIdleTimerDisabled = false; hwamyeonKyeoduim = false }
        if tonghwaYeollim {
            let ss = AVAudioSession.sharedInstance()
            try? ss.overrideOutputAudioPort(.none)
            if !MalDeutgi.shared.dolgoItda && !RemoteDanchu.shared.kyeojim {
                SoriGirok.nuga = "gingeup"   // 2.126.0 소리 방식을 누가 바꿨는지 기록
                try? ss.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
            }
        }
        geul = mal
        SoriEngine.shared.mal(mal)
        Girok.shared.namgi("gingeup_kkeut", [:])
        if tonghwaYeollim { TonghwaDwi.shared.kkeut() }
    }

    // MARK: 화상통화

    private func tonghwaSijak() {
        guard sangtae == .yeongyeol, !room.isEmpty else { return }
        AVCaptureDevice.requestAccess(for: .video) { kOk in
            AVAudioSession.sharedInstance().requestRecordPermission { mOk in
                // 2.104.0 (261024-I58) 카메라·마이크 허락을 기록에 남김 — 영상이 가지 않을 때 까닭을 가리려고
                Girok.shared.namgi("gingeup_kamera", ["dan": "heorak_tonghwa", "kamera": kOk, "maik": mOk])
                DispatchQueue.main.async { self.tonghwaIeum() }
            }
        }
    }

    private func tonghwaIeum() {
        guard sangtae == .yeongyeol else { return }
        SoriEngine.shared.tonghwaJung = true
        // 2.86.0 / 2.56.0 (261016-I40 / 261016-A44, 이사장님 승인 2026-10-16) 통화가 열리면 하던 길눈 말·목소리 토막을 곧바로 멈춤(안드로이드와 같게)
        SoriEngine.shared.jeonhwaMeomchum()
        TomakDeutgi.shared.meomchugi()
        let f = GinGeup.factory
        let cfg = RTCConfiguration()
        cfg.iceServers = IceJuso.servers   // 2.43.0 나스 설정 쪽지에서
        cfg.sdpSemantics = .unifiedPlan
        cfg.continualGatheringPolicy = .gatherContinually
        let c = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: ["DtlsSrtpKeyAgreement": "true"])
        let pOpt: RTCPeerConnection? = f.peerConnection(with: cfg, constraints: c, delegate: self)
        guard let p = pOpt else {
            kkeut("통화를 열지 못했습니다. 다시 요청해 주십시오.")
            return
        }
        pc = p
        let aSrc = f.audioSource(with: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil))
        let aTr = f.audioTrack(with: aSrc, trackId: "a0")
        naeATrack = aTr
        p.add(aTr, streamIds: ["s0"])
        let vSrc = f.videoSource()
        let vTr = f.videoTrack(with: vSrc, trackId: "v0")
        naeVSrc = vSrc
        naeVTrack = vTr
        let vSender = p.add(vTr, streamIds: ["s0"])
        // 2.516.16 (할일장 대클 20번, 이사장님 12-28 22시 16분 「1,2 모두」) 22시 8분 통화 영상이 가로 300쯤으로 작게 갔던 일 —
        //   해설사께는 또렷함이 먼저: 그림 크기는 지키고(장 수를 줄임), 보내는 양 위쪽을 2.5메가로. 이어진 뒤에도 두 번 더 맞춤
        if let vs = vSender {
            let matchum = { [weak vs] in
                guard let vs = vs else { return }
                let pr = vs.parameters
                pr.degradationPreference = NSNumber(value: RTCDegradationPreference.maintainResolution.rawValue)
                for e in pr.encodings { e.maxBitrateBps = NSNumber(value: 2_500_000); e.minBitrateBps = NSNumber(value: 600_000) }
                vs.parameters = pr
            }
            matchum()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: matchum)
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { matchum(); Girok.shared.namgi("gingeup_hwajil", ["deul": vs.parameters.encodings.count]) }
        }
        // 2.104.0 (261024-I58, 이사장님 지시 2026-10-24) 카메라를 켜고, 켜졌는지·실제로 찍히는지 살핌(못 켜면 화질을 낮춰 다시, 그래도 안 되면 앞 카메라로)
        segi = KameraSegi(vSrc)
        // 2.104.0 길눈의 다른 카메라 기능(문 찾기·글자 읽기·사람 감지·계단·턱 알림 등)이 카메라를 쥐고 있으면 통화 영상이 막힘 — 통화 전에 모두 멈춤
        GinGeup.kameraGineungMeomchum()
        UIApplication.shared.isIdleTimerDisabled = true; hwamyeonKyeoduim = true   // 위 기능들이 끄면서 화면 잠김을 되돌리므로 다시 막음
        // 앱이 뒤에 있다가 앞으로 오면, 기다리던 카메라를 켜거나 멈춘 카메라를 다시 살핌
        if let o = apGwanchal { NotificationCenter.default.removeObserver(o) }
        apGwanchal = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self, self.pc != nil else { return }
            if self.kameraGidarim || self.capturer == nil {
                Girok.shared.namgi("gingeup_kamera", ["dan": "ap_dasi"])
                self.kameraKyeogi(0)
            }
        }
        kameraKyeogi(0)
        sigN = 0
        sigTimer?.invalidate()
        sigTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.sigPoll() }
        offerBonaegi(iceRestart: false)
        geul = "도와주실 분과 연결 중입니다."
        Girok.shared.namgi("gingeup_tonghwa_sijak", [:])
    }

    /// 가로가 목표(처음 1280, 다시 켤 때 640)에 얼마나 가까운가(작을수록 가까움)
    private static func pok(_ f: AVCaptureDevice.Format, _ mokpyo: Int = 1280) -> Int {
        let w = Int(CMVideoFormatDescriptionGetDimensions(f.formatDescription).width)
        return abs(w - mokpyo)
    }

    // MARK: 2.104.0 (261024-I58, 이사장님 지시 2026-10-24) 카메라 — 허락 살피기, 켜기와 다시 켜기, 찍히는지 지키기, 알림, 기록

    /// 화상통화가 카메라를 쓰는 중인가(잇는 중·통화 중) — 이때는 다른 카메라 기능이 켜지지 않게
    var kameraSseuneunJung: Bool { pc != nil && (sangtae == .yeongyeol || sangtae == .tonghwa) }

    static func kameraGineungMeomchum() {
        var kkeun: [String] = []
        if MunChatgi.shared.kyeojim { kkeun.append("mun") }
        if TeokAllim.shared.kyeojim { kkeun.append("teok") }
        if SaramGamji.shared.kyeojim { kkeun.append("saram") }
        TonghwaDwi.shared.sijak()   // 2.515.0 빌드 7 (이사장님 12-23 18시 46분) 통화 뒤 카메라 눈으로 돌아가게 — 감기 전에
        BogiNun.shared.kkeugi(malHagi: false)   // 2.511.0
        MunChatgi.shared.kkeugi(malHagi: false)
        TeokAllim.shared.kkeugi(malHagi: false)
        ApGeori.shared.kkeugi(malHagi: false)   // 2.515.0 빌드 8 앞 거리 재기
        JipyeSaek.shared.kkeugi(malHagi: false)
        Hanmadi.shared.kkeugi(malHagi: false)
        SaramGamji.shared.kkeugi(malHagi: false)
        BitAlgi.shared.kkeugi(malHagi: false)
        GarikiIlgi.shared.kkeugi(malHagi: false)
        GeulIlgi.shared.kkeugi(malHagi: false)
        SangpumIlgi.shared.kkeugi(malHagi: false)
        Girok.shared.namgi("gingeup_kamera", ["dan": "dareun_meomchum", "kkeun": kkeun.joined(separator: ",")])
    }

    static func heorakIreum(_ s: AVAuthorizationStatus) -> String {
        switch s {
        case .authorized: return "heorak"
        case .denied: return "geobu"
        case .restricted: return "makhim"
        case .notDetermined: return "moreum"
        @unknown default: return "moreum2"
        }
    }

    /// 요청할 때 미리 — 허락되어 있으면 true, 꺼져 있으면 false, 아직 묻지 않았으면 허락 창을 띄우고 nil
    private func kameraHeorakMiri() -> Bool? {
        let st = AVCaptureDevice.authorizationStatus(for: .video)
        Girok.shared.namgi("gingeup_kamera", ["dan": "heorak", "s": GinGeup.heorakIreum(st)])
        switch st {
        case .authorized:
            kameraMakhim = false
            return true
        case .notDetermined:
            kameraMakhim = false
            AVCaptureDevice.requestAccess(for: .video) { ok in
                Girok.shared.namgi("gingeup_kamera", ["dan": "heorak_dap", "ok": ok])
                DispatchQueue.main.async { self.kameraMakhim = !ok }
            }
            return nil
        default:
            kameraMakhim = true
            return false
        }
    }

    /// 0: 뒤 카메라 가로 1280 / 1: 뒤 카메라 가로 640 / 2: 앞 카메라. 켜지 못하거나 4초 동안 한 장도 찍히지 않으면 다음 차례로
    private func kameraKyeogi(_ chasu: Int) {
        guard pc != nil, segi != nil else { return }
        angyeongGwanchalDalgi()
        // 2.515.0 빌드 5 메타 안경을 켜 두셨으면 현장영상해설사가 안경 눈(대표님 눈높이)으로 보게 함 — 손을 쓰지 않고
        if chasu == 0, !angyeongAnSseum, angyeongKyeogi() { return }
        angyeongKkeugi()
        kameraChasu = chasu
        kameraJikim?.invalidate()
        kameraJikim = nil
        kameraGwanchalHaeje()
        // 아이폰은 앱이 앞에 있을 때만 카메라를 열어 줌 — 화면이 잠겼거나 다른 앱이 앞에 있으면 기다렸다가 앞으로 오면 켬(다음 차례로 넘기지 않음)
        // 2.516.10 (이사장님 12-27 21시 34분 「두 번째 통화에 왜 카메라가 켜지지 않았는지 확실히」) 18시 55분 전화를 끊고 12초 뒤 청하신 통화에서
        //   앱이 뒤로 가지도 잠기지도 않은 「멈칫한 상태(inactive)」였는데 기다리기만 하다 3분 동안 영상이 없던 일
        //   — 완전히 뒤로 간 때만 기다리고, 멈칫한 상태면 먼저 켜 봄. 기다리는 동안은 1초마다 살펴 앞에 오는 순간 켬
        let apSt = UIApplication.shared.applicationState
        if apSt == .background {
            kameraGidarimSijak(chasu, apSt)
            return
        }
        if apSt == .inactive { Girok.shared.namgi("gingeup_kamera", ["dan": "meomchit_sido", "chasu": chasu]) }
        kameraGidarim = false; kameraGidarimTimer?.invalidate(); kameraGidarimTimer = nil
        // 앞 카메라 세션이 다 멈춘 뒤에 새로 켬(두 세션이 겹치지 않게)
        if let old = capturer {
            capturer = nil
            old.stopCapture { [weak self] in DispatchQueue.main.async { self?.kameraKyeogiSok(chasu) } }
            return
        }
        kameraKyeogiSok(chasu)
    }

    private func kameraKyeogiSok(_ chasu: Int) {
        guard pc != nil, let seg = segi, capturer == nil else { return }
        let st = AVCaptureDevice.authorizationStatus(for: .video)
        guard st == .authorized else {
            Girok.shared.namgi("gingeup_kamera", ["dan": "heorak_eopseum", "s": GinGeup.heorakIreum(st)])
            kameraMakhim = true
            kameraMotham("길눈의 카메라 허락이 꺼져 있어 영상이 가지 않습니다. 말소리만 이어집니다. 통화를 마치신 뒤 아이폰 설정의 길눈에서 카메라를 켜 주십시오.")
            return
        }
        let devs = RTCCameraVideoCapturer.captureDevices()
        // 2.516.14 할일장 49 (이사장님 12-28 15시 53분·55분) 보아드림 영상을 가로(16:9)로 — 넓은 각(0.5배) 카메라가 있으면 그것으로 찍어 옆 넓이를 넓힘(처음 켤 때만)
        let neolgeun = chasu == 0 ? AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) : nil
        let dwi = neolgeun ?? (devs.first { $0.position == .back })
        let ap = devs.first { $0.position == .front }
        let devOpt: AVCaptureDevice? = chasu >= 2 ? (ap ?? dwi) : (dwi ?? ap ?? devs.first)
        guard let d = devOpt else {
            Girok.shared.namgi("gingeup_kamera", ["dan": "jangchi_eopseum", "su": devs.count])
            kameraMotham("카메라를 찾지 못해 영상이 가지 않습니다. 말소리만 이어집니다.")
            return
        }
        let mokpyo = chasu == 0 ? (neolgeun != nil ? 1920 : 1280) : 640   // 2.516.14 가로 띠로 자르므로 넓은 각은 더 큰 장으로
        let formats = RTCCameraVideoCapturer.supportedFormats(for: d)
        guard let fmt = formats.min(by: { GinGeup.pok($0, mokpyo) < GinGeup.pok($1, mokpyo) }) else {
            Girok.shared.namgi("gingeup_kamera", ["dan": "hyeongsik_eopseum", "chasu": chasu])
            daeumKamera()
            return
        }
        let maxFps = fmt.videoSupportedFrameRateRanges.map { $0.maxFrameRate }.max() ?? 24
        let fps = Int(max(1, min(24, maxFps)))
        let gaRo = Int(CMVideoFormatDescriptionGetDimensions(fmt.formatDescription).width)
        let dwiYeobu = d.position == .back
        let cap = RTCCameraVideoCapturer(delegate: seg)
        capturer = cap
        kameraGwanchal(cap)
        let su0 = seg.su
        kameraSangtae = "카메라를 켜는 중입니다."
        cap.startCapture(with: d, format: fmt, fps: fps) { [weak self] err in
            DispatchQueue.main.async {
                guard let self = self, self.capturer === cap else { return }
                if let err = err {
                    Girok.shared.namgi("gingeup_kamera", ["dan": "kyeogi_silpae", "chasu": chasu, "e": err.localizedDescription, "ap": GinGeup.apSangtae()])
                    // 2.516.10 앱이 앞에 있지 않아 못 켠 것이면 다음 카메라로 넘기지 않고 기다렸다 다시
                    if UIApplication.shared.applicationState != .active { self.capturer = nil; self.kameraGidarimSijak(chasu, UIApplication.shared.applicationState); return }
                    self.daeumKamera()
                    return
                }
                Girok.shared.namgi("gingeup_kamera", ["dan": "kyeojim", "chasu": chasu, "garo": gaRo, "fps": fps, "dwi": dwiYeobu, "neolge": d.deviceType == .builtInUltraWideCamera])
                self.kameraJikim?.invalidate()
                self.kameraJikim = Timer.scheduledTimer(withTimeInterval: 4, repeats: false) { [weak self] _ in
                    guard let self = self, self.capturer === cap, let sg = self.segi else { return }
                    let n = sg.su - su0
                    if n > 0 {
                        self.kameraDoem(dwiYeobu, n)
                    } else {
                        Girok.shared.namgi("gingeup_kamera", ["dan": "jang_eopseum", "chasu": chasu, "ap": GinGeup.apSangtae()])
                        // 2.516.10 앱이 가려져 찍히지 않는 것이면 다른 카메라로 넘기지 않고 기다렸다 같은 카메라로
                        if UIApplication.shared.applicationState != .active { self.capturer?.stopCapture(); self.capturer = nil; self.kameraGidarimSijak(chasu, UIApplication.shared.applicationState); return }
                        self.daeumKamera()
                    }
                }
            }
        }
    }

    private func daeumKamera() {
        guard pc != nil else { return }
        if UIApplication.shared.applicationState != .active {
            kameraKyeogi(kameraChasu)   // 앱이 뒤에 있어 못 켠 것 — 차례를 넘기지 않고 기다림
            return
        }
        if kameraChasu < 2 {
            kameraKyeogi(kameraChasu + 1)
        } else {
            kameraGwanchalHaeje()
            capturer?.stopCapture()
            capturer = nil
            kameraMotham("카메라를 켜지 못해 영상이 가지 않습니다. 말소리만 이어집니다. 통화를 마치신 뒤 다시 요청해 주십시오.")
        }
    }

    private func kameraDoem(_ dwi: Bool, _ n: Int) {
        kameraSangtae = dwi ? "뒤쪽 카메라 영상이 가고 있습니다." : "뒤쪽 카메라가 켜지지 않아 앞쪽 카메라 영상이 가고 있습니다."
        Girok.shared.namgi("gingeup_kamera", ["dan": "jang_doem", "dwi": dwi, "jang": n, "chasu": kameraChasu])
        let mal = dwi ? "카메라가 켜졌습니다. 뒤쪽 카메라로 비추고 있습니다." : "뒤쪽 카메라가 켜지지 않아 앞쪽 카메라로 비추고 있습니다."
        if sangtae == .tonghwa { kameraAllim(mal) } else { kameraJunbiMal = mal }
    }

    // 2.516.10 기다림 — 1초마다 앱이 앞에 왔는지 살펴 곧바로 켬, 15초마다 보이스오버로 짧게 알림(통화 중엔 길눈 말소리를 내지 않으므로)
    private var kameraGidarimTimer: Timer?
    static func apSangtae() -> String { switch UIApplication.shared.applicationState { case .active: return "active"; case .inactive: return "inactive"; case .background: return "background"; @unknown default: return "moreum" } }
    private func kameraGidarimSijak(_ chasu: Int, _ st: UIApplication.State) {
        kameraGidarim = true
        if let old = capturer { old.stopCapture(); capturer = nil }
        Girok.shared.namgi("gingeup_kamera", ["dan": "gidarim", "chasu": chasu, "ap": GinGeup.apSangtae()])
        let mal = st == .background ? "길눈이 뒤로 가 있어 영상이 가지 않습니다. 화면을 켜고 길눈을 여시면 바로 영상이 갑니다." : "길눈 화면이 가려져 영상이 가지 않습니다. 화면을 한 번 눌러 주십시오."
        kameraAllimHam = false
        kameraMotham(mal)
        kameraGidarimTimer?.invalidate()
        var cho = 0
        kameraGidarimTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
            guard let self = self, self.pc != nil, self.kameraGidarim else { t.invalidate(); return }
            cho += 1
            let st2 = UIApplication.shared.applicationState
            if st2 == .active || (st2 == .inactive && cho % 5 == 0) {
                Girok.shared.namgi("gingeup_kamera", ["dan": "gidarim_kkeut", "ap": GinGeup.apSangtae(), "cho": cho])
                t.invalidate(); self.kameraGidarimTimer = nil
                self.kameraKyeogi(chasu)
                return
            }
            if cho % 15 == 0 { UIAccessibility.post(notification: .announcement, argument: st2 == .background ? "길눈을 열어 주십시오. 영상이 가지 않습니다." : "길눈 화면을 한 번 눌러 주십시오. 영상이 가지 않습니다.") }
        }
    }

    private func kameraMotham(_ mal: String) {
        kameraSangtae = mal
        if sangtae == .tonghwa { kameraAllim(mal) } else { kameraJunbiMal = mal }
    }

    /// 통화 중에는 길눈 말소리를 내지 않으므로(이사장님 지시) 보이스오버로 한 번만 알림
    private func kameraAllim(_ mal: String) {
        guard !kameraAllimHam else { return }
        kameraAllimHam = true
        UIAccessibility.post(notification: .announcement, argument: mal)
    }

    /// 아이폰이 카메라를 멈추게 한 일(다른 앱이 카메라를 씀 등)과 카메라 오류를 기록에 남김
    private func kameraGwanchal(_ cap: RTCCameraVideoCapturer) {
        kameraGwanchalHaeje()
        let nc = NotificationCenter.default
        let s = cap.captureSession
        kameraGwanchalja.append(nc.addObserver(forName: Notification.Name("AVCaptureSessionWasInterruptedNotification"), object: s, queue: .main) { [weak self] n in
            let r = (n.userInfo?["AVCaptureSessionInterruptionReasonKey"] as? NSNumber)?.intValue ?? -1
            Girok.shared.namgi("gingeup_kamera", ["dan": "kkeunkim", "iyu": r])
            guard let self = self else { return }
            self.kameraJikim?.invalidate()   // 멈춘 동안 차례를 넘기지 않음
            self.kameraJikim = nil
            self.kameraSangtae = (r == 1) ? "화면이 잠겨 카메라가 멈췄습니다. 화면을 켜고 길눈을 여시면 다시 영상이 갑니다." : "카메라가 잠시 멈췄습니다."
        })
        kameraGwanchalja.append(nc.addObserver(forName: Notification.Name("AVCaptureSessionInterruptionEndedNotification"), object: s, queue: .main) { [weak self] _ in
            Girok.shared.namgi("gingeup_kamera", ["dan": "kkeunkim_kkeut"])
            guard let self = self, let sg = self.segi, self.capturer === cap else { return }
            self.kameraSangtae = "카메라가 다시 켜졌습니다."
            // 다시 찍히는지 4초 뒤 살핌 — 그래도 안 찍히면 처음부터 다시 켬
            let su0 = sg.su
            self.kameraJikim?.invalidate()
            self.kameraJikim = Timer.scheduledTimer(withTimeInterval: 4, repeats: false) { [weak self] _ in
                guard let self = self, self.capturer === cap, let sg2 = self.segi else { return }
                if sg2.su > su0 { self.kameraSangtae = "카메라 영상이 다시 가고 있습니다." } else { self.kameraKyeogi(0) }
            }
        })
        kameraGwanchalja.append(nc.addObserver(forName: Notification.Name("AVCaptureSessionRuntimeErrorNotification"), object: s, queue: .main) { n in
            let e = (n.userInfo?["AVCaptureSessionErrorKey"] as? NSError)?.localizedDescription ?? ""
            Girok.shared.namgi("gingeup_kamera", ["dan": "oryu", "e": e])
        })
    }

    private func kameraGwanchalHaeje() {
        for o in kameraGwanchalja { NotificationCenter.default.removeObserver(o) }
        kameraGwanchalja = []
    }

    // MARK: 2.515.0 빌드 5 메타 안경 눈으로 통화 (이사장님 261222 18시 49분 승인)

    /// 통화 중에 안경을 켜거나 끄시면 영상을 바꿈
    private func angyeongGwanchalDalgi() {
        #if META_ANGYEONG
        guard angyeongGwanchal == nil else { return }
        angyeongGwanchal = NotificationCenter.default.addObserver(forName: MetaNun.bakkwimAllim, object: nil, queue: .main) { [weak self] _ in
            guard let self = self, self.pc != nil else { return }
            let kyeojim = MainActor.assumeIsolated { MetaNun.shared.kkiwojim }
            if kyeojim && self.angyeongCap == nil { self.angyeongAnSseum = false; self.kameraKyeogi(0) }
            else if !kyeojim && self.angyeongCap != nil { self.angyeongKkeugi(); self.kameraKyeogi(0) }
        }
        #endif
    }

    /// 안경 장면을 영상 자리로 — 안경을 켜 두지 않았으면 false
    private func angyeongKyeogi() -> Bool {
        #if META_ANGYEONG
        guard let seg = segi else { return false }
        if angyeongCap != nil { return true }
        if let old = capturer { capturer = nil; kameraGwanchalHaeje(); old.stopCapture() }
        let cap = RTCVideoCapturer(delegate: seg)
        let ok = MainActor.assumeIsolated { MetaNun.shared.tonghwaKyeogi({ [weak seg] pb in
            guard let seg = seg else { return }
            let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb)
            let buf = RTCCVPixelBuffer(pixelBuffer: pb)
            let ns = Int64(CACurrentMediaTime() * 1_000_000_000)
            let f = RTCVideoFrame(buffer: buf, rotation: w > h ? ._90 : ._0, timeStampNs: ns)
            seg.capturer(cap, didCapture: f)
        }, silpae: { [weak self] in
            DispatchQueue.main.async {
                guard let self = self, self.angyeongCap === cap else { return }
                Girok.shared.namgi("gingeup_kamera", ["dan": "angyeong_kkeunkim"])
                self.angyeongCap = nil
                self.angyeongAnSseum = true
                self.kameraKyeogi(0)
            }
        }) }
        guard ok else { return false }
        angyeongCap = cap
        kameraChasu = 0
        kameraSangtae = "메타 안경 카메라를 켜는 중입니다."
        Girok.shared.namgi("gingeup_kamera", ["dan": "angyeong_kyeogi"])
        // 25초 안에 안경 장면이 한 장도 가지 않으면 폰 카메라로(안경을 찾고 잇는 데 시간이 걸림)
        let su0 = seg.su
        kameraJikim?.invalidate()
        kameraJikim = Timer.scheduledTimer(withTimeInterval: 25, repeats: false) { [weak self] _ in
            guard let self = self, self.angyeongCap === cap, let sg = self.segi else { return }
            let n = sg.su - su0
            if n > 0 {
                self.kameraSangtae = "메타 안경 카메라 영상이 가고 있습니다. 해설사가 보시는 쪽을 함께 봅니다."
                Girok.shared.namgi("gingeup_kamera", ["dan": "angyeong_doem", "jang": n])
                let mal = "메타 안경 카메라로 비추고 있습니다. 보시는 쪽을 해설사가 함께 봅니다."
                if self.sangtae == .tonghwa { self.kameraAllim(mal) } else { self.kameraJunbiMal = mal }
            } else {
                Girok.shared.namgi("gingeup_kamera", ["dan": "angyeong_jang_eopseum"])
                self.angyeongKkeugi()
                self.angyeongAnSseum = true
                self.kameraKyeogi(0)
            }
        }
        return true
        #else
        return false
        #endif
    }

    private func angyeongKkeugi() {
        #if META_ANGYEONG
        guard angyeongCap != nil else { return }
        angyeongCap = nil
        MainActor.assumeIsolated { MetaNun.shared.tonghwaKkeugi() }
        #endif
    }

    /// 통화가 이어진 뒤 실제로 나간 영상 장 수·크기를 기록에 남김(받는 쪽 자봉 앱도 받은 장 수를 남김)
    private func tonggyeNamgi(_ ttae: String) {
        guard let p = pc else { return }
        let kamJang = segi?.su ?? 0
        p.statistics { r in
            var o: [String: Any] = ["ttae": ttae, "kamera_jang": kamJang]
            for (_, st) in r.statistics where st.type == "outbound-rtp" {
                guard (st.values["kind"] as? String) == "video" else { continue }
                if let v = st.values["framesEncoded"] { o["bonaen_jang"] = v }
                if let v = st.values["framesSent"] { o["bonaen_jang2"] = v }
                if let v = st.values["bytesSent"] { o["bonaen_baiteu"] = v }
                if let v = st.values["frameWidth"] { o["garo"] = v }
            }
            Girok.shared.namgi("gingeup_yeongsang", o)
        }
    }

    private func offerBonaegi(iceRestart: Bool) {
        guard let p = pc else { return }
        var m = ["OfferToReceiveAudio": "true", "OfferToReceiveVideo": "false"]
        if iceRestart { m["IceRestart"] = "true" }
        p.offer(for: RTCMediaConstraints(mandatoryConstraints: m, optionalConstraints: nil)) { [weak self] sdp, _ in
            guard let self = self, let sdp = sdp else { return }
            p.setLocalDescription(sdp) { _ in
                self.sigPut(["t": "offer", "sdp": sdp.sdp])
            }
        }
    }

    private func sigPut(_ m: [String: Any]) {
        guard !room.isEmpty, let d = try? JSONSerialization.data(withJSONObject: m) else { return }
        let r = room
        Task { _ = await Tongsin.shared.post(REL, ["a": "sig_put", "room": r, "to": "helper"], d) }
    }

    private func sigPoll() {
        guard pc != nil, !sigMutneun, !room.isEmpty else { return }
        sigMutneun = true
        let r = room
        let n = sigN
        Task {
            let d = try? await Tongsin.shared.getSae(REL, ["a": "sig_get", "room": r, "to": "caller", "n": String(n)])
            await MainActor.run {
                self.sigMutneun = false
                guard let d = d, r == self.room,
                      let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (j["ok"] as? Bool) == true else { return }
                if let cur = Chatgi.su(j["cur"]) { self.sigN = max(self.sigN, Int(cur)) }
                for x in (j["list"] as? [[String: Any]]) ?? [] {
                    if let m = x["msg"] as? [String: Any] { self.sinhoBatda(m) }
                }
            }
        }
    }

    private func sinhoBatda(_ m: [String: Any]) {
        guard let p = pc else { return }
        switch (m["t"] as? String) ?? "" {
        case "answer":
            guard let sdp = m["sdp"] as? String else { return }
            p.setRemoteDescription(RTCSessionDescription(type: .answer, sdp: sdp)) { _ in }
        case "ice":
            guard let c = m["c"] as? [String: Any], let cand = c["candidate"] as? String else { return }
            let idx = Int32(Chatgi.su(c["sdpMLineIndex"]) ?? 0)
            p.add(RTCIceCandidate(sdp: cand, sdpMLineIndex: idx, sdpMid: c["sdpMid"] as? String)) { _ in }
        case "bye":
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 받는 분이 끊으셨으면 방도 닫음(a=hangup) — 10분 동안 방이 남아 있던 일
            hangup()
            kkeut("도와주시던 분이 끊었습니다.")
        default:
            break
        }
    }

    private func iuGeotda() {
        guard sangtae != .tonghwa else { return }
        sangtae = .tonghwa
        geul = "통화 중입니다."
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        // 2.104.0 (261024-I58) 카메라 형편을 연결 알림에 함께(카메라가 아직이면 켜지는 대로 따로 한 번)
        var yeonMal = "연결되었습니다. 말씀하십시오."
        if !kameraJunbiMal.isEmpty {
            yeonMal = "연결되었습니다. " + kameraJunbiMal + " 말씀하십시오."
            kameraJunbiMal = ""
            kameraAllimHam = true
        }
        UIAccessibility.post(notification: .announcement, argument: yeonMal)
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in self?.tonggyeNamgi("8cho") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in self?.tonggyeNamgi("30cho") }
        // 이어폰이 없으면 스피커로 — 귀에 대지 않아도 들리게
        let s = AVAudioSession.sharedInstance()
        let georeum = s.currentRoute.outputs.contains { $0.portType == .builtInReceiver }
        if georeum { try? s.overrideOutputAudioPort(.speaker) }
        Girok.shared.namgi("gingeup_yeongyeol", [:])
    }

    // MARK: RTCPeerConnectionDelegate

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}
    func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
        let c: [String: Any] = ["candidate": candidate.sdp, "sdpMid": candidate.sdpMid ?? "0",
                                "sdpMLineIndex": Int(candidate.sdpMLineIndex)]
        DispatchQueue.main.async { self.sigPut(["t": "ice", "c": c]) }
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) {
        DispatchQueue.main.async {
            guard self.pc === peerConnection else { return }
            switch newState {
            case .connected, .completed:
                self.iuGeotda()
            case .failed:
                if !self.dasiHan {
                    self.dasiHan = true
                    self.geul = "연결이 막혀 한 번 더 연결하는 중입니다."
                    self.offerBonaegi(iceRestart: true)
                } else {
                    self.hangup()
                    self.kkeut("연결하지 못했습니다. 다시 요청해 주십시오.")
                }
            case .disconnected:
                self.geul = "연결이 잠시 끊겼습니다. 다시 연결하는 중입니다."
            default:
                break
            }
        }
    }
}

/// 2.104.0 (261024-I58, 이사장님 지시 2026-10-24) 카메라가 찍은 장을 세면서 영상 자리(RTCVideoSource)로 그대로 넘김 — 실제로 찍히는지 지키려고
final class KameraSegi: NSObject, RTCVideoCapturerDelegate {
    private let bon: RTCVideoSource
    private let jamgeum = NSLock()
    private var _su = 0
    init(_ b: RTCVideoSource) { bon = b }
    var su: Int { jamgeum.lock(); defer { jamgeum.unlock() }; return _su }
    func capturer(_ capturer: RTCVideoCapturer, didCapture frame: RTCVideoFrame) {
        jamgeum.lock(); _su += 1; jamgeum.unlock()
        bon.capturer(capturer, didCapture: KameraSegi.garo(frame))
    }

    /// 2.516.14 할일장 49 (이사장님 12-28 15시 55분) 보아드림 영상을 가로(16:9)로 — 세로로 든 폰 장면이면 가운데 가로 띠만 잘라 보냄(안경 장면도 같게)
    static func garo(_ f: RTCVideoFrame) -> RTCVideoFrame {
        guard let cv = f.buffer as? RTCCVPixelBuffer else { return f }
        let pb = cv.pixelBuffer
        let bw = Int(CVPixelBufferGetWidth(pb)), bh = Int(CVPixelBufferGetHeight(pb))
        guard bw > 0, bh > 0 else { return f }
        let doram = f.rotation == ._90 || f.rotation == ._270
        let dw = doram ? bh : bw, dh = doram ? bw : bh       // 보이는 모양의 가로·세로
        guard dw * 9 < dh * 16 - 16 else { return f }          // 이미 가로(16:9 넘게)면 그대로
        let th = (dw * 9 / 16) & ~1                             // 보이는 세로를 이만큼으로
        var cw = bw, ch = bh, cx = 0, cy = 0
        if doram { cw = th; cx = ((bw - th) / 2) & ~1 } else { ch = th; cy = ((bh - th) / 2) & ~1 }
        let nb = RTCCVPixelBuffer(pixelBuffer: pb, adaptedWidth: Int32(cw), adaptedHeight: Int32(ch), cropWidth: Int32(cw), cropHeight: Int32(ch), cropX: Int32(cx), cropY: Int32(cy))
        return RTCVideoFrame(buffer: nb, rotation: f.rotation, timeStampNs: f.timeStampNs)
    }
}
