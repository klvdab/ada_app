// 아이폰 길눈 2.56.0 — 차 안 길 맞춤(대장클, 이사장님 허락 2026-10-07 22:45)
// 웹 길눈 chamat.js 1.0(빌드 261007-3)을 앱으로 옮김(이사장님 지시: 차가 제대로 가는지 알려 주고, 목적지 근처에서
// 「어떤 길, 어떤 건물에서 몇 시 방향으로 몇 미터」를 알려 드려 기사님께 말씀하실 수 있게). 안드로이드 ChaMat.kt 와 같은 잣대·같은 말.
//   안내 정도(말하기 설정 「차 안 안내 정도」): 1 간단 / 2 보통(처음 값) / 3 자세히.
//   길 벗어남 알림과 내리는 곳 안내는 간단에서도 나옴(이사장님 승인).
//   방향은 늘 차가 가는 쪽을 12시로 삼아 시계 방향으로 말함.
//   길(경로)은 협회 서버 gilmat.php(카카오 길찾기)에서 받음. 못 받으면 조용히 기존 남은 거리 안내만 나감.
//   승용차·택시(탈것 「차」)에서만 씀 — 버스·기차·고속버스는 세워 달라 할 수 없으므로 뺌.
import Foundation

final class ChaMat {
    static let shared = ChaMat()

    // 2.516.4 과제 13·14(이사장님 12-25 「익숙한 길이나 다니던 길로 가자고 말로 고를 수 있게」) — 말로 고른 길
    struct GilGoreum { var mal: String; var gyeongyu: String?; var danidun: Bool; var doro: String? = nil }
    static var gilGoreum: GilGoreum?
    static var gilGoreumTtae = Date.distantPast
    private var gyeongyu: (Double, Double)?      // 거쳐 갈 자리(지나면 nil)
    private var gyeongyuIreum = ""
    private var jinanJari: [(Double, Double)] = []   // 다니던 길로 담을, 지나온 자리
    private func danidunKi(_ la: Double, _ lo: Double) -> String { String(format: "gn.danidun.%.3f,%.3f", la, lo) }

    private struct Gil {
        let pts: [(Double, Double)]
        let gil: [String]
        let guides: [[String: Any]]
        let mun: [String: Any]?
        let mokGil: String
        let mokGeonmul: String
    }

    private var gil: Gil?
    private var mokLat = 0.0, mokLon = 0.0
    private var mokIreum = ""
    private var itda = false
    private var sijakTtae = Date.distantPast   // 2.504.0(261213) 차 길을 청한 때
    /// 2.504.0 (261213-I109, 이사장님 승인) 차 길을 받는 중(20초까지) — 그동안 곧은 거리(4.1킬로)로 남은 거리를 말하지 않음
    var gilGidarim: Bool { itda && gil == nil && Date().timeIntervalSince(sijakTtae) < 20 }
    private var banEum = Date.distantPast
    private var bulTime = Date.distantPast
    private var bulSijak: Date?
    private var bulMal = Date.distantPast
    private var meolSijak: Date?
    private var meolGeori = 0.0
    private var meolMal = Date.distantPast
    private var seoSijak: Date?
    private var seoMal = Date.distantPast
    private var gdMal: [Int: String] = [:]
    private var hacha500 = false
    private var meolJikim = GasilNoki.Meol()   // 열두째 과제 — 거듭 멀어지면 한 번 여쭙고 되풀이하지 않음
    private(set) var hacha100 = false, hacha30 = false   // 2.77.0 안내 엔진이 같은 말을 되풀이하지 않게 봄
    var hacha100Ham: Bool { itda && hacha100 }
    var hacha30Ham: Bool { itda && hacha30 }
    private var batneunJung = false
    private var chaBang = -1.0   // 차가 마지막으로 달리던 쪽(멈춰도 이 쪽을 12시로)
    // 2.133.0 (261121-I87, 이사장님 승인 2026-11-21 「1,2,3」) 드라이빙 모드 ③ 다음 큰길 알림 ④ 돌아가는 길 알림
    private var deulGil: Set<String> = []      // 이미 알린(또는 달리고 있는) 길 이름
    private var gilNam: Double?               // 길 위에 있을 때 마지막으로 셈한 남은 길
    private var ihalNam: Double?              // 길에서 벗어날 때의 남은 길
    private var ihalTime = Date.distantPast
    private var dolMal: String?               // 새 길을 받은 뒤 들려 드릴 돌아가는 길 말

