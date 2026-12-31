// 열차 지켜보기 — 열여섯째 과제(이사장님 12-31 17시 24분 「역을 놓쳤어도 다음역에 도착하면 그 변경된 역을 알아는 봐야」, 안드로이드 YeolchaBogi.kt 와 같음)
//   서울 실시간 열차 위치를 받을 때마다 열차마다 어느 역에 언제 있었는지 적어 두었다가, 타신 때 그 역에 있던 열차를 내 열차로 고름
import Foundation

struct YeolchaBogi {
    struct Bon {
        var yeok: String
        var cheot: Double
        var maj: Double
        var jeon = ""
        var jeonMaj = 0.0
        var jong: String
    }
    private var deul: [String: Bon] = [:]

    mutating func biugi() { deul = [:] }

    mutating func neoki(_ id: String, yeok: String, jong: String, now: Double) {
        guard !id.isEmpty, !yeok.isEmpty else { return }
        guard var b = deul[id] else { deul[id] = Bon(yeok: yeok, cheot: now, maj: now, jong: jong); return }
        if b.yeok != yeok { b.jeon = b.yeok; b.jeonMaj = b.maj; b.yeok = yeok; b.cheot = now }
        b.maj = now
        b.jong = jong
        deul[id] = b
    }

    /// ttae 에 yeok 에서 타신 열차. daeum 은 바로 다음 역, bang 은 방면. 하나로 가려지지 않으면 nil(엉뚱한 열차를 붙잡지 않음)
    func tan(yeok: String, daeum: String, bang: String, ttae: Double, now: Double) -> String? {
        // 그 역에 있다가 다음 역으로 넘어간 열차 — 타신 때와 가장 가까운 것
        let gan = deul.filter { now - $0.value.maj <= 60 && $0.value.yeok == daeum && $0.value.jeon == yeok && $0.value.jeonMaj >= ttae - 60 && $0.value.cheot >= ttae - 5 }
        if !gan.isEmpty { return gan.min { abs($0.value.jeonMaj - ttae) < abs($1.value.jeonMaj - ttae) }?.key }
        // 아직 그 역에 있는 열차 — 방면이 같고 하나뿐일 때만. 다음 역 쪽에서 온 열차는 반대 방향
        let iss = deul.filter { now - $0.value.maj <= 30 && $0.value.yeok == yeok && $0.value.cheot <= ttae + 40 && $0.value.jeon != daeum && !bang.isEmpty && $0.value.jong == bang }
        return iss.count == 1 ? iss.first?.key : nil
    }
}
