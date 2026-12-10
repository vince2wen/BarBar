#import "WindowPreview.h"
#import <ScreenCaptureKit/ScreenCaptureKit.h>

static const NSTimeInterval kPreviewTTLSeconds = 4.0;
static const NSUInteger kBitmapBudget = 4 * 1024 * 1024;
static const NSUInteger kCaptureLanes = 2;
static const NSUInteger kMaxVisiblePreviews = 64;

BOOL BBHasScreenCapturePermission(void) { return CGPreflightScreenCaptureAccess(); }
BOOL BBRequestScreenCapturePermission(void) { return CGRequestScreenCaptureAccess(); }

@interface BBPreviewEntry : NSObject
@property(nonatomic, strong) NSImage *image;
@property(nonatomic) NSTimeInterval capturedAt;
@property(nonatomic) NSUInteger bytes;
@end
@implementation BBPreviewEntry @end

// Cache and scheduling state live on the main thread. ScreenCaptureKit does the
// capture asynchronously; only the resulting image crosses back to this queue.
@implementation BBWindowPreviewCache {
    NSMutableDictionary<NSNumber *, BBPreviewEntry *> *_cache;
    NSSet<NSNumber *> *_wanted;
    NSUInteger _cachedBytes, _epoch;
    BOOL _busy;
    void (^_whenFree)(void);
}

