#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

extern NSNotificationName const BBSettingsDidChangeNotification;

typedef NS_ENUM(NSInteger, BBDisplayMode) {
    BBDisplayModeList = 0,
    BBDisplayModeGrid = 1
};

typedef NS_ENUM(NSInteger, BBWindowSizePreset) {
    BBWindowSizePresetSmall = 0,
    BBWindowSizePresetMedium = 1,
    BBWindowSizePresetLarge = 2,
    BBWindowSizePresetCustom = 3
};

typedef NS_ENUM(NSInteger, BBTimingPreset) {
    BBTimingPresetFast = 0,
    BBTimingPresetStandard = 1,
    BBTimingPresetSmooth = 2,
    BBTimingPresetCustom = 3
};

typedef NS_ENUM(NSInteger, BBTriggerZonePreset) {
    BBTriggerZonePresetShallow = 0, // 仅顶边（极防误触）
    BBTriggerZonePresetHalf = 1,    // 菜单栏上半区
    BBTriggerZonePresetFull = 2,    // 整个菜单栏（默认）
    BBTriggerZonePresetDeep = 3,    // 宽松区域（向下延伸）
    BBTriggerZonePresetCustom = 4   // 自定义宽高
};

typedef NS_ENUM(NSInteger, BBAppearanceMode) {
    BBAppearanceModeSystem = 0,
    BBAppearanceModeLight = 1,
    BBAppearanceModeDark = 2
};

typedef NS_ENUM(NSInteger, BBThemeStyle) {
    BBThemeStyleNativeGlass = 0, // 方案 A · 原生液态玻璃（默认）
    BBThemeStyleNotchInk = 1,    // 方案 B · 刘海一体极简（纯黑）
    BBThemeStyleWarmPaper = 2    // 方案 C · 暖纸 & 炭黑
};

typedef NS_ENUM(NSInteger, BBPanelStyle) {
    BBPanelStyleFloating = 0, // 悬浮浮层（默认：四圆角，从菜单栏中下滑出）
    BBPanelStyleNotch = 1     // 贴顶刘海展开（贴合屏幕顶边，双轴展开）
};

typedef NS_ENUM(NSInteger, BBLanguage) {
    BBLanguageSystem = 0,
    BBLanguageZhHans = 1,
    BBLanguageEnglish = 2
};

NSString *BBStr(NSString *zh, NSString *en);

@interface BBThemePalette : NSObject
@property(nonatomic, assign) BOOL isDark;
@property(nonatomic, assign) NSVisualEffectMaterial material;
@property(nonatomic, strong) NSColor *panelTint;
@property(nonatomic, strong) NSColor *panelBorder;
@property(nonatomic, strong) NSColor *headingText;
@property(nonatomic, strong) NSColor *primaryText;
@property(nonatomic, strong) NSColor *secondaryText;
@property(nonatomic, strong) NSColor *pillBackground;
@property(nonatomic, strong) NSColor *pillText;
@property(nonatomic, strong) NSColor *doneButtonBackground;
@property(nonatomic, strong) NSColor *doneButtonText;
@property(nonatomic, strong) NSColor *cardBackground;
@property(nonatomic, strong) NSColor *cardBorder;
@property(nonatomic, strong) NSColor *cardHoverBackground;
@property(nonatomic, strong) NSColor *cardHoverBorder;
@property(nonatomic, strong) NSColor *cardPressedBackground;
@property(nonatomic, strong) NSColor *activeCardBackground;
@property(nonatomic, strong) NSColor *activeCardBorder;
@property(nonatomic, strong) NSColor *activeBadgeBackground;
@property(nonatomic, strong) NSColor *activeBadgeText;
@property(nonatomic, strong) NSColor *pinBackground;
@property(nonatomic, strong) NSColor *pinBorder;
@property(nonatomic, strong) NSColor *pinTint;
@property(nonatomic, strong) NSColor *previewBackdrop;
@property(nonatomic, strong) NSColor *checkSelectedColor;
@property(nonatomic, strong) NSColor *checkUnselectedColor;
@property(nonatomic, strong) NSColor *bannerBackground;
@property(nonatomic, strong) NSColor *bannerBorder;
@property(nonatomic, strong) NSColor *bannerText;
@property(nonatomic, strong) NSColor *toastText;

+ (instancetype)paletteForStyle:(BBThemeStyle)style dark:(BOOL)isDark;
@end

@interface BBDisplayOption : NSObject
@property(nonatomic, assign) CGDirectDisplayID displayID;
@property(nonatomic, copy) NSString *name;
@property(nonatomic, assign) BOOL isBuiltIn;
@end

CGDirectDisplayID BBDisplayIDForScreen(NSScreen * _Nullable screen);
NSArray<BBDisplayOption *> *BBCurrentDisplayOptions(void);

@interface BBSettingsStore : NSObject

