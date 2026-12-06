#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import "ServerAPI.h"

static NSString * const kHestiaBase = @"http://" SERVER_HOST ":8002";
// Verdo Grocery UI Kit Visual Identity
static inline UIColor *VerdoBg(void)       { return ColorFromHex(0xF8FAFC); } // Soft clean canvas
static inline UIColor *VerdoInk(void)      { return ColorFromHex(0x0F172A); } // Crisp dark ink
static inline UIColor *VerdoMuted(void)    { return ColorFromHex(0x64748B); } // Cool slate subtitle
static inline UIColor *VerdoGreen(void)    { return ColorFromHex(0x1CC96B); } // Verdo vibrant green
static inline UIColor *VerdoMintBg(void)   { return ColorFromHex(0xE8F9F0); } // Soft mint icon/pill bg
static inline UIColor *VerdoAmber(void)    { return ColorFromHex(0xFFB800); } // Verdo banner CTA gold
static inline UIColor *VerdoInputBg(void)  { return ColorFromHex(0xF1F5F9); } // Search/input pill bg
static inline UIColor *VerdoBorder(void)   { return ColorFromHex(0xE2E8F0); }

// Aliases so existing references stay clean
static inline UIColor *HestiaBg(void)      { return VerdoBg(); }
static inline UIColor *HestiaInk(void)     { return VerdoInk(); }
static inline UIColor *HestiaMuted(void)   { return VerdoMuted(); }
static inline UIColor *HestiaCoral(void)   { return VerdoGreen(); }
static inline UIColor *HestiaOrange(void)  { return VerdoAmber(); }
static inline UIColor *HestiaMint(void)    { return VerdoGreen(); }
static inline UIColor *HestiaBorder(void)  { return VerdoBorder(); }

#pragma mark - Fabulous-Style Rounded Card Cell

@interface HestiaCardCell : UITableViewCell
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *accentBadge;
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *titleLbl;
@property (nonatomic, strong) UILabel *subLbl;
@property (nonatomic, strong) UILabel *pillLbl;
@property (nonatomic, strong) UIProgressView *progressBar;
@end

@implementation HestiaCardCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _card = [[UIView alloc] initWithFrame:CGRectZero];
        _card.backgroundColor = [UIColor whiteColor];
        _card.layer.cornerRadius = 18;
        _card.layer.shadowColor = [UIColor blackColor].CGColor;
        _card.layer.shadowOpacity = 0.05;
        _card.layer.shadowOffset = CGSizeMake(0, 4);
        _card.layer.shadowRadius = 10;
        [self.contentView addSubview:_card];

        _accentBadge = [[UIView alloc] initWithFrame:CGRectZero];
        _accentBadge.layer.cornerRadius = 14;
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
        _badgeLabel.textColor = VerdoGreen();
        [_accentBadge addSubview:_badgeLabel];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLbl.font = [UIFont boldSystemFontOfSize:16];
        _titleLbl.textColor = VerdoInk();
        [_card addSubview:_titleLbl];

        _subLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _subLbl.font = [UIFont systemFontOfSize:13];
        _subLbl.textColor = VerdoMuted();
        [_card addSubview:_subLbl];

        _pillLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _pillLbl.font = [UIFont boldSystemFontOfSize:16];
        _pillLbl.textAlignment = NSTextAlignmentRight;
        _pillLbl.layer.cornerRadius = 10;
        _pillLbl.clipsToBounds = YES;
        [_card addSubview:_pillLbl];

        _progressBar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        _progressBar.trackTintColor = VerdoMintBg();
        _progressBar.progressTintColor = VerdoGreen();
        _progressBar.hidden = YES;
        [_card addSubview:_progressBar];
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

    _accentBadge.frame = CGRectMake(14, (ch - 52) / 2.0, 52, 52);
    _thumbView.frame = _accentBadge.bounds;
    _badgeLabel.frame = _accentBadge.bounds;

    _pillLbl.frame = CGRectMake(cw - 112, (ch - 28) / 2.0, 96, 28);
    _titleLbl.frame = CGRectMake(78, 16, cw - 198, 22);
    _subLbl.frame = CGRectMake(78, 40, cw - 198, 18);
    _progressBar.frame = CGRectMake(78, ch - 12, cw - 198, 4);
}

@end

#pragma mark - List Detail

