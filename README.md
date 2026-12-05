# WA Fr33d0m

**Package:** `com.fr33d0m.wafreedom`  
**Version:** `1.0.0`  
**Target:** Dopamine rootless jailbreak, arm64/arm64e, iOS 15.5 and below  
**License:** MIT

## What this version adds

- An original Fr33d0m compatibility layer, written independently for this project.
- A compatibility profile that reports iOS 16.7.16 (build 20H392) to WhatsApp processes running on iOS 15.5 and below.
- Runtime coverage for `UIDevice`, `NSProcessInfo`, `sysctlbyname`, and `sysctl` OS-version/build queries.
- Optional hooks for WhatsApp's OS-version filter, deprecation banner eligibility, and build-expiration checks when those classes/selectors exist.
- The existing first-launch Fr33d0m welcome screen and supplied artwork.

This code does not contain copied WAImmortal source.

## Important testing status

**This is an experimental compatibility build, not a confirmed fix.** The compatibility layer has been added to the source, but it must first compile successfully and then be tested on a device. A successful build alone does not prove that WhatsApp's restriction has been removed.

The first target device is an **iPhone 12 Pro Max running iOS 15.3.1**. The first test should establish whether WhatsApp gets past the Meta restriction screen, then check login, chats, sending and receiving messages, and normal app navigation.

The current profile is specifically intended for iOS 15.5 and below. It changes the OS version/build identity visible to the WhatsApp process; it does not upgrade iOS or change the device's actual firmware.

## Build

Install Theos and its iOS SDK/toolchain, then run:

```sh
make clean package FINALPACKAGE=1
```

The resulting Debian package is normally written under `packages/`.

## Assets and welcome screen

The welcome screen appears once on first launch. It retains the approved Fr33d0m title, Syrian flag graphic, supplied Ahmad Al Sharaa composite image, message, and Celebrate Fr33d0m button.

The artwork is installed under `/Library/Application Support/Fr33d0m/` and loaded from the rootless path `/var/jb/Library/Application Support/Fr33d0m/`.

## Project scope

This repository builds the rootless jailbreak `.deb`. The separate IPA/sideloading edition remains a future, separate project.
