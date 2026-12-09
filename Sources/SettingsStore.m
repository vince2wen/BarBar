#import "SettingsStore.h"

NSNotificationName const BBSettingsDidChangeNotification = @"BBSettingsDidChangeNotification";

static NSString * const kKeyDisplayMode       = @"barbar.settings.displayMode";
static NSString * const kKeyUseAllDisplays    = @"barbar.settings.useAllDisplays";
static NSString * const kKeySelectedDisplays  = @"barbar.settings.selectedDisplayIDs";

static NSString * const kKeyListSizePreset    = @"barbar.settings.listSizePreset";
static NSString * const kKeyListCustomW       = @"barbar.settings.listCustomW";
static NSString * const kKeyListCustomH       = @"barbar.settings.listCustomH";

static NSString * const kKeyGridSizePreset    = @"barbar.settings.gridSizePreset";
static NSString * const kKeyGridCustomW       = @"barbar.settings.gridCustomW";
static NSString * const kKeyGridCustomH       = @"barbar.settings.gridCustomH";

static NSString * const kKeyHoverOpenDelay    = @"barbar.settings.hoverOpenDelayMs";
static NSString * const kKeyExpandDuration    = @"barbar.settings.expandDurationMs";
static NSString * const kKeyHoverCloseDelay   = @"barbar.settings.hoverCloseDelayMs";
static NSString * const kKeyCollapseDuration  = @"barbar.settings.collapseDurationMs";

