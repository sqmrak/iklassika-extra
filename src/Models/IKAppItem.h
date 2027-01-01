#import <Foundation/Foundation.h>

@interface IKAppItem : NSObject

@property (nonatomic, assign) NSInteger identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *iconURLString;
@property (nonatomic, copy) NSString *appType;
@property (nonatomic, copy) NSString *category;
@property (nonatomic, copy) NSString *appVersion;
@property (nonatomic, copy) NSString *iosVersion;
@property (nonatomic, assign) BOOL supports64Bit;
@property (nonatomic, copy) NSString *appSize;
@property (nonatomic, copy) NSString *login;
@property (nonatomic, copy) NSString *downloadLink;
@property (nonatomic, copy) NSString *appDescription;
@property (nonatomic, copy) NSString *additionalDescription;
@property (nonatomic, copy) NSString *dateTime;
@property (nonatomic, copy) NSString *bannerImage;
@property (nonatomic, copy) NSArray *screenshotURLStrings;
@property (nonatomic, assign) NSInteger dailyDownloads;

- (id)initWithDictionary:(NSDictionary *)dictionary;

/* nil when the site omits the version */
- (NSString *)versionDisplayText;

- (NSString *)subtitleDisplayText;

@end
