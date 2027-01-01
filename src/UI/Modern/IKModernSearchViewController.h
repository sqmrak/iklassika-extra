#import "IKModernViewController.h"

/* the root controller switches tabs before presenting the keyboard */
extern NSString *const IKModernOpenSearchNotification;

@interface IKModernSearchViewController : IKModernViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>

/* the search tab may not have loaded its view yet */
- (void)focusSearchField;

@end
