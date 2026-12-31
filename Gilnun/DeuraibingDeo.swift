// 드라이빙 모드 더하기 — 2.504.0 (261212, 대클, 이사장님 승인 2026-12-12 「다 넣어야지」)
// 택시·남의 차를 타고 가시는 분이 기사님을 돕고, 돌아가는 길이나 요금에 속지 않도록:
//   ① 둘레 단속카메라(과속·신호·구간 단속, 제한 속도)·과속방지턱·휴게소·졸음쉼터 미리 알림 — 협회 서버 chaanjeon.php
//      (공공데이터포털 전국무인교통단속카메라·전국과속방지턱·전국휴게소정보·전국졸음쉼터 표준데이터)
//   ② 지금 달리는 속도와 앞쪽 단속카메라의 제한 속도 — 「지금 몇 킬로야」
//   ③ 다음 휴게소·졸음쉼터 — 「다음 휴게소 어디야」
//   ④ 택시 요금 세기(시간거리병산제·심야 할증·서울 시계외 할증) — 「택시 탔어」로 시작, 「택시비 얼마야」, 「택시 내렸어」
//      지역 요금표는 협회 서버 taxi_yogeum.json(고치면 앱을 새로 짓지 않아도 바로 쓰임)
//   운전을 시키는 말은 하지 않음. 방향은 시계 방향으로. 안드로이드 DeuraibingDeo.kt 와 같음.
import Combine
import Foundation

// MARK: ① 둘레 알림

final class DeuraibingAllim {
    static let shared = DeuraibingAllim()

    private struct Geot {
        let jong: String      // k 카메라, t 방지턱, h 휴게소·졸음쉼터
        let lat: Double, lon: Double
        let se: Int           // 단속구분 1 과속 2 신호 4 과속·신호
        let jehan: Int        // 제한 속도(0이면 모름)
        let gugan: String     // 구간 단속 1 시작 2 끝
        let guganM: Int
        let ireum: String     // 설치 장소·휴게소 이름
        let gareum: String    // 휴게소·졸음쉼터
        let bang: String      // 상행·하행
        var ki: String { String(format: "%@%.5f%.5f", jong, lat, lon) }
    }

    private var L: [Geot] = []
    private var batTtae = Date.distantPast
    private var batLat = 0.0, batLon = 0.0
    private var batneunJung = false
    private var malhan: [String: Date] = [:]
    private var teokTtae = Date.distantPast
    /// 앞쪽 가까운 단속카메라의 제한 속도(모르면 0)와 그 거리
    private(set) var apJehan = 0
    private(set) var apJehanM = 0.0

    private func dbl(_ v: Any?) -> Double { Chatgi.su(v) ?? 0 }

    private func batgi(_ la: Double, _ lo: Double) {
        guard !batneunJung else { return }
        batneunJung = true
        Task {
            var o: [String: Any]?
            if let d = try? await Tongsin.shared.get("chaanjeon.php", ["la": String(format: "%.5f", la), "lo": String(format: "%.5f", lo), "r": "2500"]), !d.badadunGeot {
                o = try? JSONSerialization.jsonObject(with: d.data) as? [String: Any]
            }
            await MainActor.run {
                self.batneunJung = false
                guard let o = o, (o["ok"] as? Bool) == true, let a = o["L"] as? [[Any]] else { return }
                self.L = a.compactMap { self.pulgi($0) }
                self.batTtae = Date(); self.batLat = la; self.batLon = lo
            }
        }
    }

    private func pulgi(_ x: [Any]) -> Geot? {
        guard let j = x.first as? String, x.count >= 4 else { return nil }
        let la = dbl(x[1]), lo = dbl(x[2])
        switch j {
        case "k" where x.count >= 9:
            return Geot(jong: "k", lat: la, lon: lo, se: Int(dbl(x[3])), jehan: Int(dbl(x[4])), gugan: (x[5] as? String) ?? "",
                        guganM: Int(dbl(x[6])), ireum: (x[7] as? String) ?? "", gareum: "", bang: "")
        case "t":
            return Geot(jong: "t", lat: la, lon: lo, se: 0, jehan: 0, gugan: "", guganM: 0, ireum: (x[3] as? String) ?? "", gareum: "", bang: "")
        case "h" where x.count >= 7:
            return Geot(jong: "h", lat: la, lon: lo, se: 0, jehan: 0, gugan: "", guganM: 0, ireum: (x[3] as? String) ?? "",
                        gareum: (x[4] as? String) ?? "", bang: (x[5] as? String) ?? "")
        default: return nil
        }
    }

