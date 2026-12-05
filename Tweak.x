#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <Photos/Photos.h>
#import <AudioToolbox/AudioToolbox.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <CoreData/CoreData.h>
#include <dlfcn.h>
#if __has_feature(ptrauth_calls)
#include <ptrauth.h>
#endif
#include <math.h>
#import "JailedHook.h"
#ifndef FR33D0M_JAILED
#include <substrate.h>
#endif
#include <sys/sysctl.h>
#include <sys/stat.h>
#include <stdio.h>
#include <limits.h>
#include <string.h>
#include <errno.h>
#include <os/lock.h>
#import "Settings.h"
#import "Fr33d0mShared.h"
#import "Fr33d0mBannerHelpers.h"

static NSInteger fr33d0m_configuredProfile(void) { return [Fr33d0mSettings sharedSettings].spoofProfile; }
#import "Fr33d0mVersionRuntime.h"

NSString *fr33d0m_activeNetworkOSVersion(void) {
    fr33d0m_initSpoofConfig();
    return gNetworkOSVersion ?: @"Unknown";
}

NSString *fr33d0m_activeNetworkOSBuild(void) {
    fr33d0m_initSpoofConfig();
    return gNetworkOSBuild ?: @"Unknown";
}

NSString *fr33d0m_activeRuntimeOSVersion(void) {
    fr33d0m_initSpoofConfig();
    return gRealVersionStr ?: @"Unknown";
}

NSString *fr33d0m_deviceMachineIdentifier(void) {
    fr33d0m_initSpoofConfig();
    return gDeviceMachine ?: @"Unknown";
}

// Forward declarations of WhatsApp internal classes
@interface WASettingsViewController : UIViewController
- (UITableView *)tableView;
- (void)fr33d0m_setupSettingsUI;
- (void)fr33d0m_openSettingsModal;
@end

@interface WAChatViewController : UIViewController
- (id)chatSession;
- (id)chatJID;
@end

static NSString *fr33d0m_stringFromJID(id jidObj) {
    if (!jidObj) return @"";
    if ([jidObj isKindOfClass:[NSString class]]) {
        return (NSString *)jidObj;
    }
    if ([jidObj respondsToSelector:@selector(stringValue)]) {
        id str = [jidObj performSelector:@selector(stringValue)];
        if ([str isKindOfClass:[NSString class]] && ((NSString *)str).length > 0) return (NSString *)str;
    }
    if ([jidObj respondsToSelector:@selector(rawString)]) {
        id str = [jidObj performSelector:@selector(rawString)];
        if ([str isKindOfClass:[NSString class]] && ((NSString *)str).length > 0) return (NSString *)str;
    }
    return [NSString stringWithFormat:@"%@", jidObj];
}

@interface WAMessage : NSObject
- (NSString *)text;
- (void)setText:(NSString *)text;
- (NSString *)chatJID;
- (BOOL)isViewOnce;
- (BOOL)isViewOnceOpened;
- (void)setViewOnceOpened:(BOOL)opened;
- (BOOL)isPTT;
- (BOOL)isAudioOrViewOnceAudio;
- (BOOL)canSaveMedia;
- (BOOL)canForwardMedia;
- (BOOL)isEligibleForPlayedReceipts;
- (NSString *)mediaPath;
@end

@interface WAChatStorage : NSObject
- (void)revokeIncomingMessage:(WAMessage *)message updatedStanzaID:(id)arg2 outOfOrder:(BOOL)arg3 revokeDate:(NSDate *)date deferAction:(id)arg5;
- (BOOL)canPinChatSession:(id)arg1;
@end

static void fr33d0m_updateTabsForController(UITabBarController *tbc);

@interface WAChatSession : NSObject
- (BOOL)canPinLocally;
- (BOOL)canPin;
@end

@interface WAForwardPickerViewController : UIViewController
- (long long)forwardLimit;
- (BOOL)areMessagesWithinForwardLimit:(id)arg1;
- (void)configureForRaisedFanoutLimit:(long long)limit;
@end

@interface WAForwardPickerViewControllerMain : WAForwardPickerViewController
@end

@interface XMPPConnectionMain : NSObject
- (void)sendReadReceiptsForMessagesIfNeeded:(NSArray *)messages;
- (void)sendPresenceWithNickname:(id)arg1;
- (void)presenceController:(id)arg1 presenceDidChangeTo:(unsigned long long)arg2;
- (void)presenceController:(id)arg1 sendStanza:(id)arg2;
@end

@interface WAChatManager : NSObject
- (void)changeOutgoingChatState:(unsigned long long)arg1 forJID:(id)arg2;
- (void)changeOutgoingChatState:(unsigned long long)arg1 forChatJID:(id)arg2;
- (void)sendMessage:(id)msg;
- (XMPPConnectionMain *)xmppConnection;
@end

@interface WACallManager : NSObject
- (void)internalAttemptOutgoingVoiceCallWithJIDs:(id)contactJIDs callUISource:(int)arg2 withVideo:(BOOL)isVideo groupJID:(id)arg4;
@end

@interface WAActionSheetPresenter : NSObject
- (void)addButtonWithTitle:(NSString *)title image:(UIImage *)image useBoldText:(BOOL)useBoldText handler:(void (^)(id action))handler;
@end

@interface WAStatusViewerViewController : UIViewController
- (id)currentStatusItem;
- (id)displayedStatus;
- (void)addButtonsToActionSheet:(WAActionSheetPresenter *)actionSheet forIncomingStatusMessage:(id)arg2;
@end

@interface WDSActionConfiguration : NSProxy
+ (id)actionWithTitle:(NSString *)title callback:(void (^)(void))callback;
@end

@interface WDSActionGroupConfiguration : NSProxy
- (instancetype)initWithActions:(NSArray *)actions;
@end

@interface WDSMenuConfiguration : NSProxy
+ (id)deferredWithTitle:(NSString *)title groups:(NSArray *(^)(void))groups;
@end

@interface Fr33d0mStatusModelProbe : NSObject
- (BOOL)isFromMe;
- (id)statusModel;
- (id)message;
- (NSString *)mediaPath;
- (NSURL *)mediaFilePathURL;
- (NSString *)pjpegTemporaryMediaPath;
@end

@interface WAMediaUploader : NSObject
- (BOOL)shouldCompressMedia;
@end

@interface WARootViewController : UIViewController
- (bool)isBuildExpired;
- (void)expireBuild;
@end

@interface WhatsAppAppDelegate : NSObject
- (bool)isBuildExpired;
@end

@interface WARootViewControllerInitializationManager : NSObject
- (bool)isBuildExpired;
- (void)setBuildExpiredByServer;
@end

@interface WamEventDaily : NSObject
- (double)iphone_jailbroken;
- (NSString *)os_build_number;
- (void)setOs_build_number:(NSString *)build;
@end

// -------------------------------------------------------------
// 1. Dual-Layer OS Version & Build Hooks
// -------------------------------------------------------------
static NSData *gSystemVersionSnapshotData;
static char gSystemVersionSnapshotCStr[PATH_MAX] = {0};

static FILE *(*_orig_fopen)(const char *, const char *) = NULL;
static FILE *(*_orig_fopen_darwin_extsn)(const char *, const char *) = NULL;
static CFReadStreamRef (*_orig_CFReadStreamCreateWithFile)(CFAllocatorRef, CFURLRef) = NULL;

static BOOL fr33d0m_isSystemVersionPath(id pathOrURL) {
    NSString *p = nil;
    if ([pathOrURL isKindOfClass:[NSURL class]]) {
        NSURL *u = (NSURL *)pathOrURL;
        if (!u.isFileURL) return NO;
        p = u.path;
    } else if ([pathOrURL isKindOfClass:[NSString class]]) {
        p = (NSString *)pathOrURL;
    }
    if (!p.length) return NO;
    return [[p stringByStandardizingPath] isEqualToString:@"/System/Library/CoreServices/SystemVersion.plist"];
}

static NSDictionary *fr33d0m_rewriteSystemVersionDict(NSDictionary *dict) {
    if (![dict isKindOfClass:[NSDictionary class]]) return dict;
    fr33d0m_initSpoofConfig();
    if (!gShouldSpoofNetwork) return dict;
    NSMutableDictionary *mut = [dict mutableCopy];
    mut[@"ProductBuildVersion"] = gNetworkOSBuild;
    return [dict isKindOfClass:[NSMutableDictionary class]] ? mut : [mut copy];
}

static NSData *fr33d0m_rewriteSystemVersionData(NSData *data, id pathOrURL) {
    if (!data || !fr33d0m_isSystemVersionPath(pathOrURL)) return data;
    NSPropertyListFormat fmt = NSPropertyListXMLFormat_v1_0;
    id parsed = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:&fmt error:nil];
    NSDictionary *rewritten = [parsed isKindOfClass:[NSDictionary class]] ? fr33d0m_rewriteSystemVersionDict(parsed) : nil;
    NSData *outData = (rewritten && rewritten != parsed) ? [NSPropertyListSerialization dataWithPropertyList:rewritten format:fmt options:0 error:nil] : nil;
    if (!outData) return data;
    return [data isKindOfClass:[NSMutableData class]] ? [outData mutableCopy] : outData;
}

static void fr33d0m_prepareSystemVersionSnapshot(void) {
    if (!gShouldSpoofNetwork) return;
    NSData *data = [NSData dataWithContentsOfFile:@"/System/Library/CoreServices/SystemVersion.plist"];
    if (!data) return;
    NSPropertyListFormat fmt = NSPropertyListXMLFormat_v1_0;
    id parsed = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:&fmt error:nil];
    NSDictionary *rewritten = [parsed isKindOfClass:[NSDictionary class]] ? fr33d0m_rewriteSystemVersionDict(parsed) : nil;
    if (!rewritten || rewritten == parsed) return;
    NSData *outData = [NSPropertyListSerialization dataWithPropertyList:rewritten format:fmt options:0 error:nil];
    if (!outData) return;
    gSystemVersionSnapshotData = outData;
    NSString *caches = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
    if (!caches.length) return;
    NSString *dir = [caches stringByAppendingPathComponent:@"Fr33d0m"];
    NSString *path = [dir stringByAppendingPathComponent:@"SystemVersion.plist"];
    if ([[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil] &&
        [outData writeToFile:path options:NSDataWritingAtomic error:nil]) {
        chmod(path.fileSystemRepresentation, 0644);
        snprintf(gSystemVersionSnapshotCStr, sizeof(gSystemVersionSnapshotCStr), "%s", path.fileSystemRepresentation);
    }
}

static FILE *fr33d0m_redirectFopen(const char *path, const char *mode, FILE *(*origFn)(const char *, const char *)) {
    FILE *(*fn)(const char *, const char *) = origFn ?: fopen;
    if (gSystemVersionSnapshotCStr[0] != '\0' && path && mode && mode[0] == 'r' && !strchr(mode, '+')) {
        if (strcmp(path, "/System/Library/CoreServices/SystemVersion.plist") == 0 ||
            strcmp(path, "/System/Library/CoreServices//SystemVersion.plist") == 0) {
            FILE *file = fn(gSystemVersionSnapshotCStr, mode);
            if (file) return file;
        }
    }
    return fn(path, mode);
}

static FILE *_new_fopen(const char *path, const char *mode) {
    return fr33d0m_redirectFopen(path, mode, _orig_fopen);
}

static FILE *_new_fopen_darwin_extsn(const char *path, const char *mode) {
    return fr33d0m_redirectFopen(path, mode, _orig_fopen_darwin_extsn ?: _orig_fopen);
}

static CFReadStreamRef _new_CFReadStreamCreateWithFile(CFAllocatorRef alloc, CFURLRef url) {
    if (gSystemVersionSnapshotData && url && fr33d0m_isSystemVersionPath((__bridge NSURL *)url)) {
        // The immutable backing data outlives the stream.
        CFReadStreamRef stream = CFReadStreamCreateWithBytesNoCopy(alloc, gSystemVersionSnapshotData.bytes,
            (CFIndex)gSystemVersionSnapshotData.length, kCFAllocatorNull);
        if (stream) return stream;
    }
    return (_orig_CFReadStreamCreateWithFile ?: CFReadStreamCreateWithFile)(alloc, url);
}

%hook NSDictionary

+ (NSDictionary *)dictionaryWithContentsOfFile:(NSString *)path {
    NSDictionary *res = %orig(path);
    return fr33d0m_isSystemVersionPath(path) ? fr33d0m_rewriteSystemVersionDict(res) : res;
}

- (instancetype)initWithContentsOfFile:(NSString *)path {
    id res = %orig(path);
    return fr33d0m_isSystemVersionPath(path) ? fr33d0m_rewriteSystemVersionDict(res) : res;
}

+ (NSDictionary *)dictionaryWithContentsOfURL:(NSURL *)url {
    NSDictionary *res = %orig(url);
    return fr33d0m_isSystemVersionPath(url) ? fr33d0m_rewriteSystemVersionDict(res) : res;
}

+ (NSDictionary *)dictionaryWithContentsOfURL:(NSURL *)url error:(NSError **)error {
    NSDictionary *res = %orig(url, error);
    return fr33d0m_isSystemVersionPath(url) ? fr33d0m_rewriteSystemVersionDict(res) : res;
}

%end

%hook NSData

+ (instancetype)dataWithContentsOfFile:(NSString *)path {
    id res = %orig(path);
    return fr33d0m_rewriteSystemVersionData(res, path);
}

+ (instancetype)dataWithContentsOfFile:(NSString *)path options:(NSDataReadingOptions)mask error:(NSError **)errorPtr {
    id res = %orig(path, mask, errorPtr);
    return fr33d0m_rewriteSystemVersionData(res, path);
}

+ (instancetype)dataWithContentsOfURL:(NSURL *)url {
    id res = %orig(url);
    return fr33d0m_rewriteSystemVersionData(res, url);
}

+ (instancetype)dataWithContentsOfURL:(NSURL *)url options:(NSDataReadingOptions)mask error:(NSError **)errorPtr {
    id res = %orig(url, mask, errorPtr);
    return fr33d0m_rewriteSystemVersionData(res, url);
}

%end

// -------------------------------------------------------------
// 2. WhatsApp In-App Settings Injection (Top Bar & Table Card)
// -------------------------------------------------------------
%hook WASettingsViewController

- (void)viewDidLoad {
    %orig;
    [self fr33d0m_setupSettingsUI];
}

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    [self fr33d0m_setupSettingsUI];
    if (self.tabBarController) {
        fr33d0m_updateTabsForController(self.tabBarController);
    }
}

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    [self fr33d0m_setupSettingsUI];
}

%new
- (void)fr33d0m_setupSettingsUI {
    @try {
        // 1. Navigation Bar Shield Button (Top Bar)
        if (self.navigationItem.leftBarButtonItem.tag != 99911) {
            UIImage *img = nil;
            if (@available(iOS 13.0, *)) {
                img = [UIImage systemImageNamed:@"shield.lefthalf.filled"];
            }
            UIBarButtonItem *shieldBtn = [[UIBarButtonItem alloc] initWithImage:img style:UIBarButtonItemStylePlain target:self action:@selector(fr33d0m_openSettingsModal)];
            shieldBtn.tag = 99911;
            if (@available(iOS 13.0, *)) {
                shieldBtn.tintColor = [UIColor systemGreenColor];
            }
            self.navigationItem.leftBarButtonItem = shieldBtn;
        }

        // 2. Table Footer Card (Bottom of Settings list)
        if ([self respondsToSelector:@selector(tableView)]) {
            UITableView *tv = [self tableView];
            if (tv && (!tv.tableFooterView || tv.tableFooterView.tag != 99912)) {
                CGFloat width = tv.bounds.size.width > 0 ? tv.bounds.size.width : [UIScreen mainScreen].bounds.size.width;
                UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 85)];
                footer.tag = 99912;
                footer.backgroundColor = [UIColor clearColor];

                UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
                btn.frame = CGRectMake(16, 12, width - 32, 54);
                btn.autoresizingMask = UIViewAutoresizingFlexibleWidth;
                if (@available(iOS 13.0, *)) {
                    btn.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
                } else {
                    btn.backgroundColor = [UIColor whiteColor];
                }
                btn.layer.cornerRadius = 12;
                btn.clipsToBounds = YES;

                // Shield Icon
                UIImageView *icon = [[UIImageView alloc] initWithFrame:CGRectMake(14, 15, 24, 24)];
                if (@available(iOS 13.0, *)) {
                    icon.image = [UIImage systemImageNamed:@"shield.lefthalf.filled"];
                    icon.tintColor = [UIColor systemGreenColor];
                }
                [btn addSubview:icon];

                // Title Label
                UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(48, 8, btn.frame.size.width - 80, 20)];
                titleLbl.text = @"Fr33d0m Settings";
                titleLbl.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
                titleLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
                if (@available(iOS 13.0, *)) {
                    titleLbl.textColor = [UIColor labelColor];
                } else {
                    titleLbl.textColor = [UIColor blackColor];
                }
                [btn addSubview:titleLbl];

                // Subtitle Label
                UILabel *subLbl = [[UILabel alloc] initWithFrame:CGRectMake(48, 29, btn.frame.size.width - 80, 16)];
                subLbl.text = @"Privacy, stealth, media & bypass options";
                subLbl.font = [UIFont systemFontOfSize:12];
                subLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
                if (@available(iOS 13.0, *)) {
                    subLbl.textColor = [UIColor secondaryLabelColor];
                } else {
                    subLbl.textColor = [UIColor grayColor];
                }
                [btn addSubview:subLbl];

                // Chevron Arrow
                UIImageView *arrow = [[UIImageView alloc] initWithFrame:CGRectMake(btn.frame.size.width - 24, 19, 12, 16)];
                arrow.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
                if (@available(iOS 13.0, *)) {
                    arrow.image = [UIImage systemImageNamed:@"chevron.right"];
                    arrow.tintColor = [UIColor tertiaryLabelColor];
                }
                [btn addSubview:arrow];

                __weak WASettingsViewController *weakSelf = self;
                [btn addTarget:weakSelf action:@selector(fr33d0m_openSettingsModal) forControlEvents:UIControlEventTouchUpInside];

                [footer addSubview:btn];
                tv.tableFooterView = footer;
            }
        }
    } @catch (NSException *e) {
        NSLog(@"[Fr33d0m] Error setting up Settings UI: %@", e);
    }
}