@interface HestiaListDetailVC : UITableViewController
@property (nonatomic, strong) NSDictionary *listData;
@property (nonatomic, strong) NSMutableArray *items;
@end

@implementation HestiaListDetailVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = SafeStr(self.listData[@"name"]);
    self.tableView.backgroundColor = HestiaBg();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 76;
    self.items = [SafeArr(self.listData[@"items"]) mutableCopy];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addItem)];
    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = HestiaCoral();
    [self.refreshControl addTarget:self action:@selector(reloadList) forControlEvents:UIControlEventValueChanged];
}

- (void)reloadList {
    NSString *lid = SafeNumStr(self.listData[@"id"]);
    NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@", kHestiaBase, lid];
    [ServerAPI requestJSON:url method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (error) { [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription]; return; }
        NSDictionary *d = SafeDict(json);
        if (d.count > 0) {
            self.listData = d;
            self.items = [SafeArr(d[@"items"]) mutableCopy];
            [self.tableView reloadData];
        }
    }];
}

- (void)addItem {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (error) {
            [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            return;
        }
        NSArray *prods = SafeArr(json);
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Adicionar Item" message:@"Escolha um produto cadastrado ou crie um novo:" preferredStyle:UIAlertControllerStyleActionSheet];
        [sheet addAction:[UIAlertAction actionWithTitle:@"+ Criar Novo Produto e Adicionar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [self createAndAddProduct];
        }]];
        NSInteger limit = MIN((NSInteger)prods.count, 12);
        for (NSInteger i = 0; i < limit; i++) {
            NSDictionary *p = SafeDict(prods[i]);
            NSString *label = [NSString stringWithFormat:@"%@ (%@)", SafeStr(p[@"nome"]), SafeStr(p[@"tipo"])];
            [sheet addAction:[UIAlertAction actionWithTitle:label style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                [self promptQtyAndAddProductId:p[@"id"] name:SafeStr(p[@"nome"])];
            }]];
        }
        [sheet addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
        sheet.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
        [self presentViewController:sheet animated:YES completion:nil];
    }];
}

- (void)createAndAddProduct {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Novo Produto" message:@"Criar produto e adicionar à lista" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Nome (ex: Café Especial)"; }];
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
                else [self reloadList];
            }];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)promptQtyAndAddProductId:(id)pid name:(NSString *)name {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:name message:@"Quantidade e unidade" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = @"1"; tf.keyboardType = UIKeyboardTypeDecimalPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = @"un"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Adicionar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        double qty = [ac.textFields[0].text doubleValue];
        if (qty <= 0) qty = 1.0;
        NSString *unit = ac.textFields[1].text.length > 0 ? ac.textFields[1].text : @"un";
        NSString *lid = SafeNumStr(self.listData[@"id"]);
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@/items", kHestiaBase, lid];
        [ServerAPI requestJSON:url method:@"POST" body:@{@"product_id": pid, @"quantity": @(qty), @"unit": unit} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            else [self reloadList];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HItemCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HItemCell"];
    NSDictionary *item = SafeDict(self.items[indexPath.row]);
    BOOL done = [item[@"is_purchased"] boolValue];
    NSDictionary *prod = SafeDict(item[@"product"]);
    NSString *name = SafeStr(item[@"name"]).length > 0 ? SafeStr(item[@"name"]) : SafeStr(prod[@"nome"]);
    NSString *qty = SafeNumStr(item[@"quantity"]);
    NSString *unit = SafeStr(item[@"unit"]);
    NSString *sector = SafeStr(item[@"sector"]).length > 0 ? SafeStr(item[@"sector"]) : SafeStr(prod[@"tipo"]);

    cell.progressBar.hidden = YES;
    if (done) {
        cell.accentBadge.backgroundColor = VerdoGreen();
        cell.accentBadge.layer.borderWidth = 0;
        cell.badgeLabel.text = @"✓";
        cell.badgeLabel.textColor = [UIColor whiteColor];
        cell.titleLbl.attributedText = [[NSAttributedString alloc] initWithString:name attributes:@{
            NSStrikethroughStyleAttributeName: @(NSUnderlineStyleSingle),
            NSForegroundColorAttributeName: VerdoMuted()
        }];
    } else {
        cell.accentBadge.backgroundColor = VerdoMintBg();
        cell.accentBadge.layer.borderWidth = 1.5;
        cell.accentBadge.layer.borderColor = VerdoGreen().CGColor;
        cell.badgeLabel.text = @"";
        cell.titleLbl.attributedText = [[NSAttributedString alloc] initWithString:name attributes:@{
            NSForegroundColorAttributeName: VerdoInk()
        }];
    }
    cell.subLbl.text = [NSString stringWithFormat:@"Setor: %@", sector.length > 0 ? sector : @"geral"];
    cell.pillLbl.text = [NSString stringWithFormat:@"%@ %@", qty, unit];
    cell.pillLbl.backgroundColor = [UIColor clearColor];
    cell.pillLbl.textColor = VerdoGreen();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *item = SafeDict(self.items[indexPath.row]);
    NSString *url = [NSString stringWithFormat:@"%@/api/v1/items/%@/toggle", kHestiaBase, SafeNumStr(item[@"id"])];
    [ServerAPI requestJSON:url method:@"PATCH" body:nil completion:^(id json, NSError *error) {
        if (!error) [self reloadList];
    }];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        NSDictionary *item = SafeDict(self.items[indexPath.row]);
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/items/%@", kHestiaBase, SafeNumStr(item[@"id"])];
        [ServerAPI requestJSON:url method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self reloadList];
        }];
    }
}

