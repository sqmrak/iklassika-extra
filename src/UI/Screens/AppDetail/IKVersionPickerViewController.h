#import <UIKit/UIKit.h>

@class IKAppItem;

@interface IKVersionPickerViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithVersions:(NSArray *)versions
		selectedVersion:(IKAppItem *)selectedVersion
			completion:(void (^)(IKAppItem *selected))completion;

@end
