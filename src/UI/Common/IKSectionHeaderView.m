#import "IKSectionHeaderView.h"

#import "IKTheme.h"

@interface IKSectionHeaderView ()

@property (nonatomic, strong) UILabel *titleLabel;

@end

@implementation IKSectionHeaderView

- (id)initWithTitle:(NSString *)title {
	self = [super initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, [IKTheme sectionHeaderHeight])];
	if (self) {
		self.backgroundColor = [IKTheme sectionHeaderBackgroundColor];

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectMake([IKTheme screenMargin],
															0.0f,
															320.0f - [IKTheme screenMargin] * 2.0f,
															[IKTheme sectionHeaderHeight])];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [IKTheme sectionHeaderFont];
		_titleLabel.textColor = [IKTheme textColor];
		_titleLabel.textAlignment = NSTextAlignmentLeft;
		_titleLabel.adjustsFontSizeToFitWidth = YES;
		_titleLabel.text = title;
		_titleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									   UIViewAutoresizingFlexibleHeight;
		[self addSubview:_titleLabel];

		UIView *topLine = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f,
																  CGRectGetWidth(self.bounds), 1.0f)];
		topLine.backgroundColor = [IKTheme separatorColor];
		topLine.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[self addSubview:topLine];

		UIView *bottomLine = [[UIView alloc] initWithFrame:CGRectMake(0.0f,
																	 CGRectGetHeight(self.bounds) - 1.0f,
																	 CGRectGetWidth(self.bounds), 1.0f)];
		bottomLine.backgroundColor = [IKTheme separatorColor];
		bottomLine.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									  UIViewAutoresizingFlexibleTopMargin;
		[self addSubview:bottomLine];
	}

	return self;
}

@end
