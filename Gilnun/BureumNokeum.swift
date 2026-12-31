// 2.515.0 빌드 5 (261222-I141, 이사장님 승인 「그래」·「1」 — 「메타보다 더 빠르게 0.1초로」) 부름말 녹음
//   길눈 전용 부름말 감지기를 기르려고 「하이 길눈」·「길눈아」·비슷하지만 다른 말·둘레 소리를 2초씩 담음.
//   처음에는 이사장님 목소리로만(12-22 「1」). 담은 것은 폰 안(문서/bureum_nokeum)에만 두고, 「녹음한 것 보내기」를 누르실 때만
//   묶음 하나(zip)로 만들어 협회 메일(a2015pkj@gmail.com) 창에 붙임 — 보내기는 이사장님이 누르심.
//   마이크는 받아쓰기 귀(MalDeutgi)가 연 것을 함께 씀. 녹음하는 동안은 「하이 길눈」을 들어도 부르지 않음(MalDeutgi.nokeumJung)
import AVFoundation
import MessageUI
import SwiftUI

/// 2.516.19 (할일장 대클 272번) 담은 녹음을 그 자리에서 살핌 — 보이스오버·라디오 소리가 섞이거나, 말끝이 잘리거나, 소리가 아예 안 담긴 것을 걸러 다시 담게 함(안드로이드 NokeumSalpim 과 같은 셈)
enum NokeumSalpim {
    /// 괜찮으면 빈 글, 아니면 까닭(eopda·jageum·sikkeureowo·apgyeop·jallim)
    static func bogi(_ x: [Float], _ rate: Double, bureum: Bool) -> String {
        let k = max(1, Int(rate * 0.05))
        var e = [Float]()
        var i = 0
        while i + k <= x.count {
            var h: Float = 0
            for j in i..<(i + k) { h += x[j] * x[j] }
            e.append((h / Float(k)).squareRoot()); i += k
        }
        guard e.count >= 10, let keun = e.max() else { return "eopda" }
        if keun < 0.0003 { return "eopda" }
        if !bureum { return "" }
        if keun < 0.01 { return "jageum" }
        let badak = e.sorted()[e.count / 5]
        if badak > 0.02 && keun < badak * 5 { return "sikkeureowo" }
        let jul = badak + 0.15 * (keun - badak)
        let mal = e.indices.filter { e[$0] > jul }
        guard let cheot = mal.first, let kkeut = mal.last else { return "jageum" }
        if cheot < 2 { return "apgyeop" }                    // 삐 소리 뒤 0.1초 안에 벌써 소리가 남 — 다른 소리가 겹침
        if kkeut >= e.count - 2 { return "jallim" }          // 끝 0.1초까지 소리가 이어짐 — 말끝이 잘림
        if kkeut - cheot > 34 { return "sikkeureowo" }       // 부름말은 길어야 1.7초
        return ""
    }
    static func mal(_ k: String) -> String {
        switch k {
        case "eopda": return "소리가 담기지 않았습니다. 다시 담겠습니다."
        case "jageum": return "목소리가 너무 작게 담겼습니다. 다시 담겠습니다."
        case "sikkeureowo": return "둘레 소리가 함께 담겼습니다. 다시 담겠습니다."
        case "apgyeop": return "다른 소리가 겹쳤습니다. 삐 소리가 난 뒤에 말씀해 주십시오."
        default: return "말씀 끝이 잘렸습니다. 삐 소리가 나면 바로 말씀해 주십시오."
        }
    }
}

final class BureumNokeum: NSObject, ObservableObject, MFMailComposeViewControllerDelegate {
    static let shared = BureumNokeum()

