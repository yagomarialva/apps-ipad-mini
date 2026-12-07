#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import "ServerAPI.h"

static NSString * const kHestiaBase = @"http://" SERVER_HOST ":8002";

// Bring! Visual Identity Palette
static inline UIColor *BringBg(void)         { return ColorFromHex(0x263238); } // Deep slate charcoal
static inline UIColor *BringSurface(void)    { return ColorFromHex(0x314048); } // Elevated slate
static inline UIColor *BringSurfaceAlt(void) { return ColorFromHex(0x37474F); } // Secondary slate
static inline UIColor *BringCoral(void)      { return ColorFromHex(0xEE5253); } // Bring! Coral Red (to buy)
static inline UIColor *BringTeal(void)       { return ColorFromHex(0x4F9D9C); } // Bring! Sage Teal (purchased/catalog)
static inline UIColor *BringAccent(void)     { return ColorFromHex(0x2BBBAD); } // Bring! Checkmark Teal
static inline UIColor *BringInk(void)        { return [UIColor whiteColor]; }
static inline UIColor *BringMuted(void)      { return ColorFromHex(0xB0BEC5); }
static inline UIColor *BringBorder(void)     { return ColorFromHex(0x455A64); }

static NSString *SectorLabelForKey(NSString *key) {
    NSDictionary *map = @{
        @"hortifruti": @"Hortifruti",
        @"mercearia":  @"Mercearia",
        @"limpeza":    @"Limpeza",
        @"congelados": @"Congelados",
        @"padaria":    @"Padaria",
        @"bebidas":    @"Bebidas",
        @"higiene":    @"Higiene Pessoal",
        @"laticinios": @"Laticínios",
        @"carnes":     @"Carnes",
        @"outros":     @"Outros"
    };
    return map[key] ?: (key.length > 0 ? key : @"geral");
}

static NSString *FullPhotoURL(NSString *foto) {
    if (foto.length == 0) return @"";
    if ([foto hasPrefix:@"http"]) return foto;
    return [kHestiaBase stringByAppendingString:foto];
}

#pragma mark - Bring! Section Header

@interface BringSectionHeader : UICollectionReusableView
@property (nonatomic, strong) UILabel *titleLbl;
@end

@implementation BringSectionHeader

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _titleLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLbl.font = [UIFont boldSystemFontOfSize:14];
        _titleLbl.textColor = BringMuted();
        [self addSubview:_titleLbl];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _titleLbl.frame = CGRectMake(16, 4, self.bounds.size.width - 32, self.bounds.size.height - 8);
}

@end

#pragma mark - Bring! Tile Cell

@interface BringTileCell : UICollectionViewCell
@property (nonatomic, strong) UIView *tileView;
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *symbolLbl;
@property (nonatomic, strong) UILabel *badgeLbl;
@property (nonatomic, strong) UILabel *priceOverlayLbl;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *subLbl;
@property (nonatomic, strong) UIProgressView *progressBar;
@end

@implementation BringTileCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];

        _tileView = [[UIView alloc] initWithFrame:CGRectZero];
        _tileView.layer.cornerRadius = 12;
        _tileView.clipsToBounds = YES;
        [self.contentView addSubview:_tileView];

        _thumbView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _thumbView.contentMode = UIViewContentModeScaleAspectFill;
        _thumbView.layer.cornerRadius = 8;
        _thumbView.clipsToBounds = YES;
        _thumbView.hidden = YES;
        [_tileView addSubview:_thumbView];

        _symbolLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _symbolLbl.textAlignment = NSTextAlignmentCenter;
        _symbolLbl.font = [UIFont boldSystemFontOfSize:28];
        _symbolLbl.textColor = [UIColor whiteColor];
        [_tileView addSubview:_symbolLbl];

        _badgeLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _badgeLbl.font = [UIFont boldSystemFontOfSize:11];
        _badgeLbl.textColor = [UIColor whiteColor];
        _badgeLbl.backgroundColor = [UIColor colorWithWhite:0 alpha:0.28];
        _badgeLbl.textAlignment = NSTextAlignmentCenter;
        _badgeLbl.layer.cornerRadius = 8;
        _badgeLbl.clipsToBounds = YES;
        _badgeLbl.hidden = YES;
        [_tileView addSubview:_badgeLbl];

        _priceOverlayLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _priceOverlayLbl.font = [UIFont boldSystemFontOfSize:11];
        _priceOverlayLbl.textColor = [UIColor whiteColor];
        _priceOverlayLbl.backgroundColor = [UIColor colorWithWhite:0 alpha:0.68];
        _priceOverlayLbl.textAlignment = NSTextAlignmentCenter;
        _priceOverlayLbl.layer.cornerRadius = 7;
        _priceOverlayLbl.clipsToBounds = YES;
        _priceOverlayLbl.hidden = YES;
        [_tileView addSubview:_priceOverlayLbl];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLbl.font = [UIFont boldSystemFontOfSize:13];
        _titleLbl.textColor = [UIColor whiteColor];
        _titleLbl.textAlignment = NSTextAlignmentCenter;
        _titleLbl.numberOfLines = 2;
        [_tileView addSubview:_titleLbl];

        _subLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _subLbl.font = [UIFont systemFontOfSize:11];
        _subLbl.textColor = [UIColor colorWithWhite:1.0 alpha:0.85];
        _subLbl.textAlignment = NSTextAlignmentCenter;
        _subLbl.hidden = YES;
        [_tileView addSubview:_subLbl];

        _progressBar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        _progressBar.trackTintColor = [UIColor colorWithWhite:1.0 alpha:0.25];
        _progressBar.progressTintColor = [UIColor whiteColor];
        _progressBar.hidden = YES;
        [_tileView addSubview:_progressBar];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _tileView.frame = self.contentView.bounds;
    CGFloat w = _tileView.bounds.size.width;
    CGFloat h = _tileView.bounds.size.height;

    if (!_badgeLbl.hidden) {
        CGSize bs = [_badgeLbl.text sizeWithAttributes:@{NSFontAttributeName: _badgeLbl.font}];
        CGFloat bw = MIN(w - 16, MAX(34, bs.width + 14));
        _badgeLbl.frame = CGRectMake(w - bw - 8, 8, bw, 18);
    }

    CGFloat imgSize = MIN(w - 28, h - 54);
    if (imgSize < 34) imgSize = 34;
    _thumbView.frame = CGRectMake((w - imgSize) / 2.0, 12, imgSize, imgSize);
    _symbolLbl.frame = _thumbView.frame;

    if (!_priceOverlayLbl.hidden) {
        CGSize ps = [_priceOverlayLbl.text sizeWithAttributes:@{NSFontAttributeName: _priceOverlayLbl.font}];
        CGFloat pw = MIN(imgSize, MAX(48, ps.width + 12));
        _priceOverlayLbl.frame = CGRectMake((w - pw) / 2.0, CGRectGetMaxY(_thumbView.frame) - 20, pw, 18);
    }

    if (!_subLbl.hidden) {
        _titleLbl.frame = CGRectMake(6, h - 42, w - 12, 20);
        _subLbl.frame   = CGRectMake(6, h - 22, w - 12, 16);
    } else {
        _titleLbl.frame = CGRectMake(6, h - 38, w - 12, 32);
    }
    _progressBar.frame = CGRectMake(10, h - 8, w - 20, 3);
}

@end

#pragma mark - Bring! Dark Card Cell (for Recipes)

@interface HestiaCardCell : UITableViewCell
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *accentBadge;
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *subLbl;
@property (nonatomic, strong) UILabel *pillLbl;
@end

