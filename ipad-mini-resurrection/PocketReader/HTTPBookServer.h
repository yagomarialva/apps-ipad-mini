#import <Foundation/Foundation.h>

@protocol HTTPBookServerDelegate <NSObject>
- (void)httpBookServerDidReceiveNewBook:(NSString *)filename;
@end

@interface HTTPBookServer : NSObject
@property (nonatomic, weak) id<HTTPBookServerDelegate> delegate;
@property (nonatomic, assign, readonly) BOOL running;
@property (nonatomic, assign, readonly) uint16_t port;
- (BOOL)startOnPort:(uint16_t)port;
- (void)stop;
+ (NSString *)localWiFiIPAddress;
@end
