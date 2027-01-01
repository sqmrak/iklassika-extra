#import "Core/IKLanguage.h"
#import "IKCustomization.h"

#import "IKAccent.h"
#import "ik_accent.h"
#import "UI/Common/IKTheme.h"

static NSString *const IKCustomizationEnabledKey = @"IKCustomizationEnabled";
static NSString *const IKCustomizationAccentIndexKey = @"IKCustomizationAccentIndex";
static NSString *const IKCustomizationBrightnessKey = @"IKCustomizationBrightness";
static NSString *const IKCustomizationAccentMigratedKey = @"IKCustomizationAccentMigrated";

static UIColor *IKCustomColor(CGFloat red, CGFloat green, CGFloat blue) {
	return [UIColor colorWithRed:red green:green blue:blue alpha:1.0f];
}

static UIColor *IKScaledColor(UIColor *color, CGFloat factor) {
	CGColorRef cgColor = color.CGColor;
	if (CGColorGetNumberOfComponents(cgColor) < 4) {
		return color;
	}

	const CGFloat *components = CGColorGetComponents(cgColor);
	return [UIColor colorWithRed:MIN(1.0f, components[0] * factor)
						   green:MIN(1.0f, components[1] * factor)
							blue:MIN(1.0f, components[2] * factor)
						   alpha:components[3]];
}

@implementation IKCustomization

+ (BOOL)isEnabled {
	return [[NSUserDefaults standardUserDefaults] boolForKey:IKCustomizationEnabledKey];
}

+ (void)setEnabled:(BOOL)enabled {
	[[NSUserDefaults standardUserDefaults] setBool:enabled forKey:IKCustomizationEnabledKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

+ (NSArray *)accentColors {
	return [NSArray arrayWithObjects:
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Красный"), @"name", IKCustomColor(1.0f, 0.16f, 0.16f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Оранжевый"), @"name", IKCustomColor(1.0f, 0.45f, 0.0f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Жёлтый"), @"name", IKCustomColor(1.0f, 0.86f, 0.0f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Зелёный"), @"name", IKCustomColor(0.10f, 0.86f, 0.22f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Голубой"), @"name", IKCustomColor(0.0f, 0.66f, 1.0f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Синий"), @"name", IKCustomColor(0.0f, 0.32f, 1.0f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Индиго"), @"name", IKCustomColor(0.32f, 0.10f, 0.94f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Фиолетовый"), @"name", IKCustomColor(0.68f, 0.10f, 0.96f), @"color", nil],
			[NSDictionary dictionaryWithObjectsAndKeys:
			 IKText(@"Розовый"), @"name", IKCustomColor(1.0f, 0.16f, 0.58f), @"color", nil],
			nil];
}

+ (void)migrateAccent {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	if ([defaults boolForKey:IKCustomizationAccentMigratedKey]) return;
	NSNumber *stored = [defaults objectForKey:IKCustomizationAccentIndexKey];
	if (![IKAccent isCustom] && (stored != nil || [self isEnabled])) {
		NSArray *colors = [self accentColors];
		NSUInteger index = MIN([stored unsignedIntegerValue], colors.count - 1);
		UIColor *color = [[colors objectAtIndex:index] objectForKey:@"color"];
		const CGFloat *rgb = CGColorGetComponents(color.CGColor);
		char hex[7];
		snprintf(hex, sizeof(hex), "%02X%02X%02X", (int)roundf(rgb[0] * 255),
				 (int)roundf(rgb[1] * 255), (int)roundf(rgb[2] * 255));
		float hue = 0, saturation = 0, brightness = 0;
		if (ik_accent_parse_hex(hex, 6, &hue, &saturation, &brightness)) {
			[IKAccent setHue:hue saturation:saturation brightness:brightness];
		}
	}
	[defaults setBool:YES forKey:IKCustomizationAccentMigratedKey];
	if (![defaults synchronize]) NSLog(@"[IKClient] accent migration was not saved");
}

+ (NSString *)accentName {
	float red, green, blue;
	[IKAccent getRed:&red green:&green blue:&blue];
	return [NSString stringWithFormat:@"#%02X%02X%02X", (int)roundf(red * 255),
			(int)roundf(green * 255), (int)roundf(blue * 255)];
}

+ (UIColor *)accentColor {
	float red, green, blue;
	[IKAccent getRed:&red green:&green blue:&blue];
	return IKCustomColor(red, green, blue);
}

+ (NSInteger)barBrightness {
	NSInteger value = [[NSUserDefaults standardUserDefaults] integerForKey:IKCustomizationBrightnessKey];
	if (value == 0) {
		return 50; // default for a fresh install
	}
	if (value < 25) {
		return 25;
	}
	if (value > 75) {
		return 75;
	}

	return ((value + 12) / 25) * 25;
}

