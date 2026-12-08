#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BBPermissionFocus) {
    BBPermissionFocusAll = 0,
    BBPermissionFocusAccessibility = 1,
    BBPermissionFocusScreenRecording = 2
};

@interface BBPermissionGuide : NSObject
+ (instancetype)sharedGuide;
- (void)showWithFocus:(BBPermissionFocus)focus autoOpenSettings:(BOOL)autoOpen;
- (void)close;
@end

NS_ASSUME_NONNULL_END
