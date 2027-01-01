#import "IKProgress.h"
#import "Core/IKDesign.h"
#import "UI/Modern/IKModernTheme.h"
#import <QuartzCore/QuartzCore.h>
#include <dlfcn.h>

static BOOL IKReduceMotion(void) {
	BOOL (*reduced)(void) = dlsym(RTLD_DEFAULT, "UIAccessibilityIsReduceMotionEnabled");
	return reduced && reduced();
}

/* senko samples the material easing curve once per animation */
static double bezier_at(double t, double a, double b) {
	double u = 1.0 - t;
	return 3.0 * u * u * t * a + 3.0 * u * t * t * b + t * t * t;
}

static double standard_ease(double x) {
	const double x1 = 0.4, y1 = 0.0, x2 = 0.2, y2 = 1.0;
	if (x <= 0.0) return 0.0;
	if (x >= 1.0) return 1.0;
	double lo = 0.0, hi = 1.0, t = x;
	for (int i = 0; i < 24; ++i) {
		double got = bezier_at(t, x1, x2);
		if (got < x) lo = t; else hi = t;
		t = (lo + hi) * 0.5;
	}
	return bezier_at(t, y1, y2);
}

static NSString * const kSpinnerRotateKey = @"ik.material.rotate";
static NSString * const kSpinnerSweepKey = @"ik.material.sweep";


enum {
	kSpinnerCycles = 4,
	kSpinnerSamples = 270
};
static const double kSpinnerCycle = 1.35;	 /* seconds for one grow and catch up */
static const double kSpinnerExpand = 0.494;   /* share of a cycle the arc spends growing */
static const double kSpinnerMinimum = 0.02;   /* shortest arc, in turns */
static const double kSpinnerBaseTurns = 1520.0 / 360.0; /* steady turning per period */

/* seven turns close the four sweep cycles without a jump */
static void IKStartRing(CAShapeLayer *arc) {
	if (!arc || IKReduceMotion()) return;
	if ([arc animationForKey:kSpinnerRotateKey]) return;
	static CAKeyframeAnimation *turn, *grow;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		const double period = kSpinnerCycle * kSpinnerCycles;
		const double perCycle = (7.0 - kSpinnerBaseTurns) / kSpinnerCycles;
		const double longest = perCycle + kSpinnerMinimum;

		NSMutableArray *rotation = [NSMutableArray arrayWithCapacity:kSpinnerSamples + 1];
		NSMutableArray *sweep = [NSMutableArray arrayWithCapacity:kSpinnerSamples + 1];
		NSMutableArray *times = [NSMutableArray arrayWithCapacity:kSpinnerSamples + 1];
		for (int i = 0; i <= kSpinnerSamples; ++i) {
			double fraction = (double)i / (double)kSpinnerSamples;
			double t = fraction * period;
			int cycle = (int)floor(t / kSpinnerCycle);
			if (cycle >= kSpinnerCycles) cycle = kSpinnerCycles - 1;
			double u = (t - cycle * kSpinnerCycle) / kSpinnerCycle;
			double length, extra;
			if (u < kSpinnerExpand) {
				double p = standard_ease(u / kSpinnerExpand);
				length = kSpinnerMinimum + (longest - kSpinnerMinimum) * p;
				extra = cycle * perCycle;
			} else {
				double p = standard_ease((u - kSpinnerExpand) / (1.0 - kSpinnerExpand));
				length = longest - (longest - kSpinnerMinimum) * p;
				extra = cycle * perCycle + perCycle * p;
			}
			double turns = kSpinnerBaseTurns * fraction + extra;
			[rotation addObject:[NSNumber numberWithDouble:turns * 2.0 * M_PI]];
			[sweep addObject:[NSNumber numberWithDouble:length]];
			[times addObject:[NSNumber numberWithDouble:fraction]];
		}

		turn = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
		turn.values = rotation;
		turn.keyTimes = times;
		turn.calculationMode = kCAAnimationLinear;
		turn.duration = period;
		turn.repeatCount = HUGE_VALF;
		turn.removedOnCompletion = NO;

		grow = [CAKeyframeAnimation animationWithKeyPath:@"strokeEnd"];
		grow.values = sweep;
		grow.keyTimes = times;
		grow.calculationMode = kCAAnimationLinear;
		grow.duration = period;
		grow.repeatCount = HUGE_VALF;
		grow.removedOnCompletion = NO;
	});
	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	arc.strokeStart = 0.0f;
	arc.strokeEnd = (CGFloat)kSpinnerMinimum;
	[CATransaction commit];

	[arc addAnimation:turn forKey:kSpinnerRotateKey];
	[arc addAnimation:grow forKey:kSpinnerSweepKey];
}

@implementation IKSpinner {
	CAShapeLayer *_arc;
	UIActivityIndicatorView *_system;
	BOOL _running;
}

