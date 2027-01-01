#import "IKIPAPreflight.h"
#import "Core/IKLanguage.h"
#import "Core/ik_ipa.h"

#import "Core/IKEnvironment.h"
#include <sys/sysctl.h>
#include <stdio.h>

static NSString *IKVersion(id value) {
	if (![value isKindOfClass:[NSString class]] || ![value length] || [value length] > 32) return nil;
	for (NSString *part in [value componentsSeparatedByString:@"."]) {
		if (!part.length || [part rangeOfCharacterFromSet:
			[[NSCharacterSet characterSetWithCharactersInString:@"0123456789"] invertedSet]].location != NSNotFound) return nil;
	}
	while ([value hasSuffix:@".0"]) value = [value substringToIndex:[value length] - 2];
	return value;
}

static NSString *IKCompatibility(NSDictionary *info, NSString *path) {
	NSString *current = [IKEnvironment iOSVersion];
	NSString *os = IKVersion(current);
	NSString *minimum = IKVersion([info objectForKey:@"MinimumOSVersion"]);
	NSString *maximum = IKVersion([info objectForKey:@"MaximumOSVersion"]);
	if (os && minimum && [os compare:minimum options:NSNumericSearch] == NSOrderedAscending) {
		return [NSString stringWithFormat:IKText(@"Нужна iOS %@ или новее. На устройстве iOS %@. Выберите более раннюю версию приложения."),
			[info objectForKey:@"MinimumOSVersion"], current];
	}
	if (os && maximum && [os compare:maximum options:NSNumericSearch] == NSOrderedDescending) {
		return [NSString stringWithFormat:IKText(@"Эта версия поддерживает iOS до %@ включительно. На устройстве iOS %@. Выберите более новую версию приложения."),
			[info objectForKey:@"MaximumOSVersion"], current];
	}
	NSString *executable = [info objectForKey:@"CFBundleExecutable"];
	if (![executable isKindOfClass:[NSString class]]) return nil;
	unsigned mask = ik_ipa_architectures(path.fileSystemRepresentation, executable.UTF8String);
	if (!mask) return nil;
	if (!(mask & (IK_IPA_ARM | IK_IPA_ARM64))) return IKText(@"Этот файл собран для другого процессора. Нужна сборка для iPhone или iPad.");
	if (!(mask & IK_IPA_ARM64) && current.integerValue >= 11)
		return IKText(@"Приложение 32-битное. Начиная с iOS 11 нужна 64-битная версия.");
	if (!(mask & IK_IPA_ARM) && sizeof(void *) == 4) {
		int supports64 = 0;
		size_t size = sizeof(supports64);
		if (current.integerValue < 7 ||
			(sysctlbyname("hw.optional.arm64", &supports64, &size, NULL, 0) == 0 && !supports64))
			return IKText(@"Приложение доступно только для arm64. На этом устройстве нужна версия для armv7.");
	}
	return nil;
}

static NSString *IKInstalledVersion(NSString *identifier, NSDictionary *info) {
	NSString *build = [info objectForKey:@"CFBundleVersion"];
	if (![build isKindOfClass:[NSString class]] || !build.length) return nil;
	/* older ios versions list user apps separately */
	NSString *cache = @"/var/mobile/Library/Caches/com.apple.mobile.installation.plist";
	NSFileManager *manager = [NSFileManager defaultManager];
	NSDictionary *attrs = [manager attributesOfItemAtPath:cache error:NULL];
	if (!attrs || attrs.fileSize > 8 * 1024 * 1024) return nil;
	NSDictionary *users = [[NSDictionary dictionaryWithContentsOfFile:cache] objectForKey:@"User"];
	if (![users isKindOfClass:[NSDictionary class]]) return nil;
	NSDictionary *installed = [users objectForKey:identifier];
	if (![installed isKindOfClass:[NSDictionary class]]) return nil;
	if ([build isEqual:[installed objectForKey:@"CFBundleVersion"]])
		return IKText(@"Эта версия приложения уже установлена.");
	return nil;
}

NSString *IKIPAConflict(NSString *path) {
	size_t length = 0;
	unsigned char *bytes = ik_ipa_info(path.fileSystemRepresentation, &length);
	if (!bytes) return nil;
	NSData *data = [NSData dataWithBytesNoCopy:bytes length:length freeWhenDone:YES];
	id info = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable
		format:NULL error:NULL];
	if (![info isKindOfClass:[NSDictionary class]]) return nil;
	NSString *identifier = [info objectForKey:@"CFBundleIdentifier"];
	if (![identifier isKindOfClass:[NSString class]] || !identifier.length) return nil;

	NSFileManager *manager = [NSFileManager defaultManager];
	for (NSString *root in @[@"/Applications", @"/var/jb/Applications"]) {
		for (NSString *name in [manager contentsOfDirectoryAtPath:root error:NULL]) {
			if (![name.pathExtension isEqualToString:@"app"]) continue;
			NSString *bundle = [root stringByAppendingPathComponent:name];
			NSDictionary *installed = [NSDictionary dictionaryWithContentsOfFile:
				[bundle stringByAppendingPathComponent:@"Info.plist"]];
			if (![identifier isEqual:[installed objectForKey:@"CFBundleIdentifier"]]) continue;
			return [NSString stringWithFormat:IKText(@"«%@» уже установлено как системное приложение. Для обновления используйте менеджер пакетов. Установленная копия не изменена."), name.stringByDeletingPathExtension];
		}
	}
	return IKInstalledVersion(identifier, info) ?: IKCompatibility(info, path);
}

NSString *IKIPAInstallFailure(NSString *path) {
	NSString *log = @"/var/mobile/Library/Logs/MobileInstallation/mobile_installation.log.0";
	FILE *file = fopen(log.fileSystemRepresentation, "rb");
	if (!file) return nil;
	unsigned char bytes[32768];
	long size = fseek(file, 0, SEEK_END) == 0 ? ftell(file) : -1;
	size_t count = 0;
	if (size > 0 && fseek(file, MAX(0L, size - (long)sizeof(bytes)), SEEK_SET) == 0)
		count = fread(bytes, 1, sizeof(bytes), file);
	fclose(file);
	if (!count) return nil;
	NSString *text = [[NSString alloc] initWithBytes:bytes length:count encoding:NSISOLatin1StringEncoding];
	NSRange request = [text rangeOfString:path.lastPathComponent options:NSBackwardsSearch];
	if (!text || request.location == NSNotFound) return nil;
	NSString *transaction = [text substringFromIndex:NSMaxRange(request)];
	for (NSString *line in [transaction componentsSeparatedByString:@"\n"]) {
		if ([line rangeOfString:@"handle_install: Install of"].location != NSNotFound) break;
		if ([line rangeOfString:@"verify_signer_identity:"].location != NSNotFound ||
			[line rangeOfString:@"MISValidateSignatureAndCopyInfo failed"].location != NSNotFound) {
			return IKText(@"iOS не смогла проверить подпись приложения. Нужен IPA с действительной подписью для этого устройства.");
		}
		if ([line rangeOfString:@"handle_install: API failed"].location != NSNotFound) break;
	}
	return nil;
}
