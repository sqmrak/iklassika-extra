#import <Foundation/Foundation.h>

@interface IKDiagnostics : NSObject

/* both checks request a small page of the site and report back on the main queue */
+ (void)runLibcurlTestWithCompletion:(void (^)(NSString *message))completion;

+ (void)runSiteTestWithCompletion:(void (^)(NSString *message))completion;

@end
