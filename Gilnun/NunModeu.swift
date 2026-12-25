// 눈의 두 모드 — 길이동모드·상세모드 (길눈 2.515.0 빌드 12, 대클, 이사장님 승인 2026-12-24 15시 18분 「그래. 한 번 기대해 보자」)
// 이사장님 정의(15시 13분): 길을 걸을 때가 진짜 길눈이 필요한 때 — 길을 나서면 눈을 휘둥그렇게 뜨고 보는 범위를 넓혀 더 많이 보고,
// 말은 20퍼센트 더 빠르고 간단하게. 멈춰 있거나 앉아 있을 때는 상세모드로 16대 원칙대로 자세히.
//   - 길이동모드: 길 안내를 시작하거나 걷기 시작하면 저절로. 폰은 가장 넓게(광각) 보고, 큰 눈은 걷는 동안에도 몇 초마다 한 장을 진행 방향 위주로 짧게,
//     폰 눈의 물건 이름·색 같은 곁가지는 말하지 않음, 눈의 말은 20퍼센트 빠르게. 길 안내 말이 늘 먼저(눈은 틈에)
//   - 상세모드: 걸음이 10초쯤 멎으면 저절로. 넓이는 쓰시던 대로, 큰 눈은 장면이 바뀔 때 자세히
//   - 「길이동모드」「상세모드」라고 하시면 바로 바꾸고, 바꾼 쪽으로 붙들어 둠(「저절로 모드」라고 하시면 다시 저절로)
//   - 10월 27일에 정한 「길 안내를 시작하면 카메라 눈을 끔」은 이 정의로 바뀜(늘 보는 눈일 때)
import Foundation
import CoreMotion
import UIKit

final class NunModeu {
    static let shared = NunModeu()
    // 2.516.4 과제 9(이사장님 12-25 23시 8분 「걸어서 이동하는 모드, 드라이빙모드 … 차가 멈추든 보행을 멈추든 서 있는 것은 같으니 그때는 상세모드」)
    //   gilIdong(옛 이름 길이동모드)은 이제 「보행모드」, 차 안은 「드라이빙모드」, 멈추면 「상세모드」
    enum Modeu: String { case gilIdong, deuraibing, sangse
        var ireum: String { self == .gilIdong ? "보행모드" : (self == .deuraibing ? "드라이빙모드" : "상세모드") }
    }

    private(set) var modeu: Modeu = .sangse
    private var butdeum = false          // 말로 정하셨으면 저절로 바꾸지 않음
    private let hwaldong = CMMotionActivityManager()
    private var georeum = false          // 몸 움직임이 걷기·뛰기
    private var chaAn = false            // 2.516.4 몸 움직임이 차 안(자동차)
    private var meomchumT: Date?
    private var sigye: Timer?
    private var dolgo = false
    private var jeonNeolbi: Nun.Neolbi?

    var gilIdong: Bool { modeu == .gilIdong }          // 보행모드
    var deuraibing: Bool { modeu == .deuraibing }      // 2.516.4 드라이빙모드
    var umjigineunJung: Bool { modeu != .sangse }      // 보행이든 차든 지나는 것을 읽는 중

    /// 카메라 눈이 뜨면 켬(메인)
    func sijak() {
        guard !dolgo else { return }
        dolgo = true
        if CMMotionActivityManager.isActivityAvailable() {
            hwaldong.startActivityUpdates(to: .main) { [weak self] a in
                guard let self = self, let a = a, a.confidence != .low else { return }
                self.georeum = (a.walking || a.running) && !a.automotive
                self.chaAn = a.automotive
            }
        }
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.salpigi() }
        salpigi()
    }

    /// 카메라 눈이 감기면 끔(메인)
    func kkeugi() {
        guard dolgo else { return }
        dolgo = false
        hwaldong.stopActivityUpdates()
        sigye?.invalidate(); sigye = nil
        if modeu != .sangse { bakkugi(.sangse, sori: false) }
        butdeum = false
    }

    private func salpigi() {
        guard dolgo, !butdeum else { return }
        let annae = AnnaeEngine.shared.namEunGeori != nil
        let chaYeojeong = YeojeongEngine.shared.jigeum.map { $0.talgeot == .cha && $0.danggye != .dochak } ?? false
        let cha = chaAn || (chaYeojeong && !georeum)
        // 차가 움직이는 중인가 — 차 여정이면 폰 빠르기로(신호에 잠깐 서면 10초 뒤 상세모드)
        let chaUmjik = cha && ((WichiEngine.shared.jigeum?.sokdo ?? 0) > 1.5 || chaAn)
        if chaUmjik {
            meomchumT = nil
            if modeu != .deuraibing { bakkugi(.deuraibing, sori: true) }
        } else if annae || georeum {
            meomchumT = nil
            if modeu != .gilIdong { bakkugi(.gilIdong, sori: true) }
        } else if modeu != .sangse {
            if meomchumT == nil { meomchumT = Date() }
            if let t = meomchumT, Date().timeIntervalSince(t) >= 10 { bakkugi(.sangse, sori: true) }
        }
    }

    private func bakkugi(_ m: Modeu, sori: Bool) {
        guard m != modeu else { return }
        modeu = m
        let n = Nun.shared
        if m == .gilIdong || m == .deuraibing {
            // 넓게 — 폰 카메라에 광각이 있을 때만(안경은 그대로)
            if !n.bakkatIneun, n.neolbi != .neolge {
                jeonNeolbi = n.neolbi
                n.neolbiImsi(.neolge)
            }
        } else if let j = jeonNeolbi {
            jeonNeolbi = nil
            if Nun.shared.neolbi == .neolge { n.neolbiImsi(j) }
        }
        KeunNun.shared.modeuBakkwim()
        if sori { SoriEngine.shared.kkokMal(m.ireum + ".", .jeongbo) }
        Girok.shared.namgi("nun_modeu", ["modeu": m.rawValue, "butdeum": butdeum, "georeum": georeum, "annae": AnnaeEngine.shared.namEunGeori != nil])
    }

    /// 말로 바꾸기 — 「길이동모드」「상세모드」「저절로 모드」. 알아들었으면 true
    func malBatgi(_ z: String) -> Bool {
        guard z.count <= 12 else { return false }
        if z.contains("드라이빙모드") && !z.contains("꺼") && !z.contains("끝") {
            butdeum = true
            if modeu == .deuraibing { SoriEngine.shared.kkokMal("드라이빙모드입니다.") } else { bakkugi(.deuraibing, sori: true) }
            return true
        }
        if z.contains("보행모드") || z.contains("걷기모드") || z.contains("길이동모드") || z.contains("이동모드") || z.contains("길모드") {
            butdeum = true
            if modeu == .gilIdong { SoriEngine.shared.kkokMal("보행모드입니다.") } else { bakkugi(.gilIdong, sori: true) }
            return true
        }
        if z.contains("상세모드") || z.contains("자세히모드") {
            butdeum = true
            if modeu == .sangse { SoriEngine.shared.kkokMal("상세모드입니다.") } else { bakkugi(.sangse, sori: true) }
            return true
        }
        if z.contains("저절로모드") || z.contains("자동모드") {
            butdeum = false
            SoriEngine.shared.kkokMal("걸으시면 보행모드, 차가 달리면 드라이빙모드, 10초 넘게 멈추시면 상세모드로 저절로 바꿉니다.")
            salpigi()
            return true
        }
        return false
    }
}
