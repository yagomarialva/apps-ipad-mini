#import "BookStore.h"
#import "MiniZip.h"
#import "EPUBParser.h"

@interface BookStore ()
@property (nonatomic, strong) NSMutableDictionary *db;
@end

@implementation BookStore

+ (instancetype)shared {
    static BookStore *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[BookStore alloc] init];
    });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [self loadDB];
    }
    return self;
}

- (NSString *)docsDir {
    return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
}

- (NSString *)dbPath {
    return [[self docsDir] stringByAppendingPathComponent:@".pocketreader_db.json"];
}

- (void)loadDB {
    NSData *d = [NSData dataWithContentsOfFile:[self dbPath]];
    if (d) {
        NSDictionary *parsed = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
        if ([parsed isKindOfClass:[NSDictionary class]]) {
            self.db = [parsed mutableCopy];
            return;
        }
    }
    self.db = [NSMutableDictionary dictionary];
}

- (void)saveDB {
    NSData *d = [NSJSONSerialization dataWithJSONObject:self.db options:NSJSONWritingPrettyPrinted error:nil];
    [d writeToFile:[self dbPath] atomically:YES];
}

- (NSMutableDictionary *)entryForBook:(NSString *)filename {
    NSDictionary *existing = self.db[filename];
    NSMutableDictionary *entry = existing ? [existing mutableCopy] : [NSMutableDictionary dictionary];
    self.db[filename] = entry;
    return entry;
}

- (NSArray *)allBookFilenames {
    NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:[self docsDir] error:nil];
    NSMutableArray *books = [NSMutableArray array];
    NSSet *exts = [NSSet setWithObjects:@"epub", @"pdf", @"txt", @"html", @"htm", nil];
    for (NSString *f in files) {
        if ([f hasPrefix:@"."]) continue;
        if ([exts containsObject:[[f pathExtension] lowercaseString]]) {
            [books addObject:f];
        }
    }
    [books sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        double ta = [self.db[a][@"lastOpened"] doubleValue];
        double tb = [self.db[b][@"lastOpened"] doubleValue];
        if (ta != tb) return (ta > tb) ? NSOrderedAscending : NSOrderedDescending;
        return [a localizedCaseInsensitiveCompare:b];
    }];
    return books;
}

- (NSDictionary *)metadataForBook:(NSString *)filename {
    NSMutableDictionary *entry = [self entryForBook:filename];
    if (!entry[@"title"]) {
        NSString *ext = [[filename pathExtension] lowercaseString];
        NSString *fullPath = [[self docsDir] stringByAppendingPathComponent:filename];
        NSString *title = [filename stringByDeletingPathExtension];
        NSString *author = [ext uppercaseString];
        NSString *coverPath = @"";

        if ([ext isEqualToString:@"epub"]) {
            NSString *caches = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
            NSString *extractDir = [[caches stringByAppendingPathComponent:@"Books"] stringByAppendingPathComponent:filename];
            if (![[NSFileManager defaultManager] fileExistsAtPath:[extractDir stringByAppendingPathComponent:@"META-INF/container.xml"]]) {
                [MiniZip unzipFileAtPath:fullPath toDestination:extractDir];
            }
            EPUBParser *parser = [[EPUBParser alloc] init];
            if ([parser parseEPUBAtExtractedPath:extractDir]) {
                if (parser.bookTitle.length > 0) title = parser.bookTitle;
                if (parser.bookAuthor.length > 0) author = parser.bookAuthor;
                if (parser.coverImagePath.length > 0) coverPath = parser.coverImagePath;
            }
        }
        entry[@"title"] = title;
        entry[@"author"] = author;
        entry[@"cover"] = coverPath;
        [self saveDB];
    }
    return entry;
}

- (void)updateProgressForBook:(NSString *)filename chapter:(NSInteger)chap page:(NSInteger)page totalPages:(NSInteger)total percent:(CGFloat)pct {
    NSMutableDictionary *entry = [self entryForBook:filename];
    entry[@"chapter"] = @(chap);
    entry[@"page"] = @(page);
    entry[@"totalPages"] = @(total);
    entry[@"percent"] = @(pct);
    entry[@"lastOpened"] = @([[NSDate date] timeIntervalSince1970]);
    [self saveDB];
}

- (NSArray *)bookmarksForBook:(NSString *)filename {
    return self.db[filename][@"bookmarks"] ?: @[];
}

- (void)toggleBookmarkForBook:(NSString *)filename chapter:(NSInteger)chap page:(NSInteger)page label:(NSString *)label {
    NSMutableDictionary *entry = [self entryForBook:filename];
    NSMutableArray *bms = [entry[@"bookmarks"] mutableCopy] ?: [NSMutableArray array];
    NSInteger found = -1;
    for (NSInteger i = 0; i < (NSInteger)bms.count; i++) {
        NSDictionary *b = bms[i];
        if ([b[@"chapter"] integerValue] == chap && [b[@"page"] integerValue] == page) {
            found = i;
            break;
        }
    }
    if (found >= 0) {
        [bms removeObjectAtIndex:(NSUInteger)found];
    } else {
        [bms addObject:@{@"chapter": @(chap), @"page": @(page), @"label": label ?: @""}];
    }
    entry[@"bookmarks"] = bms;
    [self saveDB];
}

- (NSArray *)highlightsForBook:(NSString *)filename {
    return self.db[filename][@"highlights"] ?: @[];
}

- (void)addHighlightForBook:(NSString *)filename chapter:(NSInteger)chap text:(NSString *)text note:(NSString *)note color:(NSString *)color {
    NSMutableDictionary *entry = [self entryForBook:filename];
    NSMutableArray *hls = [entry[@"highlights"] mutableCopy] ?: [NSMutableArray array];
    [hls addObject:@{
        @"chapter": @(chap),
        @"text": text ?: @"",
        @"note": note ?: @"",
        @"color": color ?: @"#FFF59D"
    }];
    entry[@"highlights"] = hls;
    [self saveDB];
}

- (void)removeHighlightForBook:(NSString *)filename atIndex:(NSUInteger)idx {
    NSMutableDictionary *entry = [self entryForBook:filename];
    NSMutableArray *hls = [entry[@"highlights"] mutableCopy] ?: [NSMutableArray array];
    if (idx < hls.count) {
        [hls removeObjectAtIndex:idx];
        entry[@"highlights"] = hls;
        [self saveDB];
    }
}

- (void)deleteBook:(NSString *)filename {
    NSString *path = [[self docsDir] stringByAppendingPathComponent:filename];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    [self.db removeObjectForKey:filename];
    [self saveDB];
}

@end
