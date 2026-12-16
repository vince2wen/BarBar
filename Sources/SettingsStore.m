#import "SettingsStore.h"

NSNotificationName const BBSettingsDidChangeNotification = @"BBSettingsDidChangeNotification";

static NSString * const kKeyDisplayMode       = @"barbar.settings.displayMode";
static NSString * const kKeyUseAllDisplays    = @"barbar.settings.useAllDisplays";
static NSString * const kKeySelectedDisplays  = @"barbar.settings.selectedDisplayIDs";

static NSString * const kKeyListSizePreset    = @"barbar.settings.listSizePreset";
static NSString * const kKeyListCustomW       = @"barbar.settings.listCustomW";
static NSString * const kKeyListCustomH       = @"barbar.settings.listCustomH";
static NSString * const kKeyListHasCustom     = @"barbar.settings.listHasCustomSize";

static NSString * const kKeyGridSizePreset    = @"barbar.settings.gridSizePreset";
static NSString * const kKeyGridCustomW       = @"barbar.settings.gridCustomW";
static NSString * const kKeyGridCustomH       = @"barbar.settings.gridCustomH";
static NSString * const kKeyGridHasCustom     = @"barbar.settings.gridHasCustomSize";

static NSString * const kKeyAnimationEnabled  = @"barbar.settings.animationEnabled";
static NSString * const kKeyTimingPreset      = @"barbar.settings.timingPreset";
static NSString * const kKeyHasCustomTimings  = @"barbar.settings.hasCustomTimings";
static NSString * const kKeyHoverOpenDelay    = @"barbar.settings.hoverOpenDelayMs";
static NSString * const kKeyExpandDuration    = @"barbar.settings.expandDurationMs";
static NSString * const kKeyHoverCloseDelay   = @"barbar.settings.hoverCloseDelayMs";
static NSString * const kKeyCollapseDuration  = @"barbar.settings.collapseDurationMs";
static NSString * const kKeyCustomOpenDelay   = @"barbar.settings.customHoverOpenDelayMs";
static NSString * const kKeyCustomExpandDur   = @"barbar.settings.customExpandDurationMs";
static NSString * const kKeyCustomCloseDelay  = @"barbar.settings.customHoverCloseDelayMs";
static NSString * const kKeyCustomCollapseDur = @"barbar.settings.customCollapseDurationMs";

static NSString * const kKeyTriggerPreset     = @"barbar.settings.triggerZonePreset";
static NSString * const kKeyHasCustomTrigger  = @"barbar.settings.hasCustomTriggerZone";
static NSString * const kKeyTriggerCustomW    = @"barbar.settings.triggerCustomW";
static NSString * const kKeyTriggerCustomH    = @"barbar.settings.triggerCustomH";

static NSString * const kKeyFontSize          = @"barbar.settings.fontSize";
static NSString * const kKeyHasCustomFontSize = @"barbar.settings.hasCustomFontSize";
static NSString * const kKeyCustomFontSize    = @"barbar.settings.customFontSize";
static NSString * const kKeyAppearanceMode    = @"barbar.settings.appearanceMode";
static NSString * const kKeyThemeStyle        = @"barbar.settings.themeStyle";
static NSString * const kKeyPanelStyle        = @"barbar.settings.panelStyle";
static NSString * const kKeyLanguage          = @"barbar.settings.language";
static NSString * const kKeyHideStarPrompt    = @"barbar.settings.hideGitHubStarPrompt";

NSString *BBStr(NSString *zh, NSString *en) {
    return [BBSettingsStore.sharedStore isChinese] ? zh : en;
}

static NSColor *rgbaColor(uint32_t hex, CGFloat alpha) {
    CGFloat r = ((hex >> 16) & 0xFF) / 255.0;
    CGFloat g = ((hex >> 8) & 0xFF) / 255.0;
    CGFloat b = (hex & 0xFF) / 255.0;
    return [NSColor colorWithSRGBRed:r green:g blue:b alpha:alpha];
}

@implementation BBThemePalette