%new
- (void)fr33d0m_openSettingsModal {
    Fr33d0mSettingsViewController *settingsVC = [[Fr33d0mSettingsViewController alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    
    UIViewController *presenter = self;
    while (presenter.presentedViewController) {
        presenter = presenter.presentedViewController;
    }
    [presenter presentViewController:nav animated:YES completion:nil];
}

%end

// -------------------------------------------------------------
// 3. Privacy & Stealth: Manual Blue Ticks & Anonymous Status
// -------------------------------------------------------------
static NSMutableDictionary<NSString *, NSMutableArray *> *gPendingReadReceipts = nil;
static NSObject *gPendingReceiptsLock = nil;
static NSString *const kFr33d0mFlushingReceipts = @"Fr33d0mFlushingReceipts";
static __weak XMPPConnectionMain *gLastXMPPConnection = nil;
static __weak id gLastSentMsg = nil;
static os_unfair_lock gLastSentMsgLock = OS_UNFAIR_LOCK_INIT;

static NSObject *fr33d0m_receiptsLock(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        gPendingReceiptsLock = [[NSObject alloc] init];
    });
    return gPendingReceiptsLock;
}

static const NSUInteger kFr33d0mMaxPendingReceiptsPerChat = 500;

static BOOL fr33d0m_isStatusJID(NSString *jid) {
    return [jid containsString:@"status@broadcast"] || [jid isEqualToString:@"status"];
}

// Core Data objects can be deleted (chat cleared, message revoked) while queued; never hand those back to WhatsApp.
static BOOL fr33d0m_isLiveMessage(id msg) {
    if (!msg) return NO;
    @try {
        if ([msg isKindOfClass:[NSManagedObject class]]) {
            NSManagedObject *mo = (NSManagedObject *)msg;
            if (mo.isDeleted || mo.managedObjectContext == nil) return NO;
        }
        return YES;
    } @catch (NSException *e) {
        return NO;
    }
}

static NSArray *fr33d0m_liveMessages(NSArray *messages) {
    NSMutableArray *live = [NSMutableArray arrayWithCapacity:messages.count];
    for (id m in messages) {
        if (fr33d0m_isLiveMessage(m)) [live addObject:m];
    }
    return live;
}

// Returns every queued receipt and empties the queue.
static NSArray *fr33d0m_drainAllPendingReceipts(void) {
    NSMutableArray *all = [NSMutableArray array];
    @synchronized(fr33d0m_receiptsLock()) {
        for (NSMutableArray *queued in gPendingReadReceipts.allValues) {
            [all addObjectsFromArray:queued];
        }
        [gPendingReadReceipts removeAllObjects];
    }
    return fr33d0m_liveMessages(all);
}

// Shared by both receipt entry points. Returns the messages that should go to the server now (nil = send nothing).
static NSArray *fr33d0m_filterOutgoingReceipts(NSArray *messages) {
    if (!messages || messages.count == 0) return nil;

    // Flushing on reply: send exactly what we were given
    if ([[[NSThread currentThread] threadDictionary][kFr33d0mFlushingReceipts] boolValue]) {
        return messages;
    }

    Fr33d0mSettings *s = [Fr33d0mSettings sharedSettings];

    if (s.anonymousStatus) {
        NSMutableArray *filtered = [NSMutableArray arrayWithCapacity:messages.count];
        for (id msg in messages) {
            id rawJid = [msg respondsToSelector:@selector(chatJID)] ? [msg performSelector:@selector(chatJID)] : nil;
            if (fr33d0m_isStatusJID(fr33d0m_stringFromJID(rawJid))) continue;
            [filtered addObject:msg];
        }
        if (filtered.count == 0) return nil;
        messages = filtered;
    }

    if (!s.manualBlueTicks) {
        // Manual Blue Ticks was switched off: release anything still queued together with this batch,
        // on WhatsApp's own receipt thread, instead of dropping those receipts forever.
        NSArray *leftover = fr33d0m_drainAllPendingReceipts();
        if (leftover.count == 0) return messages;
        NSMutableArray *merged = [leftover mutableCopy];
        for (id m in messages) {
            if (![merged containsObject:m]) [merged addObject:m];
        }
        return merged;
    }

    NSMutableArray *passthrough = [NSMutableArray array];
    @synchronized(fr33d0m_receiptsLock()) {
        if (!gPendingReadReceipts) {
            gPendingReadReceipts = [[NSMutableDictionary alloc] init];
        }
        for (id message in messages) {
            id rawJid = [message respondsToSelector:@selector(chatJID)] ? [message performSelector:@selector(chatJID)] : nil;
            NSString *jid = fr33d0m_stringFromJID(rawJid);
            if (jid.length > 0 && !fr33d0m_isStatusJID(jid)) {
                NSMutableArray *pending = gPendingReadReceipts[jid];
                if (!pending) {
                    pending = [NSMutableArray array];
                    gPendingReadReceipts[jid] = pending;
                }
                if (![pending containsObject:message]) {
                    [pending addObject:message];
                    if (pending.count > kFr33d0mMaxPendingReceiptsPerChat) {
                        [pending removeObjectsInRange:NSMakeRange(0, pending.count - kFr33d0mMaxPendingReceiptsPerChat)];
                    }
                }
            } else {
                [passthrough addObject:message];
            }
        }
    }
    return passthrough.count > 0 ? passthrough : nil;
}

%hook XMPPConnectionMain

- (void)sendReadReceiptsForMessagesIfNeeded:(NSArray *)messages {
    gLastXMPPConnection = self;
    NSArray *toSend = fr33d0m_filterOutgoingReceipts(messages);
    if (toSend.count > 0) {
        %orig(toSend);
    }
}

- (void)sendReadReceiptsForMessagesIfNeeded:(NSArray *)messages peripheralDeviceOrigin:(id)origin {
    gLastXMPPConnection = self;
    NSArray *toSend = fr33d0m_filterOutgoingReceipts(messages);
    if (toSend.count > 0) {
        %orig(toSend, origin);
    }
}

- (void)sendPresenceWithNickname:(id)arg1 {
    if ([Fr33d0mSettings sharedSettings].freezeLastSeen) {
        return; // Suppress outgoing presence
    }
    %orig(arg1);
}

- (void)presenceController:(id)arg1 presenceDidChangeTo:(unsigned long long)arg2 {
    if ([Fr33d0mSettings sharedSettings].freezeLastSeen) {
        return;
    }
    %orig(arg1, arg2);
}

- (void)presenceController:(id)arg1 sendStanza:(id)arg2 {
    if ([Fr33d0mSettings sharedSettings].freezeLastSeen) {
        NSString *cName = NSStringFromClass([arg2 class]);
        if ([cName containsString:@"Presence"]) {
            return;
        }
    }
    %orig(arg1, arg2);
}

%end

// WhatsApp 26.x sends presence from XMPPPresenceController(Main), not XMPPConnectionMain
%hook XMPPPresenceController

- (void)sendPresenceWithNickname:(id)arg1 {
    if ([Fr33d0mSettings sharedSettings].freezeLastSeen) return;
    %orig(arg1);
}

%end

%hook XMPPPresenceControllerMain

- (void)sendPresenceWithNickname:(id)arg1 {
    if ([Fr33d0mSettings sharedSettings].freezeLastSeen) return;
    %orig(arg1);
}

- (void)sendPresenceWithNickname:(id)arg1 deviceAvailable:(BOOL)available {
    if ([Fr33d0mSettings sharedSettings].freezeLastSeen) return;
    %orig(arg1, available);
}

%end

// -------------------------------------------------------------
// 4. Privacy & Stealth: Disable Typing & Send Handling
// -------------------------------------------------------------
%hook WAChatManager

- (void)changeOutgoingChatState:(unsigned long long)arg1 forJID:(id)arg2 {
    if ([Fr33d0mSettings sharedSettings].disableTyping && (arg1 == 1 || arg1 == 2)) {
        return; // Drop composing / recording states entirely
    }
    %orig(arg1, arg2);
}

- (void)changeOutgoingChatState:(unsigned long long)arg1 forChatJID:(id)arg2 {
    if ([Fr33d0mSettings sharedSettings].disableTyping && (arg1 == 1 || arg1 == 2)) {
        return;
    }
    %orig(arg1, arg2);
}

static void fr33d0m_handleOutgoingMessageSent(id msg, WAChatManager *chatMgr) {
    if (!msg) return;
    os_unfair_lock_lock(&gLastSentMsgLock);
    BOOL duplicate = (msg == gLastSentMsg);
    if (!duplicate) gLastSentMsg = msg;
    os_unfair_lock_unlock(&gLastSentMsgLock);
    if (duplicate) return;

    Fr33d0mSettings *s = [Fr33d0mSettings sharedSettings];
    if (s.sendHaptics) {
        dispatch_async(dispatch_get_main_queue(), ^{
            UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
            [feedback prepare];
            [feedback impactOccurred];
        });
    }

    if (s.manualBlueTicks && gPendingReceiptsLock) {
        id rawJid = [msg respondsToSelector:@selector(chatJID)] ? [msg performSelector:@selector(chatJID)] : nil;
        NSString *jid = fr33d0m_stringFromJID(rawJid);
        NSArray *queuedSnapshot = nil;
        NSObject *lock = fr33d0m_receiptsLock();
        @synchronized(lock) {
            if (jid && jid.length > 0 && gPendingReadReceipts[jid].count > 0) {
                queuedSnapshot = [gPendingReadReceipts[jid] copy];
            }
        }
        NSArray *pending = queuedSnapshot.count > 0 ? fr33d0m_liveMessages(queuedSnapshot) : nil;
        if (queuedSnapshot.count > 0) {
            @try {
                XMPPConnectionMain *conn = nil;
                if (chatMgr && [chatMgr respondsToSelector:@selector(xmppConnection)]) {
                    conn = [chatMgr performSelector:@selector(xmppConnection)];
                }
                if (!conn) conn = gLastXMPPConnection;
                if (conn && [conn respondsToSelector:@selector(sendReadReceiptsForMessagesIfNeeded:)]) {
                    [NSThread currentThread].threadDictionary[kFr33d0mFlushingReceipts] = @YES;
                    @try {
                        if (pending.count > 0) {
                            [conn sendReadReceiptsForMessagesIfNeeded:pending];
                        }
                        // Drop the whole snapshot, including entries whose message was deleted meanwhile
                        @synchronized(lock) {
                            NSMutableArray *queued = gPendingReadReceipts[jid];
                            [queued removeObjectsInArray:queuedSnapshot];
                            if (queued.count == 0) {
                                [gPendingReadReceipts removeObjectForKey:jid];
                            }
                        }
                    } @finally {
                        [[NSThread currentThread].threadDictionary removeObjectForKey:kFr33d0mFlushingReceipts];
                    }
                }
            } @catch (NSException *e) {}
        }
    }
}

- (void)sendMessage:(id)msg {
    %orig(msg);
    fr33d0m_handleOutgoingMessageSent(msg, self);
}

%end

%hook WAMessageSender

- (void)sendMessage:(id)msg {
    %orig(msg);
    fr33d0m_handleOutgoingMessageSent(msg, nil);
}

- (void)sendMessage:(id)msg transaction:(id)tx {
    %orig(msg, tx);
    fr33d0m_handleOutgoingMessageSent(msg, nil);
}

- (void)sendMessage:(id)msg sticker:(id)sticker transaction:(id)tx {
    %orig(msg, sticker, tx);
    fr33d0m_handleOutgoingMessageSent(msg, nil);
}

%end

// -------------------------------------------------------------
// 5. Privacy & Stealth: Anti-Revoke (Keep Deleted Messages)
// -------------------------------------------------------------
%hook WAChatStorage

- (void)revokeIncomingMessage:(WAMessage *)message updatedStanzaID:(id)arg2 outOfOrder:(BOOL)arg3 revokeDate:(NSDate *)date deferAction:(id)arg5 {
    if (![Fr33d0mSettings sharedSettings].antiRevoke) {
        %orig(message, arg2, arg3, date, arg5);
        return;
    }
    @try {
        if (message && [message respondsToSelector:@selector(setText:)]) {
            NSString *current = [message respondsToSelector:@selector(text)] ? [message text] : @"";
            if ([current isKindOfClass:[NSString class]] && current.length > 0) {
                if (![current containsString:@"🗑️ [Revoked]"]) {
                    [message setText:[NSString stringWithFormat:@"🗑️ [Revoked] %@", current]];
                }
            } else {
                [message setText:@"🗑️ [Revoked]"];
            }
        }
    } @catch (NSException *e) {}
    return; // Prevent deletion from chat database
}

%end

%hook WADecryptedMessagePayloadMessageProcessorRevoke

- (BOOL)shouldQuietlyIgnoreDisallowedRevokeMessageStanza:(id)stanza
                                                   input:(id)input
                                         messageToRevoke:(WAMessage *)messageToRevoke
                                 messageRevocationSignal:(id)signal
                                            revokeTooOld:(BOOL)revokeTooOld
                                           revokePayment:(BOOL)revokePayment
                                     pollAddOptionRevoke:(id)pollAddOptionRevoke {
    if ([Fr33d0mSettings sharedSettings].antiRevoke && messageToRevoke) {
        @try {
            if ([messageToRevoke respondsToSelector:@selector(isFromMe)] && [[messageToRevoke valueForKey:@"isFromMe"] boolValue]) {
                return %orig;
            }
            if ([messageToRevoke respondsToSelector:@selector(setText:)]) {
                NSString *current = [messageToRevoke respondsToSelector:@selector(text)] ? [messageToRevoke text] : @"";
                if (current && current.length > 0) {
                    if (![current containsString:@"🗑️ [Revoked]"]) {
                        [messageToRevoke setText:[NSString stringWithFormat:@"🗑️ [Revoked] %@", current]];
                    }
                } else {
                    [messageToRevoke setText:@"🗑️ [Revoked]"];
                }
            }
        } @catch (NSException *e) {}
        return YES;
    }
    return %orig;
}

%end

// -------------------------------------------------------------
// 6. Privacy & Stealth: Anti-View-Once (Unlimited Viewing)
// -------------------------------------------------------------
// Set while we ask WhatsApp for a message's *real* view-once state, so our own isViewOnce hook steps aside.
static __thread BOOL tWAIReadRealViewOnce = NO;

static BOOL fr33d0m_isRealViewOnce(id msg) {
    BOOL result = NO;
    BOOL prev = tWAIReadRealViewOnce;
    tWAIReadRealViewOnce = YES;
    @try {
        if ([msg respondsToSelector:@selector(isViewOnce)]) {
            result = [msg isViewOnce];
        }
        if (!result && [msg respondsToSelector:@selector(isMessageViewOnce)]) {
            result = ((BOOL (*)(id, SEL))objc_msgSend)(msg, @selector(isMessageViewOnce));
        }
    } @catch (NSException *e) {}
    tWAIReadRealViewOnce = prev;
    return result;
}

static BOOL fr33d0m_isVoiceOrAudioMessage(id msg) {
    @try {
        if ([msg respondsToSelector:@selector(isPTT)] && [msg isPTT]) return YES;
        if ([msg respondsToSelector:@selector(isAudioOrViewOnceAudio)] && [msg isAudioOrViewOnceAudio]) return YES;
    } @catch (NSException *e) {}
    return NO;
}

