#import "Trackpad.h"
#import <AppKit/NSHapticFeedback.h>
#import <dlfcn.h>
#import <stddef.h>
#import <IOKit/IOKitLib.h>

// Contact layout used by the arm64 MultitouchSupport contact-frame callback.
// Only the fields used for identity, contact state, and position are named.
typedef struct {
    int32_t frame;
    double time;
    int32_t identifier, state, finger, hand;
    float x, y;
    float remaining[14];
} MTContact;
_Static_assert(offsetof(MTContact, x) == 32 && sizeof(MTContact) == 96, "Unexpected contact ABI");

typedef void (*FrameCallback)(const void *, const MTContact *, int, double, int, void *);
typedef struct {
    CFArrayRef (*list)(void);
    bool (*builtIn)(const void *);
    io_service_t (*service)(const void *);
    void (*subscribe)(const void *, FrameCallback, void *);
    void (*unsubscribe)(const void *, FrameCallback);
    int (*start)(const void *, int);
    int (*stop)(const void *);
    bool (*running)(const void *);
    CFTypeRef (*actuator)(const void *);
    IOReturn (*openActuator)(CFTypeRef);
    IOReturn (*closeActuator)(CFTypeRef);
    bool (*actuatorOpen)(CFTypeRef);
    bool (*systemActuationsEnabled)(CFTypeRef);
    CFTypeRef (*createPulse)(CFDictionaryRef, CFTypeRef);
    IOReturn (*playPulse)(CFTypeRef, CFTypeRef, uint32_t);
} MTFunctions;

static MTFunctions mt;
static BOOL loadFunctions(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        void *h = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW | RTLD_LOCAL);
        if (!h) return;
        mt.list = dlsym(h, "MTDeviceCreateList");
        mt.builtIn = dlsym(h, "MTDeviceIsBuiltIn");
        mt.service = dlsym(h, "MTDeviceGetService");
        mt.subscribe = dlsym(h, "MTRegisterContactFrameCallbackWithRefcon");
        mt.unsubscribe = dlsym(h, "MTUnregisterContactFrameCallback");
        mt.start = dlsym(h, "MTDeviceStart");
        mt.stop = dlsym(h, "MTDeviceStop");
        mt.running = dlsym(h, "MTDeviceIsRunning");
        // Optional. Contact capture and AppKit's system tick also work without these symbols.
        mt.actuator = dlsym(h, "MTDeviceGetMTActuator");
        mt.openActuator = dlsym(h, "MTActuatorOpen");
        mt.closeActuator = dlsym(h, "MTActuatorClose");
        mt.actuatorOpen = dlsym(h, "MTActuatorIsOpen");
        mt.systemActuationsEnabled = dlsym(h, "MTActuatorGetSystemActuationsEnabled");
        mt.createPulse = dlsym(h, "MTActuationCreateFromDictionary");
        mt.playPulse = dlsym(h, "MTActuationActuate");
    });
    return mt.list && mt.builtIn && mt.service && mt.subscribe && mt.unsubscribe && mt.start && mt.stop && mt.running;
}

// Main-queue state. A generation token invalidates frames already in flight on stop or wake.
static uintptr_t generation;
static void (^deliver)(ContactFrame);

static void receiveFrame(const void *device, const MTContact *contacts, int count, double time, int sequence, void *token) {
    (void)device; (void)time; (void)sequence;
    ContactFrame frame = {0};
    for (int i = 0; i < count; i++) {
        if (contacts[i].state != 3 && contacts[i].state != 4) continue;
        frame.count++;
        frame.identifier = contacts[i].identifier;
        frame.x = contacts[i].x;
        frame.y = contacts[i].y;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if ((uintptr_t)token == generation && deliver) deliver(frame);
    });
}

@implementation Trackpad {
    id _device;
    CFTypeRef _actuator; // Borrowed from _device.
    BOOL _openedActuator;
    id _pulse;
    NSInteger _pulsePercent;
}

