#import "Backend/IKAppInstaller.h"
#import "UI/Common/IKScreenshotViewer.h"
#import "Core/IKLanguage.h"
#import "UI/Common/IKCommentsView.h"
#import "UI/Common/IKEmojiLabel.h"
#import "IKModernAppDetailViewController.h"

#import "Backend/IKAPIClient.h"
#import <QuartzCore/QuartzCore.h>

#import "Core/IKImageLoader.h"
#import "IKModernIconView.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"
#import "UI/Common/IKInstallFlow.h"
#import "UI/Common/IKTheme.h"

static CGFloat const IKModernDetailIconSide = 88.0f;
static CGFloat const IKModernDetailTop = 20.0f;
static CGFloat const IKModernDetailShotHeight = 240.0f;
static CGFloat const IKModernDetailShotDefaultWidth = 135.0f;

@interface IKModernAppDetailViewController ()

@property (nonatomic, strong) IKAppItem *app;
@property (nonatomic, strong) IKCommentsView *comments;
@property (nonatomic, strong) IKInstallFlow *installFlow;
@property (nonatomic, assign) BOOL isLoadingDetail;
@property (nonatomic, assign) BOOL detailLoadFailed;

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) IKModernIconView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *authorLabel;
@property (nonatomic, strong) UILabel *categoryLabel;
@property (nonatomic, strong) UIButton *installButton;
@property (nonatomic, strong) UIView *statsTopLine;
@property (nonatomic, copy) NSArray *statValueLabels;
@property (nonatomic, copy) NSArray *statCaptionLabels;
@property (nonatomic, strong) UILabel *descriptionTitleLabel;
@property (nonatomic, strong) UILabel *descriptionLabel;
@property (nonatomic, strong) UILabel *additionalTitleLabel;
@property (nonatomic, strong) UILabel *additionalLabel;
@property (nonatomic, strong) UILabel *screenshotsTitleLabel;
@property (nonatomic, strong) UIScrollView *screenshotsScroll;
@property (nonatomic, copy) NSArray *shownScreenshotURLs;
@property (nonatomic, assign) BOOL playedIntro;

@end

@implementation IKModernAppDetailViewController

- (id)initWithApp:(IKAppItem *)app {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_app = app;
		_installFlow = [[IKInstallFlow alloc] initWithApp:app presenter:self];
	}

	return self;
}

