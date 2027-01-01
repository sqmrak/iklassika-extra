#import "Core/IKLanguage.h"
#import "IKModernVersionPickerViewController.h"

#import "IKModernSectionHeaderView.h"
#import "IKModernSettingsCell.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"

@interface IKModernVersionPickerViewController ()

@property (nonatomic, copy) NSArray *versions;
@property (nonatomic, strong) IKAppItem *selectedVersion;
@property (nonatomic, copy) void (^completion)(IKAppItem *);
@property (nonatomic, strong) UITableView *tableView;

@end

@implementation IKModernVersionPickerViewController

- (id)initWithVersions:(NSArray *)versions
		selectedVersion:(IKAppItem *)selectedVersion
			completion:(void (^)(IKAppItem *))completion {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_versions = [versions copy];
		_selectedVersion = selectedVersion;
		_completion = [completion copy];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:IKText(@"Версии") forViewController:self];
	self.navigationItem.leftBarButtonItem = [IKModernTheme flatLeftBarButtonWithTitle:IKText(@"Отмена")
																			target:self
																			action:@selector(cancelTapped:)];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKModernTheme backgroundColor];
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.tableView];
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return (NSInteger)self.versions.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return [IKModernSettingsCell rowHeight];
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	static NSString *identifier = @"ModernVersionRow";
	IKModernSettingsCell *cell = (IKModernSettingsCell *)[tableView dequeueReusableCellWithIdentifier:identifier];
	if (cell == nil) {
		cell = [[IKModernSettingsCell alloc] initWithStyle:UITableViewCellStyleDefault
										   reuseIdentifier:identifier];
	}

	IKAppItem *version = [self.versions objectAtIndex:(NSUInteger)indexPath.row];
	NSString *ios = version.iosVersion.length > 0 ? version.iosVersion : @"—";
	[cell configureWithTitle:[NSString stringWithFormat:IKText(@"Версия %@"),
							  version.appVersion.length > 0 ? version.appVersion : @"—"]
					   value:[NSString stringWithFormat:@"iOS %@+", ios]
					checked:version == self.selectedVersion
				   chevron:NO];
	return cell;
}

#pragma mark - UITableViewDelegate

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return [IKModernSectionHeaderView height];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	return [[IKModernSectionHeaderView alloc] initWithTitle:IKText(@"Выберите версию для установки")
											backgroundColor:[IKModernTheme backgroundColor]
												  largeFont:NO];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	IKAppItem *version = [self.versions objectAtIndex:(NSUInteger)indexPath.row];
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
