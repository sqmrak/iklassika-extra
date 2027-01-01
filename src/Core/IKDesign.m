#import "Core/IKLanguage.h"
#import "IKDesign.h"
#import "IKEnvironment.h"

NSString *const IKDesignDidChangeNotification = @"IKDesignDidChangeNotification";

NSString *const IKThemeDidChangeNotification = @"IKThemeDidChangeNotification";

static NSString *const IKDesignStyleKey = @"IKDesignStyle";
static NSString *const IKThemeModeKey = @"IKThemeMode";
static NSString *const IKClassicModeKey = @"IKClassicMode";

@implementation IKDesign

+ (IKDesignStyle)firstStyle {
	return [IKEnvironment iOSMajorVersion] >= 8 ? IKDesignStyleModern : IKDesignStyleClassic;
}

+ (IKDesignStyle)style {
	// a classic choice saved before this limit falls back to the first offered design
	NSInteger stored = [[NSUserDefaults standardUserDefaults] integerForKey:IKDesignStyleKey];
	IKDesignStyle first = [self firstStyle];
	return stored >= first && stored <= IKDesignStyleExpressive ? (IKDesignStyle)stored : first;
}

+ (BOOL)isModern {
	return [self style] != IKDesignStyleClassic;
}

+ (BOOL)isExpressive {
	return [self style] == IKDesignStyleExpressive;
}

+ (NSArray *)titles {
	return [NSArray arrayWithObjects:IKText(@"Классическая"), IKText(@"Современная"), @"Material 3 Expressive", nil];
}

+ (void)setStyle:(IKDesignStyle)style {
	if ([self style] == style) {
		return;
	}

	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults setInteger:style forKey:IKDesignStyleKey];
	if (![defaults synchronize]) {
		NSLog(@"[IKClient] design choice was not saved");
	}

	[[NSNotificationCenter defaultCenter] postNotificationName:IKDesignDidChangeNotification
														object:nil];
}

+ (IKThemeMode)themeMode {
	if (![self isModern])
		return [[NSUserDefaults standardUserDefaults] boolForKey:IKClassicModeKey] ? IKThemeModeDark : IKThemeModeLight;
	NSInteger stored = [[NSUserDefaults standardUserDefaults] integerForKey:IKThemeModeKey];
	return stored >= 0 && stored <= IKThemeModeBlack ? (IKThemeMode)stored : IKThemeModeLight;
}

+ (BOOL)isDark {
	return [self themeMode] != IKThemeModeLight;
}

+ (void)setThemeMode:(IKThemeMode)mode {
	if ([self themeMode] == mode) {
		return;
	}

	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	if ([self isModern]) [defaults setInteger:mode forKey:IKThemeModeKey];
	else [defaults setBool:mode == IKThemeModeDark forKey:IKClassicModeKey];
	if (![defaults synchronize]) {
		NSLog(@"[IKClient] theme choice was not saved");
	}

	[[NSNotificationCenter defaultCenter] postNotificationName:IKThemeDidChangeNotification
														object:nil];
}

@end