+ (instancetype)paletteForStyle:(BBThemeStyle)style dark:(BOOL)isDark {
    BBThemePalette *p = [BBThemePalette new];
    p.isDark = isDark;
    p.material = NSVisualEffectMaterialPopover;

    if (style == BBThemeStyleNotchInk) {
        // 方案 B · 刘海一体极简（始终物理纯黑 #000000，与物理刘海无缝融合）
        p.isDark                = YES;
        p.panelTint             = rgbaColor(0x000000, 1.0);
        p.panelBorder           = rgbaColor(0xFFFFFF, 0.10);
        p.headingText           = rgbaColor(0xF5F5F7, 1.0);
        p.primaryText           = rgbaColor(0xF5F5F7, 1.0);
        p.secondaryText         = rgbaColor(0x8E8E93, 1.0);
        p.pillBackground        = rgbaColor(0x1C1C1E, 1.0);
        p.pillText              = rgbaColor(0xF5F5F7, 1.0);
        p.doneButtonBackground  = rgbaColor(0x0A84FF, 1.0);
        p.doneButtonText        = rgbaColor(0xFFFFFF, 1.0);
        p.cardBackground        = rgbaColor(0x141416, 1.0);
        p.cardBorder            = rgbaColor(0xFFFFFF, 0.06);
        p.cardHoverBackground   = rgbaColor(0x232328, 1.0);
        p.cardHoverBorder       = rgbaColor(0xFFFFFF, 0.18);
        p.cardPressedBackground = rgbaColor(0x2E2E35, 1.0);
        p.activeCardBackground  = rgbaColor(0x0A84FF, 0.22);
        p.activeCardBorder      = rgbaColor(0x389BFF, 0.68);
        p.activeBadgeBackground = rgbaColor(0x0A84FF, 1.0);
        p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
        p.pinBackground         = rgbaColor(0x0A84FF, 0.24);
        p.pinBorder             = rgbaColor(0x389BFF, 0.68);
        p.pinTint               = rgbaColor(0x60A5FA, 1.0);
        p.previewBackdrop       = rgbaColor(0x0A0A0C, 1.0);
        p.checkSelectedColor    = rgbaColor(0x389BFF, 1.0);
        p.checkUnselectedColor  = rgbaColor(0x8E8E93, 0.72);
        p.bannerBackground      = rgbaColor(0xF59E0B, 0.16);
        p.bannerBorder          = rgbaColor(0xF59E0B, 0.40);
        p.bannerText            = rgbaColor(0xFDE68A, 1.0);
        p.toastText             = rgbaColor(0xFCD34D, 1.0);
        return p;
    }

    if (style == BBThemeStyleWarmPaper) {
        if (isDark) {
            // 方案 C · 夜间（暖纸 & 炭黑）
            p.panelTint             = rgbaColor(0x18181B, 0.84);
            p.panelBorder           = rgbaColor(0xFFFAF0, 0.11);
            p.headingText           = rgbaColor(0xF4F4F5, 1.0);
            p.primaryText           = rgbaColor(0xF4F4F5, 1.0);
            p.secondaryText         = rgbaColor(0xA1A1AA, 1.0);
            p.pillBackground        = rgbaColor(0xFFFFFF, 0.10);
            p.pillText              = rgbaColor(0xF4F4F5, 1.0);
            p.doneButtonBackground  = rgbaColor(0xF59E0B, 0.94);
            p.doneButtonText        = rgbaColor(0x18181B, 1.0);
            p.cardBackground        = rgbaColor(0x27272A, 0.86);
            p.cardBorder            = rgbaColor(0xFFFFFF, 0.04);
            p.cardHoverBackground   = rgbaColor(0x34343A, 0.96);
            p.cardHoverBorder       = rgbaColor(0xFFFFFF, 0.15);
            p.cardPressedBackground = rgbaColor(0x3F3F46, 0.98);
            p.activeCardBackground  = rgbaColor(0xF59E0B, 0.17);
            p.activeCardBorder      = rgbaColor(0xF59E0B, 0.54);
            p.activeBadgeBackground = rgbaColor(0xF59E0B, 1.0);
            p.activeBadgeText       = rgbaColor(0x18181B, 1.0);
            p.pinBackground         = rgbaColor(0xF59E0B, 0.22);
            p.pinBorder             = rgbaColor(0xF59E0B, 0.58);
            p.pinTint               = rgbaColor(0xFBBF24, 1.0);
            p.previewBackdrop       = rgbaColor(0x09090B, 0.62);
            p.checkSelectedColor    = rgbaColor(0xF59E0B, 1.0);
            p.checkUnselectedColor  = rgbaColor(0xA1A1AA, 0.72);
            p.bannerBackground      = rgbaColor(0xF59E0B, 0.14);
            p.bannerBorder          = rgbaColor(0xF59E0B, 0.36);
            p.bannerText            = rgbaColor(0xFDE68A, 1.0);
            p.toastText             = rgbaColor(0xFBBF24, 1.0);
        } else {
            // 方案 C · 日间（暖纸 & 炭黑）
            p.panelTint             = rgbaColor(0xFAF8F5, 0.84);
            p.panelBorder           = rgbaColor(0x443C34, 0.11);
            p.headingText           = rgbaColor(0x22201E, 1.0);
            p.primaryText           = rgbaColor(0x22201E, 1.0);
            p.secondaryText         = rgbaColor(0x75706B, 1.0);
            p.pillBackground        = rgbaColor(0x443C34, 0.075);
            p.pillText              = rgbaColor(0x22201E, 1.0);
            p.doneButtonBackground  = rgbaColor(0xD97706, 0.95);
            p.doneButtonText        = rgbaColor(0xFFFFFF, 1.0);
            p.cardBackground        = rgbaColor(0xFFFFFF, 0.88);
            p.cardBorder            = rgbaColor(0x443C34, 0.06);
            p.cardHoverBackground   = rgbaColor(0xEFEAE2, 0.98);
            p.cardHoverBorder       = rgbaColor(0x443C34, 0.16);
            p.cardPressedBackground = rgbaColor(0xEAE2D8, 1.0);
            p.activeCardBackground  = rgbaColor(0xD97706, 0.11);
            p.activeCardBorder      = rgbaColor(0xD97706, 0.48);
            p.activeBadgeBackground = rgbaColor(0xD97706, 1.0);
            p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
            p.pinBackground         = rgbaColor(0xD97706, 0.14);
            p.pinBorder             = rgbaColor(0xD97706, 0.52);
            p.pinTint               = rgbaColor(0xD97706, 1.0);
            p.previewBackdrop       = rgbaColor(0xE2DCD4, 0.68);
            p.checkSelectedColor    = rgbaColor(0xD97706, 1.0);
            p.checkUnselectedColor  = rgbaColor(0x75706B, 0.65);
            p.bannerBackground      = rgbaColor(0xD97706, 0.11);
            p.bannerBorder          = rgbaColor(0xD97706, 0.32);
            p.bannerText            = rgbaColor(0x92400E, 1.0);
            p.toastText             = rgbaColor(0xB45309, 1.0);
        }
        return p;
    }

    // 默认：方案 A · 原生液态玻璃（macOS Native Glass）
    if (isDark) {
        p.panelTint             = rgbaColor(0x1C1C1E, 0.68);
        p.panelBorder           = rgbaColor(0xFFFFFF, 0.14);
        p.headingText           = rgbaColor(0xF5F5F7, 1.0);
        p.primaryText           = rgbaColor(0xF5F5F7, 1.0);
        p.secondaryText         = rgbaColor(0xA1A1A6, 1.0);
        p.pillBackground        = rgbaColor(0xFFFFFF, 0.12);
        p.pillText              = rgbaColor(0xF5F5F7, 1.0);
        p.doneButtonBackground  = rgbaColor(0x0A84FF, 0.92);
        p.doneButtonText        = rgbaColor(0xFFFFFF, 1.0);
        p.cardBackground        = rgbaColor(0xFFFFFF, 0.08);
        p.cardBorder            = rgbaColor(0xFFFFFF, 0.03);
        p.cardHoverBackground   = rgbaColor(0xFFFFFF, 0.16);
        p.cardHoverBorder       = rgbaColor(0xFFFFFF, 0.16);
        p.cardPressedBackground = rgbaColor(0xFFFFFF, 0.22);
        p.activeCardBackground  = rgbaColor(0x0A84FF, 0.21);
        p.activeCardBorder      = rgbaColor(0x409CFF, 0.56);
        p.activeBadgeBackground = rgbaColor(0x0A84FF, 1.0);
        p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
        p.pinBackground         = rgbaColor(0x0A84FF, 0.22);
        p.pinBorder             = rgbaColor(0x409CFF, 0.62);
        p.pinTint               = rgbaColor(0x60A5FA, 1.0);
        p.previewBackdrop       = rgbaColor(0x000000, 0.36);
        p.checkSelectedColor    = rgbaColor(0x409CFF, 1.0);
        p.checkUnselectedColor  = rgbaColor(0xA1A1A6, 0.72);
        p.bannerBackground      = rgbaColor(0xFF9F0A, 0.15);
        p.bannerBorder          = rgbaColor(0xFF9F0A, 0.38);
        p.bannerText            = rgbaColor(0xFFD60A, 0.95);
        p.toastText             = rgbaColor(0xFFB340, 1.0);
    } else {
        p.panelTint             = rgbaColor(0xFFFFFF, 0.64);
        p.panelBorder           = rgbaColor(0x000000, 0.09);
        p.headingText           = rgbaColor(0x1D1D1F, 1.0);
        p.primaryText           = rgbaColor(0x1D1D1F, 1.0);
        p.secondaryText         = rgbaColor(0x6E6E73, 1.0);
        p.pillBackground        = rgbaColor(0x000000, 0.065);
        p.pillText              = rgbaColor(0x1D1D1F, 1.0);
        p.doneButtonBackground  = rgbaColor(0x007AFF, 0.94);
        p.doneButtonText        = rgbaColor(0xFFFFFF, 1.0);
        p.cardBackground        = rgbaColor(0xFFFFFF, 0.76);
        p.cardBorder            = rgbaColor(0x000000, 0.055);
        p.cardHoverBackground   = rgbaColor(0xEEF2F7, 0.96);
        p.cardHoverBorder       = rgbaColor(0x000000, 0.13);
        p.cardPressedBackground = rgbaColor(0xE2ECFC, 0.98);
        p.activeCardBackground  = rgbaColor(0x007AFF, 0.12);
        p.activeCardBorder      = rgbaColor(0x007AFF, 0.45);
        p.activeBadgeBackground = rgbaColor(0x007AFF, 1.0);
        p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
        p.pinBackground         = rgbaColor(0x007AFF, 0.14);
        p.pinBorder             = rgbaColor(0x007AFF, 0.50);
        p.pinTint               = rgbaColor(0x007AFF, 1.0);
        p.previewBackdrop       = rgbaColor(0x000000, 0.06);
        p.checkSelectedColor    = rgbaColor(0x007AFF, 1.0);
        p.checkUnselectedColor  = rgbaColor(0x6E6E73, 0.62);
        p.bannerBackground      = rgbaColor(0xFF9500, 0.11);
        p.bannerBorder          = rgbaColor(0xFF9500, 0.30);
        p.bannerText            = rgbaColor(0x9A4E00, 1.0);
        p.toastText             = rgbaColor(0xB25900, 1.0);
    }
    return p;
}

@end

@implementation BBDisplayOption
@end

