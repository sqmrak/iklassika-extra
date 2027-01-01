#import "IKModernViewController.h"

@interface IKModernCategoryPickerViewController : IKModernViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithCategories:(NSArray *)categories
		selectedCategory:(NSString *)selectedCategory
			  completion:(void (^)(NSString *category))completion;

@end
