#import <UIKit/UIKit.h>

@interface IKCustomization : NSObject

+ (BOOL)isEnabled;
+ (void)setEnabled:(BOOL)enabled;

+ (void)migrateAccent;
+ (NSString *)accentName;
+ (UIColor *)accentColor;
/* both bars use the same brightness, 25, 50 or 75 percent */
+ (NSInteger)barBrightness;
+ (void)setBarBrightness:(NSInteger)percent;

+ (UIColor *)barAccentColor;
+ (UIColor *)selectedImageTintColor;
+ (UIColor *)barButtonTintColor;

/* refresh visible bars as well as the appearance defaults */
+ (void)apply;

@end
