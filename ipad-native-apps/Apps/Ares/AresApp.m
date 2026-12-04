#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import "ServerAPI.h"

static NSString * const kAresBase = @"http://" SERVER_HOST ":6883";
static inline UIColor *SpotifyGreen(void) { return ColorFromHex(0xFF127C); } // Ares Neon Pink/Magenta
static inline UIColor *AresCyan(void)     { return ColorFromHex(0x00BFFF); } // Ares Neon Cyan
static inline UIColor *SpotifyDark(void)  { return ColorFromHex(0x0B0C14); } // Ares --bg-base
static inline UIColor *SpotifyBar(void)   { return ColorFromHex(0x121422); } // Ares --bg-elevated
static inline UIColor *SpotifyCard(void)  { return ColorFromHex(0x16192B); } // Ares --bg-card

#pragma mark - Audio Player Singleton

@interface AresPlayer : NSObject
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) NSDictionary *currentTrack;
@property (nonatomic, assign) BOOL isPlaying;
+ (instancetype)shared;
- (void)playTrack:(NSDictionary *)track;
- (void)togglePlayPause;
- (void)stop;
@end

@implementation AresPlayer

+ (instancetype)shared {
    static AresPlayer *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[AresPlayer alloc] init];
        [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
        [[AVAudioSession sharedInstance] setActive:YES error:nil];
    });
    return inst;
}

- (void)playTrack:(NSDictionary *)track {
    NSString *tid = SafeStr(track[@"id"]);
    if (tid.length == 0) return;
    NSString *streamURL = [NSString stringWithFormat:@"%@/api/stream/%@", kAresBase, tid];
    self.currentTrack = track;
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL URLWithString:streamURL]];
    if (!self.player) {
        self.player = [AVPlayer playerWithPlayerItem:item];
    } else {
        [self.player replaceCurrentItemWithPlayerItem:item];
    }
    [self.player play];
    self.isPlaying = YES;
    [[NSNotificationCenter defaultCenter] postNotificationName:@"AresPlayerChanged" object:nil];
}

- (void)togglePlayPause {
    if (!self.player) return;
    if (self.isPlaying) {
        [self.player pause];
        self.isPlaying = NO;
    } else {
        [self.player play];
        self.isPlaying = YES;
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:@"AresPlayerChanged" object:nil];
}

- (void)stop {
    [self.player pause];
    [self.player replaceCurrentItemWithPlayerItem:nil];
    self.isPlaying = NO;
    self.currentTrack = nil;
    [[NSNotificationCenter defaultCenter] postNotificationName:@"AresPlayerChanged" object:nil];
}

@end

#pragma mark - Now Playing Modal (2016 Spotify Style)

@interface AresNowPlayingVC : UIViewController
@property (nonatomic, strong) UIImageView *artView;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *artistLbl;
@property (nonatomic, strong) UIButton *playBtn;
@end

