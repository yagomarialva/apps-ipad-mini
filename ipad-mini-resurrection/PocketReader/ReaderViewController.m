#import "ReaderViewController.h"
#import "MiniZip.h"
#import "EPUBParser.h"
#import "BookStore.h"

typedef NS_ENUM(NSInteger, ReaderTheme) {
    ReaderThemeLight = 0,
    ReaderThemeSepia = 1,
    ReaderThemeEInk  = 2,
    ReaderThemeDark  = 3
};

@interface ReaderDrawerVC : UITableViewController
@property (nonatomic, strong) NSArray *tocItems;
@property (nonatomic, strong) NSArray *chapters;
@property (nonatomic, copy) NSString *bookKey;
@property (nonatomic, copy) void (^onSelectChapter)(NSInteger chap, NSInteger page);
@property (nonatomic, strong) UISegmentedControl *seg;
@end

@implementation ReaderDrawerVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.seg = [[UISegmentedControl alloc] initWithItems:@[@"Sumario", @"Marcadores", @"Notas"]];
    self.seg.selectedSegmentIndex = 0;
    [self.seg addTarget:self.tableView action:@selector(reloadData) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = self.seg;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    if (self.seg.selectedSegmentIndex == 0) return self.tocItems.count > 0 ? self.tocItems.count : self.chapters.count;
    if (self.seg.selectedSegmentIndex == 1) return [[BookStore shared] bookmarksForBook:self.bookKey].count;
    return [[BookStore shared] highlightsForBook:self.bookKey].count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"c"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    cell.textLabel.numberOfLines = 2;
    cell.detailTextLabel.numberOfLines = 2;
    if (self.seg.selectedSegmentIndex == 0) {
        if (self.tocItems.count > 0) {
            cell.textLabel.text = self.tocItems[ip.row][@"title"];
            cell.detailTextLabel.text = nil;
        } else {
            cell.textLabel.text = [NSString stringWithFormat:@"Capitulo %ld", (long)(ip.row + 1)];
            cell.detailTextLabel.text = nil;
        }
    } else if (self.seg.selectedSegmentIndex == 1) {
        NSDictionary *bm = [[BookStore shared] bookmarksForBook:self.bookKey][ip.row];
        cell.textLabel.text = bm[@"label"] ?: @"Marcador";
        cell.detailTextLabel.text = [NSString stringWithFormat:@"Cap %ld • Pag %ld", (long)([bm[@"chapter"] integerValue] + 1), (long)([bm[@"page"] integerValue] + 1)];
    } else {
        NSDictionary *hl = [[BookStore shared] highlightsForBook:self.bookKey][ip.row];
        cell.textLabel.text = hl[@"text"];
        cell.detailTextLabel.text = [hl[@"note"] length] > 0 ? [@"Nota: " stringByAppendingString:hl[@"note"]] : [NSString stringWithFormat:@"Cap %ld", (long)([hl[@"chapter"] integerValue] + 1)];
    }
    return cell;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    NSInteger chap = 0, page = 0;
    if (self.seg.selectedSegmentIndex == 0) {
        if (self.tocItems.count > 0) {
            NSString *p = self.tocItems[ip.row][@"path"];
            NSUInteger idx = [self.chapters indexOfObject:p];
            chap = (idx != NSNotFound) ? (NSInteger)idx : 0;
        } else {
            chap = ip.row;
        }
    } else if (self.seg.selectedSegmentIndex == 1) {
        NSDictionary *bm = [[BookStore shared] bookmarksForBook:self.bookKey][ip.row];
        chap = [bm[@"chapter"] integerValue];
        page = [bm[@"page"] integerValue];
    } else {
        NSDictionary *hl = [[BookStore shared] highlightsForBook:self.bookKey][ip.row];
        chap = [hl[@"chapter"] integerValue];
    }
    [self dismissViewControllerAnimated:YES completion:^{
        if (self.onSelectChapter) self.onSelectChapter(chap, page);
    }];
}
@end

