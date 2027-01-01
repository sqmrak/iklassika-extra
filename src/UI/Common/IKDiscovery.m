#import "IKLoadFailureView.h"
#import "UI/Common/IKTheme.h"
#import "Core/IKLanguage.h"
#import "IKProgress.h"
#import "IKAppCell.h"
#import "UI/Modern/IKModernAppRowCell.h"
#import "Core/ik_avatar.h"
#import "IKDiscovery.h"
#import "Core/IKDesign.h"
#import "Core/IKImageLoader.h"
#import "Core/IKEnvironment.h"
#import "Backend/IKAPIClient.h"
#import "Models/IKAppItem.h"
#import "Models/IKCollection.h"
#import "Models/IKFeature.h"
#import "UI/Modern/IKModernTheme.h"
#import "UI/Modern/IKModernCollectionViewController.h"
#import "UI/Screens/Home/IKCollectionViewController.h"
#import "UI/Screens/AppDetail/IKAppDetailPresenter.h"
#import <QuartzCore/QuartzCore.h>

typedef enum { IKGames, IKGroups, IKAuthors, IKProfile } IKDirectoryKind;

static UILabel *IKLine(UIView *parent, NSString *text, CGFloat size, BOOL bold) {
	UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
	label.text = text;
	label.backgroundColor = [UIColor clearColor];
	label.font = [IKDesign isModern] ? (bold ? [IKModernTheme mediumFontOfSize:size] : [IKModernTheme regularFontOfSize:size])
		: (bold ? [UIFont boldSystemFontOfSize:size] : [UIFont systemFontOfSize:size]);
	label.textColor = [IKDesign isModern] ? (bold ? [IKModernTheme textColor] : [IKModernTheme secondaryTextColor])
		: (bold ? [IKTheme textColor] : [IKTheme secondaryTextColor]);
	[parent addSubview:label];
	return label;
}

@interface IKProfileBanner : UIView
- (void)applyAvatar:(UIImage *)avatar;
@end

@implementation IKProfileBanner
+ (Class)layerClass {
	return [CAGradientLayer class];
}

- (void)applyAvatar:(UIImage *)avatar {
	if (!avatar.CGImage) return;
	uint8_t pixels[32 * 32 * 4] = {0};
	CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
	CGContextRef context = CGBitmapContextCreate(pixels, 32, 32, 8, 128, space,
		kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
	CGColorSpaceRelease(space);
	if (!context) return;
	CGContextDrawImage(context, CGRectMake(0, 0, 32, 32), avatar.CGImage);
	CGContextRelease(context);
	uint8_t rgb[2][3];
	if (!ik_avatar_colors(pixels, sizeof(pixels), rgb)) return;

	NSMutableArray *stops = [NSMutableArray array];
	BOOL dark = [IKDesign isDark];
	for (int i = 0; i < 2; i++) {
		CGFloat weight = i ? 0.13 : 0.24;
		CGFloat base = dark ? 0.04 : 1 - weight;
		UIColor *color = [UIColor colorWithRed:base + weight * rgb[i][0] / 255
			green:base + weight * rgb[i][1] / 255 blue:base + weight * rgb[i][2] / 255 alpha:1];
		[stops addObject:(id)color.CGColor];
	}
	CAGradientLayer *gradient = (CAGradientLayer *)self.layer;
	gradient.startPoint = CGPointZero;
	gradient.endPoint = CGPointMake(1, 1);
	gradient.colors = stops;
}
@end

static UIImageView *IKPicture(UIView *parent, NSString *url, CGFloat radius) {
	UIImageView *image = [[UIImageView alloc] initWithFrame:CGRectZero];
	image.contentMode = UIViewContentModeScaleAspectFill;
	image.clipsToBounds = YES;
	image.layer.cornerRadius = radius;
	[parent addSubview:image];
	__weak UIImageView *target = image;
	[[IKImageLoader sharedLoader] loadImageForURLString:url completion:^(UIImage *bitmap) {
		target.image = bitmap;
		UIView *host = target.superview;
		if ([host isKindOfClass:[IKProfileBanner class]]) [(IKProfileBanner *)host applyAvatar:bitmap];
	}];
	return image;
}

@interface IKDirectoryController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic) IKDirectoryKind kind;
@property (nonatomic, strong) IKFeature *author;
@end

