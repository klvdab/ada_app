// 몸통 — 모든 엔진을 한 곳에서 세우고, 1분마다 저절로 저장합니다.
import Foundation
import UIKit

final class Bonche {
    static let shared = Bonche()
    private var sigye: Timer?
    private var sijakham = false

    func sijak() {
        guard !sijakham else { return }
        sijakham = true
        MeomchumJikim.shared.sijak()   // 2.515.0 빌드 10 (이사장님 승인 12-24 9시 31분) 멈춤 지킴이 — 화면이 멈추면 무엇을 하다 멈췄는지 곧바로 보냄
        _ = Seoljeong.shared
        _ = SoriEngine.shared
        Girok.shared.sijak()
        Seongneung.shared.sijak()   // 2.504.0 (이사장님 승인 2026-12-09) 성능 재기 — 폰 버벅거림 숫자로
        Tongsin.shared.sijak()
        #if META_ANGYEONG
        // 2.515.0 빌드 9 앱 화면이 먼저 뜨게 — 켜고 4초 뒤에 안경 준비
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { MainActor.assumeIsolated { MetaNun.shared.miriJunbi() } }   // 2.515.0 빌드 7 안경을 써 보신 분만 — 카메라 눈을 여실 때 바로 안경으로
        #endif
        SeoljeongDanyeo.shared.sijak()   // 2.507.0 (이사장님 12-18) 아이폰 설정에 다녀오기 — 마치면 하시던 자리로
        Jiin.shared.cheongSalpigi()  // 2.506.0 (261218, 이사장님 승인 12-18 11시 37분) 영상통화 등록 청을 알림
        YeojeongEngine.shared.bureogi()
        MeomchumJikim.jaguk("몸통 WichiEngine")
        WichiEngine.shared.sijak()
        TalgeotGamji.shared.sijak()  // 2.40.0 탈것 저절로 알아채기(움직임 감지기·기압계, 땅속에서도)
        Task { @MainActor in OllimEngine.shared.sijak() }   // 2.54.0 새 판 알림(이사장님 승인)
        _ = AnnaeEngine.shared       // 지난 여정이 있으면 안내를 곧장 이어 감
        _ = JeomEngine.shared        // 2.10.0 점지도 따라 걷기
        JeomEngine.shared.ieoGagi()  // 2.11.1 앱이 꺼졌다 켜져도 하던 점지도 따라 걷기를 이어 감
        _ = NaeGil.shared            // 2.10.0 나만의 점지도
        _ = Jeulgyeo.shared
        WatchLink.shared.sijak()     // 워치와 잇기
        SinhogiEngine.shared.sijak() // 음향신호기 자동 울리기(설정에서 끔)
        RemoteDanchu.shared.sijak()  // 안내 중 이어폰 단추
        ChaBureugi.shared.sijak()    // 2.58.0 차 부르기 — 지역 이용 안내, 이용 기록, 정기 호출 알림
        MeomchumJikim.jaguk("몸통 MalHagi")
        MalHagi.shared.sijak()       // 말로 하기 — 사전 받기, 하이 길눈을 켜 두셨으면 부름 기다리기
        GojangEngine.shared.sijak()  // 2.7.0 탈것으로 지나는 고장 이야기(설정에서 끔)
        JeonhwaGamsi.shared.sijak()     // 2.59.0 전화가 오거나 걸면 길눈의 모든 소리를 멈춤(이사장님 지시)
        MeomchumJikim.jaguk("몸통 BangsongEngine")
        BangsongEngine.shared.sijak()   // 2.8.0 음악·방송 — 멈춤 지킴이, 영상통화 중 멈춤
        SoriGirok.shared.sijak()     // 2.126.0 (261109-I80, 이사장님 지시 2026-11-09) 볼륨 단추·소리 방식·방송 이어짐·비정상 종료·고장 보고 기록
        DeutgiYeyak.shared.sijak()      // 2.115.0 듣기 예약 — 정한 시각에 라디오 틀기·끄기(이사장님 승인 2026-10-27)
        Iljeong.shared.sijak()          // 2.116.0 일정 — 아침 브리핑·떠날 시각 지킴이와 알림(이사장님 승인 2026-10-27)
        MeomchumJikim.jaguk("몸통 GineungPan")
        GineungPan.shared.sijak()       // 2.515.0 빌드 8 (이사장님 12-23) 길눈 관리 화면의 설정 받기 — 꺼진 기능·값·새로 연 것
        if !Seoljeong.jabongApp { Pyochang.shared.sijak() }   // 2.514.0 (이사장님 12-21) 우수 이용자 허락 살피기
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { SihumNokhwa.shared.junbi() }   // 2.516.19 못 올린 시험 녹화를 와이파이에서 올림(할일장 대클 270번)
        GongjiEngine.shared.sijak()     // 2.9.0 알림 — 15분마다, 긴급 공지는 첫 화면 맨 위
        Heundeul.shared.sijak()         // 2.9.0 흔들면(설정에서 켬)
        JihacheolEngine.shared.ieoGagi()   // 지하철 타고 가던 중이면 역 알림을 이어 감
        DoeEngine.shared.ieoGagi()         // 2.13.0 되짚어 나가기 — 기억하던 중이면 이어 기억
        JodoAllim.shared.sijak()           // 2.515.0 빌드 10 (이사장님 12-24) 켤 때 밝기와 때 알림, 늘 보는 눈 — 다 켜지고 3초 뒤
        MeomchumJikim.jaguk("몸통 Nalssi")
        Nalssi.shared.cheotMal()           // 2.13.0 앱을 켠 뒤 날씨 한 번(웹 길눈과 같이)
        // 2.66.0 (261013-I20, 이사장님 승인 2026-10-13) 누가 어떤 판을 쓰는지 알 수 있게 — 설정의 「내 이름」(영상통화 때 보이는 이름)과 호칭을 함께 남김
        Girok.shared.namgi("app_sijak", ["malsori": Seoljeong.shared.malKyeojim, "bbareugi": Seoljeong.shared.bbareugiDan, "pan": Pan.pan, "bild": Pan.bild, "appBild": Pan.appBild,
                                         "ireum": GinGeup.shared.naIrum, "hoching": Seoljeong.shared.hoching])
        // 현장에서는 늘 의외의 일이 생깁니다 — 1분마다 저절로 저장
        sigye = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.jeojang() }
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.jeojang()
        }
        nc.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            self?.jeojang()
        }
    }

    func jeojang() {
        YeojeongEngine.shared.jeojang()
        Girok.shared.jeojang()
    }
}
