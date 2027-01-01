#import <UIKit/UIKit.h>

@class IKAppItem;

/* ios 5 and 6 cannot replace the system transition, so animate the navigation view itself */
@interface IKModernNavigationController : UINavigationController

/* a missing source icon uses the regular push transition */
+ (void)pushDetailForApp:(IKAppItem *)app
			fromIconView:(UIView *)iconView
			inNavigation:(UINavigationController *)navigation;

@end
