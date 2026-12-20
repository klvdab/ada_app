// 2.40.0 (261003-T1, 이사장님 지시 "지하철을 타면 자동으로 걷는지 버스인지 자동차인지 지하철인지 알아챌 수 있는 능력은 되는 거 아니니")
// 탈것 저절로 알아채기 — 위성 빠르기에만 기대지 않고 폰의 움직임 감지기(걷기·탈것·멈춤)와 기압계(땅속으로 내려감·올라옴)를 함께 씀
// 2026-10-03 공덕 이마트 다녀오신 기록에서 찾은 잘못:
//   ① 사무실 지하에서 위성이 흔들려 빠르기가 크게 잡힌 채 남아 "벌써 차를 타고 가는 중"으로 알고 역 입구까지 걷는 안내를 건너뜀
//   ② 땅속에서는 위성이 없어 타고 가는 것을 알아채지 못함
// 이제:
//   걷기 15초 → 걸음(묵은 "차" 판단을 바로 지움)
//   탈것 20초 → 땅속이거나(기압으로 내려간 뒤) 위성이 30초 넘게 끊겼거나 역 200미터 안에서 탔으면 지하철
//              2.60.0 역 200미터는 위성이 좋지 않을 때만, 위성 끊김은 땅 위에서 차로 알아채기 전에만, 콜 배차 뒤에는 차로 못 박음
//              땅 위에서 버스 정류장 25미터 안에서 두 번 넘게 섰다 떠나면 버스, 아니면 차
//   멈춤 — 앞선 판단을 그대로 둠(신호 대기·역 정차)
//   2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 땅속은 내려가는 동안 걸음이 늘어야(승강기 빼냄), 30분 넘게 위성·탈것 없으면 땅속 판단 지움,
//              역 근처 판단은 이번에 타고 처음 판단할 때만, 여정 끝·하던 일 멈춤 때 처음부터(saeroSijak), 바로잡으신 탈것을 받음(barojapgi)
import CoreMotion
import Combine
import Foundation

final class TalgeotGamji: ObservableObject {
    static let shared = TalgeotGamji()

    private let hwal = CMMotionActivityManager()
    private let gap = CMAltimeter()

    /// 움직임으로 알아챈 탈것
    @Published private(set) var chujeong: Talgeot = .georeum
    /// 땅속에 있음(기압으로 내려간 뒤 아직 땅 위로 나오지 않음)
    @Published private(set) var jiha = false
    private(set) var jihaTtae: Date?
    /// 땅속으로 내려가기 직전의 땅 위 자리(지하철 길을 찾을 때 씀)
    private(set) var jisangJari: Wichi?
    /// 탈것이 움직이기 시작한 때의 자리
    private(set) var chaSijakJari: Wichi?
    /// 지금 움직임: 걸음, 탈것, 멈춤, 모름
    private(set) var jigeumUmjigim = "모름"
    /// 탈것 안에서 섰다 떠난 때(지하철 역 세기에 씀)
    let seotdaTteonam = PassthroughSubject<TimeInterval, Never>()

    private var dolgo = false
    private var georeumSijak: Date?
    private var chaSijak: Date?
    private var meomchumSijak: Date?
    private var yeokGeuncheo = false
    private var jeongryujangSeom = 0
    private var gido: [(Date, Double)] = []
    private var jihaMin = 0.0
    /// 2.59.0 (261009-I13, 이사장님 승인) 마지막으로 걸은 때 — 걸어서 내려간 때만 땅속으로 봄
    private var majimakGeoreum: Date?
    /// 2.60.0 마지막으로 탈것이 움직인 때 — 새 목적지를 정할 때 묵은 판단을 지울지 가림
    private(set) var majimakTalgeot: Date?
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 기압을 받을 때마다 남기는 만보기 걸음 — 내려가는 동안 걸음이 늘었는지 봄(승강기는 걸음이 없음)
    private var gidoGeoreum: [(Date, Int)] = []
    /// 2.61.0 만보기 걸음이 마지막으로 늘어난 때
    private var georeumNeuneunTtae: Date?
    private var gidoJeonGeoreum = -1
    // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걷기를 알아챈 때들(georeumHwalTtae)로 내려가는 동안 걸었는지 보던 것은 뺌 —
    //   알림이 늦게 오면 Date()로 남긴 때가 어긋나고 안드로이드에는 없던 것. 대신 내려간 빠르기(아래 gidoBatda)로 가림
    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걸어 내려간 채로 머물기 시작한 때 — 10초 넘게 머물러야 땅속으로 봄(안드로이드와 같음)
    private var naeryeogaTtae: Date?

