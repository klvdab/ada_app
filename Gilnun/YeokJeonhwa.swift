// 2.502.0 (261206, 이사장님 승인 2026-12-06 「1」) 역무원·공항·여객선터미널에 전화
// 까닭: 길눈 묻고 답하기 4번(12월 6일 9시 18분, 아이폰 2.501.0) 「역무원에게 전화 걸기가 안 됩니다」 —
//   길눈에 그 기능이 처음부터 없어 「역무원」을 가실 곳 이름으로 찾았음.
// 자료: 앱 안 yeok_jeonhwa.json(지하에서 통신이 끊겨도 쓰게 앱에 담음)
//   y: 철도역 1,099곳 [역 이름, 노선, 운영기관, 전화, 갈래, 위도, 경도] — 국가철도공단 철도데이터포털 표준데이터 역사정보(2026-06-30)
//      갈래 yeok(역 사무실로 바로) · gongyong(몇 역이 함께 쓰는 번호) · daepyo(운영기관 대표번호·고객센터, 코레일은 역 번호 비공개) · eopseum(번호 없음, 우이신설선)
//   g: 공항 — 인천국제공항 1577-2600, 인천공항 장애인 안심여행센터 032-741-2082, 한국공항공사 14개 공항 1661-2626
//   b: 여객선터미널 19곳 — 지방해양수산청·항만공사·관광정보, 없는 곳은 가보고싶은섬 02-6096-2266
// 걸기 전에 늘 「○○에 전화할까요?」를 여쭙고(콜 걸기와 같은 물음), 역 사무실인지 고객센터인지 먼저 말씀드림.
import Foundation
import UIKit

final class YeokJeonhwa {
    static let shared = YeokJeonhwa()

    struct Yeok { let ireum: String; let seon: String; let gigwan: String; let jeonhwa: String; let galrae: String; let lat: Double; let lon: Double
        /// 괄호 앞 이름(양재(서초구청) → 양재)
        var bon: String { ireum.components(separatedBy: "(").first?.trimmingCharacters(in: .whitespaces) ?? ireum }
    }
    struct Got { let ireum: String; let jeonhwa: String; let jeonhwa2: String; let sigan: String; let galrae: String; let bigo: String; let byeolching: [String] }

    private(set) var yeokDeul: [Yeok] = []
    private(set) var gonghang: [Got] = []
    private(set) var bae: [Got] = []
    private(set) var gijun = ""

    /// 이 표시가 붙은 번호는 차 부르기가 아니라 여기서 겁니다
    static let pyosi = "yeokjeonhwa|"

    init() { ilgi() }

