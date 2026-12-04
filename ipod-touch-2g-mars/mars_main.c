#include <stdint.h>
#include <stddef.h>

/* libc declarations */
int printf(const char *, ...);
int snprintf(char *, size_t, const char *, ...);
void *memset(void *, int, size_t);
void *memcpy(void *, const void *, size_t);
void *malloc(size_t);
void free(void *);
int strcmp(const char *, const char *);
int strncmp(const char *, const char *, size_t);
char *strstr(const char *, const char *);
char *strchr(const char *, int);
char *strncpy(char *, const char *, size_t);
size_t strlen(const char *);
int atoi(const char *);
long atol(const char *);
double atof(const char *);
long strtol(const char *, char **, int);
int rand(void);
void srand(unsigned int);
unsigned int time(void *);
unsigned int sleep(unsigned int);
void exit(int);
int rename(const char *, const char *);
int unlink(const char *);
typedef void FILE;
FILE *fopen(const char *, const char *);
size_t fwrite(const void *, size_t, size_t, FILE *);
int fclose(FILE *);
void *dlopen(const char *, int);
void *dlsym(void *, const char *);

/* Objective-C runtime declarations */
typedef void *id;
typedef void *SEL;
typedef void *Class;
typedef void (*IMP)(void);

Class objc_getClass(const char *name);
SEL sel_registerName(const char *str);
id objc_msgSend(id self, SEL op, ...);
void objc_msgSend_stret(void *stretAddr, id self, SEL op, ...);
Class objc_allocateClassPair(Class superclass, const char *name, size_t extraBytes);
int class_addMethod(Class cls, SEL name, IMP imp, const char *types);
void objc_registerClassPair(Class cls);

/* Structs */
typedef struct { float x, y, w, h; } CGRect;
typedef struct { float w, h; } CGSize;
typedef struct {
    int64_t value;
    int32_t timescale;
    uint32_t flags;
    int64_t epoch;
} CMTime;

/* Macros for Objective-C messaging */
#define CLS(n) objc_getClass(n)
#define SEL(n) sel_registerName(n)
#define MSG0(r, s) ((id(*)(id, SEL))objc_msgSend)((id)(r), SEL(s))
#define MSG1(r, s, a1) ((id(*)(id, SEL, id))objc_msgSend)((id)(r), SEL(s), (id)(a1))
#define MSG2(r, s, a1, a2) ((id(*)(id, SEL, id, id))objc_msgSend)((id)(r), SEL(s), (id)(a1), (id)(a2))
#define MSG3(r, s, a1, a2, a3) ((id(*)(id, SEL, id, id, id))objc_msgSend)((id)(r), SEL(s), (id)(a1), (id)(a2), (id)(a3))
#define MSG_INT(r, s, v) ((void(*)(id, SEL, int))objc_msgSend)((id)(r), SEL(s), (int)(v))
#define MSG_INT2(r, s, v1, v2) ((void(*)(id, SEL, int, int))objc_msgSend)((id)(r), SEL(s), (int)(v1), (int)(v2))
#define MSG_FLT(r, s, v) ((void(*)(id, SEL, float))objc_msgSend)((id)(r), SEL(s), (float)(v))
#define MSG_RECT(r, s, rect) ((id(*)(id, SEL, CGRect))objc_msgSend)((id)(r), SEL(s), rect)
#define MSG_SETRECT(r, s, rect) ((void(*)(id, SEL, CGRect))objc_msgSend)((id)(r), SEL(s), rect)
#define MSG_RGBA(r, s, f1, f2, f3, f4) ((id(*)(id, SEL, float, float, float, float))objc_msgSend)((id)(r), SEL(s), f1, f2, f3, f4)
#define MSG_CSTR(r, s) ((const char *(*)(id, SEL))objc_msgSend)((id)(r), SEL(s))
#define COUNT(a) ((a) ? ((int(*)(id, SEL))objc_msgSend)((id)(a), SEL("count")) : 0)
#define OBJ_AT(a, i) ((id(*)(id, SEL, int))objc_msgSend)((id)(a), SEL("objectAtIndex:"), (int)(i))
#define DICT_GET(d, k) ((d) ? MSG1((d), "objectForKey:", nsstr(k)) : 0)
#define DICT_SET(d, k, v) do { if ((d) && (v)) MSG2((d), "setObject:forKey:", (v), nsstr(k)); } while (0)

static id nsstr(const char *cstr) {
    if (!cstr) cstr = "";
    id s = ((id(*)(id, SEL, const char *))objc_msgSend)(CLS("NSString"), SEL("stringWithUTF8String:"), cstr);
    return s ? s : ((id(*)(id, SEL, const char *))objc_msgSend)(CLS("NSString"), SEL("stringWithCString:"), "");
}

static const char *cstr_from(id ns) {
    if (!ns) return "";
    if (((int(*)(id, SEL, SEL))objc_msgSend)(ns, SEL("respondsToSelector:"), SEL("UTF8String"))) {
        const char *c = MSG_CSTR(ns, "UTF8String");
        return c ? c : "";
    }
    id desc = MSG0(ns, "description");
    const char *c = desc ? MSG_CSTR(desc, "UTF8String") : "";
    return c ? c : "";
}

/* ─── Fast Native C JSON Parser -> Foundation Objects ────────────────────── */
static void skip_ws(const char **p) {
    while (**p == ' ' || **p == '\t' || **p == '\n' || **p == '\r') (*p)++;
}

static id parse_json_value(const char **p);

static id parse_json_string(const char **p) {
    if (**p != '"') return 0;
    (*p)++;
    size_t cap = 256, len = 0;
    char *buf = (char *)malloc(cap);
    if (!buf) return nsstr("");

    while (**p && **p != '"') {
        if (len + 8 >= cap) {
            cap *= 2;
            char *nb = (char *)malloc(cap);
            if (!nb) { free(buf); return nsstr(""); }
            memcpy(nb, buf, len);
            free(buf);
            buf = nb;
        }
        if (**p == '\\') {
            (*p)++;
            char c = **p;
            if (!c) break;
            if (c == 'n') buf[len++] = '\n';
            else if (c == 'r') buf[len++] = '\r';
            else if (c == 't') buf[len++] = '\t';
            else if (c == '"' || c == '\\' || c == '/') buf[len++] = c;
            else if (c == 'u') {
                (*p)++;
                unsigned int code = 0;
                for (int k = 0; k < 4 && **p; k++, (*p)++) {
                    char h = **p;
                    code <<= 4;
                    if (h >= '0' && h <= '9') code |= (h - '0');
                    else if (h >= 'a' && h <= 'f') code |= (h - 'a' + 10);
                    else if (h >= 'A' && h <= 'F') code |= (h - 'A' + 10);
                }
                (*p)--;
                if (code < 0x80) {
                    buf[len++] = (char)code;
                } else if (code < 0x800) {
                    buf[len++] = (char)(0xC0 | (code >> 6));
                    buf[len++] = (char)(0x80 | (code & 0x3F));
                } else {
                    buf[len++] = (char)(0xE0 | (code >> 12));
                    buf[len++] = (char)(0x80 | ((code >> 6) & 0x3F));
                    buf[len++] = (char)(0x80 | (code & 0x3F));
                }
            } else {
                buf[len++] = c;
            }
            (*p)++;
        } else {
            buf[len++] = *(*p)++;
        }
    }
    if (**p == '"') (*p)++;
    buf[len] = '\0';
    id res = nsstr(buf);
    free(buf);
    return res;
}

static id parse_json_value(const char **p) {
    skip_ws(p);
    char c = **p;
    if (!c) return 0;
    if (c == '"') return parse_json_string(p);
    if (c == '[') {
        (*p)++;
        id arr = MSG0(CLS("NSMutableArray"), "array");
        skip_ws(p);
        if (**p == ']') { (*p)++; return arr; }
        while (**p) {
            id val = parse_json_value(p);
            if (val) MSG1(arr, "addObject:", val);
            skip_ws(p);
            if (**p == ',') { (*p)++; continue; }
            if (**p == ']') { (*p)++; break; }
            break;
        }
        return arr;
    }
    if (c == '{') {
        (*p)++;
        id dict = MSG0(CLS("NSMutableDictionary"), "dictionary");
        skip_ws(p);
        if (**p == '}') { (*p)++; return dict; }
        while (**p) {
            skip_ws(p);
            id key = parse_json_string(p);
            skip_ws(p);
            if (**p == ':') (*p)++;
            id val = parse_json_value(p);
            if (key && val) MSG2(dict, "setObject:forKey:", val, key);
            skip_ws(p);
            if (**p == ',') { (*p)++; continue; }
            if (**p == '}') { (*p)++; break; }
            break;
        }
        return dict;
    }
    if (strncmp(*p, "true", 4) == 0) { *p += 4; return nsstr("1"); }
    if (strncmp(*p, "false", 5) == 0) { *p += 5; return nsstr("0"); }
    if (strncmp(*p, "null", 4) == 0) { *p += 4; return 0; }
    if ((c >= '0' && c <= '9') || c == '-') {
        char numBuf[64];
        int i = 0;
        while (**p && ((**p >= '0' && **p <= '9') || **p == '.' || **p == '-' || **p == '+' || **p == 'e' || **p == 'E')) {
            if (i < 62) numBuf[i++] = **p;
            (*p)++;
        }
        numBuf[i] = '\0';
        return nsstr(numBuf);
    }
    (*p)++;
    return 0;
}

static id parse_json_bytes(const char *json) {
    if (!json) return 0;
    const char *p = json;
    return parse_json_value(&p);
}

static void json_escape_str(const char *src, char *dst, size_t maxLen) {
    if (!src || maxLen == 0) {
        if (maxLen > 0) dst[0] = '\0';
        return;
    }
    size_t j = 0;
    for (size_t i = 0; src[i] && j + 3 < maxLen; i++) {
        unsigned char c = (unsigned char)src[i];
        if (c == '"' || c == '\\') {
            dst[j++] = '\\';
            dst[j++] = (char)c;
        } else if (c == '\n' || c == '\r' || c == '\t') {
            dst[j++] = ' ';
        } else if (c >= 0x20) {
            dst[j++] = (char)c;
        }
    }
    dst[j] = '\0';
}

/* ─── Global App State ───────────────────────────────────────────────────── */
static double (*pCMTimeGetSeconds)(CMTime) = 0;
static CMTime (*pCMTimeMakeWithSeconds)(double, int32_t) = 0;
static int (*pUIApplicationMain)(int, char **, id, id) = 0;
static int (*pAudioSessionInitialize)(void *, void *, void *, void *) = 0;
static int (*pAudioSessionSetProperty)(uint32_t, uint32_t, const void *) = 0;
static int (*pAudioSessionSetActive)(int) = 0;
static int g_bgTask = 0;

static id g_delegate = 0;
static id g_window = 0;
static id g_statusBtn = 0;
static id g_subBar = 0;
static id g_searchField = 0;
static id g_tableView = 0;
static id g_npTitleLbl = 0;
static id g_npArtistLbl = 0;
static id g_playBtn = 0;
static id g_slider = 0;
static id g_timeLbl = 0;
static id g_tabBtns[5] = {0, 0, 0, 0, 0};
static id g_catBtns[4] = {0, 0, 0, 0};
static id g_serverDownloads = 0;
static id g_activeIpodDownloads = 0;
static int g_dlPollCounter = 0;

static int (*p_socket)(int, int, int) = 0;
static int (*p_connect)(int, const void *, uint32_t) = 0;
static long (*p_send)(int, const void *, size_t, int) = 0;
static long (*p_recv)(int, void *, size_t, int) = 0;
static int (*p_close)(int) = 0;
static uint32_t (*p_inet_addr)(const char *) = 0;

/* Colors */
static id col_bgBlack = 0;
static id col_bgHeader = 0;
static id col_bgCard = 0;
static id col_bgActive = 0;
static id col_pink = 0;
static id col_cyan = 0;
static id col_green = 0;
static id col_white = 0;
static id col_subText = 0;
static id col_sep = 0;

/* Data */
static int g_currentTab = 0;  /* 0=Lib, 1=Playlists, 2=Offline, 3=Buscar/DL */
static int g_searchMode = 0;  /* 0=Audios, 1=Podcasts, 2=Livros, 3=Fila(DL) */
static int g_isOnline = 0;
static int g_isSearching = 0;
static int g_pollActive = 0;
static id g_serverUrl = 0;
static id g_library = 0;          /* NSMutableArray of track dicts */
static id g_playlists = 0;        /* NSMutableArray of playlist dicts */
static id g_playlistTracks = 0;   /* NSMutableDictionary: pid -> NSArray of track dicts */
static id g_selectedPlaylist = 0; /* NSDictionary or 0 */
static id g_searchResults = 0;    /* NSMutableArray of search result dicts */
static id g_displayRows = 0;      /* NSMutableArray of currently visible row dicts */
static id g_filterText = 0;       /* NSString for Tab 0 */
static id g_lastSearchQuery = 0;  /* NSString for Tab 3 */
static id g_offlineSet = 0;       /* NSMutableSet of track IDs */
static id g_downloadingSet = 0;   /* NSMutableSet of track IDs */
static id g_serverQueuedSet = 0;  /* NSMutableSet of source_urls/IDs queued on Mars */
static id g_autoOfflineTitles = 0;/* NSMutableSet of titles to auto-download to iPod */
static id g_docsOfflineDir = 0;
static id g_bundleOfflineDir = 0;
static id g_userLibPlistPath = 0;

/* Playback */
static id g_player = 0;
static id g_queue = 0;
static int g_queueIndex = -1;
static id g_currentTrack = 0;
static int g_isPlaying = 0;
static int g_isSeeking = 0;
static double g_curSec = 0.0;
static double g_durSec = 0.0;

/* Forward declarations */
static void rebuild_display_rows(void);
static void build_subbar_for_tab(void);
static void update_player_ui(void);
static void update_status_badge(void);
static void trigger_download_item(id item);
static void trigger_server_download(id item);
static void show_track_options_sheet(id item);
static void show_edit_modal(id track);
static void dismiss_edit_modal(void);
static void remove_track_offline(id track);
static void delete_track_from_server(id track);
static void remove_track_from_current_playlist(id track);
static void play_track_item(id item);
static int http_put_json(const char *urlStr, const char *jsonBody);
static int http_delete(const char *urlStr);
static void delegate_bgRefreshDownloadsTab(id self, SEL _cmd, id unused);
static void delegate_onDownloadsRefreshed(id self, SEL _cmd, id downloadsList);
static void delegate_onRefreshDownloadsPressed(id self, SEL _cmd, id sender);
static void delegate_onIpodDlAdded(id self, SEL _cmd, id dlInfo);
static void delegate_onIpodDlProgress(id self, SEL _cmd, id dlInfo);
static void delegate_onIpodDlRemoved(id self, SEL _cmd, id dlInfo);

/* Track Action Sheet & Edit Modal */
static id g_activeActionTrack = 0;
static int g_actionSheetPlayIdx = -1;
static int g_actionSheetEditIdx = -1;
static int g_actionSheetToggleOfflineIdx = -1;
static int g_actionSheetRemovePlaylistIdx = -1;
static int g_actionSheetDeleteServerIdx = -1;
static int g_actionSheetCancelIdx = -1;

static id g_editOverlay = 0;
static id g_editTitleField = 0;
static id g_editArtistField = 0;

static int file_exists(id path) {
    if (!path) return 0;
    id fm = MSG0(CLS("NSFileManager"), "defaultManager");
    return ((int(*)(id, SEL, id))objc_msgSend)(fm, SEL("fileExistsAtPath:"), path);
}

static void save_user_library_cache(void) {
    if (g_library && g_userLibPlistPath && COUNT(g_library) > 0) {
        ((int(*)(id, SEL, id, int))objc_msgSend)(
            g_library, SEL("writeToFile:atomically:"), g_userLibPlistPath, 1);
    }
}

static void ensure_track_in_library(id item) {
    if (!item || !g_library) return;
    id tid = DICT_GET(item, "id");
    if (!tid) return;
    const char *tidStr = cstr_from(tid);
    if (!tidStr[0]) return;

    int n = COUNT(g_library);
    for (int i = 0; i < n; i++) {
        id existing = OBJ_AT(g_library, i);
        id eid = DICT_GET(existing, "id");
        if (eid && strcmp(cstr_from(eid), tidStr) == 0) {
            return;
        }
    }
    id copy = MSG0(CLS("NSMutableDictionary"), "dictionary");
    DICT_SET(copy, "id", tid);
    DICT_SET(copy, "title", DICT_GET(item, "title") ? DICT_GET(item, "title") : nsstr("Faixa Mars"));
    DICT_SET(copy, "artist", DICT_GET(item, "artist") ? DICT_GET(item, "artist") : nsstr("Mars"));
    if (DICT_GET(item, "duration")) DICT_SET(copy, "duration", DICT_GET(item, "duration"));
    if (DICT_GET(item, "source_url")) DICT_SET(copy, "source_url", DICT_GET(item, "source_url"));
    if (DICT_GET(item, "direct_mp3")) DICT_SET(copy, "direct_mp3", DICT_GET(item, "direct_mp3"));
    ((void(*)(id, SEL, id, int))objc_msgSend)(g_library, SEL("insertObject:atIndex:"), copy, 0);
    save_user_library_cache();
}

static void refresh_offline_set(void) {
    MSG0(g_offlineSet, "removeAllObjects");
    id fm = MSG0(CLS("NSFileManager"), "defaultManager");
    id dirs[2] = { g_bundleOfflineDir, g_docsOfflineDir };
    for (int d = 0; d < 2; d++) {
        if (!dirs[d]) continue;
        id arr = MSG2(fm, "contentsOfDirectoryAtPath:error:", dirs[d], 0);
        int n = COUNT(arr);
        for (int i = 0; i < n; i++) {
            id fn = OBJ_AT(arr, i);
            const char *c = cstr_from(fn);
            if (c && strstr(c, ".mp3")) {
                id base = MSG0(fn, "stringByDeletingPathExtension");
                if (base) MSG1(g_offlineSet, "addObject:", base);
            }
        }
    }
}

