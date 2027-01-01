#import <UIKit/UIKit.h>

@class IKAppItem;

@interface IKAppDetailPresenter : NSObject

+ (void)presentApp:(IKAppItem *)app
fromViewController:(UIViewController *)viewController;

+ (void)presentApp:(IKAppItem *)app
	  fromIconView:(UIView *)iconView
fromViewController:(UIViewController *)viewController;

@end