    var sseulSuItda: Bool { CMMotionActivityManager.isActivityAvailable() }

    func sijak() {
        guard !dolgo else { return }
        dolgo = true
        if CMMotionActivityManager.isActivityAvailable() {
            hwal.startActivityUpdates(to: OperationQueue.main) { [weak self] a in
                guard let self = self, let a = a, a.confidence != .low else { return }
                self.hwalBatda(a)
            }
        }
        if CMAltimeter.isRelativeAltitudeAvailable() {
            gap.startRelativeAltitudeUpdates(to: OperationQueue.main) { [weak self] d, _ in
                guard let self = self, let d = d else { return }
                self.gidoBatda(d.relativeAltitude.doubleValue)
            }
        }
    }

    /// 위성이 제대로 잡히는가(최근 15초 안에 오차 30미터 안)
    static var wiseongJoeum: Bool {
        guard let t = WichiEngine.shared.majimakWiseong, Date().timeIntervalSince(t) < 15 else { return false }
        // 2.105.0 (261024-I59) 와이파이로 짐작한 자리는 위성이 좋다고 보지 않음 — 지하철 안에서 「땅 위로 나왔다」로 잘못 알던 일
        guard let j = WichiEngine.shared.jigeum, !j.jjimjakWon else { return false }
        return j.ochae <= 30
    }

    private static var wiseongEopseum: Bool {
        guard let t = WichiEngine.shared.majimakWiseong else { return true }
        return Date().timeIntervalSince(t) > 30
    }

    // MARK: 위성 빠르기로 바로(2.514.0)

    private var sokdoAp: (Date, Double, Double)?
    private var sokdoSu = 0
    private(set) var ppareunTtae: Date?
    /// 2.514.0 (261220, 이사장님 22시 57분 「차가 출발을 했는데도 차에 탄 건지 걷는 건지를 구별하지 못했는데」) —
    ///   움직임 감지기의 20초를 기다리지 않고, 위성 빠르기가 사람이 걷는 빠르기를 넘으면(시속 16킬로미터) 곧바로 탈것으로 봄.
    ///   위성이 튀어 빠르게 보이는 것은 거름 — 오차 25미터 안, 짐작 자리 아님, 3초 넘게 떨어진 두 자리 사이를 실제로도 그만큼 옮겨 간 것이 두 번 이어져야
    func sokdoBoda(_ w: Wichi) {
        let now = Date()
        guard !jiha, !w.georeumChu, !w.jjimjakWon, w.ochae > 0, w.ochae <= 25, now.timeIntervalSince(w.ttae) < 5 else { return }
        guard w.sokdo >= 4.5 else { sokdoSu = 0; sokdoAp = (now, w.lat, w.lon); return }
        guard let a = sokdoAp else { sokdoAp = (now, w.lat, w.lon); return }
        let dt = now.timeIntervalSince(a.0)
        guard dt >= 3 else { return }
        sokdoAp = (now, w.lat, w.lon)
        guard dt <= 15, WichiEngine.geori(a.1, a.2, w.lat, w.lon) / dt >= 3.5 else { sokdoSu = 0; return }
        sokdoSu += 1
        guard sokdoSu >= 2 else { return }
        ppareunTtae = now
        majimakTalgeot = now
        georeumSijak = nil
        jigeumUmjigim = "탈것"
        if chujeong == .georeum {
            if chaSijak == nil { chaSijak = now; chaSijakJari = w }
            pandan("위성 빠르기 시속 \(Int(w.sokdo * 3.6))")
        }
    }

    // MARK: 움직임

