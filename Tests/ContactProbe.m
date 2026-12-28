#import "Trackpad.h"
#import <AppKit/AppKit.h>

// Print one summary per contact sequence. No raw event recording.
int main(void) { @autoreleasepool {
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    Trackpad *trackpad = [Trackpad new];
    NSString *error;
    __block unsigned samples = 0;
    __block float firstX, firstY, lastX, lastY, highestY;
    if (![trackpad start:^(ContactFrame frame) {
        if (frame.count == 1) {
            if (!samples) { firstX = frame.x; firstY = frame.y; highestY = frame.y; }
            samples++;
            lastX = frame.x;
            lastY = frame.y;
            highestY = MAX(highestY, frame.y);
        } else if (samples) {
            printf("%u samples (%.3f, %.3f) to (%.3f, %.3f), max y %.3f\n", samples, firstX, firstY, lastX, lastY, highestY);
            fflush(stdout);
            samples = 0;
        }
    } error:&error]) { fprintf(stderr, "%s\n", error.UTF8String); return 1; }
    puts("Built-in trackpad listener started."); fflush(stdout);
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:30]];
    [trackpad stop];
    puts("Trackpad listener stopped.");
    return 0;
} }
