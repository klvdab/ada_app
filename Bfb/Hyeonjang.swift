// LVD 방송 아이폰(듣는 앱) — 행사장 와이파이 저절로 붙기와 현장 찾기 (2.0.0판, 빌드 261015-LI1, 방송클, 이사장님 승인 「1」)
// 1. 처음 한 번 허락을 받아 행사장 와이파이(현장영상해설방송, 비밀번호 없음)를 아이폰에 등록합니다(joinOnce = false).
//    그 뒤로는 행사장 범위 안에 들기만 하면 아이폰이 저절로 붙습니다.
// 2. 붙어 있으면 현장 방송(192.168.8.2:7880)이 답합니다. 앱을 열면 곧바로 들려 드립니다.
//    아이폰은 앱이 닫혀 있을 때 「와이파이에 붙었다」를 앱에 알려 주지 않으므로, 앱을 여는 것까지는 이용자가 합니다.
// 2.4.0 (261023-LI5, 새방클, 이사장님 지시 2026-10-23 「서둘러야 해」) 아이피타임 방식 BYOD 방송도 찾아 들음 —
//   아이피타임 방식에서는 보내는 폰(LVD 송출)이 방송 서버라 자리가 공유기가 나눠 주는 대로 매번 달라짐.
//   지금까지는 플린트 2 자리(192.168.8.2:7880)만 찾아 아이피타임 방식 방송을 찾지 못했음(10월 22일 시험, 듣는 분 0명).
//   이제 ①지금 자리 ②기억한 자리 ③플린트 2 자리 ④지금 붙은 와이파이 안에서 8080번 문을 연 LVD 송출 폰을 차례로 찾음(④는 30초에 한 번).
import Foundation
import UIKit
import NetworkExtension
import Network
import Darwin

enum Hyeonjang {
    static let SSID = "현장영상해설방송"
    static let IP = "192.168.8.2"
    static let WEB = 7880
    static let SONGCHUL_MUN = 8080             // 2.4.0 아이피타임 방식 — LVD 송출 폰이 여는 문
    /// 2.4.0 지금 듣는 방송 자리 — 「http://주소:문」
    static var jari = "http://\(IP):\(WEB)"
    private static var chatgiTtae = Date.distantPast
    static var jeomgeom = false   // 2.10.0 점검 듣기(직원용)
    static var stream: URL? { URL(string: jari + "/stream" + (jeomgeom ? "?gal=0" : (Deut.gal > 1 ? "?gal=\(Deut.gal)" : ""))) }
    static var opus: URL? { URL(string: jari + "/opus") }   // 2.7.0 (261026-LI10) 오푸스(시험) — 송출이 켜 두었을 때만 있음

    static var deungrokDoem: Bool {
        get { UserDefaults.standard.bool(forKey: "wifi_deungrok") }
        set { UserDefaults.standard.set(newValue, forKey: "wifi_deungrok") }
    }

