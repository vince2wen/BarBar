#import "PinnedWindow.h"
#import "WindowPreview.h"
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <QuartzCore/QuartzCore.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <stdatomic.h>

static const NSUInteger kMaxPinnedOverlays = 4;
static const NSInteger kPinnedStreamFPS = 15;
static const CGFloat kPinnedMaxCapturePixels = 1280.0;

@interface BBPinnedPanel : NSPanel @end
@implementation BBPinnedPanel
- (BOOL)canBecomeKeyWindow { return NO; }
- (BOOL)canBecomeMainWindow { return NO; }
@end

@interface BBPinnedIconButton : NSView
@property(nonatomic, weak) id target;
@property(nonatomic, assign) SEL action;
@property(nonatomic, copy) NSString *symbolName;
@property(nonatomic, assign) BOOL destructiveHover;
@property(nonatomic, strong) NSColor *accentTint;
@end

@implementation BBPinnedIconButton {
    NSImageView *_iconView;
    NSTrackingArea *_tracking;
    BOOL _hovered;
    BOOL _pressed;
}

- (instancetype)initWithFrame:(NSRect)frame symbol:(NSString *)symbol tooltip:(NSString *)tooltip {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.wantsLayer = YES;
    self.layer.cornerRadius = frame.size.height / 2.0;
    self.layer.masksToBounds = YES;
    self.toolTip = tooltip;

    _iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(round((frame.size.width - 12.0) / 2.0),
                                                              round((frame.size.height - 12.0) / 2.0),
                                                              12.0, 12.0)];
    _iconView.imageScaling = NSImageScaleProportionallyDown;
    [self addSubview:_iconView];
    self.symbolName = symbol;
    [self updateAppearance];
    return self;
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event { (void)event; return YES; }

