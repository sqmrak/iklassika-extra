#import "UI/Common/IKTheme.h"
#import "UI/Common/IKSectionHeaderView.h"
#import "Core/IKLanguage.h"
#import "UI/Common/IKAboutController.h"
#import "IKSettingsViewController.h"

#import "Backend/IKAppInstaller.h"
#import "Backend/IKCurlTransport.h"
#import "Core/IKAccent.h"
#import "Backend/IKDiagnostics.h"
#import "Core/IKDesign.h"
#import "Core/IKEnvironment.h"
#import "Core/IKImageLoader.h"
#import "UI/Modern/IKModernAccentViewController.h"
#import "UI/Modern/IKModernDownloadQueueViewController.h"
#import "UI/Modern/IKModernNavigationController.h"
#import "UI/Modern/IKModernSectionHeaderView.h"
#import "UI/Modern/IKModernSettingsCell.h"
#import "UI/Modern/IKModernSwitch.h"
#import "UI/Modern/IKModernTheme.h"
#import "UI/Common/IKActivityHUD.h"
#import "UI/Common/IKDialog.h"
#import "UI/Common/IKMaterialYouViewController.h"

#import "Core/IKCustomization.h"
#import "IKColorPickerViewController.h"
#import "IKDownloadQueueViewController.h"

typedef enum {
	IKVersionRow,
	IKLanguageRow,
	IKBackgroundRow,
	IKQueueRow
} IKApplicationRow;

static NSString *IKLanguageName(BOOL english) {
	return english ? @"English" : @"Русский";
}

static UIImage *IKLanguageFlag(BOOL english) {
	CGRect bounds = CGRectMake(0, 0, 30, 20);
	UIGraphicsBeginImageContextWithOptions(bounds.size, NO, 0);
	CGContextRef ctx = UIGraphicsGetCurrentContext();
	if (!ctx) {
		UIGraphicsEndImageContext();
		return nil;
	}
	[[UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:3] addClip];
	[[UIColor whiteColor] setFill];
	UIRectFill(bounds);
	if (!english) {
		[[UIColor colorWithRed:0 green:0.224 blue:0.651 alpha:1] setFill];
		UIRectFill(CGRectMake(0, 7, 30, 7));
		[[UIColor colorWithRed:0.835 green:0.169 blue:0.118 alpha:1] setFill];
		UIRectFill(CGRectMake(0, 13, 30, 7));
	} else {
		[[UIColor colorWithRed:0.004 green:0.13 blue:0.41 alpha:1] setFill];
		UIRectFill(bounds);
		UIColor *red = [UIColor colorWithRed:0.784 green:0.063 blue:0.18 alpha:1];
		for (int pass = 0; pass < 2; ++pass) {
			[(pass ? red : [UIColor whiteColor]) setStroke];
			CGContextSetLineWidth(ctx, pass ? 2 : 4);
			CGContextMoveToPoint(ctx, 0, 0);
			CGContextAddLineToPoint(ctx, 30, 20);
			CGContextMoveToPoint(ctx, 30, 0);
			CGContextAddLineToPoint(ctx, 0, 20);
			CGContextStrokePath(ctx);
		}
		[[UIColor whiteColor] setFill];
		UIRectFill(CGRectMake(11, 0, 8, 20));
		UIRectFill(CGRectMake(0, 6, 30, 8));
		[red setFill];
		UIRectFill(CGRectMake(13, 0, 4, 20));
		UIRectFill(CGRectMake(0, 8, 30, 4));
	}
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

static NSString *const IKDevModeDefaultsKey = @"IKDevModeEnabled";

@interface IKSettingsViewController ()
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic) BOOL devMode;
@end

