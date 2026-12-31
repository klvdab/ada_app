// 큰 눈(장면 설명) — 길눈 2.515.0 빌드 11 (대클, 이사장님 승인 2026-12-24 13시 2분 「클의 추천에 의해 도입하는 것으로 한다」)
// 카메라 눈이 「모두 보기」로 떠 있을 때, 장면이 바뀌면 사진 한 장을 우리 서버(keunnun.php)를 거쳐 재민(구글 제미나이)에게 보내
// 무엇이 어디에 있는지와 사람의 인상착의를 시계 방향 우리말로 받아 알림. 폰 눈(글자·사람·지폐·물건 이름)은 그대로 빠른 일을 맡음.
//   - 장면이 바뀌었는지는 폰 안에서 가림 — 2.516.0부터 Vision 장면 지문 대신 사진을 32×24로 줄여 앞 장과 견줌(지문이 모든 장에서 만들어지지 않던 일, 이사장님 12-24 17시 7분)
//   - 2.516.0 실시간 통로: 서버에서 30분 통행증만 받아 재민 실시간 통로(Live)를 열고 1초에 한 장씩 흘려보냄 — 해설을 청하면 사진을 올리고 기다리는 시간 없이 바로 대답. 막히면 예전처럼 한 장씩 보냄
//   - 폰이 움직이는 동안은 기다렸다가 멈추면 보냄, 가장 짧은 간격은 관리 화면 값(처음 4초)
//   - 「자세히 봐 줘」는 빠른 모델로 자세히, 「뭐가 보여」는 바로 한 장
//   - 큰 눈이 방금 말한 물건은 폰 눈의 물건 이름이 되풀이하지 않음
//   - 사진은 서버에 남기지 않음, 열쇠는 서버에만. 관리 화면에서 시험 폰에만 켜 둠
import Foundation
import AVFoundation
import Vision
import CoreImage
import ImageIO
import UIKit

final class KeunNun {
    static let shared = KeunNun()

    private let jul = DispatchQueue(label: "gilnun.keunnun", qos: .userInitiated)
    private let ci = CIContext(options: [.useSoftwareRenderer: false])
    private let url = URL(string: "https://lvd.ada.or.kr/jeom/keunnun.php")!
    // 아래는 jul 에서만
    private var bonaenJimun: [UInt8]?      // 2.516.0 작은 회색 사진(32×24)
    private var apJimun: [UInt8]?
    private var heullinJimun: [UInt8]?     // 실시간 통로로 마지막에 흘려보낸 장
    private var heullinT = Date.distantPast
    private var bonaenT = Date.distantPast
    private var boneneunJung = false
    private var yocheong: String?          // "jasehi" 자세히 봐 줘, "mureum" 뭐가 보여
    private var ijeonJul = ""               // 앞서 말한 장면(jul 사본)
    // 빌드 12 살핌 숫자(jul) — 15초마다 기록해 무엇에 막혔는지 앎(12-24 14시 35분 빌드 11에서 한 장도 보내지 않은 일)
    private var sal = ["jang": 0, "eodum": 0, "jimun_mot": 0, "umjik": 0, "geudaero": 0, "gan": 0, "jpg_mot": 0, "bonaem": 0, "bappeum": 0, "heullim": 0, "live": 0]
    private var salT = Date()
    // 2.516.2 큰 눈이 조용해지지 않게(이사장님 12-25 2시 4분 승인, 10시 59분 대클이 다시 만듦) — jul
    private var dasiSajin = false            // 다음 장은 기다리지 않고 사진 방식으로 다시 물음
    private var sajinKkaji = Date.distantPast // 이때까지는 실시간 통로 말고 사진 방식
    private var neurimSu = 0                 // 2.516.19 5초 넘게 걸린 대답이 이어진 수
    private var neurimT = Date.distantPast
    private var liveNappeum = 0              // 실시간 통로에서 쓸 수 없는 대답이 이어진 수
    private var malJimun: [UInt8]?           // 마지막으로 해설을 말한 장면
    private var malTj = Date()               // 마지막으로 해설을 말한 때
    private var bakkwimSijak: Date?          // 말한 장면과 달라지기 시작한 때
    private var httpMot = 0                  // 사진 방식이 연달아 못 한 수
    private var kyeoT = Date()
    // 2.516.5 (이사장님 12-26) 고개로 정한 눈길 — 1 먼 곳, -1 발밑과 손 쪽, 0 평소(jul). 또렷한 사진은 안경이 찍어 줌
    private var siseon = 0
    private var siseonSae = false            // 막 바뀜 — 곧바로 한 장
    private var siseonT = Date.distantPast
    private var ttoryeot: (Data, Date)?
    private var siseonM = 0                  // 메인 사본
    private var majUmjik: Float = -1, majBakkwim: Float = -1
    // 아래는 메인에서만
    private(set) var kyeojim = false
    private(set) var majimakMal = ""
    private(set) var majimakT = Date.distantPast
    private var swim = false                // 열쇠 없음·협회가 쉬게 함 — 이번에 켠 동안은 다시 묻지 않음
    private var handoAllim = false
    private var mothaeAllim = false          // 2.516.2 「큰 눈이 지금 대답하지 못합니다」는 한 번만

