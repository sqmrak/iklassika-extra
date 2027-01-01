#import <UIKit/UIKit.h>

@interface IKModernTheme : NSObject

+ (UIColor *)searchTextColor;
+ (UIBarButtonItem *)backButtonForTarget:(id)target action:(SEL)action;

+ (UIColor *)navigationBarSurface;
+ (UIColor *)navigationIndicator;
+ (UIColor *)navigationSelectedIcon;
+ (UIColor *)navigationSelectedLabel;
+ (UIColor *)backgroundColor;
+ (UIColor *)surfaceColor;
+ (UIColor *)groupedPageColor;
+ (UIColor *)groupedRowColor;
+ (UIColor *)textColor;
+ (UIColor *)secondaryTextColor;
+ (UIColor *)tertiaryTextColor;
+ (UIColor *)accentColor;
+ (UIColor *)onAccentColor;
+ (UIColor *)separatorColor;
+ (UIColor *)errorColor;
+ (UIColor *)placeholderTileColor;

+ (BOOL)isDark;
+ (UIScrollViewIndicatorStyle)indicatorStyle;

+ (UIFont *)regularFontOfSize:(CGFloat)size;
+ (UIFont *)mediumFontOfSize:(CGFloat)size;
+ (UIFont *)boldFontOfSize:(CGFloat)size;

+ (CGFloat)margin;
+ (CGFloat)cardRadius;
+ (CGFloat)hairline;

+ (CGFloat)columnWidthForContainerWidth:(CGFloat)width;
+ (CGFloat)columnOriginForContainerWidth:(CGFloat)width;

+ (UIImage *)roundedIcon:(UIImage *)image side:(CGFloat)side;
+ (UIImage *)placeholderIconWithSide:(CGFloat)side;

+ (UIImage *)tintedIconNamed:(NSString *)name color:(UIColor *)color;

+ (UIImage *)solidImageWithColor:(UIColor *)color;

+ (void)styleNavigationBar:(UINavigationBar *)navigationBar;
+ (void)setNavigationTitle:(NSString *)title forViewController:(UIViewController *)viewController;

+ (UIImage *)logoImageWithHeight:(CGFloat)height;

+ (UIImage *)menuImage;

+ (UIControl *)searchFieldControlWithTarget:(id)target action:(SEL)action;

/* match the spacer to the opposite button to keep the title centered */
+ (CGFloat)barButtonWidth;

+ (UIBarButtonItem *)barSpacerForItem:(UIBarButtonItem *)item;

+ (UIBarButtonItem *)flatBarButtonWithTitle:(NSString *)title
									 target:(id)target
									 action:(SEL)action;

+ (UIBarButtonItem *)flatLeftBarButtonWithTitle:(NSString *)title
										 target:(id)target
										 action:(SEL)action;

/* only fade when replacing an image already on screen */
+ (void)setImage:(UIImage *)image onImageView:(UIImageView *)imageView animated:(BOOL)animated;

+ (void)animateAppearanceOfView:(UIView *)view delay:(NSTimeInterval)delay offset:(CGFloat)offset;

+ (void)popInView:(UIView *)view delay:(NSTimeInterval)delay;

+ (void)attachPressFeedbackToControl:(UIControl *)control scale:(CGFloat)scale;

+ (UIButton *)accentButtonWithTitle:(NSString *)title;

@end
