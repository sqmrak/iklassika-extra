#import "IKAccent.h"

#import "IKDesign.h"
#import "ik_accent.h"

NSString *const IKAccentDidChangeNotification = @"IKAccentDidChangeNotification";

static NSString *const IKAccentHueKey = @"IKAccentHue";
static NSString *const IKAccentSaturationKey = @"IKAccentSaturation";
static NSString *const IKAccentBrightnessKey = @"IKAccentBrightness";

@implementation IKAccent

+ (BOOL)isCustom {
	return [[NSUserDefaults standardUserDefaults] objectForKey:IKAccentHueKey] != nil;
}

+ (void)getHue:(float *)hue saturation:(float *)saturation brightness:(float *)brightness {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	if ([self isCustom]) {
		*hue = [defaults floatForKey:IKAccentHueKey];
		*saturation = [defaults floatForKey:IKAccentSaturationKey];
		*brightness = [defaults floatForKey:IKAccentBrightnessKey];
		return;
	}

	const char *hex = [IKDesign isDark] ? "d3a7ff" : "8034ad";
	if (!ik_accent_parse_hex(hex, 6, hue, saturation, brightness)) {
		NSLog(@"[IKClient] default accent %s does not parse", hex);
		*hue = 0.0f;
		*saturation = 0.0f;
		*brightness = 0.0f;
	}
}

+ (void)getRed:(float *)red green:(float *)green blue:(float *)blue {
	float hue, saturation, brightness;
	[self getHue:&hue saturation:&saturation brightness:&brightness];
	ik_accent_rgb(hue, saturation, brightness, red, green, blue);
}

+ (void)setHue:(float)hue saturation:(float)saturation brightness:(float)brightness {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults setFloat:MAX(0.0f, MIN(360.0f, hue)) forKey:IKAccentHueKey];
	[defaults setFloat:MAX(0.0f, MIN(1.0f, saturation)) forKey:IKAccentSaturationKey];
	[defaults setFloat:MAX(0.0f, MIN(1.0f, brightness)) forKey:IKAccentBrightnessKey];
	if (![defaults synchronize]) {
		NSLog(@"[IKClient] accent choice was not saved");
	}

	[[NSNotificationCenter defaultCenter] postNotificationName:IKAccentDidChangeNotification object:nil];
}

+ (void)reset {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:IKAccentHueKey];
	[defaults removeObjectForKey:IKAccentSaturationKey];
	[defaults removeObjectForKey:IKAccentBrightnessKey];
	if (![defaults synchronize]) {
		NSLog(@"[IKClient] accent reset was not saved");
	}

	[[NSNotificationCenter defaultCenter] postNotificationName:IKAccentDidChangeNotification object:nil];
}

@end
