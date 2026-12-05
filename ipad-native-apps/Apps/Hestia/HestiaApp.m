#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import "ServerAPI.h"

static NSString * const kHestiaBase = @"http://" SERVER_HOST ":8002";
static inline UIColor *HestiaBg(void)      { return ColorFromHex(0xFCF9F2); } // --background
static inline UIColor *HestiaInk(void)     { return ColorFromHex(0x2D2D44); } // --foreground
static inline UIColor *HestiaMuted(void)   { return ColorFromHex(0x6E6E8A); } // --muted-foreground
static inline UIColor *HestiaCoral(void)   { return ColorFromHex(0xFF6B6B); } // --primary
static inline UIColor *HestiaOrange(void)  { return ColorFromHex(0xFCA311); } // --secondary
static inline UIColor *HestiaMint(void)    { return ColorFromHex(0x38B2AC); } // --accent
static inline UIColor *HestiaBorder(void)  { return ColorFromHex(0xEFE8DC); } // --border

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
        _card.layer.borderWidth = 1.0;
        _card.layer.borderColor = HestiaBorder().CGColor;
        [self.contentView addSubview:_card];

        _accentBadge = [[UIView alloc] initWithFrame:CGRectZero];
        _accentBadge.layer.cornerRadius = 18;
        _accentBadge.clipsToBounds = YES;
        [_card addSubview:_accentBadge];

        _thumbView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _thumbView.contentMode = UIViewContentModeScaleAspectFill;
        _thumbView.clipsToBounds = YES;
        _thumbView.hidden = YES;
        [_accentBadge addSubview:_thumbView];

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        _badgeLabel.font = [UIFont boldSystemFontOfSize:16];
        _badgeLabel.textColor = [UIColor whiteColor];
        [_accentBadge addSubview:_badgeLabel];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLbl.font = [UIFont boldSystemFontOfSize:16];
        _titleLbl.textColor = HestiaInk();
        [_card addSubview:_titleLbl];

        _subLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _subLbl.font = [UIFont systemFontOfSize:13];
        _subLbl.textColor = HestiaMuted();
        [_card addSubview:_subLbl];

        _pillLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _pillLbl.font = [UIFont boldSystemFontOfSize:12];
        _pillLbl.textAlignment = NSTextAlignmentCenter;
        _pillLbl.layer.cornerRadius = 11;
        _pillLbl.clipsToBounds = YES;
        [_card addSubview:_pillLbl];

        _progressBar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        _progressBar.trackTintColor = ColorFromHex(0xF3EDE2);
        _progressBar.progressTintColor = HestiaCoral();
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

    _accentBadge.frame = CGRectMake(16, (ch - 36) / 2.0, 36, 36);
    _thumbView.frame = _accentBadge.bounds;
    _badgeLabel.frame = _accentBadge.bounds;

    _pillLbl.frame = CGRectMake(cw - 102, (ch - 24) / 2.0, 86, 24);
    _titleLbl.frame = CGRectMake(64, 14, cw - 176, 22);
    _subLbl.frame = CGRectMake(64, 38, cw - 176, 18);
    _progressBar.frame = CGRectMake(64, ch - 14, cw - 176, 4);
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
        cell.accentBadge.backgroundColor = HestiaMint();
        cell.accentBadge.layer.borderWidth = 0;
        cell.badgeLabel.text = @"✓";
        cell.titleLbl.attributedText = [[NSAttributedString alloc] initWithString:name attributes:@{
            NSStrikethroughStyleAttributeName: @(NSUnderlineStyleSingle),
            NSForegroundColorAttributeName: HestiaMuted()
        }];
    } else {
        cell.accentBadge.backgroundColor = [UIColor whiteColor];
        cell.accentBadge.layer.borderWidth = 2.0;
        cell.accentBadge.layer.borderColor = HestiaCoral().CGColor;
        cell.badgeLabel.text = @"";
        cell.titleLbl.attributedText = [[NSAttributedString alloc] initWithString:name attributes:@{
            NSForegroundColorAttributeName: HestiaInk()
        }];
    }
    cell.subLbl.text = [NSString stringWithFormat:@"Setor: %@", sector.length > 0 ? sector : @"geral"];
    cell.pillLbl.text = [NSString stringWithFormat:@"%@ %@", qty, unit];
    cell.pillLbl.backgroundColor = ColorFromHex(0xFFF0F0);
    cell.pillLbl.textColor = HestiaCoral();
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

    // Quick Actions Header matching web dashboard
    CGFloat w = self.view.bounds.size.width;
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 96)];
    hdr.backgroundColor = HestiaBg();

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(18, 12, w - 36, 20)];
    sub.text = @"Ações Rápidas";
    sub.font = [UIFont boldSystemFontOfSize:13];
    sub.textColor = HestiaMuted();
    [hdr addSubview:sub];

    CGFloat bw = (w - 56) / 3.0;
    NSArray *titles = @[@"+ Nova Lista", @"✨ Lista com IA", @"📦 Da Despensa"];
    UIColor *cols[] = {HestiaCoral(), HestiaOrange(), HestiaMint()};
    SEL sels[] = {@selector(createList), @selector(quickAI), @selector(quickPantry)};
    for (int i = 0; i < 3; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(16 + i * (bw + 12), 38, bw, 44);
        btn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
        btn.backgroundColor = cols[i];
        btn.layer.cornerRadius = 14;
        btn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
        [btn setTitle:titles[i] forState:UIControlStateNormal];
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [btn addTarget:self action:sels[i] forControlEvents:UIControlEventTouchUpInside];
        [hdr addSubview:btn];
    }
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
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Gerar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *p = ac.textFields[0].text;
        if (p.length == 0) return;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/ai/generate-list", kHestiaBase] method:@"POST" body:@{@"theme": p, @"people_count": @(2)} completion:^(id json, NSError *error) {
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
    cell.accentBadge.backgroundColor = HestiaCoral();
    cell.accentBadge.layer.borderWidth = 0;
    cell.badgeLabel.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"L";
    cell.titleLbl.text = name;
    cell.subLbl.text = SafeStr(list[@"description"]).length > 0 ? SafeStr(list[@"description"]) : @"Lista de compras";
    cell.pillLbl.text = [NSString stringWithFormat:@"%ld/%lu", (long)doneCount, (unsigned long)items.count];
    cell.pillLbl.backgroundColor = ColorFromHex(0xFFF0F0);
    cell.pillLbl.textColor = HestiaCoral();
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
@property (nonatomic, strong) UITextField *tipoField;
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

    self.nomeField  = makeField(208, @"Nome do produto (obrigatório)");
    self.marcaField = makeField(264, @"Marca (opcional)");
    self.tipoField  = makeField(320, @"Setor / Tipo (ex: mercearia, hortifruti)");
    self.precoField = makeField(376, @"Preço (ex: 12.90)");
    self.precoField.keyboardType = UIKeyboardTypeDecimalPad;

    if (self.existingProduct) {
        self.nomeField.text  = SafeStr(self.existingProduct[@"nome"]);
        self.marcaField.text = SafeStr(self.existingProduct[@"marca"]);
        self.tipoField.text  = SafeStr(self.existingProduct[@"tipo"]);
        self.precoField.text = SafeNumStr(self.existingProduct[@"preco"]);
        NSString *foto = SafeStr(self.existingProduct[@"foto"]);
        if (foto.length > 0) {
            NSString *fullURL = [foto hasPrefix:@"http"] ? foto : [kHestiaBase stringByAppendingString:foto];
            [ServerAPI loadImage:fullURL completion:^(UIImage *image) {
                if (image) self.photoView.image = image;
            }];
        }
    }

    UIButton *saveBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    saveBtn.frame = CGRectMake(24, 440, w - 48, 50);
    saveBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    saveBtn.backgroundColor = HestiaCoral();
    saveBtn.layer.cornerRadius = 16;
    saveBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [saveBtn setTitle:@"Salvar Produto" forState:UIControlStateNormal];
    [saveBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [saveBtn addTarget:self action:@selector(saveProduct) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:saveBtn];

    scroll.contentSize = CGSizeMake(w, 520);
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
        @"tipo": self.tipoField.text.length > 0 ? self.tipoField.text : @"mercearia",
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
    cell.accentBadge.backgroundColor = HestiaMint();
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
    cell.pillLbl.backgroundColor = ColorFromHex(0xE6FFFA);
    cell.pillLbl.textColor = HestiaMint();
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
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Adicionar à Despensa" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Produto"; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Quantidade"; tf.keyboardType = UIKeyboardTypeDecimalPad; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Salvar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *name = ac.textFields[0].text;
        if (name.length == 0) return;
        double qty = [ac.textFields[1].text doubleValue];
        if (qty <= 0) qty = 1.0;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry", kHestiaBase] method:@"POST" body:@{@"name": name, @"quantity": @(qty), @"unit": @"un", @"min_quantity": @(1.0)} completion:^(id json, NSError *error) {
            if (!error) [self loadPantry];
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
    NSString *name = SafeStr(item[@"name"]);
    cell.accentBadge.backgroundColor = HestiaOrange();
    cell.badgeLabel.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"D";
    cell.titleLbl.text = name;
    cell.subLbl.text = @"Estoque em casa";
    cell.pillLbl.text = [NSString stringWithFormat:@"%@ %@", SafeNumStr(item[@"quantity"]), SafeStr(item[@"unit"])];
    cell.pillLbl.backgroundColor = ColorFromHex(0xFEF3C7);
    cell.pillLbl.textColor = ColorFromHex(0xB45309);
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

#pragma mark - Recipes & AI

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

- (void)askAIList {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Hestia IA" message:@"Descreva a refeição ou ocasião:" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Ex: Jantar italiano para 4 pessoas"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Gerar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *prompt = ac.textFields[0].text;
        if (prompt.length == 0) return;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/ai/generate-list", kHestiaBase] method:@"POST" body:@{@"theme": prompt, @"people_count": @(2)} completion:^(id json, NSError *error) {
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
    cell.accentBadge.backgroundColor = HestiaOrange();
    cell.badgeLabel.text = @"🔥";
    cell.titleLbl.text = SafeStr(r[@"title"] ?: r[@"name"]);
    cell.subLbl.text = SafeStr(r[@"description"] ?: r[@"category"]);
    cell.pillLbl.text = @"Receita";
    cell.pillLbl.backgroundColor = ColorFromHex(0xFEF3C7);
    cell.pillLbl.textColor = ColorFromHex(0xB45309);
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
