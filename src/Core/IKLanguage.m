#import "IKLanguage.h"
#import "IKDesign.h"

static NSString *const IKLanguageKey = @"IKLanguage";

BOOL IKUsesEnglish(void) {
	return [[[NSUserDefaults standardUserDefaults] stringForKey:IKLanguageKey] isEqualToString:@"en"];
}

BOOL IKSetEnglish(BOOL english) {
	if (english == IKUsesEnglish()) return YES;
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults setObject:english ? @"en" : @"ru" forKey:IKLanguageKey];
	if (![defaults synchronize]) {
		[defaults setObject:english ? @"ru" : @"en" forKey:IKLanguageKey];
		return NO;
	}
	[[NSNotificationCenter defaultCenter] postNotificationName:IKThemeDidChangeNotification object:nil];
	return YES;
}

NSString *IKText(NSString *russian) {
	if (!IKUsesEnglish()) return russian;
	static NSDictionary *strings;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		NSString *file = [[NSBundle mainBundle] pathForResource:@"English" ofType:@"plist"];
		if (file) strings = [NSDictionary dictionaryWithContentsOfFile:file];
		if (!strings) NSLog(@"[IKClient] English.plist is missing or invalid");
	});
	return [strings objectForKey:russian] ?: russian;
}

NSString *IKLoadFailureMessage(BOOL tapToRetry) {
	NSString *message = IKText(@"У нас тут неполадки.\nПроверьте интернет. Если с подключением всё в порядке, возможно, сайт временно недоступен.");
	return tapToRetry ? [message stringByAppendingFormat:@"\n\n%@", IKText(@"Нажмите, чтобы повторить.")] : message;
}
