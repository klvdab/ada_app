// AI 안경 시험 아이폰 — 하는 일 모음 (0.2.0판, 빌드 261209-AG2, 새방클, 이사장님 승인 2026-12-08 「승인」 · 0.2.0 승인 2026-12-09 「1」)
// 0.2.0: 보는 대로 읽기(Bogi) 켜기·끄기, 상황 저절로 가리기(Jaewon), 폰 살림 지키기(열·전화·메모리), 말 명령 바꿈(읽어·읽어줘·보여줘·알려줘)
// 웹 시험 화면 1.3.4의 기능을 하나도 빼지 않고 옮김:
// 비밀번호(숫자 4자리, 폰이 기억) · 찍고 해설 받기 · 걸으며 저절로 찍기(30초, 화면 꺼짐 막기) · 말로 찍기(여섯 마디)
// 찍힐 때 「땡」 · 해설 기다리기(3초마다, 20분까지, 오면 띠링과 함께 읽음) · 같은 사진으로 이어 묻기 · 다음(더 자세히)
// 다시 듣기 · 찍은 사진 보기 · 고칠 점 보내기 · 지난 시험 불러오기
// 앱에서 더한 것(즉시 겹): 글자 바로 읽기, 사람 알림 — 서버 없이 폰 안에서.
// 0.2.0(261208-AG2, 대클): 아는 얼굴 — 허락받은 분의 얼굴을 등록해 두고 사람 알림 때 이름으로 알려 드림(폰 안에만 둠).
import SwiftUI
import UIKit
import AVFoundation
import Speech

final class Sangtae: ObservableObject {
static let shared = Sangtae()

@Published var bimilOK = false
#if AIGR_KIT
static let KIT = true
#else
static let KIT = false
#endif
/// 길눈 안에서는 비밀번호 없이 폰 안 기능을 씀. 서버 해설은 bimilOK 일 때만
var sseulSu: Bool { Sangtae.KIT || bimilOK }
/// 길눈에서 이 화면을 여심 — 카메라를 켜고, 말로 시키신 일이 있으면 바로
func gilnunSijak() {
cheoeum()
kameraJunbi()
#if AIGR_KIT
let il = AngyeongMyeong.cheotIl; AngyeongMyeong.cheotIl = nil
DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
switch il {
case "chaek": self.chaekBakkugi(true)
case "bogi": if !self.bogiKyeojim { self.bogiBakkugi(true) }
default: break
}
}
#endif
}
/// 화면을 떠나심 — 켜 둔 것을 모두 끄고 카메라와 마이크를 길눈에 돌려줌
func gilnunKkeut() {
if bogiKyeojim { bogiBakkugi(false, malHagi: false) }
geulKyeojim = false; Jeukssi.shared.geulKyeojim = false
saramKyeojim = false; Jeukssi.shared.saramKyeojim = false
if KameraNun.shared.il != nil { KameraNun.shared.kkeugi(malHagi: false) }
if jadong { jadong = false; jadongT?.invalidate(); jadongT = nil }
gidarim?.invalidate(); gidarim = nil
if malKyeojim { MalDeutgi.shared.kkeugi(); malKyeojim = false }
jaewonMatchugi(); hwamyeonKkeumMakgi()
Kamera.shared.kkeugi()
#if AIGR_KIT
AngyeongMyeong.maikBilrigi?(false)
#endif
}
@Published var allimGeul = ""
@Published var haeseol = "아직 해설이 없습니다."
@Published var majimak: String? = nil
@Published var sanghwang = "멈춰 서서" { didSet { Bogi.shared.sanghwang = sanghwang } }
/// 0.2.0: 상황을 폰 흔들림으로 저절로 가림(처음 켜짐). 끄면 손으로 고른 상황을 씀
@Published var sanghwangJadong = UserDefaults.standard.object(forKey: "aigrSanghwangJadong") as? Bool ?? true {
didSet { UserDefaults.standard.set(sanghwangJadong, forKey: "aigrSanghwangJadong"); if sanghwangJadong { sanghwang = Jaewon.shared.sanghwang } }
}
@Published var bogiKyeojim = false
@Published var bogiGeul = ""
@Published var mul = ""
@Published var bonaeneunJung = false
@Published var mureumJung = false
@Published var jadong = false
@Published var malKyeojim = false
@Published var geulKyeojim = false
@Published var saramKyeojim = false
@Published var soriRo = !UIAccessibility.isVoiceOverRunning
@Published var bojeongGeul = ""
@Published var jinan: [JinanHang] = []
@Published var sajinBogi: String? = nil
@Published var kameraMakhim = false
@Published var maikMakhim = false
@Published var haeseolChokjeom = false
@Published var eolgulIreum = ""
@Published var eolgulHeorak = false
@Published var deungrokJung = false
@Published var aneunEolgul: [AneunEolgul] = Eolgul.shared.mokrok
/// 0.3.0 카메라 눈 — 지금 하는 일 이름(없으면 빈칸)
@Published var nunIl = ""
// 0.4.0 메타 안경 — 안경 카메라로 보는 중인지와 마지막 안경 알림
@Published var angyeongKyeojim = false
@Published var angyeongGeul = ""
/// 0.4.2 안경으로 볼 때 작은 화면에 띄울 안경 장면(함께 보는 분용)
@Published var angyeongMiri: UIImage?
/// 0.4.2 책 읽기 모드 — 켜면 비친 글을 끝까지 읽고 다 읽은 뒤에 다음 글을, 끄면 즉시 읽기(새 글을 바로)
@Published var chaekMode = UserDefaults.standard.bool(forKey: "aigr_chaek") {
didSet { UserDefaults.standard.set(chaekMode, forKey: "aigr_chaek"); Jeukssi.shared.chaekMode = chaekMode }
}
/// 0.4.2 카메라 보는 넓이(0.5배·1배·2배)
@Published var neolbi: Kamera.Neolbi = Kamera.shared.neolbi
/// 안경 때문에 보는 대로 읽기를 저절로 켰음
private var angyeongBogiKyeom = false
@Published var nunMalSori = KameraNun.shared.malSori { didSet { KameraNun.shared.malSori = nunMalSori } }
@Published var bitNopnaji = KameraNun.shared.nopnaji { didSet { KameraNun.shared.nopnaji = bitNopnaji } }

