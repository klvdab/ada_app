import Foundation
// 점지도 따라가기 셈 시험 — 100미터 곧게, 왼쪽으로 꺾어 150미터, 다시 오른쪽으로 꺾어 60미터. 여러 보폭·폰 놓임으로 걸어 봄(안드로이드 Main.kt 와 같은 문제)
var teul = 0
func hwa(_ a: Bool, _ m: String) { if !a { teul += 1; print("틀림:", m) } }
let bang: [Double] = (0...310).map { $0 < 100 ? 0 : ($0 < 250 ? -90 : 0) }
var sx: UInt64 = 1234567
func u() -> Double { sx ^= sx << 13; sx ^= sx >> 7; sx ^= sx << 17; return Double(sx >> 11) * 1.1102230246251565e-16 }
func g() -> Double { let a = u(), c = u(); return (-2 * log(a + 1e-300)).squareRoot() * cos(2 * Double.pi * c) }
var keun = 0, n = 0, iljjik = 0, mot = 0
for (bi, bo) in [0.45, 0.52, 0.60, 0.68].enumerated() { for no in [0.0, 130.0] { for dol in [false, true] {
    let t = JeomTtara(bang: bang, jaenBopok: nil)
    var s = 0.0, off = no, k = 0, dn = false
    while s < 310 {
        k += 1; s += bo * (1 + 0.06 * g())
        let jase = dol && k >= 320 && k < 323
        if dol && k == 320 { off += 70 }
        t.georeum(bang[min(310, Int(s))] + off + 8 * g(), jase: jase)
        if !dn && t.dochak { dn = true; if 310 - s > 30 { iljjik += 1 } }
        if s > 130 && s < 240 && k % 10 == 0 { n += 1; if abs(t.jari - s) > 15 { keun += 1 } }
    }
    for _ in 0..<15 { t.georeum(off + 8 * g()) }
    if !t.dochak { mot += 1 }
    _ = bi
} } }
print("첫 꺾임 뒤 15미터 넘게 틀림 \(keun)/\(n), 일찍 도착 \(iljjik), 도착 모름 \(mot) (16번 가운데)")
hwa(Double(keun) <= Double(n) * 0.25, "자리"); hwa(iljjik <= 1, "일찍 도착"); hwa(mot <= 2, "도착 모름")
let t = JeomTtara(bang: bang, jaenBopok: 0.5); for _ in 0..<60 { t.georeum(5) }; t.yeogi(40); hwa(abs(t.jari - 40) < 2, "여기야")
let bp = JeomTtara.bangPyo(nu: [0, 10, 20], x: [0, 0, 10], y: [0, 10, 10]); hwa(abs(bp[2]) < 1 && abs(bp[18] - 90) < 1, "방향표")
print(teul == 0 ? "따라가기 시험 모두 맞음" : "틀린 것 \(teul)"); exit(teul == 0 ? 0 : 1)
