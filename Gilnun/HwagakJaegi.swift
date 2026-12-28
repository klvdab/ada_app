// 2.516.16 (할일장 대클 43번 ②, 이사장님 12-28 23시 1분 「그래」) 「화각 재 줘」 — A4 종이를 30센티미터 앞에 세우면
//   사진 속 종이 크기로 이 폰 카메라가 30센티미터에서 실제로 가로·세로 몇 센티미터를 보는지 재어 말씀드리고 서버 기록(hwagak_jaegi)에 남김.
//   규격값(카메라가 알려 주는 화각으로 셈한 값)도 함께 — 기종별 표를 모아 거리 안내(③)에 씀. 사진은 남기지 않음
import Foundation
import Vision
import CoreImage

final class HwagakJaegi {
    static let shared = HwagakJaegi()
    private let jul = DispatchQueue(label: "gilnun.hwagak")
    private(set) var dolda = false
    private var sijakT = Date()
    private var allimT = Date.distantPast
    private var moeum: [(Double, Double)] = []      // 잰 가로·세로(센티) — jul 에서만
    private var gyu: (Double, Double) = (0, 0)       // 규격으로 셈한 가로·세로
    private var jeonNeolbi: Nun.Neolbi?
    static let geori = 30.0                          // 센티

    /// 「화각 재 줘」「화각 재기」「화각 측정」
    static func mal(_ z: String) -> Bool { z.count <= 14 && z.contains("화각") && (z.contains("재") || z.contains("측정") || z.contains("알아")) }

    func sijak() {
        guard !dolda else { SoriEngine.shared.kkokMal("지금 화각을 재는 중입니다."); return }
        dolda = true; sijakT = Date(); allimT = Date()
        jul.async { self.moeum = [] }
        // 넓이는 보통으로(가깝게·멀리 보기면 종이가 다 들어오지 않음) — 마치면 되돌림
        let n = Nun.shared
        if n.neolbi != .botong { jeonNeolbi = n.neolbi; n.neolbiImsi(.botong) } else { jeonNeolbi = nil }
        Girok.shared.namgi("hwagak_jaegi", ["sijak": true])
        SoriEngine.shared.kkokMal("화각을 잽니다. A4 종이를 세워 두고, 30센티미터 자로 종이와 폰 사이를 맞춘 뒤 폰을 종이 가운데로 똑바로 향해 주십시오. 다 재면 알려 드립니다.")
        Nun.shared.deul("hwagak", gan: 0.5, gakkai: false, jul: jul, jang: { [weak self] j in self?.jang(j) }) { [weak self] ok in
            if !ok { self?.kkeut("카메라를 열지 못해 화각을 재지 못했습니다.") }
        }
    }

    func kkeut(_ mal: String?) {
        guard dolda else { return }
        dolda = false
        Nun.shared.naga("hwagak")
        if let j = jeonNeolbi { jeonNeolbi = nil; if Nun.shared.neolbi == .botong { Nun.shared.neolbiImsi(j) } }
        if let m = mal { SoriEngine.shared.kkokMal(m) }
    }

    private func allim(_ m: String) {
        DispatchQueue.main.async {
            guard self.dolda, Date().timeIntervalSince(self.allimT) > 4 else { return }
            self.allimT = Date()
            SoriEngine.shared.mal(m)
        }
    }

