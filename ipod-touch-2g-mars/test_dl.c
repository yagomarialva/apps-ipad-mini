#include <stdint.h>
#include <stddef.h>

int printf(const char *, ...);
int snprintf(char *, size_t, const char *, ...);
void *memset(void *, int, size_t);
void *memcpy(void *, const void *, size_t);
size_t strlen(const char *);
long atol(const char *);
char *strstr(const char *, const char *);
void exit(int);
int rename(const char *, const char *);
int unlink(const char *);
typedef void FILE;
FILE *fopen(const char *, const char *);
size_t fwrite(const void *, size_t, size_t, FILE *);
int fclose(FILE *);
void *dlopen(const char *, int);
void *dlsym(void *, const char *);

int dl_main(void) {
    int (*p_socket)(int, int, int) = (int(*)(int,int,int))dlsym((void*)-2, "socket");
    int (*p_connect)(int, const void *, uint32_t) = (int(*)(int,const void*,uint32_t))dlsym((void*)-2, "connect");
    long (*p_send)(int, const void *, size_t, int) = (long(*)(int,const void*,size_t,int))dlsym((void*)-2, "send");
    long (*p_recv)(int, void *, size_t, int) = (long(*)(int,void*,size_t,int))dlsym((void*)-2, "recv");
    int (*p_close)(int) = (int(*)(int))dlsym((void*)-2, "close");
    uint32_t (*p_inet_addr)(const char *) = (uint32_t(*)(const char*))dlsym((void*)-2, "inet_addr");

    const char *host = "YOUR_SERVER_IP";
    int port = 8083;
    const char *path = "/api/stream/83caca5d-96cf-4ea6-9b0d-e1bab297928d";
    const char *dest = "/var/mobile/Applications/AA16903F-CE37-4726-A294-310B53566445/Documents/offline/83caca5d-96cf-4ea6-9b0d-e1bab297928d.mp3";
    const char *tmpPath = "/var/mobile/Applications/AA16903F-CE37-4726-A294-310B53566445/Documents/offline/83caca5d-96cf-4ea6-9b0d-e1bab297928d.mp3.tmp";

    printf("Connecting to %s:%d%s...\n", host, port, path);
    int s = p_socket(2, 1, 0);
    if (s < 0) {
        printf("socket() failed\n");
        exit(1);
    }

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

    if (p_connect(s, (const void *)&sa, sizeof(sa)) != 0) {
        printf("connect() failed\n");
        p_close(s);
        exit(2);
    }
    printf("Connected! Sending HTTP GET...\n");

    char req[512];
    snprintf(req, sizeof(req), "GET %s HTTP/1.0\r\nHost: %s:%d\r\nConnection: close\r\n\r\n", path, host, port);
    p_send(s, req, strlen(req), 0);

    FILE *fp = fopen(tmpPath, "wb");
    if (!fp) {
        printf("fopen failed\n");
        p_close(s);
        exit(3);
    }

    char buf[16384];
    int inHeader = 1;
    long totalReceived = 0;
    long contentLength = 0;
    char hdrBuf[4096];
    int hdrLen = 0;
    int lastPct = -1;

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
                printf("Header complete, Content-Length: %ld bytes\n", contentLength);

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

        if (!inHeader && contentLength > 0) {
            int pct = (int)((totalReceived * 100) / contentLength);
            if (pct != lastPct && (pct % 20 == 0 || pct == 100)) {
                lastPct = pct;
                printf("Progress: %d%% (%ld / %ld bytes)\n", pct, totalReceived, contentLength);
            }
        }
    }
    fclose(fp);
    p_close(s);

    if (totalReceived > 8000) {
        rename(tmpPath, dest);
        printf("SUCCESS! Download completed: %ld bytes saved to %s\n", totalReceived, dest);
    } else {
        unlink(tmpPath);
        printf("FAILED: only %ld bytes received\n", totalReceived);
        exit(4);
    }
    exit(0);
}

__attribute__((naked)) void start(void) {
    __asm__ volatile (
        "bic sp, sp, #7\n"
        "bl _dl_main\n"
        "bl _exit\n"
    );
}