private(set) var K: String = UserDefaults.standard.string(forKey: "aigrK") ?? ""
private var gidarim: Timer?
private var jadongT: Timer?
private var jamsiMeomchum = false

init() {
Jeukssi.shared.malhae = { [weak self] t in self?.jeukssiMal(t) }
Jeukssi.shared.chaekMode = UserDefaults.standard.bool(forKey: "aigr_chaek")
Kamera.shared.jangmyeonBatgi = { pb, bh in Jeukssi.shared.jangmyeon(pb, bh); Bogi.shared.jangmyeon(pb, bh) }
Kamera.shared.angyeongMiriBatgi = { [weak self] im in
guard let self = self, Kamera.shared.angyeongJung else { return }
self.angyeongMiri = im
}
Bogi.shared.malhae = { [weak self] t in self?.bogiMal(t) }
Jaewon.shared.sanghwangBakkwim = { [weak self] sh in
guard let self = self, self.sanghwangJadong else { return }
self.sanghwang = sh
Girok.shared.namgi("sanghwang_jadong", ["sh": sh])
}
Jaewon.shared.meomchum = { [weak self] meom, mal in self?.jamsiMeomchugi(meom, mal) }
NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
// 아이폰은 화면이 잠기거나 앱이 뒤로 가면 카메라를 쓸 수 없음 — 보는 대로 읽기를 쉬고, 돌아오면 이어서
guard let self = self, self.bogiKyeojim else { return }
Bogi.shared.kkeugi()
Girok.shared.namgi("bogi_dwiro")
}
NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
guard let self = self, self.bogiKyeojim, !self.jamsiMeomchum else { return }
self.kameraJunbi()
Bogi.shared.K = self.K
Bogi.shared.kyeogi()
Girok.shared.namgi("bogi_dorawa")
}
MalDeutgi.shared.batgi = { [weak self] m in self?.myeongryeong(m) }
KameraNun.shared.malhae = { [weak self] t, kkeun in self?.nunMal(t, kkeun) }
KameraNun.shared.bakkwim = { [weak self] i, _ in
guard let self = self else { return }
self.nunIl = i?.ireum ?? ""
self.hwamyeonKkeumMakgi()
self.jaewonMatchugi()
}
MalDeutgi.shared.mot = { [weak self] t in
self?.malKyeojim = false
self?.allim(t)
}
NotificationCenter.default.addObserver(forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main) { _ in
Jeukssi.shared.banghyang = Kamera.banghyang()
}
}

// MARK: 0.4.0 메타 안경(진짜 안경 또는 모의 안경)

