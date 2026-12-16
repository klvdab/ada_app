// 2.502.0 (261206 대클, 이사장님 승인 「그래」) 버스 타기 — 타실 버스 하나만 지켜보고, 버스 안에서는 정류장마다 알림.
//   12-06 저녁 종각 정류장에서 「버스로」를 고르신 뒤 길눈이 오는 버스 서른 대를 한 덩이로 길게 읽고는 10분 동안 아무 말이 없었고,
//   그 사이 화면을 만지시다 안내가 꺼져 버스 안에서는 정류장 안내가 하나도 없던 일(「눈깔 튀어나오는지 알았어」).
//   1) 정류장에 닿으면 「몇 번 버스를 타십니까?」를 여쭙고, 말씀하신 버스만 1분마다(바뀌었을 때) 「몇 정거장 전, 몇 분 뒤」, 곧 오면 바로 알림.
//   2) 버스가 움직이면(빠르기) 버스 안으로 바꾸어, 앞쪽 정류장 가운데 그 버스가 서는 곳을 「이번 정류장은 ○○입니다」로 알리고,
//      목적지 둘레에서 그 버스가 서는 정류장(내리실 곳)이 다음이면 「다음 정류장에서 내리십니다. 하차 벨을 누르십시오」.
//   나스: beoseu.php a=douchak(오는 버스), a=jinan(앞쪽 정류장 — 서울시 정류소 자리와 정류소별 서는 버스로 셈), a=naeril(내리실 정류장)
import Foundation

final class BeoseuTagi {
    static let shared = BeoseuTagi()

    enum Sangtae { case eopseum, beonhoMureum, gidarim, tago }
    private(set) var sangtae: Sangtae = .eopseum
    private(set) var noseon = ""
    private var jr: Jeongryujang?
    private var mok: (lat: Double, lon: Double, ireum: String)?
    private var naeril: (nm: String, no: String, lat: Double, lon: Double)?
    private var sigye: Timer?
    private var majimakMal = ""
    private var majimakMalTtae = Date.distantPast
    private var gotMalSu = 0
    private var ppareunSu = 0
    private var allin: Set<String> = []
    private var dahamAllim = false
    private var jinanTtae = Date.distantPast

    /// 정류장에 닿음 — 타실 버스를 여쭘(이미 정하셨으면 그 버스를 바로 지켜봄)
    func jeongryujangDochak(_ j: Jeongryujang, mokLat: Double, mokLon: Double, mokIreum: String) {
        jr = j
        mok = (mokLat, mokLon, mokIreum)
        if !noseon.isEmpty && sangtae != .tago {
            gidarimSijak()
            return
        }
        sangtae = .beonhoMureum
        Girok.shared.namgi("beoseu_beonho_mureum", ["jr": j.ireum])
        MalHagi.shared.beoseuBeonhoMutgi("\(j.ireum) 정류장입니다. 타실 버스 번호를 말씀해 주십시오. 오는 버스를 모두 들으시려면 오는 버스 다라고 하십시오.")
    }

    /// 말에서 버스 번호를 찾음 — 「7212번」, 「칠이일이」는 아직 못 받음, 「471번 탈 거야」
    static func beonhoChatgi(_ z: String) -> String? {
        let t = z.replacingOccurrences(of: " ", with: "")
        guard let r = t.range(of: "(N|n|엔|새벽|급행|간선|지선|마을)?[0-9]{2,4}(-[0-9])?", options: .regularExpression) else { return nil }
        var s = String(t[r])
        s = s.replacingOccurrences(of: "엔", with: "N").replacingOccurrences(of: "n", with: "N")
        s = s.replacingOccurrences(of: "간선", with: "").replacingOccurrences(of: "지선", with: "").replacingOccurrences(of: "마을", with: "")
        return s
    }

    /// 타실 버스를 정함 — 정류장을 모르면 가까운 정류장을 찾아 씀
    func beonhoJeong(_ n: String) {
        noseon = n
        Girok.shared.namgi("beoseu_beonho", ["noseon": n])
        if jr != nil {
            gidarimSijak()
            return
        }
        guard let w = WichiEngine.shared.jigeum else {
            SoriEngine.shared.mal("\(n)번을 지켜보겠습니다. 자리를 잡는 대로 가까운 정류장을 찾겠습니다.", .annae)
            return
        }
        Task { @MainActor [weak self] in
            let l = await Beoseu.gakkaun(w.lat, w.lon) ?? []
            guard let self = self else { return }
            if let j = l.first {
                self.jr = j
                self.gidarimSijak()
            } else {
                SoriEngine.shared.mal("가까운 정류장을 찾지 못했습니다.", .annae)
            }
        }
    }

