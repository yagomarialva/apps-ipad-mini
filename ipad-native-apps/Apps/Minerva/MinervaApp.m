#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import "ServerAPI.h"

static NSString * const kMinervaBase = @"http://" SERVER_HOST ":3004";
static NSString * const kImgProxy    = @"http://" SERVER_HOST ":9101/api/img?url=";
static inline UIColor *MinervaPaper(void)  { return ColorFromHex(0xF6F4EE); }
static inline UIColor *MinervaNavy(void)   { return ColorFromHex(0x232F3E); }
static inline UIColor *MinervaAccent(void) { return ColorFromHex(0x007185); }
static inline UIColor *MinervaAmber(void)  { return ColorFromHex(0xE47911); }

static NSString *MinervaCoverProxyURL(NSDictionary *b) {
    NSString *raw = SafeStr(b[@"coverUrl"] ?: b[@"cover_url"] ?: b[@"CoverURL"]);
    if (raw.length == 0) return @"";
    if ([raw hasPrefix:@"/"]) raw = [kMinervaBase stringByAppendingString:raw];
    NSString *enc = [raw stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    return [kImgProxy stringByAppendingString:enc ?: @""];
}

#pragma mark - Book Cover Cell (2016 iBooks / Kindle Grid)

@interface MinervaBookCell : UICollectionViewCell
@property (nonatomic, strong) UIView *coverView;
@property (nonatomic, strong) UIImageView *coverImgView;
@property (nonatomic, strong) UIView *spineView;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *authorLbl;
@property (nonatomic, strong) UILabel *fmtBadge;
@end

@implementation MinervaBookCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _coverView = [[UIView alloc] initWithFrame:CGRectMake(6, 4, frame.size.width - 12, frame.size.height - 8)];
        _coverView.layer.cornerRadius = 4;
        _coverView.layer.shadowColor = [UIColor blackColor].CGColor;
        _coverView.layer.shadowOpacity = 0.22;
        _coverView.layer.shadowOffset = CGSizeMake(0, 3);
        _coverView.layer.shadowRadius = 4;
        [self.contentView addSubview:_coverView];

        _coverImgView = [[UIImageView alloc] initWithFrame:_coverView.bounds];
        _coverImgView.contentMode = UIViewContentModeScaleAspectFill;
        _coverImgView.clipsToBounds = YES;
        _coverImgView.layer.cornerRadius = 4;
        _coverImgView.hidden = YES;
        [_coverView addSubview:_coverImgView];

        _spineView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, _coverView.bounds.size.height)];
        _spineView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.18];
        [_coverView addSubview:_spineView];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 18, _coverView.bounds.size.width - 24, 96)];
        _titleLbl.font = [UIFont fontWithName:@"Georgia-Bold" size:15] ?: [UIFont boldSystemFontOfSize:15];
        _titleLbl.textColor = [UIColor whiteColor];
        _titleLbl.numberOfLines = 5;
        [_coverView addSubview:_titleLbl];

        _authorLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 120, _coverView.bounds.size.width - 24, 44)];
        _authorLbl.font = [UIFont fontWithName:@"Georgia-Italic" size:12] ?: [UIFont italicSystemFontOfSize:12];
        _authorLbl.textColor = [UIColor colorWithWhite:1.0 alpha:0.85];
        _authorLbl.numberOfLines = 2;
        [_coverView addSubview:_authorLbl];

        _fmtBadge = [[UILabel alloc] initWithFrame:CGRectMake(16, _coverView.bounds.size.height - 30, 56, 20)];
        _fmtBadge.font = [UIFont boldSystemFontOfSize:10];
        _fmtBadge.textAlignment = NSTextAlignmentCenter;
        _fmtBadge.textColor = [UIColor whiteColor];
        _fmtBadge.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
        _fmtBadge.layer.cornerRadius = 4;
        _fmtBadge.clipsToBounds = YES;
        [_coverView addSubview:_fmtBadge];
    }
    return self;
}

@end

#pragma mark - Library (Grid)

@interface MinervaLibraryVC : UICollectionViewController
@property (nonatomic, strong) NSArray *books;
@property (nonatomic, strong) UIRefreshControl *refresh;
@property (nonatomic, strong) UILabel *emptyLbl;
@end

@implementation MinervaLibraryVC

