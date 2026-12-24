// 큰 눈(장면 설명) — 길눈 2.515.0 빌드 11 (대클, 이사장님 승인 2026-12-24 13시 2분 「클의 추천에 의해 도입하는 것으로 한다」)
// 카메라 눈이 「모두 보기」로 떠 있을 때, 장면이 바뀌면 사진 한 장을 우리 서버(keunnun.php)를 거쳐 재민(구글 제미나이)에게 보내
// 무엇이 어디에 있는지와 사람의 인상착의를 시계 방향 우리말로 받아 알림. 폰 눈(글자·사람·지폐·물건 이름)은 그대로 빠른 일을 맡음.
//   - 장면이 바뀌었는지는 폰 안에서 장면 지문(Vision 특징)으로 가림 — 그대로 앉아 계시면 보내지 않음(요금)
//   - 폰이 움직이는 동안은 기다렸다가 멈추면 보냄, 가장 짧은 간격은 관리 화면 값(처음 4초)
//   - 「자세히 봐 줘」는 빠른 모델로 자세히, 「뭐가 보여」는 바로 한 장
//   - 큰 눈이 방금 말한 물건은 폰 눈의 물건 이름이 되풀이하지 않음
//   - 사진은 서버에 남기지 않음, 열쇠는 서버에만. 관리 화면에서 시험 폰에만 켜 둠
import Foundation
import AVFoundation
import Vision
import CoreImage
import ImageIO
import UIKit

final class KeunNun {
    static let shared = KeunNun()

    private let jul = DispatchQueue(label: "gilnun.keunnun", qos: .userInitiated)
    private let ci = CIContext(options: [.useSoftwareRenderer: false])
    private let url = URL(string: "https://lvd.ada.or.kr/jeom/keunnun.php")!
    // 아래는 jul 에서만
    private var bonaenJimun: VNFeaturePrintObservation?
    private var apJimun: VNFeaturePrintObservation?
    private var bonaenT = Date.distantPast
    private var boneneunJung = false
    private var yocheong: String?          // "jasehi" 자세히 봐 줘, "mureum" 뭐가 보여
    private var ijeonJul = ""               // 앞서 말한 장면(jul 사본)
    // 빌드 12 살핌 숫자(jul) — 15초마다 기록해 무엇에 막혔는지 앎(12-24 14시 35분 빌드 11에서 한 장도 보내지 않은 일)
    private var sal = ["jang": 0, "eodum": 0, "jimun_mot": 0, "umjik": 0, "geudaero": 0, "gan": 0, "jpg_mot": 0, "bonaem": 0, "bappeum": 0]
    private var salT = Date()
    private var majUmjik: Float = -1, majBakkwim: Float = -1
    // 아래는 메인에서만
    private(set) var kyeojim = false
    private(set) var majimakMal = ""
    private(set) var majimakT = Date.distantPast
    private var swim = false                // 열쇠 없음·협회가 쉬게 함 — 이번에 켠 동안은 다시 묻지 않음
    private var handoAllim = false

    /// 쓸 수 있나(관리 화면 스위치와 설정)
    var sseulSu: Bool { GineungPan.shared.kyeojim("keunnun") && Seoljeong.shared.keunNun && !swim }

    // MARK: 켜기·끄기 — BogiNun 이 모두 볼 때 켬

    func kyeogi() {
        guard !kyeojim, GineungPan.shared.kyeojim("keunnun"), Seoljeong.shared.keunNun else { return }
        kyeojim = true; swim = false; handoAllim = false
        jul.async { self.bonaenJimun = nil; self.apJimun = nil; self.bonaenT = .distantPast; self.yocheong = nil }
        Nun.shared.deul("keunnun", gan: 1, gakkai: false, jul: jul, jang: { [weak self] j in self?.jang(j) }) { ok in
            if !ok { self.kyeojim = false }
        }
        Girok.shared.namgi("keunnun", ["kyeogi": true])
    }

    func kkeugi() {
        Nun.shared.naga("keunnun")
        guard kyeojim else { return }
        kyeojim = false
        Girok.shared.namgi("keunnun", ["kkeugi": true])
    }

