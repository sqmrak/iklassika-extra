#import "Core/IKLanguage.h"
#import "IKModernTheme.h"

#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>

#import "Backend/IKMaterialPalette.h"
#import "Core/IKAccent.h"
#import "Core/IKDesign.h"
#import "Core/IKEnvironment.h"
#import "Core/IKResourceImage.h"

static CGFloat const IKModernColumnMaxWidth = 640.0f;

/* the control retains its press target through an associated object */
@interface IKModernPressFeedback : NSObject

@property (nonatomic, weak) UIControl *control;
@property (nonatomic, assign) CGFloat scale;

@end

@implementation IKModernPressFeedback

- (void)pressed:(id)sender {
	[UIView animateWithDuration:0.12
						  delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
					 animations:^{
		self.control.transform = CGAffineTransformMakeScale(self.scale, self.scale);
	}
					 completion:nil];
}

- (void)released:(id)sender {
	[UIView animateWithDuration:0.28
						  delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionCurveEaseOut
					 animations:^{
		self.control.transform = CGAffineTransformIdentity;
	}
					 completion:nil];
}

@end

static char IKModernPressFeedbackKey;

/* the palette is rebuilt only when the selected accent or light and dark mode changes */
static UIColor *IKModernRole(NSString *name) {
	static UIColor *seed;
	static BOOL dark;
	static NSDictionary *colors;
	float red, green, blue;
	[IKAccent getRed:&red green:&green blue:&blue];
	UIColor *current = [UIColor colorWithRed:red green:green blue:blue alpha:1.0f];
	BOOL currentDark = [IKDesign isDark];
	if (!colors || ![seed isEqual:current] || dark != currentDark) {
		NSArray *roles = currentDark ? [IKMaterialPalette darkRolesForAccentColor:current]
									 : [IKMaterialPalette lightRolesForAccentColor:current];
		NSMutableDictionary *updated = [NSMutableDictionary dictionaryWithCapacity:roles.count];
		for (NSDictionary *role in roles) {
			[updated setObject:[role objectForKey:@"color"] forKey:[role objectForKey:@"name"]];
		}
		colors = [updated copy];
		seed = current;
		dark = currentDark;
	}
	UIColor *color = [colors objectForKey:name];
	if (!currentDark) return color;
	BOOL container = [name isEqual:@"Surface Variant"] || [name isEqual:@"Secondary Container"];
	if (!container && ![name isEqual:@"Background"]) return color;
	if ([IKDesign themeMode] == IKThemeModeBlack)
		return container ? [UIColor colorWithWhite:0.06f alpha:1.0f] : [UIColor blackColor];
	// the generated dark surfaces look washed out, darken them and keep the accent tint
	CGFloat r = 0, g = 0, b = 0, a = 0;
	[color getRed:&r green:&g blue:&b alpha:&a];
	CGFloat keep = container ? 0.55f : 0.6f;
	return [UIColor colorWithRed:r * keep green:g * keep blue:b * keep alpha:a];
}

@implementation IKModernTheme

+ (UIColor *)navigationBarSurface { return IKModernRole(@"Surface Container"); }
+ (UIColor *)navigationIndicator { return IKModernRole(@"Secondary Container"); }
+ (UIColor *)navigationSelectedIcon { return IKModernRole(@"On Secondary Container"); }
+ (UIColor *)navigationSelectedLabel { return IKModernRole(@"Secondary"); }
+ (UIColor *)backgroundColor { return IKModernRole(@"Background"); }
+ (UIColor *)surfaceColor { return IKModernRole([IKDesign isExpressive] ? @"Secondary Container" : @"Surface Variant"); }
// in the dark themes the page stays the darkest layer and the rows sit above it
+ (UIColor *)groupedPageColor { return [IKDesign isDark] ? [self backgroundColor] : [self surfaceColor]; }
+ (UIColor *)groupedRowColor { return [IKDesign isDark] ? [self surfaceColor] : [self backgroundColor]; }
+ (UIColor *)textColor { return IKModernRole(@"On Surface"); }
+ (UIColor *)secondaryTextColor { return IKModernRole(@"On Surface Variant"); }
+ (UIColor *)tertiaryTextColor { return IKModernRole(@"Outline"); }
+ (UIColor *)accentColor { return IKModernRole(@"Primary"); }
+ (UIColor *)onAccentColor { return IKModernRole(@"On Primary"); }
+ (UIColor *)separatorColor { return IKModernRole(@"Outline Variant"); }
+ (UIColor *)errorColor { return IKModernRole(@"Error"); }
+ (UIColor *)placeholderTileColor { return IKModernRole(@"Surface Variant"); }