func angyeongKyeogi(moui: Bool) {
Task { @MainActor in
let m = MetaAngyeong.shared
m.bakkwim = { [weak self] t in
guard let self = self else { return }
let jeon = self.angyeongKyeojim
self.angyeongKyeojim = m.boneunJung
if !m.boneunJung { self.angyeongMiri = nil }   // 0.4.2 끊으면 작은 화면을 폰 카메라로
var mal = t
// 261213 새방클: 안경 첫 장면이 들어오면 보는 대로 읽기를 저절로 켬(카메라 눈을 쓰는 중이면 그대로 둠)
if !jeon && m.boneunJung && !self.bogiKyeojim && KameraNun.shared.il == nil && self.bimilOK {
self.angyeongBogiKyeom = true
self.bogiBakkugi(true, malHagi: false)
mal += " 보는 대로 읽기를 켰습니다. 안경이 향한 곳에서 바뀐 것을 저절로 읽어 드립니다."
}
// 끊으면 안경 때문에 켰던 보는 대로 읽기만 끔(미리 켜 두셨던 것은 그대로)
if jeon && !m.boneunJung && self.angyeongBogiKyeom {
self.angyeongBogiKyeom = false
if self.bogiKyeojim { self.bogiBakkugi(false, malHagi: false) }
}
if !mal.isEmpty { self.angyeongGeul = mal; self.allim(mal) }
}
m.jjikgiDanchu = { [weak self] in self?.jjikgoBonaegi(jadongRo: false) }
m.kameraMot = { [weak self] in self?.kameraMakhim = Kamera.heorakSangtae != .authorized }
m.kyeogi(moui: moui)
}
}

func angyeongKkeugi() {
Task { @MainActor in MetaAngyeong.shared.kkeugi(); self.angyeongKyeojim = false; self.angyeongMiri = nil }
}

/// 0.4.2 책 읽기 모드와 즉시 읽기 모드 — 이사장님 261214 0:40 「책을 읽는 모드와 즉시 읽는 모드를 달리 두면」
func chaekBakkugi(_ on: Bool) {
chaekMode = on
Girok.shared.namgi("chaek_mode", ["on": on])
if on {
let kyeom = !geulKyeojim && !bogiKyeojim
if kyeom { geulBakkugi(true) }
allim("책 읽기 모드를 켰습니다. 비친 글을 끝까지 읽고, 다 읽은 뒤에 다음 글을 읽습니다. 같은 쪽은 되풀이하지 않습니다." + (kyeom ? " 글자 바로 읽기도 켰습니다." : ""))
} else {
allim("즉시 읽기로 돌아왔습니다. 새 글이 비치면 하던 말을 끊고 바로 읽습니다.")
}
}

/// 0.4.2 카메라 보는 넓이 바꾸기 — 이사장님 261214 「카메라 각도를 좀 넓히거나 조절할 수 있으면」
func neolbiBakkugi(_ n: Kamera.Neolbi) {
if n == .neolge && !Kamera.shared.chogwanggak {
allim("이 폰에는 초광각 카메라가 없어 넓게 볼 수 없습니다. 보통으로 둡니다.")
neolbi = Kamera.shared.neolbi
return
}
Kamera.shared.neolbi = n
neolbi = n
Girok.shared.namgi("neolbi_bakkum", ["bae": Double(n.bae)])
var mal = "카메라를 " + n.ireum + "로 봅니다."
if n == .neolge { mal += " 더 넓게 보는 대신 작은 글자는 덜 읽힐 수 있습니다." }
if n == .gakkapge { mal += " 멀리 있는 글자는 잘 읽히지만 보이는 넓이가 좁아집니다." }
if Kamera.shared.angyeongJung { mal += " 지금은 안경 카메라로 보는 중이라 폰 카메라로 돌아오면 이 넓이로 봅니다." }
allim(mal)
}

func allim(_ t: String) {
allimGeul = t
Sori.shared.allim(t)
}

// MARK: 비밀번호

func cheoeum() {
guard !K.isEmpty else { return }
Seobeo.jeom(K) { ok in
if ok { self.bimilOK = true; self.kameraJunbi() } else { self.K = ""; UserDefaults.standard.removeObject(forKey: "aigrK") }
}
}

func bimilNeoki(_ beonho: String) {
let b = beonho.filter { $0.isNumber }
guard b.count == 4 else { allim("숫자 4자리를 넣어 주십시오."); return }
Seobeo.jeom(b) { ok in
if ok {
self.K = b
UserDefaults.standard.set(b, forKey: "aigrK")
self.bimilOK = true
self.allim("들어왔습니다. 찍고 해설 받기 단추를 누르거나, 말로 찍기를 켜 주십시오.")
Girok.shared.namgi("bimil_ok")
self.kameraJunbi()
} else {
self.allim("비밀번호가 맞지 않습니다. 다시 넣어 주십시오.")
Girok.shared.namgi("bimil_teullim")
}
}
}

// MARK: 카메라

