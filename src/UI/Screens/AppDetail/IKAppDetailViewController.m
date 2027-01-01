#import "UI/Common/IKSectionHeaderView.h"
#import "Core/IKLanguage.h"
#import "UI/Common/IKCommentsView.h"
#import "UI/Common/IKEmojiLabel.h"
#import "IKAppDetailViewController.h"

#import "Backend/IKAPIClient.h"
#import "IKAppDetailHeaderView.h"
#import "IKScreenshotsCell.h"
#import "Models/IKAppItem.h"
#import "UI/Common/IKInstallFlow.h"
#import "UI/Common/IKMessageCell.h"
#import "UI/Common/IKSubtitleCell.h"
#import "UI/Common/IKTheme.h"

@interface IKAppDetailViewController ()

@property (nonatomic, strong) IKAppItem *app;
@property (nonatomic, strong) IKCommentsView *comments;
@property (nonatomic, strong) IKAppDetailHeaderView *headerView;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, copy) NSArray *sectionTitles;
@property (nonatomic, assign) BOOL hasAdditionalSection;
@property (nonatomic, assign) BOOL isLoadingDetail;
@property (nonatomic, assign) BOOL detailLoadFailed;
@property (nonatomic, strong) IKInstallFlow *installFlow;

@end

@implementation IKAppDetailViewController

- (id)initWithApp:(IKAppItem *)app {
	self = [super init];
	if (self) {
		_app = app;
		_sectionTitles = [NSArray array];
		_installFlow = [[IKInstallFlow alloc] initWithApp:app presenter:self];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKTheme setNavigationTitle:IKText(@"Приложение") forViewController:self];
	self.navigationItem.rightBarButtonItem = [IKTheme doneItemForTarget:self action:@selector(closeTapped:)];

	self.view.backgroundColor = [IKTheme sectionHeaderBackgroundColor];

	self.headerView = [[IKAppDetailHeaderView alloc] initWithFrame:CGRectZero];
	[self.headerView setInstallTarget:self action:@selector(installTapped:)];

	__weak IKAppDetailViewController *weakSelf = self;
	self.installFlow.busyHandler = ^(BOOL busy) {
		[weakSelf.headerView setInstallEnabled:!busy];
	};
	self.installFlow.closeHandler = ^{
		[weakSelf dismissViewControllerAnimated:YES completion:nil];
	};
	[self.view addSubview:self.headerView];

	self.tableView = [[UITableView alloc] initWithFrame:CGRectZero
												  style:UITableViewStyleGrouped];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.backgroundColor = [IKTheme sectionHeaderBackgroundColor];
	[IKTheme styleTableBackground:self.tableView];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									  UIViewAutoresizingFlexibleHeight;
	[self.view addSubview:self.tableView];
	self.comments = [[IKCommentsView alloc] initWithAppID:self.app.identifier parent:self];

	[self rebuildSections];
	[self.headerView configureWithApp:self.app];
	[self.tableView reloadData];
	[self loadDetailIfNeeded];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	CGFloat width = CGRectGetWidth(self.view.bounds);
	CGFloat height = CGRectGetHeight(self.view.bounds);
	CGFloat headerHeight = [self.headerView heightForWidth:width];

	self.headerView.frame = CGRectMake(0.0f, 0.0f, width, headerHeight);
	self.tableView.frame = CGRectMake(0.0f, headerHeight, width,
									  MAX(0.0f, height - headerHeight));
	CGFloat commentsHeight = [self.comments heightForWidth:width];
	if (self.comments.bounds.size.height != commentsHeight || self.comments.bounds.size.width != width) {
		self.comments.frame = CGRectMake(0, 0, width, commentsHeight);
		self.tableView.tableFooterView = self.comments;
	}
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

#pragma mark - Data

- (void)rebuildSections {
	NSMutableArray *titles = [NSMutableArray array];
	[titles addObject:@""];

	self.hasAdditionalSection = self.app.additionalDescription.length > 0;
	if (self.hasAdditionalSection) {
		[titles addObject:@""];
	}

	[titles addObject:IKText(@"Общие данные")];
	[titles addObject:IKText(@"Скриншоты")];
	self.sectionTitles = titles;
}

- (void)loadDetailIfNeeded {
	if (self.isLoadingDetail || self.app.identifier <= 0) {
		return;
	}

	self.isLoadingDetail = YES;
	if (!self.app.downloadLink.length) [self.headerView setInstallEnabled:NO];
	self.detailLoadFailed = NO;
	[self.tableView reloadData];

	__weak IKAppDetailViewController *weakSelf = self;
	[[IKAPIClient sharedClient] fetchAppDetailWithID:self.app.identifier
										  completion:^(IKAppItem *app, NSError *error) {
		IKAppDetailViewController *strongSelf = weakSelf;
		if (strongSelf == nil) {
			return;
		}

		strongSelf.isLoadingDetail = NO;
		if (!strongSelf.app.downloadLink.length) [strongSelf.headerView setInstallEnabled:YES];
		if (app != nil) {
			strongSelf.app = app;
			strongSelf.installFlow.app = app;
			[strongSelf rebuildSections];
			[strongSelf.headerView configureWithApp:app];
			[strongSelf.view setNeedsLayout];
		} else {
			strongSelf.detailLoadFailed = YES;
			NSLog(@"[IKClient] app detail failed: %@", [error localizedDescription]);
		}

		[strongSelf.tableView reloadData];
	}];
}

- (NSInteger)generalSectionIndex {
	return self.hasAdditionalSection ? 2 : 1;
}

- (NSInteger)screenshotsSectionIndex {
	return [self generalSectionIndex] + 1;
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return self.sectionTitles.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == [self generalSectionIndex]) {
		return 4;
	}

	return 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return section < [self generalSectionIndex] ? 0.01f : [IKTheme sectionHeaderHeight];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return title.length ? [[IKSectionHeaderView alloc] initWithTitle:title] : nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return [self.sectionTitles objectAtIndex:section];
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == [self generalSectionIndex]) {
		return [self valueCellForRow:indexPath.row inTableView:tableView];
	}

	if (indexPath.section == [self screenshotsSectionIndex]) {
		static NSString *screenshotsIdentifier = @"ScreenshotsCell";
		IKScreenshotsCell *cell = (IKScreenshotsCell *)
			[tableView dequeueReusableCellWithIdentifier:screenshotsIdentifier];
		if (cell == nil) {
			cell = [[IKScreenshotsCell alloc] initWithStyle:UITableViewCellStyleDefault
											reuseIdentifier:screenshotsIdentifier];
		}
		cell.presenter = self;
		[cell configureWithURLStrings:self.app.screenshotURLStrings];
		return cell;
	}

	BOOL isAdditional = self.hasAdditionalSection && indexPath.section == 1;
	NSString *text = isAdditional ? self.app.additionalDescription : self.app.appDescription;
	if (!text.length && self.isLoadingDetail) {
		static NSString *loadingIdentifier = @"LoadingDescription";
		IKMessageCell *loading = (IKMessageCell *)[tableView dequeueReusableCellWithIdentifier:loadingIdentifier];
		if (!loading) loading = [[IKMessageCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:loadingIdentifier];
		[loading showLoading];
		return loading;
	}

	static NSString *descriptionIdentifier = @"DescriptionCell";
	IKSubtitleCell *cell = (IKSubtitleCell *)[tableView dequeueReusableCellWithIdentifier:descriptionIdentifier];
	if (cell == nil) {
		cell = [[IKSubtitleCell alloc] initWithStyle:UITableViewCellStyleDefault
									 reuseIdentifier:descriptionIdentifier];
	}

	if (text.length == 0) {
		if (self.detailLoadFailed) {
			text = IKText(@"Не удалось загрузить. Нажмите, чтобы повторить.");
		} else {
			text = IKText(@"Описание отсутствует");
		}
	}

	[cell configureWithTitle:(isAdditional ? IKText(@"Дополнительное описание") : IKText(@"Описание"))
					subtitle:text];
	return cell;
}

