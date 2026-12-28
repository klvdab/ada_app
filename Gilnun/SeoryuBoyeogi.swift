// 2.515.0 빌드 5 (261222-I141, 이사장님 12-22 13시 23분 승인 「그래 그렇게 넣도록해야하고」·13시 31분 「좋아」)
//   ① 「복지카드 보여 줘」·「주민등록증 보여 줘」처럼 말로 부르면 담아 둔 서류를 화면 가득, 가장 밝게 띄움 — 남에게 보여 줄 때
//   ② 중요 번호 적어 두기 — 주민등록번호, 복지카드 번호, 결제 카드(카드 이름·번호·유효기간). 키체인(폰 안)에만, 얼굴 인식이나 폰 암호를 거쳐야 보고 읽음
//      (13시 51분 이사장님 「책임을 질 수는 없지만 할 수는 있게해 줘야 복지지」) 카드 뒷면 세 자리·비밀번호·메모 칸도 둠 —
//      이용자가 찾아 들을 때만 쓰고, 예매 채우기·보내기·기록 같은 자동 진행에는 절대 넣지 않음. 말로 읽을 때마다 본인 확인
import SwiftUI
import LocalAuthentication
import MessageUI

// MARK: - 크게 보여 주기

struct BoyeoJul: Identifiable {
    let id = UUID()
    let ireum: String      // 복지카드
    let ap: String         // 앞면 열쇠
    let dwi: String?       // 뒷면 열쇠(있으면)
}

/// 2.515.0 빌드 5 (이사장님 12-22 13시 54분) 번호를 화면에 크게 — 보이스오버로 한 글자씩 읽거나 네 자리씩
struct BeonhoJul: Identifiable {
    let id = UUID()
    let jemok: String    // 신한카드 번호
    let gap: String      // 번호
    var deo: String = "" // 유효기간 등 한 줄 더
}

final class SeoryuBoyeogi: ObservableObject {
    static let shared = SeoryuBoyeogi()
    @Published var jul: BoyeoJul?
    @Published var beonho: BeonhoJul?

    func beonhoBoyeo(_ b: BeonhoJul) {
        if beonho != nil { beonho = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.beonho = b } } else { beonho = b }
        Girok.shared.namgi("beonho_boyeo", [:])   // 번호 값은 남기지 않음
    }
    @Published var dwiMyeon = false

    /// 묶음 — (부르는 이름, 앞 열쇠, 뒤 열쇠, 부르는 말)
    static let mukkeum: [(String, String, String?, [String])] = [
        ("복지카드", "bokji_ap", "bokji_dwi", ["복지카드", "장애인카드", "장애인증", "장애인등록증", "복지증"]),
        ("주민등록증", "jumin_ap", "jumin_dwi", ["주민등록증", "주민증"]),
        ("운전면허증", "myeonheo_ap", "myeonheo_dwi", ["운전면허증", "면허증"]),
        ("장애정도 결정 통지서", "jangae", nil, ["장애정도결정통지서", "장애정도통지서", "결정통지서", "통지서"]),
        ("자격증", "jagyeok", nil, ["자격증"]),
        ("증명서", "jeungmyeong", nil, ["증명서"]),
        ("신분증", "sinbun", nil, ["신분증"])]

    /// 담아 둔 것만 — 크게 보여 줄 수 있는 줄들
    static var damgin: [BoyeoJul] {
        var r: [BoyeoJul] = []
        for m in mukkeum {
            let a = Seoryuham.itna(m.1), d = m.2.map { Seoryuham.itna($0) } ?? false
            if a { r.append(BoyeoJul(ireum: m.0, ap: m.1, dwi: d ? m.2 : nil)) }
            else if d, let dk = m.2 { r.append(BoyeoJul(ireum: m.0, ap: dk, dwi: nil)) }
        }
        for k in ["geubak", "geubak2", "geubak3"] where Seoryuham.itna(k) {
            r.append(BoyeoJul(ireum: Seoryuham.ireum(k), ap: k, dwi: nil))
        }
        return r
    }

    /// 말에서 서류 찾기 — z는 띄어쓰기를 뺀 말. 붙인 이름 먼저, 그다음 갈래
    static func chatgi(_ z: String) -> (BoyeoJul?, String?) {
        let dam = damgin
        // 붙인 이름(국가유공자증 등)
        for k in ["geubak", "geubak2", "geubak3"] {
            let b = Seoryuham.butinIreum(k).replacingOccurrences(of: " ", with: "")
            if b.count >= 2, z.contains(b), let j = dam.first(where: { $0.ap == k }) { return (j, nil) }
        }
        for m in mukkeum where m.3.contains(where: { z.contains($0) }) {
            if let j = dam.first(where: { $0.ireum == m.0 }) { return (j, nil) }
            // 신분증이라고 하셨는데 신분증 칸이 비었으면 주민등록증, 운전면허증, 복지카드 차례로
            if m.0 == "신분증", let j = dam.first(where: { ["주민등록증", "운전면허증", "복지카드"].contains($0.ireum) }) { return (j, nil) }
            // 자격증·증명서 칸이 비었으면 그 말이 든 붙인 이름
            if let j = dam.first(where: { $0.ap.hasPrefix("geubak") && $0.ireum.contains(m.0) }) { return (j, nil) }
            return (nil, m.0)
        }
        return (nil, nil)
    }

    func boyeo(_ j: BoyeoJul) {
        dwiMyeon = false
        if jul != nil { jul = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.jul = j } } else { jul = j }
        Girok.shared.namgi("seoryu_boyeo", ["ireum": j.ireum])
    }
}

