#import <Foundation/Foundation.h>

typedef enum {
	IKSlideMediaBanner = 0,
	IKSlideMediaCascade,
	IKSlideMediaMatrix
} IKSlideMedia;

typedef enum {
	IKSlideLinkNone = 0,
	IKSlideLinkApp,
	IKSlideLinkAppsOfTheDay,
	IKSlideLinkGamesOfTheDay,
	IKSlideLinkCollection
} IKSlideLink;

@interface IKSlide : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *buttonTitle;
@property (nonatomic, copy, readonly) NSString *mediaURLString;
/* nil when the slide has no background image */
@property (nonatomic, copy, readonly) NSString *backgroundURLString;
@property (nonatomic, assign, readonly) IKSlideMedia media;
@property (nonatomic, assign, readonly) IKSlideLink link;
@property (nonatomic, assign, readonly) NSInteger appID;
@property (nonatomic, assign, readonly) long long collectionID;

+ (NSArray *)slidesFromHTMLData:(NSData *)data error:(NSError **)error;

@end
