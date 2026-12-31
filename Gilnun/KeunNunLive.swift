// 큰 눈 실시간 통로 — 길눈 2.516.0 (대클, 이사장님 12-24 17시 7분 「그래. 둘 다 한꺼번에는 못 고치니」)
// 메타 안경처럼 통로를 열어 두고 흘려보내는 방식:
//   1) 우리 서버(keunnun.php a=tonghaeng)에서 30분짜리 통행증과 16대 원칙 지시문만 받음 — 제미나이 열쇠는 폰에 오지 않음
//   2) 통행증으로 재민 실시간 통로(Live API 웹소켓)를 열고, 카메라 장면을 1초에 한 장꼴로 흘려보냄
//   3) 해설을 청할 때는 글 한 줄만 보냄 — 사진을 올리고 기다리는 시간이 없어 바로 대답이 시작됨
//   4) 글로 대답하는 모델이 아니면 소리 대답의 받아쓰기(글)를 받아 우리 목소리로 읽음
//   5) 통로가 막히거나 끊기면 다시 열고, 거듭 안 되면 이번에 켠 동안은 예전 방식(사진 한 장씩)으로 돌아감
import Foundation

final class KeunNunLive: NSObject, URLSessionWebSocketDelegate {
    static let shared = KeunNunLive()

    private let jul = DispatchQueue(label: "gilnun.keunnun.live")
    private lazy var ses = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
    private let seobeo = URL(string: "https://lvd.ada.or.kr/jeom/keunnun.php")!
    // 아래는 jul 에서만
    private var ws: URLSessionWebSocketTask?
    private var daegiWs: URLSessionWebSocketTask?   // 2.516.2 끊긴다는 알림을 받으면 먼저 여는 새 통로(준비되면 옮겨 탐)
    private var olgyeoTaja = false                     // 새 통로가 준비됐는데 대답을 받는 중 — 대답이 끝나면 옮겨 탐
    private var cheotTurn = true                       // 2.516.2 새 통로의 첫 해설은 앞 이야기 없이 처음부터
    private var kyeojim = false
    private var _junbi = false
    private var modal = "TEXT"
    private var dareunModal = false        // 한 가지 대답 방식이 안 되어 다른 방식으로 해 봄
    private var kkeut: [String: String] = [:]
    private var silpae = 0                 // 이번에 켠 동안 연달아 못 연 수
    private var an = false                 // 이번에 켠 동안은 예전 방식
    private var dap = ""                   // 받는 중인 대답
    private var dapT = Date()
    private var dapKkeut: ((String?, Int) -> Void)?
    private var apMal: ((String) -> Void)?   // 2.516.1 첫 문장(다칠 것·곳과 중심)이 오는 대로 먼저 읽음
    private var apNaeun = false
    private var saenggakKkeum = true          // 2.516.1 재민 속생각 끄기 — 통로가 이것 때문에 안 열리면 빼고 다시
    private var saenggak: [String: Any] = [:]
    private var tToken = 0
    private var yeollimT = Date()
    // 밖에서 읽음(어느 줄에서나 — 잠깐 어긋나도 탈 없음)
    private(set) var junbiBakk = false
    var junbi: Bool { junbiBakk }
    private(set) var sangtae = "datim"

    // MARK: 켜기·끄기

    func yeolgi() {
        jul.async {
            guard !self.kyeojim else { return }
            self.kyeojim = true; self.an = false; self.silpae = 0; self.dareunModal = false; self.saenggakKkeum = true
            self.tonghaengBatgi()
        }
    }

    func datgi() {
        jul.async {
            self.kyeojim = false
            self.kkeuneum(geurigo: nil)
            self.daegiWs?.cancel(with: .goingAway, reason: nil); self.daegiWs = nil; self.olgyeoTaja = false
            self.sangtae = "datim"
        }
    }

    /// 2.516.2 빈 대답이 이어지면 이 통로를 버리고 새로 엶(그동안은 사진 방식)
    func beorigo(_ why: String) {
        jul.async {
            guard self.kyeojim, !self.an else { return }
            Girok.shared.namgi("keunnun_live", ["beorim": why])
            self.kkeuneum(geurigo: nil)
            self.daegiWs?.cancel(with: .goingAway, reason: nil); self.daegiWs = nil
            self.jul.asyncAfter(deadline: .now() + 1) { self.tonghaengBatgi() }
        }
    }

    // MARK: 흘려보내기·청하기

