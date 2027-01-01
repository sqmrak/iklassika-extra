#import <Foundation/Foundation.h>

@class IKInstallJob;

extern NSString *const IKInstallQueueDidChangeNotification;

/* the queue lives for one run and posts changes on the main thread */
@interface IKInstallQueue : NSObject

+ (IKInstallQueue *)sharedQueue;

- (NSArray *)jobs;
- (IKInstallJob *)addJobWithTitle:(NSString *)title;
- (void)removeJob:(IKInstallJob *)job;
- (void)jobDidChange:(IKInstallJob *)job;

@end
