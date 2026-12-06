#!/bin/bash
# Signed + notarized Mac build with iCloud sync (Developer ID, team RU5B5M38AJ).
# Result: build/ExoCalc.app and build/ExoCalc-macOS.zip. Needs Xcode signed in to the team.
set -euo pipefail
cd "$(dirname "$0")"
OUT=../build/mac-release; rm -rf "$OUT"; mkdir -p "$OUT"
xcodegen generate >/dev/null
# Archive unsigned (no Mac App Development profile needed), then ad-hoc sign with the iCloud entitlement;
# the Developer ID export re-signs it with a Developer ID profile and sends it to notarization.
xcodebuild -project ExoCalc-Mac.xcodeproj -scheme ExoCalcMac -configuration Release \
  -destination 'generic/platform=macOS' -archivePath "$OUT/ExoCalc.xcarchive" CODE_SIGNING_ALLOWED=NO archive -quiet
APP="$OUT/ExoCalc.xcarchive/Products/Applications/ExoCalc.app"
sed 's/$(TeamIdentifierPrefix)/RU5B5M38AJ./' ExoCalc.entitlements > "$OUT/ent.plist"
codesign --force --sign - --options runtime --entitlements "$OUT/ent.plist" "$APP"
cat > "$OUT/export.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>method</key><string>developer-id</string><key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string><key>teamID</key><string>RU5B5M38AJ</string></dict></plist>
P
xcodebuild -exportArchive -archivePath "$OUT/ExoCalc.xcarchive" -exportOptionsPlist "$OUT/export.plist" \
  -exportPath "$OUT/upload" -allowProvisioningUpdates -quiet
echo "▸ Waiting for notarization…"
until xcodebuild -exportNotarizedApp -archivePath "$OUT/ExoCalc.xcarchive" -exportPath "$OUT/notarized" >/dev/null 2>&1; do sleep 20; done
rm -rf ../build/ExoCalc.app ../build/ExoCalc-macOS.zip
ditto "$OUT/notarized/ExoCalc.app" ../build/ExoCalc.app
ditto -c -k --keepParent ../build/ExoCalc.app ../build/ExoCalc-macOS.zip
spctl -a -vv ../build/ExoCalc.app
echo "✓ build/ExoCalc-macOS.zip"