    /// 카메라 장면 한 장(JPEG) — 통로가 열려 있을 때만
    func heullim(_ jpg: Data) {
        jul.async {
            guard self._junbi, let ws = self.ws else { return }
            let m: [String: Any] = ["realtimeInput": ["video": ["mimeType": "image/jpeg", "data": jpg.base64EncodedString()]]]
            self.bonae(ws, m)
        }
    }

    /// 해설 청하기 — 대답이 끝나면 kkeut(글, 걸린 ms). 통로가 끊겨 대답이 없으면 kkeut(nil, …)
    func cheong(jong: String, ijeon: String, apMal am: ((String) -> Void)? = nil, kkeut kk: @escaping (String?, Int) -> Void) {
        jul.async {
            guard self._junbi, let ws = self.ws else { kk(nil, 0); return }
            if let ap = self.dapKkeut { ap(nil, 0) }
            // 2.516.1 원칙은 처음 한 번이 아니라 해설을 청할 때마다 다시 짚음(통로에 쌓인 말투에 끌려가지 않게)
            var t = "지금 들어온 가장 최근 장면을 해설하십시오. 처음에 받은 칸 채우는 법과 원칙 그대로, JSON 하나로만 대답합니다(wiheom, cheot, sigye, geudaero). sigye의 mal은 'N시 방향'으로 시작하고 '보다' 계열 말과 '왼쪽·오른쪽'은 쓰지 않습니다.\n" + (self.kkeut[jong] ?? "")
            let cheot = self.cheotTurn; self.cheotTurn = false
            if KeunNun.bam { t += "지금은 어두운 곳이다(밤눈). 불빛(가로등·간판·차 불빛·신호등 색)과 그 시계 방향, 밝은 길과 어두운 곳, 불빛에 드러난 사람과 차를 먼저 말한다. 어두워 알 수 없는 것은 지어내지 말고 '어두워 알 수 없음'이라고 한다.\n" }
            if jong != "jasehi" { t += "sigye는 가장 중요한 것 두 칸까지만 넣는다. 글자를 읽을 때 말고는 우리말로만 쓴다.\n" }   // 2.516.19 짧게 답해 빨리 끝나게(할일장 대클 267번)
            if cheot { t += "이 통로에서 드리는 첫 해설이니, 앞 이야기 없이 처음부터 온전히 해설한다. geudaero는 false로 한다.\n" }
            if !ijeon.isEmpty && (jong == "gabyeoun" || jong == "cha") && !cheot {
                t += "바로 앞에 이렇게 해설해 드렸다: 「\(ijeon)」 — cheot는 늘 넣되, sigye에는 새로 생기거나 바뀐 것만 넣는다. 아무것도 달라지지 않았으면 geudaero를 true로 한다.\n"
            }
            self.dap = ""; self.dapT = Date(); self.dapKkeut = kk; self.apMal = am; self.apNaeun = false
            let m: [String: Any] = ["clientContent": ["turns": [["role": "user", "parts": [["text": t]]]], "turnComplete": true]]
            self.bonae(ws, m)
            // 12초 안에 끝나지 않으면 놓아 줌
            let n = self.tToken
            self.jul.asyncAfter(deadline: .now() + 15) {
                guard n == self.tToken, let k = self.dapKkeut, Date().timeIntervalSince(self.dapT) >= 14.5 else { return }
                self.dapKkeut = nil
                let d = self.dap.trimmingCharacters(in: .whitespacesAndNewlines)
                k(d.isEmpty ? nil : d, Int(Date().timeIntervalSince(self.dapT) * 1000))
                Girok.shared.namgi("keunnun_live", ["dap_neujeum": true, "geul": d.count])
            }
        }
    }

    // MARK: 2.516.1 칸으로 받은 해설을 우리 차례로 엮기 (이사장님 12-24 23시 38분) — 서버 kn_yeokgi와 같은 규칙
    // 다칠 수 있는 것 → 곳과 중심(cheot) → 12시부터 시계 방향(sigye). 재민이 무엇을 하든 이 차례와 시계 방향은 늘 지켜짐

    static func kanPulgi(_ g: String) -> [String: Any]? {
        guard let a = g.firstIndex(of: "{"), let b = g.lastIndex(of: "}"), a < b,
              let d = String(g[a...b]).data(using: .utf8), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        return o
    }

