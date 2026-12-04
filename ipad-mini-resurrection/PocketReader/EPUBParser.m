#import "EPUBParser.h"

@interface EPUBParser () <NSXMLParserDelegate>
@property (nonatomic, copy) NSString *opfPath;
@property (nonatomic, strong) NSMutableDictionary *manifest;
@property (nonatomic, strong) NSMutableArray *spineIdrefs;
@property (nonatomic, strong) NSMutableString *currentText;
@property (nonatomic, assign) BOOL readingTitle;
@property (nonatomic, assign) BOOL readingAuthor;
@property (nonatomic, copy) NSString *coverId;
@property (nonatomic, copy) NSString *ncxId;
@property (nonatomic, assign) NSInteger mode; // 0 = container, 1 = opf, 2 = ncx
// NCX state
@property (nonatomic, strong) NSMutableArray *parsedTOC;
@property (nonatomic, copy) NSString *currentNavLabel;
@property (nonatomic, assign) BOOL readingNavText;
@property (nonatomic, copy) NSString *opfDir;
@end

@implementation EPUBParser

- (BOOL)parseEPUBAtExtractedPath:(NSString *)rootPath {
    NSString *containerPath = [rootPath stringByAppendingPathComponent:@"META-INF/container.xml"];
    NSData *containerData = [NSData dataWithContentsOfFile:containerPath];
    if (!containerData) return NO;

    self.mode = 0;
    self.opfPath = nil;
    NSXMLParser *p1 = [[NSXMLParser alloc] initWithData:containerData];
    p1.delegate = self;
    [p1 parse];
    if (!self.opfPath) return NO;

    NSString *fullOpfPath = [rootPath stringByAppendingPathComponent:self.opfPath];
    NSData *opfData = [NSData dataWithContentsOfFile:fullOpfPath];
    if (!opfData) return NO;

    self.mode = 1;
    self.manifest = [NSMutableDictionary dictionary];
    self.spineIdrefs = [NSMutableArray array];
    self.bookTitle = nil;
    self.bookAuthor = nil;
    self.coverId = nil;
    self.coverImagePath = nil;
    self.ncxId = nil;

    NSXMLParser *p2 = [[NSXMLParser alloc] initWithData:opfData];
    p2.delegate = self;
    [p2 parse];

    self.opfDir = [fullOpfPath stringByDeletingLastPathComponent];
    NSMutableArray *chapters = [NSMutableArray array];
    for (NSString *idref in self.spineIdrefs) {
        NSString *href = self.manifest[idref];
        if (href) {
            NSString *decoded = [href stringByRemovingPercentEncoding] ?: href;
            NSString *chapPath = [self.opfDir stringByAppendingPathComponent:decoded];
            if ([[NSFileManager defaultManager] fileExistsAtPath:chapPath]) {
                [chapters addObject:chapPath];
            }
        }
    }
    self.chapterPaths = chapters;

    if (self.coverId && self.manifest[self.coverId]) {
        NSString *chref = [self.manifest[self.coverId] stringByRemovingPercentEncoding] ?: self.manifest[self.coverId];
        NSString *cp = [self.opfDir stringByAppendingPathComponent:chref];
        if ([[NSFileManager defaultManager] fileExistsAtPath:cp]) {
            self.coverImagePath = cp;
        }
    }

    self.parsedTOC = [NSMutableArray array];
    NSString *ncxHref = self.ncxId ? self.manifest[self.ncxId] : nil;
    if (!ncxHref) {
        for (NSString *k in self.manifest) {
            if ([[self.manifest[k] lowercaseString] hasSuffix:@".ncx"]) {
                ncxHref = self.manifest[k];
                break;
            }
        }
    }
    if (ncxHref) {
        NSString *decoded = [ncxHref stringByRemovingPercentEncoding] ?: ncxHref;
        NSString *ncxPath = [self.opfDir stringByAppendingPathComponent:decoded];
        NSData *ncxData = [NSData dataWithContentsOfFile:ncxPath];
        if (ncxData) {
            self.mode = 2;
            NSXMLParser *p3 = [[NSXMLParser alloc] initWithData:ncxData];
            p3.delegate = self;
            [p3 parse];
        }
    }
    self.tocItems = self.parsedTOC;
    return chapters.count > 0;
}

