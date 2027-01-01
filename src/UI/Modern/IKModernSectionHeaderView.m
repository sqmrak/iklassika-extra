#import "Core/IKDesign.h"
#import "IKModernSectionHeaderView.h"

#import "IKModernTheme.h"

@interface IKModernSectionHeaderView ()

@property (nonatomic, strong) UILabel *titleLabel;

@end

@implementation IKModernSectionHeaderView

+ (CGFloat)height {
	return 44.0f;
}

- (id)initWithTitle:(NSString *)title backgroundColor:(UIColor *)backgroundColor largeFont:(BOOL)largeFont {
	self = [super initWithFrame:CGRectZero];
	if (self) {
		self.backgroundColor = backgroundColor;

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = largeFont ? [IKModernTheme mediumFontOfSize:20.0f]
									 : [IKModernTheme mediumFontOfSize:13.0f];
		_titleLabel.textColor = largeFont ? [IKModernTheme textColor] : [IKModernTheme secondaryTextColor];
		if ([IKDesign isExpressive]) {
			_titleLabel.font = [IKModernTheme boldFontOfSize:largeFont ? 22 : 16];
			_titleLabel.textColor = [IKModernTheme accentColor];
		}
		_titleLabel.textAlignment = NSTextAlignmentCenter;
		_titleLabel.adjustsFontSizeToFitWidth = YES;
		_titleLabel.text = title;
		[self addSubview:_titleLabel];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.bounds);
	CGFloat left = [IKModernTheme columnOriginForContainerWidth:width] + [IKModernTheme margin];
	CGFloat labelWidth = MAX(0.0f, [IKModernTheme columnWidthForContainerWidth:width]
							 - 2.0f * [IKModernTheme margin]);
	self.titleLabel.frame = CGRectMake(left, 12.0f, labelWidth, CGRectGetHeight(self.bounds) - 16.0f);
}

@end
