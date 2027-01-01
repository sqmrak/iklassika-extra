#import "IKScreenshotViewer.h"
#import "IKTheme.h"
#import "IKProgress.h"
#import "Core/IKDesign.h"
#import "Core/IKLanguage.h"
#import "Core/IKImageLoader.h"
#import "UI/Modern/IKModernTheme.h"

@protocol IKShotSafeArea
- (UIEdgeInsets)safeAreaInsets;
@end

@interface IKShotPage : UIScrollView <UIScrollViewDelegate>
@property (nonatomic, strong) UIImageView *picture;
@property (nonatomic, strong) IKSpinner *spinner;
@property (nonatomic, strong) UIButton *retry;
@property (nonatomic, copy) NSString *url;
@end

@implementation IKShotPage

- (instancetype)initWithURL:(NSString *)url {
	self = [super initWithFrame:CGRectZero];
	if (!self) return nil;
	_url = [url copy];
	self.delegate = self;
	self.maximumZoomScale = 4;
	self.showsHorizontalScrollIndicator = NO;
	self.showsVerticalScrollIndicator = NO;
	self.scrollsToTop = NO;
	_picture = [[UIImageView alloc] initWithFrame:CGRectZero];
	_picture.contentMode = UIViewContentModeScaleAspectFit;
	[self addSubview:_picture];
	_spinner = [[IKSpinner alloc] initWithLargeStyle:NO];
	_spinner.frame = CGRectMake(0, 0, 20, 20);
	[self addSubview:_spinner];
	_retry = [IKDesign isModern] ? [IKModernTheme accentButtonWithTitle:IKText(@"Повторить")] :
		[UIButton buttonWithType:UIButtonTypeCustom];
	if (![IKDesign isModern]) {
		[IKTheme styleGlossyButton:_retry];
		[_retry setTitle:IKText(@"Повторить") forState:UIControlStateNormal];
	}
	[_retry addTarget:self action:@selector(loadPicture) forControlEvents:UIControlEventTouchUpInside];
	[self addSubview:_retry];
	[self loadPicture];
	return self;
}

- (void)loadPicture {
	_retry.hidden = YES;
	[_spinner startAnimating];
	__weak IKShotPage *target = self;
	[[IKImageLoader sharedLoader] loadImageForURLString:_url completion:^(UIImage *image) {
		IKShotPage *page = target;
		[page.spinner stopAnimating];
		page.retry.hidden = image != nil;
		page.picture.image = image;
		[page fitPicture];
	}];
}

- (void)fitPicture {
	self.zoomScale = 1;
	CGSize size = _picture.image.size;
	if (size.width <= 0 || size.height <= 0 || CGRectIsEmpty(self.bounds)) return;
	CGFloat scale = MIN(self.bounds.size.width / size.width, self.bounds.size.height / size.height);
	_picture.frame = CGRectMake(0, 0, floor(size.width * scale), floor(size.height * scale));
	self.contentSize = _picture.bounds.size;
	[self setNeedsLayout];
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView {
	return _picture.image ? _picture : nil;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.bounds.size;
	_picture.center = CGPointMake(MAX(size.width, _picture.frame.size.width) / 2,
		MAX(size.height, _picture.frame.size.height) / 2);
	_spinner.center = CGPointMake(size.width / 2, size.height / 2);
	_retry.frame = CGRectMake((size.width - 144) / 2, (size.height - 44) / 2, 144, 44);
}
@end

@interface IKScreenshotViewer () <UIScrollViewDelegate, UIGestureRecognizerDelegate>
@end

@implementation IKScreenshotViewer {
	NSArray *_urls;
	NSMutableArray *_pages;
	NSUInteger _index;
	UIScrollView *_pager;
	UINavigationBar *_bar;
	UINavigationItem *_item;
	CGSize _lastSize;
}

+ (void)showURLs:(NSArray *)urls atIndex:(NSUInteger)index from:(UIViewController *)presenter {
	if (index >= urls.count || !presenter.view.window || presenter.presentedViewController) return;
	IKScreenshotViewer *viewer = [[self alloc] init];
	viewer->_urls = [urls copy];
	viewer->_index = index;
	viewer.modalPresentationStyle = UIModalPresentationFullScreen;
	viewer.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
	[presenter presentViewController:viewer animated:YES completion:nil];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	BOOL modern = [IKDesign isModern];
	self.view.backgroundColor = modern ? [IKModernTheme backgroundColor] : [IKTheme backgroundColor];
	_pager = [[UIScrollView alloc] initWithFrame:CGRectZero];
	_pager.pagingEnabled = YES;
	_pager.delegate = self;
	_pager.scrollsToTop = NO;
	_pager.showsHorizontalScrollIndicator = NO;
	[self.view addSubview:_pager];

	UIPanGestureRecognizer *drag = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
	drag.maximumNumberOfTouches = 1;
	drag.delegate = self;
	[_pager addGestureRecognizer:drag];
	[_pager.panGestureRecognizer requireGestureRecognizerToFail:drag];
	_pages = [NSMutableArray array];
	for (NSString *url in _urls) {
		IKShotPage *page = [[IKShotPage alloc] initWithURL:url];
		[page.panGestureRecognizer requireGestureRecognizerToFail:drag];
		[_pages addObject:page];
		[_pager addSubview:page];
	}
	UITapGestureRecognizer *zoom = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(zoom:)];
	zoom.numberOfTapsRequired = 2;
	[_pager addGestureRecognizer:zoom];
	UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleBar)];
	[tap requireGestureRecognizerToFail:zoom];
	tap.delegate = self;
	[_pager addGestureRecognizer:tap];

	_bar = [[UINavigationBar alloc] initWithFrame:CGRectZero];
	_item = [[UINavigationItem alloc] init];
	if (modern) {
		_bar.translucent = NO;
		_bar.barStyle = [IKDesign isDark] ? UIBarStyleBlack : UIBarStyleDefault;
		_bar.tintColor = [IKModernTheme accentColor];
		if ([_bar respondsToSelector:@selector(setBarTintColor:)]) _bar.barTintColor = [IKModernTheme surfaceColor];
		UIButton *done = [IKModernTheme accentButtonWithTitle:IKText(@"Готово")];
		done.frame = CGRectMake(0, 0, 88, 34);
		[done addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
		_item.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:done];
	} else {
		[IKTheme styleNavigationBar:_bar];
		_item.rightBarButtonItem = [IKTheme doneItemForTarget:self action:@selector(close)];
	}
	[_bar pushNavigationItem:_item animated:NO];
	[self.view addSubview:_bar];
	[self updateTitle];
}

