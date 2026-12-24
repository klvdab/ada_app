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
            self.kyeojim = true; self.an = false; self.silpae = 0; self.dareunModal = false
            self.tonghaengBatgi()
        }
    }

    func datgi() {
        jul.async {
            self.kyeojim = false
            self.kkeuneum(geurigo: nil)
            self.sangtae = "datim"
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
    func cheong(jong: String, ijeon: String, kkeut kk: @escaping (String?, Int) -> Void) {
        jul.async {
            guard self._junbi, let ws = self.ws else { kk(nil, 0); return }
            if let ap = self.dapKkeut { ap(nil, 0) }
            var t = "지금 들어온 가장 최근 장면을 해설하십시오.\n" + (self.kkeut[jong] ?? "")
            if !ijeon.isEmpty && jong == "gabyeoun" {
                t += "12. 바로 앞에 이렇게 해설해 드렸다: 「\(ijeon)」 — 그대로인 것은 되풀이하지 말고 새로 생기거나 바뀐 것만 말한다. 바뀐 것이 없으면 '그대로입니다'라고만 한다.\n"
            }
            self.dap = ""; self.dapT = Date(); self.dapKkeut = kk
            let m: [String: Any] = ["clientContent": ["turns": [["role": "user", "parts": [["text": t]]]], "turnComplete": true]]
            self.bonae(ws, m)
            // 12초 안에 끝나지 않으면 놓아 줌
            let n = self.tToken
            self.jul.asyncAfter(deadline: .now() + 12) {
                guard n == self.tToken, let k = self.dapKkeut, Date().timeIntervalSince(self.dapT) >= 11.5 else { return }
                self.dapKkeut = nil
                let d = self.dap.trimmingCharacters(in: .whitespacesAndNewlines)
                k(d.isEmpty ? nil : d, Int(Date().timeIntervalSince(self.dapT) * 1000))
                Girok.shared.namgi("keunnun_live", ["dap_neujeum": true, "geul": d.count])
            }
        }
    }

    /// 16대 원칙 마지막 거름 — 시각 전제 말을 상태 서술로(서버 거름과 같음)
    static func dadeum(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "*", with: "").replacingOccurrences(of: "#", with: "")
        for (a, b) in [("이 보입니다", "이 있습니다"), ("가 보입니다", "가 있습니다"), ("보입니다", "있습니다"), ("이 보이는", "이 있는"), ("가 보이는", "가 있는"), ("보이는", "있는"), ("보이며", "있으며"), ("보이고", "있고")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: 통행증·통로 — jul

    private func tonghaengBatgi() {
        guard kyeojim, !an else { return }
        sangtae = "tonghaeng"
        var r = URLRequest(url: seobeo)
        r.httpMethod = "POST"; r.timeoutInterval = 10
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let ang = Nun.shared.bakkatIneun ? "1" : "0"
        r.httpBody = "a=tonghaeng&dev=\(Girok.shared.dev)&angyeong=\(ang)".data(using: .utf8)
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            self.jul.async { self.tonghaengDoem(o) }
        }.resume()
    }

    private func tonghaengDoem(_ o: [String: Any]) {
        guard kyeojim else { return }
        guard o["ok"] as? Bool == true, let tk = o["tonghaeng"] as? String, let wsu = o["ws"] as? String, let model = o["model"] as? String,
              let u = URL(string: wsu + "?access_token=" + (tk.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? tk)) else {
            let why = o["why"] as? String ?? "tongsin"
            Girok.shared.namgi("keunnun_live", ["tonghaeng_mot": why])
            if why.hasPrefix("live_kkeojim") || why == "hando" || why == "kkeojim" || why == "yeolsoe" { an = true; sangtae = "an_" + why; return }
            mothaem("tonghaeng"); return
        }
        if !dareunModal { modal = (o["modal"] as? String) == "AUDIO" ? "AUDIO" : "TEXT" }
        kkeut = o["kkeut"] as? [String: String] ?? [:]
        let sijo = o["sijo"] as? String ?? ""
        kkeuneum(geurigo: nil)
        let w = ses.webSocketTask(with: u)
        ws = w; tToken += 1; yeollimT = Date(); sangtae = "yeoneun"
        w.resume()
        var gen: [String: Any] = ["responseModalities": [modal], "temperature": 0.2]
        if modal == "TEXT" { gen["maxOutputTokens"] = 400 }
        var setup: [String: Any] = [
            "model": model,
            "generationConfig": gen,
            "systemInstruction": ["parts": [["text": sijo]]],
            "contextWindowCompression": ["slidingWindow": [String: Any]()],
            "realtimeInputConfig": ["automaticActivityDetection": ["disabled": true]]
        ]
        if modal == "AUDIO" { setup["outputAudioTranscription"] = [String: Any]() }
        bonae(w, ["setup": setup])
        badgi(w, tToken)
        // 8초 안에 준비되지 않으면 못 연 것으로
        let n = tToken
        jul.asyncAfter(deadline: .now() + 8) { if n == self.tToken && !self._junbi && self.kyeojim { self.mothaem("junbi_neujeum") } }
    }

    private func bonae(_ w: URLSessionWebSocketTask, _ m: [String: Any]) {
        guard let d = try? JSONSerialization.data(withJSONObject: m), let s = String(data: d, encoding: .utf8) else { return }
        w.send(.string(s)) { e in if e != nil { self.jul.async { if w === self.ws { self.kkeunkim("bonae") } } } }
    }

    private func badgi(_ w: URLSessionWebSocketTask, _ n: Int) {
        w.receive { r in
            self.jul.async {
                guard n == self.tToken, w === self.ws else { return }
                switch r {
                case .failure: self.kkeunkim("badgi")
                case .success(let m):
                    var d: Data?
                    switch m { case .data(let x): d = x; case .string(let s): d = s.data(using: .utf8); @unknown default: break }
                    if let d, let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] { self.batEum(o) }
                    self.badgi(w, n)
                }
            }
        }
    }

    private func batEum(_ o: [String: Any]) {
        if o["setupComplete"] != nil {
            _junbi = true; junbiBakk = true; silpae = 0; sangtae = "yeollim_" + modal.lowercased()
            Girok.shared.namgi("keunnun_live", ["yeollim": true, "modal": modal, "ms": Int(Date().timeIntervalSince(yeollimT) * 1000)])
            return
        }
        if let sc = o["serverContent"] as? [String: Any] {
            if let mt = sc["modelTurn"] as? [String: Any], let ps = mt["parts"] as? [[String: Any]] {
                for p in ps { if let t = p["text"] as? String, p["thought"] as? Bool != true, modal == "TEXT" { dap += t } }
            }
            if let ot = sc["outputTranscription"] as? [String: Any], let t = ot["text"] as? String { dap += t }
            if sc["turnComplete"] as? Bool == true || sc["generationComplete"] as? Bool == true && modal == "TEXT" {
                if let k = dapKkeut {
                    dapKkeut = nil
                    let d = dap.trimmingCharacters(in: .whitespacesAndNewlines)
                    k(d.isEmpty ? nil : d, Int(Date().timeIntervalSince(dapT) * 1000))
                }
            }
        }
        if let u = o["usageMetadata"] as? [String: Any] {
            Girok.shared.namgi("keunnun_live", ["in": u["promptTokenCount"] ?? 0, "out": u["responseTokenCount"] ?? u["candidatesTokenCount"] ?? 0])
        }
        if o["goAway"] != nil { kkeunkim("goaway") }
    }

    // MARK: 끊김·못 엶 — jul

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        let why = reason.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        jul.async {
            guard webSocketTask === self.ws else { return }
            Girok.shared.namgi("keunnun_live", ["datim": closeCode.rawValue, "why": String(why.prefix(160)), "junbi": self._junbi])
            self.kkeunkim("close\(closeCode.rawValue)")
        }
    }

    private func kkeunkim(_ why: String) {
        let ijeon = _junbi
        kkeuneum(geurigo: nil)
        guard kyeojim else { return }
        if ijeon { jul.asyncAfter(deadline: .now() + 1) { self.tonghaengBatgi() } }    // 쓰던 통로가 끊김(30분 끝 등) — 다시 엶
        else { mothaem(why) }
    }

    private func mothaem(_ why: String) {
        kkeuneum(geurigo: nil)
        guard kyeojim else { return }
        silpae += 1
        Girok.shared.namgi("keunnun_live", ["mot": why, "modal": modal, "silpae": silpae])
        if silpae == 1 { dareunModal = true; modal = modal == "TEXT" ? "AUDIO" : "TEXT" }   // 다른 대답 방식으로 한 번 더
        if silpae >= 3 { an = true; sangtae = "an_" + why; return }                       // 이번에 켠 동안은 예전 방식
        jul.asyncAfter(deadline: .now() + 2) { self.tonghaengBatgi() }
    }

    private func kkeuneum(geurigo: String?) {
        _junbi = false; junbiBakk = false
        if let k = dapKkeut { dapKkeut = nil; k(nil, 0) }
        ws?.cancel(with: .goingAway, reason: nil); ws = nil
        tToken += 1
    }
}
