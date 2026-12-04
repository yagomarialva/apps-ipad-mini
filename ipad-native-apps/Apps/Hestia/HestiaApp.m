#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import "ServerAPI.h"

static NSString * const kHestiaBase = @"http://" SERVER_HOST ":8002";
static inline UIColor *HestiaTeal(void) { return ColorFromHex(0xFF6B6B); } // Vibrant Coral/Pink primary
static inline UIColor *HestiaBg(void)   { return ColorFromHex(0xFCF9F2); } // Warm off-white

#pragma mark - Custom Card Cell

@interface HestiaCardCell : UITableViewCell
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *accentBadge;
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
        _card.backgroundColor = [UIColor whiteColor];
        _card.layer.cornerRadius = 16;
        _card.layer.borderWidth = 1.0;
        _card.layer.borderColor = ColorFromHex(0xEFE8DC).CGColor;
        [self.contentView addSubview:_card];

        _accentBadge = [[UIView alloc] initWithFrame:CGRectZero];
        _accentBadge.layer.cornerRadius = 16;
        [_card addSubview:_accentBadge];

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        _badgeLabel.font = [UIFont boldSystemFontOfSize:15];
        _badgeLabel.textColor = [UIColor whiteColor];
        [_accentBadge addSubview:_badgeLabel];

        _titleLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLbl.font = [UIFont boldSystemFontOfSize:16];
        _titleLbl.textColor = ColorFromHex(0x1E293B);
        [_card addSubview:_titleLbl];

        _subLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _subLbl.font = [UIFont systemFontOfSize:13];
        _subLbl.textColor = ColorFromHex(0x64748B);
        [_card addSubview:_subLbl];

        _pillLbl = [[UILabel alloc] initWithFrame:CGRectZero];
        _pillLbl.font = [UIFont boldSystemFontOfSize:12];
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
    _card.frame = CGRectMake(14, 5, w - 28, h - 10);
    CGFloat cw = _card.bounds.size.width;
    CGFloat ch = _card.bounds.size.height;

    _accentBadge.frame = CGRectMake(14, (ch - 32) / 2.0, 32, 32);
    _badgeLabel.frame = _accentBadge.bounds;

    _pillLbl.frame = CGRectMake(cw - 94, (ch - 24) / 2.0, 80, 24);
    _titleLbl.frame = CGRectMake(58, 12, cw - 160, 22);
    _subLbl.frame = CGRectMake(58, 36, cw - 160, 18);
}

@end

