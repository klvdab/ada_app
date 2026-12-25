// 켤 때 밝기 알림 — 길눈 2.515.0 빌드 10 (대클, 이사장님 12-24 9시 27분 「길눈을 켜는 순간 이 자리의 조도를 알 수 있어야 한다 … 기본 중에 기본」, 9시 42분 「1~3까지 적용한 버전을 만들자」)
// 길눈이 다 켜지고 3초 뒤, 카메라(안경을 쓰셨으면 안경 카메라)로 밝기를 재어 때와 함께 한 문장으로 알림.
//   예) 「어둡습니다. 밤, 오후 9시 10분입니다. 해가 진 지 3시간 지났습니다.」
// 폰이 바닥을 향해 놓였거나 주머니처럼 가려져 있으면 때만 먼저 알리고, 폰을 드셔서 밝기가 잡히면 그때 밝기를 알림(1분까지).
// 설정 「켤 때 밝기 알림」으로 켜고 끔. 사진은 담지도 보내지도 않음.
import Foundation
import UIKit
import AVFoundation
import CoreMotion

final class JodoAllim {
    static let shared = JodoAllim()

    private var gidarim = false          // 밝기를 기다리는 중(메인)
    private var sijakT = Date()
    private var ttaeMalHaet = false
    private var momjip: [Double] = []     // 받은 밝기(메인)
    private var hanbeonNun = false        // 밝기만 재려고 잠깐 연 눈
    private let jul = DispatchQueue(label: "gilnun.jodo")
    private let umjigim = CMMotionManager()