    static let ireum = ["", "간단", "보통", "자세히"]
    /// 안내 정도 1 간단 · 2 보통 · 3 자세히
    var jeongdo: Int {
        get { min(3, max(1, Seoljeong.shared.chaJeongdo)) }
        set { Seoljeong.shared.chaJeongdo = min(3, max(1, newValue)) }
    }

    func gatEun(_ lat: Double, _ lon: Double) -> Bool { itda && abs(mokLat - lat) < 1e-7 && abs(mokLon - lon) < 1e-7 }

    func sijak(_ lat: Double, _ lon: Double, _ ir: String) {
        mokLat = lat; mokLon = lon; mokIreum = ir; itda = true; sijakTtae = Date()
        gyeongyu = nil; gyeongyuIreum = ""; jinanJari = []
        if let g = ChaMat.gilGoreum, Date().timeIntervalSince(ChaMat.gilGoreumTtae) < 600 {
            ChaMat.gilGoreum = nil
            if g.danidun {
                let d = UserDefaults.standard.array(forKey: danidunKi(lat, lon)) as? [Double]
                if let d, d.count == 2 { gyeongyu = (d[0], d[1]); gyeongyuIreum = "다니던 길" }
                Girok.shared.namgi("gil_goreum_cha", ["mal": g.mal, "itda": d != nil])
                SoriEngine.shared.kkokMal(d != nil ? "지난번 다니시던 길로 안내합니다." : "아직 이곳으로 다니신 길이 없어 보통 길로 안내합니다. 이번에 가신 길을 다니던 길로 담아 두겠습니다.", .jeongbo)
            } else if let nm = g.gyeongyu {
                Task {
                    let w = await MainActor.run { WichiEngine.shared.jigeum }
                    let l = await Chatgi.jangso(nm) ?? []
                    // 지금 자리와 목적지 사이에 있는 것(두 거리 합이 가장 짧은 것)
                    let j = l.prefix(8).min { a, b in
                        let fa = (w.map { WichiEngine.geori($0.lat, $0.lon, a.lat, a.lon) } ?? 0) + WichiEngine.geori(a.lat, a.lon, lat, lon)
                        let fb = (w.map { WichiEngine.geori($0.lat, $0.lon, b.lat, b.lon) } ?? 0) + WichiEngine.geori(b.lat, b.lon, lat, lon)
                        return fa < fb }
                    await MainActor.run {
                        guard self.itda, self.gatEun(lat, lon) else { return }
                        Girok.shared.namgi("gil_goreum_cha", ["mal": g.mal, "itda": j != nil])
                        if let j {
                            self.gyeongyu = (j.lat, j.lon); self.gyeongyuIreum = nm
                            self.gil = nil; self.bulTime = .distantPast
                            SoriEngine.shared.kkokMal("\(nm)\(MalHagi.eul(nm)) 거쳐 가는 길로 안내합니다.", .jeongbo)
                        } else {
                            SoriEngine.shared.kkokMal("\(nm)\(MalHagi.eul(nm)) 찾지 못해 보통 길로 안내합니다.", .jeongbo)
                        }
                    }
                }
            } else if let dr = g.doro {
                Girok.shared.namgi("gil_goreum_cha", ["mal": g.mal, "itda": true])
                SoriEngine.shared.kkokMal("가장 빠른 길로 안내합니다. 먼 길은 대개 \(dr)\(MalHagi.eul(dr)) 탑니다. 꼭 지날 곳이 있으시면 ○○ 거쳐서라고 말씀해 주십시오.", .jeongbo)
            }
        }
        gil = nil; bulTime = .distantPast; bulMal = .distantPast; bulSijak = nil; hacha500 = false; hacha100 = false; hacha30 = false; meolJikim.biugi()
        gdMal = [:]; meolSijak = nil; seoSijak = nil; batneunJung = false
        deulGil = []; gilNam = nil; ihalNam = nil; dolMal = nil
    }