- (instancetype)init {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(164, 232);
    layout.sectionInset = UIEdgeInsetsMake(18, 18, 18, 18);
    layout.minimumInteritemSpacing = 14;
    layout.minimumLineSpacing = 20;
    return [super initWithCollectionViewLayout:layout];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Biblioteca";
    self.collectionView.backgroundColor = MinervaPaper();
    self.collectionView.alwaysBounceVertical = YES;
    [self.collectionView registerClass:[MinervaBookCell class] forCellWithReuseIdentifier:@"BookCover"];

    self.refresh = [[UIRefreshControl alloc] init];
    [self.refresh addTarget:self action:@selector(loadLibrary) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refresh];

    self.emptyLbl = [[UILabel alloc] initWithFrame:CGRectMake(30, 180, self.view.bounds.size.width - 60, 60)];
    self.emptyLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.emptyLbl.textAlignment = NSTextAlignmentCenter;
    self.emptyLbl.numberOfLines = 2;
    self.emptyLbl.font = [UIFont fontWithName:@"Georgia" size:16] ?: [UIFont systemFontOfSize:16];
    self.emptyLbl.textColor = ColorFromHex(0x78716C);
    self.emptyLbl.text = @"Sua estante está vazia.\nUse a aba Buscar para baixar livros.";
    self.emptyLbl.hidden = YES;
    [self.collectionView addSubview:self.emptyLbl];

    [self loadLibrary];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadLibrary];
}

- (void)loadLibrary {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/library", kMinervaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refresh endRefreshing];
        if (!error) {
            self.books = SafeArr(json);
            self.emptyLbl.hidden = (self.books.count > 0);
            [self.collectionView reloadData];
        }
    }];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.books.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    MinervaBookCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"BookCover" forIndexPath:indexPath];
    NSDictionary *b = SafeDict(self.books[indexPath.item]);
    uint32_t palette[] = {0x1E3A8A, 0x7C2D12, 0x064E3B, 0x581C87, 0x881337, 0x374151};
    cell.coverView.backgroundColor = ColorFromHex(palette[indexPath.item % 6]);
    cell.titleLbl.text = SafeStr(b[@"title"] ?: b[@"Title"]);
    cell.authorLbl.text = SafeStr(b[@"author"] ?: b[@"Author"]);
    cell.titleLbl.hidden = NO;
    cell.authorLbl.hidden = NO;
    cell.spineView.hidden = NO;
    cell.coverImgView.image = nil;
    cell.coverImgView.hidden = YES;

    NSString *fmt = SafeStr(b[@"format"] ?: b[@"Format"] ?: b[@"extension"]);
    cell.fmtBadge.text = fmt.length > 0 ? [fmt uppercaseString] : @"EPUB";

    NSString *coverURL = MinervaCoverProxyURL(b);
    if (coverURL.length > 0) {
        cell.tag = indexPath.item;
        [ServerAPI loadImage:coverURL completion:^(UIImage *image) {
            if (image && cell.tag == indexPath.item) {
                cell.coverImgView.image = image;
                cell.coverImgView.hidden = NO;
                cell.titleLbl.hidden = YES;
                cell.authorLbl.hidden = YES;
                cell.spineView.hidden = YES;
            }
        }];
    }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *b = SafeDict(self.books[indexPath.item]);
    NSString *bid = SafeNumStr(b[@"id"] ?: b[@"ID"]);
    NSString *title = SafeStr(b[@"title"] ?: b[@"Title"]);
    UICollectionViewCell *cell = [collectionView cellForItemAtIndexPath:indexPath];

    UIAlertController *ac = [UIAlertController alertControllerWithTitle:title message:@"Kindle / iBooks" preferredStyle:UIAlertControllerStyleActionSheet];
    [ac addAction:[UIAlertAction actionWithTitle:@"Baixar / Abrir Arquivo" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *dlURL = [NSString stringWithFormat:@"%@/api/download-file?id=%@", kMinervaBase, bid];
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:dlURL]];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Enviar para Kindle (Direto)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        self.navigationItem.prompt = @"Enviando para o Kindle...";
        NSString *sendURL = [NSString stringWithFormat:@"%@/api/send-kindle?id=%@", kMinervaBase, bid];
        [ServerAPI requestJSON:sendURL method:@"POST" body:nil completion:^(id json, NSError *error) {
            self.navigationItem.prompt = nil;
            if (error) {
                [ServerAPI showAlertOn:self title:@"Erro ao Enviar" message:error.localizedDescription];
            } else {
                NSString *to = SafeStr(SafeDict(json)[@"to"]);
                NSString *msg = to.length > 0 ? [NSString stringWithFormat:@"Livro enviado para:\n%@", to] : @"Livro enviado para o Kindle!";
                [ServerAPI showAlertOn:self title:@"Enviado para o Kindle" message:msg];
            }
        }];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Converter Formato" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *convURL = [NSString stringWithFormat:@"%@/api/convert?id=%@", kMinervaBase, bid];
        [ServerAPI requestJSON:convURL method:@"POST" body:@{} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            else [ServerAPI showAlertOn:self title:@"Minerva" message:@"Conversão iniciada!"];
        }];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    ac.popoverPresentationController.sourceView = cell;
    ac.popoverPresentationController.sourceRect = cell.bounds;
    [self presentViewController:ac animated:YES completion:nil];
}

@end

#pragma mark - Search

