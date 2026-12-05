# WA Fr33d0m

**Package:** `com.fr33d0m.wafreedom`  
**Version:** `1.0.0`  
**Platform:** Dopamine rootless jailbreak · arm64/arm64e  
**Targets:** WhatsApp Messenger and WhatsApp Business

WA Fr33d0m brings legacy-iOS compatibility support to WhatsApp, with a built-in Fr33d0m welcome experience.

## Verified release

**Version 1.0.0 has been tested successfully by the project maintainer.** WhatsApp compatibility and the Fr33d0m welcome popup were both confirmed working on the test device.

[Download WA Fr33d0m 1.0.0 (.deb)](https://github.com/Fr33d0mDev/WA-Fr33d0m/releases/download/v1.0.0-rebuild/com.fr33d0m.wafreedom_1.0.0_iphoneos-arm64.deb)

## Included

- Device-aware reported iOS/build compatibility profiles.
- WhatsApp expiry and unsupported-platform warning handling.
- Suppression of iOS update warning surfaces.
- Fr33d0m welcome popup.
- Rootless Debian package for Sileo/Zebra.

## Build

Requires Theos and an iOS SDK:

```sh
make clean package FINALPACKAGE=1
```

The package is written to `packages/`.