@interface IKTile : UIControl
@property (nonatomic, weak) UIViewController *owner;
@property (nonatomic) IKDirectoryKind kind;
@property (nonatomic, strong) id item;
@property (nonatomic, strong) UIImageView *icon;
@property (nonatomic, strong) UIImageView *banner;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *detail;
@end

@implementation IKTile
- (instancetype)initWithItem:(id)item kind:(IKDirectoryKind)kind owner:(UIViewController *)owner {
	self = [super initWithFrame:CGRectZero];
	if (!self) return nil;
	_kind = kind;
	_owner = owner;
	_item = item;
	self.isAccessibilityElement = YES;
	self.accessibilityTraits = UIAccessibilityTraitButton;
	self.clipsToBounds = YES;
	self.layer.cornerRadius = [IKDesign isExpressive] ? 22 : 10;
	if (kind == IKGames || kind == IKGroups || [IKDesign isExpressive])
		self.backgroundColor = [IKDesign isModern] ? [IKModernTheme surfaceColor] : [IKTheme sectionHeaderBackgroundColor];
	if (kind == IKGames) {
		IKAppItem *app = item;
		_icon = IKPicture(self, app.iconURLString, 10);
		_banner = IKPicture(self, app.bannerImage, 0);
		_nameLabel = IKLine(self, app.title, 15, YES);
		NSString *category = [NSString stringWithFormat:IKText(@"Версия %@"), app.appVersion ?: @"—"];
		_detail = IKLine(self, [NSString stringWithFormat:@"%@ · iOS %@", category ?: @"", app.iosVersion ?: @"—"], 12, NO);
	} else {
		IKFeature *feature = item;
		_icon = IKPicture(self, feature.image, kind == IKAuthors ? 26 : 0);
		_nameLabel = IKLine(self, feature.title, 15, YES);
		if (kind == IKAuthors) _detail = IKLine(self, feature.subtitle, 13, NO);
		else {
			_icon.contentMode = UIViewContentModeScaleAspectFit;
			_nameLabel.textAlignment = NSTextAlignmentCenter;
			_nameLabel.numberOfLines = 2;
		}
	}
	self.accessibilityLabel = _nameLabel.text;
	self.accessibilityValue = _detail.text;
	[self addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat w = self.bounds.size.width;
	if (_kind == IKGroups) {
		_icon.frame = CGRectMake(8, 10, w - 16, 103);
		_nameLabel.frame = CGRectMake(5, 115, w - 10, 42);
		return;
	}
	if (_kind == IKGames) _banner.frame = CGRectMake(0, 0, w, 127);
	CGFloat top = _kind == IKGames ? 127 : 0;
	CGFloat side = 52;
	_icon.frame = CGRectMake(10, top + (self.bounds.size.height - top - side) / 2, side, side);
	CGFloat left = side + 20;
	_nameLabel.adjustsFontSizeToFitWidth = YES;
	_nameLabel.frame = CGRectMake(left, top + 14, w - left - 7, 21);
	_detail.frame = CGRectMake(left, top + 35, w - left - 7, 32);
	_detail.numberOfLines = 2;
}

- (void)setHighlighted:(BOOL)highlighted {
	[super setHighlighted:highlighted];
	[UIView animateWithDuration:0.14 animations:^{
		self.transform = highlighted ? CGAffineTransformMakeScale(0.96, 0.96) : CGAffineTransformIdentity;
	}];
}

- (void)open {
	UIViewController *page;
	if (_kind == IKAuthors) {
		IKDirectoryController *profile = [[IKDirectoryController alloc] init];
		profile.kind = IKProfile;
		profile.author = _item;
		page = profile;
	} else if (_kind == IKGroups) {
		IKFeature *feature = _item;
		Class type = [IKDesign isModern] ? [IKModernCollectionViewController class] : [IKCollectionViewController class];
		page = [[type alloc] initWithCollectionID:feature.collectionID title:feature.title];
	} else {
		[IKAppDetailPresenter presentApp:_item fromIconView:_icon fromViewController:_owner];
		return;
	}
	[_owner.navigationController pushViewController:page animated:YES];
}
@end

static CGFloat IKTileHeight(IKDirectoryKind kind) {
	return kind == IKGroups ? 164 : kind == IKGames ? 202 : 80;
}

static CGFloat IKTileWidth(IKDirectoryKind kind) {
	if ([IKEnvironment isIPad]) {
		if (kind == IKGroups) return 176;
		if (kind == IKAuthors) return 189;
		if (kind == IKGames) return 236;
	}
	return kind == IKGroups ? 193 : kind == IKAuthors ? 207 : 280;
}

@interface IKStrip : UIScrollView
@property (nonatomic) IKDirectoryKind kind;
@end

@implementation IKStrip
- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat available = self.bounds.size.width - 28;
	NSUInteger columns = MAX(1, floor((available + 12) / (IKTileWidth(_kind) + 12)));
	CGFloat w = floor((available + 12) / columns) - 12;
	if (columns == 1) w = MIN(available, IKTileWidth(_kind));
	NSUInteger rows = _kind == IKAuthors ? 2 : 1;
	NSUInteger i = 0;
	for (UIView *tile in self.subviews) {
		if (![tile isKindOfClass:[IKTile class]]) continue;
		tile.frame = CGRectMake(14 + (i / rows) * (w + 12), (i % rows) * 86, w, IKTileHeight(_kind));
		i++;
	}
	CGSize size = CGSizeMake(16 + ((i + rows - 1) / rows) * (w + 12), self.bounds.size.height);
	if (!CGSizeEqualToSize(size, self.contentSize)) self.contentSize = size;
}
@end

