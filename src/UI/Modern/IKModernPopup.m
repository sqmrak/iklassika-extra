#import "IKModernPopup.h"

#import <QuartzCore/QuartzCore.h>

#import "Core/IKDesign.h"
#import "IKModernTheme.h"
#import "UI/Common/IKTheme.h"

static CGFloat const IKModernPopupMaxWidth = 300.0f;
static CGFloat const IKModernPopupPadding = 22.0f;
static CGFloat const IKModernPopupButtonHeight = 48.0f;

@interface IKModernPopup ()

@property (nonatomic, strong) UIView *card;
@property (nonatomic, copy) void (^handler)(NSInteger);
@property (nonatomic, assign) BOOL finished;

@end

@implementation IKModernPopup

+ (void)showTitle:(NSString *)title
		  message:(NSString *)message
		  buttons:(NSArray *)buttons
	  cancelTitle:(NSString *)cancelTitle
		  handler:(void (^)(NSInteger))handler {
	UIWindow *window = [[UIApplication sharedApplication] keyWindow];
	UIViewController *top = window.rootViewController;
	while (top.presentedViewController != nil) {
		top = top.presentedViewController;
	}
	UIView *host = top.view;
	if (host == nil) {
		NSLog(@"[IKClient] popup '%@' has no window to show in", title);
		if (handler != nil) {
			handler(-1);
		}
		return;
	}

	/* ios 5 and 6 keep the window in portrait coordinates while the controller rotates */
	IKModernPopup *popup = [[IKModernPopup alloc] initWithFrame:host.bounds];
	popup.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	popup.handler = handler;
	[popup buildWithTitle:title message:message buttons:buttons cancelTitle:cancelTitle];
	[host addSubview:popup];
	[popup animateIn];
}

- (void)buildWithTitle:(NSString *)title
			   message:(NSString *)message
			   buttons:(NSArray *)buttons
		   cancelTitle:(NSString *)cancelTitle {
	self.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.0f];

	CGFloat cardWidth = MIN(IKModernPopupMaxWidth, CGRectGetWidth(self.bounds) - 48.0f);
	CGFloat textWidth = cardWidth - 2.0f * IKModernPopupPadding;
	CGFloat y = IKModernPopupPadding - 2.0f;

	self.card = [[UIView alloc] initWithFrame:CGRectZero];
	self.card.backgroundColor = [IKModernTheme isDark] ? [IKModernTheme surfaceColor] : [IKModernTheme backgroundColor];
	self.card.layer.cornerRadius = 14.0f;
	self.card.clipsToBounds = YES;
	self.card.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
								 UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	[self addSubview:self.card];

	if (title.length > 0) {
		UIFont *font = [IKModernTheme mediumFontOfSize:17.0f];
		CGFloat height = ceilf([IKTheme sizeOfText:title font:font size:CGSizeMake(textWidth, 200.0f)
										 lineBreak:NSLineBreakByWordWrapping].height);
		UILabel *label = [self centeredLabelWithText:title font:font color:[IKModernTheme textColor]];
		label.frame = CGRectMake(IKModernPopupPadding, y, textWidth, height);
		[self.card addSubview:label];
		y += height + 8.0f;
	}

	if (message.length > 0) {
		UIFont *font = [IKModernTheme regularFontOfSize:14.0f];
		CGFloat height = ceilf([IKTheme sizeOfText:message font:font size:CGSizeMake(textWidth, 260.0f)
										 lineBreak:NSLineBreakByWordWrapping].height);
		UILabel *label = [self centeredLabelWithText:message font:font color:[IKModernTheme secondaryTextColor]];
		label.frame = CGRectMake(IKModernPopupPadding, y, textWidth, height);
		[self.card addSubview:label];
		y += height + 8.0f;
	}

	y += IKModernPopupPadding - 8.0f;

	for (NSUInteger index = 0; index < buttons.count; index++) {
		id option = [buttons objectAtIndex:index];
		NSDictionary *choice = [option isKindOfClass:[NSDictionary class]] ? option : nil;
		NSString *title = choice ? [choice objectForKey:@"title"] : option;
		BOOL selected = [[choice objectForKey:@"selected"] boolValue];
		UIButton *button = [self buttonWithTitle:title tag:(NSInteger)index
			primary:choice ? selected : index == 0 accent:!choice || selected];
		button.frame = CGRectMake(0, y, cardWidth, IKModernPopupButtonHeight);
		if (choice) {
			button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
			button.contentEdgeInsets = UIEdgeInsetsMake(0, 64, 0, 44);
			UIImage *image = [choice objectForKey:@"image"];
			if ([image isKindOfClass:[UIImage class]]) {
				UIImageView *flag = [[UIImageView alloc] initWithImage:image];
				flag.frame = CGRectMake(20, 14, 30, 20);
				[button addSubview:flag];
			}
			if (selected) {
				button.accessibilityTraits |= UIAccessibilityTraitSelected;
				UILabel *check = [self centeredLabelWithText:@"✓" font:[UIFont boldSystemFontOfSize:18] color:[IKModernTheme accentColor]];
				check.frame = CGRectMake(cardWidth - 44, 0, 32, IKModernPopupButtonHeight);
				[button addSubview:check];
			}
		}
		[self.card addSubview:button];
		y += IKModernPopupButtonHeight;
	}

	if (cancelTitle.length > 0) {
		BOOL only = buttons.count == 0;
		UIButton *button = [self buttonWithTitle:cancelTitle tag:-1 primary:only accent:only];
		button.frame = CGRectMake(0.0f, y, cardWidth, IKModernPopupButtonHeight);
		[self.card addSubview:button];
		y += IKModernPopupButtonHeight;
	}

	self.card.bounds = CGRectMake(0.0f, 0.0f, cardWidth, y);
	self.card.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
}

