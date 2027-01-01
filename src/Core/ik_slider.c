#include "ik_slider.h"

#include <string.h>

static const char SITE_PREFIX[] = "https://iklassika.ru/";

static const char *find_text(const char *begin, const char *end, const char *needle) {
	size_t needle_len = strlen(needle);
	if (needle_len == 0 || (size_t)(end - begin) < needle_len) {
		return NULL;
	}

	for (const char *cursor = begin; cursor <= end - needle_len; cursor++) {
		if (*cursor == needle[0] && memcmp(cursor, needle, needle_len) == 0) {
			return cursor;
		}
	}

	return NULL;
}

/* the value of attr="..." that starts at value_begin, up to the closing quote */
static const char *value_end(const char *value_begin, const char *end) {
	return memchr(value_begin, '"', (size_t)(end - value_begin));
}

static size_t append_utf8(char *out, size_t cap, size_t used, uint32_t code) {
	char bytes[4];
	size_t n;

	if (code < 0x80) {
		bytes[0] = (char)code;
		n = 1;
	} else if (code < 0x800) {
		bytes[0] = (char)(0xC0 | (code >> 6));
		bytes[1] = (char)(0x80 | (code & 0x3F));
		n = 2;
	} else if (code < 0x10000) {
		bytes[0] = (char)(0xE0 | (code >> 12));
		bytes[1] = (char)(0x80 | ((code >> 6) & 0x3F));
		bytes[2] = (char)(0x80 | (code & 0x3F));
		n = 3;
	} else {
		bytes[0] = (char)(0xF0 | (code >> 18));
		bytes[1] = (char)(0x80 | ((code >> 12) & 0x3F));
		bytes[2] = (char)(0x80 | ((code >> 6) & 0x3F));
		bytes[3] = (char)(0x80 | (code & 0x3F));
		n = 4;
	}

	if (used + n + 1 > cap) {
		return (size_t)-1;
	}

	memcpy(out + used, bytes, n);
	return used + n;
}

/* decodes the entities the site writes into one NUL terminated string, a longer text is cut before a whole character */
static void decode_text(const char *begin, const char *end, char *out, size_t cap) {
	size_t used = 0;
	int truncated = 0;
	const char *cursor = begin;

	out[0] = '\0';
	while (cursor < end) {
		uint32_t code = (uint32_t)(unsigned char)*cursor;
		size_t step = 1;

		if (*cursor == '&') {
			const char *semi = memchr(cursor, ';', (size_t)(end - cursor) < 12 ? (size_t)(end - cursor) : 12);
			if (semi != NULL) {
				size_t name_len = (size_t)(semi - cursor) - 1;
				const char *name = cursor + 1;
				uint32_t decoded = 0;
				int ok = 0;

				if (name_len == 3 && memcmp(name, "amp", 3) == 0) {
					decoded = '&';
					ok = 1;
				} else if (name_len == 2 && memcmp(name, "lt", 2) == 0) {
					decoded = '<';
					ok = 1;
				} else if (name_len == 2 && memcmp(name, "gt", 2) == 0) {
					decoded = '>';
					ok = 1;
				} else if (name_len == 4 && memcmp(name, "quot", 4) == 0) {
					decoded = '"';
					ok = 1;
				} else if (name_len == 4 && memcmp(name, "nbsp", 4) == 0) {
					decoded = ' ';
					ok = 1;
				} else if (name_len >= 2 && name[0] == '#') {
					int hex = name[1] == 'x' || name[1] == 'X';
					size_t first = hex ? 2 : 1;
					uint32_t value = 0;
					ok = name_len > first;
					for (size_t i = first; ok && i < name_len; i++) {
						char c = name[i];
						uint32_t digit;
						if (c >= '0' && c <= '9') {
							digit = (uint32_t)(c - '0');
						} else if (hex && c >= 'a' && c <= 'f') {
							digit = (uint32_t)(c - 'a' + 10);
						} else if (hex && c >= 'A' && c <= 'F') {
							digit = (uint32_t)(c - 'A' + 10);
						} else {
							ok = 0;
							break;
						}
						value = value * (hex ? 16u : 10u) + digit;
						if (value > 0x10FFFFu) {
							ok = 0;
						}
					}
					if (ok && (value == 0 || (value >= 0xD800 && value <= 0xDFFF))) {
						ok = 0;
					}
					decoded = value;
				}

				if (ok) {
					code = decoded;
					step = (size_t)(semi - cursor) + 1;
				}
			}
		}

		if (step == 1 && code >= 0x80) {
			/* a byte of a character the page wrote as utf-8 is copied as it is */
			if (used + 2 > cap) {
				truncated = 1;
				break;
			}
			out[used++] = *cursor;
			out[used] = '\0';
			cursor += 1;
			continue;
		}

		size_t next = append_utf8(out, cap, used, code);
		if (next == (size_t)-1) {
			truncated = 1;
			break;
		}
		used = next;
		out[used] = '\0';
		cursor += step;
	}

	/* a copied multi-byte character may have been cut by the cap, drop the incomplete tail */
	if (truncated) {
		size_t lead = used;
		while (lead > 0 && used - lead < 3 && ((unsigned char)out[lead - 1] & 0xC0) == 0x80) {
			lead--;
		}
		if (lead > 0) {
			unsigned char byte = (unsigned char)out[lead - 1];
			size_t need = byte >= 0xF0 ? 4 : byte >= 0xE0 ? 3 : byte >= 0xC0 ? 2 : 1;
			if (need > 1 && used - (lead - 1) < need) {
				used = lead - 1;
			}
		}
	}
	out[used] = '\0';
}