@interface ReaderViewController () <UIWebViewDelegate, UIGestureRecognizerDelegate>
@property (nonatomic, copy) NSString *bookPath;
@property (nonatomic, copy) NSString *bookKey;
@property (nonatomic, assign) BOOL isPDF;
@property (nonatomic, assign) BOOL isPlainText;
@property (nonatomic, strong) UIWebView *webView;
@property (nonatomic, strong) UIView *nightOverlay;
@property (nonatomic, strong) NSArray *chapters;
@property (nonatomic, strong) NSArray *tocItems;
@property (nonatomic, assign) NSInteger currentChapter;
@property (nonatomic, assign) NSInteger currentPage;
@property (nonatomic, assign) NSInteger totalPagesInChapter;
@property (nonatomic, assign) NSInteger pendingPage;
@property (nonatomic, assign) BOOL goToLastPageOnLoad;
// Appearance settings
@property (nonatomic, assign) NSInteger fontSize;
@property (nonatomic, assign) NSInteger marginPx;
@property (nonatomic, assign) NSInteger fontIndex;
@property (nonatomic, assign) CGFloat lineHeight;
@property (nonatomic, assign) ReaderTheme theme;
// Kindle HUD
@property (nonatomic, assign) BOOL hudVisible;
@property (nonatomic, strong) UIView *bottomHUD;
@property (nonatomic, strong) UILabel *footerLabel;
@property (nonatomic, strong) UILabel *hudProgressLabel;
@property (nonatomic, strong) UISlider *scrubber;
@property (nonatomic, strong) UIView *aaPanel;
@property (nonatomic, strong) UIBarButtonItem *bookmarkBtn;
@end

@implementation ReaderViewController

- (instancetype)initWithBookPath:(NSString *)path {
    self = [super init];
    if (self) {
        _bookPath = [path copy];
        _bookKey = [path lastPathComponent];
        NSString *ext = [[path pathExtension] lowercaseString];
        _isPDF = [ext isEqualToString:@"pdf"];
        _isPlainText = [ext isEqualToString:@"txt"];
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _fontSize = [ud integerForKey:@"pr_fontSize"] ?: 18;
        _marginPx = [ud integerForKey:@"pr_margin"] ?: 28;
        _fontIndex = [ud integerForKey:@"pr_fontIndex"];
        _lineHeight = [ud floatForKey:@"pr_lineHeight"] ?: 1.55f;
        _theme = (ReaderTheme)[ud integerForKey:@"pr_theme"];
        _hudVisible = YES;
    }
    return self;
}

- (BOOL)prefersStatusBarHidden {
    return !self.hudVisible;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.edgesForExtendedLayout = UIRectEdgeAll;
    self.automaticallyAdjustsScrollViewInsets = NO;

    NSDictionary *meta = [[BookStore shared] metadataForBook:self.bookKey];
    self.title = meta[@"title"] ?: [self.bookKey stringByDeletingPathExtension];
    self.currentChapter = [meta[@"chapter"] integerValue];
    self.pendingPage = [meta[@"page"] integerValue];

    self.webView = [[UIWebView alloc] initWithFrame:self.view.bounds];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView.delegate = self;
    self.webView.scalesPageToFit = self.isPDF;
    self.webView.scrollView.bounces = NO;
    if (!self.isPDF) {
        self.webView.scrollView.scrollEnabled = NO;
    }
    [self.view addSubview:self.webView];

    self.nightOverlay = [[UIView alloc] initWithFrame:self.view.bounds];
    self.nightOverlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.nightOverlay.userInteractionEnabled = NO;
    self.nightOverlay.hidden = YES;
    [self.view addSubview:self.nightOverlay];

    // Subtle Kindle footer (always visible when reading)
    self.footerLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, self.view.bounds.size.height - 26, self.view.bounds.size.width - 40, 20)];
    self.footerLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    self.footerLabel.font = [UIFont systemFontOfSize:11];
    self.footerLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.footerLabel];

    [self setupNavAndHUD];
    [self setupGestures];
    [self setupMenuItems];
    [self applyThemeToChrome];

    if (self.isPDF) {
        [self.webView loadRequest:[NSURLRequest requestWithURL:[NSURL fileURLWithPath:self.bookPath]]];
    } else if (self.isPlainText) {
        NSString *txt = [NSString stringWithContentsOfFile:self.bookPath encoding:NSUTF8StringEncoding error:nil] ?: @"";
        NSString *escaped = [[txt stringByReplacingOccurrencesOfString:@"&" withString:@"&amp;"] stringByReplacingOccurrencesOfString:@"<" withString:@"&lt;"];
        NSString *html = [NSString stringWithFormat:@"<html><body><pre style='white-space:pre-wrap;font-family:inherit'>%@</pre></body></html>", escaped];
        [self.webView loadHTMLString:html baseURL:nil];
    } else {
        [self openEPUB];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self saveProgress];
}

