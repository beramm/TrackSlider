#import <AppKit/AppKit.h>
#import "DisplayLight.h"
#import "KeyboardLight.h"
#import "NotchHUD.h"
#import "OnboardingController.h"
#import "SliderSession.h"
#import "Trackpad.h"

static NSString *const HapticSettingsKey = @"HapticSettings";
static NSString *const GuidePresentedKey = @"DidPresentQuickGuide";

@interface TrackSliderApp : NSObject <NSApplicationDelegate, NSMenuDelegate>
@end

@implementation TrackSliderApp {
    NSStatusItem *_item;
    NSMenuItem *_toggle, *_retryOutputs;
    NSSlider *_strengthSlider;
    NSTextField *_strengthValue;
    NSMenuItem *_systemTick, *_offTick;
    NSInteger _strengthPercent;
    BOOL _usesSystemTick;
    NSTimer *_previewTimer;
    NSTimeInterval _lastPreview;
    NSString *_problem;
    NSString *_keyboardProblem, *_displayProblem;
    Trackpad *_trackpad;
    KeyboardLight *_light;
    DisplayLight *_display;
    SliderSession *_session;
    NotchHUD *_hud;
    OnboardingController *_guide;
    BOOL _paused, _asleep;
}

- (void)saveHapticSettings {
    [NSUserDefaults.standardUserDefaults setObject:@{@"percent": @(_strengthPercent), @"system": @(_usesSystemTick)}
                                            forKey:HapticSettingsKey];
}

- (void)loadHapticSettings {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSDictionary *settings = [defaults dictionaryForKey:HapticSettingsKey];
    NSNumber *percent = settings[@"percent"];
    NSNumber *system = settings[@"system"];
    if ([percent isKindOfClass:NSNumber.class] && [system isKindOfClass:NSNumber.class]) {
        _strengthPercent = MAX(0, MIN(100, percent.integerValue));
        _usesSystemTick = system.boolValue;
        return;
    }
    // The original enum stored System, Light, Medium, Strong and Off as 0 through 4.
    _strengthPercent = 63;
    NSInteger old = [defaults integerForKey:@"HapticStrength"];
    _usesSystemTick = old < 1 || old > 4;
    if (old == 1) _strengthPercent = 29;
    if (old == 3) _strengthPercent = 100;
    if (old == 4) _strengthPercent = 0;
    [self saveHapticSettings];
}

- (NSMenu *)makeStrengthMenu {
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Haptic Strength"];
    menu.autoenablesItems = NO;
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 244, 59)];
    view.autoresizingMask = NSViewWidthSizable;
    NSTextField *label = [NSTextField labelWithString:@"Tick strength"];
    label.font = [NSFont menuFontOfSize:13];
    label.frame = NSMakeRect(16, 32, 135, 19);
    [view addSubview:label];
    _strengthValue = [NSTextField labelWithString:@""];
    _strengthValue.font = [NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightRegular];
    _strengthValue.textColor = NSColor.secondaryLabelColor;
    _strengthValue.alignment = NSTextAlignmentRight;
    _strengthValue.frame = NSMakeRect(157, 32, 71, 19);
    _strengthValue.autoresizingMask = NSViewMinXMargin;
    [view addSubview:_strengthValue];
    _strengthSlider = [NSSlider sliderWithValue:_strengthPercent minValue:0 maxValue:100
                                          target:self action:@selector(slideStrength:)];
    _strengthSlider.continuous = YES;
    _strengthSlider.frame = NSMakeRect(13, 7, 218, 22);
    _strengthSlider.autoresizingMask = NSViewWidthSizable;
    [_strengthSlider setAccessibilityLabel:@"Haptic strength, percent"];
    [view addSubview:_strengthSlider];
    NSMenuItem *control = [menu addItemWithTitle:@"Tick strength" action:nil keyEquivalent:@""];
    control.view = view;
    [menu addItem:NSMenuItem.separatorItem];
    _systemTick = [menu addItemWithTitle:@"System" action:@selector(selectStrengthMode:) keyEquivalent:@""];
    _offTick = [menu addItemWithTitle:@"Off" action:@selector(selectStrengthMode:) keyEquivalent:@""];
    _systemTick.target = _offTick.target = self;
    return menu;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    _trackpad = [Trackpad new];
    _hud = [NotchHUD new];
    [self loadHapticSettings];
    _item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    _item.button.image = [NSImage imageWithSystemSymbolName:@"keyboard" accessibilityDescription:@"TrackSlider"];
    NSMenu *menu = [NSMenu new];
    menu.autoenablesItems = NO;
    menu.delegate = self;
    [menu addItemWithTitle:@"Haptic Strength" action:nil keyEquivalent:@""].submenu = [self makeStrengthMenu];
    _retryOutputs = [menu addItemWithTitle:@"Retry Brightness Controls" action:@selector(start) keyEquivalent:@""];
    _retryOutputs.target = self;
    _toggle = [menu addItemWithTitle:@"Pause Shortcuts" action:@selector(toggle:) keyEquivalent:@""];
    _toggle.target = self;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"Quick Guide…" action:@selector(showGuide:) keyEquivalent:@""].target = self;
    [menu addItemWithTitle:@"Quit TrackSlider" action:@selector(terminate:) keyEquivalent:@"q"].target = NSApp;
    _item.menu = menu;
    NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
    [center addObserver:self selector:@selector(sleep:) name:NSWorkspaceWillSleepNotification object:nil];
    [center addObserver:self selector:@selector(wake:) name:NSWorkspaceDidWakeNotification object:nil];
    [self start];
    if (![NSUserDefaults.standardUserDefaults boolForKey:GuidePresentedKey]) [self showGuide:nil];
}

