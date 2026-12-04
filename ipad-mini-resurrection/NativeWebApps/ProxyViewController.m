#import "ProxyViewController.h"

@interface ProxyViewController () <UIWebViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UIWebView *webView;
@property (nonatomic, strong) UITextField *urlField;
@property (nonatomic, copy) NSString *proxyHost;
@property (nonatomic, copy) NSString *mode;
@property (nonatomic, copy) NSString *theme;
@property (nonatomic, copy) NSString *defaultURL;
@property (nonatomic, strong) UIBarButtonItem *modeBtn;
@end

@implementation ProxyViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.edgesForExtendedLayout = UIRectEdgeNone;

    NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
    self.defaultURL = info[@"PRDefaultURL"] ?: @"";
    self.mode = info[@"PRAppMode"] ?: @"read";
    self.theme = info[@"PRDefaultTheme"] ?: @"sepia";
    NSString *savedHost = [[NSUserDefaults standardUserDefaults] stringForKey:@"pr_proxy_host"];
    self.proxyHost = savedHost.length > 0 ? savedHost : (info[@"PRDefaultProxyHost"] ?: @"YOUR_SERVER_IP:8088");

    [self setupNavBar];

    self.webView = [[UIWebView alloc] initWithFrame:self.view.bounds];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView.delegate = self;
    self.webView.scalesPageToFit = YES;
    [self.view addSubview:self.webView];

    [self loadInitialPage];
}

- (void)setupNavBar {
    UIBarButtonItem *backBtn = [[UIBarButtonItem alloc] initWithTitle:@"◀" style:UIBarButtonItemStylePlain target:self action:@selector(goBack)];
    UIBarButtonItem *homeBtn = [[UIBarButtonItem alloc] initWithTitle:@"Inicio" style:UIBarButtonItemStylePlain target:self action:@selector(loadInitialPage)];
    self.navigationItem.leftBarButtonItems = @[backBtn, homeBtn];

    self.urlField = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 360, 30)];
    self.urlField.borderStyle = UITextBorderStyleRoundedRect;
    self.urlField.font = [UIFont systemFontOfSize:14];
    self.urlField.placeholder = @"URL ou busca...";
    self.urlField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.urlField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.urlField.keyboardType = UIKeyboardTypeURL;
    self.urlField.returnKeyType = UIReturnKeyGo;
    self.urlField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.urlField.delegate = self;
    self.navigationItem.titleView = self.urlField;

    NSString *modeTitle = [self.mode isEqualToString:@"visual"] ? @"Chrome" : @"Leitura";
    self.modeBtn = [[UIBarButtonItem alloc] initWithTitle:modeTitle style:UIBarButtonItemStylePlain target:self action:@selector(toggleMode)];
    UIBarButtonItem *themeBtn = [[UIBarButtonItem alloc] initWithTitle:@"Tema" style:UIBarButtonItemStylePlain target:self action:@selector(cycleTheme)];
    UIBarButtonItem *cfgBtn = [[UIBarButtonItem alloc] initWithTitle:@"IP" style:UIBarButtonItemStylePlain target:self action:@selector(configureProxy)];
    self.navigationItem.rightBarButtonItems = @[cfgBtn, themeBtn, self.modeBtn];
}

- (NSString *)encoded:(NSString *)s {
    return [s stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
}

- (void)loadInitialPage {
    if (self.defaultURL.length == 0) {
        NSString *u = [NSString stringWithFormat:@"http://%@/?theme=%@", self.proxyHost, self.theme];
        [self.webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:u]]];
    } else {
        self.urlField.text = self.defaultURL;
        [self loadTargetURL:self.defaultURL];
    }
}

- (void)loadTargetURL:(NSString *)raw {
    NSString *trimmed = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        [self loadInitialPage];
        return;
    }
    NSString *enc = [self encoded:trimmed];
    NSString *endpoint = [self.mode isEqualToString:@"visual"] ? @"visual" : @"read";
    NSString *full = [NSString stringWithFormat:@"http://%@/%@?url=%@&theme=%@", self.proxyHost, endpoint, enc, self.theme];
    [self.webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:full]]];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self loadTargetURL:textField.text];
    return YES;
}

- (void)goBack {
    if (self.webView.canGoBack) {
        [self.webView goBack];
    }
}

- (void)toggleMode {
    self.mode = [self.mode isEqualToString:@"visual"] ? @"read" : @"visual";
    self.modeBtn.title = [self.mode isEqualToString:@"visual"] ? @"Chrome" : @"Leitura";
    if (self.urlField.text.length > 0) {
        [self loadTargetURL:self.urlField.text];
    } else {
        [self loadInitialPage];
    }
}

- (void)cycleTheme {
    if ([self.theme isEqualToString:@"light"]) self.theme = @"sepia";
    else if ([self.theme isEqualToString:@"sepia"]) self.theme = @"dark";
    else self.theme = @"light";

    if (self.urlField.text.length > 0) {
        [self loadTargetURL:self.urlField.text];
    } else {
        [self loadInitialPage];
    }
}

- (void)configureProxy {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Servidor Proxy (Mac)"
                                                                   message:@"Informe IP:Porta do Mac na rede Wi-Fi"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.text = self.proxyHost;
        tf.keyboardType = UIKeyboardTypeURL;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Salvar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *val = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (val.length > 0) {
            self.proxyHost = val;
            [[NSUserDefaults standardUserDefaults] setObject:val forKey:@"pr_proxy_host"];
            [[NSUserDefaults standardUserDefaults] synchronize];
            [self loadInitialPage];
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)webView:(UIWebView *)webView didFailLoadWithError:(NSError *)error {
    if (error.code == NSURLErrorCancelled) return;
    NSString *msg = [NSString stringWithFormat:
        @"<html><body style='font-family:-apple-system,sans-serif;padding:40px;background:#f4ecd8;color:#3b2f23'>"
        @"<h2>Proxy offline em %@</h2>"
        @"<p>Verifique se <code>start_proxy.sh</code> esta rodando no Mac ou toque em <b>IP</b> no canto superior direito para atualizar o endereco.</p>"
        @"<p><small>%@</small></p></body></html>",
        self.proxyHost, error.localizedDescription];
    [self.webView loadHTMLString:msg baseURL:nil];
}

@end