func kameraJunbi() {
Kamera.shared.kyeogi { ok in
self.kameraMakhim = !ok && Kamera.heorakSangtae != .authorized
if !ok { Girok.shared.namgi("kamera_mot", ["heorak": Kamera.heorakSangtae.rawValue]) }
}
}

// MARK: 찍기

func jjikgoBonaegi(jadongRo: Bool) {
guard bimilOK else { allim("시험 비밀번호를 먼저 넣어 주십시오."); return }
if bonaeneunJung { if !jadongRo { allim("앞 사진을 보내는 중입니다.") }; return }
if !jadongRo { allimGeul = "카메라를 준비하는 중입니다." }
if KameraNun.shared.kameraHonja { KameraNun.shared.kkeugi(malHagi: false) } // 0.3.0 문 찾기가 쓰던 카메라를 돌려받음 // 말소리로 떠들지 않음(땡과 해설만)
Kamera.shared.kyeogi { ok in
guard ok else {
self.kameraMakhim = Kamera.heorakSangtae != .authorized
self.motJjigeum(jadongRo, "카메라를 열지 못했습니다. 아래 「설정 열기」 단추로 카메라를 허용해 주십시오.")
return
}
Kamera.shared.junbiGidarim { jun in
guard jun else { self.motJjigeum(jadongRo, "카메라 화면이 준비되지 않았습니다. 한 번 더 해 주십시오."); return }
Kamera.shared.jjikgi { d in
guard let d = d else { self.motJjigeum(jadongRo, "찍지 못했습니다. 한 번 더 해 주십시오."); return }
self.bonaegi(d, jadongRo: jadongRo)
}
}
}
}

private func motJjigeum(_ jadongRo: Bool, _ t: String) {
Girok.shared.namgi("jjikgi_mot", ["jadong": jadongRo])
if jadongRo { jadongKkeugi("찍지 못해 저절로 찍기를 멈췄습니다. " + t) } else { allim(t) }
}

private func bonaegi(_ d: Data, jadongRo: Bool) {
Sori.shared.jan()
bonaeneunJung = true
if !jadongRo {
// 보이스오버에만 짧게 알림(말소리로는 땡이 알려 드림) — 저절로 찍을 때는 떠들지 않음
allimGeul = "사진을 보내는 중입니다."
if UIAccessibility.isVoiceOverRunning { Sori.shared.allim("사진을 보내는 중입니다.") }
}
Seobeo.ollim(K, sajin: d, mul: mul, sanghwang: sanghwang) { id, err in
self.bonaeneunJung = false
guard let id = id else {
self.allim("보내지 못했습니다. " + (err ?? ""))
Girok.shared.namgi("ollim_mot")
return
}
Girok.shared.namgi("ollim", ["jadong": jadongRo, "sanghwang": self.sanghwang])
self.majimak = id
self.mul = ""
if !jadongRo { self.allimGeul = "보냈습니다. 해설을 기다립니다." }
self.gidarigi(id)
}
}

// MARK: 해설 기다리기 — 3초마다, 20분까지

func gidarigi(_ id: String) {
gidarim?.invalidate()
let sijak = Date()
gidarim = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] t in
guard let self = self else { t.invalidate(); return }
if Date().timeIntervalSince(sijak) > 20 * 60 {
t.invalidate(); self.gidarim = nil
self.allim("20분 동안 해설이 오지 않아 기다리기를 멈췄습니다. 대화창에서 클을 불러 주십시오.")
return
}
Seobeo.dap(self.K, id: id) { itda, geul in
guard itda, self.gidarim != nil else { return }
self.gidarim?.invalidate(); self.gidarim = nil
self.haeseol = geul
Sori.shared.tiring()
Girok.shared.namgi("haeseol_om")
self.allimGeul = "해설이 왔습니다."
if self.soriRo {
DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { Sori.shared.malhagi(geul, jong: .haeseol) }
} else {
MalDeutgi.shared.mukgi(chogi: 2 + Double(geul.count) * 0.15)
UIAccessibility.post(notification: .announcement, argument: "해설이 왔습니다.")
DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { self.haeseolChokjeom = true }
}
}
}
}

var gidarineunJung: Bool { gidarim != nil }

// MARK: 이어 묻기·다음

