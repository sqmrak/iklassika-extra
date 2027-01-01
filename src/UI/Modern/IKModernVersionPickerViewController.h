#import "IKModernViewController.h"

@class IKAppItem;

/* cancelling the picker returns nil */
@interface IKModernVersionPickerViewController : IKModernViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithVersions:(NSArray *)versions
		selectedVersion:(IKAppItem *)selectedVersion
			completion:(void (^)(IKAppItem *selected))completion;

@end
