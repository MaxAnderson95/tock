# Tock

A native SwiftUI menu bar app (AppKit `NSStatusItem` plus `NSPopover`) that generates TOTP codes. Read `README.md` for the product.

## Layout

- `Sources/TockCore`: `Service` (RFC 6238 code generation and `otpauth://` parsing), `Base32`, and `Vault` (keychain storage). No UI.
- `Sources/TockApp`: `Store` (app state, ordering, clipboard, launch at login), `Updater` (Sparkle, with gentle reminders), `CodeList` (popover), `Settings` (service list and editor), `Theme` (palette and shared controls), `main.swift` (status item, popover, and Settings window).
- `site/`: the static site at `https://tock.maxanderson.tech`, deployed by `.github/workflows/pages.yaml`. `/` is a placeholder kept free for a landing page; `/updates/macos/appcast.xml` is added at deploy time from the latest release.
- `Tests/TockTests`: RFC 6238 Appendix B vectors, Base32, `otpauth://` parsing, and a `Vault` round trip against the real login keychain under a throwaway keychain service name.

## Contracts

Changing these loses or strands a user's saved services:

- Keychain items: generic passwords with service `tech.maxanderson.tock`, account set to the Service UUID, and the JSON-encoded `Service` as data.
- Bundle identifier `tech.maxanderson.tock` and the UserDefaults keys `order`, `clearsClipboard`, and `loginSetupCompleted`.

Changing these strands every installed copy on its current version, because each copy polls this feed and verifies updates against this key:

- `SUFeedURL` `https://tock.maxanderson.tech/updates/macos/appcast.xml` and `SUPublicEDKey` in `scripts/build-app.sh`. The private half is the `SPARKLE_ED_PRIVATE_KEY` secret, shared by all of Max's Mac apps.

## Keychain

`Vault` uses the file-based login keychain. The data protection keychain returns `errSecMissingEntitlement` (-34018) for ad-hoc signed apps because it needs a provisioning profile. Each item's access list trusts the signature of the build that allowed it. Release builds are signed with the same Developer ID, so a new release reads the items silently. Every local ad-hoc build has a new signature, so its first keychain read prompts once.

## Build and test

This Mac has Command Line Tools (Swift 6.4), not Xcode. Use the macOS 26 SDK and the native build system; the default MacOSX27 SDK and Swift Build fail on SwiftUI and Swift Testing macros.

```sh
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk bash scripts/test-swift.sh --build-system native
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk bash scripts/build-app.sh --build-system native
bash scripts/build-dmg.sh build/Tock.app build/Tock.dmg
```

`scripts/test-swift.sh` adds the Command Line Tools Testing framework paths. `scripts/build-app.sh` builds `build/Tock.app` with the hardened runtime and signs it with `CODESIGN_IDENTITY`, or ad-hoc when that is unset. `APP_VERSION` sets `CFBundleShortVersionString` (default `0.0.0`), and `CFBundleVersion` is the UTC build time as `YYYYMMDDHHMMSS`. Install by copying the app to `/Applications`. Bartender on macOS 27 cannot place menu bar items for apps running from `~/Applications` or other folders. `scripts/make-icons.sh` regenerates `assets/Tock.icns` from `assets/tock-icon.svg`.

CI runs on macOS 26 with Xcode (`DEVELOPER_DIR` in `.github/workflows/ci.yaml`), so a local pass with Command Line Tools is not a CI-equivalent check.

## Release

Push an annotated tag `vX.Y.Z`. `.github/workflows/release.yaml` rejects lightweight and non-SemVer tags and fails early if a signing secret or variable is missing. It imports the Developer ID certificate into a temporary keychain, runs `scripts/build-app.sh` with `CODESIGN_IDENTITY` set and `APP_VERSION` set to the tag's `X.Y.Z` without any prerelease or build suffix, notarizes and staples the app, and checks that Gatekeeper accepts it as notarized. It then builds the disk image with `scripts/build-dmg.sh`, signs it with the same Developer ID (no hardened runtime option, which applies only to code), notarizes and staples it, checks that Gatekeeper accepts it as `Notarized Developer ID`, mounts it read-only to verify its contents and the app's signature, and signs it with Sparkle's `sign_update` (from the Swift package's artifacts, so it matches the linked Sparkle). Stapling changes the file, so the Sparkle signature must come last. It publishes `Tock-<tag>-macos-arm64.dmg` (the full tag, prerelease suffix included) and its `SHA256SUMS` to a GitHub release with generated notes. A tag with a prerelease suffix publishes a prerelease that is not marked latest.

The disk image is the only macOS asset, for both downloads and Sparkle updates. Its contract: the volume is named `Tock`, is APFS in the lzfse-compressed `ULFO` format, read-only and unencrypted, and its root holds exactly the signed, notarized and stapled `Tock.app` and a symlink named `Applications` pointing at `/Applications`, with no background, `.DS_Store` layout, hidden files or license agreement. Stapling the app before packaging lets a copied app pass Gatekeeper offline. `scripts/build-dmg.sh <app> <dmg>` builds this layout from an already-built app and does not sign or notarize, so local builds and the release produce the same image; CI runs it on the ad-hoc build.

For a stable release it also renders the generated notes to HTML through GitHub's markdown API, writes `appcast.xml` with `scripts/appcast.sh`, attaches it to the release, and dispatches `pages.yaml` on `main` to publish it. Sparkle compares `CFBundleVersion`, which is why it must keep increasing. Prereleases never reach the feed. `pages.yaml` also runs on pushes to `site/`, republishing the latest release's appcast with the new site. GitHub Pages only serves deployments from `main` (a deployment from a tag reports success while the site keeps serving the last `main` deployment), so `pages.yaml` skips any other ref and the repository's `github-pages` environment allows only `main`. Its custom domain is `tock.maxanderson.tech` (a DNS-only Cloudflare CNAME to `maxanderson95.github.io`).

The build embeds `Sparkle.framework` in `Contents/Frameworks` without its XPC services, which only sandboxed apps use, adds the `@executable_path/../Frameworks` rpath, and signs Sparkle's `Autoupdate` and `Updater.app`, then the framework, then the app. Do not sign with `--deep`.

### Release signing

The release workflow needs these repository settings:

| Kind | Name | Contents |
|---|---|---|
| secret | `DEVELOPER_ID_P12` | Base64 of the `.p12` holding the Developer ID Application identity |
| secret | `DEVELOPER_ID_P12_PASSWORD` | The `.p12` export password |
| secret | `APP_STORE_CONNECT_API_KEY` | The raw text of the App Store Connect API `.p8` key |
| variable | `APP_STORE_CONNECT_API_KEY_ID` | The key's Key ID |
| variable | `APP_STORE_CONNECT_API_ISSUER_ID` | The Issuer ID |
| secret | `SPARKLE_ED_PRIVATE_KEY` | The Sparkle EdDSA private key, as exported by `generate_keys -x` |

Only the release workflow reads them; CI builds stay ad-hoc signed.
