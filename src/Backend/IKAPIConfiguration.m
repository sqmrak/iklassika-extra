#import "IKAPIConfiguration.h"

#import "Core/IKEnvironment.h"

@implementation IKAPIConfiguration

+ (NSString *)siteURLString {
	return @"https://iklassika.ru/";
}

+ (NSString *)userAgent {
	return [NSString stringWithFormat:@"%@/%@ (%@; iOS %@)",
									  [IKEnvironment appDisplayName],
									  [IKEnvironment appVersion],
									  [IKEnvironment architecture],
									  [IKEnvironment iOSVersion]];
}

@end
