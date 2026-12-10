#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <libproc.h>
#include <math.h>
#include <unistd.h>
#include <time.h>
int main(int argc,char **argv) {
    if(argc!=4) return 2;
    pid_t pid=atoi(argv[1]); int n=atoi(argv[2]), step=atoi(argv[3]);
    if(pid<1 || n<1 || step<10 || step>30000) return 2;
    useconds_t interval=(useconds_t)(1000*step);
    double budget=0; uint64_t high=0;
    const char *limit=getenv("FOOTPRINT_LIMIT_MIB");
    if (limit) {
        char *end=NULL; budget=strtod(limit,&end);
        if (!end || *end || !isfinite(budget) || budget<=0) return 2;
    }
    printf("elapsed_s,phys_bytes,rss_bytes,lifetime_peak_phys_bytes,panel_onscreen\n");
    double start=NSProcessInfo.processInfo.systemUptime;
    for(int i=0;i<n;i++) @autoreleasepool {
        // Read only the target's process counters; never read window titles or capture pixels.
        struct rusage_info_v4 r={}; if(proc_pid_rusage(pid,RUSAGE_INFO_V4,(rusage_info_t *)&r)!=0) return 1;
        high=MAX(high,r.ri_phys_footprint);
        NSArray *ws=CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly|kCGWindowListExcludeDesktopElements,kCGNullWindowID)); int panel=ws?0:-1;
        for(NSDictionary *w in ws) if([w[(id)kCGWindowOwnerPID] intValue]==pid && [w[(id)kCGWindowLayer] intValue]==(CGWindowLevelForKey(kCGStatusWindowLevelKey)+1)) {panel=1;break;}
        printf("%.3f,%llu,%llu,%llu,%d\n", NSProcessInfo.processInfo.systemUptime-start,r.ri_phys_footprint,r.ri_resident_size,r.ri_lifetime_max_phys_footprint,panel);
        fflush(stdout); if(i+1<n) usleep(interval);
    }
    if(limit && high/1048576.>budget) {
        fprintf(stderr,"Sampled peak %.2f MiB exceeds %.2f MiB (the monitored app was not altered).\n",high/1048576.,budget);
        return 3;
    }
    return 0;
}
