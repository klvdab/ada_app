// 2.516.12 (261228, 이사장님 12-28 10시 41분 「커서나 마우스 즉 집중할 수 있는 곳을 따라다니면 읽어 주는 기능이 꼭 필요해」) 커서 따라 읽기
//   모니터 앞에 폰을 세워 두거나 안경을 쓰고 보실 때, 화면 전체를 읽지 않고 움직이는 곳(깜박이는 글자 커서·마우스 화살표·옮겨 간 선택 칸)만 따라가 그 줄을 읽음.
//   찾는 법: 앞 장면과 지금 장면을 아주 작게 줄여 견주고, 조금만 바뀐 작은 자리를 커서 자리로 봄. 장면이 크게 바뀌면(폰·고개가 움직임, 화면이 넘어감) 멈출 때까지 기다림.
//   읽는 법: 폰 안의 글자 읽기(Vision)로 화면 글을 줄마다 읽고, 커서 자리에 걸치거나 가장 가까운 한 줄만 읽음. 사진과 글은 폰 안에서만 쓰고 담지 않음.
import SwiftUI
import Vision
import CoreImage

final class KeoseoIlgi: ObservableObject {
    static let shared = KeoseoIlgi()
    @Published private(set) var kyeojim = false
    @Published private(set) var majimak = ""

    private let jul = DispatchQueue(label: "gilnun.keoseo")
    private let ci = CIContext(options: [.useSoftwareRenderer: false])
    private let W = 320                 // 2.516.19 (할일장 대클 268번) 160칸에서 늘림 — 깜박이는 가는 커서가 줄인 그림에서 사라지던 것
    // 아래는 모두 jul 에서만 씀
    private var ijeon: [UInt8]?
    private var H = 0
    private var heundeulT = Date.distantPast
    private var cho: CGPoint?            // 커서 자리(글자 읽기와 같은 0~1, 왼쪽 아래가 0)
    private var choT = Date.distantPast
    private var ilgunT = Date.distantPast
    private var julT = Date.distantPast
    private var majimakJul = ""
    private var majimakJulT = Date.distantPast
    private var hubo = ""               // 2.516.19 같은 자리에서 달리 읽힌 글 — 두 번 이어 같게 읽혀야 새 글로 봄
    private var heundeulSijak: Date?    // 2.516.19 화면이 흔들리기 시작한 때
    private var nochimT: Date?          // 2.516.19 커서를 놓친 때(알리면 비움)
    private var jeonNeolbi: Nun.Neolbi?
    private var majimakJulXY = CGPoint(x: -1, y: -1)   // 2.516.17 마지막으로 읽은 자리
    /// 2.516.17 두 글의 두 글자 묶음이 얼마나 겹치나(0~1) — 카메라로 읽은 같은 줄이 조금씩 달라도 같은 줄로 봄
    static func bisut(_ a: String, _ b: String) -> Double {
        func mukeum(_ s: String) -> Set<String> {
            let c: [Character] = Array(s.replacingOccurrences(of: " ", with: ""))
            var r = Set<String>()
            if c.count < 2 { for ch in c { r.insert(String(ch)) }; return r }
            for i in 0..<(c.count - 1) { let d: String = String(c[i]) + String(c[i + 1]); r.insert(d) }
            return r
        }
        let x = mukeum(a), y = mukeum(b)
        guard !x.isEmpty, !y.isEmpty else { return 0 }
        return Double(x.intersection(y).count) / Double(min(x.count, y.count))
    }
    private var chatgiAllimT = Date.distantPast
    private var sijakT = Date()

    /// 커서 따라 읽는 동안에는 다른 눈의 말이 끼어들지 않게(위험 경고는 그대로)
    var jongyong: Bool { kyeojim }

