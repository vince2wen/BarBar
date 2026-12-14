#import "ChromeWindows.h"
#import "SettingsStore.h"

extern AXError _AXUIElementGetWindow(AXUIElementRef element, CGWindowID *windowID) __attribute__((weak_import));

static CGWindowID windowIDForElement(id element) {
    if (!element || !_AXUIElementGetWindow) return 0;
    CGWindowID wid = 0;
    if (_AXUIElementGetWindow((__bridge AXUIElementRef)element, &wid) == kAXErrorSuccess) {
        return wid;
    }
    return 0;
}

@interface BBProfileCacheEntry : NSObject
@property(nonatomic, strong) id window;
@property(nonatomic, copy) NSString *candidate;
@property(nonatomic, assign) BOOL confirmed;
@end

@implementation BBProfileCacheEntry
@end

@implementation BBCard

- (BOOL)isVisuallyEqualToCard:(BBCard *)other {
    if (!other) return NO;
    if (self.isChrome != other.isChrome) return NO;
    if (self.isActive != other.isActive) return NO;
    if (self.isMinimized != other.isMinimized) return NO;
    if (![self.entryIdentifier isEqualToString:other.entryIdentifier]) return NO;
    if (![(self.profile ?: @"") isEqualToString:(other.profile ?: @"")]) return NO;
    if (![(self.caption ?: @"") isEqualToString:(other.caption ?: @"")]) return NO;
    if (self.app.processIdentifier != other.app.processIdentifier) return NO;
    if (self.window != other.window && ![self.window isEqual:other.window]) return NO;
    return YES;
}

- (BOOL)representsSameTargetAsCard:(BBCard *)other {
    if (!other || self.isChrome != other.isChrome || ![self.entryIdentifier isEqualToString:other.entryIdentifier]) return NO;
    if (self.isChrome) {
        if (!self.window && !other.window) return self.windowID == other.windowID;
        if (self.windowID && other.windowID) return self.windowID == other.windowID;
        return self.window == other.window || [self.window isEqual:other.window];
    }
    return YES;
}

@end

static NSObject *stateLock(void) {
    static NSObject *lock = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ lock = [NSObject new]; });
    return lock;
}

static NSMutableArray<BBProfileCacheEntry *> *profileCache(void) {
    static NSMutableArray<BBProfileCacheEntry *> *cache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ cache = [NSMutableArray array]; });
    return cache;
}

static NSMutableArray *chromeWindowOrder(void) {
    static NSMutableArray *order = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ order = [NSMutableArray array]; });
    return order;
}

static NSMutableDictionary<NSNumber *, id> *lastWindowByPID(void) {
    static NSMutableDictionary<NSNumber *, id> *map = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ map = [NSMutableDictionary dictionary]; });
    return map;
}

static id attrWithError(id element, CFStringRef name, AXError *outErr) {
    CFTypeRef value = NULL;
    if (!element) {
        if (outErr) *outErr = kAXErrorInvalidUIElement;
        return nil;
    }
    AXError err = AXUIElementCopyAttributeValue((__bridge AXUIElementRef)element, name, &value);
    if (outErr) *outErr = err;
    if (err != kAXErrorSuccess) return nil;
    return CFBridgingRelease(value);
}

static id attr(id element, CFStringRef name) {
    return attrWithError(element, name, NULL);
}

void BBParseTitle(NSString *title, NSString **caption, NSString **candidate) {
    title = title ?: @"";
    NSString *brand = @" - Google Chrome";
    NSRange split = [title rangeOfString:[brand stringByAppendingString:@" - "] options:NSBackwardsSearch];
    *candidate = split.location == NSNotFound ? nil : [title substringFromIndex:NSMaxRange(split)];
    if (split.location != NSNotFound) *caption = [title substringToIndex:split.location];
    else if ([title hasSuffix:brand]) *caption = [title substringToIndex:title.length - brand.length];
    else *caption = title;
}