@end

#pragma mark - Dashboard & Shopping Lists

@interface HestiaListsVC : UITableViewController
@property (nonatomic, strong) NSArray *lists;
@end

@implementation HestiaListsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Hestia";
    self.tableView.backgroundColor = HestiaBg();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 92;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createList)];

    // Verdo-style Green Hero Banner + Quick Action Pills
    CGFloat w = self.view.bounds.size.width;
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 176)];
    hdr.backgroundColor = VerdoBg();

    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16, 12, w - 32, 104)];
    hero.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    hero.backgroundColor = VerdoGreen();
    hero.layer.cornerRadius = 18;
    [hdr addSubview:hero];

    UILabel *heroTitle = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, w - 200, 28)];
    heroTitle.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    heroTitle.text = @"Hestia Compras";
    heroTitle.font = [UIFont boldSystemFontOfSize:21];
    heroTitle.textColor = [UIColor whiteColor];
    [hero addSubview:heroTitle];

    UILabel *heroSub = [[UILabel alloc] initWithFrame:CGRectMake(20, 48, w - 200, 36)];
    heroSub.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    heroSub.text = @"Crie listas inteligentes com IA ou a partir da sua despensa";
    heroSub.font = [UIFont systemFontOfSize:13];
    heroSub.textColor = [UIColor colorWithWhite:1.0 alpha:0.9];
    heroSub.numberOfLines = 2;
    [hero addSubview:heroSub];

    UIButton *iaPill = [UIButton buttonWithType:UIButtonTypeSystem];
    iaPill.frame = CGRectMake(w - 172, 32, 124, 40);
    iaPill.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    iaPill.backgroundColor = VerdoAmber();
    iaPill.layer.cornerRadius = 20;
    iaPill.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [iaPill setTitle:@"✨ Lista com IA" forState:UIControlStateNormal];
    [iaPill setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [iaPill addTarget:self action:@selector(quickAI) forControlEvents:UIControlEventTouchUpInside];
    [hero addSubview:iaPill];

    CGFloat bw = (w - 44) / 2.0;
    UIButton *newBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    newBtn.frame = CGRectMake(16, 128, bw, 38);
    newBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleRightMargin;
    newBtn.backgroundColor = VerdoMintBg();
    newBtn.layer.cornerRadius = 14;
    newBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [newBtn setTitle:@"+ Nova Lista" forState:UIControlStateNormal];
    [newBtn setTitleColor:VerdoGreen() forState:UIControlStateNormal];
    [newBtn addTarget:self action:@selector(createList) forControlEvents:UIControlEventTouchUpInside];
    [hdr addSubview:newBtn];

    UIButton *panBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    panBtn.frame = CGRectMake(28 + bw, 128, bw, 38);
    panBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin;
    panBtn.backgroundColor = VerdoMintBg();
    panBtn.layer.cornerRadius = 14;
    panBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [panBtn setTitle:@"Gerar da Despensa" forState:UIControlStateNormal];
    [panBtn setTitleColor:VerdoGreen() forState:UIControlStateNormal];
    [panBtn addTarget:self action:@selector(quickPantry) forControlEvents:UIControlEventTouchUpInside];
    [hdr addSubview:panBtn];

    self.tableView.tableHeaderView = hdr;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = HestiaCoral();
    [self.refreshControl addTarget:self action:@selector(loadLists) forControlEvents:UIControlEventValueChanged];
    [self loadLists];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadLists];
}

