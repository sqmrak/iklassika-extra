#import "Core/IKLanguage.h"
#import "Core/ik_slider.h"
#import "Models/IKFeature.h"
#import "IKAPIClient.h"

#import "IKAPIConfiguration.h"
#import "IKTransport.h"
#import "Core/IKEnvironment.h"
#import "Core/IKURL.h"
#import "Models/IKAppItem.h"
#import "Models/IKCatalogFilters.h"
#import "Models/IKCollection.h"
#import "Models/IKSlide.h"

static NSString *IKPercentEscape(NSString *value) {
	if (value == nil) {
		return @"";
	}

	NSString *escaped = (__bridge_transfer NSString *)CFURLCreateStringByAddingPercentEscapes(
		NULL,
		(__bridge CFStringRef)value,
		NULL,
		CFSTR("!*'();:@&=+$,/?%#[] "),
		kCFStringEncodingUTF8);

	return escaped != nil ? escaped : value;
}

@implementation IKAPIClient {
	NSCache *_detailRecords;
	NSMutableDictionary *_waiting;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_waiting = [NSMutableDictionary dictionary];
		_detailRecords = [[NSCache alloc] init];
		_detailRecords.countLimit = 24;
		_detailRecords.totalCostLimit = 1024 * 1024;
	}
	return self;
}

- (IKAppItem *)previewForApp:(IKAppItem *)app {
	NSDictionary *record = [_detailRecords objectForKey:@(app.identifier)];
	if (!record) return app;
	IKAppItem *preview = [[IKAppItem alloc] initWithDictionary:record];
	if (app.appVersion.length && ![app.appVersion isEqual:preview.appVersion]) return app;
	preview.downloadLink = app.downloadLink;
	return preview;
}

- (IKAppItem *)detailFromRecord:(NSDictionary *)record identifier:(NSInteger)identifier {
	IKAppItem *item = [[IKAppItem alloc] initWithDictionary:record];
	if (identifier <= 0 || item.identifier != identifier) return nil;
	NSMutableDictionary *preview = [NSMutableDictionary dictionary];
	NSUInteger cost = 0;
	for (NSString *key in @[@"id", @"title", @"icon", @"login", @"category", @"app_version",
		@"ios_version", @"bit_64", @"app_size", @"description", @"additional_description",
		@"screenshot1", @"screenshot2", @"screenshot3"]) {
		id value = [record objectForKey:key];
		if ([value isKindOfClass:[NSString class]]) cost += [value length] * 2;
		else if (![value isKindOfClass:[NSNumber class]]) continue;
		[preview setObject:value forKey:key];
	}
	if (cost <= 128 * 1024) [_detailRecords setObject:preview forKey:@(identifier) cost:cost];
	return item;
}

+ (IKAPIClient *)sharedClient {
	static IKAPIClient *client = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		client = [[IKAPIClient alloc] init];
	});

	return client;
}

static NSString *const IKTopDayHeading = @"<h2>Топ скачиваний за день</h2>";
static NSString *const IKTopWeekHeading = @"<h2>Популярное за неделю</h2>";
static NSString *const IKGamesHeading = @"<h2>Игры дня</h2>";
static NSString *const IKAppsHeading = @"<h2>Приложения дня</h2>";
static NSString *const IKVersionsHeading = @"<h2>Другие версии</h2>";
static const size_t IKMaxCards = 200;
static const NSUInteger IKMaxComments = 5000;

