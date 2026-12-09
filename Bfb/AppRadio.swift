// LVD 방송 아이폰 — 라디오를 앱의 소리 장치로 직접 틀기 (2.16.0, 빌드 261202-LI28, 새방클, 이사장님 승인 2026-12-02 「1」)
// 까닭: 라디오를 웹 화면에서 틀면 화면이 꺼지거나 앱이 뒤로 가면 아이폰이 웹 화면을 잠재워 소리가 끊김. 길눈처럼 AVPlayer 로 틀면 화면을 꺼도 계속 나옴.
// ① 라디오 고르는 화면(chae.html)은 그대로. 그 화면이 앱 안이면 「틀기·멈춤」만 앱에 넘김(lvdRadio 메시지)
// ② 방송사 주소는 길눈과 같은 길 — 나스 jeom/radio.php 가 url 을 주면 그대로, 아니면 방송사 창구(kbs·mbc·sbs)에 폰이 직접 물음
// ③ 끊기면 3초 뒤 새 주소를 받아 다시 틂(소리 없이), 세 번째부터 「다시 연결합니다」를 한 번 알림
// ④ 라디오를 듣는 동안 10초마다 현장영상해설(인터넷 방송·행사장 BYOD 방송)이 열렸는지 봄 — 열리면 라디오를 줄여 끄고 해설로 바꿈
// ⑤ 해설이 끝나 20초 넘게 아무 방송이 없으면 듣던 라디오로 돌아감(더 보기에서 끌 수 있음)
// 2.16.1 (261203-LI29, 새방클, 이사장님 승인 261203 「그래」) 이사장님 시험 뒤 고침 —
//   ⑥ TV방송(웹 화면)을 보다 해설로 바뀐 때도 해설이 끝나면 그 TV 채널 화면으로 돌아감(akkaJong = "tv")
//   ⑦ 5초마다 살피고, 끝난 방송은 마지막 자료가 10초 넘게 끊기면 끝으로 봄, 15초 기다려 돌아감 — 바뀌기·돌아가기 30초 안
//   ⑧ 보이스오버로 화면을 만지면 라디오를 지금 소리의 10퍼센트로, 6초 동안 만지지 않으면 되돌림
//   ⑨ 틀기·멈춤·바꾸기·돌아가기를 이용 기록에 남김(시험 때 기계로 확인)
import Foundation
import AVFoundation
import MediaPlayer
import UIKit

