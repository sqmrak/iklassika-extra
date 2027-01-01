#import <UIKit/UIKit.h>

@interface IKModernMessageCell : UITableViewCell

+ (CGFloat)rowHeight;

- (void)showLoading:(NSString *)message;
- (void)setMessage:(NSString *)message isError:(BOOL)isError;

@end
