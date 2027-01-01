#import "IKProgress.h"
#import "Core/IKLanguage.h"
#import "IKListFooterView.h"

#import "Core/IKDesign.h"
#import "IKTheme.h"
#import "UI/Modern/IKModernTheme.h"

@interface IKListFooterView ()

@property (nonatomic, strong) IKSpinner *spinner;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UIButton *retryButton;

@end

@implementation IKListFooterView

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [IKTheme backgroundColor];
		self.autoresizingMask = UIViewAutoresizingFlexibleWidth;

		_spinner = [[IKSpinner alloc] initWithLargeStyle:NO];
		_spinner.frame = CGRectMake(14.0f, 12.0f, 20.0f, 20.0f);

		[self addSubview:_spinner];

		_messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_messageLabel.backgroundColor = [UIColor clearColor];
		_messageLabel.font = [UIFont systemFontOfSize:12.0f];
		_messageLabel.textColor = [IKTheme secondaryTextColor];
		_messageLabel.text = IKText(@"Загрузка…");
		[self addSubview:_messageLabel];

		_retryButton = [UIButton buttonWithType:UIButtonTypeRoundedRect];
		_retryButton.frame = CGRectMake(0.0f, 0.0f, 110.0f, 44.0f);
		[_retryButton setTitle:IKText(@"Повторить") forState:UIControlStateNormal];
		_retryButton.hidden = YES;
		_retryButton.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
		[self addSubview:_retryButton];

		if ([IKDesign isModern]) {
			[self applyModernLook];
		}
	}

	return self;
}

/* the same list footer in the colors of the modern theme: flat retry text instead of the rounded system button */
- (void)applyModernLook {
	self.backgroundColor = [IKModernTheme backgroundColor];

	self.messageLabel.font = [IKModernTheme regularFontOfSize:13.0f];
	self.messageLabel.textColor = [IKModernTheme tertiaryTextColor];

	[self.retryButton removeFromSuperview];
	UIButton *flat = [UIButton buttonWithType:UIButtonTypeCustom];
	flat.titleLabel.font = [IKModernTheme mediumFontOfSize:14.0f];
	[flat setTitle:IKText(@"Повторить") forState:UIControlStateNormal];
	[flat setTitleColor:[IKModernTheme accentColor] forState:UIControlStateNormal];
	flat.hidden = YES;
	flat.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
	[self addSubview:flat];
	self.retryButton = flat;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.bounds);
	BOOL classicLoading = ![IKDesign isModern] && self.retryButton.hidden;
	self.spinner.frame = CGRectMake(classicLoading ? floor((width - 20) / 2) : 14, 12, 20, 20);
	self.messageLabel.hidden = classicLoading;
	self.messageLabel.frame = CGRectMake(40.0f, 0.0f, MAX(0.0f, width - 160.0f), 44.0f);
	self.retryButton.frame = CGRectMake(width - 114.0f, 0.0f, 110.0f, 44.0f);
}

- (void)showLoading {
	[self.spinner startAnimating];
	self.messageLabel.text = IKText(@"Загрузка…");
	self.retryButton.hidden = YES;
	[self setNeedsLayout];
}

- (void)showErrorWithTarget:(id)target action:(SEL)action {
	[self.spinner stopAnimating];
	self.messageLabel.text = IKText(@"Не удалось загрузить");
	self.retryButton.hidden = NO;
	[self setNeedsLayout];
	[self.retryButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
	[self.retryButton addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
}

@end
