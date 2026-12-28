#import <Foundation/Foundation.h>
#import "Contact.h"

@interface Trackpad : NSObject
// Call on the main thread. Frames also arrive on the main thread.
- (BOOL)start:(void (^)(ContactFrame))receive error:(NSString **)error;
- (void)stop;
@property(readonly) BOOL supportsCustomHaptics;
- (BOOL)playSystemTick;
- (BOOL)playTickAtPercent:(NSInteger)percent;
@end
