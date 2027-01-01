#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"
#import "UI/Common/IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "UI/Common/IKDiscovery.h"
#import "IKModernHomeViewController.h"

#import "Backend/IKAPIClient.h"
#import "IKModernCollectionViewController.h"
#import "IKModernMessageCell.h"
#import "IKModernSectionHeaderView.h"
#import "IKModernSearchViewController.h"
#import "IKModernShelfCell.h"
#import "IKModernSliderCell.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"
#import "Models/IKSlide.h"
#import "UI/Common/IKRefreshControl.h"
#import "UI/IKScreenFactory.h"

/* the order of the feeds in the table */
enum {
	kIKFeedTopDaily = 0,
	kIKFeedTopWeek,
	kIKFeedGamesOfTheDay,
	kIKFeedAppsOfTheDay
};

@interface IKModernFeed : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray *items;
@property (nonatomic, strong) NSError *error;
@property (nonatomic, assign) BOOL loading;

@end

@implementation IKModernFeed

- (id)initWithTitle:(NSString *)title {
	self = [super init];
	if (self) {
		_title = [title copy];
		_items = [NSArray array];
		_loading = YES;
	}

	return self;
}

@end

@interface IKModernHomeHeaderView : UIView

@property (nonatomic, strong) UIControl *searchField;
@property (nonatomic, strong) UIButton *menuButton;
@property (nonatomic, strong) UIImageView *logoView;

@end

@implementation IKModernHomeHeaderView

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		self.backgroundColor = [UIColor clearColor];

		_logoView = [[UIImageView alloc] initWithImage:[IKModernTheme logoImageWithHeight:30.0f]];
		_logoView.contentMode = UIViewContentModeCenter;
		[self addSubview:_logoView];

		_searchField = [IKModernTheme searchFieldControlWithTarget:nil action:NULL];
		[self addSubview:_searchField];

		_menuButton = [UIButton buttonWithType:UIButtonTypeCustom];
		[_menuButton setImage:[IKModernTheme menuImage] forState:UIControlStateNormal];
		_menuButton.adjustsImageWhenHighlighted = NO;
		[self addSubview:_menuButton];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.bounds);
	CGFloat height = CGRectGetHeight(self.bounds);
	CGFloat edge = 10.0f;
	CGFloat slot = 44.0f;
	CGFloat gap = 8.0f;

	self.logoView.frame = CGRectMake(edge, 0.0f, slot, height);
	self.menuButton.frame = CGRectMake(width - edge - slot, 0.0f, slot, height);

	CGFloat fieldLeft = CGRectGetMaxX(self.logoView.frame) + gap;
	CGFloat fieldRight = CGRectGetMinX(self.menuButton.frame) - gap;
	self.searchField.frame = CGRectMake(fieldLeft, floorf((height - 36.0f) / 2.0f),
										MAX(0.0f, fieldRight - fieldLeft), 36.0f);
}

@end

@interface IKModernHomeViewController () <IKModernShelfCellDelegate, IKModernSliderCellDelegate>

@property (nonatomic, copy) NSArray *feeds;
/* without slides the first feed starts at the top */
@property (nonatomic, copy) NSArray *slides;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) IKModernHomeHeaderView *header;
@property (nonatomic, strong) IKRefreshControl *refreshControl;
@property (nonatomic, assign) NSInteger pendingRefreshCount;
@property (nonatomic, assign) NSUInteger loadGeneration;

@end

@implementation IKModernHomeViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	self.header = [[IKModernHomeHeaderView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 44.0f)];
	[self.header.searchField addTarget:self action:@selector(searchTapped:)
					  forControlEvents:UIControlEventTouchUpInside];
	[self.header.menuButton addTarget:self action:@selector(settingsTapped:)
					 forControlEvents:UIControlEventTouchUpInside];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKModernTheme backgroundColor];
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.tableView];

	self.feeds = [NSArray arrayWithObjects:
				  [[IKModernFeed alloc] initWithTitle:IKText(@"Топ скачиваний за день")],
				  [[IKModernFeed alloc] initWithTitle:IKText(@"Популярное за неделю")],
				  [[IKModernFeed alloc] initWithTitle:IKText(@"Игры дня")],
				  [[IKModernFeed alloc] initWithTitle:IKText(@"Приложения дня")],
				  nil];

	__weak IKModernHomeViewController *weakSelf = self;
	self.refreshControl = [[IKRefreshControl alloc] initWithScrollView:self.tableView
															  handler:^{
		[weakSelf refreshTriggered];
	}];

	[self loadAllFeeds];
}

/* ios 5 and 6 shift the title when the side buttons differ in width, so the header lays out its own controls */
- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];

	UINavigationBar *bar = self.navigationController.navigationBar;
	if (self.header.superview != bar) {
		[bar addSubview:self.header];
	}
	[self placeHeaderInBar:bar];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];

	/* a screen pushed over the home screen shows its own title in the bar */
	if (self.navigationController.topViewController != self) {
		[self.header removeFromSuperview];
	}
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	[IKDiscovery resizeFooter:self.tableView];

	[self placeHeaderInBar:self.navigationController.navigationBar];
}

