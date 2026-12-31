// 카메라 눈 — 함께 보기 (2.511.0, 빌드 261220-I131, 대클, 이사장님 지시 2026-12-20 11시 50분)
// 눈(Nun) 하나로 글자·사람·지폐와 카드·상품을 함께 보고, 무엇을 말할지는 뇌(NunNoe)가 고름. 보고 싶으신 것을 정하시면 그것만 알림.
import SwiftUI
import AVFoundation
import Vision
import UIKit

// MARK: - 눈의 입 — 함께 볼 때는 뇌가 고른 말만 하나씩. 한 가지만 볼 때는 그대로

final class NunMal {
    static let shared = NunMal()
    var noe: NunNoe = PonNoe()
    /// 지금 카메라에 보이는 글(GeulIlgi 가 넣음) — 읽던 글이 아직 보이면 끊지 않음
    var boineunGeul = Set<String>()
    private var julseo: [NunHubo] = []
    private var chaekJul: [String] = []
    private var jigeum: NunHubo?
    private var malT = Date.distantPast
    private var geulT = Date.distantPast
    private var daAllim = true
    private var sigye: Timer?

    /// 2.516.10 (이사장님 12-27 20시 53분 「간판 읽어」에 대답이 없던 일) 말씀하신 일에 대답하는 동안은 눈의 장면 말이 끼어들지 않음(위험은 그대로)
    var daedapKkaji = Date.distantPast
    func deo(_ t: String, _ jong: NunHubo.Jong, _ g: MalGeup = .annae, sseuGi: Bool = false) {
        if (JeoncheIlgi.shared.jongyong || GongganBogi.shared.jongyong || KeoseoIlgi.shared.jongyong) && jong != .wiheom { return }   // 2.515.0 빌드 6 전체 읽기 중에는 끼어들지 않음
        if Date() < daedapKkaji && jong != .wiheom { return }
        let b = BogiNun.shared
        guard b.kyeojim || (jong == .geul && b.chaek && g == .annae && !sseuGi) else {
            SoriEngine.shared.kkokMal(t, jong == .wiheom ? .gyeonggo : g)
            HolloJikim.shared.malham()
            girok(NunHubo(jong: jong, mal: t, ttae: Date()))   // 2.514.0 한 가지만 볼 때도 무엇을 알렸는지 기록
            return
        }
        if g == .jeongbo { return }   // 함께 볼 때는 곁가지 알림(글자가 잘렸습니다, 사람이 없습니다)을 하지 않음
        let now = Date()
        if jong == .geul && b.chaek {
            chaekJul.append(t); geulT = now; daAllim = false
            dolgi(); return
        }
        if jong == .hanmadi && KeunNun.shared.deureoIsseum(t) { return }
        if NunModeu.shared.umjigineunJung && (jong == .hanmadi || jong == .saek) { return }   // 2.516.4 과제 7 보행·드라이빙모드 모두 하늘·땅 같은 넓은 이름 없이. 빌드 12 길이동모드는 곁가지(물건 이름·색) 없이   // 2.515.0 빌드 11 큰 눈이 방금 말한 물건은 되풀이하지 않음
        let h = NunHubo(jong: jong, mal: t, ttae: now)
        if jong == .geul, let k = jigeum, k.jong == .geul, malhaneun, geulBoim(k.mal) {
            // 읽던 글이 아직 앞에 있으면 새로 보인 줄은 그다음에
            chaekJul.append(t); dolgi(); return
        }
        if jong == .geul { chaekJul = [] }                // 시점이 옮겨 갔으니 앞의 글은 버림
        julseo.removeAll { $0.jong == jong }              // 같은 종류는 방금 본 것 하나만
        julseo.append(h)
        if let k = jigeum, malhaneun, noe.kkeunki(k, h, chaek: b.chaek) {
            SoriEngine.shared.modu_geodugi()
            jigeum = nil; malT = .distantPast
        }
        dolgi()
    }

    func biugi() {
        julseo = []; chaekJul = []; jigeum = nil; boineunGeul = []; daAllim = true
        sigye?.invalidate(); sigye = nil
    }

    private func geulBoim(_ m: String) -> Bool {
        m.components(separatedBy: ". ").contains { boineunGeul.contains(GeulIlgi.ttuk($0)) }
    }
    private var malhaneun: Bool { SoriEngine.shared.malhaneunJung || Date().timeIntervalSince(malT) < 0.4 }

    private func dolgi() {
        let now = Date()
        julseo.removeAll { now.timeIntervalSince($0.ttae) > $0.sumyeong }
        if !malhaneun {
            jigeum = nil
            // 기다리던 글이 이미 앞에서 사라졌으면 뒤늦게 읽지 않음(책 읽기는 끝까지)
            if !BogiNun.shared.chaek { chaekJul.removeAll { !geulBoim($0) } }
            if let i = noe.goreugi(julseo) {
                malgi(julseo.remove(at: i))
            } else if !chaekJul.isEmpty {
                malgi(NunHubo(jong: .geul, mal: chaekJul.removeFirst(), ttae: now))
            } else if BogiNun.shared.chaek && !daAllim && now.timeIntervalSince(geulT) > 3 {
                daAllim = true
                SoriEngine.shared.kkokMal("보이는 글을 다 읽었습니다. 다음 쪽으로 넘겨 주십시오.")
            }
        }
        if julseo.isEmpty && chaekJul.isEmpty && (daAllim || !BogiNun.shared.chaek) { sigye?.invalidate(); sigye = nil }
        else if sigye == nil { sigye = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.dolgi() } }
    }

    private func malgi(_ h: NunHubo) {
        jigeum = h
        malT = Date()
        if NunModeu.shared.umjigineunJung { SoriEngine.shared.bbareugeHagi(h.mal) }   // 빌드 12 길이동모드는 20퍼센트 빠르게
        SoriEngine.shared.kkokMal(h.mal, h.jong == .wiheom ? .gyeonggo : .annae)
        BogiNun.shared.bangeum(h.mal)
        girok(h)
    }

    private func girok(_ h: NunHubo) {
        // 2.512.0 무엇을 알렸는지 기록 — 글은 몇 줄·몇 글자인지만, 카드와 신분증은 이름도 남기지 않음
        let jeokeul: String
        switch h.jong {
        case .geul: jeokeul = "글 \(h.mal.components(separatedBy: ". ").count)줄 \(h.mal.count)자"
        case .don: jeokeul = h.mal.contains("지폐") ? h.mal : "카드나 신분증"
        default: jeokeul = String(h.mal.prefix(60))
        }
        Girok.shared.namgi("nun_mal", ["jong": "\(h.jong)", "mal": jeokeul])
        #if targetEnvironment(simulator)
        NSLog("SIHUM 눈[\(h.jong)]: \(h.mal)")
        #endif
    }
}

// MARK: - 한 가지만 볼 때의 지킴이

