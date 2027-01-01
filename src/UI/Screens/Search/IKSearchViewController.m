#import "UI/Common/IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "IKSearchViewController.h"

#import "Backend/IKAPIClient.h"
#import "Models/IKAppItem.h"
#import "UI/Common/IKAppCell.h"
#import "UI/Common/IKListFooterView.h"
#import "UI/Common/IKMessageCell.h"
#import "UI/Common/IKRefreshControl.h"
#import "UI/Common/IKTheme.h"
#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"

@interface IKSearchViewController ()

@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UIBarButtonItem *cancelItem;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) IKListFooterView *footerView;
@property (nonatomic, strong) IKRefreshControl *refreshControl;
@property (nonatomic, copy) NSString *currentQuery;
@property (nonatomic, strong) NSError *loadError;
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, assign) BOOL hasSearched;
@property (nonatomic, assign) NSUInteger requestGeneration;

@end

@implementation IKSearchViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	self.items = [NSMutableArray array];

	self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 260.0f, 44.0f)];
	self.searchBar.delegate = self;
	/* let the navigation bar draw one continuous highlight behind the search field */
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(1, 1), NO, 0);
	self.searchBar.backgroundImage = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	self.searchBar.backgroundColor = [UIColor clearColor];
	self.searchBar.placeholder = IKText(@"Поиск игр и программ");
	self.searchBar.autocorrectionType = UITextAutocorrectionTypeNo;
	self.searchBar.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.searchBar.showsCancelButton = NO;
	self.searchBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.navigationItem.titleView = self.searchBar;

	UITextField *textField = [self textFieldInView:self.searchBar];
	textField.clearButtonMode = UITextFieldViewModeAlways;
	textField.returnKeyType = UIReturnKeySearch;

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds
												  style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									  UIViewAutoresizingFlexibleHeight;
	[IKTheme styleTableView:self.tableView];
	[self.view addSubview:self.tableView];

	self.footerView = [[IKListFooterView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 44.0f)];

	__weak IKSearchViewController *weakSelf = self;
	self.refreshControl = [[IKRefreshControl alloc] initWithScrollView:self.tableView
															  handler:^{
		[weakSelf refreshTriggered];
	}];
}

- (void)refreshTriggered {
	if (self.currentQuery.length == 0) {
		[self.refreshControl endRefreshing];
		return;
	}

	[self startSearchWithQuery:self.currentQuery];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	CGFloat availableWidth = CGRectGetWidth(self.view.bounds) - 130.0f;
	CGFloat width = MIN(520.0f, MAX(180.0f, availableWidth));
	CGRect frame = self.searchBar.frame;
	frame.size.width = width;
	self.searchBar.frame = frame;

	UITextField *textField = [self textFieldInView:self.searchBar];
	textField.clearButtonMode = UITextFieldViewModeAlways;
	textField.returnKeyType = UIReturnKeySearch;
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

#pragma mark - Search bar

- (UITextField *)textFieldInView:(UIView *)view {
	if ([view isKindOfClass:[UITextField class]]) {
		return (UITextField *)view;
	}

	for (UIView *subview in view.subviews) {
		UITextField *field = [self textFieldInView:subview];
		if (field != nil) {
			return field;
		}
	}

	return nil;
}

- (UIBarButtonItem *)cancelItem {
	if (_cancelItem == nil) {
		_cancelItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
																   target:self
																   action:@selector(cancelTapped:)];
	}

	return _cancelItem;
}

- (void)setCancelVisible:(BOOL)visible {
	self.navigationItem.rightBarButtonItem = visible ? [self cancelItem] : nil;
}

- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar {
	[self setCancelVisible:YES];
}

- (void)searchBarTextDidEndEditing:(UISearchBar *)searchBar {
	if (searchBar.text.length == 0) {
		[self setCancelVisible:NO];
	}
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
	[self setCancelVisible:searchText.length > 0 || searchBar.isFirstResponder];

	if ([searchText stringByTrimmingCharactersInSet:
		 [NSCharacterSet whitespaceAndNewlineCharacterSet]].length == 0) {
		[self clearResults];
	}
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
	NSString *query = [searchBar.text stringByTrimmingCharactersInSet:
					   [NSCharacterSet whitespaceAndNewlineCharacterSet]];

	if (query.length == 0) {
		[self clearResults];
		return;
	}

	[searchBar resignFirstResponder];
	[self setCancelVisible:YES];
	[self startSearchWithQuery:query];
}

#pragma mark - Data

- (void)startSearchWithQuery:(NSString *)query {
	self.currentQuery = query;
	self.hasSearched = YES;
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

- (void)clearResults {
	self.currentQuery = nil;
	self.hasSearched = NO;
	self.requestGeneration += 1;
	self.page = 1;
	self.hasMore = NO;
	self.isLoading = NO;
	self.loadError = nil;
	[self.items removeAllObjects];
	self.tableView.tableFooterView = nil;
	[self.tableView reloadData];
	[self.refreshControl endRefreshing];
}

- (void)loadPage:(NSInteger)page {
	if (self.isLoading || self.currentQuery.length == 0 ||
		(page > 1 && !self.hasMore)) {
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
	NSString *query = self.currentQuery;
	__weak IKSearchViewController *weakSelf = self;

	[[IKAPIClient sharedClient] fetchAppsOfType:nil
									   category:nil
										 search:query
										   page:page
									 completion:^(NSArray *apps, BOOL hasMore, NSError *error) {
		IKSearchViewController *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.requestGeneration) {
			return;
		}

		strongSelf.isLoading = NO;

		if (error != nil) {
			strongSelf.loadError = error;
			NSLog(@"[IKClient] search page %ld failed: %@", (long)page, [error localizedDescription]);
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

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (self.items.count > 0) {
		return self.items.count;
	}
	if (self.isLoading || self.loadError != nil || self.hasSearched) {
		return 1;
	}

	return 0;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return !self.items.count && self.loadError ? [IKLoadFailureView rowHeight] : tableView.rowHeight;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.items.count == 0) {
		static NSString *messageIdentifier = @"SearchMessageCell";
		IKMessageCell *cell = (IKMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
										reuseIdentifier:messageIdentifier];
		}

		if (self.isLoading) {
			[cell setMessage:IKText(@"Поиск…")];
		} else if (self.loadError != nil) {
			return [IKLoadFailureView retryCellForTable:tableView];
		} else {
			[cell setMessage:IKText(@"Ничего не найдено")];
		}
		return cell;
	}

	static NSString *appIdentifier = @"SearchAppCell";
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
			[self loadPage:1];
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

#pragma mark - Scrolling

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
	[self.searchBar resignFirstResponder];
}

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

#pragma mark - Actions

- (void)cancelTapped:(id)sender {
	self.searchBar.text = @"";
	[self.searchBar resignFirstResponder];
	[self setCancelVisible:NO];
	[self clearResults];
}

@end
