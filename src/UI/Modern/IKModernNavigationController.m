#import "IKModernNavigationController.h"
#import "IKModernTheme.h"

#import <QuartzCore/QuartzCore.h>
#import <math.h>

#import "IKModernAppDetailViewController.h"
#import "Models/IKAppItem.h"

static NSTimeInterval const IKModernTransitionDuration = 0.32;
/* a swipe that starts closer to the left edge than this goes back */
static CGFloat const IKModernEdgeWidth = 28.0f;

@interface IKModernNavigationController () <UIGestureRecognizerDelegate>

/* fade the card behind the moving icon */
@property (nonatomic, assign) BOOL fadeNextPush;

@end

@implementation IKModernNavigationController

- (void)viewDidLoad {
	[super viewDidLoad];

	/* the system back swipe of ios 7 would play its own transition next to ours */
	if ([self respondsToSelector:@selector(interactivePopGestureRecognizer)]) {
		self.interactivePopGestureRecognizer.enabled = NO;
	}

	UIPanGestureRecognizer *edgeSwipe = [[UIPanGestureRecognizer alloc] initWithTarget:self
																				action:@selector(edgeSwiped:)];
	edgeSwipe.delegate = self;
	edgeSwipe.maximumNumberOfTouches = 1;
	[self.view addGestureRecognizer:edgeSwipe];
}

#pragma mark - Transitions

- (void)playTransitionWithType:(NSString *)type subtype:(NSString *)subtype {
	CATransition *transition = [CATransition animation];
	transition.type = type;
	transition.subtype = subtype;
	transition.duration = IKModernTransitionDuration;
	transition.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
	[self.view.layer addAnimation:transition forKey:@"ikNavigation"];
}

- (void)pushViewController:(UIViewController *)viewController animated:(BOOL)animated {
	if (animated) {
		if (self.fadeNextPush) {
			[self playTransitionWithType:kCATransitionFade subtype:nil];
		} else {
			[self playTransitionWithType:kCATransitionMoveIn subtype:kCATransitionFromRight];
		}
	}
	self.fadeNextPush = NO;

	[super pushViewController:viewController animated:NO];
}

- (UIViewController *)popViewControllerAnimated:(BOOL)animated {
	if (animated && self.viewControllers.count > 1) {
		[self playTransitionWithType:kCATransitionReveal subtype:kCATransitionFromLeft];
	}

	return [super popViewControllerAnimated:NO];
}

- (NSArray *)popToViewController:(UIViewController *)viewController animated:(BOOL)animated {
	if (animated && self.topViewController != viewController) {
		[self playTransitionWithType:kCATransitionReveal subtype:kCATransitionFromLeft];
	}

	return [super popToViewController:viewController animated:NO];
}

- (NSArray *)popToRootViewControllerAnimated:(BOOL)animated {
	if (animated && self.viewControllers.count > 1) {
		[self playTransitionWithType:kCATransitionReveal subtype:kCATransitionFromLeft];
	}

	return [super popToRootViewControllerAnimated:NO];
}

#pragma mark - Edge swipe

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch {
	return self.viewControllers.count > 1 && [touch locationInView:self.view].x <= IKModernEdgeWidth;
}

/* the swipe does not follow the finger, a far or fast enough one pops once it ends */
- (void)edgeSwiped:(UIPanGestureRecognizer *)recognizer {
	if (recognizer.state != UIGestureRecognizerStateEnded) {
		return;
	}

	CGPoint translation = [recognizer translationInView:self.view];
	CGPoint velocity = [recognizer velocityInView:self.view];
	if (translation.x > 70.0f || velocity.x > 500.0f) {
		[self popViewControllerAnimated:YES];
	}
}

#pragma mark - App card

+ (void)pushDetailForApp:(IKAppItem *)app
			fromIconView:(UIView *)iconView
			inNavigation:(UINavigationController *)navigation {
	IKModernAppDetailViewController *detail = [[IKModernAppDetailViewController alloc] initWithApp:app];

	UIImage *image = [iconView isKindOfClass:[UIImageView class]] ? ((UIImageView *)iconView).image : nil;
	UIWindow *window = navigation.view.window;
	BOOL canFly = image != nil && window != nil && iconView.superview != nil &&
		[navigation isKindOfClass:[IKModernNavigationController class]];
	if (!canFly) {
		[navigation pushViewController:detail animated:YES];
		return;
	}

	CGRect start = [iconView convertRect:iconView.bounds toView:window];
	CGPoint origin = [iconView convertPoint:CGPointZero toView:window];
	CGPoint right = [iconView convertPoint:CGPointMake(1.0f, 0.0f) toView:window];
	CGFloat angle = atan2f(right.y - origin.y, right.x - origin.x);
	detail.hidesIconUntilRevealed = YES;
	((IKModernNavigationController *)navigation).fadeNextPush = YES;
	[navigation pushViewController:detail animated:YES];

	[navigation.view layoutIfNeeded];
	[detail.view layoutIfNeeded];
	CGRect target = [detail iconFrameInWindow:window];
	if (CGRectIsNull(target) || CGRectIsEmpty(target)) {
		[detail revealIcon];
		return;
	}

	UIImage *rounded = [IKModernTheme roundedIcon:image side:CGRectGetWidth(target)];
	UIImageView *flier = [[UIImageView alloc] initWithImage:rounded];
	flier.bounds = CGRectMake(0.0f, 0.0f, CGRectGetWidth(start), CGRectGetHeight(start));
	flier.center = CGPointMake(CGRectGetMidX(start), CGRectGetMidY(start));
	flier.transform = CGAffineTransformMakeRotation(angle);
	[window addSubview:flier];

	[UIView animateWithDuration:IKModernTransitionDuration
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseInOut
					 animations:^{
		flier.bounds = CGRectMake(0.0f, 0.0f, CGRectGetWidth(target), CGRectGetHeight(target));
		flier.center = CGPointMake(CGRectGetMidX(target), CGRectGetMidY(target));
	}
					 completion:^(BOOL finished) {
		[detail revealIcon];
		[flier removeFromSuperview];
	}];
}

@end
