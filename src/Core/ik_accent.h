#ifndef IK_ACCENT_H
#define IK_ACCENT_H
#include <stddef.h>

/* the accent color as hue (0 to 360), saturation and brightness (0 to 1) */
/* accept RGB or RRGGBB without #, keep the hue for grey and return 0 on invalid input */
int ik_accent_parse_hex(const char *text, size_t length, float *hue, float *saturation, float *brightness);
void ik_accent_rgb(float hue, float saturation, float brightness, float *red, float *green, float *blue);
#endif