// Only walk native groups/toolbars, never the page or its text fields.
static BOOL toolbarConfirms(id node, NSString *name, BOOL inBar, int depth, int *budget) {
    if (!name.length || depth > 15 || --*budget < 0) return NO;
    NSString *role = attr(node, kAXRoleAttribute);
    if ([role isEqual:@"AXButton"] && inBar) {
        NSString *title = attr(node, kAXTitleAttribute), *desc = attr(node, kAXDescriptionAttribute);
        return [title containsString:name] && [desc containsString:name];
    }
    if ([role isEqual:@"AXToolbar"]) {
        if ([attr(node, kAXTitleAttribute) length] || [attr(node, kAXDescriptionAttribute) length]) return NO;
        inBar = YES;
    } else if (![role isEqual:@"AXWindow"] && ![role isEqual:@"AXGroup"]) {
        return NO;
    }
    for (id child in attr(node, kAXChildrenAttribute)) {
        if (toolbarConfirms(child, name, inBar, depth + 1, budget)) return YES;
    }
    return NO;
}

static BOOL cachedToolbarConfirms(id window, NSString *candidate) {
    if (!candidate.length) return NO;
    @synchronized (stateLock()) {
        for (BBProfileCacheEntry *c in profileCache()) {
            if ([c.window isEqual:window] && [c.candidate isEqualToString:candidate]) {
                return c.confirmed;
            }
        }
    }
    int budget = 350;
    BOOL confirmed = toolbarConfirms(window, candidate, NO, 0, &budget);
    @synchronized (stateLock()) {
        NSMutableArray<BBProfileCacheEntry *> *cache = profileCache();
        for (BBProfileCacheEntry *c in cache) {
            if ([c.window isEqual:window]) {
                c.candidate = candidate;
                c.confirmed = confirmed;
                return confirmed;
            }
        }
        BBProfileCacheEntry *entry = [BBProfileCacheEntry new];
        entry.window = window;
        entry.candidate = candidate;
        entry.confirmed = confirmed;
        [cache addObject:entry];
    }
    return confirmed;
}

static void pruneChromeCaches(NSArray *liveWindows) {
    @synchronized (stateLock()) {
        NSMutableArray<BBProfileCacheEntry *> *cache = profileCache();
        for (NSInteger i = (NSInteger)cache.count - 1; i >= 0; i--) {
            if (![liveWindows containsObject:cache[i].window]) {
                [cache removeObjectAtIndex:(NSUInteger)i];
            }
        }
        NSMutableArray *order = chromeWindowOrder();
        for (NSInteger i = (NSInteger)order.count - 1; i >= 0; i--) {
            if (![liveWindows containsObject:order[i]]) {
                [order removeObjectAtIndex:(NSUInteger)i];
            }
        }
        for (id w in liveWindows) {
            if (![order containsObject:w]) {
                [order addObject:w];
            }
        }
    }
}

BOOL BBReorderChromeWindow(id sourceWindow, id targetWindow, BOOL after) {
    if (!sourceWindow || !targetWindow) return NO;
    if (sourceWindow == targetWindow || [sourceWindow isEqual:targetWindow]) return NO;
    @synchronized (stateLock()) {
        NSMutableArray *order = chromeWindowOrder();
        BOOL addedTarget = ![order containsObject:targetWindow];
        if (addedTarget) [order addObject:targetWindow];
        BOOL addedSource = ![order containsObject:sourceWindow];
        if (addedSource) [order addObject:sourceWindow];
        NSUInteger srcIdx = [order indexOfObject:sourceWindow];
        if (srcIdx == NSNotFound) return NO;
        id moving = order[srcIdx];
        [order removeObjectAtIndex:srcIdx];
        NSUInteger dstIdx = [order indexOfObject:targetWindow];
        if (dstIdx == NSNotFound) {
            [order insertObject:moving atIndex:MIN(srcIdx, order.count)];
            return NO;
        }
        NSUInteger insertIdx = after ? (dstIdx + 1) : dstIdx;
        if (insertIdx > order.count) insertIdx = order.count;
        [order insertObject:moving atIndex:insertIdx];
        return (insertIdx != srcIdx) || addedSource || addedTarget;
    }
}

