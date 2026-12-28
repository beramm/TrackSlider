#import <AppKit/AppKit.h>
#import "Gesture.h"

@interface OnboardingController : NSWindowController
- (void)present;
- (void)observeBrightness:(float)brightness forEdge:(SliderEdge)edge beganSwipe:(BOOL)began;
- (void)endSwipeOnLift:(BOOL)lifted;
@end
