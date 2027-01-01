#import "IKEnvironment.h"

#import <UIKit/UIKit.h>

@implementation IKEnvironment

+ (NSString *)deviceSummary {
	UIDevice *device = [UIDevice currentDevice];

	return [NSString stringWithFormat:@"%@ · %@ %@",
									 [device model],
									 [device systemName],
									 [device systemVersion]];
}

+ (NSString *)architecture {
#if defined(__arm64__)
	return @"arm64";
#elif defined(__ARM_ARCH_7S__)
	return @"armv7s";
#elif defined(__ARM_ARCH_7A__)
	return @"armv7";
#elif defined(__ARM_ARCH_6K__)
	return @"armv6";
#else
	return @"unknown";
#endif
}

+ (NSString *)iOSVersion {
	return [[UIDevice currentDevice] systemVersion];
}

+ (NSInteger)iOSMajorVersion {
	NSString *version = [self iOSVersion];
	NSArray *parts = [version componentsSeparatedByString:@"."];
	NSInteger major = parts.count > 0 ? [[parts objectAtIndex:0] integerValue] : 6;

	if (major < 1) {
		major = 1;
	} else if (major > 10) {
		major = 10;
	}

	return major;
}

+ (BOOL)isIPad {
	return [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad;
}

+ (BOOL)isAtLeastIOS7 {
	return [[[UIDevice currentDevice] systemVersion] compare:@"7.0"
													 options:NSNumericSearch] != NSOrderedAscending;
}

+ (NSString *)appVersion {
	NSString *version = [[[NSBundle mainBundle] infoDictionary]
						 objectForKey:@"CFBundleShortVersionString"];

	return version.length > 0 ? version : @"2.0";
}

+ (NSString *)appDisplayName {
	NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
	NSString *name = [info objectForKey:@"CFBundleDisplayName"];

	if (name.length == 0) {
		name = [info objectForKey:@"CFBundleName"];
	}

	return name.length > 0 ? name : @"iKlassika";
}

@end
