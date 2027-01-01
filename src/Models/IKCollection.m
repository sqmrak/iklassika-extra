#import "Core/IKLanguage.h"
#import "IKCollection.h"

#import "Core/ik_slider.h"
#import "Models/IKAppItem.h"

@interface IKCollection ()

@property (nonatomic, copy, readwrite) NSString *name;
@property (nonatomic, copy, readwrite) NSArray *apps;

@end

@implementation IKCollection

/* either part of the caption can be missing */
static void IKReadCaption(NSString *caption, NSMutableDictionary *record) {
	for (NSString *part in [caption componentsSeparatedByString:@" · "]) {
		if ([part hasPrefix:@"Версия "] && part.length > 7) {
			[record setObject:[part substringFromIndex:7] forKey:@"app_version"];
		} else if ([part hasPrefix:@"iOS "] && part.length > 4) {
			[record setObject:[part substringFromIndex:4] forKey:@"ios_version"];
		} else if (part.length) {
			[record setObject:part forKey:@"category"];
		}
	}
}

+ (IKCollection *)collectionFromHTMLData:(NSData *)data error:(NSError **)error {
	ik_collection_item parsed[IK_COLLECTION_MAX_ITEMS];
	char name[IK_SLIDER_TITLE_MAX];
	size_t count = 0;
	ik_slider_status status = ik_collection_parse([data bytes], [data length], name, sizeof(name),
												  parsed, IK_COLLECTION_MAX_ITEMS, &count);

	if (status != IK_SLIDER_OK) {
		if (error != NULL) {
			NSString *reason = status == IK_SLIDER_ERR_NO_SLIDES ? IKText(@"В подборке нет приложений")
				: (status == IK_SLIDER_ERR_TOO_LARGE ? IKText(@"Страница слишком большая") : IKText(@"Это не страница подборки"));
			*error = [NSError errorWithDomain:@"IKCollection"
										 code:status
									 userInfo:[NSDictionary dictionaryWithObject:reason
																		  forKey:NSLocalizedDescriptionKey]];
		}
		return nil;
	}

	NSMutableArray *apps = [NSMutableArray arrayWithCapacity:count];
	for (size_t index = 0; index < count; index++) {
		NSString *title = [NSString stringWithUTF8String:parsed[index].title];
		NSString *icon = [NSString stringWithUTF8String:parsed[index].icon_url];
		if (title == nil || icon == nil) {
			NSLog(@"[IKClient] collection card %lu has invalid utf-8", (unsigned long)index);
			continue;
		}

		NSMutableDictionary *record = [NSMutableDictionary dictionary];
		[record setObject:[NSNumber numberWithInt:parsed[index].app_id] forKey:@"id"];
		[record setObject:title forKey:@"title"];
		[record setObject:icon forKey:@"icon"];
		NSString *caption = [NSString stringWithUTF8String:parsed[index].caption];
		if (caption != nil) {
			IKReadCaption(caption, record);
		}
		[apps addObject:[[IKAppItem alloc] initWithDictionary:record]];
	}

	IKCollection *collection = [[IKCollection alloc] init];
	collection.name = [NSString stringWithUTF8String:name];
	collection.apps = apps;
	return collection;
}

@end
