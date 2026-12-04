#import "HTTPBookServer.h"
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <ifaddrs.h>
#import <unistd.h>

@interface HTTPBookServer ()
@property (nonatomic, assign) int listenFD;
@property (nonatomic, assign, readwrite) BOOL running;
@property (nonatomic, assign, readwrite) uint16_t port;
@end

@implementation HTTPBookServer

+ (NSString *)localWiFiIPAddress {
    NSString *address = @"127.0.0.1";
    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces) == 0) {
        struct ifaddrs *temp = interfaces;
        while (temp != NULL) {
            if (temp->ifa_addr && temp->ifa_addr->sa_family == AF_INET) {
                NSString *name = [NSString stringWithUTF8String:temp->ifa_name];
                if ([name isEqualToString:@"en0"]) {
                    char buf[INET_ADDRSTRLEN];
                    struct sockaddr_in *sin = (struct sockaddr_in *)temp->ifa_addr;
                    if (inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf))) {
                        address = [NSString stringWithUTF8String:buf];
                        break;
                    }
                }
            }
            temp = temp->ifa_next;
        }
        freeifaddrs(interfaces);
    }
    return address;
}

- (BOOL)startOnPort:(uint16_t)port {
    if (self.running) return YES;
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return NO;

    int yes = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof(yes));

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = INADDR_ANY;
    addr.sin_port = htons(port);

    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        close(fd);
        return NO;
    }
    if (listen(fd, 8) < 0) {
        close(fd);
        return NO;
    }

    self.listenFD = fd;
    self.port = port;
    self.running = YES;

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0), ^{
        while (self.running) {
            struct sockaddr_in clientAddr;
            socklen_t clientLen = sizeof(clientAddr);
            int clientFD = accept(self.listenFD, (struct sockaddr *)&clientAddr, &clientLen);
            if (clientFD < 0) break;
            dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                [self handleClient:clientFD];
            });
        }
    });
    return YES;
}

- (void)stop {
    self.running = NO;
    if (self.listenFD >= 0) {
        close(self.listenFD);
        self.listenFD = -1;
    }
}

- (void)handleClient:(int)fd {
    NSMutableData *requestData = [NSMutableData data];
    uint8_t buf[8192];
    NSRange headerEndRange = NSMakeRange(NSNotFound, 0);
    NSData *crlf2 = [@"\r\n\r\n" dataUsingEncoding:NSUTF8StringEncoding];

    while (headerEndRange.location == NSNotFound) {
        ssize_t n = recv(fd, buf, sizeof(buf), 0);
        if (n <= 0) { close(fd); return; }
        [requestData appendBytes:buf length:(NSUInteger)n];
        headerEndRange = [requestData rangeOfData:crlf2 options:0 range:NSMakeRange(0, requestData.length)];
        if (requestData.length > 65536 && headerEndRange.location == NSNotFound) { close(fd); return; }
    }

    NSUInteger headerEnd = headerEndRange.location + headerEndRange.length;
    NSString *headerStr = [[NSString alloc] initWithData:[requestData subdataWithRange:NSMakeRange(0, headerEndRange.location)] encoding:NSUTF8StringEncoding];
    NSArray *lines = [headerStr componentsSeparatedByString:@"\r\n"];
    if (lines.count == 0) { close(fd); return; }

    NSString *requestLine = lines[0];
    if ([requestLine hasPrefix:@"GET "]) {
        [self sendHomePageToFD:fd];
        close(fd);
        return;
    }

    if ([requestLine hasPrefix:@"POST /upload"]) {
        NSInteger contentLength = 0;
        NSString *boundary = nil;
        for (NSString *line in lines) {
            NSString *lower = [line lowercaseString];
            if ([lower hasPrefix:@"content-length:"]) {
                contentLength = [[line substringFromIndex:15] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]].integerValue;
            } else if ([lower hasPrefix:@"content-type:"]) {
                NSRange bRange = [line rangeOfString:@"boundary="];
                if (bRange.location != NSNotFound) {
                    boundary = [[line substringFromIndex:bRange.location + bRange.length] stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"\" \t\r\n"]];
                }
            }
        }

        if (contentLength <= 0 || !boundary) {
            [self sendResponseToFD:fd status:@"400 Bad Request" body:@"Invalid upload"];
            close(fd);
            return;
        }

        while ((NSInteger)(requestData.length - headerEnd) < contentLength) {
            ssize_t n = recv(fd, buf, sizeof(buf), 0);
            if (n <= 0) break;
            [requestData appendBytes:buf length:(NSUInteger)n];
        }

        NSData *bodyData = [requestData subdataWithRange:NSMakeRange(headerEnd, MIN((NSUInteger)contentLength, requestData.length - headerEnd))];
        NSString *savedName = [self parseAndSaveMultipart:bodyData boundary:boundary];
        if (savedName) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if ([self.delegate respondsToSelector:@selector(httpBookServerDidReceiveNewBook:)]) {
                    [self.delegate httpBookServerDidReceiveNewBook:savedName];
                }
            });
            [self sendRedirectHomeToFD:fd];
        } else {
            [self sendResponseToFD:fd status:@"400 Bad Request" body:@"Could not save EPUB/PDF file"];
        }
        close(fd);
        return;
    }

    [self sendResponseToFD:fd status:@"404 Not Found" body:@"Not found"];
    close(fd);
}

