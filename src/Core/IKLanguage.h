#import <Foundation/Foundation.h>

BOOL IKUsesEnglish(void);
BOOL IKSetEnglish(BOOL english);
NSString *IKText(NSString *russian) __attribute__((format_arg(1)));
NSString *IKLoadFailureMessage(BOOL tapToRetry);
