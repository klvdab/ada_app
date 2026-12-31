// 2.516.14 할일장 54 (이사장님 12-28 18시 44분 「둘러보기에 식당 카페 약국 등 이런걸 찾게 되어 있잔아 그 찾은 업소중에 하나를 택하면 그때부터 예약이 진행 될 수 있게」, 18시 55분 「실수없게 꼼꼼하게 하자」)
//   둘러보기에서 고르신 곳 — 날짜·시간(숙박이면 몇 박)·인원을 차례로 여쭙고(말 또는 단추), 예매 도우미로 네이버 예약을 엶(서버 yemae_naver.js 대본).
//   마지막 「예약하기」는 이용자가 고르실 때만. 네이버 예약이 없는 곳은 전화로 이음.
import Foundation
import WebKit
import UIKit

enum YeyakDoumi {
    private static let yoil = ["일", "월", "화", "수", "목", "금", "토"]

    /// 마지막으로 찾은 곳들(둘러보기 목록·말로 찾은 곳) — 「2번 예약해 줘」, 「약수식당 예약해 줘」
    static var majimak: [Got] = []
    static var majimakT = Date.distantPast
    static func damgi(_ l: [Got]) { majimak = l; majimakT = Date() }

    /// 말에서 예약할 곳 — 30분 안에 찾은 곳이 있고, 예약과 번호나 이름이 함께 있을 때만
    static func malEseo(_ z: String) -> Got? {
        guard z.contains("예약"), z.count <= 30, !majimak.isEmpty, Date().timeIntervalSince(majimakT) < 1800,
              !["듣기", "기차", "비행기", "버스", "배편", "여객선", "취소", "그만", "끝"].contains(where: { z.contains($0) }) else { return nil }
        if let r = z.range(of: "[0-9]{1,2}번", options: .regularExpression), let n = Int(z[r].dropLast()), n >= 1, n <= majimak.count { return majimak[n - 1] }
        let ch = ["첫", "두", "세", "네", "다섯"]
        for (i, c) in ch.enumerated() where i < majimak.count && (z.contains(c + "번째") || z.contains(c + "째")) { return majimak[i] }
        return majimak.first { g in let t = g.ireum.replacingOccurrences(of: " ", with: ""); return t.count >= 2 && z.contains(t) }
    }

    /// 2.516.14 할일장 56 (이사장님 12-28 18시 49분 「테마관광…이런것도 필요하지」) 「임실 당일 여행 찾아 줘」, 「테마 여행 예약해 줘」 — 지역(없으면 빈 말)
    static func yeohaengMal(_ z: String) -> String? {
        guard z.count <= 30, ["찾아", "예약", "알려", "있어", "보여"].contains(where: { z.contains($0) }) else { return nil }
        let pyo = ["당일여행", "당일치기", "버스여행", "버스투어", "테마여행", "테마관광", "시티투어", "여행상품", "패키지여행", "관광버스"]
        guard let k = pyo.first(where: { z.contains($0) }) else { return nil }
        var j = String(z[z.startIndex..<z.range(of: k)!.lowerBound])
        for x in ["근처", "가까운", "에서", "으로", "로", "에", "가는", "의"] where j.hasSuffix(x) { j = String(j.dropLast(x.count)) }
        return j
    }

    static func yeohaeng(_ jiyeok: String) {
        guard GineungPan.shared.doena("yemae") else { return }
        Girok.shared.namgi("yeohaeng_sijak", ["jiyeok": jiyeok])
        let p = YemaeDoumi.GoreugiPan(jemok: "인원", mureum: (jiyeok.isEmpty ? "" : "\(jiyeok) ") + "여행 상품을 찾겠습니다. 모두 몇 분이 가십니까? 함께 가시는 안내자나 활동지원사도 세어 주십시오.", gari: (1...10).map { "\($0)명" }, mokrok: false, goreum: { i in
            YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "", chul: jiyeok, dochakK: "", dochak: "", nal: "", sigan: "", maesu: i + 1, jong: "yeohaeng", hoesa: "yeohaeng"))
        }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    static func sukbak(_ g: Got) -> Bool { ["숙박", "호텔", "모텔", "펜션", "리조트", "게스트하우스", "민박", "캠핑", "콘도"].contains { g.galae.contains($0) } }

