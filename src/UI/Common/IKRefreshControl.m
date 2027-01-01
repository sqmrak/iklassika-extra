#import "IKProgress.h"
#import "IKTheme.h"
#import "Core/IKLanguage.h"
#import "IKRefreshControl.h"

#import "Core/IKDesign.h"
#import "UI/Modern/IKModernTheme.h"

static const CGFloat IKRefreshControlHeight = 44.0f;
static const CGFloat IKRefreshControlThreshold = 60.0f;

@interface IKRefreshControl ()

@property (nonatomic, weak) UIScrollView *scrollView;
@property (nonatomic, copy) void (^handler)(void);
@property (nonatomic, strong) IKSpinner *spinner;
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, assign) CGFloat originalTopInset;
@property (nonatomic, assign) BOOL refreshing;

@end

@implementation IKRefreshControl

- (id)initWithScrollView:(UIScrollView *)scrollView handler:(void (^)(void))handler {
	self = [super initWithFrame:CGRectMake(0.0f, -IKRefreshControlHeight,
										   CGRectGetWidth(scrollView.bounds),
										   IKRefreshControlHeight)];
	if (self) {
		_scrollView = scrollView;
		_handler = [handler copy];
		_originalTopInset = scrollView.contentInset.top;

		self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		self.backgroundColor = [UIColor clearColor];
		self.userInteractionEnabled = NO;

		_spinner = [[IKSpinner alloc] initWithLargeStyle:NO];

		[self addSubview:_spinner];

		_label = [[UILabel alloc] initWithFrame:CGRectZero];
		_label.backgroundColor = [UIColor clearColor];
		_label.font = [UIFont systemFontOfSize:12.0f];
		_label.textColor = [IKTheme secondaryTextColor];
		_label.textAlignment = NSTextAlignmentCenter;
		_label.text = IKText(@"Потяните для обновления");
		[self addSubview:_label];

		if ([IKDesign isModern]) {
			_label.font = [IKModernTheme regularFontOfSize:12.0f];
			_label.textColor = [IKModernTheme tertiaryTextColor];
		}

		[scrollView addSubview:self];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.bounds);
	CGFloat height = CGRectGetHeight(self.bounds);

	CGSize labelSize = [self.label.text sizeWithFont:self.label.font];
	CGFloat spacing = 6.0f;
	CGFloat spinnerWidth = 20.0f;
	CGFloat totalWidth = spinnerWidth + spacing + labelSize.width;
	CGFloat startX = MAX(0.0f, (width - totalWidth) / 2.0f);

	self.spinner.frame = CGRectMake(startX, (height - spinnerWidth) / 2.0f,
									spinnerWidth, spinnerWidth);
	self.label.frame = CGRectMake(startX + spinnerWidth + spacing, 0.0f,
								  labelSize.width, height);
}

- (BOOL)isRefreshing {
	return self.refreshing;
}

- (void)setLabelText:(NSString *)text {
	if ([self.label.text isEqualToString:text]) {
		return;
	}

	self.label.text = text;
	[self setNeedsLayout];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (scrollView != self.scrollView || self.refreshing) {
		return;
	}

	if (!scrollView.isDragging) {
		return;
	}

	CGFloat pullDistance = -(scrollView.contentOffset.y + scrollView.contentInset.top);
	if (pullDistance > IKRefreshControlThreshold) {
		[self setLabelText:IKText(@"Отпустите для обновления")];
	} else {
		[self setLabelText:IKText(@"Потяните для обновления")];
	}
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	if (scrollView != self.scrollView || self.refreshing) {
		return;
	}

	CGFloat pullDistance = -(scrollView.contentOffset.y + scrollView.contentInset.top);
	if (pullDistance > IKRefreshControlThreshold) {
		[self beginRefreshing];
	} else {
		[self setLabelText:IKText(@"Потяните для обновления")];
	}
}

- (void)beginRefreshing {
	if (self.refreshing || self.scrollView == nil) {
		return;
	}

	self.refreshing = YES;
	[self setLabelText:IKText(@"Обновление…")];
	[self.spinner startAnimating];

	UIEdgeInsets insets = self.scrollView.contentInset;
	insets.top = self.originalTopInset + IKRefreshControlHeight;
	self.scrollView.contentInset = insets;
	[self.scrollView setContentOffset:CGPointMake(0.0f, -insets.top) animated:YES];

	if (self.handler != nil) {
		self.handler();
	}
}

- (void)endRefreshing {
	if (!self.refreshing) {
		return;
	}

	self.refreshing = NO;
	[self.spinner stopAnimating];
	[self setLabelText:IKText(@"Потяните для обновления")];

	UIScrollView *scrollView = self.scrollView;
	if (scrollView == nil) {
		return;
	}

	[UIView animateWithDuration:0.25
						  delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{
		UIEdgeInsets insets = scrollView.contentInset;
		insets.top = self.originalTopInset;
		scrollView.contentInset = insets;
		scrollView.contentOffset = CGPointMake(0.0f, -self.originalTopInset);
	}
					 completion:nil];
}

@end