static id windowAttribute(id w, CFStringRef name, BOOL *readFailed) {
    AXError err;
    id value = attrWithError(w, name, &err);
    if (err != kAXErrorSuccess && err != kAXErrorAttributeUnsupported && err != kAXErrorNoValue) *readFailed = YES;
    return value;
}

static BOOL isUsableFallbackWindow(id w, BOOL *readFailed) {
    NSString *role = windowAttribute(w, kAXRoleAttribute, readFailed);
    if (![role isEqualToString:@"AXWindow"]) return NO;
    NSString *subrole = windowAttribute(w, kAXSubroleAttribute, readFailed);
    if ([subrole isEqualToString:@"AXFloatingWindow"] ||
        [subrole isEqualToString:@"AXSystemFloatingWindow"] ||
        [subrole isEqualToString:@"AXHelpTag"] ||
        [subrole isEqualToString:@"AXUnknown"]) {
        return NO;
    }
    if ([windowAttribute(w, kAXMinimizedAttribute, readFailed) boolValue]) return YES;
    id sizeVal = windowAttribute(w, kAXSizeAttribute, readFailed);
    if (sizeVal && CFGetTypeID((__bridge CFTypeRef)sizeVal) == AXValueGetTypeID()) {
        CGSize size = CGSizeZero;
        if (AXValueGetValue((__bridge AXValueRef)sizeVal, kAXValueTypeCGSize, &size)) {
            return size.width >= 100 && size.height >= 100;
        }
    }
    return NO;
}

static NSArray *filterValidWindows(NSArray *windows, BOOL chromeOnly) {
    if (!windows) return nil;
    BOOL readFailed = NO;
    NSMutableArray *standard = [NSMutableArray array];
    for (id w in windows) {
        if ([windowAttribute(w, kAXSubroleAttribute, &readFailed) isEqual:@"AXStandardWindow"]) {
            [standard addObject:w];
        }
    }
    if (standard.count) return standard;
    if (chromeOnly) return readFailed ? nil : standard;

    NSMutableArray *fallback = [NSMutableArray array];
    for (id w in windows) {
        if (isUsableFallbackWindow(w, &readFailed)) {
            [fallback addObject:w];
        }
    }
    // An AX timeout while classifying the last candidate isn't proof it's gone.
    return !fallback.count && readFailed ? nil : fallback;
}

void BBRecordActiveApplication(NSRunningApplication *app) {
    if (!app || app.terminated || !AXIsProcessTrusted()) return;
    if (app.activationPolicy != NSApplicationActivationPolicyRegular) return;
    pid_t pid = app.processIdentifier;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        @autoreleasepool {
            id axApp = CFBridgingRelease(AXUIElementCreateApplication(pid));
            AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)axApp, 0.25);
            id focused = attr(axApp, kAXFocusedWindowAttribute) ?: attr(axApp, kAXMainWindowAttribute);
            if (!focused) return;
            @synchronized (stateLock()) {
                NSMutableDictionary<NSNumber *, id> *map = lastWindowByPID();
                if (map.count >= 64 && !map[@(pid)]) {
                    [map removeAllObjects];
                }
                map[@(pid)] = focused;
            }
        }
    });
}

void BBRemoveTerminatedPID(pid_t pid) {
    if (pid <= 0) return;
    @synchronized (stateLock()) {
        [lastWindowByPID() removeObjectForKey:@(pid)];
    }
}

static void pruneDeadPIDs(NSArray<NSRunningApplication *> *runningApps) {
    @synchronized (stateLock()) {
        NSMutableDictionary<NSNumber *, id> *map = lastWindowByPID();
        if (map.count == 0) return;
        NSMutableSet<NSNumber *> *live = [NSMutableSet setWithCapacity:runningApps.count];
        for (NSRunningApplication *a in runningApps) {
            if (!a.terminated) [live addObject:@(a.processIdentifier)];
        }
        for (NSNumber *pidKey in map.allKeys.copy) {
            if (![live containsObject:pidKey]) {
                [map removeObjectForKey:pidKey];
            }
        }
    }
}

