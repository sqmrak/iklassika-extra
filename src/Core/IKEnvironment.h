#import <Foundation/Foundation.h>

@interface IKEnvironment : NSObject

+ (NSString *)deviceSummary;

/* the running slice, which can differ from the hardware */
+ (NSString *)architecture;

+ (NSString *)iOSVersion;

/* the catalog accepts ios_major_version from 1 to 10, use iOSVersion for installation checks */
+ (NSInteger)iOSMajorVersion;

+ (BOOL)isIPad;

+ (BOOL)isAtLeastIOS7;

/* CFBundleShortVersionString */
+ (NSString *)appVersion;

/* fall back to CFBundleName when the display name is missing */
+ (NSString *)appDisplayName;

@end
