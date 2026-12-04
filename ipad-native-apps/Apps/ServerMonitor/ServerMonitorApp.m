#ifndef SERVER_HOST
#define SERVER_HOST "127.0.0.1"
#endif
#import <UIKit/UIKit.h>
#import "ServerAPI.h"

static NSString * const kMonitorURL = @"http://" SERVER_HOST ":9100/api/stats";
static inline UIColor *MonDark(void)   { return ColorFromHex(0x0F172A); }
static inline UIColor *MonCard(void)   { return ColorFromHex(0x1E293B); }
static inline UIColor *MonCyan(void)   { return ColorFromHex(0x06B6D4); }
static inline UIColor *MonGreen(void)  { return ColorFromHex(0x10B981); }
static inline UIColor *MonAmber(void)  { return ColorFromHex(0xF59E0B); }
static inline UIColor *MonRed(void)    { return ColorFromHex(0xEF4444); }

static UIColor *ColorForPct(double pct) {
    if (pct >= 85.0) return MonRed();
    if (pct >= 65.0) return MonAmber();
    return MonCyan();
}

#pragma mark - Shared Telemetry Store

@interface MonitorStore : NSObject
@property (nonatomic, strong) NSDictionary *stats;
@property (nonatomic, strong) NSString *lastError;
+ (instancetype)shared;
- (void)startPolling;
- (void)refreshNow;
@end

@implementation MonitorStore {
    NSTimer *_timer;
}

+ (instancetype)shared {
    static MonitorStore *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[MonitorStore alloc] init];
    });
    return inst;
}

- (void)startPolling {
    if (_timer) return;
    [self refreshNow];
    _timer = [NSTimer scheduledTimerWithTimeInterval:3.0 target:self selector:@selector(refreshNow) userInfo:nil repeats:YES];
}

- (void)refreshNow {
    [ServerAPI requestJSON:kMonitorURL method:@"GET" body:nil completion:^(id json, NSError *error) {
        if (error) {
            self.lastError = error.localizedDescription;
        } else {
            self.lastError = nil;
            self.stats = SafeDict(json);
        }
        [[NSNotificationCenter defaultCenter] postNotificationName:@"MonitorStatsUpdated" object:nil];
    }];
}

@end

#pragma mark - Dashboard (2016 iStat / Datadog Desk Monitor)

@interface MonitorDashboardVC : UIViewController
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UILabel *hostLbl;
@property (nonatomic, strong) UILabel *metaLbl;
@property (nonatomic, strong) UILabel *cpuValLbl;
@property (nonatomic, strong) UIProgressView *cpuBar;
@property (nonatomic, strong) UILabel *ramValLbl;
@property (nonatomic, strong) UILabel *ramSubLbl;
@property (nonatomic, strong) UIProgressView *ramBar;
@property (nonatomic, strong) UIView *disksBox;
@property (nonatomic, strong) UIView *servicesBox;
@end

@implementation MonitorDashboardVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"● AO VIVO • server-yago";
    self.view.backgroundColor = MonDark();

    UIBarButtonItem *awakeBtn = [[UIBarButtonItem alloc] initWithTitle:@"Tela Ativa: ON" style:UIBarButtonItemStylePlain target:self action:@selector(toggleAwake:)];
    self.navigationItem.rightBarButtonItem = awakeBtn;

    self.scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.scroll];

    [self buildLayout];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateUI) name:@"MonitorStatsUpdated" object:nil];
    [[MonitorStore shared] startPolling];
    [self updateUI];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)toggleAwake:(UIBarButtonItem *)btn {
    BOOL next = ![UIApplication sharedApplication].idleTimerDisabled;
    [UIApplication sharedApplication].idleTimerDisabled = next;
    btn.title = next ? @"Tela Ativa: ON" : @"Tela Ativa: OFF";
}

- (UIView *)makeCardWithFrame:(CGRect)f {
    UIView *v = [[UIView alloc] initWithFrame:f];
    v.backgroundColor = MonCard();
    v.layer.cornerRadius = 10;
    v.layer.borderWidth = 1;
    v.layer.borderColor = ColorFromHex(0x334155).CGColor;
    return v;
}

