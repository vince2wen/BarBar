#import "NotchReveal.h"
#import <QuartzCore/QuartzCore.h>
#import <math.h>

NSRect BBHoverTriggerRect(NSRect screen, CGFloat width, CGFloat depth) {
    CGFloat w = MIN(screen.size.width, MAX(80.0, width));
    CGFloat d = MIN(MAX(4.0, depth), MAX(4.0, screen.size.height));
    return NSMakeRect(round(NSMidX(screen) - w / 2.0), NSMaxY(screen) - d, round(w), d);
}

NSRect BBRevealRectAxes(NSSize full, NSSize compact, CGFloat progressX, CGFloat progressY) {
    CGFloat px = MIN(1.0, MAX(0.0, progressX));
    CGFloat py = MIN(1.0, MAX(0.0, progressY));
    CGFloat startW = MIN(compact.width, full.width);
    CGFloat startH = MIN(compact.height, full.height);
    CGFloat w = startW + (full.width - startW) * px;
    CGFloat h = startH + (full.height - startH) * py;
    return NSMakeRect((full.width - w) / 2.0, full.height - h, w, h);
}

static CGFloat easeOutCubic(CGFloat x) {
    CGFloat u = 1.0 - MIN(1.0, MAX(0.0, x));
    return 1.0 - u * u * u;
}

static CGFloat easeInOutCubic(CGFloat x) {
    CGFloat t = MIN(1.0, MAX(0.0, x));
    return (t < 0.5) ? (4.0 * t * t * t) : (1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0);
}

void BBNotchRevealEvaluate(CGFloat t,
                           BOOL expanding,
                           CGFloat * _Nullable outX,
                           CGFloat * _Nullable outY,
                           CGFloat * _Nullable outContentAlpha,
                           CGFloat * _Nullable outSurfaceAlpha) {
    CGFloat u = MIN(1.0, MAX(0.0, t));
    CGFloat px = 0, py = 0, ca = 0, sa = 1;
    if (expanding) {
        // Horizontal unfurl leads smoothly out of the notch; vertical drop trails by ~12% phase.
        CGFloat tx = MIN(1.0, u / 0.74);
        CGFloat ty = MIN(1.0, MAX(0.0, (u - 0.12) / 0.88));
        px = easeOutCubic(tx);
        py = 1.0 - pow(1.0 - ty, 3.2);
        ca = MIN(1.0, MAX(0.0, (py - 0.30) / 0.45));
        sa = MIN(1.0, MAX(0.0, u / 0.16));
    } else {
        // Mirror collapse: content fades first, height tucks smoothly all the way up while width draws in,
        // and surface alpha reaches 0 cleanly before the end so no ghost pill lingers over the menu bar.
        CGFloat ty = MIN(1.0, u / 0.88);
        CGFloat tx = MIN(1.0, MAX(0.0, (u - 0.12) / 0.84));
        py = 1.0 - easeInOutCubic(ty);
        px = 1.0 - easeInOutCubic(tx);
        ca = 1.0 - MIN(1.0, MAX(0.0, u / 0.34));
        sa = 1.0 - easeInOutCubic(MIN(1.0, MAX(0.0, (u - 0.56) / 0.38)));
    }
    if (outX) *outX = px;
    if (outY) *outY = py;
    if (outContentAlpha) *outContentAlpha = ca;
    if (outSurfaceAlpha) *outSurfaceAlpha = sa;
}

NSRect BBRevealRect(NSSize full, NSSize compact, CGFloat progress) {
    CGFloat px = 0, py = 0;
    BBNotchRevealEvaluate(progress, YES, &px, &py, NULL, NULL);
    return BBRevealRectAxes(full, compact, px, py);
}

// maskImage clips the native backdrop as well as the view's own layers.
static NSImage *bottomRoundedMask(NSInteger radius) {
    NSInteger clamped = MIN(18, MAX(10, radius));
    static NSImage *masks[9]; // Safe bounded cache for radii [10..18].
    NSInteger idx = clamped - 10;
    NSImage *mask = masks[idx];
    if (!mask) {
        CGFloat side = clamped * 2 + 2;
        mask = [NSImage imageWithSize:NSMakeSize(side, side) flipped:NO drawingHandler:^BOOL(NSRect rect) {
            [NSColor.blackColor setFill];
            [[NSBezierPath bezierPathWithRoundedRect:rect xRadius:clamped yRadius:clamped] fill];
            NSRectFill(NSMakeRect(0, side / 2.0, side, side / 2.0));
            return YES;
        }];
        mask.capInsets = NSEdgeInsetsMake(1, clamped, clamped, clamped);
        mask.resizingMode = NSImageResizingModeStretch;
        masks[idx] = mask;
    }
    return mask;
}

