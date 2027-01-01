#import "IKMaterialTheme.h"

#import "Backend/IKMaterialPalette.h"
#import "Core/IKAccent.h"

NSString *const IKMaterialRolePrimary = @"Primary";
NSString *const IKMaterialRoleOnPrimary = @"On Primary";
NSString *const IKMaterialRolePrimaryContainer = @"Primary Container";
NSString *const IKMaterialRoleOnPrimaryContainer = @"On Primary Container";
NSString *const IKMaterialRoleSecondary = @"Secondary";
NSString *const IKMaterialRoleOnSecondary = @"On Secondary";
NSString *const IKMaterialRoleSecondaryContainer = @"Secondary Container";
NSString *const IKMaterialRoleOnSecondaryContainer = @"On Secondary Container";
NSString *const IKMaterialRoleTertiary = @"Tertiary";
NSString *const IKMaterialRoleOnTertiary = @"On Tertiary";
NSString *const IKMaterialRoleTertiaryContainer = @"Tertiary Container";
NSString *const IKMaterialRoleOnTertiaryContainer = @"On Tertiary Container";
NSString *const IKMaterialRoleError = @"Error";
NSString *const IKMaterialRoleOnError = @"On Error";
NSString *const IKMaterialRoleErrorContainer = @"Error Container";
NSString *const IKMaterialRoleOnErrorContainer = @"On Error Container";
NSString *const IKMaterialRoleBackground = @"Background";
NSString *const IKMaterialRoleOnBackground = @"On Background";
NSString *const IKMaterialRoleSurface = @"Surface";
NSString *const IKMaterialRoleOnSurface = @"On Surface";
NSString *const IKMaterialRoleSurfaceVariant = @"Surface Variant";
NSString *const IKMaterialRoleOnSurfaceVariant = @"On Surface Variant";
NSString *const IKMaterialRoleInverseSurface = @"Inverse Surface";
NSString *const IKMaterialRoleInverseOnSurface = @"Inverse On Surface";
NSString *const IKMaterialRoleOutline = @"Outline";
NSString *const IKMaterialRoleOutlineVariant = @"Outline Variant";
NSString *const IKMaterialRoleShadow = @"Shadow";
NSString *const IKMaterialRoleScrim = @"Scrim";
NSString *const IKMaterialRoleSurfaceTint = @"Surface Tint";

@interface IKMaterialTheme ()

@property (nonatomic, strong) NSDictionary *lightPalette;
@property (nonatomic, strong) NSDictionary *darkPalette;

@end

@implementation IKMaterialTheme

+ (IKMaterialTheme *)sharedTheme {
	static IKMaterialTheme *theme = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		theme = [[IKMaterialTheme alloc] init];
	});

	return theme;
}

+ (NSArray *)orderedRoleNames {
	return [NSArray arrayWithObjects:
			IKMaterialRolePrimary, IKMaterialRoleOnPrimary,
			IKMaterialRolePrimaryContainer, IKMaterialRoleOnPrimaryContainer,
			IKMaterialRoleSecondary, IKMaterialRoleOnSecondary,
			IKMaterialRoleSecondaryContainer, IKMaterialRoleOnSecondaryContainer,
			IKMaterialRoleTertiary, IKMaterialRoleOnTertiary,
			IKMaterialRoleTertiaryContainer, IKMaterialRoleOnTertiaryContainer,
			IKMaterialRoleError, IKMaterialRoleOnError,
			IKMaterialRoleErrorContainer, IKMaterialRoleOnErrorContainer,
			IKMaterialRoleBackground, IKMaterialRoleOnBackground,
			IKMaterialRoleSurface, IKMaterialRoleOnSurface,
			IKMaterialRoleSurfaceVariant, IKMaterialRoleOnSurfaceVariant,
			IKMaterialRoleInverseSurface, IKMaterialRoleInverseOnSurface,
			IKMaterialRoleOutline, IKMaterialRoleOutlineVariant,
			IKMaterialRoleShadow, IKMaterialRoleScrim, IKMaterialRoleSurfaceTint,
			nil];
}

- (id)init {
	self = [super init];
	if (self) {
		[[NSNotificationCenter defaultCenter] addObserver:self
												 selector:@selector(accentDidChange:)
													 name:IKAccentDidChangeNotification
												   object:nil];
		[self rebuildPalettes];
	}

	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)accentDidChange:(NSNotification *)notification {
	[self rebuildPalettes];
}

- (NSDictionary *)dictionaryFromRoles:(NSArray *)roles {
	NSMutableDictionary *result = [NSMutableDictionary dictionaryWithCapacity:roles.count];
	for (NSDictionary *role in roles) {
		UIColor *color = [role objectForKey:@"color"];
		NSString *name = [role objectForKey:@"name"];
		if (color != nil && name != nil) {
			[result setObject:color forKey:name];
		}
	}

	return result;
}

- (void)rebuildPalettes {
	float red = 0.0f, green = 0.0f, blue = 0.0f;
	[IKAccent getRed:&red green:&green blue:&blue];
	UIColor *accent = [UIColor colorWithRed:red green:green blue:blue alpha:1.0f];

	self.lightPalette = [self dictionaryFromRoles:
						 [IKMaterialPalette lightRolesForAccentColor:accent]];
	self.darkPalette = [self dictionaryFromRoles:
						[IKMaterialPalette darkRolesForAccentColor:accent]];
}

- (NSDictionary *)paletteForDark:(BOOL)dark {
	return dark ? self.darkPalette : self.lightPalette;
}

- (UIColor *)colorForRole:(NSString *)role dark:(BOOL)dark {
	return [[self paletteForDark:dark] objectForKey:role];
}

@end