- (void)buildLayout {
    CGFloat w = self.view.bounds.size.width;
    CGFloat pad = 20;

    // Header Card
    UIView *hdr = [self makeCardWithFrame:CGRectMake(pad, 16, w - 2*pad, 84)];
    hdr.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.scroll addSubview:hdr];

    self.hostLbl = [[UILabel alloc] initWithFrame:CGRectMake(18, 14, hdr.bounds.size.width - 36, 28)];
    self.hostLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.hostLbl.font = [UIFont boldSystemFontOfSize:22];
    self.hostLbl.textColor = [UIColor whiteColor];
    [hdr addSubview:self.hostLbl];

    self.metaLbl = [[UILabel alloc] initWithFrame:CGRectMake(18, 46, hdr.bounds.size.width - 36, 22)];
    self.metaLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.metaLbl.font = [UIFont systemFontOfSize:14];
    self.metaLbl.textColor = ColorFromHex(0x94A3B8);
    [hdr addSubview:self.metaLbl];

    // CPU & RAM row
    CGFloat halfW = (w - 3*pad) / 2.0;
    UIView *cpuCard = [self makeCardWithFrame:CGRectMake(pad, 116, halfW, 130)];
    cpuCard.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleRightMargin;
    [self.scroll addSubview:cpuCard];

    UILabel *cpuTitle = [[UILabel alloc] initWithFrame:CGRectMake(16, 14, halfW - 32, 20)];
    cpuTitle.text = @"PROCESSADOR (CPU)";
    cpuTitle.font = [UIFont boldSystemFontOfSize:12];
    cpuTitle.textColor = ColorFromHex(0x94A3B8);
    [cpuCard addSubview:cpuTitle];

    self.cpuValLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 40, halfW - 32, 46)];
    self.cpuValLbl.font = [UIFont boldSystemFontOfSize:38];
    self.cpuValLbl.textColor = MonCyan();
    [cpuCard addSubview:self.cpuValLbl];

    self.cpuBar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    self.cpuBar.frame = CGRectMake(16, 100, halfW - 32, 6);
    self.cpuBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.cpuBar.trackTintColor = MonDark();
    [cpuCard addSubview:self.cpuBar];

    UIView *ramCard = [self makeCardWithFrame:CGRectMake(2*pad + halfW, 116, halfW, 130)];
    ramCard.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin;
    [self.scroll addSubview:ramCard];

    UILabel *ramTitle = [[UILabel alloc] initWithFrame:CGRectMake(16, 14, halfW - 32, 20)];
    ramTitle.text = @"MEMÓRIA RAM";
    ramTitle.font = [UIFont boldSystemFontOfSize:12];
    ramTitle.textColor = ColorFromHex(0x94A3B8);
    [ramCard addSubview:ramTitle];

    self.ramValLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 40, halfW - 32, 42)];
    self.ramValLbl.font = [UIFont boldSystemFontOfSize:34];
    self.ramValLbl.textColor = MonGreen();
    [ramCard addSubview:self.ramValLbl];

    self.ramSubLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 80, halfW - 32, 18)];
    self.ramSubLbl.font = [UIFont systemFontOfSize:12];
    self.ramSubLbl.textColor = ColorFromHex(0x94A3B8);
    [ramCard addSubview:self.ramSubLbl];

    self.ramBar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    self.ramBar.frame = CGRectMake(16, 104, halfW - 32, 6);
    self.ramBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.ramBar.trackTintColor = MonDark();
    [ramCard addSubview:self.ramBar];

    // Disks Card
    self.disksBox = [self makeCardWithFrame:CGRectMake(pad, 262, w - 2*pad, 190)];
    self.disksBox.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.scroll addSubview:self.disksBox];

    // Services Card
    self.servicesBox = [self makeCardWithFrame:CGRectMake(pad, 468, w - 2*pad, 210)];
    self.servicesBox.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.scroll addSubview:self.servicesBox];

    self.scroll.contentSize = CGSizeMake(w, 700);
}

