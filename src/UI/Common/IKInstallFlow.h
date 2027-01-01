#import <UIKit/UIKit.h>

@class IKAppItem;

@interface IKInstallFlow : NSObject

/* the detail response replaces the preview while the card is open */
@property (nonatomic, strong) IKAppItem *app;

/* only foreground installs block the card */
@property (nonatomic, copy) void (^busyHandler)(BOOL busy);

/* the queue keeps the job after the card closes */
@property (nonatomic, copy) void (^closeHandler)(void);

- (id)initWithApp:(IKAppItem *)app presenter:(UIViewController *)presenter;

- (void)begin;

@end
