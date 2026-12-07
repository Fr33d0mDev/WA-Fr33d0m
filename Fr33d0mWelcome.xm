#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

static BOOL gFr33d0mPresenting = NO;

@interface Fr33d0mWelcomeController : UIViewController
@end

@implementation Fr33d0mWelcomeController {
    UIImageView *_portraitView;
    UIImageView *_flagView;
    UILabel *_titleLabel;
    UILabel *_messageLabel;
    UIButton *_closeButton;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.02 green:0.08 blue:0.06 alpha:0.97];

    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor colorWithRed:0.06 green:0.15 blue:0.11 alpha:1.0];
    card.layer.cornerRadius = 22.0;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithRed:0.24 green:0.55 blue:0.36 alpha:0.9].CGColor;
    card.clipsToBounds = YES;
    [self.view addSubview:card];

    _flagView = [[UIImageView alloc] init];
    _flagView.translatesAutoresizingMaskIntoConstraints = NO;
    _flagView.contentMode = UIViewContentModeScaleAspectFit;
    NSString *flagPath = @"/var/jb/Library/Application Support/Fr33d0m/SyrianFlag.png";
    UIImage *flagImage = [UIImage imageWithContentsOfFile:flagPath];
    if (!flagImage) {
        flagImage = [UIImage imageWithContentsOfFile:@"/Library/Application Support/Fr33d0m/SyrianFlag.png"];
    }
    _flagView.image = flagImage;
    [card addSubview:_flagView];

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _titleLabel.text = @"Fr33d0m";
    _titleLabel.textColor = [UIColor whiteColor];
    _titleLabel.font = [UIFont systemFontOfSize:30 weight:UIFontWeightBold];
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:_titleLabel];

    _portraitView = [[UIImageView alloc] init];
    _portraitView.translatesAutoresizingMaskIntoConstraints = NO;
    _portraitView.contentMode = UIViewContentModeScaleAspectFill;
    _portraitView.clipsToBounds = YES;
    _portraitView.layer.cornerRadius = 13.0;
    _portraitView.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1.0];
    NSString *imagePath = @"/var/jb/Library/Application Support/Fr33d0m/AhmadAlSharaa.jpg";
    UIImage *portrait = [UIImage imageWithContentsOfFile:imagePath];
    if (!portrait) {
        portrait = [UIImage imageWithContentsOfFile:@"/Library/Application Support/Fr33d0m/AhmadAlSharaa.jpg"];
    }
    _portraitView.image = portrait;
    [card addSubview:_portraitView];

    _messageLabel = [[UILabel alloc] init];
    _messageLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _messageLabel.text = @"Since Syria is Free, we celebrate the memory of its Fr33d0m every 8 December by making WhatsApp free from Meta's restrictions introduced after 30 November.\n\nWA Fr33d0m helps keep WhatsApp and WhatsApp Business working on devices running iOS 15.5 and earlier.\n\nThis celebration popup will appear during December 2026 only.";
    _messageLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
    _messageLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    _messageLabel.textAlignment = NSTextAlignmentCenter;
    _messageLabel.numberOfLines = 0;
    [card addSubview:_messageLabel];

    _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _closeButton.translatesAutoresizingMaskIntoConstraints = NO;
    [_closeButton setTitle:@"Celebrate Fr33d0m" forState:UIControlStateNormal];
    [_closeButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _closeButton.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    _closeButton.backgroundColor = [UIColor colorWithRed:0.10 green:0.48 blue:0.27 alpha:1.0];
    _closeButton.layer.cornerRadius = 12.0;
    [_closeButton addTarget:self action:@selector(dismissWelcome) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:_closeButton];

    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [card.widthAnchor constraintLessThanOrEqualToAnchor:self.view.widthAnchor constant:-32.0],
        [card.widthAnchor constraintEqualToConstant:340.0],
        [_flagView.topAnchor constraintEqualToAnchor:card.topAnchor constant:17.0],
        [_flagView.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [_flagView.widthAnchor constraintEqualToConstant:180.0],
        [_flagView.heightAnchor constraintEqualToConstant:90.0],
        [_titleLabel.topAnchor constraintEqualToAnchor:_flagView.bottomAnchor constant:5.0],
        [_titleLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12.0],
        [_titleLabel.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12.0],
        [_titleLabel.heightAnchor constraintEqualToConstant:38.0],
        [_portraitView.topAnchor constraintEqualToAnchor:_titleLabel.bottomAnchor constant:12.0],
        [_portraitView.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16.0],
        [_portraitView.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16.0],
        [_portraitView.heightAnchor constraintEqualToConstant:191.0],
        [_messageLabel.topAnchor constraintEqualToAnchor:_portraitView.bottomAnchor constant:15.0],
        [_messageLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20.0],
        [_messageLabel.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20.0],
        [_closeButton.topAnchor constraintEqualToAnchor:_messageLabel.bottomAnchor constant:16.0],
        [_closeButton.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20.0],
        [_closeButton.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20.0],
        [_closeButton.heightAnchor constraintEqualToConstant:46.0],
        [_closeButton.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-18.0]
    ]];
}

- (void)dismissWelcome {
    [self dismissViewControllerAnimated:YES completion:^{
        gFr33d0mPresenting = NO;
    }];
}
@end

static UIViewController *Fr33d0mTopController(void) {
    UIApplication *app = [UIApplication sharedApplication];
    UIWindow *keyWindow = nil;

    for (UIScene *scene in app.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        for (UIWindow *window in windowScene.windows) {
            if (window.isKeyWindow) {
                keyWindow = window;
                break;
            }
        }
        if (keyWindow) break;
    }

    UIViewController *controller = keyWindow.rootViewController;
    while (controller.presentedViewController) {
        controller = controller.presentedViewController;
    }
    return controller;
}

static void Fr33d0mShowWelcome(void) {
    NSDateComponents *dateComponents = [[NSCalendar currentCalendar]
        components:(NSCalendarUnitYear | NSCalendarUnitMonth)
        fromDate:[NSDate date]];

    if (dateComponents.year != 2026 || dateComponents.month != 12) return;

    if (gFr33d0mPresenting) return;

    UIViewController *top = Fr33d0mTopController();
    if (!top || top.view.window == nil) return;

    gFr33d0mPresenting = YES;
    Fr33d0mWelcomeController *welcome = [[Fr33d0mWelcomeController alloc] init];
    welcome.modalPresentationStyle = UIModalPresentationOverFullScreen;
    welcome.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    [top presentViewController:welcome animated:YES completion:nil];
}

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"net.whatsapp.WhatsApp"] &&
            ![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"net.whatsapp.WhatsAppSMB"]) {
            return;
        }
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(__unused NSNotification *note) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                Fr33d0mShowWelcome();
            });
        }];
    }
}
