// 2.515.0 빌드 3 (261221-I136, 이사장님 승인 「그래」, 대클) 아이폰 부품이 던지는 Objective-C 예외를 앱이 꺼지지 않게 받아 냄
// — 메타 안경이 블루투스로 붙었다 떨어지며 마이크 형식이 바뀐 사이 installTap 이 예외를 던져 길눈이 꺼지던 일(12-21 21시 20분 충돌 기록)
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface ObjcJapgi : NSObject
/// 블록을 돌리고, Objective-C 예외가 나면 앱을 끄지 않고 NO 와 까닭을 돌려줌
+ (BOOL)dollyeo:(NS_NOESCAPE void (^)(void))il kkadak:(NSString * _Nullable * _Nullable)kkadak;
@end
NS_ASSUME_NONNULL_END
