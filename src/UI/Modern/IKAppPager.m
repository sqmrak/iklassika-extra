#import "IKAppPager.h"

@interface IKAppPager ()

@property (nonatomic, copy) void (^fetcher)(NSInteger, IKAppPageCompletion);
@property (nonatomic, strong) NSMutableArray *mutableItems;
@property (nonatomic, assign) NSInteger nextPage;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, strong) NSError *error;
@property (nonatomic, assign) NSUInteger generation;

@end

@implementation IKAppPager

- (id)initWithFetcher:(void (^)(NSInteger, IKAppPageCompletion))fetcher {
	self = [super init];
	if (self) {
		_fetcher = [fetcher copy];
		_mutableItems = [[NSMutableArray alloc] init];
		_nextPage = 1;
	}

	return self;
}

- (NSArray *)items {
	return self.mutableItems;
}

- (void)notify {
	if (self.didChange != nil) {
		self.didChange();
	}
}

- (void)reset {
	self.generation += 1;
	[self.mutableItems removeAllObjects];
	self.nextPage = 1;
	self.hasMore = NO;
	self.isLoading = NO;
	self.error = nil;
	[self notify];
}

- (void)reload {
	self.generation += 1;
	[self.mutableItems removeAllObjects];
	self.nextPage = 1;
	self.hasMore = YES;
	self.isLoading = NO;
	self.error = nil;
	[self loadMore];
}

- (void)loadMore {
	if (self.isLoading || (self.nextPage > 1 && !self.hasMore)) {
		return;
	}

	NSInteger page = self.nextPage;
	NSUInteger generation = self.generation;
	self.isLoading = YES;
	self.error = nil;
	[self notify];

	__weak IKAppPager *weakSelf = self;
	self.fetcher(page, ^(NSArray *apps, BOOL hasMore, NSError *error) {
		IKAppPager *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.generation) {
			return;
		}

		strongSelf.isLoading = NO;
		if (error != nil) {
			strongSelf.error = error;
			NSLog(@"[IKClient] list page %ld failed: %@", (long)page, [error localizedDescription]);
		} else {
			[strongSelf.mutableItems addObjectsFromArray:apps];
			strongSelf.hasMore = hasMore;
			strongSelf.nextPage = page + 1;
		}

		[strongSelf notify];
	});
}

@end
