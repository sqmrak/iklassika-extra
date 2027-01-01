#import "IKModernViewController.h"

#import "Core/IKEnvironment.h"
#import "IKModernTheme.h"

@implementation IKModernViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	self.view.backgroundColor = [IKModernTheme backgroundColor];

	/* ios 7 extends a view under the bars by default, the modern bars are opaque and the layout starts below them */
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)]) {
		self.edgesForExtendedLayout = UIRectEdgeNone;
	}
}

/* ios 7 asks the controller, ios 5 and 6 get the style from the bar style set with the theme */
/* a button on one side only would push the title off the middle, the other side gets an empty item of the same width */
- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];

	UINavigationItem *item = self.navigationItem;
	if (item.titleView == nil) {
		return;
	}
	if (item.leftBarButtonItem == nil && item.rightBarButtonItem != nil) {
		item.leftBarButtonItem = [IKModernTheme barSpacerForItem:item.rightBarButtonItem];
	} else if (item.rightBarButtonItem == nil && item.leftBarButtonItem != nil) {
		item.rightBarButtonItem = [IKModernTheme barSpacerForItem:item.leftBarButtonItem];
	}
}

- (UIStatusBarStyle)preferredStatusBarStyle {
	return [IKModernTheme isDark] ? UIStatusBarStyleLightContent : UIStatusBarStyleDefault;
}

- (void)useFlatBackButton {
	self.navigationItem.hidesBackButton = YES;
	self.navigationItem.leftBarButtonItem = [IKModernTheme backButtonForTarget:self action:@selector(flatBackTapped:)];
}

- (void)flatBackTapped:(id)sender {
	[self.navigationController popViewControllerAnimated:YES];
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)toInterfaceOrientation {
	if ([IKEnvironment isIPad]) {
		return YES;
	}

	return toInterfaceOrientation == UIInterfaceOrientationPortrait;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	if ([IKEnvironment isIPad]) {
		return UIInterfaceOrientationMaskAll;
	}

	return UIInterfaceOrientationMaskPortrait;
}

@end
