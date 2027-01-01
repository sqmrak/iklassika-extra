#import "Core/IKLanguage.h"
#import "IKModernAccentEditor.h"

#import <QuartzCore/QuartzCore.h>
#import <math.h>

#import "Core/ik_accent.h"
#import "IKModernTheme.h"

static CGFloat const IKEditorHeight = 444.0f;
static CGFloat const IKEditorMargin = 16.0f;
static CGFloat const IKEditorCardHeight = 112.0f;
static CGFloat const IKEditorCardRadius = 30.0f;
static CGFloat const IKEditorTrackHeight = 28.0f;
static CGFloat const IKEditorThumbSide = 38.0f;
static CGFloat const IKEditorSliderRow = 40.0f;
static CGFloat const IKEditorChipSide = 44.0f;
static CGFloat const IKEditorChipGap = 12.0f;
static int const IKEditorLobes = 10;

static const struct { float hue, saturation; } IKAccentPresets[] = {
	{286, 0.60f}, {337, 0.80f}, {2, 0.75f}, {24, 0.82f}, {42, 0.85f}, {135, 0.58f}, {174, 0.70f}, {212, 0.76f}, {252, 0.62f}, {0, 0}
};
#define IK_PRESET_COUNT (sizeof(IKAccentPresets) / sizeof(IKAccentPresets[0]))

static UIColor *IKAccentColorOf(float hue, float saturation, float brightness) {
	float r, g, b;
	ik_accent_rgb(hue, saturation, brightness, &r, &g, &b);
	return [UIColor colorWithRed:r green:g blue:b alpha:1.0f];
}

static NSString *IKAccentHexOf(float hue, float saturation, float brightness) {
	float r, g, b;
	ik_accent_rgb(hue, saturation, brightness, &r, &g, &b);
	return [NSString stringWithFormat:@"%02X%02X%02X", (int)roundf(r * 255.0f), (int)roundf(g * 255.0f), (int)roundf(b * 255.0f)];
}

static BOOL IKAccentParseHex(NSString *text, float *h, float *s, float *v) {
	return ik_accent_parse_hex([text UTF8String], [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding], h, s, v) != 0;
}

static BOOL IKAccentHexAllowed(NSString *text) {
	if (text.length > 6) {
		return NO;
	}

	NSCharacterSet *bad = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEFabcdef"] invertedSet];
	return [text rangeOfCharacterFromSet:bad].location == NSNotFound;
}

static UIImage *IKAccentCheckImage(void) {
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(22.0f, 22.0f), NO, 0.0f);
	CGContextRef ctx = UIGraphicsGetCurrentContext();
	CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
	CGContextSetLineWidth(ctx, 2.5f);
	CGContextSetLineCap(ctx, kCGLineCapRound);
	CGContextSetLineJoin(ctx, kCGLineJoinRound);
	CGContextMoveToPoint(ctx, 5.0f, 11.0f);
	CGContextAddLineToPoint(ctx, 9.0f, 15.0f);
	CGContextAddLineToPoint(ctx, 17.0f, 7.0f);
	CGContextStrokePath(ctx);
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

/* a handle that swells and a chip that morphs use this overshooting curve */
static void IKAccentSpring(void (^changes)(void)) {
	[CATransaction begin];
	[CATransaction setAnimationDuration:0.3];
	[CATransaction setAnimationTimingFunction:[CAMediaTimingFunction functionWithControlPoints:0.34f :1.45f :0.64f :1.0f]];
	changes();
	[CATransaction commit];
}

#pragma mark - Track

@interface IKAccentTrack : UIControl

@property (nonatomic, assign) float fraction;
@property (nonatomic, assign) float initialFraction;
@property (nonatomic, copy) NSString *spokenName;
@property (nonatomic, strong) CAGradientLayer *track;
@property (nonatomic, strong) CALayer *handle;

- (void)setColors:(NSArray *)colors;
- (void)setHandleColor:(UIColor *)color;

@end

