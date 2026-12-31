// LVD 방송 아이폰(듣는 앱) — 영상으로 보기 (2.5.0판, 빌드 261024-LI7)
// 지금 나가는 인터넷 방송에 영상이 실려 있으면, 중계가 만들어 두는 HLS(조각 영상 목록, /hls/<sid>/index.m3u8)를
// AVKit 의 VideoPlayer 로 틉니다. 늦게 들어오셔도 지금 나가는 자리부터 영상과 소리가 나옵니다.
// - 맨 위와 맨 아래에 「뒤로」, 두 손가락 문지르기로도 첫 화면으로 돌아옵니다.
// - 보는 동안은 소리 듣기(Deut 의 mp3)를 쉬어 겹치지 않게 하고, 나오면 같은 방송을 계속 들려 드립니다.
// - 전화 따위로 소리가 끊기면(AVAudioSession 끊김) 영상을 멈추고, 끝나면 지금 자리부터 다시 틉니다.
import SwiftUI
import AVKit
import AVFoundation
import Combine
import UIKit

final class BogiTeulgae: ObservableObject {
    let player = AVPlayer()
    @Published private(set) var mal = ""
    @Published private(set) var dasiBoim = false   // 「영상 다시 연결하기」를 보일까
    private var sid = ""
    private var dasiSu = 0
    private var kkeunkim = false
    private var gamsi: AnyCancellable?
    private var kkeutGamsi: AnyCancellable?
    var naogi: (() -> Void)?   // 2.15.0 방송이 끝났을 때 첫 화면으로
    private var gidariJung = false   // 2.15.0 보내는 쪽이 잠시 멈춰 기다리는 중
    // 2.21.0 (261231 새방클, 이사장님 승인 23:40 「1」) 송출 폰이 화질을 낮추거나 잠시 소리만 보내면 방을 닫고 같은 이름으로 새 방을 엶 —
    //   그때 「끝났습니다」 하고 나가 버리던 것을, 같은 현장영상해설사·같은 제목의 새 방을 20초까지 찾아 따라감
    private var bonWho = ""
    private var bonJemok = ""
    private var ieoChatneun = false
    private var ieoSijak = Date.distantPast

    init() {
        NotificationCenter.default.addObserver(self, selector: #selector(kkeunkimBatgi(_:)), name: AVAudioSession.interruptionNotification, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    /// 바뀔 때만 한 번 알림
    private func allyeo(_ t: String) {
        guard t != mal else { return }
        mal = t
        UIAccessibility.post(notification: .announcement, argument: t)
    }

    func sijak(_ sid: String, jemok: String = "") {
        self.sid = sid
        dasiSu = 0
        ieoChatneun = false
        if let b = Deut.shared.bogiBang, b.id == sid { bonWho = b.who; bonJemok = b.jemok }   // 2.21.0
        if bonJemok.isEmpty { bonJemok = jemok }
        teulgi()
    }

    /// 지금 나가는 자리부터 틂 — 생방송이라 목록을 처음부터 다시 받음
    func teulgi() {
        guard !sid.isEmpty, let u = URL(string: Deut.JUNGYE + "/hls/" + (sid.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? sid) + "/index.m3u8") else {
            allyeo("볼 방송을 찾지 못했습니다. 뒤로 가서 다시 골라 주십시오."); return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [])
        try? AVAudioSession.sharedInstance().setActive(true)
        let it = AVPlayerItem(url: u)
        it.preferredForwardBufferDuration = 10
        // 2.13.0 (261123 새방클) 방송보다 10초쯤 늦게 틀어 여유를 둠 — 보내는 쪽 인터넷이 출렁여도 끊기지 않게(끊김보다 늦음이 나음)
        it.configuredTimeOffsetFromLive = CMTime(seconds: 10, preferredTimescale: 1)
        it.automaticallyPreservesTimeOffsetFromLive = true
        gamsi = it.publisher(for: \.status).receive(on: DispatchQueue.main).sink { [weak self] st in
            guard let s = self else { return }
            if st == .readyToPlay {
                s.dasiSu = 0; s.dasiBoim = false
                s.allyeo("영상으로 연결되었습니다.")
                BfbGirok.shared.namgi("bogi", ["mal": "영상 연결됨", "sid": s.sid])
            } else if st == .failed {
                s.jalmot()
            }
        }
        kkeutGamsi = NotificationCenter.default.publisher(for: .AVPlayerItemFailedToPlayToEndTime, object: it)
            .merge(with: NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime, object: it))
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.jalmot() }
        player.replaceCurrentItem(with: it)
        player.automaticallyWaitsToMinimizeStalling = true
        if !kkeunkim { player.play() }
        if mal.isEmpty { allyeo("영상을 불러오고 있습니다.") }
    }