    func kkeut() {
        // 다니던 길로 담기 — 2킬로미터 넘게 간 길의 한가운데 자리
        if itda, jinanJari.count >= 4, let a = jinanJari.first, let b = jinanJari.last, WichiEngine.geori(a.0, a.1, b.0, b.1) > 2000 {
            let m = jinanJari[jinanJari.count / 2]
            UserDefaults.standard.set([m.0, m.1], forKey: danidunKi(mokLat, mokLon))
        }
        itda = false; gil = nil; chaBang = -1; gyeongyu = nil; jinanJari = []
    }

    // MARK: 말 거리
    private func dist(_ a1: Double, _ o1: Double, _ a2: Double, _ o2: Double) -> Double { WichiEngine.geori(a1, o1, a2, o2) }
    private func bearing(_ a1: Double, _ o1: Double, _ a2: Double, _ o2: Double) -> Double { WichiEngine.bangwi(a1, o1, a2, o2) }
    private func sigye(_ head: Double, _ b: Double) -> String {
        if head < 0 { return "" }
        return "\(WichiEngine.sigyeBanghyang(jeongmyeon: head, mokpyo: b))시 방향"
    }
    private func mMal(_ m: Double) -> String {
        if m >= 1000 {
            let k = (m / 100).rounded() / 10
            return k == k.rounded() ? "\(Int(k))킬로미터" : "\(k)킬로미터"
        }
        if m >= 100 { return "\(Int((m / 50).rounded()) * 50)미터" }
        return "\(max(10, Int((m / 10).rounded()) * 10))미터"
    }
    /// 받침에 따라 조사 고르기
    private func bat(_ w: String) -> Int {
        guard let c = w.unicodeScalars.last else { return 0 }
        if c.value < 0xAC00 || c.value > 0xD7A3 { return CharacterSet.decimalDigits.contains(c) ? 1 : 0 }
        return Int((c.value - 0xAC00) % 28)
    }
    private func eun(_ w: String) -> String { w + (bat(w) != 0 ? "은" : "는") }
    private func eul(_ w: String) -> String { w + (bat(w) != 0 ? "을" : "를") }
    private func ro(_ w: String) -> String { let b = bat(w); return w + ((b != 0 && b != 8) ? "으로" : "로") }
    private func wichi(_ head: Double, _ la: Double, _ lo: Double, _ pa: Double, _ po: Double, _ m: Double) -> String {
        let b = sigye(head, bearing(la, lo, pa, po))
        return (b.isEmpty ? "" : b + " ") + mMal(m)
    }
    private func mal(_ x: String, _ kkok: Bool, _ malHagi: (String) -> Void) {
        let t = Date()
        if !kkok && t.timeIntervalSince(banEum) < 6 { return }
        banEum = t
        malHagi(x)
    }
    private var mokNm: String { mokIreum.isEmpty ? "목적지" : mokIreum }
    private func dbl(_ v: Any?) -> Double {
        if let d = v as? Double { return d }
        if let n = v as? NSNumber { return n.doubleValue }
        if let s = v as? String, let d = Double(s) { return d }
        return 0
    }
    private func str(_ v: Any?) -> String { (v as? String) ?? "" }

