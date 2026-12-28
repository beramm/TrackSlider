#import "NotchHUD.h"
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

// Align the click-through overlay to the camera's safe area even when
// AppKit would normally constrain the window below the menu bar.
@interface NotchPanel : NSPanel
@end
@implementation NotchPanel
- (BOOL)canBecomeKeyWindow { return NO; }
- (BOOL)canBecomeMainWindow { return NO; }
- (NSRect)constrainFrameRect:(NSRect)frame toScreen:(NSScreen *)screen { return frame; }
@end

static const CGFloat readoutHeight = 34;
static const CGFloat bounceRoom = 10;
static const CFTimeInterval returnDuration = 0.20;

static void animateLayer(CALayer *layer, NSString *key, CGFloat from, CGFloat to,
                         NSTimeInterval duration, CAMediaTimingFunctionName easing) {
    CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:key];
    animation.fromValue = @(from);
    animation.toValue = @(to);
    animation.duration = duration;
    animation.timingFunction = [CAMediaTimingFunction functionWithName:easing];
    [layer addAnimation:animation forKey:key];
}

@implementation NotchHUD {
    NotchPanel *_panel;
    NSView *_sheet, *_cameraBand;
    NSImageView *_icon;
    NSTextField *_name, *_percent;
    NSView *_track;
    CALayer *_fill;
    NSTimer *_dismissTimer;
    float _brightness;
    SliderEdge _edge;
    BOOL _closing;
    NSUInteger _transition;
}

- (instancetype)init {
    if ((self = [super init])) {
        _panel = [[NotchPanel alloc] initWithContentRect:NSZeroRect
                                              styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                                backing:NSBackingStoreBuffered defer:YES];
        _panel.opaque = NO;
        _panel.backgroundColor = NSColor.clearColor;
        _panel.hidesOnDeactivate = NO;
        _panel.ignoresMouseEvents = YES;
        _panel.excludedFromWindowsMenu = YES;
        _panel.animationBehavior = NSWindowAnimationBehaviorNone;
        _panel.level = NSStatusWindowLevel + 1;
        _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorStationary |
                                    NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorIgnoresCycle;

        NSView *content = _panel.contentView;
        content.wantsLayer = YES;
        content.layer.masksToBounds = YES;
        _sheet = [NSView new];
        _sheet.wantsLayer = YES;
        _sheet.layer.backgroundColor = NSColor.blackColor.CGColor;
        _sheet.layer.cornerRadius = 13;
        _sheet.layer.cornerCurve = kCACornerCurveContinuous;
        _sheet.layer.masksToBounds = YES;
        [content addSubview:_sheet];
        // This cap covers the animated labels as they pass behind the camera.
        _cameraBand = [NSView new];
        _cameraBand.wantsLayer = YES;
        _cameraBand.layer.backgroundColor = NSColor.blackColor.CGColor;
        [content addSubview:_cameraBand];
        _icon = [NSImageView new];
        _icon.contentTintColor = NSColor.whiteColor;
        _name = [NSTextField labelWithString:@""];
        _name.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
        _name.textColor = NSColor.whiteColor;
        _percent = [NSTextField labelWithString:@""];
        _percent.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightSemibold];
        _percent.textColor = NSColor.whiteColor;
        _percent.alignment = NSTextAlignmentRight;
        _track = [NSView new];
        _track.wantsLayer = YES;
        _track.layer.backgroundColor = [NSColor colorWithWhite:0.27 alpha:1].CGColor;
        _track.layer.cornerRadius = 2;
        _track.layer.masksToBounds = YES;
        _fill = [CALayer layer];
        _fill.backgroundColor = NSColor.whiteColor.CGColor;
        _fill.cornerRadius = 2;
        _fill.anchorPoint = CGPointZero;
        [_track.layer addSublayer:_fill];
        for (NSView *view in @[_icon, _name, _percent, _track]) [_sheet addSubview:view];
        [content setAccessibilityElement:YES];
        [content setAccessibilityRole:NSAccessibilityProgressIndicatorRole];
        [content setAccessibilityMinValue:@0];
        [content setAccessibilityMaxValue:@100];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(screensChanged:)
                                                   name:NSApplicationDidChangeScreenParametersNotification object:nil];
    }
    return self;
}

