#import <Foundation/Foundation.h>

typedef enum {
	IKDesignStyleClassic = 0,
	IKDesignStyleModern,
	IKDesignStyleExpressive
} IKDesignStyle;

typedef enum {
	IKThemeModeLight = 0,
	IKThemeModeDark,
	IKThemeModeBlack
} IKThemeMode;

/* posted on the main thread with a nil object */
extern NSString *const IKDesignDidChangeNotification;

/* posted on the main thread with a nil object */
extern NSString *const IKThemeDidChangeNotification;

@interface IKDesign : NSObject

+ (IKDesignStyle)style;
/* only ios 5 to 7 offer the classic style */
+ (IKDesignStyle)firstStyle;
+ (BOOL)isModern;
+ (BOOL)isExpressive;
+ (NSArray *)titles;

+ (void)setStyle:(IKDesignStyle)style;

/* classic keeps its own light or dark choice */
+ (IKThemeMode)themeMode;
+ (BOOL)isDark;

+ (void)setThemeMode:(IKThemeMode)mode;

@end
