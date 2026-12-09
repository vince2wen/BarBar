#import "AppStore.h"
#import "ChromeWindows.h"
#import "SettingsStore.h"
#import <assert.h>
#import <math.h>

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

    assert(![store2 toggleEntry:store2.entries[0]]);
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
    assert(fabs(s1.fontSize - 13.0) < 0.01);

    // Multi-display toggle: All -> [101] -> [101, 202] -> [202] -> back to All
    [s1 toggleDisplayID:101];
    assert(!s1.useAllDisplays);
    assert([s1 isDisplayIDSelected:101] && ![s1 isDisplayIDSelected:202]);
    [s1 toggleDisplayID:202];
    assert([s1 isDisplayIDSelected:101] && [s1 isDisplayIDSelected:202]);
    [s1 toggleDisplayID:101];
    assert(![s1 isDisplayIDSelected:101] && [s1 isDisplayIDSelected:202]);
    [s1 toggleDisplayID:202];
    assert(s1.useAllDisplays);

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

    // Appearance & Theme defaults and persistence
    assert(s1.appearanceMode == BBAppearanceModeSystem);
    assert(s1.themeStyle == BBThemeStyleNativeGlass);
    s1.appearanceMode = BBAppearanceModeLight;
    s1.themeStyle = BBThemeStyleWarmPaper;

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
    assert(!s2.resolvedIsDark);
    BBThemePalette *pLight = [s2 resolvedPalette];
    assert(!pLight.isDark && pLight.panelTint != nil && pLight.primaryText != nil && pLight.activeBadgeBackground != nil);

    for (NSInteger st = BBThemeStyleNativeGlass; st <= BBThemeStyleWarmPaper; st++) {
        BBThemePalette *pl = [BBThemePalette paletteForStyle:(BBThemeStyle)st dark:NO];
        BBThemePalette *pd = [BBThemePalette paletteForStyle:(BBThemeStyle)st dark:YES];
        assert(!pl.isDark && pd.isDark);
        assert(pl.panelTint && pd.panelTint && pl.cardBackground && pd.cardBackground);
    }

    // Dimension text parser
    CGFloat v = 0;
    assert([BBSettingsStore parseDimensionText:@" 760pt " outValue:&v] && fabs(v - 760.0) < 0.01);
    assert([BBSettingsStore parseDimensionText:@"120ms" outValue:&v] && fabs(v - 120.0) < 0.01);
    assert(![BBSettingsStore parseDimensionText:@"abc" outValue:&v]);

    assert(s2.hideGitHubStarPrompt == NO);
    s2.hideGitHubStarPrompt = YES;
    BBSettingsStore *s3 = [[BBSettingsStore alloc] initWithUserDefaults:defaults];
    assert(s3.hideGitHubStarPrompt == YES);

    [defaults removePersistentDomainForName:suite];
}

int main(void) {
    @autoreleasepool {
        testTitleParsing();
        testAppStorePersistence();
        testSettingsStore();
        NSLog(@"BarBar unit tests passed.");
        return 0;
    }
}
