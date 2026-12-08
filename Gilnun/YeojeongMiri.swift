import Foundation

/// 2.503.0 (261208, 이사장님 승인 「1」) 여정 미리 듣기 — 짠 여정 계획을 움직이지 않고 차례마다 미리 들어 봄.
///   12-07 밤 아이폰으로 부산 시청 가는 길을 짠 뒤 「다음 차례로 넘기기」를 눌러도 지금 자리에서 걷는 안내만 나와 1단계만 되풀이되는 것처럼 들린 일.
///   걷기는 걷는 길 조각마다(길 이름·꺾는 방향·걸음 수·건널목), 지하철은 타는 역·호선·방면·지나는 역 수·갈아타는 곳·내리는 문 쪽·빠른 하차 문,
///   기차·비행기·배·버스는 오늘 시각과 챙길 것을 말씀드림. 미리 듣는 동안에는 실제 안내를 시작하지 않음.
///   다음·이전·다시·출발·그만(말로도, 단추로도)
final class YeojeongMiri: ObservableObject {
    static let shared = YeojeongMiri()

    @Published private(set) var gye: Gyehoek?
    @Published private(set) var i = 0
    private var mal: [Int: String] = [:]
    private var batneun: Set<Int> = []
    private var jeongeun = false   // 짜 두고 여쭙는 중인 계획인가(거짓이면 따라가는 중인 계획)

    var hwalseong: Bool { gye != nil }

    /// 미리 듣기 시작 — 여쭙는 중인 계획이 있으면 그것을, 따라가는 중이면 지금 차례부터
    @discardableResult
    func sijak(_ malHagi: @escaping (String) -> Void, danchu: Bool = false) -> Bool {
        let gg = GilGyehoek.shared
        if let g = gg.jeanJung { gye = g; i = 0; jeongeun = true }
        else if let g = gg.jigeum { gye = g; i = min(g.i, g.gugan.count - 1); jeongeun = false }
        else { return false }
        mal = [:]
        batneun = []
        Girok.shared.namgi("miri_deutgi", ["mok": String((gye?.mokjeok ?? "").prefix(30)), "su": gye?.gugan.count ?? 0])
        let g = gye!
        deutgi(malHagi, danchu: danchu, ap: "여정 미리 듣기입니다. \(g.mokjeok)까지 모두 \(g.gugan.count)차례입니다. 움직이지 않고 차례마다 미리 들려 드립니다. 다음, 이전, 다시, 출발, 그만이라고 말씀하시거나 단추를 누르십시오. ")
        // 다음 차례도 미리 받아 둠
        if i + 1 < g.gugan.count { batgi(i + 1, nil) }
        return true
    }

    func geuman() { gye = nil; mal = [:]; batneun = [] }

    func daeum(_ malHagi: @escaping (String) -> Void, danchu: Bool = false) {
        guard let g = gye else { return }
        if i + 1 >= g.gugan.count {
            malHagi("마지막 차례였습니다. " + (jeongeun ? "이 길로 출발하시려면 출발이라고 말씀하십시오." : "미리 듣기를 마치시려면 그만이라고 말씀하십시오."))
            return
        }
        i += 1
        deutgi(malHagi, danchu: danchu)
        if i + 1 < g.gugan.count { batgi(i + 1, nil) }
    }

    func ijeon(_ malHagi: @escaping (String) -> Void, danchu: Bool = false) {
        guard gye != nil else { return }
        if i == 0 { deutgi(malHagi, danchu: danchu, ap: "첫 차례입니다. "); return }
        i -= 1
        deutgi(malHagi, danchu: danchu)
    }

    func dasi(_ malHagi: @escaping (String) -> Void, danchu: Bool = false) { deutgi(malHagi, danchu: danchu) }

    /// 출발 — 여쭙던 계획이면 정하고 첫 차례 안내 시작, 따라가던 계획이면 미리 듣기만 마침
    func chulbal(_ malHagi: @escaping (String) -> Void) {
        let jj = jeongeun
        if jj, let mb = GilGyehoek.shared.miriButeo {
            malHagi("이 길은 \(mb.0)에서 떠나는 길이라 지금 자리에서는 안내를 시작하지 않습니다. \(mb.0)에 닿으셔서 가실 곳을 말씀해 주십시오.")
            return
        }
        geuman()
        if jj, let gu = GilGyehoek.shared.hwakjeong() {
            MalHagi.shared.mureumBiugi()
            MalHagi.shared.guganSijak(gu, ap: "네, 이 길로 안내합니다. ")
        } else {
            malHagi("미리 듣기를 마칩니다. 하던 안내를 이어 갑니다.")
        }
    }

