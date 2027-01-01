#import <UIKit/UIKit.h>

@class IKAppItem;

@interface IKAppDetailHeaderView : UIView

- (void)configureWithApp:(IKAppItem *)app;
- (CGFloat)heightForWidth:(CGFloat)width;
- (void)setInstallTarget:(id)target action:(SEL)action;
- (void)setInstallEnabled:(BOOL)enabled;

@end
