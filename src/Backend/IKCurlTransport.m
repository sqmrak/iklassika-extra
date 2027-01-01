#import "Core/IKLanguage.h"
#import "IKCurlTransport.h"

#import "IKAPIConfiguration.h"

#import <curl/curl.h>
#import <mbedtls/build_info.h>
#import <mbedtls/platform_time.h>

#include <stdio.h>
#include <stdlib.h>

/* mbedTLS needs milliseconds even on ios 6, which has no clock_gettime */
mbedtls_ms_time_t mbedtls_ms_time(void) {
	NSTimeInterval seconds = [[NSDate date] timeIntervalSince1970];
	return (mbedtls_ms_time_t)(seconds * 1000.0);
}

static size_t IKcurlWriteCallback(char *ptr, size_t size, size_t nmemb, void *userdata) {
	size_t length = size * nmemb;
	NSMutableData *data = (__bridge NSMutableData *)userdata;
	if (length > 16 * 1024 * 1024 - data.length) return 0;
	[data appendBytes:ptr length:length];
	return length;
}

static size_t IKcurlFileWriteCallback(char *ptr, size_t size, size_t nmemb, void *userdata) {
	return fwrite(ptr, size, nmemb, (FILE *)userdata);
}

static size_t IKcurlFileWriteWithProgress(char *ptr, size_t size, size_t nmemb, void *userdata) {
	NSDictionary *context = (__bridge NSDictionary *)userdata;
	FILE *file = [[context objectForKey:@"file"] pointerValue];
	CURL *curl = [[context objectForKey:@"curl"] pointerValue];
	size_t written = fwrite(ptr, size, nmemb, file);

	IKDownloadProgressBlock block = [context objectForKey:@"progress"];
	if (block != nil && written > 0) {
		curl_off_t expected = -1;
		curl_easy_getinfo(curl, CURLINFO_CONTENT_LENGTH_DOWNLOAD_T, &expected);
		NSInteger total = expected > 0 ? (NSInteger)expected : -1;
		block((NSUInteger)ftell(file), total);
	}

	return written;
}

static void IKcurlConfigure(CURL *curl, NSURL *url, NSTimeInterval timeoutInterval,
							NSTimeInterval connectTimeoutInterval,
							curl_write_callback writeFunction, void *writeData) {
	long timeout = (long)timeoutInterval;
	if (timeout < 1) {
		timeout = 1;
	}
	long connectTimeout = (long)connectTimeoutInterval;
	if (connectTimeout < 1) {
		connectTimeout = 1;
	}

	curl_easy_setopt(curl, CURLOPT_URL, [[url absoluteString] UTF8String]);
	curl_easy_setopt(curl, CURLOPT_FOLLOWLOCATION, 1L);
	curl_easy_setopt(curl, CURLOPT_MAXREDIRS, 5L);
	curl_easy_setopt(curl, CURLOPT_REDIR_PROTOCOLS_STR, "https");
	curl_easy_setopt(curl, CURLOPT_CONNECTTIMEOUT, connectTimeout);
	curl_easy_setopt(curl, CURLOPT_TIMEOUT, timeout);
	curl_easy_setopt(curl, CURLOPT_NOSIGNAL, 1L);
	curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, writeFunction);
	curl_easy_setopt(curl, CURLOPT_WRITEDATA, writeData);
	curl_easy_setopt(curl, CURLOPT_USERAGENT, [[IKAPIConfiguration userAgent] UTF8String]);
	curl_easy_setopt(curl, CURLOPT_SSL_VERIFYPEER, 1L);
	curl_easy_setopt(curl, CURLOPT_SSL_VERIFYHOST, 2L);
	curl_easy_setopt(curl, CURLOPT_HTTP_VERSION, CURL_HTTP_VERSION_1_1);

	NSString *caPath = [[NSBundle mainBundle] pathForResource:@"cacert" ofType:@"pem"];
	if (caPath.length > 0) {
		curl_easy_setopt(curl, CURLOPT_CAINFO, [caPath UTF8String]);
	}
}

@implementation IKCurlTransport

+ (void)initializeCurlOnce {
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		curl_global_init(CURL_GLOBAL_DEFAULT);
	});
}

+ (BOOL)isAvailable {
	[self initializeCurlOnce];
	const curl_version_info_data *info = curl_version_info(CURLVERSION_NOW);
	return info != NULL;
}

+ (NSString *)versionString {
	[self initializeCurlOnce];
	const curl_version_info_data *info = curl_version_info(CURLVERSION_NOW);
	if (info == NULL || info->version == NULL) {
		return nil;
	}

	return [NSString stringWithUTF8String:info->version];
}

+ (NSString *)mbedtlsVersionString {
	[self initializeCurlOnce];
	return [NSString stringWithFormat:@"mbedTLS %s", MBEDTLS_VERSION_STRING];
}