    /// 말로 하기에서는 한 번만 말함(기다리는 동안은 말로 하기의 「잠깐만 기다려 주세요」), 단추로는 「알아보고 있습니다」를 먼저
    private func deutgi(_ malHagi: @escaping (String) -> Void, danchu: Bool, ap: String = "") {
        let k = i
        if let m = mal[k] { malHagi(ap + m); return }
        if danchu { SoriEngine.shared.mal(ap + "\(chasuMal(k)) 차례를 알아보고 있습니다. ") }
        let ap2 = danchu ? "" : ap
        batgi(k) { [weak self] m in
            guard let self = self, self.gye != nil, self.i == k else { return }
            malHagi(ap2 + m)
        }
    }

    private func chasuMal(_ k: Int) -> String { k < GilGyehoek.chasu.count ? GilGyehoek.chasu[k] : "\(k + 1)번째" }

    private var kkeutDeul: [Int: [(String) -> Void]] = [:]

    private func batgi(_ k: Int, _ kkeut: ((String) -> Void)?) {
        if let m = mal[k] { kkeut?(m); return }
        if let f = kkeut { kkeutDeul[k, default: []].append(f) }
        guard let g = gye, k < g.gugan.count, !batneun.contains(k) else { return }
        batneun.insert(k)
        let gu = g.gugan[k]
        // 이 차례가 시작되는 자리 — 첫 차례는 지금 자리, 그 뒤는 앞 차례가 닿는 곳
        var sla = 0.0, slo = 0.0
        if k == 0, jeongeun, let mb = GilGyehoek.shared.miriButeo {
            sla = mb.1; slo = mb.2   // 떠나는 곳을 말씀하신 미리 알아보기
        } else if k == 0 || (!jeongeun && k == g.i) {
            if let w = WichiEngine.shared.jigeum { sla = w.lat; slo = w.lon }
        } else {
            sla = g.gugan[k - 1].lat; slo = g.gugan[k - 1].lon
        }
        let gyeMok = g.mokjeok
        Task {
            let m = await YeojeongMiri.chaRyeMal(gu, k, g.gugan.count, sla, slo, gyeMok)
            await MainActor.run {
                self.batneun.remove(k)
                guard self.gye?.mokjeok == gyeMok else { return }
                self.mal[k] = m
                let fs = self.kkeutDeul[k] ?? []
                self.kkeutDeul[k] = nil
                fs.forEach { $0(m) }
            }
        }
    }

    /// 한 차례의 미리 듣기 말
    static func chaRyeMal(_ gu: Gugan, _ k: Int, _ su: Int, _ sla: Double, _ slo: Double, _ gyeMok: String) async -> String {
        let c = k < GilGyehoek.chasu.count ? GilGyehoek.chasu[k] : "\(k + 1)번째"
        var t = "\(c) 차례, " + (k == 0 || gu.buteo.isEmpty ? "" : "\(gu.buteo)에서 ") + "\(GilGyehoek.talMal(gu.tal)) \(gu.mok)까지, 대략 \(GilGyehoek.bunMal(gu.bun)) 걸립니다. "
        if !gu.sigak.isEmpty { t += gu.sigak + ". " }
        switch gu.tal {
        case "georeum":
            t += await georeumMal(sla, slo, gu.lat, gu.lon)
        case "jihacheol":
            t += await jihaMal(gu, sla, slo)
        case "beoseu":
            t += "버스 번호와 타는 정류장은 이 차례를 시작하시면 그 자리에서 가장 빨리 오는 버스로 알려 드립니다. "
        case "cha":
            t += "차는 복지콜이나 택시로 부르실 수 있습니다. 이 차례를 시작하시면 차 부르기를 도와 드립니다. "
        case "gicha":
            t += "역에 닿으시면 역무원 불러 줘라고 말씀하셔서 타는 곳까지 도움을 청하실 수 있습니다. "
        case "bihaenggi":
            t += "공항에 닿으시면 항공사 카운터의 교통약자 도움을 청하십시오. "
        default: break
        }
        if !gu.deo.isEmpty { t += gu.deo + " " }
        if k + 1 >= su { t += "이 차례가 끝나면 \(gyeMok)에 닿으십니다. " }
        else { t += "다음 차례를 들으시려면 다음이라고 말씀하십시오. " }
        return t
    }

