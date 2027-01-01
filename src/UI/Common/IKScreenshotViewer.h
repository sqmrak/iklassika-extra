#import <UIKit/UIKit.h>

@interface IKScreenshotViewer : UIViewController
+ (void)showURLs:(NSArray *)urls atIndex:(NSUInteger)index from:(UIViewController *)presenter;
@end
