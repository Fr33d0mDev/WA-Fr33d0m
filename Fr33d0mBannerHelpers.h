// Shared OS-update banner & Quick Promotion detection helpers for Fr33d0m (Full & Lite).
#pragma once
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>

static BOOL fr33d0m_isProxyObject(id obj) {
    if (!obj) return YES;
    Class cls = object_getClass(obj);
    if (!cls || class_isMetaClass(cls)) return YES;
    Class proxyClass = [NSProxy class];
    while (cls) {
        if (cls == proxyClass) return YES;
        cls = class_getSuperclass(cls);
    }
    return NO;
}

static BOOL fr33d0m_inheritsFromNSObject(Class cls) {
    Class root = [NSObject class];
    while (cls) {
        if (cls == root) return YES;
        cls = class_getSuperclass(cls);
    }
    return NO;
}

static BOOL fr33d0m_textIsOSUpdateWarning(NSString *text) {
    if (!text || fr33d0m_isProxyObject(text) || ![text isKindOfClass:[NSString class]] || text.length == 0) return NO;
    if ([text localizedCaseInsensitiveContainsString:@"iOS update required"] ||
        [text localizedCaseInsensitiveContainsString:@"Update your software to protect your account"] ||
        [text localizedCaseInsensitiveContainsString:@"software to log back in"] ||
        [text localizedCaseInsensitiveContainsString:@"Update your phone's software"] ||
        [text localizedCaseInsensitiveContainsString:@"Update your phone to a newer version of iOS"] ||
        [text localizedCaseInsensitiveContainsString:@"stop supporting this version of iOS"] ||
        [text localizedCaseInsensitiveContainsString:@"Update to the latest version of iOS"] ||
        [text localizedCaseInsensitiveContainsString:@"unsupported version of iOS"] ||
        [text localizedCaseInsensitiveContainsString:@"WhatsApp will stop supporting"] ||
        [text localizedCaseInsensitiveContainsString:@"no longer supports older versions of iOS"] ||
        [text localizedCaseInsensitiveContainsString:@"no longer supports your phone"] ||
        [text localizedCaseInsensitiveContainsString:@"Settings > General > Software Update"]) {
        return YES;
    }
    BOOL mentionsOS = ([text localizedCaseInsensitiveContainsString:@"iOS"] ||
                       [text localizedCaseInsensitiveContainsString:@"operating system"] ||
                       [text localizedCaseInsensitiveContainsString:@"phone's software"] ||
                       [text localizedCaseInsensitiveContainsString:@"device's software"] ||
                       [text localizedCaseInsensitiveContainsString:@"your software"]);
    if (mentionsOS &&
        ([text localizedCaseInsensitiveContainsString:@"Software Update"] ||
         [text localizedCaseInsensitiveContainsString:@"protect your account"] ||
         [text localizedCaseInsensitiveContainsString:@"security update"] ||
         [text localizedCaseInsensitiveContainsString:@"continue using WhatsApp"] ||
         [text localizedCaseInsensitiveContainsString:@"newer version"] ||
         [text localizedCaseInsensitiveContainsString:@"latest version"] ||
         [text localizedCaseInsensitiveContainsString:@"outdated"])) {
        return YES;
    }
    return NO;
}

static BOOL fr33d0m_urlIsOSUpdateTarget(NSString *urlStr) {
    if (!urlStr || fr33d0m_isProxyObject(urlStr) || ![urlStr isKindOfClass:[NSString class]] || urlStr.length == 0) return NO;
    if ([urlStr localizedCaseInsensitiveContainsString:@"SOFTWARE_UPDATE"] ||
        [urlStr localizedCaseInsensitiveContainsString:@"about-supported-operating-systems"] ||
        [urlStr localizedCaseInsensitiveContainsString:@"supported-operating-systems"]) {
        return YES;
    }
    if ([urlStr localizedCaseInsensitiveContainsString:@"faq.whatsapp.com"] &&
        ([urlStr containsString:@"235550611220347"] ||
         [urlStr containsString:@"525561442958906"] ||
         [urlStr containsString:@"1464212650794302"])) {
        return YES;
    }
    return NO;
}

static id fr33d0m_safeObjectProperty(id obj, SEL sel) {
    if (!obj || !sel || fr33d0m_isProxyObject(obj)) return nil;
    Class cls = object_getClass(obj);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m && fr33d0m_inheritsFromNSObject(cls)) {
        @try {
            if ([cls resolveInstanceMethod:sel]) {
                m = class_getInstanceMethod(cls, sel);
            }
        } @catch (NSException *e) {
            return nil;
        }
    }
    if (!m || method_getNumberOfArguments(m) != 2) return nil;
    char retType[16] = {0};
    method_getReturnType(m, retType, sizeof(retType));
    if (retType[0] != '@') return nil;
    @try {
        id val = ((id (*)(id, SEL))objc_msgSend)(obj, sel);
        if (!val || fr33d0m_isProxyObject(val)) return nil;
        return val;
    } @catch (NSException *e) {}
    return nil;
}

static NSString *fr33d0m_safeStringProperty(id obj, SEL sel) {
    id val = fr33d0m_safeObjectProperty(obj, sel);
    if (!val) return nil;
    @try {
        if ([val isKindOfClass:[NSString class]]) return (NSString *)val;
        if ([val isKindOfClass:[NSAttributedString class]]) return [(NSAttributedString *)val string];
    } @catch (NSException *e) {}
    return nil;
}

