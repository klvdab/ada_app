// AI 안경 시험 아이폰 — 장면 품질 재기 (0.3.1판, 빌드 261212-AG6, 새방클, 이사장님 승인 2026-12-12 17:26 「그래. 잘해보자」)
// 까닭(2026-12-12 실물): 오전 시험에서 AI 답 59번 가운데 51번이 「화면이 가려졌습니다」, 「흐려서 알 수 없음」, 「너무 어두움」이었고
//   같은 말이 6초마다 되풀이됐으며, 쓸모없는 물음이 구글 한도를 다 써 버렸다.
// 하는 일 — 장면을 서버로 보내기 전에 폰 안에서 먼저 잰다(인터넷·돈 들지 않음, 사진은 폰 안에서만 쓰고 버림)
//   1. 밝기: 16×16 회색의 평균
//   2. 고르기: 16×16 회색의 표준편차 — 너무 고르면 가려졌거나 벽·바닥에 너무 가까움
//   3. 선명함: 64×64 회색의 라플라시안 분산 — 낮으면 흔들려 번졌거나 초점이 맞지 않음
//   나쁘면 보내지 않고, 상태가 바뀔 때 한 번만 말한다(같은 말 되풀이 금지). 좋아지면 「다시 봅니다」 한 번.
// 기준값 맞춤(2026-12-12): VizWiz 사진 품질 자료 검증용 7,750장(시각장애인이 직접 찍은 사진, 다섯 사람이 판정)을 같은 방식으로 잼.
//   지금 기준(밝기<28, 고르기<7, 선명함<120)으로 — 사람이 「알아볼 수 없다」고 한 사진 751장의 65.4%를 거르고,
//   「문제없음」 사진 2,003장 가운데 1.0%만 막음(알아볼 수 있는 사진 5,222장 전체로는 1.9%). 이사장님 장면 261장은 모두 통과.
//   손가락이 렌즈 일부만 가린 사진(OBS)은 이 셈으로 거의 못 거름 — 다음 단계(학습 모델) 과제.
//   기준을 바꿀 때는 아래 Gijun 한곳만 고치면 됨.
import CoreImage
import Foundation
import AVFoundation
import UIKit

enum JangmyeonSangtae: String {
    case joeum = "좋음"
    case eodum = "어두움"
    case garyeojim = "가려짐"
    case neomuGakkaum = "너무 가까움"
    case beonjim = "번짐"

    /// 이용자에게 할 말(한 번만) — 고칠 방법까지
    var mal: String {
        switch self {
        case .joeum: return "다시 봅니다"
        case .eodum: return "너무 어둡습니다. 불이 켜진 쪽으로 돌려 주세요"
        case .garyeojim: return "카메라가 가려졌습니다. 손이나 옷이 렌즈를 덮지 않았는지 봐 주세요"
        case .neomuGakkaum: return "벽이나 바닥에 너무 가깝습니다. 폰을 조금 들어 앞쪽으로 향해 주세요"
        case .beonjim: return "장면이 번졌습니다. 잠깐 멈춰 폰을 가만히 들어 주세요"
        }
    }
}

final class JangmyeonPumjil {
    /// 기준값 — 고칠 때 여기만
    struct Gijun {
        static var eodumBalgi = 28.0        // 밝기 평균이 이보다 낮으면 어두움(0~255)
        static var goreumPyeonca = 7.0      // 표준편차가 이보다 낮으면 너무 고름(가려짐·너무 가까움)
        static var geomeunBiyul = 0.55      // 0.3.2 16×16에서 이 비율 넘게 검고(45 아래) 밝기 평균이 80 아래면 가려짐 — 12·13일 장면 306장으로 잼: 덮인 세 장 61~65%, 나머지는 모두 23% 이하
        static var garyeojimBalgi = 70.0    // 너무 고르면서 이보다 어두우면 가려짐, 밝으면 너무 가까움
        static var beonjimSeonmyeong = 120.0 // 라플라시안 분산이 이보다 낮으면 번짐 — VizWiz 「문제없음」 사진의 95%가 268 넘음, 「알아볼 수 없음」 사진의 절반이 49 아래
        /// 나쁜 상태가 이만큼 이어질 때만 말함(한 장 흔들림으로 떠들지 않게)
        static var malGidaryeo = 1.5
    }