static NSRunningApplication *matchingRunningApp(BBAppEntry *entry, NSArray<NSRunningApplication *> *runningApps) {
    for (NSRunningApplication *app in runningApps) {
        if (BBEntryMatchesRunningApplication(entry, app)) return app;
    }
    return nil;
}

static BBCard *appCard(BBAppEntry *entry, NSRunningApplication *app, NSString *caption) {
    BBCard *card = [BBCard new];
    card.entryIdentifier = entry.identifier;
    card.isChrome = entry.isChrome;
    card.isActive = app.active;
    card.app = app;
    card.icon = app.icon;
    card.profile = app.localizedName.length ? app.localizedName : entry.displayName;
    card.caption = caption;
    return card;
}

static NSArray<BBCard *> *readChromeCards(BBAppEntry *entry, NSRunningApplication *chrome,
                                          id axApp, NSArray *standardWindows) {
    // Order stably across hover sessions using chromeWindowOrder().
    NSArray *orderedWindows = nil;
    @synchronized (stateLock()) {
        NSMutableArray *ordered = [NSMutableArray arrayWithCapacity:standardWindows.count];
        for (id w in chromeWindowOrder()) {
            if ([standardWindows containsObject:w]) [ordered addObject:w];
        }
        for (id w in standardWindows) {
            if (![ordered containsObject:w]) [ordered addObject:w];
        }
        orderedWindows = ordered;
    }

    id focusedWindow = chrome.isActive ? (attr(axApp, kAXFocusedWindowAttribute) ?: attr(axApp, kAXMainWindowAttribute)) : nil;
    NSMutableArray<BBCard *> *cards = [NSMutableArray arrayWithCapacity:orderedWindows.count];
    for (id w in orderedWindows) {
        NSString *caption = nil, *candidate = nil;
        NSString *raw = attr(w, kAXTitleAttribute);
        BBParseTitle(raw, &caption, &candidate);
        BOOL confirmed = cachedToolbarConfirms(w, candidate);
        BOOL minimized = [attr(w, kAXMinimizedAttribute) boolValue];

        BBCard *card = [BBCard new];
        card.entryIdentifier = entry.identifier;
        card.isChrome = YES;
        card.isActive = chrome.isActive && focusedWindow && [focusedWindow isEqual:w];
        card.isMinimized = minimized;
        card.windowID = windowIDForElement(w);
        card.window = w;
        card.app = chrome;
        card.icon = chrome.icon;
        card.profile = confirmed ? candidate : @"Chrome";
        NSString *displayCaption = confirmed ? caption : (caption.length ? caption : raw);
        if (!displayCaption.length) displayCaption = BBStr(@"无标题窗口", @"Untitled Window");
        card.caption = minimized ? [displayCaption stringByAppendingString:BBStr(@" · 已最小化", @" · Minimized")] : displayCaption;
        [cards addObject:card];
    }
    return cards;
}