    static func bangMal(_ b: String) -> String {
        for w in ["상행", "하행", "양방향"] where b.contains(w) { return w }
        return ""
    }

    static func mMal(_ m: Double) -> String {
        if m >= 1000 {
            let k = (m / 100).rounded() / 10
            return k == k.rounded() ? "\(Int(k))킬로미터" : "\(k)킬로미터"
        }
        return "\(max(50, Int((m / 50).rounded()) * 50))미터"
    }

    static func danSokMal(_ se: Int) -> String {
        switch se {
        case 1: return "과속 단속"
        case 2: return "신호 단속"
        case 4: return "과속과 신호 단속"
        default: return "단속"
        }
    }

    /// 차 안 안내 중(드라이빙 모드)에 위치가 올 때마다 — 할 말이 있으면 돌려줌
    func salpim(_ w: Wichi, _ head: Double) -> String? {
        let t = Date()
        let sokKm = w.sokdo * 3.6
        if t.timeIntervalSince(batTtae) > 25 || WichiEngine.geori(batLat, batLon, w.lat, w.lon) > 700 { batgi(w.lat, w.lon) }
        // 앞쪽(지금 가는 쪽 양옆 30도 안)만 — 방향을 모르면 알리지 않음
        guard head >= 0, sokKm >= 15 else { return nil }
        var jehan = 0, jehanM = 99999.0
        var mal: String?
        for g in L {
            let d = WichiEngine.geori(w.lat, w.lon, g.lat, g.lon)
            let b = WichiEngine.bangwi(w.lat, w.lon, g.lat, g.lon)
            var cha = abs(b - head).truncatingRemainder(dividingBy: 360); if cha > 180 { cha = 360 - cha }
            if cha > 30 || d < 20 { continue }
            if g.jong == "k" && g.jehan > 0 && d < jehanM && d < 1500 { jehan = g.jehan; jehanM = d }
            guard mal == nil, malhan[g.ki] == nil else { continue }
            switch g.jong {
            case "k":
                let ap = max(300, min(600, w.sokdo * 15))
                guard d <= ap else { continue }
                var m: String
                if g.gugan == "1" {
                    m = "\(DeuraibingAllim.mMal(d)) 앞부터 구간 단속입니다."
                    if g.guganM > 0 { m += " 구간 길이는 \(DeuraibingAllim.mMal(Double(g.guganM)))입니다." }
                    if g.jehan > 0 { m += " 제한 속도 \(g.jehan)킬로미터입니다." }
                } else if g.gugan == "2" {
                    m = "\(DeuraibingAllim.mMal(d)) 앞에서 구간 단속이 끝납니다."
                } else {
                    m = "\(DeuraibingAllim.mMal(d)) 앞 \(DeuraibingAllim.danSokMal(g.se)) 카메라입니다." + (g.jehan > 0 ? " 제한 속도 \(g.jehan)킬로미터," : "")
                    m += g.jehan > 0 ? " 지금 시속 \(Int(sokKm.rounded()))킬로미터입니다." : ""
                }
                malhan[g.ki] = t; mal = m
            case "t":
                guard d <= 90, sokKm <= 80, t.timeIntervalSince(teokTtae) > 15 else { continue }
                malhan[g.ki] = t; teokTtae = t
                mal = "곧 과속방지턱입니다."
            case "h":
                // 2.514.0 (261220) 서울 시내에서 「앙성휴게소」 — 공공 자료에 자리가 틀린 것과 택시·퀵서비스 쉼터가 섞여 있어, 고속도로 속도로 달릴 때만
                guard d <= 2000, d >= 500, sokKm >= 80, !["택시", "퀵", "승강장"].contains(where: { g.ireum.contains($0) }) else { continue }
                let bm = DeuraibingAllim.bangMal(g.bang)
                malhan[g.ki] = t
                mal = "\(DeuraibingAllim.mMal(d)) 앞에 \(g.ireum)" + (bm.isEmpty ? "" : "(\(bm))") + "가 있습니다."
            default: break
            }
        }
        apJehan = jehan; apJehanM = jehan > 0 ? jehanM : 0
        // 오래된 알림 기록은 10분 뒤 지움(같은 길을 다시 지날 때 다시 알리게)
        if malhan.count > 200 { malhan = malhan.filter { t.timeIntervalSince($0.value) < 600 } }
        if let m = mal { Girok.shared.namgi("deuraibing_dulle", ["mal": m]) }
        return mal
    }