    // MARK: 길 위치
    /// 점에서 길(선분들)까지 가장 가까운 거리와 그 자리의 순번
    private func gilGeori(_ g: Gil, _ la: Double, _ lo: Double) -> (Double, Int) {
        let p = g.pts
        var best = 1e9, bi = 0
        if p.count < 2 { return (best, 0) }
        for i in 0..<(p.count - 1) {
            let ax = (p[i].1 - lo) * 88000, ay = (p[i].0 - la) * 111000
            let bx = (p[i + 1].1 - lo) * 88000, by = (p[i + 1].0 - la) * 111000
            let dx = bx - ax, dy = by - ay, l = dx * dx + dy * dy
            let tt = l > 0 ? max(0, min(1, -(ax * dx + ay * dy) / l)) : 0
            let cx = ax + tt * dx, cy = ay + tt * dy
            let d = (cx * cx + cy * cy).squareRoot()
            if d < best { best = d; bi = i }
        }
        return (best, bi)
    }
    /// 길을 따라 남은 거리
    private func namGil(_ g: Gil, _ i: Int, _ la: Double, _ lo: Double) -> Double {
        let p = g.pts
        var s = 0.0
        if i + 1 < p.count { s += dist(la, lo, p[i + 1].0, p[i + 1].1) }
        var k = i + 1
        while k + 1 < p.count { s += dist(p[k].0, p[k].1, p[k + 1].0, p[k + 1].1); k += 1 }
        return s
    }

    private func gilBatgi(_ la: Double, _ lo: Double, saero: Bool = false) {
        guard itda, !batneunJung else { return }
        let t = Date()
        if t.timeIntervalSince(bulTime) < 45 && !saero { return }
        bulTime = t
        batneunJung = true
        jinanJari.append((la, lo)); if jinanJari.count > 400 { jinanJari.removeFirst() }
        if let g = gyeongyu, WichiEngine.geori(la, lo, g.0, g.1) < 400 { gyeongyu = nil; Girok.shared.namgi("gyeongyu_jinam", ["ir": gyeongyuIreum]) }
        var q = ["la1": String(format: "%.5f", la), "lo1": String(format: "%.5f", lo),
                 "la2": String(format: "%.5f", mokLat), "lo2": String(format: "%.5f", mokLon)]
        if let g = gyeongyu { q["la3"] = String(format: "%.5f", g.0); q["lo3"] = String(format: "%.5f", g.1) }
        let m0 = (mokLat, mokLon)
        Task {
            var o: [String: Any]?
            if let d = try? await Tongsin.shared.get("gilmat.php", q), !d.badadunGeot {
                o = try? JSONSerialization.jsonObject(with: d.data) as? [String: Any]
            }
            await MainActor.run {
                self.batneunJung = false
                guard let o = o, (o["ok"] as? Bool) == true, self.itda, m0 == (self.mokLat, self.mokLon),
                      let pa = o["pts"] as? [[Any]] else { return }
                let pts = pa.compactMap { a -> (Double, Double)? in a.count >= 2 ? (self.dbl(a[0]), self.dbl(a[1])) : nil }
                if pts.count < 2 { return }
                self.gil = Gil(pts: pts, gil: (o["gil"] as? [Any])?.map { self.str($0) } ?? [],
                               guides: (o["guides"] as? [[String: Any]]) ?? [], mun: o["mun"] as? [String: Any],
                               mokGil: self.str(o["mokGil"]), mokGeonmul: self.str(o["mokGeonmul"]))
                self.gdMal = [:]
                Girok.shared.namgi("chamat_gil", ["m": Int(self.dbl(o["meter"]))])
                // 2.133.0 ④ 돌아가는 길 — 길에서 벗어나 새로 받은 길이면 처음 길과 견주어 한 번
                if Seoljeong.shared.deuraibingDoem, let old = self.ihalNam, Date().timeIntervalSince(self.ihalTime) < 180 {
                    self.ihalNam = nil
                    self.dolMal = self.dolaMal(self.gil!, newM: self.dbl(o["meter"]), oldM: old)
                }
            }
        }
    }

    /// 2.133.0 다리·터널·지하차도는 지도 알림과 터널 알림이 따로 말하므로 큰길 알림에서 뺌
    private func teukGil(_ n: String) -> Bool {
        n.contains("대교") || n.contains("터널") || n.contains("지하차도") || n.contains("고가") || n.hasSuffix("교")
    }

