#import "OnboardingController.h"
#import <QuartzCore/QuartzCore.h>

static NSColor *ink(CGFloat red, CGFloat green, CGFloat blue) {
    return [NSColor colorWithSRGBRed:red green:green blue:blue alpha:1];
}

static void fillRoundRect(NSRect rect, CGFloat radius, NSColor *color) {
    [color setFill];
    [[NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius] fill];
}

static void drawText(NSString *text, NSPoint point, NSFont *font, NSColor *color) {
    [text drawAtPoint:point withAttributes:@{NSFontAttributeName:font, NSForegroundColorAttributeName:color}];
}

// The drawing uses local coordinates only. Real swipes still go through SliderSession.
@interface GuideIllustration : NSView
- (void)displayPage:(NSUInteger)page;
- (void)showPercent:(NSInteger)percent;
- (void)stopAnimation;
@end

@implementation GuideIllustration {
    NSUInteger _page;
    NSInteger _percent;
    CALayer *_finger;
}

- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.wantsLayer = YES;
        self.layer.cornerRadius = 16;
        self.layer.masksToBounds = YES;
        _finger = [CALayer layer];
        _finger.bounds = CGRectMake(0, 0, 18, 18);
        _finger.cornerRadius = 9;
        _finger.borderWidth = 2;
        _finger.borderColor = NSColor.whiteColor.CGColor;
        _finger.backgroundColor = [NSColor colorWithWhite:1 alpha:0.25].CGColor;
        [self.layer addSublayer:_finger];
        [self setAccessibilityElement:YES];
        [self setAccessibilityRole:NSAccessibilityImageRole];
        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(motionChanged:)
              name:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification object:nil];
    }
    return self;
}

- (void)dealloc {
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}

- (void)motionChanged:(NSNotification *)note { [self updateFinger]; }
- (void)stopAnimation { [_finger removeAllAnimations]; }

- (void)updateFinger {
    [_finger removeAllAnimations];
    BOOL hidden = _page == 2;
    CGFloat center = NSMidX(self.bounds);
    CGFloat y = _page == 0 ? 132 : 46;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _finger.hidden = hidden;
    _finger.position = CGPointMake(center, y);
    [CATransaction commit];
    if (hidden || NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion) return;
    CABasicAnimation *glide = [CABasicAnimation animationWithKeyPath:@"position.x"];
    glide.fromValue = @(center - 65);
    glide.toValue = @(center + 65);
    glide.duration = 1.8;
    glide.autoreverses = YES;
    glide.repeatCount = HUGE_VALF;
    glide.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_finger addAnimation:glide forKey:@"swipe"];
}

- (void)displayPage:(NSUInteger)page {
    _page = page;
    _percent = -1;
    NSArray *descriptions = @[@"The narrow edge nearest the keyboard controls the keyboard backlight.",
                              @"The narrow edge nearest you controls the built-in display.",
                              @"The percentage appears at the top center. The keyboard icon opens TrackSlider’s menu."];
    [self setAccessibilityLabel:descriptions[page]];
    [self updateFinger];
    self.needsDisplay = YES;
}

- (void)showPercent:(NSInteger)percent {
    if (percent == _percent) return;
    _percent = percent;
    [self setAccessibilityValue:[NSString stringWithFormat:@"%ld percent", (long)percent]];
    self.needsDisplay = YES;
}

