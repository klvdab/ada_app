// AI 안경 시험 아이폰 — 카메라 눈 (0.3.0판, 빌드 261212-AG5, 새방클, 이사장님 승인 2026-12-09 「1」)
// 이사장님 말씀(2026-12-09): 길눈에 있는 찾기와 말 명령이 안경 앱에 빠졌다 — 하나도 빠짐없이 넣을 것.
// 길눈 카메라 눈 여덟 가지를 이 앱의 카메라 한 대(Kamera) 위에 옮김. 셈은 NunSem(길눈 셈 그대로).
//  1. 찾는 글자로 길잡기 — 「105호 찾아 줘」「화장실 표지 찾아 줘」「약국 찾아 줘」(길눈 2.128.0)
//  2. 문 찾기 — 「문 찾아 줘」(길눈 2.15.0, 문을 알아보는 공간 셈 때문에 그동안만 카메라를 문 찾기에 넘김)
//  3. 가리키고 말하기 — 「가리키는 거 읽어 줘」(길눈 2.17.0)
//  4. 지폐와 색깔 — 「지폐 알려 줘」「얼마짜리야」「무슨 색이야」「색깔 알려 줘」(길눈 2.21.0)
//  5. 빛 알아보기 — 「빛 알려 줘」「밝은 쪽 찾아 줘」「불 켜져 있어」(길눈 2.22.0)
//  6. 상품 바코드 — 「바코드 읽어 줘」「무슨 상품이야」(길눈 2.20.0)
//  7. QR — 「QR 찾아 줘」「큐알」(길눈 2.13.0)
//  8. 한마디 설명 — 「이게 뭐야」「뭐가 보여」「한마디 설명」(길눈 2.23.0)
//  10. 발 앞 계단·턱 알림 — 「발 앞 알려 줘」「계단 알려 줘」「턱 알려 줘」(길눈 2.24.0, 라이다가 있는 프로 폰. 이사장님 말씀 2026-12-10
//      「내 폰은 안 되더라도 넣어야지. 다른 사람이 혜택을 보지」 — 안전 경고라 말소리를 꺼도 늘 알림, 20분 동안 알릴 것이 없으면 끔)
//  9. 카메라 눈은 한 번에 한 가지만(길눈과 같음) — 하나를 켜면 다른 카메라 눈과 보는 대로 읽기·글자 바로 읽기·사람 알림을 끄고 한 줄로 알림.
//     「그만」「카메라 그만」「찾기 그만」으로 끔. 5분 동안 새로 알릴 것이 없으면 저절로 끔(길눈과 같음, 폰 살림).
// 폰 안에서만 셈하며 사진은 담지도 보내지도 않음.
import AVFoundation
import ARKit
import Vision
import UIKit

enum KameraIl: String {
    case geulChatgi, mun, gariki, jipye, bit, barcode, yak, qr, hanmadi, teok

    var ireum: String {
        switch self {
        case .geulChatgi: return "찾는 글자로 길잡기"
        case .mun: return "문 찾기"
        case .gariki: return "가리키고 말하기"
        case .jipye: return "지폐와 색깔 알아보기"
        case .bit: return "빛 알아보기"
        case .barcode: return "상품 바코드 읽기"
        case .yak: return "알약 글자 읽기"
        case .qr: return "QR 찾기"
        case .hanmadi: return "한마디 설명"
        case .teok: return "발 앞 계단·턱 알림"
        }
    }

    var sijakMal: String {
        switch self {
        case .geulChatgi: return ""
        case .mun: return "폰을 가슴 앞에 세워 들고 천천히 걸으십시오. 문이 보이면 몇 시 방향, 몇 걸음인지 알려 드립니다."
        case .gariki: return "읽고 싶은 글자를 검지로 가리켜 주십시오. 손가락과 글자가 함께 보이게 폰을 한 뼘 반쯤 떨어뜨려 주십시오."
        case .jipye: return "폰 뒤쪽 카메라를 지폐나 옷에 한 뼘쯤 떨어뜨려 대 주십시오. 지폐는 숫자가 보이는 쪽을 카메라로 향해 주십시오."
        case .bit: return "밝을수록 높은 소리가 납니다. 폰을 천천히 돌려 보십시오."
        case .barcode: return "상품을 카메라 앞에서 천천히 돌려 주십시오. 바코드를 찾으면 확신음과 함께 상품 이름을 읽어 드립니다."
        case .yak: return "알약 한 알을 밝은 곳 손바닥이나 흰 종이 위에 놓고, 폰을 한 뼘쯤 떨어뜨려 알약 바로 위에서 비춰 주십시오. 새겨진 글자가 위로 오게 뒤집어 가며 비추면 됩니다."
        case .qr: return "QR이 있을 만한 곳을 천천히 비춰 주십시오."
        case .hanmadi: return "카메라를 물건이나 둘레로 향해 주십시오. 바뀔 때마다 한마디로 알려 드립니다."
        case .teok: return "폰을 가슴 앞에 들고 카메라가 앞쪽 바닥을 보도록 조금 숙여 주십시오. 지팡이와 함께 쓰십시오."
        }
    }
}

final class KameraNun: NSObject, ARSessionDelegate {
    static let shared = KameraNun()