- (void)loadLists {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/shopping-lists", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.lists = SafeArr(json); [self.tableView reloadData]; }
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
            else { [ServerAPI showAlertOn:self title:@"Hestia IA" message:@"Sugestão gerada com sucesso!"]; [self loadLists]; }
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

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.lists.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HListCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HListCell"];
    NSDictionary *list = SafeDict(self.lists[indexPath.row]);
    NSArray *items = SafeArr(list[@"items"]);
    NSInteger doneCount = 0;
    for (NSDictionary *it in items) {
        if ([SafeDict(it)[@"is_purchased"] boolValue]) doneCount++;
    }
    NSString *name = SafeStr(list[@"name"]);
    cell.accentBadge.backgroundColor = VerdoMintBg();
    cell.accentBadge.layer.borderWidth = 0;
    cell.badgeLabel.textColor = VerdoGreen();
    cell.badgeLabel.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"L";
    cell.titleLbl.text = name;
    cell.subLbl.text = SafeStr(list[@"description"]).length > 0 ? SafeStr(list[@"description"]) : @"Lista de compras";
    cell.pillLbl.text = [NSString stringWithFormat:@"%ld/%lu", (long)doneCount, (unsigned long)items.count];
    cell.pillLbl.backgroundColor = [UIColor clearColor];
    cell.pillLbl.textColor = VerdoGreen();
    cell.progressBar.hidden = NO;
    cell.progressBar.progress = items.count > 0 ? ((float)doneCount / (float)items.count) : 0.0f;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaListDetailVC *vc = [[HestiaListDetailVC alloc] initWithStyle:UITableViewStylePlain];
    vc.listData = SafeDict(self.lists[indexPath.row]);
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        NSDictionary *list = SafeDict(self.lists[indexPath.row]);
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@", kHestiaBase, SafeNumStr(list[@"id"])];
        [ServerAPI requestJSON:url method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadLists];
        }];
    }
}

@end

