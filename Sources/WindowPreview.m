#import "WindowPreview.h"
#import <ScreenCaptureKit/ScreenCaptureKit.h>

static const NSTimeInterval kPreviewTTLSeconds = 4.0;
static const NSUInteger kMaxCachedPreviews = 16;

BOOL BBHasScreenCapturePermission(void) {
    return CGPreflightScreenCaptureAccess();
}

BOOL BBRequestScreenCapturePermission(void) {
    return CGRequestScreenCaptureAccess();
}

@interface BBPreviewEntry : NSObject
@property(nonatomic, strong) NSImage *image;
@property(nonatomic, assign) NSTimeInterval capturedAt;
@end

@implementation BBPreviewEntry
@end

@implementation BBWindowPreviewCache {
    NSMutableDictionary<NSNumber *, BBPreviewEntry *> *_cache;
    NSMutableSet<NSNumber *> *_inFlight;
    BOOL _fetchingList;
}

+ (instancetype)sharedCache {
    static BBWindowPreviewCache *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [BBWindowPreviewCache new];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    _cache = [NSMutableDictionary dictionary];
    _inFlight = [NSMutableSet set];
    return self;
}

- (nullable NSImage *)cachedImageForWindowID:(CGWindowID)windowID {
    if (windowID == 0) return nil;
    @synchronized (self) {
        return _cache[@(windowID)].image;
    }
}

- (void)clear {
    @synchronized (self) {
        [_cache removeAllObjects];
        [_inFlight removeAllObjects];
    }
}

- (void)evictIfNeededLocked {
    while (_cache.count > kMaxCachedPreviews) {
        NSNumber *oldestKey = nil;
        NSTimeInterval oldestTime = DBL_MAX;
        for (NSNumber *k in _cache) {
            NSTimeInterval t = _cache[k].capturedAt;
            if (t < oldestTime) {
                oldestTime = t;
                oldestKey = k;
            }
        }
        if (!oldestKey) break;
        [_cache removeObjectForKey:oldestKey];
    }
}

- (void)refreshPreviewsForCards:(NSArray<BBCard *> *)cards
                       onUpdate:(void (^)(void))onUpdate {
    if (!BBHasScreenCapturePermission() || cards.count == 0) return;

    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    NSMutableSet<NSNumber *> *liveIDs = [NSMutableSet set];
    NSMutableArray<NSNumber *> *neededIDs = [NSMutableArray array];

    @synchronized (self) {
        for (BBCard *c in cards) {
            if (c.windowID == 0) continue;
            NSNumber *key = @(c.windowID);
            [liveIDs addObject:key];
            if (c.isMinimized) continue;
            BBPreviewEntry *existing = _cache[key];
            if (existing && (now - existing.capturedAt) < kPreviewTTLSeconds) continue;
            if ([_inFlight containsObject:key]) continue;
            if (neededIDs.count >= kMaxCachedPreviews) continue;
            [neededIDs addObject:key];
        }

        for (NSNumber *key in _cache.allKeys.copy) {
            if (![liveIDs containsObject:key]) {
                [_cache removeObjectForKey:key];
            }
        }

        if (neededIDs.count == 0 || _fetchingList) return;
        _fetchingList = YES;
        for (NSNumber *key in neededIDs) [_inFlight addObject:key];
    }

    if (@available(macOS 14.0, *)) {
        [SCShareableContent getShareableContentExcludingDesktopWindows:YES
                                                   onScreenWindowsOnly:NO
                                                     completionHandler:^(SCShareableContent * _Nullable content, NSError * _Nullable error) {
            @autoreleasepool {
                (void)error;
                @synchronized (self) {
                    self->_fetchingList = NO;
                }
                if (!content) {
                    @synchronized (self) {
                        for (NSNumber *key in neededIDs) [self->_inFlight removeObject:key];
                    }
                    return;
                }

                NSMutableDictionary<NSNumber *, SCWindow *> *byID = [NSMutableDictionary dictionaryWithCapacity:content.windows.count];
                for (SCWindow *w in content.windows) {
                    byID[@(w.windowID)] = w;
                }

                dispatch_group_t group = dispatch_group_create();
                __block BOOL anyUpdated = NO;

                for (NSNumber *key in neededIDs) {
                    SCWindow *scWin = byID[key];
                    if (!scWin || scWin.frame.size.width < 40 || scWin.frame.size.height < 40) {
                        @synchronized (self) { [self->_inFlight removeObject:key]; }
                        continue;
                    }

                    SCContentFilter *filter = [[SCContentFilter alloc] initWithDesktopIndependentWindow:scWin];
                    SCStreamConfiguration *cfg = [SCStreamConfiguration new];
                    CGFloat aspect = scWin.frame.size.height / MAX(1.0, scWin.frame.size.width);
                    // 360px wide gives crisp ~1.8-2x Retina quality on ~190pt grid tiles with ~44% less memory.
                    NSUInteger targetW = 360;
                    NSUInteger targetH = (NSUInteger)llround(MIN(MAX(targetW * aspect, 140.0), 320.0));
                    cfg.width = targetW;
                    cfg.height = targetH;
                    cfg.showsCursor = NO;
                    cfg.scalesToFit = YES;

                    dispatch_group_enter(group);
                    [SCScreenshotManager captureImageWithFilter:filter
                                                  configuration:cfg
                                              completionHandler:^(CGImageRef _Nullable cgImg, NSError * _Nullable capErr) {
                        @autoreleasepool {
                            (void)capErr;
                            if (cgImg) {
                                NSSize pts = NSMakeSize(CGImageGetWidth(cgImg) / 2.0, CGImageGetHeight(cgImg) / 2.0);
                                NSImage *img = [[NSImage alloc] initWithCGImage:cgImg size:pts];
                                BBPreviewEntry *entry = [BBPreviewEntry new];
                                entry.image = img;
                                entry.capturedAt = NSProcessInfo.processInfo.systemUptime;
                                @synchronized (self) {
                                    self->_cache[key] = entry;
                                    [self evictIfNeededLocked];
                                }
                                anyUpdated = YES;
                            }
                            @synchronized (self) {
                                [self->_inFlight removeObject:key];
                            }
                            dispatch_group_leave(group);
                        }
                    }];
                }

                dispatch_group_notify(group, dispatch_get_main_queue(), ^{
                    if (anyUpdated && onUpdate) onUpdate();
                });
            }
        }];
    } else {
        @synchronized (self) {
            _fetchingList = NO;
            for (NSNumber *key in neededIDs) [_inFlight removeObject:key];
        }
    }
}

@end
