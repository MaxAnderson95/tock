#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --arch arm64 "$@"
app="$PWD/build/Tock.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
cp .build/arm64-apple-macosx/release/Tock "$app/Contents/MacOS/Tock"
cp assets/Tock.icns "$app/Contents/Resources/Tock.icns"
sparkle="$app/Contents/Frameworks/Sparkle.framework"
cp -R .build/arm64-apple-macosx/release/Sparkle.framework "$sparkle"
# Sparkle only needs its XPC services in sandboxed apps.
rm -rf "$sparkle/Versions/B/XPCServices" "$sparkle/XPCServices"
install_name_tool -add_rpath @executable_path/../Frameworks "$app/Contents/MacOS/Tock"
version="${APP_VERSION:-0.0.0}"
build="$(date -u +%Y%m%d%H%M%S)"
cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>tech.maxanderson.tock</string>
<key>CFBundleName</key><string>Tock</string>
<key>CFBundleExecutable</key><string>Tock</string>
<key>CFBundleIconFile</key><string>Tock</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$build</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>SUFeedURL</key><string>https://tock.maxanderson.tech/updates/macos/appcast.xml</string>
<key>SUPublicEDKey</key><string>5E65lPsWGr/XatS/90R5gHIfOkRNhQ+q0M9mRuMpGVU=</string>
<key>SUEnableAutomaticChecks</key><true/>
</dict></plist>
EOF
identity="${CODESIGN_IDENTITY:--}"
sign=(codesign --force --options runtime --sign "$identity")
[[ "$identity" == - ]] || sign+=(--timestamp)
# Inside out: Sparkle's helpers, then the framework, then the app. --deep would sign them all alike.
"${sign[@]}" "$sparkle/Versions/B/Autoupdate"
"${sign[@]}" "$sparkle/Versions/B/Updater.app"
"${sign[@]}" "$sparkle"
# Library validation only loads a framework signed with the app's own Team ID, and an ad-hoc signature has none, so
# an ad-hoc app would fail in dyld before main. A Developer ID build signs both alike and keeps library validation.
app_sign=("${sign[@]}")
[[ "$identity" != - ]] || app_sign+=(--entitlements scripts/ad-hoc.entitlements)
"${app_sign[@]}" "$app"
codesign --verify --strict "$app"
printf '%s\n' "$app"