    private func hwalBatda(_ a: CMMotionActivity) {
        let now = Date()
        if !jiha && TalgeotGamji.wiseongJoeum { jisangJari = WichiEngine.shared.jigeum }
        // 2.514.0 위성으로 빠르게 달리는 중이면 폰이 흔들려 「걸음」으로 잡힌 것은 버림(차 안에서 폰을 만지실 때)
        if (a.walking || a.running) && !a.automotive, let p = ppareunTtae, now.timeIntervalSince(p) < 6 { return }
        if (a.walking || a.running) && !a.automotive {
            jigeumUmjigim = "걸음"
            majimakGeoreum = now
            chaSijak = nil
            meomchumSijak = nil
            if georeumSijak == nil { georeumSijak = now }
            if let g = georeumSijak, now.timeIntervalSince(g) >= 15, chujeong != .georeum {
                jeongryujangSeom = 0
                yeokGeuncheo = false
                bakkugi(.georeum, "걷기 15초")
            }
            jihaHwagin()
        } else if a.automotive && !a.stationary && seukeolInga(now) {
            // 2.502.0 (261206) 에스컬레이터 — 12-06 12시 5분 불광역에서 내려 에스컬레이터로 올라가시는데 「탈것 20초, 역 근처에서 탐」으로
            //   지하철을 다시 타신 것으로 보던 일(이사장님 「에스컬레이터 탄 거 감지 안 돼」). 걸음 없이 기압이 고르게 오르내리면 에스컬레이터로 보고 탈것으로 세지 않음
            // 2.509.0 차를 세던 때(chaSijak)는 지우지 않음 — 에스컬레이터가 아니었으면 곧바로 차로 알아챔. 정말 에스컬레이터면 내려 걸으실 때 지워짐
            georeumSijak = nil
        } else if a.automotive && !a.stationary {
            jigeumUmjigim = "탈것"
            majimakTalgeot = now
            georeumSijak = nil
            if let m = meomchumSijak {
                let t = now.timeIntervalSince(m)
                meomchumSijak = nil
                // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걸음으로 본 채 1분 넘게 멈춰 있었으면 묵은 탈것 시작 때를 버림(안드로이드와 같음)
                //   — 예전에는 한참 전의 흔들림이 남아 다시 움직이자마자 「탈것 20초」로 판단했음
                if t > 60 && chujeong == .georeum { chaSijak = nil }
                if t >= 5 && t <= 120 { meomchumKkeut(t) }
            }
            if chaSijak == nil {
                chaSijak = now
                chaSijakJari = WichiEngine.shared.jigeum
                yeokGeuncheoBoda()
            }
            if let c = chaSijak, now.timeIntervalSince(c) >= 20 { pandan("탈것 20초") }
        } else if a.stationary {
            jigeumUmjigim = "멈춤"
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 걸음으로 본 채 1분 넘게 멈춰 있으면 묵은 탈것 시작 때를 버림(안드로이드와 같음)
            if chaSijak != nil, let m = meomchumSijak, now.timeIntervalSince(m) > 60, chujeong == .georeum { chaSijak = nil }
            if (chujeong != .georeum || chaSijak != nil) && meomchumSijak == nil { meomchumSijak = now }
        }
    }

    /// 탈것이 섰다가 다시 떠남 — 땅 위면 버스 정류장인지 봄, 지하철이면 역 세기에 알림
    private func meomchumKkeut(_ t: TimeInterval) {
        seotdaTteonam.send(t)
        guard chujeong != .jihacheol, !jiha, TalgeotGamji.wiseongJoeum, let w = WichiEngine.shared.jigeum else { return }
        Task {
            let l = await Beoseu.gakkaun(w.lat, w.lon) ?? []
            let gakkaum = l.contains { WichiEngine.geori(w.lat, w.lon, $0.lat, $0.lon) <= 25 }
            await MainActor.run {
                if gakkaum { self.jeongryujangSeom += 1 }
                // 2.67.0 (261013-I21, 이사장님 승인 2026-10-13) 콜로 부른 차를 타신 뒤에는 내리실 때까지 버스로 바꾸지 않음
                //   (10월 12·13일 복지콜·나비콜 안에서 신호에 설 때마다 「정류장 섬」으로 버스와 차를 오가던 일)
                if self.chujeong == .cha && self.jeongryujangSeom >= 2 && !ChaBureugi.shared.chaGojeong { self.bakkugi(.beoseu, "정류장 \(self.jeongryujangSeom)번 섬") }
            }
        }
    }

