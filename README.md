# WA Fr33d0m

**Package:** `com.fr33d0m.wafreedom`  
**Version:** `1.0.0`  
**Target:** Dopamine rootless jailbreak, arm64/arm64e  
**License:** MIT

## What this version adds

- The Fr33d0m first-launch welcome screen.
- Fr33d0m branding and the supplied artwork.

## Compatibility status

Version 1.0.0 does **not** include the WhatsApp compatibility implementation. It does not spoof iOS version or build information and does not hook `UIDevice`, `NSProcessInfo`, `sysctlbyname`, `sysctl`, or WhatsApp's internal checks.

The current package is the welcome-screen release only. WhatsApp compatibility work is separate and must not be described as included until it has been implemented, built, and verified.

## Build

Install Theos and the required iOS SDK/toolchain, then run:

```sh
make clean package FINALPACKAGE=1
```

The resulting Debian package is normally written under `packages/`.

## Assets and welcome screen

The welcome screen is designed to appear on first launch. It uses the approved Fr33d0m title, Syrian flag graphic, supplied Ahmad Al Sharaa composite image, message, and **Celebrate Fr33d0m** button.

## Project scope

This repository builds the rootless jailbreak `.deb`. The separate IPA/sideloading edition remains a future, separate project.
