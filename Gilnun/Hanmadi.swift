// 인터넷 없이 한마디 설명(카메라 눈 묶음 8) — 앱 2.23.0 (빌드 260930-10, 대표님 승인 "8번 이어 짓기")
// 카메라에 잡힌 것을 폰 안에서 대강 한마디로 알려 드립니다(보기: "컵, 책상").
// 애플이 폰에 열어 둔 사진 갈래 알아보기(Vision)와 글자·사람 알아보기만 쓰며, 인터넷과 요금이 들지 않습니다.
// 자세한 설명은 둘러보기 탭의 사진 읽어 주기가 맡습니다. 사진은 담지도 보내지도 않습니다.
import SwiftUI
import AVFoundation
import Vision
import UIKit

final class Hanmadi: NSObject, ObservableObject {
    static let shared = Hanmadi()

    @Published private(set) var kyeojim = false
    @Published private(set) var sangtae = ""
    @Published private(set) var majimak = ""

    private let jul = DispatchQueue(label: "gilnun.hanmadi")
    // 아래는 jul 에서만
    private var ingneun = false
    private var apL = Set<String>(), apSu = 0, apGeul = false   // 앞 장에서 본 것
    // 아래는 메인에서만
    private var malHan = ""
    private var malL: [String: Date] = [:]      // 물건마다 마지막으로 본 때
    private var daegi = false                   // 새로 보이거나 다시 보인 물건이 있어 말할 차례를 기다림
    private var malT = Date.distantPast
    private var saeT = Date()
    private var sigye: Timer?

    // MARK: 켜기·끄기

