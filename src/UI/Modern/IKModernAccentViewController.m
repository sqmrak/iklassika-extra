#import "Core/IKLanguage.h"
#import "IKModernAccentViewController.h"

#import <QuartzCore/QuartzCore.h>

#import "Core/IKAccent.h"
#import "Core/ik_accent.h"
#import "IKModernAccentEditor.h"
#import "IKModernTheme.h"

@interface IKAccentScrollView : UIScrollView
@end

@implementation IKAccentScrollView
- (BOOL)touchesShouldCancelInContentView:(UIView *)view {
	return ![view isKindOfClass:[UITextField class]];
}
@end

@interface IKModernAccentViewController ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) IKModernAccentEditor *editor;
@property (nonatomic, strong) UIButton *resetButton;

@end

@implementation IKModernAccentViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	[IKModernTheme setNavigationTitle:IKText(@"Цвет акцента") forViewController:self];
	[self useFlatBackButton];

	self.scrollView = [[IKAccentScrollView alloc] initWithFrame:self.view.bounds];
	self.scrollView.delaysContentTouches = NO;
	self.scrollView.canCancelContentTouches = YES;
	self.scrollView.alwaysBounceVertical = YES;
	self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.scrollView.indicatorStyle = [IKModernTheme indicatorStyle];
	[self.view addSubview:self.scrollView];

	self.editor = [[IKModernAccentEditor alloc] initWithFrame:CGRectZero];
	float hue, saturation, brightness;
	[IKAccent getHue:&hue saturation:&saturation brightness:&brightness];
	self.editor.hue = hue;
	self.editor.saturation = saturation;
	self.editor.brightness = brightness;
	[self.editor addTarget:self action:@selector(commitAccent) forControlEvents:UIControlEventTouchUpInside];
	[self.scrollView addSubview:self.editor];

	self.resetButton = [UIButton buttonWithType:UIButtonTypeCustom];
	[self.resetButton setTitle:IKText(@"Сбросить цвет акцента") forState:UIControlStateNormal];
	[self.resetButton setTitleColor:[IKModernTheme accentColor] forState:UIControlStateNormal];
	self.resetButton.titleLabel.font = [IKModernTheme mediumFontOfSize:16.0f];
	self.resetButton.layer.cornerRadius = 12.0f;
	self.resetButton.backgroundColor = [IKModernTheme surfaceColor];
	[IKModernTheme attachPressFeedbackToControl:self.resetButton scale:0.97f];
	[self.resetButton addTarget:self action:@selector(resetAccent) forControlEvents:UIControlEventTouchUpInside];
	[self.scrollView addSubview:self.resetButton];

	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardShown:)
												 name:UIKeyboardWillShowNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardHidden:)
												 name:UIKeyboardWillHideNotification object:nil];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	CGFloat containerWidth = CGRectGetWidth(self.scrollView.bounds);
	CGFloat width = MIN(480.0f, containerWidth);
	CGFloat x = floorf((containerWidth - width) / 2.0f);
	CGFloat height = self.editor.preferredHeight;
	self.editor.frame = CGRectMake(x, 0.0f, width, height);
	self.resetButton.frame = CGRectMake(x + 16.0f, height + 8.0f, width - 32.0f, 48.0f);
	self.scrollView.contentSize = CGSizeMake(containerWidth, height + 72.0f);
}

#pragma mark - Actions

/* a final choice: stored, and the window is rebuilt in the new color */
- (void)commitAccent {
	/* ending the HEX edit with the shown color unchanged must not store it as a choice nor rebuild the window */
	float red, green, blue, newRed, newGreen, newBlue;
	[IKAccent getRed:&red green:&green blue:&blue];
	ik_accent_rgb(self.editor.hue, self.editor.saturation, self.editor.brightness, &newRed, &newGreen, &newBlue);
	if ((int)roundf(red * 255.0f) == (int)roundf(newRed * 255.0f) &&
		(int)roundf(green * 255.0f) == (int)roundf(newGreen * 255.0f) &&
		(int)roundf(blue * 255.0f) == (int)roundf(newBlue * 255.0f)) {
		return;
	}

	[IKAccent setHue:self.editor.hue saturation:self.editor.saturation brightness:self.editor.brightness];
}

- (void)resetAccent {
	[IKAccent reset];
}

#pragma mark - Keyboard

- (void)keyboardShown:(NSNotification *)note {
	CGRect frame = [[[note userInfo] objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue];
	CGRect keyboard = [self.view convertRect:frame fromView:nil];
	CGFloat overlap = MAX(0.0f, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(keyboard));
	self.scrollView.contentInset = UIEdgeInsetsMake(0.0f, 0.0f, overlap, 0.0f);
	self.scrollView.scrollIndicatorInsets = self.scrollView.contentInset;
	[self.scrollView scrollRectToVisible:[self.editor convertRect:self.editor.editingRect toView:self.scrollView] animated:YES];
}

- (void)keyboardHidden:(NSNotification *)note {
	self.scrollView.contentInset = UIEdgeInsetsZero;
	self.scrollView.scrollIndicatorInsets = UIEdgeInsetsZero;
}

@end