- (void)setSymbolName:(NSString *)symbolName {
    _symbolName = [symbolName copy];
    NSImage *img = [NSImage imageWithSystemSymbolName:_symbolName accessibilityDescription:self.toolTip ?: @""];
    NSImageSymbolConfiguration *cfg = [NSImageSymbolConfiguration configurationWithPointSize:9.5 weight:NSFontWeightSemibold];
    _iconView.image = [img imageWithSymbolConfiguration:cfg];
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

- (void)updateAppearance {
    if (_pressed) {
        self.layer.backgroundColor = _destructiveHover
            ? [NSColor colorWithSRGBRed:0.86 green:0.18 blue:0.15 alpha:0.95].CGColor
            : [NSColor colorWithWhite:1.0 alpha:0.32].CGColor;
        _iconView.contentTintColor = NSColor.whiteColor;
    } else if (_hovered) {
        self.layer.backgroundColor = _destructiveHover
            ? [NSColor colorWithSRGBRed:1.0 green:0.27 blue:0.23 alpha:0.90].CGColor
            : [NSColor colorWithWhite:1.0 alpha:0.22].CGColor;
        _iconView.contentTintColor = NSColor.whiteColor;
    } else {
        self.layer.backgroundColor = [NSColor colorWithWhite:1.0 alpha:0.10].CGColor;
        _iconView.contentTintColor = _accentTint ?: [NSColor colorWithWhite:1.0 alpha:0.88];
    }
}

- (void)mouseEntered:(NSEvent *)event { (void)event; _hovered = YES; [self updateAppearance]; }
- (void)mouseExited:(NSEvent *)event { (void)event; _hovered = NO; _pressed = NO; [self updateAppearance]; }
- (void)mouseDown:(NSEvent *)event { (void)event; _pressed = YES; [self updateAppearance]; }

- (void)mouseUp:(NSEvent *)event {
    BOOL wasPressed = _pressed;
    _pressed = NO;
    [self updateAppearance];
    if (!wasPressed) return;
    NSPoint loc = [self convertPoint:event.locationInWindow fromView:nil];
    if (NSPointInRect(loc, self.bounds) && _target && _action) {
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        [_target performSelector:_action withObject:self];
        #pragma clang diagnostic pop
    }
}

@end

@interface BBPinnedContentView : NSView
@property(nonatomic, copy) void (^onHoverChanged)(BOOL hovered);
@property(nonatomic, copy) void (^onDoubleClick)(void);
@end

@implementation BBPinnedContentView {
    NSTrackingArea *_tracking;
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event { (void)event; return YES; }

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (_tracking) [self removeTrackingArea:_tracking];
    _tracking = [[NSTrackingArea alloc] initWithRect:self.bounds
                                             options:NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect
                                               owner:self
                                            userInfo:nil];
    [self addTrackingArea:_tracking];
}

- (void)mouseEntered:(NSEvent *)event {
    (void)event;
    if (_onHoverChanged) _onHoverChanged(YES);
}

- (void)mouseExited:(NSEvent *)event {
    (void)event;
    if (_onHoverChanged) _onHoverChanged(NO);
}

- (void)mouseDown:(NSEvent *)event {
    if (event.clickCount == 2) {
        if (_onDoubleClick) _onDoubleClick();
        return;
    }
    [self.window performWindowDragWithEvent:event];
}

@end

@interface BBPinnedOverlay : NSObject <SCStreamOutput, SCStreamDelegate, NSWindowDelegate>
@property(nonatomic, readonly) CGWindowID windowID;
@property(nonatomic, readonly) pid_t targetPID;
@property(nonatomic, strong) BBCard *card;
@property(nonatomic, copy) void (^onClosed)(CGWindowID windowID);
- (instancetype)initWithCard:(BBCard *)card
                     palette:(BBThemePalette *)palette
                      screen:(nullable NSScreen *)screen
                staggerIndex:(NSUInteger)staggerIndex;
- (void)startCapture;
- (void)applyPalette:(BBThemePalette *)palette;
- (void)stopAndClose;
@end

@implementation BBPinnedOverlay {
    BBPinnedPanel *_panel;
    BBPinnedContentView *_container;
    CALayer *_videoLayer;
    NSView *_placeholder;
    NSView *_hudBar;
    NSImageView *_hudIcon;
    NSTextField *_hudTitle;
    BBPinnedIconButton *_opacityBtn;
    BBPinnedIconButton *_focusBtn;
    BBPinnedIconButton *_unpinBtn;
    NSView *_resizeHint;
    BBThemePalette *_palette;
    NSScreen *_initialScreen;
    NSUInteger _staggerIndex;
    NSUInteger _opacityStep; // 0 = 100%, 1 = 85%, 2 = 65%

    SCStream *_stream;
    dispatch_queue_t _sampleQueue;
    CVPixelBufferRef _displayedBuffer;
    NSTimer *_resizeTimer;
    _Atomic BOOL _stopped;
}

- (instancetype)initWithCard:(BBCard *)card
                     palette:(BBThemePalette *)palette
                      screen:(nullable NSScreen *)screen
                staggerIndex:(NSUInteger)staggerIndex {
    self = [super init];
    if (!self) return nil;
    _card = card;
    _windowID = card.windowID;
    _targetPID = card.app ? card.app.processIdentifier : 0;
    _palette = palette ?: [BBSettingsStore.sharedStore resolvedPalette];
    _initialScreen = screen;
    _staggerIndex = staggerIndex;
    atomic_init(&_stopped, NO);
    _sampleQueue = dispatch_queue_create("io.github.vince2wen.barbar.pin-stream", DISPATCH_QUEUE_SERIAL);
    [self buildWindowWithInitialSize:NSMakeSize(420, 270)];
    return self;
}

- (void)dealloc {
    [_resizeTimer invalidate];
    _resizeTimer = nil;
    if (_displayedBuffer) {
        CVPixelBufferRelease(_displayedBuffer);
        _displayedBuffer = NULL;
    }
}

- (void)buildWindowWithInitialSize:(NSSize)size {
    NSScreen *screen = _initialScreen ?: NSScreen.mainScreen ?: NSScreen.screens.firstObject;
    NSRect vis = screen ? screen.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    CGFloat offset = (CGFloat)(_staggerIndex % 4) * 28.0;
    CGFloat x = round(NSMaxX(vis) - size.width - 24.0 - offset);
    CGFloat y = round(NSMaxY(vis) - size.height - 28.0 - offset);
    NSRect frame = NSMakeRect(MAX(NSMinX(vis) + 12.0, x), MAX(NSMinY(vis) + 12.0, y), size.width, size.height);

    _panel = [[BBPinnedPanel alloc] initWithContentRect:frame
                                              styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskResizable | NSWindowStyleMaskNonactivatingPanel
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    _panel.title = _card.profile ?: @"BarBar Pin";
    // Always above regular desktop apps, yet below BarBar's own NSStatusWindowLevel+1 switcher panel.
    _panel.level = NSFloatingWindowLevel;
    _panel.hidesOnDeactivate = NO;
    _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                                NSWindowCollectionBehaviorFullScreenAuxiliary |
                                NSWindowCollectionBehaviorIgnoresCycle;
    _panel.opaque = NO;
    _panel.backgroundColor = NSColor.clearColor;
    _panel.hasShadow = YES;
    _panel.minSize = NSMakeSize(220.0, 140.0);
    _panel.maxSize = NSMakeSize(1100.0, 820.0);
    _panel.delegate = self;

    _container = [[BBPinnedContentView alloc] initWithFrame:NSMakeRect(0, 0, size.width, size.height)];
    _container.wantsLayer = YES;
    _container.layer.cornerRadius = 12.0;
    _container.layer.cornerCurve = kCACornerCurveContinuous;
    _container.layer.masksToBounds = YES;
    _container.layer.borderWidth = 1.0;
    _panel.contentView = _container;

    _videoLayer = [CALayer layer];
    _videoLayer.frame = _container.bounds;
    _videoLayer.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
    _videoLayer.contentsGravity = kCAGravityResizeAspect;
    _videoLayer.contentsScale = _panel.backingScaleFactor > 0 ? _panel.backingScaleFactor : 2.0;
    [_container.layer addSublayer:_videoLayer];

    // Initial lightweight loading placeholder until the first hardware IOSurface frame lands.
    _placeholder = [[NSView alloc] initWithFrame:_container.bounds];
    _placeholder.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    NSImageView *bigIcon = [[NSImageView alloc] initWithFrame:NSMakeRect(round((size.width - 44.0) / 2.0),
                                                                         round((size.height - 44.0) / 2.0) + 8.0,
                                                                         44.0, 44.0)];
    bigIcon.autoresizingMask = NSViewMinXMargin | NSViewMaxXMargin | NSViewMinYMargin | NSViewMaxYMargin;
    bigIcon.image = _card.icon;
    bigIcon.imageScaling = NSImageScaleProportionallyUpOrDown;
    [_placeholder addSubview:bigIcon];

    NSTextField *waitLbl = [NSTextField labelWithString:BBStr(@"正在连接实时画面…", @"Connecting live preview…")];
    waitLbl.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium];
    waitLbl.textColor = [NSColor colorWithWhite:1.0 alpha:0.72];
    waitLbl.alignment = NSTextAlignmentCenter;
    waitLbl.frame = NSMakeRect(16, round((size.height - 44.0) / 2.0) - 18.0, size.width - 32.0, 18.0);
    waitLbl.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin | NSViewMaxYMargin;
    [_placeholder addSubview:waitLbl];
    [_container addSubview:_placeholder];

    // Hover-reveal translucent top HUD bar (0% visual obstruction when mouse is elsewhere).
    _hudBar = [[NSView alloc] initWithFrame:NSMakeRect(0, size.height - 30.0, size.width, 30.0)];
    _hudBar.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;
    _hudBar.wantsLayer = YES;
    _hudBar.layer.backgroundColor = [NSColor colorWithSRGBRed:0.07 green:0.07 blue:0.09 alpha:0.78].CGColor;
    _hudBar.alphaValue = 0.0;

    _hudIcon = [[NSImageView alloc] initWithFrame:NSMakeRect(10, 7, 16, 16)];
    _hudIcon.image = _card.icon;
    _hudIcon.imageScaling = NSImageScaleProportionallyUpOrDown;
    [_hudBar addSubview:_hudIcon];

    NSString *titleStr = _card.caption.length > 0
        ? [NSString stringWithFormat:@"%@ · %@", _card.profile ?: @"", _card.caption]
        : (_card.profile ?: @"");
    _hudTitle = [NSTextField labelWithString:titleStr];
    _hudTitle.font = [NSFont systemFontOfSize:11.5 weight:NSFontWeightSemibold];
    _hudTitle.textColor = [NSColor colorWithWhite:1.0 alpha:0.94];
    _hudTitle.lineBreakMode = NSLineBreakByTruncatingTail;
    _hudTitle.maximumNumberOfLines = 1;
    _hudTitle.frame = NSMakeRect(32, 7, MAX(40.0, size.width - 114.0), 16);
    _hudTitle.autoresizingMask = NSViewWidthSizable;
    [_hudBar addSubview:_hudTitle];

    _opacityBtn = [[BBPinnedIconButton alloc] initWithFrame:NSMakeRect(size.width - 74, 5, 20, 20)
                                                     symbol:@"circle.lefthalf.filled"
                                                    tooltip:BBStr(@"切换透明度（100% / 85% / 65%）", @"Cycle Opacity (100% / 85% / 65%)")];
    _opacityBtn.autoresizingMask = NSViewMinXMargin;
    _opacityBtn.target = self;
    _opacityBtn.action = @selector(cycleOpacity:);
    [_hudBar addSubview:_opacityBtn];

    _focusBtn = [[BBPinnedIconButton alloc] initWithFrame:NSMakeRect(size.width - 50, 5, 20, 20)
                                                   symbol:@"arrow.up.forward.app"
                                                  tooltip:BBStr(@"切换到原窗口（或双击画面）", @"Focus Original Window (or Double-Click)")];
    _focusBtn.autoresizingMask = NSViewMinXMargin;
    _focusBtn.target = self;
    _focusBtn.action = @selector(focusTargetWindow:);
    [_hudBar addSubview:_focusBtn];

    _unpinBtn = [[BBPinnedIconButton alloc] initWithFrame:NSMakeRect(size.width - 26, 5, 20, 20)
                                                   symbol:@"pin.slash.fill"
                                                  tooltip:BBStr(@"取消置顶并关闭浮窗", @"Unpin & Close Overlay")];
    _unpinBtn.autoresizingMask = NSViewMinXMargin;
    _unpinBtn.destructiveHover = YES;
    _unpinBtn.target = self;
    _unpinBtn.action = @selector(unpinAction:);
    [_hudBar addSubview:_unpinBtn];

    [_container addSubview:_hudBar];

    // Subtle bottom-right resize cue visible only on hover.
    _resizeHint = [[NSView alloc] initWithFrame:NSMakeRect(size.width - 18, 4, 14, 14)];
    _resizeHint.autoresizingMask = NSViewMinXMargin | NSViewMaxYMargin;
    _resizeHint.alphaValue = 0.0;
    NSImageView *grip = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, 14, 14)];
    NSImage *gripImg = [NSImage imageWithSystemSymbolName:@"arrow.up.left.and.arrow.down.right" accessibilityDescription:@"Resize"];
    NSImageSymbolConfiguration *gripCfg = [NSImageSymbolConfiguration configurationWithPointSize:9.0 weight:NSFontWeightBold];
    grip.image = [gripImg imageWithSymbolConfiguration:gripCfg];
    grip.contentTintColor = [NSColor colorWithWhite:1.0 alpha:0.65];
    [_resizeHint addSubview:grip];
    [_container addSubview:_resizeHint];

    __weak BBPinnedOverlay *weakSelf = self;
    _container.onHoverChanged = ^(BOOL hovered) {
        BBPinnedOverlay *strongSelf = weakSelf;
        if (!strongSelf || atomic_load(&strongSelf->_stopped)) return;
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
            ctx.duration = 0.14;
            strongSelf->_hudBar.animator.alphaValue = hovered ? 1.0 : 0.0;
            strongSelf->_resizeHint.animator.alphaValue = hovered ? 0.85 : 0.0;
        } completionHandler:nil];
    };
    _container.onDoubleClick = ^{
        [weakSelf focusTargetWindow:nil];
    };

    [self applyPalette:_palette];
    [_panel orderFrontRegardless];
}

