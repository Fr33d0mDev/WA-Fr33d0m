#import <Foundation/Foundation.h>
#import <sys/sysctl.h>
#import <substrate.h>
#import <errno.h>
#import <string.h>

// Fr33d0m device-aware compatibility profile.
// Only kern.osversion is virtualized. UIKit/Foundation version APIs and
// WhatsApp internals are deliberately left untouched.

static BOOL gFr33d0mSpoofEnabled = NO;
static NSString *gFr33d0mTargetBuild = nil;

static int (*gFr33d0mOriginalSysctlByName)(const char *, void *, size_t *, void *, size_t) = NULL;
static int (*gFr33d0mOriginalSysctl)(int *, u_int, void *, size_t *, void *, size_t) = NULL;

static int gFr33d0mBuildMIB[CTL_MAXNAME];
static size_t gFr33d0mBuildMIBLength = 0;

static BOOL Fr33d0mIsSupportedOS(NSOperatingSystemVersion version) {
    if (version.majorVersion < 15) return YES;
    if (version.majorVersion > 15) return NO;
    return version.minorVersion <= 5;
}

static BOOL Fr33d0mReadSysctlString(const char *key, char *buffer, size_t capacity) {
    if (!key || !buffer || capacity == 0) return NO;
    size_t length = capacity;
    if (sysctlbyname(key, buffer, &length, NULL, 0) != 0) return NO;
    buffer[capacity - 1] = '\0';
    return buffer[0] != '\0';
}

static BOOL Fr33d0mSelectProfile(NSString *machine, NSString **build) {
    if (!machine.length || !build) return NO;

    // Legacy devices use the latest maintenance build available to their family.
    if ([machine hasPrefix:@"iPhone8,"] ||
        [machine hasPrefix:@"iPhone9,"] ||
        [machine hasPrefix:@"iPod9,"] ||
        [machine hasPrefix:@"iPad5,"]) {
        *build = @"19H422"; // iOS 15.8.8
        return YES;
    }

    if ([machine hasPrefix:@"iPhone10,"]) {
        *build = @"20H392"; // iOS 16.7.16
        return YES;
    }

    if ([machine hasPrefix:@"iPhone11,"] ||
        [machine isEqualToString:@"iPad7,11"] ||
        [machine isEqualToString:@"iPad7,12"]) {
        *build = @"22H390"; // iOS 18.7.12
        return YES;
    }

    // iPhone 12 and newer families, including iPhone13,4.
    for (NSInteger family = 12; family <= 19; family++) {
        NSString *prefix = [NSString stringWithFormat:@"iPhone%ld,", (long)family];
        if ([machine hasPrefix:prefix]) {
            *build = @"24B156"; // device-family profile used by the compatibility map
            return YES;
        }
    }

    if ([machine hasPrefix:@"iPad8,"]) {
        *build = @"24B156";
        return YES;
    }
    for (NSInteger family = 11; family <= 16; family++) {
        NSString *prefix = [NSString stringWithFormat:@"iPad%ld,", (long)family];
        if ([machine hasPrefix:prefix]) {
            *build = @"24B156";
            return YES;
        }
    }

    return NO;
}

static int Fr33d0mCopyBuild(const char *build, void *oldp, size_t *oldlenp) {
    if (!build || !oldlenp) {
        errno = EFAULT;
        return -1;
    }

    size_t required = strlen(build) + 1;
    if (!oldp) {
        *oldlenp = required;
        return 0;
    }

    if (*oldlenp < required) {
        *oldlenp = required;
        errno = ENOMEM;
        return -1;
    }

    memcpy(oldp, build, required);
    *oldlenp = required;
    return 0;
}

static int Fr33d0mSysctlByName(const char *name, void *oldp, size_t *oldlenp,
                               void *newp, size_t newlen) {
    if (gFr33d0mSpoofEnabled && name &&
        strcmp(name, "kern.osversion") == 0 && !newp && newlen == 0) {
        return Fr33d0mCopyBuild(gFr33d0mTargetBuild.UTF8String, oldp, oldlenp);
    }

    if (gFr33d0mOriginalSysctlByName)
        return gFr33d0mOriginalSysctlByName(name, oldp, oldlenp, newp, newlen);

    errno = ENOSYS;
    return -1;
}

static int Fr33d0mSysctl(int *name, u_int namelen, void *oldp, size_t *oldlenp,
                         void *newp, size_t newlen) {
    if (gFr33d0mSpoofEnabled && name && !newp && newlen == 0 &&
        gFr33d0mBuildMIBLength == namelen &&
        memcmp(name, gFr33d0mBuildMIB, namelen * sizeof(int)) == 0) {
        return Fr33d0mCopyBuild(gFr33d0mTargetBuild.UTF8String, oldp, oldlenp);
    }

    if (gFr33d0mOriginalSysctl)
        return gFr33d0mOriginalSysctl(name, namelen, oldp, oldlenp, newp, newlen);

    errno = ENOSYS;
    return -1;
}

__attribute__((constructor))
static void Fr33d0mInstallCompatibility(void) {
    @autoreleasepool {
        NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
        if (![bundleID isEqualToString:@"net.whatsapp.WhatsApp"] &&
            ![bundleID isEqualToString:@"net.whatsapp.WhatsAppSMB"]) {
            return;
        }

        NSOperatingSystemVersion realVersion = NSProcessInfo.processInfo.operatingSystemVersion;
        if (!Fr33d0mIsSupportedOS(realVersion)) return;

        char machineBuffer[128] = {0};
        if (!Fr33d0mReadSysctlString("hw.machine", machineBuffer, sizeof(machineBuffer)))
            return;

        NSString *machine = [NSString stringWithUTF8String:machineBuffer];
        NSString *targetBuild = nil;
        if (!Fr33d0mSelectProfile(machine, &targetBuild)) return;

        size_t mibLength = CTL_MAXNAME;
        if (sysctlnametomib("kern.osversion", gFr33d0mBuildMIB, &mibLength) != 0)
            return;

        gFr33d0mBuildMIBLength = mibLength;
        gFr33d0mTargetBuild = [targetBuild copy];

        // Install only the two public sysctl entry points used to read the
        // kernel build string. No class/method hooks and no OS-version spoofing.
        MSHookFunction((void *)sysctlbyname, (void *)Fr33d0mSysctlByName,
                       (void **)&gFr33d0mOriginalSysctlByName);
        MSHookFunction((void *)sysctl, (void *)Fr33d0mSysctl,
                       (void **)&gFr33d0mOriginalSysctl);

        if (gFr33d0mOriginalSysctlByName || gFr33d0mOriginalSysctl)
            gFr33d0mSpoofEnabled = YES;
    }
}
