// 길눈에는 메타 안경 부품이 없음(iOS 17.2 이상만 됨) — 같은 이름의 빈자리 (261220, 대클)
import Foundation

@MainActor
final class MetaAngyeong {
    static let shared = MetaAngyeong()
    private(set) var boneunJung = false
    var bakkwim: ((String) -> Void)?
    var jjikgiDanchu: (() -> Void)?
    var kameraMot: (() -> Void)?
    func junbi() {}
    func kyeogi(moui: Bool) {}
    func kkeugi() {}
}