    /// 「지금 몇 킬로야」
    func sokdoMal() -> String {
        guard let w = WichiEngine.shared.jigeum, Date().timeIntervalSince(w.ttae) < 20 else {
            return "지금 자리를 잡지 못해 속도를 알 수 없습니다."
        }
        let km = Int((w.sokdo * 3.6).rounded())
        var m = km < 3 ? "지금은 서 있습니다." : "지금 시속 \(km)킬로미터입니다."
        if apJehan > 0 { m += " 앞쪽 \(DeuraibingAllim.mMal(apJehanM)) 단속카메라의 제한 속도는 \(apJehan)킬로미터입니다." }
        Girok.shared.namgi("deuraibing_sokdo", ["km": km, "jehan": apJehan])
        return m
    }

    /// 「다음 휴게소 어디야」, 「졸음쉼터 어디야」
    func hyugeMal(swimteoMan: Bool) async -> String {
        guard let w = WichiEngine.shared.jigeum else { return "지금 자리를 알 수 없어 휴게소를 찾지 못했습니다." }
        guard let d = try? await Tongsin.shared.get("chaanjeon.php", ["jong": "h", "la": String(format: "%.5f", w.lat), "lo": String(format: "%.5f", w.lon)]),
              !d.badadunGeot, let o = try? JSONSerialization.jsonObject(with: d.data) as? [String: Any],
              let a = o["L"] as? [[Any]] else { return "지금은 휴게소 자료를 받지 못했습니다. 조금 뒤에 다시 말씀해 주십시오." }
        let head = (w.banghyang >= 0 && w.sokdo > 3) ? w.banghyang : -1
        var hyu: (Geot, Double)?, swim: (Geot, Double)?
        for x in a {
            guard let g = pulgi(x) else { continue }
            let dd = WichiEngine.geori(w.lat, w.lon, g.lat, g.lon)
            if head >= 0 {
                let b = WichiEngine.bangwi(w.lat, w.lon, g.lat, g.lon)
                var cha = abs(b - head).truncatingRemainder(dividingBy: 360); if cha > 180 { cha = 360 - cha }
                if cha > 45 { continue }
            }
            if g.gareum == "졸음쉼터" { if swim == nil || dd < swim!.1 { swim = (g, dd) } }
            else if hyu == nil || dd < hyu!.1 { hyu = (g, dd) }
        }
        func jul(_ p: (Geot, Double)) -> String {
            let bm = DeuraibingAllim.bangMal(p.0.bang)
            return DeuraibingAllim.mMal(p.1) + (head < 0 ? " 떨어진 " : " 앞 ") + p.0.ireum + (bm.isEmpty ? "" : "(\(bm))")
        }
        var m = ""
        if !swimteoMan { m = hyu.map { "다음 휴게소는 \(jul($0))입니다." } ?? "60킬로미터 안에 앞쪽 휴게소가 없습니다." }
        if let s = swim { m += (m.isEmpty ? "" : " ") + "가까운 졸음쉼터는 \(jul(s))입니다." }
        else if swimteoMan { m = "60킬로미터 안에 앞쪽 졸음쉼터가 없습니다." }
        if head < 0 { m += " 차가 달리는 쪽을 아직 몰라 가까운 차례로 말씀드렸습니다." }
        Girok.shared.namgi("deuraibing_hyuge", ["mal": m])
        return m
    }
}

// MARK: ④ 택시 요금 세기

final class TaxiMiteo {
    static let shared = TaxiMiteo()

