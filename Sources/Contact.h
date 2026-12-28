#pragma once
#include <stdint.h>

// x increases to the right. y increases toward the keyboard. Position is normalized.
typedef struct {
    unsigned count;
    int32_t identifier;
    float x, y;
} ContactFrame;
