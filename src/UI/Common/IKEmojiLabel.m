#import "IKEmojiLabel.h"
#import "Core/exteria_emoji.h"
#import <CoreText/CoreText.h>

static UIImage *IKEmojiImage(uint16_t index) {
	static NSData *pack;
	static NSCache *cache;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		NSString *file = [[NSBundle mainBundle] pathForResource:@"emoji" ofType:@"pack"];
		NSError *error = nil;
		NSData *data = file ? [NSData dataWithContentsOfFile:file options:NSDataReadingMappedIfSafe error:&error] : nil;
		uint32_t count = 0;
		if (data.length >= 12 && !memcmp(data.bytes, "EXEM", 4)) memcpy(&count, (const char *)data.bytes + 4, 4);
		if (count == exteria_emoji_image_count && data.length >= 12 + count * 8) pack = data;
		else NSLog(@"Invalid emoji pack: %@", error);
		cache = [[NSCache alloc] init];
		cache.countLimit = 96;
	});
	if (!pack || index >= exteria_emoji_image_count) return nil;
	UIImage *image = [cache objectForKey:@(index)];
	if (image) return image;
	uint32_t record[2];
	memcpy(record, (const char *)pack.bytes + 12 + index * 8, 8);
	if ((uint64_t)record[0] + record[1] > pack.length || record[1] > 131072) return nil;
	image = [UIImage imageWithData:[pack subdataWithRange:NSMakeRange(record[0], record[1])]];
	if (image) [cache setObject:image forKey:@(index)];
	return image;
}

@implementation IKEmojiLabel

- (CGFloat)emojiHeight:(CGFloat)width drawing:(BOOL)draw {
	NSString *text = self.text;
	if (!text.length || text.length > 16384 || width < 1) return 0;
	unichar *units = malloc(text.length * sizeof(unichar));
	if (!units) return 0;
	[text getCharacters:units range:NSMakeRange(0, text.length)];
	exteria_emoji_span spans[256];
	size_t count = exteria_emoji_scan(units, text.length, spans, 256);
	free(units);
	if (!count) return 0;

	NSMutableString *plain = [text mutableCopy];
	NSMutableDictionary *pictures = [NSMutableDictionary dictionary];
	NSUInteger removed = 0;
	for (size_t i = 0; i < count; i++) {
		uint16_t index = exteria_emoji_entries[spans[i].entry].image;
		if (index == EXTERIA_EMOJI_NO_IMAGE) continue;
		NSUInteger position = spans[i].start - removed;
		[plain replaceCharactersInRange:NSMakeRange(position, spans[i].length) withString:@"\u2003"];
		[pictures setObject:@(index) forKey:@(position)];
		removed += spans[i].length - 1;
	}
	if (!pictures.count) return 0;
	CTFontRef font = CTFontCreateWithName((__bridge CFStringRef)self.font.fontName, self.font.pointSize, NULL);
	NSDictionary *attrs = @{(__bridge NSString *)kCTFontAttributeName: (__bridge id)font,
		(__bridge NSString *)kCTForegroundColorAttributeName: (__bridge id)self.textColor.CGColor};
	NSAttributedString *string = [[NSAttributedString alloc] initWithString:plain attributes:attrs];
	CTTypesetterRef setter = CTTypesetterCreateWithAttributedString((__bridge CFAttributedStringRef)string);
	CFRelease(font);
	CGFloat y = 0, step = ceil(self.font.lineHeight + 1);
	CFIndex start = 0;
	for (NSInteger line = 0; start < (CFIndex)plain.length && (!self.numberOfLines || line < self.numberOfLines); line++) {
		CFIndex n = CTTypesetterSuggestLineBreak(setter, start, width);
		if (n < 1) break;
		if (draw) {
			CTLineRef row = CTTypesetterCreateLine(setter, CFRangeMake(start, n));
			CGContextRef context = UIGraphicsGetCurrentContext();
			CGContextSaveGState(context);
			CGContextTranslateCTM(context, 0, y + self.font.ascender);
			CGContextScaleCTM(context, 1, -1);
			CGContextSetTextMatrix(context, CGAffineTransformIdentity);
			CGContextSetTextPosition(context, 0, 0);
			CTLineDraw(row, context);
			CGContextRestoreGState(context);
			for (NSNumber *key in pictures) {
				CFIndex index = key.integerValue;
				if (index < start || index >= start + n) continue;
				CGFloat x = CTLineGetOffsetForStringIndex(row, index, NULL);
				UIImage *emoji = IKEmojiImage([[pictures objectForKey:key] unsignedShortValue]);
				[emoji drawInRect:CGRectMake(x, y, self.font.pointSize, self.font.pointSize)];
			}
			CFRelease(row);
		}
		y += step;
		start += n;
	}
	CFRelease(setter);
	return y;
}

- (CGSize)sizeThatFits:(CGSize)size {
	CGFloat height = [self emojiHeight:size.width drawing:NO];
	return height ? CGSizeMake(size.width, height) : [super sizeThatFits:size];
}

- (void)drawTextInRect:(CGRect)rect {
	if (![self emojiHeight:self.bounds.size.width drawing:YES]) [super drawTextInRect:rect];
}
@end
