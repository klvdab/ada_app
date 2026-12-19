// AI 안경 시험 아이폰 — 시작과 화면 (0.2.0판, 빌드 261209-AG2, 새방클, 이사장님 승인 2026-12-08 「승인」 · 0.2.0 승인 2026-12-09 「1」, 짓기·올리기는 대클 형님)
// 0.2.0: 「보는 대로 읽기」 단추(웹 1.5.2와 같은 서버 해설), 상황 저절로 가리기, 해설 칸을 두 번 누르면 한 장 찍기(웹과 같음)
// 이사장님 전용 시험 앱(일반 공개 아님, 테스트플라이트 내부 시험). 나중에 AI 안경이 들어오면 카메라 자리만 안경으로 바꿈.
// 웹 시험 화면(aigr.ada.or.kr 1.3.4)의 기능을 하나도 빼지 않고 담고, 앱이라 더 할 수 있는 「즉시 겹」(글자 바로 읽기·사람 알림)을 더함.
// 첫 화면: 협회 로고 머리 → (비밀번호) → 카메라 작은 화면(낭독기는 건너뜀) → 찍고 해설 받기 → 걸으며 저절로 찍기 → 말로 찍기
// → 바로 알림(글자 바로 읽기·사람 알림) → 지금 상황 → 물어볼 말 → 같은 사진으로 이어 묻기 → 해설 → 다시 듣기 → 찍은 사진 보기
// → 고칠 점 → 지난 시험 → (설정 열기) → 알림 한 줄 → 도움말 → 판 정보
import SwiftUI
import UIKit
import AVFoundation

enum Pan {
static let PAN = "0.4.2" // 0.4.2(261214-AG7e) 새방클 모의 안경 연결·글자 거듭 읽기·사람 말 기록·카메라 넓이·화면 붙박이(이사장님 261214 0:24) / 0.4.1(261213-AG7d) 새방클 사람 알림·부르는 말을 길눈과 맞춤(대클 형님과 맞대어 정함) / 0.4.0(261212-AG7) 새방클 메타 안경 카메라를 이 앱의 눈으로(진짜 안경·모의 안경) / 0.3.3(261213-AG6c) 새방클 보는 대로 읽기에 폰 안 글자·사람 묶기, 사람 다가옴 알림 / 0.3.2(261213-AG6b) 새방클 1분에 7장까지만 보내 구글 거절로 말이 끊기지 않게 / 0.3.1(261212-AG6) 새방클 장면 품질 재기·가리키기 더·알약 글자 읽기·우리 서버 상품 찾기(가려짐·어두움·너무 가까움·번짐은 보내지 않고 고칠 방법을 한 번만 말함) / 0.3.0(261212-AG5) 새방클 길눈 카메라 눈 아홉 가지 / 0.2.0(261209-AG3) 새방클 0.2.0 보는 대로 읽기·상황 저절로·폰 살림 지키기와 재기·말 명령 바꿈(이사장님 승인 2026-12-09 「1」)에 대클 0.2.0(261208-AG2) 아는 얼굴·빠른 해설을 합침 / 0.1.0(261208-AG1) 첫 판(새방클)
static let BILD = "261214-AG7e"
}

#if !AIGR_KIT
@main
struct AigrApp: App {
var body: some Scene {
WindowGroup {
Bburi()
.preferredColorScheme(.dark)
.onAppear {
UIDevice.current.beginGeneratingDeviceOrientationNotifications()
Girok.shared.sijak()
Sangtae.shared.cheoeum()
Task { @MainActor in MetaAngyeong.shared.junbi() }   // 0.4.0 메타 안경 도구 준비
}
.onOpenURL { u in Task { @MainActor in MetaAngyeong.shared.urlBatgi(u) } }   // 메타 AI 앱에서 돌아올 때
}
}
}
#endif

// MARK: 꾸밈 — 법인 짙은 남색 바탕, 흰 단추에 노란 테, 큰 단추는 노랑(LVD 수업과 같은 색)

enum Saek {
static let bada = Color(red: 18 / 255, green: 52 / 255, blue: 110 / 255)
static let nam = Color(red: 11 / 255, green: 33 / 255, blue: 76 / 255)
static let norang = Color(red: 1, green: 204 / 255, blue: 0)
static let geom = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
}

