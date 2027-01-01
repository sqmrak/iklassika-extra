#import <UIKit/UIKit.h>

@interface IKDiscovery : UIView
+ (void)showGroups:(NSArray *)groups authors:(NSArray *)authors inTable:(UITableView *)table owner:(UIViewController *)owner;
+ (UITableViewCell *)games:(NSArray *)apps owner:(UIViewController *)owner;
+ (void)resizeFooter:(UITableView *)table;
@end
