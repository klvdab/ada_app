// 자봉 앱 점지도 그리기 — 속까지 앱 (2.3.0, 빌드 261001-13, 설계도 자봉앱_설계도_261001 진행 차례 3)
// ★2.3.0 (대표님 지시) 몸 센서 극대화 — MomSensor.swift 가 가속도·자이로·나침반 합성 방향·움직임 상태·만보기 빠르기를 1초에 50번 읽어
//   걸음마다 한 줄(gs)을 남기고, 1초 줄(pts)에도 합성 방향(hy)·가속도 걸음(st2)·돈 각도 누계(dg)·걸음 빠르기(cad)·상태(sa)를 붙임.
//   꺾임 여쭙기는 나침반 대신 자이로 각도로 가름. 기존 걸음(st, 아이폰 만보기)은 그대로 두어 두 걸음을 견줌(1미터 원칙 점검·연구용).
// 웹 jeom_rec.js 의 기록 모양(자리 t·st·h·lat·lon·acc, 표시 이름과 짝·칸수·거리)을 그대로 따라, 앞으로 올리기에서 웹과 한곳에 모입니다.
// 점지도의 바탕은 폰 걸음 센서, 방향은 폰 방향 센서, 위성은 거듦. 높이는 폰 기압계(상대 높이, ralt)로 재어 계단을 여쭙니다.
// 화면이 잠기거나 다른 앱을 써도 이어 갑니다(위치 바탕 실행). 1분마다, 표시를 남길 때마다, 앱이 뒤로 갈 때 저절로 저장합니다.
// 2.11.0 봉사자 요청(이사장님 승인) — 계단 여쭙기는 없앰. 꺾임 여쭙기는 기본 끔(펼치기 안에서 켬). 단추에 없는 말도 말로 표시,
//   그린 길 올리기(서버 점검 뒤 점지도 창고)와 지우기, 출발지·도착지 이름 직접 넣기, 안내 말소리 끄기를 그리기 화면에.
import SwiftUI
import AVFoundation
import CoreMotion
import Combine
import Foundation

// MARK: 기록 모양

struct GrJari: Codable {
    var t: Int
    var st: Int
    var h: Double?
    var lat: Double?
    var lon: Double?
    var acc: Double?
    var ralt: Double?
    var m: String?
    var cut: Int?
    // 2.3.0 몸 센서
    var hy: Double? = nil     // 합성 방향(자이로+나침반)
    var st2: Int? = nil       // 가속도로 센 걸음
    var dg: Double? = nil     // 시작부터 돈 각도 누계(자이로, 오른쪽 +)
    var cad: Double? = nil    // 만보기 걸음 빠르기(1초에 몇 걸음)
    var sa: String? = nil     // 움직임 상태
}

extension GrJari: Equatable {}

/// 2.41.0 (261129-I40) 말하며 걷기 중 단추에 없는 말 — 서버가 길 안내에 들려 드릴 말을 고름
struct GrMalgirok: Codable {
    var t: Int
    var st: Int
    var mal: String
}

struct GrPyosi: Codable {
    var t: Int
    var st: Int
    var name: String
    var h: Double?
    var lat: Double?
    var lon: Double?
    var acc: Double?
    var kind: String?
    var up: String?
    var ride: Bool?
    var cnt: Int?
    var dist: Int?
    var secs: Int?
    var pairOf: String?
    var malo: Bool?      // 말로 남긴 표시
    var mureum: Bool?    // 폰이 여쭙고 네 하셔서 남긴 표시
    var jadong: Bool?    // 2.35.0 폰이 몸이 돈 것을 알아채 저절로 남긴 표시(꺾임·굽은 길)
    var hwagin: Bool?    // 2.43.0 폰이 찾은 꺾임을 봉사자가 맞다고 확인함
    var jadongIyu: String?   // 2.43.0 짝 끝을 저절로 남긴 까닭(nopi 높이·daeum 다음 표시·kkeut 다 걸음)
    var garae: String? = nil   // 2.44.0 (자봉 6단계) 점자블록 갈림의 갈래 설명(9시 쪽 화장실, 12시 쪽 개찰구)
    var garaeMok: [GrGarae]? = nil   // 다음 판 — 시계 방향마다 갈래(몇 개든)
    var kamera: Bool? = nil    // 2.44.0 카메라가 읽어 남긴 승강장 문 번호
    var nopi: Double? = nil  // 2.44.0 (자봉 6단계) 계단·에스컬레이터·엘리베이터로 오르내린 높이(미터, 오르면 +) — 시작 표시에
    // 다음 판(이사장님 결정 2026-12-01 「1」) 계단
    var upMal: String? = nil        // 봉사자가 말하거나 고른 오르내림
    var upNopi: String? = nil       // 폰이 높이로 찾은 오르내림
    var nopiBaro: Bool? = nil       // 폰이 높이로 오르내림을 바로잡음
    var hwaginPilyo: Bool? = nil    // 봉사자 말과 센서가 어긋남 — 협회 점검
    var mukeum: [Int]? = nil        // 계단 묶음 칸 수(16, 16, 13) — 그린 분 말이 먼저
    var mukeumMal: [Int]? = nil     // 그린 분이 말한 칸 수
    var mukeumNopi: [Int]? = nil    // 높이로 가린 칸 수
    var jjalbeun: Bool? = nil       // 짧은 계단(1~5칸) — 센서로 못 가림
    var mal: String? = nil          // 그린 분이 그 자리에서 한 말
    var sajin: String? = nil        // 다음 판 — 카메라가 읽은 문 번호 표지 둘레 사진(JPEG base64)
    var bangmyeon: String? = nil    // 다음 판 — 표지의 방면
    var seunggangiMun: Bool? = nil  // 다음 판 — 승강기 자료에 있는 문 번호와 같음
}

/// 다음 판 갈래 하나 — si 시 쪽 gal, 봉사자가 한 말 mal
struct GrGarae: Codable { var si: Int; var gal: String; var mal: String? = nil }

struct GrGil: Codable, Identifiable {
    var id: String
    var dasi: Bool? = nil        // 2.504.0 (261217-I50) 전에 올렸으나 새 협회 서버에 없어 다시 올리는 길
    var saeSeobeo: Bool? = nil   // 2.504.0 (261217-I50) 새 협회 서버에 있는 것을 확인함
    var jul: Bool?   // 2.504.0 협회로 올린 뒤 폰에 남긴 자리를 5초에 하나로 줄였음
    var sijak: Date
    var kkeut: Date?
    var from: String
    var to: String
    var bopok: Double
    var bopokMode: String
    var beonho: String
    var pts: [GrJari]
    var marks: [GrPyosi]
    var georeum: Int
    var olim: Bool
    var meomchum: Bool   // 그리다가 멈춘 채 저장됨
    // 2.3.0 몸 센서 — 걸음마다 한 줄과 기기 정보(센서 기록 규격)
    var gs: [GrGeoreum]? = nil
    var gigi: GrGigi? = nil
    // 2.10.0 표시마다 짧게 남긴 목소리 토막(걸음 자리에 묶임)
    var sori: [GrTomak]? = nil
    var nokeum: [GrNokeum]? = nil      // 2.505.0 (261218) 걸으며 한 말 모두 — 협회 원본에만
    var malgirok: [GrMalgirok]? = nil   // 2.41.0 말하며 걷기 — 단추에 없는 말을 그 걸음 자리에
    var bopokGeunwon: String? = nil      // 2.42.0 보폭을 어떻게 얻었나(jaem3 세 번 잼·ki 키 어림·ipryeok 직접 넣음)
    var bopok3: GrBopok3? = nil          // 2.42.0 보폭 세 번(보통·빠르게·아주 천천히) 잰 기록
    var neungryeok: [String: String]? = nil
    var georeumJeomgeom: Int? = nil   // 다음 판 — 걸음이 고르게 세어지지 않은 번 수(봉사자에게 말하지 않고 협회 점검용)   // 2.42.0 폰 기능 조용히 남김(화면에는 말하지 않음)
    var yeok: GrYeok? = nil   // 2.44.0 (자봉 6단계) 지하철역 안 토막 — 역 이름과 출발·도착 자리
    // 2.11.0 올리기 — 협회 창고 번호와 서버 점검에서 나온 손볼 곳
    var seobeoId: String? = nil
    var bin: Bool? = nil           // 2.502.0 (261207) 걸음이 거의 없어 올리지 않은 빈 길
    var ireumDaegi: Bool? = nil    // 2.502.0 (261207) 협회 점지도 이름을 아직 못 고침(앱을 다시 열 때 다시)
    var heum: [String]? = nil
    var heumSaek: [String]? = nil   // 2.13.0 고칠 곳의 빛깔(빨강·주황·노랑)
    var butakId: String? = nil      // 2.14.0 길손님 「그려 주세요」 부탁으로 그린 길
    // 2.20.0 AI 밑그림과 견준 것(봉사자 손에만 — 길눈 점지도에는 실리지 않음)
    var mit: GrMit? = nil
    var mitEotgan: [GrEotgan]? = nil
    var mitPajim: [GrPajim]? = nil
}

// MARK: 그리기 엔진

final class JeomGeurigi: ObservableObject {
    static let shared = JeomGeurigi()

    enum Sangtae { case swim, georeum, meomchum }
    struct Mureum: Equatable {
        let mal: String
        let ne: String          // 네일 때 남길 표시
        let danchu: String      // 단추 이름
        let jariI: Int          // 표시를 남길 자리(pts 번호)
        let ttae: Date
        var jari: GrJari? = nil // 2.10.0 말로 찍은 표시 — 말한 순간의 자리
        var malo = false        // 2.10.0 말로 찍어 되묻는 중
    }

    /// 표시 스물두 가지 — 웹 jeom_rec.js 와 같음
    static let MARKS = ["계단 시작", "올라가는 계단 시작", "내려가는 계단 시작", "계단 끝", "오름턱", "내림턱", "횡단보도 건너기 시작", "횡단보도 건너기 끝",
                        "9시 방향으로 꺾임", "3시 방향으로 꺾임", "점자블록 끊김", "문", "엘리베이터", "버스 정류장", "지하철 개찰구", "조심할 곳",
                        "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림", "지하철 탐", "지하철 내림", "버스 탐", "버스 내림",
                        // 2.19.0 (261010-I13, 이사장님 승인 2026-10-10 — 청계천 첫 따라 걷기 뒤) 낙상 주의 구간(어느 쪽인지 시계 방향으로)·길 폭·되돌아가는 곳
                        "낙상 주의 시작 3시 쪽", "낙상 주의 시작 9시 쪽", "낙상 주의 시작 양쪽", "낙상 주의 끝", "길 폭 좁음", "길 폭 보통", "길 폭 넓음", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴", "되돌아가는 곳",
                        // 2.34.0 (261025-I28, 이사장님 승인 2026-10-25 — 박재욱 현장영상해설사 물음) 꺾임 하나(각도는 폰이 잼)·굽은 길
                        "꺾임", "굽은 길 시작", "굽은 길 끝",
                        // 2.34.0 점자블록 — 길은 가까운 길로 그리고, 점자블록은 있는지 없는지만 남김(이사장님 승인 2026-10-25)
                        "점자블록 있음", "점자블록 다시 이어짐",
                        // 2.39.0 (261126 이사장님 지시) 지점어 오르막·내리막 — 비탈이 시작되는 자리에서 누름
                        "오르막", "내리막",
                        // 2.503.0 (이사장님 승인 2026-12-09 「1」) 걷는 화면 행동 단추 채우기 — 바깥 길 갈림길·음향신호기·차 드나드는 곳·볼라드·지하철 출입구·화장실·쉴 곳
                        "점자블록 갈림", "음향신호기 있는 곳", "차 드나드는 곳", "볼라드", "지하철 출입구", "화장실", "쉴 곳"]
    /// 자주 쓰는 표시 — 겉에 크게
    /// 2.34.0 꺾임은 하나로 — 몇 시 방향인지는 폰의 회전 센서가 몸이 돈 만큼 재서 정함
    static let JAJU = ["꺾임", "굽은 길 시작", "굽은 길 끝", "올라가는 계단 시작", "내려가는 계단 시작", "계단 끝", "횡단보도 건너기 시작", "횡단보도 건너기 끝", "문"]
    struct Jjak { let end: String; let kind: String; let up: String; let ride: Bool }
    static let PAIR: [String: Jjak] = [
        "계단 시작": Jjak(end: "계단 끝", kind: "계단", up: "", ride: false),   // 다음 판 — 오르내림은 폰이 높이로 바로잡음
        "올라가는 계단 시작": Jjak(end: "계단 끝", kind: "계단", up: "오르막", ride: false),
        "내려가는 계단 시작": Jjak(end: "계단 끝", kind: "계단", up: "내리막", ride: false),
        "횡단보도 건너기 시작": Jjak(end: "횡단보도 건너기 끝", kind: "횡단보도", up: "", ride: false),
        "에스컬레이터 올라감": Jjak(end: "에스컬레이터 내림", kind: "에스컬레이터", up: "오르막", ride: true),
        "에스컬레이터 내려감": Jjak(end: "에스컬레이터 내림", kind: "에스컬레이터", up: "내리막", ride: true),
        "엘리베이터 탐": Jjak(end: "엘리베이터 내림", kind: "엘리베이터", up: "", ride: true),   // 2.44.0 (자봉 6단계) 역 안 — 높이로 몇 미터 오르내렸는지 잼
        "지하철 탐": Jjak(end: "지하철 내림", kind: "지하철", up: "", ride: true),
        "버스 탐": Jjak(end: "버스 내림", kind: "버스", up: "", ride: true)
    ]
    /// 말로 남길 때 알아듣는 다른 말 — 웹 BYEOLCHING 을 따름
    static let BYEOLCHING: [String: String] = [
        "꺾임": "꺾임", "꺾어": "꺾임", "꺾음": "꺾임", "모퉁이": "꺾임", "코너": "꺾임",   // 2.34.0
        "굽은길": "굽은 길 시작", "굽은길시작": "굽은 길 시작", "곡선": "굽은 길 시작", "굽은길끝": "굽은 길 끝", "굽은길끝남": "굽은 길 끝",
        "우회전": "3시 방향으로 꺾임", "오른쪽": "3시 방향으로 꺾임", "오른편": "3시 방향으로 꺾임", "오른쪽으로": "3시 방향으로 꺾임",
        "좌회전": "9시 방향으로 꺾임", "왼쪽": "9시 방향으로 꺾임", "왼편": "9시 방향으로 꺾임", "왼쪽으로": "9시 방향으로 꺾임",
        // 2.10.1 방향은 시계 방향으로(이사장님 지시) — 「3시」, 「3시 방향」, 「3시 방향으로」 모두 알아들음
        "1시": "1시 방향으로 꺾임", "2시": "2시 방향으로 꺾임", "3시": "3시 방향으로 꺾임", "4시": "4시 방향으로 꺾임", "5시": "5시 방향으로 꺾임",
        "7시": "7시 방향으로 꺾임", "8시": "8시 방향으로 꺾임", "9시": "9시 방향으로 꺾임", "10시": "10시 방향으로 꺾임", "11시": "11시 방향으로 꺾임",
        "1시방향": "1시 방향으로 꺾임", "2시방향": "2시 방향으로 꺾임", "3시방향": "3시 방향으로 꺾임", "4시방향": "4시 방향으로 꺾임", "5시방향": "5시 방향으로 꺾임",
        "7시방향": "7시 방향으로 꺾임", "8시방향": "8시 방향으로 꺾임", "9시방향": "9시 방향으로 꺾임", "10시방향": "10시 방향으로 꺾임", "11시방향": "11시 방향으로 꺾임",
        "1시방향으로": "1시 방향으로 꺾임", "2시방향으로": "2시 방향으로 꺾임", "3시방향으로": "3시 방향으로 꺾임", "4시방향으로": "4시 방향으로 꺾임", "5시방향으로": "5시 방향으로 꺾임",
        "7시방향으로": "7시 방향으로 꺾임", "8시방향으로": "8시 방향으로 꺾임", "9시방향으로": "9시 방향으로 꺾임", "10시방향으로": "10시 방향으로 꺾임", "11시방향으로": "11시 방향으로 꺾임",
        "올라가는계단": "올라가는 계단 시작", "오르막계단": "올라가는 계단 시작", "계단올라감": "올라가는 계단 시작", "계단시작": "계단 시작", "계단": "계단 시작",
        "내려가는계단": "내려가는 계단 시작", "내리막계단": "내려가는 계단 시작", "계단내려감": "내려가는 계단 시작",
        "계단끝": "계단 끝", "계단끝남": "계단 끝", "계단다": "계단 끝",
        "턱": "오름턱", "오르막턱": "오름턱", "올라가는턱": "오름턱", "내리막턱": "내림턱", "내려가는턱": "내림턱",
        "횡단보도": "횡단보도 건너기 시작", "건널목": "횡단보도 건너기 시작", "횡단보도시작": "횡단보도 건너기 시작", "건너기시작": "횡단보도 건너기 시작",
        "횡단보도끝": "횡단보도 건너기 끝", "건널목끝": "횡단보도 건너기 끝", "다건넜어": "횡단보도 건너기 끝", "건너기끝": "횡단보도 건너기 끝",
        "점자블록": "점자블록 끊김", "블록끊김": "점자블록 끊김", "점자블록끊김": "점자블록 끊김", "점자블록끊어짐": "점자블록 끊김", "점자블록없음": "점자블록 끊김",
        "점자블록있음": "점자블록 있음", "점자블록시작": "점자블록 있음", "점자블록이어짐": "점자블록 다시 이어짐", "점자블록다시": "점자블록 다시 이어짐", "점자블록다시이어짐": "점자블록 다시 이어짐",
        "문": "문", "출입문": "문", "입구": "문",
        "엘리베이터": "엘리베이터", "승강기": "엘리베이터",
        "정류장": "버스 정류장", "버스정류장": "버스 정류장",
        "개찰구": "지하철 개찰구", "조심": "조심할 곳", "위험": "조심할 곳", "조심할곳": "조심할 곳",
        "에스컬레이터올라감": "에스컬레이터 올라감", "에스컬레이터내려감": "에스컬레이터 내려감", "에스컬레이터내림": "에스컬레이터 내림",
        "지하철탐": "지하철 탐", "지하철탔어": "지하철 탐", "지하철내림": "지하철 내림", "지하철내렸어": "지하철 내림",
        "버스탐": "버스 탐", "버스탔어": "버스 탐", "버스내림": "버스 내림", "버스내렸어": "버스 내림",
        // 2.19.0 낙상 주의·길 폭·되돌아가는 곳
        "낙상주의3시쪽": "낙상 주의 시작 3시 쪽", "3시쪽낙상": "낙상 주의 시작 3시 쪽", "낙상3시쪽": "낙상 주의 시작 3시 쪽",
        "낙상주의9시쪽": "낙상 주의 시작 9시 쪽", "9시쪽낙상": "낙상 주의 시작 9시 쪽", "낙상9시쪽": "낙상 주의 시작 9시 쪽",
        "낙상주의양쪽": "낙상 주의 시작 양쪽", "양쪽낙상": "낙상 주의 시작 양쪽", "낙상주의": "낙상 주의 시작 양쪽", "낙상": "낙상 주의 시작 양쪽",
        "낙상주의끝": "낙상 주의 끝", "낙상끝": "낙상 주의 끝", "낙상구간끝": "낙상 주의 끝",
        "길폭좁음": "길 폭 좁음", "좁은길": "길 폭 좁음", "길이좁아": "길 폭 좁음", "길좁음": "길 폭 좁음",
        "길폭보통": "길 폭 보통", "보통길": "길 폭 보통", "길폭넓음": "길 폭 넓음", "넓은길": "길 폭 넓음", "길이넓어": "길 폭 넓음", "길넓음": "길 폭 넓음",
        // 다음 판(이사장님 결정 2026-12-01 「1」) 되돌아가는 곳을 막다른 길과 3시·9시 방향 유턴으로 나눔. 도는 쪽을 말하지 않으면 폰이 몸이 돈 쪽으로 정함
        "막다른길": "막다른 길", "막다른곳": "막다른 길", "막힌길": "막다른 길", "길없음": "막다른 길", "길이없어": "막다른 길", "길이없음": "막다른 길",
        "우측으로유턴": "3시 방향으로 유턴", "오른쪽으로유턴": "3시 방향으로 유턴", "오른쪽유턴": "3시 방향으로 유턴", "우측유턴": "3시 방향으로 유턴",
        "3시유턴": "3시 방향으로 유턴", "3시방향유턴": "3시 방향으로 유턴", "3시방향으로유턴": "3시 방향으로 유턴", "우측으로되돌아": "3시 방향으로 유턴", "오른쪽으로돌아": "3시 방향으로 유턴",
        "좌측으로유턴": "9시 방향으로 유턴", "왼쪽으로유턴": "9시 방향으로 유턴", "왼쪽유턴": "9시 방향으로 유턴", "좌측유턴": "9시 방향으로 유턴",
        "9시유턴": "9시 방향으로 유턴", "9시방향유턴": "9시 방향으로 유턴", "9시방향으로유턴": "9시 방향으로 유턴", "좌측으로되돌아": "9시 방향으로 유턴", "왼쪽으로돌아": "9시 방향으로 유턴",
        "유턴": "유턴", "되돌아": "유턴", "되돌아가는곳": "유턴", "돌아서는곳": "유턴", "되돌아감": "유턴",
        // 2.39.0 오르막·내리막
        "오르막": "오르막", "오르막길": "오르막", "오르막시작": "오르막", "올라가는길": "오르막", "비탈오름": "오르막",
        "내리막": "내리막", "내리막길": "내리막", "내리막시작": "내리막", "내려가는길": "내리막", "비탈내림": "내리막",
        // 2.41.0 말하며 걷기 — 평소 말투(「계단 올라가요」 「건널목 건너요」 「3시로 꺾어요」)도 알아들음
        // 2.503.0 (이사장님 승인 2026-12-09 「1」) 새 표시 다른 말
        "음향신호기있는곳": "음향신호기 있는 곳", "음향신호기있음": "음향신호기 있는 곳", "신호기있음": "음향신호기 있는 곳", "신호기있는곳": "음향신호기 있는 곳",
        "차드나드는곳": "차 드나드는 곳", "차나오는곳": "차 드나드는 곳", "차출입구": "차 드나드는 곳", "차량출입구": "차 드나드는 곳", "주차장입구": "차 드나드는 곳", "주차장출입구": "차 드나드는 곳",
        "볼라드": "볼라드", "차막는기둥": "볼라드", "차단봉": "볼라드", "말뚝": "볼라드",
        "지하철출입구": "지하철 출입구", "지하철입구": "지하철 출입구", "역입구": "지하철 출입구", "역출입구": "지하철 출입구", "지하철역입구": "지하철 출입구",
        "화장실": "화장실", "쉴곳": "쉴 곳", "쉼터": "쉴 곳", "벤치": "쉴 곳", "의자": "쉴 곳",
        "갈림길": "점자블록 갈림", "점자블록갈림": "점자블록 갈림", "갈래길": "점자블록 갈림",
        "계단올라가": "올라가는 계단 시작", "계단을올라가": "올라가는 계단 시작", "계단내려가": "내려가는 계단 시작", "계단을내려가": "내려가는 계단 시작",
        "계단다올라": "계단 끝", "계단다내려": "계단 끝", "계단끝이": "계단 끝",
        "횡단보도건너": "횡단보도 건너기 시작", "건널목건너": "횡단보도 건너기 시작", "다건넜": "횡단보도 건너기 끝",
        "1시로": "1시 방향으로 꺾임", "2시로": "2시 방향으로 꺾임", "3시로": "3시 방향으로 꺾임", "4시로": "4시 방향으로 꺾임", "5시로": "5시 방향으로 꺾임",
        "7시로": "7시 방향으로 꺾임", "8시로": "8시 방향으로 꺾임", "9시로": "9시 방향으로 꺾임", "10시로": "10시 방향으로 꺾임", "11시로": "11시 방향으로 꺾임",
        "문앞": "문", "턱올라": "오름턱", "턱내려": "내림턱", "점자블록이끊": "점자블록 끊김", "굽은길이끝": "굽은 길 끝"
    ]

