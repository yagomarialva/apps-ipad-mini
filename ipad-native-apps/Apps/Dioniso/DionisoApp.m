#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>
#import <AVFoundation/AVFoundation.h>
#import "ServerAPI.h"

static NSString * const kMediaBase = @"http://" SERVER_HOST ":9101";
static inline UIColor *DionisoRed(void)  { return ColorFromHex(0xE50914); }
static inline UIColor *DionisoDark(void) { return ColorFromHex(0x141414); }
static inline UIColor *DionisoCard(void) { return ColorFromHex(0x1F1F1F); }

static NSString *OfflineDir(void) {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dir = [docs stringByAppendingPathComponent:@"OfflineMedia"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

static NSString *CategoryLabel(NSString *cat) {
    if ([cat isEqualToString:@"movies"]) return @"FILME";
    if ([cat isEqualToString:@"tvshows"]) return @"SÉRIE";
    if ([cat isEqualToString:@"animes"]) return @"ANIME";
    if ([cat isEqualToString:@"torrents"]) return @"TORRENT";
    return @"MÍDIA";
}

#pragma mark - Loading Overlay Helper

static UIView *ShowLoadingOverlay(UIView *parent, NSString *text) {
    UIView *overlay = [[UIView alloc] initWithFrame:parent.bounds];
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.backgroundColor = [UIColor colorWithWhite:0 alpha:0.65];

    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 220, 108)];
    box.center = CGPointMake(overlay.bounds.size.width / 2.0, overlay.bounds.size.height / 2.0);
    box.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    box.backgroundColor = DionisoCard();
    box.layer.cornerRadius = 10;
    [overlay addSubview:box];

    UIActivityIndicatorView *sp = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
    sp.center = CGPointMake(110, 38);
    [sp startAnimating];
    [box addSubview:sp];

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 70, 196, 24)];
    lbl.text = text ?: @"Carregando...";
    lbl.font = [UIFont boldSystemFontOfSize:13];
    lbl.textColor = [UIColor whiteColor];
    lbl.textAlignment = NSTextAlignmentCenter;
    [box addSubview:lbl];

    [parent addSubview:overlay];
    return overlay;
}

#pragma mark - Download Manager

@interface MediaDownloadManager : NSObject <NSURLSessionDownloadDelegate>
@property (nonatomic, strong) NSURLSession *dlSession;
@property (nonatomic, copy) NSString *activeTitle;
@property (nonatomic, assign) float progress;
@property (nonatomic, strong) NSMutableDictionary *targetNames;
+ (instancetype)shared;
- (void)downloadEpisode:(NSDictionary *)ep;
@end

@implementation MediaDownloadManager

+ (instancetype)shared {
    static MediaDownloadManager *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[MediaDownloadManager alloc] init];
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        inst.dlSession = [NSURLSession sessionWithConfiguration:cfg delegate:inst delegateQueue:[NSOperationQueue mainQueue]];
        inst.targetNames = [NSMutableDictionary dictionary];
    });
    return inst;
}