// Only unlock Save / Forward where a feature asks for it:
//  - Anti-View-Once: real view-once media
//  - Voice Note Exporter: regular (non view-once) voice notes and audio
static BOOL fr33d0m_shouldUnlockMediaActions(id msg) {
    Fr33d0mSettings *s = [Fr33d0mSettings sharedSettings];
    if (!s.antiViewOnce && !s.voiceNoteExporter) return NO;
    BOOL viewOnce = fr33d0m_isRealViewOnce(msg);
    if (viewOnce) return s.antiViewOnce;
    return s.voiceNoteExporter && fr33d0m_isVoiceOrAudioMessage(msg);
}

%hook WAMessage

- (BOOL)isViewOnce {
    if (!tWAIReadRealViewOnce && [Fr33d0mSettings sharedSettings].antiViewOnce) {
        return NO;
    }
    return %orig;
}

- (BOOL)isMessageViewOnce {
    if (!tWAIReadRealViewOnce && [Fr33d0mSettings sharedSettings].antiViewOnce) {
        return NO;
    }
    return %orig;
}

- (BOOL)isViewOnceOpened {
    if ([Fr33d0mSettings sharedSettings].antiViewOnce) {
        return NO;
    }
    return %orig;
}

- (BOOL)isViewOnceExpired {
    if ([Fr33d0mSettings sharedSettings].antiViewOnce) {
        return NO;
    }
    return %orig;
}

- (void)setViewOnceOpened:(BOOL)opened {
    if ([Fr33d0mSettings sharedSettings].antiViewOnce) {
        return;
    }
    %orig(opened);
}

- (void)markViewOnceMessageExpiredIfPossible {
    if ([Fr33d0mSettings sharedSettings].antiViewOnce) {
        return;
    }
    %orig;
}

- (void)setViewOnceDefaultExpiration {
    if ([Fr33d0mSettings sharedSettings].antiViewOnce) {
        return;
    }
    %orig;
}

- (void)setViewOnceMessageExpirationDate:(id)date postUpdateNotification:(BOOL)notify {
    if ([Fr33d0mSettings sharedSettings].antiViewOnce) {
        return;
    }
    %orig(date, notify);
}

- (void)setViewOnceCount:(id)count {
    if ([Fr33d0mSettings sharedSettings].antiViewOnce) {
        return;
    }
    %orig(count);
}

- (BOOL)canSaveMedia {
    BOOL origValue = %orig;
    if (origValue) return YES;
    return fr33d0m_shouldUnlockMediaActions(self);
}

- (BOOL)containsSaveableMedia {
    BOOL origValue = %orig;
    if (origValue) return YES;
    return fr33d0m_shouldUnlockMediaActions(self);
}

- (BOOL)canForwardMedia {
    BOOL origValue = %orig;
    if (origValue) return YES;
    return fr33d0m_shouldUnlockMediaActions(self);
}

- (BOOL)canBeForwarded {
    BOOL origValue = %orig;
    if (origValue) return YES;
    return fr33d0m_shouldUnlockMediaActions(self);
}

- (BOOL)canEverBeForwarded {
    BOOL origValue = %orig;
    if (origValue) return YES;
    return fr33d0m_shouldUnlockMediaActions(self);
}

- (BOOL)isFrequentlyForwardedFanoutLimited {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return NO;
    }
    return %orig;
}

- (BOOL)isEligibleForPlayedReceipts {
    if ([Fr33d0mSettings sharedSettings].stealthVoiceNotes) {
        return NO;
    }
    return %orig;
}

%end

// -------------------------------------------------------------
// 7. Interface: Meta AI Floating Action Button Removal (Preserves Chat List Conversation)
// -------------------------------------------------------------
// didMoveToWindow / viewDidLayoutSubviews run for every view and controller in the app, so class-name
// matching is computed once per class and cached instead of rebuilding strings on every call.
enum {
    kWAIClassFlagComputed  = 1 << 0,
    kWAIClassFlagMetaAI    = 1 << 1,
    kWAIClassFlagBanner    = 1 << 2,
    kWAIClassFlagFABVC     = 1 << 3,
    kWAIClassFlagChatList  = 1 << 4,
};

static CFMutableDictionaryRef gWAIClassFlags = NULL;
static os_unfair_lock gWAIClassFlagsLock = OS_UNFAIR_LOCK_INIT;

static NSUInteger fr33d0m_computeClassFlags(Class cls) {
    NSString *cName = NSStringFromClass(cls);
    NSUInteger flags = kWAIClassFlagComputed;
    if ([cName containsString:@"ChatListAIFloatingActionButton"] ||
        [cName containsString:@"FloatingActionButtonLayoutView"] ||
        [cName containsString:@"FloatingButtonHostView"] ||
        [cName containsString:@"WAAIFloatingActionButton"] ||
        [cName containsString:@"AIFloatingAction"]) {
        flags |= kWAIClassFlagMetaAI;
    }
    if ([cName containsString:@"Banner"] ||
        [cName containsString:@"Notice"] ||
        [cName containsString:@"Promotion"]) {
        flags |= kWAIClassFlagBanner;
    }
    if ([cName containsString:@"FloatingActionButtonViewController"]) {
        flags |= kWAIClassFlagFABVC;
    }
    if ([cName isEqualToString:@"WAChatListViewController"]) {
        flags |= kWAIClassFlagChatList;
    }
    return flags;
}

static NSUInteger fr33d0m_classFlags(Class cls) {
    if (!cls) return 0;
    os_unfair_lock_lock(&gWAIClassFlagsLock);
    if (!gWAIClassFlags) {
        gWAIClassFlags = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, NULL, NULL);
    }
    NSUInteger flags = (NSUInteger)(uintptr_t)CFDictionaryGetValue(gWAIClassFlags, (__bridge const void *)cls);
    os_unfair_lock_unlock(&gWAIClassFlagsLock);
    if (flags) return flags;

    flags = fr33d0m_computeClassFlags(cls);
    os_unfair_lock_lock(&gWAIClassFlagsLock);
    CFDictionarySetValue(gWAIClassFlags, (__bridge const void *)cls, (const void *)(uintptr_t)flags);
    os_unfair_lock_unlock(&gWAIClassFlagsLock);
    return flags;
}

static BOOL fr33d0m_isInsideProtectedContainer(UIView *v) {
    UIView *p = v.superview;
    while (p) {
        if ([p isKindOfClass:[UITableViewCell class]] ||
            [p isKindOfClass:[UITableView class]] ||
            [p isKindOfClass:[UITabBar class]]) {
            return YES;
        }
        p = p.superview;
    }
    return NO;
}

static void fr33d0m_hideViewCompletely(UIView *v) {
    if (!v.hidden || v.userInteractionEnabled) {
        v.hidden = YES;
        v.alpha = 0.0;
        v.userInteractionEnabled = NO;
    }
}

static void scanAndHideMetaAI(UIView *v, int depth) {
    if (!v || depth > 8) return;

    // NEVER touch any table view, table view cell, tab bar, or navigation bar!
    if ([v isKindOfClass:[UITableViewCell class]] ||
        [v isKindOfClass:[UITableView class]] ||
        [v isKindOfClass:[UITabBar class]] ||
        [v isKindOfClass:[UINavigationBar class]]) {
        return;
    }

    if (fr33d0m_classFlags([v class]) & kWAIClassFlagMetaAI) {
        if (!fr33d0m_isInsideProtectedContainer(v)) {
            fr33d0m_hideViewCompletely(v);
        }
        return;
    }

    for (UIView *child in v.subviews) {
        scanAndHideMetaAI(child, depth + 1);
    }
}

static void fr33d0m_collapseBannerView(UIView *v) {
    if (!v.hidden || v.alpha > 0.01f || v.userInteractionEnabled) {
        v.hidden = YES;
        v.alpha = 0.0;
        v.userInteractionEnabled = NO;
    }
    CGRect f = v.frame;
    if (f.size.height > 0.5f) {
        f.size.height = 0.0;
        v.frame = f;
    }
}

static void fr33d0m_scanAndHideOSUpdateBanner(UIView *v, int depth) {
    if (!v || depth > 8) return;
    if ([v isKindOfClass:[UITabBar class]] ||
        [v isKindOfClass:[UINavigationBar class]]) {
        return;
    }
    if ([v isKindOfClass:[UITableView class]]) {
        UITableView *tv = (UITableView *)v;
        if (tv.tableHeaderView && !tv.tableHeaderView.hidden &&
            fr33d0m_bannerViewContainsOSUpdateWarning(tv.tableHeaderView, 0, YES)) {
            fr33d0m_collapseBannerView(tv.tableHeaderView);
        }
        // Walk existing subviews without touching tv.visibleCells (which forces UITableView layout mid-layout).
        for (UIView *sub in tv.subviews) {
            fr33d0m_scanAndHideOSUpdateBanner(sub, depth + 1);
        }
        return;
    }
    if ([v isKindOfClass:[UITableViewCell class]]) {
        if (!v.hidden &&
            (fr33d0m_classFlags([v class]) & kWAIClassFlagBanner) &&
            fr33d0m_bannerViewContainsOSUpdateWarning(v, 0, YES)) {
            fr33d0m_collapseBannerView(v);
        }
        return;
    }
    if (fr33d0m_classFlags([v class]) & kWAIClassFlagBanner) {
        if (!v.hidden && fr33d0m_bannerViewContainsOSUpdateWarning(v, 0, YES)) {
            fr33d0m_collapseBannerView(v);
            return;
        }
    }
    for (UIView *sub in v.subviews) {
        fr33d0m_scanAndHideOSUpdateBanner(sub, depth + 1);
    }
}

%hook UIView

- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    Fr33d0mSettings *s = [Fr33d0mSettings sharedSettings];
    if (!s.hideOSUpdateBanner && !s.hideMetaAIButton) return;
    NSUInteger flags = fr33d0m_classFlags([self class]);
    if (!(flags & (kWAIClassFlagBanner | kWAIClassFlagMetaAI))) return;

    if (s.hideOSUpdateBanner && (flags & kWAIClassFlagBanner)) {
        if (!self.hidden && fr33d0m_bannerViewContainsOSUpdateWarning(self, 0, YES)) {
            fr33d0m_collapseBannerView(self);
        }
    }
    if (s.hideMetaAIButton && (flags & kWAIClassFlagMetaAI)) {
        // Protect table view cells and conversation list items
        if ([self isKindOfClass:[UITableViewCell class]] || [self isKindOfClass:[UITableView class]]) return;
        UIView *p = self.superview;
        while (p) {
            if ([p isKindOfClass:[UITableViewCell class]] || [p isKindOfClass:[UITableView class]]) return;
            p = p.superview;
        }
        fr33d0m_hideViewCompletely(self);
    }
}

%end

%hook QPWhatsAppOSVersionFilter

- (BOOL)version:(NSString *)minVersion isSmallerThanOrEqualTo:(NSString *)currentVersion {
    fr33d0m_initSpoofConfig();
    if (gShouldSpoofNetwork && gNetworkOSVersion.length > 0 && [currentVersion isKindOfClass:[NSString class]]) {
        NSString *majorMinor = [NSString stringWithFormat:@"%ld.%ld", (long)gRealMajor, (long)gRealMinor];
        if ((gRealVersionStr.length > 0 && [currentVersion isEqualToString:gRealVersionStr]) ||
            [currentVersion isEqualToString:majorMinor]) {
            return %orig(minVersion, gNetworkOSVersion);
        }
    }
    return %orig(minVersion, currentVersion);
}

%end

%hook WADeprecationBanner

- (BOOL)isEligible {
    if ([Fr33d0mSettings sharedSettings].hideOSUpdateBanner) {
        return NO;
    }
    return %orig;
}

%end

%hook WAQuickPromotionsManager

- (NSArray *)getPromotionsOrderedByPriorityForSurfaceID:(id)surfaceID triggerID:(id)triggerID {
    NSArray *res = %orig(surfaceID, triggerID);
    if (![Fr33d0mSettings sharedSettings].hideOSUpdateBanner) return res;
    return fr33d0m_filterOSUpdatePromotions(res);
}

- (id)chooseBestPromotionForSurfaceID:(id)surfaceID triggerID:(id)triggerID {
    id promo = %orig(surfaceID, triggerID);
    if (promo && [Fr33d0mSettings sharedSettings].hideOSUpdateBanner &&
        fr33d0m_isOSUpdateQuickPromotion(promo)) {
        return nil;
    }
    return promo;
}

- (id)chooseBestPromotionForSurfaceID:(id)surfaceID triggerID:(id)triggerID orderedPromotions:(NSArray *)orderedPromotions {
    NSArray *input = orderedPromotions;
    if ([Fr33d0mSettings sharedSettings].hideOSUpdateBanner) {
        input = fr33d0m_filterOSUpdatePromotions(orderedPromotions);
    }
    id promo = %orig(surfaceID, triggerID, input);
    if (promo && [Fr33d0mSettings sharedSettings].hideOSUpdateBanner &&
        fr33d0m_isOSUpdateQuickPromotion(promo)) {
        return nil;
    }
    return promo;
}

- (NSArray *)getAllEligiblePromotionsForSurfaceID:(id)surfaceID triggerID:(id)triggerID {
    NSArray *res = %orig(surfaceID, triggerID);
    if (![Fr33d0mSettings sharedSettings].hideOSUpdateBanner) return res;
    return fr33d0m_filterOSUpdatePromotions(res);
}

%end

%hook WABannersManager

- (id)eligibleBannerCell {
    id cell = %orig;
    if (cell && [Fr33d0mSettings sharedSettings].hideOSUpdateBanner &&
        !fr33d0m_isProxyObject(cell) &&
        [cell isKindOfClass:[UIView class]] &&
        fr33d0m_bannerViewContainsOSUpdateWarning((UIView *)cell, 0, YES)) {
        return nil;
    }
    return cell;
}

- (id)eligibleBannerCellCopy {
    id cell = %orig;
    if (cell && [Fr33d0mSettings sharedSettings].hideOSUpdateBanner &&
        !fr33d0m_isProxyObject(cell) &&
        [cell isKindOfClass:[UIView class]] &&
        fr33d0m_bannerViewContainsOSUpdateWarning((UIView *)cell, 0, YES)) {
        return nil;
    }
    return cell;
}

%end

@interface WDSBanner : UIView
@end

%hook WDSBanner

- (void)layoutSubviews {
    %orig;
    if ([Fr33d0mSettings sharedSettings].hideOSUpdateBanner &&
        !self.hidden &&
        fr33d0m_bannerViewContainsOSUpdateWarning(self, 0, YES)) {
        fr33d0m_collapseBannerView(self);
    }
}

%end

%hook UIViewController

- (void)viewDidLoad {
    %orig;
    if ([Fr33d0mSettings sharedSettings].hideMetaAIButton &&
        (fr33d0m_classFlags([self class]) & kWAIClassFlagFABVC)) {
        fr33d0m_hideViewCompletely(self.view);
    }
}

- (void)viewWillAppear:(BOOL)animated {
    %orig(animated);
    if ([Fr33d0mSettings sharedSettings].hideMetaAIButton &&
        (fr33d0m_classFlags([self class]) & kWAIClassFlagFABVC)) {
        fr33d0m_hideViewCompletely(self.view);
    }
}

- (void)viewDidLayoutSubviews {
    %orig;
    NSUInteger flags = fr33d0m_classFlags([self class]);
    if (!(flags & (kWAIClassFlagFABVC | kWAIClassFlagChatList))) return;
    Fr33d0mSettings *s = [Fr33d0mSettings sharedSettings];
    if (s.hideMetaAIButton && (flags & kWAIClassFlagFABVC)) {
        fr33d0m_hideViewCompletely(self.view);
    } else if (flags & kWAIClassFlagChatList) {
        if (s.hideMetaAIButton && self.navigationController) {
            scanAndHideMetaAI(self.navigationController.view, 0);
        }
        if (s.hideOSUpdateBanner) {
            fr33d0m_scanAndHideOSUpdateBanner(self.view, 0);
        }
    }
}

- (void)presentViewController:(UIViewController *)viewControllerToPresent animated:(BOOL)flag completion:(void (^)(void))completion {
    if (viewControllerToPresent) {
        NSString *className = NSStringFromClass([viewControllerToPresent class]);
        if ([className containsString:@"WAExpired"] ||
            [className containsString:@"BuildExpired"] ||
            [className containsString:@"OSDeprecated"] ||
            [className containsString:@"PlatformDeprecated"] ||
            [className containsString:@"UnsupportedOS"] ||
            [className containsString:@"DeviceNotSupported"] ||
            [className containsString:@"JailbrokenDeviceNotSupported"]) {
            if (completion) completion();
            return;
        }
        if ([Fr33d0mSettings sharedSettings].hideOSUpdateBanner &&
            [viewControllerToPresent isKindOfClass:[UIAlertController class]]) {
            UIAlertController *alert = (UIAlertController *)viewControllerToPresent;
            NSString *combined = [NSString stringWithFormat:@"%@ %@", alert.title ?: @"", alert.message ?: @""];
            if (fr33d0m_textIsOSUpdateWarning(combined)) {
                if (completion) completion();
                return;
            }
        }
    }
    %orig(viewControllerToPresent, flag, completion);
}

