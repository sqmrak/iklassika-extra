#import "Core/IKDesign.h"
#import "IKTheme.h"
#import "Core/IKLanguage.h"
#import <QuartzCore/QuartzCore.h>

#import "Core/IKCustomization.h"
#import "Core/IKEnvironment.h"
#import "Core/IKResourceImage.h"

// exteria classic draws the highlight only on the upper half of the bar
static UIImage *IKClassicBar(UIColor *base) {
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(2, 44), YES, 0);
	[base setFill];
	UIRectFill(CGRectMake(0, 0, 2, 44));
	CGContextRef context = UIGraphicsGetCurrentContext();
	CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
	CGFloat stops[] = {0, 0.49, 0.5, 1};
	CGFloat colors[] = {1, 1, 1, 0.42, 1, 1, 1, 0.19, 0, 0, 0, 0.06, 0, 0, 0, 0.22};
	CGGradientRef gradient = CGGradientCreateWithColorComponents(space, colors, stops, 4);
	CGContextDrawLinearGradient(context, gradient, CGPointZero, CGPointMake(0, 44), 0);
	CGGradientRelease(gradient);
	CGColorSpaceRelease(space);
	[[UIColor colorWithWhite:1 alpha:0.4] setFill];
	UIRectFillUsingBlendMode(CGRectMake(0, 0, 2, 1), kCGBlendModeNormal);
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

static UIColor *IKGlossColor(unsigned rgb) {
	return [UIColor colorWithRed:(rgb >> 16) / 255.0 green:((rgb >> 8) & 255) / 255.0
		blue:(rgb & 255) / 255.0 alpha:1];
}

static UIImage *IKGlossKey(BOOL dark) {
	CGRect bounds = CGRectMake(0, 0, 24, 44);
	UIGraphicsBeginImageContextWithOptions(bounds.size, NO, 0);
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context) {
		UIGraphicsEndImageContext();
		return nil;
	}
	// keep a 44 point touch target around the smaller glass key
	CGRect face = CGRectInset(bounds, 1, 6);
	UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:face cornerRadius:7];
	CGContextSaveGState(context);
	CGContextSetShadowWithColor(context, CGSizeMake(0, 1), 1, [UIColor colorWithWhite:0 alpha:0.28].CGColor);
	[IKGlossColor(dark ? 0x515966 : 0xf4f6f9) setFill];
	[path fill];
	CGContextRestoreGState(context);
	const unsigned lightStops[] = {0xffffff, 0xf4f6f9, 0xd3dae3, 0xe1e6ed};
	const unsigned darkStops[] = {0x747e8c, 0x515966, 0x363d47, 0x454c56};
	CGFloat locations[] = {0, 0.49, 0.51, 1};
	NSMutableArray *colors = [NSMutableArray arrayWithCapacity:4];
	for (int i = 0; i < 4; i++)
		[colors addObject:(id)IKGlossColor(dark ? darkStops[i] : lightStops[i]).CGColor];
	CGGradientRef gradient = CGGradientCreateWithColors(NULL, (__bridge CFArrayRef)colors, locations);
	if (gradient) {
		CGContextSaveGState(context);
		[path addClip];
		CGContextDrawLinearGradient(context, gradient, face.origin, CGPointMake(1, CGRectGetMaxY(face)), 0);
		CGContextRestoreGState(context);
		CGGradientRelease(gradient);
	}
	[IKGlossColor(dark ? 0x101317 : 0x8693a2) setStroke];
	path.lineWidth = 1;
	[path stroke];
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return [image stretchableImageWithLeftCapWidth:11 topCapHeight:21];
}

@implementation IKTheme