- (void)setupNavAndHUD {
    UIBarButtonItem *tocBtn = [[UIBarButtonItem alloc] initWithTitle:@"Sumario" style:UIBarButtonItemStylePlain target:self action:@selector(openDrawer)];
    self.bookmarkBtn = [[UIBarButtonItem alloc] initWithTitle:@"☆" style:UIBarButtonItemStylePlain target:self action:@selector(toggleBookmark)];
    UIBarButtonItem *aaBtn = [[UIBarButtonItem alloc] initWithTitle:@"Aa" style:UIBarButtonItemStylePlain target:self action:@selector(toggleAaPanel)];
    self.navigationItem.rightBarButtonItems = @[aaBtn, self.bookmarkBtn, tocBtn];

    // Bottom HUD
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.bottomHUD = [[UIView alloc] initWithFrame:CGRectMake(0, h - 76, w, 76)];
    self.bottomHUD.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    self.bottomHUD.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.92];

    self.hudProgressLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 6, w - 32, 20)];
    self.hudProgressLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.hudProgressLabel.font = [UIFont systemFontOfSize:12];
    self.hudProgressLabel.textColor = [UIColor whiteColor];
    self.hudProgressLabel.textAlignment = NSTextAlignmentCenter;
    [self.bottomHUD addSubview:self.hudProgressLabel];

    self.scrubber = [[UISlider alloc] initWithFrame:CGRectMake(20, 30, w - 40, 34)];
    self.scrubber.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.scrubber addTarget:self action:@selector(scrubberChanged:) forControlEvents:UIControlEventTouchUpInside];
    [self.bottomHUD addSubview:self.scrubber];
    [self.view addSubview:self.bottomHUD];

    [self buildAaPanel];
    [self setHUDVisible:NO animated:NO];
}