/* the 44 pt strip of the bar below the status bar, which ios 7 draws inside the bar */
- (void)placeHeaderInBar:(UINavigationBar *)bar {
	if (self.header.superview != bar) {
		return;
	}

	CGFloat stripHeight = 44.0f;
	self.header.frame = CGRectMake(0.0f, MAX(0.0f, CGRectGetHeight(bar.bounds) - stripHeight),
								   CGRectGetWidth(bar.bounds), stripHeight);
	[bar bringSubviewToFront:self.header];
}

#pragma mark - Loading

- (void)loadAllFeeds {
	self.loadGeneration += 1;
	for (NSUInteger index = 0; index < self.feeds.count; index++) {
		[self loadFeedAtIndex:index generation:self.loadGeneration];
	}
	[self loadSlidesWithGeneration:self.loadGeneration];
	[self.tableView reloadData];
}

/* the slider is decoration over the feeds, a failure is logged and the table simply has no slider */
- (void)loadSlidesWithGeneration:(NSUInteger)generation {
	__weak IKModernHomeViewController *weakSelf = self;
	[[IKAPIClient sharedClient] fetchSlidesWithCompletion:^(NSArray *slides, NSArray *groups, NSArray *authors, NSError *error) {
		IKModernHomeViewController *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.loadGeneration) {
			return;
		}

		[IKDiscovery showGroups:groups authors:authors inTable:strongSelf.tableView owner:strongSelf];
		if (slides == nil) {
			NSLog(@"[IKClient] home slider failed: %@", [error localizedDescription]);
		}
		strongSelf.slides = slides.count > 0 ? slides : nil;
		[strongSelf.tableView reloadData];
	}];
}

- (void)refreshTriggered {
	self.pendingRefreshCount = (NSInteger)self.feeds.count;
	[self loadAllFeeds];
}

- (void)loadFeedAtIndex:(NSUInteger)index generation:(NSUInteger)generation {
	IKModernFeed *feed = [self.feeds objectAtIndex:index];
	feed.loading = YES;
	feed.error = nil;

	__weak IKModernHomeViewController *weakSelf = self;
	void (^completion)(NSArray *, NSError *) = ^(NSArray *apps, NSError *error) {
		IKModernHomeViewController *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.loadGeneration) {
			return;
		}

		feed.loading = NO;
		if (apps != nil) {
			feed.items = apps;
			feed.error = nil;
		} else {
			feed.items = [NSArray array];
			feed.error = error;
			NSLog(@"[IKClient] home feed '%@' failed: %@", feed.title, [error localizedDescription]);
		}

		[strongSelf.tableView reloadData];

		if (strongSelf.pendingRefreshCount > 0) {
			strongSelf.pendingRefreshCount -= 1;
			if (strongSelf.pendingRefreshCount == 0) {
				[strongSelf.refreshControl endRefreshing];
			}
		}
	};

	IKAPIClient *client = [IKAPIClient sharedClient];
	switch (index) {
		case kIKFeedTopDaily:
			[client fetchTopDailyWithCompletion:completion];
			break;
		case kIKFeedTopWeek:
			[client fetchTopWeekWithCompletion:completion];
			break;
		case kIKFeedGamesOfTheDay:
			[client fetchGamesOfTheDayWithCompletion:completion];
			break;
		default:
			[client fetchAppsOfTheDayWithCompletion:completion];
			break;
	}
}

#pragma mark - Sections

- (BOOL)hasSlider {
	return self.slides.count > 0;
}

/* section 0 is the slider while there are slides, the feeds follow */
- (BOOL)isSliderSection:(NSInteger)section {
	return [self hasSlider] && section == 0;
}

- (NSUInteger)feedIndexForSection:(NSInteger)section {
	return (NSUInteger)section - ([self hasSlider] ? 1u : 0u);
}

- (NSInteger)sectionForFeedIndex:(NSUInteger)feedIndex {
	return (NSInteger)feedIndex + ([self hasSlider] ? 1 : 0);
}

#pragma mark - UITableViewDataSource

