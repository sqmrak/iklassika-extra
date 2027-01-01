#import <UIKit/UIKit.h>

@interface IKModernSettingsCell : UITableViewCell

+ (CGFloat)rowHeight;
- (void)setFlag:(UIImage *)image;

- (void)configureWithTitle:(NSString *)title
					 value:(NSString *)value
				   checked:(BOOL)checked
				   chevron:(BOOL)chevron;

/* configure the row before applying the link color */
- (void)setValueIsLink:(BOOL)isLink;

/* pass nil to clear a reused row */
- (void)setTrailingControl:(UIView *)control;

@end