static int is_track_offline(id tid) {
    if (!tid || !g_offlineSet) return 0;
    return ((int(*)(id, SEL, id))objc_msgSend)(g_offlineSet, SEL("containsObject:"), tid);
}

static int is_track_downloading(id tid) {
    if (!tid || !g_downloadingSet) return 0;
    return ((int(*)(id, SEL, id))objc_msgSend)(g_downloadingSet, SEL("containsObject:"), tid);
}

static int is_server_queued(id key) {
    if (!key || !g_serverQueuedSet) return 0;
    return ((int(*)(id, SEL, id))objc_msgSend)(g_serverQueuedSet, SEL("containsObject:"), key);
}

static int g_audioSessionInited = 0;

static void setup_audio_session(void) {
    if (!g_audioSessionInited && pAudioSessionInitialize) {
        pAudioSessionInitialize(0, 0, 0, 0);
        g_audioSessionInited = 1;
    }
    if (pAudioSessionSetProperty) {
        /* kAudioSessionCategory_MediaPlayback = 'medi' = 0x6d656469 */
        uint32_t cat = 0x6d656469;
        /* kAudioSessionProperty_AudioCategory = 'acat' = 0x61636174 */
        pAudioSessionSetProperty(0x61636174, sizeof(cat), &cat);
        /* kAudioSessionProperty_OverrideCategoryMixWithOthers = 'cmix' = 0 */
        uint32_t mix = 0;
        pAudioSessionSetProperty(0x636d6978, sizeof(mix), &mix);
    }
    if (pAudioSessionSetActive) {
        pAudioSessionSetActive(1);
    }
    id session = MSG0(CLS("AVAudioSession"), "sharedInstance");
    if (session) {
        MSG2(session, "setCategory:error:", nsstr("AVAudioSessionCategoryPlayback"), 0);
        ((int(*)(id, SEL, int, id))objc_msgSend)(session, SEL("setActive:error:"), 1, 0);
    }
}

static void delegate_didEnterBackground(id self, SEL _cmd, id app) {
    setup_audio_session();
    if (((int(*)(id, SEL, SEL))objc_msgSend)(app, SEL("respondsToSelector:"), SEL("beginBackgroundTaskWithExpirationHandler:"))) {
        g_bgTask = ((int(*)(id, SEL, id))objc_msgSend)(app, SEL("beginBackgroundTaskWithExpirationHandler:"), 0);
    }
    if (g_player && g_isPlaying) {
        MSG0(g_player, "play");
    }
}

static void delegate_willEnterForeground(id self, SEL _cmd, id app) {
    setup_audio_session();
    update_player_ui();
    if (g_tableView) MSG0(g_tableView, "reloadData");
}

static void start_current_queue_track(void) {
    int n = COUNT(g_queue);
    if (g_queueIndex < 0 || g_queueIndex >= n) return;
    id track = OBJ_AT(g_queue, g_queueIndex);
    if (!track) return;

    if (g_currentTrack) MSG0(g_currentTrack, "release");
    g_currentTrack = MSG0(track, "retain");

    setup_audio_session();
    if (g_player) {
        MSG0(g_player, "pause");
        MSG0(g_player, "release");
        g_player = 0;
    }

    id tid = DICT_GET(track, "id");
    id fn = tid ? MSG1(tid, "stringByAppendingString:", nsstr(".mp3")) : 0;
    id docPath = fn ? MSG1(g_docsOfflineDir, "stringByAppendingPathComponent:", fn) : 0;
    id bunPath = fn ? MSG1(g_bundleOfflineDir, "stringByAppendingPathComponent:", fn) : 0;

    id mediaUrl = 0;
    if (docPath && file_exists(docPath)) {
        mediaUrl = MSG1(CLS("NSURL"), "fileURLWithPath:", docPath);
    } else if (bunPath && file_exists(bunPath)) {
        mediaUrl = MSG1(CLS("NSURL"), "fileURLWithPath:", bunPath);
    } else {
        const char *directMp3 = cstr_from(DICT_GET(track, "direct_mp3"));
        const char *srcUrl = cstr_from(DICT_GET(track, "source_url"));
        if (strcmp(directMp3, "1") == 0 && strncmp(srcUrl, "http", 4) == 0) {
            mediaUrl = MSG1(CLS("NSURL"), "URLWithString:", nsstr(srcUrl));
        } else if (tid) {
            char urlBuf[512];
            snprintf(urlBuf, sizeof(urlBuf), "%s/api/stream/%s", cstr_from(g_serverUrl), cstr_from(tid));
            mediaUrl = MSG1(CLS("NSURL"), "URLWithString:", nsstr(urlBuf));
        }
    }

    if (mediaUrl) {
        g_player = MSG0(MSG1(CLS("AVPlayer"), "playerWithURL:", mediaUrl), "retain");
        if (g_player) {
            MSG0(g_player, "play");
            g_isPlaying = 1;
            g_curSec = 0.0;
            g_durSec = atof(cstr_from(DICT_GET(track, "duration")));
        }
    }

    update_player_ui();
    if (g_tableView) MSG0(g_tableView, "reloadData");
}

static id make_button(CGRect frame, const char *title, id bgColor, id titleColor, float fontSize, SEL action) {
    id btn = ((id(*)(id, SEL, int))objc_msgSend)(CLS("UIButton"), SEL("buttonWithType:"), 0);
    MSG_SETRECT(btn, "setFrame:", frame);
    MSG1(btn, "setBackgroundColor:", bgColor);
    MSG_INT2(btn, "setTitle:forState:", (int)nsstr(title), 0);
    MSG_INT2(btn, "setTitleColor:forState:", (int)titleColor, 0);
    id lbl = MSG0(btn, "titleLabel");
    id font = ((id(*)(id, SEL, float))objc_msgSend)(CLS("UIFont"), SEL("boldSystemFontOfSize:"), fontSize);
    MSG1(lbl, "setFont:", font);
    id layer = MSG0(btn, "layer");
    if (layer) {
        MSG_FLT(layer, "setCornerRadius:", 6.0f);
        MSG_INT(layer, "setMasksToBounds:", 1);
    }
    if (action) {
        /* UIControlEventTouchUpInside = 1 << 6 = 64 */
        ((void(*)(id, SEL, id, SEL, int))objc_msgSend)(
            btn, SEL("addTarget:action:forControlEvents:"), g_delegate, action, 64);
    }
    return btn;
}

static id make_label(CGRect frame, const char *text, id color, float fontSize, int bold, int align) {
    id lbl = MSG_RECT(MSG0(CLS("UILabel"), "alloc"), "initWithFrame:", frame);
    MSG1(lbl, "setBackgroundColor:", MSG0(CLS("UIColor"), "clearColor"));
    MSG1(lbl, "setTextColor:", color);
    MSG1(lbl, "setText:", nsstr(text));
    MSG_INT(lbl, "setTextAlignment:", align);
    id font = ((id(*)(id, SEL, float))objc_msgSend)(
        CLS("UIFont"), bold ? SEL("boldSystemFontOfSize:") : SEL("systemFontOfSize:"), fontSize);
    MSG1(lbl, "setFont:", font);
    return lbl;
}

static void update_status_badge(void) {
    if (!g_statusBtn) return;
    char buf[64];
    if (g_isOnline) {
        snprintf(buf, sizeof(buf), "Online (%d)", COUNT(g_library));
        MSG1(g_statusBtn, "setBackgroundColor:", col_bgActive);
        MSG_INT2(g_statusBtn, "setTitleColor:forState:", (int)col_cyan, 0);
    } else {
        snprintf(buf, sizeof(buf), "No iPod (%d)", COUNT(g_offlineSet));
        MSG1(g_statusBtn, "setBackgroundColor:", col_bgCard);
        MSG_INT2(g_statusBtn, "setTitleColor:forState:", (int)col_green, 0);
    }
    MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr(buf), 0);
}

static void update_player_ui(void) {
    if (!g_npTitleLbl) return;
    if (g_currentTrack) {
        const char *t = cstr_from(DICT_GET(g_currentTrack, "title"));
        const char *a = cstr_from(DICT_GET(g_currentTrack, "artist"));
        MSG1(g_npTitleLbl, "setText:", nsstr(t[0] ? t : "Faixa Mars"));
        MSG1(g_npArtistLbl, "setText:", nsstr(a[0] ? a : "Mars Media"));
    } else {
        MSG1(g_npTitleLbl, "setText:", nsstr("Toque em um áudio"));
        MSG1(g_npArtistLbl, "setText:", nsstr("Mars Native Player"));
    }
    MSG_INT2(g_playBtn, "setTitle:forState:", (int)nsstr(g_isPlaying ? "||" : "Play"), 0);

    if (!g_isSeeking && g_slider) {
        float val = 0.0f;
        if (g_durSec > 0.5 && g_curSec >= 0.0) {
            val = (float)(g_curSec / g_durSec);
            if (val > 1.0f) val = 1.0f;
        }
        MSG_FLT(g_slider, "setValue:", val);
    }

    int cur_i = (int)g_curSec;
    int dur_i = (int)g_durSec;
    int cm = cur_i / 60;
    int cs = cur_i - (cm * 60);
    int dm = dur_i / 60;
    int ds = dur_i - (dm * 60);
    char tbuf[64];
    snprintf(tbuf, sizeof(tbuf), "%d:%02d / %d:%02d", cm, cs, dm, ds);
    MSG1(g_timeLbl, "setText:", nsstr(tbuf));
}

static int str_contains_ci(const char *haystack, const char *needle) {
    if (!needle || !needle[0]) return 1;
    if (!haystack || !haystack[0]) return 0;
    size_t nl = strlen(needle);
    for (const char *h = haystack; *h; h++) {
        size_t i = 0;
        while (i < nl && h[i]) {
            char c1 = h[i], c2 = needle[i];
            if (c1 >= 'A' && c1 <= 'Z') c1 += 32;
            if (c2 >= 'A' && c2 <= 'Z') c2 += 32;
            if (c1 != c2) break;
            i++;
        }
        if (i == nl) return 1;
    }
    return 0;
}

static void rebuild_display_rows(void) {
    MSG0(g_displayRows, "removeAllObjects");
    const char *q = g_filterText ? cstr_from(g_filterText) : "";

    if (g_currentTab == 0) {
        /* Biblioteca */
        int n = COUNT(g_library);
        for (int i = 0; i < n; i++) {
            id t = OBJ_AT(g_library, i);
            if (!q[0]) {
                MSG1(g_displayRows, "addObject:", t);
            } else {
                const char *ti = cstr_from(DICT_GET(t, "title"));
                const char *ar = cstr_from(DICT_GET(t, "artist"));
                if (str_contains_ci(ti, q) || str_contains_ci(ar, q)) {
                    MSG1(g_displayRows, "addObject:", t);
                }
            }
        }
    } else if (g_currentTab == 1) {
        /* Playlists */
        if (!g_selectedPlaylist) {
            int n = COUNT(g_playlists);
            for (int i = 0; i < n; i++) {
                MSG1(g_displayRows, "addObject:", OBJ_AT(g_playlists, i));
            }
        } else {
            id pid = DICT_GET(g_selectedPlaylist, "id");
            id pts = pid ? MSG1(g_playlistTracks, "objectForKey:", pid) : 0;
            int n = COUNT(pts);
            for (int i = 0; i < n; i++) {
                MSG1(g_displayRows, "addObject:", OBJ_AT(pts, i));
            }
        }
    } else if (g_currentTab == 2) {
        /* Offline No iPod */
        int n = COUNT(g_library);
        for (int i = 0; i < n; i++) {
            id t = OBJ_AT(g_library, i);
            id tid = DICT_GET(t, "id");
            if (is_track_offline(tid)) {
                MSG1(g_displayRows, "addObject:", t);
            }
        }
    } else if (g_currentTab == 3) {
        /* Buscar / Resultados */
        if (g_isSearching) {
            id sItem = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(sItem, "id", nsstr("__searching__"));
            DICT_SET(sItem, "title", nsstr("[BUSCANDO NO SERVIDOR...]"));
            DICT_SET(sItem, "artist", nsstr("Aguarde, consultando YouTube e Servidor..."));
            DICT_SET(sItem, "kind", nsstr("loading_indicator"));
            MSG1(g_displayRows, "addObject:", sItem);
        }
        int n = COUNT(g_searchResults);
        for (int i = 0; i < n; i++) {
            MSG1(g_displayRows, "addObject:", OBJ_AT(g_searchResults, i));
        }
    } else if (g_currentTab == 4) {
        /* Downloads em andamento (iPod e Servidor) */
        int ipodN = COUNT(g_activeIpodDownloads);
        for (int i = 0; i < ipodN; i++) {
            MSG1(g_displayRows, "addObject:", OBJ_AT(g_activeIpodDownloads, i));
        }
        int srvN = COUNT(g_serverDownloads);
        for (int i = 0; i < srvN; i++) {
            MSG1(g_displayRows, "addObject:", OBJ_AT(g_serverDownloads, i));
        }
        if (COUNT(g_displayRows) == 0) {
            id emptyItem = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(emptyItem, "id", nsstr("__empty__"));
            DICT_SET(emptyItem, "title", nsstr("Nenhum download em andamento"));
            DICT_SET(emptyItem, "artist", nsstr("Busque áudios na aba Buscar para iniciar"));
            DICT_SET(emptyItem, "kind", nsstr("info_label"));
            MSG1(g_displayRows, "addObject:", emptyItem);
        }
    }

    if (g_tableView) MSG0(g_tableView, "reloadData");
}

static void build_subbar_for_tab(void) {
    if (!g_subBar) return;
    id subs = MSG0(g_subBar, "subviews");
    int n = COUNT(subs);
    for (int i = 0; i < n; i++) {
        MSG0(OBJ_AT(subs, i), "removeFromSuperview");
    }
    g_searchField = 0;

    if (g_currentTab == 3) {
        CGRect sbRect = { 0.0f, 62.0f, 320.0f, 74.0f };
        MSG_SETRECT(g_subBar, "setFrame:", sbRect);
        if (g_tableView) {
            CGRect tvRect = { 0.0f, 136.0f, 320.0f, 228.0f };
            MSG_SETRECT(g_tableView, "setFrame:", tvRect);
        }
    } else {
        CGRect sbRect = { 0.0f, 62.0f, 320.0f, 40.0f };
        MSG_SETRECT(g_subBar, "setFrame:", sbRect);
        if (g_tableView) {
            CGRect tvRect = { 0.0f, 102.0f, 320.0f, 262.0f };
            MSG_SETRECT(g_tableView, "setFrame:", tvRect);
        }
    }

    if (g_currentTab == 0) {
        CGRect tfRect = { 8.0f, 5.0f, 186.0f, 30.0f };
        g_searchField = MSG_RECT(MSG0(CLS("UITextField"), "alloc"), "initWithFrame:", tfRect);
        MSG1(g_searchField, "setBackgroundColor:", col_bgCard);
        MSG1(g_searchField, "setTextColor:", col_white);
        MSG1(g_searchField, "setPlaceholder:", nsstr("Filtrar biblioteca..."));
        if (g_filterText && strlen(cstr_from(g_filterText)) > 0) {
            MSG1(g_searchField, "setText:", g_filterText);
        }
        MSG_INT(g_searchField, "setBorderStyle:", 3);
        MSG_INT(g_searchField, "setReturnKeyType:", 9);
        MSG_INT(g_searchField, "setClearButtonMode:", 1);
        MSG1(g_searchField, "setDelegate:", g_delegate);
        ((void(*)(id, SEL, id, SEL, int))objc_msgSend)(
            g_searchField, SEL("addTarget:action:forControlEvents:"), g_delegate, SEL("onFilterEdited:"), 131072);
        MSG1(g_subBar, "addSubview:", g_searchField);

        CGRect b1 = { 200.0f, 5.0f, 56.0f, 30.0f };
        MSG1(g_subBar, "addSubview:", make_button(b1, "Tocar", col_pink, col_white, 12.0f, SEL("onPlayAll:")));
        CGRect b2 = { 260.0f, 5.0f, 52.0f, 30.0f };
        MSG1(g_subBar, "addSubview:", make_button(b2, "Mix", col_bgActive, col_cyan, 12.0f, SEL("onShuffleAll:")));
    } else if (g_currentTab == 1) {
        if (!g_selectedPlaylist) {
            CGRect lr = { 10.0f, 5.0f, 300.0f, 30.0f };
            char buf[64];
            snprintf(buf, sizeof(buf), "Playlists e Podcasts (%d)", COUNT(g_playlists));
            MSG1(g_subBar, "addSubview:", make_label(lr, buf, col_subText, 13.0f, 1, 0));
        } else {
            CGRect bBack = { 8.0f, 5.0f, 68.0f, 30.0f };
            MSG1(g_subBar, "addSubview:", make_button(bBack, "< Voltar", col_bgCard, col_cyan, 12.0f, SEL("onBackPlaylist:")));
            CGRect bPlay = { 82.0f, 5.0f, 110.0f, 30.0f };
            MSG1(g_subBar, "addSubview:", make_button(bPlay, "Tocar Playlist", col_pink, col_white, 12.0f, SEL("onPlayAll:")));
            CGRect bDl = { 198.0f, 5.0f, 114.0f, 30.0f };
            MSG1(g_subBar, "addSubview:", make_button(bDl, "Baixar p/ iPod", col_bgActive, col_green, 11.0f, SEL("onDownloadPlaylist:")));
        }
    } else if (g_currentTab == 2) {
        CGRect bPlay = { 8.0f, 5.0f, 148.0f, 30.0f };
        MSG1(g_subBar, "addSubview:", make_button(bPlay, "Tocar Tudo Offline", col_pink, col_white, 12.0f, SEL("onPlayAll:")));
        CGRect bMix = { 164.0f, 5.0f, 148.0f, 30.0f };
        MSG1(g_subBar, "addSubview:", make_button(bMix, "Mix Offline", col_bgActive, col_cyan, 12.0f, SEL("onShuffleAll:")));
    } else if (g_currentTab == 3) {
        CGRect tfRect = { 8.0f, 4.0f, 226.0f, 30.0f };
        g_searchField = MSG_RECT(MSG0(CLS("UITextField"), "alloc"), "initWithFrame:", tfRect);
        MSG1(g_searchField, "setBackgroundColor:", col_bgCard);
        MSG1(g_searchField, "setTextColor:", col_white);
        const char *ph = "Buscar música ou áudio...";
        if (g_searchMode == 1) ph = "Buscar podcast ou episódio...";
        else if (g_searchMode == 2) ph = "Buscar audiolivro (autor/título)...";
        else if (g_searchMode == 3) ph = "Buscar ou ver fila de downloads...";
        MSG1(g_searchField, "setPlaceholder:", nsstr(ph));
        if (g_lastSearchQuery && strlen(cstr_from(g_lastSearchQuery)) > 0) {
            MSG1(g_searchField, "setText:", g_lastSearchQuery);
        }
        MSG_INT(g_searchField, "setBorderStyle:", 3);
        MSG_INT(g_searchField, "setReturnKeyType:", 6); /* UIReturnKeySearch */
        MSG_INT(g_searchField, "setClearButtonMode:", 1);
        MSG1(g_searchField, "setDelegate:", g_delegate);
        MSG1(g_subBar, "addSubview:", g_searchField);

        CGRect bSrv = { 240.0f, 4.0f, 72.0f, 30.0f };
        MSG1(g_subBar, "addSubview:", make_button(bSrv, g_isSearching ? "..." : "Buscar", col_pink, col_white, 12.0f, SEL("onServerSearch:")));

        const char *catNames[4] = { "Áudios", "Podcasts", "Livros", "Fila/DL" };
        for (int c = 0; c < 4; c++) {
            CGRect cr = { (float)(8 + c * 77), 39.0f, 73.0f, 29.0f };
            int active = (g_searchMode == c);
            g_catBtns[c] = make_button(
                cr, catNames[c],
                active ? col_pink : col_bgCard,
                active ? col_white : col_cyan,
                11.0f, SEL("onSearchCatPressed:"));
            MSG_INT(g_catBtns[c], "setTag:", c);
            MSG1(g_subBar, "addSubview:", g_catBtns[c]);
        }
    } else if (g_currentTab == 4) {
        CGRect lr = { 10.0f, 5.0f, 210.0f, 30.0f };
        int tot = COUNT(g_activeIpodDownloads) + COUNT(g_serverDownloads);
        char buf[64];
        snprintf(buf, sizeof(buf), "Downloads e Fila (%d)", tot);
        MSG1(g_subBar, "addSubview:", make_label(lr, buf, col_cyan, 13.0f, 1, 0));

        CGRect bRef = { 230.0f, 5.0f, 82.0f, 30.0f };
        MSG1(g_subBar, "addSubview:", make_button(bRef, "Atualizar", col_bgCard, col_cyan, 12.0f, SEL("onRefreshDownloadsPressed:")));
    }
}