    /// 빌드 12 모드가 바뀌면 곧 한 장(길이동모드로 들어서면 진행 방향부터)
    func modeuBakkwim() { jul.async { self.bonaenT = .distantPast; self.bonaenJimun = nil } }

    /// 「자세히 봐 줘」 — 다음 장을 빠른 모델로 자세히
    func jasehi() { jul.async { self.yocheong = "jasehi" } }
    /// 「뭐가 보여」 — 바뀌지 않았어도 바로 한 장
    func mureum() { jul.async { if self.yocheong == nil { self.yocheong = "mureum" } } }

    // MARK: 장면 — jul

    private func salpimGirok() {
        guard Date().timeIntervalSince(salT) >= 15 else { return }
        var d: [String: Any] = sal
        d["salpim"] = true; d["umjik_maj"] = (Double(majUmjik) * 100).rounded() / 100; d["bakkwim_maj"] = (Double(majBakkwim) * 100).rounded() / 100
        d["angyeong"] = Nun.shared.bakkatIneun
        Girok.shared.namgi("keunnun", d)
        for k in sal.keys { sal[k] = 0 }
        salT = Date()
    }

    private func jang(_ j: NunJang) {
        sal["jang", default: 0] += 1
        defer { salpimGirok() }
        guard !boneneunJung else { sal["bappeum", default: 0] += 1; return }
        if let b = j.balgi, b < -3, yocheong == nil { sal["eodum", default: 0] += 1; return }   // 너무 어두우면(주머니 속) 보내지 않음
        let rq = VNGenerateImageFeaturePrintRequest()
        let h = VNImageRequestHandler(cvPixelBuffer: j.px, orientation: j.bang, options: [:])
        let jm: VNFeaturePrintObservation? = (try? h.perform([rq])) != nil ? rq.results?.first : nil
        if jm == nil { sal["jimun_mot", default: 0] += 1 }
        let ap = apJimun; if let jm { apJimun = jm }
        var umjik: Float = -1
        if let ap, let jm { try? ap.computeDistance(&umjik, to: jm) }
        var bakkwim: Float = 9
        if let bj = bonaenJimun, let jm { try? bj.computeDistance(&bakkwim, to: jm) }
        majUmjik = umjik; majBakkwim = bakkwim
        let gil = NunModeu.shared.gilIdong
        let gan = gil ? GineungPan.shared.gapEo("keunnun_gan_gil", 3) : GineungPan.shared.gapEo("keunnun_gan", 4)
        let yc = yocheong
        let now = Date()
        if yc == nil && gil {
            // 빌드 12 길이동모드 — 걷는 동안은 장면이 늘 바뀌니 간격마다 한 장(제자리에 서서 그대로면 쉼)
            if now.timeIntervalSince(bonaenT) < gan { sal["gan", default: 0] += 1; return }
            if bonaenJimun != nil && bakkwim <= 0.2 { sal["geudaero", default: 0] += 1; return }
        } else if yc == nil {
            if now.timeIntervalSince(bonaenT) < gan { sal["gan", default: 0] += 1; return }
            if jm == nil {
                // 장면 지문을 못 만드는 눈이면 20초마다 한 장(빌드 12)
                guard now.timeIntervalSince(bonaenT) >= 20 else { sal["geudaero", default: 0] += 1; return }
            } else {
                // 움직이는 중이면 멈출 때까지, 그대로면 보내지 않음 — 빌드 12 기준을 늦춤(0.35→0.5, 0.6→0.45), 처음 뜬 때는 바로
                if umjik >= 0.5 { sal["umjik", default: 0] += 1; return }
                if bonaenJimun != nil && bakkwim <= 0.45 { sal["geudaero", default: 0] += 1; return }
            }
        }
        yocheong = nil
        guard let jpg = jpeg(j) else { sal["jpg_mot", default: 0] += 1; return }
        sal["bonaem", default: 0] += 1
        boneneunJung = true; bonaenT = now; if let jm { bonaenJimun = jm }
        let jong = yc == "jasehi" ? "jasehi" : (gil && yc == nil ? "gil" : "gabyeoun")
        bonaegi(jpg, jong: jong, ijeon: yc == nil ? ijeonJul : "", angyeong: Nun.shared.bakkatIneun, bakkwim: bakkwim == 9 ? -1 : Double(bakkwim))
    }

