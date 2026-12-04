#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import "ServerAPI.h"

static NSString * const kCineBase = @"http://" SERVER_HOST ":3011";
static inline UIColor *NetflixRed(void)   { return ColorFromHex(0xE50914); } // CineVault --accent-primary
static inline UIColor *CinemaDark(void)   { return ColorFromHex(0x0A0A0F); } // CineVault --bg-primary
static inline UIColor *CinemaCard(void)   { return ColorFromHex(0x1A1A2E); } // CineVault --bg-card
static inline UIColor *IMDbGold(void)     { return ColorFromHex(0xF5C518); } // CineVault --accent-gold

#pragma mark - Poster Grid Cell

@interface CinePosterCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *posterView;
@property (nonatomic, strong) UILabel *ratingBadge;
@property (nonatomic, strong) UILabel *yearBadge;
@property (nonatomic, strong) UILabel *titleLbl;
@end

@implementation CinePosterCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _posterView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, frame.size.height - 40)];
        _posterView.backgroundColor = CinemaCard();
        _posterView.contentMode = UIViewContentModeScaleAspectFill;
        _posterView.clipsToBounds = YES;
        _posterView.layer.cornerRadius = 6;
        [self.contentView addSubview:_posterView];

        _ratingBadge = [[UILabel alloc] initWithFrame:CGRectMake(frame.size.width - 50, 8, 42, 20)];
        _ratingBadge.backgroundColor = IMDbGold();
        _ratingBadge.textColor = [UIColor blackColor];
        _ratingBadge.font = [UIFont boldSystemFontOfSize:11];
        _ratingBadge.textAlignment = NSTextAlignmentCenter;
        _ratingBadge.layer.cornerRadius = 4;
        _ratingBadge.clipsToBounds = YES;
        [_posterView addSubview:_ratingBadge];

        _yearBadge = [[UILabel alloc] initWithFrame:CGRectMake(8, 8, 42, 20)];
        _yearBadge.backgroundColor = [UIColor colorWithWhite:0 alpha:0.75];
        _yearBadge.textColor = [UIColor whiteColor];
        _yearBadge.font = [UIFont boldSystemFontOfSize:11];
        _yearBadge.textAlignment = NSTextAlignmentCenter;
        _yearBadge.layer.cornerRadius = 4;
        _yearBadge.clipsToBounds = YES;
        [_posterView addSubview:_yearBadge];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(2, frame.size.height - 36, frame.size.width - 4, 36)];
        _titleLbl.font = [UIFont boldSystemFontOfSize:13];
        _titleLbl.textColor = [UIColor whiteColor];
        _titleLbl.numberOfLines = 2;
        [self.contentView addSubview:_titleLbl];
    }
    return self;
}

@end

#pragma mark - Movie/Series Detail (2016 Netflix / Popcorn Time Style)

@interface CineDetailVC : UIViewController
@property (nonatomic, strong) NSDictionary *item;
@property (nonatomic, assign) BOOL isSeries;
@end