- (UILabel *)labelWithFont:(UIFont *)font color:(UIColor *)color lines:(NSInteger)lines {
	UILabel *label = [[IKEmojiLabel alloc] initWithFrame:CGRectZero];
	label.backgroundColor = [UIColor clearColor];
	label.font = font;
	label.textColor = color;
	label.numberOfLines = lines;
	label.lineBreakMode = NSLineBreakByTruncatingTail;
	[self.scrollView addSubview:label];
	return label;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:IKText(@"Приложение") forViewController:self];
	[self useFlatBackButton];

	self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
	self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.scrollView.backgroundColor = [IKModernTheme backgroundColor];
	self.scrollView.alwaysBounceVertical = YES;
	self.scrollView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.scrollView];
	self.comments = [[IKCommentsView alloc] initWithAppID:self.app.identifier parent:self];
	[self.scrollView addSubview:self.comments];

	self.iconView = [[IKModernIconView alloc] initWithSide:IKModernDetailIconSide];
	self.iconView.hidden = self.hidesIconUntilRevealed;
	[self.scrollView addSubview:self.iconView];

	self.titleLabel = [self labelWithFont:[IKModernTheme boldFontOfSize:22.0f]
									color:[IKModernTheme textColor] lines:3];
	self.authorLabel = [self labelWithFont:[IKModernTheme regularFontOfSize:14.0f]
									 color:[IKModernTheme secondaryTextColor] lines:1];
	self.categoryLabel = [self labelWithFont:[IKModernTheme regularFontOfSize:13.0f]
									   color:[IKModernTheme tertiaryTextColor] lines:1];

	self.installButton = [IKModernTheme accentButtonWithTitle:IKText(@"Установить")];
	[self.installButton addTarget:self
						   action:@selector(installTapped:)
				 forControlEvents:UIControlEventTouchUpInside];
	[self.scrollView addSubview:self.installButton];

	self.statsTopLine = [[UIView alloc] initWithFrame:CGRectZero];
	self.statsTopLine.backgroundColor = [IKModernTheme separatorColor];
	[self.scrollView addSubview:self.statsTopLine];

	NSMutableArray *values = [NSMutableArray array];
	NSMutableArray *captions = [NSMutableArray array];
	NSArray *captionTexts = [NSArray arrayWithObjects:IKText(@"ВЕРСИЯ"), IKText(@"ТРЕБУЕТСЯ"), IKText(@"РАЗМЕР"), nil];
	for (NSString *caption in captionTexts) {
		UILabel *value = [self labelWithFont:[IKModernTheme mediumFontOfSize:16.0f]
									   color:[IKModernTheme textColor] lines:1];
		value.textAlignment = NSTextAlignmentCenter;
		[values addObject:value];

		UILabel *captionLabel = [self labelWithFont:[IKModernTheme mediumFontOfSize:10.0f]
											  color:[IKModernTheme tertiaryTextColor] lines:1];
		captionLabel.textAlignment = NSTextAlignmentCenter;
		captionLabel.text = caption;
		[captions addObject:captionLabel];
	}
	self.statValueLabels = values;
	self.statCaptionLabels = captions;

	self.descriptionTitleLabel = [self labelWithFont:[IKModernTheme mediumFontOfSize:18.0f]
											   color:[IKModernTheme textColor] lines:1];
	self.descriptionTitleLabel.text = IKText(@"Описание");
	self.descriptionLabel = [self labelWithFont:[IKModernTheme regularFontOfSize:15.0f]
										  color:[IKModernTheme textColor] lines:0];
	self.descriptionLabel.lineBreakMode = NSLineBreakByWordWrapping;
	self.descriptionLabel.userInteractionEnabled = YES;
	[self.descriptionLabel addGestureRecognizer:[[UITapGestureRecognizer alloc]
												 initWithTarget:self action:@selector(descriptionTapped:)]];

	self.additionalTitleLabel = [self labelWithFont:[IKModernTheme mediumFontOfSize:18.0f]
											  color:[IKModernTheme textColor] lines:1];
	self.additionalTitleLabel.text = IKText(@"Дополнительное описание");
	self.additionalLabel = [self labelWithFont:[IKModernTheme regularFontOfSize:15.0f]
										 color:[IKModernTheme textColor] lines:0];
	self.additionalLabel.lineBreakMode = NSLineBreakByWordWrapping;

	self.screenshotsTitleLabel = [self labelWithFont:[IKModernTheme mediumFontOfSize:18.0f]
											   color:[IKModernTheme textColor] lines:1];
	self.screenshotsTitleLabel.text = IKText(@"Скриншоты");
	self.screenshotsTitleLabel.hidden = YES;
	self.screenshotsScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
	self.screenshotsScroll.showsHorizontalScrollIndicator = NO;
	self.screenshotsScroll.scrollsToTop = NO;
	self.screenshotsScroll.hidden = YES;
	[self.scrollView addSubview:self.screenshotsScroll];

	__weak IKModernAppDetailViewController *weakSelf = self;
	self.installFlow.busyHandler = ^(BOOL busy) {
		weakSelf.installButton.enabled = !busy;
	};
	self.installFlow.closeHandler = ^{
		[weakSelf.navigationController popViewControllerAnimated:YES];
	};

	[self applyApp];
	[self loadDetailIfNeeded];
}

#pragma mark - Data

- (void)loadDetailIfNeeded {
	if (self.isLoadingDetail || self.app.identifier <= 0) {
		return;
	}

	self.isLoadingDetail = YES;
	if (!self.app.downloadLink.length) self.installButton.enabled = NO;
	self.detailLoadFailed = NO;
	[self applyApp];

	__weak IKModernAppDetailViewController *weakSelf = self;
	[[IKAPIClient sharedClient] fetchAppDetailWithID:self.app.identifier
										  completion:^(IKAppItem *app, NSError *error) {
		IKModernAppDetailViewController *strongSelf = weakSelf;
		if (strongSelf == nil) {
			return;
		}

		strongSelf.isLoadingDetail = NO;
		if (!strongSelf.app.downloadLink.length) strongSelf.installButton.enabled = YES;
		if (app != nil) {
			strongSelf.app = app;
			strongSelf.installFlow.app = app;
		} else {
			strongSelf.detailLoadFailed = YES;
			NSLog(@"[IKClient] app detail failed: %@", [error localizedDescription]);
		}

		[strongSelf applyApp];
	}];
}

