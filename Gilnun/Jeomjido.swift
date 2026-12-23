// 점지도 자료 — 앱 2.10.0 (빌드 260928-12)
// 웹 길눈의 점지도 창고(jeom.php)를 그대로 씁니다.
//   a=list  점지도 목록      a=get&id  한 길의 점과 표시      a=find&lat&lon  가까운 길부터
//   a=save  점지도에 올리기   a=jimyeong  좌표를 곳 이름으로   a=bopok  보폭 잰 것 남기기
//   a=naeput / naelist / naedel  나만의 점지도를 잠가 맡기기(잠금말은 서버로 가지 않음)
// 나만의 점지도는 폰 안(길눈 자료 칸, 백업 제외)에 둡니다.
import Foundation
import CryptoKit
import CommonCrypto

struct JeomJeom: Codable {
    var lat: Double
    var lon: Double
    var acc: Double?
    var h: Double?
    var t: Double?
    var st: Double? = nil     // 2.63.0 (261010-I17, 이사장님 승인 2026-10-10) 그린 이의 걸음 자리 — 점지도 거리를 걸음으로 셈
    var cad: Double? = nil    // 다음 판(자봉 5단계) 그린 이의 걸음 빠르기(1초에 몇 걸음) — 빠르기에 맞는 보폭으로 거리를 셈
    var m: String? = nil      // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 자봉이 탈것을 타고 가는 동안 찍힌 점(지하철·버스·에스컬레이터) — 걸음으로 안내하지 않음
    // 다음 판(261201, 이사장님 승인 2026-12-01 「1」 — 걷는 동안 위성을 쓰지 않음) 그린 분 몸이 돈 각도의 누계(자이로, 시계 방향 +)
    var dg: Double? = nil
    // 걸음 좌표로 바꾼 뒤에도 남겨 두는 원래 위성 자리(차를 타는 구간의 내릴 곳·여정 목적지에만 씀). 없으면 nil
    var wonLat: Double? = nil
    var wonLon: Double? = nil
}

struct JeomPyo: Codable {
    var lat: Double?
    var lon: Double?
    var name: String?
    var kind: String?
    var cnt: Int?
    var mal: String?
    var t: Double?
    var acc: Double?
    var dist: Double?
    var st: Int? = nil        // 2.55.0 그린 이의 걸음 자리
    var sori: String? = nil   // 2.55.0 자봉 목소리 토막(점검을 거친 mp3, 나스 sori/ 아래 자리)
    // 다음 판(261201, 이사장님 승인 2026-12-01 「1」 — 자봉 2.500.0에 맞춤) 자봉이 새로 남기는 값. 폰 안에 담은 옛 길에도 없을 수 있어 모두 옵셔널
    var garae: [JeomGarae]? = nil   // 점자블록 갈림의 갈래(몇 시 쪽에 무엇)
    var mukeum: [Int]? = nil        // 이어진 계단 칸 수 묶음(쉼터마다 한 수)
    var up: String? = nil           // 계단·에스컬레이터 오르내림(오르막·내리막)
    var jjalbeun: Bool? = nil       // 짧은 계단(끝 표시 없음, cnt 가 칸 수)
    var hwaginPilyo: Bool? = nil    // 자봉이 확인 필요로 남긴 표시
    var bangmyeon: String? = nil    // 승강장 문 번호 표지의 방면
    var wonLat: Double? = nil       // 다음 판(261201) 걸음 좌표로 바꾼 뒤에도 남겨 두는 원래 위성 자리(차 내릴 곳에만 씀)
    var wonLon: Double? = nil

    var ireum: String {
        let n = (name ?? "").trimmingCharacters(in: .whitespaces)
        if !n.isEmpty { return n }
        let k = (kind ?? "").trimmingCharacters(in: .whitespaces)
        return k.isEmpty ? "표시" : k
    }
}

/// 다음 판(261201) 점자블록 갈림의 갈래 하나 — si 는 그린 분이 그 자리에서 바라본 시계 방향
struct JeomGarae: Codable {
    var si: Int
    var gal: String
    var mal: String? = nil
    // 2.508.0 (이사장님 승인 2026-12-18 16시 34분) 협회가 지도에서 찾아 붙인 길 이름과 랜드마크
    var gil: String? = nil
    var raen: String? = nil
    /// 갈림길 설명 방법 — 0 랜드마크로(처음값), 1 길 이름으로, 2 둘 다. 랜드마크가 없는 쪽은 길 이름으로
    static var bangsik: Int {
        get { let v = UserDefaults.standard.integer(forKey: "gn.galSeolmyeong"); return (0...2).contains(v) ? v : 0 }
        set { UserDefaults.standard.set((0...2).contains(newValue) ? newValue : 0, forKey: "gn.galSeolmyeong") }
    }
    static let BANGSIK_IREUM = ["랜드마크로", "길 이름으로", "길 이름과 랜드마크 둘 다"]
    static let BANGSIK_MAL = ["갈림길을 랜드마크로 설명합니다. 12시 방향 경동시장 쪽처럼 말씀드리고, 알려진 곳이 없는 쪽은 길 이름으로 말씀드립니다.",
                              "갈림길을 길 이름으로 설명합니다. 12시 방향 고산자로처럼 말씀드립니다.",
                              "갈림길을 길 이름과 랜드마크 둘 다로 설명합니다. 12시 방향 고산자로, 경동시장 쪽처럼 말씀드립니다."]
    func malGal(_ b: Int) -> String {
        guard let g = gil else { return gal }   // 그린 분이 직접 남긴 갈래는 그대로
        guard let r = raen else { return g }
        return b == 1 ? g : (b == 2 ? "\(g), \(r) 쪽" : "\(r) 쪽")
    }
}

/// 다음 판(261201) 지하철역 안 길(자봉 6단계) — 역 이름·호선(출발·도착 이름은 길의 from·to)
struct JeomYeok: Codable {
    var ireum: String
    var hoseon: String
}

struct JeomGil: Codable, Identifiable {
    var id: String
    var title: String
    var from: String
    var to: String
    var who: String
    var made: String
    var dist: Double
    var pts: [JeomJeom]
    var marks: [JeomPyo]
    var nae: Bool = false
    var matgim: Bool = false
    var ollim: Bool = false
    /// 2.114.0 (261026-I68, 이사장님 승인 2026-10-26 「1」) 점지도 등급 A·B·C와 고칠 곳(그린 이 걸음 자리) — 협회 점검이 매김
    var deunggeup: String? = nil
    var gochilSt: [Int]? = nil
    var bopokJeom: [[Double]]? = nil   // 다음 판(자봉 5단계) 그린 이가 세 번 잰 보폭 [빠르기, 보폭] — 협회 서버 bopok_gochim.jeom
    var stride: Double? = nil   // 2.63.0 그린 이의 보폭(미터) — 그린 이 걸음 × 그린 이 보폭 ÷ 내 보폭으로 걸음 수를 말씀드림
    var yeok: JeomYeok? = nil   // 다음 판(261201) 지하철역 안 길이면 역 정보
    /// 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 점이 걸음 좌표(그린 분 걸음 × 보폭과 몸이 돈 각도로 이은 자리)인가
    var georeumJwa: Bool? = nil
    /// 다음 판(261201) 길의 처음·끝 원래 위성 자리 [위도, 경도](여정 목적지 이름표에만 씀, 걷는 안내에는 쓰지 않음)
    var wonSijak: [Double]? = nil
    var wonKkeut: [Double]? = nil