static NSImage *allRoundedMask(NSInteger radius) {
    NSInteger clamped = MIN(18, MAX(10, radius));
    static NSImage *masks[9]; // Safe bounded cache for radii [10..18].
    NSInteger idx = clamped - 10;
    NSImage *mask = masks[idx];
    if (!mask) {
        CGFloat side = clamped * 2 + 4;
        mask = [NSImage imageWithSize:NSMakeSize(side, side) flipped:NO drawingHandler:^BOOL(NSRect rect) {
            [NSColor.blackColor setFill];
            [[NSBezierPath bezierPathWithRoundedRect:rect xRadius:clamped yRadius:clamped] fill];
            return YES;
        }];
        mask.capInsets = NSEdgeInsetsMake(clamped, clamped, clamped, clamped);
        mask.resizingMode = NSImageResizingModeStretch;
        masks[idx] = mask;
    }
    return mask;
}

static CGPathRef createBottomRoundedPath(CGRect r, CGFloat radius) {
    CGFloat rad = MIN(radius, MIN(r.size.width / 2.0, r.size.height / 2.0));
    CGMutablePathRef path = CGPathCreateMutable();
    // Non-flipped AppKit/CALayer coordinates: bottom = minY, top = maxY.
    CGPathMoveToPoint(path, NULL, CGRectGetMinX(r), CGRectGetMaxY(r));
    CGPathAddLineToPoint(path, NULL, CGRectGetMaxX(r), CGRectGetMaxY(r));
    CGPathAddLineToPoint(path, NULL, CGRectGetMaxX(r), CGRectGetMinY(r) + rad);
    CGPathAddArcToPoint(path, NULL, CGRectGetMaxX(r), CGRectGetMinY(r), CGRectGetMaxX(r) - rad, CGRectGetMinY(r), rad);
    CGPathAddLineToPoint(path, NULL, CGRectGetMinX(r) + rad, CGRectGetMinY(r));
    CGPathAddArcToPoint(path, NULL, CGRectGetMinX(r), CGRectGetMinY(r), CGRectGetMinX(r), CGRectGetMinY(r) + rad, rad);
    CGPathCloseSubpath(path);
    return path;
}

static CGPathRef createAllRoundedPath(CGRect r, CGFloat radius) {
    CGFloat rad = MIN(radius, MIN(r.size.width / 2.0, r.size.height / 2.0));
    return CGPathCreateWithRoundedRect(r, rad, rad, NULL);
}

@implementation BBNotchRevealView {
    CALayer *_shadowLayer;
    NSView *_notchCapView;
    CAGradientLayer *_notchCapLayer;
    CGFloat _progressX;
    CGFloat _progressY;
    CGFloat _contentAlpha;
    CGFloat _surfaceAlpha;
    NSTimer *_timer;
}

- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.wantsLayer = YES;
        self.layer.masksToBounds = NO;

        _shadowLayer = [CALayer layer];
        _shadowLayer.shadowOffset = CGSizeMake(0, -3);
        _shadowLayer.shadowRadius = 7.5;
        _shadowLayer.shadowOpacity = 0.0;
        _shadowLayer.shadowColor = NSColor.blackColor.CGColor;
        [self.layer addSublayer:_shadowLayer];

        _surface = [NSVisualEffectView new];
        _surface.state = NSVisualEffectStateActive;
        _surface.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        _surface.wantsLayer = YES;
        _surface.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
        _surface.layer.masksToBounds = YES;
        _surface.layer.borderWidth = 1.0;
        [self addSubview:_surface];

        // Solid #000000 cap + smooth downward gradient to seamlessly merge the physical MacBook notch in dark mode.
        _notchCapView = [[NSView alloc] initWithFrame:NSZeroRect];
        _notchCapView.wantsLayer = YES;
        _notchCapView.hidden = YES;
        _notchCapLayer = [CAGradientLayer layer];
        _notchCapLayer.startPoint = CGPointMake(0.5, 1.0); // Top in non-flipped coordinates
        _notchCapLayer.endPoint = CGPointMake(0.5, 0.0);   // Bottom
        _notchCapLayer.colors = @[
            (id)[NSColor colorWithSRGBRed:0 green:0 blue:0 alpha:1.0].CGColor,
            (id)[NSColor colorWithSRGBRed:0 green:0 blue:0 alpha:1.0].CGColor,
            (id)[NSColor colorWithSRGBRed:0 green:0 blue:0 alpha:0.0].CGColor
        ];
        _notchCapView.layer = _notchCapLayer;
        [_surface addSubview:_notchCapView];

        _content = [NSView new];
        [_surface addSubview:_content];
    }
    return self;
}