/* ─── HTTP Helpers ───────────────────────────────────────────────────────── */
static id fetch_json_url(const char *urlStr) {
    id url = MSG1(CLS("NSURL"), "URLWithString:", nsstr(urlStr));
    if (!url) return 0;
    id req = ((id(*)(id, SEL, id, int, double))objc_msgSend)(
        CLS("NSURLRequest"), SEL("requestWithURL:cachePolicy:timeoutInterval:"), url, 1, 60.0);
    id resp = 0, err = 0;
    id data = ((id(*)(id, SEL, id, id *, id *))objc_msgSend)(
        CLS("NSURLConnection"), SEL("sendSynchronousRequest:returningResponse:error:"), req, &resp, &err);
    if (!data || ((int(*)(id, SEL))objc_msgSend)(data, SEL("length")) < 2) return 0;
    id str = ((id(*)(id, SEL, id, int))objc_msgSend)(
        MSG0(CLS("NSString"), "alloc"), SEL("initWithData:encoding:"), data, 4);
    if (!str) return 0;
    return parse_json_bytes(cstr_from(str));
}

static id http_post_json(const char *urlStr, const char *jsonBody) {
    id url = MSG1(CLS("NSURL"), "URLWithString:", nsstr(urlStr));
    if (!url) return 0;
    id req = MSG1(CLS("NSMutableURLRequest"), "requestWithURL:", url);
    MSG1(req, "setHTTPMethod:", nsstr("POST"));
    MSG2(req, "setValue:forHTTPHeaderField:", nsstr("application/json"), nsstr("Content-Type"));
    id bodyData = ((id(*)(id, SEL, const void *, int))objc_msgSend)(
        CLS("NSData"), SEL("dataWithBytes:length:"), jsonBody, (int)strlen(jsonBody));
    MSG1(req, "setHTTPBody:", bodyData);
    id resp = 0, err = 0;
    id data = ((id(*)(id, SEL, id, id *, id *))objc_msgSend)(
        CLS("NSURLConnection"), SEL("sendSynchronousRequest:returningResponse:error:"), req, &resp, &err);
    return data;
}

static int http_put_json(const char *urlStr, const char *jsonBody) {
    id url = MSG1(CLS("NSURL"), "URLWithString:", nsstr(urlStr));
    if (!url) return 0;
    id req = MSG1(CLS("NSMutableURLRequest"), "requestWithURL:", url);
    MSG1(req, "setHTTPMethod:", nsstr("PUT"));
    MSG2(req, "setValue:forHTTPHeaderField:", nsstr("application/json"), nsstr("Content-Type"));
    id bodyData = ((id(*)(id, SEL, const void *, int))objc_msgSend)(
        CLS("NSData"), SEL("dataWithBytes:length:"), jsonBody, (int)strlen(jsonBody));
    MSG1(req, "setHTTPBody:", bodyData);
    id resp = 0, err = 0;
    ((id(*)(id, SEL, id, id *, id *))objc_msgSend)(
        CLS("NSURLConnection"), SEL("sendSynchronousRequest:returningResponse:error:"), req, &resp, &err);
    if (resp) {
        int st = ((int(*)(id, SEL))objc_msgSend)(resp, SEL("statusCode"));
        return (st >= 200 && st < 300);
    }
    return 0;
}

static int http_delete(const char *urlStr) {
    id url = MSG1(CLS("NSURL"), "URLWithString:", nsstr(urlStr));
    if (!url) return 0;
    id req = MSG1(CLS("NSMutableURLRequest"), "requestWithURL:", url);
    MSG1(req, "setHTTPMethod:", nsstr("DELETE"));
    id resp = 0, err = 0;
    ((id(*)(id, SEL, id, id *, id *))objc_msgSend)(
        CLS("NSURLConnection"), SEL("sendSynchronousRequest:returningResponse:error:"), req, &resp, &err);
    if (resp) {
        int st = ((int(*)(id, SEL))objc_msgSend)(resp, SEL("statusCode"));
        return (st >= 200 && st < 300);
    }
    return 0;
}

/* ─── Background Networking Workers ──────────────────────────────────────── */
static void delegate_onSyncFinished(id self, SEL _cmd, id syncPack) {
    if (syncPack) {
        id newLib = DICT_GET(syncPack, "library");
        if (newLib && COUNT(newLib) > 0) {
            g_isOnline = 1;
            /* Preserve any custom local podcast episodes already saved on iPod */
            id customItems = MSG0(CLS("NSMutableArray"), "array");
            int oldN = COUNT(g_library);
            for (int i = 0; i < oldN; i++) {
                id oldItem = OBJ_AT(g_library, i);
                if (strcmp(cstr_from(DICT_GET(oldItem, "direct_mp3")), "1") == 0) {
                    MSG1(customItems, "addObject:", oldItem);
                }
            }
            MSG0(g_library, "removeAllObjects");
            if (COUNT(customItems) > 0) {
                MSG1(g_library, "addObjectsFromArray:", customItems);
            }
            MSG1(g_library, "addObjectsFromArray:", newLib);
            save_user_library_cache();

            /* Auto-download any newly completed tracks requested from this iPod */
            if (COUNT(g_autoOfflineTitles) > 0) {
                int libN = COUNT(g_library);
                for (int i = 0; i < libN; i++) {
                    id t = OBJ_AT(g_library, i);
                    const char *ti = cstr_from(DICT_GET(t, "title"));
                    id tid = DICT_GET(t, "id");
                    if (ti[0] && tid && !is_track_offline(tid)) {
                        id allAuto = MSG0(g_autoOfflineTitles, "allObjects");
                        int aN = COUNT(allAuto);
                        for (int k = 0; k < aN; k++) {
                            id targetTitle = OBJ_AT(allAuto, k);
                            const char *tt = cstr_from(targetTitle);
                            if (tt[0] && (str_contains_ci(ti, tt) || str_contains_ci(tt, ti))) {
                                MSG1(g_autoOfflineTitles, "removeObject:", targetTitle);
                                trigger_download_item(t);
                                break;
                            }
                        }
                    }
                }
            }
        }
        id newPls = DICT_GET(syncPack, "playlists");
        if (newPls && COUNT(newPls) > 0) {
            MSG0(g_playlists, "removeAllObjects");
            MSG1(g_playlists, "addObjectsFromArray:", newPls);
        }
        id newPt = DICT_GET(syncPack, "playlistTracks");
        if (newPt && COUNT(newPt) > 0) {
            MSG1(g_playlistTracks, "addEntriesFromDictionary:", newPt);
        }
    }
    update_status_badge();
    rebuild_display_rows();
}

static void delegate_bgSyncServer(id self, SEL _cmd, id unused) {
    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");
    id syncPack = MSG0(CLS("NSMutableDictionary"), "dictionary");
    char urlBuf[512];

    /* 1. Fetch library tracks */
    snprintf(urlBuf, sizeof(urlBuf), "%s/api/library", cstr_from(g_serverUrl));
    id libArr = fetch_json_url(urlBuf);
    id mergedLib = MSG0(CLS("NSMutableArray"), "array");
    if (libArr && COUNT(libArr) > 0) {
        MSG1(mergedLib, "addObjectsFromArray:", libArr);
    }

    /* 2. Fetch audiobooks and include them in library so they are playable & downloadable */
    snprintf(urlBuf, sizeof(urlBuf), "%s/api/audiobooks", cstr_from(g_serverUrl));
    id abArr = fetch_json_url(urlBuf);
    if (abArr && COUNT(abArr) > 0) {
        int abN = COUNT(abArr);
        for (int i = 0; i < abN; i++) {
            id ab = OBJ_AT(abArr, i);
            id abId = DICT_GET(ab, "id");
            if (!abId) continue;
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", abId);
            DICT_SET(item, "title", DICT_GET(ab, "title") ? DICT_GET(ab, "title") : nsstr("Audiolivro"));
            const char *au = cstr_from(DICT_GET(ab, "author"));
            char arBuf[128];
            snprintf(arBuf, sizeof(arBuf), "[Audiolivro] %s", au[0] ? au : "Mars");
            DICT_SET(item, "artist", nsstr(arBuf));
            if (DICT_GET(ab, "duration")) DICT_SET(item, "duration", DICT_GET(ab, "duration"));
            MSG1(mergedLib, "addObject:", item);
        }
    }
    if (COUNT(mergedLib) > 0) {
        DICT_SET(syncPack, "library", mergedLib);
    }

    /* 3. Fetch playlists (and any new podcast playlists) */
    snprintf(urlBuf, sizeof(urlBuf), "%s/api/playlists", cstr_from(g_serverUrl));
    id plsArr = fetch_json_url(urlBuf);
    if (plsArr && COUNT(plsArr) > 0) {
        DICT_SET(syncPack, "playlists", plsArr);
        id ptDict = MSG0(CLS("NSMutableDictionary"), "dictionary");
        int pN = COUNT(plsArr);
        if (pN > 25) pN = 25;
        for (int i = 0; i < pN; i++) {
            id pl = OBJ_AT(plsArr, i);
            id pid = DICT_GET(pl, "id");
            if (!pid) continue;
            /* Only fetch playlist tracks if we don't already have them or it's a new playlist */
            id existing = MSG1(g_playlistTracks, "objectForKey:", pid);
            if (!existing || COUNT(existing) == 0) {
                snprintf(urlBuf, sizeof(urlBuf), "%s/api/playlists/%s/tracks", cstr_from(g_serverUrl), cstr_from(pid));
                id trks = fetch_json_url(urlBuf);
                if (trks) MSG2(ptDict, "setObject:forKey:", trks, pid);
            }
        }
        DICT_SET(syncPack, "playlistTracks", ptDict);
    }

    ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
        self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
        SEL("onSyncFinished:"), syncPack, 0);
    MSG0(pool, "drain");
}

static void delegate_onSearchPartial(id self, SEL _cmd, id results) {
    if (results && COUNT(results) > 0) {
        MSG0(g_searchResults, "removeAllObjects");
        MSG1(g_searchResults, "addObjectsFromArray:", results);
        rebuild_display_rows();
    }
}

static void delegate_onSearchFinished(id self, SEL _cmd, id results) {
    g_isSearching = 0;
    MSG0(g_searchResults, "removeAllObjects");
    if (results && COUNT(results) > 0) {
        MSG1(g_searchResults, "addObjectsFromArray:", results);
    }
    build_subbar_for_tab();
    rebuild_display_rows();
}

