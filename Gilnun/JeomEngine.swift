// 점지도 따라 걷기 엔진 — 앱 2.10.0 (빌드 260928-12)
// 웹 길눈 ttara.html 과 그 부품(hwaksin.js 1.7, kkeokim.js, georeum_iego.js, gyeonggo.js, geollim.js, lvdmal.js)을 옮겼습니다.
// ★이사장님 말씀 — 점지도는 직방이어야 한다. 한 걸음만 떨어져도 바로 알려야 점지도다. 따라 걸을 때 입을 다물면 안 된다.
//   ① 점지도 위를 제대로 디디면 걸음마다 맑은 확신음
//   ② 반 걸음 비켜나면 가운데 소리와 "왼쪽으로 조금 비켜나십니다" 한 번
//   ③ 한 걸음 벗어나면 곧바로 경고음과 "왼쪽으로 한 걸음 벗어났습니다. 1시 방향으로 한 걸음 옮기십시오" — 경고음 2.5초, 말 5초마다
//   ④ 돌아오시면 돌아옴 소리와 "점지도 위로 돌아오셨습니다"
//   ⑤ 정한 거리(5·10·20미터)마다 "제대로 가고 있습니다"
//   ⑥ 제자리·위성 기다림은 5초에 한 번 알림
//   꺾이는 곳은 서른 걸음 앞·열한 걸음 앞·코앞에서, 표시는 서른 걸음 앞·일곱 미터 앞·세 미터 앞에서
//   위성이 6초 넘게 끊기거나 흐리면 걸음 수 × 보폭만큼 점지도 위를 나아간 것으로 셈(점지도의 바탕은 걸음)
//   안전 경고는 끌 수 없음 — 걷기 시작 한마디, 확인 중인 길, 안내 끊김(10초)
// 한 걸음 어긋남 재기 — 위성은 몇 미터씩 흔들리므로, 폰의 움직임 감지로 발 디딤을 잡고
// 나침반으로 디딘 방향을 읽어 점지도 구간 방향과 견주어 옆으로 비켜난 거리를 걸음마다 쌓아 셉니다.
// 2.63.0 (261010-I17, 이사장님 승인 2026-10-10 — 청계천 첫 따라 걷기 뒤 「1」) 점지도의 바탕은 걸음
//   ① 점지도 거리는 그린 이의 걸음 × 그린 이의 보폭으로 셈(위성 거리 아님) — 내 보폭으로 나눠 걸음 수를 말씀드림(보폭 상대 비교)
//   ② 걸음 감지가 되는 동안 앞으로 나아감은 내 걸음 × 내 보폭으로 셈. 위성은 크게 어긋날 때(4번 거듭)만 바로잡음
//   ③ 좌우 1미터(한 걸음)는 걸음과 방향으로 잼 — 위성의 몇 미터 옆 흔들림으로는 경고하지 않음(잔소리 없앰), 기준은 그대로
//   ④ 돌아서면(6시 방향으로 걸으면) 알리고 남은 걸음이 늘어남. 다시 돌아서면 지나온 표시를 다시 알림
//   ⑤ 따라 걷는 동안 10초마다 자리 기록과 들려 드린 말을 앱 기록에 남김(다음 시험 토론용)
import Foundation
import CoreMotion
import Combine
import UIKit

/// 걸을 길 한 구간(2.11.0 — 여러 점지도를 이어 걸을 때 구간이 여럿)
struct JeomGugan: Hashable, Codable {
    let id: String
    let dwit: Bool
}

struct JeomMuleum {
    let mok: Jangso
    let julMal: String
    let gugan: [JeomGugan]
    /// 2.143.0 (261126 이사장님 지시) 맞는 점지도가 여럿이면 등급 높은 것부터 — 첫째가 권하는 길
    var hubo: [JeomHubo] = []
    /// 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) 이미 걷던 중에 찾은 점지도인가 — 「아니요」 하셔도 안내를 거두지 않음
    var geotdeon = false
}

/// 문까지 이어 안내할 문(2.11.0) — jarye 0 내 문, 1 여러 번 확인된 문, 2 한 번 찍힌 문
struct JeomMun {
    let lat: Double
    let lon: Double
    let ireum: String
    let saengMal: String
    let bang: Double?
    let jarye: Int
    let d: Double
    var geul: [String] = []   // 2.15.0 내 문에 담아 둔 문 둘레 글자
}

final class JeomEngine: ObservableObject {
    static let shared = JeomEngine()

    @Published private(set) var gil: JeomGil?
    @Published private(set) var dwit = false
    @Published private(set) var dochakHam = false
    @Published private(set) var sangMal = ""
    @Published private(set) var muleum: JeomMuleum?
    @Published private(set) var bulleoneun = false
    // 2.11.0 여러 점지도 이어 걷기(이사장님 나1 — 한 구간을 마치면 저절로 다음 구간)
    @Published private(set) var ieum: [JeomGugan] = []
    @Published private(set) var ieumIdx = 0
    private var ieumMok: Jangso?
    // 2.11.0 문까지 이어 안내(이사장님 가1 — 내 문 먼저)
    @Published private(set) var munOn = false
    @Published private(set) var munSu = 0
    private var munKamera = false   // 2.15.0 문 10미터 안에서 카메라 문 찾기를 켰는지
    private var mun: JeomMun?
    private var munList: [JeomMun] = []
    private var munIdx = 0
    private var munDasi = false
    private var munT = Date.distantPast
    /// 2.137.0 문 방향을 마지막으로 말씀드린 때의 걸음 수, 위치 오차가 커서 문 방향을 쉰다고 알렸는가
    private var munMalGeoreum = -100
    private var munOchaMal = false
    private var munGakkaum: Double?
    private var munBeon = 0
    // 2.11.1 지나는 곳 안내(웹 juwi.js — 걸을 때 25미터 둘레, 뒤쪽은 말하지 않음)
    private var juwiRows: [(ireum: String, jong: String, lat: Double, lon: Double, wi: Bool)] = []
    private var juwiHan = Set<String>()
    private var juwiEonje = Date.distantPast
    private var juwiJari: (Double, Double)?
    private var juwiCenter: (Double, Double)?
    private var juwiBan: Double = 0
    private var juwiBadneun = false
    private var juwiBatT = Date.distantPast
    // 2.11.0 함께 시험하기
    @Published private(set) var hamkkeBunho: String?
    private var hamkkeT = Date.distantPast

    /// 이어진 길의 가운데 구간을 걷는 중(끝이 목적지가 아님)
    var jungganGugan: Bool { !ieum.isEmpty && ieumIdx < ieum.count - 1 }

    /// 점지도를 따라 걷는 중(도착 전)
    var georeoJung: Bool { gil != nil && !dochakHam }

    // 길
    private var pts: [JeomJeom] = []
    private var nu: [Double] = []
    private struct Pyo { var p: JeomPyo; var i: Int; var said30 = false; var said = false; var near = false }
    private var pyo: [Pyo] = []
    /// 2.63.0 낙상 주의 구간(점지도 처음부터 s0~s1미터, 위험한 쪽은 그린 이가 걸은 쪽 기준 시계 방향) — 자봉 낙상 주의 시작·끝 표시로 만듦
    private struct Naksang { let s0: Double; let s1: Double; let jjok: String; var yego = false; var an = false; var gyeongT = Date.distantPast }
    private var naksang: [Naksang] = []
    /// 2.63.0 되돌아가는 곳(점지도 처음부터 몇 미터) — 이 둘레에서 돌아서는 것은 길대로 가는 것
    private var dolgot: [Double] = []
    /// 다음 판(261201) 따라 걷는 길이 지하철역 안 길이면 역 정보
    private var yeokGil: JeomYeok?
    /// 다음 판(261201) 승강장 문 방면을 한 번 말했는가
    private var bangMalHam = false
    /// 다음 판(261201) 엘리베이터·에스컬레이터를 탄 때, 서 계셨는가, 그 뒤 다시 걸은 걸음
    private var rideTaT: Date?
    private var rideMeom = false
    private var rideBalSu = 0
    private struct Kkeok { let i: Int; let d: Double; let lat: Double; let lon: Double }
    private var kkeoks: [Kkeok] = []
    /// 2.114.0 (261026-I68) B·C급 점지도의 고칠 곳(점 번호) — 다가가면 한 번 조심하시라 알림
    private var gochilI: [Int] = []
    private var gochilHan: Set<Int> = []
    private var kkeokHan = Set<String>()
    private var gilRaw = ""
    private var sijakT = Date()
    private var munGeoreumMan = false   // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 카메라 없이 걸음 수로 문까지
    /// 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 걸어 보신 뒤에야 도착 — 따라 걷기를 시작하고 여섯 걸음을 걸으셨거나(걸음 센서), 걸음 센서가 없으면 20초가 지난 뒤.
    ///   (10-21 제기동: 차에서 내리시자마자 위성 오차 안이라 한 걸음도 걷지 않으셨는데 1초 만에 「문 앞입니다」로 마치던 일)
    private var georeoBoatda: Bool { S.stepSu >= 6 || Date().timeIntervalSince(sijakT) >= 20 }

    // 자리
    private var idx = 0
    private var firstFix = true
    private var me: (Double, Double)?
    private var acc: Double = 0
    private var spd: Double = 0
    private var lastP: (Double, Double, Date)?
    private var jariTtae = Date.distantPast        // 마지막으로 자리를 받은 때(위성이든 걸음이든)
    private var wiseongTtae = Date.distantPast     // 마지막으로 또렷한 위성을 받은 때
    private var geoMode = false                    // 걸음으로 이어 가는 중
    private var geoS: Double = 0
    private var geoSu = 0
    private var jeop30 = false, jeop20 = false
    private var jeopT = Date.distantPast
    private var cheotBang = false
    private var dolgiMok: (k: Int?, bang: Double?, t: Date)?
    private var geonneolOn = false
    private var geonneol: (i: Int, len: Double)?
    private var offSu = 0
    private var beoseoSu = 0
    private var makhimT = Date.distantPast
    private var geollimJari: (Double, Double)?
    private var geollimHan = Set<String>()
    private var geollimT = Date.distantPast
    private var malT = Date.distantPast
    /// 2.135.0 (261125, 이사장님 승인) 시작 안내(안전 경고·「따라 걷기를 시작합니다」)를 마쳤나 — 그 전에는 걷는 안내를 쉼
    ///   (11-25 9시 18분 LVD서울센터 앞에서 1초 사이에 열 마디가 쏟아지던 일)
    private var sijakMalHam = true
    private var ssak = Set<AnyCancellable>()
    private var sigye: Timer?
    private var tikT = Date()
    private var kkeunMalT = Date.distantPast
    private var muleumJakeop: DispatchWorkItem?
    private var sedae = 0                          // 2.12.0 그만두면 늦게 돌아온 일(불러오기 등)을 버리려는 세대 번호
    private var munSijakT = Date()
    private var geoAcc0: Double = 5
    private var geoS0: Double = 0
    private var dwiNeolge = false
    // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것 구간 — 점지도 안의 「지하철 탐 … 지하철 내림」, 「버스 탐 … 버스 내림」(또는 탈것 점)을
    //   걸음으로 안내하지 않음("직진 3킬로미터" 같은 헛말을 막음). 타는 곳에서 한 번 알리고, 내리실 곳 30미터 안이나 「내렸습니다」에서 다시 걸음 안내
    private struct Tagi { let i0: Int; let i1: Int; let kind: String; let naerimMal: String; let lat: Double; let lon: Double }
    private var tagiGugan: [Tagi] = []
    private var tagiHan = Set<Int>()
    private var tagiJung: Tagi?
    /// 탈것 구간을 지나는 중(걸음 안내를 쉬는 중)
    var tagoGaneunJung: Bool { tagiJung != nil }
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 이번 점지도 걷기에서 "차를 타셨으면 택시야라고 말씀해 주십시오."를 했는가(걷기마다 한 번)
    var chaMalHam = false
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걷는 빠르기보다 빠르게(시속 15킬로미터 넘게) 움직이기 시작한 때와 마지막으로 그렇게 잡힌 때
    private var bareunSijak: Date?
    private var bareunMajimak = Date.distantPast
    /// 시속 15킬로미터 넘게 10초 넘게 움직이는 중 — 점지도 벗어남 경고를 쉼(차 안에서 5초마다 되풀이하지 않게)
    private var chaBareum: Bool {
        guard let t = bareunSijak, Date().timeIntervalSince(bareunMajimak) < 10 else { return false }
        return Date().timeIntervalSince(t) >= 10
    }

    // 확신음(hwaksin.js 의 S)
    private struct HS {
        var gidarim = false, gidarimSu = 0
        var dolgiKkaji = Date.distantPast
        var gyeol = ""                 // "", baro, heundeul, beoseo
        var yeop: Double = 0           // 오른쪽이 +
        var segBang: Double?
        var segKijun: Double?
        var jin: Double?
        var jinSijak: Double?
        var rest: Double?
        var stepT = Date.distantPast
        var stepSu = 0
        var offSu = 0
        var offT = Date.distantPast, offMalT = Date.distantPast
        var sinho = Date()
        var wdMal = Date.distantPast
        var hwakMalT = Date.distantPast
        var gamyeon = false
        var kijun: Double?
        var malKijun: Double?
        var jumeoni = false, jumeoniMal = false
        var dallaSu = 0, majaSu = 0, heundeulSu = 0
        var dolrim: Double = 0
        var gyeolgwa: [(nal: Double, jin: Double?)] = []
        var gpsNeomSu = 0
        var pokgiMal = false
        var sijakT = Date()
    }
    private var S = HS()

    // 2.32.0 걸음 감지는 몸 센서(자봉이 점지도를 그릴 때와 같은 센서·같은 셈법). 몸 센서를 쓸 수 없는 폰만 옛 잣대로
    // 옛 잣대(웹과 같음 — 중력을 뺀 흔들림이 1.3을 넘으면 한 걸음, 0.3초 안에는 다시 세지 않음)
    private var momNaega = false        // 몸 센서를 따라 걷기가 켰는가(그만둘 때 끄려고)
    private var momSseum = false        // 걸음과 방향을 몸 센서로 받는 중
    private var dolgiDg0: Double?       // 도시라고 말씀드린 때 몸이 돈 각도의 누계
    private var dolgiWant: Double?      // 돌아야 할 쪽과 크기(오른쪽 +)
    private var bandaeMal = false
    private let umjik = CMMotionManager()
    private var moG: Double = 9.8
    private var moWi = false
    private var moT = Date.distantPast
    // 2.35.0 워치 걸음 — 폰이 4초 넘게 걸음을 못 셀 때만 워치가 센 걸음으로 이어 감(두 번 세지 않게)
    private var ponGeoreumT = Date.distantPast
    private var watchN0: Int?
    // 2.36.0 손목 가리키기 — 워치에 마지막으로 보낸 가야 할 쪽
    private var garikiBonaen: Double?
    private var garikiT = Date.distantPast

    // 2.63.0 걸음 바탕(위 머리말 ①~⑤)
    private var georeumGil = false        // 점지도 거리를 그린 이 걸음으로 셈했는가
    private var gilBopok: Double = 0      // 그린 이 보폭
    private var dwiro = false             // 돌아서서 출발 쪽으로 걷는 중
    private var dwiroMalT = Date.distantPast
    private var hdJul: [Double] = []      // 최근 여섯 걸음의 방향 차(구간 방향 기준)
    private var gpsTeulSu = 0             // 위성이 걸음 셈과 크게 어긋난 횟수
    private var jariGirokT = Date.distantPast
    /// 걸음으로 앞으로 나아가는 중(걸음 감지·방향이 되고, 점지도 위 자리를 한 번 잡은 뒤)
    private var georeumUseon: Bool {
        georeumSalanna && S.jin != nil && !firstFix && Date().timeIntervalSince(S.stepT) < 4 && !munOn && tagiJung == nil
    }

    private let RAD = Double.pi / 180
    private var bocok: Double { if let t = ttara, t.geonneun { return t.bopok }; return seolBocok }   // 2.509.0 걸으시는 동안 맞춰진 보폭
    private var seolBocok: Double { let b = Seoljeong.shared.bopok; return (b > 0.3 && b < 1.2) ? b : 0.7 }

    init() {
        WichiEngine.shared.saeWichi
            .receive(on: DispatchQueue.main)
            .sink { [weak self] w in self?.wichiBatda(w) }
            .store(in: &ssak)
    }

    // MARK: 걸어가기 — 점지도가 있으면 한 번 여쭘(이사장님 결정 나2, 점지도를 먼저 권함)

