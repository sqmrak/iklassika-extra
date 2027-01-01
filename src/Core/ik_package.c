// strcasestr is an extension on both the device and the test host
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include "ik_package.h"
#include <dirent.h>
#include <stdio.h>
#include <string.h>
#include <strings.h>
#include <unistd.h>

bool ik_package_header(const unsigned char *bytes, size_t count, bool deb) {
	if (!bytes) return false;
	if (!deb) return count >= 4 && !memcmp(bytes, "PK\003\004", 4);
	return count >= 72 && !memcmp(bytes, "!<arch>\ndebian-binary", 21)
		&& (bytes[21] == ' ' || bytes[21] == '/')
		&& !memcmp(bytes + 56, "4         `\n2.0\n", 16);
}

// any tweak injected into installd counts, forks and rebrands pick their own file names
static bool installd_tweak(const char *directory) {
	DIR *dir = opendir(directory);
	if (!dir) return false;
	bool found = false;
	struct dirent *entry;
	while (!found && (entry = readdir(dir))) {
		size_t length = strlen(entry->d_name);
		if (length <= 6 || strcmp(entry->d_name + length - 6, ".plist")) continue;
		char path[1024];
		int size = snprintf(path, sizeof(path), "%s/%s", directory, entry->d_name);
		if (size <= 0 || (size_t)size >= sizeof(path)) continue;
		// a filter is tiny, and xml, openstep and binary plists all keep the name as plain bytes
		char filter[4096];
		FILE *file = fopen(path, "rb");
		if (!file) continue;
		size_t count = fread(filter, 1, sizeof(filter), file);
		fclose(file);
		bool installd = false;
		for (size_t i = 0; !installd && i + 8 <= count; i++)
			installd = !memcmp(filter + i, "installd", 8);
		// ".plist" is one byte longer than ".dylib", so the new suffix always fits
		memcpy(path + size - 6, ".dylib", 7);
		found = installd && !access(path, R_OK);
	}
	closedir(dir);
	return found;
}

static bool names_appsync(const char *value) {
	return strcasestr(value, "appsync") || strcasestr(value, "ppsync");
}

// old forks patch installd on disk and leave only a package record
static bool appsync_package(const char *status) {
	FILE *file = fopen(status, "r");
	if (!file) return false;
	char line[512];
	bool named = false, installed = false, found = false, start = true;
	while (!found && fgets(line, sizeof(line), file)) {
		bool whole = start;
		start = strchr(line, '\n') != NULL;
		// the rest of a long description line is not a field
		if (!whole) continue;
		if (line[0] == '\n') {
			found = named && installed;
			named = installed = false;
		} else if (!strncmp(line, "Package:", 8) || !strncmp(line, "Name:", 5) || !strncmp(line, "Provides:", 9)) {
			named = named || names_appsync(line);
		} else if (!strncmp(line, "Status:", 7)) {
			installed = strstr(line, " installed") != NULL;
		}
	}
	fclose(file);
	return found || (named && installed);
}

bool ik_appsync_installed(const char *root) {
	static const char *const tweaks[] = {
		"/Library/MobileSubstrate/DynamicLibraries",
		"/var/jb/Library/MobileSubstrate/DynamicLibraries",
		"/var/jb/usr/lib/TweakInject",
	};
	static const char *const statuses[] = {"/var/lib/dpkg/status", "/var/jb/var/lib/dpkg/status"};
	if (!root) return false;
	char path[1024];
	for (size_t i = 0; i < sizeof(tweaks) / sizeof(tweaks[0]); i++) {
		int length = snprintf(path, sizeof(path), "%s%s", root, tweaks[i]);
		if (length > 0 && (size_t)length < sizeof(path) && installd_tweak(path)) return true;
	}
	for (size_t i = 0; i < sizeof(statuses) / sizeof(statuses[0]); i++) {
		int length = snprintf(path, sizeof(path), "%s%s", root, statuses[i]);
		if (length > 0 && (size_t)length < sizeof(path) && appsync_package(path)) return true;
	}
	return false;
}

bool ik_package_in_directory(const char *path, const char *directory) {
	if (!path || !directory || !*directory) return false;
	size_t prefix = strlen(directory);
	if (strncmp(path, directory, prefix) || path[prefix] != '/') return false;
	const char *name = path + prefix + 1;
	size_t length = strlen(name);
	return length > 4 && !strchr(name, '/') && !strcmp(name + length - 4, ".deb");
}