- (void)updateBarAnimated:(BOOL)animated {
    CGFloat width = NSWidth(_track.bounds) * _brightness;
    CGFloat from = (_fill.presentationLayer ?: _fill).bounds.size.width;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _fill.bounds = CGRectMake(0, 0, width, NSHeight(_track.bounds));
    if (animated) {
        animateLayer(_fill, @"bounds.size.width", from, width, 0.15, kCAMediaTimingFunctionEaseOut);
    } else {
        [_fill removeAnimationForKey:@"bounds.size.width"];
    }
    [CATransaction commit];
}

- (void)animateOpen:(BOOL)open fromHidden:(BOOL)hidden {
    BOOL reduceMotion = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    CGFloat travel = reduceMotion ? 0 : readoutHeight;
    CALayer *layer = _sheet.layer;
    CALayer *current = layer.presentationLayer ?: layer;
    CGFloat fromY = hidden ? travel : current.transform.m42;
    CALayer *surface = _panel.contentView.layer;
    CGFloat fromAlpha = hidden ? 0 : (surface.presentationLayer ?: surface).opacity;
    CGFloat toY = open ? 0 : travel;
    CGFloat toAlpha = open ? 1 : 0;

    _closing = !open;
    NSUInteger transition = ++_transition;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (!open) {
        __weak NotchHUD *weakSelf = self;
        [CATransaction setCompletionBlock:^{
            NotchHUD *hud = weakSelf;
            if (hud && hud->_transition == transition) [hud hide];
        }];
    }
    layer.transform = CATransform3DMakeTranslation(0, toY, 0);
    surface.opacity = toAlpha;
    if (reduceMotion) {
        [layer removeAnimationForKey:@"transform.translation.y"];
    } else if (open) {
        CASpringAnimation *spring = [CASpringAnimation animationWithKeyPath:@"transform.translation.y"];
        spring.mass = 1;
        spring.stiffness = 355;
        spring.damping = 20;
        spring.fromValue = @(fromY);
        spring.toValue = @0;
        spring.duration = spring.settlingDuration;
        [layer addAnimation:spring forKey:spring.keyPath];
    } else {
        animateLayer(layer, @"transform.translation.y", fromY, toY, returnDuration, kCAMediaTimingFunctionEaseInEaseOut);
    }
    CFTimeInterval fadeDuration = reduceMotion ? 0.16 : (open ? 0.12 : returnDuration);
    animateLayer(surface, @"opacity", fromAlpha, toAlpha, fadeDuration,
                 open ? kCAMediaTimingFunctionEaseOut : kCAMediaTimingFunctionEaseIn);
    [CATransaction commit];
}