    private func ilgi() {
        guard let u = Bundle.main.url(forResource: "yeok_jeonhwa", withExtension: "json"),
              let d = try? Data(contentsOf: u),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return }
        gijun = o["gijun"] as? String ?? ""
        for r in (o["y"] as? [[Any]] ?? []) where r.count >= 7 {
            yeokDeul.append(Yeok(ireum: r[0] as? String ?? "", seon: r[1] as? String ?? "", gigwan: r[2] as? String ?? "",
                                 jeonhwa: r[3] as? String ?? "", galrae: r[4] as? String ?? "",
                                 lat: (r[5] as? NSNumber)?.doubleValue ?? 0, lon: (r[6] as? NSNumber)?.doubleValue ?? 0))
        }
        func got(_ x: [String: Any]) -> Got {
            Got(ireum: x["i"] as? String ?? "", jeonhwa: x["t"] as? String ?? "", jeonhwa2: x["t2"] as? String ?? "",
                sigan: x["s"] as? String ?? "", galrae: x["k"] as? String ?? "", bigo: x["b"] as? String ?? "", byeolching: x["a"] as? [String] ?? [])
        }
        gonghang = (o["g"] as? [[String: Any]] ?? []).map(got)
        bae = (o["b"] as? [[String: Any]] ?? []).map(got)
    }

    // MARK: 말 알아듣기

    /// 역무원·역·공항·터미널에 전화하라는 말인가(콜 이야기는 차 부르기로)
    static func malInga(_ z: String) -> Bool {
        let t = z.replacingOccurrences(of: " ", with: "")
        guard !t.contains("콜"), !t.contains("택시") else { return false }
        let bureum = ["전화", "걸어", "걸자", "걸까", "연결", "통화", "불러", "부르"].contains { t.contains($0) }
        guard bureum else { return false }
        let got = ["역무원", "역무실", "역사무실", "역직원", "역에", "역으로", "역에다", "역안내",
                   "안내데스크", "안내센터", "공항에", "공항으로", "공항안내", "공항고객센터", "안심여행센터",
                   "터미널에", "터미널로", "여객선", "선착장", "가보고싶은섬"]
        return got.contains { t.contains($0) }
    }

    enum Gyeolgwa {
        case geolgi(KolBeonho, String)   // 걸 번호와 여쭐 말
        case malman(String)              // 걸 번호가 없어 말씀만
    }

    /// 말과 지금 자리로 걸 곳을 고름 — 말에 이름이 있으면 그곳, 없으면 가까운 역(600미터 안)
    func chatgi(_ z: String, _ w: (Double, Double)?) -> Gyeolgwa {
        let t = z.replacingOccurrences(of: " ", with: "")
        if t.contains("공항") || t.contains("안심여행센터") { return gonghangChatgi(t) }
        if t.contains("터미널") || t.contains("여객선") || t.contains("선착장") || t.contains("가보고싶은섬") || t.contains("배타는") {
            return baeChatgi(t)
        }
        if let y = ireumYeok(t, w) { return yeokGyeolgwa(y, gakkai: false) }
        guard let w = w else {
            return .malman("지금 자리를 알 수 없어 가까운 역을 찾지 못했습니다. 약수역 역무실에 전화해 줘처럼 역 이름을 함께 말씀해 주십시오.")
        }
        guard let g = gakkaunYeok(w.0, w.1), g.1 <= 600 else {
            return .malman("600미터 안에 역이 없습니다. 약수역 역무실에 전화해 줘처럼 역 이름을 함께 말씀해 주십시오.")
        }
        return yeokGyeolgwa(g.0, gakkai: true)
    }

    /// 말에 든 역 이름(가장 긴 이름) — 같은 이름이 여러 노선이면 가까운 쪽, 역 사무실 번호가 있는 쪽
    private func ireumYeok(_ t: String, _ w: (Double, Double)?) -> Yeok? {
        var choe: [Yeok] = []
        var gil = 0
        for y in yeokDeul {
            let b = y.bon.replacingOccurrences(of: " ", with: "")
            guard b.count >= 1, t.contains(b + "역") else { continue }
            if b.count > gil { gil = b.count; choe = [y] } else if b.count == gil { choe.append(y) }
        }
        guard !choe.isEmpty else { return nil }
        if let h = hoseon(t), let y = choe.first(where: { $0.seon.contains(h) }) { return y }
        if let w = w {
            return choe.min { WichiEngine.geori(w.0, w.1, $0.lat, $0.lon) < WichiEngine.geori(w.0, w.1, $1.lat, $1.lon) }
        }
        return choe.first { $0.galrae == "yeok" } ?? choe.first
    }

    /// 「6호선」처럼 노선을 말씀하셨으면
    private func hoseon(_ t: String) -> String? {
        for n in 1...9 where t.contains("\(n)호선") { return "\(n)호선" }
        return nil
    }

    func gakkaunYeok(_ lat: Double, _ lon: Double) -> (Yeok, Double)? {
        var choe: (Yeok, Double)?
        for y in yeokDeul {
            let m = WichiEngine.geori(lat, lon, y.lat, y.lon)
            if choe == nil || m < choe!.1 { choe = (y, m) }
        }
        return choe
    }

    private func yeokGyeolgwa(_ y: Yeok, gakkai: Bool) -> Gyeolgwa {
        let ireum = y.bon + "역"
        let seon = y.seon.isEmpty ? "" : " " + y.seon
        let apmal = gakkai ? "가장 가까운 역은 \(ireum)\(seon)입니다. " : ""
        if y.galrae == "eopseum" || y.jeonhwa.isEmpty {
            return .malman(apmal + "\(ireum)은 공개된 전화번호가 없습니다. 개찰구 옆 호출 단추나 승강장의 비상전화로 역 직원을 부르실 수 있습니다. 급하시면 도와줘라고 말씀하시면 보아드림 서비스로 현장영상해설사에게 요청합니다.")
        }
        switch y.galrae {
        case "daepyo":
            let k = KolBeonho(ireum: "\(y.gigwan) 고객센터", jeonhwa: y.jeonhwa, bigo: YeokJeonhwa.pyosi + ireum + seon)
            let gm = y.gigwan == "한국철도공사" ? "코레일은 역마다 전화번호를 공개하지 않아 " : "이 역은 역 사무실 번호가 따로 없어 "
            return .geolgi(k, apmal + gm + "\(y.gigwan) 고객센터로 겁니다. 고객센터에 \(ireum)에 있다고 말씀하시면 역으로 이어 줍니다. 전화할까요?")
        case "gongyong":
            let k = KolBeonho(ireum: "\(ireum) 역무실", jeonhwa: y.jeonhwa, bigo: YeokJeonhwa.pyosi + ireum + seon)
            return .geolgi(k, apmal + "\(ireum)\(seon) 역무실에 전화할까요? 이웃 역과 함께 쓰는 번호입니다.")
        default:
            let k = KolBeonho(ireum: "\(ireum) 역무실", jeonhwa: y.jeonhwa, bigo: YeokJeonhwa.pyosi + ireum + seon)
            return .geolgi(k, apmal + "\(ireum)\(seon) 역무실에 전화할까요?")
        }
    }

    static let kacGonghang = ["김포", "김해", "제주", "청주", "대구", "광주", "무안", "양양", "여수", "울산", "포항", "사천", "원주", "군산"]

    private func gonghangChatgi(_ t: String) -> Gyeolgwa {
        let incheon = t.contains("인천") || t.contains("안심여행센터")
        if incheon {
            let doum = t.contains("장애인") || t.contains("안심") || t.contains("도움") || t.contains("휠체어") || t.contains("교통약자")
            if doum, let g = gonghang.first(where: { $0.galrae == "doum" }) { return gotGyeolgwa(g, ireum: "인천국제공항 장애인 안심여행센터", deotmal: " 복지카드가 있으시면 출발 3시간 전까지 예약해 체크인부터 출국까지 도움을 받으실 수 있습니다. 지금은 제1여객터미널 출국만 됩니다.") }
            if let g = gonghang.first(where: { $0.ireum == "인천국제공항" }) { return gotGyeolgwa(g, ireum: "인천국제공항", deotmal: " 장애인 도움이 필요하시면 인천공항 안심여행센터에 전화해 줘라고 말씀하십시오.") }
        }
        if let n = YeokJeonhwa.kacGonghang.first(where: { t.contains($0) }), let g = gonghang.first(where: { $0.ireum.hasPrefix("한국공항공사") }) {
            return gotGyeolgwa(g, ireum: "한국공항공사 고객센터", deotmal: " \(n)공항은 한국공항공사 고객센터가 함께 받습니다.")
        }
        return .malman("어느 공항인지 말씀해 주십시오. 김포공항에 전화해 줘, 인천공항 안심여행센터에 전화해 줘처럼 말씀하시면 됩니다.")
    }

    private func baeChatgi(_ t: String) -> Gyeolgwa {
        var choe: Got?
        var gil = 0
        for b in bae {
            for a in b.byeolching where t.contains(a.replacingOccurrences(of: " ", with: "")) && a.count > gil { choe = b; gil = a.count }
        }
        if let b = choe {
            let deot = b.ireum.hasPrefix("부산항연안") ? " 부산항만공사 누리집에는 연안여객선 운항이 잠정 중단되었다고 적혀 있습니다." : ""
            return gotGyeolgwa(b, ireum: b.ireum, deotmal: deot)
        }
        if let g = bae.first(where: { $0.ireum.hasPrefix("가보고싶은섬") }) {
            return gotGyeolgwa(g, ireum: "가보고싶은섬 여객선 안내", deotmal: " 그 터미널은 길눈에 번호가 없어 전국 여객선 예매를 맡은 한국해운조합 가보고싶은섬으로 겁니다.")
        }
        return .malman("그 터미널 번호는 길눈에 없습니다.")
    }

    /// 받는 시간이 지났으면 먼저 말씀드림
    private func gotGyeolgwa(_ g: Got, ireum: String, deotmal: String) -> Gyeolgwa {
        let k = KolBeonho(ireum: ireum, jeonhwa: g.jeonhwa, bigo: YeokJeonhwa.pyosi + ireum)
        var sigan = ""
        if let ab = YeokJeonhwa.siganPulgi(g.sigan) {
            let c = Calendar.current
            let m = c.component(.hour, from: Date()) * 60 + c.component(.minute, from: Date())
            if m < ab.0 || m >= ab.1 {
                sigan = " 다만 받는 시간이 \(YeokJeonhwa.sigakMal(ab.0))부터 \(YeokJeonhwa.sigakMal(ab.1))까지라서 지금은 받지 않을 수 있습니다."
            }
        }
        return .geolgi(k, "\(ireum)에 전화할까요?" + deotmal + sigan)
    }

    /// "07:00~22:00" → (420, 1320)
    static func siganPulgi(_ s: String) -> (Int, Int)? {
        let p = s.components(separatedBy: "~")
        guard p.count == 2 else { return nil }
        func bun(_ x: String) -> Int? {
            let q = x.trimmingCharacters(in: .whitespaces).components(separatedBy: ":")
            guard q.count == 2, let h = Int(q[0]), let m = Int(q[1]) else { return nil }
            return h * 60 + m
        }
        guard let a = bun(p[0]), let b = bun(p[1]) else { return nil }
        return (a, b)
    }

    static func sigakMal(_ m: Int) -> String {
        let h = m / 60, n = m % 60
        let ap = h < 12 ? "오전" : "오후"
        let hh = h == 0 ? 12 : (h > 12 ? h - 12 : h)
        return n == 0 ? "\(ap) \(hh)시" : "\(ap) \(hh)시 \(n)분"
    }

    // MARK: 걸기

    static func geolgiInga(_ k: KolBeonho) -> Bool { k.bigo.hasPrefix(pyosi) }

    /// 「네」 뒤에 — 무엇을 말할지 들려 드린 뒤 한 번만 겁니다(차 부르기와 같은 방식)
    func geolgi(_ k: KolBeonho, dap: ((String, Bool) -> Void)?) {
        // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 걸지 않음
        guard GineungPan.shared.kyeojim("yeokmuwon") else { if let dap { dap(GineungPan.kkeojinMal("yeokmuwon"), false) } else { GineungPan.shared.doena("yeokmuwon") }; return }
        let got = String(k.bigo.dropFirst(YeokJeonhwa.pyosi.count))
        Girok.shared.namgi("yeok_jeonhwa_georeum", ["ireum": k.ireum, "got": got])
        ChaBureugi.shared.geoneunPyosi(180)   // 통화 확인 창을 읽는 보이스오버 소리를 명령으로 듣지 않게
        let hal = got.isEmpty ? "" : "연결되면 이렇게 말씀하시면 됩니다. 시각장애인입니다. 지금 \(got)에 있는데 도움이 필요합니다. "
        let t = "\(k.ireum)에 겁니다. " + hal + "아이폰이 통화 확인 창을 띄우면 통화를 두 번 두드려 주십시오."
        guard let u = URL(string: "tel:" + k.jeonhwa.replacingOccurrences(of: "-", with: "")) else { return }
        if let dap = dap { dap(t, false) } else { SoriEngine.shared.mal(t) }
        var yeollim = false
        let yeolgi = {
            guard !yeollim else { return }
            yeollim = true
            ChaBureugi.shared.geoneunPyosi(60)
            Girok.shared.namgi("yeok_jeonhwa_tel", ["ireum": k.ireum])
            UIApplication.shared.open(u)
        }
        SoriEngine.shared.kkeutnamyeon { DispatchQueue.main.async(execute: yeolgi) }
        DispatchQueue.main.asyncAfter(deadline: .now() + min(60, 6 + Double(t.count) * 0.13)) { yeolgi() }
    }
}
