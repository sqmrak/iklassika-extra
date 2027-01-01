#import "Core/IKLanguage.h"
#import "Core/IKDesign.h"
#import <QuartzCore/QuartzCore.h>
#import "IKModernShelfCell.h"

#import "IKModernIconView.h"
#import "IKModernTheme.h"
#import "Models/IKAppItem.h"

static CGFloat const IKModernCardWidth = 92.0f;
static CGFloat const IKModernCardIconSide = 76.0f;
static CGFloat const IKModernCardSpacing = 12.0f;
static CGFloat const IKModernCardHeight = 132.0f;

@interface IKModernCardControl : UIControl

@property (nonatomic, strong) IKAppItem *app;
@property (nonatomic, strong) IKModernIconView *iconView;

- (id)initWithApp:(IKAppItem *)app;

@end

@implementation IKModernCardControl

- (id)initWithApp:(IKAppItem *)app {
	self = [super initWithFrame:CGRectMake(0.0f, 0.0f, IKModernCardWidth, IKModernCardHeight)];
	if (self) {
		_app = app;
		if ([IKDesign isExpressive]) {
			self.backgroundColor = [IKModernTheme surfaceColor];
			self.layer.cornerRadius = 20;
		}

		IKModernIconView *icon = [[IKModernIconView alloc] initWithSide:IKModernCardIconSide];
		icon.frame = CGRectMake(floorf((IKModernCardWidth - IKModernCardIconSide) / 2.0f), 0.0f,
								IKModernCardIconSide, IKModernCardIconSide);
		[icon setIconURLString:app.iconURLString];
		icon.userInteractionEnabled = NO;
		_iconView = icon;
		[self addSubview:icon];

		UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0.0f, IKModernCardIconSide + 6.0f,
																   IKModernCardWidth, 18.0f)];
		title.backgroundColor = [UIColor clearColor];
		title.font = [IKModernTheme mediumFontOfSize:13.0f];
		title.textColor = [IKModernTheme textColor];
		title.textAlignment = NSTextAlignmentCenter;
		title.lineBreakMode = NSLineBreakByTruncatingTail;
		title.text = app.title.length > 0 ? app.title : IKText(@"Без названия");
		title.userInteractionEnabled = NO;
		[self addSubview:title];

		UILabel *category = [[UILabel alloc] initWithFrame:CGRectMake(0.0f, IKModernCardIconSide + 24.0f,
																	  IKModernCardWidth, 16.0f)];
		category.backgroundColor = [UIColor clearColor];
		category.font = [IKModernTheme regularFontOfSize:11.0f];
		category.textColor = [IKModernTheme tertiaryTextColor];
		category.textAlignment = NSTextAlignmentCenter;
		category.lineBreakMode = NSLineBreakByTruncatingTail;
		category.text = app.category;
		category.userInteractionEnabled = NO;
		[self addSubview:category];
		if ([IKDesign isExpressive]) {
			for (UIView *part in self.subviews)
				part.center = CGPointMake(part.center.x, part.center.y + 8);
			category.textColor = [IKModernTheme secondaryTextColor];
		}
	}

	return self;
}

- (void)setHighlighted:(BOOL)highlighted {
	[super setHighlighted:highlighted];

	[UIView animateWithDuration:highlighted ? 0.1 : 0.25
						  delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
					 animations:^{
		self.transform = highlighted ? CGAffineTransformMakeScale(0.95f, 0.95f) : CGAffineTransformIdentity;
	}
					 completion:nil];
}

@end

@interface IKModernShelfCell ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, copy) NSArray *apps;

@end

@implementation IKModernShelfCell

+ (CGFloat)rowHeight {
	return IKModernCardHeight + 20.0f;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [IKModernTheme backgroundColor];
		self.contentView.backgroundColor = [IKModernTheme backgroundColor];

		_scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
		_scrollView.backgroundColor = [UIColor clearColor];
		_scrollView.showsHorizontalScrollIndicator = NO;
		_scrollView.showsVerticalScrollIndicator = NO;
		/* the cards are controls, a touch that starts a drag must still scroll */
		_scrollView.delaysContentTouches = NO;
		[self.contentView addSubview:_scrollView];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	CGFloat columnWidth = [IKModernTheme columnWidthForContainerWidth:width];
	self.scrollView.frame = CGRectMake([IKModernTheme columnOriginForContainerWidth:width], 0.0f,
									 columnWidth, CGRectGetHeight(self.contentView.bounds));
	[self layoutCards];
}

- (void)layoutCards {
	CGFloat x = [IKModernTheme margin];
	for (UIView *view in self.scrollView.subviews) {
		if (![view isKindOfClass:[IKModernCardControl class]]) {
			continue;
		}
		view.frame = CGRectMake(x, 6.0f, IKModernCardWidth, IKModernCardHeight);
		x += IKModernCardWidth + IKModernCardSpacing;
	}

	self.scrollView.contentSize = CGSizeMake(MAX(CGRectGetWidth(self.scrollView.bounds),
												 x - IKModernCardSpacing + [IKModernTheme margin]),
											 CGRectGetHeight(self.contentView.bounds));
}

- (void)prepareForReuse {
	[super prepareForReuse];

	[self clearCards];
}

- (void)clearCards {
	NSArray *cards = [self.scrollView.subviews copy];
	for (UIView *view in cards) {
		if ([view isKindOfClass:[IKModernCardControl class]]) {
			[view removeFromSuperview];
		}
	}
	self.scrollView.contentOffset = CGPointZero;
}

- (void)configureWithApps:(NSArray *)apps {
	[self clearCards];
	self.apps = apps;

	for (IKAppItem *app in apps) {
		IKModernCardControl *card = [[IKModernCardControl alloc] initWithApp:app];
		[card addTarget:self
				 action:@selector(cardTapped:)
	   forControlEvents:UIControlEventTouchUpInside];
		[self.scrollView addSubview:card];
	}

	[self setNeedsLayout];
}

- (void)cardTapped:(IKModernCardControl *)card {
	[self.shelfDelegate shelfCell:self didSelectApp:card.app iconView:card.iconView];
}

@end