%end

static __weak UITabBarController *gActiveTabBarController = nil;

static BOOL fr33d0m_isCommunityTab(UIViewController *vc) {
    if (!vc) return NO;
    NSString *cName = NSStringFromClass([vc class]);
    if ([cName containsString:@"ParentGroup"] || [cName containsString:@"Community"]) return YES;
    
    NSString *itemTitle = vc.tabBarItem.title ?: @"";
    NSString *accId = vc.tabBarItem.accessibilityIdentifier ?: @"";
    if ([itemTitle localizedCaseInsensitiveContainsString:@"Community"] ||
        [itemTitle localizedCaseInsensitiveContainsString:@"Topluluk"] ||
        [itemTitle localizedCaseInsensitiveContainsString:@"ParentGroup"] ||
        [accId localizedCaseInsensitiveContainsString:@"COMMUNITY"] ||
        [accId localizedCaseInsensitiveContainsString:@"ParentGroup"]) {
        return YES;
    }
    
    if ([vc isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)vc;
        for (UIViewController *child in nav.viewControllers) {
            NSString *childClass = NSStringFromClass([child class]);
            NSString *childTitle = child.title ?: (child.navigationItem.title ?: @"");
            if ([childClass containsString:@"ParentGroup"] || [childClass containsString:@"Community"]) return YES;
            if ([childTitle localizedCaseInsensitiveContainsString:@"Community"] ||
                [childTitle localizedCaseInsensitiveContainsString:@"Topluluk"]) return YES;
        }
    }
    return NO;
}

static BOOL fr33d0m_isChannelsTab(UIViewController *vc) {
    if (!vc) return NO;
    NSString *cName = NSStringFromClass([vc class]);
    if ([cName containsString:@"Newsletter"] || [cName containsString:@"Updates"] || [cName containsString:@"Status"]) {
        if (![cName containsString:@"Chat"] && ![cName containsString:@"Message"]) {
            return YES;
        }
    }
    
    NSString *itemTitle = vc.tabBarItem.title ?: @"";
    NSString *accId = vc.tabBarItem.accessibilityIdentifier ?: @"";
    if ([itemTitle localizedCaseInsensitiveContainsString:@"Updates"] ||
        [itemTitle localizedCaseInsensitiveContainsString:@"Channels"] ||
        [itemTitle localizedCaseInsensitiveContainsString:@"Güncelleme"] ||
        [itemTitle localizedCaseInsensitiveContainsString:@"Durum"] ||
        [itemTitle localizedCaseInsensitiveContainsString:@"Kanal"] ||
        [accId localizedCaseInsensitiveContainsString:@"UPDATES"] ||
        [accId localizedCaseInsensitiveContainsString:@"STATUS"]) {
        return YES;
    }
    
    if ([vc isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)vc;
        for (UIViewController *child in nav.viewControllers) {
            NSString *childClass = NSStringFromClass([child class]);
            NSString *childTitle = child.title ?: (child.navigationItem.title ?: @"");
            if ([childClass containsString:@"Newsletter"] || [childClass containsString:@"Status"]) return YES;
            if ([childTitle localizedCaseInsensitiveContainsString:@"Updates"] ||
                [childTitle localizedCaseInsensitiveContainsString:@"Channels"] ||
                [childTitle localizedCaseInsensitiveContainsString:@"Güncelleme"] ||
                [childTitle localizedCaseInsensitiveContainsString:@"Durum"]) return YES;
        }
    }
    return NO;
}

static BOOL fr33d0m_isCallsTab(UIViewController *vc) {
    if (!vc) return NO;
    NSString *accId = vc.tabBarItem.accessibilityIdentifier ?: @"";
    if ([accId localizedCaseInsensitiveContainsString:@"Calls"] || [accId localizedCaseInsensitiveContainsString:@"CALL"]) return YES;
    
    NSString *title = vc.tabBarItem.title ?: @"";
    if ([title localizedCaseInsensitiveContainsString:@"Calls"] || [title localizedCaseInsensitiveContainsString:@"Arama"]) return YES;
    
    if ([vc isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)vc;
        for (UIViewController *child in nav.viewControllers) {
            NSString *childClass = NSStringFromClass([child class]);
            if ([childClass containsString:@"Call"]) return YES;
        }
    }
    return NO;
}

static BOOL fr33d0m_isChatsTab(UIViewController *vc) {
    if (!vc) return NO;
    if (fr33d0m_isCallsTab(vc)) return NO;
    if (fr33d0m_isCommunityTab(vc)) return NO;
    if (fr33d0m_isChannelsTab(vc)) return NO;
    
    NSString *accId = vc.tabBarItem.accessibilityIdentifier ?: @"";
    if ([accId localizedCaseInsensitiveContainsString:@"TabBarButton_Chats"] ||
        [accId localizedCaseInsensitiveContainsString:@"CHATS"]) {
        return YES;
    }
    
    NSString *title = vc.tabBarItem.title ?: @"";
    if ([title localizedCaseInsensitiveContainsString:@"Chats"] ||
        [title localizedCaseInsensitiveContainsString:@"Sohbetler"]) {
        return YES;
    }
    
    if ([vc isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)vc;
        for (UIViewController *child in nav.viewControllers) {
            NSString *childClass = NSStringFromClass([child class]);
            if ([childClass containsString:@"ChatList"]) return YES;
        }
    }
    
    NSString *cName = NSStringFromClass([vc class]);
    if ([cName containsString:@"ChatList"]) return YES;
    
    return NO;
}

static BOOL gInitialTabSelected = NO;
static char kWAIOriginalTabsKey;
// >0 while a setter we already handled (or issued ourselves) is running, so nested UIKit calls pass through untouched.
static __thread int tWAITabSetterDepth = 0;

static BOOL fr33d0m_isMainTabBar(UITabBarController *tbc, NSArray *candidateVCs) {
    if (!tbc) return NO;
    static Class mainTabBarClass = Nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        mainTabBarClass = NSClassFromString(@"WATabBarController");
    });
    if (mainTabBarClass) return [tbc isKindOfClass:mainTabBarClass];
    // Fallback for builds without WATabBarController: the main tab bar is the one hosting the chat list
    NSArray *vcs = candidateVCs ?: objc_getAssociatedObject(tbc, &kWAIOriginalTabsKey) ?: tbc.viewControllers;
    for (UIViewController *vc in vcs) {
        UIViewController *root = [vc isKindOfClass:[UINavigationController class]] ? ((UINavigationController *)vc).viewControllers.firstObject : vc;
        if ([NSStringFromClass([root class]) containsString:@"ChatList"]) return YES;
    }
    return NO;
}

static NSArray *fr33d0m_filteredTabs(NSArray *vcs) {
    Fr33d0mSettings *s = [Fr33d0mSettings sharedSettings];
    if (!s.hideCommunitiesTab && !s.hideChannelsTab) return vcs;
    NSMutableArray *filtered = [NSMutableArray arrayWithCapacity:vcs.count];
    for (UIViewController *vc in vcs) {
        if (s.hideCommunitiesTab && fr33d0m_isCommunityTab(vc)) continue;
        if (s.hideChannelsTab && fr33d0m_isChannelsTab(vc)) continue;
        [filtered addObject:vc];
    }
    // Never leave the tab bar without the chat list
    BOOL hasChats = NO;
    for (UIViewController *vc in filtered) {
        if (fr33d0m_isChatsTab(vc)) { hasChats = YES; break; }
    }
    return (filtered.count > 0 && hasChats) ? filtered : vcs;
}

static NSUInteger fr33d0m_chatsTabIndex(UITabBarController *tbc) {
    if (!tbc || !tbc.viewControllers || tbc.viewControllers.count == 0) return 0;
    for (NSUInteger i = 0; i < tbc.viewControllers.count; i++) {
        if (fr33d0m_isChatsTab(tbc.viewControllers[i])) {
            return i;
        }
    }
    return 0;
}

static void fr33d0m_selectChatsTab(UITabBarController *tbc) {
    if (!tbc || !tbc.viewControllers || tbc.viewControllers.count == 0) return;
    if (!fr33d0m_isMainTabBar(tbc, nil)) return;
    NSUInteger idx = fr33d0m_chatsTabIndex(tbc);
    if (tbc.selectedIndex != idx) {
        tbc.selectedIndex = idx;
    }
}

static void fr33d0m_updateTabsForController(UITabBarController *tbc) {
    if (!tbc) return;
    NSArray *current = tbc.viewControllers;
    if (!current || current.count == 0) return;
    if (!fr33d0m_isMainTabBar(tbc, nil)) return;
    gActiveTabBarController = tbc;

    NSArray *originals = objc_getAssociatedObject(tbc, &kWAIOriginalTabsKey);
    if (!originals.count) {
        originals = [current copy];
        objc_setAssociatedObject(tbc, &kWAIOriginalTabsKey, originals, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    NSArray *filtered = fr33d0m_filteredTabs(originals);
    if (![filtered isEqualToArray:current]) {
        UIViewController *previouslySelected = tbc.selectedViewController;
        tWAITabSetterDepth++;
        @try {
            [tbc setViewControllers:filtered animated:NO];
        } @finally {
            tWAITabSetterDepth--;
        }
        if (previouslySelected && [filtered containsObject:previouslySelected]) {
            tbc.selectedIndex = [filtered indexOfObject:previouslySelected];
        } else {
            NSUInteger idx = fr33d0m_chatsTabIndex(tbc);
            if (tbc.selectedIndex != idx) tbc.selectedIndex = idx;
        }
    }
}

%hook UITabBarController

- (void)viewDidLoad {
    %orig;
    if (!fr33d0m_isMainTabBar(self, nil)) return;
    fr33d0m_updateTabsForController(self);
    fr33d0m_selectChatsTab(self);
    __weak UITabBarController *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        fr33d0m_selectChatsTab(weakSelf);
    });
}

- (void)viewWillAppear:(BOOL)animated {
    %orig(animated);
    if (!fr33d0m_isMainTabBar(self, nil)) return;
    fr33d0m_updateTabsForController(self);
    if (!gInitialTabSelected) {
        fr33d0m_selectChatsTab(self);
        __weak UITabBarController *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            fr33d0m_selectChatsTab(weakSelf);
        });
    }
}

- (void)viewDidAppear:(BOOL)animated {
    %orig(animated);
    if (!gInitialTabSelected && fr33d0m_isMainTabBar(self, nil)) {
        fr33d0m_selectChatsTab(self);
        gInitialTabSelected = YES;
    }
}

