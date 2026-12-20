# Tock

A native SwiftUI menu bar app (AppKit `NSStatusItem` plus `NSPopover`) that generates TOTP codes. Read `README.md` for the product.

## Layout

- `Sources/TockCore`: `Service` (RFC 6238 code generation and `otpauth://` parsing), `Base32`, and `Vault` (keychain storage). No UI.
- `Sources/TockApp`: `Store` (app state, ordering, clipboard, launch at login), `CodeList` (popover), `Settings` (service list and editor), `Theme` (palette and shared controls), `main.swift` (status item, popover, and Settings window).
- `Tests/TockTests`: RFC 6238 Appendix B vectors, Base32, `otpauth://` parsing, and a `Vault` round trip against the real login keychain under a throwaway keychain service name.

## Contracts

Changing these loses or strands a user's saved services:

- Keychain items: generic passwords with service `tech.maxanderson.tock`, account set to the Service UUID, and the JSON-encoded `Service` as data.
- Bundle identifier `tech.maxanderson.tock` and the UserDefaults keys `order`, `clearsClipboard`, and `loginSetupCompleted`.

## Keychain

`Vault` uses the file-based login keychain. The data protection keychain returns `errSecMissingEntitlement` (-34018) for ad-hoc signed apps because it needs a provisioning profile. Each item's access list trusts the signature of the build that allowed it. Release builds are signed with the same Developer ID, so a new release reads the items silently. Every local ad-hoc build has a new signature, so its first keychain read prompts once.

## Build and test

This Mac has Command Line Tools (Swift 6.4), not Xcode. Use the macOS 26 SDK and the native build system; the default MacOSX27 SDK and Swift Build fail on SwiftUI and Swift Testing macros.

```sh
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk bash scripts/test-swift.sh --build-system native
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk bash scripts/build-app.sh --build-system native
```

`scripts/test-swift.sh` adds the Command Line Tools Testing framework paths. `scripts/build-app.sh` builds `build/Tock.app` with the hardened runtime and signs it with `CODESIGN_IDENTITY`, or ad-hoc when that is unset. `APP_VERSION` sets `CFBundleShortVersionString` (default `0.0.0`), and `CFBundleVersion` is the UTC build time as `YYYYMMDDHHMMSS`. Install by copying the app to `/Applications`. Bartender on macOS 27 cannot place menu bar items for apps running from `~/Applications` or other folders. `scripts/make-icons.sh` regenerates `assets/Tock.icns` from `assets/tock-icon.svg`.

CI runs on macOS 26 with Xcode (`DEVELOPER_DIR` in `.github/workflows/ci.yaml`), so a local pass with Command Line Tools is not a CI-equivalent check.

## Release

Push an annotated tag `vX.Y.Z`. `.github/workflows/release.yaml` rejects lightweight and non-SemVer tags and fails early if a signing secret or variable is missing. It imports the Developer ID certificate into a temporary keychain, runs `scripts/build-app.sh` with `CODESIGN_IDENTITY` set and `APP_VERSION` set to the tag's `X.Y.Z` without any prerelease or build suffix, notarizes and staples the app, checks that Gatekeeper accepts it as notarized, and publishes `Tock-<tag>-macos-arm64.zip` (the full tag, prerelease suffix included) and its `SHA256SUMS` to a GitHub release with generated notes. A tag with a prerelease suffix publishes a prerelease that is not marked latest.

### Release signing

The release workflow needs these repository settings:

| Kind | Name | Contents |
|---|---|---|
| secret | `DEVELOPER_ID_P12` | Base64 of the `.p12` holding the Developer ID Application identity |
| secret | `DEVELOPER_ID_P12_PASSWORD` | The `.p12` export password |
| secret | `APP_STORE_CONNECT_API_KEY` | The raw text of the App Store Connect API `.p8` key |
| variable | `APP_STORE_CONNECT_API_KEY_ID` | The key's Key ID |
| variable | `APP_STORE_CONNECT_API_ISSUER_ID` | The Issuer ID |

Only the release workflow reads them; CI builds stay ad-hoc signed.
