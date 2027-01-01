#import "Core/IKLanguage.h"
#import "Core/IKURL.h"
#import "Core/ik_package.h"
#import "IKInstallFlow.h"

#import "Backend/IKAPIClient.h"
#import "Backend/IKAppInstaller.h"
#import "Models/IKAppItem.h"
#import "UI/Common/IKActivityHUD.h"
#import "UI/Common/IKDialog.h"
#import "UI/IKScreenFactory.h"

/* more choices need a scrollable picker on ios 6 */
static NSInteger const IKMaxAlertVersions = 5;

static NSArray *IKSortedVersions(NSArray *versions) {
	return [versions sortedArrayUsingComparator:^NSComparisonResult(IKAppItem *left, IKAppItem *right) {
		NSString *a = left.appVersion.length > 0 ? left.appVersion : @"";
		NSString *b = right.appVersion.length > 0 ? right.appVersion : @"";
		return [a compare:b options:NSNumericSearch];
	}];
}

@interface IKInstallFlow ()

@property (nonatomic, weak) UIViewController *presenter;
@property (nonatomic, assign) BOOL isInstalling;
@property (nonatomic, assign) BOOL isCheckingVersions;
@property (nonatomic, strong) UIDocumentInteractionController *document;
@property (nonatomic, strong) IKActivityHUD *installHUD;
@property (nonatomic, strong) IKAppItem *pendingInstallApp;

@end

@implementation IKInstallFlow

- (id)initWithApp:(IKAppItem *)app presenter:(UIViewController *)presenter {
	self = [super init];
	if (self) {
		_app = app;
		_presenter = presenter;
	}

	return self;
}

- (void)begin {
	if (self.isInstalling || self.isCheckingVersions) {
		return;
	}


	NSInteger appID = self.app.identifier;
	self.isCheckingVersions = YES;
	__weak IKInstallFlow *weakSelf = self;
	[[IKAPIClient sharedClient] fetchVersionsForAppWithID:appID
											completion:^(NSArray *versions, NSError *error) {
		IKInstallFlow *strongSelf = weakSelf;
		if (strongSelf == nil) {
			return;
		}
		strongSelf.isCheckingVersions = NO;

		if (error) {
			[IKDialog showTitle:IKText(@"Не удалось получить версии") message:error.localizedDescription
				buttons:strongSelf.app.downloadLink.length ? @[IKText(@"Текущая версия")] : nil
				cancelTitle:IKText(@"Закрыть") handler:^(NSInteger index) {
					if (index == 0) [strongSelf confirmInstallationForApp:strongSelf.app];
				}];
			return;
		}
		NSMutableArray *options = [NSMutableArray array];
		if (strongSelf.app.downloadLink.length > 0) {
			[options addObject:strongSelf.app];
		}
		for (id item in versions) {
			if ([item isKindOfClass:[IKAppItem class]]) {
				[options addObject:item];
			}
		}

		NSArray *sorted = IKSortedVersions(options);
		if (sorted.count < 2) {
			
			IKAppItem *only = sorted.count == 1 ? [sorted objectAtIndex:0] : strongSelf.app;
			[strongSelf confirmInstallationForApp:only];
			return;
		}

		[strongSelf showVersionChooserWithVersions:sorted];
	}];
}

- (void)showVersionChooserWithVersions:(NSArray *)versions {
	if (versions.count > IKMaxAlertVersions) {
		[self presentVersionPickerWithVersions:versions];
		return;
	}

	NSMutableArray *titles = [NSMutableArray array];
	for (IKAppItem *version in versions) {
		[titles addObject:[self versionTitleForItem:version]];
	}

	__weak IKInstallFlow *weakSelf = self;
	[IKDialog showTitle:IKText(@"Выберите версию")
				message:self.app.title
				buttons:titles
			cancelTitle:IKText(@"Отмена")
				handler:^(NSInteger index) {
		if (index >= 0 && (NSUInteger)index < versions.count) {
			[weakSelf confirmInstallationForApp:[versions objectAtIndex:(NSUInteger)index]];
		}
	}];
}