@implementation IKDiscovery {
	__weak UIViewController *_owner;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = CGRectGetWidth(self.bounds);
	BOOL wide = width >= 600;
	for (NSInteger i = 0; i < 2; i++) {
		UILabel *title = (UILabel *)[self viewWithTag:100 + i];
		if (!title) continue;
		CGFloat left = wide ? 98 : 14;
		title.textAlignment = wide ? NSTextAlignmentCenter : NSTextAlignmentLeft;
		title.frame = CGRectMake(left, i * 228, MAX(1, width - left - 98), 48);
	}
}

- (void)addItems:(NSArray *)items kind:(IKDirectoryKind)kind y:(CGFloat)y {
	IKStrip *strip = [[IKStrip alloc] initWithFrame:CGRectMake(0, y, self.bounds.size.width, kind == IKAuthors ? 166 : IKTileHeight(kind))];
	strip.kind = kind;
	strip.showsHorizontalScrollIndicator = NO;
	strip.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	for (id item in items) [strip addSubview:[[IKTile alloc] initWithItem:item kind:kind owner:_owner]];
	[self addSubview:strip];
}

+ (UITableViewCell *)games:(NSArray *)apps owner:(UIViewController *)owner {
	UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	cell.backgroundColor = [IKDesign isModern] ? [IKModernTheme backgroundColor] : [IKTheme backgroundColor];
	IKDiscovery *shelf = [[self alloc] initWithFrame:cell.contentView.bounds];
	shelf->_owner = owner;
	shelf.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	[shelf addItems:apps kind:IKGames y:6];
	[cell.contentView addSubview:shelf];
	return cell;
}

