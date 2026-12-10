#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

// Top-center hover trigger rectangle anchored flush to the top edge of `screen`.
NSRect BBHoverTriggerRect(NSRect screen, CGFloat width, CGFloat depth);

// Computes the animated reveal sub-rect inside `full` using independent horizontal/vertical progress.
NSRect BBRevealRectAxes(NSSize full, NSSize compact, CGFloat progressX, CGFloat progressY);

// Convenience single-progress reveal rect (uses coordinated 2-axis choreography).
NSRect BBRevealRect(NSSize full, NSSize compact, CGFloat progress);

// Evaluates staggered 2-axis progress (horizontal leads expand; vertical leads collapse).
void BBNotchRevealEvaluate(CGFloat t,
                           BOOL expanding,
                           CGFloat * _Nullable outX,
                           CGFloat * _Nullable outY,
                           CGFloat * _Nullable outContentAlpha,
                           CGFloat * _Nullable outSurfaceAlpha);

@interface BBNotchRevealView : NSView
@property(nonatomic, readonly) NSVisualEffectView *surface;
@property(nonatomic, readonly) NSView *content;
@property(nonatomic, assign) NSSize compactSize;
@property(nonatomic, assign) CGFloat topInset;
@property(nonatomic, assign) CGFloat notchBlendHeight;   // >0 draws solid #000000 cap over hardware notch + smooth downward fade
@property(nonatomic, assign) BOOL allCornersRounded;     // YES for 4-corner rounded floating popover
@property(nonatomic, assign) BOOL useWindowShadow;       // YES when NSPanel uses native window shadow (disables internal CALayer shadow)
@property(nonatomic, assign) CGFloat shadowPadding;
@property(nonatomic, assign) BOOL darkShadow;
- (void)setExpanded:(BOOL)expanded duration:(NSTimeInterval)duration completion:(nullable void (^)(void))completion;
- (void)cancelAnimation;
@end

NS_ASSUME_NONNULL_END