@implementation CineDetailVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = CinemaDark();
    self.title = SafeStr(self.item[@"title"] ?: self.item[@"name"]);

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    CGFloat w = self.view.bounds.size.width;
    UIImageView *backdrop = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, w, 240)];
    backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    backdrop.contentMode = UIViewContentModeScaleAspectFill;
    backdrop.clipsToBounds = YES;
    backdrop.backgroundColor = CinemaCard();
    [scroll addSubview:backdrop];

    UIView *scrim = [[UIView alloc] initWithFrame:backdrop.bounds];
    scrim.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    scrim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    [backdrop addSubview:scrim];

    [ServerAPI loadImage:SafeStr(self.item[@"backdrop"] ?: self.item[@"poster"]) completion:^(UIImage *image) {
        if (image) backdrop.image = image;
    }];

    UIImageView *poster = [[UIImageView alloc] initWithFrame:CGRectMake(24, 140, 150, 225)];
    poster.contentMode = UIViewContentModeScaleAspectFill;
    poster.clipsToBounds = YES;
    poster.backgroundColor = CinemaCard();
    poster.layer.cornerRadius = 6;
    poster.layer.borderWidth = 2;
    poster.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.15].CGColor;
    [scroll addSubview:poster];
    [ServerAPI loadImage:SafeStr(self.item[@"poster"] ?: self.item[@"image"]) completion:^(UIImage *image) {
        if (image) poster.image = image;
    }];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(192, 165, w - 216, 62)];
    titleLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    titleLbl.font = [UIFont boldSystemFontOfSize:24];
    titleLbl.textColor = [UIColor whiteColor];
    titleLbl.numberOfLines = 2;
    titleLbl.text = self.title;
    [scroll addSubview:titleLbl];

    UILabel *ratingBadge = [ServerAPI makeBadgeWithText:[NSString stringWithFormat:@"★ %@", SafeNumStr(self.item[@"rating"])] bgColor:IMDbGold() textColor:[UIColor blackColor]];
    ratingBadge.frame = CGRectMake(192, 250, 68, 24);
    [scroll addSubview:ratingBadge];

    UILabel *metaLbl = [[UILabel alloc] initWithFrame:CGRectMake(270, 250, w - 290, 24)];
    metaLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    metaLbl.font = [UIFont systemFontOfSize:14];
    metaLbl.textColor = ColorFromHex(0xB3B3B3);
    metaLbl.text = [NSString stringWithFormat:@"%@  •  %@ min", SafeNumStr(self.item[@"year"]), SafeNumStr(self.item[@"runtime"])];
    [scroll addSubview:metaLbl];

    NSArray *genres = SafeArr(self.item[@"genres"]);
    UILabel *genreLbl = [[UILabel alloc] initWithFrame:CGRectMake(192, 282, w - 216, 22)];
    genreLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    genreLbl.font = [UIFont boldSystemFontOfSize:13];
    genreLbl.textColor = NetflixRed();
    genreLbl.text = [genres componentsJoinedByString:@" • "];
    [scroll addSubview:genreLbl];

    UILabel *sumLbl = [[UILabel alloc] initWithFrame:CGRectMake(192, 312, w - 216, 110)];
    sumLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    sumLbl.font = [UIFont systemFontOfSize:15];
    sumLbl.textColor = ColorFromHex(0xE5E5E5);
    sumLbl.numberOfLines = 0;
    sumLbl.text = SafeStr(self.item[@"summary"] ?: self.item[@"overview"] ?: self.item[@"description"]);
    [scroll addSubview:sumLbl];

    CGFloat y = 440;
    NSArray *torrents = SafeArr(self.item[@"torrents"]);
    if (torrents.count > 0) {
        UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(24, y, w - 48, 28)];
        hdr.font = [UIFont boldSystemFontOfSize:18];
        hdr.textColor = [UIColor whiteColor];
        hdr.text = @"Qualidades Disponíveis";
        [scroll addSubview:hdr];
        y += 36;

        for (NSInteger i = 0; i < torrents.count; i++) {
            NSDictionary *t = SafeDict(torrents[i]);
            UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
            btn.frame = CGRectMake(24, y, w - 48, 48);
            btn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
            btn.backgroundColor = CinemaCard();
            btn.layer.cornerRadius = 6;
            btn.layer.borderWidth = 1;
            btn.layer.borderColor = ColorFromHex(0x333333).CGColor;
            btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
            btn.contentEdgeInsets = UIEdgeInsetsMake(0, 16, 0, 16);
            NSString *label = [NSString stringWithFormat:@"⬇  %@ (%@)  •  %@  •  Seeds: %@",
                               SafeStr(t[@"quality"]), SafeStr(t[@"type"]), SafeStr(t[@"size"]), SafeNumStr(t[@"seeds"])];
            [btn setTitle:label forState:UIControlStateNormal];
            [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
            btn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
            btn.tag = i;
            [btn addTarget:self action:@selector(copyTorrent:) forControlEvents:UIControlEventTouchUpInside];
            [scroll addSubview:btn];
            y += 56;
        }
    }

    NSString *imdb = SafeStr(self.item[@"imdb_id"]);
    if (imdb.length > 0 && !self.isSeries) {
        UIButton *subBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        subBtn.frame = CGRectMake(24, y + 8, w - 48, 48);
        subBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        subBtn.backgroundColor = NetflixRed();
        subBtn.layer.cornerRadius = 6;
        subBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
        [subBtn setTitle:@"Buscar Legendas (IMDb)" forState:UIControlStateNormal];
        [subBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [subBtn addTarget:self action:@selector(loadSubtitles) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:subBtn];
        y += 68;
    }
    scroll.contentSize = CGSizeMake(w, y + 24);
}

