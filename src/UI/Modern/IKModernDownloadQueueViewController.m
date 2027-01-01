#import "Core/IKDesign.h"
#import "UI/Common/IKProgress.h"
#import "Core/IKLanguage.h"
#import "IKModernDownloadQueueViewController.h"

#import <QuartzCore/QuartzCore.h>

#import "Backend/IKInstallJob.h"
#import "Backend/IKInstallQueue.h"
#import "IKModernMessageCell.h"
#import "IKModernTheme.h"

@interface IKModernJobCell : UITableViewCell

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) IKWaveProgress *wave;
@property (nonatomic, strong) UIView *track;
@property (nonatomic, strong) UIView *fill;
@property (nonatomic, assign) CGFloat progress;

- (void)configureWithJob:(IKInstallJob *)job;

@end

@implementation IKModernJobCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [IKModernTheme backgroundColor];
		self.contentView.backgroundColor = [IKModernTheme backgroundColor];

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [IKModernTheme mediumFontOfSize:16.0f];
		_titleLabel.textColor = [IKModernTheme textColor];
		_titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self.contentView addSubview:_titleLabel];

		_statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_statusLabel.backgroundColor = [UIColor clearColor];
		_statusLabel.font = [IKModernTheme regularFontOfSize:13.0f];
		_statusLabel.textColor = [IKModernTheme secondaryTextColor];
		_statusLabel.lineBreakMode = NSLineBreakByTruncatingTail;
		[self.contentView addSubview:_statusLabel];

		if ([IKDesign isExpressive]) {
			_wave = [[IKWaveProgress alloc] initWithFrame:CGRectZero];
			[self.contentView addSubview:_wave];
			return self;
		}
		_track = [[UIView alloc] initWithFrame:CGRectZero];
		_track.backgroundColor = [IKModernTheme surfaceColor];
		[self.contentView addSubview:_track];

		_fill = [[UIView alloc] initWithFrame:CGRectZero];
		_fill.backgroundColor = [IKModernTheme accentColor];
		[_track addSubview:_fill];
	}

	return self;
}

- (void)configureWithJob:(IKInstallJob *)job {
	self.titleLabel.text = job.title;
	self.statusLabel.text = [NSString stringWithFormat:@"%@ · %ld%%", job.status, (long)(job.progress * 100.0f)];
	self.progress = MAX(0.0f, MIN(1.0f, job.progress));
	[self.wave setFraction:self.progress failed:job.finished && !job.succeeded];
	self.fill.backgroundColor = job.finished && !job.succeeded
		? [IKModernTheme errorColor] : [IKModernTheme accentColor];
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	CGFloat left = [IKModernTheme columnOriginForContainerWidth:width] + [IKModernTheme margin];
	CGFloat contentWidth = MAX(0.0f, [IKModernTheme columnWidthForContainerWidth:width]
							   - 2.0f * [IKModernTheme margin]);

	self.titleLabel.frame = CGRectMake(left, 12.0f, contentWidth, 22.0f);
	self.statusLabel.frame = CGRectMake(left, 34.0f, contentWidth, 18.0f);
	self.wave.frame = CGRectMake(left, 54, contentWidth, 14);
	self.track.frame = CGRectMake(left, 58.0f, contentWidth, 4.0f);
	self.track.layer.cornerRadius = 2.0f;
	self.fill.frame = CGRectMake(0.0f, 0.0f, floorf(contentWidth * self.progress), 4.0f);
}

@end

@interface IKModernDownloadQueueViewController ()

@property (nonatomic, strong) UITableView *tableView;

@end

@implementation IKModernDownloadQueueViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:IKText(@"Очередь загрузок") forViewController:self];
	[self useFlatBackButton];
	self.navigationItem.rightBarButtonItem = [IKModernTheme flatBarButtonWithTitle:IKText(@"Очистить")
																			target:self
																			action:@selector(clearFinished:)];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKModernTheme backgroundColor];
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.tableView];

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

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	NSUInteger count = [IKInstallQueue sharedQueue].jobs.count;
	return count > 0 ? (NSInteger)count : 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return [IKInstallQueue sharedQueue].jobs.count > 0 ? 76.0f : [IKModernMessageCell rowHeight];
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	NSArray *jobs = [IKInstallQueue sharedQueue].jobs;
	if (jobs.count == 0) {
		static NSString *messageIdentifier = @"ModernQueueMessage";
		IKModernMessageCell *cell = (IKModernMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKModernMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
											  reuseIdentifier:messageIdentifier];
		}
		[cell setMessage:IKText(@"Загрузок пока нет") isError:NO];
		return cell;
	}

	static NSString *jobIdentifier = @"ModernQueueJob";
	IKModernJobCell *cell = (IKModernJobCell *)[tableView dequeueReusableCellWithIdentifier:jobIdentifier];
	if (cell == nil) {
		cell = [[IKModernJobCell alloc] initWithStyle:UITableViewCellStyleDefault
									  reuseIdentifier:jobIdentifier];
	}

	[cell configureWithJob:[jobs objectAtIndex:(NSUInteger)indexPath.row]];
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
