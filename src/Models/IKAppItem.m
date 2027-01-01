#import "Core/IKLanguage.h"
#import "IKAppItem.h"

static NSString *IKStringValue(NSDictionary *dictionary, NSString *key) {
	id value = [dictionary objectForKey:key];

	if (value == nil || value == [NSNull null]) {
		return nil;
	}
	if ([value isKindOfClass:[NSString class]]) {
		return value;
	}
	if ([value isKindOfClass:[NSNumber class]]) {
		return [value stringValue];
	}

	return nil;
}

static NSInteger IKIntegerValue(NSDictionary *dictionary, NSString *key) {
	id value = [dictionary objectForKey:key];

	if (value == nil || value == [NSNull null]) {
		return 0;
	}
	if ([value respondsToSelector:@selector(integerValue)]) {
		return [value integerValue];
	}

	return 0;
}

@implementation IKAppItem

- (id)init {
	self = [super init];
	if (self) {
		_screenshotURLStrings = [NSArray array];
	}

	return self;
}

- (id)initWithDictionary:(NSDictionary *)dictionary {
	self = [self init];
	if (self == nil) {
		return nil;
	}

	_identifier = IKIntegerValue(dictionary, @"id");
	_title = [IKStringValue(dictionary, @"title") copy];
	_iconURLString = [IKStringValue(dictionary, @"icon") copy];
	_appType = [IKStringValue(dictionary, @"type") copy];
	_category = [IKStringValue(dictionary, @"category") copy];
	_appVersion = [IKStringValue(dictionary, @"app_version") copy];
	_supports64Bit = IKIntegerValue(dictionary, @"bit_64") == 1;
	_iosVersion = [IKStringValue(dictionary, @"ios_version") copy];
	NSString *size = IKStringValue(dictionary, @"app_size");
	if ([[size stringByReplacingOccurrencesOfString:@"," withString:@"."] doubleValue] > 0) {
		_appSize = [size copy];
	}
	_login = [IKStringValue(dictionary, @"login") copy];
	NSString *link = [IKStringValue(dictionary, @"download_link") stringByTrimmingCharactersInSet:
		[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if ([link.lowercaseString hasPrefix:@"https://"]) _downloadLink = [link copy];
	_appDescription = [IKStringValue(dictionary, @"description") copy];
	_additionalDescription = [IKStringValue(dictionary, @"additional_description") copy];
	_dateTime = [IKStringValue(dictionary, @"date_time") copy];
	_bannerImage = [IKStringValue(dictionary, @"banner_image") copy];
	_dailyDownloads = IKIntegerValue(dictionary, @"daily_downloads");

	NSMutableArray *screenshots = [NSMutableArray array];
	for (NSInteger index = 1; index <= 3; index++) {
		NSString *key = [NSString stringWithFormat:@"screenshot%ld", (long)index];
		NSString *url = IKStringValue(dictionary, key);
		if (url.length > 0) {
			[screenshots addObject:url];
		}
	}
	_screenshotURLStrings = [screenshots copy];

	return self;
}

- (NSString *)versionDisplayText {
	return self.appVersion.length > 0 ? self.appVersion : nil;
}

- (NSString *)subtitleDisplayText {
	NSString *version = self.appVersion.length > 0 ? self.appVersion : @"—";
	NSString *category = self.category.length > 0 ? self.category : @"—";

	return [NSString stringWithFormat:IKText(@"Версия %@ · %@"), version, category];
}

@end
