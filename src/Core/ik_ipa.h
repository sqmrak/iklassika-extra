#pragma once
#include <stddef.h>

/* the caller owns the bytes of Payload/<name>.app/Info.plist, NULL if unavailable */
unsigned char *ik_ipa_info(const char *path, size_t *length);

enum { IK_IPA_ARM = 1, IK_IPA_ARM64 = 2, IK_IPA_OTHER = 4 };
/* zero means the executable format is unknown */
unsigned ik_ipa_architectures(const char *path, const char *executable);