/// 2.514.0 (261220, 이사장님 승인 17시 31분) 즉석 글자 읽기·사람 감지·바코드·지폐·빛·한마디·가리키기를 하나만 켜셨을 때도
///   장면이 들어오는지 1초마다 보고, 오래 말이 없으면 보고 있다고 알림(함께 볼 때만 하던 것)
final class HolloJikim {
    static let shared = HolloJikim()
    private static let ireumDeul = ["geul": "즉석 글자 읽기", "saram": "사람 감지", "sangpum": "상품 바코드 읽기", "jipye": "지폐와 색깔 알아보기",
                                    "bit": "빛 알아보기", "hanmadi": "한마디 설명", "gariki": "가리키고 말하기"]
    private var nuga = ""
    private var sigye: Timer?
    private var sijakT = Date(), malT = Date()
    private var cho = 0, dasi = false, jangAllim = false, joyong = false, cheot = false

    func sijak(_ n: String) {
        guard HolloJikim.ireumDeul[n] != nil, !BogiNun.shared.kyeojim, !BogiNun.shared.yeoneunJung else { return }
        nuga = n
        sijakT = Date(); malT = Date(); cho = 0; dasi = false; jangAllim = false; joyong = false; cheot = false
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.boda() }
    }
    func kkeut(_ n: String) { if n == nuga { nuga = ""; sigye?.invalidate(); sigye = nil } }
    func malham() { if cho > 1 { cheot = true }; malT = Date(); joyong = false }

    private func boda() {
        guard !nuga.isEmpty, !BogiNun.shared.kyeojim else { sigye?.invalidate(); sigye = nil; nuga = ""; return }
        if BogiNun.angyeongYeonJung { sijakT = Date(); malT = Date(); dasi = false; return }   // 2.515.0 빌드 7 안경에 연결하는 중
        cho += 1
        let t = cho, n = nuga
        Nun.shared.sangtae { su, jinan, iyu in
            guard self.nuga == n else { return }
            if t == 5 || t % 30 == 0 { Girok.shared.namgi("nun_jang", ["nuga": n, "su": su, "jinan": Int(min(jinan, 999)), "iyu": iyu, "cho": t]) }
            if jinan > 4, Date().timeIntervalSince(self.sijakT) > 4 {
                if !self.dasi { self.dasi = true; self.sijakT = Date(); Girok.shared.namgi("nun_dasi", ["nuga": n, "iyu": iyu]); Nun.shared.dasiYeolgi() }
                else if !self.jangAllim { self.jangAllim = true; SoriEngine.shared.kkokMal("카메라에서 장면이 들어오지 않습니다. 다른 앱이 카메라를 쓰고 있지 않은지 보시고, 다시 열어 주십시오.") }
                return
            }
            guard !SoriEngine.shared.malhaneunJung else { self.malT = Date(); return }
            let joyongT = Date().timeIntervalSince(self.malT)
            if n == "hanmadi", !self.cheot, joyongT > 3 {
                self.cheot = true
                BogiNun.shared.jigeumBoda { m in if self.nuga == n { SoriEngine.shared.kkokMal(m); self.malT = Date() } }
            }
            // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 「새로운 게 없습니다는 삭제해 줘」 — 말없이 계속 봄
        }
    }
}

// MARK: - 함께 보기

final class BogiNun: ObservableObject {
    static let shared = BogiNun()

    /// 보고 싶으신 것
    enum Gwansim: String, CaseIterable {
        case modu, geul, saram, mulgeon, keoseo   // 2.516.12 keoseo 커서 따라 읽기(이사장님 12-28 10시 41분)
        var ireum: String {
            switch self {
            case .modu: return "모두"
            case .geul: return "글자만"
            case .saram: return "사람만"
            case .mulgeon: return "물건만"
            case .keoseo: return "커서 따라"
            }
        }
    }

    @Published private(set) var kyeojim = false
    @Published private(set) var majimak = ""
    @Published private(set) var gwansim: Gwansim = .modu   // 2.516.5 (이사장님 12-26) 늘 「모두」로 시작 — 12-26 10시 4분 「물건만」이 남아 큰 눈·사람·글자가 일곱 시간 꺼져 있던 일
    @Published private(set) var chaek = false
    /// 함께 볼 기능들을 켜고 끄는 사이 — 이때는 기능끼리 서로 끄지 않음
    private(set) var yeoneunJung = false
    private var angyeongDaegi = false
    /// 메타 안경에 연결하는 중이거나 안경이 잠깐 멈춤
    static var angyeongYeonJung: Bool {
        #if META_ANGYEONG
        return MetaNun.sang.yeonJung
        #else
        return false
        #endif
    }
    private var sijakJung = false
    private var saeT = Date()
    private var sijakT = Date()
    private var jikim: Timer?
    private var joyongAllim = false      // 「새로 보이는 것이 없습니다」를 한 번 했는지
    private var dasiYeon = false
    private var bolSu = 0
    private var eodumT = Date.distantPast
    private var eodumSu = 0
    private var sigye: Timer?
    private let jul = DispatchQueue(label: "gilnun.bogi")

    /// 2.515.0 빌드 10 늘 보는 눈 — 길눈을 켤 때나 안경을 쓰실 때 저절로 뜸(말없이 뜨고, 어둡다·10분 끄기 같은 말을 하지 않음)
    private(set) var jadongIda = false
    private var jeonjiAllim = false

