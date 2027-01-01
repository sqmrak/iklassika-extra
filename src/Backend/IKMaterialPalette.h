#import <UIKit/UIKit.h>

@interface IKMaterialPalette : NSObject

/* each entry holds a name and a UIColor in material role order */
+ (NSArray *)lightRolesForAccentColor:(UIColor *)accent;
+ (NSArray *)darkRolesForAccentColor:(UIColor *)accent;

@end
