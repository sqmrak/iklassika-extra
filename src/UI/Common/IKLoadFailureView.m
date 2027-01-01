#import "IKLoadFailureView.h"
#import "Core/IKLanguage.h"
#import "Core/IKDesign.h"
#import "IKTheme.h"
#import "UI/Modern/IKModernTheme.h"

@implementation IKLoadFailureView {
	UIImageView *_face;
	UILabel *_message;
}

+ (CGFloat)rowHeight {
	return 222;
}

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (!self) return nil;
	self.userInteractionEnabled = NO;
	BOOL dark = [IKDesign isDark];
	UIColor *color = dark ? [UIColor colorWithRed:208/255.0 green:188/255.0 blue:1 alpha:1]
		: [UIColor colorWithRed:103/255.0 green:80/255.0 blue:164/255.0 alpha:1];
	_face = [[UIImageView alloc] initWithImage:[IKModernTheme tintedIconNamed:@"glyph-JetBrainsMonoFace" color:color]];
	[self addSubview:_face];
	_message = [[UILabel alloc] initWithFrame:CGRectZero];
	_message.backgroundColor = [UIColor clearColor];
	_message.textAlignment = NSTextAlignmentCenter;
	_message.numberOfLines = 0;
	_message.font = [IKDesign isModern] ? [IKModernTheme regularFontOfSize:14] : [UIFont systemFontOfSize:14];
	_message.textColor = [IKDesign isModern] ? [IKModernTheme textColor] : [IKTheme textColor];
	_message.text = IKLoadFailureMessage(NO);
	[self addSubview:_message];
	return self;
}

+ (UITableViewCell *)retryCellForTable:(UITableView *)table {
	NSString *identifier = @"IKLoadFailure";
	UITableViewCell *cell = [table dequeueReusableCellWithIdentifier:identifier];
	if (cell) return cell;
	cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	cell.backgroundColor = [IKDesign isModern] ? [IKModernTheme backgroundColor] : [IKTheme backgroundColor];
	IKLoadFailureView *failure = [[self alloc] initWithFrame:cell.contentView.bounds];
	failure.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	failure->_message.text = IKLoadFailureMessage(YES);
	cell.isAccessibilityElement = YES;
	cell.accessibilityLabel = failure->_message.text;
	cell.accessibilityTraits = UIAccessibilityTraitButton;
	[cell.contentView addSubview:failure];
	return cell;
}

- (CGSize)sizeThatFits:(CGSize)size {
	CGFloat width = MAX(1, MIN(520, size.width - 32));
	CGFloat height = [_message sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height;
	return CGSizeMake(size.width, 92 + ceil(height));
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = MAX(1, MIN(520, self.bounds.size.width - 32));
	CGFloat height = [self sizeThatFits:self.bounds.size].height;
	CGFloat x = CGRectGetMidX(self.bounds);
	CGFloat top = MAX(0, floor((self.bounds.size.height - height) / 2));
	_face.frame = CGRectMake(floor(x - 36), top, 72, 72);
	_message.frame = CGRectMake(floor(x - width / 2), top + 92, width, height - 92);
}
@end
