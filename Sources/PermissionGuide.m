#import "PermissionGuide.h"
#import "SettingsStore.h"
#import "WindowPreview.h"
#import <ApplicationServices/ApplicationServices.h>

static NSURL *barBarBundleURL(void) {
    NSURL *url = NSBundle.mainBundle.bundleURL;
    if (url && [url.pathExtension isEqualToString:@"app"]) return url;
    return NSBundle.mainBundle.executableURL;
}

static NSImage *makeBarBarBadgeIcon(CGFloat size) {
    NSImage *img = [NSImage imageWithSize:NSMakeSize(size, size) flipped:NO drawingHandler:^BOOL(NSRect rect) {
        NSBezierPath *bg = [NSBezierPath bezierPathWithRoundedRect:rect xRadius:size * 0.24 yRadius:size * 0.24];
        NSGradient *grad = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithRed:0.20 green:0.56 blue:1.0 alpha:1.0]
                                                         endingColor:[NSColor colorWithRed:0.10 green:0.36 blue:0.86 alpha:1.0]];
        [grad drawInBezierPath:bg angle:-90.0];

        NSImage *sym = [NSImage imageWithSystemSymbolName:@"rectangle.stack.fill" accessibilityDescription:@"BarBar"];
        NSImageSymbolConfiguration *cfg = [NSImageSymbolConfiguration configurationWithPointSize:size * 0.44 weight:NSFontWeightSemibold];
        sym = [sym imageWithSymbolConfiguration:cfg];
        if (sym) {
            NSImage *whiteSym = [NSImage imageWithSize:sym.size flipped:NO drawingHandler:^BOOL(NSRect sr) {
                [sym drawInRect:sr fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0];
                [NSColor.whiteColor set];
                NSRectFillUsingOperation(sr, NSCompositingOperationSourceAtop);
                return YES;
            }];
            NSSize s = whiteSym.size;
            [whiteSym drawInRect:NSMakeRect((rect.size.width - s.width) / 2.0,
                                            (rect.size.height - s.height) / 2.0,
                                            s.width, s.height)];
        }
        return YES;
    }];
    return img;
}

@interface BBDraggableAppView : NSView <NSDraggingSource>
@property(nonatomic, strong) NSURL *appURL;
@end

@implementation BBDraggableAppView {
    NSPoint _downPoint;
    BOOL _hovered;
    NSTrackingArea *_tracking;
}

- (instancetype)initWithFrame:(NSRect)frame appURL:(NSURL *)url {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _appURL = url;
    self.wantsLayer = YES;
    self.layer.cornerRadius = 11;
    self.layer.borderWidth = 1.5;
    [self updateLayerColors];

    NSImageView *iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(12, round((frame.size.height - 38) / 2.0), 38, 38)];
    iconView.image = makeBarBarBadgeIcon(38);
    iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
    [self addSubview:iconView];

    CGFloat tx = 60;
    CGFloat tw = frame.size.width - tx - 12;
    NSTextField *title = [NSTextField labelWithString:BBStr(@"按住此处，把 BarBar 拖进左侧列表", @"Drag here to drop BarBar into System Settings")];
    title.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    title.textColor = NSColor.labelColor;
    title.frame = NSMakeRect(tx, frame.size.height - 28, tw, 18);
    [self addSubview:title];

    NSTextField *sub = [NSTextField wrappingLabelWithString:BBStr(@"若左侧已有 BarBar，直接打开开关即可；没有再拖进去", @"If BarBar is already listed, just toggle it on. Otherwise drag this card in.")];
    sub.font = [NSFont systemFontOfSize:11];
    sub.textColor = NSColor.secondaryLabelColor;
    sub.frame = NSMakeRect(tx, 8, tw, 28);
    [self addSubview:sub];

    return self;
}

