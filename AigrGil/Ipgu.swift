// 길눈 안의 AI 안경 — 들머리 (2.510.0, 빌드 261220-I130, 대클, 이사장님 지시 2026-12-20 1시 23분 「ai안경기능을 다넣어」)
// 안경 앱(Aigr 폴더, 새방클)의 코드를 그대로 한 묶음(AigrKit)으로 싸서 길눈에 넣음 — 이름이 겹치는 부품(Sori·Girok·MalDeutgi…)이 서로 부딪치지 않음.
// 폰 안에서 되는 것은 누구나: 보는 대로 읽기·글자 바로 읽기·책 읽기·사람 알림·카메라 눈 열한 가지·카메라 넓이.
// 사진을 서버에 보내 받는 해설은 시험 비밀번호를 넣은 분만(무료 한도 안의 시험이라).
// 뺀 것: 아는 얼굴(길눈은 얼굴로 누구인지 알아내지 않는다고 약속함), 메타 안경 연결(그 부품이 iOS 17.2 이상만 되어 아이폰 텐 같은 폰에서 길눈이 열리지 않게 됨 — 안경이 생기면 다시).
import SwiftUI
import UIKit

public struct AngyeongHwamyeon: View {
    public init() {}
    public var body: some View {
        Bburi()
            .preferredColorScheme(.dark)
            .onAppear {
                UIDevice.current.beginGeneratingDeviceOrientationNotifications()
                Girok.shared.sijak()
                Sangtae.shared.gilnunSijak()
            }
            .onDisappear { Sangtae.shared.gilnunKkeut() }
    }
}

public enum AngyeongMyeong {
    /// 길눈의 말 듣기를 잠시 쉬게·다시 하게 — 안경의 말로 찍기가 마이크를 쓰는 동안
    public static var maikBilrigi: ((Bool) -> Void)?
    /// 말로 시키심 — 켜자마자 할 일
    public static var cheotIl: String?
}
