// 우리 낱말 폰 눈 — 길눈 2.516.4 과제 8 (대클, 이사장님 12-25 「지난번 챙겨 줬던 그 많은 단어들은 다 어디에…」)
//   협회가 모은 물건 이름 654개(점자블록·볼라드·라바콘·소화전 같은 길 위의 것 포함)를 폰 안에서 알아봄 — 인터넷과 요금이 들지 않음.
//   애플이 공개한 MobileCLIP-S1(열린 무게)의 그림 부분을 폰 모델(MulgeonNun.mlmodelc)로 바꾸고, 654개 이름의 글 지문(mulgeon_geul.f16)은 미리 셈해 넣음.
//   사진 한 장의 지문과 654개 이름 지문을 견주어, 뚜렷이 맞는 이름만 돌려줌. 사진은 담지도 보내지도 않음.
import CoreML
import CoreVideo
import CoreImage
import Foundation
import ImageIO

final class MulgeonNun {
    static let shared = MulgeonNun()

    private var model: MLModel?
    private var geul: [Float] = []      // 654 × 512, 길이 1로 맞춤
    private(set) var ireum: [String] = []
    private var scale: Float = 100
    private var junbi = false
    private var motham = false
    private let ci = CIContext(options: [.useSoftwareRenderer: false])
    private let jamgeum = NSLock()

    var sseulSuItda: Bool { junbiHagi(); return junbi }

    @discardableResult
    private func junbiHagi() -> Bool {
        jamgeum.lock(); defer { jamgeum.unlock() }
        if junbi || motham { return junbi }
        guard let mu = Bundle.main.url(forResource: "MulgeonNun", withExtension: "mlmodelc"),
              let gu = Bundle.main.url(forResource: "mulgeon_geul", withExtension: "f16"),
              let iu = Bundle.main.url(forResource: "mulgeon_ireum", withExtension: "json"),
              let gd = try? Data(contentsOf: gu), let id = try? Data(contentsOf: iu),
              let o = try? JSONSerialization.jsonObject(with: id) as? [String: Any], let ir = o["ireum"] as? [String] else {
            motham = true; Girok.shared.namgi("mulgeon_nun", ["junbi": false]); return false
        }
        let cfg = MLModelConfiguration(); cfg.computeUnits = .all
        guard let m = try? MLModel(contentsOf: mu, configuration: cfg) else { motham = true; Girok.shared.namgi("mulgeon_nun", ["junbi": false, "model": false]); return false }
        // 반정밀(16비트) 수를 보통 수로
        var f = [Float](repeating: 0, count: gd.count / 2)
        gd.withUnsafeBytes { (p: UnsafeRawBufferPointer) in
            let h = p.bindMemory(to: UInt16.self)
            for i in 0..<f.count { f[i] = Float(Float16(bitPattern: h[i])) }
        }
        guard f.count == ir.count * 512 else { motham = true; return false }
        model = m; geul = f; ireum = ir
        if let s = o["scale"] as? Double { scale = Float(s) }
        junbi = true
        Girok.shared.namgi("mulgeon_nun", ["junbi": true, "su": ir.count])
        return true
    }

    /// 지금 장면에서 뚜렷한 이름(가장 그럴듯한 것부터 셋까지). 확률은 654개 가운데 몫(0~1)
    func bogi(_ px: CVPixelBuffer, _ bang: CGImagePropertyOrientation, kijun: Float = 0.30) -> [(String, Float)] {
        guard junbiHagi(), let m = model else { return [] }
        // 가운데를 정사각형으로 잘라 256점으로
        var im = CIImage(cvPixelBuffer: px).oriented(bang)
        let e = im.extent
        let s = min(e.width, e.height)
        im = im.cropped(to: CGRect(x: e.midX - s / 2, y: e.midY - s / 2, width: s, height: s))
            .transformed(by: CGAffineTransform(translationX: -(e.midX - s / 2), y: -(e.midY - s / 2)))
            .transformed(by: CGAffineTransform(scaleX: 256 / s, y: 256 / s))
        var out: CVPixelBuffer?
        CVPixelBufferCreate(nil, 256, 256, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &out)
        guard let ob = out else { return [] }
        ci.render(im, to: ob)
        guard let r = try? m.prediction(from: MLDictionaryFeatureProvider(dictionary: ["geurim": MLFeatureValue(pixelBuffer: ob)])),
              let k = r.featureValue(for: "kkol")?.multiArrayValue else { return [] }
        let n = 512
        var v = [Float](repeating: 0, count: n)
        for i in 0..<n { v[i] = k[i].floatValue }
        let su = ireum.count
        var lg = [Float](repeating: 0, count: su)
        var mx: Float = -1e9
        for c in 0..<su {
            var t: Float = 0
            let b = c * n
            for i in 0..<n { t += v[i] * geul[b + i] }
            lg[c] = t * scale
            mx = max(mx, lg[c])
        }
        var hap: Float = 0
        for c in 0..<su { lg[c] = exp(lg[c] - mx); hap += lg[c] }
        let p = lg.map { $0 / hap }
        let cha = p.indices.sorted { p[$0] > p[$1] }.prefix(3)
        return cha.filter { p[$0] >= kijun }.map { (ireum[$0], p[$0]) }
    }
}
