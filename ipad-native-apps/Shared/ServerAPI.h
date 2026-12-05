#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

extern NSString *SafeStr(id obj);
extern NSString *SafeNumStr(id obj);
extern NSArray *SafeArr(id obj);
extern NSDictionary *SafeDict(id obj);
extern UIColor *ColorFromHex(uint32_t hex);

@interface ServerAPI : NSObject

+ (void)requestJSON:(NSString *)urlString
             method:(NSString *)method
               body:(id)bodyObj
         completion:(void (^)(id json, NSError *error))completion;

+ (void)postMultipart:(NSString *)urlString
               fields:(NSDictionary<NSString *, NSString *> *)fields
           completion:(void (^)(id json, NSError *error))completion;

+ (void)sendMultipart:(NSString *)urlString
               method:(NSString *)method
               fields:(NSDictionary<NSString *, NSString *> *)fields
             fileData:(NSData *)fileData
            fileField:(NSString *)fileField
             fileName:(NSString *)fileName
             mimeType:(NSString *)mimeType
           completion:(void (^)(id json, NSError *error))completion;

+ (void)loadImage:(NSString *)urlString
       completion:(void (^)(UIImage *image))completion;

+ (void)showAlertOn:(UIViewController *)vc
              title:(NSString *)title
            message:(NSString *)message;

+ (void)styleNavBar:(UINavigationController *)nav
           barColor:(UIColor *)barColor
          tintColor:(UIColor *)tintColor
         titleColor:(UIColor *)titleColor;

+ (UILabel *)makeBadgeWithText:(NSString *)text
                     bgColor:(UIColor *)bg
                   textColor:(UIColor *)fg;

@end
