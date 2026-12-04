#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>
#import "ServerAPI.h"

static NSString * const kScrapperBase = @"http://" SERVER_HOST ":8010";
static inline UIColor *YTRed(void)   { return ColorFromHex(0x7C3AED); } // Mr. Scrapper Violet
static inline UIColor *ScrapBlue(void){ return ColorFromHex(0x2563EB); } // Mr. Scrapper Blue
static inline UIColor *YTGray(void)  { return ColorFromHex(0x0A0A0F); } // Mr. Scrapper --bg-primary
static inline UIColor *ScrapCard(void){ return ColorFromHex(0x161623); } // Mr. Scrapper --bg-card
static inline UIColor *ScrapNav(void) { return ColorFromHex(0x12121A); } // Mr. Scrapper --bg-secondary

#pragma mark - 16:9 Video Card Cell (2016 YouTube iPad Grid)

@interface ScrapperVideoCell : UICollectionViewCell
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *durBadge;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *metaLbl;
@end

@implementation ScrapperVideoCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _card = [[UIView alloc] initWithFrame:self.contentView.bounds];
        _card.backgroundColor = ScrapCard();
        _card.layer.cornerRadius = 12;
        _card.layer.borderWidth = 1.0;
        _card.layer.borderColor = ColorFromHex(0x2A2A3E).CGColor;
        _card.clipsToBounds = YES;
        [self.contentView addSubview:_card];

        CGFloat thumbH = (frame.size.width) * 9.0 / 16.0;
        _thumbView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, thumbH)];
        _thumbView.backgroundColor = ColorFromHex(0x1F2937);
        _thumbView.contentMode = UIViewContentModeScaleAspectFill;
        _thumbView.clipsToBounds = YES;
        [_card addSubview:_thumbView];

        _durBadge = [[UILabel alloc] initWithFrame:CGRectMake(frame.size.width - 56, thumbH - 26, 48, 20)];
        _durBadge.backgroundColor = [UIColor colorWithWhite:0 alpha:0.8];
        _durBadge.textColor = [UIColor whiteColor];
        _durBadge.font = [UIFont boldSystemFontOfSize:11];
        _durBadge.textAlignment = NSTextAlignmentCenter;
        _durBadge.layer.cornerRadius = 3;
        _durBadge.clipsToBounds = YES;
        [_thumbView addSubview:_durBadge];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, thumbH + 8, frame.size.width - 24, 38)];
        _titleLbl.font = [UIFont boldSystemFontOfSize:15];
        _titleLbl.textColor = ColorFromHex(0xF0F0F5);
        _titleLbl.numberOfLines = 2;
        [_card addSubview:_titleLbl];

        _metaLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, thumbH + 46, frame.size.width - 24, 18)];
        _metaLbl.font = [UIFont systemFontOfSize:12];
        _metaLbl.textColor = ColorFromHex(0xA0A0B5);
        [_card addSubview:_metaLbl];
    }
    return self;
}

@end

#pragma mark - Videos Grid

@interface ScrapperVideosVC : UICollectionViewController
@property (nonatomic, strong) NSArray *videos;
@property (nonatomic, strong) UIRefreshControl *refresh;
@end

@implementation ScrapperVideosVC

- (instancetype)init {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(340, 262);
    layout.sectionInset = UIEdgeInsetsMake(18, 18, 18, 18);
    layout.minimumInteritemSpacing = 16;
    layout.minimumLineSpacing = 18;
    return [super initWithCollectionViewLayout:layout];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Mr. Scrapper";
    self.collectionView.backgroundColor = YTGray();
    self.collectionView.alwaysBounceVertical = YES;
    [self.collectionView registerClass:[ScrapperVideoCell class] forCellWithReuseIdentifier:@"VCardCell"];

    self.refresh = [[UIRefreshControl alloc] init];
    self.refresh.tintColor = YTRed();
    [self.refresh addTarget:self action:@selector(loadVideos) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refresh];

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    [self.collectionView addGestureRecognizer:lp];

    [self loadVideos];
}

