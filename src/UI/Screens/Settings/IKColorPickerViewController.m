#import "UI/Common/IKTheme.h"
#import "Core/IKLanguage.h"
#import "IKColorPickerViewController.h"

#import <QuartzCore/QuartzCore.h>
#import <math.h>

#import "Core/IKAccent.h"
#import "Core/ik_accent.h"

@interface IKClassicColorField : UIControl
@property (nonatomic, assign) float hue;
@property (nonatomic, assign) float saturation;
@property (nonatomic, strong) UIImageView *spectrum;
@property (nonatomic, strong) UIView *thumb;
@end

@implementation IKClassicColorField

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		unsigned char pixels[120 * 60 * 4];
		for (int y = 0; y < 60; y++) {
			for (int x = 0; x < 120; x++) {
				float r, g, b;
				ik_accent_rgb(360.0f * x / 119.0f, 1.0f - y / 59.0f, 1.0f, &r, &g, &b);
				unsigned char *p = pixels + (y * 120 + x) * 4;
				p[0] = (unsigned char)(r * 255); p[1] = (unsigned char)(g * 255);
				p[2] = (unsigned char)(b * 255); p[3] = 255;
			}
		}
		CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
		CGContextRef context = CGBitmapContextCreate(pixels, 120, 60, 8, 480, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
		CGColorSpaceRelease(space);
		CGImageRef image = context ? CGBitmapContextCreateImage(context) : NULL;
		if (context) CGContextRelease(context);
		if (image == NULL) NSLog(@"[IKClient] color field could not be drawn");
		_spectrum = [[UIImageView alloc] initWithImage:image ? [UIImage imageWithCGImage:image] : nil];
		if (image) CGImageRelease(image);
		_spectrum.layer.cornerRadius = 10.0f;
		_spectrum.layer.masksToBounds = YES;
		[self addSubview:_spectrum];
		_thumb = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 34, 34)];
		_thumb.layer.cornerRadius = 17.0f;
		_thumb.layer.borderWidth = 4.0f;
		_thumb.layer.borderColor = [UIColor colorWithWhite:0.85f alpha:1].CGColor;
		_thumb.layer.shadowColor = [UIColor blackColor].CGColor;
		_thumb.layer.shadowOpacity = 0.6f;
		_thumb.layer.shadowRadius = 3;
		_thumb.layer.shadowOffset = CGSizeMake(0, 2);
		_thumb.userInteractionEnabled = NO;
		[self addSubview:_thumb];
		self.isAccessibilityElement = YES;
		self.accessibilityTraits = UIAccessibilityTraitAdjustable;
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	self.spectrum.frame = CGRectInset(self.bounds, 17.0f, 17.0f);
	CGRect r = self.spectrum.frame;
	self.thumb.center = CGPointMake(r.origin.x + r.size.width * self.hue / 360.0f,
								 r.origin.y + r.size.height * (1.0f - self.saturation));
	float red, green, blue;
	ik_accent_rgb(self.hue, self.saturation, 1, &red, &green, &blue);
	self.thumb.backgroundColor = [UIColor colorWithRed:red green:green blue:blue alpha:1];
}

