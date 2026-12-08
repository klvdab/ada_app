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

/// 장면이 올 때마다 즉시 겹에 넘김(vq 위에서 부름)
var jangmyeonBatgi: ((CVPixelBuffer, CGImagePropertyOrientation) -> Void)?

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
heorak { ok in
guard ok else { f(false); return }
self.q.async {
if !self.junbi {
self.session.beginConfiguration()
if self.session.canSetSessionPreset(.hd1920x1080) { self.session.sessionPreset = .hd1920x1080 }
guard let dev = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
let inp = try? AVCaptureDeviceInput(device: dev), self.session.canAddInput(inp) else {
self.session.commitConfiguration()
DispatchQueue.main.async { f(false) }
return
}
self.session.addInput(inp)
self.videoOut.alwaysDiscardsLateVideoFrames = true
self.videoOut.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
self.videoOut.setSampleBufferDelegate(self, queue: self.vq)
if self.session.canAddOutput(self.videoOut) { self.session.addOutput(self.videoOut) }
self.session.commitConfiguration()
self.junbi = true
}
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
let bh = Kamera.banghyang() // 늘 화면 쪽(main)에서 부름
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

func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
majimakPB = pb
majimakT = Date()
if let f = jangmyeonBatgi {
let bh: CGImagePropertyOrientation = Jeukssi.shared.banghyang
f(pb, bh)
}
}
}
