#import "AppStore.h"
#import "ChromeWindows.h"
#import "NotchReveal.h"
#import "SettingsStore.h"
#import <assert.h>
#import <math.h>

static void testNotchGeometry(void) {
    // Offset monitor with explicit trigger depth (32 pt).
    NSRect hot = BBHoverTriggerRect(NSMakeRect(-1440, 100, 1440, 900), 220, 32);
    assert(!NSMouseInRect(NSMakePoint(-720, 967), hot, NO));
    assert(NSMouseInRect(NSMakePoint(-720, 969), hot, NO));
    assert(NSMouseInRect(NSMakePoint(-720, 1000), hot, NO));
    assert(!NSMouseInRect(NSMakePoint(-720, 1001), hot, NO));
    assert(!NSMouseInRect(NSMakePoint(-600, 999), hot, NO));
    assert(NSHeight(BBHoverTriggerRect(NSMakeRect(0, 0, 800, 600), 220, 16)) == 16);
    assert(NSHeight(BBHoverTriggerRect(NSMakeRect(0, 0, 800, 600), 220, 1)) == 4);

    // 2-axis reveal: stays anchored to top-center; horizontal leads expand, vertical leads collapse.
    NSSize full = NSMakeSize(480, 408), compact = NSMakeSize(160, 32);
    CGFloat px = 0, py = 0, ca = 0, sa = 0;
    BBNotchRevealEvaluate(0.0, YES, &px, &py, &ca, &sa);
    assert(fabs(px) < 1e-6 && fabs(py) < 1e-6 && fabs(ca) < 1e-6 && fabs(sa) < 1e-6);
    BBNotchRevealEvaluate(0.25, YES, &px, &py, &ca, &sa);
    assert(px > py + 0.15); // Horizontal unfurl visibly leads vertical drop
    BBNotchRevealEvaluate(1.0, YES, &px, &py, &ca, &sa);
    assert(fabs(px - 1.0) < 1e-6 && fabs(py - 1.0) < 1e-6 && fabs(ca - 1.0) < 1e-6 && fabs(sa - 1.0) < 1e-6);

    BBNotchRevealEvaluate(0.35, NO, &px, &py, &ca, &sa);
    assert(py < px - 0.10); // Height tucks up before width pulls back to notch
    BBNotchRevealEvaluate(1.0, NO, &px, &py, &ca, &sa);
    assert(fabs(px) < 1e-6 && fabs(py) < 1e-6 && fabs(ca) < 1e-6 && fabs(sa) < 1e-6);

    for (int step = 0; step <= 100; step++) {
        CGFloat p = step / 100.0;
        NSRect clip = BBRevealRectAxes(full, compact, p, p);
        assert(fabs(NSMaxY(clip) - 408) < 1e-6 && fabs(NSMidX(clip) - 240) < 1e-6);
        assert(fabs(NSWidth(clip) - (160 + 320 * p)) < 1e-6);
        assert(fabs(NSHeight(clip) - (32 + 376 * p)) < 1e-6);
    }
}

static void testTitleParsing(void) {
    NSString *page = nil, *profile = nil;
    BBParseTitle(@"A - Google Chrome - B - Google Chrome - Work", &page, &profile);
    assert([page isEqualToString:@"A - Google Chrome - B"] && [profile isEqualToString:@"Work"]);
    BBParseTitle(@"GitHub - Google Chrome", &page, &profile);
    assert(!profile && [page isEqualToString:@"GitHub"]);
    BBParseTitle(nil, &page, &profile);
    assert(!profile && page.length == 0);
    assert(!BBSelect(nil));

    BBCard *c1 = [BBCard new]; c1.isChrome = YES; c1.windowID = 101; c1.entryIdentifier = @"bid:com.google.Chrome";
    BBCard *c2 = [BBCard new]; c2.isChrome = YES; c2.windowID = 101; c2.entryIdentifier = @"bid:com.google.Chrome";
    BBCard *c3 = [BBCard new]; c3.isChrome = YES; c3.windowID = 202; c3.entryIdentifier = @"bid:com.google.Chrome";
    BBCard *a1 = [BBCard new]; a1.isChrome = NO; a1.entryIdentifier = @"bid:com.stablyai.orca";
    BBCard *a2 = [BBCard new]; a2.isChrome = NO; a2.entryIdentifier = @"bid:com.stablyai.orca";
    assert([c1 representsSameTargetAsCard:c2]);
    assert(![c1 representsSameTargetAsCard:c3]);
    assert([a1 representsSameTargetAsCard:a2]);
    assert(![c1 representsSameTargetAsCard:a1]);

    BBCard *chromeApp = [BBCard new]; chromeApp.isChrome = YES; chromeApp.entryIdentifier = c1.entryIdentifier;
    assert(![c1 representsSameTargetAsCard:chromeApp]); // An app card isn't a specific Chrome window.
    assert([chromeApp representsSameTargetAsCard:chromeApp]);
    a2.window = [NSObject new];
    assert([a1 representsSameTargetAsCard:a2]); // Same app before and after its first window arrives.
    assert(![a1 isVisuallyEqualToCard:a2]);    // But the preview and close controls must update.
}