#pragma mark - Product Form (with Photo Picker)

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
    self.view.backgroundColor = HestiaBg();
    self.title = self.existingProduct ? @"Editar Produto" : @"Novo Produto";

    CGFloat w = self.view.bounds.size.width;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    self.photoView = [[UIImageView alloc] initWithFrame:CGRectMake((w - 120) / 2.0, 20, 120, 120)];
    self.photoView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    self.photoView.backgroundColor = [UIColor whiteColor];
    self.photoView.contentMode = UIViewContentModeScaleAspectFill;
    self.photoView.clipsToBounds = YES;
    self.photoView.layer.cornerRadius = 18;
    self.photoView.layer.borderWidth = 1.5;
    self.photoView.layer.borderColor = HestiaBorder().CGColor;
    [scroll addSubview:self.photoView];

    UIButton *camBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    camBtn.frame = CGRectMake((w - 280) / 2.0, 152, 134, 38);
    camBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    camBtn.backgroundColor = HestiaOrange();
    camBtn.layer.cornerRadius = 12;
    camBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [camBtn setTitle:@"📷 Câmera" forState:UIControlStateNormal];
    [camBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [camBtn addTarget:self action:@selector(pickFromCamera) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:camBtn];

    UIButton *libBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    libBtn.frame = CGRectMake((w - 280) / 2.0 + 146, 152, 134, 38);
    libBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    libBtn.backgroundColor = HestiaMint();
    libBtn.layer.cornerRadius = 12;
    libBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [libBtn setTitle:@"🖼 Galeria" forState:UIControlStateNormal];
    [libBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [libBtn addTarget:self action:@selector(pickFromLibrary) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:libBtn];

    UITextField *(^makeField)(CGFloat, NSString *) = ^UITextField *(CGFloat y, NSString *ph) {
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(24, y, w - 48, 46)];
        tf.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        tf.backgroundColor = [UIColor whiteColor];
        tf.layer.cornerRadius = 12;
        tf.layer.borderWidth = 1.0;
        tf.layer.borderColor = HestiaBorder().CGColor;
        tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 46)];
        tf.leftViewMode = UITextFieldViewModeAlways;
        tf.placeholder = ph;
        [scroll addSubview:tf];
        return tf;
    };

    self.selectedTipo = @"mercearia";
    self.nomeField  = makeField(208, @"Nome do produto (obrigatório)");
    self.marcaField = makeField(264, @"Marca (opcional)");

    self.tipoBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.tipoBtn.frame = CGRectMake(24, 320, w - 48, 46);
    self.tipoBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.tipoBtn.backgroundColor = [UIColor whiteColor];
    self.tipoBtn.layer.cornerRadius = 12;
    self.tipoBtn.layer.borderWidth = 1.0;
    self.tipoBtn.layer.borderColor = HestiaBorder().CGColor;
    self.tipoBtn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.tipoBtn.contentEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 14);
    self.tipoBtn.titleLabel.font = [UIFont systemFontOfSize:16];
    [self.tipoBtn setTitleColor:HestiaInk() forState:UIControlStateNormal];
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
        NSString *foto = SafeStr(self.existingProduct[@"foto"]);
        if (foto.length > 0) {
            NSString *fullURL = [foto hasPrefix:@"http"] ? foto : [kHestiaBase stringByAppendingString:foto];
            [ServerAPI loadImage:fullURL completion:^(UIImage *image) {
                if (image) self.photoView.image = image;
            }];
        }
    }
    [self updateSectorButtonTitle];

    UIButton *saveBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    saveBtn.frame = CGRectMake(24, 496, w - 48, 50);
    saveBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    saveBtn.backgroundColor = HestiaCoral();
    saveBtn.layer.cornerRadius = 16;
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
    NSString *label = self.selectedTipo;
    for (NSArray *opt in [self sectorOptions]) {
        if ([opt[0] isEqualToString:self.selectedTipo]) { label = opt[1]; break; }
    }
    [self.tipoBtn setTitle:[NSString stringWithFormat:@"Setor: %@  ▾", label] forState:UIControlStateNormal];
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

#pragma mark - Products Catalog (New /api/v1/products)

@interface HestiaProductsVC : UITableViewController
@property (nonatomic, strong) NSArray *products;
@end

@implementation HestiaProductsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Produtos";
    self.tableView.backgroundColor = HestiaBg();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 80;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addProduct)];
    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = HestiaCoral();
    [self.refreshControl addTarget:self action:@selector(loadProducts) forControlEvents:UIControlEventValueChanged];
    [self loadProducts];
}

- (void)loadProducts {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.products = SafeArr(json); [self.tableView reloadData]; }
    }];
}

- (void)addProduct {
    HestiaProductFormVC *vc = [[HestiaProductFormVC alloc] init];
    vc.onSaved = ^{ [self loadProducts]; };
    [self.navigationController pushViewController:vc animated:YES];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.products.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HProdCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HProdCell"];
    NSDictionary *p = SafeDict(self.products[indexPath.row]);
    NSString *nome = SafeStr(p[@"nome"]);
    cell.accentBadge.backgroundColor = VerdoMintBg();
    cell.badgeLabel.textColor = VerdoGreen();
    cell.badgeLabel.text = nome.length > 0 ? [[nome substringToIndex:1] uppercaseString] : @"P";
    cell.badgeLabel.hidden = NO;
    cell.thumbView.image = nil;
    cell.thumbView.hidden = YES;

    NSString *foto = SafeStr(p[@"foto"]);
    if (foto.length > 0) {
        NSString *fullURL = [foto hasPrefix:@"http"] ? foto : [kHestiaBase stringByAppendingString:foto];
        cell.tag = indexPath.row;
        [ServerAPI loadImage:fullURL completion:^(UIImage *image) {
            if (image && cell.tag == indexPath.row) {
                cell.thumbView.image = image;
                cell.thumbView.hidden = NO;
                cell.badgeLabel.hidden = YES;
            }
        }];
    }

    cell.titleLbl.text = nome;
    cell.subLbl.text = [NSString stringWithFormat:@"%@ • %@", SafeStr(p[@"marca"]).length > 0 ? SafeStr(p[@"marca"]) : @"Sem marca", SafeStr(p[@"tipo"])];
    double preco = [p[@"preco"] doubleValue];
    cell.pillLbl.text = preco > 0 ? [NSString stringWithFormat:@"R$ %.2f", preco] : @"Produto";
    cell.pillLbl.backgroundColor = [UIColor clearColor];
    cell.pillLbl.textColor = VerdoGreen();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaProductFormVC *vc = [[HestiaProductFormVC alloc] init];
    vc.existingProduct = SafeDict(self.products[indexPath.row]);
    vc.onSaved = ^{ [self loadProducts]; };
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        NSDictionary *p = SafeDict(self.products[indexPath.row]);
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/products/%@", kHestiaBase, SafeNumStr(p[@"id"])] method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadProducts];
        }];
    }
}