- (void)setSelectedViewController:(UIViewController *)selectedViewController {
    if (!gInitialTabSelected && selectedViewController && fr33d0m_isMainTabBar(self, nil) &&
        fr33d0m_isCallsTab(selectedViewController)) {
        NSUInteger chatsIdx = fr33d0m_chatsTabIndex(self);
        if (chatsIdx < self.viewControllers.count) {
            %orig(self.viewControllers[chatsIdx]);
            return;
        }
    }
    %orig(selectedViewController);
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex {
    if (!fr33d0m_isMainTabBar(self, nil)) {
        %orig(selectedIndex);
        return;
    }
    if (selectedIndex >= self.viewControllers.count && selectedIndex != NSNotFound) {
        // WhatsApp requested an index from the unfiltered layout (a tab was hidden)
        %orig(fr33d0m_chatsTabIndex(self));
        return;
    }
    // During cold-startup, prevent UIKit or WhatsApp from forcing index 0 (Calls)
    if (!gInitialTabSelected && selectedIndex == 0 && self.viewControllers.count > 0) {
        NSUInteger chatsIdx = fr33d0m_chatsTabIndex(self);
        if (chatsIdx > 0 && fr33d0m_isCallsTab(self.viewControllers[0])) {
            %orig(chatsIdx);
            return;
        }
    }
    %orig(selectedIndex);
}

- (void)setViewControllers:(NSArray *)viewControllers animated:(BOOL)animated {
    if (tWAITabSetterDepth > 0 || viewControllers.count == 0 || !fr33d0m_isMainTabBar(self, viewControllers)) {
        %orig(viewControllers, animated);
        return;
    }
    // WhatsApp is (re)building its tabs: this list is the new source of truth for this controller
    objc_setAssociatedObject(self, &kWAIOriginalTabsKey, [viewControllers copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    gActiveTabBarController = self;
    tWAITabSetterDepth++;
    @try {
        %orig(fr33d0m_filteredTabs(viewControllers), animated);
    } @finally {
        tWAITabSetterDepth--;
    }
    if (!gInitialTabSelected) {
        fr33d0m_selectChatsTab(self);
    }
}

- (void)setViewControllers:(NSArray *)viewControllers {
    if (tWAITabSetterDepth > 0 || viewControllers.count == 0 || !fr33d0m_isMainTabBar(self, viewControllers)) {
        %orig(viewControllers);
        return;
    }
    objc_setAssociatedObject(self, &kWAIOriginalTabsKey, [viewControllers copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    gActiveTabBarController = self;
    tWAITabSetterDepth++;
    @try {
        %orig(fr33d0m_filteredTabs(viewControllers));
    } @finally {
        tWAITabSetterDepth--;
    }
    if (!gInitialTabSelected) {
        fr33d0m_selectChatsTab(self);
    }
}

%end

@interface Fr33d0mArchivedFooterView : UIView
@property (nonatomic, copy) void (^tapHandler)(void);
@end

@implementation Fr33d0mArchivedFooterView {
    UIButton *_button;
    UIImageView *_iconView;
    UILabel *_titleLabel;
    UIImageView *_chevronView;
    UIView *_separator;
}

- (instancetype)initWithFrame:(CGRect)frame {
    frame.size.height = 54.0f;
    self = [super initWithFrame:frame];
    if (self) {
        self.tag = 998877;
        self.backgroundColor = [UIColor clearColor];
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth;

        _button = [UIButton buttonWithType:UIButtonTypeCustom];
        [_button addTarget:self action:@selector(handleTap) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_button];

        _iconView = [[UIImageView alloc] init];
        if (@available(iOS 13.0, *)) {
            _iconView.image = [UIImage systemImageNamed:@"archivebox"];
        }
        _iconView.tintColor = [UIColor systemGrayColor];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        [_button addSubview:_iconView];

        _titleLabel = [[UILabel alloc] init];
        NSString *archivedTitle = [[NSBundle mainBundle] localizedStringForKey:@"ChatListView_Archived" value:@"Archived" table:nil];
        _titleLabel.text = archivedTitle;
        _titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
        _titleLabel.textColor = [UIColor labelColor];
        [_button addSubview:_titleLabel];

        _chevronView = [[UIImageView alloc] init];
        if (@available(iOS 13.0, *)) {
            _chevronView.image = [UIImage systemImageNamed:@"chevron.right"];
        }
        _chevronView.tintColor = [UIColor tertiaryLabelColor];
        _chevronView.contentMode = UIViewContentModeScaleAspectFit;
        [_button addSubview:_chevronView];

        _separator = [[UIView alloc] init];
        _separator.backgroundColor = [UIColor separatorColor];
        [self addSubview:_separator];
    }
    return self;
}

- (CGSize)sizeThatFits:(CGSize)size {
    return CGSizeMake(size.width, 54.0f);
}

- (CGSize)systemLayoutSizeFittingSize:(CGSize)targetSize withHorizontalFittingPriority:(UILayoutPriority)horizontalFittingPriority verticalFittingPriority:(UILayoutPriority)verticalFittingPriority {
    return CGSizeMake(targetSize.width, 54.0f);
}

- (CGSize)systemLayoutSizeFittingSize:(CGSize)targetSize {
    return CGSizeMake(targetSize.width, 54.0f);
}

- (CGSize)intrinsicContentSize {
    return CGSizeMake(UIViewNoIntrinsicMetric, 54.0f);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = 54.0f;
    _button.frame = CGRectMake(0, 0, w, h);
    _iconView.frame = CGRectMake(20, (h - 24) / 2.0f, 24, 24);
    _titleLabel.frame = CGRectMake(60, 0, w - 100, h);
    _chevronView.frame = CGRectMake(w - 34, (h - 14) / 2.0f, 14, 14);
    _separator.frame = CGRectMake(60, h - 0.5f, w - 60, 0.5f);
}

- (void)handleTap {
    UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [gen impactOccurred];
    if (self.tapHandler) {
        self.tapHandler();
    }
}

@end


static UITableView *fr33d0m_findTableView(UIView *view) {
    if (!view) return nil;
    if ([view isKindOfClass:[UITableView class]]) return (UITableView *)view;
    for (UIView *sub in view.subviews) {
        UITableView *tv = fr33d0m_findTableView(sub);
        if (tv) return tv;
    }
    return nil;
}

@interface WAChatListViewController : UIViewController
- (UITableView *)tableView;
- (void)showAllArchivedChats;
- (void)updateArchivedRowIfNeeded;
- (void)fr33d0m_updateArchivedFooter;
- (void)fr33d0m_handleSettingsChanged:(NSNotification *)note;
@end

static BOOL gUserHasArchivedChats = NO;

static BOOL fr33d0m_isMainChatListVC(UIViewController *vc) {
    return vc && [NSStringFromClass([vc class]) isEqualToString:@"WAChatListViewController"];
}

%hook WAChatListViewController

- (void)viewDidLoad {
    %orig;
    if (!fr33d0m_isMainChatListVC(self)) return;
    [[NSNotificationCenter defaultCenter] removeObserver:self name:@"Fr33d0mSettingsChangedNotification" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(fr33d0m_handleSettingsChanged:)
                                                 name:@"Fr33d0mSettingsChangedNotification"
                                               object:nil];
}

%new
- (void)fr33d0m_handleSettingsChanged:(NSNotification *)note {
    if (!fr33d0m_isMainChatListVC(self)) return;
    if ([self respondsToSelector:@selector(updateArchivedRowIfNeeded)]) {
        [self updateArchivedRowIfNeeded];
    }
    UITableView *tv = [self respondsToSelector:@selector(tableView)] ? [self performSelector:@selector(tableView)] : fr33d0m_findTableView(self.view);
    if (tv) {
        [tv reloadData];
    }
    [self fr33d0m_updateArchivedFooter];
}

- (void)setupMetaAIFloatingButton {
    if ([Fr33d0mSettings sharedSettings].hideMetaAIButton) {
        return;
    }
    %orig;
}

- (BOOL)shouldShowArchivedChatsRow {
    BOOL origVal = %orig;
    if (!fr33d0m_isMainChatListVC(self)) {
        return origVal;
    }
    gUserHasArchivedChats = origVal;
    if ([Fr33d0mSettings sharedSettings].archivedChatsPosition > 0) {
        return NO;
    }
    return origVal;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (fr33d0m_isMainChatListVC(self) && [Fr33d0mSettings sharedSettings].archivedChatsPosition == 1 && section >= 19) {
        return 0.0001f;
    }
    return %orig;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if (fr33d0m_isMainChatListVC(self) && [Fr33d0mSettings sharedSettings].archivedChatsPosition == 1 && section >= 19) {
        return [[UIView alloc] initWithFrame:CGRectZero];
    }
    return %orig;
}

- (CGFloat)tableView:(UITableView *)tableView estimatedHeightForHeaderInSection:(NSInteger)section {
    if (fr33d0m_isMainChatListVC(self) && [Fr33d0mSettings sharedSettings].archivedChatsPosition == 1 && section >= 19) {
        return 0.0001f;
    }
    return %orig;
}


- (void)viewDidLayoutSubviews {
    %orig;
    if (fr33d0m_isMainChatListVC(self)) {
        [self fr33d0m_updateArchivedFooter];
    }
}

%new
- (void)fr33d0m_updateArchivedFooter {
    if (!fr33d0m_isMainChatListVC(self)) return;
    Fr33d0mSettings *s = [Fr33d0mSettings sharedSettings];
    UITableView *tv = nil;
    if ([self respondsToSelector:@selector(tableView)]) {
        tv = [self performSelector:@selector(tableView)];
    }
    if (!tv) {
        tv = fr33d0m_findTableView(self.view);
    }
    if (!tv || tv.bounds.size.width <= 0.0f) return;

    if (s.archivedChatsPosition == 1 && gUserHasArchivedChats) {
        if (!tv.tableFooterView || tv.tableFooterView.tag != 998877) {
            Fr33d0mArchivedFooterView *footer = [[Fr33d0mArchivedFooterView alloc] initWithFrame:CGRectMake(0, 0, tv.bounds.size.width, 54.0f)];
            __weak typeof(self) weakSelf = self;
            footer.tapHandler = ^{
                if ([weakSelf respondsToSelector:@selector(showAllArchivedChats)]) {
                    [weakSelf showAllArchivedChats];
                }
            };
            tv.tableFooterView = footer;
        } else {
            CGRect f = tv.tableFooterView.frame;
            if (fabs(f.size.width - tv.bounds.size.width) > 0.5f || fabs(f.size.height - 54.0f) > 0.5f) {
                f.size.width = tv.bounds.size.width;
                f.size.height = 54.0f;
                tv.tableFooterView.frame = f;
            }
        }
    } else {
        if (tv.tableFooterView && tv.tableFooterView.tag == 998877) {
            tv.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
        }
    }
}

%end



@interface MutedOrArchivedArchivedChatsCell : UITableViewCell
@end

%hook MutedOrArchivedArchivedChatsCell

- (CGSize)systemLayoutSizeFittingSize:(CGSize)targetSize withHorizontalFittingPriority:(UILayoutPriority)h verticalFittingPriority:(UILayoutPriority)v {
    if ([Fr33d0mSettings sharedSettings].archivedChatsPosition > 0) {
        return CGSizeMake(targetSize.width, 0.0f);
    }
    return %orig;
}

- (CGSize)sizeThatFits:(CGSize)size {
    if ([Fr33d0mSettings sharedSettings].archivedChatsPosition > 0) {
        return CGSizeMake(size.width, 0.0f);
    }
    return %orig;
}

- (void)layoutSubviews {
    if ([Fr33d0mSettings sharedSettings].archivedChatsPosition > 0) {
        self.hidden = YES;
        self.clipsToBounds = YES;
        return;
    }
    %orig;
}

%end

static UIViewController *fr33d0m_getTopViewController(void);

static __weak UIResponder *gWAICapturedFirstResponder = nil;

@interface UIResponder (Fr33d0mFirstResponder)
- (void)fr33d0m_captureFirstResponder:(id)sender;
@end

@implementation UIResponder (Fr33d0mFirstResponder)
- (void)fr33d0m_captureFirstResponder:(id)sender {
    gWAICapturedFirstResponder = self;
}
@end

static UIResponder *fr33d0m_currentFirstResponder(void) {
    gWAICapturedFirstResponder = nil;
    [[UIApplication sharedApplication] sendAction:@selector(fr33d0m_captureFirstResponder:) to:nil from:nil forEvent:nil];
    return gWAICapturedFirstResponder;
}

%hook UIWindow

- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    %orig(motion, event);
    if (motion != UIEventSubtypeMotionShake) return;
    if (![Fr33d0mSettings sharedSettings].shakeToOpen) return;

    // While typing, iOS uses shake for "Undo Typing"; don't stack our sheet on top of that alert
    UIResponder *fr = fr33d0m_currentFirstResponder();
    if (fr && [fr conformsToProtocol:@protocol(UITextInput)] &&
        [UIApplication sharedApplication].applicationSupportsShakeToEdit) {
        return;
    }

    UIViewController *root = self.rootViewController;
    if (!root && self.isKeyWindow) {
        root = fr33d0m_getTopViewController();
    }
    if (!root) return;
    while (root.presentedViewController) {
        root = root.presentedViewController;
    }
    if ([root isKindOfClass:[UIAlertController class]] || root.isBeingPresented || root.isBeingDismissed) return;
    if ([root isKindOfClass:[UINavigationController class]]) {
        UINavigationController *n = (UINavigationController *)root;
        if ([n.topViewController isKindOfClass:[Fr33d0mSettingsViewController class]]) {
            return;
        }
    }
    if (![root isKindOfClass:[Fr33d0mSettingsViewController class]]) {
        Fr33d0mSettingsViewController *settingsVC = [[Fr33d0mSettingsViewController alloc] init];
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
        nav.modalPresentationStyle = UIModalPresentationPageSheet;
        [root presentViewController:nav animated:YES completion:nil];
    }
}

%end

// -------------------------------------------------------------
// Shared UI helpers: toast + Photos export
// -------------------------------------------------------------
static UIViewController *fr33d0m_getTopViewController(void);

static void fr33d0m_showToast(NSString *text) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = nil;
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (w.isKeyWindow) { window = w; break; }
            }
            if (window) break;
        }
        if (!window) return;
        UILabel *toast = [[UILabel alloc] init];
        toast.text = text;
        toast.textColor = [UIColor whiteColor];
        toast.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        toast.textAlignment = NSTextAlignmentCenter;
        toast.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.8];
        toast.numberOfLines = 2;
        toast.layer.cornerRadius = 14;
        toast.clipsToBounds = YES;
        CGFloat maxWidth = window.bounds.size.width - 64;
        CGSize fit = [toast sizeThatFits:CGSizeMake(maxWidth - 32, CGFLOAT_MAX)];
        CGFloat w = MIN(maxWidth, fit.width + 32);
        CGFloat h = fit.height + 20;
        CGFloat bottomInset = window.safeAreaInsets.bottom;
        toast.frame = CGRectMake((window.bounds.size.width - w) / 2.0, window.bounds.size.height - bottomInset - h - 90, w, h);
        toast.alpha = 0.0;
        toast.userInteractionEnabled = NO;
        [window addSubview:toast];
        [UIView animateWithDuration:0.2 animations:^{ toast.alpha = 1.0; } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.3 delay:1.6 options:0 animations:^{ toast.alpha = 0.0; } completion:^(BOOL done) {
                [toast removeFromSuperview];
            }];
        }];
    });
}

static NSString *fr33d0m_imageUTIForData(NSData *data) {
    if (data.length < 12) return nil;
    const uint8_t *b = (const uint8_t *)data.bytes;
    if (b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return @"public.jpeg";
    if (b[0] == 0x89 && b[1] == 'P' && b[2] == 'N' && b[3] == 'G') return @"public.png";
    if (b[0] == 'G' && b[1] == 'I' && b[2] == 'F') return @"com.compuserve.gif";
    if (b[4] == 'f' && b[5] == 't' && b[6] == 'y' && b[7] == 'p' &&
        ((b[8] == 'h' && b[9] == 'e' && b[10] == 'i') || (b[8] == 'm' && b[9] == 'i' && b[10] == 'f'))) return @"public.heic";
    return nil;
}

static void fr33d0m_finishPhotosSave(BOOL success, NSString *tempPath) {
    if (tempPath) {
        [[NSFileManager defaultManager] removeItemAtPath:tempPath error:nil];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        UINotificationFeedbackGenerator *gen = [[UINotificationFeedbackGenerator alloc] init];
        [gen notificationOccurred:success ? UINotificationFeedbackTypeSuccess : UINotificationFeedbackTypeError];
    });
    fr33d0m_showToast(success ? @"Saved to Photos" : @"Couldn't save to Photos");
}

// Saves the original file when Photos understands it (keeps full quality + metadata), else re-encodes.
static void fr33d0m_saveMediaFileToPhotos(NSString *mediaPath) {
    NSData *data = [NSData dataWithContentsOfFile:mediaPath options:NSDataReadingMappedIfSafe error:nil];
    NSString *imageUTI = fr33d0m_imageUTIForData(data);
    UIImage *img = imageUTI ? nil : [UIImage imageWithContentsOfFile:mediaPath];

    NSURL *videoURL = nil;
    NSString *tempVideoPath = nil;
    if (!imageUTI && !img) {
        NSString *ext = [mediaPath.pathExtension lowercaseString];
        if ([ext isEqualToString:@"mp4"] || [ext isEqualToString:@"mov"] || [ext isEqualToString:@"m4v"]) {
            videoURL = [NSURL fileURLWithPath:mediaPath];
        } else {
            tempVideoPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
                [NSString stringWithFormat:@"fr33d0m_status_%@.mp4", [NSUUID UUID].UUIDString]];
            if ([[NSFileManager defaultManager] copyItemAtPath:mediaPath toPath:tempVideoPath error:nil]) {
                videoURL = [NSURL fileURLWithPath:tempVideoPath];
            } else {
                tempVideoPath = nil;
                videoURL = [NSURL fileURLWithPath:mediaPath];
            }
        }
    }

    [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
        if (imageUTI) {
            PHAssetCreationRequest *req = [PHAssetCreationRequest creationRequestForAsset];
            PHAssetResourceCreationOptions *opts = [[PHAssetResourceCreationOptions alloc] init];
            opts.uniformTypeIdentifier = imageUTI;
            [req addResourceWithType:PHAssetResourceTypePhoto data:data options:opts];
        } else if (img) {
            [PHAssetChangeRequest creationRequestForAssetFromImage:img];
        } else if (videoURL) {
            [PHAssetChangeRequest creationRequestForAssetFromVideoAtFileURL:videoURL];
        }
    } completionHandler:^(BOOL success, NSError * _Nullable error) {
        if (!success && imageUTI) {
            // Photos rejected the original bytes: fall back to a re-encoded copy
            UIImage *fallback = [UIImage imageWithData:data];
            if (fallback) {
                [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
                    [PHAssetChangeRequest creationRequestForAssetFromImage:fallback];
                } completionHandler:^(BOOL ok, NSError * _Nullable err) {
                    fr33d0m_finishPhotosSave(ok, nil);
                }];
                return;
            }
        }
        fr33d0m_finishPhotosSave(success, tempVideoPath);
    }];
}

// -------------------------------------------------------------
// 8. Media: Status Story Downloader & Direct Uncompressed Media
// -------------------------------------------------------------
static BOOL fr33d0m_isIncomingStatusObject(id statusObj) {
    if (!statusObj) return YES;
    @try {
        if ([statusObj respondsToSelector:@selector(isFromMe)]) {
            return ![(Fr33d0mStatusModelProbe *)statusObj isFromMe];
        }
        if ([statusObj respondsToSelector:@selector(statusModel)]) {
            id model = [(Fr33d0mStatusModelProbe *)statusObj statusModel];
            if ([model respondsToSelector:@selector(isFromMe)]) {
                return ![(Fr33d0mStatusModelProbe *)model isFromMe];
            }
        }
        if ([statusObj respondsToSelector:@selector(message)]) {
            id msg = [(Fr33d0mStatusModelProbe *)statusObj message];
            if ([msg respondsToSelector:@selector(isFromMe)]) {
                return ![(Fr33d0mStatusModelProbe *)msg isFromMe];
            }
        }
    } @catch (NSException *e) {}
    return YES;
}

static NSString *fr33d0m_existingStatusFilePath(id obj) {
    if (!obj) return nil;
    NSFileManager *fm = [NSFileManager defaultManager];
    @try {
        if ([obj respondsToSelector:@selector(mediaPath)]) {
            NSString *p = [(Fr33d0mStatusModelProbe *)obj mediaPath];
            if ([p isKindOfClass:[NSString class]] && p.length > 0 && [fm fileExistsAtPath:p]) {
                return p;
            }
        }
        if ([obj respondsToSelector:@selector(mediaFilePathURL)]) {
            NSURL *u = [(Fr33d0mStatusModelProbe *)obj mediaFilePathURL];
            if ([u isKindOfClass:[NSURL class]] && u.path.length > 0 && [fm fileExistsAtPath:u.path]) {
                return u.path;
            }
        }
        if ([obj respondsToSelector:@selector(pjpegTemporaryMediaPath)]) {
            NSString *p = [(Fr33d0mStatusModelProbe *)obj pjpegTemporaryMediaPath];
            if ([p isKindOfClass:[NSString class]] && p.length > 0 && [fm fileExistsAtPath:p]) {
                return p;
            }
        }
    } @catch (NSException *e) {}
    return nil;
}

static NSString *fr33d0m_selectedStatusPath(id item) {
    NSString *mediaPath = fr33d0m_existingStatusFilePath(item);
    if (!mediaPath && [item respondsToSelector:@selector(statusModel)]) {
        mediaPath = fr33d0m_existingStatusFilePath([(Fr33d0mStatusModelProbe *)item statusModel]);
    }
    if (!mediaPath && [item respondsToSelector:@selector(message)]) {
        id msg = [(Fr33d0mStatusModelProbe *)item message];
        mediaPath = fr33d0m_existingStatusFilePath(msg);
    }
    if (!mediaPath && item) {
        @try {
            id message = [item respondsToSelector:@selector(message)] ? [(Fr33d0mStatusModelProbe *)item message] : item;
            id legacyPath = [message valueForKeyPath:@"mediaItem.mediaLocalPath"];
            if ([legacyPath isKindOfClass:[NSString class]] &&
                [[NSFileManager defaultManager] fileExistsAtPath:legacyPath]) {
                mediaPath = legacyPath;
            }
        } @catch (NSException *e) {}
    }
    return mediaPath;
}

