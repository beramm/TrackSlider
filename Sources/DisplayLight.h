#import <Foundation/Foundation.h>

@interface DisplayLight : NSObject
+ (instancetype)openWithError:(NSString **)error;
- (BOOL)setBrightness:(float)value;
- (float)brightness;
@end
