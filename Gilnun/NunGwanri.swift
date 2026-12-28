// 2.516.14 할일장 50 (이사장님 12-28 16시 4분·5분 「처음 켤 때는 환한지 어두운지만, 다른 서비스를 받을 때는 눈을 꺼서 배터리를 아끼고,
//   봐야 할 때 둘러보기에서 눈뜨기, 길을 갈 때는 필요하니 눈을 뜨게」) 카메라 눈은 기본이 감음 — 필요할 때만 뜸.
//   뜨는 때: 둘러보기 카메라 눈 화면을 열 때, 말로 「보는 대로 알려 줘」, 걷는 안내·점지도 따라 걷기를 시작할 때(설정 「걸을 때 저절로 눈 뜨기」)
//   감는 때: 방송·라디오·TV·음악, 통역, 보아드림 통화, 도착·여정 끝, 둘러보기에서 다른 탭으로(걷는 중이 아니면), 30초 넘게 캄캄할 때
import Foundation
import AVFoundation
import UIKit

enum NunGwanri {
    /// 걷는 안내나 점지도 따라 걷기 중인가
    static var georeumJung: Bool {
        JeomEngine.shared.georeoJung || (YeojeongEngine.shared.jigeum != nil && YeojeongEngine.shared.talgeot == .georeum)
    }

    /// 걷기를 시작할 때 — 설정이 켜져 있으면 눈을 뜸(이미 떠 있으면 그대로)
    static func georeumTteugi(_ wae: String) {
        DispatchQueue.main.async {
            guard georeumJung, Seoljeong.shared.neulBogi, !BogiNun.shared.kyeojim,
                  AVCaptureDevice.authorizationStatus(for: .video) == .authorized,
                  GineungPan.shared.kyeojim("kamera"), !GinGeup.shared.kameraSseuneunJung, !Tongyeok.shared.dolda else { return }
            let d = UIDevice.current; d.isBatteryMonitoringEnabled = true
            if d.batteryState == .unplugged, d.batteryLevel >= 0, d.batteryLevel < 0.2 { return }
            BogiNun.shared.kyeogi(jadong: true)
            SoriEngine.shared.sori(.josaKkeut)
            SoriEngine.shared.mal("걸으시는 동안 카메라 눈을 떴습니다.", .jeongbo)
            Girok.shared.namgi("nun_gwanri", ["tteum": wae])
        }
    }

    /// 다른 일을 하실 때 — 떠 있으면 감음. 걷는 중이면 방송·음악으로는 감지 않음(발 앞 위험을 보려고)
    static func gamgi(_ wae: String, georeumDo: Bool = false) {
        DispatchQueue.main.async {
            guard BogiNun.shared.kyeojim else { return }
            if !georeumDo, georeumJung { return }
            BogiNun.shared.kkeugi(malHagi: false)
            SoriEngine.shared.sori(.ttaeng)
            SoriEngine.shared.mal("카메라 눈을 감았습니다.", .jeongbo)
            Girok.shared.namgi("nun_gwanri", ["gam": wae])
        }
    }
}