- (void)applyPalette:(BBThemePalette *)palette {
    _palette = palette ?: [BBSettingsStore.sharedStore resolvedPalette];
    _container.layer.borderColor = _palette.pinBorder.CGColor;
    _videoLayer.backgroundColor = _palette.previewBackdrop.CGColor;
    _unpinBtn.accentTint = _palette.pinTint;
}

- (SCStreamConfiguration *)streamConfigurationForSize:(NSSize)ptSize {
    CGFloat scale = _panel.backingScaleFactor > 0 ? _panel.backingScaleFactor : 2.0;
    CGFloat pxW = MAX(160.0, ptSize.width * scale);
    CGFloat pxH = MAX(120.0, ptSize.height * scale);
    CGFloat maxDim = MAX(pxW, pxH);
    if (maxDim > kPinnedMaxCapturePixels) {
        CGFloat ratio = kPinnedMaxCapturePixels / maxDim;
        pxW *= ratio;
        pxH *= ratio;
    }
    size_t w = ((size_t)llround(pxW) + 1) & ~(size_t)1;
    size_t h = ((size_t)llround(pxH) + 1) & ~(size_t)1;

    SCStreamConfiguration *cfg = [SCStreamConfiguration new];
    cfg.width = MAX((size_t)160, w);
    cfg.height = MAX((size_t)120, h);
    cfg.minimumFrameInterval = CMTimeMake(1, kPinnedStreamFPS);
    cfg.queueDepth = 3;
    cfg.pixelFormat = kCVPixelFormatType_32BGRA;
    cfg.showsCursor = NO;
    cfg.capturesAudio = NO;
    cfg.scalesToFit = YES;
    return cfg;
}

