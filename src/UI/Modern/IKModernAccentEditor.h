#import <UIKit/UIKit.h>

/* value changes preview the color, touch up commits the final choice */
@interface IKModernAccentEditor : UIControl <UITextFieldDelegate>

@property (nonatomic, assign) float hue;
@property (nonatomic, assign) float saturation;
@property (nonatomic, assign) float brightness;
@property (nonatomic, readonly) CGFloat preferredHeight;
/* the host scrolls the editor above the keyboard while editing hex */
@property (nonatomic, readonly) CGRect editingRect;

@end