    /// 쓸 수 있나(관리 화면 스위치와 설정)
    var sseulSu: Bool { GineungPan.shared.kyeojim("keunnun") && Seoljeong.shared.keunNun && !swim }

    // MARK: 켜기·끄기 — BogiNun 이 모두 볼 때 켬

    func kyeogi() {
        guard !kyeojim, GineungPan.shared.kyeojim("keunnun"), Seoljeong.shared.keunNun else { return }
        kyeojim = true; swim = false; handoAllim = false
        jul.async { self.bonaenJimun = nil; self.apJimun = nil; self.heullinJimun = nil; self.bonaenT = .distantPast; self.yocheong = Date().timeIntervalSince(self.daegiJasehiT) < 10 ? "jasehi" : nil; self.daegiJasehiT = .distantPast; self.boneneunJung = false
            self.dasiSajin = false; self.sajinKkaji = .distantPast; self.liveNappeum = 0; self.malJimun = nil; self.malTj = Date(); self.bakkwimSijak = nil; self.httpMot = 0; self.kyeoT = Date() }
        mothaeAllim = false
        if GineungPan.shared.gapEo("keunnun_live", 1) >= 1 { KeunNunLive.shared.yeolgi() }
        Nun.shared.deul("keunnun", gan: 1, gakkai: false, jul: jul, jang: { [weak self] j in self?.jang(j) }) { ok in
            if !ok { self.kyeojim = false }
        }
        Girok.shared.namgi("keunnun", ["kyeogi": true])
    }

    func kkeugi() {
        Nun.shared.naga("keunnun")
        siseonM = 0; jul.async { self.siseon = 0; self.siseonSae = false; self.ttoryeot = nil }
        KeunNunLive.shared.datgi()
        guard kyeojim else { return }
        kyeojim = false
        Girok.shared.namgi("keunnun", ["kkeugi": true])
    }

    /// 2.516.9 다칠 수 있는 것을 말하는 해설인가
    static func dachilMal(_ m: String) -> Bool {
        ["조심", "멈추", "멈춰", "계단", "턱이", "턱 ", "다가오", "차가", "차량", "자전거", "오토바이", "킥보드", "구덩", "공사", "내리막", "낭떠러지", "장애물", "부딪", "위험"].contains { m.contains($0) }
    }
    /// 2.516.9 몸·폰이 도는 각도 기록(0.5초 안에 많이 돌면 사진을 보내지 않음)
    private var dolGirok: [(Date, Double)] = []
    /// 빌드 12 모드가 바뀌면 곧 한 장(길이동모드로 들어서면 진행 방향부터)
    func modeuBakkwim() { jul.async { self.bonaenT = .distantPast; self.bonaenJimun = nil } }

    /// 「자세히 봐 줘」 — 다음 장을 빠른 모델로 자세히
    ///   2.516.17 (이사장님 12-28 22시 23분 직접 시험) 눈이 감겨 있을 때 「자세히 봐 줘」 — 눈을 뜨며 켜는 쪽이 요청을 지워 보통 해설만 나오던 일. 켤 때 10초 안의 요청은 남김
    private var daegiJasehiT = Date.distantPast   // jul 에서만
    ///   22시 32분 다시 시험 — 눈이 떠 있어도 말씀을 듣는 사이 큰 눈이 껐다 켜지며 지운 일. 그래서 늘 10초 동안 남김(쓰면 지움)
    func jasehi() { jul.async { self.yocheong = "jasehi"; self.daegiJasehiT = Date() } }
    /// 「뭐가 보여」 — 바뀌지 않았어도 바로 한 장
    func mureum() { jul.async { if self.yocheong == nil { self.yocheong = "mureum" } } }

    /// 고개를 드시거나 숙이심(메인) — 말없이, 곧바로 그쪽을 봄
    ///   2.516.10 (이사장님 12-27 21시 16분) 같은 장면(앞에 같은 사람이 그대로 있는 등)이면 새로 보내지 않음
    func siseonBakkwim(_ s: Int, gateun: Bool = false) {
        siseonM = s
        jul.async {
            self.siseon = s; self.siseonT = Date(); self.ttoryeot = nil
            if gateun { self.siseonSae = false; return }
            self.siseonSae = s != 0
            self.bonaenT = .distantPast; self.bonaenJimun = nil
        }
    }

