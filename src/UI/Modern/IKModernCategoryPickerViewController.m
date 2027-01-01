#import "UI/Common/IKFilterRows.h"
#import "Core/IKLanguage.h"
#import "IKModernCategoryPickerViewController.h"

#import "IKModernSettingsCell.h"
#import "IKModernTheme.h"

@interface IKModernCategoryPickerViewController ()

@property (nonatomic, strong) IKFilterRows *rows;
@property (nonatomic, copy) void (^completion)(IKCatalogFilters *);
@property (nonatomic, strong) UITableView *tableView;

@end

@implementation IKModernCategoryPickerViewController

- (id)initWithCategories:(NSArray *)categories
				versions:(NSArray *)versions
				 filters:(IKCatalogFilters *)filters
			  completion:(void (^)(IKCatalogFilters *))completion {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_rows = [[IKFilterRows alloc] initWithFilters:filters categories:categories versions:versions];
		_completion = [completion copy];
	}

	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:IKText(@"Фильтры") forViewController:self];
	self.navigationItem.rightBarButtonItem = [IKModernTheme flatBarButtonWithTitle:IKText(@"Готово")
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

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.rows.count;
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

	NSString *title = [self.rows titleAtRow:indexPath.row];
	BOOL selected = [self.rows checkedAtRow:indexPath.row];
	[cell configureWithTitle:title value:nil checked:selected chevron:NO];
	cell.accessibilityLabel = title;
	cell.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
	return cell;
}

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
