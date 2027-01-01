#import "Core/IKLanguage.h"
#import "Core/IKURL.h"
#import "IKAppInstaller.h"
#import "IKIPAPreflight.h"

#import "Backend/IKInstallJob.h"
#import "Backend/IKInstallQueue.h"
#import "Backend/IKIPADownloader.h"
#import "Models/IKAppItem.h"

#import "Core/ik_package.h"
#include <dlfcn.h>
#include <fcntl.h>
#include <spawn.h>
#include <sys/stat.h>
#include <sys/wait.h>

@protocol IKWorkspace
+ (id<IKWorkspace>)defaultWorkspace;
- (BOOL)installApplication:(NSURL *)url withOptions:(NSDictionary *)options;
@end

static BOOL IKInstallIPA(NSString *path, NSError **error) {
	Class<IKWorkspace> workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
	NSDictionary *options = [NSDictionary dictionaryWithObject:@"User" forKey:@"ApplicationType"];
	if ([(id)workspaceClass respondsToSelector:@selector(defaultWorkspace)]) {
		id<IKWorkspace> workspace = [workspaceClass defaultWorkspace];
		if ([(id)workspace respondsToSelector:@selector(installApplication:withOptions:)])
			return [workspace installApplication:[NSURL fileURLWithPath:path] withOptions:options];
	}

	// ios 5 and 6 have no workspace installer
	void *library = dlopen("/System/Library/PrivateFrameworks/MobileInstallation.framework/MobileInstallation", RTLD_LAZY);
	typedef int (*Install)(NSString *, NSDictionary *, void *, NSString *);
	Install install = library ? (Install)dlsym(library, "MobileInstallationInstall") : NULL;
	int status = install ? install(path, options, NULL, path) : -1;
	if (library) dlclose(library);
	if (status) {
		NSString *reason = install ? IKIPAInstallFailure(path) : IKText(@"Установщик iOS недоступен");
		if (!reason) reason = IKText(@"iOS отклонила установку. Проверьте совместимость приложения и подпись IPA.");
		*error = [NSError errorWithDomain:@"IKInstall" code:status userInfo:
			[NSDictionary dictionaryWithObject:reason forKey:NSLocalizedDescriptionKey]];
	}
	return status == 0;
}

static NSString *IKDEBHelper(void) {
	return [[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:@"ikdpkg"];
}

// output goes to a file, a daemon started by a postinst would keep a pipe open forever
static int IKRunTool(NSString *tool, NSString *argument, NSString *log) {
	const char *path = tool.fileSystemRepresentation;
	char *argv[] = {(char *)path, (char *)argument.fileSystemRepresentation, NULL};
	char *environment[] = {NULL};
	posix_spawn_file_actions_t actions;
	if (posix_spawn_file_actions_init(&actions)) return -1;
	int error = log ? posix_spawn_file_actions_addopen(&actions, STDOUT_FILENO, log.fileSystemRepresentation,
		O_WRONLY | O_CREAT | O_TRUNC, 0644) : 0;
	pid_t pid = 0;
	if (!error) error = posix_spawn(&pid, path, &actions, NULL, argv, environment);
	posix_spawn_file_actions_destroy(&actions);
	if (error) return -1;
	int status = 0;
	while (waitpid(pid, &status, 0) < 0)
		if (errno != EINTR) return -1;
	return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

static BOOL IKInstallDEB(NSString *path, NSError **error) {
	NSString *log = [path stringByAppendingPathExtension:@"log"];
	int status = IKRunTool(IKDEBHelper(), path, log);
	NSData *output = [NSData dataWithContentsOfFile:log];
	[[NSFileManager defaultManager] removeItemAtPath:log error:NULL];
	if (status == 0) {
		// new application bundles have no icon until the cache is rebuilt
		if (IKRunTool(@"/usr/bin/uicache", nil, nil) != 0) NSLog(@"uicache failed");
		return YES;
	}
	// the reason is at the end of the dpkg output
	NSUInteger length = MIN(output.length, (NSUInteger)400);
	NSString *tail = [[NSString alloc] initWithData:[output subdataWithRange:NSMakeRange(output.length - length, length)]
		encoding:NSISOLatin1StringEncoding];
	NSString *reason = tail.length ? tail : [NSString stringWithFormat:@"ikdpkg %d", status];
	*error = [NSError errorWithDomain:@"IKInstall" code:status userInfo:
		[NSDictionary dictionaryWithObject:reason forKey:NSLocalizedDescriptionKey]];
	return NO;
}

/* archive.org can take two minutes to start and hours to finish */
static NSTimeInterval const IKIPADownloadTimeout = 24.0 * 60.0 * 60.0;
static NSTimeInterval const IKIPAConnectTimeout = 120.0;

/* the ios 12 container sandbox denies /var/mobile/Media with cocoa error 513, its own documents always work.
   ikdpkg takes only the media path, which the deb install can write */
static NSString *IKDownloadDirectory(NSError **error) {
	NSString *documents = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) lastObject];
	NSMutableArray *candidates = [NSMutableArray arrayWithObject:@"/var/mobile/Media/Downloads/iKlassikaExtra"];
	if (documents) [candidates addObject:[documents stringByAppendingPathComponent:@"iKlassikaExtra"]];

	NSFileManager *files = [NSFileManager defaultManager];
	for (NSString *directory in candidates) {
		if (![files createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:error]) continue;
		// an existing directory can still refuse new files
		NSString *probe = [directory stringByAppendingPathComponent:@".write-probe"];
		if (![[NSData data] writeToFile:probe options:0 error:error]) continue;
		[files removeItemAtPath:probe error:NULL];
		return directory;
	}
	return nil;
}

