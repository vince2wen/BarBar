#import "ChromeWindows.h"
#import "SettingsStore.h"
#include <signal.h>
#include <stdio.h>
#include <string.h>

extern BOOL BBTestClickWindowlessRow(BBCard *old, BBCard *empty);
extern BOOL BBTestRemoveQuitRow(BBCard *old);

// This executable is also the fixture's .app executable. It starts with one real
// window, stays alive after closing it, and creates a window on every Dock reopen.
// An unwanted second reopen is therefore visible to the test as an extra window.
@interface Fixture : NSObject <NSApplicationDelegate>
@end
@implementation Fixture {
    NSMutableArray<NSWindow *> *_windows;
}
- (void)addWindow {
    NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(20, 80, 250, 130)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    w.releasedWhenClosed = NO;
    w.title = _windows.count ? [NSString stringWithFormat:@"Reopened %lu", (unsigned long)_windows.count] : @"Initial";
    [_windows addObject:w];
    [w orderFront:nil];
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    (void)note;
    _windows = [NSMutableArray array];
    [self addWindow];
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)visible {
    (void)app; (void)visible; [self addWindow]; return NO;
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app { (void)app; return NO; }
@end

// Exercise Chrome's per-window path without impersonating its bundle ID or
// touching any Chrome profile. Matching still targets only our fixture's PID.
@interface PerWindowFixtureEntry : BBAppEntry @end
@implementation PerWindowFixtureEntry
- (BOOL)isChrome { return YES; }
@end

static BOOL waitFor(BOOL (^ready)(void)) {
    NSTimeInterval end = NSProcessInfo.processInfo.systemUptime + 4;
    do {
        if (ready()) return YES;
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.04]];
    } while (NSProcessInfo.processInfo.systemUptime < end);
    return ready();
}

static NSArray *windowsOf(NSRunningApplication *app) {
    AXUIElementRef ax = AXUIElementCreateApplication(app.processIdentifier);
    CFTypeRef v = NULL;
    AXError err = AXUIElementCopyAttributeValue(ax, kAXWindowsAttribute, &v);
    CFRelease(ax);
    return err == kAXErrorSuccess ? CFBridgingRelease(v) : nil;
}

static BOOL hasWindowCount(NSRunningApplication *app, NSUInteger n) {
    return waitFor(^BOOL{ NSArray *w = windowsOf(app); return w && w.count == n; });
}

static NSArray<BBCard *> *cards(BBAppEntry *entry, BBCard *old) {
    return BBReadCardsForEntries(@[entry], old ? @[old] : nil, NULL);
}

#define CHECK(expr, msg) do { if (!(expr)) { fprintf(stderr, "FAIL: %s\n", msg); return 1; } } while (0)