    struct Mok { let k: String; let ireum: String; let su: Int; let annae: String }
    static let mokrok: [Mok] = [
        Mok(k: "hai", ireum: "하이 길눈", su: 30, annae: "삐 소리가 나면 하이 길눈, 하고 평소처럼 말씀해 주십시오."),
        Mok(k: "gilnuna", ireum: "길눈아", su: 30, annae: "삐 소리가 나면 길눈아, 하고 평소처럼 말씀해 주십시오."),
        Mok(k: "dareun", ireum: "비슷한 다른 말", su: 25, annae: "삐 소리 앞에 들려 드리는 말을 따라 말씀해 주십시오."),
        Mok(k: "joyong", ireum: "둘레 소리", su: 10, annae: "삐 소리가 나면 아무 말씀 하지 마시고 2초 동안 기다려 주십시오. 둘레 소리를 담습니다.")
    ]
    /// 비슷하지만 부르는 말이 아닌 것 — 감지기가 헷갈리지 않게
    /// 261222 헷갈리는 말 시험 뒤 — 부름말과 앞은 같고 끝만 다른 말(길눈이·길눈·하이 길·하이 길눈이)을 꼭 담음
    static let dareunMal = ["하이 기린", "길눈이", "길이 넓네", "하이 길", "길 눈이 와요", "길눈", "하이마트", "하이 길눈이",
                            "기름 넣어", "길눈이 좋아", "길은 어디야", "길눈에", "아이 길어", "그 눈 아니야", "하늘 맑네",
                            "길동아", "기린아", "하이 킥", "길 건너", "눈 와", "하나 둘", "길눈 설정", "이 길로", "하이 파이브", "길이 막혀"]

    @Published private(set) var dolda = false
    @Published private(set) var jigeum = ""
    @Published private(set) var su: [String: Int] = [:]

    private let jamgeum = NSLock()
    private var _damneun = false
    private var _sori: [Float] = []
    private var _rate: Double = 0
    private var meomchum = false
    private var naegaYeolm = false

