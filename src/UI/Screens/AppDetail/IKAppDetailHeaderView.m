#import "Backend/IKAppInstaller.h"
#import "Core/IKLanguage.h"
#import "IKAppDetailHeaderView.h"

#import "Core/IKEnvironment.h"
#import "Core/IKImageLoader.h"
#import "Core/IKImageTools.h"
#import "Models/IKAppItem.h"
#import "UI/Common/IKTheme.h"

@interface IKAppDetailHeaderView ()

@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UIButton *installButton;
@property (nonatomic, copy) NSString *currentIconURLString;

- (void)applyInstallButtonStyle;

@end

@implementation IKAppDetailHeaderView

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [IKTheme sectionHeaderBackgroundColor];

		_iconView = [[UIImageView alloc] initWithFrame:CGRectZero];
		_iconView.contentMode = UIViewContentModeScaleAspectFill;
		_iconView.clipsToBounds = YES;
		[self addSubview:_iconView];

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [UIFont boldSystemFontOfSize:[IKEnvironment isIPad] ? 23.0f : 18.0f];
		_titleLabel.textColor = [IKTheme textColor];
		_titleLabel.numberOfLines = 2;
		_titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self addSubview:_titleLabel];

		_metaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_metaLabel.backgroundColor = [UIColor clearColor];
		_metaLabel.font = [UIFont systemFontOfSize:[IKEnvironment isIPad] ? 14.0f : 12.0f];
		_metaLabel.textColor = [IKTheme secondaryTextColor];
		_metaLabel.numberOfLines = 1;
		_metaLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self addSubview:_metaLabel];

		_installButton = [UIButton buttonWithType:UIButtonTypeCustom];
		[_installButton setTitle:IKText(@"Установить") forState:UIControlStateNormal];
		[self applyInstallButtonStyle];
		[self addSubview:_installButton];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat margin = [IKTheme screenMargin];
	CGFloat iconSize = [IKTheme detailIconSize];
	CGFloat textX = margin + iconSize + 14.0f;
	CGFloat textWidth = MAX(0.0f, CGRectGetWidth(self.bounds) - textX - margin);

	self.iconView.frame = CGRectMake(margin, margin, iconSize, iconSize);
	self.iconView.layer.cornerRadius = [IKTheme cornerRadiusForIconSize:iconSize];

	CGFloat titleHeight = [IKEnvironment isIPad] ? 58.0f : 46.0f;
	self.titleLabel.frame = CGRectMake(textX, margin + 1.0f, textWidth, titleHeight);
	self.metaLabel.frame = CGRectMake(textX, CGRectGetMaxY(self.titleLabel.frame) + 2.0f,
									  textWidth, 18.0f);

	CGFloat buttonY = CGRectGetMaxY(self.metaLabel.frame) + 10.0f;
	self.installButton.frame = CGRectMake(textX, buttonY - 5, MIN(textWidth, 142), 44);
}

- (CGFloat)heightForWidth:(CGFloat)width {
	CGFloat margin = [IKTheme screenMargin];
	CGFloat iconSize = [IKTheme detailIconSize];
	CGFloat titleHeight = [IKEnvironment isIPad] ? 58.0f : 46.0f;

	/* keep the bottom edge in sync with layoutSubviews */
	CGFloat installBottom = margin + 1.0f + titleHeight + 2.0f + 18.0f + 10.0f + 34.0f;
	CGFloat iconBottom = margin + iconSize;

	return MAX(installBottom, iconBottom) + margin;
}

- (void)configureWithApp:(IKAppItem *)app {
	[self applyInstallButtonStyle];

	NSString *action = [IKAppInstaller isDEBURLString:app.downloadLink] && ![IKAppInstaller canInstallDEB] ? IKText(@"Скачать DEB") : IKText(@"Установить");
	[self.installButton setTitle:action forState:UIControlStateNormal];
	self.titleLabel.text = app.title.length > 0 ? app.title : IKText(@"Приложение");
	self.metaLabel.text = [app subtitleDisplayText];
	[self setNeedsLayout];

	CGSize iconSize = CGSizeMake([IKTheme detailIconSize], [IKTheme detailIconSize]);
	self.iconView.image = [IKImageTools placeholderAppIconWithSize:iconSize];
	self.currentIconURLString = app.iconURLString;

	if (app.iconURLString.length == 0) {
		return;
	}

	__weak IKAppDetailHeaderView *weakSelf = self;
	[[IKImageLoader sharedLoader] loadImageForURLString:app.iconURLString
											completion:^(UIImage *image) {
		IKAppDetailHeaderView *strongSelf = weakSelf;
		if (strongSelf == nil ||
			![strongSelf.currentIconURLString isEqualToString:app.iconURLString]) {
			return;
		}

		if (image != nil) {
			strongSelf.iconView.image = [IKImageTools roundedImage:image
															 size:iconSize
													 cornerRadius:[IKTheme cornerRadiusForIconSize:iconSize.width]];
		}
	}];
}

- (void)setInstallTarget:(id)target action:(SEL)action {
	[self.installButton removeTarget:nil action:NULL forControlEvents:UIControlEventAllEvents];
	[self.installButton addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
}

- (void)setInstallEnabled:(BOOL)enabled {
	self.installButton.enabled = enabled;
}

- (void)applyInstallButtonStyle {
	[IKTheme styleGlossyButton:self.installButton];
	self.installButton.titleLabel.font = [UIFont boldSystemFontOfSize:15];

}

@end