/* trims ascii blanks from both ends of [*begin, *end) */
static void trim(const char **begin, const char **end) {
	while (*begin < *end && (**begin == ' ' || **begin == '\n' || **begin == '\r' || **begin == '\t')) {
		(*begin)++;
	}
	while (*end > *begin && ((*end)[-1] == ' ' || (*end)[-1] == '\n' || (*end)[-1] == '\r' || (*end)[-1] == '\t')) {
		(*end)--;
	}
}

/* only pictures of the site itself are fetched, a page that names another host is not followed */
static int copy_site_url(const char *begin, const char *end, char *out, size_t cap) {
	size_t len = (size_t)(end - begin);
	size_t prefix_len = sizeof(SITE_PREFIX) - 1;

	out[0] = '\0';
	if (len <= prefix_len || len + 1 > cap || memcmp(begin, SITE_PREFIX, prefix_len) != 0) {
		return 0;
	}

	for (size_t i = 0; i < len; i++) {
		unsigned char c = (unsigned char)begin[i];
		if (c <= 0x20 || c >= 0x7F || c == '<' || c == '>' || c == '\\' || c == '\'' || c == '"') {
			return 0;
		}
	}

	memcpy(out, begin, len);
	out[len] = '\0';
	return 1;
}

static int parse_app_id(const char *begin, const char *end, int32_t *id) {
	static const char prefix[] = "/app.php?id=";
	size_t prefix_len = sizeof(prefix) - 1;
	int64_t value = 0;

	if ((size_t)(end - begin) <= prefix_len || memcmp(begin, prefix, prefix_len) != 0) {
		return 0;
	}

	begin += prefix_len;
	if (end - begin > 9) {
		return 0;
	}
	for (; begin < end; begin++) {
		if (*begin < '0' || *begin > '9') {
			return 0;
		}
		value = value * 10 + (*begin - '0');
	}

	if (value <= 0) {
		return 0;
	}
	*id = (int32_t)value;
	return 1;
}

static int parse_collection_id(const char *begin, const char *end, int64_t *id) {
	static const char prefix[] = "/catalog.php?collection=";
	size_t prefix_len = sizeof(prefix) - 1;
	int64_t value = 0;

	if ((size_t)(end - begin) <= prefix_len || memcmp(begin, prefix, prefix_len) != 0) {
		return 0;
	}

	begin += prefix_len;
	if (end - begin > 15) {
		return 0;
	}
	for (; begin < end; begin++) {
		if (*begin < '0' || *begin > '9') {
			return 0;
		}
		value = value * 10 + (*begin - '0');
	}

	if (value <= 0) {
		return 0;
	}
	*id = value;
	return 1;
}

