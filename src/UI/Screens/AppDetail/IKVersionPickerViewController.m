#import "UI/Common/IKSectionHeaderView.h"
#import "Core/IKLanguage.h"
#import "IKVersionPickerViewController.h"

#import "Models/IKAppItem.h"
#import "UI/Common/IKTheme.h"

@interface IKVersionPickerViewController ()

@property (nonatomic, copy) NSArray *versions;
@property (nonatomic, strong) IKAppItem *selectedVersion;
@property (nonatomic, copy) void (^completion)(IKAppItem *);
@property (nonatomic, strong) UITableView *tableView;

@end

@implementation IKVersionPickerViewController

- (id)initWithVersions:(NSArray *)versions
		selectedVersion:(IKAppItem *)selectedVersion
			completion:(void (^)(IKAppItem *))completion {
	self = [super init];
	if (self) {
		_versions = [versions copy];
		_selectedVersion = selectedVersion;
		_completion = [completion copy];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKTheme setNavigationTitle:IKText(@"Версии") forViewController:self];
	self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
											  initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
											  target:self
											  action:@selector(cancelTapped:)];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds
												  style:UITableViewStyleGrouped];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									  UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKTheme sectionHeaderBackgroundColor];
	[IKTheme styleTableBackground:self.tableView];
	self.tableView.backgroundView = nil;
	self.tableView.rowHeight = 50.0f;
	[self.view addSubview:self.tableView];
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

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.versions.count;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return title.length ? [[IKSectionHeaderView alloc] initWithTitle:title] : nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return IKText(@"Выберите версию для установки");
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	static NSString *identifier = @"VersionCell";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
	if (cell == nil) {
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
									  reuseIdentifier:identifier];
		[IKTheme styleCell:cell];
		cell.textLabel.font = [UIFont systemFontOfSize:15.0f];
		cell.detailTextLabel.font = [UIFont systemFontOfSize:12.0f];
	}

	IKAppItem *version = [self.versions objectAtIndex:indexPath.row];
	cell.textLabel.text = [NSString stringWithFormat:IKText(@"Версия %@"),
						   version.appVersion.length > 0 ? version.appVersion : @"—"];
	NSString *ios = version.iosVersion.length > 0 ? version.iosVersion : @"—";
	cell.detailTextLabel.text = [NSString stringWithFormat:IKText(@"Требуется iOS %@"), ios];
	cell.accessoryType = version == self.selectedVersion
		? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;

	return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	IKAppItem *version = [self.versions objectAtIndex:indexPath.row];
	[self finishWithVersion:version];
}

- (void)cancelTapped:(id)sender {
	[self finishWithVersion:nil];
}

- (void)finishWithVersion:(IKAppItem *)version {
	if (self.isBeingDismissed || self.navigationController.isBeingDismissed) return;
	void (^completion)(IKAppItem *) = self.completion;
	self.completion = nil;
	self.view.userInteractionEnabled = NO;
	// the next dialog needs the detail view after UIKit removes this sheet
	[self dismissViewControllerAnimated:YES completion:^{
		if (completion) completion(version);
	}];
}

@end
