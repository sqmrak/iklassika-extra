#import "Core/IKLanguage.h"
#import "IKIPADownloader.h"

#import "Backend/IKAPIConfiguration.h"
#import "Backend/IKCurlTransport.h"

static NSString *const IKIPADownloaderErrorDomain = @"IKIPADownloaderErrorDomain";

@interface IKIPADownloadDelegate : NSObject <NSURLConnectionDelegate, NSURLConnectionDataDelegate>

@property (nonatomic, copy) NSString *path;
@property (nonatomic, strong) NSFileHandle *fileHandle;
@property (nonatomic, assign) NSInteger statusCode;
@property (nonatomic, strong) NSError *error;
@property (nonatomic, assign) NSUInteger redirects;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, assign) long long expectedBytes;
@property (nonatomic, assign) unsigned long long receivedBytes;
@property (nonatomic, copy) IKIPADownloadProgressBlock progress;

@end

@implementation IKIPADownloadDelegate

- (void)connection:(NSURLConnection *)connection didReceiveResponse:(NSURLResponse *)response {
	self.statusCode = [response isKindOfClass:[NSHTTPURLResponse class]]
		? [(NSHTTPURLResponse *)response statusCode] : 200;

	if (self.statusCode != 200) {
		self.error = [NSError errorWithDomain:IKIPADownloaderErrorDomain
										code:self.statusCode
									userInfo:[NSDictionary dictionaryWithObject:
											  [NSString stringWithFormat:@"HTTP %ld", (long)self.statusCode]
																		forKey:NSLocalizedDescriptionKey]];
		[connection cancel];
		[self finish];
		return;
	}

	self.expectedBytes = [response expectedContentLength];
	self.receivedBytes = 0;
	if ([[NSFileManager defaultManager] createFileAtPath:self.path contents:nil attributes:nil])
		self.fileHandle = [NSFileHandle fileHandleForWritingAtPath:self.path];
	if (self.fileHandle == nil) {
		self.error = [NSError errorWithDomain:IKIPADownloaderErrorDomain
										code:2
									userInfo:[NSDictionary dictionaryWithObject:IKText(@"Не удалось создать файл")
																		forKey:NSLocalizedDescriptionKey]];
		[connection cancel];
		[self finish];
	}
}

- (void)connection:(NSURLConnection *)connection didReceiveData:(NSData *)data {
	if (self.fileHandle == nil) {
		return;
	}

	@try {
		[self.fileHandle writeData:data];
		self.receivedBytes += data.length;
		if (self.progress != nil) {
			if (self.expectedBytes > NSIntegerMax)
				self.progress((NSUInteger)(self.receivedBytes / 1024), (NSInteger)(self.expectedBytes / 1024));
			else
				self.progress((NSUInteger)self.receivedBytes, (NSInteger)self.expectedBytes);
		}
	} @catch (NSException *exception) {
		self.error = [NSError errorWithDomain:IKIPADownloaderErrorDomain
										code:3
									userInfo:[NSDictionary dictionaryWithObject:[exception reason]
																		forKey:NSLocalizedDescriptionKey]];
		[connection cancel];
		[self finish];
	}
}

- (void)connectionDidFinishLoading:(NSURLConnection *)connection {
	[self finish];
}

- (void)connection:(NSURLConnection *)connection didFailWithError:(NSError *)error {
	self.error = error;
	[self finish];
}

- (void)connection:(NSURLConnection *)connection
willSendRequestForAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge {
	[[challenge sender] continueWithoutCredentialForAuthenticationChallenge:challenge];
}

- (NSURLRequest *)connection:(NSURLConnection *)connection
			 willSendRequest:(NSURLRequest *)request
			redirectResponse:(NSURLResponse *)response {
	if (response && (![request.URL.scheme.lowercaseString isEqualToString:@"https"] || ++self.redirects > 5)) {
		self.error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorRedirectToNonExistentLocation userInfo:nil];
		[connection cancel];
		[self finish];
		return nil;
	}
	return request;
}

