int printf(const char *, ...);
void exit(int);
void *dlopen(const char *, int);
void *dlsym(void *, const char *);
void *objc_getClass(const char *);

int _start() {
    dlopen("/System/Library/Frameworks/Foundation.framework/Foundation", 1);
    dlopen("/System/Library/Frameworks/UIKit.framework/UIKit", 1);
    dlopen("/System/Library/Frameworks/AVFoundation.framework/AVFoundation", 1);
    dlopen("/System/Library/Frameworks/CoreMedia.framework/CoreMedia", 1);
    dlopen("/System/Library/Frameworks/MediaPlayer.framework/MediaPlayer", 1);
    printf("UIApplication: %p\n", objc_getClass("UIApplication"));
    printf("UIWebView: %p\n", objc_getClass("UIWebView"));
    printf("AVPlayer: %p\n", objc_getClass("AVPlayer"));
    printf("AVAudioPlayer: %p\n", objc_getClass("AVAudioPlayer"));
    printf("MPMoviePlayerController: %p\n", objc_getClass("MPMoviePlayerController"));
    printf("CMTimeGetSeconds: %p\n", dlsym((void*)-2, "CMTimeGetSeconds"));
    printf("UIApplicationMain: %p\n", dlsym((void*)-2, "UIApplicationMain"));
    exit(0);
}
