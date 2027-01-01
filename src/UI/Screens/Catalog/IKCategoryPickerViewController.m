#import "UI/Common/IKFilterRows.h"
#import "UI/Common/IKSectionHeaderView.h"
#import "Core/IKLanguage.h"
#import "IKCategoryPickerViewController.h"

#import "UI/Common/IKTheme.h"

@interface IKCategoryPickerViewController ()

@property (nonatomic, strong) IKFilterRows *rows;
@property (nonatomic, copy) void (^completion)(IKCatalogFilters *);
@property (nonatomic, strong) UITableView *tableView;

@end

@implementation IKCategoryPickerViewController

- (id)initWithCategories:(NSArray *)categories
				versions:(NSArray *)versions
				 filters:(IKCatalogFilters *)filters
			  completion:(void (^)(IKCatalogFilters *))completion {
	self = [super init];
	if (self) {
		_rows = [[IKFilterRows alloc] initWithFilters:filters categories:categories versions:versions];
		_completion = [completion copy];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKTheme setNavigationTitle:IKText(@"Фильтры") forViewController:self];
	self.navigationItem.rightBarButtonItem = [IKTheme doneItemForTarget:self action:@selector(closeTapped:)];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds
												  style:UITableViewStyleGrouped];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
									  UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKTheme sectionHeaderBackgroundColor];
	[IKTheme styleTableBackground:self.tableView];
	self.tableView.backgroundView = nil;
	self.tableView.rowHeight = 44.0f;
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
	return self.rows.count;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return title.length ? [[IKSectionHeaderView alloc] initWithTitle:title] : nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return IKText(@"Фильтры");
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	static NSString *identifier = @"CategoryCell";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
	if (cell == nil) {
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
									  reuseIdentifier:identifier];
		[IKTheme styleCell:cell];
		cell.textLabel.font = [UIFont systemFontOfSize:15.0f];
	}

	NSString *title = [self.rows titleAtRow:indexPath.row];
	BOOL selected = [self.rows checkedAtRow:indexPath.row];
	cell.textLabel.text = title;
	cell.accessoryType = selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
	cell.accessibilityLabel = title;
	cell.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
	return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	[self.rows selectRow:indexPath.row];
	[tableView reloadData];
	[tableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]
					atScrollPosition:UITableViewScrollPositionTop animated:NO];
}

- (void)closeTapped:(id)sender {
	void (^completion)(IKCatalogFilters *) = self.completion;
	IKCatalogFilters *filters = self.rows.filters;
	[self dismissViewControllerAnimated:YES completion:^{
		if (completion) completion(filters);
	}];
}

@end
