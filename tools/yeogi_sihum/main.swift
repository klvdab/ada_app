import Foundation
var teul = 0
func hwa(_ a: Bool, _ m: String) { if !a { teul += 1; print("틀림:", m) } }
let M: [(String, String)] = [("여기야","~"),("여기왔어","~"),("길눈아여기야","~"),("닿았어.","~"),("여기계단이야","계단"),("계단에닿았어","계단"),("여기계단끝이야","계단끝"),("지금횡단보도야","횡단보도"),("여기문이야","문"),("여기점자블록갈림이야","점자블록"),("엘리베이터앞에왔어","엘리베이터"),
  ("여기문닫았다","x"),("여기계단많다","x"),("여기계단입니다","계단"),("지금건널목이에요","횡단보도"),("여기계단시작이야","계단"),("여기가어디야","x"),("지금어디야","x"),("여기문제있어","x"),("여기는약수역이야","x"),("여기걸렸어","x"),("계단까지얼마나남았어","x"),("지금몇시야","x"),("여기계단아니야","x"),("엘리베이터탔어","x"),("계단이어디야","x"),("집으로가자","x"),("화장실찾아줘","x"),("다음에무엇이있어","x"),("여기승강장문이야","x"),("신문읽어줘","x"),("여기계단인가","x")]
for (z, b) in M { let m = YeogiYa.mal(z); let r = m == nil ? "x" : (m!.gal.isEmpty ? "~" : m!.gal + (m!.kkeut == true ? "끝" : "")); hwa(r == b, "\(z) → \(r), 바라는 것 \(b)") }
let G: [(String, String?)] = [("계단 시작","계단"),("계단 끝","계단"),("횡단보도 건너기 시작","횡단보도"),("점자블록 갈림","점자블록"),("점자블록 있음",nil),("3시 꺾임",nil),("승강장 문 3-2",nil),("문","문"),("엘리베이터 내림","엘리베이터"),("턱 올라감","턱"),("막다른 길",nil)]
for (n, b) in G { hwa(YeogiYa.gallae(n) == b, n) }
let P = [YeogiYa.Pyosi(i: 0, ireum: "계단 시작", s: 50), YeogiYa.Pyosi(i: 1, ireum: "계단 끝", s: 56), YeogiYa.Pyosi(i: 2, ireum: "문", s: 120)]
func H(_ j: Double, _ g: Double, _ z: String) -> [Int] { YeogiYa.hubo(P, jin: j, georeun: g, mal: YeogiYa.mal(z)!).map { $0.i } }
hwa(H(45, 45, "여기야") == [0], "하나"); hwa(H(52, 52, "여기야") == [0, 1], "둘이면 둘 다"); hwa(H(52, 52, "여기계단끝이야") == [1], "끝"); hwa(H(80, 80, "여기야") == [], "먼 것은 없음")
hwa(H(105, 105, "여기문이야") == [2], "15퍼센트 안"); hwa(H(90, 90, "여기문이야") == [], "너무 멂"); hwa(YeogiYa.beomwi(1000) == 25, "많아도 25"); hwa(YeogiYa.beomwi(1) == 8, "적어도 8")
hwa(YeogiYa.beonho("1번", 2) == 0 && YeogiYa.beonho("일반", 2) == 0 && YeogiYa.beonho("두번째요", 2) == 1 && YeogiYa.beonho("3번", 2) == nil && YeogiYa.beonho("12시", 2) == nil, "번호")
hwa(abs((YeogiYa.bangGochim([358, 2, 0], gb: 10) ?? 99) - 10) < 0.01, "북쪽 둘레"); hwa(abs((YeogiYa.bangGochim([170, 178, -178], gb: 180) ?? 99) - 3.333) < 0.01, "남쪽 둘레")
hwa(YeogiYa.bangGochim([90, 90, 90], gb: 0) == nil, "엉뚱한 쪽이면 두지 않음"); hwa(YeogiYa.bangGochim([0, 25, 0], gb: 0) == nil, "흔들리면 두지 않음")
print(teul == 0 ? "여기야 시험 모두 맞음" : "틀린 것 \(teul)"); exit(teul == 0 ? 0 : 1)
