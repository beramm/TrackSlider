#import "KeyboardLight.h"
#import <math.h>
#import <signal.h>
#import <stdio.h>
#import <unistd.h>

static volatile sig_atomic_t interrupted;
static void interrupt(int signalNumber) { interrupted = signalNumber; }

int main(int argc, const char *argv[]) { @autoreleasepool {
    NSString *error;
    KeyboardLight *light = [KeyboardLight openWithError:&error];
    if (!light) { fprintf(stderr, "%s\n", error.UTF8String); return 1; }
    float original = light.brightness;
    float originalHardware = light.hardwareLevel;
    printf("Keyboard level %.5f, hardware %.5f\n", original, originalHardware);
    if (argc != 2 || strcmp(argv[1], "--sweep") != 0) return 0;
    signal(SIGINT, interrupt);
    signal(SIGTERM, interrupt);
    signal(SIGHUP, interrupt);
    bool success = true;
    float previous = -INFINITY;
    @try {
        for (int zone = 0; zone < 10 && !interrupted; zone++) {
            float requested = zone / 9.0f;
            if (![light setBrightness:requested]) { success = false; break; }
            usleep(300000);
            float actual = light.brightness, hardware = light.hardwareLevel;
            printf("zone %d requested %.4f read %.4f hardware %.4f\n", zone, requested, actual, hardware);
            if (!isfinite(actual) || fabsf(requested - actual) > 0.015 || !isfinite(hardware) || hardware <= previous) success = false;
            previous = hardware;
        }
    } @finally {
        BOOL restored = [light setBrightness:original];
        usleep(300000);
        float actual = light.brightness, hardware = light.hardwareLevel;
        printf("Restored %.5f, hardware %.5f\n", actual, hardware);
        success &= restored && isfinite(actual) && fabsf(actual - original) < 0.015 &&
            isfinite(hardware) && fabsf(hardware - originalHardware) <= 1;
    }
    return success && !interrupted ? 0 : 1;
} }