- (instancetype)initWithLargeStyle:(BOOL)large {
	self = [super initWithFrame:CGRectZero];
	if (!self) return nil;
	self.hidden = YES;
	self.userInteractionEnabled = NO;
	if ([IKDesign isExpressive]) {
		_arc = [CAShapeLayer layer];
		_arc.strokeColor = [IKModernTheme accentColor].CGColor;
		_arc.fillColor = nil;
		_arc.lineCap = kCALineCapRound;
		_arc.strokeEnd = 0.72;
		_arc.lineWidth = large ? 4 : 3;
		[self.layer addSublayer:_arc];
	} else {
		BOOL light = ![IKDesign isDark] && (!large || [IKDesign isModern]);
		UIActivityIndicatorViewStyle style = light ? UIActivityIndicatorViewStyleGray :
			(large ? UIActivityIndicatorViewStyleWhiteLarge : UIActivityIndicatorViewStyleWhite);
		_system = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:style];
		[self addSubview:_system];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	_system.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
	if (!_arc || CGRectGetWidth(self.bounds) <= 6) return;
	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	_arc.bounds = self.bounds;
	_arc.position = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
	_arc.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(self.bounds, 3, 3)].CGPath;
	[CATransaction commit];
}

- (void)didMoveToWindow {
	[super didMoveToWindow];
	if (_running && self.window) {
		IKStartRing(_arc);
		[_system startAnimating];
	} else {
		[_arc removeAllAnimations];
		[_system stopAnimating];
	}
}

- (void)startAnimating {
	_running = YES;
	self.hidden = NO;
	if (self.window) {
		IKStartRing(_arc);
		[_system startAnimating];
	}
}

- (void)stopAnimating {
	_running = NO;
	self.hidden = YES;
	[_arc removeAllAnimations];
	[_system stopAnimating];
}
@end

@implementation IKWaveProgress {
	CAShapeLayer *_wave;
	CALayer *_clip;
	CALayer *_track;
	CALayer *_stop;
	CGFloat _fraction;
	CGFloat _width;
	BOOL _failed;
}

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (!self) return nil;
	_track = [CALayer layer];
	_track.cornerRadius = 2;
	_track.backgroundColor = [[IKModernTheme accentColor] colorWithAlphaComponent:0.19].CGColor;
	[self.layer addSublayer:_track];
	_stop = [CALayer layer];
	_stop.cornerRadius = 2;
	[self.layer addSublayer:_stop];
	_clip = [CALayer layer];
	_clip.masksToBounds = YES;
	[self.layer addSublayer:_clip];
	_wave = [CAShapeLayer layer];
	_wave.lineWidth = 4;
	_wave.fillColor = nil;
	_wave.lineCap = kCALineCapRound;
	[_clip addSublayer:_wave];
	return self;
}

- (void)setFraction:(CGFloat)fraction failed:(BOOL)failed {
	_fraction = MIN(1, MAX(0, fraction));
	_failed = failed;
	[self setNeedsLayout];
}

- (void)didMoveToWindow {
	[super didMoveToWindow];
	if (!self.window) [_wave removeAllAnimations];
	else [self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.bounds.size.width;
	CGFloat filled = _fraction * width;
	CGFloat remaining = MAX(0, width - filled - 7);
	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	_track.frame = CGRectMake(width - remaining, 5, remaining, 4);
	_stop.frame = CGRectMake(MAX(0, width - 4), 5, 4, 4);
	_stop.hidden = remaining < 8;
	_clip.frame = CGRectMake(0, 0, filled, 14);
	UIColor *color = _failed ? [IKModernTheme errorColor] : [IKModernTheme accentColor];
	_stop.backgroundColor = color.CGColor;
	_wave.strokeColor = color.CGColor;
	if (_width != width) {
		_width = width;
		_wave.frame = CGRectMake(0, 0, width + 24, 14);
		UIBezierPath *path = [UIBezierPath bezierPath];
		[path moveToPoint:CGPointMake(-2, 7)];
		for (CGFloat x = -2; x < width + 24; x += 24) {
			[path addCurveToPoint:CGPointMake(x + 12, 7) controlPoint1:CGPointMake(x + 4, 3) controlPoint2:CGPointMake(x + 8, 3)];
			[path addCurveToPoint:CGPointMake(x + 24, 7) controlPoint1:CGPointMake(x + 16, 11) controlPoint2:CGPointMake(x + 20, 11)];
		}
		_wave.path = path.CGPath;
	}
	[CATransaction commit];
	if (!self.window || _failed || _fraction <= 0 || _fraction >= 1 || IKReduceMotion()) {
		[_wave removeAnimationForKey:@"phase"];
	} else if (![_wave animationForKey:@"phase"]) {
		CABasicAnimation *phase = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
		phase.fromValue = @0;
		phase.toValue = @(-24);
		phase.duration = 0.85;
		phase.repeatCount = HUGE_VALF;
		[_wave addAnimation:phase forKey:@"phase"];
	}
}
@end
