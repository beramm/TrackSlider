#import "DisplayLight.h"
#import <CoreGraphics/CoreGraphics.h>
#import <dlfcn.h>
#import <math.h>

static int (*getBrightness)(CGDirectDisplayID, float *);
static int (*setBrightness)(CGDirectDisplayID, float);

@implementation DisplayLight {
    CGDirectDisplayID _display;
}

+ (instancetype)openWithError:(NSString **)error {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        void *framework = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices",
                                 RTLD_NOW | RTLD_LOCAL);
        if (framework) {
            getBrightness = dlsym(framework, "DisplayServicesGetBrightness");
            setBrightness = dlsym(framework, "DisplayServicesSetBrightness");
        }
    });
    if (!getBrightness || !setBrightness) {
        *error = @"Display brightness interface unavailable";
        return nil;
    }
    CGDirectDisplayID displays[32];
    uint32_t count = 0;
    if (CGGetOnlineDisplayList(32, displays, &count) == kCGErrorSuccess) {
        for (uint32_t i = 0; i < count; i++) {
            if (!CGDisplayIsBuiltin(displays[i])) continue;
            DisplayLight *light = [self new];
            light->_display = displays[i];
            if (isfinite(light.brightness)) return light;
        }
    }
    *error = @"Built-in display brightness unavailable";
    return nil;
}

- (float)brightness {
    float value;
    if (getBrightness(_display, &value) == 0 && value >= 0 && value <= 1) return value;
    return NAN;
}

- (BOOL)setBrightness:(float)value {
    return value >= 0 && value <= 1 && CGDisplayIsBuiltin(_display) && setBrightness(_display, value) == 0;
}
@end