@implementation IKSettingsViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	BOOL modern = [IKDesign isModern];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)]) self.edgesForExtendedLayout = UIRectEdgeNone;
	self.title = IKText(@"Настройки");
	if (modern) {
		[IKModernTheme setNavigationTitle:self.title forViewController:self];
		self.navigationItem.leftBarButtonItem = [IKModernTheme backButtonForTarget:self action:@selector(closeTapped:)];
		self.navigationItem.rightBarButtonItem = [IKModernTheme barSpacerForItem:self.navigationItem.leftBarButtonItem];
	} else {
		UIGraphicsBeginImageContextWithOptions(CGSizeMake(16, 20), NO, 0);
		UIBezierPath *arrow = [UIBezierPath bezierPath];
		[arrow moveToPoint:CGPointMake(12, 2)];
		[arrow addLineToPoint:CGPointMake(4, 10)];
		[arrow addLineToPoint:CGPointMake(12, 18)];
		arrow.lineWidth = 3;
		arrow.lineJoinStyle = kCGLineJoinRound;
		[[UIColor whiteColor] setStroke];
		[arrow stroke];
		UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
		UIGraphicsEndImageContext();
		self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:image style:UIBarButtonItemStyleBordered target:self action:@selector(closeTapped:)];
	}
	_devMode = [[NSUserDefaults standardUserDefaults] boolForKey:IKDevModeDefaultsKey];
	self.view.backgroundColor = modern ? [IKModernTheme groupedPageColor] : [IKTheme backgroundColor];
	_tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:modern ? UITableViewStylePlain : UITableViewStyleGrouped];
	_tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	_tableView.dataSource = self;
	_tableView.delegate = self;
	_tableView.delaysContentTouches = NO;
	if (modern) {
		_tableView.backgroundColor = [IKModernTheme groupedPageColor];
		_tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
		_tableView.indicatorStyle = [IKModernTheme indicatorStyle];
	}
	if (!modern) [IKTheme styleTableBackground:_tableView];
	[self.view addSubview:_tableView];
}

- (CGFloat)scrollPosition {
	return self.tableView.contentOffset.y;
}

