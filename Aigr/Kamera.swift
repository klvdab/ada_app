// AI 안경 시험 아이폰 — 카메라 (0.1.0판, 빌드 261208-AG1, 새방클)
// 뒤 카메라 화면을 계속 받아 두었다가, 찍을 때는 그 마지막 장면을 사진으로 씀.
// 셔터 소리가 나지 않음(이사장님 말씀 2026-12-08 「일반 셔터 소리 말고」 — 찍힐 때는 앱의 작은 「땡」만).
// 같은 장면을 즉시 겹(글자 바로 읽기·사람 알림)에 넘김 — 서버에 가지 않고 폰 안에서.
// 사진은 긴 쪽 1600점, JPEG 0.85(웹 시험 화면과 같음).
import AVFoundation
import CoreImage
import UIKit
import ImageIO

final class Kamera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
static let shared = Kamera()

let session = AVCaptureSession()
private let videoOut = AVCaptureVideoDataOutput()
private let q = DispatchQueue(label: "aigr.kamera")
private let vq = DispatchQueue(label: "aigr.kamera.jangmyeon")
private var junbi = false
private var majimakPB: CVPixelBuffer?
private var majimakT = Date.distantPast
private let ciCtx = CIContext()
private var dev: AVCaptureDevice?
private var miriT = Date.distantPast

// MARK: 0.4.2 보는 넓이(0.5배·1배·2배)
enum Neolbi: Int, CaseIterable { case neolge = 0, botong = 1, gakkapge = 2
var ireum: String { ["넓게 (0.5배)", "보통 (1배)", "가깝게 (2배)"][rawValue] }
var bae: CGFloat { [0.5, 1, 2][rawValue] } }
/// 고른 넓이 — 폰에 남김. 처음은 보통
var neolbi: Neolbi = Neolbi(rawValue: UserDefaults.standard.object(forKey: "kamera_neolbi") as? Int ?? 1) ?? .botong {
didSet { UserDefaults.standard.set(neolbi.rawValue, forKey: "kamera_neolbi"); q.async { self.baesuMatchugi() } }
}
/// 이 폰에 초광각 카메라가 있어 넓게(0.5배) 볼 수 있는지
private(set) var chogwanggak = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) != nil
/// 지금 화면의 긴 쪽 시야(도) — 사람 알림 거리 어림에 씀
private(set) var sijyaDo: Double = 64

/// 고른 넓이를 카메라 확대 배수로(q 위에서). 가상 카메라는 배수 1이 초광각, 첫 바꿈 배수가 광각(1배)
private func baesuMatchugi() {
guard let d = dev else { return }
let ilbae: CGFloat = d.virtualDeviceSwitchOverVideoZoomFactors.first.map { CGFloat(truncating: $0) } ?? 1
var z = ilbae * neolbi.bae
z = max(d.minAvailableVideoZoomFactor, min(z, min(d.maxAvailableVideoZoomFactor, 8)))
do { try d.lockForConfiguration(); d.videoZoomFactor = z; d.unlockForConfiguration() } catch { return }
let f = Double(d.activeFormat.videoFieldOfView)   // 배수 1일 때 긴 쪽 시야
sijyaDo = f > 10 ? 2 * atan(tan(f / 2 * .pi / 180) / Double(z)) * 180 / .pi : 64
Girok.shared.namgi("kamera_neolbi", ["bae": Double(neolbi.bae), "zoom": Double(z), "sijya": Int(sijyaDo)])
}

/// 0.4.2 안경 장면 작은 화면 — 안경으로 볼 때도 함께 보는 분이 화면을 보시게(0.3초에 한 장, 메인에서 부름)
var angyeongMiriBatgi: ((UIImage) -> Void)?

