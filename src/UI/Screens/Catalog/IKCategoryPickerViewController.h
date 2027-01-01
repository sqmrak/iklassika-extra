#import "UI/Common/IKFilterRows.h"
#import <UIKit/UIKit.h>

@interface IKCategoryPickerViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithCategories:(NSArray *)categories
				versions:(NSArray *)versions
				 filters:(IKCatalogFilters *)filters
			  completion:(void (^)(IKCatalogFilters *filters))completion;

@end
