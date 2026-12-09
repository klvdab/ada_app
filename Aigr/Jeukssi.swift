// AI 안경 시험 아이폰 — 즉시 겹 (0.1.0판 261208-AG1 새방클 · 0.2.0판 261208-AG2 대클: 아는 얼굴 알아보기·얼굴 등록 · 0.2.0 고침 261209-AG3 새방클, 이사장님 승인 2026-12-09 「1」)
// 0.2.0: 사람 알림 방향을 11시·12시·1시 셋으로(뒤 카메라는 좌우 약 30도만 봄 — 대클 형님 짚음),
// 글자 읽기가 켜져 있으면 1.2초마다(폰이 뜨거워지지 않게), 폰이 뜨겁거나 저전력이면 간격 두 배, 메모리 경고 때 잠시 쉼(Jaewon)
// 서버에 가지 않고, 사용료 없이 폰 안에서 곧바로(이사장님 말씀 「사람 눈이 보는 것처럼 비춰지면 바로 말로」):
// 글자 바로 읽기 — 카메라에 글자가 비치면 곧바로 읽음(협회 현장영상해설 원칙의 즉시 알림). 같은 글은 되풀이하지 않음(원칙 나3·가2)
// 사람 알림 — 앞에 사람이 나타나면 시계 방향과 거리로 짧게(원칙 다5, 가1). 다른 물체는 모델 조사 뒤 대클 형님과 의논해 넣음
// 해설(공간을 원칙대로 그려 주기)은 이 겹이 아니라 해설 겹(서버)이 맡음.
import Vision
import CoreVideo
import ImageIO
import UIKit

