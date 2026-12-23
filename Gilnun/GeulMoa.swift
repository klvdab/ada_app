// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 「책자가 부분적으로 보이니까 전체적인 내용을 읽는 기능을 만들어야겠다」
// 여러 장면에서 조금씩 보인 글을 한 쪽으로 모음 — 앞 장면과 겹치는 줄을 찾아 그 앞뒤에 새 줄을 끼움. 단으로 나뉜 쪽은 단마다 차례로.
// 셈만 하고 카메라·말소리는 모름(안드로이드 GeulMoa.kt 와 같은 셈, 흉내 시험 tools/geulmoa_sihum)
import Foundation

struct GeulMoa {
    /// 한 줄과 자리(왼쪽 위가 0, 오른쪽 아래가 1)
    struct Kan { let mal: String; let x0: Double; let y0: Double; let x1: Double; let y1: Double }
    private struct Jul { var mal: String; var key: String; var beon: Int; var pyo: [String: Int]; var jang: Set<Int> }
    private var jul: [Jul] = []
    private var jangBeon = 0
    var su: Int { jul.count }

    /// 한 장면의 줄들(읽는 차례)을 더하고, 새로 생긴 줄 수를 돌려줌
    mutating func deo(_ f0: [String], muge: Int = 1) -> Int {
        var f: [(String, String)] = []
        for m in f0 { let k = GeulMoa.ttuk(m); if k.count >= 2 { f.append((m, k)) } }
        guard !f.isEmpty else { return 0 }
        jangBeon += 1
        // 줄마다 이미 모은 줄 가운데 같은 것 — 앞에서 맞춘 줄 다음 것을 먼저 봄
        var mat = [Int](repeating: -1, count: f.count)
        var ap = -1
        var sseun = Set<Int>()
        for i in f.indices {
            var go = -1
            for j in jul.indices where !sseun.contains(j) && GeulMoa.gatda(jul[j].key, f[i].1) {
                if j > ap { go = j; break }
                if go < 0 { go = j }
            }
            if go >= 0 { mat[i] = go; ap = go; sseun.insert(go) }
        }
        for i in f.indices where mat[i] >= 0 { pyo(mat[i], f[i], muge) }
        guard let cheot = mat.firstIndex(where: { $0 >= 0 }) else {
            for x in f { jul.append(Jul(mal: x.0, key: x.1, beon: muge, pyo: [x.0: muge], jang: [jangBeon])) }
            return f.count
        }
        // 끼울 자리(그 줄 바로 뒤, 첫 줄 앞이면 -1 쪽)마다 모아 뒤에서부터 끼움
        var kkiul: [Int: [(String, String)]] = [:]
        for i in 0..<cheot { kkiul[mat[cheot] - 1, default: []].append(f[i]) }
        var dwi = mat[cheot]
        for i in (cheot + 1)..<max(cheot + 1, f.count) {
            if mat[i] >= 0 { dwi = mat[i] } else { kkiul[dwi, default: []].append(f[i]) }
        }
        for (j, l) in kkiul.sorted(by: { $0.key > $1.key }) {
            jul.insert(contentsOf: l.map { Jul(mal: $0.0, key: $0.1, beon: muge, pyo: [$0.0: muge], jang: [jangBeon]) }, at: j + 1)
        }
        return mat.filter { $0 < 0 }.count
    }

    private mutating func pyo(_ j: Int, _ x: (String, String), _ muge: Int) {
        jul[j].beon += muge
        jul[j].jang.insert(jangBeon)
        jul[j].pyo[x.0, default: 0] += muge
        // 잘리지 않고 길게 보인 것을, 길이가 같으면 여러 번 그렇게 읽힌 것을 씀
        let gil = GeulMoa.ttuk(jul[j].mal).count, sae = x.1.count
        if sae > gil + 1 || (abs(sae - gil) <= 1 && (jul[j].pyo[x.0] ?? 0) > (jul[j].pyo[jul[j].mal] ?? 0)) { jul[j].mal = x.0; jul[j].key = x.1 }
    }