    /// 걷는 차례 — 걷는 길 조각마다(나스 gilchatgi.php 의 gugan 말: 길 이름·꺾는 방향·걸음 수·건널목)
    static func georeumMal(_ sla: Double, _ slo: Double, _ mla: Double, _ mlo: Double) async -> String {
        guard sla != 0, mla != 0 else { return "지금 자리를 몰라 걷는 길을 미리 받지 못했습니다. " }
        let q = ["slat": String(format: "%.6f", sla), "slon": String(format: "%.6f", slo),
                 "mlat": String(format: "%.6f", mla), "mlon": String(format: "%.6f", mlo)]
        guard let o = await Chatgi.json("gilchatgi.php", q), (o["ok"] as? Bool) == true else {
            return "걷는 길을 받지 못했습니다. 통신이 끊겼거나 걷는 길 자료가 없는 곳일 수 있습니다. "
        }
        let geori = Int(Chatgi.su(o["geori"]) ?? 0)
        let jogak = ((o["gugan"] as? [[String: Any]]) ?? []).compactMap { g -> String? in
            var m = (g["mal"] as? String) ?? ""
            if let d = g["deo"] as? String, !d.isEmpty { m += " " + d }
            return m.isEmpty ? nil : m
        }
        var t = "걷는 길은 모두 약 \(geori)미터, \(jogak.count)조각입니다. "
        for (n, m) in jogak.prefix(30).enumerated() { t += "\(n + 1). \(m) " }
        if jogak.count > 30 { t += "그 뒤 \(jogak.count - 30)조각은 걸으실 때 알려 드립니다. " }
        return t
    }

    /// 지하철 차례 — 타는 역·호선·방면·지나는 역 수·갈아타는 곳·내리는 문 쪽·빠른 하차 문·나갈 출구
    static func jihaMal(_ gu: Gugan, _ sla: Double, _ slo: Double) async -> String {
        let mok = Jangso(ireum: gu.mok, juso: "", lat: gu.lat, lon: gu.lon)
        let buteo: Wichi? = sla != 0 ? Wichi(lat: sla, lon: slo, ochae: 10, banghyang: -1, sokdo: 0, ttae: Date(), georeumChu: false) : nil
        let (g0, motMal) = await JihacheolEngine.gilChatgi(mok, buteo: buteo)
        guard let g = g0 else { return motMal.isEmpty ? "지하철 길을 미리 받지 못했습니다. " : motMal + " " }
        var t = ""
        if !g.ipgu.ireum.isEmpty && g.ipgu.lat != 0 && sla != 0 {
            let d = Int(WichiEngine.geori(sla, slo, g.ipgu.lat, g.ipgu.lon))
            t += "먼저 \(g.ipgu.ireum)까지 곧은 거리로 약 \(d)미터 걸어가십니다. "
        }
        var yeok = g.from
        for (n, s) in g.gugan.enumerated() {
            let names = s.jina.map { JihacheolEngine.ireum($0) }
            let naeril = names.last ?? g.to
            let jeon = names.count >= 2 ? names[names.count - 2] : yeok
            let jeonggeojang = max(names.count, 1)   // jina 에는 타는 역이 빠져 있음
            if n == 0 { t += "\(yeok)역에서 \(s.hoseon) \(s.bangmyeon) 방면 열차를 타고 \(jeonggeojang)정거장 가서 \(naeril)역에서 " + (n + 1 < g.gugan.count ? "내려 갈아타십니다. " : "내리십니다. ") }
            else { t += "\(yeok)역에서 \(s.hoseon) \(s.bangmyeon) 방면으로 갈아타고 \(jeonggeojang)정거장 가서 \(naeril)역에서 " + (n + 1 < g.gugan.count ? "내려 다시 갈아타십니다. " : "내리십니다. ") }
            if let si = MunBanghyang.si(s.hoseon, naeril) { t += "\(naeril)역에서는 열차가 가는 쪽을 12시로 보면 \(si)시 쪽 문이 열립니다. " }
            if MunBanghyang.hoBeonho(s.hoseon) != nil,
               let o = await Chatgi.json("ppareun.php", ["ho": s.hoseon.replacingOccurrences(of: " ", with: ""), "yeok": naeril, "jeon": jeon]),
               let m = o["mal"] as? String, !m.isEmpty {
                t += "빠른 하차는 " + m + " "
            }
            yeok = naeril
        }
        if !g.naeril.isEmpty { t += "내리신 뒤에는 \(g.naeril)로 나가시면 가장 가깝습니다. " }
        return t
    }
}
