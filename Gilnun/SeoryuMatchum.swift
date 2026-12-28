// 2.516.14 할일장 47·48 (이사장님 12-28 15시 41분·43분 「시각장애인이 직접 찍을 수 있도록 카메라를 비출 때 방향이 맞는지 안 맞는지 읽어 주면 좋겠는데」 「그래. 너무 좋겠다」)
//   서류 찍기 전에 맞추기 — 카드·신분증·종이 서류의 네 모서리를 폰 안에서 찾아(Vision 네모 찾기, 못 찾으면 글자 자리로) 소리로 이끌고,
//   다 맞으면 저절로 찍음. 찍은 뒤 글자를 읽어 흐리거나 잘렸으면 다시 맞춤. 바깥으로 보내는 것 없음(비용 없음).
import SwiftUI
import Vision
import CoreImage
import UIKit

final class SeoryuMatchum: ObservableObject {
    @Published private(set) var annaeMal = "카메라를 여는 중입니다."
    @Published private(set) var kkeunna = false

    private let jul = DispatchQueue(label: "gilnun.seoryu.matchum")
    private let ci = CIContext(options: [.useSoftwareRenderer: false])
    private var kkeut: ((UIImage?) -> Void)?
    private var kadeuKkeut: ((KadeuIlgi.Gyeol?) -> Void)?   // 2.516.14 할일장 53 카드 찍기 — 사진 없이 읽은 숫자만 돌려줌
    private var kadeu = false
    private var nm = "서류"
    // 아래는 jul 에서만
    private var bappeum = false
    private var matneunSu = 0
    private var ijeonJung: CGPoint?
    private var jjikneunJung = false
    private var dasiSu = 0
    private var sijakT = Date()
    // 아래는 메인에서만
    private var majimakMal = ""
    private var majimakMalT = Date.distantPast
    private var majimakTtingT = Date.distantPast

    /// 2.516.14 할일장 53 카드 찍기 — 맞추기는 서류와 같고, 찍는 순간 숫자만 읽어 돌려줌(사진은 만들지 않음)
    func sijakKadeu(_ ireum: String, _ k: @escaping (KadeuIlgi.Gyeol?) -> Void) {
        kadeu = true; kadeuKkeut = k
        sijak(ireum) { _ in }
    }

    func sijak(_ ireum: String, _ k: @escaping (UIImage?) -> Void) {
        nm = ireum; kkeut = k; sijakT = Date()
        if BogiNun.shared.kyeojim { BogiNun.shared.kkeugi(malHagi: false) }
        if kadeu {
            let dwi = ireum.contains("뒷면")
            SoriEngine.shared.kkokMal("\(ireum) 찍기입니다. " + (dwi ? "카드를 뒤집어 뒷면이 위로 오게 " : "카드를 앞면이 위로 오게 ") + "밝은 곳 탁자 위에 놓고, 폰을 카드 위 20센티쯤에서 화면이 위로 오게 나란히 들어 주십시오. 맞으면 저절로 찍고 숫자만 읽습니다. 사진은 남기지 않습니다.")
        } else {
            SoriEngine.shared.kkokMal("\(ireum) 찍기입니다. 서류를 밝은 곳 탁자 위에 놓고, 폰을 서류 위 30센티쯤에서 화면이 위로 오게 나란히 들어 주십시오. 맞으면 저절로 찍습니다.")
        }
        Girok.shared.namgi("seoryu_matchum", ["sijak": true])
        Nun.shared.deul("seoryu", gan: 0.25, gakkai: true, jul: jul, jang: { [weak self] j in self?.jang(j) }) { [weak self] ok in
            if !ok { self?.kkeutnaegi(nil, "카메라를 열지 못했습니다.") }
        }
    }

    /// 그냥 찍기 — 맞추지 않고 지금 장면으로
    func geunyangJjikgi() { jul.async { self.matneunSu = 99 } }

    func geumanduggi() { kkeutnaegi(nil, "찍기를 그만두었습니다.") }

