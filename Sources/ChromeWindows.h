#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import "AppStore.h"

NS_ASSUME_NONNULL_BEGIN

@interface BBCard : NSObject
@property(nonatomic, copy) NSString *entryIdentifier;
@property(nonatomic, assign) BOOL isChrome;
@property(nonatomic, assign) BOOL isActive;
@property(nonatomic, assign) BOOL isMinimized;
@property(nonatomic, assign) CGWindowID windowID;
// nil is an app-only card: selecting it rechecks the live windows; it cannot be closed.
@property(nonatomic, strong, nullable) id window;
@property(nonatomic, strong, nullable) NSRunningApplication *app;
@property(nonatomic, strong, nullable) NSImage *icon;
@property(nonatomic, copy) NSString *profile;  // Primary label: Chrome Profile name or App display name
@property(nonatomic, copy) NSString *caption;  // Secondary label: Window title (may be empty for ordinary apps)

- (BOOL)isVisuallyEqualToCard:(nullable BBCard *)other;
- (BOOL)representsSameTargetAsCard:(nullable BBCard *)other;
@end

NSArray<BBCard *> *BBReadCards(NSString * _Nullable * _Nullable message);
NSArray<BBCard *> *BBReadCardsForEntries(NSArray<BBAppEntry *> *entries,
                                         NSArray<BBCard *> * _Nullable previousCards,
                                         NSString * _Nullable * _Nullable message);
BOOL BBSelect(BBCard * _Nullable card);
BOOL BBCloseCard(BBCard * _Nullable card);
BOOL BBReorderChromeWindow(id _Nullable sourceWindow, id _Nullable targetWindow, BOOL after);
void BBRecordActiveApplication(NSRunningApplication * _Nullable app);
void BBRemoveTerminatedPID(pid_t pid);
void BBParseTitle(NSString * _Nullable title, NSString * _Nullable * _Nonnull caption, NSString * _Nullable * _Nonnull candidate);

NS_ASSUME_NONNULL_END