static BBCard *readOrdinaryAppCard(BBAppEntry *entry, NSRunningApplication *running,
                                   id axApp, NSArray *validWindows) {
    // There is no focus decision to make for an inactive app with a single
    // window. Avoid asking it for its focused/main window via Accessibility.
    BOOL active = running.isActive;
    id chosen = !active && validWindows.count == 1 ? validWindows.firstObject : nil;
    id focusedOrMain = chosen ? nil : (attr(axApp, kAXFocusedWindowAttribute) ?: attr(axApp, kAXMainWindowAttribute));
    if (active && focusedOrMain && [validWindows containsObject:focusedOrMain]) {
        chosen = focusedOrMain;
        @synchronized (stateLock()) {
            lastWindowByPID()[@(running.processIdentifier)] = focusedOrMain;
        }
    }
    if (!chosen) {
        id remembered = nil;
        @synchronized (stateLock()) {
            remembered = lastWindowByPID()[@(running.processIdentifier)];
        }
        if (remembered && [validWindows containsObject:remembered]) {
            chosen = remembered;
        }
    }
    if (!chosen && focusedOrMain && [validWindows containsObject:focusedOrMain]) {
        chosen = focusedOrMain;
    }
    if (!chosen) {
        for (id w in validWindows) {
            if (![attr(w, kAXMinimizedAttribute) boolValue]) {
                chosen = w;
                break;
            }
        }
    }
    if (!chosen) {
        chosen = validWindows.firstObject;
    }

    BOOL minimized = [attr(chosen, kAXMinimizedAttribute) boolValue];
    NSString *appName = running.localizedName.length > 0 ? running.localizedName : entry.displayName;
    NSString *winTitle = attr(chosen, kAXTitleAttribute);
    if (![winTitle isKindOfClass:[NSString class]]) winTitle = nil;

    NSString *subtitle = @"";
    if (winTitle.length > 0 && ![winTitle isEqualToString:appName]) {
        subtitle = minimized ? [winTitle stringByAppendingString:BBStr(@" · 已最小化", @" · Minimized")] : winTitle;
    } else if (minimized) {
        subtitle = BBStr(@"已最小化", @"Minimized");
    } else if (validWindows.count > 1) {
        subtitle = [NSString stringWithFormat:BBStr(@"%lu 个窗口", @"%lu windows"), (unsigned long)validWindows.count];
    }

    BBCard *card = appCard(entry, running, subtitle);
    card.isMinimized = minimized;
    card.windowID = windowIDForElement(chosen);
    card.window = chosen;
    return card;
}

static NSArray<BBCard *> *cardsForRunningApp(BBAppEntry *entry, NSRunningApplication *running,
                                             NSArray<BBCard *> *previousCards) {
    id axApp = CFBridgingRelease(AXUIElementCreateApplication(running.processIdentifier));
    AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)axApp, 0.35);
    NSArray *valid = filterValidWindows(attr(axApp, kAXWindowsAttribute), entry.isChrome);
    if (!valid) {
        // No answer is not the same as zero windows. Retain the last known targets of this instance.
        NSMutableArray<BBCard *> *kept = [NSMutableArray array];
        for (BBCard *c in previousCards) {
            if ([c.entryIdentifier isEqualToString:entry.identifier] && [c.app isEqual:running]) [kept addObject:c];
        }
        return kept.count ? kept : @[appCard(entry, running, BBStr(@"窗口暂不可读 · 点击重试", @"Windows unavailable · click to retry"))];
    }
    if (entry.isChrome) pruneChromeCaches(valid);
    if (!valid.count) return @[appCard(entry, running, BBStr(@"无窗口 · 点击重新打开", @"No windows · click to reopen"))];
    return entry.isChrome ? readChromeCards(entry, running, axApp, valid)
                          : @[readOrdinaryAppCard(entry, running, axApp, valid)];
}

NSArray<BBCard *> *BBReadCardsForEntries(NSArray<BBAppEntry *> *entries,
                                         NSArray<BBCard *> *previousCards,
                                         NSString **message) {
    if (!AXIsProcessTrusted()) {
        if (message) *message = BBStr(@"需要「辅助功能」权限才能读取和切换窗口",
                                      @"Accessibility permission is required to read and switch windows.");
        return @[];
    }
    if (entries.count == 0) {
        if (message) *message = BBStr(@"还没有添加常用 App，点击右上角「管理 App」勾选",
                                      @"No apps added yet. Click \"Manage\" at the top right to pick apps.");
        return @[];
    }

    NSArray<NSRunningApplication *> *runningApps = NSWorkspace.sharedWorkspace.runningApplications;
    pruneDeadPIDs(runningApps);

    BOOL hasRunningChrome = NO;
    NSMutableArray<BBCard *> *cards = [NSMutableArray array];
    for (BBAppEntry *entry in entries) {
        NSRunningApplication *running = matchingRunningApp(entry, runningApps);
        if (!running) continue;
        if (entry.isChrome) hasRunningChrome = YES;
        [cards addObjectsFromArray:cardsForRunningApp(entry, running, previousCards)];
    }
    if (!hasRunningChrome) pruneChromeCaches(@[]);

    if (message) {
        *message = cards.count > 0 ? @"" : BBStr(@"已添加的 App 当前均未运行", @"None of your added apps are running.");
    }
    return cards;
}

