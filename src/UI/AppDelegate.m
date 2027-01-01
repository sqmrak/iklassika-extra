#import "UI/Common/IKTheme.h"
#import "UI/Screens/Settings/IKSettingsViewController.h"
#import "AppDelegate.h"
#import <QuartzCore/QuartzCore.h>
#include <dlfcn.h>

#import "Core/IKAccent.h"
#import "Core/IKCrashLog.h"
#import "Core/IKCustomization.h"
#import "Core/IKDesign.h"
#import "Core/IKEnvironment.h"
#import "Core/IKImageLoader.h"
#import "UI/IKScreenFactory.h"
#import "UI/Modern/IKModernTheme.h"

@interface AppDelegate ()

@property (nonatomic, assign) BOOL accentRebuildPending;

@end

@implementation AppDelegate

- (void)showLaunchAnimation {
	BOOL (*reduced)(void) = dlsym(RTLD_DEFAULT, "UIAccessibilityIsReduceMotionEnabled");
	if (reduced && reduced()) return;

	UIView *cover = [[UIView alloc] initWithFrame:self.window.bounds];
	cover.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	BOOL modern = [IKDesign isModern];
	UIColor *accent = modern ? [IKModernTheme accentColor] :
		([IKCustomization isEnabled] ? [IKCustomization barAccentColor] : [IKTheme accentColor]);
	// match the static Default images until UIKit can animate to the saved theme
	cover.backgroundColor = [UIColor colorWithRed:36.0/255 green:17.0/255 blue:47.0/255 alpha:1];
	cover.userInteractionEnabled = NO;
	CGPoint center = CGPointMake(CGRectGetMidX(cover.bounds), CGRectGetMidY(cover.bounds));
	UIViewAutoresizing pin = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
		UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	UIImageView *halo = [[UIImageView alloc] initWithImage:[IKModernTheme tintedIconNamed:@"glyph-Cookie12Sided"
		color:[accent colorWithAlphaComponent:0.23]]];
	halo.bounds = CGRectMake(0, 0, 166, 166);
	halo.center = center;
	halo.autoresizingMask = pin;
	halo.transform = CGAffineTransformMakeScale(0.5, 0.5);
	halo.alpha = 0;
	[cover addSubview:halo];

	UIImageView *mark = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"Icon-60@3x.png"]];
	mark.bounds = CGRectMake(0, 0, 96, 96);
	mark.center = center;
	mark.autoresizingMask = pin;
	mark.layer.shadowColor = accent.CGColor;
	mark.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:mark.bounds cornerRadius:22].CGPath;
	mark.layer.shadowOffset = CGSizeMake(0, 6);
	mark.layer.shadowRadius = 10;
	mark.layer.shadowOpacity = 0.18;
	[cover addSubview:mark];

	UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 260, 42)];
	title.center = CGPointMake(center.x, center.y + 110);
	title.autoresizingMask = pin;
	title.backgroundColor = [UIColor clearColor];
	title.text = [IKEnvironment appDisplayName];
	title.textAlignment = NSTextAlignmentCenter;
	title.font = modern ? [IKModernTheme boldFontOfSize:29] : [UIFont boldSystemFontOfSize:29];
	title.textColor = modern ? [IKModernTheme textColor] : [IKTheme textColor];
	title.alpha = 0;
	[cover addSubview:title];
	[self.window addSubview:cover];
	[UIView animateWithDuration:0.23 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
		cover.backgroundColor = self.window.backgroundColor;
		halo.alpha = 1;
		halo.transform = CGAffineTransformMakeRotation(M_PI / 6);
		title.alpha = 1;
		title.transform = CGAffineTransformMakeTranslation(0, -12);
		mark.transform = CGAffineTransformMakeScale(1.05, 1.05);
	} completion:^(BOOL finished) {
		[UIView animateWithDuration:0.15 animations:^{
			cover.alpha = 0;
			mark.transform = CGAffineTransformIdentity;
		} completion:^(BOOL done) {
			[cover removeFromSuperview];
		}];
	}];
}

- (BOOL)application:(UIApplication *)application
		didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	[IKCrashLog install];
	[IKCustomization migrateAccent];
	[IKCrashLog note:[NSString stringWithFormat:@"design %@ theme %@", [[IKDesign titles] objectAtIndex:[IKDesign style]],
					  [IKDesign isDark] ? @"dark" : @"light"]];

	/* the accent customization tints the classic bars only, the modern design has its own flat bars */
	if (![IKDesign isModern]) {
		[IKCustomization apply];
	}

	self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
	self.window.backgroundColor = [IKTheme backgroundColor];
	self.window.rootViewController = [IKScreenFactory rootViewController];
	[self.window makeKeyAndVisible];
	[self applyWindowAppearance];
	[IKCrashLog note:@"window visible"];
	[self showLaunchAnimation];

	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(designDidChange:)
												 name:IKDesignDidChangeNotification
											   object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(themeDidChange:)
												 name:IKThemeDidChangeNotification
											   object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(accentDidChange:)
												 name:IKAccentDidChangeNotification
											   object:nil];

	NSLog(@"[IKClient] %@ %@ · %@ · iOS major %ld",
		  [IKEnvironment appDisplayName],
		  [IKEnvironment appVersion],
		  [IKEnvironment architecture],
		  (long)[IKEnvironment iOSMajorVersion]);

	return YES;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)designDidChange:(NSNotification *)notification {
	[self rebuildWindowShowingAccent:NO];
}

- (void)themeDidChange:(NSNotification *)notification {
	[self rebuildWindowShowingAccent:NO];
}