- (void)updateLayerColors {
    self.layer.backgroundColor = _hovered
        ? [NSColor.controlAccentColor colorWithAlphaComponent:0.15].CGColor
        : [NSColor.controlAccentColor colorWithAlphaComponent:0.07].CGColor;
    self.layer.borderColor = _hovered
        ? [NSColor.controlAccentColor colorWithAlphaComponent:0.68].CGColor
        : [NSColor.controlAccentColor colorWithAlphaComponent:0.35].CGColor;
}

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (_tracking) [self removeTrackingArea:_tracking];
    _tracking = [[NSTrackingArea alloc] initWithRect:self.bounds
                                             options:NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect
                                               owner:self
                                            userInfo:nil];
    [self addTrackingArea:_tracking];
}

- (void)resetCursorRects {
    [self addCursorRect:self.bounds cursor:NSCursor.openHandCursor];
}

- (void)mouseEntered:(NSEvent *)event {
    (void)event;
    _hovered = YES;
    [self updateLayerColors];
}

- (void)mouseExited:(NSEvent *)event {
    (void)event;
    if (_hovered) {
        _hovered = NO;
        [self updateLayerColors];
    }
}

- (NSView *)hitTest:(NSPoint)point {
    NSPoint local = [self convertPoint:point fromView:self.superview];
    return NSPointInRect(local, self.bounds) ? self : nil;
}

- (void)mouseDown:(NSEvent *)event {
    _downPoint = [self convertPoint:event.locationInWindow fromView:nil];
}

- (void)mouseDragged:(NSEvent *)event {
    if (!_appURL) return;
    NSPoint cur = [self convertPoint:event.locationInWindow fromView:nil];
    if (hypot(cur.x - _downPoint.x, cur.y - _downPoint.y) < 3.0) return;

    NSDraggingItem *item = [[NSDraggingItem alloc] initWithPasteboardWriter:_appURL];
    NSImage *dragIcon = makeBarBarBadgeIcon(48);
    NSRect dragFrame = NSMakeRect(cur.x - 24, cur.y - 24, 48, 48);
    [item setDraggingFrame:dragFrame contents:dragIcon];
    [self beginDraggingSessionWithItems:@[item] event:event source:self];
}

- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
    (void)session;
    (void)context;
    return NSDragOperationCopy | NSDragOperationLink | NSDragOperationGeneric;
}

@end

@interface BBPermissionGuide () <NSWindowDelegate>
@end

@implementation BBPermissionGuide {
    NSWindow *_window;
    BBPermissionFocus _focus;
    NSTextField *_axBadge;
    NSTextField *_scBadge;
    NSButton *_axBtn;
    NSButton *_scBtn;
    NSButton *_relaunchBtn;
    NSTimer *_pollTimer;
    BOOL _autoClosing;
    BOOL _openedScreenRecordingSettings;
}

+ (instancetype)sharedGuide {
    static BBPermissionGuide *guide = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        guide = [BBPermissionGuide new];
    });
    return guide;
}

static NSView *makePermissionRow(NSRect frame, NSString *titleText, NSString *descText,
                                 NSTextField * __strong *outBadge, NSButton * __strong *outBtn,
                                 id target, SEL action, NSString *btnTitle) {
    NSView *card = [[NSView alloc] initWithFrame:frame];
    card.wantsLayer = YES;
    card.layer.cornerRadius = 10;
    card.layer.backgroundColor = [NSColor.labelColor colorWithAlphaComponent:0.05].CGColor;
    card.layer.borderWidth = 1;
    card.layer.borderColor = [NSColor.labelColor colorWithAlphaComponent:0.09].CGColor;

    NSTextField *title = [NSTextField labelWithString:titleText];
    title.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    title.frame = NSMakeRect(12, frame.size.height - 26, frame.size.width - 110, 18);
    [card addSubview:title];

    NSTextField *badge = [NSTextField labelWithString:BBStr(@"待授权", @"Required")];
    badge.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightSemibold];
    badge.alignment = NSTextAlignmentRight;
    badge.frame = NSMakeRect(frame.size.width - 96, frame.size.height - 25, 84, 16);
    [card addSubview:badge];

    NSTextField *desc = [NSTextField wrappingLabelWithString:descText];
    desc.font = [NSFont systemFontOfSize:11];
    desc.textColor = NSColor.secondaryLabelColor;
    desc.frame = NSMakeRect(12, 10, frame.size.width - 134, 34);
    [card addSubview:desc];

    NSButton *btn = [NSButton buttonWithTitle:btnTitle target:target action:action];
    btn.bezelStyle = NSBezelStyleRounded;
    btn.frame = NSMakeRect(frame.size.width - 114, 14, 102, 26);
    [card addSubview:btn];

    if (outBadge) *outBadge = badge;
    if (outBtn) *outBtn = btn;
    return card;
}

