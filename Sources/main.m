#import "AppStore.h"
#import "ChromeWindows.h"
#import "NotchReveal.h"
#import "PermissionGuide.h"
#import "PinnedWindow.h"
#import "SettingsStore.h"
#import "WindowPreview.h"
#import <QuartzCore/QuartzCore.h>

@interface BBPanel : NSPanel @end
@implementation BBPanel
- (BOOL)canBecomeKeyWindow { return NO; }
- (BOOL)canBecomeMainWindow { return NO; }
// The reveal is intentionally attached to the physical screen edge, over the menu bar.
- (NSRect)constrainFrameRect:(NSRect)frame toScreen:(NSScreen *)screen { (void)screen; return frame; }
@end

@interface BBActionButton : NSButton @end
@implementation BBActionButton
- (BOOL)acceptsFirstMouse:(NSEvent *)event { (void)event; return YES; }
@end

@interface FlippedRows : NSView @end
@implementation FlippedRows
- (BOOL)isFlipped { return YES; }
@end

@interface BBHotZone : NSObject
@property(nonatomic, weak) NSScreen *screen;
@property(nonatomic, assign) NSRect rect;
@end

@implementation BBHotZone
@end

@interface BBCloseButton : NSView
@property(nonatomic, weak) id target;
@property(nonatomic, assign) SEL action;
@property(nonatomic, strong) BBThemePalette *palette;
@property(nonatomic, assign) BOOL overThumbnail;
@property(nonatomic, assign) BOOL enabled;
- (void)setHoveredState:(BOOL)hovered;
@end

@implementation BBCloseButton {
    NSImageView *_iconView;
    NSTrackingArea *_tracking;
    BOOL _hovered;
    BOOL _pressed;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _enabled = YES;
    self.wantsLayer = YES;
    self.layer.cornerRadius = frame.size.height / 2.0;
    self.layer.masksToBounds = YES;

    _iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(round((frame.size.width - 11.0) / 2.0),
                                                              round((frame.size.height - 11.0) / 2.0),
                                                              11.0, 11.0)];
    static NSImage *closeIcon;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSImage *img = [NSImage imageWithSystemSymbolName:@"xmark" accessibilityDescription:@"Close"];
        closeIcon = [img imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPointSize:9 weight:NSFontWeightBold]];
    });
    _iconView.animates = NO;
    _iconView.image = closeIcon;
    _iconView.imageScaling = NSImageScaleProportionallyDown;
    [self addSubview:_iconView];
    return self;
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

- (void)updateAppearance {
    BBThemePalette *p = _palette;
    if (_pressed) {
        self.layer.backgroundColor = [NSColor colorWithSRGBRed:0.86 green:0.18 blue:0.15 alpha:0.96].CGColor;
        self.layer.borderWidth = 0;
        _iconView.contentTintColor = NSColor.whiteColor;
    } else if (_hovered) {
        self.layer.backgroundColor = [NSColor colorWithSRGBRed:1.00 green:0.27 blue:0.23 alpha:0.90].CGColor;
        self.layer.borderWidth = 0;
        _iconView.contentTintColor = NSColor.whiteColor;
    } else if (_overThumbnail) {
        self.layer.backgroundColor = [NSColor colorWithSRGBRed:0.08 green:0.08 blue:0.10 alpha:0.68].CGColor;
        self.layer.borderWidth = 0.75;
        self.layer.borderColor = [NSColor colorWithWhite:1.0 alpha:0.24].CGColor;
        _iconView.contentTintColor = [NSColor colorWithWhite:1.0 alpha:0.92];
    } else {
        self.layer.backgroundColor = p.pillBackground.CGColor;
        self.layer.borderWidth = 0.5;
        self.layer.borderColor = p.cardBorder.CGColor;
        _iconView.contentTintColor = p.secondaryText;
    }
}

- (void)setPalette:(BBThemePalette *)palette {
    _palette = palette;
    [self updateAppearance];
}

- (void)setOverThumbnail:(BOOL)overThumbnail {
    _overThumbnail = overThumbnail;
    [self updateAppearance];
}

- (void)setHoveredState:(BOOL)hovered {
    if (_hovered == hovered) return;
    _hovered = hovered;
    if (!hovered) _pressed = NO;
    [self updateAppearance];
}

- (void)mouseEntered:(NSEvent *)event { (void)event; [self setHoveredState:YES]; }
- (void)mouseExited:(NSEvent *)event { (void)event; [self setHoveredState:NO]; }

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    if (!_enabled) return;
    _pressed = YES;
    [self updateAppearance];
}

- (void)mouseUp:(NSEvent *)event {
    BOOL wasPressed = _pressed;
    _pressed = NO;
    [self updateAppearance];
    if (!wasPressed || !_enabled) return;
    NSPoint loc = [self convertPoint:event.locationInWindow fromView:nil];
    if (NSPointInRect(loc, self.bounds) && _target && _action) {
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        [_target performSelector:_action withObject:self.superview];
        #pragma clang diagnostic pop
    }
}

@end

@interface BBPinButton : NSView
@property(nonatomic, weak) id target;
@property(nonatomic, assign) SEL action;
@property(nonatomic, strong) BBThemePalette *palette;
@property(nonatomic, assign) BOOL overThumbnail;
@property(nonatomic, assign) BOOL pinned;
- (void)setHoveredState:(BOOL)hovered;
@end

@implementation BBPinButton {
    NSImageView *_iconView;
    NSTrackingArea *_tracking;
    BOOL _hovered;
    BOOL _pressed;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.wantsLayer = YES;
    self.layer.cornerRadius = frame.size.height / 2.0;
    self.layer.masksToBounds = YES;

    _iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(round((frame.size.width - 11.0) / 2.0),
                                                              round((frame.size.height - 11.0) / 2.0),
                                                              11.0, 11.0)];
    _iconView.imageScaling = NSImageScaleProportionallyDown;
    [self addSubview:_iconView];
    [self updateAppearance];
    return self;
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

- (void)updateAppearance {
    BBThemePalette *p = _palette ?: [BBSettingsStore.sharedStore resolvedPalette];
    NSString *sym = _pinned ? @"pin.fill" : @"pin";
    NSImage *img = [NSImage imageWithSystemSymbolName:sym accessibilityDescription:@"Pin"];
    NSImageSymbolConfiguration *cfg = [NSImageSymbolConfiguration configurationWithPointSize:9.0 weight:NSFontWeightSemibold];
    _iconView.image = [img imageWithSymbolConfiguration:cfg];

    if (_pinned) {
        if (_overThumbnail) {
            self.layer.backgroundColor = p.activeBadgeBackground.CGColor;
            self.layer.borderWidth = 0.75;
            self.layer.borderColor = [NSColor colorWithWhite:1.0 alpha:0.30].CGColor;
            _iconView.contentTintColor = p.activeBadgeText;
        } else {
            self.layer.backgroundColor = p.pinBackground.CGColor;
            self.layer.borderWidth = 0.85;
            self.layer.borderColor = p.pinBorder.CGColor;
            _iconView.contentTintColor = p.pinTint;
        }
    } else if (_pressed || _hovered) {
        if (_overThumbnail) {
            self.layer.backgroundColor = [NSColor colorWithSRGBRed:0.12 green:0.12 blue:0.16 alpha:0.86].CGColor;
            self.layer.borderWidth = 0.85;
            self.layer.borderColor = p.pinBorder.CGColor;
            _iconView.contentTintColor = p.pinTint;
        } else {
            self.layer.backgroundColor = p.pinBackground.CGColor;
            self.layer.borderWidth = 0.85;
            self.layer.borderColor = p.pinBorder.CGColor;
            _iconView.contentTintColor = p.pinTint;
        }
    } else if (_overThumbnail) {
        self.layer.backgroundColor = [NSColor colorWithSRGBRed:0.08 green:0.08 blue:0.10 alpha:0.68].CGColor;
        self.layer.borderWidth = 0.75;
        self.layer.borderColor = [NSColor colorWithWhite:1.0 alpha:0.24].CGColor;
        _iconView.contentTintColor = [NSColor colorWithWhite:1.0 alpha:0.92];
    } else {
        self.layer.backgroundColor = p.pillBackground.CGColor;
        self.layer.borderWidth = 0.5;
        self.layer.borderColor = p.cardBorder.CGColor;
        _iconView.contentTintColor = p.secondaryText;
    }
}

- (void)setPalette:(BBThemePalette *)palette {
    _palette = palette;
    [self updateAppearance];
}

- (void)setOverThumbnail:(BOOL)overThumbnail {
    _overThumbnail = overThumbnail;
    [self updateAppearance];
}

- (void)setPinned:(BOOL)pinned {
    if (_pinned == pinned) return;
    _pinned = pinned;
    [self updateAppearance];
}

- (void)setHoveredState:(BOOL)hovered {
    if (_hovered == hovered) return;
    _hovered = hovered;
    if (!hovered) _pressed = NO;
    [self updateAppearance];
}

- (void)mouseEntered:(NSEvent *)event { (void)event; [self setHoveredState:YES]; }
- (void)mouseExited:(NSEvent *)event { (void)event; [self setHoveredState:NO]; }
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
        [_target performSelector:_action withObject:self.superview];
        #pragma clang diagnostic pop
    }
}

@end

@class BBInteractiveRow;

@protocol BBRowDragDelegate <NSObject>
- (BOOL)rowCanBeginDrag:(BBInteractiveRow *)row;
- (void)rowDidBeginDrag:(BBInteractiveRow *)row event:(NSEvent *)event;
- (void)rowDidContinueDrag:(BBInteractiveRow *)row event:(NSEvent *)event;
- (void)rowDidEndDrag:(BBInteractiveRow *)row cancelled:(BOOL)cancelled;
@end

@interface BBInteractiveRow : NSView
@property(nonatomic, strong) BBCard *card;
@property(nonatomic, strong) BBManageItem *manageItem;
@property(nonatomic, strong) BBThemePalette *palette;
@property(nonatomic, assign) NSUInteger cardIndex;
@property(nonatomic, assign) BOOL activeStyle;
@property(nonatomic, assign) BOOL hovered;
@property(nonatomic, assign) BOOL dragging;
@property(nonatomic, weak) id clickTarget;
@property(nonatomic, assign) SEL clickAction;
@property(nonatomic, weak) id<BBRowDragDelegate> dragDelegate;
@property(nonatomic, weak) BBCloseButton *closeButton;
@property(nonatomic, weak) BBPinButton *pinButton;
@property(nonatomic, assign) NSRect pinIdleFrame;
@property(nonatomic, assign) NSRect pinHoverFrame;
@property(nonatomic, weak) NSView *hoverFadeOutView;
@property(nonatomic, weak) NSView *previewBox;
@property(nonatomic, weak) NSImageView *previewPlaceholder;
- (void)setHoveredState:(BOOL)hovered animated:(BOOL)animated;
- (void)cancelDragVisuals;
@end

@implementation BBInteractiveRow {
    NSTrackingArea *_tracking;
    BOOL _pressed;
    BOOL _dragStarted;
    NSPoint _mouseDownScreenPt;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.wantsLayer = YES;
    self.layer.cornerRadius = 10;
    return self;
}

- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)event { (void)event; return YES; }

- (NSView *)hitTest:(NSPoint)point {
    NSPoint local = [self convertPoint:point fromView:self.superview];
    if (!NSPointInRect(local, self.bounds)) return nil;
    if (_closeButton && _closeButton.alphaValue > 0.05) {
        NSPoint closeLocal = [_closeButton convertPoint:local fromView:self];
        if (NSPointInRect(closeLocal, _closeButton.bounds)) {
            return _closeButton;
        }
    }
    if (_pinButton && _pinButton.alphaValue > 0.05) {
        NSPoint pinLocal = [_pinButton convertPoint:local fromView:self];
        if (NSPointInRect(pinLocal, _pinButton.bounds)) {
            return _pinButton;
        }
    }
    return self;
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
    BBThemePalette *p = _palette;
    if (_dragging) {
        self.layer.backgroundColor = (_activeStyle ? p.activeCardBackground : p.cardHoverBackground).CGColor;
        self.layer.borderWidth = 1.25;
        self.layer.borderColor = (_activeStyle ? p.activeCardBorder : (p.cardHoverBorder ?: p.cardBorder)).CGColor;
        self.layer.shadowColor = NSColor.blackColor.CGColor;
        self.layer.shadowOpacity = p.isDark ? 0.44f : 0.22f;
        self.layer.shadowRadius = 10.0;
        self.layer.shadowOffset = CGSizeMake(0, -4);
        return;
    }
    self.layer.shadowOpacity = 0.0f;
    if (_pressed) {
        self.layer.backgroundColor = p.cardPressedBackground.CGColor;
    } else if (_hovered) {
        self.layer.backgroundColor = p.cardHoverBackground.CGColor;
    } else if (_activeStyle) {
        self.layer.backgroundColor = p.activeCardBackground.CGColor;
    } else {
        self.layer.backgroundColor = p.cardBackground.CGColor;
    }
    if (_activeStyle) {
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = p.activeCardBorder.CGColor;
    } else if (_hovered || _pressed) {
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = (p.cardHoverBorder ?: p.cardBorder).CGColor;
    } else {
        self.layer.borderWidth = 0.75;
        self.layer.borderColor = p.cardBorder.CGColor;
    }
}

- (void)cancelDragVisuals {
    _pressed = NO;
    _dragStarted = NO;
    _dragging = NO;
    self.alphaValue = 1.0;
    [self updateAppearance];
}

- (void)setHoveredState:(BOOL)hovered animated:(BOOL)animated {
    if (_dragging) return;
    if (_hovered == hovered) return;
    _hovered = hovered;
    if (!hovered) {
        _pressed = NO;
        if (_closeButton) [_closeButton setHoveredState:NO];
        if (_pinButton) [_pinButton setHoveredState:NO];
    }
    [self updateAppearance];
    [self updateHoverControlsAnimated:animated];
}

- (void)updateHoverControlsAnimated:(BOOL)animated {
    if (!_closeButton && !_pinButton && !_hoverFadeOutView) return;
    CGFloat closeAlpha = _hovered ? 1.0 : 0.0;
    CGFloat badgeAlpha = _hovered ? 0.0 : 1.0;
    CGFloat pinAlpha = (_hovered || _pinButton.pinned) ? 1.0 : 0.0;
    NSRect pinTarget = (_hovered && !NSIsEmptyRect(_pinHoverFrame)) ? _pinHoverFrame : _pinIdleFrame;
    if (animated) {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
            ctx.duration = 0.11;
            if (self->_closeButton) self->_closeButton.animator.alphaValue = closeAlpha;
            if (self->_hoverFadeOutView) self->_hoverFadeOutView.animator.alphaValue = badgeAlpha;
            if (self->_pinButton) {
                self->_pinButton.animator.alphaValue = pinAlpha;
                if (!NSIsEmptyRect(pinTarget)) self->_pinButton.animator.frame = pinTarget;
            }
        } completionHandler:nil];
    } else {
        if (_closeButton) _closeButton.alphaValue = closeAlpha;
        if (_hoverFadeOutView) _hoverFadeOutView.alphaValue = badgeAlpha;
        if (_pinButton) {
            _pinButton.alphaValue = pinAlpha;
            if (!NSIsEmptyRect(pinTarget)) _pinButton.frame = pinTarget;
        }
    }
}

- (void)setPalette:(BBThemePalette *)palette {
    _palette = palette;
    if (_closeButton) _closeButton.palette = palette;
    if (_pinButton) _pinButton.palette = palette;
    [self updateAppearance];
}

- (void)setActiveStyle:(BOOL)activeStyle {
    _activeStyle = activeStyle;
    [self updateAppearance];
}

- (void)mouseEntered:(NSEvent *)event {
    (void)event;
    [self setHoveredState:YES animated:YES];
}

- (void)mouseExited:(NSEvent *)event {
    (void)event;
    [self setHoveredState:NO animated:YES];
}

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    _pressed = YES;
    _dragStarted = NO;
    _mouseDownScreenPt = NSEvent.mouseLocation;
    [self updateAppearance];
}

- (void)mouseDragged:(NSEvent *)event {
    if (!_pressed || !_dragDelegate) return;
    if (!_dragStarted) {
        NSPoint cur = NSEvent.mouseLocation;
        if (hypot(cur.x - _mouseDownScreenPt.x, cur.y - _mouseDownScreenPt.y) < 5.0) return;
        if (![_dragDelegate rowCanBeginDrag:self]) return;
        _dragStarted = YES;
        _dragging = YES;
        if (_closeButton) _closeButton.alphaValue = 0.0;
        if (_hoverFadeOutView) _hoverFadeOutView.alphaValue = 1.0;
        [self updateAppearance];
        [_dragDelegate rowDidBeginDrag:self event:event];
    }
    if (_dragStarted) {
        [_dragDelegate rowDidContinueDrag:self event:event];
    }
}

