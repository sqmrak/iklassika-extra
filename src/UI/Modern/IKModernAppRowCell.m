#import "Core/IKLanguage.h"
#import "IKModernAppRowCell.h"

#import "IKModernIconView.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"

static CGFloat const IKModernRowIconSide = 56.0f;

@interface IKModernAppRowCell ()

@property (nonatomic, strong) IKModernIconView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *categoryLabel;
@property (nonatomic, strong) UILabel *factsLabel;
@property (nonatomic, strong) UIView *separator;

@end

@implementation IKModernAppRowCell

+ (CGFloat)rowHeight {
	return 80.0f;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.backgroundColor = [IKModernTheme backgroundColor];
		self.contentView.backgroundColor = [IKModernTheme backgroundColor];

		self.selectionStyle = UITableViewCellSelectionStyleNone;

		_iconView = [[IKModernIconView alloc] initWithSide:IKModernRowIconSide];
		[self.contentView addSubview:_iconView];

		_titleLabel = [self labelWithFont:[IKModernTheme mediumFontOfSize:16.0f]
									color:[IKModernTheme textColor]];
		[self.contentView addSubview:_titleLabel];

		_categoryLabel = [self labelWithFont:[IKModernTheme regularFontOfSize:13.0f]
									   color:[IKModernTheme secondaryTextColor]];
		[self.contentView addSubview:_categoryLabel];

		_factsLabel = [self labelWithFont:[IKModernTheme regularFontOfSize:12.0f]
									color:[IKModernTheme tertiaryTextColor]];
		[self.contentView addSubview:_factsLabel];

		_separator = [[UIView alloc] initWithFrame:CGRectZero];
		_separator.backgroundColor = [IKModernTheme separatorColor];
		[self.contentView addSubview:_separator];
	}

	return self;
}

- (UILabel *)labelWithFont:(UIFont *)font color:(UIColor *)color {
	UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
	label.backgroundColor = [UIColor clearColor];
	label.font = font;
	label.textColor = color;
	label.numberOfLines = 1;
	label.lineBreakMode = NSLineBreakByTruncatingTail;
	return label;
}

- (void)prepareForReuse {
	[super prepareForReuse];

	[self.contentView.layer removeAnimationForKey:@"ikAppear"];
	self.iconView.transform = CGAffineTransformIdentity;
}

- (void)setHighlighted:(BOOL)highlighted animated:(BOOL)animated {
	[super setHighlighted:highlighted animated:animated];

	[UIView animateWithDuration:animated ? 0.15 : 0.0
						  delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
					 animations:^{
		self.iconView.transform = highlighted ? CGAffineTransformMakeScale(0.92f, 0.92f) : CGAffineTransformIdentity;
	}
					 completion:nil];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	CGFloat height = CGRectGetHeight(self.contentView.bounds);
	CGFloat columnWidth = [IKModernTheme columnWidthForContainerWidth:width];
	CGFloat left = [IKModernTheme columnOriginForContainerWidth:width] + [IKModernTheme margin];
	CGFloat textX = left + IKModernRowIconSide + 12.0f;
	CGFloat textWidth = MAX(0.0f, left + columnWidth - 2.0f * [IKModernTheme margin] - textX);
	CGFloat lineHeight = 18.0f;
	CGFloat textHeight = 22.0f + lineHeight * 2.0f;
	CGFloat top = floorf((height - textHeight) / 2.0f);

	self.iconView.frame = CGRectMake(left, floorf((height - IKModernRowIconSide) / 2.0f),
									 IKModernRowIconSide, IKModernRowIconSide);
	self.titleLabel.frame = CGRectMake(textX, top, textWidth, 22.0f);
	self.categoryLabel.frame = CGRectMake(textX, top + 22.0f, textWidth, lineHeight);
	self.factsLabel.frame = CGRectMake(textX, top + 22.0f + lineHeight, textWidth, lineHeight);

	self.separator.frame = CGRectMake(textX, height - [IKModernTheme hairline],
									  MAX(0.0f, width - textX), [IKModernTheme hairline]);
}

- (UIImageView *)heroIconView {
	return self.iconView;
}

- (void)configureWithApp:(IKAppItem *)app {
	self.titleLabel.text = app.title.length > 0 ? app.title : IKText(@"Без названия");
	self.categoryLabel.text = app.category.length > 0 ? app.category : nil;

	NSMutableArray *facts = [NSMutableArray array];
	if (app.appVersion.length > 0) {
		[facts addObject:app.appVersion];
	}
	if (app.iosVersion.length > 0) {
		[facts addObject:[NSString stringWithFormat:@"iOS %@+", app.iosVersion]];
	}
	if (app.appSize.length > 0) {
		[facts addObject:app.appSize];
	}
	self.factsLabel.text = [facts componentsJoinedByString:@" · "];

	[self.iconView setIconURLString:app.iconURLString];
	[self setNeedsLayout];
}

@end
