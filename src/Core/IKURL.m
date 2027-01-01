#import "IKURL.h"

@implementation IKURL

+ (NSURL *)URLWithString:(NSString *)string {
	string = [string stringByTrimmingCharactersInSet:
			  [NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (string.length == 0) {
		return nil;
	}

	/* keep existing escapes when encoding spaces and cyrillic paths */
	NSString *escaped = (__bridge_transfer NSString *)CFURLCreateStringByAddingPercentEscapes(
		NULL,
		(__bridge CFStringRef)string,
		CFSTR("%"),
		CFSTR(" "),
		kCFStringEncodingUTF8);

	NSURL *url = escaped != nil ? [NSURL URLWithString:escaped] : nil;
	if (url == nil) {
		url = [NSURL URLWithString:string];
	}

	return url;
}

@end
