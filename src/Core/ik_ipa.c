#include "ik_ipa.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>

enum { max_plist = 256 * 1024, max_tail = 65535 + 22 };

static unsigned u16(const unsigned char *p) {
	return p[0] | ((unsigned)p[1] << 8);
}

static uint32_t u32(const unsigned char *p) {
	return u16(p) | ((uint32_t)u16(p + 2) << 16);
}

static int read_at(FILE *file, long size, uint64_t offset, void *bytes, size_t count) {
	return offset <= (uint64_t)size && count <= (uint64_t)size - offset &&
		fseek(file, (long)offset, SEEK_SET) == 0 && fread(bytes, 1, count, file) == count;
}

/* read only the requested member and never use archive names as filesystem paths */
static unsigned char *manifest(FILE *file, long size, const unsigned char *entry, size_t *length) {
	unsigned char local[30];
	uint64_t offset = u32(entry + 42);
	unsigned method = u16(entry + 10);
	unsigned packed = u32(entry + 20);
	unsigned plain = u32(entry + 24);
	if (!packed || !plain || packed > max_plist || plain > max_plist || (u16(entry + 8) & 1)) return NULL;
	if (method != 0 && method != 8) return NULL;
	if (!read_at(file, size, offset, local, sizeof(local)) || u32(local) != 0x04034b50 ||
		u16(local + 8) != method || u16(local + 26) != u16(entry + 28)) return NULL;
	offset += sizeof(local) + u16(local + 26) + u16(local + 28);
	unsigned char *input = malloc(packed);
	unsigned char *output = malloc(plain);
	int ok = 0;
	if (input && output && read_at(file, size, offset, input, packed)) {
		if (method == 0 && packed == plain) {
			memcpy(output, input, plain);
			ok = 1;
		} else if (method == 8) {
			z_stream stream = {0};
			stream.next_in = input;
			stream.avail_in = packed;
			stream.next_out = output;
			stream.avail_out = plain;
			if (inflateInit2(&stream, -MAX_WBITS) == Z_OK) {
				ok = inflate(&stream, Z_FINISH) == Z_STREAM_END && stream.total_out == plain;
				inflateEnd(&stream);
			}
		}
	}
	free(input);
	if (!ok || crc32(0, output, plain) != u32(entry + 16)) {
		free(output);
		return NULL;
	}
	*length = plain;
	return output;
}

static uint32_t big32(const unsigned char *p) {
	return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | p[3];
}

static unsigned architecture(uint32_t cpu) {
	if (cpu == 12) return IK_IPA_ARM;
	if (cpu == 0x0100000c) return IK_IPA_ARM64;
	return IK_IPA_OTHER;
}

static unsigned executable_header(FILE *file, long size, const unsigned char *entry) {
	unsigned char local[30], bytes[4096], header[1024];
	uint64_t offset = u32(entry + 42);
	if (!read_at(file, size, offset, local, sizeof(local)) || u32(local) != 0x04034b50) return 0;
	offset += sizeof(local) + u16(local + 26) + u16(local + 28);
	unsigned count = u32(entry + 20);
	if (count > sizeof(bytes)) count = sizeof(bytes);
	if (!read_at(file, size, offset, bytes, count)) return 0;
	const unsigned char *p = bytes;
	if (u16(entry + 10) == 8) {
		z_stream stream = {0};
		stream.next_in = bytes;
		stream.avail_in = count;
		stream.next_out = header;
		stream.avail_out = sizeof(header);
		if (inflateInit2(&stream, -MAX_WBITS) != Z_OK) return 0;
		int status = inflate(&stream, Z_NO_FLUSH);
		count = (unsigned)stream.total_out;
		inflateEnd(&stream);
		if (status != Z_OK && status != Z_STREAM_END) return 0;
		p = header;
	} else if (u16(entry + 10)) return 0;
	if (count < 8) return 0;
	if (u32(p) == 0xfeedface || u32(p) == 0xfeedfacf) return architecture(u32(p + 4));
	if (big32(p) != 0xcafebabe) return 0;
	unsigned slices = big32(p + 4);
	if (slices > (count - 8) / 20) return 0;
	unsigned mask = 0;
	for (unsigned i = 0; i < slices; i++) mask |= architecture(big32(p + 8 + i * 20));
	return mask;
}

static unsigned char *scan(FILE *file, long size, size_t *length, const char *leaf, unsigned *mask) {
	size_t suffix = 5 + strlen(leaf);
	size_t count = size < max_tail ? (size_t)size : max_tail;
	unsigned char *tail = malloc(count);
	if (!tail) return NULL;
	uint64_t offset = 0;
	unsigned entries = 0;
	if (read_at(file, size, size - count, tail, count)) {
		for (size_t i = count - 22;; i--) {
			if (u32(tail + i) == 0x06054b50 && i + 22 + u16(tail + i + 20) == count) {
				offset = u32(tail + i + 16);
				entries = u16(tail + i + 10);
				break;
			}
			if (!i) break;
		}
	}
	free(tail);
	if (entries > 32768) return NULL;
	for (unsigned i = 0; i < entries; i++) {
		unsigned char entry[46];
		if (!read_at(file, size, offset, entry, sizeof(entry)) || u32(entry) != 0x02014b50) return NULL;
		offset += sizeof(entry);
		unsigned n = u16(entry + 28);
		unsigned char name[512];
		if (n > 8 + suffix && n <= sizeof(name) && read_at(file, size, offset, name, n) &&
			!memcmp(name, "Payload/", 8) && !memcmp(name + n - suffix, ".app/", 5) &&
			!memcmp(name + n - suffix + 5, leaf, suffix - 5) && !memchr(name + 8, '/', n - 8 - suffix)) {
			if (!mask) return manifest(file, size, entry, length);
			*mask = executable_header(file, size, entry);
			return NULL;
		}
		offset += n + u16(entry + 30) + u16(entry + 32);
	}
	return NULL;
}

unsigned char *ik_ipa_info(const char *path, size_t *length) {
	if (!length) return NULL;
	*length = 0;
	FILE *file = path ? fopen(path, "rb") : NULL;
	if (!file) return NULL;
	long size = fseek(file, 0, SEEK_END) == 0 ? ftell(file) : -1;
	unsigned char *result = size >= 22 ? scan(file, size, length, "Info.plist", NULL) : NULL;
	fclose(file);
	return result;
}

unsigned ik_ipa_architectures(const char *path, const char *executable) {
	if (!path || !executable || !*executable || strchr(executable, '/')) return 0;
	FILE *file = fopen(path, "rb");
	if (!file) return 0;
	unsigned mask = 0;
	long size = fseek(file, 0, SEEK_END) == 0 ? ftell(file) : -1;
	if (size >= 22) scan(file, size, NULL, executable, &mask);
	fclose(file);
	return mask;
}