+ (instancetype)sharedCache {
    static BBWindowPreviewCache *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [BBWindowPreviewCache new]; });
    return instance;
}
- (instancetype)init {
    if ((self = [super init])) _cache = [NSMutableDictionary dictionary];
    return self;
}
- (NSImage *)cachedImageForWindowID:(CGWindowID)wid {
    return wid ? _cache[@(wid)].image : nil;
}
- (void)clear {
    _epoch++;
    _wanted = nil;
    _whenFree = nil;
    [_cache removeAllObjects];
    _cachedBytes = 0;
    // Don't free a lane here: the OS can still deliver an old screenshot.
}
- (void)finishBatch {
    _busy = NO;
    void (^retry)(void) = _whenFree;
    _whenFree = nil;
    if (retry) retry();
}
- (BOOL)storeImage:(CGImageRef)cg key:(NSNumber *)key {
    if (!cg || ![_wanted containsObject:key]) return NO;
    size_t row = CGImageGetBytesPerRow(cg), h = CGImageGetHeight(cg);
    NSUInteger share = kBitmapBudget / _wanted.count;
    if (!row || !h || row > share / h) return NO; // Check actual stride before retaining anything.
    NSUInteger cost = row * h, otherBytes = _cachedBytes - _cache[key].bytes;
    if (cost > kBitmapBudget - otherBytes) return NO;
    BBPreviewEntry *entry = [BBPreviewEntry new];
    entry.image = [[NSImage alloc] initWithCGImage:cg size:NSMakeSize(CGImageGetWidth(cg)/2., h/2.)];
    entry.image.cacheMode = NSImageCacheNever;
    entry.capturedAt = NSProcessInfo.processInfo.systemUptime;
    entry.bytes = cost;
    _cache[key] = entry;
    _cachedBytes = otherBytes + cost;
    return YES;
}
// Each lane starts its next window only after the previous completion has returned.
- (void)captureNext:(NSMutableArray<SCWindow *> *)remaining epoch:(NSUInteger)epoch
              group:(dispatch_group_t)group didStore:(void (^)(void))didStore API_AVAILABLE(macos(14.0)) {
    SCWindow *win = nil;
    while (epoch == _epoch && remaining.count) {
        SCWindow *next = remaining.lastObject; [remaining removeLastObject];
        if ([_wanted containsObject:@(next.windowID)]) { win = next; break; }
    }
    if (!win) { dispatch_group_leave(group); return; }
    NSNumber *key = @(win.windowID);
    CGFloat baseH = MIN(MAX(360.0 * win.frame.size.height / win.frame.size.width, 140.0), 320.0);
    NSUInteger w = 360, h = (NSUInteger)llround(baseH), share = kBitmapBudget / _wanted.count;
    // Keep the normal resolution unless simultaneous visible tiles need to share fewer bytes.
    while (w > 64 && ((w*4 + 255) / 256 * 256) * h > share) {
        w -= 8; h = (NSUInteger)llround(baseH * w / 360.0);
    }
    SCContentFilter *filter = [[SCContentFilter alloc] initWithDesktopIndependentWindow:win];
    SCStreamConfiguration *cfg = [SCStreamConfiguration new];
    cfg.width = w; cfg.height = h; cfg.pixelFormat = kCVPixelFormatType_32BGRA;
    cfg.showsCursor = NO; cfg.scalesToFit = YES;
    [SCScreenshotManager captureImageWithFilter:filter configuration:cfg completionHandler:^(CGImageRef image, NSError *error) {
        (void)error;
        id pixels = image ? CFBridgingRelease(CGImageRetain(image)) : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (epoch == self->_epoch && [self storeImage:(__bridge CGImageRef)pixels key:key]) didStore();
            [self captureNext:remaining epoch:epoch group:group didStore:didStore];
        });
    }];
}
- (void)refreshPreviewsForCards:(NSArray<BBCard *> *)cards onUpdate:(void (^)(void))onUpdate {
    if (!cards.count || !BBHasScreenCapturePermission()) { [self clear]; return; }
    NSMutableOrderedSet<NSNumber *> *ordered = [NSMutableOrderedSet orderedSet];
    for (BBCard *card in cards) {
        if (card.windowID && !card.isMinimized) [ordered addObject:@(card.windowID)];
        if (ordered.count >= kMaxVisiblePreviews) break;
    }
    if (!ordered.count) { [self clear]; return; }
    _wanted = [NSSet setWithArray:ordered.array];
    NSUInteger share = kBitmapBudget / _wanted.count;
    for (NSNumber *key in _cache.allKeys) {
        BBPreviewEntry *entry = _cache[key];
        if (![_wanted containsObject:key] || entry.bytes > share) {
            _cachedBytes -= entry.bytes;
            [_cache removeObjectForKey:key];
        }
    }
    NSMutableOrderedSet<NSNumber *> *needed = [NSMutableOrderedSet orderedSet];
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    for (NSNumber *key in ordered) {
        BBPreviewEntry *entry = _cache[key];
        if (!entry || now - entry.capturedAt >= kPreviewTTLSeconds) [needed addObject:key];
    }
    _whenFree = nil;
    if (!needed.count) return;
    if (_busy) {
        // Coalesce scrolling/reopening to one latest viewport, never a queue of captures.
        __weak BBWindowPreviewCache *weakSelf = self;
        _whenFree = ^{ [weakSelf refreshPreviewsForCards:cards onUpdate:onUpdate]; };
        return;
    }
    if (@available(macOS 14.0, *)) {
        _busy = YES;
        NSUInteger epoch = _epoch;
        [SCShareableContent getShareableContentExcludingDesktopWindows:YES onScreenWindowsOnly:NO completionHandler:^(SCShareableContent *content, NSError *error) {
            (void)error;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!content || epoch != self->_epoch) { [self finishBatch]; return; }
                NSMutableDictionary<NSNumber *, SCWindow *> *matches = [NSMutableDictionary dictionary];
                for (SCWindow *w in content.windows) {
                    NSNumber *key = @(w.windowID);
                    if ([needed containsObject:key] && w.frame.size.width >= 40 && w.frame.size.height >= 40) matches[key] = w;
                }
                NSMutableArray<SCWindow *> *remaining = [NSMutableArray array];
                for (NSNumber *key in needed.reverseObjectEnumerator) if (matches[key]) [remaining addObject:matches[key]];
                dispatch_group_t lanes = dispatch_group_create();
                __block BOOL changed = NO;
                NSUInteger count = MIN(kCaptureLanes, remaining.count);
                for (NSUInteger i=0; i<count; i++) {
                    dispatch_group_enter(lanes);
                    [self captureNext:remaining epoch:epoch group:lanes didStore:^{ changed = YES; }];
                }
                dispatch_group_notify(lanes,dispatch_get_main_queue(), ^{
                    if (changed && epoch == self->_epoch && onUpdate) onUpdate();
                    [self finishBatch];
                });
            });
        }];
    }
}
@end