- (void)updateUI {
    MonitorStore *st = [MonitorStore shared];
    if (st.lastError) {
        self.hostLbl.text = @"Desconectado";
        self.metaLbl.text = st.lastError;
        return;
    }
    NSDictionary *d = st.stats;
    if (d.count == 0) return;

    NSArray *la = SafeArr(d[@"load_avg"]);
    NSString *laStr = la.count >= 3 ? [NSString stringWithFormat:@"%@ / %@ / %@", la[0], la[1], la[2]] : @"-";
    NSString *temp = d[@"temp_c"] && d[@"temp_c"] != [NSNull null] ? [NSString stringWithFormat:@"%@°C", d[@"temp_c"]] : @"--";
    self.hostLbl.text = [NSString stringWithFormat:@"%@  (" SERVER_HOST ")", SafeStr(d[@"hostname"])];
    self.metaLbl.text = [NSString stringWithFormat:@"Uptime: %@   •   Load: %@   •   Temp: %@", SafeStr(d[@"uptime"]), laStr, temp];

    double cpu = [d[@"cpu_percent"] doubleValue];
    self.cpuValLbl.text = [NSString stringWithFormat:@"%.1f%%", cpu];
    self.cpuValLbl.textColor = ColorForPct(cpu);
    self.cpuBar.progress = (float)(cpu / 100.0);
    self.cpuBar.progressTintColor = ColorForPct(cpu);

    NSDictionary *ram = SafeDict(d[@"ram"]);
    double rPct = [ram[@"percent"] doubleValue];
    self.ramValLbl.text = [NSString stringWithFormat:@"%.1f%%", rPct];
    self.ramValLbl.textColor = ColorForPct(rPct);
    self.ramSubLbl.text = [NSString stringWithFormat:@"%@ / %@ MB", SafeNumStr(ram[@"used_mb"]), SafeNumStr(ram[@"total_mb"])];
    self.ramBar.progress = (float)(rPct / 100.0);
    self.ramBar.progressTintColor = ColorForPct(rPct);

    // Rebuild Disks
    for (UIView *sub in self.disksBox.subviews) [sub removeFromSuperview];
    UILabel *dHdr = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, 240, 20)];
    dHdr.text = @"ARMAZENAMENTO (DISCOS)";
    dHdr.font = [UIFont boldSystemFontOfSize:12];
    dHdr.textColor = ColorFromHex(0x94A3B8);
    [self.disksBox addSubview:dHdr];

    NSArray *disks = SafeArr(d[@"disks"]);
    CGFloat bw = self.disksBox.bounds.size.width - 32;
    CGFloat dy = 42;
    for (NSDictionary *dk in disks) {
        double pct = [dk[@"percent"] doubleValue];
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(16, dy, bw, 18)];
        lbl.font = [UIFont boldSystemFontOfSize:13];
        lbl.textColor = [UIColor whiteColor];
        lbl.text = [NSString stringWithFormat:@"%@  —  %@ / %@ GB (%.1f%%)", SafeStr(dk[@"mount"]), SafeNumStr(dk[@"used_gb"]), SafeNumStr(dk[@"total_gb"]), pct];
        [self.disksBox addSubview:lbl];

        UIProgressView *bar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        bar.frame = CGRectMake(16, dy + 24, bw, 6);
        bar.progress = (float)(pct / 100.0);
        bar.trackTintColor = MonDark();
        bar.progressTintColor = ColorForPct(pct);
        [self.disksBox addSubview:bar];
        dy += 46;
    }

    // Rebuild Services
    for (UIView *sub in self.servicesBox.subviews) [sub removeFromSuperview];
    UILabel *sHdr = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, 280, 20)];
    sHdr.text = @"SERVIÇOS & APIS ATIVOS";
    sHdr.font = [UIFont boldSystemFontOfSize:12];
    sHdr.textColor = ColorFromHex(0x94A3B8);
    [self.servicesBox addSubview:sHdr];

    NSArray *svcs = SafeArr(d[@"services"]);
    CGFloat sw = (self.servicesBox.bounds.size.width - 48) / 3.0;
    for (NSInteger i = 0; i < svcs.count; i++) {
        NSDictionary *sv = SafeDict(svcs[i]);
        BOOL ok = [sv[@"online"] boolValue];
        NSInteger col = i % 3;
        NSInteger row = i / 3;
        UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(16 + col * (sw + 8), 44 + row * 48, sw, 38)];
        pill.backgroundColor = MonDark();
        pill.layer.cornerRadius = 6;
        [self.servicesBox addSubview:pill];

        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(10, 14, 10, 10)];
        dot.backgroundColor = ok ? MonGreen() : MonRed();
        dot.layer.cornerRadius = 5;
        [pill addSubview:dot];

        UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(26, 8, sw - 34, 22)];
        name.font = [UIFont boldSystemFontOfSize:13];
        name.textColor = [UIColor whiteColor];
        name.text = [NSString stringWithFormat:@"%@ :%@", SafeStr(sv[@"name"]), SafeNumStr(sv[@"port"])];
        [pill addSubview:name];
    }
}

@end

#pragma mark - Docker Containers

@interface MonitorDockerVC : UITableViewController
@end

@implementation MonitorDockerVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Docker Containers";
    self.tableView.backgroundColor = MonDark();
    self.tableView.separatorColor = ColorFromHex(0x334155);
    self.tableView.rowHeight = 60;
    [[NSNotificationCenter defaultCenter] addObserver:self.tableView selector:@selector(reloadData) name:@"MonitorStatsUpdated" object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self.tableView];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return SafeArr([MonitorStore shared].stats[@"containers"]).count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"DCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"DCell"];
        cell.backgroundColor = MonDark();
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:15];
        cell.detailTextLabel.textColor = ColorFromHex(0x94A3B8);
    }
    NSArray *arr = SafeArr([MonitorStore shared].stats[@"containers"]);
    NSDictionary *c = SafeDict(arr[indexPath.row]);
    BOOL up = [[SafeStr(c[@"state"]) lowercaseString] isEqualToString:@"running"];
    cell.textLabel.text = SafeStr(c[@"name"]);
    cell.detailTextLabel.text = SafeStr(c[@"status"]);
    cell.accessoryView = [ServerAPI makeBadgeWithText:(up ? @"UP" : @"DOWN")
                                              bgColor:(up ? ColorFromHex(0x064E3B) : ColorFromHex(0x7F1D1D))
                                            textColor:(up ? MonGreen() : MonRed())];
    return cell;
}

@end

#pragma mark - AppDelegate

@interface MonitorAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation MonitorAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];
    [UIApplication sharedApplication].idleTimerDisabled = YES;

    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:[[MonitorDashboardVC alloc] init]];
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Painel" image:nil tag:0];
    [ServerAPI styleNavBar:n1 barColor:MonCard() tintColor:MonCyan() titleColor:MonCyan()];

    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:[[MonitorDockerVC alloc] initWithStyle:UITableViewStylePlain]];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Docker" image:nil tag:1];
    [ServerAPI styleNavBar:n2 barColor:MonCard() tintColor:MonCyan() titleColor:[UIColor whiteColor]];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[n1, n2];
    tabs.tabBar.barTintColor = MonCard();
    tabs.tabBar.tintColor = MonCyan();

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
