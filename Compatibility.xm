#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <sys/sysctl.h>
#import <substrate.h>
#import <errno.h>
#import <string.h>

// Fr33d0m compatibility layer.
// The implementation is original and uses public system APIs plus runtime hooks.

static NSString * const kFr33d0mTargetVersion = @"16.7.16";
static NSString * const kFr33d0mTargetBuild = @"20H392";
static BOOL gFr33d0mSpoofEnabled = NO;

static int (*gOriginalSysctlByName)(const char *, void *, size_t *, void *, size_t) = NULL;
static int (*gOriginalSysctl)(int *, u_int, void *, size_t *, void *, size_t) = NULL;
static int gFr33d0mBuildMIB[CTL_MAXNAME];
static size_t gFr33d0mBuildMIBLength = 0;
static int gFr33d0mProductVersionMIB[CTL_MAXNAME];
static size_t gFr33d0mProductVersionMIBLength = 0;

static NSString *gFr33d0mRealVersion = nil;
static NSString *gFr33d0mRealBuild = nil;

static BOOL Fr33d0mVersionIsAtMost155(NSOperatingSystemVersion v) {
    if (v.majorVersion < 15) return YES;
    if (v.majorVersion > 15) return NO;
    return v.minorVersion <= 5;
}

static int Fr33d0mCopySysctlString(const char *value, void *oldp, size_t *oldlenp) {
    if (!oldlenp) {
        errno = EFAULT;
        return -1;
    }

    size_t required = strlen(value) + 1;
    if (!oldp) {
        *oldlenp = required;
        return 0;
    }

    size_t available = *oldlenp;
    size_t copied = available < required ? available : required;
    memcpy(oldp, value, copied);
    *oldlenp = copied;

    if (copied < required) {
        errno = ENOMEM;
        return -1;
    }
    return 0;
}

static int Fr33d0mSysctlByName(const char *name, void *oldp, size_t *oldlenp,
                               void *newp, size_t newlen) {
    if (gFr33d0mSpoofEnabled && name && !newp && newlen == 0) {
        if (strcmp(name, "kern.osversion") == 0)
            return Fr33d0mCopySysctlString(kFr33d0mTargetBuild.UTF8String, oldp, oldlenp);
        if (strcmp(name, "kern.osproductversion") == 0)
            return Fr33d0mCopySysctlString(kFr33d0mTargetVersion.UTF8String, oldp, oldlenp);
    }

    return gOriginalSysctlByName
        ? gOriginalSysctlByName(name, oldp, oldlenp, newp, newlen)
        : sysctlbyname(name, oldp, oldlenp, newp, newlen);
}

static int Fr33d0mSysctl(int *name, u_int namelen, void *oldp, size_t *oldlenp,
                         void *newp, size_t newlen) {
    if (gFr33d0mSpoofEnabled && name && !newp && newlen == 0) {
        if (gFr33d0mBuildMIBLength &&
            namelen == gFr33d0mBuildMIBLength &&
            memcmp(name, gFr33d0mBuildMIB, namelen * sizeof(int)) == 0) {
            return Fr33d0mCopySysctlString(kFr33d0mTargetBuild.UTF8String, oldp, oldlenp);
        }

        if (gFr33d0mProductVersionMIBLength &&
            namelen == gFr33d0mProductVersionMIBLength &&
            memcmp(name, gFr33d0mProductVersionMIB, namelen * sizeof(int)) == 0) {
            return Fr33d0mCopySysctlString(kFr33d0mTargetVersion.UTF8String, oldp, oldlenp);
        }
    }

    return gOriginalSysctl
        ? gOriginalSysctl(name, namelen, oldp, oldlenp, newp, newlen)
        : sysctl(name, namelen, oldp, oldlenp, newp, newlen);
}

static NSString *(*gOriginalDeviceSystemVersion)(id, SEL);
static NSOperatingSystemVersion (*gOriginalProcessInfoVersion)(id, SEL);
static NSString *(*gOriginalProcessInfoVersionString)(id, SEL);

static NSString *Fr33d0mDeviceSystemVersion(id self, SEL cmd) {
    if (gFr33d0mSpoofEnabled) return kFr33d0mTargetVersion;
    return gOriginalDeviceSystemVersion ? gOriginalDeviceSystemVersion(self, cmd) : @"";
}

