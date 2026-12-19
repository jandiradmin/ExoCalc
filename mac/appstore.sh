#!/bin/bash
# Mac App Store build: sandboxed, no GitHub updater; uploads to App Store Connect (team RU5B5M38AJ).
# Bump CFBundleVersion in Resources/Info.plist before each upload.
set -euo pipefail
cd "$(dirname "$0")"
OUT=../build/mas; rm -rf "$OUT"; mkdir -p "$OUT"
xcodegen generate >/dev/null
# Unsigned archive, ad-hoc signed with the entitlements; the export re-signs for the App Store and uploads.
xcodebuild -project ExoCalc-Mac.xcodeproj -scheme ExoCalcAppStore -configuration Release \
  -destination 'generic/platform=macOS' -archivePath "$OUT/ExoCalc.xcarchive" CODE_SIGNING_ALLOWED=NO archive -quiet
APP="$OUT/ExoCalc.xcarchive/Products/Applications/ExoCalc.app"
# App Review 3.1.1: no outside donation link in the store build.
if grep -qa buymeacoffee "$APP/Contents/MacOS/ExoCalc"; then echo "✗ Donation link found in the App Store build"; exit 1; fi
sed 's/$(TeamIdentifierPrefix)/RU5B5M38AJ./' ExoCalcAppStore.entitlements > "$OUT/ent.plist"
codesign --force --sign - --options runtime --entitlements "$OUT/ent.plist" "$APP"
cat > "$OUT/export.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>method</key><string>app-store-connect</string><key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string><key>teamID</key><string>RU5B5M38AJ</string></dict></plist>
P
xcodebuild -exportArchive -archivePath "$OUT/ExoCalc.xcarchive" -exportOptionsPlist "$OUT/export.plist" \
  -exportPath "$OUT/upload" -allowProvisioningUpdates -quiet
echo "✓ Uploaded to App Store Connect"