- (BOOL)allFeedsFailed {
	for (IKModernFeed *feed in self.feeds) {
		if (feed.loading || !feed.error || feed.items.count) return NO;
	}
	return self.feeds.count > 0;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return ([self allFeedsFailed] ? 1 : (NSInteger)self.feeds.count) + ([self hasSlider] ? 1 : 0);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if ([self isSliderSection:indexPath.section]) {
		static NSString *sliderIdentifier = @"ModernHomeSlider";
		IKModernSliderCell *cell = (IKModernSliderCell *)[tableView dequeueReusableCellWithIdentifier:sliderIdentifier];
		if (cell == nil) {
			cell = [[IKModernSliderCell alloc] initWithStyle:UITableViewCellStyleDefault
											 reuseIdentifier:sliderIdentifier];
			cell.sliderDelegate = self;
		}

		[cell configureWithSlides:self.slides];
		return cell;
	}

	IKModernFeed *feed = [self.feeds objectAtIndex:[self feedIndexForSection:indexPath.section]];

	if (feed.items.count == 0) {
		if ([self allFeedsFailed]) return [IKLoadFailureView retryCellForTable:tableView];
		static NSString *messageIdentifier = @"ModernHomeMessage";
		IKModernMessageCell *cell = (IKModernMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKModernMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
											  reuseIdentifier:messageIdentifier];
		}

		if (feed.loading) {
			[cell showLoading:IKText(@"Загрузка…")];
		} else if (feed.error != nil) {
			[cell setMessage:IKText(@"Не удалось загрузить. Нажмите, чтобы повторить.") isError:YES];
		} else {
			[cell setMessage:IKText(@"Здесь пока пусто") isError:NO];
		}
		return cell;
	}

	if ([self feedIndexForSection:indexPath.section] == kIKFeedGamesOfTheDay) return [IKDiscovery games:feed.items owner:self];
	static NSString *shelfIdentifier = @"ModernHomeShelf";
	IKModernShelfCell *cell = (IKModernShelfCell *)[tableView dequeueReusableCellWithIdentifier:shelfIdentifier];
	if (cell == nil) {
		cell = [[IKModernShelfCell alloc] initWithStyle:UITableViewCellStyleDefault
										reuseIdentifier:shelfIdentifier];
		cell.shelfDelegate = self;
	}

	[cell configureWithApps:feed.items];
	return cell;
}

#pragma mark - UITableViewDelegate

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if ([self isSliderSection:indexPath.section]) {
		return [IKModernSliderCell rowHeight];
	}

	IKModernFeed *feed = [self.feeds objectAtIndex:[self feedIndexForSection:indexPath.section]];
	if ([self allFeedsFailed]) return [IKLoadFailureView rowHeight];
	if (feed.items.count && [self feedIndexForSection:indexPath.section] == kIKFeedGamesOfTheDay) return 214;
	return feed.items.count > 0 ? [IKModernShelfCell rowHeight] : [IKModernMessageCell rowHeight];
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return ([self allFeedsFailed] || [self isSliderSection:section]) ? 0.0f : [IKModernSectionHeaderView height];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	if ([self allFeedsFailed] || [self isSliderSection:section]) {
		return nil;
	}

	IKModernFeed *feed = [self.feeds objectAtIndex:[self feedIndexForSection:section]];
	return [[IKModernSectionHeaderView alloc] initWithTitle:feed.title
											backgroundColor:[IKModernTheme backgroundColor]
												  largeFont:YES];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if ([self isSliderSection:indexPath.section]) {
		return;
	}

	NSUInteger feedIndex = [self feedIndexForSection:indexPath.section];
	IKModernFeed *feed = [self.feeds objectAtIndex:feedIndex];
	if (feed.items.count == 0 && !feed.loading && feed.error != nil) {
		if ([self allFeedsFailed]) {
			[self loadAllFeeds];
			return;
		}
		[self loadFeedAtIndex:feedIndex generation:self.loadGeneration];
		[self.tableView reloadData];
	}
}

#pragma mark - IKModernSliderCellDelegate

- (void)sliderCell:(IKModernSliderCell *)cell didSelectSlide:(IKSlide *)slide {
	switch (slide.link) {
		case IKSlideLinkApp: {
			NSDictionary *record = [NSDictionary dictionaryWithObjectsAndKeys:
									[NSNumber numberWithInteger:slide.appID], @"id",
									slide.title, @"title", nil];
			IKAppItem *app = [[IKAppItem alloc] initWithDictionary:record];
			[IKAppDetailPresenter presentApp:app fromIconView:nil fromViewController:self];
			break;
		}
		case IKSlideLinkCollection:
			[self.navigationController pushViewController:[[IKModernCollectionViewController alloc]
														   initWithCollectionID:slide.collectionID
														   title:slide.title]
												 animated:YES];
			break;
		case IKSlideLinkAppsOfTheDay:
			[self scrollToFeedAtIndex:kIKFeedAppsOfTheDay];
			break;
		case IKSlideLinkGamesOfTheDay:
			[self scrollToFeedAtIndex:kIKFeedGamesOfTheDay];
			break;
		default:
			break;
	}
}

- (void)scrollToFeedAtIndex:(NSUInteger)feedIndex {
	NSIndexPath *path = [NSIndexPath indexPathForRow:0 inSection:[self sectionForFeedIndex:feedIndex]];
	[self.tableView scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionTop animated:YES];
}

#pragma mark - IKModernShelfCellDelegate

- (void)shelfCell:(IKModernShelfCell *)cell didSelectApp:(IKAppItem *)app iconView:(UIView *)iconView {
	[IKAppDetailPresenter presentApp:app fromIconView:iconView fromViewController:self];
}

#pragma mark - Scrolling

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	[self.refreshControl scrollViewDidScroll:scrollView];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	[self.refreshControl scrollViewDidEndDragging:scrollView willDecelerate:decelerate];
}

#pragma mark - Actions

- (void)searchTapped:(id)sender {
	[[NSNotificationCenter defaultCenter] postNotificationName:IKModernOpenSearchNotification object:nil];
}

- (void)settingsTapped:(id)sender {
	[IKScreenFactory presentSettingsFromViewController:self animated:YES];
}

@end