    struct Pyo {
        var gibon = 4800.0, gibonM = 1600.0, danM = 131.0, danCho = 30.0
        var yagan: [[Int]] = [[22, 23, 20], [23, 2, 40], [2, 4, 20]]
        var sigyeoe = 0.0
        var bigo = ""
    }

    private(set) var doljung = false
    private var pyo = Pyo()
    private var sido = ""
    private var sijakTtae = Date()
    private var yogeum = 0.0          // 할증까지 붙은 요금
    private var gachiM = 0.0           // 거리로 바꾼 쌓인 값(시간도 거리로 바꿈)
    private var dalinM = 0.0           // 실제 달린 거리
    private var danSu = 0              // 기본 거리 넘어 붙은 단위 수
    private var ap: Wichi?
    private var ssak: AnyCancellable?
    private var pyoModu: [String: Any] = [:]

    private static let jeojangKi = "gn.taxiYogeumPyo"

    private func pyoBatgi() async {
        if let d = try? await Tongsin.shared.get("taxi_yogeum.json", ["t": String(Int(Date().timeIntervalSince1970 / 3600))]), !d.badadunGeot,
           let o = try? JSONSerialization.jsonObject(with: d.data) as? [String: Any] {
            pyoModu = o
            UserDefaults.standard.set(d.data, forKey: TaxiMiteo.jeojangKi)
        } else if let d = UserDefaults.standard.data(forKey: TaxiMiteo.jeojangKi),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
            pyoModu = o
        }
    }

    private func pyoGoreugi(_ sd: String) -> Pyo {
        let jy = pyoModu["jiyeok"] as? [String: Any]
        let o = (jy?[sd] as? [String: Any]) ?? (pyoModu["gita"] as? [String: Any])
        var p = Pyo()
        guard let o = o else { p.bigo = "요금표를 받지 못해 서울 요금으로 어림"; return p }
        p.gibon = Chatgi.su(o["gibon"]) ?? p.gibon
        p.gibonM = Chatgi.su(o["gibonM"]) ?? p.gibonM
        p.danM = Chatgi.su(o["danM"]) ?? p.danM
        p.danCho = Chatgi.su(o["danCho"]) ?? p.danCho
        p.yagan = (o["yagan"] as? [[Any]])?.map { $0.map { Int(Chatgi.su($0) ?? 0) } } ?? p.yagan
        p.sigyeoe = Chatgi.su(o["sigyeoe"]) ?? 0
        p.bigo = (o["bigo"] as? String) ?? ""
        if jy?[sd] == nil { p.bigo = (o["bigo"] as? String) ?? "이 지역 요금표가 아직 없어 어림" }
        return p
    }

    /// 지금 시각의 심야 할증(퍼센트)
    private func yaganPro(_ t: Date) -> Double {
        let h = Calendar.current.component(.hour, from: t)
        for y in pyo.yagan where y.count >= 3 {
            let s = y[0], e = y[1]
            let an = s < e ? (h >= s && h < e) : (h >= s || h < e)
            if an { return Double(y[2]) }
        }
        return 0
    }

    private func sigyeoePro() -> Double {
        guard pyo.sigyeoe > 0, let j = JiyeokEngine.shared.majimak else { return 0 }
        return j.sido != sido ? pyo.sigyeoe : 0
    }

    private static func baegwon(_ w: Double) -> Int { Int((w / 100).rounded()) * 100 }

    static func wonMal(_ w0: Double) -> String {
        let w = baegwon(w0)
        if w < 10000 { return "\(w.formatted())원" }
        let man = w / 10000, na = w % 10000
        return "\(man)만" + (na > 0 ? " \(na.formatted())" : "") + "원"
    }

    func sijak() {
        if doljung { return }
        doljung = true
        sido = JiyeokEngine.shared.majimak?.sido ?? ""
        sijakTtae = Date()
        gachiM = 0; dalinM = 0; danSu = 0; ap = nil
        Task {
            await pyoBatgi()
            await MainActor.run {
                self.pyo = self.pyoGoreugi(self.sido)
                self.yogeum = self.pyo.gibon * (1 + self.yaganPro(Date()) / 100)
                Girok.shared.namgi("taxi_sijak", ["sido": self.sido, "gibon": self.pyo.gibon])
            }
        }
        ssak = WichiEngine.shared.$jigeum.compactMap { $0 }.receive(on: DispatchQueue.main).sink { [weak self] w in self?.batgi(w) }
    }

    private func batgi(_ w: Wichi) {
        guard doljung else { return }
        defer { if !w.jjimjak { ap = w } }
        guard let a = ap, !w.jjimjak else { return }
        let dt = min(30, max(0, w.ttae.timeIntervalSince(a.ttae)))
        if dt <= 0 { return }
        var d = WichiEngine.geori(a.lat, a.lon, w.lat, w.lon)
        // 2.516.19 (할일장 대클 138·178번) 폰이 빠르기를 안 주면(0) 달린 거리는 느는데 요금이 기본에서 안 오르던 일 — 자리가 오차보다 넉넉히 옮겨졌으면 거리와 때로 빠르기를 셈
        let v = w.sokdo < 1 && d >= max(15, w.ochae) && d / dt <= 45 ? d / dt : w.sokdo
        // 서 있을 때 위치가 흔들려 거리가 붙지 않게, 빠르기로 잰 거리를 넘지 않게
        if v < 1 && d < 15 { d = 0 }
        if v > 0 { d = min(d, v * dt * 1.5 + 5) }
        dalinM += d
        let gijun = pyo.danM / pyo.danCho      // 병산 기준 빠르기(초속 미터) — 서울 131/30 = 시속 15.72킬로미터
        let deo = v >= gijun ? d : dt * gijun
        gachiM += deo
        // 기본 거리를 넘으면 거리 단위(서울 131미터)마다 100원 — 서울 5킬로미터면 (5000-1600)/131 = 25단위, 4,800원 + 2,500원
        let saeSu = gachiM > pyo.gibonM ? Int(floor((gachiM - pyo.gibonM) / pyo.danM)) : 0
        if saeSu > danSu {
            let pro = yaganPro(w.ttae) + sigyeoePro()
            yogeum += Double(saeSu - danSu) * 100 * (1 + min(60, pro) / 100)
            danSu = saeSu
        }
    }

    /// 「택시비 얼마야」
    func jigeumMal() -> String {
        guard doljung else {
            return "택시 요금은 지금 세고 있지 않습니다. 택시에 타시면서 택시 탔어라고 말씀하시면 그때부터 셉니다. 가실 곳이 정해져 있으면 길 미리 들려 줘라고 하셔도 어림 요금을 들려 드립니다."
        }
        let bun = Int((Date().timeIntervalSince(sijakTtae) / 60).rounded())
        var m = "지금까지 약 \(TaxiMiteo.wonMal(yogeum))입니다. \(DeuraibingAllim.mMal(dalinM)), \(bun)분 달렸습니다."
        if (pyoModu["jiyeok"] as? [String: Any])?[sido] == nil { m += " 이 지역 요금표가 아직 없어 어림한 요금입니다." }
        Girok.shared.namgi("taxi_jigeum", ["won": TaxiMiteo.baegwon(yogeum), "m": Int(dalinM), "bun": bun])
        return m
    }

    /// 「택시 내렸어」 — 다 센 요금을 말하고 멈춤
    func kkeut(jadong: Bool = false) -> String {
        guard doljung else { return jadong ? "" : "택시 요금은 세고 있지 않았습니다." }
        doljung = false
        ssak = nil
        let bun = Int((Date().timeIntervalSince(sijakTtae) / 60).rounded())
        let w = TaxiMiteo.baegwon(yogeum)
        Girok.shared.namgi("taxi_kkeut", ["won": w, "m": Int(dalinM), "bun": bun, "sido": sido])
        return "택시 요금은 길눈 셈으로 약 \(TaxiMiteo.wonMal(yogeum))입니다. \(DeuraibingAllim.mMal(dalinM)), \(bun)분 달렸습니다. 폰 위치로 센 것이라 몇백 원 다를 수 있습니다. 미터기 요금이 이보다 훨씬 많으면 기사님께 여쭤 보십시오."
    }
}
