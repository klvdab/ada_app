// 아이폰 자봉 2.42.0 (261129-I41, 이사장님 지시 2026-11-29 「보폭은 보통·빠르게·아주 천천히 세 번, 이유는 충분히 설명」) — 보폭 세 번 재기
// 안드로이드 JbBopok.kt 와 같음. 길눈의 BopokView 는 그대로 두고 자봉만 이 화면을 씀.
//   · 같은 거리를 보통 → 빠르게 → 아주 천천히 세 번 걸어, 걸음 수·걸린 초·보폭을 모두 남김
//   · 점지도는 보통 걸음 보폭으로 셈하고, 세 값은 그린 길과 함께 협회로 보내 길손님 빠르기에 맞춰 고칠 때 씀(5단계)
//   · 빠르게가 보통보다 빠르지 않거나 아주 천천히가 보통보다 느리지 않으면 그 차례를 다시 걷게 함
//   · 걸어 잴 곳이 없을 때만 키로 어림(키 × 0.415) — bopokGeunwon 「ki」로 남김
import SwiftUI
import AVFoundation

struct GrBopokHan: Codable {
    var n: Int
    var cho: Double
    var bopok: Double
    var geori: Double? = nil   // 그 차례에 걸은 거리(카메라로 재면 차례마다 다름)
}

struct GrBopok3: Codable {
    var geori: Double
    var botong: GrBopokHan
    var ppareun: GrBopokHan
    var cheoncheon: GrBopokHan
    var nal: String
    var beop: String? = nil    // jaengot(미리 재 둔 곳), kamera(카메라로 잰 거리)
}

enum JabongBopok {
    static let BBAREUGI = ["보통", "빠르게", "아주 천천히"]

    static let WAE = "왜 세 번 재나요. 길손님은 혼자 걸으실 때 봉사자님보다 천천히 걷는 일이 많습니다. 같은 10미터라도 천천히 걸으면 한 걸음이 짧아져 걸음 수가 늘어납니다. "
        + "그래서 보통, 빠르게, 아주 천천히 세 번 재 둡니다. 걸음 빠르기에 따라 보폭이 어떻게 바뀌는지 알면, 점지도의 거리를 바르게 셈하고 길눈이 길손님 걸음에 맞춰 걸음 수를 알려 드릴 수 있습니다. "
        + "잴 곳은 줄자나 바닥 표시로 거리를 미리 재 둔 곳이어야 합니다. 출발점에서 단추를 누르고, 곧게, 도착점까지 정확히 걸어 주십시오. 점지도의 정확도는 봉사자님의 바른 걸음에서 시작합니다."