    /// 모은 글 — 한 번만 스친 줄은 헛글로 보고 뺌(그것뿐이면 그대로)
    func gyeolgwa() -> [String] {
        // 가까이 있고 꽤 비슷한데 한 장면에 함께 보인 적이 없으면, 달리 읽힌 같은 줄 — 여러 번 읽힌 쪽만 남김
        //   (「초급은 화요일」·「중급은 목요일」처럼 비슷한 이웃 줄은 한 장면에 함께 보이므로 남음)
        var ppaem = Set<Int>()
        for i in jul.indices where !ppaem.contains(i) {
            for j in (i + 1)..<max(i + 1, min(jul.count, i + 6)) where !ppaem.contains(j) && jul[i].jang.isDisjoint(with: jul[j].jang) {
                guard GeulMoa.biseut(jul[i].key, jul[j].key) else { continue }
                if jul[i].beon >= jul[j].beon { ppaem.insert(j) } else { ppaem.insert(i); break }
            }
        }
        let m = jul.indices.filter { !ppaem.contains($0) }.map { jul[$0] }
        let l = m.filter { $0.beon >= 2 }
        return (l.isEmpty ? m : l).map { $0.mal }
    }

    static func ttuk(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "").uppercased() }

    /// 같은 줄인가 — 똑같거나, 다섯 글자에 한 글자까지만 다르거나, 잘려 보인 토막(네 글자 넘고 긴 것의 열에 넷 넘음)
    static func gatda(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        let (gin, jjal) = a.count >= b.count ? (a, b) : (b, a)
        if jjal.count >= 4, jjal.count * 10 >= gin.count * 4, gin.contains(jjal) { return true }
        guard jjal.count >= 5, gin.count - jjal.count <= 2, a.filter({ $0.isNumber }) == b.filter({ $0.isNumber }) else { return false }
        return dareum(gin, jjal) * 5 <= gin.count
    }

    /// 꽤 비슷한가 — 열 글자에 넷까지 다름, 또는 잘려 보인 것이 거의 들어맞음
    static func biseut(_ a: String, _ b: String) -> Bool {
        let (gin, jjal) = a.count >= b.count ? (a, b) : (b, a)
        guard jjal.count >= 3 else { return false }
        return dareum(gin, jjal) * 10 <= gin.count * 4 || dareum(String(gin.suffix(jjal.count)), jjal) * 10 <= jjal.count * 3 || dareum(String(gin.prefix(jjal.count)), jjal) * 10 <= jjal.count * 3
    }

    /// 고쳐야 같아지는 글자 수
    private static func dareum(_ gin: String, _ jjal: String) -> Int {
        let x = Array(gin), y = Array(jjal)
        if x.isEmpty || y.isEmpty { return max(x.count, y.count) }
        var ap = Array(0...y.count)
        for i in 1...x.count {
            var ji = [i] + [Int](repeating: 0, count: y.count)
            for j in 1...y.count { ji[j] = min(ap[j] + 1, ji[j - 1] + 1, ap[j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1)) }
            ap = ji
        }
        return ap[y.count]
    }

    /// 읽는 차례 — 세로로 빈 틈이 있으면 왼쪽 단부터, 아니면 가장 넓게 벌어진 줄 사이에서 위아래로 나눔
    static func charye(_ l: [Kan]) -> [Kan] {
        guard l.count > 1 else { return l }
        let nopi = l.map { $0.y1 - $0.y0 }.sorted()[l.count / 2]
        let gx = l.sorted { $0.x0 < $1.x0 }
        var kkeut = gx[0].x1, teumX = 0.015, ix = -1
        for i in 1..<gx.count {
            let t = gx[i].x0 - kkeut
            if t > teumX, i >= 3, gx.count - i >= 3 { teumX = t; ix = i }
            kkeut = max(kkeut, gx[i].x1)
        }
        if ix > 0 { return charye(Array(gx[0..<ix])) + charye(Array(gx[ix...])) }
        let gy = l.sorted { $0.y0 < $1.y0 }
        kkeut = gy[0].y1
        var teumY = nopi * 0.7, iy = -1
        for i in 1..<gy.count {
            let t = gy[i].y0 - kkeut
            if t > teumY { teumY = t; iy = i }
            kkeut = max(kkeut, gy[i].y1)
        }
        if iy > 0 { return charye(Array(gy[0..<iy])) + charye(Array(gy[iy...])) }
        // 같은 줄(가운데 높이가 글자 반 높이 안)끼리는 왼쪽부터
        var nam = gy, out: [Kan] = []
        while let a = nam.first {
            let g = (a.y0 + a.y1) / 2
            let hj = nam.filter { abs(($0.y0 + $0.y1) / 2 - g) <= nopi * 0.5 }
            nam.removeAll { abs(($0.y0 + $0.y1) / 2 - g) <= nopi * 0.5 }
            out += hj.sorted { $0.x0 < $1.x0 }
        }
        return out
    }
}