struct SeoryuKeugeView: View {
    let jul: BoyeoJul
    @ObservedObject private var b = SeoryuBoyeogi.shared
    @State private var yetBalgi: CGFloat = -1
    @State private var yetJam = false

    private var kkeul: String { (b.dwiMyeon ? jul.dwi : nil) ?? jul.ap }
    private var myeon: String { jul.dwi == nil ? "" : (b.dwiMyeon ? " 뒷면" : " 앞면") }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button("닫기") { datgi() }
                    .font(.title3.weight(.bold)).foregroundColor(.white)
                    .frame(minWidth: 88, minHeight: 48)
                    .background(Color.gray.opacity(0.45)).cornerRadius(10)
                Spacer()
                if jul.dwi != nil {
                    Button(b.dwiMyeon ? "앞면 보기" : "뒷면 보기") { dwijipgi() }
                        .font(.title3.weight(.bold)).foregroundColor(.white)
                        .frame(minWidth: 120, minHeight: 48)
                        .background(Color.gray.opacity(0.45)).cornerRadius(10)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 4)
            GeometryReader { g in
                if let img = UIImage(contentsOfFile: Seoryuham.pail(kkeul).path) {
                    // 길눈 화면은 세로로만 서므로, 가로로 긴 카드는 90도 돌려 화면을 가득 채움 — 폰을 옆으로 눕혀 보여 주시면 바로 읽힘
                    let doli = img.size.width > img.size.height && g.size.height > g.size.width
                    Image(uiImage: img)
                        .resizable().interpolation(.high).scaledToFit()
                        .frame(width: doli ? g.size.height : g.size.width, height: doli ? g.size.width : g.size.height)
                        .rotationEffect(.degrees(doli ? 90 : 0))
                        .position(x: g.size.width / 2, y: g.size.height / 2)
                } else {
                    Text("사진을 열지 못했습니다.").font(.title).foregroundColor(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { if jul.dwi != nil { dwijipgi() } }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(jul.ireum)\(myeon)\(MalHagi.eul(jul.ireum + myeon)) 화면에 크게 띄워 두었습니다.")
            .accessibilityHint(jul.dwi != nil ? "두 번 두드리면 \(b.dwiMyeon ? "앞면" : "뒷면")으로 바꿉니다." : "")
            .accessibilityAddTraits(.isImage)
            .accessibilityAction { if jul.dwi != nil { dwijipgi() } }
        }
        .background(Color.black.ignoresSafeArea())
        .accessibilityAction(.escape) { datgi() }
        .onAppear {
            yetBalgi = UIScreen.main.brightness
            yetJam = UIApplication.shared.isIdleTimerDisabled
            UIScreen.main.brightness = 1.0
            UIApplication.shared.isIdleTimerDisabled = true
            let dwiMal = jul.dwi != nil ? " 화면을 두드리거나 뒷면이라고 하시면 뒷면을 보여 드립니다." : ""
            SoriEngine.shared.mal("\(jul.ireum)\(myeon)\(MalHagi.eul(jul.ireum + myeon)) 화면에 크게 띄웠습니다. 폰을 옆으로 눕혀 상대분께 보여 주십시오.\(dwiMal) 다 보여 주셨으면 닫기를 누르십시오.")
        }
        .onDisappear {
            if yetBalgi >= 0 { UIScreen.main.brightness = yetBalgi }
            UIApplication.shared.isIdleTimerDisabled = yetJam
        }
    }

    private func dwijipgi() {
        b.dwiMyeon.toggle()
        SoriEngine.shared.mal(b.dwiMyeon ? "뒷면입니다." : "앞면입니다.")
    }

    private func datgi() {
        b.jul = nil
        SoriEngine.shared.mal("닫았습니다.")
    }
}

// MARK: - 중요 번호 (주민등록번호, 복지카드 번호, 결제 카드)

struct GyeoljeKadeu: Codable, Equatable {
    var ireum: String = ""    // 신한카드 등
    var beonho: String = ""
    var yuhyo: String = ""    // 유효기간 월/년
    var cvc: String = ""      // 뒷면 세 자리 — 찾아 듣기만
    var bimil: String = ""    // 카드 비밀번호 — 찾아 듣기만
    var memo: String = ""
    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        ireum = try c.decodeIfPresent(String.self, forKey: .ireum) ?? ""
        beonho = try c.decodeIfPresent(String.self, forKey: .beonho) ?? ""
        yuhyo = try c.decodeIfPresent(String.self, forKey: .yuhyo) ?? ""
        cvc = try c.decodeIfPresent(String.self, forKey: .cvc) ?? ""
        bimil = try c.decodeIfPresent(String.self, forKey: .bimil) ?? ""
        memo = try c.decodeIfPresent(String.self, forKey: .memo) ?? ""
    }
}

enum JungyoBeonho {
    static let jeokgi: [(String, String)] = [("jumin", "주민등록번호"), ("bokji", "복지카드 번호 (장애인 등록번호)"),
                                            ("memo", "그 밖에 적어 둘 것 (회원증 번호, 비밀 메모 등)")]
    static func eun(_ k: String) -> String { Yeolsoe.ilgi("seoryu_beonho_" + k) ?? "" }
    static func jeokgi(_ k: String, _ v: String) { Yeolsoe.sseugi("seoryu_beonho_" + k, v) }

