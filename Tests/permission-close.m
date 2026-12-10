// Exercise both close paths without opening a window or changing permissions.
#import "PermissionGuide.h"
@interface BBPermissionGuide (Test)
- (void)buildWindowForFocus:(BBPermissionFocus)focus;
- (void)close;
@end
int main(void) { @autoreleasepool {
    [NSApplication sharedApplication]; BBPermissionGuide *guide=BBPermissionGuide.sharedGuide;
    for (int i=0;i<12;i++) @autoreleasepool {
        [guide buildWindowForFocus:BBPermissionFocusAll];
        NSWindow *w=[guide valueForKey:@"window"];
        if (!w || w.visible) return 1;
        if (i%2) [guide close]; else [w close];  // AppKit's close button uses the latter path.
        if ([guide valueForKey:@"window"]) return 2;
    }
    puts("All 12 offscreen permission-window close cycles passed."); return 0;
}}
