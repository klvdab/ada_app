// AI 안경 시험 아이폰 — 말로 찍기(말 명령 듣기) (0.2.0판, 빌드 261209-AG2, 새방클)
// 0.2.0(웹 1.5.0·1.5.1과 맞춤, 이사장님 말씀 2026-12-09): 「찍어」라고 외치면 옆 사람이 놀라므로 한 장 찍기는
// 「읽어」·「읽어줘」·「보여줘」·「알려줘」 — 대화 중 섞인 말로 잘못 찍히지 않게 짧은 말(7자 이하)의 끝에 올 때만.
// 보는 대로 읽기 켜기 「읽기 시작」 또는 「보는 대로」, 끄기 「읽기 그만」을 더함. 「다시 읽어줘」는 해설 다시 읽기.
// 웹 시험 화면 1.3.4와 같은 여섯 마디(이사장님 말씀 2026-12-08):
// 찍어(한 장) · 찍기 시작(저절로 찍기 켜기) · 찍기 그만(저절로 찍기 멈춤) · 다음 또는 자세히(더 자세히 해설해 달라고 보냄)
// 다시 들려줘(해설 다시 읽기) · 음성 끝(말로 찍기 끄기)
// 폰이 안내·해설을 읽는 동안에는 듣지 않음(해설 속 말을 명령으로 잘못 알아듣지 않게). 그동안 들린 말은 버림.
// 받아쓰기는 폰 안에서(on-device)가 되면 폰 안에서. 1분 가까이 되면 스스로 새로 시작(받아쓰기의 시간 한도).
import AVFoundation
import Speech

enum Myeongryeong {
case jjigeo, jadongSijak, jadongGeuman, daeum, dasiDeutgi, eumseongKkeut, bogiSijak, bogiGeuman
// 0.3.0 카메라 눈(길눈과 같은 말) — 켜기·찾는 글자·그만
case nun(KameraIl), chatgi(String, [String]), nunGeuman
// 0.4.0 「길눈아」 부르기 — 부르면 대답하고, 이어 한 말이 명령이 아니면 물음으로 찍어 보냄
case bureum, jilmun(String)
// 0.4.2 책 읽기 모드 켜기(참)·즉시 읽기로(거짓)
case chaek(Bool)
}

