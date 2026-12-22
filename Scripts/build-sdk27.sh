#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
SDK_VERSION="${SDK_VERSION:-$(xcrun --sdk iphoneos --show-sdk-version)}"
OUT="$ROOT/build/sdk$SDK_VERSION"
mkdir -p "$OUT"
LOG="$OUT/build-$(date +%Y%m%d-%H%M%S).log"
xcrun --sdk "iphoneos$SDK_VERSION" --show-sdk-path > "$OUT/sdk-path.txt"
xcodebuild -project "$ROOT/XChatTransfer.xcodeproj" -scheme XChatTransfer \
 -configuration Release -sdk "iphoneos$SDK_VERSION" -destination 'generic/platform=iOS' \
 -derivedDataPath "$OUT/DerivedData" CODE_SIGNING_ALLOWED=NO build > "$LOG" 2>&1
cp "$LOG" "$OUT/final-build.log"
PRODUCT="$OUT/DerivedData/Build/Products/Release-iphoneos/XChatTransfer.app"
STAGE="$(mktemp -d "$OUT/package.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/Payload"
APP="$STAGE/Payload/XChatTransfer.app"
/usr/bin/ditto "$PRODUCT" "$APP"
codesign --force --sign - --entitlements "$ROOT/Resources/AppGroup.entitlements" "$APP"
codesign --verify --deep --strict "$APP" > "$OUT/signature.log" 2>&1
codesign -d --entitlements :- "$APP" > "$OUT/entitlements.plist" 2> "$OUT/signature-details.log"
xcrun vtool -show-build "$APP/XChatTransfer" > "$OUT/macho.txt"
xcrun lipo -archs "$APP/XChatTransfer" > "$OUT/archs.txt"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Info.plist")
IPA="${IPA_OUTPUT:-$ROOT/build/WCMigrate-$VERSION-sdk$SDK_VERSION-adhoc.ipa}"
(cd "$STAGE" && /usr/bin/zip -qry "$IPA.tmp" Payload)
unzip -t "$IPA.tmp" > "$OUT/zip-validation.log"
mv "$IPA.tmp" "$IPA"
python3 "$ROOT/Scripts/verify-ipa.py" "$IPA" "$SDK_VERSION" > "$OUT/ipa-verification.json"
LC_ALL=C shasum -a 256 "$IPA" | tee "$IPA.sha256"
printf 'IPA: %s\n' "$IPA"
