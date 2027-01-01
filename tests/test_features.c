#include "Core/ik_avatar.h"
#include "Core/ik_slider.h"
#include <string.h>
#include <assert.h>
#include <stdio.h>

static void test_avatar(void) {
	uint8_t colors[2][3];
	uint8_t pixels[4096] = {0};
	assert(!ik_avatar_colors(NULL, 4, colors));
	assert(!ik_avatar_colors(pixels, 3, colors));
	assert(!ik_avatar_colors(pixels, sizeof(pixels) + 4, colors));
	assert(!ik_avatar_colors(pixels, sizeof(pixels), colors));
	const uint8_t image[] = {20, 60, 220, 255, 202, 42, 72, 255, 206, 46, 76, 255};
	memcpy(pixels, image, sizeof(image));
	assert(ik_avatar_colors(pixels, sizeof(pixels), colors));
	assert(colors[0][0] == 204 && colors[0][1] == 44 && colors[0][2] == 74);
	assert(!memcmp(colors[1], image, 3));
	assert(ik_avatar_colors(image, 4, colors) && !memcmp(colors[0], colors[1], 3));
}

static void test_site(void) {
	const char *html = "<h2>Top</h2><div class=\"app top-app\"><a href=\"app.php?id=7\" title=\"A &amp; B\" class=\"top-list-icon\">"
		"<div class=\"icon\"><img alt=\"A\" src=\"https://iklassika.ru/a.png\"></div></a>"
		"<small title=\"1.2 · \n   iOS 5.1\">x</small><small>\n 34 скачиваний </small></div>"
		"<div class=\"app grid-m-4\"><a href=\"app.php?id=8x\" title=\"Bad\"></a></div>"
		"<div class=\"app grid-m-4\"><a href=\"app.php?id=9\" title=\"Far\"></a>"
		"<div class=\"icon\"><img src=\"https://evil.example/a.png\"></div><small title=\"Версия 2\">x</small></div>"
		"<h2>Next</h2><div class=\"app x\"><a href=\"app.php?id=10\" title=\"Out\"></a></div>"
		"<select name=\"category\"><option value=\"\">all</option><option value=\"RPG\" >RPG</option></select>"
		"<div class=\"grid-m-12 comment nest\"><div class=\"user-avatar\"><img src=\"https://iklassika.ru//a.jpg\"></div>"
		"<h4>user</h4><p id=\"comment-5\">t</p><textarea id=\"edit-comment-5\" oninput=\"f(this)\"\n style=\"display:none\">a &lt; b</textarea>"
		"<small>31.08.2024</small></div><div class=\"grid-m-12 comment nest\"><h4>broken</h4></div>";
	size_t length = strlen(html);
	ik_card cards[4];
	int found;
	assert(ik_site_cards(html, length, "<h2>Top</h2>", "<h2", cards, 4, &found) == 2 && found);
	assert(cards[0].app_id == 7 && !strcmp(cards[0].title, "A & B") && cards[0].downloads == 34);
	assert(!strcmp(cards[0].version, "1.2") && !strcmp(cards[0].ios, "5.1") && cards[0].icon[0]);
	assert(cards[1].app_id == 9 && !strcmp(cards[1].version, "2") && !cards[1].icon[0]);
	assert(ik_site_cards(html, length, "<h2>Top</h2>", "<h2", cards, 1, &found) == 1);
	assert(!ik_site_cards(html, length, "<h2>Missing</h2>", "<h2", cards, 4, &found) && !found);
	for (size_t cut = 0; cut < length; cut++) ik_site_cards(html, cut, "<h2>Top</h2>", "<h2", cards, 4, &found);
	char names[2][IK_SITE_CATEGORY_MAX];
	const char *ios = "<select name=\"ios_version\"><option value=\"\"><option value=\"5\"><option value=\"26\"></select>";
	assert(ik_site_options(ios, strlen(ios), 1, names, 2) == 2 && !strcmp(names[1], "26"));
	assert(!ik_site_options(ios, strlen(ios) - 1, 1, names, 2));
	assert(ik_site_options(html, length, 0, names, 2) == 1 && !strcmp(names[0], "RPG"));
	static ik_comment comment;
	const char *next = ik_site_comment(html, html + length, &comment);
	assert(next && comment.identifier == 5 && !strcmp(comment.login, "user") && !strcmp(comment.text, "a < b"));
	assert(!strcmp(comment.date, "31.08.2024") && comment.avatar[0]);
	assert(!ik_site_comment(next, html + length, &comment));
}