static NSString * const kKeyFontSize          = @"barbar.settings.fontSize";
static NSString * const kKeyAppearanceMode    = @"barbar.settings.appearanceMode";
static NSString * const kKeyThemeStyle        = @"barbar.settings.themeStyle";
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
        if (isDark) {
            // 方案 B · 夜间（刘海一体极简）
            p.panelTint             = rgbaColor(0x0D0D10, 0.88);
            p.panelBorder           = rgbaColor(0xFFFFFF, 0.12);
            p.headingText           = rgbaColor(0xF9FAFB, 1.0);
            p.primaryText           = rgbaColor(0xF9FAFB, 1.0);
            p.secondaryText         = rgbaColor(0x9CA3AF, 1.0);
            p.pillBackground        = rgbaColor(0xFFFFFF, 0.10);
            p.pillText              = rgbaColor(0xF9FAFB, 1.0);
            p.doneButtonBackground  = rgbaColor(0x3B82F6, 0.94);
            p.doneButtonText        = rgbaColor(0xFFFFFF, 1.0);
            p.cardBackground        = rgbaColor(0x1B1B20, 0.92);
            p.cardBorder            = rgbaColor(0xFFFFFF, 0.05);
            p.cardHoverBackground   = rgbaColor(0x26262D, 0.96);
            p.cardPressedBackground = rgbaColor(0x31313B, 0.98);
            p.activeCardBackground  = rgbaColor(0x2563EB, 0.22);
            p.activeCardBorder      = rgbaColor(0x60A5FA, 0.62);
            p.activeBadgeBackground = rgbaColor(0x3B82F6, 1.0);
            p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
            p.previewBackdrop       = rgbaColor(0x070709, 0.82);
            p.checkSelectedColor    = rgbaColor(0x60A5FA, 1.0);
            p.checkUnselectedColor  = rgbaColor(0x9CA3AF, 0.72);
            p.bannerBackground      = rgbaColor(0xF59E0B, 0.15);
            p.bannerBorder          = rgbaColor(0xF59E0B, 0.38);
            p.bannerText            = rgbaColor(0xFDE68A, 1.0);
            p.toastText             = rgbaColor(0xFCD34D, 1.0);
        } else {
            // 方案 B · 日间（刘海一体极简）
            p.panelTint             = rgbaColor(0xF4F4F6, 0.86);
            p.panelBorder           = rgbaColor(0x111827, 0.10);
            p.headingText           = rgbaColor(0x111827, 1.0);
            p.primaryText           = rgbaColor(0x111827, 1.0);
            p.secondaryText         = rgbaColor(0x6B7280, 1.0);
            p.pillBackground        = rgbaColor(0x111827, 0.07);
            p.pillText              = rgbaColor(0x111827, 1.0);
            p.doneButtonBackground  = rgbaColor(0x2563EB, 0.96);
            p.doneButtonText        = rgbaColor(0xFFFFFF, 1.0);
            p.cardBackground        = rgbaColor(0xFFFFFF, 0.94);
            p.cardBorder            = rgbaColor(0x111827, 0.06);
            p.cardHoverBackground   = rgbaColor(0xEEF2F9, 0.98);
            p.cardPressedBackground = rgbaColor(0xE0E8F6, 1.0);
            p.activeCardBackground  = rgbaColor(0x2563EB, 0.10);
            p.activeCardBorder      = rgbaColor(0x2563EB, 0.54);
            p.activeBadgeBackground = rgbaColor(0x2563EB, 1.0);
            p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
            p.previewBackdrop       = rgbaColor(0xE5E7EB, 0.75);
            p.checkSelectedColor    = rgbaColor(0x2563EB, 1.0);
            p.checkUnselectedColor  = rgbaColor(0x6B7280, 0.65);
            p.bannerBackground      = rgbaColor(0xD97706, 0.10);
            p.bannerBorder          = rgbaColor(0xD97706, 0.30);
            p.bannerText            = rgbaColor(0x92400E, 1.0);
            p.toastText             = rgbaColor(0xB45309, 1.0);
        }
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
            p.cardHoverBackground   = rgbaColor(0x323236, 0.94);
            p.cardPressedBackground = rgbaColor(0x3F3F46, 0.98);
            p.activeCardBackground  = rgbaColor(0xF59E0B, 0.17);
            p.activeCardBorder      = rgbaColor(0xF59E0B, 0.54);
            p.activeBadgeBackground = rgbaColor(0xF59E0B, 1.0);
            p.activeBadgeText       = rgbaColor(0x18181B, 1.0);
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
            p.cardHoverBackground   = rgbaColor(0xF3EFEA, 0.96);
            p.cardPressedBackground = rgbaColor(0xEAE2D8, 1.0);
            p.activeCardBackground  = rgbaColor(0xD97706, 0.11);
            p.activeCardBorder      = rgbaColor(0xD97706, 0.48);
            p.activeBadgeBackground = rgbaColor(0xD97706, 1.0);
            p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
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
        p.cardHoverBackground   = rgbaColor(0xFFFFFF, 0.145);
        p.cardPressedBackground = rgbaColor(0xFFFFFF, 0.21);
        p.activeCardBackground  = rgbaColor(0x0A84FF, 0.21);
        p.activeCardBorder      = rgbaColor(0x409CFF, 0.56);
        p.activeBadgeBackground = rgbaColor(0x0A84FF, 1.0);
        p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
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
        p.cardHoverBackground   = rgbaColor(0xFFFFFF, 0.95);
        p.cardPressedBackground = rgbaColor(0xE8F2FF, 0.98);
        p.activeCardBackground  = rgbaColor(0x007AFF, 0.12);
        p.activeCardBorder      = rgbaColor(0x007AFF, 0.45);
        p.activeBadgeBackground = rgbaColor(0x007AFF, 1.0);
        p.activeBadgeText       = rgbaColor(0xFFFFFF, 1.0);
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
    NSSize _listCustomSize;
    BBWindowSizePreset _gridSizePreset;
    NSSize _gridCustomSize;

    NSInteger _hoverOpenDelayMs;
    NSInteger _expandDurationMs;
    NSInteger _hoverCloseDelayMs;
    NSInteger _collapseDurationMs;

    CGFloat _fontSize;
    BBAppearanceMode _appearanceMode;
    BBThemeStyle _themeStyle;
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
    _selectedDisplayIDs = [ids copy];

    _listSizePreset = [self readPresetForKey:kKeyListSizePreset];
    _gridSizePreset = [self readPresetForKey:kKeyGridSizePreset];
    _listCustomSize = [self readCustomSizeForWKey:kKeyListCustomW hKey:kKeyListCustomH mode:BBDisplayModeList];
    _gridCustomSize = [self readCustomSizeForWKey:kKeyGridCustomW hKey:kKeyGridCustomH mode:BBDisplayModeGrid];

    _hoverOpenDelayMs = [_defaults objectForKey:kKeyHoverOpenDelay] ? clampInt([_defaults integerForKey:kKeyHoverOpenDelay], 0, 1000) : 60;
    _expandDurationMs = [_defaults objectForKey:kKeyExpandDuration] ? clampInt([_defaults integerForKey:kKeyExpandDuration], 0, 600) : 140;
    _hoverCloseDelayMs = [_defaults objectForKey:kKeyHoverCloseDelay] ? clampInt([_defaults integerForKey:kKeyHoverCloseDelay], 0, 1000) : 280;
    _collapseDurationMs = [_defaults objectForKey:kKeyCollapseDuration] ? clampInt([_defaults integerForKey:kKeyCollapseDuration], 0, 600) : 140;

    _fontSize = [_defaults objectForKey:kKeyFontSize] ? clampFloat([_defaults doubleForKey:kKeyFontSize], 10.0, 22.0) : 13.0;

    NSInteger rawApp = [_defaults objectForKey:kKeyAppearanceMode] ? [_defaults integerForKey:kKeyAppearanceMode] : BBAppearanceModeSystem;
    _appearanceMode = (rawApp >= BBAppearanceModeSystem && rawApp <= BBAppearanceModeDark) ? (BBAppearanceMode)rawApp : BBAppearanceModeSystem;

    NSInteger rawTheme = [_defaults objectForKey:kKeyThemeStyle] ? [_defaults integerForKey:kKeyThemeStyle] : BBThemeStyleNativeGlass;
    _themeStyle = (rawTheme >= BBThemeStyleNativeGlass && rawTheme <= BBThemeStyleWarmPaper) ? (BBThemeStyle)rawTheme : BBThemeStyleNativeGlass;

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

