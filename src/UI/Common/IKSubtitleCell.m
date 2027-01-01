#import "Core/IKLanguage.h"
#import "IKSubtitleCell.h"

#import "IKTheme.h"

@interface IKSubtitleCell ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;

@end

@implementation IKSubtitleCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.backgroundColor = [IKTheme backgroundColor];
		self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
		self.selectionStyle = UITableViewCellSelectionStyleBlue;

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [UIFont boldSystemFontOfSize:15.0f];
		_titleLabel.textColor = [IKTheme textColor];
		[self.contentView addSubview:_titleLabel];

		_subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_subtitleLabel.backgroundColor = [UIColor clearColor];
		_subtitleLabel.font = [UIFont systemFontOfSize:12.0f];
		_subtitleLabel.textColor = [IKTheme secondaryTextColor];
		_subtitleLabel.numberOfLines = 2;
		_subtitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self.contentView addSubview:_subtitleLabel];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.contentView.bounds) - 16.0f;
	self.titleLabel.frame = CGRectMake(10.0f, 7.0f, width, 20.0f);
	self.subtitleLabel.frame = CGRectMake(10.0f, 27.0f, width, 32.0f);
}

- (void)configureWithTitle:(NSString *)title subtitle:(NSString *)subtitle {
	self.titleLabel.text = title;
	self.subtitleLabel.text = subtitle.length > 0 ? subtitle : IKText(@"Нет данных");
}

@end
