#import <UIKit/UIKit.h>

@interface IKCommentsView : UIView
- (instancetype)initWithAppID:(NSInteger)identifier parent:(UIViewController *)parent;
- (CGFloat)heightForWidth:(CGFloat)width;
@end
