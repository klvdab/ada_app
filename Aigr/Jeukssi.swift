// AI 안경 시험 아이폰 — 즉시 겹 (0.1.0판 261208-AG1 새방클 · 0.2.0판 261208-AG2 대클: 아는 얼굴 알아보기·얼굴 등록 · 0.2.0 고침 261209-AG3 새방클, 이사장님 승인 2026-12-09 「1」)
// 0.2.0: 사람 알림 방향을 11시·12시·1시 셋으로(뒤 카메라는 좌우 약 30도만 봄 — 대클 형님 짚음),
// 글자 읽기가 켜져 있으면 1.2초마다(폰이 뜨거워지지 않게), 폰이 뜨겁거나 저전력이면 간격 두 배, 메모리 경고 때 잠시 쉼(Jaewon)
// 서버에 가지 않고, 사용료 없이 폰 안에서 곧바로(이사장님 말씀 「사람 눈이 보는 것처럼 비춰지면 바로 말로」):
// 글자 바로 읽기 — 카메라에 글자가 비치면 곧바로 읽음(협회 현장영상해설 원칙의 즉시 알림). 같은 글은 되풀이하지 않음(원칙 나3·가2)
// 사람 알림 — 앞에 사람이 나타나면 시계 방향과 거리로 짧게(원칙 다5, 가1). 다른 물체는 모델 조사 뒤 대클 형님과 의논해 넣음
// 해설(공간을 원칙대로 그려 주기)은 이 겹이 아니라 해설 겹(서버)이 맡음.
import Vision
import AVFoundation
import CoreVideo
import ImageIO
import UIKit

