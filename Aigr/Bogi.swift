// AI 안경 시험 아이폰 — 보는 대로 읽기 (0.2.0판, 빌드 261209-AG2, 새방클, 이사장님 승인 2026-12-09 「1」)
// 이사장님 말씀(2026-12-09): 시각장애인에게 진짜 필요한 안경 기능은 시점(카메라)이 가는 곳을 저절로 읽어 주는 것.
// 웹 시험 화면 1.5.2의 「보는 대로 읽기」와 같은 서버 길(aigr.php a=ys_haeseol, jong=bogi)을 씀 —
//   고르는 규칙과 말틀(bogi_jisimun.txt), 서버 거르기(뒤쪽 방향 버림, 멈춤→조심)는 서버에 있어 앱은 부르기만 함.
// 하는 일
//   1. 카메라 장면을 살피는 간격: 보통 0.7초(폰이 뜨거우면 늘림, Jaewon 이 알려 줌)
//   2. 장면이 바뀌었을 때만 묻기(16×16 회색 그림을 견줌). 바뀌지 않아도 6초가 지나면 한 번 물음(다가오는 것을 놓치지 않게)
//   3. 묻기는 2.5초에 한 번까지(AI 서비스 요청 한도), 한 번에 하나만, 5초 넘게 늦으면 버리고 새 장면으로
//   4. 서버가 「요청이 많다」(429)고 하면 쉼 — 0.2.1(이사장님 2026-12-12 11시 13분 「1」): 5초·10초·20초·40초·60초로 점점 늘리고,
//      처음 한 번만 「해설이 잠시 밀려 기다립니다」라고 말씀드림. 다시 답이 오면 「다시 해설합니다」 한 번
//      0.3.2부터는 거절에 이르지 않게 1분에 7장까지만 보내고, 다섯 장을 넘기면 크게 바뀐 장면만 보냄
//   5. 답이 「-」이면 말하지 않음. 바로 앞에 말한 세 줄(즉시 겹이 말한 것 포함)을 서버에 함께 보내 두 번 말하지 않게
//   6. 장면은 긴 쪽 384점, JPEG 0.6(웹과 같음) — 폰 안에서만 만들고 곧바로 버림(메모리에 쌓지 않음)
import AVFoundation
import CoreImage
import UIKit

final class Bogi {
    static let shared = Bogi()

    /// 켜져 있는지(화면 쪽에서만 바꿈)
    private(set) var kyeojim = false
    /// 말할 것이 생기면 부름(화면 쪽 main 에서)
    var malhae: ((String) -> Void)?
    /// 지금 상황 — 「걸어가는 중」 또는 「멈춰 서서」(화면 쪽에서 넣어 줌)
    var sanghwang = "멈춰 서서"
    /// 시험 비밀번호(화면 쪽에서 넣어 줌)
    var K = ""
    /// 간격 배수 — 1이 보통, 폰이 뜨거우면 2(Jaewon 이 바꿈)
    var baesu: Double = 1

    private let bq = DispatchQueue(label: "aigr.bogi")
    private let ciCtx = CIContext(options: [.cacheIntermediates: false])
    private var bappeum = false
    private var salpinT = Date.distantPast
    private var mureunT = Date.distantPast
    private var swimT = Date.distantPast
    /// 0.3.2 새방클(261213 시험: 1분에 20장쯤 보내 8장째부터 구글이 거절) — 지난 60초에 보낸 때
    private var bonaenTdeul: [Date] = []
    /// 1분에 보내는 장면 상한(구글 무료 한도 안). 다섯 장을 넘기면 크게 바뀐 장면만 보냄
    private let bunDangSanghan = 7
    /// 0.2.1 잇따라 거절된 수 — 쉬는 시간을 늘리고, 알림은 처음 한 번만
    private var geojeolSu = 0
    private var mutneunJung = false
    private var majimakGeurim: [UInt8] = []
    private var ap: [String] = []
    private let sid = String(UUID().uuidString.prefix(8)).lowercased().filter { $0.isLetter || $0.isNumber }
    private var sijakT = Date()

    // 잰 것(Jaewon 이 30초마다 가져가 기록)
    private(set) var mureunSu = 0
    private(set) var dapSu = 0
    private(set) var malhanSu = 0
    private(set) var beorinSu = 0
    private(set) var msHap = 0

    func kyeogi() {
        bq.async {
            self.kyeojim = true
            self.majimakGeurim = []
            JangmyeonPumjil.shared.cheoeumuro()
            self.ap = []
            self.sijakT = Date()
            self.geojeolSu = 0
            self.swimT = Date.distantPast
        }
    }

