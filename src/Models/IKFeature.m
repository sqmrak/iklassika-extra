#import "IKFeature.h"
#import "Core/ik_slider.h"

@implementation IKFeature
+ (NSArray *)itemsInPage:(NSData *)data developers:(BOOL)developers {
	ik_feature items[100];
	size_t count = ik_features(data.bytes, data.length, developers, items, 100);
	NSMutableArray *result = [NSMutableArray array];
	for (size_t i = 0; i < count; i++) {
		IKFeature *item = [[IKFeature alloc] init];
		item.title = [NSString stringWithUTF8String:items[i].title];
		item.image = [NSString stringWithUTF8String:items[i].image];
		item.subtitle = [NSString stringWithUTF8String:items[i].subtitle];
		item.collectionID = items[i].collection_id;
		if (!developers && [item.image rangeOfString:@"/games_bundle_"].location == NSNotFound) continue;
		if (developers) item.title = [item.title stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
		if (item.title.length && item.image.length) [result addObject:item];
	}
	return result;
}
@end