- (void)mouseUp:(NSEvent *)event {
    BOOL wasPressed = _pressed;
    BOOL wasDragging = _dragStarted;
    _pressed = NO;
    _dragStarted = NO;
    _dragging = NO;
    [self updateAppearance];
    if (wasDragging) {
        [_dragDelegate rowDidEndDrag:self cancelled:NO];
        return;
    }
    if (!wasPressed) return;
    NSPoint loc = [self convertPoint:event.locationInWindow fromView:nil];
    if (NSPointInRect(loc, self.bounds) && _clickTarget && _clickAction) {
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        [_clickTarget performSelector:_clickAction withObject:self];
        #pragma clang diagnostic pop
    }
}

@end

static void stylePillButton(NSButton *btn, NSString *title, NSColor *bgColor, NSColor *textColor) {
    NSMutableParagraphStyle *para = [NSMutableParagraphStyle new];
    para.alignment = NSTextAlignmentCenter;
    btn.image = nil;
    btn.attributedTitle = [[NSAttributedString alloc] initWithString:title ?: @"" attributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:11.5 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName: textColor ?: NSColor.whiteColor,
        NSParagraphStyleAttributeName: para
    }];
    btn.layer.backgroundColor = bgColor.CGColor;
}

static void styleIconPillButton(NSButton *btn, NSString *symbolName, NSString *tooltip, NSColor *bgColor, NSColor *tintColor) {
    btn.attributedTitle = [[NSAttributedString alloc] initWithString:@""];
    NSImage *img = [NSImage imageWithSystemSymbolName:symbolName accessibilityDescription:tooltip];
    NSImageSymbolConfiguration *cfg = [NSImageSymbolConfiguration configurationWithPointSize:12 weight:NSFontWeightMedium];
    btn.image = [img imageWithSymbolConfiguration:cfg];
    btn.imagePosition = NSImageOnly;
    btn.contentTintColor = tintColor ?: NSColor.whiteColor;
    btn.toolTip = tooltip;
    btn.layer.backgroundColor = bgColor.CGColor;
}

static NSTextField *makeLabel(NSString *text, CGFloat size, NSFontWeight weight, NSColor *color) {
    NSTextField *label = [NSTextField labelWithString:text ?: @""];
    label.font = [NSFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.maximumNumberOfLines = 1;
    label.cell.truncatesLastVisibleLine = YES;
    label.editable = NO;
    label.selectable = NO;
    label.bordered = NO;
    label.drawsBackground = NO;
    return label;
}

static NSString * const kBarBarGitHubURL = @"https://github.com/vince2wen/BarBar";

@interface App : NSObject <NSApplicationDelegate, NSMenuDelegate, BBRowDragDelegate> @end
@implementation App {
    BBPanel *_panel;
    NSStatusItem *_status;
    NSMenu *_statusMenu;
    BBNotchRevealView *_drawer;
    NSView *_tintView;
    NSScrollView *_scroll;
    FlippedRows *_rows;
    NSTextField *_heading;
    NSTextField *_empty;
    NSTextField *_toast;
    NSView *_scBanner;
    NSTextField *_scBannerLabel;
    BBActionButton *_scBannerBtn;
    NSView *_modeSwitchWrap;
    BBActionButton *_listModeBtn;
    BBActionButton *_gridModeBtn;
    BBActionButton *_panelPinBtn;
    BBActionButton *_manageBtn;
    BBActionButton *_permissionBtn;
    NSView *_starBar;
    NSView *_starDivider;
    BBActionButton *_starActionBtn;
    BBActionButton *_starDismissBtn;

    NSScreen *_screen;
    NSScreen *_hotPendingScreen;
    NSArray<BBHotZone *> *_hotZones;
    NSTimer *_idleCleanupTimer;
    NSTimeInterval _hotEnteredAt;
    NSArray<BBCard *> *_cards;
    NSArray<BBCard *> *_prefetchedCards;
    NSString *_prefetchedMessage;
    NSTimeInterval _prefetchedAt;
    NSArray<BBManageItem *> *_manageItems;
    NSTimeInterval _outside;
    NSTimeInterval _refresh;
    NSTimeInterval _toastUntil;
    BOOL _busy;
    BOOL _selecting;
    BOOL _viewportRefreshQueued;
    NSRange _mountedCardRange;
    NSUInteger _cardColumns;
    CGFloat _cardStride;
    CGFloat _cardSlotW;
    CGFloat _cardSlotH;
    CGFloat _cardGapX;
    CGFloat _cardTopOffset;
    BBDisplayMode _cardDisplayMode;
    BBThemePalette *_cardPalette;
    CGFloat _cardPrimaryFont;
    CGFloat _cardSubFont;
    BBInteractiveRow *_draggingRow;
    NSMutableArray<BBInteractiveRow *> *_dragOrderedRows;
    NSUInteger _dragSourceIndex;
    NSUInteger _dragCurrentIndex;
    NSPoint _dragGrabOffset;
    NSArray<BBCard *> *_dragInitialCards;
    BOOL _prefetching;
    BOOL _animatingRemoval;
    BOOL _suppress;
    BOOL _managing;
    BOOL _panelPinned;
    BOOL _expanding;
    BOOL _collapsing;
    BOOL _menuOpen;
    BOOL _inModal;
    NSUInteger _generation;
    NSUInteger _animGeneration;
    NSUInteger _prefetchGen;
    NSRect _targetFrame;
}

static NSTimeInterval now(void) { return NSProcessInfo.processInfo.systemUptime; }

- (void)applicationDidFinishLaunching:(NSNotification *)n {
    (void)n;
    _status = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    _status.button.image = [NSImage imageWithSystemSymbolName:@"rectangle.stack" accessibilityDescription:@"BarBar"];
    _status.button.toolTip = BBStr(@"BarBar · 悬停在屏幕顶部中央快速切换窗口", @"BarBar · Hover at top center to switch windows");

    _statusMenu = [NSMenu new];
    _statusMenu.delegate = self;
    _status.menu = _statusMenu;

    _panel = [[BBPanel alloc] initWithContentRect:NSMakeRect(0, 0, 360, 110)
                                        styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                          backing:NSBackingStoreBuffered
                                            defer:NO];
    _panel.title = @"BarBar";
    _panel.level = NSStatusWindowLevel + 1;
    _panel.hidesOnDeactivate = NO;
    _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                                NSWindowCollectionBehaviorFullScreenAuxiliary |
                                NSWindowCollectionBehaviorIgnoresCycle;
    _panel.opaque = NO;
    _panel.backgroundColor = NSColor.clearColor;
    _panel.hasShadow = NO;
    _panel.animationBehavior = NSWindowAnimationBehaviorNone;

    _drawer = [[BBNotchRevealView alloc] initWithFrame:_panel.contentView.bounds];
    _drawer.shadowPadding = 32.0;
    _panel.contentView = _drawer;

    _tintView = [[NSView alloc] initWithFrame:_drawer.surface.bounds];
    _tintView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _tintView.wantsLayer = YES;
    NSView *lowestSurfaceSub = _drawer.surface.subviews.firstObject;
    if (lowestSurfaceSub) {
        [_drawer.surface addSubview:_tintView positioned:NSWindowBelow relativeTo:lowestSurfaceSub];
    } else {
        [_drawer.surface addSubview:_tintView];
    }

    BBThemePalette *initPalette = [BBSettingsStore.sharedStore resolvedPalette];

    _heading = makeLabel(@"BarBar", 14, NSFontWeightSemibold, initPalette.headingText);
    [_drawer.content addSubview:_heading];

    _modeSwitchWrap = [[NSView alloc] initWithFrame:NSZeroRect];
    _modeSwitchWrap.wantsLayer = YES;
    _modeSwitchWrap.layer.cornerRadius = 7;
    [_drawer.content addSubview:_modeSwitchWrap];

    _listModeBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _listModeBtn.bordered = NO;
    _listModeBtn.wantsLayer = YES;
    _listModeBtn.layer.cornerRadius = 5.5;
    _listModeBtn.target = self;
    _listModeBtn.action = @selector(selectListModeFromPanel:);
    [_modeSwitchWrap addSubview:_listModeBtn];

    _gridModeBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _gridModeBtn.bordered = NO;
    _gridModeBtn.wantsLayer = YES;
    _gridModeBtn.layer.cornerRadius = 5.5;
    _gridModeBtn.target = self;
    _gridModeBtn.action = @selector(selectGridModeFromPanel:);
    [_modeSwitchWrap addSubview:_gridModeBtn];

    _panelPinBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _panelPinBtn.bordered = NO;
    _panelPinBtn.wantsLayer = YES;
    _panelPinBtn.layer.cornerRadius = 7;
    _panelPinBtn.target = self;
    _panelPinBtn.action = @selector(togglePanelPin:);
    [_drawer.content addSubview:_panelPinBtn];

    _manageBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _manageBtn.bordered = NO;
    _manageBtn.wantsLayer = YES;
    _manageBtn.layer.cornerRadius = 7;
    stylePillButton(_manageBtn, @"管理 App", initPalette.pillBackground, initPalette.pillText);
    _manageBtn.target = self;
    _manageBtn.action = @selector(toggleManageMode:);
    [_drawer.content addSubview:_manageBtn];

    // Screen Recording inline banner (shown in Grid mode when permission not yet granted)
    _scBanner = [[NSView alloc] initWithFrame:NSZeroRect];
    _scBanner.wantsLayer = YES;
    _scBanner.layer.cornerRadius = 8;
    _scBanner.layer.borderWidth = 1;
    _scBanner.hidden = YES;
    _scBannerLabel = makeLabel(BBStr(@"开启「屏幕录制」权限即可显示真实窗口画面", @"Enable Screen Recording for live window previews"),
                               11.5, NSFontWeightMedium, initPalette.bannerText);
    [_scBanner addSubview:_scBannerLabel];
    _scBannerBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _scBannerBtn.bordered = NO;
    _scBannerBtn.wantsLayer = YES;
    _scBannerBtn.layer.cornerRadius = 6;
    stylePillButton(_scBannerBtn, BBStr(@"去授权…", @"Enable…"), initPalette.doneButtonBackground, initPalette.doneButtonText);
    _scBannerBtn.target = self;
    _scBannerBtn.action = @selector(openScreenRecordingGuide:);
    [_scBanner addSubview:_scBannerBtn];
    [_drawer.content addSubview:_scBanner];

    _empty = [NSTextField wrappingLabelWithString:BBStr(@"正在读取窗口…", @"Loading windows…")];
    _empty.font = [NSFont systemFontOfSize:12];
    _empty.textColor = initPalette.secondaryText;
    [_drawer.content addSubview:_empty];

    _toast = makeLabel(@"", 11.5, NSFontWeightMedium, initPalette.toastText);
    _toast.hidden = YES;
    [_drawer.content addSubview:_toast];

    _permissionBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _permissionBtn.bordered = NO;
    _permissionBtn.wantsLayer = YES;
    _permissionBtn.layer.cornerRadius = 8;
    stylePillButton(_permissionBtn, BBStr(@"打开权限引导（支持拖入设置）…", @"Open Permission Guide…"), initPalette.doneButtonBackground, initPalette.doneButtonText);
    _permissionBtn.target = self;
    _permissionBtn.action = @selector(openAccessibilityGuide:);
    [_drawer.content addSubview:_permissionBtn];

    _starBar = [[NSView alloc] initWithFrame:NSZeroRect];
    _starBar.wantsLayer = YES;
    _starDivider = [[NSView alloc] initWithFrame:NSZeroRect];
    _starDivider.wantsLayer = YES;
    [_starBar addSubview:_starDivider];

    _starActionBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _starActionBtn.bordered = NO;
    _starActionBtn.wantsLayer = YES;
    _starActionBtn.layer.cornerRadius = 6;
    _starActionBtn.imagePosition = NSImageLeft;
    _starActionBtn.target = self;
    _starActionBtn.action = @selector(openGitHubStarFromPanel:);
    [_starBar addSubview:_starActionBtn];

    _starDismissBtn = [[BBActionButton alloc] initWithFrame:NSZeroRect];
    _starDismissBtn.bordered = NO;
    _starDismissBtn.wantsLayer = YES;
    _starDismissBtn.layer.cornerRadius = 5;
    _starDismissBtn.target = self;
    _starDismissBtn.action = @selector(dismissGitHubStarPrompt:);
    [_starBar addSubview:_starDismissBtn];
    [_drawer.content addSubview:_starBar];

    [self applyPanelTheme:initPalette];

    _scroll = [NSScrollView new];
    _scroll.drawsBackground = NO;
    _scroll.hasVerticalScroller = YES;
    _scroll.autohidesScrollers = YES;
    _rows = [FlippedRows new];
    _scroll.documentView = _rows;
    [_drawer.content addSubview:_scroll];
    _scroll.contentView.postsBoundsChangedNotifications = YES;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(cardViewportChanged:)
                                               name:NSViewBoundsDidChangeNotification object:_scroll.contentView];

    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self
                                                       selector:@selector(workspaceAppActivated:)
                                                           name:NSWorkspaceDidActivateApplicationNotification
                                                         object:nil];
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self
                                                       selector:@selector(workspaceAppTerminated:)
                                                           name:NSWorkspaceDidTerminateApplicationNotification
                                                         object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self
                                           selector:@selector(settingsDidChange:)
                                               name:BBSettingsDidChangeNotification
                                             object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self
                                           selector:@selector(screensDidChange:)
                                               name:NSApplicationDidChangeScreenParametersNotification
                                             object:nil];
    [NSDistributedNotificationCenter.defaultCenter addObserver:self
                                                      selector:@selector(systemAppearanceDidChange:)
                                                          name:@"AppleInterfaceThemeChangedNotification"
                                                        object:nil];
    [NSApp addObserver:self forKeyPath:@"effectiveAppearance" options:0 context:NULL];

    [self rebuildHotZones];
    [self recordIfTrackedApplication:NSWorkspace.sharedWorkspace.frontmostApplication];

    NSTimer *timer = [NSTimer timerWithTimeInterval:0.05 target:self selector:@selector(tick:) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];

    if (!AXIsProcessTrusted()) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (!AXIsProcessTrusted()) {
                [BBPermissionGuide.sharedGuide showWithFocus:BBPermissionFocusAccessibility autoOpenSettings:NO];
            }
        });
    }
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)flag {
    (void)sender;
    (void)flag;
    if (_inModal || _menuOpen) return NO;
    NSPoint p = NSEvent.mouseLocation;
    NSScreen *target = nil;
    for (NSScreen *s in NSScreen.screens) {
        if (NSPointInRect(p, s.frame) && [BBSettingsStore.sharedStore isScreenEnabled:s]) {
            target = s;
            break;
        }
    }
    if (!target) target = [self fallbackScreenForMenu];
    if (target) {
        _suppress = NO;
        [self show:target managing:NO animated:YES];
        _outside = now() + 2.0;
    }
    return NO;
}

- (void)applyPanelTheme:(BBThemePalette *)palette {
    _drawer.surface.material = palette.material;
    _drawer.surface.appearance = [NSAppearance appearanceNamed:(palette.isDark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua)];
    _drawer.surface.layer.borderColor = (_panelPinned ? palette.pinBorder : palette.panelBorder).CGColor;
    _drawer.darkShadow = palette.isDark;
    _tintView.layer.backgroundColor = palette.panelTint.CGColor;
    _heading.textColor = palette.headingText;
    _empty.textColor = palette.secondaryText;
    _toast.textColor = palette.toastText;
    [self updatePanelPinAppearance:palette];
    [BBPinnedWindowManager.sharedManager applyPalette:palette];
    _scBanner.layer.backgroundColor = palette.bannerBackground.CGColor;
    _scBanner.layer.borderColor = palette.bannerBorder.CGColor;
    _scBannerLabel.stringValue = BBStr(@"开启「屏幕录制」权限即可显示真实窗口画面", @"Enable Screen Recording for live window previews");
    _scBannerLabel.textColor = palette.bannerText;
    stylePillButton(_scBannerBtn, BBStr(@"去授权…", @"Enable…"), palette.doneButtonBackground, palette.doneButtonText);
    stylePillButton(_permissionBtn, BBStr(@"打开权限引导（支持拖入设置）…", @"Open Permission Guide…"), palette.doneButtonBackground, palette.doneButtonText);
    _status.button.toolTip = BBStr(@"BarBar · 悬停在屏幕顶部中央快速切换窗口", @"BarBar · Hover at top center to switch windows");

    _modeSwitchWrap.layer.backgroundColor = palette.pillBackground.CGColor;
    [self updateModeSwitchAppearance:palette];

    _starDivider.layer.backgroundColor = palette.cardBorder.CGColor;
    NSImage *starImg = [NSImage imageWithSystemSymbolName:@"star.fill" accessibilityDescription:@"Star"];
    NSImageSymbolConfiguration *starCfg = [NSImageSymbolConfiguration configurationWithPointSize:10.5 weight:NSFontWeightSemibold];
    _starActionBtn.image = [starImg imageWithSymbolConfiguration:starCfg];
    _starActionBtn.contentTintColor = [NSColor colorWithSRGBRed:0.96 green:0.65 blue:0.14 alpha:1.0];
    NSMutableParagraphStyle *starPara = [NSMutableParagraphStyle new];
    starPara.alignment = NSTextAlignmentCenter;
    NSString *starLabel = BBStr(@" 喜欢 BarBar？去 GitHub 点个 Star 吧 →", @" Enjoying BarBar? Star on GitHub →");
    _starActionBtn.attributedTitle = [[NSAttributedString alloc] initWithString:starLabel attributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:11.0 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName: palette.secondaryText,
        NSParagraphStyleAttributeName: starPara
    }];
    _starActionBtn.toolTip = kBarBarGitHubURL;

    NSImage *xImg = [NSImage imageWithSystemSymbolName:@"xmark" accessibilityDescription:@"Dismiss"];
    NSImageSymbolConfiguration *xCfg = [NSImageSymbolConfiguration configurationWithPointSize:8.5 weight:NSFontWeightSemibold];
    _starDismissBtn.image = [xImg imageWithSymbolConfiguration:xCfg];
    _starDismissBtn.imagePosition = NSImageOnly;
    _starDismissBtn.contentTintColor = palette.secondaryText;
    _starDismissBtn.toolTip = BBStr(@"不再显示", @"Dismiss");
}