+ (BOOL)isDark {
	return [IKDesign isDark];
}

+ (UIScrollViewIndicatorStyle)indicatorStyle {
	return [IKDesign isDark] ? UIScrollViewIndicatorStyleWhite : UIScrollViewIndicatorStyleDefault;
}

#pragma mark - Fonts

+ (UIFont *)regularFontOfSize:(CGFloat)size {
	return [UIFont fontWithName:@"Rubik-Regular" size:size] ?: [UIFont systemFontOfSize:size];
}

+ (UIFont *)mediumFontOfSize:(CGFloat)size {
	return [UIFont fontWithName:@"Rubik-Medium" size:size] ?: [UIFont boldSystemFontOfSize:size];
}

+ (UIFont *)boldFontOfSize:(CGFloat)size {
	return [UIFont fontWithName:@"Rubik-Bold" size:size] ?: [UIFont boldSystemFontOfSize:size];
}

+ (UIColor *)searchTextColor {
	return [self isDark] ? [UIColor whiteColor] : [UIColor colorWithRed:0.11 green:0.07 blue:0.14 alpha:1];
}

+ (UIBarButtonItem *)backButtonForTarget:(id)target action:(SEL)action {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.frame = CGRectMake(0, 0, 44, 44);
	button.adjustsImageWhenHighlighted = NO;
	button.accessibilityLabel = IKText(@"Назад");
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(36, 36), NO, 0);
	[[self surfaceColor] setFill];
	[[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 36, 36)] fill];
	UIBezierPath *path = [UIBezierPath bezierPath];
	[path moveToPoint:CGPointMake(19, 10)];
	[path addLineToPoint:CGPointMake(11, 18)];
	[path addLineToPoint:CGPointMake(19, 26)];
	if ([IKDesign isExpressive]) {
		[path moveToPoint:CGPointMake(11, 18)];
		[path addLineToPoint:CGPointMake(26, 18)];
	}
	path.lineWidth = 2.3;
	path.lineCapStyle = kCGLineCapRound;
	path.lineJoinStyle = kCGLineJoinRound;
	[[self searchTextColor] setStroke];
	[path stroke];
	[button setImage:UIGraphicsGetImageFromCurrentImageContext() forState:UIControlStateNormal];
	UIGraphicsEndImageContext();
	[button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
	return [[UIBarButtonItem alloc] initWithCustomView:button];
}

+ (CGFloat)margin {
	return 16.0f;
}

+ (CGFloat)cardRadius {
	return [IKDesign isExpressive] ? 22.0f : 10.0f;
}

+ (CGFloat)hairline {
	CGFloat scale = [[UIScreen mainScreen] scale];
	return scale > 1.0f ? 1.0f / scale : 1.0f;
}

+ (CGFloat)columnWidthForContainerWidth:(CGFloat)width {
	/* on ipad a fixed 640 pt column wastes most of the landscape width */
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return MAX(0.0f, width - 2.0f * [self margin]);
	}

	return MIN(width, IKModernColumnMaxWidth);
}

+ (CGFloat)columnOriginForContainerWidth:(CGFloat)width {
	return floorf((width - [self columnWidthForContainerWidth:width]) / 2.0f);
}

#pragma mark - Images

+ (UIImage *)roundedIcon:(UIImage *)image side:(CGFloat)side {
	if (image == nil || side <= 0.0f) {
		return nil;
	}

	CGRect rect = CGRectMake(0.0f, 0.0f, side, side);
	CGFloat radius = side * 0.225f;
	UIGraphicsBeginImageContextWithOptions(rect.size, NO, 0.0f);
	[[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius] addClip];
	[image drawInRect:rect];

	CGFloat line = [self hairline];
	CGRect inset = CGRectInset(rect, line / 2.0f, line / 2.0f);
	UIBezierPath *border = [UIBezierPath bezierPathWithRoundedRect:inset
													  cornerRadius:radius - line / 2.0f];
	border.lineWidth = line;
	[[UIColor colorWithWhite:([IKDesign isDark] ? 1.0f : 0.0f) alpha:([IKDesign isDark] ? 0.14f : 0.1f)] setStroke];
	[border stroke];

	UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return result;
}