- (void)buildAaPanel {
    CGFloat w = MIN(360, self.view.bounds.size.width - 32);
    self.aaPanel = [[UIView alloc] initWithFrame:CGRectMake((self.view.bounds.size.width - w)/2.0, 84, w, 290)];
    self.aaPanel.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    self.aaPanel.backgroundColor = [UIColor colorWithWhite:0.97 alpha:0.98];
    self.aaPanel.layer.cornerRadius = 14;
    self.aaPanel.layer.borderWidth = 1;
    self.aaPanel.layer.borderColor = [UIColor colorWithWhite:0.8 alpha:1.0].CGColor;
    self.aaPanel.hidden = YES;

    UILabel *bLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 14, 70, 24)];
    bLbl.text = @"Brilho"; bLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.aaPanel addSubview:bLbl];

    UISlider *bSlider = [[UISlider alloc] initWithFrame:CGRectMake(88, 10, w - 104, 30)];
    bSlider.value = [UIScreen mainScreen].brightness;
    [bSlider addTarget:self action:@selector(brightnessChanged:) forControlEvents:UIControlEventValueChanged];
    [self.aaPanel addSubview:bSlider];

    // Themes
    NSArray *tNames = @[@"Claro", @"Sepia", @"E-Ink", @"Noturno"];
    UISegmentedControl *tSeg = [[UISegmentedControl alloc] initWithItems:tNames];
    tSeg.frame = CGRectMake(16, 54, w - 32, 32);
    tSeg.selectedSegmentIndex = self.theme;
    [tSeg addTarget:self action:@selector(themeSegChanged:) forControlEvents:UIControlEventValueChanged];
    [self.aaPanel addSubview:tSeg];

    // Fonts
    NSArray *fNames = @[@"Georgia", @"Palatino", @"Sans", @"Mono"];
    UISegmentedControl *fSeg = [[UISegmentedControl alloc] initWithItems:fNames];
    fSeg.frame = CGRectMake(16, 100, w - 32, 32);
    fSeg.selectedSegmentIndex = self.fontIndex;
    [fSeg addTarget:self action:@selector(fontSegChanged:) forControlEvents:UIControlEventValueChanged];
    [self.aaPanel addSubview:fSeg];

    // Font Size A- / A+
    UIButton *aMinus = [UIButton buttonWithType:UIButtonTypeSystem];
    aMinus.frame = CGRectMake(16, 148, (w - 44)/2.0, 36);
    [aMinus setTitle:@"A-" forState:UIControlStateNormal];
    aMinus.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    aMinus.layer.borderWidth = 1; aMinus.layer.borderColor = [UIColor lightGrayColor].CGColor; aMinus.layer.cornerRadius = 8;
    [aMinus addTarget:self action:@selector(decreaseFont) forControlEvents:UIControlEventTouchUpInside];
    [self.aaPanel addSubview:aMinus];

    UIButton *aPlus = [UIButton buttonWithType:UIButtonTypeSystem];
    aPlus.frame = CGRectMake(28 + (w - 44)/2.0, 148, (w - 44)/2.0, 36);
    [aPlus setTitle:@"A+" forState:UIControlStateNormal];
    aPlus.titleLabel.font = [UIFont boldSystemFontOfSize:20];
    aPlus.layer.borderWidth = 1; aPlus.layer.borderColor = [UIColor lightGrayColor].CGColor; aPlus.layer.cornerRadius = 8;
    [aPlus addTarget:self action:@selector(increaseFont) forControlEvents:UIControlEventTouchUpInside];
    [self.aaPanel addSubview:aPlus];

    // Line spacing
    UISegmentedControl *lSeg = [[UISegmentedControl alloc] initWithItems:@[@"Compacto", @"Medio", @"Amplo"]];
    lSeg.frame = CGRectMake(16, 200, w - 32, 32);
    lSeg.selectedSegmentIndex = (self.lineHeight < 1.4) ? 0 : (self.lineHeight > 1.7 ? 2 : 1);
    [lSeg addTarget:self action:@selector(lineSegChanged:) forControlEvents:UIControlEventValueChanged];
    [self.aaPanel addSubview:lSeg];

    UIButton *closeAa = [UIButton buttonWithType:UIButtonTypeSystem];
    closeAa.frame = CGRectMake(16, 244, w - 32, 34);
    [closeAa setTitle:@"Fechar" forState:UIControlStateNormal];
    [closeAa addTarget:self action:@selector(toggleAaPanel) forControlEvents:UIControlEventTouchUpInside];
    [self.aaPanel addSubview:closeAa];

    [self.view addSubview:self.aaPanel];
}

- (void)setupGestures {
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
    tap.delegate = self;
    [self.webView addGestureRecognizer:tap];

    UISwipeGestureRecognizer *swipeL = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(nextPage)];
    swipeL.direction = UISwipeGestureRecognizerDirectionLeft;
    [self.webView addGestureRecognizer:swipeL];

    UISwipeGestureRecognizer *swipeR = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(prevPage)];
    swipeR.direction = UISwipeGestureRecognizerDirectionRight;
    [self.webView addGestureRecognizer:swipeR];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

- (void)handleTap:(UITapGestureRecognizer *)tap {
    if (!self.aaPanel.hidden) {
        self.aaPanel.hidden = YES;
        return;
    }
    if (self.isPDF) {
        [self setHUDVisible:!self.hudVisible animated:YES];
        return;
    }
    CGPoint pt = [tap locationInView:self.webView];
    CGFloat w = self.webView.bounds.size.width;
    if (pt.x < w * 0.24) {
        [self prevPage];
    } else if (pt.x > w * 0.76) {
        [self nextPage];
    } else {
        [self setHUDVisible:!self.hudVisible animated:YES];
    }
}

- (void)setHUDVisible:(BOOL)visible animated:(BOOL)animated {
    self.hudVisible = visible;
    [self.navigationController setNavigationBarHidden:!visible animated:animated];
    self.bottomHUD.hidden = !visible || self.isPDF;
    if (!visible) self.aaPanel.hidden = YES;
    [self setNeedsStatusBarAppearanceUpdate];
}

- (void)setupMenuItems {
    UIMenuItem *hl = [[UIMenuItem alloc] initWithTitle:@"Destacar" action:@selector(highlightSelection)];
    UIMenuItem *nt = [[UIMenuItem alloc] initWithTitle:@"Anotar" action:@selector(noteSelection)];
    [UIMenuController sharedMenuController].menuItems = @[hl, nt];
}