@interface MinervaSearchVC : UITableViewController <UISearchBarDelegate>
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray *results;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation MinervaSearchVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Loja / Buscar";
    self.tableView.backgroundColor = MinervaPaper();
    self.tableView.rowHeight = 84;
    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 44)];
    self.searchBar.placeholder = @"Título, autor ou ISBN...";
    self.searchBar.delegate = self;
    self.tableView.tableHeaderView = self.searchBar;
    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:self.spinner];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *q = [searchBar.text stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    if (q.length == 0) return;
    [self.spinner startAnimating];
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/search?q=%@", kMinervaBase, q] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.spinner stopAnimating];
        if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        else { self.results = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.results.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MSearchCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"MSearchCell"];
        cell.backgroundColor = [UIColor whiteColor];
        UIImageView *thumb = [[UIImageView alloc] initWithFrame:CGRectMake(14, 8, 46, 68)];
        thumb.tag = 901;
        thumb.backgroundColor = ColorFromHex(0xE5E7EB);
        thumb.contentMode = UIViewContentModeScaleAspectFill;
        thumb.clipsToBounds = YES;
        thumb.layer.cornerRadius = 3;
        [cell.contentView addSubview:thumb];
        cell.indentationLevel = 1;
        cell.indentationWidth = 56;
    }
    NSDictionary *b = SafeDict(self.results[indexPath.row]);
    cell.textLabel.text = SafeStr(b[@"title"] ?: b[@"Title"]);
    cell.textLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:15] ?: [UIFont boldSystemFontOfSize:15];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ • %@ • %@",
                                 SafeStr(b[@"author"] ?: b[@"Author"]),
                                 SafeStr(b[@"extension"] ?: b[@"format"] ?: b[@"Format"]),
                                 SafeStr(b[@"size"] ?: b[@"filesize"] ?: b[@"Size"])];
    cell.detailTextLabel.textColor = ColorFromHex(0x78716C);
    cell.accessoryView = [ServerAPI makeBadgeWithText:@"BAIXAR" bgColor:MinervaAccent() textColor:[UIColor whiteColor]];

    UIImageView *thumb = (UIImageView *)[cell.contentView viewWithTag:901];
    thumb.image = nil;
    NSString *coverURL = MinervaCoverProxyURL(b);
    if (coverURL.length > 0) {
        cell.tag = indexPath.row;
        [ServerAPI loadImage:coverURL completion:^(UIImage *image) {
            if (image && cell.tag == indexPath.row) {
                thumb.image = image;
            }
        }];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *b = SafeDict(self.results[indexPath.row]);
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/download", kMinervaBase] method:@"POST" body:b completion:^(id json, NSError *error) {
        if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        else [ServerAPI showAlertOn:self title:@"Adicionado à Fila" message:SafeStr(b[@"title"] ?: b[@"Title"])];
    }];
}

@end

#pragma mark - Queue

@interface MinervaQueueVC : UITableViewController
@property (nonatomic, strong) NSArray *queue;
@end

@implementation MinervaQueueVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Fila de Downloads";
    self.tableView.backgroundColor = MinervaPaper();
    self.tableView.rowHeight = 68;
    self.refreshControl = [[UIRefreshControl alloc] init];
    [self.refreshControl addTarget:self action:@selector(loadQueue) forControlEvents:UIControlEventValueChanged];
    [self loadQueue];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadQueue];
}

- (void)loadQueue {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/queue", kMinervaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.queue = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.queue.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MQueueCell"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"MQueueCell"];
    NSDictionary *b = SafeDict(self.queue[indexPath.row]);
    cell.textLabel.text = SafeStr(b[@"title"] ?: b[@"Title"]);
    NSString *st = SafeStr(b[@"status"] ?: b[@"Status"]);
    cell.detailTextLabel.text = SafeStr(b[@"author"] ?: b[@"Author"]);
    cell.accessoryView = [ServerAPI makeBadgeWithText:st bgColor:ColorFromHex(0xFEF3C7) textColor:MinervaAccent()];
    return cell;
}

@end

#pragma mark - AppDelegate

@interface MinervaAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation MinervaAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:[[MinervaLibraryVC alloc] init]];
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Estante" image:nil tag:0];
    [ServerAPI styleNavBar:n1 barColor:MinervaNavy() tintColor:MinervaAmber() titleColor:[UIColor whiteColor]];

    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:[[MinervaSearchVC alloc] initWithStyle:UITableViewStylePlain]];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Buscar" image:nil tag:1];
    [ServerAPI styleNavBar:n2 barColor:MinervaNavy() tintColor:MinervaAmber() titleColor:[UIColor whiteColor]];

    UINavigationController *n3 = [[UINavigationController alloc] initWithRootViewController:[[MinervaQueueVC alloc] initWithStyle:UITableViewStylePlain]];
    n3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Fila" image:nil tag:2];
    [ServerAPI styleNavBar:n3 barColor:MinervaNavy() tintColor:MinervaAmber() titleColor:[UIColor whiteColor]];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[n1, n2, n3];
    tabs.tabBar.tintColor = MinervaAccent();
    tabs.tabBar.barTintColor = [UIColor whiteColor];

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