- (void)finish {
	[self.fileHandle closeFile];
	self.fileHandle = nil;
	self.finished = YES;
}

@end

@implementation IKIPADownloader

+ (BOOL)downloadURL:(NSURL *)url
			 toPath:(NSString *)path
	 timeoutInterval:(NSTimeInterval)timeoutInterval
connectTimeoutInterval:(NSTimeInterval)connectTimeoutInterval
		 statusCode:(NSInteger *)statusCode
		  usedCurl:(BOOL *)usedCurl
		   progress:(IKIPADownloadProgressBlock)progress
			 error:(NSError **)error {
	if (statusCode != NULL) {
		*statusCode = 0;
	}
	if (usedCurl != NULL) {
		*usedCurl = NO;
	}

	NSFileManager *fileManager = [NSFileManager defaultManager];
	if ([fileManager fileExistsAtPath:path] && ![fileManager removeItemAtPath:path error:error]) return NO;

	NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
														   cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
													   timeoutInterval:connectTimeoutInterval];
	[request setHTTPMethod:@"GET"];
	[request setValue:[IKAPIConfiguration userAgent] forHTTPHeaderField:@"User-Agent"];

	IKIPADownloadDelegate *delegate = [[IKIPADownloadDelegate alloc] init];
	delegate.path = path;
	delegate.progress = progress;
	NSURLConnection *connection = [[NSURLConnection alloc] initWithRequest:request
																 delegate:delegate
														 startImmediately:NO];
	[connection scheduleInRunLoop:[NSRunLoop currentRunLoop] forMode:NSDefaultRunLoopMode];
	[connection start];

	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:timeoutInterval];
	while (!delegate.finished && [deadline timeIntervalSinceNow] > 0.0) {
		[[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
								beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.2]];
	}

	NSInteger status = delegate.statusCode;
	NSError *failure = delegate.error;
	BOOL success = delegate.finished && failure == nil && status >= 200 && status < 300;
	if (success) {
		NSDictionary *attributes = [fileManager attributesOfItemAtPath:path error:nil];
		unsigned long long size = [[attributes objectForKey:NSFileSize] unsignedLongLongValue];
		success = size > 0 && (delegate.expectedBytes < 0 || size == (unsigned long long)delegate.expectedBytes);
		if (!success)
			failure = [NSError errorWithDomain:IKIPADownloaderErrorDomain code:5 userInfo:
				@{NSLocalizedDescriptionKey: IKText(@"Файл пуст или загружен не полностью.")}];
	}

	if (!delegate.finished) {
		[connection cancel];
		[delegate.fileHandle closeFile];
		failure = [NSError errorWithDomain:IKIPADownloaderErrorDomain
									 code:4
								 userInfo:[NSDictionary dictionaryWithObject:IKText(@"Скачивание превысило таймаут")
																	forKey:NSLocalizedDescriptionKey]];
	}

	if (!success && [failure.domain isEqualToString:NSURLErrorDomain] && failure.code <= NSURLErrorSecureConnectionFailed && failure.code >= NSURLErrorClientCertificateRequired) {
		[fileManager removeItemAtPath:path error:nil];

		NSInteger curlStatus = 0;
		NSError *curlError = nil;
		BOOL curlOK = [IKCurlTransport downloadURL:url
										   toPath:path
								   timeoutInterval:timeoutInterval
							  connectTimeoutInterval:connectTimeoutInterval
										statusCode:&curlStatus
										  progress:progress
											 error:&curlError];
		if (curlOK) {
			success = YES;
			status = curlStatus;
			failure = nil;
			if (usedCurl != NULL) {
				*usedCurl = YES;
			}
		} else {
			status = curlStatus;
			failure = curlError != nil ? curlError : failure;
		}
	}

	if (statusCode != NULL) {
		*statusCode = status;
	}

	if (!success) {
		if (error != NULL) {
			*error = failure;
		}
		[fileManager removeItemAtPath:path error:nil];
		return NO;
	}

	return YES;
}

@end
