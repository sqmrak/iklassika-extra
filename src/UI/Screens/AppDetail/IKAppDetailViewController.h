#import <UIKit/UIKit.h>

@class IKAppItem;

@interface IKAppDetailViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithApp:(IKAppItem *)app;

@end
