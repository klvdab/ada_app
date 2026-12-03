// 2.8.0 덧붙임(빌드 261028-LI11, 새방클, 이사장님 승인 2026-10-28 「1」) 이름 추첨 — 당첨자 이름을 듣는 분 모두에게 한 번, 내가 당첨이면 이름도 함께.
// LVD 방송 아이폰(듣는 앱) — 입장 번호와 행운권 추첨 당첨 알림 (2.8.0판, 빌드 261028-LI11, 새방클, 이사장님 승인 2026-10-28 「1」)
// 안드로이드 LVD 방송 2.8.0(Chucheom.kt)과 같은 일. 노트북판 현장 해설방송 듣기 화면(deut.html)이 하던 일을 앱에도 넣음.
// 1. 입장 번호: 첫 화면 「내 입장 번호」에 넣거나, 큐알·태그(lvdbangsong://deut?…&n=12&g=가)로 받음. 폰에 기억.
// 2. 행사장(BYOD 방송)에서 듣는 동안 30초마다 그 번호를 방송 서버에 알림(/beonho?n=&g=&i=) — 피디 화면 「참석과 추첨」의 「지금 듣는 번호」에 잡힘.
// 3. 3초마다 /status 의 당첨 번호(dang)와 추첨 차례(dseq)를 봄. 새 추첨이 내 번호면 진동 세 번 + 알림 소리 + 알림(허락했으면) + 말 한 번.
//    같은 추첨을 두 번 알리지 않게 행사장 자리와 차례를 기억함. 내 번호가 아니면 아무 말도 하지 않음.
import Foundation
import AudioToolbox
import UserNotifications
import UIKit

enum Chucheom {
    private static let D = UserDefaults.standard
    // 2.16.1 (261203-LI29, 새방클, 이사장님 지적 261203 「입장번호가 왜 5번으로 첫 화면에 박혀 있니」) 입장 번호는 받은 그날 그 행사에서만 —
    // 날이 바뀌면 저절로 지워 「없음」으로(11월 14일 경동시장에서 받은 5번이 계속 보이던 것)
    static var oneulKeot: Bool { (D.string(forKey: "ipjang_nal") ?? "") == oneul }
    static var beonho: String { oneulKeot ? (D.string(forKey: "ipjang_beonho") ?? "") : "" }
    static var guyeok: String { oneulKeot ? (D.string(forKey: "ipjang_guyeok") ?? "") : "" }

    /// 번호 다듬기 — 숫자 1~4자리가 아니면 nil, 빈 글이면 빈 글(지우기)
    static func dadeum(_ t: String) -> String? {
        var s = t.filter { !$0.isWhitespace }
        if s.hasSuffix("번") { s.removeLast() }
        if s.isEmpty { return "" }
        guard s.count <= 4, s.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        let x = String(s.drop(while: { $0 == "0" }))
        return x.isEmpty ? "0" : x
    }