    /// 보폭을 어떻게 얻었나 — jaem3(세 번 잼), ki(키로 어림), ipryeok(직접 넣음), 빈 글자(예전 판에서 잼)
    static var geunwon: String {
        get { UserDefaults.standard.string(forKey: "jb.bopokGeunwon") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "jb.bopokGeunwon") }
    }

    /// 세 번 잰 기록
    static var sebeon: GrBopok3? {
        get {
            guard let d = UserDefaults.standard.data(forKey: "jb.bopok3") else { return nil }
            return try? JSONDecoder().decode(GrBopok3.self, from: d)
        }
        set {
            if let v = newValue, let d = try? JSONEncoder().encode(v) { UserDefaults.standard.set(d, forKey: "jb.bopok3") }
        }
    }

    static func damgi(_ b: Double, _ geun: String) {
        let s = Seoljeong.shared
        if s.bopokMode == "dongban" { s.bopokDongban = b } else { s.bopokHonja = b }
        s.bopok = b
        geunwon = geun
    }

    /// 2.505.0 (261218-I51, 이사장님 승인 12-18) 줄자 없이 — 지하철 승강장 같은 번호 문에서 두 칸
    static let SEUNGGANGJANG = "서울 지하철 1호선부터 8호선은 한 칸이 이어지는 자리까지 20미터입니다. 안전문이 있는 승강장에서, 보기를 들어 4 다시 2번 문 앞에 서서 시작하고 6 다시 2번 문 앞에서 마치시면 두 칸, 40미터입니다. 시작과 끝의 뒷번호가 같아야 합니다. 안전문에 바짝 붙지 마시고, 열차가 드나들지 않을 때 걸으십시오."
    /// 보통 걸음이 이상하게 짧거나 길면 거리를 되물음(12-17 제기동 길이 40센티미터로 잘못 잡힌 일)
    static func isanghanga(_ b: Double) -> Bool { b < 0.45 || b > 0.95 }

    static func cm(_ b: Double) -> Int { Int((b * 100).rounded()) }

    /// 화면 맨 위 — 지금 보폭이 무엇으로 정해졌는지
    static func jigeumMal() -> String {
        let s = Seoljeong.shared
        guard s.bopokJaem, s.bopok > 0.2 else { return "아직 보폭을 재지 않으셨습니다. 점지도를 그리기 전에 세 번 재 주십시오." }
        switch geunwon {
        case "jaem3":
            if let b = sebeon { return "지금 보폭은 보통 걸음 \(cm(s.bopok))센티미터입니다. 빠르게 \(cm(b.ppareun.bopok))센티미터, 아주 천천히 \(cm(b.cheoncheon.bopok))센티미터로 세 번 재 두셨습니다." }
            return "지금 보폭은 \(cm(s.bopok))센티미터입니다."
        case "ki": return "지금 보폭은 키로 어림한 \(cm(s.bopok))센티미터입니다. 어림이라 정확하지 않습니다. 걸어 잴 곳이 생기면 꼭 세 번 재 주십시오."
        case "ipryeok": return "지금 보폭은 직접 넣으신 \(cm(s.bopok))센티미터입니다. 세 번 걸어 재 두시면 더 정확합니다."
        default: return "지금 보폭은 \(cm(s.bopok))센티미터입니다. 이번 판부터는 보통, 빠르게, 아주 천천히 세 번 잽니다. 한 번 다시 재 주십시오."
        }
    }

    /// 빠르게는 보통보다 5퍼센트 넘게 빨라야, 아주 천천히는 15퍼센트 넘게 느려야 함. 맞지 않으면 다시 걸을 말
    static func bbareugiHwagin(_ beon: Int, _ cho: Double, _ botongCho: Double?) -> String? {
        guard let bc = botongCho, bc > 0 else { return nil }
        if beon == 1 && cho > bc * 0.95 { return "보통 걸음은 \(Int(bc.rounded()))초, 이번은 \(Int(cho.rounded()))초로 빠르지 않았습니다. 출발점으로 돌아가 조금 더 빠르게, 그러나 뛰지는 마시고 다시 걸어 주십시오." }
        if beon == 2 && cho < bc * 1.15 { return "보통 걸음은 \(Int(bc.rounded()))초, 이번은 \(Int(cho.rounded()))초로 충분히 천천히가 아니었습니다. 출발점으로 돌아가 길손님이 조심스럽게 걷듯 아주 천천히 다시 걸어 주십시오." }
        return nil
    }

    static func daeumMal(_ beon: Int) -> String {
        switch beon {
        case 1: return "이제 출발점으로 돌아가 2번째, 빠르게 걸어 주십시오. 평소보다 빠르게 걷되 뛰지는 마십시오."
        case 2: return "이제 출발점으로 돌아가 3번째, 아주 천천히 걸어 주십시오. 길손님이 흰지팡이로 살피며 조심스럽게 걷듯 천천히 걸어 주십시오."
        default: return ""
        }
    }

    static func majimMal(_ b: GrBopok3) -> String {
        var m = "세 번 다 재었습니다."
        for (i, h) in [b.botong, b.ppareun, b.cheoncheon].enumerated() {
            m += " \(BBAREUGI[i]) \(h.n)걸음 \(Int(h.cho.rounded()))초, 보폭 \(cm(h.bopok))센티미터."
        }
        m += " 점지도를 그리실 때는 보통 걸음 보폭 \(cm(b.botong.bopok))센티미터로 셉니다. 세 값은 그리신 길과 함께 협회로 보내져, 길손님 걸음 빠르기에 맞춰 거리를 고치는 데 쓰입니다."
        if b.ppareun.bopok < b.cheoncheon.bopok { m += " 다만 빠르게 걸으실 때 보폭이 아주 천천히 걸으실 때보다 짧게 나왔습니다. 보통은 반대입니다. 한 번 더 재 보시면 좋겠습니다." }
        return m
    }

    /// 키로 어림 — 키 × 0.415
    static func kiEorim(_ kiCm: Double) -> Double { kiCm * 0.415 / 100 }
}