static void parse_link(const char *begin, const char *end, ik_slide *slide) {
	slide->link = IK_SLIDE_LINK_NONE;
	slide->app_id = 0;
	slide->collection_id = 0;

	if (parse_app_id(begin, end, &slide->app_id)) {
		slide->link = IK_SLIDE_LINK_APP;
	} else if (parse_collection_id(begin, end, &slide->collection_id)) {
		slide->link = IK_SLIDE_LINK_COLLECTION;
	} else if ((size_t)(end - begin) == 9 && memcmp(begin, "#apps-day", 9) == 0) {
		slide->link = IK_SLIDE_LINK_APPS_OF_THE_DAY;
	} else if ((size_t)(end - begin) == 10 && memcmp(begin, "#games-day", 10) == 0) {
		slide->link = IK_SLIDE_LINK_GAMES_OF_THE_DAY;
	}
}

static int parse_slide(const char *begin, const char *end, ik_slide *slide) {
	memset(slide, 0, sizeof(*slide));

	/* the picture: the first img whose class names its layout */
	const char *img = find_text(begin, end, "<img ");
	if (img == NULL) {
		return 0;
	}
	const char *img_end = memchr(img, '>', (size_t)(end - img));
	if (img_end == NULL) {
		return 0;
	}

	const char *src = find_text(img, img_end, "src=\"");
	if (src == NULL) {
		return 0;
	}
	src += 5;
	const char *src_end = value_end(src, img_end);
	if (src_end == NULL || !copy_site_url(src, src_end, slide->media_url, sizeof(slide->media_url))) {
		return 0;
	}

	if (find_text(img, img_end, "slider-banner-image") != NULL) {
		slide->media = IK_SLIDE_MEDIA_BANNER;
	} else if (find_text(img, img_end, "slider-cascade-image") != NULL) {
		slide->media = IK_SLIDE_MEDIA_CASCADE;
	} else if (find_text(img, img_end, "slider-matrix-image") != NULL) {
		slide->media = IK_SLIDE_MEDIA_MATRIX;
	} else {
		return 0;
	}

	const char *title = find_text(begin, end, "class=\"slider-title\">");
	if (title == NULL) {
		return 0;
	}
	title += sizeof("class=\"slider-title\">") - 1;
	const char *title_end = memchr(title, '<', (size_t)(end - title));
	if (title_end == NULL) {
		return 0;
	}
	trim(&title, &title_end);
	decode_text(title, title_end, slide->title, sizeof(slide->title));
	if (slide->title[0] == '\0') {
		return 0;
	}

	/* a blurred picture sits in the style of the slide, a gradient slide has none */
	const char *style = find_text(begin, end, "background-image: url(");
	if (style != NULL) {
		style += sizeof("background-image: url(") - 1;
		const char *style_end = memchr(style, ')', (size_t)(end - style));
		if (style_end != NULL) {
			copy_site_url(style, style_end, slide->background_url, sizeof(slide->background_url));
		}
	}

	const char *scan = begin;
	for (;;) {
		const char *anchor = find_text(scan, end, "<a href=\"");
		if (anchor == NULL) {
			break;
		}
		const char *href = anchor + sizeof("<a href=\"") - 1;
		const char *href_end = value_end(href, end);
		if (href_end == NULL) {
			break;
		}

		static const char button_tail[] = "\" class=\"slider-button\">";
		size_t tail_len = sizeof(button_tail) - 1;
		if ((size_t)(end - href_end) > tail_len && memcmp(href_end, button_tail, tail_len) == 0) {
			parse_link(href, href_end, slide);
			const char *text = href_end + tail_len;
			const char *text_end = memchr(text, '<', (size_t)(end - text));
			if (text_end != NULL) {
				trim(&text, &text_end);
				decode_text(text, text_end, slide->button_title, sizeof(slide->button_title));
			}
			break;
		}
		scan = href_end;
	}

	if (slide->link == IK_SLIDE_LINK_NONE) {
		slide->button_title[0] = '\0';
	}

	return 1;
}