final class AppRadio: NSObject, ObservableObject {
    static let shared = AppRadio()
    @Published private(set) var jigeumId = "" { didSet { if jigeumId.isEmpty != oldValue.isEmpty { Jaewon.shared.dolgi("radio", !jigeumId.isEmpty) } } }   // 2.18.0 듣는 동안 재기
    @Published private(set) var jigeumIreum = ""
    /// 해설 때문에 멈춘 라디오(해설이 끝나면 돌아갈 곳)
    private(set) var akkaId = ""
    private(set) var akkaIreum = ""
    private(set) var akkaJong = "radio"   // 2.16.1 radio 또는 tv
    static var doragagi: Bool {
        get { UserDefaults.standard.object(forKey: "radio_doragagi") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "radio_doragagi") }
    }
    var mal: ((String) -> Void)?   // 화면이 받아 보이스오버로 읽음

    private let player = AVPlayer()
    private var gwanchal: [NSObjectProtocol] = []
    private var dasiSu = 0
    private var salpimTimer: Timer?
    private var eopseumTtae: Date?
    private var bon = 0   // 틀 때마다 늘림 — 늦게 온 답이 새 방송을 덮지 않게

    private override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(manjim(_:)), name: UIAccessibility.elementFocusedNotification, object: nil)   // 2.16.1
    }

    /// 2.16.1 화면을 만지면 10퍼센트로, 6초 동안 만지지 않으면 되돌림
    private var manjimTtae = Date.distantPast
    @objc private func manjim(_ n: Notification) {
        manjimTtae = Date()
        guard !jigeumId.isEmpty else { return }
        player.volume = 0.1
        DispatchQueue.main.asyncAfter(deadline: .now() + 6.2) { [weak self] in
            guard let s = self, Date().timeIntervalSince(s.manjimTtae) >= 6, !s.jigeumId.isEmpty else { return }
            s.player.volume = 1
        }
    }

    private func girok(_ il: String, _ id: String, _ nm: String) { BfbGirok.shared.namgi("radio", ["il": il, "id": id, "ireum": nm]) }   // 2.16.1

    // MARK: 틀기·멈춤

    func teulgi(id: String, ireum: String) {
        guard !id.isEmpty else { return }
        if Deut.shared.kyeojim { Deut.shared.kkeugi(son: true) }   // 해설 듣기 중이면 멈추고 라디오로
        akkaId = ""; akkaIreum = ""; akkaJong = "radio"
        jigeumId = id; jigeumIreum = ireum
        dasiSu = 0
        girok("teulgi", id, ireum)
        sesyeon()
        jusoBatgo(id) { [weak self] u in
            guard let s = self, s.jigeumId == id else { return }
            guard let u = u else { s.mal?(ireum + "을(를) 열지 못했습니다. 잠시 뒤 다시 눌러 보십시오."); return }
            s.teulgiURL(u)
        }
        salpimSijak()
    }

    /// 손으로 멈춤 — 돌아갈 곳도 지움
    func meomchum() {
        if !jigeumId.isEmpty || !akkaId.isEmpty { girok("meomchum", jigeumId, jigeumIreum) }
        bon += 1
        player.pause()
        player.replaceCurrentItem(with: nil)
        jigeumId = ""; jigeumIreum = ""
        akkaId = ""; akkaIreum = ""; akkaJong = "radio"
        salpimTimer?.invalidate(); salpimTimer = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    private func sesyeon() {
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .spokenAudio, options: [])
        try? s.setActive(true)
    }

    private func teulgiURL(_ u: URL) {
        bon += 1
        let it = AVPlayerItem(url: u)
        it.preferredForwardBufferDuration = 8
        gwanchal.forEach { NotificationCenter.default.removeObserver($0) }
        gwanchal = [
            NotificationCenter.default.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: it, queue: .main) { [weak self] _ in self?.kkeunkim() },
            NotificationCenter.default.addObserver(forName: .AVPlayerItemPlaybackStalled, object: it, queue: .main) { [weak self] _ in self?.kkeunkim() },
            NotificationCenter.default.addObserver(forName: .AVPlayerItemNewErrorLogEntry, object: it, queue: .main) { [weak self] _ in
                guard let s = self, s.player.currentItem?.status == .failed else { return }
                s.kkeunkim()
            }
        ]
        player.automaticallyWaitsToMinimizeStalling = true
        player.volume = Date().timeIntervalSince(manjimTtae) < 6 ? 0.1 : 1
        player.replaceCurrentItem(with: it)
        player.play()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [MPMediaItemPropertyTitle: jigeumIreum, MPMediaItemPropertyArtist: "LVD 방송 라디오", MPNowPlayingInfoPropertyIsLiveStream: true]
    }

    /// 끊김 — 3초 뒤 새 주소를 받아 다시 틂
    private func kkeunkim() {
        guard !jigeumId.isEmpty else { return }
        dasiSu += 1
        if dasiSu == 3 { mal?(jigeumIreum + " 연결이 끊겨 다시 연결합니다.") }
        girok("kkeunkim", jigeumId, jigeumIreum)
        let id = jigeumId, b = bon
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let s = self, s.jigeumId == id, s.bon == b else { return }
            s.jusoBatgo(id) { u in
                guard s.jigeumId == id, let u = u else { return }
                s.teulgiURL(u)
                DispatchQueue.main.asyncAfter(deadline: .now() + 20) { if s.jigeumId == id, s.player.timeControlStatus == .playing { s.dasiSu = 0 } }
            }
        }
    }

    // MARK: 주소 받기 — 길눈과 같은 길

    private func jusoBatgo(_ id: String, _ kkeut: @escaping (URL?) -> Void) {
        let q = id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? id
        guard let u = URL(string: "https://lvd.ada.or.kr/jeom/radio.php?a=url&id=\(q)&_=\(Int(Date().timeIntervalSince1970 * 1000))") else { kkeut(nil); return }
        Task {
            var r = URLRequest(url: u); r.cachePolicy = .reloadIgnoringLocalCacheData; r.timeoutInterval = 15
            var s = ""
            if let dr = try? await URLSession.shared.data(for: r), let j = (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any] {
                s = j["url"] as? String ?? ""
                if s.isEmpty, let cu = j["changUrl"] as? String, let ch = j["chang"] as? String { s = await AppRadio.changMutgi(ch, cu) ?? "" }
            }
            let url = URL(string: s)
            await MainActor.run { kkeut(s.isEmpty ? nil : url) }
        }
    }

    /// 방송사 주소 창구에 폰이 직접 물어 지금 쓸 주소를 받음 — kbs 는 json 의 라디오 service_url, mbc·sbs 는 글 속 첫 주소(길눈 BangsongEngine.changMutgi 와 같음)
    static func changMutgi(_ chang: String, _ cu: String) async -> String? {
        guard let u = URL(string: cu) else { return nil }
        var r = URLRequest(url: u)
        r.cachePolicy = .reloadIgnoringLocalCacheData
        r.timeoutInterval = 15
        guard let dr = try? await URLSession.shared.data(for: r), (dr.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        if chang == "kbs" {
            guard let j = (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any], let its = j["channel_item"] as? [[String: Any]] else { return nil }
            let ra = its.first { ($0["media_type"] as? String) == "radio" }
            return (ra?["service_url"] as? String) ?? (its.first?["service_url"] as? String)
        }
        let t = String(data: dr.0, encoding: .utf8) ?? ""
        guard let rg = t.range(of: "https?://[^\\s\"]+", options: .regularExpression) else { return nil }
        return String(t[rg])
    }

    // MARK: 해설이 열리면 바꾸고, 끝나면 돌아가기

    private func salpimSijak() {
        salpimTimer?.invalidate()
        eopseumTtae = nil
        salpimTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.salpigi() }   // 2.16.1 10초 → 5초
    }

    /// 2.16.1 TV방송(웹 화면)을 보다가 해설로 바뀐 때 — 듣던 채널을 기억해 두고, 해설이 끝나면 그 화면으로 돌아감
    func haeseolRoBakkwim(id: String, ireum: String, jong: String) {
        guard !id.isEmpty else { return }
        if !jigeumId.isEmpty { bon += 1; player.pause(); player.replaceCurrentItem(with: nil); jigeumId = ""; jigeumIreum = "" }
        akkaId = id; akkaIreum = ireum; akkaJong = jong == "tv" ? "tv" : "radio"
        girok("haeseol_ro", id, ireum + "(" + akkaJong + ")")
        salpimSijak()
    }

    private func salpigi() {
        haeseolInna(maji: jigeumId.isEmpty ? 10 : 30) { [weak self] inna in
            guard let s = self else { return }
            if !s.jigeumId.isEmpty {
                guard inna else { return }
                // 라디오 → 해설
                s.akkaId = s.jigeumId; s.akkaIreum = s.jigeumIreum; s.akkaJong = "radio"
                s.girok("haeseol_ro", s.jigeumId, s.jigeumIreum)
                s.bon += 1
                s.player.volume = 0.3
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    s.player.pause(); s.player.replaceCurrentItem(with: nil)
                    s.jigeumId = ""; s.jigeumIreum = ""
                    s.mal?("현장영상해설 방송이 열렸습니다. 해설 방송으로 바꿉니다.")
                    Deut.shared.sonMeomchum = false
                    Deut.shared.jeoljeoloSijak = false
                    Deut.shared.kyeogi()
                }
                s.eopseumTtae = nil
                return
            }
            // 해설을 듣는 중 — 끝나면 듣던 라디오로
            guard !s.akkaId.isEmpty else { s.salpimTimer?.invalidate(); s.salpimTimer = nil; return }
            if !Deut.shared.kyeojim {   // 손으로 멈추셨으면 돌아가지 않음
                s.girok("son_meomchum", s.akkaId, s.akkaIreum)
                s.akkaId = ""; s.akkaIreum = ""; s.salpimTimer?.invalidate(); s.salpimTimer = nil; return
            }
            if inna { s.eopseumTtae = nil; return }
            if s.eopseumTtae == nil { s.eopseumTtae = Date(); return }
            guard AppRadio.doragagi, Date().timeIntervalSince(s.eopseumTtae!) >= 15 else { return }   // 2.16.1 20초 → 15초(끝 판단을 10초로 당겨 모두 30초 안)
            let id = s.akkaId, nm = s.akkaIreum, jong = s.akkaJong
            Deut.shared.kkeugi(son: false)
            s.girok("doragam", id, nm + "(" + jong + ")")
            if jong == "tv" {   // 2.16.1 TV는 화면이 틀어야 하므로 첫 화면에 알려 그 채널 화면을 엶
                s.akkaId = ""; s.akkaIreum = ""; s.akkaJong = "radio"
                s.salpimTimer?.invalidate(); s.salpimTimer = nil
                s.mal?("현장영상해설 방송이 끝났습니다. 보던 " + nm + "(으)로 돌아갑니다.")
                NotificationCenter.default.post(name: .init("lvdTvDoragagi"), object: nil, userInfo: ["id": id, "nm": nm])
                return
            }
            s.mal?("현장영상해설 방송이 끝났습니다. 듣던 " + nm + "(으)로 돌아갑니다.")
            s.teulgi(id: id, ireum: nm)
        }
    }

    /// 인터넷 방송이 나가거나, 행사장 방송에 해설이 실제로 나가고 있는가
    private func haeseolInna(maji: Int, _ kkeut: @escaping (Bool) -> Void) {
        Deut.shared.inteonetInna(maji: maji) { inet in
            if inet { DispatchQueue.main.async { kkeut(true) }; return }
            Hyeonjang.salpigi { jm in
                guard jm != nil else { kkeut(false); return }
                Hyeonjang.mutgi("/status", ttae: 2) { d in
                    let j = d.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
                    let keu = (j?["keu"] as? Bool) ?? false
                    DispatchQueue.main.async { kkeut(keu) }
                }
            }
        }
    }
}