    func kyeogi() {
        KameraNunIl.hollo()
        guard !kyeojim else { return }
        // 2.104.0 (261024-I58) 영상통화가 카메라를 쓰는 동안에는 켜지 않음(통화 영상을 빼앗지 않게, 안드로이드와 같음)
        if GinGeup.shared.kameraSseuneunJung { SoriEngine.shared.kkokMal("보아드림 통화 중에는 카메라 눈을 쓸 수 없습니다."); return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: sijak()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async {
                    if ok { self.sijak() } else { SoriEngine.shared.kkokMal("카메라를 쓸 수 없어 한마디 설명을 켜지 못했습니다.") }
                }
            }
        default:
            SeoljeongDanyeo.shared.kameraMakhim("dul.hanmadi")   // 2.507.0 바로 켜러 가고, 마치면 이 자리로
        }
    }

    private func sijak() {
        KameraNunIl.jariBiugi("hanmadi")   // 2.511.0 눈은 하나 — 한 가지만 볼 때는 다른 것을 쉬게, 함께 볼 때는 그대로
        jul.async { self.apL = []; self.apSu = 0; self.apGeul = false }
        Nun.shared.deul("hanmadi", gan: 1, gakkai: false, jul: jul, jang: { [weak self] j in self?.jang(j) }) { ok in
            guard ok else { SoriEngine.shared.kkokMal("카메라를 열지 못했습니다."); return }
            self.kyeojim = true
            self.malHan = ""
            self.saeT = Date()
            self.sangtae = "살피는 중입니다."
            UIApplication.shared.isIdleTimerDisabled = true
            if !BogiNun.shared.kyeojim { self.mal("한마디 설명을 시작합니다. 폰 뒤쪽 카메라를 궁금한 쪽으로 향해 주십시오.", sseuGi: true) }
            Girok.shared.namgi("hanmadi", ["kyeogi": true])
            self.sigye?.invalidate()
            self.sigye = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.salpigi() }
        }
    }

    func kkeugi(malHagi: Bool = true) {
        Nun.shared.naga("hanmadi")
        sigye?.invalidate(); sigye = nil
        guard kyeojim else { return }
        kyeojim = false
        sangtae = ""
        UIApplication.shared.isIdleTimerDisabled = false
        if malHagi { SoriEngine.shared.kkokMal("한마디 설명을 멈췄습니다.", .jeongbo) }
    }

    func dasiDeutgi() {
        if !majimak.isEmpty { SoriEngine.shared.kkokMal(majimak) }
        else { SoriEngine.shared.kkokMal(kyeojim ? "살피는 중입니다." : "한마디 설명이 꺼져 있습니다.") }
    }

    /// 5분 동안 새로 알린 것이 없으면 카메라를 끔(배터리)
    private func salpigi() {
        guard kyeojim, !BogiNun.shared.kyeojim, Date().timeIntervalSince(saeT) > 300 else { return }
        kkeugi(malHagi: false)
        mal("5분 동안 새로 알려 드릴 것이 없어 카메라를 껐습니다.", sseuGi: true)
    }

    // MARK: 한 장마다(jul) — 1초에 한 번

    private func jang(_ j: NunJang) {
        guard !ingneun else { return }
        let px = j.px
        ingneun = true
        defer { ingneun = false }
        // 2.512.0 두 장에 함께 보인 것만 — 한마디가 통째로 같아야 말하던 것은, 손에 들면 조금씩 달라져 거의 말하지 못했음
        let (l, su, geul) = Hanmadi.gallae(px, j.bang)
        let gat = l.filter { apL.contains($0) }
        let hwakjeong = Hanmadi.malMandeulgi(Array(gat.prefix(4)), min(su, apSu), geul && apGeul, hamkke: BogiNun.shared.kyeojim)
        apL = Set(l); apSu = su; apGeul = geul
        guard !hwakjeong.isEmpty else { return }
        DispatchQueue.main.async { self.allida(hwakjeong) }
    }

    /// 사진 갈래 셋까지 + 사람 수 + 글자 여부를 한마디로
    static func salpyeoBogi(_ px: CVPixelBuffer, _ bang: CGImagePropertyOrientation, geulMal: Bool = true) -> String {
        let (l, su, geul) = gallae(px, bang)
        return malMandeulgi(Array(l.prefix(4)), su, geul && geulMal, hamkke: false)
    }
    /// 2.512.0 사진 갈래(우리말, 또렷한 차례로 여섯까지), 사람 수, 글자 여부
    static func gallae(_ px: CVPixelBuffer, _ bang: CGImagePropertyOrientation) -> ([String], Int, Bool) {
        let gal = VNClassifyImageRequest()
        let saram = VNDetectHumanRectanglesRequest()
        let geul = VNDetectTextRectanglesRequest()
        let h = VNImageRequestHandler(cvPixelBuffer: px, orientation: bang, options: [:])
        try? h.perform([gal, saram, geul])
        return (Hanmadi.neolbeunMalPpaegi(ireumDeul(gal.results ?? [])), (saram.results ?? []).filter { $0.confidence > 0.5 }.count, (geul.results ?? []).count >= 2)
    }
    /// 사진 갈래를 우리말 이름으로(또렷한 차례로 여섯까지) — 공간 보기도 함께 씀
    static func ireumDeul(_ l: [VNClassificationObservation]) -> [String] {
        var ireum: [String] = []
        for o in l.sorted(by: { $0.confidence > $1.confidence }) where o.confidence >= 0.35 {
            guard let k = Hanmadi.urimal[o.identifier], !ireum.contains(k) else { continue }
            ireum.append(k)
            if ireum.count >= 6 { break }
        }
        // 흰 벽이나 종이를 하늘로 잘못 보는 일 — 하늘·구름·눈은 바깥 것이 함께 보일 때만
        let heuin: Set<String> = ["하늘", "밤하늘", "노을", "맑은 하늘", "흐린 하늘", "구름", "눈", "얼음", "비"]
        let bakkat: Set<String> = ["나무", "건물", "높은 건물", "도시 풍경", "산", "언덕", "길", "거리", "바다", "강", "호수", "숲", "풀밭", "풀과 나무", "지붕", "다리", "탑", "물가", "바닷가"]
        if !ireum.contains(where: { bakkat.contains($0) }) { ireum.removeAll { heuin.contains($0) } }
        return ireum
    }
    /// 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 「키보드, 컴퓨터, 책상처럼 단어만」 — 또렷한 이름이 있으면 가구·전자 제품 같은 넓은 말은 뺌
    static func neolbeunMalPpaegi(_ l: [String]) -> [String] {
        let neolbeun: Set<String> = ["가구", "전자 제품", "가전제품", "그릇이나 통", "식기", "조리 기구", "사무용품", "연장", "천", "먹을 것", "마실 것", "방 안"]
        let n = l.filter { !neolbeun.contains($0) }
        return n.isEmpty ? l : n
    }
    /// 함께 볼 때는 사람과 글자는 다른 일꾼이 말하므로 뺌. 「보입니다」 없이 낱말만
    static func malMandeulgi(_ ireum: [String], _ su0: Int, _ geul: Bool, hamkke: Bool) -> String {
        var jogak: [String] = []
        let su = hamkke ? 0 : su0
        if su == 1 { jogak.append("사람 한 명") }
        else if su > 1 { jogak.append("사람 \(su)명") }
        if !ireum.isEmpty {
            // 사람을 따로 셌으면 갈래의 사람은 뺌
            let nam = (su > 0 || hamkke) ? ireum.filter { $0 != "사람" && $0 != "어린이" } : ireum
            if !nam.isEmpty { jogak.append(nam.joined(separator: ", ")) }
        }
        if geul && !hamkke { jogak.append("글자") }
        return jogak.joined(separator: ", ")
    }

    // MARK: 알리기(메인)

    private func allida(_ m: String) {
        guard kyeojim else { return }
        let now = Date()
        // 2.515.0 빌드 6 (261223-I143, 이사장님 12-23 14시 44분 메타 안경 시험) 「카메라가 비추었던 지점을 다시 보면 … 취소해 줘」 — 전에는 30초 안에 말한 물건은 다시 보아도 말하지 않았음.
        //   이제 눈을 돌렸다가(3초 넘게 안 보임) 다시 보면 곧 말하고, 그대로 보고 계시면 15초마다 다시 말함
        let l = m.components(separatedBy: ", ")
        for x in l where now.timeIntervalSince(malL[x] ?? .distantPast) > 3 { daegi = true }
        for x in l { malL[x] = now }
        malL = malL.filter { now.timeIntervalSince($0.value) < 30 }
        guard daegi || now.timeIntervalSince(malT) >= 15, now.timeIntervalSince(malT) >= (BogiNun.shared.kyeojim ? 5 : 4) else { return }
        daegi = false
        malT = now; saeT = now
        malHan = m
        majimak = m + "."
        sangtae = majimak
        mal(majimak, .annae)   // 2.89.0 / 2.59.0 (261017-I43 / 261017-A47, 이사장님 승인 2026-10-17) 카메라 눈 말소리를 끄시면 화면 글자로만
    }

    private func mal(_ t: String, _ g: MalGeup = .annae, sseuGi: Bool = false, jong: NunHubo.Jong = .hanmadi) {
        if !Seoljeong.shared.kameraMal && !sseuGi { return }
        NunMal.shared.deo(t, jong, g, sseuGi: sseuGi)   // 2.511.0 눈의 입은 하나
    }

    /// 애플 사진 갈래 이름을 우리말로 — 여기에 없는 갈래는 말하지 않음(뜻이 넓거나 헷갈리는 것은 일부러 뺌)
    static let urimal: [String: String] = [
        // 2.512.0 (261220) 애플이 실제로 쓰는 갈래 이름과 맞대어, 이름이 달라 말하지 못하던 것과 흔한 물건을 더함
        "house_single": "집", "oranges": "귤", "computer_monitor": "모니터", "computer_tower": "컴퓨터", "iphone": "휴대전화", "basket_container": "바구니", "eyeglasses": "안경", "glove_other": "장갑",
        "electric_fan": "선풍기", "kitchen_oven": "오븐", "kitchen_sink": "개수대", "kitchen_faucet": "수도꼭지", "bathroom_faucet": "수도꼭지", "washbasin": "세면대", "toilet_seat": "변기", "bath": "욕조",
        "storefront": "가게", "interior_shop": "가게 안", "interior_room": "방 안", "dining_room": "식당 방", "chair_other": "의자", "armchair": "안락의자", "folding_chair": "접는 의자", "swivel_chair": "회전의자",
        "stool": "등받이 없는 의자", "seat": "좌석", "furniture": "가구", "crib": "아기 침대", "bedding": "이불", "cubicle": "칸막이 책상", "closet": "옷장", "clothesline": "빨랫줄",
        "laundry_machine": "세탁기", "dishwasher": "식기세척기", "toaster": "토스터", "blender": "믹서기", "vacuum": "청소기", "iron_clothing": "다리미", "thermostat": "온도 조절기", "stereo": "오디오",
        "speakers_music": "스피커", "microphone": "마이크", "consumer_electronics": "전자 제품", "appliance": "가전제품", "keypad": "숫자 단추판", "calculator": "계산기", "typewriter": "타자기", "joystick": "조이스틱",
        "gamepad": "게임기", "light": "불빛", "light_bulb": "전구", "flashlight": "손전등", "candlestick": "촛대", "printed_page": "글이 적힌 종이", "handwriting": "손글씨", "envelope": "봉투",
        "receipt": "영수증", "ticket": "표", "credit_card": "카드", "passport": "여권", "calendar": "달력", "map": "지도", "chart": "도표", "whiteboard": "흰 칠판",
        "chalkboard": "칠판", "sticky_note": "붙임쪽지", "currency": "돈", "checkbook": "통장", "coupon": "할인권", "office_supplies": "사무용품", "briefcase": "서류 가방", "purse": "손가방",
        "luggage": "여행 가방", "suitcase": "여행 가방", "cardboard_box": "종이 상자", "container": "그릇이나 통", "carton": "종이갑", "jar": "유리병", "jug": "물병", "thermos": "보온병",
        "drinking_glass": "유리잔", "teapot": "찻주전자", "pan": "프라이팬", "pot_cooking": "냄비", "cookware": "조리 기구", "tableware": "식기", "cutting_board": "도마", "ladle": "국자",
        "wine_bottle": "포도주병", "paper_bag": "종이 가방", "bucket": "양동이", "broom": "빗자루", "mop": "대걸레", "hoodie": "모자 달린 옷", "suit": "양복", "necktie": "넥타이",
        "scarf": "목도리", "footwear": "신발", "sandal": "샌들", "boot": "장화", "high_heel": "굽 높은 구두", "loafer": "구두", "mask": "마스크", "headgear": "모자",
        "textile": "천", "gift": "선물", "balloon": "풍선", "stuffed_animals": "인형", "timepiece": "시계", "hourglass": "모래시계", "compass": "나침반", "syringe": "주사기",
        "thermometer": "온도계", "crutch": "목발", "stroller": "유모차", "tool": "연장", "hammer": "망치", "screwdriver": "드라이버", "rope": "줄", "cord": "전선",
        "ramen": "라면", "pasta": "국수", "spaghetti": "스파게티", "fried_chicken": "닭튀김", "seafood": "해산물", "tomato": "토마토", "potato": "감자", "onion": "양파",
        "carrot": "당근", "lemon": "레몬", "melon": "참외나 멜론", "pear": "배", "peach": "복숭아", "persimmon": "감", "mandarine": "귤", "pineapple": "파인애플",
        "corn": "옥수수", "nut": "견과", "yogurt": "요구르트", "soda": "탄산음료", "red_wine": "포도주", "birthday_cake": "생일 케이크", "donut": "도넛", "dumpling": "만두",
        "steak": "고기", "sausage": "소시지", "automobile": "자동차", "van": "승합차", "semi_truck": "큰 트럭", "train_real": "기차", "train_station": "기차역", "police_car": "경찰차",
        "ambulance": "구급차", "firetruck": "소방차", "aircraft": "비행기", "escalator": "에스컬레이터", "elevator": "엘리베이터", "path": "길", "road_other": "길", "street_sign": "거리 표지판",
        "lamppost": "가로등", "pole": "기둥", "playground": "놀이터", "hospital": "병원", "museum": "박물관", "library": "도서관", "theater": "극장", "cityscape": "도시 풍경",
        "brick": "벽돌", "roof": "지붕", "porch": "현관", "balcony": "발코니", "extinguisher": "소화기", "mailbox": "우편함", "flag": "깃발", "pool": "수영장",
        "foliage": "나뭇잎", "decorative_plant": "화초", "vegetation": "풀과 나무", "bouquet": "꽃다발", "flower_arrangement": "꽃꽂이", "christmas_tree": "성탄 나무", "water_body": "물가", "waterfall": "폭포",
        "shore": "물가", "land": "땅", "rocks": "바위", "blue_sky": "맑은 하늘", "cloudy": "흐린 하늘", "night_sky": "밤하늘", "sunset_sunrise": "노을", "ice": "얼음",
        "flame": "불꽃", "canine": "개", "feline": "고양이", "adult_cat": "고양이", "kitten": "새끼 고양이", "rabbit": "토끼", "teen": "사람",
        // 사람·동물
        "people": "사람", "adult": "사람", "child": "어린이", "baby": "아기", "crowd": "사람들",
        "dog": "개", "cat": "고양이", "bird": "새", "fish": "물고기", "horse": "말", "cow": "소",
        "chicken_animal": "닭", "insect": "벌레", "butterfly": "나비", "pigeon": "비둘기", "duck": "오리",
        // 먹을 것
        "food": "먹을 것", "fruit": "과일", "apple": "사과", "banana": "바나나", "orange": "귤", "grape": "포도",
        "strawberry": "딸기", "watermelon": "수박", "vegetable": "채소", "bread": "빵", "cake": "케이크",
        "cookie": "과자", "dessert": "후식", "rice": "밥", "noodles": "국수", "soup": "국", "pizza": "피자",
        "hamburger": "햄버거", "sandwich": "샌드위치", "sushi": "초밥", "egg": "달걀", "meat": "고기",
        "salad": "샐러드", "coffee": "커피", "tea_drink": "차", "juice": "주스", "beer": "맥주", "wine": "포도주",
        "drink": "마실 것", "ice_cream": "아이스크림", "chocolate": "초콜릿", "candy": "사탕", "kimchi": "김치",
        // 그릇·부엌
        "cup": "컵", "mug": "머그잔", "bottle": "병", "plate": "접시", "bowl": "그릇", "utensil": "수저",
        "spoon": "숟가락", "fork": "포크", "knife": "칼", "chopsticks": "젓가락", "kettle": "주전자",
        "refrigerator": "냉장고", "microwave": "전자레인지", "oven": "오븐", "stove": "가스레인지", "sink": "개수대",
        "kitchen_room": "부엌", "kitchen": "부엌",
        // 집·가구
        "chair": "의자", "table": "탁자", "desk": "책상", "sofa": "소파", "couch": "소파", "bed": "침대",
        "pillow": "베개", "blanket": "이불", "shelf": "선반", "bookshelf": "책장", "cabinet": "장",
        "door": "문", "window": "창문", "stairs": "계단", "curtain": "커튼", "lamp": "전등", "chandelier": "샹들리에",
        "mirror": "거울", "clock": "시계", "toilet": "변기", "bathroom_room": "화장실", "bathroom": "화장실",
        "bathtub": "욕조", "shower": "샤워기", "towel": "수건", "carpet": "깔개", "fan": "선풍기",
        "bedroom": "침실", "living_room": "거실", "office": "사무실", "classroom": "교실", "restaurant": "식당",
        "store": "가게", "supermarket": "마트",
        // 물건
        "book": "책", "document": "서류", "paper": "종이", "newspaper": "신문", "magazine": "잡지",
        "pen": "펜", "pencil": "연필", "scissors": "가위", "bag": "가방", "handbag": "손가방", "backpack": "배낭",
        "wallet": "지갑", "money": "돈", "coin": "동전", "key": "열쇠", "umbrella": "우산", "glasses": "안경",
        "sunglasses": "선글라스", "hat": "모자", "shoes": "신발", "sneaker": "운동화", "clothing": "옷",
        "shirt": "셔츠", "jacket": "외투", "coat": "외투", "pants": "바지", "jeans": "청바지", "dress": "원피스",
        "sock": "양말", "glove": "장갑", "watch": "손목시계", "jewelry": "장신구", "necklace": "목걸이",
        "toy": "장난감", "ball": "공", "doll": "인형", "teddy_bear": "곰 인형", "box": "상자", "basket": "바구니",
        "flower_pot": "화분", "vase": "꽃병", "candle": "양초", "medicine": "약", "pill": "알약",
        "cane": "지팡이", "wheelchair": "휠체어", "trash_can": "쓰레기통",
        // 전자 기기
        "computer": "컴퓨터", "laptop": "노트북", "computer_keyboard": "자판", "keyboard": "자판",
        "computer_mouse": "마우스", "monitor": "모니터", "television": "텔레비전", "phone": "전화기",
        "cellphone": "휴대전화", "smartphone": "휴대전화", "tablet": "태블릿", "headphones": "헤드폰",
        "speaker": "스피커", "camera": "카메라", "remote_control": "리모컨", "printer": "프린터",
        // 바깥
        "sky": "하늘", "cloud": "구름", "sun": "해", "moon": "달", "tree": "나무", "grass": "풀밭", "flower": "꽃",
        "plant": "식물", "leaf": "나뭇잎", "forest": "숲", "mountain": "산", "hill": "언덕", "rock": "바위",
        "river": "강", "lake": "호수", "sea": "바다", "ocean": "바다", "beach": "바닷가", "sand": "모래",
        "snow": "눈", "rain": "비", "water": "물", "fountain": "분수", "park": "공원", "garden": "정원",
        "road": "길", "street": "거리", "sidewalk": "보도", "crosswalk": "횡단보도", "bridge": "다리",
        "building": "건물", "house": "집", "apartment": "아파트", "skyscraper": "높은 건물", "tower": "탑",
        "temple": "절", "church": "교회", "palace": "궁궐", "castle": "성", "fence": "울타리", "wall": "벽",
        "signboard": "간판", "sign": "표지판", "traffic_light": "신호등", "streetlight": "가로등",
        "bench": "벤치", "parking_lot": "주차장", "station": "역", "airport": "공항", "stadium": "경기장",
        // 탈것
        "car": "자동차", "bus": "버스", "truck": "트럭", "taxi": "택시", "motorcycle": "오토바이",
        "bicycle": "자전거", "train": "기차", "subway": "지하철", "airplane": "비행기", "boat": "배", "ship": "배",
        "scooter": "킥보드",
        // 그 밖
        "painting": "그림", "drawing": "그림", "sculpture": "조각", "statue": "동상", "poster": "포스터",
        "musical_instrument": "악기", "piano": "피아노", "guitar": "기타", "drum": "북",
        "fire": "불", "smoke": "연기"
    ]
}