    static let shared = JangmyeonPumjil()

    private var jigeum: JangmyeonSangtae = .joeum
    private var malhan: JangmyeonSangtae = .joeum
    private var nappeunSijak: Date?
    private var malhanTtae = Date.distantPast   // 0.4.4 어두움을 다시 알린 때(30초마다)

    // 잰 것(기록용)
    private(set) var georeunSu = 0
    /// 마지막으로 잰 값 — 서버에 장면과 함께 보내 기준값을 맞추는 데 씀(예: b99 s51 l5437)
    private(set) var majimakGap = ""

    func cheoeumuro() {
        jigeum = .joeum; malhan = .joeum; nappeunSijak = nil; georeunSu = 0
    }

    /// 장면을 잰다. 돌려주는 것: (보내도 되는가, 지금 말할 것 — 없으면 nil)
    func jaegi(_ ci: CIImage, _ hoesaek16: [UInt8], _ ctx: CIContext) -> (Bool, String?) {
        let (s, gap) = JangmyeonPumjil.sangtae(ci, hoesaek16, ctx)
        majimakGap = gap
        let ji = Date()
        // 0.4.4 (261217 새방클, 이사장님 승인 「고치는거 승인이야. 손전등을 켜기만하면 않돼고 끄는것까지」) 어두우면 폰 손전등을 켜고, 밝아지면 끔
        switch Sonjeondeung.shared.jaegi(s, nappeunSijak.map { ji.timeIntervalSince($0) } ?? 0) {
        case .salpim: return (false, nil)                       // 손전등을 잠깐 끄고 둘레 밝기를 보는 중 — 이 장면은 보내지 않음
        case .kyeom:                                             // 방금 켬 — 어둡다는 말 대신 켰다고 알림
            malhan = .eodum; jigeum = .eodum; malhanTtae = ji
            Girok.shared.namgi("bogi_pumjil", ["sangtae": "어두움", "gap": gap, "sonjeondeung": true])
            return (false, "어두워서 폰 손전등을 켰습니다. 밝아지면 저절로 끕니다")
        case .kkeum(let m): if let m = m { return (s == .joeum, m) }
        case .geudaero: break
        }
        if s == .joeum {
            nappeunSijak = nil
            jigeum = .joeum
            if malhan != .joeum {
                malhan = .joeum
                Girok.shared.namgi("bogi_pumjil_joeum")
                return (true, JangmyeonSangtae.joeum.mal)
            }
            return (true, nil)
        }
        georeunSu += 1
        if s != jigeum { jigeum = s; nappeunSijak = ji }
        if nappeunSijak == nil { nappeunSijak = ji }
        if malhan != s, ji.timeIntervalSince(nappeunSijak!) >= Gijun.malGidaryeo {
            malhan = s
            malhanTtae = ji
            Girok.shared.namgi("bogi_pumjil", ["sangtae": s.rawValue, "gap": gap])
            return (false, s.mal)
        }
        // 0.4.4 (261217 이사장님 시험: 새벽 모의 안경이 「아무 반응이 없다」 — 어둡다는 말을 한 번만 해서 놓치심) 어두운 동안은 30초마다 다시 알림
        if s == .eodum, malhan == .eodum, ji.timeIntervalSince(malhanTtae) >= 30 {
            malhanTtae = ji
            return (false, Sonjeondeung.shared.kyeojim ? "손전등을 켰는데도 너무 어둡습니다. 불을 켜거나 밝은 곳으로 가 주십시오" : "아직 너무 어두워 볼 수 없습니다. 불을 켜거나 밝은 곳으로 가 주십시오")
        }
        return (false, nil)
    }