CGDirectDisplayID BBDisplayIDForScreen(NSScreen * _Nullable screen) {
    if (!screen) return 0;
    NSNumber *num = screen.deviceDescription[@"NSScreenNumber"];
    return num ? (CGDirectDisplayID)num.unsignedIntValue : 0;
}

NSArray<BBDisplayOption *> *BBCurrentDisplayOptions(void) {
    NSMutableDictionary<NSString *, NSNumber *> *nameCounts = [NSMutableDictionary dictionary];
    NSMutableArray<BBDisplayOption *> *options = [NSMutableArray array];
    for (NSScreen *screen in NSScreen.screens) {
        CGDirectDisplayID did = BBDisplayIDForScreen(screen);
        if (did == 0) continue;
        BOOL builtIn = CGDisplayIsBuiltin(did) != 0;
        NSString *base = builtIn
            ? BBStr(@"内置显示器", @"Built-in Display")
            : (screen.localizedName.length > 0 ? screen.localizedName : BBStr(@"外接显示器", @"External Display"));
        NSInteger count = nameCounts[base].integerValue + 1;
        nameCounts[base] = @(count);
        BBDisplayOption *opt = [BBDisplayOption new];
        opt.displayID = did;
        opt.isBuiltIn = builtIn;
        opt.name = count == 1 ? base : [NSString stringWithFormat:@"%@ %ld", base, (long)count];
        [options addObject:opt];
    }
    return options;
}

static NSInteger clampInt(NSInteger v, NSInteger lo, NSInteger hi) {
    return MIN(MAX(v, lo), hi);
}

static CGFloat clampFloat(CGFloat v, CGFloat lo, CGFloat hi) {
    if (!isfinite(v)) return lo;
    return MIN(MAX(v, lo), hi);
}

@implementation BBSettingsStore {
    NSUserDefaults *_defaults;
    BOOL _batching;

    // In-memory cached values so hot-path reads do zero NSUserDefaults allocations.
    BBDisplayMode _displayMode;
    BOOL _useAllDisplays;
    NSArray<NSNumber *> *_selectedDisplayIDs;

    BBWindowSizePreset _listSizePreset;
    BOOL _hasListCustomSize;
    NSSize _listCustomSize;
    BBWindowSizePreset _gridSizePreset;
    BOOL _hasGridCustomSize;
    NSSize _gridCustomSize;

    BOOL _animationEnabled;
    BBTimingPreset _timingPreset;
    BOOL _hasCustomTimings;
    NSInteger _customHoverOpenDelayMs;
    NSInteger _customExpandDurationMs;
    NSInteger _customHoverCloseDelayMs;
    NSInteger _customCollapseDurationMs;

    BBTriggerZonePreset _triggerZonePreset;
    BOOL _hasCustomTriggerZone;
    CGFloat _customTriggerWidth;
    CGFloat _customTriggerHeight;

    CGFloat _fontSize;
    BOOL _hasCustomFontSize;
    CGFloat _customFontSize;
    BBAppearanceMode _appearanceMode;
    BBThemeStyle _themeStyle;
    BBPanelStyle _panelStyle;
    BBLanguage _language;
    BOOL _hideGitHubStarPrompt;
}

+ (instancetype)sharedStore {
    static BBSettingsStore *store = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[BBSettingsStore alloc] initWithUserDefaults:NSUserDefaults.standardUserDefaults];
    });
    return store;
}

- (instancetype)initWithUserDefaults:(NSUserDefaults *)defaults {
    self = [super init];
    if (!self) return nil;
    _defaults = defaults ?: NSUserDefaults.standardUserDefaults;
    [self loadFromDefaults];
    return self;
}

