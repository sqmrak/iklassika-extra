#import <UIKit/UIKit.h>

@interface IKTheme : NSObject

+ (UIColor *)backgroundColor;
+ (UIColor *)textColor;
+ (void)styleTableBackground:(UITableView *)table;
+ (UIBarButtonItem *)doneItemForTarget:(id)target action:(SEL)action;
+ (void)styleGlossyButton:(UIButton *)button;
+ (void)styleCell:(UITableViewCell *)cell;
+ (UIColor *)accentColor;
+ (UIColor *)secondaryTextColor;
+ (UIColor *)separatorColor;
+ (UIColor *)sectionHeaderBackgroundColor;

+ (UIFont *)navigationTitleFont;
+ (UIFont *)cellTitleFont;
+ (UIFont *)sectionHeaderFont;

+ (CGFloat)cellHeight;
+ (CGFloat)iconSize;
+ (CGFloat)sectionHeaderHeight;
+ (CGFloat)screenMargin;
+ (CGFloat)detailIconSize;
+ (CGFloat)cornerRadiusForIconSize:(CGFloat)size;

+ (void)styleNavigationBar:(UINavigationBar *)navigationBar;
+ (void)setNavigationTitle:(NSString *)title
		 forViewController:(UIViewController *)viewController;
+ (void)styleTableView:(UITableView *)tableView;

+ (UIBarButtonItem *)barButtonItemWithTitle:(NSString *)title
								  iconName:(NSString *)iconName
									target:(id)target
									action:(SEL)action;

/* ios 6 lacks the newer text measurement methods */
+ (CGSize)sizeOfText:(NSString *)text
				 font:(UIFont *)font
				 size:(CGSize)size
			lineBreak:(NSLineBreakMode)lineBreakMode;

@end