static void fr33d0m_saveSelectedStatus(id item, id displayed) {
    @try {
        NSString *path = fr33d0m_selectedStatusPath(item) ?: fr33d0m_selectedStatusPath(displayed);
        if (path) fr33d0m_saveMediaFileToPhotos(path);
        else fr33d0m_showToast(@"Status media isn't downloaded yet");
    } @catch (NSException *exception) {
        fr33d0m_showToast(@"Couldn't save to Photos");
    }
}

static void fr33d0m_saveStatusFromSection(UIView *section) {
    if (![Fr33d0mSettings sharedSettings].statusDownloader) return;
    // WhatsApp can build this menu before the viewer has selected a status.
    @try {
        Class viewerClass = NSClassFromString(@"WAStatusViewerViewController");
        if (!viewerClass || !section) return;

        UIResponder *responder = section;
        while (responder && ![responder isKindOfClass:viewerClass]) responder = responder.nextResponder;
        WAStatusViewerViewController *viewer = (WAStatusViewerViewController *)responder;
        if (!viewer && [section respondsToSelector:@selector(delegate)]) {
            id candidate = [section valueForKey:@"delegate"];
            if (candidate && !fr33d0m_isProxyObject(candidate) && [candidate isKindOfClass:viewerClass]) {
                viewer = candidate;
            }
        }
        id selected = [viewer respondsToSelector:@selector(currentStatusItem)] ? [viewer currentStatusItem] : nil;
        id displayed = [viewer respondsToSelector:@selector(displayedStatus)] ? [viewer displayedStatus] : nil;
        fr33d0m_saveSelectedStatus(selected, displayed);
    } @catch (NSException *exception) {
        fr33d0m_showToast(@"Couldn't save to Photos");
    }
}

static __thread void *gWAIActiveStatusSectionPtr = NULL;

static id fr33d0m_makeWDSSaveActionGroup(UIView *section) {
    Class actionCls = NSClassFromString(@"WDSActionConfiguration");
    Class groupCls = NSClassFromString(@"WDSActionGroupConfiguration");
    if (!actionCls || !groupCls) return nil;

    SEL actionSel = @selector(actionWithTitle:callback:);
    Method actionMethod = class_getClassMethod(actionCls, actionSel);
    SEL groupSel = @selector(initWithActions:);
    Method groupMethod = class_getInstanceMethod(groupCls, groupSel);
    if (!actionMethod || !groupMethod) return nil;
    if (method_getNumberOfArguments(actionMethod) != 4 || method_getNumberOfArguments(groupMethod) != 3) return nil;

    char retType[16] = {0};
    method_getReturnType(actionMethod, retType, sizeof(retType));
    if (retType[0] != '@') return nil;
    method_getReturnType(groupMethod, retType, sizeof(retType));
    if (retType[0] != '@') return nil;

    __weak UIView *weakSection = section;
    void (^callback)(void) = ^{
        fr33d0m_saveStatusFromSection(weakSection);
    };
    id action = ((id (*)(id, SEL, NSString *, id))objc_msgSend)(actionCls, actionSel, @"Save to Photos", callback);
    if (!action) return nil;
    id group = [((WDSActionGroupConfiguration *)[groupCls alloc]) initWithActions:@[action]];
    return group;
}

%hook WAStatusViewerViewController

- (void)markCurrentStatusAsViewed {
    if ([Fr33d0mSettings sharedSettings].anonymousStatus) {
        id cur = [self respondsToSelector:@selector(displayedStatus)] ? [self displayedStatus] : nil;
        if (!cur && [self respondsToSelector:@selector(currentStatusItem)]) {
            cur = [self currentStatusItem];
        }
        if (!cur || fr33d0m_isIncomingStatusObject(cur)) {
            return;
        }
    }
    %orig;
}

- (void)markStatusAsViewingIfNeeded:(id)status {
    if ([Fr33d0mSettings sharedSettings].anonymousStatus && (!status || fr33d0m_isIncomingStatusObject(status))) {
        return;
    }
    %orig(status);
}

- (void)addButtonsToActionSheet:(WAActionSheetPresenter *)actionSheet forIncomingStatusMessage:(id)arg2 {
    %orig;
    if ([Fr33d0mSettings sharedSettings].statusDownloader && actionSheet) {
        @try {
            if ([actionSheet respondsToSelector:@selector(addButtonWithTitle:image:useBoldText:handler:)]) {
                id selected = arg2 ?: ([self respondsToSelector:@selector(displayedStatus)] ? [self displayedStatus] : nil);
                [actionSheet addButtonWithTitle:@"Save to Photos" image:nil useBoldText:NO handler:^(id action) {
                    fr33d0m_saveSelectedStatus(selected, nil);
                }];
            }
        } @catch (NSException *e) {}
    }
}


%end

%hook WDSMenuConfiguration

+ (id)deferredWithTitle:(id)title groups:(id)groups {
    UIView *activeSection = (__bridge UIView *)gWAIActiveStatusSectionPtr;
    if (!activeSection || ![Fr33d0mSettings sharedSettings].statusDownloader || !groups) {
        return %orig(title, groups);
    }
    __weak UIView *weakSection = activeSection;
    NSArray *(^origGroups)(void) = [groups copy];
    NSArray *(^wrappedGroups)(void) = ^NSArray *{
        NSArray *result = origGroups ? origGroups() : @[];
        if (![Fr33d0mSettings sharedSettings].statusDownloader) {
            return result;
        }
        @try {
            if (!result || fr33d0m_isProxyObject(result) || ![result isKindOfClass:[NSArray class]]) {
                return result;
            }
            id saveGroup = fr33d0m_makeWDSSaveActionGroup(weakSection);
            if (saveGroup) {
                return [result arrayByAddingObject:saveGroup];
            }
        } @catch (NSException *e) {}
        return result;
    };
    return %orig(title, wrappedGroups);
}

%end

%hook WAStatusViewerSectionView

- (UIMenu *)headerViewMenuForMoreOptions:(id)arg1 {
    BOOL enabled = [Fr33d0mSettings sharedSettings].statusDownloader;
    void *prevSection = gWAIActiveStatusSectionPtr;
    if (enabled) {
        gWAIActiveStatusSectionPtr = (__bridge void *)self;
    }
    id menu = %orig(arg1);
    gWAIActiveStatusSectionPtr = prevSection;
    if (!enabled || !menu || fr33d0m_isProxyObject(menu)) {
        return menu;
    }
    @try {
        if (![menu isKindOfClass:[UIMenu class]]) {
            return menu;
        }
        __weak UIView *weakSection = (UIView *)self;
        UIAction *saveAction = [UIAction actionWithTitle:@"Save to Photos"
                                                   image:[UIImage systemImageNamed:@"square.and.arrow.down"]
                                              identifier:nil
                                                 handler:^(__kindof UIAction * _Nonnull action) {
            fr33d0m_saveStatusFromSection(weakSection);
        }];
        if (!saveAction) {
            return menu;
        }
        NSArray *children = [((UIMenu *)menu).children isKindOfClass:[NSArray class]] ? ((UIMenu *)menu).children : @[];
        return [(UIMenu *)menu menuByReplacingChildren:[children arrayByAddingObject:saveAction]];
    } @catch (NSException *e) {
        return menu;
    }
}

%end

// -------------------------------------------------------------
// 9. Root Expiry & Deprecation Alerts Suppression
// -------------------------------------------------------------
%hook WARootViewController

- (bool)isBuildExpired {
    return NO;
}

- (void)expireBuild {
    return;
}

%end

%hook WhatsAppAppDelegate

- (bool)isBuildExpired {
    return NO;
}

%end

%hook WARootViewControllerInitializationManager

- (bool)isBuildExpired {
    return NO;
}

- (void)setBuildExpiredByServer {
    return;
}

%end

%hook WamEventDaily

- (double)iphone_jailbroken {
    return 0;
}

- (NSString *)os_build_number {
    fr33d0m_initSpoofConfig();
    if (!gShouldSpoofNetwork) return %orig;
    return gNetworkOSBuild;
}

- (void)setOs_build_number:(NSString *)build {
    fr33d0m_initSpoofConfig();
    %orig(!gShouldSpoofNetwork ? build : gNetworkOSBuild);
}

%end

// -------------------------------------------------------------
// 10. Chat Super-Powers: Unlimited Pins & Forward Limit Bypass
// -------------------------------------------------------------
%hook WAChatSession

- (BOOL)canPinLocally {
    if ([Fr33d0mSettings sharedSettings].unlimitedPinnedChats) {
        return YES;
    }
    return %orig;
}

- (BOOL)canPin {
    if ([Fr33d0mSettings sharedSettings].unlimitedPinnedChats) {
        return YES;
    }
    return %orig;
}

%end

%hook WAChatStorage

- (BOOL)canPinChatSession:(id)arg1 {
    if ([Fr33d0mSettings sharedSettings].unlimitedPinnedChats) {
        return YES;
    }
    return %orig(arg1);
}

- (unsigned long long)pinnedChatSessionCount {
    if ([Fr33d0mSettings sharedSettings].unlimitedPinnedChats) {
        return 0;
    }
    return %orig;
}

%end

%hook WAMessagePresenterHelper

- (long long)forwardLimit {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return 999;
    }
    return %orig;
}

- (BOOL)areMessagesWithinForwardLimit:(id)arg1 {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return YES;
    }
    return %orig(arg1);
}

%end

%hook WAForwardPickerViewController

- (long long)forwardLimit {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return 999;
    }
    return %orig;
}

- (BOOL)areMessagesWithinForwardLimit:(id)arg1 {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return YES;
    }
    return %orig(arg1);
}

- (void)configureForFrequentlyForwardedFanoutLimited {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        if ([self respondsToSelector:@selector(configureForRaisedFanoutLimit:)]) {
            [self configureForRaisedFanoutLimit:999];
        }
        return;
    }
    %orig;
}

- (BOOL)reachedGroupForwardingLimit {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return NO;
    }
    return %orig;
}

- (BOOL)showForwardLimitStatusUpsellIfNeeded {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return NO;
    }
    return %orig;
}

%end

%hook WAForwardPickerViewControllerMain

- (void)configureForwardingLimitsForMessages:(id)messages allItemsAreMessages:(BOOL)allItemsAreMessages {
    %orig(messages, allItemsAreMessages);
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        if ([self respondsToSelector:@selector(configureForRaisedFanoutLimit:)]) {
            [(WAForwardPickerViewController *)self configureForRaisedFanoutLimit:999];
        }
    }
}

- (BOOL)forwardPickerDataSourceShouldProhibitFrequentlyForwardedMessage:(id)arg1 {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return NO;
    }
    return %orig(arg1);
}

- (void)configureForFrequentlyForwardedOnNextForward {
    if ([Fr33d0mSettings sharedSettings].bypassForwardLimit) {
        return;
    }
    %orig;
}

%end

static UIViewController *fr33d0m_getTopViewController(void) {
    UIWindow *fallbackWindow = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            for (UIWindow *w in ws.windows) {
                if (!fallbackWindow) fallbackWindow = w;
                if (w.isKeyWindow) {
                    UIViewController *top = w.rootViewController;
                    while (top.presentedViewController) {
                        top = top.presentedViewController;
                    }
                    return top;
                }
            }
        }
    }
    if (fallbackWindow && fallbackWindow.rootViewController) {
        UIViewController *top = fallbackWindow.rootViewController;
        while (top.presentedViewController) {
            top = top.presentedViewController;
        }
        return top;
    }
    return nil;
}

// -------------------------------------------------------------
// Face ID / Touch ID Chat Lock (Lock All Chats)
// -------------------------------------------------------------
static const NSInteger kWAIChatLockOverlayTag = 888777;
static char kWAChatAuthGenKey;
static char kWAChatAuthInProgressKey;
static char kWAChatHidAccessoryKey;
// Chat approvals expire when the app backgrounds or Chat Lock is re-enabled.
static NSUInteger gWAIChatLockGeneration = 1;
static BOOL gWAIChatLockWasEnabled;
static NSHashTable<UIViewController *> *gWAIVisibleChatVCs = nil;

static NSString *fr33d0m_biometryName(void) {
    static NSString *name = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        LAContext *ctx = [[LAContext alloc] init];
        NSError *err = nil;
        name = @"Passcode";
        if ([ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthenticationWithBiometrics error:&err]) {
            if (ctx.biometryType == LABiometryTypeFaceID) name = @"Face ID";
            else if (ctx.biometryType == LABiometryTypeTouchID) name = @"Touch ID";
        }
    });
    return name;
}

static NSHashTable *fr33d0m_visibleChatVCs(void) {
    if (!gWAIVisibleChatVCs) gWAIVisibleChatVCs = [NSHashTable weakObjectsHashTable];
    return gWAIVisibleChatVCs;
}

static BOOL fr33d0m_chatNeedsUnlock(UIViewController *vc) {
    if (![Fr33d0mSettings sharedSettings].lockAllChats) return NO;
    NSNumber *gen = objc_getAssociatedObject(vc, &kWAChatAuthGenKey);
    return gen.unsignedIntegerValue != gWAIChatLockGeneration;
}

static BOOL fr33d0m_chatHasLockOverlay(UIViewController *vc) {
    return [vc.viewIfLoaded viewWithTag:kWAIChatLockOverlayTag] != nil;
}

static void fr33d0m_authenticateChat(UIViewController *vc);

@interface Fr33d0mChatLockTapTarget : NSObject
@property (nonatomic, weak) UIViewController *chatVC;
- (void)handleTap:(UITapGestureRecognizer *)gr;
@end

@implementation Fr33d0mChatLockTapTarget
- (void)handleTap:(UITapGestureRecognizer *)gr {
    UIViewController *vc = self.chatVC;
    if (vc) fr33d0m_authenticateChat(vc);
}
@end

static char kWAChatLockTapTargetKey;

