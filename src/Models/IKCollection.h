#import <Foundation/Foundation.h>

@interface IKCollection : NSObject

@property (nonatomic, copy, readonly) NSString *name;
/* the list has only the fields shown in a row, /app supplies the rest */
@property (nonatomic, copy, readonly) NSArray *apps;

/* a captive portal can return a successful response without a collection */
+ (IKCollection *)collectionFromHTMLData:(NSData *)data error:(NSError **)error;

@end
