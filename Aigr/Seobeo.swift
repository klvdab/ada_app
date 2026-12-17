// AI 안경 시험 아이폰 — 서버와 주고받기 (0.1.0판, 빌드 261208-AG1, 새방클, 이사장님 승인 2026-12-08 「승인」)
// 웹 시험 화면(aigr.ada.or.kr 1.3.4)과 같은 서버 https://lvd.ada.or.kr/aigr/aigr.php 를 그대로 씀.
// jeom(비밀번호 확인·처음 정함) · ollim(사진 올림) · mureum(같은 사진으로 이어 묻기) · dap(해설 받기)
// bojeong(고칠 점) · mokrok(지난 시험 30개) · sajin(찍은 사진)
import Foundation

struct JinanHang: Identifiable {
let id: String
let mul: String
let sanghwang: String
let ttae: String
let bon: String
let haeseol: Bool
let geul: String
let bojeong: String
}

enum Seobeo {
static let base = "https://lvd.ada.or.kr/aigr/aigr.php"

static func juso(_ a: String, _ k: String, _ deo: [URLQueryItem] = []) -> URL {
var c = URLComponents(string: base)!
c.queryItems = [URLQueryItem(name: "a", value: a), URLQueryItem(name: "k", value: k)] + deo
return c.url!
}

static func sajinJuso(_ k: String, _ id: String) -> URL {
juso("sajin", k, [URLQueryItem(name: "id", value: id)])
}

private static func json(_ d: Data?) -> [String: Any]? {
guard let d = d else { return nil }
return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
}

private static func bannae(_ f: @escaping ([String: Any]?) -> Void) -> (Data?, URLResponse?, Error?) -> Void {
return { d, _, _ in
let j = json(d)
DispatchQueue.main.async { f(j) }
}
}

/// 비밀번호 확인 — 서버에 비밀번호가 아직 없으면 처음 넣은 숫자 4자리가 비밀번호가 됨
/// 0.4.4 (261217 새방클, 이사장님 승인) 셋으로 나눠 돌려줌 — 참: 맞음, 거짓: 서버가 틀렸다고 답함, nil: 서버에 닿지 못함(인터넷·서버 문제)
///   전에는 닿지 못해도 「틀림」으로 쳐서, 바르게 넣어도 「맞지 않습니다」가 되고 저장한 번호까지 지워졌음(261217 새벽 일곱 번 틀림)
static func jeom(_ k: String, _ f: @escaping (Bool?) -> Void) {
var r = URLRequest(url: juso("jeom", k))
r.timeoutInterval = 15
r.cachePolicy = .reloadIgnoringLocalCacheData
URLSession.shared.dataTask(with: r, completionHandler: bannae { j in
guard let j = j, let ok = j["ok"] as? Bool else { f(nil); return }
f(ok)
}).resume()
}

private static func mojum(_ k: String, _ a: String, _ kan: [String: String], _ sajin: Data?, _ f: @escaping ([String: Any]?) -> Void) {
let gyeong = "aigr-" + UUID().uuidString
var body = Data()
func deo(_ s: String) { body.append(s.data(using: .utf8)!) }
for (n, v) in kan {
deo("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(n)\"\r\n\r\n\(v)\r\n")
}
if let s = sajin {
deo("--\(gyeong)\r\nContent-Disposition: form-data; name=\"sajin\"; filename=\"sajin.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n")
body.append(s)
deo("\r\n")
}
deo("--\(gyeong)--\r\n")
var r = URLRequest(url: juso(a, k))
r.httpMethod = "POST"
r.setValue("multipart/form-data; boundary=\(gyeong)", forHTTPHeaderField: "Content-Type")
r.httpBody = body
r.timeoutInterval = 40
URLSession.shared.dataTask(with: r, completionHandler: bannae(f)).resume()
}

static func ollim(_ k: String, sajin: Data, mul: String, sanghwang: String, _ f: @escaping (String?, String?) -> Void) {
mojum(k, "ollim", ["mul": mul, "sanghwang": sanghwang, "pan": "app-" + Pan.PAN], sajin) { j in
if (j?["ok"] as? Bool) == true, let id = j?["id"] as? String { f(id, nil) } else { f(nil, (j?["error"] as? String) ?? "서버에 닿지 못했습니다") }
}
}

static func mureum(_ k: String, bon: String, mul: String, sanghwang: String, _ f: @escaping (String?, String?) -> Void) {
mojum(k, "mureum", ["bon": bon, "mul": mul, "sanghwang": sanghwang, "pan": "app-" + Pan.PAN], nil) { j in
if (j?["ok"] as? Bool) == true, let id = j?["id"] as? String { f(id, nil) } else { f(nil, (j?["error"] as? String) ?? "서버에 닿지 못했습니다") }
}
}

static func bojeong(_ k: String, id: String, geul: String, _ f: @escaping (Bool) -> Void) {
mojum(k, "bojeong", ["id": id, "geul": geul], nil) { j in f((j?["ok"] as? Bool) == true) }
}

/// 해설이 왔는지 — itda 가 참이면 geul 에 해설
static func dap(_ k: String, id: String, _ f: @escaping (Bool, String) -> Void) {
var r = URLRequest(url: juso("dap", k, [URLQueryItem(name: "id", value: id)]))
r.timeoutInterval = 15
r.cachePolicy = .reloadIgnoringLocalCacheData
URLSession.shared.dataTask(with: r, completionHandler: bannae { j in
let itda = (j?["ok"] as? Bool) == true && (j?["itda"] as? Bool) == true
f(itda, (j?["geul"] as? String) ?? "")
}).resume()
}

static func mokrok(_ k: String, _ f: @escaping ([JinanHang]?) -> Void) {
var r = URLRequest(url: juso("mokrok", k))
r.timeoutInterval = 20
r.cachePolicy = .reloadIgnoringLocalCacheData
URLSession.shared.dataTask(with: r, completionHandler: bannae { j in
guard (j?["ok"] as? Bool) == true, let L = j?["list"] as? [[String: Any]] else { f(nil); return }
f(L.map { h in
JinanHang(id: (h["id"] as? String) ?? "", mul: (h["mul"] as? String) ?? "", sanghwang: (h["sanghwang"] as? String) ?? "",
ttae: (h["ttae"] as? String) ?? "", bon: (h["bon"] as? String) ?? "", haeseol: (h["haeseol"] as? Bool) ?? false,
geul: (h["geul"] as? String) ?? "", bojeong: (h["bojeong"] as? String) ?? "")
})
}).resume()
}
}