    /// 끊김 — 세 번까지 저절로 다시 연결하고, 그래도 안 되면 다시 연결하기 단추
    private func jalmot() {
        BfbGirok.shared.namgi("bogi", ["mal": "영상 끊김", "sid": sid])
        if kkeunkim { return }
        // 2.15.0 (261128 새방클) 다시 연결하기 전에 방송이 아직 살아 있는지 중계에 물음 — 보내는 쪽이 멈췄는데 남은 영상 조각을 35~40초마다 되풀이해 틀던 일(11-28 볼권리 8차)
        // 2.15.0 보완: 방이 닫혔을 때만 첫 화면으로. 방은 열려 있는데 조각이 45초 넘게 안 오면(보내는 쪽 「일시정지」·인터넷 끊김) 닫지 않고 기다렸다가 다시 나오면 저절로 이음
        bangSalpigi { [weak self] st in
            guard let s = self, !s.sid.isEmpty, !s.kkeunkim, !s.ieoChatneun else { return }   // 2.21.0 새 방을 찾는 중이면 그대로
            switch st {
            case 0: s.bangKkeunnam()
            case 2: s.gidarigi()
            default: s.dasiJalmot()
            }
        }
    }

    /// 2.15.0 방이 닫힘 — 알리고 3초 뒤 첫 화면으로(그 사이 뒤로를 누르셨으면 아무것도 안 함)
    private func bangKkeunnam() {
        guard !ieoChatneun else { return }
        ieoChatneun = true; ieoSijak = Date()
        gidariJung = false
        dasiBoim = false
        allyeo("보내는 쪽이 방송을 새로 여는지 잠시 살펴봅니다.")
        ieoChatgi()
    }

    /// 2.21.0 이름 끝의 「(이어서)」·「(다시 연결)」은 빼고 견줌(웹 듣기 화면과 같게)
    private func gibon(_ t: String) -> String { t.replacingOccurrences(of: "(\\s*\\((이어서|다시 연결)\\))+\\s*$", with: "", options: .regularExpression) }

