#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

@interface VoopoController : UIViewController <WKNavigationDelegate>
@property(nonatomic,strong) WKWebView *web;
@end

@implementation VoopoController
- (void)loadView {
    WKWebViewConfiguration *config = [WKWebViewConfiguration new];
    config.allowsInlineMediaPlayback = YES;
    config.defaultWebpagePreferences.allowsContentJavaScript = YES;
    self.web = [[WKWebView alloc] initWithFrame:CGRectZero configuration:config];
    self.web.navigationDelegate = self;
    self.web.opaque = NO;
    self.web.backgroundColor = [UIColor colorWithRed:0.06 green:0.1 blue:0.12 alpha:1];
    self.web.scrollView.scrollEnabled = NO;
    self.web.scrollView.bounces = NO;
    self.web.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.view = self.web;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    NSURL *game = [[NSBundle mainBundle] URLForResource:@"index" withExtension:@"html" subdirectory:@"Game"];
    if (game) [self.web loadFileURL:game allowingReadAccessToURL:[game URLByDeletingLastPathComponent]];
    else [self.web loadHTMLString:@"<meta name='viewport' content='width=device-width'><body style='background:#10191f;color:white;font:18px system-ui;padding:40px'>No se encontraron los archivos del juego. Reinstala la IPA.</body>" baseURL:nil];
}
- (BOOL)prefersStatusBarHidden {return YES;}
- (BOOL)prefersHomeIndicatorAutoHidden {return YES;}
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {return UIInterfaceOrientationMaskLandscape;}
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation {return UIInterfaceOrientationLandscapeRight;}
- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    NSLog(@"Voopo City navigation error: %@", error.localizedDescription);
}
@end
@interface VoopoApp : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation VoopoApp
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [VoopoController new];
    [self.window makeKeyAndVisible];
    return YES;
}
- (UIInterfaceOrientationMask)application:(UIApplication *)application supportedInterfaceOrientationsForWindow:(UIWindow *)window {return UIInterfaceOrientationMaskLandscape;}
@end

int main(int argc,char *argv[]) {
    @autoreleasepool {return UIApplicationMain(argc,argv,nil,NSStringFromClass([VoopoApp class]));}
}
