#import <UIKit/UIKit.h>

@interface IKSettingsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic) CGFloat scrollPosition;
@property (nonatomic) CGPoint transitionPoint;
@end