static void testAppStorePersistence(void) {
    NSString *suite = [NSString stringWithFormat:@"local.barbar.test.%@", NSUUID.UUID.UUIDString];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:suite];
    [defaults removePersistentDomainForName:suite];

    BBAppStore *store1 = [[BBAppStore alloc] initWithUserDefaults:defaults];
    assert(store1.entries.count == 1);
    assert(store1.entries.firstObject.isChrome);

    BBAppEntry *orca = [BBAppEntry new];
    orca.identifier = @"bid:com.stablyai.orca";
    orca.bundleIdentifier = @"com.stablyai.orca";
    orca.displayName = @"Orca";
    [store1 addEntry:orca];

    BBAppEntry *goodstash = [BBAppEntry new];
    goodstash.identifier = @"url:/tmp/GoodStash.app";
    goodstash.bundlePath = @"/tmp/GoodStash.app";
    goodstash.displayName = @"GoodStash";
    [store1 addEntry:goodstash];

    BBAppEntry *orcaUpdated = [BBAppEntry new];
    orcaUpdated.identifier = @"bid:com.stablyai.orca";
    orcaUpdated.bundleIdentifier = @"com.stablyai.orca";
    orcaUpdated.displayName = @"Orca Dev";
    [store1 addEntry:orcaUpdated];

    BBAppStore *store2 = [[BBAppStore alloc] initWithUserDefaults:defaults];
    assert(store2.entries.count == 3);
    assert(store2.entries[0].isChrome);
    assert([store2.entries[1].identifier isEqualToString:@"bid:com.stablyai.orca"]);
    assert([store2.entries[1].displayName isEqualToString:@"Orca Dev"]);
    assert([store2.entries[2].identifier isEqualToString:@"url:/tmp/GoodStash.app"]);

    // Drag-to-reorder persistence: move GoodStash before Chrome -> [GoodStash, Chrome, Orca]
    assert([store2 moveIdentifier:@"url:/tmp/GoodStash.app" relativeToIdentifier:@"bid:com.google.Chrome" after:NO]);
    assert(![store2 moveIdentifier:@"url:/tmp/GoodStash.app" relativeToIdentifier:@"url:/tmp/GoodStash.app" after:NO]);
    assert(![store2 moveIdentifier:@"bid:missing" relativeToIdentifier:@"bid:com.google.Chrome" after:YES]);
    BBAppStore *storeReordered = [[BBAppStore alloc] initWithUserDefaults:defaults];
    assert([storeReordered.entries[0].identifier isEqualToString:@"url:/tmp/GoodStash.app"]);
    assert([storeReordered.entries[1].identifier isEqualToString:@"bid:com.google.Chrome"]);
    assert([storeReordered.entries[2].identifier isEqualToString:@"bid:com.stablyai.orca"]);

    // Move GoodStash after Orca -> [Chrome, Orca, GoodStash]
    assert([storeReordered moveIdentifier:@"url:/tmp/GoodStash.app" relativeToIdentifier:@"bid:com.stablyai.orca" after:YES]);
    assert(![storeReordered moveIdentifier:@"url:/tmp/GoodStash.app" relativeToIdentifier:@"bid:com.stablyai.orca" after:YES]);
    assert([storeReordered.entries[0].identifier isEqualToString:@"bid:com.google.Chrome"]);
    assert([storeReordered.entries[1].identifier isEqualToString:@"bid:com.stablyai.orca"]);
    assert([storeReordered.entries[2].identifier isEqualToString:@"url:/tmp/GoodStash.app"]);

    // Chrome window reordering helper
    NSString *w1 = @"win-1", *w2 = @"win-2", *w3 = @"win-3";
    assert(BBReorderChromeWindow(w3, w1, NO));
    assert(BBReorderChromeWindow(w1, w2, YES));
    assert(!BBReorderChromeWindow(w1, w1, NO));
    assert(!BBReorderChromeWindow(nil, w2, NO));

    assert(![store2 toggleEntry:store2.entries[1]]);
    [store2 removeIdentifier:@"bid:com.stablyai.orca"];
    [store2 removeIdentifier:@"url:/tmp/GoodStash.app"];
    assert(store2.entries.count == 0);

    BBAppStore *store3 = [[BBAppStore alloc] initWithUserDefaults:defaults];
    assert(store3.entries.count == 0);

    assert([store3 toggleEntry:orca]);
    assert([store3 containsIdentifier:@"bid:com.stablyai.orca"]);

    [defaults removePersistentDomainForName:suite];
}