static BOOL fr33d0m_isOSUpdateQuickPromotion(id promo) {
    if (!promo) return NO;
    id creative = fr33d0m_safeObjectProperty(promo, NSSelectorFromString(@"qpCreative"));
    if (!creative) return NO;

    NSArray<NSString *> *textSels = @[@"title", @"content", @"header", @"footer"];
    for (NSString *selName in textSels) {
        NSString *s = fr33d0m_safeStringProperty(creative, NSSelectorFromString(selName));
        if (fr33d0m_textIsOSUpdateWarning(s)) return YES;
    }

    NSArray<NSString *> *actionSels = @[@"primaryAction", @"secondaryAction"];
    for (NSString *selName in actionSels) {
        id action = fr33d0m_safeObjectProperty(creative, NSSelectorFromString(selName));
        if (!action) continue;
        if (fr33d0m_textIsOSUpdateWarning(fr33d0m_safeStringProperty(action, NSSelectorFromString(@"title")))) {
            return YES;
        }
        if (fr33d0m_urlIsOSUpdateTarget(fr33d0m_safeStringProperty(action, NSSelectorFromString(@"URL"))) ||
            fr33d0m_urlIsOSUpdateTarget(fr33d0m_safeStringProperty(action, NSSelectorFromString(@"fallbackURL")))) {
            return YES;
        }
    }

    id bullets = fr33d0m_safeObjectProperty(creative, NSSelectorFromString(@"bulletListArray"));
    if ([bullets isKindOfClass:[NSArray class]]) {
        for (id bullet in (NSArray *)bullets) {
            if (fr33d0m_textIsOSUpdateWarning(fr33d0m_safeStringProperty(bullet, NSSelectorFromString(@"title"))) ||
                fr33d0m_textIsOSUpdateWarning(fr33d0m_safeStringProperty(bullet, NSSelectorFromString(@"subtitle")))) {
                return YES;
            }
        }
    }
    return NO;
}

static NSArray *fr33d0m_filterOSUpdatePromotions(NSArray *promotions) {
    if (!promotions || fr33d0m_isProxyObject(promotions) || ![promotions isKindOfClass:[NSArray class]] || promotions.count == 0) return promotions;
    NSMutableArray *filtered = nil;
    for (NSUInteger i = 0; i < promotions.count; i++) {
        id promo = promotions[i];
        if (fr33d0m_isOSUpdateQuickPromotion(promo)) {
            if (!filtered) {
                filtered = [NSMutableArray arrayWithCapacity:promotions.count - 1];
                for (NSUInteger j = 0; j < i; j++) {
                    [filtered addObject:promotions[j]];
                }
            }
        } else if (filtered) {
            [filtered addObject:promo];
        }
    }
    return filtered ? [filtered copy] : promotions;
}

static BOOL fr33d0m_bannerViewContainsOSUpdateWarning(UIView *v, int depth, BOOL allowTableCells) {
    if (!v || depth > 10 || fr33d0m_isProxyObject(v)) return NO;
    if ([v isKindOfClass:[UITabBar class]] || [v isKindOfClass:[UINavigationBar class]]) {
        return NO;
    }
    if (!allowTableCells && ([v isKindOfClass:[UITableView class]] || [v isKindOfClass:[UITableViewCell class]])) {
        return NO;
    }

    if ([v isKindOfClass:[UILabel class]]) {
        UILabel *lbl = (UILabel *)v;
        if (fr33d0m_textIsOSUpdateWarning(lbl.text) ||
            fr33d0m_textIsOSUpdateWarning(lbl.attributedText.string)) {
            return YES;
        }
    } else if ([v isKindOfClass:[UITextView class]]) {
        UITextView *tv = (UITextView *)v;
        if (fr33d0m_textIsOSUpdateWarning(tv.text) ||
            fr33d0m_textIsOSUpdateWarning(tv.attributedText.string)) {
            return YES;
        }
    } else if ([v isKindOfClass:[UIButton class]]) {
        UIButton *btn = (UIButton *)v;
        if (fr33d0m_textIsOSUpdateWarning(btn.currentTitle) ||
            fr33d0m_textIsOSUpdateWarning(btn.currentAttributedTitle.string)) {
            return YES;
        }
    } else {
        // Handles custom WhatsApp text views such as WDSAttributedLabel (UIView subclass with -text)
        // and WDSInsetBanner (with -config returning WDSBannerConfiguration having -title and -body).
        if (fr33d0m_textIsOSUpdateWarning(fr33d0m_safeStringProperty(v, @selector(text))) ||
            fr33d0m_textIsOSUpdateWarning(fr33d0m_safeStringProperty(v, @selector(attributedText)))) {
            return YES;
        }
        id cfg = fr33d0m_safeObjectProperty(v, NSSelectorFromString(@"config"));
        if (cfg) {
            if (fr33d0m_textIsOSUpdateWarning(fr33d0m_safeStringProperty(cfg, NSSelectorFromString(@"title"))) ||
                fr33d0m_textIsOSUpdateWarning(fr33d0m_safeStringProperty(cfg, NSSelectorFromString(@"body")))) {
                return YES;
            }
        }
    }

    @try {
        if (fr33d0m_textIsOSUpdateWarning(v.accessibilityLabel) ||
            fr33d0m_textIsOSUpdateWarning(v.accessibilityValue)) {
            return YES;
        }
    } @catch (NSException *e) {}

    for (UIView *sub in v.subviews) {
        if (fr33d0m_bannerViewContainsOSUpdateWarning(sub, depth + 1, allowTableCells)) {
            return YES;
        }
    }
    return NO;
}