- (void)updatePanelPinAppearance:(BBThemePalette *)palette {
    if (!_panelPinBtn) return;
    BBThemePalette *p = palette ?: [BBSettingsStore.sharedStore resolvedPalette];
    NSString *sym = _panelPinned ? @"pin.fill" : @"pin";
    NSString *tip = _panelPinned
        ? BBStr(@"BarBar 已置顶锁定 · 点击恢复自动收起", @"BarBar Pinned · Click to Auto-Hide")
        : BBStr(@"置顶固定 BarBar 面板（移出不收起）", @"Pin BarBar Open (Stay on Top)");
    styleIconPillButton(_panelPinBtn, sym, tip,
                        _panelPinned ? p.pinBackground : p.pillBackground,
                        _panelPinned ? p.pinTint : p.secondaryText);
    _panelPinBtn.layer.borderWidth = _panelPinned ? 1.0 : 0.0;
    _panelPinBtn.layer.borderColor = _panelPinned ? p.pinBorder.CGColor : NSColor.clearColor.CGColor;
    _drawer.surface.layer.borderColor = (_panelPinned ? p.pinBorder : p.panelBorder).CGColor;
}

- (void)togglePanelPin:(id)sender {
    (void)sender;
    _panelPinned = !_panelPinned;
    _outside = 0;
    [self updatePanelPinAppearance:[BBSettingsStore.sharedStore resolvedPalette]];
}

- (void)updateModeSwitchAppearance:(BBThemePalette *)palette {
    BOOL isGrid = (BBSettingsStore.sharedStore.displayMode == BBDisplayModeGrid);
    NSColor *activeBg = palette.isDark
        ? [NSColor colorWithWhite:1.0 alpha:0.18]
        : [NSColor colorWithWhite:1.0 alpha:0.92];
    styleIconPillButton(_listModeBtn,
                        @"list.bullet",
                        BBStr(@"列表模式", @"List Mode"),
                        isGrid ? NSColor.clearColor : activeBg,
                        isGrid ? palette.secondaryText : palette.primaryText);
    styleIconPillButton(_gridModeBtn,
                        @"square.grid.2x2",
                        BBStr(@"横向卡片（带画面）", @"Horizontal Cards"),
                        isGrid ? activeBg : NSColor.clearColor,
                        isGrid ? palette.primaryText : palette.secondaryText);
}

- (void)systemAppearanceDidChange:(NSNotification *)note {
    (void)note;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self refreshThemeIfNeeded];
    });
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    (void)object; (void)change; (void)context;
    if ([keyPath isEqualToString:@"effectiveAppearance"]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshThemeIfNeeded];
        });
    }
}

- (void)refreshThemeIfNeeded {
    BBThemePalette *palette = [BBSettingsStore.sharedStore resolvedPalette];
    [self applyPanelTheme:palette];
    if (!_panel.visible) return;
    if (_managing) [self renderManageView];
    else [self renderCards:_cards ?: @[] message:_empty.stringValue];
}

- (void)rebuildHotZones {
    BBSettingsStore *settings = BBSettingsStore.sharedStore;
    NSMutableArray<BBHotZone *> *zones = [NSMutableArray array];
    for (NSScreen *s in NSScreen.screens) {
        if (![settings isScreenEnabled:s]) continue;
        NSSize trig = [settings resolvedTriggerSizeForScreen:s];
        BBHotZone *z = [BBHotZone new];
        z.screen = s;
        z.rect = BBHoverTriggerRect(s.frame, trig.width, trig.height);
        [zones addObject:z];
    }
    _hotZones = zones;
}

- (void)screensDidChange:(NSNotification *)note {
    (void)note;
    [self rebuildHotZones];
}

- (void)recordIfTrackedApplication:(NSRunningApplication *)app {
    if (!app || app.terminated) return;
    for (BBAppEntry *e in [BBAppStore.sharedStore entries]) {
        if (!e.isChrome && BBEntryMatchesRunningApplication(e, app)) {
            BBRecordActiveApplication(app);
            return;
        }
    }
}

- (void)workspaceAppTerminated:(NSNotification *)note {
    NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
    if (!app) return;
    pid_t pid = app.processIdentifier;
    BBRemoveTerminatedPID(pid);
    [BBPinnedWindowManager.sharedManager unpinForTerminatedPID:pid];
    if (_cards.count > 0) {
        NSMutableArray<BBCard *> *kept = [NSMutableArray arrayWithCapacity:_cards.count];
        for (BBCard *c in _cards) {
            if (!c.app || c.app.processIdentifier != pid) [kept addObject:c];
        }
        if (kept.count != _cards.count) {
            // While visible, _cards describes the actual rows. If we prune only the
            // array, refresh sees no difference and leaves the quit app on screen.
            if (_panel.visible && !_managing) [self refresh];
            else _cards = kept;
        }
    }
    if (_prefetchedCards.count > 0) {
        NSMutableArray<BBCard *> *kept = [NSMutableArray arrayWithCapacity:_prefetchedCards.count];
        for (BBCard *c in _prefetchedCards) {
            if (!c.app || c.app.processIdentifier != pid) [kept addObject:c];
        }
        _prefetchedCards = kept;
    }
}

#pragma mark - Status Bar Menu (NotchNotes Style)

- (void)menuWillOpen:(NSMenu *)menu {
    if (menu == _statusMenu) _menuOpen = YES;
}