    // 2.516.10 (이사장님 12-27 21시 16분 「사람이 앞에 있을 때 그것도 같은 사람이면 딱 한 번만 내고 같은 사람이라 판단되면 내지 않도록」)
    //   고개 소리를 낸 때의 장면 지문 — 2분 안에 같은 장면(같은 사람이 그대로 앞에 있음)이면 소리도, 새로 보내기도 하지 않음
    private var siseonSoriJimun: [UInt8]?
    private var siseonSoriT = Date.distantPast
    /// 고개를 움직였을 때 소리를 낼 만큼 장면이 바뀌었나(메인에서 부름)
    func siseonSaeJangmyeon() -> Bool {
        jul.sync {
            let now = Date()
            guard let jm = apJimun else { siseonSoriT = now; return true }
            if let sj = siseonSoriJimun, now.timeIntervalSince(siseonSoriT) < 120, cha(sj, jm) <= 0.08 {
                Girok.shared.namgi("nun_siseon_gateun", ["cha": Double(Int(cha(sj, jm) * 1000)) / 1000])
                return false
            }
            siseonSoriJimun = jm; siseonSoriT = now
            return true
        }
    }

    /// 안경이 찍은 사진 — keun 이면 가장 큰 사진
    func sajinBatgi(_ d: Data, keun: Bool = false) {
        jul.async {
            guard self.siseon != 0 else { return }
            guard keun else { self.ttoryeot = (d, Date()); return }
            // 가장 큰 사진은 영상이 돌아오기를 기다리지 않고 곧바로 보냄
            guard self.siseon > 0, !self.boneneunJung, let im = CIImage(data: d, options: [.applyOrientationProperty: true]),
                  let jpg = self.siseonJpeg(im, siseon: 1) else { return }
            Girok.shared.namgi("keunnun_siseon", ["s": 1, "keun": true, "kb": jpg.count / 1024, "won": Int(max(im.extent.width, im.extent.height))])
            self.boneneunJung = true; self.bonaenT = Date(); self.siseonSae = false
            self.bonaegi(jpg, jong: "meolli", ijeon: "", angyeong: true, bakkwim: -1)
        }
    }

    // MARK: 장면 — jul

    private func salpimGirok() {
        guard Date().timeIntervalSince(salT) >= 15 else { return }
        var d: [String: Any] = sal
        d["salpim"] = true; d["umjik_maj"] = (Double(majUmjik) * 100).rounded() / 100; d["bakkwim_maj"] = (Double(majBakkwim) * 100).rounded() / 100
        d["angyeong"] = Nun.shared.bakkatIneun; d["tongro"] = KeunNunLive.shared.sangtae
        Girok.shared.namgi("keunnun", d)
        for k in sal.keys { sal[k] = 0 }
        salT = Date()
    }

