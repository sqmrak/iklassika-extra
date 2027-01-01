#import "UI/Common/IKTheme.h"
#import "Core/IKLanguage.h"
#import "Core/IKDesign.h"
#import "UI/Modern/IKModernTheme.h"
#import "UI/Modern/IKModernSectionHeaderView.h"
#import "IKMaterialYouViewController.h"

#import "Core/IKAccent.h"
#import "Core/IKMaterialTheme.h"

static NSString *IKMaterialHex(UIColor *color) {
	CGFloat red = 0.0f, green = 0.0f, blue = 0.0f, alpha = 0.0f;
	[color getRed:&red green:&green blue:&blue alpha:&alpha];
	return [NSString stringWithFormat:@"#%02X%02X%02X",
			(int)roundf(red * 255.0f), (int)roundf(green * 255.0f),
			(int)roundf(blue * 255.0f)];
}

@interface IKMaterialRoleCell : UITableViewCell
@property (nonatomic, strong) UIView *swatch;
@end

@implementation IKMaterialRoleCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		_swatch = [[UIView alloc] initWithFrame:CGRectZero];
		_swatch.layer.cornerRadius = 4.0f;
		_swatch.layer.borderWidth = 1.0f;
		_swatch.layer.borderColor = [UIColor lightGrayColor].CGColor;
		[self.contentView addSubview:_swatch];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat height = CGRectGetHeight(self.contentView.bounds);
	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	self.swatch.frame = CGRectMake(16.0f, floorf((height - 28.0f) / 2.0f), 28.0f, 28.0f);
	self.textLabel.frame = CGRectMake(54.0f, 0.0f, MAX(0.0f, width - 54.0f - 100.0f), height);
	self.detailTextLabel.frame = CGRectMake(width - 100.0f - 16.0f, 0.0f, 100.0f, height);
}

@end

@interface IKMaterialYouViewController ()

@property (nonatomic, copy) NSArray *lightRoles;
@property (nonatomic, copy) NSArray *darkRoles;

@end

@implementation IKMaterialYouViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	self.title = @"Material You";
	self.tableView.rowHeight = 44.0f;
	if (![IKDesign isModern]) [IKTheme styleTableBackground:self.tableView];
	if ([IKDesign isModern]) {
		[IKModernTheme setNavigationTitle:self.title forViewController:self];
		self.navigationItem.hidesBackButton = YES;
		self.navigationItem.leftBarButtonItem = [IKModernTheme backButtonForTarget:self action:@selector(goBack)];
		self.navigationItem.rightBarButtonItem = [IKModernTheme barSpacerForItem:self.navigationItem.leftBarButtonItem];
		self.tableView.backgroundView = nil;
		self.tableView.backgroundColor = [IKModernTheme backgroundColor];
		self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	}
	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(accentDidChange:)
												 name:IKAccentDidChangeNotification
											   object:nil];
	[self reloadPalettes];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)accentDidChange:(NSNotification *)notification {
	[self reloadPalettes];
}

- (void)reloadPalettes {
	IKMaterialTheme *theme = [IKMaterialTheme sharedTheme];
	NSMutableArray *light = [NSMutableArray array];
	NSMutableArray *dark = [NSMutableArray array];
	for (NSString *name in [IKMaterialTheme orderedRoleNames]) {
		[light addObject:[NSDictionary dictionaryWithObjectsAndKeys:
			name, @"name", [theme colorForRole:name dark:NO], @"color", nil]];
		[dark addObject:[NSDictionary dictionaryWithObjectsAndKeys:
			name, @"name", [theme colorForRole:name dark:YES], @"color", nil]];
	}
	self.lightRoles = light;
	self.darkRoles = dark;
	[self.tableView reloadData];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 2;
}

- (NSArray *)rolesInSection:(NSInteger)section {
	return section == 0 ? self.lightRoles : self.darkRoles;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return [self rolesInSection:section].count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return section == 0 ? IKText(@"Светлая тема") : IKText(@"Тёмная тема");
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	static NSString *identifier = @"MaterialRoleCell";
	IKMaterialRoleCell *cell = (IKMaterialRoleCell *)
		[tableView dequeueReusableCellWithIdentifier:identifier];
	if (cell == nil) {
		cell = [[IKMaterialRoleCell alloc] initWithStyle:UITableViewCellStyleValue1
										reuseIdentifier:identifier];
	}

	NSDictionary *role = [[self rolesInSection:indexPath.section] objectAtIndex:indexPath.row];
	UIColor *color = [role objectForKey:@"color"];
	cell.textLabel.text = [role objectForKey:@"name"];
	cell.detailTextLabel.text = IKMaterialHex(color);
	cell.swatch.backgroundColor = color;
	if (![IKDesign isModern]) [IKTheme styleCell:cell];
	if ([IKDesign isModern]) {
		cell.backgroundColor = [IKModernTheme surfaceColor];
		cell.textLabel.font = [IKModernTheme mediumFontOfSize:14];
		cell.detailTextLabel.font = [IKModernTheme regularFontOfSize:13];
		cell.textLabel.textColor = [IKModernTheme textColor];
		cell.detailTextLabel.textColor = [IKModernTheme secondaryTextColor];
	}

	return cell;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	if (![IKDesign isModern]) return nil;
	return [[IKModernSectionHeaderView alloc] initWithTitle:[self tableView:tableView titleForHeaderInSection:section]
		backgroundColor:[IKModernTheme backgroundColor] largeFont:[IKDesign isExpressive]];
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return [IKDesign isModern] ? [IKModernSectionHeaderView height] : 38;
}

- (void)goBack {
	[self.navigationController popViewControllerAnimated:YES];
}

@end
