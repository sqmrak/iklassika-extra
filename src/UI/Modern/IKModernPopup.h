#import <UIKit/UIKit.h>

/* shared screens use IKDialog so the classic theme can show a system alert */
@interface IKModernPopup : UIView

/* the first action is primary. after dismissal the handler gets the selected index or -1 for cancel */
+ (void)showTitle:(NSString *)title
		  message:(NSString *)message
		  buttons:(NSArray *)buttons
	  cancelTitle:(NSString *)cancelTitle
		  handler:(void (^)(NSInteger index))handler;

@end
