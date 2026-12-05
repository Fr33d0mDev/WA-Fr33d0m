# WA Fr33d0m

**Package:** `com.fr33d0m.wafreedom`  
**Version:** `1.0.0`  
**Platform:** Dopamine rootless jailbreak · arm64/arm64e  
**Targets:** WhatsApp Messenger and WhatsApp Business

WA Fr33d0m brings legacy-iOS compatibility support to WhatsApp, with the Fr33d0m welcome experience and project branding.

## Included

- Device-aware reported iOS/build compatibility profiles.
- WhatsApp expiry and unsupported-platform warning handling.
- Suppression of iOS update warning surfaces.
- Fr33d0m first-launch welcome screen with the supplied Syrian flag and Ahmad Al Sharaa artwork.
- Rootless Debian package for Sileo/Zebra.

## Build

Requires Theos and an iOS SDK:

```sh
make clean package FINALPACKAGE=1
```

The package is written to `packages/`.

## Source notice

The compatibility implementation incorporates the MIT-licensed WAImmortal project. Its original MIT copyright and permission notice is retained in `LICENSE`. Fr33d0m branding, package integration, welcome experience, and supplied artwork are project-specific.
