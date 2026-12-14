#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BBChromeBundleIdentifier;

@interface BBAppEntry : NSObject
@property(nonatomic, copy) NSString *identifier;        // e.g. "bid:com.google.Chrome" or "url:/Applications/Foo.app"
@property(nonatomic, copy, nullable) NSString *bundleIdentifier;
@property(nonatomic, copy, nullable) NSString *bundlePath;
@property(nonatomic, copy) NSString *displayName;
@property(nonatomic, readonly) BOOL isChrome;

- (NSDictionary *)toDictionary;
+ (nullable instancetype)fromDictionary:(NSDictionary *)dict;
+ (nullable instancetype)entryFromRunningApplication:(NSRunningApplication *)app;
+ (instancetype)chromeDefaultEntry;
@end

@interface BBManageItem : NSObject
@property(nonatomic, strong) BBAppEntry *entry;
@property(nonatomic, strong, nullable) NSImage *icon;
@property(nonatomic, assign) BOOL added;
@property(nonatomic, assign) BOOL running;
@end

NSString * _Nullable BBAppIdentifierForRunningApplication(NSRunningApplication *app);
BOOL BBEntryMatchesRunningApplication(BBAppEntry *entry, NSRunningApplication *app);

@interface BBAppStore : NSObject
- (instancetype)initWithUserDefaults:(NSUserDefaults *)defaults;
+ (instancetype)sharedStore;

- (NSArray<BBAppEntry *> *)entries;
- (BOOL)containsIdentifier:(NSString *)identifier;
- (void)addEntry:(BBAppEntry *)entry;
- (void)removeIdentifier:(NSString *)identifier;
- (BOOL)toggleEntry:(BBAppEntry *)entry; // returns YES if now added, NO if removed
- (BOOL)moveIdentifier:(NSString *)sourceIdentifier
    relativeToIdentifier:(NSString *)targetIdentifier
                 after:(BOOL)after;

- (NSArray<BBManageItem *> *)manageItems;
@end

NS_ASSUME_NONNULL_END