    static let oyeon = ["고속", "고서", "거서", "코서", "커저", "커소", "고소", "거소", "커스", "코스", "커쏘", "콘서", "컨서", "가서"]   // 2.516.19 「가서 따라 읽어 줘」로 적힌 일(12-31)
    static func mal(_ z: String) -> Bool {
        guard z.count <= 16 else { return false }
        if z.contains("커서") || z.contains("마우스따라") || z.contains("마우스를따라") || z.contains("마우스읽") { return true }
        // 2.516.17 (할일장 대클 42번, 이사장님 12-28 23시 7분·8분 시험) 받아쓰기가 「커서」를 「고속」「고서」로 적어 화면 글 전체를 읽던 일 — 비슷한 소리도 커서로
        if oyeon.contains(where: { z.contains($0) }) && (z.contains("따라읽") || z.contains("따라서읽") || z.contains("따라가") || (z.count <= 8 && (z.contains("그만") || z.contains("꺼")))) { return true }
        return ["모니터따라", "화면따라읽", "집중하는곳", "포커스따라", "포커스읽"].contains(where: { z.contains($0) })
    }

    func kyeogi() {
        guard !kyeojim else { return }
        kyeojim = true
        sijakT = Date()
        // 2.516.19 (이사장님 12-31 시험) 「넓게」가 남아 모니터 글자가 작게 찍히던 일 — 커서를 읽는 동안은 보통 넓이로, 끄면 쓰시던 넓이로
        if Nun.shared.neolbi != .botong { jeonNeolbi = Nun.shared.neolbi; Nun.shared.neolbiImsi(.botong) } else { jeonNeolbi = nil }
        jul.async { self.hubo = ""; self.heundeulSijak = nil; self.nochimT = nil; self.ijeon = nil; self.cho = nil; self.majimakJul = ""; self.heundeulT = Date(); self.chatgiAllimT = Date() }
        Girok.shared.namgi("keoseo_ilgi", ["kyeogi": true])
        Nun.shared.deul("keoseo", gan: 0.2, jul: jul, jang: { [weak self] j in self?.jang(j) }) { ok in
            if !ok { DispatchQueue.main.async { self.kyeojim = false; SoriEngine.shared.kkokMal("카메라를 열지 못했습니다.") } }
        }
    }

    func kkeugi() {
        guard kyeojim else { return }
        kyeojim = false
        Nun.shared.naga("keoseo")
        if let n = jeonNeolbi { jeonNeolbi = nil; if Nun.shared.neolbi == .botong { Nun.shared.neolbiImsi(n) } }
        Girok.shared.namgi("keoseo_ilgi", ["kkeugi": true, "cho": Int(Date().timeIntervalSince(sijakT))])
    }

    /// 「읽어」 — 지금 커서 줄을 다시
    func dasiIlgi() {
        jul.async { self.majimakJul = ""; self.majimakJulT = .distantPast; self.ilgunT = .distantPast }
    }

    /// 2.516.19 「커서 찾아 줘」 — 켜 둔 채 커서를 처음부터 다시 찾음(전에는 이 말에 카메라 눈이 꺼졌음)
    func dasiChatgi() {
        jul.async { self.cho = nil; self.majimakJul = ""; self.hubo = ""; self.nochimT = nil; self.chatgiAllimT = Date() }
        SoriEngine.shared.kkokMal("커서를 다시 찾습니다. 글자를 치시거나 마우스를 움직여 주십시오.")
    }

    // MARK: 장면마다(jul)

