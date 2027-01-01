#import <Foundation/Foundation.h>

typedef void (^IKAppPageCompletion)(NSArray *apps, BOOL hasMore, NSError *error);

/* ignore replies from a previous search after a reset or reload */
@interface IKAppPager : NSObject

@property (nonatomic, readonly) NSArray *items;
@property (nonatomic, readonly) BOOL hasMore;
@property (nonatomic, readonly) BOOL isLoading;
@property (nonatomic, readonly) NSError *error;

/* changes arrive on the main queue */
@property (nonatomic, copy) void (^didChange)(void);

/* the fetcher must return each page on the main queue */
- (id)initWithFetcher:(void (^)(NSInteger page, IKAppPageCompletion completion))fetcher;

- (void)reload;

/* ignore requests while loading or after the last page */
- (void)loadMore;

/* invalidate pending replies without starting a new request */
- (void)reset;

@end