ik_slider_status ik_slider_parse(const char *html, size_t len, ik_slide *out, size_t cap, size_t *count) {
	if (count != NULL) {
		*count = 0;
	}
	if (html == NULL || out == NULL || count == NULL || cap == 0) {
		return IK_SLIDER_ERR_ARGS;
	}
	if (len > IK_SLIDER_HTML_MAX) {
		return IK_SLIDER_ERR_TOO_LARGE;
	}

	const char *end = html + len;
	const char *block = find_text(html, end, "class=\"slider-container\"");
	if (block == NULL) {
		return IK_SLIDER_ERR_NO_SLIDER;
	}

	/* the dots under the slides are not slides */
	const char *controls = find_text(block, end, "class=\"slider-controls\"");
	const char *limit = controls != NULL ? controls : end;

	static const char marker[] = "class=\"slider-slide ";
	const char *slide_begin = find_text(block, limit, marker);
	size_t found = 0;
	size_t max = cap < IK_SLIDER_MAX_SLIDES ? cap : IK_SLIDER_MAX_SLIDES;

	while (slide_begin != NULL && found < max) {
		const char *next = find_text(slide_begin + sizeof(marker) - 1, limit, marker);
		const char *slide_end = next != NULL ? next : limit;

		if (parse_slide(slide_begin, slide_end, &out[found])) {
			found++;
		}
		slide_begin = next;
	}

	*count = found;
	return found > 0 ? IK_SLIDER_OK : IK_SLIDER_ERR_NO_SLIDES;
}

/* the id of an app card link, "app.php?id=N" with no leading slash as the catalog pages write it */
static int parse_card_id(const char *begin, const char *end, int32_t *id) {
	static const char prefix[] = "app.php?id=";
	size_t prefix_len = sizeof(prefix) - 1;
	int64_t value = 0;

	if ((size_t)(end - begin) <= prefix_len || memcmp(begin, prefix, prefix_len) != 0) {
		return 0;
	}

	begin += prefix_len;
	if (end - begin > 9) {
		return 0;
	}
	for (; begin < end; begin++) {
		if (*begin < '0' || *begin > '9') {
			return 0;
		}
		value = value * 10 + (*begin - '0');
	}

	if (value <= 0) {
		return 0;
	}
	*id = (int32_t)value;
	return 1;
}

static int parse_card(const char *begin, const char *end, ik_collection_item *item) {
	memset(item, 0, sizeof(*item));

	/* <a href="app.php?id=N" title="T" class="top-list-icon"> is the card's picture link, the text link has no class */
	const char *href = begin + sizeof("<a href=\"") - 1;
	const char *href_end = value_end(href, end);
	if (href_end == NULL || !parse_card_id(href, href_end, &item->app_id)) {
		return 0;
	}

	static const char title_attr[] = "\" title=\"";
	if ((size_t)(end - href_end) <= sizeof(title_attr) || memcmp(href_end, title_attr, sizeof(title_attr) - 1) != 0) {
		return 0;
	}
	const char *title = href_end + sizeof(title_attr) - 1;
	const char *title_end = value_end(title, end);
	if (title_end == NULL) {
		return 0;
	}

	static const char class_attr[] = "\" class=\"top-list-icon";
	if ((size_t)(end - title_end) <= sizeof(class_attr) || memcmp(title_end, class_attr, sizeof(class_attr) - 1) != 0) {
		return 0;
	}
	const char *after = title_end + sizeof(class_attr) - 1;
	if (after[0] != '"' && find_text(after, end, " developer-app-icon\">") != after) return 0;
	decode_text(title, title_end, item->title, sizeof(item->title));
	if (item->title[0] == '\0') {
		return 0;
	}

	const char *img = find_text(title_end, end, "<img ");
	if (img == NULL) {
		return 0;
	}
	const char *img_end = memchr(img, '>', (size_t)(end - img));
	const char *src = img_end != NULL ? find_text(img, img_end, "src=\"") : NULL;
	if (src == NULL) {
		return 0;
	}
	src += 5;
	const char *src_end = value_end(src, img_end);
	if (src_end == NULL || !copy_site_url(src, src_end, item->icon_url, sizeof(item->icon_url))) {
		return 0;
	}

	const char *small = find_text(img_end, end, "<small title=\"");
	if (small != NULL) {
		small += sizeof("<small title=\"") - 1;
		const char *small_end = value_end(small, end);
		if (small_end != NULL) {
			decode_text(small, small_end, item->caption, sizeof(item->caption));
		}
	}

	return 1;
}