    static func sangtae(_ ci: CIImage, _ g16: [UInt8], _ ctx: CIContext) -> (JangmyeonSangtae, String) {
        guard g16.count == 256 else { return (.joeum, "") }
        var hap = 0.0
        for v in g16 { hap += Double(v) }
        let pyeong = hap / 256
        var bun = 0.0
        for v in g16 { let d = Double(v) - pyeong; bun += d * d }
        let pyeonca = (bun / 256).squareRoot()
        if pyeong < Gijun.eodumBalgi { return (.eodum, String(format: "b%.0f s%.1f", pyeong, pyeonca)) }
        // 0.3.2 화면 대부분이 검으면(검은 옷·손이 렌즈 가까이 덮음) 가려짐 — 261213 시험 끝 세 장(밝기 59~64)
        let geomeun = g16.filter { $0 < 45 }.count
        if Double(geomeun) >= 256 * Gijun.geomeunBiyul && pyeong < 80 { return (.garyeojim, String(format: "b%.0f s%.1f d%d", pyeong, pyeonca, geomeun * 100 / 256)) }
        if pyeonca < Gijun.goreumPyeonca {
            return (pyeong < Gijun.garyeojimBalgi ? .garyeojim : .neomuGakkaum, String(format: "b%.0f s%.1f", pyeong, pyeonca))
        }
        let l = seonmyeong(ci, ctx)
        let gap = String(format: "b%.0f s%.1f l%.0f", pyeong, pyeonca, l)
        if l < Gijun.beonjimSeonmyeong { return (.beonjim, gap) }
        return (.joeum, gap)
    }

    /// 64×64 회색의 라플라시안 분산 — 클수록 선명
    static func seonmyeong(_ ci: CIImage, _ ctx: CIContext) -> Double {
        let n = 64
        let e = ci.extent
        guard e.width > 0, e.height > 0 else { return 999 }
        // 란초스로 줄여 계단 무늬 없이 고르게 — 기준값을 맞춘 계산(VizWiz·이사장님 장면, PIL LANCZOS)과 같게
        let f = CIFilter(name: "CILanczosScaleTransform")
        f?.setValue(ci, forKey: kCIInputImageKey)
        f?.setValue(CGFloat(n) / e.height, forKey: kCIInputScaleKey)
        f?.setValue((CGFloat(n) / e.width) / (CGFloat(n) / e.height), forKey: kCIInputAspectRatioKey)
        let jak = f?.outputImage ?? ci.transformed(by: CGAffineTransform(scaleX: CGFloat(n) / e.width, y: CGFloat(n) / e.height))
        var buf = [UInt8](repeating: 0, count: n * n * 4)
        ctx.render(jak, toBitmap: &buf, rowBytes: n * 4,
                   bounds: CGRect(x: jak.extent.origin.x, y: jak.extent.origin.y, width: CGFloat(n), height: CGFloat(n)),
                   format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        var g = [Double](repeating: 0, count: n * n)
        for i in 0..<(n * n) {
            g[i] = (Double(buf[i * 4]) * 30 + Double(buf[i * 4 + 1]) * 59 + Double(buf[i * 4 + 2]) * 11) / 100
        }
        var hap = 0.0, jegop = 0.0, su = 0.0
        for y in 1..<(n - 1) {
            for x in 1..<(n - 1) {
                let i = y * n + x
                let l = 4 * g[i] - g[i - 1] - g[i + 1] - g[i - n] - g[i + n]
                hap += l; jegop += l * l; su += 1
            }
        }
        let p = hap / su
        return jegop / su - p * p
    }
}

/// 0.4.4 폰 손전등 (261217 새방클, 이사장님 승인 「손전등을 켜기만하면 않돼고 끄는것까지 해 줘」)
///   폰 카메라나 모의 안경(폰 뒤 카메라)으로 「보는 대로 읽기」 중 어두우면 켬. 진짜 메타 안경일 때는 폰 손전등이 쓸모없어 켜지 않고 말로만 알림.
///   끄는 때: ①켠 지 1분마다 1.2초 끄고 둘레 밝기를 봐서 밝으면 끈 채로 두고 「밝아져 손전등을 껐습니다」 ②장면이 4초 넘게 안 들어오면(보는 대로 읽기·카메라·모의 안경을 끔) 저절로 끔 ③앱이 뒤로 가면 끔
final class Sonjeondeung {
    static let shared = Sonjeondeung()
    enum Gyeol { case geudaero, kyeom, salpim, kkeum(String?) }

