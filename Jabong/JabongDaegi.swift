// 영상통화 받기 — 자봉 앱을 길눈님 전화기로 (자봉 앱 2.1.0, 빌드 261001-9, 대표님 승인 "1")
// ① "함께하겠습니다" 한 번에: 나스 rel.php 에 대기 등록(늘 켜 둠) + 카메라·마이크 허락 + 폰 알림 주소를 나스 apns.php 에 맡김
// ② 길손님이 도움을 청하면 나스가 애플 알림(VoIP)을 보내고, 폰은 일반 전화처럼 "길손님이 도움을 청합니다"를 띄워 울림(CallKit)
//    잠겨 있어도, 다른 앱을 쓰고 있어도. 받으시면 곧바로 통화(JabongTonghwa)
// ③ 다른 길눈님이 먼저 받으면 벨을 멈추고 "다른 분께 연결되었습니다. 감사합니다"
// 2.4.0 (261004-G1, 이사장님 승인 2026-10-04) 영상통화는 자봉 앱 하나로 받습니다.
//   가족·지인으로 받기 — 2.506.0부터 내 전화번호 뒷자리 4개(그 전에는 이음 번호 세 자리)와 부르실 내 이름을 넣으면 그 길손님 명단에 등록(나스 jiin.php a=ieum).
//     이때 이 폰의 대기 열쇠(k)가 지인 열쇠가 되어, 그 길손님이 나를 고르시면 이 폰만 "○○ 님이 화상통화를 요청합니다"로 울림.
//   영상통화 받지 않기 — 점지도만 그려 주시고 통화는 원치 않는 분. 대기를 끄고 알림 주소도 지움. 언제든 다시 켤 수 있음.
// 대표님 약속: 별명만(실명·전화번호는 화면에 없음), 자원봉사자는 수료 번호로, 해설사는 협회에 등록한 전화번호로 확인만.
import Foundation
import SwiftUI
import UIKit
import PushKit
import CallKit
import AVFoundation

final class JabongDaegi: NSObject, ObservableObject, PKPushRegistryDelegate, CXProviderDelegate {
    static let shared = JabongDaegi()
    private let d = UserDefaults.standard
    private let REL = "/eyec/rel.php"

    /// 받을 갈래 — 자원봉사자(haebong), 현장영상해설사(haeseolsa)
    @Published private(set) var kind: String
    @Published private(set) var byeol: String
    @Published private(set) var kyeojim: Bool          // 영상통화 받기를 켜 둠
    @Published private(set) var sangtae = ""
    /// 2.504.0 (261217-I49) 부름을 건네는 서버가 쉬는 중 — 「받고 있음」이라고 잘못 알리지 않게
    @Published private(set) var seobeoSwim = false
    /// 2.4.0 가족·지인으로 등록된 길손님 이름들과, 그분들이 부르실 내 이름
    @Published private(set) var gajok: [String]
    @Published private(set) var gajokIreum: String
    /// 2.506.0 (261218, 이사장님 승인 12-18 11시 37분) 전화번호 뒷자리로 청해 두고 길손님의 「예」를 기다리는 중
    @Published private(set) var gajokGidarim = false
    /// 길손님이 「예」 하셨을 때 화면에 띄울 글
    @Published var gajokDoem = ""
    private var gajokTimer: Timer?
    /// 2.4.0 영상통화 받지 않기를 고르심
    @Published private(set) var geobu: Bool
    // 2.508.0 (261218-I55, 이사장님 지시 12-18 14시 41분·승인 14시 44분) 역할마다 따로 — 가족·지인은 언제든, 자원봉사자·해설사는 본인이 정한 요일과 시간에만
    @Published private(set) var yGajok: Bool
    @Published private(set) var yHaebong: Bool
    @Published private(set) var yHaeseolsa: Bool
    /// 월요일부터 일요일까지, 받을 요일
    @Published private(set) var yoil: [Bool]
    /// 받기 시작·끝(자정부터 분). 같으면 하루 내내
    @Published private(set) var si: Int
    @Published private(set) var kkeut: Int
    /// 지금부터 받기·오늘은 쉬기가 끝나는 때(1970년부터 초)
    @Published private(set) var jigeumKkaji: Double
    @Published private(set) var swimKkaji: Double

    /// 이 폰의 대기 열쇠(나스 rel.php 의 k) — 처음 한 번 만들어 둠
    let k: String

    private var registry: PKPushRegistry?
    private let provider: CXProvider
    private let callCtrl = CXCallController()
    /// 지금 울리는 부름
    private var ulim: (uuid: UUID, room: String, mok: String)?
    private var salpimTimer: Timer?
    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 울리기 시작한 때 — 안드로이드와 같이 100초가 넘으면 스스로 멈춤
    private var ulimTtae = Date()
    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기를 누르고 내 것인지 확인하는 중인 전화(그동안은 통화 중과 같게 봄)와 그 받기 동작.
    ///   batgiChwiso 는 기다리는 사이 끊으셨거나 전화 화면이 시간을 넘긴 것 — 결과가 와도 통화를 열지 않음
    private var batgiUuid: UUID?
    private var batgiRoom = ""
    private var batgiAction: CXAnswerCallAction?
    private var batgiChwiso = false
    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 확인에 쓰는 시간 한도(초) — 전화 화면이 기다려 주는 동안 끝나게
    private static let BATGI_HANDO: TimeInterval = 8

