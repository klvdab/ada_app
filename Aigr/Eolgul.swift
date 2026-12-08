// AI 안경 시험 아이폰 — 아는 얼굴 (0.2.0판, 빌드 261208-AG2, 대클, 이사장님 승인 2026-12-08 「1」)
// 이사장님 말씀: 사람이 있다 없다는 누구나 하지만, 그 사람이 누구인지는 아무나 알 수 없음 — 얼굴을 등록해 두고 알아봄.
// 원칙: 등록은 그분께 허락을 받은 뒤에만(얼굴로 사람을 알아보는 정보는 개인정보보호법의 민감정보).
//       얼굴 특징값(숫자 128개)만 이 폰 안에 둠 — 사진은 남기지 않고 서버에도 보내지 않음.
//       확실하면 「○○○ 님」, 애매하면 「○○○ 님일 수 있습니다」(원칙 마1). 모르는 분은 이름을 짐작하지 않음.
// 얼굴 특징 모델: SFace(MobileFaceNet) — OpenCV Zoo, Apache 2.0. ONNX를 코어ML(SFace.mlpackage)로 옮김(대클 261208).
// 얼굴 맞추기: 비전 얼굴 점(두 눈동자·코끝·입꼬리 둘)을 112점 틀에 맞춰 돌리고 키운 뒤 특징을 뽑음.
import Vision
import CoreML
import CoreImage
import CoreVideo
import Foundation

struct AneunEolgul: Codable, Identifiable {
var id = UUID().uuidString
var ireum: String
var teukjing: [[Float]]
var nal: Double
}

