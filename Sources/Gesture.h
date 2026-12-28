#pragma once
#include "Contact.h"

typedef enum { Idle, Armed, Sliding, BlockedUntilLift } GesturePhase;
typedef enum { NoEdge, TopEdge, BottomEdge } SliderEdge;
typedef struct {
    GesturePhase phase;
    SliderEdge edge;
    int32_t finger;
    float lastX, startY;
} Gesture;

// Signed horizontal travel since the previous sample, including the initial
// travel from touch-down once the contact qualifies as a horizontal slide.
float advanceGesture(Gesture *gesture, ContactFrame frame);
