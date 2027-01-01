#import "Core/IKLanguage.h"
#import "IKAboutController.h"
#import "IKDialog.h"
#import "Core/IKImageLoader.h"
#import "IKTheme.h"
#import "Core/IKDesign.h"
#import "Core/IKEnvironment.h"
#import "UI/Modern/IKModernTheme.h"
#import <QuartzCore/QuartzCore.h>
#include <dlfcn.h>

@implementation IKAboutController {
	UIScrollView *_scroll;
	UIImageView *_badge;
	UIButton *_icon;
	NSArray *_lines;
	NSArray *_links;
	NSUInteger _taps;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	BOOL modern = [IKDesign isModern];
	self.title = IKText(@"О приложении");
	if (modern) {
		[IKModernTheme setNavigationTitle:self.title forViewController:self];
		self.navigationItem.hidesBackButton = YES;
		self.navigationItem.leftBarButtonItem = [IKModernTheme backButtonForTarget:self action:@selector(goBack)];
		self.navigationItem.rightBarButtonItem = [IKModernTheme barSpacerForItem:self.navigationItem.leftBarButtonItem];
	}
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	_scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
	_scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	_scroll.backgroundColor = modern ? [IKModernTheme backgroundColor] : [IKTheme sectionHeaderBackgroundColor];
	[self.view addSubview:_scroll];

	UIColor *accent = modern ? [IKModernTheme accentColor] : [IKTheme accentColor];
	if ([IKDesign isExpressive]) {
		_badge = [[UIImageView alloc] initWithImage:[IKModernTheme tintedIconNamed:@"glyph-Cookie12Sided" color:[accent colorWithAlphaComponent:0.22]]];
		[_scroll addSubview:_badge];
	}
	_icon = [UIButton buttonWithType:UIButtonTypeCustom];
	[_icon setImage:[UIImage imageWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"Icon-60@3x" ofType:@"png"]] forState:UIControlStateNormal];
	_icon.adjustsImageWhenHighlighted = !modern;
	_icon.contentHorizontalAlignment = UIControlContentHorizontalAlignmentFill;
	_icon.contentVerticalAlignment = UIControlContentVerticalAlignmentFill;
	_icon.layer.cornerRadius = 24;
	_icon.clipsToBounds = YES;
	_icon.accessibilityLabel = @"iKlassika Extra";
	[_icon addTarget:self action:@selector(iconTapped) forControlEvents:UIControlEventTouchUpInside];
	[_scroll addSubview:_icon];

	NSMutableArray *lines = [NSMutableArray array];
	for (NSString *text in @[@"iKlassika Extra",
		[NSString stringWithFormat:@"v%@  ·  iOS %@  ·  %@", [IKEnvironment appVersion], [IKEnvironment iOSVersion], [IKEnvironment architecture]],
		IKText(@"Нативный неофициальный клиент iKlassika.")]) {
		UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
		label.text = text;
		label.backgroundColor = [UIColor clearColor];
		label.textAlignment = NSTextAlignmentCenter;
		label.textColor = modern ? [IKModernTheme textColor] : [IKTheme textColor];
		label.numberOfLines = 0;
		label.font = modern ? (lines.count ? [IKModernTheme regularFontOfSize:15] : [IKModernTheme boldFontOfSize:26]) :
			lines.count ? [UIFont systemFontOfSize:15] : [UIFont boldSystemFontOfSize:26];
		[_scroll addSubview:label];
		[lines addObject:label];
	}
	_lines = lines;
	NSMutableArray *links = [NSMutableArray array];
	for (NSString *title in @[@"iKlassika", @"sqmrak", @"nestorvashenko"]) {
		UIButton *button = [UIButton buttonWithType:modern ? UIButtonTypeCustom : UIButtonTypeRoundedRect];
		[button setTitle:title forState:UIControlStateNormal];
		button.tag = links.count;
		UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(12, 9, 36, 36)];
		avatar.contentMode = UIViewContentModeScaleAspectFit;
		avatar.layer.cornerRadius = button.tag ? 18 : 0;
		avatar.clipsToBounds = YES;
		[button addSubview:avatar];
		if (button.tag) {
			avatar.backgroundColor = [accent colorWithAlphaComponent:0.14];
			NSString *url = [NSString stringWithFormat:@"https://github.com/%@.png?size=128", title];
			__weak UIImageView *target = avatar;
			[[IKImageLoader sharedLoader] loadImageForURLString:url completion:^(UIImage *image) { target.image = image; }];
		} else {
			avatar.image = [IKModernTheme logoImageWithHeight:30];
		}
		button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
		button.contentEdgeInsets = UIEdgeInsetsMake(0, 60, 0, 14);
		if (modern) {
			button.titleLabel.font = [IKModernTheme mediumFontOfSize:16];
			button.backgroundColor = [IKModernTheme surfaceColor];
			[IKModernTheme attachPressFeedbackToControl:button scale:0.97];
			[button setTitleColor:[IKModernTheme textColor] forState:UIControlStateNormal];
			button.layer.cornerRadius = [IKDesign isExpressive] ? 24 : 10;
		}
		[button addTarget:self action:@selector(openLink:) forControlEvents:UIControlEventTouchUpInside];
		[_scroll addSubview:button];
		[links addObject:button];
	}
	_links = links;
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGFloat width = CGRectGetWidth(_scroll.bounds);
	CGFloat column = MIN(420, MAX(0, width - 32));
	CGFloat x = floor((width - column) / 2);
	CGFloat y = MAX(14, floor((CGRectGetHeight(_scroll.bounds) - 508) / 2));
	_badge.bounds = CGRectMake(0, 0, 168, 168);
	_badge.center = CGPointMake(width / 2, y + 84);
	_icon.bounds = CGRectMake(0, 0, 96, 96);
	_icon.center = CGPointMake(width / 2, y + 84);
	y += 174;
	for (UILabel *label in _lines) {
		CGFloat height = MAX(32, ceil([label sizeThatFits:CGSizeMake(column, 200)].height) + 4);
		label.frame = CGRectMake(x, y, column, height);
		y += height;
	}
	y += 16;
	for (UIButton *button in _links) {
		button.frame = CGRectMake(x, y, column, 54);
		y += 62;
	}
	_scroll.contentSize = CGSizeMake(width, y + 12);
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(resumeAnimation:) name:UIApplicationDidBecomeActiveNotification object:nil];
	[self animateIcon];
}

