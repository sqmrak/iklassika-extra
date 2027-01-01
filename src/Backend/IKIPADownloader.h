#import <Foundation/Foundation.h>

typedef void (^IKIPADownloadProgressBlock)(NSUInteger bytesWritten, NSInteger totalBytes);

/* stream to disk and retry with libcurl if the system cannot negotiate tls */
@interface IKIPADownloader : NSObject

+ (BOOL)downloadURL:(NSURL *)url
			 toPath:(NSString *)path
	 timeoutInterval:(NSTimeInterval)timeoutInterval
connectTimeoutInterval:(NSTimeInterval)connectTimeoutInterval
		 statusCode:(NSInteger *)statusCode
		  usedCurl:(BOOL *)usedCurl
		   progress:(IKIPADownloadProgressBlock)progress
			 error:(NSError **)error;

@end
