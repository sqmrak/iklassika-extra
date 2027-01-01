#import "Core/IKLanguage.h"
#import "IKInstallQueue.h"

#import "IKInstallJob.h"

NSString *const IKInstallQueueDidChangeNotification = @"IKInstallQueueDidChangeNotification";

@interface IKInstallQueue ()

@property (nonatomic, strong) NSMutableArray *mutableJobs;

@end

@implementation IKInstallQueue

+ (IKInstallQueue *)sharedQueue {
	static IKInstallQueue *queue = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		queue = [[IKInstallQueue alloc] init];
	});

	return queue;
}

- (id)init {
	self = [super init];
	if (self) {
		_mutableJobs = [NSMutableArray array];
	}

	return self;
}

- (NSArray *)jobs {
	return [NSArray arrayWithArray:self.mutableJobs];
}

- (IKInstallJob *)addJobWithTitle:(NSString *)title {
	IKInstallJob *job = [[IKInstallJob alloc] init];
	job.identifier = [[NSProcessInfo processInfo] globallyUniqueString];
	job.title = title.length > 0 ? title : IKText(@"Приложение");
	job.status = IKText(@"В очереди");
	job.progress = 0.0f;

	[self.mutableJobs insertObject:job atIndex:0];
	[self notify];

	return job;
}

- (void)removeJob:(IKInstallJob *)job {
	if (job != nil) {
		[self.mutableJobs removeObjectIdenticalTo:job];
		[self notify];
	}
}

- (void)jobDidChange:(IKInstallJob *)job {
	(void)job;
	[self notify];
}

- (void)notify {
	dispatch_async(dispatch_get_main_queue(), ^{
		[[NSNotificationCenter defaultCenter]
			postNotificationName:IKInstallQueueDidChangeNotification object:self];
	});
}

@end