struct Danchu: View {
let geul: String
var keun = false
var norang = false
let f: () -> Void
init(_ geul: String, keun: Bool = false, norang: Bool = false, f: @escaping () -> Void) {
self.geul = geul; self.keun = keun; self.norang = norang; self.f = f
}
var body: some View {
Button(action: f) {
Text(geul)
.font(keun ? .title.weight(.bold) : .title3.weight(.bold))
.multilineTextAlignment(.center)
.fixedSize(horizontal: false, vertical: true)
.frame(maxWidth: .infinity, minHeight: keun ? 80 : 52)
.padding(.vertical, keun ? 14 : 10)
.padding(.horizontal, 14)
.foregroundStyle(norang ? Saek.geom : Saek.bada)
.background(RoundedRectangle(cornerRadius: 16).fill(norang ? Saek.norang : Color.white))
.overlay(RoundedRectangle(cornerRadius: 16).stroke(norang ? Saek.geom : Saek.norang, lineWidth: 3))
}
.buttonStyle(.plain)
}
}

struct Meori: View {
let geul: String
var body: some View {
Text(geul).font(.title2.weight(.bold)).foregroundStyle(.white)
.frame(maxWidth: .infinity, alignment: .leading)
.accessibilityAddTraits(.isHeader)
}
}

/// 카메라 작은 화면 — 함께 보는 현장영상해설사용. 낭독기는 건너뜀
struct KameraMiri: UIViewRepresentable {
final class Bon: UIView {
override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
var miri: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}
func makeUIView(context: Context) -> Bon {
let v = Bon()
v.miri.session = Kamera.shared.session
v.miri.videoGravity = .resizeAspect
v.backgroundColor = .black
return v
}
func updateUIView(_ uiView: Bon, context: Context) {}
}

/// 0.4.2 붙박이 카메라 화면 — 안경으로 볼 때는 안경 장면을, 아니면 폰 카메라 화면을 보임
struct KameraHwamyeon: View {
let miri: UIImage?
var body: some View {
if let m = miri {
Image(uiImage: m).resizable().scaledToFit()
.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.black)
} else {
KameraMiri()
}
}
}

