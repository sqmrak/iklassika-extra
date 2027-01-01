#import "IKTheme.h"
#import "IKProgress.h"
#import "Core/IKLanguage.h"
#import "IKActivityHUD.h"

#import <QuartzCore/QuartzCore.h>

#import "Core/IKDesign.h"
#import "UI/Modern/IKModernTheme.h"

@interface IKActivityHUD ()

@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) IKWaveProgress *wave;
@property (nonatomic, strong) UIView *boxView;
@property (nonatomic, strong) IKSpinner *spinner;
@property (nonatomic, strong) UILabel *textLabel;

@end

@implementation IKActivityHUD

+ (IKActivityHUD *)showInView:(UIView *)view text:(NSString *)text {
	IKActivityHUD *hud = [[IKActivityHUD alloc] initWithFrame:view.bounds];
	hud.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	hud.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.18f];
	[hud buildContentsWithText:text];
	[view addSubview:hud];
	if ([IKDesign isModern]) {
		[hud animateModernIn];
	}

	return hud;
}

- (void)buildContentsWithText:(NSString *)text {
	CGFloat boxWidth = [IKDesign isExpressive] ? MIN(310, self.bounds.size.width - 32) : 224;
	CGFloat boxHeight = [IKDesign isExpressive] ? 128 : 100;

	self.boxView = [[UIView alloc] initWithFrame:CGRectMake((CGRectGetWidth(self.bounds) - boxWidth) / 2.0f,
														   (CGRectGetHeight(self.bounds) - boxHeight) / 2.0f,
														   boxWidth, boxHeight)];
	BOOL modern = [IKDesign isModern];
	/* the modern design shows the same card as its dialogs, the classic one keeps the dark translucent box */
	self.boxView.backgroundColor = modern
		? ([IKModernTheme isDark] ? [IKModernTheme surfaceColor] : [IKModernTheme backgroundColor])
		: [UIColor colorWithWhite:0.0f alpha:0.72f];
	self.boxView.layer.cornerRadius = [IKDesign isExpressive] ? 28 : modern ? 14 : 10;
	self.boxView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
									UIViewAutoresizingFlexibleRightMargin |
									UIViewAutoresizingFlexibleTopMargin |
									UIViewAutoresizingFlexibleBottomMargin;
	[self addSubview:self.boxView];

	self.spinner = [[IKSpinner alloc] initWithLargeStyle:YES];
	self.spinner.frame = CGRectMake((boxWidth - 37.0f) / 2.0f, 20.0f, 37.0f, 37.0f);
	[self.spinner startAnimating];
	[self.boxView addSubview:self.spinner];

	self.textLabel = [[UILabel alloc] initWithFrame:CGRectMake(8.0f, 64.0f,
															   boxWidth - 16.0f, 24.0f)];
	self.textLabel.backgroundColor = [UIColor clearColor];
	self.textLabel.font = [UIFont systemFontOfSize:14.0f];
	self.textLabel.textColor = modern ? [IKModernTheme textColor] : [UIColor whiteColor];
	if (modern) {
		self.textLabel.font = [IKModernTheme regularFontOfSize:14.0f];
	}
	self.textLabel.adjustsFontSizeToFitWidth = YES;
	self.textLabel.textAlignment = NSTextAlignmentCenter;
	self.textLabel.text = text.length > 0 ? text : IKText(@"Загрузка…");
	[self.boxView addSubview:self.textLabel];
}

- (void)setProgress:(CGFloat)fraction {
	if ([IKDesign isExpressive]) {
		if (!self.wave) {
			self.wave = [[IKWaveProgress alloc] initWithFrame:CGRectMake(22, 94, self.boxView.bounds.size.width - 44, 14)];
			[self.boxView addSubview:self.wave];
		}
		[self.wave setFraction:fraction failed:NO];
	} else if (!self.progressView) {
		self.progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
		self.progressView.frame = CGRectMake(16, 89, CGRectGetWidth(self.boxView.bounds) - 32, 5);
		self.progressView.progressTintColor = [IKDesign isModern] ? [IKModernTheme accentColor] : [IKTheme accentColor];
		[self.boxView addSubview:self.progressView];
	}
	[self.progressView setProgress:fraction animated:YES];
	if (fraction > 0 && fraction <= 0.9f)
		self.textLabel.text = [NSString stringWithFormat:IKText(@"Загрузка · %.0f%%"), fraction * 100 / 0.9f];
}

- (void)setText:(NSString *)text {
	self.textLabel.text = text.length > 0 ? text : IKText(@"Загрузка…");
}

- (void)animateModernIn {
	self.alpha = 0.0f;
	self.boxView.transform = CGAffineTransformMakeScale(0.9f, 0.9f);
	[UIView animateWithDuration:0.2
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseOut
					 animations:^{
		self.alpha = 1.0f;
		self.boxView.transform = CGAffineTransformIdentity;
	}
					 completion:nil];
}

- (void)hide {
	if (![IKDesign isModern]) {
		[self.spinner stopAnimating];
		[self removeFromSuperview];
		return;
	}

	[UIView animateWithDuration:0.15
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseIn
					 animations:^{
		self.alpha = 0.0f;
		self.boxView.transform = CGAffineTransformMakeScale(0.94f, 0.94f);
	}
					 completion:^(BOOL finished) {
		[self.spinner stopAnimating];
		[self removeFromSuperview];
	}];
}

@end
