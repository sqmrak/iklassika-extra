#import <Foundation/Foundation.h>

/* a nil result leaves the final compatibility check to ios */
NSString *IKIPAConflict(NSString *path);

/* match the unique temporary filename before reading an installation error */
NSString *IKIPAInstallFailure(NSString *path);
