#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

@class IKAppItem;

typedef void (^IKInstallProgressBlock)(NSString *message, CGFloat fraction);

typedef void (^IKInstallCompletion)(BOOL success, NSString *message, NSURL *packageURL);

@interface IKAppInstaller : NSObject

+ (IKAppInstaller *)sharedInstaller;

+ (BOOL)isDEBURLString:(NSString *)urlString;

/* only the deb ships the ikdpkg helper */
+ (BOOL)canInstallDEB;

+ (BOOL)isBackgroundInstallEnabled;
+ (void)setBackgroundInstallEnabled:(BOOL)enabled;

- (void)installApp:(IKAppItem *)app
          progress:(IKInstallProgressBlock)progress
        completion:(IKInstallCompletion)completion;

@end