+ (void)showGroups:(NSArray *)groups authors:(NSArray *)authors inTable:(UITableView *)table owner:(UIViewController *)owner {
	if (!groups.count && !authors.count) {
		table.tableFooterView = nil;
		return;
	}
	IKDiscovery *shelf = [[self alloc] initWithFrame:CGRectMake(0, 0, table.bounds.size.width, 460)];
	shelf->_owner = owner;
	shelf.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	CGFloat w = shelf.bounds.size.width;
	for (NSInteger i = 0; i < 2; i++) {
		CGFloat y = 228 * i;
		UILabel *title = IKLine(shelf, i ? IKText(@"Разработчики") : IKText(@"Игровые подборки"), 18, YES);
		title.frame = CGRectMake(14, y, MAX(1, w - 112), 48);
		title.tag = 100 + i;
		title.adjustsFontSizeToFitWidth = YES;
		title.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		UIButton *all = [UIButton buttonWithType:UIButtonTypeCustom];
		all.frame = CGRectMake(w - 94, y + 2, 84, 44);
		all.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
		all.tag = i ? IKAuthors : IKGroups;
		[all setTitle:IKText(@"См. все ›") forState:UIControlStateNormal];
		if ([IKDesign isModern]) {
			all.titleLabel.font = [IKModernTheme mediumFontOfSize:14];
			[all setTitleColor:[IKModernTheme accentColor] forState:UIControlStateNormal];
		} else {
			[IKTheme styleGlossyButton:all];
		}
		[all addTarget:shelf action:@selector(showAll:) forControlEvents:UIControlEventTouchUpInside];
		[shelf addSubview:all];
		NSArray *items = i ? authors : groups;
		if (items.count) [shelf addItems:items kind:all.tag y:y + 48];
		else IKLine(shelf, IKText(@"Не удалось загрузить раздел"), 14, NO).frame = CGRectMake(14, y + 48, w - 28, 44);
	}
	table.tableFooterView = shelf;
}

- (void)showAll:(UIButton *)sender {
	IKDirectoryController *page = [[IKDirectoryController alloc] init];
	page.kind = sender.tag;
	[_owner.navigationController pushViewController:page animated:YES];
}

+ (void)resizeFooter:(UITableView *)table {
	UIView *footer = table.tableFooterView;
	if (!footer || footer.bounds.size.width == table.bounds.size.width) return;
	footer.frame = CGRectMake(0, 0, table.bounds.size.width, footer.bounds.size.height);
	table.tableFooterView = footer;
}
@end

@implementation IKDirectoryController {
	UIScrollView *_scroll;
	NSMutableArray *_tiles;
	UITableView *_appTable;
	NSArray *_apps;
	UIView *_profile;
	UILabel *_appsTitle;
	IKLoadFailureView *_failure;
	UIButton *_more;
	IKSpinner *_spinner;
	NSUInteger _page;
	NSArray *_metrics;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = _author ? _author.title : _kind == IKGroups ? IKText(@"Игровые подборки") : IKText(@"Разработчики");
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)]) self.edgesForExtendedLayout = UIRectEdgeNone;
	if ([IKDesign isModern]) {
		[IKModernTheme setNavigationTitle:self.title forViewController:self];
		self.navigationItem.hidesBackButton = YES;
		self.navigationItem.leftBarButtonItem = [IKModernTheme backButtonForTarget:self action:@selector(back)];
		self.navigationItem.rightBarButtonItem = [IKModernTheme barSpacerForItem:self.navigationItem.leftBarButtonItem];
	}
	_scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
	_scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	_scroll.backgroundColor = [IKDesign isModern] ? [IKModernTheme backgroundColor] : [IKTheme backgroundColor];
	[self.view addSubview:_scroll];
	_tiles = [NSMutableArray array];
	_more = [IKDesign isModern] ? [IKModernTheme accentButtonWithTitle:IKText(@"Ещё")] : [UIButton buttonWithType:UIButtonTypeRoundedRect];
	[_more addTarget:self action:@selector(loadNext) forControlEvents:UIControlEventTouchUpInside];
	[_scroll addSubview:_more];
	if (![IKDesign isModern]) {
		_spinner = [[IKSpinner alloc] initWithLargeStyle:NO];
		[_scroll addSubview:_spinner];
	}
	[self loadNext];
}