    /// 2.21.0 같은 현장영상해설사·같은 제목의 새 방을 3초마다 찾음 — 영상이 있으면 그 자리에서 이어 보이고, 소리만이면 첫 화면에서 소리로, 20초 안에 없으면 끝
    private func ieoChatgi() {
        let s0 = sid
        guard let u = URL(string: Deut.JUNGYE + "/moklok?_c=\(Int(Date().timeIntervalSince1970))") else { bangKkeunnamJinjja(); return }
        var r = URLRequest(url: u); r.timeoutInterval = 6; r.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with: r) { [weak self] d, _, _ in
            var hit: [String: Any]? = nil
            if let s = self, let d = d, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let rows = j["rows"] as? [[String: Any]], !s.bonWho.isEmpty {
                hit = rows.first { r in
                    let jong = r["jong"] as? String ?? ""
                    let rs = r["sid"] as? String ?? ""
                    return ["live", "bangsong"].contains(jong) && !rs.isEmpty && rs != s0 && Deut.majiCho(r) <= 30
                        && (r["who"] as? String ?? "") == s.bonWho && s.gibon(r["title"] as? String ?? "") == s.gibon(s.bonJemok)
                }
            }
            DispatchQueue.main.async {
                guard let s = self, s.sid == s0, s.ieoChatneun else { return }
                let jinan = Date().timeIntervalSince(s.ieoSijak)
                if let h = hit {
                    let b = InteonetBang(id: h["sid"] as? String ?? "", jemok: h["title"] as? String ?? s.bonJemok, who: h["who"] as? String ?? s.bonWho, cho: h["cho"] as? Int ?? 0, yeongsang: h["hls"] as? Bool ?? false)
                    let soriMan = !((h["mime"] as? String ?? "").contains("video"))
                    if b.yeongsang {
                        s.sid = b.id; s.ieoChatneun = false; s.dasiSu = 0
                        Deut.shared.ieoBogi(b)
                        s.allyeo("같은 방송이 새로 열렸습니다. 영상을 이어 보여 드립니다.")
                        BfbGirok.shared.namgi("bogi", ["mal": "새 방으로 영상 따라감", "sid": b.id, "jeon": s0])
                        s.teulgi()
                        return
                    }
                    if soriMan || jinan >= 20 {
                        s.sid = b.id; s.ieoChatneun = false
                        Deut.shared.ieoBogi(InteonetBang(id: b.id, jemok: b.jemok, who: b.who, cho: b.cho, yeongsang: false))
                        s.allyeo("보내는 쪽이 지금 소리만 보내고 있어 소리로 이어 들려 드립니다. 영상이 다시 오면 첫 화면에 영상으로 보기가 나옵니다.")
                        BfbGirok.shared.namgi("bogi", ["mal": "새 방이 소리만이라 소리로", "sid": b.id, "jeon": s0])
                        let jigeum = b.id
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak s] in
                            guard let s = s, s.sid == jigeum else { return }
                            s.naogi?()
                        }
                        return
                    }
                }
                if jinan < 20 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak s] in
                        guard let s = s, s.sid == s0, s.ieoChatneun else { return }
                        s.ieoChatgi()
                    }
                    return
                }
                s.ieoChatneun = false
                s.bangKkeunnamJinjja()
            }
        }.resume()
    }

    /// 새 방도 없을 때 — 정말 끝남. 알리고 3초 뒤 첫 화면으로
    private func bangKkeunnamJinjja() {
        gidariJung = false
        dasiBoim = false
        allyeo("이 방송은 끝났습니다. 첫 화면으로 돌아갑니다.")
        BfbGirok.shared.namgi("bogi", ["mal": "방송 끝나 영상 닫음", "sid": sid])
        let jigeum = sid
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let s = self, !s.sid.isEmpty, s.sid == jigeum else { return }
            s.naogi?()
        }
    }

    /// 2.15.0 보내는 쪽이 잠시 멈춤(일시정지 등) — 15초마다 중계에 물어, 다시 나오면 이어 틀고 방이 닫히면 첫 화면으로
    private func gidarigi() {
        if !gidariJung {
            gidariJung = true
            dasiBoim = false
            allyeo("보내는 쪽이 잠시 멈췄습니다. 다시 나오면 저절로 연결해 드립니다.")
            BfbGirok.shared.namgi("bogi", ["mal": "보내는 쪽 멈춰 기다림", "sid": sid])
        }
        let jigeum = sid
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
            guard let s = self, s.gidariJung, !s.sid.isEmpty, s.sid == jigeum, !s.kkeunkim else { return }
            s.bangSalpigi { [weak self] st in
                guard let s = self, s.gidariJung, s.sid == jigeum, !s.kkeunkim else { return }
                switch st {
                case 0: s.bangKkeunnam()
                case 1: s.gidariJung = false; s.dasiSu = 0; s.allyeo("방송이 다시 나옵니다. 영상을 연결합니다."); s.teulgi()
                default: s.gidarigi()
                }
            }
        }
    }

    /// 2.15.0 중계에 방송 상태를 물음 — 0 방이 닫힘, 1 살아 있음, 2 방은 열렸는데 45초 넘게 조각이 안 옴. 물어보지 못하면 1(다시 연결하기)
    private func bangSalpigi(_ kkeut: @escaping (Int) -> Void) {
        guard let u = URL(string: Deut.JUNGYE + "/sangtae?sid=" + (sid.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? sid)) else { kkeut(1); return }
        var r = URLRequest(url: u); r.timeoutInterval = 6; r.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with: r) { d, _, _ in
            var st = 1
            if let d = d, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], j["ok"] as? Bool == true {
                let on = j["on"] as? Bool ?? false
                let maji = (j["maji"] as? NSNumber)?.doubleValue ?? 0
                if on, let w0 = j["who"] as? String, !w0.isEmpty {   // 2.21.0 새 방을 찾을 때 견줄 이름
                    let t0 = j["title"] as? String ?? ""
                    DispatchQueue.main.async { [weak self] in self?.bonWho = w0; if !t0.isEmpty { self?.bonJemok = t0 } }
                }
                st = !on ? 0 : (maji < 45 ? 1 : 2)
            }
            DispatchQueue.main.async { kkeut(st) }
        }.resume()
    }

    private func dasiJalmot() {
        if dasiSu < 3 {
            dasiSu += 1
            allyeo("영상이 끊겨 다시 연결하고 있습니다.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                guard let s = self, !s.kkeunkim, !s.sid.isEmpty else { return }
                s.teulgi()
            }
        } else {
            dasiBoim = true
            allyeo("영상을 세 번 다시 열어 보았지만 열리지 않았습니다. 아래 영상 다시 연결하기를 누르시거나, 뒤로 가서 소리로 들으십시오.")
        }
    }

    func dasiNureum() { dasiSu = 0; dasiBoim = false; gidariJung = false; teulgi() }

    func kkeut() {
        sid = ""
        gidariJung = false
        gamsi = nil; kkeutGamsi = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    @objc private func kkeunkimBatgi(_ n: Notification) {
        guard let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let t = AVAudioSession.InterruptionType(rawValue: v) else { return }
        DispatchQueue.main.async {
            guard !self.sid.isEmpty else { return }
            if t == .began {
                self.kkeunkim = true
                self.player.pause()
                self.allyeo("전화나 다른 소리 때문에 영상을 멈추었습니다. 끝나면 저절로 다시 틀어 드립니다.")
            } else {
                self.kkeunkim = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                    guard let s = self, !s.sid.isEmpty else { return }
                    s.allyeo("영상을 다시 틀어 드립니다.")
                    s.teulgi()   // 생방송이라 지금 자리부터
                }
            }
        }
    }
}