    private func jang(_ j: NunJang) {
        let now = Date()
        guard let g = jakge(j) else { return }
        defer { ijeon = g }
        guard let p = ijeon, p.count == g.count else { return }
        // 1. 바뀐 칸 세기 — 8×8 칸마다 크게 바뀐 점이 몇 개인지
        let k = 8, cw = W / k, ch = max(1, H / k)
        var kan = [Int](repeating: 0, count: cw * ch)
        var modu = 0
        for y in 0..<(ch * k) {
            let ro = y * W
            for x in 0..<(cw * k) {
                let i = ro + x
                if abs(Int(g[i]) - Int(p[i])) > 28 { modu += 1; kan[(y / k) * cw + x / k] += 1 }
            }
        }
        let biyul = Double(modu) / Double(W * H)
        if biyul > 0.05 {   // 폰·고개가 움직였거나 화면이 넘어감 — 멈출 때까지 기다림
            heundeulT = now
            // 2.516.19 0.6초 넘게 흔들리면 앞에 찾은 커서 자리는 믿을 수 없음 — 다시 찾음
            if heundeulSijak == nil { heundeulSijak = now }
            if let h = heundeulSijak, now.timeIntervalSince(h) > 0.6, cho != nil { cho = nil; nochimT = now }
            return
        }
        heundeulSijak = nil
        var minX = cw, minY = ch, maxX = -1, maxY = -1, su = 0
        for cy in 0..<ch { for cx in 0..<cw where kan[cy * cw + cx] >= 3 {
            su += 1; minX = min(minX, cx); maxX = max(maxX, cx); minY = min(minY, cy); maxY = max(maxY, cy)
        } }
        if su > 0, su <= 60, now.timeIntervalSince(heundeulT) > 0.4 {
            // 바뀐 곳이 둘로 떨어져 있으면(마우스가 옮겨 감) 앞 자리에서 먼 쪽을 새 자리로
            var cx = (Double(minX) + Double(maxX) + 1) / 2 / Double(cw)
            let cyT = (Double(minY) + Double(maxY) + 1) / 2 / Double(ch)
            if Double(maxX - minX + 1) / Double(cw) > 0.25, let a = cho {
                let l = (Double(minX) + 0.5) / Double(cw), r = (Double(maxX) + 0.5) / Double(cw)
                cx = abs(l - a.x) > abs(r - a.x) ? l : r
            }
            let sae = CGPoint(x: cx, y: 1 - cyT)
            cho = sae
            choT = now
            nochimT = nil
        }
        // 2. 커서 줄 읽기 — 0.7초에 한 번, 움직임이 멈췄을 때
        guard let c = cho, now.timeIntervalSince(heundeulT) > 0.5, now.timeIntervalSince(ilgunT) > 0.7 else {
            // 2.516.19 놓치고 3초가 지나도 못 찾으면 한 번 알림(전에는 말없이 조용했음)
            if cho == nil, let n = nochimT, now.timeIntervalSince(n) > 3, now.timeIntervalSince(heundeulT) > 1 {
                nochimT = nil; chatgiAllimT = now
                DispatchQueue.main.async { SoriEngine.shared.kkokMal("커서를 놓쳤습니다. 글자를 치시거나 마우스를 움직여 주십시오.") }
                return
            }
            if cho == nil, now.timeIntervalSince(chatgiAllimT) > 15, now.timeIntervalSince(heundeulT) > 2 {
                chatgiAllimT = now
                DispatchQueue.main.async { SoriEngine.shared.kkokMal("커서를 찾는 중입니다. 글자를 치시거나 마우스를 움직여 주십시오.") }
            }
            return
        }
        ilgunT = now
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages = ["ko-KR", "en-US"]
        r.usesLanguageCorrection = true
        try? VNImageRequestHandler(cvPixelBuffer: j.px, orientation: j.bang, options: [:]).perform([r])
        var gajang: (String, CGFloat)?
        for x in r.results ?? [] {
            guard let t = x.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines), t.count >= 1 else { continue }
            let b = x.boundingBox.insetBy(dx: -0.015, dy: -0.012)
            let d: CGFloat
            if b.contains(c) { d = 0 }
            else {
                let dx = max(b.minX - c.x, 0, c.x - b.maxX), dy = max(b.minY - c.y, 0, c.y - b.maxY)
                d = dx + dy * 3   // 같은 줄(위아래가 가까운 것)을 먼저
            }
            if d < 0.12, gajang == nil || d < gajang!.1 { gajang = (t, d) }
        }
        guard let t = gajang?.0 else { return }
        let gateun = t == majimakJul
        if gateun && now.timeIntervalSince(majimakJulT) < 15 { return }
        if gateun && choT < majimakJulT { return }   // 커서가 그대로면 같은 줄을 되풀이하지 않음
        // 2.516.17 (할일장 대클 42번, 이사장님 12-28 23시 15분 「그래」) 23시 12분 같은 자리 줄을 13초에 10번 넘게 되읽은 일 —
        //   깜박이는 커서 자리에서 10초 안에 글이 거의 같거나(80퍼센트 넘게) 2자 아래로 짧게 읽힌 것은 다시 읽지 않음
        let gateunJari = abs(c.x - majimakJulXY.x) < 0.02 && abs(c.y - majimakJulXY.y) < 0.02
        if gateunJari && now.timeIntervalSince(majimakJulT) < 10 && (t.count < 3 || KeoseoIlgi.bisut(t, majimakJul) >= 0.8) { return }
        if t.count < 3 && !majimakJul.isEmpty && now.timeIntervalSince(majimakJulT) < 10 { return }
        // 2.516.19 (이사장님 12-31 20시 55분 시험 — 43줄 가운데 28번이 한 자리 되읽기) 커서가 같은 줄에 있으면 카메라가 글을 조금씩 달리 읽어도 되읽지 않음.
        //   새 글을 치셔서 정말 바뀐 것은 잇달아 두 번 같게 읽혔을 때만 읽음
        let gateunJul = abs(c.y - majimakJulXY.y) < 0.03 && abs(c.x - majimakJulXY.x) < 0.25
        if gateunJul && !majimakJul.isEmpty {
            let gyeopchim = KeoseoIlgi.bisut(t, majimakJul)
            if gyeopchim >= 0.6 && abs(t.count - majimakJul.count) < 3 { hubo = ""; return }
            if hubo.isEmpty || KeoseoIlgi.bisut(t, hubo) < 0.8 || abs(t.count - hubo.count) > 2 { hubo = t; return }
        }
        hubo = ""
        majimakJul = t; majimakJulT = now; majimakJulXY = c
        Girok.shared.namgi("keoseo_jul", ["geulja": t.count, "x": Int(c.x * 100), "y": Int(c.y * 100)])
        DispatchQueue.main.async {
            guard self.kyeojim else { return }
            self.majimak = t
            BogiNun.shared.bangeum(t)
            SoriEngine.shared.modu_geodugi()   // 커서가 옮겨 가면 읽던 줄을 끊고 새 줄을(화면낭독기처럼)
            SoriEngine.shared.kkokMal(t, .jeongbo)
        }
    }

    /// 장면을 가로 160칸 회색으로 줄임
    private func jakge(_ j: NunJang) -> [UInt8]? {
        let im = CIImage(cvPixelBuffer: j.px).oriented(j.bang)
        let e = im.extent
        guard e.width > 0, e.height > 0 else { return nil }
        let k = CGFloat(W) / e.width
        let h = max(8, Int(e.height * k))
        let s = im.transformed(by: CGAffineTransform(translationX: -e.minX, y: -e.minY)).transformed(by: CGAffineTransform(scaleX: k, y: k))
        guard let cg = ci.createCGImage(s, from: CGRect(x: 0, y: 0, width: W, height: h)) else { return nil }
        // 회색 비트맵에 그림 — 비트맵의 첫 줄이 장면의 맨 위(글자 읽기 자리로 바꿀 때 위아래를 뒤집음)
        var g = [UInt8](repeating: 0, count: W * h)
        let ok: Bool = g.withUnsafeMutableBytes { b in
            guard let cx = CGContext(data: b.baseAddress, width: W, height: h, bitsPerComponent: 8, bytesPerRow: W,
                                     space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            cx.interpolationQuality = .medium
            cx.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: h))
            return true
        }
        guard ok else { return nil }
        H = h
        return g
    }
}
