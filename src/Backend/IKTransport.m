#import "IKTransport.h"

#import "IKCurlTransport.h"

#import <UIKit/UIKit.h>

/* remember a tls failure so each image does not pay for another failed handshake */
static BOOL IKTransportPrefersCurl = NO;

@implementation IKTransport

+ (NSData *)dataForURL:(NSURL *)url
			statusCode:(NSInteger *)statusCode
			 usedCurl:(BOOL *)usedCurl
				error:(NSError **)error {
	if (usedCurl != NULL) {
		*usedCurl = NO;
	}
	if (statusCode != NULL) {
		*statusCode = 0;
	}

	BOOL curlAvailable = [IKCurlTransport isAvailable];

	BOOL prefersCurl;
	@synchronized(self) {
		prefersCurl = IKTransportPrefersCurl;
	}
	if (curlAvailable && prefersCurl) {
		if (usedCurl) *usedCurl = YES;
		return [IKCurlTransport dataForURL:url statusCode:statusCode error:error];
	}

	NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
														   cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
													   timeoutInterval:20.0];
	[request setHTTPMethod:@"GET"];

	NSHTTPURLResponse *response = nil;
	NSError *connectionError = nil;
	NSData *data = [NSURLConnection sendSynchronousRequest:request
										 returningResponse:&response
													 error:&connectionError];

	NSInteger status = response != nil ? [response statusCode] : 0;
	if (statusCode != NULL) {
		*statusCode = status;
	}

	if (data != nil && status >= 200 && status < 300) {
		return data;
	}

	if (curlAvailable && [connectionError.domain isEqualToString:NSURLErrorDomain] &&
		connectionError.code <= NSURLErrorSecureConnectionFailed &&
		connectionError.code >= NSURLErrorClientCertificateRequired) {
		NSError *curlError = nil;
		NSInteger curlStatus = 0;
		NSData *curlData = [IKCurlTransport dataForURL:url
										   statusCode:&curlStatus
												error:&curlError];
		if (curlData != nil) {
			@synchronized(self) { IKTransportPrefersCurl = YES; }
			if (statusCode != NULL) {
				*statusCode = curlStatus;
			}
			if (usedCurl != NULL) {
				*usedCurl = YES;
			}
			return curlData;
		}

		if (error) *error = curlError ?: connectionError;
		return nil;
	}

	if (error && connectionError) {
		*error = connectionError;
	} else if (error) {
		*error = [NSError errorWithDomain:@"IKTransportErrorDomain"
									 code:status
								 userInfo:[NSDictionary dictionaryWithObject:
										   [NSString stringWithFormat:@"HTTP %ld", (long)status]
																		   forKey:NSLocalizedDescriptionKey]];
	}

	return nil;
}

@end