- (void)downloadEpisode:(NSDictionary *)ep {
    NSString *mid = SafeStr(ep[@"id"]);
    NSString *title = SafeStr(ep[@"title"]);
    if (mid.length == 0) return;

    NSString *safeName = [[title componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"/\\:?%*|\"<>"]] componentsJoinedByString:@"_"];
    if (safeName.length == 0) safeName = mid;
    NSString *fileName = [NSString stringWithFormat:@"%@.mp4", safeName];

    NSString *urlStr = [NSString stringWithFormat:@"%@/api/download/%@", kMediaBase, mid];
    NSURLSessionDownloadTask *task = [self.dlSession downloadTaskWithURL:[NSURL URLWithString:urlStr]];
    self.targetNames[@(task.taskIdentifier)] = fileName;
    self.activeTitle = title;
    self.progress = 0.0f;
    [task resume];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"MediaDownloadProgress" object:nil];
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask didWriteData:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    self.progress = (totalBytesExpectedToWrite > 0) ? ((float)totalBytesWritten / (float)totalBytesExpectedToWrite) : -1.0f;
    [[NSNotificationCenter defaultCenter] postNotificationName:@"MediaDownloadProgress" object:nil];
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask didFinishDownloadingToURL:(NSURL *)location {
    NSString *fileName = self.targetNames[@(downloadTask.taskIdentifier)] ?: @"video.mp4";
    [self.targetNames removeObjectForKey:@(downloadTask.taskIdentifier)];
    NSString *dest = [OfflineDir() stringByAppendingPathComponent:fileName];
    [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
    [[NSFileManager defaultManager] moveItemAtURL:location toURL:[NSURL fileURLWithPath:dest] error:nil];
    self.activeTitle = nil;
    self.progress = 0.0f;
    [[NSNotificationCenter defaultCenter] postNotificationName:@"MediaDownloadDone" object:fileName];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (error) {
        [self.targetNames removeObjectForKey:@(task.taskIdentifier)];
        self.activeTitle = nil;
        [[NSNotificationCenter defaultCenter] postNotificationName:@"MediaDownloadError" object:error.localizedDescription];
    }
}

@end

#pragma mark - Title Detail & Episodes

@interface DionisoTitleDetailVC : UITableViewController
@property (nonatomic, strong) NSDictionary *titleObj;
@property (nonatomic, strong) NSArray *seasons;
@property (nonatomic, strong) UIView *loadingOverlay;
@end

@implementation DionisoTitleDetailVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = SafeStr(self.titleObj[@"title"]);
    self.seasons = SafeArr(self.titleObj[@"seasons"]);
    self.tableView.backgroundColor = DionisoDark();
    self.tableView.separatorColor = ColorFromHex(0x2A2A2A);
    self.tableView.rowHeight = 72;

    CGFloat w = self.view.bounds.size.width;
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 176)];
    hdr.backgroundColor = DionisoCard();

    UIView *accentLine = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 4)];
    accentLine.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    accentLine.backgroundColor = DionisoRed();
    [hdr addSubview:accentLine];

    UILabel *catBadge = [ServerAPI makeBadgeWithText:CategoryLabel(SafeStr(self.titleObj[@"category"])) bgColor:DionisoRed() textColor:[UIColor whiteColor]];
    catBadge.frame = CGRectMake(20, 18, 72, 22);
    [hdr addSubview:catBadge];

    UILabel *tLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 46, w - 40, 52)];
    tLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    tLbl.font = [UIFont boldSystemFontOfSize:22];
    tLbl.textColor = [UIColor whiteColor];
    tLbl.numberOfLines = 2;
    tLbl.text = SafeStr(self.titleObj[@"title"]);
    [hdr addSubview:tLbl];

    NSInteger epCount = [self.titleObj[@"episode_count"] integerValue];
    double totMB = [self.titleObj[@"total_size_mb"] doubleValue];
    NSString *sizeStr = totMB >= 1024 ? [NSString stringWithFormat:@"%.1f GB", totMB / 1024.0] : [NSString stringWithFormat:@"%.0f MB", totMB];
    UILabel *metaLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 98, w - 40, 20)];
    metaLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    metaLbl.font = [UIFont systemFontOfSize:13];
    metaLbl.textColor = ColorFromHex(0xB3B3B3);
    metaLbl.text = [NSString stringWithFormat:@"%ld %@  •  %@", (long)epCount, (epCount == 1 ? @"vídeo" : @"episódios"), sizeStr];
    [hdr addSubview:metaLbl];

    UIButton *playBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    playBtn.frame = CGRectMake(20, 126, 210, 38);
    playBtn.backgroundColor = DionisoRed();
    playBtn.layer.cornerRadius = 4;
    playBtn.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [playBtn setTitle:(epCount == 1 ? @"▶  ASSISTIR AGORA" : @"▶  REPRODUZIR 1º EP.") forState:UIControlStateNormal];
    [playBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [playBtn addTarget:self action:@selector(playFirst) forControlEvents:UIControlEventTouchUpInside];
    [hdr addSubview:playBtn];

    self.tableView.tableHeaderView = hdr;
}

- (void)playFirst {
    if (self.seasons.count > 0) {
        NSArray *eps = SafeArr(SafeDict(self.seasons[0])[@"episodes"]);
        if (eps.count > 0) [self streamEpisode:SafeDict(eps[0])];
    }
}

