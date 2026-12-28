// 2.516.14 할일장 54 (이사장님 12-28 18시 44분 「둘러보기에 식당 카페 약국 등 이런걸 찾게 되어 있잔아 그 찾은 업소중에 하나를 택하면 그때부터 예약이 진행 될 수 있게」, 18시 55분 「실수없게 꼼꼼하게 하자」)
//   둘러보기에서 고르신 곳 — 날짜·시간(숙박이면 몇 박)·인원을 차례로 여쭙고(말 또는 단추), 예매 도우미로 네이버 예약을 엶(서버 yemae_naver.js 대본).
//   마지막 「예약하기」는 이용자가 고르실 때만. 네이버 예약이 없는 곳은 전화로 이음.
import Foundation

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
        if let k = YemaeChapyeon.yeonghwagwan(g.ireum) {
            Girok.shared.namgi("yeyak_sijak", ["galae": "영화관", "hoesa": k.0])
            YemaeDoumi.shared.sijak(YemaeChapyeon(chulK: "", chul: g.ireum, dochakK: "", dochak: g.juso, nal: "", sigan: "", jong: "yeyak", hoesa: g.galae, pm: g.jeonhwa))
            return
        }
        Girok.shared.namgi("yeyak_sijak", ["galae": g.galae.components(separatedBy: ">").last?.trimmingCharacters(in: .whitespaces) ?? "", "suk": suk])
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