- (void)setScrollPosition:(CGFloat)y {
	[self.view layoutIfNeeded];
	[self.tableView layoutIfNeeded];
	CGFloat limit = MAX(0, self.tableView.contentSize.height - self.tableView.bounds.size.height);
	self.tableView.contentOffset = CGPointMake(0, MIN(limit, MAX(0, y)));
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	_devMode = [[NSUserDefaults standardUserDefaults] boolForKey:IKDevModeDefaultsKey];
	[self.tableView reloadData];
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
	return [IKEnvironment isIPad] || orientation == UIInterfaceOrientationPortrait;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return self.devMode ? 4 : 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0) return [IKDesign titles].count - [IKDesign firstStyle];
	if (section == 1) return [IKDesign isModern] ? 4 : ([IKCustomization isEnabled] ? 5 : 3);
	if (section == 2) return [IKAppInstaller isBackgroundInstallEnabled] ? IKQueueRow + 1 : IKQueueRow;
	return 8;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return [@[IKText(@"Оформление"), IKText(@"Тема"), IKText(@"Приложение"), IKText(@"Диагностика")] objectAtIndex:section];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	if (![IKDesign isModern]) {
		// ios 5 has no willDisplayHeaderView callback to recolor the grouped title
		if ([IKDesign isDark] && !NSClassFromString(@"UITableViewHeaderFooterView"))
			return [[IKSectionHeaderView alloc] initWithTitle:[self tableView:tableView titleForHeaderInSection:section]];
		return nil;
	}
	return [[IKModernSectionHeaderView alloc] initWithTitle:[self tableView:tableView titleForHeaderInSection:section]
		backgroundColor:[IKModernTheme groupedPageColor] largeFont:[IKDesign isExpressive]];
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
	if ([IKDesign isModern] || ![IKDesign isDark] || ![view respondsToSelector:@selector(textLabel)]) return;
	UILabel *title = [(UITableViewHeaderFooterView *)view textLabel];
	title.textColor = [IKTheme secondaryTextColor];
	title.shadowColor = [UIColor blackColor];
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return [IKDesign isModern] ? [IKModernSectionHeaderView height] : 38;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)path {
	return [IKDesign isModern] ? [IKModernSettingsCell rowHeight] : 46;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
	BOOL modern = [IKDesign isModern];
	NSInteger row = path.row;
	NSString *title = nil, *value = nil;
	BOOL selected = NO, more = NO;
	UIControl *control = nil;
	if (path.section == 0) {
		NSInteger style = row + [IKDesign firstStyle];
		title = [[IKDesign titles] objectAtIndex:style];
		selected = style == [IKDesign style];
	} else if (path.section == 1 && row < 2) {
		title = row == 0 ? IKText(@"Светлая") : IKText(@"Тёмная");
		selected = row == [IKDesign themeMode];
	} else if (path.section == 1 && modern) {
		title = row == 2 ? IKText(@"Чёрная") : IKText(@"Цвет акцента");
		selected = row == [IKDesign themeMode];
		more = row == 3;
		if (more) value = [IKCustomization accentName];
	} else if (path.section == 1) {
		title = [@[IKText(@"Свой цвет"), IKText(@"Цвет акцента"), IKText(@"Яркость")] objectAtIndex:row - 2];
		if (row == 2) {
			UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
			toggle.on = [IKCustomization isEnabled];
			[toggle addTarget:self action:@selector(customize:) forControlEvents:UIControlEventValueChanged];
			control = toggle;
		} else if (row == 3) {
			value = [IKCustomization accentName];
			more = YES;
		} else {
			UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, MIN(200, tableView.bounds.size.width * 0.44), 36)];
			slider.minimumValue = 25;
			slider.maximumValue = 75;
			slider.value = [IKCustomization barBrightness];
			slider.continuous = NO;
			[slider addTarget:self action:@selector(brightness:) forControlEvents:UIControlEventValueChanged];
			control = slider;
		}
	} else if (path.section == 2) {
		title = [@[IKText(@"Версия"), IKText(@"Язык"), IKText(@"Установка в фоне"), IKText(@"Очередь загрузок")] objectAtIndex:row];
		more = row != IKBackgroundRow;
		if (row == IKVersionRow) value = [IKEnvironment appVersion];
		if (row == IKLanguageRow) value = IKLanguageName(IKUsesEnglish());
		if (row == IKBackgroundRow) {
			control = modern ? (UIControl *)[[IKModernSwitch alloc] initWithFrame:CGRectZero] : [[UISwitch alloc] initWithFrame:CGRectZero];
			[(UISwitch *)control setOn:[IKAppInstaller isBackgroundInstallEnabled]];
			[control addTarget:self action:@selector(backgroundInstall:) forControlEvents:UIControlEventValueChanged];
		}
	} else {
		title = [@[IKText(@"Тест libcurl"), IKText(@"Тест сайта"), @"libcurl", @"mbedTLS", IKText(@"Очистить кэш"), IKText(@"Архитектура"), IKText(@"Палитра"), IKText(@"Выключить dev mode")] objectAtIndex:row];
		if (row == 2) value = [IKCurlTransport versionString];
		if (row == 3) value = [IKCurlTransport mbedtlsVersionString];
		if (row == 5) value = [IKEnvironment architecture];
		more = row == 0 || row == 1 || row == 6;
	}
	UIImage *flag = path.section == 2 && row == IKLanguageRow ? IKLanguageFlag(IKUsesEnglish()) : nil;
	control.accessibilityLabel = title;
	if (modern) {
		IKModernSettingsCell *cell = (id)[tableView dequeueReusableCellWithIdentifier:@"modern"];
		if (!cell) cell = [[IKModernSettingsCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"modern"];
		[cell configureWithTitle:title value:value checked:selected chevron:more];
		[cell setTrailingControl:control];
		[cell setFlag:flag];
		return cell;
	}
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"classic"];
	if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"classic"];
	[IKTheme styleCell:cell];
	cell.imageView.image = flag;
	cell.textLabel.text = title;
	cell.detailTextLabel.text = value;
	cell.detailTextLabel.adjustsFontSizeToFitWidth = YES;
	cell.accessoryView = control;
	cell.accessoryType = selected ? UITableViewCellAccessoryCheckmark : more ? UITableViewCellAccessoryDisclosureIndicator : UITableViewCellAccessoryNone;
	cell.selectionStyle = control ? UITableViewCellSelectionStyleNone : UITableViewCellSelectionStyleBlue;
	return cell;
}

- (void)customize:(UISwitch *)sender {
	[IKCustomization setEnabled:sender.on];
	[IKCustomization apply];
	[self.tableView reloadData];
}

- (void)brightness:(UISlider *)sender {
	[IKCustomization setBarBrightness:lround(sender.value)];
	[sender setValue:[IKCustomization barBrightness] animated:YES];
	[IKCustomization apply];
}