@implementation IKAccentTrack

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [UIColor clearColor];
		self.isAccessibilityElement = YES;
		self.accessibilityTraits = UIAccessibilityTraitAdjustable;

		_track = [[CAGradientLayer alloc] init];
		_track.startPoint = CGPointMake(0.0f, 0.5f);
		_track.endPoint = CGPointMake(1.0f, 0.5f);
		_track.cornerRadius = IKEditorTrackHeight / 2.0f;
		[self.layer addSublayer:_track];

		_handle = [[CALayer alloc] init];
		_handle.bounds = CGRectMake(0.0f, 0.0f, IKEditorThumbSide, IKEditorThumbSide);
		_handle.cornerRadius = IKEditorThumbSide / 2.0f;
		_handle.borderWidth = 4.0f;
		_handle.borderColor = [UIColor whiteColor].CGColor;
		_handle.shadowColor = [UIColor blackColor].CGColor;
		_handle.shadowOpacity = 0.3f;
		_handle.shadowRadius = 4.0f;
		_handle.shadowOffset = CGSizeMake(0.0f, 2.0f);
		[self.layer addSublayer:_handle];
	}

	return self;
}

- (CGFloat)travel {
	return MAX(1.0f, self.bounds.size.width - IKEditorThumbSide);
}

- (void)place {
	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	CGSize size = self.bounds.size;
	self.track.frame = CGRectMake(0.0f, (size.height - IKEditorTrackHeight) / 2.0f, size.width, IKEditorTrackHeight);
	self.handle.position = CGPointMake(IKEditorThumbSide / 2.0f + _fraction * [self travel], size.height / 2.0f);
	[CATransaction commit];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	[self place];
}

- (void)setFraction:(float)fraction {
	_fraction = MIN(1.0f, MAX(0.0f, fraction));
	[self place];
}

- (void)setColors:(NSArray *)colors {
	NSMutableArray *refs = [NSMutableArray array];
	for (UIColor *color in colors) {
		[refs addObject:(id)color.CGColor];
	}
	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	self.track.colors = refs;
	[CATransaction commit];
}

- (void)setHandleColor:(UIColor *)color {
	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	self.handle.backgroundColor = color.CGColor;
	[CATransaction commit];
}

- (void)swell:(BOOL)held {
	IKAccentSpring(^{
		self.handle.transform = held ? CATransform3DMakeScale(1.18f, 1.18f, 1.0f) : CATransform3DIdentity;
	});
}

- (void)moveToTouch:(UITouch *)touch {
	float before = _fraction;
	self.fraction = (float)(([touch locationInView:self].x - IKEditorThumbSide / 2.0f) / [self travel]);
	if (_fraction != before) {
		[self sendActionsForControlEvents:UIControlEventValueChanged];
	}
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	self.initialFraction = self.fraction;
	[self swell:YES];
	[self moveToTouch:touch];
	return YES;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	[self moveToTouch:touch];
	return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	[self swell:NO];
}

- (void)cancelTrackingWithEvent:(UIEvent *)event {
	self.fraction = self.initialFraction;
	[self sendActionsForControlEvents:UIControlEventValueChanged];
	[self swell:NO];
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
	return CGRectContainsPoint(CGRectInset(self.bounds, -8.0f, -MAX(0.0f, (44.0f - self.bounds.size.height) / 2.0f)), point);
}

- (NSString *)accessibilityLabel {
	return self.spokenName;
}

- (NSString *)accessibilityValue {
	return [NSString stringWithFormat:@"%.0f%%", _fraction * 100.0f];
}

- (void)stepBy:(float)step {
	self.fraction = _fraction + step;
	[self sendActionsForControlEvents:UIControlEventValueChanged];
	[self sendActionsForControlEvents:UIControlEventTouchUpInside];
}

- (void)accessibilityIncrement {
	[self stepBy:0.05f];
}

- (void)accessibilityDecrement {
	[self stepBy:-0.05f];
}

@end

#pragma mark - Editor

@interface IKModernAccentEditor ()

