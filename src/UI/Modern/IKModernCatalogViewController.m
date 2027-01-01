#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"
#import "UI/Common/IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "IKModernCatalogViewController.h"

#import <QuartzCore/QuartzCore.h>

#import "Backend/IKAPIClient.h"
#import "IKAppPager.h"
#import "IKModernNavigationController.h"
#import "IKModernAppRowCell.h"
#import "IKModernCategoryPickerViewController.h"
#import "IKModernMessageCell.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"
#import "Models/IKCatalogFilters.h"
#import "UI/Common/IKActivityHUD.h"
#import "UI/Common/IKDialog.h"
#import "UI/Common/IKListFooterView.h"
#import "UI/Common/IKRefreshControl.h"

@interface IKModernCatalogViewController ()

@property (nonatomic, assign) IKCatalogKind kind;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) IKAppPager *pager;
/* animate only rows that have not appeared yet */
@property (nonatomic, assign) NSInteger shownRowCount;
/* count animation delays from the first row of the latest page */
@property (nonatomic, assign) NSInteger batchStartRow;
@property (nonatomic, strong) UIView *filterHeader;
@property (nonatomic, strong) UIButton *categoryButton;
@property (nonatomic, strong) IKListFooterView *footerView;
@property (nonatomic, strong) IKRefreshControl *refreshControl;
@property (nonatomic, copy) NSArray *categories;
@property (nonatomic, copy) NSArray *versions;
@property (nonatomic, strong) IKCatalogFilters *filters;

@end

@implementation IKModernCatalogViewController

- (id)initWithKind:(IKCatalogKind)kind {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_kind = kind;
		_filters = [[IKCatalogFilters alloc] init];
	}

	return self;
}

- (NSString *)appType {
	return self.kind == IKCatalogKindGames ? IKText(@"Игры") : IKText(@"Приложения");
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:(self.kind == IKCatalogKindGames ? IKText(@"Игры") : IKText(@"Программы"))
					forViewController:self];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKModernTheme backgroundColor];
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.tableView];

	self.categoryButton = [UIButton buttonWithType:UIButtonTypeCustom];
	self.categoryButton.titleLabel.font = [IKModernTheme mediumFontOfSize:14.0f];
	self.categoryButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
	self.categoryButton.contentEdgeInsets = UIEdgeInsetsMake(0.0f, 14.0f, 0.0f, 14.0f);
	self.categoryButton.backgroundColor = [IKModernTheme surfaceColor];
	self.categoryButton.layer.cornerRadius = [IKModernTheme cardRadius];
	[self.categoryButton setTitleColor:[IKModernTheme textColor] forState:UIControlStateNormal];
	[self.categoryButton addTarget:self
							action:@selector(categoriesTapped:)
				  forControlEvents:UIControlEventTouchUpInside];
	[self updateCategoryButton];

	self.filterHeader = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, CGRectGetWidth(self.view.bounds), 56.0f)];
	self.filterHeader.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.filterHeader.backgroundColor = [IKModernTheme backgroundColor];
	[self.filterHeader addSubview:self.categoryButton];
	self.tableView.tableHeaderView = self.filterHeader;

	self.footerView = [[IKListFooterView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 44.0f)];

	__weak IKModernCatalogViewController *weakSelf = self;
	self.refreshControl = [[IKRefreshControl alloc] initWithScrollView:self.tableView
															  handler:^{
		[weakSelf.pager reload];
	}];

	self.pager = [[IKAppPager alloc] initWithFetcher:^(NSInteger page, IKAppPageCompletion completion) {
		IKModernCatalogViewController *strongSelf = weakSelf;
		if (strongSelf == nil) {
			return;
		}
		[[IKAPIClient sharedClient] fetchAppsOfType:[strongSelf appType]
										   filters:strongSelf.filters
											 search:nil
											   page:page
										 completion:completion];
	}];
	self.pager.didChange = ^{
		[weakSelf pagerDidChange];
	};
	[self.pager reload];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	/* the filter button follows the readable column */
	CGFloat width = CGRectGetWidth(self.filterHeader.bounds);
	CGFloat left = [IKModernTheme columnOriginForContainerWidth:width] + [IKModernTheme margin];
	CGFloat buttonWidth = MAX(0.0f, [IKModernTheme columnWidthForContainerWidth:width]
							  - 2.0f * [IKModernTheme margin]);
	self.categoryButton.frame = CGRectMake(left, 6.0f, buttonWidth, 44.0f);
}

- (void)updateCategoryButton {
	NSString *name = self.filters.summary;
	[self.categoryButton setTitle:[NSString stringWithFormat:@"%@  ·  %@  ▾", IKText(@"Фильтры"), name]
						 forState:UIControlStateNormal];
}

#pragma mark - Pager

- (void)pagerDidChange {
	if (self.pager.items.count == 0) {
		self.shownRowCount = 0;
	}
	self.batchStartRow = self.shownRowCount;

	if (!self.pager.isLoading) {
		[self.refreshControl endRefreshing];
	}

	if (self.pager.isLoading && self.pager.items.count > 0) {
		[self.footerView showLoading];
		self.tableView.tableFooterView = self.footerView;
	} else if (self.pager.error != nil && self.pager.items.count > 0) {
		[self.footerView showErrorWithTarget:self action:@selector(retryLoadMore:)];
		self.tableView.tableFooterView = self.footerView;
	} else {
		self.tableView.tableFooterView = nil;
	}

	[self.tableView reloadData];
}