- (void)moveToTouch:(UITouch *)touch {
	CGRect r = self.spectrum.frame;
	if (r.size.width <= 0 || r.size.height <= 0) return;
	CGPoint p = [touch locationInView:self];
	self.hue = MAX(0, MIN(360, (p.x - r.origin.x) * 360 / r.size.width));
	self.saturation = MAX(0, MIN(1, 1 - (p.y - r.origin.y) / r.size.height));
	[self setNeedsLayout];
	[self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event { [self.window endEditing:YES]; [self moveToTouch:touch]; return YES; }
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event { [self moveToTouch:touch]; return YES; }
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event { [self sendActionsForControlEvents:UIControlEventTouchUpInside]; }
- (void)cancelTrackingWithEvent:(UIEvent *)event { [self sendActionsForControlEvents:UIControlEventTouchUpInside]; }
- (NSString *)accessibilityLabel { return IKText(@"Цвет и насыщенность"); }
- (NSString *)accessibilityValue { return [NSString stringWithFormat:@"%.0f°, %.0f%%", self.hue, self.saturation * 100]; }
- (void)accessibilityIncrement { self.hue = fmodf(self.hue + 10, 360); [self setNeedsLayout]; [self sendActionsForControlEvents:UIControlEventValueChanged | UIControlEventTouchUpInside]; }
- (void)accessibilityDecrement { self.hue = fmodf(self.hue + 350, 360); [self setNeedsLayout]; [self sendActionsForControlEvents:UIControlEventValueChanged | UIControlEventTouchUpInside]; }
@end

@interface IKColorPickerViewController ()
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) IKClassicColorField *field;
@property (nonatomic, strong) UITextField *hexField;
@property (nonatomic, strong) UIView *swatch;
@property (nonatomic, strong) UISlider *brightness;
@property (nonatomic, strong) UILabel *brightnessLabel;
@property (nonatomic, strong) UIButton *resetButton;
@end

@implementation IKColorPickerViewController
- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = IKText(@"Цвет акцента");
	self.view.backgroundColor = [IKTheme sectionHeaderBackgroundColor];
	self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
	self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	[self.view addSubview:self.scrollView];
	float hue, saturation, brightness;
	[IKAccent getHue:&hue saturation:&saturation brightness:&brightness];
	self.field = [[IKClassicColorField alloc] initWithFrame:CGRectZero];
	self.field.hue = hue;
	self.field.saturation = saturation;
	[self.field addTarget:self action:@selector(colorMoved) forControlEvents:UIControlEventValueChanged];
	[self.field addTarget:self action:@selector(commitColor) forControlEvents:UIControlEventTouchUpInside];
	[self.scrollView addSubview:self.field];
	self.swatch = [[UIView alloc] init];
	self.swatch.layer.cornerRadius = 17;
	self.swatch.layer.borderWidth = 4;
	self.swatch.layer.borderColor = [UIColor colorWithWhite:0.85f alpha:1].CGColor;
	[self.scrollView addSubview:self.swatch];
	self.hexField = [[UITextField alloc] init];
	self.hexField.borderStyle = UITextBorderStyleRoundedRect;
	self.hexField.font = [UIFont boldSystemFontOfSize:17];
	self.hexField.contentVerticalAlignment = UIControlContentVerticalAlignmentCenter;
	self.hexField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
	self.hexField.autocorrectionType = UITextAutocorrectionTypeNo;
	self.hexField.keyboardType = UIKeyboardTypeASCIICapable;
	self.hexField.returnKeyType = UIReturnKeyDone;
	self.hexField.delegate = self;
	self.hexField.accessibilityLabel = IKText(@"Цвет HEX");
	[self.scrollView addSubview:self.hexField];
	self.brightnessLabel = [[UILabel alloc] init];
	self.brightnessLabel.backgroundColor = [UIColor clearColor];
	self.brightnessLabel.textColor = [IKTheme textColor];
	self.brightnessLabel.font = [UIFont boldSystemFontOfSize:15];
	self.brightnessLabel.text = IKText(@"Яркость");
	[self.scrollView addSubview:self.brightnessLabel];
	self.brightness = [[UISlider alloc] init];
	self.brightness.maximumValue = 1;
	self.brightness.value = brightness;
	[self.brightness addTarget:self action:@selector(endHexEditing) forControlEvents:UIControlEventTouchDown];
	[self.brightness addTarget:self action:@selector(colorMoved) forControlEvents:UIControlEventValueChanged];
	[self.brightness addTarget:self action:@selector(commitColor) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
	[self.scrollView addSubview:self.brightness];
	self.resetButton = [UIButton buttonWithType:UIButtonTypeRoundedRect];
	[self.resetButton setTitle:IKText(@"Сбросить цвет акцента") forState:UIControlStateNormal];
	[self.resetButton addTarget:self action:@selector(resetColor) forControlEvents:UIControlEventTouchUpInside];
	[self.scrollView addSubview:self.resetButton];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardShown:)
													 name:UIKeyboardWillShowNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardHidden:)
													 name:UIKeyboardWillHideNotification object:nil];
	[self colorMoved];
}
- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	self.hexField.delegate = nil;
}
- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGFloat width = MIN(480.0f, CGRectGetWidth(self.scrollView.bounds));
	CGFloat x = floorf((CGRectGetWidth(self.scrollView.bounds) - width) / 2);
	self.field.frame = CGRectMake(x, 8, width, 220);
	self.swatch.frame = CGRectMake(x + width / 2 - 100, 238, 34, 34);
	self.hexField.frame = CGRectMake(x + width / 2 - 52, 238, 152, 34);
	self.brightnessLabel.frame = CGRectMake(x + 24, 285, 88, 32);
	self.brightness.frame = CGRectMake(x + 112, 285, MAX(0, width - 136), 32);
	self.resetButton.frame = CGRectMake(x + 24, 335, MAX(0, width - 48), 44);
	self.scrollView.contentSize = CGSizeMake(CGRectGetWidth(self.scrollView.bounds), 395);
}
- (void)colorMoved {
	float r, g, b;
	ik_accent_rgb(self.field.hue, self.field.saturation, self.brightness.value, &r, &g, &b);
	self.swatch.backgroundColor = [UIColor colorWithRed:r green:g blue:b alpha:1];
	if (!self.hexField.isFirstResponder) self.hexField.text = [NSString stringWithFormat:@"%02X%02X%02X", (int)roundf(r * 255), (int)roundf(g * 255), (int)roundf(b * 255)];
}
- (void)endHexEditing { [self.hexField resignFirstResponder]; }
- (void)commitColor { [IKAccent setHue:self.field.hue saturation:self.field.saturation brightness:self.brightness.value]; }
- (void)resetColor {
	[self.hexField resignFirstResponder];
	[IKAccent reset];
	float h, s, b;
	[IKAccent getHue:&h saturation:&s brightness:&b];
	self.field.hue = h; self.field.saturation = s; self.brightness.value = b;
	[self.field setNeedsLayout];
	[self colorMoved];
}
- (BOOL)textField:(UITextField *)field shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
	NSString *value = [field.text stringByReplacingCharactersInRange:range withString:string];
	return value.length <= 6 && [value rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet]].location == NSNotFound;
}
- (BOOL)textFieldShouldReturn:(UITextField *)field { [field resignFirstResponder]; return NO; }
- (void)textFieldDidEndEditing:(UITextField *)field {
	float h = self.field.hue, s = self.field.saturation, b = self.brightness.value;
	if (ik_accent_parse_hex([field.text UTF8String], [field.text lengthOfBytesUsingEncoding:NSUTF8StringEncoding], &h, &s, &b)) {
		self.field.hue = h; self.field.saturation = s; self.brightness.value = b;
		[self.field setNeedsLayout];
		[self commitColor];
	}
	[self colorMoved];
}
- (void)keyboardShown:(NSNotification *)note {
	CGRect frame = [[[note userInfo] objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue];
	CGRect keyboard = [self.view convertRect:frame fromView:nil];
	CGFloat overlap = MAX(0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(keyboard));
	self.scrollView.contentInset = UIEdgeInsetsMake(0, 0, overlap, 0);
	self.scrollView.scrollIndicatorInsets = self.scrollView.contentInset;
	[self.scrollView scrollRectToVisible:self.hexField.frame animated:YES];
}
- (void)keyboardHidden:(NSNotification *)note {
	self.scrollView.contentInset = UIEdgeInsetsZero;
	self.scrollView.scrollIndicatorInsets = UIEdgeInsetsZero;
}
@end