@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) CAShapeLayer *cookie;
@property (nonatomic, strong) UILabel *hashLabel;
@property (nonatomic, strong) UILabel *noteLabel;
@property (nonatomic, strong) UITextField *field;
@property (nonatomic, strong) UILabel *hueName;
@property (nonatomic, strong) UILabel *saturationName;
@property (nonatomic, strong) UILabel *brightnessName;
@property (nonatomic, strong) IKAccentTrack *hueTrack;
@property (nonatomic, strong) IKAccentTrack *saturationTrack;
@property (nonatomic, strong) IKAccentTrack *brightnessTrack;
@property (nonatomic, strong) UIScrollView *chips;
@property (nonatomic, strong) NSMutableArray *chipButtons;
@property (nonatomic, assign) NSInteger chosenChip;

@end

@implementation IKModernAccentEditor

- (CGFloat)preferredHeight {
	return IKEditorHeight;
}

- (CGRect)editingRect {
	return self.card.frame;
}

/* the wavy disc behind the HEX field, a circle whose radius ripples IKEditorLobes times */
static CGPathRef IKAccentCookiePath(CGFloat radius) {
	CGMutablePathRef path = CGPathCreateMutable();
	int steps = 120;
	for (int index = 0; index <= steps; index++) {
		CGFloat angle = (CGFloat)index / steps * (CGFloat)(M_PI * 2);
		CGFloat r = radius * (1.0f + 0.09f * cosf((float)(angle * IKEditorLobes)));
		CGPoint point = CGPointMake(radius + r * cosf((float)angle), radius + r * sinf((float)angle));
		if (index == 0) {
			CGPathMoveToPoint(path, NULL, point.x, point.y);
		} else {
			CGPathAddLineToPoint(path, NULL, point.x, point.y);
		}
	}
	CGPathCloseSubpath(path);
	return path;
}

- (UILabel *)nameLabelWithText:(NSString *)text {
	UILabel *label = [[UILabel alloc] init];
	label.text = text;
	label.font = [IKModernTheme mediumFontOfSize:13.0f];
	label.textColor = [IKModernTheme secondaryTextColor];
	label.backgroundColor = [UIColor clearColor];
	[self addSubview:label];
	return label;
}