- (void)buildWindowForFocus:(BBPermissionFocus)focus {
    [self teardownWindow];
    _focus = focus;
    _autoClosing = NO;

    BOOL showBoth = (focus == BBPermissionFocusAll);
    CGFloat w = 408;
    CGFloat dragY = 52, dragH = 64;
    CGFloat rowH = 74, rowGap = 10;
    CGFloat firstRowY = dragY + dragH + 12; // 128
    CGFloat rowsTopY = showBoth ? (firstRowY + rowH + rowGap + rowH) : (firstRowY + rowH);
    CGFloat subY = rowsTopY + 12;
    CGFloat subH = 34;
    CGFloat headerY = subY + subH + 6;
    CGFloat headerH = 22;
    CGFloat h = headerY + headerH + 16;

    NSWindow *win = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, w, h)
                                                styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
    // The delegate releases our strong reference in windowWillClose:. Do not
    // let AppKit schedule a second release for a click on the red close button.
    win.releasedWhenClosed = NO;
    win.title = BBStr(@"BarBar 权限助手", @"BarBar Permissions");
    win.level = NSFloatingWindowLevel;
    win.delegate = self;

    NSView *root = win.contentView;

    NSString *headerText = BBStr(@"开启权限即可使用 BarBar", @"Grant permissions to use BarBar");
    NSString *subText = BBStr(@"已在系统设置中打开对应页面，打开「BarBar」开关后本窗口会自动关闭。",
                              @"Enable BarBar in System Settings. This helper closes automatically once granted.");
    if (focus == BBPermissionFocusAccessibility) {
        headerText = BBStr(@"开启「辅助功能」权限", @"Enable Accessibility Permission");
        subText = BBStr(@"打开系统设置里的「BarBar」开关（若已是蓝色仍提示待授权，关掉再重开即可）；未看到则把下方卡片拖进去。",
                        @"Toggle BarBar on in System Settings (if already blue, toggle off and back on), or drag the card below into the list.");
    } else if (focus == BBPermissionFocusScreenRecording) {
        headerText = BBStr(@"开启「屏幕录制」权限", @"Enable Screen Recording");
        subText = BBStr(@"用于在横向卡片显示真实窗口画面。打开开关后若系统未立即生效，点下方重启即可。",
                        @"Used for live window thumbnails in horizontal card mode. Relaunch below if macOS doesn't apply it immediately.");
    }

    NSTextField *header = [NSTextField labelWithString:headerText];
    header.font = [NSFont systemFontOfSize:15 weight:NSFontWeightBold];
    header.frame = NSMakeRect(18, headerY, w - 36, headerH);
    [root addSubview:header];

    NSTextField *sub = [NSTextField wrappingLabelWithString:subText];
    sub.font = [NSFont systemFontOfSize:11.5];
    sub.textColor = NSColor.secondaryLabelColor;
    sub.frame = NSMakeRect(18, subY, w - 36, subH);
    [root addSubview:sub];

    if (showBoth) {
        NSView *axRow = makePermissionRow(NSMakeRect(18, firstRowY + rowH + rowGap, w - 36, rowH),
                                          BBStr(@"辅助功能（必选）", @"Accessibility (Required)"),
                                          BBStr(@"用于读取窗口并在点击卡片时切到目标窗口。", @"Reads open windows and focuses the card you click."),
                                          &_axBadge, &_axBtn, self, @selector(openAccessibilitySettings:), BBStr(@"打开设置", @"Open Settings"));
        [root addSubview:axRow];

        NSView *scRow = makePermissionRow(NSMakeRect(18, firstRowY, w - 36, rowH),
                                          BBStr(@"屏幕录制（横向预览）", @"Screen Recording (Thumbnails)"),
                                          BBStr(@"横向卡片模式抓窗口画面；不开也可用图标模式。", @"Live previews in card mode; optional for list/icon mode."),
                                          &_scBadge, &_scBtn, self, @selector(openScreenRecordingSettings:), BBStr(@"打开设置", @"Open Settings"));
        [root addSubview:scRow];
    } else if (focus == BBPermissionFocusAccessibility) {
        NSView *axRow = makePermissionRow(NSMakeRect(18, firstRowY, w - 36, rowH),
                                          BBStr(@"辅助功能（必选）", @"Accessibility (Required)"),
                                          BBStr(@"用于读取窗口并在点击卡片时切到目标窗口。", @"Reads open windows and focuses the card you click."),
                                          &_axBadge, &_axBtn, self, @selector(openAccessibilitySettings:), BBStr(@"打开设置", @"Open Settings"));
        [root addSubview:axRow];
    } else if (focus == BBPermissionFocusScreenRecording) {
        NSView *scRow = makePermissionRow(NSMakeRect(18, firstRowY, w - 36, rowH),
                                          BBStr(@"屏幕录制（横向预览）", @"Screen Recording (Thumbnails)"),
                                          BBStr(@"横向卡片模式抓窗口画面；不开也可用图标模式。", @"Live previews in card mode; optional for list/icon mode."),
                                          &_scBadge, &_scBtn, self, @selector(openScreenRecordingSettings:), BBStr(@"打开设置", @"Open Settings"));
        [root addSubview:scRow];
    }

    BBDraggableAppView *dragCard = [[BBDraggableAppView alloc] initWithFrame:NSMakeRect(18, dragY, w - 36, dragH) appURL:barBarBundleURL()];
    [root addSubview:dragCard];

    NSButton *revealBtn = [NSButton buttonWithTitle:BBStr(@"在访达中显示", @"Show in Finder") target:self action:@selector(revealInFinder:)];
    revealBtn.bezelStyle = NSBezelStyleRounded;
    revealBtn.frame = NSMakeRect(18, 14, 114, 26);
    [root addSubview:revealBtn];

    _relaunchBtn = [NSButton buttonWithTitle:BBStr(@"重启 BarBar 生效", @"Relaunch BarBar") target:self action:@selector(relaunchApp:)];
    _relaunchBtn.bezelStyle = NSBezelStyleRounded;
    _relaunchBtn.frame = NSMakeRect(140, 14, 134, 26);
    _relaunchBtn.hidden = YES;
    [root addSubview:_relaunchBtn];

    NSButton *doneBtn = [NSButton buttonWithTitle:BBStr(@"关闭", @"Close") target:self action:@selector(closeAction:)];
    doneBtn.bezelStyle = NSBezelStyleRounded;
    doneBtn.keyEquivalent = @"\r";
    doneBtn.frame = NSMakeRect(w - 78, 14, 60, 26);
    [root addSubview:doneBtn];

    // Center cleanly on the screen where the pointer currently is.
    NSPoint mouse = NSEvent.mouseLocation;
    NSScreen *screen = nil;
    for (NSScreen *s in NSScreen.screens) {
        if (NSPointInRect(mouse, s.frame)) { screen = s; break; }
    }
    if (!screen) screen = NSScreen.mainScreen ?: NSScreen.screens.firstObject;
    if (screen) {
        NSRect sf = screen.visibleFrame;
        CGFloat x = round(NSMidX(sf) - w / 2.0);
        CGFloat wy = round(NSMidY(sf) - h / 2.0 + 24.0);
        [win setFrameOrigin:NSMakePoint(x, wy)];
    } else {
        [win center];
    }

    _window = win;
}

