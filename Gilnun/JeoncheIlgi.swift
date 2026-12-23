// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 전체 읽기 — 천천히 훑으시는 동안 보인 글을 모아(GeulMoa) 처음부터 끝까지 한 번에 읽음
//   메타 안경이면 흐르는 장면보다 또렷한 사진을 3초마다 찍어 함께 씀. 글과 사진은 폰 안에서만 쓰고 담지 않음.
import SwiftUI
import Vision
import UIKit

final class JeoncheIlgi: ObservableObject {
    static let shared = JeoncheIlgi()
    @Published private(set) var moeuneun = false
    /// 카메라 눈이 꺼져 있을 때 시키셨으면 켜진 뒤 시작(20초 안에 켜졌을 때만)
    private var yeyakT = Date.distantPast
    var yeyak: Bool {
        get { Date().timeIntervalSince(yeyakT) < 20 }
        set { yeyakT = newValue ? Date() : .distantPast }
    }
    private let jul = DispatchQueue(label: "gilnun.jeonche")
    private var moa = GeulMoa()
    private var sijakT = Date(), saeT = Date(), soriT = Date.distantPast, gyeonuT = Date.distantPast, sajinT = Date.distantPast
    private var sigye: Timer?
    private var ilgiT: Date?
    private var namEun: [String] = []

    /// 모으거나 읽는 동안에는 사람·물건 말이 끼어들지 않게(위험 경고는 그대로)
    var jongyong: Bool {
        if moeuneun { return true }
        guard let t = ilgiT else { return false }
        if Date().timeIntervalSince(t) < 1 || SoriEngine.shared.malhaneunJung { return true }
        ilgiT = nil
        return false
    }