/* nil when the page has no such section */
static NSArray *IKCards(NSData *data, NSString *begin, NSString *end) {
	ik_card *cards = calloc(IKMaxCards, sizeof(ik_card));
	if (!cards) return nil;
	int found = 0;
	size_t count = ik_site_cards(data.bytes, data.length, begin.UTF8String, end.UTF8String, cards, IKMaxCards, &found);
	NSMutableArray *apps = found ? [NSMutableArray arrayWithCapacity:count] : nil;
	for (size_t i = 0; i < count; i++) {
		NSMutableDictionary *record = [NSMutableDictionary dictionary];
		[record setObject:@(cards[i].app_id) forKey:@"id"];
		[record setObject:@(cards[i].downloads) forKey:@"daily_downloads"];
		NSDictionary *fields = @{@"title": [NSString stringWithUTF8String:cards[i].title] ?: @"",
			@"icon": [NSString stringWithUTF8String:cards[i].icon] ?: @"",
			@"banner_image": [NSString stringWithUTF8String:cards[i].banner] ?: @"",
			@"app_version": [NSString stringWithUTF8String:cards[i].version] ?: @"",
			@"ios_version": [NSString stringWithUTF8String:cards[i].ios] ?: @""};
		for (NSString *key in fields) {
			NSString *value = [fields objectForKey:key];
			if (value.length) [record setObject:value forKey:key];
		}
		[apps addObject:[[IKAppItem alloc] initWithDictionary:record]];
	}
	free(cards);
	return apps;
}

#pragma mark - Public requests

- (void)fetchAppsOfType:(NSString *)appType
			   filters:(IKCatalogFilters *)filters
				 search:(NSString *)search
				   page:(NSInteger)page
			 completion:(void (^)(NSArray *, BOOL, NSError *))completion {
	if (!filters) filters = [[IKCatalogFilters alloc] init];
	NSMutableString *path = [NSMutableString stringWithFormat:@"catalog.php?page=%ld", (long)page];
	if (filters.ios) {
		[path appendFormat:@"&ios_version=%ld", (long)filters.ios];
		if (filters.compatible) [path appendString:@"&show_compatible=1"];
	}
	if (filters.only64Bit) [path appendString:@"&bit_64=1"];
	if (appType.length) [path appendFormat:@"&type=%@", [self siteType:appType]];
	if (filters.category.length) [path appendFormat:@"&category=%@", IKPercentEscape(filters.category)];
	if (search.length) [path appendFormat:@"&search=%@", IKPercentEscape(search)];

	[self readPage:path parse:^(NSData *data, NSError *failure) {
		NSArray *apps = data ? IKCards(data, @"id=\"filterForm\"", @"class=\"grid-m-12 pagination\"") : nil;
		NSData *next = [[NSString stringWithFormat:@"page=%ld\"", (long)page + 1] dataUsingEncoding:NSUTF8StringEncoding];
		BOOL more = apps.count &&
			[data rangeOfData:next options:0 range:NSMakeRange(0, data.length)].location != NSNotFound;
		NSError *error = apps ? nil : failure ?: [self malformedResponseError];
		dispatch_async(dispatch_get_main_queue(), ^{
			if (completion) completion(apps, more, error);
		});
	}];
}

- (NSString *)siteType:(NSString *)appType {
	return [appType isEqual:IKText(@"Игры")] ? @"games" : @"apps";
}

- (void)fetchHomeSection:(NSString *)heading completion:(void (^)(NSArray *, NSError *))completion {
	[self readPage:@"" parse:^(NSData *data, NSError *failure) {
		NSArray *apps = data ? IKCards(data, heading, @"<h2") : nil;
		NSError *error = apps.count ? nil : failure ?: [self malformedResponseError];
		dispatch_async(dispatch_get_main_queue(), ^{
			if (completion) completion(error ? nil : apps, error);
		});
	}];
}

- (void)fetchTopDailyWithCompletion:(void (^)(NSArray *, NSError *))completion {
	[self fetchHomeSection:IKTopDayHeading completion:completion];
}

- (void)fetchTopWeekWithCompletion:(void (^)(NSArray *, NSError *))completion {
	[self fetchHomeSection:IKTopWeekHeading completion:completion];
}

- (void)fetchGamesOfTheDayWithCompletion:(void (^)(NSArray *, NSError *))completion {
	[self fetchHomeSection:IKGamesHeading completion:completion];
}

- (void)fetchAppsOfTheDayWithCompletion:(void (^)(NSArray *, NSError *))completion {
	[self fetchHomeSection:IKAppsHeading completion:completion];
}

