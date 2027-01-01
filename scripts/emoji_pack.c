#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <webp/decode.h>
#include <png.h>

/* ios 5 ImageIO cannot read WebP, keep the exteria image indices and convert once on the host */
int main(int argc, char **argv) {
    if (argc != 3) return 1;
    FILE *input = fopen(argv[1], "rb");
    FILE *output = fopen(argv[2], "wb");
    uint32_t header[3];
    if (!input || !output || fread(header, 4, 3, input) != 3 ||
        header[0] != 0x4d455845 || !header[1] || header[1] > 10000) return 1;
    uint32_t table[20000];
    if (fread(table, 8, header[1], input) != header[1] ||
        fseek(output, 12 + header[1] * 8, SEEK_SET)) return 1;
    for (unsigned i = 0; i < header[1] * 2; i += 2) {
        unsigned char webp[65536];
        size_t length = table[i + 1];
        if (!length || length > sizeof(webp) || fseek(input, table[i], SEEK_SET) ||
            fread(webp, 1, length, input) != length) return 1;
        int w, h;
        if (!WebPGetInfo(webp, length, &w, &h) || w > 128 || h > 128) return 1;
        uint8_t *rgba = WebPDecodeRGBA(webp, length, &w, &h);
        png_image image = { .version = PNG_IMAGE_VERSION, .width = w, .height = h, .format = PNG_FORMAT_RGBA };
        long start = ftell(output);
        if (!rgba || start < 0 || !png_image_write_to_stdio(&image, output, 0, rgba, 0, NULL)) return 1;
        WebPFree(rgba);
        long end = ftell(output);
        if (end <= start || end > UINT32_MAX) return 1;
        table[i] = start;
        table[i + 1] = end - start;
    }
    if (fclose(input) || fseek(output, 0, SEEK_SET) || fwrite(header, 4, 3, output) != 3 ||
        fwrite(table, 8, header[1], output) != header[1] || fclose(output)) return 1;
    printf("%u emoji\n", header[1]);
    return 0;
}