// The composer bar is the chat's inputAccessoryView, which lives in the keyboard window above our overlay.
static void fr33d0m_setChatAccessoryHidden(UIViewController *vc, BOOL hidden) {
    UIView *acc = nil;
    @try { acc = vc.inputAccessoryView; } @catch (NSException *e) {}
    if (hidden) {
        if (acc && !acc.hidden) {
            acc.hidden = YES;
            objc_setAssociatedObject(vc, &kWAChatHidAccessoryKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    } else if ([objc_getAssociatedObject(vc, &kWAChatHidAccessoryKey) boolValue]) {
        objc_setAssociatedObject(vc, &kWAChatHidAccessoryKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        acc.hidden = NO;
    }
}

static void fr33d0m_showChatLockOverlay(UIViewController *vc) {
    UIView *root = vc.viewIfLoaded;
    if (!root) return;
    // Close the keyboard so typed drafts aren't visible while locked
    UIResponder *fr = fr33d0m_currentFirstResponder();
    if (fr && fr != vc && [fr conformsToProtocol:@protocol(UITextInput)]) {
        [fr resignFirstResponder];
    }
    fr33d0m_setChatAccessoryHidden(vc, YES);

    UIView *existing = [root viewWithTag:kWAIChatLockOverlayTag];
    if (existing) {
        existing.alpha = 1.0;
        [root bringSubviewToFront:existing];
        return;
    }

    UIVisualEffectView *blurView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    blurView.frame = root.bounds;
    blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    blurView.tag = kWAIChatLockOverlayTag;

    UIImageView *lockIcon = [[UIImageView alloc] initWithFrame:CGRectMake((blurView.bounds.size.width - 64) / 2, blurView.bounds.size.height / 2 - 60, 64, 64)];
    lockIcon.image = [UIImage systemImageNamed:@"lock.shield.fill"];
    lockIcon.tintColor = [UIColor systemGreenColor];
    lockIcon.contentMode = UIViewContentModeScaleAspectFit;
    lockIcon.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [blurView.contentView addSubview:lockIcon];

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(20, blurView.bounds.size.height / 2 + 16, blurView.bounds.size.width - 40, 48)];
    lbl.text = [NSString stringWithFormat:@"Chat Locked\nTap to unlock with %@", fr33d0m_biometryName()];
    lbl.numberOfLines = 2;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    lbl.textAlignment = NSTextAlignmentCenter;
    lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [blurView.contentView addSubview:lbl];

    Fr33d0mChatLockTapTarget *target = [[Fr33d0mChatLockTapTarget alloc] init];
    target.chatVC = vc;
    objc_setAssociatedObject(blurView, &kWAChatLockTapTargetKey, target, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [blurView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:target action:@selector(handleTap:)]];

    [root addSubview:blurView];
}

static void fr33d0m_removeChatLockOverlay(UIViewController *vc, BOOL animated) {
    UIView *v = [vc.viewIfLoaded viewWithTag:kWAIChatLockOverlayTag];
    fr33d0m_setChatAccessoryHidden(vc, NO);
    if (!v) return;
    v.tag = 0;
    if (animated) {
        [UIView animateWithDuration:0.2 animations:^{ v.alpha = 0.0; } completion:^(BOOL finished) { [v removeFromSuperview]; }];
    } else {
        [v removeFromSuperview];
    }
}

static void fr33d0m_leaveLockedChat(UIViewController *vc) {
    if (vc.navigationController && vc.navigationController.viewControllers.count > 1 &&
        vc.navigationController.topViewController == vc) {
        [vc.navigationController popViewControllerAnimated:YES];
    } else if (vc.presentingViewController) {
        [vc dismissViewControllerAnimated:YES completion:nil];
    }
    // Otherwise (e.g. iPad split view root) the overlay stays up and can be tapped to retry.
}

static void fr33d0m_authenticateChat(UIViewController *vc) {
    if (!vc || !fr33d0m_chatNeedsUnlock(vc)) {
        if (vc) fr33d0m_removeChatLockOverlay(vc, NO);
        return;
    }
    fr33d0m_showChatLockOverlay(vc);
    if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) return; // retried on didBecomeActive
    if ([objc_getAssociatedObject(vc, &kWAChatAuthInProgressKey) boolValue]) return;

    LAContext *context = [[LAContext alloc] init];
    context.localizedCancelTitle = @"Cancel";
    NSError *authError = nil;
    if (![context canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&authError]) {
        NSLog(@"[Fr33d0m] Chat authentication unavailable: %@", authError);
        if (authError.code == LAErrorPasscodeNotSet) {
            fr33d0m_showToast(@"Set a device passcode to unlock your chats");
            fr33d0m_leaveLockedChat(vc);
        } else {
            fr33d0m_leaveLockedChat(vc);
        }
        return;
    }

    objc_setAssociatedObject(vc, &kWAChatAuthInProgressKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSUInteger generationAtStart = gWAIChatLockGeneration;
    __weak UIViewController *weakVC = vc;
    [context evaluatePolicy:LAPolicyDeviceOwnerAuthentication
            localizedReason:@"Authenticate to unlock this chat"
                      reply:^(BOOL success, NSError * _Nullable error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            UIViewController *strongVC = weakVC;
            if (!strongVC) return;
            objc_setAssociatedObject(strongVC, &kWAChatAuthInProgressKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (![Fr33d0mSettings sharedSettings].lockAllChats) return;
            if (generationAtStart != gWAIChatLockGeneration) {
                if (strongVC.viewIfLoaded.window) fr33d0m_authenticateChat(strongVC);
                return;
            }
            if (success) {
                objc_setAssociatedObject(strongVC, &kWAChatAuthGenKey, @(gWAIChatLockGeneration), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                fr33d0m_removeChatLockOverlay(strongVC, YES);
                if (strongVC.canBecomeFirstResponder && !strongVC.isFirstResponder && strongVC.viewIfLoaded.window) {
                    [strongVC becomeFirstResponder]; // bring the composer bar back
                }
                return;
            }
            switch (error.code) {
                case LAErrorUserCancel:
                case LAErrorAuthenticationFailed:
                case LAErrorUserFallback:
                    fr33d0m_leaveLockedChat(strongVC);
                    break;
                default:
                    // System / app cancel (backgrounding, incoming call) or lockout: stay locked, tap to retry
                    break;
            }
        });
    }];
}

%hook WAChatViewController

- (void)viewWillAppear:(BOOL)animated {
    %orig(animated);
    [fr33d0m_visibleChatVCs() addObject:self];
    if (![Fr33d0mSettings sharedSettings].lockAllChats) {
        fr33d0m_removeChatLockOverlay(self, NO);
        return;
    }
    if (!fr33d0m_chatNeedsUnlock(self)) return;
    fr33d0m_showChatLockOverlay(self);
    __weak UIViewController *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        fr33d0m_authenticateChat(weakSelf);
    });
}

- (void)viewDidDisappear:(BOOL)animated {
    %orig(animated);
    [fr33d0m_visibleChatVCs() removeObject:self];
    if ([self isMovingFromParentViewController] || [self isBeingDismissed]) {
        objc_setAssociatedObject(self, &kWAChatAuthGenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (UIView *)inputAccessoryView {
    UIView *acc = %orig;
    if (acc && !acc.hidden && fr33d0m_chatHasLockOverlay(self)) {
        acc.hidden = YES;
        objc_setAssociatedObject(self, &kWAChatHidAccessoryKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return acc;
}

%end

static void fr33d0m_chatLockAppDidEnterBackground(void) {
    gWAIChatLockGeneration++;
    if (![Fr33d0mSettings sharedSettings].lockAllChats) return;
    // Cover open chats now so the app switcher snapshot never shows them
    for (UIViewController *vc in fr33d0m_visibleChatVCs().allObjects) {
        if (vc.viewIfLoaded.window) fr33d0m_showChatLockOverlay(vc);
    }
}

static void fr33d0m_chatLockAppDidBecomeActive(void) {
    if (![Fr33d0mSettings sharedSettings].lockAllChats) return;
    for (UIViewController *vc in fr33d0m_visibleChatVCs().allObjects) {
        if (vc.viewIfLoaded.window && fr33d0m_chatNeedsUnlock(vc)) {
            fr33d0m_authenticateChat(vc);
        }
    }
}

static void fr33d0m_chatLockSettingsChanged(void) {
    BOOL enabled = [Fr33d0mSettings sharedSettings].lockAllChats;
    if (enabled && !gWAIChatLockWasEnabled) gWAIChatLockGeneration++;
    gWAIChatLockWasEnabled = enabled;
    if (enabled) {
        for (UIViewController *vc in fr33d0m_visibleChatVCs().allObjects) {
            if (vc.viewIfLoaded.window && fr33d0m_chatNeedsUnlock(vc)) {
                fr33d0m_showChatLockOverlay(vc);
            }
        }
        return;
    }
    for (UIViewController *vc in fr33d0m_visibleChatVCs().allObjects) {
        fr33d0m_removeChatLockOverlay(vc, YES);
    }
}

// -------------------------------------------------------------
// 10. Call Confirm / Call Guard
// -------------------------------------------------------------
// WhatsApp has several outgoing-call entry points that can call each other. After the user confirms,
// synchronous nested entry points pass straight through instead of asking again.
static __thread int tWAICallBypassDepth = 0;
static __weak UIAlertController *gWAICallPrompt;
static volatile BOOL gWAIAppIsActive = NO; // maintained from UIApplication notifications in %ctor

static BOOL fr33d0m_interceptOutgoingCall(BOOL isVideo, BOOL isGroup, void (^proceed)(void)) {
    if (![Fr33d0mSettings sharedSettings].callConfirm) return NO;
    if (tWAICallBypassDepth > 0) return NO;
    // Calls started from CallKit / Siri / Recents while WhatsApp isn't in front were already chosen deliberately
    if (!gWAIAppIsActive) return NO;

    void (^proceedCopy)(void) = [proceed copy];
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gWAICallPrompt) return; // a second entry point fired for the same tap
        UIViewController *top = fr33d0m_getTopViewController();
        if (!top || !top.viewIfLoaded.window) return;
        NSString *kind = isVideo ? @"Video" : @"Voice";
        NSString *title = [NSString stringWithFormat:@"Confirm %@%@ Call", isGroup ? @"Group " : @"", kind];
        NSString *msg = [NSString stringWithFormat:@"Are you sure you want to start a %@%@ call?", isGroup ? @"group " : @"", [kind lowercaseString]];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"Call" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            gWAICallPrompt = nil;
            tWAICallBypassDepth++;
            @try { proceedCopy(); }
            @finally { tWAICallBypassDepth--; }
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
            gWAICallPrompt = nil;
        }]];
        gWAICallPrompt = alert;
        [top presentViewController:alert animated:YES completion:nil];
    });
    return YES;
}

static BOOL fr33d0m_paramsIsVideo(id params) {
    @try {
        if ([params respondsToSelector:@selector(isVideo)]) {
            return [[params valueForKey:@"isVideo"] boolValue];
        }
    } @catch (NSException *e) {}
    return NO;
}

%hook WACallManager

// Older WhatsApp builds
- (void)internalAttemptOutgoingVoiceCallWithJIDs:(id)contactJIDs callUISource:(int)arg2 withVideo:(BOOL)isVideo groupJID:(id)arg4 {
    void (^proceed)(void) = ^{
        %orig(contactJIDs, arg2, isVideo, arg4);
    };
    if (fr33d0m_interceptOutgoingCall(isVideo, arg4 != nil, proceed)) return;
    %orig(contactJIDs, arg2, isVideo, arg4);
}

- (void)attemptOutgoingVoiceCallWithParams:(id)params completion:(id)completion {
    void (^proceed)(void) = ^{
        %orig(params, completion);
    };
    if (fr33d0m_interceptOutgoingCall(fr33d0m_paramsIsVideo(params), NO, proceed)) return;
    %orig(params, completion);
}

// WhatsApp 26.x one-to-one entry points
- (void)attemptOutgoingCallTo:(id)to callUISource:(int)src withVideo:(BOOL)video from:(id)from accountService:(id)acct startCallTimestamp:(double)ts callRandomID:(id)rid nfmVoiceCallPayload:(id)nfm deeplinkVoiceCallPayload:(id)deeplink {
    void (^proceed)(void) = ^{
        %orig(to, src, video, from, acct, ts, rid, nfm, deeplink);
    };
    if (fr33d0m_interceptOutgoingCall(video, NO, proceed)) return;
    %orig(to, src, video, from, acct, ts, rid, nfm, deeplink);
}

- (void)attemptOutgoingCallTo:(id)to callUISource:(int)src withVideo:(BOOL)video from:(id)from accountService:(id)acct startCallTimestamp:(double)ts callRandomID:(id)rid nfmVoiceCallPayload:(id)nfm deeplinkVoiceCallPayload:(id)deeplink foaSourceSurface:(id)foa completion:(id)completion {
    void (^proceed)(void) = ^{
        %orig(to, src, video, from, acct, ts, rid, nfm, deeplink, foa, completion);
    };
    if (fr33d0m_interceptOutgoingCall(video, NO, proceed)) return;
    %orig(to, src, video, from, acct, ts, rid, nfm, deeplink, foa, completion);
}

- (void)attemptOutgoingCallTo:(id)to callUISource:(int)src withVideo:(BOOL)video from:(id)from accountService:(id)acct createdWithoutContactBookAccess:(BOOL)noAB startCallTimestamp:(double)ts {
    void (^proceed)(void) = ^{
        %orig(to, src, video, from, acct, noAB, ts);
    };
    if (fr33d0m_interceptOutgoingCall(video, NO, proceed)) return;
    %orig(to, src, video, from, acct, noAB, ts);
}

- (void)attemptOutgoingCallTo:(id)to callUISource:(int)src withVideo:(BOOL)video from:(id)from accountService:(id)acct createdWithoutContactBookAccess:(BOOL)noAB startCallTimestamp:(double)ts callRandomID:(id)rid sourceView:(id)sourceView completion:(id)completion {
    void (^proceed)(void) = ^{
        %orig(to, src, video, from, acct, noAB, ts, rid, sourceView, completion);
    };
    if (fr33d0m_interceptOutgoingCall(video, NO, proceed)) return;
    %orig(to, src, video, from, acct, noAB, ts, rid, sourceView, completion);
}

// Group call entry points
- (void)attemptOutgoingGroupCallTo:(id)to callUISource:(int)src withVideo:(BOOL)video accountService:(id)acct startCallTimestamp:(double)ts {
    void (^proceed)(void) = ^{
        %orig(to, src, video, acct, ts);
    };
    if (fr33d0m_interceptOutgoingCall(video, YES, proceed)) return;
    %orig(to, src, video, acct, ts);
}

- (void)attemptOutgoingGroupCallTo:(id)to callUISource:(int)src withVideo:(BOOL)video groupJID:(id)group accountService:(id)acct isVoiceChat:(BOOL)voiceChat isMuted:(BOOL)muted startCallTimestamp:(double)ts completionHandler:(id)completion {
    void (^proceed)(void) = ^{
        %orig(to, src, video, group, acct, voiceChat, muted, ts, completion);
    };
    if (fr33d0m_interceptOutgoingCall(video, YES, proceed)) return;
    %orig(to, src, video, group, acct, voiceChat, muted, ts, completion);
}

- (void)attemptOutgoingGroupCallTo:(id)to callUISource:(int)src withVideo:(BOOL)video groupJID:(id)group accountService:(id)acct createdWithoutContactBookAccess:(BOOL)noAB isVoiceChat:(BOOL)voiceChat isMuted:(BOOL)muted startCallTimestamp:(double)ts callRandomID:(id)rid completionHandler:(id)completion {
    void (^proceed)(void) = ^{
        %orig(to, src, video, group, acct, noAB, voiceChat, muted, ts, rid, completion);
    };
    if (fr33d0m_interceptOutgoingCall(video, YES, proceed)) return;
    %orig(to, src, video, group, acct, noAB, voiceChat, muted, ts, rid, completion);
}

%end

// -------------------------------------------------------------
// 11. Dynamic Symbol Hooks for SharedModules / Global Scope
// -------------------------------------------------------------
static NSDate * (*_orig_WADeprecatedPlatformCutOffDate)(void);
static NSDate * (*_orig_WAAppExpirationDate)(void);
static BOOL (*_orig_WAIsAfterDeprecatedPlatformCutoffDate)(void);
static NSString * (*_orig_WASystemVersion)(void);
static NSString * (*_orig_WASystemVersionFromOSVersion)(NSOperatingSystemVersion);
static NSString * (*_orig_WABuildHTTPUserAgentString)(void);
static BOOL (*_orig_WAPresentDeviceNotSupportedAlertViewIfNeeded)(id);
static BOOL (*_orig_WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion)(id, void (^)(void), id);
static NSDate *_new_FarFutureDate(void) {
    return [NSDate distantFuture];
}

static BOOL _new_ReturnNO(void) {
    return NO;
}

static NSString *_new_WASystemVersion(void) {
    fr33d0m_initSpoofConfig();
    if (!gShouldSpoofNetwork && _orig_WASystemVersion) {
        return _orig_WASystemVersion();
    }
    return gNetworkOSVersion;
}

static NSString *_new_WASystemVersionFromOSVersion(NSOperatingSystemVersion version) {
    fr33d0m_initSpoofConfig();
    if (gShouldSpoofNetwork && gNetworkOSVersion.length > 0) {
        BOOL matchesReal = (version.majorVersion == gRealMajor &&
                            version.minorVersion == gRealMinor &&
                            version.patchVersion == gRealPatch);
        if (matchesReal) {
            return gNetworkOSVersion;
        }
    }
    if (_orig_WASystemVersionFromOSVersion) {
        return _orig_WASystemVersionFromOSVersion(version);
    }
    if (version.patchVersion > 0) {
        return [NSString stringWithFormat:@"%ld.%ld.%ld",
                (long)version.majorVersion, (long)version.minorVersion, (long)version.patchVersion];
    }
    return [NSString stringWithFormat:@"%ld.%ld",
            (long)version.majorVersion, (long)version.minorVersion];
}

static NSString *_new_WABuildHTTPUserAgentString(void) {
    NSString *ua = _orig_WABuildHTTPUserAgentString ? _orig_WABuildHTTPUserAgentString() : nil;
    fr33d0m_initSpoofConfig();
    if (!ua.length || !gShouldSpoofNetwork || !gNetworkOSVersion.length) return ua;
    NSString *target = [NSString stringWithFormat:@"/%@ Device/", gNetworkOSVersion];
    NSArray<NSString *> *candidates = @[
        gRealVersionStr.length ? [NSString stringWithFormat:@"/%@ Device/", gRealVersionStr] : @"",
        [NSString stringWithFormat:@"/%ld.%ld Device/", (long)gRealMajor, (long)gRealMinor]
    ];
    for (NSString *cand in candidates) {
        if (cand.length > 0 && [ua containsString:cand]) {
            return [ua stringByReplacingOccurrencesOfString:cand withString:target];
        }
    }
    return ua;
}

static BOOL _new_PresentDeviceNotSupported(id arg0) {
    return NO;
}

static BOOL _new_PresentJailbrokenNotSupported(id arg0, void (^completion)(void), id arg2) {
    return NO;
}