- (void)goBack {
	[self.navigationController popViewControllerAnimated:YES];
}

- (void)viewDidDisappear:(BOOL)animated {
	[super viewDidDisappear:animated];
	[_badge.layer removeAnimationForKey:@"turn"];
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)iconTapped {
	[self animateIcon];
	if (++_taps < 10) return;
	_taps = 0;
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	BOOL enabled = ![defaults boolForKey:@"IKDevModeEnabled"];
	[defaults setBool:enabled forKey:@"IKDevModeEnabled"];
	[IKDialog showTitle:IKText(@"Режим разработчика") message:enabled ? IKText(@"Включён") : IKText(@"Выключен") buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
}

- (void)resumeAnimation:(NSNotification *)note {
	[self animateIcon];
}

- (void)animateIcon {
	BOOL (*reduced)(void) = dlsym(RTLD_DEFAULT, "UIAccessibilityIsReduceMotionEnabled");
	if (reduced && reduced()) return;
	CAKeyframeAnimation *pulse = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
	pulse.values = @[@0.86, @1.09, @0.98, @1];
	pulse.duration = 0.42;
	[_icon.layer addAnimation:pulse forKey:@"pulse"];
	if (!_badge || [_badge.layer animationForKey:@"turn"]) return;
	CABasicAnimation *turn = [CABasicAnimation animationWithKeyPath:@"transform.rotation"];
	turn.fromValue = @0;
	turn.toValue = @(2 * M_PI);
	turn.duration = 24;
	turn.repeatCount = HUGE_VALF;
	[_badge.layer addAnimation:turn forKey:@"turn"];
}

- (void)openLink:(UIButton *)sender {
	NSURL *url = [NSURL URLWithString:sender.tag ? [NSString stringWithFormat:@"https://github.com/%@", sender.currentTitle] : @"https://iklassika.ru/"];
	if (![[UIApplication sharedApplication] openURL:url])
		[IKDialog showTitle:IKText(@"Не удалось открыть ссылку") message:url.absoluteString buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
	return [IKEnvironment isIPad] || orientation == UIInterfaceOrientationPortrait;
}
@end
