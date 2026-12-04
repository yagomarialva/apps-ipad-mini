#import <Foundation/Foundation.h>

@interface MiniZip : NSObject
+ (BOOL)unzipFileAtPath:(NSString *)zipPath toDestination:(NSString *)destPath;
@end
