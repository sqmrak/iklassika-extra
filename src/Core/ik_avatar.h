#ifndef IK_AVATAR_H
#define IK_AVATAR_H

#include <stdint.h>
#include <stddef.h>

/* premultiplied rgba thumbnail, up to 32 by 32 pixels */
int ik_avatar_colors(const uint8_t *rgba, size_t bytes, uint8_t colors[2][3]);

#endif
