// 2.505.0 (261210, 이사장님 승인 「1」) 찾은 곳 알림 — 방향·곧은 거리에 차로 가는 거리·지나는 길·걸리는 시간과 근처 랜드마크를 더함
//   이사장님 정의(2026-12-10): 「9시 방향, 직선 몇 미터(킬로). 차로 약 몇 킬로, 어디어디로 약 몇 분. 근처에는 북아현동주민센터가 있습니다.」
//   주소(북아현로 26-10)로 찾으면 번호만으로는 어떤 곳인지 떠올릴 수 없어, 지도에서 랜드마크를 빨리 골라 함께 말씀드림.
//   차 길은 나스 miri.php(카카오 내비), 랜드마크는 나스 ganpan.php(카카오 장소, 300미터 안)를 함께 물어 4초 안에 받은 것만 씀.
import Foundation

enum ChatgeunMal {
    /// 랜드마크로 먼저 고를 갈래(큰 수가 먼저) — 식당·카페·숙박·주유소는 고르지 않음
    private static let MUGE: [String: Int] = ["공공기관": 6, "지하철역": 6, "관광명소": 5, "문화시설": 5,
                                             "병원": 4, "마트": 3, "은행": 3, "약국": 2, "편의점": 1]

    struct Deohal {
        var cha: String = ""       // " 차로 약 6.5킬로미터, 동호로, 종로, 자하문로를 거쳐 약 26분."
        var geunche: String = ""   // " 근처에 옥인파출소가 있습니다."
        var geuncheIreum: String = ""
    }

    /// 지금 자리(wa, wo)에서 찾은 곳(h)까지 — 곧은 거리 jik(미터)
    static func batgi(_ h: Jangso, _ wa: Double, _ wo: Double, jik: Double) async -> Deohal {
        pyeonuiMiri(h)
        return await withTaskGroup(of: Deohal?.self) { g in
            g.addTask {
                async let c = chaMal(h, wa, wo, jik: jik)
                async let n = geuncheMal(h)
                let (cc, nn) = await (c, n)
                return Deohal(cha: cc, geunche: nn.0, geuncheIreum: nn.1)
            }
            g.addTask { try? await Task.sleep(nanoseconds: 4_000_000_000); return nil }
            let r = await g.next() ?? nil
            g.cancelAll()
            return r ?? Deohal()
        }
    }

    /// 차로 가는 거리·지나는 길·걸리는 시간 — 곧은 거리 500미터 넘을 때만
    private static func chaMal(_ h: Jangso, _ wa: Double, _ wo: Double, jik: Double) async -> String {
        guard jik >= 500 else { return "" }
        let q = ["slat": String(format: "%.6f", wa), "slon": String(format: "%.6f", wo),
                 "mlat": String(format: "%.6f", h.lat), "mlon": String(format: "%.6f", h.lon), "ireum": String(h.ireum.prefix(30))]
        guard let d = try? await Tongsin.shared.getSae("miri.php", q),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (o["ok"] as? Bool) == true,
              let c = o["cha"] as? [String: Any], let m = Chatgi.su(c["m"]), m > 0 else { return "" }
        let doro = gilGoreugi((c["doro"] as? [String]) ?? [])
        let sigan = (c["sigan"] as? String) ?? ""
        var s = " 차로 약 \(Annae.geoMal(m))"
        if !doro.isEmpty { s += ", " + doro.joined(separator: ", ") + "\(MalHagi.ro(doro.last!)) 거쳐" }
        if !sigan.isEmpty { s += sigan.hasPrefix("1분이") ? ", 1분이 안 걸립니다." : " 약 \(sigan)." } else { s += "." }
        return s
    }

    /// 지나는 길 이름 — 같은 이름 거듭은 빼고, 「○○로10길」 같은 작은 길보다 큰길을 셋까지(처음·가운데·끝)
    static func gilGoreugi(_ ls: [String]) -> [String] {
        var a: [String] = []
        for x in ls.map({ $0.trimmingCharacters(in: .whitespaces) }) where !x.isEmpty && !a.contains(x) { a.append(x) }
        let keun = a.filter { $0.range(of: "[0-9]+(번)?(가)?길$", options: .regularExpression) == nil }
        let b = keun.isEmpty ? Array(a.prefix(2)) : keun
        if b.count <= 3 { return b }
        return [b[0], b[b.count / 2], b[b.count - 1]]
    }

    /// 근처 랜드마크 하나 — 찾은 곳 300미터 안에서 갈래 차례(공공기관·지하철역 먼저), 같은 갈래면 가까운 것
    private static func geuncheMal(_ h: Jangso) async -> (String, String) {
        let q = ["lat": String(format: "%.6f", h.lat), "lon": String(format: "%.6f", h.lon), "m": "300"]
        guard let d = try? await Tongsin.shared.getSae("ganpan.php", q),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (o["ok"] as? Bool) == true else { return ("", "") }
        let rows = (o["rows"] as? [[String: Any]]) ?? []
        guard let (ir, meter) = goreugi(rows, h.ireum) else { return ("", "") }
        let ga = MalHagi.eun(ir) == "은" ? "이" : "가"
        let mal = meter < 80 ? " 바로 옆에 \(ir)\(ga) 있습니다." : " 근처에 \(ir)\(ga) 있습니다."
        gieokNeoki(ki(h.lat, h.lon), mal)
        return (mal, ir)
    }

