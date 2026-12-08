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

## Sileo repository

Add the official repository directly in Sileo:

`https://fr33d0mdev.github.io/WA-Fr33d0m/`

Or visit the [official repository homepage](https://fr33d0mdev.github.io/WA-Fr33d0m/) and tap **Add to Sileo**.

The repository publishes signed APT metadata. The public archive signing key is available at [wa-fr33d0m-archive-key.asc](https://fr33d0mdev.github.io/WA-Fr33d0m/wa-fr33d0m-archive-key.asc). If your package manager reports that the signing key is not trusted, do not bypass signature verification; consult the repository homepage or contact the maintainer for the verified key-installation procedure.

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