- (void)menuDidClose:(NSMenu *)menu {
    if (menu == _statusMenu) _menuOpen = NO;
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    if (menu != _statusMenu) return;
    [menu removeAllItems];

    BBSettingsStore *s = BBSettingsStore.sharedStore;

    NSMenuItem *showItem = [menu addItemWithTitle:BBStr(@"显示切换面板", @"Show Switcher") action:@selector(showFromMenu:) keyEquivalent:@""];
    showItem.target = self;
    NSMenuItem *manageItem = [menu addItemWithTitle:BBStr(@"管理 App…", @"Manage Apps…") action:@selector(openManageFromMenu:) keyEquivalent:@""];
    manageItem.target = self;
    NSMenuItem *permItem = [menu addItemWithTitle:BBStr(@"权限引导…", @"Permissions…") action:@selector(openPermissionGuideFromMenu:) keyEquivalent:@""];
    permItem.target = self;

    NSUInteger pinnedCount = [BBPinnedWindowManager.sharedManager pinnedCount];
    if (pinnedCount > 0) {
        NSString *unpinTitle = [NSString stringWithFormat:BBStr(@"取消全部窗口置顶（%lu）", @"Unpin All Windows (%lu)"), (unsigned long)pinnedCount];
        NSMenuItem *unpinAllItem = [menu addItemWithTitle:unpinTitle action:@selector(unpinAllWindowsFromMenu:) keyEquivalent:@""];
        unpinAllItem.target = self;
    }

    [menu addItem:NSMenuItem.separatorItem];

    // 1. 展示模式
    NSMenuItem *modeMenuItem = [menu addItemWithTitle:BBStr(@"展示模式", @"Display Mode") action:nil keyEquivalent:@""];
    NSMenu *modeSub = [[NSMenu alloc] initWithTitle:modeMenuItem.title];
    NSMenuItem *listMode = [modeSub addItemWithTitle:BBStr(@"列表（文字与标题）", @"List (Titles)") action:@selector(selectListMode:) keyEquivalent:@""];
    listMode.target = self;
    listMode.state = (s.displayMode == BBDisplayModeList) ? NSControlStateValueOn : NSControlStateValueOff;
    NSMenuItem *gridMode = [modeSub addItemWithTitle:BBStr(@"横向卡片（画面 + 标题）", @"Horizontal Cards (Previews)") action:@selector(selectGridMode:) keyEquivalent:@""];
    gridMode.target = self;
    gridMode.state = (s.displayMode == BBDisplayModeGrid) ? NSControlStateValueOn : NSControlStateValueOff;
    modeMenuItem.submenu = modeSub;

    // 1b. 外观与主题
    NSMenuItem *themeMenuItem = [menu addItemWithTitle:BBStr(@"外观与主题", @"Appearance & Theme") action:nil keyEquivalent:@""];
    NSMenu *themeSub = [[NSMenu alloc] initWithTitle:themeMenuItem.title];
    NSMenuItem *appHdr = [themeSub addItemWithTitle:BBStr(@"外观模式", @"Appearance") action:nil keyEquivalent:@""];
    appHdr.enabled = NO;
    NSArray<NSString *> *appTitles = @[
        BBStr(@"跟随系统", @"System"),
        BBStr(@"日间模式", @"Light"),
        BBStr(@"夜间模式", @"Dark")
    ];
    for (NSInteger a = BBAppearanceModeSystem; a <= BBAppearanceModeDark; a++) {
        NSMenuItem *ai = [themeSub addItemWithTitle:appTitles[(NSUInteger)a] action:@selector(selectAppearanceModeAction:) keyEquivalent:@""];
        ai.target = self;
        ai.tag = a;
        ai.state = (s.appearanceMode == a) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    [themeSub addItem:NSMenuItem.separatorItem];
    NSMenuItem *styleHdr = [themeSub addItemWithTitle:BBStr(@"配色主题", @"Theme") action:nil keyEquivalent:@""];
    styleHdr.enabled = NO;
    NSArray<NSString *> *styleTitles = @[
        BBStr(@"方案 A · 原生液态玻璃（默认）", @"Native Glass (Default)"),
        BBStr(@"方案 B · 刘海一体极简（纯黑）", @"Notch Ink (Pure Black)"),
        BBStr(@"方案 C · 暖纸 & 炭黑", @"Warm Paper & Zinc")
    ];
    for (NSInteger st = BBThemeStyleNativeGlass; st <= BBThemeStyleWarmPaper; st++) {
        NSMenuItem *si = [themeSub addItemWithTitle:styleTitles[(NSUInteger)st] action:@selector(selectThemeStyleAction:) keyEquivalent:@""];
        si.target = self;
        si.tag = st;
        si.state = (s.themeStyle == st) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    [themeSub addItem:NSMenuItem.separatorItem];
    NSMenuItem *panelStyleHdr = [themeSub addItemWithTitle:BBStr(@"展开样式", @"Panel Style") action:nil keyEquivalent:@""];
    panelStyleHdr.enabled = NO;
    NSArray<NSString *> *panelStyleTitles = @[
        BBStr(@"悬浮浮层（默认 · 四圆角滑出）", @"Floating Popover (Default)"),
        BBStr(@"贴顶刘海（贴合屏幕顶边展开）", @"Notch Attached")
    ];
    for (NSInteger ps = BBPanelStyleFloating; ps <= BBPanelStyleNotch; ps++) {
        NSMenuItem *pi = [themeSub addItemWithTitle:panelStyleTitles[(NSUInteger)ps] action:@selector(selectPanelStyleAction:) keyEquivalent:@""];
        pi.target = self;
        pi.tag = ps;
        pi.state = (s.panelStyle == ps) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    themeMenuItem.submenu = themeSub;

    // 2. 显示屏幕（多选）
    NSMenuItem *screenMenuItem = [menu addItemWithTitle:BBStr(@"显示屏幕", @"Displays") action:nil keyEquivalent:@""];
    NSMenu *screenSub = [[NSMenu alloc] initWithTitle:screenMenuItem.title];
    NSMenuItem *allDisplays = [screenSub addItemWithTitle:BBStr(@"所有屏幕（跟随鼠标）", @"All Displays (Follow Pointer)") action:@selector(selectAllDisplaysAction:) keyEquivalent:@""];
    allDisplays.target = self;
    allDisplays.state = s.useAllDisplays ? NSControlStateValueOn : NSControlStateValueOff;
    [screenSub addItem:NSMenuItem.separatorItem];
    for (BBDisplayOption *opt in BBCurrentDisplayOptions()) {
        NSMenuItem *di = [screenSub addItemWithTitle:opt.name action:@selector(toggleDisplayAction:) keyEquivalent:@""];
        di.target = self;
        di.representedObject = @(opt.displayID);
        di.state = [s isDisplayIDSelected:opt.displayID] ? NSControlStateValueOn : NSControlStateValueOff;
    }
    screenMenuItem.submenu = screenSub;

    // 3. 窗口大小（列表与横向卡片各自独立）
    NSMenuItem *sizeMenuItem = [menu addItemWithTitle:BBStr(@"窗口大小", @"Window Size") action:nil keyEquivalent:@""];
    NSMenu *sizeSub = [[NSMenu alloc] initWithTitle:sizeMenuItem.title];
    [self appendSizeSectionToMenu:sizeSub title:BBStr(@"列表模式", @"List Mode") mode:BBDisplayModeList store:s];
    [sizeSub addItem:NSMenuItem.separatorItem];
    [self appendSizeSectionToMenu:sizeSub title:BBStr(@"横向卡片模式", @"Horizontal Cards") mode:BBDisplayModeGrid store:s];
    sizeMenuItem.submenu = sizeSub;

    // 4. 悬停与动画速度
    NSMenuItem *timingMenuItem = [menu addItemWithTitle:BBStr(@"悬停与动画速度", @"Hover & Animation") action:nil keyEquivalent:@""];
    NSMenu *timingSub = [[NSMenu alloc] initWithTitle:timingMenuItem.title];
    NSMenuItem *animToggle = [timingSub addItemWithTitle:BBStr(@"开启展开与收起动画", @"Enable Expand & Collapse Animation")
                                                  action:@selector(toggleAnimationEnabledAction:)
                                           keyEquivalent:@""];
    animToggle.target = self;
    animToggle.state = s.animationEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [timingSub addItem:NSMenuItem.separatorItem];
    BBTimingPreset tp = [s currentTimingPreset];
    NSMenuItem *tFast = [timingSub addItemWithTitle:BBStr(@"极速（触发 0ms · 展开 180ms · 收起 130ms）", @"Fast (0ms delay · 180ms in · 130ms out)") action:@selector(selectTimingPreset:) keyEquivalent:@""];
    tFast.target = self; tFast.tag = BBTimingPresetFast; tFast.state = (tp == BBTimingPresetFast) ? NSControlStateValueOn : NSControlStateValueOff;
    NSMenuItem *tStd = [timingSub addItemWithTitle:BBStr(@"标准（触发 60ms · 展开 280ms · 收起 200ms）", @"Standard (60ms delay · 280ms in · 200ms out)") action:@selector(selectTimingPreset:) keyEquivalent:@""];
    tStd.target = self; tStd.tag = BBTimingPresetStandard; tStd.state = (tp == BBTimingPresetStandard) ? NSControlStateValueOn : NSControlStateValueOff;
    NSMenuItem *tSmooth = [timingSub addItemWithTitle:BBStr(@"柔和（触发 140ms · 展开 380ms · 收起 280ms）", @"Smooth (140ms delay · 380ms in · 280ms out)") action:@selector(selectTimingPreset:) keyEquivalent:@""];
    tSmooth.target = self; tSmooth.tag = BBTimingPresetSmooth; tSmooth.state = (tp == BBTimingPresetSmooth) ? NSControlStateValueOn : NSControlStateValueOff;
    [timingSub addItem:NSMenuItem.separatorItem];
    if (s.hasCustomTimings) {
        NSString *savedTitle = [NSString stringWithFormat:BBStr(@"自定义（%ld / %ld / %ld / %ld ms）", @"Custom (%ld / %ld / %ld / %ld ms)"),
                                (long)s.customHoverOpenDelayMs, (long)s.customExpandDurationMs,
                                (long)s.customHoverCloseDelayMs, (long)s.customCollapseDurationMs];
        NSMenuItem *tSaved = [timingSub addItemWithTitle:savedTitle action:@selector(selectTimingPreset:) keyEquivalent:@""];
        tSaved.target = self;
        tSaved.tag = BBTimingPresetCustom;
        tSaved.state = (tp == BBTimingPresetCustom) ? NSControlStateValueOn : NSControlStateValueOff;

        NSMenuItem *tEdit = [timingSub addItemWithTitle:BBStr(@"修改自定义时间…", @"Edit Custom Timings…") action:@selector(promptCustomTimingsAction:) keyEquivalent:@""];
        tEdit.target = self;
    } else {
        NSMenuItem *tCustom = [timingSub addItemWithTitle:BBStr(@"自定义时间…", @"Custom Timings…") action:@selector(promptCustomTimingsAction:) keyEquivalent:@""];
        tCustom.target = self;
        tCustom.state = (tp == BBTimingPresetCustom) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    timingMenuItem.submenu = timingSub;

    // 4b. 顶部触发区域
    NSMenuItem *triggerMenuItem = [menu addItemWithTitle:BBStr(@"顶部触发区域", @"Top Trigger Area") action:nil keyEquivalent:@""];
    NSMenu *triggerSub = [[NSMenu alloc] initWithTitle:triggerMenuItem.title];
    NSArray<NSString *> *trigTitles = @[
        BBStr(@"仅顶边（极防误触）", @"Top Edge Only (Minimal)"),
        BBStr(@"菜单栏上半区", @"Upper Half of Menu Bar"),
        BBStr(@"整个菜单栏（默认）", @"Full Menu Bar (Default)"),
        BBStr(@"宽松区域（更易触发）", @"Generous Area (Easier)")
    ];
    for (NSInteger tr = BBTriggerZonePresetShallow; tr <= BBTriggerZonePresetDeep; tr++) {
        NSMenuItem *ti = [triggerSub addItemWithTitle:trigTitles[(NSUInteger)tr]
                                               action:@selector(selectTriggerZonePreset:)
                                        keyEquivalent:@""];
        ti.target = self;
        ti.tag = tr;
        ti.state = (s.triggerZonePreset == tr) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    [triggerSub addItem:NSMenuItem.separatorItem];
    if (s.hasCustomTriggerZone) {
        NSString *savedTrig = [NSString stringWithFormat:BBStr(@"自定义（%.0f × %.0f pt）", @"Custom (%.0f × %.0f pt)"),
                               s.customTriggerWidth, s.customTriggerHeight];
        NSMenuItem *trSaved = [triggerSub addItemWithTitle:savedTrig action:@selector(selectTriggerZonePreset:) keyEquivalent:@""];
        trSaved.target = self;
        trSaved.tag = BBTriggerZonePresetCustom;
        trSaved.state = (s.triggerZonePreset == BBTriggerZonePresetCustom) ? NSControlStateValueOn : NSControlStateValueOff;

        NSMenuItem *trEdit = [triggerSub addItemWithTitle:BBStr(@"修改自定义触发区域…", @"Edit Custom Trigger Area…")
                                                   action:@selector(promptCustomTriggerZoneAction:)
                                            keyEquivalent:@""];
        trEdit.target = self;
    } else {
        NSMenuItem *trCustom = [triggerSub addItemWithTitle:BBStr(@"自定义触发区域…", @"Custom Trigger Area…")
                                                     action:@selector(promptCustomTriggerZoneAction:)
                                              keyEquivalent:@""];
        trCustom.target = self;
        trCustom.state = (s.triggerZonePreset == BBTriggerZonePresetCustom) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    triggerMenuItem.submenu = triggerSub;

    // 5. 文字大小
    NSMenuItem *fontMenuItem = [menu addItemWithTitle:BBStr(@"文字大小", @"Font Size") action:nil keyEquivalent:@""];
    NSMenu *fontSub = [[NSMenu alloc] initWithTitle:fontMenuItem.title];
    NSArray<NSNumber *> *fontPresets = @[@12.0, @13.0, @15.0, @17.0];
    NSArray<NSString *> *fontNames = @[
        BBStr(@"小（12 pt）", @"Small (12 pt)"),
        BBStr(@"标准（13 pt）", @"Standard (13 pt)"),
        BBStr(@"大（15 pt）", @"Large (15 pt)"),
        BBStr(@"特大（17 pt）", @"Extra Large (17 pt)")
    ];
    BOOL matchedPreset = NO;
    for (NSUInteger i = 0; i < fontPresets.count; i++) {
        CGFloat val = fontPresets[i].doubleValue;
        NSMenuItem *fi = [fontSub addItemWithTitle:fontNames[i] action:@selector(selectFontSizeAction:) keyEquivalent:@""];
        fi.target = self;
        fi.representedObject = fontPresets[i];
        BOOL on = fabs(s.fontSize - val) < 0.01;
        if (on) matchedPreset = YES;
        fi.state = on ? NSControlStateValueOn : NSControlStateValueOff;
    }
    [fontSub addItem:NSMenuItem.separatorItem];
    if (s.hasCustomFontSize) {
        NSString *savedFont = [NSString stringWithFormat:BBStr(@"自定义（%.1f pt）", @"Custom (%.1f pt)"), s.customFontSize];
        NSMenuItem *fSaved = [fontSub addItemWithTitle:savedFont action:@selector(selectSavedCustomFontSizeAction:) keyEquivalent:@""];
        fSaved.target = self;
        fSaved.state = (!matchedPreset && fabs(s.fontSize - s.customFontSize) < 0.01) ? NSControlStateValueOn : NSControlStateValueOff;

        NSMenuItem *fEdit = [fontSub addItemWithTitle:BBStr(@"修改自定义字号…", @"Edit Custom Font Size…") action:@selector(promptCustomFontSizeAction:) keyEquivalent:@""];
        fEdit.target = self;
    } else {
        NSMenuItem *fCustom = [fontSub addItemWithTitle:BBStr(@"自定义字号…", @"Custom Font Size…") action:@selector(promptCustomFontSizeAction:) keyEquivalent:@""];
        fCustom.target = self;
        fCustom.state = !matchedPreset ? NSControlStateValueOn : NSControlStateValueOff;
    }
    fontMenuItem.submenu = fontSub;

    // 6. 语言 / Language
    NSMenuItem *langMenuItem = [menu addItemWithTitle:BBStr(@"语言 / Language", @"Language / 语言") action:nil keyEquivalent:@""];
    NSMenu *langSub = [[NSMenu alloc] initWithTitle:langMenuItem.title];
    NSArray<NSString *> *langTitles = @[BBStr(@"跟随系统", @"System Default"), @"简体中文", @"English"];
    for (NSInteger l = BBLanguageSystem; l <= BBLanguageEnglish; l++) {
        NSMenuItem *li = [langSub addItemWithTitle:langTitles[(NSUInteger)l] action:@selector(selectLanguageAction:) keyEquivalent:@""];
        li.target = self;
        li.tag = l;
        li.state = (s.language == l) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    langMenuItem.submenu = langSub;

    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *starItem = [menu addItemWithTitle:BBStr(@"喜欢 BarBar？去 GitHub 点赞…", @"Star BarBar on GitHub…")
                                           action:@selector(openGitHubStarFromMenu:)
                                    keyEquivalent:@""];
    starItem.target = self;
    NSImage *menuStar = [NSImage imageWithSystemSymbolName:@"star.fill" accessibilityDescription:@"Star"];
    starItem.image = menuStar;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:BBStr(@"退出 BarBar", @"Quit BarBar") action:@selector(terminate:) keyEquivalent:@"q"];
}

- (void)appendSizeSectionToMenu:(NSMenu *)menu title:(NSString *)sectionTitle mode:(BBDisplayMode)mode store:(BBSettingsStore *)s {
    NSMenuItem *hdr = [menu addItemWithTitle:sectionTitle action:nil keyEquivalent:@""];
    hdr.enabled = NO;

    BBWindowSizePreset current = [s sizePresetForMode:mode];
    NSArray<NSString *> *labels = @[BBStr(@"小", @"Small"), BBStr(@"中", @"Medium"), BBStr(@"大", @"Large")];
    for (NSInteger p = BBWindowSizePresetSmall; p <= BBWindowSizePresetLarge; p++) {
        NSSize ref = [BBSettingsStore referenceSizeForPreset:(BBWindowSizePreset)p mode:mode];
        NSString *itemTitle = [NSString stringWithFormat:BBStr(@"%@（%.0f × %.0f）", @"%@ (%.0f × %.0f)"), labels[(NSUInteger)p], ref.width, ref.height];
        NSMenuItem *item = [menu addItemWithTitle:itemTitle action:@selector(selectWindowSizePreset:) keyEquivalent:@""];
        item.target = self;
        item.tag = (mode * 10) + p;
        item.state = (current == p) ? NSControlStateValueOn : NSControlStateValueOff;
    }
    if ([s hasCustomSizeForMode:mode]) {
        NSSize cust = [s customSizeForMode:mode];
        NSString *savedTitle = [NSString stringWithFormat:BBStr(@"自定义（%.0f × %.0f）", @"Custom (%.0f × %.0f)"), cust.width, cust.height];
        NSMenuItem *savedItem = [menu addItemWithTitle:savedTitle action:@selector(selectWindowSizePreset:) keyEquivalent:@""];
        savedItem.target = self;
        savedItem.tag = (mode * 10) + BBWindowSizePresetCustom;
        savedItem.state = (current == BBWindowSizePresetCustom) ? NSControlStateValueOn : NSControlStateValueOff;

        NSMenuItem *editItem = [menu addItemWithTitle:BBStr(@"修改自定义大小…", @"Edit Custom Size…") action:@selector(promptCustomSizeAction:) keyEquivalent:@""];
        editItem.target = self;
        editItem.tag = mode;
    } else {
        NSMenuItem *custItem = [menu addItemWithTitle:BBStr(@"自定义大小…", @"Custom Size…") action:@selector(promptCustomSizeAction:) keyEquivalent:@""];
        custItem.target = self;
        custItem.tag = mode;
        custItem.state = (current == BBWindowSizePresetCustom) ? NSControlStateValueOn : NSControlStateValueOff;
    }
}

#pragma mark - Menu Actions

- (void)selectListMode:(id)sender { (void)sender; BBSettingsStore.sharedStore.displayMode = BBDisplayModeList; }
- (void)selectGridMode:(id)sender { (void)sender; BBSettingsStore.sharedStore.displayMode = BBDisplayModeGrid; }

- (void)selectListModeFromPanel:(id)sender {
    (void)sender;
    _outside = 0;
    BBSettingsStore.sharedStore.displayMode = BBDisplayModeList;
}

- (void)selectGridModeFromPanel:(id)sender {
    (void)sender;
    _outside = 0;
    BBSettingsStore.sharedStore.displayMode = BBDisplayModeGrid;
}

- (void)openGitHubStarFromMenu:(id)sender {
    (void)sender;
    NSURL *url = [NSURL URLWithString:kBarBarGitHubURL];
    if (url) [NSWorkspace.sharedWorkspace openURL:url];
}

- (void)openGitHubStarFromPanel:(id)sender {
    (void)sender;
    BBSettingsStore.sharedStore.hideGitHubStarPrompt = YES;
    [self hideImmediate];
    NSURL *url = [NSURL URLWithString:kBarBarGitHubURL];
    if (url) [NSWorkspace.sharedWorkspace openURL:url];
}

- (void)dismissGitHubStarPrompt:(id)sender {
    (void)sender;
    _outside = 0;
    BBSettingsStore.sharedStore.hideGitHubStarPrompt = YES;
}
- (void)selectAppearanceModeAction:(NSMenuItem *)sender { BBSettingsStore.sharedStore.appearanceMode = (BBAppearanceMode)sender.tag; }
- (void)selectThemeStyleAction:(NSMenuItem *)sender { BBSettingsStore.sharedStore.themeStyle = (BBThemeStyle)sender.tag; }
- (void)selectPanelStyleAction:(NSMenuItem *)sender { BBSettingsStore.sharedStore.panelStyle = (BBPanelStyle)sender.tag; }
- (void)selectLanguageAction:(NSMenuItem *)sender { BBSettingsStore.sharedStore.language = (BBLanguage)sender.tag; }
- (void)selectAllDisplaysAction:(id)sender { (void)sender; [BBSettingsStore.sharedStore selectAllDisplays]; }

- (void)toggleDisplayAction:(NSMenuItem *)sender {
    NSNumber *num = sender.representedObject;
    if (!num) return;
    [BBSettingsStore.sharedStore selectSingleDisplayID:(CGDirectDisplayID)num.unsignedIntValue];
}

- (void)selectWindowSizePreset:(NSMenuItem *)sender {
    BBDisplayMode mode = (BBDisplayMode)(sender.tag / 10);
    BBWindowSizePreset preset = (BBWindowSizePreset)(sender.tag % 10);
    [BBSettingsStore.sharedStore setSizePreset:preset forMode:mode];
}

- (void)promptCustomSizeAction:(NSMenuItem *)sender {
    _inModal = YES;
    [BBSettingsDialogs promptCustomSizeForMode:(BBDisplayMode)sender.tag store:BBSettingsStore.sharedStore];
    _inModal = NO;
}

- (void)toggleAnimationEnabledAction:(id)sender {
    (void)sender;
    BBSettingsStore *s = BBSettingsStore.sharedStore;
    s.animationEnabled = !s.animationEnabled;
}

- (void)selectTriggerZonePreset:(NSMenuItem *)sender {
    BBSettingsStore.sharedStore.triggerZonePreset = (BBTriggerZonePreset)sender.tag;
}

- (void)promptCustomTriggerZoneAction:(id)sender {
    (void)sender;
    _inModal = YES;
    [BBSettingsDialogs promptCustomTriggerZoneWithStore:BBSettingsStore.sharedStore];
    _inModal = NO;
}

- (void)selectTimingPreset:(NSMenuItem *)sender {
    [BBSettingsStore.sharedStore applyTimingPreset:(BBTimingPreset)sender.tag];
}

- (void)promptCustomTimingsAction:(id)sender {
    (void)sender;
    _inModal = YES;
    [BBSettingsDialogs promptCustomTimingsWithStore:BBSettingsStore.sharedStore];
    _inModal = NO;
}

- (void)selectFontSizeAction:(NSMenuItem *)sender {
    NSNumber *num = sender.representedObject;
    if (num) BBSettingsStore.sharedStore.fontSize = num.doubleValue;
}

- (void)selectSavedCustomFontSizeAction:(id)sender {
    (void)sender;
    [BBSettingsStore.sharedStore applySavedCustomFontSize];
}

- (void)promptCustomFontSizeAction:(id)sender {
    (void)sender;
    _inModal = YES;
    [BBSettingsDialogs promptCustomFontSizeWithStore:BBSettingsStore.sharedStore];
    _inModal = NO;
}

- (void)openPermissionGuideFromMenu:(id)sender {
    (void)sender;
    _panelPinned = NO;
    [self hideImmediate];
    [BBPermissionGuide.sharedGuide showWithFocus:BBPermissionFocusAll autoOpenSettings:NO];
}

- (void)unpinAllWindowsFromMenu:(id)sender {
    (void)sender;
    [BBPinnedWindowManager.sharedManager unpinAll];
    if (_panel.visible && !_managing) {
        [self renderCards:_cards ?: @[] message:_empty.stringValue];
    }
}

- (void)openAccessibilityGuide:(id)sender {
    (void)sender;
    [self hideImmediate];
    [BBPermissionGuide.sharedGuide showWithFocus:BBPermissionFocusAccessibility autoOpenSettings:YES];
}

- (void)openScreenRecordingGuide:(id)sender {
    (void)sender;
    [self hideImmediate];
    [BBPermissionGuide.sharedGuide showWithFocus:BBPermissionFocusScreenRecording autoOpenSettings:YES];
}

- (void)settingsDidChange:(NSNotification *)note {
    (void)note;
    [self rebuildHotZones];
    [self applyPanelTheme:[BBSettingsStore.sharedStore resolvedPalette]];
    if (BBSettingsStore.sharedStore.displayMode == BBDisplayModeList) {
        [BBWindowPreviewCache.sharedCache clear];
    }
    if (!_panel.visible) return;
    [self cancelActiveDrag];
    _animGeneration++;
    _expanding = NO;
    _collapsing = NO;
    [_drawer cancelAnimation];
    _panel.alphaValue = 1.0;
    [_drawer setExpanded:YES duration:0 completion:nil];
    if (_managing) {
        [self renderManageView];
    } else {
        [self renderCards:_cards ?: @[] message:_empty.stringValue];
        if (BBSettingsStore.sharedStore.displayMode == BBDisplayModeGrid) {
            [self requestPreviewsForCurrentCards];
        }
    }
}

- (void)workspaceAppActivated:(NSNotification *)note {
    NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
    [self recordIfTrackedApplication:app];
}

- (void)showFromMenu:(id)sender {
    (void)sender;
    [self show:[self fallbackScreenForMenu] managing:NO animated:YES];
    _outside = now() + 1.2;
}

- (void)openManageFromMenu:(id)sender {
    (void)sender;
    [self show:[self fallbackScreenForMenu] managing:YES animated:YES];
    _outside = now() + 1.5;
}

- (NSScreen *)fallbackScreenForMenu {
    NSScreen *statusScreen = _status.button.window.screen;
    if (statusScreen && [BBSettingsStore.sharedStore isScreenEnabled:statusScreen]) return statusScreen;
    for (NSScreen *s in NSScreen.screens) {
        if ([BBSettingsStore.sharedStore isScreenEnabled:s]) return s;
    }
    return statusScreen ?: NSScreen.mainScreen ?: NSScreen.screens.firstObject;
}

#pragma mark - Show / Hide with Custom Animations

- (void)syncCachedCardsActiveState {
    if (_cards.count == 0) return;
    NSRunningApplication *front = NSWorkspace.sharedWorkspace.frontmostApplication;
    if (!front) return;
    pid_t frontPID = front.processIdentifier;
    BOOL frontIsChrome = [front.bundleIdentifier isEqualToString:BBChromeBundleIdentifier];
    for (BBCard *c in _cards) {
        if (c.isChrome && c.window) {
            if (!frontIsChrome) c.isActive = NO;
            // If front IS Chrome, keep the optimistically set active Chrome window until async refresh confirms.
        } else {
            c.isActive = (c.app && c.app.processIdentifier == frontPID);
        }
    }
}

- (void)startPrefetch {
    if (_prefetching) return;
    _prefetching = YES;
    _prefetchGen++;
    NSUInteger pGen = _prefetchGen;
    NSArray<BBAppEntry *> *entries = [BBAppStore.sharedStore entries];
    NSArray<BBCard *> *previous = _cards.copy;

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            NSString *message = nil;
            NSArray<BBCard *> *fresh = BBReadCardsForEntries(entries, previous, &message);
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_prefetching = NO;
                if (pGen != self->_prefetchGen) return;
                self->_prefetchedCards = fresh;
                self->_prefetchedMessage = message ?: @"";
                self->_prefetchedAt = now();
            });
        }
    });
}

- (CGFloat)floatingSlideOffset {
    CGFloat band = MAX(18.0, MAX(NSStatusBar.systemStatusBar.thickness, _screen.safeAreaInsets.top));
    return MAX(14.0, round(band * 0.55));
}

- (void)show:(NSScreen *)screen managing:(BOOL)managing animated:(BOOL)animated {
    if (!screen) return;
    [_idleCleanupTimer invalidate];
    _idleCleanupTimer = nil;
    BOOL isFloating = (BBSettingsStore.sharedStore.panelStyle == BBPanelStyleFloating);
    if (isFloating) {
        [_drawer cancelAnimation];
        _drawer.useWindowShadow = YES;
        [_drawer setExpanded:YES duration:0 completion:nil];
    } else {
        _drawer.useWindowShadow = NO;
        _panel.alphaValue = 1.0;
        if (!_panel.visible || screen != _screen) [_drawer setExpanded:NO duration:0 completion:nil];
    }
    _screen = screen;
    _generation++;
    _animGeneration++;
    _expanding = NO;
    _collapsing = NO;
    _animatingRemoval = NO;
    _refresh = 0;
    _outside = 0;
    _toastUntil = 0;
    _toast.hidden = YES;
    _managing = managing;

    BOOL usedFreshPrefetch = NO;
    if (managing) {
        _manageItems = [BBAppStore.sharedStore manageItems];
        [self renderManageView];
    } else {
        if (_prefetchedCards && (now() - _prefetchedAt) < 0.6) {
            NSArray<BBCard *> *fresh = _prefetchedCards;
            NSString *msg = _prefetchedMessage ?: @"";
            _prefetchedCards = nil;
            _prefetchedMessage = nil;
            usedFreshPrefetch = YES;
            _refresh = now();
            [self renderCards:fresh message:msg];
        } else if (_cards.count > 0) {
            [self syncCachedCardsActiveState];
            [self renderCards:_cards message:@""];
        } else {
            [self renderCards:@[] message:BBStr(@"正在读取窗口…", @"Loading windows…")];
        }
    }

    BOOL animOn = animated && BBSettingsStore.sharedStore.animationEnabled;
    NSTimeInterval dur = animOn ? (BBSettingsStore.sharedStore.expandDurationMs / 1000.0) : 0;
    if (isFloating) {
        [_drawer layoutSubtreeIfNeeded];
        if (dur >= 0.005) {
            _expanding = YES;
            NSRect finalFrame = _targetFrame;
            NSRect startFrame = NSOffsetRect(finalFrame, 0, [self floatingSlideOffset]);
            [_panel setFrame:startFrame display:YES];
            _panel.alphaValue = 0.0;
            [_panel orderFrontRegardless];
            [_panel invalidateShadow];

            NSUInteger animGen = _animGeneration;
            __weak App *weakSelf = self;
            [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
                ctx.duration = dur;
                ctx.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
                [self->_panel.animator setFrame:finalFrame display:YES];
                self->_panel.animator.alphaValue = 1.0;
            } completionHandler:^{
                App *strongSelf = weakSelf;
                if (strongSelf && animGen == strongSelf->_animGeneration) {
                    strongSelf->_expanding = NO;
                    [strongSelf->_panel invalidateShadow];
                    [strongSelf refreshRowTrackingAndHover];
                }
            }];
        } else {
            _panel.alphaValue = 1.0;
            [_panel setFrame:_targetFrame display:YES];
            [_panel orderFrontRegardless];
            [_panel invalidateShadow];
            [self refreshRowTrackingAndHover];
        }
    } else {
        _panel.alphaValue = 1.0;
        [_drawer layoutSubtreeIfNeeded];
        [_panel orderFrontRegardless];
        [self expandDrawerOver:dur];
    }

    if (!managing) {
        if (usedFreshPrefetch) {
            if (BBSettingsStore.sharedStore.displayMode == BBDisplayModeGrid) {
                [self requestPreviewsForCurrentCards];
            }
        } else {
            [self refresh];
        }
    }
}