ik_slider_status ik_collection_parse(const char *html, size_t len,
									 char *name, size_t name_cap,
									 ik_collection_item *out, size_t cap, size_t *count) {
	if (count != NULL) {
		*count = 0;
	}
	if (name != NULL && name_cap > 0) {
		name[0] = '\0';
	}
	if (html == NULL || out == NULL || count == NULL || cap == 0 || name == NULL || name_cap == 0) {
		return IK_SLIDER_ERR_ARGS;
	}
	if (len > IK_SLIDER_HTML_MAX) {
		return IK_SLIDER_ERR_TOO_LARGE;
	}

	const char *end = html + len;
	/* the name is the head of the page title, before " | " */
	const char *title = find_text(html, end, "<title>");
	if (title != NULL) {
		title += sizeof("<title>") - 1;
		const char *title_end = find_text(title, end, "</title>");
		if (title_end != NULL) {
			const char *bar = find_text(title, title_end, " | ");
			const char *name_end = bar != NULL ? bar : title_end;
			trim(&title, &name_end);
			decode_text(title, name_end, name, name_cap);
		}
	}

	/* a card is delimited by its picture link; the text link and the small line follow it inside the same card */
	static const char card_class[] = "\" class=\"top-list-icon";
	static const char anchor[] = "<a href=\"app.php?id=";
	size_t found = 0;
	size_t max = cap < IK_COLLECTION_MAX_ITEMS ? cap : IK_COLLECTION_MAX_ITEMS;

	const char *marker = find_text(html, end, card_class);
	if (marker == NULL) {
		return IK_SLIDER_ERR_NO_SLIDER;
	}

	while (marker != NULL && found < max) {
		/* the anchor opens a little before its class attribute, an unrelated class far from any anchor is ignored */
		const char *start = NULL;
		const char *window = marker - html > 400 ? marker - 400 : html;
		for (const char *cursor = marker; cursor > window;) {
		--cursor;
			if (*cursor == '<' && (size_t)(end - cursor) >= sizeof(anchor) - 1 &&
				memcmp(cursor, anchor, sizeof(anchor) - 1) == 0) {
				start = cursor;
				break;
			}
		}

		const char *next_marker = find_text(marker + sizeof(card_class) - 1, end, card_class);
		if (start != NULL) {
			const char *segment_end = next_marker != NULL ? next_marker : end;
			if (parse_card(start, segment_end, &out[found])) {
				found++;
			}
		}
		marker = next_marker;
	}

	*count = found;
	return found > 0 ? IK_SLIDER_OK : IK_SLIDER_ERR_NO_SLIDES;
}

static const char *following(const char *start, const char *end, const char *key) {
	const char *match = start ? find_text(start, end, key) : NULL;
	return match ? match + strlen(key) : NULL;
}

static int feature_text(const char *start, const char *end, char *out, size_t cap) {
	const char *stop = start ? find_text(start, end, "<") : NULL;
	if (!stop) return 0;
	trim(&start, &stop);
	if (start == stop || (size_t)(stop - start) >= cap) return 0;
	decode_text(start, stop, out, cap);
	return out[0] != 0;
}

size_t ik_features(const char *html, size_t len, int developers, ik_feature *out, size_t cap) {
	if (!html || !out || len > IK_SLIDER_HTML_MAX) return 0;
	const char *key = developers ? "class=\"app top-app developer-item-top\"" : "class=\"user-bundle\"";
	const char *end = html + len;
	const char *next = find_text(html, end, key);
	size_t count = 0;
	while (next && count < cap) {
		const char *start = next + strlen(key);
		next = find_text(start, end, key);
		const char *stop = next ? next : end;
		if (stop - start > 4096) stop = start + 4096;
		ik_feature entry = {0};
		const char *link = following(start, stop, "href=\"");
		const char *finish = link ? value_end(link, stop) : NULL;
		if (!finish) continue;
		if (developers) {
			const char *name = following(link, finish, "catalog.php?author=");
			if (!name || name == finish || (size_t)(finish - name) >= sizeof(entry.title)) continue;
			decode_text(name, finish, entry.title, sizeof(entry.title));
			const char *line = following(finish, stop, "class=\"developer-apps-count\">");
			if (!feature_text(line, stop, entry.subtitle, sizeof(entry.subtitle))) continue;
		} else {
			if (!parse_collection_id(link, finish, &entry.collection_id)) continue;
			const char *title = following(finish, stop, "class=\"user-bundle-title\">");
			if (!feature_text(title, stop, entry.title, sizeof(entry.title))) continue;
		}
		const char *src = following(finish, stop, "src=\"");
		const char *last = src ? value_end(src, stop) : NULL;
		if (!last) continue;
		if (find_text(src, last, "//iklassika.ru/") == src) {
			if ((size_t)(last - src) >= sizeof(entry.image) - 6) continue;
			char url[IK_SLIDER_URL_MAX] = "https:";
			memcpy(url + 6, src, last - src);
			if (!copy_site_url(url, url + 6 + (last - src), entry.image, sizeof(entry.image))) continue;
		} else if (!copy_site_url(src, last, entry.image, sizeof(entry.image))) continue;
		out[count++] = entry;
	}
	return count;
}

