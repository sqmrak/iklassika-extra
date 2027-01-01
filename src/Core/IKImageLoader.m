#import <ImageIO/ImageIO.h>
#import "IKImageLoader.h"

#import "Backend/IKTransport.h"
#import "IKURL.h"

@interface IKImageLoader ()

@property (nonatomic, strong) NSCache *cache;
@property (nonatomic, strong) NSOperationQueue *requests;
@property (nonatomic, strong) NSMutableDictionary *pending;

@end

@implementation IKImageLoader

+ (IKImageLoader *)sharedLoader {
	static IKImageLoader *loader = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		loader = [[IKImageLoader alloc] init];
	});

	return loader;
}

- (id)init {
	self = [super init];
	if (self) {
		_cache = [[NSCache alloc] init];
		[_cache setCountLimit:150];
		_cache.totalCostLimit = 12 * 1024 * 1024;
		_pending = [[NSMutableDictionary alloc] init];
		_requests = [[NSOperationQueue alloc] init];
		_requests.maxConcurrentOperationCount = 3;
	}

	return self;
}

- (void)loadImageForURLString:(NSString *)urlString
				   completion:(void (^)(UIImage *))completion {
	if (![NSThread isMainThread]) {
		dispatch_async(dispatch_get_main_queue(), ^{
			[self loadImageForURLString:urlString completion:completion];
		});
		return;
	}
	if (urlString.length == 0) {
		if (completion != nil) {
			completion(nil);
		}
		return;
	}

	UIImage *cachedImage = [self.cache objectForKey:urlString];
	if (cachedImage != nil) {
		if (completion != nil) {
			completion(cachedImage);
		}
		return;
	}

	NSURL *url = [IKURL URLWithString:urlString];
	if (url == nil) {
		if (completion != nil) {
			completion(nil);
		}
		return;
	}

	NSMutableArray *waiting = [self.pending objectForKey:urlString];
	if (waiting) {
		if (completion) [waiting addObject:[completion copy]];
		return;
	}
	waiting = [NSMutableArray array];
	if (completion) [waiting addObject:[completion copy]];
	[self.pending setObject:waiting forKey:urlString];

	[self.requests addOperationWithBlock:^{
		@autoreleasepool {
			NSData *data = [IKTransport dataForURL:url statusCode:NULL usedCurl:NULL error:NULL];
			CGImageSourceRef source = data.length ? CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL) : NULL;
			UIImage *image = nil;
			NSUInteger cost = 0;
			if (source) {
				NSDictionary *options = @{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways: @YES,
					(__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform: @YES,
					(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize: @1024};
				CGImageRef thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)options);
				if (thumbnail) {
					image = [UIImage imageWithCGImage:thumbnail];
					cost = CGImageGetBytesPerRow(thumbnail) * CGImageGetHeight(thumbnail);
					CGImageRelease(thumbnail);
				}
				CFRelease(source);
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				if (image) [self.cache setObject:image forKey:urlString cost:cost];
				[self.pending removeObjectForKey:urlString];
				for (void (^callback)(UIImage *) in waiting) callback(image);
			});
		}
	}];
}

- (void)clearCache {
	[self.cache removeAllObjects];
}

@end
