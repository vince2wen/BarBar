// Exercise BarBar's real list/grid rows without showing another switcher, moving
// the pointer, or activating a user's app. The only click target is our fixture.
#define main BarBarAppMain
#import "../Sources/main.m"
#undef main

@interface OffscreenTestPanel : BBPanel @end
@implementation OffscreenTestPanel
- (BOOL)isVisible { return YES; } // Let refresh apply to the rows; never order a window on screen.
@end

static App *panelWithCard(BBCard *card) {
    [NSApplication sharedApplication];
    App *controller = [App new];
    BBPanel *panel = [[OffscreenTestPanel alloc] initWithContentRect:NSMakeRect(0, 0, 360, 160)
        styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:YES];
    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:panel.contentView.bounds];
    FlippedRows *rows = [FlippedRows new];
    scroll.documentView = rows;
    [panel.contentView addSubview:scroll];
    [controller setValue:panel forKey:@"panel"];
    [controller setValue:scroll forKey:@"scroll"];
    [controller setValue:rows forKey:@"rows"];
    [controller setValue:NSScreen.mainScreen forKey:@"screen"];
    [controller setValue:[NSTextField labelWithString:@""] forKey:@"empty"];
    [controller renderCards:@[card] message:@""];
    return controller;
}

BOOL BBTestClickWindowlessRow(BBCard *old, BBCard *empty) {
    App *controller = panelWithCard(old);
    NSView *rows = [controller valueForKey:@"rows"];
    BBInteractiveRow *row = rows.subviews.firstObject;
    if (!row.closeButton) return NO;
    [controller renderCards:@[empty] message:@""];
    row = rows.subviews.firstObject;
    if (rows.subviews.count != 1 || row.closeButton || row.card != empty || !row.clickAction) return NO;
    // Dispatch the action bound by the row renderer, not a direct call to BBSelect.
    return [NSApp sendAction:row.clickAction to:row.clickTarget from:row];
}

BOOL BBTestRemoveQuitRow(BBCard *old) {
    App *controller = panelWithCard(old);
    NSView *rows = [controller valueForKey:@"rows"];
    [controller workspaceAppTerminated:[NSNotification notificationWithName:NSWorkspaceDidTerminateApplicationNotification
        object:nil userInfo:@{NSWorkspaceApplicationKey: old.app}]];
    NSTimeInterval deadline = NSProcessInfo.processInfo.systemUptime + 3;
    while (rows.subviews.count && NSProcessInfo.processInfo.systemUptime < deadline)
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.04]];
    return rows.subviews.count == 0;
}