static NSString *const IKBackgroundInstallKey = @"IKBackgroundInstallEnabled";

@interface IKAppInstaller ()

@property (nonatomic, copy) IKInstallProgressBlock currentProgress;
@property (nonatomic, strong) NSURL *packageURL;
@property (nonatomic, assign) CGFloat currentFraction;
@property (nonatomic, strong) IKInstallJob *currentJob;

- (void)reportProgress:(NSString *)message fraction:(CGFloat)fraction;

@end

@implementation IKAppInstaller

+ (IKAppInstaller *)sharedInstaller {
	static IKAppInstaller *instance = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		instance = [[IKAppInstaller alloc] init];
	});

	return instance;
}

+ (BOOL)isBackgroundInstallEnabled {
	return [[NSUserDefaults standardUserDefaults] boolForKey:IKBackgroundInstallKey];
}

+ (void)setBackgroundInstallEnabled:(BOOL)enabled {
	[[NSUserDefaults standardUserDefaults] setBool:enabled forKey:IKBackgroundInstallKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

+ (BOOL)canInstallDEB {
	struct stat info;
	return !stat(IKDEBHelper().fileSystemRepresentation, &info) && info.st_uid == 0 && (info.st_mode & S_ISUID);
}

+ (BOOL)isDEBURLString:(NSString *)urlString {
	if (urlString.length == 0) {
		return NO;
	}

	NSURL *url = [IKURL URLWithString:urlString];
	NSString *path = url.path.length > 0 ? url.path : urlString;
	NSRange query = [path rangeOfString:@"?"];
	if (query.location != NSNotFound) {
		path = [path substringToIndex:query.location];
	}
	path = [path stringByTrimmingCharactersInSet:
			[NSCharacterSet characterSetWithCharactersInString:@"/ \t"]];

	return [[path pathExtension] caseInsensitiveCompare:@"deb"] == NSOrderedSame;
}

- (dispatch_queue_t)workQueue {
	static dispatch_queue_t queue = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		queue = dispatch_queue_create("ru.iklassika.extra.install", DISPATCH_QUEUE_SERIAL);
	});

	return queue;
}

#pragma mark - Public

- (void)installApp:(IKAppItem *)app
		  progress:(IKInstallProgressBlock)progress
		completion:(IKInstallCompletion)completion {
	IKInstallProgressBlock progressBlock = progress != nil ? [progress copy] : nil;
	IKInstallCompletion completionBlock = completion != nil ? [completion copy] : nil;

	dispatch_async([self workQueue], ^{
		@autoreleasepool {
			[self installAppOnWorkQueue:app progress:progressBlock completion:completionBlock];
		}
	});
}

#pragma mark - Work queue

