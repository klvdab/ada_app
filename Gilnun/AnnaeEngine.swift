// 안내 엔진 — 여정에 맞춰 길눈이 스스로 말합니다. 화면이 무엇이든, 폰이 잠겨도, 음악이 나와도 이 엔진이 돕니다.
// 2026-09-28 아침 길에서 드러난 일(화면이 잠기며 안내가 멈춤, 음악을 틀자 도착을 알아챌 주인이 없어짐)을 뿌리부터 막으려고,
// 안내는 화면이 아니라 이 엔진이 맡습니다.
//   걷기: 남은 거리와 시계 방향, 가까워질수록 자주, 방향이 틀어지면 바로, 제대로 가면 확신음, 사거리 알림, 곧 도착, 도착
//   차 안: 남은 거리 눈금(5·3·2·1킬로미터, 500·300·150미터), 지나는 길과 동네, 3분 넘게 말이 없으면 남은 거리
//   저절로 바꾸기: 빠르게 움직이면 곧장 차 안 안내로(묻지 않음), 목적지 가까이서 멈추고 걷기 시작하면 걷는 안내로
// 손을 쓰지 않아도 되게 하는 것이 원칙입니다(한 손에 지팡이, 한 손에 짐).
import Foundation
import Combine
import UIKit

enum Annae {
    static func geoMal(_ d: Double) -> String {
        if d >= 995 {
            let k = (d / 100).rounded() / 10
            return k == k.rounded() ? "\(Int(k))킬로미터" : String(format: "%.1f킬로미터", k)
        }
        if d >= 100 { return "\(Int((d / 10).rounded()) * 10)미터" }
        return "\(max(1, Int((d / 5).rounded()) * 5))미터"
    }

    /// 2.505.0 (이사장님 원칙 2026-12-18 「꼭 지키라」) 걷는 거리 말 하나로 — 아흔아홉 걸음까지는 걸음, 그보다 멀면 미터, 1킬로미터부터 킬로미터.
    ///   둘을 함께 말하지 않음. 보폭을 재지 않으셨으면 미터
    static func geotgiMal(_ d: Double, bopok: Double? = nil) -> String {
        let b = bopok ?? (Seoljeong.shared.bopokJaem ? Seoljeong.shared.bopok : 0)
        if b > 0.3 { let n = max(1, Int((d / b).rounded())); if n <= 99 { return "약 \(n)걸음" } }
        return "약 " + geoMal(d)
    }
    /// 걸음 수로 아는 거리(되짚어 나가기 등) — 아흔아홉이 넘으면 내 보폭으로 미터
    static func georeumGeori(_ n: Int) -> String {
        guard n > 99, Seoljeong.shared.bopokJaem, Seoljeong.shared.bopok > 0.3 else { return "\(n)걸음" }
        return "약 " + geoMal(Double(n) * Seoljeong.shared.bopok)
    }

    static func sigyeMal(_ s: Int) -> String { s == 0 ? "" : ", \(s)시 방향" }

    static func sigyeCha(_ a: Int, _ b: Int) -> Int {
        let c = abs(a - b) % 12
        return min(c, 12 - c)
    }

    // MARK: 2.77.0 (261015-I31, 이사장님 승인 2026-10-15 「1」) 부른 콜 이름으로 탈것 말하기
    /// 「서울 나비콜(바우처택시)」 → 「나비콜」
    static func kolJjalbeun(_ n: String) -> String {
        let a = n.replacingOccurrences(of: #"\(.*?\)"#, with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        return a.split(separator: " ").last.map(String.init) ?? a
    }
    /// 탈것 이름 — 차인데 3시간 안에 차 부르기로 부른 콜이 있으면 그 콜 이름(복지콜·나비콜·장애인콜택시)
    static func talgeotIreum(_ t: Talgeot) -> String {
        if t == .cha, let h = ChaBureugi.shared.choegeun {
            let k = kolJjalbeun(h.ireum)
            if !k.isEmpty { return k }
        }
        return t.ireum
    }
    /// 받침(없으면 nil, 있으면 종성 번호)
    static func batchim(_ w: String) -> Int? {
        guard let c = w.unicodeScalars.last, c.value >= 0xAC00, c.value <= 0xD7A3 else { return nil }
        let j = Int((c.value - 0xAC00) % 28)
        return j == 0 ? nil : j
    }
    static func eulReul(_ w: String) -> String { batchim(w) == nil ? "를" : "을" }
    /// 로·으로 — ㄹ 받침은 「로」
    static func ro(_ w: String) -> String { let b = batchim(w); return (b == nil || b == 8) ? "로" : "으로" }
}

final class AnnaeEngine: ObservableObject {
    private var chaSijakT = Date.distantPast   // 2.514.0
    static let shared = AnnaeEngine()

    @Published private(set) var namEunGeori: Double?

    private var ssak = Set<AnyCancellable>()
    private var majimakMal = Date.distantPast
    private var majimakGeoriMal: Double?
    private var majimakSigye = 0
    private var gotMal = false
    private var chaGeori = Set<Int>()
    private(set) var majimakGil = ""
    private var majimakDong = ""
    private var gilMuleun = Date.distantPast
    private var gilMutneunJung = false
    private var neagori: [Neagori] = []
    private var neagoriJari: (Double, Double)?
    private var neagoriBatneunJung = false
    private var malHanNeagori: [String: Date] = [:]
    private var neurinSijak: Date?
    private var neurinGeoreum = 0
    private var naerimPandan = NaerimPandan()
    private var hwaksinTtae = Date.distantPast
    private var naonGijun: Int?
    private var gilMalTtae = Date.distantPast

    private var yj: YeojeongEngine { YeojeongEngine.shared }