+ (UIImage *)placeholderIconWithSide:(CGFloat)side {
	/* one flat tile per side, the lists ask for the same size on every row */
	static NSMutableDictionary *cache = nil;
	if (cache == nil) {
		cache = [[NSMutableDictionary alloc] init];
	}

	NSNumber *key = [NSNumber numberWithFloat:(float)side * ([IKDesign isDark] ? -1.0f : 1.0f)];
	UIImage *cached = [cache objectForKey:key];
	if (cached != nil) {
		return cached;
	}

	CGRect rect = CGRectMake(0.0f, 0.0f, side, side);
	UIGraphicsBeginImageContextWithOptions(rect.size, NO, 0.0f);
	[[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:side * 0.225f] addClip];
	[[self placeholderTileColor] setFill];
	UIRectFill(rect);
	UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();

	if (result != nil) {
		[cache setObject:result forKey:key];
	}
	return result;
}

+ (UIImage *)tintedIconNamed:(NSString *)name color:(UIColor *)color {
	UIImage *mask = [IKResourceImage iconNamed:name];
	if (mask == nil) {
		return nil;
	}

	CGRect rect = CGRectMake(0.0f, 0.0f, mask.size.width, mask.size.height);
	UIGraphicsBeginImageContextWithOptions(rect.size, NO, mask.scale);
	[color setFill];
	UIRectFill(rect);
	[mask drawInRect:rect blendMode:kCGBlendModeDestinationIn alpha:1.0f];
	UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return result;
}

+ (UIImage *)solidImageWithColor:(UIColor *)color {
	CGRect rect = CGRectMake(0.0f, 0.0f, 1.0f, 1.0f);
	UIGraphicsBeginImageContextWithOptions(rect.size, NO, 0.0f);
	[color setFill];
	UIRectFill(rect);
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return [image stretchableImageWithLeftCapWidth:0 topCapHeight:0];
}

#pragma mark - Navigation

+ (void)styleNavigationBar:(UINavigationBar *)navigationBar {
	if (navigationBar == nil) {
		return;
	}

	/* ios 5 and 6 draw buttons from the bar tint, a flat white image removes that gradient */
	[navigationBar setBackgroundImage:[self solidImageWithColor:[self backgroundColor]]
						forBarMetrics:UIBarMetricsDefault];
	/* the black bar style makes the status bar text light on ios 5 to 7, the bar image above covers the style's own look */
	navigationBar.barStyle = [IKDesign isDark] ? UIBarStyleBlack : UIBarStyleDefault;
	if ([navigationBar respondsToSelector:@selector(setShadowImage:)]) {
		[navigationBar setShadowImage:[self solidImageWithColor:[self separatorColor]]];
	}
	/* a translucent bar on ios 7 and later lets the content run under it, the screens lay out below it */
	if ([navigationBar respondsToSelector:@selector(setTranslucent:)]) {
		navigationBar.translucent = NO;
	}
}

+ (void)setNavigationTitle:(NSString *)title forViewController:(UIViewController *)viewController {
	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 196.0f, 44.0f)];
	label.backgroundColor = [UIColor clearColor];
	label.font = [IKDesign isExpressive] ? [self boldFontOfSize:19] : [self mediumFontOfSize:17];
	label.adjustsFontSizeToFitWidth = YES;
	label.textColor = [self textColor];
	label.textAlignment = NSTextAlignmentCenter;
	label.lineBreakMode = NSLineBreakByTruncatingTail;
	label.text = title;
	viewController.navigationItem.titleView = label;
	viewController.navigationItem.title = title;
}

