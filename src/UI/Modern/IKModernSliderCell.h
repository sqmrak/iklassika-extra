#import <UIKit/UIKit.h>

@class IKSlide;
@class IKModernSliderCell;

@protocol IKModernSliderCellDelegate <NSObject>
- (void)sliderCell:(IKModernSliderCell *)cell didSelectSlide:(IKSlide *)slide;
@end

@interface IKModernSliderCell : UITableViewCell

@property (nonatomic, weak) id<IKModernSliderCellDelegate> sliderDelegate;

+ (CGFloat)rowHeight;

/* reusing the slide array preserves the current page on reload */
- (void)configureWithSlides:(NSArray *)slides;

@end