int main(int argc, char **argv) {
	test_avatar();
	test_site();
	static char html[IK_SLIDER_HTML_MAX];
	ik_feature items[100];
	char stats[3][32];
	char name[128];
	ik_collection_item apps[20];
	size_t count;
	const char *bundle = "class=\"user-bundle\" href=\"/catalog.php?collection=1782682166\" src=\"//iklassika.ru/image.png\" class=\"user-bundle-title\"> A &amp; B </a>";
	assert(ik_features(bundle, strlen(bundle), 0, items, 1) == 1);
	assert(!strcmp(items[0].title, "A & B"));
	assert(ik_features(bundle, strlen(bundle) - 4, 0, items, 1) == 0);
	assert(ik_features(bundle, strlen(bundle), 0, items, 0) == 0);
	assert(!ik_features(bundle, sizeof(html) + 1, 0, items, 1));
	const char *dev = "class=\"app top-app developer-item-top\" href=\"catalog.php?author=user\" src=\"https://iklassika.ru/avatar.jpg\" class=\"developer-apps-count\">3 apps<";
	assert(ik_features(dev, strlen(dev), 1, items, 1) == 1);
	assert(!strcmp(items[0].title, "user"));
	assert(!ik_profile_stats(dev, strlen(dev), stats));
	const char *profile = "developer-app-info\"><h2>10</h2><h2>20</h2><h2>4.9</h2><a href=\"app.php?id=123\" title=\"App\" class=\"top-list-icon developer-app-icon\"><img src=\"https://iklassika.ru/icon.png\"></a>";
	assert(ik_profile_stats(profile, strlen(profile), stats) && !strcmp(stats[2], "4.9"));
	assert(ik_collection_parse(profile, strlen(profile), name, sizeof(name), apps, 20, &count) == IK_SLIDER_OK && count == 1);
	ik_app_page page;
	const char *detail = "<script type=\"application/ld+json\">{}</script><h1>Test</h1><span>iOS: 5.0 "
		"Добавил: test</span><div class=\"app-buttons-m\">"
		"onclick=\"handleDownload('https://example.org/a.deb', 42, false, this)\""
		"id=\"screenshot-gallery\"><img src=\"https://other.invalid/x\">"
		"<img src=\"https://iklassika.ru/img/a.jpg\"><div class=\"grid-m-12\">"
		"<p>A &amp; B<br><b>C</b></p><img src=\"https://iklassika.ru/extra.jpg\">";
	assert(ik_app_page_parse(detail, strlen(detail), &page));
	assert(!strcmp(page.author, "test"));
	assert(page.download_id == 42 && !strcmp(page.download, "https://example.org/a.deb"));
	assert(page.count == 1 && !strcmp(page.screenshots[0], "https://iklassika.ru/img/a.jpg"));
	assert(!strcmp(page.description, "A & B\nC") && !strcmp(page.ios, "5.0"));
	assert(!page.supports_64_bit);
	const char *arch = "<script type=\"application/ld+json\">{}</script><span>iOS: 5.0\n · 64-bit\n · Версия: 1.5.0</span>";
	assert(ik_app_page_parse(arch, strlen(arch), &page) && page.supports_64_bit);
	assert(ik_app_page_parse(arch, strlen(arch) - 1, &page) && !page.supports_64_bit);
	const char *other = "<script type=\"application/ld+json\">{}</script><span>iOS: 5.0</span><p> · 64-bit</p>";
	assert(ik_app_page_parse(other, strlen(other), &page) && !page.supports_64_bit);
	assert(!ik_app_page_parse(detail, 34, &page));
	assert(!ik_app_page_parse(detail, IK_SLIDER_HTML_MAX + 1, &page));
	for (int i = 1; i < argc; i++) {
		FILE *f = fopen(argv[i], "rb");
		assert(f);
		size_t len = fread(html, 1, sizeof(html), f);
		fclose(f);
		printf("%s collections %zu developers %zu ", argv[i], ik_features(html, len, 0, items, 100), ik_features(html, len, 1, items, 100));
		ik_collection_parse(html, len, name, sizeof(name), apps, 20, &count);
		printf("apps %zu stats %d\n", count, ik_profile_stats(html, len, stats));
	}
}