@implementation HestiaCardCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _card = [[UIView alloc] initWithFrame:CGRectZero];
        _card.backgroundColor = BringSurface();
        _card.layer.cornerRadius = 14;
        [self.contentView addSubview:_card];

        _accentBadge = [[UIView alloc] initWithFrame:CGRectZero];
        _accentBadge.layer.cornerRadius = 12;
        _accentBadge.clipsToBounds = YES;
        [_card addSubview:_accentBadge];

        _thumbView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _thumbView.contentMode = UIViewContentModeScaleAspectFill;
        _thumbView.clipsToBounds = YES;
        _thumbView.hidden = YES;
        [_accentBadge addSubview:_thumbView];

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        _badgeLabel.font = [UIFont boldSystemFontOfSize:18];
        _badgeLabel.textColor = [UIColor whiteColor];
        [_accentBadge addSubview:_badgeLabel];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLbl.font = [UIFont boldSystemFontOfSize:16];
        _titleLbl.textColor = BringInk();
        [_card addSubview:_titleLbl];

        _subLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _subLbl.font = [UIFont systemFontOfSize:13];
        _subLbl.textColor = BringMuted();
        [_card addSubview:_subLbl];

        _pillLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _pillLbl.font = [UIFont boldSystemFontOfSize:13];
        _pillLbl.textAlignment = NSTextAlignmentCenter;
        _pillLbl.layer.cornerRadius = 10;
        _pillLbl.clipsToBounds = YES;
        [_card addSubview:_pillLbl];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat h = self.contentView.bounds.size.height;
    _card.frame = CGRectMake(16, 6, w - 32, h - 12);
    CGFloat cw = _card.bounds.size.width;
    CGFloat ch = _card.bounds.size.height;

    _accentBadge.frame = CGRectMake(12, (ch - 48) / 2.0, 48, 48);
    _thumbView.frame = _accentBadge.bounds;
    _badgeLabel.frame = _accentBadge.bounds;

    _pillLbl.frame = CGRectMake(cw - 102, (ch - 26) / 2.0, 88, 26);
    _titleLbl.frame = CGRectMake(72, 14, cw - 184, 22);
    _subLbl.frame = CGRectMake(72, 38, cw - 184, 18);
}

@end

#pragma mark - List Detail (Bring! Coral/Teal Tile Grid)

@interface HestiaListDetailVC : UIViewController <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *listData;
@property (nonatomic, strong) NSMutableArray *pendingItems;
@property (nonatomic, strong) NSMutableArray *purchasedItems;
@property (nonatomic, strong) NSArray *allProducts;
@property (nonatomic, strong) NSArray *filteredCatalog;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UILabel *spentLbl;
@property (nonatomic, strong) UILabel *estimatedLbl;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@end

@implementation HestiaListDetailVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = BringBg();
    self.title = SafeStr(self.listData[@"name"]);

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createAndAddProduct)];

    CGFloat w = self.view.bounds.size.width;
    UIView *searchWrap = [[UIView alloc] initWithFrame:CGRectMake(16, 12, w - 32, 44)];
    searchWrap.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    searchWrap.backgroundColor = [UIColor whiteColor];
    searchWrap.layer.cornerRadius = 22;
    [self.view addSubview:searchWrap];

    UILabel *mag = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, 24, 44)];
    mag.text = @"🔍";
    mag.font = [UIFont systemFontOfSize:15];
    [searchWrap addSubview:mag];

    self.searchField = [[UITextField alloc] initWithFrame:CGRectMake(42, 0, w - 90, 44)];
    self.searchField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.searchField.placeholder = @"Também preciso de ...";
    self.searchField.font = [UIFont systemFontOfSize:15];
    self.searchField.textColor = ColorFromHex(0x263238);
    self.searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.searchField.returnKeyType = UIReturnKeyDone;
    self.searchField.delegate = self;
    [self.searchField addTarget:self action:@selector(filterCatalog) forControlEvents:UIControlEventEditingChanged];
    [searchWrap addSubview:self.searchField];

    // Summary bar: Total Gasto (purchased) vs Estipulado (sum of all items * product price)
    UIView *summaryCard = [[UIView alloc] initWithFrame:CGRectMake(16, 64, w - 32, 54)];
    summaryCard.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    summaryCard.backgroundColor = BringSurface();
    summaryCard.layer.cornerRadius = 12;
    summaryCard.layer.borderWidth = 1.0;
    summaryCard.layer.borderColor = BringBorder().CGColor;
    [self.view addSubview:summaryCard];

    CGFloat halfW = (w - 32) / 2.0;
    UILabel *spentTitle = [[UILabel alloc] initWithFrame:CGRectMake(12, 6, halfW - 18, 14)];
    spentTitle.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleRightMargin;
    spentTitle.text = @"TOTAL GASTO";
    spentTitle.font = [UIFont boldSystemFontOfSize:10];
    spentTitle.textColor = BringMuted();
    [summaryCard addSubview:spentTitle];

    self.spentLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 22, halfW - 18, 24)];
    self.spentLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleRightMargin;
    self.spentLbl.text = @"R$ 0.00";
    self.spentLbl.font = [UIFont boldSystemFontOfSize:18];
    self.spentLbl.textColor = BringAccent();
    [summaryCard addSubview:self.spentLbl];

    UIView *div = [[UIView alloc] initWithFrame:CGRectMake(halfW, 10, 1, 34)];
    div.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    div.backgroundColor = BringBorder();
    [summaryCard addSubview:div];

    UILabel *estTitle = [[UILabel alloc] initWithFrame:CGRectMake(halfW + 12, 6, halfW - 24, 14)];
    estTitle.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin;
    estTitle.text = @"ESTIPULADO";
    estTitle.font = [UIFont boldSystemFontOfSize:10];
    estTitle.textColor = BringMuted();
    [summaryCard addSubview:estTitle];

    self.estimatedLbl = [[UILabel alloc] initWithFrame:CGRectMake(halfW + 12, 22, halfW - 24, 24)];
    self.estimatedLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin;
    self.estimatedLbl.text = @"R$ 0.00";
    self.estimatedLbl.font = [UIFont boldSystemFontOfSize:18];
    self.estimatedLbl.textColor = BringInk();
    [summaryCard addSubview:self.estimatedLbl];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 12;
    layout.sectionInset = UIEdgeInsetsMake(6, 16, 16, 16);

    self.collectionView = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 126, w, self.view.bounds.size.height - 126) collectionViewLayout:layout];
    self.collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.collectionView.backgroundColor = BringBg();
    self.collectionView.alwaysBounceVertical = YES;
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    [self.collectionView registerClass:[BringTileCell class] forCellWithReuseIdentifier:@"BringTile"];
    [self.collectionView registerClass:[BringSectionHeader class] forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"BringHeader"];
    [self.view addSubview:self.collectionView];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = BringCoral();
    [self.refreshControl addTarget:self action:@selector(reloadAll) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refreshControl];

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    [self.collectionView addGestureRecognizer:lp];

    [self splitItems];
    [self reloadAll];
}

- (void)splitItems {
    self.pendingItems = [NSMutableArray array];
    self.purchasedItems = [NSMutableArray array];
    double spent = 0.0;
    double estimated = 0.0;
    for (id obj in SafeArr(self.listData[@"items"])) {
        NSDictionary *it = SafeDict(obj);
        double qty = [it[@"quantity"] doubleValue];
        double preco = [SafeDict(it[@"product"])[@"preco"] doubleValue];
        double lineTotal = qty * preco;
        estimated += lineTotal;
        if ([it[@"is_purchased"] boolValue]) {
            spent += lineTotal;
            [self.purchasedItems addObject:it];
        } else {
            [self.pendingItems addObject:it];
        }
    }
    self.spentLbl.text = [NSString stringWithFormat:@"R$ %.2f", spent];
    self.estimatedLbl.text = [NSString stringWithFormat:@"R$ %.2f", estimated];
    [self filterCatalog];
}

- (void)filterCatalog {
    NSString *q = [self.searchField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].lowercaseString;
    NSMutableSet *inPending = [NSMutableSet set];
    for (NSDictionary *it in self.pendingItems) {
        NSString *pid = SafeNumStr(it[@"product_id"] ?: SafeDict(it[@"product"])[@"id"]);
        if (pid.length > 0) [inPending addObject:pid];
    }
    NSMutableArray *res = [NSMutableArray array];
    for (id obj in self.allProducts) {
        NSDictionary *p = SafeDict(obj);
        NSString *pid = SafeNumStr(p[@"id"]);
        if ([inPending containsObject:pid]) continue;
        if (q.length == 0) {
            [res addObject:p];
        } else {
            NSString *n = SafeStr(p[@"nome"]).lowercaseString;
            NSString *m = SafeStr(p[@"marca"]).lowercaseString;
            NSString *t = SafeStr(p[@"tipo"]).lowercaseString;
            if ([n containsString:q] || [m containsString:q] || [t containsString:q]) {
                [res addObject:p];
            }
        }
    }
    self.filteredCatalog = res;
    [self.collectionView reloadData];
}

