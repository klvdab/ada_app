// AI 안경 시험 아이폰 — 소리 (0.2.0판, 빌드 261209-AG2, 새방클)
// 0.2.0: 「땡」을 지금의 30%로(웹 1.5.0과 같음, 이사장님 말씀 2026-12-09), 보는 대로 읽기 말하기(위험은 끼어들고 나머지는 차례로)
// 말하기(해설·알림), 찍힐 때 작은 잔 부딪는 소리 「땡」(웹 1.3.2와 같은 소리·같은 크기 — 이사장님 말씀 「지금의 3분의 1로」),
// 해설이 왔을 때 차임(띠링). 소리 자리는 말 듣기와 함께 쓰도록 playAndRecord 하나로(대클 형님 당부, 길눈에서 겪은 대로).
// 다른 앱 소리를 끊지 못해 소리 자리가 열리지 않으면(!int) 섞어서라도 한 번 더 엶.
import AVFoundation
import UIKit

final class Sori: NSObject, AVSpeechSynthesizerDelegate {
static let shared = Sori()

private let syn = AVSpeechSynthesizer()
private let engine = AVAudioEngine()
private let player = AVAudioPlayerNode()
private var janBuf: AVAudioPCMBuffer?
private var tiringBuf: AVAudioPCMBuffer?
private var engineJunbi = false
/// 말하기가 끝나면 부름(말 듣기를 다시 켜려고)
var malKkeut: (() -> Void)?

var malhaneunJung: Bool { syn.isSpeaking }
/// 0.4.2 지금 말하는 것이 무엇인지 — 즉시 읽기는 「찍고 해설 받기」 해설만 지키고 나머지는 끊고 바로 읽음
/// (이사장님 261214 0:39·0:40 「한 번 찍은 사진으로 눈을 막고 있는 것과 같아」, 「즉시 읽기는 접해지는 정보를 빨리 받아들이기 위해서」)
enum MalJong { case annae, geul, bogi, haeseol }
private(set) var malJong: MalJong = .annae
/// 청하신 해설(찍고 해설 받기·해설 다시 듣기)을 읽는 중
var haeseolMalhaneunJung: Bool { malJong == .haeseol && syn.isSpeaking }

override init() {
super.init()
syn.delegate = self
// 0.4.3 (261217 이사장님 원칙 「화면을 터치하면 모든 음향 10%」) 땡 소리 등 소리 자리도 함께 줄임
SoriJurim.shared.butigi { [weak self] g in self?.player.volume = g }
}

/// 소리 자리를 엶 — 말 듣기·말하기·땡을 함께
@discardableResult
func jariYeolgi() -> Bool {
let s = AVAudioSession.sharedInstance()
var o: AVAudioSession.CategoryOptions = [.mixWithOthers, .defaultToSpeaker, .allowBluetoothA2DP]
// 0.4.0 안경으로 보는 중이면 안경 마이크(블루투스 HFP)로 듣고 안경 스피커로 말함
if Kamera.shared.angyeongSori { o.insert(.allowBluetooth) }   // 261213 모의 안경 중에는 바꾸지 않음
do {
try s.setCategory(.playAndRecord, mode: .default, options: o)
try s.setActive(true)
if Kamera.shared.angyeongSori, let bt = s.availableInputs?.first(where: { $0.portType == .bluetoothHFP }) { try? s.setPreferredInput(bt) }
else if !Kamera.shared.angyeongSori { try? s.setPreferredInput(nil) }
return true
} catch {
let code = (error as NSError).code
Girok.shared.namgi("sori_jari_mot", ["code": code])
// !int(다른 소리를 끊지 못함) 등 — 잠시 뒤 섞어서 한 번 더
do {
try s.setActive(false, options: .notifyOthersOnDeactivation)
try s.setCategory(.playAndRecord, mode: .default, options: [.mixWithOthers, .defaultToSpeaker])
try s.setActive(true)
return true
} catch {
Girok.shared.namgi("sori_jari_mot2", ["code": (error as NSError).code])
return false
}
}
}

// MARK: 말하기

func malhagi(_ t: String, jong: MalJong = .annae) {
let g = t.trimmingCharacters(in: .whitespacesAndNewlines)
guard !g.isEmpty else { return }
malJong = jong
jariYeolgi()
syn.stopSpeaking(at: .immediate)
let u = AVSpeechUtterance(string: g)
u.voice = AVSpeechSynthesisVoice(language: "ko-KR")
u.rate = AVSpeechUtteranceDefaultSpeechRate
MalDeutgi.shared.mukgi(chogi: 1.5 + Double(g.count) * 0.16)
SoriJurim.shared.malhagi(syn, u)   // 0.4.3 (261217) 만지면 남은 말을 10%로 이어 말함
}

func meomchugi() { syn.stopSpeaking(at: .immediate) }

func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
DispatchQueue.main.async { MalDeutgi.shared.mukgi(chogi: 0.8); self.malKkeut?() }
}

func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
DispatchQueue.main.async { MalDeutgi.shared.mukgi(chogi: 0.8) }
}