    private func kkeutnaegi(_ im: UIImage?, _ mal: String?, gyeol: KadeuIlgi.Gyeol? = nil) {
        DispatchQueue.main.async {
            guard !self.kkeunna else { return }
            self.kkeunna = true
            Nun.shared.naga("seoryu")
            if let m = mal { SoriEngine.shared.kkokMal(m) }
            Girok.shared.namgi("seoryu_matchum", ["kkeut": im != nil || gyeol != nil, "cho": Int(Date().timeIntervalSince(self.sijakT)), "dasi": self.dasiSu, "kadeu": self.kadeu])
            if self.kadeu {
                // 숫자는 남기지 않고 찾았는지만
                if let g = gyeol { Girok.shared.namgi("kadeu_jjikgi", ["myeon": self.nm.contains("뒷면") ? "dwi" : "ap", "beonho": !g.beonho.isEmpty, "yuhyo": !g.yuhyo.isEmpty, "cvc": !g.cvc.isEmpty]) }
                self.kadeuKkeut?(gyeol); self.kadeuKkeut = nil; self.kkeut = nil
            } else { self.kkeut?(im); self.kkeut = nil }
        }
    }

    // MARK: 장면마다(jul)

    private struct Jari { let teul: CGRect; let nemo: Bool; let gidum: Double; let biseum: Double }

