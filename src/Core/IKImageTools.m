#import "IKImageTools.h"

#import "IKResourceImage.h"

@implementation IKImageTools

+ (UIImage *)roundedImage:(UIImage *)image
					 size:(CGSize)size
			 cornerRadius:(CGFloat)cornerRadius {
	if (image == nil || size.width <= 0.0f || size.height <= 0.0f) {
		return nil;
	}

	UIGraphicsBeginImageContextWithOptions(size, NO, 0.0f);

	UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0.0f, 0.0f,
																		  size.width, size.height)
												   cornerRadius:cornerRadius];
	[path addClip];

	CGFloat scale = MAX(size.width / image.size.width, size.height / image.size.height);
	CGSize drawSize = CGSizeMake(image.size.width * scale, image.size.height * scale);
	CGRect drawRect = CGRectMake((size.width - drawSize.width) / 2.0f,
								 (size.height - drawSize.height) / 2.0f,
								 drawSize.width, drawSize.height);
	[image drawInRect:drawRect];

	UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();

	return result;
}

+ (UIImage *)placeholderAppIconWithSize:(CGSize)size {
	UIImage *placeholder = [IKResourceImage iconNamed:@"placeholder"];
	if (placeholder != nil) {
		return [self roundedImage:placeholder
							 size:size
					 cornerRadius:MAX(6.0f, size.width * 0.12f)];
	}

	UIGraphicsBeginImageContextWithOptions(size, YES, 0.0f);
	CGContextRef context = UIGraphicsGetCurrentContext();

	CGColorRef topColor = [UIColor colorWithRed:0.72f green:0.77f blue:0.84f alpha:1.0f].CGColor;
	CGColorRef bottomColor = [UIColor colorWithRed:0.55f green:0.61f blue:0.70f alpha:1.0f].CGColor;
	CFArrayRef colors = (__bridge CFArrayRef)[NSArray arrayWithObjects:
											  (__bridge id)topColor,
											  (__bridge id)bottomColor, nil];
	CGGradientRef gradient = CGGradientCreateWithColors(NULL, colors, NULL);
	CGContextDrawLinearGradient(context, gradient,
								CGPointMake(0.0f, 0.0f),
								CGPointMake(0.0f, size.height), 0);
	CGGradientRelease(gradient);

	NSString *mark = @"iK";
	UIFont *font = [UIFont boldSystemFontOfSize:MAX(10.0f, size.width * 0.28f)];
	CGSize textSize = [mark sizeWithFont:font];
	[[UIColor colorWithWhite:1.0f alpha:0.9f] set];
	[mark drawAtPoint:CGPointMake((size.width - textSize.width) / 2.0f,
								  (size.height - textSize.height) / 2.0f)
			 withFont:font];

	UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();

	return result;
}

@end
