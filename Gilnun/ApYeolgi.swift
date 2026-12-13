//  ApYeolgi.swift — 2.504.0 (261213-I109 대클, 이사장님 승인 「고칠 곳 7가지부터 해결해 보자」)
//  「AI 점자도서관 실행」, 「LVD 방송 열어」, 「카카오톡 켜 줘」 — 말로 다른 앱을 엶.
//  12-13 3시 5분 「AI 점자도서관 실행」을 못 알아들어 말벗으로 넘어간 일. 앱이 없으면 앱스토어의 그 앱 쪽을 엶(깔려 있으면 거기 「열기」).
//  화면이 잠겨 있으면 뒤에서는 다른 앱을 열 수 없어, 화면을 켜시는 즉시 엶.
import UIKit

struct ApMok {
    let ireum: String
    let mal: [String]
    let juso: String?     // 앱이 받는 주소(없으면 앱스토어로)
    let id: String        // 앱스토어 번호
    /// 「을」·「를」을 붙인 이름
    var eul: String {
        guard let c = ireum.unicodeScalars.last?.value, c >= 0xAC00, c <= 0xD7A3 else { return ireum + "을" }
        return ireum + ((c - 0xAC00) % 28 == 0 ? "를" : "을")
    }
}

enum ApYeolgi {
    static let mok: [ApMok] = [
        ApMok(ireum: "AI점자도서관", mal: ["점자도서관", "도서관앱"], juso: "adalib://", id: "6817574520"),
        ApMok(ireum: "LVD 방송", mal: ["lvd방송", "엘브이디방송", "엘브이디방송앱"], juso: "lvdbangsong://", id: "6823055907"),
        ApMok(ireum: "길눈 자봉", mal: ["자봉", "점지도그리기"], juso: nil, id: "6816458207"),
        ApMok(ireum: "LVD투어스튜디오", mal: ["투어스튜디오"], juso: nil, id: "6822564049"),
        ApMok(ireum: "카카오톡", mal: ["카카오톡", "카톡"], juso: "kakaotalk://", id: "362057947"),
        ApMok(ireum: "카카오맵", mal: ["카카오맵", "카카오지도"], juso: "kakaomap://", id: "304608425"),
        ApMok(ireum: "네이버 지도", mal: ["네이버지도", "네이버맵"], juso: "nmap://", id: "311867728"),
        ApMok(ireum: "유튜브", mal: ["유튜브", "youtube"], juso: "youtube://", id: "544007664"),
    ]
    static let yeolMal = ["실행", "열어", "열기", "열자", "켜", "들어가", "띄워", "시작"]

    /// 앱을 여는 말인가 — 앱 이름과 여는 말이 함께 있거나, 「도서관 앱」처럼 이름에 앱이 붙은 짧은 말
    static func chatgi(_ z0: String) -> ApMok? {
        let z = z0.lowercased()
        guard z.count <= 20, let m = mok.first(where: { a in a.mal.contains(where: { z.contains($0) }) }) else { return nil }
        if yeolMal.contains(where: { z.contains($0) }) { return m }
        if z.hasSuffix("앱") && z.count <= 10 { return m }
        return nil
    }

    private static var gwan: NSObjectProtocol?
    private static var ttae = Date.distantPast

    /// 열기 — 잠겨 있으면 참을 돌려줌(그때는 화면을 켜시면 엶)
    @discardableResult
    static func yeolgi(_ a: ApMok) -> Bool {
        if Date().timeIntervalSince(ttae) < 5 { return false }
        ttae = Date()
        let hagi = {
            let seutoeo = { UIApplication.shared.open(URL(string: "https://apps.apple.com/kr/app/id\(a.id)")!) { ok in Girok.shared.namgi("ap_yeolgi", ["ap": a.ireum, "gil": "seutoeo", "ok": ok]) } }
            if let j = a.juso, let u = URL(string: j) {
                UIApplication.shared.open(u) { ok in
                    if ok { Girok.shared.namgi("ap_yeolgi", ["ap": a.ireum, "gil": "juso", "ok": true]) } else { seutoeo() }
                }
            } else { seutoeo() }
        }
        if let g = gwan { NotificationCenter.default.removeObserver(g); gwan = nil }
        if UIApplication.shared.applicationState != .active {
            Girok.shared.namgi("ap_yeolgi_daegi", ["ap": a.ireum])
            gwan = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
                if let g = gwan { NotificationCenter.default.removeObserver(g); gwan = nil }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { hagi() }
            }
            return true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { hagi() }
        return false
    }
}