    /// 도착 알림에 쓰려고 찾은 곳의 랜드마크 말을 기억해 둠(도착할 때 다시 묻지 않음 — 문 안내와 겹치지 않게)
    private static var gieok: [String: String] = [:]
    private static let jamgeum = NSLock()
    private static func gieokNeoki(_ k: String, _ v: String) { jamgeum.lock(); gieok[k] = v; jamgeum.unlock() }
    private static func ki(_ la: Double, _ lo: Double) -> String { String(format: "%.3f,%.3f", la, lo) }
    static func dochakMal(_ la: Double, _ lo: Double) -> String { jamgeum.lock(); defer { jamgeum.unlock() }; return (gieok[ki(la, lo)] ?? "") + (pyeonui[ki(la, lo)] ?? "") + (hwajang[ki(la, lo)] ?? "") }

    // 2.504.0 (261210-I108, 이사장님 12-10 23:29 「할 수 있는 걸 알아서」) 찾은 곳의 장애인 편의시설
    //   한국사회보장정보원 장애인편의시설 현황(나스 pyeonui.php) — 이름과 자리로 맞는 시설을 찾아 승강기·장애인 화장실·유도·안내 설비 등을 말함.
    //   받는 데 5~7초 걸려 찾을 때 미리 물어 두고, 「더 자세한 위치」 대답과 도착 알림에 씀(맞는 시설이 없으면 아무 말도 하지 않음).
    private static var pyeonui: [String: String] = [:]
    private static var hwajang: [String: String] = [:]
    private static func pyeonuiMiri(_ h: Jangso) {
        let k = ki(h.lat, h.lon)
        jamgeum.lock(); let itda = pyeonui[k] != nil; jamgeum.unlock()
        guard !itda, !h.ireum.isEmpty else { return }
        let q = ["ireum": String(h.ireum.prefix(40)), "lat": String(format: "%.6f", h.lat), "lon": String(format: "%.6f", h.lon)]
        // 2.504.0 (261210-I108, 이사장님 12-11 1시 6분 「두 가지 다 넣도록해」) 그 건물이 공중화장실 공공자료에 있으면 장애인 칸·여는 시간 — 도착 알림에
        if !h.juso.isEmpty {
            let hq = ["a": "chatgi", "juso": h.juso, "jibeon": h.juso, "ireum": String(h.ireum.prefix(40))]
            Task.detached {
                guard let d = try? await Tongsin.shared.getSae("hwajangsil.php", hq),
                      let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (o["ok"] as? Bool) == true,
                      (o["chatum"] as? Bool) == true, let mal = o["mal"] as? String, !mal.isEmpty else { return }
                jamgeum.lock(); hwajang[k] = " 이 건물에 공중화장실이 있습니다. " + mal + "."; jamgeum.unlock()
            }
        }
        Task.detached {
            guard let d = try? await Tongsin.shared.getSae("pyeonui.php", q),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (o["ok"] as? Bool) == true,
                  (o["chatum"] as? Bool) == true, let mal = o["mal"] as? String, !mal.isEmpty else { return }
            jamgeum.lock(); pyeonui[k] = " " + mal; jamgeum.unlock()
            Girok.shared.namgi("pyeonui_batum", ["su": String(((o["gotdeul"] as? [Any]) ?? []).count)])
        }
    }
    /// 「더 자세한 위치」 대답에 붙일 편의시설 말(아직 못 받았으면 빈 말)
    static func pyeonuiMal(_ la: Double, _ lo: Double) -> String { jamgeum.lock(); defer { jamgeum.unlock() }; return pyeonui[ki(la, lo)] ?? "" }

    static func goreugi(_ rows: [[String: Any]], _ mok: String) -> (String, Double)? {
        let mz = MalSajeon.ttuk(mok)
        var best: (String, Double, Int)? = nil
        for r in rows {
            guard let ir = r["ireum"] as? String, let gal = r["gal"] as? String, let w = MUGE[gal],
                  let m = Chatgi.su(r["meter"]) else { continue }
            let iz = MalSajeon.ttuk(ir)
            if iz.isEmpty || (!mz.isEmpty && (iz.contains(mz) || mz.contains(iz))) { continue }   // 찾은 곳 자신은 빼기
            if m < 15 && gal != "지하철역" { continue }   // 같은 건물 안 가게는 랜드마크가 못 됨
            if let b = best, b.2 > w || (b.2 == w && b.1 <= m) { continue }
            best = (ir, m, w)
        }
        return best.map { ($0.0, $0.1) }
    }

    /// 말씀하신 구·시·군이 찾은 곳 주소에 없으면 — 「말씀하신 용산구가 아니라 종로구에 있습니다.」
    static func jiyeokBaro(_ mal: String, _ juso: String) -> String {
        guard !juso.isEmpty else { return "" }
        let t = mal.replacingOccurrences(of: " ", with: "")
        guard let r = t.range(of: "[가-힣]{1,4}(구|군)", options: .regularExpression) else { return "" }
        let jy = String(t[r])
        for x in ["입구", "출구", "친구", "가구", "도구", "연구", "요구", "항구", "통로구", "비상구", "분출구"] where jy.hasSuffix(x) { return "" }
        if juso.replacingOccurrences(of: " ", with: "").contains(jy) { return "" }
        let ju = juso.split(separator: " ").map(String.init)
        guard let sil = ju.first(where: { $0.hasSuffix("구") || $0.hasSuffix("군") }) else { return "" }
        return " 말씀하신 \(jy)\(MalHagi.eun(jy) == "은" ? "이" : "가") 아니라 \(sil)에 있습니다."
    }
}
