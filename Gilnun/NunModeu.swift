// 눈의 두 모드 — 길이동모드·상세모드 (길눈 2.515.0 빌드 12, 대클, 이사장님 승인 2026-12-24 15시 18분 「그래. 한 번 기대해 보자」)
// 이사장님 정의(15시 13분): 길을 걸을 때가 진짜 길눈이 필요한 때 — 길을 나서면 눈을 휘둥그렇게 뜨고 보는 범위를 넓혀 더 많이 보고,
// 말은 20퍼센트 더 빠르고 간단하게. 멈춰 있거나 앉아 있을 때는 상세모드로 16대 원칙대로 자세히.
//   - 길이동모드: 길 안내를 시작하거나 걷기 시작하면 저절로. 폰은 가장 넓게(광각) 보고, 큰 눈은 걷는 동안에도 몇 초마다 한 장을 진행 방향 위주로 짧게,
//     폰 눈의 물건 이름·색 같은 곁가지는 말하지 않음, 눈의 말은 20퍼센트 빠르게. 길 안내 말이 늘 먼저(눈은 틈에)
//   - 상세모드: 걸음이 10초쯤 멎으면 저절로. 넓이는 쓰시던 대로, 큰 눈은 장면이 바뀔 때 자세히
//   - 「길이동모드」「상세모드」라고 하시면 바로 바꾸고, 바꾼 쪽으로 붙들어 둠(「자동모드」라고 하시면 다시 저절로 — 2.516.9 이사장님 12-27 「저절로모드보다는 자동모드가 낫겠다」, 옛 말도 알아들음)
// 2.516.9 (대클, 할일장 대클 1번, 이사장님 12-27 13시 59분 「1」) 26일 차 안에서 129번 바뀌며 떠들던 것 고침:
//   ① 차에 타면 드라이빙모드를 붙듦 — 신호·막힘으로 서도 그대로. 차가 아니고 걷는 신호가 20초 이어지거나, 차 여정이 도착이거나, 차 신호 없이 2분 멈춰 있어야 내림
//   ② 걷기·멈춤은 새 상태가 8초(상세는 10초) 이어져야 바꿈 ③ 이름은 차에 탈 때·내릴 때만 말하고 걷기·멈춤 사이는 높은 띵 소리만 ④ 「무슨 모드」라고 물으시면 지금 모드를 답함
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
    private var hubo: Modeu?             // 2.516.9 바뀔 후보와 그 후보가 시작된 때
    private var huboT: Date?
    private var georeumT: Date?          // 2.516.9 걷는 신호가 끊김 없이 시작된 때
    private var naerimT: Date?           // 2.516.9 드라이빙 중 차에서 내린 신호가 시작된 때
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
        butdeum = false; hubo = nil; huboT = nil; naerimT = nil
    }

    private var ppareunT: Date?   // 2.516.10 빠르기가 초속 4미터를 넘기 시작한 때
    private func salpigi() {
        guard dolgo, !butdeum else { return }
        let now = Date()
        let annae = AnnaeEngine.shared.namEunGeori != nil
        let yj = YeojeongEngine.shared.jigeum
        let chaYeojeong = yj.map { $0.talgeot == .cha && $0.danggye != .dochak } ?? false
        let chaDochak = yj.map { $0.talgeot == .cha && $0.danggye == .dochak } ?? false
        // 2.516.10 (이사장님 12-27 21시 9분 기록) 건물 안·지하에서 위치가 튀면(오차 245미터) 빠르기가 크게 잡혀 차로 잘못 봄
        //   — 오차 30미터 안의 위성 자리 빠르기만 믿고, 초속 4미터를 4초 넘게 이어야 차로 봄
        let w = WichiEngine.shared.jigeum
        let sok0 = w?.sokdo ?? 0
        let mideum = w.map { $0.ochae > 0 && $0.ochae <= 30 && !$0.jjimjak && !$0.georeumChu } ?? false
        let sok = mideum ? sok0 : 0
        if sok > 4 { if ppareunT == nil { ppareunT = now } } else { ppareunT = nil }
        let ppareum = ppareunT.map { now.timeIntervalSince($0) >= 4 } ?? false
        let chaSinho = chaAn || ppareum || (chaYeojeong && !georeum && sok > 1.5)
        if georeum { if georeumT == nil { georeumT = now } } else { georeumT = nil }
        let georeumGan = georeumT.map { now.timeIntervalSince($0) } ?? 0
        // ① 차 안 — 드라이빙모드를 붙듦
        if modeu == .deuraibing {
            hubo = nil; huboT = nil
            if chaSinho { naerimT = nil; return }
            if naerimT == nil { naerimT = now }
            let gan = now.timeIntervalSince(naerimT!)
            if (georeumGan >= 20 && gan >= 20) || (chaDochak && gan >= 8) {
                naerimT = nil; bakkugi(georeum || annae ? .gilIdong : .sangse, sori: true)
            } else if !georeum && gan >= 120 {
                naerimT = nil; bakkugi(.sangse, sori: true)
            }
            return
        }
        naerimT = nil
        // ② 그 밖 — 새 상태가 이어져야 바꿈
        let sae: Modeu = chaSinho ? .deuraibing : ((annae || georeum) ? .gilIdong : .sangse)
        if sae == modeu { hubo = nil; huboT = nil; meomchumT = nil; return }
        if hubo != sae { hubo = sae; huboT = now; return }
        let gidarim: TimeInterval = sae == .sangse ? 10 : 8
        if let t = huboT, now.timeIntervalSince(t) >= gidarim { hubo = nil; huboT = nil; bakkugi(sae, sori: true) }
    }

    private func bakkugi(_ m: Modeu, sori: Bool) {
        guard m != modeu else { return }
        let jeonModeu = modeu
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
        if sori {
            // ③ 2.516.10 (이사장님 12-27 21시 16분 「드라이빙모드니 보행모드니 말하지 않기로 했는데」) 저절로 바뀔 때는 어떤 때도 이름을 말하지 않고 띵 소리만
            //   — 궁금하시면 「무슨 모드」, 말로 정하시면 그때만 이름을 대답함(malBatgi)
            SoriEngine.shared.sori(.jeomOk)
        }
        Girok.shared.namgi("nun_modeu", ["modeu": m.rawValue, "butdeum": butdeum, "georeum": georeum, "annae": AnnaeEngine.shared.namEunGeori != nil, "jeon": jeonModeu.rawValue, "chaAn": chaAn])
    }

    /// 2.516.9 「무슨 모드」「지금 모드」「어떤 모드」 — 물음인가(눈을 새로 뜨지 않음)
    static func mureum(_ z: String) -> Bool {
        z.count <= 12 && (z.contains("무슨모드") || z.contains("지금모드") || z.contains("어떤모드") || z.contains("모드뭐") || z.contains("몇모드"))
    }
    /// 2.516.17 (할일장 대클 3번, 이사장님 12-28 21시 44분 「그래」) 「지금은 큰 눈이 보는 거니」 — 카메라 눈·큰 눈이 보는 중인지 물음인가
    static func keunNunMureum(_ z: String) -> Bool {
        z.count <= 20 && z.contains("큰눈") && !z.contains("꺼") && !z.contains("켜줘")
            && ["보는거", "보고있", "보니", "보냐", "보나", "켜져", "켜졌", "켜있", "떠있", "떴", "뜬거", "뜨고", "하는거", "하고있", "돌아가", "작동"].contains { z.contains($0) }
    }
    func keunNunDap() -> String {
        if !BogiNun.shared.kyeojim { return "지금은 카메라 눈이 감겨 있어 큰 눈도 보지 않습니다. 눈 떠 줘라고 하시면 봅니다." }
        if KeunNun.shared.kyeojim { return "네, 지금 큰 눈이 보고 있습니다. 지금 " + modeu.ireum + "입니다." }
        if !Seoljeong.shared.keunNun { return "지금은 폰 카메라 눈만 보고 있습니다. 큰 눈은 설정의 큰 눈 단추가 꺼져 있어 보지 않습니다." }
        return "지금은 폰 카메라 눈만 보고 있고, 큰 눈은 쉬고 있습니다."
    }

    /// 지금 모드를 답함
    func dapHagi() {
        if !dolgo { SoriEngine.shared.kkokMal("카메라 눈이 감겨 있어 지금은 모드가 없습니다. 눈 떠 줘라고 하시면 자동모드로 봅니다."); return }
        SoriEngine.shared.kkokMal("지금 " + modeu.ireum + "입니다. " + (butdeum ? "말로 정하신 모드입니다. 자동모드라고 하시면 저절로 바꿉니다." : "자동모드라 걷기, 차, 멈춤에 따라 저절로 바뀝니다."))
    }

    /// 말로 바꾸기 — 「보행모드」「드라이빙모드」「상세모드」「자동모드」. 알아들었으면 true
    func malBatgi(_ z: String) -> Bool {
        guard z.count <= 12 else { return false }
        if z.contains("드라이빙모드") && !z.contains("꺼") && !z.contains("끝") {
            butdeum = true
            if modeu == .deuraibing { SoriEngine.shared.kkokMal("드라이빙모드입니다.") } else { bakkugi(.deuraibing, sori: false); SoriEngine.shared.kkokMal("드라이빙모드입니다.") }   // 말로 정하셨을 때만 이름을 대답
            return true
        }
        if z.contains("보행모드") || z.contains("걷기모드") || z.contains("길이동모드") || z.contains("이동모드") || z.contains("길모드") {
            butdeum = true
            if modeu == .gilIdong { SoriEngine.shared.kkokMal("보행모드입니다.") } else { bakkugi(.gilIdong, sori: false); SoriEngine.shared.kkokMal("보행모드입니다.") }   // 말로 정하셨을 때만 이름을 대답
            return true
        }
        if z.contains("상세모드") || z.contains("자세히모드") {
            butdeum = true
            if modeu == .sangse { SoriEngine.shared.kkokMal("상세모드입니다.") } else { bakkugi(.sangse, sori: false); SoriEngine.shared.kkokMal("상세모드입니다.") }   // 말로 정하셨을 때만 이름을 대답
            return true
        }
        if z.contains("자동모드") || z.contains("저절로모드") {
            butdeum = false; hubo = nil; huboT = nil; naerimT = nil
            SoriEngine.shared.kkokMal("자동모드입니다. 걸으시면 보행모드, 차를 타시면 드라이빙모드, 멈추시면 상세모드로 바꿉니다. 차 안에서는 신호에 서도 드라이빙모드 그대로입니다.")
            salpigi()
            return true
        }
        return false
    }
}