    static func sijak(_ g: Got) {
        guard GineungPan.shared.doena("yemae") else { return }
        let suk = sukbak(g)
        // 2.516.14 할일장 55 영화관은 영화·시간·자리를 그 회사 화면에서 말로 고르시므로 날짜·시각을 따로 여쭙지 않음
        if g.ireum.replacingOccurrences(of: " ", with: "").contains("롯데시네마") {   // 2.516.14 할일장 57 롯데시네마는 상영표부터
            let n = g.ireum.replacingOccurrences(of: "롯데시네마", with: "").trimmingCharacters(in: .whitespaces)
            YeonghwaDoumi.sijak(nil, n); return
        }
        if let k = YemaeChapyeon.yeonghwagwan(g.ireum) {
            Girok.shared.namgi("yeyak_sijak", ["galae": "영화관", "hoesa": k.0])
            YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "", chul: g.ireum, dochakK: "", dochak: g.juso, nal: "", sigan: "", jong: "yeyak", hoesa: g.galae, pm: g.jeonhwa))
            return
        }
        Girok.shared.namgi("yeyak_sijak", ["galae": g.galae.components(separatedBy: ">").last?.trimmingCharacters(in: .whitespaces) ?? "", "suk": suk])
        // 2.516.17 (할일장 대클 67, 이사장님 12-29 16시 10분 「그래」) 날짜를 여쭙기 전에 그곳에 네이버 예약이 있는지부터 — 없으면 네 번 답하신 뒤에야 알던 것
        SoriEngine.shared.kkokMal("\(g.ireum)에 네이버 예약이 있는지 먼저 알아봅니다. 잠시 기다려 주십시오.")
        YeyakHwagin.shared.alabogi(g) { isseum in
            Girok.shared.namgi("yeyak_hwagin", ["isseum": isseum.map { $0 ? "y" : "n" } ?? "molla"])
            if isseum == false { eopseum(g); return }
            nalMutgi(g, suk)
        }
    }

    /// 2.516.17 (할일장 대클 67) 네이버 예약이 없는 곳 — 전화로 연결할지, 다른 곳을 찾을지 여쭘
    private static func eopseum(_ g: Got) {
        let b = g.jeonhwa.filter { $0.isNumber }
        let gari = b.isEmpty ? ["다른 곳 찾기", "그만두기"] : ["전화로 예약하기", "다른 곳 찾기", "그만두기"]
        let mal = "\(g.ireum)\(MalHagi.eun(g.ireum)) 네이버 예약을 받지 않는 곳입니다. " + (b.isEmpty ? "전화번호도 알려져 있지 않습니다. " : "") + gari.enumerated().map { "\($0.offset + 1)번 \($0.element)" }.joined(separator: ", ") + "."
        let p = YemaeDoumi.GoreugiPan(jemok: "예약 없음", mureum: mal, gari: gari, mokrok: false, goreum: { i in
            let k = gari[i]
            if k == "전화로 예약하기" { jeonhwaGeolgi(g.ireum, b, "") }
            else if k == "다른 곳 찾기" { dareunGot(g) }
            else { YemaeDoumi.shared.geumanDugi() }
        }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    /// 2.516.18 (이사장님 12-29 18시 47분 「5곳을 찾아 놓고는 아무리 다른 말을 해도 추가 검색도 안하고 그 목록만 매달려」) 찾은 곳 모두와 지금 보여 드린 자리
    private static var pyo: [Got] = []
    private static var pyoNm = ""
    private static var pyoSi = 0
    private static var bon: Set<String> = []

    /// 다른 곳 — 아직 들려 드리지 않은 다음 다섯 곳
    private static func dareunGot(_ g: Got) { bon.insert(g.id); daeum() }

    /// 2.516.18 「다음」, 「더」, 「다른 곳」 — 다음 다섯 곳. 끝까지 갔으면 이름으로 찾으시라고
    static func daeum() {
        let si = pyoSi + 5
        if si < pyo.count { pyoSi = si; boyeogi(); return }
        if pyo.isEmpty || (pyo.allSatisfy { bon.contains($0.id) } && pyo.count <= 5) {
            let p = YemaeDoumi.GoreugiPan(jemok: "예약할 곳", mureum: "찾은 \(pyoNm)\(MalHagi.eul(pyoNm)) 다 들려 드렸습니다. 다른 가게는 이름을 넣어 태백산맥 찾아 줘처럼 말씀하십시오.", gari: ["그만두기"], mokrok: false, goreum: { _ in YemaeDoumi.shared.geumanDugi() }, dwiro: nil)
            YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p)); return
        }
        pyoSi = 0; boyeogi(cheoeum: "찾은 곳을 다 들려 드려서 처음부터 다시 읽습니다. ")
    }

    /// 2.516.17 (할일장 대클 67) 찾은 곳 가운데 예약할 곳 고르기 — 2.516.18 다섯 곳씩, 다음, 이름으로 찾기
    static func goreugiYeolgi(_ l0: [Got], _ nm: String) {
        pyo = l0; pyoNm = nm; pyoSi = 0; bon = []
        boyeogi()
    }

    private static func boyeogi(cheoeum: String = "") {
        let l = Array(pyo.dropFirst(pyoSi).prefix(5))
        for g in l { bon.insert(g.id) }
        var gari = l.map { g in g.ireum + (g.meter.map { ", \(Annae.geoMal($0))" } ?? "") }
        if pyoSi + 5 < pyo.count { gari.append("다음 다섯 곳") }
        let mal = cheoeum + (pyoSi == 0 ? "가까운 \(pyoNm) \(pyo.count)곳 가운데 \(l.count)곳입니다." : "다음 \(l.count)곳입니다.") + " 예약하실 곳을 골라 주십시오. 찾는 가게가 없으면 태백산맥 찾아 줘처럼 이름을 말씀하십시오."
        let n = l.count
        let p = YemaeDoumi.GoreugiPan(jemok: "예약할 곳", mureum: mal, gari: gari, mokrok: false, goreum: { i in
            if i < n { sijak(l[i]) } else { daeum() }
        }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    /// 2.516.18 예약할 곳을 고르는 중에 하신 말 — 「다음」은 다음 다섯 곳, 그 밖의 이름은 3킬로미터 안에서 그 이름으로 새로 찾음
    static func goreugiMal(_ z: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        if ["다음", "더", "다른곳", "다른데", "딴데", "또"].contains(where: { z.hasPrefix($0) }) || z.contains("더찾") || z.contains("다음다섯") { dap("", false); daeum(); return true }
        var q = z
        for w in ["찾아줘", "찾아봐", "찾아", "검색해줘", "검색", "예약해줘", "예약하자", "예약해", "예약", "식당", "가게", "으로", "로", "말고", "있어", "어디"] { q = q.replacingOccurrences(of: w, with: "") }
        guard q.count >= 2, z.range(of: "^[0-9]", options: .regularExpression) == nil else { return false }
        ireumChatgi(q, dap)
        return true
    }

    static func ireumChatgi(_ q: String, _ dap: @escaping (String, Bool) -> Void) {
        dap("\(q)\(MalHagi.eul(q)) 찾습니다.", false)
        Girok.shared.namgi("yeyak_ireum_chatgi", ["q": q])
        Task {
            let r = await Dulreo.daepiso(q)
            await MainActor.run {
                guard let r = r, !r.isEmpty else {
                    let p = YemaeDoumi.GoreugiPan(jemok: "예약할 곳", mureum: "3킬로미터 안에서 \(q)\(MalHagi.eul(q)) 찾지 못했습니다. 다른 이름을 말씀하시거나 다음이라고 하시면 앞서 찾은 곳을 이어서 들려 드립니다.", gari: ["다음 다섯 곳", "그만두기"], mokrok: false, goreum: { i in if i == 0 { daeum() } else { YemaeDoumi.shared.geumanDugi() } }, dwiro: nil)
                    YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p)); return
                }
                damgi(r)
                if r.count == 1 { SoriEngine.shared.kkokMal("\(r[0].ireum)\(MalHagi.eul(r[0].ireum)) 찾았습니다."); sijak(r[0]); return }
                goreugiYeolgi(r, q)
            }
        }
    }

    /// 2.516.17 (할일장 대클 67) 「식당 예약해 줘」, 「근처 맛집 예약」, 「호텔 예약해 줘」 — 번호·이름 없이 갈래만 말씀하셨을 때(일정으로 넣지 않음)
    static func jongMal(_ z: String) -> DulleJong? {
        guard ["예약해", "예약하", "예약좀", "예약할", "예약잡", "예약부탁"].contains(where: { z.contains($0) }), z.count <= 30, malEseo(z) == nil,
              !["듣기", "기차", "비행기", "버스", "배편", "여객선", "취소", "그만", "끝", "일정", "달력", "알람", "택시", "표", "몇시", "언제", "있어", "있나", "알려", "확인", "지워", "바꿔", "넣어", "적어", "기억"].contains(where: { z.contains($0) }) else { return nil }
        return DulleJong.malEseo(z)
    }

    static func jongYeyak(_ jong: DulleJong, _ dap: @escaping (String, Bool) -> Void) {
        let nm = jong.ireum.components(separatedBy: " — ").first ?? jong.ireum
        dap("가까운 \(nm)\(MalHagi.eul(nm)) 찾습니다.", false)
        Task {
            var r = await Dulreo.dulle(jong)
            if jong.id == "sikdang" && (r ?? []).isEmpty { r = await Dulreo.dulle(DulleJong(id: "", ireum: "식당", natmal: "음식점", geot: true)) }
            await MainActor.run {
                guard let r = r, !r.isEmpty else { SoriEngine.shared.kkokMal(r == nil ? "\(nm)\(MalHagi.eul(nm)) 찾지 못했습니다. 통신과 위치를 확인해 주십시오." : "1킬로미터 안에 \(nm)\(MalHagi.i(nm)) 없습니다."); return }
                damgi(r)
                Girok.shared.namgi("yeyak_jong", ["jong": jong.id, "su": r.count])
                goreugiYeolgi(r, nm)
            }
        }
    }

    /// 2.516.17 (할일장 대클 67, 이사장님 12-29 16시 10분 「전화로 연결했는데 아무것도 안돼는것」) 역무원 전화와 같은 방식 —
    ///   할 말을 먼저 들려 드리고, 말이 끝나면 걸며, 통화 확인 창을 읽는 보이스오버 소리를 명령으로 듣지 않게 함
    static func jeonhwaGeolgi(_ ireum: String, _ b: String, _ hal: String) {
        guard !b.isEmpty, let u = URL(string: "tel:" + b) else { YemaeDoumi.shared.geumanDugi("\(ireum)\(MalHagi.eun(ireum)) 전화번호가 없습니다."); return }
        ChaBureugi.shared.geoneunPyosi(180)
        let t = "\(ireum)에 전화를 겁니다. " + (hal.isEmpty ? "연결되면 예약하실 날과 시각, 인원을 말씀하십시오. " : "연결되면 이렇게 말씀하시면 됩니다. \(hal) ") + "아이폰이 통화 확인 창을 띄우면 통화를 두 번 두드려 주십시오."
        YemaeDoumi.shared.geumanDugi(t)
        Girok.shared.namgi("yeyak_jeonhwa", ["hal": !hal.isEmpty])
        var yeollim = false
        let yeolgi = {
            guard !yeollim else { return }
            yeollim = true
            ChaBureugi.shared.geoneunPyosi(60)
            Girok.shared.namgi("yeyak_jeonhwa_tel", [:])
            UIApplication.shared.open(u) { ok in if !ok { SoriEngine.shared.kkokMal("전화를 걸지 못했습니다. 번호는 \(b)입니다.") } }
        }
        SoriEngine.shared.kkeutnamyeon { DispatchQueue.main.async(execute: yeolgi) }
        DispatchQueue.main.asyncAfter(deadline: .now() + min(40, 6 + Double(t.count) * 0.13)) { yeolgi() }
    }

    /// 예약하실 날·시각·인원으로 전화에서 할 말
    static func halMal(_ c: YemaeChapyeon) -> String {
        guard c.nal.count == 8 else { return "" }
        let a = Array(c.nal)
        let nal = "\(Int(String(a[4...5])) ?? 0)월 \(Int(String(a[6...7])) ?? 0)일"
        var t = "시각장애인입니다. \(nal)"
        if c.sigan.count == 5, let h = Int(c.sigan.prefix(2)), let m = Int(c.sigan.suffix(2)) { t += " " + siMal(h * 60 + m) }
        if !c.unim.isEmpty { t += "부터 \(c.unim)박" }
        t += "에 \(c.maesu)명 예약하고 싶습니다."
        return t
    }

    private static func nalMutgi(_ g: Got, _ suk: Bool) {
        let cal = Calendar(identifier: .gregorian)
        let nalL = (0..<14).compactMap { cal.date(byAdding: .day, value: $0, to: Date()) }
        let nalMal = nalL.enumerated().map { i, d -> String in
            let c = cal.dateComponents([.month, .day, .weekday], from: d)
            return (i == 0 ? "오늘, " : i == 1 ? "내일, " : i == 2 ? "모레, " : "") + "\(c.month ?? 0)월 \(c.day ?? 0)일 \(yoil[((c.weekday ?? 1) - 1) % 7])요일"
        }
        let dl = YemaeDoumi.shared
        let mal = "\(g.ireum) 예약입니다. \(suk ? "들어가실 날을" : "가실 날을") 골라 주십시오. 오늘부터 두 주 안에서 고르실 수 있습니다."
        let p = YemaeDoumi.GoreugiPan(jemok: "예약 날짜", mureum: mal, gari: nalMal, mokrok: false, goreum: { i in
            let f = DateFormatter(); f.calendar = cal; f.locale = Locale(identifier: "ko_KR"); f.dateFormat = "yyyyMMdd"
            let nal = f.string(from: nalL[i])
            if suk { bakMutgi(g, nal) } else { ttaeMutgi(g, nal) }
        }, dwiro: nil)
        dl.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    /// 때 먼저(아침·점심·오후·저녁) — 그다음 30분 단위 시각, 한 번에 많지 않게
    private static func ttaeMutgi(_ g: Got, _ nal: String) {
        let ttae: [(String, [Int])] = [("아침, 9시부터 11시 반", Array(stride(from: 9 * 60, through: 11 * 60 + 30, by: 30))),
                                       ("점심, 12시부터 2시 반", Array(stride(from: 12 * 60, through: 14 * 60 + 30, by: 30))),
                                       ("오후, 3시부터 5시 반", Array(stride(from: 15 * 60, through: 17 * 60 + 30, by: 30))),
                                       ("저녁, 6시부터 9시 반", Array(stride(from: 18 * 60, through: 21 * 60 + 30, by: 30)))]
        let p = YemaeDoumi.GoreugiPan(jemok: "예약 때", mureum: "몇 시쯤 가시겠습니까? 때를 먼저 골라 주십시오.", gari: ttae.map { $0.0 }, mokrok: false, goreum: { i in
            let bun = ttae[i].1
            let gari = bun.map { siMal($0) }
            let q = YemaeDoumi.GoreugiPan(jemok: "예약 시각", mureum: "시각을 골라 주십시오.", gari: gari, mokrok: false, goreum: { j in
                inwonMutgi(g, nal, String(format: "%02d:%02d", bun[j] / 60, bun[j] % 60), 0)
            }, dwiro: { ttaeMutgi(g, nal) })
            YemaeDoumi.shared.panYeolgi(q, mal: YemaeDoumi.panMal(q))
        }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    static func siMal(_ bun: Int) -> String {
        let h = bun / 60, m = bun % 60
        return (h < 12 ? "오전 " : "오후 ") + "\(h > 12 ? h - 12 : h)시" + (m > 0 ? " \(m)분" : "")
    }

    private static func bakMutgi(_ g: Got, _ nal: String) {
        let gari = (1...7).map { "\($0)박" }
        let p = YemaeDoumi.GoreugiPan(jemok: "몇 박", mureum: "몇 박 하시겠습니까?", gari: gari, mokrok: false, goreum: { i in
            inwonMutgi(g, nal, "", i + 1)
        }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    private static func inwonMutgi(_ g: Got, _ nal: String, _ sigan: String, _ bak: Int) {
        let gari = (1...10).map { "\($0)명" }
        let p = YemaeDoumi.GoreugiPan(jemok: "인원", mureum: "모두 몇 분이 가십니까? 함께 가시는 안내자나 활동지원사도 세어 주십시오.", gari: gari, mokrok: false, goreum: { i in
            Girok.shared.namgi("yeyak_mureum_kkeut", ["bak": bak, "inwon": i + 1])
            YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "", chul: g.ireum, dochakK: "", dochak: g.juso, nal: nal, sigan: sigan, maesu: i + 1, jong: "yeyak",
                                                  hoesa: g.galae, pm: g.jeonhwa, unim: bak > 0 ? String(bak) : ""))
        }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }
}

// MARK: - 2.516.14 할일장 57 (이사장님 12-28 19시 14분 「영화의 경우 시간과 제목 등이 있을건데」, 19시 15분 「롯데부터하자」) 영화 — 상영표를 먼저 읽어 드리고 고르시면 예매
//   서버 yeonghwa.php 가 롯데시네마 상영표(영화·시각·상영관·남은 자리)를 줌. 영화 → 시각 → 인원 → 좌석 바람을 여쭙고 예매 화면에서 길눈이 차례로 고름(yemae_naver.js 롯데 대본)
enum YeonghwaDoumi {
    struct Sangyeong { let gwan: String; let yeonghwa: String; let sijak: String; let sangyeonggwan: String; let nameun: Int; let film: String; let deunggeup: String }
    struct Gwan { let id: String; let did: String; let ireum: String; let jiyeok: String; let m: Int }

    /// 「근처 영화 뭐 해」, 「내일 영화 시간 알려 줘」, 「롯데시네마 건대입구 영화 뭐 해」 — (며칠 뒤, 영화관 이름)
    static func mal(_ z: String) -> (Int?, String)? {
        guard z.count <= 34, z.contains("영화") else { return nil }
        let mutneun = ["뭐해", "뭐하", "상영", "시간", "보고싶", "예매", "볼까", "알려", "있어", "하는거", "하는영화", "찾아"].contains { z.contains($0) }
        guard mutneun else { return nil }
        if z.contains("영화관"), !["상영", "뭐해", "뭐하", "시간", "예매", "하는영화"].contains(where: { z.contains($0) }) { return nil }   // 「근처 영화관 찾아 줘」는 둘레 찾기로
        if ["음악", "노래", "틀어", "해설"].contains(where: { z.contains($0) }) { return nil }
        let nal: Int? = z.contains("모레") ? 2 : (z.contains("내일") ? 1 : (z.contains("오늘") || z.contains("지금") || z.contains("근처") ? 0 : nil))
        var ireum = ""
        if let r = z.range(of: "롯데시네마") {
            var t = String(z[r.upperBound...])
            for k in ["에서", "영화", "상영", "뭐", "시간", "오늘", "내일", "모레"] { if let q = t.range(of: k) { t = String(t[..<q.lowerBound]) } }
            ireum = t
        }
        return (nal, ireum)
    }

    static func sijak(_ nal: Int?, _ ireum: String) {
        guard GineungPan.shared.doena("yemae") else { return }
        guard let n = nal else {
            let cal = Calendar(identifier: .gregorian)
            let yoil = ["일", "월", "화", "수", "목", "금", "토"]
            let gari = (0..<7).compactMap { i -> String? in
                guard let d = cal.date(byAdding: .day, value: i, to: Date()) else { return nil }
                let c = cal.dateComponents([.month, .day, .weekday], from: d)
                return (i == 0 ? "오늘, " : i == 1 ? "내일, " : i == 2 ? "모레, " : "") + "\(c.month ?? 0)월 \(c.day ?? 0)일 \(yoil[((c.weekday ?? 1) - 1) % 7])요일"
            }
            let p = YemaeDoumi.GoreugiPan(jemok: "영화 날짜", mureum: "언제 보시겠습니까?", gari: gari, mokrok: false, goreum: { i in sijak(i, ireum) }, dwiro: nil)
            YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p)); return
        }
        guard let w = WichiEngine.shared.jigeum else { SoriEngine.shared.kkokMal("아직 위치를 잡는 중입니다. 잠시 뒤 다시 말씀해 주십시오."); return }
        let cal = Calendar(identifier: .gregorian)
        guard let d = cal.date(byAdding: .day, value: n, to: Date()) else { return }
        let f = DateFormatter(); f.calendar = cal; f.locale = Locale(identifier: "ko_KR"); f.dateFormat = "yyyyMMdd"
        let nalS = f.string(from: d)
        SoriEngine.shared.kkokMal((ireum.isEmpty ? "가까운 롯데시네마" : "롯데시네마 \(ireum)") + " 상영표를 찾습니다.")
        Girok.shared.namgi("yeonghwa_chatgi", ["nal": n, "ireum": !ireum.isEmpty])
        Task {
            var q = ["a": "sangyeong", "lat": String(format: "%.5f", w.lat), "lon": String(format: "%.5f", w.lon), "nal": nalS]
            if !ireum.isEmpty { q["ireum"] = ireum }
            guard let dd = try? await Tongsin.shared.getSae("yeonghwa.php", q),
                  let o = try? JSONSerialization.jsonObject(with: dd) as? [String: Any], (o["ok"] as? Bool) == true else {
                await MainActor.run { SoriEngine.shared.kkokMal("상영표를 받지 못했습니다. 통신을 확인하시고 잠시 뒤 다시 말씀해 주십시오.") }
                return
            }
            let gw = ((o["gwan"] as? [[String: Any]]) ?? []).map { Gwan(id: "\($0["id"] ?? "")", did: "\($0["did"] ?? "")", ireum: "\($0["ireum"] ?? "")", jiyeok: "\($0["jiyeok"] ?? "")", m: ($0["m"] as? NSNumber)?.intValue ?? 0) }
            let sy = ((o["sangyeong"] as? [[String: Any]]) ?? []).map { Sangyeong(gwan: "\($0["gwan"] ?? "")", yeonghwa: "\($0["yeonghwa"] ?? "")", sijak: "\($0["sijak"] ?? "")", sangyeonggwan: "\($0["sangyeonggwan"] ?? "")", nameun: ($0["nameun"] as? NSNumber)?.intValue ?? 0, film: "\($0["film"] ?? "")", deunggeup: "\($0["deunggeup"] ?? "")") }
            await MainActor.run { yeonghwaPan(n, nalS, gw, sy.filter { $0.nameun > 0 }, ireum) }
        }
    }

    private static func nalMal(_ n: Int) -> String { n == 0 ? "오늘" : n == 1 ? "내일" : n == 2 ? "모레" : "\(n)일 뒤" }
    private static func siMal(_ s: String) -> String {
        let p = s.split(separator: ":"); guard p.count == 2, let h = Int(p[0]), let m = Int(p[1]) else { return s }
        return YeyakDoumi.siMal(h * 60 + m)
    }
    private static func geoMal(_ m: Int) -> String { m < 1000 ? "\(m)미터" : String(format: "%.1f킬로미터", Double(m) / 1000) }

    private static func yeonghwaPan(_ n: Int, _ nalS: String, _ gw: [Gwan], _ sy: [Sangyeong], _ ireum: String) {
        guard !gw.isEmpty else { SoriEngine.shared.kkokMal(ireum.isEmpty ? "15킬로미터 안에 롯데시네마가 없습니다." : "롯데시네마 \(ireum)을 찾지 못했습니다. 영화관 이름을 다시 말씀해 주십시오."); return }
        guard !sy.isEmpty else { SoriEngine.shared.kkokMal("\(nalMal(n)) " + gw.map { "롯데시네마 \($0.ireum)" }.joined(separator: ", ") + "에 예매할 수 있는 상영이 없습니다."); return }
        var jemok: [String] = []
        for x in sy where !jemok.contains(x.yeonghwa) { jemok.append(x.yeonghwa) }
        jemok = Array(jemok.prefix(15))
        let gari = jemok.map { t -> String in
            let l = sy.filter { $0.yeonghwa == t }
            return "\(t), \(l.count)회, 가장 빠른 때 \(siMal(l[0].sijak))" + (l[0].deunggeup.isEmpty ? "" : ", \(l[0].deunggeup == "전체" ? "전체 관람가" : l[0].deunggeup + "세 이상")")
        }
        let mal = "\(nalMal(n)) " + gw.map { "롯데시네마 \($0.ireum) \(geoMal($0.m))" }.joined(separator: ", ") + "의 상영 영화 \(jemok.count)편입니다. 보실 영화를 골라 주십시오."
        let p = YemaeDoumi.GoreugiPan(jemok: "영화", mureum: mal, gari: gari, mokrok: false, goreum: { i in siganPan(n, nalS, gw, sy, jemok[i]) }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    private static func siganPan(_ n: Int, _ nalS: String, _ gw: [Gwan], _ sy: [Sangyeong], _ t: String) {
        let l = Array(sy.filter { $0.yeonghwa == t }.prefix(20))
        let gari = l.map { x -> String in
            let g = gw.first { $0.id == x.gwan }
            return "\(siMal(x.sijak)), \(g?.ireum ?? "") \(x.sangyeonggwan)" + (x.film.isEmpty || x.film == "2D" ? "" : ", \(x.film)") + ", 남은 자리 \(x.nameun)석"
        }
        let p = YemaeDoumi.GoreugiPan(jemok: "상영 시각", mureum: "\(t) 상영 시각입니다. 골라 주십시오.", gari: gari, mokrok: false, goreum: { i in
            let x = l[i]; guard let g = gw.first(where: { $0.id == x.gwan }) else { return }
            inwonPan(nalS, g, x)
        }, dwiro: { yeonghwaPan(n, nalS, gw, sy, "") })
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }

    private static func inwonPan(_ nalS: String, _ g: Gwan, _ x: Sangyeong) {
        let p = YemaeDoumi.GoreugiPan(jemok: "인원", mureum: "모두 몇 분이 보십니까? 함께 가시는 안내자나 활동지원사도 세어 주십시오.", gari: (1...min(8, max(1, x.nameun))).map { "\($0)명" }, mokrok: false, goreum: { i in
            let jg = ["가운데", "앞쪽", "뒤쪽", "통로 쪽"]
            let q = YemaeDoumi.GoreugiPan(jemok: "좌석", mureum: "자리는 어디가 좋으십니까? 나란히 붙은 빈자리 가운데에서 길눈이 고릅니다.", gari: jg, mokrok: false, goreum: { k in
                Girok.shared.namgi("yeonghwa_goreum", ["inwon": i + 1, "jari": jg[k]])
                YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: x.sangyeonggwan, chul: "롯데시네마 \(g.ireum)", dochakK: g.jiyeok, dochak: g.did, nal: nalS, sigan: x.sijak, maesu: i + 1, jong: "yeyak", hoesa: "lotte", pm: x.yeonghwa, unim: jg[k]))
            }, dwiro: nil)
            YemaeDoumi.shared.panYeolgi(q, mal: YemaeDoumi.panMal(q))
        }, dwiro: nil)
        YemaeDoumi.shared.panYeolgi(p, mal: YemaeDoumi.panMal(p))
    }
}


// MARK: - 2.516.17 (할일장 대클 67) 네이버 예약이 있는지 미리 보기 — 화면에 띄우지 않는 웹 창으로 그곳 이름·동네의 네이버 검색을 열어 예약 단추를 찾음
final class YeyakHwagin: NSObject, WKNavigationDelegate {
    static let shared = YeyakHwagin()
    private var web: WKWebView?
    private var kkeut: ((Bool?) -> Void)?
    private var sido = 0
    private var bun = 0
    private var timer: Timer?

    /// 결과 — true 있음, false 없음, nil 모름(통신이 늦거나 화면이 덜 열림 — 그때는 예전처럼 날짜부터 여쭘)
    func alabogi(_ g: Got, _ f: @escaping (Bool?) -> Void) {
        kkeutnaegi(nil, alrim: false)
        bun += 1; let my = bun
        kkeut = f; sido = 0
        guard let u = URL(string: YemaeChapyeon.yeyakJuso(g.ireum, g.juso)) else { kkeutnaegi(nil); return }
        let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844), configuration: WKWebViewConfiguration())
        w.navigationDelegate = self
        web = w
        w.load(URLRequest(url: u))
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in SoriEngine.shared.sori(.josaDan(4)) }   // 기다리는 동안 가운데 음(예매 기다림과 같음)
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in if self?.bun == my { self?.kkeutnaegi(nil) } }
    }

    private func kkeutnaegi(_ v: Bool?, alrim: Bool = true) {
        timer?.invalidate(); timer = nil
        web?.stopLoading(); web?.navigationDelegate = nil; web = nil
        let f = kkeut; kkeut = nil
        if alrim, let f = f { DispatchQueue.main.async { f(v) } }
    }

    static let js = "(function(){var n=[].slice.call(document.querySelectorAll('a,button'));var y=n.some(function(e){var s=((e.innerText||'')+(e.getAttribute('aria-label')||'')).replace(/\\s/g,'');var h=e.getAttribute('href')||'';return s==='예약'||s==='예약하기'||s.indexOf('네이버예약')>=0||h.indexOf('booking.naver.com')>=0;});if(y)return 'Y';return (document.body&&document.body.innerText.length>800)?'N':'W';})()"

    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { bogi(w) }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { if w === web { kkeutnaegi(nil) } }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { if w === web { kkeutnaegi(nil) } }

    private func bogi(_ w: WKWebView) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self = self, w === self.web else { return }
            w.evaluateJavaScript(YeyakHwagin.js) { r, _ in
                guard w === self.web else { return }
                let s = (r as? String) ?? "W"
                self.sido += 1
                if s == "Y" { self.kkeutnaegi(true) }
                else if s == "N" && self.sido >= 2 { self.kkeutnaegi(false) }
                else if self.sido >= 5 { self.kkeutnaegi(s == "N" ? false : nil) }
                else { self.bogi(w) }
            }
        }
    }
}
