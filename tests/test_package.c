#define _DEFAULT_SOURCE
#include "Core/ik_package.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

// creates or removes the file with its parent directories under root
static void toggle(const char *root, const char *relative, bool present) {
	char path[1024];
	assert((size_t)snprintf(path, sizeof(path), "%s%s", root, relative) < sizeof(path));
	for (char *slash = path + strlen(root) + 1; (slash = strchr(slash, '/')); slash++) {
		*slash = 0;
		if (present) mkdir(path, 0700);
		*slash = '/';
	}
	if (present) {
		FILE *file = fopen(path, "w");
		assert(file && !fclose(file));
		return;
	}
	assert(!unlink(path));
	for (char *slash; (slash = strrchr(path, '/')) > path + strlen(root);) {
		*slash = 0;
		if (rmdir(path)) break;
	}
}

static void put(const char *root, const char *relative, const char *text) {
	char path[1024];
	toggle(root, relative, true);
	assert((size_t)snprintf(path, sizeof(path), "%s%s", root, relative) < sizeof(path));
	FILE *file = fopen(path, "w");
	assert(file && fputs(text, file) >= 0 && !fclose(file));
}

static void test_appsync(void) {
	char root[] = "/tmp/ik-appsync-XXXXXX";
	assert(mkdtemp(root));
	assert(!ik_appsync_installed(root));
	assert(!ik_appsync_installed(NULL));

	// any name in any tweak directory, as long as the filter reaches installd
	const char *directories[] = {
		"/Library/MobileSubstrate/DynamicLibraries",
		"/var/jb/Library/MobileSubstrate/DynamicLibraries",
		"/var/jb/usr/lib/TweakInject",
	};
	for (size_t i = 0; i < sizeof(directories) / sizeof(directories[0]); i++) {
		char plist[256], dylib[256];
		snprintf(plist, sizeof(plist), "%s/zhcn-sign.plist", directories[i]);
		snprintf(dylib, sizeof(dylib), "%s/zhcn-sign.dylib", directories[i]);
		put(root, plist, "{ Filter = { Executables = ( installd ); }; }");
		// a filter without its library loads nothing
		assert(!ik_appsync_installed(root));
		put(root, dylib, "");
		assert(ik_appsync_installed(root));
		put(root, plist, "{ Filter = { Bundles = ( \"com.apple.springboard\" ); }; }");
		assert(!ik_appsync_installed(root));
		toggle(root, plist, false);
		toggle(root, dylib, false);
	}

	struct { const char *status; bool found; } cases[] = {
		{"Package: com.linusyang.appsync\nStatus: install ok installed\n", true},
		{"Package: a.b\nStatus: install ok installed\nName: AppSync New\n\nPackage: c.d\nStatus: install ok installed\n", true},
		{"Package: cn.fork\nProvides: appsync\nStatus: install ok installed\n\n", true},
		{"Package: appsync50plus.178\nStatus: deinstall ok config-files\n\n", false},
		{"Package: ai.akemi.appinst\nDepends: ai.akemi.appsyncunified\nStatus: install ok installed\n", false},
		{"Package: a.b\nStatus: install ok installed\nDescription: needs AppSync\n\n", false},
		{"Package: x.appsync\nStatus: purge ok not-installed\n\nPackage: y\nStatus: install ok installed\n", false},
	};
	for (size_t i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
		put(root, "/var/lib/dpkg/status", cases[i].status);
		assert(ik_appsync_installed(root) == cases[i].found);
		toggle(root, "/var/lib/dpkg/status", false);
	}
	assert(!rmdir(root));
}

static void test_directory(void) {
	const char *dir = "/private/var/mobile/Media/Downloads/iKlassikaExtra";
	assert(ik_package_in_directory("/private/var/mobile/Media/Downloads/iKlassikaExtra/a.deb", dir));
	const char *refused[] = {
		"/private/var/mobile/Media/Downloads/iKlassikaExtra/.deb",
		"/private/var/mobile/Media/Downloads/iKlassikaExtra/a.ipa",
		"/private/var/mobile/Media/Downloads/iKlassikaExtra/sub/a.deb",
		"/private/var/mobile/Media/Downloads/iKlassikaExtraX/a.deb",
		"/tmp/a.deb",
		"",
	};
	for (size_t i = 0; i < sizeof(refused) / sizeof(refused[0]); i++)
		assert(!ik_package_in_directory(refused[i], dir));
	assert(!ik_package_in_directory(NULL, dir));
	assert(!ik_package_in_directory("/a.deb", ""));
}

int main(void) {
	unsigned char header[72];
	memset(header, ' ', sizeof(header));
	memcpy(header, "!<arch>\ndebian-binary/", 22);
	memcpy(header + 56, "4         `\n2.0\n", 16);
	assert(ik_package_header(header, sizeof(header), true));
	for (size_t i = 0; i < sizeof(header); i++)
		assert(!ik_package_header(header, i, true));
	header[68] = '1';
	assert(!ik_package_header(header, sizeof(header), true));
	assert(!ik_package_header(header, sizeof(header), false));
	memcpy(header, "PK\003\004", 4);
	assert(ik_package_header(header, 4, false));
	assert(!ik_package_header(header, 3, false));
	assert(!ik_package_header(NULL, 4, false));
	test_appsync();
	test_directory();
	return 0;
}