+ (void)setBarBrightness:(NSInteger)percent {
	if (percent < 25) {
		percent = 25;
	} else if (percent > 75) {
		percent = 75;
	}
	percent = ((percent + 12) / 25) * 25;

	[[NSUserDefaults standardUserDefaults] setInteger:percent forKey:IKCustomizationBrightnessKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

+ (UIColor *)barAccentColor {
	return IKScaledColor([self accentColor], [self barBrightness] / 100.0f);
}

+ (UIColor *)selectedImageTintColor {
	UIColor *accent = [self accentColor];
	CGColorRef cgColor = accent.CGColor;
	size_t count = CGColorGetNumberOfComponents(cgColor);
	if (count >= 4) {
		const CGFloat *c = CGColorGetComponents(cgColor);
		CGFloat luminance = 0.2126f * c[0] + 0.7152f * c[1] + 0.0722f * c[2];
		CGFloat maximum = MAX(c[0], MAX(c[1], c[2]));
		CGFloat minimum = MIN(c[0], MIN(c[1], c[2]));
		BOOL neutral = (maximum - minimum) <= 0.06f;
		if (neutral && luminance < 0.2f) {
			/* only a dark neutral (grey) accent gets inverted: a coloured
			 * accent keeps its hue and is simply brightened below */
			return [UIColor colorWithRed:1.0f - c[0]
								   green:1.0f - c[1]
									blue:1.0f - c[2]
								   alpha:c[3]];
		}
	}

	return IKScaledColor(accent, 1.5f);
}

+ (UIColor *)barButtonTintColor {
	return IKScaledColor([self accentColor], 0.75f);
}

#pragma mark - Appearance

+ (void)applyToNavigationItems:(NSArray *)items {
	UIColor *color = [self isEnabled] ? [self barButtonTintColor] : nil;
	for (UINavigationItem *item in items) {
		item.leftBarButtonItem.tintColor = color;
		item.rightBarButtonItem.tintColor = color;
		item.backBarButtonItem.tintColor = color;
		for (UIBarButtonItem *button in item.leftBarButtonItems) {
			button.tintColor = color;
		}
		for (UIBarButtonItem *button in item.rightBarButtonItems) {
			button.tintColor = color;
		}
	}
}

+ (void)applyToNavigationBar:(UINavigationBar *)bar {
	[IKTheme styleNavigationBar:bar];
	/* UIAppearance misses buttons already on the navigation stack */
	[self applyToNavigationItems:bar.items];
}

+ (void)applyToTabBar:(UITabBar *)bar {
	if ([self isEnabled]) {
		[bar setTintColor:[self barAccentColor]];
		[bar setSelectedImageTintColor:[self selectedImageTintColor]];
	} else {
		[bar setTintColor:nil];
		[bar setSelectedImageTintColor:nil];
	}
}

+ (void)applyToView:(UIView *)view {
	BOOL enabled = [self isEnabled];
	UIColor *buttonColor = [self barAccentColor];

	if ([view isKindOfClass:[UIButton class]]) {
		[(UIButton *)view setTintColor:enabled ? buttonColor : nil];
	}
	if (!enabled && [view isKindOfClass:[UITableViewCell class]]) {
		((UITableViewCell *)view).selectedBackgroundView = nil;
	}

	for (UIView *subview in view.subviews) {
		[self applyToView:subview];
	}
}

+ (void)applyToBarButtonItems:(NSArray *)items {
	UIColor *color = [self isEnabled] ? [self barButtonTintColor] : nil;
	for (UIBarButtonItem *item in items) {
		[item setTintColor:color];
	}
}

+ (void)applyToViewController:(UIViewController *)controller {
	if (controller == nil) {
		return;
	}

	[self applyToBarButtonItems:controller.navigationItem.leftBarButtonItems];
	[self applyToBarButtonItems:controller.navigationItem.rightBarButtonItems];
	if ([controller isViewLoaded]) {
		[self applyToView:controller.view];
	}

	if ([controller isKindOfClass:[UINavigationController class]]) {
		[self applyToNavigationBar:((UINavigationController *)controller).navigationBar];
		/* the pushed controller owns the done button */
		for (UIViewController *child in ((UINavigationController *)controller).viewControllers) {
			[self applyToViewController:child];
		}
	}
	if (controller.navigationController != nil) {
		[self applyToNavigationBar:controller.navigationController.navigationBar];
	}
	if ([controller isKindOfClass:[UITabBarController class]]) {
		UITabBarController *tab = (UITabBarController *)controller;
		[self applyToTabBar:tab.tabBar];
		for (UIViewController *child in tab.viewControllers) {
			[self applyToViewController:child];
		}
	}
	if (controller.presentedViewController != nil) {
		[self applyToViewController:controller.presentedViewController];
	}
}

+ (void)apply {
	// ios 6 rejects setTranslucent: on the appearance proxy, style each navigation bar directly
	[self applyToTabBar:[UITabBar appearance]];

	BOOL enabled = [self isEnabled];
	[[UIBarButtonItem appearance] setTintColor:enabled ? [self barButtonTintColor] : nil];
	[[UIButton appearance] setTintColor:enabled ? [self barAccentColor] : nil];

	for (UIWindow *window in [[UIApplication sharedApplication] windows]) {
		[self applyToViewController:window.rootViewController];
	}
}

@end
