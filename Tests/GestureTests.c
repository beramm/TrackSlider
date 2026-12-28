#include "Gesture.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

static float sample(Gesture *g, float x, float y) {
    return advanceGesture(g, (ContactFrame){.count = 1, .identifier = 7, .x = x, .y = y});
}
static void lift(Gesture *g) {
    assert(advanceGesture(g, (ContactFrame){0}) == 0 && g->phase == Idle);
}
static void checkTravel(float y, SliderEdge edge, float start) {
    Gesture g = {0};
    assert(sample(&g, start, y) == 0 && g.phase == Armed && g.edge == edge);
    assert(sample(&g, start + 0.01f, y) == 0 && g.phase == Armed);
    assert(fabsf(sample(&g, start + 0.035f, y) - 0.035f) < 1e-6 && g.phase == Sliding);
    assert(fabsf(sample(&g, start + 0.25f, y) - 0.215f) < 1e-6);
    assert(sample(&g, start + 0.25f, y) == 0);
    assert(fabsf(sample(&g, start + 0.05f, y) + 0.20f) < 1e-6);
    assert(sample(&g, start, 1 - y) == 0 && g.phase == BlockedUntilLift);
    assert(sample(&g, start, y) == 0);
    lift(&g);
    assert(sample(&g, start, y) == 0 && g.phase == Armed);
    assert(sample(&g, start - 0.025f, y) < 0 && g.phase == Sliding);
}

int main(void) {
    checkTravel(0.95f, TopEdge, 0.05f);
    checkTravel(0.05f, BottomEdge, 0.70f);
    Gesture g = {0};
    assert(sample(&g, 0.04, 0.50) == 0);
    assert(sample(&g, 0.60, 0.98) == 0 && g.phase == BlockedUntilLift);
    lift(&g);
    assert(sample(&g, 0.72, 0.02) == 0);
    assert(sample(&g, 0.75, 0.08) == 0 && g.phase == Armed);
    assert(sample(&g, 0.83, 0.08) > 0 && g.phase == Sliding);
    assert(advanceGesture(&g, (ContactFrame){.count=2}) == 0);
    assert(sample(&g, 0.86, 0.02) == 0 && g.phase == BlockedUntilLift);
    lift(&g);
    assert(sample(&g, 0.30, 0.95) == 0);
    assert(advanceGesture(&g, (ContactFrame){.count=1, .identifier=8, .x=0.9, .y=0.95}) == 0);
    assert(g.phase == BlockedUntilLift);
    lift(&g);
    assert(sample(&g, 0.50, 0.10) == 0 && g.edge == BottomEdge);
    assert(sample(&g, 0.26, 0.11) == 0 && g.phase == BlockedUntilLift);
    lift(&g);
    assert(sample(&g, NAN, 0.95) == 0 && g.phase == BlockedUntilLift);
    puts("Gesture checks passed for relative travel on both strips, reversals, holds and cancellation.");
}
