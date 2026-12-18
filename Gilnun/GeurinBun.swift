// 길눈 2.509.0 (이사장님 12-18 21시) — 그려 주신 분 듣기(안드로이드 GeurinBun.kt 와 같음)
// 통합 점지도는 그려 주신 분 이름을 모두(geurinBun), 한 분이 그린 길은 그 이름을. 이름을 밝히지 않으신 분은 「이름 없이 그려 주신 분」
import SwiftUI

struct GeurinBunDanchu: View {
    let id: String
    @State private var mal = ""
    var body: some View {
        Button("그려 주신 분 듣기") {
            Task { @MainActor in
                let m = await GeurinBunDanchu.batgi(id); mal = m; SoriEngine.shared.mal(m)
            }
        }.buttonStyle(KeunDanchu())
        if !mal.isEmpty { Text(mal).font(.title3).fixedSize(horizontal: false, vertical: true) }
    }
    static func batgi(_ id: String) async -> String {
        guard let e = id.addingPercentEncoding(withAllowedCharacters: .alphanumerics), let u = URL(string: "https://lvd.ada.or.kr/jeom/jeom.php?a=get&id=\(e)"),
              let d = try? await URLSession.shared.data(from: u), let o = (try? JSONSerialization.jsonObject(with: d.0)) as? [String: Any], (o["ok"] as? Bool) == true else { return "그려 주신 분을 알아보지 못했습니다. 통신을 확인해 주십시오." }
        let beon = ((o["tonghap"] as? [String: Any])?["beon"] as? Int) ?? 1
        if let l = o["geurinBun"] as? [String], !l.isEmpty { return "\(beon)번 그린 것을 종합한 통합 점지도입니다. 그려 주신 분은 " + l.joined(separator: ", ") + "입니다. 고맙습니다." }
        let w = ((o["who"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
        return w.isEmpty ? "이름 없이 그려 주신 길입니다. 고맙습니다." : "그려 주신 분은 \(w)입니다. 고맙습니다."
    }
}
