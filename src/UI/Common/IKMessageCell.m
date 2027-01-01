#import "IKMessageCell.h"

#import "IKTheme.h"
#import "IKProgress.h"

@interface IKMessageCell ()

@property (nonatomic, strong) IKSpinner *spinner;
@property (nonatomic, strong) UILabel *messageLabel;

@end

@implementation IKMessageCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.backgroundColor = [IKTheme backgroundColor];
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.accessoryType = UITableViewCellAccessoryNone;

		_messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_messageLabel.backgroundColor = [UIColor clearColor];
		_messageLabel.font = [UIFont systemFontOfSize:13.0f];
		_messageLabel.textColor = [IKTheme secondaryTextColor];
		_messageLabel.textAlignment = NSTextAlignmentCenter;
		_messageLabel.numberOfLines = 0;
		[self.contentView addSubview:_messageLabel];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	_spinner.center = CGPointMake(CGRectGetMidX(self.contentView.bounds), CGRectGetMidY(self.contentView.bounds));
	self.messageLabel.frame = CGRectInset(self.contentView.bounds, 16.0f, 4.0f);
}

- (void)showLoading {
	if (!_spinner) {
		_spinner = [[IKSpinner alloc] initWithLargeStyle:NO];
		_spinner.frame = CGRectMake(0, 0, 20, 20);
		[self.contentView addSubview:_spinner];
	}
	self.messageLabel.text = nil;
	[_spinner startAnimating];
	[self setNeedsLayout];
}

- (void)setMessage:(NSString *)message {
	[_spinner stopAnimating];
	self.messageLabel.text = message;
}

@end
