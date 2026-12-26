// 사람 감지(카메라 눈 묶음 4) — 앱 2.18.0 (빌드 260930-4, 이사장님 승인 "만들어야 해")
// 걸을 때 앞에 사람이 있으면 "1시 방향 사람, 3걸음"처럼 알리고, 가까워질수록 확신음이 빨라집니다.
// 애플이 폰에 열어 둔 사람 알아보기(Vision)만 쓰고, 거리는 카메라 한 대로 사람 키(1.7미터)를 기준 삼아 어림합니다.
// 얼굴을 알아보거나 사진을 담지 않고, 인터넷 없이 폰 안에서만 돕니다.
// 특허 확인(2026-09-30): 애플 EP4189528(카메라 화면 위에 거리 표시)은 우리나라에 없고 우리는 화면을 띄우지 않음.
// 삼성생명공익재단 10-2291179(보정 영상을 화면에 띄움)·아이신스 10-2615844(카메라 두 대로 거리)와 겹치지 않게
// 화면 영상 없이, 카메라 한 대로만.
import SwiftUI
import AVFoundation
import Vision
import UIKit

final class SaramGamji: NSObject, ObservableObject {
    static let shared = SaramGamji()

    @Published private(set) var kyeojim = false
    @Published private(set) var sangtae = ""

    private let jul = DispatchQueue(label: "gilnun.saram")
    // 아래는 jul 에서만
    private var ingneun = false
    // 아래는 메인에서만
    private var malT = Date.distantPast
    private var georiJul: [(Date, Double, Int)] = []
    private var dagaomT = Date.distantPast
    private var majimakMal = ""
    private var boim = false
    private var eopT = Date()
    private var eopMal = true
    private var saeT = Date()
    private var georiNow: Double = 99
    private var sigye: Timer?
    private var ttak: Timer?
    private var ttakGan: Double = 0
    /// 2.516.5 (이사장님 12-26 10시 12분 건의 「앞에 사람이 있으면 한 번만 이야기하고 벨 소리도 한 번만」) 이번 사람을 이미 알림 — 카메라 눈으로 함께 볼 때. 8초 넘게 아무도 없어야 새 사람
    private var hanbeonHam = false

    // MARK: 켜기·끄기