- (NSString *)descriptionText {
	if (self.app.appDescription.length > 0) {
		return self.app.appDescription;
	}
	if (self.isLoadingDetail) {
		return IKText(@"Загрузка описания…");
	}
	if (self.detailLoadFailed) {
		return IKText(@"Не удалось загрузить. Нажмите, чтобы повторить.");
	}

	return IKText(@"Описание отсутствует");
}

- (void)applyApp {
	NSString *action = [IKAppInstaller isDEBURLString:self.app.downloadLink] && ![IKAppInstaller canInstallDEB] ? IKText(@"Скачать DEB") : IKText(@"Установить");
	[self.installButton setTitle:action forState:UIControlStateNormal];
	self.titleLabel.text = self.app.title.length > 0 ? self.app.title : IKText(@"Приложение");
	self.authorLabel.text = self.app.login;
	self.categoryLabel.text = self.app.category;
	[self.iconView setIconURLString:self.app.iconURLString];

	UILabel *requirement = [self.statValueLabels objectAtIndex:1];
	requirement.numberOfLines = self.app.supports64Bit ? 2 : 1;
	NSString *ios = self.app.iosVersion.length ? [NSString stringWithFormat:@"iOS %@+", self.app.iosVersion] : @"—";
	NSArray *values = [NSArray arrayWithObjects:
					   self.app.appVersion.length > 0 ? self.app.appVersion : @"—",
					   self.app.supports64Bit ? [ios stringByAppendingString:@"\n64-bit"] : ios,
					   self.app.appSize.length > 0 ? self.app.appSize : @"—",
					   nil];
	for (NSUInteger index = 0; index < values.count; index++) {
		((UILabel *)[self.statValueLabels objectAtIndex:index]).text = [values objectAtIndex:index];
	}

	BOOL failed = self.app.appDescription.length == 0 && self.detailLoadFailed && !self.isLoadingDetail;
	self.descriptionLabel.text = [self descriptionText];
	self.descriptionLabel.textColor = failed ? [IKModernTheme errorColor]
											 : (self.app.appDescription.length > 0
												? [IKModernTheme textColor] : [IKModernTheme secondaryTextColor]);
	self.additionalLabel.text = self.app.additionalDescription;

	[self rebuildScreenshotsIfNeeded];
	[self.view setNeedsLayout];
}

#pragma mark - Screenshots

/* the strip is rebuilt only when the list of addresses changed, the full record repeats the ones the list item had */
- (void)rebuildScreenshotsIfNeeded {
	NSArray *urls = self.app.screenshotURLStrings;
	if ((urls == nil && self.shownScreenshotURLs == nil) || [urls isEqualToArray:self.shownScreenshotURLs]) {
		return;
	}

	for (UIView *view in [self.screenshotsScroll.subviews copy]) {
		[view removeFromSuperview];
	}
	self.shownScreenshotURLs = urls;

	BOOL has = urls.count > 0;
	self.screenshotsTitleLabel.hidden = !has;
	self.screenshotsScroll.hidden = !has;

	__weak IKModernAppDetailViewController *weakSelf = self;
	NSUInteger shotIndex = 0;
	for (NSString *urlString in urls) {
		UIImageView *shot = [[UIImageView alloc] initWithFrame:CGRectMake(0.0f, 0.0f,
																		  IKModernDetailShotDefaultWidth,
																		  IKModernDetailShotHeight)];
		shot.backgroundColor = [IKModernTheme surfaceColor];
		shot.tag = shotIndex++;
		shot.userInteractionEnabled = YES;
		shot.isAccessibilityElement = YES;
		shot.accessibilityLabel = [NSString stringWithFormat:@"%@ %lu", IKText(@"Скриншоты"), (unsigned long)shotIndex];
		shot.accessibilityTraits = UIAccessibilityTraitButton;
		[shot addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(openShot:)]];
		shot.contentMode = UIViewContentModeScaleAspectFill;
		shot.clipsToBounds = YES;
		shot.layer.cornerRadius = 10.0f;
		shot.layer.borderWidth = [IKModernTheme hairline];
		shot.layer.borderColor = [IKModernTheme separatorColor].CGColor;
		[self.screenshotsScroll addSubview:shot];

		__block BOOL immediate = YES;
		[[IKImageLoader sharedLoader] loadImageForURLString:urlString completion:^(UIImage *image) {
			IKModernAppDetailViewController *strongSelf = weakSelf;
			if (strongSelf == nil || image == nil || image.size.height <= 0.0f ||
				![strongSelf.shownScreenshotURLs containsObject:urlString]) {
				return;
			}

			CGFloat width = IKModernDetailShotHeight * image.size.width / image.size.height;
			CGRect frame = shot.frame;
			frame.size.width = MAX(100.0f, MIN(width, 340.0f));
			shot.frame = frame;
			[IKModernTheme setImage:image onImageView:shot animated:!immediate];
			if (!immediate) {
				[IKModernTheme animateAppearanceOfView:shot delay:0.0 offset:0.0f];
			}
			[strongSelf.view setNeedsLayout];
		}];
		immediate = NO;
	}
}