@implementation AresNowPlayingVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = SpotifyDark();

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(20, 24, 90, 36);
    [closeBtn setTitle:@"⌄ Fechar" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [closeBtn addTarget:self action:@selector(dismissSelf) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:closeBtn];

    CGFloat w = self.view.bounds.size.width;
    CGFloat artSize = MIN(340, w - 80);
    self.artView = [[UIImageView alloc] initWithFrame:CGRectMake((w - artSize) / 2.0, 90, artSize, artSize)];
    self.artView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    self.artView.backgroundColor = SpotifyCard();
    self.artView.contentMode = UIViewContentModeScaleAspectFill;
    self.artView.clipsToBounds = YES;
    self.artView.layer.cornerRadius = 6;
    [self.view addSubview:self.artView];

    self.titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(40, CGRectGetMaxY(self.artView.frame) + 28, w - 80, 32)];
    self.titleLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.titleLbl.font = [UIFont boldSystemFontOfSize:24];
    self.titleLbl.textColor = [UIColor whiteColor];
    self.titleLbl.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.titleLbl];

    self.artistLbl = [[UILabel alloc] initWithFrame:CGRectMake(40, CGRectGetMaxY(self.titleLbl.frame) + 6, w - 80, 24)];
    self.artistLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.artistLbl.font = [UIFont systemFontOfSize:17];
    self.artistLbl.textColor = ColorFromHex(0xB3B3B3);
    self.artistLbl.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.artistLbl];

    CGFloat btnY = CGRectGetMaxY(self.artistLbl.frame) + 36;
    self.playBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.playBtn.frame = CGRectMake((w - 72) / 2.0, btnY, 72, 72);
    self.playBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    self.playBtn.backgroundColor = SpotifyGreen();
    self.playBtn.layer.cornerRadius = 36;
    self.playBtn.titleLabel.font = [UIFont boldSystemFontOfSize:26];
    [self.playBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.playBtn addTarget:[AresPlayer shared] action:@selector(togglePlayPause) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.playBtn];

    UIButton *stopBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    stopBtn.frame = CGRectMake((w - 72) / 2.0 + 96, btnY + 14, 70, 44);
    stopBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    [stopBtn setTitle:@"Parar" forState:UIControlStateNormal];
    [stopBtn setTitleColor:ColorFromHex(0xB3B3B3) forState:UIControlStateNormal];
    [stopBtn addTarget:self action:@selector(stopAndClose) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:stopBtn];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshUI) name:@"AresPlayerChanged" object:nil];
    [self refreshUI];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)refreshUI {
    AresPlayer *p = [AresPlayer shared];
    self.titleLbl.text = SafeStr(p.currentTrack[@"title"]);
    self.artistLbl.text = SafeStr(p.currentTrack[@"artist"]);
    [self.playBtn setTitle:(p.isPlaying ? @"❚❚" : @"▶") forState:UIControlStateNormal];
    NSString *thumb = SafeStr(p.currentTrack[@"thumbnail_url"]);
    [ServerAPI loadImage:thumb completion:^(UIImage *image) {
        if (image) self.artView.image = image;
    }];
}

- (void)stopAndClose {
    [[AresPlayer shared] stop];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)dismissSelf {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

#pragma mark - Track Cell

@interface AresTrackCell : UITableViewCell
@property (nonatomic, strong) UIImageView *artView;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *artistLbl;
@property (nonatomic, strong) UILabel *playingBadge;
@end

@implementation AresTrackCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = SpotifyDark();
        UIView *sel = [[UIView alloc] init];
        sel.backgroundColor = SpotifyCard();
        self.selectedBackgroundView = sel;

        _artView = [[UIImageView alloc] initWithFrame:CGRectMake(16, 10, 50, 50)];
        _artView.backgroundColor = SpotifyCard();
        _artView.contentMode = UIViewContentModeScaleAspectFill;
        _artView.clipsToBounds = YES;
        _artView.layer.cornerRadius = 4;
        [self.contentView addSubview:_artView];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLbl.font = [UIFont boldSystemFontOfSize:16];
        _titleLbl.textColor = [UIColor whiteColor];
        [self.contentView addSubview:_titleLbl];

        _artistLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _artistLbl.font = [UIFont systemFontOfSize:13];
        _artistLbl.textColor = ColorFromHex(0xB3B3B3);
        [self.contentView addSubview:_artistLbl];

        _playingBadge = [[UILabel alloc] initWithFrame:CGRectZero];
        _playingBadge.font = [UIFont boldSystemFontOfSize:11];
        _playingBadge.textColor = SpotifyGreen();
        _playingBadge.text = @"♪ TOCANDO";
        _playingBadge.textAlignment = NSTextAlignmentRight;
        _playingBadge.hidden = YES;
        [self.contentView addSubview:_playingBadge];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    _playingBadge.frame = CGRectMake(w - 96, 25, 80, 20);
    _titleLbl.frame = CGRectMake(80, 14, w - 180, 22);
    _artistLbl.frame = CGRectMake(80, 38, w - 180, 18);
}

@end

#pragma mark - Library

@interface AresLibraryVC : UITableViewController
@property (nonatomic, strong) NSArray *tracks;
@end

