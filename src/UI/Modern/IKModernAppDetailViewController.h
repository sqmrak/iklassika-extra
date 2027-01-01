#import "IKModernViewController.h"

@class IKAppItem;

@interface IKModernAppDetailViewController : IKModernViewController

- (id)initWithApp:(IKAppItem *)app;

/* hide the destination icon until the moving copy arrives */
@property (nonatomic, assign) BOOL hidesIconUntilRevealed;

/* window coordinates, CGRectNull until the icon belongs to that window */
- (CGRect)iconFrameInWindow:(UIWindow *)window;
- (void)revealIcon;

@end