- (void)updateTitle {
	_item.title = [NSString stringWithFormat:@"%lu / %lu", (unsigned long)_index + 1, (unsigned long)_urls.count];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGRect frame = self.view.bounds;
	if ([self.view respondsToSelector:@selector(safeAreaInsets)]) {
		frame = UIEdgeInsetsInsetRect(frame, [(id<IKShotSafeArea>)self.view safeAreaInsets]);
	} else if ([self respondsToSelector:@selector(topLayoutGuide)]) {
		CGFloat top = self.topLayoutGuide.length;
		frame.origin.y += top;
		frame.size.height -= top;
	}
	_bar.frame = CGRectMake(frame.origin.x, frame.origin.y, frame.size.width, 44);
	if (_bar.alpha > 0) {
		frame.origin.y += 44;
		frame.size.height -= 44;
	}
	if (CGSizeEqualToSize(_lastSize, frame.size)) return;
	_pager.delegate = nil;
	_pager.frame = frame;
	_lastSize = frame.size;
	CGFloat x = 0;
	for (IKShotPage *page in _pages) {
		page.frame = CGRectMake(x, 0, frame.size.width, frame.size.height);
		[page fitPicture];
		x += frame.size.width;
	}
	_pager.contentSize = CGSizeMake(x, frame.size.height);
	_pager.contentOffset = CGPointMake(_index * frame.size.width, 0);
	_pager.delegate = self;
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	CGFloat width = scrollView.bounds.size.width;
	if (width <= 0) return;
	NSInteger index = lround(scrollView.contentOffset.x / width);
	if (index < 0 || (NSUInteger)index >= _pages.count || (NSUInteger)index == _index) return;
	[[_pages objectAtIndex:_index] setZoomScale:1 animated:NO];
	_index = index;
	[self updateTitle];
}

- (void)zoom:(UITapGestureRecognizer *)tap {
	IKShotPage *page = [_pages objectAtIndex:_index];
	if (!page.picture.image) return;
	if (page.zoomScale > 1) {
		[page setZoomScale:1 animated:YES];
		return;
	}
	CGPoint point = [tap locationInView:page.picture];
	CGFloat w = page.bounds.size.width / 2.5;
	CGFloat h = page.bounds.size.height / 2.5;
	[page zoomToRect:CGRectMake(point.x - w / 2, point.y - h / 2, w, h) animated:YES];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
	return ![touch.view isKindOfClass:[UIControl class]];
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gesture {
	if (![gesture isKindOfClass:[UIPanGestureRecognizer class]]) return YES;
	CGPoint v = [(UIPanGestureRecognizer *)gesture velocityInView:self.view];
	return [[_pages objectAtIndex:_index] zoomScale] <= 1 && fabs(v.y) > fabs(v.x);
}

- (void)drag:(UIPanGestureRecognizer *)pan {
	CGFloat y = [pan translationInView:self.view].y;
	if (pan.state == UIGestureRecognizerStateChanged) {
		_pager.transform = CGAffineTransformMakeTranslation(0, y);
		_pager.alpha = MAX(0.35, 1 - fabs(y) / self.view.bounds.size.height);
	} else if (pan.state == UIGestureRecognizerStateEnded &&
		(fabs(y) > self.view.bounds.size.height * 0.2 || fabs([pan velocityInView:self.view].y) > 850)) {
		[self close];
	} else if (pan.state != UIGestureRecognizerStateBegan) {
		[UIView animateWithDuration:0.2 animations:^{
			self->_pager.transform = CGAffineTransformIdentity;
			self->_pager.alpha = 1;
		}];
	}
}

- (void)toggleBar {
	[UIView animateWithDuration:0.2 animations:^{
		self->_bar.alpha = self->_bar.alpha ? 0 : 1;
		[self.view setNeedsLayout];
		[self.view layoutIfNeeded];
	}];
}

- (void)close {
	[self dismissViewControllerAnimated:YES completion:nil];
}
@end