@implementation AresLibraryVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Sua Biblioteca";
    self.tableView.backgroundColor = SpotifyDark();
    self.tableView.separatorColor = ColorFromHex(0x282828);
    self.tableView.rowHeight = 70;
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 64, 0);
    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = SpotifyGreen();
    [self.refreshControl addTarget:self action:@selector(loadLibrary) forControlEvents:UIControlEventValueChanged];
    [[NSNotificationCenter defaultCenter] addObserver:self.tableView selector:@selector(reloadData) name:@"AresPlayerChanged" object:nil];
    [self loadLibrary];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self.tableView];
}

- (void)loadLibrary {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/library", kAresBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.tracks = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.tracks.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    AresTrackCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ATrackCell"];
    if (!cell) cell = [[AresTrackCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"ATrackCell"];
    NSDictionary *t = SafeDict(self.tracks[indexPath.row]);
    BOOL isCurr = [SafeStr(t[@"id"]) isEqualToString:SafeStr([AresPlayer shared].currentTrack[@"id"])];
    cell.titleLbl.text = SafeStr(t[@"title"]);
    cell.titleLbl.textColor = isCurr ? SpotifyGreen() : [UIColor whiteColor];
    cell.artistLbl.text = SafeStr(t[@"artist"]);
    cell.playingBadge.hidden = !isCurr;
    cell.artView.image = nil;
    cell.tag = indexPath.row;
    [ServerAPI loadImage:SafeStr(t[@"thumbnail_url"]) completion:^(UIImage *image) {
        if (image && cell.tag == indexPath.row) cell.artView.image = image;
    }];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [[AresPlayer shared] playTrack:SafeDict(self.tracks[indexPath.row])];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        NSDictionary *t = SafeDict(self.tracks[indexPath.row]);
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/library/%@", kAresBase, SafeStr(t[@"id"])] method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadLibrary];
        }];
    }
}

@end

#pragma mark - Playlists

@interface AresPlaylistTracksVC : UITableViewController
@property (nonatomic, strong) NSDictionary *playlist;
@property (nonatomic, strong) NSArray *tracks;
@end

@implementation AresPlaylistTracksVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = SafeStr(self.playlist[@"name"]);
    self.tableView.backgroundColor = SpotifyDark();
    self.tableView.separatorColor = ColorFromHex(0x282828);
    self.tableView.rowHeight = 70;
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 64, 0);
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/playlists/%@/tracks", kAresBase, SafeStr(self.playlist[@"id"])] method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (!error) { self.tracks = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.tracks.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    AresTrackCell *cell = [tableView dequeueReusableCellWithIdentifier:@"APLTrackCell"];
    if (!cell) cell = [[AresTrackCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"APLTrackCell"];
    NSDictionary *t = SafeDict(self.tracks[indexPath.row]);
    cell.titleLbl.text = SafeStr(t[@"title"]);
    cell.artistLbl.text = SafeStr(t[@"artist"]);
    cell.artView.image = nil;
    cell.tag = indexPath.row;
    [ServerAPI loadImage:SafeStr(t[@"thumbnail_url"]) completion:^(UIImage *image) {
        if (image && cell.tag == indexPath.row) cell.artView.image = image;
    }];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [[AresPlayer shared] playTrack:SafeDict(self.tracks[indexPath.row])];
}

@end

@interface AresPlaylistsVC : UITableViewController
@property (nonatomic, strong) NSArray *playlists;
@end

@implementation AresPlaylistsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Playlists";
    self.tableView.backgroundColor = SpotifyDark();
    self.tableView.separatorColor = ColorFromHex(0x282828);
    self.tableView.rowHeight = 64;
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 64, 0);
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createPlaylist)];
    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = SpotifyGreen();
    [self.refreshControl addTarget:self action:@selector(loadPlaylists) forControlEvents:UIControlEventValueChanged];
    [self loadPlaylists];
}