- (BOOL)positionPanel {
    NSScreen *screen = NSScreen.mainScreen;
    for (NSScreen *candidate in NSScreen.screens) {
        NSNumber *displayID = candidate.deviceDescription[@"NSScreenNumber"];
        if (displayID && CGDisplayIsBuiltin(displayID.unsignedIntValue)) {
            screen = candidate;
            break;
        }
    }
    if (!screen) return NO;
    NSRect left = screen.auxiliaryTopLeftArea, right = screen.auxiliaryTopRightArea;
    CGFloat gap = NSMinX(right) - NSMaxX(left);
    BOOL hasNotch = screen.safeAreaInsets.top > 0 && !NSIsEmptyRect(left) && !NSIsEmptyRect(right) && gap > 0;
    CGFloat width = hasNotch ? gap : 192;
    CGFloat x = hasNotch ? NSMaxX(left) : NSMidX(screen.frame) - width / 2;
    CGFloat top = hasNotch ? NSMaxY(screen.frame) : NSMaxY(screen.visibleFrame) - 6;
    CGFloat bandHeight = hasNotch ? screen.safeAreaInsets.top : 0;
    CGFloat height = readoutHeight + bounceRoom + bandHeight;
    NSRect frame = [screen backingAlignedRect:NSMakeRect(x, top - height, width, height) options:NSAlignAllEdgesNearest];
    [_panel setFrame:frame display:NO];
    _panel.hasShadow = !hasNotch;
    width = NSWidth(frame);
    height = NSHeight(frame);
    // The moving black sheet spans the full camera band, with room above the
    // physical top edge to keep both sides filled even at peak overshoot.
    _sheet.frame = NSMakeRect(0, bounceRoom, width, height);
    _cameraBand.hidden = !hasNotch;
    CGFloat overlap = 1.0 / screen.backingScaleFactor;
    _cameraBand.frame = NSMakeRect(0, height - bandHeight - overlap, width, bandHeight + overlap);
    _sheet.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    _panel.contentView.layer.cornerRadius = hasNotch ? 0 : 13;
    _panel.contentView.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    _icon.frame = NSMakeRect(14, 12, 18, 17);
    BOOL compact = width < 158;
    _icon.hidden = compact && width >= 128;
    CGFloat nameX = _icon.hidden ? 12 : 38;
    _name.frame = NSMakeRect(nameX, 12, MAX(0, width - nameX - 62), 17);
    _name.hidden = width < 128;
    _percent.frame = NSMakeRect(width - 61, 11, 48, 19);
    _track.frame = NSMakeRect(15, 5, width - 30, 4);
    [self updateBarAnimated:NO];
    return YES;
}

- (void)screensChanged:(NSNotification *)note {
    if (_panel.visible && ![self positionPanel]) [self hide];
}

- (void)showBrightness:(float)value forEdge:(SliderEdge)edge {
    if ((edge != TopEdge && edge != BottomEdge) || !isfinite(value)) return;
    [_dismissTimer invalidate];
    _dismissTimer = nil;
    BOOL hidden = !_panel.visible;
    if (hidden && ![self positionPanel]) return;
    BOOL changedWheel = edge != _edge;
    if (changedWheel) {
        _edge = edge;
        _name.stringValue = edge == TopEdge ? @"Keyboard" : @"Display";
        NSString *symbol = edge == TopEdge ? @"keyboard" : @"sun.max.fill";
        _icon.image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:nil];
        [_panel.contentView setAccessibilityLabel:[_name.stringValue stringByAppendingString:@" brightness"]];
    }
    _brightness = fmaxf(0, fminf(1, value));
    NSInteger percent = lround(_brightness * 100.0);
    _percent.stringValue = [NSString stringWithFormat:@"%ld%%", (long)percent];
    [_panel.contentView setAccessibilityValue:@(percent)];
    [self updateBarAnimated:!hidden && !changedWheel && !NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion];
    if (hidden || _closing) [self animateOpen:YES fromHidden:hidden];
    if (hidden) [_panel orderFrontRegardless];
}

- (void)finishSlide {
    if (!_panel.visible || _dismissTimer || _closing) return;
    __weak NotchHUD *weakSelf = self;
    _dismissTimer = [NSTimer timerWithTimeInterval:0.85 repeats:NO block:^(NSTimer *timer) {
        NotchHUD *hud = weakSelf;
        if (hud && hud->_dismissTimer == timer) {
            hud->_dismissTimer = nil;
            [hud animateOpen:NO fromHidden:NO];
        }
    }];
    [NSRunLoop.mainRunLoop addTimer:_dismissTimer forMode:NSRunLoopCommonModes];
}

- (void)hide {
    _transition++;
    _closing = NO;
    [_dismissTimer invalidate];
    _dismissTimer = nil;
    [_panel orderOut:nil];
    [_sheet.layer removeAllAnimations];
    [_panel.contentView.layer removeAnimationForKey:@"opacity"];
    [_fill removeAllAnimations];
}
@end