    private func jang(_ j: NunJang) {
        sal["jang", default: 0] += 1
        defer { salpimGirok() }
        guard !boneneunJung else { sal["bappeum", default: 0] += 1; return }
        if let b = j.balgi, b < -3, yocheong == nil { sal["eodum", default: 0] += 1; return }   // 너무 어두우면(주머니 속) 보내지 않음
        let jm = jakeun(j)
        if jm == nil { sal["jimun_mot", default: 0] += 1 }
        let ap = apJimun; if let jm { apJimun = jm }
        var umjik: Float = -1
        if let ap, let jm { umjik = cha(ap, jm) }
        var bakkwim: Float = 9
        if let bj = bonaenJimun, let jm { bakkwim = cha(bj, jm) }
        majUmjik = umjik; majBakkwim = bakkwim
        // 2.516.2 (6) 바뀐 장면에서 20초 동안 말이 없으면 스스로 알아채고 사진 방식으로
        let now0 = Date()
        if let jm {
            let dareum = malJimun.map { cha($0, jm) > 0.08 } ?? (now0.timeIntervalSince(kyeoT) > 5)
            if dareum && umjik < 0.12 { if bakkwimSijak == nil { bakkwimSijak = now0 } } else if !dareum { bakkwimSijak = nil }
            if let bs = bakkwimSijak, now0.timeIntervalSince(bs) > 20, now0.timeIntervalSince(malTj) > 20, !dasiSajin {
                bakkwimSijak = now0
                dasiSajin = true; sajinKkaji = now0.addingTimeInterval(60)
                Girok.shared.namgi("keunnun_dasi", ["why": "joyong20", "live": KeunNunLive.shared.junbi, "http_mot": httpMot])
            }
        }
        // 2.516.5 고개를 드셨거나 숙이셨으면 사진 방식으로 — 실시간 통로는 작게 줄인 장면만 받아 먼 것·작은 것이 뭉개짐
        let siseonBom = siseon != 0 && yocheong != "jasehi"   // 2.516.6 차 안에서도(12-26 18시 34분 버스에서 고개를 드셔도 보지 않던 일)
        if siseonBom && siseonSae && ttoryeot == nil && Nun.shared.bakkatIneun && now0.timeIntervalSince(siseonT) < 1.5 { return }   // 또렷한 사진을 1.5초까지 기다림
        let gangje = dasiSajin || (siseonBom && siseonSae)
        let live = KeunNunLive.shared.junbi && !gangje && !siseonBom && now0 >= sajinKkaji
        // 2.516.0 실시간 통로가 열려 있으면 장면이 조금이라도 바뀌었거나 4초가 지나면 한 장 흘려보냄(재민이 늘 최근 장면을 쥐고 있게)
        if live, let jm {
            let hc = heullinJimun.map { cha($0, jm) } ?? 9
            if hc > 0.015 || Date().timeIntervalSince(heullinT) >= 4, let jp = jpeg(j, gin: 512, jil: 0.5) {
                KeunNunLive.shared.heullim(jp); heullinJimun = jm; heullinT = Date(); sal["heullim", default: 0] += 1
            }
        }
        let chaAn = NunModeu.shared.deuraibing   // 2.516.4 과제 2 드라이빙모드 — 지나가는 것이 바뀔 때만, 간격은 6초
        let gil = NunModeu.shared.gilIdong || chaAn
        let gan = chaAn ? GineungPan.shared.gapEo("keunnun_gan_cha", 6) : (gil ? GineungPan.shared.gapEo("keunnun_gan_gil", 3) : GineungPan.shared.gapEo("keunnun_gan", 4))
        let yc = yocheong
        let now = Date()
        if gangje {
            // 2.516.2 다시 물음 — 간격·그대로를 따지지 않고 곧바로 사진 방식으로
        } else if yc == nil && gil {
            // 빌드 12 길이동모드 — 걷는 동안은 장면이 늘 바뀌니 간격마다 한 장(제자리에 서서 그대로면 쉼)
            if now.timeIntervalSince(bonaenT) < gan { sal["gan", default: 0] += 1; return }
            // 2.516.9 (할일장 대클 5번) 폰이 빠르게 도는 중(0.5초에 15도 넘게)이거나 고개를 막 드시고 숙이신 뒤 1초 안이면 기다렸다 보냄 — 대답이 와도 버리게 되던 일(26일 70번)
            let dn = MomSensor.shared.nujeokDol
            dolGirok.append((now, dn)); dolGirok.removeAll { now.timeIntervalSince($0.0) > 1.0 }
            if let ap = dolGirok.first(where: { now.timeIntervalSince($0.0) <= 0.6 }), abs(dn - ap.1) > 15 { sal["dolgo", default: 0] += 1; return }
            if now.timeIntervalSince(siseonT) < 1.0 { sal["siseon_gidarim", default: 0] += 1; return }
            if bonaenJimun != nil && bakkwim <= 0.03 { sal["geudaero", default: 0] += 1; return }
        } else if yc == nil {
            // 2.516.10 (이사장님 12-27 저녁 70분에 761번) 서 계실 때 안경이면 고개만 살짝 움직여도 장면이 바뀌어 자주 보냈음 — 6초 간격, 더 크게 바뀔 때만
            let seoGan = Nun.shared.bakkatIneun ? max(gan, 6) : gan
            if now.timeIntervalSince(bonaenT) < seoGan { sal["gan", default: 0] += 1; return }
            if jm == nil {
                // 장면 지문을 못 만드는 눈이면 20초마다 한 장(빌드 12)
                guard now.timeIntervalSince(bonaenT) >= 20 else { sal["geudaero", default: 0] += 1; return }
            } else {
                // 움직이는 중이면 멈출 때까지, 그대로면 보내지 않음 — 2.516.0 작은 사진 차이(0~1) 기준: 앞 장과 0.12 넘게 다르면 움직이는 중, 보낸 장과 0.05 아래면 그대로
                if umjik >= 0.12 { sal["umjik", default: 0] += 1; return }
                if bonaenJimun != nil && bakkwim <= (Nun.shared.bakkatIneun ? 0.08 : 0.05) { sal["geudaero", default: 0] += 1; return }
            }
        }
        yocheong = nil; dasiSajin = false; siseonSae = false
        if yc == "jasehi" { daegiJasehiT = .distantPast }   // 2.516.17 썼으니 지움
        let jong = yc == "jasehi" ? "jasehi" : siseonBom ? (siseon > 0 ? "meolli" : "gakkai") : (chaAn && yc == nil ? "cha" : (gil && yc == nil ? "gil" : "gabyeoun"))
        // 2.516.4 과제 30 밤눈 — 어두우면 불빛과 밝은 길 위주로(이사장님 12-25 23시 28분 「밤눈이 밝은 길눈」)
        KeunNun.bam = (j.balgi ?? BitAlgi.jeomBalgi(j.px) ?? 5) < 0.5
        if live {
            // 실시간 통로 — 방금 장면을 한 장 더 흘리고 글로 해설을 청함(사진을 올리고 기다리는 시간이 없음)
            if let jp = jpeg(j, gin: 512, jil: 0.5) { KeunNunLive.shared.heullim(jp); heullinT = Date(); heullinJimun = jm }
            sal["bonaem", default: 0] += 1; sal["live", default: 0] += 1
            boneneunJung = true; bonaenT = now; if let jm { bonaenJimun = jm }
            let ij = yc == nil ? ijeonJul : ""
            let bk = bakkwim == 9 ? -1 : Double(bakkwim)
            let t0 = Date()
            let bonaen = jm
            KeunNunLive.shared.cheong(jong: jong, ijeon: ij, apMal: { [weak self] ap in
                // 2.516.1 다칠 것과 곳·중심이 먼저 오면 다 끝나기를 기다리지 않고 바로 읽음
                DispatchQueue.main.async { self?.apMalHagi(ap, jong: jong, ms: Int(Date().timeIntervalSince(t0) * 1000)) }
            }) { [weak self] mal, ms in
                guard let self else { return }
                self.jul.async {
                    self.boneneunJung = false
                    // 2.516.2 (1)(2)(3) 쓸 수 없는 대답은 받지 않고 곧바로 사진 방식으로 다시 물음
                    var why = ""
                    if let mal, let k = KeunNunLive.kanPulgi(mal) {
                        let y = KeunNunLive.yeokgi(k, jong: jong)
                        if y.mal.joined().trimmingCharacters(in: .whitespaces).isEmpty { why = "bin_kan" }
                        else if y.mal.first == "그대로입니다.", jong != "jasehi", let mj = self.malJimun, let sj = bonaen, self.cha(mj, sj) > 0.12 { why = "geudaero_dareum" }
                    } else { why = mal == nil ? "bin" : "kan_mot" }
                    if why.isEmpty {
                        self.liveNappeum = 0
                        // 2.516.19 (할일장 대클 267번) 대답이 5초 넘게 두 번 이어지면 통로를 새로 엶(그동안은 사진 방식) — 1분에 한 번까지만
                        self.neurimSu = ms > 5000 && jong != "jasehi" ? self.neurimSu + 1 : 0
                        if self.neurimSu >= 2, Date().timeIntervalSince(self.neurimT) > 60 {
                            self.neurimSu = 0; self.neurimT = Date()
                            KeunNunLive.shared.beorigo("neurim")
                        }
                        DispatchQueue.main.async { self.badeum(["ok": true, "mal": mal ?? ""], jong: jong, ms: ms, kb: 0, bakkwim: bk, live: true) }
                        return
                    }
                    self.liveNappeum += 1
                    self.dasiSajin = true; self.bonaenT = .distantPast
                    Girok.shared.namgi("keunnun_dasi", ["why": why, "live": true, "naappeum": self.liveNappeum, "ms": ms, "geul": String((mal ?? "").prefix(120))])
                    DispatchQueue.main.async { self.apHan = "" }
                    if self.liveNappeum >= 2 {                               // 두 번 이어지면 이 통로를 버리고 새로(그동안 사진 방식)
                        self.liveNappeum = 0; self.sajinKkaji = Date().addingTimeInterval(30)
                        KeunNunLive.shared.beorigo(why)
                    }
                }
            }
            return
        }
        let jpg0: Data?
        if siseonBom || jong == "jasehi" {
            var im: CIImage?
            if siseonBom, let t = ttoryeot, Date().timeIntervalSince(t.1) < 3 { im = CIImage(data: t.0, options: [.applyOrientationProperty: true]) }
            jpg0 = siseonJpeg(im ?? CIImage(cvPixelBuffer: j.px).oriented(j.bang), siseon: siseonBom ? siseon : 0)
            ttoryeot = nil
        } else { jpg0 = jpeg(j) }
        guard let jpg = jpg0 else { sal["jpg_mot", default: 0] += 1; return }
        if siseonBom { Girok.shared.namgi("keunnun_siseon", ["s": siseon, "keun": false, "kb": jpg.count / 1024]) }
        sal["bonaem", default: 0] += 1
        boneneunJung = true; bonaenT = now; if let jm { bonaenJimun = jm }
        bonaegi(jpg, jong: jong, ijeon: yc == nil ? ijeonJul : "", angyeong: Nun.shared.bakkatIneun, bakkwim: bakkwim == 9 ? -1 : Double(bakkwim))
    }

