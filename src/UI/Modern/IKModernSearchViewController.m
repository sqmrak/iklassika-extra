#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"
#import "UI/Common/IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "IKModernSearchViewController.h"

#import <QuartzCore/QuartzCore.h>

#import "Backend/IKAPIClient.h"
#import "IKAppPager.h"
#import "IKModernAppRowCell.h"
#import "IKModernMessageCell.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"
#import "UI/Common/IKListFooterView.h"

NSString *const IKModernOpenSearchNotification = @"IKModernOpenSearchNotification";

static CGFloat const IKModernSearchBarHeight = 56.0f;

@interface IKSearchField : UITextField
@end

@implementation IKSearchField
- (void)drawPlaceholderInRect:(CGRect)rect {
	[[IKModernTheme searchTextColor] setFill];
	[self.placeholder drawInRect:rect withFont:self.font lineBreakMode:NSLineBreakByTruncatingTail];
}
@end

@interface IKModernSearchViewController ()

@property (nonatomic, strong) UIView *fieldContainer;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) IKAppPager *pager;
/* animate only rows that have not appeared yet */
@property (nonatomic, assign) NSInteger shownRowCount;
/* count animation delays from the first row of the latest page */
@property (nonatomic, assign) NSInteger batchStartRow;
@property (nonatomic, strong) IKListFooterView *footerView;
@property (nonatomic, copy) NSString *currentQuery;

@end

@implementation IKModernSearchViewController

- (void)clearQuery {
	self.searchField.text = @"";
	[self clearResults];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:IKText(@"Поиск") forViewController:self];

	self.fieldContainer = [[UIView alloc] initWithFrame:CGRectZero];
	self.fieldContainer.backgroundColor = [IKModernTheme backgroundColor];
	[self.view addSubview:self.fieldContainer];

	self.searchField = [[IKSearchField alloc] initWithFrame:CGRectZero];
	self.searchField.backgroundColor = [IKModernTheme surfaceColor];
	self.searchField.layer.cornerRadius = [IKModernTheme cardRadius];
	self.searchField.font = [IKModernTheme regularFontOfSize:15.0f];
	self.searchField.textColor = [IKModernTheme searchTextColor];
	self.searchField.placeholder = IKText(@"Поиск игр и программ");
	self.searchField.delegate = self;
	self.searchField.autocorrectionType = UITextAutocorrectionTypeNo;
	self.searchField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.searchField.returnKeyType = UIReturnKeySearch;
	self.searchField.keyboardAppearance = [IKModernTheme isDark] ? UIKeyboardAppearanceAlert : UIKeyboardAppearanceDefault;
	UIButton *clear = [UIButton buttonWithType:UIButtonTypeCustom];
	clear.frame = CGRectMake(0, 0, 36, 36);
	clear.accessibilityLabel = IKText(@"Очистить поиск");
	[clear setTitle:@"×" forState:UIControlStateNormal];
	clear.titleLabel.font = [IKModernTheme mediumFontOfSize:24];
	[clear setTitleColor:[IKModernTheme searchTextColor] forState:UIControlStateNormal];
	[clear addTarget:self action:@selector(clearQuery) forControlEvents:UIControlEventTouchUpInside];
	self.searchField.rightView = clear;
	self.searchField.rightViewMode = UITextFieldViewModeWhileEditing;
	self.searchField.contentVerticalAlignment = UIControlContentVerticalAlignmentCenter;

	UIImageView *glass = [[UIImageView alloc] initWithImage:
						  [IKModernTheme tintedIconNamed:@"search" color:[IKModernTheme searchTextColor]]];
	glass.contentMode = UIViewContentModeCenter;
	glass.frame = CGRectMake(0.0f, 0.0f, 40.0f, 38.0f);
	self.searchField.leftView = glass;
	self.searchField.leftViewMode = UITextFieldViewModeAlways;
	[self.fieldContainer addSubview:self.searchField];

	self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.backgroundColor = [IKModernTheme backgroundColor];
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.tableView];

	self.footerView = [[IKListFooterView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 44.0f)];

	__weak IKModernSearchViewController *weakSelf = self;
	self.pager = [[IKAppPager alloc] initWithFetcher:^(NSInteger page, IKAppPageCompletion completion) {
		IKModernSearchViewController *strongSelf = weakSelf;
		if (strongSelf == nil) {
			return;
		}
		[[IKAPIClient sharedClient] fetchAppsOfType:nil
										   category:nil
											 search:strongSelf.currentQuery
											   page:page
										 completion:completion];
	}];
	self.pager.didChange = ^{
		[weakSelf pagerDidChange];
	};
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	CGFloat width = CGRectGetWidth(self.view.bounds);
	CGFloat height = CGRectGetHeight(self.view.bounds);
	self.fieldContainer.frame = CGRectMake(0.0f, 0.0f, width, IKModernSearchBarHeight);
	self.tableView.frame = CGRectMake(0.0f, IKModernSearchBarHeight, width,
									  MAX(0.0f, height - IKModernSearchBarHeight));

	CGFloat left = [IKModernTheme columnOriginForContainerWidth:width] + [IKModernTheme margin];
	CGFloat fieldWidth = MAX(0.0f, [IKModernTheme columnWidthForContainerWidth:width]
							 - 2.0f * [IKModernTheme margin]);
	self.searchField.frame = CGRectMake(left, 9.0f, fieldWidth, 38.0f);
}

- (void)focusSearchField {
	[self view];
	[self.searchField becomeFirstResponder];
}

#pragma mark - Search

- (void)startSearchWithQuery:(NSString *)query {
	self.currentQuery = query;
	[self.pager reload];
}

- (void)clearResults {
	self.currentQuery = nil;
	[self.pager reset];
}

- (void)pagerDidChange {
	if (self.pager.items.count == 0) {
		self.shownRowCount = 0;
	}
	self.batchStartRow = self.shownRowCount;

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

#pragma mark - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	NSString *query = [textField.text stringByTrimmingCharactersInSet:
					   [NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (query.length == 0) {
		[self clearResults];
		return YES;
	}

	[textField resignFirstResponder];
	[self startSearchWithQuery:query];
	return YES;
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (self.pager.items.count > 0) {
		return (NSInteger)self.pager.items.count;
	}

	/* before the first search the list is empty and shows nothing */
	return self.currentQuery.length > 0 ? 1 : 0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.pager.items.count == 0) {
		static NSString *messageIdentifier = @"ModernSearchMessage";
		IKModernMessageCell *cell = (IKModernMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKModernMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
											  reuseIdentifier:messageIdentifier];
		}

		if (self.pager.isLoading) {
			[cell showLoading:IKText(@"Поиск…")];
		} else if (self.pager.error != nil) {
			return [IKLoadFailureView retryCellForTable:tableView];
		} else {
			[cell setMessage:IKText(@"Ничего не найдено") isError:NO];
		}
		return cell;
	}

	static NSString *rowIdentifier = @"ModernSearchRow";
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

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
	[self.searchField resignFirstResponder];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (self.pager.items.count == 0) {
		return;
	}

	CGFloat threshold = scrollView.contentSize.height - CGRectGetHeight(scrollView.bounds) - 160.0f;
	if (scrollView.contentOffset.y > threshold) {
		[self.pager loadMore];
	}
}

@end