final class Jeukssi {
static let shared = Jeukssi()

var geulKyeojim = false
var saramKyeojim = false
/// 폰을 든 방향 — 화면 쪽에서 바꿔 줌
var banghyang: CGImagePropertyOrientation = .right
/// 말할 것이 생기면 부름(화면 쪽에서)
var malhae: ((String) -> Void)?
/// 얼굴 등록 중이면 장면마다 (얼굴 수, 얼굴이 하나일 때 그 특징)을 넘김
var deungrok: ((Int, [Float]?) -> Void)?

/// 간격 배수 — 1이 보통, 폰이 뜨거우면 2(Jaewon 이 바꿈)
var baesu: Double = 1
private var swimKkaji = Date.distantPast
private var bappeum = false
private var majimakT = Date.distantPast
// 글자
private var hubo = ""
private var huboSu = 0
private var malhanGeul = ""
private var malhanGeulT = Date.distantPast
// 사람
private var malhanSaram = ""
private var malhanSaramT = Date.distantPast

func jangmyeon(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
let ganggyeok = (geulKyeojim ? 1.2 : 0.6) * baesu
guard geulKyeojim || saramKyeojim || deungrok != nil, !bappeum, Date() > swimKkaji, Date().timeIntervalSince(majimakT) > ganggyeok else { return }
bappeum = true
majimakT = Date()
jq.async { autoreleasepool { self.salpigi(pb, bh) }; self.bappeum = false } // 카메라 줄을 막지 않게 따로
}

/// 메모리 경고 때 잠시 쉬기
func swigi(_ cho: Double) { swimKkaji = Date().addingTimeInterval(cho) }

private let jq = DispatchQueue(label: "aigr.jeukssi")

private func salpigi(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
if let d = deungrok {
let e = Eolgul.shared.eolgulDeul(pb, bh)
DispatchQueue.main.async { d(e.count, e.count == 1 ? e[0].1 : nil) }
return
}
var yocheong: [VNRequest] = []
let geulR = VNRecognizeTextRequest()
geulR.recognitionLevel = .accurate // 한국어는 accurate 에서만
geulR.recognitionLanguages = ["ko-KR", "en-US"]
geulR.usesLanguageCorrection = true
let saramR = VNDetectHumanRectanglesRequest()
if geulKyeojim { yocheong.append(geulR) }
if saramKyeojim { yocheong.append(saramR) }
let h = VNImageRequestHandler(cvPixelBuffer: pb, orientation: bh, options: [:])
do { try h.perform(yocheong) } catch { return }
if geulKyeojim { geul(geulR.results ?? []) }
if saramKyeojim { saram(saramR.results ?? [], pb, bh) }
}

private func geul(_ rs: [VNRecognizedTextObservation]) {
// 위에서 아래로, 같은 줄은 왼쪽부터
let jul = rs.compactMap { o -> (CGRect, String)? in
guard let c = o.topCandidates(1).first, c.confidence >= 0.4 else { return nil }
return (o.boundingBox, c.string)
}.sorted { a, b in
if abs(a.0.midY - b.0.midY) > 0.03 { return a.0.midY > b.0.midY }
return a.0.minX < b.0.minX
}
let t = jul.map { $0.1 }.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
let bon = t.replacingOccurrences(of: " ", with: "")
guard bon.count >= 2 else { hubo = ""; huboSu = 0; return }
if bon == hubo { huboSu += 1 } else { hubo = bon; huboSu = 1 }
// 두 번 연달아 같게 읽혀야 말함(흔들림에 반쯤 읽힌 글을 말하지 않게), 같은 글은 20초 안에 되풀이하지 않음
guard huboSu == 2 else { return }
if bon == malhanGeul && Date().timeIntervalSince(malhanGeulT) < 20 { return }
malhanGeul = bon
malhanGeulT = Date()
let mal = "글자. " + String(t.prefix(200))
DispatchQueue.main.async { self.malhae?(mal) }
}

private static func sigye(_ x: CGFloat) -> String {
x < 0.35 ? "11시" : x < 0.65 ? "12시" : "1시" // 0.2.0 뒤 카메라는 좌우 약 30도 — 셋으로(새방클)
}

private func saram(_ rs: [VNHumanObservation], _ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
let isseum = rs.filter { $0.confidence >= 0.5 }
guard !isseum.isEmpty else {
if !malhanSaram.isEmpty && Date().timeIntervalSince(malhanSaramT) > 3 { malhanSaram = "" }
return
}
// 가장 가까운(큰) 사람 하나로 방향·거리
let keun = isseum.max { $0.boundingBox.height < $1.boundingBox.height }!
let x = keun.boundingBox.midX
let si: String = x < 0.35 ? "11시" : x < 0.65 ? "12시" : "1시" // 뒤 카메라는 좌우 약 30도 — 10시·2시는 실제보다 크게 틀어 말하게 됨
let h = keun.boundingBox.height
let geori: String = h > 0.6 ? "가까이" : h > 0.3 ? "조금 떨어진 곳" : "멀리"
let su = isseum.count
var mal = (su == 1 ? "사람, " : "사람 \(su)명, 가장 가까운 사람 ") + "\(si) \(geori)"
var yeolsoe = "\(su)-\(si)-\(geori)"
// 아는 얼굴 — 등록한 분이 있으면 이름과 자리(확실하지 않으면 「일 수 있습니다」)
if Eolgul.shared.isseum {
var ireumMal: [String] = []
for (bx, tj) in Eolgul.shared.eolgulDeul(pb, bh) {
guard let r = Eolgul.shared.arabogi(tj) else { continue }
let s2 = Jeukssi.sigye(bx.midX)
ireumMal.append(r.1 ? "\(r.0) 님 \(s2)" : "\(r.0) 님일 수 있습니다, \(s2)")
}
if !ireumMal.isEmpty {
mal = (su == 1 ? "사람, " : "사람 \(su)명, ") + ireumMal.joined(separator: ", ") + (su == 1 ? " \(geori)" : "")
yeolsoe += "-" + ireumMal.joined()
Girok.shared.namgi("eolgul_arabom", ["su": ireumMal.count])
}
}
// 바뀌었을 때만, 같아도 8초 지나면 한 번 더
if yeolsoe == malhanSaram && Date().timeIntervalSince(malhanSaramT) < 8 { return }
malhanSaram = yeolsoe
malhanSaramT = Date()
DispatchQueue.main.async { self.malhae?(mal) }
}
}