- (IKAccentTrack *)trackNamed:(NSString *)name moved:(SEL)moved {
	IKAccentTrack *track = [[IKAccentTrack alloc] init];
	track.spokenName = name;
	[track addTarget:self action:moved forControlEvents:UIControlEventValueChanged];
	[track addTarget:self action:@selector(released) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
	[self addSubview:track];
	return track;
}

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self == nil) {
		return nil;
	}

	self.backgroundColor = [UIColor clearColor];
	_chosenChip = -1;
	_brightness = 1.0f;

	_card = [[UIView alloc] init];
	_card.layer.cornerRadius = IKEditorCardRadius;
	[self addSubview:_card];

	_cookie = [[CAShapeLayer alloc] init];
	CGPathRef cookiePath = IKAccentCookiePath(34.0f);
	_cookie.path = cookiePath;
	CGPathRelease(cookiePath);
	_cookie.bounds = CGRectMake(0.0f, 0.0f, 68.0f, 68.0f);
	_cookie.fillColor = [UIColor colorWithWhite:1.0f alpha:0.22f].CGColor;
	[_card.layer addSublayer:_cookie];

	_hashLabel = [[UILabel alloc] init];
	_hashLabel.text = @"#";
	_hashLabel.font = [IKModernTheme boldFontOfSize:32.0f];
	_hashLabel.backgroundColor = [UIColor clearColor];
	[_card addSubview:_hashLabel];

	_noteLabel = [[UILabel alloc] init];
	_noteLabel.text = IKText(@"Цвет акцента");
	_noteLabel.font = [IKModernTheme mediumFontOfSize:15.0f];
	_noteLabel.backgroundColor = [UIColor clearColor];
	[_card addSubview:_noteLabel];

	_field = [[UITextField alloc] init];
	_field.delegate = self;
	_field.backgroundColor = [UIColor clearColor];
	_field.font = [IKModernTheme boldFontOfSize:32.0f];
	_field.contentVerticalAlignment = UIControlContentVerticalAlignmentCenter;
	_field.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
	_field.autocorrectionType = UITextAutocorrectionTypeNo;
	_field.keyboardType = UIKeyboardTypeASCIICapable;
	_field.returnKeyType = UIReturnKeyDone;
	_field.accessibilityLabel = IKText(@"Цвет в HEX");
	[_field addTarget:self action:@selector(hexEdited) forControlEvents:UIControlEventEditingChanged];
	[_card addSubview:_field];

	_hueName = [self nameLabelWithText:IKText(@"Оттенок")];
	_saturationName = [self nameLabelWithText:IKText(@"Насыщенность")];
	_brightnessName = [self nameLabelWithText:IKText(@"Яркость")];

	_hueTrack = [self trackNamed:IKText(@"Оттенок") moved:@selector(hueMoved)];
	NSMutableArray *rainbow = [NSMutableArray array];
	for (int index = 0; index <= 6; index++) {
		[rainbow addObject:IKAccentColorOf(index * 60.0f, 0.78f, 1.0f)];
	}
	[_hueTrack setColors:rainbow];
	_saturationTrack = [self trackNamed:IKText(@"Насыщенность") moved:@selector(saturationMoved)];
	_brightnessTrack = [self trackNamed:IKText(@"Яркость") moved:@selector(brightnessMoved)];

	_chips = [[UIScrollView alloc] init];
	_chips.showsHorizontalScrollIndicator = NO;
	_chips.showsVerticalScrollIndicator = NO;
	_chips.scrollsToTop = NO;
	[self addSubview:_chips];

	_chipButtons = [[NSMutableArray alloc] init];
	for (NSUInteger index = 0; index < IK_PRESET_COUNT; index++) {
		UIButton *chip = [UIButton buttonWithType:UIButtonTypeCustom];
		chip.tag = (NSInteger)index;
		chip.layer.cornerRadius = IKEditorChipSide / 2.0f;
		chip.backgroundColor = IKAccentColorOf(IKAccentPresets[index].hue, IKAccentPresets[index].saturation, 1.0f);
		chip.accessibilityLabel = IKAccentHexOf(IKAccentPresets[index].hue, IKAccentPresets[index].saturation, 1.0f);
		chip.adjustsImageWhenHighlighted = NO;
		[chip setImage:IKAccentCheckImage() forState:UIControlStateSelected];
		[IKModernTheme attachPressFeedbackToControl:chip scale:0.92f];
		[chip addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];
		[_chips addSubview:chip];
		[_chipButtons addObject:chip];
	}

	[self refresh];
	return self;
}