    /// 다음 판(261201, 이사장님 승인 2026-12-01 「1」 — 걷는 동안 위성을 쓰지 않음)
    /// 점지도의 점을 위성 자리 대신 「그린 분 걸음 × 보폭」과 「그린 분 몸이 돈 각도(자이로)」로만 이어 다시 그림.
    /// 위성은 건물 사이·지하에서 수십 미터씩 튀어(12-01 약수역 기록 가운데값 48미터) 꺾이는 곳·거리·표시 자리를 틀리게 만들기 때문.
    /// 그린 분 처음 방향을 위쪽(0도)으로 둔 걸음 좌표 — 땅 위 실제 방위가 아니라 길의 모양만 담음. 걸음 자리·각도·보폭이 모자라면 nil
    func georeumJwapyo() -> JeomGil? {
        if georeumJwa == true { return self }
        guard let sb = stride, pts.count >= 3 else { return nil }
        guard pts.filter({ $0.st != nil && $0.dg != nil }).count >= pts.count * 8 / 10 else { return nil }
        let jin = pts.filter { $0.lat != 0 && $0.lon != 0 }
        let la0 = jin.first?.lat ?? 37.5665, lo0 = jin.first?.lon ?? 126.978
        let d5 = Array(pts.compactMap { $0.dg }.prefix(5))
        let dg0 = d5.isEmpty ? 0 : d5.reduce(0, +) / Double(d5.count)
        let kosin = max(0.2, cos(la0 * .pi / 180))
        var x = 0.0, y = 0.0
        var apSt: Double? = nil, apDg: Double? = nil
        var out: [JeomJeom] = []
        for p in pts {
            let dg = p.dg ?? apDg
            if let st = p.st, let a = apSt, let g = dg, p.m == nil {
                var bo = sb
                if let bj = bopokJeom, let c = p.cad { bo = JeomEngine.bopokBbareugi(bj, c, sb) }
                let d = abs(st - a) * bo
                let th = (g - dg0) * .pi / 180
                x += d * sin(th); y += d * cos(th)
            }
            if let st = p.st { apSt = st }
            if let g = p.dg { apDg = g }
            var q = p
            q.wonLat = p.lat == 0 ? nil : p.lat; q.wonLon = p.lon == 0 ? nil : p.lon
            q.lat = la0 + y / 111320.0; q.lon = lo0 + x / (111320.0 * kosin); q.acc = 0
            out.append(q)
        }
        // 표시는 그린 분 걸음 자리(st)로 걸음 좌표 위에 놓음. 걸음 자리가 없는 옛 표시는 원래 위성 자리에서 가장 가까운 점으로
        var ma: [JeomPyo] = []
        for m in marks {
            var k = -1
            if let mst = m.st.map({ Double($0) }) {
                var bd = 1e9
                for (i, q) in pts.enumerated() { if let s0 = q.st, abs(s0 - mst) < bd { bd = abs(s0 - mst); k = i } }
            }
            if k < 0, let la = m.lat, let lo = m.lon, la != 0 {
                var bd = 1e9
                for (i, q) in pts.enumerated() where q.lat != 0 { let d = WichiEngine.geori(la, lo, q.lat, q.lon); if d < bd { bd = d; k = i } }
            }
            guard k >= 0 else { continue }
            var x2 = m
            x2.wonLat = m.lat; x2.wonLon = m.lon; x2.lat = out[k].lat; x2.lon = out[k].lon
            ma.append(x2)
        }
        var g = self
        g.pts = out; g.marks = ma; g.georeumJwa = true
        if let a = jin.first { g.wonSijak = [a.lat, a.lon] }
        if let b = jin.last { g.wonKkeut = [b.lat, b.lon] }
        return g
    }

