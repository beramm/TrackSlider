#import <Foundation/Foundation.h>
#import "Gesture.h"

typedef NS_ENUM(NSInteger, SlideUpdate) { SlideUnchanged, SlideProgress, SlideEnded };

// Main-thread session. Hardware writes and haptic requests are injected for replay tests.
@interface SliderSession : NSObject
- (instancetype)initWithReadBrightness:(float (^)(SliderEdge edge))read
                       writeBrightness:(BOOL (^)(SliderEdge edge, float value))write
                                  tick:(BOOL (^)(void))tick;
- (SlideUpdate)receive:(ContactFrame)frame;
- (void)reset;
- (void)cancelPendingFeedback;
@property(readonly) unsigned long slideCount;
@property(readonly) unsigned ticksThisSlide;
@property(readonly) float selectedBrightness;
@property(readonly) SliderEdge selectedEdge;
@end
