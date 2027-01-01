#import <UIKit/UIKit.h>

@interface IKModernSwitch : UIControl

@property (nonatomic, assign, getter=isOn) BOOL on;

- (void)setOn:(BOOL)on animated:(BOOL)animated;

@end