static NSOperatingSystemVersion Fr33d0mProcessInfoVersion(id self, SEL cmd) {
    if (gFr33d0mSpoofEnabled) {
        return (NSOperatingSystemVersion){16, 7, 16};
    }
    return gOriginalProcessInfoVersion
        ? gOriginalProcessInfoVersion(self, cmd)
        : (NSOperatingSystemVersion){0, 0, 0};
}

static NSString *Fr33d0mProcessInfoVersionString(id self, SEL cmd) {
    if (gFr33d0mSpoofEnabled)
        return [NSString stringWithFormat:@"Version %@ (Build %@)",
                kFr33d0mTargetVersion, kFr33d0mTargetBuild];
    return gOriginalProcessInfoVersionString
        ? gOriginalProcessInfoVersionString(self, cmd)
        : @"";
}

static void Fr33d0mHookMethod(Class cls, SEL selector, IMP replacement, IMP *original) {
    if (!cls) return;
    Method method = class_getInstanceMethod(cls, selector);
    if (!method) return;
    MSHookMessageEx(cls, selector, replacement, original);
}

// WhatsApp-specific checks are optional: hooks are installed only when a matching
// class and selector exist in the running WhatsApp build.
static BOOL (*gOriginalOSVersionFilter)(id, SEL, NSString *, NSString *);
static BOOL Fr33d0mOSVersionFilter(id self, SEL cmd, NSString *minimum, NSString *current) {
    if (gFr33d0mSpoofEnabled)
        return gOriginalOSVersionFilter
            ? gOriginalOSVersionFilter(self, cmd, minimum, kFr33d0mTargetVersion)
            : NO;
    return gOriginalOSVersionFilter
        ? gOriginalOSVersionFilter(self, cmd, minimum, current)
        : NO;
}

static BOOL (*gOriginalBuildExpired)(id, SEL);
static BOOL Fr33d0mBuildNotExpired(id self, SEL cmd) {
    if (gFr33d0mSpoofEnabled) return NO;
    return gOriginalBuildExpired ? gOriginalBuildExpired(self, cmd) : NO;
}

static void (*gOriginalExpireBuild)(id, SEL);
static void Fr33d0mIgnoreExpireBuild(id self, SEL cmd) {
    if (!gFr33d0mSpoofEnabled && gOriginalExpireBuild)
        gOriginalExpireBuild(self, cmd);
}

static void (*gOriginalSetBuildExpiredByServer)(id, SEL);
static void Fr33d0mIgnoreServerBuildExpiry(id self, SEL cmd) {
    if (!gFr33d0mSpoofEnabled && gOriginalSetBuildExpiredByServer)
        gOriginalSetBuildExpiredByServer(self, cmd);
}

static BOOL (*gOriginalDeprecationEligible)(id, SEL);
static BOOL Fr33d0mDeprecationNotEligible(id self, SEL cmd) {
    if (gFr33d0mSpoofEnabled) return NO;
    return gOriginalDeprecationEligible
        ? gOriginalDeprecationEligible(self, cmd)
        : NO;
}

static NSString *(*gOriginalEventOSBuild)(id, SEL);
static NSString *Fr33d0mEventOSBuild(id self, SEL cmd) {
    if (gFr33d0mSpoofEnabled) return kFr33d0mTargetBuild;
    return gOriginalEventOSBuild ? gOriginalEventOSBuild(self, cmd) : nil;
}

static void (*gOriginalSetEventOSBuild)(id, SEL, NSString *);
static void Fr33d0mSetEventOSBuild(id self, SEL cmd, NSString *build) {
    if (gOriginalSetEventOSBuild)
        gOriginalSetEventOSBuild(self, cmd,
            gFr33d0mSpoofEnabled ? kFr33d0mTargetBuild : build);
}

