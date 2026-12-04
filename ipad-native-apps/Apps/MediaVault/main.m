#import <UIKit/UIKit.h>

@interface MediaVaultAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([MediaVaultAppDelegate class]));
    }
}