@end

#pragma mark - Pantry

@interface HestiaPantryVC : UITableViewController
@property (nonatomic, strong) NSArray *pantryItems;
@end

@implementation HestiaPantryVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Despensa";
    self.tableView.backgroundColor = HestiaBg();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 78;
    UIBarButtonItem *addBtn = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addPantryItem)];
    UIBarButtonItem *genBtn = [[UIBarButtonItem alloc] initWithTitle:@"Gerar Lista" style:UIBarButtonItemStylePlain target:self action:@selector(generateFromPantry)];
    self.navigationItem.rightBarButtonItems = @[addBtn, genBtn];
    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = HestiaOrange();
    [self.refreshControl addTarget:self action:@selector(loadPantry) forControlEvents:UIControlEventValueChanged];
    [self loadPantry];
}

- (void)loadPantry {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) { self.pantryItems = SafeArr(json); [self.tableView reloadData]; }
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

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.pantryItems.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HPantryCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HPantryCell"];
    NSDictionary *item = SafeDict(self.pantryItems[indexPath.row]);
    NSDictionary *prod = SafeDict(item[@"product"]);
    NSString *name = SafeStr(prod[@"nome"]).length > 0 ? SafeStr(prod[@"nome"]) : SafeStr(item[@"name"]);
    cell.accentBadge.backgroundColor = VerdoMintBg();
    cell.badgeLabel.textColor = VerdoGreen();
    cell.badgeLabel.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"D";
    cell.titleLbl.text = name;
    NSString *cur = SafeNumStr(item[@"current_quantity"] ?: item[@"quantity"]);
    NSString *ideal = SafeNumStr(item[@"ideal_quantity"] ?: @"1");
    cell.subLbl.text = [NSString stringWithFormat:@"Ideal: %@ %@", ideal, SafeStr(item[@"unit"])];
    cell.pillLbl.text = [NSString stringWithFormat:@"%@ %@", cur, SafeStr(item[@"unit"])];
    cell.pillLbl.backgroundColor = [UIColor clearColor];
    cell.pillLbl.textColor = VerdoGreen();
    return cell;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        NSDictionary *item = SafeDict(self.pantryItems[indexPath.row]);
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry/%@", kHestiaBase, SafeNumStr(item[@"id"])] method:@"DELETE" body:nil completion:^(id json, NSError *error) {
            if (!error) [self loadPantry];
        }];
    }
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
    self.view.backgroundColor = HestiaBg();
    self.title = @"Nova Receita";

    CGFloat w = self.view.bounds.size.width;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    UITextField *(^makeField)(CGFloat, NSString *) = ^UITextField *(CGFloat y, NSString *ph) {
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(24, y, w - 48, 44)];
        tf.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        tf.backgroundColor = [UIColor whiteColor];
        tf.layer.cornerRadius = 12;
        tf.layer.borderWidth = 1.0;
        tf.layer.borderColor = HestiaBorder().CGColor;
        tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 44)];
        tf.leftViewMode = UITextFieldViewModeAlways;
        tf.placeholder = ph;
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
    addIngBtn.backgroundColor = HestiaMint();
    addIngBtn.layer.cornerRadius = 12;
    addIngBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [addIngBtn setTitle:@"+ Adicionar Produto como Ingrediente" forState:UIControlStateNormal];
    [addIngBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [addIngBtn addTarget:self action:@selector(pickIngredient) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:addIngBtn];

    self.ingCountLbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 336, w - 48, 18)];
    self.ingCountLbl.font = [UIFont systemFontOfSize:12];
    self.ingCountLbl.textColor = HestiaMuted();
    self.ingCountLbl.text = @"Ingredientes selecionados: 0";
    [scroll addSubview:self.ingCountLbl];

    UILabel *instLbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 344, w - 48, 20)];
    instLbl.text = @"Modo de preparo:";
    instLbl.font = [UIFont boldSystemFontOfSize:13];
    instLbl.textColor = HestiaMuted();
    [scroll addSubview:instLbl];

    self.instView = [[UITextView alloc] initWithFrame:CGRectMake(24, 368, w - 48, 120)];
    self.instView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.instView.backgroundColor = [UIColor whiteColor];
    self.instView.font = [UIFont systemFontOfSize:15];
    self.instView.layer.cornerRadius = 12;
    self.instView.layer.borderWidth = 1.0;
    self.instView.layer.borderColor = HestiaBorder().CGColor;
    [scroll addSubview:self.instView];

    UIButton *saveBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    saveBtn.frame = CGRectMake(24, 504, w - 48, 50);
    saveBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    saveBtn.backgroundColor = HestiaCoral();
    saveBtn.layer.cornerRadius = 16;
    saveBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [saveBtn setTitle:@"Salvar Receita" forState:UIControlStateNormal];
    [saveBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [saveBtn addTarget:self action:@selector(saveRecipe) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:saveBtn];

    scroll.contentSize = CGSizeMake(w, 580);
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
    self.tableView.backgroundColor = HestiaBg();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 78;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addRecipe)];

    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 74)];
    UIButton *aiBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    aiBtn.frame = CGRectMake(16, 12, self.view.bounds.size.width - 32, 50);
    aiBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    aiBtn.backgroundColor = HestiaCoral();
    aiBtn.layer.cornerRadius = 16;
    aiBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [aiBtn setTitle:@"✨ Gerar Lista Inteligente com Hestia IA" forState:UIControlStateNormal];
    [aiBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [aiBtn addTarget:self action:@selector(askAIList) forControlEvents:UIControlEventTouchUpInside];
    [hdr addSubview:aiBtn];
    self.tableView.tableHeaderView = hdr;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = HestiaCoral();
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
    cell.accentBadge.backgroundColor = VerdoMintBg();
    cell.badgeLabel.textColor = VerdoGreen();
    cell.badgeLabel.text = @"★";
    cell.titleLbl.text = SafeStr(r[@"title"] ?: r[@"name"]);
    cell.subLbl.text = SafeStr(r[@"description"] ?: r[@"category"]);
    cell.pillLbl.text = @"Receita";
    cell.pillLbl.backgroundColor = [UIColor clearColor];
    cell.pillLbl.textColor = VerdoGreen();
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

    UINavigationController *nav1 = [[UINavigationController alloc] initWithRootViewController:[[HestiaListsVC alloc] initWithStyle:UITableViewStylePlain]];
    nav1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Listas" image:nil tag:0];
    [ServerAPI styleNavBar:nav1 barColor:[UIColor whiteColor] tintColor:HestiaCoral() titleColor:HestiaInk()];

    UINavigationController *nav2 = [[UINavigationController alloc] initWithRootViewController:[[HestiaProductsVC alloc] initWithStyle:UITableViewStylePlain]];
    nav2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Produtos" image:nil tag:1];
    [ServerAPI styleNavBar:nav2 barColor:[UIColor whiteColor] tintColor:HestiaCoral() titleColor:HestiaInk()];

    UINavigationController *nav3 = [[UINavigationController alloc] initWithRootViewController:[[HestiaPantryVC alloc] initWithStyle:UITableViewStylePlain]];
    nav3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Despensa" image:nil tag:2];
    [ServerAPI styleNavBar:nav3 barColor:[UIColor whiteColor] tintColor:HestiaCoral() titleColor:HestiaInk()];

    UINavigationController *nav4 = [[UINavigationController alloc] initWithRootViewController:[[HestiaRecipesVC alloc] initWithStyle:UITableViewStylePlain]];
    nav4.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Receitas & IA" image:nil tag:3];
    [ServerAPI styleNavBar:nav4 barColor:[UIColor whiteColor] tintColor:HestiaCoral() titleColor:HestiaInk()];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[nav1, nav2, nav3, nav4];
    tabs.tabBar.tintColor = HestiaCoral();
    tabs.tabBar.barTintColor = [UIColor whiteColor];

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
