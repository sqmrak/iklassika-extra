#import "Core/IKLanguage.h"
#import "IKRootTabBarController.h"

#import "Core/IKResourceImage.h"
#import "UI/Common/IKTheme.h"
#import "UI/Screens/Catalog/IKCatalogViewController.h"
#import "UI/Screens/Home/IKHomeViewController.h"
#import "UI/Screens/Search/IKSearchViewController.h"

@implementation IKRootTabBarController

- (id)init {
	self = [super init];
	if (self) {
		[self buildTabs];
	}

	return self;
}

- (void)buildTabs {
	IKHomeViewController *home = [[IKHomeViewController alloc] init];
	UINavigationController *homeNavigation = [self navigationControllerWithRoot:home
																		title:IKText(@"Главная")
																	iconName:@"home"
																	systemItem:UITabBarSystemItemFeatured
																			tag:0];
	IKCatalogViewController *games = [[IKCatalogViewController alloc] initWithKind:IKCatalogKindGames];
	UINavigationController *gamesNavigation = [self navigationControllerWithRoot:games
																		   title:IKText(@"Игры")
																		iconName:@"games"
																	  systemItem:UITabBarSystemItemTopRated
																			tag:1];

	IKCatalogViewController *apps = [[IKCatalogViewController alloc] initWithKind:IKCatalogKindApps];
	UINavigationController *appsNavigation = [self navigationControllerWithRoot:apps
																		  title:IKText(@"Программы")
																	   iconName:@"apps"
																	 systemItem:UITabBarSystemItemBookmarks
																			tag:2];

	IKSearchViewController *search = [[IKSearchViewController alloc] init];
	UINavigationController *searchNavigation = [self navigationControllerWithRoot:search
																			title:IKText(@"Поиск")
																		 iconName:@"search"
																	   systemItem:UITabBarSystemItemSearch
																			  tag:3];

	self.viewControllers = [NSArray arrayWithObjects:homeNavigation,
													 gamesNavigation,
													 appsNavigation,
													 searchNavigation, nil];
}

- (UINavigationController *)navigationControllerWithRoot:(UIViewController *)root
												   title:(NSString *)title
												iconName:(NSString *)iconName
											  systemItem:(UITabBarSystemItem)systemItem
													 tag:(NSInteger)tag {
	UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:root];
	[IKTheme styleNavigationBar:navigation.navigationBar];

	UIImage *icon = [IKResourceImage iconNamed:iconName];
	UITabBarItem *item = nil;
	if (icon != nil) {
		item = [[UITabBarItem alloc] initWithTitle:title image:icon tag:tag];
	} else {
		item = [[UITabBarItem alloc] initWithTabBarSystemItem:systemItem tag:tag];
		item.title = title;
	}
	navigation.tabBarItem = item;

	return navigation;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	/* UITabBar has neither setter before ios 7 */
	BOOL hasModernTabBar = [self.tabBar respondsToSelector:@selector(setBarStyle:)];
	if (hasModernTabBar) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunguarded-availability"
		self.tabBar.barStyle = UIBarStyleBlack;
		self.tabBar.translucent = NO;
#pragma clang diagnostic pop
	}
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)toInterfaceOrientation {
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return YES;
	}

	return toInterfaceOrientation == UIInterfaceOrientationPortrait;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return UIInterfaceOrientationMaskAll;
	}

	return UIInterfaceOrientationMaskPortrait;
}

@end
