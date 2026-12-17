// 아이폰 자봉 다음 판 (이사장님 결정 2026-12-01 「1」 동영상 담기를 이번 판에) — 역 안 걷는 내내 담은 동영상 올리기
// 안드로이드 JbYeongsang.kt 와 같음.
//   · 동영상은 폰 안(Documents/jb_yeongsang)에 두었다가 와이파이처럼 요금이 들지 않는 망일 때만 협회로 — 점지도는 따로 바로 올라감
//   · 4메가바이트씩 나누어 올림(협회 jeom/yeongsang_olligi.php) — 끊기면 다음에 그 조각부터, 다 올라가면 폰에서 지움
import Foundation
import Network

final class JabongYeongsang {
    static let shared = JabongYeongsang()
    private let JURI = "https://lvd.ada.or.kr/jeom/yeongsang_olligi.php"
    private let JOGAK = 4 * 1024 * 1024
    private let mon = NWPathMonitor()
    private var wifi = false
    private var olliJung = false
    private let q = DispatchQueue(label: "kr.or.ada.jabong.yeongsang")

    private init() {
        mon.pathUpdateHandler = { [weak self] p in
            guard let self = self else { return }
            self.wifi = p.status == .satisfied && !p.isExpensive && !p.isConstrained
            if self.wifi { self.olligi() }
        }
        mon.start(queue: q)
    }

    private var mok: [[String: Any]] {
        get { (UserDefaults.standard.array(forKey: "jb.yeongsangDaegi") as? [[String: Any]]) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: "jb.yeongsangDaegi") }
    }
    var nameunSu: Int { mok.count }

    func daegiNeoki(_ f: URL, _ id: String) {
        var m = mok
        m.append(["pail": f.lastPathComponent, "id": id, "jogak": 0])
        mok = m
        olligi()
    }

    /// 와이파이일 때 차례대로 올림 — 앱을 열 때·걷기를 마칠 때·와이파이에 이어질 때
    func olligi() {
        q.async {
            guard !self.olliJung, self.wifi, !self.mok.isEmpty else { return }
            self.olliJung = true
            Task { await self.chaRye(); self.q.async { self.olliJung = false } }
        }
    }

    private func chaRye() async {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("jb_yeongsang", isDirectory: true)
        while wifi, var o = mok.first {
            let f = d.appendingPathComponent((o["pail"] as? String) ?? "")
            guard let h = try? FileHandle(forReadingFrom: f), let kugi = (try? FileManager.default.attributesOfItem(atPath: f.path)[.size] as? Int) ?? nil else {
                var m = mok; if !m.isEmpty { m.removeFirst() }; mok = m; continue
            }
            let modu = (kugi + JOGAK - 1) / JOGAK
            var k = (o["jogak"] as? Int) ?? 0
            var ok = true
            while k < modu {
                try? h.seek(toOffset: UInt64(k * JOGAK))
                let buf = h.readData(ofLength: min(JOGAK, kugi - k * JOGAK))
                let d0 = await jogak((o["id"] as? String) ?? "", f.lastPathComponent, k, modu, buf)
                if d0 == 2, k > 0 { k = 0; o["jogak"] = 0; var m = mok; if !m.isEmpty { m[0] = o }; mok = m; Girok.shared.namgi("jb_yeongsang_cheoeum", [:]); continue }   // 2.505.0 협회가 앞 조각을 갖고 있지 않으면 처음부터
                if d0 != 1 { ok = false; break }
                k += 1
                o["jogak"] = k; var m = mok; if !m.isEmpty { m[0] = o }; mok = m
            }
            try? h.close()
            if !ok { break }
            Girok.shared.namgi("jb_yeongsang_olim", ["id": (o["id"] as? String) ?? "", "kugi": kugi / 1024 / 1024])
            try? FileManager.default.removeItem(at: f)
            var m = mok; if !m.isEmpty { m.removeFirst() }; mok = m
        }
    }

    private func jogak(_ id: String, _ ireum: String, _ k: Int, _ modu: Int, _ buf: Data) async -> Int {   // 1 됨, 2 처음부터 다시, 0 안 됨
        var c = URLComponents(string: JURI)
        c?.queryItems = [URLQueryItem(name: "id", value: id), URLQueryItem(name: "pail", value: ireum), URLQueryItem(name: "k", value: String(k)), URLQueryItem(name: "modu", value: String(modu))]
        guard let u = c?.url else { return 0 }
        var r = URLRequest(url: u); r.httpMethod = "POST"; r.timeoutInterval = 120
        r.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        guard let (dt, rs) = try? await URLSession.shared.upload(for: r, from: buf), (rs as? HTTPURLResponse)?.statusCode == 200 else { return 0 }
        let t = String(data: dt, encoding: .utf8) ?? ""
        return t.contains("\"ok\":true") ? 1 : (t.contains("\"cheoeum\":true") ? 2 : 0)
    }
}
