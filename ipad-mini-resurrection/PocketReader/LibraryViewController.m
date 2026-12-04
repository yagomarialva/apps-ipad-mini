#import "LibraryViewController.h"
#import "ReaderViewController.h"
#import "HTTPBookServer.h"
#import "BookStore.h"

@interface BookCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *authorLabel;
@property (nonatomic, strong) UIProgressView *progressBar;
@property (nonatomic, strong) UILabel *pctLabel;
@end

@implementation BookCell
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.backgroundColor = [UIColor colorWithRed:0.97 green:0.95 blue:0.90 alpha:1.0];
        self.contentView.layer.cornerRadius = 6;
        self.contentView.layer.borderWidth = 1;
        self.contentView.layer.borderColor = [UIColor colorWithWhite:0.82 alpha:1.0].CGColor;
        self.contentView.clipsToBounds = YES;

        CGFloat w = frame.size.width;
        CGFloat h = frame.size.height;

        self.coverView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, w, h - 54)];
        self.coverView.contentMode = UIViewContentModeScaleAspectFill;
        self.coverView.clipsToBounds = YES;
        self.coverView.backgroundColor = [UIColor colorWithRed:0.24 green:0.20 blue:0.17 alpha:1.0];
        [self.contentView addSubview:self.coverView];

        self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 8, w - 16, h - 78)];
        self.titleLabel.numberOfLines = 4;
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        self.titleLabel.font = [UIFont fontWithName:@"Georgia-Bold" size:14] ?: [UIFont boldSystemFontOfSize:14];
        self.titleLabel.textColor = [UIColor colorWithRed:0.96 green:0.93 blue:0.85 alpha:1.0];
        [self.contentView addSubview:self.titleLabel];

        self.authorLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, h - 50, w - 16, 18)];
        self.authorLabel.font = [UIFont systemFontOfSize:11];
        self.authorLabel.textColor = [UIColor darkGrayColor];
        [self.contentView addSubview:self.authorLabel];

        self.progressBar = [[UIProgressView alloc] initWithFrame:CGRectMake(8, h - 26, w - 16, 4)];
        self.progressBar.tintColor = [UIColor colorWithRed:0.55 green:0.35 blue:0.18 alpha:1.0];
        [self.contentView addSubview:self.progressBar];

        self.pctLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, h - 20, w - 16, 16)];
        self.pctLabel.font = [UIFont systemFontOfSize:10];
        self.pctLabel.textColor = [UIColor grayColor];
        [self.contentView addSubview:self.pctLabel];
    }
    return self;
}
@end

@interface LibraryViewController () <HTTPBookServerDelegate, UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) NSArray *books;
@property (nonatomic, strong) HTTPBookServer *server;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) UILabel *bannerLabel;
@end

@implementation LibraryViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Kindle • Biblioteca";
    self.view.backgroundColor = [UIColor colorWithRed:0.94 green:0.92 blue:0.87 alpha:1.0];
    self.edgesForExtendedLayout = UIRectEdgeNone;

    self.bannerLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 36)];
    self.bannerLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.bannerLabel.backgroundColor = [UIColor colorWithRed:0.22 green:0.18 blue:0.15 alpha:1.0];
    self.bannerLabel.textColor = [UIColor colorWithRed:0.95 green:0.92 blue:0.85 alpha:1.0];
    self.bannerLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    self.bannerLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.bannerLabel];

    UIBarButtonItem *storeBtn = [[UIBarButtonItem alloc] initWithTitle:@"Livros Gratis" style:UIBarButtonItemStylePlain target:self action:@selector(openFreeBooks)];
    UIBarButtonItem *urlBtn = [[UIBarButtonItem alloc] initWithTitle:@"+ URL" style:UIBarButtonItemStylePlain target:self action:@selector(promptDownloadURL)];
    self.navigationItem.leftBarButtonItem = storeBtn;
    self.navigationItem.rightBarButtonItem = urlBtn;

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.itemSize = CGSizeMake(156, 236);
    layout.minimumInteritemSpacing = 18;
    layout.minimumLineSpacing = 22;
    layout.sectionInset = UIEdgeInsetsMake(20, 20, 20, 20);

    self.collectionView = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 36, self.view.bounds.size.width, self.view.bounds.size.height - 36) collectionViewLayout:layout];
    self.collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.collectionView.backgroundColor = [UIColor clearColor];
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    [self.collectionView registerClass:[BookCell class] forCellWithReuseIdentifier:@"BookCell"];
    [self.view addSubview:self.collectionView];

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    [self.collectionView addGestureRecognizer:lp];

    self.server = [[HTTPBookServer alloc] init];
    self.server.delegate = self;
    uint16_t port = 8080;
    if (![self.server startOnPort:port]) {
        port = 8081;
        [self.server startOnPort:port];
    }
    NSString *ip = [HTTPBookServer localWiFiIPAddress];
    self.bannerLabel.text = self.server.running
        ? [NSString stringWithFormat:@"Enviar livros pelo Wi-Fi: http://%@:%u   •   Segure um livro para apagar", ip, port]
        : @"Wi-Fi Transfer indisponivel";

    [self reloadBooks];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:NO];
    [self reloadBooks];
}

- (void)reloadBooks {
    self.books = [[BookStore shared] allBookFilenames];
    [self.collectionView reloadData];
}

