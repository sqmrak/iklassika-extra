#import <Foundation/Foundation.h>

/* low memory can leave us without a system crash report, keep the last launch steps in Caches/crashlog.txt */
@interface IKCrashLog : NSObject

/* install once at launch */
+ (void)install;

+ (void)note:(NSString *)line;

@end