    private func jang(_ j: NunJang) {
        guard !jjikneunJung, !bappeum else { return }
        bappeum = true; defer { bappeum = false }
        let im = CIImage(cvPixelBuffer: j.px).oriented(j.bang)
        let hd = VNImageRequestHandler(ciImage: im, options: [:])
        let nq = VNDetectRectanglesRequest()
        nq.minimumAspectRatio = 0.45; nq.maximumAspectRatio = 1.0; nq.minimumSize = 0.15
        nq.quadratureTolerance = 25; nq.minimumConfidence = 0.6; nq.maximumObservations = 3
        let gq = VNRecognizeTextRequest(); gq.recognitionLevel = .fast; gq.usesLanguageCorrection = false
        try? hd.perform([nq, gq])
        // 사진 위가 0, 왼쪽이 0인 자리로 바꿈(Vision 은 아래가 0)
        func dwijip(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: 1 - r.maxY, width: r.width, height: r.height) }
        var jari: Jari?
        if let n = (nq.results ?? []).max(by: { $0.boundingBox.width * $0.boundingBox.height < $1.boundingBox.width * $1.boundingBox.height }) {
            // 기울기 — 윗변이 가로줄과 이루는 각(도), 0~90 을 0~45 로
            let dx = Double(n.topRight.x - n.topLeft.x), dy = Double(n.topRight.y - n.topLeft.y)
            var gak = abs(atan2(dy, dx) * 180 / .pi); if gak > 90 { gak = 180 - gak }; if gak > 45 { gak = 90 - gak }
            // 비스듬함 — 마주 보는 두 변 길이의 비(1이면 나란함)
            func gil(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(Double(a.x - b.x), Double(a.y - b.y)) }
            let wi = gil(n.topLeft, n.topRight), a = gil(n.bottomLeft, n.bottomRight)
            let jw = gil(n.topLeft, n.bottomLeft), u = gil(n.topRight, n.bottomRight)
            let bi = max(max(wi, a) / max(min(wi, a), 0.001), max(jw, u) / max(min(jw, u), 0.001))
            jari = Jari(teul: dwijip(n.boundingBox), nemo: true, gidum: gak, biseum: bi)
        } else {
            let jd = (gq.results ?? []).filter { ($0.topCandidates(1).first?.string.count ?? 0) >= 2 }
            if jd.count >= 2 {
                let u = jd.map { $0.boundingBox }.reduce(jd[0].boundingBox) { $0.union($1) }.insetBy(dx: -0.04, dy: -0.04)
                jari = Jari(teul: dwijip(u).intersection(CGRect(x: 0, y: 0, width: 1, height: 1)), nemo: false, gidum: 0, biseum: 1)
            }
        }
        let geulSu = (gq.results ?? []).reduce(0) { $0 + ($1.topCandidates(1).first?.string.count ?? 0) }
        let geul = (gq.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
        // 그냥 찍기
        if matneunSu >= 99 { jjikgi(im, geul, geulSu, geunyang: true); return }
        guard let jr = jari else {
            matneunSu = 0; ijeonJung = nil
            malHagi("서류가 잡히지 않습니다. 폰을 서류 위로 가져가 조금 떼어 들어 주십시오.", ting: 0)
            return
        }
        let t = jr.teul
        let jung = CGPoint(x: t.midX, y: t.midY)
        let ddx = jung.x - 0.5, ddy = jung.y - 0.5
        let neolbi = max(t.width, t.height)       // 서류가 사진에서 차지하는 긴 쪽 비율
        let gaeT = t.minX < 0.02 || t.minY < 0.02 || t.maxX > 0.98 || t.maxY > 0.98   // 가장자리에 닿음(잘림)
        var mal = ""
        if jr.gidum > 12 { mal = "서류가 비스듬히 돌아가 있습니다. 폰을 서류와 같은 방향으로 조금 돌려 주십시오." }
        else if abs(ddx) > 0.12 || abs(ddy) > 0.12 {
            let jjok = abs(ddx) >= abs(ddy) ? (ddx > 0 ? "3시" : "9시") : (ddy > 0 ? "6시" : "12시")
            mal = "서류가 \(jjok) 쪽으로 치우쳤습니다. 폰을 \(jjok) 쪽으로 조금 옮기십시오."
        }
        else if gaeT || neolbi > 0.95 { mal = "너무 가깝습니다. 폰을 조금 떼십시오." }
        else if neolbi < (jr.nemo ? 0.55 : 0.45) { mal = "조금 더 가까이 대십시오." }
        else if jr.biseum > 1.25 { mal = "폰이 기울었습니다. 폰을 서류와 나란히 눕혀 주십시오." }
        // 얼마나 맞았나(0~1) — 띵 소리 빠르기
        let eogin = min(1, max(abs(ddx), abs(ddy)) * 3 + max(0, 0.6 - neolbi) * 1.5 + min(jr.gidum, 30) / 60)
        let matgi = 1 - eogin
        if !mal.isEmpty { matneunSu = 0; ijeonJung = nil; malHagi(mal, ting: matgi); return }
        // 다 맞음 — 흔들리지 않고 세 장(0.75초)쯤 그대로면 찍음
        if let p = ijeonJung, hypot(p.x - jung.x, p.y - jung.y) < 0.03 { matneunSu += 1 } else { matneunSu = 1 }
        ijeonJung = jung
        if matneunSu == 1 { malHagi("맞았습니다. 그대로 계십시오.", ting: 1, gangje: true) } else { malHagi("", ting: 1) }
        if matneunSu >= 3 { jjikgi(im, geul, geulSu, geunyang: false) }
    }

    private func jjikgi(_ im: CIImage, _ geul: String, _ geulSu: Int, geunyang: Bool) {
        if kadeu { kadeuJjikgi(im, geunyang: geunyang); return }
        // 글자가 너무 적으면 흐리거나 잘린 것 — 세 번까지 다시 맞춤(그냥 찍기는 바로)
        if !geunyang && geulSu < 6 && dasiSu < 3 {
            dasiSu += 1; matneunSu = 0
            malHagi("글자가 흐립니다. 조금만 더 그대로 계시거나 밝은 곳으로 옮겨 주십시오.", ting: 0, gangje: true)
            return
        }
        jjikneunJung = true
        guard let cg = ci.createCGImage(im, from: im.extent) else { jjikneunJung = false; return }
        let ui = UIImage(cgImage: cg)
        let g = geul.replacingOccurrences(of: " ", with: "")
        var boim = ""
        if g.contains("복지") || g.contains("장애인") { boim = "복지카드로 보입니다. " }
        else if g.contains("주민등록") { boim = "주민등록증으로 보입니다. " }
        else if g.contains("운전면허") || g.contains("자동차운전") { boim = "운전면허증으로 보입니다. " }
        DispatchQueue.main.async { SoriEngine.shared.sori(.dochak) }
        kkeutnaegi(ui, "찍었습니다. " + boim + (geulSu < 6 ? "글자가 잘 읽히지 않았습니다. 필요하시면 다시 찍어 주십시오." : ""))
    }