- (void)startCapture {
    CGWindowID targetID = _windowID;
    __weak BBPinnedOverlay *weakSelf = self;
    [SCShareableContent getShareableContentExcludingDesktopWindows:YES
                                               onScreenWindowsOnly:NO
                                                 completionHandler:^(SCShareableContent *content, NSError *error) {
        (void)error;
        dispatch_async(dispatch_get_main_queue(), ^{
            BBPinnedOverlay *strongSelf = weakSelf;
            if (!strongSelf || atomic_load(&strongSelf->_stopped)) return;
            SCWindow *match = nil;
            for (SCWindow *w in content.windows) {
                if (w.windowID == targetID) {
                    match = w;
                    break;
                }
            }
            if (!match || match.frame.size.width < 40 || match.frame.size.height < 40) {
                [strongSelf stopAndClose];
                return;
            }
            // Fit initial floating overlay to the real window's aspect ratio (width ~420pt).
            CGFloat aspect = match.frame.size.width / MAX(1.0, match.frame.size.height);
            CGFloat initW = 420.0;
            CGFloat initH = round(MIN(420.0, MAX(180.0, initW / MAX(0.5, MIN(2.4, aspect)))));
            initW = round(MIN(560.0, MAX(240.0, initH * aspect)));
            NSRect cur = strongSelf->_panel.frame;
            NSRect fitted = NSMakeRect(NSMaxX(cur) - initW, NSMaxY(cur) - initH, initW, initH);
            [strongSelf->_panel setFrame:fitted display:YES];

            SCContentFilter *filter = [[SCContentFilter alloc] initWithDesktopIndependentWindow:match];
            SCStreamConfiguration *cfg = [strongSelf streamConfigurationForSize:fitted.size];
            SCStream *stream = [[SCStream alloc] initWithFilter:filter configuration:cfg delegate:strongSelf];
            NSError *addErr = nil;
            if (![stream addStreamOutput:strongSelf type:SCStreamOutputTypeScreen sampleHandlerQueue:strongSelf->_sampleQueue error:&addErr]) {
                [strongSelf stopAndClose];
                return;
            }
            strongSelf->_stream = stream;
            [stream startCaptureWithCompletionHandler:^(NSError *startErr) {
                if (startErr) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        [weakSelf stopAndClose];
                    });
                }
            }];
        });
    }];
}