    /// 몸통에서 — 길눈이 켜지고 3초 뒤
    func sijak() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self.sijakSok() }
    }

    private func sijakSok() {
        MeomchumJikim.jaguk("켤 때 밝기")
        let s = Seoljeong.shared
        if Seoljeong.jabongApp { return }
        let kamera = AVCaptureDevice.authorizationStatus(for: .video) == .authorized && GineungPan.shared.kyeojim("kamera") && !GinGeup.shared.kameraSseuneunJung
        // 3번 — 늘 보는 눈: 켜면 그냥 보임
        var nunTteum = false
        let d = UIDevice.current; d.isBatteryMonitoringEnabled = true
        let jeonjiMojaram = d.batteryState == .unplugged && d.batteryLevel >= 0 && d.batteryLevel < 0.2
        if s.neulBogi, kamera, !jeonjiMojaram, UIApplication.shared.applicationState == .active, !BogiNun.shared.kyeojim {
            BogiNun.shared.kyeogi(jadong: true)
            nunTteum = true
        }
        Girok.shared.namgi("jodo", ["sijak": true, "balgi": s.kyeolBalgi, "neul": s.neulBogi, "kamera": kamera])
        guard s.kyeolBalgi else { return }
        guard kamera else { malHagi(nil, nunTteum: false); return }   // 카메라를 못 쓰면 때만
        gidarim = true; sijakT = Date(); momjip = []; ttaeMalHaet = false
        if umjigim.isAccelerometerAvailable { umjigim.startAccelerometerUpdates() }
        if !nunTteum {
            // 늘 보는 눈을 꺼 두셨으면 밝기만 재려고 잠깐 엶
            hanbeonNun = true
            Nun.shared.deul("jodo", gan: 0.4, jul: jul, jang: { j in
                let b = j.balgi ?? BitAlgi.jeomBalgi(j.px)
                DispatchQueue.main.async { if let b { JodoAllim.shared.balgiOm(b, angyeong: false) } }
            }) { ok in if !ok { self.kkeutnaegi(); self.malHagi(nil, nunTteum: false) } }
        }
        self.nunTteumMal = nunTteum
        // 15초 안에 밝기가 잡히지 않으면 때만 먼저 알리고, 1분까지 더 기다림
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
            guard self.gidarim, !self.ttaeMalHaet else { return }
            self.ttaeMalHaet = true
            SoriEngine.shared.kkokMal(JodoAllim.ttaeMal() + " 폰 카메라가 가려져 있어, 폰을 드시면 밝기를 알려 드립니다." + (nunTteum ? " 늘 보는 눈을 떴습니다." : ""))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 75) { if self.gidarim { self.kkeutnaegi() } }
    }
    private var nunTteumMal = false

    /// 카메라 눈(BogiNun)이나 잠깐 연 눈이 밝기를 넣음(메인)
    func balgiOm(_ b: Double, angyeong: Bool) {
        guard gidarim else { return }
        momjip.append(b)
        guard momjip.count >= 3 else { return }   // 처음 두 장은 노출이 자리 잡기 전
        // 폰이 화면을 위로 하고 눕혀져 있으면 뒤 카메라가 바닥을 봄 — 안경은 상관없음
        let baradak = !angyeong && (umjigim.accelerometerData?.acceleration.z ?? 0) < -0.8
        let kkamkkam = b < -3.3
        if baradak || kkamkkam {
            // 정말 캄캄한 방일 수도 있으니 15초 지나도 그대로면 캄캄하다고 알림(바닥을 볼 때는 빼고)
            if kkamkkam && !baradak && Date().timeIntervalSince(sijakT) > 14 && !ttaeMalHaet { malHagi(b, nunTteum: nunTteumMal); kkeutnaegi() }
            return
        }
        let gap = momjip.suffix(2).reduce(0, +) / 2
        if ttaeMalHaet { SoriEngine.shared.kkokMal(JodoAllim.sangtae(gap) + ".") }
        else { malHagi(gap, nunTteum: nunTteumMal) }
        Girok.shared.namgi("jodo", ["balgi_gap": (gap * 10).rounded() / 10, "angyeong": angyeong, "cho": Int(Date().timeIntervalSince(sijakT))])
        kkeutnaegi()
    }

    private func kkeutnaegi() {
        gidarim = false
        if umjigim.isAccelerometerActive { umjigim.stopAccelerometerUpdates() }
        if hanbeonNun { hanbeonNun = false; Nun.shared.naga("jodo") }
    }

    private func malHagi(_ b: Double?, nunTteum: Bool) {
        ttaeMalHaet = true
        var m = ""
        if let b { m += JodoAllim.sangtae(b) + ". " }
        m += JodoAllim.ttaeMal()
        if nunTteum { m += " 늘 보는 눈을 떴습니다." }
        SoriEngine.shared.kkokMal(m)
    }

    // MARK: 때

    /// 2.516.4 과제 10(이사장님 12-25 23시 8분 「밝기는 필요 없고 그 상태를 그냥 말하면 돼 … 일몰과 일출까지는 말하지 않아도」) — 상태만: 캄캄합니다·어둡습니다·밝습니다·아주 밝습니다
    static func sangtae(_ b: Double) -> String {
        if b < -2.5 { return "캄캄합니다" }
        if b < 0.5 { return "어둡습니다" }
        if b < 7.5 { return "밝습니다" }
        return "아주 밝습니다"
    }

    /// 2.516.4 과제 10 — 「오후 9시 10분입니다.」 때 이름과 해 뜨고 지는 때는 말하지 않음
    static func ttaeMal(_ now: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: now)
        let h = c.hour ?? 0, mi = c.minute ?? 0
        let h12 = h % 12 == 0 ? 12 : h % 12
        return "\(h < 12 ? "오전" : "오후") \(h12)시" + (mi > 0 ? " \(mi)분" : "") + "입니다."
    }

    /// 예전 긴 말(「밤, 오후 9시 10분입니다. 해가 진 지 3시간 지났습니다.」) — 다른 곳에서 쓰지 않음
    static func ttaeMalGin(_ now: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: now)
        let h = c.hour ?? 0, mi = c.minute ?? 0
        let ttae: String
        switch h {
        case 4..<6: ttae = "새벽"
        case 6..<11: ttae = "아침"
        case 11..<17: ttae = "낮"
        case 17..<20: ttae = "저녁"
        default: ttae = "밤"
        }
        let h12 = h % 12 == 0 ? 12 : h % 12
        var m = "\(ttae), \(h < 12 ? "오전" : "오후") \(h12)시" + (mi > 0 ? " \(mi)분" : "") + "입니다."
        let w = WichiEngine.shared.jigeum
        if let (tteum, jim) = JodoAllim.hae(now, lat: w?.lat ?? 37.57, lon: w?.lon ?? 126.98) {
            func gil(_ s: TimeInterval) -> String {
                let bun = Int(s / 60)
                if bun < 60 { return "\(max(bun, 1))분" }
                let si = bun / 60, nam = bun % 60
                return nam >= 30 && si < 3 ? "\(si)시간 반" : "\(si)시간"
            }
            if now < tteum { m += " 해 뜨기 \(gil(tteum.timeIntervalSince(now))) 전입니다." }
            else if now < jim { m += " 해 지기까지 \(gil(jim.timeIntervalSince(now))) 남았습니다." }
            else { m += " 해가 진 지 \(gil(now.timeIntervalSince(jim))) 지났습니다." }
        }
        return m
    }

    /// 오늘 해 뜨는 때와 지는 때(미국 해양대기청 셈법을 줄인 것, 몇 분 안쪽으로 맞음)
    static func hae(_ d: Date, lat: Double, lon: Double) -> (Date, Date)? {
        let jaJeong = Calendar.current.startOfDay(for: d)
        let n = Double(Calendar.current.ordinality(of: .day, in: .year, for: d) ?? 1)
        let g = 2 * Double.pi / 365 * (n - 1)
        let eqt = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g))
        let decl = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g) + 0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        let la = lat * .pi / 180
        let cosH = cos(90.833 * .pi / 180) / (cos(la) * cos(decl)) - tan(la) * tan(decl)
        guard cosH > -1, cosH < 1 else { return nil }
        let ha = acos(cosH) * 180 / .pi
        let tz = Double(TimeZone.current.secondsFromGMT(for: d)) / 60
        let tteumBun = 720 - 4 * (lon + ha) - eqt + tz
        let jimBun = 720 - 4 * (lon - ha) - eqt + tz
        return (jaJeong.addingTimeInterval(tteumBun * 60), jaJeong.addingTimeInterval(jimBun * 60))
    }
}