    /// 사진 한 장(jul)
    private func jang(_ j: NunJang) {
        if Date().timeIntervalSince(sijakT) > 40 {
            DispatchQueue.main.async { Girok.shared.namgi("hwagak_jaegi", ["mot": true]); self.kkeut("40초 안에 종이를 찾지 못해 화각 재기를 그만둡니다. 다시 하시려면 화각 재 줘라고 하십시오.") }
            return
        }
        let px = j.px
        var w = Double(CVPixelBufferGetWidth(px)), h = Double(CVPixelBufferGetHeight(px))
        if [.left, .right, .leftMirrored, .rightMirrored].contains(j.bang) { swap(&w, &h) }   // 바로 세운 그림의 가로·세로
        let rq = VNDetectRectanglesRequest()
        rq.minimumAspectRatio = 0.55; rq.maximumAspectRatio = 0.85
        rq.minimumSize = 0.15; rq.quadratureTolerance = 20; rq.minimumConfidence = 0.5; rq.maximumObservations = 1
        try? VNImageRequestHandler(cvPixelBuffer: px, orientation: j.bang, options: [:]).perform([rq])
        guard let r = rq.results?.first else { allim("종이가 보이지 않습니다. 폰을 종이 쪽으로 똑바로 향해 주십시오."); return }
        let pts = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft].map { CGPoint(x: $0.x * w, y: $0.y * h) }
        let bb = r.boundingBox
        if bb.minX < 0.02 || bb.minY < 0.02 || bb.maxX > 0.98 || bb.maxY > 0.98 { allim("종이가 화면 끝에 걸렸습니다. 폰을 종이 가운데로 향해 주십시오."); return }
        // 종이 가운데가 화면 가운데에서 많이 비켜 있으면 시계 방향으로 알림(비전 좌표는 아래가 0)
        let dx = Double(bb.midX) - 0.5, dy = 0.5 - Double(bb.midY)
        if max(abs(dx), abs(dy)) > 0.18 {
            let si = abs(dx) >= abs(dy) ? (dx > 0 ? 3 : 9) : (dy > 0 ? 6 : 12)
            allim("종이가 \(si)시 쪽에 있습니다. 폰을 \(si)시 쪽으로 조금 돌려 주십시오."); return
        }
        func gil(_ a: CGPoint, _ b: CGPoint) -> Double { Double(hypot(a.x - b.x, a.y - b.y)) }
        let s1 = (gil(pts[0], pts[1]) + gil(pts[3], pts[2])) / 2   // 위아래 변
        let s2 = (gil(pts[0], pts[3]) + gil(pts[1], pts[2])) / 2   // 좌우 변
        let gin = max(s1, s2), jjal = min(s1, s2)
        guard jjal > 0, (0.6...0.82).contains(jjal / gin) else { allim("종이가 비뚤게 보입니다. 폰을 종이와 나란히 똑바로 세워 주십시오."); return }
        let ppcm = (gin / 29.7 + jjal / 21.0) / 2                   // 센티당 점
        let garo = w / ppcm, sero = h / ppcm
        // 규격: 긴 쪽 시야(sijya)로 30센티미터에서 보이는 길이
        let gk = 2 * Self.geori * tan(j.sijya * .pi / 360)
        let gyuGaro = w >= h ? gk : gk * w / h, gyuSero = w >= h ? gk * h / w : gk
        moeum.append((garo, sero)); gyu = (gyuGaro, gyuSero)
        if moeum.count == 1 { DispatchQueue.main.async { SoriEngine.shared.sori(.jeomOk) } }
        guard moeum.count >= 5 else { return }
        let gs = moeum.map { $0.0 }.sorted(), ss = moeum.map { $0.1 }.sorted()
        let mg = gs[gs.count / 2], ms = ss[ss.count / 2]
        let r1 = { (x: Double) in (x * 10).rounded() / 10 }
        let gy = gyu
        moeum = []
        DispatchQueue.main.async {
            guard self.dolda else { return }
            Girok.shared.namgi("hwagak_jaegi", ["garo_cm": r1(mg), "sero_cm": r1(ms), "gyu_garo_cm": r1(gy.0), "gyu_sero_cm": r1(gy.1),
                                                "geori_cm": Self.geori, "sijya_do": r1(j.sijya), "garo_px": Int(w), "sero_px": Int(h)])
            let ch = { (x: Double) in String(format: "%.0f", x) }
            self.kkeut("다 쟀습니다. 이 폰은 30센티미터에서 가로 \(ch(mg))센티미터, 세로 \(ch(ms))센티미터를 봅니다. 카메라 규격으로 셈하면 가로 \(ch(gy.0))센티미터, 세로 \(ch(gy.1))센티미터입니다. 기록에 남겼습니다.")
        }
    }
}