- (void)reloadAll {
    NSString *lid = SafeNumStr(self.listData[@"id"]);
    NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@", kHestiaBase, lid];
    [ServerAPI requestJSON:url method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (error) { [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription]; return; }
        NSDictionary *d = SafeDict(json);
        if (d.count > 0) {
            self.listData = d;
            [self splitItems];
        }
    }];
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (!error) {
            self.allProducts = SafeArr(json);
            [self filterCatalog];
        }
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    CGPoint pt = [gr locationInView:self.collectionView];
    NSIndexPath *ip = [self.collectionView indexPathForItemAtPoint:pt];
    if (!ip || ip.section == 2) return;

    NSDictionary *item = (ip.section == 0) ? SafeDict(self.pendingItems[ip.row]) : SafeDict(self.purchasedItems[ip.row]);
    NSDictionary *prod = SafeDict(item[@"product"]);
    NSString *name = SafeStr(item[@"name"]).length > 0 ? SafeStr(item[@"name"]) : SafeStr(prod[@"nome"]);
    NSString *curQty = SafeNumStr(item[@"quantity"]);
    NSString *curUnit = SafeStr(item[@"unit"]).length > 0 ? SafeStr(item[@"unit"]) : @"un";

    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:name
                                                                   message:[NSString stringWithFormat:@"Atual: %@ %@", curQty, curUnit]
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Editar Quantidade" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self promptEditItem:item name:name currentQty:curQty currentUnit:curUnit];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Excluir" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/items/%@", kHestiaBase, SafeNumStr(item[@"id"])];
        [ServerAPI requestJSON:url method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            else [self reloadAll];
        }];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];

    UICollectionViewCell *cell = [self.collectionView cellForItemAtIndexPath:ip];
    sheet.popoverPresentationController.sourceView = cell ?: self.collectionView;
    sheet.popoverPresentationController.sourceRect = cell ? cell.bounds : CGRectMake(pt.x, pt.y, 1, 1);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)promptEditItem:(NSDictionary *)item name:(NSString *)name currentQty:(NSString *)curQty currentUnit:(NSString *)curUnit {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:name message:@"Editar quantidade e unidade" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"Quantidade (ex: 2)";
        tf.text = curQty;
        tf.keyboardType = UIKeyboardTypeDecimalPad;
    }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"Unidade (ex: un, pct, kg)";
        tf.text = curUnit;
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Salvar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *qtyText = [ac.textFields[0].text stringByReplacingOccurrencesOfString:@"," withString:@"."];
        double qty = [qtyText doubleValue];
        if (qty <= 0) {
            [ServerAPI showAlertOn:self title:@"Atenção" message:@"Informe uma quantidade maior que zero."];
            return;
        }
        NSString *unit = ac.textFields[1].text.length > 0 ? ac.textFields[1].text : @"un";
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/items/%@", kHestiaBase, SafeNumStr(item[@"id"])];
        [ServerAPI requestJSON:url method:@"PUT" body:@{@"quantity": @(qty), @"unit": unit} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            else [self reloadAll];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)createAndAddProduct {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Novo Produto" message:@"Criar produto e adicionar à lista" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"Nome (ex: Leite Integral)";
        if (self.searchField.text.length > 0) tf.text = self.searchField.text;
    }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Marca (opcional)"; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Quantidade (ex: 1)"; tf.keyboardType = UIKeyboardTypeDecimalPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Unidade (ex: un, pct, kg)"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Criar e Adicionar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *nome = ac.textFields[0].text;
        if (nome.length == 0) return;
        NSString *marca = ac.textFields[1].text ?: @"";
        double qty = [ac.textFields[2].text doubleValue];
        if (qty <= 0) qty = 1.0;
        NSString *unit = ac.textFields[3].text.length > 0 ? ac.textFields[3].text : @"un";

        [ServerAPI postMultipart:[NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase]
                          fields:@{@"nome": nome, @"marca": marca, @"tipo": @"mercearia", @"preco": @"0"}
                      completion:^(id json, NSError *error) {
            if (error) { [ServerAPI showAlertOn:self title:@"Erro ao Criar Produto" message:error.localizedDescription]; return; }
            id pid = SafeDict(json)[@"id"];
            if (!pid) { [ServerAPI showAlertOn:self title:@"Erro" message:@"Produto criado sem ID."]; return; }
            NSString *lid = SafeNumStr(self.listData[@"id"]);
            NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@/items", kHestiaBase, lid];
            [ServerAPI requestJSON:url method:@"POST" body:@{@"product_id": pid, @"quantity": @(qty), @"unit": unit} completion:^(id j2, NSError *e2) {
                if (e2) [ServerAPI showAlertOn:self title:@"Erro ao Adicionar" message:e2.localizedDescription];
                else { self.searchField.text = @""; [self reloadAll]; }
            }];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)promptQtyAndAddProduct:(NSDictionary *)p {
    NSString *name = SafeStr(p[@"nome"]);
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:name message:@"Adicionar à lista" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = @"1"; tf.keyboardType = UIKeyboardTypeDecimalPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = @"un"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Adicionar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        double qty = [ac.textFields[0].text doubleValue];
        if (qty <= 0) qty = 1.0;
        NSString *unit = ac.textFields[1].text.length > 0 ? ac.textFields[1].text : @"un";
        NSString *lid = SafeNumStr(self.listData[@"id"]);
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@/items", kHestiaBase, lid];
        [ServerAPI requestJSON:url method:@"POST" body:@{@"product_id": p[@"id"], @"quantity": @(qty), @"unit": unit} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            else [self reloadAll];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

#pragma mark UICollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    return 3;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    if (section == 0) return self.pendingItems.count;
    if (section == 1) return self.purchasedItems.count;
    return self.filteredCatalog.count;
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)collectionView viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath {
    BringSectionHeader *hdr = [collectionView dequeueReusableSupplementaryViewOfKind:kind withReuseIdentifier:@"BringHeader" forIndexPath:indexPath];
    if (indexPath.section == 0) {
        hdr.titleLbl.text = [NSString stringWithFormat:@"PARA COMPRAR (%lu)  •  Toque para marcar, segure para editar/excluir", (unsigned long)self.pendingItems.count];
    } else if (indexPath.section == 1) {
        hdr.titleLbl.text = [NSString stringWithFormat:@"NO CARRINHO (%lu)", (unsigned long)self.purchasedItems.count];
    } else {
        hdr.titleLbl.text = [NSString stringWithFormat:@"ADICIONAR DO CATÁLOGO (%lu)", (unsigned long)self.filteredCatalog.count];
    }
    return hdr;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout referenceSizeForHeaderInSection:(NSInteger)section {
    if (section == 0 && self.pendingItems.count == 0) return CGSizeZero;
    if (section == 1 && self.purchasedItems.count == 0) return CGSizeZero;
    if (section == 2 && self.filteredCatalog.count == 0) return CGSizeZero;
    return CGSizeMake(collectionView.bounds.size.width, 32);
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = collectionView.bounds.size.width;
    NSInteger cols = (w >= 700) ? 5 : ((w >= 480) ? 4 : 3);
    CGFloat tileW = floor((w - 32 - (cols - 1) * 12) / cols);
    return CGSizeMake(tileW, tileW + 12);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    BringTileCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"BringTile" forIndexPath:indexPath];
    cell.progressBar.hidden = YES;
    cell.priceOverlayLbl.hidden = YES;
    cell.thumbView.image = nil;
    cell.thumbView.hidden = YES;
    cell.symbolLbl.hidden = NO;
    cell.tileView.alpha = 1.0;

    if (indexPath.section == 0 || indexPath.section == 1) {
        BOOL purchased = (indexPath.section == 1);
        NSDictionary *item = purchased ? SafeDict(self.purchasedItems[indexPath.row]) : SafeDict(self.pendingItems[indexPath.row]);
        NSDictionary *prod = SafeDict(item[@"product"]);
        NSString *name = SafeStr(item[@"name"]).length > 0 ? SafeStr(item[@"name"]) : SafeStr(prod[@"nome"]);
        NSString *qty = SafeNumStr(item[@"quantity"]);
        NSString *unit = SafeStr(item[@"unit"]);
        NSString *sector = SafeStr(item[@"sector"]).length > 0 ? SafeStr(item[@"sector"]) : SafeStr(prod[@"tipo"]);
        NSString *foto = FullPhotoURL(SafeStr(prod[@"foto"]));
        double lineTotal = [item[@"quantity"] doubleValue] * [prod[@"preco"] doubleValue];

        cell.tileView.backgroundColor = purchased ? BringTeal() : BringCoral();
        cell.tileView.alpha = purchased ? 0.78 : 1.0;
        cell.titleLbl.text = name;
        cell.subLbl.hidden = NO;
        cell.subLbl.text = SectorLabelForKey(sector);
        cell.badgeLbl.hidden = NO;
        cell.badgeLbl.text = [NSString stringWithFormat:@"%@ %@", qty, unit];
        if (lineTotal > 0) {
            cell.priceOverlayLbl.hidden = NO;
            cell.priceOverlayLbl.text = [NSString stringWithFormat:@"R$ %.2f", lineTotal];
        }
        cell.symbolLbl.text = purchased ? @"✓" : (name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"•");

        if (foto.length > 0 && !purchased) {
            NSInteger tag = (indexPath.section * 10000) + indexPath.row;
            cell.tag = tag;
            [ServerAPI loadImage:foto completion:^(UIImage *image) {
                if (image && cell.tag == tag) {
                    cell.thumbView.image = image;
                    cell.thumbView.hidden = NO;
                    cell.symbolLbl.hidden = YES;
                }
            }];
        }
    } else {
        NSDictionary *p = SafeDict(self.filteredCatalog[indexPath.row]);
        NSString *name = SafeStr(p[@"nome"]);
        NSString *foto = FullPhotoURL(SafeStr(p[@"foto"]));
        cell.tileView.backgroundColor = BringSurfaceAlt();
        cell.titleLbl.text = name;
        cell.subLbl.hidden = NO;
        cell.subLbl.text = SectorLabelForKey(SafeStr(p[@"tipo"]));
        cell.badgeLbl.hidden = NO;
        cell.badgeLbl.text = @"+";
        cell.symbolLbl.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"P";

        if (foto.length > 0) {
            NSInteger tag = 20000 + indexPath.row;
            cell.tag = tag;
            [ServerAPI loadImage:foto completion:^(UIImage *image) {
                if (image && cell.tag == tag) {
                    cell.thumbView.image = image;
                    cell.thumbView.hidden = NO;
                    cell.symbolLbl.hidden = YES;
                }
            }];
        }
    }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0 || indexPath.section == 1) {
        NSDictionary *item = (indexPath.section == 0) ? SafeDict(self.pendingItems[indexPath.row]) : SafeDict(self.purchasedItems[indexPath.row]);
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/items/%@/toggle", kHestiaBase, SafeNumStr(item[@"id"])];
        [ServerAPI requestJSON:url method:@"PATCH" body:nil completion:^(id json, NSError *error) {
            if (!error) [self reloadAll];
        }];
    } else {
        NSDictionary *p = SafeDict(self.filteredCatalog[indexPath.row]);
        [self promptQtyAndAddProduct:p];
    }
}

@end

#pragma mark - Shopping Lists (Bring! Lists Dashboard)

@interface HestiaListsVC : UIViewController <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) NSArray *lists;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@end

