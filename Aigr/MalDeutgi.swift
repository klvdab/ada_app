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
q.contextualStrings = ["읽어", "읽어줘", "보여줘", "알려줘", "읽기 시작", "보는 대로", "읽기 그만", "찍기 시작", "찍기 그만", "다음", "자세히", "다시 들려줘", "음성 끝"]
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
Girok.shared.namgi("mal_myeongryeong", ["m": "\(m)"])
batgi?(m)
}
}
if kkeut {
DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
guard let self = self, self.kyeojim, b0 == self.beon else { return }
if !self.sijak() { self.mot?("말 듣기가 멈췄습니다. 말로 찍기를 다시 켜 주십시오."); self.kkeugi() }
}
}
}

/// 들린 말에서 명령 찾기 — 띄어 말해도 붙여 말해도 같음. 긴 명령을 먼저 봄
static func al(_ s0: String) -> Myeongryeong? {
let s = s0.filter { $0.isLetter || $0.isNumber } // 받아쓰기가 붙이는 마침표·물음표 빼기
if s.contains("읽기시작") || s.contains("보는대로") { return .bogiSijak }
if s.contains("읽기그만") { return .bogiGeuman }
if s.contains("찍기시작") { return .jadongSijak }
if s.contains("찍기그만") { return .jadongGeuman }
if s.contains("음성끝") { return .eumseongKkeut }
if s.contains("다시들려") || s.contains("다시말해") || s.contains("다시읽어") { return .dasiDeutgi }
if s.contains("다음") || s.contains("자세히") { return .daeum }
// 한 장 찍기 — 짧은 말(7자 이하) 끝에 올 때만(웹 1.5.1과 같은 규칙, 받아쓰기가 흔히 틀리는 꼴도 받음)
let kkeut = ["읽어줘", "읽어", "일어줘", "일어", "일거", "보여줘", "보여죠", "알려줘", "알려죠"]
if s.count <= 7 && kkeut.contains(where: { s.hasSuffix($0) }) { return .jjigeo }
return nil
}
}