- (void)loadFromDefaults {
    NSInteger rawMode = [_defaults integerForKey:kKeyDisplayMode];
    _displayMode = (rawMode == BBDisplayModeGrid) ? BBDisplayModeGrid : BBDisplayModeList;

    _useAllDisplays = [_defaults objectForKey:kKeyUseAllDisplays] ? [_defaults boolForKey:kKeyUseAllDisplays] : YES;

    NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
    id rawIDs = [_defaults objectForKey:kKeySelectedDisplays];
    if ([rawIDs isKindOfClass:[NSArray class]]) {
        for (id item in (NSArray *)rawIDs) {
            if ([item isKindOfClass:[NSNumber class]] && [item unsignedIntValue] != 0) {
                if (![ids containsObject:item]) [ids addObject:item];
            }
        }
    }
    // Enforce mutually exclusive single-display selection when not in All Displays mode.
    if (!_useAllDisplays && ids.count > 1) {
        _selectedDisplayIDs = @[ids.firstObject];
    } else {
        _selectedDisplayIDs = [ids copy];
    }

    _listSizePreset = [self readPresetForKey:kKeyListSizePreset];
    _gridSizePreset = [self readPresetForKey:kKeyGridSizePreset];
    _listCustomSize = [self readCustomSizeForWKey:kKeyListCustomW hKey:kKeyListCustomH mode:BBDisplayModeList];
    _gridCustomSize = [self readCustomSizeForWKey:kKeyGridCustomW hKey:kKeyGridCustomH mode:BBDisplayModeGrid];
    _hasListCustomSize = [_defaults objectForKey:kKeyListHasCustom]
        ? [_defaults boolForKey:kKeyListHasCustom]
        : ([_defaults objectForKey:kKeyListCustomW] != nil);
    _hasGridCustomSize = [_defaults objectForKey:kKeyGridHasCustom]
        ? [_defaults boolForKey:kKeyGridHasCustom]
        : ([_defaults objectForKey:kKeyGridCustomW] != nil);

    _animationEnabled = [_defaults objectForKey:kKeyAnimationEnabled] ? [_defaults boolForKey:kKeyAnimationEnabled] : YES;

    if ([_defaults objectForKey:kKeyTimingPreset]) {
        NSInteger rawTP = [_defaults integerForKey:kKeyTimingPreset];
        _timingPreset = (rawTP >= BBTimingPresetFast && rawTP <= BBTimingPresetCustom) ? (BBTimingPreset)rawTP : BBTimingPresetStandard;
        _hasCustomTimings = [_defaults boolForKey:kKeyHasCustomTimings];
        _customHoverOpenDelayMs = [_defaults objectForKey:kKeyCustomOpenDelay] ? clampInt([_defaults integerForKey:kKeyCustomOpenDelay], 0, 1000) : 60;
        _customExpandDurationMs = [_defaults objectForKey:kKeyCustomExpandDur] ? clampInt([_defaults integerForKey:kKeyCustomExpandDur], 0, 800) : 280;
        _customHoverCloseDelayMs = [_defaults objectForKey:kKeyCustomCloseDelay] ? clampInt([_defaults integerForKey:kKeyCustomCloseDelay], 0, 1000) : 280;
        _customCollapseDurationMs = [_defaults objectForKey:kKeyCustomCollapseDur] ? clampInt([_defaults integerForKey:kKeyCustomCollapseDur], 0, 800) : 200;
    } else {
        // Migrate legacy timing keys while preserving any previously customized timings.
        BOOL hasLegacy = ([_defaults objectForKey:kKeyHoverOpenDelay] != nil ||
                          [_defaults objectForKey:kKeyExpandDuration] != nil ||
                          [_defaults objectForKey:kKeyHoverCloseDelay] != nil ||
                          [_defaults objectForKey:kKeyCollapseDuration] != nil);
        NSInteger o = [_defaults objectForKey:kKeyHoverOpenDelay] ? clampInt([_defaults integerForKey:kKeyHoverOpenDelay], 0, 1000) : 60;
        NSInteger e = [_defaults objectForKey:kKeyExpandDuration] ? clampInt([_defaults integerForKey:kKeyExpandDuration], 0, 800) : 280;
        NSInteger c = [_defaults objectForKey:kKeyHoverCloseDelay] ? clampInt([_defaults integerForKey:kKeyHoverCloseDelay], 0, 1000) : 280;
        NSInteger h = [_defaults objectForKey:kKeyCollapseDuration] ? clampInt([_defaults integerForKey:kKeyCollapseDuration], 0, 800) : 200;
        _customHoverOpenDelayMs = o;
        _customExpandDurationMs = e;
        _customHoverCloseDelayMs = c;
        _customCollapseDurationMs = h;
        if (!hasLegacy || (o == 60 && e == 280 && c == 280 && h == 200) || (o == 60 && e == 140 && c == 280 && h == 140)) {
            _timingPreset = BBTimingPresetStandard;
            _hasCustomTimings = NO;
        } else if ((o == 0 && e == 180 && c == 180 && h == 130) || (o == 0 && e == 80 && c == 180 && h == 80)) {
            _timingPreset = BBTimingPresetFast;
            _hasCustomTimings = NO;
        } else if ((o == 140 && e == 380 && c == 400 && h == 280) || (o == 160 && e == 240 && c == 420 && h == 220)) {
            _timingPreset = BBTimingPresetSmooth;
            _hasCustomTimings = NO;
        } else {
            _timingPreset = BBTimingPresetCustom;
            _hasCustomTimings = YES;
        }
    }

    NSInteger rawTrig = [_defaults objectForKey:kKeyTriggerPreset] ? [_defaults integerForKey:kKeyTriggerPreset] : BBTriggerZonePresetFull;
    _triggerZonePreset = (rawTrig >= BBTriggerZonePresetShallow && rawTrig <= BBTriggerZonePresetCustom) ? (BBTriggerZonePreset)rawTrig : BBTriggerZonePresetFull;
    _customTriggerWidth = [_defaults objectForKey:kKeyTriggerCustomW] ? clampFloat([_defaults doubleForKey:kKeyTriggerCustomW], 80.0, 800.0) : 240.0;
    _customTriggerHeight = [_defaults objectForKey:kKeyTriggerCustomH] ? clampFloat([_defaults doubleForKey:kKeyTriggerCustomH], 4.0, 80.0) : 32.0;
    _hasCustomTriggerZone = [_defaults objectForKey:kKeyHasCustomTrigger]
        ? [_defaults boolForKey:kKeyHasCustomTrigger]
        : ([_defaults objectForKey:kKeyTriggerCustomW] != nil);

    _fontSize = [_defaults objectForKey:kKeyFontSize] ? clampFloat([_defaults doubleForKey:kKeyFontSize], 10.0, 22.0) : 13.0;
    if ([_defaults objectForKey:kKeyHasCustomFontSize]) {
        _hasCustomFontSize = [_defaults boolForKey:kKeyHasCustomFontSize];
        _customFontSize = [_defaults objectForKey:kKeyCustomFontSize] ? clampFloat([_defaults doubleForKey:kKeyCustomFontSize], 10.0, 22.0) : _fontSize;
    } else {
        BOOL isPresetFont = (fabs(_fontSize - 12.0) < 0.01 || fabs(_fontSize - 13.0) < 0.01 ||
                             fabs(_fontSize - 15.0) < 0.01 || fabs(_fontSize - 17.0) < 0.01);
        _hasCustomFontSize = !isPresetFont;
        _customFontSize = _fontSize;
    }

    NSInteger rawApp = [_defaults objectForKey:kKeyAppearanceMode] ? [_defaults integerForKey:kKeyAppearanceMode] : BBAppearanceModeSystem;
    _appearanceMode = (rawApp >= BBAppearanceModeSystem && rawApp <= BBAppearanceModeDark) ? (BBAppearanceMode)rawApp : BBAppearanceModeSystem;

    NSInteger rawTheme = [_defaults objectForKey:kKeyThemeStyle] ? [_defaults integerForKey:kKeyThemeStyle] : BBThemeStyleNativeGlass;
    _themeStyle = (rawTheme >= BBThemeStyleNativeGlass && rawTheme <= BBThemeStyleWarmPaper) ? (BBThemeStyle)rawTheme : BBThemeStyleNativeGlass;

    NSInteger rawPanelStyle = [_defaults objectForKey:kKeyPanelStyle] ? [_defaults integerForKey:kKeyPanelStyle] : BBPanelStyleFloating;
    _panelStyle = (rawPanelStyle == BBPanelStyleNotch) ? BBPanelStyleNotch : BBPanelStyleFloating;

    NSInteger rawLang = [_defaults objectForKey:kKeyLanguage] ? [_defaults integerForKey:kKeyLanguage] : BBLanguageSystem;
    _language = (rawLang >= BBLanguageSystem && rawLang <= BBLanguageEnglish) ? (BBLanguage)rawLang : BBLanguageSystem;

    _hideGitHubStarPrompt = [_defaults boolForKey:kKeyHideStarPrompt];
}

- (BBWindowSizePreset)readPresetForKey:(NSString *)key {
    if (![_defaults objectForKey:key]) return BBWindowSizePresetMedium;
    NSInteger raw = [_defaults integerForKey:key];
    if (raw < BBWindowSizePresetSmall || raw > BBWindowSizePresetCustom) return BBWindowSizePresetMedium;
    return (BBWindowSizePreset)raw;
}

- (NSSize)readCustomSizeForWKey:(NSString *)wKey hKey:(NSString *)hKey mode:(BBDisplayMode)mode {
    NSSize def = [BBSettingsStore referenceSizeForPreset:BBWindowSizePresetMedium mode:mode];
    CGFloat w = [_defaults objectForKey:wKey] ? [_defaults doubleForKey:wKey] : def.width;
    CGFloat h = [_defaults objectForKey:hKey] ? [_defaults doubleForKey:hKey] : def.height;
    return [BBSettingsStore clampSize:NSMakeSize(w, h) forMode:mode];
}

- (void)notifyChanged {
    if (_batching) return;
    [NSNotificationCenter.defaultCenter postNotificationName:BBSettingsDidChangeNotification object:self];
}

#pragma mark - Display Mode

- (BBDisplayMode)displayMode { return _displayMode; }

- (void)setDisplayMode:(BBDisplayMode)displayMode {
    _displayMode = (displayMode == BBDisplayModeGrid) ? BBDisplayModeGrid : BBDisplayModeList;
    [_defaults setInteger:_displayMode forKey:kKeyDisplayMode];
    [self notifyChanged];
}

#pragma mark - Multi-Display Selection

- (BOOL)useAllDisplays { return _useAllDisplays; }

- (void)setUseAllDisplays:(BOOL)useAllDisplays {
    _useAllDisplays = useAllDisplays;
    [_defaults setBool:useAllDisplays forKey:kKeyUseAllDisplays];
    [self notifyChanged];
}

- (NSArray<NSNumber *> *)selectedDisplayIDs { return _selectedDisplayIDs; }

- (void)setSelectedDisplayIDs:(NSArray<NSNumber *> *)selectedDisplayIDs {
    _selectedDisplayIDs = [selectedDisplayIDs copy] ?: @[];
    [_defaults setObject:_selectedDisplayIDs forKey:kKeySelectedDisplays];
    [self notifyChanged];
}

- (BOOL)isDisplayIDSelected:(CGDirectDisplayID)displayID {
    if (displayID == 0 || _useAllDisplays) return NO;
    return [_selectedDisplayIDs containsObject:@(displayID)];
}

- (BOOL)isScreenEnabled:(NSScreen *)screen {
    if (!screen) return NO;
    if (_useAllDisplays || _selectedDisplayIDs.count == 0) return YES;

    BOOL anyConnectedMatch = NO;
    for (NSScreen *s in NSScreen.screens) {
        CGDirectDisplayID did = BBDisplayIDForScreen(s);
        if (did != 0 && [_selectedDisplayIDs containsObject:@(did)]) {
            anyConnectedMatch = YES;
            break;
        }
    }
    if (!anyConnectedMatch) return YES;

    CGDirectDisplayID did = BBDisplayIDForScreen(screen);
    return did != 0 && [_selectedDisplayIDs containsObject:@(did)];
}

