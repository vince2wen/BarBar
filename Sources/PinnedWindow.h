#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import "ChromeWindows.h"
#import "SettingsStore.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BBPinToggleResult) {
    BBPinToggleResultPinned = 0,
    BBPinToggleResultUnpinned = 1,
    BBPinToggleResultNeedsPermission = 2,
    BBPinToggleResultLimitReached = 3,
    BBPinToggleResultUnavailable = 4
};

@interface BBPinnedWindowManager : NSObject

+ (instancetype)sharedManager;

- (BOOL)isWindowIDPinned:(CGWindowID)windowID;
- (NSUInteger)pinnedCount;

// Toggles an always-on-top zero-copy ScreenCaptureKit floating overlay for `card`.
// `onChange` fires on the main thread whenever the pinned set changes (including auto-close when target window closes).
- (BBPinToggleResult)togglePinForCard:(BBCard *)card
                              palette:(BBThemePalette *)palette
                               screen:(nullable NSScreen *)screen
                             onChange:(nullable void (^)(void))onChange;

- (void)unpinWindowID:(CGWindowID)windowID;
- (void)unpinForTerminatedPID:(pid_t)pid;
- (void)unpinAll;
- (void)applyPalette:(BBThemePalette *)palette;

@end

NS_ASSUME_NONNULL_END