int ik_profile_stats(const char *html, size_t len, char values[3][32]) {
	if (!html || !values || len > IK_SLIDER_HTML_MAX) return 0;
	const char *end = html + len;
	const char *cursor = following(html, end, "developer-app-info\"");
	for (int i = 0; i < 3; i++) {
		cursor = following(cursor, end, "<h2>");
		if (!feature_text(cursor, end, values[i], 32)) return 0;
	}
	return 1;
}

static void parse_download(const char *begin, const char *end, ik_app_page *page) {
	const char *url = following(begin, end, "onclick=\"handleDownload('");
	if (!url || end - url < 9 || memcmp(url, "https://", 8)) return;
	const char *stop = memchr(url, '\'', end - url);
	if (!stop || (size_t)(stop - url) >= sizeof(page->download)) return;
	for (const char *c = url; c < stop; c++) {
		if ((unsigned char)*c <= 32 || *c == '\\' || *c == '"' || *c == '<' || *c == '>') return;
	}
	if (end - stop < 4 || memcmp(stop, "', ", 3)) return;
	const char *cursor = stop + 3;
	int32_t identifier = 0;
	while (cursor < end && *cursor >= '0' && *cursor <= '9') {
		int digit = *cursor++ - '0';
		if (identifier > (INT32_MAX - digit) / 10) return;
		identifier = identifier * 10 + digit;
	}
	if (!identifier || find_text(cursor, end, ", false, this)\"") != cursor) return;
	page->download_id = identifier;
	decode_text(url, stop, page->download, sizeof(page->download));
}

int ik_app_page_parse(const char *html, size_t len, ik_app_page *page) {
	if (!html || !page || len > IK_SLIDER_HTML_MAX) return 0;
	memset(page, 0, sizeof(*page));
	const char *end = html + len;
	const char *json = following(html, end, "<script type=\"application/ld+json\">");
	const char *close = json ? find_text(json, end, "</script>") : NULL;
	if (!close || close == json || close - json > 65536) return 0;
	page->json_offset = (size_t)(json - html);
	page->json_length = (size_t)(close - json);

	const char *ios = following(close, end, "<span>iOS: ");
	if (ios) {
		const char *stop = ios;
		while (stop < end && ((*stop >= '0' && *stop <= '9') || *stop == '.')) stop++;
		if ((size_t)(stop - ios) < sizeof(page->ios)) memcpy(page->ios, ios, stop - ios);
		const char *finish = find_text(stop, end, "</span>");
		if (finish && finish - stop < 256 && page->ios[0]) {
			trim(&stop, &finish);
			const char *marker = following(stop, finish, "· 64-bit");
			if (marker && marker - stop == sizeof("· 64-bit") - 1) {
				trim(&marker, &finish);
				page->supports_64_bit = marker == finish || find_text(marker, finish, "·") == marker;
			}
		}
	}

	const char *gallery = following(close, end, "id=\"screenshot-gallery\">");
	const char *heading = find_text(close, end, "<h1>");
	if (heading) {
		const char *limit = gallery ? gallery : end;
		if (heading < limit) {
			const char *buttons = find_text(heading, limit, "class=\"app-buttons-m\"");
			if (buttons) parse_download(buttons, limit, page);
			const char *author = following(heading, buttons ? buttons : limit, "Добавил:");
			const char *finish = author ? find_text(author, limit, "</span>") : NULL;
			if (finish && finish - author < 256) {
				trim(&author, &finish);
				decode_text(author, finish, page->author, sizeof(page->author));
			}
		}
	}
	if (!gallery) return 1;
	const char *section = find_text(gallery, end, "<div class=\"grid-m-12\">");
	if (!section) return 1;
	const char *cursor = gallery;
	while (page->count < 3 && (cursor = following(cursor, section, "<img src=\""))) {
		const char *stop = value_end(cursor, section);
		if (!stop) break;
		if (copy_site_url(cursor, stop, page->screenshots[page->count], IK_SLIDER_URL_MAX)) page->count++;
		cursor = stop + 1;
	}

	const char *text = following(section, end, "<p>");
	const char *stop = text ? find_text(text, end, "</p>") : NULL;
	if (stop && stop - text < 16384) {
		char plain[16384];
		size_t used = 0;
		while (text < stop) {
			if (*text != '<') {
				plain[used++] = *text++;
				continue;
			}
			const char *tag = memchr(text, '>', stop - text);
			if (!tag) return 1;
			if (tag - text >= 3 && !memcmp(text, "<br", 3)) plain[used++] = '\n';
			text = tag + 1;
		}
		decode_text(plain, plain + used, page->description, sizeof(page->description));
	}
	return 1;
}

