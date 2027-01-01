#import "UI/Common/IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "IKCatalogViewController.h"

#import "Backend/IKAPIClient.h"
#import "IKCategoryPickerViewController.h"
#import "Models/IKAppItem.h"
#import "Models/IKCatalogFilters.h"
#import "UI/Common/IKActivityHUD.h"
#import "UI/Common/IKAppCell.h"
#import "UI/Common/IKListFooterView.h"
#import "UI/Common/IKMessageCell.h"
#import "UI/Common/IKRefreshControl.h"
#import "UI/Common/IKTheme.h"
#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"

@interface IKCatalogViewController ()

@property (nonatomic, assign) IKCatalogKind kind;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) IKListFooterView *footerView;
@property (nonatomic, strong) IKRefreshControl *refreshControl;
@property (nonatomic, copy) NSArray *categories;
@property (nonatomic, copy) NSArray *versions;
@property (nonatomic, strong) IKCatalogFilters *filters;
@property (nonatomic, strong) NSError *loadError;
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, assign) NSUInteger requestGeneration;

@end

@implementation IKCatalogViewController

- (id)initWithKind:(IKCatalogKind)kind {
	self = [super init];
	if (self) {
		_kind = kind;
		_filters = [[IKCatalogFilters alloc] init];
		_items = [NSMutableArray array];
		_page = 1;
		_hasMore = YES;
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKTheme setNavigationTitle:[self screenTitle] forViewController:self];

	self.navigationItem.rightBarButtonItem = [IKTheme barButtonItemWithTitle:IKText(@"Фильтры")
																   iconName:@"categories"
																	 target:self
																	 action:@selector(categoriesTapped:)];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds
												  style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									  UIViewAutoresizingFlexibleHeight;
	[IKTheme styleTableView:self.tableView];
	[self.view addSubview:self.tableView];

	self.footerView = [[IKListFooterView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 44.0f)];

	__weak IKCatalogViewController *weakSelf = self;
	self.refreshControl = [[IKRefreshControl alloc] initWithScrollView:self.tableView
															  handler:^{
		[weakSelf refreshTriggered];
	}];

	[self loadFirstPage];
}

- (void)refreshTriggered {
	[self loadFirstPage];
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)toInterfaceOrientation {
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return YES;
	}

	return toInterfaceOrientation == UIInterfaceOrientationPortrait;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
		return UIInterfaceOrientationMaskAll;
	}

	return UIInterfaceOrientationMaskPortrait;
}

#pragma mark - Configuration

- (NSString *)appType {
	return self.kind == IKCatalogKindGames ? IKText(@"Игры") : IKText(@"Приложения");
}

- (NSString *)screenTitle {
	return self.kind == IKCatalogKindGames ? IKText(@"Игры") : IKText(@"Программы");
}

#pragma mark - Loading

- (void)loadFirstPage {
	self.requestGeneration += 1;
	self.page = 1;
	self.hasMore = YES;
	self.isLoading = NO;
	self.loadError = nil;
	[self.items removeAllObjects];
	self.tableView.tableFooterView = nil;
	[self.tableView reloadData];

	[self loadPage:1];
}

- (void)loadPage:(NSInteger)page {
	if (self.isLoading || (page > 1 && !self.hasMore)) {
		return;
	}

	self.isLoading = YES;
	self.loadError = nil;

	if (page == 1) {
		[self.tableView reloadData];
	} else {
		[self.footerView showLoading];
		self.tableView.tableFooterView = self.footerView;
	}

	NSUInteger generation = self.requestGeneration;
	__weak IKCatalogViewController *weakSelf = self;

	[[IKAPIClient sharedClient] fetchAppsOfType:[self appType]
									   filters:self.filters
										 search:nil
										   page:page
									 completion:^(NSArray *apps, BOOL hasMore, NSError *error) {
		IKCatalogViewController *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.requestGeneration) {
			return;
		}

		strongSelf.isLoading = NO;

		if (error != nil) {
			strongSelf.loadError = error;
			NSLog(@"[IKClient] catalog page %ld failed: %@", (long)page, [error localizedDescription]);
			if (page == 1) {
				[strongSelf.refreshControl endRefreshing];
			}
			[strongSelf updateFooter];
			[strongSelf.tableView reloadData];
			return;
		}

		if (page == 1) {
			[strongSelf.items removeAllObjects];
		}

		[strongSelf.items addObjectsFromArray:apps];
		strongSelf.hasMore = hasMore;
		strongSelf.page = page + 1;
		strongSelf.loadError = nil;

		if (page == 1) {
			[strongSelf.refreshControl endRefreshing];
		}

		[strongSelf updateFooter];
		[strongSelf.tableView reloadData];
	}];
}