- (void)dealloc {
	_field.delegate = nil;
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = self.bounds.size.width;
	CGFloat inner = width - 2.0f * IKEditorMargin;
	CGFloat y = 12.0f;
	self.card.frame = CGRectMake(IKEditorMargin, y, inner, IKEditorCardHeight);

	/* the field is as wide as the widest of a few sample strings, so typing never shifts the # */
	CGFloat digits = 0.0f;
	for (NSString *sample in [NSArray arrayWithObjects:@"000000", @"888888", @"FFFFFF", @"BBBBBB", nil]) {
		digits = MAX(digits, [sample sizeWithFont:self.field.font].width);
	}
	[self.hashLabel sizeToFit];
	CGFloat hashWidth = self.hashLabel.frame.size.width;
	self.hashLabel.frame = CGRectMake(24.0f, 18.0f, hashWidth, 44.0f);
	self.field.frame = CGRectMake(24.0f + hashWidth + 1.0f, 18.0f, ceilf((float)digits) + 6.0f, 44.0f);
	self.noteLabel.frame = CGRectMake(24.0f, 64.0f, inner - 48.0f - 68.0f, 22.0f);

	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	self.cookie.position = CGPointMake(inner - 24.0f - 34.0f - 6.0f, IKEditorCardHeight / 2.0f);
	[CATransaction commit];

	y += IKEditorCardHeight + 22.0f;
	self.hueName.frame = CGRectMake(IKEditorMargin + 4.0f, y, inner, 18.0f);
	self.hueTrack.frame = CGRectMake(IKEditorMargin, y + 20.0f, inner, IKEditorSliderRow);
	y += 20.0f + IKEditorSliderRow + 12.0f;
	self.saturationName.frame = CGRectMake(IKEditorMargin + 4.0f, y, inner, 18.0f);
	self.saturationTrack.frame = CGRectMake(IKEditorMargin, y + 20.0f, inner, IKEditorSliderRow);
	y += 20.0f + IKEditorSliderRow + 12.0f;
	self.brightnessName.frame = CGRectMake(IKEditorMargin + 4.0f, y, inner, 18.0f);
	self.brightnessTrack.frame = CGRectMake(IKEditorMargin, y + 20.0f, inner, IKEditorSliderRow);
	y += 20.0f + IKEditorSliderRow + 22.0f;

	self.chips.frame = CGRectMake(0.0f, y, width, IKEditorChipSide + 8.0f);
	for (NSUInteger index = 0; index < self.chipButtons.count; index++) {
		[[self.chipButtons objectAtIndex:index] setFrame:CGRectMake(IKEditorMargin + (CGFloat)index * (IKEditorChipSide + IKEditorChipGap),
																	4.0f, IKEditorChipSide, IKEditorChipSide)];
	}
	self.chips.contentSize = CGSizeMake(2.0f * IKEditorMargin + (CGFloat)self.chipButtons.count * (IKEditorChipSide + IKEditorChipGap) - IKEditorChipGap,
										IKEditorChipSide + 8.0f);
}

#pragma mark - State

- (void)refresh {
	UIColor *color = IKAccentColorOf(_hue, _saturation, _brightness);
	CGFloat red = 0.0f, green = 0.0f, blue = 0.0f;
	[color getRed:&red green:&green blue:&blue alpha:NULL];
	/* ink on the card: dark on a light color, white on a dark one */
	BOOL lightCard = 0.299f * red + 0.587f * green + 0.114f * blue > 0.62f;
	UIColor *ink = lightCard ? [UIColor colorWithWhite:0.1f alpha:1.0f] : [UIColor whiteColor];

	self.card.backgroundColor = color;
	self.hashLabel.textColor = [ink colorWithAlphaComponent:0.6f];
	self.noteLabel.textColor = [ink colorWithAlphaComponent:0.6f];
	self.field.textColor = ink;
	if ([self.field respondsToSelector:@selector(setTintColor:)]) {
		/* the caret takes the tint on ios 7 and later, before that it stays system blue */
		[self.field performSelector:@selector(setTintColor:) withObject:ink];
	}

	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	self.cookie.fillColor = [ink colorWithAlphaComponent:0.16f].CGColor;
	self.cookie.transform = CATransform3DMakeRotation(_hue / 360.0f * (CGFloat)(M_PI * 2) / IKEditorLobes, 0.0f, 0.0f, 1.0f);
	[CATransaction commit];

	if (!self.field.isFirstResponder) {
		self.field.text = IKAccentHexOf(_hue, _saturation, _brightness);
	}

	self.hueTrack.fraction = _hue / 360.0f;
	self.saturationTrack.fraction = _saturation;
	[self.hueTrack setHandleColor:IKAccentColorOf(_hue, MAX(0.78f, _saturation), 1.0f)];
	[self.saturationTrack setHandleColor:color];
	[self.saturationTrack setColors:[NSArray arrayWithObjects:IKAccentColorOf(_hue, 0.0f, _brightness),
									 IKAccentColorOf(_hue, 1.0f, _brightness), nil]];
	self.brightnessTrack.fraction = _brightness;
	[self.brightnessTrack setHandleColor:color];
	[self.brightnessTrack setColors:[NSArray arrayWithObjects:[UIColor blackColor],
									 IKAccentColorOf(_hue, _saturation, 1.0f), nil]];

	NSInteger chosen = -1;
	for (NSUInteger index = 0; index < IK_PRESET_COUNT; index++) {
		float dh = fabsf(IKAccentPresets[index].hue - _hue);
		if (dh > 180.0f) {
			dh = 360.0f - dh;
		}
		BOOL grey = IKAccentPresets[index].saturation == 0.0f;
		if (_brightness > 0.97f && fabsf(IKAccentPresets[index].saturation - _saturation) < 0.03f && (grey || dh < 3.0f)) {
			chosen = (NSInteger)index;
			break;
		}
	}

	if (chosen != self.chosenChip) {
		self.chosenChip = chosen;
		for (NSUInteger index = 0; index < self.chipButtons.count; index++) {
			UIButton *chip = [self.chipButtons objectAtIndex:index];
			BOOL on = (NSInteger)index == chosen;
			chip.selected = on;

			CGFloat radius = on ? 14.0f : IKEditorChipSide / 2.0f;
			CABasicAnimation *morph = [CABasicAnimation animationWithKeyPath:@"cornerRadius"];
			morph.fromValue = [NSNumber numberWithDouble:chip.layer.cornerRadius];
			morph.toValue = [NSNumber numberWithDouble:radius];
			morph.duration = 0.3;
			morph.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.34f :1.45f :0.64f :1.0f];
			chip.layer.cornerRadius = radius;
			[chip.layer addAnimation:morph forKey:@"cornerRadius"];
		}
	}
}

