#import "Backend/IKAPIClient.h"
#import "Core/IKDesign.h"
#import "UI/Modern/IKModernNavigationController.h"
#import "IKAppDetailPresenter.h"

#import "IKAppDetailViewController.h"
#import "Models/IKAppItem.h"
#import "UI/Common/IKTheme.h"

@implementation IKAppDetailPresenter

+ (void)presentApp:(IKAppItem *)app
fromViewController:(UIViewController *)viewController {
	[self presentApp:app fromIconView:nil fromViewController:viewController];
}

+ (void)presentApp:(IKAppItem *)app
	  fromIconView:(UIView *)iconView
fromViewController:(UIViewController *)viewController {
	if (app.identifier <= 0 || !viewController) return;
	app = [[IKAPIClient sharedClient] previewForApp:app];
	if ([IKDesign isModern]) {
		[IKModernNavigationController pushDetailForApp:app fromIconView:iconView inNavigation:viewController.navigationController];
		return;
	}

	IKAppDetailViewController *detail = [[IKAppDetailViewController alloc] initWithApp:app];
	UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:detail];
	[IKTheme styleNavigationBar:navigation.navigationBar];

	navigation.modalPresentationStyle = UIModalPresentationPageSheet;
	[viewController presentViewController:navigation animated:YES completion:nil];
}

@end
