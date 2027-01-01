#import "UI/Common/IKLoadFailureView.h"
#import "UI/Common/IKSectionHeaderView.h"
#import "Core/IKLanguage.h"
#import "UI/Common/IKDiscovery.h"
#import "IKHomeViewController.h"

#import "Backend/IKAPIClient.h"
#import "Models/IKAppItem.h"
#import "Models/IKSlide.h"
#import "IKCollectionViewController.h"
#import "UI/Modern/IKModernSliderCell.h"
#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"
#import "UI/IKScreenFactory.h"
#import "UI/Common/IKAppCell.h"
#import "UI/Common/IKMessageCell.h"
#import "UI/Common/IKRefreshControl.h"
#import "UI/Common/IKTheme.h"

@interface IKHomeFeedSection : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray *items;
@property (nonatomic, copy) NSString *errorMessage;
@property (nonatomic, assign) BOOL loading;

@end

@implementation IKHomeFeedSection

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

@interface IKHomeViewController () <IKModernSliderCellDelegate>

@property (nonatomic, copy) NSArray *sections;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) IKRefreshControl *refreshControl;
@property (nonatomic, assign) NSInteger pendingRefreshCount;
@property (nonatomic, assign) NSUInteger loadGeneration;
@property (nonatomic, strong) IKModernSliderCell *slider;

@end

@implementation IKHomeViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKTheme setNavigationTitle:@"iKlassika Extra" forViewController:self];

	UIBarButtonItem *settingsItem = [IKTheme barButtonItemWithTitle:IKText(@"Настройки")
														  iconName:@"settings"
															target:self
															action:@selector(settingsTapped:)];
	self.navigationItem.rightBarButtonItem = settingsItem;

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds
												  style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									  UIViewAutoresizingFlexibleHeight;
	[IKTheme styleTableView:self.tableView];
	[self.view addSubview:self.tableView];

	self.sections = [NSArray arrayWithObjects:
					 [[IKHomeFeedSection alloc] initWithTitle:IKText(@"Топ скачиваний за день")],
					 [[IKHomeFeedSection alloc] initWithTitle:IKText(@"Популярное за неделю")],
					 [[IKHomeFeedSection alloc] initWithTitle:IKText(@"Игры дня")],
					 [[IKHomeFeedSection alloc] initWithTitle:IKText(@"Приложения дня")],
					 nil];

	__weak IKHomeViewController *weakSelf = self;
	self.refreshControl = [[IKRefreshControl alloc] initWithScrollView:self.tableView
															  handler:^{
		[weakSelf refreshTriggered];
	}];

	[self loadAllSections];
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)toInterfaceOrientation {
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return YES;
	}

	return toInterfaceOrientation == UIInterfaceOrientationPortrait;
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	[IKDiscovery resizeFooter:self.tableView];
	if (self.slider != nil && self.tableView.tableHeaderView == self.slider &&
		CGRectGetWidth(self.slider.frame) != CGRectGetWidth(self.tableView.bounds)) {
		CGRect frame = self.slider.frame;
		frame.size.width = CGRectGetWidth(self.tableView.bounds);
		self.slider.frame = frame;
		self.tableView.tableHeaderView = self.slider;
	}
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return UIInterfaceOrientationMaskAll;
	}

	return UIInterfaceOrientationMaskPortrait;
}

#pragma mark - Loading

- (void)loadAllSections {
	self.loadGeneration += 1;
	for (NSUInteger index = 0; index < self.sections.count; index++) {
		[self loadSectionAtIndex:index generation:self.loadGeneration];
	}
	[self loadSlidesWithGeneration:self.loadGeneration];
	[self.tableView reloadData];
}

- (void)loadSlidesWithGeneration:(NSUInteger)generation {
	__weak IKHomeViewController *weakSelf = self;
	[[IKAPIClient sharedClient] fetchSlidesWithCompletion:^(NSArray *slides, NSArray *groups, NSArray *authors, NSError *error) {
		IKHomeViewController *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.loadGeneration) return;
		[IKDiscovery showGroups:groups authors:authors inTable:strongSelf.tableView owner:strongSelf];
		if (slides == nil) {
			NSLog(@"[IKClient] home slider failed: %@", [error localizedDescription]);
			return;
		}
		if (slides.count == 0) {
			strongSelf.tableView.tableHeaderView = nil;
			strongSelf.slider = nil;
			return;
		}
		if (strongSelf.slider == nil) {
			strongSelf.slider = [[IKModernSliderCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
			strongSelf.slider.sliderDelegate = strongSelf;
		}
		strongSelf.slider.frame = CGRectMake(0, 0, CGRectGetWidth(strongSelf.tableView.bounds), [IKModernSliderCell rowHeight]);
		[strongSelf.slider configureWithSlides:slides];
		strongSelf.tableView.tableHeaderView = strongSelf.slider;
	}];
}

- (void)sliderCell:(IKModernSliderCell *)cell didSelectSlide:(IKSlide *)slide {
	switch (slide.link) {
		case IKSlideLinkApp: {
			NSDictionary *record = [NSDictionary dictionaryWithObjectsAndKeys:
				[NSNumber numberWithInteger:slide.appID], @"id", slide.title, @"title", nil];
			[IKAppDetailPresenter presentApp:[[IKAppItem alloc] initWithDictionary:record] fromViewController:self];
			break;
		}
		case IKSlideLinkCollection:
			[self.navigationController pushViewController:[[IKCollectionViewController alloc]
				initWithCollectionID:slide.collectionID title:slide.title] animated:YES];
			break;
		case IKSlideLinkGamesOfTheDay:
		case IKSlideLinkAppsOfTheDay: {
			NSInteger section = slide.link == IKSlideLinkGamesOfTheDay ? 2 : 3;
			[self.tableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:section]
									 atScrollPosition:UITableViewScrollPositionTop animated:YES];
			break;
		}
		default:
			break;
	}
}

