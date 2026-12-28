#import "SliderSession.h"
#import <assert.h>
#import <math.h>

static SlideUpdate touch(SliderSession *session, float x, float y) {
    return [session receive:(ContactFrame){.count=1, .identifier=17, .x=x, .y=y}];
}
static void lift(SliderSession *session) { [session receive:(ContactFrame){0}]; }
static void waitForPulses(void) {
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.30]];
}
static BOOL near(float value, float expected) { return fabsf(value - expected) < 1e-6; }

int main(void) { @autoreleasepool {
    const float top = 0.96f, bottom = 0.04f;
    __block float keyboard = 0.63f, display = 0.37f;
    __block unsigned keyReads = 0, displayReads = 0, keyWrites = 0, displayWrites = 0, ticks = 0;
    __block BOOL muted = NO, keyboardWritable = YES;
    SliderSession *session = [[SliderSession alloc] initWithReadBrightness:^float(SliderEdge edge) {
        if (edge == BottomEdge) { displayReads++; return display; }
        assert(edge == TopEdge);
        keyReads++;
        return keyboard;
    } writeBrightness:^BOOL(SliderEdge edge, float requested) {
        assert(requested >= 0 && requested <= 1);
        if (edge == BottomEdge) {
            displayWrites++;
            display = requested;
            return YES;
        }
        assert(edge == TopEdge);
        keyWrites++;
        if (keyboardWritable) keyboard = requested;
        return keyboardWritable;
    } tick:^BOOL{
        if (muted) return NO;
        ticks++;
        return YES;
    }];

    // A touch near the left end picks up an arbitrary existing brightness silently.
    assert(touch(session, 0.01, top) == SlideUnchanged);
    assert(keyReads == 0 && keyWrites == 0);
    assert(touch(session, 0.04, top) == SlideProgress);
    assert(keyReads == 1 && keyWrites == 0 && ticks == 0 && near(session.selectedBrightness, 0.63));
    assert(touch(session, 0.109, top) == SlideUnchanged);
    assert(keyWrites == 0);
    assert(touch(session, 0.11, top) == SlideProgress);
    assert(near(keyboard, 0.63 + 1.0 / 9) && keyWrites == 1 && ticks == 1);
    touch(session, 0.109, top);
    touch(session, 0.111, top);
    assert(keyWrites == 1 && ticks == 1);
    touch(session, 0.01, top);
    assert(near(keyboard, 0.63) && keyReads == 1 && keyWrites == 2);
    waitForPulses();
    assert(ticks == 2 && displayReads == 0 && displayWrites == 0);
    assert([session receive:(ContactFrame){0}] == SlideEnded);

    // Regrip near the opposite end after a system adjustment. A fast first frame can cross two steps.
    keyboard = 0.71f;
    touch(session, 0.94, top);
    touch(session, 0.74, top);
    assert(near(keyboard, 0.71 - 2.0 / 9) && keyReads == 2 && session.slideCount == 2);
    waitForPulses();
    assert(session.ticksThisSlide == 2);
    lift(session);
    touch(session, 0.55, top);
    touch(session, 0.45, top);
    assert(near(keyboard, 0.71 - 3.0 / 9) && keyReads == 3);
    float savedKeyboard = keyboard;

    // Independent bottom wheel, repeated rightward strokes from widely separated starts.
    lift(session);
    touch(session, 0.77, bottom);
    touch(session, 0.80, bottom);
    assert(displayReads == 1 && displayWrites == 0 && near(display, 0.37));
    touch(session, 0.87, bottom);
    lift(session);
    touch(session, 0.04, bottom);
    touch(session, 0.14, bottom);
    assert(near(display, 0.37 + 2.0 / 9) && displayWrites == 2 && keyboard == savedKeyboard);

    // Clamp a multi-step jump. Excess travel beyond either stop never delays the next inward step.
    touch(session, 0.86, bottom);
    waitForPulses();
    assert(display == 1 && session.ticksThisSlide == 5);
    unsigned writesAtMax = displayWrites;
    touch(session, 0.99, bottom);
    touch(session, 0.99, bottom);
    touch(session, 0.891, bottom);
    assert(displayWrites == writesAtMax && session.ticksThisSlide == 5);
    touch(session, 0.89, bottom);
    assert(near(display, 8.0 / 9));
    touch(session, 0.07, bottom);
    waitForPulses();
    assert(display == 0 && session.ticksThisSlide == 14);
    unsigned writesAtMin = displayWrites;
    touch(session, 0.01, bottom);
    touch(session, 0.109, bottom);
    assert(displayWrites == writesAtMin && session.ticksThisSlide == 14);
    touch(session, 0.11, bottom);
    assert(near(display, 1.0 / 9));

    // Lift and cancellation discard partial travel and queued feedback.
    touch(session, 0.17, bottom);
    lift(session);
    touch(session, 0.50, bottom);
    touch(session, 0.56, bottom);
    assert(displayWrites == writesAtMin + 1);
    touch(session, 0.98, bottom);
    unsigned atCancel = ticks;
    assert([session receive:(ContactFrame){.count=2}] == SlideEnded);
    touch(session, 0.30, top);
    waitForPulses();
    assert(ticks == atCancel && keyboard == savedKeyboard);

    lift(session);
    touch(session, 0.1, top);
    touch(session, 0.72, top);
    unsigned atLift = ticks;
    lift(session);
    waitForPulses();
    assert(ticks == atLift);

    // Invalid reads and failed writes cancel only the current gesture.
    display = NAN;
    unsigned beforeBadRead = displayWrites;
    touch(session, 0.8, bottom);
    assert(touch(session, 0.6, bottom) == SlideUnchanged);
    display = 0.46f;
    touch(session, 0.3, bottom);
    assert(displayWrites == beforeBadRead && ticks == atLift);
    lift(session);
    keyboardWritable = NO;
    touch(session, 0.8, top);
    assert(touch(session, 0.69, top) == SlideUnchanged);
    unsigned afterFailure = keyWrites;
    touch(session, 0.4, top);
    assert(keyWrites == afterFailure && ticks == atLift);
    lift(session);
    muted = YES;
    touch(session, 0.80, bottom);
    touch(session, 0.60, bottom);
    assert(near(display, 0.46 - 2.0 / 9) && ticks == atLift && session.ticksThisSlide == 0);
    assert(session.selectedEdge == BottomEdge);

    [session reset];
    keyboard = 0;
    keyboardWritable = YES;
    muted = NO;
    touch(session, 0.01, top);
    touch(session, 0.99, top);
    assert(near(keyboard, 1) && session.ticksThisSlide == 1);
    [session reset];
    waitForPulses();
    assert(session.ticksThisSlide == 1);
    puts("Wheel session checks passed for pickup, regrip, signed steps, endpoints, device isolation and paced feedback.");
    return 0;
} }
