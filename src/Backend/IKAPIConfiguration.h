#import <Foundation/Foundation.h>

@interface IKAPIConfiguration : NSObject

/* use https directly to avoid the redirect on every request */
+ (NSString *)siteURLString;

+ (NSString *)userAgent;

@end
