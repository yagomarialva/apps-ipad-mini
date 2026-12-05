#import "ServerAPI.h"

NSString *SafeStr(id obj) {
    if (!obj || obj == [NSNull null]) return @"";
    if ([obj isKindOfClass:[NSString class]]) return (NSString *)obj;
    if ([obj respondsToSelector:@selector(stringValue)]) return [obj stringValue];
    return [obj description];
}

NSString *SafeNumStr(id obj) {
    if (!obj || obj == [NSNull null]) return @"0";
    if ([obj isKindOfClass:[NSNumber class]]) return [(NSNumber *)obj stringValue];
    if ([obj isKindOfClass:[NSString class]]) return (NSString *)obj;
    return @"0";
}

NSArray *SafeArr(id obj) {
    if ([obj isKindOfClass:[NSArray class]]) return (NSArray *)obj;
    return @[];
}

NSDictionary *SafeDict(id obj) {
    if ([obj isKindOfClass:[NSDictionary class]]) return (NSDictionary *)obj;
    return @{};
}

UIColor *ColorFromHex(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0
                           alpha:1.0];
}

@implementation ServerAPI

+ (NSURLSession *)sharedSession {
    static NSURLSession *session = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 60.0;
        cfg.timeoutIntervalForResource = 120.0;
        session = [NSURLSession sessionWithConfiguration:cfg];
    });
    return session;
}

+ (NSCache *)imageCache {
    static NSCache *cache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cache = [[NSCache alloc] init];
        cache.countLimit = 180;
    });
    return cache;
}

+ (void)requestJSON:(NSString *)urlString
             method:(NSString *)method
               body:(id)bodyObj
         completion:(void (^)(id json, NSError *error))completion {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        NSError *err = [NSError errorWithDomain:@"ServerAPI" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"URL inválida"}];
        if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, err); });
        return;
    }
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = method ?: @"GET";
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    if (bodyObj) {
        NSError *jsonErr = nil;
        NSData *data = [NSJSONSerialization dataWithJSONObject:bodyObj options:0 error:&jsonErr];
        if (jsonErr) {
            if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, jsonErr); });
            return;
        }
        req.HTTPBody = data;
        [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    }

    NSURLSessionDataTask *task = [[self sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, error); });
            return;
        }
        NSHTTPURLResponse *httpResp = (NSHTTPURLResponse *)response;
        NSInteger code = httpResp ? httpResp.statusCode : 200;
        if (code >= 400) {
            NSString *bodyStr = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"";
            NSString *msg = [NSString stringWithFormat:@"HTTP %ld: %@", (long)code, bodyStr.length > 200 ? [bodyStr substringToIndex:200] : bodyStr];
            NSError *httpErr = [NSError errorWithDomain:@"ServerAPI" code:code userInfo:@{NSLocalizedDescriptionKey: msg}];
            if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, httpErr); });
            return;
        }
        if (!data || data.length == 0) {
            if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(@{}, nil); });
            return;
        }
        NSError *parseErr = nil;
        id json = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:&parseErr];
        if (parseErr) {
            NSString *txt = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(txt ?: @{}, nil); });
            return;
        }
        if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(json, nil); });
    }];
    [task resume];
}

+ (void)postMultipart:(NSString *)urlString
               fields:(NSDictionary<NSString *, NSString *> *)fields
           completion:(void (^)(id json, NSError *error))completion {
    [self sendMultipart:urlString method:@"POST" fields:fields fileData:nil fileField:nil fileName:nil mimeType:nil completion:completion];
}