static NSArray *IKFilterOptions(NSData *data, BOOL versions) {
	char names[64][IK_SITE_CATEGORY_MAX];
	size_t count = ik_site_options(data.bytes, data.length, versions, names, 64);
	NSMutableArray *options = [NSMutableArray array];
	for (size_t i = 0; i < count; i++) {
		NSString *name = [NSString stringWithUTF8String:names[i]];
		if (!name.length) continue;
		if (versions && (name.integerValue <= 0 || ![name isEqual:@(name.integerValue).stringValue])) continue;
		[options addObject:name];
	}
	return options;
}

- (void)fetchFiltersForType:(NSString *)appType
					completion:(void (^)(NSArray *, NSArray *, NSError *))completion {
	[self readPage:[@"catalog.php?type=" stringByAppendingString:[self siteType:appType]] parse:^(NSData *data, NSError *failure) {
		NSArray *categories = IKFilterOptions(data, NO);
		NSArray *versions = IKFilterOptions(data, YES);
		NSError *error = categories.count && versions.count ? nil : failure ?: [self malformedResponseError];
		dispatch_async(dispatch_get_main_queue(), ^{
			if (completion) completion(error ? nil : categories, versions, error);
		});
	}];
}

/* only read the two json objects we need from the page script */
static NSDictionary *IKCloudObject(NSString *html, NSString *marker) {
	NSRange key = [html rangeOfString:marker];
	if (key.location == NSNotFound) return nil;
	NSUInteger start = NSMaxRange(key);
	NSUInteger limit = MIN(start + 8192, html.length);
	BOOL quoted = NO;
	NSUInteger depth = 0;
	for (NSUInteger i = start; i < limit; i++) {
		unichar c = [html characterAtIndex:i];
		if (quoted && c == '\\') {
			i++;
			continue;
		}
		if (c == '"') quoted = !quoted;
		if (quoted) continue;
		if (c == '{') depth++;
		if (c == '}' && depth && --depth == 0) {
			NSString *object = [html substringWithRange:NSMakeRange(start, i - start + 1)];
			NSData *bytes = [object dataUsingEncoding:NSUTF8StringEncoding];
			id parsed = [NSJSONSerialization JSONObjectWithData:bytes options:0 error:NULL];
			return [parsed isKindOfClass:[NSDictionary class]] ? parsed : nil;
		}
	}
	return nil;
}

static void IKReadMailFile(NSURL *share, NSMutableDictionary *record) {
	NSArray *parts = share.pathComponents;
	if (parts.count != 4 || ![[parts objectAtIndex:1] isEqual:@"public"]) return;
	NSString *key = [NSString stringWithFormat:@"%@/%@", [parts objectAtIndex:2], [parts objectAtIndex:3]];
	NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
		@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_/"];
	if ([key rangeOfCharacterFromSet:allowed.invertedSet].location != NSNotFound) return;
	NSData *data = [IKTransport dataForURL:share statusCode:NULL usedCurl:NULL error:NULL];
	if (!data.length || data.length > IK_SLIDER_HTML_MAX) return;
	NSString *html = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
	if (!html) return;
	NSDictionary *file = IKCloudObject(html, @"\"serverSideFolders\":");
	NSString *name = [file objectForKey:@"name"];
	if (![[file objectForKey:@"weblink"] isEqual:key] || ![[file objectForKey:@"type"] isEqual:@"file"] ||
		![name isKindOfClass:[NSString class]] || ![name.pathExtension.lowercaseString isEqual:@"ipa"]) return;
	NSNumber *bytes = [file objectForKey:@"size"];
	if ([bytes isKindOfClass:[NSNumber class]] && bytes.longLongValue > 0) {
		NSString *size = [NSString stringWithFormat:@"%.1f MB", bytes.doubleValue / 1000000.0];
		[record setObject:size forKey:@"app_size"];
	}
	NSString *endpoint = [IKCloudObject(html, @"\"weblink_get\":") objectForKey:@"url"];
	if (![endpoint isKindOfClass:[NSString class]]) return;
	NSURL *base = [NSURL URLWithString:endpoint];
	if (![base.scheme isEqual:@"https"] || ![base.host.lowercaseString hasSuffix:@".cloud.mail.ru"] ||
		base.user || base.password || base.port || base.query || base.fragment || ![base.path hasPrefix:@"/public/"]) return;
	[record setObject:[[base URLByAppendingPathComponent:key] absoluteString] forKey:@"download_link"];
}

