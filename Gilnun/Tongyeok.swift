// 번역·통역 — 길눈 2.516.4 과제 21·22 (대클, 이사장님 12-25 23시 19분 「번역이나 통역을 할 수 있는 기능을 … 왜 적용을 안 하는거니? … 섭섭해」)
//   번역: 「안녕하세요를 영어로 번역해 줘」, 「감사합니다 일본어로 뭐라고 해」, 「방금 읽은 거 번역해 줘」(카메라 눈이 마지막으로 읽은 글을 우리말로)
//   통역: 「통역해 줘」·「통역 시작」 — 마이크로 들리는 말을 한 마디씩 잘라 협회 서버(beonyeok.php → 재민)에 보냄.
//         외국말이면 우리말로 옮겨 길눈 목소리로, 우리말(이사장님 말씀)이면 상대의 말로 옮겨 그 나라 목소리로 크게 말함.
//         「통역 끝」·「통역 그만」이라고 하시면 끝. 3분 동안 아무 말이 없어도 끝. 길눈이 말하는 동안 들린 소리는 보내지 않음(제 목소리를 다시 옮기지 않게).
//   소리는 서버를 거쳐 재민에게 한 번 보내고 남기지 않음.
import AVFoundation
import Foundation

final class Tongyeok: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Tongyeok()

    static let eonMok: [(String, String, String)] = [   // (말 이름, 서버 코드, 목소리 언어)
        ("영어", "en", "en-US"), ("일본어", "ja", "ja-JP"), ("일어", "ja", "ja-JP"), ("중국어", "zh", "zh-CN"), ("스페인어", "es", "es-ES"),
        ("프랑스어", "fr", "fr-FR"), ("독일어", "de", "de-DE"), ("러시아어", "ru", "ru-RU"), ("베트남어", "vi", "vi-VN"), ("태국어", "th", "th-TH"),
        ("인도네시아어", "id", "id-ID"), ("아랍어", "ar", "ar-SA"), ("이탈리아어", "it", "it-IT"), ("포르투갈어", "pt", "pt-PT"), ("몽골어", "mn", "mn-MN"),
        ("필리핀어", "tl", "fil-PH"), ("힌디어", "hi", "hi-IN"), ("터키어", "tr", "tr-TR"), ("한국어", "ko", "ko-KR"), ("우리말", "ko", "ko-KR")
    ]
    static func moksoriEon(_ k: String) -> String { eonMok.first { $0.1 == k }?.2 ?? "en-US" }
    static func ireum(_ k: String) -> String { eonMok.first { $0.1 == k }?.0 ?? "외국어" }

    private let url = URL(string: "https://lvd.ada.or.kr/jeom/beonyeok.php")!
    private let synth = AVSpeechSynthesizer()
    private(set) var oegukMalJung = false
    private var oegukKkeutT = Date.distantPast

    override init() { super.init(); synth.delegate = self }

    // MARK: 말 알아듣기(MalHagi 에서)

    /// 번역·통역 말이면 처리하고 true
    func malBatgi(_ z: String, _ won: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        if dolda {
            if z.contains("통역끝") || z.contains("통역그만") || z.contains("통역멈춰") || z.contains("통역꺼") { kkeut("말씀"); dap("통역을 마칩니다.", false); return true }
        }
        if z.contains("통역") && !z.contains("통역사") && (z.contains("해줘") || z.contains("시작") || z.contains("켜") || z.contains("하자") || z.hasSuffix("통역")) && !z.contains("끝") && !z.contains("그만") {
            var mok = ""
            for e in Self.eonMok where e.1 != "ko" && z.contains(e.0) { mok = e.1; break }
            sijak(mok, dap); return true
        }
        let eonItda = Self.eonMok.contains { $0.1 != "ko" && z.contains($0.0 + "로") }
        guard (z.contains("번역") && !z.contains("번역가")) || (eonItda && (z.contains("뭐라고해") || z.contains("뭐라고하") || z.contains("어떻게말해") || z.contains("뭐야"))) else { return false }
        // 방금 읽은 것 번역
        if z.contains("방금") || z.contains("이글") || z.contains("읽은") || z.contains("이거") || z.contains("그거") || z.contains("간판") {
            let g = BogiNun.shared.majimak
            guard !g.isEmpty else { dap("카메라 눈이 아직 읽은 글이 없습니다. 카메라를 글에 대고 글 읽어 줘라고 하신 뒤 번역해 줘라고 하십시오.", false); return true }
            Girok.shared.namgi("beonyeok", ["jong": "banggeum"])
            dap("우리말로 옮기는 중입니다.", false)
            geul(g, mok: "ko") { r in
                guard let r else { dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
                dap(r.beon.isEmpty ? "옮길 외국 글이 없습니다." : "\(r.eonIreum.isEmpty ? "" : r.eonIreum + "를 ")우리말로 옮기면, \(r.beon)", false)
            }
            return true
        }
        // 「○○를 영어로 번역해 줘」·「○○ 영어로 뭐라고 해」
        var mok = ""
        var eonMal = ""
        for e in Self.eonMok where e.1 != "ko" && won.contains(e.0) { mok = e.1; eonMal = e.0; break }
        if mok.isEmpty && (z.contains("한국어로") || z.contains("우리말로")) { mok = "ko" }
        var g = won
        if !eonMal.isEmpty, let r = g.range(of: eonMal) { g = String(g[..<r.lowerBound]) }
        else if let r = g.range(of: "(한국어|우리말)", options: .regularExpression) { g = String(g[..<r.lowerBound]) }
        g = g.replacingOccurrences(of: #"(을|를|은|는)?\s*$"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"^(번역해\s*줘|번역)\s*"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        if mok.isEmpty { dap("어느 나라 말로 옮길까요? 예를 들어 감사합니다를 영어로 번역해 줘라고 말씀해 주십시오.", true); return true }
        if MalSajeon.ttuk(g).isEmpty { dap("옮길 말을 함께 말씀해 주십시오. 예를 들어 화장실이 어디예요를 \(Self.ireum(mok == "ko" ? "en" : mok))로 번역해 줘.", true); return true }
        Girok.shared.namgi("beonyeok", ["jong": "geul", "mok": mok, "geulja": g.count])
        geul(g, mok: mok) { r in
            guard let r, !r.beon.isEmpty else { dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
            if mok == "ko" { dap("우리말로는 \(r.beon)", false); return }
            dap("\(Self.ireum(mok))로는 이렇습니다.", false)
            self.oegukMal(r.beon, mok, gidarim: 1.6) {
                if !r.bareum.isEmpty { SoriEngine.shared.kkokMal("읽는 소리는 \(r.bareum)입니다. 다시 들으시려면 다시 말해 줘라고 하십시오.") }
            }
            self.majimakOeguk = (r.beon, mok)
        }
        return true
    }
    private(set) var majimakOeguk: (String, String)?
    func dasiOeguk() -> Bool {
        guard let m = majimakOeguk, Date().timeIntervalSince(oegukKkeutT) < 300 else { return false }
        oegukMal(m.0, m.1, gidarim: 0) {}
        return true
    }

    // MARK: 서버

    struct Gyeolgwa { let won: String; let eon: String; let eonIreum: String; let beon: String; let bareum: String }

    private func bonae(_ b: Data, _ gyeong: String, _ kkeut: @escaping (Gyeolgwa?, String) -> Void) {
        var r = URLRequest(url: url)
        r.httpMethod = "POST"; r.httpBody = b; r.timeoutInterval = 20
        r.setValue("multipart/form-data; boundary=\(gyeong)", forHTTPHeaderField: "Content-Type")
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            let ok = (o["ok"] as? Bool) == true
            let g = ok ? Gyeolgwa(won: o["won"] as? String ?? "", eon: o["eon"] as? String ?? "", eonIreum: o["eonIreum"] as? String ?? "",
                                  beon: o["beon"] as? String ?? "", bareum: o["bareum"] as? String ?? "") : nil
            DispatchQueue.main.async { kkeut(g, o["why"] as? String ?? (d == nil ? "tongsin" : "")) }
        }.resume()
    }

    func geul(_ t: String, mok: String, _ kkeut: @escaping (Gyeolgwa?) -> Void) {
        let gyeong = "by" + UUID().uuidString
        var b = Data()
        func kan(_ k: String, _ v: String) { b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".data(using: .utf8)!) }
        kan("dev", Girok.shared.dev); kan("a", "geul"); kan("mok", mok); kan("geul", String(t.prefix(2000)))
        b.append("--\(gyeong)--\r\n".data(using: .utf8)!)
        bonae(b, gyeong) { g, why in
            Girok.shared.namgi("beonyeok_dap", ["ok": g != nil, "why": why])
            kkeut(g)
        }
    }

    private func sori(_ wav: Data, mok: String, eon: String, _ kkeut: @escaping (Gyeolgwa?, String) -> Void) {
        let gyeong = "by" + UUID().uuidString
        var b = Data()
        func kan(_ k: String, _ v: String) { b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".data(using: .utf8)!) }
        kan("dev", Girok.shared.dev); kan("a", "sori"); kan("mok", mok); kan("eon", eon)
        b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"sori\"; filename=\"s.wav\"\r\nContent-Type: audio/wav\r\n\r\n".data(using: .utf8)!)
        b.append(wav); b.append("\r\n--\(gyeong)--\r\n".data(using: .utf8)!)
        bonae(b, gyeong, kkeut)
    }

    // MARK: 외국말 목소리

    private var oegukIhu: (() -> Void)?
    /// 외국말을 그 나라 목소리로 크게. 길눈 말이 끝나기를 gidarim 초까지 기다린 뒤
    func oegukMal(_ t: String, _ eon: String, gidarim: Double, _ ihu: @escaping () -> Void) {
        func malhagi() {
            let u = AVSpeechUtterance(string: t)
            u.voice = AVSpeechSynthesisVoice(language: Self.moksoriEon(eon))
            u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
            u.volume = 1.0
            oegukIhu = ihu
            oegukMalJung = true
            synth.speak(u)
        }
        var n = 0
        func gidarigi() {
            if SoriEngine.shared.malhaneunJung && Double(n) * 0.2 < 8 { n += 1; DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { gidarigi() }; return }
            malhagi()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + gidarim) { gidarigi() }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { oegukKkeut() }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) { oegukKkeut() }
    private func oegukKkeut() {
        DispatchQueue.main.async {
            self.oegukMalJung = false; self.oegukKkeutT = Date()
            let f = self.oegukIhu; self.oegukIhu = nil; f?()
        }
    }

    // MARK: 통역

    private(set) var dolda = false
    private var sangdae = ""          // 상대가 쓰는 말(처음에 정하지 않으셨으면 들리는 대로)
    private var naegaYeolm = false
    private let jamgeum = NSLock()
    private var _sori: [Float] = []
    private var _rate: Double = 0
    private var _malsori = 0            // 말소리가 이어진 칸 수(0.1초쯤)
    private var _joyong = 0
    private var _damneun = false
    private var bonaeneunJung = false
    private var majimakMalT = Date()
    private var sigye: Timer?

    func sijak(_ mok: String, _ dap: @escaping (String, Bool) -> Void) {
        guard AVAudioSession.sharedInstance().recordPermission == .granted else { dap("마이크를 쓸 수 없습니다. 설정에서 길눈의 마이크를 켜 주십시오.", false); return }
        if !mok.isEmpty { sangdae = mok }
        if dolda { dap("통역 중입니다." + (sangdae.isEmpty ? "" : " 상대는 \(Self.ireum(sangdae))입니다."), false); return }
        dolda = true
        majimakMalT = Date()
        Girok.shared.namgi("tongyeok_sijak", ["mok": sangdae])
        MalDeutgi.nokeumJung = true
        MalDeutgi.shared.nokeumBatgi = { [weak self] b in self?.batgi(b) }
        naegaYeolm = false
        if !MalDeutgi.shared.dolgoItda { naegaYeolm = MalDeutgi.shared.maikManYeolgi() }
        dap("통역을 시작합니다. 폰을 상대와 이사장님 사이에 두십시오. 상대가 말하면 우리말로 옮기고, 이사장님이 우리말로 말씀하시면 " + (sangdae.isEmpty ? "상대의 말" : Self.ireum(sangdae)) + "로 옮겨 크게 말합니다. 마치시려면 통역 끝이라고 하십시오.", false)
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.salpigi() }
    }

    func kkeut(_ kkadak: String) {
        guard dolda else { return }
        dolda = false
        sigye?.invalidate(); sigye = nil
        jamgeum.lock(); _damneun = false; _sori = []; jamgeum.unlock()
        MalDeutgi.shared.nokeumBatgi = nil
        MalDeutgi.nokeumJung = false
        if naegaYeolm && !Seoljeong.shared.haiGilnun { MalDeutgi.shared.meomchugi() }
        naegaYeolm = false
        Girok.shared.namgi("tongyeok_kkeut", ["kkadak": kkadak])
    }

    /// 길눈이 말하는 중이거나 막 끝난 때 — 이때 들린 소리는 담지 않음
    private var malHaneun: Bool { SoriEngine.shared.malhaneunJung || oegukMalJung || Date().timeIntervalSince(oegukKkeutT) < 0.6 || SoriEngine.shared.daehwaJung }

    private func batgi(_ buf: AVAudioPCMBuffer) {
        guard let ch = buf.floatChannelData, buf.frameLength > 0, buf.format.sampleRate > 0 else { return }
        let n = Int(buf.frameLength)
        var s: Float = 0
        for i in 0..<n { s += ch[0][i] * ch[0][i] }
        let rms = sqrt(s / Float(n))
        jamgeum.lock(); defer { jamgeum.unlock() }
        _rate = buf.format.sampleRate
        let keun = rms > 0.02
        if keun { _malsori += 1; _joyong = 0 } else { _joyong += 1 }
        if !_damneun && keun { _damneun = true; _sori = [] }
        if _damneun { _sori.append(contentsOf: UnsafeBufferPointer(start: ch[0], count: n)) }
        if !_damneun { _malsori = 0 }
    }

    private func salpigi() {
        guard dolda else { return }
        if malHaneun || bonaeneunJung {
            // 길눈이 말하는 동안 들린 것은 버림
            if malHaneun { jamgeum.lock(); _damneun = false; _sori = []; _malsori = 0; jamgeum.unlock() }
            majimakMalT = Date()
            return
        }
        if Date().timeIntervalSince(majimakMalT) > 180 { kkeut("joyong"); SoriEngine.shared.kkokMal("3분 동안 말이 없어 통역을 마칩니다."); return }
        jamgeum.lock()
        let r = _rate
        let gil = r > 0 ? Double(_sori.count) / r : 0
        // 말이 끝남: 0.9초쯤 조용하거나 20초가 넘음
        let kkeutna = _damneun && ((_joyong > 0 && silGil(r) >= 0.9) || gil > 20)
        var a: [Float] = []
        if kkeutna { a = _sori; _sori = []; _damneun = false }
        let malsori = _malsori
        if kkeutna { _malsori = 0 }
        jamgeum.unlock()
        guard kkeutna else { return }
        guard gil >= 0.6, malsori >= 3 else { return }   // 아주 짧은 소리(기침·문 소리)는 보내지 않음
        majimakMalT = Date()
        guard let wav = Self.wav16k(a, r) else { return }
        bonaeneunJung = true
        SoriEngine.shared.sori(.deutgi)
        sori(wav, mok: "ko", eon: sangdae) { [weak self] g, why in
            guard let self else { return }
            self.bonaeneunJung = false
            guard self.dolda else { return }
            guard let g else {
                SoriEngine.shared.kkokMal(why == "hando" ? "지금은 통역 한도가 찼습니다. 잠시 뒤 다시 말해 주십시오." : "알아듣지 못했습니다. 다시 말해 주십시오.")
                return
            }
            if g.won.isEmpty { return }
            Girok.shared.namgi("tongyeok_hanmadi", ["eon": g.eon, "geulja": g.won.count])
            if g.eon == "ko" {
                let z = MalSajeon.ttuk(g.won)
                if z.contains("통역끝") || z.contains("통역그만") || z.contains("통역멈춰") { self.kkeut("mal"); SoriEngine.shared.kkokMal("통역을 마칩니다."); return }
                // 이사장님 말씀 — 상대의 말로 옮겨 크게
                let mok = self.sangdae.isEmpty ? "en" : self.sangdae
                self.bonaeneunJung = true
                self.geul(g.won, mok: mok) { r in
                    self.bonaeneunJung = false
                    guard self.dolda, let r, !r.beon.isEmpty else { return }
                    self.oegukMal(r.beon, mok, gidarim: 0) {}
                }
            } else {
                if self.sangdae.isEmpty && !g.eon.isEmpty { self.sangdae = g.eon; SoriEngine.shared.kkokMal("상대는 \(g.eonIreum.isEmpty ? Self.ireum(g.eon) : g.eonIreum)로 말합니다.") }
                SoriEngine.shared.kkokMal(g.beon.isEmpty ? "알아듣지 못했습니다." : g.beon)
            }
        }
    }

    /// 끝에서부터 조용한 길이(초)
    private func silGil(_ r: Double) -> Double {
        guard r > 0, !_sori.isEmpty else { return 0 }
        let kan = Int(r * 0.05)
        var i = _sori.count, cho = 0.0
        while i - kan > 0 {
            var s: Float = 0
            for j in (i - kan)..<i { s += _sori[j] * _sori[j] }
            if sqrt(s / Float(kan)) > 0.02 { break }
            cho += 0.05; i -= kan
            if cho > 2 { break }
        }
        return cho
    }

    static func wav16k(_ a: [Float], _ r: Double) -> Data? {
        guard r > 0, a.count > 100 else { return nil }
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
        return d
    }
}