    /// 2.516.0 장면 바뀜 가리기 — 32×24 회색으로 줄인 사진(Vision 지문 대신, 어느 카메라 장에서나 만들어짐)
    private func jakeun(_ j: NunJang) -> [UInt8]? {
        let im = CIImage(cvPixelBuffer: j.px)
        let w = im.extent.width, h = im.extent.height
        guard w > 0, h > 0 else { return nil }
        let jg = im.transformed(by: CGAffineTransform(translationX: -im.extent.minX, y: -im.extent.minY))
            .transformed(by: CGAffineTransform(scaleX: 32 / w, y: 24 / h))
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
        var b = [UInt8](repeating: 0, count: 32 * 24 * 4)
        ci.render(jg, toBitmap: &b, rowBytes: 32 * 4, bounds: CGRect(x: 0, y: 0, width: 32, height: 24), format: .RGBA8, colorSpace: nil)
        var g = [UInt8](repeating: 0, count: 32 * 24)
        for i in 0..<(32 * 24) { g[i] = b[i * 4 + 1] }
        return g
    }
    /// 두 작은 사진의 차이(0 같음 ~ 1 아주 다름) — 밝기가 통째로 바뀐 것은 빼고 견줌(자동 노출)
    private func cha(_ a: [UInt8], _ b: [UInt8]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 9 }
        var sa = 0, sb = 0
        for i in 0..<a.count { sa += Int(a[i]); sb += Int(b[i]) }
        let d = (sa - sb) / a.count
        var s = 0
        for i in 0..<a.count { s += abs(Int(a[i]) - Int(b[i]) - d) }
        return Float(s) / Float(a.count) / 255
    }

    /// 2.516.6 밤눈 — 어두운 장면은 줄여 보내기 전에 밝힘(사진으로 줄이고 나면 어두운 곳의 결이 사라짐). 가운데 밝기를 재어 모자란 만큼, 여덟 배까지
    private func bamDadeum(_ im: CIImage) -> CIImage {
        guard KeunNun.bam else { return im }
        let e = im.extent
        var b = [UInt8](repeating: 0, count: 4)
        let p = im.applyingFilter("CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: e)])
        ci.render(p, toBitmap: &b, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        let v = (Double(b[0]) * 0.3 + Double(b[1]) * 0.59 + Double(b[2]) * 0.11) / 255
        guard v < 0.3 else { return im }
        let bae = min(8, max(1, 0.1 / max(0.004, pow(v, 2.2))))      // 빛의 양으로 셈
        return im.applyingFilter("CINoiseReduction", parameters: ["inputNoiseLevel": 0.03, "inputSharpness": 0.4])
            .applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: log2(bae)])
            .applyingFilter("CIHighlightShadowAdjust", parameters: ["inputHighlightAmount": 0.6, "inputShadowAmount": 0.5])
            .cropped(to: e)
    }

    /// 2.516.5 눈에 힘 주기 — 먼 곳은 가운데를, 발밑과 손 쪽은 온 장면을 되도록 줄이지 않고 보냄(긴 쪽 1536점까지, 1메가 아래)
    private func siseonJpeg(_ im0: CIImage, siseon s: Int) -> Data? {
        let e = im0.extent
        guard e.width > 10, e.height > 10 else { return nil }
        var im = im0
        if s > 0 {
            let r: CGFloat = max(e.width, e.height) > 3000 ? 0.45 : 0.6   // 사진이 클수록 더 당김
            let w = e.width * r, h = e.height * r
            im = im0.cropped(to: CGRect(x: e.midX - w / 2, y: e.midY - h / 2, width: w, height: h))
        }
        im = bamDadeum(im)
        let gin = max(im.extent.width, im.extent.height)
        if gin > 1536 { let k = 1536 / gin; im = im.transformed(by: CGAffineTransform(scaleX: k, y: k)) }
        for jil in [0.8, 0.6, 0.4] {
            if let d = ci.jpegRepresentation(of: im, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): jil]), d.count < 1_000_000 { return d }
        }
        return nil
    }

    /// 긴 쪽 768점, 바로 세워 JPEG
    private func jpeg(_ j: NunJang, gin gn: CGFloat = 768, jil: Double = 0.6) -> Data? {
        var im = bamDadeum(CIImage(cvPixelBuffer: j.px).oriented(j.bang))
        let gin = max(im.extent.width, im.extent.height)
        if gin > gn { let s = gn / gin; im = im.transformed(by: CGAffineTransform(scaleX: s, y: s)) }
        return ci.jpegRepresentation(of: im, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): jil])
    }

    private func bonaegi(_ jpg: Data, jong: String, ijeon: String, angyeong: Bool, bakkwim: Double) {
        let gyeong = "gn" + UUID().uuidString
        var b = Data()
        func kan(_ k: String, _ v: String) { b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".data(using: .utf8)!) }
        kan("dev", Girok.shared.dev); kan("malgil", String(Seoljeong.shared.malGili)); kan("jong", jong); kan("ijeon", ijeon); kan("angyeong", angyeong ? "1" : "0"); kan("mo", NunModeu.shared.deuraibing ? "cha" : ""); kan("bam", KeunNun.bam ? "1" : "0")
        b.append("--\(gyeong)\r\nContent-Disposition: form-data; name=\"sajin\"; filename=\"j.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        b.append(jpg); b.append("\r\n--\(gyeong)--\r\n".data(using: .utf8)!)
        var r = URLRequest(url: url)
        r.httpMethod = "POST"; r.httpBody = b; r.timeoutInterval = 15
        r.setValue("multipart/form-data; boundary=\(gyeong)", forHTTPHeaderField: "Content-Type")
        let t0 = Date()
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            let ms = Int(Date().timeIntervalSince(t0) * 1000)
            DispatchQueue.main.async { self.badeum(o, jong: jong, ms: ms, kb: jpg.count / 1024, bakkwim: bakkwim) }
            self.jul.async { self.boneneunJung = false }
        }.resume()
    }

    // MARK: 대답 — 메인

    static var bam = false            // 2.516.4 과제 30 지금 장면이 어두움
    private var malhanMal = ""      // 2.516.4 과제 3 마지막으로 읽어 드린 해설
    private var malhanT = Date.distantPast
    /// 두 해설의 낱말이 얼마나 같은가(0~1)
    static func gatgi(_ a: String, _ b: String) -> Double {
        func nm(_ s: String) -> Set<String> { Set(s.components(separatedBy: CharacterSet(charactersIn: " .,")).filter { $0.count >= 2 }) }
        let x = nm(a), y = nm(b)
        guard !x.isEmpty, !y.isEmpty else { return 0 }
        return Double(x.intersection(y).count) / Double(min(x.count, y.count))
    }
    private var apHan = ""          // 2.516.1 이번 해설에서 먼저 읽은 앞부분
    private var apHanMs = 0

    private func apMalHagi(_ ap: String, jong: String, ms: Int) {
        guard kyeojim, BogiNun.shared.kyeojim, !ap.isEmpty, siseonM == 0 || jong == "jasehi" else { return }
        apHan = ap; apHanMs = ms
        // 2.516.6 앞부분을 먼저 읽는 길에서도 되풀이를 거름 — 12-26 저녁 「어두운 밤길 운전 중이며」를 열네 번 말한 일
        if jong != "jasehi", Date().timeIntervalSince(malhanT) < 60, KeunNun.gatgi(ap, malhanMal) >= 0.7 { return }
        malhanMal = ap; malhanT = Date()
        if ap.hasPrefix("그대로입니다") && jong != "jasehi" { return }
        if jong == "gil" || jong == "cha" { SoriEngine.shared.bbareugeHagi(ap) }
        NunMal.shared.deo(ap, .jangmyeon)
    }

    /// 2.516.1 해설이 16대 원칙을 지켰는지 저절로 점검(기록에 남겨 대클이 매일 보고)
    private func wonchikJeomgeom(_ mal: String, kan: Bool) -> [String] {
        var a: [String] = []
        if !kan { a.append("kan_mot") }
        if mal.contains("보이") || mal.contains("보여") || mal.contains("바라보") { a.append("boda") }
        if mal.contains("왼쪽") || mal.contains("오른쪽") || mal.contains("왼편") || mal.contains("오른편") { a.append("jwau") }
        if let c = mal.components(separatedBy: ". ").first, c.hasPrefix("1") || c.hasPrefix("2") || c.hasPrefix("3") || c.hasPrefix("4") || c.hasPrefix("5") || c.hasPrefix("6") || c.hasPrefix("7") || c.hasPrefix("8") || c.hasPrefix("9") { a.append("cheot_eopseum") }
        return a
    }

    private func badeum(_ o: [String: Any], jong: String, ms: Int, kb: Int, bakkwim: Double, live: Bool = false) {
        let ok = o["ok"] as? Bool ?? false
        var mal = (o["mal"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        var kan = (o["kan"] as? Bool) ?? false
        var nameoji = mal          // 먼저 읽은 앞부분을 뺀 나머지
        let ap = apHan; apHan = ""
        if live {
            if let k = KeunNunLive.kanPulgi(mal) {
                let y = KeunNunLive.yeokgi(k, jong: jong)
                kan = true; mal = y.mal.joined(separator: " ")
                nameoji = ap.isEmpty ? mal : y.mal.dropFirst(y.apSu).joined(separator: " ")
            } else { mal = KeunNunLive.dadeum(mal); if !KeunNunLive.haeseolInga(mal) { mal = "" }; nameoji = ap.isEmpty ? mal : "" }
        }
        let why = o["why"] as? String ?? (o.isEmpty ? "tongsin" : "")
        let wc = ok ? wonchikJeomgeom(mal, kan: kan) : []
        Girok.shared.namgi("keunnun", ["ok": ok, "jong": jong, "ms": ms, "kb": kb, "why": why, "geul": mal.count, "bakkwim": (bakkwim * 100).rounded() / 100, "live": live,
                                       "mal": String(mal.prefix(400)), "kan": kan, "wonchik": wc.joined(separator: ","), "ap_ms": ap.isEmpty ? -1 : apHanMs])
        guard kyeojim, BogiNun.shared.kyeojim else { return }
        // 2.516.5 대답이 오는 사이 고개를 옮기셨으면 지난 눈길의 해설은 읽지 않음(먼 곳 이야기를 발밑으로 알아들으실 수 있음)
        if (jong == "meolli" && siseonM <= 0) || (jong == "gakkai" && siseonM >= 0) || (siseonM != 0 && jong != "meolli" && jong != "gakkai" && jong != "jasehi") {
            // 2.516.9 (할일장 대클 5번, 이사장님 12-27 14시 47분 「1」) 다칠 수 있는 것이면 버리지 않고 「방금 보던 쪽에」를 붙여 읽음
            if ok, KeunNun.dachilMal(mal) {
                Girok.shared.namgi("keunnun_siseon_dachim", ["jong": jong])
                mal = "방금 보던 쪽에 " + mal
                if !nameoji.isEmpty { nameoji = "방금 보던 쪽에 " + nameoji }
            } else {
                Girok.shared.namgi("keunnun_dasi", ["why": "siseon_jinam", "jong": jong]); return
            }
        }
        guard ok else {
            // 2.516.2 사진 방식도 연달아 못 하면 한 번 알림(인터넷 끊김 등)
            jul.async {
                self.httpMot += 1
                Girok.shared.namgi("keunnun_dasi", ["why": "http_mot_" + (why.isEmpty ? "mot" : why), "http_mot": self.httpMot])
                if self.httpMot >= 2 { DispatchQueue.main.async { if !self.mothaeAllim && self.kyeojim && why != "hando" && why != "yeolsoe" && why != "kkeojim" { self.mothaeAllim = true; SoriEngine.shared.kkokMal("큰 눈이 지금 대답하지 못합니다. 폰 눈은 그대로 봅니다.") } } }
            }
            switch why {
            case "yeolsoe", "kkeojim": swim = true; kkeugi()                       // 준비되지 않았으면 이번에는 조용히 쉼
            case "hando": if !handoAllim { handoAllim = true; SoriEngine.shared.kkokMal(mal) }; swim = true; kkeugi()
            default: if jong == "jasehi" { SoriEngine.shared.kkokMal(mal.isEmpty ? "큰 눈이 지금 대답하지 못했습니다. 폰 눈은 그대로 봅니다." : mal) }
            }
            return
        }
        if !mal.isEmpty && !KeunNunLive.haeseolInga(mal) { Girok.shared.namgi("keunnun_dasi", ["why": "jogak", "geul": String(mal.prefix(40))]); mal = "" }   // 2.516.4 과제 1 사진 방식에서도
        majimakMal = mal; majimakT = Date()
        if mal.isEmpty {                                            // 2.516.2 빈 대답은 해설로 치지 않고 다시 물음
            jul.async {
                self.httpMot += 1                                    // 빈 대답이 이어지면 곧바로 다시 묻지 않고 간격대로(재민 한도 아낌)
                if self.httpMot < 2 { self.dasiSajin = true; self.bonaenT = .distantPast }
                Girok.shared.namgi("keunnun_dasi", ["why": "bin_http", "live": live, "http_mot": self.httpMot])
            }
            return
        }
        mothaeAllim = false
        let geudaero = mal.hasPrefix("그대로입니다")
        jul.async { self.httpMot = 0; if !geudaero { self.malJimun = self.bonaenJimun; self.malTj = Date(); self.bakkwimSijak = nil } }
        if jong != "jasehi", geudaero { return }
        let jm = mal
        if jong != "meolli" && jong != "gakkai" { jul.async { self.ijeonJul = String(jm.prefix(300)) } }
        let ilgeul = nameoji.trimmingCharacters(in: .whitespaces)
        guard !ilgeul.isEmpty else { return }
        // 2.516.4 과제 3 — 20초 안에 낱말이 70퍼센트 넘게 같은 해설은 다시 읽지 않음(자세히 봐 줘는 뺌)
        if jong != "jasehi", Date().timeIntervalSince(malhanT) < (jong == "cha" ? 60 : 20), KeunNun.gatgi(ilgeul, malhanMal) >= 0.7 {
            Girok.shared.namgi("keunnun_dasi", ["why": "doepuri", "geul": String(ilgeul.prefix(40))]); return
        }
        malhanMal = ilgeul; malhanT = Date()
        if jong == "gil" || jong == "cha" { SoriEngine.shared.bbareugeHagi(ilgeul) }   // 빌드 12 길이동모드는 20퍼센트 빠르게
        NunMal.shared.deo(ilgeul, .jangmyeon)
    }

    /// 폰 눈의 물건 이름이 큰 눈이 방금(12초 안) 말한 것에 다 들어 있으면 되풀이하지 않음
    func deureoIsseum(_ t: String) -> Bool {
        guard Date().timeIntervalSince(majimakT) < 12, !majimakMal.isEmpty else { return false }
        let mal = t.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        let l = mal.components(separatedBy: ", ").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return !l.isEmpty && l.allSatisfy { majimakMal.contains($0) }
    }
}