- (void)loadVideos {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/videos", kScrapperBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refresh endRefreshing];
        if (!error) {
            NSDictionary *d = SafeDict(json);
            self.videos = d[@"items"] ? SafeArr(d[@"items"]) : SafeArr(json);
            [self.collectionView reloadData];
        }
    }];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    CGPoint pt = [gr locationInView:self.collectionView];
    NSIndexPath *ip = [self.collectionView indexPathForItemAtPoint:pt];
    if (!ip) return;
    NSDictionary *v = SafeDict(self.videos[ip.item]);
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:SafeStr(v[@"title"]) message:@"Remover este vídeo do servidor?" preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Remover" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/videos/%@", kScrapperBase, SafeStr(v[@"id"])] method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadVideos];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section { return self.videos.count; }

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    ScrapperVideoCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"VCardCell" forIndexPath:indexPath];
    NSDictionary *v = SafeDict(self.videos[indexPath.item]);
    NSString *vid = SafeStr(v[@"id"]);
    cell.titleLbl.text = SafeStr(v[@"title"]);
    double dur = [v[@"duration"] doubleValue];
    int sec = (int)round(dur);
    cell.durBadge.text = [NSString stringWithFormat:@"%d:%02d", sec / 60, sec % 60];
    double mb = [v[@"file_size"] doubleValue] / (1024.0 * 1024.0);
    cell.metaLbl.text = [NSString stringWithFormat:@"%@  •  %.1f MB", [SafeStr(v[@"platform"]) uppercaseString], mb];
    cell.thumbView.image = nil;
    cell.tag = indexPath.item;
    [ServerAPI loadImage:[NSString stringWithFormat:@"%@/api/videos/%@/thumb", kScrapperBase, vid] completion:^(UIImage *image) {
        if (image && cell.tag == indexPath.item) cell.thumbView.image = image;
    }];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *v = SafeDict(self.videos[indexPath.item]);
    NSString *streamURL = [NSString stringWithFormat:@"%@/api/videos/%@/stream", kScrapperBase, SafeStr(v[@"id"])];
    MPMoviePlayerViewController *playerVC = [[MPMoviePlayerViewController alloc] initWithContentURL:[NSURL URLWithString:streamURL]];
    [self presentMoviePlayerViewControllerAnimated:playerVC];
}

@end

#pragma mark - Scraper Studio Dashboard

@interface ScrapperControlVC : UIViewController
@property (nonatomic, strong) UILabel *stateBadge;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIProgressView *progressBar;
@property (nonatomic, strong) UITextField *queryField;
@property (nonatomic, strong) UITextField *countField;
@end

