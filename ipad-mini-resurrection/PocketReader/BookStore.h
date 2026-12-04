#import <UIKit/UIKit.h>

@interface BookStore : NSObject
+ (instancetype)shared;
- (NSString *)docsDir;
- (NSArray *)allBookFilenames; // sorted by lastOpened desc, then name
- (NSDictionary *)metadataForBook:(NSString *)filename;
- (void)updateProgressForBook:(NSString *)filename chapter:(NSInteger)chap page:(NSInteger)page totalPages:(NSInteger)total percent:(CGFloat)pct;
- (NSArray *)bookmarksForBook:(NSString *)filename;
- (void)toggleBookmarkForBook:(NSString *)filename chapter:(NSInteger)chap page:(NSInteger)page label:(NSString *)label;
- (NSArray *)highlightsForBook:(NSString *)filename;
- (void)addHighlightForBook:(NSString *)filename chapter:(NSInteger)chap text:(NSString *)text note:(NSString *)note color:(NSString *)color;
- (void)removeHighlightForBook:(NSString *)filename atIndex:(NSUInteger)idx;
- (void)deleteBook:(NSString *)filename;
@end
