#import "UI/Common/IKTheme.h"
#import "Core/IKLanguage.h"
#import "Core/IKDesign.h"
#import <QuartzCore/QuartzCore.h>
#import "IKModernSliderCell.h"

#import <QuartzCore/QuartzCore.h>

#import "Core/IKImageLoader.h"
#import "Core/IKDesign.h"
#import "IKModernTheme.h"
#import "Models/IKSlide.h"

static CGFloat const IKModernSlideMediaHeight = 150.0f;

@interface IKModernPageDots : UIView

@property (nonatomic, assign) NSUInteger count;
@property (nonatomic, assign) NSUInteger current;

@end

@implementation IKModernPageDots

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [UIColor clearColor];
		self.userInteractionEnabled = NO;
	}

	return self;
}

- (void)setCurrent:(NSUInteger)current {
	if (_current == current) {
		return;
	}
	_current = current;
	[self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
	if (self.count == 0) {
		return;
	}

	CGFloat dot = 6.0f;
	CGFloat bar = 28.0f;
	CGFloat gap = 10.0f;
	CGFloat total = bar + (CGFloat)(self.count - 1) * (dot + gap);
	CGFloat x = floorf((CGRectGetWidth(self.bounds) - total) / 2.0f);
	CGFloat y = floorf((CGRectGetHeight(self.bounds) - dot) / 2.0f);
	BOOL dark = [IKDesign isDark];

	for (NSUInteger index = 0; index < self.count; index++) {
		BOOL active = index == self.current;
		CGFloat width = active ? bar : dot;
		UIColor *color = active
			? (dark ? [UIColor colorWithWhite:0.45f alpha:1.0f] : [UIColor colorWithWhite:0.78f alpha:1.0f])
			: (dark ? [UIColor colorWithWhite:0.25f alpha:1.0f] : [UIColor colorWithWhite:0.85f alpha:1.0f]);
		[color setFill];
		[[UIBezierPath bezierPathWithRoundedRect:CGRectMake(x, y, width, dot) cornerRadius:dot / 2.0f] fill];
		x += width + gap;
	}
}

@end

@interface IKModernGradientView : UIView
@end

@implementation IKModernGradientView

+ (Class)layerClass {
	return [CAGradientLayer class];
}

@end

@interface IKModernSlideView : UIView

@property (nonatomic, strong) IKSlide *slide;
@property (nonatomic, strong) IKModernGradientView *gradient;
@property (nonatomic, strong) UIImageView *backgroundView;
@property (nonatomic, strong) UIImageView *mediaView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *button;

- (id)initWithSlide:(IKSlide *)slide target:(id)target action:(SEL)action;

@end

@implementation IKModernSlideView

- (id)initWithSlide:(IKSlide *)slide target:(id)target action:(SEL)action {
	self = [super initWithFrame:CGRectZero];
	if (self) {
		_slide = slide;
		self.clipsToBounds = YES;
		BOOL classic = ![IKDesign isModern];
		BOOL dark = [IKDesign isDark];

		_gradient = [[IKModernGradientView alloc] initWithFrame:CGRectZero];
		CAGradientLayer *layer = (CAGradientLayer *)_gradient.layer;
		layer.startPoint = CGPointMake(0, 0.25);
		layer.endPoint = CGPointMake(1, 0.75);
		layer.colors = dark
			? [NSArray arrayWithObjects:(id)[UIColor colorWithWhite:0.14f alpha:1.0f].CGColor,
									   (id)[UIColor colorWithWhite:0.09f alpha:1.0f].CGColor, nil]
			: [NSArray arrayWithObjects:(id)[UIColor colorWithWhite:0.96f alpha:1.0f].CGColor,
									   (id)[UIColor colorWithWhite:0.93f alpha:1.0f].CGColor, nil];
		[self addSubview:_gradient];

		_backgroundView = [[UIImageView alloc] initWithFrame:CGRectZero];
		_backgroundView.contentMode = UIViewContentModeScaleAspectFill;
		_backgroundView.clipsToBounds = YES;
		_backgroundView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		[self addSubview:_backgroundView];

		if (dark) {
			/* the blurred pictures of the site are pale, a dark veil keeps them from glaring in the dark theme */
			UIView *veil = [[UIView alloc] initWithFrame:CGRectZero];
			veil.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.6f];
			veil.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
			[self addSubview:veil];
		}

		_mediaView = [[UIImageView alloc] initWithFrame:CGRectZero];
		_mediaView.contentMode = UIViewContentModeScaleAspectFit;
		[self addSubview:_mediaView];

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = classic ? [UIFont boldSystemFontOfSize:20.0f] : [IKModernTheme mediumFontOfSize:21.0f];
		_titleLabel.textColor = classic ? [IKTheme textColor] : [IKModernTheme textColor];
		_titleLabel.textAlignment = NSTextAlignmentCenter;
		_titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		_titleLabel.text = slide.title;
		[self addSubview:_titleLabel];

		if (slide.link != IKSlideLinkNone) {
			NSString *title = slide.buttonTitle.length > 0 ? slide.buttonTitle : IKText(@"Смотреть");
			if (classic) {
				_button = [UIButton buttonWithType:UIButtonTypeCustom];
				[_button setTitle:title forState:UIControlStateNormal];
				[IKTheme styleGlossyButton:_button];
			} else {
				_button = [IKModernTheme accentButtonWithTitle:title];
			}
			[_button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
			[self addSubview:_button];
		}

		[self loadImages];
	}

	return self;
}

/* sample both halves of the artwork until the site supplies a blurred background */
- (void)applyArtworkGradient:(UIImage *)image {
	if (!image.CGImage || _backgroundView.image) return;
	unsigned char pixels[8] = {0};
	CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
	CGContextRef context = CGBitmapContextCreate(pixels, 2, 1, 8, 8, space,
		kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
	CGColorSpaceRelease(space);
	if (!context) return;
	CGContextSetInterpolationQuality(context, kCGInterpolationHigh);
	CGContextDrawImage(context, CGRectMake(0, 0, 2, 1), image.CGImage);
	CGContextRelease(context);

	NSMutableArray *colors = [NSMutableArray arrayWithCapacity:2];
	for (int i = 0; i < 8; i += 4) {
		CGFloat weight = i ? 0.26f : 0.17f;
		CGFloat base = 0.96f - weight * pixels[i + 3] / 255.0f;
		UIColor *color = [UIColor colorWithRed:base + weight * pixels[i] / 255.0f
										 green:base + weight * pixels[i + 1] / 255.0f
										  blue:base + weight * pixels[i + 2] / 255.0f alpha:1];
		[colors addObject:(id)color.CGColor];
	}
	((CAGradientLayer *)_gradient.layer).colors = colors;
}

- (void)loadImages {
	__weak IKModernSlideView *weakSelf = self;
	IKSlide *slide = self.slide;

	/* a picture that is already in the cache arrives inside the call and is shown at once, a downloaded one fades in */
	__block BOOL immediate = YES;
	if (slide.backgroundURLString.length > 0) {
		[[IKImageLoader sharedLoader] loadImageForURLString:slide.backgroundURLString
												completion:^(UIImage *image) {
			IKModernSlideView *strongSelf = weakSelf;
			if (strongSelf == nil || image == nil) {
				return;
			}
			if (immediate) {
				strongSelf.backgroundView.image = image;
			} else {
				/* the view starts empty, so fade it by its own opacity */
				strongSelf.backgroundView.image = image;
				[IKModernTheme animateAppearanceOfView:strongSelf.backgroundView delay:0.0 offset:0.0f];
			}
		}];
	}

	[[IKImageLoader sharedLoader] loadImageForURLString:slide.mediaURLString
											completion:^(UIImage *image) {
		IKModernSlideView *strongSelf = weakSelf;
		if (strongSelf == nil || image == nil) {
			return;
		}

		[strongSelf applyArtworkGradient:image];
		/* an app banner is a square icon, the site rounds it like an icon, the collages keep their own shape */
		strongSelf.mediaView.image = slide.media == IKSlideMediaBanner
			? [IKModernTheme roundedIcon:image side:IKModernSlideMediaHeight] : image;
		if (!immediate) {
			[IKModernTheme popInView:strongSelf.mediaView delay:0.0];
		}
	}];
	immediate = NO;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.bounds);
	_gradient.frame = self.bounds;
	_backgroundView.frame = self.bounds;
	CGFloat margin = [IKModernTheme margin];
	CGFloat y = 22.0f;

	CGFloat mediaWidth = self.slide.media == IKSlideMediaBanner ? IKModernSlideMediaHeight : MAX(0.0f, width - 2.0f * margin);
	self.mediaView.frame = CGRectMake(floorf((width - mediaWidth) / 2.0f), y, mediaWidth, IKModernSlideMediaHeight);
	y += IKModernSlideMediaHeight + 14.0f;

	self.titleLabel.frame = CGRectMake(margin, y, MAX(0.0f, width - 2.0f * margin), 26.0f);
	y += 26.0f + 12.0f;

	self.button.frame = CGRectMake(floorf((width - 140.0f) / 2.0f), y, 140.0f, 40.0f);
}

@end

@interface IKModernSliderCell () <UIScrollViewDelegate>

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) IKModernPageDots *dots;
@property (nonatomic, copy) NSArray *slides;
@property (nonatomic, assign) NSUInteger page;
@property (nonatomic, strong) NSTimer *autoplayTimer;