@implementation ScrapperControlVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Studio Scraper";
    self.view.backgroundColor = YTGray();
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh target:self action:@selector(loadStatus)];

    CGFloat w = self.view.bounds.size.width;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24, 24, w - 48, 170)];
    card.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    card.backgroundColor = ScrapCard();
    card.layer.cornerRadius = 12;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = ColorFromHex(0x2A2A3E).CGColor;
    [self.view addSubview:card];

    self.stateBadge = [ServerAPI makeBadgeWithText:@"PARADO" bgColor:ColorFromHex(0x1E293B) textColor:ColorFromHex(0xA0A0B5)];
    self.stateBadge.frame = CGRectMake(20, 18, 120, 24);
    [card addSubview:self.stateBadge];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 52, card.bounds.size.width - 40, 72)];
    self.statusLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.statusLabel.numberOfLines = 0;
    self.statusLabel.font = [UIFont systemFontOfSize:15];
    self.statusLabel.textColor = ColorFromHex(0xF0F0F5);
    self.statusLabel.text = @"Carregando status...";
    [card addSubview:self.statusLabel];

    self.progressBar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    self.progressBar.frame = CGRectMake(20, 140, card.bounds.size.width - 40, 6);
    self.progressBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.progressBar.progressTintColor = YTRed();
    [card addSubview:self.progressBar];

    self.queryField = [[UITextField alloc] initWithFrame:CGRectMake(24, 214, w - 48, 46)];
    self.queryField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.queryField.backgroundColor = [UIColor whiteColor];
    self.queryField.borderStyle = UITextBorderStyleRoundedRect;
    self.queryField.placeholder = @"Termo de busca (ex: cyberpunk neon rain)";
    [self.view addSubview:self.queryField];

    self.countField = [[UITextField alloc] initWithFrame:CGRectMake(24, 272, w - 48, 46)];
    self.countField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.countField.backgroundColor = [UIColor whiteColor];
    self.countField.borderStyle = UITextBorderStyleRoundedRect;
    self.countField.placeholder = @"Quantidade (ex: 5)";
    self.countField.keyboardType = UIKeyboardTypeNumberPad;
    [self.view addSubview:self.countField];

    UIButton *startBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    startBtn.frame = CGRectMake(24, 336, (w - 60) / 2.0, 48);
    startBtn.backgroundColor = YTRed();
    startBtn.layer.cornerRadius = 6;
    startBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [startBtn setTitle:@"▶ Iniciar Scraper" forState:UIControlStateNormal];
    [startBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [startBtn addTarget:self action:@selector(startScraper) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:startBtn];

    UIButton *stopBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    stopBtn.frame = CGRectMake(36 + (w - 60) / 2.0, 336, (w - 60) / 2.0, 48);
    stopBtn.backgroundColor = ColorFromHex(0x374151);
    stopBtn.layer.cornerRadius = 6;
    stopBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [stopBtn setTitle:@"■ Parar Scraper" forState:UIControlStateNormal];
    [stopBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [stopBtn addTarget:self action:@selector(stopScraper) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:stopBtn];

    [self loadStatus];
}

- (void)loadStatus {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/scraper/status", kScrapperBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (error) { self.statusLabel.text = error.localizedDescription; return; }
        NSDictionary *s = SafeDict(json);
        BOOL running = [s[@"is_running"] boolValue];
        self.stateBadge.text = running ? @" EM EXECUÇÃO " : @" PARADO ";
        self.stateBadge.backgroundColor = running ? ColorFromHex(0xFEE2E2) : ColorFromHex(0xE5E7EB);
        self.stateBadge.textColor = running ? YTRed() : ColorFromHex(0x374151);
        float pct = [s[@"progress_percent"] floatValue] / 100.0f;
        self.progressBar.progress = MAX(0.0f, MIN(1.0f, pct));
        self.statusLabel.text = [NSString stringWithFormat:@"Busca atual: %@\nBaixados: %@   •   Falhas: %@   •   Progresso: %@%%",
                                 SafeStr(s[@"query"]).length > 0 ? SafeStr(s[@"query"]) : @"Nenhuma",
                                 SafeNumStr(s[@"downloaded_count"]),
                                 SafeNumStr(s[@"failed_count"]),
                                 SafeNumStr(s[@"progress_percent"])];
    }];
}

- (void)startScraper {
    [self.view endEditing:YES];
    NSString *q = self.queryField.text;
    if (q.length == 0) { [ServerAPI showAlertOn:self title:@"Atenção" message:@"Digite um termo de busca."]; return; }
    NSInteger count = [self.countField.text integerValue];
    if (count <= 0) count = 5;
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/scraper/start", kScrapperBase] method:@"POST" body:@{@"query": q, @"target_count": @(count)} completion:^(id json, NSError *error) {
        if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        else [self loadStatus];
    }];
}

- (void)stopScraper {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/scraper/stop", kScrapperBase] method:@"POST" body:@{} completion:^(id json, NSError *error) {
        if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        else [self loadStatus];
    }];
}

@end

#pragma mark - AppDelegate

@interface ScrapperAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation ScrapperAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:[[ScrapperVideosVC alloc] init]];
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Vídeos" image:nil tag:0];
    [ServerAPI styleNavBar:n1 barColor:ScrapNav() tintColor:YTRed() titleColor:[UIColor whiteColor]];

    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:[[ScrapperControlVC alloc] init]];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Scraper" image:nil tag:1];
    [ServerAPI styleNavBar:n2 barColor:ScrapNav() tintColor:YTRed() titleColor:[UIColor whiteColor]];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[n1, n2];
    tabs.tabBar.barTintColor = ScrapNav();
    tabs.tabBar.tintColor = YTRed();

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
