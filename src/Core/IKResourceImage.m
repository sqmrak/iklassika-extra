#import "IKResourceImage.h"

@implementation IKResourceImage

+ (UIImage *)iconNamed:(NSString *)name {
	if (name.length == 0) {
		return nil;
	}

	NSString *relativeName = [@"Icons/" stringByAppendingString:name];
	UIImage *image = [UIImage imageNamed:relativeName];

	if (image == nil) {
		image = [UIImage imageNamed:name];
	}

	if (image == nil) {
		NSString *path = [[NSBundle mainBundle] pathForResource:name
														 ofType:@"png"
													inDirectory:@"Icons"];
		if (path.length > 0) {
			image = [UIImage imageWithContentsOfFile:path];
		}
	}

	return image;
}

@end