    func kyeogi() {
        KameraNunIl.hollo()
        guard !kyeojim else { return }
        // 2.104.0 (261024-I58) 영상통화가 카메라를 쓰는 동안에는 켜지 않음(통화 영상을 빼앗지 않게, 안드로이드와 같음)
        if GinGeup.shared.kameraSseuneunJung { SoriEngine.shared.kkokMal("보아드림 통화 중에는 카메라 눈을 쓸 수 없습니다."); return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: sijak()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async {
                    if ok { self.sijak() } else { SoriEngine.shared.kkokMal("카메라를 쓸 수 없어 사람 감지를 켜지 못했습니다.") }
                }
            }
        default:
            SeoljeongDanyeo.shared.kameraMakhim("dul.saram")   // 2.507.0 바로 켜러 가고, 마치면 이 자리로
        }
    }

    private func sijak() {
        KameraNunIl.jariBiugi("saram")   // 2.511.0 눈은 하나 — 한 가지만 볼 때는 다른 것을 쉬게, 함께 볼 때는 그대로
        Nun.shared.deul("saram", gan: 0.4, gakkai: false, jul: jul, jang: { [weak self] j in self?.jang(j) }) { ok in
            guard ok else { SoriEngine.shared.kkokMal("카메라를 열지 못했습니다."); return }
            self.kyeojim = true
            self.boim = false; self.eopMal = true; self.majimakMal = ""; self.georiNow = 99
            self.saeT = Date()
            self.sangtae = "사람을 살피는 중입니다."
            UIApplication.shared.isIdleTimerDisabled = true
            if !BogiNun.shared.kyeojim { self.mal("사람 감지를 시작합니다. 폰을 가슴 앞에 세워 들고 걸으십시오.", sseuGi: true) }
            Girok.shared.namgi("saram", ["kyeogi": true])
            self.sigye?.invalidate()
            self.sigye = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.salpigi() }
        }
    }

    func kkeugi(malHagi: Bool = true) {
        Nun.shared.naga("saram")
        sigye?.invalidate(); sigye = nil
        ttakMeomchum()
        guard kyeojim else { return }
        kyeojim = false
        sangtae = ""
        UIApplication.shared.isIdleTimerDisabled = false
        if malHagi { SoriEngine.shared.kkokMal("사람 감지를 멈췄습니다.", .jeongbo) }
    }

    func jigeumMal() {
        SoriEngine.shared.kkokMal(kyeojim ? (sangtae.isEmpty ? "사람을 살피는 중입니다." : sangtae) : "사람 감지가 꺼져 있습니다.")
    }

    /// 10분 동안 사람을 한 번도 못 보면 카메라를 끔(배터리)
    private func salpigi() {
        guard kyeojim, !BogiNun.shared.kyeojim, Date().timeIntervalSince(saeT) > 600 else { return }
        kkeugi(malHagi: false)
        mal("10분 동안 사람이 보이지 않아 카메라를 껐습니다.", sseuGi: true)
    }

    // MARK: 한 장마다(jul) — 0.4초에 한 번

    private func jang(_ j: NunJang) {
        guard !ingneun else { return }
        let px = j.px
        ingneun = true
        defer { ingneun = false }
        let r = VNDetectHumanRectanglesRequest()
        r.upperBodyOnly = false
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: j.bang, options: [:])
        try? h.perform([r])
        // 긴 쪽 시야에서 바로 세운 장면의 세로·가로 시야를 셈
        let pw = Double(CVPixelBufferGetWidth(px)), ph = Double(CVPixelBufferGetHeight(px))
        let nuum = [CGImagePropertyOrientation.left, .right, .leftMirrored, .rightMirrored].contains(j.bang)
        let gw = nuum ? ph : pw, gh = nuum ? pw : ph
        let ginRad = j.sijya * .pi / 180
        let seroRad = gh >= gw ? ginRad : 2 * atan(tan(ginRad / 2) * gh / max(1, gw))
        let garoRad = gh >= gw ? 2 * atan(tan(ginRad / 2) * gw / max(1, gh)) : ginRad
        var saram: [(Double, Double)] = []   // (거리 미터, 몸 기준 도 — 오른쪽 +)
        for o in r.results ?? [] where o.confidence > 0.5 {
            let b = o.boundingBox
            let nopi = Double(b.height)
            guard nopi > 0.05 else { continue }
            var d = 1.7 / (2 * tan(seroRad / 2) * nopi)
            if b.minY < 0.02 || b.maxY > 0.98 { d = min(d, 1.2) }   // 몸이 화면을 넘치면 아주 가까움
            let gak = (Double(b.midX) - 0.5) * garoRad * 180 / .pi
            saram.append((d, gak))
        }
        saram.sort { $0.0 < $1.0 }
        DispatchQueue.main.async { self.allida(saram) }
    }

    // MARK: 알리기(메인)

    private func allida(_ saram: [(Double, Double)]) {
        guard kyeojim else { return }
        let now = Date()
        // 2.88.0 / 2.58.0 (261016-I42 / 261016-A46, 이사장님 승인 2026-10-16) 말은 시계 방향이 바뀌거나 걸음 수가 1·3·5걸음 문턱을 넘을 때만, 어떤 말이든 3초 넘게 띄워서
        //   (걸음 수가 조금만 바뀌어도 3초마다 말하던 것, 사라졌다 나타나면 곧바로 번갈아 말하던 것)
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 멀리 보기에서는 40미터까지 — 「차도 건너편에 아는 사람이 지나가는데도 보지 못할 것」
        let kkeut: Double = Nun.shared.neolbi == .meolli ? 40 : 8
        guard let ga = saram.first, ga.0 <= kkeut else {
            if now.timeIntervalSince(eopT) > 8 { hanbeonHam = false }
            if boim && now.timeIntervalSince(eopT) > 2.5 {
                boim = false
                ttakMeomchum()
                georiNow = 99
                sangtae = "앞에 사람이 없습니다."
                majimakMal = ""
            }
            if !boim && !eopMal && now.timeIntervalSince(malT) >= 3 {
                eopMal = true
                malT = now
                mal("앞에 사람이 없습니다.", .jeongbo)
            }
            return
        }
        eopT = now
        saeT = now
        let bopok = Seoljeong.shared.bopok > 0.2 ? Seoljeong.shared.bopok : 0.65
        let georeum = max(1, Int((ga.0 / bopok).rounded()))
        let si = MunChatgi.sigye(ga.1)
        let su = saram.filter { $0.0 <= kkeut }.count
        let m = (su > 1 ? "앞에 사람 \(su)명, 가장 가까운 사람 " : "") + "\(si)시 방향 사람, \(georeum)걸음"
        sangtae = m
        georiNow = ga.0
        let hamkke = BogiNun.shared.kyeojim
        if !hamkke { ttakMatchum(ga.0) }
        boim = true
        // 2.511.0 다가옴 — 12시 방향 사람까지의 거리가 1초 사이에 3분의 1 넘게 줄면 바로(4초에 한 번까지)
        georiJul.append((now, ga.0, si)); georiJul.removeAll { now.timeIntervalSince($0.0) > 1.2 }
        if si == 12, ga.0 <= 5, let ye = georiJul.first, ye.2 == 12, now.timeIntervalSince(ye.0) >= 0.7, ga.0 <= ye.1 * 0.67, now.timeIntervalSince(dagaomT) > (hamkke ? 10 : 4) {
            dagaomT = now; malT = now; eopMal = false
            mal("12시 방향 사람이 다가옵니다.", jong: .wiheom)
            return
        }
        let teok = georeum <= 1 ? 1 : (georeum <= 3 ? 3 : (georeum <= 5 ? 5 : (georeum <= 13 ? 9 : (georeum <= 30 ? 30 : 60))))
        let gyeol = "\(min(su, 2))|\(si)|\(teok)"   // 사람 수(한 명·여럿), 시계 방향, 걸음 문턱
        if hamkke {
            guard !hanbeonHam else { return }
            hanbeonHam = true; malT = now; majimakMal = gyeol; eopMal = false
            if ga.0 < 3 { SoriEngine.shared.sori(.hwaksin) }
            mal(m + ".")
            return
        }
        if gyeol != majimakMal && now.timeIntervalSince(malT) >= 3 {
            malT = now
            majimakMal = gyeol
            eopMal = false
            mal(m + ".")
        }
    }

    /// 가까워질수록 빨라지는 확신음 — 1.5미터 안 0.5초, 3미터 안 1초, 그 밖엔 울리지 않음
    private func ttakMatchum(_ d: Double) {
        let gan: Double = d < 1.5 ? 0.5 : (d < 3 ? 1.0 : 0)
        guard gan != ttakGan else { return }
        ttakGan = gan
        ttak?.invalidate(); ttak = nil
        guard gan > 0 else { return }
        ttak = Timer.scheduledTimer(withTimeInterval: gan, repeats: true) { _ in SoriEngine.shared.sori(.hwaksin) }
    }

    private func ttakMeomchum() {
        ttak?.invalidate(); ttak = nil; ttakGan = 0
    }

    private func mal(_ t: String, _ g: MalGeup = .annae, sseuGi: Bool = false, jong: NunHubo.Jong = .saram) {
        if !Seoljeong.shared.kameraMal && !sseuGi { return }   // 카메라 눈 말소리 끔 — 확신음으로만
        NunMal.shared.deo(t, jong, g, sseuGi: sseuGi)   // 2.511.0 눈의 입은 하나
    }
}

