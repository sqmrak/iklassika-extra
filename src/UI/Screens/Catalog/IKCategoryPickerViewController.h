#import <UIKit/UIKit.h>

@interface IKCategoryPickerViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithCategories:(NSArray *)categories
		selectedCategory:(NSString *)selectedCategory
			  completion:(void (^)(NSString *category))completion;

@end
