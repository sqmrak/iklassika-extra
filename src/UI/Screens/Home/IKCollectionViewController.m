#import "UI/Common/IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "IKCollectionViewController.h"

#import "Backend/IKAPIClient.h"
#import "Models/IKCollection.h"
#import "UI/Common/IKAppCell.h"
#import "UI/Common/IKMessageCell.h"
#import "UI/Common/IKTheme.h"
#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"

@interface IKCollectionViewController ()
@property (nonatomic, assign) long long collectionID;
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, copy) NSArray *apps;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSError *error;
@property (nonatomic, assign) BOOL loading;
@end

@implementation IKCollectionViewController
- (id)initWithCollectionID:(long long)collectionID title:(NSString *)title {
	self = [super init];
	if (self) {
		_collectionID = collectionID;
		_screenTitle = [title copy];
		_apps = [NSArray array];
	}
	return self;
}
- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = self.screenTitle;
	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	[IKTheme styleTableView:self.tableView];
	[self.view addSubview:self.tableView];
	[self loadCollection];
}
- (void)loadCollection {
	if (self.loading) return;
	self.loading = YES;
	self.error = nil;
	[self.tableView reloadData];
	__weak IKCollectionViewController *weakSelf = self;
	[[IKAPIClient sharedClient] fetchCollectionWithID:self.collectionID completion:^(IKCollection *collection, NSError *error) {
		IKCollectionViewController *strongSelf = weakSelf;
		if (strongSelf == nil) return;
		strongSelf.loading = NO;
		if (collection != nil) {
			strongSelf.apps = collection.apps;
			if (collection.name.length > 0) strongSelf.title = collection.name;
		} else {
			strongSelf.error = error;
			NSLog(@"[IKClient] collection %lld failed: %@", strongSelf.collectionID, [error localizedDescription]);
		}
		[strongSelf.tableView reloadData];
	}];
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.apps.count > 0 ? self.apps.count : 1;
}
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return !self.apps.count && self.error ? [IKLoadFailureView rowHeight] : tableView.rowHeight;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.apps.count == 0) {
		static NSString *identifier = @"CollectionMessage";
		IKMessageCell *cell = (IKMessageCell *)[tableView dequeueReusableCellWithIdentifier:identifier];
		if (cell == nil) cell = [[IKMessageCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
		if (self.error && !self.loading) return [IKLoadFailureView retryCellForTable:tableView];
		if (self.loading) [cell showLoading];
		else [cell setMessage:IKText(@"В подборке пока пусто")];
		return cell;
	}
	static NSString *identifier = @"CollectionApp";
	IKAppCell *cell = (IKAppCell *)[tableView dequeueReusableCellWithIdentifier:identifier];
	if (cell == nil) cell = [[IKAppCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
	[cell configureWithApp:[self.apps objectAtIndex:indexPath.row]];
	return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if (self.apps.count > 0) [IKAppDetailPresenter presentApp:[self.apps objectAtIndex:indexPath.row] fromViewController:self];
	else if (self.error != nil) [self loadCollection];
}
- (void)tableView:(UITableView *)tableView accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath {
	[self tableView:tableView didSelectRowAtIndexPath:indexPath];
}
- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
	return [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad || orientation == UIInterfaceOrientationPortrait;
}
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	return [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad ? UIInterfaceOrientationMaskAll : UIInterfaceOrientationMaskPortrait;
}
@end