static int exercise(NSRunningApplication *app) {
    BBAppEntry *ordinary = [BBAppEntry entryFromRunningApplication:app];
    // The offscreen panel's normal refresh should see only this test application.
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"barbar.addedApps.v1": @[ordinary.toDictionary]}];
    BBAppEntry *perWindow = [PerWindowFixtureEntry new];
    perWindow.identifier = ordinary.identifier;
    perWindow.bundleIdentifier = ordinary.bundleIdentifier;
    perWindow.displayName = ordinary.displayName;
    CHECK(hasWindowCount(app, 1), "fixture must start with one window");
    BBCard *original = cards(ordinary, nil).firstObject;
    BBCard *originalPerWindow = cards(perWindow, nil).firstObject;
    CHECK(original.window && originalPerWindow.window, "both modes must see the initial window");
    CHECK(BBCloseCard(original) && hasWindowCount(app, 0) && !app.terminated, "close final window without quitting");
    NSArray *a = cards(ordinary, original), *b = cards(perWindow, originalPerWindow);
    printf("running=1 AXWindows=0 ordinaryCards=%lu perWindowCards=%lu\n", (unsigned long)a.count, (unsigned long)b.count);
    CHECK(a.count == 1 && b.count == 1, "keep one card in each mode when no windows remain");
    BBCard *empty = a.firstObject, *chromeEmpty = b.firstObject;
    CHECK(!BBReadCardsForEntries(@[], @[empty], NULL).count, "a running app must still be selected to appear");
    CHECK(!empty.window && !chromeEmpty.window && !empty.windowID && !chromeEmpty.windowID, "no fake window or preview");
    CHECK(!BBCloseCard(empty) && !BBCloseCard(chromeEmpty), "no close action on a windowless card");

    CHECK(BBTestClickWindowlessRow(original, empty) && hasWindowCount(app, 1), "click a windowless panel row to reopen the same process");
    puts("panel: Close is available only for a real window; app-only row action reopened the fixture");
    BBCard *opened = cards(ordinary, empty).firstObject;
    CHECK([opened.caption isEqualToString:@"Reopened 1"] && opened.windowID != 0, "reopen must create a real standard window");
    CHECK(BBSelect(chromeEmpty), "a window appeared after rendering: switch to it instead of reopening");
    CHECK(!BBCloseCard(empty), "a stale empty card may not close the new window");
    CHECK(AXUIElementSetAttributeValue((__bridge AXUIElementRef)opened.window, kAXMinimizedAttribute, kCFBooleanTrue) == kAXErrorSuccess, "minimize fixture window");
    CHECK(waitFor(^BOOL { return cards(ordinary, nil).firstObject.isMinimized; }), "minimized window must remain a window card");
    CHECK(BBSelect(empty), "a stale empty app card must restore a minimized window");
    CHECK(waitFor(^BOOL { BBCard *c = cards(ordinary, nil).firstObject; return c.windowID == opened.windowID && !c.isMinimized; }), "restore the original window, not a new one");
    CHECK(hasWindowCount(app, 1), "switching to existing/minimized window must not duplicate it");
    puts("ordinary: reopened same PID; restored existing/minimized window without duplication");

    CHECK([NSWorkspace.sharedWorkspace openURL:app.bundleURL] && hasWindowCount(app, 2), "fixture setup: create a second window");
    NSArray<BBCard *> *two = cards(perWindow, nil);
    CHECK(two.count == 2 && cards(ordinary, nil).count == 1, "two Chrome-style targets, one ordinary app target");
    BBCard *gone = two[0], *last = two[1];
    CHECK(BBCloseCard(gone) && hasWindowCount(app, 1), "close one per-window target");
    CHECK(!BBSelect(gone) && !BBCloseCard(gone), "closed per-window card must not redirect to its neighbour");
    CHECK(BBCloseCard(last) && hasWindowCount(app, 0), "close final per-window target");
    BBCard *again = cards(perWindow, last).firstObject;
    CHECK(again && !again.window && BBSelect(again) && hasWindowCount(app, 1), "a windowless Chrome-style card must also reopen");
    CHECK([cards(ordinary, nil).firstObject.caption isEqualToString:@"Reopened 3"], "no extra reopen events");
    puts("per-window: 2 -> 1 -> app card -> reopened; closed window never redirected");

    CHECK(kill(app.processIdentifier, SIGSTOP) == 0, "pause only the fixture to simulate an AX timeout");
    @try {
        BBCard *unknown = cards(ordinary, nil).firstObject;
        CHECK(unknown && !unknown.window && ![unknown.caption isEqualToString:empty.caption], "unreadable is not known-empty");
        CHECK(cards(ordinary, opened).firstObject == opened, "retain cached card on temporary read failure");
        CHECK(!BBSelect(unknown), "do not send a reopen when a fresh window read fails");
    } @finally { kill(app.processIdentifier, SIGCONT); }
    puts("read failure: retained card; did not treat a timeout as zero windows");

    CHECK([app terminate] && waitFor(^BOOL{ return app.terminated; }), "quit fixture");
    CHECK(BBTestRemoveQuitRow(empty), "quit must also remove the rendered row from an open panel");
    CHECK(cards(ordinary, empty).count == 0 && cards(perWindow, again).count == 0, "hide cards after quit");
    CHECK(!BBSelect(empty) && !BBSelect(again), "stale cards must not relaunch a quit app");
    puts("quit: rendered row removed; no cards; stale clicks rejected");
    return 0;
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if ([NSBundle.mainBundle.bundleIdentifier hasPrefix:@"local.barbar.windowless-test."]) {
            [NSApplication sharedApplication];
            NSWindow.allowsAutomaticWindowTabbing = NO;
            Fixture * __attribute__((objc_precise_lifetime)) delegate = [Fixture new];
            NSApp.delegate = delegate;
            [NSApp run];
            return 0;
        }
        if (!AXIsProcessTrusted()) { fprintf(stderr, "Live test needs Accessibility permission for the invoking terminal.\n"); return 2; }
        if (argc == 2 && strcmp(argv[1], "--preflight") == 0) return 0;
        if (argc != 4 || strcmp(argv[2], "-barbar.settings.displayMode") != 0) return 2;
        CHECK(BBSettingsStore.sharedStore.displayMode == atoi(argv[3]), "panel used the requested display mode");
        NSString *bid = [NSString stringWithUTF8String:argv[1]];
        if (![bid hasPrefix:@"local.barbar.windowless-test."]) return 2;
        __block NSRunningApplication *app;
        CHECK(waitFor(^BOOL{ app = [NSRunningApplication runningApplicationsWithBundleIdentifier:bid].firstObject; return app != nil; }), "fixture did not launch");
        @try { return exercise(app); }
        @finally { if (!app.terminated) [app terminate]; }
    }
}
