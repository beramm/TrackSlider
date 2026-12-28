#import <AppKit/AppKit.h>
#import "Gesture.h"

@interface NotchHUD : NSObject
- (void)showBrightness:(float)value forEdge:(SliderEdge)edge;
- (void)finishSlide;
- (void)hide;
@end