static void delegate_bgSearchServer(id self, SEL _cmd, id queryObj) {
    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");
    int mode = g_searchMode;
    const char *rawQ = queryObj ? cstr_from(queryObj) : "";
    id esc = queryObj ? ((id(*)(id, SEL, int))objc_msgSend)(queryObj, SEL("stringByAddingPercentEscapesUsingEncoding:"), 4) : nsstr("");
    const char *escStr = cstr_from(esc);

    id combined = MSG0(CLS("NSMutableArray"), "array");
    char urlBuf[768];

    if (mode == 3) {
        /* Fila / Downloads ativos no servidor Mars + Audiolivros */
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/downloads", cstr_from(g_serverUrl));
        id dls = fetch_json_url(urlBuf);
        int dlN = COUNT(dls);
        for (int i = 0; i < dlN; i++) {
            id d = OBJ_AT(dls, i);
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            id did = DICT_GET(d, "id");
            const char *st = cstr_from(DICT_GET(d, "status"));
            const char *pr = cstr_from(DICT_GET(d, "progress"));
            const char *ti = cstr_from(DICT_GET(d, "title"));
            DICT_SET(item, "id", did ? did : nsstr("dl"));
            DICT_SET(item, "title", nsstr(ti[0] ? ti : "Download Mars"));
            char sub[128];
            if (strcmp(st, "completed") == 0) {
                snprintf(sub, sizeof(sub), "[CONCLUÍDO NO SERVIDOR] 100%%");
            } else if (strcmp(st, "failed") == 0) {
                snprintf(sub, sizeof(sub), "[FALHOU] %s", cstr_from(DICT_GET(d, "error")));
            } else {
                int pct = (int)atof(pr);
                snprintf(sub, sizeof(sub), "[BAIXANDO NO MARS: %d%%] Aguarde...", pct);
            }
            DICT_SET(item, "artist", nsstr(sub));
            DICT_SET(item, "kind", nsstr("dl_status"));
            DICT_SET(item, "dl_status", nsstr(st));
            if (DICT_GET(d, "source_url")) DICT_SET(item, "source_url", DICT_GET(d, "source_url"));
            MSG1(combined, "addObject:", item);
        }

        snprintf(urlBuf, sizeof(urlBuf), "%s/api/audiobooks", cstr_from(g_serverUrl));
        id abs = fetch_json_url(urlBuf);
        int abN = COUNT(abs);
        for (int i = 0; i < abN; i++) {
            id a = OBJ_AT(abs, i);
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", DICT_GET(a, "id"));
            DICT_SET(item, "title", DICT_GET(a, "title") ? DICT_GET(a, "title") : nsstr("Audiolivro"));
            const char *au = cstr_from(DICT_GET(a, "author"));
            char sub[128];
            snprintf(sub, sizeof(sub), "[AUDIOLIVRO PRONTO] %s", au[0] ? au : "Mars");
            DICT_SET(item, "artist", nsstr(sub));
            DICT_SET(item, "kind", nsstr("audiobook"));
            DICT_SET(item, "is_server_lib", nsstr("1"));
            MSG1(combined, "addObject:", item);
        }
    } else if (mode == 1 && rawQ[0]) {
        /* Podcasts: usa exclusivamente os endpoints originais do servidor Mars */
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/search?q=%s+podcast&type=music", cstr_from(g_serverUrl), escStr);
        id srvPods = fetch_json_url(urlBuf);
        int spN = COUNT(srvPods);
        for (int i = 0; i < spN; i++) {
            id sp = OBJ_AT(srvPods, i);
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", DICT_GET(sp, "id") ? DICT_GET(sp, "id") : nsstr("pod-srv"));
            DICT_SET(item, "title", DICT_GET(sp, "title") ? DICT_GET(sp, "title") : nsstr("Podcast"));
            const char *ar = cstr_from(DICT_GET(sp, "artist"));
            char arBuf[160];
            snprintf(arBuf, sizeof(arBuf), "[Podcast] %s", ar[0] ? ar : "Mars");
            DICT_SET(item, "artist", nsstr(arBuf));
            if (DICT_GET(sp, "source_url")) DICT_SET(item, "source_url", DICT_GET(sp, "source_url"));
            if (DICT_GET(sp, "duration")) DICT_SET(item, "duration", DICT_GET(sp, "duration"));
            DICT_SET(item, "kind", nsstr("podcast"));
            MSG1(combined, "addObject:", item);
        }

        if (COUNT(combined) > 0) {
            id snap = MSG1(CLS("NSArray"), "arrayWithArray:", combined);
            ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
                self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
                SEL("onSearchPartial:"), snap, 0);
        }

        /* Também consulta type=audiobook (que no Mars original executa SearchPodcasts no iTunes!) */
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/search?q=%s&type=audiobook", cstr_from(g_serverUrl), escStr);
        id rssPods = fetch_json_url(urlBuf);
        int rpN = COUNT(rssPods);
        for (int i = 0; i < rpN; i++) {
            id rp = OBJ_AT(rssPods, i);
            const char *ar = cstr_from(DICT_GET(rp, "artist"));
            if (str_contains_ci(ar, "Podcast")) {
                id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
                DICT_SET(item, "id", DICT_GET(rp, "id") ? DICT_GET(rp, "id") : nsstr("pod-rss"));
                DICT_SET(item, "title", DICT_GET(rp, "title") ? DICT_GET(rp, "title") : nsstr("Podcast"));
                char arBuf[160];
                snprintf(arBuf, sizeof(arBuf), "[Feed RSS] %s", ar);
                DICT_SET(item, "artist", nsstr(arBuf));
                if (DICT_GET(rp, "source_url")) DICT_SET(item, "source_url", DICT_GET(rp, "source_url"));
                DICT_SET(item, "kind", nsstr("podcast"));
                MSG1(combined, "addObject:", item);
            }
        }
    } else if (mode == 2 && rawQ[0]) {
        /* Audiolivros: usa exclusivamente os endpoints originais do servidor Mars */
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/search?q=%s+audiolivro&type=music", cstr_from(g_serverUrl), escStr);
        id ytBooks = fetch_json_url(urlBuf);
        int ybN = COUNT(ytBooks);
        for (int i = 0; i < ybN; i++) {
            id yb = OBJ_AT(ytBooks, i);
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", DICT_GET(yb, "id") ? DICT_GET(yb, "id") : nsstr("book-yt"));
            DICT_SET(item, "title", DICT_GET(yb, "title") ? DICT_GET(yb, "title") : nsstr("Audiolivro"));
            const char *ar = cstr_from(DICT_GET(yb, "artist"));
            char arBuf[160];
            snprintf(arBuf, sizeof(arBuf), "[Audiolivro] %s", ar[0] ? ar : "Mars");
            DICT_SET(item, "artist", nsstr(arBuf));
            if (DICT_GET(yb, "source_url")) DICT_SET(item, "source_url", DICT_GET(yb, "source_url"));
            if (DICT_GET(yb, "duration")) DICT_SET(item, "duration", DICT_GET(yb, "duration"));
            DICT_SET(item, "kind", nsstr("audiobook"));
            MSG1(combined, "addObject:", item);
        }

        if (COUNT(combined) > 0) {
            id snap = MSG1(CLS("NSArray"), "arrayWithArray:", combined);
            ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
                self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
                SEL("onSearchPartial:"), snap, 0);
        }

        snprintf(urlBuf, sizeof(urlBuf), "%s/api/search?q=%s&type=audiobook", cstr_from(g_serverUrl), escStr);
        id srvBooks = fetch_json_url(urlBuf);
        int sbN = COUNT(srvBooks);
        for (int i = 0; i < sbN; i++) {
            id sb = OBJ_AT(srvBooks, i);
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", DICT_GET(sb, "id") ? DICT_GET(sb, "id") : nsstr("book-srv"));
            DICT_SET(item, "title", DICT_GET(sb, "title") ? DICT_GET(sb, "title") : nsstr("Audiolivro"));
            const char *ar = cstr_from(DICT_GET(sb, "artist"));
            char arBuf[160];
            snprintf(arBuf, sizeof(arBuf), "[Audiolivro] %s", ar[0] ? ar : "Mars");
            DICT_SET(item, "artist", nsstr(arBuf));
            if (DICT_GET(sb, "source_url")) DICT_SET(item, "source_url", DICT_GET(sb, "source_url"));
            if (DICT_GET(sb, "duration")) DICT_SET(item, "duration", DICT_GET(sb, "duration"));
            DICT_SET(item, "kind", nsstr("audiobook"));
            MSG1(combined, "addObject:", item);
        }
    } else if (rawQ[0]) {
        /* Mode 0: Áudios / Músicas */
        /* 1. Busca imediata na biblioteca local e do servidor */
        int libN = COUNT(g_library);
        for (int i = 0; i < libN; i++) {
            id t = OBJ_AT(g_library, i);
            const char *ti = cstr_from(DICT_GET(t, "title"));
            const char *ar = cstr_from(DICT_GET(t, "artist"));
            if (str_contains_ci(ti, rawQ) || str_contains_ci(ar, rawQ)) {
                id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
                id tid = DICT_GET(t, "id");
                DICT_SET(item, "id", tid ? tid : nsstr("lib"));
                DICT_SET(item, "title", DICT_GET(t, "title") ? DICT_GET(t, "title") : nsstr("Música"));
                char arBuf[160];
                int off = is_track_offline(tid);
                snprintf(arBuf, sizeof(arBuf), "[%s] %s", off ? "NO IPOD" : "NO SERVIDOR", ar[0] ? ar : "Mars");
                DICT_SET(item, "artist", nsstr(arBuf));
                if (DICT_GET(t, "duration")) DICT_SET(item, "duration", DICT_GET(t, "duration"));
                DICT_SET(item, "kind", nsstr("audio"));
                DICT_SET(item, "is_server_lib", nsstr("1"));
                MSG1(combined, "addObject:", item);
            }
        }

        /* 2. Suporte a link direto do YouTube */
        if (strstr(rawQ, "http://") || strstr(rawQ, "https://") || strstr(rawQ, "youtube.com") || strstr(rawQ, "youtu.be")) {
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", nsstr("direct-link"));
            DICT_SET(item, "title", nsstr("Download Link Direto"));
            DICT_SET(item, "artist", nsstr(rawQ));
            DICT_SET(item, "source_url", nsstr(rawQ));
            DICT_SET(item, "kind", nsstr("audio"));
            MSG1(combined, "addObject:", item);
        }

        if (COUNT(combined) > 0) {
            id snap = MSG1(CLS("NSArray"), "arrayWithArray:", combined);
            ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
                self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
                SEL("onSearchPartial:"), snap, 0);
        }

        /* 3. Consulta ao endpoint de busca do servidor Ares */
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/search?q=%s&type=music", cstr_from(g_serverUrl), escStr);
        id srvMus = fetch_json_url(urlBuf);
        int smN = COUNT(srvMus);
        for (int i = 0; i < smN; i++) {
            id sm = OBJ_AT(srvMus, i);
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", DICT_GET(sm, "id") ? DICT_GET(sm, "id") : nsstr("mus-srv"));
            DICT_SET(item, "title", DICT_GET(sm, "title") ? DICT_GET(sm, "title") : nsstr("Áudio"));
            const char *ar = cstr_from(DICT_GET(sm, "artist"));
            char arBuf[160];
            snprintf(arBuf, sizeof(arBuf), "[YouTube] %s", ar[0] ? ar : "Ares");
            DICT_SET(item, "artist", nsstr(arBuf));
            if (DICT_GET(sm, "source_url")) DICT_SET(item, "source_url", DICT_GET(sm, "source_url"));
            if (DICT_GET(sm, "duration")) DICT_SET(item, "duration", DICT_GET(sm, "duration"));
            DICT_SET(item, "kind", nsstr("audio"));
            MSG1(combined, "addObject:", item);
        }

        if (COUNT(combined) == 0) {
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", nsstr("info-none"));
            DICT_SET(item, "title", nsstr("Nenhum resultado online"));
            DICT_SET(item, "artist", nsstr("Tente outro termo ou use Podcasts/Livros"));
            DICT_SET(item, "kind", nsstr("dl_status"));
            MSG1(combined, "addObject:", item);
        }
    }

    ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
        self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
        SEL("onSearchFinished:"), combined, 0);
    MSG0(pool, "drain");
}

static void delegate_onIpodDlAdded(id self, SEL _cmd, id dlInfo) {
    if (dlInfo) {
        MSG1(g_activeIpodDownloads, "addObject:", dlInfo);
    }
    if (g_currentTab == 4) {
        rebuild_display_rows();
    }
}

static void delegate_onIpodDlProgress(id self, SEL _cmd, id dlInfo) {
    if (g_currentTab == 4 && g_tableView) {
        MSG0(g_tableView, "reloadData");
    }
}

static void delegate_onIpodDlRemoved(id self, SEL _cmd, id dlInfo) {
    if (dlInfo) {
        int n = COUNT(g_activeIpodDownloads);
        id did = DICT_GET(dlInfo, "id");
        for (int i = 0; i < n; i++) {
            id cur = OBJ_AT(g_activeIpodDownloads, i);
            if (cur == dlInfo || (did && DICT_GET(cur, "id") == did)) {
                ((void(*)(id, SEL, int))objc_msgSend)(g_activeIpodDownloads, SEL("removeObjectAtIndex:"), i);
                break;
            }
        }
    }
    if (g_currentTab == 4) {
        rebuild_display_rows();
    }
}

static void delegate_onDownloadsRefreshed(id self, SEL _cmd, id downloadsList) {
    if (downloadsList) {
        MSG0(g_serverDownloads, "removeAllObjects");
        int n = COUNT(downloadsList);
        for (int i = 0; i < n; i++) {
            id d = OBJ_AT(downloadsList, i);
            id item = MSG0(CLS("NSMutableDictionary"), "dictionary");
            DICT_SET(item, "id", DICT_GET(d, "id") ? DICT_GET(d, "id") : nsstr(""));
            DICT_SET(item, "title", DICT_GET(d, "title") ? DICT_GET(d, "title") : nsstr("Download Mars"));
            DICT_SET(item, "status", DICT_GET(d, "status") ? DICT_GET(d, "status") : nsstr("pending"));
            id prog = DICT_GET(d, "progress");
            char prBuf[32];
            snprintf(prBuf, sizeof(prBuf), "%d", (int)atof(prog ? cstr_from(prog) : "0"));
            DICT_SET(item, "progress", nsstr(prBuf));
            DICT_SET(item, "source_url", DICT_GET(d, "source_url") ? DICT_GET(d, "source_url") : nsstr(""));
            DICT_SET(item, "kind", nsstr("srv_dl"));
            MSG1(g_serverDownloads, "addObject:", item);
        }
    }
    if (g_currentTab == 4) {
        rebuild_display_rows();
    }
}

static void delegate_bgRefreshDownloadsTab(id self, SEL _cmd, id unused) {
    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");
    char dlUrl[256];
    snprintf(dlUrl, sizeof(dlUrl), "%s/api/downloads", cstr_from(g_serverUrl));
    id dls = fetch_json_url(dlUrl);
    ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
        self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
        SEL("onDownloadsRefreshed:"), dls, 0);
    MSG0(pool, "drain");
}

static void delegate_onRefreshDownloadsPressed(id self, SEL _cmd, id sender) {
    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgRefreshDownloadsTab:"), g_delegate, 0);
}

static void delegate_onDownloadDone(id self, SEL _cmd, id itemObj) {
    id tidObj = itemObj ? DICT_GET(itemObj, "id") : 0;
    if (tidObj) {
        MSG1(g_downloadingSet, "removeObject:", tidObj);
    }
    if (itemObj) {
        ensure_track_in_library(itemObj);
    }
    refresh_offline_set();
    update_status_badge();
    rebuild_display_rows();
}

static void delegate_bgDownloadTrack(id self, SEL _cmd, id itemObj) {
    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");
    id tidObj = itemObj ? DICT_GET(itemObj, "id") : 0;
    const char *tid = cstr_from(tidObj);
    const char *title = cstr_from(DICT_GET(itemObj, "title"));
    const char *artist = cstr_from(DICT_GET(itemObj, "artist"));
    const char *directMp3 = cstr_from(DICT_GET(itemObj, "direct_mp3"));
    const char *srcUrl = cstr_from(DICT_GET(itemObj, "source_url"));

    if (tid && tid[0]) {
        id dlInfo = MSG0(CLS("NSMutableDictionary"), "dictionary");
        DICT_SET(dlInfo, "id", tidObj);
        DICT_SET(dlInfo, "title", nsstr(title[0] ? title : "Download"));
        DICT_SET(dlInfo, "artist", nsstr(artist[0] ? artist : "Mars"));
        DICT_SET(dlInfo, "progress_str", nsstr("0%"));
        DICT_SET(dlInfo, "kind", nsstr("ipod_dl"));

        ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
            self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
            SEL("onIpodDlAdded:"), dlInfo, 1);

        id fn = MSG1(tidObj, "stringByAppendingString:", nsstr(".mp3"));
        id dest = MSG1(g_docsOfflineDir, "stringByAppendingPathComponent:", fn);
        id tmpDest = MSG1(dest, "stringByAppendingString:", nsstr(".tmp"));
        const char *tmpPath = cstr_from(tmpDest);
        const char *finalPath = cstr_from(dest);

        char host[128] = "YOUR_SERVER_IP";
        int port = 8083;
        char path[512];
        snprintf(path, sizeof(path), "/api/stream/%s", tid);

        if (strcmp(directMp3, "1") == 0 && strncmp(srcUrl, "http://", 7) == 0) {
            const char *p = srcUrl + 7;
            const char *slash = strchr(p, '/');
            if (slash) {
                char hbuf[128];
                int hlen = (int)(slash - p);
                if (hlen >= (int)sizeof(hbuf)) hlen = sizeof(hbuf) - 1;
                strncpy(hbuf, p, hlen);
                hbuf[hlen] = 0;
                char *colon = strchr(hbuf, ':');
                if (colon) {
                    *colon = 0;
                    port = atoi(colon + 1);
                } else {
                    port = 80;
                }
                strncpy(host, hbuf, sizeof(host) - 1);
                strncpy(path, slash, sizeof(path) - 1);
            }
        }

        int success = 0;
        int s = p_socket ? p_socket(2, 1, 0) : -1;
        if (s >= 0) {
            struct {
                uint8_t sin_len;
                uint8_t sin_family;
                uint16_t sin_port;
                uint32_t sin_addr;
                char sin_zero[8];
            } sa;
            memset(&sa, 0, sizeof(sa));
            sa.sin_family = 2;
            sa.sin_port = ((port & 0xFF) << 8) | ((port >> 8) & 0xFF);
            sa.sin_addr = p_inet_addr(host);

            if (p_connect(s, (const void *)&sa, sizeof(sa)) == 0) {
                char req[1024];
                snprintf(req, sizeof(req), "GET %s HTTP/1.0\r\nHost: %s:%d\r\nConnection: close\r\n\r\n", path, host, port);
                p_send(s, req, strlen(req), 0);

                FILE *fp = fopen(tmpPath, "wb");
                if (fp) {
                    char buf[16384];
                    int inHeader = 1;
                    long totalReceived = 0;
                    long contentLength = 0;
                    char hdrBuf[4096];
                    int hdrLen = 0;

                    while (1) {
                        long n = p_recv(s, buf, sizeof(buf), 0);
                        if (n <= 0) break;

                        if (inHeader) {
                            int copyHdr = n;
                            if (hdrLen + copyHdr > (int)sizeof(hdrBuf) - 1) {
                                copyHdr = sizeof(hdrBuf) - 1 - hdrLen;
                            }
                            memcpy(hdrBuf + hdrLen, buf, copyHdr);
                            hdrLen += copyHdr;
                            hdrBuf[hdrLen] = 0;

                            char *sep = strstr(hdrBuf, "\r\n\r\n");
                            if (sep) {
                                inHeader = 0;
                                char *cl = strstr(hdrBuf, "Content-Length:");
                                if (!cl) cl = strstr(hdrBuf, "content-length:");
                                if (cl) contentLength = atol(cl + 15);

                                int headBytes = (int)(sep - hdrBuf) + 4;
                                int bodyInHdr = hdrLen - headBytes;
                                if (bodyInHdr > 0) {
                                    fwrite(sep + 4, 1, bodyInHdr, fp);
                                    totalReceived += bodyInHdr;
                                }
                            }
                        } else {
                            fwrite(buf, 1, n, fp);
                            totalReceived += n;
                        }

                        if (!inHeader && totalReceived > 0) {
                            char pbuf[64];
                            if (contentLength > 0) {
                                int pct = (int)((totalReceived * 100) / contentLength);
                                if (pct > 100) pct = 100;
                                snprintf(pbuf, sizeof(pbuf), "%d%% (%.1f MB)", pct, (float)totalReceived / (1024.0f * 1024.0f));
                            } else {
                                snprintf(pbuf, sizeof(pbuf), "%.1f MB", (float)totalReceived / (1024.0f * 1024.0f));
                            }
                            DICT_SET(dlInfo, "progress_str", nsstr(pbuf));
                            ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
                                self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
                                SEL("onIpodDlProgress:"), dlInfo, 0);
                            if (contentLength > 0 && totalReceived >= contentLength) break;
                        }
                    }
                    fclose(fp);
                    if (totalReceived > 8000) {
                        rename(tmpPath, finalPath);
                        success = 1;
                    } else {
                        unlink(tmpPath);
                    }
                }
            }
            p_close(s);
        }

        if (!success) {
            char urlBuf[512];
            snprintf(urlBuf, sizeof(urlBuf), "%s/api/stream/%s", cstr_from(g_serverUrl), tid);
            id url = MSG1(CLS("NSURL"), "URLWithString:", nsstr(urlBuf));
            id data = url ? MSG1(CLS("NSData"), "dataWithContentsOfURL:", url) : 0;
            if (data && ((int(*)(id, SEL))objc_msgSend)(data, SEL("length")) > 8000) {
                ((int(*)(id, SEL, id, int))objc_msgSend)(data, SEL("writeToFile:atomically:"), dest, 1);
            }
        }

        ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
            self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
            SEL("onIpodDlRemoved:"), dlInfo, 1);
    }

    ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
        self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
        SEL("onDownloadDone:"), itemObj, 0);
    MSG0(pool, "drain");
}

