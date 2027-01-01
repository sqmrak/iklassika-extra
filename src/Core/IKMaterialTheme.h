#import <UIKit/UIKit.h>

extern NSString *const IKMaterialRolePrimary;
extern NSString *const IKMaterialRoleOnPrimary;
extern NSString *const IKMaterialRolePrimaryContainer;
extern NSString *const IKMaterialRoleOnPrimaryContainer;
extern NSString *const IKMaterialRoleSecondary;
extern NSString *const IKMaterialRoleOnSecondary;
extern NSString *const IKMaterialRoleSecondaryContainer;
extern NSString *const IKMaterialRoleOnSecondaryContainer;
extern NSString *const IKMaterialRoleTertiary;
extern NSString *const IKMaterialRoleOnTertiary;
extern NSString *const IKMaterialRoleTertiaryContainer;
extern NSString *const IKMaterialRoleOnTertiaryContainer;
extern NSString *const IKMaterialRoleError;
extern NSString *const IKMaterialRoleOnError;
extern NSString *const IKMaterialRoleErrorContainer;
extern NSString *const IKMaterialRoleOnErrorContainer;
extern NSString *const IKMaterialRoleBackground;
extern NSString *const IKMaterialRoleOnBackground;
extern NSString *const IKMaterialRoleSurface;
extern NSString *const IKMaterialRoleOnSurface;
extern NSString *const IKMaterialRoleSurfaceVariant;
extern NSString *const IKMaterialRoleOnSurfaceVariant;
extern NSString *const IKMaterialRoleInverseSurface;
extern NSString *const IKMaterialRoleInverseOnSurface;
extern NSString *const IKMaterialRoleOutline;
extern NSString *const IKMaterialRoleOutlineVariant;
extern NSString *const IKMaterialRoleShadow;
extern NSString *const IKMaterialRoleScrim;
extern NSString *const IKMaterialRoleSurfaceTint;

/* both palettes share role names and rebuild when the accent changes */
@interface IKMaterialTheme : NSObject

+ (IKMaterialTheme *)sharedTheme;

+ (NSArray *)orderedRoleNames;

- (NSDictionary *)paletteForDark:(BOOL)dark;
- (UIColor *)colorForRole:(NSString *)role dark:(BOOL)dark;

@end
