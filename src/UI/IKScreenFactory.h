#import <UIKit/UIKit.h>

@class IKAppItem;

@interface IKScreenFactory : NSObject

+ (UIViewController *)rootViewController;

+ (void)presentSettingsFromViewController:(UIViewController *)viewController animated:(BOOL)animated;

/* rebuilding the window after an accent change must reopen the editor */
+ (void)presentSettingsFromViewController:(UIViewController *)viewController
								 animated:(BOOL)animated
							showingAccent:(BOOL)showingAccent;

+ (UIViewController *)versionPickerWithVersions:(NSArray *)versions
								 selectedVersion:(IKAppItem *)selectedVersion
									  completion:(void (^)(IKAppItem *selected))completion;

@end