- (void)setHue:(float)hue {
	_hue = MIN(360.0f, MAX(0.0f, hue));
	[self refresh];
}

- (void)setSaturation:(float)saturation {
	_saturation = MIN(1.0f, MAX(0.0f, saturation));
	[self refresh];
}

- (void)setBrightness:(float)brightness {
	_brightness = MIN(1.0f, MAX(0.0f, brightness));
	[self refresh];
}

#pragma mark - Actions

- (void)hueMoved {
	_hue = self.hueTrack.fraction * 360.0f;
	[self refresh];
	[self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)saturationMoved {
	_saturation = self.saturationTrack.fraction;
	[self refresh];
	[self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)brightnessMoved {
	_brightness = self.brightnessTrack.fraction;
	[self refresh];
	[self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)released {
	[self sendActionsForControlEvents:UIControlEventTouchUpInside];
}

- (void)chipTapped:(UIButton *)chip {
	_hue = IKAccentPresets[chip.tag].hue;
	_saturation = IKAccentPresets[chip.tag].saturation;
	_brightness = 1.0f;
	[self refresh];
	[self sendActionsForControlEvents:UIControlEventTouchUpInside];
}

- (void)hexEdited {
	float hue = _hue, saturation = _saturation, brightness = _brightness;
	if (self.field.text.length != 6 || !IKAccentParseHex(self.field.text, &hue, &saturation, &brightness)) {
		return;
	}

	_hue = hue;
	_saturation = saturation;
	_brightness = brightness;
	[self refresh];
	[self sendActionsForControlEvents:UIControlEventValueChanged];
}

#pragma mark - UITextFieldDelegate

- (BOOL)textField:(UITextField *)field shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
	return IKAccentHexAllowed([field.text stringByReplacingCharactersInRange:range withString:[string uppercaseString]]);
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
	[field resignFirstResponder];
	return NO;
}

- (void)textFieldDidEndEditing:(UITextField *)field {
	float hue = _hue, saturation = _saturation, brightness = _brightness;
	BOOL valid = IKAccentParseHex(field.text, &hue, &saturation, &brightness);
	if (valid) {
		_hue = hue;
		_saturation = saturation;
		_brightness = brightness;
	}

	[self refresh];
	if (valid) {
		[self sendActionsForControlEvents:UIControlEventTouchUpInside];
	}
}

#pragma mark - Touches

/* a tap on the card starts typing */
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	return CGRectContainsPoint(self.card.frame, [touch locationInView:self]);
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	[self.field becomeFirstResponder];
}

@end
