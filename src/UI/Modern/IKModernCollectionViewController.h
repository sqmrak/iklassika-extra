#import "IKModernViewController.h"

@interface IKModernCollectionViewController : IKModernViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithCollectionID:(long long)collectionID title:(NSString *)title;

@end
