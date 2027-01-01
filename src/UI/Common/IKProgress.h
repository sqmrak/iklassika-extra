#import <UIKit/UIKit.h>

@interface IKSpinner : UIView
- (instancetype)initWithLargeStyle:(BOOL)large;
- (void)startAnimating;
- (void)stopAnimating;
@end

@interface IKWaveProgress : UIView
- (void)setFraction:(CGFloat)fraction failed:(BOOL)failed;
@end