- (void)installAppOnWorkQueue:(IKAppItem *)app
					  progress:(IKInstallProgressBlock)progress
					completion:(IKInstallCompletion)completion {
	if (app == nil) {
		[self finishWithSuccess:NO message:IKText(@"Не выбрано приложение.") error:nil completion:completion];
		return;
	}

	dispatch_sync(dispatch_get_main_queue(), ^{
		self.currentJob = [[IKInstallQueue sharedQueue] addJobWithTitle:app.title];
	});
	self.currentFraction = 0.0f;
	NSString *link = app.downloadLink;
	NSURL *url = link.length > 0 ? [IKURL URLWithString:link] : nil;
	if (url == nil ||
		!url.host.length || ![url.scheme.lowercaseString isEqualToString:@"https"]) {
		[self finishWithSuccess:NO
						message:IKText(@"Для установки нужна корректная ссылка HTTPS.")
						  error:nil
					 completion:completion];
		return;
	}

	BOOL deb = [IKAppInstaller isDEBURLString:link];
	self.currentProgress = progress;
	self.packageURL = nil;

	NSFileManager *fileManager = [NSFileManager defaultManager];
	NSError *dirError = nil;
	NSString *tempDir = IKDownloadDirectory(&dirError);
	if (!tempDir) {
		[self finishWithSuccess:NO
						message:[NSString stringWithFormat:@"%@\n%@", IKText(@"Не удалось подготовить каталог для загрузки."),
									   dirError.localizedDescription]
						  error:dirError
					 completion:completion];
		self.currentProgress = nil;
		return;
	}

	NSString *fileName = [NSString stringWithFormat:@"ikapp-%ld-%@.%@",
						  (long)app.identifier, [[NSProcessInfo processInfo] globallyUniqueString], deb ? @"deb" : @"ipa"];
	NSString *packagePath = [tempDir stringByAppendingPathComponent:fileName];

	BOOL success = NO;
	NSError *resultError = nil;
	NSString *message = nil;

	[self reportProgress:IKText(@"Загрузка…")];
	NSInteger status = 0;
	
	NSError *downloadError = nil;
	BOOL downloaded = [IKIPADownloader downloadURL:url
											toPath:packagePath
									timeoutInterval:IKIPADownloadTimeout
							  connectTimeoutInterval:IKIPAConnectTimeout
										statusCode:&status
										 usedCurl:NULL
										  progress:^(NSUInteger bytesWritten, NSInteger totalBytes) {
			CGFloat fraction = totalBytes > 0
				? MIN(0.9f, 0.9f * (CGFloat)bytesWritten / (CGFloat)totalBytes) : 0.0f;
			if (fraction >= self.currentFraction + 0.005f || fraction == 0.9f)
				[self reportProgress:IKText(@"Загрузка…") fraction:fraction];
		}
											error:&downloadError];

	if (!downloaded) {
		NSString *detail = [downloadError localizedDescription];
		if (detail.length == 0) {
			detail = [NSString stringWithFormat:@"HTTP %ld", (long)status];
		}
		resultError = downloadError;
		message = [NSString stringWithFormat:IKText(@"Не удалось скачать пакет: %@"), detail];
	} else {
		NSFileHandle *file = [NSFileHandle fileHandleForReadingAtPath:packagePath];
		NSData *header = [file readDataOfLength:72];
		[file closeFile];
		if (!ik_package_header(header.bytes, header.length, deb)) {
			message = IKText(@"Формат пакета не совпадает со ссылкой.");
		} else if (deb && [IKAppInstaller canInstallDEB]) {
			[self reportProgress:IKText(@"Установка…") fraction:0.92f];
			success = IKInstallDEB(packagePath, &resultError);
			message = success
				? [NSString stringWithFormat:IKText(@"«%@» установлено. если это твик, сделай respring :3"), app.title ?: @""]
				: [NSString stringWithFormat:IKText(@"Не удалось установить: %@"), resultError.localizedDescription];
		} else if (deb) {
			self.packageURL = [NSURL fileURLWithPath:packagePath];
			message = IKText(@"DEB скачан. Подтвердите установку в менеджере пакетов.");
			success = YES;
		} else if ((message = IKIPAConflict(packagePath))) {
			resultError = [NSError errorWithDomain:@"IKInstall" code:409
				userInfo:@{NSLocalizedDescriptionKey: message}];
		} else {
			[self reportProgress:IKText(@"Установка…") fraction:0.92f];
			success = IKInstallIPA(packagePath, &resultError);
			if (success) {
				NSString *name = app.title.length > 0 ? app.title : IKText(@"Приложение");
				message = [NSString stringWithFormat:IKText(@"«%@» установлено."), name];
			} else {
				NSString *detail = resultError.localizedDescription;
				message = detail.length > 0
					? [NSString stringWithFormat:IKText(@"Не удалось установить: %@"), detail]
					: IKText(@"Не удалось установить приложение.");
			}
		}
	}

	if (!self.packageURL && [fileManager fileExistsAtPath:packagePath]) {
		NSError *cleanup = nil;
		if (![fileManager removeItemAtPath:packagePath error:&cleanup]) NSLog(@"%@", cleanup);
	}
	self.currentProgress = nil;

	[self finishWithSuccess:success message:message error:resultError completion:completion];
}

#pragma mark - Helpers

- (void)reportProgress:(NSString *)message {
	[self reportProgress:message fraction:self.currentFraction];
}

- (void)reportProgress:(NSString *)message fraction:(CGFloat)fraction {
	self.currentFraction = fraction;

	IKInstallJob *job = self.currentJob;
	if (job != nil && message.length > 0) {
		dispatch_async(dispatch_get_main_queue(), ^{
			job.status = message;
			job.progress = fraction;
			[[IKInstallQueue sharedQueue] jobDidChange:job];
		});
	}

	IKInstallProgressBlock block = self.currentProgress;
	if (block == nil || message.length == 0) {
		return;
	}

	dispatch_async(dispatch_get_main_queue(), ^{
		block(message, fraction);
	});
}

- (void)finishWithSuccess:(BOOL)success
				  message:(NSString *)message
					error:(NSError *)error
			   completion:(IKInstallCompletion)completion {
	IKInstallJob *job = self.currentJob;
	if (job != nil) {
		dispatch_async(dispatch_get_main_queue(), ^{
			job.finished = YES;
			job.succeeded = success;
			if (success) job.progress = 1.0f;
			job.status = message.length > 0 ? message : (success ? IKText(@"Готово") : IKText(@"Ошибка"));
			job.errorMessage = success ? nil : message;
			[[IKInstallQueue sharedQueue] jobDidChange:job];
		});
		self.currentJob = nil;
	}

	NSURL *packageURL = self.packageURL;
	self.packageURL = nil;
	if (error) NSLog(@"%@", error.localizedDescription);
	if (completion == nil) {
		return;
	}

	dispatch_async(dispatch_get_main_queue(), ^{
		completion(success, message, packageURL);
	});
}

@end
