#import "OnboardingController.h"
#include <assert.h>

static NSUInteger page(OnboardingController *guide) {
    return [[guide valueForKey:@"page"] unsignedIntegerValue];
}

int main(void) { @autoreleasepool {
    [NSApplication.sharedApplication setActivationPolicy:NSApplicationActivationPolicyAccessory];
    OnboardingController *guide = [OnboardingController new];
    [guide present];

    [guide observeBrightness:0.5 forEdge:BottomEdge beganSwipe:YES];
    [guide endSwipeOnLift:YES];
    assert(page(guide) == 0);
    [guide observeBrightness:0.5 forEdge:TopEdge beganSwipe:YES];
    [guide endSwipeOnLift:NO];
    [guide endSwipeOnLift:YES];
    assert(page(guide) == 0);

    [guide observeBrightness:0.5 forEdge:TopEdge beganSwipe:YES];
    [guide observeBrightness:0.61 forEdge:TopEdge beganSwipe:NO];
    assert(page(guide) == 0);
    [guide endSwipeOnLift:YES];
    [guide endSwipeOnLift:YES];
    assert(page(guide) == 1);

    // A manual page change or a closed window discards an in-flight completion.
    [guide observeBrightness:1 forEdge:BottomEdge beganSwipe:YES];
    [(NSButton *)[guide valueForKey:@"back"] performClick:nil];
    [(NSButton *)[guide valueForKey:@"next"] performClick:nil];
    [guide observeBrightness:1 forEdge:BottomEdge beganSwipe:NO];
    [guide endSwipeOnLift:YES];
    assert(page(guide) == 1);
    [guide observeBrightness:1 forEdge:BottomEdge beganSwipe:YES];
    [guide close];
    [guide present];
    [guide endSwipeOnLift:YES];
    assert(page(guide) == 0);

    [(NSButton *)[guide valueForKey:@"next"] performClick:nil];
    [guide observeBrightness:1 forEdge:BottomEdge beganSwipe:YES];
    [guide endSwipeOnLift:YES];
    [guide observeBrightness:1 forEdge:TopEdge beganSwipe:YES];
    [guide endSwipeOnLift:YES];
    assert(page(guide) == 2 && guide.window.isVisible);
    [(NSButton *)[guide valueForKey:@"next"] performClick:nil];
    assert(!guide.window.isVisible);
    puts("Guide passed matching lifts, cancellation, manual navigation, reopening and final Done.");
    return 0;
} }