- (void)backgroundInstall:(UISwitch *)sender {
	[IKAppInstaller setBackgroundInstallEnabled:sender.on];
	NSArray *row = @[[NSIndexPath indexPathForRow:IKQueueRow inSection:2]];
	if (sender.on) [self.tableView insertRowsAtIndexPaths:row withRowAnimation:UITableViewRowAnimationFade];
	else [self.tableView deleteRowsAtIndexPaths:row withRowAnimation:UITableViewRowAnimationFade];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
	[tableView deselectRowAtIndexPath:path animated:YES];
	CGRect rect = [tableView rectForRowAtIndexPath:path];
	self.transitionPoint = [tableView convertPoint:CGPointMake(CGRectGetMaxX(rect) - 36, CGRectGetMidY(rect)) toView:self.view.window];
	NSInteger row = path.row;
	if (path.section == 0) {
		[IKDesign setStyle:(IKDesignStyle)(row + [IKDesign firstStyle])];
		return;
	}
	UIViewController *page = nil;
	if (path.section == 1) {
		if ([IKDesign isModern]) {
			if (row < 3) [IKDesign setThemeMode:(IKThemeMode)row];
			else page = [[IKModernAccentViewController alloc] init];
		} else if (row < 2) [IKDesign setThemeMode:(IKThemeMode)row];
		else if (row == 3) page = [[IKColorPickerViewController alloc] init];
	} else if (path.section == 2) {
		if (row == IKVersionRow) page = [[IKAboutController alloc] init];
		if (row == IKLanguageRow) [self chooseLanguage];
		if (row == IKQueueRow) page = [IKDesign isModern] ? (UIViewController *)[[IKModernDownloadQueueViewController alloc] init] : [[IKDownloadQueueViewController alloc] init];
	} else [self selectDevRow:row];
	if (page) [self.navigationController pushViewController:page animated:YES];
}

- (void)chooseLanguage {
	NSMutableArray *choices = [NSMutableArray arrayWithCapacity:2];
	BOOL english = IKUsesEnglish();
	for (NSInteger index = 0; index < 2; index++) {
		NSString *title = IKLanguageName(index == 1);
		BOOL selected = index == english;
		if ([IKDesign isModern]) {
			UIImage *flag = IKLanguageFlag(index == 1);
			[choices addObject:@{@"title": title, @"image": flag ?: [NSNull null], @"selected": @(selected)}];
		} else {
			[choices addObject:selected ? [title stringByAppendingString:@"  ✓"] : title];
		}
	}
	[IKDialog showTitle:IKText(@"Язык") message:nil buttons:choices cancelTitle:IKText(@"Отмена") handler:^(NSInteger index) {
		if (index < 0 || index > 1) return;
		if (!IKSetEnglish(index == 1)) {
			[IKDialog showTitle:IKText(@"Ошибка") message:IKText(@"Не удалось сохранить язык") buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
		}
	}];
}

- (void)setDevMode:(BOOL)enabled {
	_devMode = enabled;
	[[NSUserDefaults standardUserDefaults] setBool:enabled forKey:IKDevModeDefaultsKey];
	[self.tableView reloadData];
}

- (void)selectDevRow:(NSInteger)row {
	switch (row) {
		case 0: {
			IKActivityHUD *hud = [IKActivityHUD showInView:self.view text:@"libcurl…"];
			[IKDiagnostics runLibcurlTestWithCompletion:^(NSString *message) {
				[hud hide];
				[IKDialog showTitle:IKText(@"Тест libcurl") message:message buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
			}];
			break;
		}
		case 1: {
			IKActivityHUD *hud = [IKActivityHUD showInView:self.view text:@"iklassika.ru…"];
			[IKDiagnostics runSiteTestWithCompletion:^(NSString *message) {
				[hud hide];
				[IKDialog showTitle:IKText(@"Тест сайта") message:message buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
			}];
			break;
		}
		case 4:
			[[IKImageLoader sharedLoader] clearCache];
			[IKDialog showTitle:IKText(@"Кэш") message:IKText(@"Кэш изображений очищен.") buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
			break;
		case 6: {
			IKMaterialYouViewController *palette = [[IKMaterialYouViewController alloc] init];
			[self.navigationController pushViewController:palette animated:YES];
			break;
		}
		case 7:
			[self setDevMode:NO];
			[IKDialog showTitle:@"Dev mode" message:IKText(@"Dev mode выключен.") buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
			break;
		default:
			break;
	}
}

- (void)closeTapped:(id)sender {
	[self dismissViewControllerAnimated:YES completion:nil];
}

@end