    /// 지금 하는 카메라 눈(메인에서만 바꿈)
    private(set) var il: KameraIl? = nil
    /// 카메라 줄(vq)에서 읽는 지금 일 — 메인이 바꿀 때 함께 바꿈
    private var ilJul: KameraIl? = nil
    /// 말할 것(말, 바로 끼어들 것)
    var malhae: ((String, Bool) -> Void)?
    /// 켜고 끌 때 화면에 알림
    var bakkwim: ((KameraIl?, String) -> Void)?
    /// 카메라 눈 말소리 — 끄면 찾았을 때·도착 같은 큰 알림과 소리만(길눈 2.89.0과 같음)
    var malSori: Bool = UserDefaults.standard.object(forKey: "aigrNunMal") as? Bool ?? true {
        didSet { UserDefaults.standard.set(malSori, forKey: "aigrNunMal") }
    }
    /// 빛 알아보기 높낮이 소리(길눈 2.89.0과 같음)
    var nopnaji: Bool = UserDefaults.standard.object(forKey: "aigrBitNopnaji") as? Bool ?? true {
        didSet { UserDefaults.standard.set(nopnaji, forKey: "aigrBitNopnaji") }
    }
    /// 폰이 뜨거우면 2(Jaewon 이 Jeukssi 와 함께 바꿈)
    var baesu: Double = 1
    /// 마지막으로 알린 것(「다시 들려줘」)
    private(set) var majimak = ""

    private let jq = DispatchQueue(label: "aigr.kameranun")
    private var bappeum = false
    private var majimakT = Date.distantPast
    private var saeT = Date()
    private var sigye: Timer?
    private var player: AVAudioPlayer?
    private var ttilPlayer: AVAudioPlayer?

    // MARK: 켜기·끄기(메인)