@end

@implementation IKModernSliderCell

+ (CGFloat)rowHeight {
	return 296.0f;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.contentView.backgroundColor = [IKDesign isModern] ? [IKModernTheme backgroundColor] : [IKTheme backgroundColor];

		_scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
		_scrollView.pagingEnabled = YES;
		_scrollView.showsHorizontalScrollIndicator = NO;
		_scrollView.showsVerticalScrollIndicator = NO;
		_scrollView.scrollsToTop = NO;
		_scrollView.delegate = self;
		[self.contentView addSubview:_scrollView];

		_dots = [[IKModernPageDots alloc] initWithFrame:CGRectZero];
		[self.contentView addSubview:_dots];
	}

	return self;
}

- (void)configureWithSlides:(NSArray *)slides {
	if (self.slides == slides) {
		return;
	}

	for (UIView *view in [self.scrollView.subviews copy]) {
		[view removeFromSuperview];
	}

	self.slides = slides;
	self.page = 0;
	self.dots.count = slides.count;
	self.dots.current = 0;
	[self.dots setNeedsDisplay];

	for (IKSlide *slide in slides) {
		IKModernSlideView *view = [[IKModernSlideView alloc] initWithSlide:slide
																   target:self
																   action:@selector(buttonTapped:)];
		[self.scrollView addSubview:view];
	}

	self.scrollView.contentOffset = CGPointZero;
	[self setNeedsLayout];
	if (self.window != nil) {
		[self startAutoplay];
	}
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	CGFloat height = CGRectGetHeight(self.contentView.bounds);
	CGFloat dotsHeight = 24.0f;

	self.scrollView.frame = CGRectMake(0.0f, 0.0f, width, height);
	NSUInteger index = 0;
	for (UIView *view in self.scrollView.subviews) {
		if (![view isKindOfClass:[IKModernSlideView class]]) {
			continue;
		}
		CGRect page = CGRectMake(width * (CGFloat)index, 0.0f, width, height);
		if ([IKDesign isExpressive]) {
			page = CGRectInset(page, 12, 0);
			view.layer.cornerRadius = 30;
		}
		view.frame = page;
		index++;
	}

	self.scrollView.contentSize = CGSizeMake(width * (CGFloat)index, height);
	self.scrollView.contentOffset = CGPointMake(width * (CGFloat)self.page, 0.0f);
	self.dots.frame = CGRectMake(0.0f, height - dotsHeight - 6.0f, width, dotsHeight);
}