final class MalDeutgi {
static let shared = MalDeutgi()

private let rec = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
private var engine = AVAudioEngine()
private var req: SFSpeechAudioBufferRecognitionRequest?
private var task: SFSpeechRecognitionTask?
private var beon = 0
private var chuli = 0 // 이번 받아쓰기에서 이미 살펴본 글자 수
private var mukT = Date.distantPast
private var saeroTimer: Timer?
private(set) var kyeojim = false
/// 0.4.0 「길눈아」로 부른 뒤 물음을 받는 때(이때까지)
private var yeollimT = Date.distantPast
private var jilmunTimer: Timer?
private var jilmunGeul = ""
/// 대답(「네」, 0.4.1부터 길눈과 같음)을 마친 뒤부터 10초 동안 물음을 받음
func bureumYeolgi() { yeollimT = Date().addingTimeInterval(10) }
var batgi: ((Myeongryeong) -> Void)?
var mot: ((String) -> Void)?

static func heorak(_ f: @escaping (Bool) -> Void) {
SFSpeechRecognizer.requestAuthorization { s in
let ok1 = (s == .authorized)
AVAudioSession.sharedInstance().requestRecordPermission { ok2 in
DispatchQueue.main.async { f(ok1 && ok2) }
}
}
}

/// 폰이 말하는 동안 듣지 않기 — 지금부터 chogi 초
func mukgi(chogi: Double) {
let t = Date().addingTimeInterval(chogi)
if t > mukT { mukT = t }
}

func kyeogi() -> Bool {
guard let r = rec, r.isAvailable else { return false }
kyeojim = true
return sijak()
}

func kkeugi() {
kyeojim = false
saeroTimer?.invalidate(); saeroTimer = nil
beon += 1
task?.cancel(); task = nil
req?.endAudio(); req = nil
if engine.isRunning { engine.stop() }
engine.inputNode.removeTap(onBus: 0)
}

private func sijak() -> Bool {
guard kyeojim, let r = rec else { return false }
task?.cancel(); task = nil
req?.endAudio()
if engine.isRunning { engine.stop() }
engine.inputNode.removeTap(onBus: 0)
guard Sori.shared.jariYeolgi() else { return false }
var inp = engine.inputNode
var fmt = inp.outputFormat(forBus: 0)
if fmt.sampleRate <= 0 || fmt.channelCount == 0 {
// 마이크 길이 비어 있으면 엔진을 새로 만들어 한 번 더(길눈 2.64.0에서 겪은 일)
engine = AVAudioEngine()
inp = engine.inputNode
fmt = inp.inputFormat(forBus: 0)
}
guard fmt.sampleRate > 0, fmt.channelCount > 0 else {
Girok.shared.namgi("maldeutgi_mot", ["kkadak": "maik_eopseum"])
return false
}
let q = SFSpeechAudioBufferRecognitionRequest()
q.shouldReportPartialResults = true
if r.supportsOnDeviceRecognition { q.requiresOnDeviceRecognition = true }
q.contextualStrings = ["길눈아", "하이 길눈", "헤이 길눈", "읽어", "읽어줘", "보여줘", "알려줘", "읽기 시작", "보는 대로", "읽기 그만", "책 읽기 모드", "책 읽기 꺼", "즉시 읽기", "찍기 시작", "찍기 그만", "다음", "자세히", "다시 들려줘", "음성 끝", "찾아 줘", "문 찾아 줘", "가리키는 거 읽어 줘", "지폐 알려 줘", "얼마짜리야", "무슨 색이야", "색깔 알려 줘", "빛 알려 줘", "밝은 쪽 찾아 줘", "불 켜져 있어", "바코드 읽어 줘", "QR 찾아 줘", "이게 뭐야", "한마디 설명", "발 앞 알려 줘", "계단 알려 줘", "그만", "카메라 그만"]
req = q
inp.installTap(onBus: 0, bufferSize: 1024, format: fmt) { [weak q] buf, _ in q?.append(buf) }
engine.prepare()
do { try engine.start() } catch {
inp.removeTap(onBus: 0)
Girok.shared.namgi("maldeutgi_mot", ["kkadak": "engine", "code": (error as NSError).code])
return false
}
beon += 1
let b0 = beon
chuli = 0
task = r.recognitionTask(with: q) { [weak self] res, err in
let t = res?.bestTranscription.formattedString ?? ""
let kkeut = (res?.isFinal ?? false) || err != nil
DispatchQueue.main.async { self?.gyeolgwa(b0, t, kkeut) }
}
// 받아쓰기는 1분 한도가 있어 50초마다 새로
saeroTimer?.invalidate()
saeroTimer = Timer.scheduledTimer(withTimeInterval: 50, repeats: false) { [weak self] _ in
guard let self = self, self.kyeojim, b0 == self.beon else { return }
_ = self.sijak()
}
return true
}

private func gyeolgwa(_ b0: Int, _ t: String, _ kkeut: Bool) {
guard b0 == beon, kyeojim else { return }
let modu = t.replacingOccurrences(of: " ", with: "")
if modu.count > chuli {
let sae = String(modu.dropFirst(chuli))
if Date() < mukT || Sori.shared.malhaneunJung {
chuli = modu.count // 폰이 말하는 동안 들린 말은 버림
} else if let m = MalDeutgi.al(sae) {
chuli = modu.count
jilmunTimer?.invalidate(); jilmunGeul = ""
if case .bureum = m {} else { yeollimT = .distantPast }
Girok.shared.namgi("mal_myeongryeong", ["m": "\(m)"])
batgi?(m)
} else if Date() < yeollimT || MalDeutgi.bureumItda(sae) {
// 0.4.0 부른 뒤 한 말(또는 「길눈아 앞에 뭐 있어」처럼 한숨에 한 말) — 말이 1.3초 멈추면 물음으로 보냄
if Date() >= yeollimT { yeollimT = Date().addingTimeInterval(10) }
var jeon = t
for ireum in MalDeutgi.ttuiunIreum {
if let r = jeon.range(of: ireum, options: .backwards) { jeon = String(jeon[r.upperBound...]); break }
}
jeon = jeon.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
jilmunGeul = jeon
jilmunTimer?.invalidate()
if !jeon.isEmpty {
jilmunTimer = Timer.scheduledTimer(withTimeInterval: 1.3, repeats: false) { [weak self] _ in
guard let self = self, b0 == self.beon else { return }
self.chuli = modu.count
self.jilmunBonaegi()
}
}
}
}
if kkeut {
// 받아쓰기가 끝나 새로 시작하기 전에, 받던 물음이 있으면 바로 보냄
if jilmunTimer?.isValid == true { jilmunTimer?.invalidate(); jilmunBonaegi() }
DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
guard let self = self, self.kyeojim, b0 == self.beon else { return }
if !self.sijak() { self.mot?("말 듣기가 멈췄습니다. 말로 찍기를 다시 켜 주십시오."); self.kkeugi() }
}
}
}

