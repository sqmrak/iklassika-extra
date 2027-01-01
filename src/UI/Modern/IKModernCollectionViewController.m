#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"
#import "UI/Common/IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "IKModernCollectionViewController.h"

#import "Backend/IKAPIClient.h"
#import "IKModernAppRowCell.h"
#import "IKModernMessageCell.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"
#import "Models/IKCollection.h"

@interface IKModernCollectionViewController ()

@property (nonatomic, assign) long long collectionID;
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, copy) NSArray *apps;
@property (nonatomic, strong) NSError *loadError;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, assign) NSUInteger loadGeneration;

@end

@implementation IKModernCollectionViewController

- (id)initWithCollectionID:(long long)collectionID title:(NSString *)title {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_collectionID = collectionID;
		_screenTitle = [title copy];
		_apps = [NSArray array];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:self.screenTitle forViewController:self];
	[self useFlatBackButton];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKModernTheme backgroundColor];
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.tableView];

	[self load];
}

- (void)load {
	self.loadGeneration += 1;
	NSUInteger generation = self.loadGeneration;
	self.isLoading = YES;
	self.loadError = nil;
	[self.tableView reloadData];

	__weak IKModernCollectionViewController *weakSelf = self;
	[[IKAPIClient sharedClient] fetchCollectionWithID:self.collectionID
										   completion:^(IKCollection *collection, NSError *error) {
		IKModernCollectionViewController *strongSelf = weakSelf;
		if (strongSelf == nil || generation != strongSelf.loadGeneration) {
			return;
		}

		strongSelf.isLoading = NO;
		if (collection != nil) {
			strongSelf.apps = collection.apps;
			if (collection.name.length > 0) {
				[IKModernTheme setNavigationTitle:collection.name forViewController:strongSelf];
			}
		} else {
			strongSelf.loadError = error;
			NSLog(@"[IKClient] collection %lld failed: %@", strongSelf.collectionID, [error localizedDescription]);
		}

		[strongSelf.tableView reloadData];
	}];
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.apps.count > 0 ? (NSInteger)self.apps.count : 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (!self.apps.count && self.loadError) return [IKLoadFailureView rowHeight];
	return self.apps.count > 0 ? [IKModernAppRowCell rowHeight] : [IKModernMessageCell rowHeight];
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.apps.count == 0) {
		static NSString *messageIdentifier = @"ModernCollectionMessage";
		IKModernMessageCell *cell = (IKModernMessageCell *)[tableView dequeueReusableCellWithIdentifier:messageIdentifier];
		if (cell == nil) {
			cell = [[IKModernMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
											  reuseIdentifier:messageIdentifier];
		}

		if (self.isLoading) {
			[cell showLoading:IKText(@"Загрузка…")];
		} else if (self.loadError != nil) {
			return [IKLoadFailureView retryCellForTable:tableView];
		} else {
			[cell setMessage:IKText(@"В подборке пока пусто") isError:NO];
		}
		return cell;
	}

	static NSString *rowIdentifier = @"ModernCollectionRow";
	IKModernAppRowCell *cell = (IKModernAppRowCell *)[tableView dequeueReusableCellWithIdentifier:rowIdentifier];
	if (cell == nil) {
		cell = [[IKModernAppRowCell alloc] initWithStyle:UITableViewCellStyleDefault
										 reuseIdentifier:rowIdentifier];
	}

	[cell configureWithApp:[self.apps objectAtIndex:(NSUInteger)indexPath.row]];
	return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView
  willDisplayCell:(UITableViewCell *)cell
forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.apps.count == 0) {
		return;
	}

	/* the rows rise in one after another when the list arrives */
	[IKModernTheme animateAppearanceOfView:cell.contentView
									 delay:MIN(0.04 * (double)indexPath.row, 0.24)
									offset:14.0f];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (self.apps.count == 0) {
		if (!self.isLoading && self.loadError != nil) {
			[self load];
		}
		return;
	}

	IKModernAppRowCell *cell = (IKModernAppRowCell *)[tableView cellForRowAtIndexPath:indexPath];
	[IKAppDetailPresenter presentApp:[self.apps objectAtIndex:(NSUInteger)indexPath.row]
									  fromIconView:[cell heroIconView]
									  fromViewController:self];
}

@end
