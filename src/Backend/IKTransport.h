#import <Foundation/Foundation.h>

/* call off the main thread, libcurl takes over if system tls fails */
@interface IKTransport : NSObject

+ (NSData *)dataForURL:(NSURL *)url
			statusCode:(NSInteger *)statusCode
			 usedCurl:(BOOL *)usedCurl
				error:(NSError **)error;

@end