/// 0.3.0 카메라 눈 말 — 길눈 말로 하기(2.13.0~2.128.0)와 같은 말을 알아들음
static func nunMal(_ s: String) -> Myeongryeong? {
let l = s.lowercased()
// 끄기 — 「그만」「카메라 그만」「찾기 그만」「카메라 꺼」(읽기 그만·찍기 그만은 앞에서 따로)
if s == "그만" || s == "그만해" || s.contains("찾기그만") || s.contains("카메라그만") || s.contains("카메라꺼") || s.contains("카메라눈그만") || s.contains("카메라눈꺼") { return .nunGeuman }
if s.contains("가리키") || s.contains("가리킨") { return .nun(.gariki) }
if l.contains("qr") || s.contains("큐알") || s.contains("큐아르") { return .nun(.qr) }
if s.contains("불켜") || s.contains("불꺼") || s.contains("빛알") || s.contains("빛찾") || s.contains("밝은쪽") || s.contains("창문어느") { return .nun(.bit) }
if s.contains("무슨색") || s.contains("색깔") || s.contains("색알려") || s.contains("색이뭐") || s.contains("지폐") || s.contains("얼마짜리") { return .nun(.jipye) }
if s.contains("알약") || s.contains("무슨약") || s.contains("약글자") { return .nun(.yak) }
if s.contains("바코드") || s.contains("상품뭐") || s.contains("무슨상품") || s.contains("상품이름") || s.contains("상품읽") { return .nun(.barcode) }
if s.contains("이게뭐") || s.contains("이거뭐") || s.contains("뭐가보여") || s.contains("무엇이보여") || s.contains("한마디") { return .nun(.hanmadi) }
if s.contains("발앞") || s.contains("턱알려") || (s.contains("계단") && s.contains("알려")) { return .nun(.teok) }
if s.hasPrefix("문찾") || s.contains("출입문찾") || s.contains("문어디") || s.contains("문을찾") { return .nun(.mun) }
if s.contains("찾아") || s.contains("찾아줘") || s.contains("찾아봐") {
if let c = KameraNun.chatneunMal(s) { return .chatgi(c.0, c.1) }
}
return nil
}

/// 들린 말에서 명령 찾기 — 띄어 말해도 붙여 말해도 같음. 긴 명령을 먼저 봄
static func al(_ s0: String) -> Myeongryeong? {
var s = s0.filter { $0.isLetter || $0.isNumber } // 받아쓰기가 붙이는 마침표·물음표 빼기
// 0.4.0 「길눈아」·「하이 길눈」 — 부르는 말만이면 대답, 뒤에 명령이 붙으면 그 명령
if let ireum = MalDeutgi.bureumMeori(s) {
s = String(s.dropFirst(ireum.count))
if s.isEmpty { return .bureum }
}
// 0.4.2 「책 읽기 모드」·「책 읽기 꺼」·「즉시 읽기」
if s.contains("책읽기") { return .chaek(!(s.contains("꺼") || s.contains("끄") || s.contains("그만"))) }
if s.contains("즉시읽기") || s.contains("바로읽기로") { return .chaek(false) }
if s.contains("읽기시작") || s.contains("보는대로") { return .bogiSijak }
if s.contains("읽기그만") { return .bogiGeuman }
if s.contains("찍기시작") { return .jadongSijak }
if s.contains("찍기그만") { return .jadongGeuman }
if s.contains("음성끝") { return .eumseongKkeut }
// 0.3.0 카메라 눈 — 길눈과 같은 말. 「바코드 읽어 줘」처럼 「읽어줘」로 끝나는 말이 한 장 찍기로 가지 않게 그보다 먼저 봄
if let i = MalDeutgi.nunMal(s) { return i }
if s.contains("다시들려") || s.contains("다시말해") || s.contains("다시읽어") { return .dasiDeutgi }
if s.contains("다음") || s.contains("자세히") { return .daeum }
// 한 장 찍기 — 짧은 말(7자 이하) 끝에 올 때만(웹 1.5.1과 같은 규칙, 받아쓰기가 흔히 틀리는 꼴도 받음)
let kkeut = ["읽어줘", "읽어", "일어줘", "일어", "일거", "보여줘", "보여죠", "알려줘", "알려죠"]
if s.count <= 7 && kkeut.contains(where: { s.hasSuffix($0) }) { return .jjigeo }
return nil
}