- (void)drawRect:(NSRect)dirty {
    NSColor *mint = ink(0.53, 0.93, 0.81);
    NSColor *gold = ink(1.0, 0.80, 0.48);
    NSColor *accent = _page == 1 ? gold : mint;
    NSColor *base = _page == 1 ? ink(0.20, 0.17, 0.14) : ink(0.10, 0.19, 0.20);
    NSGradient *wash = [[NSGradient alloc] initWithStartingColor:base endingColor:ink(0.065, 0.08, 0.10)];
    [wash drawInRect:self.bounds angle:-35];
    NSFont *small = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    NSColor *pale = ink(0.78, 0.82, 0.84);
    CGFloat center = NSMidX(self.bounds);
    if (_page == 2) {
        // A cropped display with the readout and status icon in their familiar places.
        NSRect screen = NSMakeRect(50, 43, NSWidth(self.bounds)-100, 115);
        fillRoundRect(NSInsetRect(screen, -2, -2), 12, ink(0.36, 0.41, 0.45));
        fillRoundRect(screen, 10, ink(0.18, 0.23, 0.28));
        fillRoundRect(NSMakeRect(center-56, 149, 112, 10), 3, NSColor.blackColor);
        fillRoundRect(NSMakeRect(center-56, 119, 112, 37), 8, NSColor.blackColor);
        drawText(@"Keyboard", NSMakePoint(center-44, 133), [NSFont systemFontOfSize:10 weight:NSFontWeightSemibold], NSColor.whiteColor);
        drawText(@"56%", NSMakePoint(center+19, 133), [NSFont monospacedDigitSystemFontOfSize:10 weight:NSFontWeightMedium], NSColor.whiteColor);
        fillRoundRect(NSMakeRect(center-43, 126, 86, 3), 1.5, ink(0.25, 0.28, 0.30));
        fillRoundRect(NSMakeRect(center-43, 126, 48, 3), 1.5, mint);
        CGFloat iconX = NSMaxX(screen)-54;
        fillRoundRect(NSMakeRect(iconX-5, 132, 36, 22), 6, mint);
        NSImage *keyboard = [NSImage imageWithSystemSymbolName:@"keyboard" accessibilityDescription:nil];
        NSImageSymbolConfiguration *color = [NSImageSymbolConfiguration configurationWithPaletteColors:@[ink(0.05, 0.15, 0.15)]];
        [[keyboard imageWithSymbolConfiguration:color] drawInRect:NSMakeRect(iconX, 135, 26, 16)];
        fillRoundRect(NSMakeRect(iconX+11, 104, 1, 25), 0.5, mint);
        drawText(@"Keyboard menu", NSMakePoint(iconX-68, 82), small, mint);
        return;
    }

    CGFloat left = center - 134;
    NSColor *metal = ink(0.31, 0.36, 0.39);
    // The space bar anchors the drawing so the user can identify the near and far edges.
    fillRoundRect(NSMakeRect(left-12, 37, 292, 129), 11, metal);
    fillRoundRect(NSMakeRect(left-11, 38, 290, 127), 10, ink(0.22, 0.26, 0.29));
    CGFloat keyX = left;
    for (NSNumber *width in @[@27, @29, @132, @29, @31]) {
        fillRoundRect(NSMakeRect(keyX, 143, width.doubleValue, 14), 3, ink(0.09, 0.12, 0.14));
        keyX += width.doubleValue + 5;
    }
    NSRect pad = NSMakeRect(center-95, 41, 190, 96);
    fillRoundRect(NSInsetRect(pad, -1, -1), 7, ink(0.12, 0.15, 0.17));
    fillRoundRect(pad, 6, ink(0.30, 0.35, 0.38));
    [NSGraphicsContext saveGraphicsState];
    [[NSBezierPath bezierPathWithRoundedRect:pad xRadius:6 yRadius:6] addClip];
    CGFloat bandHeight = NSHeight(pad) * 0.10;
    CGFloat bandY = _page == 0 ? NSMaxY(pad)-bandHeight : NSMinY(pad);
    fillRoundRect(NSMakeRect(NSMinX(pad), bandY, NSWidth(pad), bandHeight), 0, [accent colorWithAlphaComponent:0.72]);
    [NSGraphicsContext restoreGraphicsState];
    drawText(@"← Dimmer", NSMakePoint(NSMinX(pad), 13), small, pale);
    drawText(@"Brighter →", NSMakePoint(NSMaxX(pad)-58, 13), small, pale);
    if (_percent >= 0) {
        NSString *reading = [NSString stringWithFormat:@"%ld%%", (long)_percent];
        NSFont *digits = [NSFont monospacedDigitSystemFontOfSize:16 weight:NSFontWeightSemibold];
        CGFloat width = [reading sizeWithAttributes:@{NSFontAttributeName:digits}].width;
        drawText(reading, NSMakePoint(center-width/2, 78), digits, NSColor.whiteColor);
    }
}
@end

@interface OnboardingController () <NSWindowDelegate>
@end

@implementation OnboardingController {
    NSUInteger _page;
    BOOL _advanceOnLift;
    GuideIllustration *_illustration;
    NSTextField *_heading, *_body, *_progress;
    NSButton *_back, *_next, *_skip;
}