#pragma mark - Autoplay

/* the timer retains its target, so it runs only while the cell is in a window: a cell that leaves the screen, goes to the reuse queue or sits under a pushed screen stops it */
- (void)didMoveToWindow {
	[super didMoveToWindow];

	if (self.window != nil) {
		[self startAutoplay];
	} else {
		[self stopAutoplay];
	}
}

- (void)startAutoplay {
	[self stopAutoplay];
	if (self.slides.count < 2) {
		return;
	}

	self.autoplayTimer = [NSTimer scheduledTimerWithTimeInterval:5.0
														  target:self
														selector:@selector(advance:)
														userInfo:nil
														 repeats:YES];
}

- (void)stopAutoplay {
	[self.autoplayTimer invalidate];
	self.autoplayTimer = nil;
}

- (void)advance:(NSTimer *)timer {
	CGFloat width = CGRectGetWidth(self.scrollView.bounds);
	if (self.slides.count < 2 || width <= 0.0f || self.scrollView.isDragging || self.scrollView.isDecelerating) {
		return;
	}

	NSUInteger next = (self.page + 1) % self.slides.count;
	[self.scrollView setContentOffset:CGPointMake(width * (CGFloat)next, 0.0f) animated:YES];
}

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
	[self stopAutoplay];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	if (!decelerate) {
		[self startAutoplay];
	}
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
	[self startAutoplay];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	CGFloat width = CGRectGetWidth(scrollView.bounds);
	if (width <= 0.0f) {
		return;
	}

	NSInteger page = (NSInteger)floorf(scrollView.contentOffset.x / width + 0.5f);
	page = MAX(0, MIN(page, (NSInteger)self.slides.count - 1));
	self.page = (NSUInteger)page;
	self.dots.current = (NSUInteger)page;
}

- (void)buttonTapped:(UIButton *)button {
	UIView *view = button.superview;
	if ([view isKindOfClass:[IKModernSlideView class]]) {
		[self.sliderDelegate sliderCell:self didSelectSlide:((IKModernSlideView *)view).slide];
	}
}

@end