struct JabongBopokView: View {
    @ObservedObject private var s = Seoljeong.shared
    @StateObject private var sem = GeoreumSem()
    @State private var geori = "10"
    @State private var beon = 0
    @State private var han: [GrBopokHan] = []
    @State private var gap = ""
    @State private var ki = ""
    @State private var mutgi: GrBopokHan?      // 2.505.0 보통 걸음 보폭이 이상해 거리를 여쭙는 중
    @State private var kamera = false   // 2.42.0 (자봉 3단계) 거리를 카메라(ARKit)로 잼 — 되는 폰에서만 보임
    @State private var allim = ""
    @State private var wiMal = JabongBopok.jigeumMal()
    @AccessibilityFocusState private var allimChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !allim.isEmpty { Text(allim).font(.title3).accessibilityFocused($allimChojeom) }
                if let q = mutgi {   // 2.505.0 여쭙는 동안은 이것만 보임
                    Button("거리가 틀렸습니다 — 거리를 고치고 다시 재기") { mutgi = nil; alrigi("잴 거리를 바르게 넣으신 뒤 다시 걸어 주십시오.") }.buttonStyle(KeunDanchu())
                    Button("거리가 맞습니다 — 이대로 담기") { mutgi = nil; batda(q) }.buttonStyle(KeunDanchu())
                } else {
                Text(wiMal).font(.title3)
                if sem.doneun {
                    Button("다 걸었습니다 — \(beon + 1)번째, \(JabongBopok.BBAREUGI[beon]) 걸음") { majim() }.buttonStyle(KeunDanchu())
                    Button("그만두기") { JabongKameraGeori.shared.kkeutnaegi(); sem.kkeut { _ in }; alrigi("그만두었습니다.") }.buttonStyle(KeunDanchu())
                } else {
                    if beon == 0 && JabongKameraGeori.doenda {
                        Button(kamera ? "거리 재는 법 — 카메라로, 누르면 미리 재 둔 곳으로" : "거리 재는 법 — 미리 재 둔 곳, 누르면 카메라로") {
                            kamera.toggle()
                            alrigi(kamera ? "카메라로 걸은 거리를 잽니다. 폰을 가슴 앞에 세워 들고 카메라가 앞을 보게 해 주십시오. 밝은 곳에서 10미터 넘게 곧게 걸어 주십시오." : "미리 재 둔 거리로 잽니다.")
                        }
                        .buttonStyle(KeunDanchu())
                    }
                    if !kamera {
                        TextField("잴 거리 (미터) — 줄자나 바닥 표시로 미리 재 둔 거리, 처음값 10", text: $geori)
                            .keyboardType(.decimalPad).textFieldStyle(.roundedBorder).font(.title3)
                        if beon == 0 {   // 2.505.0 줄자 없이 — 지하철 승강장 두 칸(40미터)
                            Button("지하철 승강장에서 재기 — 같은 번호 문에서 두 칸, 40미터") { geori = "40"; alrigi(JabongBopok.SEUNGGANGJANG) }.buttonStyle(KeunDanchu())
                        }
                    }
                    Button("\(beon + 1)번째 — \(JabongBopok.BBAREUGI[beon]) 걸음으로 걷기 시작, 출발점에 서서 누르기") { sijakHagi() }
                    .buttonStyle(KeunDanchu())
                    if beon > 0 {
                        Button("처음부터 다시 재기 — 보통 걸음부터") { beon = 0; han = []; alrigi("처음부터 다시 잽니다. 1번째, 보통 걸음입니다.") }
                            .buttonStyle(KeunDanchu())
                    }
                }
                Text(JabongBopok.WAE).font(.body)
                TextField("키 (센티미터) — 걸어 잴 곳이 없을 때만, 예: 165", text: $ki)
                    .keyboardType(.decimalPad).textFieldStyle(.roundedBorder).font(.title3)
                Button("키로 보폭 어림하기") {
                    guard let v = Double(ki.trimmingCharacters(in: .whitespaces)), v >= 100, v <= 220 else { alrigi("키를 100에서 220 사이의 센티미터로 넣어 주십시오."); return }
                    let b = JabongBopok.kiEorim(v)
                    JabongBopok.damgi(b, "ki")
                    Girok.shared.namgi("jb_bopok", ["ki": v, "bopok": b, "geunwon": "ki"])
                    ki = ""
                    alrigi("키 \(Int(v.rounded()))센티미터로 보폭을 \(JabongBopok.cm(b))센티미터로 어림했습니다. 어림이라 정확하지 않습니다. 걸어 잴 곳이 생기면 꼭 세 번 재 주십시오.")
                }
                .buttonStyle(KeunDanchu())
                TextField("보폭 (센티미터) — 아시는 값이 있을 때, 예: 65", text: $gap)
                    .keyboardType(.decimalPad).textFieldStyle(.roundedBorder).font(.title3)
                Button("넣은 값으로 담기") {
                    guard let v = Double(gap.trimmingCharacters(in: .whitespaces)), v >= 30, v <= 110 else { alrigi("30에서 110 사이의 센티미터로 넣어 주십시오."); return }
                    JabongBopok.damgi(v / 100, "ipryeok")
                    gap = ""
                    alrigi("보폭을 \(Int(v.rounded()))센티미터로 담았습니다.")
                }
                .buttonStyle(KeunDanchu())
                }
            }
            .padding()
        }
        .sokHwamyeon("내 보폭 재기")
    }

    private func georiGap() -> Double { Double(geori.trimmingCharacters(in: .whitespaces)) ?? 0 }

    private func sijakHagi() {
        let m = georiGap()
        if !kamera {
            guard m >= 5, m <= 100 else { alrigi("잴 거리를 5미터에서 100미터 사이로 넣어 주십시오. 10미터가 좋습니다."); return }
            sem.sijak()
            alrigi("\(Int(m.rounded()))미터를 \(JabongBopok.BBAREUGI[beon]) 걸음으로 곧게 걸으시고, 도착점에 닿으시면 다 걸었습니다를 눌러 주십시오.")
            return
        }
        let kamSijak = {
            JabongKameraGeori.shared.sijak()
            sem.sijak()
            alrigi("\(JabongBopok.BBAREUGI[beon]) 걸음으로 10미터 넘게 곧게 걸으시고, 멈추신 자리에서 다 걸었습니다를 눌러 주십시오.")
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: kamSijak()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async {
                    if ok { kamSijak() } else { kamera = false; alrigi("카메라 허락이 없어 미리 재 둔 곳으로 잽니다.") }
                }
            }
        default:
            // 카메라가 꺼져 있으면 알리고 바로 고치러 갈 수 있게 설정을 엶
            kamera = false
            alrigi("카메라가 꺼져 있어 미리 재 둔 곳으로 잽니다. 카메라로 재시려면 곧 열리는 설정에서 카메라를 켜 주십시오.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
            }
        }
    }

    private func majim() {
        var m = georiGap()
        let cho = Date().timeIntervalSince(sem.t0)
        if kamera {
            guard let kg = JabongKameraGeori.shared.kkeut(), kg.1 else {
                sem.kkeut { _ in }
                alrigi("카메라가 자리를 자주 놓쳐 거리를 믿을 수 없습니다. 밝은 곳에서 폰을 가슴 앞에 세워 들고 다시 걸어 주십시오."); return
            }
            if kg.0 < 5 { sem.kkeut { _ in }; alrigi("걸은 거리가 \(String(format: "%.1f", kg.0))미터로 짧습니다. 10미터 넘게 곧게 걸어 주십시오."); return }
            m = kg.0
        }
        sem.kkeut { n0 in
            guard let n = n0 else { alrigi("이 폰에서 걸음을 셀 수 없습니다. 설정 앱의 개인정보 보호에서 동작 및 피트니스를 허용해 주십시오."); return }
            let b = n > 0 ? m / Double(n) : 0
            if n < 5 || b < 0.25 || b > 1.2 {
                alrigi("\(n)걸음으로 셌습니다. \(Int(m.rounded()))미터 걸음으로 보기 어렵습니다. 출발점으로 돌아가 같은 빠르기로 다시 걸어 주십시오."); return
            }
            if let t = JabongBopok.bbareugiHwagin(beon, cho, han.first?.cho) { alrigi(t); return }
            let o = GrBopokHan(n: n, cho: (cho * 10).rounded() / 10, bopok: b, geori: (m * 100).rounded() / 100)
            if beon == 0, JabongBopok.isanghanga(b) {
                mutgi = o
                Girok.shared.namgi("jb_bopok_mutgi", ["bopok": b, "geori": m])
                alrigi("\(Int(m.rounded()))미터를 \(n)걸음에 걸으셨습니다. 보폭이 \(JabongBopok.cm(b))센티미터로 나와, 보통 어른 걸음과 많이 다릅니다. 실제로 걸으신 거리가 \(Int(m.rounded()))미터가 맞습니까? 거리가 틀리면 점지도의 모든 거리가 틀어집니다.")
                return
            }
            batda(o)
        }
    }

    /// 잰 것 하나를 받아 다음 차례로 — 셋을 채우면 담음
    private func batda(_ o: GrBopokHan) {
        let n = o.n, cho = o.cho, b = o.bopok, m = o.geori ?? 0, geoBeop = kamera ? "kamera" : "jaengot"
        han.append(o)
        Girok.shared.namgi("jb_bopok3", ["beon": beon, "georeum": n, "cho": cho, "bopok": b, "geori": m])
        if beon < 2 {
            beon += 1
            alrigi("\(n)걸음, \(Int(cho.rounded()))초였습니다. 보폭 \(JabongBopok.cm(b))센티미터입니다. " + JabongBopok.daeumMal(beon))
            return
        }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "ko_KR")
        let b3 = GrBopok3(geori: m, botong: han[0], ppareun: han[1], cheoncheon: han[2], nal: f.string(from: Date()), beop: geoBeop)
        JabongBopok.sebeon = b3
        JabongBopok.damgi(han[0].bopok, "jaem3")
        Jeomjido.bopokNamgigi(m, han[0].n, han[0].bopok, s.bopokMode)
        beon = 0; han = []
        alrigi(JabongBopok.majimMal(b3))
    }

    private func alrigi(_ t: String) {
        allim = t
        wiMal = JabongBopok.jigeumMal()
        SoriEngine.shared.mal(t)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { allimChojeom = true }
    }
}
