// AI 안경 시험 아이폰 — 이용 기록 (0.1.0판, 빌드 261208-AG1, 새방클 — LVD 수업 Girok 과 같은 자리·같은 모양)
// 이사장님 원칙(2026-10-13): 누가 어떤 판을 깔고 쓰는지 알아 이용자가 겪는 어려움을 찾아 풀어 드림. 대클 형님 당부(2026-12-08) 「첫 판부터」.
// 협회 서버(jeom/applog.php → 나스 applog/날짜.txt)에 app 이름 aigr-app 으로 남김.
// 남기는 것: 앱 판·빌드, 아이폰 판, 폰마다 뽑은 구별 번호(8자리), 앱이 겪은 일(켜짐, 찍음, 해설 옴, 말 명령, 즉시 겹 켬·끔, 막힘).
// 남기지 않는 것: 이름, 전화번호, 위치, 사진, 해설 글, 비밀번호.
import Foundation
import UIKit

final class Girok {
static let shared = Girok()

private let q = DispatchQueue(label: "aigr.girok")
private var jul: [[String: Any]] = []
private var bonaeneunJung = false
private var sigye: Timer?
private let pail: URL
private let url = URL(string: "https://lvd.ada.or.kr/jeom/applog.php")!
private let ios = UIDevice.current.systemVersion
let dev: String = {
let k = "aigrGirokDev"
if let v = UserDefaults.standard.string(forKey: k) { return v }
let v = String(UUID().uuidString.prefix(8))
UserDefaults.standard.set(v, forKey: k)
return v
}()

init() {
let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
.appendingPathComponent("aigr", isDirectory: true)
try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
pail = dir.appendingPathComponent("girok_jul.json")
if let d = try? Data(contentsOf: pail),
let a = try? JSONSerialization.jsonObject(with: d) as? [[String: Any]] {
jul = a
}
}

/// 앱이 켜질 때 한 번 — 30초마다 보내고, 앱이 뒤로 갈 때 폰에 저장
func sijak() {
guard sigye == nil else { return }
namgi("aigr_kyeojim")
sigye = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.bonaegi() }
NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
self?.jeojang(); self?.bonaegi()
}
DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.bonaegi() }
}

func namgi(_ e: String, _ d: [String: Any] = [:]) {
var row: [String: Any] = ["t": Date().timeIntervalSince1970, "e": e]
for (k, v) in d where JSONSerialization.isValidJSONObject([k: v]) { row[(k == "t" || k == "e") ? k + "_" : k] = v }
q.async {
self.jul.append(row)
if self.jul.count > 1000 { self.jul.removeFirst(self.jul.count - 1000) }
}
}

func jeojang() {
q.async {
if let d = try? JSONSerialization.data(withJSONObject: self.jul) {
try? d.write(to: self.pail, options: .atomic)
}
}
}

func bonaegi() {
q.async {
guard !self.bonaeneunJung, !self.jul.isEmpty else { return }
let mukeum = Array(self.jul.prefix(100))
let body: [String: Any] = ["dev": self.dev, "app": "aigr-app " + Pan.PAN + "(" + Pan.BILD + ")",
"ios": self.ios, "ev": mukeum]
guard let data = try? JSONSerialization.data(withJSONObject: body) else {
self.jul.removeFirst(mukeum.count)
return
}
self.bonaeneunJung = true
var r = URLRequest(url: self.url)
r.httpMethod = "POST"
r.setValue("application/json", forHTTPHeaderField: "Content-Type")
r.httpBody = data
r.timeoutInterval = 15
URLSession.shared.dataTask(with: r) { _, res, _ in
let ok = (res as? HTTPURLResponse)?.statusCode == 200
self.q.async {
self.bonaeneunJung = false
guard ok else { return }
self.jul.removeFirst(min(mukeum.count, self.jul.count))
if let d = try? JSONSerialization.data(withJSONObject: self.jul) {
try? d.write(to: self.pail, options: .atomic)
}
}
}.resume()
}
}
}