static void trigger_download_item(id item) {
    if (!item) return;
    id tid = DICT_GET(item, "id");
    if (!tid || is_track_offline(tid) || is_track_downloading(tid)) return;
    MSG1(g_downloadingSet, "addObject:", tid);
    if (g_tableView) MSG0(g_tableView, "reloadData");
    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgDownloadTrack:"), g_delegate, item);
    if (g_currentTab != 4 && g_tabBtns[4]) {
        ((void(*)(id, SEL, id))objc_msgSend)(g_delegate, SEL("onTabPressed:"), g_tabBtns[4]);
    }
}

static void delegate_onServerDownloadQueued(id self, SEL _cmd, id itemObj) {
    update_status_badge();
    if (g_tableView) MSG0(g_tableView, "reloadData");
}

static void delegate_bgQueueServerDownload(id self, SEL _cmd, id itemObj) {
    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");
    const char *srcUrl = cstr_from(DICT_GET(itemObj, "source_url"));
    const char *title = cstr_from(DICT_GET(itemObj, "title"));
    if (srcUrl[0]) {
        char escUrl[512], escTitle[256], body[1024], postUrl[256];
        json_escape_str(srcUrl, escUrl, sizeof(escUrl));
        json_escape_str(title[0] ? title : "Mars Audio", escTitle, sizeof(escTitle));
        snprintf(body, sizeof(body), "{\"source_url\":\"%s\",\"title\":\"%s\"}", escUrl, escTitle);
        snprintf(postUrl, sizeof(postUrl), "%s/api/downloads", cstr_from(g_serverUrl));
        http_post_json(postUrl, body);
    }

    ((void(*)(id, SEL, SEL, id, int))objc_msgSend)(
        self, SEL("performSelectorOnMainThread:withObject:waitUntilDone:"),
        SEL("onServerDownloadQueued:"), itemObj, 0);

    /* Poll server downloads for up to ~90s and sync automatically as soon as completed */
    if (!g_pollActive) {
        g_pollActive = 1;
        for (int step = 0; step < 22; step++) {
            sleep(4);
            char dlUrl[256];
            snprintf(dlUrl, sizeof(dlUrl), "%s/api/downloads", cstr_from(g_serverUrl));
            id dls = fetch_json_url(dlUrl);
            int anyActive = 0;
            int n = COUNT(dls);
            for (int i = 0; i < n; i++) {
                id d = OBJ_AT(dls, i);
                const char *st = cstr_from(DICT_GET(d, "status"));
                if (strcmp(st, "pending") == 0 || strcmp(st, "downloading") == 0 || strcmp(st, "converting") == 0) {
                    anyActive = 1;
                }
            }
            delegate_bgSyncServer(self, _cmd, 0);
            if (g_currentTab == 3 && g_searchMode == 3) {
                delegate_bgSearchServer(self, _cmd, nsstr(""));
            }
            if (!anyActive && step >= 1) break;
        }
        g_pollActive = 0;
    }

    MSG0(pool, "drain");
}

static void trigger_server_download(id item) {
    if (!item) return;
    id tid = DICT_GET(item, "id");
    id srcUrl = DICT_GET(item, "source_url");
    id title = DICT_GET(item, "title");
    const char *directMp3 = cstr_from(DICT_GET(item, "direct_mp3"));
    const char *isSrvLib = cstr_from(DICT_GET(item, "is_server_lib"));

    /* 1. If already a server library/audiobook item, download directly to iPod */
    if (strcmp(isSrvLib, "1") == 0) {
        trigger_download_item(item);
        return;
    }

    /* 2. If it has a direct MP3 URL (e.g. Podcast Episode or Audiobook MP3), download directly to iPod AND queue on Mars server! */
    if (strcmp(directMp3, "1") == 0 && srcUrl) {
        trigger_download_item(item);
        if (!is_server_queued(srcUrl)) {
            MSG1(g_serverQueuedSet, "addObject:", srcUrl);
            MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
                 SEL("bgQueueServerDownload:"), g_delegate, item);
        }
        return;
    }

    /* 3. YouTube Audio / YouTube Audiobook / LibriVox ZIP / Podcast RSS -> queue on Mars server & auto-sync to iPod */
    id key = srcUrl ? srcUrl : tid;
    if (!key || is_server_queued(key)) return;
    MSG1(g_serverQueuedSet, "addObject:", key);
    if (tid) MSG1(g_serverQueuedSet, "addObject:", tid);
    if (title) MSG1(g_autoOfflineTitles, "addObject:", title);
    if (g_tableView) MSG0(g_tableView, "reloadData");

    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgQueueServerDownload:"), g_delegate, item);
    if (g_currentTab != 4 && g_tabBtns[4]) {
        ((void(*)(id, SEL, id))objc_msgSend)(g_delegate, SEL("onTabPressed:"), g_tabBtns[4]);
    }
}

/* ─── UI Action Handlers ─────────────────────────────────────────────────── */
static void start_search_now(void) {
    if (g_searchField) {
        MSG0(g_searchField, "resignFirstResponder");
        id q = MSG0(g_searchField, "text");
        if (q) {
            if (g_lastSearchQuery) MSG0(g_lastSearchQuery, "release");
            g_lastSearchQuery = MSG0(q, "retain");
        }
    }
    id qToUse = g_lastSearchQuery ? g_lastSearchQuery : nsstr("");
    if (g_searchMode != 3 && strlen(cstr_from(qToUse)) == 0) {
        /* Provide default discovery query if empty */
        if (g_searchMode == 1) qToUse = nsstr("podcast brasil");
        else if (g_searchMode == 2) qToUse = nsstr("machado de assis");
        else qToUse = nsstr("a");
    }
    g_isSearching = 1;
    build_subbar_for_tab();
    rebuild_display_rows();
    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgSearchServer:"), g_delegate, qToUse);
}

static void delegate_onTabPressed(id self, SEL _cmd, id sender) {
    if (g_searchField) MSG0(g_searchField, "resignFirstResponder");
    int tag = ((int(*)(id, SEL))objc_msgSend)(sender, SEL("tag"));
    g_currentTab = tag;
    for (int i = 0; i < 5; i++) {
        MSG1(g_tabBtns[i], "setBackgroundColor:", (i == tag) ? col_bgActive : col_bgHeader);
        MSG_INT2(g_tabBtns[i], "setTitleColor:forState:", (int)((i == tag) ? col_pink : col_subText), 0);
    }
    if (tag == 4) {
        MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
             SEL("bgRefreshDownloadsTab:"), g_delegate, 0);
    }
    build_subbar_for_tab();
    rebuild_display_rows();
    if (g_tableView && COUNT(g_displayRows) > 0) {
        CGRect topRect = { 0.0f, 0.0f, 1.0f, 1.0f };
        ((void(*)(id, SEL, CGRect, int))objc_msgSend)(g_tableView, SEL("scrollRectToVisible:animated:"), topRect, 0);
    }
}

static void delegate_onSearchCatPressed(id self, SEL _cmd, id sender) {
    if (g_searchField) {
        id q = MSG0(g_searchField, "text");
        if (q) {
            if (g_lastSearchQuery) MSG0(g_lastSearchQuery, "release");
            g_lastSearchQuery = MSG0(q, "retain");
        }
        MSG0(g_searchField, "resignFirstResponder");
    }
    int cat = ((int(*)(id, SEL))objc_msgSend)(sender, SEL("tag"));
    g_searchMode = cat;
    build_subbar_for_tab();
    if (cat == 3 || (g_lastSearchQuery && strlen(cstr_from(g_lastSearchQuery)) > 0)) {
        start_search_now();
    }
}

static void delegate_onFilterEdited(id self, SEL _cmd, id sender) {
    id txt = MSG0(sender, "text");
    if (g_filterText) MSG0(g_filterText, "release");
    g_filterText = MSG0(txt ? txt : nsstr(""), "retain");
    rebuild_display_rows();
}

static int delegate_textFieldShouldReturn(id self, SEL _cmd, id tf) {
    MSG0(tf, "resignFirstResponder");
    if (g_currentTab == 3) {
        if (g_searchMode == 3) g_searchMode = 0;
        start_search_now();
    }
    return 1;
}

static void delegate_onServerSearch(id self, SEL _cmd, id sender) {
    if (g_searchMode == 3 && g_searchField && strlen(cstr_from(MSG0(g_searchField, "text"))) > 0) {
        g_searchMode = 0;
    }
    start_search_now();
}

static void delegate_onSyncPressed(id self, SEL _cmd, id sender) {
    MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr("Sincronizando..."), 0);
    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgSyncServer:"), self, 0);
}

static void delegate_onBackPlaylist(id self, SEL _cmd, id sender) {
    if (g_selectedPlaylist) {
        MSG0(g_selectedPlaylist, "release");
        g_selectedPlaylist = 0;
    }
    build_subbar_for_tab();
    rebuild_display_rows();
}

static void delegate_onDownloadPlaylist(id self, SEL _cmd, id sender) {
    int n = COUNT(g_displayRows);
    for (int i = 0; i < n; i++) {
        id t = OBJ_AT(g_displayRows, i);
        trigger_download_item(t);
    }
}

static void play_track_item(id item) {
    if (!item) return;
    int idx = -1;
    int n = COUNT(g_displayRows);
    for (int i = 0; i < n; i++) {
        if (OBJ_AT(g_displayRows, i) == item) {
            idx = i;
            break;
        }
    }
    MSG0(g_queue, "removeAllObjects");
    MSG1(g_queue, "addObjectsFromArray:", g_displayRows);
    g_queueIndex = (idx >= 0) ? idx : 0;
    start_current_queue_track();
}

static void remove_track_offline(id track) {
    if (!track) return;
    id tid = DICT_GET(track, "id");
    if (!tid) return;

    id fm = MSG0(CLS("NSFileManager"), "defaultManager");
    id fn = MSG1(tid, "stringByAppendingString:", nsstr(".mp3"));

    if (g_docsOfflineDir) {
        id docFile = MSG1(g_docsOfflineDir, "stringByAppendingPathComponent:", fn);
        ((int(*)(id, SEL, id, id *))objc_msgSend)(fm, SEL("removeItemAtPath:error:"), docFile, 0);
    }
    if (g_bundleOfflineDir) {
        id bunFile = MSG1(g_bundleOfflineDir, "stringByAppendingPathComponent:", fn);
        ((int(*)(id, SEL, id, id *))objc_msgSend)(fm, SEL("removeItemAtPath:error:"), bunFile, 0);
    }

    refresh_offline_set();
    update_status_badge();
    rebuild_display_rows();
}

static void delegate_bgDeleteTrackServer(id self, SEL _cmd, id track) {
    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");
    id tid = track ? DICT_GET(track, "id") : 0;
    const char *kind = track ? cstr_from(DICT_GET(track, "kind")) : "";
    if (strcmp(kind, "dl_status") == 0 && tid) {
        char urlBuf[512];
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/downloads/%s", cstr_from(g_serverUrl), cstr_from(tid));
        http_delete(urlBuf);
    } else if (tid) {
        char urlBuf[512];
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/library/%s", cstr_from(g_serverUrl), cstr_from(tid));
        http_delete(urlBuf);
    }
    MSG0(pool, "drain");
}

static void delegate_bgUpdateTrackServer(id self, SEL _cmd, id track) {
    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");
    id tid = track ? DICT_GET(track, "id") : 0;
    if (tid) {
        const char *title = cstr_from(DICT_GET(track, "title"));
        const char *artist = cstr_from(DICT_GET(track, "artist"));
        char escT[256], escA[256], body[512], urlBuf[256];
        json_escape_str(title, escT, sizeof(escT));
        json_escape_str(artist, escA, sizeof(escA));
        snprintf(body, sizeof(body), "{\"title\":\"%s\",\"artist\":\"%s\"}", escT, escA);
        snprintf(urlBuf, sizeof(urlBuf), "%s/api/library/%s", cstr_from(g_serverUrl), cstr_from(tid));
        http_put_json(urlBuf, body);
    }
    MSG0(pool, "drain");
}

static void delete_track_from_server(id track) {
    if (!track) return;
    id tid = DICT_GET(track, "id");
    if (!tid) return;

    if (g_currentTrack) {
        id curId = DICT_GET(g_currentTrack, "id");
        if (curId && strcmp(cstr_from(curId), cstr_from(tid)) == 0) {
            if (g_player) {
                MSG0(g_player, "pause");
                MSG0(g_player, "release");
                g_player = 0;
                g_isPlaying = 0;
            }
            MSG0(g_currentTrack, "release");
            g_currentTrack = 0;
            update_player_ui();
        }
    }

    remove_track_offline(track);

    const char *tidStr = cstr_from(tid);
    int n = COUNT(g_library);
    for (int i = 0; i < n; i++) {
        id t = OBJ_AT(g_library, i);
        id curId = DICT_GET(t, "id");
        if (curId && strcmp(cstr_from(curId), tidStr) == 0) {
            MSG1(g_library, "removeObjectAtIndex:", (id)i);
            break;
        }
    }
    save_user_library_cache();

    int sn = COUNT(g_searchResults);
    for (int i = 0; i < sn; i++) {
        id st = OBJ_AT(g_searchResults, i);
        id sid = DICT_GET(st, "id");
        if (sid && strcmp(cstr_from(sid), tidStr) == 0) {
            MSG1(g_searchResults, "removeObjectAtIndex:", (id)i);
            break;
        }
    }

    rebuild_display_rows();

    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgDeleteTrackServer:"), g_delegate, track);
}

static void remove_track_from_current_playlist(id track) {
    if (!g_selectedPlaylist || !track) return;
    id pid = DICT_GET(g_selectedPlaylist, "id");
    id tid = DICT_GET(track, "id");
    if (!pid || !tid) return;

    id pts = MSG1(g_playlistTracks, "objectForKey:", pid);
    if (pts) {
        int n = COUNT(pts);
        for (int i = 0; i < n; i++) {
            id t = OBJ_AT(pts, i);
            id curId = DICT_GET(t, "id");
            if (curId && strcmp(cstr_from(curId), cstr_from(tid)) == 0) {
                ((void(*)(id, SEL, int))objc_msgSend)(pts, SEL("removeObjectAtIndex:"), i);
                break;
            }
        }
    }
    rebuild_display_rows();

    char urlBuf[512];
    snprintf(urlBuf, sizeof(urlBuf), "%s/api/playlists/%s/tracks/%s",
             cstr_from(g_serverUrl), cstr_from(pid), cstr_from(tid));
    http_delete(urlBuf);
}

static void show_track_options_sheet(id item) {
    if (!item) return;
    if (g_activeActionTrack) MSG0(g_activeActionTrack, "release");
    g_activeActionTrack = MSG0(item, "retain");

    const char *title = cstr_from(DICT_GET(item, "title"));
    const char *kind = cstr_from(DICT_GET(item, "kind"));
    id tid = DICT_GET(item, "id");
    int off = is_track_offline(tid);

    char sheetTitle[128];
    if (title[0]) {
        snprintf(sheetTitle, sizeof(sheetTitle), "Opcoes: %s", title);
    } else {
        snprintf(sheetTitle, sizeof(sheetTitle), "Opcoes da Musica");
    }

    id sheet = MSG0(MSG0(CLS("UIActionSheet"), "alloc"), "init");
    MSG1(sheet, "setTitle:", nsstr(sheetTitle));
    MSG1(sheet, "setDelegate:", g_delegate);
    ((void(*)(id, SEL, int))objc_msgSend)(sheet, SEL("setActionSheetStyle:"), 1);

    g_actionSheetPlayIdx = -1;
    g_actionSheetEditIdx = -1;
    g_actionSheetToggleOfflineIdx = -1;
    g_actionSheetRemovePlaylistIdx = -1;
    g_actionSheetDeleteServerIdx = -1;
    g_actionSheetCancelIdx = -1;

    if (strcmp(kind, "dl_status") == 0) {
        g_actionSheetDeleteServerIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Cancelar / Excluir Download"));
        ((void(*)(id, SEL, int))objc_msgSend)(sheet, SEL("setDestructiveButtonIndex:"), g_actionSheetDeleteServerIdx);
    } else {
        g_actionSheetPlayIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Tocar Agora"));
        g_actionSheetEditIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Editar Titulo / Artista"));

        if (off) {
            g_actionSheetToggleOfflineIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Remover do iPod"));
        } else {
            g_actionSheetToggleOfflineIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Baixar p/ iPod"));
        }

        if (g_currentTab == 1 && g_selectedPlaylist) {
            g_actionSheetRemovePlaylistIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Remover da Playlist"));
        }

        g_actionSheetDeleteServerIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Excluir do Servidor"));
        ((void(*)(id, SEL, int))objc_msgSend)(sheet, SEL("setDestructiveButtonIndex:"), g_actionSheetDeleteServerIdx);
    }

    g_actionSheetCancelIdx = ((int(*)(id, SEL, id))objc_msgSend)(sheet, SEL("addButtonWithTitle:"), nsstr("Cancelar"));
    ((void(*)(id, SEL, int))objc_msgSend)(sheet, SEL("setCancelButtonIndex:"), g_actionSheetCancelIdx);

    ((void(*)(id, SEL, id))objc_msgSend)(sheet, SEL("showInView:"), g_window);
    MSG0(sheet, "autorelease");
}

static void delegate_onRowMoreOptions(id self, SEL _cmd, id sender) {
    int row = ((int(*)(id, SEL))objc_msgSend)(sender, SEL("tag"));
    if (row < 0 || row >= COUNT(g_displayRows)) return;
    id item = OBJ_AT(g_displayRows, row);
    show_track_options_sheet(item);
}

