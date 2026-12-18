// 아이폰 자봉 2.41.0 (261129-I40, 이사장님 지시 2026-11-29 「자봉앱을 획기적으로 쉽게」) — 말하며 걷기
// 걷기 시작부터 다 걸었습니다까지 귀를 열어 두고, 말이 1초 멈추면 받아써서 표시로 바꿉니다(안드로이드 JbMalgeotgi.kt 와 같음).
//   · 길눈과 함께 쓰는 귀(MalDeutgi)의 명령 듣기를 쉬지 않고 이어 엶 — 말이 없으면 그대로 다시 엶
//   · 말을 시작한 자리 — 받아쓰기가 끝난 때에서 말한 길이만큼 앞의 걸음 자리(JeomGeurigi.jariJapgi)
//   · 알아들은 표시는 걷는 화면의 같은 이름 단추에 3초 동안 노랗게 불, 짧은 소리와 진동 — 말로 대답하지 않음
//   · 자봉이 말하는 동안에는 열지 않고, 그때 들어온 말은 버림
import Foundation
import Combine

final class JabongMalgeotgi: ObservableObject {
    static let shared = JabongMalgeotgi()

    /// 설정 — 처음값 켬
    static var sseunda: Bool {
        get { UserDefaults.standard.object(forKey: "jb.malgeotgi") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "jb.malgeotgi") }
    }

    @Published private(set) var kyeojim = false
    @Published private(set) var bul: String?
    /// 2.509.0 만남점 확인 중 — 들은 말을 그리기 대신 여기로(말, 말한 길이)
    var gadoero: (([String], Double) -> Void)?
    private var bulTtae = Date.distantPast
    private var deutneun = false
    private var yeollinTtae = Date()
    private var silpae = 0
    /// 2.502.0 (261207, 이사장님 승인 「1」) 못 알아들은 때를 셈 — 빈 대답(bin)·자봉이 말하는 중이라 버림(beorim)·마이크를 못 엶(motyeom)
    ///   12-07 자봉 「음성도 제대로 알아듣지 못할 때가 많다」 — 이 셈이 기록에 없어 몇 번을 놓쳤는지 알 수 없었음
    private var semJal = 0, semBin = 0, semBeorim = 0, semMotyeom = 0
    private var semGijeok = Date()
    private var beorimMal: [String] = []
    private func semNamgi(_ dan: String) {
        guard semJal + semBin + semBeorim + semMotyeom > 0 else { return }
        Girok.shared.namgi("jb_malgeotgi_sem", ["dan": dan, "jal": semJal, "bin": semBin, "beorim": semBeorim, "motyeom": semMotyeom,
                                               "beorim_mal": String(beorimMal.joined(separator: " / ").prefix(200))])
        semJal = 0; semBin = 0; semBeorim = 0; semMotyeom = 0; beorimMal = []; semGijeok = Date()
    }

    func sijak() {
        guard !kyeojim else { return }
        guard MalDeutgi.heorakItda else {
            Girok.shared.namgi("jb_malgeotgi", ["ok": false])
            return
        }
        kyeojim = true; silpae = 0
        semJal = 0; semBin = 0; semBeorim = 0; semMotyeom = 0; beorimMal = []; semGijeok = Date()
        Girok.shared.namgi("jb_malgeotgi", ["ok": true])
        dasi(0.6)
    }

    func datgi() {
        guard kyeojim else { return }
        semNamgi("kkeut")
        kyeojim = false
        if deutneun { deutneun = false; gwiDatgi() }
    }

    func bulKyeogi(_ ireum: String) {
        bul = ireum; bulTtae = Date()
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let s = self else { return }
            if Date().timeIntervalSince(s.bulTtae) >= 2.9 { s.bul = nil }
        }
    }

    /// 2.505.0 (261218) 모두 녹음 중에는 알아듣기만 쉬고 마이크는 열어 둠 — 닫았다 열면 그 사이 말이 녹음에서 빠짐
    private func gwiDatgi() { if JabongNokeum.shared.dolda { MalDeutgi.shared.swigi() } else { MalDeutgi.shared.meomchugi() } }

    private func dasi(_ cho: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + cho) { [weak self] in self?.yeolgi() }
    }

    private func yeolgi() {
        guard kyeojim, !deutneun else { return }
        // 자봉이 말하는 동안이나 말로 표시·물음 듣기 중에는 열지 않음
        if SoriEngine.shared.malhaneunJung || JeomGeurigi.shared.malDeutneun { dasi(0.4); return }
        deutneun = true
        yeollinTtae = Date()
        if Date().timeIntervalSince(semGijeok) > 300 { semNamgi("5bun") }
        let ok = MalDeutgi.shared.myeongryeong(gidarim: 10) { [weak self] alts in
            guard let s = self else { return }
            s.deutneun = false
            s.gwiDatgi()
            guard s.kyeojim else { return }
            let beorim = SoriEngine.shared.malhaneunJung
            if alts.isEmpty { s.semBin += 1 }
            if beorim, !alts.isEmpty { s.semBeorim += 1; if s.beorimMal.count < 10 { s.beorimMal.append(String((alts.first ?? "").prefix(30))) } }
            if !beorim, !alts.isEmpty {
                s.semJal += 1
                // 말한 길이 — 글자 수로 어림(한 글자 0.2초, 1초 멈춤 더함), 그만큼 앞의 걸음 자리
                let gil = Double((alts.first ?? "").count) * 0.2 + 1.0
                if let g = s.gadoero { g(alts, gil) } else { JeomGeurigi.shared.malgeotgiBadeum(alts, apCho: gil) }
                s.silpae = 0
            }
            s.dasi(0.25)
        }
        if !ok {
            semMotyeom += 1
            deutneun = false
            silpae += 1
            dasi(min(20, 1.5 * Double(silpae)))
        }
    }
}