    static var kadeu: [GyeoljeKadeu] {
        guard let s = Yeolsoe.ilgi("seoryu_kadeu"), let d = s.data(using: .utf8),
              let a = try? JSONDecoder().decode([GyeoljeKadeu].self, from: d) else { return [] }
        return a
    }
    static func kadeuDamgi(_ a: [GyeoljeKadeu]) {
        let b = a.filter { !$0.beonho.trimmingCharacters(in: .whitespaces).isEmpty || !$0.ireum.trimmingCharacters(in: .whitespaces).isEmpty }
        if let d = try? JSONEncoder().encode(b), let s = String(data: d, encoding: .utf8) { Yeolsoe.sseugi("seoryu_kadeu", s) }
    }

    /// 얼굴 인식(또는 지문)·폰 암호 확인. 폰에 암호가 아예 없으면 확인할 길이 없어 그대로 엶
    static func hwagin(_ iyu: String, _ kkeut: @escaping (Bool) -> Void) {
        let c = LAContext()
        var e: NSError?
        guard c.canEvaluatePolicy(.deviceOwnerAuthentication, error: &e) else { kkeut(true); return }
        c.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: iyu) { ok, _ in DispatchQueue.main.async { kkeut(ok) } }
    }

    static func sutjaIlkgi(_ v: String) -> String { v.filter { $0.isNumber }.map(String.init).joined(separator: " ") }
    static func dwiNe(_ v: String) -> String { let s = v.filter { $0.isNumber }; return sutjaIlkgi(String(s.suffix(4))) }

    /// 다 읽기 — 주민등록번호는 앞 여섯·뒤 일곱, 카드는 네 자리씩
    static func jeonbu(_ k: String, _ v: String) -> String {
        let s = v.filter { $0.isNumber }
        if k == "jumin", s.count == 13 { return "앞 여섯 자리 \(sutjaIlkgi(String(s.prefix(6)))), 뒤 일곱 자리 \(sutjaIlkgi(String(s.suffix(7))))" }
        return sutjaIlkgi(s)
    }
    static func kadeuJeonbu(_ v: String) -> String {
        let s = Array(v.filter { $0.isNumber })
        return stride(from: 0, to: s.count, by: 4).map { sutjaIlkgi(String(s[$0..<min($0 + 4, s.count)])) }.joined(separator: ", ")
    }
}

/// 내 서류 보관함 안 — 잠긴 중요 번호 칸
struct JungyoBeonhoKan: View {
    @State private var yeollim = false
    @State private var beon: [String: String] = [:]
    @State private var kadeu: [GyeoljeKadeu] = []
    @State private var kadeuJjik = false          // 2.516.14 할일장 53 카드 찍어서 넣기
    @State private var kadeuMyeon = 0             // 0 앞면, 1 뒷면
    @State private var kadeuGyeol = KadeuIlgi.Gyeol()