NSArray<BBCard *> *BBReadCards(NSString **message) {
    return BBReadCardsForEntries(@[[BBAppEntry chromeDefaultEntry]], nil, message);
}

BOOL BBSelect(BBCard *card) {
    if (!AXIsProcessTrusted() || !card || !card.app || card.app.terminated) return NO;
    id axApp = CFBridgingRelease(AXUIElementCreateApplication(card.app.processIdentifier));
    AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)axApp, 0.5);

    NSArray *windows = attr(axApp, kAXWindowsAttribute);
    if (!windows) return NO; // A timeout is not permission to create another window.
    id targetWindow = card.window;

    if (card.isChrome && targetWindow) {
        // A closed Chrome window must not redirect to its neighbour.
        if (![windows containsObject:targetWindow]) return NO;
    } else {
        NSArray *validWindows = filterValidWindows(windows, card.isChrome);
        if (!validWindows) return NO;
        if (!validWindows.count) {
            // Open the running app as Finder/Dock would. Activating alone does not request a window.
            NSURL *url = card.app.bundleURL;
            return url && !card.app.terminated && [NSWorkspace.sharedWorkspace openURL:url];
        }
        if (targetWindow && ![validWindows containsObject:targetWindow]) {
            // Remembered window closed; fall back to another open window of the same app.
            targetWindow = nil;
        }
        if (!targetWindow) {
            id focused = attr(axApp, kAXFocusedWindowAttribute) ?: attr(axApp, kAXMainWindowAttribute);
            if (focused && [validWindows containsObject:focused]) {
                targetWindow = focused;
            } else {
                for (id w in validWindows) {
                    if (![attr(w, kAXMinimizedAttribute) boolValue]) { targetWindow = w; break; }
                }
                if (!targetWindow) targetWindow = validWindows.firstObject;
            }
        }
    }

    if (!targetWindow || card.app.terminated) return NO;
    if (card.app.isHidden) [card.app unhide];
    AXUIElementRef w = (__bridge AXUIElementRef)targetWindow;
    if ([attr(targetWindow, kAXMinimizedAttribute) boolValue]) {
        if (AXUIElementSetAttributeValue(w, kAXMinimizedAttribute, kCFBooleanFalse) != kAXErrorSuccess) return NO;
    }
    [card.app activateWithOptions:0];
    AXUIElementSetAttributeValue((__bridge AXUIElementRef)axApp, kAXFrontmostAttribute, kCFBooleanTrue);
    AXError raiseErr = AXUIElementPerformAction(w, kAXRaiseAction);
    if (card.isChrome) return raiseErr == kAXErrorSuccess;
    // Some ordinary apps activate but don't implement AXRaise.
    return raiseErr == kAXErrorSuccess || raiseErr == kAXErrorActionUnsupported || raiseErr == kAXErrorNotImplemented;
}

BOOL BBCloseCard(BBCard *card) {
    if (!AXIsProcessTrusted() || !card.window || !card.app || card.app.terminated) return NO;
    id axApp = CFBridgingRelease(AXUIElementCreateApplication(card.app.processIdentifier));
    AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)axApp, 0.5);

    NSArray *windows = attr(axApp, kAXWindowsAttribute);
    // Unlike selecting an app, closing must never fall through to a different window.
    if (![windows containsObject:card.window]) return NO;
    id closeButton = attr(card.window, kAXCloseButtonAttribute);
    if (!closeButton) return NO;
    AXError err = AXUIElementPerformAction((__bridge AXUIElementRef)closeButton, kAXPressAction);
    return err == kAXErrorSuccess;
}
