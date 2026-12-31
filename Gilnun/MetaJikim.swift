// 길눈 2.515.0 빌드 7 (261223-I144, 이사장님 12-23 17시 57분·18시 26분 「우선은 안정적인 연결이고 간단한 연결」, 대클)
// 메타 안경 연결 지킴이 — 1초마다 형편을 넣으면 할 일을 정함. 메타 도구 없이 홀로 돌아 tools/metajikim_sihum 에서 흉내로 시험함
//   까닭: 12-23 18시 7분 18초 장면이 멎었는데 6분 동안 아무 일도 하지 않음, 장면을 기다리는 30초가 연결을 묻는 창에 답하시기 전에 끝남,
//         연결 실패를 안 뒤에도 나머지 30초를 그냥 기다림(17시 36분 2초·18시 14분 3초·18시 20분 14초)
import Foundation

struct MetaJikim {
    enum Hal: Equatable {
        case eopseum
        case sori            // 기다리는 소리 한 번
        case dasi(Int)       // 이만큼(초) 쉬고 다시 연결
        case pogi            // 폰 카메라로
        case beoseum         // 안경을 벗으심
        case ieo             // 잠깐 멈춘 안경에 이어 가기를 부름(끊지 않음)
    }
    static let gidarimMax = 40, dasiMax = 4, anjeongCho = 20, meomchumMax = 30, kkeunkimCho = 5.0
    private(set) var gidarim = 0, dasiSu = 0, anjeong = 0, meomchumSu = 0, beosSu = 0

    /// jang: 이번 연결에서 마지막 장면 뒤 초(아직 한 번도 없으면 nil). apAnim: 길눈이 앞에 있지 않음(아이폰이 묻는 창이 떠 있을 때도). jjak: 짝 맞추는 숫자를 보여 드리는 중
    mutating func cho(jang: Double?, beoseum: Bool, meomchum: Bool, apAnim: Bool, jjak: Bool) -> Hal {
        beosSu = beoseum && (jang ?? 99) > 3 ? beosSu + 1 : 0
        if beosSu >= 3 { beosSu = 0; return .beoseum }
        if apAnim || jjak || beosSu > 0 { return .eopseum }
        guard let j = jang else {
            gidarim += 1
            if gidarim >= MetaJikim.gidarimMax { return silpae() }
            return gidarim % 3 == 0 ? .sori : .eopseum
        }
        if meomchum {
            meomchumSu += 1
            // 열일곱째 과제 — 메타 설명서: 멈춘 동안에는 끊고 새로 연결하지 말고 이어 가기를 부름(12-31 두 번 12초 뒤 끊고 다시 연결해 20초 넘게 못 보심)
            if [3, 9, 18].contains(meomchumSu) { return .ieo }
            return meomchumSu >= MetaJikim.meomchumMax ? silpae() : .eopseum
        }
        meomchumSu = 0
        if j > MetaJikim.kkeunkimCho { return silpae() }
        anjeong += 1
        if anjeong >= MetaJikim.anjeongCho { dasiSu = 0 }
        return .eopseum
    }

    /// 연결을 새로 시작함
    mutating func saero() { gidarim = 0; anjeong = 0; meomchumSu = 0; beosSu = 0 }

    /// 연결이 안 됐거나 끊겼음 — 1, 2, 4, 6초 쉬며 네 번까지
    mutating func silpae() -> Hal {
        gidarim = 0; anjeong = 0; meomchumSu = 0; beosSu = 0
        dasiSu += 1
        guard dasiSu <= MetaJikim.dasiMax else { dasiSu = 0; return .pogi }
        return .dasi([1, 2, 4, 6][dasiSu - 1])
    }

    /// 받아쓰기가 「안경」을 다르게 적은 것을 바로잡음 — 12-23 「매탄 10,000,000,000,000,000 연결해」 세 번(「경」을 숫자 단위로), 「매트 환경 연결해」 한 번. z 는 띄어쓰기를 뺀 작은 글자
    static func angyeongMal(_ z0: String) -> String {
        let z = z0.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ",", with: "")
        let meta = ["메타", "매타", "매탄", "메탄", "멧타", "메탈", "매탈", "메따", "매따", "메다", "매트", "메트", "meta", "레이밴", "레이벤"]
        guard let m = meta.first(where: { z.contains($0) }), let r = z.range(of: m) else { return z }
        let dwi = String(z[r.upperBound...])
        for p in ["^[의은는이가]?[0-9]*0{8,}", "^[의은는이가]?(환경|안녕|안경|않경|만경|[0-9]*경|일경)"] {
            if let k = dwi.range(of: p, options: .regularExpression) { return String(z[..<r.lowerBound]) + "메타안경" + String(dwi[k.upperBound...]) }
        }
        return z
    }
}