- (void)toggleDisplayID:(CGDirectDisplayID)displayID {
    if (displayID == 0) return;
    _batching = YES;
    NSNumber *key = @(displayID);
    if (_useAllDisplays) {
        _useAllDisplays = NO;
        _selectedDisplayIDs = @[key];
        [_defaults setBool:NO forKey:kKeyUseAllDisplays];
        [_defaults setObject:_selectedDisplayIDs forKey:kKeySelectedDisplays];
    } else {
        NSMutableArray<NSNumber *> *ids = [_selectedDisplayIDs mutableCopy];
        if ([ids containsObject:key]) {
            [ids removeObject:key];
        } else {
            [ids addObject:key];
        }
        if (ids.count == 0) {
            _useAllDisplays = YES;
            _selectedDisplayIDs = @[];
            [_defaults setBool:YES forKey:kKeyUseAllDisplays];
            [_defaults setObject:_selectedDisplayIDs forKey:kKeySelectedDisplays];
        } else {
            _selectedDisplayIDs = [ids copy];
            [_defaults setObject:_selectedDisplayIDs forKey:kKeySelectedDisplays];
        }
    }
    _batching = NO;
    [self notifyChanged];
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

- (NSSize)customSizeForMode:(BBDisplayMode)mode {
    return (mode == BBDisplayModeGrid) ? _gridCustomSize : _listCustomSize;
}

- (void)setCustomSize:(NSSize)size forMode:(BBDisplayMode)mode {
    NSSize clamped = [BBSettingsStore clampSize:size forMode:mode];
    _batching = YES;
    if (mode == BBDisplayModeGrid) {
        _gridCustomSize = clamped;
        _gridSizePreset = BBWindowSizePresetCustom;
        [_defaults setDouble:clamped.width forKey:kKeyGridCustomW];
        [_defaults setDouble:clamped.height forKey:kKeyGridCustomH];
        [_defaults setInteger:BBWindowSizePresetCustom forKey:kKeyGridSizePreset];
    } else {
        _listCustomSize = clamped;
        _listSizePreset = BBWindowSizePresetCustom;
        [_defaults setDouble:clamped.width forKey:kKeyListCustomW];
        [_defaults setDouble:clamped.height forKey:kKeyListCustomH];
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

- (NSInteger)hoverOpenDelayMs { return _hoverOpenDelayMs; }
- (void)setHoverOpenDelayMs:(NSInteger)ms {
    _hoverOpenDelayMs = clampInt(ms, 0, 1000);
    [_defaults setInteger:_hoverOpenDelayMs forKey:kKeyHoverOpenDelay];
    [self notifyChanged];
}

- (NSInteger)expandDurationMs { return _expandDurationMs; }
- (void)setExpandDurationMs:(NSInteger)ms {
    _expandDurationMs = clampInt(ms, 0, 600);
    [_defaults setInteger:_expandDurationMs forKey:kKeyExpandDuration];
    [self notifyChanged];
}

- (NSInteger)hoverCloseDelayMs { return _hoverCloseDelayMs; }
- (void)setHoverCloseDelayMs:(NSInteger)ms {
    _hoverCloseDelayMs = clampInt(ms, 0, 1000);
    [_defaults setInteger:_hoverCloseDelayMs forKey:kKeyHoverCloseDelay];
    [self notifyChanged];
}

- (NSInteger)collapseDurationMs { return _collapseDurationMs; }
- (void)setCollapseDurationMs:(NSInteger)ms {
    _collapseDurationMs = clampInt(ms, 0, 600);
    [_defaults setInteger:_collapseDurationMs forKey:kKeyCollapseDuration];
    [self notifyChanged];
}

- (BBTimingPreset)currentTimingPreset {
    if (_hoverOpenDelayMs == 0 && _expandDurationMs == 80 && _hoverCloseDelayMs == 180 && _collapseDurationMs == 80) return BBTimingPresetFast;
    if (_hoverOpenDelayMs == 60 && _expandDurationMs == 140 && _hoverCloseDelayMs == 280 && _collapseDurationMs == 140) return BBTimingPresetStandard;
    if (_hoverOpenDelayMs == 160 && _expandDurationMs == 240 && _hoverCloseDelayMs == 420 && _collapseDurationMs == 220) return BBTimingPresetSmooth;
    return BBTimingPresetCustom;
}

- (void)applyTimingPreset:(BBTimingPreset)preset {
    switch (preset) {
        case BBTimingPresetFast:
            [self setTimingsOpenDelay:0 expandDuration:80 closeDelay:180 collapseDuration:80];
            break;
        case BBTimingPresetStandard:
            [self setTimingsOpenDelay:60 expandDuration:140 closeDelay:280 collapseDuration:140];
            break;
        case BBTimingPresetSmooth:
            [self setTimingsOpenDelay:160 expandDuration:240 closeDelay:420 collapseDuration:220];
            break;
        case BBTimingPresetCustom:
            break;
    }
}

- (void)setTimingsOpenDelay:(NSInteger)openDelayMs
             expandDuration:(NSInteger)expandDurationMs
                 closeDelay:(NSInteger)closeDelayMs
           collapseDuration:(NSInteger)collapseDurationMs {
    _batching = YES;
    _hoverOpenDelayMs = clampInt(openDelayMs, 0, 1000);
    _expandDurationMs = clampInt(expandDurationMs, 0, 600);
    _hoverCloseDelayMs = clampInt(closeDelayMs, 0, 1000);
    _collapseDurationMs = clampInt(collapseDurationMs, 0, 600);
    [_defaults setInteger:_hoverOpenDelayMs forKey:kKeyHoverOpenDelay];
    [_defaults setInteger:_expandDurationMs forKey:kKeyExpandDuration];
    [_defaults setInteger:_hoverCloseDelayMs forKey:kKeyHoverCloseDelay];
    [_defaults setInteger:_collapseDurationMs forKey:kKeyCollapseDuration];
    _batching = NO;
    [self notifyChanged];
}

#pragma mark - Font Size

- (CGFloat)fontSize { return _fontSize; }

- (void)setFontSize:(CGFloat)fontSize {
    _fontSize = round(clampFloat(fontSize, 10.0, 22.0) * 2.0) / 2.0;
    [_defaults setDouble:_fontSize forKey:kKeyFontSize];
    [self notifyChanged];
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
    NSSize current = ([store sizePresetForMode:mode] == BBWindowSizePresetCustom)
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

    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 276, 124)];
    NSTextField *openDelay = makeDialogRow(box, 96, BBStr(@"悬停触发延迟：", @"Hover Delay:"), [NSString stringWithFormat:@"%ld", (long)store.hoverOpenDelayMs], @"ms", @"0–1000");
    NSTextField *expandDur = makeDialogRow(box, 66, BBStr(@"展开动画时长：", @"Expand Duration:"), [NSString stringWithFormat:@"%ld", (long)store.expandDurationMs], @"ms", @"0–600");
    NSTextField *closeDelay = makeDialogRow(box, 36, BBStr(@"移出收起延迟：", @"Hide Delay:"), [NSString stringWithFormat:@"%ld", (long)store.hoverCloseDelayMs], @"ms", @"0–1000");
    NSTextField *collapseDur = makeDialogRow(box, 6, BBStr(@"收起动画时长：", @"Collapse Duration:"), [NSString stringWithFormat:@"%ld", (long)store.collapseDurationMs], @"ms", @"0–600");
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

+ (void)promptCustomFontSizeWithStore:(BBSettingsStore *)store {
    NSAlert *alert = [NSAlert new];
    alert.alertStyle = NSAlertStyleInformational;
    alert.messageText = BBStr(@"自定义文字大小", @"Custom Font Size");
    alert.informativeText = BBStr(@"输入主标题字号（10–22 pt），副标题和卡片高度会自动等比适配。",
                                  @"Enter primary font size (10–22 pt). Subtitles and card height scale automatically.");
    [alert addButtonWithTitle:BBStr(@"应用", @"Apply")];
    [alert addButtonWithTitle:BBStr(@"取消", @"Cancel")];

    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 276, 32)];
    NSString *fontText = (fabs(store.fontSize - round(store.fontSize)) < 0.01)
        ? [NSString stringWithFormat:@"%.0f", store.fontSize]
        : [NSString stringWithFormat:@"%.1f", store.fontSize];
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
    store.fontSize = val;
}

@end