- (void)back {
	[self.navigationController popViewControllerAnimated:YES];
}

- (void)loadNext {
	_more.enabled = NO;
	if (_spinner) {
		_more.hidden = YES;
		[_spinner startAnimating];
	}
	_failure.hidden = YES;
	[self.view setNeedsLayout];
	[_more setTitle:IKText(@"Загрузка…") forState:UIControlStateNormal];
	__weak IKDirectoryController *target = self;
	void (^receive)(NSArray *, BOOL, NSError *) = ^(NSArray *items, BOOL more, NSError *error) {
		IKDirectoryController *page = target;
		if (!page) return;
		page->_more.enabled = YES;
		[page->_spinner stopAnimating];
		[page->_more setTitle:error ? IKText(@"Повторить") : IKText(@"Ещё") forState:UIControlStateNormal];
		page->_more.hidden = !error && !more;
		if (error) {
			if (!page->_tiles.count) {
				if (!page->_failure) {
					page->_failure = [[IKLoadFailureView alloc] initWithFrame:CGRectZero];
					[page->_scroll addSubview:page->_failure];
				}
				page->_failure.hidden = NO;
				[page.view setNeedsLayout];
			}
			NSLog(@"%@", error.localizedDescription);
			return;
		}
		page->_page++;
		for (id item in items) {
			IKTile *tile = [[IKTile alloc] initWithItem:item kind:page.kind owner:page];
			[page->_tiles addObject:tile];
			[page->_scroll addSubview:tile];
		}
		[page.view setNeedsLayout];
	};
	if (!_author) {
		[[IKAPIClient sharedClient] fetchDirectory:_kind == IKAuthors page:_page + 1 completion:receive];
		return;
	}
	[[IKAPIClient sharedClient] fetchAuthor:_author.title completion:^(IKCollection *collection, NSArray *stats, NSError *error) {
		IKDirectoryController *page = target;
		if (!page) return;
		if (error) {
			receive(nil, NO, error);
			return;
		}
		page->_apps = [collection.apps copy];
		[page buildHeader:stats];
	}];
}