- (void)retryLoadMore:(id)sender {
	[self.pager loadMore];
}

#pragma mark - Categories

- (void)categoriesTapped:(id)sender {
	if (self.categories.count > 0) {
		[self presentCategoryPicker];
		return;
	}

	IKActivityHUD *hud = [IKActivityHUD showInView:self.view text:IKText(@"Фильтры…")];
	__weak IKModernCatalogViewController *weakSelf = self;
	[[IKAPIClient sharedClient] fetchFiltersForType:[self appType]
											completion:^(NSArray *categories, NSArray *versions, NSError *error) {
		IKModernCatalogViewController *strongSelf = weakSelf;
		[hud hide];
		if (strongSelf == nil) {
			return;
		}

		if (categories == nil) {
			[IKDialog showTitle:IKText(@"Фильтры")
						message:[error localizedDescription]
						buttons:nil
					cancelTitle:IKText(@"Закрыть")
						handler:nil];
			return;
		}

		strongSelf.categories = categories;
		strongSelf.versions = versions;
		[strongSelf presentCategoryPicker];
	}];
}

- (void)presentCategoryPicker {
	__weak IKModernCatalogViewController *weakSelf = self;
	IKModernCategoryPickerViewController *picker =
		[[IKModernCategoryPickerViewController alloc] initWithCategories:self.categories
														versions:self.versions
														 filters:self.filters
													  completion:^(IKCatalogFilters *filters) {
		IKModernCatalogViewController *strongSelf = weakSelf;
		if (strongSelf == nil) {
			return;
		}

		strongSelf.filters = filters;
		[strongSelf updateCategoryButton];
		[strongSelf.pager reload];
	}];

	UINavigationController *navigation = [[IKModernNavigationController alloc] initWithRootViewController:picker];
	[IKModernTheme styleNavigationBar:navigation.navigationBar];
	navigation.modalPresentationStyle = UIModalPresentationFormSheet;
	navigation.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
	[self presentViewController:navigation animated:YES completion:nil];
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.pager.items.count > 0 ? (NSInteger)self.pager.items.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.pager.items.count == 0) {
		static NSString *messageIdentifier = @"ModernCatalogMessage";
		IKModernMessageCell *cell = (IKModernMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKModernMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
											  reuseIdentifier:messageIdentifier];
		}

		if (self.pager.isLoading) {
			[cell showLoading:IKText(@"Загрузка…")];
		} else if (self.pager.error != nil) {
			return [IKLoadFailureView retryCellForTable:tableView];
		} else {
			[cell setMessage:IKText(@"Здесь пока пусто") isError:NO];
		}
		return cell;
	}

	static NSString *rowIdentifier = @"ModernCatalogRow";
	IKModernAppRowCell *cell = (IKModernAppRowCell *)[tableView dequeueReusableCellWithIdentifier:rowIdentifier];
	if (cell == nil) {
		cell = [[IKModernAppRowCell alloc] initWithStyle:UITableViewCellStyleDefault
										 reuseIdentifier:rowIdentifier];
	}

	[cell configureWithApp:[self.pager.items objectAtIndex:(NSUInteger)indexPath.row]];
	return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView
  willDisplayCell:(UITableViewCell *)cell
forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.pager.items.count == 0 || indexPath.row < self.shownRowCount) {
		return;
	}

	/* a new page rises in row by row, a row scrolled back into view does not play it again */
	NSTimeInterval delay = MIN(0.04 * (double)(indexPath.row - self.batchStartRow), 0.24);
	self.shownRowCount = indexPath.row + 1;
	[IKModernTheme animateAppearanceOfView:cell.contentView delay:delay offset:14.0f];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (!self.pager.items.count && self.pager.error) return [IKLoadFailureView rowHeight];
	return self.pager.items.count > 0 ? [IKModernAppRowCell rowHeight] : [IKModernMessageCell rowHeight];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (self.pager.items.count == 0) {
		if (!self.pager.isLoading && self.pager.error != nil) {
			[self.pager reload];
		}
		return;
	}

	IKAppItem *app = [self.pager.items objectAtIndex:(NSUInteger)indexPath.row];
	IKModernAppRowCell *cell = (IKModernAppRowCell *)[tableView cellForRowAtIndexPath:indexPath];
	[IKAppDetailPresenter presentApp:app fromIconView:[cell heroIconView] fromViewController:self];
}

#pragma mark - Scrolling

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	[self.refreshControl scrollViewDidScroll:scrollView];

	if (self.refreshControl.isRefreshing || self.pager.items.count == 0) {
		return;
	}

	CGFloat threshold = scrollView.contentSize.height - CGRectGetHeight(scrollView.bounds) - 160.0f;
	if (scrollView.contentOffset.y > threshold) {
		[self.pager loadMore];
	}
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	[self.refreshControl scrollViewDidEndDragging:scrollView willDecelerate:decelerate];
}

@end