- (void)selectSingleDisplayID:(CGDirectDisplayID)displayID {
    if (displayID == 0) return;
    _batching = YES;
    _useAllDisplays = NO;
    _selectedDisplayIDs = @[@(displayID)];
    [_defaults setBool:NO forKey:kKeyUseAllDisplays];
    [_defaults setObject:_selectedDisplayIDs forKey:kKeySelectedDisplays];
    _batching = NO;
    [self notifyChanged];
}

- (void)toggleDisplayID:(CGDirectDisplayID)displayID {
    if (displayID == 0) return;
    if (!_useAllDisplays && _selectedDisplayIDs.count == 1 && [_selectedDisplayIDs.firstObject unsignedIntValue] == displayID) {
        [self selectAllDisplays];
        return;
    }
    [self selectSingleDisplayID:displayID];
}

- (void)selectAllDisplays {
    _batching = YES;
    _useAllDisplays = YES;
    [_defaults setBool:YES forKey:kKeyUseAllDisplays];
    _batching = NO;
    [self notifyChanged];
}

#pragma mark - Window Size

+ (NSSize)referenceSizeForPreset:(BBWindowSizePreset)preset mode:(BBDisplayMode)mode {
    if (mode == BBDisplayModeGrid) {
        switch (preset) {
            case BBWindowSizePresetSmall:  return NSMakeSize(560, 340);
            case BBWindowSizePresetMedium: return NSMakeSize(760, 440);
            case BBWindowSizePresetLarge:  return NSMakeSize(980, 560);
            case BBWindowSizePresetCustom: return NSMakeSize(760, 440);
        }
    } else {
        switch (preset) {
            case BBWindowSizePresetSmall:  return NSMakeSize(320, 320);
            case BBWindowSizePresetMedium: return NSMakeSize(360, 420);
            case BBWindowSizePresetLarge:  return NSMakeSize(440, 560);
            case BBWindowSizePresetCustom: return NSMakeSize(360, 420);
        }
    }
    return NSMakeSize(360, 420);
}

+ (NSSize)clampSize:(NSSize)size forMode:(BBDisplayMode)mode {
    if (mode == BBDisplayModeGrid) {
        return NSMakeSize(round(clampFloat(size.width, 420, 1400)),
                          round(clampFloat(size.height, 220, 900)));
    }
    return NSMakeSize(round(clampFloat(size.width, 260, 900)),
                      round(clampFloat(size.height, 200, 900)));
}