    private override init() {
        kind = d.string(forKey: "jb.daegiKind") ?? ""
        byeol = d.string(forKey: "jb.daegiByeol") ?? ""
        kyeojim = d.bool(forKey: "jb.daegiOn")
        gajok = d.stringArray(forKey: "jb.gajok") ?? []
        gajokIreum = d.string(forKey: "jb.gajokIreum") ?? ""
        geobu = d.bool(forKey: "jb.geobu")
        if d.object(forKey: "jb.y.gajok") == nil {   // 예전에 정하신 것을 그대로 옮김
            let kd = d.string(forKey: "jb.daegiKind") ?? "", bam = d.bool(forKey: "jb.yagan")
            d.set(!(d.stringArray(forKey: "jb.gajok") ?? []).isEmpty || d.double(forKey: "jb.gajokGidarim") > 0, forKey: "jb.y.gajok")
            d.set(kd == "haebong", forKey: "jb.y.haebong"); d.set(kd == "haeseolsa", forKey: "jb.y.haeseolsa")
            d.set(kd.isEmpty ? "0000000" : "1111111", forKey: "jb.y.yoil")
            d.set(kd.isEmpty ? 540 : (bam ? 0 : 420), forKey: "jb.y.si"); d.set(kd.isEmpty ? 1080 : (bam ? 0 : 1320), forKey: "jb.y.kkeut")
        }
        yGajok = d.bool(forKey: "jb.y.gajok"); yHaebong = d.bool(forKey: "jb.y.haebong"); yHaeseolsa = d.bool(forKey: "jb.y.haeseolsa")
        yoil = (d.string(forKey: "jb.y.yoil") ?? "0000000").map { $0 == "1" }
        si = d.integer(forKey: "jb.y.si"); kkeut = d.integer(forKey: "jb.y.kkeut")
        jigeumKkaji = d.double(forKey: "jb.y.jigeum"); swimKkaji = d.double(forKey: "jb.y.swim")
        if let kk = d.string(forKey: "jb.daegiK"), !kk.isEmpty {
            k = kk
        } else {
            let s = "abcdefghijkmnpqrstuvwxyz23456789"
            let kk = "jb" + String((0..<20).map { _ in s.randomElement()! })
            d.set(kk, forKey: "jb.daegiK")
            k = kk
        }
        let cfg = CXProviderConfiguration()
        cfg.supportsVideo = true
        cfg.maximumCallGroups = 1
        cfg.maximumCallsPerCallGroup = 1
        cfg.supportedHandleTypes = [.generic]
        cfg.includesCallsInRecents = false
        provider = CXProvider(configuration: cfg)
        super.init()
        provider.setDelegate(self, queue: nil)
    }

    /// 앱을 켤 때 — 애플 알림(VoIP) 받을 준비. 꺼진 앱도 이것으로 깨어남
    func sijak() {
        let r = PKPushRegistry(queue: .main)
        r.delegate = self
        r.desiredPushTypes = [.voIP]
        registry = r
        if d.double(forKey: "jb.gajokGidarim") > 0 { gajokGidarim = true; gajokSalpigi() }   // 2.506.0 (261218, 이사장님 승인 12-18 11시 37분)
        if kyeojim { Task { await self.daegiAllim(on: true) } }   // 켤 때마다 대기를 새로 알림
        IceJuso.gaengsin()
    }

    var galraeIreum: String { kind.isEmpty ? "가족·지인" : (kind == "haeseolsa" ? "현장영상해설사" : "자원봉사자") }
    /// 나스 대기에 올릴 갈래와 이름 — 봉사 역할이 없으면 가족·지인(jiin)으로
    private var daegiKind: String { yHaeseolsa ? "haeseolsa" : yHaebong ? "haebong" : yGajok ? "jiin" : "" }
    private var daegiWho: String { byeol.isEmpty ? gajokIreum : byeol }
    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기·거절 때 나스에 알릴 내 이름 — 가족·지인만 등록하신 분은 별명이 비어 있어
    /// 길눈이 받았다는 것(taken)을 못 보고 1분 30초를 기다렸음. 안드로이드와 같게 daegiWho, 그것도 없으면 "자봉"
    private var batneunIreum: String { daegiWho.isEmpty ? "자봉" : daegiWho }

    // MARK: 2.4.0 가족·지인으로 받기 / 영상통화 받지 않기