- (void)copyTorrent:(UIButton *)sender {
    NSArray *torrents = SafeArr(self.item[@"torrents"]);
    if (sender.tag < torrents.count) {
        NSDictionary *t = SafeDict(torrents[sender.tag]);
        NSString *magnet = SafeStr(t[@"magnet"] ?: t[@"url"]);
        if (magnet.length > 0) {
            [UIPasteboard generalPasteboard].string = magnet;
            [ServerAPI showAlertOn:self title:@"Magnet Copiado" message:@"Link magnet copiado para a área de transferência."];
        }
    }
}

- (void)loadSubtitles {
    NSString *imdb = SafeStr(self.item[@"imdb_id"]);
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/subtitles/movie/%@", kCineBase, imdb] method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (error) [ServerAPI showAlertOn:self title:@"Legendas" message:error.localizedDescription];
        else {
            NSArray *subs = [json isKindOfClass:[NSDictionary class]] ? SafeArr(json[@"results"] ?: json[@"subtitles"]) : SafeArr(json);
            [ServerAPI showAlertOn:self title:@"Legendas" message:[NSString stringWithFormat:@"%lu legendas encontradas.", (unsigned long)subs.count]];
        }
    }];
}

@end

#pragma mark - Movies Grid

@interface CineMoviesVC : UICollectionViewController
@property (nonatomic, strong) UISegmentedControl *seg;
@property (nonatomic, strong) NSArray *movies;
@property (nonatomic, strong) UIRefreshControl *refresh;
@end

@implementation CineMoviesVC

- (instancetype)init {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(168, 272);
    layout.sectionInset = UIEdgeInsetsMake(62, 16, 16, 16);
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 18;
    return [super initWithCollectionViewLayout:layout];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"CineVault";
    self.collectionView.backgroundColor = CinemaDark();
    self.collectionView.alwaysBounceVertical = YES;
    [self.collectionView registerClass:[CinePosterCell class] forCellWithReuseIdentifier:@"PosterCell"];

    self.seg = [[UISegmentedControl alloc] initWithItems:@[@"Em Alta", @"Populares", @"Top", @"Recentes"]];
    self.seg.selectedSegmentIndex = 0;
    self.seg.tintColor = NetflixRed();
    self.seg.frame = CGRectMake(16, 12, self.view.bounds.size.width - 32, 32);
    self.seg.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.seg addTarget:self action:@selector(loadMovies) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.seg];

    self.refresh = [[UIRefreshControl alloc] init];
    self.refresh.tintColor = NetflixRed();
    [self.refresh addTarget:self action:@selector(loadMovies) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refresh];
    [self loadMovies];
}

- (void)loadMovies {
    NSArray *paths = @[@"trending", @"popular", @"top-rated", @"latest"];
    NSString *path = paths[MAX(0, MIN(3, self.seg.selectedSegmentIndex))];
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/movies/%@", kCineBase, path] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refresh endRefreshing];
        if (!error) {
            NSDictionary *d = SafeDict(json);
            self.movies = d[@"results"] ? SafeArr(d[@"results"]) : SafeArr(json);
            [self.collectionView reloadData];
        }
    }];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section { return self.movies.count; }

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    CinePosterCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"PosterCell" forIndexPath:indexPath];
    NSDictionary *m = SafeDict(self.movies[indexPath.item]);
    cell.titleLbl.text = SafeStr(m[@"title"]);
    cell.ratingBadge.text = [NSString stringWithFormat:@"★ %@", SafeNumStr(m[@"rating"])];
    cell.yearBadge.text = SafeNumStr(m[@"year"]);
    cell.posterView.image = nil;
    cell.tag = indexPath.item;
    [ServerAPI loadImage:SafeStr(m[@"poster"]) completion:^(UIImage *image) {
        if (image && cell.tag == indexPath.item) cell.posterView.image = image;
    }];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    CineDetailVC *vc = [[CineDetailVC alloc] init];
    vc.item = SafeDict(self.movies[indexPath.item]);
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - Series Grid

@interface CineSeriesVC : UICollectionViewController
@property (nonatomic, strong) NSArray *series;
@property (nonatomic, strong) UIRefreshControl *refresh;
@end

@implementation CineSeriesVC