+ (BOOL)parseDimensionText:(NSString *)text outValue:(CGFloat *)outValue {
    if (!text) return NO;
    NSString *trimmed = [[text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] lowercaseString];
    if ([trimmed hasSuffix:@"pt"] || [trimmed hasSuffix:@"px"] || [trimmed hasSuffix:@"ms"]) {
        trimmed = [[trimmed substringToIndex:trimmed.length - 2] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    }
    if (trimmed.length == 0) return NO;
    NSScanner *scanner = [NSScanner scannerWithString:trimmed];
    double val = 0;
    if (![scanner scanDouble:&val] || !scanner.isAtEnd || !isfinite(val)) return NO;
    if (outValue) *outValue = (CGFloat)val;
    return YES;
}

- (BBWindowSizePreset)sizePresetForMode:(BBDisplayMode)mode {
    return (mode == BBDisplayModeGrid) ? _gridSizePreset : _listSizePreset;
}

- (void)setSizePreset:(BBWindowSizePreset)preset forMode:(BBDisplayMode)mode {
    if (mode == BBDisplayModeGrid) {
        _gridSizePreset = preset;
        [_defaults setInteger:preset forKey:kKeyGridSizePreset];
    } else {
        _listSizePreset = preset;
        [_defaults setInteger:preset forKey:kKeyListSizePreset];
    }
    [self notifyChanged];
}

- (BOOL)hasCustomSizeForMode:(BBDisplayMode)mode {
    return (mode == BBDisplayModeGrid) ? _hasGridCustomSize : _hasListCustomSize;
}

- (NSSize)customSizeForMode:(BBDisplayMode)mode {
    return (mode == BBDisplayModeGrid) ? _gridCustomSize : _listCustomSize;
}

- (void)setCustomSize:(NSSize)size forMode:(BBDisplayMode)mode {
    NSSize clamped = [BBSettingsStore clampSize:size forMode:mode];
    _batching = YES;
    if (mode == BBDisplayModeGrid) {
        _gridCustomSize = clamped;
        _hasGridCustomSize = YES;
        _gridSizePreset = BBWindowSizePresetCustom;
        [_defaults setDouble:clamped.width forKey:kKeyGridCustomW];
        [_defaults setDouble:clamped.height forKey:kKeyGridCustomH];
        [_defaults setBool:YES forKey:kKeyGridHasCustom];
        [_defaults setInteger:BBWindowSizePresetCustom forKey:kKeyGridSizePreset];
    } else {
        _listCustomSize = clamped;
        _hasListCustomSize = YES;
        _listSizePreset = BBWindowSizePresetCustom;
        [_defaults setDouble:clamped.width forKey:kKeyListCustomW];
        [_defaults setDouble:clamped.height forKey:kKeyListCustomH];
        [_defaults setBool:YES forKey:kKeyListHasCustom];
        [_defaults setInteger:BBWindowSizePresetCustom forKey:kKeyListSizePreset];
    }
    _batching = NO;
    [self notifyChanged];
}

- (NSSize)resolvedMaxSizeForMode:(BBDisplayMode)mode screen:(nullable NSScreen *)screen {
    BBWindowSizePreset preset = [self sizePresetForMode:mode];
    NSSize desired = (preset == BBWindowSizePresetCustom)
        ? [self customSizeForMode:mode]
        : [BBSettingsStore referenceSizeForPreset:preset mode:mode];
    if (!screen) return desired;
    CGFloat maxW = MAX(260, screen.frame.size.width - 36);
    CGFloat maxH = MAX(200, screen.visibleFrame.size.height - 48);
    return NSMakeSize(round(MIN(desired.width, maxW)), round(MIN(desired.height, maxH)));
}

#pragma mark - Hover & Animation Timings

- (BOOL)animationEnabled { return _animationEnabled; }
- (void)setAnimationEnabled:(BOOL)enabled {
    if (_animationEnabled == enabled) return;
    _animationEnabled = enabled;
    [_defaults setBool:enabled forKey:kKeyAnimationEnabled];
    [self notifyChanged];
}

- (BOOL)hasCustomTimings { return _hasCustomTimings; }
- (NSInteger)customHoverOpenDelayMs { return _customHoverOpenDelayMs; }
- (NSInteger)customExpandDurationMs { return _customExpandDurationMs; }
- (NSInteger)customHoverCloseDelayMs { return _customHoverCloseDelayMs; }
- (NSInteger)customCollapseDurationMs { return _customCollapseDurationMs; }

- (NSInteger)hoverOpenDelayMs {
    switch (_timingPreset) {
        case BBTimingPresetFast:     return 0;
        case BBTimingPresetStandard: return 60;
        case BBTimingPresetSmooth:   return 140;
        case BBTimingPresetCustom:   return _customHoverOpenDelayMs;
    }
}
- (void)setHoverOpenDelayMs:(NSInteger)ms {
    [self setTimingsOpenDelay:ms
               expandDuration:self.expandDurationMs
                   closeDelay:self.hoverCloseDelayMs
             collapseDuration:self.collapseDurationMs];
}

- (NSInteger)expandDurationMs {
    switch (_timingPreset) {
        case BBTimingPresetFast:     return 180;
        case BBTimingPresetStandard: return 280;
        case BBTimingPresetSmooth:   return 380;
        case BBTimingPresetCustom:   return _customExpandDurationMs;
    }
}
- (void)setExpandDurationMs:(NSInteger)ms {
    [self setTimingsOpenDelay:self.hoverOpenDelayMs
               expandDuration:ms
                   closeDelay:self.hoverCloseDelayMs
             collapseDuration:self.collapseDurationMs];
}

- (NSInteger)hoverCloseDelayMs {
    switch (_timingPreset) {
        case BBTimingPresetFast:     return 180;
        case BBTimingPresetStandard: return 280;
        case BBTimingPresetSmooth:   return 400;
        case BBTimingPresetCustom:   return _customHoverCloseDelayMs;
    }
}
- (void)setHoverCloseDelayMs:(NSInteger)ms {
    [self setTimingsOpenDelay:self.hoverOpenDelayMs
               expandDuration:self.expandDurationMs
                   closeDelay:ms
             collapseDuration:self.collapseDurationMs];
}

- (NSInteger)collapseDurationMs {
    switch (_timingPreset) {
        case BBTimingPresetFast:     return 130;
        case BBTimingPresetStandard: return 200;
        case BBTimingPresetSmooth:   return 280;
        case BBTimingPresetCustom:   return _customCollapseDurationMs;
    }
}
- (void)setCollapseDurationMs:(NSInteger)ms {
    [self setTimingsOpenDelay:self.hoverOpenDelayMs
               expandDuration:self.expandDurationMs
                   closeDelay:self.hoverCloseDelayMs
             collapseDuration:ms];
}

- (BBTimingPreset)currentTimingPreset {
    return _timingPreset;
}

- (void)applyTimingPreset:(BBTimingPreset)preset {
    if (preset < BBTimingPresetFast || preset > BBTimingPresetCustom) {
        preset = BBTimingPresetStandard;
    }
    _timingPreset = preset;
    [_defaults setInteger:_timingPreset forKey:kKeyTimingPreset];
    [self notifyChanged];
}

- (void)setTimingsOpenDelay:(NSInteger)openDelayMs
             expandDuration:(NSInteger)expandDurationMs
                 closeDelay:(NSInteger)closeDelayMs
           collapseDuration:(NSInteger)collapseDurationMs {
    _batching = YES;
    _customHoverOpenDelayMs = clampInt(openDelayMs, 0, 1000);
    _customExpandDurationMs = clampInt(expandDurationMs, 0, 800);
    _customHoverCloseDelayMs = clampInt(closeDelayMs, 0, 1000);
    _customCollapseDurationMs = clampInt(collapseDurationMs, 0, 800);
    _hasCustomTimings = YES;
    _timingPreset = BBTimingPresetCustom;
    [_defaults setInteger:_customHoverOpenDelayMs forKey:kKeyCustomOpenDelay];
    [_defaults setInteger:_customExpandDurationMs forKey:kKeyCustomExpandDur];
    [_defaults setInteger:_customHoverCloseDelayMs forKey:kKeyCustomCloseDelay];
    [_defaults setInteger:_customCollapseDurationMs forKey:kKeyCustomCollapseDur];
    [_defaults setBool:YES forKey:kKeyHasCustomTimings];
    [_defaults setInteger:_timingPreset forKey:kKeyTimingPreset];
    _batching = NO;
    [self notifyChanged];
}

#pragma mark - Top Hover Trigger Zone

- (BBTriggerZonePreset)triggerZonePreset { return _triggerZonePreset; }
- (BOOL)hasCustomTriggerZone { return _hasCustomTriggerZone; }

- (void)setTriggerZonePreset:(BBTriggerZonePreset)preset {
    if (preset < BBTriggerZonePresetShallow || preset > BBTriggerZonePresetCustom) {
        preset = BBTriggerZonePresetFull;
    }
    _triggerZonePreset = preset;
    [_defaults setInteger:_triggerZonePreset forKey:kKeyTriggerPreset];
    [self notifyChanged];
}

- (CGFloat)customTriggerWidth { return _customTriggerWidth; }
- (void)setCustomTriggerWidth:(CGFloat)width {
    [self setCustomTriggerWidth:width height:_customTriggerHeight];
}

- (CGFloat)customTriggerHeight { return _customTriggerHeight; }
- (void)setCustomTriggerHeight:(CGFloat)height {
    [self setCustomTriggerWidth:_customTriggerWidth height:height];
}

- (void)setCustomTriggerWidth:(CGFloat)width height:(CGFloat)height {
    _batching = YES;
    _customTriggerWidth = round(clampFloat(width, 80.0, 800.0));
    _customTriggerHeight = round(clampFloat(height, 4.0, 80.0));
    _hasCustomTriggerZone = YES;
    _triggerZonePreset = BBTriggerZonePresetCustom;
    [_defaults setDouble:_customTriggerWidth forKey:kKeyTriggerCustomW];
    [_defaults setDouble:_customTriggerHeight forKey:kKeyTriggerCustomH];
    [_defaults setBool:YES forKey:kKeyHasCustomTrigger];
    [_defaults setInteger:_triggerZonePreset forKey:kKeyTriggerPreset];
    _batching = NO;
    [self notifyChanged];
}

- (NSSize)resolvedTriggerSizeForScreen:(nullable NSScreen *)screen {
    CGFloat barThickness = NSStatusBar.systemStatusBar ? NSStatusBar.systemStatusBar.thickness : 24.0;
    CGFloat safeTop = screen ? screen.safeAreaInsets.top : 0.0;
    CGFloat band = MAX(22.0, MAX(safeTop, barThickness));
    CGFloat defaultW = 240.0;
    if (screen && safeTop > 0) {
        CGFloat notch = NSMinX(screen.auxiliaryTopRightArea) - NSMaxX(screen.auxiliaryTopLeftArea);
        if (notch > 0) defaultW = MAX(defaultW, notch + 36.0);
    }

    switch (_triggerZonePreset) {
        case BBTriggerZonePresetShallow:
            return NSMakeSize(defaultW, round(MAX(8.0, band * 0.35)));
        case BBTriggerZonePresetHalf:
            return NSMakeSize(defaultW, round(MAX(12.0, band * 0.55)));
        case BBTriggerZonePresetFull:
            return NSMakeSize(defaultW, round(band));
        case BBTriggerZonePresetDeep:
            return NSMakeSize(MAX(defaultW, 280.0), round(MIN(80.0, band + 14.0)));
        case BBTriggerZonePresetCustom: {
            CGFloat maxW = screen ? MAX(80.0, screen.frame.size.width - 40.0) : 800.0;
            return NSMakeSize(round(MIN(_customTriggerWidth, maxW)), round(_customTriggerHeight));
        }
    }
}

#pragma mark - Font Size

- (CGFloat)fontSize { return _fontSize; }
- (BOOL)hasCustomFontSize { return _hasCustomFontSize; }
- (CGFloat)customFontSize { return _customFontSize; }

- (void)setFontSize:(CGFloat)fontSize {
    _fontSize = round(clampFloat(fontSize, 10.0, 22.0) * 2.0) / 2.0;
    [_defaults setDouble:_fontSize forKey:kKeyFontSize];
    [self notifyChanged];
}

- (void)setCustomFontSize:(CGFloat)fontSize {
    _batching = YES;
    CGFloat clamped = round(clampFloat(fontSize, 10.0, 22.0) * 2.0) / 2.0;
    _customFontSize = clamped;
    _hasCustomFontSize = YES;
    _fontSize = clamped;
    [_defaults setDouble:_customFontSize forKey:kKeyCustomFontSize];
    [_defaults setBool:YES forKey:kKeyHasCustomFontSize];
    [_defaults setDouble:_fontSize forKey:kKeyFontSize];
    _batching = NO;
    [self notifyChanged];
}

- (void)applySavedCustomFontSize {
    if (!_hasCustomFontSize) return;
    self.fontSize = _customFontSize;
}

- (CGFloat)subtitleFontSize {
    return MAX(9.5, round((_fontSize - 2.0) * 2.0) / 2.0);
}

#pragma mark - Appearance & Theme

- (BBAppearanceMode)appearanceMode { return _appearanceMode; }

- (void)setAppearanceMode:(BBAppearanceMode)appearanceMode {
    if (appearanceMode < BBAppearanceModeSystem || appearanceMode > BBAppearanceModeDark) {
        appearanceMode = BBAppearanceModeSystem;
    }
    _appearanceMode = appearanceMode;
    [_defaults setInteger:_appearanceMode forKey:kKeyAppearanceMode];
    [self notifyChanged];
}

- (BBThemeStyle)themeStyle { return _themeStyle; }

- (void)setThemeStyle:(BBThemeStyle)themeStyle {
    if (themeStyle < BBThemeStyleNativeGlass || themeStyle > BBThemeStyleWarmPaper) {
        themeStyle = BBThemeStyleNativeGlass;
    }
    _themeStyle = themeStyle;
    [_defaults setInteger:_themeStyle forKey:kKeyThemeStyle];
    [self notifyChanged];
}

- (BBPanelStyle)panelStyle { return _panelStyle; }

- (void)setPanelStyle:(BBPanelStyle)panelStyle {
    _panelStyle = (panelStyle == BBPanelStyleNotch) ? BBPanelStyleNotch : BBPanelStyleFloating;
    [_defaults setInteger:_panelStyle forKey:kKeyPanelStyle];
    [self notifyChanged];
}

- (BOOL)resolvedIsDark {
    if (_appearanceMode == BBAppearanceModeLight) return NO;
    if (_appearanceMode == BBAppearanceModeDark) return YES;
    NSAppearance *effective = NSApp ? NSApp.effectiveAppearance : nil;
    if (effective) {
        NSAppearanceName match = [effective bestMatchFromAppearancesWithNames:@[NSAppearanceNameDarkAqua, NSAppearanceNameAqua]];
        if (match) return [match isEqualToString:NSAppearanceNameDarkAqua];
    }
    NSString *sysStyle = [NSUserDefaults.standardUserDefaults stringForKey:@"AppleInterfaceStyle"];
    return [sysStyle isEqualToString:@"Dark"];
}

- (BBThemePalette *)resolvedPalette {
    return [BBThemePalette paletteForStyle:_themeStyle dark:[self resolvedIsDark]];
}

#pragma mark - Language

- (BBLanguage)language { return _language; }

- (void)setLanguage:(BBLanguage)language {
    if (language < BBLanguageSystem || language > BBLanguageEnglish) {
        language = BBLanguageSystem;
    }
    _language = language;
    [_defaults setInteger:_language forKey:kKeyLanguage];
    [self notifyChanged];
}

- (BOOL)isChinese {
    if (_language == BBLanguageZhHans) return YES;
    if (_language == BBLanguageEnglish) return NO;
    NSString *first = NSLocale.preferredLanguages.firstObject.lowercaseString;
    return [first hasPrefix:@"zh"];
}

- (BOOL)hideGitHubStarPrompt { return _hideGitHubStarPrompt; }

- (void)setHideGitHubStarPrompt:(BOOL)hide {
    if (_hideGitHubStarPrompt == hide) return;
    _hideGitHubStarPrompt = hide;
    [_defaults setBool:hide forKey:kKeyHideStarPrompt];
    [self notifyChanged];
}

@end

#pragma mark - Modal Dialogs (NotchNotes Style)

static NSTextField *makeDialogRow(NSView *container, CGFloat y, NSString *label, NSString *value, NSString *unit, NSString *placeholder) {
    NSTextField *lbl = [NSTextField labelWithString:label];
    lbl.alignment = NSTextAlignmentRight;
    lbl.frame = NSMakeRect(0, y + 2, 130, 20);
    [container addSubview:lbl];

    NSTextField *field = [NSTextField textFieldWithString:value];
    field.alignment = NSTextAlignmentRight;
    field.placeholderString = placeholder;
    field.frame = NSMakeRect(138, y, 90, 22);
    [container addSubview:field];

    NSTextField *unitLbl = [NSTextField labelWithString:unit];
    unitLbl.textColor = NSColor.secondaryLabelColor;
    unitLbl.frame = NSMakeRect(234, y + 2, 34, 20);
    [container addSubview:unitLbl];
    return field;
}

static void showWarningAlert(NSString *title, NSString *message) {
    NSAlert *alert = [NSAlert new];
    alert.alertStyle = NSAlertStyleWarning;
    alert.messageText = title;
    alert.informativeText = message;
    [alert addButtonWithTitle:BBStr(@"好", @"OK")];
    alert.window.level = NSStatusWindowLevel + 2;
    [NSApp activateIgnoringOtherApps:YES];
    [alert runModal];
}

@implementation BBSettingsDialogs

+ (void)promptCustomSizeForMode:(BBDisplayMode)mode store:(BBSettingsStore *)store {
    NSSize current = [store hasCustomSizeForMode:mode]
        ? [store customSizeForMode:mode]
        : [BBSettingsStore referenceSizeForPreset:[store sizePresetForMode:mode] mode:mode];

    NSString *modeName = (mode == BBDisplayModeGrid) ? BBStr(@"横向卡片模式", @"Horizontal Cards") : BBStr(@"列表模式", @"List Mode");
    NSString *wRange = (mode == BBDisplayModeGrid) ? @"420–1400" : @"260–900";
    NSString *hRange = (mode == BBDisplayModeGrid) ? @"220–900" : @"200–900";

    NSAlert *alert = [NSAlert new];
    alert.alertStyle = NSAlertStyleInformational;
    alert.messageText = [store isChinese]
        ? [NSString stringWithFormat:@"自定义%@窗口大小", modeName]
        : [NSString stringWithFormat:@"Custom %@ Window Size", modeName];
    alert.informativeText = BBStr(@"输入最大宽度和最大高度（卡片较少时高度会自动贴合内容）。",
                                  @"Enter max width and height (panel shrinks automatically when fewer cards are open).");
    [alert addButtonWithTitle:BBStr(@"应用", @"Apply")];
    [alert addButtonWithTitle:BBStr(@"取消", @"Cancel")];

    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 276, 62)];
    NSTextField *wField = makeDialogRow(box, 34, BBStr(@"最大宽度：", @"Max Width:"), [NSString stringWithFormat:@"%.0f", current.width], @"pt", wRange);
    NSTextField *hField = makeDialogRow(box, 4,  BBStr(@"最大高度：", @"Max Height:"), [NSString stringWithFormat:@"%.0f", current.height], @"pt", hRange);
    wField.nextKeyView = hField;
    hField.nextKeyView = wField;
    alert.accessoryView = box;
    alert.window.level = NSStatusWindowLevel + 2;
    alert.window.initialFirstResponder = wField;

    [NSApp activateIgnoringOtherApps:YES];
    if ([alert runModal] != NSAlertFirstButtonReturn) return;

    CGFloat w = 0, h = 0;
    if (![BBSettingsStore parseDimensionText:wField.stringValue outValue:&w] ||
        ![BBSettingsStore parseDimensionText:hField.stringValue outValue:&h] || w <= 0 || h <= 0) {
        showWarningAlert(BBStr(@"尺寸无效", @"Invalid Size"),
                         BBStr(@"请输入正数宽高（例如 760 和 440）。", @"Please enter positive numbers (e.g. 760 and 440)."));
        return;
    }
    [store setCustomSize:NSMakeSize(w, h) forMode:mode];
}

