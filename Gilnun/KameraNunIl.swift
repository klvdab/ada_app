import Foundation

/// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 카메라 눈은 그 일 하나에만
/// 기능을 세 갈래로 나눔 —
///   틀어 두는 소리(음악·라디오·TV·방송): 계속 틀어 두고 다른 안내가 말할 때만 소리를 낮춤(지금 그대로)
///   카메라 눈(지폐와 색깔·글자·가리키기·사람·바코드·빛·한마디·문 찾기·QR): 다른 일을 시키시면 끄고 한 마디만 알림
///   길 안내·한 번 답하기(길 안내·역·날씨·일정·시간): 시작하면 카메라 눈은 끄고 틀어 두는 소리는 그대로
/// 발 앞 계단·턱 알림은 걷는 동안 지키는 안전 경고라 끄지 않음
enum KameraNunIl {
    /// 켜져 있는 카메라 눈 이름(없으면 nil)
    static func kyeojinIreum() -> String? {
        if JipyeSaek.shared.kyeojim { return "지폐와 색깔 알아보기" }
        if GeulIlgi.shared.kyeojim { return "즉석 글자 읽기" }
        if GarikiIlgi.shared.kyeojim { return "가리키고 말하기" }
        if SaramGamji.shared.kyeojim { return "사람 감지" }
        if SangpumIlgi.shared.kyeojim { return "상품 바코드 읽기" }
        if BitAlgi.shared.kyeojim { return "빛 알아보기" }
        if Hanmadi.shared.kyeojim { return "한마디 설명" }
        if MunChatgi.shared.kyeojim { return "문 찾기" }
        if QrEngine.shared.kyeojim { return "QR 찾기" }
        return nil
    }

    /// 켜진 카메라 눈을 말없이 끄고, 알릴 한 마디를 돌려줌(켜진 것이 없으면 nil)
    @discardableResult
    static func kkeugi() -> String? {
        guard let n = kyeojinIreum() else { return nil }
        JipyeSaek.shared.kkeugi(malHagi: false)
        GeulIlgi.shared.kkeugi(malHagi: false)
        GarikiIlgi.shared.kkeugi(malHagi: false)
        SaramGamji.shared.kkeugi(malHagi: false)
        SangpumIlgi.shared.kkeugi(malHagi: false)
        BitAlgi.shared.kkeugi(malHagi: false)
        Hanmadi.shared.kkeugi(malHagi: false)
        MunChatgi.shared.kkeugi(malHagi: false)
        QrEngine.shared.kkeugi(malHagi: false)
        Girok.shared.namgi("kameranun_dareunil", ["ireum": n])
        return "\(n)\(MalHagi.eul(n)) 껐습니다."
    }

    /// 카메라 눈을 그대로 둘 말 — 카메라 눈을 여는 말과, 지금 쓰시는 기능을 다루는 말(다시 말해·말 빠르게·말 느리게·말소리 꺼)
    /// z 는 띄어쓰기를 뺀 말
    static func jagiMal(_ z: String) -> Bool {
        let dareum = ["다시말", "다시들려", "방금", "말빠르", "말느리", "빠르게", "느리게", "말소리", "소리크", "소리작", "크게말", "작게말",
                      "무슨색", "색깔", "색알려", "색이뭐", "지폐", "얼마짜리", "무슨카드", "어느카드", "카드뭐", "무슨신분증", "바코드", "상품뭐", "무슨상품", "상품이름", "상품읽",
                      "글자읽", "글씨읽", "가리키", "사람있", "사람감지", "앞에사람", "사람찾", "빛알", "밝은쪽", "불켜져",
                      "이게뭐", "이거뭐", "뭐가보여", "무엇이보여", "한마디", "qr", "QR", "큐알", "문찾", "손전등"]
        return dareum.contains { z.contains($0) }
    }
}
