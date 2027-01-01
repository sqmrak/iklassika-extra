#import <Foundation/Foundation.h>

@interface IKFeature : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *image;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic) long long collectionID;
+ (NSArray *)itemsInPage:(NSData *)data developers:(BOOL)developers;
@end