    func kkeugi() {
        bq.async { self.kyeojim = false; self.majimakGeurim = [] }
    }

    /// 즉시 겹이나 다른 데서 말한 것을 「바로 앞에 말한 것」에 넣음 — 서버가 같은 것을 또 말하지 않게
    func apNeoki(_ t: String) {
        bq.async { self.apChaeugi(t) }
    }

    private func apChaeugi(_ t: String) {
        let g = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !g.isEmpty, g != "-" else { return }
        ap.append(String(g.prefix(80)))
        if ap.count > 3 { ap.removeFirst(ap.count - 3) }
    }

    /// 잰 것을 가져가며 0으로 — Jaewon 이 부름
    func jaegiGajyeogagi() -> [String: Any] {
        bq.sync {
            let d: [String: Any] = ["mureum": mureunSu, "dap": dapSu, "mal": malhanSu, "beorim": beorinSu,
                                    "ms": dapSu > 0 ? msHap / dapSu : 0]
            mureunSu = 0; dapSu = 0; malhanSu = 0; beorinSu = 0; msHap = 0
            return d
        }
    }

    /// 카메라 장면(카메라 줄 위에서 부름) — 무거운 일은 따로 줄에서
    func jangmyeon(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        guard kyeojim, !bappeum, Date().timeIntervalSince(salpinT) > 0.7 * baesu else { return }
        bappeum = true
        salpinT = Date()
        bq.async {
            autoreleasepool { self.salpigi(pb, bh) }
            self.bappeum = false
        }
    }

    private func salpigi(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        guard kyeojim, !mutneunJung else { return }
        let jigeum = Date()
        guard jigeum.timeIntervalSince(swimT) > 0,
              jigeum.timeIntervalSince(mureunT) > 2.5 * baesu else { return }
        // 0.3.2 폰이 빨리 돌고 있으면 장면이 번지므로 보내지 않고 다음 장면을 기다림(261213 시험 「흐려서 알 수 없음」 두 번)
        // 261213: 안경으로 볼 때는 폰이 주머니에 있어 폰 흔들림이 장면과 상관없음 — 이 검사를 빼고 아래 번짐 재기로만 거름
        guard Kamera.shared.angyeongJung || Jaewon.shared.dolim < 1.5 else { return }
        let ci = CIImage(cvPixelBuffer: pb).oriented(bh)
        // 바뀌었는지 — 16×16 회색 그림을 견줌
        let jageun = Bogi.hoesaek16(ci, ciCtx)
        // 0.3.1 장면 품질(새방클 261212) — 가려짐·어두움·너무 가까움·번짐은 서버에 보내지 않고, 바뀔 때 한 번만 고칠 방법을 말함
        let (bonaelMan, pumMal) = JangmyeonPumjil.shared.jaegi(ci, jageun, ciCtx)
        if let m = pumMal { DispatchQueue.main.async { self.malhae?(m) } }
        guard bonaelMan else { return }
        let bakkwim = Bogi.chai(jageun, majimakGeurim)
        let orae = jigeum.timeIntervalSince(mureunT) > 6
        guard majimakGeurim.isEmpty || bakkwim > 10 || orae else { return }
        // 0.3.2 1분 한도 — 거절(429)로 말이 끊기지 않게 폰이 먼저 아낌
        bonaenTdeul.removeAll { jigeum.timeIntervalSince($0) > 60 }
        guard bonaenTdeul.count < bunDangSanghan else { return }
        if bonaenTdeul.count >= 5 && !(majimakGeurim.isEmpty || bakkwim > 25) { return }
        guard let jpg = Bogi.jpg384(ci, ciCtx) else { return }
        majimakGeurim = jageun
        mureunT = jigeum
        bonaenTdeul.append(jigeum)
        mutneunJung = true
        mureunSu += 1
        mutgi(jpg)
    }