+ (void)sendMultipart:(NSString *)urlString
               method:(NSString *)method
               fields:(NSDictionary<NSString *, NSString *> *)fields
             fileData:(NSData *)fileData
            fileField:(NSString *)fileField
             fileName:(NSString *)fileName
             mimeType:(NSString *)mimeType
           completion:(void (^)(id json, NSError *error))completion {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        NSError *err = [NSError errorWithDomain:@"ServerAPI" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"URL inválida"}];
        if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, err); });
        return;
    }
    NSString *boundary = @"----HestiaBoundary7f284dd7";
    NSMutableData *body = [NSMutableData data];
    for (NSString *key in fields) {
        NSString *val = fields[key] ?: @"";
        [body appendData:[[NSString stringWithFormat:@"--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
        [body appendData:[[NSString stringWithFormat:@"Content-Disposition: form-data; name=\"%@\"\r\n\r\n%@\r\n", key, val] dataUsingEncoding:NSUTF8StringEncoding]];
    }
    if (fileData && fileField.length > 0) {
        [body appendData:[[NSString stringWithFormat:@"--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
        [body appendData:[[NSString stringWithFormat:@"Content-Disposition: form-data; name=\"%@\"; filename=\"%@\"\r\n", fileField, fileName ?: @"photo.jpg"] dataUsingEncoding:NSUTF8StringEncoding]];
        [body appendData:[[NSString stringWithFormat:@"Content-Type: %@\r\n\r\n", mimeType ?: @"image/jpeg"] dataUsingEncoding:NSUTF8StringEncoding]];
        [body appendData:fileData];
        [body appendData:[@"\r\n" dataUsingEncoding:NSUTF8StringEncoding]];
    }
    [body appendData:[[NSString stringWithFormat:@"--%@--\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = method ?: @"POST";
    req.HTTPBody = body;
    [req setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];

    NSURLSessionDataTask *task = [[self sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, error); });
            return;
        }
        NSHTTPURLResponse *httpResp = (NSHTTPURLResponse *)response;
        NSInteger code = httpResp ? httpResp.statusCode : 200;
        if (code >= 400) {
            NSString *bodyStr = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"";
            NSString *msg = [NSString stringWithFormat:@"HTTP %ld: %@", (long)code, bodyStr.length > 200 ? [bodyStr substringToIndex:200] : bodyStr];
            NSError *httpErr = [NSError errorWithDomain:@"ServerAPI" code:code userInfo:@{NSLocalizedDescriptionKey: msg}];
            if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, httpErr); });
            return;
        }
        id json = (data && data.length > 0) ? [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:nil] : @{};
        if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(json ?: @{}, nil); });
    }];
    [task resume];
}

+ (void)loadImage:(NSString *)urlString completion:(void (^)(UIImage *image))completion {
    if (!urlString || urlString.length == 0) {
        if (completion) completion(nil);
        return;
    }
    UIImage *cached = [[self imageCache] objectForKey:urlString];
    if (cached) {
        if (completion) completion(cached);
        return;
    }
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        if (completion) completion(nil);
        return;
    }
    NSURLSessionDataTask *task = [[self sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        UIImage *img = (data && !error) ? [UIImage imageWithData:data] : nil;
        if (img) {
            [[self imageCache] setObject:img forKey:urlString];
        }
        if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(img); });
    }];
    [task resume];
}

+ (void)showAlertOn:(UIViewController *)vc title:(NSString *)title message:(NSString *)message {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [vc presentViewController:ac animated:YES completion:nil];
}

+ (void)styleNavBar:(UINavigationController *)nav
           barColor:(UIColor *)barColor
          tintColor:(UIColor *)tintColor
         titleColor:(UIColor *)titleColor {
    nav.navigationBar.barTintColor = barColor;
    nav.navigationBar.tintColor = tintColor;
    nav.navigationBar.titleTextAttributes = @{
        NSForegroundColorAttributeName: titleColor,
        NSFontAttributeName: [UIFont boldSystemFontOfSize:18]
    };
    nav.navigationBar.translucent = NO;
}

+ (UILabel *)makeBadgeWithText:(NSString *)text bgColor:(UIColor *)bg textColor:(UIColor *)fg {
    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = [NSString stringWithFormat:@" %@ ", text];
    lbl.font = [UIFont boldSystemFontOfSize:11];
    lbl.textColor = fg;
    lbl.backgroundColor = bg;
    lbl.layer.cornerRadius = 4;
    lbl.clipsToBounds = YES;
    [lbl sizeToFit];
    CGRect f = lbl.frame;
    f.size.height += 4;
    f.size.width += 4;
    lbl.frame = f;
    lbl.textAlignment = NSTextAlignmentCenter;
    return lbl;
}

@end
