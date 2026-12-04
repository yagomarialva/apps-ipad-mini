#import <Foundation/Foundation.h>

@interface EPUBParser : NSObject
@property (nonatomic, copy) NSString *bookTitle;
@property (nonatomic, copy) NSString *bookAuthor;
@property (nonatomic, copy) NSString *coverImagePath;
@property (nonatomic, strong) NSArray *chapterPaths;
@property (nonatomic, strong) NSArray *tocItems; // Array of @{@"title": ..., @"path": ...}
- (BOOL)parseEPUBAtExtractedPath:(NSString *)rootPath;
@end
