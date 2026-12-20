<div align="center">

<img src="assets/png/tock-icon-256.png" alt="Tock" width="120" height="120">

# Tock

**Your two-factor codes, one click away in the menu bar.**

Tock is a macOS menu bar app that shows your two-factor codes. Click the menu bar icon to see the current code for every service, and click a code to copy it.

</div>

| Menu bar | Editing a service |
| :---: | :---: |
| <img src="assets/screenshots/menu-bar.png" alt="Tock's menu bar popover listing six services, each with a code and a countdown ring" width="340"> | <img src="assets/screenshots/editor.png" alt="Tock's service editor with digits, period, and algorithm settings and a live code preview" width="340"> |

The screenshots use made-up services and random secrets.

- Codes follow RFC 6238 (TOTP). Each service can set its digits (6, 7, or 8), period (5 to 300 seconds), and algorithm (SHA-1, SHA-256, or SHA-512). New services start at 6 digits, 30 seconds, SHA-1, which is what almost every site uses.
- Each service, secret included, is stored as one item in your login keychain. Tock writes nothing else to disk except the list order and two preferences in its app defaults.
- You add services by typing the setup key a site shows under "Can't scan the QR code?". Pasting an `otpauth://` link fills in every field. There is no QR scanning.
- Copied codes are marked concealed for clipboard managers and are cleared from the clipboard after 30 seconds unless you copy something else first.

Requires macOS 26 on Apple Silicon.

## Install

Download `Tock-vX.Y.Z-macos-arm64.dmg` from the latest GitHub release (`SHA256SUMS` in the same release lists its checksum), open it, drag Tock onto the Applications folder, then close the window and eject the disk image. Tock must run from `/Applications` for menu bar managers such as Bartender to place its icon on macOS 27.

To build from source with Command Line Tools only (no Xcode), build against the macOS 26 SDK:

```sh
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk bash scripts/build-app.sh --build-system native
rm -rf /Applications/Tock.app && cp -R build/Tock.app /Applications/
open /Applications/Tock.app
```

Tock turns on Launch at login the first time it runs. Change it in Settings.

Tock updates itself with [Sparkle](https://sparkle-project.org). It checks for a new release once a day and asks before installing one; when an update arrives while you are working elsewhere, the popover's footer shows "Update to X.Y.Z" instead of interrupting. Settings has Check Now, and switches for automatic checks and for installing updates automatically when Tock quits.

Releases are signed with a Developer ID and notarized by Apple, so macOS opens them without a warning and updates read your services silently. If you are upgrading from v0.1.0 or another ad-hoc signed build, macOS asks once per saved service whether Tock may use its keychain item; choose Always Allow. Builds from source are ad-hoc signed, so each new local build prompts the same way once.

## Use

- Click the menu bar icon, then click a code to copy it. You can also type to filter and press Return to copy the top match.
- The ring beside each code shows the seconds left before it changes. It turns orange in the last five seconds.
- Use the + button to add a service, or the gear button to reorder, edit, or delete services. The editor shows the live code once the key is valid, so you can confirm it against the site before saving.