struct BogiHwamyeon: View {
    let sid: String
    let jemok: String
    let dwiro: () -> Void
    @StateObject private var teul = BogiTeulgae()
    @AccessibilityFocusState private var cheotCursor: Bool

    var body: some View {
        VStack(spacing: 10) {
            Danchu("뒤로") { naoda() }.accessibilityFocused($cheotCursor)
            Geul("영상으로 보기" + (jemok.isEmpty ? "" : " — " + jemok), gulgeum: true)
            if !teul.mal.isEmpty { Geul(teul.mal) }
            VideoPlayer(player: teul.player)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
                .accessibilityLabel("현장영상해설 방송 영상")
            if teul.dasiBoim { Danchu("영상 다시 연결하기") { teul.dasiNureum() } }
            Danchu("뒤로") { naoda() }
        }
        .padding(12)
        .accessibilityAction(.escape) { naoda() }
        .onAppear {
            Deut.shared.bogiSijak()
            UIApplication.shared.isIdleTimerDisabled = true   // 보는 동안 화면이 꺼지지 않게
            teul.sijak(sid, jemok: jemok)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { cheotCursor = true }
            teul.naogi = { naoda() }   // 2.15.0
        }
        .onDisappear {
            teul.kkeut()
            UIApplication.shared.isIdleTimerDisabled = false
            Deut.shared.bogiKkeut()
        }
    }

    private func naoda() {
        teul.kkeut()
        dwiro()
    }
}
