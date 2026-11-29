// 아이폰 자봉 2.42.0 (261129-I41, 이사장님 승인 2026-11-29 자봉 3단계) — 카메라로 걸은 거리 재기(ARKit), 폰 기능 조용히 살피기
// 안드로이드 JbKameraGeori.kt·JbNeungryeok.kt 와 같음.
//   · ARKit 의 자리 따라가기만 씀 — 화면에 카메라를 띄우지 않고, 사진·영상을 담거나 보내지 않음
//   · 출발 자리에서 멈춘 자리까지 땅 위 곧은 거리(위아래 흔들림 뺌)를 잼 — 그래서 곧게 걸어야 함
//   · 자리를 잃은 장이 많으면 믿지 않음(어두운 곳·카메라 가림)
//   · 폰 기능(카메라 거리·라이다·폰 안 받아쓰기·걸음 센서·기압·회전)은 화면에 말하지 않고 그린 길에만 남김 —
//     이사장님 「밖으로 표시나지 않게 내부적으로 표시를 두어 보완」(어떤 분은 되고 어떤 분은 안 된다고 실망하지 않게)
import Foundation
import ARKit
import CoreMotion
import Speech
import UIKit

final class JabongKameraGeori: NSObject, ARSessionDelegate {
    static let shared = JabongKameraGeori()
    /// 이 폰이 ARKit 을 쓸 수 있나 — 안 되는 폰에서는 카메라로 재기를 보이지 않음
    static var doenda: Bool { ARWorldTrackingConfiguration.isSupported }

    private let q = DispatchQueue(label: "kr.or.ada.jabong.kameraGeori")
    private var session: ARSession?
    private var sijakP: simd_float3?
    private var kkeutP: simd_float3?
    private var jang = 0
    private var ileum = 0

    func sijak() {
        kkeutnaegi()
        q.sync { sijakP = nil; kkeutP = nil; jang = 0; ileum = 0 }
        let s = ARSession()
        s.delegate = self
        s.delegateQueue = q
        let c = ARWorldTrackingConfiguration()
        c.worldAlignment = .gravity
        c.planeDetection = []
        s.run(c, options: [.resetTracking, .removeExistingAnchors])
        session = s
    }

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        let t = frame.camera.transform.columns.3
        if case .normal = frame.camera.trackingState {
            let p = simd_float3(t.x, t.y, t.z)
            if sijakP == nil { sijakP = p }
            kkeutP = p
            jang += 1
        } else if sijakP != nil {
            ileum += 1
        }
    }

    /// 재기 끝 — 걸은 곧은 거리(미터)와 믿을 만한지. 못 쟀으면 nil
    func kkeut() -> (Double, Bool)? {
        let (a, b, j, il) = q.sync { (sijakP, kkeutP, jang, ileum) }
        kkeutnaegi()
        guard let s = a, let e = b, j >= 10 else { return nil }
        let dx = Double(e.x - s.x), dz = Double(e.z - s.z)
        let geori = (dx * dx + dz * dz).squareRoot()
        let mideum = Double(il) / Double(max(1, j + il)) < 0.25
        Girok.shared.namgi("jb_kamera_geori", ["geori": geori, "jang": j, "ileum": il, "mideum": mideum])
        return (geori, mideum)
    }

    func kkeutnaegi() {
        session?.pause()
        session = nil
    }
}

enum JabongNeungryeok {
    static func salpigi() -> [String: String] {
        var o: [String: String] = [:]
        o["ar"] = ARWorldTrackingConfiguration.isSupported ? "1" : "0"
        o["lidar"] = ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) ? "1" : "0"
        o["malGigiAn"] = (SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))?.supportsOnDeviceRecognition ?? false) ? "1" : "0"
        o["georeum"] = CMPedometer.isStepCountingAvailable() ? "1" : "0"
        o["gieap"] = CMAltimeter.isRelativeAltitudeAvailable() ? "1" : "0"
        o["hoejeon"] = CMMotionManager().isGyroAvailable ? "1" : "0"
        o["os"] = "ios " + UIDevice.current.systemVersion
        return o
    }
}
