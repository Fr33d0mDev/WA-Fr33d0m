# WA Fr33d0m

**Package:** `com.fr33d0m.wafreedom`  
**Version:** `1.0.0`  
**Platform:** Dopamine rootless jailbreak, arm64/arm64e  
**License:** MIT

WA Fr33d0m is a jailbreak tweak project created to bring WhatsApp compatibility back to devices running iOS 15.5 and below.

## Version 1.0.0

The first Fr33d0m release introduces the project's identity and welcome experience:

- A custom Fr33d0m first-launch welcome screen.
- The approved Syrian flag and supplied Ahmad Al Sharaa artwork.
- The Fr33d0m celebration message and **Celebrate Fr33d0m** button.

## What's next

Legacy iOS compatibility is the project's main goal. Compatibility support will be introduced in a future release once the implementation is ready.

## Build

Install Theos and the required iOS SDK/toolchain, then run:

```sh
make clean package FINALPACKAGE=1
```

The resulting Debian package is normally written under `packages/`.

## Project scope

This repository builds the rootless jailbreak `.deb`. A separate IPA edition for sideloading users is planned as a future project.
