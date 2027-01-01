#import "Core/IKLanguage.h"
#import "IKModernCategoryPickerViewController.h"

#import "IKModernSettingsCell.h"
#import "IKModernTheme.h"

@interface IKModernCategoryPickerViewController ()

@property (nonatomic, copy) NSArray *categories;
@property (nonatomic, copy) NSString *selectedCategory;
@property (nonatomic, copy) void (^completion)(NSString *);
@property (nonatomic, strong) UITableView *tableView;

@end

@implementation IKModernCategoryPickerViewController

- (id)initWithCategories:(NSArray *)categories
		selectedCategory:(NSString *)selectedCategory
			  completion:(void (^)(NSString *))completion {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_categories = [categories copy];
		_selectedCategory = [selectedCategory copy];
		_completion = [completion copy];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:IKText(@"Категории") forViewController:self];
	self.navigationItem.rightBarButtonItem = [IKModernTheme flatBarButtonWithTitle:IKText(@"Закрыть")
																			target:self
																			action:@selector(closeTapped:)];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundColor = [IKModernTheme backgroundColor];
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.tableView];
}

- (NSString *)categoryAtRow:(NSInteger)row {
	return row == 0 ? nil : [self.categories objectAtIndex:(NSUInteger)row - 1];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return (NSInteger)self.categories.count + 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return [IKModernSettingsCell rowHeight];
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	static NSString *identifier = @"ModernCategoryRow";
	IKModernSettingsCell *cell = (IKModernSettingsCell *)[tableView dequeueReusableCellWithIdentifier:identifier];
	if (cell == nil) {
		cell = [[IKModernSettingsCell alloc] initWithStyle:UITableViewCellStyleDefault
										   reuseIdentifier:identifier];
	}

	NSString *category = [self categoryAtRow:indexPath.row];
	BOOL selected = category == nil ? self.selectedCategory.length == 0
									: [category isEqualToString:self.selectedCategory];
	[cell configureWithTitle:category.length > 0 ? category : IKText(@"Все категории")
					   value:nil
					checked:selected
				   chevron:NO];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	NSString *category = [self categoryAtRow:indexPath.row];
	void (^completion)(NSString *) = self.completion;
	[self dismissViewControllerAnimated:YES completion:^{
		if (completion != nil) {
			completion(category);
		}
	}];
}

- (void)closeTapped:(id)sender {
	[self dismissViewControllerAnimated:YES completion:nil];
}

@end