    /// 2.60.0 새 목적지를 정할 때 — 30초 안에 탈것이 움직이지 않았으면 묵은 탈것 판단(지하철 등)을 지움
    ///   (2026-10-09 남산: 25분 전 잘못 본 "지하철"이 남아 길 위에서 목적지를 정할 때마다 "열차가 움직이는 것 같습니다")
    func saeYeojeong() {
        let umjigimNa = majimakTalgeot.map { Date().timeIntervalSince($0) < 30 } ?? false
        guard !umjigimNa, !jiha, chujeong != .georeum else { return }
        if chujeong == .cha && ChaBureugi.shared.chaGojeong { return }   // 콜 차 안에서 신호 대기 중일 수 있음
        chaSijak = nil
        meomchumSijak = nil
        yeokGeuncheo = false
        jeongryujangSeom = 0
        bakkugi(.georeum, "새 목적지 — 묵은 판단 지움")
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 여정을 끝내거나 하던 일을 멈출 때 — 묵은 탈것 판단을 모두 지우고 처음부터
    ///   (땅속 판단은 위성이 잘 잡힐 때만 지움)
    func saeroSijak() {
        // 2.514.0 (12-20 21시 5분 한강로 — 시속 44킬로미터로 달리는 차 안에서 안내를 멈췄다 다시 시작하자 걷는 것으로 되돌리던 일) 지금 달리는 중이면 탈것 판단은 그대로 둠
        if let m = majimakTalgeot, Date().timeIntervalSince(m) < 60, jigeumUmjigim != "걸음", chujeong == .cha || chujeong == .beoseu {
            Girok.shared.namgi("talgeot_dugi", ["talgeot": chujeong.rawValue])
            return
        }
        chaSijak = nil
        meomchumSijak = nil
        yeokGeuncheo = false
        jeongryujangSeom = 0
        if jiha && TalgeotGamji.wiseongJoeum {
            jiha = false
            gido.removeAll()
            Girok.shared.namgi("jiha_naom", ["wiseong": true, "kkadak": "새로 시작"])
        }
        if chujeong != .georeum { bakkugi(.georeum, "새로 시작 — 여정 끝·하던 일 멈춤") }
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 이용자가 탈것을 바로잡으심 — 판단만 그 탈것으로 맞춤(안내 바꾸기는 AnnaeEngine 이 이미 함)
    func barojapgi(_ t: Talgeot) {
        if t == .georeum {
            chaSijak = nil
            meomchumSijak = nil
            yeokGeuncheo = false
            jeongryujangSeom = 0
        }
        if t != chujeong { bakkugi(t, "이용자가 바로잡음") }
    }

    /// 2.61.0 15초 넘게 걷고 있는가(앱을 다시 켠 뒤 지하철 안내를 마칠지 볼 때)
    var georeum15cho: Bool {
        guard jigeumUmjigim == "걸음", let g = georeumSijak else { return false }
        return Date().timeIntervalSince(g) >= 15
    }

    private func yeokGeuncheoBoda() {
        yeokGeuncheo = false
        guard let w = (jiha ? jisangJari : nil) ?? chaSijakJari ?? jisangJari else { return }
        Task {
            let d = await JihacheolEngine.gakkaunYeokGeori(w.lat, w.lon)
            await MainActor.run { self.yeokGeuncheo = (d ?? 9999) <= 200 }
        }
    }

    private func pandan(_ kkadak: String) {
        // 2.105.0 (261024-I59, 이사장님 지시 2026-10-24) 이용자가 바로잡아 주신 탈것은 타고 가시는 동안 길눈이 저절로 바꾸지 않음
        //   (19시 38분 지하철로 바로잡아 주셨는데 2분 뒤 「탈것 20초」로 차로 되돌려 「멈춰 있습니다」를 15분 하던 일)
        if let y = YeojeongEngine.shared.jigeum, y.barojabeum, y.danggye == .taneunJung, y.talgeot != .georeum {
            if chujeong != y.talgeot { bakkugi(y.talgeot, kkadak + ", 바로잡으신 탈것 지킴") }
            return
        }
        let t: Talgeot
        // 2.60.0 (261009-I14, 이사장님 승인 2026-10-09 남산 — 약수역 위 댁 앞에서 복지콜을 탔는데 "지하철을 타신 것 같습니다")
        //   ① 콜을 불러 배차된 뒤(3시간 안, 아직 내리지 않음)에는 땅속으로 내려가지 않는 한 차로 못 박음
        //   ② 역 200미터 안에서 탔다는 것만으로는 지하철로 보지 않음 — 위성이 좋지 않을 때만 셈
        //   ③ 땅 위에서 차로 알아챈 뒤에는 터널·가방 속처럼 위성만 끊겨도 지하철로 바꾸지 않음(땅속으로 내려갔을 때만)
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 콜 차 못 박기는 땅속이라는 것만으로는 풀지 않고, 땅속(위성 없음)에서 탈것이 실제로 20초 넘게 움직일 때(지하철) 풂
        //   (11층 댁에서 승강기로 지하 사무실에 내려가 몇 걸음 걸으신 것만으로 콜 차 못 박기가 풀리던 일)
        if jiha && !TalgeotGamji.wiseongJoeum && ChaBureugi.shared.chaGojeong { ChaBureugi.shared.kolPulgi("jiha_talgeot") }
        let kolCha = ChaBureugi.shared.chaGojeong && !jiha
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 역 근처에서 탔다는 것은 이번에 타고 처음 판단할 때만 — 차·버스로 본 뒤에는(터널 등) 다시 쓰지 않음
        let yeok = yeokGeuncheo && !TalgeotGamji.wiseongJoeum && chujeong != .cha && chujeong != .beoseu
        let wiseongMan = TalgeotGamji.wiseongEopseum && chujeong != .cha && chujeong != .beoseu
        if kolCha {
            t = .cha
        } else if jiha || wiseongMan || yeok {
            t = .jihacheol
        } else if jeongryujangSeom >= 2 && !ChaBureugi.shared.chaGojeong {
            t = .beoseu
        } else if chujeong == .beoseu {
            t = .beoseu
        } else {
            t = .cha
        }
        if t != chujeong { bakkugi(t, kkadak + (jiha ? ", 땅속" : "") + (yeok ? ", 역 근처에서 탐" : "") + (kolCha ? ", 콜 배차" : "")) }
    }

    private func bakkugi(_ t: Talgeot, _ kkadak: String) {
        chujeong = t
        Girok.shared.namgi("talgeot_gamji", ["talgeot": t.rawValue, "kkadak": kkadak])   // 2.59.0 칸 이름 "t" 가 기록 시각 칸을 덮어써 시각이 지워지던 것 고침
    }

    /// 2.502.0 (261207) 지난 30초 동안 기압 높이가 얼마나 한쪽으로 바뀌었나(미터) — 열차 탄 것 알아채기에서 에스컬레이터를 거름
    func nopiByeonhwa30() -> Double {
        let now = Date()
        let c = gido.filter { now.timeIntervalSince($0.0) <= 30 }
        guard let a = c.first, let b = c.last else { return 0 }
        return abs(b.1 - a.1)
    }

    /// 2.502.0 (261206) 에스컬레이터를 타고 계신가 — 걸어서 다니시는 중(탈것으로 보지 않은 때)에만,
    ///   30초 안에 기압 높이가 2.5미터 넘게 한쪽으로 고르게 바뀌고 빠르기가 초속 0.08~0.7미터(에스컬레이터·무빙워크 오르막)일 때.
    ///   승강기(초속 1미터 넘음)와 계단(걸음이 있음)은 여기 오지 않음. 처음 알아챈 때 한 번 「에스컬레이터로 올라가고 계십니다」
    private var seukeolMalTtae = Date.distantPast
    private func seukeolInga(_ now: Date) -> Bool {
        guard chujeong == .georeum, YeojeongEngine.shared.jigeum?.danggye != .taneunJung else { return false }
        let c = gido.filter { now.timeIntervalSince($0.0) <= 30 }
        guard c.count >= 4, let a = c.first, let b = c.last else { return false }
        let dt = b.0.timeIntervalSince(a.0)
        let dh = b.1 - a.1
        guard dt >= 8, abs(dh) >= 2.5 else { return false }
        let pok = (c.map { $0.1 }.max() ?? 0) - (c.map { $0.1 }.min() ?? 0)
        let ppareugi = abs(dh) / dt
        guard pok <= abs(dh) + 1.0, ppareugi >= 0.08, ppareugi <= 0.7 else { return false }
        // 2.509.0 (261219, 이사장님 「차가 갑자기 에스컬레이터를 탔다고」) 차로 완만한 내리막을 갈 때도 높이가 똑같이 바뀌어 에스컬레이터로 잘못 알고 차 알아채기까지 늦어짐 —
        //   걸어서 올라타신 것이 아니거나(90초 안 걸음 없음) 사람 걸음보다 빠르거나 그사이 멀리 옮겨 왔으면 에스컬레이터가 아님
        guard TalgeotGamji.seukeolDoel(georeumJeon: majimakGeoreum.map { now.timeIntervalSince($0) }, jari: jariJul.filter { now.timeIntervalSince($0.0) <= 40 }.map { ($0.1, $0.2, $0.3, $0.4) }) else { return false }
        jigeumUmjigim = "에스컬레이터"
        if now.timeIntervalSince(seukeolMalTtae) > 90 {
            seukeolMalTtae = now
            Girok.shared.namgi("seukeol", ["dh": Int(dh * 10), "cm": Int(ppareugi * 100)])
            SoriEngine.shared.mal(dh > 0 ? "에스컬레이터로 올라가고 계십니다." : "에스컬레이터로 내려가고 계십니다.")
        }
        return true
    }

    /// 2.509.0 지난 40초 동안의 자리(위도, 경도, 오차, 빠르기) — 에스컬레이터와 차를 가름
    private var jariJul: [(Date, Double, Double, Double, Double)] = []
    private func jariDamgi(_ now: Date) {
        if let j = WichiEngine.shared.jigeum, !j.georeumChu, !j.sonJari, now.timeIntervalSince(j.ttae) < 5 { jariJul.append((now, j.lat, j.lon, j.ochae, j.sokdo)) }
        jariJul.removeAll { now.timeIntervalSince($0.0) > 40 }
    }

    /// 2.509.0 에스컬레이터일 수 있는가(자리 차례: 위도, 경도, 오차, 초속 미터). 안드로이드 seukeolDoel 과 같은 셈
    static func seukeolDoel(georeumJeon: TimeInterval?, jari: [(Double, Double, Double, Double)]) -> Bool {
        guard let g = georeumJeon, g <= 90 else { return false }
        if jari.contains(where: { $0.2 <= 50 && $0.3 > 2.5 }) { return false }
        if let a = jari.first, let b = jari.last, WichiEngine.geori(a.0, a.1, b.0, b.1) > 60 + a.2 + b.2 { return false }
        return true
    }

    // MARK: 기압 — 땅속으로 내려감·올라옴

    private func gidoBatda(_ h: Double) {
        let now = Date()
        gido.append((now, h))
        jariDamgi(now)
        gido.removeAll { now.timeIntervalSince($0.0) > 120 }
        // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 높이와 함께 만보기 걸음도 남김
        let georeumSu = WichiEngine.shared.oneulGeoreum
        if gidoJeonGeoreum >= 0 && georeumSu > gidoJeonGeoreum { georeumNeuneunTtae = now }
        gidoJeonGeoreum = georeumSu
        gidoGeoreum.append((now, georeumSu))
        gidoGeoreum.removeAll { now.timeIntervalSince($0.0) > 120 }
        if !jiha && TalgeotGamji.wiseongJoeum { jisangJari = WichiEngine.shared.jigeum }
        if !jiha {
            // 90초 안에 3.5미터 넘게 내려가면 땅속(계단·에스컬레이터)
            let chang90 = gido.filter { now.timeIntervalSince($0.0) <= 90 }
            let jeonMax = chang90.map { $0.1 }.max() ?? h
            // 2.59.0 (261009-I13, 이사장님 승인) 집 안에 놓인 폰·차 타고 내리막을 지날 때 땅속으로 잘못 보던 것(10/8~9 기록) —
            // 땅속은 사람이 걸어서(계단·에스컬레이터) 내려갈 때만, 지금 탈것을 타고 있지 않을 때
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 승강기를 땅속으로 잘못 보던 것 — 가장 높던 때부터 지금까지 걸음이 여섯 걸음 넘게 늘었고
            //   지금도 걸음이 늘고 있어야(10초 안) 땅속으로 봄. 만보기가 없는 폰은 가장 높던 때 뒤에 걷기를 알아챘고 그것이 10초 안일 때
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09 — 11층 댁에서 승강기로 지하 사무실에 내려간 뒤 여섯 걸음 걸으시면 땅속으로 보던 일)
            //   걸음은 내려가는 동안(가장 높던 때부터 바닥에 닿은 때까지)에 늘어난 것만 셈 — 승강기는 내려가는 동안 걸음이 없음.
            //   그리고 내려간 채로 10초 넘게 머물러야 땅속으로 봄(안드로이드와 같음)
            let maxTtae = chang90.last { $0.1 >= jeonMax }?.0 ?? now
            let dwi = chang90.filter { $0.0 >= maxTtae }
            let badak = dwi.map { $0.1 }.min() ?? h
            let badakTtae = dwi.first { $0.1 <= badak + 0.5 }?.0 ?? now
            let maxGeoreum = gidoGeoreum.first { $0.0 >= maxTtae }?.1 ?? georeumSu
            let badakGeoreum = gidoGeoreum.last { $0.0 <= badakTtae }?.1 ?? georeumSu
            let naeryeoGaneunGeoreum = badakGeoreum - maxGeoreum
            let manbo = naeryeoGaneunGeoreum >= 6
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 에스컬레이터에 가만히 서서 내려가면 걸음이 없어 땅속으로 못 보던 일 —
            //   내려간 높이를 걸린 때(가장 높던 때부터 바닥에 닿은 때까지)로 나눈 빠르기가 초속 0.6미터보다 느리고 3미터 넘게 내려갔으면 땅속.
            //   승강기는 초속 1~2미터, 에스컬레이터·계단은 초속 0.3~0.5미터(안드로이드와 같음)
            let naeryeoNopi = jeonMax - badak
            // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 승강기가 중간 층에 서며 내려가면 평균 빠르기가 낮아져 땅속으로 잘못 보던 것 —
            //   걸린 때는 실제로 높이가 줄고 있던 때(초속 0.1미터 넘게 내려가던 사이)만 더해 셈(안드로이드와 같음)
            var naeryeoSigan = 0.0
            let naeryeoJeom = dwi.filter { $0.0 <= badakTtae }
            if naeryeoJeom.count >= 2 {
                for i in 1..<naeryeoJeom.count {
                    let dt = naeryeoJeom[i].0.timeIntervalSince(naeryeoJeom[i - 1].0)
                    let dh = naeryeoJeom[i - 1].1 - naeryeoJeom[i].1
                    if dt > 0 && dh / dt > 0.1 { naeryeoSigan += dt }
                }
            }
            // 2.110.0 (261025-I64) 내려가기 전 1분 안의 걸음을 기록에 함께 남김 — 에스컬레이터와 차 안 기압 흔들림을 가려낼 잣대를 찾으려고
            let apGeoreumJeon = gidoGeoreum.first { $0.0 >= maxTtae.addingTimeInterval(-60) }?.1 ?? maxGeoreum
            let apGeoreum = maxGeoreum - apGeoreumJeon
            let neurinNaeryeogam = naeryeoNopi >= 3 && naeryeoSigan > 0 && naeryeoNopi / naeryeoSigan < 0.6
            // 2.64.0 (261011-I18, 이사장님 승인 2026-10-11 「1」) 기차가 터널로 들어가며 기압이 내려간 것을 땅속으로 보던 일(KTX 세 번, 걸음 0) —
            //   기차 지킴 중이거나 10분 안에 기차 빠르기였거나, 1분 안에 탈것이 움직였으면 땅속으로 보지 않음
            let taneunJung = YeojeongEngine.shared.choegeunGicha || (majimakTalgeot.map { now.timeIntervalSince($0) < 60 } ?? false)
            let georeoNaeryeogam = (manbo || neurinNaeryeogam) && jigeumUmjigim != "탈것" && !taneunJung
            // 2.110.0 위치 허락이 없으면 위성이 늘 「없음」이라 땅속과 땅 위를 가릴 수 없으므로 땅속으로 짐작하지 않음
            let wichiItda = !WichiEngine.shared.geojeoldoem
            if jeonMax - h >= 3.5 && !TalgeotGamji.wiseongJoeum && georeoNaeryeogam && wichiItda {
                if naeryeogaTtae == nil { naeryeogaTtae = now }
                guard let nt = naeryeogaTtae, now.timeIntervalSince(nt) >= 10 else { return }
                naeryeogaTtae = nil
                jiha = true
                jihaTtae = now
                jihaMin = h
                Girok.shared.namgi("jiha_jinip", ["naeryeogam": Int((jeonMax - h) * 10), "georeum": naeryeoGaneunGeoreum,
                                                  "ppareugi": naeryeoSigan > 0 ? Int(naeryeoNopi / naeryeoSigan * 100) : -1, "apGeoreum": apGeoreum])   // 2.61.0 초속 센티미터
                NotificationCenter.default.post(name: TalgeotGamji.jihaJinipAllim, object: nil)
                // 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 땅속이라는 것만으로는 콜 차 못 박기를 풀지 않음 — 땅속에서 탈것이 움직일 때(pandan) 풂
            } else {
                naeryeogaTtae = nil
            }
        } else {
            jihaMin = min(jihaMin, h)
            jihaHwagin()
            jihaSumyeong(now)
        }
    }

    /// 2.61.0 (261009-I15, 이사장님 승인 2026-10-09) 땅속 판단의 수명 — 위성도 없고 탈것도 움직이지 않은 채 30분이 넘으면 지움
    ///   (지하 사무실·지하 주차장에 오래 머물 때 땅속 판단이 하루 종일 남던 일)
    private func jihaSumyeong(_ now: Date) {
        guard jiha, !TalgeotGamji.wiseongJoeum, let jt = jihaTtae else { return }
        let gijun = max(jt, majimakTalgeot ?? jt)
        guard now.timeIntervalSince(gijun) > 30 * 60 else { return }
        jiha = false
        gido.removeAll()
        Girok.shared.namgi("jiha_sumyeong", ["bun": Int(now.timeIntervalSince(jt) / 60)])
    }

    /// 2.117.0 땅속에서 위성이 다시 잡히기 시작한 때
    private var wiseongDoraom: Date?

    /// 땅 위로 나왔는가 — 열차 안의 바람 압력으로 잘못 알지 않게, 3.5미터 넘게 올라오고 걷거나 위성이 다시 잡혀야 함
    private func jihaHwagin() {
        guard jiha else { return }
        let h = gido.last?.1 ?? jihaMin
        let ollaom = h - jihaMin >= 3.5
        // 2.117.0 (261027-I71, 이사장님 승인 2026-10-27 「순서대로 모두 고쳐」) 위성은 20초를 이어서 잡히고, 들어간 지 30초가 지나야 나온 것으로 봄
        //   (10-27 지하 1층 사무실에 들어서자 8초 만에 땅 위로 나왔다고 봄 — 계단 둘레에서 위성이 잠깐 남아 있었음). 걸어 올라오신 것은 그대로 바로
        let now = Date()
        if TalgeotGamji.wiseongJoeum { if wiseongDoraom == nil { wiseongDoraom = now } } else { wiseongDoraom = nil }
        let wiseongNaom = (wiseongDoraom.map { now.timeIntervalSince($0) >= 20 } ?? false) && (jihaTtae.map { now.timeIntervalSince($0) >= 30 } ?? true)
        // 2.502.0 (261207, 이사장님 승인 「1」) 지하철을 타러 가거나 타고 가는 중에는 기압과 「걸음」만으로 나왔다고 보지 않고 위성이 다시 잡혀야 나온 것으로 봄
        //   (12-07 13시 44분 약수→충무로 열차 안에서 기압이 3.5미터 넘게 오르고 흔들림을 걸음으로 알아 「땅 위로 나옴」 — 그 뒤 지하철을 놓침)
        let jihacheolJung = JihacheolEngine.shared.dolgo
            || (YeojeongEngine.shared.jigeum.map { $0.jiha != nil && ($0.danggye == .taneunGotKkaji || $0.danggye == .taneunJung) } ?? false)
        if wiseongNaom || (ollaom && jigeumUmjigim == "걸음" && !jihacheolJung) {
            wiseongDoraom = nil
            jiha = false
            jisangJari = WichiEngine.shared.jigeum
            gido.removeAll()   // 2.59.0 나온 뒤 묵은 높이로 곧바로 다시 들어감을 막음(1초 간격 들락날락)
            Girok.shared.namgi("jiha_naom", ["wiseong": TalgeotGamji.wiseongJoeum])
        }
    }

    static let jihaJinipAllim = Notification.Name("gilnun.jihaJinip")
}