- (UILabel *)centeredLabelWithText:(NSString *)text font:(UIFont *)font color:(UIColor *)color {
	UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
	label.backgroundColor = [UIColor clearColor];
	label.font = font;
	label.textColor = color;
	label.textAlignment = NSTextAlignmentCenter;
	label.numberOfLines = 0;
	label.lineBreakMode = NSLineBreakByWordWrapping;
	label.text = text;
	return label;
}

- (UIButton *)buttonWithTitle:(NSString *)title tag:(NSInteger)tag primary:(BOOL)primary accent:(BOOL)accent {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.tag = tag;
	button.titleLabel.font = primary ? [IKModernTheme mediumFontOfSize:16.0f] : [IKModernTheme regularFontOfSize:16.0f];
	[button setTitle:title forState:UIControlStateNormal];
	[button setTitleColor:accent ? [IKModernTheme accentColor] : [IKModernTheme secondaryTextColor]
				 forState:UIControlStateNormal];
	[button addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];

	/* the hairline above every button, the first one separates the buttons from the text */
	UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 2000.0f, [IKModernTheme hairline])];
	line.backgroundColor = [IKModernTheme separatorColor];
	line.userInteractionEnabled = NO;
	[button addSubview:line];
	return button;
}

#pragma mark - Animation

- (void)animateIn {
	self.card.alpha = 0.0f;
	self.card.transform = CGAffineTransformMakeScale(0.86f, 0.86f);

	[UIView animateWithDuration:0.2
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseOut
					 animations:^{
		self.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.42f];
		self.card.alpha = 1.0f;
		self.card.transform = CGAffineTransformMakeScale(1.04f, 1.04f);
	}
					 completion:^(BOOL finished) {
		[UIView animateWithDuration:0.12
						 animations:^{
			self.card.transform = CGAffineTransformIdentity;
		}];
	}];
}

- (void)buttonTapped:(UIButton *)button {
	if (self.finished) {
		return;
	}
	self.finished = YES;

	NSInteger index = button.tag;
	void (^handler)(NSInteger) = self.handler;
	self.handler = nil;

	[UIView animateWithDuration:0.16
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseIn
					 animations:^{
		self.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.0f];
		self.card.alpha = 0.0f;
		self.card.transform = CGAffineTransformMakeScale(0.94f, 0.94f);
	}
					 completion:^(BOOL finished) {
		[self removeFromSuperview];
		if (handler != nil) {
			handler(index);
		}
	}];
}

@end