static NSDictionary *IKPublicAppRecord(NSData *data, NSInteger appID, NSString *address) {
	ik_app_page page;
	if (!ik_app_page_parse(data.bytes, data.length, &page)) return nil;
	NSData *json = [data subdataWithRange:NSMakeRange(page.json_offset, page.json_length)];
	NSDictionary *info = [NSJSONSerialization JSONObjectWithData:json options:0 error:NULL];
	if (![info isKindOfClass:[NSDictionary class]] ||
		![[info objectForKey:@"@type"] isEqual:@"SoftwareApplication"] ||
		![address isEqual:[info objectForKey:@"url"]]) return nil;

	NSMutableDictionary *record = [NSMutableDictionary dictionary];
	[record setObject:@(appID) forKey:@"id"];
	NSDictionary *fields = @{@"name": @"title", @"softwareVersion": @"app_version",
		@"applicationSubCategory": @"category", @"fileSize": @"app_size", @"description": @"description"};
	for (NSString *key in fields) {
		NSString *value = [info objectForKey:key];
		if ([value isKindOfClass:[NSString class]]) [record setObject:value forKey:[fields objectForKey:key]];
	}
	if (![[record objectForKey:@"title"] length]) return nil;
	NSString *icon = [info objectForKey:@"image"];
	if ([icon isKindOfClass:[NSString class]] && [icon hasPrefix:[IKAPIConfiguration siteURLString]])
		[record setObject:icon forKey:@"icon"];
	NSString *author = [NSString stringWithUTF8String:page.author];
	if (author.length) [record setObject:author forKey:@"login"];
	if (page.download_id == appID) {
		NSString *link = [NSString stringWithUTF8String:page.download];
		NSURL *url = [IKURL URLWithString:link];
		if ([url.host.lowercaseString isEqual:@"cloud.mail.ru"] && [url.scheme isEqual:@"https"] &&
			!url.user && !url.password && !url.port) IKReadMailFile(url, record);
		NSString *type = url.pathExtension.lowercaseString;
		if ([url.scheme.lowercaseString isEqual:@"https"] && url.host.length && !url.user && !url.password &&
			([type isEqual:@"ipa"] || [type isEqual:@"deb"])) {
			[record setObject:link forKey:@"download_link"];
		}
	}
	if (page.supports_64_bit) [record setObject:@1 forKey:@"bit_64"];
	if (page.ios[0]) [record setObject:[NSString stringWithUTF8String:page.ios] forKey:@"ios_version"];
	NSString *text = [NSString stringWithUTF8String:page.description];
	if (text.length) [record setObject:text forKey:@"description"];
	for (size_t i = 0; i < page.count; i++) {
		NSString *key = [NSString stringWithFormat:@"screenshot%u", (unsigned)i + 1];
		[record setObject:[NSString stringWithUTF8String:page.screenshots[i]] forKey:key];
	}
	return record;
}

- (void)fetchAppDetailWithID:(NSInteger)appID
				  completion:(void (^)(IKAppItem *, NSError *))completion {
	NSString *path = [NSString stringWithFormat:@"app.php?id=%ld", (long)appID];
	NSString *address = [[IKAPIConfiguration siteURLString] stringByAppendingString:path];
	[self readPage:path parse:^(NSData *data, NSError *failure) {
		NSDictionary *record = data ? IKPublicAppRecord(data, appID, address) : nil;
		IKAppItem *item = record ? [self detailFromRecord:record identifier:appID] : nil;
		dispatch_async(dispatch_get_main_queue(), ^{
			if (completion) completion(item, item ? nil : failure ?: [self malformedResponseError]);
		});
	}];
}

- (void)fetchVersionsForAppWithID:(NSInteger)appID
					   completion:(void (^)(NSArray *, NSError *))completion {
	[self readPage:[NSString stringWithFormat:@"app.php?id=%ld", (long)appID] parse:^(NSData *data, NSError *failure) {
		ik_app_page page;
		NSMutableArray *versions = nil;
		if (data && ik_app_page_parse(data.bytes, data.length, &page)) {
			versions = [NSMutableArray array];
			for (IKAppItem *item in IKCards(data, IKVersionsHeading, @"<h2")) {
				if (item.identifier != appID) [versions addObject:item];
			}
		}
		NSError *error = versions ? nil : failure ?: [self malformedResponseError];
		dispatch_async(dispatch_get_main_queue(), ^{
			if (completion) completion(versions, error);
		});
	}];
}