    /// 걸어가실 곳에 맞는 점지도가 있으면 여쭙고(mutgi 에 여쭐 말), 없으면 곧장 위성으로 걷는 안내(mutgi 에 nil)
    /// 2.143.0 (261126 이사장님 지시 「어디서든 안내가 시작되면 점지도가 있는지를 먼저 확인하고 없을 때만 위성」)
    ///   맞는 점지도를 모두(A·B·C급) 소개하고 고르게 함. 통신이 막혀 확인하지 못했으면 「없다」로 여기지 않고 알린 뒤,
    ///   위성으로 걷는 동안 1분마다 다시 찾아 점지도가 잡히면 곧바로 여쭘(AnnaeEngine.jeomDasiChatgi)
    private var geotdeonJung = false
    func georeoGagiBoda(_ j: Jangso, _ mutgi: @escaping (String?) -> Void) {
        // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) 가시던 길 위에서 다시 살피는 것인가
        geotdeonJung = GilGyehoek.shared.jigeum != nil || {
            guard let y = YeojeongEngine.shared.jigeum else { return false }
            if y.danggye == .dochak { return AnnaeEngine.shared.jeomSijakMok?.ireum == y.mokjeok.ireum }
            return y.danggye != .eotteoke && y.mokjeok.ireum == j.ireum
        }()
        // 2.12.6 새 목적지면 걷던 점지도와 지하철 안내를 먼저 끔 — 옛 길이 계속 말하고 새 목적지를 덮어쓰던 것(이사장님 승인 1)
        yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        let sd = sedae
        AnnaeEngine.shared.jeomKkeutMok = nil
        guard let w = WichiEngine.shared.jigeum else {
            mutgi(nil)
            AnnaeEngine.shared.georeoGagi(j, jeomHwakin: true)
            return
        }
        Girok.shared.namgi("jeom_meonjeo", ["mok": j.ireum])
        AnnaeEngine.shared.jeomGeojeolMok = nil
        Task {
            let m = await Jeomjido.matneunGilDeul(w, j)
            // 2.504.0 (261210-I107, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 지금 자리에서 바로 걸을 점지도가 없으면, 목적지까지 닿는 점지도의 시작점을 찾음
            var mj: Jeomjido.MokjeokJeom? = nil
            if m?.isEmpty ?? true { mj = await Jeomjido.mokjeokJeomGil(w, j) }
            await MainActor.run {
                guard sd == self.sedae else { return }
                if let hb = m, !hb.isEmpty {
                    YeojeongEngine.shared.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
                    mutgi(self.hubolMuleum(j, hb))
                    return
                }
                if let x = mj {
                    let eo = WichiEngine.geori(w.lat, w.lon, x.sijak.lat, x.sijak.lon)
                    Girok.shared.namgi("jeom_sijak_kkaji", ["m": Int(eo), "id": x.id])
                    if eo <= 80 {
                        // 시작점 가까이 계심 — 묻지 않고 그 점지도로
                        YeojeongEngine.shared.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
                        self.mal("\(x.mal)가 있습니다. 점지도로 안내합니다.", .annae)
                        mutgi(nil)
                        self.ieumGeotgi([JeomGugan(id: x.id, dwit: x.dwit)], mok: j)
                        return
                    }
                    // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 시작점이 멀거나 돌아가는 길이면 목적지를 바꾸지 않음
                    guard Jeomjido.deulreolManhan(w.lat, w.lon, j, x.sijak) else {
                        Girok.shared.namgi("jeom_an_deulleum", ["m": Int(eo), "id": x.id])
                        self.mal(Jeomjido.andeulleumMal(w.lat, w.lon, j, x.sijak), .annae)
                        mutgi(nil)
                        AnnaeEngine.shared.georeoGagi(j, jeomHwakin: true)
                        return
                    }
                    // 시작점까지만 위성, 시작점부터는 점지도 — 걷는 중 시작점 50미터 안에 드시면 저절로 점지도로 바꿈
                    mutgi(nil)
                    self.sijakKkaji(x.sijak, j)
                    return
                }
                if m == nil {
                    // 통신이 막혀 점지도를 확인하지 못함 — 위성으로 걷되 곧 다시 찾음
                    mutgi("통신이 원활하지 않아 점지도가 있는지 아직 확인하지 못했습니다. 우선 걸을 수 있는 길로 안내하고, 점지도를 계속 찾다가 찾으면 바로 점지도로 바꾸겠습니다.")
                    AnnaeEngine.shared.georeoGagi(j, jeomHwakin: true)
                    return
                }
                self.mal("이곳까지 가는 점지도가 없어 위성으로 안내해 드립니다.", .annae)
                mutgi(nil)
                AnnaeEngine.shared.georeoGagi(j, jeomHwakin: true)
            }
        }
    }

    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 승인 「그래. 급해」) 점지도 시작점까지 위성으로, 그곳부터 점지도로(차에서 내리신 뒤에도 씀)
    func sijakKkaji(_ sijak: Jangso, _ j: Jangso) {
        mal("점지도는 \(sijak.ireum)에서 시작합니다. 그곳까지는 점지도가 없어 위성으로 안내하고, \(sijak.ireum)부터는 점지도로 안내합니다.", .annae)
        AnnaeEngine.shared.georeoGagi(sijak, jeomHwakin: true)
        AnnaeEngine.shared.jeomKkeutMok = j
        AnnaeEngine.shared.jeomSijakMok = sijak
    }

    /// 2.143.0 위성으로 걷는 중에 점지도를 찾았을 때 — 여정은 그대로 두고 여쭘
    func wiseongJungMutgi(_ j: Jangso, _ hb: [JeomHubo]) {
        guard gil == nil, muleum == nil, !bulleoneun, !hb.isEmpty else { return }
        geotdeonJung = true
        Girok.shared.namgi("jeom_jungan_chajeum", ["su": hb.count, "cheot": hb[0].deunggeup])
        MalHagi.shared.jeomMureumAllim("점지도를 찾았습니다. 여기서부터 점지도로 안내합니다. " + hubolMuleum(j, hb))
    }

    /// 2.143.0 후보를 담고 알릴 말을 만듦
    /// 2.504.0 (261210-I107, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 점지도가 있으면 묻지 않고 점지도로만 안내 — 여럿이면 가장 높은 등급으로.
    ///   말을 마칠 즈음 저절로 걷기 시작(그사이 「둘째」처럼 고르시면 그 길로)
    private func hubolMuleum(_ j: Jangso, _ hb: [JeomHubo]) -> String {
        muleumJakeop?.cancel()
        let cheot = hb[0]
        self.muleum = JeomMuleum(mok: j, julMal: cheot.deungMal, gugan: cheot.gugan, hubo: hb, geotdeon: geotdeonJung)
        Girok.shared.namgi("jeom_hubo", ["su": hb.count, "deung": hb.map { $0.deunggeup.isEmpty ? "-" : $0.deunggeup }.joined(separator: ",")])
        let q = hb.count == 1 ? "이 길에는 \(cheot.deungMal)\(MalHagi.eun(cheot.deungMal) == "은" ? "이" : "가") 있습니다. 점지도로 안내합니다."
                              : "이 길에는 점지도가 \(hb.count)개 있어 가장 좋은 \(cheot.deungMal)\(MalHagi.ro(cheot.deungMal)) 안내합니다."
        let jk = DispatchWorkItem { [weak self] in
            guard let self = self, self.muleum != nil else { return }
            self.muleumDap(jeom: true)
        }
        self.muleumJakeop = jk
        DispatchQueue.main.asyncAfter(deadline: .now() + max(3, Double(q.count) / 6.0), execute: jk)
        return q
    }

    /// 2.143.0 여러 점지도 가운데 하나를 고름(0부터)
    func muleumGoreugi(_ i: Int) {
        guard let m = muleum else { return }
        let hb = m.hubo.isEmpty ? [JeomHubo(mal: m.julMal, gugan: m.gugan, deunggeup: "", geori: 0)] : m.hubo
        let k = max(0, min(i, hb.count - 1))
        muleumJiugi()
        Girok.shared.namgi("jeom_hubo_goreum", ["i": k, "deung": hb[k].deunggeup])
        ieumGeotgi(hb[k].gugan, mok: m.mok)
    }

    /// 2.77.0 (261015-I31, 이사장님 승인 2026-10-15 「1」) 차에서 내린 뒤 맞는 점지도가 있으면 여쭙지 않고 곧장 따라 걷기(문까지)
    func naerinDwiGeotgi(_ j: Jangso, _ g: [JeomGugan]) {
        yeojeongKkeut()
        JihacheolEngine.shared.meomchugi()
        YeojeongEngine.shared.jeonghagi(Mokjeok(ireum: j.ireum, lat: j.lat, lon: j.lon, juso: j.juso))
        ieumGeotgi(g, mok: j)
    }

    /// 여쭌 말의 대답 — 참이면 점지도, 거짓이면 위성
    func muleumDap(jeom: Bool) {
        guard let m = muleum else { return }
        muleumJiugi()
        // 2.504.0 (261210-I107, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 점지도가 있으면 위성으로 걷는 길은 고르지 않음
        if !jeom {
            Girok.shared.namgi("jeom_wiseong_an", [:])
            mal("점지도가 있는 길은 점지도로 안내합니다.", .annae)
        }
        ieumGeotgi(m.gugan, mok: m.mok)
    }

    func muleumJiugi() {
        sedae += 1
        muleumJakeop?.cancel()
        muleumJakeop = nil
        muleum = nil
    }

    // MARK: 시작과 끝

    /// 2.11.0 여러 점지도를 차례로 이어 걷기 — 구간이 하나면 그냥 따라 걷기
    func ieumGeotgi(_ g: [JeomGugan], mok: Jangso?) {
        guard let cheot = g.first else { return }
        ieum = g.count > 1 ? g : []
        ieumIdx = 0
        ieumMok = mok
        bulleoGeotgi(cheot.id, dwit: cheot.dwit, mok: mok, ieumYuji: true)
    }

    /// 점지도를 불러 따라 걷기 시작
    func bulleoGeotgi(_ id: String, dwit dw: Bool, mok: Jangso? = nil, ieumYuji: Bool = false) {
        guard GineungPan.shared.doena("jeomjido") else { return }   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 걷지 않음
        muleumJiugi()
        let sd = sedae
        bulleoneun = true
        mal(dw ? "되돌아가는 길을 불러오는 중입니다." : "길을 불러오는 중입니다.", .jeongbo)
        Task {
            let g = await Jeomjido.bulleoogi(id)
            await MainActor.run {
                guard sd == self.sedae else { return }   // 그사이 그만두셨으면 버림
                self.bulleoneun = false
                guard let g = g else {
                    // 2.12.0 이어 걷던 길을 못 불러오면 멈추지 않고 위성 안내로 이어 감
                    if ieumYuji && YeojeongEngine.shared.jigeum != nil {
                        self.ieum = []; self.ieumIdx = 0; self.ieumMok = nil
                        self.ieogaJiugi()
                        self.mal("길을 불러오지 못했습니다. 걸을 수 있는 길로 이어 안내하고, 점지도를 계속 찾겠습니다.")
                        AnnaeEngine.shared.georeoGagi(jeomHwakin: true)
                    } else {
                        self.mal("길을 불러오지 못했습니다. 통신을 확인해 주십시오.")
                    }
                    return
                }
                self.sijak(g, dwit: dw, mok: mok, ieumYuji: ieumYuji)
            }
        }
    }

    func sijak(_ g0: JeomGil, dwit dw: Bool, mok: Jangso? = nil, ieumYuji: Bool = false) {
        defer { NunGwanri.georeumTteugi("jeomjido") }   // 2.516.14 할일장 50 점지도 따라 걷기를 시작하면 카메라 눈을 뜸
        guard GineungPan.shared.doena("jeomjido") else { return }   // 2.515.0 빌드 8
        muleumJiugi()
        chaMalHam = false; bareunSijak = nil   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걷기마다 새로
        let sd = sedae
        bulleoneun = false
        geumanSok(malHam: false)
        if !ieumYuji { ieum = []; ieumIdx = 0; ieumMok = nil }
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 걷는 동안 위성을 쓰지 않음 — 점지도를 그린 분 걸음 × 보폭과 몸이 돈 각도로만 다시 그려서 따라 걸음.
        //   위성은 건물 사이·지하에서 수십 미터씩 튀어 꺾이는 곳·거리·표시 자리를 틀리게 만듦. 걸음과 각도 기록이 없는 길은 걷지 않고 솔직히 알림
        guard let gj = g0.georeumJwapyo() else {
            ieogaJiugi()
            // 2.504.0 (261210-I107, 이사장님 승인 「1」) 점지도를 말할 때 위성으로 견주지 않음 — 다시 그려 달라는 부탁을 올림
            mal("이 점지도에는 그린 분의 걸음과 몸 방향 기록이 모자라 따라 걸을 수 없습니다. 이 길을 다시 그려 달라는 부탁을 길 부탁하기에 올리겠습니다. 다른 점지도를 골라 주십시오.", .gyeonggo)
            Girok.shared.namgi("jeom_georeum_eopsseum", ["id": g0.id])
            Task { await GilButak.dasiGeurimButak(g0) }
            return
        }
        let g = dw ? gj.dwit() : gj
        let p = g.pts.filter { $0.lat != 0 && $0.lon != 0 }
        guard p.count >= 3 else { ieogaJiugi(); mal("이 길에는 점이 너무 적습니다."); return }
        pts = p
        nu = [0]
        for i in 1..<p.count { nu.append(nu[i - 1] + WichiEngine.geori(p[i - 1].lat, p[i - 1].lon, p[i].lat, p[i].lon)) }
        // 2.63.0 점지도 거리를 그린 이 걸음 × 그린 이 보폭으로(탈것 구간은 위성 거리). 걸음 자리가 거의 다 있고 위성 거리와 크게 다르지 않을 때만
        georeumGil = false; gilBopok = 0
        let stSu = p.filter { $0.st != nil }.count
        if let sb = g.stride, sb > 0.3, sb < 1.2, stSu >= p.count * 8 / 10 {
            var nu2: [Double] = [0]
            for i in 1..<p.count {
                var d = WichiEngine.geori(p[i - 1].lat, p[i - 1].lon, p[i].lat, p[i].lon)
                if p[i].m == nil && p[i - 1].m == nil, let a = p[i - 1].st, let b = p[i].st {
                    // 다음 판(자봉 5단계) 그린 이가 보폭을 세 번 쟀으면 그 구간의 걸음 빠르기에 맞는 보폭으로
                    if let bj = g.bopokJeom, let c = p[i].cad ?? p[i - 1].cad { d = abs(b - a) * JeomEngine.bopokBbareugi(bj, c, sb) } else { d = abs(b - a) * sb }
                }
                nu2.append(nu2[i - 1] + d)
            }
            let wi = nu.last ?? 0, ge = nu2.last ?? 0
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 지하철역 안 길은 위성이 수십 미터 흔들려(12-01 약수역 기록 가운데값 48미터) 위성 거리와 견주지 않고 늘 걸음으로
            if (wi > 0 && ge > wi * 0.6 && ge < wi * 1.6) || (g.yeok != nil && ge > 0) { nu = nu2; georeumGil = true; gilBopok = sb }
        }
        // 다음 판(261201) 걸음 좌표 길은 점 사이가 곧 그린 분 걸음 × 보폭 — 늘 걸음 바탕
        if g.georeumJwa == true, let sb = g.stride { georeumGil = true; gilBopok = sb }
        pyo = g.marks.compactMap { m in
            guard let la = m.lat, let lo = m.lon, la != 0 else { return nil }
            // 2.63.0 표시 자리도 그린 이의 걸음 자리로(위성 자리보다 정확)
            if georeumGil, let mst = m.st.map({ Double($0) }) {
                var bi = -1, bd = 1e9
                for (k, q) in p.enumerated() { if let s = q.st, abs(s - mst) < bd { bd = abs(s - mst); bi = k } }
                if bi >= 0 && bd <= 3 { return Pyo(p: m, i: bi) }
            }
            return Pyo(p: m, i: gakkaunJeom(la, lo))
        }
        // 2.63.0 낙상 주의 구간 만들기 — 시작(쪽)과 끝 표시를 짝지음. 거꾸로 걸을 때는 끝 표시가 먼저 옴. 끝이 없으면 그린 이 걸음 수(없으면 열 걸음)
        do {
            var ns: [Naksang] = []
            var sseun = Set<Int>()
            let srt = pyo.enumerated().sorted { $0.element.i < $1.element.i }
            let last = nu.last ?? 0
            let gb = gilBopok > 0 ? gilBopok : 0.7
            for (_, q) in srt {
                let nm = q.p.ireum
                guard nm.hasPrefix("낙상 주의 시작") else { continue }
                let jj = nm.contains("3시") ? "3시" : (nm.contains("9시") ? "9시" : "양쪽")
                let s = nu[min(q.i, nu.count - 1)]
                let cand = srt.filter { $0.element.p.ireum == "낙상 주의 끝" && !sseun.contains($0.offset) && (dw ? $0.element.i <= q.i : $0.element.i >= q.i) }
                let e = dw ? cand.last : cand.first
                var s0: Double, s1: Double
                if let e = e {
                    sseun.insert(e.offset)
                    let se = nu[min(e.element.i, nu.count - 1)]
                    s0 = min(s, se); s1 = max(s, se)
                } else {
                    let L: Double
                    if let cn = q.p.cnt, cn > 0 { L = Double(cn) * gb } else { L = q.p.dist ?? 10 * gb }
                    if !dw { s0 = s; s1 = s + L } else { s0 = s - L; s1 = s }
                }
                s0 = max(0, s0); s1 = min(last, max(s1, s0 + 1))
                ns.append(Naksang(s0: s0, s1: s1, jjok: jj))
            }
            naksang = ns
            pyo = pyo.filter { !$0.p.ireum.hasPrefix("낙상 주의") }   // 낙상 주의는 아래 naksangBoda가 따로 겹으로 살핌
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 유턴·막다른 길 둘레에서 돌아서는 것도 길대로 가는 것 — 「출발 쪽으로 가고 계십니다」 잘못된 경고를 막음
            dolgot = pyo.filter { let n = $0.p.ireum; return n == "되돌아가는 곳" || n.hasSuffix("유턴") || n == "막다른 길" }.map { nu[min($0.i, nu.count - 1)] }
        }
        // 다음 판(261201) 꺾이는 곳은 걸음 좌표(그린 분 몸이 돈 각도)에서 찾음 — 위성 자국이 아님
        kkeoks = JeomEngine.kkeokChatgi(p)
        yeokGil = g.yeok
        bangGijun = nil; bangMoeum = []; yeogiChogihwa()
        bangMalHam = false; rideTaT = nil; rideMeom = false; rideBalSu = 0
        kkeokHan = []
        // 2.114.0 고칠 곳 — 그린 이 걸음 자리(st)에 가장 가까운 점
        gochilHan = []
        gochilI = (g0.gochilSt ?? []).compactMap { st in
            p.indices.filter { p[$0].st != nil }.min(by: { abs(p[$0].st! - Double(st)) < abs(p[$1].st! - Double(st)) })
        }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것 구간을 찾고, 그 안의 꺾임은 걸음 안내에서 뺌
        tagiGugan = tagiChatgi()
        tagiHan = []
        tagiJung = nil
        if !tagiGugan.isEmpty {
            kkeoks = kkeoks.filter { k in !tagiGugan.contains { k.i > $0.i0 && k.i < $0.i1 } }
        }
        // 2.109.0 (261025-I63) 굽은 길 구간 안에서는 위성 자국으로 꺾임을 따로 말하지 않음 — 굽은 길 안내가 맡음
        let gubeunGugan: [(Int, Int)] = pyo.filter { $0.p.ireum.contains("굽은 길 시작") }.compactMap { s in
            pyo.filter { $0.p.ireum == "굽은 길 끝" && $0.i >= s.i }.min(by: { $0.i < $1.i }).map { (s.i, $0.i) }
        }
        if !gubeunGugan.isEmpty {
            kkeoks = kkeoks.filter { k in !gubeunGugan.contains { k.i >= $0.0 - 2 && k.i <= $0.1 + 2 } }
        }
        gilRaw = g0.id + (dw ? "|r" : "")
        dwit = dw
        dochakHam = false
        idx = 0; firstFix = true; me = nil; spd = 0; lastP = nil; offSu = 0; beoseoSu = 0
        dwiro = false; hdJul = []; gpsTeulSu = 0; jariGirokT = .distantPast
        jeop30 = false; jeop20 = false; cheotBang = false; dolgiMok = nil; geonneolOn = false; geonneol = nil
        geoMode = false; dwiNeolge = false; geollimJari = nil; geollimHan = []
        munOn = false; mun = nil; munList = []; munSu = 0; munIdx = 0; munDasi = false; munGakkaum = nil; munKamera = false; munGeoreumMan = false
        juwiRows = []; juwiHan = []; juwiEonje = .distantPast; juwiJari = nil; juwiCenter = nil; juwiBatT = .distantPast
        sijakT = Date()
        sijakMalHam = false
        jariTtae = Date(); wiseongTtae = Date()
        S = HS()
        gil = g
        // 여정 — 이 길의 끝을 목적지로(차를 타셔도 목적지가 이어지게, 웹 260910-9와 같음)
        // 다음 판(261201) 여정 목적지 이름표에는 길 끝의 원래 자리(걸음 좌표는 실제 자리가 아님)
        let ek: [Double]? = g.wonKkeut ?? ((p[p.count - 1].wonLat).flatMap { la in p[p.count - 1].wonLon.map { [la, $0] } })
        let doIreum = (mok?.ireum ?? "").isEmpty ? (g.to.isEmpty ? g.title : g.to) : mok!.ireum
        let yj = YeojeongEngine.shared
        if let ml = mok?.lat, let mo = mok?.lon { yj.jeonghagi(Mokjeok(ireum: doIreum, lat: ml, lon: mo, juso: mok?.juso ?? "")) }
        else if let e2 = ek, e2.count == 2 { yj.jeonghagi(Mokjeok(ireum: doIreum, lat: e2[0], lon: e2[1], juso: mok?.juso ?? "")) }
        yj.talgeotJeonghagi(.georeum, barojabeum: false)
        yj.danggyeBakkugi(.namEunGil)
        if !g0.id.hasPrefix("nae_") {
            Task { _ = await Nas.get("ttara.php", [("a", "put"), ("id", g0.id)]) }
        }
        Girok.shared.namgi("jeom_sijak", ["id": g0.id, "dwit": dw, "m": Int(nu.last ?? 0), "georeum": georeumGil, "gbo": gilBopok, "bo": bocok])
        // 안전 경고 — 끌 수 없음
        Task {
            let hwakin = await JeomEngine.hwakinDoen(g0.id)
            await MainActor.run {
                guard sd == self.sedae, self.gil != nil else { return }
                var t = self.ieumIdx > 0 ? "" : "길눈은 보조 안내입니다. 단독보행을 하실 때는 반드시 흰지팡이를 짚고, 주변 소리를 먼저 확인하십시오."   // 2.50.0 흰지팡이 강조
                // 2.114.0 (261026-I68, 이사장님 승인 2026-10-26 「1」) 점지도 등급을 끌 수 없는 말로 알림
                switch g0.deunggeup ?? "" {
                case "A": t += " 이 점지도는 A급입니다. 협회 점검을 통과한 길입니다."
                case "B": t += " 이 점지도는 B급입니다. 고칠 곳이 \(self.gochilI.count)곳 있어, 그 자리에 다가가면 미리 알려 드립니다. 그 자리에서는 더 조심하십시오."
                case "C": t += " 이 점지도는 C급입니다. 아직 그리는 중인 길이라 참고만 하시고, 주변을 더 살피며 걸으십시오."
                default: if !hwakin { t += " 이 점지도는 아직 확인 중인 길입니다. 조심해서 걸으십시오." }
                }
                // 2.503.0 (261209, 이사장님 승인 「1」) 길손이 그린 길 — 이용자가 그려 모두와 나눈 길임을 알리고 보완을 청함
                if g0.who == "길손" { t += " 시각장애인 길손님이 나눈 길입니다. 걸으시며 고칠 곳이 있으면 여기 문제 있어라고 말씀해 주십시오." }
                if !t.isEmpty { self.mal(t, .gyeonggo) }
                let s = Seoljeong.shared
                var m = self.ieum.isEmpty ? "" : "이어진 길 \(self.ieum.count)구간 가운데 \(self.ieumIdx + 1)번째 구간입니다. "
                // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 지하철역 안 길은 출발 자리 이름으로 — 「3호선 약수역 5번 출구에서 시작합니다」
                if let yg = g.yeok, !g.from.isEmpty { m += "\(self.yeokApMal(yg, g.from))에서 시작합니다. " }
                m += (dw ? "되돌아가기를 시작합니다. " : "따라 걷기를 시작합니다. ") + "모두 \(Int((self.nu.last ?? 0).rounded()))미터입니다."
                if g.yeok != nil && !self.georeumGil { m += " 이 역 안 길은 걸음 기록이 모자라 거리가 정확하지 않을 수 있습니다. 더 조심해서 걸으십시오." }
                m += s.bopokJaem ? " 걸음 수는 \(Seoljeong.bopokModeIreum(s.bopokMode)) 보폭으로 알려 드립니다." : " 보폭을 아직 재지 않으셔서 걸음 수 대신 미터로 알려 드립니다. 첫 꺾이는 곳까지는 자리가 많이 어긋날 수 있습니다. 설정의 점지도와 걸음에서 보폭 재기를 먼저 하시면 더 잘 맞습니다."   // 2.50.0
                if s.bopokJaem && self.georeumGil {   // 2.63.0 보폭 상대 비교
                    m += " 그린 분 보폭 \(Int((self.gilBopok * 100).rounded()))센티, 내 보폭 \(Int((self.seolBocok * 100).rounded()))센티로 맞춰 셉니다."
                }
                if !self.kkeoks.isEmpty { m += " 이 길에 꺾이는 자리가 \(self.kkeoks.count)곳 있습니다. 미리 알려 드리겠습니다." }
                self.sijakMalHam = true
                // 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) — 시작점이 아니어도 계신 곳 이름을 말씀하시면 그 자리부터
                if self.ieumIdx == 0, self.jogakGot().contains(where: { $0.i >= 0 }) {
                    self.mal(m + " 시작점 \(g.from.isEmpty ? "" : g.from + " ")에 계시면 그대로 걸으십시오. 다른 곳이시면 계신 갈림길이나 곳 이름을 말씀해 주십시오.")
                    self.jariMutT = Date()
                    MalHagi.shared.jeomJariMutgi()
                    return
                }
                self.mal(m)
            }
        }
        ieogaJeojang(g0.id, dw, mok)
        munJunbi()
        umjikSijak()
        sigye?.invalidate()
        tikT = Date()
        sigye = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.jikim() }
        WichiEngine.shared.sijak()
        TabGil.shared.tab = 0
        GilGil.shared.cheotHwamyeon()
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 첫 자리도 위성으로 잡지 않음 — 출발 자리에 서 계신 것으로 시작(점지도 처음)
        onMove(p[0].lat, p[0].lon, 0, nil)
        ttaraSeda(0, Seoljeong.shared.bopokJaem ? seolBocok : nil)
        if let gk = momGak() { bangGijun = (gilBang(0, 6) ?? 0) - gk }   // 길 처음 방향을 보고 계신 것으로(처음 세 걸음에서 다시 맞춤)
    }

    /// 그만 걷기
    func geuman() {
        let bulleo = bulleoneun
        sedae += 1
        bulleoneun = false
        guard gil != nil else {
            if bulleo { ieum = []; ieumIdx = 0; ieumMok = nil; ieogaJiugi(); mal("따라 걷기를 그만두었습니다.") }
            return
        }
        ieum = []; ieumIdx = 0; ieumMok = nil
        ieogaJiugi()
        if let b = hamkkeBunho { hamkkeKkeut(b); hamkkeBunho = nil }
        let dochak = dochakHam
        geumanSok(malHam: !dochak)
        YeojeongEngine.shared.kkeut()
        if dochak { mal("여정을 끝냈습니다.") }
    }

    /// 여정을 끝낼 때 — 안내 엔진이 부름
    func yeojeongKkeut() {
        muleumJiugi()
        bulleoneun = false
        ieum = []; ieumIdx = 0; ieumMok = nil
        ieogaJiugi()
        if let b = hamkkeBunho { hamkkeKkeut(b); hamkkeBunho = nil }
        if gil != nil { geumanSok(malHam: false) }
    }

    private func geumanSok(malHam: Bool) {
        TomakDeutgi.shared.meomchugi()   // 2.516.18 여섯째 과제 — 「그만」이면 자원봉사자 목소리도 그침
        let itdeon = gil != nil
        if itdeon && !dochakHam { sseumNamgigi(kkeut: false) }
        sigye?.invalidate()
        sigye = nil
        umjik.stopAccelerometerUpdates()
        MomSensor.shared.gilnunGeoreum = nil
        WatchLink.shared.geotgiAllim(false)
        watchN0 = nil
        if garikiBonaen != nil { WatchLink.shared.garikiBonae(nil); garikiBonaen = nil }
        if momNaega { MomSensor.shared.kkeugi(); momNaega = false }
        momSseum = false
        ttara = nil; ttaraGak = ""   // 2.509.0
        WichiEngine.shared.momBbareum = false
        munOn = false; mun = nil; munList = []; munSu = 0; munKamera = false; munGeoreumMan = false
        tagiJung = nil; tagiGugan = []; tagiHan = []   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09)
        yeokGil = nil   // 다음 판(261201)
        gil = nil
        dochakHam = false
        sangMal = ""
        if itdeon && malHam { mal("따라 걷기를 그만두었습니다.") }
    }

    /// 도착한 뒤 — 되돌아가기(같은 길을 거꾸로)
    func doedoragagi() {
        guard let g = gil else { return }
        let id = gilRaw.replacingOccurrences(of: "|r", with: "")
        let dw = !dwit
        // 2.12.0 이어진 길을 다 걸은 뒤에는 이어진 길 전체를 거꾸로
        if ieum.count > 1 {
            let r = ieum.reversed().map { JeomGugan(id: $0.id, dwit: !$0.dwit) }
            ieumGeotgi(Array(r), mok: nil)
            return
        }
        ieum = []; ieumIdx = 0; ieumMok = nil
        if id.hasPrefix("nae_"), let n = NaeGil.shared.chatgi(id) { sijak(n, dwit: dw); return }
        _ = g
        bulleoGeotgi(id, dwit: dw)
    }

    // MARK: 단추·이어폰·워치·말로 하기

    /// 지금 어디입니까
    func jigeumEodi() {
        guard gil != nil else { return }
        guard me != nil else { mal("지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오."); return }
        if gil?.georeumJwa == true { mal(jogakJariMal() + "남은 거리는 \(georiMal(namEun))입니다. 걸음과 몸 방향으로 셈하고 있습니다."); return }   // 다음 판(261201)
        mal("남은 거리는 \(georiMal(namEun))입니다. 위치 오차는 약 \(max(1, Int(acc.rounded())))미터입니다." + (geoMode ? " 지금은 걸음으로 이어 셈하고 있습니다." : ""))
    }

    /// 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 모두 몇 미터 가운데 몇 미터 자리인지
    private func jogakJariMal() -> String {
        guard let last = nu.last, let j = S.jin else { return "" }
        return "모두 \(Int(last.rounded()))미터 가운데 \(Int(j.rounded()))미터\(jariHeurim ? "쯤" : "") 자리입니다. "
    }

    /// 다음에 무엇이 있습니까
    func daeumMuot() {
        mal(daeumMuotMal())
    }

    func daeumMuotMal() -> String {
        guard gil != nil else { return "" }
        guard me != nil else { return "지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오." }
        var near: Pyo?
        var nd = 1e9
        for p in pyo where p.i >= idx {
            let d = ap(idx, p.i)
            if d < nd { nd = d; near = p }
        }
        var kk: (Double, Kkeok)?
        for k in kkeoks where k.i > idx {
            let d = ap(idx, k.i)
            if kk == nil || d < kk!.0 { kk = (d, k) }
        }
        if let k = kk, k.0 < nd {
            return "다음은 꺾이는 곳이고, \(georeum(k.0)) 앞에서 \(sigyeGak(k.1.d))으로 꺾습니다."
        }
        guard let n = near else {
            if pyo.isEmpty && kkoksEopseum { return "이 길에는 표시가 없습니다. 목적지까지 남은 거리 \(georiMal(namEun))입니다." }
            return "앞에는 더 표시가 없습니다. 목적지까지 곧장 가시면 됩니다. 남은 거리 \(georiMal(namEun))입니다."
        }
        let nm = n.p.ireum
        let extra = (n.p.cnt ?? 0) > 0 && nm.contains("계단") ? " \(n.p.cnt!)칸입니다." : ""
        return "다음은 \(nm)이고, " + (nd < 3 ? "바로 앞입니다." : "\(georeum(nd)) 앞입니다.") + extra
    }

    private var kkoksEopseum: Bool { kkeoks.isEmpty }

    var namEun: Double { (nu.last ?? 0) - (nu.isEmpty ? 0 : nu[min(idx, nu.count - 1)]) }

    // MARK: 자리 받기

    /// 2.143.0 점지도 끝 30미터 안에서 위성 문 안내로 넘어갈까 — 이사장님 지시로 넘어가지 않음
    static let munWiseong = false

    private func wichiBatda(_ w: Wichi) {
        guard gil != nil, !dochakHam else { return }
        if w.georeumChu { return }   // 위치 엔진이 곧게 이어 셈한 자리는 쓰지 않고, 점지도 위로 걸음을 셈(아래 jikim)
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걷는 빠르기보다 빠른가(시속 15킬로미터 넘게, 위성 오차 30미터 안)
        if w.ochae <= 30 && w.sokdo * 3.6 > 15 {
            if bareunSijak == nil { bareunSijak = Date() }
            bareunMajimak = Date()
        } else {
            bareunSijak = nil
        }
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」 「걷는 데 위성이 관계되는 순간 휴지통」) 걸음 좌표 길에서는 위성을 걷는 안내에 한 번도 쓰지 않음.
        //   첫 자리도 위성으로 잡지 않고(출발 자리에서 시작), 지상 갈림길 알림도 하지 않음. 점지도 안의 탈것(지하철·버스)을 타고 가는 동안만 내릴 곳을 알려고 씀
        if gil?.georeumJwa == true {
            guard let tj = tagiJung else { return }
            let d = WichiEngine.geori(w.lat, w.lon, tj.lat, tj.lon)
            if d <= 30 && w.ochae <= 30 { tagiKkeut() } else { sangMal = "\(tj.kind) 타고 가는 중. 내리실 곳까지 약 \(tagiGeori(d))." }
            return
        }
        if geoMode && w.ochae > 25 { return }   // 걸음으로 가는 동안 흐린 위성은 받지 않음
        // 2.143.0 (261126 이사장님 지시 「점지도를 한 번 따라가기 시작하면 그때부터는 위성과는 이별」) 첫 자리를 잡은 뒤에는 위성을 쓰지 않음 —
        //   위성으로 자리를 바로잡지 않고, 위성으로 사거리를 알리지 않고, 걸음 감지가 흔들려도 위성으로 넘어가지 않음.
        //   점지도 안의 탈것 구간(버스 등)을 타고 가는 동안만 내릴 곳을 알려고 위성을 씀
        if !firstFix && tagiJung == nil { return }
        // 2.63.0 걸음으로 나아가는 동안 위성은 바로잡기만 — 앞뒤로 10미터(오차의 1.5배) 넘게, 또는 옆으로 10미터(오차의 2배) 넘게
        //   어긋남이 네 번 거듭될 때만 위성 자리로 옮김. 그 밖의 몇 미터 흔들림은 쓰지 않음(벗어남 잔소리의 원인이었음)
        if georeumUseon, let j = S.jin {
            if w.ochae <= 25 { wiseongTtae = Date() }
            let an = anchigi(w.lat, w.lon)
            if w.ochae <= 12, let s = an.s, abs(s - j) > max(10, w.ochae * 1.5) || an.d > max(10, w.ochae * 2) {
                gpsTeulSu += 1
            } else {
                gpsTeulSu = 0
            }
            guard gpsTeulSu >= 4 else {
                if !munOn && tagiJung == nil { AnnaeEngine.shared.neagoriBakkeseo(w) }   // 지상 갈림길 알림은 그대로(이사장님 「도움이 됐다」)
                return
            }
            gpsTeulSu = 0
            Girok.shared.namgi("jeom_wiseong_barojapgi", ["jin": Int(j), "s": Int(an.s ?? -1), "d": Int(an.d), "acc": Int(w.ochae)])
            dwiNeolge = true
        }
        if w.ochae <= 25 { wiseongTtae = Date() }
        if geoMode { dwiNeolge = true }   // 걸음으로 가다 위성이 돌아온 첫 자리 — 뒤로도 넓게 찾음
        geoMode = false
        let hd: Double? = (w.banghyang >= 0 && w.sokdo > 0.3) ? w.banghyang : nil
        onMove(w.lat, w.lon, w.ochae, hd)
        // 2.11.1 사거리·갈림길 알림 — 문까지 가는 동안은 쉼
        if gil != nil && !dochakHam && !munOn && tagiJung == nil { AnnaeEngine.shared.neagoriBakkeseo(w) }   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것 구간에서는 쉼
    }

    private func onMove(_ la: Double, _ lo: Double, _ ac: Double, _ course: Double?) {
        guard gil != nil else { return }
        let now = Date()
        me = (la, lo)
        acc = ac
        jariTtae = now
        if let l = lastP {
            let dt = now.timeIntervalSince(l.2)
            if dt > 0.7 {
                let v = WichiEngine.geori(l.0, l.1, la, lo) / dt
                if v >= 0.2 && v <= 2.5 { spd = spd > 0 ? spd * 0.7 + v * 0.3 : v }
                lastP = (la, lo, now)
            }
        } else {
            lastP = (la, lo, now)
        }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것을 타고 가는 동안 — 내리실 곳 30미터 안에 오시면 다시 걸음 안내, 그 전에는 아무 걸음 안내도 하지 않음
        if tagiJung != nil && gil?.georeumJwa == true { return }   // 다음 판(261201) 걸음 좌표 길 — 타고 가는 동안은 걸음 안내 쉼(내릴 곳은 wichiBatda 가 위성으로)
        if let t = tagiJung {
            let d = WichiEngine.geori(la, lo, t.lat, t.lon)
            if d <= 30 && ac <= 30 {
                tagiKkeut()
            } else {
                sangMal = "\(t.kind) 타고 가는 중. 내리실 곳까지 약 \(tagiGeori(d))."
                return
            }
        }
        // 길 위에서 가장 가까운 점(처음에는 길 전체에서, 그 뒤로는 앞쪽만)
        var best = idx, bestD = 1e9
        let jeon = idx
        let k0 = firstFix ? 0 : max(0, idx - (dwiNeolge || dwiro ? 40 : 3))
        let k1 = firstFix ? pts.count : min(pts.count, idx + 40)
        for k in k0..<k1 {
            let d = WichiEngine.geori(la, lo, pts[k].lat, pts[k].lon)
            if d < bestD { bestD = d; best = k }
        }
        dwiNeolge = false
        if firstFix {
            // 되돌아오는 길(시작과 끝이 붙은 길)에서 처음 자리를 끝으로 잡지 않게 — 비슷하게 가까우면 앞쪽 점
            for k in 0..<pts.count where WichiEngine.geori(la, lo, pts[k].lat, pts[k].lon) <= bestD + 5 { best = k; break }
        } else if ac > 15 && best > jeon + 15 {
            best = jeon + 15   // 흐린 위성이 크게 뛰면 한 번에 멀리 건너뛰지 않음(건널목·꺾임 알림을 놓치지 않게)
        }
        idx = best
        if firstFix {
            firstFix = false
            for i in pyo.indices where pyo[i].i < idx { pyo[i].said = true; pyo[i].near = true; pyo[i].said30 = true }
            // 2.124.0 (261102 이사장님 「1」 1번) 제기동 센터 앞에서 시작하자 끝자리의 턱·계단·문 안내 열두 마디가 1초 안에 쏟아졌음
            //   — 끝 10미터 안에서 시작하면 길 위 표시는 말하지 않고 문까지 안내로 넘김.
            //   그 밖에도 첫 자리에서 바로 닿는 표시(7.7미터 안)가 여럿이면 가장 가까운 하나만 남김
            if namEun <= 10 {
                for i in pyo.indices { pyo[i].said = true; pyo[i].near = true; pyo[i].said30 = true }
                Girok.shared.namgi("jeom_kkeut_sijak", ["m": Int(namEun.rounded())])
            } else {
                let gakkaun = pyo.indices.filter { pyo[$0].i >= idx && ap(idx, pyo[$0].i) <= 7.7 }.sorted { pyo[$0].i < pyo[$1].i }
                for i in gakkaun.dropFirst() { pyo[i].said = true; pyo[i].near = true; pyo[i].said30 = true }
            }
        }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 타는 곳에 닿으면(3미터 안이거나 지나쳤으면) 탈것 구간으로
        if let t = tagiGugan.first(where: { !tagiHan.contains($0.i0) && idx < $0.i1 && (idx >= $0.i0 || ap(idx, $0.i0) <= 3) }) {
            tagiSijak(t)
            return
        }
        hamkkeBonaegi()
        let rest = namEun
        sangMal = gil?.georeumJwa == true ? "남은 거리 \(Int(rest.rounded()))미터." : "남은 거리 \(Int(rest.rounded()))미터, 위치 오차 약 \(Int(ac.rounded()))미터."
        hwaksinGil(geori: bestD, ac: ac, rest: rest)
        bangHwagin()
        // 도착 접근 안내 — 30미터쯤 한 번, 20미터 안에서 한 번, 그 뒤 2.5초마다 남은 거리와 시 방향
        let e = pts[pts.count - 1]
        let kkeutMal = jungganGugan ? "이 구간 끝" : "목적지"
        if rest >= 5 && rest < 32 && mun == nil {
            if rest > 20 {
                if !jeop30 { jeop30 = true; mal("\(kkeutMal)까지 \(Int(rest.rounded()))미터입니다.") }
            } else if !jeop20 {
                jeop20 = true; jeopT = now
                mal("\(kkeutMal) \(Int(rest.rounded()))미터 앞\(siMal(e.lat, e.lon))입니다.")
            } else if now.timeIntervalSince(jeopT) > (ttara == nil ? 2.5 : 10) && now.timeIntervalSince(S.stepT) < 4 {   // 2.509.0 되풀이를 줄임
                jeopT = now
                mal("남은 거리 \(georiMal(rest))\(siMal(e.lat, e.lon))입니다.")
            }
        }
        // 2.11.0 문까지 — 길 끝 50미터 안에서 문을 다시 찾고, 30미터 안에서 문으로 이끌고, 문 5미터 안에서 도착
        if rest < 50 && !munDasi && !munOn { munDasi = true; munJunbi() }
        if let MU = mun {
            let dm = WichiEngine.geori(la, lo, MU.lat, MU.lon)
            // 2.143.0 점지도를 따라 걷는 동안에는 끝에서 위성 문 안내로 넘어가지 않음(위성과 이별) — 점지도 끝이 곧 도착
            if JeomEngine.munWiseong && !munOn && rest < 30 {
                munOn = true; munT = now; munSijakT = now; munGakkaum = dm
                munMalGeoreum = S.stepSu; munOchaMal = false   // 2.137.0
                S.gyeol = ""; S.yeop = 0
                // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 문 생김새를 문에 닿기 전에 미리 말씀드림(찾을 것을 알고 가시게)
                mal("문까지 이어 안내합니다. 여기서부터 위성 안내입니다. " + munMal(MU)
                    + (MU.saengMal.isEmpty ? "" : " 찾으실 문은 \(MU.saengMal)입니다.")
                    + (munList.count > 1 ? " 문이 \(munList.count)곳 있습니다." : ""))
                return
            }
            if munOn {
                // 2.15.0 문 10미터 안 — 카메라 문 찾기를 저절로(2.16.0 모든 폰). 위성 안내는 그대로 이어 감
                if dm < 10 && !munKamera {
                    munKamera = true
                    // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21) 라이다가 없는 폰(아이폰 12 같은)은 카메라로 문 모양을 거의 못 찾음(10-12~21 일곱 번에 여섯 번 못 찾음) —
                    //   찍어 두신 문 글자가 있을 때만 카메라로 글자를 맞춰 보고, 없으면 카메라를 켜지 않고 걸음 수 안내를 촘촘히
                    if MunChatgi.gigiGaneung && (MunChatgi.lidar || !MU.geul.isEmpty) {
                        if !MU.geul.isEmpty { MunChatgi.shared.gidae = (MU.ireum, MU.geul) }   // 찍어 두신 문의 글자로 맞는 문인지 가림
                        MunChatgi.shared.kyeogi("munkkaji")
                    } else {
                        munGeoreumMan = true
                        Girok.shared.namgi("mun_georeum_annae", ["lidar": MunChatgi.lidar, "geul": !MU.geul.isEmpty])
                        mal("여기서부터는 걸음 수로 문까지 안내합니다. " + munMal(MU))
                    }
                }
                if let g = munGakkaum {
                    if g - dm >= 1.5 { munGakkaum = dm; eum(.hwaksin) } else if dm > g + 3 { munGakkaum = dm }
                }
                if dm < max(5, min(acc, 10)) && georeoBoatda {
                    // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」) 위성 오차 안이어도 문이 3미터 넘게 남았으면 「문 앞」이라 하지 않고 「문 가까이」로
                    var t = (dm >= 3 ? "문까지 \(georeum(dm)) 남았습니다. " : "문 앞입니다. ") + munMal(MU)
                    if !MU.saengMal.isEmpty { t += " 문은 \(MU.saengMal)입니다." }
                    dochak(munAp: t)
                    return
                }
                // 2.137.0 (261125, 이사장님 「다시 살펴 봐」 — 11-25 9시 18분 사무실 앞 1분 반 동안 서 계신데 문 방향이 11시·5시·8시·2시로 뒤집히며 5초마다 되풀이)
                //   위성 오차가 15미터를 넘으면 문 방향을 말하지 않고 한 번만 알림. 서 계시는 동안(새 걸음 3걸음 미만)은 같은 말을 되풀이하지 않음
                if acc > 15 {
                    if !munOchaMal { munOchaMal = true; mal("위치 오차가 커서 문 방향을 정확히 알려 드릴 수 없습니다. 흰지팡이로 주변을 확인하십시오.") }
                } else if now.timeIntervalSince(munT) > 2.5 && !MunChatgi.shared.munBoim && S.stepSu - munMalGeoreum >= 3 {   // 2.15.0 카메라가 문을 보고 있으면 카메라 말에 맡김
                    munT = now; munMalGeoreum = S.stepSu; munOchaMal = false
                    mal(munMal(MU))
                }
                return
            }
        }
        // 2.11.1 지나는 곳 안내 — 목적지 20미터 안에서는 문 찾기에 집중하도록 쉼
        // 다음 판(261201) 걸음 좌표 길에서는 위성 자리로 찾는 둘레 알림(지나는 곳·지도 알림·막힌 곳)을 하지 않음 — 걸음 좌표는 실제 땅 위 자리가 아님
        if gil?.georeumJwa != true {
            if rest >= 20 { juwiMalhagi(la, lo) }
            JidoGeot.shared.wichi(la, lo, bang: jigeumHead)   // 2.123.0 걸을 때 지도 알림(시험 중)
            geollimSalpigi(la, lo)
        }
        kkeokBoda(la, lo)
        gochilBoda()   // 2.114.0
        // 길에서 크게 벗어남 — 말은 확신음 쪽이 맡고, 여기서는 걸린 자리로 남김
        if bestD > max(12, ac * 1.5) {
            offSu += 1
            if offSu >= 2 { makhimNamgigi(la, lo, bestD) }
            return
        }
        offSu = 0
        if rest < (ttara == nil ? 5 : 10) && georeoBoatda && (ttara?.dochak ?? true) { dochak(); return }   // 2.103.0 (261021-I57, 이사장님 승인 2026-10-21 「그래」)
        pyoBoda()
        // 건널목 끝 표시가 없는 점지도 — 건널목 길이만큼 지나면 다 건넜다고
        if let gn = geonneol, ap(gn.i, idx) >= gn.len + 2 {
            geonneol = nil; geonneolOn = false; S.gidarim = false
            mal("다 건넜습니다. " + daeumMalGil())
        }
    }

    // MARK: 1초마다 지킴

    private func jikim() {
        guard gil != nil, !dochakHam else { return }
        let now = Date()
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것을 타고 가는 동안은 끊김·제자리·벗어남 말을 하지 않음
        if tagiJung != nil { tikT = now; return }
        // 폰이 멈췄다 깨어나 시계가 10초 넘게 건너뛰면 — 안내가 끊겼던 것(끌 수 없음)
        if now.timeIntervalSince(tikT) > 10 && now.timeIntervalSince(kkeunMalT) >= 10 {
            kkeunMalT = now
            mal("안내가 끊겼습니다. 멈추고 주변을 확인하십시오.", .gyeonggo)
            Girok.shared.namgi("jeom_kkeunkim", [:])
        }
        tikT = now
        garikiAllim(now)
        // 2.515.0 (이사장님 12-22 14시 20분) 점지도를 따라 걷는 동안 3초에 한 번 — 바르게 가면 고른 비프, 9시 쪽으로 비켜나면 띵띵, 3시 쪽이면 땡땡
        if let bj = baro, ttara?.geonneun == true, now.timeIntervalSince(S.stepT) < 2.5, !munOn, tagiJung == nil, now.timeIntervalSince(baroSoriT) >= 3 {
            baroSoriT = now
            eum(bj.jjok < 0 ? .ttingTting : (bj.jjok > 0 ? .ttaengTtaeng : .jeomOk))
        }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 시속 15킬로미터 넘게 10초 넘게 움직이는 중(차를 타신 듯)에는 벗어남·확인 어려움 경고를 되풀이하지 않음
        if chaBareum { return }
        // 위성이 6초 넘게 끊기면 걸음으로 점지도 위를 나아감(georeum_iego.js)
        jariGirok(now)
        // 2.509.0 (261219) 도착하셨는데 안내가 저녁까지 이어지던 일 — 10분 넘게 걷지 않으시면 스스로 마침
        if now.timeIntervalSince(max(S.stepT, sijakT)) > 600 {
            mal("10분 넘게 걷지 않으셔서 따라 걷기를 마칩니다.")
            Girok.shared.namgi("jeom_swim_machim", ["jin": Int(S.jin ?? -1)])
            geumanSok(malHam: false)
            YeojeongEngine.shared.kkeut()
            return
        }
        naksangBoda(now)
        if dwiro && now.timeIntervalSince(dwiroMalT) >= 15 && now.timeIntervalSince(malT) >= 4 {   // 2.63.0 돌아서 걷는 동안 15초마다
            dwiroMalT = now
            mal(JeomMalGilyi.gap < 2 ? "목적지는 6시." : "출발 쪽으로 가고 계십니다. 목적지까지 \(georeum(max(0, (nu.last ?? 0) - (S.jin ?? 0))))입니다.", .gyeonggo, jjalbeun: true)
        }
        //   다음 판(261201) 걸음 좌표 길은 위성이 늘 없으므로, 몸 방향을 쓸 수 없을 때(자이로 없음)만 이 셈으로 나아감(두 번 셈하지 않게)
        if now.timeIntervalSince(wiseongTtae) > 6 && S.stepSu > 0 && !georeumUseon && (gil?.georeumJwa != true || nachimban == nil) {   // 2.63.0 걸음으로 나아가는 중이면 여기서 또 셈하지 않음
            if !geoMode {
                geoMode = true
                geoSu = S.stepSu
                geoS = S.jin ?? (nu.isEmpty ? 0 : nu[min(idx, nu.count - 1)])
                geoS0 = geoS
                geoAcc0 = max(3, acc)
            } else if S.stepSu > geoSu {
                geoS += Double(S.stepSu - geoSu) * bocok
                geoSu = S.stepSu
                let q = jeomAt(geoS)
                onMove(q.0, q.1, geoAcc0 + (geoS - geoS0) * 0.1, nil)   // 걸을수록 오차가 커짐
            }
        }
        // 2.12.0 문을 90초 넘게 찾으면 — 끝없이 말하지 않고 마침
        if munOn, let MU = mun, now.timeIntervalSince(munSijakT) > 90 {
            dochak(munAp: "문을 찾는 시간이 길어져 안내를 마칩니다. " + munMal(MU))
            return
        }
        // 점지도를 확신할 수 없는 동안(폰 방향이 들쭉날쭉) 5초마다
        if S.jumeoni && !munOn && !S.pokgiMal && now.timeIntervalSince(S.hwakMalT) >= 5 {
            S.hwakMalT = now
            mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오.", .gyeonggo)
        }
        // 2.143.0 위성을 쓰지 않으므로 자리는 걸음으로만 옴 — 서 계실 때는 이 말을 하지 않고, 걸으시는데 자리가 오지 않을 때만
        if now.timeIntervalSince(jariTtae) > 5 && !georeumSalanna && now.timeIntervalSince(S.stepT) < 5 {
            if now.timeIntervalSince(S.wdMal) >= 5 {
                S.wdMal = now; S.sinho = now
                mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오.", .gyeonggo)
            }
            return
        }
        if S.gyeol == "beoseo" {
            if now.timeIntervalSince(S.offT) >= 2.5 { S.offT = now; eum(.beoseo); S.sinho = now }
            if now.timeIntervalSince(S.offMalT) >= (georeumSalanna ? 5 : 15) { S.offMalT = now; beoseoMal(cheot: false) }   // 2.63.0 위성으로만 잴 때는 15초마다
            return
        }
        if S.gidarim { return }
        if now < S.dolgiKkaji { return }
        if now.timeIntervalSince(malT) < 5 { S.sinho = max(S.sinho, malT); return }
        // 2.137.0 문을 찾는 동안에는 「제자리에 계십니다」를 5초마다 되풀이하지 않음(문 안내가 맡음)
        if munOn { return }
        // 2.143.0 (261126 「쉼 없이 떠들어」) 서 계실 때 「제자리에 계십니다」는 15초에 한 번, 걸으실 때 「안내 중입니다」는 그대로 5초
        let swimGan: Double = S.gamyeon ? 5 : 15
        if now.timeIntervalSince(S.sinho) >= swimGan && now.timeIntervalSince(S.wdMal) >= swimGan {
            S.wdMal = now; S.sinho = now
            let t = S.rest.map { "남은 거리 \(georiMal($0))." } ?? sangMal
            mal((S.gamyeon ? "안내 중입니다. " : "제자리에 계십니다. ") + t, .jeongbo)
            S.gamyeon = false
        }
    }

    // MARK: 걸음

    private func umjikSijak() {
        WatchLink.shared.geotgiAllim(true)   // 2.35.0 워치도 깨어 걸음을 셈
        // 2.32.0 몸 센서 — 1초에 50번, 발이 땅에 닿을 때마다 한 걸음, 자이로로 돈 각도
        if CMMotionManager().isDeviceMotionAvailable {
            let ms = MomSensor.shared
            ms.nachimbanNeogi(WichiEngine.shared.nachimban)
            if !ms.dollyeo { ms.kyeogi(); momNaega = true }
            momSseum = true
            WichiEngine.shared.momBbareum = true
            ms.gilnunGeoreum = { [weak self] in
                guard let self = self else { return }
                WichiEngine.shared.momGeoreumNal()
                self.ponGeoreumT = Date()
                if self.S.gidarim { self.S.gidarimSu += 1; if self.S.gidarimSu >= 3 { self.S.gidarim = false } }
                self.georeum()
            }
            Girok.shared.namgi("jeom_momsensor", ["on": true])
            return
        }
        guard umjik.isAccelerometerAvailable else { return }
        umjik.accelerometerUpdateInterval = 1.0 / 50
        moG = 9.8; moWi = false
        umjik.startAccelerometerUpdates(to: .main) { [weak self] d, _ in
            guard let self = self, let a = d?.acceleration else { return }
            let m = sqrt(a.x * a.x + a.y * a.y + a.z * a.z) * 9.81
            self.moG = self.moG * 0.95 + m * 0.05
            let df = m - self.moG
            let now = Date()
            if !self.moWi && df > 1.3 && now.timeIntervalSince(self.moT) > 0.3 {
                self.moWi = true
                self.moT = now
                self.ponGeoreumT = now
                if self.S.gidarim { self.S.gidarimSu += 1; if self.S.gidarimSu >= 3 { self.S.gidarim = false } }
                self.georeum()
            } else if self.moWi && df < 0.3 {
                self.moWi = false
            }
        }
    }

    /// 2.36.0 (빌드 261002-4, 대표님 승인) 손목 가리키기 — 가야 할 쪽(돌아야 할 때는 돌 쪽, 아니면 앞 6미터)을 워치에
    ///   5도 넘게 바뀌거나 10초가 지나면 다시 보냄
    private func garikiAllim(_ now: Date) {
        guard let b = dolgiMok?.bang ?? gilBang(idx, 6) else { return }
        if let o = garikiBonaen, abs(chai(b, o)) < 5, now.timeIntervalSince(garikiT) < 10 { return }
        garikiBonaen = b; garikiT = now
        WatchLink.shared.garikiBonae(b)
    }

    /// 2.36.0 가리키기 방향 맞추기 — 지금 몸이 향한 방향(따라 걷는 중일 때만)
    var momBang: Double? { gil != nil ? jigeumHead : nil }

    /// 2.35.0 (빌드 261002-3, 대표님 승인) 워치가 팔 흔들림으로 센 걸음 누계
    func watchGeoreum(_ n: Int) {
        guard gil != nil else { watchN0 = nil; return }
        defer { watchN0 = n }
        guard let n0 = watchN0, n > n0 else { return }
        guard Date().timeIntervalSince(ponGeoreumT) > 4 else { return }
        for _ in 0..<min(n - n0, 10) {
            if S.gidarim { S.gidarimSu += 1; if S.gidarimSu >= 3 { S.gidarim = false } }
            georeum()
        }
        Girok.shared.namgi("jeom_watch_georeum", ["n": n - n0])
    }

    /// 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 걸음 좌표 길에서 걷는 분 몸 각도(자이로 누계)를 걸음 좌표 방향으로 바꾸는 값.
    /// 출발 자리에서 길 처음 방향을 보고 계신 것으로 먼저 잡고, 처음 세 걸음을 걸으신 방향으로 다시 맞춤
    private var bangGijun: Double?
    private var bangMoeum: [Double] = []
    private func momGak() -> Double? { (momSseum && MomSensor.shared.dollyeo) ? MomSensor.shared.nujeokDol : nil }

    private var nachimban: Double? {
        // 다음 판(261201) 걸음 좌표 길 — 땅 위 방위(나침반)가 아니라 몸이 돈 각도만 씀. 자이로가 없으면 방향을 모른다고 봄
        if gil?.georeumJwa == true {
            guard let gk = momGak(), let b = bangGijun else { return nil }
            return ((gk + b).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        }
        // 2.32.0 몸 센서를 쓰는 동안은 자이로 합성 방향 — 쇠붙이·건물 옆에서 나침반이 흔들려도 틀어지지 않음
        if momSseum, MomSensor.shared.dollyeo, let h = MomSensor.shared.hapseong { return h }
        let n = WichiEngine.shared.nachimban
        return n >= 0 ? n : nil
    }

    private var georeumSalanna: Bool {
        Date().timeIntervalSince(S.stepT) < 120 && nachimban != nil && !S.jumeoni
    }

    // MARK: 2.509.0 점지도 따라가기 새 셈 (261219, 12-19 제기동 첫 점검 뒤 이사장님 승인 21시 23분) — 안드로이드와 똑같이 고칠 것
    private var ttara: JeomTtara?
    private var baro: JeomBarojapgi?   // 2.515.0 (261222 이사장님) 점지도 바로잡기 — 걷던 방향 기준으로 되돌아올 길을 짧게
    private var baroSoriT = Date.distantPast
    private var ttaraGak = ""   // 걸음마다의 몸 각도(다음 점검 때 그대로 다시 돌려 볼 수 있게 기록에 남김)

    /// 걸음 좌표 길에서 s 미터 자리부터 새 셈을 세움
    private func ttaraSeda(_ s: Double, _ bo: Double?) {
        ttara = nil; baro = nil; ttaraGak = ""
        guard gil?.georeumJwa == true, pts.count >= 3, nu.count == pts.count, momGak() != nil else { return }
        let la0 = pts[0].lat, lo0 = pts[0].lon, c = cos(la0 * RAD)
        var xs: [Double] = [], ys: [Double] = []
        for q in pts { xs.append((q.lon - lo0) * 111320.0 * c); ys.append((q.lat - la0) * 111320.0) }
        let bp = JeomTtara.bangPyo(nu: nu, x: xs, y: ys)
        guard bp.count >= 10 else { return }
        ttara = JeomTtara(bang: bp, jaenBopok: bo, sijak: s)
        baro = JeomBarojapgi(bang: bp)
    }

    private func ttaraGeorum(_ t: JeomTtara, _ gk: Double, _ now: Date) {
        let jt = MomSensor.shared.jaseT
        let jase = jt > 0 && ProcessInfo.processInfo.systemUptime - jt < 2.5
        t.georeum(gk, jase: jase)
        // 2.515.0 점지도 바로잡기 — 틀린 경고를 막아 두었던 것을 되돌려, 확실한 것만 짧게(이사장님 12-22 14시 13분)
        baro?.gilyi = JeomMalGilyi.gap
        if let bm = baro?.georeum(gk, jase: jase, jari: t.jari, pok: t.pok, dwiro: t.dwiro, bopok: t.bopok, geonneun: t.geonneun, now: now.timeIntervalSince1970 * 1000) {
            mal(bm, .gyeonggo, jjalbeun: true)
            Girok.shared.namgi("jeom_barojapgi", ["m": String(bm.prefix(40)), "jin": Int(t.jari), "pok": Int(t.pok)])
        }
        // 2.515.0 빌드 5 메타 안경을 쓰셨으면 안경 머리 방향도 함께 남김(「폰각/머리각」) — 실제 걸음으로 둘을 견주어 점지도 걷기에 쓸 방법을 정함
        var meori = ""
        #if META_ANGYEONG
        if let m = MetaNun.meoriGori.jigeum { meori = "/\(Int(m))" }
        #endif
        if ttaraGak.utf8.count < (meori.isEmpty ? 600 : 1200) { ttaraGak += "\(Int(gk))" + meori + (jase ? "! " : " ") }
        bangGijun = -t.eogeut
        S.yeop = 0; S.jumeoni = false; S.dolrim = 0; S.gyeol = "baro"; S.gamyeon = true; S.sinho = now
        guard t.geonneun else { return }   // 출발 자리에서 서성이시는 동안
        let jeon = S.jin ?? 0, jeonI = idx
        if t.dwiro != dwiro {
            dwiro = t.dwiro; dwiroMalT = now
            if now.timeIntervalSince1970 * 1000 < (baro?.dwiroSwimKkaji ?? 0) {   // 지나친 꺾는 곳으로 돌아가시는 동안은 「돌아서셨습니다」를 하지 않음
                Girok.shared.namgi("jeom_dwiro", ["on": dwiro, "jin": Int(t.jari), "swim": true])
            } else {
                let rest = max(0, (nu.last ?? 0) - t.jari)
                if dwiro { mal(JeomMalGilyi.gap < 2 ? "돌아서셨습니다. 목적지는 6시." : "돌아서셨습니다. 지금은 출발 쪽으로 가고 계십니다. 목적지까지 \(self.georeum(rest))입니다.") }
                else { mal(JeomMalGilyi.gap < 2 ? "다시 목적지 쪽입니다." : "다시 목적지 쪽으로 걸으십니다. 목적지까지 \(self.georeum(rest))입니다.") }
                Girok.shared.namgi("jeom_dwiro", ["on": dwiro, "jin": Int(t.jari)])
            }
        }
        var nj = t.jari
        if !dwiro && nj < jeon && jeon - nj < 8 { nj = jeon }   // 조금 뒤로 고쳐지는 것은 그 자리에서 기다림(앞뒤로 오가며 말하지 않게)
        if dwiro && nj > jeon && nj - jeon < 8 { nj = jeon }
        var k = 0
        while k < nu.count - 1 && nu[k + 1] <= nj { k += 1 }
        let dwiro10 = !dwiro && jeon - nj >= 8
        if dwiro10 {   // 뒤로 옮겼으면 앞의 표시를 다시 알림
            for i in pyo.indices where pyo[i].i > k && pyo[i].i <= jeonI + 8 { pyo[i].said = false; pyo[i].near = false; pyo[i].said30 = false }
        }
        for q in kkeoks {   // 몸이 이미 돌아 지나오신 꺾임에서 「지금 도십시오」를 하지 않음
            for c in ["a", "b", "c"] { if q.i < k { kkeokHan.insert("k\(q.i)\(c)") } else if dwiro10 && q.i > k { kkeokHan.remove("k\(q.i)\(c)") } }
        }
        if abs(nj - jeon) >= 8 {
            S.kijun = nil; S.malKijun = nil
            Girok.shared.namgi("jeom_ttara_olmgim", ["jeon": Int(jeon), "s": Int(nj), "pok": Int(t.pok)])
        }
        idx = k; S.jin = nj; dwiNeolge = true
        let q = jeomAt(nj)
        onMove(q.0, q.1, 0, nil)
    }

    /// 자리에 자신이 없을 때(짐작이 10미터 넘게 흩어져 있을 때)
    private var jariHeurim: Bool { (ttara?.pok ?? 0) > 10 }

    /// 발을 한 번 디딜 때마다
    private func georeum() {
        guard gil != nil, !dochakHam, !munOn, tagiJung == nil else { return }   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것 구간에서는 걸음으로 셈하지 않음
        let now = Date()
        if now.timeIntervalSince(S.stepT) > 10 {
            S.yeop = 0
            if S.gyeol == "beoseo" || S.gyeol == "heundeul" { S.gyeol = "" }
            S.offSu = 0; S.gpsNeomSu = 0
        }
        // 다음 판(261201) 엘리베이터·에스컬레이터 — 타신 뒤 3초 넘게 서 계시다가(타고 가는 동안) 다시 걸으시는 걸음만 셈
        if let rt = rideTaT {
            if !rideMeom && now.timeIntervalSince(rt) > 3 && now.timeIntervalSince(S.stepT) >= 3 { rideMeom = true }
            if rideMeom { rideBalSu += 1 }
        }
        S.stepT = now
        S.stepSu += 1
        if let tt = ttara, let gkT = momGak() { ttaraGeorum(tt, gkT, now); return }   // 2.509.0 새 셈. 아래 옛 셈은 자이로가 없는 폰에서만
        // 다음 판(261201) 걸음 좌표 길 — 처음 세 걸음을 걸으신 방향을 길 처음 방향으로 맞춤(나침반·위성 없이)
        if gil?.georeumJwa == true && bangMoeum.count < 3 && tagiJung == nil, let gk = momGak() {
            bangMoeum.append(gk)
            if bangMoeum.count == 3 {
                var sx = 0.0, sy = 0.0
                for a in bangMoeum { sx += sin(a * RAD); sy += cos(a * RAD) }
                let pyeong = atan2(sx, sy) / RAD
                let gb = gilBang(0, 6) ?? 0
                bangGijun = gb - pyeong
                S.yeop = 0; S.gyeolgwa = []; hdJul = []; S.dallaSu = 0; S.majaSu = 0
                Girok.shared.namgi("jeom_bang_majchum", ["gb": Int(gb), "pyeong": Int(pyeong)])
            }
        }
        bangDasiGeorum()   // 「여기야」로 맞춘 뒤 방향 새로 잡기
        guard let seg = S.segBang else { return }
        if now < S.dolgiKkaji { S.gyeolgwa = []; S.dallaSu = 0; S.majaSu = 0; georeumNaagagi(); return }   // 2.63.0 도는 동안에도 걸음은 나아감
        guard let h = nachimban else { return }
        let nal = chai(h, seg)
        S.gyeolgwa.append((nal, S.jin))
        if S.gyeolgwa.count > 8 { S.gyeolgwa.removeFirst() }
        let df = chai(h - S.dolrim, seg)
        // 2.63.0 돌아섬 — 앞 두 걸음은 진행 방향(60도 안), 뒤 세 걸음은 거꾸로(135도 넘게)면 돌아선 것. 다시 돌아서면 끝
        hdJul.append(df); if hdJul.count > 6 { hdJul.removeFirst() }
        let jn = S.jin
        if S.stepSu > 12 && hdJul.count >= 6 && (jn == nil || !dolgot.contains { abs($0 - jn!) < 8 }) {   // 되돌아가는 곳 둘레에서 돌아서는 것은 길대로 가는 것
            func pyeong(_ a: ArraySlice<Double>) -> Double {
                var sx = 0.0, sy = 0.0
                for x in a { sx += sin(x * RAD); sy += cos(x * RAD) }
                return atan2(sx, sy) / RAD
            }
            let jeon = pyeong(hdJul[0..<2]), jigeum = pyeong(hdJul[3..<6])
            if !dwiro && abs(jigeum) > 135 && abs(jeon) < 60 {
                dwiro = true; hdJul = []; dwiroMalT = Date()
                S.dallaSu = 0; S.majaSu = 0; S.jumeoni = false; S.yeop = 0; S.gyeolgwa = []
                if S.gyeol == "beoseo" || S.gyeol == "heundeul" { S.gyeol = "" }
                let rest = max(0, (nu.last ?? 0) - (S.jin ?? 0))
                mal(JeomMalGilyi.gap < 2 ? "돌아서셨습니다. 목적지는 6시." : "돌아서셨습니다. 지금은 출발 쪽으로 가고 계십니다. 걸을수록 목적지까지 남은 걸음이 늘어납니다. 지금 목적지까지 \(georeum(rest))입니다.", .gyeonggo, jjalbeun: true)
                Girok.shared.namgi("jeom_dwiro", ["on": true, "jin": Int(S.jin ?? -1)])
                return
            }
            if dwiro && abs(jigeum) < 45 && abs(jeon) > 120 {
                dwiro = false; hdJul = []
                S.dallaSu = 0; S.majaSu = 0; S.yeop = 0; S.gyeolgwa = []
                // 되돌아갔다 다시 오는 길의 표시는 다시 알림(계단·건널목을 놓치지 않게)
                for i in pyo.indices where pyo[i].i >= idx { pyo[i].said = false; pyo[i].near = false; pyo[i].said30 = false }
                let jj2 = S.jin ?? 0
                for i in naksang.indices where naksang[i].s1 > jj2 { naksang[i].yego = false }
                let rest = max(0, (nu.last ?? 0) - (S.jin ?? 0))
                mal("다시 목적지 쪽으로 걸으십니다. 목적지까지 \(georeum(rest))입니다.")
                Girok.shared.namgi("jeom_dwiro", ["on": false, "jin": Int(S.jin ?? -1)])
                return
            }
        }
        if dwiro {   // 거꾸로 걷는 동안은 옆 거리만 쌓고 앞으로 나아감은 뒤로
            S.yeop += bocok * sin(df * RAD)
            pandan()
            georeumNaagagi()
            return
        }
        if abs(df) > 70 {
            S.dallaSu += 1; S.majaSu = 0
            if S.dallaSu >= 6 {
                // 폰을 거꾸로(옆으로) 넣으셨는지 — 늘 같은 쪽으로 어긋나며 앞으로 나아가면 그만큼 돌려 읽음
                let g = S.gyeolgwa.suffix(6)
                var sx = 0.0, sy = 0.0
                for x in g { sx += sin(x.nal * RAD); sy += cos(x.nal * RAD) }
                let goreum = sqrt(sx * sx + sy * sy) / Double(g.count)
                let pyeong = atan2(sx, sy) / RAD
                var nagam = 0.0
                if let a = g.last?.jin, let b = g.first?.jin { nagam = a - b }
                if goreum > 0.8 && nagam >= 2 {
                    let dol = ((pyeong / 90).rounded() * 90 + 360).truncatingRemainder(dividingBy: 360)
                    if dol != 0 {
                        S.dolrim = dol; S.dallaSu = 0; S.majaSu = 0; S.jumeoni = false; S.yeop = 0; S.gyeolgwa = []
                        if S.gyeol == "beoseo" || S.gyeol == "heundeul" { S.gyeol = "" }
                        mal(dol == 180 ? "폰이 거꾸로 들어 있어 맞춰 읽겠습니다." : "폰이 옆으로 들어 있어 맞춰 읽겠습니다.")
                        return
                    }
                }
                if !S.jumeoni {
                    S.jumeoni = true
                    if !S.jumeoniMal {
                        S.jumeoniMal = true; S.hwakMalT = Date()
                        mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오. 폰이 향한 쪽이 자꾸 바뀝니다. 가슴 주머니에 세워 넣거나 가슴 앞에 들어 주십시오.", .gyeonggo)
                    }
                }
            }
            return
        }
        if abs(df) < 30 { S.majaSu += 1; if S.majaSu >= 3 { S.dallaSu = 0; if S.jumeoni { S.jumeoni = false; S.yeop = 0 } } }
        if S.pokgiMal && georeumSalanna && S.majaSu >= 3 {   // 2.63.0 위성 안내에서 한 걸음 안내로 돌아옴을 알림
            S.pokgiMal = false
            mal("다시 한 걸음 안내입니다. 좌우 한 걸음 벗어남을 알려 드립니다.")
            Girok.shared.namgi("jeom_georeum_dorawa", [:])
        }
        if S.jumeoni { return }
        // 폰이 흔들려 방향이 들쭉날쭉한 걸음은 셈에 넣지 않음(헛경고를 막음)
        let gg = S.gyeolgwa, n3 = gg.count
        if n3 >= 3 {
            let p1 = gg[n3 - 1].nal, p2 = gg[n3 - 2].nal, p3 = gg[n3 - 3].nal
            let d12 = chai(p1, p2), d23 = chai(p2, p3)
            if (abs(d12) > 35 && abs(d23) > 35 && d12 * d23 < 0 && abs(chai(p1, p3)) > 20) || abs(chai(p1, p3)) > 100 || abs(d12) > 100 {
                S.heundeulSu += 1
                if S.heundeulSu >= 6 && !S.jumeoniMal {
                    S.jumeoniMal = true; S.hwakMalT = Date()
                    mal("점지도 확인이 어렵습니다. 멈추고 주변을 확인하십시오. 폰이 향한 쪽이 자꾸 바뀝니다. 가슴 주머니에 세워 넣거나 가슴 앞에 들어 주십시오.", .gyeonggo)
                }
                georeumNaagagi()   // 2.63.0 폰이 흔들려도 걸음은 나아감(옆 거리만 쌓지 않음)
                return
            }
        }
        S.heundeulSu = 0
        // 2.143.0 방향 맞춤 — 걸음 수가 점지도와 조금 어긋나면 굽은 길에서 몸이 향한 쪽과 점지도 구간이 어긋나 「3시 방향으로 17걸음 벗어났습니다」가
        //   쌓이던 일(11-26 남산). 네 걸음 잇달아 25도 넘게 어긋나면, 앞뒤 15~20미터 안에서 지금 몸이 향한 쪽과 맞는 점지도 구간을 찾아
        //   그 자리로 맞춤(위성 없이 걸음과 방향만으로). 맞는 구간이 없을 때만 실제로 벗어난 것으로 셈
        if abs(df) >= 25 {
            majchumSu += 1
            if majchumSu >= 4, let j = S.jin, let s2 = majchumChatgi(j, h - S.dolrim) {
                majchumSu = 0
                Girok.shared.namgi("jeom_banghyang_majchum", ["jin": Int(j), "s": Int(s2), "yeop": (S.yeop * 10).rounded() / 10])
                S.jin = s2
                S.yeop = 0; S.gyeolgwa = []; hdJul = []
                if S.gyeol == "beoseo" || S.gyeol == "heundeul" { S.gyeol = "baro"; eum(.doraom) }
                dwiNeolge = true
                let q = jeomAt(s2)
                onMove(q.0, q.1, 0, nil)
                return
            }
        } else {
            majchumSu = 0
        }
        S.yeop += bocok * sin(df * RAD)
        pandan()
        georeumNaagagi()
    }

    // MARK: 「여기야」 맞춤 (2.504.0, 261217-I122, 이사장님 승인 2026-12-17 16시 1분) — 안드로이드와 똑같이 고칠 것
    /// 걸음과 방향의 작은 어긋남은 걸을수록 쌓임. 만져서 아는 표시에 닿아 말씀하실 때만 그 표시로 자리를 맞추고,
    ///   방향은 그 뒤 고르게 걸으신 세 걸음으로 새로 잡음. 말씀이 없으면 길눈이 짐작으로 맞추지 않음
    private var yeogiSu = 0                 // 마지막으로 맞춘 때의 걸음 수
    private var yeogiMut: (Date, [Int])?    // 여쭌 때와 표시 차례들
    private var bangDasi = 0                // 방향을 새로 잡으려고 살필 남은 걸음
    private var bangDasiH: [(Double, Int)] = []
    /// 2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음) 계신 곳을 여쭌 때, 멀리 옮길지 여쭌 곳
    private var jariMutT: Date?
    private var jogakHwagin: (Date, JogakJeom.Got)?
    var jariMutneunJung: Bool { georeoJung && jariMutT.map { Date().timeIntervalSince($0) < 90 } ?? false }
    var yeogiMutneunJung: Bool { georeoJung && yeogiMut.map { Date().timeIntervalSince($0.0) < 30 } ?? false }

    private func yeogiChogihwa() { jariMutT = nil; jogakHwagin = nil; yeogiSu = 0; yeogiMut = nil; bangDasi = 0; bangDasiH = [] }

    /// z 띄어쓰기를 뺀 말. 이 기능의 말이 아니면 nil, 맞으면 (들려 드릴 말, 되물음인가)
    func yeogiBatda(_ z: String) -> (String, Bool)? {
        guard georeoJung else { return nil }
        if let m = yeogiMut {
            if Date().timeIntervalSince(m.0) < 30 {
                if let n = YeogiYa.beonho(z, m.1.count) { return yeogiOlmgim(m.1[n]) }
                if ["아니", "취소", "됐어", "모르"].contains(where: { z.hasPrefix($0) }) { yeogiMut = nil; return ("맞추지 않았습니다. 자리는 그대로입니다.", false) }
                if let im = YeogiYa.mal(z) ?? (z.count <= 10 ? YeogiYa.ireumMal(z) : nil), !im.gal.isEmpty {
                    let l = YeogiYa.hubo(yeogiPyosi().filter { m.1.contains($0.i) }, jin: yeogiJin, georeun: 1000, mal: im)
                    if l.count == 1 { return yeogiOlmgim(l[0].i) }
                }
            } else { yeogiMut = nil }
        }
        if let d = jogakBatda(z) { return d }
        guard let im = YeogiYa.mal(z) else { return nil }
        return yeogiMatchugi(im)
    }

    // MARK: 조각 점지도 — 계신 곳 이름으로 점지도 가운데부터 (2.516.18 다섯째 과제 조각 점지도(이사장님 12-31 01시 34분 「1」, 두 폰 같음))
    private func jogakGot() -> [JogakJeom.Got] {
        guard let g = gil, g.georeumJwa == true, !nu.isEmpty else { return [] }
        let p = pyo.indices.map { i -> JogakJeom.Pyo in
            let ga = (pyo[i].p.garae ?? []).map { JogakJeom.Garae(si: $0.si, ireum: $0.gil ?? $0.gal) }
            return JogakJeom.Pyo(i: i, ireum: pyo[i].p.ireum, s: nu[min(pyo[i].i, nu.count - 1)], garae: ga)
        }
        return JogakJeom.gotDeul(p, from: g.from, to: g.to, last: nu[nu.count - 1])
    }

    private func jogakBatda(_ z: String) -> (String, Bool)? {
        if let h = jogakHwagin {
            jogakHwagin = nil
            if Date().timeIntervalSince(h.0) < 30, let d = MalHagi.hwaginDap([z]) {
                return d == .ye ? jogakOlmgim(h.1) : ("옮기지 않았습니다. 자리는 그대로입니다.", false)
            }
        }
        if tagiJung != nil { return nil }
        let mut = jariMutneunJung
        guard let d = JogakJeom.dap(z, jogakGot(), mutneun: mut) else { return nil }
        jariMutT = nil
        switch d {
        case .moreum:
            Girok.shared.namgi("jeom_jogak", ["dap": "moreum"])
            return ("알겠습니다. 지금은 시작점에 계신 것으로 셈하니, 자리 안내가 맞지 않을 수 있습니다. 지팡이로 확인하며 걸으시다가 아는 갈림길이 나오면 그 이름을 말씀해 주십시오.", false)
        case .geokkuro:
            guard let g = gil else { return nil }
            Girok.shared.namgi("jeom_jogak", ["dap": "geokkuro"])
            bulleoGeotgi(gilRaw.isEmpty ? g.id : gilRaw.replacingOccurrences(of: "|r", with: ""), dwit: !dwit)
            return ("거꾸로 걷는 길로 바꿉니다.", false)
        case .eopseum:
            let im = jogakGot().filter { $0.i >= 0 && $0.ireum.hasSuffix("갈림길") }.prefix(4).map { $0.ireum }
            jariMutT = Date()
            return ("그 이름은 이 점지도에 없습니다. 이 점지도에 있는 곳은 \(im.joined(separator: ", "))입니다. 계신 곳 이름을 말씀해 주십시오.", true)
        case .got(let l):
            if l.count > 1 {
                let l3 = Array(l.filter { $0.i >= 0 }.prefix(3))
                guard l3.count > 1 else { return l3.first.map { jogakOlmgim($0) } }
                yeogiMut = (Date(), l3.map { $0.i })
                return ("이 점지도에 \(l3[0].ireum)이 \(l3.count)곳 있습니다. " + l3.enumerated().map { "\($0.offset + 1)번 \(Int($0.element.s.rounded()))미터 자리." }.joined(separator: " ") + " 몇 번입니까?", true)
            }
            let t = l[0]
            // 한참 걸으신 뒤에 멀리 떨어진 이름이 들리면 잘못 들은 말일 수 있어 한 번 여쭘
            if !mut, S.stepSu >= 30, abs(t.s - yeogiJin) > 50 {
                jogakHwagin = (Date(), t)
                return ("지금까지 걸음으로는 \(Int(yeogiJin.rounded()))미터 자리입니다. \(Int(t.s.rounded()))미터 자리 \(t.ireum)\(MalHagi.ro(t.ireum)) 옮길까요?", true)
            }
            return jogakOlmgim(t)
        }
    }

    private func jogakOlmgim(_ t: JogakJeom.Got) -> (String, Bool) {
        guard let g = gil, let last = nu.last else { return ("", false) }
        Girok.shared.namgi("jeom_jogak", ["s": Int(t.s), "jeon": Int(yeogiJin), "su": S.stepSu, "ireum": String(t.ireum.prefix(16))])
        let modu = "모두 \(Int(last.rounded()))미터 점지도입니다. "
        if t.i == JogakJeom.KKEUT {
            jariMutT = Date()
            return ("\(modu)\(t.ireum)\(MalHagi.eun(t.ireum)) 이 점지도의 끝입니다. \(g.from.isEmpty ? "시작점" : g.from) 쪽으로 가시려면 거꾸로라고 말씀해 주십시오.", true)
        }
        if t.i == JogakJeom.SIJAK {
            if S.stepSu >= 15 { jariDugi(0, 0, nil) }
            return ("\(modu)\(t.ireum)에서 시작합니다. \(banghyangMal(0))그대로 걸으십시오.", false)
        }
        guard t.i < pyo.count else { return ("맞추지 못했습니다.", false) }
        let r = yeogiOlmgim(t.i).0, ap = "\(pyo[t.i].p.ireum) 자리로 맞췄습니다. "
        let dwi = r.hasPrefix(ap) ? String(r.dropFirst(ap.count)) : r
        let mok = g.to.isEmpty ? "목적지" : g.to
        return ("\(modu)\(t.ireum), \(Int(t.s.rounded()))미터 자리로 들어오셨습니다. \(mok)까지 \(Int((last - t.s).rounded()))미터입니다. \(banghyangMal(min(pyo[t.i].i, pts.count - 1)))\(dwi)", false)
    }

    /// 가실 쪽과 거의 반대로 서 계신 듯하면 돌아서시라고(폰 나침반과 그린 분이 향했던 쪽을 견줌 — 위성이 아님)
    private func banghyangMal(_ k: Int) -> String {
        let n = WichiEngine.shared.nachimban
        guard n >= 0, !pts.isEmpty else { return "" }
        let hs = pts[max(0, k - 4)...min(pts.count - 1, k + 8)].compactMap { p -> Double? in
            guard let h = p.h, h >= 0, p.m == nil else { return nil }
            return dwit ? h + 180 : h
        }
        return JogakJeom.bandae(n, hs) ? "지금은 반대쪽을 향하고 계신 것 같습니다. 6시 방향으로 돌아서신 뒤 걸으십시오. " : ""
    }

    private var yeogiJin: Double { S.jin ?? (idx < nu.count ? nu[idx] : 0) }
    private func yeogiPyosi() -> [YeogiYa.Pyosi] {
        pyo.indices.map { YeogiYa.Pyosi(i: $0, ireum: pyo[$0].p.ireum, s: nu[min(pyo[$0].i, nu.count - 1)]) }
    }
    private func yeogiApdwi(_ s: Double) -> String {
        let d = s - yeogiJin
        return abs(d) < bocok ? "바로 여기" : "점지도로 \(georeum(abs(d))) \(d > 0 ? "앞" : "뒤")"
    }

    func yeogiMatchugi(_ im: YeogiYa.Mal) -> (String, Bool) {
        guard georeoJung, !nu.isEmpty else { return ("지금은 점지도를 따라 걷는 중이 아닙니다.", false) }
        if tagiJung != nil { return ("탈것을 타고 가시는 동안에는 맞추지 않습니다. 내리신 뒤에 말씀해 주십시오.", false) }
        let jin = yeogiJin, p = yeogiPyosi()
        let l = YeogiYa.hubo(p, jin: jin, georeun: Double(max(0, S.stepSu - yeogiSu)) * bocok, mal: im)
        Girok.shared.namgi("jeom_yeogi", ["gal": im.gal, "su": l.count, "jin": Int(jin)])
        if l.isEmpty {
            yeogiMut = nil
            if !im.gal.isEmpty, let g = p.filter({ YeogiYa.gallae($0.ireum) == im.gal }).min(by: { abs($0.s - jin) < abs($1.s - jin) }) {
                return ("맞추지 않았습니다. 가장 가까운 \(g.ireum) 표시가 \(yeogiApdwi(g.s))에 있어 너무 멉니다. 멈추고 주변을 확인하십시오.", false)
            }
            return ("둘레에 맞출 표시가 없습니다. 자리는 그대로 두었습니다.", false)
        }
        if l.count == 1 { return yeogiOlmgim(l[0].i) }
        let l3 = Array(l.prefix(3))
        yeogiMut = (Date(), l3.map { $0.i })
        return ("둘레에 표시가 \(l.count)개 있습니다. " + l3.enumerated().map { "\($0.offset + 1)번 \($0.element.ireum), \(yeogiApdwi($0.element.s))." }.joined(separator: " ") + " 몇 번입니까?", true)
    }

    private func yeogiOlmgim(_ n: Int) -> (String, Bool) {
        yeogiMut = nil
        guard n < pyo.count else { return ("맞추지 못했습니다.", false) }
        let t = pyo[n], k = min(t.i, pts.count - 1), s = nu[min(k, nu.count - 1)], jeon = yeogiJin
        let nm = t.p.ireum
        Girok.shared.namgi("jeom_yeogi_matchum", ["ireum": String(nm.prefix(16)), "jeon": (jeon * 10).rounded() / 10, "s": (s * 10).rounded() / 10, "yeop": (S.yeop * 10).rounded() / 10, "su": S.stepSu - yeogiSu])
        jariDugi(k, s, n)
        guard gil != nil, !dochakHam else { return ("", false) }
        var m = jigeumPyoMal(pyo[n])
        if t.p.hwaginPilyo == true && !m.isEmpty { m += " 이 표시는 아직 확인이 필요합니다. 지팡이로 먼저 확인하십시오." }
        return ("\(nm) 자리로 맞췄습니다. " + (m.isEmpty ? daeumMalGil() : m), false)
    }

    /// 자리를 길 위 s 미터(점 k)로 옮김 — n 은 그 자리의 표시(없으면 nil)
    private func jariDugi(_ k: Int, _ s: Double, _ n: Int?) {
        let jeonI = idx
        if !dwiro {
            for i in pyo.indices where i != n {
                if pyo[i].i > k { if pyo[i].i <= jeonI + 8 { pyo[i].said = false; pyo[i].near = false; pyo[i].said30 = false } }   // 뒤로 옮겼으면 앞의 표시를 다시 알림
                else if pyo[i].i < k || pyo[i].i <= jeonI {
                    if !pyo[i].near && pyo[i].p.ireum.contains("건너기 끝") { geonneolOn = false; geonneol = nil; S.gidarim = false }
                    pyo[i].said = true; pyo[i].near = true; pyo[i].said30 = true
                }
            }
            for q in kkeoks {   // 몸으로 이미 지나오신 꺾임은 말하지 않고, 다시 앞이 된 꺾임은 다시 알림
                for c in ["a", "b", "c"] { if q.i < k { kkeokHan.insert("k\(q.i)\(c)") } else if q.i > k { kkeokHan.remove("k\(q.i)\(c)") } }
            }
            for i in naksang.indices where naksang[i].s1 > s { naksang[i].yego = false }
        }
        if let n = n { pyo[n].said = true; pyo[n].near = true; pyo[n].said30 = true }
        let nm = n.map { pyo[$0].p.ireum } ?? ""
        if nm == "엘리베이터 내림" || nm == "에스컬레이터 내림" { rideTaT = nil; rideBalSu = 0; rideMeom = false }
        if let t = ttara, t.geonneun { t.yeogi(s) }   // 2.509.0
        else if ttara != nil {   // 아직 걷기 전이면 그 자리에서 새로 세움(그 자리 길 방향을 보고 계신 것으로)
            ttaraSeda(s, Seoljeong.shared.bopokJaem ? seolBocok : nil)
            if let gk = momGak() { bangGijun = (gilBang(k, 6) ?? 0) - gk }
        }
        if (nu.last ?? 0) - s > 32 { jeop30 = false }
        if (nu.last ?? 0) - s > 20 { jeop20 = false }
        baro?.saero()
        idx = k; S.jin = s; S.yeop = 0; S.gyeolgwa = []; hdJul = []; majchumSu = 0; S.dallaSu = 0; S.majaSu = 0
        S.kijun = nil; S.malKijun = nil; dolgiMok = nil
        if S.gyeol == "beoseo" || S.gyeol == "heundeul" { S.gyeol = "" }
        yeogiSu = S.stepSu
        bangDasiH = []; bangDasi = dwiro ? 0 : 10
        onMove(pts[k].lat, pts[k].lon, 0, nil)
    }

    /// 맞춘 뒤 고르게 걸으신 세 걸음으로 방향을 새로 잡음(길과 35도 안일 때만 — 엉뚱한 쪽으로 걸으시면 그대로 두어 벗어남 경고가 나게)
    private func bangDasiGeorum() {
        guard bangDasi > 0 else { return }
        if gil?.georeumJwa != true || dwiro || bangMoeum.count < 3 { bangDasi = 0; return }
        if Date() < S.dolgiKkaji { bangDasiH = []; return }
        guard let h = nachimban else { return }
        bangDasi -= 1
        bangDasiH.append((h - S.dolrim, idx)); if bangDasiH.count > 3 { bangDasiH.removeFirst() }
        guard bangDasiH.count == 3, let gb = gilBang(bangDasiH[0].1, 3), let go = YeogiYa.bangGochim(bangDasiH.map { $0.0 }, gb: gb), let b = bangGijun else { return }
        bangGijun = b + go
        bangDasi = 0; bangDasiH = []; S.yeop = 0; S.gyeolgwa = []; hdJul = []; majchumSu = 0
        Girok.shared.namgi("jeom_yeogi_bang", ["go": (go * 10).rounded() / 10])
    }

    /// 2.143.0 방향 맞춤 — 걸어 나간 거리 j 둘레(뒤 15미터·앞 20미터)에서 몸이 향한 쪽(h)과 20도 안으로 맞는 점지도 구간, 가장 가까운 자리
    private var majchumSu = 0
    private func majchumChatgi(_ j: Double, _ h: Double) -> Double? {
        guard let last = nu.last, last > 10 else { return nil }
        var best: Double?
        var bd = 1e9
        var s = max(2, j - 15)
        while s <= min(last - 3, j + 20) {
            let a = jeomAt(s - 2), b = jeomAt(s + 3)
            let bg = WichiEngine.bangwi(a.0, a.1, b.0, b.1)
            if abs(chai(h, bg)) < 20 {
                let d = abs(s - j) - (s > j ? 0.5 : 0)   // 같으면 앞쪽
                if d < bd { bd = d; best = s }
            }
            s += 1
        }
        guard let b = best, abs(b - j) >= 2 else { return nil }
        return b
    }

    /// 2.63.0 한 걸음 — 점지도 위를 내 보폭만큼 앞으로(돌아서 걸으면 뒤로) 나아감. 점지도 거리가 그린 이 걸음으로 셈한 것이므로
    ///   남은 걸음은 「그린 이 걸음 × 그린 이 보폭 ÷ 내 보폭」이 됨
    private func georeumNaagagi() {
        guard georeumUseon, let j = S.jin, let last = nu.last else { return }
        let nj = max(0, min(last, j + (dwiro ? -bocok : bocok)))
        S.jin = nj
        let q = jeomAt(nj)
        let jeon = idx
        onMove(q.0, q.1, 0, nil)
        if dwiro && idx > jeon { idx = jeon }   // 뒤로 가는 동안 앞쪽 점으로 건너뛰지 않음
    }

    /// 2.63.0 (261010-I17, 이사장님 승인 2026-10-10) 낙상 주의 겹 감시 — 자봉이 남긴 구간 앞에서 미리, 구간 안에서는 위험한 쪽으로
    ///   반 걸음(보폭의 반)만 비켜나도 3초마다 끌 수 없는 경고, 구간을 벗어나면 알림. 한 걸음 안내가 안 될 때는 그렇다고 솔직히
    private func naksangBoda(_ now: Date) {
        guard let j = S.jin, !naksang.isEmpty, !munOn, tagiJung == nil else { return }
        for k in naksang.indices {
            let z = naksang[k]
            let momJjok = z.jjok == "양쪽" ? "양쪽" : (dwiro ? (z.jjok == "3시" ? "9시" : "3시") : z.jjok)
            let mom = momJjok == "양쪽" ? "양쪽에" : "\(momJjok) 쪽에"
            if !dwiro && !z.yego && !z.an && j < z.s0 && z.s0 - j <= max(8, bocok * 10) {
                naksang[k].yego = true
                mal("낙상 주의. \(georeum(z.s0 - j)) 앞부터 \(georeum(z.s1 - z.s0)) 동안 \(mom) 낙상 위험이 있습니다. 천천히 걸으십시오.", .gyeonggo)
                Girok.shared.namgi("jeom_naksang", ["e": "yego", "s0": Int(z.s0), "s1": Int(z.s1), "jjok": z.jjok, "jin": Int(j)])
            }
            let anIn = j >= z.s0 && j <= z.s1
            if anIn && !z.an {
                naksang[k].an = true; naksang[k].yego = true; naksang[k].gyeongT = .distantPast
                var m = "낙상 주의 구간입니다. \(mom) 낙상 위험이 있습니다."
                if !georeumSalanna { m += " 지금은 한 걸음 안내가 되지 않아 정확히 살필 수 없습니다. 지팡이로 살피며 천천히 걸으십시오." }
                else { m += (momJjok == "양쪽" ? " 좌우를" : " \(momJjok) 쪽을") + " 지팡이로 살피며 걸으십시오. 옆으로 벗어나시는 것은 길눈이 알려 드리지 못합니다." }
                mal(m, .gyeonggo)
                Girok.shared.namgi("jeom_naksang", ["e": "an", "s0": Int(z.s0), "s1": Int(z.s1), "jjok": z.jjok, "jin": Int(j), "georeum": georeumSalanna])
            } else if !anIn && z.an {
                naksang[k].an = false
                mal("낙상 주의 구간을 벗어났습니다.")
                Girok.shared.namgi("jeom_naksang", ["e": "kkeut", "jin": Int(j)])
            }
            if anIn && georeumSalanna && now.timeIntervalSince(naksang[k].gyeongT) >= 3 && now.timeIntervalSince(S.offMalT) >= 2 {
                let y = S.yeop, half = bocok * 0.5
                let wiheom: Bool
                switch z.jjok { case "3시": wiheom = y > half; case "9시": wiheom = y < -half; default: wiheom = abs(y) > half }
                if wiheom {
                    naksang[k].gyeongT = now
                    let momOreun = dwiro ? y < 0 : y > 0
                    let bi = momOreun ? "3시" : "9시", dol = momOreun ? "9시" : "3시"
                    eum(.beoseo); S.sinho = now
                    mal("낙상 주의. \(bi) 쪽으로 비켜나셨습니다. \(dol) 방향으로 반 걸음 옮기십시오.", .gyeonggo)
                    Girok.shared.namgi("jeom_naksang", ["e": "gyeonggo", "yeop": (y * 10).rounded() / 10, "jin": Int(j)])
                }
            }
        }
    }

    /// 2.63.0 따라 걷는 동안 10초마다 자리 기록(걸음·나아감·남은 거리·옆 거리·판단·돌아섬·셈 방식·위성 오차)
    private func jariGirok(_ now: Date) {
        guard now.timeIntervalSince(jariGirokT) >= 10 else { return }
        jariGirokT = now
        let mo = georeumUseon ? "georeum" : (geoMode ? "iego" : (georeumSalanna ? "wiseong+georeum" : "wiseong"))
        var n: [String: Any] = ["su": S.stepSu, "jin": Int(S.jin ?? -1), "rest": Int(max(0, (nu.last ?? 0) - (S.jin ?? 0))),
                                "yeop": (S.yeop * 10).rounded() / 10, "gyeol": S.gyeol, "dwi": dwiro, "mo": mo, "acc": Int(acc), "idx": idx]
        if let t = ttara { n["pok"] = Int(t.pok); n["bo"] = (t.bopok * 100).rounded() / 100; n["gak"] = ttaraGak.trimmingCharacters(in: .whitespaces) }
        ttaraGak = ""
        Girok.shared.namgi("jeom_jari", n)
    }

    private func pandan() {
        let b = bocok, a = abs(S.yeop), now = Date()
        if a >= b {
            if S.gyeol != "beoseo" {
                S.gyeol = "beoseo"; S.offT = now; S.offMalT = now; beoseoSu += 1
                eum(.beoseo); beoseoMal(cheot: true)
                if let m = me { makhimNamgigi(m.0, m.1, a) }
            }
            S.sinho = now
            return
        }
        if S.gyeol == "beoseo" {
            if a > b * 0.45 { S.sinho = now; return }
            S.gyeol = "baro"; eum(.doraom); mal("점지도 위로 돌아오셨습니다."); S.sinho = now
            return
        }
        if a >= b * 0.5 || (S.gyeol == "heundeul" && a > b * 0.3) {
            eum(.bikyeo)
            if S.gyeol != "heundeul" { S.gyeol = "heundeul"; mal((S.yeop > 0 ? "3시" : "9시") + " 방향으로 조금 비켜나십니다.") }
            S.sinho = now
            return
        }
        S.gyeol = "baro"; eum(.jeomOk); S.sinho = now; S.gamyeon = true
    }

    private func beoseoMal(cheot: Bool) {
        if chaBareum { return }   // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 차 빠르기로 움직이는 중에는 벗어남 말을 하지 않음
        let ap = cheot ? "점지도에서 벗어났습니다. 멈추고 방향을 다시 잡으십시오. " : ""
        let oreun = dwiro ? S.yeop < 0 : S.yeop > 0   // 2.63.0 돌아서 걸을 때는 몸 기준 좌우가 뒤바뀜
        // 2.12.0 돌아갈 방향은 몸이 향한 쪽 기준 — 점지도 방향과 벗어난 거리로 셈(모르면 11시·1시)
        var bangM = oreun ? "11시 방향" : "1시 방향"
        if let seg = S.segBang, let h = jigeumHead {
            let mok = dwiro ? seg + 180 + atan2(S.yeop, 3) / RAD : seg + atan2(-S.yeop, 3) / RAD
            bangM = sigyeGak(chai(mok, h))
        }
        if !georeumSalanna {
            mal(ap + (oreun ? "3시 방향으로 " : "9시 방향으로 ") + "약 \(max(1, Int(abs(S.yeop).rounded())))미터 벗어났습니다. " + bangM + "으로 돌아가십시오.", .gyeonggo)
            return
        }
        let n = max(1, Int((abs(S.yeop) / bocok).rounded()))
        // 2.143.0 다섯 걸음 넘게 벗어난 것으로 셈하면 걸음 수를 늘어놓지 않음(걸음 셈이 어긋난 것일 수 있음)
        let gm = n > 5 ? "다섯 걸음 넘게" : JeomEngine.georeumSu(n)
        if n > 5 {
            mal(ap + (oreun ? "3시 방향으로 " : "9시 방향으로 ") + gm + " 벗어났습니다. 멈추고 " + bangM + "으로 천천히 옮기며 지팡이로 길을 찾으십시오.", .gyeonggo)
            return
        }
        mal(ap + (oreun ? "3시 방향으로 " : "9시 방향으로 ") + gm + " 벗어났습니다. " + bangM + "으로 " + gm + " 옮기십시오.", .gyeonggo)
    }

    /// 자리가 올 때마다(위성이든 걸음이든) — 점지도 선 위에 앉혀 옆 거리와 나아간 거리를 봄
    private func hwaksinGil(geori g0: Double, ac: Double, rest: Double) {
        guard let m = me, !munOn else { return }
        let now = Date()
        var g = g0, jin = -rest
        var gy: Double?
        S.rest = rest
        let an = anchigi(m.0, m.1)
        if let s = an.s {
            jin = s; g = min(g, an.d); gy = an.y; S.jin = s
            if S.jinSijak == nil { S.jinSijak = s }
            // 2.12.0 구간 방향은 앞쪽 8미터로(꺾이는 곳에서 끊음), 꺾이는 곳이 2미터 안이면 뒤쪽 8미터로
            var s0 = s, s1 = s + 8
            if let nk = kkeoks.first(where: { $0.i < nu.count && nu[$0.i] > s }) { s1 = min(s1, nu[nk.i]) }
            if s1 - s < 2 {
                s0 = s - 8; s1 = s
                if let pk = kkeoks.last(where: { $0.i < nu.count && nu[$0.i] <= s }) { s0 = max(s0, nu[pk.i]) }
                if s1 - s0 < 1 { s0 = s - 2 }
            }
            let a = jeomAt(s0), b = jeomAt(s1)
            let bg = WichiEngine.bangwi(a.0, a.1, b.0, b.1)
            S.segBang = bg
            if let k = S.segKijun {
                if abs(chai(bg, k)) > 30 { S.segKijun = bg; hdJul = []; if S.gyeol != "beoseo" { S.yeop = 0 } }   // 2.63.0 구간이 꺾이면 돌아섬 셈도 새로
            } else {
                S.segKijun = bg
            }
        }
        if georeumSalanna {
            if let y = gy, ac > 0, ac <= 6, now.timeIntervalSince(S.stepT) < 2 { S.yeop = S.yeop * 0.97 + y * 0.03 }
            if !S.gidarim, let y = gy, abs(y) > max(5, ac * 1.2) {
                S.gpsNeomSu += 1
                if S.gpsNeomSu >= 3 { S.yeop = y; pandan() }
            } else {
                S.gpsNeomSu = 0
            }
        } else {
            // 걸음 감지·나침반을 못 쓸 때 — 되는 척하지 않고 분명히 알린 뒤, 위성 오차에 맞춘 잣대로
            if !S.pokgiMal && now.timeIntervalSince(S.sijakT) > 15, let j = S.jin, let j0 = S.jinSijak, abs(j - j0) >= 8 {
                S.pokgiMal = true
                let kkadak = S.jumeoni ? "폰이 향한 쪽이 자꾸 바뀌어" : (S.stepSu == 0 ? "걸음 감지를 쓸 수 없어" : (nachimban == nil ? "나침반을 쓸 수 없어" : "걸음 감지가 끊겨"))
                mal(kkadak + " 지금은 좌우 한 걸음 벗어남을 알려 드릴 수 없습니다. 걸음 수로만 점지도 위를 나아갑니다. 폰을 가슴 앞에 세워 들어 주시면 한 걸음 안내로 돌아갑니다.", .gyeonggo)   // 2.63.0 솔직하게
                Girok.shared.namgi("jeom_wiseongsem", ["k": kkadak])
            }
            let beoseo = g > max(8, ac * 1.2)
            let heundeul = !beoseo && g > max(5, ac * 0.8)
            if let y = gy { S.yeop = (y >= 0 ? 1 : -1) * max(g, 0) }
            if beoseo && !S.gidarim {
                S.offSu += 1
                if S.offSu >= 2 {
                    if S.gyeol != "beoseo" {
                        S.gyeol = "beoseo"; S.offT = now; S.offMalT = now; beoseoSu += 1
                        eum(.beoseo); beoseoMal(cheot: true)
                        if let mm = me { makhimNamgigi(mm.0, mm.1, g) }
                    }
                    S.sinho = now
                }
            } else {
                S.offSu = 0
                if S.gyeol == "beoseo" { S.gyeol = "baro"; eum(.doraom); mal("점지도 위로 돌아오셨습니다."); S.sinho = now; S.kijun = jin }
                if S.kijun == nil { S.kijun = jin }
                if let k = S.kijun {
                    if jin - k >= 0.8 {
                        S.kijun = jin; S.gamyeon = true; S.sinho = now
                        if heundeul {
                            eum(.bikyeo)
                            if S.gyeol != "heundeul" { S.gyeol = "heundeul"; mal((S.yeop > 0 ? "3시" : "9시") + " 방향으로 조금 비켜나십니다.") }
                        } else {
                            eum(.jeomOk); S.gyeol = "baro"
                        }
                    } else if jin < k - 3 {
                        S.kijun = jin
                    }
                }
            }
        }
        // 정한 거리마다 "제대로 가고 있습니다"
        if S.malKijun == nil { S.malKijun = jin }
        if let mk = S.malKijun {
            if jin - mk >= Double(Seoljeong.shared.hwaksinGan) {
                S.malKijun = jin
                if S.gyeol != "beoseo" && rest >= 32 && now.timeIntervalSince(malT) >= 4, let jm = daeumMal() {
                    mal("제대로 가고 있습니다. " + (jm.isEmpty ? "남은 거리 \(georiMal(rest))." : jm))
                    S.sinho = now
                }
            } else if jin < mk - 5 {
                S.malKijun = jin
            }
        }
    }

    /// 점지도 선 위에 지금 자리를 앉힘 — s: 처음부터 몇 미터, d: 떨어진 거리, y: 오른쪽이 + 인 옆 거리
    private func anchigi(_ la: Double, _ lo: Double) -> (s: Double?, d: Double, y: Double) {
        let R = 6371000.0, cs = cos(la * RAD)
        let k0 = max(0, idx - 8), k1 = min(pts.count - 2, idx + 15)
        var best = 1e9, s: Double?, y = 0.0
        guard k0 <= k1 else { return (nil, best, 0) }
        for k in k0...k1 {
            let ax = (pts[k].lon - lo) * RAD * cs * R, ay = (pts[k].lat - la) * RAD * R
            let bx = (pts[k + 1].lon - lo) * RAD * cs * R, by = (pts[k + 1].lat - la) * RAD * R
            let dx = bx - ax, dy = by - ay, L2 = dx * dx + dy * dy
            var t = L2 > 0 ? -(ax * dx + ay * dy) / L2 : 0
            t = max(0, min(1, t))
            let px = ax + t * dx, py = ay + t * dy, d = sqrt(px * px + py * py)
            if d < best {
                best = d
                s = nu[k] + t * (nu[k + 1] - nu[k])
                let L = sqrt(L2) > 0 ? sqrt(L2) : 1
                y = (dx * py - dy * px) / L
            }
        }
        return (s, best, y)
    }

    /// 처음부터 s미터 되는 점지도 위의 자리
    private func jeomAt(_ s: Double) -> (Double, Double) {
        guard let last = nu.last, !pts.isEmpty else { return (0, 0) }
        if s <= 0 { return (pts[0].lat, pts[0].lon) }
        if s >= last { return (pts[pts.count - 1].lat, pts[pts.count - 1].lon) }
        var lo = 0, hi = nu.count - 1
        while hi - lo > 1 { let mid = (lo + hi) / 2; if nu[mid] <= s { lo = mid } else { hi = mid } }
        let f = (nu[hi] - nu[lo]) > 0 ? (s - nu[lo]) / (nu[hi] - nu[lo]) : 0
        return (pts[lo].lat + (pts[hi].lat - pts[lo].lat) * f, pts[lo].lon + (pts[hi].lon - pts[lo].lon) * f)
    }

    private func dolgi(_ s: Double) { S.dolgiKkaji = Date().addingTimeInterval(s); S.yeop = 0; if S.gyeol == "heundeul" { S.gyeol = "" } }
    private func dolgiKkeut() { S.dolgiKkaji = .distantPast; S.yeop = 0; S.gyeolgwa = [] }

    // MARK: 꺾이는 곳(kkeokim.js)

    private static func kkeokChatgi(_ p: [JeomJeom]) -> [Kkeok] {
        var out: [Kkeok] = []
        guard p.count >= 5 else { return out }
        func g(_ a: Int, _ b: Int) -> Double { WichiEngine.geori(p[a].lat, p[a].lon, p[b].lat, p[b].lon) }
        func meol(_ i: Int, _ dir: Int) -> Int {
            var j = i, m = 0.0
            while true {
                let k = j + dir
                if k < 0 || k >= p.count { break }
                m += g(j, k)
                j = k
                if m >= 10 { break }
            }
            return j
        }
        for i in 2..<(p.count - 2) {
            let a = meol(i, -1), b = meol(i, 1)
            if a == i || b == i { continue }
            if g(a, i) < 6 || g(i, b) < 6 { continue }
            let b1 = WichiEngine.bangwi(p[a].lat, p[a].lon, p[i].lat, p[i].lon)
            let b2 = WichiEngine.bangwi(p[i].lat, p[i].lon, p[b].lat, p[b].lon)
            let d = (b2 - b1 + 540).truncatingRemainder(dividingBy: 360) - 180
            if !d.isFinite || abs(d) < 35 { continue }
            if let jeon = out.last, g(jeon.i, i) < 12, jeon.d * d > 0 {
                if abs(d) > abs(jeon.d) { out[out.count - 1] = Kkeok(i: i, d: d, lat: p[i].lat, lon: p[i].lon) }
                continue
            }
            out.append(Kkeok(i: i, d: d, lat: p[i].lat, lon: p[i].lon))
        }
        // 위성이 흔들린 자국을 모퉁이로 잘못 읽지 않게 — 서른 미터 안에 붙은 꺾임은 한 덩이로, 틀어진 만큼(합)만
        guard out.count >= 2 else { return out }
        var res: [Kkeok] = []
        var mung: [Kkeok] = [out[0]]
        func mudda(_ gg: [Kkeok]) {
            if gg.count == 1 { res.append(gg[0]); return }
            let hap = gg.reduce(0) { $0 + $1.d }
            if abs(hap) < 35 { return }
            let j = gg[gg.count / 2]
            res.append(Kkeok(i: j.i, d: hap, lat: j.lat, lon: j.lon))
        }
        for n in 1..<out.count {
            let jeon = mung[mung.count - 1], now = out[n]
            // 2.12.0 같은 쪽으로 꺾인 것끼리만 한 덩이로(왼쪽 뒤 오른쪽처럼 반대로 꺾인 두 모퉁이가 지워지지 않게)
            if WichiEngine.geori(jeon.lat, jeon.lon, now.lat, now.lon) < 30 && jeon.d * now.d > 0 { mung.append(now) } else { mudda(mung); mung = [now] }
        }
        mudda(mung)
        // 15미터 안에서 반대로 살짝 꺾였다 돌아오는 것은 위성이 흔들린 자국으로 보아 뺌
        var n2 = 0
        var gyeol: [Kkeok] = []
        while n2 < res.count {
            if n2 + 1 < res.count {
                let a = res[n2], b = res[n2 + 1]
                if a.d * b.d < 0 && abs(a.d) < 60 && abs(b.d) < 60 && WichiEngine.geori(a.lat, a.lon, b.lat, b.lon) < 15 { n2 += 2; continue }
            }
            gyeol.append(res[n2]); n2 += 1
        }
        return gyeol
    }

    /// 2.114.0 고칠 곳 15미터 앞에서 한 번 — 끌 수 없는 말
    private func gochilBoda() {
        guard !gochilI.isEmpty, idx < nu.count else { return }
        for i in gochilI where i < nu.count && !gochilHan.contains(i) && i >= idx - 1 {
            let mi = nu[i] - nu[idx]
            if mi <= 15 {
                gochilHan.insert(i)
                mal("곧 이 점지도의 고칠 곳입니다. 아직 확인이 덜 된 자리이니 더 조심하십시오.", .gyeonggo)
                break
            }
        }
    }

    private func kkeokBoda(_ la: Double, _ lo: Double) {
        // 2.12.0 위성이 뛰어 모퉁이를 지나쳐도 가까이(오차만큼) 있으면 놓치지 않고 알림
        let yeoyu = max(8, acc)
        guard let dk = kkeoks.first(where: { k in
            !kkeokHan.contains("k\(k.i)b") && (k.i >= idx - 1 || ap(k.i, idx) <= yeoyu)
        }) else { return }
        let mi = WichiEngine.geori(la, lo, dk.lat, dk.lon)
        let key = "k\(dk.i)"
        if dk.i < idx - 1 {
            kkeokHan.insert(key + "a"); kkeokHan.insert(key + "c"); kkeokHan.insert(key + "b")
            mal("지금 \(sigyeGak(dk.d))으로 도십시오.")
            Jindong.banghyang(sigyeSu(dk.d))   // 2.38.0 꺾는 곳에서 폰과 워치에 방향 진동(안드로이드 길눈 2.5.0과 맞춤)
            dolgi(8)
            dolgiMok = (dk.i, nil, Date()); dolgiGijun()
            return
        }
        let su = bocokSu(mi)
        if su <= 30 && su > 13 && !kkeokHan.contains(key + "a") {
            kkeokHan.insert(key + "a")
            if Date().timeIntervalSince(malT) >= 3 { mal("직진 \(georeum(mi)) 뒤 \(sigyeGak(dk.d))으로 꺾습니다.") }
        } else if su <= 11 && mi > 5 && !kkeokHan.contains(key + "c") {
            kkeokHan.insert(key + "c"); kkeokHan.insert(key + "a")
            mal("\(georeum(mi)) 앞에서 \(sigyeGak(dk.d))으로 꺾습니다.")
        } else if mi <= 5 && !kkeokHan.contains(key + "b") {
            kkeokHan.insert(key + "b")
            if jariHeurim {   // 2.509.0 (261219) 자리에 자신이 없을 때 「지금 도십시오」는 차도로 이끌 수 있음 — 모퉁이를 손수 찾으시게
                mal("이 둘레에서 \(sigyeGak(dk.d))으로 꺾습니다. 지팡이로 꺾이는 곳을 찾으신 뒤에 도십시오.")
                return
            }
            mal("지금 \(sigyeGak(dk.d))으로 도십시오.")
            Jindong.banghyang(sigyeSu(dk.d))   // 2.38.0 꺾는 곳에서 폰과 워치에 방향 진동(안드로이드 길눈 2.5.0과 맞춤)
            dolgi(8)
            dolgiMok = (dk.i, nil, Date()); dolgiGijun()
        }
    }

    private func kkeokGakkai(_ mi: Int) -> Bool {
        kkeoks.contains { abs(ap(min($0.i, mi), max($0.i, mi))) <= 15 }
    }

    // MARK: 출발 방향·돈 뒤 방향 확인(현장영상해설 말법)

    private func gilBang(_ from: Int, _ m: Double) -> Double? {
        var s = 0.0, k = from
        while k < pts.count - 1 && s < m {
            s += WichiEngine.geori(pts[k].lat, pts[k].lon, pts[k + 1].lat, pts[k + 1].lon)
            k += 1
        }
        return k > from ? WichiEngine.bangwi(pts[from].lat, pts[from].lon, pts[k].lat, pts[k].lon) : nil
    }

    private var jigeumHead: Double? {
        if let n = nachimban { return (n - S.dolrim + 720).truncatingRemainder(dividingBy: 360) }   // 폰을 돌려 넣으신 만큼 바로잡음
        // 2.143.0 점지도를 따라 걷는 동안에는 위성이 잰 걷는 쪽을 쓰지 않음(위성과 이별)
        if gil != nil { return nil }
        if let w = WichiEngine.shared.jigeum, w.banghyang >= 0, w.sokdo > 0.3 { return w.banghyang }
        return nil
    }

    /// 2.32.0 도시라고 말씀드린 순간의 몸 돈 각도를 기준으로 잡음
    private func dolgiGijun() {
        dolgiDg0 = (momSseum && MomSensor.shared.dollyeo) ? MomSensor.shared.nujeokDol : nil
        dolgiWant = nil
        bandaeMal = false
    }

    private func bangHwagin() {
        let hh = jigeumHead, now = Date()
        if !cheotBang {
            guard now.timeIntervalSince(sijakT) >= 5 else { return }   // 첫 안전 경고가 끝난 뒤에
            cheotBang = true
            guard let gb = gilBang(idx, 6) else { return }
            guard let h = hh else { mal(daeumMalGil()); return }
            let df = chai(gb, h)
            if abs(df) > 25 {
                mal("지금 몸을 \(sigyeGak(df))으로 돌리십시오.")
                dolgi(8)
                dolgiMok = (nil, gb, now); dolgiGijun()
            } else {
                mal("12시 방향 맞습니다. " + daeumMalGil())
            }
            return
        }
        guard var dm = dolgiMok else { return }
        if now.timeIntervalSince(dm.t) > 20 { dolgiMok = nil; return }
        if dm.bang == nil, let k = dm.k {
            guard let b = gilBang(k, 6) else { dolgiMok = nil; return }
            dm.bang = b
            dolgiMok = dm
        }
        guard let mok = dm.bang else { return }
        // 2.32.0 몸 센서 — 도셔야 할 쪽과 반대로 크게 도시면 곧바로 알려 드림(자이로로 잰 돈 각도)
        if let h = hh, momSseum, MomSensor.shared.dollyeo, let d0 = dolgiDg0, !bandaeMal {
            if dolgiWant == nil { dolgiWant = chai(mok, h) }
            if let w = dolgiWant, abs(w) >= 45 {
                let dd = MomSensor.shared.nujeokDol - d0
                if dd * w < 0 && abs(dd) >= 45 {
                    bandaeMal = true
                    mal("반대쪽으로 도셨습니다. 몸을 \(sigyeGak(chai(mok, h)))으로 돌리십시오.")
                    Girok.shared.namgi("jeom_bandae", ["dd": Int(dd), "w": Int(w)])
                }
            }
        }
        if let h = hh {
            if now.timeIntervalSince(dm.t) > 1.5 && abs(chai(mok, h)) <= 25 {
                dolgiMok = nil
                dolgiKkeut()
                mal("12시 방향 맞습니다. " + daeumMalGil())
            }
        } else if let k = dm.k, idx > k, ap(k, idx) >= 4 {
            dolgiMok = nil
            mal("직진입니다. " + daeumMalGil())
        }
    }

    // MARK: 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 탈것 구간

    /// 표시 짝(탐·내림)으로, 없으면 자봉이 탈것 이름(m)을 단 점이 이어진 곳으로 구간을 찾음
    private func tagiChatgi() -> [Tagi] {
        var out: [Tagi] = []
        for kind in ["지하철", "버스"] {
            var sseun = Set<Int>()
            for (a, t) in pyo.enumerated() where t.p.ireum.contains("\(kind) 탐") {
                var e: Int?
                for (b, q) in pyo.enumerated() where b != a && !sseun.contains(b) && q.i >= t.i && q.p.ireum.contains("\(kind) 내림") {
                    if e == nil || q.i < pyo[e!].i { e = b }
                }
                guard let eb = e else { continue }
                sseun.insert(eb)
                let n = pyo[eb]
                // 다음 판(261201) 걸음 좌표 길은 내릴 곳을 원래 위성 자리로(차를 탈 때만 위성을 씀)
                let jw = pts.first?.wonLat != nil || pts.contains { $0.wonLat != nil }
                let la = jw ? (n.p.wonLat ?? pts[n.i].wonLat ?? 0) : (n.p.lat ?? pts[n.i].lat)
                let lo = jw ? (n.p.wonLon ?? pts[n.i].wonLon ?? 0) : (n.p.lon ?? pts[n.i].lon)
                out.append(Tagi(i0: t.i, i1: n.i, kind: kind, naerimMal: (n.p.mal ?? "").trimmingCharacters(in: .whitespaces), lat: la, lon: lo))
            }
        }
        // 표시 짝이 없는 탈것 점 — 이어진 동안을 한 구간으로(에스컬레이터는 짧아 그대로 걸음 안내)
        var k = 0
        while k < pts.count {
            let m = pts[k].m ?? ""
            guard m == "지하철" || m == "버스" else { k += 1; continue }
            var e = k
            while e + 1 < pts.count && (pts[e + 1].m ?? "") == m { e += 1 }
            let i0 = max(0, k - 1), i1 = min(pts.count - 1, e + 1)
            if i1 > i0 && !out.contains(where: { i0 <= $0.i1 && i1 >= $0.i0 }) {
                out.append(Tagi(i0: i0, i1: i1, kind: m, naerimMal: "", lat: pts[i1].wonLat ?? pts[i1].lat, lon: pts[i1].wonLon ?? pts[i1].lon))   // 다음 판(261201) 원래 위성 자리
            }
            k = e + 1
        }
        return out.sorted { $0.i0 < $1.i0 }
    }

    private func tagiGeori(_ m: Double) -> String {
        m >= 1000 ? String(format: "%.1f킬로미터", m / 1000) : "\(max(1, Int(m.rounded())))미터"
    }

    private func tagiSijak(_ t: Tagi) {
        tagiHan.insert(t.i0)
        tagiJung = t
        // 구간 안의 표시는 걸음 안내로 말하지 않음(내림 표시까지)
        for i in pyo.indices where pyo[i].i <= t.i1 && pyo[i].i >= min(t.i0, idx) { pyo[i].said = true; pyo[i].near = true; pyo[i].said30 = true }
        S.gyeol = ""; S.yeop = 0; S.gidarim = false; S.offSu = 0; S.gpsNeomSu = 0
        geonneolOn = false; geonneol = nil; geoMode = false; offSu = 0
        dolgiKkeut()
        // 다음 판(261201) 걸음 좌표 길은 타고 가는 구간 걸음이 없으므로 거리를 원래 위성 자리로 어림
        let q0 = pts[min(t.i0, pts.count - 1)]
        var tg = ap(t.i0, t.i1)
        if let wl = q0.wonLat, let wo = q0.wonLon, t.lat != 0 { tg = WichiEngine.geori(wl, wo, t.lat, t.lon) }
        let naerim = t.naerimMal.isEmpty ? "여기서 약 \(tagiGeori(tg)) 떨어진 \(t.kind) 내림 자리" : t.naerimMal
        sangMal = "\(t.kind) 타고 가는 중."
        mal("\(t.kind) 타는 곳입니다. 타신 뒤 내리실 곳은 \(naerim)입니다. 타고 가시는 동안은 걸음 안내를 쉽니다. 내리실 곳에 다가가시면 다시 안내합니다.")
        Girok.shared.namgi("jeom_tagi_sijak", ["kind": t.kind, "m": Int(ap(t.i0, t.i1))])
    }

    /// 내리실 곳에 닿았거나 「내렸습니다」 — 내림 자리부터 다시 걸음 안내
    private func tagiKkeut() {
        guard let t = tagiJung else { return }
        tagiJung = nil
        idx = t.i1
        firstFix = false
        dwiNeolge = true
        lastP = nil; spd = 0; offSu = 0
        geoMode = false
        wiseongTtae = Date(); jariTtae = Date(); tikT = Date()
        S.gyeol = ""; S.yeop = 0; S.jin = nil; S.jinSijak = nil; S.kijun = nil; S.malKijun = nil
        S.segKijun = nil; S.offSu = 0; S.gpsNeomSu = 0; S.sinho = Date(); S.wdMal = Date()
        for i in pyo.indices where pyo[i].i <= t.i1 { pyo[i].said = true; pyo[i].near = true; pyo[i].said30 = true }
        mal("\(t.kind)에서 내리실 곳입니다. 여기서부터 다시 걸음으로 안내합니다. " + daeumMalGil())
        Girok.shared.namgi("jeom_tagi_kkeut", ["kind": t.kind])
        // 다음 판(261201) 걸음 좌표 길 — 내림 자리에서 다시 걸음으로(위성 자리로 잡지 않음)
        if let tt = ttara { ttaraSeda(nu[min(t.i1, nu.count - 1)], tt.bopok) }   // 2.509.0
        if gil?.georeumJwa == true && t.i1 < pts.count { onMove(pts[t.i1].lat, pts[t.i1].lon, 0, nil) }
    }

    /// 「내렸습니다」 — 탈것 구간을 지나는 중이면 내림 자리부터 다시 걸음 안내. 탈것 구간이 아니면 false
    @discardableResult
    func naeryeotda() -> Bool {
        guard tagiJung != nil else { return false }
        tagiKkeut()
        return true
    }

    // MARK: 표시

    private func ilMal(_ nm: String) -> String {
        // 2.109.0 (261025-I63, 이사장님 승인 2026-10-25) 자봉의 새 표시 굽은 길 — 몇 걸음에 걸쳐 둥글게 돌아가는 길
        if nm.contains("굽은 길 시작") { return gubeunSi(nm) + "천천히 굽은 길입니다" }
        if nm.contains("꺾임") || nm.contains("끝") { return "" }
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉 2.500.0 새 표시
        if nm == "막다른 길" { return "막다른 길입니다" }
        if nm.hasSuffix("방향으로 유턴") { return "\(jjok(nm)) 방향으로 유턴합니다" }
        if nm == "유턴" { return "유턴합니다" }
        if nm == "점자블록 갈림" { return "갈림길입니다" }
        if nm.hasPrefix("승강장 문 ") { return "" }          // 문 번호는 그 자리에 와서만(스무 걸음마다 미리 말하면 시끄러움)
        if nm == "엘리베이터 탐" { return "엘리베이터 타는 곳입니다" }
        if nm == "엘리베이터 내림" || nm == "에스컬레이터 내림" { return "" }   // 내리는 곳은 타신 뒤 그 자리에서
        if nm == "에스컬레이터 올라감" { return "올라가는 에스컬레이터입니다" }
        if nm == "에스컬레이터 내려감" { return "내려가는 에스컬레이터입니다" }
        if JeomEngine.cheungIn(nm) { return "" }              // 지하 1층 등은 그 자리에서
        if nm == "지하철 개찰구" { return "개찰구입니다" }
        if nm == "기둥" { return "기둥이 있습니다" }
        if nm.contains("신호등 없는 횡단보도") { return "신호등 없는 건널목입니다" }
        if nm.contains("횡단보도") || nm.contains("건널목") { return "건널목입니다" }
        if nm.contains("계단") { return "계단입니다" }
        if nm.contains("오름턱") { return "올라서는 턱입니다" }
        if nm.contains("내림턱") { return "내려서는 턱입니다" }
        if nm == "오르막" { return "오르막입니다" }
        if nm == "내리막" { return "내리막입니다" }
        if nm.contains("점자블록 끊김") { return "점자블록이 끊깁니다" }
        if nm.contains("점자블록 있음") { return "점자블록이 있습니다" }
        if nm.contains("점자블록 다시 이어짐") { return "점자블록이 다시 이어집니다" }
        if nm.contains("조심할 곳") { return "조심할 곳입니다" }
        // 2.504.0 (이사장님 승인 2026-12-09 「1」) 자봉 새 표시 읽기
        if nm == "음향신호기 있는 곳" { return "음향신호기가 있는 곳입니다" }
        if nm == "차 드나드는 곳" { return "차가 드나드는 곳입니다" }
        if nm == "볼라드" { return "차 막는 기둥, 볼라드가 있습니다" }
        if nm == "지하철 출입구" { return "지하철 출입구입니다" }
        if nm == "쉴 곳" { return "쉴 곳이 있습니다" }
        // 2.63.0 자봉 새 표시 — 길 폭과 되돌아가는 곳
        if nm == "길 폭 좁음" { return "길 폭이 좁아집니다" }
        if nm == "길 폭 보통" { return "길 폭이 보통이 됩니다" }
        if nm == "길 폭 넓음" { return "길 폭이 넓어집니다" }
        if nm == "되돌아가는 곳" { return "뒤로 돌아서는 곳입니다" }   // 2.130.0 (261121-I84, 이사장님 승인 2026-11-21 「1」)
        return nm + "입니다"
    }

    /// 2.109.0 굽은 길 표시 이름의 방향 — 「3시 방향으로 굽은 길 시작」 → 「3시 방향으로 」, 방향이 없으면 빈 말
    private func gubeunSi(_ nm: String) -> String {
        nm.range(of: "(1[0-2]|[1-9])시", options: .regularExpression).map { String(nm[$0]) + " 방향으로 " } ?? ""
    }

    /// 2.53.0 꺾임 표시 이름 → 시계 방향(새 이름 「3시 방향으로 꺾임」과 옛 이름 「오른쪽으로 꺾임」 모두 읽음)
    private func jjok(_ nm: String) -> String {
        if let r = nm.range(of: "(1[0-2]|[1-9])시", options: .regularExpression) { return String(nm[r]) }
        return (nm.contains("오른") || nm.contains("우회전")) ? "3시" : "9시"
    }

    /// 다음 판(자봉 5단계) 빠르기(1초에 걸음) → 보폭, 세 번 잰 점 사이를 이음(협회 서버 jeom_olligi 0.6.0 과 같은 셈)
    static func bopokBbareugi(_ d: [[Double]], _ cad: Double, _ gibon: Double) -> Double {
        let s = d.filter { $0.count == 2 }.sorted { $0[0] < $1[0] }
        guard s.count >= 2, cad > 0 else { return gibon }
        if cad <= s[0][0] { return s[0][1] }
        if cad >= s[s.count - 1][0] { return s[s.count - 1][1] }
        for i in 0..<(s.count - 1) where cad >= s[i][0] && cad <= s[i + 1][0] {
            let p = s[i + 1][0] - s[i][0]
            return s[i][1] + (p > 0 ? (cad - s[i][0]) / p : 0) * (s[i + 1][1] - s[i][1])
        }
        return gibon
    }

    /// 다음 판(261201) 자봉 역 안 층 표시(지하 1층·지상 2층)
    static func cheungIn(_ nm: String) -> Bool { nm.range(of: "^(지하|지상) [0-9]+층$", options: .regularExpression) != nil }

    /// 다음 판(261201) 표시 이름이 계단(끝이 아닌 것)인가
    private func gyedanIn(_ nm: String) -> Bool { nm.contains("계단") && !nm.contains("끝") }

    /// 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 계단 하나를 말로 — 오르내림·칸 수·이어진 계단 묶음·짧은 계단.
    /// 오르내림을 모르면 모른다고 솔직히 말하고 지팡이로 확인하시게 함
    private func gyedanSeol(_ p: Pyo) -> String {
        let nm = p.p.ireum
        let up = (nm.contains("올라가는") || p.p.up == "오르막") ? "올라가는 " : ((nm.contains("내려가는") || p.p.up == "내리막") ? "내려가는 " : "")
        let moreum = up.isEmpty ? " 오르는지 내리는지 모릅니다. 지팡이로 확인하십시오." : ""
        let c = p.p.cnt ?? 0
        if p.p.jjalbeun == true && c > 0 { return "\(c)칸 \(up)계단입니다.\(moreum)" }
        if let mk = p.p.mukeum, mk.count >= 2 {
            return "\(up)계단이 \(JeomEngine.goyu(mk.count) ?? String(mk.count)) 번 이어집니다. " + mk.map { "\($0)칸" }.joined(separator: ", 쉼터, ") + ".\(moreum)"
        }
        if c > 0 { return "\(up)계단입니다. \(c)칸입니다.\(moreum)" }
        return "\(up)계단입니다.\(moreum)"
    }

    /// 문장 첫 마침표 앞까지(서른 걸음 앞 짧은 예고용)
    private func cheotMal(_ t: String) -> String { t.components(separatedBy: ".").first ?? t }

    /// 다음 판(261201) 역 안 길에서 타실 문 — 도착 이름(to)에 문 번호가 든 마지막 승강장 문 표시(되돌아가기면 없음)
    private func tasilMun() -> Pyo? {
        guard let to = gil?.to else { return nil }
        guard let l = pyo.filter({ $0.p.ireum.hasPrefix("승강장 문 ") }).max(by: { $0.i < $1.i }) else { return nil }
        let b = String(l.p.ireum.dropFirst("승강장 문 ".count)).trimmingCharacters(in: .whitespaces)
        return (!b.isEmpty && to.contains(b)) ? l : nil
    }

    /// 다음 판(261201) 계단·에스컬레이터·엘리베이터 끝에서 타실 문이 서른 미터 안이면 — 「3시 방향으로 꺾어 다섯 걸음 가시면 승강장 문 4-2에서 승차합니다」
    private func munIeumMal(_ p: Pyo) -> String? {
        guard let t = tasilMun(), t.i > p.i else { return nil }
        let a = ap(p.i, t.i)
        if a > 30 { return nil }
        let kk = pyo.first { $0.i > p.i && $0.i < t.i && $0.p.ireum.contains("꺾임") }
        let b = String(t.p.ireum.dropFirst("승강장 문 ".count)).trimmingCharacters(in: .whitespaces)
        return (kk != nil ? "\(jjok(kk!.p.ireum)) 방향으로 꺾어 " : "") + "\(georeum(a)) 가시면 승강장 문 \(b)에서 승차합니다."
    }

    /// 다음 판(261201) 유턴 뒤 — 다음 표시까지 걸음과 그곳 이름(예순 미터 안)
    private func daeumGotMal(_ p: Pyo) -> String? {
        for q in pyo.sorted(by: { $0.i < $1.i }) where q.i > p.i {
            let nm = q.p.ireum
            let a = ap(p.i, q.i)
            if a > 60 { return nil }
            let ir: String
            if nm.hasPrefix("승강장 문 ") { ir = "\(nm)입니다" }
            else if nm.contains("꺾임") { ir = "\(jjok(nm)) 방향으로 꺾습니다" }
            else if gyedanIn(nm) { ir = cheotMal(gyedanSeol(q)) }
            else { ir = ilMal(nm) }
            if ir.isEmpty { continue }
            let g = georeum(a)
            return (g.hasPrefix("약") ? g : "약 \(g)") + " 가시면 \(ir)."
        }
        return nil
    }

    /// 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 그린 분이 남긴 말 듣는 법 — 0 둘 다(처음값), 1 길눈 목소리만, 2 그린 분 목소리만(목소리가 없는 표시는 글로)
    private func mokSoriBangsik(_ p: Pyo) -> Int {
        if !TomakDeutgi.kyeojim { return 1 }   // 목소리 토막 듣기를 끄셨으면 길눈 목소리만
        let b = UserDefaults.standard.integer(forKey: "gn.mokSoriBangsik")
        let v = (0...2).contains(b) ? b : 0
        return (v == 2 && p.p.sori == nil) ? 0 : v
    }

    /// 다음 판(261201) 역 안 자리 이름 — 자봉 이름에 호선이 빠졌으면 붙임(「약수역 5번 출구」 → 「3호선 약수역 5번 출구」)
    private func yeokApMal(_ y: JeomYeok, _ ir: String) -> String {
        let n = ir.trimmingCharacters(in: .whitespaces)
        if y.hoseon.isEmpty || n.contains(y.hoseon) || !n.hasPrefix(y.ireum) { return n }
        return "\(y.hoseon) \(n)"
    }

    /// 다음 판(261201) 타고 내리는 곳(엘리베이터 내림·에스컬레이터 내림) — 타는 동안은 걸음이 멈춰 타는 곳과 같은 자리이므로,
    /// 타신 뒤 서 계시다가 다시 두 걸음을 걸으셨을 때만 내리는 곳을 말함(타자마자 「내리셨습니다」가 나오지 않게)
    private func naerimGidarim(_ p: Pyo) -> Bool {
        let nm = p.p.ireum
        guard nm == "엘리베이터 내림" || nm == "에스컬레이터 내림", let rt = rideTaT else { return false }
        if Date().timeIntervalSince(rt) > 90 { return false }   // 멈추지 않고 걸어 오르셨어도 1분 반 뒤에는 말함
        return rideBalSu < 2
    }

    private func yego(_ p: Pyo, _ ahead: Double, seoreun: Bool) -> String {
        if p.p.kind == "malgil" { return "" }   // 다음 판(자봉 5단계) 그린 이의 말은 그 자리에 와서만
        let nm = p.p.ireum
        let apm = seoreun ? "직진 \(georeum(ahead)) 뒤 " : (ahead < 3 ? "바로 앞 " : "\(georeum(ahead)) 앞 ")
        if nm.contains("꺾임") {
            if kkeokGakkai(p.i) { return "" }
            return seoreun ? "직진 \(georeum(ahead)) 뒤 \(jjok(nm)) 방향으로 꺾습니다." : "\(georeum(ahead)) 앞에서 \(jjok(nm)) 방향으로 꺾습니다."
        }
        if nm.contains("끝") { return "" }
        let m = ilMal(nm)
        if m.isEmpty { return "" }
        let cnt = (p.p.cnt ?? 0) > 0 && nm.contains("계단") ? " \(p.p.cnt!)칸입니다."
            : ((p.p.cnt ?? 0) > 0 && nm.contains("굽은 길 시작") ? " \(georeum(Double(p.p.cnt!) * (gil?.stride ?? bocok))) 이어집니다." : "")   // 2.109.0
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 계단은 오르내림·칸 수·묶음까지(바로 앞일 때만 길게, 서른 걸음 앞은 짧게)
        var t = gyedanIn(nm) ? apm + (seoreun ? cheotMal(gyedanSeol(p)) + "." : gyedanSeol(p)) : apm + m + "." + cnt
        if let h = p.p.mal, !h.isEmpty, !seoreun, mokSoriBangsik(p) != 2 { t += " " + h }   // 다음 판(261201) 그린 분 목소리만 고르셨으면 글 말은 뺌
        return t
    }

    private func jigeumPyoMal(_ p: Pyo) -> String {
        if p.p.kind == "malgil" { return "그린 분이 남긴 말입니다. " + (p.p.mal ?? "") }   // 다음 판(자봉 5단계)
        let nm = p.p.ireum
        if nm.contains("꺾임") {
            if kkeokGakkai(p.i) { return "" }
            dolgi(8)
            return "지금 \(jjok(nm)) 방향으로 도십시오."
        }
        // 2.109.0 굽은 길 — 꺾지 않고 길을 따라 조금씩 돎
        if nm.contains("굽은 길 시작") {
            return "여기서부터 \(gubeunSi(nm))천천히 굽습니다." + ((p.p.cnt ?? 0) > 0 ? " \(georeum(Double(p.p.cnt!) * (gil?.stride ?? bocok)))입니다." : "") + " 길을 따라 조금씩 도십시오."
        }
        if nm == "굽은 길 끝" { return "굽은 길이 끝납니다. " + daeumMalGil() }
        if nm.contains("건너기 끝") || nm.contains("횡단보도 끝") || nm.contains("건널목 끝") {
            if !geonneolOn { return "" }
            geonneolOn = false; geonneol = nil; S.gidarim = false
            return "다 건넜습니다. " + daeumMalGil()
        }
        if nm.contains("계단 끝") { return "계단 끝입니다. " + (munIeumMal(p) ?? daeumMalGil()) }   // 다음 판(261201) 끝 바로 뒤 타실 문
        if nm == "되돌아가는 곳" { dolgi(8); return "지금 뒤로 돌아서십시오. " + daeumMalGil() }   // 2.63.0
        // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉 2.500.0 새 표시 — 그 자리에서
        if nm == "막다른 길" {
            dolgi(8)
            mal("여기는 막다른 길입니다. 앞으로 길이 없습니다. 멈추십시오. " + daeumMalGil(), .gyeonggo)   // 끌 수 없는 경고
            return ""
        }
        if nm.hasSuffix("유턴") {
            dolgi(8)
            let ap0 = nm == "유턴" ? "지금 뒤로 돌아 유턴하십시오." : "지금 \(jjok(nm)) 방향으로 유턴하십시오."
            return ap0 + " " + (daeumGotMal(p) ?? daeumMalGil())
        }
        if nm == "점자블록 갈림" {
            // 2.516.18 넷째 과제 갈래길 가(이사장님 12-31 00시 09분 「1」, 두 폰 같음) — 가실 쪽부터 짧게, 나머지 갈래는 「갈림길 설명해 줘」라고 물으실 때만
            if let ga = p.p.garae, !ga.isEmpty { return "\(Int(nu[min(p.i, nu.count - 1)].rounded()))미터 자리 갈림길입니다. " + gasilJjokMal(ga, p.i) }
            return "점자블록 갈림길입니다. " + daeumMalGil()
        }
        if nm.hasPrefix("승강장 문 ") {
            let b = String(nm.dropFirst("승강장 문 ".count)).trimmingCharacters(in: .whitespaces)
            var m = "승강장 문 \(b)입니다."
            if let t = tasilMun() {
                if t.i == p.i && t.p.ireum == nm { m = "여기가 타실 승강장 문 \(b)입니다." }
                else if t.i > p.i {
                    let n = pyo.filter { $0.i > p.i && $0.i <= t.i && $0.p.ireum.hasPrefix("승강장 문 ") }.count
                    let tb = String(t.p.ireum.dropFirst("승강장 문 ".count)).trimmingCharacters(in: .whitespaces)
                    m = "승강장 문 \(b). \(JeomEngine.goyu(n) ?? String(n)) 문 더 가시면 \(tb)입니다."
                }
            }
            if let bang = p.p.bangmyeon, !bang.isEmpty, !bangMalHam { bangMalHam = true; m += " \(bang)." }
            return m
        }
        if nm == "엘리베이터 탐" {
            rideTaT = Date(); rideBalSu = 0; rideMeom = false
            let cheung = pyo.sorted(by: { $0.i < $1.i }).filter { $0.i >= p.i }.prefix(4).first { JeomEngine.cheungIn($0.p.ireum) }?.p.ireum
            return "엘리베이터 타는 곳입니다." + (cheung != nil ? " 타신 뒤 \(cheung!)에서 내리십시오." : "") + " 내리셔서 걸으시면 다시 안내합니다."
        }
        if nm == "엘리베이터 내림" { return "엘리베이터에서 내리셨습니다. " + (munIeumMal(p) ?? daeumMalGil()) }
        if nm == "에스컬레이터 올라감" || nm == "에스컬레이터 내려감" {
            rideTaT = Date(); rideBalSu = 0; rideMeom = false
            return "지금 \(nm.hasSuffix("올라감") ? "올라가는" : "내려가는") 에스컬레이터입니다. 손잡이를 잡으십시오. 내리셔서 걸으시면 다시 안내합니다."
        }
        if nm == "에스컬레이터 내림" { return "에스컬레이터 끝입니다. " + (munIeumMal(p) ?? daeumMalGil()) }
        if nm == "지하철 개찰구" { return "지금 개찰구입니다." }
        if nm == "기둥" { return "지금 기둥이 있습니다. 지팡이로 확인하십시오." }
        if nm == "길 폭 좁음" { return "여기부터 길 폭이 좁습니다." }
        if nm == "길 폭 보통" { return "여기부터 길 폭이 보통입니다." }
        if nm == "길 폭 넓음" { return "여기부터 길 폭이 넓습니다." }
        if nm.contains("횡단보도") || nm.contains("건널목") {
            var kkeut: Pyo?
            for q in pyo {
                let n2 = q.p.ireum
                guard n2.contains("건너기 끝") || n2.contains("횡단보도 끝") || n2.contains("건널목 끝") else { continue }
                if q.i > p.i && ap(p.i, q.i) <= 60 && (kkeut == nil || q.i < kkeut!.i) { kkeut = q }
            }
            let gil2 = kkeut.map { ap(p.i, $0.i) } ?? (p.p.dist ?? 0)
            var bangM = ""
            if let k = kkeut, let h = jigeumHead, let la = p.p.lat, let lo = p.p.lon, let kla = k.p.lat, let klo = k.p.lon {
                bangM = sigyeGak(chai(WichiEngine.bangwi(la, lo, kla, klo), h)) + "으로 "
            }
            S.gidarim = true; S.gidarimSu = 0
            geonneolOn = true
            if kkeut == nil { geonneol = (p.i, gil2 > 0 ? gil2 : 12) }
            let jeol = nm.contains("신호등 없는") ? "신호등 없는 건널목입니다. 멈추십시오. 차 소리를 잘 들으십시오. " : "건널목입니다. 멈추십시오. 신호등 상황을 확인하십시오. 길눈은 신호 색을 알지 못합니다. "
            let dwi = gil2 > 0 ? "건널목은 \(bangM)\(georeum(gil2))입니다." : "다 건너시면 알려 드립니다."
            mal(jeol + dwi, .gyeonggo)   // 건널목은 끌 수 없는 경고로
            return ""
        }
        if nm.contains("계단") { return "지금 " + gyedanSeol(p) }   // 다음 판(261201) 오르내림·칸 수·묶음·짧은 계단
        if nm.contains("오름턱") { return "지금 올라서는 턱입니다." }
        if nm.contains("내림턱") { return "지금 내려서는 턱입니다." }
        if nm == "오르막" { return "여기서부터 오르막입니다." }
        if nm == "내리막" { return "여기서부터 내리막입니다. 천천히 가십시오." }
        if nm.contains("점자블록 끊김") { return "여기서 점자블록이 끊깁니다. 지팡이로 길을 확인하며 가십시오." }
        if nm.contains("점자블록 있음") { return "여기서부터 점자블록이 있습니다. 발밑으로 따라가셔도 됩니다." }
        if nm.contains("점자블록 다시 이어짐") { return "여기서 점자블록이 다시 이어집니다." }
        if nm.contains("조심할 곳") { return "지금 조심할 곳입니다. 천천히 가십시오." }
        // 2.504.0 (이사장님 승인 2026-12-09 「1」) 자봉 새 표시 읽기
        if nm == "음향신호기 있는 곳" { return "지금 음향신호기가 있는 곳입니다. 신호기 울려 줘라고 말씀하시면 울립니다." }
        if nm == "차 드나드는 곳" { return "지금 차가 드나드는 곳입니다. 멈추고 차 소리를 들으신 뒤 건너십시오." }
        if nm == "볼라드" { return "지금 차 막는 기둥, 볼라드가 있습니다. 지팡이로 확인하며 지나가십시오." }
        if nm == "지하철 출입구" { return "지금 지하철 출입구입니다." }
        if nm == "화장실" { return "지금 화장실이 있는 곳입니다." }
        if nm == "쉴 곳" { return "지금 쉴 곳이 있는 곳입니다." }
        if nm.contains("꺾임") { return "지금 \(jjok(nm)) 방향으로 꺾으십시오." }
        return "지금 \(nm)입니다." + ((p.p.mal ?? "").isEmpty ? "" : " " + (p.p.mal ?? ""))
    }

    private func pyoBoda() {
        for n in pyo.indices {
            var p = pyo[n]
            if !p.near && naerimGidarim(p) { continue }   // 다음 판(261201)
            let naerim = p.p.ireum == "엘리베이터 내림" || p.p.ireum == "에스컬레이터 내림"
            // 지나온 것은 말하지 않음 — 위성이 앞질러 표시를 지나쳐도 8미터 안이면 지금 말함
            if p.i < idx - 1 && !(naerim && !p.near && rideTaT != nil) {
                if !p.near && ap(p.i, idx) <= max(8, acc) { p.said = true } else { p.said = true; p.near = true; pyo[n] = p; continue }
            }
            let ahead = ap(idx, p.i)
            if !p.said30 && !p.said && ahead > 0.7 * 13 && bocokSu(ahead) <= 30 {
                p.said30 = true
                let y = yego(p, ahead, seoreun: true)
                if !y.isEmpty && Date().timeIntervalSince(malT) >= 3 { mal(y) }
            }
            if !p.said && ahead <= 7.7 {
                p.said = true
                let y = yego(p, ahead, seoreun: false)
                if !y.isEmpty { mal(y) }
                // 2.55.0 목소리 따라 걷기 — 닿기 몇 걸음 앞에서 그린 자봉의 목소리 토막을 한 번(지나친 표시는 위에서 건너뜀)
                //   다음 판(261201) 「길눈 목소리만」을 고르셨으면 그린 분 목소리는 틀지 않음
                if let so = p.p.sori, mokSoriBangsik(p) != 1 { TomakDeutgi.shared.deutgi(so) }
            }
            if !p.near && ahead <= 3 {
                p.near = true
                pyo[n] = p
                if naerim { rideTaT = nil; rideBalSu = 0; rideMeom = false }
                var j = jigeumPyoMal(p)
                // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉이 확인 필요로 남긴 표시는 조심 말을 붙임
                if !j.isEmpty && p.p.hwaginPilyo == true { j += " 이 표시는 아직 확인이 필요합니다. 지팡이로 먼저 확인하십시오." }
                if !j.isEmpty { mal(jariHeurim ? "이 둘레입니다. " + j : j) }   // 2.509.0 자신이 없을 때는 딱 여기라고 하지 않음
                continue
            }
            pyo[n] = p
        }
    }

    // MARK: 다음 일

    private func daeumIl() -> (a: Double, mal: String)? {
        var best: (a: Double, mal: String)?
        for k in kkeoks where k.i > idx && k.i != dolgiMok?.k {
            let a = ap(idx, k.i)
            if a < 2 { continue }
            if best == nil || a < best!.a { best = (a, "\(sigyeGak(k.d))으로 꺾습니다") }
        }
        for p in pyo where p.i > idx {
            let a = ap(idx, p.i)
            if a < 2 { continue }
            let nm = p.p.ireum
            var m = ilMal(nm)
            if m.isEmpty && nm.contains("꺾임") && !kkeokGakkai(p.i) { m = "\(jjok(nm)) 방향으로 꺾습니다" }
            if m.isEmpty { continue }
            if best == nil || a < best!.a { best = (a, m) }
        }
        return best
    }

    /// "제대로 가고 있습니다" 뒤에 붙는 말 — 서른 걸음 안에 할 일이 있으면 nil(그때는 예고가 걸음 수로 말함)
    private func daeumMal() -> String? {
        guard let b = daeumIl() else { return bocokSu(namEun) > 30 ? "계속 직진하세요." : nil }
        if bocokSu(b.a) <= 30 { return nil }
        return "계속 직진하세요."
    }

    private func daeumMalGil() -> String {
        guard let b = daeumIl() else {
            return bocokSu(namEun) > 30 ? "계속 직진하세요." : "직진 \(georeum(namEun)) 가시면 목적지입니다."
        }
        if b.a < 4 { return "이어서 \(b.mal)." }
        if bocokSu(b.a) > 30 { return "계속 직진하세요." }
        return "직진 \(georeum(b.a)) 뒤 \(b.mal)."
    }

    // MARK: 도착

    private func dochak(munAp: String? = nil) {
        guard !dochakHam else { return }
        // 2.11.0 이어진 길의 가운데 구간 끝 — 알리고 곧장 다음 구간으로(손을 쓰지 않게)
        if jungganGugan {
            sseumNamgigi(kkeut: true)
            gilRaw = ""   // 다음 구간을 부르며 이 구간의 쓰임을 두 번 남기지 않게
            let nam = ieum.count - ieumIdx - 1
            ieumIdx += 1
            let da = ieum[ieumIdx]
            geumanSok(malHam: false)   // 2.12.0 이 구간을 닫아 다음 구간을 부르는 동안 헛도착·건너뜀이 없게
            SoriEngine.shared.sori(.doraom)
            mal("한 구간을 마쳤습니다. 남은 구간 \(nam)개, 이어서 안내합니다.")
            Girok.shared.namgi("jeom_ieum", ["id": da.id, "idx": ieumIdx])
            bulleoGeotgi(da.id, dwit: da.dwit, mok: ieumMok, ieumYuji: true)
            return
        }
        dochakHam = true
        NunGwanri.gamgi("jeom_dochak", georeumDo: true)   // 2.516.14
        if garikiBonaen != nil { WatchLink.shared.garikiBonae(nil); garikiBonaen = nil }   // 2.36.0 도착하면 손목 가리키기 쉼
        munOn = false
        ieogaJiugi()
        sseumNamgigi(kkeut: true)
        sigye?.invalidate(); sigye = nil
        umjik.stopAccelerometerUpdates()
        SoriEngine.shared.sori(.dochak)
        Jindong.dochak()
        YeojeongEngine.shared.danggyeBakkugi(.dochak)
        sangMal = munAp == nil ? "목적지에 닿았습니다." : "문 앞에 닿았습니다."
        let ap = !ieum.isEmpty ? "이어진 길을 모두 걸었습니다. " : ""
        if let t = munAp {
            mal(ap + t + " 따라 걷기를 마칩니다. 되돌아가시려면 되돌아가기 단추를 누르십시오.")
        } else {
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 지하철역 안 길은 자봉이 「여기가 끝」으로 찍은 자리 이름으로
            var mokMal = "목적지에 닿았습니다. "
            if let yg = yeokGil, let to = gil?.to, !to.isEmpty { mokMal = "\(yeokApMal(yg, to))에 닿았습니다. " }
            mal(ap + mokMal + "따라 걷기를 마칩니다. 되돌아가시려면 되돌아가기 단추를 누르십시오.")
        }
        Girok.shared.namgi("jeom_dochak", ["id": gilRaw, "mun": munAp != nil])
    }

    // MARK: 2.11.0 문까지(웹 munJunbi — 내 문 → 여러 번 확인된 문 → 한 번 찍힌 문)

    private func munJunbi() {
        munList = []; munSu = 0
        if !munOn { mun = nil; munIdx = 0 }
        guard pts.count >= 2, !jungganGugan else { return }
        if gil?.georeumJwa == true { return }   // 다음 판(261201) 걸음 좌표 길 — 위성 문 안내를 하지 않으므로 문을 찾지 않음(점지도 끝이 곧 도착)
        let kk = pts[pts.count - 1]
        let hubo: [JeomMun] = NaeMun.shared.mokrok.compactMap { m in
            let d = WichiEngine.geori(kk.lat, kk.lon, m.lat, m.lon)
            guard d <= 60 else { return nil }
            return JeomMun(lat: m.lat, lon: m.lon, ireum: m.ireum.isEmpty ? "내 문" : m.ireum, saengMal: "", bang: m.bang, jarye: 0, d: d, geul: m.geul ?? [])
        }
        munSeugi(hubo)
        munBeon += 1
        let beon = munBeon
        Task {
            guard let o = await Nas.get("mun.php", [("a", "near")] + Jeomjido.jari(kk.lat, kk.lon) + [("r", "60")]) else { return }
            let rows = (o["list"] as? [[String: Any]]) ?? (o["rows"] as? [[String: Any]]) ?? []
            await MainActor.run {
                guard beon == self.munBeon, self.gil != nil else { return }
                var h = hubo
                for x in rows {
                    guard let la = Chatgi.su(x["lat"]), let lo = Chatgi.su(x["lon"]), la != 0 else { continue }
                    if h.contains(where: { WichiEngine.geori($0.lat, $0.lon, la, lo) < 3 }) { continue }
                    let nm = Nas.gul(x["ireum"]).trimmingCharacters(in: .whitespaces)
                    h.append(JeomMun(lat: la, lon: lo, ireum: nm.isEmpty ? "문" : nm, saengMal: Nas.gul(x["saengMal"]),
                                     bang: Chatgi.su(x["bang"]), jarye: (Chatgi.su(x["doo"]) ?? 0) > 0 ? 1 : 2,
                                     d: WichiEngine.geori(kk.lat, kk.lon, la, lo)))
                }
                self.munSeugi(h)
            }
        }
    }

    private func munSeugi(_ h: [JeomMun]) {
        let s = h.sorted { Double($0.jarye) * 1000 + $0.d < Double($1.jarye) * 1000 + $1.d }
        munList = s
        munSu = s.count
        if !munOn { munIdx = 0; mun = s.first }
    }

    /// 문은 몇 시 방향, 몇 걸음 — 방향을 모르면 걸어 보시라고
    private func munMal(_ MU: JeomMun) -> String {
        guard let m = me else { return "" }
        let nm = MU.ireum
        let d = WichiEngine.geori(m.0, m.1, MU.lat, MU.lon)
        guard let h = jigeumHead else {
            return "\(nm)까지 \(georeum(d))입니다. 폰을 앞으로 든 채 한두 걸음 걸으시면 방향을 알려 드립니다."
        }
        var t = "\(nm)\(MalHagi.eun(nm)) \(sigyeGak(chai(WichiEngine.bangwi(m.0, m.1, MU.lat, MU.lon), h))), \(georeum(d))입니다."
        if let b = MU.bang { t += " 들어가는 쪽은 \(sigyeGak(chai(b, h)))입니다." }
        return t
    }

    /// 다른 문으로
    func dareunMun() {
        guard munOn, munList.count > 1 else { mal("다른 문이 없습니다."); return }
        munIdx = (munIdx + 1) % munList.count
        let MU = munList[munIdx]
        mun = MU
        munGakkaum = nil
        mal("다른 문으로 바꿉니다. " + munMal(MU))
    }

    // MARK: 2.11.1 이 길목은 어떻게 생겼습니까, 가까운 버스 정류장, 지나는 곳

    func gilmok() {
        if let m = gallimMal() { mal(m); return }   // 2.508.0 점지도에 갈래가 있는 길목이면 그것으로
        guard let jj = jigeumJari() else { mal("지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오."); return }
        let la = jj.0, lo = jj.1
        mal("길목을 살펴보는 중입니다.", .jeongbo)
        let h = Int(((gil?.georeumJwa == true ? (WichiEngine.shared.nachimban >= 0 ? WichiEngine.shared.nachimban : nil) : jigeumHead) ?? 0).rounded())   // 다음 판(261201) 걸음 좌표 방향은 땅 위 방위가 아님
        Task {
            let o = await Nas.get("ppyeodae.php", [("a", "gakkaun")] + Jeomjido.jari(la, lo) + [("head", String(h))])
            await MainActor.run {
                guard let o = o, (o["ok"] as? Bool) ?? false else { self.mal("길목을 살펴보지 못했습니다."); return }
                self.mal(Nas.gul(o["mal"]) + " " + Nas.gul(o["aljjik"]))
            }
        }
    }

    func beoseuJeongryujang() {
        guard let jj = jigeumJari() else { mal("지금 자리를 잡는 중입니다. 잠시만 기다려 주십시오."); return }
        let la = jj.0, lo = jj.1
        mal("가까운 버스 정류장을 찾는 중입니다.", .jeongbo)
        let h = Int(((gil?.georeumJwa == true ? (WichiEngine.shared.nachimban >= 0 ? WichiEngine.shared.nachimban : nil) : jigeumHead) ?? 0).rounded())   // 다음 판(261201) 걸음 좌표 방향은 땅 위 방위가 아님
        Task {
            let o = await Nas.get("beoseu.php", [("a", "gakkaun")] + Jeomjido.jari(la, lo) + [("head", String(h)), ("myeot", "3")])
            await MainActor.run {
                guard let o = o, (o["ok"] as? Bool) ?? false else { self.mal("정류장을 찾지 못했습니다."); return }
                self.mal(Nas.gul(o["mal"]) + " " + Nas.gul(o["aljjik"]))
            }
        }
    }

    private func jigeumJari() -> (Double, Double)? {
        // 다음 판(261201) 걸음 좌표 길을 걷는 중이면 me 는 실제 자리가 아님 — 길목·정류장 물음에는 폰이 아는 지금 자리를 씀(안내에는 쓰지 않음)
        if gil?.georeumJwa != true, let m = me { return m }
        if let w = WichiEngine.shared.jigeum { return (w.lat, w.lon) }
        return nil
    }

    private func juwiMalhagi(_ la: Double, _ lo: Double) {
        guard Seoljeong.shared.gilOn else { return }
        let now = Date()
        let pilyo = juwiCenter.map { WichiEngine.geori($0.0, $0.1, la, lo) > juwiBan * 0.6 } ?? true
        if (pilyo || juwiRows.isEmpty) && !juwiBadneun && now.timeIntervalSince(juwiBatT) > 15 {
            juwiBadneun = true
            juwiBatT = now
            var c = (la, lo), r = 300.0
            if let e = pts.last {
                c = ((la + e.lat) / 2, (lo + e.lon) / 2)
                r = min(900, max(150, (WichiEngine.geori(la, lo, e.lat, e.lon) / 2).rounded() + 150))
            }
            juwiCenter = c
            juwiBan = r
            Task {
                let o = await Nas.get("juwi2.php", Jeomjido.jari(c.0, c.1) + [("ban", String(Int(r)))])
                await MainActor.run {
                    self.juwiBadneun = false
                    guard let rows = o?["rows"] as? [[String: Any]] else { return }
                    self.juwiRows = rows.compactMap { x -> (ireum: String, jong: String, lat: Double, lon: Double, wi: Bool)? in
                        guard let a = Chatgi.su(x["lat"]), let b = Chatgi.su(x["lon"]) else { return nil }
                        return (Nas.gul(x["ireum"]), Nas.gul(x["jong"]), a, b, (x["wi"] as? Bool) ?? ((Chatgi.su(x["wi"]) ?? 0) > 0))
                    }
                }
            }
        }
        guard !juwiRows.isEmpty, now.timeIntervalSince(juwiEonje) >= 8, now.timeIntervalSince(malT) >= 3 else { return }
        if let j = juwiJari, WichiEngine.geori(j.0, j.1, la, lo) < 15 { return }
        let head = jigeumHead
        var wi: [(String, String)] = [], ap: [(String, String)] = [], oreun: [(String, String)] = [], oen: [(String, String)] = [], gakkai: [(String, String)] = []
        for r in juwiRows {
            let key = "\(r.ireum)|\(r.lat)|\(r.lon)"
            if juwiHan.contains(key) { continue }
            if WichiEngine.geori(la, lo, r.lat, r.lon) > 25 { continue }
            var rel: Double?
            if let h = head {
                let x = chai(WichiEngine.bangwi(la, lo, r.lat, r.lon), h)
                if abs(x) > 150 { continue }   // 뒤에 있는 것은 말하지 않음
                rel = x
            }
            juwiHan.insert(key)
            let nm = JeomEngine.juwiIreum(r.ireum)
            if r.wi { wi.append((nm, r.jong)) }
            else if let x = rel { if abs(x) <= 30 { ap.append((nm, r.jong)) } else if x > 0 { oreun.append((nm, r.jong)) } else { oen.append((nm, r.jong)) } }
            else { gakkai.append((nm, r.jong)) }
        }
        var jul: [String] = []
        if !wi.isEmpty { jul.append("조심하십시오. " + JeomEngine.juwiMukkgi(wi) + "입니다.") }
        if !oreun.isEmpty { jul.append("3시 방향에 " + JeomEngine.juwiMukkgi(oreun) + "입니다.") }
        if !oen.isEmpty { jul.append("9시 방향에 " + JeomEngine.juwiMukkgi(oen) + "입니다.") }
        if !ap.isEmpty { jul.append("앞에 " + JeomEngine.juwiMukkgi(ap) + "입니다.") }
        if !gakkai.isEmpty { jul.append("\(georeum(25)) 안에 " + JeomEngine.juwiMukkgi(gakkai) + "입니다. 방향은 확실하지 않습니다.") }
        guard !jul.isEmpty else { return }
        juwiEonje = now
        juwiJari = (la, lo)
        mal(jul.joined(separator: " "), .jeongbo)
    }

    /// 한글 이름 뒤에 붙은 영문 이름은 뗌
    static func juwiIreum(_ nm: String) -> String {
        let t = nm.trimmingCharacters(in: .whitespaces)
        guard t.range(of: "[가-힣]", options: .regularExpression) != nil else { return t }
        let x = t.replacingOccurrences(of: "\\s+[A-Za-z][A-Za-z0-9 .,'&\\-]*$", with: "", options: .regularExpression)
        return x.isEmpty ? t : x
    }

    /// 같은 갈래끼리 묶어 — "식당 3곳입니다. 가, 나, 다"
    static func juwiMukkgi(_ l: [(String, String)]) -> String {
        var cha: [String] = []
        var moum: [String: [String]] = [:]
        for (nm, jong) in l {
            if moum[jong] == nil { cha.append(jong); moum[jong] = [] }
            moum[jong]!.append(nm)
        }
        return cha.map { k -> String in
            let nn = moum[k] ?? []
            if nn.count == 1 { return k.isEmpty ? nn[0] : k + " " + nn[0] }
            return (k.isEmpty ? "" : k + " ") + "\(nn.count)곳입니다. " + nn.joined(separator: ", ")
        }.joined(separator: ". ")
    }

    // MARK: 2.11.1 앱이 꺼졌다 켜져도 이어 걷기 — 걷던 길을 폰에 적어 둠(3시간 안이면 이어 감)

    private struct IeogaGirok: Codable {
        let id: String
        let dwit: Bool
        let mok: Jangso?
        let ieum: [JeomGugan]
        let ieumIdx: Int
        let ttae: Date
    }
    private let ieogaKi = "gn.jeomIeoga"

    private func ieogaJeojang(_ id: String, _ dw: Bool, _ mok: Jangso?) {
        let g = IeogaGirok(id: id, dwit: dw, mok: mok ?? ieumMok, ieum: ieum, ieumIdx: ieumIdx, ttae: Date())
        if let d = try? JSONEncoder().encode(g) { UserDefaults.standard.set(d, forKey: ieogaKi) }
    }

    private func ieogaJiugi() { UserDefaults.standard.removeObject(forKey: ieogaKi) }

    /// 앱이 켜질 때 — 여정이 걷는 중이고 3시간 안에 걷던 점지도가 있으면 그 길로 이어 감
    func ieoGagi() {
        guard let d = UserDefaults.standard.data(forKey: ieogaKi),
              let g = try? JSONDecoder().decode(IeogaGirok.self, from: d) else { return }
        guard Date().timeIntervalSince(g.ttae) < 3 * 3600,
              let y = YeojeongEngine.shared.jigeum, y.danggye == .namEunGil else { ieogaJiugi(); return }
        // 2.12.6 걷던 점지도의 목적지가 지금 여정의 목적지와 다르면 잇지 않음(옛 길이 새 목적지를 덮어쓰던 것)
        if let m = g.mok, WichiEngine.geori(m.lat, m.lon, y.mokjeok.lat, y.mokjeok.lon) > 50 {
            ieogaJiugi()
            Girok.shared.namgi("jeom_ieoga_an", ["id": g.id])
            return
        }
        ieum = g.ieum
        ieumIdx = min(g.ieumIdx, max(0, g.ieum.count - 1))
        ieumMok = g.mok
        Girok.shared.namgi("jeom_ieoga", ["id": g.id])
        SoriEngine.shared.mal("하던 점지도 따라 걷기를 이어 갑니다.")
        bulleoGeotgi(g.id, dwit: g.dwit, mok: g.mok, ieumYuji: true)
    }

    // MARK: 2.11.0 함께 시험하기(곁의 자봉이 번호로 따라 봄)

    func hamkkeNureum() {
        if let b = hamkkeBunho {
            hamkkeKkeut(b)
            hamkkeBunho = nil
            mal("함께 시험을 마쳤습니다.")
            return
        }
        guard gil != nil else { mal("먼저 걸으실 길을 골라 따라 걷기를 시작해 주십시오. 그 뒤에 번호를 받으실 수 있습니다."); return }
        let id = gilRaw.replacingOccurrences(of: "|r", with: "")
        let mok = YeojeongEngine.shared.jigeum?.mokjeok.ireum ?? (gil?.to ?? "")
        let body: [String: Any] = ["gil": id, "dwit": dwit ? 1 : 0, "mok": mok]
        let sd = sedae
        Task {
            let o = await Nas.postJson("hamkke.php", [("a", "yeol")], body)
            await MainActor.run {
                if sd != self.sedae || self.gil == nil {   // 그사이 그만두셨으면 받은 번호를 닫음
                    if let o = o, (o["ok"] as? Bool) ?? false { self.hamkkeKkeut(Nas.gul(o["bunho"])) }
                    return
                }
                guard let o = o, (o["ok"] as? Bool) ?? false else { self.mal("번호를 받지 못했습니다. 잠시 뒤에 다시 눌러 주십시오."); return }
                let b = Nas.gul(o["bunho"])
                self.hamkkeBunho = b
                self.hamkkeT = .distantPast
                self.mal("함께 시험 번호는 \(b.map { String($0) }.joined(separator: " "))입니다. 곁의 자봉께 알려 주십시오.")
            }
        }
    }

    private func hamkkeKkeut(_ b: String) {
        Task { _ = await Nas.postJson("hamkke.php", [("a", "kkeut")], ["bunho": b]) }
    }

    private func hamkkeBonaegi() {
        guard let b = hamkkeBunho, Date().timeIntervalSince(hamkkeT) >= 2, !pts.isEmpty else { return }
        hamkkeT = Date()
        var mi = -1, mn = ""
        for p in pyo where p.i >= idx && (mi < 0 || p.i < mi) { mi = p.i; mn = p.p.ireum }
        if mi < 0 { mi = pts.count - 1; mn = "도착" }
        let body: [String: Any] = ["bunho": b, "tc": Int(Date().timeIntervalSince1970 * 1000), "idx": idx, "mi": mi, "mn": mn,
                                   "ws": ap(idx, mi), "su": S.stepSu, "bo": bocok, "acc": acc,
                                   "mal": String(SoriEngine.shared.majimak.prefix(100))]
        Task { _ = await Nas.postJson("hamkke.php", [("a", "sang")], body) }
    }

    // MARK: 걸린 자리(geollim.js)

    private func geollimSalpigi(_ la: Double, _ lo: Double) {
        if let j = geollimJari, WichiEngine.geori(j.0, j.1, la, lo) < 30 { return }
        geollimJari = (la, lo)
        Task {
            guard let o = await Nas.get("makhim.php", Jeomjido.jari(la, lo) + [("ban", "120")]),
                  let x = (o["rows"] as? [[String: Any]])?.first else { return }
            let m = Int(Chatgi.su(x["meter"]) ?? 999)
            guard m <= 60 else { return }
            let key = String(format: "%.4f_%.4f", Chatgi.su(x["lat"]) ?? 0, Chatgi.su(x["lon"]) ?? 0)
            await MainActor.run {
                guard self.gil != nil, !self.geollimHan.contains(key), Date().timeIntervalSince(self.geollimT) >= 15 else { return }
                self.geollimHan.insert(key)
                self.geollimT = Date()
                self.mal("\(m)미터 앞. " + Nas.gul(x["mal"]))
            }
        }
    }

    /// 여기 걸렸어요 — 다음 분께 알려 주기
    func geollimNamgigi() {
        guard let w = WichiEngine.shared.jigeum else { mal("지금 자리를 잡는 중입니다. 잠시 뒤에 다시 눌러 주십시오."); return }
        Task {
            let o = await Nas.get("jeom_db.php", [("a", "makhim"), ("kind", "beoseonam")] + Jeomjido.jari(w.lat, w.lon))
            await MainActor.run {
                if (o?["ok"] as? Bool) ?? false {
                    self.mal("여기가 걸리는 자리라고 남겼습니다. 다음에 오시는 분께 미리 알려 드리겠습니다. 고맙습니다.")
                } else {
                    self.mal("남기지 못했습니다. 잠시 뒤에 다시 해 주십시오.")
                }
            }
        }
    }

    private func makhimNamgigi(_ la: Double, _ lo: Double, _ d: Double) {
        if gil?.georeumJwa == true { return }   // 다음 판(261201) 걸음 좌표는 실제 자리가 아니라 남기지 않음
        let now = Date()
        guard now.timeIntervalSince(makhimT) >= 30 else { return }
        makhimT = now
        Task { _ = await Nas.get("jeom_db.php", [("a", "makhim"), ("kind", "beoseonam")] + Jeomjido.jari(la, lo) + [("dist", String(Int(d.rounded())))]) }
    }

    private func sseumNamgigi(kkeut: Bool) {
        guard !gilRaw.isEmpty, !gilRaw.hasPrefix("nae_") else { return }
        let secs = Int(Date().timeIntervalSince(sijakT))
        var q: [(String, String)] = [("a", "sseum"), ("gil", gilRaw), ("kind", "sigak"), ("secs", String(secs)),
                                     ("off", String(beoseoSu)), ("kkeut", kkeut ? "1" : "0")]
        if gil?.georeumJwa != true, let m = me { q += Jeomjido.jari(m.0, m.1) }   // 다음 판(261201) 걸음 좌표는 실제 자리가 아님
        Task { _ = await Nas.get("jeom_db.php", q) }
    }

    /// 함께 시험을 마쳐 확인된 점지도인가(hwakin_gil.json)
    static func hwakinDoen(_ id: String) async -> Bool {
        guard let o = await Nas.get("hwakin_gil.json", []) else { return false }
        return ((o["gil"] as? [Any]) ?? []).contains { Nas.gul($0) == id }
    }

    // MARK: 셈과 말

    /// 2.509.0 (261219 제기동 점검, 이사장님 지시) 옆으로 벗어남은 폰 나침반과 걸음으로 맞힐 수 없어 틀린 말이 폰마다 수백 번 나옴 — 말하지 않음(안드로이드와 같음)
    private static let geudumal = ["점지도 확인이 어렵습니다", "벗어났습니다", "비켜나십니다", "비켜나셨습니다", "점지도 위로 돌아오셨습니다"]
    private static let doepuri = ["목적지는 6시", "출발 쪽으로 가고 계십니다", "제자리에 계십니다", "안내 중입니다"]
    private var doepuriTtae: [String: Date] = [:]
    private func malgeoreugi(_ t: String) -> Bool {
        if JeomEngine.geudumal.contains(where: { t.contains($0) }) && !t.hasPrefix("낙상 주의 구간") { return true }
        guard let d = JeomEngine.doepuri.first(where: { t.hasPrefix($0) }) else { return false }
        if let j = doepuriTtae[d], Date().timeIntervalSince(j) < 60 { return true }
        doepuriTtae[d] = Date()
        return false
    }

    /// jjalbeun 벗어남처럼 짧게 하고 마는 말 — 자원봉사자 목소리를 끊지 않고 잠깐 멈췄다 이어 들려 드림. 위험한 말이면 목소리를 그침(2.516.18 여섯째 과제 경고 말 짧게(이사장님 12-31 01시 34분 「1」, 두 폰 같음))
    private func mal(_ t: String, _ g: MalGeup = .annae, jjalbeun: Bool = false) {
        if malgeoreugi(t) { return }
        // 2.135.0 시작 안내 전(길게는 6초)에는 걷는 안내를 쉼 — 경고는 늘
        if gil != nil, !sijakMalHam, g != .gyeonggo {
            if Date().timeIntervalSince(sijakT) < 6 { Girok.shared.namgi("jeom_mal_swim", ["m": String(t.prefix(40))]); return }
            sijakMalHam = true
        }
        let mokSori = TomakDeutgi.shared.naneunJung
        if mokSori { if g == .gyeonggo && !jjalbeun { TomakDeutgi.shared.meomchugi() } else { TomakDeutgi.shared.jamsi() } }
        SoriEngine.shared.mal(t, g)
        if mokSori && !(g == .gyeonggo && !jjalbeun) { TomakDeutgi.shared.ieoseo() }
        malT = Date()
        if gil != nil { Girok.shared.namgi("jeom_mal", ["m": String(t.prefix(60)), "su": S.stepSu, "jin": Int(S.jin ?? -1)]) }   // 2.63.0 들려 드린 말
    }

    /// 확신음 — 말하는 동안에는 쉬어 말과 겹치지 않게(벗어남 경고음은 늘)
    private func eum(_ j: SoriJong) {
        guard Seoljeong.shared.hwaksinEum else { return }
        switch j { case .beoseo, .bikyeo, .doraom: return; default: break }   // 2.509.0 옆으로 벗어남은 알리지 않음
        if SoriEngine.shared.bappeum { return }
        SoriEngine.shared.sori(j)
    }

    private func chai(_ a: Double, _ b: Double) -> Double {
        (a - b + 540).truncatingRemainder(dividingBy: 360) - 180
    }

    private func gakkaunJeom(_ la: Double, _ lo: Double) -> Int {
        var b = 0, bd = 1e9
        for (k, p) in pts.enumerated() {
            let d = WichiEngine.geori(la, lo, p.lat, p.lon)
            if d < bd { bd = d; b = k }
        }
        return b
    }

    /// 점지도를 따라 앞으로 몇 미터(from 점에서 to 점까지)
    private func ap(_ from: Int, _ to: Int) -> Double {
        guard to > from, from >= 0, to < nu.count else { return 0 }
        return nu[to] - nu[from]
    }

    /// 2.117.0 (261027-I71) 「횡단보도 어디야」 — 앞으로 남은 점지도 표시 가운데 그 갈래(건널목·계단)의 첫 것까지
    func apPyoMal(_ gal: String) -> String {
        guard georeoJung, !nu.isEmpty else { return "" }
        let jin = nu[min(idx, nu.count - 1)]
        let ki = gal == "건널목" ? ["횡단보도", "건널목"] : ["계단"]
        for q in pyo where q.i >= idx && !q.near {
            let nm = q.p.ireum
            guard ki.contains(where: { nm.contains($0) }), !nm.contains("끝") else { continue }
            let d = max(0, nu[min(q.i, nu.count - 1)] - jin)
            Girok.shared.namgi("gugan_mureum", ["gal": gal, "itda": true, "jeom": true])
            return "이 점지도에서 다음 \(gal)은 \(georeum(d)) 앞입니다. 닿기 전에 미리 알려 드립니다."
        }
        Girok.shared.namgi("gugan_mureum", ["gal": gal, "itda": false, "jeom": true])
        return "이 점지도에는 앞으로 남은 \(gal) 표시가 없습니다."
    }

    private func bocokSu(_ m: Double) -> Int { max(1, Int((m / bocok).rounded())) }

    /// 미터 → "스무 걸음", 아흔아홉 걸음이 넘으면 "약 80미터"
    private func georeum(_ m: Double) -> String {
        // 2.50.0 보폭을 재기 전에는 걸음 수 대신 미터로(틀린 걸음 수보다 안전, 이사장님 승인)
        if !Seoljeong.shared.bopokJaem { return "약 \(max(1, Int(m.rounded())))미터" }
        let n = bocokSu(m)
        if let g = JeomEngine.goyu(n) { return g + " 걸음" }
        return m >= 995 ? "약 " + Annae.geoMal(m) : "약 \(Int(m.rounded()))미터"   // 2.505.0 1킬로미터부터 킬로미터
    }

    static func goyu(_ n0: Int) -> String? {
        let n = max(1, n0)
        guard n <= 99 else { return nil }
        let il = ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉"]
        let sip = ["", "열", "스물", "서른", "마흔", "쉰", "예순", "일흔", "여든", "아흔"]
        let s = n / 10, i = n % 10
        if s == 2 && i == 0 { return "스무" }
        return sip[s] + il[i]
    }

    static func georeumSu(_ n: Int) -> String {
        n <= 10 ? (goyu(n) ?? "\(n)") + " 걸음" : "\(n)걸음"
    }

    private func georiMal(_ m: Double) -> String {
        if m < 3 { return "바로 앞" }
        return georeum(m)   // 2.505.0 미터와 걸음을 함께 말하지 않음(이사장님 원칙 12-18)
    }

    /// 꺾는 각도(오른쪽이 +) → "3시 방향"
    /// 2.38.0 돌 쪽 각도를 시계 숫자로(진동 무늬 고르기)
    private func sigyeSu(_ d: Double) -> Int {
        var h = Int((d / 30).rounded())
        if h <= 0 { h += 12 }
        if h > 12 { h -= 12 }
        if abs(d) > 150 { h = 6 }
        return h
    }

    /// 2.505.0 (이사장님 근본 원칙 2026-12-18) 갈림길 — 길의 실제 방향은 그대로 두고, 부르는 시계 방향만 지금 몸이 향한 쪽에 맞춰 바꿈.
    ///   갈래의 시(si)는 그린 이가 걷던 쪽(길의 방향)이 12시. 지금 향한 쪽을 모르면 걷던 쪽 기준 그대로
    /// 2.516.18 넷째 과제 갈래길 가(이사장님 12-31 00시 09분 「1」, 두 폰 같음) 갈림길에서 가실 쪽 — 열 미터 안에서 꺾으면 꺾는 쪽, 아니면 곧은 쪽의 갈래 이름을 붙임
    private func gasilJjokMal(_ ga: [JeomGarae], _ i: Int) -> String {
        var dol: (a: Double, si: Int)?
        for k in kkeoks where k.i >= i {
            let a = k.i > idx ? ap(idx, k.i) : 0
            if a <= 10, dol == nil || a < dol!.a { dol = (a, sigyeSu(k.d)) }
        }
        for q in pyo where q.i >= i && q.p.ireum.contains("꺾임") && !kkeokGakkai(q.i) {
            let a = q.i > idx ? ap(idx, q.i) : 0
            if a <= 10, dol == nil || a < dol!.a { dol = (a, Int(jjok(q.p.ireum).dropLast()) ?? 9) }
        }
        let bs = JeomGarae.bangsik
        let g = JeomEngine.gasilJjok(ga.map { ($0.si, $0.malGal(bs)) }, dol?.si, garaeCha(i))
        let doraseom = abs(garaeCha(i)) > 45   // 몸이 길에서 많이 돌아서 계시면 「꺾습니다·직진」 대신 「가십시오」
        var kkori = ""
        let n = UserDefaults.standard.integer(forKey: "gn.galMutgiSu")
        if n < 3 { UserDefaults.standard.set(n + 1, forKey: "gn.galMutgiSu"); kkori = " 다른 방향은 갈림길 설명해 줘라고 물으십시오." }
        let kkeokMal: String = doraseom ? "가십시오." : "꺾습니다."
        let jikMal: String = doraseom ? "가십시오." : "직진하세요."
        let b = daeumIl()
        if let d = dol {
            if let x = b, x.a + 1 < d.a { return "\(daeumMalGil()) 그다음 \(g)으로 \(kkeokMal)\(kkori)" }
            let apMal: String = d.a < 4 ? "이어서" : "직진 \(georeum(d.a)) 뒤"
            return "\(apMal) \(g)으로 \(kkeokMal)\(kkori)"
        }
        let meolda = b == nil ? bocokSu(namEun) > 30 : bocokSu(b!.a) > 30
        if meolda { return "\(g)으로 \(jikMal)\(kkori)" }
        return "\(g)입니다. \(daeumMalGil())\(kkori)"
    }
    /// 가실 쪽을 「9시 방향, 제기사거리 쪽」으로 — 몸이 길에서 조금(45도 안) 틀어진 것은 길 방향 그대로, 많이 돌아서 계시면 지금 향한 쪽에 맞춤
    static func gasilJjok(_ ga: [(Int, String)], _ dolSi: Int?, _ cha: Double) -> String {
        let si = dolSi ?? 12
        func cha12(_ a: Int) -> Int { let c = abs(a % 12 - si % 12); return min(c, 12 - c) }
        let nm = ga.filter { cha12($0.0) <= 1 && (si == 12 || $0.0 != 12) }.min { cha12($0.0) < cha12($1.0) }?.1
        let s = abs(cha) <= 45 ? si : garaeDolligi([(si, "")], cha)[0].0
        let jj = garaeJjok(s)
        guard let n = nm, !n.isEmpty else { return jj }
        return jj + ", " + (n.hasSuffix("쪽") ? n : n + " 쪽")
    }
    /// 2.508.0 (이사장님 승인 2026-12-18) 길목에 서서 물으실 때 — 지금 향한 쪽에 맞춰 그 길목의 갈래를 다시 말함. si 를 주면 그쪽만. 스무 미터 안에 길목이 없으면 nil
    func gallimMal(_ si: Int? = nil) -> String? {
        guard gil != nil, me != nil else { return nil }
        var g: (Double, Pyo)?
        for p in pyo { if let ga = p.p.garae, !ga.isEmpty { let d = ap(min(idx, p.i), max(idx, p.i)); if d <= 20, g == nil || d < g!.0 { g = (d, p) } } }
        guard let x = g, let ga = x.1.p.garae else { return nil }
        let l = garaeJigeum(ga, x.1.i)
        let modu = "지금 향하신 쪽에서 " + l.map { JeomEngine.garaeJjok($0.0) + " " + $0.1 }.joined(separator: ", ") + "입니다."
        guard let s = si else { return modu }
        if let h = l.first(where: { $0.0 % 12 == s % 12 }) ?? l.first(where: { let c = abs($0.0 % 12 - s % 12); return min(c, 12 - c) == 1 }) {
            return JeomEngine.garaeJjok(h.0) + "은 \(h.1)입니다."
        }
        return "\(s)시 방향에는 이 길목에서 이어지는 길이 없습니다. " + modu
    }
    private func garaeJigeum(_ ga: [JeomGarae], _ i: Int) -> [(Int, String)] {
        let bs = JeomGarae.bangsik
        return JeomEngine.garaeDolligi(ga.map { ($0.si, $0.malGal(bs)) }, garaeCha(i))
    }
    /// 갈림길에 닿은 길의 방향과 지금 향한 쪽의 차이(도). 모르면 0
    private func garaeCha(_ i: Int) -> Double {
        var gil0: Double? = nil
        if i > 0, i < pts.count {   // 갈림길에 닿을 때까지의 길 방향(4미터쯤 앞에서)
            var k = i - 1
            while k > 0 && WichiEngine.geori(pts[k].lat, pts[k].lon, pts[i].lat, pts[i].lon) < 4 { k -= 1 }
            if WichiEngine.geori(pts[k].lat, pts[k].lon, pts[i].lat, pts[i].lon) >= 1 { gil0 = WichiEngine.bangwi(pts[k].lat, pts[k].lon, pts[i].lat, pts[i].lon) }
        }
        return (gil0 != nil && jigeumHead != nil) ? chai(gil0!, jigeumHead!) : 0
    }
    /// 갈래의 시를 cha 도(길 방향 − 지금 향한 쪽) 만큼 돌려 시계 차례로 — 두 앱 공통 시험 문제(sihum/banghyang.json)로 검사
    static func garaeDolligi(_ ga: [(Int, String)], _ cha: Double) -> [(Int, String)] {
        ga.map { x -> (Int, String) in
            let d = (Double(x.0 % 12) * 30 + cha + 720).truncatingRemainder(dividingBy: 360)
            let h = Int((d / 30).rounded()) % 12
            return (h == 0 ? 12 : h, x.1)
        }.sorted { ($0.0 % 12) < ($1.0 % 12) }
    }
    static func garaeJjok(_ si: Int) -> String { si == 6 ? "뒤쪽" : "\(si)시 방향" }

    private func sigyeGak(_ d: Double) -> String {
        var h = Int((d / 30).rounded())
        if h <= 0 { h += 12 }
        if h > 12 { h -= 12 }
        // 2.143.0 (261126 이사장님 「6시 방향 같은 맞지 않는 말은 쓰지 않는다」) 뒤는 「뒤쪽」으로
        if abs(d) > 150 || h == 6 { return "뒤쪽" }
        return "\(h)시 방향"
    }

    private func siMal(_ la: Double, _ lo: Double) -> String {
        guard let h = jigeumHead, let m = me else { return "" }
        return ", \(WichiEngine.sigyeBanghyang(jeongmyeon: h, mokpyo: WichiEngine.bangwi(m.0, m.1, la, lo)))시 방향"
    }
}
