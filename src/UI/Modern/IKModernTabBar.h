#import <UIKit/UIKit.h>

@class IKModernTabBar;

@protocol IKModernTabBarDelegate <NSObject>
- (void)tabBar:(IKModernTabBar *)tabBar didSelectIndex:(NSUInteger)index;
@end

@interface IKModernTabBar : UIView

@property (nonatomic, weak) id<IKModernTabBarDelegate> delegate;
@property (nonatomic, assign) NSUInteger selectedIndex;

/* each item has a title and an icon name relative to Icons/ */
- (id)initWithItems:(NSArray *)items;

+ (CGFloat)height;

@end
