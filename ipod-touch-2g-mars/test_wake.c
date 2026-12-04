int printf(const char *, ...);
void exit(int);
void *dlopen(const char *, int);
void *dlsym(void *, const char *);

int _start() {
    void *gs = dlopen("/System/Library/PrivateFrameworks/GraphicsServices.framework/GraphicsServices", 1);
    void (*pGSSend)(int) = (void(*)(int))dlsym(gs, "GSSendSystemEvent");
    printf("pGSSend = %p\n", pGSSend);
    if (pGSSend) {
        pGSSend(1001); // GSEvent System Wake / Lock
        printf("Sent event 1001\n");
    }
    exit(0);
}