/// 짧은 알림 — 보이스오버가 켜져 있으면 보이스오버로, 아니면 말소리로
func allim(_ t: String) {
if UIAccessibility.isVoiceOverRunning {
MalDeutgi.shared.mukgi(chogi: 2 + Double(t.count) * 0.15)
UIAccessibility.post(notification: .announcement, argument: t)
} else {
malhagi(t)
}
}

/// 0.4.2 글자 바로 읽기 — 즉시 읽기면 하던 말을 끊고 바로, 책 읽기면 앞 말이 끝난 뒤에 이어서(줄 세움)
func geulMal(_ t: String, chaek: Bool) {
if UIAccessibility.isVoiceOverRunning {
MalDeutgi.shared.mukgi(chogi: 2 + Double(t.count) * 0.15)
let a = NSAttributedString(string: t, attributes: [.accessibilitySpeechQueueAnnouncement: chaek])
UIAccessibility.post(notification: .announcement, argument: a)   // 즉시 읽기는 앞 알림을 끊고, 책 읽기는 줄 세워 나옴
} else {
malhagi(t, jong: .geul)
}
}

/// 보는 대로 읽기 — 「멈춤」·「조심」으로 시작하는 위험은 하던 말을 끊고 바로, 나머지는 하던 말이 끝난 뒤.
/// 보이스오버가 켜져 있으면 보이스오버 알림으로(위험은 끼어들게, 나머지는 줄 세워)
func bogiMal(_ t: String) {
let g = t.trimmingCharacters(in: .whitespacesAndNewlines)
guard !g.isEmpty else { return }
let wiheom = g.hasPrefix("멈춤") || g.hasPrefix("조심")
if UIAccessibility.isVoiceOverRunning {
MalDeutgi.shared.mukgi(chogi: 2 + Double(g.count) * 0.15)
let a = NSAttributedString(string: g, attributes: [.accessibilitySpeechQueueAnnouncement: !wiheom])
UIAccessibility.post(notification: .announcement, argument: a)
return
}
if syn.isSpeaking && !wiheom { return } // 해설·안내를 읽는 중이면 끊지 않음 — 위험만 끼어듦
malhagi(g, jong: .bogi)
}

// MARK: 땡·띠링

private func engineYeolgi() -> Bool {
if engineJunbi && engine.isRunning { return true }
if !engineJunbi {
engine.attach(player)
let fmt = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
engine.connect(player, to: engine.mainMixerNode, format: fmt)
janBuf = Sori.janMandeulgi(fmt)
tiringBuf = Sori.tiringMandeulgi(fmt)
engineJunbi = true
}
jariYeolgi()
do { try engine.start(); return true } catch {
Girok.shared.namgi("sori_engine_mot", ["code": (error as NSError).code])
return false
}
}

/// 찍힐 때 — 작은 잔 부딪는 소리(맑은 땡 한 번 + 아주 작은 울림), 1초 안에 사라짐
func jan() {
guard engineYeolgi(), let b = janBuf else { return }
player.scheduleBuffer(b, at: nil, options: [], completionHandler: nil)
if !player.isPlaying { player.play() }
}

/// 해설이 왔을 때 — 880헤르츠 0.25초
func tiring() {
guard engineYeolgi(), let b = tiringBuf else { return }
player.scheduleBuffer(b, at: nil, options: [], completionHandler: nil)
if !player.isPlaying { player.play() }
}

private static func janMandeulgi(_ fmt: AVAudioFormat) -> AVAudioPCMBuffer? {
let sr = fmt.sampleRate
let n = AVAudioFrameCount(sr * 0.95)
guard let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n), let ch = b.floatChannelData?[0] else { return nil }
b.frameLength = n
let bubun: [(Double, Double)] = [(2093, 1), (3136, 0.55), (4186, 0.3), (5274, 0.15)]
let chigi: [(Double, Double, Double)] = [(0, 1, 1), (0.075, 0.45, 1.01)] // (때, 세기, 높이 배수)
for i in 0..<Int(n) {
let t = Double(i) / sr
var v = 0.0
for (t0, se, bae) in chigi where t >= t0 {
let tt = t - t0
for (k, (hz, a)) in bubun.enumerated() {
let gil = 0.8 - Double(k) * 0.15
guard tt < gil else { continue }
let pum = tt < 0.004 ? tt / 0.004 : exp(-6.9 * (tt - 0.004) / gil)
v += sin(2 * .pi * hz * bae * tt) * a * se * pum
}
}
ch[i] = Float(v * 0.012) // 0.2.0: 0.04의 30%
}
return b
}

private static func tiringMandeulgi(_ fmt: AVAudioFormat) -> AVAudioPCMBuffer? {
let sr = fmt.sampleRate
let n = AVAudioFrameCount(sr * 0.25)
guard let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n), let ch = b.floatChannelData?[0] else { return nil }
b.frameLength = n
for i in 0..<Int(n) {
let t = Double(i) / sr
let pum = min(1, t / 0.005) * min(1, (0.25 - t) / 0.01)
ch[i] = Float(sin(2 * .pi * 880 * t) * 0.15 * pum)
}
return b
}
}
