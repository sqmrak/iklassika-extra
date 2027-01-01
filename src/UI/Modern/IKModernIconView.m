#import "IKModernIconView.h"

#import "Core/IKImageLoader.h"
#import "IKModernTheme.h"

@interface IKModernIconView ()

@property (nonatomic, assign) CGFloat side;
@property (nonatomic, copy) NSString *currentURLString;

@end

@implementation IKModernIconView

/* rounding redraws the bitmap, so a finished icon is kept per url and side while the lists scroll */
static NSCache *IKModernRoundedIcons(void) {
	static NSCache *cache = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		cache = [[NSCache alloc] init];
		[cache setCountLimit:150];
	});

	return cache;
}

- (id)initWithSide:(CGFloat)side {
	self = [super initWithFrame:CGRectMake(0.0f, 0.0f, side, side)];
	if (self) {
		_side = side;
		self.backgroundColor = [UIColor clearColor];
		self.image = [IKModernTheme placeholderIconWithSide:side];
	}

	return self;
}

- (void)setIconURLString:(NSString *)urlString {
	self.currentURLString = urlString;
	self.image = [IKModernTheme placeholderIconWithSide:self.side];

	if (urlString.length == 0) {
		return;
	}

	NSString *cacheKey = [NSString stringWithFormat:@"%@|%.0f|%d", urlString, self.side, [IKModernTheme isDark]];
	UIImage *rounded = [IKModernRoundedIcons() objectForKey:cacheKey];
	if (rounded != nil) {
		self.image = rounded;
		return;
	}

	__weak IKModernIconView *weakSelf = self;
	CGFloat side = self.side;
	/* a picture from the memory cache comes back inside the call and needs no fade, a downloaded one fades in over the tile */
	__block BOOL immediate = YES;
	[[IKImageLoader sharedLoader] loadImageForURLString:urlString
											completion:^(UIImage *image) {
		IKModernIconView *strongSelf = weakSelf;
		if (strongSelf == nil || image == nil ||
			![strongSelf.currentURLString isEqualToString:urlString]) {
			return;
		}

		UIImage *finished = [IKModernTheme roundedIcon:image side:side];
		if (finished == nil) {
			return;
		}

		[IKModernRoundedIcons() setObject:finished forKey:cacheKey];
		[IKModernTheme setImage:finished onImageView:strongSelf animated:!immediate];
	}];
	immediate = NO;
}

@end