@implementation HestiaListsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Listas";
    self.view.backgroundColor = BringBg();
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createList)];

    CGFloat w = self.view.bounds.size.width;
    UIView *actionBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 68)];
    actionBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    actionBar.backgroundColor = BringBg();
    [self.view addSubview:actionBar];

    CGFloat bw = (w - 52) / 3.0;
    UIButton *newBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    newBtn.frame = CGRectMake(16, 14, bw, 42);
    newBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleRightMargin;
    newBtn.backgroundColor = BringCoral();
    newBtn.layer.cornerRadius = 12;
    newBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [newBtn setTitle:@"+ Nova Lista" forState:UIControlStateNormal];
    [newBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [newBtn addTarget:self action:@selector(createList) forControlEvents:UIControlEventTouchUpInside];
    [actionBar addSubview:newBtn];

    UIButton *aiBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    aiBtn.frame = CGRectMake(26 + bw, 14, bw, 42);
    aiBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    aiBtn.backgroundColor = BringAccent();
    aiBtn.layer.cornerRadius = 12;
    aiBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [aiBtn setTitle:@"✨ Lista com IA" forState:UIControlStateNormal];
    [aiBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [aiBtn addTarget:self action:@selector(quickAI) forControlEvents:UIControlEventTouchUpInside];
    [actionBar addSubview:aiBtn];

    UIButton *panBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    panBtn.frame = CGRectMake(36 + bw * 2, 14, bw, 42);
    panBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin;
    panBtn.backgroundColor = BringSurfaceAlt();
    panBtn.layer.cornerRadius = 12;
    panBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [panBtn setTitle:@"Da Despensa" forState:UIControlStateNormal];
    [panBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [panBtn addTarget:self action:@selector(quickPantry) forControlEvents:UIControlEventTouchUpInside];
    [actionBar addSubview:panBtn];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 12;
    layout.sectionInset = UIEdgeInsetsMake(8, 16, 16, 16);

    self.collectionView = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 68, w, self.view.bounds.size.height - 68) collectionViewLayout:layout];
    self.collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.collectionView.backgroundColor = BringBg();
    self.collectionView.alwaysBounceVertical = YES;
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    [self.collectionView registerClass:[BringTileCell class] forCellWithReuseIdentifier:@"ListTile"];
    [self.view addSubview:self.collectionView];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = BringCoral();
    [self.refreshControl addTarget:self action:@selector(loadLists) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refreshControl];

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    [self.collectionView addGestureRecognizer:lp];

    [self loadLists];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadLists];
}

- (void)loadLists {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/shopping-lists", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.lists = SafeArr(json); [self.collectionView reloadData]; }
    }];
}

- (void)quickAI {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Hestia IA" message:@"Descreva o que deseja preparar ou comprar:" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Ex: Café da manhã saudável"; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Nº de pessoas (ex: 2)"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Gerar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *p = ac.textFields[0].text;
        if (p.length == 0) return;
        NSInteger ppl = [ac.textFields[1].text integerValue];
        if (ppl <= 0) ppl = 1;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/ai/generate-list", kHestiaBase] method:@"POST" body:@{@"theme": p, @"people_count": @(ppl)} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro IA" message:error.localizedDescription];
            else { [ServerAPI showAlertOn:self title:@"Hestia IA" message:@"Lista gerada com sucesso!"]; [self loadLists]; }
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)quickPantry {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry/generate-list", kHestiaBase] method:@"POST" body:@{} completion:^(id json, NSError *error) {
        if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        else { [ServerAPI showAlertOn:self title:@"Hestia" message:@"Lista gerada a partir da despensa!"]; [self loadLists]; }
    }];
}