- (void)presentVersionPickerWithVersions:(NSArray *)versions {
	UIViewController *presenter = self.presenter;
	if (presenter == nil) {
		return;
	}

	__weak IKInstallFlow *weakSelf = self;
	UIViewController *picker = [IKScreenFactory versionPickerWithVersions:versions
														   selectedVersion:self.app
																completion:^(IKAppItem *selected) {
		if (selected) [weakSelf confirmInstallationForApp:selected];
	}];

	[presenter presentViewController:picker animated:YES completion:nil];
}

- (NSString *)versionTitleForItem:(IKAppItem *)item {
	NSString *version = item.appVersion.length > 0 ? item.appVersion : @"—";
	NSString *ios = item.iosVersion.length > 0 ? item.iosVersion : @"—";
	return [NSString stringWithFormat:@"%@ (iOS %@)", version, ios];
}

- (void)resolveLinkOfVersion:(IKAppItem *)version {
	if (self.isCheckingVersions) return;
	self.isCheckingVersions = YES;
	__weak IKInstallFlow *weakSelf = self;
	[[IKAPIClient sharedClient] fetchAppDetailWithID:version.identifier completion:^(IKAppItem *app, NSError *error) {
		IKInstallFlow *strongSelf = weakSelf;
		if (!strongSelf) return;
		strongSelf.isCheckingVersions = NO;
		if (!app.downloadLink.length) {
			[IKDialog showTitle:IKText(@"Установка")
						message:error ? error.localizedDescription : IKText(@"Файл этой версии недоступен на сайте iKlassika. Попробуйте другую версию или повторите позже.")
						buttons:nil
					cancelTitle:IKText(@"Закрыть")
						handler:nil];
			return;
		}
		[strongSelf confirmInstallationForApp:app];
	}];
}

- (void)confirmInstallationForApp:(IKAppItem *)app {
	if (app == nil) {
		return;
	}

	// version cards carry no file link, it is on the page of that version
	if (!app.downloadLink.length && app.identifier != self.app.identifier) {
		[self resolveLinkOfVersion:app];
		return;
	}

	self.pendingInstallApp = app;
	if (app.downloadLink.length == 0) {
		[IKDialog showTitle:IKText(@"Установка")
					message:IKText(@"Файл этой версии недоступен на сайте iKlassika. Попробуйте другую версию или повторите позже.")
					buttons:nil
				cancelTitle:IKText(@"Закрыть")
					handler:nil];
		return;
	}

	BOOL deb = [IKAppInstaller isDEBURLString:app.downloadLink];
	// installd rejects fake-signed ipa files without the appsync hook, ask before the download
	if (!deb && !ik_appsync_installed("")) {
		[self askForAppSyncBeforeInstalling:app];
		return;
	}

	[self confirmDownloadOfApp:app];
}

- (void)confirmDownloadOfApp:(IKAppItem *)app {
	BOOL deb = [IKAppInstaller isDEBURLString:app.downloadLink];
	NSString *name = app.title.length > 0 ? app.title : IKText(@"этого приложения");
	NSString *detail = app.appVersion.length > 0
		? [NSString stringWithFormat:IKText(@"%@ (версия %@)"), name, app.appVersion] : name;
	__weak IKInstallFlow *weakSelf = self;
	BOOL manual = deb && ![IKAppInstaller canInstallDEB];
	NSString *prompt = manual ? IKText(@"Скачать DEB «%@»? Для установки понадобится менеджер пакетов.\n%@")
		: IKText(@"Скачать и установить «%@»?\n%@");
	[IKDialog showTitle:manual ? IKText(@"Скачать DEB") : IKText(@"Установка")
				message:[NSString stringWithFormat:prompt, detail, [IKURL URLWithString:app.downloadLink].host ?: @""]
				buttons:@[manual ? IKText(@"Скачать") : IKText(@"Установить")]
			cancelTitle:IKText(@"Отмена")
				handler:^(NSInteger index) {
		if (index == 0) {
			[weakSelf startInstallation];
		}
	}];
}

