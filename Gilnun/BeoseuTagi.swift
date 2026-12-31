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
    /// 열여섯째 과제(이사장님 12-31 17시 24분·26분, 안드로이드와 같음) — 어디서 타셨든 지금 자리에서 다음 정류장을 찾아 말하고, 못 말한 정류장·지나친 정류장도 알아봄
    private var cheotMal = false
    private var apNo = ""
    private var apNm = ""
    private var naerilGakka = 99999.0

    /// 2.516.19 (할일장 대클 114번) 한 번에 가는 버스를 미리 정해 둠 — 정류장에 닿으면 번호를 여쭙지 않고 그 버스를 지켜보고, 내리실 곳도 정해 둠
    private(set) var gilMal: String?
    var naerilNm: String? { naeril?.nm }
    func miriJeong(_ h: Beoseu.HanBeon) {
        noseon = h.noseon
        naeril = (h.naeril.ireum, h.naeril.no, h.naeril.lat, h.naeril.lon)
        gilMal = h.mal
    }

    /// 「143번 버스 탔어」 — 정류장에서 기다린 적이 없어도 바로 버스 안 안내
    func tatda(_ n: String) {
        if n != noseon { sangtae = .eopseum; naeril = nil; gilMal = nil }   // 다른 버스로 바로잡으심
        noseon = n
        if YeojeongEngine.shared.jigeum != nil { AnnaeEngine.shared.beoseuTatda() } else { tanHu() }
    }

    /// 버스에 타신 뒤 — 번호를 알면 정류장마다 알리고, 모르면 번호를 말씀하시는 법을 알려 드림
    func tanHu() {
        guard sangtae != .tago else { return }
        if noseon.isEmpty {
            SoriEngine.shared.mal("143번 버스 탔어처럼 버스 번호를 말씀해 주시면 정류장마다 알려 드립니다.", .annae)
            return
        }
        if let m = YeojeongEngine.shared.jigeum?.mokjeok { mok = (m.lat, m.lon, m.ireum) }
        if naeril == nil { naerilChatgi() }
        taneunSijak(malsseum: true)
    }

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
        if n != noseon { naeril = nil; gilMal = nil }   // 2.516.19 다른 버스로 바꾸심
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
        if naeril == nil { naerilChatgi() }
        jeomBatgi()
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.dolgi() }
        }
        dolgi()
    }

    private func naerilChatgi() {
        guard let m = mok else { return }
        let n = noseon
        Task { @MainActor [weak self] in
            let o = await Chatgi.json("beoseu.php", ["a": "naeril", "noseon": n,
                                                      "lat": String(format: "%.6f", m.lat), "lon": String(format: "%.6f", m.lon)])
            guard let self = self, self.noseon == n, let l = o?["jeong"] as? [[String: Any]], let x = l.first,
                  let la = Chatgi.su(x["lat"]), let lo = Chatgi.su(x["lon"]) else { return }
            let nm = (x["nm"] as? String) ?? ""
            self.naeril = (nm, (x["no"] as? String) ?? "", la, lo)
            Girok.shared.namgi("beoseu_naeril", ["nm": nm, "jr": self.jr?.ireum ?? ""])
            if self.sangtae == .tago { SoriEngine.shared.mal("내리실 정류장은 \(nm)입니다.", .annae) }
        }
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

    private func taneunSijak(malsseum: Bool = false) {
        sangtae = .tago
        allin = []
        cheotMal = true; apNo = ""; apNm = ""; naerilGakka = 99999; jinanTtae = .distantPast
        dahamAllim = false
        Girok.shared.namgi("beoseu_tam", ["noseon": noseon])
        let ne = naeril.map { " 내리실 정류장은 \($0.nm)입니다." } ?? ""
        SoriEngine.shared.mal("\(noseon)번에 타신 것으로 \(malsseum ? "알겠습니다" : "보입니다"). 정류장마다 알려 드리겠습니다.\(ne)", .annae)
        sigye?.invalidate()
        jeomBatgi()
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
                DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
                    guard let self = self, self.sangtae == .tago else { return }
                    // 1분 뒤에도 빠르게 멀어지고 있으면 못 내리신 것 — 안내를 끝내지 않음
                    if let w2 = WichiEngine.shared.jigeum, w2.sokdo > 3, WichiEngine.geori(w2.lat, w2.lon, nr.lat, nr.lon) > 200 {
                        self.naerilJinachim(nr.nm)
                    } else { self.kkeut(mal: false) }
                }
                return
            }
            if d < naerilGakka { naerilGakka = d }
            if naerilGakka <= 400 && d > naerilGakka + 300 && !allin.contains("naeril_dochak") { naerilJinachim(nr.nm); return }
            // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 서울 밖처럼 앞쪽 정류장 자료가 없어
            //   「다음 정류장에서 내리십니다」가 나오지 않을 때를 위해, 내리실 정류장 400미터 안에 들면 알람(한 정거장 남짓 앞)
            if d <= 400 && !dahamAllim && allin.insert("naerim_allam").inserted {
                Jindong.naerimJeon()
                SoriEngine.shared.mal("곧 내리실 \(nr.nm) 정류장입니다. 하차 벨을 누를 준비를 하십시오.", .annae)
                Girok.shared.namgi("beoseu_naerim_allam", ["nm": nr.nm, "m": Int(d)])
            }
        }
        guard Date().timeIntervalSince(jinanTtae) > 7 else { return }   // 12초(실제로는 16초마다)였을 때 빨리 달리면 정류장을 건너뛰었음
        jinanTtae = Date()
        let head = w.jinhaeng >= 0 ? w.jinhaeng : w.banghyang
        let n = noseon
        // 2.516.19 (이사장님 2027-01-01 0시 41분) 정류장을 하나하나 점으로 — 지금 자리에서 다음 점이 어느 것인지 그때그때 새로 찾음(세지 않음). 점을 못 받았을 때만 예전처럼 서버에 물음
        if let b = jeom {
            if let g = b.chatgi(w.lat, w.lon, head: head, v: w.sokdo) {
                let l = b.jul[g.l], x = l[g.k]
                let nam = naeril.flatMap { b.nam(g, $0.no, $0.lat, $0.lon) }
                jeongryuAllim(x.nm, x.no + "@\(g.k)", g.m, g.k + 1 < l.count ? l[g.k + 1].nm : nil, nam, w.sokdo)
                return
            }
        } else { jeomBatgi() }
        Task { @MainActor [weak self] in
            let o = await Chatgi.json("beoseu.php", ["a": "jinan", "noseon": n, "head": String(format: "%.0f", head),
                                                     "lat": String(format: "%.6f", w.lat), "lon": String(format: "%.6f", w.lon)])
            guard let self = self, self.sangtae == .tago, let l = o?["jeong"] as? [[String: Any]], let ap = l.first,
                  let nm = ap["nm"] as? String, let m = Chatgi.su(ap["m"]) else { return }
            let no = (ap["no"] as? String) ?? nm
            let dum: [String: Any]? = l.count > 1 ? l[1] : nil
            var nam: Int?
            if let ne = self.naeril { if ne.no == no { nam = 0 } else if (dum?["no"] as? String) == ne.no { nam = 1 } }
            self.jeongryuAllim(nm, no, m, dum?["nm"] as? String, nam, w.sokdo)
        }
    }

    /// 다음 정류장 한 점을 알림 — nm 이름, no 그 점의 이름표, m 거기까지, dum 그다음 이름, nam 내리실 곳까지 남은 정거장(0이면 여기서 내리심, 모르면 nil)
    private func jeongryuAllim(_ nm: String, _ no: String, _ m: Double, _ dum: String?, _ nam: Int?, _ sokdo: Double) {
        let gakka = max(150.0, min(350.0, sokdo * 14))   // 빨리 달릴수록 멀리서 미리
        daeumNm = nm; daeumNam = nam
        // 말씀드리지 못한 채 지나간 정류장(터널에서 위치가 끊긴 때 등) — 지금 자리로 바로 맞춤
        if !apNo.isEmpty && apNo != no && !allin.contains(apNo) && sokdo > 2 && m > gakka {
            allin.insert(apNo)
            SoriEngine.shared.mal("\(apNm) 정류장을 지났습니다. 다음 정류장은 \(nm)입니다.", .annae)
            Girok.shared.namgi("beoseu_nochim", ["nm": apNm, "daeum": nm])
        } else if cheotMal && m > gakka {
            var t = "다음 정류장은 \(nm)입니다."
            if let nam = nam, nam > 0 { t += " 내리실 곳까지 \(nam + 1)정거장 남았습니다." }
            SoriEngine.shared.mal(t, .annae)
        }
        cheotMal = false
        apNo = no; apNm = nm
        if m <= gakka && !allin.contains(no) {
            allin.insert(no)
            var mal = "이번 정류장은 \(nm)입니다."
            if nam == 0 {
                mal += " 내리실 정류장입니다. 하차 벨을 누르십시오."
            } else {
                if let dum = dum, !dum.isEmpty { mal += " 다음은 \(dum)입니다." }
                if nam == 1 {
                    mal += " 다음 정류장에서 내리십니다."
                    dahamAllim = true
                    if allin.insert("naerim_allam").inserted { Jindong.naerimJeon() }   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 한 번만
                } else if let nam = nam, nam % 3 == 0 { mal += " 내리실 곳까지 \(nam)정거장 남았습니다." }
            }
            SoriEngine.shared.mal(mal, nam == 0 ? .gyeonggo : .annae)
            Girok.shared.namgi("beoseu_jinan", ["nm": nm, "m": Int(m), "nam": nam ?? -1, "jeom": jeom != nil])
        }
    }

    // 정류장 점
    private var jeom: BeoseuJeom?
    private var jeomNoseon = ""
    private var jeomTtae = Date.distantPast
    private var daeumNm = ""
    private var daeumNam: Int?
    private func jeomBatgi() {
        let n = noseon
        guard let w = WichiEngine.shared.jigeum, !n.isEmpty else { return }
        if jeomNoseon == n, jeom != nil || Date().timeIntervalSince(jeomTtae) < 30 { return }
        jeom = nil; jeomNoseon = n; jeomTtae = Date()
        Task { @MainActor [weak self] in
            let o = await Chatgi.json("beoseu_gil.php", ["a": "jeom", "noseon": n, "lat": String(format: "%.6f", w.lat), "lon": String(format: "%.6f", w.lon)])
            var jul: [[BeoseuJeom.Jeom]] = []
            for x in (o?["jul"] as? [[[String: Any]]]) ?? [] {
                let l = x.compactMap { r -> BeoseuJeom.Jeom? in
                    guard let la = Chatgi.su(r["lat"]), let lo = Chatgi.su(r["lon"]) else { return nil }
                    return BeoseuJeom.Jeom(nm: (r["nm"] as? String) ?? "", no: (r["no"] as? String) ?? "", lat: la, lon: lo)
                }
                if l.count > 1 { jul.append(l) }
            }
            guard let self = self, self.noseon == n, !jul.isEmpty else { return }
            self.jeom = BeoseuJeom(jul)
            Girok.shared.namgi("beoseu_jeom", ["noseon": n, "su": jul.reduce(0) { $0 + $1.count }])
        }
    }

    /// 「몇 정거장 남았어」·「지금 어디쯤이야」 — 버스 안에서만, 지금 찾은 점으로
    func jigeumMal() -> String? {
        guard sangtae == .tago, !daeumNm.isEmpty else { return nil }
        var m = "다음 정류장은 \(daeumNm)입니다."
        if let ne = naeril {
            if daeumNam == 0 { m += " 거기서 내리십니다." }
            else if let nam = daeumNam { m += " 내리실 \(ne.nm)까지 \(nam + 1)정거장 남았습니다." }
            else { m += " 내리실 곳은 \(ne.nm)입니다." }
        }
        return m
    }

    /// 내리실 정류장을 지나치심 — 다음 정류장에서 내리시게
    private func naerilJinachim(_ nm: String) {
        naeril = nil
        Girok.shared.namgi("beoseu_jinachim", ["nm": nm])
        SoriEngine.shared.mal("내리실 \(nm) 정류장을 지나신 것 같습니다. 하차 벨을 누르시고 다음 정류장에서 내려 주십시오.", .gyeonggo)
        Jindong.dochak()
        cheotMal = true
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
        gilMal = nil
        jeom = nil; jeomNoseon = ""; daeumNm = ""; daeumNam = nil
        allin = []
    }
}
