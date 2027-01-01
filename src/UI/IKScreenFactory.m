#import "IKScreenFactory.h"

#import "Core/IKDesign.h"
#import "Core/IKEnvironment.h"
#import "UI/Common/IKTheme.h"
#import "UI/IKRootTabBarController.h"
#import "UI/Modern/IKModernAccentViewController.h"
#import "UI/Modern/IKModernNavigationController.h"
#import "UI/Modern/IKModernRootViewController.h"

#import "UI/Modern/IKModernTheme.h"
#import "UI/Modern/IKModernVersionPickerViewController.h"
#import "UI/Screens/AppDetail/IKVersionPickerViewController.h"
#import "UI/Screens/Settings/IKSettingsViewController.h"

@implementation IKScreenFactory

+ (UIViewController *)rootViewController {
	if ([IKDesign isModern]) {
		return [[IKModernRootViewController alloc] init];
	}

	return [[IKRootTabBarController alloc] init];
}

+ (void)presentSettingsFromViewController:(UIViewController *)viewController animated:(BOOL)animated {
	[self presentSettingsFromViewController:viewController animated:animated showingAccent:NO];
}

+ (void)presentSettingsFromViewController:(UIViewController *)viewController
								 animated:(BOOL)animated
							showingAccent:(BOOL)showingAccent {
	UINavigationController *navigation = nil;
	if ([IKDesign isModern]) {
		navigation = [[IKModernNavigationController alloc]
					  initWithRootViewController:[[IKSettingsViewController alloc] init]];
		[IKModernTheme styleNavigationBar:navigation.navigationBar];
		/* a dissolve instead of the system slide, so a modal appears like the screens of the modern design */
		navigation.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
		if (showingAccent) {
			[navigation pushViewController:[[IKModernAccentViewController alloc] init] animated:NO];
		}
	} else {
		navigation = [[UINavigationController alloc]
					  initWithRootViewController:[[IKSettingsViewController alloc] init]];
		[IKTheme styleNavigationBar:navigation.navigationBar];
	}

	navigation.modalPresentationStyle = [IKEnvironment isIPad] ? UIModalPresentationFormSheet : UIModalPresentationFullScreen;
	navigation.view.backgroundColor = [IKDesign isModern] ? [IKModernTheme backgroundColor] : [IKTheme backgroundColor];
	[viewController presentViewController:navigation animated:animated completion:nil];
}

+ (UIViewController *)versionPickerWithVersions:(NSArray *)versions
								 selectedVersion:(IKAppItem *)selectedVersion
									  completion:(void (^)(IKAppItem *selected))completion {
	UINavigationController *navigation = nil;
	if ([IKDesign isModern]) {
		IKModernVersionPickerViewController *picker = [[IKModernVersionPickerViewController alloc]
													  initWithVersions:versions
													  selectedVersion:selectedVersion
													  completion:completion];
		navigation = [[IKModernNavigationController alloc] initWithRootViewController:picker];
		[IKModernTheme styleNavigationBar:navigation.navigationBar];
		navigation.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
	} else {
		IKVersionPickerViewController *picker = [[IKVersionPickerViewController alloc]
												initWithVersions:versions
												selectedVersion:selectedVersion
												completion:completion];
		navigation = [[UINavigationController alloc] initWithRootViewController:picker];
		[IKTheme styleNavigationBar:navigation.navigationBar];
	}

	navigation.modalPresentationStyle = [IKEnvironment isIPad]
		? UIModalPresentationFormSheet : UIModalPresentationPageSheet;
	return navigation;
}

@end
