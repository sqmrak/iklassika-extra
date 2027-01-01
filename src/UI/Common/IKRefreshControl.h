#import <UIKit/UIKit.h>

/* UIRefreshControl first appeared in ios 6 */
@interface IKRefreshControl : UIView

- (id)initWithScrollView:(UIScrollView *)scrollView handler:(void (^)(void))handler;

- (void)scrollViewDidScroll:(UIScrollView *)scrollView;
- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate;

- (void)beginRefreshing;
- (void)endRefreshing;
- (BOOL)isRefreshing;

@end