func ieoMutgi(_ mal: String? = nil) {
guard let bon = majimak else { allim("먼저 찍어 주십시오."); return }
let m = (mal ?? mul).trimmingCharacters(in: .whitespacesAndNewlines)
guard !m.isEmpty else { allim("물어볼 말 칸에 물어볼 것을 먼저 넣어 주십시오."); return }
if mureumJung { allim("앞 물음을 보내는 중입니다."); return }
mureumJung = true
allimGeul = "물음을 보내는 중입니다."
Seobeo.mureum(K, bon: bon, mul: m, sanghwang: sanghwang) { id, err in
self.mureumJung = false
guard let id = id else { self.allim("보내지 못했습니다. " + (err ?? "")); return }
Girok.shared.namgi("mureum", ["daeum": mal != nil])
self.mul = ""
self.allim("물음을 보냈습니다. 해설을 기다립니다.")
self.gidarigi(id)
}
}

func dasiDeutgi() {
// 0.3.0 카메라 눈을 켜 두었으면 카메라 눈이 마지막으로 알린 것을
if KameraNun.shared.il != nil { KameraNun.shared.dasiDeutgi(); return }
if haeseol == "아직 해설이 없습니다." { allim("아직 해설이 없습니다."); return }
Sori.shared.malhagi(haeseol, jong: .haeseol)
}

// MARK: 걸으며 저절로 찍기 — 30초마다

func jadongKyeogi() {
guard bimilOK else { allim("시험 비밀번호를 먼저 넣어 주십시오."); return }
if KameraNun.shared.kameraHonja { KameraNun.shared.kkeugi(malHagi: false) } // 0.3.0 문 찾기는 카메라를 혼자 씀
jadong = true
sanghwang = "걸어가는 중"
UIApplication.shared.isIdleTimerDisabled = true
Girok.shared.namgi("jadong_kyeogi")
allim("걸으며 저절로 찍기를 켰습니다. 30초마다 찍어 보냅니다. 폰을 가슴 높이에 들고 걸어 주십시오.")
DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.jjikgoBonaegi(jadongRo: true) }
jadongT?.invalidate()
jadongT = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
guard let self = self, self.jadong, !self.bonaeneunJung else { return }
self.jjikgoBonaegi(jadongRo: true)
}
}

func jadongKkeugi(_ m: String? = nil) {
jadong = false
jadongT?.invalidate(); jadongT = nil
hwamyeonKkeumMakgi()
Girok.shared.namgi("jadong_kkeugi")
allim(m ?? "저절로 찍기를 멈췄습니다.")
}

// MARK: 말로 찍기

func malKyeogi() {
guard sseulSu else { allim("시험 비밀번호를 먼저 넣어 주십시오."); return }
MalDeutgi.heorak { ok in
guard ok else {
self.maikMakhim = true
self.allim("마이크나 음성 인식 허락이 꺼져 있어 말로 찍기를 쓸 수 없습니다. 아래 「설정 열기」 단추로 허용해 주십시오.")
Girok.shared.namgi("mal_heorak_eopseum")
return
}
self.maikMakhim = false
#if AIGR_KIT
AngyeongMyeong.maikBilrigi?(true)
#endif
guard MalDeutgi.shared.kyeogi() else {
self.allim("말 듣기를 켜지 못했습니다. 잠시 뒤 다시 눌러 주십시오.")
return
}
self.malKyeojim = true
Girok.shared.namgi("mal_kyeogi")
self.allim("말로 찍기를 켰습니다. 한 장 찍기는 읽어, 읽어줘, 보여줘, 알려줘 가운데 하나, 보는 대로 읽기는 읽기 시작과 읽기 그만, 걸으며 저절로 찍기는 찍기 시작과 찍기 그만, 더 자세히 듣기는 다음, 해설 다시 듣기는 다시 들려줘, 말로 찍기 끄기는 음성 끝입니다.")
}
}

func malKkeugi(_ m: String? = nil) {
MalDeutgi.shared.kkeugi()
#if AIGR_KIT
AngyeongMyeong.maikBilrigi?(false)
#endif
malKyeojim = false
Girok.shared.namgi("mal_kkeugi")
allim(m ?? "말로 찍기를 껐습니다.")
}

private func myeongryeong(_ m: Myeongryeong) {
switch m {
case .jjigeo: jjikgoBonaegi(jadongRo: false)
case .jadongSijak: if jadong { allim("이미 저절로 찍는 중입니다.") } else { jadongKyeogi() }
case .jadongGeuman: if jadong { jadongKkeugi() } else { allim("저절로 찍기가 켜져 있지 않습니다.") }
case .daeum: ieoMutgi("더 자세히 해설해 주세요")
case .dasiDeutgi: dasiDeutgi()
case .eumseongKkeut: malKkeugi()
case .bogiSijak: if bogiKyeojim { allim("이미 보는 대로 읽는 중입니다.") } else { bogiBakkugi(true) }
case .bogiGeuman: if bogiKyeojim { bogiBakkugi(false) } else { allim("보는 대로 읽기가 켜져 있지 않습니다.") }
case .nun(let i): nunKyeogi(i)
case .chatgi(let ir, let ks): nunKyeogi(.geulChatgi, chatneun: (ir, ks))
case .nunGeuman: nunKkeugi()
// 0.4.0 「길눈아」 부르기
case .bureum:
allim("네.")   // 0.4.1 길눈과 같은 대답
MalDeutgi.shared.bureumYeolgi()
case .jilmun(let q):
mul = q
allim("찍어서 여쭤 보겠습니다.")
jjikgoBonaegi(jadongRo: false)
case .chaek(let on): chaekBakkugi(on)   // 0.4.2
}
}