struct Bburi: View {
@ObservedObject var s = Sangtae.shared
@State private var bimil = ""
@State private var doumal = false
@State private var jiulEolgul: AneunEolgul? = nil
@State private var chatGeul = ""
@AccessibilityFocusState private var haeseolChokjeom: Bool
@FocusState private var bimilChokjeom: Bool

var body: some View {
// 0.4.2 카메라 작은 화면을 내리지 않고도 늘 보이게 맨 위에 붙박음(이사장님 261214 「화면을 끌어 내려야만 보이니 손이 가네」)
// 해설이 오면 낭독기 초점이 아래 해설 칸으로 가며 목록이 밀려 올라가 화면이 위로 사라지던 것을 막음
VStack(spacing: 0) {
if s.sseulSu {
KameraHwamyeon(miri: s.angyeongMiri)
.frame(height: 200)
.clipShape(RoundedRectangle(cornerRadius: 12))
.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 6)
.accessibilityHidden(true)
}
ScrollView {
VStack(spacing: 14) {
HyeophoeMeori(ireum: Sangtae.KIT ? "AI 안경" : "AI 안경 시험")
if !s.sseulSu {
Meori(geul: "시험 비밀번호")
SecureField("숫자 4자리", text: $bimil)
.keyboardType(.numberPad)
.textContentType(.oneTimeCode)
.font(.title2)
.padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
.foregroundStyle(Saek.geom)
.focused($bimilChokjeom)
.accessibilityLabel("시험 비밀번호, 숫자 4자리")
.onChange(of: bimil) { v in if v.filter({ $0.isNumber }).count == 4 { s.bimilNeoki(v); bimil = "" } }
Danchu("들어가기", keun: true, norang: true) { s.bimilNeoki(bimil); bimil = "" }
} else {
// 한 묶음에 열 개를 넘지 않게 나눔(SwiftUI 묶음 한도)
Group {
if s.bimilOK { Danchu(s.bonaeneunJung ? "보내는 중" : "찍고 해설 받기", keun: true, norang: true) { s.jjikgoBonaegi(jadongRo: false) } }
Danchu(s.bogiKyeojim ? "보는 대로 읽기 끄기" : "보는 대로 읽기", keun: true, norang: true) { s.bogiBakkugi(!s.bogiKyeojim) }
.accessibilityValue(s.bogiKyeojim ? "켜짐" : "꺼짐")
.accessibilityHint("카메라가 향한 곳에서 바뀐 것을 저절로 읽어 드립니다")
if s.bogiKyeojim && !s.bogiGeul.isEmpty {
Text("방금 읽은 것: " + s.bogiGeul).font(.title3).foregroundStyle(Saek.norang)
.frame(maxWidth: .infinity, alignment: .leading)
}
if s.bimilOK {
Danchu(s.jadong ? "저절로 찍기 멈추기" : "걸으며 저절로 찍기", keun: true) {
if s.jadong { s.jadongKkeugi() } else { s.jadongKyeogi() }
}
.accessibilityValue(s.jadong ? "켜짐" : "꺼짐")
}
Danchu(s.malKyeojim ? "말로 찍기 끄기" : "말로 찍기", keun: true) {
if s.malKyeojim { s.malKkeugi() } else { s.malKyeogi() }
}
.accessibilityValue(s.malKyeojim ? "켜짐" : "꺼짐")

Meori(geul: "바로 알림 (서버 없이 폰 안에서)")
Toggle("글자 바로 읽기", isOn: Binding(get: { s.geulKyeojim }, set: { s.geulBakkugi($0) }))
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
// 0.4.2 책 읽기 모드 — 이사장님 261214 0:40 「책을 읽는 모드와 즉시 읽는 모드를 달리」
Toggle("책 읽기 모드", isOn: Binding(get: { s.chaekMode }, set: { s.chaekBakkugi($0) }))
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
.accessibilityHint("켜면 비친 글을 끝까지 읽고 다 읽은 뒤에 다음 글을 읽습니다. 끄면 즉시 읽기로, 새 글이 비치면 하던 말을 끊고 바로 읽습니다")
Toggle("사람 알림", isOn: Binding(get: { s.saramKyeojim }, set: { s.saramBakkugi($0) }))
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
}

// 0.4.2 카메라 보는 넓이 — 이사장님 261214 「카메라 각도를 좀 넓히거나 조절」
Group {
Meori(geul: "카메라 넓이")
Picker("카메라 넓이", selection: Binding(get: { s.neolbi }, set: { s.neolbiBakkugi($0) })) {
ForEach(Kamera.Neolbi.allCases, id: \.self) { n in Text(n.ireum).tag(n) }
}
.pickerStyle(.segmented)
.accessibilityHint("넓게는 초광각으로 더 넓게 보고, 가깝게는 멀리 있는 글자를 크게 봅니다")
}

#if !AIGR_KIT
// 0.4.0 메타 안경 — 안경 카메라를 이 앱의 눈으로(진짜 안경, 또는 폰 카메라로 흉내 낸 모의 안경)
Group {
Meori(geul: "메타 안경")
if s.angyeongKyeojim {
Danchu("메타 안경 끊기") { s.angyeongKkeugi() }
} else {
Danchu("메타 안경 연결") { s.angyeongKyeogi(moui: false) }
Danchu("모의 안경으로 시험") { s.angyeongKyeogi(moui: true) }
.accessibilityHint("안경이 없을 때 폰 뒤 카메라를 안경 카메라처럼 써서 시험합니다")
}
if !s.angyeongGeul.isEmpty {
Text(s.angyeongGeul).font(.title3).foregroundStyle(.white)
}
}
#endif

// 0.3.0 카메라 눈 — 길눈 카메라 눈 여덟 가지(한 번에 한 가지만)
Group {
Meori(geul: "카메라 눈 (한 번에 한 가지)")
if !s.nunIl.isEmpty {
Danchu(s.nunIl + " 끄기", keun: true, norang: true) { s.nunKkeugi() }
.accessibilityHint("말로 그만이라고 하셔도 됩니다")
}
TextField("찾을 글자 (보기: 105호, 약국)", text: $chatGeul)
.font(.title3).padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
.foregroundStyle(Saek.geom)
.accessibilityLabel("찾을 글자. 받아쓰기로 말하셔도 됩니다")
.submitLabel(.search)
.onSubmit { nunChatgi() }
Danchu("이 글자 찾기") { nunChatgi() }
Danchu("화장실 표지 찾기") { s.nunKyeogi(.geulChatgi, chatneun: ("화장실 표지", ["화장실", "TOILET", "RESTROOM", "WC"])) }
Danchu("엘리베이터 표지 찾기") { s.nunKyeogi(.geulChatgi, chatneun: ("엘리베이터 표지", ["엘리베이터", "승강기", "ELEVATOR", "LIFT"])) }
Danchu("문 찾기") { s.nunKyeogi(.mun) }
Danchu("가리키고 말하기") { s.nunKyeogi(.gariki) }
Danchu("지폐와 색깔 알아보기") { s.nunKyeogi(.jipye) }
}
Group {
Danchu("빛 알아보기") { s.nunKyeogi(.bit) }
Danchu("상품 바코드 읽기") { s.nunKyeogi(.barcode) }
Danchu("알약 글자 읽기") { s.nunKyeogi(.yak) }
Danchu("QR 찾기") { s.nunKyeogi(.qr) }
Danchu("한마디 설명") { s.nunKyeogi(.hanmadi) }
Danchu("발 앞 계단·턱 알림") { s.nunKyeogi(.teok) }
Danchu("카메라 눈 방금 것 다시 듣기") { KameraNun.shared.dasiDeutgi() }
Toggle("카메라 눈 말소리", isOn: $s.nunMalSori)
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
.accessibilityHint("끄시면 찾았을 때와 도착 같은 큰 알림과 소리만 냅니다")
Toggle("빛 알아보기 높낮이 소리", isOn: $s.bitNopnaji)
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
}

#if !AIGR_KIT
Group {
Meori(geul: "아는 얼굴 (폰 안에만 둠)")
TextField("등록할 분 이름", text: $s.eolgulIreum)
.font(.title3).padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
.foregroundStyle(Saek.geom)
.accessibilityLabel("등록할 분 이름. 받아쓰기로 말하셔도 됩니다")
Toggle("허락을 받았습니다", isOn: $s.eolgulHeorak)
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
.accessibilityHint("등록할 분께 얼굴 등록을 말씀드리고 허락을 받으셨으면 켜 주십시오")
Danchu(s.deungrokJung ? "얼굴 찍는 중" : "얼굴 등록하기") { s.eolgulDeunggi() }
ForEach(s.aneunEolgul) { e in
HStack {
Text(e.ireum).font(.title3).foregroundStyle(.white)
.frame(maxWidth: .infinity, alignment: .leading)
Button("지우기") { jiulEolgul = e }
.font(.title3.weight(.bold)).foregroundStyle(Saek.norang)
.accessibilityLabel("\(e.ireum) 님 얼굴 지우기")
}
.padding(.vertical, 4)
}
}
#endif

if s.bimilOK {
Group {
Meori(geul: "지금 상황: " + s.sanghwang)
Toggle("상황 저절로 가리기 (폰 흔들림으로)", isOn: $s.sanghwangJadong)
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
Picker("지금 상황", selection: $s.sanghwang) {
Text("멈춰 서서 듣기").tag("멈춰 서서")
Text("걸어가는 중").tag("걸어가는 중")
}
.pickerStyle(.segmented)
.disabled(s.sanghwangJadong)

TextField("물어볼 말 (안 써도 됩니다)", text: $s.mul, axis: .vertical)
.font(.title3).padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
.foregroundStyle(Saek.geom)
.accessibilityLabel("물어볼 말. 안 써도 됩니다. 받아쓰기로 말하셔도 됩니다")
Danchu(s.mureumJung ? "보내는 중" : "같은 사진으로 이어 묻기") { s.ieoMutgi() }
.disabled(s.majimak == nil)

Meori(geul: "해설")
Text(s.haeseol)
.font(.title3).foregroundStyle(.white)
.frame(maxWidth: .infinity, alignment: .leading)
.padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Saek.nam))
.accessibilityFocused($haeseolChokjeom)
.accessibilityAddTraits(.isButton)
.accessibilityHint("두 번 누르면 새로 한 장 찍어 해설을 받습니다")
.onTapGesture { s.jjikgoBonaegi(jadongRo: false) }
Toggle("해설이 오면 말소리로 읽기", isOn: $s.soriRo)
.font(.title3.weight(.bold)).foregroundStyle(.white).tint(Saek.norang)
Danchu("해설 다시 듣기") { s.dasiDeutgi() }
Danchu("찍은 사진 보기") { s.sajinBogi = s.majimak }
.disabled(s.majimak == nil)
}

Group {
Meori(geul: "해설 고칠 점")
TextField("빠진 것, 틀린 것을 적어 주십시오", text: $s.bojeongGeul, axis: .vertical)
.font(.title3).padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
.foregroundStyle(Saek.geom)
.accessibilityLabel("해설 고칠 점")
Danchu("고칠 점 보내기") { s.bojeongBonaegi() }

Danchu("지난 시험 불러오기") { s.jinanBulleogi() }
ForEach(s.jinan) { h in
VStack(alignment: .leading, spacing: 8) {
Text("\(h.ttae) · \(h.sanghwang)" + (h.mul.isEmpty ? "" : " · 물음: \(h.mul)"))
.font(.headline).foregroundStyle(Saek.norang)
Text(h.haeseol ? h.geul : "아직 해설이 없습니다.").font(.body).foregroundStyle(.white)
if !h.bojeong.isEmpty { Text("고칠 점: " + h.bojeong).font(.body).foregroundStyle(.white) }
Danchu("이 사진 보기") { s.sajinBogi = h.id }
Danchu("이 시험 다시 고르기") { s.jinanGoreugi(h) }
}
.padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Saek.nam))
}
}
} else {
HaeseolBimil()
}
}

