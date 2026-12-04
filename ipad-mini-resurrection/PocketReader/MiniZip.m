#import "MiniZip.h"
#import <zlib.h>

static uint16_t read_u16(const uint8_t *p) {
    return (uint16_t)p[0] | ((uint16_t)p[1] << 8);
}

static uint32_t read_u32(const uint8_t *p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

@implementation MiniZip

+ (BOOL)unzipFileAtPath:(NSString *)zipPath toDestination:(NSString *)destPath {
    NSData *data = [NSData dataWithContentsOfFile:zipPath];
    if (!data || data.length < 22) return NO;

    const uint8_t *bytes = (const uint8_t *)data.bytes;
    NSUInteger len = data.length;

    // Locate End of Central Directory (0x06054b50)
    NSInteger eocdOffset = -1;
    NSInteger minSearch = (len > 65557) ? (NSInteger)(len - 65557) : 0;
    for (NSInteger i = (NSInteger)len - 22; i >= minSearch; i--) {
        if (bytes[i] == 0x50 && bytes[i+1] == 0x4b && bytes[i+2] == 0x05 && bytes[i+3] == 0x06) {
            eocdOffset = i;
            break;
        }
    }
    if (eocdOffset < 0) return NO;

    uint16_t entryCount = read_u16(bytes + eocdOffset + 10);
    uint32_t cdOffset = read_u32(bytes + eocdOffset + 16);
    if (cdOffset >= len) return NO;

    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:destPath withIntermediateDirectories:YES attributes:nil error:nil];

    NSUInteger pos = cdOffset;
    for (uint16_t idx = 0; idx < entryCount; idx++) {
        if (pos + 46 > len) break;
        if (read_u32(bytes + pos) != 0x02014b50) break;

        uint16_t method = read_u16(bytes + pos + 10);
        uint32_t compSize = read_u32(bytes + pos + 20);
        uint32_t uncompSize = read_u32(bytes + pos + 24);
        uint16_t nameLen = read_u16(bytes + pos + 28);
        uint16_t extraLen = read_u16(bytes + pos + 30);
        uint16_t commentLen = read_u16(bytes + pos + 32);
        uint32_t localHeaderOffset = read_u32(bytes + pos + 42);

        if (pos + 46 + nameLen > len) break;
        NSString *name = [[NSString alloc] initWithBytes:(bytes + pos + 46) length:nameLen encoding:NSUTF8StringEncoding];
        pos += 46 + nameLen + extraLen + commentLen;

        if (!name || [name rangeOfString:@".."].location != NSNotFound) continue;
        NSString *fullOutPath = [destPath stringByAppendingPathComponent:name];

        if ([name hasSuffix:@"/"]) {
            [fm createDirectoryAtPath:fullOutPath withIntermediateDirectories:YES attributes:nil error:nil];
            continue;
        }

        if (localHeaderOffset + 30 > len) continue;
        if (read_u32(bytes + localHeaderOffset) != 0x04034b50) continue;

        uint16_t lNameLen = read_u16(bytes + localHeaderOffset + 26);
        uint16_t lExtraLen = read_u16(bytes + localHeaderOffset + 28);
        NSUInteger dataStart = localHeaderOffset + 30 + lNameLen + lExtraLen;
        if (dataStart + compSize > len) continue;

        [fm createDirectoryAtPath:[fullOutPath stringByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:nil error:nil];

        if (method == 0) {
            NSData *outData = [NSData dataWithBytes:(bytes + dataStart) length:compSize];
            [outData writeToFile:fullOutPath atomically:YES];
        } else if (method == 8) {
            NSMutableData *outData = [NSMutableData dataWithLength:uncompSize > 0 ? uncompSize : 4096];
            z_stream strm;
            memset(&strm, 0, sizeof(strm));
            strm.next_in = (Bytef *)(bytes + dataStart);
            strm.avail_in = (uInt)compSize;
            if (inflateInit2(&strm, -MAX_WBITS) == Z_OK) {
                int ret = Z_OK;
                while (ret == Z_OK) {
                    if (strm.total_out >= outData.length) {
                        [outData increaseLengthBy:16384];
                    }
                    strm.next_out = (Bytef *)outData.mutableBytes + strm.total_out;
                    strm.avail_out = (uInt)(outData.length - strm.total_out);
                    ret = inflate(&strm, Z_NO_FLUSH);
                }
                if (ret == Z_STREAM_END) {
                    [outData setLength:strm.total_out];
                    [outData writeToFile:fullOutPath atomically:YES];
                }
                inflateEnd(&strm);
            }
        }
    }
    return YES;
}

@end
