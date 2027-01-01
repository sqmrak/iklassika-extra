#import "Core/IKDesign.h"
#import <QuartzCore/QuartzCore.h>
#import "IKModernTabBar.h"

#import "IKModernTheme.h"

@interface IKModernTabItemControl : UIControl

@property (nonatomic, strong) UIView *indicator;
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImage *normalIcon;
@property (nonatomic, strong) UIImage *selectedIcon;

@end

@implementation IKModernTabItemControl

- (id)initWithTitle:(NSString *)title icon:(NSString *)icon {
	self = [super initWithFrame:CGRectZero];
	if (self) {
		self.isAccessibilityElement = YES;
		self.accessibilityLabel = title;
		if ([IKDesign isExpressive]) {
			_indicator = [[UIView alloc] initWithFrame:CGRectZero];
			_indicator.userInteractionEnabled = NO;
			_indicator.backgroundColor = [IKModernTheme surfaceColor];
			_indicator.layer.cornerRadius = 16;
			_indicator.alpha = 0;
			[self addSubview:_indicator];
		}
		_normalIcon = [IKModernTheme tintedIconNamed:icon color:[IKModernTheme tertiaryTextColor]];
		_selectedIcon = [IKModernTheme tintedIconNamed:icon color:[IKModernTheme accentColor]];

		_iconView = [[UIImageView alloc] initWithImage:_normalIcon];
		_iconView.contentMode = UIViewContentModeCenter;
		[self addSubview:_iconView];

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [IKModernTheme mediumFontOfSize:10.0f];
		_titleLabel.textAlignment = NSTextAlignmentCenter;
		_titleLabel.text = title;
		_titleLabel.textColor = [IKModernTheme tertiaryTextColor];
		[self addSubview:_titleLabel];
	}

	return self;
}

- (void)setSelected:(BOOL)selected {
	[super setSelected:selected];
	self.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
	if (self.indicator) {
		[UIView animateWithDuration:self.window ? 0.23 : 0 delay:0
			options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
			animations:^{
				self.indicator.alpha = selected ? 1 : 0;
				self.indicator.transform = selected ? CGAffineTransformIdentity : CGAffineTransformMakeScale(0.55, 0.85);
			} completion:nil];
	}

	self.iconView.image = selected ? self.selectedIcon : self.normalIcon;
	self.titleLabel.textColor = selected ? [IKModernTheme accentColor] : [IKModernTheme tertiaryTextColor];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.bounds);
	if (self.indicator) {
		self.indicator.bounds = CGRectMake(0, 0, MIN(64, MAX(0, width - 6)), 32);
		self.indicator.center = CGPointMake(width / 2, 22);
		self.iconView.frame = CGRectMake(0, 7, width, 30);
		self.titleLabel.frame = CGRectMake(0, 40, width, 16);
		return;
	}
	self.iconView.frame = CGRectMake(0.0f, 3.0f, width, 30.0f);
	self.titleLabel.frame = CGRectMake(0.0f, 33.0f, width, 13.0f);
}

@end

@interface IKModernTabBar ()

@property (nonatomic, copy) NSArray *controls;
@property (nonatomic, strong) UIView *topLine;

@end

@implementation IKModernTabBar

+ (CGFloat)height {
	return [IKDesign isExpressive] ? 62 : 49;
}

- (id)initWithItems:(NSArray *)items {
	self = [super initWithFrame:CGRectZero];
	if (self) {
		self.backgroundColor = [IKModernTheme backgroundColor];

		_topLine = [[UIView alloc] initWithFrame:CGRectZero];
		_topLine.backgroundColor = [[IKModernTheme tertiaryTextColor]
									colorWithAlphaComponent:[IKModernTheme isDark] ? 0.28f : 0.16f];
		[self addSubview:_topLine];

		NSMutableArray *controls = [NSMutableArray array];
		for (NSUInteger index = 0; index < items.count; index++) {
			NSDictionary *item = [items objectAtIndex:index];
			IKModernTabItemControl *control = [[IKModernTabItemControl alloc]
											   initWithTitle:[item objectForKey:@"title"]
											   icon:[item objectForKey:@"icon"]];
			control.tag = (NSInteger)index;
			[control addTarget:self
						action:@selector(itemTapped:)
			  forControlEvents:UIControlEventTouchUpInside];
			[self addSubview:control];
			[controls addObject:control];
		}

		_controls = controls;
		[self updateSelection];
	}

	return self;
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex {
	_selectedIndex = selectedIndex;
	[self updateSelection];
}

- (void)updateSelection {
	for (UIControl *control in self.controls) {
		control.selected = (NSUInteger)control.tag == self.selectedIndex;
	}
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.bounds);
	CGFloat height = CGRectGetHeight(self.bounds);
	CGFloat lineHeight = MAX(1.0f, [IKModernTheme hairline]);
	self.topLine.frame = CGRectMake(0.0f, 0.0f, width, lineHeight);

	NSUInteger count = self.controls.count;
	if (count == 0) {
		return;
	}

	CGFloat itemWidth = floorf(width / (CGFloat)count);
	for (NSUInteger index = 0; index < count; index++) {
		UIControl *control = [self.controls objectAtIndex:index];
		control.frame = CGRectMake(itemWidth * (CGFloat)index, 0.0f, itemWidth, height);
	}
}

- (void)itemTapped:(UIControl *)control {
	[self.delegate tabBar:self didSelectIndex:(NSUInteger)control.tag];
}

@end
