#import "UI/Common/IKTheme.h"
#import "UI/Common/IKSectionHeaderView.h"
#import "Core/IKLanguage.h"
#import "IKDownloadQueueViewController.h"

#import "Backend/IKInstallJob.h"
#import "Backend/IKInstallQueue.h"

@implementation IKDownloadQueueViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	self.title = IKText(@"Очередь загрузок");
	self.tableView.rowHeight = 60.0f;
	[IKTheme styleTableBackground:self.tableView];
	self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
											 initWithTitle:IKText(@"Очистить")
											 style:UIBarButtonItemStyleBordered
											 target:self
											 action:@selector(clearFinished:)];

	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(queueDidChange:)
												 name:IKInstallQueueDidChangeNotification
											   object:nil];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)queueDidChange:(NSNotification *)notification {
	[self.tableView reloadData];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return [IKInstallQueue sharedQueue].jobs.count;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return title.length ? [[IKSectionHeaderView alloc] initWithTitle:title] : nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return IKText(@"Установки и загрузки IPA");
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	static NSString *identifier = @"InstallJobCell";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
	if (cell == nil) {
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
									  reuseIdentifier:identifier];
		[IKTheme styleCell:cell];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		UIProgressView *progress = [[UIProgressView alloc]
									initWithProgressViewStyle:UIProgressViewStyleDefault];
		progress.frame = CGRectMake(0.0f, 0.0f, 100.0f, 9.0f);
		cell.accessoryView = progress;
	}

	IKInstallJob *job = [[IKInstallQueue sharedQueue].jobs objectAtIndex:indexPath.row];
	cell.textLabel.text = job.title;
	cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %ld%%",
								 job.status, (long)(job.progress * 100.0f)];
	UIProgressView *progress = (UIProgressView *)cell.accessoryView;
	[progress setProgress:job.progress animated:YES];
	progress.progressTintColor = job.finished && !job.succeeded
		? [UIColor redColor] : [IKTheme accentColor];

	return cell;
}

#pragma mark - Actions

- (void)clearFinished:(id)sender {
	IKInstallQueue *queue = [IKInstallQueue sharedQueue];
	for (IKInstallJob *job in [queue jobs]) {
		if (job.finished) {
			[queue removeJob:job];
		}
	}
	[self.tableView reloadData];
}

@end