- (void)streamEpisode:(NSDictionary *)ep {
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];

    [self.loadingOverlay removeFromSuperview];
    self.loadingOverlay = ShowLoadingOverlay(self.view, @"Preparando vídeo e áudio...");

    NSString *streamURL = [NSString stringWithFormat:@"%@/api/stream/%@", kMediaBase, SafeStr(ep[@"id"])];
    MPMoviePlayerViewController *playerVC = [[MPMoviePlayerViewController alloc] initWithContentURL:[NSURL URLWithString:streamURL]];
    playerVC.moviePlayer.shouldAutoplay = YES;
    [playerVC.moviePlayer prepareToPlay];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self.loadingOverlay removeFromSuperview];
        self.loadingOverlay = nil;
        [self presentMoviePlayerViewControllerAnimated:playerVC];
    });
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return self.seasons.count; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return SafeStr(SafeDict(self.seasons[section])[@"name"]);
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    UITableViewHeaderFooterView *hdr = (UITableViewHeaderFooterView *)view;
    hdr.contentView.backgroundColor = ColorFromHex(0x1A1A1A);
    hdr.textLabel.textColor = ColorFromHex(0xE5E5E5);
    hdr.textLabel.font = [UIFont boldSystemFontOfSize:14];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return SafeArr(SafeDict(self.seasons[section])[@"episodes"]).count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"EpCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"EpCell"];
        cell.backgroundColor = DionisoDark();
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:15];
        cell.detailTextLabel.textColor = ColorFromHex(0x9CA3AF);
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = DionisoCard();
        cell.selectedBackgroundView = sel;
    }
    NSArray *eps = SafeArr(SafeDict(self.seasons[indexPath.section])[@"episodes"]);
    NSDictionary *ep = SafeDict(eps[indexPath.row]);
    cell.textLabel.text = SafeStr(ep[@"title"]);
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@  •  %@ MB", SafeStr(ep[@"ext"]), SafeNumStr(ep[@"size_mb"])];
    cell.accessoryView = [ServerAPI makeBadgeWithText:@"▶ / ⬇" bgColor:DionisoCard() textColor:DionisoRed()];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *eps = SafeArr(SafeDict(self.seasons[indexPath.section])[@"episodes"]);
    NSDictionary *ep = SafeDict(eps[indexPath.row]);

    UIAlertController *ac = [UIAlertController alertControllerWithTitle:SafeStr(ep[@"title"]) message:[NSString stringWithFormat:@"%@ • %@ MB", SafeStr(ep[@"ext"]), SafeNumStr(ep[@"size_mb"])] preferredStyle:UIAlertControllerStyleActionSheet];
    [ac addAction:[UIAlertAction actionWithTitle:@"▶ Assistir Agora (Streaming)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self streamEpisode:ep];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"⬇ Baixar para o iPad (Offline)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [[MediaDownloadManager shared] downloadEpisode:ep];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    ac.popoverPresentationController.sourceView = self.tableView;
    ac.popoverPresentationController.sourceRect = [tableView rectForRowAtIndexPath:indexPath];
    [self presentViewController:ac animated:YES completion:nil];
}

@end

#pragma mark - Poster Card Cell

@interface DionisoTitleCell : UICollectionViewCell
@property (nonatomic, strong) UIView *posterBox;
@property (nonatomic, strong) UIView *topStripe;
@property (nonatomic, strong) UILabel *catBadge;
@property (nonatomic, strong) UILabel *posterTitleLbl;
@property (nonatomic, strong) UILabel *epBadge;
@property (nonatomic, strong) UILabel *bottomTitleLbl;
@end

@implementation DionisoTitleCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        CGFloat pw = frame.size.width;
        CGFloat ph = frame.size.height - 42;

        _posterBox = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pw, ph)];
        _posterBox.backgroundColor = DionisoCard();
        _posterBox.layer.cornerRadius = 6;
        _posterBox.layer.borderWidth = 1;
        _posterBox.layer.borderColor = ColorFromHex(0x2E2E2E).CGColor;
        _posterBox.clipsToBounds = YES;
        [self.contentView addSubview:_posterBox];

        _topStripe = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pw, 4)];
        _topStripe.backgroundColor = DionisoRed();
        [_posterBox addSubview:_topStripe];

        _catBadge = [[UILabel alloc] initWithFrame:CGRectMake(10, 12, 62, 18)];
        _catBadge.backgroundColor = DionisoRed();
        _catBadge.textColor = [UIColor whiteColor];
        _catBadge.font = [UIFont boldSystemFontOfSize:10];
        _catBadge.textAlignment = NSTextAlignmentCenter;
        _catBadge.layer.cornerRadius = 3;
        _catBadge.clipsToBounds = YES;
        [_posterBox addSubview:_catBadge];

        _posterTitleLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 40, pw - 24, ph - 78)];
        _posterTitleLbl.font = [UIFont boldSystemFontOfSize:17];
        _posterTitleLbl.textColor = [UIColor whiteColor];
        _posterTitleLbl.numberOfLines = 5;
        [_posterBox addSubview:_posterTitleLbl];

        _epBadge = [[UILabel alloc] initWithFrame:CGRectMake(10, ph - 28, pw - 20, 18)];
        _epBadge.font = [UIFont boldSystemFontOfSize:11];
        _epBadge.textColor = ColorFromHex(0xB3B3B3);
        [_posterBox addSubview:_epBadge];

        _bottomTitleLbl = [[UILabel alloc] initWithFrame:CGRectMake(2, ph + 6, pw - 4, 34)];
        _bottomTitleLbl.font = [UIFont boldSystemFontOfSize:13];
        _bottomTitleLbl.textColor = ColorFromHex(0xE5E5E5);
        _bottomTitleLbl.numberOfLines = 2;
        [self.contentView addSubview:_bottomTitleLbl];
    }
    return self;
}

