import Foundation

/// 2.516.18 여덟째 과제 화면을 만질 때(이사장님 12-30 정하심, 방안 승인 12-31 12시 50분 「그래」, 두 폰 같음)
///   화면을 만지시면 하던 말은 바로 멈추고, 기다리던 말 가운데 길 안내와 경고만 남겨 두었다가 이어서 말함.
///   지난 곳을 말하지 않게 길 안내는 8초(걸음·미터를 말하는 것은 3초 — 12-31 13시 6분), 경고는 15초가 지나면 버림. 길 안내는 같은 갈래면 가장 새것 하나만. 안내가 끝나거나 길이 바뀌어도 버림.
enum NamginMal {
    static let ANNAE_CHO = 8.0
    static let GYEONGGO_CHO = 15.0
    /// 걸음·미터를 말하는 길 안내 — 늦으면 남은 걸음이 달라짐
    static let GEOREUM_CHO = 3.0
    /// 부저 뒤에 붙는 경고의 짧은 말
    static let GYEONGGO_MAL = "경고말"

    // ── 아홉째 과제 길 안내가 카메라 설명보다 먼저(이사장님 12-31 13시 6분, 두 폰 같음) ──
    /// 카메라 눈이 하는 말(문 찾기·발 앞 계단·앞 거리는 걷는 데 바로 쓰는 말이라 넣지 않음)
    static let NUN: Set<String> = ["BogiNun", "NunMal", "HolloJikim", "KeunNun", "KeunNunLive", "GeulIlgi", "SaramGamji", "SangpumIlgi", "JipyeSaek", "Hanmadi", "GarikiIlgi", "BitAlgi", "QrChatgi", "QrView",
        "KeoseoIlgi", "AnmyeonEngine", "AnmyeonView", "GongganBogi", "JodoAllim", "SajinIlgi", "KameraNun", "KameraNunIl", "MetaNun", "NunGwanri", "NunModeu"]
    /// 지나는 곳·간판 이름처럼 서두르지 않는 안내 — 카메라 말보다 앞서기는 하되 하던 말을 끊지는 않음
    static let NEUGEUT: Set<String> = ["JidoAllim", "JidoGeot", "GanpanAllim"]
    /// 하던 말(jigeum)을 끊고 새 길 안내(sae)부터 할 것인가 — 카메라가 본 위험은 끊지 않음
    static func kkeunki(_ jigeum: String, _ jigeumGyeonggo: Bool, _ sae: String, _ annae: Set<String>) -> Bool {
        !jigeumGyeonggo && NUN.contains(jigeum) && annae.contains(sae) && !NEUGEUT.contains(sae)
    }

    static func geuphan(_ gal: String, _ gyeonggo: Bool) -> Bool { gyeonggo || gal == GYEONGGO_MAL }
    /// 아직 말해도 되는가 — cho 는 그 말이 들어온 뒤 지난 초
    static func yuhyo(_ gal: String, _ gyeonggo: Bool, _ cho: Double, _ t: String) -> Bool {
        if geuphan(gal, gyeonggo) { return cho <= GYEONGGO_CHO }
        return cho <= (t.contains("걸음") || t.contains("미터") ? GEOREUM_CHO : ANNAE_CHO)
    }
    /// 남길 말의 자리(말할 차례대로) — 경고가 먼저
    static func goreugi(_ jul: [(gal: String, gyeonggo: Bool, cho: Double, t: String)], _ annae: Set<String>) -> [Int] {
        var g: [Int] = [], a: [Int] = []
        for (i, m) in jul.enumerated() where yuhyo(m.gal, m.gyeonggo, m.cho, m.t) {
            if geuphan(m.gal, m.gyeonggo) { g.append(i) }
            else if annae.contains(m.gal) { a.removeAll { jul[$0].gal == m.gal }; a.append(i) }
        }
        return g + a
    }
}
