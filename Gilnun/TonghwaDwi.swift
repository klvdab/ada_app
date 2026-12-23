// 길눈 2.515.0 빌드 7 (261223-I144, 이사장님 12-23 18시 46분 「통화나 영상통화 서비스가 끝나고 나서도 다시 연결이 될 수 있도록」, 대클)
// 통화가 끝나면 카메라 눈으로 돌아가기 — 통화 때문에 저절로 감은 카메라 눈만. 직접 끄신 것은 다시 켜지 않음
//   까닭: 12-23 18시 31분 영상통화를 시작하며 카메라 눈을 감고 18시 35분에 끝났는데 다시 뜨지 않아, 안경 찍기 단추도 듣지 않고 「눈뜨자」에도 답이 없었음
import UIKit

final class TonghwaDwi {
    static let shared = TonghwaDwi()
    /// 다른 일 때문에 저절로 감긴 때(「복지콜에 전화」처럼 말로 거시면 말씀을 알아들은 자리에서 먼저 감김)
    private var gamgimT = Date.distantPast
    /// 이 통화가 끝나면 다시 뜰 것인가
    private(set) var doraol = false
    private var sigye: Timer?
    private var su = 0

    /// 카메라 눈을 저절로 감기 바로 전에
    func gamgim() { if BogiNun.shared.kyeojim { gamgimT = Date() } }

    /// 통화 시작(영상통화는 연결될 때, 전화는 벨이 울리거나 거실 때) — 카메라 눈을 감기 전에 부를 것
    func sijak() {
        sigye?.invalidate(); sigye = nil
        if BogiNun.shared.kyeojim || Date().timeIntervalSince(gamgimT) < 90 { doraol = true }
        gamgimT = .distantPast
    }

    /// 통화 끝 — 다른 통화가 없고, 길눈이 앞에 있고, 하던 말이 끝나면
    func kkeut() {
        guard doraol, sigye == nil else { return }
        su = 0
        sigye = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.su += 1
            if BogiNun.shared.kyeojim || self.su > 1800 { self.chwiso(); return }
            guard self.su >= 2, !JeonhwaGamsi.shared.jeonhwaJung, !GinGeup.shared.tonghwaJung,
                  UIApplication.shared.applicationState == .active,
                  !SoriEngine.shared.malhaneunJung, !SoriEngine.shared.myeongryeongDeutneunJung else { return }
            Girok.shared.namgi("tonghwa_dwi", ["cho": self.su])
            self.chwiso()
            BogiNun.shared.kyeogi()
        }
    }

    /// 카메라 눈을 직접 끄셨거나 이미 켜졌음
    func chwiso() { doraol = false; gamgimT = .distantPast; sigye?.invalidate(); sigye = nil }
}