- (void)fetchComments:(NSInteger)identifier completion:(void (^)(NSArray *, NSError *))completion {
	[self readPage:[NSString stringWithFormat:@"app.php?id=%ld", (long)identifier] parse:^(NSData *data, NSError *failure) {
		NSData *marker = [@"id=\"app-comments\"" dataUsingEncoding:NSUTF8StringEncoding];
		NSRange section = data ? [data rangeOfData:marker options:0 range:NSMakeRange(0, data.length)]
			: NSMakeRange(NSNotFound, 0);
		NSMutableArray *rows = nil;
		ik_comment *comment = section.location != NSNotFound ? malloc(sizeof(*comment)) : NULL;
		if (comment) {
			rows = [NSMutableArray array];
			const char *end = (const char *)data.bytes + data.length;
			const char *cursor = (const char *)data.bytes + section.location;
			while (rows.count < IKMaxComments && (cursor = ik_site_comment(cursor, end, comment))) {
				NSString *login = [NSString stringWithUTF8String:comment->login];
				NSString *text = [NSString stringWithUTF8String:comment->text];
				if (!login.length || !text.length) continue;
				[rows addObject:@{@"id": @(comment->identifier), @"login": login, @"comment": text,
					@"date_time": [NSString stringWithUTF8String:comment->date] ?: @"",
					@"avatar": [NSString stringWithUTF8String:comment->avatar] ?: @""}];
			}
			free(comment);
		}
		NSError *error = rows ? nil : failure ?: [self malformedResponseError];
		dispatch_async(dispatch_get_main_queue(), ^{ completion(rows, error); });
	}];
}

/* the home page feeds several sections at once, so concurrent reads of one page share a download */
- (void)readPage:(NSString *)path parse:(void (^)(NSData *, NSError *))parse {
	NSURL *url = [IKURL URLWithString:[[IKAPIConfiguration siteURLString] stringByAppendingString:path]];
	NSMutableArray *waiting = [_waiting objectForKey:path];
	if (waiting) {
		[waiting addObject:[parse copy]];
		return;
	}
	waiting = [NSMutableArray arrayWithObject:[parse copy]];
	[_waiting setObject:waiting forKey:path];
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		@autoreleasepool {
			NSError *error = nil;
			NSData *data = [IKTransport dataForURL:url statusCode:NULL usedCurl:NULL error:&error];
			if (!data.length || data.length > IK_SLIDER_HTML_MAX) {
				data = nil;
				if (!error) error = [self malformedResponseError];
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				[self->_waiting removeObjectForKey:path];
				dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
					@autoreleasepool {
						for (void (^block)(NSData *, NSError *) in waiting) block(data, error);
					}
				});
			});
		}
	});
}

- (void)fetchSlidesWithCompletion:(void (^)(NSArray *, NSArray *, NSArray *, NSError *))completion {
	[self readPage:@"" parse:^(NSData *data, NSError *failure) {
		NSError *error = failure;
		NSArray *slides = data ? [IKSlide slidesFromHTMLData:data error:&error] : nil;
		NSArray *groups = [IKFeature itemsInPage:data developers:NO];
		NSArray *authors = [IKFeature itemsInPage:data developers:YES];
		dispatch_async(dispatch_get_main_queue(), ^{ completion(slides, groups, authors, error); });
	}];
}

