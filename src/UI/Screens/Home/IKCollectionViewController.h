#import <UIKit/UIKit.h>

@interface IKCollectionViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
- (id)initWithCollectionID:(long long)collectionID title:(NSString *)title;
@end
