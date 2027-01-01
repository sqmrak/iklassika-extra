#import "UI/Common/IKSectionHeaderView.h"
#import "Core/IKLanguage.h"
#import "IKCategoryPickerViewController.h"

#import "UI/Common/IKTheme.h"

@interface IKCategoryPickerViewController ()

@property (nonatomic, copy) NSArray *categories;
@property (nonatomic, copy) NSString *selectedCategory;
@property (nonatomic, copy) void (^completion)(NSString *);
@property (nonatomic, strong) UITableView *tableView;

@end

@implementation IKCategoryPickerViewController

- (id)initWithCategories:(NSArray *)categories
		selectedCategory:(NSString *)selectedCategory
			  completion:(void (^)(NSString *))completion {
	self = [super init];
	if (self) {
		_categories = [categories copy];
		_selectedCategory = [selectedCategory copy];
		_completion = [completion copy];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKTheme setNavigationTitle:IKText(@"Категории") forViewController:self];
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

- (NSString *)categoryAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.row == 0) {
		return nil;
	}

	return [self.categories objectAtIndex:indexPath.row - 1];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.categories.count + 1;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return title.length ? [[IKSectionHeaderView alloc] initWithTitle:title] : nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return IKText(@"Фильтр по категории");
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

	NSString *category = [self categoryAtIndexPath:indexPath];
	cell.textLabel.text = category != nil ? category : IKText(@"Все категории");

	BOOL selected = (category == nil && self.selectedCategory.length == 0) ||
					(category != nil && [category isEqualToString:self.selectedCategory]);
	cell.accessoryType = selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;

	return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	NSString *category = [self categoryAtIndexPath:indexPath];
	if (self.completion != nil) {
		self.completion(category);
	}

	[self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - Actions

- (void)closeTapped:(id)sender {
	[self dismissViewControllerAnimated:YES completion:nil];
}

@end
