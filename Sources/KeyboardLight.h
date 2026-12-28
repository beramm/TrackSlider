#import <Foundation/Foundation.h>

@interface KeyboardLight : NSObject
+ (instancetype)openWithError:(NSString **)error;
- (BOOL)setBrightness:(float)value;
- (float)brightness;
- (float)hardwareLevel;
@end