    var body: some View {
        DisclosureGroup("중요 번호 적어 두기 펼치기 — 주민등록번호, 복지카드 번호, 결제 카드") {
            VStack(alignment: .leading, spacing: 10) {
                Text("이 폰 안 금고에만 담깁니다. 서버로 올라가지 않고 백업에도 들어가지 않습니다. 보거나 읽으려면 얼굴 인식이나 폰 암호를 거칩니다. 카드 번호, 유효기간, 뒷면 세 자리, 비밀번호 앞 두 자리는 예매하다 결제 화면에 닿았을 때만, 얼굴 인식이나 폰 암호로 본인 확인을 한 뒤 정해 둔 결제 화면 칸에 채웁니다. 서버나 기록, 문자로는 절대 보내지 않습니다. 비밀번호를 적어 두셨다가 남이 쓰게 되면 카드사가 카드 주인 책임으로 볼 수 있으니 폰 잠금을 꼭 걸어 두십시오.").font(.body)
                if !yeollim {
                    Button("얼굴 인식이나 폰 암호로 열기") {
                        JungyoBeonho.hwagin("중요 번호를 보려면 확인이 필요합니다.") { ok in
                            if ok {
                                for (k, _) in JungyoBeonho.jeokgi { beon[k] = JungyoBeonho.eun(k) }
                                kadeu = JungyoBeonho.kadeu
                                while kadeu.count < 3 { kadeu.append(GyeoljeKadeu()) }
                                yeollim = true
                                SoriEngine.shared.mal("열었습니다.")
                            } else { SoriEngine.shared.mal("확인되지 않아 열지 않았습니다.") }
                        }
                    }
                    .buttonStyle(KeunDanchu())
                } else {
                    ForEach(JungyoBeonho.jeokgi, id: \.0) { x in
                        TextField(x.1, text: Binding(get: { beon[x.0] ?? "" }, set: { beon[x.0] = $0 }))
                            .textFieldStyle(.roundedBorder).font(.title3).keyboardType(x.0 == "memo" ? .default : .numbersAndPunctuation)
                    }
                    Text("결제 카드").font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
                    ForEach(kadeu.indices, id: \.self) { i in
                        Text("카드 \(i + 1)").font(.body.weight(.bold))
                        TextField("카드 \(i + 1) 이름 (예: 신한카드)", text: $kadeu[i].ireum).textFieldStyle(.roundedBorder).font(.title3)
                        TextField("카드 \(i + 1) 번호", text: $kadeu[i].beonho).textFieldStyle(.roundedBorder).font(.title3).keyboardType(.numberPad)
                        TextField("카드 \(i + 1) 유효기간 (월 두 자리, 년 두 자리)", text: $kadeu[i].yuhyo).textFieldStyle(.roundedBorder).font(.title3).keyboardType(.numberPad)
                        TextField("카드 \(i + 1) 뒷면 세 자리 (CVC)", text: $kadeu[i].cvc).textFieldStyle(.roundedBorder).font(.title3).keyboardType(.numberPad)
                        TextField("카드 \(i + 1) 비밀번호", text: $kadeu[i].bimil).textFieldStyle(.roundedBorder).font(.title3).keyboardType(.numberPad)
                        TextField("카드 \(i + 1) 메모", text: $kadeu[i].memo).textFieldStyle(.roundedBorder).font(.title3)
                    }
                    // 2.516.14 할일장 53 (이사장님 12-28 18시 31분·33분) 카드 번호를 외우지 못해도 — 앞뒤 면을 찍어 숫자를 읽어 담음
                    Button("카드 찍어서 넣기 — 앞면과 뒷면을 찍으면 카드 번호, 유효기간, 뒷면 세 자리를 읽어 담습니다") {
                        kadeuGyeol = KadeuIlgi.Gyeol(); kadeuMyeon = 0; kadeuJjik = true
                    }
                    .buttonStyle(KeunDanchu())
                    if kadeu.count < 6 {
                        Button("카드 칸 하나 더") { kadeu.append(GyeoljeKadeu()) }.buttonStyle(KeunDanchu())
                    }
                    ForEach(JungyoBeonho.jeokgi.filter { !(beon[$0.0] ?? "").isEmpty }, id: \.0) { x in
                        Button("\(x.1.components(separatedBy: " (").first ?? x.1) 크게 띄우기") { SeoryuBoyeogi.shared.beonhoBoyeo(BeonhoJul(jemok: x.1.components(separatedBy: " (").first ?? x.1, gap: beon[x.0] ?? "")) }
                            .buttonStyle(KeunDanchu())
                    }
                    ForEach(kadeu.indices.filter { !kadeu[$0].beonho.isEmpty }, id: \.self) { i in
                        let nm = kadeu[i].ireum.isEmpty ? "카드 \(i + 1)" : kadeu[i].ireum
                        Button("\(nm) 번호 크게 띄우기") { SeoryuBoyeogi.shared.beonhoBoyeo(BeonhoJul(jemok: "\(nm) 번호", gap: kadeu[i].beonho, deo: kadeu[i].yuhyo.isEmpty ? "" : "유효기간 \(kadeu[i].yuhyo)")) }
                            .buttonStyle(KeunDanchu())
                    }
                    Button("중요 번호 담기") {
                        for (k, _) in JungyoBeonho.jeokgi { JungyoBeonho.jeokgi(k, (beon[k] ?? "").trimmingCharacters(in: .whitespaces)) }
                        JungyoBeonho.kadeuDamgi(kadeu)
                        Girok.shared.namgi("jungyo_beonho_damgi", ["kadeu": "\(JungyoBeonho.kadeu.count)"])
                        SoriEngine.shared.mal("담았습니다. 길눈에게 주민등록번호 알려 줘, 카드 번호 알려 줘라고 하시면 확인을 거쳐 읽어 드립니다.")
                    }
                    .buttonStyle(KeunDanchu())
                    Button("잠그기") { yeollim = false; beon = [:]; kadeu = [] }.buttonStyle(KeunDanchu())
                }
            }
        }
        .font(.title3)
        .onDisappear { if !kadeuJjik { yeollim = false; beon = [:]; kadeu = [] } }
        .fullScreenCover(isPresented: $kadeuJjik) {
            SeoryuJjikgiView(ireum: kadeuMyeon == 0 ? "카드 앞면" : "카드 뒷면", kkeut: { _ in }, kadeuKkeut: { g in kadeuBatgi(g) })
                .id(kadeuMyeon)
        }
    }

    /// 2.516.14 할일장 53 한 면을 읽음 — 앞면 뒤에는 뒷면을 이어 찍고, 뒷면까지(또는 뒷면을 그만두면) 담음
    private func kadeuBatgi(_ g: KadeuIlgi.Gyeol?) {
        kadeuJjik = false
        if let g = g { kadeuGyeol.hapchigi(g) }
        if kadeuMyeon == 0 {
            guard g != nil else { return }   // 앞면에서 그만두심 — 담지 않음
            kadeuMyeon = 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { kadeuJjik = true }
            return
        }
        kadeuDamgiGyeol()
    }

    private func kadeuDamgiGyeol() {
        let g = kadeuGyeol
        Girok.shared.namgi("kadeu_jjikgi_damgi", ["beonho": !g.beonho.isEmpty, "yuhyo": !g.yuhyo.isEmpty, "cvc": !g.cvc.isEmpty])
        guard !g.beonho.isEmpty else {
            SoriEngine.shared.kkokMal("카드 번호를 읽지 못해 담지 않았습니다. 카드 찍어서 넣기로 다시 찍으시거나 카드 번호 칸에 직접 넣어 주십시오.")
            return
        }
        var i = kadeu.firstIndex { $0.beonho.filter(\.isNumber) == g.beonho }
            ?? kadeu.firstIndex { $0.beonho.trimmingCharacters(in: .whitespaces).isEmpty && $0.ireum.trimmingCharacters(in: .whitespaces).isEmpty }
        if i == nil {
            guard kadeu.count < 6 else { SoriEngine.shared.kkokMal("카드 칸 여섯 개가 다 찼습니다. 쓰지 않는 카드 칸을 비운 뒤 다시 찍어 주십시오."); return }
            kadeu.append(GyeoljeKadeu()); i = kadeu.count - 1
        }
        guard let k = i else { return }
        kadeu[k].beonho = g.beonho
        if !g.yuhyo.isEmpty { kadeu[k].yuhyo = g.yuhyo }
        if !g.cvc.isEmpty { kadeu[k].cvc = g.cvc }
        if kadeu[k].ireum.trimmingCharacters(in: .whitespaces).isEmpty { kadeu[k].ireum = g.ireum.isEmpty ? "카드 \(k + 1)" : g.ireum }
        JungyoBeonho.kadeuDamgi(kadeu)
        let yu = g.yuhyo.count == 4 ? " 유효기간 20\(g.yuhyo.suffix(2))년 \(Int(g.yuhyo.prefix(2)) ?? 0)월." : " 유효기간은 읽지 못했습니다. 카드 \(k + 1) 유효기간 칸에 넣어 주십시오."
        let cv = g.cvc.isEmpty ? " 뒷면 세 자리는 읽지 못했습니다. 카드 \(k + 1) 뒷면 세 자리 칸에 넣어 주십시오." : " 뒷면 세 자리도 읽었습니다."
        SoriEngine.shared.kkokMal("카드를 담았습니다. \(kadeu[k].ireum), 끝 네 자리 \(JungyoBeonho.dwiNe(g.beonho)).\(yu)\(cv) 비밀번호 앞 두 자리는 카드 \(k + 1) 비밀번호 칸에 넣으시고 중요 번호 담기를 눌러 주십시오.")
        kadeuGyeol = KadeuIlgi.Gyeol()
    }
}

// MARK: - 말로 부르기

extension MalHagi {
    /// 서류 보여 주기·중요 번호 읽기. 맡았으면 true
    static func seoryuChuri(_ t: String, _ z0: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        let z = z0.replacingOccurrences(of: " ", with: "").lowercased()
        let b = SeoryuBoyeogi.shared
        // 크게 띄운 동안 — 뒷면·앞면·닫기
        if let j = b.jul, z.count <= 12 {
            if z.contains("뒷면") || z.contains("뒤집") || z.contains("뒤쪽") {
                if j.dwi == nil { dap("이 서류는 뒷면을 담아 두지 않았습니다.", false) }
                else { b.dwiMyeon = true; dap("뒷면입니다.", false) }
                return true
            }
            if z.contains("앞면") || z.contains("앞쪽") { b.dwiMyeon = false; dap("앞면입니다.", false); return true }
            if ["닫아", "닫기", "그만", "치워", "꺼줘", "됐어"].contains(where: { z.contains($0) }) { b.jul = nil; dap("닫았습니다.", false); return true }
        }
        // 중요 번호 — 번호 말이 먼저(「복지카드 번호」는 보여 주기가 아님)
        let jeonbuMal = ["전부", "다읽", "모두", "전체", "끝까지"].contains { z.contains($0) }
        // 번호를 화면에 — 「카드 번호 화면에 띄워 줘」, 「코레일 회원번호 보여 줘」
        let hwamyeonMal = z.contains("번호") && ["보여", "띄워", "화면"].contains { z.contains($0) }
        if hwamyeonMal, z.count <= 30, z.contains("회원번호") || z.contains("스카이패스") || z.contains("아이디") {
            if let k = Seoryuham.hoewon.first(where: { h in h.2.contains { z.contains($0) } }) {
                let v = Seoryuham.hoewonEun(k.0)
                if v.isEmpty { dap("\(k.1)가 적혀 있지 않습니다.", false) } else { b.beonhoBoyeo(BeonhoJul(jemok: k.1, gap: v)); dap("", false) }
            } else { dap("어느 회원번호인지 함께 말씀해 주십시오. 코레일 회원번호 화면에 띄워 줘처럼요.", false) }
            return true
        }
        let ilgiMal = ["알려", "읽어", "불러", "말해", "뭐야", "뭐지", "몇번"].contains { z.contains($0) } || jeonbuMal || hwamyeonMal
        if z.count <= 30, ilgiMal {
            var k: String? = nil
            if z.contains("주민등록번호") || z.contains("주민번호") { k = "jumin" }
            else if (z.contains("복지카드") || z.contains("장애인등록")) && z.contains("번호") { k = "bokji" }
            if k == nil, (z.contains("메모") || z.contains("적어둔것") || z.contains("적어놓은것")) && !z.contains("카드") { k = "memo" }
            if let k = k {
                let v = JungyoBeonho.eun(k)
                let nm = k == "jumin" ? "주민등록번호" : (k == "bokji" ? "복지카드 번호" : "적어 두신 메모")
                if v.isEmpty { dap("\(nm)가 적혀 있지 않습니다. 설정의 내 서류 보관함, 중요 번호 적어 두기에 적어 주십시오.", false); return true }
                JungyoBeonho.hwagin("\(nm)를 읽으려면 확인이 필요합니다.") { ok in
                    guard ok else { dap("확인되지 않아 읽지 않았습니다.", false); return }
                    Girok.shared.namgi("jungyo_beonho_ilgi", ["jong": k, "jeonbu": jeonbuMal ? "1" : "0"])
                    if hwamyeonMal { b.beonhoBoyeo(BeonhoJul(jemok: nm, gap: v)); dap("", false) }
                    else if k == "memo" { dap("\(nm)는 \(v)입니다.", false) }
                    else if jeonbuMal { dap("\(nm)는 \(JungyoBeonho.jeonbu(k, v))입니다.", false) }
                    else { dap("\(nm) 뒤 네 자리는 \(JungyoBeonho.dwiNe(v))입니다. 전부 들으시려면 \(nm) 전부 읽어 줘라고 하십시오.", false) }
                }
                return true
            }
            // 뒷면 세 자리·비밀번호·카드 메모 — 찾아 들으실 때만. 읽을 때마다 본인 확인
            let cvcMal = z.contains("cvc") || z.contains("씨브이씨") || z.contains("시브이시") || z.contains("뒷면세자리") || z.contains("뒤세자리") || z.contains("뒷자리세개") || z.contains("보안코드")
            let bimilMal = z.contains("카드") && z.contains("비밀번호")
            let memoMal = z.contains("카드") && z.contains("메모")
            if cvcMal || bimilMal || memoMal {
                let a = JungyoBeonho.kadeu
                let goreun = a.filter { !$0.ireum.isEmpty && z.contains($0.ireum.replacingOccurrences(of: " ", with: "")) }
                let dae = goreun.isEmpty ? a : goreun
                let mok = cvcMal ? "뒷면 세 자리" : (bimilMal ? "비밀번호" : "메모")
                let gap: (GyeoljeKadeu) -> String = { cvcMal ? $0.cvc : (bimilMal ? $0.bimil : $0.memo) }
                let it = dae.filter { !gap($0).isEmpty }
                if it.isEmpty { dap("적어 두신 카드 \(mok)가 없습니다. 설정의 내 서류 보관함, 중요 번호 적어 두기에 적어 주십시오.", false); return true }
                if it.count > 1 { dap("카드 \(mok)가 \(it.count)장에 적혀 있습니다. " + it.map { $0.ireum.isEmpty ? "이름 없는 카드" : $0.ireum }.joined(separator: ", ") + ". 신한카드 \(mok) 알려 줘처럼 카드 이름을 함께 말씀해 주십시오.", false); return true }
                JungyoBeonho.hwagin("카드 \(mok)를 읽으려면 확인이 필요합니다.") { ok in
                    guard ok else { dap("확인되지 않아 읽지 않았습니다.", false); return }
                    Girok.shared.namgi("jungyo_kadeu_bimil_ilgi", ["mok": cvcMal ? "cvc" : (bimilMal ? "bimil" : "memo")])   // 값은 남기지 않음
                    let c = it[0], nm = c.ireum.isEmpty ? "카드" : c.ireum
                    dap("\(nm) \(mok)는 \(memoMal ? c.memo : JungyoBeonho.sutjaIlkgi(gap(c)))입니다.", false)
                }
                return true
            }
            if z.contains("카드번호") || (z.contains("카드") && z.contains("유효기간")) {
                let a = JungyoBeonho.kadeu
                if a.isEmpty { dap("적어 두신 결제 카드가 없습니다. 설정의 내 서류 보관함, 중요 번호 적어 두기에 적어 주십시오.", false); return true }
                let goreun = a.filter { !$0.ireum.isEmpty && z.contains($0.ireum.replacingOccurrences(of: " ", with: "")) }
                let dae = goreun.isEmpty ? a : goreun
                JungyoBeonho.hwagin("카드 번호를 읽으려면 확인이 필요합니다.") { ok in
                    guard ok else { dap("확인되지 않아 읽지 않았습니다.", false); return }
                    Girok.shared.namgi("jungyo_kadeu_ilgi", ["su": "\(dae.count)", "jeonbu": jeonbuMal ? "1" : "0"])
                    let nmOf: (GyeoljeKadeu, Int) -> String = { c, i in c.ireum.isEmpty ? "카드 \(i + 1)" : c.ireum }
                    if hwamyeonMal && dae.count == 1 {
                        let c = dae[0]
                        b.beonhoBoyeo(BeonhoJul(jemok: "\(nmOf(c, 0)) 번호", gap: c.beonho, deo: c.yuhyo.isEmpty ? "" : "유효기간 \(c.yuhyo)"))
                        dap("", false)
                    } else if jeonbuMal && dae.count == 1 {
                        let c = dae[0]
                        dap("\(nmOf(c, 0)) 번호는 \(JungyoBeonho.kadeuJeonbu(c.beonho))입니다." + (c.yuhyo.isEmpty ? "" : " 유효기간은 \(JungyoBeonho.sutjaIlkgi(c.yuhyo))입니다."), false)
                    } else if jeonbuMal || hwamyeonMal {
                        dap("카드가 \(dae.count)장입니다. " + dae.enumerated().map { "\(nmOf($0.element, $0.offset))" }.joined(separator: ", ") + ". 어느 카드인지 함께 말씀해 주십시오. 신한카드 번호 전부 읽어 줘처럼요.", false)
                    } else {
                        dap(dae.enumerated().map { "\(nmOf($0.element, $0.offset)) 뒤 네 자리 \(JungyoBeonho.dwiNe($0.element.beonho))" }.joined(separator: ". ") + ". 전부 들으시려면 카드 이름과 함께 번호 전부 읽어 줘라고 하십시오.", false)
                    }
                }
                return true
            }
        }
        // 2.515.0 빌드 5 (이사장님 12-22 13시 44분·46분) 보내기 — 문자·카카오톡·메일. 팩스는 따로 요금이 드는 업체가 있어야 해서 넣지 않음
        let bonae = ["보내", "전송", "공유", "넘겨"].contains { z.contains($0) }
        if bonae, z.count <= 40, !z.contains("회원번호") {
            let (j, eopneun) = SeoryuBoyeogi.chatgi(z)
            if z.contains("팩스") && (j != nil || eopneun != nil || z.contains("서류")) {
                dap("팩스는 따로 요금을 내는 팩스 업체를 거쳐야 해서 길눈에서는 보내지 않습니다. 문자, 카카오톡, 메일로는 보내 드립니다. 복지카드 문자로 보내 줘, 복지카드 카톡으로 보내 줘처럼 말씀하십시오.", false)
                return true
            }
            if let j = j {
                SeoryuBonaegi.shared.bonaegi(j, t, z, dap)
                return true
            }
            if let e = eopneun {
                dap("\(e)\(MalHagi.eul(e)) 담아 두지 않았습니다. 설정의 내 서류 보관함, 서류 담기에서 사진을 찍어 담아 두시면 \(e) 보내 줘라고 하실 때 보내 드립니다.", false)
                return true
            }
        }
        // 보여 주기
        let boyeo = ["보여", "띄워", "크게", "꺼내"].contains { z.contains($0) }
        guard boyeo, z.count <= 30 else { return false }
        if z.contains("서류") && !SeoryuBoyeogi.mukkeum.contains(where: { m in m.3.contains { z.contains($0) } }) {
            let d = SeoryuBoyeogi.damgin
            if d.isEmpty { dap("담아 두신 서류가 없습니다. 설정의 내 서류 보관함에서 사진을 찍어 담아 주십시오.", false) }
            else { dap("담아 두신 서류는 " + d.map { $0.ireum }.joined(separator: ", ") + "입니다. 복지카드 보여 줘처럼 말씀하시면 크게 띄워 드립니다.", false) }
            return true
        }
        let (j, eopneun) = SeoryuBoyeogi.chatgi(z)
        if let j = j {
            b.boyeo(j)
            dap("", false)
            return true
        }
        if let e = eopneun {
            dap("\(e)\(MalHagi.eul(e)) 담아 두지 않았습니다. 설정의 내 서류 보관함, 서류 담기에서 사진을 찍어 담아 두시면 \(e) 보여 줘라고 하실 때 크게 띄워 드립니다.", false)
            return true
        }
        return false
    }
}

// MARK: - 보내기 (문자·카카오톡·메일)

final class SeoryuBonaegi: NSObject, MFMessageComposeViewControllerDelegate, MFMailComposeViewControllerDelegate {
    static let shared = SeoryuBonaegi()