    /// 긴 쪽 768점, 바로 세워 JPEG
    private func jpeg(_ j: NunJang) -> Data? {
        var im = CIImage(cvPixelBuffer: j.px).oriented(j.bang)
        let gin = max(im.extent.width, im.extent.height)
        if gin > 768 { let s = 768 / gin; im = im.transformed(by: CGAffineTransform(scaleX: s, y: s)) }
        return ci.jpegRepresentation(of: im, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.6])
    }

    private func bonaegi(_ jpg: Data, jong: String, ijeon: String, angyeong: Bool, bakkwim: Double) {
        let gyeong = "gn" + UUID().uuidString
        var b = Data()
        func kan(_ k: String, _ v: String) { b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".data(using: .utf8)!) }
        kan("dev", Girok.shared.dev); kan("jong", jong); kan("ijeon", ijeon); kan("angyeong", angyeong ? "1" : "0")
        b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"sajin\"; filename=\"j.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        b.append(jpg); b.append("\r\n--\(gyeong)--\r\n".data(using: .utf8)!)
        var r = URLRequest(url: url)
        r.httpMethod = "POST"; r.httpBody = b; r.timeoutInterval = 15
        r.setValue("multipart/form-data; boundary=\(gyeong)", forHTTPHeaderField: "Content-Type")
        let t0 = Date()
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            let ms = Int(Date().timeIntervalSince(t0) * 1000)
            DispatchQueue.main.async { self.badeum(o, jong: jong, ms: ms, kb: jpg.count / 1024, bakkwim: bakkwim) }
            self.jul.async { self.boneneunJung = false }
        }.resume()
    }

    // MARK: 대답 — 메인

    private func badeum(_ o: [String: Any], jong: String, ms: Int, kb: Int, bakkwim: Double) {
        let ok = o["ok"] as? Bool ?? false
        let mal = (o["mal"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let why = o["why"] as? String ?? (o.isEmpty ? "tongsin" : "")
        Girok.shared.namgi("keunnun", ["ok": ok, "jong": jong, "ms": ms, "kb": kb, "why": why, "geul": mal.count, "bakkwim": (bakkwim * 100).rounded() / 100])
        guard kyeojim, BogiNun.shared.kyeojim else { return }
        guard ok else {
            switch why {
            case "yeolsoe", "kkeojim": swim = true; kkeugi()                       // 준비되지 않았으면 이번에는 조용히 쉼
            case "hando": if !handoAllim { handoAllim = true; SoriEngine.shared.kkokMal(mal) }; swim = true; kkeugi()
            default: if jong == "jasehi" { SoriEngine.shared.kkokMal(mal.isEmpty ? "큰 눈이 지금 대답하지 못했습니다. 폰 눈은 그대로 봅니다." : mal) }
            }
            return
        }
        if jong != "jasehi", mal.hasPrefix("그대로입니다") { return }
        if jong == "gil" { SoriEngine.shared.bbareugeHagi(mal) }   // 빌드 12 길이동모드는 20퍼센트 빠르게
        majimakMal = mal; majimakT = Date()
        let jm = mal
        jul.async { self.ijeonJul = String(jm.prefix(300)) }
        NunMal.shared.deo(mal, .jangmyeon)
    }

    /// 폰 눈의 물건 이름이 큰 눈이 방금(12초 안) 말한 것에 다 들어 있으면 되풀이하지 않음
    func deureoIsseum(_ t: String) -> Bool {
        guard Date().timeIntervalSince(majimakT) < 12, !majimakMal.isEmpty else { return false }
        let mal = t.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        let l = mal.components(separatedBy: ", ").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return !l.isEmpty && l.allSatisfy { majimakMal.contains($0) }
    }
}