final class Jeukssi {
static let shared = Jeukssi()

var geulKyeojim = false
var saramKyeojim = false { didSet { saramGeugiSalpim() } }
/// 0.3.3 보는 대로 읽기가 켜져 있으면 글자 읽기·사람 알림을 함께 돌림(화면 단추와 따로)
var bogiHamkke = false { didSet { saramGeugiSalpim() } }
private var geulDolim: Bool { geulKyeojim || bogiHamkke }
private var saramDolim: Bool { saramKyeojim || bogiHamkke }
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
private var malhanGeul = ""
private var malhanGeulT = Date.distantPast
/// 0.4.2 책 읽기 모드(Sangtae 가 바꿈)
var chaekMode = false
/// 책 읽기 — 보이스오버로 읽을 때 끝날 것으로 어림한 때
private var chaekKkaji = Date.distantPast
/// 마지막으로 보낸 글 말(메인에서 Sangtae 가 견줌)
private var majimakGeulMal = ""
/// Sangtae 가 받은 말이 글자 바로 읽기의 글인지
func geulMalIm(_ t: String) -> Bool { !t.isEmpty && t == majimakGeulMal }
/// 0.4.2 지난 20초에 말한 글(띄어쓰기 뺀 글, 때)
private var malhanGeulDeul: [(String, Date)] = []
// 사람 — 0.4.1(261213 대클 형님과 맞춤) 길눈 사람 감지(SaramGamji)와 같은 말틀
//   「1시 방향 사람, 3걸음」, 여러 명이면 「앞에 사람 2명, 가장 가까운 사람 …」, 8미터 안만,
//   시계 방향이나 걸음 문턱(1·3·5걸음)이 바뀔 때만, 어떤 말이든 3초 넘게 띄움,
//   사라지면 2.5초 뒤 「앞에 사람이 없습니다.」 한 번, 확신음 3미터 안 1초·1.5미터 안 0.5초
private var malhanSaram = ""
private var malhanSaramT = Date.distantPast
private var saramBoim = false
private var saramEopMal = false
private var saramEopT = Date.distantPast
private var saramBonT = Date.distantPast
private var ttak: Timer?
private var ttakGan: Double = 0
/// 확신음 쪽(메인)에서 본 마지막 사람 소식 때
private var ttakSaeT = Date.distantPast
/// 0.4.1 마지막으로 낸 사람 알림 말(메인) — 해설을 읽는 중에도 사람 알림만 끼어들게 Sangtae 가 견줌
private(set) var majimakSaramMal = ""
/// 카메라 시야(긴 쪽, 도) — 길눈처럼 카메라가 알려 주는 값. 0.4.2부터 고른 넓이(0.5배·1배·2배)에 맞춰 Kamera 가 셈
private var sijya: Double { Kamera.shared.sijyaDo }

func jangmyeon(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
let jigeum = Date()
guard jigeum > swimKkaji else { return }
// 얼굴 등록 중이면 그것만
if deungrok != nil {
guard !bappeum, jigeum.timeIntervalSince(majimakT) > 0.6 * baesu else { return }
bappeum = true; majimakT = jigeum
jq.async { autoreleasepool { self.salpigi(pb, bh) }; self.bappeum = false }
return
}
// 0.3.3 사람은 0.4초마다(다가옴을 놓치지 않게), 글자는 1.2초마다 — 글자 읽기가 사람 찾기를 막지 않게 줄을 나눔
if saramDolim && !bappeum && jigeum.timeIntervalSince(majimakT) > 0.4 * baesu {
bappeum = true; majimakT = jigeum
jq.async { autoreleasepool { self.saramSalpigi(pb, bh) }; self.bappeum = false }
}
if geulDolim && !geulBappeum && jigeum.timeIntervalSince(geulT) > 1.2 * baesu {
geulBappeum = true; geulT = jigeum
gq.async { autoreleasepool { self.geulSalpigi(pb, bh) }; self.geulBappeum = false }
}
}

/// 메모리 경고 때 잠시 쉬기
func swigi(_ cho: Double) { swimKkaji = Date().addingTimeInterval(cho) }

private let jq = DispatchQueue(label: "aigr.jeukssi")
private let gq = DispatchQueue(label: "aigr.jeukssi.geul")
private var geulBappeum = false
private var geulT = Date.distantPast
/// 0.3.3 다가옴 — 가장 큰 사람의 (때, 높이, 가운데 x)
private var saramJul: [(Date, CGFloat, CGFloat)] = []
private var dagaomT = Date.distantPast

private func salpigi(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
if let d = deungrok {
let e = Eolgul.shared.eolgulDeul(pb, bh)
DispatchQueue.main.async { d(e.count, e.count == 1 ? e[0].1 : nil) }
return
}
}

private func geulSalpigi(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
let geulR = VNRecognizeTextRequest()
geulR.recognitionLevel = .accurate // 한국어는 accurate 에서만
geulR.recognitionLanguages = ["ko-KR", "en-US"]
geulR.usesLanguageCorrection = true
let h = VNImageRequestHandler(cvPixelBuffer: pb, orientation: bh, options: [:])
do { try h.perform([geulR]) } catch { return }
geul(geulR.results ?? [])
}

private func saramSalpigi(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
let saramR = VNDetectHumanRectanglesRequest()
let h = VNImageRequestHandler(cvPixelBuffer: pb, orientation: bh, options: [:])
do { try h.perform([saramR]) } catch { return }
saram(saramR.results ?? [], pb, bh)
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
guard bon.count >= 2 else { return }
// 0.3.3 이사장님 말씀(261213 15:11): 손에 든 폰은 흔들려 두 번 똑같이 읽히기 어려움 — 한 번 비친 것으로 바로 말함.
// 흔들려 조금씩 다르게 읽힌 같은 글을 되풀이하지 않게, 80% 넘게 같으면 20초 안에는 다시 말하지 않음
// 0.4.2 (261213 밤 시험: 한 분에 37번, 500글자 넘는 글도) — 바로 앞 한 번하고만 견주어, 화면처럼 글이 많은 곳에서
// 읽을 때마다 몇 글자씩 달리 읽힌 같은 글을 새 글로 치던 것을 고침:
//   ① 즉시 읽기(처음): 새 글이 비치면 하던 말을 끊고 바로 읽음. 청하신 해설(찍고 해설 받기)을 읽는 중일 때만 버림(말한 것으로 치지 않음)
//      (이사장님 261214 0:39·0:40 「한 번 찍은 사진으로 눈을 막고 있는 것과 같아」, 「즉시 읽기는 접해지는 정보를 빨리 받아들이기 위해서」)
//      책 읽기 모드: 비친 글을 끝까지(2000자까지) 읽고, 앞 말이 끝난 뒤에만 다음 글을 읽음
//   ② 지난 20초에 말한 글 모두와 견줌. 80% 넘게 같거나, 짧은 쪽(긴 쪽의 3분의 1 이상)이 긴 쪽에 85% 넘게 들어 있으면(일부만 비친 같은 글) 말하지 않음
if chaekMode {
// 보이스오버는 말하는 중인지 알 수 없어 글자 수로 끝날 때를 어림함
if Sori.shared.malhaneunJung || Date() < chaekKkaji { return }
} else if Sori.shared.haeseolMalhaneunJung { return }
let jigeum = Date()
malhanGeulDeul.removeAll { jigeum.timeIntervalSince($0.1) > 20 }
if malhanGeulDeul.contains(where: { Jeukssi.biseut(bon, $0.0) >= 0.8 || Jeukssi.deureoItgi(bon, $0.0) >= 0.85 }) { return }
malhanGeulDeul.append((bon, jigeum))
malhanGeul = bon
malhanGeulT = jigeum
Girok.shared.namgi("geul_malham", ["geulja": bon.count])   // 실제로 말했는지 지킴판에서 보려고(글 내용은 남기지 않음)
let mal: String
if chaekMode {
mal = String(t.prefix(2000))
chaekKkaji = Date().addingTimeInterval(1 + Double(mal.count) * 0.17)
} else {
mal = "글자. " + String(t.prefix(200))
}
majimakGeulMal = mal
DispatchQueue.main.async { self.malhae?(mal) }
}

/// 0.4.2 짧은 쪽 글이 긴 쪽에 얼마나 들어 있는지(겹치는 글자 수 ÷ 짧은 쪽 글자 수, 0~1)
static func deureoItgi(_ a: String, _ b: String) -> Double {
guard !a.isEmpty, !b.isEmpty else { return 0 }
let (jj, gin) = a.count <= b.count ? (a, b) : (b, a)
// 짧은 글이 긴 글의 3분의 1도 안 되면 견주지 않음(긴 글 뒤에 새로 비친 짧은 표지를 막지 않게)
guard jj.count * 3 >= gin.count else { return 0 }
var mo: [Character: Int] = [:]
for c in gin { mo[c, default: 0] += 1 }
var gyeop = 0
for c in jj { if let n = mo[c], n > 0 { gyeop += 1; mo[c] = n - 1 } }
return Double(gyeop) / Double(jj.count)
}

/// 두 글이 얼마나 같은지(겹치는 글자 수 ÷ 긴 쪽 글자 수, 0~1)
static func biseut(_ a: String, _ b: String) -> Double {
guard !a.isEmpty, !b.isEmpty else { return 0 }
var mo: [Character: Int] = [:]
for c in b { mo[c, default: 0] += 1 }
var gyeop = 0
for c in a { if let n = mo[c], n > 0 { gyeop += 1; mo[c] = n - 1 } }
return Double(gyeop) / Double(max(a.count, b.count))
}


private func saram(_ rs: [VNHumanObservation], _ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
let isseum = rs.filter { $0.confidence >= 0.5 }
guard !isseum.isEmpty else {
saramJul = []
saramEopseum(Date())
return
}
// 가장 가까운(큰) 사람 하나로 방향·거리
let keun = isseum.max { $0.boundingBox.height < $1.boundingBox.height }!
let x = keun.boundingBox.midX
// 0.3.3 다가옴 — 12시 방향(가운데) 사람의 테두리가 0.6초 사이에 1.3배 넘게 커지면 바로 알림(같은 알림은 4초에 한 번)
let jigeum = Date()
saramJul.append((jigeum, keun.boundingBox.height, x))
saramJul.removeAll { jigeum.timeIntervalSince($0.0) > 0.6 }
if let ye = saramJul.first, jigeum.timeIntervalSince(ye.0) >= 0.3, ye.1 > 0.05,
   keun.boundingBox.height >= ye.1 * 1.3, x >= 0.35, x < 0.65,
   jigeum.timeIntervalSince(dagaomT) > 4 {
dagaomT = jigeum
malhanSaram = ""
Girok.shared.namgi("saram_dagaom", ["jeon": Double(ye.1), "jigeum": Double(keun.boundingBox.height)])
DispatchQueue.main.async { self.saramMalhagi("12시 방향 사람이 다가옵니다") }
return
}
// 0.4.1 거리 — 길눈처럼 사람 키 1.7미터를 기준으로 카메라 시야에서 어림
let pw = Double(CVPixelBufferGetWidth(pb)), ph = Double(CVPixelBufferGetHeight(pb))
let nuum = [CGImagePropertyOrientation.left, .right, .leftMirrored, .rightMirrored].contains(bh)
let (gw, gh) = nuum ? (ph, pw) : (pw, ph)          // 세운 뒤 가로·세로
let ginRad = sijya * .pi / 180                       // 긴 쪽 시야
let seroRad = gh >= gw ? ginRad : 2 * atan(tan(ginRad / 2) * (gh / max(1, gw)))
let garoRad = gh >= gw ? 2 * atan(tan(ginRad / 2) * (gw / max(1, gh))) : ginRad
var saramDeul: [(Double, Double)] = []              // (거리 미터, 몸 기준 도 — 오른쪽 +)
for o in isseum {
let b = o.boundingBox
guard b.height > 0.05 else { continue }
var d = 1.7 / (2 * tan(seroRad / 2) * Double(b.height))
if b.minY < 0.02 || b.maxY > 0.98 { d = min(d, 1.2) }   // 몸이 화면을 넘치면 아주 가까움
saramDeul.append((d, (Double(b.midX) - 0.5) * garoRad * 180 / .pi))
}
saramDeul.sort { $0.0 < $1.0 }
guard let ga = saramDeul.first, ga.0 <= 8 else { saramEopseum(jigeum); return }
saramEopT = jigeum
let georeum = max(1, Int((ga.0 / 0.65).rounded()))     // 길눈 기본 보폭 0.65미터
let si = NunSem.sigye(ga.1)
let su = saramDeul.filter { $0.0 <= 8 }.count
var mal = (su > 1 ? "앞에 사람 \(su)명, 가장 가까운 사람 " : "") + "\(si)시 방향 사람, \(georeum)걸음"
let teok = georeum <= 1 ? 1 : (georeum <= 3 ? 3 : (georeum <= 5 ? 5 : 9))
var yeolsoe = "\(min(su, 2))|\(si)|\(teok)"   // 사람 수(한 명·여럿), 시계 방향, 걸음 문턱 — 길눈과 같음
DispatchQueue.main.async { self.ttakMatchum(ga.0) }
saramBoim = true
// 아는 얼굴 — 등록한 분이 있으면 이름과 시 방향(확실하지 않으면 「일 수 있습니다」)
if Eolgul.shared.isseum {
var ireumMal: [String] = []
for (bx, tj) in Eolgul.shared.eolgulDeul(pb, bh) {
guard let r = Eolgul.shared.arabogi(tj) else { continue }
let s2 = "\(NunSem.sigye((Double(bx.midX) - 0.5) * garoRad * 180 / .pi))시 방향"
ireumMal.append(r.1 ? "\(r.0) 님 \(s2)" : "\(r.0) 님일 수 있습니다, \(s2)")
}
if !ireumMal.isEmpty {
mal = (su > 1 ? "앞에 사람 \(su)명, " : "") + ireumMal.joined(separator: ", ") + (su == 1 ? ", \(georeum)걸음" : "")
yeolsoe += "|" + ireumMal.joined()
Girok.shared.namgi("eolgul_arabom", ["su": ireumMal.count])
}
}
guard yeolsoe != malhanSaram, jigeum.timeIntervalSince(saramBonT) >= 3 else { return }
malhanSaram = yeolsoe
malhanSaramT = jigeum
saramBonT = jigeum
saramEopMal = false
DispatchQueue.main.async { self.saramMalhagi(mal + ".") }
}

/// 0.4.1 사람이 안 보임 — 2.5초 이어지면 확신음을 멈추고, 3초 띄워 「앞에 사람이 없습니다.」 한 번(길눈과 같음)
private func saramEopseum(_ jigeum: Date) {
if saramBoim && jigeum.timeIntervalSince(saramEopT) > 2.5 {
saramBoim = false
malhanSaram = ""
DispatchQueue.main.async { self.ttakMeomchum() }
}
if !saramBoim && !saramEopMal && saramEopT != .distantPast && jigeum.timeIntervalSince(saramBonT) >= 3 {
saramEopMal = true
saramBonT = jigeum
DispatchQueue.main.async { self.saramMalhagi("앞에 사람이 없습니다.") }
}
}

/// 0.4.1 가까워질수록 빨라지는 확신음 — 1.5미터 안 0.5초, 3미터 안 1초, 그 밖엔 울리지 않음(메인)
private func ttakMatchum(_ d: Double) {
ttakSaeT = Date()
let gan: Double = d < 1.5 ? 0.5 : (d < 3 ? 1.0 : 0)
guard gan != ttakGan else { return }
ttakGan = gan
ttak?.invalidate(); ttak = nil
guard gan > 0 else { return }
ttak = Timer.scheduledTimer(withTimeInterval: gan, repeats: true) { [weak self] _ in
guard let self = self else { return }
// 장면이 끊겨 사람 소식이 2.5초 넘게 없으면 멈춤(카메라가 꺼진 채 소리만 남지 않게)
if Date().timeIntervalSince(self.ttakSaeT) > 2.5 { self.ttakMeomchum(); return }
KameraNun.shared.hwaksinUlrim()
}
}

/// 사람 알림 말 내기(메인)
private func saramMalhagi(_ t: String) {
majimakSaramMal = t
// 0.4.2 사람 알림 말을 기록에 남김(261213 밤 시험에서 실제로 무엇을 말했는지 볼 수 없었음). 아는 분 이름은 남기지 않음
let jaryo: [String: Any] = t.contains(" 님") ? ["mal": "아는 분", "georeum": t.components(separatedBy: ", ").last ?? ""] : ["mal": t]
Girok.shared.namgi("saram_malham", jaryo)
malhae?(t)
}

private func ttakMeomchum() { ttak?.invalidate(); ttak = nil; ttakGan = 0 }

/// 사람 알림이 꺼지면 확신음도 끄고 처음 상태로
private func saramGeugiSalpim() {
guard !saramDolim else { return }
DispatchQueue.main.async { self.ttakMeomchum() }
jq.async { self.saramBoim = false; self.saramEopMal = false; self.saramEopT = .distantPast; self.malhanSaram = "" }
}
}
