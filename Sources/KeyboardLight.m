#import "KeyboardLight.h"
#import <dlfcn.h>
#import <math.h>

// CoreBrightness selectors on the M5. Keep private calls out of the app and recognizer.
@protocol KeyboardDevice <NSObject>
- (NSArray<NSNumber *> *)copyKeyboardBacklightIDs;
- (BOOL)isKeyboardBuiltIn:(uint64_t)keyboardID;
- (float)backlightLevelForKeyboard:(uint64_t)keyboardID;
@end

@protocol BrightnessProperties <NSObject>
- (id)copyPropertyForKey:(NSString *)key keyboardID:(uint64_t)keyboardID;
- (BOOL)setProperty:(id)value withKey:(NSString *)key keyboardID:(uint64_t)keyboardID;
@end

static NSString *const levelKey = @"KeyboardBacklightBrightness";

@implementation KeyboardLight {
    id<KeyboardDevice> _keyboard;
    id<BrightnessProperties> _properties;
    uint64_t _keyboardID;
}

+ (instancetype)openWithError:(NSString **)error {
    static void *framework;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        framework = dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_NOW | RTLD_LOCAL);
    });
    KeyboardLight *light = [self new];
    light->_keyboard = [NSClassFromString(@"KeyboardBrightnessClient") new];
    light->_properties = [NSClassFromString(@"BrightnessSystemClient") new];
    if (!framework || ![light->_keyboard respondsToSelector:@selector(copyKeyboardBacklightIDs)] ||
        ![light->_keyboard respondsToSelector:@selector(isKeyboardBuiltIn:)] ||
        ![light->_keyboard respondsToSelector:@selector(backlightLevelForKeyboard:)] ||
        ![light->_properties respondsToSelector:@selector(copyPropertyForKey:keyboardID:)] ||
        ![light->_properties respondsToSelector:@selector(setProperty:withKey:keyboardID:)]) {
        *error = @"Keyboard brightness interface unavailable";
        return nil;
    }
    for (NSNumber *deviceID in [light->_keyboard copyKeyboardBacklightIDs]) {
        if (![light->_keyboard isKeyboardBuiltIn:deviceID.unsignedLongLongValue]) continue;
        light->_keyboardID = deviceID.unsignedLongLongValue;
        if (isfinite(light.brightness)) return light;
    }
    *error = @"Built-in keyboard backlight unavailable";
    return nil;
}

- (float)brightness {
    id value = [_properties copyPropertyForKey:levelKey keyboardID:_keyboardID];
    if (![value isKindOfClass:NSNumber.class]) return NAN;
    float brightness = [value floatValue];
    return brightness >= 0 && brightness <= 1 ? brightness : NAN;
}

- (float)hardwareLevel {
    return [_keyboard backlightLevelForKeyboard:_keyboardID];
}

- (BOOL)setBrightness:(float)value {
    return value >= 0 && value <= 1 && [_properties setProperty:@(value) withKey:levelKey keyboardID:_keyboardID];
}
@end