    /// 2.41.0 걷는 화면 큰 단추 — 단추 글자가 곧 말로 할 말(안드로이드 KEUN_DANCHU 와 같음)
    /// 2.503.0 (이사장님 승인 2026-12-09 「1」) 큰 단추는 묶음(MUKKEUM)에 든 것 모두 — 묶음과 따로 놀지 않게
    static let KEUN_DANCHU: [String] = MUKKEUM.flatMap { $0.1 }
    /// 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) 바깥 길 큰 단추 묶음 — 걸으며 만나는 차례로, 관계있는 것끼리(KEUN_DANCHU 와 같은 단추)
    /// 2.503.0 (이사장님 승인 2026-12-09 「1」) 행동 단추 채우기 — 펼치기 안에 숨어 있던 표시와 새 표시를 걷는 화면 큰 단추로
    static let MUKKEUM: [(String, [String])] = [
        ("방향", ["꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임", "굽은 길 시작", "굽은 길 끝", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴"]),
        ("오르내림", ["계단 시작", "계단 끝", "올라가는 계단 시작", "내려가는 계단 시작", "오르막", "내리막"]),
        ("횡단보도", ["횡단보도 건너기 시작", "횡단보도 건너기 끝", "음향신호기 있는 곳"]),
        ("바닥 턱과 점자블록", ["오름턱", "내림턱", "점자블록 끊김", "점자블록 있음", "점자블록 다시 이어짐", "점자블록 갈림"]),
        ("길 조심", ["조심할 곳", "차 드나드는 곳", "볼라드", "낙상 주의 시작 3시 쪽", "낙상 주의 시작 9시 쪽", "낙상 주의 시작 양쪽", "낙상 주의 끝", "길 폭 좁음", "길 폭 넓음"]),
        ("탈것과 승강기", ["버스 정류장", "지하철 출입구", "엘리베이터", "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림"]),
        ("문과 쉴 곳", ["문", "화장실", "쉴 곳"])]
    static func bulDanchu(_ ireum: String) -> String {
        if JeomGeurigi.shared.yeokMode { let d = JabongYeok.danchuIreum(ireum); if JabongYeok.KEUN_DANCHU.contains(d) { return d } }   // 2.44.0 역 안 단추판
        return KEUN_DANCHU.contains(ireum) ? ireum : (ireum.hasSuffix("방향으로 꺾임") ? "꺾임" : ireum)
    }

    @Published private(set) var sangtae: Sangtae = .swim
    /// 2.44.0 (자봉 6단계) 지금 그리는 길이 지하철역 안 길인가
    var yeokMode: Bool { gil?.yeok != nil }
    /// 2.14.0 그리러 가기로 정한 길손님 부탁(번호, 출발지, 도착지) — 다음 걷기 시작에 이름이 들어가고, 점검을 통과해 올리면 저절로 다 그렸습니다
    @Published private(set) var butak: (id: String, sin: String, min: String)? = {
        let d = UserDefaults.standard
        guard let i = d.string(forKey: "jb.butak.id"), !i.isEmpty else { return nil }
        return (i, d.string(forKey: "jb.butak.sin") ?? "", d.string(forKey: "jb.butak.min") ?? "")
    }()
    func butakJeonghagi(_ id: String, sin: String, min: String, mlat: Double? = nil, mlon: Double? = nil) {
        butak = (id, sin, min)
        if let a = mlat, let o = mlon, a != 0 || o != 0 { JeomGeurigi.butakMok = (a, o) } else { JeomGeurigi.butakMok = nil }   // 2.20.0 AI 밑그림
        let d = UserDefaults.standard
        d.set(id, forKey: "jb.butak.id"); d.set(sin, forKey: "jb.butak.sin"); d.set(min, forKey: "jb.butak.min")
    }
    func butakGeumanduggi() {
        butak = nil
        UserDefaults.standard.removeObject(forKey: "jb.butak.id")
        JeomGeurigi.butakMok = nil
    }
    /// 2.21.0 보완하기로 정한 보완 부탁(번호, 출발지, 도착지) — 다음 걷기 시작에 출발지·도착지 이름이 보완 부탁과 같게 들어감(같은 이름으로 올려 점검을 통과하면 보완 완료)
    @Published private(set) var bowan: (id: String, from: String, to: String)? = {
        let d = UserDefaults.standard
        guard let i = d.string(forKey: "jb.bowan.id"), !i.isEmpty else { return nil }
        return (i, d.string(forKey: "jb.bowan.from") ?? "", d.string(forKey: "jb.bowan.to") ?? "")
    }()
    func bowanJeonghagi(_ id: String, from: String, to: String) {
        butakGeumanduggi()   // 부탁 길과 겹치지 않게
        bowan = (id, from, to)
        let d = UserDefaults.standard
        d.set(id, forKey: "jb.bowan.id"); d.set(from, forKey: "jb.bowan.from"); d.set(to, forKey: "jb.bowan.to")
        Girok.shared.namgi("jb_bowanhagi", ["id": id])
    }
    func bowanGeumanduggi() {
        bowan = nil
        UserDefaults.standard.removeObject(forKey: "jb.bowan.id")
    }
    @Published private(set) var mureum: Mureum?
    @Published private(set) var allim = ""
    @Published private(set) var geurinGil: [GrGil] = []
    @Published private(set) var malDeutneun = false
    @Published private(set) var olliJung = false        // 2.11.0 올리는 중
    @Published private(set) var majimakId: String?      // 2.11.0 방금 마친 길(올리기 단추를 안내 바로 아래에)
    /// 2.11.0 꺾임 여쭙기 — 봉사자 요청으로 기본 끔, 펼치기 안에서 켬
    static var kkeokMutgi: Bool {
        get { UserDefaults.standard.bool(forKey: "jb.kkeokMutgi") }
        set { UserDefaults.standard.set(newValue, forKey: "jb.kkeokMutgi") }
    }
    /// 2.35.0 (261026-I29, 이사장님 승인 2026-10-26 「1」) 꺾임·굽은 길 저절로 남기기 — 처음값 켬
    static var kkeokJadong: Bool {
        get { UserDefaults.standard.object(forKey: "jb.kkeokJadong") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "jb.kkeokJadong") }
    }
    /// 2.35.0 저절로 남긴 마지막 때 — 30초 동안 「방금 저절로 남긴 표시 빼기」 단추를 보임
    @Published private(set) var jadongMa: Date?
    private var jadongMaSt: [Int] = []
    /// 2.35.0 몸이 돌기 시작한 구간 — 점 번호, 그때 돈 각도 누계, 걸음
    private var dolGugan: (i0: Int, dg0: Double, st0: Int)?
    private var gojeongSu = 0
    private(set) var gil: GrGil? { didSet { if (gil != nil) != WichiEngine.geurigiGil { WichiEngine.geurigiGil = gil != nil } } }   // 2.504.0 그리는 동안만 정밀 위치

    private var stGijun = 0          // 걸음 센서 기준(앱이 켜진 뒤 센 걸음)
    private var meomchumSt0 = 0
    private var openPair: (name: String, st: Int, lat: Double?, lon: Double?, idx: Int, t: Int)?
    private var jjakPi = 0   // 2.43.0 짝을 연 때의 자리 번호(계단 끝을 높이로 알아볼 때)
    /// 2.19.0 열려 있는 낙상 주의 구간 — 계단·건널목 짝과 따로 셈(구간 안에 계단이 있어도 됨)
    private var nakOpen: (name: String, st: Int, lat: Double?, lon: Double?, idx: Int)?
    private var rideMode = ""
    private var sigye: Timer?
    private var jeojangSigye: Timer?
    private let gobdo = CMAltimeter()
    private var ralt: Double?
    private var majimakMureum = Date.distantPast
    private var majimakKkeokim = Date.distantPast
    /// 2.34.0 (261025-I28) 「꺾임」을 누른 뒤 몸이 돈 각도를 재는 중 — 표시 번호, 누르기 전 방향, 마지막으로 크게 돈 때
    private var kkeokJaegi: (idx: Int, dg0: Double?, h0: Double?, t0: Date, dgMa: Double?, hMa: Double?, tMa: Date)?
    /// 2.34.0 폰이 잰 마지막 꺾임 — 15초 안에 말로 「2시」처럼 말씀하시면 새로 남기지 않고 이것을 고침
    private var jaenKkeok: (idx: Int, t: Date)?
    /// 2.34.0 열려 있는 굽은 길
    private var gubeunOpen: (idx: Int, dg0: Double?, h0: Double?, st: Int, lat: Double?, lon: Double?)?
    private var gilJari: (Double, Double)?
    private var gilIreum = ""
    private var gilMutneunJung = false
    private var ssak = Set<AnyCancellable>()
    private var mitAllimDoen = Set<Int>()   // 2.20.0 미리 알린 밑그림 꺾는 곳

    private static let jigeumPail: URL = {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("jabong_geurigi_jigeum.json")
    }()
    private static let mokPail: URL = {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("jabong_geurin_gil.json")
    }()

    init() {
        if let d = try? Data(contentsOf: JeomGeurigi.mokPail), let m = try? JSONDecoder().decode([GrGil].self, from: d) { geurinGil = m }
        // 2.504.0 (261217-I50) 올린 길의 폰 속 원본은 줄이지 않음 — 협회 나스가 랜섬웨어로 잠긴 뒤에는 폰에 남은 것이 하나뿐인 원본일 수 있음(261209-I48 의 줄이기를 거둠)
        // 그리다가 앱이 꺼졌으면 남은 길을 되살려 멈춤으로 둠 — 다시 걷기를 누르시면 이어 그림
        if let d = try? Data(contentsOf: JeomGeurigi.jigeumPail), let g = try? JSONDecoder().decode(GrGil.self, from: d), g.kkeut == nil {
            gil = g
            sangtae = .meomchum
            allim = "그리던 길이 남아 있습니다. 다시 걷기를 누르시면 이어 그리고, 다 걸었습니다를 누르시면 여기까지로 마칩니다."
            // 2.38.0 (261126, 이사장님이 전화 뒤 그리던 길이 사라진 줄 아셨음) 남은 길을 글로만 두지 않고 말로도 알림
            let m = allim
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self.malgi(m, .annae) }
            Girok.shared.namgi("jb_iieo_namum", ["id": g.id, "jari": g.pts.count])
        }
        NotificationCenter.default.publisher(for: JabongBonche.jeojangHal)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.jeojang() }
            .store(in: &ssak)
    }

    // MARK: 셈

    private var georeum: Int { max(0, WichiEngine.shared.georeumSu - stGijun) }
    private var chobun: Int { gil.map { Int(Date().timeIntervalSince($0.sijak)) } ?? 0 }
    private var banghyang: Double? { WichiEngine.shared.nachimban >= 0 ? (WichiEngine.shared.nachimban * 10).rounded() / 10 : nil }

    // MARK: 2.505.0 (261218-I51, 이사장님 지시 12-17) 걸으며 하는 말 모두 녹음

    /// 그리는 동안 폰은 소리를 내지 않음(녹음에 섞이지 않게) — 화면 글과 진동만
    private func eum(_ j: SoriJong) { if sangtae != .georeum { SoriEngine.shared.sori(j) } }
    private func malgi(_ t: String, _ g: MalGeup = .annae) {
        if sangtae == .georeum { allim = t } else { SoriEngine.shared.mal(t, g) }
    }
    /// 그리는 화면의 짧은 안내 — 소리 없이 화면 글로
    func hwamyeonMal(_ t: String) { malgi(t) }

    /// 마이크 켜기 — 모두 녹음이 먼저, 말하며 걷기(글자로 바꾸기)는 같은 마이크를 함께 씀
    private func maikKyeogi() {
        if TomakNokeum.kyeojim, let id = gil?.id { JabongNokeum.shared.sijak(gilId: id) }
        if JabongMalgeotgi.sseunda { JabongMalgeotgi.shared.sijak() }
    }
    private func maikKkeugi() { JabongMalgeotgi.shared.datgi(); JabongNokeum.shared.datgi() }
    /// 걷는 중에 켜고 끄기를 바꿨을 때
    func maikSaero() { maikKkeugi(); if sangtae == .georeum { maikKyeogi() } }

    /// 녹음 장치가 연 마디·다 담은 마디를 길에 적음
    func nokeumJeokgi(yeolrim: [(pail: String, ttae: Date)], gyeol: [(pail: String, cho: Double?)], gilId: String) {
        guard var g = gil, g.id == gilId else { return }
        var a = g.nokeum ?? []
        for y in yeolrim {
            let t = max(0, Int(y.ttae.timeIntervalSince(g.sijak)))
            let st = g.pts.last(where: { $0.t <= t })?.st ?? 0
            a.append(GrNokeum(t: t, st: st, pail: y.pail))
        }
        for x in gyeol {
            guard let i = a.lastIndex(where: { $0.pail == x.pail }) else { continue }
            if let c = x.cho { a[i].cho = c } else { a.remove(at: i) }
        }
        g.nokeum = a; gil = g
        jeojang()
    }

    /// 받아쓴 말 — 녹음한 마디에 글자를 붙이고, 표시 말이면 표시 이름도 적음
    func malgeotgiBadeum(_ alts: [String], apCho: Double) {
        let ap = marksKi()
        let sijakT = chobun - Int(apCho.rounded())
        let z = MalSajeon.ttuk(alts.first ?? "")
        if JabongNokeum.shared.dolda, var g = gil, var a = g.nokeum, !z.isEmpty,
           let i = a.indices.filter({ a[$0].geul == nil && a[$0].t >= sijakT - 4 }).min(by: { abs(a[$0].t - sijakT) < abs(a[$1].t - sijakT) }) {
            a[i].geul = String((alts.first ?? "").prefix(200))
            let pail = a[i].pail
            g.nokeum = a; gil = g
            let myeong = z.count <= 10 && ["아니", "취소", "지워", "잘못", "여기가끝", "다걸었", "다넣었"].contains(where: { z.hasPrefix($0) })
            if myeong, let k = gil?.nokeum?.firstIndex(where: { $0.pail == pail }) { gil?.nokeum?[k].pyosi = "명령" }
            malgeotgiCheori(alts, apCho: apCho)
            let apS = Set(ap)
            if let nm = gil?.marks.last(where: { !apS.contains("\($0.t)|\($0.st)|\($0.name)") })?.name, let k = gil?.nokeum?.firstIndex(where: { $0.pail == pail }) {
                gil?.nokeum?[k].pyosi = nm
                jeojang()
            }
            return
        }
        malgeotgiCheori(alts, apCho: apCho)
    }

    private func jigeumJari() -> GrJari {
        var p = GrJari(t: chobun, st: georeum)
        p.h = yeokMode ? nil : banghyang   // 2.44.0 역 안은 쇠붙이로 나침반이 틀려 회전 센서만 씀
        if let w = WichiEngine.shared.jigeum, Date().timeIntervalSince(w.ttae) < 15 {
            p.lat = w.lat; p.lon = w.lon; p.acc = (w.ochae * 10).rounded() / 10
        }
        if let r = ralt { p.ralt = (r * 10).rounded() / 10 }
        if !rideMode.isEmpty { p.m = rideMode }
        // 2.3.0 몸 센서
        let ms = MomSensor.shared
        if ms.dollyeo {
            if let h = ms.hapseong { p.hy = (h * 10).rounded() / 10 }
            p.st2 = ms.georeumSu
            p.dg = (ms.nujeokDol * 10).rounded() / 10
            p.cad = ms.cadence
            p.sa = ms.sangtae
        }
        return p
    }

    // MARK: 2.41.0 (261129-I40) 말하며 걷기

    /// 말로 남긴 표시의 짧은 알림 — 말하지 않고 소리·진동만
    private var jjalge = false
    // MARK: 다음 판(이사장님 결정 2026-12-01 「1」) 갈림길 갈래 넣기 — 시계 방향마다 갈래를 몇 개든, 시간 제한 없이
    /// 갈래를 넣는 중인 갈림길 — 자리 번호가 아니라 그 표시의 걸음·때로 붙들어(저절로 남긴 표시가 앞에 끼어도 어긋나지 않게)
    @Published private(set) var garaeKi: (t: Int, st: Int)? = nil
    var garaeIdx: Int {
        guard let k = garaeKi, let g = gil else { return -1 }
        return g.marks.firstIndex(where: { $0.t == k.t && $0.st == k.st && $0.name == "점자블록 갈림" }) ?? -1
    }
    @Published var garaeSi = 0
    @Published private(set) var yeokGarae: [String] = []
    private(set) var yeokSeungMun: Set<String> = []
    static let GARAE_JONG = ["화장실", "출구", "올라가는 에스컬레이터", "내려가는 에스컬레이터", "올라가는 계단", "내려가는 계단",
        "엘리베이터", "개찰구", "승강장", "환승 통로", "고객안내센터"]
    /// 2.503.0 (이사장님 승인 2026-12-09 「1」) 바깥 길 갈림길의 갈래
    static let GARAE_BAKKAT = ["횡단보도", "버스 정류장", "지하철 출입구", "건물 입구", "올라가는 계단", "내려가는 계단", "엘리베이터", "화장실", "쉴 곳", "막다른 길"]

    func garaeMal() -> String {
        guard let g = gil, garaeIdx >= 0, garaeIdx < g.marks.count, let a = g.marks[garaeIdx].garaeMok else { return "" }
        return a.map { "\($0.si)시 쪽 \($0.gal)" }.joined(separator: ", ")
    }

    func garaeNeoki(_ si: Int, _ gal: String, mal: String? = nil) {
        // 다시 점검(앱-짓기 #389) — gil 을 고치는 동안 gil 을 또 읽으면(garaeIdx·garaeMal) 겹친 접근으로 멈추므로 자리와 값을 먼저 꺼내 고침
        let gi = garaeIdx
        guard var g = gil, gi >= 0, gi < g.marks.count, (1...12).contains(si) else { return }
        let gl = String(gal.trimmingCharacters(in: .whitespaces).prefix(40))
        guard !gl.isEmpty else { return }
        var a = g.marks[gi].garaeMok ?? []
        a.append(GrGarae(si: si, gal: gl, mal: mal.map { String($0.prefix(80)) }))
        g.marks[gi].garaeMok = a
        g.marks[gi].garae = a.map { "\($0.si)시 쪽 \($0.gal)" }.joined(separator: ", ")   // 협회 창고·역 점검 화면은 글 한 줄로 봄
        gil = g
        jeojang()
        garaeSi = 0
        self.eum(.dingdong); Jindong.hagi("short")
        Girok.shared.namgi("jb_garae", ["si": si, "gal": gl])
        allim = "\(si)시 쪽 \(gl)을 넣었습니다."
        if mal == nil { self.malgi(allim, .annae) }   // 단추로 넣을 때만 짧게 말함
    }

    func garaeBbaegi() {
        let gi = garaeIdx
        guard var g = gil, gi >= 0, gi < g.marks.count, var a = g.marks[gi].garaeMok, !a.isEmpty else { return }
        a.removeLast(); g.marks[gi].garaeMok = a; g.marks[gi].garae = a.map { "\($0.si)시 쪽 \($0.gal)" }.joined(separator: ", "); gil = g; jeojang()
        self.eum(.dingdong); Jindong.hagi("long")
        allim = "방금 넣은 갈래를 뺐습니다."
    }

    func garaeKkeut() {
        guard garaeIdx >= 0 else { return }
        let n = (gil?.marks.indices.contains(garaeIdx) == true ? gil?.marks[garaeIdx].garaeMok?.count : 0) ?? 0
        garaeKi = nil; garaeSi = 0
        self.eum(.dingdong); Jindong.hagi("short")
        allim = "갈래 \(n)개를 넣었습니다. 이어 걸어 주십시오."
        self.malgi(allim, .annae)
    }

    /// 말로 넣기 — 「2시 엘리베이터, 9시 쪽 내려가는 계단」 여러 갈래를 한 번에. 넣은 수
    @discardableResult private func garaeMalBadeum(_ t: String) -> Int {
        let su = ["한": 1, "두": 2, "세": 3, "네": 4, "다섯": 5, "여섯": 6, "일곱": 7, "여덟": 8, "아홉": 9, "열": 10, "열한": 11, "열두": 12]
        let num = "(1[0-2]|[1-9]|열두|열한|열|아홉|여덟|일곱|여섯|다섯|네|세|두|한)"
        guard let re = try? NSRegularExpression(pattern: num + "\\s*시\\s*(?:방향|쪽|방면)?\\s*(?:(?:으로|에|은|는)\\s+)?([^,]*?)(?=\\s*" + num + "\\s*시|,|$)") else { return 0 }
        let ns = t as NSString
        var n = 0
        for m in re.matches(in: t, range: NSRange(location: 0, length: ns.length)) {
            let a = ns.substring(with: m.range(at: 1))
            guard let si = Int(a) ?? su[a] else { continue }
            let gal = ns.substring(with: m.range(at: 2)).trimmingCharacters(in: CharacterSet(charactersIn: " ."))
            if gal.isEmpty { garaeSi = si; continue }
            garaeNeoki(si, gal, mal: t); n += 1
        }
        return n
    }

    /// 갈래 「말로 넣기」 단추
    func malloGarae() {
        guard garaeIdx >= 0, !malDeutneun else { return }
        if JabongMalgeotgi.shared.kyeojim { allim = garaeSi > 0 ? "\(garaeSi)시 쪽에 있는 것을 말씀하십시오." : "몇 시 쪽에 무엇이 있는지 말씀하십시오."; Jindong.hagi("short"); return }   // 2.505.0 이미 듣고 있음
        guard MalDeutgi.heorakItda else { MalDeutgi.heorak { ok in if ok { self.malloGarae() } }; return }
        malDeutneun = true
        self.eum(.deutgi)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            let ok = MalDeutgi.shared.myeongryeong(gidarim: 8) { [weak self] alts in
                guard let self = self else { return }
                self.malDeutneun = false
                if JabongNokeum.shared.dolda { MalDeutgi.shared.swigi() } else { MalDeutgi.shared.meomchugi() }
                let raw = (alts.first ?? "").trimmingCharacters(in: .whitespaces)
                if raw.isEmpty { self.malgi("말씀이 들리지 않았습니다. 다시 눌러 주십시오.", .annae); return }
                if self.garaeMalBadeum(raw) == 0 {
                    if self.garaeSi > 0 { self.garaeNeoki(self.garaeSi, raw, mal: raw) } else { self.malgi("몇 시 쪽인지 함께 말씀해 주십시오.", .annae) }
                }
            }
            if !ok { self.malDeutneun = false; self.malgi("지금은 마이크를 열지 못했습니다. 단추로 넣어 주십시오.", .annae) }
        }
    }

    /// 이 역의 승강기 이름 — 갈래 단추용(서울교통공사 자료, yudo.php seunggangi)
    func yeokGaraeBatgi(_ yeok: String) {
        let y = yeok.hasSuffix("역") ? String(yeok.dropLast()) : yeok
        guard !y.isEmpty else { yeokGarae = []; return }
        Task { @MainActor in
            guard let d = try? await Tongsin.shared.getSae("/jeom/yudo.php", ["a": "seunggangi", "yeok": y]),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
            var l: [String] = []
            for (k, nm) in [("elevator", "엘리베이터"), ("escalator", "에스컬레이터")] {
                for s0 in (o[k] as? [String]) ?? [] {
                    var bon = s0.components(separatedBy: "-").dropFirst().joined(separator: "-")
                    bon = bon.components(separatedBy: " (").first ?? bon
                    bon = bon.components(separatedBy: "#").first ?? bon
                    if bon.hasPrefix(y) { bon = String(bon.dropFirst(y.count)) }
                    if bon.hasPrefix("("), let e = bon.firstIndex(of: ")") { bon = String(bon[bon.index(after: e)...]) }
                    bon = bon.trimmingCharacters(in: .whitespaces)
                    if !bon.isEmpty { let n = "\(bon) \(nm)"; if !l.contains(n) { l.append(n) } }
                }
            }
            self.yeokGarae = Array(l.prefix(12))
            // 승강기 자료에 적힌 문 번호 — 카메라가 읽은 번호를 맞대 봄
            var mun = Set<String>()
            if let re = try? NSRegularExpression(pattern: "(?<![0-9])(10|[1-9])-([1-4])(?![0-9])") {
                for k in ["elevator", "escalator"] { for s0 in (o[k] as? [String]) ?? [] {
                    let ns = s0 as NSString
                    for m in re.matches(in: s0, range: NSRange(location: 0, length: ns.length)) { mun.insert(ns.substring(with: m.range)) }
                } }
            }
            self.yeokSeungMun = mun
        }
    }
    /// 2.44.0 역 안에서 승강장 표시를 남기면 — 화면 쪽이 문 번호 저절로 읽기를 켬
    var seungGangjang: (() -> Void)?

    /// 받아쓴 말 하나 — apCho 초 앞(말을 시작한 때)의 걸음 자리에 남김
    // MARK: 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) — 그리는 화면 맨 위 「방금 들은 말」 확인 칸
    //   봉사자가 말하거나 누른 것을 그 자리에서 보고(들은 말 그대로·무엇으로 남겼는지), 바로 밑 단추로 빼거나 고침
    @Published private(set) var deureunMal = ""
    @Published private(set) var deureunGyeol = ""
    @Published private(set) var deureunMotalm = false
    private var deureunJari: GrJari?
    /// 방금 남긴 표시 — 자리 번호가 아니라 그 표시의 걸음·때·이름으로 붙듦
    @Published private var banggeumKi: (t: Int, st: Int, name: String)?
    private var banggeumJari: GrJari?
    private func marksKi() -> [String] { (gil?.marks ?? []).map { "\($0.t)|\($0.st)|\($0.name)" } }
    private var banggeumIdx: Int {
        guard let k = banggeumKi, let g = gil else { return -1 }
        return g.marks.lastIndex(where: { $0.t == k.t && $0.st == k.st && $0.name == k.name }) ?? -1
    }
    /// 방금 남긴 표시 이름(아직 남아 있을 때만)
    var banggeumIreum: String? { banggeumIdx >= 0 ? banggeumKi?.name : nil }
    private func saeBanggeum(_ ap: [String], _ mal: String, _ jari: GrJari?, gochim: Bool = false) {
        let apS = Set(ap)
        guard let g = gil, let sae = g.marks.last(where: { !apS.contains("\($0.t)|\($0.st)|\($0.name)") }) else { return }
        banggeumKi = (sae.t, sae.st, sae.name); banggeumJari = jari; deureunMal = mal; deureunMotalm = false; deureunJari = nil
        deureunGyeol = (gochim ? "고쳤습니다 — " : "") + "「\(sae.name)」 표시로 남겼습니다."
    }
    private func deureunBiugi() { malMode = 0; deureunMal = ""; deureunGyeol = ""; deureunMotalm = false; deureunJari = nil; banggeumKi = nil; banggeumJari = nil }

    /// 지금 열려 있는 짝의 끝 단추 이름과 종류 — 화면에 지금 상황 단추로 먼저 내밈
    var yeolinJjak: (kkeut: String, jong: String)? {
        guard let o = openPair, let j = JeomGeurigi.PAIR[o.name] else { return nil }
        return (j.end, j.kind)
    }

    /// 큰 단추·펼치기 단추로 남길 때 — 확인 칸에 「방금 남긴 것」으로 보임
    func danchuPyosi(_ name: String) {
        let ap = marksKi()
        let p: GrJari? = (sangtae == .georeum && gil != nil) ? jigeumJari() : nil
        pyosi(name, jari: p)
        saeBanggeum(ap, "", p)
    }

    /// 방금 남긴 표시를 조용히 뺌 — 뺀 이름
    @discardableResult private func banggeumBbae() -> String? {
        let i = banggeumIdx
        guard i >= 0, let nm = gil?.marks[i].name else { return nil }
        if openPair?.idx == i { openPair = nil }   // 연 짝의 시작을 뺐으면 짝도 닫음
        if nakOpen?.idx == i { nakOpen = nil }
        if gubeunOpen?.idx == i { gubeunOpen = nil }
        pyosiBbaegi(i); jeojang()
        banggeumKi = nil
        Girok.shared.namgi("jb_banggeum_bbaegi", ["name": nm])
        return nm
    }

    /// 확인 칸 「방금 것 빼기」
    func banggeumBbaegi() {
        guard let nm = banggeumBbae() else { alrigi("뺄 표시가 없습니다."); return }
        self.eum(.dingdong); Jindong.hagi("long")
        deureunGyeol = "「\(nm)」 표시를 뺐습니다."; allim = deureunGyeol
    }

    /// 확인 칸 「들은 말 그대로 표시로 남기기」
    func motalmNamgigi() {
        guard deureunMotalm, !deureunMal.isEmpty, sangtae == .georeum else { return }
        let ap = marksKi(); let p = deureunJari; let mal = deureunMal
        jjalge = true
        pyosi(String(mal.prefix(20)), jari: p, malo: true)
        jjalge = false
        self.eum(.dingdong); Jindong.hagi("short")
        saeBanggeum(ap, mal, p)
    }

    private func malgeotgiCheori(_ alts: [String], apCho: Double) {
        guard sangtae == .georeum, let g = gil else { return }
        let z = MalSajeon.ttuk(alts.first ?? "")
        guard !z.isEmpty else { return }
        let tt = chobun - Int(apCho.rounded())
        let p = g.pts.last(where: { $0.t <= tt && $0.cut == nil }) ?? jigeumJari()
        // 다음 판 — 확인 칸 「말로 다시 고치기」·「계단 칸 수 말하기」를 누른 뒤 들린 말
        if malMode != 0 { let md = malMode; malMode = 0; malModeCheori(md, alts, md == 1 ? (banggeumJari ?? deureunJari ?? p) : p); return }
        // 2.505.0 화면으로 여쭌 것(꺾임 여쭙기)에 말로 답함
        if mureum != nil && z.count <= 6 {
            if z.hasPrefix("아니") || z.hasPrefix("아뇨") { dap(false); return }
            if ["네", "예", "응", "맞", "그래"].contains(where: { z.hasPrefix($0) }) { dap(true); return }
        }
        // 다음 판 — 「여기가 끝」·「다 걸었습니다」 말로도 마침
        if z.count <= 10 && (z.hasPrefix("여기가끝") || z.hasPrefix("다걸었")) { kkeut(); return }
        // 다음 판 갈래 넣기 중 — 「2시 엘리베이터, 9시 내려가는 계단」 「다 넣었습니다」 「아니야」(방금 갈래 빼기)
        if garaeIdx >= 0 {
            if z.hasPrefix("다넣었") || z.hasPrefix("갈래다") || z.hasPrefix("끝") { garaeKkeut(); return }
            if z.count <= 6 && (z.hasPrefix("아니") || z.hasPrefix("취소") || z.hasPrefix("빼")) { garaeBbaegi(); return }
            let raw = (alts.first ?? "").trimmingCharacters(in: .whitespaces)
            if garaeMalBadeum(raw) > 0 { return }
            if garaeSi > 0 && !raw.isEmpty { garaeNeoki(garaeSi, raw, mal: raw); return }
        }
        if z.count <= 6 && (z.hasPrefix("아니") || z.hasPrefix("취소") || z.hasPrefix("지워") || z.hasPrefix("잘못")) {
            // 2.43.0 폰이 30초 안에 저절로 찾은 꺾임이 말로 남긴 것보다 나중이면 그것을 뺌
            if let jm = jadongMa, Date().timeIntervalSince(jm) < 30 {
                let ago = Int(Date().timeIntervalSince(jm))
                let maMalo = g.marks.filter { $0.malo == true }.map { $0.t }.max() ?? -1
                if maMalo < 0 || chobun - maMalo > ago {
                    self.eum(.dingdong); Jindong.hagi("long")
                    jadongBbaegi()
                    return
                }
            }
            if let i = g.marks.lastIndex(where: { $0.malo == true && chobun - $0.t <= 30 }) {
                let nm = g.marks[i].name
                pyosiBbaegi(i); jeojang()
                self.eum(.dingdong); Jindong.hagi("long")
                Girok.shared.namgi("jb_malgeotgi_bbaegi", ["name": nm])
                allim = "\(nm) 표시를 뺐습니다."
                deureunMal = (alts.first ?? "").trimmingCharacters(in: .whitespaces); deureunGyeol = allim; deureunMotalm = false   // 다음 판 확인 칸
            }
            return
        }
        // 다음 판 — 「16, 16, 13 계단」 「계단 세 칸」
        let raw0 = (alts.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let ap0 = marksKi()
        if gyedanMalBadeum(raw0, p) {
            if marksKi().count > ap0.count { saeBanggeum(ap0, raw0, p) } else { deureunMal = raw0; deureunGyeol = allim; deureunMotalm = false }
            return
        }
        guard let ireum = JeomGeurigi.malChatgi(alts) else {
            if gil?.malgirok == nil { gil?.malgirok = [] }
            gil?.malgirok?.append(GrMalgirok(t: p.t, st: p.st, mal: String(raw0.prefix(80))))
            jeojang()
            // 다음 판 확인 칸 — 알아듣지 못한 말도 화면 맨 위에 그대로 보임(말 기록에만 적음, 고르면 표시로)
            deureunMal = raw0; deureunGyeol = "표시로 알아듣지 못해 말 기록에만 적었습니다."; deureunMotalm = true; deureunJari = p
            return
        }
        JabongMalgeotgi.shared.bulKyeogi(JeomGeurigi.bulDanchu(ireum))
        self.eum(.dingdong); Jindong.hagi("short")
        Girok.shared.namgi("jb_malgeotgi_pyosi", ["name": ireum])
        let n0 = gil?.marks.count ?? 0
        jjalge = true
        pyosi(ireum, jari: p, malo: true)
        jjalge = false
        saeBanggeum(ap0, raw0, p)   // 다음 판 확인 칸
        // 표시가 남지 않은 까닭(짝이 없음 등)은 말로 알림
        if (gil?.marks.count ?? 0) == n0 && !allim.isEmpty { self.malgi(allim, .annae) }
    }

    /// 2.3.0 몸 센서 켜기 — 이어 그리기면 앞에서 센 걸음과 돈 각도에 이어 셈
    private func momKyeogi() {
        let ms = MomSensor.shared
        ms.nopiMutgi = { [weak self] in self?.ralt }
        ms.georeumNal = { [weak self] g in
            guard let self = self, self.sangtae == .georeum, self.gil != nil else { return }
            if self.gil?.gs == nil { self.gil?.gs = [] }
            self.gil?.gs?.append(g)
        }
        ms.nachimbanNeogi(WichiEngine.shared.nachimban)
        let n0 = gil?.gs?.last?.n ?? 0
        let dol0 = gil?.pts.last(where: { $0.dg != nil })?.dg ?? 0
        ms.kyeogi(n0: n0, dol0: dol0, heureun: Date().timeIntervalSince(gil?.sijak ?? Date()))
    }

    // MARK: 시작·멈춤·끝

    /// 그리기 시작 — 보폭이 있어야 함
    func sijak(chulbal: String = "", yeok: GrYeok? = nil, dochak: String = "") {
        // 2.10.0 표시마다 짧게 말 남기기 — 마이크 허락을 처음 한 번 여쭘(허락이 없어도 그리기는 됨)
        if TomakNokeum.kyeojim && AVAudioSession.sharedInstance().recordPermission == .undetermined {
            AVAudioSession.sharedInstance().requestRecordPermission { ok in if ok { DispatchQueue.main.async { if self.sangtae == .georeum { self.maikSaero() } } } }
        }
        guard Seoljeong.shared.bopok > 0.2, Seoljeong.shared.bopokJaem else {
            alrigi("먼저 보폭을 재 주십시오. 점지도의 걸음 수가 정확하려면 그리시는 분의 보폭이 꼭 있어야 합니다.")
            return
        }
        let s = Seoljeong.shared
        gil = GrGil(id: "JB" + String(Int(Date().timeIntervalSince1970)), sijak: Date(), kkeut: nil, from: "", to: "",
                    bopok: s.bopok, bopokMode: s.bopokMode, beonho: JabongNae.shared.beonho, pts: [], marks: [],
                    georeum: 0, olim: false, meomchum: false, gs: [], gigi: MomSensor.gigiJeongbo())
        gil?.bopokGeunwon = JabongBopok.geunwon; gil?.bopok3 = JabongBopok.sebeon; gil?.neungryeok = JabongNeungryeok.salpigi()   // 2.42.0
        if let y = yeok { gil?.yeok = y; if !dochak.isEmpty { gil?.to = String(dochak.prefix(40)) } }   // 2.44.0 (자봉 6단계) 지하철역 안
        stGijun = WichiEngine.shared.georeumSu
        openPair = nil
        nakOpen = nil
        kkeokJaegi = nil; jaenKkeok = nil; gubeunOpen = nil   // 2.34.0
        deureunBiugi()   // 다음 판 확인 칸
        rideMode = ""
        gilJari = nil
        gilIreum = ""
        mureum = nil
        majimakId = nil
        var cb = chulbal.trimmingCharacters(in: .whitespacesAndNewlines)
        if let b = butak {   // 2.14.0 길손님 부탁 길 — 출발지·도착지 이름을 부탁대로
            gil?.butakId = b.id
            if cb.isEmpty && !Butak.wiseongJari(b.sin) { cb = b.sin }   // 2.21.0 위성 위치로 남긴 출발지는 이름으로 쓰지 않음(출발 자리 주소를 저절로)
            if !b.min.isEmpty { gil?.to = String(b.min.prefix(40)) }
        }
        if butak == nil, let w = bowan {   // 2.21.0 보완하기 — 출발지·도착지 이름을 보완 부탁과 같게
            if cb.isEmpty { cb = w.from }
            if !w.to.isEmpty { gil?.to = String(w.to.prefix(40)) }
        }
        if !cb.isEmpty { gil?.from = String(cb.prefix(40)) }   // 2.11.0 봉사자가 넣은 출발지 이름이 먼저
        sangtae = .georeum
        dolligi()
        momKyeogi()
        maikKyeogi()   // 2.41.0
        Girok.shared.namgi("jb_geurigi_sijak", ["id": gil?.id ?? ""])
        if let y = yeok {   // 2.44.0 역 안 — 시작 안내를 역 안 것으로
            Girok.shared.namgi("jb_yeok_sijak", ["yeok": y.ireum, "tomak": y.toMak])
            yeokGaraeBatgi(y.ireum)   // 다음 판 — 갈래 단추에 이 역 승강기 이름
            // 다음 판 — 역 안은 걷기 시작부터 카메라(장면·문 번호·동영상), 말하며 걷기로 마이크를 쓰면 동영상은 소리 없이
            if JabongMunBeonho.sseunda, let id = gil?.id { JabongMunBeonho.shared.kyeogiAnnae(gilId: id, soriDo: !JabongMalgeotgi.sseunda && !TomakNokeum.kyeojim, sonEuro: false) }
            alrigiMal("\(cb)에서 시작합니다. 다 걸으신 자리에서 여기가 끝을 누르시면 그 자리가 도착이 됩니다. 걷기 시작했습니다. 역 안은 위성이 닿지 않아 걸음과 회전 센서, 높이로만 그립니다. 폰을 가슴 앞에 바로 들고 평소 걸음으로 걸으십시오. 개찰구, 계단, 에스컬레이터, 엘리베이터에 닿는 순간 표시를 남겨 주십시오. 승강장에서는 가장자리 쪽으로 걷지 마시고 점자블록 안쪽으로 걸어 주십시오." + (JabongMalgeotgi.shared.kyeojim ? " 마이크가 켜졌습니다. 단추에 적힌 말로 말씀하셔도 표시가 남습니다." : ""))
        } else {
        alrigiMal((butak.map { "길손님 부탁 길, \(Butak.wiseongJari($0.sin) ? "출발 자리" : $0.sin)에서 \($0.min)까지 그립니다. " } ?? (bowan.map { "보완 길, \($0.from)에서 \($0.to)까지 다시 그립니다. " } ?? "")) + "걷기 시작했습니다. 평소 걸음으로 걸으시고, 꺾이는 곳과 계단, 건널목, 문에 닿는 순간 표시를 남겨 주십시오." + (JabongMalgeotgi.shared.kyeojim ? " 마이크가 켜졌습니다. 단추에 적힌 말로 말씀하셔도 표시가 남습니다." : ""))
        }
        // 출발한 자리 주소를 저절로 적음 — 2.11.0 봉사자가 이름을 넣었으면 그대로 둠
        if cb.isEmpty, let w = WichiEngine.shared.jigeum {
            Task {
                let j = await Chatgi.juso(w.lat, w.lon)
                await MainActor.run {
                    guard let j = j, (self.gil?.from ?? "").isEmpty else { return }
                    self.gil?.from = j
                    self.malgi("출발한 자리는 \(j)입니다.", .jeongbo)
                }
            }
        }
        jeojang()
        mitAllimDoen = []
        mitBatgiSijak()   // 2.20.0 부탁 길이면 AI 밑그림을 받아 꺾는 곳을 미리 알림
    }

    /// 2.20.0 AI 밑그림 받기 — 부탁 길(도착 좌표가 있을 때)만, 지금 자리에서
    private func mitBatgiSijak() {
        guard let mok = JeomGeurigi.butakMok, let w = WichiEngine.shared.jigeum, let id = gil?.id else { return }
        Task {
            let m = await JbMitgeurim.batgi(w.lat, w.lon, mok.0, mok.1)
            await MainActor.run {
                guard let m = m, self.gil?.id == id else { return }
                self.gil?.mit = m
                self.jeojang()
                Girok.shared.namgi("jb_mit_batgi", ["geori": m.geori, "kkeok": m.kkeok.count])
                let h = WichiEngine.shared.nachimban
                self.malgi(JbMitgeurim.mal(m, banghyang: h) + (JbMitgeurim.allimKyeojim ? " 꺾는 곳 15미터 앞에서 한 번씩 미리 알려 드립니다." : ""), .jeongbo)
            }
        }
    }

    /// 2.20.0 걷는 동안 밑그림 꺾는 곳 15미터 앞 한 번 알림
    private func mitBoda() {
        guard JbMitgeurim.allimKyeojim, rideMode.isEmpty, mureum == nil, let m = gil?.mit, !m.kkeok.isEmpty,
              let w = WichiEngine.shared.jigeum, Date().timeIntervalSince(w.ttae) < 5, w.ochae <= 25 else { return }
        for (i, k) in m.kkeok.enumerated() where !mitAllimDoen.contains(i) {
            let d = WichiEngine.geori(w.lat, w.lon, k.lat, k.lon)
            guard d <= 15 else { continue }
            // 앞 꺾는 곳을 건너뛰었으면 함께 알린 것으로
            for j in 0...i { mitAllimDoen.insert(j) }
            Girok.shared.namgi("jb_mit_allim", ["i": i, "m": Int(d)])
            self.malgi("밑그림으로는 약 \(max(5, Int(d.rounded())))미터 앞에서 \(k.sigye)시 방향으로 꺾습니다. 실제 길을 보고 꺾이는 그 자리에서 표시해 주십시오.", .jeongbo)
            return
        }
    }

    /// 2.20.0 다 걸은 뒤 밑그림과 견주기 — 부탁 길이 아니면 출발과 도착 자리로 밑그림을 받아 견줌(막지 않음)
    private func mitGyeonjugi(_ id: String) {
        guard let g = geurinGil.first(where: { $0.id == id }) else { return }
        let jj = g.pts.filter { $0.lat != nil && ($0.acc ?? 99) <= 30 }
        guard g.mit != nil || jj.count >= 2 else { return }
        Task {
            var m = g.mit
            if m == nil, let a = jj.first, let b = jj.last, WichiEngine.geori(a.lat!, a.lon!, b.lat!, b.lon!) >= 30 {
                m = await JbMitgeurim.batgi(a.lat!, a.lon!, b.lat!, b.lon!)
            }
            guard let mm = m else { return }
            let (e, p) = JbMitgeurim.gyeonjugi(g, mm)
            await MainActor.run {
                guard let i = self.geurinGil.firstIndex(where: { $0.id == id }) else { return }
                self.geurinGil[i].mit = mm
                self.geurinGil[i].mitEotgan = e
                self.geurinGil[i].mitPajim = p
                self.mokJeojang()
                Girok.shared.namgi("jb_mit_gyeonjum", ["id": id, "eotgan": e.count, "pajim": p.count])
                self.malgi(JbMitgeurim.gyeolgwaMal(e, p), .jeongbo)
            }
        }
    }

    /// 2.20.0 어긋난 구간의 까닭 적기
    func kkadakJeokgi(_ id: String, _ k: Int, _ t: String) {
        guard let i = geurinGil.firstIndex(where: { $0.id == id }), k < (geurinGil[i].mitEotgan?.count ?? 0) else { return }
        geurinGil[i].mitEotgan?[k].kkadak = t
        mokJeojang()
        Girok.shared.namgi("jb_mit_kkadak", ["id": id, "k": k])
        alrigi("까닭을 남겼습니다. \(t). 올리실 때 협회 점검에 함께 갑니다.")
    }

    func jamkkan() {
        guard sangtae == .georeum else { return }
        jaegiMatgi()   // 2.34.0 멈추면 회전 센서 누계가 새로 시작되므로 재던 것을 먼저 마무리
        TomakNokeum.shared.dakgi()
        maikKkeugi()   // 2.41.0
        sangtae = .meomchum
        meomchumSt0 = WichiEngine.shared.georeumSu
        mureum = nil
        meomchugi()
        MomSensor.shared.kkeugi()
        gil?.meomchum = true
        jeojang()
        alrigi("잠깐 멈췄습니다. 이어 걸으실 때 다시 걷기를 눌러 주십시오. 멈춘 동안의 걸음은 세지 않습니다.")
    }

    func dasiGeotgi() {
        guard sangtae == .meomchum, gil != nil else { return }
        // 멈춘 동안 센 걸음은 빼고, 앱이 다시 켜졌으면 저장해 둔 걸음에서 이어 셈
        if meomchumSt0 > 0 {
            stGijun += max(0, WichiEngine.shared.georeumSu - meomchumSt0)
        } else {
            stGijun = WichiEngine.shared.georeumSu - (gil?.georeum ?? 0)
        }
        meomchumSt0 = 0
        sangtae = .georeum
        gil?.meomchum = false
        var p = jigeumJari()
        p.cut = 1   // 멈췄다 이은 자리 — 이 사이는 이어 그리지 않음(웹과 같음)
        gil?.pts.append(p)
        dolligi()
        momKyeogi()
        maikKyeogi()   // 2.41.0
        alrigi("다시 걷습니다. 지금까지 \(georeum)걸음입니다.")
    }

    /// 다 걸었습니다
    func kkeut() {
        maikKkeugi()   // 2.41.0
        JabongMunBeonho.shared.kkeugi(); garaeKi = nil; garaeSi = 0; deureunBiugi()   // 2.44.0 — 다음 판: 동영상은 마무리 뒤 와이파이에서 올림
        TomakNokeum.shared.dakgi()
        jaegiMatgi()   // 2.34.0 재던 꺾임·열린 굽은 길을 먼저 마무리
        guard var g = gil else { return }
        meomchugi()
        if sangtae == .georeum { g.pts.append(jigeumJari()) }
        // 2.43.0 짝 표시 없애기 — 끝을 남기지 않은 계단·횡단보도는 다 걸은 자리에 끝을 저절로 남김
        var jjakMal = ""
        if let o = openPair, JeomGeurigi.PAIR[o.name]?.ride != true, let last = g.pts.last {
            gil = g
            jjakDatgi(last, iyu: "kkeut")
            if let g2 = gil { g = g2 }
            jjakMal = " \(o.name)의 끝을 다 걸으신 자리로 저절로 남겼습니다. 올리기 전 점검에서 살펴보겠습니다."
        }
        jgHist = []
        MomSensor.shared.kkeugi()
        g.georeum = sangtae == .georeum ? georeum : g.georeum
        g.kkeut = Date()
        // 다음 판 — 역 안은 「여기가 끝」을 찍은 자리가 도착: 마지막 자리 표시로 이름을 붙임
        if var y = g.yeok {
            let kn = JabongYeok.kkeutIreum(g.marks.map { $0.name }, ((y.hoseon ?? "").isEmpty ? "" : (y.hoseon ?? "") + " ") + y.ireum)
            y.dochak = GrYeokJari(jong: "여기가 끝", beon: String(kn.prefix(30)))
            y.toMak = y.chulbal.jong + "→" + kn
            g.yeok = y
            g.to = kn
        }
        g.meomchum = false
        sangtae = .swim
        mureum = nil
        let geori = Int(Double(g.georeum) * g.bopok)
        var mal = "걷기를 마쳤습니다. \(g.georeum)걸음, 약 \(geori)미터, 표시 \(g.marks.count)개입니다."
        // 2.3.0 두 걸음 견주기 — 만보기 걸음과 가속도 걸음이 많이 다르면 알림(1미터 원칙)
        if let n2 = g.gs?.last?.n, g.georeum > 20 {
            let cha = abs(Double(n2 - g.georeum)) / Double(g.georeum)
            mal += cha <= 0.1 ? " 몸 센서로 센 걸음도 \(n2)걸음으로 잘 맞습니다."
                              : " 몸 센서로 센 걸음은 \(n2)걸음이라 차이가 큽니다. 올리기 전 점검에서 살펴보겠습니다."
        }
        mal += jjakMal
        if let o = openPair {
            mal += " \(o.name)의 짝인 \(JeomGeurigi.PAIR[o.name]?.end ?? "끝") 표시가 없습니다. 올리기 전 점검에서 다시 여쭙겠습니다."
        }
        if nakOpen != nil { mal += " 낙상 주의 시작 뒤에 낙상 주의 끝 표시가 없습니다. 길눈은 그 표시부터 열 걸음을 낙상 주의 구간으로 봅니다." }   // 2.19.0
        nakOpen = nil
        kkeokJaegi = nil; jaenKkeok = nil; gubeunOpen = nil   // 2.34.0
        mal += " 그린 길을 협회로 올립니다. 인터넷이 안 되면 폰에 두었다가 이어지는 대로 저절로 올립니다."   // 다음 판 — 저절로 올리기
        openPair = nil
        rideMode = ""
        gil = nil
        geurinGil.insert(g, at: 0)
        mokJeojang()
        majimakId = g.id
        // 2.11.0 함께한 기록판은 올린 길만 셈 — 올리기가 되면 그때 알림
        try? FileManager.default.removeItem(at: JeomGeurigi.jigeumPail)
        Girok.shared.namgi("jb_geurigi_kkeut", ["id": g.id, "georeum": g.georeum, "pyosi": g.marks.count, "jari": g.pts.count])
        alrigi(mal + " " + JeomGeurigi.gilIlgiMal(g), malhagi: true)   // 2.43.0 다 걸은 뒤 남긴 표시를 차례로 읽어 드림
        mitGyeonjugi(g.id)   // 2.20.0
        let oid = g.id
        // 2.502.0 (261207, 이사장님 승인 「1」) 도착지 이름이 없으면 바로 올리지 않고 1분 기다림 — 그사이 「이름 적기」로 적으시면 그 이름으로 올라감
        //   (12-07 도착지가 주소로 올라가 봉사자가 당황). 늦게 적으셔도 올린 뒤 협회 점지도 이름이 함께 바뀜
        let ireumEopseum = g.to.isEmpty
        DispatchQueue.main.asyncAfter(deadline: .now() + (ireumEopseum ? 60 : 1.5)) { self.olligi(oid, jadong: true) }   // 다음 판 — 「다 걸었습니다」를 누르면 저절로 올림
        if ireumEopseum {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                self.malgi("도착지 이름이 없습니다. 1분 안에 그린 길 화면의 이름 적기로 도착지 이름을 적으시면 그 이름으로 올립니다. 늦게 적으셔도 협회 점지도 이름이 함께 바뀝니다.", .jeongbo)
            }
        }
        // 도착한 자리 주소를 저절로 적음
        // 261019 이사장님 승인 「1」 — 도착지 이름을 넣으셨으면 그 이름을 같은 길로 알림(주소는 이름이 없을 때만)
        let id = g.id
        if !g.to.isEmpty {
            self.malgi("도착지는 \(g.to)입니다.", .jeongbo)
        } else if let w = WichiEngine.shared.jigeum {
            Task {
                let j = await Chatgi.juso(w.lat, w.lon)
                await MainActor.run {
                    guard let j = j, let i = self.geurinGil.firstIndex(where: { $0.id == id }), self.geurinGil[i].to.isEmpty else { return }
                    self.geurinGil[i].to = j
                    self.mokJeojang()
                    self.malgi("도착한 자리는 \(j)입니다.", .jeongbo)
                }
            }
        }
    }

    // MARK: 돌리기

    private func dolligi() {
        sigye?.invalidate()
        sigye = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        jeojangSigye?.invalidate()
        jeojangSigye = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.jeojang() }
        if CMAltimeter.isRelativeAltitudeAvailable() {
            gobdo.startRelativeAltitudeUpdates(to: .main) { [weak self] d, _ in
                guard let self = self, let d = d else { return }
                self.ralt = d.relativeAltitude.doubleValue + (self.raltDeoham ?? 0)
            }
        }
        // 앱이 다시 켜져 기압계가 0부터 시작하면 앞의 높이에 이어 붙임
        raltDeoham = gil?.pts.last(where: { $0.ralt != nil })?.ralt
    }
    private var raltDeoham: Double?

    private func meomchugi() {
        sigye?.invalidate(); sigye = nil
        jeojangSigye?.invalidate(); jeojangSigye = nil
        gobdo.stopRelativeAltitudeUpdates()
        ralt = nil
    }

    /// 1초마다 한 자리
    private func tick() {
        guard sangtae == .georeum, gil != nil else { return }
        MomSensor.shared.nachimbanNeogi(WichiEngine.shared.nachimban)
        let p = jigeumJari()
        gil?.pts.append(p)
        gil?.georeum = p.st
        // 물음은 20초 지나면 거둠
        if let m = mureum, Date().timeIntervalSince(m.ttae) > 20 { mureum = nil }
        kkeokJaegiBoda(p)   // 2.34.0 꺾임을 누른 뒤 몸이 돈 각도 재기
        utunBoda(p)         // 다음 판 — 도는 쪽을 말하지 않은 유턴
        gyedanBoda()        // 2.43.0 계단이 끝나면 높이로 알아보고 끝을 저절로
        jariJeomgeom(p)     // 2.43.0 걷는 자리에서 바로 살핌(걸음이 세어지는지)
        // 2.35.0 꺾임·굽은 길 저절로 남기기(처음값 켬). 끄면 예전처럼 꺾임 여쭙기를 켰을 때만 여쭘
        if rideMode.isEmpty && kkeokJaegi == nil && gubeunOpen == nil {
            if JeomGeurigi.kkeokJadong { jadongBoda() }
            // 다음 판 — 꺾이셨습니까 되묻기 없앰(봉사자는 제 길을 앎)   // 2.11.0 계단 여쭙기 없앰, 꺾임 여쭙기는 켰을 때만
        } else { dolGugan = nil; gojeongSu = 0 }
        // 2.39.0 (261126 이사장님 지시) 그리는 동안 위성으로 하던 말을 모두 뺌 — 위성은 출발과 도착 주소를 넣을 때만
        //   (걷는 중 「~에 접어드셨습니다」 길 이름 알림, 밑그림 꺾는 곳 15미터 앞 알림을 하지 않음)
    }

    // MARK: 폰이 먼저 여쭘

    /// 방향이 크게 바뀌면 — 꺾이셨습니까
    private func kkeokimBoda() {
        guard let ps = gil?.pts, ps.count >= 10, mureum == nil,
              Date().timeIntervalSince(majimakMureum) > 15, Date().timeIntervalSince(majimakKkeokim) > 10 else { return }
        let n = ps.count
        let georeumSai = ps[n - 1].st - ps[n - 10].st
        guard georeumSai >= 5 else { return }
        var d: Double
        // 2.3.0 자이로가 있으면 몸이 실제로 돈 각도로 가름(나침반은 쇠붙이 옆에서 틀어짐)
        if let d0 = ps[n - 8].dg, let d1 = ps[n - 1].dg, let dm = ps[n - 4].dg {
            d = d1 - d0
            // 이미 돌고 난 뒤 4초 동안 또 돌고 있으면 아직 도는 중 — 다 돈 뒤에 여쭘
            guard abs(d1 - dm) < abs(d) * 0.7 else { return }
        } else {
            let ap = ps[(n - 10)..<(n - 6)].compactMap { $0.h }
            let dwi = ps[(n - 3)..<n].compactMap { $0.h }
            guard ap.count >= 3, dwi.count >= 2 else { return }
            d = JeomGeurigi.gakCha(JeomGeurigi.pyeonggyun(ap), JeomGeurigi.pyeonggyun(dwi))
        }
        guard abs(d) >= 55 else { return }
        let s = JeomGeurigi.sigye(d)   // 2.10.1 실제로 돈 만큼 시계 방향으로
        let ireum = "\(s)시 방향으로 꺾임"
        yeojjum("\(s)시 방향으로 꺾이셨습니까?", ireum, n - 6)
    }

    /// 여쭙고, 말소리가 끝나면 네·아니오를 한 번 들음 — 단추로도 답할 수 있음
    private func yeojjum(_ mal: String, _ ne: String, _ jariI: Int, jari: GrJari? = nil, malo: Bool = false) {
        majimakMureum = Date()
        TomakNokeum.shared.dakgi()   // 2.10.0 토막을 듣던 귀는 닫고 여쭘
        mureum = Mureum(mal: mal, ne: ne, danchu: "네 — " + ne, jariI: max(0, jariI), ttae: Date(), jari: jari, malo: malo)
        Girok.shared.namgi("jb_mureum", ["ne": ne])
        self.malgi(mal, .annae)
        if !JabongNokeum.shared.dolda { SoriEngine.shared.kkeutnamyeon { [weak self] in self?.neDeutgi() } }   // 2.505.0 모두 녹음 중에는 다음에 들리는 네·아니오로 받음
    }

    private func neDeutgi() {
        guard mureum != nil, sangtae == .georeum, MalDeutgi.heorakItda, !malDeutneun, !TomakNokeum.shared.nokeumJung else { return }
        malDeutneun = true
        let ok = MalDeutgi.shared.myeongryeong(gidarim: 5) { [weak self] alts in
            guard let self = self else { return }
            self.malDeutneun = false
            if JabongNokeum.shared.dolda { MalDeutgi.shared.swigi() } else { MalDeutgi.shared.meomchugi() }
            guard self.mureum != nil else { return }
            let z = alts.map { MalSajeon.ttuk($0) }
            if z.contains(where: { $0.hasPrefix("아니") || $0.hasPrefix("아뇨") || $0 == "no" }) { self.dap(false); return }
            if z.contains(where: { $0.hasPrefix("네") || $0.hasPrefix("예") || $0.hasPrefix("응") || $0.hasPrefix("맞") || $0.hasPrefix("그래") }) { self.dap(true); return }
        }
        if !ok { malDeutneun = false }
    }

    /// 물음에 답함
    func dap(_ ne: Bool) {
        guard let m = mureum else { return }
        mureum = nil
        if ne {
            let ps = gil?.pts ?? []
            let jari = m.jari ?? (m.jariI < ps.count ? ps[m.jariI] : nil)
            pyosi(m.ne, jari: jari, malo: m.malo, mureum: !m.malo)
        } else {
            Girok.shared.namgi("jb_mureum_ani", ["ne": m.ne])
            alrigi("알겠습니다. 남기지 않았습니다.")
        }
    }

    // MARK: 표시

    /// 표시 남기기 — jari 가 있으면 그 자리(물음·말로 표시), 없으면 지금 자리
    func pyosi(_ name0: String, jari: GrJari? = nil, malo: Bool = false, mureum mu: Bool = false) {
        let name = JabongYeok.pyosiIreum(name0)   // 2.44.0 역 안 단추 「개찰구」는 길눈이 알던 「지하철 개찰구」로
        guard gil != nil else { alrigi("걷기를 시작한 뒤에 눌러 주십시오."); return }
        guard sangtae == .georeum else { alrigi("지금은 잠깐 멈춤입니다. 다시 걷기를 먼저 눌러 주십시오."); return }
        let p = jari ?? jigeumJari()
        var m = GrPyosi(t: p.t, st: p.st, name: name)
        m.h = p.h; m.lat = p.lat; m.lon = p.lon; m.acc = p.acc
        if malo { m.malo = true }
        if mu { m.mureum = true }
        if name.hasSuffix("꺾임") { majimakKkeokim = Date() }
        mureum = nil
        TomakNokeum.shared.dakgi()   // 2.10.0 앞 표시의 토막을 듣는 중이면 닫음
        defer { jeojang() }
        let st = m.st
        var tomakHal = !JabongMalgeotgi.shared.kyeojim && !JabongNokeum.shared.dolda   // 2.41.0 말하며 걷기 중에는 귀를 토막 녹음에 넘기지 않음
        defer { if tomakHal { tomakYeolgi(name, st: st) } }   // 2.10.0 안내 말이 끝나면 짧게 귀를 엶

        // 2.43.0 (자봉 4단계) 짝 표시 없애기 — 계단·횡단보도 끝을 잊고 다른 표시를 남기면 그 자리에 끝을 저절로 남김
        //   다음 판 — 계단은 높이(기압)를 잴 수 있으면 다른 표시(쉼터의 꺾임·유턴 등)로 닫지 않음
        if let o = openPair, name != JeomGeurigi.PAIR[o.name]?.end, !(JeomGeurigi.PAIR[o.name]?.kind == "계단" && nopiItda) { jjakDatgi(p, iyu: "daeum") }
        // 2.43.0 꺾임 먼저 찾기 — 폰이 방금(20초 안) 저절로 찾은 꺾임이 있으면, 꺾임을 누르거나 말하신 것은 그 꺾임이 맞다는 확인으로 받음
        if name == "꺾임" || name.hasSuffix("방향으로 꺾임"), let jm = jadongMa, Date().timeIntervalSince(jm) < 20, jadongMaSt.count == 1,
           let i = gil?.marks.firstIndex(where: { $0.jadong == true && $0.st == jadongMaSt[0] }) {
            tomakHal = false
            let ap = gil?.marks[i].name ?? ""
            if name != "꺾임" { gil?.marks[i].name = name }
            gil?.marks[i].hwagin = true
            if malo { gil?.marks[i].malo = true }
            jadongMa = nil; jadongMaSt = []
            Girok.shared.namgi("jb_jadong_hwagin", ["ap": ap, "name": gil?.marks[i].name ?? ""])
            alrigi(name == "꺾임" || name == ap ? "폰이 찾은 \(ap)이 맞다고 담았습니다." : "폰이 찾은 꺾임을 \(name)으로 고쳤습니다.")
            return
        }

        // 2.34.0 (261025-I28, 이사장님 승인 2026-10-25 — 박재욱 현장영상해설사 물음) 꺾임은 단추 하나 —
        //   누르는 순간 자리만 찍고, 몇 시 방향인지는 몸이 다 돈 뒤 폰의 회전 센서(없으면 나침반)로 재서 정함. 위성은 쓰지 않음
        if name == "꺾임" {
            tomakHal = false
            if let kj = kkeokJaegi { kkeokJaegiKkeut(kj, p: p, gangje: true) }
            let ps = gil?.pts ?? []
            let ap = ps.count >= 3 ? ps[ps.count - 3] : p   // 누르기 2초쯤 앞 — 누르기 전에 이미 돌기 시작했어도 처음부터 잼
            m.kind = "꺾임"
            gil?.marks.append(m)
            kkeokJaegi = ((gil?.marks.count ?? 1) - 1, ap.dg ?? p.dg, ap.h ?? p.h, Date(), p.dg, p.h, Date())
            alrigi("꺾임. 그대로 돌아서 걸어 주십시오. 몸이 돈 만큼 재서 몇 시 방향인지 알려 드립니다.")
            return
        }
        // 2.34.0 폰이 잰 꺾임을 곧바로 말로 고치심(「2시」 등) — 새로 남기지 않고 고침
        if malo, name.hasSuffix("방향으로 꺾임"), let jk = jaenKkeok, Date().timeIntervalSince(jk.t) < 30, jk.idx < (gil?.marks.count ?? 0) {
            tomakHal = false
            gil?.marks[jk.idx].name = name
            gil?.marks[jk.idx].malo = true
            jaenKkeok = nil
            Girok.shared.namgi("jb_kkeok_gochim", ["name": name])
            alrigi("\(name)으로 고쳤습니다.")
            return
        }
        // 2.34.0 굽은 길 — 몇 걸음에 걸쳐 둥글게 돌아가는 길. 시작과 끝 사이에 몸이 돈 각도와 걸음을 폰이 잼
        if name == "굽은 길 시작" {
            if gubeunOpen != nil {
                tomakHal = false
                alrigi("이미 굽은 길 안입니다. 굽은 길이 끝나 곧장 가게 되는 곳에서 굽은 길 끝을 눌러 주십시오.")
                return
            }
            m.kind = "굽은 길"
            gil?.marks.append(m)
            gubeunOpen = ((gil?.marks.count ?? 1) - 1, p.dg, p.h, st, m.lat, m.lon)
            alrigi("굽은 길 시작을 남겼습니다. 길을 따라 걸으시다가 굽은 길이 끝나 곧장 가게 되는 곳에서 굽은 길 끝을 눌러 주십시오."
                   + (TomakNokeum.kyeojim ? " 굽은 길의 모습이나 손과 지팡이로 알 수 있는 것을 한마디로 말씀해 주십시오." : ""))
            return
        }
        if name == "굽은 길 끝" {
            tomakHal = false
            guard let go = gubeunOpen else {
                alrigi("굽은 길 시작 표시가 없습니다. 굽은 길이 시작되는 곳에서 먼저 굽은 길 시작을 눌러 주십시오.")
                return
            }
            gubeunMatgi(go, p: p, m: m)
            return
        }

        // 2.19.0 (261010-I13, 이사장님 승인 2026-10-10) 낙상 주의 구간 — 시작(어느 쪽인지)과 끝을 짝지어 그 사이 걸음과 거리를 시작 표시에 적음.
        //   길눈은 이 구간 앞에서 미리 알리고, 구간 안에서는 위험한 쪽으로 반 걸음만 비켜나도 끌 수 없는 경고로 겹으로 살핌
        if name.hasPrefix("낙상 주의 시작") {
            if let no = nakOpen {
                tomakHal = false
                alrigi("이미 \(no.name) 구간 안입니다. 위험이 끝나는 곳에서 먼저 낙상 주의 끝을 눌러 주십시오.")
                return
            }
            m.kind = "낙상 주의"
            nakOpen = (name, st, m.lat, m.lon, gil?.marks.count ?? 0)
            gil?.marks.append(m)
            alrigi(name + "을 남겼습니다. 위험이 끝나는 곳에서 낙상 주의 끝을 눌러 주십시오.")
            return
        }
        if name == "낙상 주의 끝" {
            if let no = nakOpen {
                let n = st - no.st
                let d = JeomGeurigi.geori(no.lat, no.lon, m.lat, m.lon)
                if no.idx < (gil?.marks.count ?? 0) {
                    gil?.marks[no.idx].cnt = n
                    gil?.marks[no.idx].dist = d
                }
                m.pairOf = no.name; m.kind = "낙상 주의"
                gil?.marks.append(m)
                nakOpen = nil
                alrigi("낙상 주의 구간을 \(n)걸음, 약 \(d)미터로 적었습니다. 길눈이 이 구간을 겹으로 살핍니다.")
                return
            }
            gil?.marks.append(m)
            alrigi("낙상 주의 끝을 눌렀으나 시작 표시가 없습니다. 그냥 표시로만 남깁니다.")
            return
        }
        // 다음 판 — 막다른 길·유턴
        if name == "막다른 길" || name.hasSuffix("유턴") {
            m.kind = name == "막다른 길" ? "막다른 길" : "유턴"
            if name == "유턴", let d = p.dg { utunJae = ((gil?.marks.count ?? 0), d, Date()) }
            gil?.marks.append(m)
            alrigi(name == "막다른 길" ? "막다른 길을 남겼습니다." : "\(name)을 남겼습니다.")
            return
        }
        if name == "되돌아가는 곳" {
            gil?.marks.append(m)
            alrigi("되돌아가는 곳을 남겼습니다. 그 자리에서 돌아서서 이어 걸어 주십시오. 길눈이 이 자리 앞에서 돌아서실 곳을 알려 드립니다.")
            return
        }
        // 시작 표시면 짝을 열어 둠
        // 다음 판 — 계단 안에서 「계단」을 또 들으면 새 계단으로 열지 않음(쉼터 뒤 이어지는 계단은 한 묶음). 방향만 담음
        if let jj = JeomGeurigi.PAIR[name], jj.kind == "계단", let oc = openPair, JeomGeurigi.PAIR[oc.name]?.kind == "계단" {
            if !jj.up.isEmpty { gyedanBanghyang(jj.up, malhan: true) }
            Jindong.hagi("short")
            return
        }
        if let jj = JeomGeurigi.PAIR[name] {
            openPair = (name, st, m.lat, m.lon, gil?.marks.count ?? 0, m.t)
            jjakPi = gil?.pts.count ?? 0
            jjakBaro = false
            m.kind = jj.kind
            if !jj.up.isEmpty { m.up = jj.up }
            if jj.kind == "계단" && !jj.up.isEmpty { m.upMal = jj.up }   // 다음 판 — 센서와 어긋나면 확인 필요
            if jj.ride { m.ride = true; rideMode = jj.kind }
            gil?.marks.append(m)
            alrigi(name + "을 남겼습니다. " + (jj.ride ? "내리실 때 \(jj.end)을 눌러 주십시오. 타고 가시는 동안은 걸음으로 재지 않습니다."
                                                      : (jj.kind == "계단" ? "계단이 끝나 평지를 걸으시면 폰이 높이로 알아보고 계단 끝을 저절로 남깁니다. 끝에서 계단 끝이라고 하셔도 됩니다."
                                                                           : "건너편 인도에 올라서시면 \(jj.end)을 눌러 주십시오. 잊으셔도 다음 표시를 남길 때 저절로 끝을 남깁니다.")))
            return
        }
        // 탈것에서 내림
        if name == "에스컬레이터 내림" || name == "엘리베이터 내림" || name == "지하철 내림" || name == "버스 내림" {
            if let o = openPair, JeomGeurigi.PAIR[o.name]?.ride == true {
                let kk = JeomGeurigi.PAIR[o.name]?.kind ?? ""
                let secs = m.t - o.t
                let dd = JeomGeurigi.geori(o.lat, o.lon, m.lat, m.lon)
                if o.idx < (gil?.marks.count ?? 0) {
                    gil?.marks[o.idx].secs = secs
                    gil?.marks[o.idx].dist = dd
                    gil?.marks[o.idx].ride = true
                }
                m.pairOf = o.name; m.ride = true
                let nopi = nopiCha(p.ralt)   // 2.44.0 탄 자리와 내린 자리의 높이 차
                if let v = nopi, o.idx < (gil?.marks.count ?? 0) { gil?.marks[o.idx].nopi = v }
                gil?.marks.append(m)
                rideMode = ""
                openPair = nil
                if kk == "엘리베이터" || (yeokMode && kk == "에스컬레이터") {
                    alrigi(kk + "에서 내리셨습니다. " + (nopi.map { JabongYeok.nopiMal($0) } ?? "높이는 재지 못했습니다.") +
                           (kk == "엘리베이터" ? " 몇 층에서 내리셨는지 지하 2층처럼 말씀하시거나 다른 표시에서 층을 눌러 주십시오." : ""))
                    return
                }
                var mal = kk + "에서 내리셨습니다. "
                mal += secs >= 60 ? "\(secs / 60)분 \(secs % 60)초" : "\(secs)초"
                mal += " 타셨고, " + (dd >= 1000 ? String(format: "%.1f킬로미터", Double(dd) / 1000) : "\(dd)미터")
                mal += " 오셨습니다. 이 구간은 걸음으로 재지 않고 그대로 적었습니다."
                alrigi(mal)
                return
            }
            rideMode = ""
            gil?.marks.append(m)
            alrigi(name + "을 눌렀으나 탄 자리가 없습니다. 그냥 표시로만 남깁니다.")
            return
        }
        // 끝 표시면 그 사이 걸음과 거리를 셈해 시작 표시에 적음
        if name == "계단 끝" || name == "횡단보도 건너기 끝" {
            if let o = openPair, JeomGeurigi.PAIR[o.name]?.ride != true {
                let n = st - o.st
                let d = JeomGeurigi.geori(o.lat, o.lon, m.lat, m.lon)
                if o.idx < (gil?.marks.count ?? 0) {
                    gil?.marks[o.idx].cnt = n
                    gil?.marks[o.idx].dist = d
                }
                m.pairOf = o.name
                let nopi = JeomGeurigi.PAIR[o.name]?.kind == "계단" ? nopiCha(p.ralt) : nil   // 2.44.0
                if let v = nopi, o.idx < (gil?.marks.count ?? 0) { gil?.marks[o.idx].nopi = v }
                if JeomGeurigi.PAIR[o.name]?.kind == "계단" { mukeumDamgi(kkeutSt: m.st) }   // 다음 판 — 계단 묶음
                gil?.marks.append(m)
                if JeomGeurigi.PAIR[o.name]?.kind == "계단" {
                    alrigi("\(JeomGeurigi.PAIR[o.name]?.up ?? "") 계단이 \(n)칸입니다. " + (yeokMode ? (nopi.map { JabongYeok.nopiMal($0) + " " } ?? "") : "") + "이대로 적습니다. 틀리면 계단 칸수 고치기를 눌러 주십시오.")
                } else {
                    alrigi("횡단보도를 \(n)걸음, 약 \(d)미터 건너셨습니다. 그대로 적었습니다.")
                }
                openPair = nil
                return
            }
            gil?.marks.append(m)
            alrigi(name + "을 눌렀으나 시작 표시가 없습니다. 그냥 표시로만 남깁니다.")
            return
        }
        gil?.marks.append(m)
        // 문은 딱 찍고 두 걸음 앞에서 한 번 더 — 걸음과 거리로 가림(웹과 같음)
        if name == "문" {
            let ms = gil?.marks ?? []
            let jjak = ms.dropLast().last(where: { $0.name == "문" })
            var doem = false
            if let jj = jjak, let la = m.lat, let lo = m.lon, let la2 = jj.lat, let lo2 = jj.lon {
                let dd2 = WichiEngine.geori(la, lo, la2, lo2)
                if dd2 >= 0.3 && dd2 <= 3.5 && (m.st - jj.st) <= 5 && (m.t - jj.t) <= 20 { doem = true }
            } else if let jj = jjak, (m.st - jj.st) >= 1, (m.st - jj.st) <= 5, (m.t - jj.t) <= 20 {
                doem = true   // 위성이 없는 안쪽 — 걸음으로만 가림
            }
            tomakHal = doem   // 문은 두 번째로 찍었을 때만 귀를 엶
            if doem {
                alrigi((jjak?.st ?? 0) <= 10 ? "나오시는 문을 두 번 찍으셨습니다. 되돌아오실 때 이 문 앞으로 안내됩니다."
                                             : "도착하시는 문을 두 번 찍으셨습니다. 이 문은 확실한 문으로 남고, 들어가는 방향까지 함께 남습니다.")
            } else {
                alrigi("문을 남겼습니다. 곧바로 두 걸음 앞으로 가서 문을 한 번 더 눌러 주십시오. 딱 찍고 두 걸음 뒤에 또 찍으셔야 문이 됩니다.")
            }
            return
        }
        // 2.44.0 (자봉 6단계) 역 안 — 갈림길은 갈래와 방향을 여쭘, 승강장에서는 문 번호 저절로 읽기를 켬
        if name == "점자블록 갈림" {   // 2.503.0 (이사장님 승인 2026-12-09 「1」) 바깥 길도 갈래를 넣음
            if let lm = gil?.marks.last { garaeKi = (lm.t, lm.st) }; garaeSi = 0   // 다음 판 — 갈래 넣기 화면으로(시간 제한 없음, 묻지 않음)
            self.eum(.dingdong); Jindong.hagi("short")
            allim = "갈림길을 남겼습니다. 시계 방향을 고르고 갈래를 넣어 주십시오. 말로 2시 엘리베이터, 9시 내려가는 계단처럼 하셔도 됩니다."
            return
        }
        if yeokMode && name == "승강장" { if let f = seungGangjang { f() } else if JabongMunBeonho.sseunda { JabongMunBeonho.shared.kyeogiAnnae() } }
        if !jjalge && !malo { self.eum(.dingdong); Jindong.hagi("short") }   // 다음 판 — 단추로 남기면 말 대신 소리·진동 한 번
        alrigi(name + "을 남겼습니다. 지금까지 \(st)걸음, 표시 \(gil?.marks.count ?? 0)개입니다.")
    }

    /// 2.10.0 표시 안내 말이 끝나면 짧게 귀를 열어 그 자리 모습을 담음(약속 일곱)
    // MARK: 2.34.0 꺾임 재기·굽은 길 (261025-I28)

    /// 1초마다 — 꺾임을 누른 뒤 몸이 다 돌았는지 살펴, 다 돌았으면 몇 시 방향인지 정함
    private func kkeokJaegiBoda(_ p: GrJari) {
        guard var kj = kkeokJaegi else { return }
        let now = Date()
        var dol = false   // 마지막으로 크게 돈 때보다 10도 넘게 더 돌았으면 아직 도는 중
        if let a = p.dg, let b = kj.dgMa { dol = abs(a - b) > 10 }
        else if let a = p.h, let b = kj.hMa { dol = abs(JeomGeurigi.gakCha(b, a)) > 10 }
        if dol { kj.dgMa = p.dg; kj.hMa = p.h; kj.tMa = now; kkeokJaegi = kj }
        let jinan = now.timeIntervalSince(kj.t0), gaman = now.timeIntervalSince(kj.tMa)
        guard (jinan >= 4 && gaman >= 2.5) || jinan >= 12 else { return }
        kkeokJaegiKkeut(kj, p: p)
    }

    /// 꺾임 재기를 마침 — 25도보다 적게 돌았으면 꺾임이 아니므로 지움. gangje 면 말 없이 조용히 마침(멈춤·마침·다음 꺾임)
    private func kkeokJaegiKkeut(_ kj: (idx: Int, dg0: Double?, h0: Double?, t0: Date, dgMa: Double?, hMa: Double?, tMa: Date), p: GrJari, gangje: Bool = false) {
        kkeokJaegi = nil
        guard kj.idx < (gil?.marks.count ?? 0), gil?.marks[kj.idx].name == "꺾임" else { return }
        var d: Double?
        if let a = kj.dg0, let b = p.dg { d = b - a }
        else if let a = kj.h0, let b = p.h { d = JeomGeurigi.gakCha(a, b) }
        guard let dd = d, abs(dd) >= 25 else {
            pyosiBbaegi(kj.idx)
            jeojang()
            Girok.shared.namgi("jb_kkeok_jaem", ["gak": d.map { Int($0.rounded()) } ?? -999, "jium": true])
            if !gangje { alrigi("몸이 돈 각도가 작아 꺾임으로 남기지 않았습니다. 길이 꺾였으면 꺾는 자리에서 다시 눌러 주십시오. 천천히 굽은 길이면 굽은 길 시작과 끝을 써 주십시오.") }
            return
        }
        let s = JeomGeurigi.sigye(dd)
        let ireum = "\(s)시 방향으로 꺾임"
        gil?.marks[kj.idx].name = ireum
        gil?.marks[kj.idx].kind = nil
        jaenKkeok = (kj.idx, Date())
        majimakKkeokim = Date()
        jeojang()
        Girok.shared.namgi("jb_kkeok_jaem", ["gak": Int(dd.rounded()), "si": s, "jairo": kj.dg0 != nil && p.dg != nil])
        if gangje { return }
        var mal = "\(ireum)으로 남겼습니다. 틀렸으면 말로 표시를 누르고 몇 시 방향인지 말씀해 주십시오."
        if TomakNokeum.kyeojim { mal += " 꺾는 곳에서 손이나 지팡이로 알 수 있는 것을 한마디로 말씀해 주십시오. 예를 들면 벽이 끝나는 모서리입니다." }
        alrigi(mal)
        if let st = gil?.marks[kj.idx].st { tomakYeolgi(ireum, st: st) }
    }

    /// 굽은 길을 닫음 — 시작과 끝 사이에 몸이 돈 각도·걸음·거리를 시작 표시에 적음. 20도보다 적게 돌았으면 곧은 길로 보고 지움
    private func gubeunMatgi(_ go: (idx: Int, dg0: Double?, h0: Double?, st: Int, lat: Double?, lon: Double?), p: GrJari, m m0: GrPyosi?, gangje: Bool = false) {
        gubeunOpen = nil
        guard go.idx < (gil?.marks.count ?? 0) else { return }
        var d: Double?
        if let a = go.dg0, let b = p.dg { d = b - a }
        else if let a = go.h0, let b = p.h { d = JeomGeurigi.gakCha(a, b) }
        let n = max(0, p.st - go.st)
        guard let dd = d, abs(dd) >= 20 else {
            pyosiBbaegi(go.idx)
            jeojang()
            Girok.shared.namgi("jb_gubeun", ["gak": d.map { Int($0.rounded()) } ?? -999, "jium": true])
            if !gangje { alrigi("굽은 정도가 작아 곧은 길로 보고 굽은 길 표시를 지웠습니다.") }
            return
        }
        let s = JeomGeurigi.sigye(dd)
        var e = m0 ?? GrPyosi(t: p.t, st: p.st, name: "굽은 길 끝")
        if m0 == nil { e.h = p.h; e.lat = p.lat; e.lon = p.lon; e.acc = p.acc }
        let dist = JeomGeurigi.geori(go.lat, go.lon, e.lat, e.lon)
        let sijakIreum = "\(s)시 방향으로 굽은 길 시작"
        gil?.marks[go.idx].name = sijakIreum
        gil?.marks[go.idx].cnt = n
        gil?.marks[go.idx].dist = dist
        e.name = "굽은 길 끝"
        e.kind = "굽은 길"
        e.pairOf = sijakIreum
        gil?.marks.append(e)
        jeojang()
        Girok.shared.namgi("jb_gubeun", ["gak": Int(dd.rounded()), "si": s, "georeum": n, "jairo": go.dg0 != nil && p.dg != nil])
        if !gangje { alrigi("\(n)걸음, 약 \(dist)미터 동안 \(s)시 방향으로 천천히 굽은 길로 적었습니다. 길눈이 굽은 길 앞에서 미리 알려 드립니다.") }
    }

    /// 멈춤·마침 전에 — 재던 꺾임과 열린 굽은 길을 지금 자리로 마무리
    private func jaegiMatgi() {
        dolGugan = nil; gojeongSu = 0   // 2.35.0 멈추면 돌던 구간도 새로
        guard sangtae == .georeum, kkeokJaegi != nil || gubeunOpen != nil else { return }
        let p = jigeumJari()
        if let kj = kkeokJaegi { kkeokJaegiKkeut(kj, p: p, gangje: true) }
        if let go = gubeunOpen { gubeunMatgi(go, p: p, m: nil, gangje: true) }
    }

    // MARK: 2.35.0 꺾임·굽은 길 저절로 남기기 (261026-I29, 이사장님 승인 2026-10-26 「1」)
    //   10-26 남산 길 4,965걸음에 꺾임·굽은 길 표시가 23곳 빠져 C급이 된 일 — 봉사자가 단추를 누르지 않아도 폰이 몸이 돈 것을 알아채 남김.
    //   몸이 3초에 9도 넘게 돌기 시작하면 구간을 열고, 3초 넘게 곧게 가면 닫음. 모두 35도 넘게 돌았으면
    //   12걸음 안에 다 돌았으면 꺾임, 더 길게 돌았으면 굽은 길(시작·끝)로 남김. 손으로 남긴 꺾임·굽은 길이 그 구간에 있으면 남기지 않음.
    //   위성은 쓰지 않고 폰의 회전 센서(몸이 돈 각도 누계)만 씀

    /// 1초마다 — 몸이 돈 구간을 찾아 다 돌면 표시를 남김
    private func jadongBoda() {
        guard let ps = gil?.pts, ps.count >= 6, let dNow = ps[ps.count - 1].dg else { return }
        let n = ps.count
        guard let d4 = ps[n - 4].dg else { return }
        let ppareum = abs(dNow - d4)          // 3초 동안 돈 각도
        guard let dg = dolGugan else {
            if ppareum >= 9 { dolGugan = (n - 4, d4, ps[n - 4].st); gojeongSu = 0 }
            return
        }
        if ppareum < 6 { gojeongSu += 1 } else { gojeongSu = 0 }
        if gojeongSu < 3 && n - 1 - dg.i0 < 120 { return }   // 3초 넘게 곧게 가야 다 돈 것(2분 넘게 돌면 끊어 봄)
        dolGugan = nil; gojeongSu = 0
        let iKkeut = max(dg.i0 + 1, n - 4)
        guard iKkeut < n, let dEnd = ps[iKkeut].dg else { return }
        let total = dEnd - dg.dg0
        guard abs(total) >= 35 else { return }
        let st0 = dg.st0, st1 = ps[iKkeut].st
        guard openPair == nil, rideMode.isEmpty else { return }   // 계단·건널목·탈것 안에서는 남기지 않음
        let marks = gil?.marks ?? []
        if marks.contains(where: { m in m.st >= st0 - 5 && m.st <= st1 + 5
            && (m.name.contains("꺾임") || m.name.contains("굽은 길") || m.kind == "꺾임" || m.kind == "굽은 길") }) { return }
        let s = JeomGeurigi.sigye(total)
        let georeumSu = max(0, st1 - st0)
        var mal: String
        if georeumSu <= 12 {
            let p = ps[(dg.i0 + iKkeut) / 2]
            var m = GrPyosi(t: p.t, st: p.st, name: "\(s)시 방향으로 꺾임")
            m.h = p.h; m.lat = p.lat; m.lon = p.lon; m.acc = p.acc; m.jadong = true
            pyosiNeoki(m)
            jadongMaSt = [m.st]
            majimakKkeokim = Date()
            mal = "\(s)시 방향 꺾임을 저절로 남겼습니다."
        } else {
            let a = ps[dg.i0], b = ps[iKkeut]
            let dist = JeomGeurigi.geori(a.lat, a.lon, b.lat, b.lon)
            let sijakIreum = "\(s)시 방향으로 굽은 길 시작"
            var m0 = GrPyosi(t: a.t, st: a.st, name: sijakIreum)
            m0.h = a.h; m0.lat = a.lat; m0.lon = a.lon; m0.acc = a.acc
            m0.kind = "굽은 길"; m0.cnt = georeumSu; m0.dist = dist; m0.jadong = true
            var m1 = GrPyosi(t: b.t, st: b.st, name: "굽은 길 끝")
            m1.h = b.h; m1.lat = b.lat; m1.lon = b.lon; m1.acc = b.acc
            m1.kind = "굽은 길"; m1.pairOf = sijakIreum; m1.jadong = true
            pyosiNeoki(m0); pyosiNeoki(m1)
            jadongMaSt = [m0.st, m1.st]
            mal = "\(georeumSu)걸음 동안 \(s)시 방향으로 굽은 길을 저절로 남겼습니다."
        }
        jadongMa = Date()
        jeojang()
        Jindong.hagi(total > 0 ? "right" : "left")
        Girok.shared.namgi("jb_jadong", ["gak": Int(total.rounded()), "si": s, "georeum": georeumSu, "jong": georeumSu <= 12 ? "kkeok" : "gubeun"])
        // 2.43.0 꺾임 먼저 찾기 — 말하며 걷기 중이면 말 대신 그 단추에 불·소리(제 말소리가 받아쓰기에 섞이지 않게)
        if JabongMalgeotgi.shared.kyeojim {
            JabongMalgeotgi.shared.bulKyeogi(georeumSu <= 12 ? JeomGeurigi.bulDanchu("\(s)시 방향으로 꺾임") : "굽은 길 시작")
            self.eum(.dingdong)
            jjalge = true
            alrigi(mal)   // 다음 판 — 저절로 찾은 것은 말없이, 맞다 틀리다 묻지 않음
            jjalge = false
        } else {
            alrigi(mal)
        }
    }

    // MARK: 2.43.0 (261129-I42, 이사장님 승인 자봉 4단계) 짝 표시 없애기·걷는 자리 점검·다 걸은 뒤 읽기

    /// 열린 계단·횡단보도 짝을 p 자리에서 닫음(저절로)
    private func jjakDatgi(_ p: GrJari, iyu: String) {
        guard let o = openPair, let jj = JeomGeurigi.PAIR[o.name], !jj.ride else { return }
        var m = GrPyosi(t: p.t, st: max(p.st, o.st), name: jj.end)
        m.h = p.h; m.lat = p.lat; m.lon = p.lon; m.acc = p.acc
        let n = m.st - o.st
        let d = JeomGeurigi.geori(o.lat, o.lon, m.lat, m.lon)
        if o.idx < (gil?.marks.count ?? 0) { gil?.marks[o.idx].cnt = n; gil?.marks[o.idx].dist = d }
        if jj.kind == "계단", let v = nopiCha(p.ralt), o.idx < (gil?.marks.count ?? 0) { gil?.marks[o.idx].nopi = v }   // 2.44.0
        if jj.kind == "계단" { mukeumDamgi(kkeutSt: m.st) }   // 다음 판 — 계단 묶음
        m.pairOf = o.name; m.kind = jj.kind; m.jadong = true; m.jadongIyu = iyu
        openPair = nil
        pyosiNeoki(m)
        jeojang()
        Girok.shared.namgi("jb_jjak_jadong", ["name": jj.end, "iyu": iyu, "cnt": n])
    }

    /// 다음 판 — 도는 쪽을 말하지 않은 유턴(표시 자리, 그때 돈 각도, 때)
    private var utunJae: (idx: Int, dg: Double, t: Date)?
    private func utunBoda(_ p: GrJari) {
        guard let u = utunJae else { return }
        guard let g = gil, u.idx < g.marks.count, g.marks[u.idx].name == "유턴" else { utunJae = nil; return }
        if let dg = p.dg, abs(dg - u.dg) >= 120 {
            let d = dg - u.dg
            gil?.marks[u.idx].name = d > 0 ? "3시 방향으로 유턴" : "9시 방향으로 유턴"
            utunJae = nil; jeojang(); Jindong.hagi(d > 0 ? "right" : "left")
            Girok.shared.namgi("jb_utun_jae", ["gak": Int(d.rounded())])
            return
        }
        if Date().timeIntervalSince(u.t) > 15 { gil?.marks[u.idx].hwaginPilyo = true; utunJae = nil; jeojang() }
    }

    /// 다음 판 — 이 폰이 높이(기압)를 재고 있는가
    private var nopiItda: Bool {
        guard let ps = gil?.pts, ps.count >= 3 else { return false }
        let r = ps.suffix(10)
        return r.filter { $0.ralt != nil }.count * 2 > r.count && nopiMideum(max(0, ps.count - 30), ps.count - 1)
    }

    /// 다음 판 — 12-01 약수역 기록에서 역 안 높이(기압)가 1초에 수십~수백 미터씩 튀었음(열차 바람·환기). 이웃한 두 자리 차이가 0.8미터를 넘으면 믿지 않음
    private func nopiMideum(_ a: Int, _ b: Int) -> Bool {
        guard let ps = gil?.pts, !ps.isEmpty else { return false }
        var ap: Double?
        for i in max(0, a)...min(b, ps.count - 1) {
            guard let h = ps[i].ralt else { continue }
            if let x = ap, abs(h - x) > 0.8 { return false }
            ap = h
        }
        return true
    }
    private var jjakBaro = false

    /// 다음 판 — 계단 오르내림을 정함: 폰이 높이로 찾았거나(malhan false) 봉사자가 말함(malhan true). 어긋나면 「확인 필요」
    private func gyedanBanghyang(_ up: String, malhan: Bool) {
        guard let o = openPair, var g = gil, o.idx < g.marks.count else { return }
        var sm = g.marks[o.idx]
        let ap = sm.up ?? ""
        let saeIreum = up == "오르막" ? "올라가는 계단 시작" : "내려가는 계단 시작"
        if malhan {
            sm.upMal = up
            if sm.nopiBaro == true && !ap.isEmpty && ap != up { sm.hwaginPilyo = true } else { sm.up = up; sm.name = saeIreum }
        } else {
            sm.nopiBaro = true; sm.upNopi = up
            if let mal = sm.upMal, !mal.isEmpty, mal != up { sm.hwaginPilyo = true }   // 사람 말을 먼저 믿고 협회가 봄
            else { sm.up = up; sm.name = saeIreum }
        }
        g.marks[o.idx] = sm
        gil = g
        openPair?.name = sm.name
        jeojang()
    }

    /// 다음 판(이사장님 결정 2026-12-01 「1」) 계단 — 높이(기압)로 ① 오르내림 바로잡기(잇달아 세 번 같은 쪽, 1미터 넘게) ② 열 걸음 넘게 평지면 처음 멈춘 자리로 거슬러 계단 끝(쉼터는 끝으로 보지 않음)
    private func gyedanBoda() {
        guard let o = openPair, JeomGeurigi.PAIR[o.name]?.kind == "계단", let ps = gil?.pts else { return }
        let n = ps.count
        guard n >= 4, n - jjakPi >= 3, jjakPi < n, let a0 = ps[jjakPi].ralt, let now = ps[n - 1].ralt else { return }
        // 다음 판 — 높이가 튀었거나, 걸음에 견주어 너무 빨리 바뀌면(한 걸음에 35센티미터 넘게) 믿지 않음
        guard nopiMideum(jjakPi, n - 1), abs(now - a0) <= 0.35 * Double(max(ps[n - 1].st - ps[jjakPi].st, 3)) else { return }
        if !jjakBaro, let h1 = ps[n - 3].ralt, let h2 = ps[n - 2].ralt, abs(now - a0) >= 1.0 {
            let ol = now > a0
            if ol ? (h1 <= h2 && h2 <= now) : (h1 >= h2 && h2 >= now) {
                jjakBaro = true
                gyedanBanghyang(ol ? "오르막" : "내리막", malhan: false)
                Jindong.hagi("left")   // 저절로 찾은 것 — 다른 느낌 진동, 말 없음
                Girok.shared.namgi("jb_gyedan_baro", ["up": ol ? "오르막" : "내리막", "nopi": ((now - a0) * 10).rounded() / 10])
            }
        }
        guard abs(now - a0) >= 1.0 else { return }
        var fi = n - 1
        while fi - 1 > jjakPi, let h = ps[fi - 1].ralt, abs(h - now) <= 0.25 { fi -= 1 }
        guard ps[n - 1].st - ps[fi].st >= 10 else { return }
        jjakDatgi(ps[fi], iyu: "nopi")
        self.eum(.dingdong); Jindong.hagi("left")
        if JabongMalgeotgi.shared.kyeojim { JabongMalgeotgi.shared.bulKyeogi("계단 끝") }
        allim = "계단 끝을 저절로 남겼습니다."
    }

    /// 다음 판 — 계단 묶음: 높이가 바뀌는 토막 = 계단, 두 걸음 넘게 멈춘 토막 = 쉼터
    private func mukeumSem(_ piA: Int, kkeutSt: Int) -> [Int] {
        guard let ps = gil?.pts, piA < ps.count else { return [] }
        let l = ps[piA...].filter { $0.st <= kkeutSt }.compactMap { p in p.ralt.map { (p.st, $0) } }
        guard l.count >= 4 else { return [] }
        var mok: [Int] = []
        var gyeSi = -1, pyeongSi = -1
        var maH = l[0].1, maSt = l[0].0
        for (st, h) in l.dropFirst() {
            if abs(h - maH) >= 0.12 * Double(max(1, st - maSt)) {
                if gyeSi < 0 { gyeSi = maSt }
                pyeongSi = -1
            } else if gyeSi >= 0 {
                if pyeongSi < 0 { pyeongSi = maSt }
                if st - pyeongSi >= 2 { if pyeongSi - gyeSi >= 2 { mok.append(pyeongSi - gyeSi) }; gyeSi = -1; pyeongSi = -1 }
            }
            maH = h; maSt = st
        }
        if gyeSi >= 0 { let e = pyeongSi >= 0 ? pyeongSi : maSt; if e - gyeSi >= 2 { mok.append(e - gyeSi) } }
        return mok
    }

    /// 다음 판 — 계단을 닫을 때 묶음을 시작 표시에 담음(그린 분이 말한 칸 수가 먼저)
    private func mukeumDamgi(kkeutSt: Int) {
        guard let o = openPair, gil != nil, o.idx < gil!.marks.count else { return }
        let mn = nopiMideum(jjakPi, gil!.pts.count - 1) ? mukeumSem(jjakPi, kkeutSt: kkeutSt) : []   // 높이가 튀었으면 그린 분 말만
        if mn.count >= 2 { gil!.marks[o.idx].mukeumNopi = mn }
        let mm = gil!.marks[o.idx].mukeumMal ?? []
        let mok = mm.isEmpty ? mn : mm
        if mok.count >= 2 { gil!.marks[o.idx].mukeum = mok }
        if !mm.isEmpty { gil!.marks[o.idx].cnt = mm.reduce(0, +) }
    }

    /// 다음 판 — 말로 계단 칸 수: 「16, 16, 13 계단」 「계단 세 칸」 「3칸 내려가는 계단」
    private func gyedanMalBadeum(_ raw: String, _ p: GrJari) -> Bool {
        guard raw.contains("계단") else { return false }
        let su = ["한": 1, "두": 2, "세": 3, "네": 4, "다섯": 5, "여섯": 6, "일곱": 7, "여덟": 8, "아홉": 9, "열": 10]
        guard let re = try? NSRegularExpression(pattern: "([0-9]{1,2})(?![0-9]|\\s*(?:시|번|호|층|미터|분|-))|(다섯|여섯|일곱|여덟|아홉|열|한|두|세|네)\\s*칸") else { return false }
        let ns = raw as NSString
        var nums: [Int] = []
        for m in re.matches(in: raw, range: NSRange(location: 0, length: ns.length)) {
            if m.range(at: 1).location != NSNotFound, let v = Int(ns.substring(with: m.range(at: 1))) { nums.append(v) }
            else if m.range(at: 2).location != NSNotFound, let v = su[ns.substring(with: m.range(at: 2))] { nums.append(v) }
        }
        nums = nums.filter { (1...60).contains($0) }
        guard !nums.isEmpty else { return false }
        let up = (raw.contains("내려") || raw.contains("내리")) ? "내리막" : ((raw.contains("올라") || raw.contains("오르")) ? "오르막" : "")
        let gyedanAn = openPair.map { JeomGeurigi.PAIR[$0.name]?.kind == "계단" } ?? false
        if nums.count == 1 && nums[0] <= 5 && !gyedanAn {
            var m = GrPyosi(t: p.t, st: p.st, name: "계단 \(nums[0])칸")
            m.h = p.h; m.lat = p.lat; m.lon = p.lon; m.acc = p.acc
            m.kind = "계단"; m.cnt = nums[0]; m.jjalbeun = true; m.malo = true; m.mal = String(raw.prefix(80))
            if !up.isEmpty { m.up = up }
            pyosiNeoki(m); jeojang()
            self.eum(.dingdong); Jindong.hagi("short")
            Girok.shared.namgi("jb_gyedan_jjalbeun", ["cnt": nums[0], "up": up])
            allim = (up == "내리막" ? "내려가는 " : (up == "오르막" ? "올라가는 " : "")) + "계단 \(nums[0])칸을 남겼습니다."
            return true
        }
        if gyedanAn, let o = openPair, o.idx < (gil?.marks.count ?? 0) {
            gil?.marks[o.idx].mukeumMal = nums; gil?.marks[o.idx].mal = String(raw.prefix(80))
            if !up.isEmpty { gyedanBanghyang(up, malhan: true) }
        } else {
            jjalge = true
            pyosi(up == "오르막" ? "올라가는 계단 시작" : (up == "내리막" ? "내려가는 계단 시작" : "계단 시작"), jari: p, malo: true)
            jjalge = false
            if let o2 = openPair, o2.idx < (gil?.marks.count ?? 0) { gil?.marks[o2.idx].mukeumMal = nums; gil?.marks[o2.idx].mal = String(raw.prefix(80)); if !up.isEmpty { gil?.marks[o2.idx].upMal = up } }
        }
        jeojang()
        self.eum(.dingdong); Jindong.hagi("short")
        Girok.shared.namgi("jb_gyedan_mukeum", ["mal": nums.map(String.init).joined(separator: ",")])
        allim = "계단 " + nums.map(String.init).joined(separator: ", ") + "칸을 담았습니다."
        return true
    }

    /// 걷는 자리 점검 — 30초 동안 몸 센서는 걸음을 세는데 폰 걸음 센서가 거의 세지 못하거나, 둘이 크게 다르면 바로 알림(90초에 한 번까지)
    private var jgHist: [(t: Date, st: Int, st2: Int)] = []
    private var jgMa = Date.distantPast
    private func jariJeomgeom(_ p: GrJari) {
        guard rideMode.isEmpty, let st2 = p.st2 else { jgHist = []; return }
        let now = Date()
        jgHist.append((now, p.st, st2))
        jgHist.removeAll { now.timeIntervalSince($0.t) > 30 }
        guard now.timeIntervalSince(jgMa) >= 90, jgHist.count >= 20, let a = jgHist.first else { return }
        let d1 = p.st - a.st, d2 = st2 - a.st2
        let mal: String
        if d2 >= 20 && d1 <= 2 { mal = "걸음이 세어지지 않고 있습니다. 폰을 가슴 앞에 바로 들고 걸어 주십시오." }
        else if d1 >= 20 && d2 >= 10 && Double(abs(d1 - d2)) / Double(d1) > 0.35 { mal = "걸음이 고르게 세어지지 않습니다. 폰을 가슴 앞에 바로 들고 일정하게 걸어 주십시오." }
        else { return }
        jgMa = now
        Girok.shared.namgi("jb_jari_jeomgeom", ["d1": d1, "d2": d2])
        // 다음 판 — 봉사자에게 말하지 않고 기록에만 「걸음 점검 필요」(협회 점검 때 봄)
        let jg = (gil?.georeumJeomgeom ?? 0) + 1   // 다시 점검(앱-짓기 #389) — 겹친 접근 막음
        gil?.georeumJeomgeom = jg
        allim = mal
    }

    /// 방금 마친 길
    var majimakGil: GrGil? { majimakId.flatMap { id in geurinGil.first(where: { $0.id == id }) } }

    /// 다 걸은 뒤 읽기 — 남긴 표시를 걸음 차례로, 앞 표시에서 몇 걸음 가서 무엇인지
    static func gilIlgiMal(_ g: GrGil?) -> String {
        guard let g = g else { return "읽어 드릴 길이 없습니다." }
        let list = g.marks.sorted { $0.st < $1.st }
        guard !list.isEmpty else { return "남기신 표시가 없습니다." }
        var m = "남기신 표시를 차례로 읽어 드립니다."
        var ap = 0
        for (i, x) in list.enumerated() {
            let gap = x.st - ap; ap = max(ap, x.st)
            m += " \(i + 1), " + (gap <= 0 ? "같은 자리에서 " : "\(gap)걸음 가서 ") + x.name
            if let c = x.cnt, x.kind == "계단" { m += ", \(c)칸" }
            else if let c = x.cnt, x.pairOf == nil, ["횡단보도", "굽은 길", "낙상 주의"].contains(x.kind ?? "") { m += ", \(c)걸음" }
            if x.jadong == true { m += x.hwagin == true ? ", 폰이 찾고 확인하심" : ", 폰이 찾음" }
            m += "."
        }
        if g.georeum > ap { m += " 마지막 표시에서 \(g.georeum - ap)걸음 가서 도착." }
        m += " 틀린 곳이 있으면 이 길을 지우고 다시 그려 주십시오."
        return m
    }

    /// 2.35.0 표시를 걸음 차례에 맞는 자리에 끼워 넣고, 뒤에 열려 있는 짝들의 번호를 하나씩 밂
    private func pyosiNeoki(_ m: GrPyosi) {
        guard gil != nil else { return }
        let i = gil!.marks.firstIndex(where: { $0.st > m.st }) ?? gil!.marks.count
        gil!.marks.insert(m, at: i)
        if var o = openPair, o.idx >= i { o.idx += 1; openPair = o }
        if var o = nakOpen, o.idx >= i { o.idx += 1; nakOpen = o }
        if var o = gubeunOpen, o.idx >= i { o.idx += 1; gubeunOpen = o }
        if var o = kkeokJaegi, o.idx >= i { o.idx += 1; kkeokJaegi = o }
        if let o = jaenKkeok, o.idx >= i { jaenKkeok = (o.idx + 1, o.t) }
    }

    /// 2.35.0 방금 저절로 남긴 표시 빼기
    func jadongBbaegi() {
        guard jadongMa != nil, !jadongMaSt.isEmpty else { alrigi("뺄 표시가 없습니다."); return }
        var ppaen = 0
        for st in jadongMaSt {
            if let i = gil?.marks.lastIndex(where: { $0.jadong == true && $0.st == st }) { pyosiBbaegi(i); ppaen += 1 }
        }
        jadongMa = nil; jadongMaSt = []
        jeojang()
        Girok.shared.namgi("jb_jadong_bbaegi", ["su": ppaen])
        alrigi(ppaen > 0 ? "방금 저절로 남긴 표시를 뺐습니다." : "뺄 표시가 없습니다.")
    }

    /// 표시 하나를 빼고, 뒤에 열려 있는 짝들의 번호를 하나씩 당김
    private func pyosiBbaegi(_ i: Int) {
        guard i < (gil?.marks.count ?? 0) else { return }
        gil?.marks.remove(at: i)
        if var o = openPair, o.idx > i { o.idx -= 1; openPair = o }
        if var o = nakOpen, o.idx > i { o.idx -= 1; nakOpen = o }
        if var o = gubeunOpen, o.idx > i { o.idx -= 1; gubeunOpen = o }
        if var o = kkeokJaegi, o.idx > i { o.idx -= 1; kkeokJaegi = o }
        if let o = jaenKkeok { jaenKkeok = o.idx > i ? (o.idx - 1, o.t) : (o.idx == i ? nil : o) }
    }

    private func tomakYeolgi(_ name: String, st: Int) {
        guard TomakNokeum.kyeojim, let id = gil?.id else { return }
        let t = chobun
        SoriEngine.shared.kkeutnamyeon { [weak self] in
            guard let self = self, self.sangtae == .georeum, self.mureum == nil, !self.malDeutneun,
                  self.gil?.id == id, self.gil?.marks.last?.st == st else { return }
            self.eum(.dingdong)   // 2.10.1 안드로이드와 같은 딩동 소리로
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                TomakNokeum.shared.yeolgi(st: st, pyosi: name, gilId: id, t: t) { [weak self] tm in
                    guard let self = self, let tm = tm, self.gil?.id == id else { return }
                    if self.gil?.sori == nil { self.gil?.sori = [] }
                    self.gil?.sori?.append(tm)
                    self.jeojang()
                    Jindong.hagi("arrive")
                    Girok.shared.namgi("jb_tomak", ["st": st, "cho": tm.cho])
                }
            }
        }
    }

    /// 계단 칸수 고치기 — 마지막 계단의 칸수를 바꿈
    func gyedanGochigi(_ n: Int) {
        guard let i = gil?.marks.lastIndex(where: { $0.kind == "계단" && $0.cnt != nil }) else {
            alrigi("고칠 계단이 없습니다."); return
        }
        gil?.marks[i].cnt = n
        jeojang()
        alrigi("계단을 \(n)칸으로 고쳤습니다.")
    }
    var majimakGyedan: Int? { gil?.marks.last(where: { $0.kind == "계단" && $0.cnt != nil })?.cnt }

    /// 말로 표시 — 누른 순간의 자리를 잡고, 말씀이 끝나면 이름을 붙임
    /// 다음 판 — 말하며 걷기로 귀가 이미 열려 있을 때 고치기·계단 칸 수는 귀를 하나 더 열지 않고 다음에 들리는 말로(두 귀가 부딪치지 않게)
    private var malMode = 0

    /// mode 0 = 말로 표시, 1 = 확인 칸 「말로 다시 고치기」(방금 것을 그 자리에서 바꿈), 2 = 계단 칸 수 말하기
    func malloPyosi(_ mode: Int = 0) {
        guard sangtae == .georeum else { alrigi("걷기를 시작한 뒤에 말씀해 주십시오."); return }
        guard MalDeutgi.heorakItda else {
            MalDeutgi.heorak { ok in
                if ok { self.malloPyosi(mode) } else { self.alrigi("말로 표시하려면 마이크와 음성 인식 허락이 필요합니다.") }
            }
            return
        }
        guard !malDeutneun else { return }
        if mode != 0 && JabongMalgeotgi.shared.kyeojim {
            malMode = mode
            self.eum(.dingdong); Jindong.hagi("short")
            allim = mode == 2 ? "계단 칸 수를 말씀하십시오. 예를 들어 16, 16, 13입니다." : "맞는 이름을 말씀하십시오."
            return
        }
        TomakNokeum.shared.dakgi()
        let jari = mode == 1 ? (banggeumJari ?? deureunJari ?? jigeumJari()) : jigeumJari()
        malDeutneun = true
        self.eum(.deutgi)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            let ok = MalDeutgi.shared.myeongryeong(gidarim: 6) { [weak self] alts in
                guard let self = self else { return }
                self.malDeutneun = false
                if JabongNokeum.shared.dolda { MalDeutgi.shared.swigi() } else { MalDeutgi.shared.meomchugi() }
                self.malModeCheori(mode, alts, jari)
            }
            if !ok { self.malDeutneun = false; self.alrigi("지금은 마이크를 열지 못했습니다. 단추로 남겨 주십시오.") }
        }
    }

    /// 들은 말을 mode 대로 — 말로 표시·고치기·계단 칸 수
    private func malModeCheori(_ mode: Int, _ alts: [String], _ jari: GrJari) {
        let raw = (alts.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        // 다음 판 — 계단 칸 수 말하기: 「16, 16, 13」만 말해도 계단 칸 수로
        if mode == 2 {
            if raw.isEmpty { alrigi("말씀이 들리지 않았습니다. 다시 눌러 주십시오.") }
            else if gyedanMalBadeum(raw.contains("계단") ? raw : "계단 " + raw, jari) { deureunMal = raw; deureunGyeol = allim; deureunMotalm = false }
            else { alrigi("칸 수를 숫자로 말씀해 주십시오. 예를 들어 16, 16, 13입니다.") }
            return
        }
        // 다음 판 — 고치기: 방금 것을 빼고 그 자리에 새로 남김
        if mode == 1 && !raw.isEmpty { banggeumBbae() }
        let ap = marksKi()
        if let ireum = JeomGeurigi.malChatgi(alts) {
            // 다음 판 — 되묻지 않고 그대로 남김(틀렸으면 확인 칸 「방금 것 빼기」·「말로 다시 고치기」)
            JabongMalgeotgi.shared.bulKyeogi(JeomGeurigi.bulDanchu(ireum)); self.eum(.dingdong); Jindong.hagi("short")
            jjalge = true
            pyosi(ireum, jari: jari, malo: true)
            jjalge = false
            saeBanggeum(ap, raw, jari, gochim: mode == 1)
        } else {
            // 2.11.0 단추에 없는 말도 말한 그대로 표시로
            let t = String(raw.prefix(20))
            Girok.shared.namgi("jb_malpyosi_jayu", ["mal": t])
            if t.isEmpty {
                alrigi("말씀이 들리지 않았습니다. 다시 눌러 주십시오.")
            } else {
                self.eum(.dingdong); Jindong.hagi("short")   // 다음 판 — 단추에 없는 말도 되묻지 않고 그대로
                jjalge = true
                pyosi(t, jari: jari, malo: true)
                jjalge = false
                saeBanggeum(ap, raw, jari, gochim: mode == 1)
            }
        }
    }

    /// 2.44.0 (자봉 6단계) 카메라가 승강장 문 번호를 읽었을 때 — 그 걸음 자리에 「승강장 문 4-2」, 말하며 걷기 중이면 말없이 소리·진동으로
    func munBeonhoBadeum(_ b: String, sajin: String? = nil, bang: String = "") {
        guard sangtae == .georeum, gil != nil, yeokMode else { return }
        let ireum = "승강장 문 " + b
        if (gil?.marks.suffix(3) ?? []).contains(where: { $0.name == ireum }) { return }
        Girok.shared.namgi("jb_munbeonho", ["b": b, "bang": bang, "sajin": sajin != nil])
        self.eum(.dingdong); Jindong.hagi("left")   // 다음 판 — 저절로 찾은 것: 말없이 다른 느낌 진동
        jjalge = true
        pyosi(ireum)
        jjalge = false
        if let i = gil?.marks.lastIndex(where: { $0.name == ireum }) {
            gil?.marks[i].kamera = true; gil?.marks[i].kind = "munbeonho"
            if let sj = sajin { gil?.marks[i].sajin = sj }
            if !bang.isEmpty { gil?.marks[i].bangmyeon = bang }
            if yeokSeungMun.contains(b) { gil?.marks[i].seunggangiMun = true }
        }
        allim = "승강장 문 \(b)을 남겼습니다." + (bang.isEmpty ? "" : " \(bang).")
        jeojang()
    }

    /// 2.44.0 (자봉 6단계) 짝을 연 자리(jjakPi)와 끝 자리의 높이 차(미터, 오르면 +). 기압이 없으면 nil
    private func nopiCha(_ kkeutRalt: Double?) -> Double? {
        guard let e = kkeutRalt, let ps = gil?.pts, !ps.isEmpty else { return nil }
        let i = min(max(jjakPi, 0), ps.count - 1)
        guard let a = ps[i].ralt ?? (i > 0 ? ps[i - 1].ralt : nil) else { return nil }
        return ((e - a) * 10).rounded() / 10
    }

    static func malChatgi(_ alts: [String]) -> String? {
        for a in alts {
            let z = MalSajeon.ttuk(a)
            if z.isEmpty { continue }
            if JeomGeurigi.shared.yeokMode, let m = JabongYeok.malChatgi(z) { return m }   // 2.44.0 역 안 말 먼저(출구·승강장·층)
            if let m = MARKS.first(where: { MalSajeon.ttuk($0) == z }) { return m }
            if let m = BYEOLCHING[z] { return m }
            // 긴 말 안에 든 것 — 긴 이름부터
            for k in BYEOLCHING.keys.sorted(by: { $0.count > $1.count }) where k.count >= 2 && z.contains(k) { return BYEOLCHING[k] }
        }
        return nil
    }

    // MARK: 지금 어디쯤 — 길을 접어들 때

    private func gilBoda() {
        guard !gilMutneunJung, let w = WichiEngine.shared.jigeum, w.ochae <= 30 else { return }
        if let j = gilJari, WichiEngine.geori(j.0, j.1, w.lat, w.lon) < 40 { return }
        gilJari = (w.lat, w.lon)
        gilMutneunJung = true
        Task {
            let r = await Chatgi.gil(w.lat, w.lon)
            await MainActor.run {
                self.gilMutneunJung = false
                guard self.sangtae == .georeum, let r = r, !r.gil.isEmpty, r.gil != self.gilIreum else { return }
                let cheot = self.gilIreum.isEmpty
                self.gilIreum = r.gil
                self.malgi(cheot ? "지금 \(r.dong) \(r.gil)입니다." : "\(r.gil)에 접어드셨습니다.", .jeongbo)
            }
        }
    }

    // MARK: 지금 상태 듣기

    /// 2.11.0 말소리를 꺼 두셔도 화면 글자로 읽히게(보이스오버 커서가 그 줄로)
    func sangtaeAllim() { alrigi(sangtaeMal(), malhagi: true) }   // 봉사자가 물을 때는 말함

    func sangtaeMal() -> String {
        switch sangtae {
        case .swim:
            return geurinGil.isEmpty ? "아직 그린 길이 없습니다." : "그린 길이 \(geurinGil.count)개 폰에 담겨 있습니다."
        case .meomchum:
            return "잠깐 멈춤입니다. 지금까지 \(gil?.georeum ?? 0)걸음, 표시 \(gil?.marks.count ?? 0)개입니다."
        case .georeum:
            var m = "그리는 중입니다. \(chobun / 60)분 \(chobun % 60)초 동안 \(georeum)걸음, 약 \(Int(Double(georeum) * Seoljeong.shared.bopok))미터, 표시 \(gil?.marks.count ?? 0)개입니다."
            if let o = openPair { m += " \(o.name) 뒤에 \(JeomGeurigi.PAIR[o.name]?.end ?? "끝")을 아직 남기지 않으셨습니다." }
            if let o = nakOpen { m += " \(o.name) 구간 안입니다. 위험이 끝나는 곳에서 낙상 주의 끝을 눌러 주십시오." }   // 2.19.0
            if MomSensor.shared.dollyeo { m += " 몸 센서로 센 걸음은 \(MomSensor.shared.georeumSu)걸음입니다." }
            return m
        }
    }

    // MARK: 2.11.0 올리기·지우기·이름 고치기

    /// 출발지·도착지 이름 고치기 — 그리는 중이면 지금 길, 아니면 그린 길(id)
    func ireumGochigi(_ id: String?, chulbal: String, dochak: String) {
        let c = String(chulbal.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        let d = String(dochak.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        if let id = id, let i = geurinGil.firstIndex(where: { $0.id == id }) {
            if !c.isEmpty { geurinGil[i].from = c }
            if !d.isEmpty { geurinGil[i].to = d }
            mokJeojang()
            // 2.502.0 (261207, 이사장님 승인 「1」) 이미 협회에 올린 길이면 협회 점지도 이름도 함께 고침
            if geurinGil[i].olim, geurinGil[i].seobeoId != nil {
                geurinGil[i].ireumDaegi = true
                mokJeojang()
                alrigi("이름을 적었습니다." + (c.isEmpty ? "" : " 출발지 \(c).") + (d.isEmpty ? "" : " 도착지 \(d).") + " 협회 점지도 이름도 고칩니다.")
                ireumOllim(id, malhagi: true)
                return
            }
        } else if gil != nil {
            if !c.isEmpty { gil?.from = c }
            if !d.isEmpty { gil?.to = d }
            jeojang()
        } else { return }
        alrigi("이름을 적었습니다." + (c.isEmpty ? "" : " 출발지 \(c).") + (d.isEmpty ? "" : " 도착지 \(d)."))
    }

    /// 2.502.0 (261207) 협회 점지도 이름 고치기 — 못 고치면 ireumDaegi 를 남겨 앱을 다시 열 때 또 해 봄
    private func ireumOllim(_ id: String, malhagi: Bool) {
        guard let g = geurinGil.first(where: { $0.id == id }), let sid = g.seobeoId else { return }
        let q = ["a": "ireum", "id": sid, "jabong": JabongNae.shared.beonho, "from": g.from, "to": g.to]
        Task {
            let r = await Chatgi.json("jeom.php", q)
            await MainActor.run {
                let ok = (r?["ok"] as? Bool) == true
                let msg = (r?["msg"] as? String) ?? ""
                Girok.shared.namgi("jb_ireum_ollim", ["seobeo": sid, "ok": ok, "msg": r == nil ? "tongsin" : msg])
                if ok || msg.contains("올린 봉사자만"), let i = self.geurinGil.firstIndex(where: { $0.id == id }) {
                    self.geurinGil[i].ireumDaegi = nil
                    self.mokJeojang()
                }
                if malhagi {
                    self.alrigi(ok ? "협회 점지도 이름도 고쳤습니다." : (r == nil ? "인터넷이 안 되어 협회 점지도 이름은 나중에 저절로 고칩니다." : "협회 점지도 이름은 고치지 못했습니다. \(msg)"))
                }
            }
        }
    }

    /// 그린 길 지우기 — 폰 안의 길과 그 길의 목소리 토막만 지움(올린 길은 협회 창고에 남음)
    func jiugi(_ id: String) {
        guard let i = geurinGil.firstIndex(where: { $0.id == id }) else { return }
        let g = geurinGil.remove(at: i)
        for nk in g.nokeum ?? [] { try? FileManager.default.removeItem(at: TomakNokeum.pyeolDae.appendingPathComponent(nk.pail)) }   // 2.505.0
        for tm in g.sori ?? [] { try? FileManager.default.removeItem(at: TomakNokeum.pyeolDae.appendingPathComponent(tm.pail)) }
        if majimakId == id { majimakId = nil }
        mokJeojang()
        Girok.shared.namgi("jb_gil_jium", ["id": id, "olim": g.olim])
        alrigi("그린 길을 지웠습니다." + (g.olim && g.saeSeobeo == true ? " 협회에 올린 길은 협회 창고에 그대로 남습니다." : ""))
    }

    /// 그린 길 올리기 — 협회 서버가 걸음 잣대로 점검해 통과한 길만 점지도 창고에 넣음
    /// 다음 판(이사장님 결정 2026-12-01 「1」) jadong = 「다 걸었습니다」·앱을 다시 열 때 저절로 — 미리 말하지 않고, 못 올리면 조용히 다음에 다시
    private var jadongOlli = false
    func olligi(_ id: String, jadong: Bool = false) {
        guard !olliJung, let g = geurinGil.first(where: { $0.id == id }) else { return }
        if g.olim { if !jadong { alrigi("이미 올린 길입니다. 길눈에 실려 있습니다.") }; return }
        // 2.502.0 (261207, 이사장님 승인 「1」) 걸음이 10걸음도 안 되는 빈 길은 올리지 않음(12-07 「TEST」 0걸음·4초 0걸음 길이 올라감)
        if g.georeum < 10 && g.yeok == nil {
            if let i = geurinGil.firstIndex(where: { $0.id == id }) { geurinGil[i].bin = true; mokJeojang() }
            Girok.shared.namgi("jb_bin_gil", ["id": id, "georeum": g.georeum])
            alrigi("걸음이 거의 없는 빈 길이라 협회로 올리지 않았습니다. 폰에는 남겨 두었습니다.")
            return
        }
        olliJung = true
        jadongOlli = jadong
        if !jadong { alrigi("길을 협회로 올립니다. 협회 점검까지 잠시 걸립니다.") }
        Task {
            let r = await JeomGeurigi.bonaegi(g)
            await MainActor.run { self.olligiDap(id, g, r) }
        }
    }

    /// 다음 판 — 아직 못 올린 길(다 걸은 것만)을 하나씩 조용히 올림 — 앱이 다시 앞으로 올 때 부름
    func motOllinOlligi() {
        guard !olliJung, sangtae == .swim else { return }
        if let g = geurinGil.first(where: { !$0.olim && !$0.meomchum && $0.kkeut != nil && $0.heum == nil && $0.bin != true }) { olligi(g.id, jadong: true); return }
        // 2.502.0 못 고친 협회 점지도 이름을 다시 고침
        if let g = geurinGil.first(where: { $0.ireumDaegi == true }) { ireumOllim(g.id, malhagi: false) }
    }

    private func olligiDap(_ id: String, _ g: GrGil, _ r: [String: Any]?) {
        olliJung = false
        guard let i = geurinGil.firstIndex(where: { $0.id == id }) else { return }
        guard let r = r else {
            if jadongOlli { allim = "인터넷이 이어지지 않아 아직 올리지 못했습니다. 인터넷이 이어지면 저절로 올립니다."; return }
            alrigi("올리지 못했습니다. 통신을 확인하시고 잠시 뒤 다시 올려 주십시오. 그린 길은 폰에 그대로 있습니다."); return
        }
        if (r["ok"] as? Bool) != true {
            alrigi(((r["msg"] as? String) ?? "올리지 못했습니다.") + " 그린 길은 폰에 그대로 있습니다."); return
        }
        let heum = (r["heum"] as? [[String: Any]]) ?? []
        let mals = heum.compactMap { $0["mal"] as? String }.filter { !$0.isEmpty }
        let saeks = heum.filter { !(($0["mal"] as? String) ?? "").isEmpty }.map { ($0["saek"] as? String) ?? "빨강" }
        if (r["olim"] as? Bool) == true {
            geurinGil[i].olim = true
            geurinGil[i].saeSeobeo = true   // 2.504.0 (261217-I50) 새 협회 서버에 있음
            // 2.17.0 (261009-I11, 이사장님 승인 2026-10-09) 나스가 번호를 숫자로 줘도 놓치지 않게(부탁 다 그렸습니다 잇기)
            let seobeoBeonho = Nas.gul(r["id"])
            geurinGil[i].seobeoId = seobeoBeonho.isEmpty ? nil : seobeoBeonho
            geurinGil[i].heum = mals.isEmpty ? nil : mals
            geurinGil[i].heumSaek = mals.isEmpty ? nil : saeks
            mokJeojang()
            if majimakId == id { majimakId = nil }
            if g.dasi == true {   // 2.504.0 (261217-I50) 다시 올린 길 — 축하·기록판 셈 없이 조용히 다음 길로
                Girok.shared.namgi("jb_dasi_olim", ["id": id, "seobeo": geurinGil[i].seobeoId ?? ""])
                allim = "전에 올려 주신 길을 협회에 다시 올렸습니다. 고맙습니다."
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.motOllinOlligi() }
                return
            }
            Hamkke.geurimAllim(gil: g.id, geori: Int(Double(g.georeum) * g.bopok))   // 함께한 기록판은 올린 길만 셈
            Girok.shared.namgi("jb_olim", ["id": id, "seobeo": geurinGil[i].seobeoId ?? ""])
            // 2.18.0 (261010-I12, 이사장님 승인 2026-10-10) 흠이 있어도 받은 길(보완 필요)은 부탁 다 그렸습니다로 잇지 않음
            let bowanPilyo = (r["bowanPilyo"] as? Bool) ?? false
            if !bowanPilyo, let bid = g.butakId, let sid = geurinGil[i].seobeoId {   // 2.14.0 점검을 통과한 길만 길손님 부탁에 다 그렸습니다로
                let beonho = JabongNae.shared.beonho
                Task {
                    let ok = await GilButak.hagi("doen", bid, [("gil", sid), ("nugu", "자봉 \(beonho)")])
                    await MainActor.run {
                        if ok {
                            if self.butak?.id == bid { self.butakGeumanduggi() }
                            Baksu.chigi(keuge: true)
                            self.malgi("길손님이 부탁하신 길에도 다 그렸다고 알렸습니다. 고맙습니다!", .annae)
                        }
                    }
                }
            }
            // 2.22.0 (이사장님 승인 2026-10-14) 첫 점지도를 올리시면 큰 박수 — 그리기 탭에 「더 잘 그리고 싶으시면 2편」이 뜸
            let cheot = JbMadang.shared.cheotGilMachim()
            if cheot { Baksu.chigi(keuge: true); Jindong.hagi("arrive") }
            let cheotMal = cheot ? "첫 점지도를 그리셨습니다! 축하드립니다. " : ""
            // 2.35.0 (261026-I29, 이사장님 승인 2026-10-26 「1」) 협회가 매긴 점지도 등급(A·B·C)을 알려 드림
            let dg = Nas.gul(r["deunggeup"])
            let dgMal = dg.isEmpty ? "" : "\(dg)급 점지도로 실렸습니다. " + (dg == "B" ? "고칠 곳만 보완하면 A급이 됩니다. " : dg == "C" ? "아직 그리는 중인 길로 길손님께 알려 드립니다. 보완하면 등급이 오릅니다. " : "")
            let bm = (r["bowanMachim"] as? Int) ?? 0   // 2.13.0 같은 출발지·도착지 보완 부탁이 있었으면 보완 완료
            if bm > 0 { bowanGeumanduggi(); Task { await JbBowan.shared.bulleo(gangje: true) } }   // 2.21.0 보완 완료면 보완하기도 마침
            if bowanPilyo {   // 2.18.0 받기는 했지만 손볼 곳이 있음 — 보완 목록에도 올라가 누구든 이어서 보완
                Task { await JbBowan.shared.bulleo(gangje: true) }
                Girok.shared.namgi("jb_olim_bowan", ["id": id, "seobeo": geurinGil[i].seobeoId ?? ""])
                alrigi(cheotMal + dgMal + "올렸습니다. 고맙습니다. 다만 협회 점검에서 손볼 곳이 나와 보완 목록에도 올렸습니다. 그린 분이나 다른 봉사자 누구든 이어서 보완할 수 있습니다. " + JbBowan.jjalgeMal(mals))
                return
            }
            alrigi(cheotMal + dgMal + "올렸습니다. 협회 점검을 통과해 길눈에 실렸습니다. 고맙습니다." + (bm > 0 ? " 보완 부탁 \(bm)건이 보완 완료되었습니다." : "") + (mals.isEmpty ? "" : " 다음에 손보시면 좋을 곳도 알려 드립니다. " + JbBowan.jjalgeMal(mals)))
        } else {
            geurinGil[i].heum = mals
            geurinGil[i].heumSaek = saeks
            mokJeojang()
            Task { await JbBowan.shared.bulleo(gangje: true) }   // 2.13.0 보완 부탁 목록을 새로
            let ppal = heum.filter { ($0["saek"] as? String) == "빨강" }.count
            Girok.shared.namgi("jb_olim_heum", ["id": id, "su": ppal])
            alrigi(JbBowan.butak + " 협회 점검에서 고칠 곳이 \(max(ppal, 1))가지 나와 아직 올리지 않았습니다. " + JbBowan.jjalgeMal(mals)
                   + " 이름이 빠진 것은 이 화면에서 바로 넣고 다시 올리시면 되고, 걸음이나 표시가 빠진 구간은 다시 걸어 새로 그려 주십시오."
                   + " 처음엔 누구나 그렇습니다. 요령은 내 기록 탭 교육 마당의 \(JbMadang.doumPyeon(mals))편 동영상에 짧게 담겨 있습니다.")   // 2.22.0
        }
    }

    /// 협회 올리기 창구로 보냄 — 웹 길 보관소(jeom.php save)와 같은 모양에 목소리 토막·몸 센서 기록을 붙임
    static func bonaegi(_ g: GrGil) async -> [String: Any]? {
        let enc = JSONEncoder()
        guard let pd = try? enc.encode(g.pts), let pts = try? JSONSerialization.jsonObject(with: pd),
              let md = try? enc.encode(g.marks), let marks = try? JSONSerialization.jsonObject(with: md) else { return nil }
        var sori: [[String: Any]] = []
        for tm in g.sori ?? [] {
            var o: [String: Any] = ["st": tm.st, "cho": tm.cho, "pyosi": tm.pyosi, "t": tm.t, "pail": tm.pail]
            if let d = try? Data(contentsOf: TomakNokeum.pyeolDae.appendingPathComponent(tm.pail)) { o["b64"] = d.base64EncodedString() }
            sori.append(o)
        }
        // 2.505.0 (261218-I51) 걸으며 한 말 모두 — 협회 원본에만(길손님께는 실리지 않음). 표시를 남긴 뒤 10초 안에 하신 첫마디만 그 표시의 말로(sori)
        var nokeum: [[String: Any]] = []; var goreun = Set<String>(); var keugi = 0
        for nk in g.nokeum ?? [] {
            guard let cho = nk.cho else { continue }
            var o: [String: Any] = ["t": nk.t, "st": nk.st, "pail": nk.pail, "cho": cho]
            if let x = nk.geul { o["geul"] = x }
            if let x = nk.pyosi { o["pyosi"] = x }
            let mk = nk.pyosi != nil ? nil : g.marks.last(where: { m in
                (0...10).contains(nk.t - m.t) && abs(nk.st - m.st) <= 12 && !(m.jadong == true && m.hwagin != true) && !m.name.hasPrefix("승강장 문") })
            if let d = try? Data(contentsOf: TomakNokeum.pyeolDae.appendingPathComponent(nk.pail)), keugi + d.count < 16_000_000 {
                keugi += d.count
                let b64 = d.base64EncodedString()
                if let m = mk, cho >= 0.8, goreun.insert("\(m.st)|\(m.name)").inserted {
                    sori.append(["st": m.st, "cho": cho, "pyosi": m.name, "t": nk.t, "pail": nk.pail, "b64": b64])
                    o["soriRo"] = true
                } else { o["b64"] = b64 }
            } else { o["motSil"] = true }
            nokeum.append(o)
        }
        var body: [String: Any] = [
            "app_id": g.id, "title": (g.from.isEmpty || g.to.isEmpty) ? "" : "\(g.from) → \(g.to)",
            "from": g.from, "to": g.to, "who": JabongNae.shared.ireum, "who_kind": "jabong", "jabong": g.beonho,
            "secs": Int((g.kkeut ?? Date()).timeIntervalSince(g.sijak)), "steps": g.georeum, "stride": g.bopok,
            "bopokMode": g.bopokMode, "pts": pts, "marks": marks, "sori": sori, "app": "ios-jabong-" + JabongPan.pan
        ]
        if !nokeum.isEmpty { body["nokeum"] = nokeum }   // 2.505.0
        if g.dasi == true { body["dasi"] = true }
        if g.jul == true { body["jul"] = true }   // 폰에서 자리를 줄였던 길 — 협회가 걸음 기록(gs)으로 되살릴 수 있게 알림
        if let gd = try? enc.encode(g.gs ?? []), let gs = try? JSONSerialization.jsonObject(with: gd) { body["gs"] = gs }
        // 2.42.0 보폭 세 번 기록·보폭 근원, 2.41.0 말하며 걷기의 말 기록 — 협회 원본에 함께 남김
        if let bg = g.bopokGeunwon, !bg.isEmpty { body["bopokGeunwon"] = bg }
        if let ny = g.neungryeok { body["neungryeok"] = ny }
        if let b3 = g.bopok3, let bd = try? enc.encode(b3), let bj = try? JSONSerialization.jsonObject(with: bd) { body["bopok3"] = bj }
        if let mg = g.malgirok, !mg.isEmpty, let md2 = try? enc.encode(mg), let mj = try? JSONSerialization.jsonObject(with: md2) { body["malgirok"] = mj }
        if let yk = g.yeok, let yd = try? enc.encode(yk), let yj = try? JSONSerialization.jsonObject(with: yd) { body["yeok"] = yj }   // 2.44.0 (자봉 6단계) 지하철역 안 토막
        // 2.20.0 AI 밑그림과 견준 것 — 협회 점검에 참고로만(점지도에는 싣지 않음)
        if let m = g.mit {
            var mo: [String: Any] = ["geori": m.geori, "kkeok": m.kkeok.count]
            if let e = g.mitEotgan, let ed = try? enc.encode(e), let ej = try? JSONSerialization.jsonObject(with: ed) { mo["eotgan"] = ej }
            if let p = g.mitPajim, let pd2 = try? enc.encode(p), let pj = try? JSONSerialization.jsonObject(with: pd2) { mo["pajim"] = pj }
            body["mit"] = mo
        }
        guard let u = URL(string: "https://lvd.ada.or.kr/jeom/jeom_olligi.php"),
              let b = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        var r = URLRequest(url: u, timeoutInterval: 90)
        r.httpMethod = "POST"
        r.httpBody = b
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        guard let dr = try? await URLSession.shared.data(for: r),
              (dr.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return (try? JSONSerialization.jsonObject(with: dr.0)) as? [String: Any]
    }

    // MARK: 저장

    private var dasiSalpim = false
    /// 2.504.0 (261217-I50) 전에 올린 길이 새 협회 서버에 있는지 살펴, 없으면 폰에 남은 원본을 조용히 다시 올림(앱을 켤 때 한 번).
    ///   서버가 「찾지 못했습니다」라고 분명히 답한 것만 — 통신이 안 되거나 서버가 쉬면 아무것도 바꾸지 않음
    func dasiOlligiSalpigi() {
        guard !dasiSalpim, sangtae == .swim else { return }
        dasiSalpim = true
        let mok = geurinGil.filter { $0.olim && $0.saeSeobeo != true && ($0.georeum >= 10 || $0.yeok != nil) }.map { ($0.id, $0.seobeoId ?? "") }
        guard !mok.isEmpty else { return }
        Task {
            var eop: Set<String> = [], it: Set<String> = []
            for (id, sid) in mok {
                guard let d = try? await Tongsin.shared.getSae("jeom.php", ["a": "get", "id": sid.isEmpty ? "eopseum" : sid]),
                      let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let ok = o["ok"] as? Bool else { break }
                if ok { it.insert(id) } else if ((o["msg"] as? String) ?? "").contains("찾지 못했습니다") { eop.insert(id) }
            }
            let e = eop, t = it
            await MainActor.run {
                for i in self.geurinGil.indices {
                    if t.contains(self.geurinGil[i].id) { self.geurinGil[i].saeSeobeo = true }
                    if e.contains(self.geurinGil[i].id) {
                        self.geurinGil[i].olim = false; self.geurinGil[i].dasi = true; self.geurinGil[i].seobeoId = nil
                        self.geurinGil[i].heum = nil; self.geurinGil[i].heumSaek = nil
                    }
                }
                self.mokJeojang()
                Girok.shared.namgi("jb_dasi_olligi", ["itda": t.count, "eopda": e.count])
                if !e.isEmpty {
                    self.allim = "협회 서버를 새로 세워, 전에 올려 주신 길 \(e.count)개를 폰에서 다시 올립니다. 그대로 두시면 됩니다."
                    self.motOllinOlligi()
                }
            }
        }
    }

    func jeojang() {
        guard let g = gil else { return }
        if let d = try? JSONEncoder().encode(g) { try? d.write(to: JeomGeurigi.jigeumPail, options: .atomic) }
    }

    private func mokJeojang() {
        if let d = try? JSONEncoder().encode(geurinGil) { try? d.write(to: JeomGeurigi.mokPail, options: .atomic) }
    }

    /// 다음 판(이사장님 결정 2026-12-01 「1」 그리는 동안 조용히) — 자봉은 그리는 앱, 걷는 동안 폰은 말하지 않음.
    /// 말하는 때는 셋뿐: 시작할 때·「여기가 끝」을 찍을 때·봉사자가 물을 때(malhagi: true). 나머지는 화면 글(보이스오버)과 진동만
    /// 다음 판 — 말해도 되는 때(시작)
    private func alrigiMal(_ t: String) { alrigi(t, malhagi: true) }
    private func alrigi(_ t: String, malhagi: Bool = false) {
        allim = t
        if jjalge { return }
        if sangtae == .georeum && !malhagi { return }   // 2.41.0 말로 남긴 표시 — 소리·진동만(제 말소리가 받아쓰기에 섞이지 않게)
        SoriEngine.shared.mal(t, .annae)
    }

    // MARK: 작은 셈

    static func geori(_ a1: Double?, _ o1: Double?, _ a2: Double?, _ o2: Double?) -> Int {
        guard let a1 = a1, let o1 = o1, let a2 = a2, let o2 = o2 else { return 0 }
        return Int(WichiEngine.geori(a1, o1, a2, o2).rounded())
    }

    /// 각도들의 평균(0~360, 북쪽 근처에서 섞여도 바르게)
    static func pyeonggyun(_ gs: [Double]) -> Double {
        let p = Double.pi / 180
        let x = gs.reduce(0) { $0 + cos($1 * p) }, y = gs.reduce(0) { $0 + sin($1 * p) }
        var d = atan2(y, x) / p
        if d < 0 { d += 360 }
        return d
    }

    /// a 에서 b 로 돈 각도(-180~180, 오른쪽이 +)
    /// 2.10.1 돈 각도(오른쪽 +) → 시계 방향 시(1~11, 12와 6은 피함 — 꺾임이므로)
    static func sigye(_ d: Double) -> Int {
        var s = Int((d / 30).rounded())
        if s == 0 { s = d > 0 ? 1 : -1 }
        if s >= 6 { s = 5 } else if s <= -6 { s = -5 }
        return s > 0 ? s : 12 + s
    }

    static func gakCha(_ a: Double, _ b: Double) -> Double {
        var d = (b - a).truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d < -180 { d += 360 }
        return d
    }
}

// MARK: 화면

struct GeurigiView: View {
    @State private var tomak = TomakNokeum.kyeojim   // 2.10.0 표시마다 짧게 말 남기기
    @ObservedObject private var g = JeomGeurigi.shared
    @ObservedObject private var nk = JabongNokeum.shared   // 2.505.0 모두 녹음
    @ObservedObject private var mg = JabongMalgeotgi.shared   // 2.41.0 말하며 걷기 — 알아들은 단추 불
    @ObservedObject private var mb = JabongMunBeonho.shared   // 2.44.0 승강장 문 번호 저절로 읽기
    @State private var malgeotgi = JabongMalgeotgi.sseunda
    @ObservedObject private var s = Seoljeong.shared
    @State private var gyedanSu = ""
    @State private var bgIreum = ""       // 2.9.0 볼거리 표시
    @State private var bgMal = ""
    @State private var bgPyeol = false
    @State private var chulbal = ""       // 2.11.0 출발지·도착지 이름 직접 넣기
    @State private var dochak = ""
    @State private var kkeokMutgi = JeomGeurigi.kkeokMutgi   // 2.11.0 꺾임 여쭙기(기본 끔)
    @State private var kkeokJadong = JeomGeurigi.kkeokJadong   // 2.35.0 꺾임·굽은 길 저절로 남기기(기본 켬)
    @State private var mitAllim = JbMitgeurim.allimKyeojim   // 2.20.0 밑그림 꺾는 곳 미리 알림(처음값 켬)
    @State private var jidoBoim = JbMitgeurim.jidoKyeojim    // 2.20.0 지도 보이기
    @Environment(\.accessibilityVoiceOverEnabled) private var boiseu
    @AccessibilityFocusState private var allimChojeom: Bool
    @AccessibilityFocusState private var mureumChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // 폰이 여쭙는 말과 답하는 단추는 한 자리에
                if let m = g.mureum {
                    Text(m.mal).font(.title3.bold()).accessibilityFocused($mureumChojeom)
                    Button(m.danchu) { g.dap(true) }.buttonStyle(KeunDanchu())
                    Button("아니오 — 남기지 않기") { g.dap(false) }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["아니오"])
                }
                if !g.allim.isEmpty { Text(g.allim).font(.title3).accessibilityFocused($allimChojeom) }
                // 2.11.0 방금 마친 길 — 안내 바로 아래에 올리기 단추
                if g.sangtae == .swim, let id = g.majimakId, g.geurinGil.contains(where: { $0.id == id && !$0.olim }) {
                    Button(g.olliJung ? "올리는 중입니다" : "아직 못 올린 길 올리기 — 협회 점검을 거쳐 길눈에 실림") { g.olligi(id) }   // 다음 판 — 저절로 올리지 못했을 때만
                        .buttonStyle(KeunDanchu()).disabled(g.olliJung)
                }
                // 2.43.0 (자봉 4단계) 다 걸은 뒤 읽기 — 남긴 표시를 차례로 다시 듣기
                if g.sangtae == .swim, g.majimakGil != nil {
                    Button("방금 그린 길 차례로 다시 듣기") { SoriEngine.shared.mal(JeomGeurigi.gilIlgiMal(g.majimakGil), .annae) }
                        .buttonStyle(KeunDanchu())
                }
                switch g.sangtae {
                case .swim: sijakJeon
                case .georeum: if g.garaeIdx >= 0 { garaeNeokiHwamyeon } else { georeumJung }   // 다음 판 갈래 넣기
                case .meomchum: meomchumJung
                }
            }
            .padding()
        }
        .sokHwamyeon("점지도 그리기")
        .onAppear { WichiEngine.geurigiHwamyeon = true }      // 2.504.0 그리기 화면에 들어오면 미리 정밀 위치(출발 자리를 정확히)
        .onDisappear { WichiEngine.geurigiHwamyeon = false }
        .onChange(of: g.allim) { _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { allimChojeom = true } }
        .onChange(of: g.mureum) { m in if m != nil { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { mureumChojeom = true } } }
    }

    @ViewBuilder private var sijakJeon: some View {
        if !JbMadang.shared.cheotGil && g.geurinGil.isEmpty { CheotGilKan() }   // 2.22.0 처음 걷는 분께 세 가지만(문제 없이)
        if s.bopok > 0.2 && s.bopokJaem {
            if let b = g.butak {   // 2.14.0 길손님 부탁 길 — 안내와 그만두기 단추를 한 자리에
                Text("길손님 부탁 길: \(Butak.wiseongJari(b.sin) ? "출발지 이름 확인 필요" : b.sin) → \(b.min). 걷기 시작을 누르시면 이 이름이 들어갑니다.").font(.title3.bold())
                if JeomGeurigi.butakMok != nil {   // 2.20.0
                    Text("출발 자리에서 걷기 시작을 누르시면 AI 밑그림을 받아 들려 드립니다. " + JbMitgeurim.gyoyuk).font(.body)
                }
                Button("부탁 길 그만두기 — 그냥 그리기") { g.butakGeumanduggi() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["부탁 길 그만두기"])
            }
            if g.butak == nil, let w = g.bowan {   // 2.21.0 보완하기 — 안내와 그만두기 단추를 한 자리에
                Text("보완 길: \(w.from) → \(w.to). 걷기 시작을 누르시면 이 이름이 들어갑니다. 같은 출발지와 도착지로 올려 협회 점검을 통과하면 보완 완료가 됩니다.").font(.title3.bold())
                Button("보완 그만두기 — 그냥 그리기") { g.bowanGeumanduggi() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["보완 그만두기"])
            }
            if g.butak == nil && g.bowan == nil { JbGadeukKan() }   // 2.509.0 열 번 넘게 그린 길이면 다른 길을 부탁드림
            if JabongBopok.isanghanga(s.bopok) {   // 2.505.0 이상한 보폭으로 그리지 않게 바로 위에서 알림
                Text("지금 보폭이 \(JabongBopok.cm(s.bopok))센티미터로 보통 어른 걸음과 많이 다릅니다. 이대로 그리시면 점지도의 거리가 틀어질 수 있습니다.").font(.title3.bold())
                NavigationLink { JabongBopokView() } label: { Text("보폭 다시 재기 — 먼저 하시기를 권합니다").accessibilityInputLabels(["보폭 다시 재기"]) }.buttonStyle(KeunDanchu())
            }
            Button("걷기 시작 — 출발 자리 주소는 저절로 적습니다") {
                let cb = chulbal; chulbal = ""
                // 2.41.0 말하며 걷기 — 마이크와 받아쓰기 허락을 먼저 여쭘(허락이 없어도 단추로 그림)
                if JabongMalgeotgi.sseunda && !MalDeutgi.heorakItda { MalDeutgi.heorak { _ in g.sijak(chulbal: cb) } } else { g.sijak(chulbal: cb) }
            }.buttonStyle(KeunDanchu())
            DisclosureGroup("출발지 이름 직접 넣기 — 넣지 않으면 위성 주소") {   // 2.11.0
                TextField("출발지 이름 — 예를 들어 GS25 마로니에점 문 앞", text: $chulbal).textFieldStyle(.roundedBorder).font(.title3)
            }.font(.title3)
            if g.butak == nil && g.bowan == nil { JabongYeokKan() }   // 2.44.0 (자봉 6단계) 지하철역 안 그리기
        } else {
            NavigationLink { JabongBopokView() } label: { Text("먼저 내 보폭 재기 — 보폭이 있어야 그릴 수 있습니다").accessibilityInputLabels(["먼저 내 보폭 재기"]) }.buttonStyle(KeunDanchu())
        }
        Button("지금 상태 듣기") { g.sangtaeAllim() }.buttonStyle(KeunDanchu())
        if !g.geurinGil.isEmpty {
            // 2.11.0 줄을 누르면 그 길의 올리기·지우기·이름 고치기 화면
            DisclosureGroup("그린 길 \(g.geurinGil.count)개 펼치기 — 눌러서 올리기·지우기") {
                Mokrok5(g.geurinGil) { gil in
                    NavigationLink { GrinGilView(id: gil.id) } label: {
                        Text(JeomGeurigi.gilJul(gil)).font(.body).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }.font(.title3)
        }
        Text("걷기를 시작하면 마이크가 켜집니다. 걸으시면서 단추에 적힌 말로 말씀하시면 그 자리에 표시가 남고, 화면의 같은 단추에 불이 들어옵니다. 말 대신 단추를 누르셔도 됩니다. 꺾이는 곳, 계단, 건널목, 문에 닿는 순간 표시를 남기시면 됩니다. 단추에 없는 것도 말로 표시를 누르고 말씀하시면 그 말 그대로 남길 수 있습니다. 걸으시면서 하시는 말은 모두 녹음됩니다. 표시를 남긴 뒤 10초 안에 하신 첫마디는 시각장애인이 그 자리에서 들으시고, 나머지는 협회가 점지도를 다듬을 때만 씁니다. 사사로운 이야기를 하실 때는 잠깐 멈춤을 누르십시오. 그리는 동안 폰은 방향을 말하거나 되묻지 않습니다. 말씀하시거나 누르신 것은 그대로 남고 짧게 진동합니다. 틀렸으면 아니야라고 하시거나 방금 표시 빼기를 누르십시오.")
            .font(.body)
        DisclosureGroup("볼거리 표시 — 팽나무·동상처럼 찾아갈 것 남기기", isExpanded: $bgPyeol) { bolgeoriKan }.font(.title3)
    }

    /// 2.9.0 볼거리 표시 — 그 앞에 서서 이름과 만져지는 것을 남김
    @ViewBuilder private var bolgeoriKan: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("볼거리 바로 앞에 서서 남기십시오. 지금 자리가 그대로 담깁니다.").font(.body)
            TextField("이름 — 예를 들어 팽나무", text: $bgIreum).textFieldStyle(.roundedBorder).font(.title3)
            TextField("만져지는 것과 다가가는 법 — 예를 들어 오른손을 뻗으면 줄기가 닿습니다", text: $bgMal).textFieldStyle(.roundedBorder).font(.title3)
            Button("볼거리 남기기") {
                g.bolgeoriNamgi(bgIreum, bgMal) { ok in if ok { bgIreum = ""; bgMal = ""; bgPyeol = false } }
            }.buttonStyle(KeunDanchu())
        }
    }

    @State private var garaeBeon = ""      // 다음 판 갈래 — 출구 번호·승강장 방면 넣는 중
    @State private var garaeBeonGap = ""
    /// 다음 판(이사장님 결정 2026-12-01 「1」) 갈림길 갈래 넣기 — 시계 방향 큰 단추 열두 개, 고르면 갈래 단추, 몇 개든, 시간 제한 없이
    @ViewBuilder private var garaeNeokiHwamyeon: some View {
        let jigeum = g.garaeMal()
        Text("갈래 넣기 — " + (jigeum.isEmpty ? "아직 넣은 갈래가 없습니다." : "지금까지 \(jigeum).") +
             (g.garaeSi > 0 ? " \(g.garaeSi)시 쪽에 무엇이 있는지 골라 주십시오." : " 먼저 시계 방향을 고르십시오. 말로 2시 엘리베이터, 9시 내려가는 계단처럼 하셔도 됩니다."))
            .font(.title3)
        if g.garaeSi == 0 {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(1...12, id: \.self) { n in
                    KeunPyosiDanchu(ireum: "\(n)시", kyeojin: false) { g.garaeSi = n; g.hwamyeonMal("\(n)시 쪽입니다. 무엇이 있는지 골라 주십시오.") }
                }
            }
        } else if !garaeBeon.isEmpty {
            TextField(garaeBeon == "출구" ? "몇 번 출구입니까 — 예: 5" : "어느 방면 승강장입니까 — 예: 금호 방면(모르면 비움)", text: $garaeBeonGap)
                .textFieldStyle(.roundedBorder).font(.title3)
            Button("넣기") {
                let v = garaeBeonGap.trimmingCharacters(in: .whitespaces)
                var b = v; if b.hasSuffix("번 출구") { b = String(b.dropLast(4)) } else if b.hasSuffix("번") { b = String(b.dropLast(1)) }
                g.garaeNeoki(g.garaeSi, garaeBeon == "출구" ? (b.isEmpty ? "출구" : "\(b)번 출구") : (v.isEmpty ? "승강장" : "\(v) 승강장"))
                garaeBeon = ""; garaeBeonGap = ""
            }.buttonStyle(KeunDanchu())
            Button("그만 — 갈래 고르기로") { garaeBeon = ""; garaeBeonGap = "" }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["그만"])
        } else {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(g.yeokGarae + (g.yeokMode ? JeomGeurigi.GARAE_JONG : JeomGeurigi.GARAE_BAKKAT), id: \.self) { n in
                    KeunPyosiDanchu(ireum: n, kyeojin: false) {
                        if n == "출구" || n == "승강장" { garaeBeon = n } else { g.garaeNeoki(g.garaeSi, n) }
                    }
                }
            }
            Button(g.malDeutneun ? "듣는 중입니다" : "말로 넣기 — \(g.garaeSi)시 쪽에 있는 것을 말씀하십시오") { g.malloGarae() }.buttonStyle(KeunDanchu())
            Button("시계 방향 다시 고르기") { g.garaeSi = 0 }.buttonStyle(KeunDanchu())
        }
        if !jigeum.isEmpty { Button("방금 넣은 갈래 빼기") { g.garaeBbaegi() }.buttonStyle(KeunDanchu()) }
        Button("갈래 다 넣었습니다 — 이어 걷기") { g.garaeKkeut() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["갈래 다 넣었습니다"])
    }

    @ViewBuilder private var georeumJung: some View {
        // 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) — 지금 필요한 것부터 가까이, 관계있는 것끼리 묶어서
        // ⓪ 2.505.0 (261218-I51, 이사장님 지시 12-17) 녹음 중 — 간단한 표시 한 줄. 마이크가 막혀 있으면 그 자리에서 바로 켜러 감
        if nk.dolda {
            Text("● 녹음 중").font(.title3.bold()).foregroundColor(.red).accessibilityLabel("녹음 중")
        } else if TomakNokeum.kyeojim {
            if !JabongNokeum.heorakItda {
                Text("녹음되지 않고 있습니다. 마이크 허락이 꺼져 있습니다.").font(.title3)
                Button("마이크 켜기 — 설정 열기") { SeoljeongDanyeo.shared.yeolgi(.maik, "jb.maik") }
                    .buttonStyle(KeunDanchu()).danyeoJari("jb.maik").accessibilityInputLabels(["마이크 켜기"])
            } else {
                Text("녹음되지 않고 있습니다.").font(.title3)
                Button("녹음 다시 시작") { g.maikSaero() }.buttonStyle(KeunDanchu())
            }
        }
        // ① 방금 들은 말·방금 남긴 것 — 맨 위에서 보고 바로 밑 단추로 빼거나 고침
        if !g.deureunMal.isEmpty || !g.deureunGyeol.isEmpty {
            Text("방금 들은 말").font(.headline).accessibilityAddTraits(.isHeader)
            Text(g.deureunMal.isEmpty ? "단추로 남김" : "「\(g.deureunMal)」").font(.title3)
            if !g.deureunGyeol.isEmpty { Text(g.deureunGyeol).font(.title3) }
            // 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 단추로 남긴 것은 누른 단추 묶음 바로 밑에서 고침 — 여기는 말로 남긴 것만
            if let nm = g.banggeumIreum, gochimMukkeum == nil {
                Button("방금 것 빼기 — \(nm)") { g.banggeumBbaegi() }.buttonStyle(KeunDanchu())
                Button("말로 다시 고치기 — \(nm) 자리에서") { g.malloPyosi(1) }.buttonStyle(KeunDanchu())
            }
            if g.deureunMotalm {
                Button("들은 말 그대로 표시로 남기기") { g.motalmNamgigi() }.buttonStyle(KeunDanchu())
                Button("말로 다시 하기 — 그 말을 한 자리에") { g.malloPyosi(1) }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["말로 다시 하기"])
            }
        }
        // 2.35.0 저절로 남긴 뒤 30초 동안 — 틀렸으면 바로 뺌
        if let t = g.jadongMa, Date().timeIntervalSince(t) < 30 {
            Button("방금 저절로 남긴 표시 빼기") { g.jadongBbaegi() }.buttonStyle(KeunDanchu())
        }
        // ② 지금 상황 — 계단·에스컬레이터·엘리베이터·횡단보도 안이면 그 끝을 맨 앞에
        if let yj = g.yeolinJjak {
            Text("지금 \(yj.jong) 중").font(.headline).accessibilityAddTraits(.isHeader)
            KeunPyosiDanchu(ireum: yj.kkeut, kyeojin: mg.bul == yj.kkeut) { g.danchuPyosi(yj.kkeut) }
            if yj.jong == "계단" { Button("계단 칸 수 말하기 — 예: 16, 16, 13") { g.malloPyosi(2) }.buttonStyle(KeunDanchu()) }
            if yj.jong == "엘리베이터" {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(JabongYeok.CHEUNG, id: \.self) { n in KeunPyosiDanchu(ireum: n, kyeojin: false) { g.danchuPyosi(n) } }
                }
            }
        }
        // ③ 역 안 — 카메라(장면·문 번호 읽기·동영상)는 확인 칸 바로 밑
        if g.yeokMode {
            if mb.kyeojim, let ss = mb.ses { JabongKameraJangmyeon(ses: ss).frame(height: 240).clipShape(RoundedRectangle(cornerRadius: 12)) }   // 카메라가 비추는 장면
            Button(mb.kyeojim ? "카메라 — 켜짐(장면·문 번호 읽기·동영상), 누르면 끔" : "카메라 — 꺼짐, 누르면 켬(장면·문 번호 읽기·동영상)") {
                if mb.kyeojim { mb.kkeugi(); JabongMunBeonho.mal("카메라를 껐습니다.") } else { mb.kyeogiAnnae(gilId: g.gil?.id, soriDo: !JabongMalgeotgi.sseunda && !TomakNokeum.kyeojim) }
            }.buttonStyle(KeunDanchu())
        }
        // ④ 큰 단추 — 걸으며 만나는 차례로 묶고 묶음마다 제목(보이스오버 제목 이동으로 건너뜀). 단추 글자가 곧 말로 할 말
        ForEach(Array((g.yeokMode ? JabongYeok.MUKKEUM : JeomGeurigi.MUKKEUM).enumerated()), id: \.offset) { mi, mk in
            Text(mk.0).font(.headline).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(mk.1, id: \.self) { n in KeunPyosiDanchu(ireum: n, kyeojin: mg.bul == n) { g.danchuPyosi(n) } }
            }
            // 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 방금 누른 단추의 묶음 바로 밑에 고치기 칸 — 맨 위나 맨 아래 펼치기까지 찾아가지 않게
            if gochimMukkeum == mi, let nm = g.banggeumIreum { gochimKan(nm) }
            // 바깥 길 — 음향신호기는 횡단보도 묶음 바로 밑
            if !g.yeokMode && mk.0 == "횡단보도" {
                Button("음향신호기 울리기 — 신호 안내") { SinhogiEngine.shared.ulligi(2) }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["음향신호기 울리기"])   // 2.40.0
            }
        }
        // ⑤ 마치기 — 늘 같은 자리. 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 출발지·도착지 이름 적기를 펼치기 맨 아래에서 마치기 바로 위로(도착지가 주소로 남지 않게)
        Text("출발지·도착지 이름").font(.headline).accessibilityAddTraits(.isHeader)
        TextField("출발지 이름 — 지금 \(g.gilFrom.isEmpty ? "없음" : g.gilFrom)", text: $chulbal).textFieldStyle(.roundedBorder).font(.title3)
        TextField("도착지 이름 — 예: 서울특별시의회 본관 입구", text: $dochak).textFieldStyle(.roundedBorder).font(.title3)
        if !chulbal.isEmpty || !dochak.isEmpty {
            Button("이름 적기") { g.ireumGochigi(nil, chulbal: chulbal, dochak: dochak); chulbal = ""; dochak = "" }.buttonStyle(KeunDanchu())
        }
        Button(g.yeokMode ? "여기가 끝 — 다 걸었습니다" : "다 걸었습니다") { g.kkeut() }.buttonStyle(KeunDanchu())
        // 말하며 걷기로 마이크가 켜져 있으면 「말로 표시」 단추는 필요 없음
        if !mg.kyeojim {
            Button(g.malDeutneun ? "말로 표시 — 듣는 중" : "말로 표시 — 누르고 계단 시작처럼 말씀하십시오") { g.malloPyosi() }
                .buttonStyle(KeunDanchu())
        }
        // ⑥ 바깥 길에서만 — 지도(눈으로 보시는 분께, 화면낭독기에는 가림)·볼거리. 역 안은 위성이 닿지 않아 뺌
        if !g.yeokMode {
            if jidoBoim && !boiseu {
                JbJidoView { JeomGeurigi.jidoGeurim(JeomGeurigi.shared.gil, banghyang: WichiEngine.shared.nachimban) }
                    .frame(height: UIScreen.main.bounds.height * 0.45)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
            }
            DisclosureGroup("볼거리 표시 — 팽나무·동상처럼 찾아갈 것 남기기", isExpanded: $bgPyeol) { bolgeoriKan }.font(.title3)   // 2.9.0
        }
        // ⑦ 맨 아래 — 켜고 끄는 설정과 그 밖의 표시
        DisclosureGroup("다른 표시와 도구 펼치기") {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(g.yeokMode ? JabongYeok.deoPyosi : JeomGeurigi.MARKS.filter { !JeomGeurigi.KEUN_DANCHU.contains($0) }, id: \.self) { n in
                    Button(n) { g.danchuPyosi(n) }.buttonStyle(KeunDanchu())
                }
                Button("지금 상태 듣기") { g.sangtaeAllim() }.buttonStyle(KeunDanchu())
                Button("잠깐 멈춤") { g.jamkkan() }.buttonStyle(KeunDanchu())
                // 2.41.0 말하며 걷기 켜고 끄기(처음 켬)
                Toggle("말하며 걷기 — 걸으며 단추에 적힌 말로 표시", isOn: $malgeotgi).font(.title3)
                    .onChange(of: malgeotgi) { v in
                        JabongMalgeotgi.sseunda = v
                        if v { MalDeutgi.heorak { _ in g.maikSaero() } } else { g.maikSaero() }
                    }
                // 2.11.0 안내 말소리 끄기 — 끄면 화면 글자로만(설정의 말소리와 같은 스위치)
                // 261019 이사장님 승인 「1」 — 실제로 없는 「진동」 말을 뺌
                Toggle("안내 말소리 — 끄면 화면 글자로만", isOn: $s.malKyeojim).font(.title3)
                Toggle("꺾임·굽은 길 저절로 남기기 — 몸이 돈 것을 폰이 알아채 남김", isOn: $kkeokJadong)   // 2.35.0
                    .font(.title3).onChange(of: kkeokJadong) { v in JeomGeurigi.kkeokJadong = v }
                Toggle("꺾임 여쭙기 — 저절로 남기기를 껐을 때, 방향이 크게 바뀌면 폰이 먼저 여쭘", isOn: $kkeokMutgi)
                    .font(.title3).onChange(of: kkeokMutgi) { v in JeomGeurigi.kkeokMutgi = v }
                Toggle("AI 밑그림 꺾는 곳 미리 알림 — 15미터 앞에서 한 번", isOn: $mitAllim)   // 2.20.0
                    .font(.title3).onChange(of: mitAllim) { v in JbMitgeurim.allimKyeojim = v }
                Toggle("지도 보이기 — 눈으로 보시는 분께, 화면낭독기에는 가림", isOn: $jidoBoim)
                    .font(.title3).onChange(of: jidoBoim) { v in JbMitgeurim.jidoKyeojim = v }
                Toggle("걸으며 하는 말 모두 녹음", isOn: $tomak)
                    .font(.title3).onChange(of: tomak) { v in TomakNokeum.kyeojim = v; if v { MalDeutgi.heorak { _ in g.maikSaero() } } else { g.maikSaero() } }
            }
        }.font(.title3)
    }

    /// 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 단추로 방금 남긴 표시가 든 큰 단추 묶음 차례 — 말로 남긴 것(맨 위에서 고침)이나 묶음에 없는 것은 nil
    private var gochimMukkeum: Int? {
        guard g.deureunMal.isEmpty, let nm = g.banggeumIreum else { return nil }
        let mok = g.yeokMode ? JabongYeok.MUKKEUM : JeomGeurigi.MUKKEUM
        let b = JeomGeurigi.bulDanchu(nm)
        return mok.firstIndex { $0.1.contains(b) || $0.1.contains(nm) }
    }

    /// 2.503.0 (이사장님 지시 2026-12-09 16시 33분 「고칠 것은 쓰던 단추 바로 가까이」) 방금 누른 단추 바로 밑 고치기 칸 — 빼기·말로 고치기, 계단이면 칸수 고치기까지 그 자리에서
    @ViewBuilder private func gochimKan(_ nm: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("방금 남긴 것 — \(nm). 틀렸으면 여기서 고치십시오.").font(.title3.bold())
            Button("빼기 — \(nm)") { g.banggeumBbaegi() }.buttonStyle(KeunDanchu())
            Button("말로 다시 고치기 — \(nm) 자리에서") { g.malloPyosi(1) }.buttonStyle(KeunDanchu())
            if nm.contains("계단"), let n = g.majimakGyedan {
                TextField("계단 칸수 — 지금 \(n)칸", text: $gyedanSu)
                    .keyboardType(.numberPad).textFieldStyle(.roundedBorder).font(.title3)
                if !gyedanSu.isEmpty {
                    Button("계단 칸수 고치기") {
                        if let k = Int(gyedanSu.trimmingCharacters(in: .whitespaces)), k > 0 { g.gyedanGochigi(k); gyedanSu = "" }
                    }.buttonStyle(KeunDanchu())
                }
            }
        }
        .padding(10)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(red: 1, green: 0.8, blue: 0), lineWidth: 4))
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var meomchumJung: some View {
        Button("다시 걷기") { g.dasiGeotgi() }.buttonStyle(KeunDanchu())
        Button("다 걸었습니다 — 여기까지로 마치기") { g.kkeut() }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["다 걸었습니다"])
        Button("지금 상태 듣기") { g.sangtaeAllim() }.buttonStyle(KeunDanchu())
    }
}