/// 장면이 올 때마다 즉시 겹에 넘김(vq 위에서 부름)
var jangmyeonBatgi: ((CVPixelBuffer, CGImagePropertyOrientation) -> Void)?
/// 0.4.0 메타 안경 카메라로 보는 중 — 참이면 폰 카메라를 켜지 않고 안경 장면을 받음
var angyeongJung = false
/// 안경 장면 방향 — 261213: 장면마다 가로세로로 정함(가로로 누운 장면이면 폰 카메라처럼 세움)
var angyeongBh: CGImagePropertyOrientation = .up
/// 261213 모의 안경 중(폰 뒤 카메라를 안경처럼) — 소리 경로를 블루투스 전화 방식으로 바꾸지 않음
var angyeongMoui = false
/// 진짜 안경으로 보는 중이라 소리를 안경 마이크·스피커로 보낼 때
var angyeongSori: Bool { angyeongJung && !angyeongMoui }
/// 0.4.0 안경이 찍는 선명한 사진 한 장(메인에서 부름, 못 찍으면 nil) — MetaAngyeong 이 붙임
var angyeongSajin: ((@escaping (Data?) -> Void) -> Void)?

static var heorakSangtae: AVAuthorizationStatus { AVCaptureDevice.authorizationStatus(for: .video) }

func heorak(_ f: @escaping (Bool) -> Void) {
switch AVCaptureDevice.authorizationStatus(for: .video) {
case .authorized: f(true)
case .notDetermined: AVCaptureDevice.requestAccess(for: .video) { ok in DispatchQueue.main.async { f(ok) } }
default: f(false)
}
}

/// 카메라를 켬 — 켜졌으면 참
func kyeogi(_ f: @escaping (Bool) -> Void) {
if angyeongJung { f(true); return }   // 0.4.0 안경 카메라가 장면을 대 줌
heorak { ok in
guard ok else { f(false); return }
self.q.async {
if !self.junbi {
self.session.beginConfiguration()
if self.session.canSetSessionPreset(.hd1920x1080) { self.session.sessionPreset = .hd1920x1080 }
// 0.4.2 넓게 보기 — 초광각이 있는 폰은 가상 카메라(초광각+광각)를 써서 확대 배수로 0.5배·1배·2배를 고름(이사장님 261214 「카메라 각도를 넓히거나 조절」)
guard let dev = AVCaptureDevice.default(.builtInTripleCamera, for: .video, position: .back)
?? AVCaptureDevice.default(.builtInDualWideCamera, for: .video, position: .back)
?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
let inp = try? AVCaptureDeviceInput(device: dev), self.session.canAddInput(inp) else {
self.session.commitConfiguration()
DispatchQueue.main.async { f(false) }
return
}
self.session.addInput(inp)
self.dev = dev
self.videoOut.alwaysDiscardsLateVideoFrames = true
self.videoOut.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
self.videoOut.setSampleBufferDelegate(self, queue: self.vq)
if self.session.canAddOutput(self.videoOut) { self.session.addOutput(self.videoOut) }
self.session.commitConfiguration()
self.junbi = true
}
self.baesuMatchugi()
if !self.session.isRunning { self.session.startRunning() }
let ok2 = self.session.isRunning
DispatchQueue.main.async { f(ok2) }
}
}
}

func kkeugi() {
q.async { if self.session.isRunning { self.session.stopRunning() } }
vq.async { self.majimakPB = nil }
}

/// 첫 장면이 올 때까지 기다림(최대 4초) — 웹의 junbiGidarim 과 같음
func junbiGidarim(_ f: @escaping (Bool) -> Void) {
let sijak = Date()
func bogi() {
vq.async {
let ok = self.majimakPB != nil && Date().timeIntervalSince(self.majimakT) < 2
DispatchQueue.main.async {
if ok { f(true) } else if Date().timeIntervalSince(sijak) > 4 { f(false) } else {
DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { bogi() }
}
}
}
}
bogi()
}

/// 폰을 든 방향에 맞춘 사진 방향 — 세로로 들면 오른쪽으로 돌림
static func banghyang() -> CGImagePropertyOrientation {
switch UIDevice.current.orientation {
case .landscapeLeft: return .up
case .landscapeRight: return .down
case .portraitUpsideDown: return .left
default: return .right
}
}

