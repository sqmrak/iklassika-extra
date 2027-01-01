#import <UIKit/UIKit.h>

@interface IKResourceImage : NSObject

/* a missing icon is optional, callers can use the title instead */
+ (UIImage *)iconNamed:(NSString *)name;

@end
