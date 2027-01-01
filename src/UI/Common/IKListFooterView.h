#import <UIKit/UIKit.h>

typedef enum {
	IKListFooterStateLoading = 0,
	IKListFooterStateError
} IKListFooterState;

@interface IKListFooterView : UIView

- (void)showLoading;
- (void)showErrorWithTarget:(id)target action:(SEL)action;

@end