    /// 2.5.0 (261024-LI7, 이사장님 지시 2026-10-23 「직원이 헷갈려 한다」) 방송 와이파이 이름 목록 —
    /// 「현장영상해설방송」(플린트 2)에 협회 판 정보(pan.json bangsong_wifi)의 이름들(아이피타임 등)을 더함
    static var wifiMokrok: [String] {
        let l = (UserDefaults.standard.stringArray(forKey: "bangsong_wifi") ?? []).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty && $0.count <= 32 }
        var o = [SSID]
        for x in l where !o.contains(x) { o.append(x) }
        return o
    }
    static func wifiMokrokDugi(_ l: [String]) {
        let sae = l.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty && $0.count <= 32 }
        if sae == (UserDefaults.standard.stringArray(forKey: "bangsong_wifi") ?? []) { return }
        UserDefaults.standard.set(sae, forKey: "bangsong_wifi")
    }

    /// 2.5.0 행사장에서 방송을 못 찾았을 때 — 방송 와이파이 이름들에 차례로 붙어 봄(아이폰이 「연결하시겠습니까」를 물으면 연결 한 번).
    /// 하나라도 붙으면 true. 범위 안에 없는 이름은 아이폰이 실패로 돌려줌
    static func wifiBuchigi(_ kkeut: @escaping (Bool) -> Void) {
        let l = wifiMokrok
        func hana(_ i: Int) {
            if i >= l.count { DispatchQueue.main.async { kkeut(false) }; return }
            let c = NEHotspotConfiguration(ssid: l[i])
            c.joinOnce = false
            NEHotspotConfigurationManager.shared.apply(c) { e in
                if let e = e as NSError?, !(e.domain == NEHotspotConfigurationErrorDomain && e.code == NEHotspotConfigurationError.alreadyAssociated.rawValue) {
                    hana(i + 1)
                } else {
                    deungrokDoem = true
                    DispatchQueue.main.async { kkeut(true) }
                }
            }
        }
        hana(0)
    }

    /// 2.6.0 (261025-LI8, 새방클, 이사장님 승인 2026-10-25 「큐알이나 엔에프시로도 한 번에」) 한 번에 듣기 —
    /// 송출 앱이 만든 큐알·태그(lvdbangsong://deut?w=와이파이이름&p=비밀번호)로 앱이 열리면, 그 와이파이에 붙고(아이폰이 연결할지 한 번 물음) 곧바로 듣기.
    /// 인터넷 없는 와이파이도 됨. 붙지 못해도 듣기는 켜 두어, 손으로 붙이면 저절로 들림
    static func hanbeon(_ u: URL) {
        guard u.scheme == "lvdbangsong" else { return }
        let q = URLComponents(url: u, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let w = (q.first(where: { $0.name == "w" })?.value ?? "").trimmingCharacters(in: .whitespaces)
        let p = q.first(where: { $0.name == "p" })?.value ?? ""
        BfbGirok.shared.namgi("hanbeon", ["w": w])
        // 2.8.0 (261028-LI11) 번호 카드 큐알·태그에 입장 번호(n)와 구역(g)이 실려 오면 그 번호로 정함
        if let bn = Chucheom.dadeum(q.first(where: { $0.name == "n" })?.value ?? ""), !bn.isEmpty { Chucheom.dugi(bn, q.first(where: { $0.name == "g" })?.value ?? "") }
        func deutgi(_ m: String) {
            DispatchQueue.main.async {
                UIAccessibility.post(notification: .announcement, argument: m)
                if !Deut.shared.kyeojim { Deut.shared.kyeogi() }
            }
        }
        guard !w.isEmpty, w.count <= 32 else { deutgi("현장영상해설을 찾아 들려 드립니다."); return }
        let c = p.isEmpty ? NEHotspotConfiguration(ssid: w) : NEHotspotConfiguration(ssid: w, passphrase: p, isWEP: false)
        c.joinOnce = false
        NEHotspotConfigurationManager.shared.apply(c) { e in
            if let e = e as NSError?, !(e.domain == NEHotspotConfigurationErrorDomain && e.code == NEHotspotConfigurationError.alreadyAssociated.rawValue) {
                deutgi("\(w) 와이파이에 붙지 못했습니다. 첫 화면의 현장영상해설 방송 연결을 누르시면 다시 붙어 봅니다. 그동안 인터넷으로 들을 수 있는 방송을 찾습니다.")   // 2.16.1 설정 앱으로 보내지 않음
            } else {
                deutgi("\(w) 와이파이에 붙었습니다. 현장영상해설을 찾아 들려 드립니다.")
            }
        }
    }

    /// 2.16.1 (261203-LI29, 새방클, 이사장님 지시 261203 「한 번 누르면 와이파이 잡고 방송 연결」) 「현장영상해설 방송 연결」 단추 —
    /// 이미 행사장 와이파이(플 주소대)면 곧바로 true. 아니면 아이폰이 「연결하시겠습니까」를 한 번 묻고, 붙으면 주소를 받을 때까지(8초까지) 기다려 true.
    /// 설정 앱으로 보내지 않음. 붙지 못하면 false(그때는 인터넷으로 들을 방송을 찾음)
    /// 2.17.0 지금 행사장 와이파이(플 주소대)에 붙어 있는가 — 근처 저절로 연결도 씀
    static func peulInna() -> Bool { guard let a = MangWae.wifiJuso() else { return false }; return ["192.168.8.", "192.168.9.", "192.168.10.", "192.168.11."].contains { a.hasPrefix($0) } }

    static func yeongyeol(_ kkeut: @escaping (Bool) -> Void) {
        func peul() -> Bool { peulInna() }
        if peul() { kkeut(true); return }
        let c = NEHotspotConfiguration(ssid: SSID)
        c.joinOnce = false
        NEHotspotConfigurationManager.shared.apply(c) { e in
            let ne = e as NSError?
            let ok = ne == nil || (ne?.domain == NEHotspotConfigurationErrorDomain && ne?.code == NEHotspotConfigurationError.alreadyAssociated.rawValue)
            BfbGirok.shared.namgi("wifi_yeongyeol", ["ok": ok ? "1" : "0", "e": ne.map { "\($0.code)" } ?? ""])
            guard ok else { DispatchQueue.main.async { kkeut(false) }; return }
            if ne == nil { deungrokDoem = true }
            var n = 0
            func gidarim() {
                if peul() { kkeut(true); return }
                n += 1
                if n > 16 { kkeut(false); return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { gidarim() }
            }
            DispatchQueue.main.async { gidarim() }
        }
    }

    /// 행사장 와이파이 등록 — 아이폰이 「연결하시겠습니까」를 한 번 묻습니다. 결과 말을 돌려줌
    /// 2.11.0 (261105-LI14, 이사장님 승인) 실패해도 「등록했습니다」라 하던 것을 고침 — 아이폰에 실제로 등록되었는지 물어 보고 말함
    static func deungrok(_ kkeut: @escaping (String) -> Void) {
        let c = NEHotspotConfiguration(ssid: SSID)
        c.joinOnce = false
        NEHotspotConfigurationManager.shared.apply(c) { e in
            let ne = e as NSError?
            let geobu = ne?.domain == NEHotspotConfigurationErrorDomain && ne?.code == NEHotspotConfigurationError.userDenied.rawValue
            NEHotspotConfigurationManager.shared.getConfiguredSSIDs { l in
                DispatchQueue.main.async {
                    if l.contains(SSID) {
                        deungrokDoem = true
                        kkeut("행사장 와이파이를 등록했습니다. 행사장에 들어서면 아이폰이 저절로 붙습니다. 그때 LVD 방송을 열기만 하시면 됩니다.")
                    } else if geobu {
                        deungrokDoem = false
                        kkeut("등록하지 않았습니다. 더 보기의 행사장 와이파이 저절로 붙기 다시 하기로 언제든 다시 하실 수 있습니다.")
                    } else {
                        deungrokDoem = false
                        kkeut("행사장 와이파이를 등록하지 못했습니다. 행사장에서 첫 화면의 현장영상해설 방송 연결을 한 번 누르시면 붙습니다. 그 뒤로는 저절로 붙습니다." + (ne == nil ? "" : " 오류 번호 \(ne?.code ?? 0)."))
                    }
                }
            }
        }
    }

    private static func mutgiJari(_ base: String, _ gil: String, ttae: TimeInterval, _ kkeut: @escaping (Data?) -> Void) {
        guard let u = URL(string: base + gil) else { kkeut(nil); return }
        var r = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: ttae)
        r.allowsCellularAccess = false   // 행사장 와이파이로만
        URLSession.shared.dataTask(with: r) { d, res, _ in
            kkeut((res as? HTTPURLResponse)?.statusCode == 200 ? d : nil)
        }.resume()
    }

    /// 현장 방송에 묻기(짧게) — 지금 찾아 둔 자리로
    static func mutgi(_ gil: String, ttae: TimeInterval = 3, _ kkeut: @escaping (Data?) -> Void) {
        mutgiJari(jari, gil, ttae: ttae, kkeut)
    }

    private static func hyeonjangInga(_ d: Data?) -> String? {
        guard let d = d, let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              j["hyeonjang"] as? Bool == true else { return nil }
        return j["jemok"] as? String ?? ""
    }

    /// 2.4.0 와이파이(en0)의 사설 IPv4 주소
    private static func wifiJuso() -> String? {
        var ifa: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifa) == 0, let first = ifa else { return nil }
        defer { freeifaddrs(ifa) }
        var p: UnsafeMutablePointer<ifaddrs>? = first
        while let i = p {
            defer { p = i.pointee.ifa_next }
            let flags = Int32(i.pointee.ifa_flags)
            guard (flags & IFF_UP) != 0, (flags & IFF_LOOPBACK) == 0, String(cString: i.pointee.ifa_name) == "en0",
                  let sa = i.pointee.ifa_addr, sa.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(sa, socklen_t(sa.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) != 0 { continue }
            let ip = String(cString: host)
            let q = ip.split(separator: ".").compactMap { Int($0) }
            guard q.count == 4 else { continue }
            if q[0] == 10 || (q[0] == 192 && q[1] == 168) || (q[0] == 172 && (16...31).contains(q[1])) { return ip }
        }
        return nil
    }

    private static func chajeum(_ b: String) {
        jari = b
        UserDefaults.standard.set(b, forKey: "hyeonjang_jari")
    }

    /// 행사장인가 — 현장 방송이 답하면 행사 이름(없으면 빈 글), 아니면 nil
    /// 2.4.0 지금 자리 → 기억한 자리 → 플린트 2 자리 → 와이파이 안 8080번 문(30초에 한 번) 차례로 찾음
    static func salpigi(_ kkeut: @escaping (String?) -> Void) {
        var hubo: [String] = [jari]
        if let g = UserDefaults.standard.string(forKey: "hyeonjang_jari"), !g.isEmpty, !hubo.contains(g) { hubo.append(g) }
        let flint = "http://\(IP):\(WEB)"
        if !hubo.contains(flint) { hubo.append(flint) }
        func charye(_ i: Int) {
            if i >= hubo.count { wifiChatgi(kkeut); return }
            mutgiJari(hubo[i], "/status", ttae: 3) { d in
                if let jm = hyeonjangInga(d) { chajeum(hubo[i]); DispatchQueue.main.async { kkeut(jm) } }
                else { charye(i + 1) }
            }
        }
        charye(0)
    }

    private static func wifiChatgi(_ kkeut: @escaping (String?) -> Void) {
        guard Date().timeIntervalSince(chatgiTtae) > 30, let nae = wifiJuso() else { DispatchQueue.main.async { kkeut(nil) }; return }
        chatgiTtae = Date()
        let ap = String(nae[..<(nae.lastIndex(of: ".").map { nae.index(after: $0) } ?? nae.endIndex)])
        let g = DispatchGroup()
        let q = DispatchQueue(label: "lvd.hyeonjang.chatgi")
        var chajeun: (String, String)? = nil
        for i in 1...254 {
            let ip = ap + String(i)
            if ip == nae { continue }
            let b = "http://\(ip):\(SONGCHUL_MUN)"
            g.enter()
            mutgiJari(b, "/status", ttae: 3) { d in
                if let jm = hyeonjangInga(d) { q.sync { if chajeun == nil { chajeun = (b, jm) } } }
                g.leave()
            }
        }
        g.notify(queue: .main) {
            guard let r = chajeun else { kkeut(nil); return }
            chajeum(r.0)
            kkeut(r.1)
        }
    }

    /// 도움 요청 — 현장영상해설사 방송 앱에 바로 뜸
    static func yocheong(_ jongryu: String, _ kkeut: @escaping (Bool) -> Void) {
        mutgi("/yocheong?k=\(jongryu)&n=") { d in DispatchQueue.main.async { kkeut(d != nil) } }
    }
}