static void show_edit_modal(id track) {
    if (!track) return;
    if (g_editOverlay) {
        MSG0(g_editOverlay, "removeFromSuperview");
        MSG0(g_editOverlay, "release");
        g_editOverlay = 0;
    }

    const char *curTitle = cstr_from(DICT_GET(track, "title"));
    const char *curArtist = cstr_from(DICT_GET(track, "artist"));

    CGRect fullRect = { 0.0f, 0.0f, 320.0f, 480.0f };
    g_editOverlay = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", fullRect);
    id ovColor = MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.0f, 0.0f, 0.0f, 0.75f);
    MSG1(g_editOverlay, "setBackgroundColor:", ovColor);

    CGRect cardRect = { 16.0f, 42.0f, 288.0f, 215.0f };
    id card = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", cardRect);
    MSG1(card, "setBackgroundColor:", col_bgCard);
    id layer = MSG0(card, "layer");
    if (layer) {
        MSG_FLT(layer, "setCornerRadius:", 10.0f);
        MSG_FLT(layer, "setBorderWidth:", 1.5f);
        id cgPink = MSG0(col_pink, "CGColor");
        ((void(*)(id, SEL, id))objc_msgSend)(layer, SEL("setBorderColor:"), cgPink);
        MSG_INT(layer, "setMasksToBounds:", 1);
    }

    CGRect htRect = { 12.0f, 10.0f, 264.0f, 22.0f };
    MSG1(card, "addSubview:", make_label(htRect, "Editar Musica", col_white, 15.0f, 1, 1));

    CGRect l1Rect = { 14.0f, 36.0f, 260.0f, 16.0f };
    MSG1(card, "addSubview:", make_label(l1Rect, "Titulo:", col_cyan, 11.0f, 1, 0));

    CGRect tf1Rect = { 14.0f, 54.0f, 260.0f, 30.0f };
    g_editTitleField = MSG_RECT(MSG0(CLS("UITextField"), "alloc"), "initWithFrame:", tf1Rect);
    MSG1(g_editTitleField, "setBackgroundColor:", col_bgBlack);
    MSG1(g_editTitleField, "setTextColor:", col_white);
    MSG1(g_editTitleField, "setText:", nsstr(curTitle));
    MSG_INT(g_editTitleField, "setBorderStyle:", 3);
    id f1 = ((id(*)(id, SEL, float))objc_msgSend)(CLS("UIFont"), SEL("systemFontOfSize:"), 13.0f);
    MSG1(g_editTitleField, "setFont:", f1);
    MSG1(card, "addSubview:", g_editTitleField);

    CGRect l2Rect = { 14.0f, 90.0f, 260.0f, 16.0f };
    MSG1(card, "addSubview:", make_label(l2Rect, "Artista:", col_cyan, 11.0f, 1, 0));

    CGRect tf2Rect = { 14.0f, 108.0f, 260.0f, 30.0f };
    g_editArtistField = MSG_RECT(MSG0(CLS("UITextField"), "alloc"), "initWithFrame:", tf2Rect);
    MSG1(g_editArtistField, "setBackgroundColor:", col_bgBlack);
    MSG1(g_editArtistField, "setTextColor:", col_white);
    MSG1(g_editArtistField, "setText:", nsstr(curArtist));
    MSG_INT(g_editArtistField, "setBorderStyle:", 3);
    MSG1(g_editArtistField, "setFont:", f1);
    MSG1(card, "addSubview:", g_editArtistField);

    CGRect bCancelRect = { 14.0f, 158.0f, 120.0f, 38.0f };
    id btnCancel = make_button(bCancelRect, "Cancelar", col_bgBlack, col_subText, 13.0f, SEL("onEditCancel:"));
    MSG1(card, "addSubview:", btnCancel);

    CGRect bSaveRect = { 154.0f, 158.0f, 120.0f, 38.0f };
    id btnSave = make_button(bSaveRect, "Salvar", col_pink, col_white, 13.0f, SEL("onEditSave:"));
    MSG1(card, "addSubview:", btnSave);

    MSG1(g_editOverlay, "addSubview:", card);
    MSG1(g_window, "addSubview:", g_editOverlay);

    MSG0(g_editTitleField, "becomeFirstResponder");
}

static void delegate_onEditSave(id self, SEL _cmd, id sender) {
    if (!g_activeActionTrack) return;

    id newTitleNs = g_editTitleField ? MSG0(g_editTitleField, "text") : 0;
    id newArtistNs = g_editArtistField ? MSG0(g_editArtistField, "text") : 0;
    const char *newTitle = newTitleNs ? cstr_from(newTitleNs) : "";
    const char *newArtist = newArtistNs ? cstr_from(newArtistNs) : "";

    if (!newTitle[0]) newTitle = "Sem titulo";
    if (!newArtist[0]) newArtist = "Desconhecido";

    DICT_SET(g_activeActionTrack, "title", nsstr(newTitle));
    DICT_SET(g_activeActionTrack, "artist", nsstr(newArtist));

    id tid = DICT_GET(g_activeActionTrack, "id");
    if (tid) {
        const char *tidStr = cstr_from(tid);
        int n = COUNT(g_library);
        for (int i = 0; i < n; i++) {
            id t = OBJ_AT(g_library, i);
            id curId = DICT_GET(t, "id");
            if (curId && strcmp(cstr_from(curId), tidStr) == 0) {
                DICT_SET(t, "title", nsstr(newTitle));
                DICT_SET(t, "artist", nsstr(newArtist));
                break;
            }
        }
    }
    save_user_library_cache();

    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgUpdateTrackServer:"), g_delegate, g_activeActionTrack);

    dismiss_edit_modal();

    rebuild_display_rows();
    MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr("Musica Atualizada"), 0);
}

static void dismiss_edit_modal(void) {
    if (g_editTitleField) {
        MSG0(g_editTitleField, "resignFirstResponder");
        g_editTitleField = 0;
    }
    if (g_editArtistField) {
        MSG0(g_editArtistField, "resignFirstResponder");
        g_editArtistField = 0;
    }
    if (g_editOverlay) {
        MSG0(g_editOverlay, "removeFromSuperview");
        MSG0(g_editOverlay, "release");
        g_editOverlay = 0;
    }
}

static void delegate_onEditCancel(id self, SEL _cmd, id sender) {
    dismiss_edit_modal();
}

static void delegate_actionSheetClickedButtonAtIndex(id self, SEL _cmd, id sheet, int buttonIndex) {
    if (!g_activeActionTrack) return;
    id track = g_activeActionTrack;

    if (buttonIndex == g_actionSheetCancelIdx) {
        return;
    }

    if (buttonIndex == g_actionSheetPlayIdx) {
        play_track_item(track);
    } else if (buttonIndex == g_actionSheetEditIdx) {
        show_edit_modal(track);
    } else if (buttonIndex == g_actionSheetToggleOfflineIdx) {
        id tid = DICT_GET(track, "id");
        if (is_track_offline(tid)) {
            remove_track_offline(track);
            MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr("Removida do iPod"), 0);
        } else {
            trigger_download_item(track);
        }
    } else if (buttonIndex == g_actionSheetRemovePlaylistIdx) {
        remove_track_from_current_playlist(track);
        MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr("Removida da Playlist"), 0);
    } else if (buttonIndex == g_actionSheetDeleteServerIdx) {
        const char *kind = cstr_from(DICT_GET(track, "kind"));
        if (strcmp(kind, "dl_status") == 0 || strcmp(kind, "srv_dl") == 0) {
            delegate_bgDeleteTrackServer(self, _cmd, track);
            int dn = COUNT(g_serverDownloads);
            id tid = DICT_GET(track, "id");
            for (int i = 0; i < dn; i++) {
                id st = OBJ_AT(g_serverDownloads, i);
                if (DICT_GET(st, "id") == tid) {
                    ((void(*)(id, SEL, int))objc_msgSend)(g_serverDownloads, SEL("removeObjectAtIndex:"), i);
                    break;
                }
            }
            int sn = COUNT(g_searchResults);
            for (int i = 0; i < sn; i++) {
                id st = OBJ_AT(g_searchResults, i);
                if (DICT_GET(st, "id") == tid) {
                    ((void(*)(id, SEL, int))objc_msgSend)(g_searchResults, SEL("removeObjectAtIndex:"), i);
                    break;
                }
            }
            rebuild_display_rows();
            MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr("Download Cancelado"), 0);
        } else {
            delete_track_from_server(track);
            MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr("Excluida do Servidor"), 0);
        }
    }
}

static void delegate_onRowSaveOffline(id self, SEL _cmd, id sender) {
    int row = ((int(*)(id, SEL))objc_msgSend)(sender, SEL("tag"));
    if (row >= 0 && row < COUNT(g_displayRows)) {
        id item = OBJ_AT(g_displayRows, row);
        id tid = DICT_GET(item, "id");
        if (g_currentTab == 3) {
            trigger_server_download(item);
        } else if (g_currentTab == 4) {
            const char *kind = cstr_from(DICT_GET(item, "kind"));
            if (strcmp(kind, "srv_dl") == 0) {
                const char *st = cstr_from(DICT_GET(item, "status"));
                if (strcmp(st, "completed") == 0) {
                    if (is_track_offline(tid)) {
                        show_track_options_sheet(item);
                    } else {
                        trigger_download_item(item);
                    }
                } else {
                    show_track_options_sheet(item);
                }
            }
        } else if (is_track_offline(tid)) {
            show_track_options_sheet(item);
        } else {
            trigger_download_item(item);
        }
    }
}

static void delegate_onPlayAll(id self, SEL _cmd, id sender) {
    int n = COUNT(g_displayRows);
    if (n == 0) return;
    MSG0(g_queue, "removeAllObjects");
    MSG1(g_queue, "addObjectsFromArray:", g_displayRows);
    g_queueIndex = 0;
    start_current_queue_track();
}

static void delegate_onShuffleAll(id self, SEL _cmd, id sender) {
    int n = COUNT(g_displayRows);
    if (n == 0) return;
    MSG0(g_queue, "removeAllObjects");
    MSG1(g_queue, "addObjectsFromArray:", g_displayRows);
    srand(time(0));
    for (int i = n - 1; i > 0; i--) {
        int j = (int)(((double)(rand() & 0x7fff) / 32768.0) * (double)(i + 1));
        if (j < 0) j = 0;
        if (j > i) j = i;
        ((void(*)(id, SEL, int, int))objc_msgSend)(g_queue, SEL("exchangeObjectAtIndex:withObjectAtIndex:"), i, j);
    }
    g_queueIndex = 0;
    start_current_queue_track();
}

static void delegate_onTogglePlay(id self, SEL _cmd, id sender) {
    if (!g_currentTrack) {
        delegate_onPlayAll(self, _cmd, sender);
        return;
    }
    if (g_isPlaying) {
        if (g_player) MSG0(g_player, "pause");
        g_isPlaying = 0;
    } else {
        if (g_player) MSG0(g_player, "play");
        g_isPlaying = 1;
    }
    update_player_ui();
}

static void delegate_onNext(id self, SEL _cmd, id sender) {
    int n = COUNT(g_queue);
    if (n == 0) return;
    g_queueIndex++;
    if (g_queueIndex >= n) g_queueIndex = 0;
    start_current_queue_track();
}

static void delegate_onPrev(id self, SEL _cmd, id sender) {
    int n = COUNT(g_queue);
    if (n == 0) return;
    g_queueIndex--;
    if (g_queueIndex < 0) g_queueIndex = n - 1;
    start_current_queue_track();
}

static void delegate_onSliderTouchDown(id self, SEL _cmd, id slider) {
    g_isSeeking = 1;
}

static void delegate_onSliderTouchUp(id self, SEL _cmd, id slider) {
    float val = ((float(*)(id, SEL))objc_msgSend)(slider, SEL("value"));
    if (g_player && g_durSec > 0.5 && pCMTimeMakeWithSeconds) {
        double targetSec = (double)val * g_durSec;
        g_curSec = targetSec;
        CMTime t = pCMTimeMakeWithSeconds(targetSec, 1000);
        ((void(*)(id, SEL, CMTime))objc_msgSend)(g_player, SEL("seekToTime:"), t);
    }
    g_isSeeking = 0;
    update_player_ui();
}

static void delegate_onTrackEnded(id self, SEL _cmd, id note) {
    g_isPlaying = 0;
    delegate_onNext(self, _cmd, 0);
}

static void delegate_onTimer(id self, SEL _cmd, id timer) {
    if (g_currentTab == 4) {
        g_dlPollCounter++;
        if (g_dlPollCounter >= 3) {
            g_dlPollCounter = 0;
            MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
                 SEL("bgRefreshDownloadsTab:"), g_delegate, 0);
        }
    }
    if (!g_player) return;
    int plStatus = ((int(*)(id, SEL))objc_msgSend)(g_player, SEL("status"));
    if (plStatus == 2 /* AVPlayerStatusFailed */) {
        MSG0(g_player, "pause");
        MSG0(g_player, "release");
        g_player = 0;
        g_isPlaying = 0;
        update_player_ui();
        MSG_INT2(g_statusBtn, "setTitle:forState:", (int)nsstr("Erro no Stream"), 0);
        return;
    }
    if (!g_isPlaying) return;
    CMTime cur = {0};
    ((void(*)(CMTime *, id, SEL))objc_msgSend_stret)(&cur, g_player, SEL("currentTime"));
    double c = pCMTimeGetSeconds ? pCMTimeGetSeconds(cur) : 0.0;
    if (c >= 0.0 && c < 360000.0) g_curSec = c;

    id item = MSG0(g_player, "currentItem");
    if (item && ((int(*)(id, SEL, SEL))objc_msgSend)(item, SEL("respondsToSelector:"), SEL("duration"))) {
        CMTime dur = {0};
        ((void(*)(CMTime *, id, SEL))objc_msgSend_stret)(&dur, item, SEL("duration"));
        double d = pCMTimeGetSeconds ? pCMTimeGetSeconds(dur) : 0.0;
        if (d > 0.5 && d < 360000.0) g_durSec = d;
    }
    update_player_ui();
}

/* ─── UITableView DataSource & Delegate (60 FPS Native Cell Reuse!) ──────── */
static int delegate_numberOfRows(id self, SEL _cmd, id tv, int section) {
    return COUNT(g_displayRows);
}

static void delegate_scrollViewWillBeginDragging(id self, SEL _cmd, id scrollView) {
    if (g_searchField) MSG0(g_searchField, "resignFirstResponder");
}

static void delegate_willDisplayCell(id self, SEL _cmd, id tv, id cell, id indexPath) {
    int row = ((int(*)(id, SEL))objc_msgSend)(indexPath, SEL("row"));
    int isCurrent = 0;
    if (row >= 0 && row < COUNT(g_displayRows) && g_currentTrack) {
        id item = OBJ_AT(g_displayRows, row);
        id tid = DICT_GET(item, "id");
        id curId = DICT_GET(g_currentTrack, "id");
        if (tid && curId && strcmp(cstr_from(tid), cstr_from(curId)) == 0) {
            isCurrent = 1;
        }
    }
    id bg = isCurrent ? col_bgActive : (((row & 1) == 0) ? col_bgBlack : col_bgHeader);
    MSG1(cell, "setBackgroundColor:", bg);
    id cv = MSG0(cell, "contentView");
    if (cv) MSG1(cv, "setBackgroundColor:", bg);
    id tl = MSG0(cell, "textLabel");
    if (tl) MSG1(tl, "setBackgroundColor:", bg);
    id dl = MSG0(cell, "detailTextLabel");
    if (dl) MSG1(dl, "setBackgroundColor:", bg);
}