- (void)httpBookServerDidReceiveNewBook:(NSString *)filename {
    [self reloadBooks];
}

- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)section {
    return self.books.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    BookCell *cell = [cv dequeueReusableCellWithReuseIdentifier:@"BookCell" forIndexPath:ip];
    NSString *fname = self.books[ip.item];
    NSDictionary *meta = [[BookStore shared] metadataForBook:fname];
    NSString *coverPath = meta[@"cover"];
    UIImage *coverImg = (coverPath.length > 0) ? [UIImage imageWithContentsOfFile:coverPath] : nil;

    if (coverImg) {
        cell.coverView.image = coverImg;
        cell.titleLabel.hidden = YES;
    } else {
        cell.coverView.image = nil;
        cell.titleLabel.hidden = NO;
        cell.titleLabel.text = meta[@"title"] ?: [fname stringByDeletingPathExtension];
    }
    cell.authorLabel.text = meta[@"author"] ?: @"";
    CGFloat pct = [meta[@"percent"] floatValue];
    cell.progressBar.progress = pct / 100.0f;
    cell.pctLabel.text = (pct > 0.1f) ? [NSString stringWithFormat:@"%.0f%% lido", pct] : @"Novo";
    return cell;
}

- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    NSString *fname = self.books[ip.item];
    NSString *path = [[[BookStore shared] docsDir] stringByAppendingPathComponent:fname];
    ReaderViewController *vc = [[ReaderViewController alloc] initWithBookPath:path];
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    CGPoint pt = [gr locationInView:self.collectionView];
    NSIndexPath *ip = [self.collectionView indexPathForItemAtPoint:pt];
    if (!ip) return;
    NSString *fname = self.books[ip.item];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Remover Livro?" message:fname preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Apagar" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [[BookStore shared] deleteBook:fname];
        [self reloadBooks];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)promptDownloadURL {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Baixar Livro ou Artigo Web"
                                                               message:@"Cole a URL de um .epub/.pdf ou artigo web (salva offline via Homelab)"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"https://...";
        tf.keyboardType = UIKeyboardTypeURL;
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Baixar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *u = [ac.textFields.firstObject.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (u.length > 0) [self downloadFromURLString:u suggestedName:nil];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)openFreeBooks {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Biblioteca Gratuita (Project Gutenberg)"
                                                               message:@"Toque em um classico para baixar direto para o iPad:"
                                                        preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *catalog = @[
        @[@"Dom Casmurro (Machado de Assis)", @"https://www.gutenberg.org/ebooks/55752.epub.images", @"Dom_Casmurro.epub"],
        @[@"Memorias Postumas (Machado)", @"https://www.gutenberg.org/ebooks/54829.epub.images", @"Memorias_Postumas.epub"],
        @[@"Os Lusiadas (Camoes)", @"https://www.gutenberg.org/ebooks/3333.epub.images", @"Os_Lusiadas.epub"],
        @[@"1984 / Metamorfose (Kafka)", @"https://www.gutenberg.org/ebooks/5200.epub.images", @"Metamorphosis_Kafka.epub"],
        @[@"Sherlock Holmes (Doyle)", @"https://www.gutenberg.org/ebooks/1661.epub.images", @"Sherlock_Holmes.epub"],
        @[@"The Art of War (Sun Tzu)", @"https://www.gutenberg.org/ebooks/132.epub.images", @"Art_of_War.epub"]
    ];
    for (NSArray *item in catalog) {
        [ac addAction:[UIAlertAction actionWithTitle:item[0] style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [self downloadFromURLString:item[1] suggestedName:item[2]];
        }]];
    }
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    ac.popoverPresentationController.barButtonItem = self.navigationItem.leftBarButtonItem;
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)downloadFromURLString:(NSString *)urlStr suggestedName:(NSString *)name {
    self.bannerLabel.text = @"Baixando livro...";
    NSString *lower = [urlStr lowercaseString];
    BOOL isDirectBook = [lower hasSuffix:@".epub"] || [lower hasSuffix:@".pdf"] || [lower containsString:@".epub."];
    NSString *fetchURL = urlStr;
    NSString *outName = name;

    if (!isDirectBook) {
        // Send-to-Kindle via Homelab Readability Proxy!
        NSString *enc = [urlStr stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
        fetchURL = [NSString stringWithFormat:@"http://YOUR_SERVER_IP:8088/read?url=%@&theme=sepia", enc];
        if (!outName) outName = [NSString stringWithFormat:@"Artigo_%ld.html", (long)[[NSDate date] timeIntervalSince1970]];
    } else if (!outName) {
        outName = [urlStr lastPathComponent];
        if (![[outName lowercaseString] hasSuffix:@".epub"] && ![[outName lowercaseString] hasSuffix:@".pdf"]) {
            outName = [outName stringByAppendingString:@".epub"];
        }
    }

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSData *data = [NSData dataWithContentsOfURL:[NSURL URLWithString:fetchURL]];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (data.length > 200) {
                NSString *dest = [[[BookStore shared] docsDir] stringByAppendingPathComponent:outName];
                [data writeToFile:dest atomically:YES];
                self.bannerLabel.text = [NSString stringWithFormat:@"Salvo: %@", outName];
                [self reloadBooks];
            } else {
                self.bannerLabel.text = @"Falha ao baixar (verifique Wi-Fi/URL)";
            }
        });
    });
}

@end