__attribute__((constructor))
static void Fr33d0mInstallCompatibility(void) {
    @autoreleasepool {
        NSBundle *bundle = [NSBundle mainBundle];
        NSString *bundleID = bundle.bundleIdentifier;
        if (![bundleID isEqualToString:@"net.whatsapp.WhatsApp"] &&
            ![bundleID isEqualToString:@"net.whatsapp.WhatsAppSMB"]) {
            return;
        }

        NSProcessInfo *processInfo = [NSProcessInfo processInfo];
        NSOperatingSystemVersion realVersion = processInfo.operatingSystemVersion;
        gFr33d0mRealVersion = [NSString stringWithFormat:@"%ld.%ld.%ld",
            (long)realVersion.majorVersion, (long)realVersion.minorVersion,
            (long)realVersion.patchVersion];

        char buildBuffer[64] = {0};
        size_t buildLength = sizeof(buildBuffer);
        if (sysctlbyname("kern.osversion", buildBuffer, &buildLength, NULL, 0) == 0)
            gFr33d0mRealBuild = [NSString stringWithUTF8String:buildBuffer];

        // Initial compatibility profile: iOS 15.5 and earlier report the final
        // iOS 16 maintenance release supported by this device family.
        if (!Fr33d0mVersionIsAtMost155(realVersion)) return;

        gFr33d0mSpoofEnabled = YES;

        size_t mibLength = CTL_MAXNAME;
        if (sysctlnametomib("kern.osversion", gFr33d0mBuildMIB, &mibLength) == 0)
            gFr33d0mBuildMIBLength = mibLength;

        mibLength = CTL_MAXNAME;
        if (sysctlnametomib("kern.osproductversion", gFr33d0mProductVersionMIB, &mibLength) == 0)
            gFr33d0mProductVersionMIBLength = mibLength;

        MSHookFunction((void *)sysctlbyname, (void *)Fr33d0mSysctlByName,
                       (void **)&gOriginalSysctlByName);
        MSHookFunction((void *)sysctl, (void *)Fr33d0mSysctl,
                       (void **)&gOriginalSysctl);

        Fr33d0mHookMethod([UIDevice class], @selector(systemVersion),
                          (IMP)Fr33d0mDeviceSystemVersion,
                          (IMP *)&gOriginalDeviceSystemVersion);
        Fr33d0mHookMethod([NSProcessInfo class], @selector(operatingSystemVersion),
                          (IMP)Fr33d0mProcessInfoVersion,
                          (IMP *)&gOriginalProcessInfoVersion);
        Fr33d0mHookMethod([NSProcessInfo class], @selector(operatingSystemVersionString),
                          (IMP)Fr33d0mProcessInfoVersionString,
                          (IMP *)&gOriginalProcessInfoVersionString);

        Class filterClass = objc_getClass("QPWhatsAppOSVersionFilter");
        Fr33d0mHookMethod(filterClass,
            @selector(version:isSmallerThanOrEqualTo:),
            (IMP)Fr33d0mOSVersionFilter, (IMP *)&gOriginalOSVersionFilter);

        Class rootClass = objc_getClass("WARootViewController");
        Fr33d0mHookMethod(rootClass, @selector(isBuildExpired),
            (IMP)Fr33d0mBuildNotExpired, (IMP *)&gOriginalBuildExpired);
        Fr33d0mHookMethod(rootClass, @selector(expireBuild),
            (IMP)Fr33d0mIgnoreExpireBuild, (IMP *)&gOriginalExpireBuild);

        Class appDelegateClass = objc_getClass("WhatsAppAppDelegate");
        Fr33d0mHookMethod(appDelegateClass, @selector(isBuildExpired),
            (IMP)Fr33d0mBuildNotExpired, (IMP *)&gOriginalBuildExpired);

        Class initializationClass = objc_getClass("WARootViewControllerInitializationManager");
        Fr33d0mHookMethod(initializationClass, @selector(isBuildExpired),
            (IMP)Fr33d0mBuildNotExpired, (IMP *)&gOriginalBuildExpired);
        Fr33d0mHookMethod(initializationClass, @selector(setBuildExpiredByServer),
            (IMP)Fr33d0mIgnoreServerBuildExpiry, (IMP *)&gOriginalSetBuildExpiredByServer);

        Class deprecationClass = objc_getClass("WADeprecationBanner");
        Fr33d0mHookMethod(deprecationClass, @selector(isEligible),
            (IMP)Fr33d0mDeprecationNotEligible, (IMP *)&gOriginalDeprecationEligible);

        Class eventClass = objc_getClass("WamEventDaily");
        Fr33d0mHookMethod(eventClass, @selector(os_build_number),
            (IMP)Fr33d0mEventOSBuild, (IMP *)&gOriginalEventOSBuild);
        Fr33d0mHookMethod(eventClass, @selector(setOs_build_number:),
            (IMP)Fr33d0mSetEventOSBuild, (IMP *)&gOriginalSetEventOSBuild);
    }
}
