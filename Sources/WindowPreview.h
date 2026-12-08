#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import "ChromeWindows.h"

NS_ASSUME_NONNULL_BEGIN

BOOL BBHasScreenCapturePermission(void);
BOOL BBRequestScreenCapturePermission(void);

@interface BBWindowPreviewCache : NSObject
+ (instancetype)sharedCache;
- (nullable NSImage *)cachedImageForWindowID:(CGWindowID)windowID;
- (void)refreshPreviewsForCards:(NSArray<BBCard *> *)cards
                       onUpdate:(void (^)(void))onUpdate;
- (void)clear;
@end

NS_ASSUME_NONNULL_END