- (void)parser:(NSXMLParser *)parser didStartElement:(NSString *)elementName namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qName attributes:(NSDictionary *)attributeDict {
    NSString *local = [[elementName componentsSeparatedByString:@":"] lastObject];
    if (self.mode == 0) {
        if ([local isEqualToString:@"rootfile"]) {
            NSString *fp = attributeDict[@"full-path"];
            if (fp) self.opfPath = fp;
        }
    } else if (self.mode == 1) {
        if ([local isEqualToString:@"item"]) {
            NSString *itemId = attributeDict[@"id"];
            NSString *href = attributeDict[@"href"];
            NSString *props = attributeDict[@"properties"];
            if (itemId && href) {
                self.manifest[itemId] = href;
                if (props && [props rangeOfString:@"cover-image"].location != NSNotFound) {
                    self.coverId = itemId;
                }
            }
        } else if ([local isEqualToString:@"meta"]) {
            if ([attributeDict[@"name"] isEqualToString:@"cover"] && attributeDict[@"content"]) {
                self.coverId = attributeDict[@"content"];
            }
        } else if ([local isEqualToString:@"spine"]) {
            if (attributeDict[@"toc"]) self.ncxId = attributeDict[@"toc"];
        } else if ([local isEqualToString:@"itemref"]) {
            NSString *idref = attributeDict[@"idref"];
            if (idref) [self.spineIdrefs addObject:idref];
        } else if ([local isEqualToString:@"title"]) {
            self.readingTitle = YES;
            self.currentText = [NSMutableString string];
        } else if ([local isEqualToString:@"creator"]) {
            self.readingAuthor = YES;
            self.currentText = [NSMutableString string];
        }
    } else if (self.mode == 2) {
        if ([local isEqualToString:@"text"]) {
            self.readingNavText = YES;
            self.currentText = [NSMutableString string];
        } else if ([local isEqualToString:@"content"]) {
            NSString *src = attributeDict[@"src"];
            if (src && self.currentNavLabel.length > 0) {
                NSString *cleanSrc = [[src componentsSeparatedByString:@"#"] firstObject];
                NSString *decoded = [cleanSrc stringByRemovingPercentEncoding] ?: cleanSrc;
                NSString *fullPath = [self.opfDir stringByAppendingPathComponent:decoded];
                [self.parsedTOC addObject:@{@"title": self.currentNavLabel, @"path": fullPath}];
                self.currentNavLabel = nil;
            }
        }
    }
}

- (void)parser:(NSXMLParser *)parser foundCharacters:(NSString *)string {
    if (self.readingTitle || self.readingAuthor || self.readingNavText) {
        [self.currentText appendString:string];
    }
}

- (void)parser:(NSXMLParser *)parser didEndElement:(NSString *)elementName namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qName {
    NSString *local = [[elementName componentsSeparatedByString:@":"] lastObject];
    if (self.mode == 1) {
        if ([local isEqualToString:@"title"] && self.readingTitle) {
            self.readingTitle = NO;
            if (!self.bookTitle && self.currentText.length > 0) {
                self.bookTitle = [self.currentText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            }
        } else if ([local isEqualToString:@"creator"] && self.readingAuthor) {
            self.readingAuthor = NO;
            if (!self.bookAuthor && self.currentText.length > 0) {
                self.bookAuthor = [self.currentText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            }
        }
    } else if (self.mode == 2) {
        if ([local isEqualToString:@"text"] && self.readingNavText) {
            self.readingNavText = NO;
            self.currentNavLabel = [self.currentText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        }
    }
}

@end