    /// 2.516.14 할일장 53 카드 — 찍는 순간 꼼꼼히 읽고, 숫자가 하나도 안 읽히면 다섯 번까지 다시(그냥 찍기는 한 번)
    private func kadeuJjikgi(_ im: CIImage, geunyang: Bool) {
        jjikneunJung = true
        let g = KadeuIlgi.ilgi(im)
        if g.binna && !geunyang && dasiSu < 5 {
            dasiSu += 1; matneunSu = 0; ijeonJung = nil; jjikneunJung = false
            malHagi("카드 숫자가 잘 읽히지 않습니다. 그대로 계시거나 밝은 곳으로 옮겨 주십시오.", ting: 0, gangje: true)
            return
        }
        DispatchQueue.main.async { SoriEngine.shared.sori(.dochak) }
        kkeutnaegi(nil, g.binna ? "숫자를 읽지 못했습니다." : "찍었습니다.", gyeol: g)
    }

    /// 이끄는 말 — 바뀌었을 때나 같은 말은 3초에 한 번. ting 0이면 소리 없음, 0~1이면 맞을수록 빠른 띵
    private func malHagi(_ t0: String, ting: Double, gangje: Bool = false) {
        let t = kadeu ? t0.replacingOccurrences(of: "서류", with: "카드") : t0
        DispatchQueue.main.async {
            guard !self.kkeunna else { return }
            let now = Date()
            if !t.isEmpty, gangje || t != self.majimakMal || now.timeIntervalSince(self.majimakMalT) > 3 {
                self.majimakMal = t; self.majimakMalT = now; self.annaeMal = t
                SoriEngine.shared.mal(t, .annae)
                Girok.shared.namgi("seoryu_matchum_mal", ["mal": String(t.prefix(20))])
            }
            if ting > 0, !SoriEngine.shared.malhaneunJung {
                let gan = 1.2 - 0.9 * min(1, ting)
                if now.timeIntervalSince(self.majimakTtingT) >= gan { self.majimakTtingT = now; SoriEngine.shared.sori(.jeomOk) }
            }
        }
    }
}

/// 서류 찍기 화면 — 맞추는 말을 크게 보이고, 그냥 찍기와 그만두기 단추
struct SeoryuJjikgiView: View {
    let ireum: String
    let kkeut: (UIImage?) -> Void
    var kadeuKkeut: ((KadeuIlgi.Gyeol?) -> Void)? = nil   // 2.516.14 할일장 53 카드 찍기
    @StateObject private var m = SeoryuMatchum()

    var body: some View {
        VStack(spacing: 24) {
            Text("\(ireum) 찍기").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
            Text(m.annaeMal).font(.title.weight(.semibold)).multilineTextAlignment(.center)
                .padding().frame(maxWidth: .infinity).background(Color.yellow).foregroundColor(.black)
            Button("맞추지 않고 그냥 찍기") { m.geunyangJjikgi() }.buttonStyle(KeunDanchu())
            Button("찍기 그만두기") { m.geumanduggi() }.buttonStyle(KeunDanchu())
            Spacer()
        }
        .padding()
        .onAppear { if let kk = kadeuKkeut { m.sijakKadeu(ireum, kk) } else { m.sijak(ireum, kkeut) } }
        .onDisappear { if !m.kkeunna { m.geumanduggi() } }
    }
}