static id delegate_cellForRow(id self, SEL _cmd, id tv, id indexPath) {
    id reuseId = nsstr("MarsCell");
    id cell = MSG1(tv, "dequeueReusableCellWithIdentifier:", reuseId);
    if (!cell) {
        /* UITableViewCellStyleSubtitle = 3 */
        cell = ((id(*)(id, SEL, int, id))objc_msgSend)(
            MSG0(CLS("UITableViewCell"), "alloc"),
            SEL("initWithStyle:reuseIdentifier:"), 3, reuseId);
        MSG_INT(cell, "setSelectionStyle:", 2);

        id tl = MSG0(cell, "textLabel");
        MSG1(tl, "setBackgroundColor:", MSG0(CLS("UIColor"), "clearColor"));
        id f1 = ((id(*)(id, SEL, float))objc_msgSend)(CLS("UIFont"), SEL("boldSystemFontOfSize:"), 13.0f);
        MSG1(tl, "setFont:", f1);

        id dl = MSG0(cell, "detailTextLabel");
        MSG1(dl, "setBackgroundColor:", MSG0(CLS("UIColor"), "clearColor"));
        id f2 = ((id(*)(id, SEL, float))objc_msgSend)(CLS("UIFont"), SEL("systemFontOfSize:"), 11.0f);
        MSG1(dl, "setFont:", f2);

        CGRect accRect = { 0.0f, 0.0f, 84.0f, 30.0f };
        id accContainer = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", accRect);
        MSG1(accContainer, "setBackgroundColor:", MSG0(CLS("UIColor"), "clearColor"));

        CGRect b1Rect = { 0.0f, 1.0f, 50.0f, 28.0f };
        id btnAction = make_button(b1Rect, "+ iPod", col_bgCard, col_cyan, 10.0f, SEL("onRowSaveOffline:"));
        MSG_INT(btnAction, "setTag:", 1001);
        MSG1(accContainer, "addSubview:", btnAction);

        CGRect b2Rect = { 54.0f, 1.0f, 28.0f, 28.0f };
        id btnMore = make_button(b2Rect, "...", col_bgCard, col_white, 12.0f, SEL("onRowMoreOptions:"));
        MSG_INT(btnMore, "setTag:", 1002);
        MSG1(accContainer, "addSubview:", btnMore);

        MSG1(cell, "setAccessoryView:", accContainer);
    }

    int row = ((int(*)(id, SEL))objc_msgSend)(indexPath, SEL("row"));
    if (row < 0 || row >= COUNT(g_displayRows)) return cell;

    id item = OBJ_AT(g_displayRows, row);
    id tl = MSG0(cell, "textLabel");
    id dl = MSG0(cell, "detailTextLabel");
    id accContainer = MSG0(cell, "accessoryView");
    id subviews = accContainer ? MSG0(accContainer, "subviews") : 0;
    id btnAction = (subviews && COUNT(subviews) > 0) ? OBJ_AT(subviews, 0) : 0;
    id btnMore = (subviews && COUNT(subviews) > 1) ? OBJ_AT(subviews, 1) : 0;

    if (btnAction) MSG_INT(btnAction, "setTag:", row);
    if (btnMore) {
        MSG_INT(btnMore, "setTag:", row);
        MSG_INT(btnMore, "setHidden:", 0);
    }

    if (g_currentTab == 1 && !g_selectedPlaylist) {
        /* Playlist row */
        const char *name = cstr_from(DICT_GET(item, "name"));
        id pid = DICT_GET(item, "id");
        id pts = pid ? MSG1(g_playlistTracks, "objectForKey:", pid) : 0;
        char sub[64];
        snprintf(sub, sizeof(sub), "%d faixas sincronizadas", COUNT(pts));
        MSG1(tl, "setText:", nsstr(name[0] ? name : "Playlist"));
        MSG1(tl, "setTextColor:", col_white);
        MSG1(dl, "setText:", nsstr(sub));
        MSG1(dl, "setTextColor:", col_cyan);
        MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Abrir >"), 0);
        MSG1(btnAction, "setBackgroundColor:", col_pink);
        MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_white, 0);
        MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
        if (btnMore) MSG_INT(btnMore, "setHidden:", 1);
    } else if (g_currentTab == 4) {
        /* Downloads Tab */
        const char *title = cstr_from(DICT_GET(item, "title"));
        const char *kind = cstr_from(DICT_GET(item, "kind"));
        id tid = DICT_GET(item, "id");

        MSG1(tl, "setText:", nsstr(title[0] ? title : "Download"));
        MSG1(tl, "setTextColor:", col_white);

        if (strcmp(kind, "info_label") == 0) {
            const char *sub = cstr_from(DICT_GET(item, "artist"));
            MSG1(dl, "setText:", nsstr(sub));
            MSG1(dl, "setTextColor:", col_subText);
            if (btnAction) {
                MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("-"), 0);
                MSG1(btnAction, "setBackgroundColor:", col_bgCard);
                MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_subText, 0);
                MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
            }
            if (btnMore) MSG_INT(btnMore, "setHidden:", 1);
        } else if (strcmp(kind, "ipod_dl") == 0) {
            const char *prog = cstr_from(DICT_GET(item, "progress_str"));
            char sub[256];
            snprintf(sub, sizeof(sub), "[iPod] Baixando: %s", prog[0] ? prog : "0%");
            MSG1(dl, "setText:", nsstr(sub));
            MSG1(dl, "setTextColor:", col_cyan);
            if (btnAction) {
                MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("iPod..."), 0);
                MSG1(btnAction, "setBackgroundColor:", col_bgCard);
                MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_cyan, 0);
                MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
            }
            if (btnMore) MSG_INT(btnMore, "setHidden:", 1);
        } else if (strcmp(kind, "srv_dl") == 0) {
            const char *st = cstr_from(DICT_GET(item, "status"));
            const char *prog = cstr_from(DICT_GET(item, "progress"));
            char sub[256];
            int isCompl = (strcmp(st, "completed") == 0);
            int isFail = (strcmp(st, "failed") == 0);

            if (isCompl) {
                int off = is_track_offline(tid);
                if (off) {
                    snprintf(sub, sizeof(sub), "[Servidor: OK] Já salvo no iPod");
                    MSG1(dl, "setTextColor:", col_green);
                    if (btnAction) {
                        MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Salva"), 0);
                        MSG1(btnAction, "setBackgroundColor:", col_bgCard);
                        MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_green, 0);
                        MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
                    }
                } else {
                    snprintf(sub, sizeof(sub), "[Servidor: Concluído] Pronto para o iPod");
                    MSG1(dl, "setTextColor:", col_cyan);
                    if (btnAction) {
                        MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("+ iPod"), 0);
                        MSG1(btnAction, "setBackgroundColor:", col_pink);
                        MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_white, 0);
                        MSG_INT(btnAction, "setUserInteractionEnabled:", 1);
                    }
                }
            } else if (isFail) {
                snprintf(sub, sizeof(sub), "[Servidor: Falhou]");
                MSG1(dl, "setTextColor:", col_pink);
                if (btnAction) {
                    MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Excluir"), 0);
                    MSG1(btnAction, "setBackgroundColor:", col_bgCard);
                    MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_pink, 0);
                    MSG_INT(btnAction, "setUserInteractionEnabled:", 1);
                }
            } else {
                snprintf(sub, sizeof(sub), "[Servidor: %s %s%%]", st, prog[0] ? prog : "");
                MSG1(dl, "setTextColor:", col_cyan);
                if (btnAction) {
                    MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Cancelar"), 0);
                    MSG1(btnAction, "setBackgroundColor:", col_bgCard);
                    MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_subText, 0);
                    MSG_INT(btnAction, "setUserInteractionEnabled:", 1);
                }
            }
            MSG1(dl, "setText:", nsstr(sub));
            if (btnMore) MSG_INT(btnMore, "setHidden:", 0);
        }
    } else if (g_currentTab == 3) {
        /* Search / Download row (Audios, Podcasts, Audiobooks, Fila) */
        const char *title = cstr_from(DICT_GET(item, "title"));
        const char *artist = cstr_from(DICT_GET(item, "artist"));
        const char *kind = cstr_from(DICT_GET(item, "kind"));
        id tid = DICT_GET(item, "id");
        id srcUrl = DICT_GET(item, "source_url");

        if (strcmp(kind, "loading_indicator") == 0) {
            MSG1(tl, "setText:", nsstr(title));
            MSG1(tl, "setTextColor:", col_pink);
            MSG1(dl, "setText:", nsstr(artist));
            MSG1(dl, "setTextColor:", col_cyan);
            if (btnAction) {
                MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("..."), 0);
                MSG1(btnAction, "setBackgroundColor:", col_bgCard);
                MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_subText, 0);
                MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
            }
            if (btnMore) MSG_INT(btnMore, "setHidden:", 1);
            return cell;
        }

        MSG1(tl, "setText:", nsstr(title[0] ? title : "Resultado"));
        MSG1(tl, "setTextColor:", col_white);
        if (btnMore) MSG_INT(btnMore, "setHidden:", 0);

        int off = is_track_offline(tid);
        int dling = is_track_downloading(tid);
        int srvQ = is_server_queued(srcUrl ? srcUrl : tid);

        if (strcmp(kind, "dl_status") == 0) {
            MSG1(dl, "setText:", nsstr(artist));
            MSG1(dl, "setTextColor:", col_cyan);
            MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Status"), 0);
            MSG1(btnAction, "setBackgroundColor:", col_bgCard);
            MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_subText, 0);
            MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
        } else if (off) {
            char sub[256];
            snprintf(sub, sizeof(sub), "[NO IPOD] %s", artist);
            MSG1(dl, "setText:", nsstr(sub));
            MSG1(dl, "setTextColor:", col_green);
            MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Salva"), 0);
            MSG1(btnAction, "setBackgroundColor:", col_bgCard);
            MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_green, 0);
            MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
        } else if (dling || srvQ) {
            char sub[256];
            snprintf(sub, sizeof(sub), "[BAIXANDO...] %s", artist);
            MSG1(dl, "setText:", nsstr(sub));
            MSG1(dl, "setTextColor:", col_cyan);
            MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("..."), 0);
            MSG1(btnAction, "setBackgroundColor:", col_bgCard);
            MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_cyan, 0);
            MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
        } else {
            MSG1(dl, "setText:", nsstr(artist[0] ? artist : "Mars Search"));
            MSG1(dl, "setTextColor:", col_subText);
            MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Baixar"), 0);
            MSG1(btnAction, "setBackgroundColor:", col_pink);
            MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_white, 0);
            MSG_INT(btnAction, "setUserInteractionEnabled:", 1);
        }
    } else {
        /* Track row (Biblioteca / Playlist / No iPod) */
        const char *title = cstr_from(DICT_GET(item, "title"));
        const char *artist = cstr_from(DICT_GET(item, "artist"));
        id tid = DICT_GET(item, "id");

        int isCur = 0;
        if (g_currentTrack && tid) {
            id curId = DICT_GET(g_currentTrack, "id");
            if (curId && strcmp(cstr_from(tid), cstr_from(curId)) == 0) isCur = 1;
        }

        MSG1(tl, "setText:", nsstr(title[0] ? title : "Sem título"));
        MSG1(tl, "setTextColor:", isCur ? col_pink : col_white);
        if (btnMore) MSG_INT(btnMore, "setHidden:", 0);

        int off = is_track_offline(tid);
        int dling = is_track_downloading(tid);
        char sub[256];
        if (off) {
            snprintf(sub, sizeof(sub), "[NO IPOD] %s", artist[0] ? artist : "Mars");
            MSG1(dl, "setTextColor:", col_green);
            MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("Salva"), 0);
            MSG1(btnAction, "setBackgroundColor:", col_bgCard);
            MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_green, 0);
            MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
        } else if (dling) {
            snprintf(sub, sizeof(sub), "[BAIXANDO...] %s", artist[0] ? artist : "Mars");
            MSG1(dl, "setTextColor:", col_cyan);
            MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("..."), 0);
            MSG1(btnAction, "setBackgroundColor:", col_bgCard);
            MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_cyan, 0);
            MSG_INT(btnAction, "setUserInteractionEnabled:", 0);
        } else {
            snprintf(sub, sizeof(sub), "%s", artist[0] ? artist : "Mars Audio");
            MSG1(dl, "setTextColor:", col_subText);
            MSG_INT2(btnAction, "setTitle:forState:", (int)nsstr("+ iPod"), 0);
            MSG1(btnAction, "setBackgroundColor:", col_bgCard);
            MSG_INT2(btnAction, "setTitleColor:forState:", (int)col_cyan, 0);
            MSG_INT(btnAction, "setUserInteractionEnabled:", 1);
        }
        MSG1(dl, "setText:", nsstr(sub));
    }

    return cell;
}

static void delegate_didSelectRow(id self, SEL _cmd, id tv, id indexPath) {
    ((void(*)(id, SEL, id, int))objc_msgSend)(tv, SEL("deselectRowAtIndexPath:animated:"), indexPath, 1);
    if (g_searchField) MSG0(g_searchField, "resignFirstResponder");

    int row = ((int(*)(id, SEL))objc_msgSend)(indexPath, SEL("row"));
    if (row < 0 || row >= COUNT(g_displayRows)) return;

    id item = OBJ_AT(g_displayRows, row);
    if (g_currentTab == 1 && !g_selectedPlaylist) {
        g_selectedPlaylist = MSG0(item, "retain");
        build_subbar_for_tab();
        rebuild_display_rows();
        return;
    }

    if (g_currentTab == 4) {
        const char *kind = cstr_from(DICT_GET(item, "kind"));
        if (strcmp(kind, "srv_dl") == 0) {
            show_track_options_sheet(item);
        }
        return;
    }

    if (g_currentTab == 3) {
        id tid = DICT_GET(item, "id");
        const char *directMp3 = cstr_from(DICT_GET(item, "direct_mp3"));
        const char *isSrvLib = cstr_from(DICT_GET(item, "is_server_lib"));
        const char *kind = cstr_from(DICT_GET(item, "kind"));

        if (strcmp(kind, "loading_indicator") == 0 || strcmp(kind, "dl_status") == 0) {
            return;
        }

        /* If already downloaded offline, or direct MP3 podcast/audiobook, or completed server audiobook -> play immediately! */
        if (is_track_offline(tid) || strcmp(directMp3, "1") == 0 || strcmp(isSrvLib, "1") == 0) {
            MSG0(g_queue, "removeAllObjects");
            MSG1(g_queue, "addObject:", item);
            g_queueIndex = 0;
            start_current_queue_track();
            return;
        }

        /* Otherwise, queue download on Mars server and auto-download to iPod when ready! */
        trigger_server_download(item);
        return;
    }

    /* Play selected track and load current list into queue */
    MSG0(g_queue, "removeAllObjects");
    MSG1(g_queue, "addObjectsFromArray:", g_displayRows);
    g_queueIndex = row;
    start_current_queue_track();
}