- (void)refreshRowTrackingAndHover {
    for (NSView *v in _rows.subviews) {
        if ([v isKindOfClass:[BBInteractiveRow class]]) {
            [v updateTrackingAreas];
            BBInteractiveRow *r = (BBInteractiveRow *)v;
            if (r.closeButton) [r.closeButton updateTrackingAreas];
            if (r.pinButton) [r.pinButton updateTrackingAreas];
        }
    }
    [self syncHoveredRowForScreenPoint:NSEvent.mouseLocation animated:NO];
}

- (void)syncHoveredRowForScreenPoint:(NSPoint)screenPoint animated:(BOOL)animated {
    if (!_panel.visible || _expanding || _collapsing || _animatingRemoval || _draggingRow) return;
    NSPoint winPt = [_panel convertPointFromScreen:screenPoint];
    NSPoint clipPt = [_scroll.contentView convertPoint:winPt fromView:nil];
    BOOL inViewport = !_scroll.hidden && NSPointInRect(clipPt, _scroll.contentView.bounds);
    NSPoint rowsPt = [_rows convertPoint:winPt fromView:nil];
    for (NSView *v in _rows.subviews) {
        if (![v isKindOfClass:[BBInteractiveRow class]]) continue;
        BBInteractiveRow *row = (BBInteractiveRow *)v;
        BOOL hitRow = inViewport && NSPointInRect(rowsPt, row.frame);
        [row setHoveredState:hitRow animated:animated];
        if (row.closeButton) {
            BOOL hitClose = NO;
            if (hitRow && row.closeButton.alphaValue > 0.05) {
                NSPoint closePt = [row.closeButton convertPoint:winPt fromView:nil];
                hitClose = NSPointInRect(closePt, row.closeButton.bounds);
            }
            [row.closeButton setHoveredState:hitClose];
        }
        if (row.pinButton) {
            BOOL hitPin = NO;
            if (hitRow && row.pinButton.alphaValue > 0.05) {
                NSPoint pinPt = [row.pinButton convertPoint:winPt fromView:nil];
                hitPin = NSPointInRect(pinPt, row.pinButton.bounds);
            }
            [row.pinButton setHoveredState:hitPin];
        }
    }
}

- (void)expandDrawerOver:(NSTimeInterval)duration {
    _expanding = (duration >= 0.005);
    _collapsing = NO;
    __weak App *weakSelf = self;
    [_drawer setExpanded:YES duration:duration completion:^{
        App *strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf->_expanding = NO;
        [strongSelf refreshRowTrackingAndHover];
    }];
}

- (void)cancelCollapseAndRestore {
    if (!_collapsing) return;
    _outside = 0;
    BOOL isFloating = (BBSettingsStore.sharedStore.panelStyle == BBPanelStyleFloating);
    if (isFloating) {
        _collapsing = NO;
        _animGeneration++;
        NSRect finalFrame = _targetFrame;
        NSTimeInterval dur = BBSettingsStore.sharedStore.animationEnabled
            ? MIN(0.14, BBSettingsStore.sharedStore.expandDurationMs / 1000.0)
            : 0;
        if (dur >= 0.005) {
            NSUInteger animGen = _animGeneration;
            __weak App *weakSelf = self;
            [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
                ctx.duration = dur;
                ctx.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
                [self->_panel.animator setFrame:finalFrame display:YES];
                self->_panel.animator.alphaValue = 1.0;
            } completionHandler:^{
                App *strongSelf = weakSelf;
                if (strongSelf && animGen == strongSelf->_animGeneration) {
                    [strongSelf->_panel invalidateShadow];
                }
            }];
        } else {
            [_panel setFrame:finalFrame display:YES];
            _panel.alphaValue = 1.0;
            [_panel invalidateShadow];
        }
        return;
    }
    NSTimeInterval dur = BBSettingsStore.sharedStore.animationEnabled
        ? (BBSettingsStore.sharedStore.expandDurationMs / 1000.0)
        : 0;
    [self expandDrawerOver:dur];
}

- (void)hideImmediate {
    [self cancelActiveDrag];
    _animGeneration++;
    _generation++;
    _expanding = NO;
    _collapsing = NO;
    _animatingRemoval = NO;
    _outside = 0;
    _suppress = YES;
    _managing = NO;
    _manageItems = nil;
    _prefetchedCards = nil;
    _prefetchedMessage = nil;
    _toastUntil = 0;
    _toast.hidden = YES;
    [_drawer cancelAnimation];
    [_panel orderOut:nil];
    if (BBSettingsStore.sharedStore.panelStyle == BBPanelStyleNotch) {
        [_drawer setExpanded:NO duration:0 completion:nil];
    }
    // Release mounted row views & preview textures immediately while hidden.
    for (NSView *v in _rows.subviews.copy) [v removeFromSuperview];
    [BBWindowPreviewCache.sharedCache clear];
    [self scheduleIdleCleanup];
}

- (void)scheduleIdleCleanup {
    [_idleCleanupTimer invalidate];
    _idleCleanupTimer = [NSTimer scheduledTimerWithTimeInterval:25.0
                                                         target:self
                                                       selector:@selector(performIdleCleanup:)
                                                       userInfo:nil
                                                        repeats:NO];
}

- (void)performIdleCleanup:(NSTimer *)timer {
    (void)timer;
    _idleCleanupTimer = nil;
    if (_panel.visible) return;
    _cards = nil;
    _manageItems = nil;
    [BBWindowPreviewCache.sharedCache clear];
}

- (void)hideAnimated {
    if (_collapsing || !_panel.visible) return;
    NSTimeInterval dur = BBSettingsStore.sharedStore.animationEnabled
        ? (BBSettingsStore.sharedStore.collapseDurationMs / 1000.0)
        : 0;
    if (dur < 0.005) {
        [self hideImmediate];
        return;
    }
    _expanding = NO;
    _collapsing = YES;
    if (BBSettingsStore.sharedStore.panelStyle == BBPanelStyleFloating) {
        _animGeneration++;
        NSUInteger animGen = _animGeneration;
        NSRect endFrame = NSOffsetRect(_targetFrame, 0, [self floatingSlideOffset]);
        __weak App *weakSelf = self;
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
            ctx.duration = dur;
            ctx.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];
            [self->_panel.animator setFrame:endFrame display:YES];
            self->_panel.animator.alphaValue = 0.0;
        } completionHandler:^{
            App *strongSelf = weakSelf;
            if (strongSelf && animGen == strongSelf->_animGeneration && strongSelf->_collapsing) {
                [strongSelf hideImmediate];
            }
        }];
        return;
    }
    __weak App *weakSelf = self;
    [_drawer setExpanded:NO duration:dur completion:^{ [weakSelf hideImmediate]; }];
}

- (void)toggleManageMode:(id)sender {
    (void)sender;
    _managing = !_managing;
    _outside = now() + 0.8;
    _toastUntil = 0;
    _toast.hidden = YES;
    if (_managing) {
        _generation++;
        _manageItems = [BBAppStore.sharedStore manageItems];
        [self renderManageView];
    } else {
        _manageItems = nil;
        [self renderCards:_cards ?: @[] message:BBStr(@"正在刷新窗口…", @"Refreshing windows…")];
        [self refresh];
    }
}

#pragma mark - Hover Polling Loop

- (void)tick:(NSTimer *)timer {
    (void)timer;
    if (_inModal || _menuOpen) return;

    @autoreleasepool {
        BBSettingsStore *settings = BBSettingsStore.sharedStore;
        NSPoint p = NSEvent.mouseLocation;
        NSScreen *hot = nil;
        for (BBHotZone *z in _hotZones) {
            NSScreen *s = z.screen;
            if (s && NSMouseInRect(p, z.rect, NO)) {
                hot = s;
                break;
            }
        }

        if (!hot) {
            _suppress = NO;
            _hotPendingScreen = nil;
            _hotEnteredAt = 0;
            _prefetchGen++;
            _prefetchedCards = nil;
            _prefetchedMessage = nil;
        }

        if (!_panel.visible) {
            if (hot && !_suppress) {
                if (_hotPendingScreen != hot) {
                    _hotPendingScreen = hot;
                    _hotEnteredAt = now();
                    [self startPrefetch];
                }
                NSTimeInterval elapsed = now() - _hotEnteredAt;
                NSTimeInterval openDelay = settings.hoverOpenDelayMs / 1000.0;
                // Wait up to 32ms max for hotzone prefetch so closed windows never flash on frame 1.
                NSTimeInterval waitLimit = MAX(openDelay, 0.032);
                if (elapsed >= openDelay && (!_prefetching || elapsed >= waitLimit)) {
                    _hotPendingScreen = nil;
                    [self show:hot managing:NO animated:YES];
                }
            }
            return;
        }

        if (hot && hot != _screen && !_managing && !_panelPinned) {
            [self show:hot managing:NO animated:YES];
            return;
        }

        if (_toastUntil > 0 && now() > _toastUntil) {
            _toastUntil = 0;
            _toast.hidden = YES;
            if (!_managing) [self renderCards:_cards ?: @[] message:_empty.stringValue];
        }

        if (_draggingRow) {
            _outside = 0;
            [self stepDragAutoScroll];
            return;
        }

        CGFloat bridgeTop = NSMaxY(_screen.frame);
        NSRect panelKeepZone = NSMakeRect(NSMinX(_targetFrame) - 6.0,
                                          NSMinY(_targetFrame) - 6.0,
                                          NSWidth(_targetFrame) + 12.0,
                                          MAX(NSHeight(_targetFrame) + 12.0, bridgeTop - NSMinY(_targetFrame) + 6.0));
        BOOL inside = _panelPinned || (hot == _screen) || NSPointInRect(p, panelKeepZone);
        if (inside) {
            if (_collapsing) [self cancelCollapseAndRestore];
            _outside = 0;
        } else if (!_collapsing) {
            NSTimeInterval closeDelay = settings.hoverCloseDelayMs / 1000.0;
            if (_managing) closeDelay = MAX(closeDelay, 0.45);
            if (!_outside) {
                _outside = now();
            } else if (now() - _outside >= closeDelay) {
                [self hideAnimated];
                return;
            }
        }

        [self syncHoveredRowForScreenPoint:p animated:YES];

        if (!_managing && !_collapsing && now() - _refresh > 1.0 && !NSEvent.pressedMouseButtons) {
            [self refresh];
        }
    }
}

#pragma mark - Refresh & Previews

- (NSRange)cardRangeInViewport:(NSRect)rect padding:(NSUInteger)padding {
    if (!_cards.count || !_cardColumns || _cardStride <= 0) return NSMakeRange(0, 0);
    NSInteger bands = (NSInteger)((_cards.count + _cardColumns - 1) / _cardColumns);
    NSInteger first = MIN(bands - 1, MAX(0, (NSInteger)floor(NSMinY(rect) / _cardStride) - (NSInteger)padding));
    NSInteger end = MIN(bands, MAX(first + 1, (NSInteger)ceil(NSMaxY(rect) / _cardStride) + (NSInteger)padding));
    NSUInteger start = first * _cardColumns;
    return NSMakeRange(start, MIN(_cards.count, end * _cardColumns) - start);
}

