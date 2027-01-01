#import <UIKit/UIKit.h>

@interface IKImageLoader : NSObject

+ (IKImageLoader *)sharedLoader;

- (void)loadImageForURLString:(NSString *)urlString
				   completion:(void (^)(UIImage *image))completion;

- (void)clearCache;

@end