    func kyeogi(jadong: Bool = false) {
        guard !kyeojim, !sijakJung else { return }
        jadongIda = jadong
        guard GineungPan.shared.doena("kamera") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 뜨지 않음
        if GinGeup.shared.kameraSseuneunJung { SoriEngine.shared.kkokMal("보아드림 통화 중에는 카메라 눈을 쓸 수 없습니다."); return }
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["SIHUM_MAL"] != nil { Nun.shared.bakkatKkiugi(SihumNun.shared); sijak(); return }
        #endif
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: sijak()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async {
                    if ok { self.sijak() } else { SoriEngine.shared.kkokMal("카메라를 쓸 수 없어 카메라 눈을 켜지 못했습니다.") }
                }
            }
        default:
            SeoljeongDanyeo.shared.kameraMakhim("dul.nun")
        }
    }

    private func sijak() {
        KameraNunIl.jariBiugi("bogi")
        sijakJung = true
        #if META_ANGYEONG
        MainActor.assumeIsolated { MetaNun.shared.jadong() }   // 2.515.0 빌드 7 써 보신 안경을 쓰고 계시면 저절로 안경으로
        #endif
        NunMal.shared.biugi()
        // 밝기를 지키는 일꾼이 먼저 눈을 뜨고, 뜨면 나머지를 켬
        Nun.shared.deul("bogi", gan: 2, jul: jul, jang: { [weak self] j in
            let b = j.balgi ?? BitAlgi.jeomBalgi(j.px) ?? 5
            DispatchQueue.main.async { self?.balgiBoda(b); JodoAllim.shared.balgiOm(b, angyeong: Nun.shared.bakkatIneun) }   // 2.515.0 빌드 10 켤 때 밝기 알림
        }) { ok in
            self.sijakJung = false
            guard ok else { SoriEngine.shared.kkokMal("카메라를 열지 못했습니다."); return }
            self.kyeojim = true
            self.saeT = Date(); self.eodumSu = 0
            self.matchugi()
            NunModeu.shared.sijak()   // 빌드 12 길이동모드·상세모드
            // 2.512.0 「카메라 눈 말소리」를 꺼 두셨어도, 보아 달라고 하셨으니 켜고 알림 — 저절로 뜬 눈(빌드 10)은 설정 그대로
            let kkeojyeo = !Seoljeong.shared.kameraMal && !self.jadongIda
            if kkeojyeo { Seoljeong.shared.kameraMal = true }
            self.sijakT = Date(); self.joyongAllim = false; self.dasiYeon = false; self.bolSu = 0
            if self.jadongIda { self.bolSu = 1 }   // 저절로 뜬 눈은 「모아 말하기」 없이 보이는 대로만
            else { SoriEngine.shared.kkokMal((BogiNun.angyeongYeonJung ? "" : "카메라 눈을 떴습니다. ") + (kkeojyeo ? "꺼 두셨던 카메라 눈 말소리도 켰습니다." : "")) }
            Girok.shared.namgi("nun_malsori", ["kkeojyeo": kkeojyeo])
            self.jikim?.invalidate()
            self.jikim = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.jikigi() }
            Girok.shared.namgi("kameranun", ["kyeogi": true, "gwansim": self.gwansim.rawValue, "chaek": self.chaek, "jadong": self.jadongIda])
            if self.gwansim == .keoseo { SoriEngine.shared.kkokMal(self.gwansimMal) }   // 2.516.12 커서 따라 읽기로 떴으면 알림
            self.sigye?.invalidate()
            self.sigye = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.salpigi() }
            if BogiNun.angyeongYeonJung { return }   // 2.515.0 빌드 7 안경 장면이 오면 그때 시작(jikigi)
            if JeoncheIlgi.shared.yeyak { self.bolSu = 1; JeoncheIlgi.shared.sijak() }
            else if GongganBogi.shared.yeyak { self.bolSu = 1; GongganBogi.shared.sijak() }
        }
    }

    private var gwansimMal: String {
        if chaek { return "책 읽기입니다. 글을 끝까지 차례로 읽어 드립니다." }
        switch gwansim {
        case .modu: return "글자, 사람, 지폐, 상품, 물건을 보는 대로 알려 드립니다."
        case .geul: return "글자만 읽어 드립니다. 모두 봐 줘라고 하시면 다시 다 봅니다."
        case .saram: return "사람만 알려 드립니다. 모두 봐 줘라고 하시면 다시 다 봅니다."
        case .mulgeon: return "상품과 지폐, 색깔, 물건만 알려 드립니다. 장면 해설과 사람, 글자는 쉽니다. 모두 봐 줘라고 하시면 다시 다 봅니다."
        case .keoseo: return "커서 따라 읽기입니다. 모니터의 커서나 마우스가 가는 곳의 줄만 읽어 드립니다. 폰을 모니터 앞에 세워 두거나 안경으로 가만히 보아 주십시오. 모두 봐 줘라고 하시면 다시 다 봅니다."
        }
    }

    /// 보고 싶으신 것에 맞추어 기능을 켜고 끔
    private func matchugi() {
        yeoneunJung = true
        defer { yeoneunJung = false; UIApplication.shared.isIdleTimerDisabled = kyeojim }
        let g: Gwansim = chaek ? .geul : gwansim
        if g == .modu || g == .geul { GeulIlgi.shared.kyeogi() } else { GeulIlgi.shared.kkeugi(malHagi: false) }
        if g == .modu || g == .saram { SaramGamji.shared.kyeogi() } else { SaramGamji.shared.kkeugi(malHagi: false) }
        if g == .modu || g == .mulgeon { SangpumIlgi.shared.kyeogi() } else { SangpumIlgi.shared.kkeugi(malHagi: false) }
        if g == .mulgeon { JipyeSaek.shared.kyeogi() } else { JipyeSaek.shared.kkeugi(malHagi: false) }
        // 2.512.0 모두 볼 때도 물건과 둘레를 말함 — 글자·사람·지폐·상품이 없으면 아무 말도 하지 않던 것
        if g == .modu || g == .mulgeon { Hanmadi.shared.kyeogi() } else { Hanmadi.shared.kkeugi(malHagi: false) }
        // 2.515.0 빌드 11 큰 눈 — 모두 볼 때 장면이 바뀌면 장면 설명
        if g == .modu { KeunNun.shared.kyeogi() } else { KeunNun.shared.kkeugi() }
        // 2.516.12 커서 따라 읽기 — 이때는 다른 눈을 모두 쉬고 커서 줄만
        if g == .keoseo { KeoseoIlgi.shared.kyeogi() } else { KeoseoIlgi.shared.kkeugi() }
    }

    func kkeugi(malHagi: Bool = true) {
        Nun.shared.naga("bogi")
        sijakJung = false
        sigye?.invalidate(); sigye = nil
        jikim?.invalidate(); jikim = nil
        JeoncheIlgi.shared.kkeugi(); GongganBogi.shared.kkeugi()
        if kyeojim { Nun.shared.meolliPulgi() }   // 멀리 보기는 다음에 켤 때 남기지 않음
        guard kyeojim else { return }
        Girok.shared.namgi("kameranun", ["kkeugi": true, "cho": Int(Date().timeIntervalSince(sijakT))])
        yeoneunJung = true
        GeulIlgi.shared.kkeugi(malHagi: false)
        SaramGamji.shared.kkeugi(malHagi: false)
        SangpumIlgi.shared.kkeugi(malHagi: false)
        JipyeSaek.shared.kkeugi(malHagi: false)
        Hanmadi.shared.kkeugi(malHagi: false)
        KeunNun.shared.kkeugi()
        KeoseoIlgi.shared.kkeugi()   // 2.516.12
        NunModeu.shared.kkeugi()
        yeoneunJung = false
        kyeojim = false
        NunMal.shared.biugi()
        UIApplication.shared.isIdleTimerDisabled = false
        jadongIda = false
        gwansim = .modu   // 2.516.5 한 가지만 보기는 이번에 켠 동안만
        if malHagi { SoriEngine.shared.kkokMal("카메라 눈을 감았습니다.", .jeongbo) }
    }

    /// 2.516.12 눈이 감겨 있을 때 커서 따라 읽기로 뜸
    func keoseoRoKyeogi() { chaek = false; gwansim = .keoseo; kyeogi() }

    func gwansimBakkugi(_ g: Gwansim, malHagi: Bool = true) {
        gwansim = g
        chaek = false
        bakkwieosseum(malHagi)
    }

    func chaekBakkugi(_ k: Bool) {
        guard chaek != k else { return }
        chaek = k
        if kyeojim { bakkwieosseum(true) }
        else {
            NunMal.shared.biugi()
            SoriEngine.shared.kkokMal(k ? "책 읽기입니다. 글을 끝까지 차례로 읽어 드립니다." : "책 읽기를 껐습니다. 새로 보이는 글을 바로 읽어 드립니다.")
        }
    }

    /// 2.512.0 (261220, 이사장님 「카메라눈은 보겠다고만하고 함흥차사였어」) 1초마다 — 장면이 들어오는지 보고, 켠 뒤 곧 첫 대답을 드리고, 말없이 두지 않음
    private func jikigi() {
        guard kyeojim else { return }
        // 2.515.0 빌드 7 (이사장님 12-23 17시 57분) 안경에 연결하는 동안에는 「장면이 들어오지 않습니다」 하지 않음 — 안경 지킴이가 맡고, 장면이 오면 처음부터
        if BogiNun.angyeongYeonJung {
            sijakT = Date(); bolSu = 0; dasiYeon = false; joyongAllim = false; angyeongDaegi = true
            if JeoncheIlgi.shared.yeyak { JeoncheIlgi.shared.yeyak = true }
            if GongganBogi.shared.yeyak { GongganBogi.shared.yeyak = true }
            return
        }
        if angyeongDaegi {
            angyeongDaegi = false
            if JeoncheIlgi.shared.yeyak { bolSu = 1; JeoncheIlgi.shared.sijak() }
            else if GongganBogi.shared.yeyak { bolSu = 1; GongganBogi.shared.sijak() }
        }
        #if META_ANGYEONG
        MainActor.assumeIsolated { MetaNun.shared.jadong() }   // 카메라 눈을 켠 채 안경을 쓰시면 저절로
        #endif
        let gan = Date().timeIntervalSince(sijakT)
        Nun.shared.sangtae { su, jinan, iyu in
            guard self.kyeojim else { return }
            let t = Int(gan)
            if t == 5 || t % 30 == 0 { Girok.shared.namgi("nun_jang", ["su": su, "jinan": Int(min(jinan, 999)), "iyu": iyu, "cho": t]) }
            // 장면이 4초 넘게 없음 — 한 번은 조용히 다시 열고, 그래도 없으면 알림
            if jinan > 4, t >= 4 {
                if !self.dasiYeon { self.dasiYeon = true; Girok.shared.namgi("nun_dasi", ["iyu": iyu]); Nun.shared.dasiYeolgi(); self.sijakT = Date() }
                else if !self.joyongAllim { self.joyongAllim = true; SoriEngine.shared.kkokMal("카메라에서 장면이 들어오지 않습니다. 다른 앱이 카메라를 쓰고 있지 않은지 보시고, 카메라 눈을 껐다가 다시 켜 주십시오.") }
                return
            }
            guard !SoriEngine.shared.malhaneunJung else { return }
            if self.bolSu == 0, gan >= 2.5 {
                // 켜고 나서 첫 대답 — 그사이 알린 것이 없으면 앞에 있는 것을 모아 말함
                self.bolSu = 1
                if self.saeT > self.sijakT { return }
                self.jigeumBoda { m in if self.kyeojim, self.saeT <= self.sijakT || self.majimak == m { SoriEngine.shared.kkokMal(m) } }
            }
            // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 「새로 보이는 것이 없습니다」를 뺌
        }
    }

    private func bakkwieosseum(_ malHagi: Bool) {
        NunMal.shared.biugi()
        saeT = Date()
        if kyeojim { matchugi() }
        if malHagi { SoriEngine.shared.kkokMal(gwansimMal) }
        Girok.shared.namgi("kameranun", ["gwansim": gwansim.rawValue, "chaek": chaek])
    }

    func bangeum(_ t: String) { majimak = t; saeT = Date(); joyongAllim = false }

    func dasiDeutgi() { SoriEngine.shared.kkokMal(majimak.isEmpty ? "아직 알려 드린 것이 없습니다." : majimak) }

    private var kkamkkamSijak: Date?
    private func balgiBoda(_ b: Double) {
        // 2.516.14 할일장 50 30초 넘게 캄캄하면(주머니·가방) 눈을 감음
        if kyeojim, b < -2.5 { if kkamkkamSijak == nil { kkamkkamSijak = Date() } else if let k = kkamkkamSijak, Date().timeIntervalSince(k) > 30 { kkamkkamSijak = nil; NunGwanri.gamgi("eodum", georeumDo: true); return } } else { kkamkkamSijak = nil }
        guard kyeojim, !jadongIda else { return }   // 늘 보는 눈은 주머니에 넣으셔도 말없이 쉼
        eodumSu = b < -2.5 ? eodumSu + 1 : 0
        if eodumSu >= 2, Date().timeIntervalSince(eodumT) > 30 {
            eodumT = Date()
            SoriEngine.shared.kkokMal("너무 어둡거나 카메라가 가려졌습니다.")
        }
    }

    private func salpigi() {
        // 2.515.0 빌드 10 늘 보는 눈 — 10분 말이 없어도 끄지 않음. 폰 카메라로 볼 때 전지가 20퍼센트 아래로 내려가면(충전 중이 아니면) 쉼
        if kyeojim, jadongIda {   // 2.516.14 걸을 때 저절로 뜬 눈
            let d = UIDevice.current
            d.isBatteryMonitoringEnabled = true
            if !Nun.shared.bakkatIneun, d.batteryState == .unplugged, d.batteryLevel >= 0, d.batteryLevel < 0.2 {
                kkeugi(malHagi: false)
                if !jeonjiAllim { jeonjiAllim = true; SoriEngine.shared.kkokMal("폰 전지가 20퍼센트 아래라 늘 보는 눈을 쉽니다. 눈 떠라고 하시면 다시 봅니다.") }
            }
            return
        }
        guard kyeojim, Date().timeIntervalSince(saeT) > 600 else { return }
        kkeugi(malHagi: false)
        SoriEngine.shared.kkokMal("10분 동안 알려 드린 것이 없어 카메라 눈을 껐습니다.")
    }

    // MARK: 지금 앞에 무엇이 — 눈에 들어온 것을 하나로 모아

    /// 「보는 대로 말해 줘」 — 아이폰이 「오는 대로」로 받아 적은 것도(12-20 17시 47분)
    static func boneunDaero(_ z: String) -> Bool {
        z.contains("보는대로") || z.contains("보이는대로") || ["앞에보자", "앞을보자", "앞에좀보자", "앞을좀보자", "앞에봐줘", "앞을봐줘", "앞에좀봐줘", "앞을좀봐줘", "앞에보여줘", "앞을보여줘", "앞에좀보여줘", "앞에봐", "앞을봐"].contains(z) || nunTteoMal(z) || (["오는대로", "모는대로", "부는대로"].contains(where: { z.hasPrefix($0) }) && (z.contains("말해") || z.contains("알려")))
            // 2.515.0 (261221, 이사장님 승인 「그래」) 「보이는 거 말해 줘」「뭐 있는 대로 얘기해 줘」가 말벗으로 가던 일
            || (z.count <= 14 && ["보이는거", "보이는것", "있는대로"].contains(where: { z.contains($0) }) && ["말해", "알려", "얘기", "이야기", "읽어"].contains(where: { z.contains($0) }))   // 「읽어」 261221 빌드 2
    }

    /// 2.515.0 빌드 7 (이사장님 12-23 18시 44분 「눈뜨자」, 18시 41분 「앞에 보여줘」를 못 알아듣던 일) 「눈 떠 줘」「길눈 떠」
    static func nunTteoMal(_ z: String) -> Bool { z.count <= 8 && ["눈뜨자", "눈떠", "눈을떠", "눈뜨", "눈을뜨", "눈좀떠"].contains(where: { z.contains($0) }) }
    /// 「눈 감아」「눈 감자」
    static func nunGamaMal(_ z: String) -> Bool { z.count <= 8 && ["눈감", "눈을감"].contains(where: { z.contains($0) }) }

    /// 카메라 눈이 켜져 있을 때의 「읽어」 — 메일·뉴스처럼 다른 것을 읽어 달라는 말은 뺌
    static func ilgiMal(_ z: String) -> Bool {
        z.count <= 12 && ["읽어", "읽으", "읽자", "읽을"].contains(where: { z.contains($0) })
            && !["메일", "뉴스", "기사", "문자", "공지", "일정", "날씨", "소식", "책읽기", "글자만", "글씨만", "시간", "짧게", "보통으로"].contains(where: { z.contains($0) })   // 2.516.19 「짧게 읽어 줘」는 말 길이
    }

    /// 지금 앞에 있는 글을 모두
    private func geulIlgeo(_ dap: @escaping (String) -> Void) {
        var kkeutnam = false
        let naegi: ([String]?) -> Void = { l in
            guard !kkeutnam else { return }
            kkeutnam = true
            Nun.shared.naga("hanjang")
            let m = (l ?? []).isEmpty ? "읽을 글자를 찾지 못했습니다. 폰을 글에서 두 뼘쯤 떼고 잠깐 멈춘 뒤 다시 읽어 줘라고 하십시오." : (l ?? []).prefix(40).joined(separator: ". ") + "."
            if !(l ?? []).isEmpty { self.majimak = m; self.saeT = Date() }
            Girok.shared.namgi("nun_ilgeo", ["jul": (l ?? []).count])
            #if targetEnvironment(simulator)
            NSLog("SIHUM 눈[읽어]: \(m)")
            #endif
            NunMal.shared.biugi()
            dap(m)
        }
        Nun.shared.deul("hanjang", gan: 30, jul: jul, jang: { j in
            let l = GeulIlgi.ilgi(j.px, j.bang).0
            DispatchQueue.main.async { naegi(l) }
        }) { ok in if !ok { naegi(nil) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { naegi(nil) }
    }

    func jigeumBoda(_ dap: @escaping (String) -> Void) {
        var kkeutnam = false
        let naegi: (String) -> Void = { m in
            guard !kkeutnam else { return }
            kkeutnam = true
            Nun.shared.naga("hanjang")
            if !m.isEmpty { self.majimak = m; self.saeT = Date() }
            #if targetEnvironment(simulator)
            NSLog("SIHUM 눈[모두 듣기]: \(m)")
            #endif
            dap(m.isEmpty ? "지금은 알아볼 만한 것이 없습니다. 폰을 조금 움직여 주십시오." : m)
        }
        Nun.shared.deul("hanjang", gan: 30, jul: jul, jang: { j in
            let m = BogiNun.moeugi(j)
            DispatchQueue.main.async { naegi(m) }
        }) { ok in if !ok { kkeutnam = true; Nun.shared.naga("hanjang"); dap("카메라를 열지 못했습니다.") } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { naegi("") }
    }

    static func moeugi(_ j: NunJang) -> String {
        var m: [String] = []
        let g = GeulIlgi.ilgi(j.px, j.bang).0
        var h = Hanmadi.salpyeoBogi(j.px, j.bang, geulMal: false)
            .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        // 글이 적힌 흰 종이를 하늘·구름·눈으로 잘못 보는 일이 있어, 글이 읽히면 그 말은 뺌
        if !g.isEmpty, ["하늘", "구름", "눈"].contains(where: { h.contains($0) }) { h = "" }
        if !h.isEmpty { m.append(h) }
        if let s = JipyeSaek.saekSem(j.px), !s.1 { m.append("가운데 색은 \(s.0)") }
        if !g.isEmpty { m.append("글자는 " + g.prefix(8).joined(separator: ", ")) }
        return m.isEmpty ? "" : m.joined(separator: ". ") + "."
    }

    /// 말로 시키실 때 — z 는 띄어쓰기를 뺀 말. 카메라 눈의 말이면 참
    func malMyeong(_ z: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        #if META_ANGYEONG
        if MetaNun.malBatgi(z) { dap("", false); return true }   // 2.515.0 「메타 안경 켜 줘」「모의 안경 켜 줘」「안경 꺼 줘」
        #endif
        if NunModeu.keunNunMureum(z) { dap(NunModeu.shared.keunNunDap(), false); return true }   // 2.516.17 「지금은 큰 눈이 보는 거니」 — 눈을 새로 뜨지 않음
        if NunModeu.mureum(z) { NunModeu.shared.dapHagi(); dap("", false); return true }   // 2.516.9 「무슨 모드」 — 눈을 새로 뜨지 않음
        if NunModeu.shared.malBatgi(z) {   // 빌드 12 「길이동모드」「상세모드」「자동모드」
            dap("", false)
            if !kyeojim { chaek = false; gwansim = .modu; kyeogi() }
            return true
        }
        let kkeum = ["그만", "멈춰", "꺼", "끄기", "감아"].contains { z.contains($0) }
        if (z.contains("카메라눈") && !z.contains("말소리") && kkeum) || BogiNun.nunGamaMal(z) {
            let ys = kyeojim
            TonghwaDwi.shared.chwiso()   // 직접 끄셨으면 통화 뒤에도 켜지 않음
            kkeugi(malHagi: false)
            dap(ys ? "카메라 눈을 감았습니다." : "카메라 눈은 꺼져 있습니다.", false); return true
        }
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 전체 읽기 — 「전체 읽어 줘」, 모으는 중의 「다 봤어」·「읽어 줘」, 긴 글의 「나머지 읽어 줘」
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 공간 보기 — 「여기 어떤 곳이야」, 「공간 설명해 줘」, 도시는 중의 「다 돌았어」
        let gb = GongganBogi.shared
        if gb.dolgo, z.count <= 12, z.contains("다돌") || z.contains("다봤") { dap("", false); gb.kkeutnaegi(); return true }
        if GongganBogi.mal(z) {
            if kyeojim { dap("", false); gb.sijak() } else { gb.yeyak = true; chaek = false; yeolgi(dap) }
            return true
        }
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 15시 2분) 멀리·가까이·넓게·좁게 — 카메라 눈이 꺼져 있으면 켜면서
        if let n = BogiNun.neolbiMal(z) {
            Nun.shared.neolbiBakkugi(n, mal: kyeojim)
            if kyeojim { dap("", false) } else { chaek = false; gwansim = .modu; yeolgi(dap) }
            return true
        }
        // 2.516.12 (이사장님 12-28 10시 41분) 커서 따라 읽기 — 「커서 따라 읽어 줘」「마우스 따라 읽어 줘」, 끄기는 「커서 그만」·「모두 봐 줘」
        if KeoseoIlgi.mal(z) {
            if kkeum { if gwansim == .keoseo { gwansimBakkugi(.modu, malHagi: false) }; dap("커서 따라 읽기를 껐습니다.", false); return true }
            if kyeojim, gwansim == .keoseo, z.contains("찾") { KeoseoIlgi.shared.dasiChatgi(); dap("", false); return true }   // 2.516.19
            if kyeojim { gwansimBakkugi(.keoseo); dap("", false) } else { chaek = false; gwansim = .keoseo; yeolgi(dap) }
            return true
        }
        if gwansim == .keoseo, kyeojim, BogiNun.ilgiMal(z) { KeoseoIlgi.shared.dasiIlgi(); dap("", false); return true }
        let jc = JeoncheIlgi.shared
        if jc.moeuneun, z.count <= 12, z.contains("다봤") || z.contains("읽어") { dap("", false); jc.kkeutnaegi(); return true }
        if z.contains("나머지읽") || z.contains("나머지도읽") { dap("", false); jc.daeum(); return true }
        if JeoncheIlgi.mal(z) {
            if kyeojim { dap("", false); jc.sijak() } else { jc.yeyak = true; chaek = false; yeolgi(dap) }
            return true
        }
        // 2.514.0 (261220, 이사장님 17시 40분 「글씨가 보인다 해서 읽으라 해도 읽지는 않는데」) 「읽어」만 하셔도 앞의 글을 모두 읽음
        if BogiNun.ilgiMal(z) {
            // 2.516.10 대답하는 동안 장면 말을 멈추고, 대답은 말씀에 대한 대답으로(놓치지 않게)
            if kyeojim { NunMal.shared.daedapKkaji = Date().addingTimeInterval(12); geulIlgeo { m in NunMal.shared.daedapKkaji = Date().addingTimeInterval(4); dap(m, false) }; return true }
            if Hanmadi.shared.kyeojim || SaramGamji.shared.kyeojim || SangpumIlgi.shared.kyeojim || JipyeSaek.shared.kyeojim { chaek = false; gwansim = .geul; yeolgi(dap); return true }
        }
        if z.contains("책읽기") {
            if kkeum { chaekBakkugi(false); dap("", false) } else { chaek = true; yeolgi(dap) }
            return true
        }
        // 2.512.0 (261220, 14시 33분 「보고 있어」를 못 알아듣던 일)
        // 2.514.0 (12-20 15시 「앞에 보자」·「뭐가 보이니」가 말벗으로 가던 일) 꺼져 있으면 바로 켬
        if !kyeojim, z.count <= 12, z.contains("뭐가보이") || z.contains("무엇이보이") { chaek = false; gwansim = .modu; yeolgi(dap); return true }
        if z.count <= 12, ["보고있", "보이니", "보이냐", "잘보여", "보고는있", "보는중"].contains(where: { z.contains($0) }) {
            guard kyeojim else { dap("카메라 눈은 꺼져 있습니다. 보는 대로 알려 줘라고 하시면 켭니다.", false); return true }
            jigeumBoda { m in dap("", false); SoriEngine.shared.kkokMal("네, 보고 있습니다. " + m) }
            return true
        }
        // 2.516.17 할일장 43 ② 「화각 재 줘」 — A4 종이로 이 폰 카메라가 30센티미터에서 보는 넓이를 잼. 재는 중 「그만」이면 멈춤
        if HwagakJaegi.shared.dolda, z.count <= 8, ["그만", "취소", "멈춰"].contains(where: { z.contains($0) }) { dap("", false); HwagakJaegi.shared.kkeut("화각 재기를 그만둡니다."); return true }
        if HwagakJaegi.mal(z) { dap("", false); HwagakJaegi.shared.sijak(); return true }
        // 2.515.0 빌드 11 「자세히 봐 줘」 — 큰 눈이 빠른 모델로 자세히(눈이 감겨 있으면 뜨고)
        if z.count <= 14, ["자세히봐", "자세히보여", "자세히알려", "자세히말해", "자세하게봐", "자세하게알려"].contains(where: { z.contains($0) }) {
            guard KeunNun.shared.sseulSu else { return false }
            dap("", false)
            if !kyeojim { chaek = false; gwansim = .modu; kyeogi() }
            KeunNun.shared.jasehi()
            SoriEngine.shared.kkokMal("자세히 봅니다.")
            return true
        }
        let yeol = BogiNun.boneunDaero(z) || (z.contains("카메라눈") && !z.contains("말소리"))
        if yeol { chaek = false; gwansim = malGwansim(z) ?? .modu; yeolgi(dap); return true }
        if !kyeojim {
            // 2.514.0 (261220, 이사장님 17시 28분 「뭐가 보여」) 한마디 설명만 켜고 말이 없을 수 있던 것 — 카메라 눈을 떠서 곧 앞에 있는 것을 말함
            if ["뭐가보여", "무엇이보여", "뭐보여", "이게뭐", "이거뭐"].contains(where: { z.contains($0) }) { chaek = false; gwansim = .modu; yeolgi(dap); return true }
            // 꺼져 있어도 「글자만 읽어 줘」「사람만 알려 줘」「물건만 봐 줘」면 그것만 보게 엶
            guard let g = malGwansim(z), g != .modu, ["읽", "알려", "봐", "보여"].contains(where: { z.contains($0) }) else { return false }
            chaek = false; gwansim = g; yeolgi(dap); return true
        }
        if let g = malGwansim(z) { gwansimBakkugi(g); dap("", false); return true }
        // 빌드 12 「뭐가 보여」를 「뭐가 뭐야」로 잘못 알아들어 곳 찾기로 넘어가 카메라 눈이 감기던 것(12-24 14시 31분) — 눈이 떠 있으면 같은 말로
        if ["뭐가보여", "무엇이보여", "뭐보여", "이게뭐", "이거뭐", "앞에뭐", "눈에들어"].contains(where: { z.contains($0) }) || (z.count <= 6 && ["뭐가뭐야", "뭐가뭐", "뭐가보", "뭐가 뭐"].contains(where: { z.hasPrefix($0) })) {
            if KeunNun.shared.kyeojim { dap("", false); KeunNun.shared.mureum(); return true }   // 2.515.0 빌드 11 큰 눈이 바로 한 장
            jigeumBoda { m in dap("", false); SoriEngine.shared.kkokMal(m) }
            return true
        }
        return false
    }

    /// 보는 넓이 말 — z 는 띄어쓰기를 뺀 말
    static func neolbiMal(_ z: String) -> Nun.Neolbi? {
        guard z.count <= 12 else { return nil }
        for (k, n) in [("멀리", Nun.Neolbi.meolli), ("먼곳", .meolli), ("먼데", .meolli), ("가까이", .botong), ("가깝게", .botong), ("가까운데", .botong), ("보통으로", .botong), ("넓게", .neolge), ("좁게", .gakkapge)]
        where z.contains(k + "봐") || z.contains(k + "보") || z.contains(k + "를봐") || z.contains(k + "을봐") { return n }
        return nil
    }

    private func malGwansim(_ z: String) -> Gwansim? {
        if z.contains("글자만") || z.contains("글씨만") { return .geul }
        if z.contains("사람만") { return .saram }
        if z.contains("물건만") || z.contains("상품만") { return .mulgeon }
        if z.contains("모두봐") || z.contains("모두보") || z.contains("다봐") || z.contains("모두알려") { return .modu }
        return nil
    }

    private func yeolgi(_ dap: @escaping (String, Bool) -> Void) {
        // 2.516.19 (할일장 대클 269번, 이사장님 12-31 21시 4분 「눈 떠」에 아무 말이 없던 일) 길눈이 화면 뒤에 있으면 아이폰이 카메라를 못 열게 막음 — 까닭과 하실 일을 말함
        if !kyeojim, UIApplication.shared.applicationState == .background, !Nun.shared.bakkatIneun, !KameraNunIl.angyeongSseum {
            chaek = false; gwansim = .modu; JeoncheIlgi.shared.yeyak = false; GongganBogi.shared.yeyak = false
            Girok.shared.namgi("nun_dwi_mothaem", [:])
            dap("길눈이 화면에 없어 카메라를 켤 수 없습니다. 폰 잠금을 풀고 길눈을 여신 뒤 다시 말씀해 주십시오.", false)
            return
        }
        dap("", false)   // 카메라가 켜지면 「카메라 눈을 떴습니다」로 알림
        if kyeojim { bakkwieosseum(true); return }
        TabGil.shared.tab = 1
        DulreoGil.shared.path = NavigationPath()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { DulreoGil.shared.path.append(DulreoHwamyeon.nun) }
    }
}

// MARK: - 화면 — 둘러보기 탭의 카메라 눈

struct NunNeolbiGoreum: View {
    @ObservedObject private var n = Nun.shared
    var body: some View {
        Picker("보는 넓이", selection: Binding(get: { n.neolbi }, set: { n.neolbiBakkugi($0) })) {
            ForEach(Nun.Neolbi.allCases, id: \.self) { Text($0.ireum).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("보는 넓이")
    }
}

struct BogiView: View {
    @ObservedObject private var b = BogiNun.shared
    @ObservedObject private var s = Seoljeong.shared
    @ObservedObject private var jc = JeoncheIlgi.shared
    @ObservedObject private var gb = GongganBogi.shared
    @AccessibilityFocusState private var chojeom: Bool

    @ObservedObject private var nun = Nun.shared   // 2.516.10 보고 있는 장면
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // 2.516.10 (이사장님 12-27 21시 45분·48분) 화면에 아무것도 없어 무엇을 보는지 알 수 없던 일 — 보고 있는 장면과 마지막으로 알린 말을 크게
                if b.kyeojim {
                    if let im = nun.bogiSajin {
                        Image(uiImage: im).resizable().scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: 280)
                            .background(Color.black)
                            .accessibilityHidden(true)
                    }
                    if !b.majimak.isEmpty {
                        Text(b.majimak).font(.title.weight(.bold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8).background(Color.yellow.opacity(0.25))
                            .accessibilityLabel("마지막으로 알린 것 — \(b.majimak)")
                    }
                }
                Button(b.kyeojim ? "멈추기 — 보는 중" : "이어 보기 — 카메라 눈 뜨기") { if b.kyeojim { TonghwaDwi.shared.chwiso(); b.kkeugi() } else { b.kyeogi() } }
                    .buttonStyle(KeunDanchu())
                    .accessibilityFocused($chojeom)
                Button("지금 앞에 무엇이 있는지 모두 듣기") { b.jigeumBoda { SoriEngine.shared.kkokMal($0) } }
                    .buttonStyle(KeunDanchu())
                Button(jc.moeuneun ? "다 봤습니다 — 모은 글 읽기" : "전체 읽기 — 책자를 훑으면 모아서 읽어 드립니다") {
                    if jc.moeuneun { jc.kkeutnaegi() } else if b.kyeojim { jc.sijak() } else { jc.yeyak = true; b.kyeogi() }
                }
                    .buttonStyle(KeunDanchu())
                Button(gb.dolgo ? "다 돌았습니다 — 공간 설명 듣기" : "공간 보기 — 한 바퀴 도시면 어느 쪽에 무엇이 있는지 알려 드립니다") {
                    if gb.dolgo { gb.kkeutnaegi() } else if b.kyeojim { gb.sijak() } else { gb.yeyak = true; b.kyeogi() }
                }
                    .buttonStyle(KeunDanchu())
                Button("방금 알린 것 다시 듣기") { b.dasiDeutgi() }
                    .buttonStyle(KeunDanchu())
                // 2.516.12 커서 따라 읽기 단추
                Button(b.gwansim == .keoseo ? "커서 따라 읽기 끄기 — 모두 보기로" : "커서 따라 읽기 — 모니터에서 커서와 마우스가 가는 줄만 읽기") {
                    if b.gwansim == .keoseo { b.gwansimBakkugi(.modu) } else if b.kyeojim { b.gwansimBakkugi(.keoseo) } else { b.keoseoRoKyeogi() }
                }
                    .buttonStyle(KeunDanchu())
                Text("보고 싶은 것").font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Picker("보고 싶은 것", selection: Binding(get: { b.gwansim }, set: { b.gwansimBakkugi($0) })) {
                    ForEach(BogiNun.Gwansim.allCases, id: \.self) { Text($0.ireum).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle(isOn: Binding(get: { b.chaek }, set: { b.chaekBakkugi($0) })) { Text("책 읽기 — 끊지 않고 차례로").font(.title3.weight(.semibold)) }
                    .padding(.horizontal, 4).frame(minHeight: 60)
                Text("보는 넓이").font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
                NunNeolbiGoreum()
                #if META_ANGYEONG
                MetaNunDanchu()   // 2.515.0 메타 안경을 눈으로(이사장님 승인 261221 「그래」)
                #endif
                Toggle(isOn: $s.kameraMal) { Text("카메라 눈 말소리").font(.title3.weight(.semibold)) }
                    .padding(.horizontal, 4).frame(minHeight: 60)
                Text("한 가지만 자세히 보기").font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
                NavigationLink(value: DulreoHwamyeon.geulIlgi) { Text("즉석 글자 읽기 — 카메라를 대면 글자를 곧바로 읽어 드립니다") }   // 2.16.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.gariki) { Text("가리키고 말하기 — 손가락으로 가리킨 단추의 글자를 읽어 드립니다") }   // 2.17.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.saram) { Text("사람 감지 — 앞의 사람을 방향과 걸음 수로 알려 드립니다") }   // 2.18.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.apgeori) { Text("앞 거리 재기 — 두 렌즈로 앞의 물건까지 몇 걸음인지 알려 드립니다") }   // 2.515.0 빌드 8
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.sangpum) { Text("상품 바코드 읽기 — 상품을 카메라에 돌려 대면 이름을 읽어 드립니다") }   // 2.20.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.jipye) { Text("지폐와 색깔 알아보기 — 옷과 물건의 색, 지폐가 얼마짜리인지 알려 드립니다") }   // 2.21.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.bit) { Text("빛 알아보기 — 불이 켜졌는지, 창이 어느 쪽인지 소리 높낮이로 알려 드립니다") }   // 2.22.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.hanmadi) { Text("한마디 설명 — 인터넷 없이 카메라 앞을 한마디로 알려 드립니다") }   // 2.23.0
                    .buttonStyle(KeunDanchu())
                NavigationLink(value: DulreoHwamyeon.anmyeon) { Text("안면인식 — 카메라 앞의 사람을 알려 드립니다") }
                    .buttonStyle(KeunDanchu())
                DisclosureGroup("알아 두실 것 펼치기") {
                    Text("화면을 여시면 카메라가 바로 켜지고, 폰 뒤쪽 카메라가 향하는 곳의 글자, 사람, 지폐와 카드, 상품 바코드, 물건을 보는 대로 알려 드립니다. 다른 곳을 보셨다가 다시 보시면 또 말합니다. 전체 읽기를 누르시고 책자를 천천히 훑으시면 모아서 처음부터 끝까지 읽어 드립니다. 여러 가지가 함께 보이면 다가오는 사람, 사람, 지폐, 상품, 글자, 물건 차례로 하나씩 말합니다. 글을 읽다가 폰을 다른 곳으로 돌리시면 읽던 글을 멈추고 새로 보이는 것을 알려 드립니다. 보고 싶은 것에서 글자만, 사람만, 물건만을 고르시면 그것만 알립니다. 책 읽기를 켜시면 글을 끊지 않고 끝까지 읽고, 다 읽으면 다음 쪽으로 넘기시라고 알립니다. 보는 넓이는 넓게, 보통, 좁게, 멀리 가운데 고르십시오. 아래의 한 가지만 자세히 보기에는 가리키고 말하기, 빛 알아보기처럼 따로 쓰시는 기능이 있습니다. 말로는 보는 대로 알려 줘, 글자만 읽어 줘, 사람만 알려 줘, 모두 봐 줘, 뭐가 보여, 책 읽기, 넓게 봐 줘, 카메라 눈 꺼라고 하시면 됩니다. 10분 동안 새로 보이는 것이 없거나 이 화면을 떠나시면 카메라를 끕니다. 사진은 담지도 보내지도 않습니다. 상품 이름을 찾을 때만 바코드 번호를 인터넷으로 보냅니다.")
                        .font(.body)
                }
                .font(.title3)
            }
            .padding()
        }
        .sokHwamyeon("카메라 눈")
        .onAppear {
            b.kyeogi()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { chojeom = true }
        }
        .onDisappear { if !(b.jadongIda && NunGwanri.georeumJung) { b.kkeugi(malHagi: false) } }   // 2.516.14 걷는 중 저절로 뜬 눈만 화면을 떠나도 계속 봄   // 2.515.0 빌드 10 늘 보는 눈은 화면을 떠나도 계속 봄
    }
}

#if targetEnvironment(simulator)
/// 흉내 기계 시험용 눈 — 카메라가 없는 기계에 글이 적힌 그림을 장면으로 넣음. 폰 밖의 눈(원샷·안경)을 끼우는 문도 함께 시험됨
final class SihumNun: NunBakkat {
    static let shared = SihumNun()
    let ireum = "시험"
    private var sigye: Timer?
    private var n = 0
    private let jangmyeon = [[], [], [], [], ["제기동 약국", "평일 오전 9시부터"], ["제기동 약국", "평일 오전 9시부터", "일요일은 쉽니다"], ["한국은행", "50000", "오만원"], ["엘리베이터", "지하 1층"]]
    func kyeogi(_ kkeut: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            self.n = 0
            self.sigye?.invalidate()
            self.sigye = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in
                let i = min(self.n / 25, self.jangmyeon.count - 1)   // 5초마다 다음 장면
                self.n += 1
                if let p = SihumNun.geurim(self.jangmyeon[i]) { Nun.shared.neoki(p, bang: .up, sijya: 63) }
            }
            kkeut(true)
        }
    }
    func kkeugi() { DispatchQueue.main.async { self.sigye?.invalidate(); self.sigye = nil } }
    static func geurim(_ l: [String]) -> CVPixelBuffer? {
        var pb: CVPixelBuffer?
        let w = 1080, h = 1440
        CVPixelBufferCreate(nil, w, h, kCVPixelFormatType_32BGRA, [kCVPixelBufferCGImageCompatibilityKey: true, kCVPixelBufferCGBitmapContextCompatibilityKey: true] as CFDictionary, &pb)
        guard let p = pb else { return nil }
        CVPixelBufferLockBaseAddress(p, []); defer { CVPixelBufferUnlockBaseAddress(p, []) }
        guard let c = CGContext(data: CVPixelBufferGetBaseAddress(p), width: w, height: h, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(p), space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        c.setFillColor(UIColor.white.cgColor); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
        c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(c)
        for (i, t) in l.enumerated() { (t as NSString).draw(at: CGPoint(x: 120, y: 360 + i * 180), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 90), .foregroundColor: UIColor.black]) }
        UIGraphicsPopContext()
        return p
    }
}
#endif