    private func mutgi(_ jpg: Data) {
        guard !K.isEmpty else { return }   // 261220 비밀번호 없이 쓰실 때는 폰 안에서만 읽고 서버로 아무것도 보내지 않음
        var c = URLComponents(string: Seobeo.base)!
        c.queryItems = [URLQueryItem(name: "a", value: "ys_haeseol"), URLQueryItem(name: "k", value: K)]
        let gyeong = "aigr-" + UUID().uuidString
        var body = Data()
        func deo(_ s: String) { body.append(s.data(using: .utf8)!) }
        let kan: [String: String] = ["jong": "bogi", "sanghwang": sanghwang, "ap": ap.joined(separator: "\n"),
                                     "sid": sid, "sigak": String(format: "%.1f", Date().timeIntervalSince(sijakT)),
                                     "pan": "app-" + Pan.PAN, "pumjil": JangmyeonPumjil.shared.majimakGap]
        for (n, v) in kan { deo("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(n)\"\r\n\r\n\(v)\r\n") }
        deo("--\(gyeong)\r\nContent-Disposition: form-data; name=\"jangmyeon\"; filename=\"j.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n")
        body.append(jpg)
        deo("\r\n--\(gyeong)--\r\n")
        var r = URLRequest(url: c.url!)
        r.httpMethod = "POST"
        r.setValue("multipart/form-data; boundary=\(gyeong)", forHTTPHeaderField: "Content-Type")
        r.httpBody = body
        r.timeoutInterval = 5          // 5초 넘게 늦은 답은 이미 지나간 장면 — 버리고 새로
        r.cachePolicy = .reloadIgnoringLocalCacheData
        let bonaen = Date()
        URLSession.shared.dataTask(with: r) { d, res, err in
            let j = d.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
            let code = (j?["code"] as? Int) ?? ((res as? HTTPURLResponse)?.statusCode ?? 0)
            let geul = ((j?["geul"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            self.bq.async {
                self.mutneunJung = false
                guard self.kyeojim else { return }
                if code == 429 {
                    self.geojeolSu += 1
                    let swim = min(60.0, 5.0 * pow(2.0, Double(min(self.geojeolSu, 5) - 1)))
                    self.swimT = Date().addingTimeInterval(swim)
                    Girok.shared.namgi("bogi_429", ["su": self.geojeolSu, "swim": Int(swim)])
                    if self.geojeolSu == 1 {
                        DispatchQueue.main.async { self.malhae?("해설이 잠시 밀려 기다립니다. 곧 다시 말씀드립니다.") }
                    }
                    return
                }
                if err != nil || geul.isEmpty {
                    self.beorinSu += 1
                    if err != nil { Girok.shared.namgi("bogi_neujeum", ["ms": Int(Date().timeIntervalSince(bonaen) * 1000)]) }
                    return
                }
                if self.geojeolSu > 0 {
                    Girok.shared.namgi("bogi_429_kkeut", ["su": self.geojeolSu])
                    self.geojeolSu = 0
                    DispatchQueue.main.async { self.malhae?("다시 해설합니다.") }
                }
                self.dapSu += 1
                self.msHap += Int(Date().timeIntervalSince(bonaen) * 1000)
                guard geul != "-" else { return }
                self.malhanSu += 1
                self.apChaeugi(geul)
                DispatchQueue.main.async { self.malhae?(geul) }
            }
        }.resume()
    }

    // MARK: 그림 다루기 — 폰 안에서만, 곧바로 버림

    static func hoesaek16(_ ci: CIImage, _ ctx: CIContext) -> [UInt8] {
        let e = ci.extent
        guard e.width > 0, e.height > 0 else { return [] }
        let jak = ci.transformed(by: CGAffineTransform(scaleX: 16 / e.width, y: 16 / e.height))
        var buf = [UInt8](repeating: 0, count: 16 * 16 * 4)
        ctx.render(jak, toBitmap: &buf, rowBytes: 16 * 4,
                   bounds: CGRect(x: jak.extent.origin.x, y: jak.extent.origin.y, width: 16, height: 16),
                   format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        var g = [UInt8](repeating: 0, count: 256)
        for i in 0..<256 {
            let r = Int(buf[i * 4]), gg = Int(buf[i * 4 + 1]), b = Int(buf[i * 4 + 2])
            g[i] = UInt8((r * 30 + gg * 59 + b * 11) / 100)
        }
        return g
    }

    /// 두 그림의 평균 차이(0~255) — 앞 그림이 없으면 큰 값
    static func chai(_ a: [UInt8], _ b: [UInt8]) -> Int {
        guard a.count == 256, b.count == 256 else { return 255 }
        var s = 0
        for i in 0..<256 { s += abs(Int(a[i]) - Int(b[i])) }
        return s / 256
    }

    static func jpg384(_ ci: CIImage, _ ctx: CIContext) -> Data? {
        let e = ci.extent
        guard e.width > 0, e.height > 0 else { return nil }
        let r = min(1, 384 / max(e.width, e.height))
        let jak = ci.transformed(by: CGAffineTransform(scaleX: r, y: r))
        guard let cg = ctx.createCGImage(jak, from: jak.extent) else { return nil }
        return UIImage(cgImage: cg).jpegData(compressionQuality: 0.6)
    }
}