- (void)buildHeader:(NSArray *)stats {
	[_scroll removeFromSuperview];
	_appTable = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	_appTable.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	_appTable.dataSource = self;
	_appTable.delegate = self;
	if ([IKDesign isModern]) {
		_appTable.backgroundColor = [IKModernTheme backgroundColor];
		_appTable.separatorStyle = UITableViewCellSeparatorStyleNone;
		_appTable.indicatorStyle = [IKModernTheme indicatorStyle];
		_appTable.rowHeight = [IKModernAppRowCell rowHeight];
	} else {
		[IKTheme styleTableView:_appTable];
	}
	[self.view addSubview:_appTable];
	UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 201)];
	_appTable.tableHeaderView = header;
	_profile = [[IKProfileBanner alloc] initWithFrame:CGRectZero];
	_profile.backgroundColor = [IKDesign isModern] ? [IKModernTheme surfaceColor] : [IKTheme sectionHeaderBackgroundColor];
	_profile.clipsToBounds = YES;
	_profile.layer.cornerRadius = [IKDesign isExpressive] ? 28 : 12;
	[header addSubview:_profile];
	_appsTitle = IKLine(header, IKText(@"Приложения"), 20, YES);
	_appsTitle.textAlignment = NSTextAlignmentCenter;
	IKPicture(_profile, _author.image, 30).frame = CGRectMake(16, 16, 60, 60);
	IKLine(_profile, _author.title, 20, YES).frame = CGRectMake(88, 17, 182, 30);
	IKLine(_profile, _author.subtitle, 14, NO).frame = CGRectMake(88, 47, 182, 24);
	NSMutableArray *labels = [NSMutableArray array];
	NSArray *names = @[IKText(@"Скачиваний"), IKText(@"Просмотров"), IKText(@"Рейтинг")];
	for (NSUInteger i = 0; i < stats.count; i++) {
		UILabel *label = IKLine(_profile, [NSString stringWithFormat:@"%@\n%@", [stats objectAtIndex:i], [names objectAtIndex:i]], 13, YES);
		label.numberOfLines = 2;
		label.textAlignment = NSTextAlignmentCenter;
		[labels addObject:label];
	}
	_metrics = labels;
	[_spinner stopAnimating];
	_scroll = nil;
	[self.view setNeedsLayout];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return _apps.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	IKAppItem *app = [_apps objectAtIndex:indexPath.row];
	if ([IKDesign isModern]) {
		IKModernAppRowCell *cell = (IKModernAppRowCell *)[tableView dequeueReusableCellWithIdentifier:@"ModernApp"];
		if (!cell) cell = [[IKModernAppRowCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"ModernApp"];
		[cell configureWithApp:app];
		return cell;
	}
	IKAppCell *cell = (IKAppCell *)[tableView dequeueReusableCellWithIdentifier:@"App"];
	if (!cell) cell = [[IKAppCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"App"];
	[cell configureWithApp:app];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	IKAppItem *app = [_apps objectAtIndex:indexPath.row];
	UITableViewCell *cell = [tableView cellForRowAtIndexPath:indexPath];
	UIView *icon = [cell isKindOfClass:[IKModernAppRowCell class]] ? [(IKModernAppRowCell *)cell heroIconView] : nil;
	[IKAppDetailPresenter presentApp:app fromIconView:icon fromViewController:self];
}

- (void)tableView:(UITableView *)tableView accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath {
	[self tableView:tableView didSelectRowAtIndexPath:indexPath];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGFloat width = MIN(1080, self.view.bounds.size.width - 28);
	CGFloat x = floor((self.view.bounds.size.width - width) / 2);
	CGFloat y = 12;
	if (_profile) {
		BOOL wide = width > 600;
		_profile.frame = CGRectMake(x, y, width, wide || !_metrics.count ? 92 : 149);
		CGFloat left = wide ? 278 : 0;
		CGFloat span = (width - left) / 3;
		for (UILabel *label in _metrics) {
			label.frame = CGRectMake(left, wide ? 18 : 84, span, 56);
			left += span;
		}
		y += _profile.bounds.size.height + 12;
		_appsTitle.frame = CGRectMake(x, y, width, 32);
		y += 40;
		UIView *header = _appTable.tableHeaderView;
		CGRect bounds = CGRectMake(0, 0, _appTable.bounds.size.width, y);
		if (!CGSizeEqualToSize(header.bounds.size, bounds.size)) {
			header.frame = bounds;
			_appTable.tableHeaderView = header;
		}
		return;
	}
	NSInteger columns = MAX(1, floor((width + 10) / (IKTileWidth(_kind) + 10)));
	CGFloat w = floor((width + 10) / columns) - 10;
	CGFloat height = IKTileHeight(_kind);
	NSUInteger i = 0;
	for (IKTile *tile in _tiles) {
		tile.frame = CGRectMake(x + (i % columns) * (w + 10), y + (i / columns) * (height + 10), w, height);
		i++;
	}
	y += ((i + columns - 1) / columns) * (height + 10);
	if (_failure && !_failure.hidden) {
		CGFloat height = [_failure sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height;
		_failure.frame = CGRectMake(x, y + 12, width, height);
		y += height + 32;
	}
	_spinner.frame = CGRectMake(floor(x + width / 2) - 10, y + 12, 20, 20);
	_more.frame = CGRectMake(x, y, width, 44);
	_scroll.contentSize = CGSizeMake(_scroll.bounds.size.width, y + ((_more.hidden && (!_spinner || _spinner.hidden)) ? 8 : 60));
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
	return [IKEnvironment isIPad] || orientation == UIInterfaceOrientationPortrait;
}
@end