- (BOOL)canPerformAction:(SEL)action withSender:(id)sender {
    if (action == @selector(highlightSelection) || action == @selector(noteSelection)) return YES;
    return [super canPerformAction:action withSender:sender];
}

- (void)highlightSelection {
    NSString *sel = [self.webView stringByEvaluatingJavaScriptFromString:@"window.getSelection().toString()"];
    if (sel.length > 0) {
        [[BookStore shared] addHighlightForBook:self.bookKey chapter:self.currentChapter text:sel note:@"" color:@"#FFF59D"];
    }
}

- (void)noteSelection {
    NSString *sel = [self.webView stringByEvaluatingJavaScriptFromString:@"window.getSelection().toString()"];
    if (sel.length == 0) return;
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Adicionar Nota" message:sel preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Sua anotacao..."; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Salvar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [[BookStore shared] addHighlightForBook:self.bookKey chapter:self.currentChapter text:sel note:ac.textFields.firstObject.text color:@"#FFF59D"];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)openEPUB {
    NSString *caches = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
    NSString *extractDir = [[caches stringByAppendingPathComponent:@"Books"] stringByAppendingPathComponent:self.bookKey];
    if (![[NSFileManager defaultManager] fileExistsAtPath:[extractDir stringByAppendingPathComponent:@"META-INF/container.xml"]]) {
        [MiniZip unzipFileAtPath:self.bookPath toDestination:extractDir];
    }
    EPUBParser *parser = [[EPUBParser alloc] init];
    if ([parser parseEPUBAtExtractedPath:extractDir]) {
        if (parser.bookTitle.length > 0) self.title = parser.bookTitle;
        self.chapters = parser.chapterPaths;
        self.tocItems = parser.tocItems;
        if (self.currentChapter >= (NSInteger)self.chapters.count) self.currentChapter = 0;
        [self loadCurrentChapter];
    } else {
        [self.webView loadHTMLString:@"<h2 style='font-family:sans-serif;padding:40px'>Erro ao abrir EPUB.</h2>" baseURL:nil];
    }
}