#pragma mark - SCStreamOutput & SCStreamDelegate

- (void)stream:(SCStream *)stream didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer ofType:(SCStreamOutputType)type {
    (void)stream;
    if (type != SCStreamOutputTypeScreen || atomic_load(&_stopped)) return;
    CFArrayRef attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, false);
    if (!attachments || CFArrayGetCount(attachments) == 0) return;
    NSDictionary *info = (__bridge NSDictionary *)CFArrayGetValueAtIndex(attachments, 0);
    NSNumber *status = info[SCStreamFrameInfoStatus];
    // Skip idle / blank / suspended frames so static windows cost ~0% CPU.
    if (status && status.integerValue != SCFrameStatusComplete) return;

    CVImageBufferRef pb = CMSampleBufferGetImageBuffer(sampleBuffer);
    if (!pb) return;
    IOSurfaceRef surface = CVPixelBufferGetIOSurface(pb);
    if (!surface) return;

    // Zero-copy GPU presentation: retain the pixel buffer backing the IOSurface until replaced on main queue.
    CVPixelBufferRetain(pb);
    __weak BBPinnedOverlay *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        BBPinnedOverlay *strongSelf = weakSelf;
        if (!strongSelf || atomic_load(&strongSelf->_stopped)) {
            CVPixelBufferRelease(pb);
            return;
        }
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        strongSelf->_videoLayer.contents = (__bridge id)surface;
        [CATransaction commit];
        if (strongSelf->_displayedBuffer) {
            CVPixelBufferRelease(strongSelf->_displayedBuffer);
        }
        strongSelf->_displayedBuffer = pb;
        if (!strongSelf->_placeholder.hidden) {
            strongSelf->_placeholder.hidden = YES;
        }
    });
}