- (void)preparePulseAtPercent:(NSInteger)percent {
    // 35 is the amplitude of the previous Strong preset on the built-in M5 actuator.
    NSDictionary *description = @{
        @"BaseWaveform": @{@"Type": @"Gaussian", @"DurationMS": @6, @"Amplitude": @(35.0 * percent / 100.0)},
        @"BaseMultipliers": @{@"Light": @1, @"Medium": @1, @"Firm": @1}
    };
    _pulse = CFBridgingRelease(mt.createPulse((__bridge CFDictionaryRef)description, _actuator));
    _pulsePercent = percent;
}

- (void)prepareHaptics {
    if (!mt.actuator || !mt.openActuator || !mt.closeActuator || !mt.actuatorOpen ||
        !mt.systemActuationsEnabled || !mt.createPulse || !mt.playPulse) return;
    _actuator = mt.actuator((__bridge const void *)_device);
    if (!_actuator) return;
    if (!mt.actuatorOpen(_actuator)) {
        if (mt.openActuator(_actuator) != kIOReturnSuccess) return;
        _openedActuator = YES;
    }

    [self preparePulseAtPercent:100];
}

- (BOOL)supportsCustomHaptics { return _pulse != nil; }

- (BOOL)playSystemTick {
    if (!_device) return NO;
    [NSHapticFeedbackManager.defaultPerformer performFeedbackPattern:NSHapticFeedbackPatternAlignment
                                                     performanceTime:NSHapticFeedbackPerformanceTimeNow];
    return YES;
}

- (BOOL)playTickAtPercent:(NSInteger)percent {
    if (!_device || percent <= 0) return NO;
    percent = MIN(percent, 100);
    if (_pulse) {
        if (!mt.systemActuationsEnabled(_actuator)) return NO;
        NSDictionary *preferences = CFBridgingRelease(IORegistryEntryCreateCFProperty(
            mt.service((__bridge const void *)_device), CFSTR("MultitouchPreferences"), kCFAllocatorDefault, 0));
        NSNumber *detents = preferences[@"ActuateDetents"];
        if (detents) {
            if (!detents.boolValue || [preferences[@"ForceSuppressed"] boolValue]) return NO;
            if (_pulsePercent != percent) [self preparePulseAtPercent:percent];
            if (_pulse && mt.playPulse((__bridge CFTypeRef)_pulse, _actuator, 0) == kIOReturnSuccess) return YES;
        }
        _pulse = nil;
    }
    return [self playSystemTick];
}
- (BOOL)start:(void (^)(ContactFrame))receive error:(NSString **)error {
    [self stop];
    if (!loadFunctions()) {
        *error = @"Trackpad contact interface unavailable";
        return NO;
    }
    NSArray *devices = CFBridgingRelease(mt.list());
    for (id candidate in devices) {
        const void *device = (__bridge const void *)candidate;
        if (!mt.builtIn(device)) continue;
        NSArray *usages = CFBridgingRelease(IORegistryEntryCreateCFProperty(mt.service(device),
            CFSTR("DeviceUsagePairs"), kCFAllocatorDefault, 0));
        // HID digitizer page (13), touch pad usage (5).
        BOOL touchpad = NO;
        for (NSDictionary *usage in usages) {
            if ([usage[@"DeviceUsagePage"] intValue] == 13 && [usage[@"DeviceUsage"] intValue] == 5) touchpad = YES;
        }
        if (!touchpad) continue;
        _device = candidate;
        deliver = [receive copy];
        mt.subscribe(device, receiveFrame, (void *)++generation);
        int result = mt.start(device, 0);
        if (result == 0 && mt.running(device)) {
            [self prepareHaptics];
            return YES;
        }
        *error = [NSString stringWithFormat:@"Trackpad listener failed to start (%d)", result];
        [self stop];
        return NO;
    }
    *error = @"Built-in trackpad unavailable";
    return NO;
}

- (void)stop {
    if (!_device) return;
    generation++;
    deliver = nil;
    _pulse = nil;
    if (_openedActuator) mt.closeActuator(_actuator);
    _openedActuator = NO;
    _actuator = NULL;
    const void *device = (__bridge const void *)_device;
    mt.unsubscribe(device, receiveFrame);
    if (mt.running(device)) mt.stop(device);
    _device = nil;
}
@end