static void fr33d0m_installClientPayloadHooks(void) {
    if (!gShouldSpoofNetwork || !gNetworkOSVersion.length || !gNetworkOSBuild.length) return;
    Class cls = NSClassFromString(@"WAPBClientPayload_UserAgent");
    if (!cls) return;

    NSArray<NSString *> *fields = @[@"osVersion", @"osBuildNumber"];
    NSArray<NSString *> *setters = @[@"setOsVersion:", @"setOsBuildNumber:"];
    NSArray<NSString *> *values = @[gNetworkOSVersion, gNetworkOSBuild];

    for (NSUInteger i = 0; i < fields.count; i++) {
        NSString *field = fields[i];
        objc_property_t prop = class_getProperty(cls, field.UTF8String);
        const char *attrs = prop ? property_getAttributes(prop) : NULL;
        if (!attrs || !strstr(attrs, "T@\"NSString\"")) continue;

        SEL setter = NSSelectorFromString(setters[i]);
        Method sm = class_getInstanceMethod(cls, setter);
        if (!sm && [cls resolveInstanceMethod:setter]) sm = class_getInstanceMethod(cls, setter);
        SEL getter = NSSelectorFromString(field);
        Method gm = class_getInstanceMethod(cls, getter);
        if (!gm && [cls resolveInstanceMethod:getter]) gm = class_getInstanceMethod(cls, getter);

        if (!sm || !gm || method_getNumberOfArguments(sm) != 3 || method_getNumberOfArguments(gm) != 2) continue;
        char sRet[16] = {0}, sArg[16] = {0}, gRet[16] = {0};
        method_getReturnType(sm, sRet, sizeof(sRet));
        method_getArgumentType(sm, 2, sArg, sizeof(sArg));
        method_getReturnType(gm, gRet, sizeof(gRet));
        if (sRet[0] != 'v' || sArg[0] != '@' || gRet[0] != '@') continue;

        NSString *rep = values[i];
        IMP origSet = method_getImplementation(sm);
        IMP hookSet = imp_implementationWithBlock(^(id receiver, id val) {
            ((void(*)(id, SEL, id))origSet)(receiver, setter, rep);
        });
        class_replaceMethod(cls, setter, hookSet, method_getTypeEncoding(sm));

        IMP origGet = method_getImplementation(gm);
        IMP hookGet = imp_implementationWithBlock(^id(id receiver) {
            (void)((id(*)(id, SEL))origGet)(receiver, getter);
            return rep;
        });
        class_replaceMethod(cls, getter, hookGet, method_getTypeEncoding(gm));
        NSLog(@"[Fr33d0m] Hooked WAPBClientPayload_UserAgent.%@", field);
    }
}

static BOOL _new_DisableOpticCallCameraOnLegacyIOS(id receiver, SEL _cmd) {
    return NO;
}

// WhatsApp 26.x's Swift WACameraOptic / OpticImageSourceSupport pipeline relies on iOS 17's
// AVCaptureDeviceRotationCoordinator. On iOS 15-16 its fallback ImageSource rotation flips the
// front camera vertically on video calls, so keep video calls on WACallOCVideoCaptureView.
static void fr33d0m_installLegacyCallCameraFix(void) {
    fr33d0m_initSpoofConfig();
    if (gRealMajor <= 0 || gRealMajor >= 17) return;

    Class cls = NSClassFromString(@"WAABProperties");
    if (!cls) return;

    SEL sel = NSSelectorFromString(@"enable_calling_optic_camera_ios");
    Method m = class_getInstanceMethod(cls, sel);
    if (!m && [cls resolveInstanceMethod:sel]) {
        m = class_getInstanceMethod(cls, sel);
    }
    if (!m || method_getNumberOfArguments(m) != 2) return;

    char retType[16] = {0};
    method_getReturnType(m, retType, sizeof(retType));
    if (retType[0] != 'B' && retType[0] != 'c') return;

    class_replaceMethod(cls, sel, (IMP)&_new_DisableOpticCallCameraOnLegacyIOS, method_getTypeEncoding(m));
    NSLog(@"[Fr33d0m] Disabled broken pre-iOS 17 Optic call camera pipeline on iOS %ld", (long)gRealMajor);
}

typedef void (*WAHookFnPtr)(void *, void *, void **);

static void safelyHookSymbolOnce(const char *name, void *replacement, void **orig, WAHookFnPtr hookFn) {
    if (!hookFn) return;
    void *sym = dlsym(RTLD_DEFAULT, name);
    if (!sym && name[0] != '_') {
        char prefixed[128];
        snprintf(prefixed, sizeof(prefixed), "_%s", name);
        sym = dlsym(RTLD_DEFAULT, prefixed);
    }
    if (sym) {
        // Guard against 4-byte ARM64 unconditional B thunks so we never clobber the adjacent function
#if __has_feature(ptrauth_calls)
        const uint32_t *insnPtr = (const uint32_t *)ptrauth_strip(sym, ptrauth_key_asia);
#else
        const uint32_t *insnPtr = (const uint32_t *)sym;
#endif
        if ((uintptr_t)insnPtr % sizeof(uint32_t)) return;
        uint32_t insn;
        memcpy(&insn, insnPtr, sizeof(insn));
        if ((insn & 0xFC000000) == 0x14000000) {
            NSLog(@"[Fr33d0m] Skipping 4-byte ARM64 B thunk at %s", name);
            return;
        }
        NSLog(@"[Fr33d0m] Successfully hooked symbol %s", name);
        hookFn(sym, replacement, orig);
    } else {
        NSLog(@"[Fr33d0m] Symbol unavailable: %s", name);
    }
}

%ctor {
    @autoreleasepool {
        if (fr33d0m_isAppExtensionProcess() || fr33d0m_disabledAtLaunch()) {
            return;
        }
        NSLog(@"[Fr33d0m] Initializing v%s suite with dual-layer spoofing...", FR33D0M_VERSION);

        // Load settings & initialize real/spoofed OS config before hooking sysctl/plist
        fr33d0m_initSpoofConfig();
        fr33d0m_prepareSystemVersionSnapshot();

        // Preload SharedModules if available
        NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
        NSString *sharedModulesPath = [bundlePath stringByAppendingPathComponent:@"Frameworks/SharedModules.framework/SharedModules"];
        if (!dlopen([sharedModulesPath UTF8String], RTLD_LAZY)) {
            NSLog(@"[Fr33d0m] SharedModules could not be loaded: %s", dlerror());
        }

        %init;
        fr33d0m_installClientPayloadHooks();
        fr33d0m_installLegacyCallCameraFix();

        _orig_sysctlbyname = (int (*)(const char *, void *, size_t *, void *, size_t))dlsym(RTLD_NEXT, "sysctlbyname");
        _orig_sysctl = (int (*)(int *, u_int, void *, size_t *, void *, size_t))dlsym(RTLD_NEXT, "sysctl");
        _orig_fopen = (FILE *(*)(const char *, const char *))dlsym(RTLD_NEXT, "fopen");
        _orig_fopen_darwin_extsn = (FILE *(*)(const char *, const char *))dlsym(RTLD_NEXT, "fopen$DARWIN_EXTSN") ?: _orig_fopen;
        _orig_CFReadStreamCreateWithFile = (CFReadStreamRef (*)(CFAllocatorRef, CFURLRef))dlsym(RTLD_NEXT, "CFReadStreamCreateWithFile");
        _orig_WABuildHTTPUserAgentString = (NSString *(*)(void))dlsym(RTLD_DEFAULT, "WABuildHTTPUserAgentString");

#ifdef FR33D0M_JAILED
        WAHookFnPtr dynMSHook = (WAHookFnPtr)dlsym(RTLD_DEFAULT, "MSHookFunction");
        if (dynMSHook) {
            struct fr33d0m_rebinding cRebindings[] = {
                {"sysctlbyname", (void *)&_new_sysctlbyname, (void **)&_orig_sysctlbyname},
                {"sysctl", (void *)&_new_sysctl, (void **)&_orig_sysctl},
                {"fopen", (void *)&_new_fopen, (void **)&_orig_fopen},
                {"fopen$DARWIN_EXTSN", (void *)&_new_fopen_darwin_extsn, (void **)&_orig_fopen_darwin_extsn},
                {"CFReadStreamCreateWithFile", (void *)&_new_CFReadStreamCreateWithFile, (void **)&_orig_CFReadStreamCreateWithFile},
                {"WABuildHTTPUserAgentString", (void *)&_new_WABuildHTTPUserAgentString, (void **)&_orig_WABuildHTTPUserAgentString},
                {"WADeprecatedPlatformCutOffDate", (void *)&_new_FarFutureDate, NULL},
                {"WAIsAfterDeprecatedPlatformCutoffDate", (void *)&_new_ReturnNO, NULL},
                {"WAIsPlatformDeprecated", (void *)&_new_ReturnNO, NULL},
                {"WAShouldShowPlatformDeprecationNags", (void *)&_new_ReturnNO, NULL},
                {"WAAppExpirationDate", (void *)&_new_FarFutureDate, NULL},
                {"WAPresentDeviceNotSupportedAlertViewIfNeeded", (void *)&_new_PresentDeviceNotSupported, NULL},
                {"WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion", (void *)&_new_PresentJailbrokenNotSupported, NULL}
            };
            fr33d0m_rebind_symbols(cRebindings, sizeof(cRebindings) / sizeof(cRebindings[0]));
            safelyHookSymbolOnce("WASystemVersion", (void *)&_new_WASystemVersion, (void **)&_orig_WASystemVersion, dynMSHook);
            safelyHookSymbolOnce("WASystemVersionFromOSVersion", (void *)&_new_WASystemVersionFromOSVersion, (void **)&_orig_WASystemVersionFromOSVersion, dynMSHook);
            safelyHookSymbolOnce("WADeprecatedPlatformCutOffDate", (void *)&_new_FarFutureDate, (void **)&_orig_WADeprecatedPlatformCutOffDate, dynMSHook);
            safelyHookSymbolOnce("WAIsAfterDeprecatedPlatformCutoffDate", (void *)&_new_ReturnNO, (void **)&_orig_WAIsAfterDeprecatedPlatformCutoffDate, dynMSHook);
            safelyHookSymbolOnce("WAAppExpirationDate", (void *)&_new_FarFutureDate, (void **)&_orig_WAAppExpirationDate, dynMSHook);
            safelyHookSymbolOnce("WAPresentDeviceNotSupportedAlertViewIfNeeded", (void *)&_new_PresentDeviceNotSupported, (void **)&_orig_WAPresentDeviceNotSupportedAlertViewIfNeeded, dynMSHook);
            safelyHookSymbolOnce("WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion", (void *)&_new_PresentJailbrokenNotSupported, (void **)&_orig_WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion, dynMSHook);
        } else {
            struct fr33d0m_rebinding rebindings[] = {
                {"sysctlbyname", (void *)&_new_sysctlbyname, (void **)&_orig_sysctlbyname},
                {"sysctl", (void *)&_new_sysctl, (void **)&_orig_sysctl},
                {"fopen", (void *)&_new_fopen, (void **)&_orig_fopen},
                {"fopen$DARWIN_EXTSN", (void *)&_new_fopen_darwin_extsn, (void **)&_orig_fopen_darwin_extsn},
                {"CFReadStreamCreateWithFile", (void *)&_new_CFReadStreamCreateWithFile, (void **)&_orig_CFReadStreamCreateWithFile},
                {"WASystemVersion", (void *)&_new_WASystemVersion, (void **)&_orig_WASystemVersion},
                {"WASystemVersionFromOSVersion", (void *)&_new_WASystemVersionFromOSVersion, (void **)&_orig_WASystemVersionFromOSVersion},
                {"WABuildHTTPUserAgentString", (void *)&_new_WABuildHTTPUserAgentString, (void **)&_orig_WABuildHTTPUserAgentString},
                {"WADeprecatedPlatformCutOffDate", (void *)&_new_FarFutureDate, (void **)&_orig_WADeprecatedPlatformCutOffDate},
                {"WAIsAfterDeprecatedPlatformCutoffDate", (void *)&_new_ReturnNO, (void **)&_orig_WAIsAfterDeprecatedPlatformCutoffDate},
                {"WAIsPlatformDeprecated", (void *)&_new_ReturnNO, NULL},
                {"WAShouldShowPlatformDeprecationNags", (void *)&_new_ReturnNO, NULL},
                {"WAAppExpirationDate", (void *)&_new_FarFutureDate, (void **)&_orig_WAAppExpirationDate},
                {"WAPresentDeviceNotSupportedAlertViewIfNeeded", (void *)&_new_PresentDeviceNotSupported, (void **)&_orig_WAPresentDeviceNotSupportedAlertViewIfNeeded},
                {"WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion", (void *)&_new_PresentJailbrokenNotSupported, (void **)&_orig_WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion}
            };
            fr33d0m_rebind_symbols(rebindings, sizeof(rebindings) / sizeof(rebindings[0]));
        }
#else
        WAHookFnPtr rootlessHook = (WAHookFnPtr)&MSHookFunction;
        struct fr33d0m_rebinding cRebindings[] = {
            {"sysctlbyname", (void *)&_new_sysctlbyname, (void **)&_orig_sysctlbyname},
            {"sysctl", (void *)&_new_sysctl, (void **)&_orig_sysctl},
            {"fopen", (void *)&_new_fopen, (void **)&_orig_fopen},
            {"fopen$DARWIN_EXTSN", (void *)&_new_fopen_darwin_extsn, (void **)&_orig_fopen_darwin_extsn},
            {"CFReadStreamCreateWithFile", (void *)&_new_CFReadStreamCreateWithFile, (void **)&_orig_CFReadStreamCreateWithFile},
            {"WABuildHTTPUserAgentString", (void *)&_new_WABuildHTTPUserAgentString, (void **)&_orig_WABuildHTTPUserAgentString},
            {"WADeprecatedPlatformCutOffDate", (void *)&_new_FarFutureDate, NULL},
            {"WAIsAfterDeprecatedPlatformCutoffDate", (void *)&_new_ReturnNO, NULL},
            {"WAIsPlatformDeprecated", (void *)&_new_ReturnNO, NULL},
            {"WAShouldShowPlatformDeprecationNags", (void *)&_new_ReturnNO, NULL},
            {"WAAppExpirationDate", (void *)&_new_FarFutureDate, NULL},
            {"WAPresentDeviceNotSupportedAlertViewIfNeeded", (void *)&_new_PresentDeviceNotSupported, NULL},
            {"WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion", (void *)&_new_PresentJailbrokenNotSupported, NULL}
        };
        fr33d0m_rebind_symbols(cRebindings, sizeof(cRebindings) / sizeof(cRebindings[0]));

        safelyHookSymbolOnce("WASystemVersion", (void *)&_new_WASystemVersion, (void **)&_orig_WASystemVersion, rootlessHook);
        safelyHookSymbolOnce("WASystemVersionFromOSVersion", (void *)&_new_WASystemVersionFromOSVersion, (void **)&_orig_WASystemVersionFromOSVersion, rootlessHook);
        safelyHookSymbolOnce("WADeprecatedPlatformCutOffDate", (void *)&_new_FarFutureDate, (void **)&_orig_WADeprecatedPlatformCutOffDate, rootlessHook);
        safelyHookSymbolOnce("WAIsAfterDeprecatedPlatformCutoffDate", (void *)&_new_ReturnNO, (void **)&_orig_WAIsAfterDeprecatedPlatformCutoffDate, rootlessHook);
        safelyHookSymbolOnce("WAAppExpirationDate", (void *)&_new_FarFutureDate, (void **)&_orig_WAAppExpirationDate, rootlessHook);
        safelyHookSymbolOnce("WAPresentDeviceNotSupportedAlertViewIfNeeded", (void *)&_new_PresentDeviceNotSupported, (void **)&_orig_WAPresentDeviceNotSupportedAlertViewIfNeeded, rootlessHook);
        safelyHookSymbolOnce("WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion", (void *)&_new_PresentJailbrokenNotSupported, (void **)&_orig_WAPresentJailbrokenDeviceNotSupportedAlertViewIfNeededWithCompletion, rootlessHook);
#endif

        NSLog(@"[Fr33d0m] Active spoof: network=%@ (%@), runtime=%@ (%@)", gNetworkOSVersion, gNetworkOSBuild, gRealVersionStr, gDeviceMachine);

        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        NSOperationQueue *mainQueue = [NSOperationQueue mainQueue];
        gWAIChatLockWasEnabled = [Fr33d0mSettings sharedSettings].lockAllChats;
        [nc addObserverForName:@"Fr33d0mSettingsChangedNotification" object:nil queue:mainQueue usingBlock:^(NSNotification * _Nonnull note) {
            if (gActiveTabBarController) {
                fr33d0m_updateTabsForController(gActiveTabBarController);
            }
            fr33d0m_chatLockSettingsChanged();
        }];
        [nc addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:mainQueue usingBlock:^(NSNotification * _Nonnull note) {
            gWAIAppIsActive = NO;
            fr33d0m_chatLockAppDidEnterBackground();
        }];
        [nc addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:mainQueue usingBlock:^(NSNotification * _Nonnull note) {
            gWAIAppIsActive = NO;
        }];
        [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:mainQueue usingBlock:^(NSNotification * _Nonnull note) {
            gWAIAppIsActive = YES;
            fr33d0m_chatLockAppDidBecomeActive();
        }];
        dispatch_async(dispatch_get_main_queue(), ^{
            gWAIAppIsActive = ([UIApplication sharedApplication].applicationState == UIApplicationStateActive);
        });
    }
}
