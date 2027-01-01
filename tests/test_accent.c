#include "Core/ik_accent.h"

#include <math.h>
#include <stdio.h>
#include <string.h>

static int failures = 0;

#define CHECK(cond) \
	do { \
		if (!(cond)) { \
			fprintf(stderr, "%s:%d: check failed: %s\n", __FILE__, __LINE__, #cond); \
			failures++; \
		} \
	} while (0)

static int near(float a, float b) {
	return fabsf(a - b) < 0.0001f;
}

int main(void) {
	float h = 120, s = 0, v = 0, r, g, b;

	/* the site's accent #0071e3 survives parse and back within one 8 bit step */
	CHECK(ik_accent_parse_hex("0071e3", 6, &h, &s, &v));
	ik_accent_rgb(h, s, v, &r, &g, &b);
	CHECK(fabsf(r * 255.0f - 0.0f) < 0.6f && fabsf(g * 255.0f - 113.0f) < 0.6f && fabsf(b * 255.0f - 227.0f) < 0.6f);

	CHECK(ik_accent_parse_hex("f00", 3, &h, &s, &v) && h == 0 && s == 1 && v == 1);
	CHECK(ik_accent_parse_hex("000", 3, &h, &s, &v) && h == 0 && s == 0 && v == 0);
	h = 245;
	CHECK(ik_accent_parse_hex("777777", 6, &h, &s, &v) && h == 245 && s == 0);

	CHECK(!ik_accent_parse_hex("x00000", 6, &h, &s, &v));
	CHECK(!ik_accent_parse_hex("12", 2, &h, &s, &v));
	CHECK(!ik_accent_parse_hex("1234567", 7, &h, &s, &v));
	CHECK(!ik_accent_parse_hex(NULL, 0, &h, &s, &v));
	CHECK(!ik_accent_parse_hex("fff", 3, NULL, &s, &v));

	ik_accent_rgb(360, 1, 1, &r, &g, &b);
	CHECK(near(r, 1.0f) && g == 0 && b == 0);

	/* out of range and non finite input is clamped, not propagated */
	ik_accent_rgb(-60, 2, 5, &r, &g, &b);
	CHECK(r >= 0 && r <= 1 && g >= 0 && g <= 1 && b >= 0 && b <= 1);
	ik_accent_rgb(NAN, NAN, NAN, &r, &g, &b);
	CHECK(r == 0 && g == 0 && b == 0);
	ik_accent_rgb(0, 0, 1, NULL, &g, NULL);

	if (failures != 0) {
		fprintf(stderr, "%d check(s) failed\n", failures);
		return 1;
	}

	puts("accent ok");
	return 0;
}