/* banner and avatar names contain cyrillic, so only the site prefix and markup characters are checked */
static int copy_image_url(const char *begin, const char *end, char *out, size_t cap) {
	size_t len = (size_t)(end - begin);
	size_t prefix_len = sizeof(SITE_PREFIX) - 1;

	out[0] = '\0';
	if (len <= prefix_len || len + 1 > cap || memcmp(begin, SITE_PREFIX, prefix_len) != 0) {
		return 0;
	}
	for (size_t i = 0; i < len; i++) {
		unsigned char c = (unsigned char)begin[i];
		if (c < 0x20 || c == 0x7F || c == '<' || c == '>' || c == '\\' || c == '"') {
			return 0;
		}
	}
	memcpy(out, begin, len);
	out[len] = '\0';
	return 1;
}

static void attribute_image(const char *start, const char *end, const char *key, char *out, size_t cap) {
	const char *src = following(following(start, end, key), end, "src=\"");
	const char *stop = src ? value_end(src, end) : NULL;
	if (stop) copy_image_url(src, stop, out, cap);
}

static int blank(char c) {
	return c == ' ' || c == '\n' || c == '\r' || c == '\t';
}

/* copy one caption word, the page wraps long captions over several lines */
static void caption_value(const char *begin, const char *end, char *out, size_t cap) {
	size_t used = 0;
	while (begin < end && blank(*begin)) begin++;
	while (begin < end && !blank(*begin) && used + 1 < cap) out[used++] = *begin++;
	out[used] = '\0';
}

static void parse_caption(const char *begin, const char *end, ik_card *card) {
	static const char version[] = "Версия";
	while (begin < end) {
		const char *dot = find_text(begin, end, "·");
		const char *stop = dot ? dot : end;
		while (begin < stop && blank(*begin)) begin++;
		if ((size_t)(stop - begin) > sizeof(version) - 1 && !memcmp(begin, version, sizeof(version) - 1)) {
			caption_value(begin + sizeof(version) - 1, stop, card->version, sizeof(card->version));
		} else if (stop - begin > 3 && !memcmp(begin, "iOS", 3)) {
			caption_value(begin + 3, stop, card->ios, sizeof(card->ios));
		} else if (begin < stop && *begin >= '0' && *begin <= '9' && !card->version[0]) {
			caption_value(begin, stop, card->version, sizeof(card->version));
		}
		begin = dot ? dot + strlen("·") : end;
	}
}

static void parse_downloads(const char *start, const char *end, ik_card *card) {
	const char *cursor = start;
	while ((cursor = following(cursor, end, "<small>"))) {
		const char *digit = cursor;
		int32_t value = 0;
		while (digit < end && blank(*digit)) digit++;
		while (digit < end && *digit >= '0' && *digit <= '9' && value < 100000000) value = value * 10 + (*digit++ - '0');
		while (digit < end && blank(*digit)) digit++;
		if (value && (size_t)(end - digit) >= strlen("скачиваний") && !memcmp(digit, "скачиваний", strlen("скачиваний"))) {
			card->downloads = value;
			return;
		}
	}
}