final class Eolgul {
static let shared = Eolgul()

private var _mokrok: [AneunEolgul] = []
private let jamulsoe = NSLock()
/// 카메라 줄과 화면 줄이 함께 만지므로 잠가서 꺼내고 넣음
var mokrok: [AneunEolgul] {
get { jamulsoe.lock(); defer { jamulsoe.unlock() }; return _mokrok }
set { jamulsoe.lock(); _mokrok = newValue; jamulsoe.unlock() }
}
private let pail: URL
private let ci = CIContext(options: [.useSoftwareRenderer: false])
private lazy var model: MLModel? = {
let c = MLModelConfiguration()
c.computeUnits = .all
guard let u = Bundle.main.url(forResource: "SFace", withExtension: "mlmodelc") else {
Girok.shared.namgi("eolgul_model_eopseum")
return nil
}
return try? MLModel(contentsOf: u, configuration: c)
}()

/// 확실(이 값 이상) · 애매(아래 값 이상) — SFace 코사인 기준(OpenCV 권장 0.363)
static let hwaksil: Float = 0.42
static let aemae: Float = 0.33

init() {
let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
.appendingPathComponent("aigr", isDirectory: true)
try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
pail = dir.appendingPathComponent("aneun_eolgul.json")
if let d = try? Data(contentsOf: pail), let a = try? JSONDecoder().decode([AneunEolgul].self, from: d) { _mokrok = a }
}

var isseum: Bool { !mokrok.isEmpty }

private func jeojang() {
if let d = try? JSONEncoder().encode(mokrok) {
try? d.write(to: pail, options: [.atomic, .completeFileProtection])
}
}

func deunggi(_ ireum: String, _ tj: [[Float]]) {
let i = ireum.trimmingCharacters(in: .whitespacesAndNewlines)
var m = mokrok
if let k = m.firstIndex(where: { $0.ireum == i }) {
m[k].teukjing = Array((m[k].teukjing + tj).suffix(10))
m[k].nal = Date().timeIntervalSince1970
} else {
m.append(AneunEolgul(ireum: i, teukjing: tj, nal: Date().timeIntervalSince1970))
}
mokrok = m
jeojang()
}

func jiugi(_ id: String) {
mokrok = mokrok.filter { $0.id != id }
jeojang()
}

// MARK: 얼굴 특징 뽑기

/// 장면에서 얼굴들을 찾아 (얼굴 자리, 특징) 묶음으로 — 얼굴 점이 없는 얼굴은 건너뜀
func eolgulDeul(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) -> [(CGRect, [Float])] {
let req = VNDetectFaceLandmarksRequest()
let h = VNImageRequestHandler(cvPixelBuffer: pb, orientation: bh, options: [:])
do { try h.perform([req]) } catch { return [] }
let img = CIImage(cvPixelBuffer: pb).oriented(bh)
let W = img.extent.width, H = img.extent.height
var out: [(CGRect, [Float])] = []
for f in (req.results ?? []).prefix(4) {
guard f.boundingBox.height * H >= 60, let tj = teukjing(f, img, CGSize(width: W, height: H)) else { continue }
out.append((f.boundingBox, tj))
}
return out
}

/// 112점 틀(아래 왼쪽이 원점)에 맞춘 다섯 점 — 사진 왼쪽 눈·오른쪽 눈·코끝·왼쪽 입꼬리·오른쪽 입꼬리
private static let teul: [CGPoint] = [(38.2946, 51.6963), (73.5318, 51.5014), (56.0252, 71.7366), (41.5493, 92.3655), (70.7299, 92.2041)]
.map { CGPoint(x: $0.0, y: 112 - $0.1) }

private func teukjing(_ f: VNFaceObservation, _ img: CIImage, _ sz: CGSize) -> [Float]? {
guard let lm = f.landmarks, let model = model,
let lp = lm.leftPupil?.pointsInImage(imageSize: sz).first,
let rp = lm.rightPupil?.pointsInImage(imageSize: sz).first,
let ko = lm.noseCrest?.pointsInImage(imageSize: sz) ?? lm.nose?.pointsInImage(imageSize: sz),
let ip = lm.outerLips?.pointsInImage(imageSize: sz), !ko.isEmpty, ip.count >= 2 else { return nil }
let nun = [lp, rp].sorted { $0.x < $1.x }
let koKkeut = ko.min { $0.y < $1.y }! // 아래 왼쪽 원점이라 가장 낮은 점이 코끝
let ipL = ip.min { $0.x < $1.x }!, ipR = ip.max { $0.x < $1.x }!
let src = [nun[0], nun[1], koKkeut, ipL, ipR]
let t = Eolgul.dameum(src, Eolgul.teul)
let kkakgi = img.transformed(by: t).cropped(to: CGRect(x: 0, y: 0, width: 112, height: 112))
var pbo: CVPixelBuffer?
CVPixelBufferCreate(nil, 112, 112, kCVPixelFormatType_32BGRA,
[kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &pbo)
guard let p = pbo else { return nil }
ci.render(kkakgi, to: p)
guard let inp = try? MLDictionaryFeatureProvider(dictionary: ["data": MLFeatureValue(pixelBuffer: p)]),
let res = try? model.prediction(from: inp),
let arr = res.featureValue(for: "teukjing")?.multiArrayValue else { return nil }
var v = [Float](repeating: 0, count: arr.count)
for i in 0..<arr.count { v[i] = arr[i].floatValue }
let n = sqrt(v.reduce(0) { $0 + $1 * $1 })
guard n > 0 else { return nil }
return v.map { $0 / n }
}

/// 다섯 점을 틀에 가장 잘 맞추는 닮음 변환(돌림·키움·옮김)
private static func dameum(_ s: [CGPoint], _ d: [CGPoint]) -> CGAffineTransform {
let n = CGFloat(s.count)
let msx = s.map(\.x).reduce(0, +) / n, msy = s.map(\.y).reduce(0, +) / n
let mdx = d.map(\.x).reduce(0, +) / n, mdy = d.map(\.y).reduce(0, +) / n
var a: CGFloat = 0, b: CGFloat = 0, nm: CGFloat = 0
for i in 0..<s.count {
let xs = s[i].x - msx, ys = s[i].y - msy, xd = d[i].x - mdx, yd = d[i].y - mdy
a += xs * xd + ys * yd
b += xs * yd - ys * xd
nm += xs * xs + ys * ys
}
guard nm > 0 else { return .identity }
let c = a / nm, sn = b / nm
return CGAffineTransform(a: c, b: sn, c: -sn, d: c, tx: mdx - (c * msx - sn * msy), ty: mdy - (sn * msx + c * msy))
}

// MARK: 알아보기

/// 가장 닮은 등록 얼굴 — (이름, 확실한가). 닮은 분이 없으면 nil
func arabogi(_ tj: [Float]) -> (String, Bool)? {
var choego: Float = -1, nugu = ""
for p in mokrok {
for t in p.teukjing where t.count == tj.count {
var s: Float = 0
for i in 0..<t.count { s += t[i] * tj[i] }
if s > choego { choego = s; nugu = p.ireum }
}
}
if choego >= Eolgul.hwaksil { return (nugu, true) }
if choego >= Eolgul.aemae { return (nugu, false) }
return nil
}
}