    /// 다 엮은 문장들. 앞의 몇 문장이 다칠 것·곳과 중심인지(apSu)도 줌
    static func yeokgi(_ k: [String: Any], jong: String) -> (mal: [String], apSu: Int) {
        if k["geudaero"] as? Bool == true { return (["그대로입니다."], 1) }
        var mal: [String] = []
        // 2.516.9 (할일장 대클 5번) 재민이 틀을 조금 다르게 줘도 받음 — 26일 빈 대답 25번의 까닭:
        //   위험이 글 하나(「어두워 알 수 없음」)로, 시계 칸이 글 목록·{"12시 방향": "…"} 모음·si 없는 {"mal": "…"}으로 온 것
        var wl: [String] = k["wiheom"] as? [String] ?? []
        if let w = k["wiheom"] as? String, !["없음", "false", "아니오", "없습니다"].contains(w.trimmingCharacters(in: .whitespaces)) { wl = [w] }
        for w in wl { let m = dadeum(w); if haeseolInga(m), !m.hasPrefix("어두워 알"), !m.hasPrefix("어두운 상태") { mal.append(m) } }
        if let c = k["cheot"] as? String { let m = dadeum(c); if haeseolInga(m) { mal.append(m) } }
        let apSu = mal.count
        var sg: [(Int, Int, String)] = []
        func siChatgi(_ t: String) -> Int { (t.range(of: #"^(1[0-2]|[1-9])시"#, options: .regularExpression).flatMap { Int(t[$0].dropLast()) }) ?? 0 }
        var kanDeul: [[String: Any]] = []
        if let a = k["sigye"] as? [Any] {
            for x in a {
                if let d = x as? [String: Any] { kanDeul.append(d) }
                else if let t = x as? String { kanDeul.append(["si": siChatgi(t), "mal": t]) }
            }
        } else if let d = k["sigye"] as? [String: Any] {
            for (ky, v) in d.sorted(by: { siChatgi($0.key) < siChatgi($1.key) }) { if let t = v as? String { kanDeul.append(["si": siChatgi(ky), "mal": t.hasPrefix(ky) ? t : "\(ky)에 " + t]) } }
        }
        for (i, x) in kanDeul.enumerated() {
            let mw = x["mal"] as? String ?? (x.values.first { $0 is String } as? String ?? "")
            var si = (x["si"] as? Int) ?? Int((x["si"] as? Double) ?? 0)
            if si == 0 { si = siChatgi(mw); if si == 0 { si = 12 } }
            var m = dadeum(mw)
            guard haeseolInga(m), (1...12).contains(si) else { continue }
            if m.range(of: #"^\d{1,2}시 방향"#, options: .regularExpression) == nil { m = "\(si)시 방향에 " + m }
            sg.append((si % 12, i, m))
        }
        // 2.516.4 과제 3 한 해설 안에서 같은 것을 두 번 말하지 않음(「한가운데에 흰색 승용차 … 12시 방향 네 걸음에 흰색 승용차」)
        func sok(_ m: String) -> String { m.replacingOccurrences(of: #"^\d{1,2}시 방향(에)?\s*([0-9]+|한|두|세|네|다섯)?\s*(걸음)?(에|쯤에)?\s*"#, with: "", options: .regularExpression).replacingOccurrences(of: " ", with: "") }
        let apSok = mal.map { $0.replacingOccurrences(of: " ", with: "") }
        var bon = Set<String>()
        sg = sg.filter { x in let k = sok(x.2); guard k.count >= 3, !bon.contains(k), !apSok.contains(where: { $0.contains(k) }) else { return false }; bon.insert(k); return true }
        sg = Array(sg.prefix(jong == "jasehi" ? 6 : 2))                       // 재민이 고른 중요한 것부터 몇 칸
        sg.sort { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 < $1.1 }                  // 말하는 차례는 12시부터 시계 방향
        mal += sg.map { $0.2 }
        return (mal, apSu)
    }

    /// 받는 중인 JSON에서 다칠 것과 cheot가 다 왔으면 그 앞부분 문장(먼저 읽을 것)
    static func apBubun(_ g: String) -> String? {
        guard let r = g.range(of: #""cheot"\s*:\s*"((?:[^"\\]|\\.)*)""#, options: .regularExpression) else { return nil }
        let jogak = String(g[r])
        guard let c = jogak.range(of: #":\s*""#, options: .regularExpression) else { return nil }
        var cheot = String(jogak[c.upperBound...]); cheot.removeLast()
        cheot = cheot.replacingOccurrences(of: "\\\"", with: "\"")
        var mal: [String] = []
        if let w = g.range(of: #""wiheom"\s*:\s*\[[^\]]*\]"#, options: .regularExpression),
           let a = g[w].firstIndex(of: "["), let d = String(g[w][a...]).data(using: .utf8),
           let l = try? JSONSerialization.jsonObject(with: d) as? [String] {
            mal += l.map { dadeum($0) }.filter { haeseolInga($0) }
        }
        let cm = dadeum(cheot); if haeseolInga(cm) { mal.append(cm) }
        return mal.isEmpty ? nil : mal.joined(separator: " ")
    }

    /// 2.516.4 과제 1(이사장님 12-25 「false.」를 27번 읽어 드린 일) — 우리말 해설 문장인가: 한글 네 자 넘고 칸 이름·참거짓 낱말 조각이 아닐 것
    static func haeseolInga(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if t == "그대로입니다." { return true }
        let jogak = ["true", "false", "null", "cheot", "sigye", "wiheom", "geudaero", "{", "}", "[", "]", "\""]
        var u = t
        for j in jogak { u = u.replacingOccurrences(of: j, with: "", options: .caseInsensitive) }
        let hangeul = u.unicodeScalars.filter { (0xAC00...0xD7A3).contains($0.value) }.count
        return hangeul >= 4
    }

    /// 16대 원칙 마지막 거름 — 시각 전제 말을 상태 서술로(서버 거름과 같음)
    static func dadeum(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "*", with: "").replacingOccurrences(of: "#", with: "")
        for (a, b) in [("이 보입니다", "이 있습니다"), ("가 보입니다", "가 있습니다"), ("보입니다", "있습니다"), ("이 보이는", "이 있는"), ("가 보이는", "가 있는"), ("보이는", "있는"), ("보이며", "있으며"), ("보이고", "있고"), ("보여요", "있습니다"), ("에서 바라보는 ", "의 "), ("에서 바라본 ", "의 "), ("바라보는 ", ""), ("바라본 ", ""), ("바라보며 ", ""), ("바라봅니다", "향합니다"),
                       ("왼쪽 9시 방향", "9시 방향"), ("오른쪽 3시 방향", "3시 방향"), ("왼쪽에", "9시 방향에"), ("오른쪽에", "3시 방향에"), ("왼편에", "9시 방향에"), ("오른편에", "3시 방향에")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        // 2.516.19 (할일장 대클 267번) 엉뚱하게 섞여 나오던 히브리·아랍·러시아 글자 낱말과 앞머리 「보행 모드」 같은 상태 말을 뺌
        t = t.split(separator: " ").filter { w in !w.unicodeScalars.contains { (0x0400...0x052F).contains($0.value) || (0x0590...0x06FF).contains($0.value) || (0x0900...0x0E7F).contains($0.value) } }.joined(separator: " ")
        t = t.replacingOccurrences(of: #"^(보행|드라이빙|상세|자동)\s?모드(입니다)?[.,:]?\s*"#, with: "", options: .regularExpression)
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        if let l = t.last, !".!?".contains(l), !t.isEmpty { t += "." }
        return t
    }

    // MARK: 통행증·통로 — jul

    private func tonghaengBatgi(daegi: Bool = false) {
        guard kyeojim, !an else { return }
        if !daegi { sangtae = "tonghaeng" }
        var r = URLRequest(url: seobeo)
        r.httpMethod = "POST"; r.timeoutInterval = 10
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let ang = Nun.shared.bakkatIneun ? "1" : "0"
        r.httpBody = "a=tonghaeng&kan=1&dev=\(Girok.shared.dev)&angyeong=\(ang)&malgil=\(Seoljeong.shared.malGili)".data(using: .utf8)   // 2.516.18 할일장 68 말 길이
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            self.jul.async { self.tonghaengDoem(o, daegi: daegi) }
        }.resume()
    }

    private func tonghaengDoem(_ o: [String: Any], daegi: Bool = false) {
        guard kyeojim else { return }
        if daegi && (ws == nil || !_junbi) { tonghaengDoem(o); return }   // 그사이 쓰던 통로가 끊겼으면 보통 열기로
        guard o["ok"] as? Bool == true, let tk = o["tonghaeng"] as? String, let wsu = o["ws"] as? String, let model = o["model"] as? String,
              let u = URL(string: wsu + "?access_token=" + (tk.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? tk)) else {
            let why = o["why"] as? String ?? "tongsin"
            Girok.shared.namgi("keunnun_live", ["tonghaeng_mot": why, "daegi": daegi])
            if daegi { return }                                     // 미리 열기는 못 해도 쓰던 통로가 끊길 때 다시 엶
            if why.hasPrefix("live_kkeojim") || why == "hando" || why == "kkeojim" || why == "yeolsoe" { an = true; sangtae = "an_" + why; return }
            mothaem("tonghaeng"); return
        }
        if !dareunModal { modal = (o["modal"] as? String) == "AUDIO" ? "AUDIO" : "TEXT" }
        kkeut = o["kkeut"] as? [String: String] ?? [:]
        saenggak = o["saenggak"] as? [String: Any] ?? [:]
        let sijo = o["sijo"] as? String ?? ""
        let w = ses.webSocketTask(with: u)
        if daegi { daegiWs = w }
        else { kkeuneum(geurigo: nil); ws = w; tToken += 1; yeollimT = Date(); sangtae = "yeoneun" }
        w.resume()
        var gen: [String: Any] = ["responseModalities": [modal], "temperature": 0.2]
        if modal == "TEXT" { gen["maxOutputTokens"] = 700 }
        if saenggakKkeum && !saenggak.isEmpty { gen["thinkingConfig"] = saenggak }
        var setup: [String: Any] = [
            "model": model,
            "generationConfig": gen,
            "systemInstruction": ["parts": [["text": sijo]]],
            // 2.516.1 통로 안에 쌓이는 장면을 줄임 — 6천 토큰이 넘으면 최근 2천 토큰만 남김(15분 만에 7배로 불던 일)
            "contextWindowCompression": ["triggerTokens": 6000, "slidingWindow": ["targetTokens": 2000]],
            "realtimeInputConfig": ["automaticActivityDetection": ["disabled": true]]
        ]
        if modal == "AUDIO" { setup["outputAudioTranscription"] = [String: Any]() }
        bonae(w, ["setup": setup])
        badgi(w)
        // 8초 안에 준비되지 않으면 못 연 것으로
        if daegi { jul.asyncAfter(deadline: .now() + 8) { if self.daegiWs === w { w.cancel(with: .goingAway, reason: nil); self.daegiSilpae("junbi_neujeum") } }; return }
        let n = tToken
        jul.asyncAfter(deadline: .now() + 8) { if n == self.tToken && !self._junbi && self.kyeojim { self.mothaem("junbi_neujeum") } }
    }

    private func bonae(_ w: URLSessionWebSocketTask, _ m: [String: Any]) {
        guard let d = try? JSONSerialization.data(withJSONObject: m), let s = String(data: d, encoding: .utf8) else { return }
        w.send(.string(s)) { e in if e != nil { self.jul.async { if w === self.ws { self.kkeunkim("bonae") } else if w === self.daegiWs { self.daegiSilpae("bonae") } } } }
    }

    private func badgi(_ w: URLSessionWebSocketTask) {
        w.receive { r in
            self.jul.async {
                guard w === self.ws || w === self.daegiWs else { return }
                switch r {
                case .failure: if w === self.ws { self.kkeunkim("badgi") } else { self.daegiSilpae("badgi") }
                case .success(let m):
                    var d: Data?
                    switch m { case .data(let x): d = x; case .string(let s): d = s.data(using: .utf8); @unknown default: break }
                    if let d, let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] { self.batEum(o, w) }
                    self.badgi(w)
                }
            }
        }
    }

    /// 미리 연 새 통로가 못 열림 — 쓰던 통로가 이미 끊겼으면 보통 방식으로 다시 엶
    private func daegiSilpae(_ why: String) {
        daegiWs = nil
        Girok.shared.namgi("keunnun_live", ["daegi_mot": why])
        if ws == nil && kyeojim { jul.asyncAfter(deadline: .now() + 1) { self.tonghaengBatgi() } }
    }

    /// 2.516.2 미리 연 새 통로로 옮겨 탐(쓰던 통로는 닫음)
    private func olgyeoTagi() {
        guard let w2 = daegiWs else { return }
        olgyeoTaja = false
        let ap = ws
        daegiWs = nil; ws = w2; tToken += 1; cheotTurn = true; _junbi = true; junbiBakk = true
        ap?.cancel(with: .goingAway, reason: nil)
        Girok.shared.namgi("keunnun_live", ["olgyeo_tam": true])
    }

    private func batEum(_ o: [String: Any], _ w: URLSessionWebSocketTask) {
        if o["setupComplete"] != nil {
            if w === daegiWs {                                   // 미리 연 새 통로가 준비됨
                Girok.shared.namgi("keunnun_live", ["daegi_yeollim": true, "ms": Int(Date().timeIntervalSince(yeollimT) * 1000)])
                if dapKkeut != nil { olgyeoTaja = true } else { olgyeoTagi() }
                return
            }
            _junbi = true; junbiBakk = true; silpae = 0; cheotTurn = true; sangtae = "yeollim_" + modal.lowercased()
            Girok.shared.namgi("keunnun_live", ["yeollim": true, "modal": modal, "ms": Int(Date().timeIntervalSince(yeollimT) * 1000)])
            return
        }
        guard w === ws else { return }                           // 미리 연 통로는 옮겨 타기 전까지 듣기만
        if let sc = o["serverContent"] as? [String: Any] {
            if let mt = sc["modelTurn"] as? [String: Any], let ps = mt["parts"] as? [[String: Any]] {
                for p in ps { if let t = p["text"] as? String, p["thought"] as? Bool != true, modal == "TEXT" { dap += t } }
            }
            if let ot = sc["outputTranscription"] as? [String: Any], let t = ot["text"] as? String { dap += t }
            if !apNaeun, let am = apMal, let ap = KeunNunLive.apBubun(dap) { apNaeun = true; am(ap) }
            if sc["turnComplete"] as? Bool == true || sc["generationComplete"] as? Bool == true && modal == "TEXT" {
                if let k = dapKkeut {
                    dapKkeut = nil
                    let d = dap.trimmingCharacters(in: .whitespacesAndNewlines)
                    k(d.isEmpty ? nil : d, Int(Date().timeIntervalSince(dapT) * 1000))
                }
                if olgyeoTaja { olgyeoTagi() }
            }
        }
        if let u = o["usageMetadata"] as? [String: Any] {
            Girok.shared.namgi("keunnun_live", ["in": u["promptTokenCount"] ?? 0, "out": u["responseTokenCount"] ?? u["candidatesTokenCount"] ?? 0, "saenggak": u["thoughtsTokenCount"] ?? 0, "geul": dap.count])
        }
        // 2.516.2 끊는다는 알림(구글은 10분쯤마다 끊고 60초쯤 앞서 알려 줌) — 바로 끊지 않고 새 통로를 먼저 열어 두었다가 옮겨 탐
        if o["goAway"] != nil {
            Girok.shared.namgi("keunnun_live", ["goaway": true])
            if daegiWs == nil { yeollimT = Date(); tonghaengBatgi(daegi: true) }
        }
    }

    // MARK: 끊김·못 엶 — jul

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        let why = reason.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        jul.async {
            if webSocketTask === self.daegiWs { self.daegiSilpae("close\(closeCode.rawValue)"); return }
            guard webSocketTask === self.ws else { return }
            Girok.shared.namgi("keunnun_live", ["datim": closeCode.rawValue, "why": String(why.prefix(160)), "junbi": self._junbi])
            self.kkeunkim("close\(closeCode.rawValue)")
        }
    }

    private func kkeunkim(_ why: String) {
        let ijeon = _junbi
        kkeuneum(geurigo: nil)
        guard kyeojim else { return }
        if ijeon, daegiWs != nil { Girok.shared.namgi("keunnun_live", ["kkeunkim": why, "daegi_itda": true]); return }   // 미리 연 통로가 곧 이어받음
        if ijeon { Girok.shared.namgi("keunnun_live", ["kkeunkim": why]); jul.asyncAfter(deadline: .now() + 1) { self.tonghaengBatgi() } }    // 쓰던 통로가 끊김 — 다시 엶
        else { mothaem(why) }
    }

    private func mothaem(_ why: String) {
        kkeuneum(geurigo: nil)
        guard kyeojim else { return }
        silpae += 1
        Girok.shared.namgi("keunnun_live", ["mot": why, "modal": modal, "silpae": silpae])
        if silpae == 1 && saenggakKkeum && !saenggak.isEmpty { saenggakKkeum = false }             // 2.516.1 먼저 속생각 끄기를 빼고 한 번 더
        else if !dareunModal { dareunModal = true; modal = modal == "TEXT" ? "AUDIO" : "TEXT" }   // 그다음 다른 대답 방식으로
        if silpae >= 4 { an = true; sangtae = "an_" + why; return }                                // 이번에 켠 동안은 예전 방식
        jul.asyncAfter(deadline: .now() + 2) { self.tonghaengBatgi() }
    }

    private func kkeuneum(geurigo: String?) {
        _junbi = false; junbiBakk = false
        if let k = dapKkeut { dapKkeut = nil; k(nil, 0) }
        ws?.cancel(with: .goingAway, reason: nil); ws = nil
        tToken += 1
    }
}
