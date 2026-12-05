# Fr33d0m WA Freedom

**Package:** `com.fr33d0m.wafreedom`  
**Version:** `1.0.0`
**Target:** Dopamine rootless jailbreak, arm64/arm64e, iOS 15+

## Version and compatibility target

- **Project version:** `1.0.0`
- **WhatsApp compatibility target:** `All` (intended target; not yet implemented or verified)
- **Distribution focus:** jailbreak tweak package (`.deb`) for Dopamine/rootless.
- **Separate future project:** an IPA-based edition for sideloading users will be developed later; it is not part of this repository/package.\n\n## What this rebuild contains

- Theos rootless tweak project and Debian package metadata.
- WhatsApp and WhatsApp Business bundle filters.
- A first-launch welcome screen with a prominent, standalone Syrian flag graphic (green, white with three red five-point stars, and black), the Fr33d0m title, the exact user-supplied composite image, the requested message, and a dismiss button.
- A GitHub Actions workflow that can build a `.deb` when the source is pushed to a GitHub repository with Theos available.

## Important status — read before installing

This is a **source rebuild**, not a completed WhatsApp compatibility tweak. The requested WhatsApp compatibility target is **All versions**, but that target has not been implemented or verified. It currently implements the welcome screen only. It does **not** change WhatsApp's reported iOS version, app version, device identity, server-side eligibility, expiry checks, or Meta restrictions. Do not expect it to restore WhatsApp functionality after a server-side cutoff.

The project has **not been compiled or device-tested** in this environment. A successful GitHub Actions build and on-device testing are still required before treating it as release-ready.

## Build

Install Theos and its iOS SDK/toolchain, then run:

```sh
make package FINALPACKAGE=1
```

The resulting `.deb` is normally written under `packages/`.

## Included images

- `SyrianFlag.png`: standalone 2:1 flag graphic with green, white, and black horizontal bands and three red five-point stars.
- `AhmadAlSharaa.jpg`: the exact composite image supplied by the project owner.

Both assets are installed under `/Library/Application Support/Fr33d0m/` and loaded from the rootless path `/var/jb/Library/Application Support/Fr33d0m/`.

## First-launch behavior

The welcome screen is marked as shown when presented, so it will not appear on every subsequent launch. Removing and reinstalling the package does not necessarily reset the preference unless the app's preferences are also cleared.

## Image

The image in this source package is the exact composite image uploaded by the project owner. The project does not assert ownership or a redistribution licence for the depicted photograph. Confirm that you have permission to redistribute it before publishing the package publicly.

## Repository

A GitHub source repository may be used for development; no Sileo repository is included. The separate IPA/sideloading project is planned for later and is not included here.