    private(set) var kyeojim = false
    private var kyeonTtae = Date.distantPast
    private var salpimSijak: Date?
    private var majimakJangmyeon = Date.distantPast
    private var sigye: Timer?

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in self?.kkeugi("dwiro") }
    }

    /// 폰 손전등이 장면을 밝힐 수 있는가 — 진짜 안경으로 볼 때는 아님
    private var sseulSuInna: Bool { !(Kamera.shared.angyeongJung && !Kamera.shared.angyeongMoui) }

    /// 장면 하나마다(장면 재는 줄에서) — 어두움이 이어진 초를 함께 받음
    func jaegi(_ s: JangmyeonSangtae, _ nappeunCho: Double) -> Gyeol {
        majimakJangmyeon = Date()
        jikimi()
        let ji = Date()
        if let p = salpimSijak {
            if ji.timeIntervalSince(p) < 1.2 { return .salpim }   // 끈 뒤 카메라 밝기가 자리 잡기를 기다림
            salpimSijak = nil
            if s == .eodum { deung(true); kyeonTtae = ji; return .salpim }   // 아직 어두움 — 조용히 다시 켬
            kyeojim = false
            Girok.shared.namgi("sonjeondeung", ["on": false, "kkadak": "balgajim"])
            return .kkeum("둘레가 밝아져 손전등을 껐습니다")
        }
        guard sseulSuInna else { if kyeojim { kkeugi("angyeong") }; return .geudaero }
        if kyeojim {
            if ji.timeIntervalSince(kyeonTtae) >= 60 { deung(false); salpimSijak = ji; return .salpim }
            return .geudaero
        }
        if s == .eodum && nappeunCho >= JangmyeonPumjil.Gijun.malGidaryeo {
            if deung(true) {
                kyeojim = true; kyeonTtae = ji
                Girok.shared.namgi("sonjeondeung", ["on": true])
                return .kyeom
            }
        }
        return .geudaero
    }

    /// 끄기(장면이 끊김·앱이 뒤로 감·진짜 안경)
    func kkeugi(_ kkadak: String) {
        salpimSijak = nil
        guard kyeojim else { return }
        kyeojim = false
        deung(false)
        Girok.shared.namgi("sonjeondeung", ["on": false, "kkadak": kkadak])
    }

    private func jikimi() {
        guard kyeojim, sigye == nil else { return }
        DispatchQueue.main.async {
            guard self.sigye == nil else { return }
            self.sigye = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] t in
                guard let s = self else { t.invalidate(); return }
                if !s.kyeojim && s.salpimSijak == nil { t.invalidate(); s.sigye = nil; return }
                if Date().timeIntervalSince(s.majimakJangmyeon) > 4 { s.kkeugi("jangmyeon_eopseum"); t.invalidate(); s.sigye = nil }
            }
        }
    }

    @discardableResult
    private func deung(_ on: Bool) -> Bool {
        guard let d = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back), d.hasTorch else { return false }
        do {
            try d.lockForConfiguration()
            if on { if d.isTorchAvailable { try d.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel) } else { d.unlockForConfiguration(); return false } }
            else { d.torchMode = .off }
            d.unlockForConfiguration()
            return true
        } catch { return false }
    }
}