/// 2.11.0 그린 길 하나 — 올리기, 출발지·도착지 이름 고치기, 지우기(한 번 되물음)
struct GrinGilView: View {
    let id: String
    @ObservedObject private var g = JeomGeurigi.shared
    @Environment(\.dismiss) private var dismiss
    @State private var chulbal = ""
    @State private var dochak = ""
    @State private var jiulkka = false
    @Environment(\.accessibilityVoiceOverEnabled) private var boiseu
    @AccessibilityFocusState private var allimChojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let gil = g.geurinGil.first(where: { $0.id == id }) {
                    if !g.allim.isEmpty { Text(g.allim).font(.title3).accessibilityFocused($allimChojeom) }
                    Text(JeomGeurigi.gilJul(gil)).font(.title3)
                    if !gil.olim {
                        Button(g.olliJung ? "올리는 중입니다" : "이 길 올리기 — 협회 점검을 거쳐 길눈에 실림") { g.olligi(id) }
                            .buttonStyle(KeunDanchu()).disabled(g.olliJung)
                    }
                    if let h = gil.heum, !h.isEmpty {
                        // 2.13.0 고칠 곳을 빛깔과 함께, 빨강은 깜박임 — 펼치지 않아도 바로 보이게
                        Text("협회 점검에서 나온 고칠 곳 \(h.count)가지").font(.title3.bold())
                        ForEach(Array(h.enumerated()), id: \.offset) { k, m in
                            HeumJul(saek: (gil.heumSaek ?? [])[safe: k] ?? "빨강", mal: m)
                        }
                        Button("고칠 곳 말로 듣기") {
                            SoriEngine.shared.modu_geodugi()
                            for (k, m) in h.enumerated() { SoriEngine.shared.mal("\(k + 1). \((gil.heumSaek ?? [])[safe: k] ?? "빨강"). \(m)") }
                        }.buttonStyle(KeunDanchu())
                    }
                    // 2.20.0 AI 밑그림과 견준 것 — 막지 않음, 까닭을 남기시도록
                    if let e = gil.mitEotgan, !e.isEmpty {
                        Text("AI 밑그림과 15미터 넘게 어긋난 구간 \(e.count)곳 — 실제 길이 정답입니다").font(.title3.bold())
                        ForEach(Array(e.enumerated()), id: \.offset) { k, x in
                            Text(JbMitgeurim.eotganMal(x)).font(.title3).fixedSize(horizontal: false, vertical: true)
                            Button("까닭 말로 남기기 — 구간 \(k + 1)") { g.kkadakMallo(id, k) }.buttonStyle(KeunDanchu())
                        }
                    }
                    if let p = gil.mitPajim, !p.isEmpty {
                        Text("꺾임 표시가 빠졌을 수 있는 곳 \(p.count)곳").font(.title3.bold())
                        ForEach(Array(p.enumerated()), id: \.offset) { _, x in HeumJul(saek: "주황", mal: JbMitgeurim.pajimMal(x)) }
                    }
                    if gil.mit != nil && JbMitgeurim.jidoKyeojim && !boiseu {
                        JbJidoView { JeomGeurigi.jidoGeurim(JeomGeurigi.shared.geurinGil.first(where: { $0.id == id }), banghyang: nil) }
                            .frame(height: UIScreen.main.bounds.height * 0.45)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .accessibilityHidden(true)
                    }
                    DisclosureGroup("출발지·도착지 이름 고치기") {
                        VStack(alignment: .leading, spacing: 10) {
                            TextField("출발지 — 지금 \(gil.from.isEmpty ? "없음" : gil.from)", text: $chulbal).textFieldStyle(.roundedBorder).font(.title3)
                            TextField("도착지 — 지금 \(gil.to.isEmpty ? "없음" : gil.to)", text: $dochak).textFieldStyle(.roundedBorder).font(.title3)
                            Button("이름 적기") { g.ireumGochigi(id, chulbal: chulbal, dochak: dochak); chulbal = ""; dochak = "" }.buttonStyle(KeunDanchu())
                        }
                    }.font(.title3)
                    if jiulkka {
                        Text("이 길을 지울까요? 폰 안의 길과 목소리 토막이 지워집니다." + (gil.olim ? (gil.saeSeobeo == true ? " 협회에 올린 길은 그대로 남습니다." : " 이 길은 협회 서버에 아직 없을 수 있어, 지우시면 되찾지 못할 수 있습니다.") : "")).font(.title3.bold())
                        Button("네 — 이 길 지우기") { jiulkka = false; g.jiugi(id); dismiss() }.buttonStyle(KeunDanchu())
                        Button("아니오 — 지우지 않기") { jiulkka = false }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["아니오"])
                    } else {
                        Button("이 길 지우기 — 잘못 그렸을 때") { jiulkka = true }.buttonStyle(KeunDanchu()).accessibilityInputLabels(["이 길 지우기"])
                    }
                } else {
                    Text("이 길은 지워졌습니다.").font(.title3)
                }
            }
            .padding()
        }
        .sokHwamyeon("그린 길")
        .onChange(of: g.allim) { _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { allimChojeom = true } }
    }
}