- (void)dealloc {
    [_timer invalidate];
    _timer = nil;
}

- (NSView *)hitTest:(NSPoint)point {
    NSPoint local = [self convertPoint:point fromView:self.superview];
    if (!NSPointInRect(local, _surface.frame)) return nil;
    return [super hitTest:point];
}

- (void)layout {
    [super layout];
    [self applyReveal];
}

- (void)setCompactSize:(NSSize)size {
    _compactSize = size;
    self.needsLayout = YES;
}

- (void)setTopInset:(CGFloat)topInset {
    _topInset = MAX(0.0, topInset);
    self.needsLayout = YES;
}

- (void)setNotchBlendHeight:(CGFloat)notchBlendHeight {
    _notchBlendHeight = MAX(0.0, notchBlendHeight);
    self.needsLayout = YES;
}

- (void)setAllCornersRounded:(BOOL)allCornersRounded {
    _allCornersRounded = allCornersRounded;
    self.needsLayout = YES;
}

- (void)setShadowPadding:(CGFloat)shadowPadding {
    _shadowPadding = MAX(0.0, shadowPadding);
    self.needsLayout = YES;
}

- (void)setDarkShadow:(BOOL)darkShadow {
    _darkShadow = darkShadow;
    [self applyReveal];
}

- (void)cancelAnimation {
    [_timer invalidate];
    _timer = nil;
}

- (void)applyReveal {
    CGFloat pad = _shadowPadding;
    CGFloat topPad = _allCornersRounded ? 12.0 : 0.0;
    NSSize boundsSize = self.bounds.size;
    NSSize visualFull = NSMakeSize(MAX(0.0, boundsSize.width - pad * 2.0),
                                   MAX(0.0, boundsSize.height - pad - topPad));
    NSRect relClip = BBRevealRectAxes(visualFull, _compactSize, _progressX, _progressY);
    NSRect clip = NSMakeRect(relClip.origin.x + pad, relClip.origin.y + pad, relClip.size.width, relClip.size.height);

    CGFloat avgP = (_progressX + _progressY) * 0.5;
    NSInteger radius = MIN(18, MAX(10, lround(11.0 + 7.0 * avgP)));

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    // Hide surface completely once alpha or height is negligible to eliminate any backdrop ghosting.
    BOOL visibleSurface = (_surfaceAlpha > 0.01 && clip.size.height > 1.0 && clip.size.width > 1.0);
    _surface.hidden = !visibleSurface;
    _surface.frame = clip;
    _surface.alphaValue = visibleSurface ? _surfaceAlpha : 0.0;
    _surface.layer.cornerRadius = radius;
    _surface.layer.maskedCorners = _allCornersRounded
        ? (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner | kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner)
        : (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner);
    NSImage *mask = _allCornersRounded ? allRoundedMask(radius) : bottomRoundedMask(radius);
    if (_surface.maskImage != mask) _surface.maskImage = mask;

    // Physical notch dark blend cap (solid #000000 across the hardware notch, fading smoothly into theme tint below).
    BOOL showCap = (!_allCornersRounded && _notchBlendHeight > 0.5 && visibleSurface);
    _notchCapView.hidden = !showCap;
    if (showCap) {
        CGFloat fadeSpan = 34.0;
        CGFloat capH = MIN(clip.size.height, _notchBlendHeight + fadeSpan);
        _notchCapView.frame = NSMakeRect(0, clip.size.height - capH, clip.size.width, capH);
        _notchCapLayer.frame = _notchCapView.bounds;
        CGFloat solidFrac = (capH > 1.0) ? MIN(0.95, _notchBlendHeight / capH) : 1.0;
        _notchCapLayer.locations = @[@0.0, @(solidFrac), @1.0];
    }

    // Subtle 5pt settle lift while content fades in so cards glide naturally into place.
    CGFloat settleOffset = (1.0 - _contentAlpha) * 5.0;
    CGFloat headerInset = _allCornersRounded ? 0.0 : ((_topInset > 0.0) ? _topInset : _compactSize.height);
    CGFloat contentH = MAX(0.0, visualFull.height - headerInset);
    _content.frame = NSMakeRect(-relClip.origin.x, -relClip.origin.y + settleOffset, visualFull.width, contentH);
    _content.alphaValue = _contentAlpha;

    // GPU-driven tight shadow well inside shadowPadding (32pt >> 7.5pt radius -> 0 alpha at window boundary).
    _shadowLayer.frame = self.bounds;
    CGFloat baseOpacity = _darkShadow ? 0.24f : 0.14f;
    _shadowLayer.shadowOpacity = visibleSurface
        ? (float)(baseOpacity * _surfaceAlpha * MIN(1.0, 0.35 + 0.65 * _progressY))
        : 0.0f;
    _shadowLayer.shadowRadius = _darkShadow ? 7.5 : 6.5;
    if (visibleSurface) {
        CGPathRef sp = NULL;
        if (_allCornersRounded) {
            sp = createAllRoundedPath(clip, (CGFloat)radius);
        } else {
            CGFloat topTrim = MIN(10.0, MAX(0.0, clip.size.height - (CGFloat)radius * 2.0));
            CGRect shadowRect = CGRectMake(clip.origin.x, clip.origin.y, clip.size.width, MAX(1.0, clip.size.height - topTrim));
            sp = createBottomRoundedPath(shadowRect, (CGFloat)radius);
        }
        _shadowLayer.shadowPath = sp;
        CGPathRelease(sp);
    } else {
        _shadowLayer.shadowPath = NULL;
    }
    [CATransaction commit];
}

