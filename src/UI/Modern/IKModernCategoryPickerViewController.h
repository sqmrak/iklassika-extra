#import "UI/Common/IKFilterRows.h"
#import "IKModernViewController.h"

@interface IKModernCategoryPickerViewController : IKModernViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithCategories:(NSArray *)categories
				versions:(NSArray *)versions
				 filters:(IKCatalogFilters *)filters
			  completion:(void (^)(IKCatalogFilters *filters))completion;

@end
