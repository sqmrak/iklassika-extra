#import "IKCatalogFilters.h"
#import "Core/IKEnvironment.h"
#import "Core/IKLanguage.h"

@implementation IKCatalogFilters

- (id)init {
	self = [super init];
	if (self) {
		_ios = [IKEnvironment iOSMajorVersion];
		_compatible = YES;
	}
	return self;
}

- (id)copyWithZone:(NSZone *)zone {
	IKCatalogFilters *filters = [[IKCatalogFilters allocWithZone:zone] init];
	filters.category = self.category;
	filters.ios = self.ios;
	filters.compatible = self.compatible;
	filters.only64Bit = self.only64Bit;
	return filters;
}

- (NSString *)summary {
	NSMutableArray *parts = [NSMutableArray array];
	if (self.only64Bit) [parts addObject:@"64-bit"];
	[parts addObject:self.ios ? [NSString stringWithFormat:@"iOS %@%ld",
		self.compatible ? @"≤ " : @"", (long)self.ios] : IKText(@"Все iOS")];
	if (self.category) [parts addObject:self.category];
	return [parts componentsJoinedByString:@" · "];
}

@end