    /// 이음 번호로 가족·지인 등록 — 성공하면 nil, 안 되면 까닭
    func gajokDeungrok(beonho: String, ireum: String) async -> String? {
        let b = beonho.filter { $0.isNumber }
        let nm = ireum.trimmingCharacters(in: .whitespaces)
        guard b.count == 4 || b.count == 3 else { return "내 전화번호 뒷자리 4개를 넣어 주십시오." }   // 세 자리는 옛 판 길눈이 준 연결 번호
        guard !nm.isEmpty else { return "길손님이 부르실 내 이름을 적어 주십시오." }
        _ = await AVCaptureDevice.requestAccess(for: .video)
        _ = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            AVAudioSession.sharedInstance().requestRecordPermission { c.resume(returning: $0) }
        }
        let dwi = b.count == 4
        guard let dt = try? await Tongsin.shared.getSae("/eyec/jiin.php", dwi ? ["a": "ieum4", "dwi": b, "name": nm, "k": k] : ["a": "ieum", "beonho": b, "name": nm, "k": k]),
              let j = try? JSONSerialization.jsonObject(with: dt) as? [String: Any] else {
            return "통신이 닿지 않았습니다. 잠시 뒤 다시 눌러 주십시오."
        }
        guard (j["ok"] as? Bool) == true else { return (j["error"] as? String) ?? "등록을 마치지 못했습니다." }
        let who = (j["who"] as? String) ?? "길손님"
        await MainActor.run {
            if dwi { self.gajokGidarimNoki(true) } else if !self.gajok.contains(who) { self.gajok.append(who) }
            self.gajokIreum = nm
            self.yGajok = true; self.d.set(true, forKey: "jb.y.gajok")   // 가족·지인으로 등록하시면 가족·지인 받기도 켬
            self.kyeojim = true
            self.geobu = false
            self.d.set(self.gajok, forKey: "jb.gajok"); self.d.set(nm, forKey: "jb.gajokIreum")
            self.d.set(true, forKey: "jb.daegiOn"); self.d.set(false, forKey: "jb.geobu")
        }
        await daegiAllim(on: true)
        tokenMatgigi()
        Girok.shared.namgi("jabong_gajok", [:])
        return nil
    }

    // MARK: 2.506.0 (261218, 이사장님 승인 12-18 11시 37분) 길손님의 「예」 기다리기 — 앱이 켜져 있는 동안 10초마다, 사흘까지

    private func gajokGidarimNoki(_ on: Bool) {
        gajokGidarim = on
        d.set(on ? Date().timeIntervalSince1970 : 0, forKey: "jb.gajokGidarim")
        gajokTimer?.invalidate(); gajokTimer = nil
        if on { gajokSalpigi() }
    }

    private func gajokSalpigi() {
        gajokTimer?.invalidate()
        gajokTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.gajokHanbeon() }
        gajokHanbeon()
    }

    private func gajokHanbeon() {
        guard gajokGidarim, Tongsin.shared.yeongyeol else { return }
        Task {
            guard let dt = try? await Tongsin.shared.getSae("/eyec/jiin.php", ["a": "ieum4_bogi", "k": k]),
                  let j = try? JSONSerialization.jsonObject(with: dt) as? [String: Any], (j["ok"] as? Bool) == true else { return }
            let who = (j["who"] as? [String]) ?? []
            let gi = (j["gidarim"] as? Int) ?? 0
            await MainActor.run {
                guard self.gajokGidarim else { return }
                var sae = who.filter { !self.gajok.contains($0) }
                if sae.isEmpty, who.count > self.d.integer(forKey: "jb.gajokSu"), let m = who.last { sae = [m] }   // 이름이 같은 두 분
                self.d.set(who.count, forKey: "jb.gajokSu")
                if !who.isEmpty { self.gajok = Array(NSOrderedSet(array: who)) as? [String] ?? who; self.d.set(self.gajok, forKey: "jb.gajok") }
                if gi == 0 || Date().timeIntervalSince1970 - self.d.double(forKey: "jb.gajokGidarim") > 259_200 { self.gajokGidarimNoki(false) }
                if !sae.isEmpty {
                    self.gajokDoem = sae.map { $0 + " 님" }.joined(separator: ", ") + "과 연결되었습니다. 보아드림 서비스를 요청하시면 이 폰이 전화처럼 울립니다."
                    SoriEngine.shared.mal(self.gajokDoem)
                    Girok.shared.namgi("jabong_gajok_doem", [:])
                    Task { await self.daegiAllim(on: self.kyeojim) }
                }
            }
        }
    }

    /// 영상통화 받지 않기 — 대기를 끄고 알림 주소도 지움
    func geobuhagi() async {
        await daegiAllim(on: false)
        if let bd = try? JSONSerialization.data(withJSONObject: ["who": k]) { _ = await Tongsin.shared.post("/eyec/apns.php", ["a": "jiugi"], bd) }
        await MainActor.run {
            self.kyeojim = false; self.geobu = true
            self.d.set(false, forKey: "jb.daegiOn"); self.d.set(true, forKey: "jb.geobu")
        }
        Girok.shared.namgi("jabong_geobu", [:])
    }

    // MARK: 2.508.0 (261218-I55, 이사장님 지시 12-18 14시 41분·승인 14시 44분) 받을 역할과 시간 저장하기

    /// 못 한 까닭들(없으면 빈 배열). 확인되지 않은 역할만 꺼지고 나머지는 저장됨
    func jeojang(gajok g: Bool, haebong hb: Bool, haeseolsa hs: Bool, byeol b0: String, surye: String, tel: String, yoil y: [Bool], si s0: Int, kkeut k0: Int) async -> [String] {
        let b = b0.trimmingCharacters(in: .whitespaces)
        guard g || hb || hs else { await geobuhagi(); await yeokNoki(false, false, false); return [] }
        // 카메라·마이크 허락을 지금 받아 둠 — 통화 때 허용 창을 찾는 일이 없게
        _ = await AVCaptureDevice.requestAccess(for: .video)
        _ = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            AVAudioSession.sharedInstance().requestRecordPermission { c.resume(returning: $0) }
        }
        var q = batgiQ(on: true, g, hb, hs, b, y, s0, k0, jigeumKkaji, swimKkaji)
        q["surye"] = surye; q["tel"] = tel
        let dt: Data
        do { dt = try await Tongsin.shared.getSae(REL, q) } catch {
            return [(error as? URLError)?.code == .badServerResponse ? "보아드림 서비스를 연결하는 협회 서버가 지금 쉬고 있어 저장하지 못했습니다. 점지도 그리기는 그대로 쓰실 수 있습니다." : "통신이 닿지 않아 저장하지 못했습니다. 잠시 뒤 다시 눌러 주십시오."]
        }
        guard let j = try? JSONSerialization.jsonObject(with: dt) as? [String: Any], (j["ok"] as? Bool) == true, let ye = j["yeok"] as? [String: Bool] else { return ["저장하지 못했습니다. 잠시 뒤 다시 눌러 주십시오."] }
        await MainActor.run {
            self.byeol = b; self.yoil = y; self.si = s0; self.kkeut = k0; self.geobu = false; self.seobeoSwim = false
            self.d.set(b, forKey: "jb.daegiByeol"); self.d.set(y.map { $0 ? "1" : "0" }.joined(), forKey: "jb.y.yoil")
            self.d.set(s0, forKey: "jb.y.si"); self.d.set(k0, forKey: "jb.y.kkeut"); self.d.set(false, forKey: "jb.geobu")
        }
        await yeokNoki(ye["gajok"] ?? false, ye["haebong"] ?? false, ye["haeseolsa"] ?? false)
        tokenMatgigi()
        Girok.shared.namgi("jabong_batgi", ["gajok": yGajok, "haebong": yHaebong, "haeseolsa": yHaeseolsa, "yoil": y.filter { $0 }.count, "si": s0, "kkeut": k0])
        return (j["motham"] as? [String]) ?? []
    }

    @MainActor private func yeokNoki(_ g: Bool, _ hb: Bool, _ hs: Bool) {
        yGajok = g; yHaebong = hb; yHaeseolsa = hs
        d.set(g, forKey: "jb.y.gajok"); d.set(hb, forKey: "jb.y.haebong"); d.set(hs, forKey: "jb.y.haeseolsa")
        kind = hs ? "haeseolsa" : hb ? "haebong" : ""
        d.set(kind, forKey: "jb.daegiKind")
        kyeojim = g || hb || hs
        d.set(kyeojim, forKey: "jb.daegiOn")
    }

    /// 2.508.0 (이사장님 12-18 14시 50분) 내 봉사 실적 — 서버 실적 장부에서
    func naeSiljeok() async -> String {
        guard let dt = try? await Tongsin.shared.getSae(REL, ["a": "naesiljeok", "k": k]), let j = try? JSONSerialization.jsonObject(with: dt) as? [String: Any] else { return "통신이 닿지 않아 실적을 읽지 못했습니다. 잠시 뒤 다시 눌러 주십시오." }
        return (j["mal"] as? String) ?? (j["msg"] as? String) ?? "실적을 읽지 못했습니다."
    }

    /// 정한 시간이 아니어도 2시간 동안 받기
    func jigeumBatgi() async { await ttaeNoki(jigeum: Date().timeIntervalSince1970 + 7200, swim: 0) }
    /// 자원봉사·해설 요청만 오늘 자정까지 쉬기 — 가족·지인은 그대로 울림
    func oneulSwigi() async { await ttaeNoki(jigeum: 0, swim: Calendar.current.startOfDay(for: Date()).addingTimeInterval(86400).timeIntervalSince1970) }
    /// 정하신 요일과 시간대로
    func jeonghanDaero() async { await ttaeNoki(jigeum: 0, swim: 0) }

    private func ttaeNoki(jigeum: Double, swim: Double) async {
        await MainActor.run {
            self.jigeumKkaji = jigeum; self.swimKkaji = swim
            self.d.set(jigeum, forKey: "jb.y.jigeum"); self.d.set(swim, forKey: "jb.y.swim")
        }
        await daegiAllim(on: kyeojim)
        Girok.shared.namgi("jabong_ttae", ["jigeum": jigeum > 0, "swim": swim > 0])
    }

    private func batgiQ(on: Bool, _ g: Bool, _ hb: Bool, _ hs: Bool, _ b: String, _ y: [Bool], _ s0: Int, _ k0: Int, _ ji: Double, _ sw: Double) -> [String: String] {
        var q = ["a": "batgi", "k": k, "on": on ? "1" : "0", "gajok": g ? "1" : "0", "haebong": hb ? "1" : "0", "haeseolsa": hs ? "1" : "0",
                 "who": b, "whog": gajokIreum, "yoil": y.map { $0 ? "1" : "0" }.joined(), "si": "\(s0)", "kkeut": "\(k0)", "jigeum": "\(Int(ji))", "swim": "\(Int(sw))"]
        if !HanPon.gd.isEmpty { q["gd"] = HanPon.gd }   // 2.17.0 한 폰 표 — 같은 폰의 내 길눈 요청은 울리지 않게
        return q
    }

    static let yoilIreum = ["월요일", "화요일", "수요일", "목요일", "금요일", "토요일", "일요일"]
    static func sigakMal(_ b: Int) -> String {
        let h = b / 60, m = b % 60
        return (h < 12 ? "오전 " : "오후 ") + "\(h % 12 == 0 ? 12 : h % 12)시" + (m > 0 ? " \(m)분" : "")
    }
    /// 받을 요일과 시간을 한마디로
    var ttaeMal: String {
        let l = zip(JabongDaegi.yoilIreum, yoil).filter { $0.1 }.map { $0.0 }
        if l.isEmpty { return "받을 요일을 아직 정하지 않아 울리지 않습니다" }
        let y = l.count == 7 ? "매일" : l.joined(separator: ", ")
        return y + (si == kkeut ? " 하루 내내" : " \(JabongDaegi.sigakMal(si))부터 " + (si > kkeut ? "다음 날 " : "") + "\(JabongDaegi.sigakMal(kkeut))까지")
    }

    /// 잠시 쉬기 / 다시 함께하기
    func swigi(_ swim: Bool) async {
        await daegiAllim(on: !swim)
        await MainActor.run {
            self.kyeojim = !swim
            self.d.set(!swim, forKey: "jb.daegiOn")
        }
        if swim, let bd = try? JSONSerialization.data(withJSONObject: ["who": k]) { _ = await Tongsin.shared.post("/eyec/apns.php", ["a": "jiugi"], bd) }
        if !swim { tokenMatgigi() }
    }

    private func daegiAllim(on: Bool) async {
        guard !daegiKind.isEmpty else { return }
        let q = batgiQ(on: on, yGajok, yHaebong, yHaeseolsa, byeol, yoil, si, kkeut, jigeumKkaji, swimKkaji)
        var swim = false
        do { _ = try await Tongsin.shared.getSae(REL, q) } catch { swim = (error as? URLError)?.code == .badServerResponse }
        let s = swim
        await MainActor.run { self.seobeoSwim = s }
    }

    /// 폰 알림 주소를 나스에 맡김
    private func tokenMatgigi() {
        guard kyeojim, let t = registry?.pushToken(for: .voIP) else { return }
        let hex = t.map { String(format: "%02x", $0) }.joined()
        let bon: [String: Any] = ["who": k, "voip": hex, "app": "jabong", "kind": daegiKind]
        guard let bd = try? JSONSerialization.data(withJSONObject: bon) else { return }
        Task { _ = await Tongsin.shared.post("/eyec/apns.php", ["a": "deung"], bd) }
    }

    // MARK: PKPushRegistryDelegate

    func pushRegistry(_ registry: PKPushRegistry, didUpdate pushCredentials: PKPushCredentials, for type: PKPushType) {
        tokenMatgigi()
    }

    func pushRegistry(_ registry: PKPushRegistry, didReceiveIncomingPushWith payload: PKPushPayload, for type: PKPushType, completion: @escaping () -> Void) {
        let p = payload.dictionaryPayload
        let room = (p["room"] as? String) ?? ""
        let mok = (p["mok"] as? String) ?? ""
        let gal = (p["galrae"] as? String) ?? ""
        let buleun = (p["byeol"] as? String) ?? ""
        // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 같은 폰의 내 길눈이 청한 것 — 애플 약속대로 전화 화면은 알리되 곧바로 말없이 닫음
        let gd = (p["gd"] as? String) ?? ""
        let naPon = !gd.isEmpty && gd == HanPon.gd
        IceJuso.gaengsin()   // 2.5.0 받기 전에 영상 다리 주소를 새로
        let uuid = UUID()
        // 애플 약속: 이 알림을 받으면 반드시 전화 화면을 띄워야 함
        let u = CXCallUpdate()
        u.remoteHandle = CXHandle(type: .generic, value: "길손님")
        if gal == "jiin" {
            u.localizedCallerName = buleun.isEmpty ? "길손님이 화상통화를 요청합니다" : buleun + " 님이 화상통화를 요청합니다"
        } else {
            u.localizedCallerName = gal == "haeseolsa" ? "길손님이 현장영상해설사를 청합니다" : "길손님이 도움을 청합니다"
        }
        u.hasVideo = true
        u.supportsHolding = false
        u.supportsGrouping = false
        u.supportsUngrouping = false
        u.supportsDTMF = false
        provider.reportNewIncomingCall(with: uuid, update: u) { [weak self] e in
            completion()
            guard let self = self else { return }
            if naPon {
                self.provider.reportCall(with: uuid, endedAt: nil, reason: .remoteEnded)
                Girok.shared.namgi("jabong_napon", [:])
                return
            }
            // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 통화 중(받기 확인 중 포함)에 온 부름은 말없이 버리지 않고 나스에 거절로 알림 —
            //   길손님이 1분 30초를 기다리지 않고 곧바로 다른 분께 넘기시게
            let bappeum = JabongTonghwa.shared.tonghwaJung || self.batgiUuid != nil
            if e != nil || room.isEmpty || bappeum {
                self.provider.reportCall(with: uuid, endedAt: nil, reason: .failed)
                // 지금 내가 받은 그 방이면(알림이 겹쳐 온 것) 거절을 보내지 않음 — 내 받기가 풀리지 않게
                let naBang = room == JabongTonghwa.shared.room || room == self.batgiRoom
                if bappeum && !room.isEmpty && !naBang {
                    self.geojeolAllim(room)
                    Girok.shared.namgi("jabong_bappeum", [:])
                }
                return
            }
            self.ulim = (uuid, room, mok)
            self.ulimTtae = Date()
            Girok.shared.namgi("jabong_ulim", ["gal": gal])
            self.salpigi()
        }
    }

    /// 울리는 동안 2초마다: 다른 분이 받았는지, 길손님이 그만두었는지
    private func salpigi() {
        salpimTimer?.invalidate()
        salpimTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] t in
            guard let self = self, let u = self.ulim else { t.invalidate(); return }
            // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 100초 넘게 울리면 받지 않은 전화로 닫고 벨을 멈춤(안드로이드와 같음)
            if Date().timeIntervalSince(self.ulimTtae) > 100 {
                self.ulimKkeut(.unanswered)
                Girok.shared.namgi("jabong_ulim_hando", [:])
                return
            }
            Task {
                guard let dt = try? await Tongsin.shared.getSae(self.REL, ["a": "jindo", "room": u.room]),
                      let j = try? JSONSerialization.jsonObject(with: dt) as? [String: Any] else { return }
                let sal = (j["sal"] as? Bool) ?? true
                let takenK = (j["takenK"] as? String) ?? ""
                let gd = (j["gd"] as? String) ?? ""
                await MainActor.run {
                    guard let cur = self.ulim, cur.uuid == u.uuid else { return }
                    if !gd.isEmpty && gd == HanPon.gd {
                        // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 나스가 알려 준 요청 폰이 이 폰이면 말없이 닫음
                        self.ulimKkeut(.remoteEnded)
                    } else if !takenK.isEmpty && takenK != self.k {
                        self.ulimKkeut(.answeredElsewhere)
                        SoriEngine.shared.mal("다른 분께 연결되었습니다. 감사합니다.")
                    } else if !sal {
                        self.ulimKkeut(.remoteEnded)
                    }
                }
            }
        }
    }

    private func ulimKkeut(_ why: CXCallEndedReason) {
        salpimTimer?.invalidate(); salpimTimer = nil
        if let u = ulim { provider.reportCall(with: u.uuid, endedAt: nil, reason: why) }
        ulim = nil
    }

    /// 통화를 마칠 때 전화 화면도 닫음
    func tonghwaKkeut(_ uuid: UUID) {
        // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 전화 화면 닫기가 안 되면(이미 닫힌 전화 등) 통화 화면을 직접 정리 — 화면이 남지 않게
        callCtrl.request(CXTransaction(action: CXEndCallAction(call: uuid))) { e in
            guard e != nil else { return }
            DispatchQueue.main.async {
                Girok.shared.namgi("jabong_kkeut_oryu", [:])
                JabongTonghwa.shared.kkeunki(bonaegi: true)
            }
        }
    }

    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 전화 화면의 이 전화가 아직 살아 있는지(끊기지 않았는지)
    private func jeonhwaSalainna(_ uuid: UUID) -> Bool {
        guard let c = callCtrl.callObserver.calls.first(where: { $0.uuid == uuid }) else { return false }
        return !c.hasEnded
    }

    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 확인을 그만둠 — 받기 동작은 실패로 돌려주고, 결과가 오면 열지 않음
    private func batgiGeumanduki(_ why: String) {
        guard batgiUuid != nil else { return }
        batgiChwiso = true
        batgiAction?.fail()
        batgiAction = nil
        Girok.shared.namgi("jabong_batgi_chwiso", ["why": why])
    }

    // MARK: CXProviderDelegate

    func providerDidReset(_ provider: CXProvider) {
        batgiGeumanduki("reset")   // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09)
        JabongTonghwa.shared.kkeunki(bonaegi: true)
    }

    func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        guard let u = ulim, u.uuid == action.callUUID else { action.fail(); return }
        salpimTimer?.invalidate(); salpimTimer = nil
        ulim = nil
        // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 확인 중 표시 — 8초 안에 끝냄. 그사이 끊으시거나 전화 화면이 시간을 넘기면 그만둠
        batgiUuid = u.uuid
        batgiRoom = u.room
        batgiAction = action
        batgiChwiso = false
        Task {
            // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 다툼 — 내 것임이 확인될 때만 통화를 엶.
            //   진 쪽이 통화를 열었다가 닫으며 보낸 끊기 신호가 진짜 통화를 끊던 일. 지면 전화 화면도 닫음
            let g = await self.batgiDatum(u.room)
            await MainActor.run {
                let chwiso = self.batgiChwiso || self.batgiUuid != u.uuid
                if self.batgiUuid == u.uuid {
                    self.batgiUuid = nil; self.batgiRoom = ""; self.batgiAction = nil; self.batgiChwiso = false
                }
                if chwiso {
                    // 기다리는 사이 끊으셨거나 전화 화면이 시간을 넘김 — 내 받기가 되었을 수 있으면 나스에 놓아 줌(a=geojeol)
                    if g != .nam { self.geojeolAllim(u.room) }
                    Girok.shared.namgi("jabong_batgi_jim", ["g": "chwiso"])
                    return
                }
                if g == .nae && self.jeonhwaSalainna(u.uuid) {
                    action.fulfill()
                    JabongTonghwa.shared.sijak(room: u.room, mok: u.mok, uuid: u.uuid)
                    Girok.shared.namgi("jabong_batum", [:])
                    return
                }
                // 확인하지 못했거나(받기 답을 잃었을 수 있음), 내 것인데 전화가 이미 닫혔으면 받기를 놓아 줌 — 길손님이 40초를 기다리지 않게
                if g != .nam { self.geojeolAllim(u.room) }
                action.fail()
                self.provider.reportCall(with: u.uuid, endedAt: nil, reason: g == .nam ? .answeredElsewhere : .failed)
                SoriEngine.shared.mal(g == .nam ? "다른 분이 먼저 받으셨습니다." : "연결되지 않았습니다.")
                Girok.shared.namgi("jabong_batgi_jim", ["g": g == .nam ? "nam" : (g == .nae ? "datim" : "motham")])
            }
        }
    }

    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 전화 화면이 받기를 기다리다 시간을 넘김 — 받기를 실패로 돌리고 전화를 닫음
    func provider(_ provider: CXProvider, timedOutPerforming action: CXAction) {
        if let a = action as? CXAnswerCallAction, batgiUuid == a.callUUID {
            batgiGeumanduki("sigan")
            provider.reportCall(with: a.callUUID, endedAt: nil, reason: .failed)
        }
    }

    func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 확인을 기다리는 사이 끊으심 — 확인 결과가 와도 열지 않음(받기가 되었으면 그때 놓아 줌)
        if let b = batgiUuid, b == action.callUUID {
            batgiGeumanduki("kkeum")
            action.fulfill()
            return
        }
        if let u = ulim, u.uuid == action.callUUID {
            salpimTimer?.invalidate(); salpimTimer = nil
            ulim = nil
            // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 전에 거절하심 — 나스에 알려 길손님이 1분 30초를 기다리지 않게
            geojeolAllim(u.room)
        } else {
            JabongTonghwa.shared.kkeunki(bonaegi: true)
        }
        action.fulfill()
    }

    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 다툼의 결과 — 내 것, 다른 분 것, 확인하지 못함(통신·방 없음)
    enum BatgiGyeolgwa { case nae, nam, motham }

    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) a=take 를 보내고(답이 없으면 한 번 더), 답으로 내 것임이 분명하지 않으면
    ///   a=jindo(&k=내 열쇠)로 takenK 가 내 열쇠인지 확인함(두 번까지). 안드로이드 JabongDaegi.batgiDatum 과 같음
    ///   2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 모두 합쳐 8초 안에(한 번 묻기는 3초까지) — 전화 화면이 받기를 기다려 주는 동안 끝나게
    private func batgiDatum(_ room: String) async -> BatgiGyeolgwa {
        let handoTtae = Date().addingTimeInterval(JabongDaegi.BATGI_HANDO)
        let q = ["a": "take", "room": room, "who": batneunIreum, "k": k]
        var j = await relJson(q, handoTtae)
        if j == nil { j = await relJson(q, handoTtae) }
        if let j = j {
            if (j["ok"] as? Bool) == false { return .nam }
            let tk = ((j["takenK"] as? String) ?? (j["taken_k"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
            if !tk.isEmpty { return tk == k ? .nae : .nam }
        }
        for _ in 0..<2 {
            guard let jj = await relJson(["a": "jindo", "room": room, "k": k], handoTtae) else { continue }
            let tk = ((jj["takenK"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
            if tk == k { return .nae }
            return tk.isEmpty ? .motham : .nam
        }
        return .motham
    }

    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 받기 확인용 물음 — 한도 시각(handoTtae)을 넘기지 않게 한 번에 3초까지만 기다림
    private func relJson(_ q: [String: String], _ handoTtae: Date) async -> [String: Any]? {
        let namun = handoTtae.timeIntervalSinceNow
        guard namun > 0.3, var c = URLComponents(string: "https://lvd.ada.or.kr" + REL) else { return nil }
        c.queryItems = q.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let u = c.url else { return nil }
        let r = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: min(3, namun))
        guard let dap = try? await URLSession.shared.data(for: r),
              (dap.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONSerialization.jsonObject(with: dap.0) as? [String: Any]
    }

    /// 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 거절을 나스에 알림(a=geojeol) — 길눈은 jindo 의 geojeol 수로 알아챔
    private func geojeolAllim(_ room: String) {
        guard !room.isEmpty else { return }
        let q = ["a": "geojeol", "room": room, "k": k, "who": batneunIreum]
        Task { _ = try? await Tongsin.shared.getSae(self.REL, q) }
        Girok.shared.namgi("jabong_geojeol", [:])
    }

    func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
        JabongTonghwa.shared.sorijariYeollim(audioSession)
    }

    func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
        JabongTonghwa.shared.sorijariDatim(audioSession)
    }
}

// MARK: 화면 — 그리기 탭의 "영상통화 받기"
// 2.508.0 (261218-I55, 이사장님 지시 12-18 14시 41분·승인 14시 44분) 처음 여실 때의 허락 창과 같은 화면. 전체 허락과 역할 셋을 체크로, 자원봉사자·해설사는 요일과 시간도 체크로

struct JbHamkkeView: View {
    /// 처음 여실 때 한 번 뜨는 허락 창인가
    var cheoeum = false
    var machim: () -> Void = {}
    @ObservedObject private var g = JabongDaegi.shared
    @State private var gajok = false
    @State private var haebong = false
    @State private var haeseolsa = false
    @State private var byeol = ""
    @State private var surye = ""
    @State private var tel = ""
    @State private var yoil = [Bool](repeating: false, count: 7)
    @State private var si = 540
    @State private var kkeut = 1080
    @State private var beonho = ""
    @State private var gajokIreum = ""
    @State private var allim = ""
    @State private var hal = false
    @State private var bulreotda = false
    @AccessibilityFocusState private var allimChojeom: Bool

    private var bongsa: Bool { haebong || haeseolsa }
    private var bakkwim: Bool {
        bulreotda && (gajok != g.yGajok || haebong != g.yHaebong || haeseolsa != g.yHaeseolsa
            || ((g.yHaebong || g.yHaeseolsa || bongsa) && (yoil != g.yoil || si != g.si || kkeut != g.kkeut || byeol != g.byeol)))
    }

    private var jigeumMal: String {
        if g.geobu || !(g.yGajok || g.yHaebong || g.yHaeseolsa) { return "지금은 아무 요청도 받지 않습니다. 점지도 그리기는 그대로 쓰실 수 있습니다." }
        if !g.kyeojim { return "지금은 모두 쉬는 중입니다. 어떤 요청도 울리지 않습니다." }
        if g.seobeoSwim { return "받기를 켜 두셨지만 지금은 협회 서버가 쉬어 울리지 않습니다." }
        var l: [String] = []
        if g.yGajok { l.append("가족·지인은 언제든 울립니다." + (g.gajok.isEmpty ? " 아직 연결된 길손님이 없습니다. 아래에서 내 전화번호 뒷자리로 등록해 주십시오." : " 연결된 길손님은 " + g.gajok.map { $0 + " 님" }.joined(separator: ", ") + "입니다.")) }
        if g.yHaebong || g.yHaeseolsa {
            let ir = [g.yHaebong ? "자원봉사자" : "", g.yHaeseolsa ? "현장영상해설사" : ""].filter { !$0.isEmpty }.joined(separator: "와 ")
            let now = Date().timeIntervalSince1970
            l.append("\(ir)로는 " + (now < g.swimKkaji ? "오늘은 쉽니다." : now < g.jigeumKkaji ? "지금부터 받기를 켜 두셨습니다." : g.ttaeMal + (g.yoil.contains(true) ? " 울립니다." : ".")))
        }
        return l.joined(separator: " ")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !allim.isEmpty { Text(allim).font(.title3).accessibilityFocused($allimChojeom) }
                if !g.gajokDoem.isEmpty { Text(g.gajokDoem).font(.title3) }
                else if g.gajokGidarim { Text("길손님의 확인을 기다리고 있습니다. 길손님이 길눈에서 예를 누르시면 연결됩니다.").font(.title3) }
                if cheoeum {
                    Text("시각장애인 길손님의 보아드림 서비스를 받으시겠습니까?").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text("받으실 것을 체크해 주십시오. 나중에 그리기 탭의 보아드림 받기에서 언제든 바꾸실 수 있습니다.").font(.title3)
                } else {
                    Text(jigeumMal).font(.title3)
                    if !g.kyeojim && !g.geobu && (g.yGajok || g.yHaebong || g.yHaeseolsa) {
                        Button("다시 받기 — 쉬기를 마칩니다") { il("다시 받습니다.") { await g.swigi(false) } }.buttonStyle(KeunDanchu()).disabled(hal)
                    }
                    if g.kyeojim && (g.yHaebong || g.yHaeseolsa) {
                        let now = Date().timeIntervalSince1970
                        if now < g.jigeumKkaji || now < g.swimKkaji {
                            Button("정한 시간대로 돌아가기") { il("정하신 요일과 시간대로 받습니다.") { await g.jeonghanDaero() } }.buttonStyle(KeunDanchu()).disabled(hal)
                        }
                        if now >= g.jigeumKkaji {
                            Button("지금부터 받기 — 정한 시간이 아니어도 2시간 동안") { il("지금부터 2시간 동안 받습니다.") { await g.jigeumBatgi() } }.buttonStyle(KeunDanchu()).disabled(hal).accessibilityInputLabels(["지금부터 받기"])
                        }
                        if now >= g.swimKkaji {
                            Button("오늘은 쉬기 — 자원봉사와 해설 요청만 쉬고 가족·지인은 울립니다") { il("오늘 자정까지 쉽니다. 가족·지인의 요청은 그대로 울립니다.") { await g.oneulSwigi() } }.buttonStyle(KeunDanchu()).disabled(hal).accessibilityInputLabels(["오늘은 쉬기"])
                        }
                    }
                }
                if !cheoeum && (g.yHaebong || g.yHaeseolsa) {
                    Button("내 보아드림 서비스 봉사 실적 듣기") {
                        hal = true
                        Task { let m = await g.naeSiljeok(); await MainActor.run { hal = false; allyeo(m) } }
                    }.buttonStyle(KeunDanchu()).disabled(hal)
                }
                Text("받으실 역할").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                chek("전체 허락 — 아래 세 가지 모두", Binding(get: { gajok && haebong && haeseolsa }, set: { gajok = $0; haebong = $0; haeseolsa = $0 }))
                chek("가족·지인 — 언제든 울립니다", $gajok)
                chek("자원봉사자 — 교육을 마치신 분, 정한 시간에만 울립니다", $haebong)
                chek("현장영상해설사 — 협회 해설사, 정한 시간에만 울립니다", $haeseolsa)
                if bongsa {
                    TextField("길손님이 들으실 별명 — 실명은 나오지 않습니다", text: $byeol).textFieldStyle(.roundedBorder).font(.title3)
                    if haebong && !g.yHaebong {
                        TextField("자원봉사자 수료 번호 — 협회에서 받으신 번호", text: $surye).textInputAutocapitalization(.characters).autocorrectionDisabled().textFieldStyle(.roundedBorder).font(.title3)
                    }
                    if haeseolsa && !g.yHaeseolsa {
                        TextField("해설사 전화번호 — 협회에 등록하신 번호, 확인에만 씁니다", text: $tel).keyboardType(.phonePad).textFieldStyle(.roundedBorder).font(.title3)
                    }
                    Text("받으실 요일").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    chek("매일", Binding(get: { !yoil.contains(false) }, set: { v in yoil = [Bool](repeating: v, count: 7) }))
                    ForEach(0..<7, id: \.self) { n in
                        chek(JabongDaegi.yoilIreum[n], Binding(get: { yoil[n] }, set: { yoil[n] = $0 }))
                    }
                    Text("받으실 시간").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    chek("하루 내내", Binding(get: { si == kkeut }, set: { v in if v { si = 0; kkeut = 0 } else { si = 540; kkeut = 1080 } }))
                    if si != kkeut {
                        DatePicker("시작 시각", selection: sigak($si), displayedComponents: .hourAndMinute).font(.title3).frame(minHeight: 50)
                        DatePicker("끝 시각", selection: sigak($kkeut), displayedComponents: .hourAndMinute).font(.title3).frame(minHeight: 50)
                        if si > kkeut { Text("밤을 넘겨 다음 날 \(JabongDaegi.sigakMal(kkeut))까지 받습니다.").font(.body) }
                    }
                }
                Button(cheoeum ? "이대로 허락하기" : "이대로 저장하기") { jeojang() }.buttonStyle(KeunDanchu()).disabled(hal)
                if cheoeum {
                    Button("나중에 정하기 — 지금은 바꾸지 않습니다") { machim() }.buttonStyle(KeunDanchu()).disabled(hal)
                } else if gajok {
                    Text("가족·지인으로 등록 — 내 전화번호 뒷자리로").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    Text("길손님이 길눈의 가족·지인 명단에 내 이름과 전화번호를 먼저 적어 두셔야 합니다.").font(.body)
                    TextField("내 휴대전화 번호 뒷자리 4개", text: $beonho).keyboardType(.numberPad).textFieldStyle(.roundedBorder).font(.title3)
                    TextField("길손님이 부르실 내 이름 — 보기: 큰딸, 김철수", text: $gajokIreum).textFieldStyle(.roundedBorder).font(.title3)
                    Button("가족·지인으로 등록하기") { gajokDeungrok() }.buttonStyle(KeunDanchu()).disabled(hal)
                }
            }
            .padding()
        }
        .sokHwamyeon(cheoeum ? "보아드림 서비스 허락" : "보아드림 받기")
        .onAppear { if !bulreotda { bulreogi() } }
        .onDisappear {
            // 저장하지 않고 나가시면 저절로 저장 — 확인 번호가 새로 필요한 역할은 빼고
            guard !cheoeum, bakkwim, !hal else { return }
            let a = (gajok, haebong, haeseolsa, byeol, surye, tel, yoil, si, kkeut)
            Task {
                let m = await g.jeojang(gajok: a.0, haebong: a.1, haeseolsa: a.2, byeol: a.3, surye: a.4, tel: a.5, yoil: a.6, si: a.7, kkeut: a.8)
                await MainActor.run { SoriEngine.shared.mal(m.isEmpty ? "보아드림 받기에서 바꾸신 것을 저장했습니다." : m.joined(separator: " ")) }
            }
        }
    }

    private func chek(_ t: String, _ b: Binding<Bool>) -> some View {
        Toggle(isOn: b) { Text(t).font(.title3.weight(.semibold)) }.padding(.horizontal, 4).frame(minHeight: 56)
    }

    private func sigak(_ b: Binding<Int>) -> Binding<Date> {
        let c = Calendar.current
        return Binding(get: { c.startOfDay(for: Date()).addingTimeInterval(Double(b.wrappedValue) * 60) },
                       set: { b.wrappedValue = c.component(.hour, from: $0) * 60 + c.component(.minute, from: $0) })
    }

    private func bulreogi() {
        gajok = g.yGajok; haebong = g.yHaebong; haeseolsa = g.yHaeseolsa; byeol = g.byeol; yoil = g.yoil; si = g.si; kkeut = g.kkeut
        if gajokIreum.isEmpty { gajokIreum = g.gajokIreum }
        bulreotda = true
    }

    private func allyeo(_ t: String) {
        allim = t
        allimChojeom = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { allimChojeom = true }
    }

    private func il(_ m: String, _ f: @escaping () async -> Void) {
        hal = true
        Task { await f(); await MainActor.run { hal = false; allyeo(g.seobeoSwim ? "협회 서버가 쉬고 있어 아직 전하지 못했습니다. 앱을 다시 여시면 새로 전합니다." : m) } }
    }

    private func jeojang() {
        if bongsa && !yoil.contains(true) { allyeo("받으실 요일을 하나 이상 체크해 주십시오."); return }
        hal = true
        allyeo("잠시만요, 저장하고 있습니다.")
        Task {
            let m = await g.jeojang(gajok: gajok, haebong: haebong, haeseolsa: haeseolsa, byeol: byeol, surye: surye, tel: tel, yoil: yoil, si: si, kkeut: kkeut)
            await MainActor.run {
                hal = false
                if m.isEmpty {
                    bulreogi(); allyeo("저장했습니다. " + jigeumMal)
                    if cheoeum { SoriEngine.shared.mal("저장했습니다. " + jigeumMal); machim() }
                } else { allyeo(m.joined(separator: " ") + (g.yGajok && gajok ? " 가족·지인 받기는 저장했습니다." : "")) }
            }
        }
    }

    private func gajokDeungrok() {
        hal = true
        allyeo("잠시만요, 등록하고 있습니다.")
        Task {
            let t = await g.gajokDeungrok(beonho: beonho, ireum: gajokIreum)
            await MainActor.run {
                hal = false
                if let t = t { allyeo(t) } else {
                    gajok = true
                    if beonho.filter({ $0.isNumber }).count == 4 { allyeo("길손님께 청했습니다. 길손님이 길눈에서 예를 누르시면 연결되고, 알려 드리겠습니다."); return }
                    allyeo("등록되었습니다. " + (g.gajok.last ?? "길눈") + " 님이 화상통화를 요청하시면 이 폰이 전화처럼 울립니다.")
                }
            }
        }
    }
}