+ (instancetype)sharedStore;
- (instancetype)initWithUserDefaults:(NSUserDefaults *)defaults;

// Display mode (list vs horizontal grid cards)
@property(nonatomic, assign) BBDisplayMode displayMode;

// Display selection (mutually exclusive: All Displays vs single specific display)
@property(nonatomic, assign) BOOL useAllDisplays;
@property(nonatomic, copy) NSArray<NSNumber *> *selectedDisplayIDs;
- (BOOL)isDisplayIDSelected:(CGDirectDisplayID)displayID;
- (BOOL)isScreenEnabled:(NSScreen *)screen;
- (void)selectSingleDisplayID:(CGDirectDisplayID)displayID;
- (void)toggleDisplayID:(CGDirectDisplayID)displayID;
- (void)selectAllDisplays;

// Independent window size preferences for List and Grid modes
- (BBWindowSizePreset)sizePresetForMode:(BBDisplayMode)mode;
- (void)setSizePreset:(BBWindowSizePreset)preset forMode:(BBDisplayMode)mode;
- (BOOL)hasCustomSizeForMode:(BBDisplayMode)mode;
- (NSSize)customSizeForMode:(BBDisplayMode)mode;
- (void)setCustomSize:(NSSize)size forMode:(BBDisplayMode)mode;
- (NSSize)resolvedMaxSizeForMode:(BBDisplayMode)mode screen:(nullable NSScreen *)screen;
+ (NSSize)referenceSizeForPreset:(BBWindowSizePreset)preset mode:(BBDisplayMode)mode;
+ (NSSize)clampSize:(NSSize)size forMode:(BBDisplayMode)mode;
+ (BOOL)parseDimensionText:(NSString *)text outValue:(CGFloat *)outValue;

// Hover & animation timings (milliseconds)
@property(nonatomic, assign) BOOL animationEnabled;
@property(nonatomic, assign) NSInteger hoverOpenDelayMs;
@property(nonatomic, assign) NSInteger expandDurationMs;
@property(nonatomic, assign) NSInteger hoverCloseDelayMs;
@property(nonatomic, assign) NSInteger collapseDurationMs;
@property(nonatomic, readonly) BOOL hasCustomTimings;
@property(nonatomic, readonly) NSInteger customHoverOpenDelayMs;
@property(nonatomic, readonly) NSInteger customExpandDurationMs;
@property(nonatomic, readonly) NSInteger customHoverCloseDelayMs;
@property(nonatomic, readonly) NSInteger customCollapseDurationMs;
- (BBTimingPreset)currentTimingPreset;
- (void)applyTimingPreset:(BBTimingPreset)preset;
- (void)setTimingsOpenDelay:(NSInteger)openDelayMs
             expandDuration:(NSInteger)expandDurationMs
                 closeDelay:(NSInteger)closeDelayMs
           collapseDuration:(NSInteger)collapseDurationMs;

// Top hover trigger zone
@property(nonatomic, assign) BBTriggerZonePreset triggerZonePreset;
@property(nonatomic, readonly) BOOL hasCustomTriggerZone;
@property(nonatomic, assign) CGFloat customTriggerWidth;
@property(nonatomic, assign) CGFloat customTriggerHeight;
- (void)setCustomTriggerWidth:(CGFloat)width height:(CGFloat)height;
- (NSSize)resolvedTriggerSizeForScreen:(nullable NSScreen *)screen;

// Typography
@property(nonatomic, assign) CGFloat fontSize;
@property(nonatomic, readonly) CGFloat subtitleFontSize;
@property(nonatomic, readonly) BOOL hasCustomFontSize;
@property(nonatomic, readonly) CGFloat customFontSize;
- (void)setCustomFontSize:(CGFloat)fontSize;
- (void)applySavedCustomFontSize;

// Appearance, Theme & Panel Style
@property(nonatomic, assign) BBAppearanceMode appearanceMode;
@property(nonatomic, assign) BBThemeStyle themeStyle;
@property(nonatomic, assign) BBPanelStyle panelStyle;
- (BOOL)resolvedIsDark;
- (BBThemePalette *)resolvedPalette;

// Language
@property(nonatomic, assign) BBLanguage language;
- (BOOL)isChinese;

// GitHub Star footer prompt visibility
@property(nonatomic, assign) BOOL hideGitHubStarPrompt;

@end

// NotchNotes-style modal dialogs for custom inputs
@interface BBSettingsDialogs : NSObject
+ (void)promptCustomSizeForMode:(BBDisplayMode)mode store:(BBSettingsStore *)store;
+ (void)promptCustomTimingsWithStore:(BBSettingsStore *)store;
+ (void)promptCustomTriggerZoneWithStore:(BBSettingsStore *)store;
+ (void)promptCustomFontSizeWithStore:(BBSettingsStore *)store;
@end

NS_ASSUME_NONNULL_END
