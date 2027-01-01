#import "Core/IKDesign.h"
#import <QuartzCore/QuartzCore.h>
#import "IKModernSettingsCell.h"

#import "IKModernTheme.h"

typedef enum {
	IKModernGlyphCheck = 0,
	IKModernGlyphChevron
} IKModernGlyph;

/* draw both marks because the ios 5 font can lack the glyphs */
@interface IKModernGlyphView : UIView

@property (nonatomic, assign) IKModernGlyph glyph;

@end

@implementation IKModernGlyphView

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [UIColor clearColor];
		self.userInteractionEnabled = NO;
	}

	return self;
}

- (void)drawRect:(CGRect)rect {
	UIBezierPath *path = [UIBezierPath bezierPath];
	CGFloat width = CGRectGetWidth(self.bounds);
	CGFloat height = CGRectGetHeight(self.bounds);

	if (self.glyph == IKModernGlyphCheck) {
		[path moveToPoint:CGPointMake(width * 0.1f, height * 0.55f)];
		[path addLineToPoint:CGPointMake(width * 0.38f, height * 0.85f)];
		[path addLineToPoint:CGPointMake(width * 0.92f, height * 0.15f)];
		[[IKModernTheme accentColor] setStroke];
		path.lineWidth = 2.0f;
	} else {
		[path moveToPoint:CGPointMake(width * 0.25f, height * 0.1f)];
		[path addLineToPoint:CGPointMake(width * 0.8f, height * 0.5f)];
		[path addLineToPoint:CGPointMake(width * 0.25f, height * 0.9f)];
		[[IKModernTheme tertiaryTextColor] setStroke];
		path.lineWidth = 1.5f;
	}

	path.lineCapStyle = kCGLineCapRound;
	path.lineJoinStyle = kCGLineJoinRound;
	[path stroke];
}

@end

@interface IKModernSettingsCell ()
@property (nonatomic, strong) UIImageView *flagView;

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) IKModernGlyphView *glyphView;
@property (nonatomic, strong) UIView *trailingControl;
@property (nonatomic, strong) UIView *separator;

@end

@implementation IKModernSettingsCell

+ (CGFloat)rowHeight {
	return [IKDesign isExpressive] ? 56 : 48;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		// ios 7 and later paint a new cell white, it shows around the rounded rows
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [IKModernTheme groupedRowColor];

		self.selectionStyle = UITableViewCellSelectionStyleNone;

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [IKModernTheme regularFontOfSize:16.0f];
		_titleLabel.textColor = [IKModernTheme textColor];
		_titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self.contentView addSubview:_titleLabel];

		_valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_valueLabel.backgroundColor = [UIColor clearColor];
		_valueLabel.font = [IKModernTheme regularFontOfSize:15.0f];
		_valueLabel.textColor = [IKModernTheme secondaryTextColor];
		_valueLabel.textAlignment = NSTextAlignmentRight;
		_valueLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self.contentView addSubview:_valueLabel];

		_glyphView = [[IKModernGlyphView alloc] initWithFrame:CGRectZero];
		_glyphView.hidden = YES;
		[self.contentView addSubview:_glyphView];

		_separator = [[UIView alloc] initWithFrame:CGRectZero];
		_separator.backgroundColor = [IKModernTheme separatorColor];
		[self.contentView addSubview:_separator];
	}

	return self;
}

- (void)prepareForReuse {
	[super prepareForReuse];

	[self setTrailingControl:nil];
}

- (void)configureWithTitle:(NSString *)title
					 value:(NSString *)value
				   checked:(BOOL)checked
				   chevron:(BOOL)chevron {
	if ([IKDesign isExpressive]) {
		self.contentView.layer.cornerRadius = checked ? 24 : 10;
		self.contentView.backgroundColor = checked ? [IKModernTheme accentColor] : [IKModernTheme groupedRowColor];
		self.titleLabel.textColor = checked ? [IKModernTheme onAccentColor] : [IKModernTheme textColor];
		self.separator.hidden = YES;
		self.accessibilityTraits = checked ? UIAccessibilityTraitSelected : UIAccessibilityTraitNone;
	}
	self.titleLabel.text = title;
	self.valueLabel.text = value;
	self.valueLabel.textColor = [IKModernTheme secondaryTextColor];

	self.glyphView.hidden = !((checked && ![IKDesign isExpressive]) || chevron);
	self.glyphView.glyph = checked ? IKModernGlyphCheck : IKModernGlyphChevron;
	[self.glyphView setNeedsDisplay];
	[self setNeedsLayout];
}

- (void)setFlag:(UIImage *)image {
	if (image && !self.flagView) {
		self.flagView = [[UIImageView alloc] initWithFrame:CGRectZero];
		[self.contentView addSubview:self.flagView];
	}
	self.flagView.image = image;
	[self setNeedsLayout];
}

- (void)setValueIsLink:(BOOL)isLink {
	self.valueLabel.textColor = isLink ? [IKModernTheme accentColor] : [IKModernTheme secondaryTextColor];
}

- (void)setTrailingControl:(UIView *)control {
	[self.trailingControl removeFromSuperview];
	_trailingControl = control;
	if (control != nil) {
		[self.contentView addSubview:control];
	}
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	if ([IKDesign isExpressive]) {
		self.contentView.frame = CGRectInset(self.bounds, 10, 2);
	}
	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	CGFloat height = CGRectGetHeight(self.contentView.bounds);
	CGFloat left = [IKModernTheme columnOriginForContainerWidth:width] + [IKModernTheme margin];
	CGFloat right = left + [IKModernTheme columnWidthForContainerWidth:width]
		- 2.0f * [IKModernTheme margin];

	if (self.flagView.image) {
		self.flagView.frame = CGRectMake(left, floor((height - 20) / 2), 30, 20);
		left += 42;
	}
	CGFloat trailing = right;
	if (self.trailingControl != nil) {
		CGSize size = self.trailingControl.frame.size;
		self.trailingControl.frame = CGRectMake(right - size.width,
												floorf((height - size.height) / 2.0f),
												size.width, size.height);
		trailing = CGRectGetMinX(self.trailingControl.frame) - 10.0f;
	} else if (!self.glyphView.hidden) {
		self.glyphView.frame = CGRectMake(right - 14.0f, floorf((height - 18.0f) / 2.0f), 14.0f, 18.0f);
		trailing = CGRectGetMinX(self.glyphView.frame) - 8.0f;
	}

	CGFloat valueWidth = 0.0f;
	if (self.valueLabel.text.length > 0) {
		valueWidth = MIN(ceilf([self.valueLabel.text sizeWithFont:self.valueLabel.font].width),
						 MAX(0.0f, (trailing - left) * 0.6f));
	}
	self.valueLabel.frame = CGRectMake(trailing - valueWidth, 0.0f, valueWidth, height);
	self.titleLabel.frame = CGRectMake(left, 0.0f,
									   MAX(0.0f, trailing - valueWidth - 10.0f - left), height);

	self.separator.frame = CGRectMake(left, height - [IKModernTheme hairline],
									  MAX(0.0f, width - left), [IKModernTheme hairline]);
}

@end
