#import <UIKit/UIKit.h>

@class IKAppItem;

@interface IKModernAppRowCell : UITableViewCell

+ (CGFloat)rowHeight;

- (void)configureWithApp:(IKAppItem *)app;

- (UIImageView *)heroIconView;

@end