- (instancetype)init {
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 544, 410)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
    if ((self = [super initWithWindow:window])) {
        window.title = @"TrackSlider Guide";
        window.delegate = self;
        window.releasedWhenClosed = NO;
        NSView *view = window.contentView;
        _illustration = [[GuideIllustration alloc] initWithFrame:NSMakeRect(24, 205, 496, 183)];
        [view addSubview:_illustration];

        _heading = [NSTextField labelWithString:@""];
        _heading.font = [NSFont systemFontOfSize:27 weight:NSFontWeightSemibold];
        _heading.frame = NSMakeRect(28, 148, 488, 37);
        [view addSubview:_heading];
        _body = [NSTextField wrappingLabelWithString:@""];
        _body.font = [NSFont systemFontOfSize:15];
        _body.textColor = NSColor.secondaryLabelColor;
        _body.frame = NSMakeRect(29, 68, 482, 75);
        [view addSubview:_body];

        NSBox *separator = [NSBox new];
        separator.boxType = NSBoxSeparator;
        separator.frame = NSMakeRect(0, 62, 544, 1);
        [view addSubview:separator];
        _progress = [NSTextField labelWithString:@""];
        _progress.textColor = NSColor.secondaryLabelColor;
        _progress.font = [NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightMedium];
        _progress.frame = NSMakeRect(29, 21, 56, 18);
        [view addSubview:_progress];
        _skip = [NSButton buttonWithTitle:@"Skip tour" target:window action:@selector(performClose:)];
        _skip.bordered = NO;
        _skip.frame = NSMakeRect(83, 17, 78, 26);
        _skip.keyEquivalent = @"\e";
        [view addSubview:_skip];
        _back = [NSButton buttonWithTitle:@"Back" target:self action:@selector(back:)];
        _back.frame = NSMakeRect(336, 13, 86, 34);
        [view addSubview:_back];
        _next = [NSButton buttonWithTitle:@"Next" target:self action:@selector(next:)];
        _next.keyEquivalent = @"\r";
        _next.frame = NSMakeRect(428, 13, 92, 34);
        [view addSubview:_next];
        [window center];
    }
    return self;
}

- (void)renderPage {
    _advanceOnLift = NO;
    NSArray *headings = @[@"Adjust your keyboard light", @"Adjust your display", @"Find your controls"];
    NSArray *bodies = @[
        @"Swipe one finger along the top edge of your trackpad, nearest the keys. Move right to brighten the keyboard or left to dim it. Lift your finger to continue.",
        @"Now swipe along the bottom edge to adjust the built-in screen. Each swipe starts from the current brightness. Lift your finger to continue to the controls.",
        @"Watch the percentage beneath the notch and feel a tick at each brightness step. Open the keyboard menu to adjust Haptic Strength, silence the ticks, pause shortcuts, or replay this guide."
    ];
    _heading.stringValue = headings[_page];
    _body.stringValue = bodies[_page];
    [_illustration displayPage:_page];
    [_illustration setAccessibilityValue:nil];
    _progress.stringValue = [NSString stringWithFormat:@"%lu of 3", (unsigned long)_page+1];
    _next.title = _page == 2 ? @"Done" : @"Next";
    _back.hidden = _page == 0;
    _skip.hidden = _page == 2;
    NSAccessibilityPostNotification(self.window, NSAccessibilityLayoutChangedNotification);
}

- (void)present {
    if (!self.window.isVisible) {
        _page = 0;
        [self renderPage];
    }
    [NSApp activate];
    [self.window makeKeyAndOrderFront:nil];
}

- (void)windowWillClose:(NSNotification *)note {
    _advanceOnLift = NO;
    [_illustration stopAnimation];
}

- (void)back:(id)sender {
    if (_page > 0) { _page--; [self renderPage]; }
}

- (void)next:(id)sender {
    if (_page == 2) { [self close]; return; }
    _page++;
    [self renderPage];
}

- (void)observeBrightness:(float)brightness forEdge:(SliderEdge)edge beganSwipe:(BOOL)began {
    if (!self.window.isVisible) return;
    BOOL matchesPage = (_page == 0 && edge == TopEdge) || (_page == 1 && edge == BottomEdge);
    if (began) _advanceOnLift = matchesPage;
    if (matchesPage) [_illustration showPercent:lroundf(brightness * 100)];
}

- (void)endSwipeOnLift:(BOOL)lifted {
    BOOL advance = lifted && _advanceOnLift && self.window.isVisible;
    _advanceOnLift = NO;
    if (advance) [self next:nil];
}
@end
