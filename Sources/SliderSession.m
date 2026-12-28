#import "SliderSession.h"
#import <QuartzCore/CAMediaTiming.h>
#import <math.h>

static const double fullLevel = 9;
static const double stepsPerWidth = 10;
// Normalized coordinates and hardware readbacks arrive as floats.
static const double stepEpsilon = 1e-6;

@implementation SliderSession {
    Gesture _gesture;
    float (^_read)(SliderEdge);
    BOOL (^_write)(SliderEdge, float);
    BOOL (^_tick)(void);
    NSTimer *_timer;
    NSUInteger _pending;
    CFTimeInterval _nextPulse;
    double _level, _fractionalSteps;
}
- (instancetype)initWithReadBrightness:(float (^)(SliderEdge))read
                       writeBrightness:(BOOL (^)(SliderEdge, float))write
                                  tick:(BOOL (^)(void))tick {
    if ((self = [super init])) {
        _read = [read copy];
        _write = [write copy];
        _tick = [tick copy];
    }
    return self;
}

- (float)selectedBrightness { return (float)(_level / fullLevel); }

- (void)cancelPendingFeedback {
    [_timer invalidate];
    _timer = nil;
    _pending = 0;
    _nextPulse = 0;
}

- (void)reset {
    [self cancelPendingFeedback];
    _gesture = (Gesture){0};
}

- (void)playPending {
    if (!_pending || _timer) return;
    // Space pulses from a skipped sample so they can be felt individually.
    const CFTimeInterval spacing = 0.025;
    CFTimeInterval now = CACurrentMediaTime();
    if (now >= _nextPulse) {
        _pending--;
        if (!_tick()) {
            [self cancelPendingFeedback];
            return;
        }
        _ticksThisSlide++;
        _nextPulse = now + spacing;
    }
    if (!_pending) return;
    __weak SliderSession *weakSelf = self;
    _timer = [NSTimer timerWithTimeInterval:MAX(0, _nextPulse - now) repeats:NO block:^(NSTimer *timer) {
        SliderSession *session = weakSelf;
        if (!session || timer != session->_timer) return;
        session->_timer = nil;
        [session playPending];
    }];
    [[NSRunLoop mainRunLoop] addTimer:_timer forMode:NSRunLoopCommonModes];
}

- (SlideUpdate)receive:(ContactFrame)frame {
    BOOL wasSliding = _gesture.phase == Sliding;
    float travel = advanceGesture(&_gesture, frame);
    if (_gesture.phase != Sliding) {
        if (_pending || _nextPulse) [self cancelPendingFeedback];
        return wasSliding ? SlideEnded : SlideUnchanged;
    }
    if (!wasSliding) {
        float brightness = _read(_gesture.edge);
        if (!isfinite(brightness) || brightness < 0 || brightness > 1) {
            _gesture.phase = BlockedUntilLift;
            return SlideUnchanged;
        }
        _level = brightness * fullLevel;
        if (fabs(_level - round(_level)) < stepEpsilon) _level = round(_level);
        _fractionalSteps = 0;
        _selectedEdge = _gesture.edge;
        _slideCount++;
        _ticksThisSlide = 0;
    }

    _fractionalSteps += travel * stepsPerWidth;
    // Discard outward travel at either stop so a reversal responds from here.
    if (_level == fullLevel) _fractionalSteps = fmin(0, _fractionalSteps);
    if (_level == 0) _fractionalSteps = fmax(0, _fractionalSteps);
    int steps = (int)(_fractionalSteps + copysign(stepEpsilon, _fractionalSteps));
    if (!steps) return wasSliding ? SlideUnchanged : SlideProgress;

    double nextLevel = fmax(0, fmin(fullLevel, _level + steps));
    if (!_write(_gesture.edge, (float)(nextLevel / fullLevel))) {
        [self cancelPendingFeedback];
        _gesture.phase = BlockedUntilLift;
        return wasSliding ? SlideEnded : SlideUnchanged;
    }
    _pending += (NSUInteger)ceil(fabs(nextLevel - _level));
    _level = nextLevel;
    _fractionalSteps = (_level == 0 || _level == fullLevel) ? 0 : _fractionalSteps - steps;
    [self playPending];
    return SlideProgress;
}
@end