+ (UIImage *)logoImageWithHeight:(CGFloat)height {
	/* the outline of icons/iklassika.svg, a 64 by 64 box */
	static const CGFloat points[][2] = {
		{26.18f, 51.43f}, {38.68f, 64.06f}, {64.0f, 64.06f}, {64.0f, 51.05f}, {45.12f, 31.96f}, {64.0f, 12.88f},
		{64.0f, 0.06f}, {38.48f, 0.06f}, {26.18f, 12.49f}, {26.18f, 0.06f}, {0.0f, 0.06f}, {0.0f, 25.24f},
		{6.65f, 31.97f}, {0.0f, 38.69f}, {0.0f, 64.0f}, {26.18f, 64.0f}
	};
	CGFloat scale = height / 64.0f;

	UIGraphicsBeginImageContextWithOptions(CGSizeMake(height, height), NO, 0.0f);
	UIBezierPath *path = [UIBezierPath bezierPath];
	for (NSUInteger index = 0; index < sizeof(points) / sizeof(points[0]); index++) {
		CGPoint point = CGPointMake(points[index][0] * scale, points[index][1] * scale);
		if (index == 0) {
			[path moveToPoint:point];
		} else {
			[path addLineToPoint:point];
		}
	}
	[path closePath];
	[[self accentColor] setFill];
	[path fill];
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

+ (UIImage *)menuImage {
	/* the path of the site's menu icon: three bars 18 wide and 2 high in a 24 box */
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(24.0f, 24.0f), NO, 0.0f);
	[[self textColor] setFill];
	UIRectFill(CGRectMake(3.0f, 4.0f, 18.0f, 2.0f));
	UIRectFill(CGRectMake(3.0f, 11.0f, 18.0f, 2.0f));
	UIRectFill(CGRectMake(3.0f, 18.0f, 18.0f, 2.0f));
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

+ (UIControl *)searchFieldControlWithTarget:(id)target action:(SEL)action {
	/* a flat field that looks like the site's search input, a tap opens the search tab where the typing happens */
	UIControl *field = [[UIControl alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 200.0f, 36.0f)];
	field.autoresizingMask = UIViewAutoresizingNone;
	field.backgroundColor = [self placeholderTileColor];
	field.layer.cornerRadius = [IKDesign isExpressive] ? 20.0f : 12.0f;

	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(20.0f, 0.0f, 160.0f, 36.0f)];
	label.backgroundColor = [UIColor clearColor];
	label.font = [self regularFontOfSize:16.0f];
	label.textColor = [self searchTextColor];
	label.text = IKText(@"Поиск");
	label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	label.userInteractionEnabled = NO;
	[field addSubview:label];

	if (target != nil && action != NULL) {
		[field addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
	}
	[self attachPressFeedbackToControl:field scale:0.97f];
	return field;
}

+ (CGFloat)barButtonWidth {
	return 84.0f;
}

+ (UIBarButtonItem *)barSpacerForItem:(UIBarButtonItem *)item {
	CGFloat width = CGRectGetWidth(item.customView.bounds);
	UIView *spacer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width > 0 ? width : [self barButtonWidth], 44)];
	spacer.userInteractionEnabled = NO;
	return [[UIBarButtonItem alloc] initWithCustomView:spacer];
}

+ (UIBarButtonItem *)barButtonWithTitle:(NSString *)title
								 target:(id)target
								 action:(SEL)action
							  alignment:(UIControlContentHorizontalAlignment)alignment {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.titleLabel.font = [self regularFontOfSize:16.0f];
	button.contentHorizontalAlignment = alignment;
	/* ios 5 and 6 put a custom bar item right at the bar edge, ios 7 and later already leave a margin, so the text gets the missing space */
	CGFloat inset = [IKEnvironment isAtLeastIOS7] ? 0.0f : 10.0f;
	button.contentEdgeInsets = alignment == UIControlContentHorizontalAlignmentLeft
		? UIEdgeInsetsMake(0.0f, inset, 0.0f, 0.0f) : UIEdgeInsetsMake(0.0f, 0.0f, 0.0f, inset);
	[button setTitle:title forState:UIControlStateNormal];
	[button setTitleColor:[self accentColor] forState:UIControlStateNormal];
	[button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];

	/* every flat button has the same width, so the title view between a left and a right one stays at the middle of the bar */
	button.frame = CGRectMake(0.0f, 0.0f, [self barButtonWidth], 44.0f);
	return [[UIBarButtonItem alloc] initWithCustomView:button];
}

+ (UIBarButtonItem *)flatBarButtonWithTitle:(NSString *)title
									 target:(id)target
									 action:(SEL)action {
	return [self barButtonWithTitle:title target:target action:action
						  alignment:UIControlContentHorizontalAlignmentRight];
}