#pragma mark - List Detail (Wunderlist / AnyList 2016)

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
    self.tableView.rowHeight = 68;
    self.items = [SafeArr(self.listData[@"items"]) mutableCopy];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addItem)];
    self.refreshControl = [[UIRefreshControl alloc] init];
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
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Novo Item" message:@"Adicionar item à lista" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Nome (ex: Café Especial)"; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Quantidade (ex: 2)"; tf.keyboardType = UIKeyboardTypeDecimalPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Unidade (ex: un, kg, pct)"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Adicionar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *name = ac.textFields[0].text;
        if (name.length == 0) return;
        double qty = [ac.textFields[1].text doubleValue];
        if (qty <= 0) qty = 1.0;
        NSString *unit = ac.textFields[2].text.length > 0 ? ac.textFields[2].text : @"un";
        NSString *lid = SafeNumStr(self.listData[@"id"]);
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/shopping-lists/%@/items", kHestiaBase, lid];
        [ServerAPI requestJSON:url method:@"POST" body:@{@"name": name, @"quantity": @(qty), @"unit": unit, @"sector": @"mercearia"} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro" message:error.localizedDescription];
            else [self reloadList];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HItemCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HItemCell"];
    NSDictionary *item = SafeDict(self.items[indexPath.row]);
    BOOL done = [item[@"is_purchased"] boolValue];
    NSString *name = SafeStr(item[@"name"]);
    NSString *qty = SafeNumStr(item[@"quantity"]);
    NSString *unit = SafeStr(item[@"unit"]);
    NSString *sector = SafeStr(item[@"sector"]);

    if (done) {
        cell.accentBadge.backgroundColor = HestiaTeal();
        cell.accentBadge.layer.borderWidth = 0;
        cell.badgeLabel.text = @"✓";
        cell.titleLbl.attributedText = [[NSAttributedString alloc] initWithString:name attributes:@{
            NSStrikethroughStyleAttributeName: @(NSUnderlineStyleSingle),
            NSForegroundColorAttributeName: ColorFromHex(0x94A3B8)
        }];
    } else {
        cell.accentBadge.backgroundColor = [UIColor whiteColor];
        cell.accentBadge.layer.borderWidth = 2.0;
        cell.accentBadge.layer.borderColor = HestiaTeal().CGColor;
        cell.badgeLabel.text = @"";
        cell.titleLbl.attributedText = [[NSAttributedString alloc] initWithString:name attributes:@{
            NSForegroundColorAttributeName: ColorFromHex(0x1E293B)
        }];
    }

    cell.subLbl.text = [NSString stringWithFormat:@"Setor: %@", sector.length > 0 ? sector : @"geral"];
    cell.pillLbl.text = [NSString stringWithFormat:@"%@ %@", qty, unit];
    cell.pillLbl.backgroundColor = ColorFromHex(0xE0F2F1);
    cell.pillLbl.textColor = HestiaTeal();
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *item = SafeDict(self.items[indexPath.row]);
    NSString *iid = SafeNumStr(item[@"id"]);
    NSString *url = [NSString stringWithFormat:@"%@/api/v1/items/%@/toggle", kHestiaBase, iid];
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

#pragma mark - Shopping Lists

@interface HestiaListsVC : UITableViewController
@property (nonatomic, strong) NSArray *lists;
@end

@implementation HestiaListsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Hestia Compras";
    self.tableView.backgroundColor = HestiaBg();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 76;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(createList)];
    self.refreshControl = [[UIRefreshControl alloc] init];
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
        if (!error) {
            self.lists = SafeArr(json);
            [self.tableView reloadData];
        }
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

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.lists.count;
}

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
    cell.accentBadge.backgroundColor = HestiaTeal();
    cell.badgeLabel.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"L";
    cell.titleLbl.text = name;
    cell.subLbl.text = SafeStr(list[@"description"]).length > 0 ? SafeStr(list[@"description"]) : @"Lista de compras";
    cell.pillLbl.text = [NSString stringWithFormat:@"%ld/%lu", (long)doneCount, (unsigned long)items.count];
    cell.pillLbl.backgroundColor = ColorFromHex(0xE0F2F1);
    cell.pillLbl.textColor = HestiaTeal();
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
    self.tableView.rowHeight = 72;
    UIBarButtonItem *addBtn = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addPantryItem)];
    UIBarButtonItem *genBtn = [[UIBarButtonItem alloc] initWithTitle:@"Gerar Lista" style:UIBarButtonItemStylePlain target:self action:@selector(generateFromPantry)];
    self.navigationItem.rightBarButtonItems = @[addBtn, genBtn];
    self.refreshControl = [[UIRefreshControl alloc] init];
    [self.refreshControl addTarget:self action:@selector(loadPantry) forControlEvents:UIControlEventValueChanged];
    [self loadPantry];
}

