#pragma once
#include <stddef.h>
#include <stdbool.h>

bool ik_package_header(const unsigned char *bytes, size_t count, bool deb);

/* root is empty on the device, tests pass a temporary directory */
bool ik_appsync_installed(const char *root);

/* both paths are already resolved, only a .deb directly inside the directory passes */
bool ik_package_in_directory(const char *path, const char *directory);