- (void)createList {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Nova Lista" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Nome da lista"; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Descrição"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Criar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *name = ac.textFields[0].text;
        if (name.length == 0) return;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/shopping-lists", kHestiaBase] method:@"POST" body:@{@"name": name, @"description": ac.textFields[1].text ?: @""} completion:^(id json, NSError *error) {
            if (!error) [self loadLists];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    CGPoint pt = [gr locationInView:self.collectionView];
    NSIndexPath *ip = [self.collectionView indexPathForItemAtPoint:pt];
    if (!ip) return;
    NSDictionary *list = SafeDict(self.lists[ip.row]);
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:SafeStr(list[@"name"]) message:@"Excluir esta lista de compras?" preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Excluir" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@", kHestiaBase, SafeNumStr(list[@"id"])];
        [ServerAPI requestJSON:url method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadLists];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.lists.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = collectionView.bounds.size.width;
    NSInteger cols = (w >= 700) ? 4 : ((w >= 480) ? 3 : 2);
    CGFloat tileW = floor((w - 32 - (cols - 1) * 12) / cols);
    return CGSizeMake(tileW, tileW * 0.85);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    BringTileCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"ListTile" forIndexPath:indexPath];
    NSDictionary *list = SafeDict(self.lists[indexPath.row]);
    NSArray *items = SafeArr(list[@"items"]);
    NSInteger doneCount = 0;
    double spent = 0.0;
    double estimated = 0.0;
    for (NSDictionary *it in items) {
        NSDictionary *d = SafeDict(it);
        double lineTotal = [d[@"quantity"] doubleValue] * [SafeDict(d[@"product"])[@"preco"] doubleValue];
        estimated += lineTotal;
        if ([d[@"is_purchased"] boolValue]) {
            doneCount++;
            spent += lineTotal;
        }
    }
    NSString *name = SafeStr(list[@"name"]);
    BOOL allDone = (items.count > 0 && doneCount == (NSInteger)items.count);
    cell.tileView.backgroundColor = allDone ? BringTeal() : (items.count > 0 ? BringCoral() : BringSurfaceAlt());
    cell.thumbView.hidden = YES;
    cell.symbolLbl.hidden = NO;
    cell.symbolLbl.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"L";
    cell.titleLbl.text = name;
    cell.subLbl.hidden = NO;
    cell.subLbl.text = estimated > 0
        ? [NSString stringWithFormat:@"Gasto: R$ %.2f • Est: R$ %.2f", spent, estimated]
        : (SafeStr(list[@"description"]).length > 0 ? SafeStr(list[@"description"]) : @"Lista de compras");
    cell.badgeLbl.hidden = NO;
    cell.badgeLbl.text = [NSString stringWithFormat:@"%ld/%lu", (long)doneCount, (unsigned long)items.count];
    cell.progressBar.hidden = NO;
    cell.progressBar.progress = items.count > 0 ? ((float)doneCount / (float)items.count) : 0.0f;
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    HestiaListDetailVC *vc = [[HestiaListDetailVC alloc] init];
    vc.listData = SafeDict(self.lists[indexPath.row]);
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - Product Form (Bring! Dark Slate Style with Photo Picker)

@interface HestiaProductFormVC : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) NSDictionary *existingProduct;
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) UIImageView *photoView;
@property (nonatomic, strong) UIImage *selectedImage;
@property (nonatomic, strong) UITextField *nomeField;
@property (nonatomic, strong) UITextField *marcaField;
@property (nonatomic, strong) UIButton *tipoBtn;
@property (nonatomic, copy) NSString *selectedTipo;
@property (nonatomic, strong) UITextField *descField;
@property (nonatomic, strong) UITextField *precoField;
@end

@implementation HestiaProductFormVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = BringBg();
    self.title = self.existingProduct ? @"Editar Produto" : @"Novo Produto";

    CGFloat w = self.view.bounds.size.width;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    self.photoView = [[UIImageView alloc] initWithFrame:CGRectMake((w - 120) / 2.0, 20, 120, 120)];
    self.photoView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    self.photoView.backgroundColor = BringSurface();
    self.photoView.contentMode = UIViewContentModeScaleAspectFill;
    self.photoView.clipsToBounds = YES;
    self.photoView.layer.cornerRadius = 16;
    self.photoView.layer.borderWidth = 1.5;
    self.photoView.layer.borderColor = BringBorder().CGColor;
    [scroll addSubview:self.photoView];

    UIButton *camBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    camBtn.frame = CGRectMake((w - 280) / 2.0, 152, 134, 38);
    camBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    camBtn.backgroundColor = BringCoral();
    camBtn.layer.cornerRadius = 12;
    camBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [camBtn setTitle:@"📷 Câmera" forState:UIControlStateNormal];
    [camBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [camBtn addTarget:self action:@selector(pickFromCamera) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:camBtn];

    UIButton *libBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    libBtn.frame = CGRectMake((w - 280) / 2.0 + 146, 152, 134, 38);
    libBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    libBtn.backgroundColor = BringTeal();
    libBtn.layer.cornerRadius = 12;
    libBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [libBtn setTitle:@"🖼 Galeria" forState:UIControlStateNormal];
    [libBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [libBtn addTarget:self action:@selector(pickFromLibrary) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:libBtn];

    UITextField *(^makeField)(CGFloat, NSString *) = ^UITextField *(CGFloat y, NSString *ph) {
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(24, y, w - 48, 46)];
        tf.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        tf.backgroundColor = BringSurface();
        tf.textColor = BringInk();
        tf.layer.cornerRadius = 12;
        tf.layer.borderWidth = 1.0;
        tf.layer.borderColor = BringBorder().CGColor;
        tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 46)];
        tf.leftViewMode = UITextFieldViewModeAlways;
        tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:ph attributes:@{NSForegroundColorAttributeName: BringMuted()}];
        [scroll addSubview:tf];
        return tf;
    };

    self.selectedTipo = @"mercearia";
    self.nomeField  = makeField(208, @"Nome do produto (obrigatório)");
    self.marcaField = makeField(264, @"Marca (opcional)");

    self.tipoBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.tipoBtn.frame = CGRectMake(24, 320, w - 48, 46);
    self.tipoBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.tipoBtn.backgroundColor = BringSurface();
    self.tipoBtn.layer.cornerRadius = 12;
    self.tipoBtn.layer.borderWidth = 1.0;
    self.tipoBtn.layer.borderColor = BringBorder().CGColor;
    self.tipoBtn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.tipoBtn.contentEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 14);
    self.tipoBtn.titleLabel.font = [UIFont systemFontOfSize:16];
    [self.tipoBtn setTitleColor:BringInk() forState:UIControlStateNormal];
    [self.tipoBtn addTarget:self action:@selector(pickSector) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:self.tipoBtn];

    self.descField  = makeField(376, @"Descrição (opcional)");
    self.precoField = makeField(432, @"Preço (ex: 12.90)");
    self.precoField.keyboardType = UIKeyboardTypeDecimalPad;

    if (self.existingProduct) {
        self.nomeField.text  = SafeStr(self.existingProduct[@"nome"]);
        self.marcaField.text = SafeStr(self.existingProduct[@"marca"]);
        NSString *t = SafeStr(self.existingProduct[@"tipo"]);
        if (t.length > 0) self.selectedTipo = t;
        self.descField.text  = SafeStr(self.existingProduct[@"descricao"]);
        self.precoField.text = SafeNumStr(self.existingProduct[@"preco"]);
        NSString *fullURL = FullPhotoURL(SafeStr(self.existingProduct[@"foto"]));
        if (fullURL.length > 0) {
            [ServerAPI loadImage:fullURL completion:^(UIImage *image) {
                if (image) self.photoView.image = image;
            }];
        }
    }
    [self updateSectorButtonTitle];

    UIButton *saveBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    saveBtn.frame = CGRectMake(24, 496, w - 48, 50);
    saveBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    saveBtn.backgroundColor = BringCoral();
    saveBtn.layer.cornerRadius = 14;
    saveBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [saveBtn setTitle:@"Salvar Produto" forState:UIControlStateNormal];
    [saveBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [saveBtn addTarget:self action:@selector(saveProduct) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:saveBtn];

    scroll.contentSize = CGSizeMake(w, 576);
}

- (void)pickFromCamera {
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
        [ServerAPI showAlertOn:self title:@"Câmera" message:@"Câmera não disponível."];
        return;
    }
    UIImagePickerController *pk = [[UIImagePickerController alloc] init];
    pk.sourceType = UIImagePickerControllerSourceTypeCamera;
    pk.delegate = self;
    [self presentViewController:pk animated:YES completion:nil];
}