+ (void)promptCustomTimingsWithStore:(BBSettingsStore *)store {
    NSAlert *alert = [NSAlert new];
    alert.alertStyle = NSAlertStyleInformational;
    alert.messageText = BBStr(@"自定义悬停与动画时间", @"Custom Hover & Animation Timings");
    alert.informativeText = BBStr(@"输入毫秒（ms）；设为 0 表示无延迟或瞬间完成。",
                                  @"Enter milliseconds (ms). Use 0 for instant response.");
    [alert addButtonWithTitle:BBStr(@"应用", @"Apply")];
    [alert addButtonWithTitle:BBStr(@"取消", @"Cancel")];

    NSInteger initOpen = store.hasCustomTimings ? store.customHoverOpenDelayMs : store.hoverOpenDelayMs;
    NSInteger initExp  = store.hasCustomTimings ? store.customExpandDurationMs : store.expandDurationMs;
    NSInteger initCls  = store.hasCustomTimings ? store.customHoverCloseDelayMs : store.hoverCloseDelayMs;
    NSInteger initCol  = store.hasCustomTimings ? store.customCollapseDurationMs : store.collapseDurationMs;

    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 276, 124)];
    NSTextField *openDelay = makeDialogRow(box, 96, BBStr(@"悬停触发延迟：", @"Hover Delay:"), [NSString stringWithFormat:@"%ld", (long)initOpen], @"ms", @"0–1000");
    NSTextField *expandDur = makeDialogRow(box, 66, BBStr(@"展开动画时长：", @"Expand Duration:"), [NSString stringWithFormat:@"%ld", (long)initExp], @"ms", @"0–800");
    NSTextField *closeDelay = makeDialogRow(box, 36, BBStr(@"移出收起延迟：", @"Hide Delay:"), [NSString stringWithFormat:@"%ld", (long)initCls], @"ms", @"0–1000");
    NSTextField *collapseDur = makeDialogRow(box, 6, BBStr(@"收起动画时长：", @"Collapse Duration:"), [NSString stringWithFormat:@"%ld", (long)initCol], @"ms", @"0–800");
    openDelay.nextKeyView = expandDur;
    expandDur.nextKeyView = closeDelay;
    closeDelay.nextKeyView = collapseDur;
    collapseDur.nextKeyView = openDelay;
    alert.accessoryView = box;
    alert.window.level = NSStatusWindowLevel + 2;
    alert.window.initialFirstResponder = openDelay;

    [NSApp activateIgnoringOtherApps:YES];
    if ([alert runModal] != NSAlertFirstButtonReturn) return;

    CGFloat o = 0, e = 0, c = 0, h = 0;
    if (![BBSettingsStore parseDimensionText:openDelay.stringValue outValue:&o] ||
        ![BBSettingsStore parseDimensionText:expandDur.stringValue outValue:&e] ||
        ![BBSettingsStore parseDimensionText:closeDelay.stringValue outValue:&c] ||
        ![BBSettingsStore parseDimensionText:collapseDur.stringValue outValue:&h] ||
        o < 0 || e < 0 || c < 0 || h < 0) {
        showWarningAlert(BBStr(@"时间无效", @"Invalid Timing"),
                         BBStr(@"请输入 0 或正整数毫秒值。", @"Please enter 0 or positive millisecond values."));
        return;
    }
    [store setTimingsOpenDelay:(NSInteger)llround(o)
                expandDuration:(NSInteger)llround(e)
                    closeDelay:(NSInteger)llround(c)
              collapseDuration:(NSInteger)llround(h)];
}

