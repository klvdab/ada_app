import Foundation

/// 2.516.18 열두째 과제 끝난 가실 곳 놓기·다리 위 지하철(이사장님 12-31 16시 58분 「하고 싶은대로 해」, 두 폰 같음)
///   12-31 이사장님 기록에서 — 3호선이 한강 다리를 건널 때 걷는 안내로 바꿈, 되돌아오는 차에서 「길에서 벗어났습니다」 12번,
///   도착한 곳으로 다시 안내, 약수역에 내린 뒤 약수역으로 다시 안내, 한자리에서 같은 방향 말 70번
enum GasilNoki {
    /// 지하철에서 땅 위로 나와 걷고 계신가 — 위성만 잡힌 것(다리 위·지상 구간)으로는 보지 않음. 15초 넘게 걸으시고, 느리고, 1분 안에 빠르게 달린 적이 없을 때만
    static func jisangNaom(georeum15: Bool, kmh: Double, ppareunDwi: Double) -> Bool { georeum15 && kmh < 8 && ppareunDwi > 60 }

    /// 가실 곳이 내린 역 그 자체인가(「약수역 6호선」과 약수) — 출구를 말씀하셨으면 그 출구까지 안내
    static func yeokGeuJache(_ mok: String, _ naerin: String) -> Bool {
        let m = mok.trimmingCharacters(in: .whitespaces)
        guard m.range(of: "^\\S+?역\\s*([0-9가-힣.]*선)?$", options: .regularExpression) != nil, let k = m.range(of: "역", options: .backwards) else { return false }
        var n = naerin.trimmingCharacters(in: .whitespaces)
        if n.hasSuffix("역") { n = String(n.dropLast()) }
        // 이름 속에 「역」이 또 든 곳(역삼역·동대문역사문화공원역)도 맞게 — 맨 뒤의 「역」 앞까지
        return String(m[..<k.lowerBound]) == n
    }

    /// 도착한 뒤 그 가실 곳을 놓을 때인가 — 10분이 지났거나 200미터 넘게 떠나심
    static func dochakNoki(jinanCho: Double, geori: Double?) -> Bool { jinanCho > 600 || (geori ?? 0) > 200 }

    /// 차 안 길 벗어남 — 가실 곳에서 거듭 멀어지면 가실 곳이 바뀌셨는지 한 번 여쭙고 되풀이하지 않음
    struct Meol {
        enum Mal { case botong, yeojjum, joyong, dasi }
        private(set) var joyong = false
        private var su = 0, ap = -1.0, mak = 0.0, malTtae = 0.0
        init() {}
        /// 길에서 벗어났을 때 — naerim: 「내리셔도 좋습니다」를 이미 말했는가, now: 초
        mutating func beoseo(_ d: Double, naerim: Bool, now: Double) -> Mal {
            if joyong {
                if naerim || now - malTtae < 300 { return .joyong }
                malTtae = now
                return .dasi
            }
            su = (ap >= 0 && d > ap + 100) ? su + 1 : 0
            ap = d
            if su >= (naerim ? 1 : 2) { joyong = true; mak = d; malTtae = now; return .yeojjum }
            return .botong
        }
        /// 다시 300미터 넘게 가까워지면 보통 안내로
        mutating func boda(_ d: Double) {
            guard joyong else { return }
            if d > mak { mak = d }
            if d < mak - 300 { biugi() }
        }
        mutating func biugi() { joyong = false; su = 0; ap = -1 }
    }

    /// 걷는 중 「길은 몇 시 방향입니다」 — 한자리에서 같은 방향이면 두 번까지만. 세 걸음 걷거나 몸을 돌리시면 다시 말함
    struct Gateun {
        private var s = -1, g = 0, la = 0.0, lo = 0.0, su = 0
        init() {}
        mutating func malhalkka(_ si: Int, _ georeum: Int, _ la1: Double, _ lo1: Double, _ ochae: Double) -> Bool {
            let umjik = (pow((la1 - la) * 111000, 2) + pow((lo1 - lo) * 88000, 2)).squareRoot()
            if si == s, georeum - g >= 0, georeum - g <= 2, umjik < max(10, ochae) { su += 1; return su < 2 }
            s = si; g = georeum; la = la1; lo = lo1; su = 0
            return true
        }
    }
}
