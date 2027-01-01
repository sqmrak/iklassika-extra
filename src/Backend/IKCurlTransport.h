#import <Foundation/Foundation.h>

typedef void (^IKDownloadProgressBlock)(NSUInteger bytesWritten, NSInteger totalBytes);

@interface IKCurlTransport : NSObject

+ (BOOL)isAvailable;

+ (NSString *)versionString;

+ (NSString *)mbedtlsVersionString;

/* synchronous, call off the main thread */
+ (NSData *)dataForURL:(NSURL *)url
			statusCode:(NSInteger *)statusCode
				 error:(NSError **)error;

/* both timeouts are in seconds, the shorter one also limits stalls */
+ (BOOL)downloadURL:(NSURL *)url
			 toPath:(NSString *)path
	 timeoutInterval:(NSTimeInterval)timeoutInterval
connectTimeoutInterval:(NSTimeInterval)connectTimeoutInterval
		 statusCode:(NSInteger *)statusCode
		   progress:(IKDownloadProgressBlock)progress
			  error:(NSError **)error;

@end