- (void)refreshTriggered {
	self.pendingRefreshCount = (NSInteger)self.sections.count;
	if (self.pendingRefreshCount == 0) {
		[self.refreshControl endRefreshing];
		return;
	}

	[self loadAllSections];
}

- (void)loadSectionAtIndex:(NSInteger)index generation:(NSUInteger)generation {
	IKHomeFeedSection *section = [self.sections objectAtIndex:index];
	section.loading = YES;
	section.errorMessage = nil;

	__weak IKHomeViewController *weakSelf = self;
	void (^completion)(NSArray *, NSError *) = ^(NSArray *apps, NSError *error) {
		IKHomeViewController *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.loadGeneration) {
			return;
		}

		section.loading = NO;
		if (apps != nil) {
			section.items = apps;
			section.errorMessage = nil;
		} else {
			section.items = [NSArray array];
			section.errorMessage = [error localizedDescription];
			NSLog(@"[IKClient] home section '%@' failed: %@", section.title, section.errorMessage);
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
		case 0:
			[client fetchTopDailyWithCompletion:completion];
			break;
		case 1:
			[client fetchTopWeekWithCompletion:completion];
			break;
		case 2:
			[client fetchGamesOfTheDayWithCompletion:completion];
			break;
		default:
			[client fetchAppsOfTheDayWithCompletion:completion];
			break;
	}
}

#pragma mark - UITableViewDataSource

- (BOOL)allFeedsFailed {
	for (IKHomeFeedSection *feed in self.sections) {
		if (feed.loading || !feed.errorMessage.length || feed.items.count) return NO;
	}
	return self.sections.count > 0;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return [self allFeedsFailed] ? 1 : self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)sectionIndex {
	IKHomeFeedSection *section = [self.sections objectAtIndex:sectionIndex];
	if (sectionIndex == 2) return 1;
	return section.items.count > 0 ? section.items.count : 1;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return title.length ? [[IKSectionHeaderView alloc] initWithTitle:title] : nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	if ([self allFeedsFailed]) return nil;
	IKHomeFeedSection *feedSection = [self.sections objectAtIndex:section];
	return feedSection.title;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	IKHomeFeedSection *section = [self.sections objectAtIndex:indexPath.section];

	if (section.items.count == 0) {
		if ([self allFeedsFailed]) return [IKLoadFailureView retryCellForTable:tableView];
		static NSString *messageIdentifier = @"HomeMessageCell";
		IKMessageCell *cell = (IKMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
										reuseIdentifier:messageIdentifier];
		}

		if (section.loading) {
			[cell showLoading];
		} else if (section.errorMessage.length > 0) {
			[cell setMessage:IKText(@"Не удалось загрузить. Нажмите, чтобы повторить.")];
		} else {
			[cell setMessage:IKText(@"Здесь пока пусто")];
		}
		return cell;
	}

	if (indexPath.section == 2) return [IKDiscovery games:section.items owner:self];
	static NSString *appIdentifier = @"HomeAppCell";
	IKAppCell *cell = (IKAppCell *)[tableView dequeueReusableCellWithIdentifier:appIdentifier];
	if (cell == nil) {
		cell = [[IKAppCell alloc] initWithStyle:UITableViewCellStyleDefault
								reuseIdentifier:appIdentifier];
	}

	IKAppItem *app = [section.items objectAtIndex:indexPath.row];
	[cell configureWithApp:app];
	return cell;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)path {
	IKHomeFeedSection *section = [self.sections objectAtIndex:path.section];
	if ([self allFeedsFailed]) return [IKLoadFailureView rowHeight];
	return path.section == 2 && section.items.count ? 214 : [IKTheme cellHeight];
}


- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	IKHomeFeedSection *section = [self.sections objectAtIndex:indexPath.section];
	if (indexPath.section == 2 && section.items.count) return;
	if (indexPath.row >= section.items.count) {
		if (!section.loading && section.errorMessage.length > 0) {
			if ([self allFeedsFailed]) {
				[self loadAllSections];
				return;
			}
			[self loadSectionAtIndex:indexPath.section generation:self.loadGeneration];
			[self.tableView reloadData];
		}
		return;
	}

	IKAppItem *app = [section.items objectAtIndex:indexPath.row];
	[IKAppDetailPresenter presentApp:app fromViewController:self];
}

- (void)tableView:(UITableView *)tableView
accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath {
	[self tableView:tableView didSelectRowAtIndexPath:indexPath];
}

#pragma mark - Scrolling

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	[self.refreshControl scrollViewDidScroll:scrollView];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	[self.refreshControl scrollViewDidEndDragging:scrollView willDecelerate:decelerate];
}

#pragma mark - Actions

- (void)settingsTapped:(id)sender {
	[IKScreenFactory presentSettingsFromViewController:self animated:YES];
}

@end
