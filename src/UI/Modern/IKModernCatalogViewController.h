#import "IKModernViewController.h"
#import "UI/Screens/Catalog/IKCatalogViewController.h"

@interface IKModernCatalogViewController : IKModernViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithKind:(IKCatalogKind)kind;

@end