    func sijak() {
        yeyak = false
        guard BogiNun.shared.kyeojim, !moeuneun else { return }
        moa = GeulMoa(); namEun = []; ilgiT = nil
        sijakT = Date(); saeT = Date(); sajinT = Date()
        moeuneun = true
        NunMal.shared.biugi()
        SoriEngine.shared.kkokMal("전체 읽기입니다. 글 위를 12시 쪽에서 6시 쪽으로 천천히 훑어 주십시오. 새 글을 볼 때마다 소리가 납니다. 새 글이 없으면 모아서 읽어 드립니다.")
        Girok.shared.namgi("jeonche_ilgi", ["sijak": true])
        Nun.shared.deul("jeonche", gan: 0.8, jul: jul, jang: { [weak self] j in
            let (l, c) = JeoncheIlgi.ilgi(VNImageRequestHandler(cvPixelBuffer: j.px, orientation: j.bang, options: [:]))
            DispatchQueue.main.async { self?.batgi(l, c, 1) }
        }) { ok in if !ok { self.kkeugi(); SoriEngine.shared.kkokMal("카메라를 열지 못했습니다.") } }
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.boda() }
    }

    /// 메타 안경이 찍은 또렷한 사진
    func sajinBatgi(_ d: Data) {
        jul.async {
            guard let im = UIImage(data: d), let cg = im.cgImage else { return }
            let (l, c) = JeoncheIlgi.ilgi(VNImageRequestHandler(cgImage: cg, orientation: JeoncheIlgi.bang(im.imageOrientation), options: [:]))
            Girok.shared.namgi("jeonche_sajin", ["w": cg.width, "h": cg.height, "jul": l.count])
            DispatchQueue.main.async { self.batgi(l, c, 2) }
        }
    }

    private func batgi(_ l: [String], _ jallim: String?, _ muge: Int) {
        guard moeuneun else { return }
        let now = Date()
        if moa.deo(l, muge: muge) > 0 {
            saeT = now
            if now.timeIntervalSince(soriT) > 1 { soriT = now; SoriEngine.shared.sori(.hwaksin) }
        }
        if let j = jallim, now.timeIntervalSince(gyeonuT) > 5, !SoriEngine.shared.malhaneunJung {
            gyeonuT = now
            SoriEngine.shared.kkokMal("\(j)에 글이 더 있습니다.")
        }
    }

    private func boda() {
        guard moeuneun else { sigye?.invalidate(); sigye = nil; return }
        let now = Date()
        #if META_ANGYEONG
        if now.timeIntervalSince(sajinT) > 3 { sajinT = now; Task { @MainActor in MetaNun.shared.sajinJjikgi() } }
        #endif
        if now.timeIntervalSince(sijakT) > 120 { kkeutnaegi(); return }
        guard now.timeIntervalSince(sijakT) > 12, !SoriEngine.shared.malhaneunJung else { return }
        if moa.su > 0 { if now.timeIntervalSince(saeT) > 6 { kkeutnaegi() } }
        else if now.timeIntervalSince(sijakT) > 30 { kkeutnaegi() }
    }

    /// 모으기를 마치고 읽음 — 새 글이 6초 없을 때, 단추를 다시 누르실 때, 「다 봤어」·「읽어 줘」
    func kkeutnaegi() {
        guard moeuneun else { return }
        kkeugi()
        let l = moa.gyeolgwa()
        Girok.shared.namgi("jeonche_ilgi", ["jul": l.count, "cho": Int(Date().timeIntervalSince(sijakT))])
        guard !l.isEmpty else { SoriEngine.shared.kkokMal("읽을 글자를 찾지 못했습니다. 글에서 두 뼘쯤 떼고 밝은 곳에서 다시 해 주십시오."); return }
        namEun = JeoncheIlgi.nanugi(l)
        daeum("모두 \(l.count)줄입니다. ")
    }

    /// 「나머지 읽어 줘」 — 긴 글의 다음 토막
    func daeum(_ ap: String = "") {
        guard !namEun.isEmpty else { SoriEngine.shared.kkokMal("남은 글이 없습니다."); return }
        let t = namEun.removeFirst()
        ilgiT = Date()
        BogiNun.shared.bangeum(t)
        SoriEngine.shared.kkokMal(ap + t + (namEun.isEmpty ? " 끝까지 읽었습니다." : " 글이 더 있습니다. 나머지 읽어 줘라고 하십시오."))
    }

    func kkeugi() {
        guard moeuneun else { return }
        moeuneun = false
        sigye?.invalidate(); sigye = nil
        Nun.shared.naga("jeonche")
    }

    private static func bang(_ o: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch o {
        case .down, .downMirrored: return .down
        case .left, .leftMirrored: return .left
        case .right, .rightMirrored: return .right
        default: return .up
        }
    }

    /// 한 번에 2천 글자쯤씩
    static func nanugi(_ l: [String]) -> [String] {
        var out: [String] = [], t = ""
        for x in l { if t.count + x.count > 2000, !t.isEmpty { out.append(t); t = "" }; t += x + ". " }
        if !t.isEmpty { out.append(t) }
        return out
    }

    static func ilgi(_ h: VNImageRequestHandler) -> ([String], String?) {
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages = ["ko-KR", "en-US"]
        r.usesLanguageCorrection = true
        try? h.perform([r])
        var k: [GeulMoa.Kan] = []
        var jallim: String?
        for x in r.results ?? [] {
            guard let c = x.topCandidates(1).first, c.confidence >= 0.4 else { continue }
            let t = c.string.trimmingCharacters(in: .whitespacesAndNewlines), b = x.boundingBox
            guard t.count >= 2 else { continue }
            if b.minX < 0.015 { jallim = "9시 쪽" } else if b.maxX > 0.985 { jallim = "3시 쪽" }
            k.append(GeulMoa.Kan(mal: t, x0: Double(b.minX), y0: Double(1 - b.maxY), x1: Double(b.maxX), y1: Double(1 - b.minY)))
        }
        return (GeulMoa.charye(k).map { $0.mal }, jallim)
    }

    /// 말 — z 는 띄어쓰기를 뺀 말
    static func mal(_ z: String) -> Bool {
        z.count <= 16 && (["전체읽", "전체를읽", "전체다읽", "전체내용", "책자읽", "책자를읽", "책자전체"].contains { z.contains($0) }
            || (BogiNun.shared.kyeojim && ["모두읽", "다읽어", "끝까지읽"].contains { z.contains($0) }))
            && !["메일", "뉴스", "기사", "문자", "공지", "일정", "소식"].contains { z.contains($0) }
    }
}