- (void)refreshStatus {
    BOOL axOK = AXIsProcessTrusted();
    BOOL scOK = BBHasScreenCapturePermission();

    if (_axBadge) {
        _axBadge.stringValue = axOK ? BBStr(@"✓ 已授权", @"✓ Granted") : BBStr(@"待授权", @"Required");
        _axBadge.textColor = axOK ? NSColor.systemGreenColor : NSColor.systemOrangeColor;
        _axBtn.title = axOK ? BBStr(@"已开启", @"Enabled") : BBStr(@"打开设置", @"Open Settings");
    }
    if (_scBadge) {
        _scBadge.stringValue = scOK ? BBStr(@"✓ 已授权", @"✓ Granted") : BBStr(@"待授权", @"Optional");
        _scBadge.textColor = scOK ? NSColor.systemGreenColor : NSColor.systemOrangeColor;
        _scBtn.title = scOK ? BBStr(@"已开启", @"Enabled") : BBStr(@"打开设置", @"Open Settings");
    }

    _relaunchBtn.hidden = !(_openedScreenRecordingSettings && !scOK && (_focus == BBPermissionFocusScreenRecording || _focus == BBPermissionFocusAll));

    // Auto-close smoothly once the requested single permission is granted!
    BOOL targetDone = (_focus == BBPermissionFocusAccessibility && axOK) ||
                      (_focus == BBPermissionFocusScreenRecording && scOK);
    if (targetDone && !_autoClosing) {
        _autoClosing = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (self->_autoClosing) [self close];
        });
    }
}

