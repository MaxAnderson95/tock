#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --arch arm64 "$@"
app="$PWD/build/Tock.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp .build/arm64-apple-macosx/release/Tock "$app/Contents/MacOS/Tock"
cp assets/Tock.icns "$app/Contents/Resources/Tock.icns"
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
</dict></plist>
EOF
identity="${CODESIGN_IDENTITY:--}"
sign=(codesign --force --options runtime --sign "$identity")
[[ "$identity" == - ]] || sign+=(--timestamp)
"${sign[@]}" "$app"
codesign --verify --strict "$app"
printf '%s\n' "$app"
