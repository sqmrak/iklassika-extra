#import <UIKit/UIKit.h>

@interface IKModernIconView : UIImageView

- (id)initWithSide:(CGFloat)side;

/* ignore late replies after the row changes its icon url */
- (void)setIconURLString:(NSString *)urlString;

@end