if s.kameraMakhim || s.maikMakhim {
Danchu("설정 열기 (카메라·마이크·음성 인식 허용)", norang: true) { s.seoljeongYeolgi() }
}
if !s.allimGeul.isEmpty {
Text(s.allimGeul).font(.body).foregroundStyle(Saek.norang)
.frame(maxWidth: .infinity, alignment: .leading)
}
Danchu("도움말") { doumal = true }
Text((Sangtae.KIT ? "AI 안경 " : "AI 안경 시험 ") + "\(Pan.PAN) (\(Pan.BILD))").font(.footnote).foregroundStyle(.white.opacity(0.8))
}
.padding(16)
}
}
.background(Saek.bada.ignoresSafeArea())
.onAppear { if !s.bimilOK { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { bimilChokjeom = true } } }
.onChange(of: s.haeseolChokjeom) { v in if v { haeseolChokjeom = true; s.haeseolChokjeom = false } }
.sheet(isPresented: Binding(get: { s.sajinBogi != nil }, set: { if !$0 { s.sajinBogi = nil } })) {
SajinBogi(id: s.sajinBogi ?? "", k: s.K)
}
.sheet(isPresented: $doumal) { Doumal() }
.alert("\(jiulEolgul?.ireum ?? "") 님 얼굴을 지울까요?", isPresented: Binding(get: { jiulEolgul != nil }, set: { if !$0 { jiulEolgul = nil } })) {
Button("지우기", role: .destructive) { if let e = jiulEolgul { s.eolgulJiugi(e) }; jiulEolgul = nil }
Button("그대로 두기", role: .cancel) { jiulEolgul = nil }
}
}

