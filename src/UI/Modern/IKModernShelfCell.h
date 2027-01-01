#import <UIKit/UIKit.h>

@class IKAppItem;
@class IKModernShelfCell;

@protocol IKModernShelfCellDelegate <NSObject>
/* the transition starts at the tapped icon */
- (void)shelfCell:(IKModernShelfCell *)cell didSelectApp:(IKAppItem *)app iconView:(UIView *)iconView;
@end

@interface IKModernShelfCell : UITableViewCell

@property (nonatomic, weak) id<IKModernShelfCellDelegate> shelfDelegate;

+ (CGFloat)rowHeight;

- (void)configureWithApps:(NSArray *)apps;

@end
