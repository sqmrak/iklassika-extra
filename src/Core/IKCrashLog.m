#import "IKCrashLog.h"

#import <execinfo.h>
#import <fcntl.h>
#import <signal.h>
#import <unistd.h>

/* the signal handler may only use calls that are safe in it, so the path and the descriptor are prepared at install */
static int IKCrashLogDescriptor = -1;

static NSString *IKCrashLogPath(void) {
	NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
	NSString *base = dirs.count > 0 ? [dirs objectAtIndex:0] : NSTemporaryDirectory();
	return [base stringByAppendingPathComponent:@"crashlog.txt"];
}

static void IKCrashSignalHandler(int signalNumber) {
	if (IKCrashLogDescriptor >= 0) {
		const char header[] = "\n== fatal signal ==\n";
		write(IKCrashLogDescriptor, header, sizeof(header) - 1);
		char number[16];
		int length = 0;
		int value = signalNumber;
		char digits[8];
		int count = 0;
		do {
			digits[count++] = (char)('0' + value % 10);
			value /= 10;
		} while (value > 0 && count < 8);
		while (count > 0) {
			number[length++] = digits[--count];
		}
		number[length++] = '\n';
		write(IKCrashLogDescriptor, number, (size_t)length);

		void *frames[64];
		int depth = backtrace(frames, 64);
		backtrace_symbols_fd(frames, depth, IKCrashLogDescriptor);
	}

	/* hand the signal back to the default action so the process still ends as it would have */
	signal(signalNumber, SIG_DFL);
	raise(signalNumber);
}

static void IKCrashExceptionHandler(NSException *exception) {
	[IKCrashLog note:[NSString stringWithFormat:@"uncaught exception %@: %@\n%@", exception.name, exception.reason,
					  [[exception callStackSymbols] componentsJoinedByString:@"\n"]]];
}

@implementation IKCrashLog

+ (void)install {
	NSString *path = IKCrashLogPath();
	IKCrashLogDescriptor = open([path fileSystemRepresentation], O_WRONLY | O_CREAT | O_APPEND, 0644);
	if (IKCrashLogDescriptor < 0) {
		NSLog(@"[IKClient] crash log %@ cannot be opened", path);
	}

	NSSetUncaughtExceptionHandler(&IKCrashExceptionHandler);
	int signals[] = {SIGSEGV, SIGBUS, SIGILL, SIGABRT, SIGFPE, SIGPIPE};
	for (size_t index = 0; index < sizeof(signals) / sizeof(signals[0]); index++) {
		signal(signals[index], IKCrashSignalHandler);
	}

	[self note:@"launch"];
}

+ (void)note:(NSString *)line {
	if (IKCrashLogDescriptor < 0) {
		return;
	}

	NSString *text = [NSString stringWithFormat:@"%.0f %@\n", [[NSDate date] timeIntervalSince1970], line];
	const char *bytes = [text UTF8String];
	write(IKCrashLogDescriptor, bytes, strlen(bytes));
}

@end
