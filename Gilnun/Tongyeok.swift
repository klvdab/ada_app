// 번역·통역 — 길눈 2.516.4 과제 21·22 (대클, 이사장님 12-25 23시 19분 「번역이나 통역을 할 수 있는 기능을 … 왜 적용을 안 하는거니? … 섭섭해」)
//   번역: 「안녕하세요를 영어로 번역해 줘」, 「감사합니다 일본어로 뭐라고 해」, 「방금 읽은 거 번역해 줘」(카메라 눈이 마지막으로 읽은 글을 우리말로)
//   통역: 「통역해 줘」·「통역 시작」 — 마이크로 들리는 말을 한 마디씩 잘라 협회 서버(beonyeok.php → 재민)에 보냄.
//         외국말이면 우리말로 옮겨 길눈 목소리로, 우리말(이사장님 말씀)이면 상대의 말로 옮겨 그 나라 목소리로 크게 말함.
//         「통역 끝」·「통역 그만」이라고 하시면 끝. 3분 동안 아무 말이 없어도 끝. 길눈이 말하는 동안 들린 소리는 보내지 않음(제 목소리를 다시 옮기지 않게).
//   소리는 서버를 거쳐 재민에게 한 번 보내고 남기지 않음.
import AVFoundation
import Foundation

final class Tongyeok: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    static let shared = Tongyeok()

    // 2.516.9 (이사장님 12-27 14시 16분 「1」 「삼성 안경은 70개국어 … 우리도 그정도는」) 우리말 밖 85개 나라 말 — gj/eon/eon.py 에서 만듦(안드로이드와 같음)
    static let eonMok: [(String, String, String)] = [   // (말 이름, 서버 코드, 목소리 언어) — 이름마다 한 줄, 첫 줄이 대표 이름
        ("영어", "en", "en-US"), ("영문", "en", "en-US"), ("미국말", "en", "en-US"), ("영국말", "en", "en-US"),
        ("일본어", "ja", "ja-JP"), ("일본말", "ja", "ja-JP"), ("일어", "ja", "ja-JP"),
        ("중국어", "zh", "zh-CN"), ("중국말", "zh", "zh-CN"), ("만다린어", "zh", "zh-CN"),
        ("대만어", "zh-TW", "zh-TW"), ("대만말", "zh-TW", "zh-TW"), ("번체 중국어", "zh-TW", "zh-TW"),
        ("광둥어", "yue", "zh-HK"), ("광동어", "yue", "zh-HK"), ("홍콩말", "yue", "zh-HK"), ("광둥말", "yue", "zh-HK"),
        ("스페인어", "es", "es-ES"), ("스페인말", "es", "es-ES"), ("서반아어", "es", "es-ES"),
        ("프랑스어", "fr", "fr-FR"), ("프랑스말", "fr", "fr-FR"), ("불어", "fr", "fr-FR"),
        ("독일어", "de", "de-DE"), ("독일말", "de", "de-DE"), ("독어", "de", "de-DE"),
        ("러시아어", "ru", "ru-RU"), ("러시아말", "ru", "ru-RU"),
        ("베트남어", "vi", "vi-VN"), ("베트남말", "vi", "vi-VN"), ("월남어", "vi", "vi-VN"),
        ("태국어", "th", "th-TH"), ("태국말", "th", "th-TH"), ("타이어", "th", "th-TH"),
        ("인도네시아어", "id", "id-ID"), ("인도네시아말", "id", "id-ID"),
        ("아랍어", "ar", "ar-SA"), ("아랍말", "ar", "ar-SA"), ("아라비아어", "ar", "ar-SA"),
        ("이탈리아어", "it", "it-IT"), ("이탈리아말", "it", "it-IT"), ("이태리어", "it", "it-IT"), ("이태리말", "it", "it-IT"),
        ("포르투갈어", "pt", "pt-PT"), ("포르투갈말", "pt", "pt-PT"),
        ("브라질어", "pt-BR", "pt-BR"), ("브라질말", "pt-BR", "pt-BR"), ("브라질 포르투갈어", "pt-BR", "pt-BR"),
        ("몽골어", "mn", "mn-MN"), ("몽골말", "mn", "mn-MN"),
        ("필리핀어", "tl", "fil-PH"), ("필리핀말", "tl", "fil-PH"), ("타갈로그어", "tl", "fil-PH"),
        ("힌디어", "hi", "hi-IN"), ("인도말", "hi", "hi-IN"), ("힌디말", "hi", "hi-IN"),
        ("터키어", "tr", "tr-TR"), ("터키말", "tr", "tr-TR"), ("튀르키예어", "tr", "tr-TR"),
        ("우즈베크어", "uz", "uz-UZ"), ("우즈벡어", "uz", "uz-UZ"), ("우즈베키스탄어", "uz", "uz-UZ"), ("우즈베크말", "uz", "uz-UZ"),
        ("캄보디아어", "km", "km-KH"), ("캄보디아말", "km", "km-KH"), ("크메르어", "km", "km-KH"),
        ("네팔어", "ne", "ne-NP"), ("네팔말", "ne", "ne-NP"),
        ("미얀마어", "my", "my-MM"), ("미얀마말", "my", "my-MM"), ("버마어", "my", "my-MM"),
        ("카자흐어", "kk", "kk-KZ"), ("카자흐스탄어", "kk", "kk-KZ"), ("카자흐말", "kk", "kk-KZ"),
        ("말레이어", "ms", "ms-MY"), ("말레이시아어", "ms", "ms-MY"), ("말레이말", "ms", "ms-MY"),
        ("우르두어", "ur", "ur-PK"), ("파키스탄어", "ur", "ur-PK"), ("우르두말", "ur", "ur-PK"),
        ("라오스어", "lo", "lo-LA"), ("라오스말", "lo", "lo-LA"), ("라오어", "lo", "lo-LA"),
        ("벵골어", "bn", "bn-BD"), ("방글라데시어", "bn", "bn-BD"), ("벵골말", "bn", "bn-BD"),
        ("싱할라어", "si", "si-LK"), ("스리랑카어", "si", "si-LK"), ("스리랑카말", "si", "si-LK"), ("싱할라말", "si", "si-LK"),
        ("타밀어", "ta", "ta-IN"), ("타밀말", "ta", "ta-IN"),
        ("텔루구어", "te", "te-IN"), ("텔루구말", "te", "te-IN"),
        ("마라티어", "mr", "mr-IN"), ("마라티말", "mr", "mr-IN"),
        ("구자라트어", "gu", "gu-IN"), ("구자라트말", "gu", "gu-IN"),
        ("펀자브어", "pa", "pa-IN"), ("펀자브말", "pa", "pa-IN"),
        ("칸나다어", "kn", "kn-IN"), ("칸나다말", "kn", "kn-IN"),
        ("말라얄람어", "ml", "ml-IN"), ("말라얄람말", "ml", "ml-IN"),
        ("페르시아어", "fa", "fa-IR"), ("이란어", "fa", "fa-IR"), ("이란말", "fa", "fa-IR"), ("페르시아말", "fa", "fa-IR"),
        ("파슈토어", "ps", "ps-AF"), ("아프가니스탄어", "ps", "ps-AF"), ("파슈토말", "ps", "ps-AF"),
        ("히브리어", "he", "he-IL"), ("이스라엘어", "he", "he-IL"), ("이스라엘말", "he", "he-IL"), ("히브리말", "he", "he-IL"),
        ("그리스어", "el", "el-GR"), ("그리스말", "el", "el-GR"), ("희랍어", "el", "el-GR"),
        ("네덜란드어", "nl", "nl-NL"), ("네덜란드말", "nl", "nl-NL"), ("화란어", "nl", "nl-NL"),
        ("스웨덴어", "sv", "sv-SE"), ("스웨덴말", "sv", "sv-SE"),
        ("노르웨이어", "no", "nb-NO"), ("노르웨이말", "no", "nb-NO"),
        ("덴마크어", "da", "da-DK"), ("덴마크말", "da", "da-DK"),
        ("핀란드어", "fi", "fi-FI"), ("핀란드말", "fi", "fi-FI"),
        ("아이슬란드어", "is", "is-IS"), ("아이슬란드말", "is", "is-IS"),
        ("폴란드어", "pl", "pl-PL"), ("폴란드말", "pl", "pl-PL"),
        ("체코어", "cs", "cs-CZ"), ("체코말", "cs", "cs-CZ"),
        ("슬로바키아어", "sk", "sk-SK"), ("슬로바키아말", "sk", "sk-SK"),
        ("헝가리어", "hu", "hu-HU"), ("헝가리말", "hu", "hu-HU"),
        ("루마니아어", "ro", "ro-RO"), ("루마니아말", "ro", "ro-RO"),
        ("불가리아어", "bg", "bg-BG"), ("불가리아말", "bg", "bg-BG"),
        ("우크라이나어", "uk", "uk-UA"), ("우크라이나말", "uk", "uk-UA"),
        ("벨라루스어", "be", "be-BY"), ("벨라루스말", "be", "be-BY"),
        ("크로아티아어", "hr", "hr-HR"), ("크로아티아말", "hr", "hr-HR"),
        ("세르비아어", "sr", "sr-RS"), ("세르비아말", "sr", "sr-RS"),
        ("보스니아어", "bs", "bs-BA"), ("보스니아말", "bs", "bs-BA"),
        ("슬로베니아어", "sl", "sl-SI"), ("슬로베니아말", "sl", "sl-SI"),
        ("마케도니아어", "mk", "mk-MK"), ("마케도니아말", "mk", "mk-MK"),
        ("알바니아어", "sq", "sq-AL"), ("알바니아말", "sq", "sq-AL"),
        ("리투아니아어", "lt", "lt-LT"), ("리투아니아말", "lt", "lt-LT"),
        ("라트비아어", "lv", "lv-LV"), ("라트비아말", "lv", "lv-LV"),
        ("에스토니아어", "et", "et-EE"), ("에스토니아말", "et", "et-EE"),
        ("카탈루냐어", "ca", "ca-ES"), ("카탈로니아어", "ca", "ca-ES"), ("카탈루냐말", "ca", "ca-ES"),
        ("바스크어", "eu", "eu-ES"), ("바스크말", "eu", "eu-ES"),
        ("갈리시아어", "gl", "gl-ES"), ("갈리시아말", "gl", "gl-ES"),
        ("아일랜드어", "ga", "ga-IE"), ("아일랜드말", "ga", "ga-IE"),
        ("웨일스어", "cy", "cy-GB"), ("웨일스말", "cy", "cy-GB"),
        ("조지아어", "ka", "ka-GE"), ("그루지야어", "ka", "ka-GE"), ("조지아말", "ka", "ka-GE"),
        ("아르메니아어", "hy", "hy-AM"), ("아르메니아말", "hy", "hy-AM"),
        ("아제르바이잔어", "az", "az-AZ"), ("아제르바이잔말", "az", "az-AZ"),
        ("키르기스어", "ky", "ky-KG"), ("키르기스스탄어", "ky", "ky-KG"), ("키르기스말", "ky", "ky-KG"),
        ("타지크어", "tg", "tg-TJ"), ("타지키스탄어", "tg", "tg-TJ"), ("타지크말", "tg", "tg-TJ"),
        ("투르크멘어", "tk", "tk-TM"), ("투르크멘말", "tk", "tk-TM"),
        ("암하라어", "am", "am-ET"), ("에티오피아어", "am", "am-ET"), ("에티오피아말", "am", "am-ET"), ("암하라말", "am", "am-ET"),
        ("스와힐리어", "sw", "sw-KE"), ("스와힐리말", "sw", "sw-KE"), ("케냐어", "sw", "sw-KE"),
        ("소말리어", "so", "so-SO"), ("소말리아어", "so", "so-SO"), ("소말리말", "so", "so-SO"),
        ("하우사어", "ha", "ha-NG"), ("하우사말", "ha", "ha-NG"),
        ("요루바어", "yo", "yo-NG"), ("요루바말", "yo", "yo-NG"),
        ("줄루어", "zu", "zu-ZA"), ("줄루말", "zu", "zu-ZA"),
        ("아프리칸스어", "af", "af-ZA"), ("남아공어", "af", "af-ZA"), ("아프리칸스말", "af", "af-ZA"),
        ("자바어", "jv", "jv-ID"), ("자바말", "jv", "jv-ID"),
        ("라틴어", "la", "la"), ("라틴말", "la", "la"),
        ("에스페란토어", "eo", "eo"), ("에스페란토", "eo", "eo"), ("에스페란토말", "eo", "eo"),
        ("한국어", "ko", "ko-KR"), ("우리말", "ko", "ko-KR"), ("한국말", "ko", "ko-KR")
    ]
    /// 긴 이름부터 — 「중국어」가 「국어」보다, 「브라질 포르투갈어」가 「포르투갈어」보다 먼저
    private static let eonGilGoon: [(String, String, String)] = eonMok.sorted { $0.0.count > $1.0.count }
    /// 2.516.9 말 이름 찾기 — 「프랑스 말로」「불어로」「영어로」처럼 이름 뒤에 (으)로. 띄어 말하셔도 됨. 가장 앞에 나온 것
    static func eonChatgi(_ t: String) -> (code: String, ireum: String, range: Range<String.Index>)? {
        var best: (code: String, ireum: String, range: Range<String.Index>)?
        for e in eonGilGoon {
            let pat = e.0.replacingOccurrences(of: " ", with: "").map { NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: "\\s*") + "\\s*(으로|로)"
            if let r = t.range(of: pat, options: .regularExpression), best == nil || r.lowerBound < best!.range.lowerBound { best = (e.1, e.0, r) }
        }
        return best
    }
    /// 2.516.10 (이사장님 12-27 22시 1분·16분) 서버 목소리(파이퍼, jeom/moksori.php)가 내는 말 — 폰에 그 나라 목소리가 없어도 원어민 목소리로 읽음
    static let seobeoEon: Set<String> = ["af","ar","bg","bn","ca","cs","cy","da","de","el","en","es","et","eu","fa","fi","fr","gu","he","hi","hu","hy","id","is","it","ja","ka","kk","kn","lt","lv","ml","mr","ne","nl","no","pl","pt","pt-BR","ro","ru","si","sk","sl","sq","sr","sv","sw","ta","te","th","tr","uk","ur","vi","zh","zh-TW"]
    static let moksoriJuso = "https://lvd.ada.or.kr/jeom/moksori.php?k=moksori-ffd32522be63"
    /// 그 나라 목소리가 폰에 있거나 서버가 낼 수 있나
    static func moksoriItda(_ k: String) -> Bool { seobeoEon.contains(k) || AVSpeechSynthesisVoice(language: moksoriEon(k)) != nil }
    static func ponMoksoriItda(_ k: String) -> Bool { AVSpeechSynthesisVoice(language: moksoriEon(k)) != nil }
    static func moksoriEon(_ k: String) -> String { eonMok.first { $0.1 == k }?.2 ?? "en-US" }
    static func ireum(_ k: String) -> String { eonMok.first { $0.1 == k }?.0 ?? "외국어" }

    private let url = URL(string: "https://lvd.ada.or.kr/jeom/beonyeok.php")!
    private let synth = AVSpeechSynthesizer()
    private(set) var oegukMalJung = false
    private var oegukKkeutT = Date.distantPast

    override init() { super.init(); synth.delegate = self }

    // MARK: 말 알아듣기(MalHagi 에서)

    /// 번역·통역 말이면 처리하고 true
    /// 2.516.11 (이사장님 12-28 0시 20분 「통역끝을 잘 못 알아듣고」) 통역을 마치는 말 — 띄어 쓴 것·비슷하게 들린 것까지(ttuk 한 글)
    static func kkeutMal(_ z: String) -> Bool {
        let tong = ["통역", "토역", "통영", "통녁", "통연", "통약"]
        let kk = ["끝", "그만", "멈춰", "꺼", "종료", "마쳐", "마치", "중지", "닫아"]
        if tong.contains(where: { t in kk.contains(where: { z.contains(t + $0) }) }) { return true }
        return ["그만", "그만해", "끝", "끝내", "끝내줘", "멈춰", "다멈춰", "모두멈춰", "그만해줘", "끝났어"].contains(z)
    }
    func malBatgi(_ z: String, _ won: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        if dolda {
            if Self.kkeutMal(z) { kkeut("말씀"); dap("통역을 마칩니다.", false); return true }
        }
        if z.contains("통역") && !z.contains("통역사") && (z.contains("해줘") || z.contains("시작") || z.contains("켜") || z.contains("하자") || z.hasSuffix("통역")) && !z.contains("끝") && !z.contains("그만") {
            var mok = ""
            for e in Self.eonMok where e.1 != "ko" && z.contains(e.0) { mok = e.1; break }
            sijak(mok, dap); return true
        }
        // 2.516.9 (할일장 대클 2번, 이사장님 12-27 14시 13~16분 「1」) 「번역」 없이도 — 「○○를 영어로 해 봐」「○○ 프랑스 말로 해 봐」「프랑스 말로」
        let beonyeokMal = z.contains("번역") && !z.contains("번역가")
        let ez = Self.eonChatgi(z)
        var eonMal = false
        if let e = ez {
            let dwi = String(z[e.range.upperBound...])
            // 2.516.17 (할일장 대클 3번, 이사장님 12-28 21시 44분 「그래」) 「러시아 말로 안녕하세요라고 해」처럼 말 이름 뒤에 옮길 말이 오는 것도
            let haeMal = dwi.isEmpty || ["해봐", "해줘", "해주", "말해", "바꿔", "옮겨", "알려", "뭐라고", "어떻게", "뭐야", "뭔지", "하면", "번역", "얘기해", "읽어줘", "라고해", "라고말", "라고얘기"].contains { dwi.hasPrefix($0) || dwi.contains($0) }
            // 「영어로 된 간판 읽어 줘」「일본어로 된 메뉴」 같은 읽기·길 찾기는 번역이 아님
            let dareunIl = ["된", "쓰인", "적힌", "가자", "가는", "길찾", "찾아", "전화", "검색", "틀어", "들려", "설정"].contains { dwi.hasPrefix($0) }
            eonMal = haeMal && !dareunIl
        }
        if !beonyeokMal && !eonMal {
            // 「무엇을 ○○어로 옮길까요?」 뒤 30초 안의 말은 옮길 말로 받음
            if let p = gidarimMok, Date() < p.1, !z.isEmpty, z.count <= 100, !["그만", "취소", "아니", "됐어", "됐다"].contains(where: { z.contains($0) }) {
                gidarimMok = nil
                beonyeokHagi(won.trimmingCharacters(in: .whitespaces), p.0, dap); return true
            }
            return false
        }
        gidarimMok = nil
        // 방금 읽은 것 번역(우리말로)
        if (ez == nil || ez!.code == "ko") && (z.contains("방금") || z.contains("이글") || z.contains("읽은") || z.contains("이거") || z.contains("그거") || z.contains("간판")) {
            let g = BogiNun.shared.majimak
            guard !g.isEmpty else { dap("카메라 눈이 아직 읽은 글이 없습니다. 카메라를 글에 대고 글 읽어 줘라고 하신 뒤 번역해 줘라고 하십시오.", false); return true }
            Girok.shared.namgi("beonyeok", ["jong": "banggeum"])
            dap("우리말로 옮기는 중입니다.", false)
            geul(g, mok: "ko") { r in
                guard let r else { dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
                dap(r.beon.isEmpty ? "옮길 외국 글이 없습니다." : "\(r.eonIreum.isEmpty ? "" : r.eonIreum + "를 ")우리말로 옮기면, \(r.beon)", false)
            }
            return true
        }
        guard let e = Self.eonChatgi(won) ?? ez else { dap("어느 나라 말로 옮길까요? 예를 들어 감사합니다를 영어로 해 줘라고 말씀해 주십시오.", true); return true }
        var g = Self.eonChatgi(won).map { String(won[..<$0.range.lowerBound]) } ?? ""
        g = g.replacingOccurrences(of: #"(이라는\s*말|라는\s*말|이란\s*말|란\s*말|을|를|은|는)?\s*$"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"^(번역해\s*줘|번역)\s*"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        if g.range(of: #"^(이|그|저|방금|방금\s*그)\s*(말|거|것|문장)$"#, options: .regularExpression) != nil { g = "" }   // 「이 말 중국어로」 — 방금 옮긴 말
        // 2.516.17 「러시아 말로 안녕하세요라고 해」 — 말 이름 뒤 「…라고」 앞의 말을 옮김
        if MalSajeon.ttuk(g).isEmpty, let ew = Self.eonChatgi(won) {
            let dwiW = String(won[ew.range.upperBound...])
            if let r = dwiW.range(of: "라고", options: .backwards) {
                let a = String(dwiW[..<r.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
                if !MalSajeon.ttuk(a).isEmpty { g = a }
            }
        }
        if MalSajeon.ttuk(g).isEmpty {
            // 「프랑스 말로」처럼 말 이름만 — 2분 안에 옮기려던 말이 있으면 그것을
            if let m = majimakWon, Date().timeIntervalSince(m.1) < 120 { g = m.0 }
            else {
                gidarimMok = (e.code, Date().addingTimeInterval(30))
                dap("무엇을 \(Self.ireum(e.code))로 옮길까요? 옮길 말을 말씀해 주십시오.", true); return true
            }
        }
        beonyeokHagi(g, e.code, dap)
        return true
    }
    private var gidarimMok: (String, Date)?
    private var majimakWon: (String, Date)?
    /// 글을 mok 말로 옮겨 읽어 드림 — 목소리가 없으면 까닭을 말하고 화면에 크게
    private func beonyeokHagi(_ g: String, _ mok: String, _ dap: @escaping (String, Bool) -> Void) {
        majimakWon = (g, Date())
        Girok.shared.namgi("beonyeok", ["jong": "geul", "mok": mok, "geulja": g.count])
        geul(g, mok: mok) { r in
            guard let r, !r.beon.isEmpty else { dap("지금은 옮기지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false); return }
            if mok == "ko" { dap("우리말로는 \(r.beon)", false); return }
            let nm = Self.ireum(mok)
            self.majimakOeguk = (r.beon, mok)
            if !Self.moksoriItda(mok) {
                Girok.shared.namgi("beonyeok_moksori_eopseum", ["mok": mok])
                SeoryuBoyeogi.shared.beonhoBoyeo(BeonhoJul(jemok: nm, gap: r.beon))
                dap("\(nm)로 옮겼습니다. 이 말은 폰에 목소리가 없어 소리로 읽어 드리지 못합니다. 화면에 크게 띄웠으니 상대분께 보여 주십시오." + (r.bareum.isEmpty ? "" : " 읽는 소리는 \(r.bareum)입니다."), false)
                return
            }
            // 2.516.10 (이사장님 12-27 22시 36분) 「○○로는 이렇습니다」·「읽는 소리는」 같은 말 없이 옮긴 말만 그 나라 목소리로
            dap("", false)
            self.oegukMal(r.beon, mok, gidarim: 0.2) {}
        }
    }
    private(set) var majimakOeguk: (String, String)?
    /// 2.516.12 할일장 46 (이사장님 12-28 13시 14분) 메아리 막기 — 길눈이 낸 외국말을 마이크가 되받아 우리말로 엉뚱하게 읽던 일
    private var naenMal: [(String, Date)] = []
    static func malGatgi(_ a: String, _ b: String) -> Double {
        func gr(_ s: String) -> [Character] { Array(s.lowercased().filter { $0.isLetter || $0.isNumber }) }
        let x = gr(a), y = gr(b)
        guard !x.isEmpty, !y.isEmpty else { return 0 }
        let xs = String(x), ys = String(y)
        if xs.contains(ys) || ys.contains(xs) { return 1 }
        func bi(_ c: [Character]) -> Set<String> { c.count < 2 ? Set([String(c)]) : Set((0..<(c.count - 1)).map { String(c[$0...($0 + 1)]) }) }
        let p = bi(x), q = bi(y)
        return Double(p.intersection(q).count) / Double(min(p.count, q.count))
    }
    /// 들린 외국말이 메아리인가 — 방금 낸 말과 비슷하거나, 소리를 낸 직후 3초 안의 아주 짧은 말
    private func meariInga(_ won: String) -> String? {
        let jigeum = Date()
        for (t, d) in naenMal.reversed() where jigeum.timeIntervalSince(d) < 60 {
            if Self.malGatgi(won, t) >= 0.6 { return "gatda" }
        }
        let geulja = won.filter { $0.isLetter }.count
        if jigeum.timeIntervalSince(oegukKkeutT) < 3, geulja <= 8 { return "jjalda" }
        return nil
    }
    func dasiOeguk() -> Bool {
        guard let m = majimakOeguk, Date().timeIntervalSince(oegukKkeutT) < 300 else { return false }
        oegukMal(m.0, m.1, gidarim: 0) {}
        return true
    }

    // MARK: 서버

    struct Gyeolgwa { let won: String; let eon: String; let eonIreum: String; let beon: String; let bareum: String }

    private func bonae(_ b: Data, _ gyeong: String, _ kkeut: @escaping (Gyeolgwa?, String) -> Void) {
        var r = URLRequest(url: url)
        r.httpMethod = "POST"; r.httpBody = b; r.timeoutInterval = 20
        r.setValue("multipart/form-data; boundary=\(gyeong)", forHTTPHeaderField: "Content-Type")
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            let ok = (o["ok"] as? Bool) == true
            let g = ok ? Gyeolgwa(won: o["won"] as? String ?? "", eon: o["eon"] as? String ?? "", eonIreum: o["eonIreum"] as? String ?? "",
                                  beon: o["beon"] as? String ?? "", bareum: o["bareum"] as? String ?? "") : nil
            DispatchQueue.main.async { kkeut(g, o["why"] as? String ?? (d == nil ? "tongsin" : "")) }
        }.resume()
    }

    func geul(_ t: String, mok: String, _ kkeut: @escaping (Gyeolgwa?) -> Void) {
        let gyeong = "by" + UUID().uuidString
        var b = Data()
        func kan(_ k: String, _ v: String) { b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".data(using: .utf8)!) }
        kan("dev", Girok.shared.dev); kan("a", "geul"); kan("mok", mok); kan("geul", String(t.prefix(2000)))
        b.append("--\(gyeong)--\r\n".data(using: .utf8)!)
        bonae(b, gyeong) { g, why in
            Girok.shared.namgi("beonyeok_dap", ["ok": g != nil, "why": why])
            kkeut(g)
        }
    }

    private func sori(_ wav: Data, mok: String, eon: String, _ kkeut: @escaping (Gyeolgwa?, String) -> Void) {
        let gyeong = "by" + UUID().uuidString
        var b = Data()
        func kan(_ k: String, _ v: String) { b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".data(using: .utf8)!) }
        kan("dev", Girok.shared.dev); kan("a", "sori"); kan("mok", mok); kan("eon", eon)
        b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"sori\"; filename=\"s.wav\"\r\nContent-Type: audio/wav\r\n\r\n".data(using: .utf8)!)
        b.append(wav); b.append("\r\n--\(gyeong)--\r\n".data(using: .utf8)!)
        bonae(b, gyeong, kkeut)
    }

    // MARK: 외국말 목소리

    private var oegukIhu: (() -> Void)?
    /// 외국말을 그 나라 목소리로 크게. 길눈 말이 끝나기를 gidarim 초까지 기다린 뒤
    func oegukMal(_ t: String, _ eon: String, gidarim: Double, _ ihu: @escaping () -> Void) {
        naenMal.append((t, Date())); if naenMal.count > 6 { naenMal.removeFirst() }   // 2.516.12 할일장 46 메아리 막기
        // 2.516.10 서버 목소리는 기다리는 동안 미리 받아 둠(8초 안에 못 받으면 폰 목소리)
        var seobeoSori: Data?; var seobeoKkeut = !Self.seobeoEon.contains(eon)
        if !seobeoKkeut, var c = URLComponents(string: Self.moksoriJuso) {
            c.queryItems = (c.queryItems ?? []) + [URLQueryItem(name: "eon", value: eon), URLQueryItem(name: "t", value: String(t.prefix(800)))]
            var rq = URLRequest(url: c.url!); rq.timeoutInterval = 8
            let t0 = Date()
            URLSession.shared.dataTask(with: rq) { d, r, _ in
                let ok = (r as? HTTPURLResponse)?.statusCode == 200 && (d?.count ?? 0) > 100
                DispatchQueue.main.async {
                    seobeoSori = ok ? d : nil; seobeoKkeut = true
                    Girok.shared.namgi("moksori_seobeo", ["eon": eon, "ok": ok, "cho": Int(Date().timeIntervalSince(t0) * 10)])
                }
            }.resume()
        }
        func malhagi() {
            if let d = seobeoSori, let pl = try? AVAudioPlayer(data: d) {
                pl.delegate = self; pl.volume = 1.0
                oegukPlayer = pl; oegukIhu = ihu; oegukMalJung = true
                if pl.play() { return }
                oegukPlayer = nil; oegukMalJung = false
            }
            if !Self.ponMoksoriItda(eon) {
                SoriEngine.shared.kkokMal("지금은 그 나라 목소리를 받지 못해 소리로 읽어 드리지 못합니다. 인터넷 연결을 확인해 주십시오.")
                SeoryuBoyeogi.shared.beonhoBoyeo(BeonhoJul(jemok: Self.ireum(eon), gap: t))
                ihu(); return
            }
            let u = AVSpeechUtterance(string: t)
            u.voice = AVSpeechSynthesisVoice(language: Self.moksoriEon(eon))
            u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
            u.volume = 1.0
            oegukIhu = ihu
            oegukMalJung = true
            synth.speak(u)
        }
        var n = 0
        func gidarigi() {
            if (SoriEngine.shared.malhaneunJung || !seobeoKkeut) && Double(n) * 0.2 < 8 { n += 1; DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { gidarigi() }; return }
            malhagi()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + gidarim) { gidarigi() }
    }
    private var oegukPlayer: AVAudioPlayer?
    /// 2.516.11 (이사장님 12-28 0시 20분) 하던 일 멈추기 — 나오던 외국말 소리를 곧바로 멈춤
    func oegukGeuman() {
        oegukIhu = nil
        if let p = oegukPlayer { p.stop(); oegukPlayer = nil }
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        oegukMalJung = false
    }
    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully f: Bool) { oegukPlayer = nil; oegukKkeut() }
    func audioPlayerDecodeErrorDidOccur(_ p: AVAudioPlayer, error: Error?) { oegukPlayer = nil; oegukKkeut() }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { oegukKkeut() }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) { oegukKkeut() }
    private func oegukKkeut() {
        DispatchQueue.main.async {
            self.oegukMalJung = false; self.oegukKkeutT = Date()
            let f = self.oegukIhu; self.oegukIhu = nil; f?()
        }
    }

    // MARK: 통역

    private(set) var dolda = false
    private var sangdae = ""          // 상대가 쓰는 말(처음에 정하지 않으셨으면 들리는 대로)
    private var naegaYeolm = false
    private let jamgeum = NSLock()
    private var _sori: [Float] = []
    private var _rate: Double = 0
    private var _malsori = 0            // 말소리가 이어진 칸 수(0.1초쯤)
    private var _joyong = 0
    private var _damneun = false
    private var bonaeneunJung = false
    private var majimakMalT = Date()
    private var sigye: Timer?

    func sijak(_ mok: String, _ dap: @escaping (String, Bool) -> Void) {
        guard AVAudioSession.sharedInstance().recordPermission == .granted else { dap("마이크를 쓸 수 없습니다. 설정에서 길눈의 마이크를 켜 주십시오.", false); return }
        if !mok.isEmpty { sangdae = mok }
        if dolda { dap("통역 중입니다." + (sangdae.isEmpty ? "" : " 상대는 \(Self.ireum(sangdae))입니다."), false); return }
        NunGwanri.gamgi("tongyeok", georeumDo: true)   // 2.516.14 할일장 50
        dolda = true
        majimakMalT = Date()
        Girok.shared.namgi("tongyeok_sijak", ["mok": sangdae])
        MalDeutgi.nokeumJung = true
        MalDeutgi.shared.nokeumBatgi = { [weak self] b in self?.batgi(b) }
        naegaYeolm = false
        if !MalDeutgi.shared.dolgoItda { naegaYeolm = MalDeutgi.shared.maikManYeolgi() }
        dap("통역을 시작합니다. 폰을 상대와 이사장님 사이에 두십시오. 상대가 말하면 우리말로 옮기고, 이사장님이 우리말로 말씀하시면 " + (sangdae.isEmpty ? "상대의 말" : Self.ireum(sangdae)) + "로 옮겨 크게 말합니다. 길눈아 하고 부르지 않고 그냥 말씀하시면 됩니다. 마치시려면 통역 끝이라고 하십시오.", false)   // 2.516.17 부르지 않아도 됨을 알림
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.salpigi() }
    }

    func kkeut(_ kkadak: String) {
        guard dolda else { return }
        dolda = false
        sigye?.invalidate(); sigye = nil
        jamgeum.lock(); _damneun = false; _sori = []; jamgeum.unlock()
        MalDeutgi.shared.nokeumBatgi = nil
        MalDeutgi.nokeumJung = false
        if naegaYeolm && !Seoljeong.shared.haiGilnun { MalDeutgi.shared.meomchugi() }
        naegaYeolm = false
        Girok.shared.namgi("tongyeok_kkeut", ["kkadak": kkadak])
    }

    /// 2.516.17 (할일장 대클 29번, 이사장님 12-28 22시 41분 「그래」) 17시 49분~52분 러시아 말 통역 중 「길눈아」 하고 하신 말씀이
    ///   말로 하기에서는 버려지고 통역은 대화 중이라 담지 않아 어디로도 옮겨지지 않던 일 — 말로 하기가 들은 우리말을 받아 상대의 말로 옮겨 크게
    private var malroT = Date.distantPast
    func malroOmgigi(_ t: String, _ beon: Int = 0) {
        guard dolda else { return }
        let w = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !w.isEmpty else { return }
        if bonaeneunJung && beon < 20 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.malroOmgigi(t, beon + 1) }; return }
        malroT = Date(); majimakMalT = Date()
        jamgeum.lock(); _damneun = false; _sori = []; _malsori = 0; jamgeum.unlock()   // 같은 말이 소리로도 한 번 더 가지 않게
        let mok = sangdae.isEmpty ? "en" : sangdae
        Girok.shared.namgi("tongyeok_malro", ["geulja": w.count, "mok": mok])
        bonaeneunJung = true
        SoriEngine.shared.sori(.tongyeok)
        geul(w, mok: mok) { [weak self] r in
            guard let self else { return }
            self.bonaeneunJung = false
            guard self.dolda else { return }
            guard let r, !r.beon.isEmpty else { SoriEngine.shared.kkokMal("지금은 옮기지 못했습니다. 다시 말해 주십시오."); return }
            self.oegukMal(r.beon, mok, gidarim: 0) {}
        }
    }

    /// 길눈이 말하는 중이거나 막 끝난 때 — 이때 들린 소리는 담지 않음
    private var malHaneun: Bool { SoriEngine.shared.malhaneunJung || oegukMalJung || Date().timeIntervalSince(oegukKkeutT) < 1.5 || SoriEngine.shared.daehwaJung }

    private func batgi(_ buf: AVAudioPCMBuffer) {
        guard let ch = buf.floatChannelData, buf.frameLength > 0, buf.format.sampleRate > 0 else { return }
        let n = Int(buf.frameLength)
        var s: Float = 0
        for i in 0..<n { s += ch[0][i] * ch[0][i] }
        let rms = sqrt(s / Float(n))
        jamgeum.lock(); defer { jamgeum.unlock() }
        _rate = buf.format.sampleRate
        let keun = rms > 0.02
        if keun { _malsori += 1; _joyong = 0 } else { _joyong += 1 }
        if !_damneun && keun { _damneun = true; _sori = [] }
        if _damneun { _sori.append(contentsOf: UnsafeBufferPointer(start: ch[0], count: n)) }
        if !_damneun { _malsori = 0 }
    }

    private func salpigi() {
        guard dolda else { return }
        if malHaneun || bonaeneunJung {
            // 길눈이 말하는 동안 들린 것은 버림
            if malHaneun { jamgeum.lock(); _damneun = false; _sori = []; _malsori = 0; jamgeum.unlock() }
            majimakMalT = Date()
            return
        }
        if Date().timeIntervalSince(majimakMalT) > 180 { kkeut("joyong"); SoriEngine.shared.kkokMal("3분 동안 말이 없어 통역을 마칩니다."); return }
        jamgeum.lock()
        let r = _rate
        let gil = r > 0 ? Double(_sori.count) / r : 0
        // 말이 끝남: 0.9초쯤 조용하거나 20초가 넘음
        let kkeutna = _damneun && ((_joyong > 0 && silGil(r) >= 0.9) || gil > 20)
        var a: [Float] = []
        if kkeutna { a = _sori; _sori = []; _damneun = false }
        let malsori = _malsori
        if kkeutna { _malsori = 0 }
        jamgeum.unlock()
        guard kkeutna else { return }
        guard gil >= 0.6, malsori >= 3 else { return }   // 아주 짧은 소리(기침·문 소리)는 보내지 않음
        guard Date().timeIntervalSince(malroT) > 4 else { return }   // 2.516.17 말로 하기가 막 넘겨준 말과 같은 소리
        majimakMalT = Date()
        guard let wav = Self.wav16k(a, r) else { return }
        bonaeneunJung = true
        SoriEngine.shared.sori(.tongyeok)   // 2.516.11 통역에만 쓰는 한 음
        sori(wav, mok: "ko", eon: sangdae) { [weak self] g, why in
            guard let self else { return }
            self.bonaeneunJung = false
            guard self.dolda else { return }
            guard let g else {
                SoriEngine.shared.kkokMal(why == "hando" ? "지금은 통역 한도가 찼습니다. 잠시 뒤 다시 말해 주십시오." : "알아듣지 못했습니다. 다시 말해 주십시오.")
                return
            }
            if g.won.isEmpty { return }
            // 2.516.12 (12-28 8시 56분 기록) 「영어로 통역하자」 뒤 우리말 「왜 말을 안하니」를 재민이 eon=en 으로 돌려줘 통역이 우리말로 되읽은 일 —
            //   들은 말(won)이 한글이면 재민이 붙인 언어와 상관없이 이사장님 말로 봄
            let hangul = g.won.unicodeScalars.filter { (0xAC00...0xD7A3).contains($0.value) }.count
            let geulja = g.won.unicodeScalars.filter { CharacterSet.letters.contains($0) }.count
            let urimal = g.eon == "ko" || (geulja > 0 && hangul * 2 >= geulja)
            Girok.shared.namgi("tongyeok_hanmadi", ["eon": g.eon, "geulja": g.won.count, "urimal": urimal])
            if urimal {
                let z = MalSajeon.ttuk(g.won)
                if Self.kkeutMal(z) { self.kkeut("mal"); SoriEngine.shared.kkokMal("통역을 마칩니다."); return }   // 2.516.11 마치는 말 넓힘
                // 이사장님 말씀 — 상대의 말로 옮겨 크게
                let mok = self.sangdae.isEmpty ? "en" : self.sangdae
                self.bonaeneunJung = true
                self.geul(g.won, mok: mok) { r in
                    self.bonaeneunJung = false
                    guard self.dolda, let r, !r.beon.isEmpty else { return }
                    self.oegukMal(r.beon, mok, gidarim: 0) {}
                }
            } else {
                if let w = self.meariInga(g.won) { Girok.shared.namgi("tongyeok_meari", ["iyu": w, "eon": g.eon, "geulja": g.won.count]); return }
                if self.sangdae.isEmpty && !g.eon.isEmpty { self.sangdae = g.eon; SoriEngine.shared.kkokMal("상대는 \(g.eonIreum.isEmpty ? Self.ireum(g.eon) : g.eonIreum)로 말합니다.") }
                SoriEngine.shared.kkokMal(g.beon.isEmpty ? "알아듣지 못했습니다." : g.beon)
            }
        }
    }

    /// 끝에서부터 조용한 길이(초)
    private func silGil(_ r: Double) -> Double {
        guard r > 0, !_sori.isEmpty else { return 0 }
        let kan = Int(r * 0.05)
        var i = _sori.count, cho = 0.0
        while i - kan > 0 {
            var s: Float = 0
            for j in (i - kan)..<i { s += _sori[j] * _sori[j] }
            if sqrt(s / Float(kan)) > 0.02 { break }
            cho += 0.05; i -= kan
            if cho > 2 { break }
        }
        return cho
    }

    static func wav16k(_ a: [Float], _ r: Double) -> Data? {
        guard r > 0, a.count > 100 else { return nil }
        let mok = 16000.0
        let gil = Int(Double(a.count) * mok / r)
        var p = [Int16](repeating: 0, count: gil)
        for i in 0..<gil {
            let x = Double(i) * r / mok
            let j = Int(x), f = Float(x - Double(j))
            let v0 = a[min(j, a.count - 1)], v1 = a[min(j + 1, a.count - 1)]
            p[i] = Int16(max(-1, min(1, v0 + (v1 - v0) * f)) * 32767)
        }
        var d = Data()
        func u32(_ v: UInt32) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 4)) }
        func u16(_ v: UInt16) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 2)) }
        let bytes = UInt32(gil * 2)
        d.append("RIFF".data(using: .ascii)!); u32(36 + bytes); d.append("WAVEfmt ".data(using: .ascii)!)
        u32(16); u16(1); u16(1); u32(16000); u32(32000); u16(2); u16(16)
        d.append("data".data(using: .ascii)!); u32(bytes)
        p.withUnsafeBufferPointer { d.append(Data(buffer: $0)) }
        return d
    }
}