// MARK: 즉시 겹

func geulBakkugi(_ on: Bool) {
let ap = on ? nunBiugi() : ""
geulKyeojim = on
Jeukssi.shared.geulKyeojim = on && !jamsiMeomchum
jeukssiGongtong(on, on ? ap + "글자 바로 읽기를 켰습니다. 카메라에 글자가 비치면 바로 읽습니다." : "글자 바로 읽기를 껐습니다.", "geul")
}

func saramBakkugi(_ on: Bool) {
let ap = on ? nunBiugi() : ""
saramKyeojim = on
Jeukssi.shared.saramKyeojim = on && !jamsiMeomchum
jeukssiGongtong(on, on ? ap + "사람 알림을 켰습니다. 앞에 사람이 있으면 몇 시 방향, 몇 걸음인지 알려 드립니다." : "사람 알림을 껐습니다.", "saram")
}

private func jeukssiGongtong(_ on: Bool, _ mal: String, _ mwo: String) {
Girok.shared.namgi("jeukssi_" + mwo, ["on": on])
hwamyeonKkeumMakgi()
jaewonMatchugi()
Jeukssi.shared.banghyang = Kamera.banghyang()
if on { kameraJunbi() }
allim(mal)
}

private func jeukssiMal(_ t: String) {
// 해설을 읽는 중이면 끊지 않음(귀를 막지 않게) — 사람 알림만은 끼어듦(원칙 가1)
// 0.4.2 글자 바로 읽기 — 즉시 읽기는 청하신 해설만 지키고 하던 말을 끊고 바로, 책 읽기는 Jeukssi 가 앞 말이 끝난 뒤에만 보냄
if Jeukssi.shared.geulMalIm(t) {
if !Jeukssi.shared.chaekMode && Sori.shared.haeseolMalhaneunJung { return }
Bogi.shared.apNeoki(t)
Sori.shared.geulMal(t, chaek: Jeukssi.shared.chaekMode)
return
}
if Sori.shared.malhaneunJung && t != Jeukssi.shared.majimakSaramMal { return }   // 0.4.1 사람 알림 말은 「1시 방향 사람, 3걸음」 꼴이라 Jeukssi 가 낸 말인지로 가림
Bogi.shared.apNeoki(t) // 0.2.0: 즉시 겹이 말한 것을 서버가 또 말하지 않게
Sori.shared.allim(t)
}

// MARK: 아는 얼굴 — 등록·지우기

func eolgulDeunggi() {
let ireum = eolgulIreum.trimmingCharacters(in: .whitespacesAndNewlines)
guard !ireum.isEmpty else { allim("등록할 분 이름을 먼저 넣어 주십시오."); return }
guard eolgulHeorak else { allim("등록할 분께 얼굴 등록을 말씀드리고 허락을 받은 뒤, 「허락을 받았습니다」를 켜 주십시오."); return }
guard !deungrokJung else { return }
deungrokJung = true
Jeukssi.shared.banghyang = Kamera.banghyang()
UIApplication.shared.isIdleTimerDisabled = true
allim("\(ireum) 님 얼굴이 카메라 가운데 오게 폰을 들어 주십시오. 다섯 번 찍으면 끝납니다.")
Girok.shared.namgi("eolgul_deungrok_sijak")
var moeum: [[Float]] = []
let sijak = Date()
var majimakMal = Date()
Kamera.shared.kyeogi { ok in
guard ok else {
self.deungrokKkeut()
self.kameraMakhim = Kamera.heorakSangtae != .authorized
self.allim("카메라를 열지 못했습니다. 아래 「설정 열기」 단추로 카메라를 허용해 주십시오.")
return
}
Jeukssi.shared.deungrok = { [weak self] su, tj in
guard let self = self, self.deungrokJung else { return }
if let tj = tj {
moeum.append(tj)
Sori.shared.jan()
if moeum.count >= 5 {
Eolgul.shared.deunggi(ireum, moeum)
self.aneunEolgul = Eolgul.shared.mokrok
self.deungrokKkeut()
self.eolgulIreum = ""
self.eolgulHeorak = false
Girok.shared.namgi("eolgul_deungrok_ok", ["su": self.aneunEolgul.count])
self.allim("\(ireum) 님 얼굴을 등록했습니다. 사람 알림을 켜 두면 이분이 앞에 오실 때 이름으로 알려 드립니다.")
}
return
}
if Date().timeIntervalSince(sijak) > 20 {
self.deungrokKkeut()
Girok.shared.namgi("eolgul_deungrok_mot", ["moeum": moeum.count])
self.allim("20초 동안 얼굴을 다섯 번 찍지 못해 등록을 멈췄습니다. 밝은 곳에서 얼굴 정면을 한 번 더 비춰 주십시오.")
return
}
if Date().timeIntervalSince(majimakMal) > 4 {
majimakMal = Date()
Sori.shared.allim(su == 0 ? "얼굴이 잡히지 않습니다. 폰을 조금씩 움직여 주십시오." : "얼굴이 둘 이상입니다. 한 분만 비치게 해 주십시오.")
}
}
}
}