    /// 오는 버스를 모두 읽음(물으실 때만)
    func moduIlgi() {
        guard let j = jr else { SoriEngine.shared.mal("정류장을 아직 모릅니다.", .annae); return }
        Task {
            let m = await Beoseu.douchak(j)
            SoriEngine.shared.mal(m, .jeongbo)
        }
    }

    // MARK: 정류장에서 기다림

    private func gidarimSijak() {
        guard let j = jr else { return }
        sangtae = .gidarim
        gotMalSu = 0
        ppareunSu = 0
        majimakMal = ""
        allin = []
        dahamAllim = false
        SoriEngine.shared.mal("\(noseon)번을 지켜보겠습니다. 오면 바로 알려 드리고, 타시면 정류장마다 알려 드립니다.", .annae)
        if let m = mok {
            let n = noseon
            Task { @MainActor [weak self] in
                let o = await Chatgi.json("beoseu.php", ["a": "naeril", "noseon": n,
                                                          "lat": String(format: "%.6f", m.lat), "lon": String(format: "%.6f", m.lon)])
                guard let self = self, let l = o?["jeong"] as? [[String: Any]], let x = l.first,
                      let la = Chatgi.su(x["lat"]), let lo = Chatgi.su(x["lon"]) else { return }
                self.naeril = ((x["nm"] as? String) ?? "", (x["no"] as? String) ?? "", la, lo)
                Girok.shared.namgi("beoseu_naeril", ["nm": self.naeril?.nm ?? "", "jr": j.ireum])
            }
        }
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.dolgi() }
        }
        dolgi()
    }

    private func dolgi() {
        if sangtae == .gidarim { gidarimSalpim() } else if sangtae == .tago { taneunSalpim() }
    }

    private func gidarimSalpim() {
        guard let j = jr else { return }
        // 버스가 움직이면(초속 5미터 넘게 두 번) 타신 것으로 봄
        if let w = WichiEngine.shared.jigeum, w.sokdo > 5, !w.georeumChu {
            ppareunSu += 1
            if ppareunSu >= 2 { taneunSijak(); return }
        } else { ppareunSu = 0 }
        var q = ["a": "douchak", "lat": String(format: "%.6f", j.lat), "lon": String(format: "%.6f", j.lon), "nm": j.ireum]
        if !j.no.isEmpty { q["no"] = j.no }
        let n = noseon
        Task { @MainActor [weak self] in
            let o = await Chatgi.json("beoseu.php", q)
            guard let self = self, self.sangtae == .gidarim, self.noseon == n else { return }
            let rows = (o?["rows"] as? [[String: Any]]) ?? []
            guard let r = rows.first(where: { ($0["noseon"] as? String)?.replacingOccurrences(of: " ", with: "") == n }) else {
                if self.majimakMal.isEmpty {
                    self.majimakMal = "eopseum"
                    SoriEngine.shared.mal("이 정류장에 \(n)번 도착 정보가 없습니다. 번호가 맞는지, 길 건너 정류장인지 살펴 주십시오. 오는 버스를 모두 들으시려면 오는 버스 다라고 하십시오.", .annae)
                }
                return
            }
            // 서울은 「n분m초후[k번째 전]」, 서울 밖은 초(cho)·정거장 수(jeon)
            var mal = ""
            var got = false
            if let c = r["cheot"] as? String {
                got = c.contains("곧 도착") || c.contains("전역 출발") || (c.range(of: "^[0-9]+초후", options: .regularExpression) != nil)
                if let m = c.range(of: "([0-9]+)분", options: .regularExpression) { mal = "약 " + String(c[m]).replacingOccurrences(of: "분", with: "") + "분 뒤" }
                if let k = c.range(of: "\\[([0-9]+)번째 전\\]", options: .regularExpression) {
                    let su = String(c[k]).filter { $0.isNumber }
                    mal = su + "정거장 전" + (mal.isEmpty ? "" : ", " + mal)
                }
                if c.contains("운행종료") { mal = "운행이 끝났습니다" }
                if c.contains("출발대기") { mal = "아직 출발 전입니다" }
            } else if let s = Chatgi.su(r["cho"]) {
                got = s < 60
                mal = (s < 60 ? "곧 도착" : "약 \(Int(s) / 60)분 뒤")
                if let jn = Chatgi.su(r["jeon"]), jn >= 0 { mal = "\(Int(jn))정거장 전, " + mal }
            }
            if (r["jeosang1"] as? Bool) == true || (r["jeosang"] as? Bool) == true { mal += ", 저상버스" }
            if got {
                self.gotMalSu += 1
                if self.gotMalSu <= 3 {
                    SoriEngine.shared.mal(self.gotMalSu == 1 ? "\(n)번이 곧 도착합니다. 정류장 앞쪽에서 기다리십시오."
                                                              : "\(n)번이 곧 들어옵니다.", .gyeonggo)
                    Jindong.dochak()
                }
                return
            }
            self.gotMalSu = 0
            guard !mal.isEmpty else { return }
            // 바뀌었을 때만, 그래도 1분에 한 번은 넘지 않게
            if mal != self.majimakMal && Date().timeIntervalSince(self.majimakMalTtae) > 55 {
                self.majimakMal = mal
                self.majimakMalTtae = Date()
                SoriEngine.shared.mal("\(n)번, \(mal)입니다.", .annae)
            }
        }
    }

    // MARK: 버스 안

    private func taneunSijak() {
        sangtae = .tago
        allin = []
        dahamAllim = false
        Girok.shared.namgi("beoseu_tam", ["noseon": noseon])
        let ne = naeril.map { " 내리실 정류장은 \($0.nm)입니다." } ?? ""
        SoriEngine.shared.mal("\(noseon)번에 타신 것으로 보입니다. 정류장마다 알려 드리겠습니다.\(ne)", .annae)
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 8, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.dolgi() }
        }
    }

    private func taneunSalpim() {
        guard let w = WichiEngine.shared.jigeum, !w.georeumChu, w.ochae <= 60 else { return }
        // 내리실 정류장 가까이 — 하차 알림
        if let nr = naeril {
            let d = WichiEngine.geori(w.lat, w.lon, nr.lat, nr.lon)
            if d <= 60 && !allin.contains("naeril_dochak") {
                allin.insert("naeril_dochak")
                SoriEngine.shared.mal("\(nr.nm) 정류장입니다. 여기서 내리십시오.", .gyeonggo)
                Jindong.dochak()
                DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in self?.kkeut(mal: false) }
                return
            }
            // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 서울 밖처럼 앞쪽 정류장 자료가 없어
            //   「다음 정류장에서 내리십니다」가 나오지 않을 때를 위해, 내리실 정류장 400미터 안에 들면 알람(한 정거장 남짓 앞)
            if d <= 400 && !dahamAllim && allin.insert("naerim_allam").inserted {
                Jindong.naerimJeon()
                SoriEngine.shared.mal("곧 내리실 \(nr.nm) 정류장입니다. 하차 벨을 누를 준비를 하십시오.", .annae)
                Girok.shared.namgi("beoseu_naerim_allam", ["nm": nr.nm, "m": Int(d)])
            }
        }
        guard Date().timeIntervalSince(jinanTtae) > 12 else { return }
        jinanTtae = Date()
        let head = w.jinhaeng >= 0 ? w.jinhaeng : w.banghyang
        let n = noseon
        Task { @MainActor [weak self] in
            let o = await Chatgi.json("beoseu.php", ["a": "jinan", "noseon": n, "head": String(format: "%.0f", head),
                                                     "lat": String(format: "%.6f", w.lat), "lon": String(format: "%.6f", w.lon)])
            guard let self = self, self.sangtae == .tago, let l = o?["jeong"] as? [[String: Any]], let ap = l.first,
                  let nm = ap["nm"] as? String, let m = Chatgi.su(ap["m"]) else { return }
            let no = (ap["no"] as? String) ?? nm
            let ne = self.naeril
            // 이번 정류장 — 앞 150미터 안에 들면 한 번
            if m <= 150 && !self.allin.contains(no) {
                self.allin.insert(no)
                var mal = "이번 정류장은 \(nm)입니다."
                if let ne = ne, ne.no == no {
                    mal += " 내리실 정류장입니다. 하차 벨을 누르십시오."
                } else if l.count > 1, let dum = l[1]["nm"] as? String {
                    mal += " 다음은 \(dum)입니다."
                    if let ne = ne, (l[1]["no"] as? String) == ne.no {
                        mal += " 다음 정류장에서 내리십니다."
                        self.dahamAllim = true
                        if self.allin.insert("naerim_allam").inserted { Jindong.naerimJeon() }   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 한 번만
                    }
                }
                SoriEngine.shared.mal(mal, ne?.no == no ? .gyeonggo : .annae)
                Girok.shared.namgi("beoseu_jinan", ["nm": nm, "m": Int(m)])
            }
        }
    }

    /// 버스 안내를 마침(내리셨거나 하던 일 멈춤·여정 끝)
    func kkeut(mal: Bool = false) {
        guard sangtae != .eopseum || !noseon.isEmpty else { return }
        sigye?.invalidate(); sigye = nil
        if mal && sangtae == .tago { SoriEngine.shared.mal("버스 안내를 마칩니다.", .annae) }
        Girok.shared.namgi("beoseu_kkeut", ["noseon": noseon, "sangtae": "\(sangtae)"])
        sangtae = .eopseum
        noseon = ""
        jr = nil
        naeril = nil
        allin = []
    }
}