static int parse_site_card(const char *start, const char *end, ik_card *card) {
	memset(card, 0, sizeof(*card));
	const char *id = following(start, end, "href=\"app.php?id=");
	const char *cursor = id;
	int64_t value = 0;
	while (cursor && cursor < end && *cursor >= '0' && *cursor <= '9' && value <= INT32_MAX) {
		value = value * 10 + (*cursor++ - '0');
	}
	if (!cursor || cursor == id || cursor >= end || *cursor != '"' || value <= 0 || value > INT32_MAX) return 0;
	card->app_id = (int32_t)value;

	const char *title = following(cursor, end, "title=\"");
	const char *title_end = title ? value_end(title, end) : NULL;
	if (!title_end) return 0;
	decode_text(title, title_end, card->title, sizeof(card->title));
	if (!card->title[0]) return 0;

	attribute_image(title_end, end, "class=\"icon\">", card->icon, sizeof(card->icon));
	attribute_image(title_end, end, "class=\"banner-image\"", card->banner, sizeof(card->banner));

	const char *small = title_end;
	while ((small = following(small, end, "<small title=\""))) {
		const char *stop = value_end(small, end);
		if (!stop) break;
		parse_caption(small, stop, card);
	}
	parse_downloads(title_end, end, card);
	return 1;
}

size_t ik_site_cards(const char *html, size_t len, const char *begin_marker, const char *end_marker,
					 ik_card *out, size_t cap, int *found) {
	if (found) *found = 0;
	if (!html || !begin_marker || !end_marker || !out || !found || len > IK_SLIDER_HTML_MAX) return 0;
	const char *end = html + len;
	const char *section = following(html, end, begin_marker);
	if (!section) return 0;
	*found = 1;
	const char *limit = find_text(section, end, end_marker);
	if (limit) end = limit;

	static const char key[] = "<div class=\"app ";
	const char *next = find_text(section, end, key);
	size_t count = 0;
	while (next && count < cap) {
		const char *start = next + sizeof(key) - 1;
		next = find_text(start, end, key);
		if (parse_site_card(start, next ? next : end, &out[count])) count++;
	}
	return count;
}

size_t ik_site_options(const char *html, size_t len, int versions, char (*out)[IK_SITE_CATEGORY_MAX], size_t cap) {
	if (!html || !out || len > IK_SLIDER_HTML_MAX) return 0;
	const char *end = html + len;
	const char *cursor = following(html, end, versions ? "<select name=\"ios_version\"" : "<select name=\"category\"");
	const char *limit = cursor ? find_text(cursor, end, "</select>") : NULL;
	size_t count = 0;
	while (limit && count < cap && (cursor = following(cursor, limit, "<option value=\""))) {
		const char *stop = value_end(cursor, limit);
		if (!stop) break;
		if (stop > cursor && (size_t)(stop - cursor) < IK_SITE_CATEGORY_MAX) {
			decode_text(cursor, stop, out[count++], IK_SITE_CATEGORY_MAX);
		}
		cursor = stop + 1;
	}
	return count;
}

const char *ik_site_comment(const char *cursor, const char *end, ik_comment *out) {
	if (!cursor || !end || !out || cursor >= end) return NULL;
	static const char key[] = "class=\"grid-m-12 comment";
	for (const char *start = following(cursor, end, key); start; start = following(start, end, key)) {
		const char *next = find_text(start, end, key);
		const char *stop = next ? next : end;
		memset(out, 0, sizeof(*out));

		const char *id = following(start, stop, "id=\"edit-comment-");
		while (id && id < stop && *id >= '0' && *id <= '9' && out->identifier < INT32_MAX) {
			out->identifier = out->identifier * 10 + (*id++ - '0');
		}
		const char *text = following(id, stop, ">");
		const char *text_end = text ? find_text(text, stop, "</textarea>") : NULL;
		const char *login = following(start, stop, "<h4>");
		if (!out->identifier || !text_end || !feature_text(login, stop, out->login, sizeof(out->login))) continue;
		decode_text(text, text_end, out->text, sizeof(out->text));
		if (!out->text[0]) continue;
		feature_text(following(text_end, stop, "<small>"), stop, out->date, sizeof(out->date));
		attribute_image(start, stop, "class=\"user-avatar\">", out->avatar, sizeof(out->avatar));
		return stop;
	}
	return NULL;
}
