#import <UIKit/UIKit.h>

@interface IKScreenshotsCell : UITableViewCell

@property (nonatomic, weak) UIViewController *presenter;
- (void)configureWithURLStrings:(NSArray *)urlStrings;

@end