/// 마지막 장면을 사진(JPEG)으로 — 셔터 소리 없음
func jjikgi(_ f: @escaping (Data?) -> Void) {
// 0.4.0 안경이면 영상 한 장면보다 선명한 안경 사진을 먼저 청하고, 못 받으면 마지막 장면으로
if angyeongJung, let g = angyeongSajin {
g { d in
if let d = d, let im = UIImage(data: d), let j = Kamera.julida(im) { f(j) } else { self.jangmyeonJjikgi(f) }
}
return
}
jangmyeonJjikgi(f)
}

private func jangmyeonJjikgi(_ f: @escaping (Data?) -> Void) {
let bh = angyeongJung ? angyeongBh : Kamera.banghyang() // 늘 화면 쪽(main)에서 부름
vq.async {
guard let pb = self.majimakPB else { DispatchQueue.main.async { f(nil) }; return }
let ci = CIImage(cvPixelBuffer: pb).oriented(bh)
guard let cg = self.ciCtx.createCGImage(ci, from: ci.extent) else { DispatchQueue.main.async { f(nil) }; return }
let d = Kamera.julida(UIImage(cgImage: cg))
DispatchQueue.main.async { f(d) }
}
}

static func julida(_ img: UIImage) -> Data? {
let w = img.size.width, h = img.size.height
guard w > 0, h > 0 else { return nil }
let r = min(1, 1600 / max(w, h))
let sz = CGSize(width: (w * r).rounded(), height: (h * r).rounded())
let fmt = UIGraphicsImageRendererFormat()
fmt.scale = 1
let im2 = UIGraphicsImageRenderer(size: sz, format: fmt).image { _ in img.draw(in: CGRect(origin: .zero, size: sz)) }
return im2.jpegData(compressionQuality: 0.85)
}

/// 0.4.0 메타 안경 장면 받기 — 폰 카메라 장면과 똑같이 보는 대로 읽기·바로 알림·카메라 눈으로 보냄
func angyeongJangmyeon(_ pb: CVPixelBuffer) {
// 261213: 모의 안경(폰 뒤 카메라)은 장면이 가로로 누워 올 수 있으므로 가로가 더 길면 폰 카메라처럼 세움
let bh: CGImagePropertyOrientation = CVPixelBufferGetWidth(pb) > CVPixelBufferGetHeight(pb) ? .right : .up
vq.async {
self.angyeongBh = bh
self.badeum(pb, bh, nil)
// 0.4.2 작은 화면에 안경 장면(긴 쪽 480점으로 줄여 0.3초에 한 장)
if let f = self.angyeongMiriBatgi, Date().timeIntervalSince(self.miriT) > 0.3 {
self.miriT = Date()
let ci = CIImage(cvPixelBuffer: pb).oriented(bh)
let r = 480 / max(ci.extent.width, ci.extent.height)
let ci2 = r < 1 ? ci.transformed(by: CGAffineTransform(scaleX: r, y: r)) : ci
if let cg = self.ciCtx.createCGImage(ci2, from: ci2.extent) { let im = UIImage(cgImage: cg); DispatchQueue.main.async { f(im) } }
}
}
}

func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
if angyeongJung { return }
guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
// 0.3.0 카메라 눈 — 빛 알아보기는 카메라가 붙인 장면 밝기를 씀(길눈과 같음)
var bv: Double? = nil
if KameraNun.shared.bitJung, let att = CMCopyDictionaryOfAttachments(allocator: nil, target: sampleBuffer, attachmentMode: kCMAttachmentMode_ShouldPropagate) as? [String: Any],
let exif = att[kCGImagePropertyExifDictionary as String] as? [String: Any] {
bv = (exif[kCGImagePropertyExifBrightnessValue as String] as? NSNumber)?.doubleValue
}
badeum(pb, Jeukssi.shared.banghyang, bv)
}

/// 장면 하나 받기(카메라 줄 vq 에서)
private func badeum(_ pb: CVPixelBuffer, _ bh0: CGImagePropertyOrientation, _ bv: Double?) {
majimakPB = pb
majimakT = Date()
if let f = jangmyeonBatgi {
f(pb, bh0)
}
KameraNun.shared.jangmyeon(pb, bh0, bv)
}
}
