#import "Core/IKLanguage.h"
#import "IKSlide.h"

#import "Core/ik_slider.h"

@interface IKSlide ()

@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *buttonTitle;
@property (nonatomic, copy, readwrite) NSString *mediaURLString;
@property (nonatomic, copy, readwrite) NSString *backgroundURLString;
@property (nonatomic, assign, readwrite) IKSlideMedia media;
@property (nonatomic, assign, readwrite) IKSlideLink link;
@property (nonatomic, assign, readwrite) NSInteger appID;
@property (nonatomic, assign, readwrite) long long collectionID;

@end

@implementation IKSlide

+ (NSArray *)slidesFromHTMLData:(NSData *)data error:(NSError **)error {
	ik_slide parsed[IK_SLIDER_MAX_SLIDES];
	size_t count = 0;
	ik_slider_status status = ik_slider_parse([data bytes], [data length], parsed, IK_SLIDER_MAX_SLIDES, &count);

	if (status != IK_SLIDER_OK) {
		if (error != NULL) {
			NSString *reason = status == IK_SLIDER_ERR_NO_SLIDES ? IKText(@"На странице нет слайдов")
				: (status == IK_SLIDER_ERR_TOO_LARGE ? IKText(@"Страница слишком большая") : IKText(@"На странице нет слайдера"));
			*error = [NSError errorWithDomain:@"IKSlider"
										 code:status
									 userInfo:[NSDictionary dictionaryWithObject:reason
																		  forKey:NSLocalizedDescriptionKey]];
		}
		return nil;
	}

	NSMutableArray *slides = [NSMutableArray arrayWithCapacity:count];
	for (size_t index = 0; index < count; index++) {
		IKSlide *slide = [[IKSlide alloc] init];
		slide.title = [NSString stringWithUTF8String:parsed[index].title];
		slide.buttonTitle = [NSString stringWithUTF8String:parsed[index].button_title];
		slide.mediaURLString = [NSString stringWithUTF8String:parsed[index].media_url];
		if (parsed[index].background_url[0] != '\0') {
			slide.backgroundURLString = [NSString stringWithUTF8String:parsed[index].background_url];
		}
		slide.media = (IKSlideMedia)parsed[index].media;
		slide.link = (IKSlideLink)parsed[index].link;
		slide.appID = parsed[index].app_id;
		slide.collectionID = parsed[index].collection_id;

		/* the parser cuts at character boundaries, so a nil string means a bug there and the slide is not shown */
		if (slide.title == nil || slide.mediaURLString == nil || slide.buttonTitle == nil) {
			NSLog(@"[IKClient] slider slide %lu has invalid utf-8", (unsigned long)index);
			continue;
		}

		[slides addObject:slide];
	}

	return slides;
}

@end