private func deungrokKkeut() {
Jeukssi.shared.deungrok = nil
deungrokJung = false
hwamyeonKkeumMakgi()
}

func eolgulJiugi(_ e: AneunEolgul) {
Eolgul.shared.jiugi(e.id)
aneunEolgul = Eolgul.shared.mokrok
Girok.shared.namgi("eolgul_jiugi")
allim("\(e.ireum) 님 얼굴을 지웠습니다.")
}

// MARK: 보는 대로 읽기 (0.2.0)

func bogiBakkugi(_ on: Bool, malHagi: Bool = true) {
guard sseulSu else { allim("시험 비밀번호를 먼저 넣어 주십시오."); return }
if malHagi { angyeongBogiKyeom = false }   // 손이나 말로 직접 켜고 끄시면 그 뜻대로 둠
bogiKyeojim = on
Girok.shared.namgi("bogi", ["on": on])
hwamyeonKkeumMakgi()
if on {
let ap = nunBiugi()
Jeukssi.shared.banghyang = Kamera.banghyang()
Bogi.shared.K = K
Bogi.shared.sanghwang = sanghwang
kameraJunbi()
if !jamsiMeomchum { Bogi.shared.kyeogi(); Jeukssi.shared.bogiHamkke = true } // 0.3.3 폰 안 글자 읽기·사람 알림을 함께
bogiGeul = ""
if malHagi { allim(ap + "보는 대로 읽기를 켰습니다. 카메라가 향한 곳에서 바뀐 것을 저절로 읽어 드립니다. 화면을 켠 채로 쓰십시오.") }
} else {
Bogi.shared.kkeugi()
Jeukssi.shared.bogiHamkke = false
if malHagi { allim("보는 대로 읽기를 껐습니다.") }
}
jaewonMatchugi()
}

private func bogiMal(_ t: String) {
bogiGeul = t
Sori.shared.bogiMal(t)
}

/// 카메라 일(보는 대로 읽기·즉시 겹)이 하나라도 켜져 있으면 폰 살림 지키기와 재기를 켬
private func jaewonMatchugi() {
if bogiKyeojim || geulKyeojim || saramKyeojim || !nunIl.isEmpty { Jaewon.shared.kyeogi() } else { Jaewon.shared.kkeugi() }
}

/// 켜 둔 카메라 일이 있으면 화면이 저절로 꺼지지 않게
private func hwamyeonKkeumMakgi() {
UIApplication.shared.isIdleTimerDisabled = jadong || geulKyeojim || saramKyeojim || bogiKyeojim || !nunIl.isEmpty
}

// MARK: 카메라 눈 (0.3.0, 길눈 카메라 눈 여덟 가지 — 한 번에 한 가지만)

