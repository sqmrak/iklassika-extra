#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface IKInstallJob : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *status;
@property (nonatomic, assign) CGFloat progress;   // 0.0 ... 1.0
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, assign) BOOL succeeded;
@property (nonatomic, copy) NSString *errorMessage;

@end