- (void)loadPlaylists {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/playlists", kAresBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.playlists = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (void)createPlaylist {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Nova Playlist" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Nome da playlist"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Criar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *name = ac.textFields[0].text;
        if (name.length == 0) return;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/playlists", kAresBase] method:@"POST" body:@{@"name": name} completion:^(id json, NSError *error) {
            if (!error) [self loadPlaylists];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.playlists.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"APLCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"APLCell"];
        cell.backgroundColor = SpotifyDark();
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:17];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *pl = SafeDict(self.playlists[indexPath.row]);
    cell.textLabel.text = [NSString stringWithFormat:@"♫  %@", SafeStr(pl[@"name"])];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    AresPlaylistTracksVC *vc = [[AresPlaylistTracksVC alloc] initWithStyle:UITableViewStylePlain];
    vc.playlist = SafeDict(self.playlists[indexPath.row]);
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - Search, Downloads, Audiobooks

@interface AresSearchVC : UITableViewController <UISearchBarDelegate>
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray *results;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation AresSearchVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Buscar";
    self.tableView.backgroundColor = SpotifyDark();
    self.tableView.separatorColor = ColorFromHex(0x282828);
    self.tableView.rowHeight = 70;
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 64, 0);
    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 44)];
    self.searchBar.barStyle = UIBarStyleBlack;
    self.searchBar.placeholder = @"Músicas, artistas ou YouTube...";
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
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/search?q=%@", kAresBase, q] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.spinner stopAnimating];
        if (!error) { self.results = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.results.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    AresTrackCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ASearchCell"];
    if (!cell) cell = [[AresTrackCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"ASearchCell"];
    NSDictionary *r = SafeDict(self.results[indexPath.row]);
    cell.titleLbl.text = SafeStr(r[@"title"]);
    cell.artistLbl.text = SafeStr(r[@"artist"] ?: r[@"channel"]);
    cell.accessoryView = [ServerAPI makeBadgeWithText:@"BAIXAR" bgColor:SpotifyGreen() textColor:[UIColor whiteColor]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/downloads", kAresBase] method:@"POST" body:SafeDict(self.results[indexPath.row]) completion:^(id json, NSError *error) {
        if (!error) [ServerAPI showAlertOn:self title:@"Ares" message:@"Download iniciado no servidor!"];
    }];
}

@end

@interface AresDownloadsVC : UITableViewController
@property (nonatomic, strong) NSArray *downloads;
@end

@implementation AresDownloadsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Downloads";
    self.tableView.backgroundColor = SpotifyDark();
    self.tableView.separatorColor = ColorFromHex(0x282828);
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 64, 0);
    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = SpotifyGreen();
    [self.refreshControl addTarget:self action:@selector(loadDL) forControlEvents:UIControlEventValueChanged];
    [self loadDL];
}

- (void)loadDL {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/downloads", kAresBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.downloads = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.downloads.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ADLCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"ADLCell"];
        cell.backgroundColor = SpotifyDark();
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = ColorFromHex(0xB3B3B3);
    }
    NSDictionary *d = SafeDict(self.downloads[indexPath.row]);
    cell.textLabel.text = SafeStr(d[@"title"]);
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ • %@%%", SafeStr(d[@"status"]), SafeNumStr(d[@"progress"])];
    return cell;
}

@end

#pragma mark - TabBarController with Persistent Mini-Player

@interface AresTabController : UITabBarController
@property (nonatomic, strong) UIView *miniPlayer;
@property (nonatomic, strong) UIImageView *miniArt;
@property (nonatomic, strong) UILabel *miniTitle;
@property (nonatomic, strong) UIButton *miniPlayBtn;
@end