- (void)loadPantry {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/pantry", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) {
            self.pantryItems = SafeArr(json);
            [self.tableView reloadData];
        }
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

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.pantryItems.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HPantryCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HPantryCell"];
    NSDictionary *item = SafeDict(self.pantryItems[indexPath.row]);
    NSString *name = SafeStr(item[@"name"]);
    cell.accentBadge.backgroundColor = ColorFromHex(0xF59E0B);
    cell.badgeLabel.text = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"P";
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
        NSString *url = [NSString stringWithFormat:@"%@/api/v1/pantry/%@", kHestiaBase, SafeNumStr(item[@"id"])];
        [ServerAPI requestJSON:url method:@"DELETE" body:nil completion:^(id json, NSError *error) {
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
    self.tableView.rowHeight = 76;

    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 72)];
    UIButton *aiBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    aiBtn.frame = CGRectMake(14, 12, self.view.bounds.size.width - 28, 48);
    aiBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    aiBtn.backgroundColor = HestiaTeal();
    aiBtn.layer.cornerRadius = 8;
    aiBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [aiBtn setTitle:@"✨ Gerar Lista Inteligente com Hestia IA" forState:UIControlStateNormal];
    [aiBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [aiBtn addTarget:self action:@selector(askAIList) forControlEvents:UIControlEventTouchUpInside];
    [hdr addSubview:aiBtn];
    self.tableView.tableHeaderView = hdr;

    self.refreshControl = [[UIRefreshControl alloc] init];
    [self.refreshControl addTarget:self action:@selector(loadRecipes) forControlEvents:UIControlEventValueChanged];
    [self loadRecipes];
}

- (void)loadRecipes {
    [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/recipes", kHestiaBase] method:@"GET" body:nil completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (!error) {
            self.recipes = SafeArr(json);
            [self.tableView reloadData];
        }
    }];
}

- (void)askAIList {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Hestia IA" message:@"Descreva a refeição ou ocasião:" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"Ex: Jantar italiano para 4 pessoas"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Gerar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *prompt = ac.textFields[0].text;
        if (prompt.length == 0) return;
        [ServerAPI requestJSON:[NSString stringWithFormat:@"%@/api/v1/ai/generate-list", kHestiaBase] method:@"POST" body:@{@"prompt": prompt} completion:^(id json, NSError *error) {
            if (error) [ServerAPI showAlertOn:self title:@"Erro IA" message:error.localizedDescription];
            else [ServerAPI showAlertOn:self title:@"Lista Gerada" message:[json description]];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.recipes.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    HestiaCardCell *cell = [tableView dequeueReusableCellWithIdentifier:@"HRecipeCell"];
    if (!cell) cell = [[HestiaCardCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"HRecipeCell"];
    NSDictionary *r = SafeDict(self.recipes[indexPath.row]);
    NSString *title = SafeStr(r[@"title"] ?: r[@"name"]);
    cell.accentBadge.backgroundColor = ColorFromHex(0xEC4899);
    cell.badgeLabel.text = @"★";
    cell.titleLbl.text = title;
    cell.subLbl.text = SafeStr(r[@"description"] ?: r[@"category"]);
    cell.pillLbl.text = @"Receita";
    cell.pillLbl.backgroundColor = ColorFromHex(0xFCE7F3);
    cell.pillLbl.textColor = ColorFromHex(0xBE185D);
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
    [ServerAPI styleNavBar:nav1 barColor:HestiaTeal() tintColor:[UIColor whiteColor] titleColor:[UIColor whiteColor]];

    UINavigationController *nav2 = [[UINavigationController alloc] initWithRootViewController:[[HestiaPantryVC alloc] initWithStyle:UITableViewStylePlain]];
    nav2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Despensa" image:nil tag:1];
    [ServerAPI styleNavBar:nav2 barColor:HestiaTeal() tintColor:[UIColor whiteColor] titleColor:[UIColor whiteColor]];

    UINavigationController *nav3 = [[UINavigationController alloc] initWithRootViewController:[[HestiaRecipesVC alloc] initWithStyle:UITableViewStylePlain]];
    nav3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Receitas & IA" image:nil tag:2];
    [ServerAPI styleNavBar:nav3 barColor:HestiaTeal() tintColor:[UIColor whiteColor] titleColor:[UIColor whiteColor]];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[nav1, nav2, nav3];
    tabs.tabBar.tintColor = HestiaTeal();

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