- (void)stream:(SCStream *)stream didStopWithError:(NSError *)error {
    (void)stream; (void)error;
    __weak BBPinnedOverlay *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [weakSelf stopAndClose];
    });
}

#pragma mark - Window Resize & Controls

- (void)windowDidResize:(NSNotification *)notification {
    (void)notification;
    if (atomic_load(&_stopped) || !_stream) return;
    [_resizeTimer invalidate];
    __weak BBPinnedOverlay *weakSelf = self;
    _resizeTimer = [NSTimer scheduledTimerWithTimeInterval:0.14 repeats:NO block:^(NSTimer *timer) {
        (void)timer;
        BBPinnedOverlay *strongSelf = weakSelf;
        if (!strongSelf || atomic_load(&strongSelf->_stopped) || !strongSelf->_stream) return;
        SCStreamConfiguration *cfg = [strongSelf streamConfigurationForSize:strongSelf->_panel.contentView.bounds.size];
        [strongSelf->_stream updateConfiguration:cfg completionHandler:nil];
    }];
}

- (void)cycleOpacity:(id)sender {
    (void)sender;
    _opacityStep = (_opacityStep + 1) % 3;
    CGFloat alpha = (_opacityStep == 0) ? 1.0 : ((_opacityStep == 1) ? 0.85 : 0.65);
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
        ctx.duration = 0.14;
        self->_panel.animator.alphaValue = alpha;
    } completionHandler:nil];
}

- (void)focusTargetWindow:(id)sender {
    (void)sender;
    BBCard *card = _card;
    if (!card) return;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
        @autoreleasepool {
            BBSelect(card);
        }
    });
}

- (void)unpinAction:(id)sender {
    (void)sender;
    [self stopAndClose];
}