    /// 2.133.0 ④ 돌아가는 길 말 — 새 길의 남은 거리와 지나는 큰길, 처음 길과의 차이
    private func dolaMal(_ g: Gil, newM: Double, oldM: Double) -> String {
        var s = "미리 알아본 길과 다른 길로 가고 있어, 지금 자리에서 길을 다시 알아보았습니다. \(eun(mokNm)) 이 길로 약 \(mMal(newM)) 남았습니다."
        let cha = newM - oldM
        if cha >= 1000 { s += " 처음 길보다 약 \(mMal(cha)) 더 돌아갑니다." }
        else if cha <= -1000 { s += " 처음 길보다 약 \(mMal(-cha)) 짧습니다." }
        else { s += " 처음 길과 거리는 비슷합니다." }
        var ir: [String] = []
        for n in g.gil where !n.isEmpty && !teukGil(n) && !ir.contains(n) { ir.append(n); if ir.count >= 3 { break } }
        if !ir.isEmpty { s += " " + ir.dropLast().map { $0 + ", " }.joined() + eul(ir.last!) + " 지나 갑니다." }
        Girok.shared.namgi("deuraibing_dol", ["cha": Int(cha)])
        return s
    }

    /// 2.133.0 ③ 다음 큰길 알림 — 지금 길과 다른 이름의 큰길(300미터 넘게 이어짐)이 앞에 다가오면 한 번
    private func daeumGil(_ g: Gil, _ gi: Int, _ la: Double, _ lo: Double, _ sok: Double) -> String? {
        let p = g.pts
        guard gi + 1 < p.count, gi < g.gil.count else { return nil }
        let cur = g.gil[gi]
        if !cur.isEmpty { deulGil.insert(cur) }
        let ap = max(300, min(800, sok * 25))
        var s = dist(la, lo, p[gi + 1].0, p[gi + 1].1)
        var k = gi + 1
        while k + 1 < p.count && k < g.gil.count && s <= ap {
            let nm = g.gil[k]
            if !nm.isEmpty && nm != cur && !teukGil(nm) && !deulGil.contains(nm) {
                var c = 0.0, j = k
                while j + 1 < p.count && j < g.gil.count && (g.gil[j] == nm || g.gil[j].isEmpty) && c < 300 { c += dist(p[j].0, p[j].1, p[j + 1].0, p[j + 1].1); j += 1 }
                if c >= 300 {
                    deulGil.insert(nm)
                    if s < 100 { return nil }   // 너무 가까우면 늦은 말이 되므로 조용히
                    Girok.shared.namgi("deuraibing_daeum", ["gil": nm])
                    return "곧 \(ro(nm)) 들어섭니다. 약 \(mMal(s)) 앞입니다."
                }
            }
            s += dist(p[k].0, p[k].1, p[k + 1].0, p[k + 1].1)
            k += 1
        }
        return nil
    }

    /// 꺾는 곳에서 몇 시 방향으로 꺾는지 — 길 모양(들어오는 쪽과 나가는 쪽)으로 셈
    private func kkeokBang(_ g: Gil, _ ga: Double, _ go: Double) -> String {
        let p = g.pts
        var bi = 0, bd = 1e9
        for (i, q) in p.enumerated() { let d = dist(ga, go, q.0, q.1); if d < bd { bd = d; bi = i } }
        var a: (Double, Double)?, b: (Double, Double)?
        var j = bi - 1
        while j >= 0 { if dist(p[j].0, p[j].1, ga, go) >= 25 { a = p[j]; break }; j -= 1 }
        j = bi + 1
        while j < p.count { if dist(p[j].0, p[j].1, ga, go) >= 25 { b = p[j]; break }; j += 1 }
        guard let a = a, let b = b else { return "" }
        return sigye(bearing(a.0, a.1, ga, go), bearing(ga, go, b.0, b.1))
    }

    private func munJari(_ g: Gil) -> (Double, Double) {
        if let m = g.mun, m["lat"] != nil, m["lon"] != nil { return (dbl(m["lat"]), dbl(m["lon"])) }
        return (mokLat, mokLon)
    }