static void testSettingsStore(void) {
    NSString *suite = [NSString stringWithFormat:@"local.barbar.settings.%@", NSUUID.UUID.UUIDString];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:suite];
    [defaults removePersistentDomainForName:suite];

    BBSettingsStore *s1 = [[BBSettingsStore alloc] initWithUserDefaults:defaults];
    assert(s1.displayMode == BBDisplayModeList);
    assert(s1.useAllDisplays == YES);
    assert([s1 sizePresetForMode:BBDisplayModeList] == BBWindowSizePresetMedium);
    assert([s1 sizePresetForMode:BBDisplayModeGrid] == BBWindowSizePresetMedium);
    assert(s1.currentTimingPreset == BBTimingPresetStandard);
    assert(s1.animationEnabled == YES);
    assert(s1.triggerZonePreset == BBTriggerZonePresetFull);
    assert(fabs(s1.fontSize - 13.0) < 0.01);

    // Mutually exclusive display selection: All -> [101] -> [202] -> All
    [s1 selectSingleDisplayID:101];
    assert(!s1.useAllDisplays);
    assert([s1 isDisplayIDSelected:101] && ![s1 isDisplayIDSelected:202]);
    [s1 selectSingleDisplayID:202];
    assert(![s1 isDisplayIDSelected:101] && [s1 isDisplayIDSelected:202]);
    [s1 selectAllDisplays];
    assert(s1.useAllDisplays && ![s1 isDisplayIDSelected:101] && ![s1 isDisplayIDSelected:202]);

    // Independent list & grid custom sizes with clamping
    [s1 setCustomSize:NSMakeSize(500, 480) forMode:BBDisplayModeList];
    [s1 setCustomSize:NSMakeSize(9999, 100) forMode:BBDisplayModeGrid];
    assert([s1 sizePresetForMode:BBDisplayModeList] == BBWindowSizePresetCustom);
    assert([s1 customSizeForMode:BBDisplayModeList].width == 500);
    assert([s1 customSizeForMode:BBDisplayModeGrid].width == 1400);
    assert([s1 customSizeForMode:BBDisplayModeGrid].height == 220);

    // Timings & font size persistence
    [s1 setTimingsOpenDelay:30 expandDuration:100 closeDelay:250 collapseDuration:120];
    s1.displayMode = BBDisplayModeGrid;
    s1.fontSize = 16.5;

    // Appearance, Theme & Panel Style defaults and persistence
    assert(s1.appearanceMode == BBAppearanceModeSystem);
    assert(s1.themeStyle == BBThemeStyleNativeGlass);
    assert(s1.panelStyle == BBPanelStyleFloating);
    s1.appearanceMode = BBAppearanceModeLight;
    s1.themeStyle = BBThemeStyleWarmPaper;
    s1.panelStyle = BBPanelStyleNotch;

    // Language setting defaults and persistence
    assert(s1.language == BBLanguageSystem);
    s1.language = BBLanguageEnglish;

    BBSettingsStore *s2 = [[BBSettingsStore alloc] initWithUserDefaults:defaults];
    assert(s2.language == BBLanguageEnglish);
    assert(!s2.isChinese);
    s2.language = BBLanguageZhHans;
    assert(s2.isChinese);
    assert(s2.displayMode == BBDisplayModeGrid);
    assert(s2.hoverOpenDelayMs == 30 && s2.expandDurationMs == 100 && s2.hoverCloseDelayMs == 250 && s2.collapseDurationMs == 120);
    assert(s2.currentTimingPreset == BBTimingPresetCustom);
    assert(fabs(s2.fontSize - 16.5) < 0.01);
    assert(fabs(s2.subtitleFontSize - 14.5) < 0.01);
    assert(s2.appearanceMode == BBAppearanceModeLight);
    assert(s2.themeStyle == BBThemeStyleWarmPaper);
    assert(s2.panelStyle == BBPanelStyleNotch);
    assert(!s2.resolvedIsDark);
    BBThemePalette *pLight = [s2 resolvedPalette];
    assert(!pLight.isDark && pLight.panelTint != nil && pLight.primaryText != nil && pLight.activeBadgeBackground != nil);

    for (NSInteger st = BBThemeStyleNativeGlass; st <= BBThemeStyleWarmPaper; st++) {
        BBThemePalette *pl = [BBThemePalette paletteForStyle:(BBThemeStyle)st dark:NO];
        BBThemePalette *pd = [BBThemePalette paletteForStyle:(BBThemeStyle)st dark:YES];
        if (st == BBThemeStyleNotchInk) {
            // Notch Ink stays pure physical black (#000000) in both Light and Dark system modes.
            assert(pl.isDark && pd.isDark);
            assert(pl.panelTint.alphaComponent >= 0.99 && pl.panelTint.redComponent < 0.01 &&
                   pl.panelTint.greenComponent < 0.01 && pl.panelTint.blueComponent < 0.01);
        } else {
            assert(!pl.isDark && pd.isDark);
        }
        assert(pl.panelTint && pd.panelTint && pl.cardBackground && pd.cardBackground);
        assert(pl.cardHoverBackground && pd.cardHoverBackground && pl.cardHoverBorder && pd.cardHoverBorder);
        assert(pl.pinBackground && pd.pinBackground && pl.pinBorder && pd.pinBorder && pl.pinTint && pd.pinTint);
    }

    // Dimension text parser
    CGFloat v = 0;
    assert([BBSettingsStore parseDimensionText:@" 760pt " outValue:&v] && fabs(v - 760.0) < 0.01);
    assert([BBSettingsStore parseDimensionText:@"120ms" outValue:&v] && fabs(v - 120.0) < 0.01);
    assert(![BBSettingsStore parseDimensionText:@"abc" outValue:&v]);

    assert(s2.hideGitHubStarPrompt == NO);
    s2.hideGitHubStarPrompt = YES;
    s2.animationEnabled = NO;
    [s2 setCustomTriggerWidth:320 height:26];
    [s2 setCustomFontSize:14.5];

    // Switch away to system presets -> custom values must NEVER be lost!
    [s2 applyTimingPreset:BBTimingPresetStandard];
    assert(s2.currentTimingPreset == BBTimingPresetStandard);
    assert(s2.expandDurationMs == 280 && s2.collapseDurationMs == 200);
    assert(s2.hasCustomTimings && s2.customHoverOpenDelayMs == 30 && s2.customExpandDurationMs == 100);
    [s2 setSizePreset:BBWindowSizePresetMedium forMode:BBDisplayModeList];
    s2.triggerZonePreset = BBTriggerZonePresetFull;
    s2.fontSize = 13.0;

    // Reload from NSUserDefaults and switch back to Custom -> exact saved custom values restored!
    BBSettingsStore *s3 = [[BBSettingsStore alloc] initWithUserDefaults:defaults];
    assert(s3.hideGitHubStarPrompt == YES);
    assert(s3.animationEnabled == NO);
    assert(s3.currentTimingPreset == BBTimingPresetStandard);
    assert(s3.hasCustomTimings);
    [s3 applyTimingPreset:BBTimingPresetCustom];
    assert(s3.hoverOpenDelayMs == 30 && s3.expandDurationMs == 100 && s3.hoverCloseDelayMs == 250 && s3.collapseDurationMs == 120);

    assert([s3 hasCustomSizeForMode:BBDisplayModeList]);
    [s3 setSizePreset:BBWindowSizePresetCustom forMode:BBDisplayModeList];
    assert(fabs([s3 customSizeForMode:BBDisplayModeList].width - 500.0) < 0.01);

    assert(s3.hasCustomTriggerZone);
    s3.triggerZonePreset = BBTriggerZonePresetCustom;
    assert(fabs(s3.customTriggerWidth - 320.0) < 0.01);
    assert(fabs(s3.customTriggerHeight - 26.0) < 0.01);

    assert(s3.hasCustomFontSize && fabs(s3.customFontSize - 14.5) < 0.01);
    [s3 applySavedCustomFontSize];
    assert(fabs(s3.fontSize - 14.5) < 0.01);

    [defaults removePersistentDomainForName:suite];
}

int main(void) {
    @autoreleasepool {
        testNotchGeometry();
        testTitleParsing();
        testAppStorePersistence();
        testSettingsStore();
        NSLog(@"BarBar unit tests passed.");
        return 0;
    }
}
