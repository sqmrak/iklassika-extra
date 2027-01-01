#import "IKFilterRows.h"
#import "Core/IKLanguage.h"

typedef enum {
	IKFilterMain,
	IKFilterCategory,
	IKFilterVersion
} IKFilterPage;

@implementation IKFilterRows {
	NSArray *_categories;
	NSArray *_versions;
	IKFilterPage _page;
}

- (id)initWithFilters:(IKCatalogFilters *)filters categories:(NSArray *)categories versions:(NSArray *)versions {
	self = [super init];
	if (self) {
		_filters = [filters copy];
		_categories = [categories copy];
		_versions = [versions copy];
	}
	return self;
}

- (NSInteger)count {
	if (_page == IKFilterCategory) return _categories.count + 1;
	if (_page == IKFilterVersion) return _versions.count + 1;
	return _filters.ios ? 5 : 4;
}

- (NSString *)titleAtRow:(NSInteger)row {
	if (_page == IKFilterCategory) return row ? [_categories objectAtIndex:row - 1] : IKText(@"Все категории");
	if (_page == IKFilterVersion) return row ? [@"iOS " stringByAppendingString:[_versions objectAtIndex:row - 1]] : IKText(@"Все iOS");
	if (row == 0) return [(_filters.category ?: IKText(@"Все категории")) stringByAppendingString:@"  ▸"];
	if (row == 1) return [(_filters.ios ? [NSString stringWithFormat:@"iOS %ld", (long)_filters.ios] : IKText(@"Все iOS")) stringByAppendingString:@"  ▸"];
	if (row == 2) return IKText(@"Только 64-bit");
	if (row == self.count - 1) return IKText(@"Сбросить фильтры");
	return IKText(@"Все совместимые");
}

- (BOOL)checkedAtRow:(NSInteger)row {
	if (_page == IKFilterCategory) return row ? [_filters.category isEqual:[_categories objectAtIndex:row - 1]] : !_filters.category;
	if (_page == IKFilterVersion) return _filters.ios == (row ? [[_versions objectAtIndex:row - 1] integerValue] : 0);
	if (row == 2) return _filters.only64Bit;
	return row == 3 && _filters.ios && _filters.compatible;
}

- (void)selectRow:(NSInteger)row {
	if (_page == IKFilterCategory) {
		_filters.category = row ? [_categories objectAtIndex:row - 1] : nil;
		_page = IKFilterMain;
	} else if (_page == IKFilterVersion) {
		_filters.ios = row ? [[_versions objectAtIndex:row - 1] integerValue] : 0;
		if (!_filters.ios) _filters.compatible = NO;
		_page = IKFilterMain;
	} else if (row == 0) {
		_page = IKFilterCategory;
	} else if (row == 1) {
		_page = IKFilterVersion;
	} else if (row == 2) {
		_filters.only64Bit = !_filters.only64Bit;
	} else if (row == self.count - 1) {
		_filters.category = nil;
		_filters.ios = 0;
		_filters.only64Bit = NO;
		_filters.compatible = NO;
	} else {
		_filters.compatible = !_filters.compatible;
	}
}

@end