- (void)pickFromLibrary {
    UIImagePickerController *pk = [[UIImagePickerController alloc] init];
    pk.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    pk.delegate = self;
    [self presentViewController:pk animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *img = info[UIImagePickerControllerOriginalImage];
    if (img) {
        self.selectedImage = img;
        self.photoView.image = img;
    }
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (NSArray *)sectorOptions {
    return @[
        @[@"hortifruti", @"Hortifruti"],
        @[@"mercearia",  @"Mercearia"],
        @[@"limpeza",    @"Limpeza"],
        @[@"congelados", @"Congelados"],
        @[@"padaria",    @"Padaria"],
        @[@"bebidas",    @"Bebidas"],
        @[@"higiene",    @"Higiene Pessoal"],
        @[@"laticinios", @"Laticínios"],
        @[@"carnes",     @"Carnes"],
        @[@"outros",     @"Outros"]
    ];
}

- (void)updateSectorButtonTitle {
    [self.tipoBtn setTitle:[NSString stringWithFormat:@"Setor: %@  ▾", SectorLabelForKey(self.selectedTipo)] forState:UIControlStateNormal];
}

- (void)pickSector {
    [self.view endEditing:YES];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Escolha o Setor" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSArray *opt in [self sectorOptions]) {
        [sheet addAction:[UIAlertAction actionWithTitle:opt[1] style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            self.selectedTipo = opt[0];
            [self updateSectorButtonTitle];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.tipoBtn;
    sheet.popoverPresentationController.sourceRect = self.tipoBtn.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)saveProduct {
    [self.view endEditing:YES];
    NSString *nome = self.nomeField.text;
    if (nome.length == 0) {
        [ServerAPI showAlertOn:self title:@"Atenção" message:@"Informe o nome do produto."];
        return;
    }
    double preco = [self.precoField.text doubleValue];
    NSDictionary *fields = @{
        @"nome": nome,
        @"marca": self.marcaField.text ?: @"",
        @"tipo": self.selectedTipo.length > 0 ? self.selectedTipo : @"mercearia",
        @"descricao": self.descField.text ?: @"",
        @"preco": [NSString stringWithFormat:@"%.2f", preco]
    };
    NSData *imgData = self.selectedImage ? UIImageJPEGRepresentation(self.selectedImage, 0.8) : nil;
    NSString *url = self.existingProduct
        ? [NSString stringWithFormat:@"%@/api/v1/products/%@", kHestiaBase, SafeNumStr(self.existingProduct[@"id"])]
        : [NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase];
    NSString *method = self.existingProduct ? @"PUT" : @"POST";

    self.navigationItem.prompt = @"Salvando produto...";
    [ServerAPI sendMultipart:url method:method fields:fields fileData:imgData fileField:@"foto" fileName:@"produto.jpg" mimeType:@"image/jpeg" completion:^(id json, NSError *error) {
        self.navigationItem.prompt = nil;
        if (error) {
            [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        } else {
            if (self.onSaved) self.onSaved();
            [self.navigationController popViewControllerAnimated:YES];
        }
    }];
}

@end

#pragma mark - Products Catalog (Bring! Tile Grid)

@interface HestiaProductsVC : UIViewController <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UITextFieldDelegate>
@property (nonatomic, strong) NSArray *products;
@property (nonatomic, strong) NSArray *filtered;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@end

@implementation HestiaProductsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Produtos";
    self.view.backgroundColor = BringBg();
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addProduct)];

    CGFloat w = self.view.bounds.size.width;
    UIView *searchWrap = [[UIView alloc] initWithFrame:CGRectMake(16, 12, w - 32, 44)];
    searchWrap.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    searchWrap.backgroundColor = [UIColor whiteColor];
    searchWrap.layer.cornerRadius = 22;
    [self.view addSubview:searchWrap];

    UILabel *mag = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, 24, 44)];
    mag.text = @"🔍";
    mag.font = [UIFont systemFontOfSize:15];
    [searchWrap addSubview:mag];

    self.searchField = [[UITextField alloc] initWithFrame:CGRectMake(42, 0, w - 90, 44)];
    self.searchField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.searchField.placeholder = @"Buscar produto ou setor...";
    self.searchField.font = [UIFont systemFontOfSize:15];
    self.searchField.textColor = ColorFromHex(0x263238);
    self.searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.searchField.returnKeyType = UIReturnKeyDone;
    self.searchField.delegate = self;
    [self.searchField addTarget:self action:@selector(applyFilter) forControlEvents:UIControlEventEditingChanged];
    [searchWrap addSubview:self.searchField];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 12;
    layout.sectionInset = UIEdgeInsetsMake(8, 16, 16, 16);

    self.collectionView = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 68, w, self.view.bounds.size.height - 68) collectionViewLayout:layout];
    self.collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.collectionView.backgroundColor = BringBg();
    self.collectionView.alwaysBounceVertical = YES;
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    [self.collectionView registerClass:[BringTileCell class] forCellWithReuseIdentifier:@"ProdTile"];
    [self.view addSubview:self.collectionView];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = BringTeal();
    [self.refreshControl addTarget:self action:@selector(loadProducts) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refreshControl];

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    [self.collectionView addGestureRecognizer:lp];

    [self loadProducts];
}

- (void)loadProducts {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.products = SafeArr(json); [self applyFilter]; }
    }];
}

- (void)applyFilter {
    NSString *q = [self.searchField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].lowercaseString;
    if (q.length == 0) {
        self.filtered = self.products;
    } else {
        NSMutableArray *res = [NSMutableArray array];
        for (id obj in self.products) {
            NSDictionary *p = SafeDict(obj);
            if ([SafeStr(p[@"nome"]).lowercaseString containsString:q] ||
                [SafeStr(p[@"marca"]).lowercaseString containsString:q] ||
                [SafeStr(p[@"tipo"]).lowercaseString containsString:q]) {
                [res addObject:p];
            }
        }
        self.filtered = res;
    }
    [self.collectionView reloadData];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (void)addProduct {
    HestiaProductFormVC *vc = [[HestiaProductFormVC alloc] init];
    vc.onSaved = ^{ [self loadProducts]; };
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    CGPoint pt = [gr locationInView:self.collectionView];
    NSIndexPath *ip = [self.collectionView indexPathForItemAtPoint:pt];
    if (!ip) return;
    NSDictionary *p = SafeDict(self.filtered[ip.row]);
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:SafeStr(p[@"nome"]) message:@"Excluir este produto do catálogo?" preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Excluir" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products/%@", kHestiaBase, SafeNumStr(p[@"id"])] method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadProducts];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.filtered.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = collectionView.bounds.size.width;
    NSInteger cols = (w >= 700) ? 5 : ((w >= 480) ? 4 : 3);
    CGFloat tileW = floor((w - 32 - (cols - 1) * 12) / cols);
    return CGSizeMake(tileW, tileW + 12);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    BringTileCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"ProdTile" forIndexPath:indexPath];
    NSDictionary *p = SafeDict(self.filtered[indexPath.row]);
    NSString *nome = SafeStr(p[@"nome"]);
    NSString *foto = FullPhotoURL(SafeStr(p[@"foto"]));
    double preco = [p[@"preco"] doubleValue];

    cell.tileView.backgroundColor = BringTeal();
    cell.progressBar.hidden = YES;
    cell.thumbView.image = nil;
    cell.thumbView.hidden = YES;
    cell.symbolLbl.hidden = NO;
    cell.symbolLbl.text = nome.length > 0 ? [[nome substringToIndex:1] uppercaseString] : @"P";

    if (foto.length > 0) {
        cell.tag = indexPath.row;
        [ServerAPI loadImage:foto completion:^(UIImage *image) {
            if (image && cell.tag == indexPath.row) {
                cell.thumbView.image = image;
                cell.thumbView.hidden = NO;
                cell.symbolLbl.hidden = YES;
            }
        }];
    }

    cell.titleLbl.text = nome;
    cell.subLbl.hidden = NO;
    cell.subLbl.text = SectorLabelForKey(SafeStr(p[@"tipo"]));
    cell.badgeLbl.hidden = NO;
    cell.badgeLbl.text = preco > 0 ? [NSString stringWithFormat:@"R$ %.2f", preco] : @"Produto";
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    HestiaProductFormVC *vc = [[HestiaProductFormVC alloc] init];
    vc.existingProduct = SafeDict(self.filtered[indexPath.row]);
    vc.onSaved = ^{ [self loadProducts]; };
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - Pantry (Bring! Coral = Em Falta, Teal = Em Estoque)

@interface HestiaPantryVC : UIViewController <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) NSArray *pantryItems;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@end