- (void)loadCurrentChapter {
    if (self.currentChapter < 0 || self.currentChapter >= (NSInteger)self.chapters.count) return;
    NSURL *url = [NSURL fileURLWithPath:self.chapters[self.currentChapter]];
    [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)webViewDidFinishLoad:(UIWebView *)webView {
    if (self.isPDF) return;
    [self injectKindlePaginationCSS];
    if (self.goToLastPageOnLoad) {
        self.goToLastPageOnLoad = NO;
        [self goToPage:MAX(0, self.totalPagesInChapter - 1)];
    } else {
        [self goToPage:self.pendingPage];
        self.pendingPage = 0;
    }
}

- (void)injectKindlePaginationCSS {
    NSString *bg = @"#FFFFFF", *fg = @"#1A1A1A", *lnk = @"#0066CC";
    if (self.theme == ReaderThemeSepia) { bg = @"#F4ECD8"; fg = @"#3B2F23"; lnk = @"#7A4E2D"; }
    else if (self.theme == ReaderThemeEInk) { bg = @"#E5E5E0"; fg = @"#111111"; lnk = @"#333333"; }
    else if (self.theme == ReaderThemeDark) { bg = @"#000000"; fg = @"#C8C8C8"; lnk = @"#66AAFF"; }

    NSArray *fonts = @[
        @"Georgia, 'Times New Roman', serif",
        @"Palatino, 'Book Antiqua', serif",
        @"-apple-system, 'Helvetica Neue', sans-serif",
        @"'Courier New', monospace"
    ];
    NSString *fontFamily = fonts[self.fontIndex % fonts.count];

    CGFloat w = self.webView.bounds.size.width;
    CGFloat h = self.webView.bounds.size.height - 36;
    CGFloat colW = w - (self.marginPx * 2);

    NSString *css = [NSString stringWithFormat:
        @"html { height: %fpx !important; width: %fpx !important; overflow: hidden !important; background: %@ !important; } "
        @"body { height: %fpx !important; margin: 0 !important; padding: 18px %ldpx !important; "
        @"-webkit-column-width: %fpx !important; -webkit-column-gap: %ldpx !important; "
        @"background: %@ !important; color: %@ !important; font-family: %@ !important; "
        @"font-size: %ldpx !important; line-height: %.2f !important; text-align: justify !important; } "
        @"p, div, span, li, h1, h2, h3, h4 { color: %@ !important; background-color: transparent !important; } "
        @"a { color: %@ !important; } img { max-width: 100%% !important; max-height: %fpx !important; height: auto !important; }",
        h, w, bg, h - 36, (long)self.marginPx, colW, (long)(self.marginPx * 2),
        bg, fg, fontFamily, (long)self.fontSize, self.lineHeight, fg, lnk, h - 60];

    NSString *js = [NSString stringWithFormat:
        @"(function(){ var s=document.getElementById('pr_style'); if(!s){ s=document.createElement('style'); s.id='pr_style'; document.head.appendChild(s); } s.innerHTML=\"%@\"; })();",
        css];
    [self.webView stringByEvaluatingJavaScriptFromString:js];

    CGFloat sw = [[self.webView stringByEvaluatingJavaScriptFromString:@"document.documentElement.scrollWidth"] floatValue];
    self.totalPagesInChapter = MAX(1, (NSInteger)roundf(sw / w));
}

- (void)goToPage:(NSInteger)page {
    if (page < 0) page = 0;
    if (page >= self.totalPagesInChapter) page = self.totalPagesInChapter - 1;
    self.currentPage = page;
    CGFloat w = self.webView.bounds.size.width;
    NSString *js = [NSString stringWithFormat:@"window.scrollTo(%f, 0);", page * w];
    [self.webView stringByEvaluatingJavaScriptFromString:js];
    [self updateProgressUI];
    [self saveProgress];
}

- (void)nextPage {
    if (self.isPDF) return;
    if (self.currentPage + 1 < self.totalPagesInChapter) {
        [self goToPage:self.currentPage + 1];
    } else if (self.currentChapter + 1 < (NSInteger)self.chapters.count) {
        self.currentChapter++;
        self.pendingPage = 0;
        [self loadCurrentChapter];
    }
}

- (void)prevPage {
    if (self.isPDF) return;
    if (self.currentPage > 0) {
        [self goToPage:self.currentPage - 1];
    } else if (self.currentChapter > 0) {
        self.currentChapter--;
        self.goToLastPageOnLoad = YES;
        [self loadCurrentChapter];
    }
}

- (void)updateProgressUI {
    NSInteger chaps = MAX(1, (NSInteger)self.chapters.count);
    CGFloat chapFrac = (CGFloat)(self.currentPage + 1) / (CGFloat)MAX(1, self.totalPagesInChapter);
    CGFloat pct = (((CGFloat)self.currentChapter + chapFrac) / (CGFloat)chaps) * 100.0f;
    if (pct > 100.0f) pct = 100.0f;

    NSString *status = [NSString stringWithFormat:@"Cap %ld/%ld • Pag %ld/%ld • %.0f%%",
        (long)(self.currentChapter + 1), (long)chaps,
        (long)(self.currentPage + 1), (long)self.totalPagesInChapter, pct];
    self.footerLabel.text = status;
    self.hudProgressLabel.text = status;
    self.scrubber.minimumValue = 0;
    self.scrubber.maximumValue = MAX(1, self.totalPagesInChapter - 1);
    self.scrubber.value = self.currentPage;

    BOOL bookmarked = NO;
    for (NSDictionary *bm in [[BookStore shared] bookmarksForBook:self.bookKey]) {
        if ([bm[@"chapter"] integerValue] == self.currentChapter && [bm[@"page"] integerValue] == self.currentPage) {
            bookmarked = YES; break;
        }
    }
    self.bookmarkBtn.title = bookmarked ? @"★" : @"☆";
}

- (void)saveProgress {
    NSInteger chaps = MAX(1, (NSInteger)self.chapters.count);
    CGFloat chapFrac = (CGFloat)(self.currentPage + 1) / (CGFloat)MAX(1, self.totalPagesInChapter);
    CGFloat pct = (((CGFloat)self.currentChapter + chapFrac) / (CGFloat)chaps) * 100.0f;
    [[BookStore shared] updateProgressForBook:self.bookKey chapter:self.currentChapter page:self.currentPage totalPages:self.totalPagesInChapter percent:pct];
}

- (void)scrubberChanged:(UISlider *)s {
    [self goToPage:(NSInteger)roundf(s.value)];
}

- (void)toggleBookmark {
    [[BookStore shared] toggleBookmarkForBook:self.bookKey chapter:self.currentChapter page:self.currentPage label:self.title];
    [self updateProgressUI];
}

- (void)openDrawer {
    ReaderDrawerVC *vc = [[ReaderDrawerVC alloc] initWithStyle:UITableViewStylePlain];
    vc.tocItems = self.tocItems;
    vc.chapters = self.chapters;
    vc.bookKey = self.bookKey;
    __weak typeof(self) ws = self;
    vc.onSelectChapter = ^(NSInteger chap, NSInteger page) {
        ws.currentChapter = chap;
        ws.pendingPage = page;
        [ws loadCurrentChapter];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFormSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)toggleAaPanel {
    self.aaPanel.hidden = !self.aaPanel.hidden;
}

- (void)brightnessChanged:(UISlider *)s { [UIScreen mainScreen].brightness = s.value; }

- (void)themeSegChanged:(UISegmentedControl *)s {
    self.theme = (ReaderTheme)s.selectedSegmentIndex;
    [[NSUserDefaults standardUserDefaults] setInteger:self.theme forKey:@"pr_theme"];
    [self applyThemeToChrome];
}

- (void)fontSegChanged:(UISegmentedControl *)s {
    self.fontIndex = s.selectedSegmentIndex;
    [[NSUserDefaults standardUserDefaults] setInteger:self.fontIndex forKey:@"pr_fontIndex"];
    [self injectKindlePaginationCSS];
    [self goToPage:self.currentPage];
}

- (void)lineSegChanged:(UISegmentedControl *)s {
    self.lineHeight = (s.selectedSegmentIndex == 0) ? 1.3f : (s.selectedSegmentIndex == 2 ? 1.85f : 1.55f);
    [[NSUserDefaults standardUserDefaults] setFloat:self.lineHeight forKey:@"pr_lineHeight"];
    [self injectKindlePaginationCSS];
    [self goToPage:self.currentPage];
}

- (void)decreaseFont {
    if (self.fontSize > 12) {
        self.fontSize -= 2;
        [[NSUserDefaults standardUserDefaults] setInteger:self.fontSize forKey:@"pr_fontSize"];
        [self injectKindlePaginationCSS];
        [self goToPage:self.currentPage];
    }
}

- (void)increaseFont {
    if (self.fontSize < 32) {
        self.fontSize += 2;
        [[NSUserDefaults standardUserDefaults] setInteger:self.fontSize forKey:@"pr_fontSize"];
        [self injectKindlePaginationCSS];
        [self goToPage:self.currentPage];
    }
}

- (void)applyThemeToChrome {
    UIColor *bg = [UIColor whiteColor], *fg = [UIColor darkGrayColor];
    if (self.theme == ReaderThemeSepia) {
        bg = [UIColor colorWithRed:0.957 green:0.925 blue:0.847 alpha:1.0];
        fg = [UIColor colorWithRed:0.35 green:0.27 blue:0.20 alpha:1.0];
    } else if (self.theme == ReaderThemeEInk) {
        bg = [UIColor colorWithRed:0.898 green:0.898 blue:0.878 alpha:1.0];
        fg = [UIColor colorWithWhite:0.25 alpha:1.0];
    } else if (self.theme == ReaderThemeDark) {
        bg = [UIColor blackColor];
        fg = [UIColor colorWithWhite:0.65 alpha:1.0];
    }
    self.view.backgroundColor = bg;
    self.webView.backgroundColor = bg;
    self.webView.scrollView.backgroundColor = bg;
    self.footerLabel.textColor = fg;

    if (self.isPDF) {
        if (self.theme == ReaderThemeSepia) {
            self.nightOverlay.hidden = NO;
            self.nightOverlay.backgroundColor = [UIColor colorWithRed:0.85 green:0.72 blue:0.45 alpha:0.22];
        } else if (self.theme == ReaderThemeDark) {
            self.nightOverlay.hidden = NO;
            self.nightOverlay.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.45];
        } else {
            self.nightOverlay.hidden = YES;
        }
    } else {
        self.nightOverlay.hidden = YES;
        [self injectKindlePaginationCSS];
    }
}

@end
