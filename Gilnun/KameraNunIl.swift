import Foundation

/// 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 카메라 눈은 그 일 하나에만
/// 기능을 세 갈래로 나눔 —
///   틀어 두는 소리(음악·라디오·TV·방송): 계속 틀어 두고 다른 안내가 말할 때만 소리를 낮춤(지금 그대로)
///   카메라 눈(지폐와 색깔·글자·가리키기·사람·바코드·빛·한마디·문 찾기·QR): 다른 일을 시키시면 끄고 한 마디만 알림
///   길 안내·한 번 답하기(길 안내·역·날씨·일정·시간): 시작하면 카메라 눈은 끄고 틀어 두는 소리는 그대로
/// 발 앞 계단·턱 알림은 걷는 동안 지키는 안전 경고라 끄지 않음
enum KameraNunIl {
    /// 열일곱째 과제(이사장님 12-31 18시 5분 「그렇게해보자」) — 메타 안경을 카메라로 쓰고 계시는가(써 보신 안경을 지금 쓰고 계신 때도)
    static var angyeongSseum: Bool {
        #if META_ANGYEONG
        guard Thread.isMainThread else { return false }
        return MainActor.assumeIsolated { MetaNun.shared.sseuneunAngyeong }
        #else
        return false
        #endif
    }
    /// 안경으로 카메라 눈을 켜 두셨으면 새 안내나 다른 말씀에 끄지 않음 — 12-31 하루에 안경이 26번 닫혔다 열림
    static var geudaeroDum: Bool { BogiNun.shared.kyeojim && angyeongSseum }

    /// 켜져 있는 카메라 눈 이름(없으면 nil)
    static func kyeojinIreum() -> String? {
        if BogiNun.shared.kyeojim { return "카메라 눈" }
        if JipyeSaek.shared.kyeojim { return "지폐와 색깔 알아보기" }
        if GeulIlgi.shared.kyeojim { return "즉석 글자 읽기" }
        if GarikiIlgi.shared.kyeojim { return "가리키고 말하기" }
        if SaramGamji.shared.kyeojim { return "사람 감지" }
        if SangpumIlgi.shared.kyeojim { return "상품 바코드 읽기" }
        if BitAlgi.shared.kyeojim { return "빛 알아보기" }
        if Hanmadi.shared.kyeojim { return "한마디 설명" }
        if MunChatgi.shared.kyeojim { return "문 찾기" }
        if QrEngine.shared.kyeojim { return "QR 찾기" }
        if ApGeori.shared.kyeojim { return "앞 거리 재기" }   // 2.515.0 빌드 8 앞 거리 재기
        return nil
    }

    /// 켜진 카메라 눈을 말없이 끄고, 알릴 한 마디를 돌려줌(켜진 것이 없으면 nil)
    @discardableResult
    static func kkeugi() -> String? {
        guard let n = kyeojinIreum() else { return nil }
        TonghwaDwi.shared.gamgim()   // 2.515.0 빌드 7 「복지콜에 전화」로 감긴 것이면 통화 뒤 다시 뜸
        jariBiugi("teok")   // 발 앞 계단·턱 알림은 그대로 둠
        Girok.shared.namgi("kameranun_dareunil", ["ireum": n])
        return "\(n)\(MalHagi.eul(n)) 껐습니다."
    }

    /// 2.511.0 한 가지만 볼 때 — 저를 뺀 나머지를 모두 쉬게 함. 함께 볼 때 켜는 것이면 아무도 끄지 않음
    static func jariBiugi(_ na: String) {
        if BogiNun.shared.yeoneunJung { return }
        BogiNun.shared.kkeugi(malHagi: false)
        if na != "anmyeon" { AnmyeonEngine.shared.kkeugi(malHagi: false) }
        if na != "qr" { QrEngine.shared.kkeugi(malHagi: false) }
        if na != "mun" { MunChatgi.shared.kkeugi(malHagi: false) }
        if na != "geul" { GeulIlgi.shared.kkeugi(malHagi: false) }
        if na != "gariki" { GarikiIlgi.shared.kkeugi(malHagi: false) }
        if na != "saram" { SaramGamji.shared.kkeugi(malHagi: false) }
        if na != "sangpum" { SangpumIlgi.shared.kkeugi(malHagi: false) }
        if na != "jipye" { JipyeSaek.shared.kkeugi(malHagi: false) }
        if na != "bit" { BitAlgi.shared.kkeugi(malHagi: false) }
        if na != "hanmadi" { Hanmadi.shared.kkeugi(malHagi: false) }
        if na != "teok" { TeokAllim.shared.kkeugi(malHagi: false) }
        if na != "apgeori" { ApGeori.shared.kkeugi(malHagi: false) }   // 2.515.0 빌드 8 앞 거리 재기
    }

    /// 한 가지만 켜시면 함께 보기는 먼저 끝냄
    static func hollo() {
        if BogiNun.shared.kyeojim && !BogiNun.shared.yeoneunJung { BogiNun.shared.kkeugi(malHagi: false) }
    }

    /// 카메라 눈을 그대로 둘 말 — 카메라 눈을 여는 말과, 지금 쓰시는 기능을 다루는 말(다시 말해·말 빠르게·말 느리게·말소리 꺼)
    /// z 는 띄어쓰기를 뺀 말
    static func jagiMal(_ z: String) -> Bool {
        if BogiNun.ilgiMal(z) || BogiNun.boneunDaero(z) || KeoseoIlgi.mal(z) { return true }   // 2.516.19 「커서 찾아 줘」에 카메라 눈이 꺼지던 일
        let dareum = ["공간보기", "공간설명", "공간을설명", "공간알려", "공간말해", "어떤공간", "여기어떤곳이", "이곳은어떤곳", "이방어떻", "방안에뭐", "방에뭐가있", "한바퀴", "다돌", "멀리봐", "멀리보", "먼곳", "먼데", "가까이봐", "가까이보", "가까운데", "좁게봐", "좁게보", "전체읽", "전체를읽", "전체내용", "책자", "다봤", "나머지읽", "나머지도읽", "무슨경고", "무슨소리", "부저", "보고있", "보이니", "보이냐", "잘보여", "보는중", "보는대로", "보이는대로", "카메라눈", "책읽기", "넓게봐", "넓게보", "보통으로봐", "보통으로보", "가깝게봐", "가깝게보", "글자만", "사람만", "물건만", "모두봐", "모두보", "다봐", "눈에들어", "다시말", "다시들려", "방금", "말빠르", "말느리", "빠르게", "느리게", "말소리", "소리크", "소리작", "크게말", "작게말",
                      "무슨색", "색깔", "색알려", "색이뭐", "지폐", "얼마짜리", "무슨카드", "어느카드", "카드뭐", "무슨신분증", "바코드", "상품뭐", "무슨상품", "상품이름", "상품읽",
                      "글자읽", "글씨읽", "가리키", "사람있", "사람감지", "앞에사람", "사람찾", "빛알", "밝은쪽", "불켜져",
                      "큰눈", "화각", "자세히", "자세하게", "앞거리", "앞에얼마나", "거리재", "이게뭐", "이거뭐", "뭐가보여", "무엇이보여", "한마디", "qr", "QR", "큐알", "문찾", "손전등"]
        return dareum.contains { z.contains($0) }
    }
}