- (void)updateFooter {
	if (self.isLoading && self.items.count > 0) {
		[self.footerView showLoading];
		self.tableView.tableFooterView = self.footerView;
	} else if (self.loadError != nil && self.items.count > 0) {
		[self.footerView showErrorWithTarget:self action:@selector(retryLoadMore:)];
		self.tableView.tableFooterView = self.footerView;
	} else {
		self.tableView.tableFooterView = nil;
	}
}

- (void)retryLoadMore:(id)sender {
	[self loadPage:self.page];
}

#pragma mark - Categories

- (void)categoriesTapped:(id)sender {
	if (self.categories.count > 0) {
		[self presentCategoryPicker];
		return;
	}

	IKActivityHUD *hud = [IKActivityHUD showInView:self.view text:IKText(@"Фильтры…")];
	__weak IKCatalogViewController *weakSelf = self;

	[[IKAPIClient sharedClient] fetchFiltersForType:[self appType]
											completion:^(NSArray *categories, NSArray *versions, NSError *error) {
		IKCatalogViewController *strongSelf = weakSelf;
		[hud hide];

		if (strongSelf == nil) {
			return;
		}

		if (categories == nil) {
			UIAlertView *alert = [[UIAlertView alloc] initWithTitle:IKText(@"Фильтры")
															message:[error localizedDescription]
														   delegate:nil
												  cancelButtonTitle:IKText(@"Закрыть")
												  otherButtonTitles:nil];
			[alert show];
			return;
		}

		strongSelf.categories = categories;
		strongSelf.versions = versions;
		[strongSelf presentCategoryPicker];
	}];
}

- (void)presentCategoryPicker {
	__weak IKCatalogViewController *weakSelf = self;
	IKCategoryPickerViewController *picker =
		[[IKCategoryPickerViewController alloc] initWithCategories:self.categories
														versions:self.versions
														 filters:self.filters
													  completion:^(IKCatalogFilters *filters) {
		IKCatalogViewController *strongSelf = weakSelf;
		if (strongSelf == nil) {
			return;
		}

		strongSelf.filters = filters;
		strongSelf.navigationItem.prompt = filters.summary;
		[strongSelf loadFirstPage];
	}];

	UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:picker];
	[IKTheme styleNavigationBar:navigation.navigationBar];
	navigation.modalPresentationStyle = UIModalPresentationFormSheet;
	[self presentViewController:navigation animated:YES completion:nil];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.items.count > 0 ? self.items.count : 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return !self.items.count && self.loadError ? [IKLoadFailureView rowHeight] : tableView.rowHeight;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.items.count == 0) {
		static NSString *messageIdentifier = @"CatalogMessageCell";
		IKMessageCell *cell = (IKMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
										reuseIdentifier:messageIdentifier];
		}

		if (self.isLoading) {
			[cell showLoading];
		} else if (self.loadError != nil) {
			return [IKLoadFailureView retryCellForTable:tableView];
		} else {
			[cell setMessage:IKText(@"Здесь пока пусто")];
		}
		return cell;
	}

	static NSString *appIdentifier = @"CatalogAppCell";
	IKAppCell *cell = (IKAppCell *)[tableView dequeueReusableCellWithIdentifier:appIdentifier];
	if (cell == nil) {
		cell = [[IKAppCell alloc] initWithStyle:UITableViewCellStyleDefault
								reuseIdentifier:appIdentifier];
	}

	IKAppItem *app = [self.items objectAtIndex:indexPath.row];
	[cell configureWithApp:app];
	return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (indexPath.row >= self.items.count) {
		if (!self.isLoading && self.loadError != nil) {
			[self loadFirstPage];
		}
		return;
	}

	IKAppItem *app = [self.items objectAtIndex:indexPath.row];
	[IKAppDetailPresenter presentApp:app fromViewController:self];
}

- (void)tableView:(UITableView *)tableView
accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath {
	[self tableView:tableView didSelectRowAtIndexPath:indexPath];
}

#pragma mark - Infinite scrolling

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	[self.refreshControl scrollViewDidScroll:scrollView];

	if (self.refreshControl.isRefreshing ||
		self.isLoading || !self.hasMore || self.items.count == 0) {
		return;
	}

	CGFloat threshold = scrollView.contentSize.height - CGRectGetHeight(scrollView.bounds) - 160.0f;
	if (scrollView.contentOffset.y > threshold) {
		[self loadPage:self.page];
	}
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	[self.refreshControl scrollViewDidEndDragging:scrollView willDecelerate:decelerate];
}

@end