/// 0.3.0 찾을 글자 칸 — 「105호」처럼 넣으면 길눈과 같은 셈으로 찾음(호수는 B105호·105 꼴도 함께)
private func nunChatgi() {
let t = chatGeul.trimmingCharacters(in: .whitespacesAndNewlines)
guard !t.isEmpty else { s.allim("찾을 글자를 먼저 넣어 주십시오."); return }
let z = t.replacingOccurrences(of: " ", with: "")
if let r = NunSem.chatneunMal(z + "찾"), !r.1.isEmpty { s.nunKyeogi(.geulChatgi, chatneun: r) }
else { s.nunKyeogi(.geulChatgi, chatneun: (t, [t])) }
}
}

/// 길눈 안 — 사진을 서버로 보내 받는 해설은 시험 비밀번호를 넣은 분만
struct HaeseolBimil: View {
@ObservedObject var s = Sangtae.shared
@State private var bimil = ""
var body: some View {
VStack(spacing: 12) {
Meori(geul: "현장영상해설 받기 (시험 중)")
Text("찍은 사진을 서버로 보내 해설을 받는 기능은 아직 시험 중이라 비밀번호가 있는 분만 쓰십니다. 다른 기능은 비밀번호 없이 모두 쓰실 수 있습니다.")
.font(.body).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
SecureField("시험 비밀번호 숫자 4자리", text: $bimil)
.keyboardType(.numberPad).font(.title3).padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.white)).foregroundStyle(Saek.geom)
Danchu("해설 시험 들어가기") { s.bimilNeoki(bimil); bimil = "" }
}
}
}

/// 찍은 사진 보기 — 함께 보는 현장영상해설사가 해설과 사진을 견주도록. 사진첩에 저장할 수 있음
struct SajinBogi: View {
let id: String
let k: String
@Environment(\.dismiss) private var dismiss
@State private var geurim: UIImage?
@State private var allim = "사진을 불러오는 중입니다."

var body: some View {
ScrollView {
VStack(spacing: 14) {
Danchu("닫기", norang: true) { dismiss() }
if let g = geurim {
Image(uiImage: g).resizable().scaledToFit()
.accessibilityLabel("찍은 사진")
Danchu("사진첩에 저장") {
UIImageWriteToSavedPhotosAlbum(g, nil, nil, nil)
allim = "사진첩에 저장했습니다."
UIAccessibility.post(notification: .announcement, argument: allim)
}
}
Text(allim).foregroundStyle(Saek.norang)
}
.padding(16)
}
.background(Saek.bada.ignoresSafeArea())
.onAppear {
URLSession.shared.dataTask(with: Seobeo.sajinJuso(k, id)) { d, _, _ in
let g = d.flatMap { UIImage(data: $0) }
DispatchQueue.main.async {
geurim = g
allim = g == nil ? "사진을 불러오지 못했습니다." : ""
}
}.resume()
}
}
}
