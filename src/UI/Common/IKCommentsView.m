#import "UI/Common/IKTheme.h"
#import "Core/IKLanguage.h"
#import "IKProgress.h"
#import "IKCommentsView.h"
#import "IKEmojiLabel.h"
#import "Backend/IKAPIClient.h"
#import "Core/IKDesign.h"
#import "Core/IKImageLoader.h"
#import "UI/Modern/IKModernTheme.h"
#import <QuartzCore/QuartzCore.h>

static UIButton *IKCommentButton(NSString *text, id target, SEL action) {
	UIButton *button = [UIButton buttonWithType:[IKDesign isModern] ? UIButtonTypeCustom : UIButtonTypeRoundedRect];
	[button setTitle:text forState:UIControlStateNormal];
	if ([IKDesign isModern]) {
		button.titleLabel.font = [IKModernTheme mediumFontOfSize:13];
		[button setTitleColor:[IKModernTheme searchTextColor] forState:UIControlStateNormal];
		button.backgroundColor = [IKModernTheme surfaceColor];
		button.layer.cornerRadius = [IKDesign isExpressive] ? 16 : 9;
	}
	[button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
	return button;
}

static UILabel *IKCommentLine(UIView *parent, NSString *text, CGFloat size, BOOL bold) {
	UILabel *label = [[IKEmojiLabel alloc] initWithFrame:CGRectZero];
	label.text = text;
	label.backgroundColor = [UIColor clearColor];
	label.font = [IKDesign isModern] ? (bold ? [IKModernTheme mediumFontOfSize:size] : [IKModernTheme regularFontOfSize:size])
		: (bold ? [UIFont boldSystemFontOfSize:size] : [UIFont systemFontOfSize:size]);
	label.textColor = [IKDesign isModern] ? [IKModernTheme textColor] : [IKTheme textColor];
	[parent addSubview:label];
	return label;
}

@interface IKCommentRow : UIView
@property (nonatomic, strong) UILabel *body;
@property (nonatomic, strong) UILabel *author;
@property (nonatomic, strong) UILabel *date;
@end

@implementation IKCommentRow
- (instancetype)initWithRecord:(NSDictionary *)row {
	self = [super initWithFrame:CGRectZero];
	if (!self) return nil;
	UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(10, 12, 40, 40)];
	avatar.layer.cornerRadius = 20;
	avatar.clipsToBounds = YES;
	avatar.contentMode = UIViewContentModeScaleAspectFill;
	avatar.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.2];
	[self addSubview:avatar];
	NSString *url = [row objectForKey:@"avatar"];
	if ([url hasPrefix:@"https://iklassika.ru/"]) {
		__weak UIImageView *image = avatar;
		[[IKImageLoader sharedLoader] loadImageForURLString:url completion:^(UIImage *value) { image.image = value; }];
	}
	_author = IKCommentLine(self, [row objectForKey:@"login"], 15, YES);
	_body = IKCommentLine(self, [row objectForKey:@"comment"], 15, NO);
	_body.numberOfLines = 0;
	NSString *date = [row objectForKey:@"date_time"];
	if (date.length >= 10) {
		NSArray *parts = [[date substringToIndex:10] componentsSeparatedByString:@"-"];
		date = [[[parts reverseObjectEnumerator] allObjects] componentsJoinedByString:@"."];
	}
	_date = IKCommentLine(self, date, 12, NO);
	_date.textColor = [IKDesign isModern] ? [IKModernTheme secondaryTextColor] : [IKTheme secondaryTextColor];
	if ([IKDesign isExpressive]) {
		self.backgroundColor = [IKModernTheme backgroundColor];
		self.layer.cornerRadius = 18;
		self.layer.borderWidth = 1;
		self.layer.borderColor = [IKModernTheme separatorColor].CGColor;
	}
	return self;
}

- (CGFloat)heightForWidth:(CGFloat)width {
	CGFloat content = MAX(1, width - 72);
	_author.frame = CGRectMake(60, 10, content, 21);
	CGFloat height = ceil([_body sizeThatFits:CGSizeMake(content, CGFLOAT_MAX)].height);
	_body.frame = CGRectMake(60, 34, content, height);
	_date.frame = CGRectMake(60, 39 + height, content, 22);
	return height + 70;
}
@end

@implementation IKCommentsView {
	__weak UIViewController *_parent;
	NSInteger _identifier;
	NSArray *_records;
	NSMutableArray *_rows;
	UILabel *_heading;
	UIButton *_more;
	IKSpinner *_spinner;
}

- (instancetype)initWithAppID:(NSInteger)identifier parent:(UIViewController *)parent {
	self = [super initWithFrame:CGRectZero];
	if (!self) return nil;
	_parent = parent;
	_identifier = identifier;
	_rows = [NSMutableArray array];
	_heading = IKCommentLine(self, IKText(@"Комментарии"), 18, YES);
	_heading.textAlignment = NSTextAlignmentCenter;
	_more = IKCommentButton(IKText(@"Загрузка…"), self, @selector(next));
	[self addSubview:_more];
	if (![IKDesign isModern]) {
		_spinner = [[IKSpinner alloc] initWithLargeStyle:NO];
		[self addSubview:_spinner];
	}
	if (![IKDesign isModern]) self.backgroundColor = [IKTheme backgroundColor];
	[self next];
	return self;
}

- (void)next {
	if (!_records) {
		_more.enabled = NO;
		if (_spinner) {
			_more.hidden = YES;
			[_spinner startAnimating];
		}
		__weak IKCommentsView *target = self;
		[[IKAPIClient sharedClient] fetchComments:_identifier completion:^(NSArray *records, NSError *error) {
			IKCommentsView *view = target;
			if (!view) return;
			view->_more.enabled = YES;
			[view->_spinner stopAnimating];
			view->_more.hidden = NO;
			if (error) {
				[view->_more setTitle:IKText(@"Повторить загрузку") forState:UIControlStateNormal];
				NSLog(@"%@", error.localizedDescription);
				return;
			}
			view->_records = records;
			[view next];
		}];
		return;
	}
	NSUInteger end = MIN(_records.count, _rows.count + 12);
	while (_rows.count < end) {
		IKCommentRow *row = [[IKCommentRow alloc] initWithRecord:[_records objectAtIndex:_rows.count]];
		[_rows addObject:row];
		[self addSubview:row];
	}
	_heading.text = _records.count ? [NSString stringWithFormat:IKText(@"Комментарии · %lu"), (unsigned long)_records.count] : IKText(@"Нет комментариев");
	_more.hidden = end == _records.count;
	[_more setTitle:IKText(@"Ещё комментарии") forState:UIControlStateNormal];
	[_parent.view setNeedsLayout];
}

- (CGFloat)heightForWidth:(CGFloat)width {
	CGFloat x = MAX(10, floor((width - 680) / 2));
	CGFloat w = MAX(1, width - 2 * x);
	_heading.frame = CGRectMake(x, 0, w, 42);
	CGFloat y = 44;
	for (IKCommentRow *row in _rows) {
		CGFloat height = [row heightForWidth:w];
		row.frame = CGRectMake(x, y, w, height);
		y += height + 6;
	}
	_spinner.frame = CGRectMake(floor(x + w / 2) - 10, y + 12, 20, 20);
	_more.frame = CGRectMake(x, y, w, 44);
	return y + ((_more.hidden && (!_spinner || _spinner.hidden)) ? 12 : 60);
}
@end
