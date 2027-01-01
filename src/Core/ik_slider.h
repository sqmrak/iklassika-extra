#ifndef IK_SLIDER_H
#define IK_SLIDER_H

#include <stddef.h>
#include <stdint.h>

/* everything shown by the app is read from the html of iklassika.ru */

#define IK_SLIDER_MAX_SLIDES 12
#define IK_SLIDER_URL_MAX 512
#define IK_SLIDER_TITLE_MAX 128
#define IK_SLIDER_BUTTON_MAX 32
#define IK_SLIDER_HTML_MAX (4u * 1024u * 1024u)

typedef enum {
	IK_SLIDER_OK = 0,
	IK_SLIDER_ERR_ARGS,
	IK_SLIDER_ERR_TOO_LARGE,
	IK_SLIDER_ERR_NO_SLIDER,
	IK_SLIDER_ERR_NO_SLIDES
} ik_slider_status;

typedef enum {
	IK_SLIDE_MEDIA_BANNER = 0,
	IK_SLIDE_MEDIA_CASCADE,
	IK_SLIDE_MEDIA_MATRIX
} ik_slide_media;

typedef enum {
	IK_SLIDE_LINK_NONE = 0,
	IK_SLIDE_LINK_APP,
	IK_SLIDE_LINK_APPS_OF_THE_DAY,
	IK_SLIDE_LINK_GAMES_OF_THE_DAY,
	IK_SLIDE_LINK_COLLECTION
} ik_slide_link;

typedef struct {
	char title[IK_SLIDER_TITLE_MAX];
	char button_title[IK_SLIDER_BUTTON_MAX];
	char media_url[IK_SLIDER_URL_MAX];
	/* empty when the slide has a plain gradient instead of a blurred picture */
	char background_url[IK_SLIDER_URL_MAX];
	int32_t media;
	int32_t link;
	int32_t app_id;
	int64_t collection_id;
} ik_slide;

/* html need not end in NUL. write at most cap slides and set count on every return. unsupported links become IK_SLIDE_LINK_NONE */
ik_slider_status ik_slider_parse(const char *html, size_t len, ik_slide *out, size_t cap, size_t *count);

/* a collection page (catalog.php?collection=N) lists its apps as cards in the html */

#define IK_COLLECTION_MAX_ITEMS 200
#define IK_COLLECTION_CAPTION_MAX 64

typedef struct {
	char title[IK_SLIDER_TITLE_MAX];
	char icon_url[IK_SLIDER_URL_MAX];
	/* the caption can contain a version, an ios requirement or both */
	char caption[IK_COLLECTION_CAPTION_MAX];
	int32_t app_id;
} ik_collection_item;

/* skip cards without a title or an icon hosted by iklassika.ru */
ik_slider_status ik_collection_parse(const char *html, size_t len,
									 char *name, size_t name_cap,
									 ik_collection_item *out, size_t cap, size_t *count);

typedef struct {
	char title[IK_SLIDER_TITLE_MAX];
	char image[IK_SLIDER_URL_MAX];
	char subtitle[IK_COLLECTION_CAPTION_MAX];
	int64_t collection_id;
} ik_feature;

size_t ik_features(const char *html, size_t len, int developers, ik_feature *out, size_t cap);
int ik_profile_stats(const char *html, size_t len, char values[3][32]);

typedef struct {
	size_t json_offset, json_length, count;
	int supports_64_bit;
	char screenshots[3][IK_SLIDER_URL_MAX];
	char ios[32];
	char author[128];
	char download[2048];
	int32_t download_id;
	char description[16384];
} ik_app_page;

int ik_app_page_parse(const char *html, size_t len, ik_app_page *page);

#define IK_SITE_CATEGORY_MAX 64

typedef struct {
	char title[IK_SLIDER_TITLE_MAX];
	char icon[IK_SLIDER_URL_MAX];
	char banner[IK_SLIDER_URL_MAX];
	char version[IK_COLLECTION_CAPTION_MAX];
	char ios[32];
	int32_t app_id;
	int32_t downloads;
} ik_card;

/* cards between the begin marker and the first end marker after it. found tells an empty section from a foreign page */
size_t ik_site_cards(const char *html, size_t len, const char *begin_marker, const char *end_marker,
					 ik_card *out, size_t cap, int *found);

size_t ik_site_options(const char *html, size_t len, int versions, char (*out)[IK_SITE_CATEGORY_MAX], size_t cap);

typedef struct {
	int64_t identifier;
	char login[128];
	char avatar[IK_SLIDER_URL_MAX];
	char date[32];
	char text[8192];
} ik_comment;

/* read the first comment at or after cursor, return where to continue or NULL when none is left */
const char *ik_site_comment(const char *cursor, const char *end, ik_comment *out);

#endif
