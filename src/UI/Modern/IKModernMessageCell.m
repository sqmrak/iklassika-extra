#import "Core/IKDesign.h"
#import "UI/Common/IKProgress.h"
#import "IKModernMessageCell.h"

#import "IKModernTheme.h"

@implementation IKModernMessageCell {
	IKSpinner *_spinner;
}

+ (CGFloat)rowHeight {
	return 96.0f;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [IKModernTheme backgroundColor];
		self.contentView.backgroundColor = [IKModernTheme backgroundColor];
		self.textLabel.backgroundColor = [UIColor clearColor];
		self.textLabel.font = [IKModernTheme regularFontOfSize:14.0f];
		self.textLabel.textAlignment = NSTextAlignmentCenter;
		self.textLabel.numberOfLines = 0;
	}

	return self;
}

- (void)showLoading:(NSString *)message {
	[self setMessage:message isError:NO];
	if (![IKDesign isExpressive]) return;
	if (!_spinner) {
		_spinner = [[IKSpinner alloc] initWithLargeStyle:YES];
		[self.contentView addSubview:_spinner];
	}
	[_spinner startAnimating];
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	if (!_spinner || _spinner.hidden) return;
	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	_spinner.frame = CGRectMake(floor((width - 32) / 2), 16, 32, 32);
	self.textLabel.frame = CGRectMake(0, 52, width, 30);
}

- (void)setMessage:(NSString *)message isError:(BOOL)isError {
	[_spinner stopAnimating];
	self.textLabel.text = message;
	[self setNeedsLayout];
	self.textLabel.textColor = isError ? [IKModernTheme errorColor] : [IKModernTheme secondaryTextColor];
}

@end