// MARK: 화면 — 둘러보기 탭

struct HanmadiView: View {
    @ObservedObject private var g = Hanmadi.shared
    @ObservedObject private var s = Seoljeong.shared
    @AccessibilityFocusState private var chojeom: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button(g.kyeojim ? "멈추기 — 앞을 살피는 중" : "이어 살피기 — 카메라를 켜고 한마디 설명") {
                    if g.kyeojim { g.kkeugi() } else { g.kyeogi() }
                }
                .buttonStyle(KeunDanchu())
                .accessibilityFocused($chojeom)
                Button("방금 한마디 다시 듣기") { g.dasiDeutgi() }
                    .buttonStyle(KeunDanchu())
                Toggle(isOn: $s.kameraMal) { Text("카메라 눈 말소리").font(.title3.weight(.semibold)) }
                    .padding(.horizontal, 4)
                    .frame(minHeight: 60)
                DisclosureGroup("알아 두실 것 펼치기") {
                    Text("화면을 여시면 바로 시작합니다. 폰 뒤쪽 카메라를 궁금한 쪽으로 향하시면, 보이는 것을 컵, 책상처럼 대강 한마디로 알려 드립니다. 사람이 있으면 몇 명인지, 글자가 있으면 글자가 보입니다라고 덧붙입니다. 보이는 것이 바뀔 때만, 4초에 한 번까지 말씀드립니다. 인터넷 없이 폰 안에서만 짐작하는 것이라 틀릴 수 있으니 참고로만 들으십시오. 자세한 설명이 필요하시면 둘러보기 탭의 사진 읽어 주기를, 글자를 읽으시려면 즉석 글자 읽기를 쓰십시오. 방금 한마디 다시 듣기를 누르시면 마지막 한마디를 다시 들려 드립니다. 5분 동안 새로 알릴 것이 없거나 이 화면을 떠나시면 카메라를 끕니다. 말로 하기에서 이게 뭐야, 뭐가 보여라고 하셔도 열립니다. 사진은 담지도 보내지도 않습니다.")
                        .font(.body)
                }
                .font(.title3)
            }
            .padding()
        }
        .sokHwamyeon("한마디 설명")
        .onAppear {
            g.kyeogi()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { chojeom = true }
        }
        .onDisappear { if !BogiNun.shared.kyeojim { g.kkeugi(malHagi: false) } }
    }
}
