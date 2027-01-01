#import <Foundation/Foundation.h>

@interface IKCatalogFilters : NSObject <NSCopying>
@property (nonatomic, copy) NSString *category;
@property (nonatomic, assign) NSInteger ios;
@property (nonatomic, assign) BOOL compatible;
@property (nonatomic, assign) BOOL only64Bit;

- (NSString *)summary;
@end