    private static var wiVC: UIViewController? {
        let w = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        var v = w?.rootViewController
        while let p = v?.presentedViewController { v = p }
        return v
    }

    /// 말에서 받는 분 — 가족·지인 명단 이름이 말에 그대로 들어 있을 때만(잘못 보내지 않게), 또는 말한 전화번호
    private func batneunBun(_ t: String, _ z: String) -> (String, String)? {
        let sutja = t.filter { $0.isNumber }
        if sutja.count >= 9, sutja.hasPrefix("0") { return (sutja, sutja) }
        let mat = Jiin.shared.malChatgi(t).filter { m in
            z.contains(MalSajeon.ttuk(m.saram.name)) || (m.byeol.map { z.contains(MalSajeon.ttuk($0)) } ?? false)
        }
        guard mat.count == 1 else { return nil }
        let tel = Jiin.shared.tel(mat[0].saram.id)
        return tel.isEmpty ? nil : (mat[0].saram.name, tel)
    }

    func bonaegi(_ j: BoyeoJul, _ t: String, _ z: String, _ dap: @escaping (String, Bool) -> Void) {
        let urls = [j.ap, j.dwi].compactMap { $0 }.map { Seoryuham.pail($0) }
        guard let vc = Self.wiVC else { dap("보내는 창을 열지 못했습니다. 길눈 화면을 연 뒤 다시 말씀해 주십시오.", false); return }
        Girok.shared.namgi("seoryu_bonaegi_mal", ["ireum": j.ireum])
        if z.contains("문자") || z.contains("메시지") || z.contains("메세지") {
            guard MFMessageComposeViewController.canSendText(), MFMessageComposeViewController.canSendAttachments() else {
                dap("이 폰에서는 문자에 사진을 붙여 보낼 수 없습니다. 카카오톡이나 메일로 보내 드릴까요? 복지카드 카톡으로 보내 줘처럼 말씀하십시오.", false); return
            }
            let m = MFMessageComposeViewController()
            m.messageComposeDelegate = self
            let bun = batneunBun(t, z)
            if let b = bun { m.recipients = [b.1] }
            for (i, u) in urls.enumerated() { m.addAttachmentURL(u, withAlternateFilename: j.ireum + (urls.count > 1 ? (i == 0 ? " 앞면" : " 뒷면") : "") + ".jpg") }
            vc.present(m, animated: true)
            dap("\(j.ireum)\(MalHagi.eul(j.ireum)) 붙인 문자 창을 열었습니다. " + (bun != nil ? "받는 분은 \(bun!.0) 님으로 채웠습니다. " : "받는 분을 넣으신 뒤 ") + "보내기를 누르십시오.", false)
            return
        }
        if z.contains("메일") || z.contains("이메일") {
            guard MFMailComposeViewController.canSendMail() else {
                dap("이 폰에 메일 계정이 없어 메일 창을 열 수 없습니다. 문자나 카카오톡으로 보내 드릴 수 있습니다.", false); return
            }
            let m = MFMailComposeViewController()
            m.mailComposeDelegate = self
            m.setSubject(j.ireum)
            for (i, u) in urls.enumerated() {
                if let d = try? Data(contentsOf: u) { m.addAttachmentData(d, mimeType: "image/jpeg", fileName: j.ireum + (urls.count > 1 ? (i == 0 ? " 앞면" : " 뒷면") : "") + ".jpg") }
            }
            vc.present(m, animated: true)
            dap("\(j.ireum)\(MalHagi.eul(j.ireum)) 붙인 메일 창을 열었습니다. 받는 분 주소를 넣으신 뒤 보내기를 누르십시오.", false)
            return
        }
        // 카카오톡이나 말하지 않으셨으면 — 공유 창(카카오톡, 문자, 메일 등이 다 있음)
        let a = UIActivityViewController(activityItems: urls, applicationActivities: nil)
        a.popoverPresentationController?.sourceView = vc.view
        a.completionWithItemsHandler = { _, ok, _, _ in Girok.shared.namgi("seoryu_bonaegi_kkeut", ["ok": ok ? "1" : "0"]) }
        vc.present(a, animated: true)
        let kakao = z.contains("카톡") || z.contains("카카오")
        dap("\(j.ireum) 보내기 창을 열었습니다. " + (kakao ? "카카오톡을 고르신 뒤 받는 분을 고르고 보내기를 누르십시오." : "카카오톡, 메시지, 메일 가운데 고르신 뒤 받는 분을 고르십시오."), false)
    }

