#import <UIKit/UIKit.h>

@interface IKActivityHUD : UIView

+ (IKActivityHUD *)showInView:(UIView *)view text:(NSString *)text;
- (void)setText:(NSString *)text;
- (void)setProgress:(CGFloat)fraction;
- (void)hide;

@end