    init() {
        WichiEngine.shared.saeWichi
            .receive(on: DispatchQueue.main)
            .sink { [weak self] w in self?.wichiBatda(w) }
            .store(in: &ssak)
        YeojeongEngine.shared.$sokdoChujeong
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] t in self?.talgeotBakkwim(t) }
            .store(in: &ssak)
        // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 기차로 알게 되면(기차역에서 탐·시속 150) 어느 단계에서든 기차 안 안내로
        _ = TalgeotJikimi.shared   // 2.64.0 배 알아보기·내리셨는지 여쭙기를 켬
        YeojeongEngine.shared.jikimSinho
            .receive(on: DispatchQueue.main)
            .sink { [weak self] tk in self?.jikimRo(tk.0, tk.1) }
            .store(in: &ssak)
    }

    /// 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 기차·배로 알았음 — 지하철·차 안내를 멈추고 그 탈것 안 안내로, 바로잡는 단추를 그 자리에
    private func jikimRo(_ t: Talgeot, _ kkadak: String) {
        guard let y = yj.jigeum else { return }
        if y.barojabeum && y.talgeot != t { return }
        let jeomGeotgi = JeomEngine.shared.tagoGaneunJung
        if jeomGeotgi { return }
        let iMi = y.danggye == .taneunJung && y.jiha == nil && y.beoseu == nil && y.talgeot == t && !kkadak.contains("목적지")
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.jihaNoki(nil)
        yj.beoseuNoki(nil)
        yj.talgeotJeonghagi(t, barojabeum: y.barojabeum && y.talgeot == t)
        if y.danggye != .taneunJung { yj.danggyeBakkugi(.taneunJung) }
        dasiSijak()
        if !iMi {
            yj.talgeotMokrokPyeolgi(jadong: true)   // 2.90.0 길눈이 스스로 안 것이니 탈것 목록을 3분 펼쳐 둠
            malHagi("\(t.ireum)를 타신 것으로 압니다. \(y.mokjeok.ireum)까지 \(t.ireum) 안 안내를 합니다. \(t.ireum)가 아니면 바로 아래 탈것 목록에서 바로잡으십시오.")
        } else if kkadak.contains("목적지") {
            malHagi("\(t.ireum)로 가시는 중이니 \(y.mokjeok.ireum)까지 \(t.ireum) 안 안내를 합니다.")
        }
        Girok.shared.namgi("jadong_jikim", ["tal": t.rawValue, "kkadak": kkadak])
        jigeumBoda()
    }

    // MARK: 이용자가 누르는 일

    /// 2.12.6 새 목적지를 정하기 전에 하던 안내를 조용히 모두 끔 — 걷던 점지도, 지하철 안내, 이어 걷기 기록(이사장님 승인 1)
    func saeMokjeokJunbi() {
        if !(Seoljeong.shared.neulBogi && BogiNun.shared.kyeojim), !KameraNunIl.geudaeroDum, let k = KameraNunIl.kkeugi() { SoriEngine.shared.mal(k, .jeongbo) }   // 빌드 12 (이사장님 12-24 15시 18분) 늘 보는 눈은 길 안내에도 뜬 채로 길이동모드 — 2.119.0 (261027-I73, 이사장님 승인 2026-10-27 「1」) 길 안내를 시작하면 카메라 눈은 끔(화면 단추로 시작하실 때도)
        MunIkkeulgi.shared.meomchugi()   // 2.76.0 안드로이드와 같게(이사장님 승인 2026-10-15 「1」) — 도착 뒤 문까지 이끌기가 새 목적지 안내와 겹치지 않게
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        namEunGeori = nil
    }

    /// 2.12.6 하던 일 멈추기 — 안내, 따라 걷기, 묻던 말, 신호기 찾기, 길눈의 말을 모두 멈추고 첫 화면으로(2.516.11부터 통역·음악·방송도 끝냄)
    func haneunIlMeomchum() {
        // 2.516.11 (이사장님 12-28 0시 20분 「도저히 끝내지 않고 버티는 것들 확실한 끝내기 버튼이 있어야해」) 통역·외국말 소리·라디오·TV·음악 방송·걸으며 듣는 음악도 모두 끝냄
        if Tongyeok.shared.dolda { Tongyeok.shared.kkeut("danchu") }
        Tongyeok.shared.oegukGeuman()
        BangsongEngine.shared.geuman(malHagi: false)
        GeoneunEumak.shared.meomchugi()
        BeoseuTagi.shared.kkeut()   // 2.502.0 버스 지켜보기·버스 안 안내도 멈춤
        if DoeEngine.shared.sangtae == .annae { DoeEngine.shared.annaeGeuman() }   // 2.13.0 되짚어 나가기 안내도 멈춤(기억한 길은 그대로)
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.kkeut()
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 콜 차 못 박기를 풀고, 묵은 탈것 판단을 처음부터
        ChaBureugi.shared.kolPulgi("meomchum")
        TalgeotGamji.shared.saeroSijak()
        yj.talgeotChoGihwa()
        namEunGeori = nil
        dasiSijak()
        MalHagi.shared.mureumChoGihwa()
        MalgilEngine.shared.geuman(malHagi: false)   // 2.73.0 안드로이드와 같게 — 말로 그린 길 따라 걷기도 말없이 멈춤
        SinhogiEngine.shared.chatgiKkeugi()
        MunChatgi.shared.kkeugi(malHagi: false)   // 2.15.0 문 찾기도 멈춤
        MunIkkeulgi.shared.meomchugi()            // 2.66.0 문까지 이끌기도 멈춤
        // 빌드 12 늘 보는 눈을 켜 두셨으면 카메라 눈은 하던 일을 멈춰도 그대로(눈 감아로 감음) — 그 일꾼들(글자·사람·상품·물건)도 함께 둠
        let nunDum = false   // 2.516.14 할일장 50 하던 일 멈추기는 카메라 눈도 감음(기본은 감은 눈)
        if !nunDum {
        BogiNun.shared.kkeugi(malHagi: false)     // 2.511.0 카메라 눈(함께 보기)도 멈춤
        GeulIlgi.shared.kkeugi(malHagi: false)    // 2.16.0 즉석 글자 읽기도 멈춤
        SaramGamji.shared.kkeugi(malHagi: false)  // 2.18.0 사람 감지도 멈춤
        SangpumIlgi.shared.kkeugi(malHagi: false) // 2.20.0 상품 바코드 읽기도 멈춤
        JipyeSaek.shared.kkeugi(malHagi: false)  // 2.21.0
        Hanmadi.shared.kkeugi(malHagi: false)  // 2.23.0
        }
        GarikiIlgi.shared.kkeugi(malHagi: false)  // 2.17.0 가리키고 말하기도 멈춤
        BitAlgi.shared.kkeugi(malHagi: false)  // 2.22.0
        TeokAllim.shared.kkeugi(malHagi: false)  // 2.24.0
        GanpanAllim.shared.kkeut()  // 2.25.0
        SoriEngine.shared.modu_geodugi()
        TabGil.shared.tab = 0
        GilGil.shared.cheotHwamyeon()
        Girok.shared.namgi("haneunil_meomchum", [:])
        GilGyehoek.shared.geuman("haneunil_meomchum")   // 2.142.0 하던 일 멈춤은 여정 계획도 멈춤
        SoriEngine.shared.mal("하던 일을 멈췄습니다. 어디로 가실까요?")
    }

    /// 목적지를 정하고 걸어가기
    /// 2.143.0 jeomHwakin: 점지도가 있는지 이미 살폈는가(점지도 엔진이 살핀 뒤 부를 때만 참) — 거짓이면 먼저 점지도를 살핌
    func georeoGagi(_ j: Jangso, jeomHwakin: Bool = false) {
        if HeorakAllim.shared.annaeMakgi() { return }   // 2.110.0 위치 없이는 시작하지 않음
        if !jeomHwakin {
            JeomEngine.shared.georeoGagiBoda(j) { q in if let q = q { MalHagi.shared.jeomMureumAllim(q) } }
            return
        }
        saeMokjeokJunbi()
        yj.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
        georeoGagi(jeomHwakin: true)
    }

    /// 목적지를 정하고 차에 탐
    func chaTagi(_ j: Jangso) {
        if HeorakAllim.shared.annaeMakgi() { return }   // 2.110.0 위치 없이는 시작하지 않음
        saeMokjeokJunbi()
        yj.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
        chaTatda()
    }

    /// 2.90.0 (261017-I44, 이사장님 승인 2026-10-17) 목적지를 정하고 기차·배로 — 목적지 화면의 「기차로 가기」·「배로 가기」
    ///   (부산역을 목적지로 정하고 기차가 없어 차로 가기를 누르셔야 했던 일)
    func talgeotRoGagi(_ j: Jangso, _ t: Talgeot) {
        if HeorakAllim.shared.annaeMakgi() { return }   // 2.110.0 위치 없이는 시작하지 않음
        saeMokjeokJunbi()
        yj.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
        talgeotBarojapgi(t)
    }

    /// 2.90.0 (261017-I44, 이사장님 승인 2026-10-17) 차로 정하셨는데 기차역 근처에서 먼 기차역으로 가시면 기차인지 한 번 여쭙고 탈것 목록을 펼쳐 둠
    private var gichaMuleunYeojeong: Date?
    private func gichaYeokMutgi() {
        guard let y = yj.jigeum, y.talgeot == .cha, gichaMuleunYeojeong != y.sijak,
              let w = WichiEngine.shared.jigeum,
              let yeok = GichaYeok.gichaInga(tan: w.lat, w.lon, mok: y.mokjeok) else { return }
        gichaMuleunYeojeong = y.sijak
        yj.talgeotMokrokPyeolgi(jadong: true)
        Girok.shared.namgi("gicha_mureum", ["yeok": yeok])
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self = self, self.yj.jigeum?.talgeot == .cha else { return }
            self.malHagi("\(yeok)역 근처에서 먼 기차역으로 가십니다. 기차를 타셨습니까? 기차이시면 바로 아래 탈것 목록에서 기차를 타고 있습니다를 누르시거나 기차 탔어라고 말씀해 주십시오.")
        }
    }

    /// 목적지를 정하고 지하철로 — 먼저 타는 역 출구까지 걷는 안내
    func jihacheolGagi(_ j: Jangso, _ g: JihaGil, malEopsi: Bool = false) {
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
        yj.jihaNoki(g)
        yj.talgeotJeonghagi(.jihacheol, barojabeum: true)
        yj.danggyeBakkugi(.taneunGotKkaji)
        dasiSijak()
        if malEopsi { return }
        // 2.516.7 (12-26 06시 46분 동호대교를 건너는 열차 안에서 옥수역까지 1.3킬로미터를 걸으라 한 일)
        if WichiEngine.shared.tagoGaneunJung {
            Girok.shared.namgi("jiha_tagoitda", [:])
            malHagi("빠르게 움직이고 계셔서 걷는 안내는 하지 않습니다. 이미 열차를 타셨으면 지하철 탔어라고 말씀해 주십시오. 역으로 가시는 중이면 내리신 뒤에 역까지 안내합니다.")
            return
        }
        malHagi("\(g.ipgu.ireum)까지 위성으로 걷는 안내를 시작합니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오.")   // 261201 이사장님 결정 「2」 위성 걷기는 시작할 때 꼭 알림
        jigeumBoda()
    }

    /// 목적지를 정하고 버스로 — 먼저 정류장까지 걷는 안내
    func beoseuGagi(_ j: Jangso, _ jr: Jeongryujang) {
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
        yj.beoseuNoki(BeoseuGil(jeongryujang: jr, dochak: false))
        yj.talgeotJeonghagi(.beoseu, barojabeum: true)
        yj.danggyeBakkugi(.taneunGotKkaji)
        dasiSijak()
        malHagi("\(jr.ireum) 정류장까지 위성으로 걷는 안내를 시작합니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오.")
        jigeumBoda()
    }

    /// 버스에 탔습니다
    func beoseuTatda() {
        mokBaro()
        guard yj.jigeum != nil else { return }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 지하철 안내·열차 탐 살피기를 멈춤(버스 흔들림을 "열차가 움직이는 것 같습니다"로 보지 않게)
        JihacheolEngine.shared.meomchugi()
        yj.talgeotJeonghagi(.beoseu, barojabeum: true)
        yj.danggyeBakkugi(.taneunJung)
        dasiSijak()
        malHagi("버스 안 안내를 시작합니다.")
        BeoseuTagi.shared.tanHu()
        jigeumBoda()
    }

    /// 탈것 바로잡기 — 바로잡은 것이 가장 앞섬
    func talgeotBarojapgi(_ t: Talgeot) {
        if t != .georeum { mokBaro() }
        guard let y0 = yj.jigeum else { return }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 찾던 지하철 길이 늦게 돌아와 바로잡으신 것을 덮지 않게 세대 번호를 올림
        JihacheolEngine.shared.sedaeOllim()
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 지하철·버스·기차·고속버스·걸음으로 바로잡으시면 콜 차 못 박기를 풂
        //   (지하철로 바로잡아도 콜 차로 남아 "차에 타셨습니다"라 하고 탈것 판단이 다시 차로 기울던 일)
        if t != .cha { ChaBureugi.shared.kolPulgi("barojapgi") }
        // 2.61.0 지하철로 바로잡으시면 — 지하철 길을 찾아 타고 가는 중의 역 알림으로
        if t == .jihacheol {
            jihacheolBarojapgi(y0)
            TalgeotGamji.shared.barojapgi(t)
            return
        }
        // 2.44.0 (261004-I2, 2026-10-04 KTX 부산행, 이사장님 승인) — 전에는 이름표만 바꾸고 돌던 지하철 안내를 그대로 두어
        // 화면은 기차인데 말은 지하철이었음. 차·기차·고속버스로 바로잡으시면 지하철·버스 안내를 멈추고 곧바로 탄 안내로 넘어감
        // 2.61.0 버스로 바로잡으셔도 같게(지하철 안내 중 버스로 바로잡으면 이름표만 바뀌고 역 알림이 이어지던 일)
        guard t == .cha || t == .gicha || t == .gosokbeoseu || t == .beoseu || t == .seonbak else {
            yj.talgeotBarojapgi(t)
            TalgeotGamji.shared.barojapgi(t)
            malHagi("\(t.ireum)로 알겠습니다.")
            return
        }
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.jihaNoki(nil)
        yj.beoseuNoki(nil)
        yj.talgeotBarojapgi(t)
        yj.danggyeBakkugi(.taneunJung)
        dasiSijak()
        malHagi("\(t.ireum)로 알겠습니다. \(t.ireum) 안 안내를 시작합니다.")
        Girok.shared.namgi("barojapgi_tal", ["tal": t.rawValue])
        TalgeotGamji.shared.barojapgi(t)   // 2.61.0 탈것 알아채기에도 알림(안내는 다시 바꾸지 않음)
        jigeumBoda()
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 지하철로 바로잡으심 — 지하철 길이 있으면 역 알림을, 없으면 타고 가는 중으로 길을 찾아 역 알림
    private func jihacheolBarojapgi(_ y: Yeojeong) {
        Girok.shared.namgi("barojapgi_tal", ["tal": Talgeot.jihacheol.rawValue])
        if let g = y.jiha, !g.kkeutnam, y.danggye == .taneunGotKkaji || y.danggye == .taneunJung {
            yj.talgeotBarojapgi(.jihacheol)
            JihacheolEngine.shared.jadongPulgi()   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 바로잡으신 지하철은 땅 위 구간에서 차로 되돌리지 않음
            if y.danggye == .taneunJung && JihacheolEngine.shared.dolgo {
                malHagi("지하철로 알겠습니다.")
            } else {
                JihacheolEngine.shared.tatda(jadong: false)
            }
            return
        }
        JeomEngine.shared.yeojeongKkeut()
        GanpanAllim.shared.kkeut()
        yj.jihaNoki(nil)
        yj.beoseuNoki(nil)
        yj.talgeotBarojapgi(.jihacheol)
        yj.danggyeBakkugi(.taneunJung)
        dasiSijak()
        malHagi("지하철로 알겠습니다. 지하철 길을 찾습니다.")
        let mok = Jangso(ireum: y.mokjeok.ireum, juso: y.mokjeok.juso, lat: y.mokjeok.lat, lon: y.mokjeok.lon)
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 이용자가 바로잡으신 지하철 — 짐작 안내가 아니므로 jadong: false
        JihacheolEngine.shared.jungganSijak(mok, jadong: false) { [weak self] ok, mal in
            if ok { Girok.shared.namgi("barojapgi_jihacheol", [:]) }
            // 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 역 안내를 못 시작하면 차 안내로 넘어가지 않고 타신 역을 여쭘
            else { self?.tanYeokMutgi(mal == JihacheolEngine.tanYeokMureum ? "" : mal) }
        }
    }

    /// 2.141.0 (261126) 걸어서 가기에 너무 먼 곳(10킬로미터 넘게)은 한 번 여쭙고, 1분 안에 다시 걸어서 가자고 하셔야 시작함
    ///   (11-26 새벽 「이따가 가자」를 251킬로미터 밖 곳으로 찾은 뒤 「걸어서」에 곧바로 걷기 안내를 시작했던 일)
    private var meonGilMureun: Date?
    /// 2.504.0 (261212) 이용자가 「걸어서」, 「걷자」, 「도보」라고 말씀하신 때 — 2분 안이면 멀어도 곧바로 걷기 안내(점지도를 먼저 살피는 동안도 넉넉하게)
    static var georeoMalTtae = Date.distantPast
    /// 2.143.0 (261126 이사장님 지시 「앞으로 어디서든 안내가 시작되면 점지도가 있는지를 먼저 확인하고 없을 때만 위성을 연결」)
    ///   걷는 안내는 어느 길로 시작하든 이 관문을 지남 — 점지도를 살피지 않고 왔으면 먼저 점지도 엔진에 넘김
    ///   (11-26 17시 46분 국립극장 다시 가기가 5미터 옆 C급 점지도를 살피지 않고 위성으로만 간 일)
    func georeoGagi(jeomHwakin: Bool = false) {
        guard let yy = yj.jigeum else { return }
        if !jeomHwakin && !JeomEngine.shared.georeoJung && JeomEngine.shared.muleum == nil && !JeomEngine.shared.bulleoneun {
            let j = Jangso(ireum: yy.mokjeok.ireum, juso: yy.mokjeok.juso, lat: yy.mokjeok.lat, lon: yy.mokjeok.lon)
            Girok.shared.namgi("jeom_gwanmun", ["mok": j.ireum])
            JeomEngine.shared.georeoGagiBoda(j) { q in if let q = q { MalHagi.shared.jeomMureumAllim(q) } }
            return
        }
        var meon: Double = yy.yegeori ?? 0
        if let w = WichiEngine.shared.jigeum { meon = WichiEngine.geori(w.lat, w.lon, yy.mokjeok.lat, yy.mokjeok.lon) }
        // 2.504.0 (261212, 이사장님 말씀) 길눈의 기준은 3킬로미터 — 넘으면 걷기 대신 지하철·버스 길을 여쭘.
        //   「걸어서 가자」라고 또렷이 말씀하신 때(2분 안)만 멀어도 곧바로 걷기. 같은 곳을 다시 고르신 것은 걷자는 말로 보지 않음
        //   (12-12 08:51 안드로이드에서 16킬로미터 식당을 다시 고르시자 20킬로미터 걷는 길을 시작했던 일)
        if meon > 3_000 {
            let km = (meon / 100).rounded() / 10
            let kmMal = km >= 10 ? "\(Int(km.rounded()))" : String(format: "%.1f", km)
            if Date().timeIntervalSince(AnnaeEngine.georeoMalTtae) < 120 {
                AnnaeEngine.georeoMalTtae = .distantPast
                Girok.shared.namgi("meon_georeum", ["km": Int(meon / 1000), "ne": true])
            } else {
                Girok.shared.namgi("meon_georeum", ["km": Int(meon / 1000), "ne": false])
                let j = Jangso(ireum: yy.mokjeok.ireum, juso: yy.mokjeok.juso, lat: yy.mokjeok.lat, lon: yy.mokjeok.lon)
                let ap = "\(yy.mokjeok.ireum)까지는 \(kmMal)킬로미터라 걷기에는 멉니다. 탈것으로 가는 길을 말씀드립니다. 걸어서 가시려면 걸어서 가자라고 말씀해 주십시오. "
                if MalHagi.shared.meonGilGyehoek(j, apMal: ap) { return }
                malHagi("\(yy.mokjeok.ireum)까지는 \(kmMal)킬로미터라 걷기에는 멉니다. 지하철이나 버스로 가시려면 교통편 알려 줘, 걸어서 가시려면 걸어서 가자라고 말씀해 주십시오.")
                return
            }
        }
        if JeomEngine.shared.dochakHam { JeomEngine.shared.yeojeongKkeut() }   // 점지도로 닿은 뒤 다시 걸으시면 위성 안내로
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걸어서 가시면 지하철 안내·열차 탐 살피기를 멈춤(뒤에 버스·차 흔들림을 "열차가 움직이는 것 같습니다"로 보지 않게)
        JihacheolEngine.shared.meomchugi()
        yj.talgeotJeonghagi(.georeum, barojabeum: false)
        yj.danggyeBakkugi(.namEunGil)
        dasiSijak()
        // 2.50.0 흰지팡이 당부, 보폭을 재기 전이면 미터로 안내한다고 알림(이사장님 승인)
        malHagi("위성으로 걷는 안내를 시작합니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오." + (Seoljeong.shared.bopokJaem ? "" : " 보폭을 아직 재지 않으셔서 걸음 수 대신 미터로 알려 드립니다."))
        NunGwanri.georeumTteugi("geotgi")   // 2.516.14 할일장 50 걸을 때는 카메라 눈을 뜸
        jigeumBoda()
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) barojabeum: 이용자가 차라고 하셨는가 — 지하철 짐작이 빗나가 차 안 안내로 넘어갈 때는 false
    func chaTatda(mal: String? = nil, barojabeum: Bool = true) {
        mokBaro()
        guard yj.jigeum != nil else { return }
        // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 기차·배 안에서 목적지를 바꾸시거나 「타고 가는 중」으로 이어질 때 차로 덮지 않음
        if let jt = yj.jikimTalgeot, mal == nil {
            jikimRo(jt, "목적지를 바꾸심")
            return
        }
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.jihaNoki(nil)
        yj.beoseuNoki(nil)
        yj.talgeotJeonghagi(.cha, barojabeum: barojabeum)
        yj.danggyeBakkugi(.taneunJung)
        dasiSijak()
        let m = mal ?? "\(Annae.talgeotIreum(.cha)) 안 안내를 시작합니다."   // 2.77.0 부른 콜이면 「복지콜 안 안내」
        if !m.isEmpty { malHagi(m) }
        jigeumBoda()
        if barojabeum { gichaYeokMutgi() }   // 2.90.0
    }

    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 점지도 시작점으로 가던 중이면 여정을 마지막 목적지로 되돌림(탈것을 타시거나 내리실 때, 목적지가 더 가까워졌을 때)
    @discardableResult
    private func mokBaro() -> Bool {
        guard let k = jeomKkeutMok else { return false }
        let sj = jeomSijakMok
        jeomKkeutMok = nil; jeomSijakMok = nil
        // 그사이 다른 곳으로 새로 정하셨으면 묵은 목적지로 되돌리지 않음
        guard let y = yj.jigeum, let s = sj, WichiEngine.geori(y.mokjeok.lat, y.mokjeok.lon, s.lat, s.lon) < 1 else { return false }
        yj.jeonghagi(Mokjeok(ireum: k.ireum, lat: k.lat, lon: k.lon, juso: k.juso))
        Girok.shared.namgi("jeom_mok_baro", ["mok": String(k.ireum.prefix(20))])
        return true
    }

    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 시작점으로 걷는 중인데 마지막 목적지 100미터 안에 드셨고 시작점보다 가까우면 목적지로 바로
    private func sijakBodaMok(_ w: Wichi, _ y: Yeojeong) -> Bool {
        guard let k = jeomKkeutMok, y.danggye == .namEunGil, !w.georeumChu, w.ochae <= 30 else { return false }
        let kd = WichiEngine.geori(w.lat, w.lon, k.lat, k.lon)
        guard kd <= 100, kd < WichiEngine.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon), mokBaro() else { return false }
        yj.talgeotJeonghagi(.georeum, barojabeum: false)
        yj.danggyeBakkugi(.namEunGil)
        dasiSijak()
        malHagi("\(k.ireum)에 더 가까이 오셨습니다. 점지도 시작점으로 가지 않고 \(k.ireum) 쪽으로 바로 안내합니다.")
        return true
    }

    /// 2.516.9 (할일장 대클 15번, 이사장님 12-27 15시 5분 「1」) 화면의 「내렸습니다」 단추 — 시속 20킬로미터가 넘게 달리는 중이면 5초 안에 한 번 더 누르셔야 바꿈
    ///   (26일 19시 6분 시속 97킬로미터로 달리는 중 보이스오버 초점이 머문 단추가 눌려 차 안내가 끊긴 일)
    private var naerimDanchuT = Date.distantPast
    func naeryeotdaDanchu() {
        if naerimHwaginPillyo(malRo: false) { return }
        naeryeotda()
    }

    /// 2.516.17 (할일장 대클 15번, 이사장님 12-28 21시 19분 「그래」) 말로 「내렸어」·「걸어갈게」 하셔도 달리는 중이면 한 번 더 여쭘 — 단추와 같은 5초
    ///   참이면 여쭈었으니 내리지 말 것. 5초 안에 다시 말씀하시거나 누르시면 거짓을 돌려 내림
    func naerimHwaginPillyo(malRo: Bool) -> Bool {
        let sok = WichiEngine.shared.jigeum?.sokdo ?? 0
        if sok > 5.6 && Date().timeIntervalSince(naerimDanchuT) > 5 {
            naerimDanchuT = Date()
            Girok.shared.namgi("naerim_danchu_hwagin", ["sisok": Int(sok * 3.6), "mal": malRo])
            SoriEngine.shared.kkokMal("지금 차가 시속 \(Int((sok * 3.6).rounded()))킬로미터로 달리는 중입니다. 정말 내리셨으면 5초 안에 " + (malRo ? "한 번 더 내렸어라고 말씀해 주십시오." : "한 번 더 누르십시오."))
            return true
        }
        naerimDanchuT = .distantPast
        return false
    }

    func naeryeotda(jadong: Bool = false, mal: String? = nil) {
        mokBaro()
        guard yj.jigeum != nil else { return }
        JihacheolEngine.shared.meomchugi()
        GanpanAllim.shared.kkeut()   // 2.25.0 창밖 간판 읽기 카메라 끔
        yj.talgeotJeonghagi(.georeum, barojabeum: false)
        yj.danggyeBakkugi(.namEunGil)
        if !jadong { yj.talgeotMokrokJeopgi() }   // 2.90.0 손수 내렸다고 하셨으면 탈것 목록을 접음
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 내리셨으니 콜 차 못 박기를 풀고, 탈것 알아채기도 걸음으로
        ChaBureugi.shared.kolPulgi(jadong ? "naerim_jadong" : "naerim")
        TalgeotGamji.shared.barojapgi(.georeum)
        dasiSijak()
        // 2.77.0 (261015-I31, 이사장님 승인 2026-10-15 「1」) 내리시면 점지도가 있는지 먼저 살핌 — 있으면 바로 문까지, 없으면 방향으로
        malHagi(mal ?? (jadong ? "차에서 내리신 것 같습니다. 점지도가 있는지 확인해 드리겠습니다." : "내리셨습니다. 점지도가 있는지 확인해 드리겠습니다."))
        NunGwanri.georeumTteugi("naerim")   // 2.516.14 할일장 50 내려 걸으시면 카메라 눈을 뜸
        Girok.shared.namgi("naerim", ["jadong": jadong])
        naerimJeomBoda()
    }

    // MARK: 2.77.0 내린 뒤 점지도 살피기
    private var jeomBoneun = false
    private var jeomBoSedae = 0

    private func naerimJeomBoda() {
        WichiEngine.shared.sijak()
        guard let y = yj.jigeum, let w = WichiEngine.shared.jigeum else { jigeumBoda(); return }
        jeomBoSedae += 1
        let sd = jeomBoSedae
        jeomBoneun = true
        let mok = Jangso(ireum: y.mokjeok.ireum, juso: y.mokjeok.juso, lat: y.mokjeok.lat, lon: y.mokjeok.lon)
        Task {
            let m = await Jeomjido.matneunGil(w, mok)
            // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 바로 걸을 점지도가 없어도, 들를 만한 시작점이 있으면 그곳부터 점지도로
            if m == nil, let x = await Jeomjido.mokjeokJeomGil(w, mok), Jeomjido.deulreolManhan(w.lat, w.lon, mok, x.sijak) {
                await MainActor.run {
                    guard sd == self.jeomBoSedae, self.jeomBoneun else { return }
                    self.jeomBoneun = false
                    Girok.shared.namgi("naerim_jeom", ["iss": true, "sijak": true])
                    JeomEngine.shared.sijakKkaji(x.sijak, mok)
                }
                return
            }
            await MainActor.run { self.jeomBoKkeut(sd, mok, m) }
        }
        // 10초 안에 답이 없으면 방향으로
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { self.jeomBoKkeut(sd, mok, nil) }
    }

    private func jeomBoKkeut(_ sd: Int, _ mok: Jangso, _ m: (String, [JeomGugan])?) {
        guard sd == jeomBoSedae, jeomBoneun else { return }
        jeomBoneun = false
        if let mm = m {
            Girok.shared.namgi("naerim_jeom", ["iss": true])
            malHagi("점지도가 있습니다. 바로 문까지 안내하겠습니다.")
            JeomEngine.shared.naerinDwiGeotgi(mok, mm.1)
        } else {
            Girok.shared.namgi("naerim_jeom", ["iss": false])
            malHagi("점지도가 아직 없어 위성으로 방향을 안내해 드리겠습니다. 위성은 몇 미터씩 틀릴 수 있습니다. 흰지팡이를 꼭 짚고 발밑을 살펴 주십시오.")
            jigeumBoda()
        }
    }

    func kkeut() {
        JeomEngine.shared.yeojeongKkeut()   // 2.10.0 점지도 따라 걷기도 함께 마침
        JihacheolEngine.shared.meomchugi()
        yj.kkeut()
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 콜 차 못 박기를 풀고, 묵은 탈것 판단을 처음부터
        ChaBureugi.shared.kolPulgi("kkeut")
        TalgeotGamji.shared.saeroSijak()
        yj.talgeotChoGihwa()
        namEunGeori = nil
        dasiSijak()
        malHagi("여정을 끝냈습니다.")
        NunGwanri.gamgi("kkeut", georeumDo: true)   // 2.516.14
    }

    /// 2.142.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」) 여정 계획의 비행기 차례 — 공항까지의 안내를 말없이 끝내고 쉼(내리는 공항 둘레에서 여정 계획이 다음 차례를 시작)
    func gyehoekSwim() {
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.kkeut()
        TalgeotGamji.shared.saeroSijak()
        yj.talgeotChoGihwa()
        namEunGeori = nil
        dasiSijak()
    }

    // MARK: 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 타신 역 여쭙기·「여기는 ○○역이야」·「틀렸어」

    private var jihaGilEopseumTtae = Date.distantPast
    private var jihaMutSu = 0
    private var jihaMutYeojeong: Date?

    /// 타신 역을 여쭙고 마이크를 엶 — 대답은 말로 하기가 tanYeokDap 으로 넘김
    func tanYeokMutgi(_ apMal: String, chaDo: Bool = false) {
        jihaGilEopseumTtae = Date()
        Girok.shared.namgi("tanyeok_mureum", ["ap": String(apMal.prefix(40))])
        let q = (apMal.isEmpty ? "" : apMal + " ") + "지하철 역 안내를 시작하지 못했습니다. 어느 역에서 타셨습니까? 약수역처럼 말씀해 주십시오." + (chaDo ? " 지하철이 아니면 택시야라고 말씀해 주십시오." : "")
        MalHagi.shared.tanYeokMutgi(q)
    }

    /// 타신 역 대답 — 먼저 지하철 역 이름이 맞는지 보고(맞지 않으면 탈것·차례를 바꾸지 않음), 그 역에서 목적지까지 지하철 길을 찾아
    ///   타고 가시는 중이면 곧장 역 알림, 역 가까이(땅속)면 그 역에서 열차를 기다림, 멀면 그 역까지 걷는 안내
    func tanYeokDap(_ ireum: String, _ dap: @escaping (String, Bool) -> Void, mureumDap: Bool = false) {
        guard let y0 = yj.jigeum else { dap("가시는 곳을 먼저 말씀해 주십시오. 어디로 가실까요?", true); return }
        let mok = Jangso(ireum: y0.mokjeok.ireum, juso: y0.mokjeok.juso, lat: y0.mokjeok.lat, lon: y0.mokjeok.lon)
        let yn = ireum.hasSuffix("역") ? ireum : ireum + "역"
        let ho = JihacheolEngine.shared.hoseonHint
        Task {
            var n0 = await JihacheolEngine.yeokIreum(ireum, hoseon: ho)
            if n0 == nil && ho != nil { n0 = await JihacheolEngine.yeokIreum(ireum) }
            let nn = n0
            await MainActor.run {
                guard let n = nn else {
                    Girok.shared.namgi("tanyeok_dap", ["yeok": ireum, "ok": false, "kkadak": "역 없음"])
                    if mureumDap {
                        dap("", false)
                        MalHagi.shared.tanYeokMutgi("\(yn)을 지하철 역 자료에서 찾지 못했습니다. 역 이름만 다시 말씀해 주십시오.")
                    } else {
                        dap("\(yn)을 지하철 역 자료에서 찾지 못했습니다.", false)
                    }
                    return
                }
                dap("\(n)역에서 가는 지하철 길을 찾습니다.", false)
                guard let y = self.yj.jigeum else { return }
                let tagoIt = y.danggye == .taneunJung || (TalgeotGamji.shared.majimakTalgeot.map { Date().timeIntervalSince($0) < 60 } ?? false)
                if tagoIt {
                    if y.danggye != .taneunJung { self.yj.danggyeBakkugi(.taneunJung) }
                    if y.talgeot != .jihacheol || !y.barojabeum { self.yj.talgeotBarojapgi(.jihacheol) }
                    TalgeotGamji.shared.barojapgi(.jihacheol)
                    JihacheolEngine.shared.jungganSijak(mok, jadong: false, buteoYeok: n) { [weak self] ok, mal in
                        if ok { self?.jihaMutSu = 0; Girok.shared.namgi("tanyeok_dap", ["yeok": n, "ok": true]) }
                        else { self?.tanYeokMutgi(mal == JihacheolEngine.tanYeokMureum ? "" : mal + " 역 이름을 다시 말씀해 주십시오.") }
                    }
                    return
                }
                Task {
                    let (gg, k) = await JihacheolEngine.gilChatgi(mok, buteoYeok: n, hoseon: ho)
                    await MainActor.run {
                        guard var g = gg else { self.tanYeokMutgi(k + " 역 이름을 다시 말씀해 주십시오."); return }
                        g.ipgu = Jangso(ireum: g.from + "역", juso: "", lat: g.ipgu.lat, lon: g.ipgu.lon)
                        // 역 가까이(300미터 안)이거나 땅속이면 그 역에서 열차를 기다리고, 멀면 그 역까지 걷는 안내
                        var gakkai = TalgeotGamji.shared.jiha || g.ipgu.lat == 0
                        if !gakkai, let w = WichiEngine.shared.jigeum, !w.jjimjak {
                            gakkai = WichiEngine.geori(w.lat, w.lon, g.ipgu.lat, g.ipgu.lon) < 300
                        } else if !gakkai { gakkai = true }
                        Girok.shared.namgi("tanyeok_dap", ["yeok": n, "ok": true, "gidarim": gakkai])
                        self.jihaMutSu = 0
                        if gakkai {
                            self.jihacheolGagi(mok, g, malEopsi: true)
                            JihacheolEngine.shared.ipguDochak()
                        } else {
                            self.jihacheolGagi(mok, g)
                        }
                    }
                }
            }
        }
    }

    /// 「여기는 ○○역이야」 — 지하철 안이면 그 역으로 맞추고, 아니면 그 역 자리를 지금 자리로
    func jariBarojapgi(_ ireum0: String, hoseon: String? = nil, _ dap: @escaping (String, Bool) -> Void) {
        let ireum = MalHagi.yeokByeolching(ireum0)   // 2.516.9 「고속버스 터미널」→「고속터미널」
        if let m = JihacheolEngine.shared.yeokMatchugi(ireum) {
            dap("알겠습니다. " + m, false)
            return
        }
        // 2.502.0 (261207, 이사장님 승인 「1」) 지하철 길로 가는 중인데 열차에 탄 것을 아직 알아채지 못했을 때 —
        //   말씀하신 역이 가는 길에 지나는 역이면 열차에 타신 것으로 보고 그 역부터 역 알림, 가는 길에 없는 역이면 그 역에서 다시 길을 찾음
        //   (12-07 「이번 역은 충무로」, 「여기는 종각역이야」를 자리만 옮기고 역 알림은 끝내 시작하지 않던 일)
        if let y = yj.jigeum, y.danggye == .taneunGotKkaji, let g = y.jiha, !JihacheolEngine.shared.dolgo {
            let n = JihacheolEngine.ireum(ireum)
            if g.jina.contains(where: { JihacheolEngine.ireum($0) == n }) {
                Girok.shared.namgi("jari_tam", ["yeok": n])
                JihacheolEngine.shared.tatda(jadong: false)
                if let m = JihacheolEngine.shared.yeokMatchugi(ireum) {
                    dap("알겠습니다. 열차에 타신 것으로 봅니다. " + m, false)
                    return
                }
            } else if JihacheolEngine.ireum(g.from) != n {
                Girok.shared.namgi("jari_tam", ["yeok": n, "gil_bakk": true])
                tanYeokDap(ireum, dap)
                return
            }
        }
        if let y = yj.jigeum, y.danggye == .taneunJung, yj.talgeot == .jihacheol {
            // 타고 계신 호선(가는 길의 호선, 말씀하신 호선)에 없는 역이면 길을 버리지 않고 다시 여쭘 — 「6호선 용산역」처럼 없는 역으로 길을 바꾸지 않게
            var hoDeul = Set((y.jiha?.gugan ?? []).map { $0.hoseon }.filter { !$0.isEmpty })
            if let h = JihacheolEngine.shared.hoseonHint { hoDeul.insert(h) }
            let hoSet = hoDeul
            Task {
                var itda = hoSet.isEmpty
                for h in hoSet where !itda { if await JihacheolEngine.yeokIreum(ireum, hoseon: h) != nil { itda = true } }
                let itdaG = itda
                await MainActor.run {
                    let yn = ireum.hasSuffix("역") ? ireum : ireum + "역"
                    guard itdaG else {
                        Girok.shared.namgi("jari_barojapgi", ["mal": ireum, "eopseum": hoSet.sorted().joined(separator: ",")])
                        dap("", false)
                        MalHagi.shared.tanYeokMutgi("\(yn)은 지금 타신 \(hoSet.sorted().joined(separator: ", "))에 없습니다. 지나신 역이나 다음 역 이름을 말씀해 주십시오.")
                        return
                    }
                    // 가는 길에 없는 역 — 그 역에서 다시 길을 찾음(새 길을 찾은 뒤에 바꿈, 못 찾으면 지금 길을 그대로 둠)
                    self.tanYeokDap(ireum, dap)
                }
            }
            return
        }
        Task {
            // 역 이름만 받음(엉뚱한 곳으로 자리를 옮기지 않게)
            var j: Jangso? = nil
            var n = await JihacheolEngine.yeokIreum(ireum, hoseon: hoseon ?? JihacheolEngine.shared.hoseonHint)
            // 2.502.0 (261207, 이사장님 승인 「1」) 호선을 말씀하셨는데 그 호선에 없는 역이면 다른 호선의 같은 이름 역으로 옮기지 않고 다시 여쭘
            //   (12-07 「여기는 3호선 중앙역이야」를 안산 4호선 중앙역으로 옮김)
            if n == nil, let h = hoseon {
                await MainActor.run {
                    Girok.shared.namgi("jari_barojapgi", ["mal": ireum, "eopseum": h])
                    dap("\(h)에는 \(ireum)역이 없습니다. 역 이름을 다시 말씀해 주십시오.", false)
                }
                return
            }
            if n == nil { n = await JihacheolEngine.yeokIreum(ireum) }
            if let n = n, let l = await Chatgi.jangso(n + "역") {
                j = l.first(where: { $0.ireum.contains(n) })
            }
            // 2.502.0 지금 짐작하는 자리에서 30킬로미터 넘게 떨어진 같은 이름 역이면 옮기지 않고 다시 여쭘
            var meolm: Double? = nil
            if let jj = j, let w = WichiEngine.shared.jigeum {
                let d = WichiEngine.geori(w.lat, w.lon, jj.lat, jj.lon)
                if d > 30000 { meolm = d }
            }
            let jG = j
            let meolG = meolm
            await MainActor.run {
                guard let j = jG else { dap("\(ireum)역을 지하철 역 자료에서 찾지 못했습니다. 역 이름을 다시 말씀해 주십시오.", false); return }
                if let d = meolG {
                    Girok.shared.namgi("jari_barojapgi", ["mal": ireum, "ireum": j.ireum, "meolm": Int(d)])
                    dap("\(JidoAllim.eun(j.ireum)) 지금 계신 곳에서 \(Int(d / 1000))킬로미터 떨어진 역이라 자리를 옮기지 않았습니다. 호선과 역 이름을 함께 말씀해 주십시오.", false)
                    return
                }
                WichiEngine.shared.sonJariNoki(j.lat, j.lon)
                Girok.shared.namgi("jari_barojapgi", ["mal": ireum, "ireum": j.ireum, "la": j.lat, "lo": j.lon])
                dap("알겠습니다. 지금 자리를 \(j.ireum)\(MalHagi.ro(j.ireum)) 맞췄습니다. 위성이 다시 잡히면 위성 자리로 이어 갑니다.", false)
            }
        }
    }

    /// 「틀렸어」 — 무엇을 하고 있든 「알겠습니다」라고 하고 바로 앞 단계로 되돌림
    func doedolligi() {
        guard let d = yj.doedolimKkeonaegi() else {
            Girok.shared.namgi("doedolim", ["eopseum": true])
            malHagi("알겠습니다. 되돌릴 앞 단계가 없습니다. 무엇이 틀렸는지 말씀해 주십시오.")
            return
        }
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        GanpanAllim.shared.kkeut()
        ChaGeodeul.shared.kkeut()
        JidoAllim.shared.kkeut()   // 2.123.0
        JidoGeot.shared.kkeut()
        yj.doedolligi(d)
        dasiSijak()
        guard let y = yj.jigeum else {
            TalgeotGamji.shared.saeroSijak()
            malHagi("알겠습니다. 앞 단계로 되돌렸습니다. 지금은 가시는 여정이 없습니다. 어디로 가실까요?")
            return
        }
        // 타고 가는 중으로 되돌린 때만 탈것 알아채기에 알림 — 다른 차례에서 알리면 저절로 「열차가 움직이는 것 같습니다」 같은 안내가 나감
        if y.danggye == .taneunJung { TalgeotGamji.shared.barojapgi(y.talgeot) } else { TalgeotGamji.shared.saeroSijak() }
        // 지하철 길이 있으면 역 알림을 이어 감
        if y.jiha != nil { JihacheolEngine.shared.ieoGagi() }
        let tn = Annae.talgeotIreum(y.talgeot)
        var m = "알겠습니다. 앞 단계로 되돌렸습니다. \(y.mokjeok.ireum)까지 "
        switch y.danggye {
        case .taneunJung: m += "\(tn)\(Annae.eulReul(tn)) 타고 가시는 중입니다."
        case .taneunGotKkaji: m += "\(tn)\(Annae.eulReul(tn)) 타는 곳으로 가시는 중입니다."
        case .namEunGil: m += "걸어서 가시는 중입니다."
        case .eotteoke: m += "어떻게 가실지 정할 차례입니다."
        case .dochak: m += "도착하셨습니다."
        }
        if y.danggye == .taneunJung, let g = y.jiha, !g.kkeutnam { m += " " + JihacheolEngine.shared.hyeonhwang() }
        malHagi(m)
        jigeumBoda()
    }

    /// 지금 어떻게 가고 있습니까
    func hyeonhwang() {
        // 2.10.0 점지도를 따라 걷는 중이면 점지도의 남은 거리
        if JeomEngine.shared.georeoJung { JeomEngine.shared.jigeumEodi(); return }
        guard let y = yj.jigeum else { jigeumJari(); return }
        let mok = y.mokjeok.ireum
        if y.danggye == .taneunJung && yj.talgeot == .seonbak { TalgeotJikimi.shared.jigeumBaeJari(); return }   // 2.64.0
        if y.danggye == .dochak {
            malHagi("\(mok)에 도착했습니다. 여정을 끝내시려면 여정 끝내기를 누르십시오.")
            return
        }
        if let b = y.beoseu, y.danggye == .taneunGotKkaji {
            malHagi(b.dochak ? "\(b.jeongryujang.ireum) 정류장에 닿았습니다. 버스에 타시면 저절로 버스 안 안내로 바뀝니다."
                             : "\(b.jeongryujang.ireum) 정류장까지 걸어가는 중입니다.")
            return
        }
        if y.jiha != nil && (y.danggye == .taneunGotKkaji || y.danggye == .taneunJung) {
            malHagi(JihacheolEngine.shared.hyeonhwang())
            return
        }
        let geotna = (y.danggye != .taneunJung)
        let tn = Annae.talgeotIreum(yj.talgeot)   // 2.77.0 부른 콜이면 그 이름으로
        var m = "\(mok)까지 " + (geotna ? "걸어서" : tn + Annae.ro(tn)) + " 가는 중입니다."
        if let w = WichiEngine.shared.jigeum {
            let d = WichiEngine.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
            m += " 남은 거리 \(gm(d))"
            if geotna {
                m += Annae.sigyeMal(sigye(w, y)) + "."
            } else {
                m += "."
                if !majimakGil.isEmpty { m += " 지금 달리는 길은 \(majimakGil)입니다." }
            }
        } else {
            m += " 아직 위치를 잡는 중입니다."
        }
        malHagi(m)
    }

    func jigeumJari() {
        if yj.jigeum?.danggye == .taneunJung && yj.talgeot == .seonbak { TalgeotJikimi.shared.jigeumBaeJari(); return }   // 2.64.0 배 안이면 바다 위 자리
        // 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 지하철 안에서는 위성 대신 지나온 역으로 지금 자리를 말씀드림
        if let y = yj.jigeum, y.danggye == .taneunJung, let g = y.jiha, !g.kkeutnam {
            malHagi(JihacheolEngine.shared.hyeonhwang() + " 역이 다르면 여기는 삼각지역이야처럼 말씀해 주십시오.")
            Girok.shared.namgi("jari_mal", ["mal": "지하철 역", "jiha": true])
            return
        }
        if let y = yj.jigeum, y.danggye == .taneunJung, y.jiha == nil, yj.talgeot == .jihacheol {
            malHagi("지하철 안이라 위성이 닿지 않아 지금 자리를 알 수 없습니다. 타신 역이나 지금 역을 말씀해 주시면 그 역에서부터 알려 드립니다.")
            Girok.shared.namgi("jari_mal", ["mal": "지하철 길 없음", "jiha": true])
            return
        }
        // 2.105.0 (261024-I59) 와이파이로 짐작한 자리는 지금 자리로 단정하지 않음 — 신내차량기지를 「오차 16미터」로 말씀드린 일
        if let w = WichiEngine.shared.jigeum, w.jjimjak {
            let gi = WichiEngine.shared.majimakMideum
            var m = "위성이 닿지 않는 곳이라 지금 자리를 확실히 알 수 없습니다."
            if let g = gi, Date().timeIntervalSince(g.ttae) < 3 * 3600 {
                let bun = Int(Date().timeIntervalSince(g.ttae) / 60)
                m += " 위성으로 마지막 확인한 것은 \(bun < 1 ? "방금" : "\(bun)분 전")입니다."
            }
            m += " 여기는 약수역이야처럼 말씀해 주시면 그 자리로 맞추겠습니다."
            Girok.shared.namgi("jari_mal", ["mal": "짐작 자리", "oc": Int(w.ochae), "la": w.lat, "lo": w.lon, "jjimjak": true])
            malHagi(m)
            return
        }
        guard let w = WichiEngine.shared.jigeum else {
            // 2.72.0 안드로이드와 같게(이사장님 승인 2026-10-14) — 위치 허락이 없으면 그렇다고 알려 드림
            malHagi(WichiEngine.shared.geojeoldoem ? "위치 허락이 없어 자리를 알 수 없습니다. 폰 설정의 길눈, 위치에서 허용해 주십시오."
                    : "아직 위치를 잡는 중입니다. 잡히면 다시 눌러 주십시오.")
            return
        }
        malHagi("지금 자리를 알아보는 중입니다.", .jeongbo)
        // 2.68.0 (261014-I22, 이사장님 승인 2026-10-14) 가까운 버스정류장(이름·번호)도 함께 받음
        // 2.84.0 (261016-I38, 이사장님 승인 2026-10-16 「1」) 셋을 따로 받고 12초가 지나면 받은 것만으로 말함(안드로이드와 같음 — 끝없이 기다리던 일)
        let b = JariBat()
        let majimak: () -> Void = { [weak self] in
            guard let self = self, !b.han, b.nam <= 0 else { return }
            b.han = true
            // 2.105.0 (261024-I59) 1분 넘게 새로 잡히지 않은 자리면 언제 확인한 자리인지 먼저 밝힘
            let nai = Date().timeIntervalSince(w.ttae)
            let m = (nai > 60 && !w.sonJari ? "\(max(1, Int(nai / 60)))분 전에 확인한 자리입니다. " : "") + AnnaeEngine.jariMalMandeulgi(b.o, w, b.jr)
            // 2.68.0 무엇을 말씀드렸는지 그대로 남김(10/13 오금역 — 들으신 말을 기록으로 확인할 수 없었음)
            Girok.shared.namgi("jari_mal", ["mal": m, "oc": Int(w.ochae), "la": w.lat, "lo": w.lon])
            self.malHagi(m + (b.n.isEmpty ? "" : " 날씨는 " + b.n + "."))
        }
        Task {
            let o = await Chatgi.json("jarimal.php", ["lat": String(format: "%.6f", w.lat), "lon": String(format: "%.6f", w.lon)])
            await MainActor.run { b.o = o; b.nam -= 1; majimak() }
        }
        Task {
            let jr = await Beoseu.gakkaun(w.lat, w.lon)
            await MainActor.run { b.jr = jr; b.nam -= 1; majimak() }
        }
        Task {
            let n = await Nalssi.shared.mal()   // 2.13.0 날씨 한 마디를 끝에(웹 길눈과 같이)
            await MainActor.run { b.n = n; b.nam -= 1; majimak() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { b.nam = 0; majimak() }
    }

    // MARK: 2.68.0 출구·정류장 한마디 (빌드 261014-I22, 이사장님 승인 2026-10-14 「그래 수정하고 또 수정하자」)
    // 10/13 오금역 — 「오금역 3호선 1번출구」가 3번 출구로 들렸고, 1번·2번 출구가 15미터 사이인데 위성 오차 14미터에도 한 출구만 말했으며,
    // 바로 옆 버스정류장 이름과 번호를 말하지 않아 나비콜 기사님이 몇 바퀴를 도셨음. 그래서
    //  ① 출구 이름에서 호선을 뺌(서버 jarimal.php 1.1판) ② 가까운 두 출구가 위성 오차 안이면 둘 다 말함
    //  ③ 가까운 버스정류장 이름·정류장 번호(한 자씩)·시계 방향과 거리를 함께 ④ 콜 상담원께 말할 것에 타는 곳(출구·정류장)을 넣음

    static func sigyeJ(_ w: Wichi, _ lat: Double, _ lon: Double) -> Int {
        let bang = WichiEngine.bangwi(w.lat, w.lon, lat, lon)
        let apjjok = WichiEngine.shared.apjjok(w)   // 2.503.0 걷는 중이면 움직인 방향
        return apjjok >= 0 ? WichiEngine.sigyeBanghyang(jeongmyeon: apjjok, mokpyo: bang) : 0
    }

    /// 「오금역 1번 출구」 → ("오금역", "1번 출구")
    static func chulguNanum(_ n: String) -> (String, String) {
        guard let r = n.range(of: #"\s*\d+번\s*출구$"#, options: .regularExpression) else { return (n, "") }
        let b = String(n[r]).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "번출구", with: "번 출구")
        return (String(n[..<r.lowerBound]).trimmingCharacters(in: .whitespaces), b)
    }

    /// 출구 말 — gisa: 기사님·상담원께 드릴 말(시계 방향 없이)
    static func chulguMal(_ o: [String: Any]?, _ w: Wichi, gisa: Bool = false) -> String? {
        guard let c = o?["chulgu"] as? [String: Any], let n1raw = c["ireum"] as? String, !n1raw.isEmpty else { return nil }
        // 옛 서버 답에도 호선이 섞이지 않게 한 번 더 걸러 냄
        let n1 = n1raw.replacingOccurrences(of: #"\s+(\d+호선|[가-힣A-Za-z]+선)\s*(?=\d+번)"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: "번출구", with: "번 출구")
        var d1 = Chatgi.su(c["meter"]) ?? 0
        var s1 = 0
        if let la = Chatgi.su(c["lat"]), let lo = Chatgi.su(c["lon"]), la != 0 {
            d1 = WichiEngine.geori(w.lat, w.lon, la, lo)
            s1 = sigyeJ(w, la, lo)
        }
        if let c2 = o?["chulgu2"] as? [String: Any], let n2 = c2["ireum"] as? String, !n2.isEmpty,
           let la2 = Chatgi.su(c2["lat"]), let lo2 = Chatgi.su(c2["lon"]), la2 != 0 {
            let d2 = WichiEngine.geori(w.lat, w.lon, la2, lo2)
            if d2 <= 60 && d2 - d1 <= max(15, w.ochae * 1.5) {   // 10/13 오금역 — 오차 14미터, 1번 12미터·2번 27미터에서 둘 다 말하도록
                let (y1, b1) = chulguNanum(n1)
                let (y2, b2) = chulguNanum(n2)
                let gat = y1 == y2 && !b1.isEmpty && !b2.isEmpty
                let sai = gat ? "\(y1) \(b1)와 \(b2) 사이" : "\(n1)와 \(n2) 사이"
                let jjok = gat ? b1 : n1
                if gisa { return "\(sai), \(jjok) 쪽" }
                return "\(sai), \(jjok) 쪽으로 \(Annae.geoMal(d1))\(Annae.sigyeMal(s1)). 위성 오차가 약 \(max(1, Int(w.ochae)))미터라 \(gat ? b2 : n2)일 수도 있습니다"
            }
        }
        if gisa { return d1 <= 15 ? "\(n1) 앞" : "\(n1)에서 \(Annae.geoMal(d1)) 떨어진 곳" }
        return "\(n1)에서 \(Annae.geoMal(d1))\(Annae.sigyeMal(s1))"
    }

    /// 가까운 버스정류장 말 — 150미터 안에서 가장 가까운 한 곳(이름, 정류장 번호 한 자씩, 시계 방향과 거리)
    static func jeongryuMal(_ jr: [Jeongryujang]?, _ w: Wichi, gisa: Bool = false) -> String? {
        guard let l = jr, !l.isEmpty else { return nil }
        let gl = l.map { ($0, WichiEngine.geori(w.lat, w.lon, $0.lat, $0.lon)) }.sorted { $0.1 < $1.1 }
        guard let g0 = gl.first, g0.1 <= 150, !g0.0.ireum.isEmpty else { return nil }
        let j = g0.0, d = g0.1
        let nm = j.ireum.replacingOccurrences(of: ".", with: " ")
        let bh = j.no.isEmpty ? "" : "정류장 번호 " + j.no.map { String($0) }.joined(separator: " ")
        if gisa { return "버스정류장 \(nm)" + (bh.isEmpty ? "" : ", \(bh)") + " 근처" }
        let s = sigyeJ(w, j.lat, j.lon)
        return "가까운 버스정류장은 \(nm)" + (bh.isEmpty ? "" : ", \(bh)") + ", " + (s == 0 ? "" : "\(s)시 방향 ") + Annae.geoMal(d)
    }

    /// 콜 상담원·기사님께 드릴 타는 곳 — 출구와 버스정류장(못 받으면 빈 말)
    static func taneunGotMal() async -> String {
        guard let w = WichiEngine.shared.jigeum else { return "" }
        async let oA = Chatgi.json("jarimal.php", ["lat": String(format: "%.6f", w.lat), "lon": String(format: "%.6f", w.lon)])
        async let jrA = Beoseu.gakkaun(w.lat, w.lon)
        let o = await oA
        let jr = await jrA
        let t = [chulguMal(o, w, gisa: true), jeongryuMal(jr, w, gisa: true)].compactMap { $0 }
        return t.joined(separator: ", ")
    }

    /// 2.9.0 현 위치정보 말할 내용 — 설정에서 고른 것만(주소, 가까운 곳, 지번, 국가지점번호, 위성 오차)
    static func jariMalMandeulgi(_ o: [String: Any]?, _ w: Wichi, _ jr: [Jeongryujang]? = nil) -> String {
        let s = Seoljeong.shared
        var t: [String] = []
        if let o = o {
            let juso = (o["juso"] as? String) ?? ""
            if s.jariJuso && !juso.isEmpty { t.append(juso) }
            if s.jariJibeon, let jb = o["jibeon"] as? String, !jb.isEmpty { t.append("지번 " + jb) }
            if s.jariGot {
                if let cm = chulguMal(o, w) {
                    t.append(cm)   // 2.68.0 호선 뺀 출구, 두 출구가 오차 안이면 둘 다, 시계 방향
                } else if let c = o["gakkaun"] as? [String: Any], let nm = c["ireum"] as? String, !nm.isEmpty {
                    t.append("\(nm)에서 \(Int(Chatgi.su(c["meter"]) ?? 0))미터")
                }
                if let jm = jeongryuMal(jr, w) { t.append(jm) }   // 2.68.0 가까운 버스정류장 이름·번호
            }
            if t.isEmpty && !s.jariJijeom && !s.jariOcha, let m = o["mal"] as? String, !m.isEmpty { t.append(m) }
        } else if !s.jariJijeom {
            t.append("지금 자리 이름을 받지 못했습니다. 통신이 끊겼을 수 있습니다")
        }
        if s.jariJijeom, let j = Jijeom.mal(w.lat, w.lon) { t.append(j) }
        if s.jariOcha { t.append("위성 오차 약 \(max(1, Int(w.ochae)))미터") }
        if t.isEmpty { t.append("말할 내용이 모두 꺼져 있습니다. 설정 탭의 현 위치정보 말할 내용에서 켜 주십시오") }
        return t.joined(separator: ". ") + "."
    }

    // MARK: 워치·이어폰 (2.6.0)

    /// 걸어서 가는 중인가 — 목적지까지 걷거나, 타는 곳까지 걷는 차례
    var geonneunJung: Bool {
        guard let y = yj.jigeum else { return false }
        if y.danggye == .namEunGil { return true }
        if y.danggye == .taneunGotKkaji { return true }
        return false
    }

    /// 다음 갈림길 — 가는 쪽(앞쪽 10시~2시) 200미터 안에서 가장 가까운 사거리·갈림길
    /// 2.41.0 (261003-W1, 이사장님 지시 "폰 앱이 헤매면 워치라도 정신을 차려야지") 워치 두 번 집기 한 번 — 지금 형편에 맞는 한마디
    /// 걸을 때는 다음 갈림길, 지하철에서는 지난 역과 남은 정거장, 차·버스에서는 남은 거리와 지금 지나는 고장, 여정이 없으면 지금 자리
    func watchJigeumMal() -> String {
        let tg = TalgeotGamji.shared
        if JeomEngine.shared.georeoJung { return JeomEngine.shared.daeumMuotMal() }
        guard let y = yj.jigeum else {
            let jy = JiyeokEngine.shared.majimak.map { "지금 계신 곳은 \($0.balmal) 쪽입니다." } ?? ""
            let ta = tg.chujeong == .georeum ? "" : " " + (tg.chujeong == .jihacheol ? "지하철을" : "\(tg.chujeong.ireum)를") + " 타고 계신 것으로 보입니다."
            return ("가시는 곳이 아직 없습니다. " + jy + ta).trimmingCharacters(in: .whitespaces)
        }
        if let g = y.jiha {
            switch y.danggye {
            case .taneunJung:
                if JihacheolEngine.shared.dolgo || g.kkeutnam { return JihacheolEngine.shared.hyeonhwang() }
            case .taneunGotKkaji:
                if let w = WichiEngine.shared.jigeum, !g.ipguDochak {
                    let d = WichiEngine.geori(w.lat, w.lon, g.ipgu.lat, g.ipgu.lon)
                    return "\(g.ipgu.ireum)까지 \(gm(d))\(Annae.sigyeMal(sigye(w, g.ipgu.lat, g.ipgu.lon)))."
                }
                return JihacheolEngine.shared.hyeonhwang()
            default: break
            }
        }
        if y.danggye == .taneunJung {
            guard let w = WichiEngine.shared.jigeum else { return "\(y.mokjeok.ireum)으로 가는 중입니다. 위치를 다시 잡는 중입니다." }
            let d = WichiEngine.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
            let gojang = JiyeokEngine.shared.majimak.map { " 지금 \($0.balmal) 쪽을 지나고 있습니다." } ?? ""
            return "\(y.mokjeok.ireum)까지 \(gm(d)) 남았습니다.\(gojang)"
        }
        return daeumGalrimMal()
    }

    /// 2.516.19 (할일장 대클 136번) 「몇 시 방향이야」 — 지금 가실 쪽을 시계 방향으로
    func gaSilJjokMal() -> String {
        if JeomEngine.shared.georeoJung { return JeomEngine.shared.daeumMuotMal() }
        guard let w = WichiEngine.shared.jigeum else { return "아직 위치를 잡는 중입니다." }
        guard let y = yj.jigeum else { return "지금은 길 안내 중이 아닙니다. 가실 곳을 말씀하시면 어느 쪽인지 알려 드립니다." }
        func jjok(_ s: Int) -> String { s == 12 ? "12시 방향, 곧바로 가십시오." : "\(s)시 방향으로 가십시오." }
        if !ttAn.isEmpty {
            let q = ttApJeom(w)
            let s = sigye(w, q.0, q.1)
            if s != 0 { return jjok(s) + (ttI < ttAn.count ? " \(gm(WichiEngine.geori(w.lat, w.lon, ttAn[ttI].lat, ttAn[ttI].lon))) 앞에서 \(dolgiMal(ttAn[ttI].sign, jigeum: false))." : "") }
        }
        let s = sigye(w, y)
        if s == 0 { return "방향을 아직 잡지 못했습니다. 폰을 몸 앞에 똑바로 드시고 몇 걸음 걸으신 뒤 다시 물어 주십시오." }
        return jjok(s) + " \(y.mokjeok.ireum) 쪽입니다."
    }

    func daeumGalrimMal() -> String {
        // 2.10.0 점지도를 따라 걷는 중이면 점지도의 다음 표시·꺾이는 곳
        if JeomEngine.shared.georeoJung { return JeomEngine.shared.daeumMuotMal() }
        guard let w = WichiEngine.shared.jigeum else { return "아직 위치를 잡는 중입니다." }
        neagoriBoda(w, malHam: false)   // 2.12.0 자료만 받고 따로 말하지 않음(대답과 겹치지 않게)
        var gakka: (Double, Neagori)?
        for n in neagori where !n.mal.isEmpty {
            let d = WichiEngine.geori(w.lat, w.lon, n.lat, n.lon)
            guard d > 8 && d < 200 else { continue }
            if w.banghyang >= 0 {
                let s = WichiEngine.sigyeBanghyang(jeongmyeon: w.banghyang, mokpyo: WichiEngine.bangwi(w.lat, w.lon, n.lat, n.lon))
                guard s == 12 || s == 11 || s == 1 || s == 10 || s == 2 else { continue }
            }
            if gakka == nil || d < gakka!.0 { gakka = (d, n) }
        }
        if let g = gakka { return "다음 갈림길. \(gm(g.0)) 앞, \(g.1.mal)입니다." }
        if let y = yj.jigeum {
            let d = WichiEngine.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
            return "앞쪽에는 갈림길 자료가 없습니다. \(y.mokjeok.ireum)까지 \(gm(d))\(Annae.sigyeMal(sigye(w, y)))."
        }
        return "앞쪽에는 갈림길 자료가 없습니다."
    }

    // MARK: 속

    /// 2.509.0 (261219, 이사장님 22시 49분 시험) 서 계신 채 표를 예매하시는 동안에는 길 방향 말을 쉼 — 할인을 여쭙는 말이 「길은 9시 방향입니다」에 묻힌 일. 경고는 그대로, 다섯 걸음 넘게 걸으시면 다시 말함
    private var malGeoreum = 0
    private func malHagi(_ t: String, _ g: MalGeup = .annae) {
        let su = WichiEngine.shared.georeumSu, an = abs(su - malGeoreum) < 5
        if g != .gyeonggo, an, YemaeDoumi.shared.chapyeon != nil { Girok.shared.namgi("annae_swim_yemae", [:]); return }
        malGeoreum = su
        SoriEngine.shared.mal(t, g)
        majimakMal = Date()
        // 2.503.0 (261207) 앱이 실제로 한 말을 남김(관리자 폰만) — 「10시로 돌라」 했는지 나중에 맞대어 볼 수 없던 일
        if TeokAllim.boim { Girok.shared.namgi("annae_mal", ["m": String(t.prefix(120))]) }
    }

    // MARK: 2.67.0 (261013-I21, 이사장님 승인 2026-10-13) 걷는 안내 중 목적지에서 멀어짐 — 10월 13일 약수역까지 걷는 안내가 남은 채
    //   3호선을 오금역까지 50분 타고 가시는 동안(남은 거리 207미터 → 13.6킬로미터) 아무 말이 없던 일
    private var gakkaunD: Double?
    private var gakkaunGeoreum = 0
    private var meolDan = 0

    /// 가장 가까웠던 때보다 1킬로미터씩 멀어질 때마다 한 번 알림. 걸음이 거의 늘지 않았으면 탈것을 타신 것으로 보고
    /// 목적지가 역이면 「열차를 타신 것 같습니다. 어디까지 가십니까?」를 여쭙고 마이크를 엶
    private func meoreojimBoda(_ w: Wichi, _ d: Double, _ mok: String) {
        let georeum = WichiEngine.shared.oneulGeoreum
        guard let g0 = gakkaunD, d >= g0 else {
            gakkaunD = d
            gakkaunGeoreum = georeum
            meolDan = 0
            return
        }
        guard w.ochae <= 150, d - g0 >= Double(meolDan + 1) * 1000 else { return }
        meolDan = Int((d - g0) / 1000)
        let geoleum = georeum - gakkaunGeoreum
        let tan = Double(geoleum) < (d - g0) / 3   // 1킬로미터에 걸음이 330걸음도 안 늘었으면 탈것
        let yeok = mok.contains("역")
        Girok.shared.namgi("meoreojim", ["km": meolDan, "georeum": geoleum, "yeok": yeok, "tan": tan])
        yj.talgeotMokrokPyeolgi(jadong: true)   // 2.90.0 탈것을 스스로 알아채지 못했으니 탈것 목록을 3분 펼쳐 둠
        let meon = Annae.geoMal(d - g0)
        if tan && meolDan == 1 {
            if yeok {
                MalHagi.shared.eodikkajiMutgi("열차를 타신 것 같습니다. \(mok)에서 \(meon) 멀어졌습니다. 어디까지 가십니까? 가실 곳을 말씀하시면 내리실 역과 갈아타실 곳을 알려 드립니다.",
                                              talgeot: .jihacheol, yeolcha: true)
            } else {
                MalHagi.shared.eodikkajiMutgi("탈것을 타신 것 같습니다. \(mok)에서 \(meon) 멀어졌습니다. 가실 곳이 바뀌었으면 가실 곳을 말씀해 주십시오. 첫 화면 맨 위 단추 아래 탈것 목록에서 탈것을 알려 주셔도 됩니다.",
                                              talgeot: nil)
            }
        } else {
            malHagi("\(mok)에서 \(meon) 멀어지고 있습니다. 가시는 쪽이 맞는지 살펴 주십시오. 탈것을 타고 계시면 첫 화면 맨 위 단추 아래 탈것 목록에서 알려 주십시오.")
        }
    }

    private func dasiSijak() {
        jeomBoSedae += 1   // 2.77.0 살피던 점지도 답은 버림
        jeomBoneun = false
        gakkaunD = nil   // 2.67.0
        meolDan = 0
        ChaMat.shared.kkeut()   // 2.56.0 차 안 길 맞춤도 처음부터
        ttJiugi()   // 2.47.0
        bgJiugi()   // 2.48.0
        majimakGeoriMal = nil
        majimakSigye = 0
        gotMal = false
        chaGeori = []
        neurinSijak = nil
        naerimPandan.biugi()
        naonGijun = nil
        majimakMal = .distantPast
        hwaksinTtae = Date()
    }

    private func jigeumBoda() {
        WichiEngine.shared.sijak()
        if let w = WichiEngine.shared.jigeum {
            wichiBatda(w)
        } else {
            malHagi("위치를 잡는 중입니다. 잡히면 바로 안내합니다.", .jeongbo)
        }
    }

    private func sigye(_ w: Wichi, _ y: Yeojeong) -> Int {
        sigye(w, y.mokjeok.lat, y.mokjeok.lon)
    }

    private func sigye(_ w: Wichi, _ lat: Double, _ lon: Double) -> Int {
        let bang = WichiEngine.bangwi(w.lat, w.lon, lat, lon)
        let apjjok = WichiEngine.shared.apjjok(w)   // 2.503.0 걷는 중이면 움직인 방향
        return apjjok >= 0 ? WichiEngine.sigyeBanghyang(jeongmyeon: apjjok, mokpyo: bang) : 0
    }

    private func talgeotBakkwim(_ t: Talgeot, jeomHeoyong: Bool = false) {
        guard let y = yj.jigeum else { return }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 점지도를 따라 걷는 중(탈것 구간을 타고 가는 중 포함)에는 저절로 알아챈 탈것으로
        //   점지도 걷기를 끝내지 않음 — 탈것 구간은 점지도가 「내렸어」로 잇고, 이용자가 바로잡으시는 것(talgeotBarojapgi)은 그대로 됨
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 늘 막는 것은 점지도의 탈것 구간을 타고 가는 중일 때뿐. 탈것 구간이 없는 점지도를 걷다
        //   실제로 차를 타시면 증거가 뚜렷할 때(jeomChaBoda) 차 안 안내로 바꿈 — 차 안에서 "점지도에서 벗어났습니다"를 5초마다 하던 일
        let jm = JeomEngine.shared
        if jm.tagoGaneunJung || (jm.georeoJung && !jeomHeoyong) {
            Girok.shared.namgi("talgeot_bakkwim_jeom", ["t": t.rawValue])
            if t == .cha && !jm.tagoGaneunJung { jeomChaBoda(nil) }
            return
        }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 바로잡으신 탈것과 같은 것을 알아챘으면 그대로(바로잡음을 알아채기에 알릴 때 안내가 겹치지 않게)
        if y.barojabeum && y.talgeot == t && y.danggye == .taneunJung { return }
        // 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 바로잡아 주신 탈것으로 타고 가시는 동안에는 길눈이 짐작한 다른 탈것으로 안내를 바꾸지 않음
        if y.barojabeum && y.danggye == .taneunJung && y.talgeot != .georeum && y.talgeot != t {
            Girok.shared.namgi("barojapgi_jikim", ["jjimjak": t.rawValue, "tal": y.talgeot.rawValue])
            return
        }
        // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 기차 지킴 중에는 지하철·차·버스·걸음 짐작으로 안내를 바꾸지 않음(기차 안 안내는 gichaRo 가 함)
        if yj.jikimJung { return }
        // 2.40.0 움직임 감지기로 알아챈 지하철·버스·걸음도 이어 받음
        if t == .jihacheol {
            // 2.44.0 (261004-I2, 이사장님 승인) — 기차·고속버스를 타고 가는 동안 터널에 들어가 위성·통신이 끊기면 땅속으로 보고
            // "지하철을 타신 것 같습니다"라며 기차 안내를 덮던 일(KTX 부산행). 타고 가는 중이면 지하철로 보지 않음. 차로 바로잡으신 때도 그대로
            if y.danggye == .taneunJung && (y.talgeot == .gicha || y.talgeot == .gosokbeoseu || yj.sokdoChujeong == .gicha) { return }
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 위 막음이 듣지 않던 것 — 지하철 판단이 빠르기 판단(기차)을 먼저 덮어써 버렸음.
            //   10분 안에 시속 150킬로미터 넘게 달렸으면(기차) 지하철 길이 없는 한 "지하철을 타신 것 같습니다"를 하지 않음
            if yj.choegeunGicha && y.jiha == nil {
                Girok.shared.namgi("jiha_mageum_gicha", [:])
                return
            }
            if y.barojabeum && y.talgeot == .cha && y.danggye == .taneunJung { return }
            if y.barojabeum && y.talgeot == .beoseu && !TalgeotGamji.shared.jiha { return }   // 이용자가 버스로 바로잡으셨고 땅속이 아니면 그대로
            if let g = y.jiha {
                // 타는 역으로 가던 중(입구에 닿았든 못 닿았든) 열차가 움직임 — 탄 것으로 보고 역 알림
                if y.danggye == .taneunGotKkaji && !JihacheolEngine.shared.dolgo {
                    if !g.ipguDochak { JihacheolEngine.shared.ipguDochak() }
                    JihacheolEngine.shared.tatda(jadong: true)
                }
                return
            }
            guard y.danggye == .namEunGil || y.danggye == .eotteoke || (y.danggye == .taneunJung && y.talgeot != .beoseu) else { return }
            mokBaro()   // 2.515.0 빌드 6 점지도 시작점으로 가던 중이면 마지막 목적지까지로
            let ym = (yj.jigeum ?? y).mokjeok
            let mok = Jangso(ireum: ym.ireum, juso: ym.juso, lat: ym.lat, lon: ym.lon)
            // 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산) 짐작은 단정하지 않고 바로잡는 말을 함께,
            //   지하철 길을 못 찾으면 말만 하지 않고 실제로 차 안 안내로 넘어감
            yj.talgeotMokrokPyeolgi(jadong: true)   // 2.90.0
            malHagi("지하철을 타신 것 같습니다. 지하철 길을 찾습니다. 지하철이 아니면 바로 아래 탈것 목록에서 바로잡으십시오.")
            JihacheolEngine.shared.jungganSijak(mok) { [weak self] ok, mal in
                if ok { Girok.shared.namgi("jadong_jihacheol", [:]) }
                else if mal == JihacheolEngine.tanYeokMureum {
                    // 2.105.0 (261024-I59) 땅속이라 타신 역을 짐작할 수 없으면 차로 넘기지 않고 여쭘
                    self?.tanYeokMutgi("", chaDo: true)
                } else {
                    self?.malHagi(mal + " 차 안 안내로 연결합니다.")
                    self?.chaTatda(mal: "", barojabeum: false)   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 짐작이 빗나간 것이니 이용자가 바로잡은 차로 남기지 않음
                }
            }
            return
        }
        if t == .beoseu {
            guard y.beoseu == nil, y.jiha == nil, !y.barojabeum || y.talgeot == .cha else { return }
            guard y.danggye == .namEunGil || y.danggye == .eotteoke || y.danggye == .taneunJung else { return }
            mokBaro()   // 2.515.0 빌드 6
            yj.talgeotJeonghagi(.beoseu, barojabeum: false)
            yj.danggyeBakkugi(.taneunJung)
            dasiSijak()
            yj.talgeotMokrokPyeolgi(jadong: true)   // 2.90.0
            malHagi("정류장마다 서는 것을 보니 버스를 타신 것 같습니다. 버스 안 안내로 연결합니다. 버스가 아니면 바로 아래 탈것 목록에서 바로잡으십시오.")
            Girok.shared.namgi("jadong_beoseu", ["gil": "umjigim"])
            jigeumBoda()
            return
        }
        guard t == .cha || t == .gicha else { return }
        // 버스 정류장에서 기다리다 빠르게 움직이면 버스에 타신 것
        if y.beoseu != nil && y.danggye == .taneunGotKkaji {
            yj.talgeotJeonghagi(.beoseu, barojabeum: true)
            yj.danggyeBakkugi(.taneunJung)
            dasiSijak()
            malHagi("버스가 움직이는 것 같습니다. 버스 안 안내를 시작합니다.")
            Girok.shared.namgi("jadong_beoseu", [:])
            BeoseuTagi.shared.tanHu()
            jigeumBoda()
            return
        }
        guard y.danggye == .namEunGil || y.danggye == .eotteoke else { return }
        JeomEngine.shared.yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        yj.jihaNoki(nil)
        yj.beoseuNoki(nil)
        mokBaro()   // 2.515.0 빌드 6
        yj.talgeotJeonghagi(t, barojabeum: false)
        yj.danggyeBakkugi(.taneunJung)
        dasiSijak()
        // 2.60.0 (이사장님 승인) 앱으로 부른 콜이면 그 이름으로 — "복지콜에 타신 것으로 보고 ○○까지 차 안 안내를 합니다"
        if t == .cha, let h = ChaBureugi.shared.choegeun {
            malHagi("\(h.ireum)에 타신 것으로 보고 \((yj.jigeum ?? y).mokjeok.ireum)까지 차 안 안내를 합니다.")
        } else {
            yj.talgeotMokrokPyeolgi(jadong: true)   // 2.90.0
            malHagi("빠르게 움직이고 계십니다. \(t == .gicha ? "기차" : "차") 안 안내로 바꿉니다. 아니면 바로 아래 탈것 목록에서 바로잡으십시오.")
        }
        Girok.shared.namgi("jadong_cha", ["t": t.rawValue])
        jigeumBoda()
    }

    /// 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산) 짐작으로 시작한 지하철 안내 중인데 땅 위에서 위성이 좋고 시속 20킬로미터 넘게 30초 넘게 달리면
    ///   차로 보고 차 안 안내로 바꿈(잘못 시작된 지하철 안내가 신호 대기마다 "역 하나 지남"으로 세던 일)
    private var jihaChaTtae: Date?
    private func jihaChaBoda(_ w: Wichi, _ y: Yeojeong) {
        guard JihacheolEngine.shared.jungganJadong else { jihaChaTtae = nil; return }   // 역 입구로 들어가 탄 것은 지상 구간이어도 그대로
        guard !TalgeotGamji.shared.jiha, TalgeotGamji.wiseongJoeum, w.ochae <= 30, w.sokdo * 3.6 > 20 else {
            if w.sokdo * 3.6 < 5 || TalgeotGamji.shared.jiha { jihaChaTtae = nil }   // 신호 대기는 그대로 둠
            return
        }
        if jihaChaTtae == nil { jihaChaTtae = Date() }
        guard let t = jihaChaTtae, Date().timeIntervalSince(t) >= 30 else { return }
        jihaChaTtae = nil
        Girok.shared.namgi("jiha_cha_barojapgi", ["kmh": Int(w.sokdo * 3.6)])
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 저절로 판단해 차로 되돌린 것이니 이용자가 바로잡은 차로 남기지 않음
        chaTatda(mal: "땅 위를 차 빠르기로 달리고 계셔서 차로 가시는 것 같습니다. 차 안 안내로 바꿉니다.", barojabeum: false)
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것 구간이 없는 점지도를 걷는 중 차를 타셨는가 —
    ///   증거가 뚜렷하면(배차된 콜 차를 못 박아 두었고 차를 알아챘거나, 위성이 좋고 시속 25킬로미터 넘게 30초 넘게 달림) 차 안 안내로 바꾸고,
    ///   덜 뚜렷하면 바꾸지 않고 점지도 걷기 한 번에 한 번만 "차를 타셨으면 택시야라고 말씀해 주십시오."
    private var jeomChaTtae: Date?
    private func jeomChaBoda(_ w: Wichi?) {
        let jm = JeomEngine.shared
        guard jm.georeoJung, !jm.tagoGaneunJung, let y = yj.jigeum else { jeomChaTtae = nil; return }
        if let w = w {
            if !w.georeumChu && TalgeotGamji.wiseongJoeum && w.ochae <= 30 && w.sokdo * 3.6 > 25 {
                if jeomChaTtae == nil { jeomChaTtae = Date() }
            } else {
                jeomChaTtae = nil
            }
        }
        let chaGamji = yj.sokdoChujeong == .cha || TalgeotGamji.shared.chujeong == .cha
        let sokdoGeunge = jeomChaTtae.map { Date().timeIntervalSince($0) >= 30 } ?? false
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 내리신 뒤 남은 묵은 「차」 판단으로 걷는 분을 바꾸지 않게 — 10초 안에 탈것 움직임이 있었을 때만
        let talgeotGeumbang = TalgeotGamji.shared.majimakTalgeot.map { Date().timeIntervalSince($0) < 10 } ?? false
        let kolGeunge = ChaBureugi.shared.chaGojeong && chaGamji && talgeotGeumbang
        if sokdoGeunge || kolGeunge {
            guard y.danggye == .namEunGil || y.danggye == .eotteoke else { return }
            jeomChaTtae = nil
            Girok.shared.namgi("jeom_cha_jeonhwan", ["kol": kolGeunge])
            talgeotBakkwim(.cha, jeomHeoyong: true)
            return
        }
        if chaGamji && !jm.chaMalHam {
            jm.chaMalHam = true
            malHagi("차를 타셨으면 택시야라고 말씀해 주십시오.")
        }
    }

    private func wichiBatda(_ w: Wichi) {
        dochakNoki()   // 열두째 과제
        guard let y = yj.jigeum else { namEunGeori = nil; GichaAnnae.shared.kkeut(); ChaGeodeul.shared.kkeut(); JidoAllim.shared.kkeut(); return }
        if !(y.danggye == .taneunJung && yj.talgeot == .gicha) { GichaAnnae.shared.kkeut() }   // 2.91.0
        if !(y.danggye == .taneunJung && yj.talgeot != .seonbak && y.jiha == nil) { JidoAllim.shared.kkeut() }   // 2.123.0 지도 알림은 탈것 안(배는 뺌)
        if !(y.danggye == .taneunJung && yj.talgeot != .gicha && yj.talgeot != .seonbak && !(y.talgeot == .jihacheol && y.barojabeum) && y.jiha == nil) { ChaGeodeul.shared.kkeut() }   // 2.92.0
        let d = WichiEngine.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
        namEunGeori = d
        // 2.143.0 점지도를 따라 걷는 동안에는 위성으로 도착을 여쭙지 않음(위성과 이별)
        if !JeomEngine.shared.georeoJung { yj.dochakBoda(w) }   // 2.92.0 목적지 50미터 안 2분이면 도착을 여쭘
        jeomChaBoda(w)   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것 구간이 없는 점지도를 걷다 차를 타셨는가
        // 2.10.0 점지도를 따라 걷는 동안(도착 뒤 포함)과 점지도로 걸을지 여쭙는 동안에는 점지도 엔진이 안내를 맡음
        // 2.12.0 점지도로 닿은 뒤에는 이 엔진이 다시 맡음(차를 타시거나 다시 걸으실 때 조용하지 않게)
        if JeomEngine.shared.georeoJung || JeomEngine.shared.muleum != nil || JeomEngine.shared.bulleoneun || jeomBoneun { return }   // 2.77.0 내린 뒤 점지도를 살피는 동안도 조용히
        if let b = y.beoseu, y.danggye == .taneunGotKkaji {
            let jr = b.jeongryujang
            if !b.dochak { georeumAnnae(w, ireum: jr.ireum + " 정류장", lat: jr.lat, lon: jr.lon, jungan: true, y) }
            return
        }
        if let g = y.jiha {
            switch y.danggye {
            case .taneunGotKkaji:
                if !g.ipguDochak && !WichiEngine.shared.tagoGaneunJung { georeumAnnae(w, ireum: g.ipgu.ireum, lat: g.ipgu.lat, lon: g.ipgu.lon, jungan: true, y) }
            case .taneunJung:
                jihaChaBoda(w, y)   // 2.60.0 땅 위를 차 빠르기로 달리면 차로 바로잡음
                if g.kkeutnam || JihacheolEngine.shared.kkeutJjimjak { naonGeotBoda(w) }
            case .namEunGil:
                let t = bgJari(w, y.mokjeok.lat, y.mokjeok.lon, y.mokjeok.ireum)   // 2.48.0 볼거리 자리
                georeumAnnae(w, ireum: y.mokjeok.ireum, lat: t.0, lon: t.1, jungan: false, y)
            default:
                break
            }
            return
        }
        switch y.danggye {
        case .taneunJung where y.talgeot == .jihacheol && y.barojabeum:
            // 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 지하철인데 역 안내를 아직 못 시작했으면 차 안내(「멈춰 있습니다」)를 하지 않고, 3분마다 타신 역을 여쭘
            if jihaMutYeojeong != y.sijak { jihaMutYeojeong = y.sijak; jihaMutSu = 0 }
            // 내려서 15초 넘게 걸으시면(땅 위) 내리신 것으로 보고 걷는 안내로
            if !TalgeotGamji.shared.jiha && TalgeotGamji.shared.georeum15cho {
                Girok.shared.namgi("jiha_gil_eopseum_naerim", [:])
                naeryeotda(jadong: true)
                return
            }
            // 세 번까지만 여쭘(그 뒤에는 「약수역에서 탔어」라고 하시면 바로 시작)
            if jihaMutSu < 3 && Date().timeIntervalSince(jihaGilEopseumTtae) > 180 && !MalHagi.shared.tanYeokMutneunJung && !JihacheolEngine.shared.chatneunJung {
                jihaMutSu += 1
                jihaGilEopseumTtae = Date()
                tanYeokMutgi("")
            }
        case .taneunJung:
            // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 배 안에서는 길 벗어남·사거리·간판 대신 바다 위 지금 자리
            if yj.talgeot == .seonbak { TalgeotJikimi.shared.baeAnnae(w, d, y) } else { chaAnnae(w, d, y) }
            // 2.91.0 (261017-I45, 이사장님 승인 2026-10-17) 기차 안에서는 역·터널·도착 예정 안내를 함께(웹 길눈에서 옮김)
            if yj.talgeot == .gicha { GichaAnnae.shared.wichi(w, y) } else { GichaAnnae.shared.kkeut() }
        case .namEunGil:
            if sijakBodaMok(w, y) { return }
            let t = bgJari(w, y.mokjeok.lat, y.mokjeok.lon, y.mokjeok.ireum)   // 2.48.0 볼거리 자리
            georeumAnnae(w, ireum: y.mokjeok.ireum, lat: t.0, lon: t.1, jungan: false, y)
        default: break
        }
    }

    // MARK: 2.48.0 마지막 스무 걸음과 볼거리(이사장님 승인 2026-10-06)
    //   목적지 80미터 앞에서 자봉이 남긴 볼거리(팽나무·동상·안내판 등, 서버 lvd-jabong)를 받아, 있으면 그 정확한 자리로 이끎.
    //   스무 미터 안에서는 「다섯 걸음, 1시 방향」처럼 걸음 수로 좁혀 말하고, 닿으면 볼거리 이름과 만져지는 것을 알려 드림.
    private struct Bolgeori { let ireum: String; let mal: String; let lat: Double; let lon: Double }
    private var bgMok: (Double, Double)?
    private var bg: Bolgeori?
    private var bgBatneun = false
    private var magakMalTtae = Date.distantPast
    private var magakSu = -1
    private var magakSigye = 0

    private func bgJiugi() { bgMok = nil; bg = nil; magakSu = -1; magakSigye = 0 }

    /// 최종 목적지의 자리 — 가까이에 볼거리 기록이 있으면 그 자리
    private func bgJari(_ w: Wichi, _ lat: Double, _ lon: Double, _ ireum: String) -> (Double, Double) {
        if let m = bgMok, abs(m.0 - lat) > 0.000001 || abs(m.1 - lon) > 0.000001 { bgJiugi() }
        if bgMok == nil && !bgBatneun && WichiEngine.geori(w.lat, w.lon, lat, lon) <= 80 {
            bgBatneun = true
            bgMok = (lat, lon)
            let q = ["a": "bolgeori", "lat": String(format: "%.6f", lat), "lon": String(format: "%.6f", lon), "r": "40"]
            Task {
                let o = await Chatgi.json("/jabong/hamkke.php", q)
                await MainActor.run {
                    self.bgBatneun = false
                    let ls = ((o?["rows"] as? [[String: Any]]) ?? []).compactMap { r -> Bolgeori? in
                        guard let a = Chatgi.su(r["lat"]), let b = Chatgi.su(r["lon"]) else { return nil }
                        return Bolgeori(ireum: (r["ireum"] as? String) ?? "", mal: (r["mal"] as? String) ?? "", lat: a, lon: b)
                    }
                    let nm = ireum.replacingOccurrences(of: " ", with: "")
                    self.bg = ls.first { !$0.ireum.isEmpty && nm.contains($0.ireum.replacingOccurrences(of: " ", with: "")) }
                        ?? ls.first { WichiEngine.geori(lat, lon, $0.lat, $0.lon) <= 25 }
                    if let b = self.bg { Girok.shared.namgi("bolgeori_chajeum", ["ireum": b.ireum]) }
                }
            }
        }
        if let b = bg { return (b.lat, b.lon) }
        return (lat, lon)
    }

    /// 마지막 스무 미터 — 걸음 수와 시 방향(4초에 한 번, 바뀔 때만). 맡았으면 참
    private func magakAnnae(_ w: Wichi, _ d: Double, _ lat: Double, _ lon: Double, _ mok: String) -> Bool {
        guard d <= 20 else { return false }
        // 2.50.0 보폭을 재기 전에는 걸음 수 대신 미터로
        let jaem = Seoljeong.shared.bopokJaem
        let bp = jaem && Seoljeong.shared.bopok > 0.3 ? Seoljeong.shared.bopok : 1.0
        let su = max(1, Int((d / bp).rounded()))
        let dan = jaem ? "걸음" : "미터"
        let s = sigye(w, lat, lon)
        let now = Date()
        guard now.timeIntervalSince(magakMalTtae) >= 4 else { return true }
        if magakSu < 0 {
            magakMalTtae = now; magakSu = su; magakSigye = s
            malHagi("곧 도착합니다. \(bg?.ireum ?? mok)까지 \(su)\(dan)" + (s == 0 ? "." : ", \(s)시 방향."))
            if s != 0 { Jindong.banghyang(s) }
        } else if abs(su - magakSu) >= 2 || (s != 0 && s != magakSigye) {
            magakMalTtae = now; magakSu = su; magakSigye = s
            malHagi("\(su)\(dan)" + (s == 0 ? "." : ", \(s)시 방향."))
            if s != 0 { Jindong.banghyang(s) }
        }
        return true
    }

    // MARK: 2.52.0 걷는 중 거리는 걸음 수로, 건널목·계단 미리 알림, 걷는 자리 기록(이사장님 승인 2026-10-06 부산 하이가쯔 길 뒤)
    /// 걷는 중 거리 말 — 보폭을 재 두셨으면 아흔아홉 걸음까지 걸음 수로(넘으면 미터·킬로미터), 차·버스 안이면 미터
    func gm(_ d: Double) -> String {
        let s = Seoljeong.shared
        let georeum = (yj.jigeum?.talgeot ?? .georeum) == .georeum
        let bp = s.bopokMode == "dongban" ? s.bopokDongban : s.bopokHonja
        guard georeum, s.bopokJaem, bp > 0.3 else { return Annae.geoMal(d) }
        return Annae.geotgiMal(d, bopok: bp)   // 2.505.0
    }

    private struct TtGugan { let jong: String; let lat: Double; let lon: Double; let geori: Double; var sijak: Int = -1; var kkeut: Int = -1; var deo: String = "" }
    private var ttGugan: [TtGugan] = []
    private var ttGuganMi: Set<Int> = []
    private var ttGuganAp: Set<Int> = []
    private var jariGirokT = Date.distantPast

    /// 서버가 아는 건널목·계단·다리·지하도를 앞에서 미리, 닿으면 한 번 더. 건널목이면 음향신호기를 저절로 살핌
    /// 2.503.0 (261207 서울시의회 본관→대한문, 이사장님 지시) 곧은 거리가 아니라 「길을 따라」 남은 거리로 셈.
    ///   이미 지나간 것(받은 길 위에서 그 구간 끝을 넘으셨으면)은 말하지 않음. 위성 오차가 크면 더 일찍(20~30미터 앞) 알림
    private func guganAllim(_ w: Wichi) -> String? {
        let tu = ttTuyeong(w)
        for (i, g) in ttGugan.enumerated() where ["건널목", "계단", "다리", "지하도"].contains(g.jong) {
            if ttGuganAp.contains(i) { continue }
            var d = WichiEngine.geori(w.lat, w.lon, g.lat, g.lon)
            if let tu = tu, g.sijak >= 0, g.kkeut > g.sijak, g.kkeut < ttPts.count, tu.dd <= max(30, w.ochae * 2) {
                if tu.bi >= g.kkeut && d > 6 {   // 이미 지나감
                    ttGuganAp.insert(i); ttGuganMi.insert(i)
                    Girok.shared.namgi("gugan_jinam", ["jong": g.jong])
                    continue
                }
                d = ttGilGeori(tu, g.sijak)
            }
            // 2.503.0 위치가 2~3초 늦게 따라오므로 걷는 빠르기만큼(최대 6미터) 앞당김
            if d <= max(4, min(w.ochae, 8)) + min(6, w.sokdo * 3) {
                ttGuganAp.insert(i)
                ttGuganMi.insert(i)
                Girok.shared.namgi("gugan_ap", ["jong": g.jong, "d": Int(d), "oc": Int(w.ochae)])
                switch g.jong {
                case "건널목": return "건널목 앞입니다. 길이 \(gm(g.geori)). 신호와 차 소리를 확인하신 뒤 건너십시오."
                case "계단": return "계단 앞입니다. 지팡이로 첫 계단을 확인하십시오. 길이 \(gm(g.geori))."
                case "다리": return "다리에 들어섭니다. 길이 \(gm(g.geori))."
                default: return "지하도 입구입니다. 길이 \(gm(g.geori))."
                }
            }
            if !ttGuganMi.contains(i) && d <= max(20, min(30, w.ochae + 10)) {
                ttGuganMi.insert(i)
                Girok.shared.namgi("gugan_miri", ["jong": g.jong, "d": Int(d), "oc": Int(w.ochae)])
                let josa = (g.jong == "다리" || g.jong == "지하도") ? "가" : "이"
                var m = "\(gm(d)) 앞에 \(g.jong)\(josa) 있습니다."
                if !g.deo.isEmpty { m += " " + g.deo }   // 2.503.0 전국 횡단보도 자료
                if g.jong == "건널목" {
                    m += " 음향신호기를 살펴 드리겠습니다."
                    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { SinhogiEngine.shared.juByeonSalpigi() }
                }
                return m
            }
        }
        return nil
    }

    /// 2.503.0 받은 길 위에 지금 자리를 내린 곳 — bi: 구간 번호, bt: 구간 안 비율, dd: 길까지 거리(미터)
    private func ttTuyeong(_ w: Wichi) -> (bi: Int, bt: Double, dd: Double)? {
        guard ttPts.count >= 2 else { return nil }
        let kx = 111320 * cos(w.lat * .pi / 180), ky = 110540.0
        var bi = 0, bt = 0.0, bd = Double.greatestFiniteMagnitude
        for i in 0..<(ttPts.count - 1) {
            let ax = (ttPts[i].1 - w.lon) * kx, ay = (ttPts[i].0 - w.lat) * ky
            let bx = (ttPts[i + 1].1 - w.lon) * kx, by = (ttPts[i + 1].0 - w.lat) * ky
            let dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy
            var t = l2 > 0 ? -(ax * dx + ay * dy) / l2 : 0
            t = max(0, min(1, t))
            let px = ax + t * dx, py = ay + t * dy
            let dd = (px * px + py * py).squareRoot()
            if dd < bd { bd = dd; bi = i; bt = t }
        }
        return (bi, bt, bd)
    }

    /// 2.503.0 내린 곳에서 길을 따라 k번째 점까지 거리(이미 지났으면 0)
    private func ttGilGeori(_ tu: (bi: Int, bt: Double, dd: Double), _ k: Int) -> Double {
        guard k > tu.bi, k < ttPts.count else { return 0 }
        let a = ttPts[tu.bi], b = ttPts[tu.bi + 1]
        let la = a.0 + (b.0 - a.0) * tu.bt, lo = a.1 + (b.1 - a.1) * tu.bt
        var d = WichiEngine.geori(la, lo, b.0, b.1)
        var i = tu.bi + 1
        while i < k { d += WichiEngine.geori(ttPts[i].0, ttPts[i].1, ttPts[i + 1].0, ttPts[i + 1].1); i += 1 }
        return d
    }

    /// 2.117.0 (261027-I71, 이사장님 승인 2026-10-27 「순서대로 모두 고쳐」) 「횡단보도 어디야」, 「왜 횡단보도 말 안 해」, 「계단 있어」의 대답.
    ///   점지도를 따라 걸으면 점지도 표시로, 걷는 길(지도 회사 자료)로 걸으면 그 자료로 — 자료에 없으면 없다고 있는 그대로 말씀드림
    ///   (10-27 사랑방칼국수 가는 길: 지도 회사 자료에 건널목이 없어 알리지 못했고, 물으셔도 알아듣지 못함)
    func guganDap(_ gal: String) -> String {
        let josa = "은"   // 건널목·계단 모두 받침이 있음
        if JeomEngine.shared.georeoJung { let m = JeomEngine.shared.apPyoMal(gal); if !m.isEmpty { return m } }
        guard !ttPts.isEmpty else {
            return "지금은 길 안내 중이 아니라 \(gal) 자료가 없습니다. 길 안내를 시작하시면 자료에 있는 \(gal)을 미리 알려 드립니다."
        }
        let w = WichiEngine.shared.jigeum
        var choe: (Double, TtGugan)? = nil
        for (i, g) in ttGugan.enumerated() where g.jong == gal && !ttGuganAp.contains(i) {
            let d = w.map { WichiEngine.geori($0.lat, $0.lon, g.lat, g.lon) } ?? 0
            if choe == nil || d < choe!.0 { choe = (d, g) }
        }
        Girok.shared.namgi("gugan_mureum", ["gal": gal, "itda": choe != nil])
        if let c = choe {
            return "걷는 길 자료에서 다음 \(gal)\(josa) \(gm(c.0)) 앞입니다. 길이 \(gm(c.1.geori))입니다. 지도 회사 자료라 작은 \(gal)\(josa) 빠져 있을 수 있습니다."
        }
        return "지금 걷는 길 자료에는 남은 \(gal)이 없습니다. 점지도가 없는 길이라 지도 회사 자료만 쓰는데, 이 자료에는 작은 건널목이나 건물 사이 계단이 빠져 있을 수 있습니다. 차 소리와 발밑을 직접 살펴 주십시오."
    }

    /// 걷는 동안 10초마다 자리·방향을 기록(관리자 폰만) — 방향이 어긋난 까닭을 나중에 찾기 위해
    private func jariGirok(_ w: Wichi, _ lat: Double, _ lon: Double, won: Wichi? = nil, buchim: Bool = false) {
        guard TeokAllim.boim, Date().timeIntervalSince(jariGirokT) >= 10 else { return }
        jariGirokT = Date()
        var mk = (lat, lon)
        if !ttAn.isEmpty && ttI < ttAn.count { mk = (ttAn[ttI].lat, ttAn[ttI].lon) }
        Girok.shared.namgi("georeum_jari", [
            "la": (w.lat * 1_000_000).rounded() / 1_000_000, "lo": (w.lon * 1_000_000).rounded() / 1_000_000,
            "oc": Int(w.ochae), "bh": Int(w.banghyang), "nc": Int(WichiEngine.shared.nachimban),
            "sd": (w.sokdo * 10).rounded() / 10, "s": sigye(w, mk.0, mk.1),
            "d": Int(WichiEngine.geori(w.lat, w.lon, mk.0, mk.1)), "gc": w.georeumChu, "ti": ttI,
            "um": w.umjik, "nm": WichiEngine.shared.nachimbanMideum,   // 2.503.0 움직인 방향을 썼는가·나침반이 안정했는가
            "bu": buchim, "wla": ((won ?? w).lat * 1_000_000).rounded() / 1_000_000, "wlo": ((won ?? w).lon * 1_000_000).rounded() / 1_000_000   // 2.503.0 걷는 길에 붙였는가·위성 자리
        ])
    }

    // MARK: 2.47.0 걸을 수 있는 길로 이끌기(이사장님 승인 2026-10-06, 부산 에이펙 공원에서 「2시 방향」만으로는 찾아갈 수 없었던 일)
    //   리눅스 서버의 걷기 길찾기(lvd-gil, 나스 /jeom/gilchatgi.php 가 건네줌)로 걸을 수 있는 길을 받아,
    //   목적지가 아니라 「다음 꺾는 곳」을 겨누고 걸음마다 방향을 다시 셈함. 열 걸음쯤 앞에서 미리, 닿으면 지금 꺾으라고.
    //   길에서 크게 벗어나면 그 자리에서 다시 길을 찾고, 길을 못 받으면 예전처럼 곧은 방향으로 안내.
    private struct TtAn { let sign: Int; let lat: Double; let lon: Double }
    private var ttPts: [(Double, Double)] = []
    /// 2.516.18 받은 걷는 길의 표시 — 길을 새로 받으면 달라짐(SoriEngine 이 남긴 말을 버릴지 봄)
    var gilPyo: String { ttPts.isEmpty ? "-" : "\(ttPts.count),\(ttPts[0].0),\(ttPts[0].1)" }
    private var ttAn: [TtAn] = []
    private var ttI = 1
    private var ttMok: (Double, Double)?
    private var ttBatneun = false
    private var ttMotTtae = Date.distantPast
    private var ttDasiTtae: [Date] = []   // 2.143.0 다시 길을 찾은 때
    private var ttSijakGeori = 0.0         // 2.516.5 받은 길이 계신 곳에서 처음부터 떨어져 있던 거리
    private var ttBeoseo = 0
    private var ttYego = -1
    private var ttMalTtae = Date.distantPast
    private var bangGateun = GasilNoki.Gateun()   // 열두째 과제 — 한자리에서 같은 방향 말을 되풀이하지 않게

    private func ttJiugi() { ttPts = []; ttAn = []; ttI = 1; ttMok = nil; ttBeoseo = 0; ttYego = -1; ttGugan = []; ttGuganMi = []; ttGuganAp = [] }

    private func dolgiMal(_ sign: Int, jigeum: Bool) -> String {
        let k = jigeum ? "꺾으십시오" : "꺾습니다"
        let g = jigeum ? "가십시오" : "갑니다"
        switch sign {
        case -3, -2: return "9시 방향으로 " + k
        case 2, 3: return "3시 방향으로 " + k
        case -1: return "11시 방향으로 비스듬히 " + g
        case 1: return "1시 방향으로 비스듬히 " + g
        case -7: return "갈림길에서 9시 방향 길로 " + g
        case 7: return "갈림길에서 3시 방향 길로 " + g
        case -98, 98: return "뒤로 돌아 " + g
        case 6, -6: return "둥근 길을 따라 " + g
        case 4: return jigeum ? "목적지입니다" : "목적지에 닿습니다"
        default: return "곧장 " + g
        }
    }

    private func dolgiSigye(_ sign: Int) -> Int {
        switch sign { case -3, -2, -7: return 9; case 2, 3, 7: return 3; case -1: return 11; case 1: return 1; case -98, 98: return 6; default: return 12 }
    }

    /// 2.503.0 (261207 서울시의회 별관 앞, 서 계신 4분 동안 폰 나침반이 90도↔310도로 뒤집혀 「7시」「11시」가 번갈아 나온 일)
    ///   서 계시고 나침반이 흔들려 시 방향을 셀 수 없으면 엉뚱한 방향 대신 이것을 30초에 한 번 말함
    /// 2.515.0 빌드 4 (261222-I137, 이사장님 승인 「그래」) 12-22 창원에서 정류장 근처에 12분 서 계신 동안 30초마다 20번 되풀이한 일 —
    ///   서 계신 동안에는 한 번만 말하고, 걷기 시작하시면 다시 셈
    private var heundeullimMalTtae = Date.distantPast
    private var heundeullimHanbeon = false
    private func bangHeundeullimMal(_ w: Wichi, _ s: Int) -> Bool {
        if w.umjik { heundeullimHanbeon = false }
        guard s == 0, !w.umjik, WichiEngine.shared.nachimban >= 0, !WichiEngine.shared.nachimbanMideum else { return false }
        Girok.shared.namgi("bang_heundeullim", ["nc": Int(WichiEngine.shared.nachimban), "malham": !heundeullimHanbeon])
        if !heundeullimHanbeon && Date().timeIntervalSince(heundeullimMalTtae) >= 30 {
            heundeullimHanbeon = true
            heundeullimMalTtae = Date()
            malHagi("폰 방향이 흔들려 시 방향을 잡지 못하고 있습니다. 폰을 몸 앞에 똑바로 드시고 잠시 서 계시거나, 길을 따라 몇 걸음 걸으시면 다시 알려 드리겠습니다.")
        }
        return true
    }

    /// 지금 자리에서 걷는 길까지 몇 미터 떨어졌는지
    private func ttGeori(_ la: Double, _ lo: Double) -> Double {
        guard ttPts.count >= 2 else { return 0 }
        let kx = 111320 * cos(la * .pi / 180), ky = 110540.0
        var m = Double.greatestFiniteMagnitude
        for i in 0..<(ttPts.count - 1) {
            let ax = (ttPts[i].1 - lo) * kx, ay = (ttPts[i].0 - la) * ky
            let bx = (ttPts[i + 1].1 - lo) * kx, by = (ttPts[i + 1].0 - la) * ky
            let dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy
            var t = l2 > 0 ? -(ax * dx + ay * dy) / l2 : 0
            t = max(0, min(1, t))
            let px = ax + t * dx, py = ay + t * dy
            m = min(m, (px * px + py * py).squareRoot())
        }
        return m
    }

    private func ttDaeumMal(_ w: Wichi) -> String {
        guard ttI < ttAn.count else { return "" }
        let a = ttAn[ttI]
        let d = WichiEngine.geori(w.lat, w.lon, a.lat, a.lon)
        // 2.143.0 꺾는 곳까지 곧은 방향이 아니라, 지금 자리에서 길을 따라 15미터 앞 자리의 방향(굽은 길에서 숲·담장 쪽을 가리키지 않게)
        let q = ttApJeom(w)
        let s = sigye(w, q.0, q.1)
        return "\(gm(d)) 앞에서 \(dolgiMal(a.sign, jigeum: false))." + (s == 0 || s == 12 ? "" : " 지금 길은 \(s)시 방향입니다.")
    }

    /// 2.143.0 받은 길 위에서 지금 자리와 가장 가까운 곳을 찾아 길을 따라 15미터 앞 자리 — 길이 없으면 다음 꺾는 곳
    private func ttApJeom(_ w: Wichi) -> (Double, Double) {
        guard ttPts.count >= 2 else {
            if ttI < ttAn.count { return (ttAn[ttI].lat, ttAn[ttI].lon) }
            return (w.lat, w.lon)
        }
        let kx = 111320 * cos(w.lat * .pi / 180), ky = 110540.0
        var bi = 0, bt = 0.0, bd = Double.greatestFiniteMagnitude
        for i in 0..<(ttPts.count - 1) {
            let ax = (ttPts[i].1 - w.lon) * kx, ay = (ttPts[i].0 - w.lat) * ky
            let bx = (ttPts[i + 1].1 - w.lon) * kx, by = (ttPts[i + 1].0 - w.lat) * ky
            let dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy
            var t = l2 > 0 ? -(ax * dx + ay * dy) / l2 : 0
            t = max(0, min(1, t))
            let px = ax + t * dx, py = ay + t * dy
            let dd = (px * px + py * py).squareRoot()
            if dd < bd { bd = dd; bi = i; bt = t }
        }
        var namEun = 15.0
        var la = ttPts[bi].0 + (ttPts[bi + 1].0 - ttPts[bi].0) * bt
        var lo = ttPts[bi].1 + (ttPts[bi + 1].1 - ttPts[bi].1) * bt
        var k = bi + 1
        while k < ttPts.count {
            let g = WichiEngine.geori(la, lo, ttPts[k].0, ttPts[k].1)
            if g >= namEun {
                let r = g > 0 ? namEun / g : 0
                return (la + (ttPts[k].0 - la) * r, lo + (ttPts[k].1 - lo) * r)
            }
            namEun -= g
            la = ttPts[k].0; lo = ttPts[k].1
            k += 1
        }
        return (la, lo)
    }

    private var ttTongsinMot = 0
    private var dolagamMok: String?   // 2.503.0 돌아가는 길이라고 알린 목적지(한 번만)
    private func ttBatgi(_ w: Wichi, _ lat: Double, _ lon: Double, apMal: String, joyong: Bool = false) {
        guard !ttBatneun, Date().timeIntervalSince(ttMotTtae) > 20 else { return }
        ttBatneun = true
        let q = ["slat": String(format: "%.6f", w.lat), "slon": String(format: "%.6f", w.lon),
                 "mlat": String(format: "%.6f", lat), "mlon": String(format: "%.6f", lon)]
        Task {
            let o = await Chatgi.json("gilchatgi.php", q)
            await MainActor.run {
                self.ttBatneun = false
                if self.yj.jigeum?.danggye == .taneunJung { return }   // 2.516.7 길을 받는 사이 타셨으면 걷는 안내를 하지 않음
                guard let o = o, (o["ok"] as? Bool) == true,
                      let pts = o["pts"] as? [[Double]], let an = o["an"] as? [[String: Any]], pts.count >= 2 else {
                    self.ttMotTtae = Date()
                    // 2.105.0 (261024-I59) 통신이 막혀 걷는 길을 잇달아 못 받으면 한 번 말씀드림(10-24 월드컵경기장 앞 20분 동안 21번 말없이 실패)
                    if o == nil {
                        self.ttTongsinMot += 1
                        if self.ttTongsinMot == 3 { self.malHagi("통신이 원활하지 않아 걸을 수 있는 길을 받지 못하고 있습니다. 곧은 방향은 사람이 다니는 길이 아니어서 알려 드리지 않습니다. 통신이 돌아오면 길로 안내하겠습니다.") }
                    }
                    return
                }
                self.ttTongsinMot = 0
                self.ttPts = pts.compactMap { $0.count >= 2 ? ($0[0], $0[1]) : nil }
                self.ttAn = an.compactMap { a in
                    guard let j = a["jeom"] as? [Double], j.count >= 2 else { return nil }
                    return TtAn(sign: Int(Chatgi.su(a["sign"]) ?? 0), lat: j[0], lon: j[1])
                }
                guard self.ttAn.count >= 2 else { self.ttJiugi(); self.ttMotTtae = Date(); return }
                // 2.52.0 길 종류 구간(건널목·계단·다리·지하도)
                self.ttGugan = ((o["gugan"] as? [[String: Any]]) ?? []).compactMap { g in
                    guard let j = g["jeom"] as? [Double], j.count >= 2, let jong = g["jong"] as? String else { return nil }
                    return TtGugan(jong: jong, lat: j[0], lon: j[1], geori: Chatgi.su(g["geori"]) ?? 0,
                                   sijak: Int(Chatgi.su(g["sijak"]) ?? -1), kkeut: Int(Chatgi.su(g["kkeut"]) ?? -1),
                                   deo: (g["deo"] as? String) ?? "")   // 2.503.0 전국 횡단보도 자료: 음향신호기·신호등·녹색 신호 시간·교통섬·점자블록
                }
                self.ttGuganMi = []
                self.ttGuganAp = []
                self.ttI = 1
                self.ttMok = (lat, lon)
                self.ttYego = -1
                self.ttBeoseo = 0
                self.ttMalTtae = Date()
                let jeon = Chatgi.su(o["geori"]) ?? 0
                guard let w2 = WichiEngine.shared.jigeum else { self.ttSijakGeori = 0; return }
                self.ttSijakGeori = self.ttGeori(w2.lat, w2.lon)
                // 2.503.0 (261207 서울시의회 본관→의원회관: 곧은 거리 376미터에 길은 765미터, 80미터 앞에서도 166미터 떨어진 회전교차로로 이끔)
                //   길이 곧은 거리보다 크게 돌아가면 한 번 알림 — 지도 자료에 가까운 입구·지름길이 빠졌을 수 있음
                let gok = WichiEngine.geori(w2.lat, w2.lon, lat, lon)
                var dolMal = ""
                if jeon > max(gok * 1.8, gok + 150), gok < 1500, self.dolagamMok == nil || self.dolagamMok! != "\(lat),\(lon)" {
                    self.dolagamMok = "\(lat),\(lon)"
                    dolMal = "이 길은 곧은 거리 \(Annae.geoMal(gok))보다 많이 돌아가는 길입니다. 지도 자료에 가까운 입구가 빠졌을 수 있습니다. "
                    Girok.shared.namgi("gil_dolagam", ["m": Int(jeon), "gok": Int(gok)])
                }
                if !joyong { self.malHagi(apMal + "걸을 수 있는 길로 안내합니다. 길 따라 \(self.gm(jeon)). " + dolMal + self.ttDaeumMal(w2)) }
                Girok.shared.namgi("gil_ttara", ["m": Int(jeon), "an": self.ttAn.count])
            }
        }
    }

    /// 걷는 길을 따라 이끌기 — 맡았으면 참(받기 전·못 받았으면 거짓, 예전 곧은 방향 안내로)
    private func ttaraAnnae(_ w: Wichi, _ lat: Double, _ lon: Double) -> Bool {
        if let m = ttMok, abs(m.0 - lat) > 0.000001 || abs(m.1 - lon) > 0.000001 { ttJiugi() }
        if ttAn.isEmpty { ttBatgi(w, lat, lon, apMal: ""); return false }
        let now = Date()
        // 길에서 크게 벗어나면 그 자리에서 다시 찾기(세 번 잇달아 벗어났을 때만 — 위성 흔들림에 흔들리지 않게)
        // 2.143.0 (261126 남산) 길찾기 지도에 없는 산책로를 걸으시면 30초마다 「다시 길을 찾았습니다」를 되풀이하던 일 —
        //   3분 안에 두 번 넘게 다시 찾았으면 벗어남 잣대를 50미터로 넓히고, 다시 찾을 때 말하지 않음
        ttDasiTtae = ttDasiTtae.filter { now.timeIntervalSince($0) < 180 }
        let jaju = ttDasiTtae.count >= 2
        // 2.516.5 (261226 임실, 이사장님 17시 23분 승인) 넓은 마당처럼 지도에 길이 없는 곳에서는 받은 길이 처음부터 50미터 넘게 떨어져 있어, 받자마자 벗어난 것으로 보고
        //   한 시간에 563번 다시 찾던 일 — 처음 떨어져 있던 거리에서 25미터 더 멀어졌을 때만 벗어난 것으로 보고, 되풀이될 때는 1분에 한 번까지만
        if ttGeori(w.lat, w.lon) > max(jaju ? 50 : 25, w.ochae * 1.5, ttSijakGeori + 25) { ttBeoseo += 1 } else { ttBeoseo = 0 }
        if ttBeoseo >= 3, w.sokdo > 6 { ttBeoseo = 0; return true }   // 안드로이드와 같음 — 시속 22킬로미터 넘게 달리는 동안은 걷는 길을 다시 찾지 않음
        if ttBeoseo >= 3, !jaju || now.timeIntervalSince(ttDasiTtae.last ?? .distantPast) >= 60 {
            ttJiugi()
            ttMotTtae = .distantPast
            ttDasiTtae.append(now)
            Girok.shared.namgi("gil_dasi_chajeum", ["jaju": jaju])
            ttBatgi(w, lat, lon, apMal: jaju ? "" : "길에서 벗어나신 것 같아 지금 자리에서 다시 길을 찾았습니다. ", joyong: jaju)
            return true
        }
        // 2.143.0 마지막 꺾는 곳을 지나도 목적지까지는 받은 길을 따라 이끎(곧은 방향으로 돌아가지 않음)
        guard ttI < ttAn.count else {
            if now.timeIntervalSince(ttMalTtae) >= 20 && now.timeIntervalSince(majimakMal) >= 6 {
                ttMalTtae = now
                let q = ttApJeom(w)
                let s = sigye(w, q.0, q.1)
                if bangHeundeullimMal(w, s) { return true }
                if s == 12 || s == 11 || s == 1 {
                    if Seoljeong.shared.hwaksinEum { SoriEngine.shared.sori(.hwaksin) }
                } else if s != 0, bangGateun.malhalkka(s, WichiEngine.shared.oneulGeoreum, w.lat, w.lon, w.ochae) {
                    malHagi("길은 \(s)시 방향입니다.")
                    Jindong.banghyang(s)
                }
            }
            return true
        }
        // 2.52.0 건널목·계단 미리 알림(꺾는 곳보다 먼저)
        if let m = guganAllim(w) {
            ttMalTtae = now
            malHagi(m)
            return true
        }
        let a = ttAn[ttI]
        let d = WichiEngine.geori(w.lat, w.lon, a.lat, a.lon)
        // 꺾는 곳에 닿음 — 지금 꺾으라고, 그다음 꺾는 곳으로 넘어감
        if d <= max(8, min(w.ochae, 15)) && ttI < ttAn.count - 1 {
            ttI += 1
            ttYego = -1
            ttMalTtae = now
            Jindong.banghyang(dolgiSigye(a.sign))
            malHagi("지금 \(dolgiMal(a.sign, jigeum: true)). 그다음은 " + ttDaeumMal(w))
            return true
        }
        // 열 걸음쯤 앞에서 미리
        if d <= 15 && ttYego != ttI && a.sign != 0 && a.sign != 4 {
            ttYego = ttI
            ttMalTtae = now
            malHagi("열 걸음쯤 앞에서 \(dolgiMal(a.sign, jigeum: false)).")
            return true
        }
        // 걷는 중 — 다음 꺾는 곳 쪽이 맞으면 확신음, 틀어졌으면 방향(20초에 한 번)
        if now.timeIntervalSince(ttMalTtae) >= 20 && now.timeIntervalSince(majimakMal) >= 6 {
            ttMalTtae = now
            let q = ttApJeom(w)   // 2.143.0 길을 따라 15미터 앞 자리
            let s = sigye(w, q.0, q.1)
            if bangHeundeullimMal(w, s) { return true }
            if s == 12 || s == 11 || s == 1 {
                if Seoljeong.shared.hwaksinEum { SoriEngine.shared.sori(.hwaksin) }
            } else if s != 0, bangGateun.malhalkka(s, WichiEngine.shared.oneulGeoreum, w.lat, w.lon, w.ochae) {
                malHagi("길은 \(s)시 방향입니다. 다음 꺾는 곳까지 \(gm(d)).")
                Jindong.banghyang(s)
            }
        }
        return true
    }

    // MARK: 걷기

    private func georeumAnnae(_ w0: Wichi, ireum mok: String, lat: Double, lon: Double, jungan: Bool, _ y: Yeojeong) {
        // 2.503.0 (261207, 이사장님 승인 「1」) 걷는 길 위에 위치를 붙임 — 붙이지 못하면 위성 자리 그대로(GilBuchigi)
        let (w, buchim) = GilBuchigi.shared.buchigi(w0)
        jariGirok(w, lat, lon, won: w0, buchim: buchim)   // 2.52.0 걷는 자리 기록(관리자 폰만)
        JidoGeot.shared.wichi(w.lat, w.lon, bang: (w.banghyang >= 0 && w.umjik) ? w.banghyang : nil)   // 2.123.0 걸을 때 지도 알림(시험 중)
        let d = WichiEngine.geori(w.lat, w.lon, lat, lon)
        if !jungan { meoreojimBoda(w, d, mok) }   // 2.67.0 목적지에서 멀어짐
        let beom = jungan ? max(15, min(w.ochae, 30)) : (bg != nil ? max(5, min(w.ochae, 10)) : max(12, min(w.ochae, 25)))   // 2.48.0 볼거리면 더 가까이
        if d <= beom {
            if jungan {
                SoriEngine.shared.sori(.dochak)
                dasiSijak()
                if y.beoseu != nil { jeongryujangDochak() } else { JihacheolEngine.shared.ipguDochak() }
            } else {
                dochak(w, d, y)
            }
            return
        }
        // 2.48.0 마지막 스무 미터는 걸음 수와 시 방향으로 좁혀 말함
        if !jungan && magakAnnae(w, d, lat, lon, mok) { return }
        // 2.47.0 걸을 수 있는 길을 받았으면 그 길로 이끎(다음 꺾는 곳을 겨눔)
        // 2.143.0 위성으로 걷는 동안에도 1분마다 점지도를 다시 찾음 — 잡히면 곧바로 여쭘(점지도 먼저, 이사장님 11-26)
        if !jungan { jeomDasiChatgi(w, y) }
        if ttaraAnnae(w, lat, lon) { neagoriBoda(w); return }
        neagoriBoda(w)
        // 2.143.0 (261126 이사장님 지시 「직선으로 거리를 재고 방향을 주장해서 사람이 다니는 길이 아니고 직선길만 주장」) 곧은 방향 안내를 없앰.
        //   걸을 수 있는 길을 받기 전·못 받는 동안에는 목적지 쪽 곧은 방향을 말하지 않고, 길을 찾는 중이라는 것만 1분에 한 번 알림.
        //   목적지 20미터 안의 마지막 좁히기(magakAnnae)만 시 방향을 씀
        let now = Date()
        if !ttBatneun && now.timeIntervalSince(gilChatneunMalTtae) >= 60 && now.timeIntervalSince(majimakMal) >= 8 {
            gilChatneunMalTtae = now
            Girok.shared.namgi("gil_chatneun_jung", ["m": Int(WichiEngine.geori(w.lat, w.lon, lat, lon))])
            malHagi("사람이 다닐 수 있는 길을 찾고 있습니다. 찾는 대로 그 길로 안내하겠습니다. 흰지팡이로 지금 길을 따라 천천히 가 주십시오.", .jeongbo)
        }
    }

    /// 2.143.0 곧은 방향 대신 길을 찾는 중이라는 말 — 1분에 한 번
    private var gilChatneunMalTtae = Date.distantPast
    /// 2.143.0 위성으로 걷는 중 점지도 다시 찾기 — 1분마다, 고르지 않고 위성으로 걷겠다 하신 목적지는 다시 여쭙지 않음
    private var jeomDasiTtae = Date.distantPast
    private var jeomDasiChatneun = false
    var jeomGeojeolMok: String?
    /// 2.504.0 (261210-I107, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 점지도 시작점까지만 위성으로 갈 때의 마지막 목적지 — 시작점 50미터 안에 드시면 점지도로 바꿈
    var jeomKkeutMok: Jangso?
    var jeomSijakMok: Jangso?   // 2.515.0 빌드 6 그때 가던 점지도 시작점

    private func jeomDasiChatgi(_ w: Wichi, _ y: Yeojeong) {
        let now = Date()
        guard !jeomDasiChatneun, now.timeIntervalSince(jeomDasiTtae) >= 60, w.ochae <= 50 else { return }
        let jm = JeomEngine.shared
        guard !jm.georeoJung, jm.muleum == nil, !jm.bulleoneun, jeomGeojeolMok != y.mokjeok.ireum else { return }
        jeomDasiTtae = now
        jeomDasiChatneun = true
        let mok0 = Jangso(ireum: y.mokjeok.ireum, juso: y.mokjeok.juso, lat: y.mokjeok.lat, lon: y.mokjeok.lon)
        let mok = jeomKkeutMok ?? mok0   // 2.504.0 점지도 시작점으로 가는 중이면 마지막 목적지까지의 점지도를 찾음
        Task {
            let hb = await Jeomjido.matneunGilDeul(w, mok)
            await MainActor.run {
                self.jeomDasiChatneun = false
                guard let hb = hb, !hb.isEmpty, self.yj.jigeum?.mokjeok.ireum == mok0.ireum else { return }
                if self.jeomKkeutMok != nil {
                    self.jeomKkeutMok = nil
                    self.yj.jeonghagi(Mokjeok(ireum: mok.ireum, lat: mok.lat, lon: mok.lon, juso: mok.juso))
                }
                JeomEngine.shared.wiseongJungMutgi(mok, hb)
            }
        }
    }

    /// 2.11.1 점지도를 따라 걷는 동안에도 사거리·갈림길을 알림(웹 ttara 의 Neagori.salpigi)
    func neagoriBakkeseo(_ w: Wichi) { neagoriBoda(w) }

    private func neagoriBoda(_ w: Wichi, malHam: Bool = true) {
        let badeulTtae: Bool
        if let j = neagoriJari {
            badeulTtae = WichiEngine.geori(j.0, j.1, w.lat, w.lon) > 400
        } else {
            badeulTtae = true
        }
        if badeulTtae && !neagoriBatneunJung {
            neagoriBatneunJung = true
            neagoriJari = (w.lat, w.lon)
            Task {
                let r = await Chatgi.neagori(w.lat, w.lon)
                await MainActor.run {
                    self.neagoriBatneunJung = false
                    if let r = r { self.neagori = r }
                }
            }
        }
        guard malHam, w.ochae <= 20, !w.georeumChu || w.ochae <= 15 else { return }
        // 2.9.0 꺾이는 곳 알리기(설정에서 끔), 몇 초 앞에서(걸음 초속 1.3미터로 셈, 기본 8초 → 10미터쯤)
        guard Seoljeong.shared.kkeokOn else { return }
        let ap = max(6, Double(Seoljeong.shared.kkeokCho) * 1.3)
        let now = Date()
        for n in neagori {
            guard !n.mal.isEmpty, WichiEngine.geori(w.lat, w.lon, n.lat, n.lon) <= ap else { continue }
            let k = String(format: "%.5f,%.5f", n.lat, n.lon)
            if malHanNeagori[k].map({ now.timeIntervalSince($0) > 300 }) ?? true {
                malHanNeagori[k] = now
                malHagi("\(n.mal)입니다.", .jeongbo)
                break
            }
        }
    }

    /// 버스 정류장에 닿음 — 오는 버스를 알려 드리고, 버스가 움직이면 저절로 버스 안 안내로
    private func jeongryujangDochak() {
        guard var b = yj.jigeum?.beoseu else { return }
        b.dochak = true
        yj.beoseuNoki(b)
        let jr = b.jeongryujang
        Girok.shared.namgi("beoseu_jeongryujang", [:])
        // 2.502.0 (261206, 이사장님 승인 「그래」) 오는 버스를 모두 길게 읽지 않고, 타실 버스 번호를 여쭈어 그 버스만 지켜봄
        if let mk = yj.jigeum?.mokjeok {
            BeoseuTagi.shared.jeongryujangDochak(jr, mokLat: mk.lat, mokLon: mk.lon, mokIreum: mk.ireum)
        } else {
            malHagi("\(jr.ireum) 정류장입니다.")
        }
    }

    /// 지하철에서 내린 뒤 — 위성이 다시 잡히고 스무 걸음 넘게 걸으셨으면 밖으로 나오신 것
    private func naonGeotBoda(_ w: Wichi) {
        let georeum = WichiEngine.shared.oneulGeoreum
        guard let gijun = naonGijun else { naonGijun = georeum; return }
        if !w.georeumChu && w.ochae <= 30 && georeum - gijun >= 20 {
            // 열두째 과제 — 가실 곳이 내린 역 그 자체면 그 역으로 되돌리지 않고 마침(먼 길 계획이 있으면 예전대로)
            if let y = yj.jigeum, let to = y.jiha?.to, GasilNoki.yeokGeuJache(y.mokjeok.ireum, to), GilGyehoek.shared.jigeum == nil {
                let mok = y.mokjeok.ireum
                Girok.shared.namgi("yeok_dochak_kkeut", ["mok": String(mok.prefix(20))])
                JihacheolEngine.shared.meomchugi()
                yj.kkeut()
                ChaBureugi.shared.kolPulgi("kkeut")
                TalgeotGamji.shared.barojapgi(.georeum)
                yj.talgeotChoGihwa()
                namEunGeori = nil
                dasiSijak()
                malHagi("\(mok)에 도착하셨습니다. 밖으로 나오신 것 같아 안내를 마칩니다.")
                NunGwanri.gamgi("dochak", georeumDo: true)
                return
            }
            naeryeotda(mal: "밖으로 나오신 것 같습니다. 점지도가 있는지 확인해 드리겠습니다.")
        }
    }

    /// 열두째 과제 — 도착하고 10분이 지났거나 200미터 넘게 떠나셨으면 그 가실 곳을 말없이 놓음. 점지도로 걷는 중이거나 먼 길 계획 중이면 그대로
    func dochakNoki() {
        guard let y = yj.jigeum, y.danggye == .dochak, !JeomEngine.shared.georeoJung, JeomEngine.shared.muleum == nil, !JeomEngine.shared.bulleoneun,
              jeomSijakMok?.ireum != y.mokjeok.ireum, GilGyehoek.shared.jigeum == nil, !MunIkkeulgi.shared.ikkeuneunJung else { return }
        let g: Double? = WichiEngine.shared.jigeum.flatMap { $0.ochae > 0 && $0.ochae <= 50 ? WichiEngine.geori($0.lat, $0.lon, y.mokjeok.lat, y.mokjeok.lon) : nil }
        guard GasilNoki.dochakNoki(jinanCho: Date().timeIntervalSince(y.gaengsin), geori: g) else { return }
        Girok.shared.namgi("dochak_noki", ["m": Int(g ?? -1)])
        yj.kkeut()
        namEunGeori = nil
        dasiSijak()
    }

    private func dochak(_ w: Wichi, _ d: Double, _ y: Yeojeong) {
        yj.danggyeBakkugi(.dochak)
        SoriEngine.shared.sori(.dochak)
        Jindong.dochak()
        // 2.504.0 (261210-I107, 이사장님 승인 「1」) 점지도 시작점에 닿으면 도착이 아니라 그곳부터 점지도로
        if let km = jeomKkeutMok {
            jeomKkeutMok = nil
            Girok.shared.namgi("jeom_sijak_dochak", ["mok": String(km.ireum.prefix(20))])
            malHagi("점지도 시작점에 닿았습니다. 여기서부터 점지도로 안내합니다.")
            JeomEngine.shared.georeoGagiBoda(km) { q in if let q = q { MalHagi.shared.jeomMureumAllim(q) } }
            return
        }
        let s = sigye(w, y)
        if let b = bg {   // 2.48.0 볼거리 — 이름과 만져지는 것
            malHagi("도착했습니다. \(b.ireum) 앞입니다." + (b.mal.isEmpty ? "" : " \(b.mal)"))
        } else {
            // 2.504.0 (261210-I107, 이사장님 승인 「1」) 찾을 때 받아 둔 근처 랜드마크로 끝맺음(도착 때 새로 묻지 않음)
            malHagi("도착했습니다. \(y.mokjeok.ireum)입니다\(s == 0 ? "" : ". \(s)시 방향에 있습니다")." + ChatgeunMal.dochakMal(y.mokjeok.lat, y.mokjeok.lon))
        }
        // 2.15.0 걸어서 닿으면 카메라로 문 찾기(2.16.0 모든 폰)
        // 2.66.0 (261013-I20, 이사장님 승인 2026-10-13) 담아 둔 문 자리가 있으면 시계 방향·걸음 수로 먼저 이끌고, 문 앞에서 카메라가 거듦
        let kamera = MunChatgi.gigiGaneung
        let mk = y.mokjeok
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { MunIkkeulgi.shared.sijak(lat: mk.lat, lon: mk.lon, kamera: kamera) }
        Girok.shared.namgi("dochak", ["m": Int(d), "ochae": Int(w.ochae)])
        NunGwanri.gamgi("dochak", georeumDo: true)   // 2.516.14 할일장 50 도착하면 감음(문 찾기는 따로 카메라를 엶)
    }

    // MARK: 차 안

    private func chaAnnae(_ w: Wichi, _ d0: Double, _ y: Yeojeong) {
        GanpanAllim.shared.chaAn(w)   // 2.25.0 차 안 간판 알림
        // 2.92.0 (261017-I46, 이사장님 승인 2026-10-17) 터널 미리 알림·크게 돌 때·멈춘 까닭(웹 길눈에서 옮김) — 기차는 GichaAnnae 가 맡음
        if y.talgeot != .gicha { ChaGeodeul.shared.wichi(w, y) } else { ChaGeodeul.shared.kkeut() }
        // 2.123.0 (261101-I77, 이사장님 지시 2026-11-01) 지도 알림 — 다리·건너는 강·휴게소·나들목·요금소·고장 경계(기차·지하철은 기찻길 다리만)
        JidoAllim.shared.wichi(w, cheol: y.talgeot == .gicha || y.talgeot == .jihacheol)
        // 2.60.0 (261009-I14, 이사장님 승인) 승용차·택시는 받아 둔 차 길을 따라 남은 거리로 셈(돌아가는 길에서 "곧 부근입니다"가 너무 이르던 일)
        let d = (y.talgeot == .cha && ChaMat.shared.gatEun(y.mokjeok.lat, y.mokjeok.lon) ? ChaMat.shared.namEunGilGeori(w) : nil) ?? d0
        let mok = y.mokjeok.ireum
        let now = Date()
        // 2.56.0 차 안 길 맞춤(웹 길눈 0.84.0과 같음, 이사장님 허락) — 바른 길로 가는지, 내리는 곳의 길·건물·시계 방향·미터.
        // 승용차·택시에서만(버스·기차는 세워 달라 할 수 없음). 이 차례에 말했으면 남은 거리 눈금은 다음 차례로 미룸
        var mat = false
        if y.talgeot == .cha && !w.georeumChu {
            let cm = ChaMat.shared
            if !cm.gatEun(y.mokjeok.lat, y.mokjeok.lon) {
                cm.sijak(y.mokjeok.lat, y.mokjeok.lon, mok)
                // 2.132.0 (261121-I86, 이사장님 승인 2026-11-21 「1,2,3」) 드라이빙 모드 — 차로 가는 길 안내가 시작될 때 갈 길과 다른 길을 한 번
                if Seoljeong.shared.deuraibingDoem {
                    let la = y.mokjeok.lat, lo = y.mokjeok.lon
                    Task { @MainActor [weak self] in
                        let t = await Deuraibing.mal(mokLat: la, mokLon: lo, mok: mok, gyeon: false)
                        self?.malHagi(t)
                    }
                }
            }
            mat = cm.salpim(w) { self.malHagi($0) }
        }
        // 2.77.0 (261015-I31, 이사장님 승인 2026-10-15 「1」) 승용차·택시·콜은 100미터에서 내릴 준비, 30미터에서 내리셔도 좋다고(300·150미터는 너무 멀었음).
        //   버스·기차·고속버스는 아무 데서나 세울 수 없어 예전대로
        let chaNaerim = y.talgeot == .cha
        let dan = chaNaerim ? [5000, 3000, 2000, 1000, 500, 300, 100, 30] : [5000, 3000, 2000, 1000, 500, 300, 150]
        if mat || (chaNaerim && ChaMat.shared.gilGidarim) {
            // 남은 거리 눈금은 다음 위치 때(2.504.0(261213) 차 길을 받는 중이면 곧은 거리 대신 길 거리를 받은 뒤에)
        } else if majimakGeoriMal == nil {
            for g in dan where Double(g) >= d { chaGeori.insert(g) }
            majimakGeoriMal = d
            if chaNaerim {
                // 2.514.0 (261220) 차 안 안내를 시작할 때 말이 몰리던 것 — 걸리는 시간과 길을 먼저 말하고, 그것을 10초 안에 못 받은 때만 남은 거리를
                let t0 = now, g0 = "\(mok)까지 \(Annae.geoMal(d)) 남았습니다."
                chaSijakT = now
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
                    guard let self = self, self.yj.jigeum != nil, self.chaSijakT == t0, Deuraibing.malT < t0.addingTimeInterval(-3) else { return }
                    self.malHagi(g0)
                }
            } else { malHagi("\(mok)까지 \(Annae.geoMal(d)) 남았습니다.") }
        } else {
            let saero = dan.filter { Double($0) >= d && !chaGeori.contains($0) }
            if let g = saero.min() {
                for x in saero { chaGeori.insert(x) }
                let beoseu = (yj.talgeot == .beoseu)
                if beoseu && g == 500 {
                    malHagi("\(mok)까지 \(Annae.geoMal(d)) 남았습니다. 버스 안내 방송을 잘 들으시고 내리실 준비를 하십시오.")
                } else if beoseu && g == 300 {
                    malHagi("곧 \(mok) 부근입니다. 버스 안내 방송을 잘 들으시고 가까운 정류장에서 내리십시오. 남은 거리 \(Annae.geoMal(d)).")   // 2.60.0 "다음 정류장"이라 단정하지 않음
                } else if chaNaerim && g == 100 {
                    if !ChaMat.shared.hacha100Ham { malHagi("곧 \(mok)입니다\(Annae.sigyeMal(sigye(w, y))). 내리실 준비를 하십시오.") }
                } else if chaNaerim && g == 30 {
                    if !ChaMat.shared.hacha30Ham { malHagi(AnnaeEngine.naerimMal(mok)) }
                } else if chaNaerim {
                    malHagi("\(mok)까지 \(Annae.geoMal(d)) 남았습니다.")
                } else if g == 300 {
                    malHagi("곧 \(mok) 부근입니다. 내리실 준비를 하십시오. 남은 거리 \(Annae.geoMal(d)).")
                } else if g == 150 {
                    malHagi("\(mok) 부근입니다. 차에서 내려 걸으시면 저절로 걷는 안내로 연결해 드립니다.")
                } else {
                    malHagi("\(mok)까지 \(Annae.geoMal(d)) 남았습니다.")
                }
            }
        }
        // 지나는 길과 동네
        if w.sokdo > 3 && !w.georeumChu && now.timeIntervalSince(gilMuleun) >= 20 && !gilMutneunJung {
            gilMuleun = now
            gilMutneunJung = true
            Task {
                let r = await Chatgi.gil(w.lat, w.lon)
                await MainActor.run {
                    self.gilMutneunJung = false
                    if let r = r { self.gilBoda(r.gil, r.dong) }
                }
            }
        }
        // 3분 넘게 말이 없으면 남은 거리 한 번
        if now.timeIntervalSince(majimakMal) >= 180 {
            malHagi("\(mok)까지 \(Annae.geoMal(d)) 남았습니다.", .jeongbo)
        }
        // 내림 알아채기 — 목적지 800미터 안에서 40초 넘게 멈추고, 그사이 열다섯 걸음 넘게 걸으셨으면
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 12-23 10시 40분 겸재교 — 곧은 거리는 280미터쯤인데 차 길로는 1킬로미터가 남아, 걸어서 다리를 건너시는 5분 동안
        //   차 안 안내를 하던 일. 차 길과 곧은 거리 가운데 짧은 것으로 봄. 3킬로미터 안이면 1분 동안 꾸준히 걸으신 것으로도 내리신 것으로 봄
        if (y.talgeot == .cha || y.talgeot == .beoseu) && d0 <= 3000 && !w.georeumChu && w.ochae <= 30,
           naerimPandan.neoki(now.timeIntervalSince1970, w.lat, w.lon, w.sokdo, WichiEngine.shared.oneulGeoreum, TalgeotGamji.shared.georeum15cho) {
            Girok.shared.namgi("naerim_georeum", ["d": Int(d), "jik": Int(d0)])
            naeryeotda(jadong: true)
            return
        }
        if !w.georeumChu && w.sokdo < 2 && min(d, d0) < 800 {
            if neurinSijak == nil {
                neurinSijak = now
                neurinGeoreum = WichiEngine.shared.oneulGeoreum
            }
            if let t = neurinSijak, now.timeIntervalSince(t) >= 40,
               WichiEngine.shared.oneulGeoreum - neurinGeoreum >= 15 {
                naeryeotda(jadong: true)
            }
        } else if w.sokdo >= 2 {
            neurinSijak = nil   // 2.12.0 다시 달리면(초속 2미터 넘게) 내림 셈을 처음부터
        }
    }

    /// 2.77.0 30미터 앞 — 내리셔도 좋다고
    static func naerimMal(_ mok: String) -> String {
        "\(mok) 앞입니다. 내리셔도 좋습니다. 내리시면 점지도가 있는지 확인해 드리겠습니다."
    }

    private func gilBoda(_ gil: String, _ dong: String) {
        // 2.9.0 지나는 곳 안내(설정에서 끔), 말하는 간격(기본 60초), 동네는 자세히에서만
        let st = Seoljeong.shared
        guard st.gilOn, Date().timeIntervalSince(gilMalTtae) >= Double(st.gilGap) else { return }
        let jeon = (majimakGil, majimakDong)
        defer { if (majimakGil, majimakDong) != jeon { gilMalTtae = Date() } }
        // 2.91.0 (261017-I45) 기차는 찻길을 달리지 않으니 길 이름은 말하지 않음(동네는 그대로, 웹 길눈과 같음)
        if !gil.isEmpty && gil != majimakGil && yj.talgeot != .gicha {
            if majimakGil.isEmpty, Date().timeIntervalSince(chaSijakT) < 25 || majimakGeoriMal == nil {
                // 2.514.0 막 시작한 때 — 지금 길 이름은 말하지 않음
            } else if majimakGil.isEmpty {
                malHagi("지금 달리는 길은 \(gil)입니다.", .jeongbo)
            } else {
                malHagi("이제 \(gil)에 들어섰습니다.", .jeongbo)
            }
            majimakGil = gil
        }
        if !dong.isEmpty && dong != majimakDong {
            if !majimakDong.isEmpty && st.malSang >= 2 { malHagi("\(dong)에 들어왔습니다.", .jeongbo) }
            majimakDong = dong
        }
    }
}


/// 2.84.0 (261016-I38, 이사장님 승인 2026-10-16 「1」) 지금 내 자리 듣기에서 따로 받은 셋을 모아 둠
final class JariBat {
    var o: [String: Any]?
    var jr: [Jeongryujang]?
    var n = ""
    var nam = 3
    var han = false
}