- (void)showGuide:(id)sender {
    if (!_guide) _guide = [OnboardingController new];
    [_guide present];
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:GuidePresentedKey];
}

- (void)receiveContactFrame:(ContactFrame)frame {
    // SlideProgress covers both pickup and later brightness changes within the same swipe.
    unsigned long previousSlide = _session.slideCount;
    SlideUpdate update = [_session receive:frame];
    if (update == SlideProgress) {
        [_hud showBrightness:_session.selectedBrightness forEdge:_session.selectedEdge];
        [_guide observeBrightness:_session.selectedBrightness forEdge:_session.selectedEdge
                       beganSwipe:_session.slideCount != previousSlide];
    } else if (update == SlideEnded) {
        [_hud finishSlide];
        [_guide endSwipeOnLift:frame.count == 0];
    }
}

- (void)start {
    [self stop];
    if (_asleep || _paused) return;
    NSString *error = nil;
    _light = [KeyboardLight openWithError:&error];
    _keyboardProblem = error;
    error = nil;
    _display = [DisplayLight openWithError:&error];
    _displayProblem = error;
    __weak TrackSliderApp *weakSelf = self;
    _session = [[SliderSession alloc] initWithReadBrightness:^float(SliderEdge edge) {
        return [weakSelf brightnessForEdge:edge];
    } writeBrightness:^BOOL(SliderEdge edge, float value) {
        return [weakSelf setBrightness:value forEdge:edge];
    } tick:^BOOL{
        return [weakSelf playSelectedTick];
    }];
    if ([_trackpad start:^(ContactFrame frame) {
        [weakSelf receiveContactFrame:frame];
    } error:&error]) {
        _problem = nil;
        [self refresh];
        return;
    }
    [self failed:error];
}

- (float)brightnessForEdge:(SliderEdge)edge {
    if (edge == BottomEdge && _display) {
        float value = _display.brightness;
        if (isfinite(value)) return value;
        _display = nil;
        _displayProblem = @"Display brightness read failed";
    } else if (edge == TopEdge && _light) {
        float value = _light.brightness;
        if (isfinite(value)) return value;
        _light = nil;
        _keyboardProblem = @"Keyboard brightness read failed";
    } else {
        return NAN;
    }
    [self refresh];
    return NAN;
}

- (BOOL)setBrightness:(float)value forEdge:(SliderEdge)edge {
    if (edge == BottomEdge) {
        if (!_display) return NO;
        if ([_display setBrightness:value]) return YES;
        _display = nil;
        _displayProblem = @"Display brightness write failed";
    } else if (edge == TopEdge) {
        if (!_light) return NO;
        if ([_light setBrightness:value]) return YES;
        _light = nil;
        _keyboardProblem = @"Keyboard brightness write failed";
    } else {
        return NO;
    }
    [self refresh];
    return NO;
}

- (void)failed:(NSString *)problem {
    _problem = [problem copy];
    NSLog(@"TrackSlider: %@", _problem);
    [self stop];
    [self refresh];
}