    static var jari: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("bureum_nokeum", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    override init() { super.init(); seGi() }

    func seGi() {
        var s: [String: Int] = [:]
        let l = (try? FileManager.default.contentsOfDirectory(atPath: Self.jari.path)) ?? []
        for m in Self.mokrok { s[m.k] = l.filter { $0.hasPrefix(m.k + "_") && $0.hasSuffix(".wav") }.count }
        su = s
    }

    var moduSu: Int { su.values.reduce(0, +) }

    // MARK: 담기

    private func batgi(_ buf: AVAudioPCMBuffer) {
        guard let ch = buf.floatChannelData, buf.frameLength > 0, buf.format.sampleRate > 0 else { return }
        jamgeum.lock(); defer { jamgeum.unlock() }
        guard _damneun else { return }
        _rate = buf.format.sampleRate
        _sori.append(contentsOf: UnsafeBufferPointer(start: ch[0], count: Int(buf.frameLength)))
    }

    /// 한 갈래(예: 하이 길눈)를 정한 수만큼 이어서 담음
    func sijak(_ m: Mok) {
        guard !dolda else { return }
        guard AVAudioSession.sharedInstance().recordPermission == .granted else {
            SoriEngine.shared.mal("마이크를 쓸 수 없습니다. 설정에서 길눈의 마이크를 켜 주십시오.")
            return
        }
        // 2.516.19 라디오나 음악이 나오면 녹음에 섞임
        if BangsongEngine.shared.itda {
            SoriEngine.shared.mal("라디오나 음악이 나오는 동안에는 담을 수 없습니다. 끄신 뒤 다시 눌러 주십시오.")
            return
        }
        dolda = true; meomchum = false
        MalDeutgi.nokeumJung = true
        MalDeutgi.shared.nokeumBatgi = { [weak self] b in self?.batgi(b) }
        naegaYeolm = false
        if !MalDeutgi.shared.dolgoItda { naegaYeolm = MalDeutgi.shared.maikManYeolgi() }
        Girok.shared.namgi("bureum_nokeum", ["k": m.k, "itdeon": su[m.k] ?? 0])
        let n0 = su[m.k] ?? 0
        Task { @MainActor in
            await self.malGidarim(m.annae + " 멈추시려면 멈추기 단추를 누르십시오.")
            var n = n0
            var geodeup = 0, geoleum = 0
            while n < n0 + m.su && !self.meomchum {
                let ttara = m.k == "dareun" ? Self.dareunMal[n % Self.dareunMal.count] : nil
                if let t = ttara { await self.malGidarim(t) }
                self.jigeum = "\(m.ireum) \(n - n0 + 1)번째"
                SoriEngine.shared.sori(.deutgi)
                try? await Task.sleep(nanoseconds: 400_000_000)   // 2.516.19 삐 소리가 담기지 않게 0.25초에서 늘림
                self.jamgeum.lock(); self._sori = []; self._damneun = true; self.jamgeum.unlock()
                try? await Task.sleep(nanoseconds: 2_300_000_000)   // 2.516.19 말끝이 잘리지 않게 2초에서 늘림
                self.jamgeum.lock(); self._damneun = false; let a = self._sori, r = self._rate; self._sori = []; self.jamgeum.unlock()
                if self.meomchum { break }
                // 2.516.19 담은 것을 바로 살펴, 못 쓸 녹음은 까닭을 알리고 다시 담음. 잇달아 다섯 번이면 멈춤
                let kk = NokeumSalpim.bogi(a, r, bureum: m.k == "hai" || m.k == "gilnuna")
                if !kk.isEmpty {
                    geodeup += 1; geoleum += 1
                    Girok.shared.namgi("bureum_nokeum_georeum", ["k": m.k, "kkadak": kk])
                    if geodeup >= 5 {
                        await self.malGidarim(kk == "eopda" ? "소리가 계속 담기지 않아 멈춥니다. 다른 앱이 마이크를 쓰고 있지 않은지 살펴 주십시오."
                            : "다른 소리가 계속 섞여 멈춥니다. 조용한 곳에서 다시 눌러 주십시오.")
                        break
                    }
                    await self.malGidarim(NokeumSalpim.mal(kk))
                    continue
                }
                geodeup = 0
                if a.count > Int(r * 1.5), self.wavSseugi(a, r, m.k, n, ttara) { n += 1 }
                if (n - n0) % 10 == 0 && n > n0 && n < n0 + m.su { await self.malGidarim("\(n - n0)번 담았습니다.") }
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
            self.kkeut()
            self.seGi()
            SoriEngine.shared.mal("\(m.ireum) \(n - n0)번을 담았습니다. 모두 \(self.moduSu)개입니다.")
            Girok.shared.namgi("bureum_nokeum_kkeut", ["k": m.k, "damum": n - n0, "georeum": geoleum, "modu": self.moduSu])
        }
    }

    func meomchugi() { meomchum = true }

    private func kkeut() {
        MalDeutgi.shared.nokeumBatgi = nil
        MalDeutgi.nokeumJung = false
        if naegaYeolm && !Seoljeong.shared.haiGilnun { MalDeutgi.shared.meomchugi() }
        naegaYeolm = false
        dolda = false
        jigeum = ""
    }

    @MainActor private func malGidarim(_ t: String) async {
        SoriEngine.shared.mal(t)
        try? await Task.sleep(nanoseconds: 400_000_000)
        var i = 0
        while SoriEngine.shared.malhaneunJung && i < 150 { try? await Task.sleep(nanoseconds: 100_000_000); i += 1 }
        try? await Task.sleep(nanoseconds: 200_000_000)
    }

    /// 16킬로헤르츠 한 줄(모노) 16비트 wav 로 — 감지기를 기를 때 쓰는 모양
    private func wavSseugi(_ a: [Float], _ r: Double, _ k: String, _ n: Int, _ mal: String?) -> Bool {
        let mok = 16000.0
        let gil = Int(Double(a.count) * mok / r)
        var p = [Int16](repeating: 0, count: gil)
        for i in 0..<gil {
            let x = Double(i) * r / mok
            let j = Int(x), f = Float(x - Double(j))
            let v0 = a[min(j, a.count - 1)], v1 = a[min(j + 1, a.count - 1)]
            p[i] = Int16(max(-1, min(1, v0 + (v1 - v0) * f)) * 32767)
        }
        var d = Data()
        func u32(_ v: UInt32) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 4)) }
        func u16(_ v: UInt16) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 2)) }
        let bytes = UInt32(gil * 2)
        d.append("RIFF".data(using: .ascii)!); u32(36 + bytes); d.append("WAVEfmt ".data(using: .ascii)!)
        u32(16); u16(1); u16(1); u32(16000); u32(32000); u16(2); u16(16)
        d.append("data".data(using: .ascii)!); u32(bytes)
        p.withUnsafeBufferPointer { d.append(Data(buffer: $0)) }
        let ireum = "\(k)_\(String(format: "%03d", n))_\(Int(Date().timeIntervalSince1970)).wav"
        do {
            try d.write(to: Self.jari.appendingPathComponent(ireum))
            if let m = mal { try? m.data(using: .utf8)?.write(to: Self.jari.appendingPathComponent(ireum + ".txt")) }
            return true
        } catch { return false }
    }

    // MARK: 보내기·지우기

    private static var wiVC: UIViewController? {
        let w = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        var v = w?.rootViewController
        while let p = v?.presentedViewController { v = p }
        return v
    }

    /// 담은 것을 zip 하나로 묶어 메일 창에 붙임(메일 계정이 없으면 공유 창)
    func bonaegi() {
        guard moduSu > 0 else { SoriEngine.shared.mal("아직 담은 녹음이 없습니다."); return }
        var zip: URL?
        var e: NSError?
        NSFileCoordinator().coordinate(readingItemAt: Self.jari, options: .forUploading, error: &e) { u in
            let t = FileManager.default.temporaryDirectory.appendingPathComponent("gilnun_bureum_\(Int(Date().timeIntervalSince1970)).zip")
            try? FileManager.default.copyItem(at: u, to: t)
            zip = t
        }
        guard let z = zip else { SoriEngine.shared.mal("녹음 묶음을 만들지 못했습니다."); return }
        Girok.shared.namgi("bureum_nokeum_bonaegi", ["modu": moduSu])
        // 2.516.3 (261225, 이사장님 11시 39분 「나머지도 채워서」) 메일 창을 거치지 않고 협회 서버로 곧바로 올림 — 화면낭독기로 메일 창을 다루는 수고를 없앰.
        //   서버에 못 올리면 그때만 예전처럼 메일 창
        guard let d = try? Data(contentsOf: z) else { SoriEngine.shared.mal("녹음 묶음을 읽지 못했습니다."); return }
        SoriEngine.shared.mal("녹음 \(moduSu)개를 협회 서버로 보내는 중입니다.")
        var r = URLRequest(url: URL(string: "https://lvd.ada.or.kr/jeom/bureum_olim.php")!)
        r.httpMethod = "POST"; r.timeoutInterval = 120
        let g = "gb" + UUID().uuidString
        r.setValue("multipart/form-data; boundary=\(g)", forHTTPHeaderField: "Content-Type")
        var b = Data()
        func kan(_ k: String, _ v: String) { b.append("--\(g)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".data(using: .utf8)!) }
        kan("dev", Girok.shared.dev); kan("su", "\(moduSu)")
        kan("hai", "\(su["hai"] ?? 0)"); kan("gilnuna", "\(su["gilnuna"] ?? 0)"); kan("dareun", "\(su["dareun"] ?? 0)"); kan("joyong", "\(su["joyong"] ?? 0)")
        b.append("--\(g)\r\nContent-Disposition: form-data; name=\"zip\"; filename=\"\(z.lastPathComponent)\"\r\nContent-Type: application/zip\r\n\r\n".data(using: .utf8)!)
        b.append(d); b.append("\r\n--\(g)--\r\n".data(using: .utf8)!)
        URLSession.shared.uploadTask(with: r, from: b) { dd, _, _ in
            let o = dd.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            DispatchQueue.main.async {
                if o["ok"] as? Bool == true {
                    Girok.shared.namgi("bureum_nokeum_bonaem", ["ok": true, "gil": "seobeo", "modu": self.moduSu])
                    SoriEngine.shared.mal("녹음 \(self.moduSu)개를 협회 서버로 보냈습니다. 고맙습니다. 이 녹음으로 하이 길눈 감지기를 기릅니다.")
                } else {
                    Girok.shared.namgi("bureum_nokeum_bonaem", ["ok": false, "gil": "seobeo", "why": o["why"] as? String ?? "tongsin"])
                    self.meilChang(z)
                }
            }
        }.resume()
    }

    /// 서버에 못 올렸을 때만 — 예전처럼 메일 창(메일 계정이 없으면 공유 창)
    private func meilChang(_ z: URL) {
        guard let vc = Self.wiVC else { SoriEngine.shared.mal("녹음을 보내지 못했습니다. 인터넷을 살핀 뒤 다시 보내 주십시오."); return }
        if MFMailComposeViewController.canSendMail(), let d = try? Data(contentsOf: z) {
            let m = MFMailComposeViewController()
            m.mailComposeDelegate = self
            m.setToRecipients(["a2015pkj@gmail.com"])
            m.setSubject("길눈 부름말 녹음 \(moduSu)개")
            m.setMessageBody("길눈 부름말 감지기를 기를 녹음입니다. 하이 길눈 \(su["hai"] ?? 0), 길눈아 \(su["gilnuna"] ?? 0), 다른 말 \(su["dareun"] ?? 0), 둘레 소리 \(su["joyong"] ?? 0).", isHTML: false)
            m.addAttachmentData(d, mimeType: "application/zip", fileName: z.lastPathComponent)
            vc.present(m, animated: true)
            SoriEngine.shared.mal("녹음 묶음을 붙인 메일 창을 열었습니다. 받는 곳은 협회 메일로 채웠습니다. 보내기를 누르십시오.")
        } else {
            let a = UIActivityViewController(activityItems: [z], applicationActivities: nil)
            a.popoverPresentationController?.sourceView = vc.view
            vc.present(a, animated: true)
            SoriEngine.shared.mal("이 폰에 메일 계정이 없어 공유 창을 열었습니다. 카카오톡이나 다른 곳을 골라 a2015pkj@gmail.com 으로 보내 주십시오.")
        }
    }

    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        controller.dismiss(animated: true)
        Girok.shared.namgi("bureum_nokeum_bonaem", ["ok": result == .sent])
        SoriEngine.shared.mal(result == .sent ? "녹음을 보냈습니다. 고맙습니다." : "메일 보내기를 그만두었습니다.")
    }

    func jiugi() {
        try? FileManager.default.removeItem(at: Self.jari)
        seGi()
        Girok.shared.namgi("bureum_nokeum_jiugi", [:])
        SoriEngine.shared.mal("담은 녹음을 모두 지웠습니다.")
    }
}