/// 카메라 눈 켜기 — 보는 대로 읽기·글자 바로 읽기·사람 알림은 끄고(말이 겹치지 않게), 문 찾기면 저절로 찍기도 멈춤
func nunKyeogi(_ i: KameraIl, chatneun: (String, [String])? = nil) {
guard sseulSu else { allim("시험 비밀번호를 먼저 넣어 주십시오."); return }
var kkeun: [String] = []
if bogiKyeojim { bogiKyeojim = false; Bogi.shared.kkeugi(); Jeukssi.shared.bogiHamkke = false; kkeun.append("보는 대로 읽기") }
if geulKyeojim { geulKyeojim = false; Jeukssi.shared.geulKyeojim = false; kkeun.append("글자 바로 읽기") }
if saramKyeojim { saramKyeojim = false; Jeukssi.shared.saramKyeojim = false; kkeun.append("사람 알림") }
if (i == .mun || i == .teok) && jadong { jadong = false; jadongT?.invalidate(); jadongT = nil; kkeun.append("걸으며 저절로 찍기") }
if !kkeun.isEmpty {
Girok.shared.namgi("kameranun_hanaman", ["kkeum": kkeun.joined(separator: ",")])
allimGeul = "카메라 눈은 한 번에 한 가지만 합니다. " + kkeun.joined(separator: ", ") + "를 껐습니다."
}
if i != .mun && i != .teok {
if KameraNun.shared.kameraHonja { KameraNun.shared.kkeugi(malHagi: false) } // 문 찾기가 쓰던 카메라를 먼저 돌려받음
kameraJunbi()
}
Jeukssi.shared.banghyang = Kamera.banghyang()
if let c = chatneun { KameraNun.shared.chatgi(c.0, c.1) } else { KameraNun.shared.kyeogi(i) }
}

func nunKkeugi() {
if KameraNun.shared.il == nil { allim("켜져 있는 카메라 눈이 없습니다."); return }
KameraNun.shared.kkeugi()
}

/// 보는 대로 읽기·글자 바로 읽기·사람 알림을 켤 때 — 켜져 있던 카메라 눈을 끄고 그 이름을 돌려줌
private func nunBiugi() -> String {
guard let i = KameraNun.shared.il else { return "" }
KameraNun.shared.kkeugi(malHagi: false)
return i.ireum + "를 끄고 "
}

private func nunMal(_ t: String, _ kkeun: Bool) {
allimGeul = t
// 해설을 읽는 중이면 끊지 않음 — 찾았을 때·도착 같은 큰 알림만 끼어듦
if Sori.shared.malhaneunJung && !kkeun { return }
Sori.shared.allim(t)
}

/// 폰이 너무 뜨겁거나 통화 중이면 카메라 일을 잠시 멈추고, 풀리면 켜 두었던 대로 다시
private func jamsiMeomchugi(_ meom: Bool, _ mal: String) {
let jeonhwa = Jaewon.shared.tonghwaJung
let meomchwoya = jeonhwa || Jaewon.shared.ddeugeoum
guard meomchwoya != jamsiMeomchum else { if !mal.isEmpty { allimGeul = mal }; return }
jamsiMeomchum = meomchwoya
if meomchwoya {
Bogi.shared.kkeugi()
KameraNun.shared.kkeugi(malHagi: false) // 0.3.0 카메라 눈도 멈춤(풀려도 저절로 다시 켜지 않음 — 다시 말씀하시면 켬)
Jeukssi.shared.geulKyeojim = false
Jeukssi.shared.saramKyeojim = false
Jeukssi.shared.bogiHamkke = false
} else {
Jeukssi.shared.geulKyeojim = geulKyeojim
Jeukssi.shared.saramKyeojim = saramKyeojim
Jeukssi.shared.bogiHamkke = bogiKyeojim
if bogiKyeojim { Bogi.shared.K = K; Bogi.shared.kyeogi() }
}
// 통화 중에는 말하지 않음(화면 글로만) — 열 때문이면 알림
if !mal.isEmpty { if jeonhwa { allimGeul = mal } else { allim(mal) } }
}

// MARK: 고칠 점·지난 시험

func bojeongBonaegi() {
guard let id = majimak else { allim("먼저 찍어 주십시오."); return }
let g = bojeongGeul.trimmingCharacters(in: .whitespacesAndNewlines)
guard !g.isEmpty else { allim("고칠 점 칸에 먼저 적어 주십시오."); return }
Seobeo.bojeong(K, id: id, geul: g) { ok in
if ok { self.bojeongGeul = ""; self.allim("고칠 점을 보냈습니다. 클이 다음 해설 전에 읽습니다.") } else { self.allim("보내지 못했습니다.") }
}
}

func jinanBulleogi() {
allimGeul = "불러오는 중입니다."
Seobeo.mokrok(K) { L in
guard let L = L else { self.allim("불러오지 못했습니다."); return }
self.jinan = L
self.allim("지난 시험 \(L.count)개를 불러왔습니다.")
}
}

func jinanGoreugi(_ h: JinanHang) {
majimak = h.bon.isEmpty ? h.id : h.bon
if h.haeseol { haeseol = h.geul }
allim("이 시험을 골랐습니다. 이어 묻기와 고칠 점은 이 사진으로 갑니다.")
}

func seoljeongYeolgi() {
if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
}
}