- (void)fetchDirectory:(BOOL)developers page:(NSUInteger)page completion:(void (^)(NSArray *, BOOL, NSError *))completion {
	NSString *path = developers ? @"developers_catalog.php" :
		[NSString stringWithFormat:@"collections.php?tab=games&page=%lu", (unsigned long)page];
	[self readPage:path parse:^(NSData *data, NSError *failure) {
		NSArray *items = [IKFeature itemsInPage:data developers:developers];
		NSString *next = [NSString stringWithFormat:@"?tab=games&amp;page=%lu\"", (unsigned long)page + 1];
		BOOL more = !developers && data && page < 100 &&
			[data rangeOfData:[next dataUsingEncoding:NSUTF8StringEncoding] options:0 range:NSMakeRange(0, data.length)].location != NSNotFound;
		NSError *error = items.count ? nil : failure ?: [self malformedResponseError];
		dispatch_async(dispatch_get_main_queue(), ^{ completion(items, more, error); });
	}];
}

- (void)fetchAuthor:(NSString *)name completion:(void (^)(IKCollection *, NSArray *, NSError *))completion {
	[self readPage:[@"catalog.php?author=" stringByAppendingString:IKPercentEscape(name)] parse:^(NSData *data, NSError *failure) {
		NSError *error = failure;
		IKCollection *collection = data ? [IKCollection collectionFromHTMLData:data error:&error] : nil;
		char stats[3][32];
		NSMutableArray *values = [NSMutableArray array];
		if (ik_profile_stats(data.bytes, data.length, stats)) {
			for (int i = 0; i < 3; i++) [values addObject:[NSString stringWithUTF8String:stats[i]] ?: @"—"];
		}
		dispatch_async(dispatch_get_main_queue(), ^{ completion(collection, values, error); });
	}];
}

- (void)fetchCollectionWithID:(long long)collectionID
				   completion:(void (^)(IKCollection *, NSError *))completion {
	NSString *address = [NSString stringWithFormat:@"%@catalog.php?collection=%lld",
						 [IKAPIConfiguration siteURLString], collectionID];
	NSURL *url = [NSURL URLWithString:address];

	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		@autoreleasepool {
			NSInteger status = 0;
			NSError *transportError = nil;
			NSData *data = [IKTransport dataForURL:url
										statusCode:&status
										 usedCurl:NULL
											error:&transportError];

			IKCollection *collection = nil;
			NSError *error = transportError;
			if (data == nil) {
				if (error == nil) {
					error = [self errorWithDescription:[NSString stringWithFormat:@"HTTP %ld", (long)status]];
				}
			} else {
				collection = [IKCollection collectionFromHTMLData:data error:&error];
			}

			dispatch_async(dispatch_get_main_queue(), ^{
				if (completion != nil) {
					completion(collection, collection != nil ? nil : error);
				}
			});
		}
	});
}

- (void)runDiagnosticRequestWithPath:(NSString *)path
						  completion:(void (^)(NSString *, NSError *))completion {
	NSURL *url = [IKURL URLWithString:[[IKAPIConfiguration siteURLString] stringByAppendingString:path]];

	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		@autoreleasepool {
			NSDate *start = [NSDate date];
			NSInteger status = 0;
			BOOL usedCurl = NO;
			NSError *error = nil;
			NSData *data = [IKTransport dataForURL:url
										statusCode:&status
										 usedCurl:&usedCurl
											error:&error];
			NSTimeInterval elapsed = -[start timeIntervalSinceNow];

			NSString *summary = nil;
			if (data != nil) {
				summary = [NSString stringWithFormat:
						   IKText(@"%@\nHTTP %ld · %.0f мс\nТранспорт: %@\nПолучено: %lu байт"),
						   path,
						   (long)status,
						   elapsed * 1000.0,
						   usedCurl ? @"libcurl + mbedTLS" : @"NSURLConnection",
						   (unsigned long)[data length]];
			}

			dispatch_async(dispatch_get_main_queue(), ^{
				if (completion != nil) {
					completion(summary, error);
				}
			});
		}
	});
}

- (NSError *)malformedResponseError {
	return [self errorWithDescription:IKText(@"Некорректный ответ сайта")];
}

- (NSError *)errorWithDescription:(NSString *)description {
	NSString *message = description.length > 0 ? description : IKText(@"Неизвестная ошибка");
	return [NSError errorWithDomain:@"IKAPIClientErrorDomain"
							   code:-1
						   userInfo:[NSDictionary dictionaryWithObject:message
																forKey:NSLocalizedDescriptionKey]];
}

@end