@implementation HestiaPantryVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Despensa";
    self.view.backgroundColor = BringBg();

    UIBarButtonItem *addBtn = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addPantryItem)];
    UIBarButtonItem *genBtn = [[UIBarButtonItem alloc] initWithTitle:@"Gerar Lista" style:UIBarButtonItemStylePlain target:self action:@selector(generateFromPantry)];
    self.navigationItem.rightBarButtonItems = @[addBtn, genBtn];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.minimumInteritemSpacing = 12;
    layout.minimumLineSpacing = 12;
    layout.sectionInset = UIEdgeInsetsMake(12, 16, 16, 16);

    self.collectionView = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:layout];
    self.collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.collectionView.backgroundColor = BringBg();
    self.collectionView.alwaysBounceVertical = YES;
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    [self.collectionView registerClass:[BringTileCell class] forCellWithReuseIdentifier:@"PantryTile"];
    [self.view addSubview:self.collectionView];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = BringCoral();
    [self.refreshControl addTarget:self action:@selector(loadPantry) forControlEvents:UIControlEventValueChanged];
    [self.collectionView addSubview:self.refreshControl];

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    [self.collectionView addGestureRecognizer:lp];

    [self loadPantry];
}

- (void)loadPantry {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.pantryItems = SafeArr(json); [self.collectionView reloadData]; }
    }];
}

- (void)addPantryItem {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (error) { [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription]; return; }
        NSArray *prods = SafeArr(json);
        if (prods.count == 0) {
            [ServerAPI showAlertOn:self title:@"Despensa" message:@"Cadastre um produto na aba Produtos primeiro."];
            return;
        }
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Adicionar à Despensa" message:@"Escolha o produto:" preferredStyle:UIAlertControllerStyleActionSheet];
        NSInteger limit = MIN((NSInteger)prods.count, 15);
        for (NSInteger i = 0; i < limit; i++) {
            NSDictionary *p = SafeDict(prods[i]);
            [sheet addAction:[UIAlertAction actionWithTitle:SafeStr(p[@"nome"]) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                [self promptPantryQtyForProduct:p];
            }]];
        }
        [sheet addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
        sheet.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItems.firstObject;
        [self presentViewController:sheet animated:YES completion:nil];
    }];
}

- (void)promptPantryQtyForProduct:(NSDictionary *)p {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:SafeStr(p[@"nome"]) message:@"Quantidades na despensa" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Quantidade atual (ex: 1)"; tf.keyboardType = UIKeyboardTypeDecimalPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Quantidade ideal (ex: 2)"; tf.keyboardType = UIKeyboardTypeDecimalPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Unidade (ex: un, kg, pct)"; tf.text = @"un"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Salvar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        double cur = [ac.textFields[0].text doubleValue];
        double ideal = [ac.textFields[1].text doubleValue];
        if (ideal <= 0) ideal = 1.0;
        NSString *unit = ac.textFields[2].text.length > 0 ? ac.textFields[2].text : @"un";
        NSDictionary *body = @{@"product_id": p[@"id"], @"current_quantity": @(cur), @"ideal_quantity": @(ideal), @"unit": unit};
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry", kHestiaBase] method:@"POST" body:body completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            else [self loadPantry];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)generateFromPantry {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry/generate-list", kHestiaBase] method:@"POST" body:@{} completion:^(id json, NSError *error) {
        if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        else [ServerAPI showAlertOn:self title:@"Hestia" message:@"Lista de compras gerada a partir da despensa!"];
    }];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    CGPoint pt = [gr locationInView:self.collectionView];
    NSIndexPath *ip = [self.collectionView indexPathForItemAtPoint:pt];
    if (!ip) return;
    NSDictionary *item = SafeDict(self.pantryItems[ip.row]);
    NSDictionary *prod = SafeDict(item[@"product"]);
    NSString *name = SafeStr(prod[@"nome"]).length > 0 ? SafeStr(prod[@"nome"]) : SafeStr(item[@"name"]);
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:name message:@"Remover item da despensa?" preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Remover" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry/%@", kHestiaBase, SafeNumStr(item[@"id"])] method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadPantry];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.pantryItems.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = collectionView.bounds.size.width;
    NSInteger cols = (w >= 700) ? 5 : ((w >= 480) ? 4 : 3);
    CGFloat tileW = floor((w - 32 - (cols - 1) * 12) / cols);
    return CGSizeMake(tileW, tileW + 12);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    BringTileCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"PantryTile" forIndexPath:indexPath];
    NSDictionary *item = SafeDict(self.pantryItems[indexPath.row]);
    NSDictionary *prod = SafeDict(item[@"product"]);
    NSString *name = SafeStr(prod[@"nome"]).length > 0 ? SafeStr(prod[@"nome"]) : SafeStr(item[@"name"]);
    NSString *foto = FullPhotoURL(SafeStr(prod[@"foto"]));
    double cur = [item[@"current_quantity"] ?: item[@"quantity"] doubleValue];
    double ideal = [item[@"ideal_quantity"] ?: @"1" doubleValue];
    BOOL low = (cur < ideal);

    cell.tileView.backgroundColor = low ? BringCoral() : BringTeal();
    cell.progressBar.hidden = YES;
    cell.thumbView.image = nil;
    cell.thumbView.hidden = YES;
    cell.symbolLbl.hidden = NO;
    cell.symbolLbl.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"D";

    if (foto.length > 0) {
        cell.tag = indexPath.row;
        [ServerAPI loadImage:foto completion:^(UIImage *image) {
            if (image && cell.tag == indexPath.row) {
                cell.thumbView.image = image;
                cell.thumbView.hidden = NO;
                cell.symbolLbl.hidden = YES;
            }
        }];
    }

    cell.titleLbl.text = name;
    cell.subLbl.hidden = NO;
    cell.subLbl.text = [NSString stringWithFormat:@"Ideal: %@ %@", SafeNumStr(item[@"ideal_quantity"] ?: @"1"), SafeStr(item[@"unit"])];
    cell.badgeLbl.hidden = NO;
    cell.badgeLbl.text = [NSString stringWithFormat:@"%@ %@", SafeNumStr(item[@"current_quantity"] ?: item[@"quantity"]), SafeStr(item[@"unit"])];
    return cell;
}

@end

#pragma mark - Recipe Form & Recipes

@interface HestiaRecipeFormVC : UIViewController
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) UITextField *titleField;
@property (nonatomic, strong) UITextField *descField;
@property (nonatomic, strong) UITextField *timeField;
@property (nonatomic, strong) UITextField *imgField;
@property (nonatomic, strong) UITextField *srcField;
@property (nonatomic, strong) UILabel *ingCountLbl;
@property (nonatomic, strong) NSMutableArray *selectedIngredients;
@property (nonatomic, strong) UITextView *instView;
@end