- (void)stop {
    [_previewTimer invalidate];
    _previewTimer = nil;
    [_trackpad stop];
    [_guide endSwipeOnLift:NO];
    [_hud hide];
    [_session reset];
    _session = nil;
    _light = nil;
    _display = nil;
    _displayProblem = _keyboardProblem = nil;
}

- (void)refresh {
    NSString *outputProblem = _keyboardProblem && _displayProblem ? @"Keyboard and display brightness unavailable"
                                                                  : (_keyboardProblem ?: _displayProblem);
    _item.button.toolTip = _problem ?: outputProblem ?: (_paused ? @"TrackSlider · Shortcuts paused" : @"TrackSlider · Top edge for keyboard, bottom edge for display");
    _retryOutputs.hidden = !outputProblem || !_session;
    _retryOutputs.toolTip = outputProblem;
    _toggle.title = _problem ? @"Retry Shortcuts" : (_paused ? @"Resume Shortcuts" : @"Pause Shortcuts");
    _toggle.toolTip = _problem;
    _item.button.appearsDisabled = _paused || _problem != nil || (!_light && !_display);
    BOOL systemOnly = _session && !_trackpad.supportsCustomHaptics;
    _strengthSlider.enabled = !systemOnly;
    _strengthSlider.integerValue = _strengthPercent;
    _strengthValue.stringValue = _usesSystemTick ? @"System" : [NSString stringWithFormat:@"%ld%%", (long)_strengthPercent];
    _systemTick.state = _usesSystemTick ? NSControlStateValueOn : NSControlStateValueOff;
    _offTick.state = !_usesSystemTick && _strengthPercent == 0 ? NSControlStateValueOn : NSControlStateValueOff;
    if (!outputProblem && systemOnly && !_usesSystemTick && _strengthPercent > 0) {
        _item.button.toolTip = @"TrackSlider · Using system haptics · custom strength unavailable";
    }
}
- (void)menuNeedsUpdate:(NSMenu *)menu { [self refresh]; }

- (BOOL)playSelectedTick {
    if (_usesSystemTick) return [_trackpad playSystemTick];
    return [_trackpad playTickAtPercent:_strengthPercent];
}

- (void)previewStrength {
    _previewTimer = nil;
    _lastPreview = NSProcessInfo.processInfo.systemUptime;
    if (_session) [self playSelectedTick];
}

- (void)slideStrength:(NSSlider *)sender {
    NSInteger percent = lround(sender.doubleValue);
    if (!_usesSystemTick && percent == _strengthPercent) return;
    _usesSystemTick = NO;
    _strengthPercent = percent;
    [self saveHapticSettings];
    [_session cancelPendingFeedback];
    [self refresh];
    if (!_session || percent == 0) {
        [_previewTimer invalidate];
        _previewTimer = nil;
        return;
    }
    // Sample a fast drag at most ten times per second, including its final setting.
    if (_previewTimer) return;
    NSTimeInterval delay = _lastPreview + 0.1 - NSProcessInfo.processInfo.systemUptime;
    if (delay <= 0) {
        [self previewStrength];
    } else {
        _previewTimer = [NSTimer timerWithTimeInterval:delay repeats:NO block:^(NSTimer *timer) {
            if (timer == self->_previewTimer) [self previewStrength];
        }];
        [NSRunLoop.mainRunLoop addTimer:_previewTimer forMode:NSRunLoopCommonModes];
    }
}

- (void)selectStrengthMode:(NSMenuItem *)choice {
    [_previewTimer invalidate];
    _previewTimer = nil;
    [_session cancelPendingFeedback];
    _usesSystemTick = choice == _systemTick;
    if (!_usesSystemTick) _strengthPercent = 0;
    [self saveHapticSettings];
    [self refresh];
    if (_usesSystemTick) [self previewStrength];
}

- (void)toggle:(id)sender {
    _paused = _problem ? NO : !_paused;
    _problem = nil;
    [self start];
    [self refresh];
}
- (void)sleep:(NSNotification *)note { _asleep = YES; [self stop]; }
- (void)wake:(NSNotification *)note { _asleep = NO; [self start]; }
- (void)applicationWillTerminate:(NSNotification *)note {
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
    [self stop];
}
@end

int main(void) { @autoreleasepool {
    NSApplication *app = NSApplication.sharedApplication;
    [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
    __attribute__((objc_precise_lifetime)) TrackSliderApp *delegate = [TrackSliderApp new];
    app.delegate = delegate;
    [app run];
    return 0;
} }