+ (void)promptCustomTriggerZoneWithStore:(BBSettingsStore *)store {
    NSSize cur = store.hasCustomTriggerZone
        ? NSMakeSize(store.customTriggerWidth, store.customTriggerHeight)
        : [store resolvedTriggerSizeForScreen:NSScreen.mainScreen];

    NSAlert *alert = [NSAlert new];
    alert.alertStyle = NSAlertStyleInformational;
    alert.messageText = BBStr(@"自定义顶部触发区域", @"Custom Top Trigger Area");
    alert.informativeText = BBStr(@"设置屏幕顶部中央热区的宽度与向下触发深度（深度越大越容易触发，越小越防误触）。",
                                  @"Set the top-center hover hotzone width and downward trigger depth (larger depth is easier to hit; smaller prevents accidental triggers).");
    [alert addButtonWithTitle:BBStr(@"应用", @"Apply")];
    [alert addButtonWithTitle:BBStr(@"取消", @"Cancel")];

    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 276, 62)];
    NSTextField *wField = makeDialogRow(box, 34, BBStr(@"热区宽度：", @"Trigger Width:"), [NSString stringWithFormat:@"%.0f", cur.width], @"pt", @"80–800");
    NSTextField *hField = makeDialogRow(box, 4,  BBStr(@"向下深度：", @"Trigger Depth:"), [NSString stringWithFormat:@"%.0f", cur.height], @"pt", @"4–80");
    wField.nextKeyView = hField;
    hField.nextKeyView = wField;
    alert.accessoryView = box;
    alert.window.level = NSStatusWindowLevel + 2;
    alert.window.initialFirstResponder = wField;

    [NSApp activateIgnoringOtherApps:YES];
    if ([alert runModal] != NSAlertFirstButtonReturn) return;

    CGFloat w = 0, h = 0;
    if (![BBSettingsStore parseDimensionText:wField.stringValue outValue:&w] ||
        ![BBSettingsStore parseDimensionText:hField.stringValue outValue:&h] || w <= 0 || h <= 0) {
        showWarningAlert(BBStr(@"参数无效", @"Invalid Trigger Area"),
                         BBStr(@"请输入正数宽高（例如宽 240、深度 32）。", @"Please enter positive numbers (e.g. width 240, depth 32)."));
        return;
    }
    [store setCustomTriggerWidth:w height:h];
}

+ (void)promptCustomFontSizeWithStore:(BBSettingsStore *)store {
    NSAlert *alert = [NSAlert new];
    alert.alertStyle = NSAlertStyleInformational;
    alert.messageText = BBStr(@"自定义文字大小", @"Custom Font Size");
    alert.informativeText = BBStr(@"输入主标题字号（10–22 pt），副标题和卡片高度会自动等比适配。",
                                  @"Enter primary font size (10–22 pt). Subtitles and card height scale automatically.");
    [alert addButtonWithTitle:BBStr(@"应用", @"Apply")];
    [alert addButtonWithTitle:BBStr(@"取消", @"Cancel")];

    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 276, 32)];
    CGFloat initFont = store.hasCustomFontSize ? store.customFontSize : store.fontSize;
    NSString *fontText = (fabs(initFont - round(initFont)) < 0.01)
        ? [NSString stringWithFormat:@"%.0f", initFont]
        : [NSString stringWithFormat:@"%.1f", initFont];
    NSTextField *field = makeDialogRow(box, 4, BBStr(@"主标题字号：", @"Title Font Size:"), fontText, @"pt", @"10–22");
    alert.accessoryView = box;
    alert.window.level = NSStatusWindowLevel + 2;
    alert.window.initialFirstResponder = field;

    [NSApp activateIgnoringOtherApps:YES];
    if ([alert runModal] != NSAlertFirstButtonReturn) return;

    CGFloat val = 0;
    if (![BBSettingsStore parseDimensionText:field.stringValue outValue:&val] || val < 10 || val > 22) {
        showWarningAlert(BBStr(@"字号无效", @"Invalid Font Size"),
                         BBStr(@"请输入 10 到 22 之间的数字。", @"Please enter a number between 10 and 22."));
        return;
    }
    [store setCustomFontSize:val];
}

@end
