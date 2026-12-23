// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 공간 설명 첫 단계 — 제자리에서 한 바퀴 도시면 어느 방향에 무엇이 있는지 모아서 말함
//   한 장면을 셋으로 나누어(폰 안의 사진 갈래 알아보기) 방향을 가림. 몸이 돈 각도는 안경의 회전 감지(보내 줄 때)나 폰의 몸 센서로 잼. 사진은 담지도 보내지도 않음.
//   방의 크기(가로·세로 몇 미터)는 둘째 단계
import Foundation
import Vision
import ImageIO

final class GongganBogi: ObservableObject {
    static let shared = GongganBogi()
    @Published private(set) var dolgo = false
    /// 카메라 눈이 꺼져 있을 때 시키셨으면 켜진 뒤 시작(20초 안에 켜졌을 때만)
    private var yeyakT = Date.distantPast
    var yeyak: Bool {
        get { Date().timeIntervalSince(yeyakT) < 20 }
        set { yeyakT = newValue ? Date() : .distantPast }
    }
    private let jul = DispatchQueue(label: "gilnun.gonggan")
    private var sem = GongganSem()
    private var sigye: Timer?
    private var momNaega = false
    private var ponGijun = 0.0
    private var sijakT = Date(), umjigimT = Date(), majimakGak = 0.0, malKan = 0, dokchok = false
    private var malT: Date?

    /// 도시거나 결과를 말하는 동안에는 다른 말이 끼어들지 않게(위험 경고는 그대로)
    var jongyong: Bool {
        if dolgo { return true }
        guard let t = malT else { return false }
        if Date().timeIntervalSince(t) < 1 || SoriEngine.shared.malhaneunJung { return true }
        malT = nil
        return false
    }

    /// 처음 보신 쪽에서 돈 각도(3시 쪽 +) — 안경과 폰 가운데 더 많이 돈 것(폰을 책상에 두셨거나, 안경이 회전을 보내지 않을 수 있음)
    private var gak: Double {
        let p = MomSensor.shared.nujeokDol - ponGijun
        #if META_ANGYEONG
        if let a = MetaNun.meoriSem.dolGak, abs(a) > abs(p) { return a }
        #endif
        return p
    }