/* ─── App Launch & Initialization ────────────────────────────────────────── */
static int delegate_didFinishLaunching(id self, SEL _cmd, id app, id options) {
    g_delegate = self;
    MSG_INT(app, "setIdleTimerDisabled:", 1);

    /* Initialize Colors */
    col_bgBlack  = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.02f, 0.02f, 0.04f, 1.0f), "retain");
    col_bgHeader = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.05f, 0.06f, 0.10f, 1.0f), "retain");
    col_bgCard   = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.09f, 0.11f, 0.18f, 1.0f), "retain");
    col_bgActive = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.16f, 0.08f, 0.22f, 1.0f), "retain");
    col_pink     = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 1.00f, 0.07f, 0.49f, 1.0f), "retain");
    col_cyan     = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.00f, 0.75f, 1.00f, 1.0f), "retain");
    col_green    = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.00f, 0.90f, 0.65f, 1.0f), "retain");
    col_white    = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 1.00f, 1.00f, 1.00f, 1.0f), "retain");
    col_subText  = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.62f, 0.64f, 0.76f, 1.0f), "retain");
    col_sep      = MSG0(MSG_RGBA(CLS("UIColor"), "colorWithRed:green:blue:alpha:", 0.12f, 0.14f, 0.24f, 1.0f), "retain");

    /* Initialize Containers */
    g_serverUrl         = MSG0(nsstr("http://YOUR_SERVER_IP:8083"), "retain");
    g_library           = MSG0(MSG0(CLS("NSMutableArray"), "array"), "retain");
    g_playlists         = MSG0(MSG0(CLS("NSMutableArray"), "array"), "retain");
    g_playlistTracks    = MSG0(MSG0(CLS("NSMutableDictionary"), "dictionary"), "retain");
    g_searchResults     = MSG0(MSG0(CLS("NSMutableArray"), "array"), "retain");
    g_displayRows       = MSG0(MSG0(CLS("NSMutableArray"), "array"), "retain");
    g_queue             = MSG0(MSG0(CLS("NSMutableArray"), "array"), "retain");
    g_offlineSet        = MSG0(MSG0(CLS("NSMutableSet"), "set"), "retain");
    g_downloadingSet    = MSG0(MSG0(CLS("NSMutableSet"), "set"), "retain");
    g_serverQueuedSet   = MSG0(MSG0(CLS("NSMutableSet"), "set"), "retain");
    g_autoOfflineTitles = MSG0(MSG0(CLS("NSMutableSet"), "set"), "retain");
    g_serverDownloads   = MSG0(MSG0(CLS("NSMutableArray"), "array"), "retain");
    g_activeIpodDownloads = MSG0(MSG0(CLS("NSMutableArray"), "array"), "retain");

    /* Setup Offline Directories */
    id fm = MSG0(CLS("NSFileManager"), "defaultManager");
    id home = ((id(*)(void))dlsym((void *)-2, "NSHomeDirectory"))();
    id docs = MSG1(home, "stringByAppendingPathComponent:", nsstr("Documents"));
    g_docsOfflineDir = MSG0(MSG1(docs, "stringByAppendingPathComponent:", nsstr("offline")), "retain");
    g_userLibPlistPath = MSG0(MSG1(docs, "stringByAppendingPathComponent:", nsstr("mars_user_lib.plist")), "retain");
    ((int(*)(id, SEL, id, int, id, id))objc_msgSend)(
        fm, SEL("createDirectoryAtPath:withIntermediateDirectories:attributes:error:"),
        g_docsOfflineDir, 1, 0, 0);

    id bundle = MSG0(CLS("NSBundle"), "mainBundle");
    id bundlePath = MSG0(bundle, "bundlePath");
    g_bundleOfflineDir = MSG0(MSG1(bundlePath, "stringByAppendingPathComponent:", nsstr("offline")), "retain");

    /* Load Binary Plist Seed + User Library Cache */
    id seedPath = MSG2(bundle, "pathForResource:ofType:", nsstr("mars_seed"), nsstr("plist"));
    if (seedPath) {
        id seed = MSG1(CLS("NSDictionary"), "dictionaryWithContentsOfFile:", seedPath);
        if (seed) {
            id lib = DICT_GET(seed, "library");
            if (lib) MSG1(g_library, "addObjectsFromArray:", lib);
            id pls = DICT_GET(seed, "playlists");
            if (pls) MSG1(g_playlists, "addObjectsFromArray:", pls);
            id pt = DICT_GET(seed, "playlistTracks");
            if (pt) MSG1(g_playlistTracks, "addEntriesFromDictionary:", pt);
        }
    }
    if (file_exists(g_userLibPlistPath)) {
        id cachedLib = MSG1(CLS("NSArray"), "arrayWithContentsOfFile:", g_userLibPlistPath);
        if (cachedLib && COUNT(cachedLib) >= COUNT(g_library)) {
            MSG0(g_library, "removeAllObjects");
            MSG1(g_library, "addObjectsFromArray:", cachedLib);
        }
    }

    refresh_offline_set();
    setup_audio_session();

    /* Configure Status Bar */
    MSG_INT2(app, "setStatusBarStyle:animated:", 1, 0);
    if (((int(*)(id, SEL, SEL))objc_msgSend)(app, SEL("respondsToSelector:"), SEL("beginReceivingRemoteControlEvents"))) {
        MSG0(app, "beginReceivingRemoteControlEvents");
    }

    /* Window */
    CGRect winRect = { 0.0f, 0.0f, 320.0f, 480.0f };
    g_window = MSG_RECT(MSG0(CLS("UIWindow"), "alloc"), "initWithFrame:", winRect);
    MSG1(g_window, "setBackgroundColor:", col_bgBlack);

    /* 1. Header Bar (y=20, h=42) */
    CGRect hdrRect = { 0.0f, 20.0f, 320.0f, 42.0f };
    id hdr = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", hdrRect);
    MSG1(hdr, "setBackgroundColor:", col_bgHeader);

    id logoPath = MSG2(bundle, "pathForResource:ofType:", nsstr("logo_ui"), nsstr("png"));
    if (logoPath) {
        id img = MSG1(CLS("UIImage"), "imageWithContentsOfFile:", logoPath);
        CGRect imgRect = { 10.0f, 6.0f, 30.0f, 30.0f };
        id iv = MSG_RECT(MSG0(CLS("UIImageView"), "alloc"), "initWithFrame:", imgRect);
        MSG1(iv, "setImage:", img);
        MSG1(hdr, "addSubview:", iv);
    }

    CGRect titleRect = { 46.0f, 6.0f, 120.0f, 30.0f };
    MSG1(hdr, "addSubview:", make_label(titleRect, "Mars", col_white, 18.0f, 1, 0));

    CGRect statRect = { 180.0f, 8.0f, 132.0f, 26.0f };
    g_statusBtn = make_button(statRect, "No iPod", col_bgCard, col_green, 11.0f, SEL("onSyncPressed:"));
    MSG1(hdr, "addSubview:", g_statusBtn);

    CGRect line1 = { 0.0f, 41.0f, 320.0f, 1.0f };
    id l1 = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", line1);
    MSG1(l1, "setBackgroundColor:", col_pink);
    MSG1(hdr, "addSubview:", l1);
    MSG1(g_window, "addSubview:", hdr);

    /* 2. Dynamic Sub-Toolbar (y=62, h=40 or 74 in Tab 3) */
    CGRect subRect = { 0.0f, 62.0f, 320.0f, 40.0f };
    g_subBar = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", subRect);
    MSG1(g_subBar, "setBackgroundColor:", col_bgBlack);
    MSG1(g_window, "addSubview:", g_subBar);

    /* 3. Native UITableView (y=102, h=262) - 60 FPS Hardware Scrolling! */
    CGRect tvRect = { 0.0f, 102.0f, 320.0f, 262.0f };
    g_tableView = ((id(*)(id, SEL, CGRect, int))objc_msgSend)(
        MSG0(CLS("UITableView"), "alloc"), SEL("initWithFrame:style:"), tvRect, 0);
    MSG1(g_tableView, "setBackgroundColor:", col_bgBlack);
    MSG1(g_tableView, "setSeparatorColor:", col_sep);
    MSG_FLT(g_tableView, "setRowHeight:", 52.0f);
    MSG_INT(g_tableView, "setScrollEnabled:", 1);
    MSG_INT(g_tableView, "setBounces:", 1);
    MSG_INT(g_tableView, "setAlwaysBounceVertical:", 1);
    MSG_INT(g_tableView, "setShowsVerticalScrollIndicator:", 1);
    MSG_INT(g_tableView, "setIndicatorStyle:", 2);
    MSG1(g_tableView, "setDataSource:", self);
    MSG1(g_tableView, "setDelegate:", self);
    MSG1(g_window, "addSubview:", g_tableView);

    /* 4. Persistent Mini-Player Bar (y=364, h=68) */
    CGRect mpRect = { 0.0f, 364.0f, 320.0f, 68.0f };
    id mp = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", mpRect);
    MSG1(mp, "setBackgroundColor:", col_bgHeader);

    CGRect mpLine = { 0.0f, 0.0f, 320.0f, 1.0f };
    id mpl = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", mpLine);
    MSG1(mpl, "setBackgroundColor:", col_pink);
    MSG1(mp, "addSubview:", mpl);

    CGRect nptRect = { 10.0f, 5.0f, 178.0f, 18.0f };
    g_npTitleLbl = make_label(nptRect, "Toque em um áudio", col_white, 13.0f, 1, 0);
    MSG1(mp, "addSubview:", g_npTitleLbl);

    CGRect npaRect = { 10.0f, 22.0f, 178.0f, 15.0f };
    g_npArtistLbl = make_label(npaRect, "Mars Native Player", col_cyan, 11.0f, 0, 0);
    MSG1(mp, "addSubview:", g_npArtistLbl);

    CGRect prevRect = { 194.0f, 6.0f, 36.0f, 30.0f };
    MSG1(mp, "addSubview:", make_button(prevRect, "|<<", col_bgCard, col_white, 11.0f, SEL("onPrev:")));

    CGRect playRect = { 234.0f, 6.0f, 44.0f, 30.0f };
    g_playBtn = make_button(playRect, "Play", col_pink, col_white, 12.0f, SEL("onTogglePlay:"));
    MSG1(mp, "addSubview:", g_playBtn);

    CGRect nextRect = { 282.0f, 6.0f, 32.0f, 30.0f };
    MSG1(mp, "addSubview:", make_button(nextRect, ">>|", col_bgCard, col_white, 11.0f, SEL("onNext:")));

    CGRect slRect = { 8.0f, 40.0f, 215.0f, 24.0f };
    g_slider = MSG_RECT(MSG0(CLS("UISlider"), "alloc"), "initWithFrame:", slRect);
    MSG_FLT(g_slider, "setMinimumValue:", 0.0f);
    MSG_FLT(g_slider, "setMaximumValue:", 1.0f);
    MSG_FLT(g_slider, "setValue:", 0.0f);
    ((void(*)(id, SEL, id, SEL, int))objc_msgSend)(
        g_slider, SEL("addTarget:action:forControlEvents:"), self, SEL("onSliderTouchDown:"), 1);
    ((void(*)(id, SEL, id, SEL, int))objc_msgSend)(
        g_slider, SEL("addTarget:action:forControlEvents:"), self, SEL("onSliderTouchUp:"), 192);
    MSG1(mp, "addSubview:", g_slider);

    CGRect tmRect = { 228.0f, 42.0f, 84.0f, 20.0f };
    g_timeLbl = make_label(tmRect, "0:00 / 0:00", col_subText, 10.0f, 0, 2);
    MSG1(mp, "addSubview:", g_timeLbl);
    MSG1(g_window, "addSubview:", mp);

    /* 5. Bottom Tab Bar (y=432, h=48) */
    CGRect tbRect = { 0.0f, 432.0f, 320.0f, 48.0f };
    id tb = MSG_RECT(MSG0(CLS("UIView"), "alloc"), "initWithFrame:", tbRect);
    MSG1(tb, "setBackgroundColor:", col_bgHeader);

    const char *tabNames[5] = { "Biblioteca", "Playlists", "No iPod", "Buscar", "Downloads" };
    for (int i = 0; i < 5; i++) {
        CGRect tr = { (float)(i * 64), 1.0f, 64.0f, 47.0f };
        g_tabBtns[i] = make_button(tr, tabNames[i], (i == 0) ? col_bgActive : col_bgHeader, (i == 0) ? col_pink : col_subText, 10.0f, SEL("onTabPressed:"));
        MSG_INT(g_tabBtns[i], "setTag:", i);
        id layer = MSG0(g_tabBtns[i], "layer");
        if (layer) MSG_FLT(layer, "setCornerRadius:", 0.0f);
        MSG1(tb, "addSubview:", g_tabBtns[i]);
    }
    MSG1(g_window, "addSubview:", tb);

    /* Initial Render */
    update_status_badge();
    build_subbar_for_tab();
    rebuild_display_rows();

    /* Track end notification & 1s timer */
    id nc = MSG0(CLS("NSNotificationCenter"), "defaultCenter");
    ((void(*)(id, SEL, id, SEL, id, id))objc_msgSend)(
        nc, SEL("addObserver:selector:name:object:"),
        self, SEL("onTrackEnded:"), nsstr("AVPlayerItemDidPlayToEndTimeNotification"), 0);

    ((id(*)(id, SEL, double, id, SEL, id, int))objc_msgSend)(
        CLS("NSTimer"), SEL("scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:"),
        1.0, self, SEL("onTimer:"), 0, 1);

    /* Background sync check with Mars server */
    MSG3(CLS("NSThread"), "detachNewThreadSelector:toTarget:withObject:",
         SEL("bgSyncServer:"), self, 0);

    MSG0(g_window, "makeKeyAndVisible");
    return 1;
}

int mars_main(int argc, char **argv) {
    dlopen("/System/Library/Frameworks/Foundation.framework/Foundation", 1);
    dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", 1);
    dlopen("/System/Library/Frameworks/QuartzCore.framework/QuartzCore", 1);
    dlopen("/System/Library/Frameworks/UIKit.framework/UIKit", 1);
    dlopen("/System/Library/Frameworks/AudioToolbox.framework/AudioToolbox", 1);
    dlopen("/System/Library/Frameworks/AVFoundation.framework/AVFoundation", 1);
    dlopen("/System/Library/Frameworks/CoreMedia.framework/CoreMedia", 1);
    dlopen("/System/Library/Frameworks/MediaPlayer.framework/MediaPlayer", 1);

    pCMTimeGetSeconds = (double (*)(CMTime))dlsym((void *)-2, "CMTimeGetSeconds");
    pCMTimeMakeWithSeconds = (CMTime (*)(double, int32_t))dlsym((void *)-2, "CMTimeMakeWithSeconds");
    pUIApplicationMain = (int (*)(int, char **, id, id))dlsym((void *)-2, "UIApplicationMain");
    pAudioSessionInitialize = (int (*)(void *, void *, void *, void *))dlsym((void *)-2, "AudioSessionInitialize");
    pAudioSessionSetProperty = (int (*)(uint32_t, uint32_t, const void *))dlsym((void *)-2, "AudioSessionSetProperty");
    pAudioSessionSetActive = (int (*)(int))dlsym((void *)-2, "AudioSessionSetActive");
    p_socket = (int(*)(int,int,int))dlsym((void*)-2, "socket");
    p_connect = (int(*)(int,const void*,uint32_t))dlsym((void*)-2, "connect");
    p_send = (long(*)(int,const void*,size_t,int))dlsym((void*)-2, "send");
    p_recv = (long(*)(int,void*,size_t,int))dlsym((void*)-2, "recv");
    p_close = (int(*)(int))dlsym((void*)-2, "close");
    p_inet_addr = (uint32_t(*)(const char*))dlsym((void*)-2, "inet_addr");

    id pool = MSG0(MSG0(CLS("NSAutoreleasePool"), "alloc"), "init");

    Class delCls = objc_allocateClassPair(CLS("NSObject"), "MarsAppDelegate", 0);
    class_addMethod(delCls, SEL("application:didFinishLaunchingWithOptions:"), (IMP)delegate_didFinishLaunching, "i@:@@");
    class_addMethod(delCls, SEL("applicationDidEnterBackground:"), (IMP)delegate_didEnterBackground, "v@:@");
    class_addMethod(delCls, SEL("applicationWillEnterForeground:"), (IMP)delegate_willEnterForeground, "v@:@");

    /* UITableViewDataSource & UITableViewDelegate */
    class_addMethod(delCls, SEL("tableView:numberOfRowsInSection:"), (IMP)delegate_numberOfRows, "i@:@i");
    class_addMethod(delCls, SEL("tableView:cellForRowAtIndexPath:"), (IMP)delegate_cellForRow, "@@:@@");
    class_addMethod(delCls, SEL("tableView:didSelectRowAtIndexPath:"), (IMP)delegate_didSelectRow, "v@:@@");
    class_addMethod(delCls, SEL("tableView:willDisplayCell:forRowAtIndexPath:"), (IMP)delegate_willDisplayCell, "v@:@@@");
    class_addMethod(delCls, SEL("scrollViewWillBeginDragging:"), (IMP)delegate_scrollViewWillBeginDragging, "v@:@");

    /* UITextFieldDelegate & Filtering */
    class_addMethod(delCls, SEL("textFieldShouldReturn:"), (IMP)delegate_textFieldShouldReturn, "i@:@");
    class_addMethod(delCls, SEL("onFilterEdited:"), (IMP)delegate_onFilterEdited, "v@:@");

    /* UI Controls */
    class_addMethod(delCls, SEL("onTabPressed:"), (IMP)delegate_onTabPressed, "v@:@");
    class_addMethod(delCls, SEL("onSearchCatPressed:"), (IMP)delegate_onSearchCatPressed, "v@:@");
    class_addMethod(delCls, SEL("onSyncPressed:"), (IMP)delegate_onSyncPressed, "v@:@");
    class_addMethod(delCls, SEL("onBackPlaylist:"), (IMP)delegate_onBackPlaylist, "v@:@");
    class_addMethod(delCls, SEL("onDownloadPlaylist:"), (IMP)delegate_onDownloadPlaylist, "v@:@");
    class_addMethod(delCls, SEL("onRowSaveOffline:"), (IMP)delegate_onRowSaveOffline, "v@:@");
    class_addMethod(delCls, SEL("onRowMoreOptions:"), (IMP)delegate_onRowMoreOptions, "v@:@");
    class_addMethod(delCls, SEL("actionSheet:clickedButtonAtIndex:"), (IMP)delegate_actionSheetClickedButtonAtIndex, "v@:@i");
    class_addMethod(delCls, SEL("onEditSave:"), (IMP)delegate_onEditSave, "v@:@");
    class_addMethod(delCls, SEL("onEditCancel:"), (IMP)delegate_onEditCancel, "v@:@");
    class_addMethod(delCls, SEL("bgUpdateTrackServer:"), (IMP)delegate_bgUpdateTrackServer, "v@:@");
    class_addMethod(delCls, SEL("bgDeleteTrackServer:"), (IMP)delegate_bgDeleteTrackServer, "v@:@");
    class_addMethod(delCls, SEL("onPlayAll:"), (IMP)delegate_onPlayAll, "v@:@");
    class_addMethod(delCls, SEL("onShuffleAll:"), (IMP)delegate_onShuffleAll, "v@:@");
    class_addMethod(delCls, SEL("onTogglePlay:"), (IMP)delegate_onTogglePlay, "v@:@");
    class_addMethod(delCls, SEL("onNext:"), (IMP)delegate_onNext, "v@:@");
    class_addMethod(delCls, SEL("onPrev:"), (IMP)delegate_onPrev, "v@:@");
    class_addMethod(delCls, SEL("onSliderTouchDown:"), (IMP)delegate_onSliderTouchDown, "v@:@");
    class_addMethod(delCls, SEL("onSliderTouchUp:"), (IMP)delegate_onSliderTouchUp, "v@:@");
    class_addMethod(delCls, SEL("onServerSearch:"), (IMP)delegate_onServerSearch, "v@:@");
    class_addMethod(delCls, SEL("onTrackEnded:"), (IMP)delegate_onTrackEnded, "v@:@");
    class_addMethod(delCls, SEL("onTimer:"), (IMP)delegate_onTimer, "v@:@");

    /* Background Threads */
    class_addMethod(delCls, SEL("bgSyncServer:"), (IMP)delegate_bgSyncServer, "v@:@");
    class_addMethod(delCls, SEL("onSyncFinished:"), (IMP)delegate_onSyncFinished, "v@:@");
    class_addMethod(delCls, SEL("bgSearchServer:"), (IMP)delegate_bgSearchServer, "v@:@");
    class_addMethod(delCls, SEL("onSearchPartial:"), (IMP)delegate_onSearchPartial, "v@:@");
    class_addMethod(delCls, SEL("onSearchFinished:"), (IMP)delegate_onSearchFinished, "v@:@");
    class_addMethod(delCls, SEL("bgDownloadTrack:"), (IMP)delegate_bgDownloadTrack, "v@:@");
    class_addMethod(delCls, SEL("onDownloadDone:"), (IMP)delegate_onDownloadDone, "v@:@");
    class_addMethod(delCls, SEL("bgQueueServerDownload:"), (IMP)delegate_bgQueueServerDownload, "v@:@");
    class_addMethod(delCls, SEL("onServerDownloadQueued:"), (IMP)delegate_onServerDownloadQueued, "v@:@");
    class_addMethod(delCls, SEL("onRefreshDownloadsPressed:"), (IMP)delegate_onRefreshDownloadsPressed, "v@:@");
    class_addMethod(delCls, SEL("bgRefreshDownloadsTab:"), (IMP)delegate_bgRefreshDownloadsTab, "v@:@");
    class_addMethod(delCls, SEL("onDownloadsRefreshed:"), (IMP)delegate_onDownloadsRefreshed, "v@:@");
    class_addMethod(delCls, SEL("onIpodDlAdded:"), (IMP)delegate_onIpodDlAdded, "v@:@");
    class_addMethod(delCls, SEL("onIpodDlProgress:"), (IMP)delegate_onIpodDlProgress, "v@:@");
    class_addMethod(delCls, SEL("onIpodDlRemoved:"), (IMP)delegate_onIpodDlRemoved, "v@:@");

    objc_registerClassPair(delCls);

    int ret = pUIApplicationMain(argc, argv, nsstr("UIApplication"), nsstr("MarsAppDelegate"));

    MSG0(pool, "drain");
    return ret;
}

__attribute__((naked)) void start(void) {
    __asm__ volatile (
        "ldr r0, [sp]\n"
        "add r1, sp, #4\n"
        "add r4, r0, #1\n"
        "add r2, r1, r4, lsl #2\n"
        "bic sp, sp, #7\n"
        "mov r3, r2\n"
        "1:\n"
        "ldr r4, [r3], #4\n"
        "cmp r4, #0\n"
        "bne 1b\n"
        "bl _mars_main\n"
        "bl _exit\n"
    );
}