    static func dugi(_ n: String, _ g: String = "", son: Bool = true) {
        // 자동 입장 번호 덧붙임 — 손으로(또는 번호 카드 큐알로) 넣은 번호는 그날은 자동 번호로 바꾸지 않음(지운 것도 그대로)
        D.set(son, forKey: "ipjang_son"); D.set(oneul, forKey: "ipjang_nal")
        D.set(n, forKey: "ipjang_beonho")
        D.set(n.isEmpty ? "" : String(g.trimmingCharacters(in: .whitespaces).prefix(10)), forKey: "ipjang_guyeok")
        bonaenTtae = .distantPast
        BfbGirok.shared.namgi("ipjang", ["issum": n.isEmpty ? "false" : "true"])   // 번호 자체는 남기지 않음
        if !n.isEmpty { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in } }
    }

    /// 2.11.2 (261109-LI16, 대클, 이사장님 승인 261109 「1」) 앱스토어 지침 5.3 — 추첨 주최는 협회, 애플은 후원자가 아니고 관계없음
    static let aeplMal = "행운권 추첨은 행사를 여는 곳과 사단법인 한국시각장애인현장영상해설협회가 진행합니다. 참여에 돈이 들지 않습니다. 애플(Apple)은 이 추첨의 후원자가 아니며 추첨과 아무 관계가 없습니다."

    static var danchuMal: String {
        let n = beonho, g = guyeok
        if n.isEmpty { return "내 입장 번호: 없음. 행사장에서 들으시면 저절로 매겨집니다" }
        return "내 입장 번호: " + (g.isEmpty ? "" : g + " 구역 ") + n + "번. 누르면 바꿉니다"
    }

    static var jid: String {
        if let j = D.string(forKey: "jid"), j.count >= 8 { return j }
        let a = Array("0123456789abcdefghijklmnopqrstuvwxyz")
        let j = String((0..<16).map { _ in a[Int.random(in: 0..<a.count)] })
        D.set(j, forKey: "jid")
        return j
    }

    private static var bonaenTtae = Date.distantPast
    private static var bonTtae = Date.distantPast
    private static var mutneunJung = false

    private static var bonJari = ""
    private static var jadongTtae = Date.distantPast
    private static var jadongJung = false
    private static var oneul: String { let f = DateFormatter(); f.dateFormat = "yyyyMMdd"; f.locale = Locale(identifier: "ko_KR"); return f.string(from: Date()) }

    /// 자동 입장 번호(2.8.0 덧붙임, 이사장님 승인 2026-10-28 「모두 승인」) — 시각장애인은 종이 번호를 읽을 수 없으므로 방송이 번호를 매겨 줌.
    /// 이 행사장(자리)에서 오늘 처음이면 /beonho_batgi 로 번호를 받아 기억하고 한 번 말함. 손으로 넣은 번호가 오늘 것이면 그대로 씀
    private static func jadongBeonho() {
        let ki = Hyeonjang.jari + "|" + oneul
        if D.string(forKey: "ipjang_ki") == ki { return }
        if D.bool(forKey: "ipjang_son") && D.string(forKey: "ipjang_nal") == oneul { D.set(ki, forKey: "ipjang_ki"); return }
        guard !jadongJung, Date().timeIntervalSince(jadongTtae) >= 60 else { return }
        jadongTtae = Date(); jadongJung = true
        Hyeonjang.mutgi("/beonho_batgi?i=" + jid, ttae: 2.5) { d in
            DispatchQueue.main.async {
                jadongJung = false
                guard let d = d, let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], j["ok"] as? Bool == true,
                      let n = dadeum((j["n"] as? String) ?? ""), !n.isEmpty else { return }
                D.set(n, forKey: "ipjang_beonho"); D.set("", forKey: "ipjang_guyeok"); D.set(false, forKey: "ipjang_son")
                D.set(oneul, forKey: "ipjang_nal"); D.set(ki, forKey: "ipjang_ki")
                bonaenTtae = Date()
                BfbGirok.shared.namgi("ipjang", ["jadong": "1"])
                NotificationCenter.default.post(name: .init("lvdBeonhoBakkwim"), object: nil)
                Deut.shared.dangcheomMal("이 행사의 입장 번호는 " + n + "번입니다. 행운권 추첨에 당첨되시면 폰이 울리고 알려 드립니다.")
            }
        }
    }
    /// 듣기가 행사장에 붙어 있는 동안 1초마다 부름 — 때가 된 일만 함.
    /// 2.8.0 덧붙임 이름 추첨 — 입장 번호가 없어도 당첨 보기는 하고, 당첨자 이름(dnm)이 오면 듣는 분 모두에게 한 번 알림
    static func salpigi() {
        jadongBeonho()
        let n = beonho
        let now = Date()
        if !n.isEmpty && now.timeIntervalSince(bonaenTtae) >= 30 {
            bonaenTtae = now
            let g = guyeok
            var gil = "/beonho?n=\(n)"
            if !g.isEmpty, let e = g.addingPercentEncoding(withAllowedCharacters: .alphanumerics) { gil += "&g=" + e }
            gil += "&i=" + jid
            Hyeonjang.mutgi(gil, ttae: 2.5) { d in if d == nil { DispatchQueue.main.async { bonaenTtae = Date().addingTimeInterval(-25) } } }
        }
        guard now.timeIntervalSince(bonTtae) >= 3, !mutneunJung else { return }
        bonTtae = now
        mutneunJung = true
        let jari = Hyeonjang.jari
        Hyeonjang.mutgi("/status", ttae: 2.5) { d in
            DispatchQueue.main.async {
                mutneunJung = false
                guard let d = d, let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return }
                let seq = (j["dseq"] as? Int) ?? Int("\(j["dseq"] ?? 0)") ?? 0
                let dang = (j["dang"] as? String) ?? ""
                let dnm = (j["dnm"] as? String) ?? ""
                guard seq > 0, !(dang.isEmpty && dnm.isEmpty) else { return }
                let ki = jari + "#" + String(seq) + "#" + dang + "#" + dnm
                let cheot = bonJari != jari   // 이 행사장에서 처음 본 상태 — 지난 추첨은 알리지 않음
                bonJari = jari
                if D.string(forKey: "dang_bon") == ki { return }
                D.set(ki, forKey: "dang_bon")
                let nae = beonho
                if !nae.isEmpty && dang == nae { allimHagi(dang, dnm) }
                else if !cheot && !dnm.isEmpty { Deut.shared.dangcheomMal("행운권 추첨 당첨: " + dnm + " 님입니다.") }
            }
        }
    }

    private static func allimHagi(_ n: String, _ nm: String = "") {
        let g = guyeok
        let mal = "축하합니다. " + (nm.isEmpty ? "" : nm + " 님, ") + (g.isEmpty ? "" : g + " 구역 ") + n + "번, 당첨되셨습니다. 진행요원이 찾아갑니다."
        BfbGirok.shared.namgi("dangcheom", ["ok": "1"])
        for k in 0..<3 {   // 길게 세 번
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(k) * 0.7) { AudioServicesPlayAlertSound(SystemSoundID(kSystemSoundID_Vibrate)) }
        }
        AudioServicesPlaySystemSound(1005)
        let c = UNMutableNotificationContent()
        c.title = "행운권 당첨"
        c.body = mal
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "lvd-dangcheom", content: c, trigger: nil)) { _ in }
        Deut.shared.dangcheomMal(mal)
    }
}