@implementation HestiaRecipeFormVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = BringBg();
    self.title = @"Nova Receita";

    CGFloat w = self.view.bounds.size.width;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    UITextField *(^makeField)(CGFloat, NSString *) = ^UITextField *(CGFloat y, NSString *ph) {
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(24, y, w - 48, 44)];
        tf.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        tf.backgroundColor = BringSurface();
        tf.textColor = BringInk();
        tf.layer.cornerRadius = 12;
        tf.layer.borderWidth = 1.0;
        tf.layer.borderColor = BringBorder().CGColor;
        tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 44)];
        tf.leftViewMode = UITextFieldViewModeAlways;
        tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:ph attributes:@{NSForegroundColorAttributeName: BringMuted()}];
        [scroll addSubview:tf];
        return tf;
    };

    self.selectedIngredients = [NSMutableArray array];
    self.titleField = makeField(20,  @"Título da receita (obrigatório)");
    self.descField  = makeField(74,  @"Descrição curta");
    self.timeField  = makeField(128, @"Tempo de preparo (ex: 30 min)");
    self.imgField   = makeField(182, @"URL da imagem (opcional)");
    self.srcField   = makeField(236, @"URL da fonte (opcional)");

    UIButton *addIngBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    addIngBtn.frame = CGRectMake(24, 290, w - 48, 42);
    addIngBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    addIngBtn.backgroundColor = BringTeal();
    addIngBtn.layer.cornerRadius = 12;
    addIngBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [addIngBtn setTitle:@"+ Adicionar Produto como Ingrediente" forState:UIControlStateNormal];
    [addIngBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [addIngBtn addTarget:self action:@selector(pickIngredient) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:addIngBtn];

    self.ingCountLbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 336, w - 48, 18)];
    self.ingCountLbl.font = [UIFont systemFontOfSize:12];
    self.ingCountLbl.textColor = BringMuted();
    self.ingCountLbl.text = @"Ingredientes selecionados: 0";
    [scroll addSubview:self.ingCountLbl];

    UILabel *instLbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 358, w - 48, 20)];
    instLbl.text = @"Modo de preparo:";
    instLbl.font = [UIFont boldSystemFontOfSize:13];
    instLbl.textColor = BringMuted();
    [scroll addSubview:instLbl];

    self.instView = [[UITextView alloc] initWithFrame:CGRectMake(24, 382, w - 48, 120)];
    self.instView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.instView.backgroundColor = BringSurface();
    self.instView.textColor = BringInk();
    self.instView.font = [UIFont systemFontOfSize:15];
    self.instView.layer.cornerRadius = 12;
    self.instView.layer.borderWidth = 1.0;
    self.instView.layer.borderColor = BringBorder().CGColor;
    [scroll addSubview:self.instView];

    UIButton *saveBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    saveBtn.frame = CGRectMake(24, 518, w - 48, 50);
    saveBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    saveBtn.backgroundColor = BringCoral();
    saveBtn.layer.cornerRadius = 14;
    saveBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [saveBtn setTitle:@"Salvar Receita" forState:UIControlStateNormal];
    [saveBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [saveBtn addTarget:self action:@selector(saveRecipe) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:saveBtn];

    scroll.contentSize = CGSizeMake(w, 596);
}

- (void)pickIngredient {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (error) { [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription]; return; }
        NSArray *prods = SafeArr(json);
        if (prods.count == 0) { [ServerAPI showAlertOn:self title:@"Ingredientes" message:@"Cadastre um produto primeiro."]; return; }
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Selecionar Ingrediente" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
        NSInteger limit = MIN((NSInteger)prods.count, 15);
        for (NSInteger i = 0; i < limit; i++) {
            NSDictionary *p = SafeDict(prods[i]);
            [sheet addAction:[UIAlertAction actionWithTitle:SafeStr(p[@"nome"]) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                [self.selectedIngredients addObject:@{@"product_id": p[@"id"], @"name": SafeStr(p[@"nome"]), @"quantity": @(1.0), @"unit": @"un"}];
                self.ingCountLbl.text = [NSString stringWithFormat:@"Ingredientes selecionados: %lu", (unsigned long)self.selectedIngredients.count];
            }]];
        }
        [sheet addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
        sheet.popoverPresentationController.sourceView = self.ingCountLbl;
        sheet.popoverPresentationController.sourceRect = self.ingCountLbl.bounds;
        [self presentViewController:sheet animated:YES completion:nil];
    }];
}

- (void)saveRecipe {
    [self.view endEditing:YES];
    NSString *t = self.titleField.text;
    if (t.length == 0) { [ServerAPI showAlertOn:self title:@"Atenção" message:@"Informe o título da receita."]; return; }
    NSMutableDictionary *body = [@{@"title": t, @"ingredients": self.selectedIngredients ?: @[]} mutableCopy];
    if (self.descField.text.length > 0) body[@"description"] = self.descField.text;
    if (self.timeField.text.length > 0) body[@"cooking_time"] = self.timeField.text;
    if (self.imgField.text.length > 0)  body[@"image_url"] = self.imgField.text;
    if (self.srcField.text.length > 0)  body[@"source_url"] = self.srcField.text;
    if (self.instView.text.length > 0)  body[@"instructions"] = self.instView.text;

    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/recipes", kHestiaBase] method:@"POST" body:body completion:^(id json, NSError *error) {
        if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
        else {
            if (self.onSaved) self.onSaved();
            [self.navigationController popViewControllerAnimated:YES];
        }
    }];
}

@end

@interface HestiaRecipesVC : UITableViewController
@property (nonatomic, strong) NSArray *recipes;
@end

@implementation HestiaRecipesVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Receitas & IA";
    self.tableView.backgroundColor = BringBg();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 76;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addRecipe)];

    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 74)];
    UIButton *aiBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    aiBtn.frame = CGRectMake(16, 12, self.view.bounds.size.width - 32, 50);
    aiBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    aiBtn.backgroundColor = BringCoral();
    aiBtn.layer.cornerRadius = 14;
    aiBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [aiBtn setTitle:@"✨ Gerar Lista Inteligente com Hestia IA" forState:UIControlStateNormal];
    [aiBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [aiBtn addTarget:self action:@selector(askAIList) forControlEvents:UIControlEventTouchUpInside];
    [hdr addSubview:aiBtn];
    self.tableView.tableHeaderView = hdr;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = BringCoral();
    [self.refreshControl addTarget:self action:@selector(loadRecipes) forControlEvents:UIControlEventValueChanged];
    [self loadRecipes];
}

- (void)loadRecipes {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/recipes", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.recipes = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (void)addRecipe {
    HestiaRecipeFormVC *vc = [[HestiaRecipeFormVC alloc] init];
    vc.onSaved = ^{ [self loadRecipes]; };
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)askAIList {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Hestia IA" message:@"Descreva a refeição ou ocasião:" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Ex: Jantar italiano para 4 pessoas"; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Nº de pessoas (ex: 4)"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Gerar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *prompt = ac.textFields[0].text;
        if (prompt.length == 0) return;
        NSInteger ppl = [ac.textFields[1].text integerValue];
        if (ppl <= 0) ppl = 1;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/ai/generate-list", kHestiaBase] method:@"POST" body:@{@"theme": prompt, @"people_count": @(ppl)} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro IA" message:error.localizedDescription];
            else [ServerAPI showAlertOn:self title:@"Lista Gerada" message:[json description]];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.recipes.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HRecipeCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HRecipeCell"];
    NSDictionary *r = SafeDict(self.recipes[indexPath.row]);
    cell.accentBadge.backgroundColor = BringTeal();
    cell.badgeLabel.textColor = [UIColor whiteColor];
    cell.badgeLabel.text = @"★";
    cell.titleLbl.text = SafeStr(r[@"title"] ?: r[@"name"]);
    cell.subLbl.text = SafeStr(r[@"description"] ?: r[@"category"]);
    cell.pillLbl.text = SafeStr(r[@"cooking_time"]).length > 0 ? SafeStr(r[@"cooking_time"]) : @"Receita";
    cell.pillLbl.backgroundColor = BringSurfaceAlt();
    cell.pillLbl.textColor = BringAccent();
    return cell;
}

@end

#pragma mark - AppDelegate

@interface HestiaAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation HestiaAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    UINavigationController *nav1 = [[UINavigationController alloc] initWithRootViewController:[[HestiaListsVC alloc] init]];
    nav1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Listas" image:nil tag:0];
    [ServerAPI styleNavBar:nav1 barColor:BringBg() tintColor:BringCoral() titleColor:BringInk()];

    UINavigationController *nav2 = [[UINavigationController alloc] initWithRootViewController:[[HestiaProductsVC alloc] init]];
    nav2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Produtos" image:nil tag:1];
    [ServerAPI styleNavBar:nav2 barColor:BringBg() tintColor:BringTeal() titleColor:BringInk()];

    UINavigationController *nav3 = [[UINavigationController alloc] initWithRootViewController:[[HestiaPantryVC alloc] init]];
    nav3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Despensa" image:nil tag:2];
    [ServerAPI styleNavBar:nav3 barColor:BringBg() tintColor:BringCoral() titleColor:BringInk()];

    UINavigationController *nav4 = [[UINavigationController alloc] initWithRootViewController:[[HestiaRecipesVC alloc] initWithStyle:UITableViewStylePlain]];
    nav4.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Receitas & IA" image:nil tag:3];
    [ServerAPI styleNavBar:nav4 barColor:BringBg() tintColor:BringCoral() titleColor:BringInk()];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[nav1, nav2, nav3, nav4];
    tabs.tabBar.tintColor = BringCoral();
    tabs.tabBar.barTintColor = BringSurface();
    tabs.tabBar.translucent = NO;

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
