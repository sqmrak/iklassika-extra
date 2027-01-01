#import "Core/IKLanguage.h"
#import "IKModernSwitch.h"

#import <QuartzCore/QuartzCore.h>

#import "IKModernTheme.h"

static CGFloat const IKModernSwitchWidth = 51.0f;
static CGFloat const IKModernSwitchHeight = 31.0f;
static CGFloat const IKModernSwitchKnob = 27.0f;

@interface IKModernSwitch ()

@property (nonatomic, strong) UIView *knob;
@property (nonatomic) CGFloat startX;
@property (nonatomic) BOOL dragging;

@end

@implementation IKModernSwitch

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:CGRectMake(0.0f, 0.0f, IKModernSwitchWidth, IKModernSwitchHeight)];
	if (self) {
		self.layer.cornerRadius = IKModernSwitchHeight / 2.0f;

		_knob = [[UIView alloc] initWithFrame:CGRectMake(2.0f, 2.0f, IKModernSwitchKnob, IKModernSwitchKnob)];
		_knob.backgroundColor = [UIColor whiteColor];
		_knob.layer.cornerRadius = IKModernSwitchKnob / 2.0f;
		_knob.layer.shadowColor = [UIColor blackColor].CGColor;
		_knob.layer.shadowOpacity = 0.25f;
		_knob.layer.shadowRadius = 2.0f;
		_knob.layer.shadowOffset = CGSizeMake(0.0f, 1.0f);
		_knob.userInteractionEnabled = NO;
		[self addSubview:_knob];

		[self applyState];
		self.isAccessibilityElement = YES;
		self.accessibilityTraits = UIAccessibilityTraitButton;
	}

	return self;
}

- (CGSize)sizeThatFits:(CGSize)size {
	return CGSizeMake(IKModernSwitchWidth, IKModernSwitchHeight);
}

- (void)applyState {
	self.accessibilityValue = self.on ? IKText(@"Вкл.") : IKText(@"Выкл.");
	CGFloat x = self.on ? IKModernSwitchWidth - IKModernSwitchKnob - 2.0f : 2.0f;
	self.knob.frame = CGRectMake(x, 2.0f, IKModernSwitchKnob, IKModernSwitchKnob);
	self.backgroundColor = self.on ? [IKModernTheme accentColor] : [IKModernTheme surfaceColor];
	self.knob.backgroundColor = self.on ? [IKModernTheme onAccentColor] : [IKModernTheme tertiaryTextColor];
}

- (void)setOn:(BOOL)on {
	[self setOn:on animated:NO];
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
	_on = on;
	if (!animated) {
		[self applyState];
		return;
	}

	[UIView animateWithDuration:0.2
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionAllowUserInteraction
					 animations:^{
		[self applyState];
	}
					 completion:nil];
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	self.startX = [touch locationInView:self].x;
	self.dragging = NO;
	return YES;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	CGFloat x = [touch locationInView:self].x;
	if (fabs(x - self.startX) > 3) self.dragging = YES;
	if (self.dragging) self.knob.center = CGPointMake(MAX(15.5, MIN(35.5, x)), 15.5);
	return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
	BOOL next = self.dragging ? [touch locationInView:self].x >= CGRectGetMidX(self.bounds) : !self.on;
	BOOL changed = next != self.on;
	[self setOn:next animated:YES];
	if (changed) [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)cancelTrackingWithEvent:(UIEvent *)event {
	[self setOn:self.on animated:YES];
}

- (BOOL)accessibilityActivate {
	[self setOn:!self.on animated:YES];
	[self sendActionsForControlEvents:UIControlEventValueChanged];
	return YES;
}

@end
