// Live ScreenCaptureKit load test (macOS 14+). Capture only windows owned by the
// disposable fixture PID, never save pixels. The screenshot implementation is real;
// the wrapper counts concurrent calls and can hold a completion across clear().
#import "WindowPreview.h"
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <objc/runtime.h>
#import <libproc.h>
#import <stdatomic.h>
#include <time.h>

typedef void (^Reply)(CGImageRef, NSError *);
typedef void (*Capture)(id, SEL, SCContentFilter *, SCStreamConfiguration *, Reply);
static Capture original;
static atomic_int active, high, started, finished;
static BOOL race;
static BOOL cleared;
static double clockS(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW)/1e9; }
static void capture(id cls, SEL sel, SCContentFilter *filter, SCStreamConfiguration *cfg, Reply reply) {
    int n=atomic_fetch_add(&active,1)+1, h=atomic_load(&high);
    while(n>h && !atomic_compare_exchange_weak(&high,&h,n)) {}
    if(atomic_fetch_add(&started,1)==0 && race) dispatch_async(dispatch_get_main_queue(),^{[BBWindowPreviewCache.sharedCache clear]; cleared=YES;});
    original(cls,sel,filter,cfg,^(CGImageRef image, NSError *err) {
        id retained=image?CFBridgingRelease(CGImageRetain(image)):nil;
        void (^deliver)(void)=^{
            atomic_fetch_sub(&active,1);
            reply((__bridge CGImageRef)retained,err);
            atomic_fetch_add(&finished,1);
        };
        if(race) dispatch_after(dispatch_time(DISPATCH_TIME_NOW,100*NSEC_PER_MSEC), dispatch_get_main_queue(),deliver);
        else deliver();
    });
}
static void pump(double seconds) {
    double end=clockS()+seconds;
    do { @autoreleasepool { [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.01]]; } } while(clockS()<end);
}
static size_t bitmapBytes(BBWindowPreviewCache *cache, NSArray<BBCard *> *cards, size_t *count) {
    size_t bytes=0; *count=0;
    for(BBCard *c in cards) {
        NSImage *img=[cache cachedImageForWindowID:c.windowID]; if(!img) continue;
        CGImageRef cg=[img CGImageForProposedRect:NULL context:nil hints:nil]; if(!cg) exit(4);
        bytes+=CGImageGetBytesPerRow(cg)*CGImageGetHeight(cg); (*count)++;
    }
    return bytes;
}
static int soak(BBWindowPreviewCache *cache, NSArray<BBCard *> *cards) {
    puts("cycle,cached,bitmap_bytes,after_hide_bytes,max_inflight,open_phys,hidden_phys,peak_phys");
    for (int i=0;i<30;i++) @autoreleasepool {
        size_t count=0,bytes=0,remaining=0;
        struct rusage_info_v4 opened={},hidden={};
        @autoreleasepool {
            __block BOOL updated=NO; double start=clockS();
            [cache refreshPreviewsForCards:cards onUpdate:^{updated=YES;}];
            while (!updated && clockS()-start<8) pump(.01);
            if (!updated) return 3;
            bytes=bitmapBytes(cache,cards,&count);
            proc_pid_rusage(getpid(),RUSAGE_INFO_V4,(rusage_info_t*)&opened);
            [cache clear];
        }
        pump(.03); size_t after=bitmapBytes(cache,cards,&remaining);
        proc_pid_rusage(getpid(),RUSAGE_INFO_V4,(rusage_info_t*)&hidden);
        printf("%d,%zu,%zu,%zu,%d,%llu,%llu,%llu\n",i,count,bytes,after,atomic_load(&high),opened.ri_phys_footprint,hidden.ri_phys_footprint,hidden.ri_lifetime_max_phys_footprint);
        if (count!=cards.count || remaining || bytes>4*1024*1024 || atomic_load(&high)>2) return 1;
    }
    return 0;
}
static int producer(NSString *path,int n) {
    [NSApplication sharedApplication]; [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    NSMutableArray *numbers=[NSMutableArray array]; NSMutableArray * __attribute__((objc_precise_lifetime)) owners=[NSMutableArray array];
    for(int i=0;i<n;i++) {
        NSWindow *w=[[NSWindow alloc] initWithContentRect:NSMakeRect(10,30,430,600) styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
        w.backgroundColor=[NSColor colorWithSRGBRed:.05 green:(i+1.)/(n+1.) blue:.4 alpha:1];
        w.level=NSNormalWindowLevel-1; w.ignoresMouseEvents=YES; w.hasShadow=NO; [w orderBack:nil]; [w display];
        [owners addObject:w]; [numbers addObject:@(w.windowNumber)];
    }
    if(![@{@"pid":@(getpid()),@"windows":numbers} writeToFile:path atomically:YES]) return 1;
    [NSApp run]; return 0;
}
int main(int argc,char **argv) { @autoreleasepool {
    if(argc!=4) return 2;
    NSString *path=[NSString stringWithUTF8String:argv[2]]; int n=atoi(argv[3]); if(n<1||n>32) return 2;
    if(!strcmp(argv[1],"--produce")) return producer(path,n);
    if(!BBHasScreenCapturePermission()) {fprintf(stderr,"SKIP: Screen Recording not granted; no permission request made.\n");return 77;}
    if (@available(macOS 14.0,*)) {
        race=!strcmp(argv[1],"--clear-in-flight"); [NSApplication sharedApplication];
        NSDictionary *fixture=[NSDictionary dictionaryWithContentsOfFile:path]; pid_t owner=[fixture[@"pid"] intValue];
        if(owner<=0 || [fixture[@"windows"] count]<(NSUInteger)n) return 2;
        NSMutableArray *cards=[NSMutableArray array];
        for(NSNumber *wid in [fixture[@"windows"] subarrayWithRange:NSMakeRange(0,n)]) {
            NSArray *desc=CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionIncludingWindow,wid.unsignedIntValue));
            if ([desc.firstObject[(id)kCGWindowOwnerPID] intValue]!=owner) return 2;
            BBCard *c=[BBCard new];c.windowID=wid.unsignedIntValue;[cards addObject:c];
        }
        Method m=class_getClassMethod(SCScreenshotManager.class,@selector(captureImageWithFilter:configuration:completionHandler:));
        original=(Capture)method_setImplementation(m,(IMP)capture);
        BBWindowPreviewCache *cache=BBWindowPreviewCache.sharedCache;
        if(!strcmp(argv[1],"--soak")) return soak(cache,cards);
        if(!race && strcmp(argv[1],"--load")) return 2;
        __block BOOL updated=NO; struct rusage_info_v4 start={},end={};
        proc_pid_rusage(getpid(),RUSAGE_INFO_V4,(rusage_info_t*)&start);
        double t=clockS(); [cache refreshPreviewsForCards:cards onUpdate:^{updated=YES;}];
        while(clockS()-t<12 && !(race?(cleared && atomic_load(&finished)>0 && atomic_load(&active)==0):updated)) pump(.01);
        double ms=(clockS()-t)*1000; if(race) pump(.25);
        proc_pid_rusage(getpid(),RUSAGE_INFO_V4,(rusage_info_t*)&end);
        size_t count=0,bytes=bitmapBytes(cache,cards,&count);
        printf("requested,started,completed,max_inflight,cached,bitmap_bytes,updated,cleared,settle_ms,start_phys,active_phys,peak_phys\n");
        printf("%d,%d,%d,%d,%zu,%zu,%d,%d,%.2f,%llu,%llu,%llu\n",n,atomic_load(&started),atomic_load(&finished),atomic_load(&high),count,bytes,updated,cleared,ms,start.ri_phys_footprint,end.ri_phys_footprint,end.ri_lifetime_max_phys_footprint);
        // A late frame must not repopulate a cleared cache or wake a hidden panel.
        if(!atomic_load(&finished) || (!race && (!updated || count!=(size_t)n))) return 3;
        if(atomic_load(&high)>2 || bytes>4*1024*1024 || (race && (!cleared || count || updated))) return 1;
        return 0;
    } else return 77;
}}