    func sijak() {
        yeyak = false
        guard BogiNun.shared.kyeojim, !dolgo else { return }
        JeoncheIlgi.shared.kkeugi()
        sem = GongganSem()
        if !MomSensor.shared.dollyeo { MomSensor.shared.kyeogi(); momNaega = true }
        ponGijun = MomSensor.shared.nujeokDol
        #if META_ANGYEONG
        MetaNun.meoriSem.dolSijak()
        #endif
        sijakT = Date(); umjigimT = Date(); majimakGak = 0; malKan = 0; dokchok = false; malT = nil
        dolgo = true
        NunMal.shared.biugi()
        SoriEngine.shared.kkokMal("공간 보기입니다. 지금 보시는 쪽이 12시입니다. 제자리에서 3시 쪽으로 천천히 한 바퀴 도십시오.")
        Girok.shared.namgi("gonggan", ["sijak": true])
        Nun.shared.deul("gonggan", gan: 0.6, jul: jul, jang: { [weak self] j in
            guard let self = self else { return }
            var g = 0.0
            DispatchQueue.main.sync { g = self.gak }
            let l = GongganBogi.nanwoBogi(j)
            DispatchQueue.main.async { if self.dolgo { for (d, n) in l { self.sem.neoki(g + d, n) } } }
        }) { ok in if !ok { self.kkeugi(); SoriEngine.shared.kkokMal("카메라를 열지 못했습니다.") } }
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.boda() }
    }

    private func boda() {
        guard dolgo else { return }
        let g = gak, now = Date()
        if abs(g - majimakGak) > 5 { majimakGak = g; umjigimT = now }
        // 3시·6시·9시 쪽을 지날 때마다 한 마디
        let k = Int(abs(g) / 90)
        if k > malKan, k < 4 { malKan = k; SoriEngine.shared.kkokMal("\(g > 0 ? k * 3 : 12 - k * 3)시 쪽.") }
        let cho = now.timeIntervalSince(sijakT), swim = now.timeIntervalSince(umjigimT)
        if abs(g) >= 345 || cho > 90 || (abs(g) > 20 && swim > 8) || (abs(g) <= 20 && cho > 45) { kkeutnaegi(); return }
        if abs(g) <= 20, cho > 20, !dokchok { dokchok = true; SoriEngine.shared.kkokMal("몸을 3시 쪽으로 천천히 돌려 주십시오.") }
    }

    /// 다 돌았거나, 단추를 다시 누르시거나, 「다 돌았어」
    func kkeutnaegi() {
        guard dolgo else { return }
        #if META_ANGYEONG
        let an = MetaNun.meoriSem.dolGak.map { Int($0) } ?? -999
        #else
        let an = -999
        #endif
        let p = Int(MomSensor.shared.nujeokDol - ponGijun)
        kkeugi()
        let m = sem.mal(Hanmadi.neolbeunMalPpaegi)
        Girok.shared.namgi("gonggan", ["pon": p, "angyeong": an, "cho": Int(Date().timeIntervalSince(sijakT)), "mal": String(m.prefix(200))])
        let t = m.isEmpty ? "알아본 물건이 없습니다. 밝은 곳에서 더 천천히 돌아 주십시오." : m
        malT = Date()
        if !m.isEmpty { BogiNun.shared.bangeum(t) }
        SoriEngine.shared.kkokMal(t)
    }

    func kkeugi() {
        guard dolgo else { return }
        dolgo = false
        sigye?.invalidate(); sigye = nil
        Nun.shared.naga("gonggan")
        if momNaega && !JeomEngine.shared.georeoJung { MomSensor.shared.kkeugi() }
        momNaega = false
    }

    /// 장면을 9시 쪽·가운데·3시 쪽 셋으로 나누어 (가운데에서 벗어난 도, 이름들)
    static func nanwoBogi(_ j: NunJang) -> [(Double, [String])] {
        let pw = Double(CVPixelBufferGetWidth(j.px)), ph = Double(CVPixelBufferGetHeight(j.px))
        let nuum = [CGImagePropertyOrientation.left, .right, .leftMirrored, .rightMirrored].contains(j.bang)
        let gw = nuum ? ph : pw, gh = nuum ? pw : ph
        let t = tan(j.sijya * .pi / 360) * (gh >= gw ? gw / max(1, gh) : 1)   // 가로 반쪽 시야의 탄젠트
        let kan: [(Double, Double)] = [(0, 1.0 / 6), (0.25, 0.5), (0.5, 5.0 / 6)]   // 반씩 겹치게 — (시작, 가운데)
        var r: [(Double, VNClassifyImageRequest)] = []
        for (x, g) in kan {
            let q = VNClassifyImageRequest()
            q.regionOfInterest = CGRect(x: x, y: 0, width: 0.5, height: 1)
            r.append((atan((g * 2 - 1) * t) * 180 / .pi, q))
        }
        try? VNImageRequestHandler(cvPixelBuffer: j.px, orientation: j.bang, options: [:]).perform(r.map { $0.1 })
        return r.map { ($0.0, Hanmadi.ireumDeul($0.1.results ?? [])) }
    }

    /// 말 — z 는 띄어쓰기를 뺀 말
    static func mal(_ z: String) -> Bool {
        z.count <= 16 && (["공간보기", "공간설명", "공간을설명", "공간알려", "공간말해", "어떤공간", "여기어떤곳이", "이곳은어떤곳", "이방어떻", "방안에뭐", "방에뭐가있", "한바퀴볼", "한바퀴보"].contains { z.contains($0) })
    }
}
