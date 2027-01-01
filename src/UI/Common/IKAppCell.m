#import "Core/IKLanguage.h"
#import "IKAppCell.h"

#import "Core/IKImageLoader.h"
#import "Core/IKImageTools.h"
#import "IKTheme.h"
#import "Models/IKAppItem.h"

@interface IKAppCell ()

@property (nonatomic, strong) UIImageView *appIconView;
@property (nonatomic, strong) UILabel *appTitleLabel;
@property (nonatomic, copy) NSString *currentIconURLString;

@end

@implementation IKAppCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.backgroundColor = [IKTheme backgroundColor];
		self.accessoryType = UITableViewCellAccessoryDetailDisclosureButton;
		self.selectionStyle = UITableViewCellSelectionStyleBlue;

		_appIconView = [[UIImageView alloc] initWithFrame:CGRectMake(0.0f, 0.0f,
																	[IKTheme iconSize],
																	[IKTheme iconSize])];
		_appIconView.contentMode = UIViewContentModeScaleAspectFill;
		_appIconView.clipsToBounds = NO;
		_appIconView.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_appIconView];

		_appTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_appTitleLabel.backgroundColor = [UIColor clearColor];
		_appTitleLabel.font = [UIFont boldSystemFontOfSize:[IKTheme cellTitleFont].pointSize];
		_appTitleLabel.textColor = [IKTheme textColor];
		_appTitleLabel.highlightedTextColor = [UIColor whiteColor];
		_appTitleLabel.numberOfLines = 1;
		_appTitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self.contentView addSubview:_appTitleLabel];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat iconSize = [IKTheme iconSize];
	CGFloat textX = iconSize + 8.0f;
	CGFloat textWidth = CGRectGetWidth(self.contentView.bounds) - textX - 8.0f;

	self.appIconView.frame = CGRectMake(0.0f, 0.0f, iconSize, iconSize);
	self.appTitleLabel.frame = CGRectMake(textX, 0.0f, MAX(0.0f, textWidth),
										  CGRectGetHeight(self.contentView.bounds));
}

- (void)prepareForReuse {
	[super prepareForReuse];

	self.currentIconURLString = nil;
	self.appTitleLabel.text = nil;
	self.appIconView.image = [IKImageTools placeholderAppIconWithSize:
							  CGSizeMake([IKTheme iconSize], [IKTheme iconSize])];
}

- (void)configureWithApp:(IKAppItem *)app {
	self.appTitleLabel.text = app.title.length > 0 ? app.title : IKText(@"Без названия");
	self.currentIconURLString = app.iconURLString;

	CGSize iconSize = CGSizeMake([IKTheme iconSize], [IKTheme iconSize]);
	self.appIconView.image = [IKImageTools placeholderAppIconWithSize:iconSize];

	if (app.iconURLString.length == 0) {
		return;
	}

	__weak IKAppCell *weakSelf = self;
	[[IKImageLoader sharedLoader] loadImageForURLString:app.iconURLString
											completion:^(UIImage *image) {
		IKAppCell *strongSelf = weakSelf;
		if (strongSelf == nil ||
			![strongSelf.currentIconURLString isEqualToString:app.iconURLString]) {
			return;
		}

		if (image != nil) {
			strongSelf.appIconView.image = image;
		}
	}];

	[self setNeedsLayout];
}

@end
