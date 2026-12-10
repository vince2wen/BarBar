// An opt-in AppKit benchmark. Substitute only the capture service: before each timed
// callback every delivered thumbnail changes. Don't capture or focus the user's apps.
#import "WindowPreview.h"
#import <objc/runtime.h>
#import <libproc.h>
#include <time.h>
#include <stdio.h>
static BOOL fixtureCapturePermission(void) { return YES; }
#define BBHasScreenCapturePermission fixtureCapturePermission
#define main BarBarOriginalMain
#import "main.m"
#undef main
#undef BBHasScreenCapturePermission

@interface BenchPanel : BBPanel
@property BOOL presented;
@end
@implementation BenchPanel
- (BOOL)isVisible { return self.presented; }
- (void)orderFrontRegardless { self.presented=YES; } // The real show path, without presenting a second switcher.
- (void)orderOut:(id)sender { (void)sender; self.presented=NO; }
@end
@interface FrameSource : BBWindowPreviewCache
@property(nonatomic,strong) NSDictionary<NSNumber *,NSImage *> *frames;
@property(nonatomic,copy) void (^ready)(void);
@property(nonatomic,copy) NSArray<BBCard *> *requested;
@end
@implementation FrameSource
- (NSImage *)cachedImageForWindowID:(CGWindowID)wid { return self.frames[@(wid)]; }
- (void)refreshPreviewsForCards:(NSArray<BBCard *> *)cards onUpdate:(void (^)(void))block { self.requested=cards; self.ready=block; }
- (void)clear { self.frames=nil; self.ready=nil; self.requested=nil; }
@end
static FrameSource *source;
static id frameSource(id self, SEL cmd) { (void)self; (void)cmd; return source; }
static NSUInteger noMouseButtons(id self, SEL cmd) { (void)self; (void)cmd; return 0; }
static uint64_t ns(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW); }
static void sample(const char *phase, int iter, uint64_t elapsed, NSUInteger rows, NSUInteger requested) {
    struct rusage_info_v4 r={}; if (proc_pid_rusage(getpid(),RUSAGE_INFO_V4,(rusage_info_t *)&r)) exit(2);
    printf("%s,%d,%.3f,%llu,%llu,%lu,%lu\n",phase,iter,elapsed/1000.,r.ri_phys_footprint,r.ri_lifetime_max_phys_footprint,(unsigned long)rows,(unsigned long)requested);
}
static NSImage *pixels(int seed) {
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(NULL,360,204,8,360*4,space,(CGBitmapInfo)kCGImageAlphaNoneSkipLast);
    CGContextSetRGBFillColor(ctx,((seed*7)%255)/255.,0.35,0.7,1);
    CGContextFillRect(ctx,CGRectMake(0,0,360,204));
    CGImageRef cg=CGBitmapContextCreateImage(ctx);
    NSImage *out=[[NSImage alloc] initWithCGImage:cg size:NSMakeSize(180,102)];
    CGImageRelease(cg); CGContextRelease(ctx); CGColorSpaceRelease(space);
    return out;
}
static App *setup(BenchPanel **panelOut, NSView **rowsOut) {
    App *app=[App new];
    BenchPanel *p=[[BenchPanel alloc] initWithContentRect:NSMakeRect(0,0,680,460) styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:YES];
    BBNotchRevealView *drawer=[[BBNotchRevealView alloc] initWithFrame:p.contentView.bounds]; p.contentView=drawer;
    NSScrollView *scroll=[NSScrollView new]; scroll.hasVerticalScroller=YES; scroll.autohidesScrollers=YES; scroll.drawsBackground=NO;
    FlippedRows *rows=[FlippedRows new]; scroll.documentView=rows; [drawer.content addSubview:scroll];
    [app setValue:p forKey:@"panel"]; [app setValue:drawer forKey:@"drawer"]; [app setValue:scroll forKey:@"scroll"]; [app setValue:rows forKey:@"rows"]; [app setValue:NSScreen.mainScreen forKey:@"screen"];
    [app setValue:[NSTextField labelWithString:@""] forKey:@"empty"];
    SEL changed=NSSelectorFromString(@"cardViewportChanged:");
    if ([app respondsToSelector:changed]) {
        scroll.contentView.postsBoundsChangedNotifications=YES;
        [NSNotificationCenter.defaultCenter addObserver:app selector:changed name:NSViewBoundsDidChangeNotification object:scroll.contentView];
    }
    p.presented=YES; *panelOut=p; *rowsOut=rows;
    return app;
}
static BOOL showsImage(NSView *view, NSImage *image) {
    if (!image) return NO;
    if (view.layer.contents == image) return YES;
    for (NSView *child in view.subviews) if (showsImage(child,image)) return YES;
    return NO;
}
// Opt-in live read of the selected applications. List mode: no capture, no
// activation, no preference writes and no titles in the CSV. Includes AX + AppKit.
static int trackedOpen(int loops) {
    if (!AXIsProcessTrusted()) { fprintf(stderr,"SKIP: Accessibility not granted.\n"); return 77; }
    // This offscreen panel has no pointer input. Don't let an unrelated real
    // desktop click suppress its AX results and invalidate a sample.
    method_setImplementation(class_getClassMethod(NSEvent.class,@selector(pressedMouseButtons)),(IMP)noMouseButtons);
    NSString *key=@"barbar.addedApps.v1";
    id selection=[[[NSUserDefaults alloc] initWithSuiteName:@"io.github.vince2wen.barbar"] objectForKey:key];
    if (selection) [NSUserDefaults.standardUserDefaults registerDefaults:@{key:selection}];
    BenchPanel *panel=nil; NSView *rows=nil; App *app=setup(&panel,&rows); panel.presented=NO;
    puts("phase,iter,ui_us,phys_bytes,peak_phys_bytes,rows,requested");
    for(int i=0;i<loops;i++) @autoreleasepool {
        // Alternate a retained card list with a just-expired metadata cache.
        if (i%2==0) { [[app valueForKey:@"idleCleanupTimer"] invalidate]; [app performIdleCleanup:nil]; }
        uint64_t t=ns(); [app show:NSScreen.mainScreen managing:NO animated:NO];
        while (!rows.subviews.count && [[app valueForKey:@"busy"] boolValue] && ns()-t < 8*NSEC_PER_SEC)
            [NSRunLoop.currentRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:.0005]];
        uint64_t elapsed=ns()-t;
        if (!rows.subviews.count) {fprintf(stderr,"No active selected app rows; unable to time this scene.\n");return 77;}
        sample(!i?"show_first":i%2?"show_retained":"show_expired",i,elapsed,rows.subviews.count,0);
        while ([[app valueForKey:@"busy"] boolValue] && ns()-t < 8*NSEC_PER_SEC)
            [NSRunLoop.currentRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:.001]];
        if ([[app valueForKey:@"busy"] boolValue]) return 3;
        [app hideImmediate]; [CATransaction flush]; sample("hidden",i,0,rows.subviews.count,0);
    }
    return 0;
}
int main(int argc,char **argv) { @autoreleasepool {
    if(argc!=5) return 2;
    int count=atoi(argv[1]), loops=atoi(argv[2]); BOOL grid=atoi(argv[4])!=0;
    if(loops<2 || loops>250) return 2;
    [NSApplication sharedApplication];
    if ((BBSettingsStore.sharedStore.displayMode==BBDisplayModeGrid)!=grid) return 2;
    if (!strcmp(argv[1],"--tracked-list")) return grid?2:trackedOpen(loops);
    if(count<1 || count>128) return 2;
    source=[FrameSource new];
    class_replaceMethod(object_getClass(BBWindowPreviewCache.class),@selector(sharedCache),(IMP)frameSource,"@@:");
    BenchPanel *panel=nil; NSView *rows=nil; App *app=setup(&panel,&rows);
    NSMutableArray<BBCard *> *cards=[NSMutableArray array]; NSImage *icon=[NSImage imageWithSystemSymbolName:@"app" accessibilityDescription:nil];
    for(int i=0;i<count;i++) { BBCard *c=[BBCard new]; c.entryIdentifier=c.profile=[NSString stringWithFormat:@"Fixture %d",i]; c.caption=@"Project window"; c.windowID=10000+i; c.window=[NSObject new]; c.icon=icon; [cards addObject:c]; }
    puts("phase,iter,ui_us,phys_bytes,peak_phys_bytes,rows,requested");
    sample("start",0,0,0,0);
    for(int i=0;i<loops;i++) @autoreleasepool {
        uint64_t t=ns(); [app renderCards:cards message:@""]; uint64_t d=ns()-t;
        [CATransaction flush]; if(!rows.subviews.count || rows.subviews.count>(NSUInteger)count) return 3;
        sample(i?"layout":"cold",i,d,rows.subviews.count,0);
    }
    if(grid) for(int i=0;i<loops;i++) @autoreleasepool {
        [app requestPreviewsForCurrentCards]; void (^ready)(void)=source.ready; if(!ready || !source.requested.count) return 4;
        // Each frame has a different color; allocation/capture is intentionally outside the UI-only timer.
        NSMutableDictionary *next=[NSMutableDictionary dictionary];
        for(BBCard *c in source.requested) next[@(c.windowID)]=pixels(i+(int)c.windowID);
        source.frames=next;
        uint64_t t=ns(); ready(); uint64_t d=ns()-t;
        for(BBCard *c in source.requested) {
            BOOL mounted=NO;
            for(BBInteractiveRow *row in rows.subviews) if(row.card==c && showsImage(row,next[@(c.windowID)])) {mounted=YES;break;}
            if(!mounted) {fprintf(stderr,"Fresh frame not mounted for fixture row\n"); return 5;}
        }
        [CATransaction flush]; sample("preview",i,d,rows.subviews.count,source.requested.count); source.ready=nil;
    }
    NSScrollView *scroll=[app valueForKey:@"scroll"];
    for(int bottom=1;bottom>=0;bottom--) {
        [scroll.contentView scrollToPoint:NSMakePoint(0,bottom?MAX(0,NSHeight(rows.frame)-NSHeight(scroll.documentVisibleRect)):0)];
        [scroll reflectScrolledClipView:scroll.contentView];
        // Let AppKit deliver the coalesced clip-view bounds change.
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.08]];
        BBCard *wanted=bottom?cards.lastObject:cards.firstObject; BOOL found=NO;
        for(BBInteractiveRow *row in rows.subviews) if(row.card==wanted && NSIntersectsRect(row.frame,scroll.documentVisibleRect) && row.clickTarget==app && row.closeButton) found=YES;
        if(!found) {fprintf(stderr,"Visible edge row lost after scrolling\n"); return 7;}
        if([app respondsToSelector:NSSelectorFromString(@"cardViewportChanged:")]) {
            NSUInteger visible=0,cols=[[app valueForKey:@"cardColumns"] unsignedIntegerValue];
            for(BBInteractiveRow *row in rows.subviews) {
                if(NSIntersectsRect(row.frame,scroll.documentVisibleRect)) visible++;
                else if(grid && showsImage(row,source.frames[@(row.card.windowID)])) return 8;
            }
            if (rows.subviews.count > visible + 3*cols) return 9;
            if (grid && ![source.requested containsObject:wanted]) return 10;
        }
    }
    for(int i=0;i<loops;i++) @autoreleasepool {
        panel.presented=NO; [app hideImmediate]; if(rows.subviews.count) return 6;
        panel.presented=YES; [app renderCards:cards message:@""]; [CATransaction flush]; sample("cycle",i,0,rows.subviews.count,0);
    }
    panel.presented=NO; [app hideImmediate]; [app performIdleCleanup:nil]; [CATransaction flush];
    sample("cleanup",0,0,rows.subviews.count,source.frames.count); return 0;
}}