- (void)askForAppSyncBeforeInstalling:(IKAppItem *)app {
	__weak IKInstallFlow *weakSelf = self;
	[IKDialog showTitle:IKText(@"нужен appsync :3")
				message:IKText(@"поставь любой AppSync из cydia и возвращайся")
				buttons:@[IKText(@"открыть cydia"), IKText(@"уже стоит, ставить")]
			cancelTitle:IKText(@"позже")
				handler:^(NSInteger index) {
		// a fork the check cannot see must not block the install
		if (index == 1) [weakSelf confirmDownloadOfApp:app];
		if (index != 0) return;
		NSURL *url = [NSURL URLWithString:@"cydia://"];
		if (![[UIApplication sharedApplication] openURL:url]) {
			[IKDialog showTitle:IKText(@"cydia не открылась")
						message:IKText(@"поставь любой AppSync из cydia и возвращайся")
						buttons:nil
					cancelTitle:IKText(@"Закрыть")
						handler:nil];
		}
	}];
}

- (void)setBusy:(BOOL)busy {
	if (self.busyHandler != nil) {
		self.busyHandler(busy);
	}
}

- (void)startInstallation {
	IKAppItem *app = self.pendingInstallApp;
	UIViewController *presenter = self.presenter;
	if (app == nil || presenter == nil) {
		return;
	}

	BOOL background = [IKAppInstaller isBackgroundInstallEnabled] && !([IKAppInstaller isDEBURLString:app.downloadLink] && ![IKAppInstaller canInstallDEB]);
	if (!background) {
		self.isInstalling = YES;
		[self setBusy:YES];
		self.installHUD = [IKActivityHUD showInView:presenter.view text:IKText(@"Загрузка…")];
	}

	__weak IKInstallFlow *weakSelf = self;
	[[IKAppInstaller sharedInstaller] installApp:app
										progress:^(NSString *message, CGFloat fraction) {
		IKInstallFlow *strongSelf = weakSelf;
		if (!background) {
			[strongSelf.installHUD setText:message];
			[strongSelf.installHUD setProgress:fraction];
		}
	}
									  completion:^(BOOL success, NSString *message, NSURL *packageURL) {
		IKInstallFlow *strongSelf = weakSelf;
		if (packageURL) {
			[strongSelf.installHUD hide];
			strongSelf.installHUD = nil;
			strongSelf.isInstalling = NO;
			strongSelf.pendingInstallApp = nil;
			[strongSelf setBusy:NO];
			[strongSelf showDownloadedPackage:packageURL];
			return;
		}
		if (!background) {
			[strongSelf finishInstallationWithSuccess:success message:message];
		}
	}];

	if (background) {
		if (self.closeHandler != nil) {
			self.closeHandler();
		}
	}
}

- (void)showDownloadedPackage:(NSURL *)url {
	__weak IKInstallFlow *target = self;
	[IKDialog showTitle:IKText(@"DEB скачан")
		message:IKText(@"Пакет сохранён, но ещё не установлен. Для установки откройте файл в менеджере пакетов.")
		buttons:@[IKText(@"Скопировать путь"), IKText(@"Открыть в…")]
		cancelTitle:IKText(@"Закрыть") handler:^(NSInteger index) {
			if (index == 0) {
				[UIPasteboard generalPasteboard].string = url.path;
			} else if (index == 1) {
				IKInstallFlow *flow = target;
				UIView *view = flow.presenter.view;
				if (!view.window) return;
				flow.document = [UIDocumentInteractionController interactionControllerWithURL:url];
				CGRect anchor = CGRectMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1);
				if (![flow.document presentOpenInMenuFromRect:anchor inView:view animated:YES]) {
					[IKDialog showTitle:IKText(@"DEB скачан")
						message:[NSString stringWithFormat:IKText(@"Откройте файл в менеджере пакетов:\n%@"), url.path]
						buttons:nil cancelTitle:IKText(@"Закрыть") handler:nil];
				}
			}
		}];
}

- (void)finishInstallationWithSuccess:(BOOL)success message:(NSString *)message {
	[self.installHUD hide];
	self.installHUD = nil;
	self.isInstalling = NO;
	self.pendingInstallApp = nil;
	[self setBusy:NO];

	[IKDialog showTitle:(success ? IKText(@"Установлено") : IKText(@"Ошибка установки"))
				message:message.length > 0 ? message : IKText(@"Готово.")
				buttons:nil
			cancelTitle:IKText(@"Закрыть")
				handler:nil];
}

@end
