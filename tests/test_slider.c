#include "Core/ik_slider.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int failures = 0;

#define CHECK(cond) \
	do { \
		if (!(cond)) { \
			fprintf(stderr, "%s:%d: check failed: %s\n", __FILE__, __LINE__, #cond); \
			failures++; \
		} \
	} while (0)

static char *read_file(const char *path, size_t *len) {
	FILE *file = fopen(path, "rb");
	if (file == NULL) {
		fprintf(stderr, "cannot open %s\n", path);
		exit(2);
	}
	fseek(file, 0, SEEK_END);
	long size = ftell(file);
	fseek(file, 0, SEEK_SET);
	char *data = malloc((size_t)size);
	if (data == NULL || fread(data, 1, (size_t)size, file) != (size_t)size) {
		fprintf(stderr, "cannot read %s\n", path);
		exit(2);
	}
	fclose(file);
	*len = (size_t)size;
	return data;
}

/* one slide in the shape the site writes it, the pieces are filled by the caller */
static int make_slide(char *out, size_t cap, const char *img_class, const char *img_url,
					  const char *title, const char *href, const char *button) {
	return snprintf(out, cap,
		"<div class=\"slider-slide  background-blur\" style=\"background-image: url(https://iklassika.ru/b.jpg); x\">"
		"<div class=\"slider-slide-inner\"><div class=\"slider-media\">"
		"<img src=\"%s\" alt=\"a\" class=\"%s\"></div><div class=\"slider-copy\">"
		"<div class=\"slider-text-content\"><h2 class=\"slider-title\">%s</h2>"
		"<a href=\"%s\" class=\"slider-button\">%s</a></div></div></div></div>",
		img_url, img_class, title, href, button);
}

static void test_fixture(const char *path) {
	size_t len;
	char *html = read_file(path, &len);
	ik_slide slides[IK_SLIDER_MAX_SLIDES];
	size_t count = 99;

	CHECK(ik_slider_parse(html, len, slides, IK_SLIDER_MAX_SLIDES, &count) == IK_SLIDER_OK);
	CHECK(count == 6);
	if (count == 6) {
		CHECK(strcmp(slides[0].title, "OpenVK Aqua") == 0);
		CHECK(slides[0].media == IK_SLIDE_MEDIA_BANNER);
		CHECK(slides[0].link == IK_SLIDE_LINK_APP && slides[0].app_id == 56639);
		CHECK(slides[0].background_url[0] == '\0');
		CHECK(strcmp(slides[0].button_title, "Смотреть") == 0);
		CHECK(strstr(slides[0].media_url, "https://iklassika.ru/daily_data/slider/images/developers/") == slides[0].media_url);

		CHECK(strcmp(slides[1].title, "Приложения дня") == 0);
		CHECK(slides[1].media == IK_SLIDE_MEDIA_CASCADE);
		CHECK(slides[1].link == IK_SLIDE_LINK_APPS_OF_THE_DAY);
		CHECK(strstr(slides[1].background_url, "apps_day_blur_") != NULL);

		CHECK(strcmp(slides[2].title, "Ловкие приключения") == 0);
		CHECK(slides[2].media == IK_SLIDE_MEDIA_MATRIX);
		CHECK(slides[2].link == IK_SLIDE_LINK_COLLECTION && slides[2].collection_id == 1782682136LL);
		CHECK(strcmp(slides[2].button_title, "Смотреть") == 0);
		CHECK(slides[5].link == IK_SLIDE_LINK_COLLECTION && slides[5].collection_id == 1782682137LL);

		CHECK(slides[3].link == IK_SLIDE_LINK_APP && slides[3].app_id == 25200);
		CHECK(slides[4].link == IK_SLIDE_LINK_GAMES_OF_THE_DAY);
	}

	/* the same bytes without a terminator and cut at every length must never crash */
	for (size_t cut = 0; cut < len; cut += 37) {
		size_t partial;
		ik_slider_parse(html, cut, slides, IK_SLIDER_MAX_SLIDES, &partial);
		CHECK(partial <= IK_SLIDER_MAX_SLIDES);
	}

	free(html);
}

static const ik_collection_item *find_item(const ik_collection_item *items, size_t count, int32_t id) {
	for (size_t i = 0; i < count; i++) {
		if (items[i].app_id == id) {
			return &items[i];
		}
	}
	return NULL;
}

static void test_collection_fixture(const char *path) {
	size_t len;
	char *html = read_file(path, &len);
	ik_collection_item items[IK_COLLECTION_MAX_ITEMS];
	char name[IK_SLIDER_TITLE_MAX];
	size_t count = 99;

	CHECK(ik_collection_parse(html, len, name, sizeof(name), items, IK_COLLECTION_MAX_ITEMS, &count) == IK_SLIDER_OK);
	CHECK(strcmp(name, "Ловкие приключения") == 0);
	CHECK(count == 18);

	const ik_collection_item *tanks = find_item(items, count, 24804);
	CHECK(tanks != NULL);
	if (tanks != NULL) {
		CHECK(strcmp(tanks->title, "Micro Tanks") == 0);
		CHECK(strcmp(tanks->icon_url, "https://iklassika.ru/img/Micro_Tanks_1.0_ios_6.0.jpg") == 0);
		CHECK(strcmp(tanks->caption, "Версия 1.0 · iOS 6.0") == 0);
	}
	const ik_collection_item *rabbit = find_item(items, count, 19086);
	CHECK(rabbit != NULL && strcmp(rabbit->caption, "Версия 1.0.1 · iOS 5.1.1") == 0);

	for (size_t i = 0; i < count; i++) {
		CHECK(strncmp(items[i].icon_url, "https://iklassika.ru/", 21) == 0 && items[i].title[0] != '\0' && items[i].app_id > 0);
	}

	for (size_t cut = 0; cut < len; cut += 41) {
		size_t partial;
		ik_collection_parse(html, cut, name, sizeof(name), items, IK_COLLECTION_MAX_ITEMS, &partial);
		CHECK(partial <= IK_COLLECTION_MAX_ITEMS);
	}

	/* the caller's cap wins */
	CHECK(ik_collection_parse(html, len, name, sizeof(name), items, 3, &count) == IK_SLIDER_OK && count == 3);
	free(html);
}

static void test_collection_rules(void) {
	ik_collection_item items[8];
	char name[64];
	size_t count;
	static const char page[] =
		"<title>A &amp; B | site</title>"
		"<a href=\"app.php?id=1\" title=\"Good &quot;one&quot;\" class=\"top-list-icon\"><img src=\"https://iklassika.ru/i.jpg\"></a>"
		"<a href=\"app.php?id=1\" title=\"x\">x</a><small title=\"Версия 1 · iOS 5.0\">v</small>"
		"<a href=\"app.php?id=2\" title=\"Foreign\" class=\"top-list-icon\"><img src=\"https://evil.example/i.jpg\"></a>"
		"<a href=\"app.php?id=0\" title=\"Zero\" class=\"top-list-icon\"><img src=\"https://iklassika.ru/i.jpg\"></a>"
		"<a href=\"app.php?id=99999999999\" title=\"Long\" class=\"top-list-icon\"><img src=\"https://iklassika.ru/i.jpg\"></a>"
		"<a href=\"app.php?id=3\" title=\"\" class=\"top-list-icon\"><img src=\"https://iklassika.ru/i.jpg\"></a>"
		"<a href=\"app.php?id=4\" title=\"NoImg\" class=\"top-list-icon\"></a>"
		"<a href=\"app.php?id=5\" title=\"Last\" class=\"top-list-icon\"><img src=\"https://iklassika.ru/j.jpg\"></a>";

	CHECK(ik_collection_parse(page, sizeof(page) - 1, name, sizeof(name), items, 8, &count) == IK_SLIDER_OK);
	CHECK(strcmp(name, "A & B") == 0);
	CHECK(count == 2);
	if (count == 2) {
		CHECK(items[0].app_id == 1 && strcmp(items[0].title, "Good \"one\"") == 0);
		CHECK(strcmp(items[0].caption, "Версия 1 · iOS 5.0") == 0);
		CHECK(items[1].app_id == 5 && items[1].caption[0] == '\0');
	}

	CHECK(ik_collection_parse("<html>none</html>", 17, name, sizeof(name), items, 8, &count) == IK_SLIDER_ERR_NO_SLIDER);
	CHECK(ik_collection_parse(NULL, 4, name, sizeof(name), items, 8, &count) == IK_SLIDER_ERR_ARGS);
	CHECK(ik_collection_parse(page, sizeof(page) - 1, NULL, 0, items, 8, &count) == IK_SLIDER_ERR_ARGS);
	CHECK(ik_collection_parse(page, IK_SLIDER_HTML_MAX + 1, name, sizeof(name), items, 8, &count) == IK_SLIDER_ERR_TOO_LARGE);
}

static void test_arguments(void) {
	ik_slide slides[2];
	size_t count = 5;
	const char text[] = "<div class=\"slider-container\"></div>";

	CHECK(ik_slider_parse(NULL, 10, slides, 2, &count) == IK_SLIDER_ERR_ARGS && count == 0);
	CHECK(ik_slider_parse(text, sizeof(text) - 1, NULL, 2, &count) == IK_SLIDER_ERR_ARGS);
	CHECK(ik_slider_parse(text, sizeof(text) - 1, slides, 0, &count) == IK_SLIDER_ERR_ARGS);
	CHECK(ik_slider_parse(text, sizeof(text) - 1, slides, 2, NULL) == IK_SLIDER_ERR_ARGS);
	CHECK(ik_slider_parse("", 0, slides, 2, &count) == IK_SLIDER_ERR_NO_SLIDER && count == 0);
	CHECK(ik_slider_parse("<html>captive portal</html>", 27, slides, 2, &count) == IK_SLIDER_ERR_NO_SLIDER);
	CHECK(ik_slider_parse(text, sizeof(text) - 1, slides, 2, &count) == IK_SLIDER_ERR_NO_SLIDES);
	CHECK(ik_slider_parse(text, IK_SLIDER_HTML_MAX + 1, slides, 2, &count) == IK_SLIDER_ERR_TOO_LARGE);
}

static void test_slide_rules(void) {
	char html[16384];
	char piece[1024];
	ik_slide slides[IK_SLIDER_MAX_SLIDES];
	size_t count;

	snprintf(html, sizeof(html), "<div class=\"slider-container\">");

	/* kept: entities in the title */
	make_slide(piece, sizeof(piece), "slider-banner-image", "https://iklassika.ru/a.png",
							   "A &amp; B &#1103; &#x44F; &lt;x&gt; &quot;q&quot;", "/app.php?id=7", "Go");
	strcat(html, piece);
	/* skipped: picture of another host */
	make_slide(piece, sizeof(piece), "slider-banner-image", "https://evil.example/a.png", "Foreign", "/app.php?id=8", "Go");
	strcat(html, piece);
	/* skipped: lookalike host */
	make_slide(piece, sizeof(piece), "slider-banner-image", "https://iklassika.ru.evil.example/a.png", "Lookalike", "/app.php?id=8", "Go");
	strcat(html, piece);
	/* skipped: unknown picture class */
	make_slide(piece, sizeof(piece), "slider-other-image", "https://iklassika.ru/a.png", "NoClass", "/app.php?id=9", "Go");
	strcat(html, piece);
	/* skipped: empty title */
	make_slide(piece, sizeof(piece), "slider-banner-image", "https://iklassika.ru/a.png", "  ", "/app.php?id=9", "Go");
	strcat(html, piece);
	/* kept, link dropped: id too long, zero id, text id, other path */
	make_slide(piece, sizeof(piece), "slider-matrix-image", "https://iklassika.ru/a.png", "Big", "/app.php?id=99999999999", "Go");
	strcat(html, piece);
	make_slide(piece, sizeof(piece), "slider-matrix-image", "https://iklassika.ru/a.png", "Zero", "/app.php?id=0", "Go");
	strcat(html, piece);
	make_slide(piece, sizeof(piece), "slider-matrix-image", "https://iklassika.ru/a.png", "Text", "/app.php?id=12x", "Go");
	strcat(html, piece);
	make_slide(piece, sizeof(piece), "slider-matrix-image", "https://iklassika.ru/a.png", "Path", "/other?id=12", "Go");
	strcat(html, piece);
	make_slide(piece, sizeof(piece), "slider-matrix-image", "https://iklassika.ru/a.png", "LongCollection", "/catalog.php?collection=1234567890123456", "Go");
	strcat(html, piece);
	make_slide(piece, sizeof(piece), "slider-matrix-image", "https://iklassika.ru/a.png", "TextCollection", "/catalog.php?collection=12x", "Go");
	strcat(html, piece);
	make_slide(piece, sizeof(piece), "slider-matrix-image", "https://iklassika.ru/a.png", "Collection", "/catalog.php?collection=42", "Go");
	strcat(html, piece);
	strcat(html, "<div class=\"slider-controls\">");
	/* dots after the controls marker are not slides */
	make_slide(piece, sizeof(piece), "slider-banner-image", "https://iklassika.ru/a.png", "Dot", "/app.php?id=1", "Go");
	strcat(html, piece);

	CHECK(ik_slider_parse(html, strlen(html), slides, IK_SLIDER_MAX_SLIDES, &count) == IK_SLIDER_OK);
	CHECK(count == 8);
	if (count == 8) {
		CHECK(strcmp(slides[0].title, "A & B я я <x> \"q\"") == 0);
		CHECK(slides[0].app_id == 7 && slides[0].link == IK_SLIDE_LINK_APP);
		CHECK(strcmp(slides[0].background_url, "https://iklassika.ru/b.jpg") == 0);
		CHECK(strcmp(slides[1].title, "Big") == 0 && slides[1].link == IK_SLIDE_LINK_NONE);
		CHECK(slides[2].link == IK_SLIDE_LINK_NONE);
		CHECK(slides[3].link == IK_SLIDE_LINK_NONE);
		CHECK(slides[4].link == IK_SLIDE_LINK_NONE && slides[4].button_title[0] == '\0');
		CHECK(slides[5].link == IK_SLIDE_LINK_NONE && slides[6].link == IK_SLIDE_LINK_NONE);
		CHECK(slides[7].link == IK_SLIDE_LINK_COLLECTION && slides[7].collection_id == 42);
	}

	/* the caller's cap wins */
	CHECK(ik_slider_parse(html, strlen(html), slides, 2, &count) == IK_SLIDER_OK && count == 2);
}

static void test_limits(void) {
	static char html[65536];
	char piece[1024];
	ik_slide slides[IK_SLIDER_MAX_SLIDES + 4];
	size_t count;

	snprintf(html, sizeof(html), "<div class=\"slider-container\">");
	for (int i = 0; i < 15; i++) {
		make_slide(piece, sizeof(piece), "slider-banner-image", "https://iklassika.ru/a.png", "T", "/app.php?id=3", "Go");
		strcat(html, piece);
	}
	CHECK(ik_slider_parse(html, strlen(html), slides, IK_SLIDER_MAX_SLIDES + 4, &count) == IK_SLIDER_OK);
	CHECK(count == IK_SLIDER_MAX_SLIDES);

	/* a title longer than its buffer is cut between characters, never inside one */
	char title[512];
	size_t pos = 0;
	for (int i = 0; i < 100; i++) {
		title[pos++] = (char)0xD1;
		title[pos++] = (char)0x8F;
	}
	title[pos] = '\0';
	snprintf(html, sizeof(html), "<div class=\"slider-container\">");
	make_slide(piece, sizeof(piece), "slider-banner-image", "https://iklassika.ru/a.png", title, "/app.php?id=3", "Go");
	strcat(html, piece);
	CHECK(ik_slider_parse(html, strlen(html), slides, 1, &count) == IK_SLIDER_OK && count == 1);
	size_t length = strlen(slides[0].title);
	CHECK(length > 0 && length < IK_SLIDER_TITLE_MAX && length % 2 == 0);
	for (size_t i = 0; i + 1 < length; i += 2) {
		CHECK((unsigned char)slides[0].title[i] == 0xD1 && (unsigned char)slides[0].title[i + 1] == 0x8F);
	}

	/* a picture url longer than its buffer is refused */
	char longurl[IK_SLIDER_URL_MAX + 64];
	snprintf(longurl, sizeof(longurl), "https://iklassika.ru/");
	memset(longurl + strlen(longurl), 'a', IK_SLIDER_URL_MAX);
	longurl[strlen("https://iklassika.ru/") + IK_SLIDER_URL_MAX] = '\0';
	snprintf(html, sizeof(html), "<div class=\"slider-container\">");
	{
		char big[4096];
		make_slide(big, sizeof(big), "slider-banner-image", longurl, "T", "/app.php?id=3", "Go");
		strcat(html, big);
	}
	CHECK(ik_slider_parse(html, strlen(html), slides, 1, &count) == IK_SLIDER_ERR_NO_SLIDES && count == 0);
}

int main(int argc, char **argv) {
	if (argc < 3) {
		fprintf(stderr, "usage: test_slider slider.html collection.html\n");
		return 2;
	}

	test_fixture(argv[1]);
	test_collection_fixture(argv[2]);
	test_collection_rules();
	test_arguments();
	test_slide_rules();
	test_limits();

	if (failures != 0) {
		fprintf(stderr, "%d check(s) failed\n", failures);
		return 1;
	}

	puts("slider ok");
	return 0;
}
