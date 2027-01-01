#import "IKDialog.h"

#import <objc/runtime.h>

#import "Core/IKDesign.h"
#import "UI/Modern/IKModernPopup.h"

/* UIAlertView does not retain its delegate */
@interface IKAlertDelegate : NSObject <UIAlertViewDelegate>

@property (nonatomic, copy) void (^handler)(NSInteger);
@property (nonatomic, assign) BOOL hasCancel;

@end

@implementation IKAlertDelegate

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
	if (self.handler == nil) {
		return;
	}

	/* the cancel button is index 0 when there is one, the actions follow it */
	NSInteger index = buttonIndex == alertView.cancelButtonIndex ? -1 : buttonIndex - (self.hasCancel ? 1 : 0);
	void (^handler)(NSInteger) = self.handler;
	self.handler = nil;
	handler(index);
}

@end

static char IKAlertDelegateKey;

@implementation IKDialog

+ (void)showTitle:(NSString *)title
		  message:(NSString *)message
		  buttons:(NSArray *)buttons
	  cancelTitle:(NSString *)cancelTitle
		  handler:(void (^)(NSInteger))handler {
	if (buttons.count == 0 && cancelTitle.length == 0) {
		NSLog(@"[IKClient] dialog '%@' has no button and is not shown", title);
		return;
	}

	if ([IKDesign isModern]) {
		[IKModernPopup showTitle:title message:message buttons:buttons cancelTitle:cancelTitle handler:handler];
		return;
	}

	IKAlertDelegate *delegate = [[IKAlertDelegate alloc] init];
	delegate.handler = handler;
	delegate.hasCancel = cancelTitle.length > 0;

	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:title
													message:message
												   delegate:delegate
										  cancelButtonTitle:cancelTitle.length > 0 ? cancelTitle : nil
										  otherButtonTitles:nil];
	for (NSString *button in buttons) {
		[alert addButtonWithTitle:button];
	}
	objc_setAssociatedObject(alert, &IKAlertDelegateKey, delegate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	[alert show];
}

@end
