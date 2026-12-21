// 2.515.0 빌드 3 (261221-I136, 대클) ObjcJapgi.h 참고
#import "ObjcJapgi.h"
@implementation ObjcJapgi
+ (BOOL)dollyeo:(NS_NOESCAPE void (^)(void))il kkadak:(NSString * _Nullable * _Nullable)kkadak {
    @try {
        il();
        return YES;
    } @catch (NSException *e) {
        if (kkadak) { *kkadak = [NSString stringWithFormat:@"%@: %@", e.name, e.reason ?: @""]; }
        return NO;
    }
}
@end