- (NSString *)parseAndSaveMultipart:(NSData *)body boundary:(NSString *)boundary {
    NSData *boundaryData = [[@"--" stringByAppendingString:boundary] dataUsingEncoding:NSUTF8StringEncoding];
    NSData *crlf2 = [@"\r\n\r\n" dataUsingEncoding:NSUTF8StringEncoding];

    NSRange b1 = [body rangeOfData:boundaryData options:0 range:NSMakeRange(0, body.length)];
    if (b1.location == NSNotFound) return nil;

    NSRange partHeaderEnd = [body rangeOfData:crlf2 options:0 range:NSMakeRange(b1.location, body.length - b1.location)];
    if (partHeaderEnd.location == NSNotFound) return nil;

    NSString *partHeader = [[NSString alloc] initWithData:[body subdataWithRange:NSMakeRange(b1.location, partHeaderEnd.location - b1.location)] encoding:NSUTF8StringEncoding];
    NSRange fnRange = [partHeader rangeOfString:@"filename=\""];
    if (fnRange.location == NSNotFound) return nil;
    NSUInteger fnStart = fnRange.location + fnRange.length;
    NSRange fnEnd = [partHeader rangeOfString:@"\"" options:0 range:NSMakeRange(fnStart, partHeader.length - fnStart)];
    if (fnEnd.location == NSNotFound) return nil;

    NSString *filename = [[partHeader substringWithRange:NSMakeRange(fnStart, fnEnd.location - fnStart)] lastPathComponent];
    NSString *ext = [[filename pathExtension] lowercaseString];
    if (![ext isEqualToString:@"epub"] && ![ext isEqualToString:@"pdf"] && ![ext isEqualToString:@"txt"] && ![ext isEqualToString:@"html"] && ![ext isEqualToString:@"htm"]) return nil;

    NSUInteger fileStart = partHeaderEnd.location + partHeaderEnd.length;
    NSData *endBoundary = [[@"\r\n--" stringByAppendingString:boundary] dataUsingEncoding:NSUTF8StringEncoding];
    NSRange b2 = [body rangeOfData:endBoundary options:0 range:NSMakeRange(fileStart, body.length - fileStart)];
    if (b2.location == NSNotFound) return nil;

    NSData *fileData = [body subdataWithRange:NSMakeRange(fileStart, b2.location - fileStart)];
    NSString *docsDir = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSString *dest = [docsDir stringByAppendingPathComponent:filename];
    if ([fileData writeToFile:dest atomically:YES]) {
        return filename;
    }
    return nil;
}

- (void)sendHomePageToFD:(int)fd {
    NSString *docsDir = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:docsDir error:nil];
    NSMutableString *listHTML = [NSMutableString string];
    for (NSString *f in files) {
        NSString *ext = [[f pathExtension] lowercaseString];
        if ([ext isEqualToString:@"epub"] || [ext isEqualToString:@"pdf"]) {
            [listHTML appendFormat:@"<li>%@</li>", f];
        }
    }
    if (listHTML.length == 0) [listHTML appendString:@"<li><i>Nenhum livro ainda</i></li>"];

    NSString *html = [NSString stringWithFormat:
        @"<!DOCTYPE html><html><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>"
        @"<title>PocketReader Wi-Fi Transfer</title>"
        @"<style>body{font-family:-apple-system,sans-serif;max-width:560px;margin:40px auto;padding:0 16px;background:#f7f5f0;color:#222}"
        @".card{background:#fff;padding:24px;border-radius:12px;box-shadow:0 2px 10px rgba(0,0,0,.08)}"
        @"h1{margin-top:0;font-size:22px}input[type=file]{margin:16px 0;display:block;width:100%%}"
        @"button{background:#111;color:#fff;border:none;padding:12px 20px;border-radius:8px;font-size:16px;cursor:pointer}</style></head>"
        @"<body><div class='card'><h1>PocketReader — Enviar Livro (.epub / .pdf)</h1>"
        @"<form action='/upload' method='post' enctype='multipart/form-data'>"
        @"<input type='file' name='book' accept='.epub,.pdf' required>"
        @"<button type='submit'>Enviar para o iPad</button></form>"
        @"<h3>Livros no iPad:</h3><ul>%@</ul></div></body></html>", listHTML];
    [self sendResponseToFD:fd status:@"200 OK" body:html];
}

- (void)sendRedirectHomeToFD:(int)fd {
    NSString *resp = @"HTTP/1.1 303 See Other\r\nLocation: /\r\nConnection: close\r\n\r\n";
    NSData *d = [resp dataUsingEncoding:NSUTF8StringEncoding];
    send(fd, d.bytes, d.length, 0);
}

- (void)sendResponseToFD:(int)fd status:(NSString *)status body:(NSString *)body {
    NSData *bodyData = [body dataUsingEncoding:NSUTF8StringEncoding];
    NSString *hdr = [NSString stringWithFormat:@"HTTP/1.1 %@\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %lu\r\nConnection: close\r\n\r\n", status, (unsigned long)bodyData.length];
    NSData *hdrData = [hdr dataUsingEncoding:NSUTF8StringEncoding];
    send(fd, hdrData.bytes, hdrData.length, 0);
    send(fd, bodyData.bytes, bodyData.length, 0);
}

@end
