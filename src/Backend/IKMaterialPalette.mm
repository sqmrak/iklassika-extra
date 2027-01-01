#import "IKMaterialPalette.h"

#include "cpp/cam/hct.h"
#include "cpp/dynamiccolor/material_dynamic_colors.h"
#include "cpp/scheme/scheme_tonal_spot.h"
#include "cpp/utils/utils.h"

using namespace material_color_utilities;

static UIColor *IKMaterialColorFromArgb(Argb argb) {
	return [UIColor colorWithRed:RedFromInt(argb) / 255.0f
						   green:GreenFromInt(argb) / 255.0f
							blue:BlueFromInt(argb) / 255.0f
						   alpha:1.0f];
}

#define IK_MATERIAL_ROLE(NAME, EXPRESSION) do { \
	Argb argb = (EXPRESSION).GetArgb(scheme); \
	[roles addObject:[NSDictionary dictionaryWithObjectsAndKeys: \
		NAME, @"name", IKMaterialColorFromArgb(argb), @"color", nil]]; \
} while (0)

@implementation IKMaterialPalette

+ (NSArray *)rolesForAccentColor:(UIColor *)accent dark:(BOOL)dark {
	CGFloat red = 0.0f, green = 0.0f, blue = 0.0f, alpha = 0.0f;
	[accent getRed:&red green:&green blue:&blue alpha:&alpha];
	Argb sourceArgb = ArgbFromRgb((int)(red * 255.0f),
								  (int)(green * 255.0f),
								  (int)(blue * 255.0f));
	Hct source(sourceArgb);
	SchemeTonalSpot scheme(source, dark, 0.0);

	NSMutableArray *roles = [NSMutableArray array];
	IK_MATERIAL_ROLE(@"Primary", MaterialDynamicColors::Primary());
	IK_MATERIAL_ROLE(@"On Primary", MaterialDynamicColors::OnPrimary());
	IK_MATERIAL_ROLE(@"Primary Container", MaterialDynamicColors::PrimaryContainer());
	IK_MATERIAL_ROLE(@"On Primary Container", MaterialDynamicColors::OnPrimaryContainer());
	IK_MATERIAL_ROLE(@"Secondary", MaterialDynamicColors::Secondary());
	IK_MATERIAL_ROLE(@"On Secondary", MaterialDynamicColors::OnSecondary());
	IK_MATERIAL_ROLE(@"Secondary Container", MaterialDynamicColors::SecondaryContainer());
	IK_MATERIAL_ROLE(@"On Secondary Container", MaterialDynamicColors::OnSecondaryContainer());
	IK_MATERIAL_ROLE(@"Tertiary", MaterialDynamicColors::Tertiary());
	IK_MATERIAL_ROLE(@"On Tertiary", MaterialDynamicColors::OnTertiary());
	IK_MATERIAL_ROLE(@"Tertiary Container", MaterialDynamicColors::TertiaryContainer());
	IK_MATERIAL_ROLE(@"On Tertiary Container", MaterialDynamicColors::OnTertiaryContainer());
	IK_MATERIAL_ROLE(@"Error", MaterialDynamicColors::Error());
	IK_MATERIAL_ROLE(@"On Error", MaterialDynamicColors::OnError());
	IK_MATERIAL_ROLE(@"Error Container", MaterialDynamicColors::ErrorContainer());
	IK_MATERIAL_ROLE(@"On Error Container", MaterialDynamicColors::OnErrorContainer());
	IK_MATERIAL_ROLE(@"Background", MaterialDynamicColors::Background());
	IK_MATERIAL_ROLE(@"On Background", MaterialDynamicColors::OnBackground());
	IK_MATERIAL_ROLE(@"Surface Container", MaterialDynamicColors::SurfaceContainer());
	IK_MATERIAL_ROLE(@"Surface", MaterialDynamicColors::Surface());
	IK_MATERIAL_ROLE(@"On Surface", MaterialDynamicColors::OnSurface());
	IK_MATERIAL_ROLE(@"Surface Variant", MaterialDynamicColors::SurfaceVariant());
	IK_MATERIAL_ROLE(@"On Surface Variant", MaterialDynamicColors::OnSurfaceVariant());
	IK_MATERIAL_ROLE(@"Inverse Surface", MaterialDynamicColors::InverseSurface());
	IK_MATERIAL_ROLE(@"Inverse On Surface", MaterialDynamicColors::InverseOnSurface());
	IK_MATERIAL_ROLE(@"Outline", MaterialDynamicColors::Outline());
	IK_MATERIAL_ROLE(@"Outline Variant", MaterialDynamicColors::OutlineVariant());
	IK_MATERIAL_ROLE(@"Shadow", MaterialDynamicColors::Shadow());
	IK_MATERIAL_ROLE(@"Scrim", MaterialDynamicColors::Scrim());
	IK_MATERIAL_ROLE(@"Surface Tint", MaterialDynamicColors::SurfaceTint());

	return roles;
}

+ (NSArray *)lightRolesForAccentColor:(UIColor *)accent {
	return [self rolesForAccentColor:accent dark:NO];
}

+ (NSArray *)darkRolesForAccentColor:(UIColor *)accent {
	return [self rolesForAccentColor:accent dark:YES];
}

@end