- (void)startPolling {
    [_pollTimer invalidate];
    _pollTimer = [NSTimer timerWithTimeInterval:0.6 target:self selector:@selector(refreshStatus) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:_pollTimer forMode:NSRunLoopCommonModes];
}

- (void)showWithFocus:(BBPermissionFocus)focus autoOpenSettings:(BOOL)autoOpen {
    [self buildWindowForFocus:focus];
    [self refreshStatus];
    [self startPolling];

    if (autoOpen) {
        if (focus == BBPermissionFocusAccessibility && !AXIsProcessTrusted()) {
            [self openAccessibilitySettings:nil];
        } else if (focus == BBPermissionFocusScreenRecording && !BBHasScreenCapturePermission()) {
            [self openScreenRecordingSettings:nil];
        }
    }

    // Show helper floating cleanly alongside System Settings without stealing focus away from System Settings.
    [_window orderFrontRegardless];
}

- (void)teardownWindow {
    [_pollTimer invalidate];
    _pollTimer = nil;
    _autoClosing = NO;
    _window.delegate = nil;
    _window = nil;
    _axBadge = nil;
    _scBadge = nil;
    _axBtn = nil;
    _scBtn = nil;
    _relaunchBtn = nil;
}

- (void)close {
    [_window orderOut:nil];
    [self teardownWindow];
}

- (void)closeAction:(id)sender {
    (void)sender;
    [self close];
}

- (void)windowWillClose:(NSNotification *)notification {
    (void)notification;
    [self teardownWindow];
}

- (void)openAccessibilitySettings:(id)sender {
    (void)sender;
    // Open System Settings directly without kAXTrustedCheckOptionPrompt so macOS does NOT pop a duplicate alert.
    NSURL *url = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"];
    if (url) [NSWorkspace.sharedWorkspace openURL:url];
}

- (void)openScreenRecordingSettings:(id)sender {
    (void)sender;
    _openedScreenRecordingSettings = YES;
    // Open System Settings directly without CGRequestScreenCaptureAccess so macOS does NOT pop a duplicate alert.
    NSURL *url = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"];
    if (url) [NSWorkspace.sharedWorkspace openURL:url];
    [self refreshStatus];
}

- (void)revealInFinder:(id)sender {
    (void)sender;
    NSURL *url = barBarBundleURL();
    if (url) [NSWorkspace.sharedWorkspace activateFileViewerSelectingURLs:@[url]];
}

- (void)relaunchApp:(id)sender {
    (void)sender;
    NSURL *url = barBarBundleURL();
    if (!url) return;
    NSTask *task = [NSTask new];
    task.executableURL = [NSURL fileURLWithPath:@"/usr/bin/open"];
    task.arguments = @[@"-n", url.path];
    [task launchAndReturnError:nil];
    [NSApp terminate:nil];
}

@end