    /// 목적지 근처 내리는 곳 안내 한 덩어리
    private func hachaMal(_ g: Gil, _ la: Double, _ lo: Double, _ head: Double, _ gi: Int) -> String {
        let jigeumGil = gi < g.gil.count ? g.gil[gi] : ""
        let namM = namGil(g, gi, la, lo)
        let mp = munJari(g)
        let bang = sigye(head, bearing(la, lo, mp.0, mp.1))
        var s: [String] = []
        if !jigeumGil.isEmpty { s.append("지금 \(eul(jigeumGil)) 달리고 있습니다.") }
        let nm = mokNm
        let gilBit = (!g.mokGil.isEmpty && g.mokGil != jigeumGil) ? " \(ro(g.mokGil)) 들어가" : " 이 길을 따라"
        s.append("\(eun(nm))\(gilBit) 약 \(mMal(namM)) 가면 있습니다.")
        if !bang.isEmpty { s.append("지금 자리에서 보면 \(bang)입니다.") }
        // 마지막 꺾는 곳이 아직 앞에 있으면 함께 말함
        let k = g.guides.count - 1
        if k >= 0 && gdMal[k] == nil {
            let gd = g.guides[k]
            let ga = dbl(gd["lat"]), go = dbl(gd["lon"])
            let dg = dist(la, lo, ga, go)
            let bb = kkeokBang(g, ga, go)
            if dg < namM && !bb.isEmpty && bb != "12시 방향" {
                gdMal[k] = "h"
                let gm = str(gd["geonmul"])
                s.append("약 \(mMal(dg)) 앞 " + (gm.isEmpty ? "" : "\(gm) 앞 ") + "꺾는 곳에서 \(ro(bb)) 꺾어야 합니다.")
            }
        }
        if !g.mokGeonmul.isEmpty && !g.mokGeonmul.contains(nm) && !nm.contains(g.mokGeonmul) { s.append("건물 이름은 \(g.mokGeonmul)입니다.") }
        let munGil = str(g.mun?["gil"])
        if !munGil.isEmpty { s.append("문은 \(munGil) 쪽에 있습니다.") }
        else if !g.mokGil.isEmpty { s.append("건물은 \(g.mokGil)에 붙어 있습니다.") }
        return s.joined(separator: " ")
    }

    /// 2.60.0 (261009-I14, 이사장님 승인) 받아 둔 차 길을 따라 남은 거리 — 길 위(100미터 안)에 있을 때만, 아니면 nil
    ///   (차 안 "남은 거리·곧 부근입니다"를 곧은 거리 대신 실제 갈 길로 셈)
    func namEunGilGeori(_ w: Wichi) -> Double? {
        guard itda, let g = gil else { return nil }
        let (gd0, gi) = gilGeori(g, w.lat, w.lon)
        guard gd0 <= 100 else { return nil }
        return namGil(g, gi, w.lat, w.lon)
    }

