#import <Foundation/Foundation.h>

@class IKAppItem;
@class IKCollection;
@class IKCatalogFilters;

/* requests run off the main thread, completions return on the main queue */
@interface IKAPIClient : NSObject

+ (IKAPIClient *)sharedClient;

/* the catalog page is filtered by the ios version */
- (void)fetchAppsOfType:(NSString *)appType
			   filters:(IKCatalogFilters *)filters
				 search:(NSString *)search
				   page:(NSInteger)page
			 completion:(void (^)(NSArray *apps, BOOL hasMore, NSError *error))completion;

- (void)fetchTopDailyWithCompletion:(void (^)(NSArray *apps, NSError *error))completion;

- (void)fetchTopWeekWithCompletion:(void (^)(NSArray *apps, NSError *error))completion;

- (void)fetchGamesOfTheDayWithCompletion:(void (^)(NSArray *apps, NSError *error))completion;

- (void)fetchAppsOfTheDayWithCompletion:(void (^)(NSArray *apps, NSError *error))completion;

- (void)fetchFiltersForType:(NSString *)appType
					completion:(void (^)(NSArray *categories, NSArray *versions, NSError *error))completion;

/* cached previews leave out temporary download links */
- (IKAppItem *)previewForApp:(IKAppItem *)app;

- (void)fetchAppDetailWithID:(NSInteger)appID
				  completion:(void (^)(IKAppItem *app, NSError *error))completion;

/* the site omits the current version, so an empty list is valid */
- (void)fetchVersionsForAppWithID:(NSInteger)appID
					   completion:(void (^)(NSArray *versions, NSError *error))completion;

- (void)fetchComments:(NSInteger)identifier completion:(void (^)(NSArray *, NSError *))completion;
- (void)fetchDirectory:(BOOL)developers page:(NSUInteger)page completion:(void (^)(NSArray *, BOOL, NSError *))completion;
- (void)fetchAuthor:(NSString *)name completion:(void (^)(IKCollection *, NSArray *, NSError *))completion;
/* the home page supplies slides, collections and developers in one request */
- (void)fetchSlidesWithCompletion:(void (^)(NSArray *slides, NSArray *groups, NSArray *authors, NSError *error))completion;

/* collections come from catalog.php */
- (void)fetchCollectionWithID:(long long)collectionID
				   completion:(void (^)(IKCollection *collection, NSError *error))completion;

- (void)runDiagnosticRequestWithPath:(NSString *)path
						  completion:(void (^)(NSString *summary, NSError *error))completion;

@end