struct BureumNokeumView: View {
    @ObservedObject private var n = BureumNokeum.shared
    @State private var jiulkka = false

    var body: some View {
        List {
            Section {
                Text("하이 길눈과 길눈아를 더 빨리 알아듣는 길눈 전용 감지기를 기르려고 목소리를 담습니다. 갈래 단추를 누르시면 길눈이 안내하고, 삐 소리마다 2초쯤 담습니다. 조용한 곳에서 담아 주십시오. 다른 소리가 섞이거나 말끝이 잘리면 알려 드리고 다시 담습니다. 담은 것은 이 폰에만 있다가 「녹음한 것 보내기」를 누르실 때만 협회로 갑니다.")
                    .font(.body)
            }
            Section("담기") {
                ForEach(BureumNokeum.mokrok, id: \.k) { m in
                    Button { n.sijak(m) } label: {
                        Text("\(m.ireum) 담기 — \(m.su)번, 지금까지 \(n.su[m.k] ?? 0)개")
                    }
                    .buttonStyle(KeunDanchu())   // 2.516.19 담는 동안 단추를 흐리게 하지 않음 — 보이스오버가 바뀐 단추를 읽어 그 소리가 녹음에 담겼음
                    .accessibilityInputLabels(["\(m.ireum) 담기"])
                }
                if n.dolda {
                    Text(n.jigeum).font(.title3).accessibilityHidden(true)   // 2.516.19 담는 동안 읽히지 않게
                    Button("멈추기") { n.meomchugi() }
                        .buttonStyle(KeunDanchu())
                }
            }
            Section("보내기") {
                Button("녹음한 것 보내기 — 모두 \(n.moduSu)개") { n.bonaegi() }
                    .buttonStyle(KeunDanchu())
                    .disabled(n.dolda)
                Button("녹음한 것 모두 지우기") { jiulkka = true }
                    .buttonStyle(KeunDanchu())
                    .disabled(n.dolda || n.moduSu == 0)
            }
        }
        .navigationTitle("부름말 녹음")
        .onAppear { n.seGi() }
        .onDisappear { if n.dolda { n.meomchugi() } }
        .alert("담은 녹음 \(n.moduSu)개를 모두 지울까요? 되살릴 수 없습니다.", isPresented: $jiulkka) {
            Button("지우기", role: .destructive) { n.jiugi() }
            Button("그만두기", role: .cancel) {}
        }
    }
}