- (void)cardViewportChanged:(NSNotification *)note {
    (void)note;
    if (_viewportRefreshQueued || !_panel.visible || _managing || _draggingRow) return;
    _viewportRefreshQueued = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        self->_viewportRefreshQueued = NO;
        if (!self->_panel.visible || self->_managing || self->_collapsing || self->_draggingRow) return;
        NSRange visible = [self cardRangeInViewport:self->_scroll.documentVisibleRect padding:0];
        if (visible.length && !NSEqualRanges(NSIntersectionRange(visible, self->_mountedCardRange), visible))
            [self renderCards:self->_cards message:self->_empty.stringValue];
        if (BBSettingsStore.sharedStore.displayMode == BBDisplayModeGrid) [self requestPreviewsForCurrentCards];
    });
}

- (void)syncGridImages {
    NSRect viewport = _scroll.documentVisibleRect;
    BBWindowPreviewCache *cache = BBWindowPreviewCache.sharedCache;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (BBInteractiveRow *tile in _rows.subviews) {
        CALayer *layer = tile.previewBox.layer;
        if (!layer) continue;
        NSImage *image = (!tile.card.isMinimized && NSIntersectsRect(tile.frame, viewport))
            ? [cache cachedImageForWindowID:tile.card.windowID] : nil;
        id previous = layer.contents;
        if (previous == image) continue;
        layer.contents = image;
        if (!previous || !image) tile.previewPlaceholder.hidden = (image != nil);
    }
    [CATransaction commit];
}

- (void)requestPreviewsForCurrentCards {
    if (_managing || !_panel.visible || BBSettingsStore.sharedStore.displayMode != BBDisplayModeGrid) return;
    NSRect viewport = _scroll.documentVisibleRect;
    NSMutableArray<BBCard *> *visible = [NSMutableArray array];
    for (BBInteractiveRow *tile in _rows.subviews) {
        if (tile.card.windowID && !tile.card.isMinimized && NSIntersectsRect(tile.frame, viewport)) [visible addObject:tile.card];
    }
    NSUInteger gen = _generation;
    [BBWindowPreviewCache.sharedCache refreshPreviewsForCards:visible onUpdate:^{
        if (gen != self->_generation || !self->_panel.visible || self->_managing || BBSettingsStore.sharedStore.displayMode != BBDisplayModeGrid) return;
        [self syncGridImages]; // Only pixels changed, not layout, titles or click targets.
    }];
    [self syncGridImages]; // Drop evicted/offscreen layers even when no capture was needed.
}

- (void)applyFreshCards:(NSArray<BBCard *> *)fresh message:(NSString *)message {
    // Fallback smooth fade-out + reflow when a card disappears while the panel is already open.
    if (!_animatingRemoval && !_expanding && !_collapsing && _rows.subviews.count > 0 && _cards.count > 0) {
        NSMutableArray<BBInteractiveRow *> *removedRows = [NSMutableArray array];
        NSMutableArray<BBInteractiveRow *> *survivingRows = [NSMutableArray array];
        NSMutableArray<NSNumber *> *survivingNewIndices = [NSMutableArray array];

        for (NSView *v in _rows.subviews) {
            if (![v isKindOfClass:[BBInteractiveRow class]]) continue;
            BBInteractiveRow *row = (BBInteractiveRow *)v;
            if (!row.card) continue;
            NSUInteger matchIdx = NSNotFound;
            for (NSUInteger j = 0; j < fresh.count; j++) {
                if ([row.card representsSameTargetAsCard:fresh[j]]) {
                    matchIdx = j;
                    break;
                }
            }
            if (matchIdx == NSNotFound) {
                [removedRows addObject:row];
            } else {
                [survivingRows addObject:row];
                [survivingNewIndices addObject:@(matchIdx)];
            }
        }

        if (removedRows.count > 0) {
            _animatingRemoval = YES;
            NSUInteger gen = _generation;
            BBSettingsStore *settings = BBSettingsStore.sharedStore;
            BBDisplayMode mode = settings.displayMode;
            CGFloat primaryFont = settings.fontSize;
            CGFloat subFont = settings.subtitleFontSize;
            CGFloat listRowH = ceil(primaryFont * 1.35 + subFont * 1.35 + 18.0);
            CGFloat rw = _scroll.contentSize.width;

            // Precompute surviving frames in current layout coordinates.
            NSUInteger gridCols = 1;
            CGFloat actualCardW = rw, gridCardH = 0, gridGap = 10;
            if (mode == BBDisplayModeGrid && fresh.count > 0) {
                NSSize maxSize = [settings resolvedMaxSizeForMode:mode screen:_screen];
                CGFloat maxInnerW = maxSize.width - 20.0;
                NSUInteger maxCols = (NSUInteger)MAX(2.0, floor((maxInnerW + gridGap) / (196.0 + gridGap)));
                gridCols = (fresh.count < maxCols) ? fresh.count : maxCols;
                actualCardW = floor((rw - (gridCols - 1) * gridGap) / MAX(1, gridCols));
                CGFloat previewH = round((actualCardW - 14.0) * 0.60);
                CGFloat footerH = ceil(primaryFont * 1.35 + subFont * 1.35 + 16.0);
                gridCardH = previewH + footerH + 10.0;
            }

            [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
                ctx.duration = 0.16;
                ctx.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
                for (BBInteractiveRow *r in removedRows) {
                    r.clickTarget = nil; // Prevent accidental clicks while fading out
                    r.animator.alphaValue = 0.0;
                }
                for (NSUInteger k = 0; k < survivingRows.count; k++) {
                    BBInteractiveRow *r = survivingRows[k];
                    NSUInteger idx = survivingNewIndices[k].unsignedIntegerValue;
                    NSRect targetRect;
                    if (mode == BBDisplayModeGrid) {
                        NSUInteger col = idx % MAX(1, gridCols);
                        NSUInteger rowIdx = idx / MAX(1, gridCols);
                        targetRect = NSMakeRect(col * (actualCardW + gridGap), rowIdx * (gridCardH + gridGap), actualCardW, gridCardH);
                    } else {
                        targetRect = NSMakeRect(0, idx * listRowH + 2, rw, listRowH - 5);
                    }
                    r.animator.frame = targetRect;
                }
            } completionHandler:^{
                self->_animatingRemoval = NO;
                if (gen != self->_generation || !self->_panel.visible || self->_managing) return;
                [self renderCards:fresh message:message];
            }];
            return;
        }
    }

    [self renderCards:fresh message:message];
}

- (void)refresh {
    if (_busy || _managing || _animatingRemoval || _draggingRow) return;
    _busy = YES;
    _refresh = now();
    NSUInteger gen = _generation;
    NSArray<BBAppEntry *> *entries = [BBAppStore.sharedStore entries];
    NSArray<BBCard *> *previous = _cards.copy;

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            NSString *message = nil;
            NSArray<BBCard *> *fresh = BBReadCardsForEntries(entries, previous, &message);
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_busy = NO;
                if (gen != self->_generation || !self->_panel.visible || self->_managing || self->_draggingRow || NSEvent.pressedMouseButtons) {
                    return;
                }
                BOOL same = self->_cards && fresh.count == self->_cards.count &&
                            (fresh.count > 0 || [(self->_empty.stringValue ?: @"") isEqualToString:(message ?: @"")]);
                for (NSUInteger i = 0; same && i < fresh.count; i++) {
                    same = [self->_cards[i] isVisuallyEqualToCard:fresh[i]];
                }
                if (!same) {
                    [self applyFreshCards:fresh message:message];
                }
                if (BBSettingsStore.sharedStore.displayMode == BBDisplayModeGrid) {
                    [self requestPreviewsForCurrentCards];
                }
            });
        }
    });
}

#pragma mark - Layout & Rendering

- (void)layoutPanelWithWidth:(CGFloat)w height:(CGFloat)h {
    NSRect f = _screen.frame;
    CGFloat band = MAX(18.0, MAX(NSStatusBar.systemStatusBar.thickness, _screen.safeAreaInsets.top));
    CGFloat notch = NSMinX(_screen.auxiliaryTopRightArea) - NSMaxX(_screen.auxiliaryTopLeftArea);
    BOOL hasHardwareNotch = (_screen.safeAreaInsets.top > 0 && notch > 0);
    BBSettingsStore *settings = BBSettingsStore.sharedStore;
    BBThemePalette *palette = [settings resolvedPalette];

    if (settings.panelStyle == BBPanelStyleFloating) {
        // Default: Floating 4-corner rounded popover gliding smoothly out from the menu bar (v1.0.2 style).
        _panel.hasShadow = YES;
        _drawer.useWindowShadow = YES;
        _drawer.shadowPadding = 0.0;
        _drawer.allCornersRounded = YES;
        _drawer.notchBlendHeight = 0.0;
        _drawer.topInset = 0.0;
        CGFloat top = NSMaxY(f) - band;
        NSRect nextFrame = NSMakeRect(round(NSMidX(f) - w / 2.0), round(top - h), w, h);
        BOOL sameTarget = NSEqualRects(_targetFrame, nextFrame);
        _targetFrame = nextFrame;
        if (!_collapsing && !(_expanding && sameTarget)) {
            [_panel setFrame:_targetFrame display:YES];
            [_panel invalidateShadow];
        }
    } else {
        // Optional: Notch-attached drawer emerging flush from the physical top edge of the screen.
        CGFloat compactW = hasHardwareNotch ? MIN(210.0, MAX(146.0, notch - 10.0)) : 120.0;
        CGFloat pad = 32.0;
        _panel.hasShadow = NO;
        _drawer.useWindowShadow = NO;
        _drawer.shadowPadding = pad;
        _drawer.allCornersRounded = NO;
        _drawer.notchBlendHeight = (hasHardwareNotch && palette.isDark && settings.themeStyle != BBThemeStyleNotchInk)
            ? _screen.safeAreaInsets.top
            : 0.0;
        _drawer.topInset = band;
        _drawer.compactSize = NSMakeSize(compactW, hasHardwareNotch ? _screen.safeAreaInsets.top : 0.0);
        _targetFrame = NSMakeRect(round(NSMidX(f) - w / 2.0), NSMaxY(f) - band - h, w, band + h);
        NSRect winFrame = NSMakeRect(NSMinX(_targetFrame) - pad,
                                     NSMinY(_targetFrame) - pad,
                                     NSWidth(_targetFrame) + pad * 2.0,
                                     NSHeight(_targetFrame) + pad);
        if (!NSEqualRects(_panel.frame, winFrame)) [_panel setFrame:winFrame display:YES];
    }

    CGFloat switchW = 64.0;
    CGFloat switchX = round((w - switchW) / 2.0);
    _modeSwitchWrap.frame = NSMakeRect(switchX, h - 34, switchW, 24);
    _listModeBtn.frame = NSMakeRect(2, 2, 29, 20);
    _gridModeBtn.frame = NSMakeRect(33, 2, 29, 20);
    _heading.frame = NSMakeRect(16, h - 32, MAX(80.0, switchX - 24.0), 20);
    _manageBtn.frame = NSMakeRect(w - 84, h - 34, 70, 24);
    _panelPinBtn.frame = NSMakeRect(w - 114, h - 34, 24, 24);
}

- (void)addPinButtonToRow:(BBInteractiveRow *)row
                idleFrame:(NSRect)idleFrame
               hoverFrame:(NSRect)hoverFrame
            overThumbnail:(BOOL)overThumbnail {
    if (!row.card.window || row.card.windowID == 0) return;
    BOOL isPinned = [BBPinnedWindowManager.sharedManager isWindowIDPinned:row.card.windowID];
    BBPinButton *button = [[BBPinButton alloc] initWithFrame:idleFrame];
    button.palette = row.palette;
    button.overThumbnail = overThumbnail;
    button.pinned = isPinned;
    button.target = self;
    button.action = @selector(togglePinCard:);
    button.toolTip = isPinned
        ? BBStr(@"已置顶浮窗 · 点击取消置顶", @"Pinned on Top · Click to Unpin")
        : BBStr(@"置顶此窗口画面到桌面最上层", @"Pin Live Window Floating on Top");
    button.alphaValue = isPinned ? 1.0 : 0.0;
    [row addSubview:button];
    row.pinButton = button;
    row.pinIdleFrame = idleFrame;
    row.pinHoverFrame = hoverFrame;
}

- (void)addCloseButtonToRow:(BBInteractiveRow *)row frame:(NSRect)frame overThumbnail:(BOOL)overThumbnail {
    if (!row.card.window) return;
    BBCloseButton *button = [[BBCloseButton alloc] initWithFrame:frame];
    button.palette = row.palette;
    button.overThumbnail = overThumbnail;
    button.target = self;
    button.action = @selector(closeCard:);
    button.toolTip = BBStr(@"关闭此窗口", @"Close Window");
    button.alphaValue = 0.0;
    [row addSubview:button];
    row.closeButton = button;
}

- (void)renderCards:(NSArray<BBCard *> *)cards message:(NSString *)message {
    _cards = cards.copy;
    BBSettingsStore *settings = BBSettingsStore.sharedStore;
    BBThemePalette *palette = [settings resolvedPalette];
    [self applyPanelTheme:palette];
    BBDisplayMode mode = settings.displayMode;
    BOOL permission = !AXIsProcessTrusted();
    BOOL showToast = (_toastUntil > now() && _toast.stringValue.length > 0);
    BOOL hasPreviewTarget = NO;
    if (mode == BBDisplayModeGrid) {
        for (BBCard *c in cards) {
            if (c.windowID && !c.isMinimized) { hasPreviewTarget = YES; break; }
        }
    }
    BOOL showSCBanner = hasPreviewTarget && !BBHasScreenCapturePermission();
    BOOL showStarBar = !settings.hideGitHubStarPrompt;

    NSSize maxSize = [settings resolvedMaxSizeForMode:mode screen:_screen];
    CGFloat primaryFont = settings.fontSize;
    CGFloat subFont = settings.subtitleFontSize;
    CGFloat toastH = showToast ? 22 : 0;
    CGFloat scBannerH = showSCBanner ? 36 : 0;
    CGFloat starBarH = showStarBar ? 28 : 0;
    CGFloat headerH = 44;
    CGFloat bottomPad = 10;

    _modeSwitchWrap.hidden = NO;
    _panelPinBtn.hidden = NO;
    [self updateModeSwitchAppearance:palette];
    [self updatePanelPinAppearance:palette];

    _heading.stringValue = cards.count > 0
        ? [NSString stringWithFormat:BBStr(@"切换  ·  %lu", @"Switcher  ·  %lu"), (unsigned long)cards.count]
        : @"BarBar";
    stylePillButton(_manageBtn, BBStr(@"管理 App", @"Manage"), palette.pillBackground, palette.pillText);

    CGFloat panelW = maxSize.width;
    CGFloat contentH = 0;
    NSUInteger gridCols = 1;
    CGFloat gridCardW = 0, gridCardH = 0, gridGap = 10;
    CGFloat listRowH = ceil(primaryFont * 1.35 + subFont * 1.35 + 18.0);

    if (cards.count > 0) {
        if (mode == BBDisplayModeGrid) {
            CGFloat maxInnerW = maxSize.width - 20.0;
            NSUInteger maxCols = (NSUInteger)MAX(2.0, floor((maxInnerW + gridGap) / (196.0 + gridGap)));
            CGFloat idealCardW = floor((maxInnerW - (maxCols - 1) * gridGap) / maxCols);
            if (cards.count < maxCols) {
                gridCols = cards.count;
                panelW = round(MAX(340.0, gridCols * idealCardW + (gridCols - 1) * gridGap + 20.0));
                gridCardW = floor((panelW - 20.0 - (gridCols - 1) * gridGap) / gridCols);
            } else {
                gridCols = maxCols;
                panelW = maxSize.width;
                gridCardW = idealCardW;
            }
            CGFloat previewH = round((gridCardW - 14.0) * 0.60);
            CGFloat footerH = ceil(primaryFont * 1.35 + subFont * 1.35 + 16.0);
            gridCardH = previewH + footerH + 10.0;
            NSUInteger rowCount = (cards.count + gridCols - 1) / gridCols;
            contentH = rowCount * gridCardH + (rowCount > 0 ? (rowCount - 1) * gridGap : 0) + 4.0;
        } else {
            contentH = cards.count * listRowH;
        }
    }

    CGFloat maxListAreaH = MAX(100.0, maxSize.height - headerH - scBannerH - toastH - bottomPad - starBarH);
    CGFloat visibleListH = (cards.count > 0) ? MIN(contentH, maxListAreaH) : 0;
    CGFloat panelH = cards.count > 0
        ? round(headerH + scBannerH + visibleListH + toastH + bottomPad + starBarH)
        : round((permission ? 128.0 : 94.0) + starBarH);
    if (cards.count == 0) panelW = MIN(maxSize.width, 380.0);

    [self layoutPanelWithWidth:panelW height:panelH];

    _scBanner.hidden = !showSCBanner;
    if (showSCBanner) {
        CGFloat by = panelH - headerH - scBannerH + 4;
        _scBanner.frame = NSMakeRect(12, by, panelW - 24, 28);
        _scBannerLabel.frame = NSMakeRect(10, 6, _scBanner.bounds.size.width - 96, 16);
        _scBannerBtn.frame = NSMakeRect(_scBanner.bounds.size.width - 80, 3, 74, 22);
    }

    _starBar.hidden = !showStarBar;
    if (showStarBar) {
        _starBar.frame = NSMakeRect(0, 0, panelW, starBarH);
        _starDivider.frame = NSMakeRect(14, starBarH - 0.5, panelW - 28, 0.5);
        _starActionBtn.frame = NSMakeRect(30, 3, panelW - 60, 22);
        _starDismissBtn.frame = NSMakeRect(panelW - 28, 5, 18, 18);
    }

    _toast.hidden = !showToast;
    if (showToast) {
        _toast.frame = NSMakeRect(16, starBarH + 8, panelW - 32, 16);
    }

    _empty.hidden = cards.count > 0;
    _empty.stringValue = message ?: @"";
    _empty.frame = NSMakeRect(16, panelH - 78, panelW - 32, 34);

    _permissionBtn.hidden = cards.count > 0 || !permission;
    _permissionBtn.frame = NSMakeRect(16, starBarH + 14, 218, 28);

    _scroll.hidden = cards.count == 0;
    _scroll.frame = NSMakeRect(10, starBarH + bottomPad + toastH, panelW - 20, visibleListH);

    CGFloat scrollY = _scroll.contentView.bounds.origin.y;
    for (NSView *v in _rows.subviews.copy) [v removeFromSuperview];
    CGFloat rw = _scroll.contentSize.width;
    _rows.frame = NSMakeRect(0, 0, rw, contentH);
    [_scroll.contentView scrollToPoint:NSMakePoint(0, MAX(0, MIN(scrollY, contentH - visibleListH)))];
    [_scroll reflectScrolledClipView:_scroll.contentView];
    _cardDisplayMode = mode;
    _cardPalette = palette;
    _cardPrimaryFont = primaryFont;
    _cardSubFont = subFont;
    _cardColumns = mode == BBDisplayModeGrid ? MAX(1, gridCols) : 1;
    _cardStride = mode == BBDisplayModeGrid ? gridCardH + gridGap : listRowH;
    _cardGapX = mode == BBDisplayModeGrid ? gridGap : 0.0;
    _cardTopOffset = mode == BBDisplayModeGrid ? 0.0 : 2.0;
    _cardSlotW = (mode == BBDisplayModeGrid)
        ? floor((rw - (gridCols - 1) * gridGap) / MAX(1, gridCols))
        : rw;
    _cardSlotH = (mode == BBDisplayModeGrid) ? gridCardH : (listRowH - 5.0);
    // Keep the full scroll extent, but mount only the viewport and one band on each side.
    _mountedCardRange = [self cardRangeInViewport:_scroll.documentVisibleRect padding:1];

    for (NSUInteger i = _mountedCardRange.location; i < NSMaxRange(_mountedCardRange); i++) {
        BBInteractiveRow *row = [self makeCardRowAtIndex:i];
        if (row) [_rows addSubview:row];
    }

    if (mode == BBDisplayModeGrid) [self syncGridImages];
    [self syncHoveredRowForScreenPoint:NSEvent.mouseLocation animated:NO];
}

