#import "NotchHUD.h"
#import <QuartzCore/QuartzCore.h>
#include <assert.h>

// Run in a logged-in GUI session. Sample the presentation layers between
// frames so an instant jump to the correct final geometry fails this check.
static BOOL observe(BOOL (^condition)(void)) {
    NSTimeInterval deadline = CACurrentMediaTime() + 2;
    do {
        [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
        if (condition()) return YES;
    } while (CACurrentMediaTime() < deadline);
    return NO;
}

int main(void) { @autoreleasepool {
    [NSApplication.sharedApplication setActivationPolicy:NSApplicationActivationPolicyAccessory];
    BOOL reduced = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    NotchHUD *hud = [NotchHUD new];
    NSPanel *panel = [hud valueForKey:@"panel"];
    NSView *sheet = [hud valueForKey:@"sheet"];
    NSView *band = [hud valueForKey:@"cameraBand"];
    CALayer *surface = panel.contentView.layer;
    CALayer *fill = [hud valueForKey:@"fill"];
    [hud showBrightness:0.30f forEdge:TopEdge];
    assert(observe(^BOOL{
        CALayer *frame = sheet.layer.presentationLayer;
        CGFloat alpha = surface.presentationLayer.opacity;
        return alpha > 0 && alpha < 1 && (reduced || frame.transform.m42 > 1);
    }));
    if (!reduced) {
        assert(observe(^BOOL{
            CGFloat offset = sheet.layer.presentationLayer.transform.m42;
            return offset < -2 && NSMinY(sheet.frame) + offset > 0;
        }));
    }
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.85]];
    assert(surface.presentationLayer.opacity == 1 && fabs(sheet.layer.presentationLayer.transform.m42) < 0.01);
    NSScreen *screen = panel.screen;
    if (!NSIsEmptyRect(screen.auxiliaryTopLeftArea) && !NSIsEmptyRect(screen.auxiliaryTopRightArea)) {
        NSRect cap = [panel convertRectToScreen:band.frame];
        CGFloat pixel = 1.0 / screen.backingScaleFactor;
        assert(!band.hidden && !panel.hasShadow);
        assert(fabs(NSMinX(cap) - NSMaxX(screen.auxiliaryTopLeftArea)) < pixel);
        assert(fabs(NSMaxX(cap) - NSMinX(screen.auxiliaryTopRightArea)) < pixel);
        assert(NSMaxY(cap) == NSMaxY(screen.frame));
        assert(NSMinY(cap) <= NSMaxY(cap) - screen.safeAreaInsets.top);
    } else {
        assert(band.hidden);
    }
    CGFloat startWidth = fill.bounds.size.width;
    [hud showBrightness:0.80f forEdge:TopEdge];
    if (!reduced) {
        assert(observe(^BOOL{
            CGFloat width = fill.presentationLayer.bounds.size.width;
            return width > startWidth && width < fill.bounds.size.width;
        }));
    }
    [hud finishSlide];
    assert(observe(^BOOL{
        CGFloat alpha = surface.presentationLayer.opacity;
        CGFloat offset = sheet.layer.presentationLayer.transform.m42;
        return panel.visible && alpha > 0 && alpha < 1 && (reduced ? offset == 0 : offset > 1);
    }));
    [hud showBrightness:0.63f forEdge:BottomEdge];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.85]];
    assert(surface.presentationLayer.opacity == 1 && fabs(sheet.layer.presentationLayer.transform.m42) < 0.01);
    assert(panel.visible && !panel.isKeyWindow && [panel.contentView.accessibilityValue integerValue] == 63);
    [hud finishSlide];
    __block CGFloat furthest = 0;
    assert(observe(^BOOL{
        if (!panel.visible) return YES;
        CGFloat offset = sheet.layer.presentationLayer.transform.m42;
        assert(offset >= furthest - 0.1); // A single inward tuck through the last visible frame.
        furthest = MAX(furthest, offset);
        return NO;
    }));
    assert(reduced ? furthest == 0 : furthest > 17);
    [hud showBrightness:1 forEdge:TopEdge];
    [hud hide];
    assert(!panel.visible && !sheet.layer.animationKeys.count);
    puts("Notch motion checks passed for opening, progress, interrupted dismissal and cleanup.");
    return 0;
} }