    /// 차 안 안내가 위치를 받을 때마다 부름(AnnaeEngine.chaAnnae). 말했으면 참
    func salpim(_ w: Wichi, _ malHagi: (String) -> Void) -> Bool {
        guard itda else { return false }
        let la = w.lat, lo = w.lon, sokM = w.sokdo
        if w.banghyang >= 0 && sokM > 1.5 { chaBang = w.banghyang }
        let head = chaBang
        let lv = jeongdo
        let t = Date()
        let dMok = dist(la, lo, mokLat, mokLon)
        meolJikim.boda(dMok)
        let g = gil
        if g == nil { gilBatgi(la, lo) }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 시속 120킬로미터 넘게 달리거나 기차·고속버스로 알고 있으면 길 벗어남·멀어짐을 말하지 않음
        //   (기차 선로는 찻길과 달라 "길에서 벗어났습니다"가 되풀이되던 일)
        let tg = YeojeongEngine.shared.talgeot
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 10분 안에 기차 빠르기로 달렸거나 빠르기로 기차로 알아챘으면 기차로 봄
        //   (이용자가 차·택시라고 하신 때만 빼고). 기차·고속버스에서는 「여기서 세워 달라고 하십시오」도 하지 않음
        let yy = YeojeongEngine.shared.jigeum
        let chaHwakjeong = (yy?.barojabeum ?? false) && yy?.talgeot == .cha
        let gicha = tg == .gicha || tg == .gosokbeoseu
            || (!chaHwakjeong && (YeojeongEngine.shared.choegeunGicha || YeojeongEngine.shared.sokdoChujeong == .gicha))
        let gosok = sokM * 3.6 > 120 || gicha
        if gosok { bulSijak = nil; meolSijak = nil }

        // 2.133.0 ④ 새 길을 받았으면 돌아가는 길 말을 먼저
        if let dm = dolMal { dolMal = nil; mal(dm, true, malHagi); return true }
        if let g = g {
            let (gd0, gi) = gilGeori(g, la, lo)
            let namM = namGil(g, gi, la, lo)
            if gd0 <= 100 { gilNam = namM }
            // 내리는 곳 안내 — 모든 단계
            if !hacha500 && namM <= 600 && dMok > 120 { hacha500 = true; mal(hachaMal(g, la, lo, head, gi), true, malHagi); return true }
            if !hacha100 && !gicha && (namM <= 100 || dMok <= 80) {
                hacha100 = true
                let mp = munJari(g)
                let bang = sigye(head, bearing(la, lo, mp.0, mp.1))
                // 2.504.0 택시 요금을 세는 중이면 내리실 때 요금도 함께
                let yo = TaxiMiteo.shared.doljung ? " " + TaxiMiteo.shared.jigeumMal() : ""
                mal("곧 " + (bang.isEmpty ? "" : "\(bang)에 ") + mokNm + "입니다. 내리실 준비를 하십시오." + yo, true, malHagi)   // 2.77.0 100미터에서는 내릴 준비
                return true
            }
            // 2.77.0 (261015-I31, 이사장님 승인 2026-10-15 「1」) 30미터 앞 — 내리셔도 좋다고, 내리시면 점지도를 살핀다고
            if !hacha30 && !gicha && (namM <= 30 || dMok <= 30) {
                hacha30 = true
                mal(AnnaeEngine.naerimMal(mokNm), true, malHagi)
                return true
            }
            // 길 벗어남 — 모든 단계. 100미터 넘게 15초
            if gd0 > 100 && sokM > 2 && !gosok {
                if bulSijak == nil { bulSijak = t }
                if let b = bulSijak, t.timeIntervalSince(b) > 15, t.timeIntervalSince(bulMal) > 60 {
                    bulMal = t
                    bulSijak = nil
                    // 열두째 과제 — 거듭 멀어지시면 가실 곳이 바뀌셨는지 한 번 여쭙고, 그 뒤로는 길만 조용히 다시 받음(도착 전이면 5분마다 한 번 알림)
                    let jr = wichi(head, la, lo, mokLat, mokLon, dMok)
                    switch meolJikim.beoseo(dMok, naerim: hacha30, now: t.timeIntervalSince1970) {
                    case .botong: mal("길에서 벗어났습니다. \(eun(mokNm)) 지금 \(jr)입니다.", true, malHagi)
                    case .yeojjum:
                        Girok.shared.namgi("meol_yeojjum", ["m": Int(dMok), "naerim": hacha30])
                        gilBatgi(la, lo, saero: true)
                        mal("\(mokNm)에서 계속 멀어지고 있습니다. 지금 \(jr)입니다. 가실 곳이 바뀌셨으면 새로 가실 곳을 말씀해 주십시오. 그만 가시려면 안내 끝이라고 말씀하십시오.", true, malHagi)
                        return true
                    case .dasi:
                        gilBatgi(la, lo, saero: true)
                        mal("아직 \(mokNm)에서 멀어지고 있습니다. 지금 \(jr)입니다.", true, malHagi)
                        return true
                    case .joyong: gilBatgi(la, lo, saero: true); return false
                    }
                    if Seoljeong.shared.deuraibingDoem, let gn = gilNam { ihalNam = gn; ihalTime = t }   // 2.133.0 ④
                    gilBatgi(la, lo, saero: true)
                    return true
                }
            } else { bulSijak = nil }
            if meolJikim.joyong { return false }   // 열두째 과제 — 떠나온 곳으로 되돌아가는 꺾을 곳은 말하지 않음
            // 2.133.0 ③ 드라이빙 모드 — 다음 큰길 미리 알림(길 위에 있을 때만, 기차 빼고)
            if Seoljeong.shared.deuraibingDoem && !gicha && gd0 <= 60 && t.timeIntervalSince(banEum) >= 6,
               let x = daeumGil(g, gi, la, lo, sokM) { mal(x, false, malHagi); return true }
            // 꺾을 곳 미리 알림 — 보통은 마지막 꺾는 곳만, 자세히는 꺾는 곳마다
            let gds = g.guides
            // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」) 드라이빙 모드를 켜 두셨으면 안내 정도와 상관없이 꺾는 곳마다 미리 알림
            let lvGd = Seoljeong.shared.deuraibingDoem && !gicha ? 3 : lv
            for k in gds.indices {
                if lvGd < 2 { break }
                let majimak = (k == gds.count - 1)
                if lvGd == 2 && !majimak { continue }
                let ga = dbl(gds[k]["lat"]), go = dbl(gds[k]["lon"])
                let dg = dist(la, lo, ga, go)
                let ap = max(120, min(300, (sokM > 0 ? sokM : 10) * 12))
                let st = gdMal[k]
                if dg < ap && dg > 25 && (st == nil || st == "h") && t.timeIntervalSince(banEum) >= 6 {
                    let bb = kkeokBang(g, ga, go)
                    gdMal[k] = "1"
                    if !bb.isEmpty && bb != "12시 방향" {
                        let gm = str(gds[k]["geonmul"]), ir = str(gds[k]["ireum"])
                        let ap2 = !gm.isEmpty ? "\(gm) 앞 " : (!ir.isEmpty ? "\(ir) 쪽 " : "")
                        mal("다음 \(ap2)꺾는 곳에서 \(ro(bb)) 꺾어야 " + (majimak ? "목적지 쪽입니다." : "길대로 갑니다."), false, malHagi)
                        return true
                    }
                }
                if lv == 3 && dg <= 25 && gdMal[k] == "1" && gd0 < 40 { gdMal[k] = "2"; mal("길대로 가고 있습니다.", false, malHagi); return true }
            }
        }

        // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」) 드라이빙 모드 — 앞쪽 단속카메라·구간 단속·과속방지턱·휴게소·졸음쉼터
        if Seoljeong.shared.deuraibingDoem && !gicha && t.timeIntervalSince(banEum) >= 6, let x = DeuraibingAllim.shared.salpim(w, head) {
            mal(x, false, malHagi); return true
        }

        // 멀어짐 — 보통 이상. 30초 넘게 거리가 200미터 넘게 늘면
        if lv >= 2 && !gosok && !meolJikim.joyong {
            if meolSijak == nil || dMok < meolGeori { meolSijak = t; meolGeori = dMok }
            else if let m = meolSijak, t.timeIntervalSince(m) > 30, dMok - meolGeori > 200, t.timeIntervalSince(meolMal) > 90 {
                meolMal = t; meolSijak = t; meolGeori = dMok
                mal("목적지에서 멀어지고 있습니다. \(eun(mokNm)) 지금 \(wichi(head, la, lo, mokLat, mokLon, dMok))입니다.", true, malHagi)
                return true
            }
        }

        // 오래 서 있음 — 자세히만. 꺾는 곳 40미터 안(신호 대기)은 빼고 1분
        if lv == 3 {
            if sokM < 1 {
                if seoSijak == nil { seoSijak = t }
                let sagori = g?.guides.contains { dist(la, lo, dbl($0["lat"]), dbl($0["lon"])) < 40 } ?? false
                if let ss = seoSijak, !sagori, t.timeIntervalSince(ss) > 60, t.timeIntervalSince(seoMal) > 120 {
                    seoMal = t
                    mal("\(Int((t.timeIntervalSince(ss) / 60).rounded()))분째 서 있습니다. \(eun(mokNm)) \(wichi(head, la, lo, mokLat, mokLon, dMok))입니다.", false, malHagi)
                    return true
                }
            } else { seoSijak = nil }
        }
        return false
    }
}