@end

#pragma mark - Catalog Home

@interface DionisoCatalogVC : UICollectionViewController <UISearchBarDelegate>
@property (nonatomic, strong) UISegmentedControl *seg;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray *titles;
@property (nonatomic, strong) UIRefreshControl *refresh;
@property (nonatomic, strong) UIView *loadingOverlay;
@end

@implementation DionisoCatalogVC

- (instancetype)init {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(168, 268);
    layout.sectionInset = UIEdgeInsetsMake(104, 16, 16, 16);
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 18;
    return [super initWithCollectionViewLayout:layout];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"DIONISO";
    self.collectionView.backgroundColor = DionisoDark();
    self.collectionView.alwaysBounceVertical = YES;
    [self.collectionView registerClass:[DionisoTitleCell class] forCellWithReuseIdentifier:@"DTitleCell"];

    CGFloat w = self.view.bounds.size.width;
    UIView *topBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 94)];
    topBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    topBar.backgroundColor = DionisoDark();

    self.seg = [[UISegmentedControl alloc] initWithItems:@[@"Todos", @"Filmes", @"Séries", @"Animes", @"Torrents"]];
    self.seg.selectedSegmentIndex = 0;
    self.seg.tintColor = DionisoRed();
    self.seg.frame = CGRectMake(16, 8, w - 32, 32);
    self.seg.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.seg addTarget:self action:@selector(loadCatalog) forControlEvents:UIControlEventValueChanged];
    [topBar addSubview:self.seg];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(8, 46, w - 16, 44)];
    self.searchBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.searchBar.barStyle = UIBarStyleBlack;
    self.searchBar.placeholder = @"Buscar títulos (ex: Severance, Chihiro)...";
    self.searchBar.delegate = self;
    [topBar addSubview:self.searchBar];

    [self.collectionView addSubview:topBar];

    self.refresh = [[UIRefreshControl alloc] init];
    self.refresh.tintColor = DionisoRed();
    [self.refresh addTarget:self action:@selector(loadCatalog) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refresh];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onProgress) name:@"MediaDownloadProgress" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onDone:) name:@"MediaDownloadDone" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onError:) name:@"MediaDownloadError" object:nil];

    [self loadCatalog];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)onProgress {
    MediaDownloadManager *dm = [MediaDownloadManager shared];
    if (dm.activeTitle) {
        self.navigationItem.prompt = (dm.progress >= 0)
            ? [NSString stringWithFormat:@"Baixando %@ (%.0f%%)", dm.activeTitle, dm.progress * 100]
            : [NSString stringWithFormat:@"Convertendo e baixando %@...", dm.activeTitle];
    }
}

- (void)onDone:(NSNotification *)n {
    self.navigationItem.prompt = nil;
    [ServerAPI showAlertOn:self title:@"Download Concluído" message:[NSString stringWithFormat:@"Salvo em Meus Downloads:\n%@", n.object]];
}

- (void)onError:(NSNotification *)n {
    self.navigationItem.prompt = nil;
    [ServerAPI showAlertOn:self title:@"Erro no Download" message:n.object];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    [self loadCatalog];
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    if (searchText.length == 0) [self loadCatalog];
}