// MARK: 화면 — 둘러보기 탭

struct SaramGamjiView: View {
    @ObservedObject private var g = SaramGamji.shared
    @ObservedObject private var s = Seoljeong.shared
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button(g.kyeojim ? "멈추기 — 사람을 살피는 중" : "이어 살피기 — 카메라를 켜고 사람 감지") {
                    if g.kyeojim { g.kkeugi() } else { g.kyeogi() }
                }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused($chojeom)
                Button("지금 앞 다시 듣기") { g.jigeumMal() }
                    .buttonStyle(KeunDanchu())
                Toggle(isOn: $s.kameraMal) { Text("카메라 눈 말소리").font(.title3.weight(.semibold)) }
                    .padding(.horizontal, 4)
                    .frame(minHeight: 60)
                DisclosureGroup("알아 두실 것 펼치기") {
                    Text("걸으실 때 앞에 사람이 있으면 몇 시 방향, 몇 걸음인지 알려 드립니다. 여러 사람이면 몇 명인지와 가장 가까운 사람을 알려 드립니다. 3미터 안으로 가까워지면 확신음이 1초마다, 1.5미터 안이면 0.5초마다 울립니다. 말은 3초에 한 번쯤 바뀔 때만 합니다. 사람이 사라지면 앞에 사람이 없습니다라고 한 번 알립니다. 화면을 여시면 바로 시작합니다. 폰을 가슴 앞에 세워 들거나 목걸이로 걸고 걸으십시오. 거리는 사람 키를 기준으로 어림한 것이라 앉은 사람이나 아이는 실제보다 멀게 들릴 수 있습니다. 카메라 눈 말소리를 끄시면 말 없이 확신음으로만 알립니다. 10분 동안 사람이 보이지 않거나 이 화면을 떠나시면 카메라를 끕니다. 말로 하기에서 사람 있어라고 하셔도 열립니다. 얼굴을 알아보거나 사진을 담지 않으며, 인터넷 없이 폰 안에서만 돕니다.")
                        .font(.body)
                }
                .font(.title3)
            }
            .padding()
        }
        .sokHwamyeon("사람 감지")
        .onAppear {
            g.kyeogi()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { chojeom = true }
        }
        .onDisappear { if !BogiNun.shared.kyeojim { g.kkeugi(malHagi: false) } }
    }
}
