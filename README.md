# RuApps for macOS

A macOS companion app for managing iPhone app packages from trusted sources.

## Features
- Lists paired iPhone devices exposed by Apple's devicectl.
- Lets you choose a connected device.
- Imports a local IPA and asks Apple's devicectl to install it.
- Loads this repository's JSON catalog and opens official app sources.

## Important iOS limitation
RuApps does not bypass Apple's code-signing, provisioning, device trust, entitlements, or developer-account requirements. An IPA must be legitimately signed and compatible with the target iPhone. USB does not remove these requirements. Some apps may refuse to run after installation if their publisher requires additional checks.

RuApps cannot promise that arbitrary, removed App Store, or banking apps will install or work. It does not redistribute proprietary banking IPA files or modified apps. Use publisher-provided distribution methods.

## Requirements
- macOS 13 or later.
- Xcode and its command-line tools.
- iPhone unlocked, connected by USB, and paired/trusted with the Mac.
- Compatible, correctly signed IPA for package installation.

Apple documentation: https://developer.apple.com/documentation/xcode/interacting-with-devices-using-the-command-line

## Build
Run in Terminal:
    git clone https://github.com/Mister100M/RuApps.git
    cd RuApps
    chmod +x Scripts/build-mac-app.sh
    ./Scripts/build-mac-app.sh

Creates ~/Desktop/RuApps.app.

## Install an app
1. Unlock the iPhone and connect it with a data-capable USB cable.
2. Trust the Mac on the iPhone if prompted.
3. Open RuApps and press Refresh devices.
4. Select the intended iPhone.
5. Choose Select IPA and select a legitimately signed, compatible IPA.
6. Confirm Install and keep the iPhone unlocked.

If the device is not listed, run xcrun devicectl list devices in Terminal and follow Apple's pairing instructions.

## Security
Only use packages from their actual publisher or a source you trust and are authorized to use. RuApps does not host proprietary app binaries. Never enter Apple Account passwords into third-party catalog pages.