    static func batgi(_ o: [String: Any]) -> JeomGil? {
        let pts: [JeomJeom] = ((o["pts"] as? [[String: Any]]) ?? []).compactMap { p in
            let st = Chatgi.su(p["st"]), dg = Chatgi.su(p["dg"])
            // 다음 판(261201) 위성 자리가 없는 점(역 안·지하)도 걸음 자리와 각도가 있으면 버리지 않음 — 걸음 좌표로 이음
            let la = Chatgi.su(p["lat"]) ?? 0, lo = Chatgi.su(p["lon"]) ?? 0
            if (la == 0 || lo == 0) && (st == nil || dg == nil) { return nil }
            let tm = (p["m"] as? String) ?? ""
            var jj = JeomJeom(lat: la, lon: lo, acc: Chatgi.su(p["acc"]), h: Chatgi.su(p["h"]), t: Chatgi.su(p["t"]), st: st, m: tm.isEmpty ? nil : tm)
            jj.cad = Chatgi.su(p["cad"])   // 다음 판(자봉 5단계)
            jj.dg = dg
            return jj
        }
        // 2.59.0 (점검 — 자봉 앱과 잇기) 자봉은 위성이 흐린 자리(지하·실내)의 표시를 위치 없이 올림. 예전엔 길눈이 그런 표시를 버려
        // 지하 계단·문 표시가 사라졌음 — 같은 걸음 자리(st), 없으면 가까운 때(t)의 위치 있는 점으로 채움(안드로이드와 같음)
        let wonJeom: [(st: Double?, t: Double?, lat: Double, lon: Double)] = ((o["pts"] as? [[String: Any]]) ?? []).compactMap { p in
            guard let la = Chatgi.su(p["lat"]), let lo = Chatgi.su(p["lon"]), la != 0, lo != 0 else { return nil }
            return (Chatgi.su(p["st"]), Chatgi.su(p["t"]), la, lo)
        }
        func chaeum(_ m: [String: Any]) -> (Double, Double)? {
            if let st = Chatgi.su(m["st"]) {
                let h = wonJeom.filter { $0.st != nil }.min { abs($0.st! - st) < abs($1.st! - st) }
                if let h = h { return (h.lat, h.lon) }
            }
            if let t = Chatgi.su(m["t"]) {
                let h = wonJeom.filter { $0.t != nil }.min { abs($0.t! - t) < abs($1.t! - t) }
                if let h = h { return (h.lat, h.lon) }
            }
            return nil
        }
        let marks: [JeomPyo] = ((o["marks"] as? [[String: Any]]) ?? []).map { m in
            var la = Chatgi.su(m["lat"]), lo = Chatgi.su(m["lon"])
            if la == nil || lo == nil || la == 0 || lo == 0, let c = chaeum(m) { la = c.0; lo = c.1 }
            var jp = JeomPyo(lat: la, lon: lo, name: m["name"] as? String, kind: m["kind"] as? String,
                    cnt: Chatgi.su(m["cnt"]).map { Int($0) }, mal: m["mal"] as? String, t: Chatgi.su(m["t"]),
                    acc: Chatgi.su(m["acc"]), dist: Chatgi.su(m["dist"]), st: Chatgi.su(m["st"]).map { Int($0) })
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉 2.500.0 새 값
            let ga: [JeomGarae] = ((m["garaeMok"] as? [[String: Any]]) ?? []).compactMap { x in
                let si = Chatgi.su(x["si"]).map { Int($0) } ?? 0
                let gal = ((x["gal"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
                guard (1...12).contains(si), !gal.isEmpty else { return nil }
                let ml = ((x["mal"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
                let gi = ((x["gil"] as? String) ?? "").trimmingCharacters(in: .whitespaces), ra = ((x["raen"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
                return JeomGarae(si: si, gal: gal, mal: ml.isEmpty ? nil : ml, gil: gi.isEmpty ? nil : gi, raen: ra.isEmpty ? nil : ra)
            }
            if !ga.isEmpty { jp.garae = ga }
            let mk = ((m["mukeum"] as? [Any]) ?? []).compactMap { Chatgi.su($0).map { Int($0) } }.filter { (1...200).contains($0) }
            if mk.count >= 2 { jp.mukeum = mk }
            if let u = m["up"] as? String, u == "오르막" || u == "내리막" { jp.up = u }
            if (m["jjalbeun"] as? Bool) == true { jp.jjalbeun = true }
            if (m["hwaginPilyo"] as? Bool) == true { jp.hwaginPilyo = true }
            if let b = (m["bangmyeon"] as? String)?.trimmingCharacters(in: .whitespaces), !b.isEmpty { jp.bangmyeon = b }
            if let g = m["garae"] as? [[String: Any]], jp.garae == nil {   // 폰 안에 담은 길(Codable)은 garae 로 담김
                let gb = g.compactMap { x -> JeomGarae? in
                    guard let si = Chatgi.su(x["si"]).map({ Int($0) }), (1...12).contains(si), let gal = x["gal"] as? String, !gal.isEmpty else { return nil }
                    return JeomGarae(si: si, gal: gal, mal: x["mal"] as? String, gil: x["gil"] as? String, raen: x["raen"] as? String)
                }
                if !gb.isEmpty { jp.garae = gb }
            }
            return jp
        }
        // 2.55.0 목소리 따라 걷기 — 받아쓰기·mp3 를 거친 토막만, 같은 걸음 자리의 표시에 붙임(이사장님 확정 방식)
        var marks2 = marks
        for t in (o["sori"] as? [[String: Any]]) ?? [] {
            guard let pail = t["pail"] as? String, pail.hasSuffix(".mp3"), let st = Chatgi.su(t["st"]).map({ Int($0) }) else { continue }
            let pn = (t["pyosi"] as? String) ?? ""
            if let k = marks2.firstIndex(where: { $0.st == st && $0.sori == nil && (pn.isEmpty || $0.name == pn) }) ?? marks2.firstIndex(where: { $0.st == st && $0.sori == nil }) {
                marks2[k].sori = pail
            }
        }
        // 다음 판(자봉 5단계) 협회가 고른 그린 이의 말(malgil, goreum) — 같은 걸음 자리(3걸음 안) 표시에 덧붙이고, 없으면 말 표시로 끼움
        for x in (o["malgil"] as? [[String: Any]]) ?? [] {
            guard (x["goreum"] as? Bool) == true, let ml = (x["mal"] as? String)?.trimmingCharacters(in: .whitespaces), !ml.isEmpty,
                  let st = Chatgi.su(x["st"]).map({ Int($0) }) else { continue }
            if let k = marks2.firstIndex(where: { ($0.st ?? -99) >= st - 3 && ($0.st ?? -99) <= st + 3 && ($0.mal ?? "").isEmpty && $0.kind != "malgil" }) {
                marks2[k].mal = "그린 분이 남긴 말입니다. " + ml
            } else if let c = chaeum(["st": st]) {
                marks2.append(JeomPyo(lat: c.0, lon: c.1, name: "그린 분이 남긴 말", kind: "malgil", cnt: nil, mal: ml, t: nil, acc: nil, dist: nil, st: st))
            }
        }
        marks2.sort { ($0.st ?? 0) < ($1.st ?? 0) }
        var gg = JeomGil(id: Nas.gul(o["id"]), title: Nas.gul(o["title"]), from: Nas.gul(o["from"]), to: Nas.gul(o["to"]),
                       who: Nas.gul(o["who"]), made: Nas.gul(o["made"]), dist: Chatgi.su(o["dist"]) ?? 0,
                       pts: pts, marks: marks2)
        if let sb = Chatgi.su(o["stride"]), sb > 0.3, sb < 1.2 { gg.stride = sb }
        if let bj = (o["bopok_gochim"] as? [String: Any])?["jeom"] as? [[Any]] {   // 다음 판(자봉 5단계)
            let jeom = bj.compactMap { a -> [Double]? in a.count == 2 ? (Chatgi.su(a[0]).flatMap { x in Chatgi.su(a[1]).map { [x, $0] } }) : nil }
            if jeom.count >= 2 { gg.bopokJeom = jeom }
        }
        // 2.504.0 (261210-I107, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 그린 분 보폭이 잘못 재어졌어도(12-06 그린 길 0.3미터) 길을 버리지 않음.
        //   그린 분이 세 번 잰 보폭의 가운데값을 쓰고, 그것도 없으면 내 보폭을 그린 분 보폭으로 놓아 그린 분 걸음 수를 그대로 말씀드림. 위성 거리로 메우지 않음
        if gg.stride == nil {
            let bs = (gg.bopokJeom ?? []).compactMap { $0.count == 2 ? $0[1] : nil }.filter { $0 > 0.2 && $0 < 1.2 }.sorted()
            if !bs.isEmpty { gg.stride = bs[bs.count / 2] }
            else { let b = Seoljeong.shared.bopok; gg.stride = (b > 0.3 && b < 1.2) ? b : 0.7 }
        }
        let dg = Nas.gul(o["deunggeup"]); if !dg.isEmpty { gg.deunggeup = dg }   // 2.114.0
        // 다음 판(261201) 지하철역 안 길 — 출발·도착 이름은 자봉이 정한 from·to(「3호선 약수역 5번 출구」·「… 승강장 문 4-2 앞」)
        if let y = o["yeok"] as? [String: Any] {
            let ir = ((y["ireum"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
            if !ir.isEmpty { gg.yeok = JeomYeok(ireum: ir, hoseon: ((y["hoseon"] as? String) ?? "").trimmingCharacters(in: .whitespaces)) }
        }
        gg.gochilSt = ((o["gochil_st"] as? [Any]) ?? []).compactMap { Chatgi.su($0).map { Int($0) } }
        return gg
    }

    /// 되돌아가는 길 — 점을 거꾸로, 표시 이름도 거꾸로(오른쪽 꺾임 ↔ 왼쪽 꺾임 등)
    func dwit() -> JeomGil {
        var g = self
        g.pts = pts.reversed()
        var out: [JeomPyo] = marks.map { m in
            var x = m
            x.sori = nil   // 2.55.0 되돌아가는 길에서는 목소리 토막을 들려 드리지 않음(방향이 거꾸로라서)
            if let n = m.name { x.name = JeomGil.DWIT[n] ?? n }
            if let k = m.kind { x.kind = JeomGil.DWIT[k] ?? k }
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 거꾸로 걸으면 — 갈래는 바라보는 쪽이 반대라 6시간 돌림, 짧은 계단은 오르내림이 뒤바뀜
            x.garae = m.garae?.map { var gg = $0; gg.si = ($0.si + 5) % 12 + 1; return gg }   // 12시→6시, 3시→9시, 6시→12시
            if m.jjalbeun == true { x.up = JeomGil.upDwit(m.up) }
            return x
        }
        // 다음 판(261201) 표시가 모두 그린 이 걸음 자리(st)를 가졌으면 짝 찾기를 걸음 자리 차례로 — 역 안처럼 위성이 수십 미터 흔들리는 곳에서
        //   위성 자리로 짝을 찾으면 다른 계단 끝과 짝지을 수 있음
        let stDa = !marks.isEmpty && marks.allSatisfy { $0.st != nil }
        // 2.12.0 계단과 건널목은 시작과 끝을 짝지어 바꿈 — 거꾸로 걸으면 끝이 시작이 됨
        func jari(_ m: JeomPyo) -> Int {
            if stDa { return m.st ?? -1 }
            guard let la = m.lat, let lo = m.lon, la != 0 else { return -1 }
            var b = -1, bd = 1e9
            for (k, p) in pts.enumerated() {
                let d = WichiEngine.geori(la, lo, p.lat, p.lon)
                if d < bd { bd = d; b = k }
            }
            return b
        }
        let ix = marks.map(jari)
        func gyedan(_ n: String) -> Bool { n.contains("계단") }
        func geonneol(_ n: String) -> Bool { n.contains("횡단보도") || n.contains("건널목") }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 에스컬레이터도 계단처럼 짝을 바꿈 — 예전엔 오름·내림만 그 자리에서 뒤집어
        //   거꾸로 걸을 때 먼저 닿는 원래 내림 자리에서 "에스컬레이터 내림", 원래 타던 자리에서 "내려감"으로 거꾸로 알렸음.
        //   이제 원래 내림 자리가 타는 곳(방향을 뒤집어 "에스컬레이터 내려감/올라감"), 원래 타던 자리가 "에스컬레이터 내림"
        func eseu(_ n: String) -> Bool { n.contains("에스컬레이터") }
        func elli(_ n: String) -> Bool { n == "엘리베이터 탐" || n == "엘리베이터 내림" }   // 다음 판(261201) 자봉 역 안 엘리베이터 짝
        func kkeutIn(_ n: String) -> Bool { (eseu(n) || elli(n)) ? n.contains("내림") : n.contains("끝") }
        var sseun = Set<Int>()
        for (n, m) in marks.enumerated() {
            let nm = m.ireum
            let gy = gyedan(nm), gn = geonneol(nm), es = eseu(nm), el = elli(nm)
            // 다음 판(261201) 짧은 계단(「계단 3칸」)은 끝 표시가 없음 — 뒤에 오는 다른 계단의 끝과 짝짓지 않음
            guard (gy || gn || es || el), m.jjalbeun != true, !kkeutIn(nm), ix[n] >= 0 else { continue }
            var e: Int?
            for (k, q) in marks.enumerated() where k != n && !sseun.contains(k) && ix[k] >= ix[n] && kkeutIn(q.ireum) && q.jjalbeun != true {
                let qn = q.ireum
                guard es ? eseu(qn) : (el ? elli(qn) : (gy ? gyedan(qn) : geonneol(qn))) else { continue }
                if e == nil || ix[k] < ix[e!] { e = k }
            }
            guard let ek = e else { continue }
            sseun.insert(ek); sseun.insert(n)
            if es {
                out[ek].name = JeomGil.DWIT[nm] ?? nm
                out[ek].kind = marks[n].kind.map { JeomGil.DWIT[$0] ?? $0 }
                out[ek].up = JeomGil.upDwit(m.up)
                out[n].name = marks[ek].ireum
                out[n].kind = marks[ek].kind
                out[n].up = nil
            } else if el {
                out[ek].name = "엘리베이터 탐"
                out[n].name = "엘리베이터 내림"
            } else if gy {
                out[ek].name = JeomGil.DWIT[nm] ?? nm
                out[ek].cnt = m.cnt
                // 다음 판(261201) 이어진 계단 묶음은 차례를 거꾸로, 오르내림은 뒤집음, 확인 필요와 그린 분 말은 시작 쪽으로 옮김
                out[ek].mukeum = m.mukeum.map { Array($0.reversed()) }
                out[ek].up = JeomGil.upDwit(m.up)
                out[ek].hwaginPilyo = m.hwaginPilyo
                if (out[ek].mal ?? "").isEmpty { out[ek].mal = m.mal }
                out[n].name = "계단 끝"
                out[n].cnt = nil
                out[n].mukeum = nil; out[n].up = nil; out[n].hwaginPilyo = nil; out[n].mal = nil
            } else {
                out[ek].name = nm
                out[ek].dist = m.dist
                out[n].name = marks[ek].ireum
            }
        }
        // 2.109.0 (261025-I63) 굽은 길도 짝을 바꿈 — 원래 끝 자리가 시작이 되고, 방향은 거울처럼(3시 ↔ 9시), 걸음 수는 그대로
        func gubeun(_ n: String) -> Bool { n.contains("굽은 길") }
        for (n, m) in marks.enumerated() where gubeun(m.ireum) && m.ireum.contains("시작") && ix[n] >= 0 && !sseun.contains(n) {
            var e: Int?
            for (k, q) in marks.enumerated() where k != n && !sseun.contains(k) && ix[k] >= ix[n] && q.ireum == "굽은 길 끝" {
                if e == nil || ix[k] < ix[e!] { e = k }
            }
            guard let ek = e else { continue }
            sseun.insert(ek); sseun.insert(n)
            var dwiIreum = "굽은 길 시작"
            if let r = m.ireum.range(of: "(1[0-2]|[1-9])시", options: .regularExpression), let h = Int(m.ireum[r].dropLast()) {
                dwiIreum = "\(h == 12 ? 12 : 12 - h)시 방향으로 굽은 길 시작"
            }
            out[ek].name = dwiIreum
            out[ek].cnt = m.cnt
            out[ek].dist = m.dist
            out[n].name = "굽은 길 끝"
            out[n].cnt = nil
        }
        // 짝이 없는 건널목 끝은 거꾸로 걸으면 건너기 시작
        for (n, m) in marks.enumerated() where !sseun.contains(n) && geonneol(m.ireum) && m.ireum.contains("끝") {
            out[n].name = m.ireum.replacingOccurrences(of: "끝", with: "시작")
        }
        g.marks = out.reversed()
        g.from = to
        g.to = from
        g.wonSijak = wonKkeut; g.wonKkeut = wonSijak   // 다음 판(261201)
        return g
    }

    /// 다음 판(261201) 거꾸로 걸으면 오르막은 내리막
    static func upDwit(_ u: String?) -> String? { u == "오르막" ? "내리막" : (u == "내리막" ? "오르막" : u) }

    static let DWIT: [String: String] = [
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 유턴 — 거꾸로 걸으면 도는 쪽이 거울처럼(3시 ↔ 9시)
        "3시 방향으로 유턴": "9시 방향으로 유턴", "9시 방향으로 유턴": "3시 방향으로 유턴",
        "왼쪽으로 꺾임": "3시 방향으로 꺾임", "오른쪽으로 꺾임": "9시 방향으로 꺾임",
        // 2.53.0 시계 방향 꺾임 — 거꾸로 걸으면 거울처럼(2시 ↔ 10시)
        "1시 방향으로 꺾임": "11시 방향으로 꺾임", "2시 방향으로 꺾임": "10시 방향으로 꺾임", "3시 방향으로 꺾임": "9시 방향으로 꺾임",
        "4시 방향으로 꺾임": "8시 방향으로 꺾임", "5시 방향으로 꺾임": "7시 방향으로 꺾임", "7시 방향으로 꺾임": "5시 방향으로 꺾임",
        "8시 방향으로 꺾임": "4시 방향으로 꺾임", "9시 방향으로 꺾임": "3시 방향으로 꺾임", "10시 방향으로 꺾임": "2시 방향으로 꺾임",
        "11시 방향으로 꺾임": "1시 방향으로 꺾임",
        "올라가는 계단 시작": "내려가는 계단 시작", "내려가는 계단 시작": "올라가는 계단 시작",
        "오름턱": "내림턱", "내림턱": "오름턱",
        "오르막": "내리막", "내리막": "오르막",   // 261126 자봉 새 지점어 — 거꾸로 걸으면 오르막이 내리막
        // 2.109.0 점자블록 — 거꾸로 걸으면 끊김과 이어짐이 뒤바뀜
        "점자블록 끊김": "점자블록 다시 이어짐", "점자블록 다시 이어짐": "점자블록 끊김", "점자블록 있음": "점자블록 끊김",
        "낙상 주의 시작 3시 쪽": "낙상 주의 시작 9시 쪽", "낙상 주의 시작 9시 쪽": "낙상 주의 시작 3시 쪽",   // 2.63.0 거꾸로 걸으면 위험한 쪽도 거울처럼
        "횡단보도 건너기 시작": "횡단보도 건너기 끝", "횡단보도 건너기 끝": "횡단보도 건너기 시작",
        "엘리베이터 올라감": "엘리베이터 내려감", "엘리베이터 내려감": "엘리베이터 올라감",
        // 2.59.0 (점검) 자봉 표시의 탈것 짝 — 거꾸로 걸으면 오름과 내림, 탐과 내림이 바뀜(안드로이드와 같음)
        "에스컬레이터 올라감": "에스컬레이터 내려감", "에스컬레이터 내려감": "에스컬레이터 올라감",
        "지하철 탐": "지하철 내림", "지하철 내림": "지하철 탐",
        "버스 탐": "버스 내림", "버스 내림": "버스 탐"
    ]
}

/// 점지도 목록의 한 줄(가까운 길부터)
struct JeomMok: Identifiable, Hashable {
    let id: String
    let title: String
    let from: String
    let to: String
    let who: String
    let dist: Double
    let near: Double
    let pyo: Int
    let slat: Double, slon: Double, elat: Double, elon: Double
    var deunggeup: String = ""   // 2.114.0 점지도 등급

    var julMal: String {
        var m = title.isEmpty ? "\(from)에서 \(to)까지" : title
        m += ", \(Annae.geoMal(dist))"
        if near >= 0 { m += near < 15 ? ", 지금 이 길 위" : ", 여기서 \(Annae.geoMal(near))" }
        if !deunggeup.isEmpty { m += ", \(deunggeup)급" }   // 2.114.0
        if pyo > 0 { m += ", 표시 \(pyo)개" }
        if !who.isEmpty { m += ", 그린 분 \(who)" }
        return m
    }
}

/// 2.143.0 걸어가실 곳에 맞는 점지도 후보 하나 — 등급(A·B·C, 없으면 빈 글자)
struct JeomHubo: Hashable {
    let mal: String
    let gugan: [JeomGugan]
    let deunggeup: String
    let geori: Double
    /// 등급을 붙인 이름 — 「A급 남산 산책로 B코스에서 국립극장까지 점지도」
    var deungMal: String { (deunggeup.isEmpty ? "등급 매기기 전 " : "\(deunggeup)급 ") + mal + (geori > 0 ? ", \(Annae.geoMal(geori))" : "") }
}

/// 이어진 길 한 줄(2.11.0)
struct JeomIeum: Identifiable {
    let from: String
    let to: String
    let dist: Double
    let gugan: [JeomGugan]
    var id: String { gugan.map { $0.id + ($0.dwit ? "|r" : "") }.joined(separator: ",") }
    var julMal: String { "\(from)에서 \(to)까지 — 길 \(gugan.count)개 이어서, \(Annae.geoMal(dist))" }
}

enum Jeomjido {
    static let MUNJE = ["점자블록이 없어졌습니다", "공사 중입니다", "무엇인가 길을 막고 있습니다",
                        "소리 안내가 나지 않습니다", "바닥이 파였거나 턱이 생겼습니다", "그 밖의 문제"]

    static func jari(_ la: Double, _ lo: Double) -> [(String, String)] {
        [("lat", String(format: "%.7f", la)), ("lon", String(format: "%.7f", lo))]
    }

    /// 가까운 점지도부터(내 자리 기준) — 못 받으면 nil
    static func gakkaun(_ la: Double, _ lo: Double) async -> [JeomMok]? {
        guard let o = await Nas.get("jeom.php", [("a", "find")] + jari(la, lo)) else { return nil }
        return ((o["rows"] as? [[String: Any]]) ?? []).compactMap { r in
            let id = Nas.gul(r["id"])
            guard !id.isEmpty else { return nil }
            return JeomMok(id: id, title: Nas.gul(r["title"]), from: Nas.gul(r["from"]), to: Nas.gul(r["to"]),
                           who: Nas.gul(r["who"]), dist: Chatgi.su(r["dist"]) ?? 0, near: Chatgi.su(r["near"]) ?? -1,
                           pyo: Int(Chatgi.su(r["marks"]) ?? 0),
                           slat: Chatgi.su(r["slat"]) ?? 0, slon: Chatgi.su(r["slon"]) ?? 0,
                           elat: Chatgi.su(r["elat"]) ?? 0, elon: Chatgi.su(r["elon"]) ?? 0,
                           deunggeup: Nas.gul(r["deunggeup"]))
        }
    }

    /// 한 길 불러오기 — 나만의 점지도(nae_)는 폰 안에서
    static func bulleoogi(_ id: String) async -> JeomGil? {
        if id.hasPrefix("nae_") { return NaeGil.shared.chatgi(id) }
        guard let o = await Nas.get("jeom.php", [("a", "get"), ("id", id)]) else { return nil }
        return JeomGil.batgi(o)
    }

    /// 2.143.0 (261126 이사장님 지시 「점지도가 있으면 A급부터 C급까지 소개하고 제공」) 맞는 점지도 후보 — 등급 높은 것부터(A·B·C·등급 없음), 같은 등급이면 목적지에 가까운 것부터, 세 개까지.
    ///   통신이 막혀 가까운 점지도를 받지 못하면 두 번 더 물어봄(못 받은 것을 「점지도 없음」으로 여기지 않게). 끝내 못 받으면 nil
    static func matneunGilDeul(_ me: Wichi, _ mok: Jangso) async -> [JeomHubo]? {
        var r: [JeomMok]? = nil
        for i in 0..<3 {
            r = await gakkaun(me.lat, me.lon)
            if r != nil { break }
            if i < 2 { try? await Task.sleep(nanoseconds: 1_500_000_000) }
        }
        guard let rr = r else {
            Girok.shared.namgi("jeom_hubo_tongsin", [:])
            return nil
        }
        var l: [(JeomHubo, Double)] = []
        var bon = Set<String>()
        for m in rr {
            // 2.502.0 (261207, 이사장님 지적 「점지도가 우선이라 해도 위성을 먼저 잡았다」) 바로 걷는 길은 출발점 가까이,
            //   되돌아가는 길은 도착점 가까이 계셔야 함 — 전에는 출발점과의 거리만 보아, 도착점 앞에 서 계셔도 되돌아가는 점지도를 빼먹음
            //   (12-07 14시 38분 서울시의회 앞: 「서울특별시의회 본관 → 정동 5-5」 점지도의 도착점 8미터 앞에서 위성 안내로 감)
            let eoS = m.slat != 0 ? WichiEngine.geori(me.lat, me.lon, m.slat, m.slon) : (m.near >= 0 ? m.near : 1e9)
            let eoE = m.elat != 0 ? WichiEngine.geori(me.lat, me.lon, m.elat, m.elon) : 1e9
            guard min(eoS, eoE) <= 50 else { continue }
            let ap = WichiEngine.geori(mok.lat, mok.lon, m.elat, m.elon)
            let dw = WichiEngine.geori(mok.lat, mok.lon, m.slat, m.slon)
            let dwit: Bool
            let kkeut: Double
            if eoS <= 50 && ap <= 80 && (dw > 80 || ap <= dw) { dwit = false; kkeut = ap } else if eoE <= 50 && dw <= 80 { dwit = true; kkeut = dw } else { continue }
            guard !bon.contains(m.id) else { continue }
            bon.insert(m.id)
            let nm = dwit ? "\(m.to)에서 \(m.from)까지 되돌아가는 점지도" : (m.title.isEmpty ? "\(m.from)에서 \(m.to)까지 점지도" : "\(m.title) 점지도")
            l.append((JeomHubo(mal: nm, gugan: [JeomGugan(id: m.id, dwit: dwit)], deunggeup: m.deunggeup.uppercased(), geori: m.dist), kkeut))
        }
        for g in NaeGil.shared.mokrok where g.pts.count >= 3 {
            guard let s = g.pts.first, let e = g.pts.last, !bon.contains(g.id) else { continue }
            let jari = g.pts.map { WichiEngine.geori(me.lat, me.lon, $0.lat, $0.lon) }.min() ?? 1e9
            guard jari <= 50 else { continue }
            let ap = WichiEngine.geori(mok.lat, mok.lon, e.lat, e.lon)
            let dw = WichiEngine.geori(mok.lat, mok.lon, s.lat, s.lon)
            let dwit: Bool
            let kkeut: Double
            if ap <= 80 && (dw > 80 || ap <= dw) { dwit = false; kkeut = ap } else if dw <= 80 { dwit = true; kkeut = dw } else { continue }
            bon.insert(g.id)
            let nm = dwit ? "\(g.to)에서 \(g.from)까지 되돌아가는 나만의 길" : (g.title.isEmpty ? "\(g.from)에서 \(g.to)까지 나만의 길" : "\(g.title), 나만의 길")
            l.append((JeomHubo(mal: nm, gugan: [JeomGugan(id: g.id, dwit: dwit)], deunggeup: "", geori: g.dist), kkeut))
        }
        func sun(_ d: String) -> Int { d == "A" ? 0 : (d == "B" ? 1 : (d == "C" ? 2 : 3)) }
        l.sort { sun($0.0.deunggeup) != sun($1.0.deunggeup) ? sun($0.0.deunggeup) < sun($1.0.deunggeup) : $0.1 < $1.1 }
        if !l.isEmpty { return Array(l.prefix(3).map { $0.0 }) }
        // 한 점지도로 닿지 않으면 협회가 이어 둔 길
        if let m = await matneunGil(me, mok) { return [JeomHubo(mal: m.0, gugan: m.1, deunggeup: "", geori: 0)] }
        return []
    }

    /// 2.504.0 (261210-I107, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 목적지까지 닿는 점지도 — 내가 시작점에서 멀리 있어도 찾음.
    ///   끝이 목적지 80미터 안이면 그대로, 시작이 목적지 80미터 안이면 되돌아가는 길로. 등급 높은 것, 같으면 시작점이 나에게 가까운 것
    struct MokjeokJeom { let id: String; let dwit: Bool; let sijak: Jangso; let mal: String; let deunggeup: String }
    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 점지도 시작점에 들를 만한가 — 12-23 13시 10분, 센터 59미터 앞에 내리셨는데 점지도 시작점(제기동역 2번출구)까지
    ///   640미터를 되돌아가라 한 일. 시작점이 1킬로미터 안이고, 목적지보다 가까우며, 들러 가도 많이 돌지 않을 때만 들름
    static func deulreolManhan(_ la: Double, _ lo: Double, _ mok: Jangso, _ sijak: Jangso) -> Bool {
        let eo = WichiEngine.geori(la, lo, sijak.lat, sijak.lon), jik = WichiEngine.geori(la, lo, mok.lat, mok.lon)
        return eo <= 1000 && eo < jik && eo + WichiEngine.geori(sijak.lat, sijak.lon, mok.lat, mok.lon) <= jik * 1.8 + 100
    }
    /// 들르지 않을 때 드리는 말
    static func andeulleumMal(_ la: Double, _ lo: Double, _ mok: Jangso, _ sijak: Jangso) -> String {
        let gakka = WichiEngine.geori(la, lo, mok.lat, mok.lon) <= WichiEngine.geori(la, lo, sijak.lat, sijak.lon) || WichiEngine.geori(la, lo, sijak.lat, sijak.lon) <= 1000
        return "점지도는 \(sijak.ireum)에서 시작합니다. " + (gakka ? "그곳으로 돌아가지 않고 \(mok.ireum) 쪽으로 바로 안내합니다."
            : "지금은 그곳에서 멀어 \(mok.ireum) 쪽으로 바로 안내하고, 점지도 시작점 가까이에 가시면 점지도로 안내합니다.")
    }
    static func mokjeokJeomGil(_ me: Wichi?, _ mok: Jangso) async -> MokjeokJeom? {
        guard let r = await gakkaun(mok.lat, mok.lon) else { return nil }
        func sun(_ d: String) -> Int { let u = d.uppercased(); return u == "A" ? 0 : (u == "B" ? 1 : (u == "C" ? 2 : 3)) }
        var best: (MokjeokJeom, Int, Double)?
        for m in r where m.slat != 0 && m.elat != 0 {
            let ap = WichiEngine.geori(mok.lat, mok.lon, m.elat, m.elon)
            let dw = WichiEngine.geori(mok.lat, mok.lon, m.slat, m.slon)
            let dwit: Bool
            if ap <= 80 && ap <= dw { dwit = false } else if dw <= 80 { dwit = true } else { continue }
            let sla = dwit ? m.elat : m.slat, slo = dwit ? m.elon : m.slon
            let sIreum = dwit ? m.to : m.from
            let eo = me.map { WichiEngine.geori($0.lat, $0.lon, sla, slo) } ?? 0
            let mal = dwit ? "\(m.to)에서 \(m.from)까지 되돌아가는 점지도" : "\(m.from)에서 \(m.to)까지 점지도"
            let x = MokjeokJeom(id: m.id, dwit: dwit, sijak: Jangso(ireum: sIreum.isEmpty ? "점지도 시작점" : sIreum, juso: "", lat: sla, lon: slo),
                                mal: mal, deunggeup: m.deunggeup.uppercased())
            if let b = best, b.1 < sun(m.deunggeup) || (b.1 == sun(m.deunggeup) && b.2 <= eo) { continue }
            best = (x, sun(m.deunggeup), eo)
        }
        return best?.0
    }

    /// 걸어가실 곳에 맞는 점지도 — 시작이 가까이(50미터 안) 있고 끝이 목적지 가까이(80미터 안)인 길. 거꾸로 걸어도 맞으면 되돌아가기로.
    static func matneunGil(_ me: Wichi, _ mok: Jangso) async -> (String, [JeomGugan])? {
        guard let r = await gakkaun(me.lat, me.lon) else { return nil }
        var best: (JeomMok, Bool, Double)?
        for m in r {
            // 2.502.0 (261207) 바로 걷는 길은 출발점, 되돌아가는 길은 도착점 가까이(50미터 안)
            let eoS = m.slat != 0 ? WichiEngine.geori(me.lat, me.lon, m.slat, m.slon) : (m.near >= 0 ? m.near : 1e9)
            let eoE = m.elat != 0 ? WichiEngine.geori(me.lat, me.lon, m.elat, m.elon) : 1e9
            guard min(eoS, eoE) <= 50 else { continue }
            let ap = WichiEngine.geori(mok.lat, mok.lon, m.elat, m.elon)
            let dw = WichiEngine.geori(mok.lat, mok.lon, m.slat, m.slon)
            if eoS <= 50, ap <= 80, best == nil || ap < best!.2 { best = (m, false, ap) }
            if eoE <= 50, dw <= 80, best == nil || dw < best!.2 { best = (m, true, dw) }
        }
        for g in NaeGil.shared.mokrok where g.pts.count >= 3 {
            guard let s = g.pts.first, let e = g.pts.last else { continue }
            let jari = g.pts.map { WichiEngine.geori(me.lat, me.lon, $0.lat, $0.lon) }.min() ?? 1e9
            guard jari <= 50 else { continue }
            let ap = WichiEngine.geori(mok.lat, mok.lon, e.lat, e.lon)
            let dw = WichiEngine.geori(mok.lat, mok.lon, s.lat, s.lon)
            let jm = JeomMok(id: g.id, title: g.title, from: g.from, to: g.to, who: "", dist: g.dist, near: jari,
                             pyo: g.marks.count, slat: s.lat, slon: s.lon, elat: e.lat, elon: e.lon)
            if ap <= 80, best == nil || ap < best!.2 { best = (jm, false, ap) }
            if dw <= 80, best == nil || dw < best!.2 { best = (jm, true, dw) }
        }
        if let b = best {
            let g = b.0, dw = b.1
            let nm = dw ? "\(g.to)에서 \(g.from)까지 되돌아가는 점지도" : (g.title.isEmpty ? "\(g.from)에서 \(g.to)까지 점지도" : "\(g.title) 점지도")
            return (nm, [JeomGugan(id: g.id, dwit: dw)])
        }
        // 2.11.0 한 점지도로 닿지 않으면 이어진 길로 — 첫 구간이 가까이, 마지막 구간 끝이 목적지 가까이
        guard let ie = await ieumMok() else { return nil }
        let bm = Dictionary(r.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var bi: (JeomIeum, Double)?
        var bulleon = 0
        for x in ie {
            guard let c = x.gugan.first, let k = x.gugan.last, let cm = bm[c.id] else { continue }
            let eo = cm.near >= 0 ? cm.near : WichiEngine.geori(me.lat, me.lon, c.dwit ? cm.elat : cm.slat, c.dwit ? cm.elon : cm.slon)
            guard eo <= 50 else { continue }
            // 2.12.0 마지막 구간이 가까운 길 목록에 없으면(멀리 있으면) 불러와 끝을 봄 — 세 번까지
            var kk: (Double, Double)?
            if let km = bm[k.id] {
                kk = k.dwit ? (km.slat, km.slon) : (km.elat, km.elon)
            } else if bulleon < 3 {
                bulleon += 1
                if let kg = await bulleoogi(k.id), let s = kg.pts.first, let e = kg.pts.last {
                    kk = k.dwit ? (s.lat, s.lon) : (e.lat, e.lon)
                }
            }
            guard let kp = kk else { continue }
            let kkeut = WichiEngine.geori(mok.lat, mok.lon, kp.0, kp.1)
            if kkeut <= 80, bi == nil || kkeut < bi!.1 { bi = (x, kkeut) }
        }
        guard let x = bi?.0 else { return nil }
        return ("\(x.from)에서 \(x.to)까지 이어진 점지도, 길 \(x.gugan.count)개", x.gugan)
    }

    /// 2.11.0 협회가 이어 둔 길(점지도 여러 개를 차례로) — jeom.php a=ieum
    static func ieumMok() async -> [JeomIeum]? {
        guard let o = await Nas.get("jeom.php", [("a", "ieum")]) else { return nil }
        return ((o["rows"] as? [[String: Any]]) ?? []).compactMap { r in
            let g: [JeomGugan] = ((r["gil"] as? [[String: Any]]) ?? []).compactMap { x in
                let id = Nas.gul(x["id"])
                return id.isEmpty ? nil : JeomGugan(id: id, dwit: (Chatgi.su(x["rev"]) ?? 0) > 0)
            }
            guard g.count >= 2 else { return nil }
            return JeomIeum(from: Nas.gul(r["from"]), to: Nas.gul(r["to"]), dist: Chatgi.su(r["dist"]) ?? 0, gugan: g)
        }
    }

    /// 좌표를 곳 이름으로(가까운 곳, 주소)
    static func jimyeong(_ la: Double, _ lo: Double) async -> String {
        guard let o = await Nas.get("jeom.php", [("a", "jimyeong")] + jari(la, lo)), (o["ok"] as? Bool) ?? false else { return "" }
        for k in ["gakkaun", "juso", "mal"] {
            let v = Nas.gul(o[k]).trimmingCharacters(in: .whitespaces)
            if !v.isEmpty { return v }
        }
        return ""
    }

    /// 모두가 쓰도록 점지도에 올리기
    static func olligi(_ g: JeomGil) async -> (Bool, String) {
        guard g.pts.count >= 5 else { return (false, "자리가 적어 올릴 수 없습니다.") }
        // 다음 판(261201) 끝 이름표(지명)는 위성 자리가 있는 마지막 점으로 — 없으면 이름 없이(걷는 안내에는 위성을 쓰지 않음)
        var kkeut = ""
        if !g.nae, !g.to.isEmpty { kkeut = g.to }   // 2.505.0 공개본은 본인이 적고 먼저 들으신 이름 그대로(주소를 덧붙이지 않음)
        else if let e = g.pts.last(where: { $0.lat != 0 && $0.lon != 0 }) { kkeut = await jimyeong(e.lat, e.lon) }
        let nm = g.title.isEmpty ? "내 길" : g.title
        if kkeut.isEmpty { kkeut = nm + " 끝" }
        let pts: [[String: Any]] = g.pts.map { p in
            var d: [String: Any] = ["lat": p.lat, "lon": p.lon]
            if let a = p.acc { d["acc"] = a }
            if let h = p.h { d["h"] = h }
            if let t = p.t { d["t"] = t }
            if let s = p.st { d["st"] = s }; if let g2 = p.dg { d["dg"] = g2 }; if let c = p.cad { d["cad"] = c }   // 다음 판(261201) 걸음 좌표
            return d
        }
        let marks: [[String: Any]] = g.marks.map { m in
            var d: [String: Any] = ["name": m.name ?? m.ireum, "mal": m.mal ?? ""]
            if let a = m.lat { d["lat"] = a }
            if let o = m.lon { d["lon"] = o }
            if let t = m.t { d["t"] = t }
            if let c = m.acc { d["acc"] = c }
            if let s = m.st { d["st"] = s }   // 다음 판(261201)
            return d
        }
        let body: [String: Any] = ["title": "\(nm) 에서 \(kkeut) 까지", "from": nm, "to": kkeut, "who": "길손", "who_kind": "sigak",   // 2.503.0 길손이 그린 길
                                  
                                   "dist": Int(g.dist), "secs": 0, "steps": Int(g.pts.last?.st ?? 0), "stride": g.stride ?? 0, "pts": pts, "marks": marks]
        guard let o = await Nas.postJson("jeom.php", [("a", "save")], body) else { return (false, "보내지 못했습니다. 잠시 뒤 다시 눌러 주십시오.") }
        if (o["ok"] as? Bool) ?? false { return (true, kkeut) }
        return (false, "보내지 못했습니다. " + Nas.gul(o["msg"]))
    }

    /// 보폭 잰 것을 나스에 남김(웹과 같은 자리)
    static func bopokNamgigi(_ m: Double, _ n: Int, _ s: Double, _ mode: String) {
        Task { _ = await Nas.get("jeom.php", [("a", "bopok"), ("m", String(format: "%.1f", m)), ("n", String(n)),
                                             ("s", String(format: "%.3f", s)), ("mo", mode)]) }
    }

    /// 여기 문제 있어요
    static func munje(_ k: String, _ mal: String, _ w: Wichi?) async -> String {
        var q: [(String, String)] = [("a", "georim"), ("kind", k), ("mal", mal), ("who_kind", "sigak")]
        if let w = w { q += jari(w.lat, w.lon) } else { q += [("lat", ""), ("lon", "")] }
        guard let o = await Nas.get("jeom_db.php", q) else { return "적어 두지 못했습니다. 통신을 확인해 주십시오." }
        let dama = Int(Chatgi.su(o["dama"]) ?? 1)
        return "적어 두었습니다. \(k). 이 자리에서 \(max(1, dama))번째입니다."
    }

    /// 걸음 오차 재기 결과 담기(jaegi.php)
    static func jaegiDamgi(_ mal: [(String, String)]) async -> String {
        guard let u = URL(string: "https://lvd.ada.or.kr/jeom/jaegi.php?a=damgi") else { return "담지 못했습니다." }
        var hm = CharacterSet.alphanumerics
        hm.insert(charactersIn: "-._~")
        let b = (mal + [("nuga", "")]).map { "\($0.0)=\($0.1.addingPercentEncoding(withAllowedCharacters: hm) ?? "")" }.joined(separator: "&")
        var r = URLRequest(url: u)
        r.httpMethod = "POST"
        r.httpBody = b.data(using: .utf8)
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        r.timeoutInterval = 20
        guard let dr = try? await URLSession.shared.data(for: r),
              let o = (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any] else { return "담지 못했습니다. 통신을 확인해 주십시오." }
        let m = Nas.gul(o["msg"])
        return m.isEmpty ? "담았습니다." : m
    }

    struct JaegiJul: Identifiable {
        let id: Int
        let mal: String
    }

    static func jaegiMokrok() async -> [JaegiJul]? {
        guard let o = await Nas.get("jaegi.php", [("a", "mokrok")]) else { return nil }
        let rows = (o["rows"] as? [[String: Any]]) ?? []
        return rows.enumerated().map { i, r in
            let sil = Chatgi.su(r["sil"]) ?? 0, chu = Chatgi.su(r["chujeong"]) ?? 0
            let og = sil > 0 ? abs(chu - sil) / sil * 100 : 0
            var nal = ""
            if let t = Chatgi.su(r["at"]), t > 0 {
                let c = Calendar.current.dateComponents([.month, .day], from: Date(timeIntervalSince1970: t))
                nal = "\(c.month ?? 0)월 \(c.day ?? 0)일 · "
            }
            let m = nal + "\(Nas.gul(r["sokdo"])) · 지팡이 \(Nas.gul(r["jipangi"])) · \(Int(Chatgi.su(r["geoleum"]) ?? 0))걸음 · 오차 "
                + String(format: "%.1f", og) + "퍼센트"
            return JaegiJul(id: i, mal: m)
        }
    }
}

// MARK: 나만의 점지도 — 폰 안에 두고, 원하실 때만 잠가 맡김

final class NaeGil: ObservableObject {
    static let shared = NaeGil()
    @Published private(set) var mokrok: [JeomGil] = []

    private var pail: URL? {
        guard let d = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d.appendingPathComponent("gilnun_naegil.json")
    }

    init() {
        if let p = pail, let d = try? Data(contentsOf: p), let l = try? JSONDecoder().decode([JeomGil].self, from: d) {
            mokrok = l
        }
    }

    private func jeojang() {
        guard var p = pail, let d = try? JSONEncoder().encode(mokrok) else { return }
        try? d.write(to: p, options: .atomic)
        var v = URLResourceValues()
        v.isExcludedFromBackup = true
        try? p.setResourceValues(v)
    }

    func chatgi(_ id: String) -> JeomGil? { mokrok.first { $0.id == id } }

    func damgi(_ g: JeomGil) {
        if let i = mokrok.firstIndex(where: { $0.id == g.id }) { mokrok[i] = g } else { mokrok.insert(g, at: 0) }
        jeojang()
    }

    func jiugi(_ id: String) {
        mokrok.removeAll { $0.id == id }
        jeojang()
    }

    /// 2.505.0 공개본 — 양 끝 20미터 자르기, 이름·날짜·목소리 빼기, 보폭은 60센티미터 걸음으로 바꿔 적어 본인 보폭을 남기지 않음. 너무 짧으면 nil
    static func gonggaeBon(_ g: JeomGil, _ nm: String, _ kk: String) -> JeomGil? {
        let sb = (g.stride ?? 0) > 0.3 ? g.stride! : 0.7
        guard let a = g.pts.first?.st, let b = g.pts.last?.st, (b - a) * sb >= 70 else { return nil }
        let jal = 20 / sb, sA = a + jal, sB = b - jal, bae = sb / 0.6
        var x = g
        x.pts = g.pts.filter { p in (p.st ?? -1) >= sA && (p.st ?? -1) <= sB }
        guard x.pts.count >= 5, let t0 = x.pts.first?.t, let d0 = x.pts.first?.dg else { return nil }
        x.pts = x.pts.map { p in var q = p; q.st = (((p.st ?? sA) - sA) * bae).rounded(); q.t = (p.t ?? t0) - t0; q.dg = (p.dg ?? d0) - d0; q.cad = nil; return q }
        x.marks = g.marks.filter { m in Double(m.st ?? -1) >= sA && Double(m.st ?? -1) <= sB }.map { m in
            var q = m; q.st = Int(((Double(m.st ?? 0) - sA) * bae).rounded()); q.t = (m.t ?? t0) - t0; q.sori = nil
            if let ml = m.mal { q.mal = ml.replacingOccurrences(of: "[0-9]{2,4}[- ]?[0-9]{3,4}[- ]?[0-9]{4}|[0-9]+ ?호(?!선)", with: "", options: .regularExpression) }
            return q
        }
        x.title = nm; x.from = nm; x.to = kk; x.wonSijak = nil; x.wonKkeut = nil; x.bopokJeom = nil; x.who = "길손"; x.made = ""; x.stride = 0.6
        x.dist = ((sB - sA) * sb).rounded(); x.nae = false
        return x
    }

    // 잠금말 — 폰의 열쇠 칸에만. 서버에는 잠금말의 지문(되돌릴 수 없는 값)만 갑니다.
    var jamgeum: String {
        get { Yeolsoe.ilgi("naeGilJamgeum") ?? "" }
        set { Yeolsoe.sseugi("naeGilJamgeum", newValue) }
    }

    static func jimun(_ lock: String) -> String {
        SHA256.hash(data: Data(("jeomnae|" + lock).utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// 웹과 같은 방식(PBKDF2 12만 번, AES-GCM) — 웹 길눈에서 맡긴 길도 앱에서 풀 수 있습니다.
    static func yeolsoe(_ lock: String) -> SymmetricKey {
        let salt = Array("jeomnae-salt-2026".utf8)
        let pw = Array(lock.utf8)
        var out = [UInt8](repeating: 0, count: 32)
        _ = CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), pw.map { Int8(bitPattern: $0) }, pw.count,
                                 salt, salt.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 120000, &out, out.count)
        return SymmetricKey(data: out)
    }

    static func jamgeugi(_ g: JeomGil, _ lock: String) -> String? {
        guard let d = try? JSONEncoder().encode(g),
              let s = try? AES.GCM.seal(d, using: yeolsoe(lock)) else { return nil }
        let iv = Data(s.nonce)
        return iv.base64EncodedString() + "." + (s.ciphertext + s.tag).base64EncodedString()
    }

    static func pulgi(_ blob: String, _ lock: String) -> JeomGil? {
        let p = blob.split(separator: ".").map(String.init)
        guard p.count == 2, let iv = Data(base64Encoded: p[0]), let ct = Data(base64Encoded: p[1]), ct.count > 16,
              let n = try? AES.GCM.Nonce(data: iv),
              let box = try? AES.GCM.SealedBox(nonce: n, ciphertext: ct.dropLast(16), tag: ct.suffix(16)),
              let d = try? AES.GCM.open(box, using: yeolsoe(lock)),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              var g = JeomGil.batgi(o) else { return nil }
        g.nae = true
        g.matgim = true
        g.ollim = (o["ollim"] as? Bool) ?? false
        return g
    }

    func matgigi(_ g: JeomGil, _ lock: String) async -> Bool {
        guard let blob = NaeGil.jamgeugi(g, lock) else { return false }
        guard let o = await Nas.postJson("jeom.php", [("a", "naeput"), ("k", NaeGil.jimun(lock))], ["id": g.id, "blob": blob]),
              (o["ok"] as? Bool) ?? false else { return false }
        var x = g
        x.matgim = true
        await MainActor.run { self.damgi(x) }
        return true
    }

    /// 맡겨 둔 길을 찾아옴 — (찾은 수, 풀지 못한 수)
    func chajaogi(_ lock: String) async -> (Int, Int)? {
        guard let o = await Nas.get("jeom.php", [("a", "naelist"), ("k", NaeGil.jimun(lock))]) else { return nil }
        var got = 0, sal = 0
        for r in (o["rows"] as? [[String: Any]]) ?? [] {
            if let g = NaeGil.pulgi(Nas.gul(r["blob"]), lock) {
                await MainActor.run { self.damgi(g) }
                got += 1
            } else {
                sal += 1
            }
        }
        return (got, sal)
    }

    func matgimJiugi(_ id: String) {
        let lock = jamgeum
        jiugi(id)
        guard !lock.isEmpty else { return }
        Task { _ = await Nas.get("jeom.php", [("a", "naedel"), ("k", NaeGil.jimun(lock)), ("id", id)]) }
    }
}

// MARK: 2.11.0 내 문 — 지금 선 자리를 내 문으로 담아 두면 문까지 안내에서 가장 먼저 씀(폰 안에만)

struct NaeMunHang: Codable, Identifiable {
    var id: String
    var ireum: String
    var lat: Double
    var lon: Double
    var bang: Double?
    var made: String
    var geul: [String]? = nil    // 2.15.0 두 번 찍을 때 카메라가 읽은 문 둘레 글자(호수 등) — 사진은 담지 않음
    var jjak: Bool? = nil        // 2.15.0 두 번 찍어 담은 문(문 앞 한 번, 지나서 한 번)
}

final class NaeMun: ObservableObject {
    static let shared = NaeMun()
    @Published private(set) var mokrok: [NaeMunHang] = []
    private let kiI = "gn.naeMun"

    init() {
        if let d = UserDefaults.standard.data(forKey: kiI), let l = try? JSONDecoder().decode([NaeMunHang].self, from: d) { mokrok = l }
    }

    private func jeojang() {
        if let d = try? JSONEncoder().encode(mokrok) { UserDefaults.standard.set(d, forKey: kiI) }
    }

    func damgi(_ h: NaeMunHang) {
        mokrok.insert(h, at: 0)
        jeojang()
    }

    func jiugi(_ id: String) {
        mokrok.removeAll { $0.id == id }
        jeojang()
    }

    /// 2.15.0 두 번 찍어 담기 — 5미터 안에 이미 담은 문이 있으면 새로 담지 않고 글자와 자리를 보탬. 돌려주는 값: 알릴 말
    @discardableResult
    func jjakDamgi(ireum: String, lat: Double, lon: Double, bang: Double?, geul: [String]) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일"
        if let i = mokrok.firstIndex(where: { WichiEngine.geori($0.lat, $0.lon, lat, lon) < 5 }) {
            var h = mokrok[i]
            var g = h.geul ?? []
            for x in geul where !g.contains(x) { g.append(x) }
            h.geul = g.isEmpty ? nil : Array(g.prefix(4))
            if h.jjak != true { h.lat = lat; h.lon = lon }
            if let b = bang { h.bang = b }
            h.jjak = true
            if !ireum.isEmpty && (h.ireum == "내 문" || h.ireum == "문") { h.ireum = ireum }
            mokrok[i] = h
            jeojang()
            return "이미 담아 두신 \(h.ireum)입니다. 두 번 찍은 자리" + (geul.isEmpty ? "" : "와 문 둘레 글자") + "를 보탰습니다."
        }
        let nm = !ireum.isEmpty ? ireum : (geul.first ?? "내 문")
        damgi(NaeMunHang(id: UUID().uuidString, ireum: nm, lat: lat, lon: lon, bang: bang,
                         made: f.string(from: Date()), geul: geul.isEmpty ? nil : Array(geul.prefix(4)), jjak: true))
        return "\(nm)을 내 문으로 담았습니다." + (geul.isEmpty ? "" : " 문 둘레 글자 \(geul.prefix(2).joined(separator: ", "))도 함께 담았습니다.")
    }

    /// 2.15.0 가까운 내 문 가운데 글자를 담아 둔 것(문 찾기가 "찍어 두신 문"인지 가릴 때 씀)
    func geulMun(_ lat: Double, _ lon: Double, _ r: Double) -> NaeMunHang? {
        mokrok.filter { !($0.geul ?? []).isEmpty && WichiEngine.geori($0.lat, $0.lon, lat, lon) <= r }
            .min { WichiEngine.geori($0.lat, $0.lon, lat, lon) < WichiEngine.geori($1.lat, $1.lon, lat, lon) }
    }
}
