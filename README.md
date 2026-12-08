# WA Fr33d0m

![WA Fr33d0m](assets/WA-Fr33d0m-README-Banner.png)

**Package:** `com.fr33d0m.wafreedom`  
**Version:** `1.0.0`  
**Platform:** Dopamine rootless jailbreak · arm64/arm64e  
**Targets:** WhatsApp Messenger and WhatsApp Business

Released in celebration of the second anniversary of Syria’s liberation on 8 December 2024, **Fr33d0m** brings the spirit of freedom to WhatsApp and WhatsApp Business by overcoming Meta’s restrictions affecting devices running iOS 15.5 and earlier, effective 30 November.

Designed to coexist with other WhatsApp tweaks, such as Watusi, Fr33d0m aims to let users keep their jailbreak, retain their favourite tweaks, and continue using WhatsApp without sacrificing one for the other.

## Included

- Device-aware reported iOS/build compatibility profiles.
- WhatsApp expiry and unsupported-platform warning handling.
- Suppression of iOS update warning surfaces.
- Rootless Debian package for Sileo/Zebra.

## Sileo repository setup

The official repository is:

`https://fr33d0mdev.github.io/WA-Fr33d0m/`

On a compatible rootless Dopamine device, install the [WA Fr33d0m Archive Keyring](https://fr33d0mdev.github.io/WA-Fr33d0m/bootstrap/com.fr33d0m.wafreedom-keyring_1.0.0_iphoneos-arm64.deb) package once using a local Debian-package installer. Then add or refresh the repository in Sileo.

The archive signing-key fingerprint is:

`3998 B0D3 6E63 A66B F30D EE50 B9C5 6E94 E395 6820`

Verify that fingerprint before trusting the keyring package. The keyring package installs the public key at `/var/jb/etc/apt/trusted.gpg.d/wa-fr33d0m-archive.gpg`; it does not contain the private signing key.

## Testing

WA Fr33d0m has been tested on an iPhone 12 Pro Max running iOS 15.3.1.

## Support

For bug reports and support, users can contact the developer through GitHub Issues or GitHub Discussions.

## Build

Requires Theos and an iOS SDK:

```sh
make clean package FINALPACKAGE=1
```

The package is written to `packages/`.
