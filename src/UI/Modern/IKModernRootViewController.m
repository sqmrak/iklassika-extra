#import "Core/IKLanguage.h"
#import "Core/IKDesign.h"
#import "IKModernRootViewController.h"

#import "IKModernCatalogViewController.h"
#import "IKModernHomeViewController.h"
#import "IKModernNavigationController.h"
#import "IKModernSearchViewController.h"
#import "IKModernTabBar.h"
#import "IKModernTheme.h"

@interface IKModernRootViewController () <IKModernTabBarDelegate>

@property (nonatomic, copy) NSArray *navigationControllers;
@property (nonatomic, strong) IKModernTabBar *tabBar;
@property (nonatomic, strong) UIView *tabBarSeparator;
@property (nonatomic, strong) UIViewController *shownController;
@property (nonatomic, assign) NSUInteger selectedIndex;

@end

@implementation IKModernRootViewController

- (id)init {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_navigationControllers = [[NSArray alloc] initWithObjects:
			[self navigationControllerWithRoot:[[IKModernHomeViewController alloc] init]],
			[self navigationControllerWithRoot:[[IKModernCatalogViewController alloc]
												initWithKind:IKCatalogKindGames]],
			[self navigationControllerWithRoot:[[IKModernCatalogViewController alloc]
												initWithKind:IKCatalogKindApps]],
			[self navigationControllerWithRoot:[[IKModernSearchViewController alloc] init]],
			nil];

		[[NSNotificationCenter defaultCenter] addObserver:self
												 selector:@selector(openSearch:)
													 name:IKModernOpenSearchNotification
												   object:nil];
	}

	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)openSearch:(NSNotification *)notification {
	static NSUInteger const searchIndex = 3;
	[self showControllerAtIndex:searchIndex];

	UINavigationController *navigation = [self.navigationControllers objectAtIndex:searchIndex];
	UIViewController *root = [navigation.viewControllers objectAtIndex:0];
	if ([root isKindOfClass:[IKModernSearchViewController class]]) {
		[(IKModernSearchViewController *)root focusSearchField];
	}
}

- (UINavigationController *)navigationControllerWithRoot:(UIViewController *)root {
	UINavigationController *navigation = [[IKModernNavigationController alloc] initWithRootViewController:root];
	[IKModernTheme styleNavigationBar:navigation.navigationBar];
	return navigation;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	NSArray *items = [NSArray arrayWithObjects:
		[NSDictionary dictionaryWithObjectsAndKeys:IKText(@"Главная"), @"title", @"home", @"icon", nil],
		[NSDictionary dictionaryWithObjectsAndKeys:IKText(@"Игры"), @"title", @"games", @"icon", nil],
		[NSDictionary dictionaryWithObjectsAndKeys:IKText(@"Программы"), @"title", @"apps", @"icon", nil],
		[NSDictionary dictionaryWithObjectsAndKeys:IKText(@"Поиск"), @"title", @"search", @"icon", nil],
		nil];
	self.tabBar = [[IKModernTabBar alloc] initWithItems:items];
	self.tabBar.delegate = self;
	[self.view addSubview:self.tabBar];

	self.tabBarSeparator = [[UIView alloc] initWithFrame:CGRectZero];
	self.tabBarSeparator.hidden = [IKDesign isExpressive];
	self.tabBarSeparator.backgroundColor = [IKModernTheme separatorColor];
	[self.view addSubview:self.tabBarSeparator];

	[self showControllerAtIndex:0];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	CGFloat width = CGRectGetWidth(self.view.bounds);
	CGFloat height = CGRectGetHeight(self.view.bounds);
	CGFloat barHeight = [IKModernTabBar height];

	/* keep the tabs within reach on a wide ipad screen */
	CGFloat barWidth = width;
	if (![IKDesign isExpressive] && [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		BOOL landscape = width > height;
		barWidth = MIN(width, MAX(320, floorf(width * (landscape ? 0.4f : 0.6f))));
		self.tabBar.layer.cornerRadius = 14.0f;
		self.tabBar.clipsToBounds = YES;
	}
	self.tabBar.frame = CGRectMake((width - barWidth) / 2.0f,
								   height - barHeight, barWidth, barHeight);

	/* the separator extends past the inset tabs */
	self.tabBarSeparator.frame = CGRectMake(0.0f, height - barHeight, width,
											MAX(1.0f, [IKModernTheme hairline]));
	[self.view bringSubviewToFront:self.tabBarSeparator];
	self.shownController.view.frame = [self contentFrame];
}

- (CGRect)contentFrame {
	CGFloat width = CGRectGetWidth(self.view.bounds);
	CGFloat height = CGRectGetHeight(self.view.bounds);
	return CGRectMake(0.0f, 0.0f, width, height - [IKModernTabBar height]);
}

- (void)showControllerAtIndex:(NSUInteger)index {
	UIViewController *next = [self.navigationControllers objectAtIndex:index];
	self.selectedIndex = index;
	self.tabBar.selectedIndex = index;

	if (next == self.shownController) {
		/* a second tap on the shown section returns to its first screen */
		[(UINavigationController *)next popToRootViewControllerAnimated:YES];
		return;
	}

	UIViewController *previous = self.shownController;
	[previous willMoveToParentViewController:nil];

	[self addChildViewController:next];
	next.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	next.view.frame = [self contentFrame];
	next.view.alpha = previous != nil ? 0.0f : 1.0f;
	[self.view insertSubview:next.view belowSubview:self.tabBar];
	[next didMoveToParentViewController:self];
	self.shownController = next;

	if (previous == nil) {
		return;
	}

	/* the two sections cross-fade, the old one is removed once nobody asked for it again meanwhile */
	[UIView animateWithDuration:0.22
						  delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{
		next.view.alpha = 1.0f;
		previous.view.alpha = 0.0f;
	}
					 completion:^(BOOL finished) {
		if (previous != self.shownController) {
			[previous.view removeFromSuperview];
			[previous removeFromParentViewController];
			previous.view.alpha = 1.0f;
		}
	}];
}

#pragma mark - IKModernTabBarDelegate

- (void)tabBar:(IKModernTabBar *)tabBar didSelectIndex:(NSUInteger)index {
	[self showControllerAtIndex:index];
}

@end
