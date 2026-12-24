// 멈춤 지킴이 — 길눈 2.515.0 빌드 10 (대클, 이사장님 승인 2026-12-24 9시 31분 「문제 조사 기능과 1번을 포함한 버전을 먼저 만들어 올리도록하자」)
// 12-24 새벽 아이폰 12에서 길눈이 켜지자마자 화면이 멈춰 아이폰이 닫은 일(0x8BADF00D)이 다섯 번 — 멈춘 동안은 기록을 보낼 수 없어 자리를 몰랐음.
// 화면 줄(메인)이 2.5초 넘게 대답이 없으면, 멈추지 않은 다른 줄에서 곧바로 서버(applog)에 「무엇을 하다 멈췄는지」를 보냄:
//   - 화면 줄이 마지막으로 들어간 곳 스무 개(발자국, 시각 붙임) — 소리 세션·말 듣기·방송·카메라·안경 준비처럼 기다릴 수 있는 곳에 발자국을 둠
//   - 바로 앞 기록 이름 열다섯 개, 앱이 앞에 있었는지
// 화면 줄이 다시 대답하면 얼마나 멈췄는지도 보냄. 자리·말·사진은 담지 않음.
import Foundation
import UIKit
import os

final class MeomchumJikim {
    static let shared = MeomchumJikim()

    private let jul = DispatchQueue(label: "gilnun.meomchum", qos: .userInitiated)
    private var sigye: DispatchSourceTimer?
    private var lock = os_unfair_lock()
    private var majimakDap = Date()      // lock
    private var jagukJul: [String] = []     // lock — 화면 줄 발자국
    private var meomchumSijak: Date?     // jul 에서만
    private var bonaen = false           // jul 에서만
    private var apIda = true             // lock
    private let url = URL(string: "https://lvd.ada.or.kr/jeom/applog.php")!

    /// 발자국 남기기 — 아무 줄에서나, 아주 가벼움
    static func jaguk(_ s: String) {
        let f = MeomchumJikim.shared
        let t = MeomchumJikim.sigan.string(from: Date())
        let main = Thread.isMainThread ? "" : "(딴줄)"
        os_unfair_lock_lock(&f.lock)
        f.jagukJul.append(t + " " + s + main)
        if f.jagukJul.count > 20 { f.jagukJul.removeFirst(f.jagukJul.count - 20) }
        os_unfair_lock_unlock(&f.lock)
    }

    private static let sigan: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "HH:mm:ss.SSS"; return f
    }()

    func sijak() {
        guard sigye == nil else { return }
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in self?.apDwi(false) }
        nc.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in self?.apDwi(true) }
        let t = DispatchSource.makeTimerSource(queue: jul)
        t.schedule(deadline: .now() + 1, repeating: 0.5)
        t.setEventHandler { [weak self] in self?.salpigi() }
        t.resume()
        sigye = t
        MeomchumJikim.jaguk("지킴이 시작")
    }

    private func apDwi(_ ap: Bool) {
        os_unfair_lock_lock(&lock); apIda = ap; majimakDap = Date(); os_unfair_lock_unlock(&lock)
    }

    /// jul 에서 0.5초마다 — 화면 줄에 「살았니」를 보내고, 마지막 대답이 2.5초 넘게 없으면 알림
    private func salpigi() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            os_unfair_lock_lock(&self.lock); self.majimakDap = Date(); os_unfair_lock_unlock(&self.lock)
        }
        os_unfair_lock_lock(&lock)
        let dap = majimakDap, jg = jagukJul, ap = apIda
        os_unfair_lock_unlock(&lock)
        let gan = Date().timeIntervalSince(dap)
        // 1분 넘게 비었으면 아이폰이 앱을 재웠다 깨운 것 — 멈춤으로 치지 않음
        if gan > 60 { os_unfair_lock_lock(&lock); majimakDap = Date(); os_unfair_lock_unlock(&lock); meomchumSijak = nil; bonaen = false; return }
        if gan > 2.5 {
            if meomchumSijak == nil { meomchumSijak = dap }
            if !bonaen {
                bonaen = true
                bonaegi(["e": "meomchum_jikim", "jong": "meomchum", "cho": (gan * 10).rounded() / 10, "ap": ap, "jaguk": jg, "choegeun": Girok.shared.choegeun()])
            }
        } else if let s = meomchumSijak {
            let gil = Date().timeIntervalSince(s)
            meomchumSijak = nil
            if bonaen { bonaegi(["e": "meomchum_jikim", "jong": "pulrim", "cho": (gil * 10).rounded() / 10, "ap": ap]) }
            bonaen = false
        }
    }

    /// 화면 줄과 상관없이 곧바로 보냄(기록 부품이 화면 줄을 기다리지 않게 따로)
    private func bonaegi(_ row: [String: Any]) {
        var r0 = row; r0["t"] = Date().timeIntervalSince1970
        let jabong = (Bundle.main.bundleIdentifier ?? "").contains("jabong")
        let ireum = jabong ? "jabong-app " + ((Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "")
                           : "gilnun-app " + Pan.pan + "(" + Pan.bild + ")"
        let body: [String: Any] = ["dev": Girok.shared.dev, "app": ireum, "ios": Girok.shared.ios, "ev": [r0]]
        guard JSONSerialization.isValidJSONObject(body), let data = try? JSONSerialization.data(withJSONObject: body) else { return }
        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = data
        r.timeoutInterval = 15
        URLSession.shared.dataTask(with: r).resume()
    }

    /// 아이폰 멈춤·고장 기록(MetricKit)의 콜스택을 자르지 않고 줄여 적음 — 줄마다 가장 많이 머문 길을 끝까지(바이너리 이름+자리)
    static func seutaekJulim(_ data: Data) -> [String: Any] {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sts = o["callStacks"] as? [[String: Any]] else { return [:] }
        var jul: [String] = []
        var binari: [String: String] = [:]
        func georeum(_ frames: [[String: Any]]?, _ gip: Int) -> [String] {
            guard gip < 200, let fs = frames, !fs.isEmpty else { return [] }
            let f = fs.max { (($0["sampleCount"] as? Int) ?? 0) < (($1["sampleCount"] as? Int) ?? 0) } ?? fs[0]
            let u = String(((f["binaryUUID"] as? String) ?? "?").prefix(8))
            if let n = f["binaryName"] as? String { binari[u] = n }
            let off = (f["offsetIntoBinaryTextSegment"] as? Int) ?? ((f["offsetIntoBinaryTextSegment"] as? NSNumber)?.intValue ?? 0)
            return ["\(binari[u] ?? u)+\(off)"] + georeum(f["subFrames"] as? [[String: Any]], gip + 1)
        }
        // 화면 줄(멈춤의 주인)을 먼저, 그다음 다른 줄은 맨 끝 다섯 칸만
        let juin = sts.firstIndex { ($0["threadAttributed"] as? Bool) == true } ?? 0
        if juin < sts.count { jul.append("주인: " + georeum(sts[juin]["callStackRootFrames"] as? [[String: Any]], 0).joined(separator: " > ")) }
        for (i, s) in sts.enumerated() where i != juin && i < 12 {
            let g = georeum(s["callStackRootFrames"] as? [[String: Any]], 0)
            jul.append("줄\(i): " + g.suffix(5).joined(separator: " > "))
        }
        var o2: [String: Any] = ["jul": jul]
        if !binari.isEmpty { o2["binari"] = binari }
        return o2
    }
}