/* the accent screen is the one in use when the accent changes, so the rebuilt window comes back to it */
- (void)accentDidChange:(NSNotification *)notification {
	if (![IKDesign isModern]) {
		[IKCustomization apply];
		return;
	}
	if (self.accentRebuildPending) {
		return;
	}
	self.accentRebuildPending = YES;
	/* dismissing the editor ends hex editing, which can post another accent change */
	dispatch_async(dispatch_get_main_queue(), ^{
		[self rebuildWindowShowingAccent:YES];
	});
}

- (UIView *)snapshotOfWindow {
	UIGraphicsBeginImageContextWithOptions(self.window.bounds.size, YES, 0.0f);
	[self.window.layer renderInContext:UIGraphicsGetCurrentContext()];
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();

	UIImageView *cover = [[UIImageView alloc] initWithImage:image];
	cover.frame = self.window.bounds;
	/* the cover takes the touches until it is gone, a tap during the fade would hit the half built screen */
	cover.userInteractionEnabled = YES;
	return cover;
}

/* the window shows through during rotation. ios 5 and 6 also leave the status bar style to the app */
- (void)applyWindowAppearance {
	self.window.backgroundColor = [IKDesign isModern] ? [IKModernTheme backgroundColor] : [IKTheme backgroundColor];

	if ([IKEnvironment isAtLeastIOS7]) {
		return;
	}

	BOOL light = [IKDesign isModern] && ![IKDesign isDark];
	[[UIApplication sharedApplication] setStatusBarStyle:light ? UIStatusBarStyleDefault : UIStatusBarStyleBlackOpaque
												animated:NO];
}

static UIScrollView *IKEditorScroll(UIViewController *page) {
	for (UIView *view in page.view.subviews)
		if ([view isKindOfClass:[UIScrollView class]]) return (UIScrollView *)view;
	return nil;
}

static UIBezierPath *IKRevealPath(CGRect bounds, CGPoint center, CGFloat radius) {
	UIBezierPath *path = [UIBezierPath bezierPathWithRect:bounds];
	[path appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(center.x - radius, center.y - radius, radius * 2, radius * 2)]];
	return path;
}

- (void)rebuildWindowShowingAccent:(BOOL)showingAccent {
	UIViewController *oldRoot = self.window.rootViewController;
	UINavigationController *nav = (id)oldRoot.presentedViewController;
	if (![nav isKindOfClass:[UINavigationController class]] ||
		!nav.viewControllers.count || ![[nav.viewControllers objectAtIndex:0] isKindOfClass:[IKSettingsViewController class]]) {
		self.accentRebuildPending = NO;
		return;
	}
	IKSettingsViewController *settings = [nav.viewControllers objectAtIndex:0];
	CGFloat offset = settings.scrollPosition;
	__block CGPoint origin = settings.transitionPoint;
	CGPoint editor = showingAccent ? IKEditorScroll(nav.topViewController).contentOffset : CGPointZero;
	UIView *cover = [self snapshotOfWindow];
	[self.window addSubview:cover];
	[oldRoot dismissViewControllerAnimated:NO completion:^{
		if (![IKDesign isModern]) [IKCustomization apply];
		UIViewController *root = [IKScreenFactory rootViewController];
		self.window.rootViewController = root;
		[self applyWindowAppearance];
		[IKScreenFactory presentSettingsFromViewController:root animated:NO showingAccent:showingAccent];
		UINavigationController *next = (id)root.presentedViewController;
		[next.view layoutIfNeeded];
		IKSettingsViewController *page = [next.viewControllers objectAtIndex:0];
		page.scrollPosition = offset;
		if (showingAccent) {
			[next.topViewController.view layoutIfNeeded];
			IKEditorScroll(next.topViewController).contentOffset = editor;
		}
		self.accentRebuildPending = NO;
		[self.window addSubview:cover];
		BOOL (*reduced)(void) = dlsym(RTLD_DEFAULT, "UIAccessibilityIsReduceMotionEnabled");
		if (reduced && reduced()) {
			[cover removeFromSuperview];
			return;
		}
		if (showingAccent || CGPointEqualToPoint(origin, CGPointZero))
			origin = CGPointMake(CGRectGetMidX(cover.bounds), CGRectGetMidY(cover.bounds));
		CGFloat dx = MAX(origin.x, cover.bounds.size.width - origin.x);
		CGFloat dy = MAX(origin.y, cover.bounds.size.height - origin.y);
		CAShapeLayer *mask = [CAShapeLayer layer];
		mask.frame = cover.bounds;
		mask.fillRule = kCAFillRuleEvenOdd;
		mask.path = IKRevealPath(cover.bounds, origin, hypot(dx, dy) + 2).CGPath;
		cover.layer.mask = mask;
		CABasicAnimation *open = [CABasicAnimation animationWithKeyPath:@"path"];
		open.fromValue = (__bridge id)IKRevealPath(cover.bounds, origin, 1).CGPath;
		open.toValue = (__bridge id)mask.path;
		open.duration = showingAccent ? 0.31 : ([IKDesign isExpressive] ? 0.58 : 0.46);
		open.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.05 :0.7 :0.1 :1];
		[CATransaction begin];
		[CATransaction setCompletionBlock:^{ [cover removeFromSuperview]; }];
		[mask addAnimation:open forKey:@"appearance"];
		[CATransaction commit];
	}];
}

- (UIInterfaceOrientationMask)application:(UIApplication *)application
supportedInterfaceOrientationsForWindow:(UIWindow *)window {
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return UIInterfaceOrientationMaskAll;
	}

	return UIInterfaceOrientationMaskPortrait;
}

- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application {
	[[IKImageLoader sharedLoader] clearCache];
}

@end
