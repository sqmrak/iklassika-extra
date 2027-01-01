#import <Foundation/Foundation.h>

/* posted on the main thread after a change or reset, with a nil object */
extern NSString *const IKAccentDidChangeNotification;

@interface IKAccent : NSObject

+ (BOOL)isCustom;

/* without a saved choice the default follows the current theme */
+ (void)getHue:(float *)hue saturation:(float *)saturation brightness:(float *)brightness;
+ (void)getRed:(float *)red green:(float *)green blue:(float *)blue;

+ (void)setHue:(float)hue saturation:(float)saturation brightness:(float)brightness;

+ (void)reset;

@end