+ (NSData *)dataForURL:(NSURL *)url
			statusCode:(NSInteger *)statusCode
				 error:(NSError **)error {
	[self initializeCurlOnce];

	if (statusCode != NULL) {
		*statusCode = 0;
	}

	CURL *curl = curl_easy_init();
	if (curl == NULL) {
		if (error != NULL) {
			*error = [self errorWithCode:1 description:IKText(@"Не удалось инициализировать libcurl")];
		}
		return nil;
	}

	NSMutableData *responseData = [NSMutableData data];
	IKcurlConfigure(curl, url, 30.0, 15.0, IKcurlWriteCallback, (__bridge void *)responseData);

	CURLcode result = curl_easy_perform(curl);

	long httpStatus = 0;
	curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &httpStatus);

	if (statusCode != NULL) {
		*statusCode = (NSInteger)httpStatus;
	}

	if (result != CURLE_OK) {
		NSString *message = [NSString stringWithFormat:@"libcurl: %s",
													   curl_easy_strerror(result)];
		curl_easy_cleanup(curl);
		if (error != NULL) {
			*error = [self errorWithCode:(NSInteger)result description:message];
		}
		return nil;
	}

	curl_easy_cleanup(curl);

	if (httpStatus < 200 || httpStatus >= 300) {
		if (error != NULL) {
			*error = [self errorWithCode:(NSInteger)httpStatus
							 description:[NSString stringWithFormat:@"HTTP %ld", httpStatus]];
		}
		return nil;
	}

	return responseData;
}

+ (BOOL)downloadURL:(NSURL *)url
			 toPath:(NSString *)path
	 timeoutInterval:(NSTimeInterval)timeoutInterval
connectTimeoutInterval:(NSTimeInterval)connectTimeoutInterval
		 statusCode:(NSInteger *)statusCode
		   progress:(IKDownloadProgressBlock)progress
			  error:(NSError **)error {
	[self initializeCurlOnce];

	if (statusCode != NULL) {
		*statusCode = 0;
	}

	CURL *curl = curl_easy_init();
	if (curl == NULL) {
		if (error != NULL) {
			*error = [self errorWithCode:1 description:IKText(@"Не удалось инициализировать libcurl")];
		}
		return NO;
	}

	FILE *file = fopen([path UTF8String], "wb");
	if (file == NULL) {
		curl_easy_cleanup(curl);
		if (error != NULL) {
			*error = [self errorWithCode:2
							 description:[NSString stringWithFormat:IKText(@"Не удалось создать файл: %@"), path]];
		}
		return NO;
	}

	NSMutableDictionary *context = nil;
	if (progress != nil) {
		context = [NSMutableDictionary dictionaryWithObjectsAndKeys:
				   [NSValue valueWithPointer:file], @"file",
				   [NSValue valueWithPointer:curl], @"curl",
				   [progress copy], @"progress",
				   nil];
	}

	IKcurlConfigure(curl, url, timeoutInterval, connectTimeoutInterval,
					progress != nil ? IKcurlFileWriteWithProgress : IKcurlFileWriteCallback,
					progress != nil ? (__bridge void *)context : file);
	long lowSpeedTime = (long)connectTimeoutInterval;
	if (lowSpeedTime < 1) {
		lowSpeedTime = 1;
	}
	curl_easy_setopt(curl, CURLOPT_LOW_SPEED_LIMIT, 1L);
	curl_easy_setopt(curl, CURLOPT_LOW_SPEED_TIME, lowSpeedTime);
	CURLcode result = curl_easy_perform(curl);

	long httpStatus = 0;
	curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &httpStatus);
	curl_easy_cleanup(curl);
	if (fclose(file) != 0 && result == CURLE_OK) result = CURLE_WRITE_ERROR;

	if (statusCode != NULL) {
		*statusCode = (NSInteger)httpStatus;
	}

	if (result != CURLE_OK) {
		[[NSFileManager defaultManager] removeItemAtPath:path error:nil];
		if (error != NULL) {
			*error = [self errorWithCode:(NSInteger)result
							 description:[NSString stringWithFormat:@"libcurl: %s",
																	curl_easy_strerror(result)]];
		}
		return NO;
	}

	if (httpStatus != 200) {
		[[NSFileManager defaultManager] removeItemAtPath:path error:nil];
		if (error != NULL) {
			*error = [self errorWithCode:(NSInteger)httpStatus
							 description:[NSString stringWithFormat:@"HTTP %ld", httpStatus]];
		}
		return NO;
	}

	return YES;
}

+ (NSError *)errorWithCode:(NSInteger)code description:(NSString *)description {
	NSDictionary *info = [NSDictionary dictionaryWithObject:description
													 forKey:NSLocalizedDescriptionKey];
	return [NSError errorWithDomain:@"IKCurlTransportErrorDomain"
							   code:code
						   userInfo:info];
}

@end