- (NSRect)frameForCardSlotAtIndex:(NSUInteger)idx {
    NSUInteger cols = MAX(1, _cardColumns);
    NSUInteger col = idx % cols;
    NSUInteger row = idx / cols;
    return NSMakeRect(col * (_cardSlotW + _cardGapX),
                      row * _cardStride + _cardTopOffset,
                      _cardSlotW,
                      _cardSlotH);
}

- (BBInteractiveRow *)makeCardRowAtIndex:(NSUInteger)i {
    if (i >= _cards.count) return nil;
    BBCard *c = _cards[i];
    BBSettingsStore *settings = BBSettingsStore.sharedStore;
    BBThemePalette *palette = _cardPalette ?: [settings resolvedPalette];
    CGFloat primaryFont = _cardPrimaryFont > 0 ? _cardPrimaryFont : settings.fontSize;
    CGFloat subFont = _cardSubFont > 0 ? _cardSubFont : settings.subtitleFontSize;
    NSRect slotFrame = [self frameForCardSlotAtIndex:i];

    BBInteractiveRow *row = [[BBInteractiveRow alloc] initWithFrame:slotFrame];
    row.card = c;
    row.cardIndex = i;
    row.palette = palette;
    row.activeStyle = c.isActive;
    row.clickTarget = self;
    row.clickAction = @selector(chooseCard:);
    row.dragDelegate = self;
    [row setAccessibilityElement:YES];
    [row setAccessibilityRole:NSAccessibilityButtonRole];
    [row setAccessibilityLabel:c.caption.length ? [NSString stringWithFormat:@"%@ · %@", c.profile, c.caption] : c.profile];

    if (_cardDisplayMode == BBDisplayModeGrid) {
        CGFloat actualCardW = slotFrame.size.width;
        CGFloat gridCardH = slotFrame.size.height;
        CGFloat previewH = round((actualCardW - 14.0) * 0.60);

        // Preview area (top)
        NSRect previewFrame = NSMakeRect(7, 7, actualCardW - 14, previewH);
        NSView *previewBox = [[NSView alloc] initWithFrame:previewFrame];
        previewBox.wantsLayer = YES;
        previewBox.layer.cornerRadius = 7;
        previewBox.layer.masksToBounds = YES;
        previewBox.layer.backgroundColor = palette.previewBackdrop.CGColor;
        [row addSubview:previewBox];

        previewBox.layer.contentsGravity = kCAGravityResizeAspectFill;
        row.previewBox = previewBox;
        CGFloat bigIcon = MIN(42.0, previewH * 0.45);
        NSImageView *placeholder = [[NSImageView alloc] initWithFrame:NSMakeRect(
            round((previewFrame.size.width - bigIcon) / 2.0),
            round((previewFrame.size.height - bigIcon) / 2.0) + (c.isMinimized ? 8 : 0),
            bigIcon, bigIcon)];
        placeholder.image = c.icon;
        placeholder.imageScaling = NSImageScaleProportionallyUpOrDown;
        [previewBox addSubview:placeholder];
        row.previewPlaceholder = placeholder;
        if (c.isMinimized) {
            NSTextField *minTag = makeLabel(BBStr(@"已最小化", @"Minimized"), 10.5, NSFontWeightMedium, palette.secondaryText);
            minTag.alignment = NSTextAlignmentCenter;
            minTag.frame = NSMakeRect(6, 8, previewFrame.size.width - 12, 14);
            [previewBox addSubview:minTag];
        }

        if (c.isActive) {
            NSString *actStr = BBStr(@"当前", @"Active");
            CGFloat pillW = [settings isChinese] ? 32.0 : 42.0;
            NSView *pill = [[NSView alloc] initWithFrame:NSMakeRect(previewFrame.size.width - pillW - 6, previewFrame.size.height - 22, pillW, 16)];
            pill.wantsLayer = YES;
            pill.layer.cornerRadius = 5;
            pill.layer.backgroundColor = palette.activeBadgeBackground.CGColor;
            NSTextField *pillText = makeLabel(actStr, 9.5, NSFontWeightSemibold, palette.activeBadgeText);
            pillText.alignment = NSTextAlignmentCenter;
            pillText.frame = NSMakeRect(0, 1, pillW, 13);
            [pill addSubview:pillText];
            [previewBox addSubview:pill];
        }

        // Footer area (icon + title + subtitle)
        CGFloat footerY = 7 + previewH + 7;
        CGFloat footerH = gridCardH - footerY - 6;
        CGFloat smallIcon = MIN(26.0, MAX(18.0, round(primaryFont * 1.45)));
        NSImageView *iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(8, footerY + round((footerH - smallIcon) / 2.0), smallIcon, smallIcon)];
        iconView.image = c.icon;
        iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
        [row addSubview:iconView];

        CGFloat tx = 8 + smallIcon + 7;
        CGFloat tw = actualCardW - tx - 8;
        CGFloat pLineH = ceil(primaryFont * 1.32);
        CGFloat sLineH = ceil(subFont * 1.32);
        BOOL hasSub = c.caption.length > 0;

        NSTextField *primary = makeLabel(c.profile, primaryFont, NSFontWeightSemibold, palette.primaryText);
        primary.frame = hasSub
            ? NSMakeRect(tx, footerY, tw, pLineH)
            : NSMakeRect(tx, footerY + round((footerH - pLineH) / 2.0), tw, pLineH);
        [row addSubview:primary];

        if (hasSub) {
            NSTextField *secondary = makeLabel(c.caption, subFont, NSFontWeightRegular, palette.secondaryText);
            secondary.frame = NSMakeRect(tx, footerY + pLineH + 1, tw, sLineH);
            [row addSubview:secondary];
        }

        [self addCloseButtonToRow:row frame:NSMakeRect(13, 13, 20, 20) overThumbnail:YES];
        CGFloat activePillW = [settings isChinese] ? 32.0 : 42.0;
        CGFloat pinX = c.isActive
            ? (NSMaxX(previewFrame) - activePillW - 6.0 - 5.0 - 20.0)
            : (NSMaxX(previewFrame) - 6.0 - 20.0);
        NSRect gridPinFrame = NSMakeRect(pinX, 11.0, 20.0, 20.0);
        [self addPinButtonToRow:row idleFrame:gridPinFrame hoverFrame:gridPinFrame overThumbnail:YES];
    } else {
        // List Mode
        CGFloat iconSz = MIN(34.0, MAX(22.0, round(24.0 + (primaryFont - 13.0) * 0.9)));
        CGFloat pLineH = ceil(primaryFont * 1.32);
        CGFloat sLineH = ceil(subFont * 1.32);

        NSImageView *iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(10, round((row.bounds.size.height - iconSz) / 2.0), iconSz, iconSz)];
        iconView.image = c.icon;
        iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
        [row addSubview:iconView];

        CGFloat textX = 10 + iconSz + 9;
        CGFloat pillW = [settings isChinese] ? 34.0 : 44.0;
        BOOL isPinned = [BBPinnedWindowManager.sharedManager isWindowIDPinned:c.windowID];
        CGFloat rightReserve = c.isActive ? (pillW + (isPinned ? 34.0 : 12.0)) : (isPinned ? 34.0 : 28.0);
        CGFloat textW = row.bounds.size.width - textX - 10 - rightReserve;
        BOOL hasSub = c.caption.length > 0;
        CGFloat blockH = hasSub ? (pLineH + sLineH + 1) : pLineH;
        CGFloat startY = round((row.bounds.size.height - blockH) / 2.0);

        NSTextField *primary = makeLabel(c.profile, primaryFont, NSFontWeightSemibold, palette.primaryText);
        primary.frame = NSMakeRect(textX, startY, textW, pLineH);
        [row addSubview:primary];

        if (hasSub) {
            NSTextField *secondary = makeLabel(c.caption, subFont, NSFontWeightRegular, palette.secondaryText);
            secondary.frame = NSMakeRect(textX, startY + pLineH + 1, textW, sLineH);
            [row addSubview:secondary];
        }

        if (c.isActive) {
            CGFloat pillH = 18;
            NSView *pill = [[NSView alloc] initWithFrame:NSMakeRect(row.bounds.size.width - pillW - 10,
                                                                    round((row.bounds.size.height - pillH) / 2.0),
                                                                    pillW, pillH)];
            pill.wantsLayer = YES;
            pill.layer.cornerRadius = 5;
            pill.layer.backgroundColor = palette.activeBadgeBackground.CGColor;
            NSTextField *badge = makeLabel(BBStr(@"当前", @"Active"), 10.0, NSFontWeightSemibold, palette.activeBadgeText);
            badge.alignment = NSTextAlignmentCenter;
            badge.frame = NSMakeRect(0, 2, pillW, 14);
            [pill addSubview:badge];
            [row addSubview:pill];
            if (c.window) row.hoverFadeOutView = pill;
        }

        CGFloat btnY = round((row.bounds.size.height - 20.0) / 2.0);
        NSRect closeFrame = NSMakeRect(row.bounds.size.width - 30.0, btnY, 20.0, 20.0);
        [self addCloseButtonToRow:row frame:closeFrame overThumbnail:NO];
        CGFloat idlePinX = c.isActive ? (row.bounds.size.width - pillW - 10.0 - 6.0 - 20.0) : (row.bounds.size.width - 30.0);
        CGFloat hoverPinX = row.bounds.size.width - 56.0;
        [self addPinButtonToRow:row
                      idleFrame:NSMakeRect(idlePinX, btnY, 20.0, 20.0)
                     hoverFrame:NSMakeRect(hoverPinX, btnY, 20.0, 20.0)
                  overThumbnail:NO];
    }
    return row;
}

#pragma mark - Drag-to-Reorder Cards

- (void)cancelActiveDrag {
    if (!_draggingRow) return;
    [_draggingRow cancelDragVisuals];
    _draggingRow = nil;
    _dragOrderedRows = nil;
    _dragInitialCards = nil;
}

- (BOOL)rowCanBeginDrag:(BBInteractiveRow *)row {
    if (_draggingRow || _managing || _expanding || _collapsing || _animatingRemoval || _selecting) return NO;
    return row.card != nil && _cards.count > 1;
}

- (void)rowDidBeginDrag:(BBInteractiveRow *)row event:(NSEvent *)event {
    (void)event;
    if (_draggingRow || !row.card || _cards.count < 2) return;

    // Ensure every card slot is mounted so dragging across long scrollable lists never hits an empty gap.
    NSMutableDictionary<NSNumber *, BBInteractiveRow *> *byIndex = [NSMutableDictionary dictionaryWithCapacity:_cards.count];
    for (NSView *v in _rows.subviews) {
        if ([v isKindOfClass:[BBInteractiveRow class]]) {
            BBInteractiveRow *r = (BBInteractiveRow *)v;
            if (r.card) byIndex[@(r.cardIndex)] = r;
        }
    }
    NSMutableArray<BBInteractiveRow *> *ordered = [NSMutableArray arrayWithCapacity:_cards.count];
    for (NSUInteger i = 0; i < _cards.count; i++) {
        BBInteractiveRow *r = byIndex[@(i)];
        if (!r) {
            r = [self makeCardRowAtIndex:i];
            if (r) [_rows addSubview:r];
        }
        if (r) [ordered addObject:r];
    }
    _mountedCardRange = NSMakeRange(0, _cards.count);
    if (_cardDisplayMode == BBDisplayModeGrid) [self syncGridImages];

    NSUInteger startIdx = [ordered indexOfObjectIdenticalTo:row];
    if (startIdx == NSNotFound) return;

    for (BBInteractiveRow *r in ordered) {
        if (r != row) [r setHoveredState:NO animated:NO];
    }

    _draggingRow = row;
    _dragOrderedRows = ordered;
    _dragSourceIndex = startIdx;
    _dragCurrentIndex = startIdx;
    _dragInitialCards = _cards.copy;

    NSPoint winPt = [_panel convertPointFromScreen:NSEvent.mouseLocation];
    NSPoint rowsPt = [_rows convertPoint:winPt fromView:nil];
    _dragGrabOffset = NSMakePoint(rowsPt.x - row.frame.origin.x, rowsPt.y - row.frame.origin.y);

    // Raise the dragged row above all sibling cards without detaching its mouse-tracking responder.
    [_rows addSubview:row positioned:NSWindowAbove relativeTo:nil];
    row.alphaValue = 0.96;
}

- (NSUInteger)snappedDragTargetIndexForRawIndex:(NSUInteger)rawIdx {
    if (!_dragOrderedRows.count || !_draggingRow.card) return rawIdx;
    if (rawIdx >= _dragOrderedRows.count) rawIdx = _dragOrderedRows.count - 1;
    BBCard *srcCard = _draggingRow.card;
    BBCard *dstCard = _dragOrderedRows[rawIdx].card;
    if (!dstCard || srcCard.isChrome || !dstCard.isChrome) return rawIdx;

    // Non-Chrome apps cannot split Chrome's contiguous window block; snap to the block's leading/trailing edge.
    NSUInteger blockStart = rawIdx;
    while (blockStart > 0) {
        BBInteractiveRow *prev = _dragOrderedRows[blockStart - 1];
        if (prev == _draggingRow || prev.card.isChrome) {
            if (prev.card.isChrome) blockStart--;
            else break;
        } else {
            break;
        }
    }
    NSUInteger blockEnd = rawIdx;
    while (blockEnd + 1 < _dragOrderedRows.count) {
        BBInteractiveRow *next = _dragOrderedRows[blockEnd + 1];
        if (next == _draggingRow || next.card.isChrome) {
            if (next.card.isChrome) blockEnd++;
            else break;
        } else {
            break;
        }
    }
    if (blockStart == blockEnd) return rawIdx;
    return (rawIdx < _dragCurrentIndex) ? blockStart : blockEnd;
}

