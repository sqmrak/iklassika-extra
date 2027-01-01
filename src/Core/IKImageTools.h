#import <UIKit/UIKit.h>

@interface IKImageTools : NSObject

+ (UIImage *)roundedImage:(UIImage *)image
					 size:(CGSize)size
			 cornerRadius:(CGFloat)cornerRadius;

+ (UIImage *)placeholderAppIconWithSize:(CGSize)size;

@end