    /// 카메라 눈 켜기 — 다른 카메라 눈은 끔(카메라 눈은 한 번에 한 가지만)
    func kyeogi(_ i: KameraIl, chatneun: (String, [String])? = nil) {
        // 0.4.4 (261217 새방클, 이사장님 승인) 모의 안경이 폰 뒤 카메라를 쓰는 동안 문 찾기·발 앞 알림이 카메라를 빼앗지 않게
        if (i == .mun || i == .teok) && Kamera.shared.angyeongJung && Kamera.shared.angyeongMoui {
            mal("모의 안경이 폰 뒤 카메라를 쓰고 있어 \(i.ireum)는 지금 쓸 수 없습니다. 모의 안경을 끈 뒤 다시 말씀해 주십시오.", true)
            Girok.shared.namgi("kameranun_makhim", ["il": i.rawValue, "moui": true])
            return
        }
        let ap = il
        if ap != nil && ap != i { kkeugi(malHagi: false) }
        if ap == i && i != .geulChatgi { mal("이미 \(i.ireum) 중입니다. 그만하시려면 그만이라고 말씀하십시오.", true); return }
        il = i
        ilJul = i
        saeT = Date()
        chogihwa()
        if let c = chatneun { chatgiNeoki(c.0, c.1) }
        bakkwim?(i, "")
        Girok.shared.namgi("kameranun", ["il": i.rawValue, "on": true])
        if i == .mun { munSijak() }
        else if i == .teok { teokSijak() }
        else if i == .geulChatgi { if chatneun == nil { mal("찾는 글자 없이 보이는 글자를 모두 읽습니다. 찾으실 글자가 있으면 105호 찾아 줘처럼 말씀하십시오.", true) } }
        else { mal(i.ireum + "를 켭니다. " + i.sijakMal, true) }
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.salpigi() }
    }

    func kkeugi(malHagi: Bool = true) {
        guard let i = il else { return }
        if i == .mun || i == .teok { munKkeugi() }
        if i == .geulChatgi { Girok.shared.namgi("geul_chatgi_kkeut", ["mok": chatneun ?? "", "chajeum": chatChajeumT != .distantPast]) }
        il = nil
        ilJul = nil
        sigye?.invalidate(); sigye = nil
        jq.async { self.chatKeys = [] }
        chatneun = nil
        bakkwim?(nil, "")
        Girok.shared.namgi("kameranun", ["il": i.rawValue, "on": false])
        if malHagi { mal(i.ireum + "를 껐습니다.", true) }
    }

    func dasiDeutgi() {
        if !majimak.isEmpty { malhae?(majimak, true) }
        else if let i = il { malhae?(i.ireum + " 중입니다. 아직 알려 드린 것이 없습니다.", true) }
    }

    /// 5분 동안 새로 알린 것이 없으면 끔(길눈과 같음 — 배터리)
    private func salpigi() {
        guard let i = il else { return }
        if i == .teok {
            // 앞쪽 바닥이 15초 넘게 안 보이면 숙이기를 청함(길눈과 같음)
            if Date().timeIntervalSince(teokGyeolT) > 15 { teokGyeolT = Date(); mal("앞쪽 바닥이 잘 보이지 않습니다. 폰을 조금 더 아래로 숙여 주십시오.") }
        }
        guard Date().timeIntervalSince(saeT) > (i == .teok ? 1200 : 300) else { return }
        kkeugi(malHagi: false)
        mal((i == .teok ? "20분" : "5분") + " 동안 새로 알려 드릴 것이 없어 \(i.ireum)를 껐습니다.", true)
    }

    // MARK: 장면 받기(카메라 줄) — Kamera 가 장면마다 부름

    /// bv: 카메라가 사진에 붙인 장면 밝기(빛 알아보기에서만)
    func jangmyeon(_ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation, _ bv: Double?) {
        guard let i = ilJul, i != .mun, i != .teok, !bappeum else { return }
        let ganggyeok: Double
        switch i {
        case .geulChatgi: ganggyeok = chatKeys.isEmpty ? 1 : 0.5
        case .gariki, .jipye, .yak: ganggyeok = 0.5
        case .bit: ganggyeok = 0.4
        case .barcode, .qr: ganggyeok = 0.3
        case .hanmadi: ganggyeok = 1
        case .mun, .teok: ganggyeok = 0.5
        }
        guard Date().timeIntervalSince(majimakT) >= ganggyeok * baesu else { return }
        majimakT = Date()
        bappeum = true
        jq.async { autoreleasepool { self.salpyeoBogi(i, pb, bh, bv) }; self.bappeum = false }
    }

    var bitJung: Bool { ilJul == .bit }
    /// 문 찾기·발 앞 알림처럼 카메라를 혼자 쓰는 중인가
    var kameraHonja: Bool { il == .mun || il == .teok }

    private func salpyeoBogi(_ i: KameraIl, _ pb: CVPixelBuffer, _ bh: CGImagePropertyOrientation, _ bv: Double?) {
        switch i {
        case .geulChatgi: geulJang(pb, bh)
        case .gariki: garikiJang(pb, bh)
        case .jipye: jipyeJang(pb, bh)
        case .bit: if let b = bv ?? NunSem.jeomBalgi(pb) { DispatchQueue.main.async { self.bitAllida(b) } }
        case .barcode: barcodeJang(pb, bh)
        case .yak: yakJang(pb, bh)
        case .qr: qrJang(pb, bh)
        case .hanmadi: hanmadiJang(pb, bh)
        case .mun, .teok: break
        }
    }

    // MARK: 말·소리

    /// 말하기 — 크게 알릴 것(sseuGi)은 카메라 눈 말소리를 꺼도 말함
    private func mal(_ t: String, _ sseuGi: Bool = false) {
        if !malSori && !sseuGi { return }
        majimak = t
        malhae?(t, sseuGi)
    }

    private func hwaksin() { sori([(880, 0.07), (0, 0.03), (1320, 0.09)]) }
    /// 0.4.1 사람 알림 확신음(길눈 사람 감지와 같은 쓰임) — Jeukssi 가 부름(메인)
    func hwaksinUlrim() { hwaksin() }
    private func dochak() { sori([(660, 0.1), (880, 0.1), (1320, 0.18)]) }
    private func tteolim(_ sege: Bool) {
        if sege { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        else { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    }

    private func sori(_ jogak: [(Double, Double)]) {
        Sori.shared.jariYeolgi()
        player = try? AVAudioPlayer(data: KameraNun.wav(jogak))
        player?.volume = 0.7 * SoriJurim.shared.gyesu   // 0.4.3 (261217) 만지면 10%
        player?.play()
    }

    /// 짧은 소리 만들기(길눈 SoriEngine.wav 와 같음)
    static func wav(_ jogak: [(Double, Double)]) -> Data {
        let sr = 22050.0
        var samples: [Int16] = []
        for (f, len) in jogak {
            let n = Int(sr * len)
            for i in 0..<n {
                if f == 0 { samples.append(0); continue }
                let env = min(1.0, Double(min(i, n - i)) / (sr * 0.01))
                let v = sin(2 * Double.pi * f * Double(i) / sr) * 0.5 * env
                samples.append(Int16(v * 32767))
            }
        }
        var d = Data()
        func u32(_ v: UInt32) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        let bytes = UInt32(samples.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + bytes); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1)
        u32(UInt32(sr)); u32(UInt32(sr) * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(bytes)
        for s in samples { var x = s.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        return d
    }

    private func chogihwa() {
        majimak = ""
        // 글자
        chatChajeumT = .distantPast; chatBoinT = .distantPast; chatMalT = .distantPast; chatJeongmyeonT = .distantPast
        chatAnnaeSu = 0; chatJigeumSi = 0; chatNochim = false; chatSijakT = Date()
        geulMalhan = [:]
        // 가리키기
        sonBoim = false; sonCheot = true; sonT = .distantPast; sonEopT = Date(); sonEopMalSu = 0; sonEopMalT = .distantPast
        sonBoimMalT = .distantPast; garikiMalhan = ""; geulEopMal = false
        // 지폐·색
        donT = [:]; donMalT = .distantPast; apSaek = ""; malSaek = ""; saekT = .distantPast; eodumT = .distantPast
        // 빛
        bitGirok = []; apDangye = ""; malDangye = ""; bitMalT = .distantPast; bitGajangT = .distantPast; bitKyeogiT = Date()
        // 바코드·QR·한마디
        beonhoT = [:]; chatneunJung = false; qrT = [:]; hanMalT = .distantPast; hanMalhan = ""
        jq.async { self.apJul = []; self.chatApBoim = false; self.apGariki = ""; self.apDon = ""; self.jipyeBeon = 0; self.apHan = "" }
    }

    // MARK: 1. 찾는 글자로 길잡기 + 찾는 글자 없이 보이는 글자 읽기(길눈 GeulIlgi)

    private(set) var chatneun: String? = nil
    private var chatKeys: [String] = []     // jq 에서 읽음
    private var chatApBoim = false          // jq
    private var apJul: Set<String> = []     // jq
    private var chatSijakT = Date()
    private var chatChajeumT = Date.distantPast
    private var chatBoinT = Date.distantPast
    private var chatMalT = Date.distantPast
    private var chatJeongmyeonT = Date.distantPast
    private var chatAnnaeSu = 0
    private var chatJigeumSi = 0
    private var chatNochim = false
    private var geulMalhan: [String: Date] = [:]

    /// 「105호 찾아 줘」처럼 — 이미 켜져 있으면 찾는 글자만 바꿈
    func chatgi(_ ireum: String, _ keys: [String]) {
        let ks = keys.map { NunSem.ttuk($0) }.filter { !$0.isEmpty }
        guard !ks.isEmpty else { return }
        if il == .geulChatgi { chogihwa(); chatgiNeoki(ireum, ks); return }
        kyeogi(.geulChatgi, chatneun: (ireum, ks))
    }

    private func chatgiNeoki(_ ireum: String, _ ks: [String]) {
        jq.async { self.chatKeys = ks; self.chatApBoim = false }
        chatneun = ireum
        chatSijakT = Date()
        saeT = Date()
        mal("\(ireum)을 찾습니다. 폰을 가슴 앞에 세워 들고 천천히 9시에서 3시 쪽으로 비춰 주십시오. 보이면 시계 방향으로 알려 드립니다.", true)
        Girok.shared.namgi("geul_chatgi", ["mok": ireum])
    }

    private func geulJang(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        let ks = chatKeys
        if !ks.isEmpty {
            // 한글·숫자가 든 글자는 정확 모드에서만 읽힘(빠른 모드는 한글을 읽지 못함) — 영문만일 때만 빠른 모드
            let jeonghwak = ks.contains { $0.range(of: "[0-9가-힣]", options: .regularExpression) != nil }
            let hang = NunSem.ilgiCheol(px, bh, jeonghwak ? .accurate : .fast)
            let maj = hang.filter { h in let t = NunSem.ttuk(h.0); return ks.contains { t.contains($0) } }
                .max { $0.1.height < $1.1.height }
            if let m = maj, chatApBoim {
                let x = m.1.midX
                let si = x < 0.2 ? 10 : (x < 0.4 ? 11 : (x < 0.6 ? 12 : (x < 0.8 ? 1 : 2)))
                let k = Double(m.1.height), g = m.0
                DispatchQueue.main.async { self.chatBoda(si, k, g) }
            } else if maj == nil {
                DispatchQueue.main.async { self.chatBoda(nil, 0, "") }
            }
            chatApBoim = (maj != nil)
            return
        }
        // 찾는 글자 없이 — 두 장 잇달아 보인 줄만 읽음(헛글 줄이기)
        let (juldeul, _) = NunSem.ilgi(px, bh)
        let keys = juldeul.map { NunSem.ttuk($0) }
        let hwakjeong = zip(juldeul, keys).filter { apJul.contains($0.1) }.map { $0.0 }
        apJul = Set(keys)
        guard !hwakjeong.isEmpty else { return }
        DispatchQueue.main.async {
            guard self.il == .geulChatgi else { return }
            let now = Date()
            let sae = hwakjeong.filter { g in (self.geulMalhan[g].map { now.timeIntervalSince($0) > 20 }) ?? true }
            guard !sae.isEmpty else { return }
            for g in sae { self.geulMalhan[g] = now }
            self.saeT = now
            self.mal(sae.joined(separator: ". "))
        }
    }

    private func chatBoda(_ si: Int?, _ keugi: Double, _ boinGeul: String) {
        guard il == .geulChatgi, let ir = chatneun else { return }
        let now = Date()
        guard let si = si else {
            if chatChajeumT != .distantPast {
                if !chatNochim && now.timeIntervalSince(chatBoinT) > 8 {
                    chatNochim = true
                    mal("\(ir)이 카메라에서 벗어났습니다. 폰을 천천히 9시에서 3시 쪽으로 다시 비춰 주십시오.")
                }
            } else if now.timeIntervalSince(chatSijakT) > Double(15 * (chatAnnaeSu + 1)) {
                chatAnnaeSu += 1
                mal("아직 \(ir)을 찾는 중입니다. 폰을 조금 높이거나 낮추어 천천히 비춰 주십시오.")
            }
            return
        }
        saeT = now
        chatBoinT = now
        let gakkai = keugi > 0.12 ? " 아주 가까이" : (keugi > 0.06 ? " 가까이" : "")
        if chatChajeumT == .distantPast {
            chatChajeumT = now
            hwaksin(); tteolim(false)
            mal("찾았습니다. \(si)시 방향\(gakkai)에 \(boinGeul).", true)
            Girok.shared.namgi("geul_chatgi_chajeum", ["mok": ir, "cho": Int(now.timeIntervalSince(chatSijakT))])
            chatMalT = now; chatJigeumSi = si; chatNochim = false
            return
        }
        if chatNochim { chatNochim = false; mal("다시 보입니다. \(si)시 방향\(gakkai)."); chatMalT = now; chatJigeumSi = si; return }
        if si == 12 {
            if now.timeIntervalSince(chatJeongmyeonT) >= 3 {
                chatJeongmyeonT = now
                tteolim(false); hwaksin()
                if chatJigeumSi != 12 || now.timeIntervalSince(chatMalT) >= 6 { mal("정면\(gakkai)."); chatMalT = now }
            }
            chatJigeumSi = 12
            return
        }
        if (si != chatJigeumSi && now.timeIntervalSince(chatMalT) >= 2) || now.timeIntervalSince(chatMalT) >= 6 {
            mal("\(si)시 방향\(gakkai).")
            chatMalT = now; chatJigeumSi = si
        }
    }

    /// 들린 말에서 찾을 글자 — 길눈 셈(호수·출구·화장실·엘리베이터·비상구·계단·「○○ 글자 찾아」) 뒤에 「약국 찾아 줘」처럼 앞말 그대로
    static func chatneunMal(_ s: String) -> (String, [String])? {
        if let r = NunSem.chatneunMal(s) { return r }
        guard let r = s.range(of: "찾") else { return nil }
        var ap = String(s[..<r.lowerBound])
        for x in ["카메라로", "카메라", "이라는", "라는", "을", "를", "좀"] where ap.hasSuffix(x) && ap.count > x.count { ap = String(ap.dropLast(x.count)) }
        guard ap.count >= 1, ap.count <= 12 else { return nil }
        return (ap, [ap])
    }

    // MARK: 2. 문 찾기(길눈 MunChatgi) — 공간 셈이 카메라를 혼자 써야 해서 그동안만 넘김

    private let ar = ARSession()
    private let arq = DispatchQueue(label: "aigr.ar")
    private var arBoT = Date.distantPast
    private var arGeulT = Date.distantPast
    private var arIngneun = false
    private var munBoim = false
    private var munBoinT = Date.distantPast
    private var munIreotda = false
    private var munChatneunMalSu = 0
    private var munSijakT = Date()
    private var munMalT = Date.distantPast
    private var munSi = 0
    private var munGeoreum = 0
    private var munGakkaum: Float = 99
    private var munIlgeun: Set<String> = []

    static var munGaneung: Bool { ARWorldTrackingConfiguration.isSupported && ARPlaneAnchor.isClassificationSupported }
    static var lidar: Bool { ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification) }

    private func munSijak() {
        guard KameraNun.munGaneung else {
            il = nil; ilJul = nil; sigye?.invalidate(); sigye = nil
            bakkwim?(nil, "")
            mal("이 폰은 카메라로 문을 알아보는 기능을 쓸 수 없습니다. 문패나 호수를 아시면 105호 찾아 줘처럼 말씀하십시오. 그 글자로 문을 찾아 드립니다.", true)
            return
        }
        ar.delegate = self
        ar.delegateQueue = arq   // 글자 셈이 화면을 막지 않게
        munBoim = false; munIreotda = false; munChatneunMalSu = 0; munSijakT = Date(); munMalT = .distantPast
        munSi = 0; munGeoreum = 0; munGakkaum = 99; munIlgeun = []
        Kamera.shared.kkeugi()   // 카메라를 문 찾기에 넘김
        mal("문 찾기를 켭니다. " + KameraIl.mun.sijakMal, true)
        Girok.shared.namgi("munchatgi", ["lidar": KameraNun.lidar])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self, self.il == .mun else { return }
            let c = ARWorldTrackingConfiguration()
            c.planeDetection = [.vertical]
            if KameraNun.lidar { c.sceneReconstruction = .meshWithClassification }
            self.ar.run(c, options: [.resetTracking, .removeExistingAnchors])
        }
    }

    private func munKkeugi() {
        ar.pause()
        munBoim = false
        // 카메라를 다시 이 앱 카메라로
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { Sangtae.shared.kameraJunbi() }
    }

    func session(_ s: ARSession, didUpdate frame: ARFrame) {
        if ilJul == .teok { teokJang(frame); return }
        let now = Date()
        guard now.timeIntervalSince(arBoT) >= 0.5 else { return }
        arBoT = now
        let cam = frame.camera.transform
        let pos = SIMD3<Float>(cam.columns.3.x, cam.columns.3.y, cam.columns.3.z)
        let ap = -SIMD3<Float>(cam.columns.2.x, cam.columns.2.y, cam.columns.2.z)
        var hubo: [SIMD3<Float>] = []
        for a in frame.anchors {
            if let p = a as? ARPlaneAnchor, p.classification == .door {
                let w = p.transform * SIMD4<Float>(p.center.x, p.center.y, p.center.z, 1)
                hubo.append(SIMD3<Float>(w.x, w.y, w.z))
            } else if let m = a as? ARMeshAnchor, let j = NunSem.munJungsim(m) {
                hubo.append(j)
            }
        }
        var best: (Float, Double)?
        for h in hubo {
            let dx = h.x - pos.x, dz = h.z - pos.z
            let d = (dx * dx + dz * dz).squareRoot()
            let apH = SIMD2<Float>(ap.x, ap.z), toH = SIMD2<Float>(dx, dz)
            guard simd_length(apH) > 0.1, d > 0.05 else { continue }
            let a1 = simd_normalize(apH), b1 = simd_normalize(toH)
            let cross = a1.x * b1.y - a1.y * b1.x
            let dot = a1.x * b1.x + a1.y * b1.y
            let gak = Double(atan2(cross, dot)) * 180 / .pi
            if best == nil || d < best!.0 { best = (d, gak) }
        }
        var geul: [String] = []
        if best != nil, now.timeIntervalSince(arGeulT) >= 3, !arIngneun {
            arGeulT = now
            arIngneun = true
            geul = NunSem.munGeul(frame.capturedImage)
            arIngneun = false
        }
        DispatchQueue.main.async { self.munBoda(best, geul) }
    }

    func session(_ s: ARSession, didFailWithError error: Error) {
        DispatchQueue.main.async {
            guard let i = self.il, i == .mun || i == .teok else { return }
            self.kkeugi(malHagi: false)
            self.mal("카메라를 쓰지 못해 \(i.ireum)를 멈췄습니다.", true)
        }
    }

    private func munBoda(_ best: (Float, Double)?, _ geul: [String]) {
        guard il == .mun else { return }
        let now = Date()
        let el = now.timeIntervalSince(munSijakT)
        guard let b = best else {
            if munBoim && now.timeIntervalSince(munBoinT) > 6 && !munIreotda {
                munIreotda = true
                munBoim = false
                mal("문이 카메라에서 벗어났습니다. 폰을 천천히 9시에서 3시 쪽으로 돌려 주십시오.")
            }
            if !munBoim && el > Double(8 * (munChatneunMalSu + 1)) && el < 30 {
                munChatneunMalSu += 1
                mal("문을 찾고 있습니다. 폰을 가슴 앞에 세워 들고 천천히 9시에서 3시 쪽으로 돌려 주십시오.")
            }
            if !munBoim && !munIreotda && el > 30 {
                kkeugi(malHagi: false)
                Girok.shared.namgi("munchatgi_mot", ["iyu": "30cho", "lidar": KameraNun.lidar])
                mal("30초 동안 문을 찾지 못했습니다. 문패나 호수를 아시면 105호 찾아 줘처럼 말씀하십시오. 그 글자로 문을 찾아 드립니다.", true)
                return
            }
            if el > 90 { kkeugi(malHagi: false); mal("문을 찾지 못해 문 찾기를 마칩니다.", true) }
            return
        }
        let d = b.0
        if el > 180 {
            kkeugi(malHagi: false)
            mal("문 찾기를 오래 켜 두어 마칩니다. 다시 쓰시려면 문 찾아 줘라고 말씀하십시오.", true)
            return
        }
        saeT = now
        munBoinT = now
        munIreotda = false
        let georeum = max(1, Int((Double(d) / 0.65).rounded()))
        let si = NunSem.sigye(b.1)
        if d <= 0.9 {
            dochak(); tteolim(true)
            Girok.shared.namgi("munchatgi_dochak", ["cho": Int(el)])
            kkeugi(malHagi: false)
            mal("문 바로 앞입니다. \(si)시 방향입니다.", true)
            return
        }
        let cheoeum = !munBoim
        munBoim = true
        if d < munGakkaum - 0.5 { munGakkaum = d; if !cheoeum { hwaksin() } }
        let mm = "\(si)시 방향 문, \(georeum)걸음"
        if cheoeum {
            hwaksin()
            mal("문이 보입니다. " + mm + "입니다.", true)
            munMalT = now; munSi = si; munGeoreum = georeum
        } else if now.timeIntervalSince(munMalT) >= 3 && (si != munSi || georeum != munGeoreum) {
            mal(mm + ".")
            munMalT = now; munSi = si; munGeoreum = georeum
        }
        let sae = geul.filter { !munIlgeun.contains($0) }
        if !sae.isEmpty {
            for g in sae { munIlgeun.insert(g) }
            mal("문 둘레 글자, " + sae.joined(separator: ", ") + ".")
        }
    }

    // MARK: 3. 가리키고 말하기(길눈 GarikiIlgi)

    private var apGariki = ""   // jq
    private var sonBoim = false
    private var sonCheot = true
    private var sonT = Date.distantPast
    private var sonEopT = Date()
    private var sonEopMalSu = 0
    private var sonEopMalT = Date.distantPast
    private var sonBoimMalT = Date.distantPast
    private var garikiMalhan = ""
    private var geulEopMal = false

    private func garikiJang(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        let r = NunSem.garikiJasehi(px, bh)     // 0.3.1 둘레 글자·글자 쪽·가운데 포인터
        var hwakjeong: String?
        if let g = r.geul { if g == apGariki { hwakjeong = g }; apGariki = g } else { apGariki = "" }
        DispatchQueue.main.async { self.garikiAllida(r.son, r.geul != nil, hwakjeong, r.iut, r.meon) }
    }

    private func garikiAllida(_ son: Bool, _ geulItda: Bool, _ geul: String?, _ iut: String = "", _ meon: String = "") {
        guard il == .gariki else { return }
        let now = Date()
        if !son {
            if sonBoim && now.timeIntervalSince(sonT) > 1.5 { sonBoim = false; sonEopT = now }
            if !sonBoim && now.timeIntervalSince(sonEopT) > 3 && sonEopMalSu < 1 && now.timeIntervalSince(sonEopMalT) >= 3 {
                sonEopMalSu += 1
                sonEopMalT = now
                mal("손가락이 보이지 않아 폰이 향한 가운데를 읽습니다. 손가락으로 가리키려면 폰을 조금 뒤로 빼 주십시오.")
            }
            // 0.3.1 손이 없으면 화면 가운데가 포인터 — 가운데 글자만 읽음
            if !sonBoim, let g = geul, g != garikiMalhan {
                garikiMalhan = g
                saeT = now
                mal(iut.isEmpty ? "가운데 \(g)" : "가운데 \(g). \(iut)", true)
            }
            return
        }
        sonT = now
        if !sonBoim {
            sonBoim = true
            if sonCheot { sonCheot = false; sonEopMalSu = 0 }
            if now.timeIntervalSince(sonBoimMalT) >= 3 { sonBoimMalT = now; hwaksin(); mal("손가락이 보입니다.") }
        }
        if let g = geul, g != garikiMalhan {
            garikiMalhan = g
            saeT = now
            geulEopMal = false
            mal(iut.isEmpty ? g : "\(g). \(iut)", true)     // 0.3.1 엘리베이터 단추처럼 둘레 글자도 한 번
        } else if !geulItda && !geulEopMal && now.timeIntervalSince(saeT) > 6 {
            geulEopMal = true
            mal(meon.isEmpty ? "손끝 가까이에 글자가 없습니다." : "손끝 가까이에 글자가 없습니다. 글자는 손가락 \(meon)에 있습니다.")
        }
    }

    // MARK: 4. 지폐와 색깔(길눈 JipyeSaek)

    private var apDon = ""      // jq
    private var jipyeBeon = 0   // jq
    private var donT: [String: Date] = [:]
    private var donMalT = Date.distantPast
    private var apSaek = ""
    private var malSaek = ""
    private var saekT = Date.distantPast
    private var eodumT = Date.distantPast

    private func jipyeJang(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        jipyeBeon += 1
        let saek = NunSem.saekSem(px)
        var don: String? = nil
        if jipyeBeon % 2 == 0 {
            let (juldeul, _) = NunSem.ilgi(px, bh)
            let d = NunSem.jipyeGalla(juldeul)
            if let d = d, d == apDon { don = d }   // 두 번 잇달아 같은 지폐로 읽혀야(가격표 숫자 헛읽기 줄이기)
            apDon = d ?? ""
        }
        DispatchQueue.main.async { self.jipyeAllida(saek, don) }
    }

    private func jipyeAllida(_ saek: (String, Bool)?, _ don: String?) {
        guard il == .jipye else { return }
        let now = Date()
        if let d = don {
            if let t = donT[d], now.timeIntervalSince(t) < 10 { } else {
                donT[d] = now; donMalT = now; saeT = now
                hwaksin()
                mal(d + " 지폐입니다.", true)
                Girok.shared.namgi("jipyesaek", ["jipye": d])
                return
            }
        }
        guard let sk = saek else { return }
        if sk.1 {
            apSaek = ""
            if now.timeIntervalSince(eodumT) > 10 { eodumT = now; mal("너무 어둡습니다. 조금 더 밝은 곳에서 대 주십시오.", true) }
            return
        }
        let ireum = sk.0
        defer { apSaek = ireum }
        guard ireum == apSaek, ireum != malSaek, now.timeIntervalSince(saekT) >= 3, now.timeIntervalSince(donMalT) >= 3 else { return }
        saekT = now; malSaek = ireum; saeT = now
        mal(ireum + ".")
    }

    // MARK: 5. 빛 알아보기(길눈 BitAlgi)

    private var bitGirok: [(Date, Double)] = []
    private var apDangye = ""
    private var malDangye = ""
    private var bitMalT = Date.distantPast
    private var bitGajangT = Date.distantPast
    private var bitKyeogiT = Date()

    private func bitAllida(_ b: Double) {
        guard il == .bit else { return }
        let now = Date()
        if nopnaji { bitTtil(b) }
        let jeon = bitGirok.last(where: { now.timeIntervalSince($0.0) >= 1.2 && now.timeIntervalSince($0.0) <= 2.0 })?.1
        bitGirok.append((now, b))
        bitGirok.removeAll { now.timeIntervalSince($0.0) > 6 }
        let d = NunSem.dangye(b)
        if let j = jeon, abs(b - j) >= 3, now.timeIntervalSince(bitKyeogiT) > 4 {
            bitKyeogiT = now; bitMalT = now; saeT = now
            malDangye = d; apDangye = d
            mal(b > j ? "불이 켜진 듯합니다. \(d)." : "불이 꺼진 듯합니다. \(d).")
            return
        }
        if bitGirok.count >= 8 {
            let bs = bitGirok.map { $0.1 }
            let mx = bs.max() ?? b, mn = bs.min() ?? b
            if mx - mn >= 1.5 && b >= mx - 0.2 && now.timeIntervalSince(bitGajangT) >= 6 {
                bitGajangT = now; bitMalT = now; saeT = now
                mal("이쪽이 가장 밝습니다.")
                return
            }
        }
        defer { apDangye = d }
        guard d == apDangye, d != malDangye, now.timeIntervalSince(bitMalT) >= 3 else { return }
        bitMalT = now; saeT = now
        malDangye = d
        mal(d + ".")
    }

    /// 밝을수록 높은 짧은 소리(220~1760헤르츠, 길눈과 같음)
    private func bitTtil(_ b: Double) {
        let k = min(max((b + 4) / 14, 0), 1)
        let hz = 220 * pow(2, k * 3)
        ttilPlayer = try? AVAudioPlayer(data: KameraNun.wav([(hz, 0.06)]))
        ttilPlayer?.volume = 0.6 * SoriJurim.shared.gyesu   // 0.4.3
        ttilPlayer?.play()
    }

    // MARK: 6. 상품 바코드(길눈 SangpumIlgi)

    private var beonhoT: [String: Date] = [:]
    private var chatneunJung = false

    private func barcodeJang(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        let r = VNDetectBarcodesRequest()
        r.symbologies = [.ean13, .ean8, .upce, .code128]
        try? VNImageRequestHandler(cvPixelBuffer: px, orientation: bh, options: [:]).perform([r])
        guard let o = (r.results ?? []).first(where: { ($0.payloadStringValue ?? "").count >= 6 }),
              let beonho = o.payloadStringValue else { return }
        DispatchQueue.main.async { self.barcodeChajeum(beonho) }
    }

    private func barcodeChajeum(_ beonho: String) {
        guard il == .barcode, !chatneunJung else { return }
        let now = Date()
        if let t = beonhoT[beonho], now.timeIntervalSince(t) < 10 { return }
        beonhoT[beonho] = now
        saeT = now
        chatneunJung = true
        hwaksin()
        Girok.shared.namgi("sangpum", ["chajeum": true])
        Task { [weak self] in
            let ireum = await NunSem.ireumChatgi(beonho)
            await MainActor.run {
                guard let self = self else { return }
                self.chatneunJung = false
                guard self.il == .barcode else { return }
                if let ir = ireum, !ir.isEmpty { self.mal(ir + ".", true) }
                else { self.mal(NunSem.nara(beonho) + " 상품 이름은 찾지 못했습니다. 바코드 번호는 " + NunSem.suja(beonho) + "입니다.", true) }
            }
        }
    }

    // MARK: 6-2. 알약 새긴 글자(0.3.1) — 두 번 같게 읽혀야 확정, 우리 서버 낱알식별 목록에 물음

    private var yakAp = ""
    private var yakT: [String: Date] = [:]
    private var yakChatneun = false

    private func yakJang(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        let g = NunSem.yakGeulja(px, bh).joined(separator: " ")
        guard !g.isEmpty else { yakAp = ""; return }
        let hwakjeong = (g == yakAp)
        yakAp = g
        guard hwakjeong else { return }
        DispatchQueue.main.async { self.yakChajeum(g) }
    }

    private func yakChajeum(_ g: String) {
        guard il == .yak, !yakChatneun else { return }
        let now = Date()
        if let t = yakT[g], now.timeIntervalSince(t) < 15 { return }
        yakT[g] = now
        saeT = now
        yakChatneun = true
        hwaksin()
        Girok.shared.namgi("yak", ["geulja": g])
        let ilgi = g.map { $0 == " " ? ", " : String($0) }.joined(separator: " ")
        Task { [weak self] in
            let ireum = await NunSem.seobeoMutgi(["yak": g])
            await MainActor.run {
                guard let self = self else { return }
                self.yakChatneun = false
                guard self.il == .yak else { return }
                if let ir = ireum { self.mal("알약 글자 " + ilgi + ". " + ir, true) }
                else { self.mal("알약에 새겨진 글자는 " + ilgi + "입니다. 이 글자로 맞는 약은 아직 찾지 못했습니다. 뒷면도 비춰 보십시오.", true) }
            }
        }
    }

    // MARK: 7. QR(길눈 QrEngine)

    private var qrT: [String: Date] = [:]

    private func qrJang(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        let r = VNDetectBarcodesRequest()
        r.symbologies = [.qr]
        try? VNImageRequestHandler(cvPixelBuffer: px, orientation: bh, options: [:]).perform([r])
        guard let o = (r.results ?? []).first, let t = o.payloadStringValue, !t.isEmpty else { return }
        let b = o.boundingBox   // 왼쪽 아래가 0 — 위에서부터로 바꿔 시계 방향을 셈
        let x = Double(b.midX), y = Double(1 - b.midY)
        DispatchQueue.main.async {
            guard self.il == .qr else { return }
            let now = Date()
            if let t0 = self.qrT[t], now.timeIntervalSince(t0) < 10 { return }
            self.qrT[t] = now
            self.saeT = now
            let (k, s) = NunSem.jongryuBoda(t)
            self.dochak(); self.tteolim(true)
            self.mal("QR을 찾았습니다. \(NunSem.eodi(x, y)) \(s) 내용은 \(t.prefix(80)).", true)
            Girok.shared.namgi("qr_chajeum", ["jong": k])
        }
    }

    // MARK: 8. 한마디 설명(길눈 Hanmadi)

    private var apHan = ""   // jq
    private var hanMalT = Date.distantPast
    private var hanMalhan = ""

    private func hanmadiJang(_ px: CVPixelBuffer, _ bh: CGImagePropertyOrientation) {
        let m = NunSem.hanmadiBoda(px, bh)
        let hwakjeong = (m == apHan) ? m : ""
        apHan = m
        guard !hwakjeong.isEmpty else { return }
        DispatchQueue.main.async {
            guard self.il == .hanmadi else { return }
            let now = Date()
            guard hwakjeong != self.hanMalhan, now.timeIntervalSince(self.hanMalT) >= 4 else { return }
            self.hanMalT = now; self.saeT = now
            self.hanMalhan = hwakjeong
            self.mal(hwakjeong + ".")
        }
    }

    // MARK: 10. 발 앞 계단·턱 알림(길눈 TeokAllim) — 라이다 깊이, 문 찾기처럼 카메라를 혼자 씀

    static var teokGaneung: Bool { ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) }
    private var teokBoT = Date.distantPast      // arq
    private var teokApGeot = ""                 // arq
    private var teokGatSu = 0                   // arq
    private var teokMalGeot = ""
    private var teokMalT = Date.distantPast
    private var teokMalGeoreum = 99
    private var teokGyeolT = Date()

    private func teokSijak() {
        guard KameraNun.teokGaneung else {
            il = nil; ilJul = nil; sigye?.invalidate(); sigye = nil
            bakkwim?(nil, "")
            mal("이 폰에는 거리를 재는 라이다가 없어 발 앞 계단·턱 알림을 쓸 수 없습니다. 라이다가 있는 프로 모델 아이폰에서 됩니다.", true)
            return
        }
        ar.delegate = self
        ar.delegateQueue = arq
        arq.async { self.teokApGeot = ""; self.teokGatSu = 0 }
        teokMalGeot = ""; teokMalGeoreum = 99; teokGyeolT = Date()
        Kamera.shared.kkeugi()   // 카메라를 발 앞 알림에 넘김
        mal("발 앞 계단·턱 알림을 시작합니다. " + KameraIl.teok.sijakMal, true)
        Girok.shared.namgi("teok", ["kyeogi": true])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self, self.il == .teok else { return }
            let c = ARWorldTrackingConfiguration()
            c.worldAlignment = .gravity
            c.frameSemantics = [.sceneDepth]
            self.ar.run(c, options: [.resetTracking, .removeExistingAnchors])
        }
    }

    /// 한 장마다(arq) — 0.2초에 한 번, 세 장(0.6초) 잇달아 같아야 알림
    private func teokJang(_ frame: ARFrame) {
        let now = Date()
        guard now.timeIntervalSince(teokBoT) >= 0.2 else { return }
        teokBoT = now
        guard case .normal = frame.camera.trackingState, let dp = frame.sceneDepth else { return }
        let p = NunSem.bunseok(frame, dp)
        let geot = p.map { "\($0.naeryeo)|\(Int(($0.nopi * 20).rounded()))" } ?? ""
        if geot == teokApGeot { teokGatSu += 1 } else { teokApGeot = geot; teokGatSu = 1 }
        let hwakjeong = teokGatSu >= 3
        let badak = p != nil || NunSem.badakBoim(frame, dp)
        DispatchQueue.main.async { self.teokAllida(hwakjeong ? p : nil, hwakjeong && p == nil, badak) }
    }

    /// 안전 경고라 카메라 눈 말소리를 꺼도 알리고, 하던 말을 끊고 바로
    private func teokAllida(_ t: NunSem.Teok?, _ eopseum: Bool, _ badak: Bool) {
        guard il == .teok else { return }
        let now = Date()
        if badak { teokGyeolT = now }
        guard let t = t else {
            if eopseum && !teokMalGeot.isEmpty { teokMalGeot = ""; teokMalGeoreum = 99 }
            return
        }
        saeT = now
        let georeum = max(1, Int((t.georiM / 0.65).rounded()))
        let cm = Int((t.nopi * 100 / 5).rounded()) * 5
        let jong: String
        if t.keun { jong = t.naeryeo ? "크게 꺼진 곳" : "앞을 막는 높은 것" }
        else { jong = t.naeryeo ? "내려가는 턱" : "올라가는 턱" }
        let ap = t.georiM < 0.55 ? "바로 발 앞" : "\(NunSem.georeumSu(georeum)) 걸음 앞"
        let m = t.keun ? "\(ap), \(jong)" : "\(ap), \(jong), 약 \(cm)센티미터"
        let geot = "\(jong)|\(cm)"
        // 새 것이거나, 같은 것이라도 한 걸음 넘게 가까워졌고 2초 지났을 때만
        let sae = geot != teokMalGeot
        let gakka = georeum < teokMalGeoreum && now.timeIntervalSince(teokMalT) >= 2
        guard sae || gakka else { return }
        if !sae && now.timeIntervalSince(teokMalT) < 2 { return }
        teokMalGeot = geot; teokMalGeoreum = georeum; teokMalT = now
        sori([(440, 0.12), (0, 0.04), (440, 0.12)])
        tteolim(true)
        mal(m + ".", true)
        Girok.shared.namgi("teok", ["jong": jong, "cm": cm, "georeum": georeum])
    }
}
