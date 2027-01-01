#import <UIKit/UIKit.h>

@interface IKDialog : NSObject

/* supply an action or a cancel title. after dismissal the handler gets the action index or -1 for cancel */
+ (void)showTitle:(NSString *)title
		  message:(NSString *)message
		  buttons:(NSArray *)buttons
	  cancelTitle:(NSString *)cancelTitle
		  handler:(void (^)(NSInteger index))handler;

@end
