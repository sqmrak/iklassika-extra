#import "Core/IKLanguage.h"
#import "IKDiagnostics.h"

#import "IKAPIClient.h"
#import "IKCurlTransport.h"

@implementation IKDiagnostics

+ (void)runLibcurlTestWithCompletion:(void (^)(NSString *))completion {
	NSURL *url = [NSURL URLWithString:@"https://iklassika.ru/robots.txt"];

	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		@autoreleasepool {
			NSDate *start = [NSDate date];
			NSInteger status = 0;
			NSError *error = nil;
			NSData *data = [IKCurlTransport dataForURL:url statusCode:&status error:&error];
			NSTimeInterval elapsed = -[start timeIntervalSinceNow];

			NSString *message = nil;
			if (data != nil) {
				message = [NSString stringWithFormat:
						   IKText(@"libcurl: %@\n%@\nHTTP %ld · %.0f мс\nПолучено: %lu байт"),
						   [IKCurlTransport versionString],
						   [IKCurlTransport mbedtlsVersionString],
						   (long)status,
						   elapsed * 1000.0,
						   (unsigned long)[data length]];
			} else {
				message = [NSString stringWithFormat:IKText(@"Ошибка: %@"), [error localizedDescription]];
			}

			dispatch_async(dispatch_get_main_queue(), ^{
				if (completion != nil) {
					completion(message);
				}
			});
		}
	});
}

+ (void)runSiteTestWithCompletion:(void (^)(NSString *))completion {
	[[IKAPIClient sharedClient] runDiagnosticRequestWithPath:@"robots.txt"
												  completion:^(NSString *summary, NSError *error) {
		NSString *message = summary;
		if (message.length == 0) {
			message = [NSString stringWithFormat:IKText(@"Ошибка: %@"), [error localizedDescription]];
		}

		if (completion != nil) {
			completion(message);
		}
	}];
}

@end
