#include "Gesture.h"
#include <math.h>

// Normalized distances. y increases toward the keyboard.
static const float stripDepth = 0.10f;
static const float activationTravel = 0.018f;

static SliderEdge edgeAt(float y) {
    if (y >= 1.0f - stripDepth) return TopEdge;
    if (y <= stripDepth) return BottomEdge;
    return NoEdge;
}

float advanceGesture(Gesture *gesture, ContactFrame frame) {
    if (!frame.count) {
        *gesture = (Gesture){0};
        return 0;
    }
    if (gesture->phase == BlockedUntilLift) return 0;
    SliderEdge edge = edgeAt(frame.y);
    if (frame.count != 1 || !isfinite(frame.x) || !isfinite(frame.y) || edge == NoEdge ||
        (gesture->phase != Idle && (gesture->edge != edge || gesture->finger != frame.identifier))) {
        gesture->phase = BlockedUntilLift;
        return 0;
    }
    float x = fmaxf(0, fminf(frame.x, 1));
    if (gesture->phase == Idle) {
        *gesture = (Gesture){.phase = Armed, .edge = edge, .finger = frame.identifier, .lastX = x, .startY = frame.y};
        return 0;
    }
    float travel = x - gesture->lastX;
    if (gesture->phase == Armed) {
        if (fabsf(travel) < activationTravel || fabsf(travel) < fabsf(frame.y - gesture->startY)) return 0;
        gesture->phase = Sliding;
    }
    gesture->lastX = x;
    return travel;
}