- (void)updateDragPositionForCurrentMouse {
    if (!_draggingRow || !_dragOrderedRows.count) return;
    NSPoint winPt = [_panel convertPointFromScreen:NSEvent.mouseLocation];
    NSPoint rowsPt = [_rows convertPoint:winPt fromView:nil];

    NSRect frame = _draggingRow.frame;
    CGFloat maxY = MAX(0.0, _rows.bounds.size.height - frame.size.height);
    if (_cardColumns > 1) {
        CGFloat maxX = MAX(0.0, _rows.bounds.size.width - frame.size.width);
        frame.origin.x = MIN(MAX(rowsPt.x - _dragGrabOffset.x, -6.0), maxX + 6.0);
    } else {
        frame.origin.x = 0.0;
    }
    frame.origin.y = MIN(MAX(rowsPt.y - _dragGrabOffset.y, 0.0), maxY);
    _draggingRow.frame = frame;

    NSUInteger cols = MAX(1, _cardColumns);
    NSInteger r = (NSInteger)floor(NSMidY(frame) / MAX(1.0, _cardStride));
    NSInteger c = (cols > 1) ? (NSInteger)floor(NSMidX(frame) / MAX(1.0, _cardSlotW + _cardGapX)) : 0;
    NSInteger maxRow = (NSInteger)((_dragOrderedRows.count + cols - 1) / cols) - 1;
    r = MIN(MAX(r, 0), MAX(0, maxRow));
    c = MIN(MAX(c, 0), (NSInteger)cols - 1);
    NSUInteger rawIdx = MIN((NSUInteger)(r * (NSInteger)cols + c), _dragOrderedRows.count - 1);
    NSUInteger targetIdx = [self snappedDragTargetIndexForRawIndex:rawIdx];

    if (targetIdx != _dragCurrentIndex && _dragCurrentIndex < _dragOrderedRows.count) {
        BBInteractiveRow *moving = _dragOrderedRows[_dragCurrentIndex];
        [_dragOrderedRows removeObjectAtIndex:_dragCurrentIndex];
        [_dragOrderedRows insertObject:moving atIndex:targetIdx];
        _dragCurrentIndex = targetIdx;

        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
            ctx.duration = 0.14;
            ctx.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
            for (NSUInteger i = 0; i < self->_dragOrderedRows.count; i++) {
                BBInteractiveRow *other = self->_dragOrderedRows[i];
                other.cardIndex = i;
                if (other == self->_draggingRow) continue;
                other.animator.frame = [self frameForCardSlotAtIndex:i];
            }
        } completionHandler:nil];
    }
}

- (void)stepDragAutoScroll {
    if (!_draggingRow) return;
    NSRect clipBounds = _scroll.contentView.bounds;
    CGFloat maxScrollY = MAX(0.0, _rows.frame.size.height - clipBounds.size.height);
    if (maxScrollY <= 0.5) return;

    NSPoint winPt = [_panel convertPointFromScreen:NSEvent.mouseLocation];
    NSPoint clipPt = [_scroll.contentView convertPoint:winPt fromView:nil];
    // clipBounds is flipped in FlippedRows coordinates: top edge is minY, bottom edge is maxY.
    CGFloat relY = clipPt.y - clipBounds.origin.y;
    CGFloat edgeBand = 30.0;
    CGFloat delta = 0.0;
    if (relY < edgeBand) {
        CGFloat intensity = MIN(1.0, (edgeBand - relY) / edgeBand);
        delta = -(6.0 + 12.0 * intensity);
    } else if (relY > clipBounds.size.height - edgeBand) {
        CGFloat intensity = MIN(1.0, (relY - (clipBounds.size.height - edgeBand)) / edgeBand);
        delta = (6.0 + 12.0 * intensity);
    }
    if (fabs(delta) < 0.5) return;

    CGFloat nextY = MIN(MAX(clipBounds.origin.y + delta, 0.0), maxScrollY);
    if (fabs(nextY - clipBounds.origin.y) < 0.5) return;
    [_scroll.contentView scrollToPoint:NSMakePoint(0, nextY)];
    [_scroll reflectScrolledClipView:_scroll.contentView];
    if (_cardDisplayMode == BBDisplayModeGrid) [self syncGridImages];
    [self updateDragPositionForCurrentMouse];
}

- (void)rowDidContinueDrag:(BBInteractiveRow *)row event:(NSEvent *)event {
    (void)event;
    if (row != _draggingRow) return;
    _outside = 0;
    [self updateDragPositionForCurrentMouse];
}

- (NSArray<BBCard *> *)cardsSortedByCurrentAppOrder:(NSArray<BBCard *> *)sourceCards
                                 chromeWindowOrder:(NSArray<BBCard *> *)chromeCards {
    NSArray<BBAppEntry *> *entries = [BBAppStore.sharedStore entries];
    NSMutableArray<BBCard *> *result = [NSMutableArray arrayWithCapacity:sourceCards.count];
    NSMutableSet<NSString *> *emitted = [NSMutableSet set];
    for (BBAppEntry *entry in entries) {
        if (entry.isChrome) {
            [result addObjectsFromArray:chromeCards];
            [emitted addObject:entry.identifier];
        } else {
            for (BBCard *c in sourceCards) {
                if ([c.entryIdentifier isEqualToString:entry.identifier]) {
                    [result addObject:c];
                    [emitted addObject:entry.identifier];
                    break;
                }
            }
        }
    }
    for (BBCard *c in sourceCards) {
        if (![emitted containsObject:c.entryIdentifier] && ![result containsObject:c]) {
            [result addObject:c];
        }
    }
    return result;
}

- (void)rowDidEndDrag:(BBInteractiveRow *)row cancelled:(BOOL)cancelled {
    if (row != _draggingRow) return;
    NSUInteger fromIdx = _dragSourceIndex;
    NSUInteger toIdx = _dragCurrentIndex;
    NSArray<BBInteractiveRow *> *ordered = _dragOrderedRows;
    NSArray<BBCard *> *initialCards = _dragInitialCards;

    _draggingRow = nil;
    _dragOrderedRows = nil;
    _dragInitialCards = nil;
    row.alphaValue = 1.0;

    NSArray<BBCard *> *finalCards = _cards;
    BOOL changed = NO;

    if (!cancelled && fromIdx != toIdx && fromIdx < initialCards.count && toIdx < ordered.count) {
        BBCard *srcCard = row.card;
        BOOL movedDown = (toIdx > fromIdx);
        BBCard *neighbor = movedDown ? ordered[toIdx - 1].card : ordered[toIdx + 1].card;

        if (srcCard && neighbor) {
            if (srcCard.isChrome && neighbor.isChrome && srcCard.window && neighbor.window) {
                changed = BBReorderChromeWindow(srcCard.window, neighbor.window, movedDown);
                if (changed) {
                    NSMutableArray<BBCard *> *reordered = [NSMutableArray arrayWithCapacity:ordered.count];
                    for (BBInteractiveRow *r in ordered) {
                        if (r.card) [reordered addObject:r.card];
                    }
                    finalCards = reordered;
                }
            } else if (![srcCard.entryIdentifier isEqualToString:neighbor.entryIdentifier]) {
                changed = [BBAppStore.sharedStore moveIdentifier:srcCard.entryIdentifier
                                            relativeToIdentifier:neighbor.entryIdentifier
                                                           after:movedDown];
                if (changed) {
                    NSMutableArray<BBCard *> *chromeCards = [NSMutableArray array];
                    for (BBCard *c in initialCards) {
                        if (c.isChrome) [chromeCards addObject:c];
                    }
                    finalCards = [self cardsSortedByCurrentAppOrder:initialCards chromeWindowOrder:chromeCards];
                }
            }
        }
    }

    _cards = finalCards.copy;
    NSUInteger settledIdx = [finalCards indexOfObjectIdenticalTo:row.card];
    NSUInteger settleSlot = (settledIdx != NSNotFound) ? settledIdx : (changed ? toIdx : fromIdx);
    NSRect settleFrame = [self frameForCardSlotAtIndex:MIN(settleSlot, MAX((NSUInteger)1, _cards.count) - 1)];
    NSUInteger gen = _generation;
    __weak App *weakSelf = self;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
        ctx.duration = 0.14;
        ctx.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        row.animator.frame = settleFrame;
    } completionHandler:^{
        App *strongSelf = weakSelf;
        if (!strongSelf || gen != strongSelf->_generation || !strongSelf->_panel.visible || strongSelf->_managing || strongSelf->_draggingRow) {
            return;
        }
        [strongSelf renderCards:strongSelf->_cards ?: @[] message:strongSelf->_empty.stringValue];
    }];
}

- (void)renderManageView {
    [BBWindowPreviewCache.sharedCache clear];
    NSArray<BBManageItem *> *items = _manageItems ?: @[];
    BBSettingsStore *settings = BBSettingsStore.sharedStore;
    BBThemePalette *palette = [settings resolvedPalette];
    [self applyPanelTheme:palette];
    CGFloat fontSz = MIN(16.0, MAX(11.5, settings.fontSize));
    CGFloat rowH = ceil(fontSz * 1.5 + 20.0);
    CGFloat w = 368;
    CGFloat listH = MIN(items.count * rowH, MIN(400, _screen.visibleFrame.size.height * 0.65));
    CGFloat h = items.count > 0 ? (listH + 54) : 96;

    [self layoutPanelWithWidth:w height:h];

    _modeSwitchWrap.hidden = YES;
    _panelPinBtn.hidden = YES;
    _scBanner.hidden = YES;
    _starBar.hidden = YES;
    _heading.stringValue = BBStr(@"管理 App", @"Manage Apps");
    stylePillButton(_manageBtn, BBStr(@"完成", @"Done"), palette.doneButtonBackground, palette.doneButtonText);

    _toast.hidden = YES;
    _permissionBtn.hidden = YES;

    _empty.hidden = items.count > 0;
    _empty.stringValue = BBStr(@"没有检测到正在运行的常规桌面 App", @"No running desktop apps detected");
    _empty.frame = NSMakeRect(16, h - 76, w - 32, 32);

    _scroll.hidden = items.count == 0;
    _scroll.frame = NSMakeRect(10, 10, w - 20, listH);

    CGFloat scrollY = _scroll.contentView.bounds.origin.y;
    for (NSView *v in _rows.subviews.copy) [v removeFromSuperview];
    CGFloat rw = _scroll.contentSize.width;
    _rows.frame = NSMakeRect(0, 0, rw, items.count * rowH);

    for (NSUInteger i = 0; i < items.count; i++) {
        BBManageItem *item = items[i];
        BBInteractiveRow *row = [[BBInteractiveRow alloc] initWithFrame:NSMakeRect(0, i * rowH + 2, rw, rowH - 4)];
        row.manageItem = item;
        row.palette = palette;
        row.activeStyle = item.added;
        row.clickTarget = self;
        row.clickAction = @selector(toggleManageRow:);
        [row setAccessibilityElement:YES];
        [row setAccessibilityRole:NSAccessibilityCheckBoxRole];
        [row setAccessibilityLabel:item.entry.displayName];

        NSImageView *checkView = [[NSImageView alloc] initWithFrame:NSMakeRect(10, round((row.bounds.size.height - 16) / 2.0), 16, 16)];
        NSString *sym = item.added ? @"checkmark.circle.fill" : @"circle";
        checkView.image = [NSImage imageWithSystemSymbolName:sym accessibilityDescription:item.added ? @"已添加" : @"未添加"];
        checkView.contentTintColor = item.added ? palette.checkSelectedColor : palette.checkUnselectedColor;
        [row addSubview:checkView];

        NSImageView *iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(34, round((row.bounds.size.height - 20) / 2.0), 20, 20)];
        iconView.image = item.icon;
        iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
        [row addSubview:iconView];

        NSString *tagText = nil;
        if (!item.running) tagText = BBStr(@"未运行", @"Not Running");
        else if (item.entry.isChrome) tagText = BBStr(@"按窗口展开", @"Per Window");
        CGFloat tagW = tagText ? 76 : 0;

        CGFloat lineH = ceil(fontSz * 1.32);
        NSTextField *nameLabel = makeLabel(item.entry.displayName, fontSz, item.added ? NSFontWeightSemibold : NSFontWeightRegular,
                                           item.running ? palette.primaryText : palette.secondaryText);
        nameLabel.frame = NSMakeRect(62, round((row.bounds.size.height - lineH) / 2.0), row.bounds.size.width - 72 - tagW, lineH);
        [row addSubview:nameLabel];

        if (tagText) {
            NSTextField *tag = makeLabel(tagText, 10.5, NSFontWeightRegular, palette.secondaryText);
            tag.alignment = NSTextAlignmentRight;
            tag.frame = NSMakeRect(row.bounds.size.width - tagW - 10, round((row.bounds.size.height - 14) / 2.0), tagW, 14);
            [row addSubview:tag];
        }

        [_rows addSubview:row];
    }

    [_scroll.contentView scrollToPoint:NSMakePoint(0, MAX(0, MIN(scrollY, MAX(0, _rows.frame.size.height - listH))))];
    [_scroll reflectScrolledClipView:_scroll.contentView];
    [self syncHoveredRowForScreenPoint:NSEvent.mouseLocation animated:NO];
}

- (void)toggleManageRow:(BBInteractiveRow *)row {
    BBManageItem *item = row.manageItem;
    if (!item) return;
    [BBAppStore.sharedStore toggleEntry:item.entry];
    _manageItems = [BBAppStore.sharedStore manageItems];
    [self renderManageView];
}

- (void)togglePinCard:(BBInteractiveRow *)row {
    BBCard *card = row.card;
    if (!card) return;
    _outside = 0;
    BBThemePalette *palette = [BBSettingsStore.sharedStore resolvedPalette];
    __weak App *weakSelf = self;
    BBPinToggleResult res = [BBPinnedWindowManager.sharedManager togglePinForCard:card
                                                                          palette:palette
                                                                           screen:_screen
                                                                         onChange:^{
        App *strongSelf = weakSelf;
        if (strongSelf && strongSelf->_panel.visible && !strongSelf->_managing && !strongSelf->_draggingRow) {
            [strongSelf renderCards:strongSelf->_cards ?: @[] message:strongSelf->_empty.stringValue];
        }
    }];
    if (res == BBPinToggleResultNeedsPermission) {
        _toast.stringValue = BBStr(@"请先开启「屏幕录制」权限以使用实时置顶浮窗", @"Enable Screen Recording to pin live floating windows");
        _toastUntil = now() + 2.4;
        [self renderCards:_cards ?: @[] message:_empty.stringValue];
        [BBPermissionGuide.sharedGuide showWithFocus:BBPermissionFocusScreenRecording autoOpenSettings:NO];
    } else if (res == BBPinToggleResultLimitReached) {
        _toast.stringValue = BBStr(@"最多同时置顶 4 个窗口，请先取消其中一个", @"Up to 4 pinned windows at once — unpin one first");
        _toastUntil = now() + 2.2;
        [self renderCards:_cards ?: @[] message:_empty.stringValue];
    } else if (res == BBPinToggleResultUnavailable) {
        _toast.stringValue = BBStr(@"该应用当前没有可置顶的窗口", @"No active window available to pin");
        _toastUntil = now() + 1.8;
        [self renderCards:_cards ?: @[] message:_empty.stringValue];
    }
}

- (void)closeCard:(BBInteractiveRow *)row {
    BBCard *card = row.card;
    if (!card.window) return;
    _outside = 0;
    row.closeButton.enabled = NO;
    NSUInteger gen = _generation;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
        @autoreleasepool {
            BOOL ok = BBCloseCard(card);
            dispatch_async(dispatch_get_main_queue(), ^{
                if (gen != self->_generation || !self->_panel.visible || self->_managing) return;
                row.closeButton.enabled = YES;
                if (ok) {
                    // Closing a window need not remove the app card (and may show a save prompt).
                    [self refresh];
                } else {
                    self->_toast.stringValue = BBStr(@"该窗口不支持直接关闭，请切换后手动关闭", @"This window cannot be closed directly");
                    self->_toastUntil = now() + 1.8;
                    [self renderCards:self->_cards ?: @[] message:self->_empty.stringValue];
                }
            });
        }
    });
}

- (void)chooseCard:(BBInteractiveRow *)row {
    BBCard *card = row.card;
    if (!card || _selecting) return;
    _selecting = YES;
    NSUInteger gen = _generation;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
        @autoreleasepool {
            BOOL ok = BBSelect(card);
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_selecting = NO;
                if (gen != self->_generation) return;
                if (ok) {
                    // Optimistically update cached active card so the next hover renders the new active state on frame 1.
                    for (BBCard *c in self->_cards) {
                        c.isActive = (c == card);
                    }
                    if (self->_panelPinned) {
                        [self renderCards:self->_cards ?: @[] message:self->_empty.stringValue];
                    } else {
                        [self hideImmediate];
                    }
                } else {
                    self->_toast.stringValue = BBStr(@"暂时无法打开或切换，已刷新列表", @"Couldn't open or switch — list refreshed");
                    self->_toastUntil = now() + 1.8;
                    [self renderCards:self->_cards ?: @[] message:self->_empty.stringValue];
                    [self refresh];
                }
            });
        }
    });
}

@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        __attribute__((objc_precise_lifetime)) App *delegate = [App new];
        app.delegate = delegate;
        [app run];
        (void)delegate;
        return 0;
    }
}
