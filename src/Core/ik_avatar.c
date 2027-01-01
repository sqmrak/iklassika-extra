#include "ik_avatar.h"
#include <string.h>

int ik_avatar_colors(const uint8_t *rgba, size_t bytes, uint8_t colors[2][3]) {
	if (!colors) return 0;
	memset(colors, 0, 6);
	if (!rgba || !bytes || bytes % 4 || bytes > 32 * 32 * 4) return 0;

	uint16_t counts[512] = {0};
	uint32_t sums[512][3] = {{0}};
	for (size_t i = 0; i < bytes; i += 4) {
		unsigned alpha = rgba[i + 3];
		if (alpha < 128) continue;
		unsigned rgb[3], bin = 0;
		for (int c = 0; c < 3; c++) {
			unsigned value = rgba[i + c] * 255u / alpha;
			rgb[c] = value > 255 ? 255 : value;
			bin = (bin << 3) | (rgb[c] >> 5);
		}
		counts[bin]++;
		for (int c = 0; c < 3; c++) sums[bin][c] += rgb[c];
	}

	for (int k = 0; k < 2; k++) {
		unsigned best = 0;
		for (int bin = 0; bin < 512; bin++) {
			if (counts[bin] <= best) continue;
			int distance = 0;
			uint8_t rgb[3];
			for (int c = 0; c < 3; c++) {
				rgb[c] = sums[bin][c] / counts[bin];
				int delta = rgb[c] - colors[0][c];
				distance += delta * delta;
			}
			if (k && distance < 48 * 48) continue;
			best = counts[bin];
			memcpy(colors[k], rgb, 3);
		}
		if (!best && !k) return 0;
		if (!best) memcpy(colors[1], colors[0], 3);
	}
	return 1;
}