+ (UIBarButtonItem *)doneItemForTarget:(id)target action:(SEL)action {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.frame = CGRectMake(0, 0, 76, 30);
	UIColor *base = [IKCustomization isEnabled] ? [IKCustomization barButtonTintColor] : [self accentColor];
	[button setBackgroundImage:IKClassicBar(base) forState:UIControlStateNormal];
	[button setTitle:IKText(@"Готово") forState:UIControlStateNormal];
	[button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
	[button setTitleShadowColor:[UIColor colorWithWhite:0 alpha:0.65] forState:UIControlStateNormal];
	button.titleLabel.font = [UIFont boldSystemFontOfSize:13];
	button.titleLabel.shadowOffset = CGSizeMake(0, -1);
	button.layer.cornerRadius = 6;
	button.layer.borderColor = [UIColor colorWithWhite:0 alpha:0.4].CGColor;
	button.layer.borderWidth = 1;
	button.clipsToBounds = YES;
	[button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
	return [[UIBarButtonItem alloc] initWithCustomView:button];
}

+ (void)styleGlossyButton:(UIButton *)button {
	BOOL dark = [IKDesign isDark];
	[button setBackgroundImage:IKGlossKey(dark) forState:UIControlStateNormal];
	[button setTitleColor:dark ? [UIColor whiteColor] : IKGlossColor(0x33445a) forState:UIControlStateNormal];
	[button setTitleShadowColor:dark ? [UIColor blackColor] : [UIColor whiteColor] forState:UIControlStateNormal];
	button.titleLabel.shadowOffset = CGSizeMake(0, dark ? -1 : 1);
	button.titleLabel.font = [UIFont boldSystemFontOfSize:13];
}

+ (UIColor *)backgroundColor {
	return [IKDesign isDark] ? [UIColor colorWithWhite:0.085 alpha:1] : [UIColor whiteColor];
}

+ (UIColor *)textColor {
	return [IKDesign isDark] ? [UIColor whiteColor] : [UIColor blackColor];
}

+ (void)styleTableBackground:(UITableView *)table {
	if (![IKDesign isDark]) return;
	table.backgroundView = nil;
	table.backgroundColor = [self backgroundColor];
	table.separatorColor = [self separatorColor];
	table.indicatorStyle = UIScrollViewIndicatorStyleWhite;
}

+ (void)styleCell:(UITableViewCell *)cell {
	if (![IKDesign isDark]) return;
	cell.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1];
	cell.textLabel.textColor = [self textColor];
	cell.detailTextLabel.textColor = [self secondaryTextColor];
	cell.textLabel.backgroundColor = [UIColor clearColor];
	cell.detailTextLabel.backgroundColor = [UIColor clearColor];
}

+ (UIColor *)accentColor {
	if ([IKCustomization isEnabled]) return [IKCustomization accentColor];
	return [UIColor colorWithRed:0.47f green:0.23f blue:0.61f alpha:1.0f];
}

+ (UIColor *)secondaryTextColor {
	return [IKDesign isDark] ? [UIColor colorWithWhite:0.78 alpha:1] : [UIColor grayColor];
}

+ (UIColor *)separatorColor {
	return [IKDesign isDark] ? [UIColor colorWithWhite:0.28 alpha:1] : [UIColor lightGrayColor];
}

+ (UIColor *)sectionHeaderBackgroundColor {
	return [IKDesign isDark] ? [UIColor colorWithWhite:0.11 alpha:1] : [UIColor groupTableViewBackgroundColor];
}

+ (UIFont *)navigationTitleFont {
	return [UIFont boldSystemFontOfSize:[IKEnvironment isIPad] ? 21.0f : 19.0f];
}

+ (UIFont *)cellTitleFont {
	return [UIFont systemFontOfSize:[IKEnvironment isIPad] ? 16.0f : 15.0f];
}

+ (UIFont *)sectionHeaderFont {
	return [UIFont boldSystemFontOfSize:[IKEnvironment isIPad] ? 14.0f : 13.0f];
}

+ (CGFloat)cellHeight {
	return 44.0f;
}

+ (CGFloat)iconSize {
	return 44.0f;
}

+ (CGFloat)sectionHeaderHeight {
	return [IKEnvironment isIPad] ? 32.0f : 28.0f;
}

+ (CGFloat)screenMargin {
	return [IKEnvironment isIPad] ? 24.0f : 16.0f;
}

+ (CGFloat)detailIconSize {
	return [IKEnvironment isIPad] ? 124.0f : 96.0f;
}

+ (CGFloat)cornerRadiusForIconSize:(CGFloat)size {
	return MAX(6.0f, size * 0.12f);
}

+ (void)styleNavigationBar:(UINavigationBar *)navigationBar {
	if (navigationBar == nil) {
		return;
	}

	UIColor *base = [IKCustomization isEnabled] ? [IKCustomization barAccentColor] : [self accentColor];
	if ([IKDesign isDark]) {
		CGFloat r, g, b, alpha;
		if ([base getRed:&r green:&g blue:&b alpha:&alpha])
			base = [UIColor colorWithRed:r * 0.48 green:g * 0.48 blue:b * 0.48 alpha:1];
	}
	navigationBar.barStyle = UIBarStyleBlack;
	navigationBar.translucent = NO;
	navigationBar.tintColor = [IKEnvironment isAtLeastIOS7] ? [UIColor whiteColor] : base;
	[navigationBar setBackgroundImage:IKClassicBar(base) forBarMetrics:UIBarMetricsDefault];
}

+ (void)setNavigationTitle:(NSString *)title
		 forViewController:(UIViewController *)viewController {
	viewController.navigationItem.title = title;
}

+ (void)styleTableView:(UITableView *)tableView {
	[self styleTableBackground:tableView];
	tableView.rowHeight = [self cellHeight];
}

+ (UIBarButtonItem *)barButtonItemWithTitle:(NSString *)title
								  iconName:(NSString *)iconName
									target:(id)target
									action:(SEL)action {
	UIImage *image = [IKResourceImage iconNamed:iconName];
	if (image != nil) {
		return [[UIBarButtonItem alloc] initWithImage:image
												style:UIBarButtonItemStyleBordered
											   target:target
											   action:action];
	}

	return [[UIBarButtonItem alloc] initWithTitle:title
											style:UIBarButtonItemStyleBordered
										   target:target
										   action:action];
}

+ (CGSize)sizeOfText:(NSString *)text
				 font:(UIFont *)font
				 size:(CGSize)size
			lineBreak:(NSLineBreakMode)lineBreakMode {
	if (text.length == 0) {
		return CGSizeZero;
	}

	return [text sizeWithFont:font
			constrainedToSize:size
				lineBreakMode:lineBreakMode];
}

@end