- (UITableViewCell *)valueCellForRow:(NSInteger)row inTableView:(UITableView *)tableView {
	static NSString *valueIdentifier = @"ValueCell";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:valueIdentifier];
	if (cell == nil) {
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
									  reuseIdentifier:valueIdentifier];
		[IKTheme styleCell:cell];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		cell.accessoryType = UITableViewCellAccessoryNone;
	}

	NSArray *titles = [NSArray arrayWithObjects:IKText(@"Автор"), IKText(@"Категория"), IKText(@"Размер"), IKText(@"Требуется iOS"), nil];
	NSArray *values = [NSArray arrayWithObjects:
					   self.app.login.length > 0 ? self.app.login : @"—",
					   self.app.category.length > 0 ? self.app.category : @"—",
					   self.app.appSize.length > 0 ? self.app.appSize : @"—",
					   self.app.supports64Bit ? [self.app.iosVersion stringByAppendingString:@" · 64-bit"] :
					   (self.app.iosVersion.length ? self.app.iosVersion : @"—"),
					   nil];

	cell.textLabel.text = [titles objectAtIndex:row];
	cell.detailTextLabel.text = [values objectAtIndex:row];
	return cell;
}

#pragma mark - UITableViewDelegate

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == [self generalSectionIndex]) {
		return 44.0f;
	}
	if (indexPath.section == [self screenshotsSectionIndex]) {
		return 140.0f;
	}

	return 66.0f;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (indexPath.section == [self generalSectionIndex] ||
		indexPath.section == [self screenshotsSectionIndex]) {
		return;
	}

	BOOL isAdditional = self.hasAdditionalSection && indexPath.section == 1;
	NSString *text = isAdditional ? self.app.additionalDescription : self.app.appDescription;

	if (text.length == 0 && self.detailLoadFailed && !self.isLoadingDetail) {
		[self loadDetailIfNeeded];
		return;
	}

	NSString *title = isAdditional ? IKText(@"Дополнительное описание") : IKText(@"Описание");
	if (text.length == 0) {
		text = IKText(@"Описание отсутствует.");
	}

	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:title
													message:text
												   delegate:nil
										  cancelButtonTitle:IKText(@"Закрыть")
										  otherButtonTitles:nil];
	[alert show];
}

#pragma mark - Actions

- (void)installTapped:(id)sender {
	[self.installFlow begin];
}

- (void)closeTapped:(id)sender {
	[self dismissViewControllerAnimated:YES completion:nil];
}

@end