#pragma mark - Layout

- (CGFloat)heightOfText:(NSString *)text font:(UIFont *)font width:(CGFloat)width {
	return ceilf([IKTheme sizeOfText:text
								font:font
								size:CGSizeMake(width, 10000.0f)
						   lineBreak:NSLineBreakByWordWrapping].height);
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	CGFloat containerWidth = CGRectGetWidth(self.scrollView.bounds);
	CGFloat margin = [IKModernTheme margin];
	CGFloat left = [IKModernTheme columnOriginForContainerWidth:containerWidth] + margin;
	CGFloat width = MAX(0.0f, [IKModernTheme columnWidthForContainerWidth:containerWidth] - 2.0f * margin);
	CGFloat y = IKModernDetailTop;

	self.iconView.frame = CGRectMake(left, y, IKModernDetailIconSide, IKModernDetailIconSide);

	CGFloat textX = left + IKModernDetailIconSide + 14.0f;
	CGFloat textWidth = MAX(0.0f, left + width - textX);
	CGFloat titleHeight = MIN(3.0f * 27.0f,
							  [self heightOfText:self.titleLabel.text font:self.titleLabel.font width:textWidth]);
	self.titleLabel.frame = CGRectMake(textX, y, textWidth, titleHeight);
	self.authorLabel.frame = CGRectMake(textX, CGRectGetMaxY(self.titleLabel.frame) + 4.0f, textWidth, 18.0f);
	self.categoryLabel.frame = CGRectMake(textX, CGRectGetMaxY(self.authorLabel.frame), textWidth, 17.0f);

	y = MAX(CGRectGetMaxY(self.iconView.frame), CGRectGetMaxY(self.categoryLabel.frame)) + 18.0f;
	self.installButton.frame = CGRectMake(left, y, width, 44.0f);
	y = CGRectGetMaxY(self.installButton.frame) + 20.0f;

	self.statsTopLine.frame = CGRectMake(left, y, width, [IKModernTheme hairline]);
	y += 12.0f;
	CGFloat cellWidth = floorf(width / (CGFloat)self.statValueLabels.count);
	for (NSUInteger index = 0; index < self.statValueLabels.count; index++) {
		CGFloat x = left + cellWidth * (CGFloat)index;
		((UILabel *)[self.statCaptionLabels objectAtIndex:index]).frame = CGRectMake(x, y, cellWidth, 14.0f);
		((UILabel *)[self.statValueLabels objectAtIndex:index]).frame = CGRectMake(x, y + 15.0f, cellWidth, index == 1 && self.app.supports64Bit ? 42 : 22);
	}
	y += self.app.supports64Bit ? 77 : 57;

	if (!self.screenshotsScroll.hidden) {
		self.screenshotsTitleLabel.frame = CGRectMake(left, y, width, 24.0f);
		y = CGRectGetMaxY(self.screenshotsTitleLabel.frame) + 10.0f;

		/* the strip runs edge to edge but starts at the column, the shots keep the aspect of their picture */
		CGFloat x = left;
		for (UIView *shot in self.screenshotsScroll.subviews) {
			if (![shot isKindOfClass:[UIImageView class]]) {
				continue;
			}
			CGRect frame = shot.frame;
			frame.origin = CGPointMake(x, 0.0f);
			shot.frame = frame;
			x += CGRectGetWidth(frame) + 10.0f;
		}
		self.screenshotsScroll.frame = CGRectMake(0.0f, y, containerWidth, IKModernDetailShotHeight);
		self.screenshotsScroll.contentSize = CGSizeMake(x - 10.0f + margin, IKModernDetailShotHeight);
		y += IKModernDetailShotHeight + 24.0f;
	}

	self.descriptionTitleLabel.frame = CGRectMake(left, y, width, 24.0f);
	y = CGRectGetMaxY(self.descriptionTitleLabel.frame) + 8.0f;
	CGFloat descriptionHeight = ceil([self.descriptionLabel sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
	self.descriptionLabel.frame = CGRectMake(left, y, width, descriptionHeight);
	y = CGRectGetMaxY(self.descriptionLabel.frame) + 24.0f;

	BOOL hasAdditional = self.additionalLabel.text.length > 0;
	self.additionalTitleLabel.hidden = !hasAdditional;
	self.additionalLabel.hidden = !hasAdditional;
	if (hasAdditional) {
		self.additionalTitleLabel.frame = CGRectMake(left, y, width, 24.0f);
		y = CGRectGetMaxY(self.additionalTitleLabel.frame) + 8.0f;
		CGFloat additionalHeight = ceil([self.additionalLabel sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
		self.additionalLabel.frame = CGRectMake(left, y, width, additionalHeight);
		y = CGRectGetMaxY(self.additionalLabel.frame) + 24.0f;
	}

	CGFloat commentHeight = [self.comments heightForWidth:containerWidth];
	self.comments.frame = CGRectMake(0, y, containerWidth, commentHeight);
	self.scrollView.contentSize = CGSizeMake(containerWidth, y + commentHeight);
}

#pragma mark - Icon flight

- (CGRect)iconFrameInWindow:(UIWindow *)window {
	if (!window || self.iconView.window != window || CGRectIsEmpty(self.iconView.bounds)) {
		return CGRectNull;
	}
	return [self.iconView convertRect:self.iconView.bounds toView:window];
}

- (void)revealIcon {
	self.hidesIconUntilRevealed = NO;
	self.iconView.hidden = NO;
}

#pragma mark - Intro

/* the card builds up from the top: the icon pops, the texts rise one after another */
- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];

	if (self.playedIntro) {
		return;
	}
	self.playedIntro = YES;

	if (!self.hidesIconUntilRevealed) {
		[IKModernTheme popInView:self.iconView delay:0.05];
	}
	NSArray *views = [NSArray arrayWithObjects:self.titleLabel, self.authorLabel, self.categoryLabel,
					  self.installButton, self.statsTopLine, nil];
	NSTimeInterval delay = 0.1;
	for (UIView *view in views) {
		[IKModernTheme animateAppearanceOfView:view delay:delay offset:14.0f];
		delay += 0.05;
	}
	for (UIView *view in self.statValueLabels) {
		[IKModernTheme animateAppearanceOfView:view delay:delay offset:14.0f];
	}
	for (UIView *view in self.statCaptionLabels) {
		[IKModernTheme animateAppearanceOfView:view delay:delay offset:14.0f];
	}
	delay += 0.05;
	[IKModernTheme animateAppearanceOfView:self.descriptionTitleLabel delay:delay offset:14.0f];
	[IKModernTheme animateAppearanceOfView:self.descriptionLabel delay:delay + 0.05 offset:14.0f];
}

#pragma mark - Actions

- (void)installTapped:(id)sender {
	[self.installFlow begin];
}

- (void)descriptionTapped:(UITapGestureRecognizer *)recognizer {
	if (self.app.appDescription.length == 0 && self.detailLoadFailed && !self.isLoadingDetail) {
		[self loadDetailIfNeeded];
	}
}

- (void)openShot:(UITapGestureRecognizer *)tap {
	[IKScreenshotViewer showURLs:self.shownScreenshotURLs atIndex:tap.view.tag from:self];
}

@end