- (void)setExpanded:(BOOL)expanded duration:(NSTimeInterval)duration completion:(nullable void (^)(void))completion {
    [_timer invalidate];
    _timer = nil;

    CGFloat target = expanded ? 1.0 : 0.0;
    BOOL skip = (duration < 0.005 || NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion);
    if (skip) {
        _progressX = target;
        _progressY = target;
        _contentAlpha = target;
        _surfaceAlpha = target;
        [self applyReveal];
        if (completion) completion();
        return;
    }

    CGFloat startX = _progressX;
    CGFloat startY = _progressY;
    CGFloat startCA = _contentAlpha;
    CGFloat startSA = _surfaceAlpha;
    // Scale duration proportionally if reversing mid-flight.
    CGFloat remaining = expanded ? (1.0 - MIN(startX, startY)) : MAX(startX, startY);
    NSTimeInterval effDur = MAX(0.04, duration * MAX(0.25, remaining));

    CFTimeInterval startTime = CACurrentMediaTime();
    NSInteger fps = MAX(60, self.window.screen.maximumFramesPerSecond);
    __weak typeof(self) weakSelf = self;
    _timer = [NSTimer timerWithTimeInterval:1.0 / (double)fps repeats:YES block:^(NSTimer *timer) {
        __strong typeof(self) strongSelf = weakSelf;
        if (!strongSelf) {
            [timer invalidate];
            return;
        }
        CGFloat t = MIN(1.0, (CACurrentMediaTime() - startTime) / effDur);
        CGFloat evalX = 0, evalY = 0, evalCA = 0, evalSA = 0;
        BBNotchRevealEvaluate(t, expanded, &evalX, &evalY, &evalCA, &evalSA);

        if (expanded) {
            strongSelf->_progressX = startX + (1.0 - startX) * evalX;
            strongSelf->_progressY = startY + (1.0 - startY) * evalY;
            strongSelf->_contentAlpha = MAX(startCA, evalCA);
            strongSelf->_surfaceAlpha = MAX(startSA, evalSA);
        } else {
            strongSelf->_progressX = startX * evalX;
            strongSelf->_progressY = startY * evalY;
            strongSelf->_contentAlpha = MIN(startCA, evalCA);
            strongSelf->_surfaceAlpha = MIN(startSA, evalSA);
        }

        if (t >= 1.0) {
            strongSelf->_progressX = target;
            strongSelf->_progressY = target;
            strongSelf->_contentAlpha = target;
            strongSelf->_surfaceAlpha = target;
        }
        [strongSelf applyReveal];

        if (t >= 1.0) {
            [timer invalidate];
            strongSelf->_timer = nil;
            if (completion) completion();
        }
    }];
    [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
}

@end