private func jilmunBonaegi() {
let q = jilmunGeul
jilmunGeul = ""
yeollimT = .distantPast
guard !q.isEmpty else { return }
Girok.shared.namgi("mal_jilmun", ["geulja": q.count])
batgi?(.jilmun(q))
}

/// 0.4.0 「길눈아」로 시작하는 말인가(붙여 쓴 꼴) — 0.4.1 맨 「길눈」은 빼고 하이 길눈·길눈아 꼴만
static func bureumItda(_ s0: String) -> Bool {
let s = s0.filter { $0.isLetter || $0.isNumber }
return (haiPyogi + gilnunaPyogi).contains(where: { s.hasPrefix($0) })
}

// MARK: 0.4.1 부르는 말 — 길눈 MalDeutgi(2.504.0)의 목록을 그대로 씀(261213 대클 형님과 맞춤).
// 길눈에 합칠 때는 이 목록을 두지 않고 길눈 것 하나만 부름. 자모 거리로 받는 것(MalSajeon)은 합칠 때 길눈 것을 씀.
/// 「하이 길눈」으로 들린 말(붙여 쓴 꼴) — 길눈 haiMal 목록
static let haiPyogi = ["하이길눈", "하이길는", "하이기룬", "하이길론", "헤이길눈",
                       "하이론", "하이기론", "하이기눈", "하이길룬", "하이길문", "하이길운", "아이길눈", "하이킬눈", "헤이기룬", "헤이론",
                       "아이결론", "하이결론", "아이걸론", "하이걸론", "아이결눈", "하이결눈", "아이기룬", "아이길론", "아이길룬", "아이기른", "하이기른"]
/// 「길눈아」로 들린 말 — 길눈 gilnunaPyogi
static let gilnunaPyogi = ["길눈아", "길는아", "기루나", "길누나", "길룬아", "기룬아", "길루나", "길문아", "길운아", "길론아", "기론아",
                           "길눈야", "길는야", "기눈아", "기누나", "질눈아", "귀눈아", "길륜아", "기른아", "길른아"]
/// 맨 「길눈」 — 뒤에 토씨가 붙으면 부름이 아님(길눈이·길눈은 …) — 길눈 gilnunPyogi·gilnunTossi
static let gilnunPyogi = ["길눈", "길는", "기룬"]
static let gilnunTossi = ["이", "은", "을", "에", "의", "도", "과", "으로", "하고", "한테", "보다", "만", "처럼", "앱", "어플"]

/// 붙여 쓴 말의 머리에 있는 부름말(없으면 nil). 긴 꼴을 먼저 봄
static func bureumMeori(_ s: String) -> String? {
for m in (haiPyogi + gilnunaPyogi).sorted(by: { $0.count > $1.count }) where s.hasPrefix(m) { return m }
for m in gilnunPyogi where s.hasPrefix(m) {
let dwi = String(s.dropFirst(m.count))
if gilnunTossi.contains(where: { dwi.hasPrefix($0) }) { return nil }
return m
}
return nil
}

/// 띄어 쓴 받아쓰기에서 부름말을 떼어 낼 때 찾는 꼴(「하이 길눈」처럼 띈 꼴 포함, 긴 꼴 먼저)
static let ttuiunIreum: [String] = {
var o: [String] = []
for m in MalDeutgi.haiPyogi { o.append(m); o.append(String(m.prefix(2)) + " " + String(m.dropFirst(2))) }
o += MalDeutgi.gilnunaPyogi
return o.sorted { $0.count > $1.count } + ["길눈"]
}()
}
