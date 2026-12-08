// AI 안경 시험 아이폰 — 도움말 (0.1.0판, 빌드 261208-AG1, 새방클)
// 이사장님 원칙: 새 기능을 넣을 때마다 도움말(찾기)도 함께. 찾을 말을 넣으면 그 말이 든 항목만 나옴.
import SwiftUI

struct DoumalHang: Identifiable {
let id = UUID()
let jemok: String
let bon: String
}

enum DoumalNaeyong {
static let hang: [DoumalHang] = [
DoumalHang(jemok: "이 앱은", bon: "현장영상해설 원칙으로 AI 안경 해설을 시험하는 앱입니다. 일반에 공개하지 않는 시험용입니다. 지금은 폰 카메라로 시험하고, 나중에 AI 안경이 들어오면 카메라 자리만 안경으로 바뀝니다. 해설은 서버를 거쳐 오고, 「바로 알림」은 서버 없이 폰 안에서 곧바로 됩니다."),
DoumalHang(jemok: "시험 비밀번호", bon: "처음 열 때 한 번만 시험 비밀번호(숫자 4자리)를 넣습니다. 웹 시험 화면과 같은 비밀번호입니다. 4자리를 다 넣으면 저절로 들어갑니다. 폰이 기억해서 다음부터는 바로 열립니다."),
DoumalHang(jemok: "찍고 해설 받기", bon: "단추를 누르면 카메라에 비친 장면을 찍어 보냅니다. 셔터 소리 대신 작은 잔 부딪는 소리 「땡」이 납니다. 해설이 오면 띠링 소리가 나고 해설을 읽습니다. 지금은 클이 해설을 쓰므로 1~2분쯤 걸립니다. 해설이 올 때까지 3초마다 확인하고, 20분이 지나면 기다리기를 멈춥니다."),
DoumalHang(jemok: "걸으며 저절로 찍기", bon: "단추를 한 번 누르면 30초마다 저절로 찍어 보냅니다. 지금 상황도 「걸어가는 중」으로 바뀝니다. 다시 누르면 멈춥니다. 폰을 가슴 높이에 들고 카메라가 앞을 향하게 하십시오. 켜 둔 동안은 화면이 저절로 꺼지지 않습니다. 해설이 오기까지 시간이 걸리므로 건널목이나 계단처럼 안전이 걸린 판단에는 쓰지 마십시오."),
DoumalHang(jemok: "말로 찍기", bon: "단추를 한 번 누르면 폰이 말을 듣습니다. 알아듣는 말은 여섯 가지입니다. 「찍어」는 한 장 찍어 보내기, 「찍기 시작」은 걸으며 저절로 찍기 켜기, 「찍기 그만」은 저절로 찍기 멈추기, 「다음」 또는 「자세히」는 방금 받은 사진을 더 자세히 해설해 달라고 보내기, 「다시 들려줘」는 해설 다시 읽기, 「음성 끝」은 말로 찍기 끄기입니다. 띄어 말해도 붙여 말해도 됩니다. 폰이 안내나 해설을 읽는 동안에는 듣지 않습니다. 처음 켤 때 마이크와 음성 인식 허락을 묻습니다."),
DoumalHang(jemok: "다음 (더 자세히 듣기)", bon: "해설을 들은 뒤 「다음」 또는 「자세히」라고 말하면, 방금 받은 사진으로 「더 자세히 해설해 주세요」를 보냅니다. 「같은 사진으로 이어 묻기」를 누른 것과 같습니다."),
DoumalHang(jemok: "글자 바로 읽기", bon: "켜 두면 카메라에 글자가 비칠 때 서버에 가지 않고 폰 안에서 곧바로 읽습니다. 사용료가 들지 않습니다. 한국어와 영어를 읽습니다. 같은 글은 20초 안에 되풀이하지 않습니다. 해설을 읽는 중에는 끼어들지 않습니다."),
DoumalHang(jemok: "사람 알림", bon: "켜 두면 앞에 사람이 나타날 때 서버 없이 곧바로 「사람, 12시 가까이」처럼 시계 방향과 거리로 알립니다. 여러 사람이면 몇 명인지와 가장 가까운 사람의 방향을 말합니다. 같은 모습이면 8초 안에 되풀이하지 않습니다. 해설을 읽는 중에도 끼어듭니다. 다른 물체 알림은 조사한 뒤 넣을 예정입니다."),
DoumalHang(jemok: "찍힐 때 소리", bon: "사진이 찍혀 보내질 때마다 작은 잔 부딪는 소리 「땡」이 납니다. 단추로 찍든, 저절로 찍든, 말로 찍든 같습니다. 웹 시험 화면과 같은 크기입니다."),
DoumalHang(jemok: "지금 상황", bon: "「멈춰 서서 듣기」와 「걸어가는 중」 가운데 고릅니다. 걸어가는 중이면 클이 짧게, 위험과 바로 앞 기준점부터 해설합니다."),
DoumalHang(jemok: "같은 사진으로 이어 묻기", bon: "물어볼 말 칸에 물어볼 것을 넣고 누르면, 방금 찍은 사진으로 묻습니다. 물어볼 말 칸은 받아쓰기로 말해도 됩니다."),
DoumalHang(jemok: "해설 다시 듣기와 말소리", bon: "「해설 다시 듣기」를 누르면 해설을 다시 읽습니다. 「해설이 오면 말소리로 읽기」를 켜 두면 해설이 올 때 말소리로 읽고, 끄면 보이스오버 초점이 해설로 갑니다."),
DoumalHang(jemok: "찍은 사진 보기", bon: "방금 보낸 사진을 엽니다. 함께 보는 현장영상해설사가 해설과 사진을 견주어 볼 수 있습니다. 「사진첩에 저장」으로 폰에 둘 수 있습니다."),
DoumalHang(jemok: "해설 고칠 점", bon: "해설에서 빠진 것, 틀린 것을 적어 보내면 그 사진 기록에 남습니다. 클이 다음 해설을 쓰기 전에 읽습니다."),
DoumalHang(jemok: "지난 시험 불러오기", bon: "지난 시험 30개를 불러옵니다. 시험마다 해설과 고칠 점이 나오고, 「이 사진 보기」와 「이 시험 다시 고르기」가 있습니다. 다시 고르면 이어 묻기와 고칠 점이 그 사진으로 갑니다."),
DoumalHang(jemok: "카메라·마이크가 꺼져 있을 때", bon: "허락이 꺼져 있으면 「설정 열기」 단추가 나옵니다. 누르면 이 앱의 설정이 열립니다. 카메라, 마이크, 음성 인식을 켜 주십시오."),
DoumalHang(jemok: "판 내력", bon: "0.1.0 (2026-12-08) 첫 판. 웹 시험 화면 1.3.4의 기능 모두와 바로 알림(글자 바로 읽기, 사람 알림)을 넣음."),
]
}

struct Doumal: View {
@Environment(\.dismiss) private var dismiss
@State private var chatgi = ""

private var boil: [DoumalHang] {
let c = chatgi.trimmingCharacters(in: .whitespaces)
if c.isEmpty { return DoumalNaeyong.hang }
return DoumalNaeyong.hang.filter { $0.jemok.contains(c) || $0.bon.contains(c) }
}

var body: some View {
ScrollView {
VStack(alignment: .leading, spacing: 14) {
Danchu("도움말 닫기", norang: true) { dismiss() }
TextField("찾을 말", text: $chatgi)
.font(.title3).padding(12)
.background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
.foregroundStyle(Saek.geom)
.accessibilityLabel("도움말에서 찾을 말")
if boil.isEmpty {
Text("찾는 말이 든 항목이 없습니다.").foregroundStyle(Saek.norang)
}
ForEach(boil) { h in
VStack(alignment: .leading, spacing: 6) {
Text(h.jemok).font(.title3.weight(.bold)).foregroundStyle(Saek.norang)
.accessibilityAddTraits(.isHeader)
Text(h.bon).font(.body).foregroundStyle(.white)
}
}
}
.padding(16)
}
.background(Saek.bada.ignoresSafeArea())
}
}
