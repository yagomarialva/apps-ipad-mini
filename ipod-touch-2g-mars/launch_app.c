int printf(const char *, ...);
void exit(int);
void *dlopen(const char *, int);
void *dlsym(void *, const char *);
void *objc_getClass(const char *);
void *sel_registerName(const char *);
void *objc_msgSend(void *, void *, ...);

int _start() {
    dlopen("/System/Library/Frameworks/Foundation.framework/Foundation", 1);
    dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", 1);
    void *pool = ((void*(*)(void*,void*))objc_msgSend)(
        ((void*(*)(void*,void*))objc_msgSend)(objc_getClass("NSAutoreleasePool"), sel_registerName("alloc")),
        sel_registerName("init"));
    int (*pSBSLaunch)(void *, int) = (int (*)(void *, int))dlsym((void *)-2, "SBSLaunchApplicationWithIdentifier");
    void *(*pSBSErr)(int) = (void *(*)(int))dlsym((void *)-2, "SBSApplicationLaunchErrorDescription");
    void *str = ((void*(*)(void*,void*,const char*))objc_msgSend)(
        objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), "com.yago.mars");
    int res = pSBSLaunch ? pSBSLaunch(str, 0) : -1;
    if (res != 0 && pSBSLaunch) {
        res = pSBSLaunch(str, 1);
    }
    void *errStr = pSBSErr ? pSBSErr(res) : 0;
    const char *errC = errStr ? ((const char*(*)(void*,void*))objc_msgSend)(errStr, sel_registerName("UTF8String")) : "none";
    printf("SBSLaunch('com.yago.mars') = %d (%s)\n", res, errC);
    exit(0);
}