@implementation AresTabController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.miniPlayer = [[UIView alloc] initWithFrame:CGRectZero];
    self.miniPlayer.backgroundColor = SpotifyCard();
    self.miniPlayer.hidden = YES;
    [self.view addSubview:self.miniPlayer];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(openNowPlaying)];
    [self.miniPlayer addGestureRecognizer:tap];

    self.miniArt = [[UIImageView alloc] initWithFrame:CGRectMake(12, 8, 42, 42)];
    self.miniArt.backgroundColor = SpotifyDark();
    self.miniArt.contentMode = UIViewContentModeScaleAspectFill;
    self.miniArt.clipsToBounds = YES;
    self.miniArt.layer.cornerRadius = 3;
    [self.miniPlayer addSubview:self.miniArt];

    self.miniTitle = [[UILabel alloc] initWithFrame:CGRectZero];
    self.miniTitle.font = [UIFont boldSystemFontOfSize:14];
    self.miniTitle.textColor = [UIColor whiteColor];
    [self.miniPlayer addSubview:self.miniTitle];

    self.miniPlayBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.miniPlayBtn.titleLabel.font = [UIFont boldSystemFontOfSize:20];
    [self.miniPlayBtn setTitleColor:SpotifyGreen() forState:UIControlStateNormal];
    [self.miniPlayBtn addTarget:[AresPlayer shared] action:@selector(togglePlayPause) forControlEvents:UIControlEventTouchUpInside];
    [self.miniPlayer addSubview:self.miniPlayBtn];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateMiniPlayer) name:@"AresPlayerChanged" object:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat tabH = self.tabBar.bounds.size.height;
    self.miniPlayer.frame = CGRectMake(0, self.view.bounds.size.height - tabH - 58, w, 58);
    self.miniTitle.frame = CGRectMake(64, 10, w - 130, 38);
    self.miniPlayBtn.frame = CGRectMake(w - 58, 7, 44, 44);
}

- (void)updateMiniPlayer {
    AresPlayer *p = [AresPlayer shared];
    if (!p.currentTrack) {
        self.miniPlayer.hidden = YES;
        return;
    }
    self.miniPlayer.hidden = NO;
    self.miniTitle.text = [NSString stringWithFormat:@"%@ — %@", SafeStr(p.currentTrack[@"title"]), SafeStr(p.currentTrack[@"artist"])];
    [self.miniPlayBtn setTitle:(p.isPlaying ? @"❚❚" : @"▶") forState:UIControlStateNormal];
    [ServerAPI loadImage:SafeStr(p.currentTrack[@"thumbnail_url"]) completion:^(UIImage *image) {
        if (image) self.miniArt.image = image;
    }];
}

- (void)openNowPlaying {
    AresNowPlayingVC *np = [[AresNowPlayingVC alloc] init];
    [self presentViewController:np animated:YES completion:nil];
}

@end

#pragma mark - AppDelegate

@interface AresAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation AresAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:[[AresLibraryVC alloc] initWithStyle:UITableViewStylePlain]];
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Biblioteca" image:nil tag:0];
    [ServerAPI styleNavBar:n1 barColor:SpotifyBar() tintColor:SpotifyGreen() titleColor:[UIColor whiteColor]];

    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:[[AresPlaylistsVC alloc] initWithStyle:UITableViewStylePlain]];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Playlists" image:nil tag:1];
    [ServerAPI styleNavBar:n2 barColor:SpotifyBar() tintColor:SpotifyGreen() titleColor:[UIColor whiteColor]];

    UINavigationController *n3 = [[UINavigationController alloc] initWithRootViewController:[[AresSearchVC alloc] initWithStyle:UITableViewStylePlain]];
    n3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Buscar" image:nil tag:2];
    [ServerAPI styleNavBar:n3 barColor:SpotifyBar() tintColor:SpotifyGreen() titleColor:[UIColor whiteColor]];

    UINavigationController *n4 = [[UINavigationController alloc] initWithRootViewController:[[AresDownloadsVC alloc] initWithStyle:UITableViewStylePlain]];
    n4.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Downloads" image:nil tag:3];
    [ServerAPI styleNavBar:n4 barColor:SpotifyBar() tintColor:SpotifyGreen() titleColor:[UIColor whiteColor]];

    AresTabController *tabs = [[AresTabController alloc] init];
    tabs.viewControllers = @[n1, n2, n3, n4];
    tabs.tabBar.barTintColor = SpotifyBar();
    tabs.tabBar.tintColor = SpotifyGreen();

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
