#import "Core/IKLanguage.h"
#import "UI/Common/IKScreenshotViewer.h"
#import "UI/Common/IKTheme.h"
#import "IKScreenshotsCell.h"

#import "Core/IKImageLoader.h"

static CGFloat const IKScreenshotHeight = 120.0f;
static CGFloat const IKScreenshotGap = 10.0f;

@interface IKScreenshotsCell ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, copy) NSArray *shownURLStrings;

@end

@implementation IKScreenshotsCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.backgroundColor = [IKTheme backgroundColor];
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		_scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
		_scrollView.showsHorizontalScrollIndicator = NO;
		_scrollView.scrollsToTop = NO;
		_scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[self.contentView addSubview:_scrollView];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	self.scrollView.frame = CGRectMake(0.0f, 10.0f,
									   CGRectGetWidth(self.contentView.bounds),
									   IKScreenshotHeight);
}

- (void)configureWithURLStrings:(NSArray *)urlStrings {
	if ([urlStrings isEqualToArray:self.shownURLStrings]) {
		return;
	}
	self.shownURLStrings = [urlStrings copy];

	for (UIView *view in [self.scrollView.subviews copy]) {
		[view removeFromSuperview];
	}

	CGFloat x = IKScreenshotGap;
	NSUInteger shotIndex = 0;
	for (NSString *urlString in urlStrings) {
		UIImageView *shot = [[UIImageView alloc] initWithFrame:
							 CGRectMake(x, 0.0f, 90.0f, IKScreenshotHeight)];
		shot.tag = shotIndex++;
		shot.userInteractionEnabled = YES;
		shot.isAccessibilityElement = YES;
		shot.accessibilityLabel = [NSString stringWithFormat:@"%@ %lu", IKText(@"Скриншоты"), (unsigned long)shotIndex];
		shot.accessibilityTraits = UIAccessibilityTraitButton;
		[shot addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(openShot:)]];
		shot.contentMode = UIViewContentModeScaleAspectFill;
		shot.clipsToBounds = YES;
		shot.layer.cornerRadius = 8.0f;
		shot.backgroundColor = [UIColor colorWithWhite:0.9f alpha:1.0f];
		[self.scrollView addSubview:shot];

		__weak IKScreenshotsCell *weakSelf = self;
		__weak UIImageView *weakShot = shot;
		[[IKImageLoader sharedLoader] loadImageForURLString:urlString
												completion:^(UIImage *image) {
			IKScreenshotsCell *strongSelf = weakSelf;
			UIImageView *strongShot = weakShot;
			if (strongSelf == nil || strongShot == nil || image == nil ||
				![strongSelf.shownURLStrings containsObject:urlString]) {
				return;
			}

			strongShot.image = image;
			CGFloat width = image.size.height > 0.0f
				? MIN(220.0f, MAX(90.0f, IKScreenshotHeight * image.size.width / image.size.height))
				: 90.0f;
			CGRect frame = strongShot.frame;
			frame.size.width = width;
			strongShot.frame = frame;
			[strongSelf layoutShots];
		}];

		x += 90.0f + IKScreenshotGap;
	}

	self.scrollView.contentSize = CGSizeMake(x, IKScreenshotHeight);
}

- (void)layoutShots {
	CGFloat x = IKScreenshotGap;
	for (UIView *view in self.scrollView.subviews) {
		CGRect frame = view.frame;
		frame.origin.x = x;
		view.frame = frame;
		x += CGRectGetWidth(frame) + IKScreenshotGap;
	}
	self.scrollView.contentSize = CGSizeMake(x, IKScreenshotHeight);
}

- (void)openShot:(UITapGestureRecognizer *)tap {
	[IKScreenshotViewer showURLs:self.shownURLStrings atIndex:tap.view.tag from:self.presenter];
}

@end