+ (UIBarButtonItem *)flatLeftBarButtonWithTitle:(NSString *)title
										 target:(id)target
										 action:(SEL)action {
	return [self barButtonWithTitle:title target:target action:action
						  alignment:UIControlContentHorizontalAlignmentLeft];
}

+ (void)setImage:(UIImage *)image onImageView:(UIImageView *)imageView animated:(BOOL)animated {
	if (animated && imageView.image != nil && image != nil) {
		CATransition *fade = [CATransition animation];
		fade.type = kCATransitionFade;
		fade.duration = 0.22;
		fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
		[imageView.layer addAnimation:fade forKey:@"ikFade"];
	}

	imageView.image = image;
}

+ (void)animateAppearanceOfView:(UIView *)view delay:(NSTimeInterval)delay offset:(CGFloat)offset {
	CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
	fade.fromValue = [NSNumber numberWithFloat:0.0f];
	fade.toValue = [NSNumber numberWithFloat:1.0f];

	CABasicAnimation *rise = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
	rise.fromValue = [NSNumber numberWithFloat:(float)offset];
	rise.toValue = [NSNumber numberWithFloat:0.0f];

	CAAnimationGroup *group = [CAAnimationGroup animation];
	group.animations = [NSArray arrayWithObjects:fade, rise, nil];
	group.duration = 0.38;
	group.beginTime = CACurrentMediaTime() + delay;
	/* backwards fill keeps the start state during the delay, so the view does not flash in place first */
	group.fillMode = kCAFillModeBackwards;
	group.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
	[view.layer addAnimation:group forKey:@"ikAppear"];
}

+ (void)popInView:(UIView *)view delay:(NSTimeInterval)delay {
	CAKeyframeAnimation *pop = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
	pop.values = [NSArray arrayWithObjects:[NSNumber numberWithFloat:0.7f], [NSNumber numberWithFloat:1.06f],
				  [NSNumber numberWithFloat:1.0f], nil];
	pop.keyTimes = [NSArray arrayWithObjects:[NSNumber numberWithFloat:0.0f], [NSNumber numberWithFloat:0.65f],
					[NSNumber numberWithFloat:1.0f], nil];

	CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
	fade.fromValue = [NSNumber numberWithFloat:0.0f];
	fade.toValue = [NSNumber numberWithFloat:1.0f];

	CAAnimationGroup *group = [CAAnimationGroup animation];
	group.animations = [NSArray arrayWithObjects:pop, fade, nil];
	group.duration = 0.45;
	group.beginTime = CACurrentMediaTime() + delay;
	group.fillMode = kCAFillModeBackwards;
	group.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
	[view.layer addAnimation:group forKey:@"ikPop"];
}

+ (void)attachPressFeedbackToControl:(UIControl *)control scale:(CGFloat)scale {
	IKModernPressFeedback *feedback = [[IKModernPressFeedback alloc] init];
	feedback.control = control;
	feedback.scale = scale;
	objc_setAssociatedObject(control, &IKModernPressFeedbackKey, feedback, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

	[control addTarget:feedback action:@selector(pressed:)
	  forControlEvents:UIControlEventTouchDown | UIControlEventTouchDragEnter];
	[control addTarget:feedback action:@selector(released:)
	  forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside |
					   UIControlEventTouchCancel | UIControlEventTouchDragExit];
}

+ (UIButton *)accentButtonWithTitle:(NSString *)title {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.titleLabel.font = [self mediumFontOfSize:15.0f];
	[button setTitle:title forState:UIControlStateNormal];
	[button setTitleColor:[self onAccentColor] forState:UIControlStateNormal];
	[button setTitleColor:IKModernRole(@"On Primary Container") forState:UIControlStateDisabled];
	button.adjustsImageWhenHighlighted = NO;
	[button setBackgroundImage:[self solidImageWithColor:[self accentColor]]
					  forState:UIControlStateNormal];
	[button setBackgroundImage:[self solidImageWithColor:IKModernRole(@"Primary Container")]
					  forState:UIControlStateDisabled];
	button.layer.cornerRadius = [IKDesign isExpressive] ? 20 : [self cardRadius];
	button.clipsToBounds = YES;
	[self attachPressFeedbackToControl:button scale:0.97f];
	return button;
}

@end
