#import <UIKit/UIKit.h>

typedef enum {
	IKCatalogKindGames = 0,
	IKCatalogKindApps
} IKCatalogKind;

@interface IKCatalogViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

- (id)initWithKind:(IKCatalogKind)kind;

@end
