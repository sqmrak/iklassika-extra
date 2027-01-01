#import "Core/IKLanguage.h"
#import "IKScreenshotsPlaceholderCell.h"

#import "UI/Common/IKTheme.h"

@interface IKScreenshotsPlaceholderCell ()

@property (nonatomic, strong) NSArray *boxes;
@property (nonatomic, strong) UILabel *captionLabel;

@end

@implementation IKScreenshotsPlaceholderCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.backgroundColor = [IKTheme backgroundColor];
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.accessoryType = UITableViewCellAccessoryNone;

		NSMutableArray *boxes = [NSMutableArray array];
		for (NSInteger index = 0; index < 3; index++) {
			UIView *box = [[UIView alloc] initWithFrame:CGRectZero];
			box.backgroundColor = [UIColor colorWithWhite:0.92f alpha:1.0f];
			box.layer.cornerRadius = 6.0f;
			box.clipsToBounds = YES;

			UILabel *numberLabel = [[UILabel alloc] initWithFrame:CGRectZero];
			numberLabel.backgroundColor = [UIColor clearColor];
			numberLabel.font = [UIFont systemFontOfSize:11.0f];
			numberLabel.textColor = [UIColor colorWithWhite:0.55f alpha:1.0f];
			numberLabel.textAlignment = NSTextAlignmentCenter;
			numberLabel.text = [NSString stringWithFormat:IKText(@"Скриншот %ld"), (long)(index + 1)];
			numberLabel.tag = 10;
			[box addSubview:numberLabel];

			[self.contentView addSubview:box];
			[boxes addObject:box];
		}
		_boxes = [boxes copy];

		_captionLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_captionLabel.backgroundColor = [UIColor clearColor];
		_captionLabel.font = [UIFont systemFontOfSize:11.0f];
		_captionLabel.textColor = [IKTheme secondaryTextColor];
		_captionLabel.textAlignment = NSTextAlignmentCenter;
		_captionLabel.text = IKText(@"Скриншоты появятся в следующем обновлении");
		[self.contentView addSubview:_captionLabel];
	}

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat margin = 10.0f;
	CGFloat gap = 6.0f;
	CGFloat width = CGRectGetWidth(self.contentView.bounds);
	CGFloat boxWidth = (width - margin * 2.0f - gap * 2.0f) / 3.0f;
	CGFloat boxHeight = 96.0f;

	for (NSUInteger index = 0; index < self.boxes.count; index++) {
		UIView *box = [self.boxes objectAtIndex:index];
		box.frame = CGRectMake(margin + index * (boxWidth + gap), 10.0f, boxWidth, boxHeight);

		UILabel *numberLabel = (UILabel *)[box viewWithTag:10];
		numberLabel.frame = CGRectMake(2.0f, (boxHeight - 16.0f) / 2.0f,
									   boxWidth - 4.0f, 16.0f);
	}

	self.captionLabel.frame = CGRectMake(margin, CGRectGetMaxY([[self.boxes lastObject] frame]) + 5.0f,
										 width - margin * 2.0f, 14.0f);
}

@end