    func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
        controller.dismiss(animated: true)
        SoriEngine.shared.mal(result == .sent ? "문자를 보냈습니다." : (result == .cancelled ? "문자 보내기를 그만두었습니다." : "문자를 보내지 못했습니다."))
    }

    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        controller.dismiss(animated: true)
        SoriEngine.shared.mal(result == .sent ? "메일을 보냈습니다." : (result == .cancelled ? "메일 보내기를 그만두었습니다." : "메일을 보내지 못했습니다."))
    }
}

// MARK: - 번호 크게 띄우기

struct BeonhoKeugeView: View {
    let jul: BeonhoJul
    @State private var yetJam = false

    /// 숫자면 네 자리씩 묶음, 아니면 통째로
    private var mukkeum: [String] {
        let sut = jul.gap.filter { $0.isNumber }
        guard !sut.isEmpty, jul.gap.allSatisfy({ $0.isNumber || $0 == "-" || $0 == " " }) else { return [jul.gap] }
        let a = Array(sut)
        return stride(from: 0, to: a.count, by: 4).map { String(a[$0..<min($0 + 4, a.count)]) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Button("닫기") { SeoryuBoyeogi.shared.beonho = nil; SoriEngine.shared.mal("닫았습니다.") }
                    .font(.title3.weight(.bold)).foregroundColor(.white)
                    .frame(minWidth: 88, minHeight: 48).background(Color.gray.opacity(0.45)).cornerRadius(10)
                Spacer()
            }
            Text(jul.jemok).font(.title.weight(.bold)).foregroundColor(.white).accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // 네 자리씩 한 줄 — 보이스오버로 한 줄씩 넘기면 네 자리씩, 글자 단위로 넘기면 한 글자씩
                    ForEach(Array(mukkeum.enumerated()), id: \.offset) { _, g in
                        Text(g)
                            .font(.system(size: 64, weight: .bold, design: .monospaced))
                            .foregroundColor(.white).minimumScaleFactor(0.4).lineLimit(1)
                            .speechSpellsOutCharacters()
                    }
                    if !jul.deo.isEmpty {
                        Text(jul.deo).font(.system(size: 40, weight: .bold, design: .monospaced)).foregroundColor(.white)
                    }
                    Text("전체 " + jul.gap).font(.title3).foregroundColor(.white).speechSpellsOutCharacters()
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.ignoresSafeArea())
        .accessibilityAction(.escape) { SeoryuBoyeogi.shared.beonho = nil }
        .onAppear {
            yetJam = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
            let ilk = Seoryuham.hoewonIlkgi(jul.gap)
            SoriEngine.shared.mal("\(jul.jemok)를 화면에 띄웠습니다. \(ilk). 보이스오버로 한 줄씩 넘기시면 네 자리씩 읽습니다.")
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = yetJam }
    }
}