- (void)loadCatalog {
    if (!self.refresh.isRefreshing && !self.loadingOverlay) {
        self.loadingOverlay = ShowLoadingOverlay(self.view, @"Carregando catálogo e episódios...");
    }
    NSArray *cats = @[@"all", @"movies", @"tvshows", @"animes", @"torrents"];
    NSString *cat = cats[MAX(0, MIN(4, self.seg.selectedSegmentIndex))];
    NSString *q = [self.searchBar.text ?: @"" stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    NSString *url = [NSString stringWithFormat:@"%@/api/catalog?category=%@&q=%@", kMediaBase, cat, q];
    [ServerAPI requestJSON:url method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refresh endRefreshing];
        [self.loadingOverlay removeFromSuperview];
        self.loadingOverlay = nil;
        if (error) { [ServerAPI showAlertOn:self title:@"Dioniso" message:error.localizedDescription]; return; }
        self.titles = SafeArr(SafeDict(json)[@"titles"]);
        [self.collectionView reloadData];
    }];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section { return self.titles.count; }

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    DionisoTitleCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"DTitleCell" forIndexPath:indexPath];
    NSDictionary *t = SafeDict(self.titles[indexPath.item]);
    uint32_t bgColors[] = {0x1F1F1F, 0x261B1C, 0x1A202C, 0x1F2421, 0x241E2B};
    cell.posterBox.backgroundColor = ColorFromHex(bgColors[indexPath.item % 5]);
    cell.catBadge.text = CategoryLabel(SafeStr(t[@"category"]));
    cell.posterTitleLbl.text = SafeStr(t[@"title"]);
    cell.bottomTitleLbl.text = SafeStr(t[@"title"]);
    NSInteger epCount = [t[@"episode_count"] integerValue];
    double totMB = [t[@"total_size_mb"] doubleValue];
    NSString *sz = totMB >= 1024 ? [NSString stringWithFormat:@"%.1f GB", totMB / 1024.0] : [NSString stringWithFormat:@"%.0f MB", totMB];
    cell.epBadge.text = (epCount == 1) ? sz : [NSString stringWithFormat:@"%ld eps • %@", (long)epCount, sz];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    DionisoTitleDetailVC *vc = [[DionisoTitleDetailVC alloc] initWithStyle:UITableViewStylePlain];
    vc.titleObj = SafeDict(self.titles[indexPath.item]);
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - Offline Downloads

@interface DionisoOfflineVC : UITableViewController
@property (nonatomic, strong) NSMutableArray *files;
@end

@implementation DionisoOfflineVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Meus Downloads";
    self.tableView.backgroundColor = DionisoDark();
    self.tableView.separatorColor = ColorFromHex(0x2A2A2A);
    self.tableView.rowHeight = 68;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(loadFiles) name:@"MediaDownloadDone" object:nil];
    [self loadFiles];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadFiles];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)loadFiles {
    NSArray *raw = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:OfflineDir() error:nil];
    self.files = [[raw filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"SELF ENDSWITH[c] '.mp4'"]] mutableCopy];
    [self.tableView reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.files.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"OffCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"OffCell"];
        cell.backgroundColor = DionisoDark();
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:15];
        cell.detailTextLabel.textColor = ColorFromHex(0x9CA3AF);
    }
    NSString *fn = self.files[indexPath.row];
    NSString *full = [OfflineDir() stringByAppendingPathComponent:fn];
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:full error:nil];
    double mb = [attrs[NSFileSize] doubleValue] / (1024.0 * 1024.0);
    cell.textLabel.text = [fn stringByDeletingPathExtension];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"Salvo no iPad • %.1f MB", mb];
    cell.accessoryView = [ServerAPI makeBadgeWithText:@"▶ OFFLINE" bgColor:DionisoRed() textColor:[UIColor whiteColor]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    NSString *full = [OfflineDir() stringByAppendingPathComponent:self.files[indexPath.row]];
    MPMoviePlayerViewController *playerVC = [[MPMoviePlayerViewController alloc] initWithContentURL:[NSURL fileURLWithPath:full]];
    [self presentMoviePlayerViewControllerAnimated:playerVC];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        NSString *full = [OfflineDir() stringByAppendingPathComponent:self.files[indexPath.row]];
        [[NSFileManager defaultManager] removeItemAtPath:full error:nil];
        [self loadFiles];
    }
}

@end

#pragma mark - AppDelegate

@interface DionisoAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation DionisoAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];

    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:[[DionisoCatalogVC alloc] init]];
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Início" image:nil tag:0];
    [ServerAPI styleNavBar:n1 barColor:DionisoDark() tintColor:DionisoRed() titleColor:DionisoRed()];

    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:[[DionisoOfflineVC alloc] initWithStyle:UITableViewStylePlain]];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Meus Downloads" image:nil tag:1];
    [ServerAPI styleNavBar:n2 barColor:DionisoDark() tintColor:DionisoRed() titleColor:[UIColor whiteColor]];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[n1, n2];
    tabs.tabBar.barTintColor = DionisoCard();
    tabs.tabBar.tintColor = DionisoRed();

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