extension JeomGeurigi {
    /// 2.11.0 그리는 중인 길의 출발지 이름
    var gilFrom: String { gil?.from ?? "" }

    /// 그린 길 한 줄
    static func gilJul(_ g: GrGil) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일 H시 m분"
        let geori = Int(Double(g.georeum) * g.bopok)
        let eodi = g.from.isEmpty ? "" : " \(g.from)에서" + (g.to.isEmpty ? "" : " \(g.to)까지")
        let sangtae = g.olim ? ", 올림" : ((g.heum?.isEmpty == false) ? ", 고칠 곳 있음" : ", 올리기 전")
        return "\(f.string(from: g.sijak))\(eodi), \(g.georeum)걸음 약 \(geori)미터, 표시 \(g.marks.count)개" + sangtae
    }
}


/// 2.41.0 (261129-I40) 걷는 화면 큰 표시 단추 — 두 칸 판에 크게, 말로 알아들으면 노랗게 불
struct KeunPyosiDanchu: View {
    let ireum: String
    let kyeojin: Bool
    let f: () -> Void
    private let nam = Color(red: 0.07, green: 0.2, blue: 0.43)
    var body: some View {
        Button(action: f) {
            Text(ireum).font(.title3.bold()).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 88)
                .padding(6)
                .foregroundColor(kyeojin ? nam : .white)
                .background(kyeojin ? Color(red: 1, green: 0.8, blue: 0) : nam)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(kyeojin ? Color.red : Color.clear, lineWidth: 4))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityLabel(kyeojin ? "\(ireum), 알아들음" : ireum)
    }
}
