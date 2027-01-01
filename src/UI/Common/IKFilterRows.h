#import <UIKit/UIKit.h>
#import "Models/IKCatalogFilters.h"

@interface IKFilterRows : NSObject
@property (nonatomic, readonly) IKCatalogFilters *filters;
@property (nonatomic, readonly) NSInteger count;

- (id)initWithFilters:(IKCatalogFilters *)filters categories:(NSArray *)categories versions:(NSArray *)versions;
- (NSString *)titleAtRow:(NSInteger)row;
- (BOOL)checkedAtRow:(NSInteger)row;
- (void)selectRow:(NSInteger)row;
@end
