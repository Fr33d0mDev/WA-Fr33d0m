# WhatsApp compatibility

## Initial profile — version 1.0.1

The first experimental profile targets WhatsApp running on **iOS 15.5 and below**.

When the real OS version is within that range, the tweak presents the following compatibility identity to the WhatsApp process:

- OS version: `16.7.16`
- OS build: `20H392`

The implementation uses independent runtime hooks for OS-version/build queries and optional WhatsApp-specific checks. It does not modify the device's installed firmware.

## Test target

The first validation device is an iPhone 12 Pro Max running iOS 15.3.1.

A successful compilation is not proof of compatibility. Device testing must confirm that WhatsApp passes its restriction screen and that core messaging functions continue to work. Until that testing is complete, this profile is experimental and unsupported outside the stated target range.

## Scope

This repository is the rootless jailbreak tweak package. The future IPA/sideloading edition is separate and is not included here.
