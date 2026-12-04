int printf(const char *, ...);
void exit(int);
void *dlopen(const char *, int);
void *dlsym(void *, const char *);

int _start() {
    dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", 1);
    dlopen("/System/Library/PrivateFrameworks/GraphicsServices.framework/GraphicsServices", 1);
    
    void (*pSBSUndim)(void) = (void(*)(void))dlsym((void *)-2, "SBSUndimScreen");
    if (pSBSUndim) {
        pSBSUndim();
        printf("Called SBSUndimScreen()\n");
    } else {
        printf("SBSUndimScreen not found\n");
    }
    exit(0);
}