- (instancetype)init {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(168, 272);
    layout.sectionInset = UIEdgeInsetsMake(16, 16, 16, 16);
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 18;
    return [super initWithCollectionViewLayout:layout];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Séries";
    self.collectionView.backgroundColor = CinemaDark();
    self.collectionView.alwaysBounceVertical = YES;
    [self.collectionView registerClass:[CinePosterCell class] forCellWithReuseIdentifier:@"SeriesPoster"];
    self.refresh = [[UIRefreshControl alloc] init];
    self.refresh.tintColor = NetflixRed();
    [self.refresh addTarget:self action:@selector(loadSeries) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refresh];
    [self loadSeries];
}

- (void)loadSeries {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/series/popular", kCineBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refresh endRefreshing];
        if (!error) {
            NSDictionary *d = SafeDict(json);
            self.series = d[@"results"] ? SafeArr(d[@"results"]) : SafeArr(json);
            [self.collectionView reloadData];
        }
    }];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section { return self.series.count; }

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    CinePosterCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"SeriesPoster" forIndexPath:indexPath];
    NSDictionary *s = SafeDict(self.series[indexPath.item]);
    cell.titleLbl.text = SafeStr(s[@"title"] ?: s[@"name"]);
    cell.ratingBadge.text = [NSString stringWithFormat:@"★ %@", SafeNumStr(s[@"rating"])];
    cell.yearBadge.text = SafeNumStr(s[@"year"]);
    cell.posterView.image = nil;
    cell.tag = indexPath.item;
    [ServerAPI loadImage:SafeStr(s[@"poster"] ?: s[@"image"]) completion:^(UIImage *image) {
        if (image && cell.tag == indexPath.item) cell.posterView.image = image;
    }];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    CineDetailVC *vc = [[CineDetailVC alloc] init];
    vc.item = SafeDict(self.series[indexPath.item]);
    vc.isSeries = YES;
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - Search

@interface CineSearchVC : UITableViewController <UISearchBarDelegate>
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray *results;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation CineSearchVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Buscar";
    self.tableView.backgroundColor = CinemaDark();
    self.tableView.separatorColor = ColorFromHex(0x282828);
    self.tableView.rowHeight = 76;
    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 44)];
    self.searchBar.barStyle = UIBarStyleBlack;
    self.searchBar.placeholder = @"Buscar filmes no catálogo...";
    self.searchBar.delegate = self;
    self.tableView.tableHeaderView = self.searchBar;
    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:self.spinner];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *q = [searchBar.text stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    if (q.length == 0) return;
    [self.spinner startAnimating];
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/movies/search?q=%@", kCineBase, q] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.spinner stopAnimating];
        if (!error) {
            NSDictionary *d = SafeDict(json);
            self.results = d[@"results"] ? SafeArr(d[@"results"]) : SafeArr(json);
            [self.tableView reloadData];
        }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.results.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"CSCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"CSCell"];
        cell.backgroundColor = CinemaDark();
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = IMDbGold();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *m = SafeDict(self.results[indexPath.row]);
    cell.textLabel.text = [NSString stringWithFormat:@"%@ (%@)", SafeStr(m[@"title"]), SafeNumStr(m[@"year"])];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"★ %@", SafeNumStr(m[@"rating"])];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    CineDetailVC *vc = [[CineDetailVC alloc] init];
    vc.item = SafeDict(self.results[indexPath.row]);
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - AppDelegate

@interface CineAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation CineAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:[[CineMoviesVC alloc] init]];
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Filmes" image:nil tag:0];
    [ServerAPI styleNavBar:n1 barColor:CinemaDark() tintColor:NetflixRed() titleColor:NetflixRed()];

    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:[[CineSeriesVC alloc] init]];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Séries" image:nil tag:1];
    [ServerAPI styleNavBar:n2 barColor:CinemaDark() tintColor:NetflixRed() titleColor:[UIColor whiteColor]];

    UINavigationController *n3 = [[UINavigationController alloc] initWithRootViewController:[[CineSearchVC alloc] initWithStyle:UITableViewStylePlain]];
    n3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Buscar" image:nil tag:2];
    [ServerAPI styleNavBar:n3 barColor:CinemaDark() tintColor:NetflixRed() titleColor:[UIColor whiteColor]];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[n1, n2, n3];
    tabs.tabBar.barTintColor = CinemaCard();
    tabs.tabBar.tintColor = NetflixRed();

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