- (void)stopAndClose {
    if (atomic_exchange(&_stopped, YES)) return;
    [_resizeTimer invalidate];
    _resizeTimer = nil;

    SCStream *stream = _stream;
    _stream = nil;
    if (stream) {
        [stream removeStreamOutput:self type:SCStreamOutputTypeScreen error:nil];
        [stream stopCaptureWithCompletionHandler:^(NSError *err) { (void)err; }];
    }

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _videoLayer.contents = nil;
    [CATransaction commit];

    if (_displayedBuffer) {
        CVPixelBufferRelease(_displayedBuffer);
        _displayedBuffer = NULL;
    }

    _panel.delegate = nil;
    [_panel orderOut:nil];
    _panel = nil;

    void (^cb)(CGWindowID) = _onClosed;
    _onClosed = nil;
    if (cb) cb(_windowID);
}

@end

@implementation BBPinnedWindowManager {
    NSMutableDictionary<NSNumber *, BBPinnedOverlay *> *_overlays;
    void (^_onChange)(void);
}

+ (instancetype)sharedManager {
    static BBPinnedWindowManager *mgr = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ mgr = [BBPinnedWindowManager new]; });
    return mgr;
}

- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    _overlays = [NSMutableDictionary dictionary];
    return self;
}

- (BOOL)isWindowIDPinned:(CGWindowID)windowID {
    return windowID != 0 && _overlays[@(windowID)] != nil;
}

- (NSUInteger)pinnedCount {
    return _overlays.count;
}

- (BBPinToggleResult)togglePinForCard:(BBCard *)card
                              palette:(BBThemePalette *)palette
                               screen:(nullable NSScreen *)screen
                             onChange:(nullable void (^)(void))onChange {
    if (onChange) _onChange = [onChange copy];
    if (!card || card.windowID == 0 || !card.window) {
        return BBPinToggleResultUnavailable;
    }
    NSNumber *key = @(card.windowID);
    BBPinnedOverlay *existing = _overlays[key];
    if (existing) {
        [self unpinWindowID:card.windowID];
        return BBPinToggleResultUnpinned;
    }
    if (!BBHasScreenCapturePermission()) {
        return BBPinToggleResultNeedsPermission;
    }
    if (_overlays.count >= kMaxPinnedOverlays) {
        return BBPinToggleResultLimitReached;
    }

    BBPinnedOverlay *overlay = [[BBPinnedOverlay alloc] initWithCard:card
                                                             palette:palette
                                                              screen:screen
                                                        staggerIndex:_overlays.count];
    __weak BBPinnedWindowManager *weakSelf = self;
    overlay.onClosed = ^(CGWindowID wid) {
        BBPinnedWindowManager *strongSelf = weakSelf;
        if (!strongSelf) return;
        [strongSelf->_overlays removeObjectForKey:@(wid)];
        if (strongSelf->_onChange) strongSelf->_onChange();
    };
    _overlays[key] = overlay;
    [overlay startCapture];
    if (_onChange) _onChange();
    return BBPinToggleResultPinned;
}

- (void)unpinWindowID:(CGWindowID)windowID {
    if (windowID == 0) return;
    BBPinnedOverlay *overlay = _overlays[@(windowID)];
    if (!overlay) return;
    [_overlays removeObjectForKey:@(windowID)];
    [overlay stopAndClose];
    if (_onChange) _onChange();
}

- (void)unpinForTerminatedPID:(pid_t)pid {
    if (pid <= 0 || _overlays.count == 0) return;
    NSMutableArray<NSNumber *> *toClose = [NSMutableArray array];
    for (NSNumber *key in _overlays) {
        if (_overlays[key].targetPID == pid) [toClose addObject:key];
    }
    for (NSNumber *key in toClose) {
        [self unpinWindowID:(CGWindowID)key.unsignedIntValue];
    }
}

- (void)unpinAll {
    NSArray<BBPinnedOverlay *> *all = _overlays.allValues.copy;
    [_overlays removeAllObjects];
    for (BBPinnedOverlay *o in all) {
        [o stopAndClose];
    }
    if (_onChange) _onChange();
}

- (void)applyPalette:(BBThemePalette *)palette {
    for (BBPinnedOverlay *o in _overlays.allValues) {
        [o applyPalette:palette];
    }
}

@end
