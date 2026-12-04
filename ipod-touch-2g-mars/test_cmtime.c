#include <stdint.h>
int printf(const char *, ...);
void exit(int);
void *dlopen(const char *, int);
void *dlsym(void *, const char *);
void *objc_getClass(const char *);
void *sel_registerName(const char *);
void *objc_msgSend(void *, void *, ...);
void objc_msgSend_stret(void *, void *, void *, ...);

typedef struct {
    int64_t value;
    int32_t timescale;
    uint32_t flags;
    int64_t epoch;
} CMTime;

int _start() {
    dlopen("/System/Library/Frameworks/Foundation.framework/Foundation", 1);
    dlopen("/System/Library/Frameworks/AVFoundation.framework/AVFoundation", 1);
    dlopen("/System/Library/Frameworks/CoreMedia.framework/CoreMedia", 1);

    double (* pCMTimeGetSeconds)(CMTime) = (double (*)(CMTime))dlsym((void*)-2, "CMTimeGetSeconds");
    CMTime (* pCMTimeMakeWithSeconds)(double, int32_t) = (CMTime (*)(double, int32_t))dlsym((void*)-2, "CMTimeMakeWithSeconds");

    void *pool = ((void*(*)(void*,void*))objc_msgSend)(
        ((void*(*)(void*,void*))objc_msgSend)(objc_getClass("NSAutoreleasePool"), sel_registerName("alloc")),
        sel_registerName("init"));

    CMTime t = pCMTimeMakeWithSeconds(42.5, 1000);
    double s = pCMTimeGetSeconds(t);
    printf("CMTime roundtrip: %.2f (val=%lld, scale=%d)\n", s, t.value, t.timescale);

    void *nsstr = ((void*(*)(void*,void*,const char*))objc_msgSend)(
        objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), "http://192.168.1.20:8083/api/stream/test");
    void *nsurl = ((void*(*)(void*,void*,void*))objc_msgSend)(
        objc_getClass("NSURL"), sel_registerName("URLWithString:"), nsstr);
    void *player = ((void*(*)(void*,void*,void*))objc_msgSend)(
        objc_getClass("AVPlayer"), sel_registerName("playerWithURL:"), nsurl);

    CMTime cur = {0};
    ((void(*)(CMTime*,void*,void*))objc_msgSend_stret)(&cur, player, sel_registerName("currentTime"));
    printf("AVPlayer created: %p, currentTime=%.2f\n", player, pCMTimeGetSeconds(cur));
    exit(0);
}
