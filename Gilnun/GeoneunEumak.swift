import AVFoundation
import UIKit

/// 2.514.0 (261220, 이사장님 발안·결정 17시 26분·31분) 영상통화를 거는 동안 아무 소리도 나지 않아 화면을 만지게 되던 일 —
///   누구에게 거는지 음악으로 앎: 가족·지인은 「즐거운 나의 집」(피아노), 자원봉사자는 신세계 교향곡 라르고(잉글리시 호른),
///   현장영상해설사는 「전람회의 그림」 프롬나드(트럼펫). 모두 저작권이 끝난 옛 곡을 협회가 컴퓨터 악기로 새로 만든 것.
///   길눈 말소리를 꺼 두셔도 나고, 길눈이나 보이스오버가 말하는 동안에는 작아짐. 받으시거나 끝나면 바로 멈춤
final class GeoneunEumak {
    static let shared = GeoneunEumak()
    private var player: AVAudioPlayer?
    private var sigye: Timer?
    private(set) var ireum = ""
    var nagoItda: Bool { player != nil }

    static func pail(_ g: GinGeupGalrae) -> String {
        switch g {
        case .jiin: return "geoneun_gajok"
        case .haeseolsa: return "geoneun_haeseol"
        case .haebong, .dowum: return "geoneun_bongsa"
        }
    }

    func sijak(_ g: GinGeupGalrae) {
        meomchugi()
        NunGwanri.gamgi("eumak")   // 2.516.14 할일장 50(걷는 중이면 그대로)
        let n = GeoneunEumak.pail(g)
        guard let u = Bundle.main.url(forResource: n, withExtension: "mp3"), let p = try? AVAudioPlayer(contentsOf: u) else {
            Girok.shared.namgi("geoneun_eumak", ["mot": n])
            return
        }
        ireum = n
        p.numberOfLoops = -1
        p.volume = 0.1
        player = p
        SoriEngine.shared.eumakJari()
        p.play()
        Girok.shared.namgi("geoneun_eumak", ["n": n, "nam": p.isPlaying])
        sigye = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in self?.salpigi() }
    }

    private func salpigi() {
        guard let p = player else { return }
        if JeonhwaGamsi.shared.jeonhwaJung { p.pause(); return }   // 진짜 전화가 오면 쉼
        // 다른 소리가 자리를 가져가 멎었으면 다시
        if !p.isPlaying { SoriEngine.shared.eumakJari(); p.play() }
        let mal = SoriEngine.shared.bappeum || SoriEngine.shared.malhaneunJung || (UIAccessibility.isVoiceOverRunning && Date() < SoriEngine.shared.voKkaji)
        let v: Float = mal ? 0.1 : 0.6
        if abs(p.volume - v) > 0.01 { p.setVolume(v, fadeDuration: mal ? 0.1 : 0.6) }
        #if targetEnvironment(simulator)
        NSLog("SIHUM 거는 음악 \(ireum) 나는 중 \(p.isPlaying) \(String(format: "%.1f", p.currentTime))초 크기 \(v)")
        #endif
    }

    func meomchugi() {
        sigye?.invalidate(); sigye = nil
        guard let p = player else { return }
        p.stop()
        player = nil
        SoriEngine.shared.eumakKkeut()
        #if targetEnvironment(simulator)
        NSLog("SIHUM 거는 음악 멈춤")
        #endif
    }
}
