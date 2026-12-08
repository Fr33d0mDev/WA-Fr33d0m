# WA Fr33d0m

<p align="center">
  <img src="assets/WA-Fr33d0m-README-Banner.png" alt="WA Fr33d0m" width="100%">
</p>

<p align="center">
  <strong>Freedom for WhatsApp on legacy iOS devices.</strong><br>
  Rootless jailbreak tweak for WhatsApp Messenger and WhatsApp Business.
</p>

## Overview

WA Fr33d0m is a rootless jailbreak tweak designed to address compatibility and expiry-related restrictions affecting WhatsApp on supported legacy iOS versions. It is built for Dopamine and is intended to coexist with other WhatsApp tweaks.

## Compatibility

- **Jailbreak:** Dopamine (rootless)
- **Architecture:** arm64 / arm64e
- **Targets:** WhatsApp Messenger and WhatsApp Business
- **Package ID:** `com.fr33d0m.wafreedom`
- **Current release:** [1.0.0](https://github.com/Fr33d0mDev/WA-Fr33d0m/releases/tag/v1.0.0)

Compatibility can depend on the installed WhatsApp version and device environment. Back up your device and review release notes before installing or updating.

## Installation

1. Open the [official repository homepage](https://fr33d0mdev.github.io/WA-Fr33d0m/) on your jailbroken iPhone.
2. Tap **Add to Sileo**.
3. Refresh Sources in Sileo.
4. Find **WA Fr33d0m** and install the package.

Repository URL:

`https://fr33d0mdev.github.io/WA-Fr33d0m/`

The repository uses signed APT metadata. Do not disable package-signature verification or bypass trust warnings. If Sileo reports a repository or signing-key error, stop and contact the maintainer with the exact error.

## Features

- Device-aware reported iOS/build compatibility profiles.
- Handling of WhatsApp expiry and unsupported-platform warning surfaces.
- Suppression of selected iOS update warning surfaces.
- Rootless Debian package for Sileo-compatible package managers.

## Support and contributions

- Report bugs through [GitHub Issues](https://github.com/Fr33d0mDev/WA-Fr33d0m/issues).
- Use [GitHub Discussions](https://github.com/Fr33d0mDev/WA-Fr33d0m/discussions) for questions and community discussion, if enabled.
- Include your device model, iOS version, jailbreak version, WhatsApp version, and steps to reproduce when reporting a problem. Never post personal data, private keys, or device-specific secrets.

## Building from source

Builds require [Theos](https://theos.dev/) and a suitable iOS SDK.

```sh
make clean package FINALPACKAGE=1
```

The generated Debian package is placed in `packages/`.

## License

See [LICENSE](LICENSE) for the applicable license terms.
